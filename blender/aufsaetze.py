"""Neue Aufsätze der Werkbank von Schacht 9 als Blender-Modelle:

    python3 blender/aufsaetze.py [kennung …]          (pip-Modul bpy 5.3.1 wie schusswaffen.py; ohne Kennung: alle)

Schreibt spiel/assets/waffen/bunkerstahl/<kennung>.glb im Stil der vorhandenen Bunkerstahl-Aufsätze: ein Netz, eine
Fläche mit dem Stoff „Bunkerstahl“ (stahl_pixel.png, stahl_pixel_orm.png, glimmen.png aus demselben Ordner, wie bei
griff.glb). Die Farbe steht in den Eckfarben (COLOR_0), die UVs liegen im Viertel des Atlas, das zum Stoff passt
(Stahl oben links, Holz oben rechts, Gummi unten links, roter Lack unten rechts); Glimmendes zeigt auf den Streifen
oben in glimmen.png.

Maße wie die anderen Aufsätze (Modelleinheiten der Waffe, in Godot mit der Skala der Waffe verkleinert): x = vorn,
y = oben, z = Seite (−z = linke Seite, die man in der Hand sieht). Ursprung = Befestigungspunkt (Halterungen.gd):
Optiken sitzen mit der Unterkante auf y = 0, die Visierlinie liegt auf y = 0.239; Lauf-Aufsätze beginnen bei x = 0
und reichen nach vorn; Unterlauf und Magazin hängen nach unten; Schäfte reichen nach hinten; Abzüge hängen unter
den Ursprung.
"""

import json
import math
import os
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402  (vor bmesh)
import bmesh  # noqa: E402

from schusswaffen_baukasten import Waffe, bl  # noqa: E402

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "spiel", "assets", "waffen", "bunkerstahl")
VORLAGE = "griff.glb"      ## von hier kommen Stoff, Texturen und Bilder (nur Verweise, die Bilder liegen daneben)

DICHTE = 0.35              ## UV je Modelleinheit (wie die vorhandenen Aufsätze)

## Stoff → (Viertel des Atlas als (u0, v0, u1, v1) in glTF-UV, Eckfarbe linear). Die Eckfarbe dunkelt die Textur ab
## wie bei den vorhandenen Aufsätzen (Werte um 0.15). Glimm-Stoffe zeigen auf einen Punkt im Leuchtstreifen.
STOFFE = {
    "stahl": ((0.02, 0.04, 0.48, 0.48), (0.15, 0.165, 0.175)),
    "hell": ((0.02, 0.04, 0.48, 0.48), (0.24, 0.25, 0.26)),
    "dunkel": ((0.02, 0.04, 0.48, 0.48), (0.055, 0.058, 0.062)),
    "gummi": ((0.02, 0.52, 0.48, 0.98), (0.2, 0.2, 0.19)),
    "holz": ((0.52, 0.04, 0.98, 0.48), (0.55, 0.46, 0.38)),
    "rot": ((0.52, 0.52, 0.98, 0.98), (0.42, 0.36, 0.34)),
    "messing": ((0.02, 0.04, 0.48, 0.48), (0.62, 0.42, 0.13)),
    "band": ((0.02, 0.52, 0.48, 0.98), (0.09, 0.09, 0.085)),
    "glimm_gruen": ((0.525, 0.006, 0.525, 0.006), (0.4, 0.9, 0.55)),
    "glimm_rot": ((0.312, 0.006, 0.312, 0.006), (1.0, 0.4, 0.35)),
}


# ---------------------------------------------------------------------------------------------------------- Modelle

