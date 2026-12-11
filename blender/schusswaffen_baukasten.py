"""Baukasten für die Schusswaffen von Schacht 9 (Blender, headless). Wird von schusswaffen.py benutzt.

Koordinaten wie im Spiel (Modelleinheiten der Waffe): x = Lauf nach vorn, y = oben, z = Seite (negativ = linke Seite, die
man in der Hand und im Waffeneditor sieht). Der Griff sitzt am Ursprung. Intern wird nach Blender umgerechnet (z oben),
der glTF-Export dreht es wieder zurück.

Teile:
  profil()  Seitenumriss (x, y) mit Dicke, Kanten gefast – Gehäuse, Griffe, Schäfte, Abzüge, Magazine
  kasten()  Quader als Profil
  dreh()    Drehteil um eine Achse längs x aus (x, Radius)-Paaren – Läufe mit Bohrung, Mündungen, Trommeln, Schrauben
  bolzen()  kurzer Zylinder quer (Achse z) – Nieten, Stifte, Schrauben an der Seite
  schneide() bohrt/fräst mit anderen Teilen (Boolesch) – Auswurffenster, Kühllöcher, Rillen
Jedes Teil bleibt ein eigenes zusammenhängendes Stück im fertigen Netz: Halterungen.gd blendet Teile (Magazin, Schaft,
Abzug) über die Mitte ihres Umrisses aus. Stoffe: stahl, lack, holz, griff, schrift, messing, rot (siehe STOFFE).

Fertig ergibt je Waffe:
  <kennung>.glb              ein Netz, eine Materialfläche, Material verweist auf werkstoff/<kennung>_farbe.png und _orm.png
  werkstoff/<kennung>_farbe.png   Quellatlas: welcher Stoff wo sitzt, Holzmaserung, Schablonenschrift
  werkstoff/<kennung>_orm.png     R = Umgebungsverdeckung (in Blender gebacken), G = Rauheit, B = Metall
Daraus malt waffen/optik_backen.gd in Godot die Pixel-Atlanten.
"""

import json
import math
import os
import struct
import zlib

import bpy  # noqa: I001 – bpy zuerst, sonst fehlen bmesh und mathutils
import bmesh
import numpy as np
from mathutils import Vector

ATLAS = 1024            ## Kantenlänge des Quellatlas (optik_backen.gd mittelt auf 512)
RAND = 0.006            ## Abstand der UV-Inseln (Anteil des Atlas)
AO_WEITE = 0.35         ## Reichweite der gebackenen Verdeckung in Modelleinheiten
AO_PROBEN = 48

## Farbe (sRGB), Metall, Rauheit je Stoff im Quellatlas. optik_backen.art_von liest daraus den Stoff:
## Metall < 0.12: Rot, Holz (warm, satt) oder Griff (dunkel); Metall < 0.4: Lack bzw. Schrift (hell); sonst Messing
## (gelb, satt) oder Stahl.
STOFFE = {
    "stahl": ((0.16, 0.165, 0.17), 1.0, 0.45),
    "lack": ((0.36, 0.37, 0.35), 0.25, 0.6),
    "schrift": ((0.82, 0.78, 0.68), 0.25, 0.7),
    "holz": ((0.5, 0.29, 0.14), 0.0, 0.7),
    "griff": ((0.09, 0.09, 0.095), 0.0, 0.85),
    "messing": ((0.7, 0.55, 0.2), 1.0, 0.35),
    "rot": ((0.6, 0.1, 0.08), 0.0, 0.6),
}
REIHE = list(STOFFE)

