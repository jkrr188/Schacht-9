"""Die Ausbauteile der Waffen-Endbilder von Schacht 9 (Umbau „Langzeitspaß“) als Blender-Modelle:

    python3 blender/endbilder.py [kennung …]          (pip-Modul bpy 5.3.1 wie schusswaffen.py; ohne Kennung: alle)

Schreibt spiel/assets/waffen/endbild/<kennung>_<ausbau>.glb (Ausbau 1 = ab Stufe IV, 2 = ab VII, 3 = ab X). Jeder Ausbau
ist vollständig (er ersetzt den vorigen). Die Maße sind die der Waffenmodelle in spiel/assets/waffen/*.glb (Bunkerstahl):
Griff am Ursprung, Lauf längs x, y oben, z Seite (−z = linke Seite, die man in der Hand sieht).

Ein glb enthält mehrere Knoten. Der Anfang des Namens sagt waffen/endbild.gd, was der Knoten tut (fest, dreh, lauf,
pump, balg, stoss, zeiger, zug, ton0 …), sein Ursprung ist der Drehpunkt. Die Flächen heißen nach ihrem Stoff
(stahl, dunkel, hell, zinn, messing, kupfer, holz, leder, gummi, gelb, schwarz, email, rot, kristall, glut, lampe, glas).

Stil: dunkler Stahl, Holz, Messing; Kristall nur als Akzent. Jede Waffe hat ihre eigene Idee, keine Einheitsteile.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402  (vor bmesh)
import bmesh  # noqa: E402

from schusswaffen_baukasten import Waffe, bl  # noqa: E402

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "spiel", "assets", "waffen", "endbild")


class Ausbau(Waffe):
    """Baukasten der Schusswaffen, dazu Gruppen: Alles, was nach gruppe() gebaut wird, landet in einem eigenen Knoten."""

    def __init__(self, kennung):
        super().__init__(kennung)
        self.gruppen = [("fest", (0.0, 0.0, 0.0))]
        self._ab = [0]

    def gruppe(self, name, punkt=(0.0, 0.0, 0.0)):
        """Beginnt einen Knoten; punkt = sein Ursprung (Drehpunkt) in Modellmaßen."""
        self.gruppen.append((name, punkt))
        self._ab.append(len(self.teile))

    def ring(self, x0, x1, innen, aussen, stoff, y=0.0, z=0.0, n=16):
        return self.dreh([(x0, innen), (x0, aussen), (x1, aussen), (x1, innen)], stoff, y=y, z=z, n=n, ring=True)

    def schreiben(self, pfad, glatt=40.0):
        """Ein Objekt je Gruppe (Ursprung am Drehpunkt), eine Fläche je Stoff, alles in ein glb."""
        grenzen = self._ab + [len(self.teile)]
        objekte = []
        dreiecke = 0
        for nr, (name, punkt) in enumerate(self.gruppen):
            teile = self.teile[grenzen[nr]:grenzen[nr + 1]]
            if not teile:
                continue
            stoffe = []
            for _, stoff in teile:
                if stoff not in stoffe:
                    stoffe.append(stoff)
            bm = bmesh.new()
            for ob, stoff in teile:
                vorher = len(bm.faces)
                bm.from_mesh(ob.data)
                bm.faces.ensure_lookup_table()
                for i in range(vorher, len(bm.faces)):
                    bm.faces[i].material_index = stoffe.index(stoff)
            bmesh.ops.triangulate(bm, faces=bm.faces, quad_method="BEAUTY", ngon_method="EAR_CLIP")
            ursprung = bl(*punkt)
            bmesh.ops.translate(bm, verts=bm.verts, vec=-ursprung)
            me = bpy.data.meshes.new(name)
            bm.to_mesh(me)
            bm.free()
            for stoff in stoffe:
                me.materials.append(bpy.data.materials.get(stoff) or bpy.data.materials.new(stoff))
            me.shade_smooth()
            me.set_sharp_from_angle(angle=math.radians(glatt))
            neu = bpy.data.objects.new(name, me)
            neu.location = ursprung
            bpy.context.scene.collection.objects.link(neu)
            objekte.append(neu)
            dreiecke += len(me.polygons)
        for ob, _ in self.teile:
            bpy.data.objects.remove(ob, do_unlink=True)
        os.makedirs(os.path.dirname(pfad), exist_ok=True)
        bpy.context.view_layer.update()
        for o in list(bpy.context.view_layer.objects):
            o.select_set(o in objekte)
        bpy.context.view_layer.objects.active = objekte[0]
        bpy.ops.export_scene.gltf(filepath=pfad, export_format="GLB", use_selection=True, export_yup=True,
                                  export_apply=True, export_texcoords=False, export_normals=True, export_tangents=False,
                                  export_materials="EXPORT", export_animations=False, export_extras=False,
                                  export_image_format="NONE")
        return dreiecke, len(objekte)


def band(w, x0, x1, punkte, stoff="stahl", dicke=0.03, niet="messing"):
    """Laufschelle: Platte quer um mehrere Rohre. punkte = [(y, z, r), …]; je Rohr ein Ring, dazwischen Stege."""
    for y, z, r in punkte:
        w.ring(x0, x1, r, r + dicke, stoff, y=y, z=z, n=18)
    for (y0, z0, r0), (y1, z1, r1) in zip(punkte, punkte[1:]):
        if abs(z0 - z1) < 1e-6:   # übereinander: Steg in der Mitte
            unten, oben = (y0 + r0, y1 - r1) if y0 < y1 else (y1 + r1, y0 - r0)
            if oben - unten > 0.004:
                w.kasten(x0, x1, unten - 0.01, oben + 0.01, 0.09, stoff, z=z0, fase=0.004)
        else:
            w.quader(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (x1 - x0, 0.06, abs(z1 - z0) - r0 - r1 + 0.03), stoff,
                     fase=0.004)
    if niet:
        y, z, r = punkte[0]
        for s in (-1, 1):
            w.niete((x0 + x1) / 2, y, z + s * (r + dicke), niet, r=0.018, hoehe=0.01)


# ---------------------------------------------------------------------------------------------------------- Schrotorgel
# Pumpgun (Bunkerstahl): Lauf y 0.21 r 0.10 von x 0.95 bis 3.07, Röhrenmagazin y −0.04 r 0.08 bis x 2.67,
# Vorderschaft x 1.13 … 2.06, Gehäuse x −0.27 … 1.02 / y −0.11 … 0.32 / z ±0.2, Visierlinie y 0.52.

LAUF_Y = 0.21
UNTEN_Y = -0.045


def pfeife(w, fuss, ende, y, z, r, seite, stoff="zinn", ton=""):
    """Orgelpfeife längs x: kegeliger Fuß, Körper mit offener Mündung, Aufschnitt (Labium) nach außen mit einer
    Kristallzunge darin, Stimmring aus Messing unter der Mündung. seite = ±1: wohin der Aufschnitt zeigt (z)."""
    koerper = w.dreh([(fuss, 0.0), (fuss, r * 0.42), (fuss + 0.2, r), (ende, r), (ende, r * 0.8), (ende - 0.3, r * 0.8),
                      (ende - 0.3, 0.0)], stoff, y=y, z=z, n=18)
    w.schneide(koerper, w.kasten(fuss + 0.26, fuss + 0.4, y - r * 0.62, y + r * 0.62, r, "stahl", z=z + seite * r,
                                 fase=0.0, behalten=False))
    # Oberlabium: angeschrägte Lippe über dem Aufschnitt, Bärte links und rechts davon
    w.profil([(fuss + 0.4, y - r * 0.6), (fuss + 0.52, y - r * 0.3), (fuss + 0.52, y + r * 0.3), (fuss + 0.4, y + r * 0.6)],
             0.012, "messing", z=z + seite * (r + 0.004), fase=0.003)
    for s in (-1, 1):
        w.kasten(fuss + 0.24, fuss + 0.42, y + s * r * 0.62 - 0.012, y + s * r * 0.62 + 0.012, 0.035, "messing",
                 z=z + seite * (r + 0.008), fase=0.004)
    w.ring(ende - 0.16, ende - 0.1, r, r + 0.014, "messing", y=y, z=z, n=18)          # Stimmring
    w.ring(fuss + 0.2, fuss + 0.23, r, r + 0.008, "messing", y=y, z=z, n=18)          # Naht am Fuß
    return (fuss + 0.27, fuss + 0.39, y, z + seite * r * 0.5, r)


def zunge(w, daten, stoff="kristall"):
    """Kristallzunge im Aufschnitt einer Pfeife (siehe pfeife)."""
    x0, x1, y, z, r = daten
    w.kasten(x0, x1, y - r * 0.55, y + r * 0.55, r * 0.5, stoff, z=z, fase=0.006)


def zweiter_lauf(w, kristall=False):
    """Ausbau 1: der zweite Lauf unter dem ersten (das Röhrenmagazin wird zum Lauf), Schellen, Kronen an den Mündungen."""
    w.rohr(2.07, 3.07, 0.1, UNTEN_Y, "stahl", bohrung=0.068, tiefe=0.35, n=20)
    for y in (LAUF_Y, UNTEN_Y):
        w.ring(2.99, 3.085, 0.1, 0.122, "messing", y=y, n=20)                           # Mündungskrone
        w.ring(2.94, 2.99, 0.1, 0.112, "stahl", y=y, n=20)
    paar = [(UNTEN_Y, 0.0, 0.1), (LAUF_Y, 0.0, 0.1)]
    band(w, 2.72, 2.84, paar)
    band(w, 2.14, 2.24, paar)
    # Lüftungsschiene links und rechts zwischen den Läufen
    for s in (-1, 1):
        schiene = w.kasten(2.26, 2.70, 0.05, 0.115, 0.014, "dunkel", z=s * 0.075, fase=0.003)
        w.schneide(schiene, *[w.kasten(2.30 + i * 0.1, 2.36 + i * 0.1, 0.065, 0.1, 0.05, "stahl", z=s * 0.075, fase=0.0,
                                       behalten=False) for i in range(4)])


def windlade(w, x0, x1):
    """Pfeifenstock: Holzblock mit Messingbeschlag vor dem Vorderschaft, in dem die Pfeifen stecken."""
    w.profil([(x0, -0.17), (x1, -0.17), (x1 + 0.03, -0.13), (x1 + 0.03, 0.31), (x1, 0.345), (x0, 0.345)], 0.62, "holz",
             fase=0.03, seg=2)
    w.kasten(x0 - 0.012, x0 + 0.03, -0.185, 0.36, 0.64, "messing", fase=0.008)
    for s in (-1, 1):
        for y in (-0.1, 0.28):
            w.niete((x0 + x1) / 2 + 0.01, y, s * 0.31, "messing", r=0.02, hoehe=0.012)


def blasebalg(w):
    """Keilbalg unter dem Schaft: zwei Holzdeckel, dazwischen Lederfalten, Windrohr aus Messing nach vorn."""
    gelenk = (-0.52, -0.2)
    w.gruppe("balg", (gelenk[0], gelenk[1], 0.0))

    def strahl(winkel, laenge):
        a = math.radians(winkel)
        return gelenk[0] - math.cos(a) * laenge, gelenk[1] - math.sin(a) * laenge

    winkel = [14.0, 19.0, 24.0, 29.0, 34.0]
    for i, (a0, a1) in enumerate(zip(winkel, winkel[1:])):
        w.profil([gelenk, strahl(a0, 0.86), strahl(a1, 0.86)], 0.30 if i % 2 == 0 else 0.22, "leder", fase=0.01)
    w.profil([gelenk, strahl(34.0, 0.9), strahl(37.5, 0.9), (gelenk[0] + 0.02, gelenk[1] - 0.035)], 0.34, "holz",
                     fase=0.012)
    for l in (0.3, 0.6, 0.84):
        x, y = strahl(36.0, l)
        for s in (-1, 1):
            w.niete(x, y, s * 0.17, "messing", r=0.016, hoehe=0.01)
    w.gruppe("fest")
    w.profil([(gelenk[0] + 0.03, gelenk[1] + 0.03), strahl(11.0, 0.9), strahl(14.0, 0.9), gelenk], 0.34, "holz", fase=0.012)
    w.bolzen(gelenk[0], gelenk[1] - 0.005, 0.0, 0.035, 0.4, "messing", n=10, kopf=0.008)   # Gelenkstift
    # Windrohr: vom Balg unter dem Gehäuse nach vorn zur Windlade
    w.rohr(-0.5, 0.12, 0.028, -0.2, "messing", z=-0.13, n=10, fase=0.0)
    w.ring(-0.3, -0.26, 0.028, 0.04, "kupfer", y=-0.2, z=-0.13, n=10)


def schrotorgel(w, ausbau):
    zweiter_lauf(w)
    if ausbau == 1:
        return
    # Ausbau 2: zwei Pfeifen an den Seiten (vier Läufe), Pfeifenstock, Blasebalg am Schaft
    # Ausbau 3: je Seite zwei Pfeifen (sechs), gestaffelt wie ein Orgelprospekt, dazu der Registerzug
    windlade(w, 2.08, 2.2)
    if ausbau == 2:
        reihen = [(0.085, -0.205, 0.078, 3.5, -1, ""), (0.085, 0.205, 0.078, 3.2, 1, "")]
    else:
        reihen = [(0.2, -0.2, 0.07, 3.66, -1, "ton0"), (0.2, 0.2, 0.07, 3.46, 1, "ton0"),
                  (0.02, -0.2, 0.084, 3.26, -1, "ton2"), (0.02, 0.2, 0.084, 3.06, 1, "ton2")]
    zungen = []
    for y, z, r, ende, seite, ton in reihen:
        zungen.append((ton, pfeife(w, 2.2, ende, y, z, r, seite)))
    # Schelle, die Läufe und Pfeifen vorn zusammenhält
    w.kasten(2.74, 2.82, 0.07, 0.11, 0.5, "stahl", fase=0.006)
    for y, z, r, ende, seite, ton in reihen:
        w.ring(2.74, 2.82, r, r + 0.02, "stahl", y=y, z=z, n=18)
    blasebalg(w)
    if ausbau == 2:
        for _, daten in zungen:
            zunge(w, daten)
        return
    # Registerzug: Messingschiene links oben am Gehäuse, darauf drei Emailknöpfe; der Zug selbst rastet je Register
    w.kasten(0.08, 0.92, 0.2, 0.3, 0.02, "messing", z=-0.215, fase=0.006)
    for x in (0.74, 0.5, 0.26):
        w.bolzen(x, 0.25, -0.235, 0.036, 0.03, "email", n=14, kopf=0.008)
    for ton in ("ton0", "ton1", "ton2"):
        w.gruppe(ton)
        for t, daten in zungen:
            if t == ton:
                zunge(w, daten)
        x = {"ton0": 0.74, "ton1": 0.5, "ton2": 0.26}[ton]
        w.bolzen(x, 0.25, -0.255, 0.016, 0.02, "kristall", n=10, kopf=0.006)             # Juwel im Registerknopf
        if ton == "ton1":   # die beiden Läufe selbst: Kristallring in den Mündungen
            for y in (LAUF_Y, UNTEN_Y):
                w.ring(3.03, 3.075, 0.07, 0.098, "kristall", y=y, n=20)
    w.gruppe("zug", (0.0, 0.0, 0.0))
    w.rohr(-0.2, 0.86, 0.022, 0.37, "messing", z=-0.2, n=10, fase=0.0)
    w.dreh([(-0.44, 0.0), (-0.44, 0.045), (-0.41, 0.07), (-0.34, 0.075), (-0.29, 0.05), (-0.24, 0.032), (-0.2, 0.03),
            (-0.2, 0.0)], "holz", y=0.37, z=-0.2, n=16)
    w.dreh([(-0.455, 0.0), (-0.455, 0.04), (-0.44, 0.045), (-0.44, 0.0)], "email", y=0.37, z=-0.2, n=16)
    w.gruppe("fest")
    for x in (0.12, 0.88):   # Führungen des Zugs
        w.quader((x, 0.36, -0.2), (0.06, 0.09, 0.07), "messing", fase=0.01)


WAFFEN = {
    "pumpgun": schrotorgel,
}


def main(namen):
    for kennung in namen or list(WAFFEN):
        for ausbau in (1, 2, 3):
            w = Ausbau(kennung)
            WAFFEN[kennung](w, ausbau)
            dreiecke, knoten = w.schreiben(os.path.join(ZIEL, "%s_%d.glb" % (kennung, ausbau)))
            print("%s Ausbau %d: %d Dreiecke in %d Knoten" % (kennung, ausbau, dreiecke, knoten))


if __name__ == "__main__":
    argumente = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main([a for a in argumente if not a.startswith("-")])