def prisma(w):
    """Prismenvisier: kantiges, offenes Gehäuse (vorn und hinten offen), Sonnenblende, Leuchtpunkt-Schalter."""
    # Fuß mit Klemme
    w.kasten(-0.17, 0.17, -0.005, 0.05, 0.22, "dunkel", fase=0.01)
    w.kasten(-0.13, 0.13, 0.05, 0.085, 0.27, "stahl", fase=0.008)
    w.bolzen(0.0, 0.025, -0.14, 0.035, 0.06, "stahl", n=10, kopf=0.008)
    w.kasten(-0.03, 0.03, 0.0, 0.06, 0.04, "stahl", z=-0.19, fase=0.006)   # Klemmhebel
    # Gehäuse: Boden, Dach, zwei Wangen – innen frei um die Visierlinie (y = 0.239)
    w.kasten(-0.21, 0.21, 0.085, 0.115, 0.34, "stahl", fase=0.008)
    w.kasten(-0.21, 0.21, 0.365, 0.405, 0.34, "stahl", fase=0.012)
    for z in (-0.155, 0.155):
        w.kasten(-0.21, 0.21, 0.085, 0.405, 0.03, "stahl", z=z, fase=0.01)
    # Schräge Kanten oben (Prismenform) und Sonnenblende vorn
    for z in (-0.13, 0.13):
        w.profil([(-0.21, 0.405), (0.21, 0.405), (0.21, 0.43), (-0.17, 0.43)], 0.06, "stahl", z=z, fase=0.006)
    w.dreh([(0.21, 0.155), (0.21, 0.185), (0.33, 0.185), (0.33, 0.165)], "dunkel", y=0.245, n=20, ring=True)
    w.dreh([(-0.29, 0.15), (-0.29, 0.18), (-0.21, 0.18), (-0.21, 0.155)], "gummi", y=0.245, n=20, ring=True)
    # Turm oben (Helligkeit) und seitlich (Höhe), Rändel aus Stiften
    w.dreh([(0.0, 0.0), (0.0, 0.05), (0.07, 0.05), (0.07, 0.0)], "dunkel", y=0.0, z=0.0, n=14)
    turm = w.teile[-1][0]
    w.drehe(turm, 90.0, (0.0, 0.0))
    w.verschiebe(turm, dx=0.02, dy=0.43)
    w.bolzen(0.03, 0.25, -0.2, 0.055, 0.05, "dunkel", n=14, kopf=0.01)
    w.bolzen(0.03, 0.25, -0.228, 0.04, 0.012, "stahl", n=14)
    # Leuchtdiode an der Wange, darunter ein Messingschild
    w.quader((-0.12, 0.33, -0.172), (0.035, 0.035, 0.012), "glimm_gruen", fase=0.0)
    w.kasten(-0.17, -0.04, 0.12, 0.16, 0.008, "messing", z=-0.172, fase=0.003)


def muendungsbremse(w):
    """Mündungsbremse: Gewindehülse, vier Prallscheiben mit seitlichen Fenstern, Stege oben und unten."""
    w.rohr(-0.03, 0.08, 0.13, 0.0, "dunkel", n=16, fase=0.01)
    for i in range(4):   # Rillen der Gewindehülse
        w.rohr(-0.02 + i * 0.025, -0.01 + i * 0.025, 0.137, 0.0, "stahl", n=16, fase=0.0)
    for i in range(4):
        x = 0.08 + i * 0.13
        w.dreh([(x, 0.06), (x, 0.155), (x + 0.07, 0.155), (x + 0.07, 0.06)], "stahl", n=8, fase=0.008, ring=True, versatz=0.0)
    # Stege oben und unten verbinden die Scheiben, die Seiten bleiben offen (Fenster)
    for y in (0.115, -0.115):
        w.kasten(0.08, 0.6, y - 0.035, y + 0.035, 0.12, "stahl", fase=0.01)
    # Seele (dunkel) und Abschlussring vorn mit Bohrung
    w.dreh([(0.08, 0.045), (0.08, 0.06), (0.6, 0.06), (0.6, 0.045)], "dunkel", n=12, ring=True)
    w.dreh([(0.6, 0.05), (0.6, 0.15), (0.66, 0.15), (0.67, 0.12), (0.67, 0.05)], "stahl", n=16, fase=0.0, ring=True)
    # Kerben an den Stegen oben (Abwärtskompensator)
    for i in range(3):
        w.quader((0.17 + i * 0.13, 0.152, 0.0), (0.03, 0.012, 0.05), "dunkel", fase=0.0)