## Eigene Pixelschrift 3 × 5 für Schablonen (Zeilen von oben, 1 = Farbe)
SCHRIFT = {
    "0": ["111", "101", "101", "101", "111"], "1": ["010", "110", "010", "010", "111"],
    "2": ["111", "001", "111", "100", "111"], "3": ["111", "001", "011", "001", "111"],
    "4": ["101", "101", "111", "001", "001"], "5": ["111", "100", "111", "001", "111"],
    "6": ["111", "100", "111", "101", "111"], "7": ["111", "001", "010", "010", "010"],
    "8": ["111", "101", "111", "101", "111"], "9": ["111", "101", "111", "001", "111"],
    "S": ["111", "100", "111", "001", "111"], "T": ["111", "010", "010", "010", "010"],
    "D": ["110", "101", "101", "101", "110"], "W": ["101", "101", "101", "111", "101"],
    "R": ["110", "101", "110", "101", "101"], "P": ["110", "101", "110", "100", "100"],
    "M": ["101", "111", "111", "101", "101"], "F": ["111", "100", "110", "100", "100"],
    "A": ["010", "101", "111", "101", "101"], "B": ["110", "101", "110", "101", "110"],
    "K": ["101", "101", "110", "101", "101"], "E": ["111", "100", "110", "100", "111"],
    "-": ["000", "000", "111", "000", "000"], "/": ["001", "001", "010", "100", "100"],
    ".": ["000", "000", "000", "000", "010"], " ": ["000", "000", "000", "000", "000"],
    "|": ["010", "010", "010", "010", "010"],
}


def bl(x, y, z=0.0):
    """Spielkoordinaten → Blender (z oben, y = −Seite)."""
    return Vector((x, -z, y))


