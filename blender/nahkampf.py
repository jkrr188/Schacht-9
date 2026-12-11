"""Nahkampfwaffen für Schacht 9 in Blender bauen und als glb nach spiel/assets/nahkampf/ ausgeben.

Aufruf mit Blender als Python-Modul (Python 3.13, kein Fenster nötig):
    python3 -m venv ~/.cache/schacht-9/bpy-venv
    ~/.cache/schacht-9/bpy-venv/bin/pip install bpy==5.3.1
    ~/.cache/schacht-9/bpy-venv/bin/python blender/nahkampf.py [messer machete …]
oder mit einem installierten Blender:
    blender --background --python blender/nahkampf.py -- [messer …]
Danach einmal importieren: godot --headless --path spiel --import

Raum der Waffe (Blender, Meter): Ursprung = Griffpunkt der rechten Faust, +Z am Stiel entlang zur Klinge bzw. zum Kopf
(in Godot +Y), +Y in Richtung der Schneide (in Godot -Z), ±X die flachen Seiten. Jeder Stoff heißt wie ein Eintrag in
Nahkampfmodell._stoffe (stahl, schneide, holz …); das Spiel ersetzt ihn durch die Pixel-Kacheln aus Werkstoffe, damit
die Waffen zu Händen und Schusswaffen passen. Teile mit dem Stoff „schneide“ bekommen im Spiel Blut ab.
Stil: kantig wie die Kasten-Handschuhe, aber mit echten Umrissen (geschwungene Klingen, Fasen, achteckige Stiele).
"""
import math
import sys
from pathlib import Path

import bpy      # zuerst: erst danach gibt es bmesh und mathutils
import bmesh

ZIEL = Path(__file__).resolve().parent.parent / "spiel" / "assets" / "nahkampf"

## Nur für die Vorschau in Blender und anderen Betrachtern; das Spiel setzt seine eigenen Stoffe ein.
FARBEN = {
    "stahl": (0.16, 0.165, 0.17), "schneide": (0.6, 0.61, 0.62), "rinne": (0.08, 0.08, 0.085),
    "holz": (0.44, 0.27, 0.14), "esche": (0.55, 0.4, 0.24), "nussholz": (0.3, 0.18, 0.1), "leder": (0.22, 0.14, 0.09),
    "gummi": (0.1, 0.105, 0.11), "messing": (0.62, 0.47, 0.2), "lack": (0.42, 0.07, 0.05), "warn": (0.72, 0.54, 0.08),
    "kern": (0.6, 0.88, 1.0),
}