def zweibein(w):
    """Zweibein, unter dem Lauf nach vorn geklappt: Klemme, Gelenk, zwei Beine mit Auszug und Gummifüßen."""
    w.kasten(-0.13, 0.13, -0.06, 0.03, 0.16, "dunkel", fase=0.01)
    w.kasten(-0.1, 0.1, -0.1, -0.06, 0.2, "stahl", fase=0.008)
    w.bolzen(0.07, -0.1, 0.0, 0.035, 0.26, "stahl", n=12, kopf=0.006)           # Gelenkachse
    w.bolzen(-0.07, -0.02, -0.095, 0.03, 0.04, "hell", n=10, kopf=0.006)        # Klemmschraube
    for seite in (-1.0, 1.0):
        z0 = seite * 0.07
        # Bein: oberes Rohr, Auszug (dünner), Arretierung, Fuß – leicht gespreizt nach vorn
        bein = w.rohr(0.06, 0.5, 0.03, -0.12, "stahl", z=z0, n=10, fase=0.004)
        auszug = w.rohr(0.5, 0.78, 0.022, -0.12, "hell", z=z0, n=10, fase=0.004)
        ring = w.rohr(0.47, 0.52, 0.037, -0.12, "dunkel", z=z0, n=10, fase=0.004)
        fuss = w.dreh([(0.78, 0.0), (0.78, 0.04), (0.86, 0.045), (0.88, 0.0)], "gummi", y=-0.12, z=z0, n=10)
        for t in (bein, auszug, ring, fuss):
            _spreize(t, seite * 4.0, (0.06, z0))
            w.drehe(t, -3.0, (0.06, -0.12))
        # Feder am Gelenk
        w.rohr(0.02, 0.1, 0.018, -0.07, "messing", z=z0 * 0.6, n=8, fase=0.0)


def doppelmagazin(w):
    """Zwei Stangenmagazine nebeneinander, mit Gewebeband umwickelt; das zweite zeigt oben seine Patronen."""
    for z, mit_patronen in ((0.0, False), (-0.25, True)):
        w.profil([(-0.12, 0.0), (0.2, 0.0), (0.24, -0.5), (0.27, -0.98), (-0.05, -1.0), (-0.09, -0.5)], 0.22, "stahl",
                 z=z, fase=0.015)
        w.kasten(-0.08, 0.3, -1.06, -0.98, 0.26, "dunkel", z=z, fase=0.012)          # Bodenplatte
        for i in range(3):   # Sicken an der Seite
            w.kasten(-0.02 + i * 0.0, 0.18, -0.2 - i * 0.22, -0.16 - i * 0.22, 0.006, "hell", z=z - 0.113, fase=0.0)
        if mit_patronen:
            w.kasten(-0.1, 0.18, 0.0, 0.03, 0.18, "dunkel", z=z, fase=0.006)            # Lippen
            w.rohr(-0.08, 0.12, 0.045, 0.05, "messing", z=z, n=10, fase=0.0)
            w.dreh([(0.12, 0.045), (0.2, 0.0)], "messing", y=0.05, z=z, n=10)
    # Gewebeband um beide Magazine
    for y in (-0.32, -0.68):
        w.kasten(-0.12, 0.27, y - 0.06, y + 0.06, 0.52, "band", z=-0.125, fase=0.01)


def patronenschaft(w):
    """Skelettschaft aus Rohr mit Wangenstück aus Holz und einer Patronenschlaufe an der linken Seite."""
    oben = w.rohr(-1.25, 0.06, 0.05, 0.12, "stahl", n=12, fase=0.006)
    unten = w.rohr(-1.25, 0.0, 0.04, -0.12, "stahl", n=12, fase=0.006)
    w.drehe(unten, -8.0, (0.0, -0.12))
    w.kasten(-0.02, 0.06, -0.12, 0.17, 0.12, "dunkel", fase=0.01)                 # Anschluss an die Waffe
    w.kasten(-1.34, -1.24, -0.34, 0.18, 0.2, "gummi", fase=0.025)                 # Schaftkappe
    w.kasten(-1.26, -1.2, -0.3, 0.15, 0.16, "dunkel", fase=0.01)
    w.profil([(-1.05, 0.15), (-0.45, 0.15), (-0.4, 0.2), (-0.5, 0.25), (-1.05, 0.26)], 0.12, "holz", fase=0.015)
    # Patronenschlaufe: Lederband an der linken Seite, sechs Patronen stehen darin
    w.kasten(-1.02, -0.42, -0.2, -0.04, 0.02, "band", z=-0.075, fase=0.004)
    for i in range(6):
        x = -0.95 + i * 0.1
        w.dreh([(-0.1, 0.0), (-0.1, 0.028), (0.06, 0.028), (0.11, 0.0)], "messing", y=0.0, z=0.0, n=8)
        p = w.teile[-1][0]
        w.drehe(p, 90.0, (0.0, 0.0))
        w.verschiebe(p, dx=x, dy=-0.1, dz=-0.1)
    for x in (-1.0, -0.45):
        w.bolzen(x, -0.12, -0.087, 0.018, 0.012, "messing", n=8)