class Waffe:
    def __init__(self, kennung):
        self.kennung = kennung
        self.teile = []        # (Objekt, Stoff)
        self.schilder = []     # Schablonenschrift: (x0, x1, y0, y1, Seite, Text)
        self.maserungen = {}   # Teil → Maserung des Holzes (Standard: längs x)
        self._szene_leeren()

    # ------------------------------------------------------------------ Teile

    def profil(self, punkte, dicke, stoff, z=0.0, fase=0.02, seg=1, winkel=35.0, behalten=True):
        """Seitenumriss (Liste von (x, y), gegen oder mit dem Uhrzeigersinn) mit Dicke um z."""
        bm = bmesh.new()
        vs = [bm.verts.new(bl(x, y, z - dicke / 2.0)) for x, y in _ohne_doppelte(punkte)]
        flaeche = bm.faces.new(vs)
        r = bmesh.ops.extrude_face_region(bm, geom=[flaeche])
        neu = [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]
        bmesh.ops.translate(bm, verts=neu, vec=bl(0, 0, dicke))
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._teil(bm, stoff, fase, seg, winkel, behalten)

    def kasten(self, x0, x1, y0, y1, dicke, stoff, z=0.0, fase=0.015, seg=1, behalten=True):
        return self.profil([(x0, y0), (x1, y0), (x1, y1), (x0, y1)], dicke, stoff, z, fase, seg, behalten=behalten)

    def buegel(self, x0, x1, y_unten, y_oben, staerke, dicke, stoff="stahl", fase=0.01, eckig=False):
        """Abzugsbügel: U von (x0, y_oben) hinab und nach vorn bis (x1, y_oben), Wandstärke staerke."""
        r = 0.07
        aussen = [(x0, y_oben), (x0, y_unten + r), (x0 + r * 0.4, y_unten + r * 0.25), (x0 + r, y_unten),
                  (x1 - (0.02 if eckig else r), y_unten), (x1, y_unten + (0.02 if eckig else r)), (x1, y_oben)]
        s = staerke
        innen = [(x1 - s, y_oben), (x1 - s, y_unten + s + (0.01 if eckig else r * 0.6)),
                 (x1 - s - (0.01 if eckig else r * 0.6), y_unten + s), (x0 + s + r * 0.6, y_unten + s),
                 (x0 + s, y_unten + s + r * 0.6), (x0 + s, y_oben)]
        return self.profil(aussen + innen, dicke, stoff, fase=fase)

    def quader(self, mitte, groesse, stoff, fase=0.01, behalten=True):
        """Quader um eine Mitte (x, y, z) mit Größe (x, y, z)."""
        mx, my, mz = mitte
        gx, gy, gz = groesse
        return self.kasten(mx - gx / 2, mx + gx / 2, my - gy / 2, my + gy / 2, gz, stoff, mz, fase, behalten=behalten)

    def dreh(self, kontur, stoff, y=0.0, z=0.0, n=16, fase=0.0, winkel=35.0, behalten=True, versatz=0.5, sy=1.0, sz=1.0,
             ring=False):
        """Drehteil um die Achse (y, z) längs x. kontur: (x, r)-Paare der Reihe nach (r = 0: Spitze/Mitte).
        sy, sz stauchen den Querschnitt (ovale Läufe, flache Griffe). ring = True: Kontur ist geschlossen (Rohrstück,
        Ring), ohne Deckel."""
        bm = bmesh.new()
        ringe = []
        for x, r in kontur:
            if r <= 1e-6:
                ringe.append([bm.verts.new(bl(x, y, z))])
            else:
                ringe.append([bm.verts.new(bl(x, y + r * sy * math.cos(w), z + r * sz * math.sin(w)))
                              for w in [(i + versatz) * math.tau / n for i in range(n)]])
        for a, b in zip(ringe, ringe[1:]):
            if len(a) == 1 and len(b) == 1:
                continue
            if len(a) == 1 or len(b) == 1:
                mitte, kreis = (a[0], b) if len(a) == 1 else (b[0], a)
                for i in range(n):
                    bm.faces.new([mitte, kreis[i], kreis[(i + 1) % n]])
            else:
                for i in range(n):
                    bm.faces.new([a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]])
        if ring:
            a, b = ringe[-1], ringe[0]
            for i in range(n):
                bm.faces.new([a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]])
        else:   # offene Enden schließen
            for r in (ringe[0], ringe[-1]):
                if len(r) > 2:
                    bm.faces.new(r)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._teil(bm, stoff, fase, 1, winkel, behalten)

    def rohr(self, x0, x1, r, y, stoff, z=0.0, bohrung=0.0, tiefe=0.3, n=16, fase=0.008, behalten=True):
        """Lauf längs x; mit Bohrung vorn (Radius, Tiefe)."""
        kontur = [(x0, 0.0), (x0, r), (x1, r)]
        if bohrung > 0.0:
            kontur += [(x1, bohrung), (x1 - tiefe, bohrung), (x1 - tiefe, 0.0)]
        else:
            kontur += [(x1, 0.0)]
        return self.dreh(kontur, stoff, y, z, n, fase, behalten=behalten)

    def bolzen(self, x, y, z, r, laenge, stoff, n=8, kopf=0.0, behalten=True):
        """Zylinder quer zur Waffe (Achse z), Mitte bei (x, y, z); kopf = Fase des Kopfes."""
        bm = bmesh.new()
        unten = [bm.verts.new(bl(x + r * math.cos(w), y + r * math.sin(w), z - laenge / 2))
                 for w in [(i + 0.5) * math.tau / n for i in range(n)]]
        oben = [bm.verts.new(bl(x + r * math.cos(w), y + r * math.sin(w), z + laenge / 2))
                for w in [(i + 0.5) * math.tau / n for i in range(n)]]
        for i in range(n):
            bm.faces.new([unten[i], unten[(i + 1) % n], oben[(i + 1) % n], oben[i]])
        bm.faces.new(unten)
        bm.faces.new(oben)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        return self._teil(bm, stoff, kopf, 1, 35.0, behalten)

    def niete(self, x, y, seite, stoff="stahl", r=0.022, hoehe=0.012):
        """Flacher Nietkopf auf einer Seitenfläche (seite = z der Fläche, Vorzeichen = Richtung nach außen)."""
        richtung = 1.0 if seite > 0 else -1.0
        return self.bolzen(x, y, seite + richtung * hoehe / 2, r, hoehe + 0.004, stoff, n=8, kopf=hoehe * 0.6)

    def schild(self, x0, x1, y0, y1, seite, text):
        """Schablonenschrift auf einer Lackfläche der Seite z = seite (nur Farbe im Atlas, kein Netz)."""
        self.schilder.append((x0, x1, y0, y1, seite, text))

    def maserung(self, teil, funktion):
        """Eigene Holzmaserung für ein Teil (z. B. holz_schraeg(-75) für einen Pistolengriff)."""
        self.maserungen[teil.name] = funktion
        return teil

    def schneide(self, teil, *werkzeuge):
        """Zieht die Werkzeuge (mit behalten=False gebaut) vom Teil ab."""
        for w in werkzeuge:
            mod = teil.modifiers.new("Schnitt", "BOOLEAN")
            mod.operation = "DIFFERENCE"
            mod.object = w
            mod.solver = "EXACT"
        self._anwenden(teil)
        for w in werkzeuge:
            bpy.data.objects.remove(w, do_unlink=True)
        return teil

    def vereinige(self, teil, *andere):
        """Verschmilzt Teile zu einem (Boolesch); die anderen verschwinden aus der Teileliste."""
        for a in andere:
            mod = teil.modifiers.new("Plus", "BOOLEAN")
            mod.operation = "UNION"
            mod.object = a
            mod.solver = "EXACT"
        self._anwenden(teil)
        for a in andere:
            self.teile = [(o, s) for o, s in self.teile if o != a]
            bpy.data.objects.remove(a, do_unlink=True)
        return teil

    def drehe(self, teil, grad, um):
        """Kippt ein Teil in der Seitenansicht um den Punkt um = (x, y) (positiv = Spitze nach oben)."""
        from mathutils import Matrix
        p = bl(um[0], um[1], 0.0)
        teil.data.transform(Matrix.Translation(p) @ Matrix.Rotation(math.radians(-grad), 4, "Y") @ Matrix.Translation(-p))
        teil.data.update()
        return teil

    def rolle(self, teil, grad, y=0.0, z=0.0):
        """Dreht ein Teil um die Längsachse (x) durch (y, z) – für Rippen und Wendeln um einen Lauf."""
        from mathutils import Matrix
        p = bl(0.0, y, z)
        teil.data.transform(Matrix.Translation(p) @ Matrix.Rotation(math.radians(grad), 4, "X") @ Matrix.Translation(-p))
        teil.data.update()
        return teil

    def verschiebe(self, teil, dx=0.0, dy=0.0, dz=0.0):
        from mathutils import Matrix
        teil.data.transform(Matrix.Translation(bl(dx, dy, dz)))
        teil.data.update()
        return teil

    # ------------------------------------------------------------------ intern

    def _teil(self, bm, stoff, fase, seg, winkel, behalten):
        me = bpy.data.meshes.new("teil")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new("teil", me)
        bpy.context.scene.collection.objects.link(ob)
        if fase > 0.0:
            mod = ob.modifiers.new("Fase", "BEVEL")
            mod.width = fase
            mod.segments = seg
            mod.limit_method = "ANGLE"
            mod.angle_limit = math.radians(winkel)
            mod.use_clamp_overlap = True
            mod.harden_normals = False
            self._anwenden(ob)
        if behalten:
            self.teile.append((ob, stoff))
        else:
            ob.hide_render = True
        return ob

    def _anwenden(self, ob):
        dg = bpy.context.evaluated_depsgraph_get()
        neu = bpy.data.meshes.new_from_object(ob.evaluated_get(dg))
        alt = ob.data
        ob.modifiers.clear()
        ob.data = neu
        bpy.data.meshes.remove(alt)

    def _szene_leeren(self):
        for ob in list(bpy.data.objects):
            bpy.data.objects.remove(ob, do_unlink=True)
        for me in list(bpy.data.meshes):
            bpy.data.meshes.remove(me)
        for ma in list(bpy.data.materials):
            bpy.data.materials.remove(ma)
        for im in list(bpy.data.images):
            bpy.data.images.remove(im)

    # ------------------------------------------------------------------ fertig

    def fertig(self, ordner, holz=None, ao=True):
        """Fügt die Teile zu einem Netz, legt die UVs aus, malt die Quellatlanten und exportiert das glb.
        holz(x, y, z) → Helligkeit 0..1 der Maserung (Standard: Maserung längs x)."""
        stoffe = {}
        for name in REIHE:
            ma = bpy.data.materials.new(name)
            ma.use_nodes = True
            stoffe[name] = ma
        bm = bmesh.new()
        holz = holz or holz_laengs
        maserungen = [holz]
        for ob, stoff in self.teile:
            vorher = len(bm.faces)
            bm.from_mesh(ob.data)
            ebene = bm.faces.layers.int.get("maserung") or bm.faces.layers.int.new("maserung")
            nr = 0
            if ob.name in self.maserungen:
                maserungen.append(self.maserungen[ob.name])
                nr = len(maserungen) - 1
            bm.faces.ensure_lookup_table()
            for i in range(vorher, len(bm.faces)):
                bm.faces[i].material_index = REIHE.index(stoff)
                bm.faces[i][ebene] = nr
        for ob, _ in self.teile:
            bpy.data.objects.remove(ob, do_unlink=True)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="EAR_CLIP")
        me = bpy.data.meshes.new(self.kennung)
        bm.to_mesh(me)
        bm.free()
        for name in REIHE:
            me.materials.append(stoffe[name])
        ob = bpy.data.objects.new(self.kennung, me)
        bpy.context.scene.collection.objects.link(ob)
        self._uv(ob)
        farbe, orm = self._atlas(me, maserungen)
        if ao:
            orm[..., 0] = self._ao(ob, stoffe)
        os.makedirs(os.path.join(ordner, "werkstoff"), exist_ok=True)
        png_schreiben(os.path.join(ordner, "werkstoff", self.kennung + "_farbe.png"), farbe)
        png_schreiben(os.path.join(ordner, "werkstoff", self.kennung + "_orm.png"), orm)
        # ein Stoff für alles, Verweise auf die Atlanten setzt _glb_umbauen
        me.materials.clear()
        me.materials.append(bpy.data.materials.new("Schacht9_" + self.kennung))
        for p in me.polygons:
            p.material_index = 0
        pfad = os.path.join(ordner, self.kennung + ".glb")
        self._export(ob, pfad)
        _glb_umbauen(pfad, self.kennung)
        dreiecke = len(me.polygons)
        return {"dreiecke": dreiecke, "teile": len(self.teile)}

    def fertig_sonder(self, pfad, glatt=40.0):
        """Für die Einzelstücke: ein Netz mit einer Fläche je Stoff (Name = Stoffname, Godot setzt die Stoffe ein),
        weich schattiert bis glatt Grad, ohne Atlas."""
        namen = []
        for _, stoff in self.teile:
            if stoff not in namen:
                namen.append(stoff)
        bm = bmesh.new()
        for ob, stoff in self.teile:
            vorher = len(bm.faces)
            bm.from_mesh(ob.data)
            bm.faces.ensure_lookup_table()
            for i in range(vorher, len(bm.faces)):
                bm.faces[i].material_index = namen.index(stoff)
        for ob, _ in self.teile:
            bpy.data.objects.remove(ob, do_unlink=True)
        bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="EAR_CLIP")
        me = bpy.data.meshes.new(self.kennung)
        bm.to_mesh(me)
        bm.free()
        for name in namen:
            me.materials.append(bpy.data.materials.new(name))
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(glatt))
        ob = bpy.data.objects.new(self.kennung, me)
        bpy.context.scene.collection.objects.link(ob)
        os.makedirs(os.path.dirname(pfad), exist_ok=True)
        self._export(ob, pfad)
        return {"dreiecke": len(me.polygons), "teile": len(self.teile), "stoffe": namen}

    def _uv(self, ob):
        bpy.context.view_layer.objects.active = ob
        for o in bpy.context.view_layer.objects:
            o.select_set(o == ob)
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0, area_weight=0.0, correct_aspect=True,
                                 scale_to_bounds=False)
        bpy.ops.uv.select_all(action="SELECT")
        bpy.ops.uv.pack_islands(rotate=True, margin=RAND, shape_method="CONCAVE")
        bpy.ops.object.mode_set(mode="OBJECT")

    def _atlas(self, me, maserungen):
        """Malt Stoffe, Maserung und Schrift Dreieck für Dreieck in den Atlas (UV-Raum), mit Rand gegen Nähte."""
        n = ATLAS
        farbe = np.zeros((n, n, 3), np.float32)
        orm = np.zeros((n, n, 3), np.float32)
        belegt = np.zeros((n, n), bool)
        uv = me.uv_layers.active.data
        ebene = me.attributes["maserung"].data if "maserung" in me.attributes else None
        me.calc_loop_triangles()
        for tri in me.loop_triangles:
            stoff = REIHE[me.polygons[tri.polygon_index].material_index]
            grund, metall, rau = STOFFE[stoff]
            normale = tri.normal  # Blender-Raum
            seite = -normale.y    # Spiel-z der Normale
            p_uv = [uv[l].uv for l in tri.loops]
            p_3d = [me.vertices[v].co for v in tri.vertices]
            a = np.array([[q.x * n, (1.0 - q.y) * n] for q in p_uv])   # Bildzeilen von oben (wie PNG)
            x0, y0 = np.floor(a.min(0)).astype(int)
            x1, y1 = np.ceil(a.max(0)).astype(int)
            x0, y0 = max(x0, 0), max(y0, 0)
            x1, y1 = min(x1, n - 1), min(y1, n - 1)
            if x1 < x0 or y1 < y0:
                continue
            gx, gy = np.meshgrid(np.arange(x0, x1 + 1) + 0.5, np.arange(y0, y1 + 1) + 0.5)
            d = (a[1, 0] - a[0, 0]) * (a[2, 1] - a[0, 1]) - (a[2, 0] - a[0, 0]) * (a[1, 1] - a[0, 1])
            if abs(d) < 1e-12:
                continue
            w1 = ((gx - a[0, 0]) * (a[2, 1] - a[0, 1]) - (a[2, 0] - a[0, 0]) * (gy - a[0, 1])) / d
            w2 = ((a[1, 0] - a[0, 0]) * (gy - a[0, 1]) - (gx - a[0, 0]) * (a[1, 1] - a[0, 1])) / d
            w0 = 1.0 - w1 - w2
            innen = (w0 >= -0.01) & (w1 >= -0.01) & (w2 >= -0.01)
            if not innen.any():
                continue
            # Spielkoordinaten der Pixel: Blender (x, y, z) → Spiel (x, z, −y)
            px = w0 * p_3d[0].x + w1 * p_3d[1].x + w2 * p_3d[2].x
            py = w0 * p_3d[0].z + w1 * p_3d[1].z + w2 * p_3d[2].z
            pz = -(w0 * p_3d[0].y + w1 * p_3d[1].y + w2 * p_3d[2].y)
            f = np.empty(px.shape + (3,), np.float32)
            f[...] = grund
            m = np.full(px.shape, metall, np.float32)
            if stoff == "holz":
                h = maserungen[ebene[tri.polygon_index].value if ebene else 0](px, py, pz)
                braun = np.array(grund, np.float32) / 0.33
                f = braun[None, None, :] * (0.22 + 0.42 * h)[..., None]
            elif stoff == "lack" and abs(seite) > 0.7:
                for x0s, x1s, y0s, y1s, s, text in self.schilder:
                    if (s > 0) != (seite > 0):
                        continue
                    # von links gesehen zeigt der Lauf nach links: dort läuft die Schrift gegen x
                    lx = px if s > 0 else (x0s + x1s) - px
                    maske = _schrift_maske(text, lx, py, x0s, x1s, y0s, y1s) & (np.abs(pz - s) < 0.03)
                    f[maske] = STOFFE["schrift"][0]
            zeilen = slice(y0, y1 + 1)
            spalten = slice(x0, x1 + 1)
            farbe[zeilen, spalten][innen] = f[innen]
            orm[zeilen, spalten][innen] = (1.0, rau, 0.0)
            orm[zeilen, spalten, 2][innen] = m[innen]
            belegt[zeilen, spalten] |= innen
        _ausdehnen(farbe, belegt.copy(), 8)
        _ausdehnen(orm, belegt.copy(), 8)
        return farbe, orm

    def _ao(self, ob, stoffe):
        """Umgebungsverdeckung mit Cycles in den Atlas backen (Kehlen, unter Schienen, im Abzugsbügel)."""
        szene = bpy.context.scene
        szene.render.engine = "CYCLES"
        szene.cycles.device = "CPU"
        szene.cycles.samples = AO_PROBEN
        if szene.world is None:
            szene.world = bpy.data.worlds.new("Welt")
        szene.world.light_settings.distance = AO_WEITE
        bild = bpy.data.images.new("ao", ATLAS, ATLAS, alpha=False, float_buffer=True)
        bild.colorspace_settings.name = "Non-Color"
        for ma in stoffe.values():
            knoten = ma.node_tree.nodes.new("ShaderNodeTexImage")
            knoten.image = bild
            ma.node_tree.nodes.active = knoten
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        szene.render.bake.margin = 8
        bpy.ops.object.bake(type="AO", margin=8, use_clear=True)
        px = np.empty(ATLAS * ATLAS * 4, np.float32)
        bild.pixels.foreach_get(px)
        ao = px.reshape(ATLAS, ATLAS, 4)[::-1, :, 0]   # Blender-Bilder beginnen unten
        return np.clip(ao, 0.0, 1.0)

    def _export(self, ob, pfad):
        bpy.context.view_layer.update()
        for o in list(bpy.context.view_layer.objects):
            if o is not None:
                o.select_set(o == ob)
        bpy.context.view_layer.objects.active = ob
        bpy.ops.export_scene.gltf(filepath=pfad, export_format="GLB", use_selection=True, export_yup=True,
                                  export_apply=True, export_texcoords=True, export_normals=True, export_tangents=False,
                                  export_materials="EXPORT", export_animations=False, export_extras=False,
                                  export_image_format="NONE")