class Modell:
    """Sammelt die Teile einer Waffe in einem Netz; jeder Stoff wird ein eigener Materialplatz."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.stoffe = []
        self.glatt = set()   # Flächen mit weicher Schattierung (runde Stiele)

    def _platz(self, stoff):
        if stoff not in self.stoffe:
            self.stoffe.append(stoff)
        return self.stoffe.index(stoff)

    def _flaeche(self, verts, stoff, glatt=False):
        f = self.bm.faces.new(verts)
        f.material_index = self._platz(stoff)
        if glatt:
            self.glatt.add(f)
        return f

    # --- Grundformen ------------------------------------------------------------------------------

    def kasten(self, groesse, ort, stoff, fase=0.0015, neigung=0.0):
        """Quader (x, y, z) mit gefasten Kanten; neigung dreht um X (Grad)."""
        erg = bmesh.ops.create_cube(self.bm, size=1.0)
        verts = erg["verts"]
        bmesh.ops.scale(self.bm, vec=groesse, verts=verts)
        flaechen = list({f for v in verts for f in v.link_faces})
        for f in flaechen:
            f.material_index = self._platz(stoff)
        if fase > 0.0:
            kanten = list({e for v in verts for e in v.link_edges})
            fase = min(fase, min(groesse) * 0.3)
            neu = bmesh.ops.bevel(self.bm, geom=verts + kanten, offset=fase, segments=1, affect="EDGES",
                                  clamp_overlap=True, material=self._platz(stoff))
            verts = list({v for f in neu["faces"] for v in f.verts} | set(v for v in verts if v.is_valid))
        verts = [v for v in verts if v.is_valid]
        if neigung:
            bmesh.ops.rotate(self.bm, verts=verts, cent=(0, 0, 0), matrix=_dreh_x(neigung))
        bmesh.ops.translate(self.bm, vec=ort, verts=verts)

    def profil(self, punkte, stoff, achse="x", mitte=0.0):
        """Umriss in der Ebene quer zur achse, mit eigener Dicke je Punkt hochgezogen: punkte = [(a, b, dicke)].
        achse x: (a, b) = (y, z); achse y: (a, b) = (x, z)."""
        if _flaeche_2d(punkte) < 0.0:
            punkte = list(reversed(punkte))
        vorn, hinten = [], []
        for a, b, d in punkte:
            for liste, s in ((vorn, 1.0), (hinten, -1.0)):
                if achse == "x":
                    liste.append(self.bm.verts.new((mitte + s * d * 0.5, a, b)))
                else:
                    liste.append(self.bm.verts.new((a, mitte - s * d * 0.5, b)))
        n = len(punkte)
        neu = [self._flaeche(vorn, stoff), self._flaeche(list(reversed(hinten)), stoff)]
        for i in range(n):
            j = (i + 1) % n
            self._flaeche([vorn[j], vorn[i], hinten[i], hinten[j]], stoff)
        bmesh.ops.triangulate(self.bm, faces=neu, quad_method="BEAUTY", ngon_method="EAR_CLIP")

    def band(self, linie, breiten, dicken, stoff, achse="x", spitz=False):
        """Gebogener Streifen entlang einer Mittellinie [(a, b)] mit Breite und Dicke je Punkt (siehe profil)."""
        oben, unten = [], []
        for i, (a, b) in enumerate(linie):
            a0, b0 = linie[max(i - 1, 0)]
            a1, b1 = linie[min(i + 1, len(linie) - 1)]
            ta, tb = a1 - a0, b1 - b0
            l = math.hypot(ta, tb) or 1.0
            na, nb = -tb / l, ta / l
            w = breiten[i] * 0.5
            if spitz and i == len(linie) - 1:
                w = 0.0
            oben.append((a + na * w, b + nb * w, dicken[i]))
            unten.append((a - na * w, b - nb * w, dicken[i]))
        if spitz:
            unten.pop()
        self.profil(oben + list(reversed(unten)), stoff, achse)

    def ringe(self, schnitte, stoff, ecken=8, ort=(0.0, 0.0), achse="z", deckel=None, glatt=True):
        """Stiel aus Ringen: schnitte = [(höhe, halbmesser_x, halbmesser_y)], achteckig, Ecken auf den Achsen versetzt.
        achse y legt den Stiel quer (Hammerkopf): dann ist höhe die y-Lage und ort = (x, z)."""
        ringe = []
        for h, rx, ry in schnitte:
            ring = []
            for k in range(ecken):
                w = (k + 0.5) / ecken * math.tau
                p, q = math.cos(w) * rx, math.sin(w) * ry
                if achse == "z":
                    ring.append(self.bm.verts.new((ort[0] + p, ort[1] + q, h)))
                else:
                    ring.append(self.bm.verts.new((ort[0] + p, h, ort[1] + q)))
            ringe.append(ring)
        for r0, r1 in zip(ringe, ringe[1:]):
            for k in range(ecken):
                m = (k + 1) % ecken
                self._flaeche([r0[k], r0[m], r1[m], r1[k]], stoff, glatt)
        kappe = deckel or stoff
        self._flaeche(list(reversed(ringe[0])), kappe)
        self._flaeche(ringe[-1], kappe)

    def niete(self, ort, halbmesser, laenge, stoff):
        """Kurzer achteckiger Stift quer durch (entlang X)."""
        x, y, z = ort
        ring = []
        for s in (-1.0, 1.0):
            r = []
            for k in range(8):
                w = (k + 0.5) / 8 * math.tau
                r.append(self.bm.verts.new((x + s * laenge * 0.5, y + math.cos(w) * halbmesser, z + math.sin(w) * halbmesser)))
            ring.append(r)
        for k in range(8):
            m = (k + 1) % 8
            self._flaeche([ring[0][k], ring[0][m], ring[1][m], ring[1][k]], stoff)
        self._flaeche(list(reversed(ring[0])), stoff)
        self._flaeche(ring[1], stoff)

    def klinge(self, ruecken, innen, schneide, spitze, d_ruecken, d_innen, stoff="stahl"):
        """Klinge aus Körper (Rücken bis Innenlinie) und blank geschliffenem Streifen (Innenlinie bis Schneide).
        Alle Linien laufen vom Heft zur Spitze; die Dicke nimmt zur Schneide hin ab."""
        d_kante = 0.0012
        koerper = [(a, b, d_ruecken) for a, b in ruecken[:1]] + [(a, b, d_innen) for a, b in innen] \
            + [(spitze[0], spitze[1], 0.001)] + [(a, b, d_ruecken) for a, b in reversed(ruecken[1:])]
        streifen = [(a, b, d_innen) for a, b in innen[:1]] + [(a, b, d_kante) for a, b in schneide] \
            + [(spitze[0], spitze[1], 0.001)] + [(a, b, d_innen) for a, b in reversed(innen[1:])]
        self.profil(koerper, stoff)
        self.profil(streifen, "schneide")

    # --- Ausgabe ----------------------------------------------------------------------------------

    def ausgeben(self, datei):
        bm = self.bm
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.00001)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        uv = bm.loops.layers.uv.new("UVMap")
        for f in bm.faces:
            f.smooth = f in self.glatt
            n = f.normal
            achse = max(range(3), key=lambda i: abs(n[i]))
            for loop in f.loops:
                p = loop.vert.co
                a, b = [(p.y, p.z), (p.x, p.z), (p.x, p.y)][achse]
                loop[uv].uv = (a * 8.0, b * 8.0)
        netz = bpy.data.meshes.new(self.name)
        bm.to_mesh(netz)
        bm.free()
        for stoff in self.stoffe:
            m = bpy.data.materials.get(stoff) or bpy.data.materials.new(stoff)
            m.diffuse_color = (*FARBEN.get(stoff, (0.5, 0.5, 0.5)), 1.0)
            netz.materials.append(m)
        objekt = bpy.data.objects.new(self.name, netz)
        bpy.context.scene.collection.objects.link(objekt)
        for o in bpy.context.scene.objects:
            o.select_set(o == objekt)
        bpy.context.view_layer.objects.active = objekt
        datei.parent.mkdir(parents=True, exist_ok=True)
        bpy.ops.export_scene.gltf(filepath=str(datei), export_format="GLB", use_selection=True, export_apply=True,
                                  export_yup=True, export_texcoords=True, export_normals=True, export_materials="EXPORT",
                                  export_cameras=False, export_lights=False, export_extras=False, export_animations=False)
        bpy.data.objects.remove(objekt)
        bpy.data.meshes.remove(netz)


def _dreh_x(grad):
    from mathutils import Matrix
    return Matrix.Rotation(math.radians(grad), 3, "X")


def _flaeche_2d(punkte):
    s = 0.0
    for i in range(len(punkte)):
        a0, b0 = punkte[i][0], punkte[i][1]
        a1, b1 = punkte[(i + 1) % len(punkte)][0], punkte[(i + 1) % len(punkte)][1]
        s += a0 * b1 - a1 * b0
    return s * 0.5


def _versatz(linie, weite):
    """Linie [(a, b)] um weite zur linken Seite (in Laufrichtung) versetzt."""
    erg = []
    for i, (a, b) in enumerate(linie):
        a0, b0 = linie[max(i - 1, 0)]
        a1, b1 = linie[min(i + 1, len(linie) - 1)]
        ta, tb = a1 - a0, b1 - b0
        l = math.hypot(ta, tb) or 1.0
        erg.append((a - tb / l * weite, b + ta / l * weite))
    return erg


def _stiel_wicklung(m, von, bis, rx, ry, stoff, stuecke, zugabe=0.0025):
    """Wicklung (Leder, Gummi) aus kurzen, leicht gewölbten Ringen über den Stiel."""
    lang = (bis - von) / stuecke
    for i in range(stuecke):
        a = von + i * lang
        b = a + lang
        m.ringe([(a, rx + zugabe * 0.5, ry + zugabe * 0.5), (a + lang * 0.25, rx + zugabe, ry + zugabe),
                 (b - lang * 0.25, rx + zugabe, ry + zugabe), (b, rx + zugabe * 0.5, ry + zugabe * 0.5)], stoff)


# --- Die Waffen -------------------------------------------------------------------------------------

def messer():
    """Grubenmesser: kurze Klinge mit Blutrinne und Sägerücken, Faustbügel, Nussholzgriff mit Fingermulden, Messingknauf."""
    m = Modell("messer")
    m.profil([(-0.013, -0.07, 0.023), (-0.0145, -0.04, 0.025), (-0.0135, -0.005, 0.025), (-0.012, 0.03, 0.023),
              (0.012, 0.03, 0.023), (0.0145, 0.016, 0.025), (0.0105, 0.004, 0.024), (0.015, -0.009, 0.025),
              (0.0105, -0.022, 0.024), (0.015, -0.036, 0.025), (0.012, -0.07, 0.023)], "nussholz")
    m.kasten((0.029, 0.034, 0.016), (0, 0.0, -0.078), "messing", 0.003)
    m.kasten((0.03, 0.074, 0.012), (0, 0.006, 0.036), "stahl", 0.002)
    m.band([(0.038, 0.032), (0.045, 0.005), (0.043, -0.035), (0.034, -0.065), (0.015, -0.078)],
           [0.007] * 5, [0.009] * 5, "stahl")
    ruecken = [(-0.011, 0.042), (-0.011, 0.172), (-0.006, 0.197)]
    schneide = [(0.02, 0.042), (0.02, 0.15), (0.017, 0.177), (0.01, 0.2)]
    innen = [(0.013, 0.042), (0.013, 0.148), (0.0105, 0.171), (0.004, 0.191)]
    m.klinge(ruecken, innen, schneide, (0.0, 0.224), 0.0068, 0.0045)
    m.profil([(-0.0045, 0.062, 0.0068), (-0.0005, 0.06, 0.0066), (-0.0005, 0.148, 0.0066), (-0.0045, 0.15, 0.0068)], "rinne")
    saege = [(-0.0105, 0.07)]
    for i in range(6):
        z = 0.072 + i * 0.011
        saege += [(-0.0165, z + 0.004), (-0.0105, z + 0.011)]
    saege += [(-0.008, 0.138), (-0.008, 0.07)]   # Fuß der Zähne steckt im Rücken
    m.profil([(a, b, 0.006) for a, b in saege], "stahl")
    return m


def machete():
    """Machete: lange, vorn breitere Klinge, Nussholzgriff mit Messingnieten, Hakenknauf, Stahlzwinge."""
    m = Modell("machete")
    m.profil([(-0.016, 0.042, 0.025), (-0.0165, 0.0, 0.027), (-0.015, -0.045, 0.027), (-0.013, -0.066, 0.025),
              (0.015, -0.064, 0.025), (0.0175, -0.03, 0.027), (0.0165, 0.01, 0.027), (0.016, 0.042, 0.025)], "nussholz")
    m.profil([(-0.014, -0.064, 0.012), (0.004, -0.07, 0.012), (0.022, -0.08, 0.012), (0.032, -0.073, 0.012),
              (0.024, -0.063, 0.012), (0.012, -0.058, 0.012), (-0.014, -0.056, 0.012)], "stahl")
    for z in (-0.04, -0.008, 0.024):
        m.niete((0, 0.0, z), 0.0042, 0.029, "messing")
    m.kasten((0.016, 0.042, 0.022), (0, 0.0, 0.053), "stahl", 0.003)
    ruecken = [(-0.021, 0.062), (-0.021, 0.42), (-0.016, 0.452), (-0.006, 0.47)]
    schneide = [(0.022, 0.062), (0.028, 0.2), (0.036, 0.32), (0.04, 0.39), (0.036, 0.44), (0.024, 0.466)]
    innen = [(0.014, 0.062), (0.02, 0.2), (0.0275, 0.32), (0.031, 0.386), (0.027, 0.428), (0.015, 0.454)]
    m.klinge(ruecken, innen, schneide, (0.006, 0.479), 0.0058, 0.0036)
    m.profil([(-0.0165, 0.09, 0.0062), (-0.012, 0.087, 0.006), (-0.012, 0.31, 0.006), (-0.0165, 0.314, 0.0062)], "rinne")
    return m


def feueraxt():
    """Feueraxt: ovaler Holzstiel mit Knauf und Lederwicklung, roter Kopf mit blank geschliffener Schneide und Dorn."""
    m = Modell("feueraxt")
    m.ringe([(-0.226, 0.0165, 0.021), (-0.212, 0.0175, 0.022), (-0.195, 0.014, 0.017), (0.1, 0.0135, 0.0165),
             (0.33, 0.0145, 0.0185), (0.448, 0.0155, 0.0195)], "holz")
    m.ringe([(-0.238, 0.0165, 0.02), (-0.226, 0.018, 0.022)], "stahl", glatt=False)
    _stiel_wicklung(m, -0.19, -0.075, 0.0138, 0.0168, "leder", 5)
    # Kopf: Auge, Blatt bis zur Schneide, Dorn nach hinten
    m.kasten((0.036, 0.064, 0.082), (0, 0.0, 0.405), "lack", 0.004)
    # Blatt: erst so hoch wie das Auge, dann in einem Bogen zur langen Schneide ausgestellt
    innen = [(0.146, 0.322), (0.152, 0.36), (0.154, 0.405), (0.152, 0.45), (0.146, 0.488)]
    schneide = [(0.162, 0.313), (0.169, 0.358), (0.171, 0.405), (0.169, 0.452), (0.162, 0.497)]
    m.profil([(0.03, 0.368, 0.03), (0.07, 0.362, 0.02), (0.11, 0.347, 0.012)] + [(a, b, 0.007) for a, b in innen]
             + [(0.11, 0.462, 0.012), (0.07, 0.448, 0.02), (0.03, 0.442, 0.03)], "lack")
    m.profil([(a, b, 0.007) for a, b in innen[::-1]] + [(a, b, 0.0015) for a, b in schneide], "schneide")
    # Dorn: kurz, kräftig, die Spitze leicht nach unten
    m.profil([(-0.03, 0.372, 0.03), (-0.068, 0.384, 0.022), (-0.1, 0.394, 0.013), (-0.126, 0.399, 0.004),
              (-0.104, 0.411, 0.012), (-0.07, 0.425, 0.022), (-0.03, 0.44, 0.03)], "lack")
    m.kasten((0.04, 0.07, 0.01), (0, 0.0, 0.449), "stahl", 0.002)
    m.kasten((0.04, 0.07, 0.01), (0, 0.0, 0.361), "stahl", 0.002)
    return m


def keilhaue():
    """Keilhaue: Eschenstiel mit Warnband und Lederwicklung, gebogene Spitze nach vorn, Meißel nach hinten."""
    m = Modell("keilhaue")
    m.ringe([(-0.212, 0.017, 0.02), (-0.195, 0.0145, 0.0175), (0.15, 0.0145, 0.017), (0.38, 0.016, 0.0185),
             (0.452, 0.016, 0.0185)], "esche")
    m.ringe([(-0.222, 0.0165, 0.0195), (-0.212, 0.0185, 0.021)], "stahl", glatt=False)
    _stiel_wicklung(m, -0.19, -0.075, 0.0145, 0.0172, "leder", 5)
    for i, stoff in enumerate(("warn", "gummi", "warn")):
        z = 0.25 + i * 0.02
        m.ringe([(z, 0.0165, 0.019), (z + 0.02, 0.0165, 0.019)], stoff)
    m.kasten((0.046, 0.058, 0.07), (0, 0.0, 0.42), "stahl", 0.005)
    # Spitze: Bogen nach vorn unten, wird schmaler und dünner, ganz vorn blank
    linie = [(0.026 + s * 0.195, 0.426 - 0.05 * s * s) for s in [i / 10 for i in range(11)]]
    breiten = [0.038 * (1 - s) + 0.007 * s for s in [i / 10 for i in range(11)]]
    dicken = [0.032 * (1 - s) + 0.007 * s for s in [i / 10 for i in range(11)]]
    m.band(linie[:9], breiten[:9], dicken[:9], "stahl")
    m.band(linie[8:], breiten[8:], dicken[8:], "schneide", spitz=True)
    # Meißel nach hinten: wird flacher und breiter
    linie = [(-0.026 - s * 0.11, 0.425 + 0.006 * s) for s in [i / 6 for i in range(7)]]
    m.band(linie[:6], [0.036 + 0.012 * i / 6 for i in range(6)], [0.03 - 0.02 * i / 6 for i in range(6)], "stahl")
    m.band(linie[5:], [0.046, 0.05], [0.013, 0.0035], "schneide")
    return m


def vorschlaghammer():
    """Vorschlaghammer: langer Eschenstiel mit geripptem Gummigriff und Schutzhülse, achteckiger Kopf mit blanken Bahnen."""
    m = Modell("vorschlaghammer")
    m.ringe([(-0.236, 0.0175, 0.02), (-0.22, 0.0155, 0.0178), (0.2, 0.015, 0.0172), (0.34, 0.016, 0.0185),
             (0.51, 0.016, 0.0185)], "esche")
    m.ringe([(-0.248, 0.017, 0.0195), (-0.236, 0.0195, 0.0215)], "stahl", glatt=False)
    rippen = []
    for i in range(15):
        z = -0.232 + i * 0.0115
        rippen += [(z, 0.0182, 0.0205), (z + 0.004, 0.0196, 0.0219), (z + 0.0075, 0.0196, 0.0219)]
    rippen.append((-0.232 + 15 * 0.0115, 0.0182, 0.0205))
    m.ringe(rippen, "gummi")
    m.ringe([(0.33, 0.0182, 0.0205), (0.338, 0.0192, 0.0215), (0.408, 0.0192, 0.0215), (0.414, 0.0182, 0.0205)], "stahl", glatt=False)
    # Kopf quer (entlang Y), achteckig, die Bahnen vorn und hinten blank geschlagen
    m.ringe([(-0.112, 0.041, 0.041), (-0.104, 0.05, 0.05), (-0.03, 0.05, 0.05)], "stahl", ort=(0.0, 0.46), achse="y",
            deckel="schneide", glatt=False)
    m.ringe([(-0.03, 0.0515, 0.0515), (0.03, 0.0515, 0.0515)], "lack", ort=(0.0, 0.46), achse="y", glatt=False)
    m.ringe([(0.03, 0.05, 0.05), (0.104, 0.05, 0.05), (0.112, 0.041, 0.041)], "stahl", ort=(0.0, 0.46), achse="y",
            deckel="schneide", glatt=False)
    m.kasten((0.03, 0.034, 0.006), (0, 0.0, 0.511), "holz", 0.001)
    return m


def stimmgabel():
    """Stimmgabel aus dem Stimmwerk: gerippter Griff, glimmender Kern im Käfig, Joch und zwei singende Zinken."""
    m = Modell("stimmgabel")
    rippen = [(-0.066, 0.0155, 0.0155)]
    for i in range(8):
        z = -0.064 + i * 0.0135
        rippen += [(z + 0.003, 0.0165, 0.0165), (z + 0.01, 0.0165, 0.0165), (z + 0.0135, 0.0152, 0.0152)]
    m.ringe(rippen, "gummi")
    for z in (-0.072, 0.05):
        m.ringe([(z - 0.006, 0.0185, 0.0185), (z + 0.006, 0.0185, 0.0185)], "messing", glatt=False)
    m.ringe([(0.056, 0.0095, 0.0095), (0.155, 0.0095, 0.0095)], "stahl")
    m.ringe([(0.088, 0.013, 0.013), (0.136, 0.013, 0.013)], "kern")
    for z in (0.082, 0.142):
        m.ringe([(z - 0.004, 0.02, 0.02), (z + 0.004, 0.02, 0.02)], "stahl", glatt=False)
    for x, y in ((0.0165, 0.0), (-0.0165, 0.0), (0.0, 0.0165), (0.0, -0.0165)):
        m.kasten((0.004, 0.004, 0.06), (x, y, 0.112), "stahl", 0.0)
    # Joch: U-Bogen in der Ebene der Zinken (X, Z), dann die Zinken mit blanker Innenseite und glimmender Außenbahn
    bogen = [(0.041 * math.cos(w), 0.19 + 0.041 * math.sin(w)) for w in [math.pi + i / 10 * math.pi for i in range(11)]]
    m.band(bogen, [0.022] * 11, [0.026] * 11, "stahl", achse="y")
    for s in (-1.0, 1.0):
        m.kasten((0.022, 0.026, 0.33), (s * 0.041, 0.0, 0.355), "stahl", 0.002)
        m.kasten((0.016, 0.02, 0.012), (s * 0.041, 0.0, 0.525), "stahl", 0.002)
        m.kasten((0.003, 0.02, 0.3), (s * 0.0295, 0.0, 0.355), "schneide", 0.0)
        m.kasten((0.003, 0.007, 0.26), (s * 0.0525, 0.0, 0.355), "kern", 0.0)
    return m


WAFFEN = {"messer": messer, "machete": machete, "feueraxt": feueraxt, "keilhaue": keilhaue,
          "vorschlaghammer": vorschlaghammer, "stimmgabel": stimmgabel}


def main():
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    wahl = [a for a in args if a in WAFFEN] or list(WAFFEN)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for name in wahl:
        m = WAFFEN[name]()
        flaechen = len(m.bm.faces)
        m.ausgeben(ZIEL / (name + ".glb"))
        print("%-16s %4d Flächen  %s" % (name, flaechen, ", ".join(m.stoffe)))


if __name__ == "__main__":
    main()