def salvenabzug(w):
    """Abzug mit Wahlhebel für den Dreierstoß: gebogenes Züngel, Hebel an der linken Seite, rote Marke."""
    w.profil([(-0.03, 0.03), (0.04, 0.03), (0.05, -0.05), (0.06, -0.13), (0.05, -0.2), (0.02, -0.23), (0.0, -0.2),
              (0.015, -0.13), (0.0, -0.05)], 0.05, "stahl", fase=0.008)
    w.kasten(0.0, 0.06, -0.21, -0.15, 0.07, "dunkel", fase=0.008)                 # Abzugsschuh
    w.bolzen(-0.04, 0.0, -0.05, 0.03, 0.03, "stahl", n=10, kopf=0.005)           # Achse des Wahlhebels
    w.profil([(-0.045, 0.01), (-0.12, -0.04), (-0.13, -0.025), (-0.05, 0.03)], 0.012, "dunkel", z=-0.068, fase=0.0)
    for i in range(3):
        w.quader((-0.09 + i * 0.025, 0.035, -0.07), (0.012, 0.012, 0.006), "rot", fase=0.0)


MODELLE = {
    "prisma": prisma,
    "muendungsbremse": muendungsbremse,
    "zweibein": zweibein,
    "doppelmagazin": doppelmagazin,
    "patronenschaft": patronenschaft,
    "salvenabzug": salvenabzug,
}


def _spreize(teil, grad, um):
    """Dreht ein Teil in der Draufsicht (um die Hochachse) um den Punkt um = (x, z)."""
    from mathutils import Matrix
    p = bl(um[0], 0.0, um[1])
    teil.data.transform(Matrix.Translation(p) @ Matrix.Rotation(math.radians(grad), 4, "Z") @ Matrix.Translation(-p))
    teil.data.update()


# ---------------------------------------------------------------------------------------------------------- Ausgabe

def _flaechen_uv(bm, uv_ebene, farbe_ebene, stoff, rnd):
    (u0, v0, u1, v1), farbe = STOFFE[stoff]
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        punkte = [(lp.vert.co[a], lp.vert.co[b]) for lp in f.loops]
        ma = sum(p[0] for p in punkte) / len(punkte)
        mb = sum(p[1] for p in punkte) / len(punkte)
        breite = max(abs(p[0] - ma) for p in punkte) * 2 * DICHTE
        hoehe = max(abs(p[1] - mb) for p in punkte) * 2 * DICHTE
        platz_u = max(u1 - u0 - breite, 0.0)
        platz_v = max(v1 - v0 - hoehe, 0.0)
        mu = u0 + breite / 2 + rnd() * platz_u
        mv = v0 + hoehe / 2 + rnd() * platz_v
        if u1 - u0 < 1e-6:   # Glimmen: ein Punkt im Leuchtstreifen
            mu, mv = u0, v0
        ton = 0.92 + rnd() * 0.16   # leicht ungleich je Fläche, wie Pixelstahl
        for lp in f.loops:
            p = (lp.vert.co[a], lp.vert.co[b])
            if u1 - u0 < 1e-6:
                u, v = u0, v0
            else:
                u = min(max(mu + (p[0] - ma) * DICHTE, u0), u1)
                v = min(max(mv + (p[1] - mb) * DICHTE, v0), v1)
            lp[uv_ebene].uv = (u, 1.0 - v)            # Blender zählt v von unten, glTF von oben
            lp[farbe_ebene] = (farbe[0] * ton, farbe[1] * ton, farbe[2] * ton, 1.0)