def holz_laengs(x, y, z):
    """Maserung längs x: dunkle Spätholz-Linien je Jahresring, die sacht wandern, dazu Flecken und feine Fasern.
    Ergebnis 0..1 (um 0.25 = dunkles, geöltes Nussholz; optik_backen.gd stuft es in wenige Töne)."""
    welle = 0.35 * np.sin(x * 1.9 + y * 2.0) + 0.18 * np.sin(x * 4.7 + 1.3)
    t = y * 6.0 + z * 2.5 + welle
    f = t - np.floor(t)
    linie = np.exp(-((f - 0.5) / 0.07) ** 2)
    flecken = 0.5 + 0.5 * np.sin(x * 1.3 + y * 5.1 + z * 2.0) * np.sin(x * 0.7 - y * 3.3)
    faser = 0.5 + 0.5 * np.sin(x * 57.0 + y * 19.0 + np.sin(x * 3.0) * 4.0)
    return np.clip(0.2 + 0.14 * flecken - 0.16 * linie + 0.05 * faser, 0.0, 1.0)


def holz_schraeg(winkel_grad):
    """Maserung längs einer Richtung in der Seitenansicht (Pistolengriffe)."""
    w = math.radians(winkel_grad)
    c, s = math.cos(w), math.sin(w)

    def maserung(x, y, z):
        return holz_laengs(x * c + y * s, -x * s + y * c, z)
    return maserung