def schreiben(w, pfad, glatt=40.0):
    import random
    zufall = random.Random(w.kennung)
    bm = bmesh.new()
    uv_ebene = bm.loops.layers.uv.new("UVMap")
    farbe_ebene = bm.loops.layers.float_color.new("Farbe")
    for ob, stoff in w.teile:
        teil = bmesh.new()
        teil.from_mesh(ob.data)
        teil.normal_update()
        u = teil.loops.layers.uv.new("UVMap")
        c = teil.loops.layers.float_color.new("Farbe")
        _flaechen_uv(teil, u, c, stoff, zufall.random)
        me = bpy.data.meshes.new("tmp")
        teil.to_mesh(me)
        teil.free()
        bm.from_mesh(me)
        bpy.data.meshes.remove(me)
    for ob, _ in w.teile:
        bpy.data.objects.remove(ob, do_unlink=True)
    bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="EAR_CLIP")
    me = bpy.data.meshes.new(w.kennung)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(bpy.data.materials.new("Bunkerstahl"))
    me.shade_smooth()
    me.set_sharp_from_angle(angle=math.radians(glatt))
    for attr in [a.name for a in me.color_attributes if a.name != "Farbe"]:
        me.color_attributes.remove(me.color_attributes[attr])   # nur eine Eckfarbe (COLOR_0), sonst bleibt sie weiß
    me.color_attributes.active_color = me.color_attributes["Farbe"]
    me.color_attributes.render_color_index = 0
    ob = bpy.data.objects.new(w.kennung, me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.update()
    for o in list(bpy.context.view_layer.objects):
        o.select_set(o == ob)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.export_scene.gltf(filepath=pfad, export_format="GLB", use_selection=True, export_yup=True,
                              export_apply=True, export_texcoords=True, export_normals=True, export_tangents=False,
                              export_materials="EXPORT", export_vertex_color="ACTIVE", export_animations=False,
                              export_extras=False, export_image_format="NONE")
    _stoff_einsetzen(pfad)
    return len(me.polygons)


def _lesen(pfad):
    with open(pfad, "rb") as f:
        daten = f.read()
    laenge = struct.unpack("<I", daten[12:16])[0]
    j = json.loads(daten[20:20 + laenge])
    rest = daten[20 + laenge:]
    return j, rest


def _stoff_einsetzen(pfad):
    """Ersetzt Stoff, Texturen und Bilder durch die der Vorlage (Verweise auf die Bilder neben dem glb)."""
    vorlage, _ = _lesen(os.path.join(ZIEL, VORLAGE))
    j, rest = _lesen(pfad)
    j["materials"] = vorlage["materials"]
    j["textures"] = vorlage["textures"]
    j["images"] = vorlage["images"]
    if "samplers" in vorlage:
        j["samplers"] = vorlage["samplers"]
    for erw in vorlage.get("extensionsUsed", []):
        j.setdefault("extensionsUsed", [])
        if erw not in j["extensionsUsed"]:
            j["extensionsUsed"].append(erw)
    for netz in j["meshes"]:
        for teil in netz["primitives"]:
            teil["material"] = 0
    text = json.dumps(j, separators=(",", ":")).encode("utf-8")
    text += b" " * ((4 - len(text) % 4) % 4)
    kopf = struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + len(rest))
    with open(pfad, "wb") as f:
        f.write(kopf + struct.pack("<I4s", len(text), b"JSON") + text + rest)


def main(namen):
    for kennung in namen or list(MODELLE):
        w = Waffe(kennung)
        MODELLE[kennung](w)
        pfad = os.path.abspath(os.path.join(ZIEL, kennung + ".glb"))
        dreiecke = schreiben(w, pfad)
        print(f"{kennung}: {dreiecke} Dreiecke → {pfad}")


if __name__ == "__main__":
    main(sys.argv[1:])