def _schrift_maske(text, px, py, x0, x1, y0, y1):
    """Pixelschrift 3 × 5 im Rechteck (x0..x1, y0..y1) der Seitenansicht; Zeichen mit einer Spalte Abstand."""
    spalten = len(text) * 4 - 1
    u = (px - x0) / (x1 - x0) * spalten
    v = (y1 - py) / (y1 - y0) * 5.0
    innen = (u >= 0) & (u < spalten) & (v >= 0) & (v < 5)
    maske = np.zeros(px.shape, bool)
    ui = np.clip(u.astype(int), 0, spalten - 1)
    vi = np.clip(v.astype(int), 0, 4)
    for i, zeichen in enumerate(text):
        muster = SCHRIFT.get(zeichen.upper(), SCHRIFT[" "])
        for r in range(5):
            for s in range(3):
                if muster[r][s] == "1":
                    maske |= innen & (ui == i * 4 + s) & (vi == r)
    return maske


def _ausdehnen(bild, belegt, schritte):
    """Füllt leere Pixel am Rand der Inseln mit dem Nachbarn (gegen dunkle Nähte beim Mitteln)."""
    for _ in range(schritte):
        frei = ~belegt
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            nachbar = np.roll(np.roll(belegt, dy, 0), dx, 1)
            neu = frei & nachbar
            bild[neu] = np.roll(np.roll(bild, dy, 0), dx, 1)[neu]
            belegt = belegt | neu
            frei = ~belegt


def _ohne_doppelte(punkte):
    aus = []
    for p in punkte:
        if not aus or abs(aus[-1][0] - p[0]) > 1e-6 or abs(aus[-1][1] - p[1]) > 1e-6:
            aus.append(p)
    if len(aus) > 1 and abs(aus[0][0] - aus[-1][0]) < 1e-6 and abs(aus[0][1] - aus[-1][1]) < 1e-6:
        aus.pop()
    return aus


def png_schreiben(pfad, bild):
    """RGB-Bild (Zeilen von oben, Werte 0..1) als PNG, ohne fremde Bibliothek."""
    h, w, _ = bild.shape
    daten = (np.clip(bild, 0.0, 1.0) * 255.0 + 0.5).astype(np.uint8)
    roh = b"".join(b"\x00" + daten[y].tobytes() for y in range(h))

    def block(art, inhalt):
        return struct.pack(">I", len(inhalt)) + art + inhalt + struct.pack(">I", zlib.crc32(art + inhalt) & 0xFFFFFFFF)
    with open(pfad, "wb") as f:
        f.write(b"\x89PNG\r\n\x1a\n" + block(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
                + block(b"IDAT", zlib.compress(roh, 9)) + block(b"IEND", b""))


def _glb_umbauen(pfad, kennung):
    """Setzt im glb die Verweise auf die Atlanten (externe Bilder, wie Godot sie neben dem Modell findet)."""
    with open(pfad, "rb") as f:
        roh = f.read()
    laenge = struct.unpack("<I", roh[12:16])[0]
    j = json.loads(roh[20:20 + laenge])
    binaer = roh[20 + laenge:]
    j["images"] = [{"uri": "werkstoff/%s_farbe.png" % kennung}, {"uri": "werkstoff/%s_orm.png" % kennung}]
    j["textures"] = [{"source": 0}, {"source": 1}]
    j.pop("samplers", None)
    j["materials"] = [{"name": "Schacht9_%s" % kennung, "pbrMetallicRoughness": {
        "baseColorTexture": {"index": 0}, "metallicRoughnessTexture": {"index": 1},
        "metallicFactor": 1, "roughnessFactor": 1}}]
    for netz in j["meshes"]:
        for teil in netz["primitives"]:
            teil["material"] = 0
    j["asset"]["generator"] = "Schacht 9 blender/schusswaffen.py"
    text = json.dumps(j, separators=(",", ":")).encode()
    text += b" " * ((4 - len(text) % 4) % 4)
    gesamt = 12 + 8 + len(text) + len(binaer)
    with open(pfad, "wb") as f:
        f.write(struct.pack("<III", 0x46546C67, 2, gesamt))
        f.write(struct.pack("<II", len(text), 0x4E4F534A))
        f.write(text)
        f.write(binaer)
