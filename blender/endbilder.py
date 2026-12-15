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


# ---------------------------------------------------------------------------------------------------------- Hornisse
# Maschinenpistole (Bunkerstahl): Laufachse y 0.18, Mantel x 1.02 … 1.97 r 0.14, Mündung x 2.22, Handschutz (Holz)
# x 1.03 … 1.80 unter y 0.14, Magazin x 0.53 … 1.11 / y −1.17 … −0.06 (nach unten vorn geneigt), Schacht darüber,
# Gehäuse x −0.37 … 1.11 / z ±0.18, Visierlinie y 0.50.

MP_Y = 0.18


def streifen(w, x0, x1, r, y, anzahl, n=18, dicke=0.016):
    """Warnstreifen: Ringe abwechselnd gelb und schwarz um ein Rohr."""
    schritt = (x1 - x0) / anzahl
    for i in range(anzahl):
        w.ring(x0 + i * schritt, x0 + (i + 1) * schritt, r, r + dicke, "gelb" if i % 2 == 0 else "schwarz", y=y, n=n)


def kuehlrippen(w):
    """Ausbau 1: breite Kühlrippen über dem Laufmantel, vorn eine Messingkappe."""
    for i in range(6):
        x = 1.165 + i * 0.13
        w.dreh([(x, 0.13), (x, 0.2), (x + 0.012, 0.215), (x + 0.036, 0.215), (x + 0.048, 0.2), (x + 0.048, 0.13)], "dunkel",
               y=MP_Y, n=20, ring=True)
    w.ring(1.93, 1.99, 0.125, 0.15, "messing", y=MP_Y, n=20)


def magazin_form(dx=0.0, dy=0.0):
    return [(0.56 + dx, -0.3 + dy), (0.87 + dx, -0.3 + dy), (1.1 + dx, -1.26 + dy), (0.77 + dx, -1.26 + dy)]


def doppelmagazin(w):
    """Zweites Magazin links neben dem ersten, mit zwei Stahlbändern festgespannt und einem Warnband umwickelt."""
    w.profil(magazin_form(0.0, -0.1), 0.2, "dunkel", z=-0.24, fase=0.02)
    for y in (-0.6, -0.82, -1.04):
        w.kasten(0.7, 0.96, y, y + 0.05, 0.215, "dunkel", z=-0.24, fase=0.008)
    w.profil([(0.75, -1.33), (1.13, -1.33), (1.14, -1.38), (0.76, -1.38)], 0.22, "stahl", z=-0.24, fase=0.01)
    w.profil([(0.6, -0.4), (0.84, -0.4), (0.83, -0.36), (0.61, -0.36)], 0.14, "messing", z=-0.24, fase=0.01)   # Patrone oben
    for y0 in (-0.56, -1.0):
        w.kasten(0.58, 1.08, y0, y0 + 0.07, 0.5, "stahl", z=-0.11, fase=0.008)
        w.niete(0.82, y0 + 0.035, -0.36, "messing", r=0.02)
    w.kasten(0.6, 1.06, -0.8, -0.72, 0.51, "gelb", z=-0.11, fase=0.004)
    for i in range(3):
        w.kasten(0.64 + i * 0.15, 0.71 + i * 0.15, -0.802, -0.718, 0.52, "schwarz", z=-0.11, fase=0.0)


def wabentrommel(w):
    """Ausbau 2: Trommel wie ein Wabennest links am Schacht; hinter den Waben glimmt der Kristall."""
    mx, my, z0, z1 = 0.74, -0.56, -0.4, -0.04
    mz = (z0 + z1) / 2
    w.kasten(0.52, 0.88, -0.36, -0.06, 0.3, "dunkel", fase=0.02)                          # Hals im Schacht
    w.kasten(0.5, 0.9, -0.3, -0.22, 0.34, "messing", fase=0.01)
    w.bolzen(mx, my, mz, 0.43, z1 - z0, "dunkel", n=28, kopf=0.03)                        # Trommelkörper
    for z in (z0 + 0.05, z1 - 0.05):
        w.bolzen(mx, my, z, 0.445, 0.035, "gelb", n=28, kopf=0.006)                       # Warnringe am Mantel
    w.bolzen(mx, my, z0 - 0.004, 0.345, 0.016, "kristall", n=24)                          # Kristallgrund
    deckel = w.bolzen(mx, my, z0 - 0.02, 0.38, 0.03, "messing", n=28, kopf=0.008)
    zellen = [(0.0, 0.0)]
    for ring_nr, anzahl in ((1, 6), (2, 12)):
        for k in range(anzahl):
            a = math.tau * k / anzahl
            abstand = 0.152 * ring_nr * (1.0 if ring_nr == 1 or k % 2 == 0 else 0.866)
            zellen.append((math.cos(a) * abstand, math.sin(a) * abstand))
    w.schneide(deckel, *[w.bolzen(mx + dx, my + dy, z0 - 0.02, 0.07, 0.1, "stahl", n=6, behalten=False) for dx, dy in zellen])
    w.bolzen(mx, my, z0 - 0.05, 0.05, 0.05, "dunkel", n=12, kopf=0.01)                    # Aufzugsknauf …
    w.kasten(mx - 0.11, mx + 0.11, my - 0.016, my + 0.016, 0.03, "stahl", z=z0 - 0.07, fase=0.008)
    for k in range(8):
        a = math.tau * (k + 0.5) / 8
        w.niete(mx + math.cos(a) * 0.405, my + math.sin(a) * 0.405, z0 - 0.004, "stahl", r=0.016)


def laufbuendel(w):
    """Ausbau 3: drei Läufe drehen sich vor der Mündung um einen Kristallstachel; Warnstreifen am Mantel."""
    streifen(w, 1.99, 2.23, 0.132, MP_Y, 6, n=20)
    w.ring(2.23, 2.3, 0.06, 0.2, "dunkel", y=MP_Y, n=24)                                  # Lagerschild
    w.gruppe("dreh", (0.0, MP_Y, 0.0))
    for k in range(3):
        a = math.tau * k / 3 + 0.5
        y, z = MP_Y + math.cos(a) * 0.105, math.sin(a) * 0.105
        w.rohr(2.31, 3.02, 0.058, y, "stahl", z=z, bohrung=0.032, tiefe=0.25, n=14)
        w.ring(2.96, 3.03, 0.058, 0.07, "messing", y=y, z=z, n=14)
    for x0, x1 in ((2.33, 2.39), (2.62, 2.67), (2.88, 2.93)):
        w.dreh([(x0, 0.0), (x0, 0.185), (x1, 0.185), (x1, 0.0)], "dunkel", y=MP_Y, n=24, fase=0.006)
    streifen(w, 2.39, 2.62, 0.04, MP_Y, 4, n=12, dicke=0.012)
    w.rohr(2.3, 2.95, 0.04, MP_Y, "stahl", n=12, fase=0.0)
    w.gruppe("fest")
    w.dreh([(2.93, 0.0), (2.93, 0.034), (3.0, 0.03), (3.22, 0.0)], "kristall", y=MP_Y, n=8)   # Stachel


def hornisse(w, ausbau):
    kuehlrippen(w)
    if ausbau == 1:
        doppelmagazin(w)
        return
    wabentrommel(w)
    if ausbau == 3:
        laufbuendel(w)
        # Fühler: zwei Drähte mit Kristallperlen über dem Gehäuse, gelb-schwarzer Hinterleib am Schaftrohr
        streifen(w, -1.38, -0.86, 0.062, 0.235, 8, n=12, dicke=0.014)


# ---------------------------------------------------------------------------------------------------------- Schichtende
# Sturmgewehr (Bunkerstahl): Laufachse y 0.16 r 0.10 bis x 2.93, Handschutz x 0.86 … 2.32 (y −0.05 … 0.30, z ±0.18),
# freier Lauf x 2.32 … 2.93, Magazin x 0.49 … 1.06 / y −0.91 … −0.07, Gehäuse x −0.27 … 1.02 / y −0.11 … 0.32 / z ±0.2.

SG_Y = 0.16


def schwerer_lauf(w, ader=False):
    """Ausbau 1: schwerer, gekehlter Laufmantel, Mündungsbremse mit Kammern, Zweibein nach vorn geklappt."""
    mantel = w.dreh([(2.34, 0.0), (2.34, 0.15), (2.38, 0.165), (2.66, 0.165), (2.7, 0.14), (2.7, 0.0)], "stahl", y=SG_Y, n=24)
    kehlen = []
    for k in range(6):
        a = math.tau * k / 6
        kehlen.append(w.rohr(2.4, 2.64, 0.038, SG_Y + math.cos(a) * 0.175, "stahl", z=math.sin(a) * 0.175, n=10, fase=0.0,
                             behalten=False))
    w.schneide(mantel, *kehlen)
    if ader:
        w.rohr(2.41, 2.63, 0.142, SG_Y, "kristall", n=24, fase=0.0)                      # glimmt in den Kehlen
    bremse = w.dreh([(2.94, 0.0), (2.94, 0.13), (2.98, 0.15), (3.3, 0.15), (3.34, 0.12), (3.34, 0.055), (3.0, 0.055),
                     (3.0, 0.0)], "dunkel", y=SG_Y, n=20)
    w.schneide(bremse, *[w.kasten(x, x + 0.07, SG_Y - 0.06, SG_Y + 0.06, 0.5, "stahl", fase=0.0, behalten=False)
                         for x in (3.03, 3.13, 3.23)])
    w.ring(2.9, 2.95, 0.1, 0.135, "messing", y=SG_Y, n=20)
    # Zweibein: Schelle am Lauf, zwei Beine nach vorn unter die Bremse geklappt
    w.ring(2.72, 2.82, 0.1, 0.13, "stahl", y=SG_Y, n=18)
    w.kasten(2.72, 2.82, -0.06, 0.05, 0.3, "stahl", fase=0.01)
    for s in (-1, 1):
        w.bolzen(2.77, -0.02, s * 0.16, 0.035, 0.04, "messing", n=10, kopf=0.008)
        w.rohr(2.77, 3.62, 0.026, -0.03, "stahl", z=s * 0.135, n=10, fase=0.0)
        w.rohr(3.3, 3.6, 0.034, -0.03, "dunkel", z=s * 0.135, n=10, fase=0.004)
        w.quader((3.65, -0.03, s * 0.135), (0.07, 0.05, 0.09), "gummi", fase=0.012)


def kristallader(w):
    """Ausbau 2: Ader vom Magazinschacht links am Handschutz entlang bis in den Laufmantel: Glasrohre voll Kristall
    zwischen Messingmuffen, an Schellen geführt."""
    z = -0.225
    strecke = [(0.62, -0.14), (0.86, 0.0), (1.2, 0.03), (1.75, 0.03), (2.28, 0.03), (2.4, 0.1)]
    for (x0, y0), (x1, y1) in zip(strecke, strecke[1:]):
        laenge = math.hypot(x1 - x0, y1 - y0)
        teil = w.rohr(x0 + 0.04, x0 + laenge - 0.04, 0.03, y0, "kristall", z=z, n=10, fase=0.0)
        w.drehe(teil, math.degrees(math.atan2(y1 - y0, x1 - x0)), (x0, y0))
    for x, y in strecke:
        w.bolzen(x, y, z, 0.05, 0.085, "messing", n=12, kopf=0.01)
        w.bolzen(x, y, z - 0.045, 0.022, 0.02, "kupfer", n=8, kopf=0.004)
    for x in (1.47, 2.0):
        w.kasten(x - 0.03, x + 0.03, -0.02, 0.08, 0.05, "stahl", z=z + 0.02, fase=0.008)
    w.kasten(0.5, 0.74, -0.24, -0.06, 0.07, "messing", z=-0.2, fase=0.012)               # Abgriff am Schacht


def stempeluhr(w):
    """Ausbau 3: Stempeluhr links am Gehäuse (Zeiger = Trefferserie), daneben der Kartenschlitz mit der Stempelkarte."""
    mx, my, z = 0.3, 0.1, -0.205
    w.bolzen(mx, my, z - 0.03, 0.2, 0.06, "messing", n=28, kopf=0.012)                    # Gehäuse der Uhr
    w.bolzen(mx, my, z - 0.062, 0.168, 0.008, "email", n=28)                              # Zifferblatt
    for k in range(12):
        a = math.tau * k / 12
        lang = 0.035 if k % 3 == 0 else 0.02
        strich = w.kasten(mx - 0.006, mx + 0.006, my + 0.155 - lang, my + 0.155, 0.006, "schwarz", z=z - 0.068, fase=0.0)
        from mathutils import Matrix
        p = bl(mx, my, 0.0)
        strich.data.transform(Matrix.Translation(p) @ Matrix.Rotation(a, 4, "Y") @ Matrix.Translation(-p))
    w.kasten(mx - 0.014, mx + 0.014, my + 0.1, my + 0.15, 0.006, "kristall", z=z - 0.069, fase=0.0)   # Marke bei zwölf
    w.gruppe("zeiger", (mx, my, z - 0.076))
    w.profil([(mx - 0.014, my - 0.04), (mx + 0.014, my - 0.04), (mx + 0.006, my + 0.13), (mx - 0.006, my + 0.13)], 0.008, "rot",
             z=z - 0.076, fase=0.0)
    w.bolzen(mx, my, z - 0.078, 0.022, 0.014, "messing", n=10, kopf=0.004)
    w.gruppe("fest")
    # Kartenschlitz neben der Uhr, die Karte schlägt bei jedem Schuss
    # (neben der Uhr und unter der Visierlinie, sonst steht die Karte beim Zielen im Bild)
    w.kasten(0.56, 0.92, 0.1, 0.22, 0.07, "dunkel", z=z - 0.03, fase=0.012)
    w.gruppe("stoss", (0.0, 0.0, 0.0))
    w.kasten(0.6, 0.88, 0.2, 0.3, 0.012, "email", z=z - 0.03, fase=0.002)
    w.kasten(0.64, 0.84, 0.24, 0.26, 0.014, "rot", z=z - 0.03, fase=0.0)
    w.gruppe("fest")


def foerderband(w):
    """Ausbau 3: Förderband statt Magazin: Rahmen in Warnfarbe, zwei Walzen, Gurt mit Patronen, Kasten unten."""
    oben, unten = (0.7, -0.2), (0.94, -1.0)
    richtung = math.degrees(math.atan2(unten[1] - oben[1], unten[0] - oben[0]))
    laenge = math.hypot(unten[0] - oben[0], unten[1] - oben[1])
    for s in (-1, 1):   # offener Rahmen: zwei Holme je Seite mit Warnstreifen, dazwischen sieht man den Gurt
        for versatz in (-0.17, 0.17):
            holm = w.kasten(oben[0] - 0.08, oben[0] + laenge + 0.08, oben[1] + versatz - 0.028, oben[1] + versatz + 0.028,
                            0.03, "dunkel", z=s * 0.14, fase=0.008)
            w.drehe(holm, richtung, oben)
            for i in range(5):
                streif = w.kasten(oben[0] + i * 0.19, oben[0] + 0.08 + i * 0.19, oben[1] + versatz - 0.03,
                                  oben[1] + versatz + 0.03, 0.034, "gelb", z=s * 0.14, fase=0.0)
                w.drehe(streif, richtung, oben)
        for i in range(3):   # Stege zwischen den Holmen
            steg = w.kasten(oben[0] + 0.16 + i * 0.27, oben[0] + 0.2 + i * 0.27, oben[1] - 0.17, oben[1] + 0.17, 0.02,
                            "stahl", z=s * 0.14, fase=0.004)
            w.drehe(steg, richtung, oben)
    gurt = w.kasten(oben[0], oben[0] + laenge, oben[1] - 0.035, oben[1] + 0.035, 0.2, "gummi", fase=0.01)
    w.drehe(gurt, richtung, oben)
    for i in range(7):   # Patronen quer im Gurt: von der Seite sieht man ihre Böden in einer Reihe
        x = oben[0] + 0.07 + i * 0.118
        for dy in (0.075, -0.075):
            patrone = w.bolzen(x, oben[1] + dy, 0.0, 0.04, 0.25, "messing", n=10, kopf=0.006)
            w.drehe(patrone, richtung, oben)
            zuender = w.bolzen(x, oben[1] + dy, 0.0, 0.014, 0.262, "kupfer", n=6)
            w.drehe(zuender, richtung, oben)
    for x, y in (oben, unten):
        w.gruppe("lauf", (0.0, y, 0.0))
        w.bolzen(x, y, 0.0, 0.1, 0.3, "stahl", n=14, kopf=0.01)
        for s in (-1, 1):
            w.bolzen(x, y, s * 0.155, 0.045, 0.02, "messing", n=6, kopf=0.004)
        w.gruppe("fest")
    w.profil([(0.72, -1.02), (1.2, -1.02), (1.22, -1.06), (1.22, -1.32), (0.76, -1.32), (0.72, -1.28)], 0.34, "dunkel",
             fase=0.025)                                                                  # Patronenkasten
    w.kasten(0.8, 1.14, -1.2, -1.1, 0.345, "gelb", fase=0.004)
    w.kasten(0.5, 0.9, -0.2, -0.05, 0.3, "dunkel", fase=0.015)                            # Aufnahme im Schacht


def schichtende(w, ausbau):
    schwerer_lauf(w, ader=ausbau >= 2)
    if ausbau >= 2:
        kristallader(w)
    if ausbau == 3:
        stempeluhr(w)
        foerderband(w)


# ---------------------------------------------------------------------------------------------------------- Pistolen
# Dienstpistole (Bunkerstahl): Schlitten x −0.37 … 0.88 / y −0.13 … 0.40 / z ±0.15, Lauf bis x 1.09 auf y 0.23,
# Griff x −0.38 … 0.07 / y −0.84 … −0.10 (nach hinten geneigt), Abzugsbügel x 0.05 … 0.45 / y −0.45 … −0.13,
# Visierlinie y 0.46. Die Wachpistole hat denselben Rahmen und den Lauf bis x 1.36, die Schnellfeuerpistole dazu
# Laufmantel x 0.53 … 1.45 / y −0.03 … 0.18 / z ±0.16 und das Magazin vorn x 0.49 … 0.85 / y −0.80 … −0.11.

PI_Y = 0.23


def kompensator(w, unten=0.12, doppelt=False):
    """Verlängerter Schlitten mit Kompensator in einem Stück: läuft schmaler nach vorn, oben schräge Gasschlitze,
    seitlich Entlüftungen; doppelt = reicht hinunter bis vor den zweiten Lauf."""
    tief = -0.07 if doppelt else unten
    form = [(0.84, unten), (1.12, unten), (1.16, tief), (1.4, tief + 0.01), (1.44, tief + 0.05), (1.44, 0.33), (1.4, 0.38),
            (0.84, 0.39)]
    block = w.profil(form, 0.27, "dunkel", fase=0.018, seg=2)
    schnitte = []
    for i in range(3):   # schräge Gasschlitze oben
        schlitz = w.kasten(1.18 + i * 0.075, 1.215 + i * 0.075, 0.3, 0.46, 0.2, "stahl", fase=0.0, behalten=False)
        w.drehe(schlitz, -25.0, (1.2 + i * 0.075, 0.38))
        schnitte.append(schlitz)
    for i in range(2):   # seitliche Entlüftungen
        schnitte.append(w.kasten(1.2 + i * 0.1, 1.27 + i * 0.1, 0.17, 0.27, 0.4, "stahl", fase=0.0, behalten=False))
    schnitte.append(w.rohr(1.3, 1.46, 0.05, PI_Y, "stahl", n=14, fase=0.0, behalten=False))
    if doppelt:
        schnitte.append(w.rohr(1.3, 1.46, 0.042, 0.02, "stahl", n=14, fase=0.0, behalten=False))
    w.schneide(block, *schnitte)
    w.rohr(1.2, 1.4, 0.04, PI_Y, "kupfer", n=12, fase=0.0)                                 # Kupferkern hinter den Schlitzen
    w.kasten(0.84, 0.88, unten - 0.005, 0.395, 0.285, "messing", fase=0.006)               # Naht zum Schlitten
    for x in (0.93, 0.98, 1.03):
        w.kasten(x, x + 0.022, 0.2, 0.37, 0.285, "stahl", fase=0.0)                        # Griffrillen vorn
    w.ring(1.42, 1.455, 0.05, 0.072, "messing", y=PI_Y, n=16)
    for s in (-1, 1):
        w.niete(1.06, 0.15, s * 0.135, "messing", r=0.014, hoehe=0.008)


def kristallkammer(w):
    """Fenster in der linken Griffschale: Messingrahmen mit zwei Stegen, dahinter ein Kristallsplitter in Glas."""
    z = -0.185
    w.profil([(-0.27, -0.3), (0.0, -0.3), (-0.05, -0.66), (-0.31, -0.66)], 0.03, "messing", z=z, fase=0.008)
    w.profil([(-0.24, -0.33), (-0.03, -0.33), (-0.07, -0.63), (-0.28, -0.63)], 0.02, "schwarz", z=z - 0.012, fase=0.0)
    # Splitter: sechseckige Säule, schräg wie der Griff
    splitter = w.profil([(-0.16, -0.35), (-0.11, -0.39), (-0.13, -0.6), (-0.18, -0.62), (-0.22, -0.57), (-0.2, -0.38)], 0.03,
                        "kristall", z=z - 0.024, fase=0.008)
    w.bolzen(-0.155, -0.48, z - 0.03, 0.105, 0.008, "glas", n=16)
    for y in (-0.42, -0.55):
        w.kasten(-0.27, -0.02, y, y + 0.014, 0.01, "messing", z=z - 0.038, fase=0.0)
    w.niete(-0.27, -0.32, z - 0.015, "messing", r=0.012, hoehe=0.006)
    w.niete(-0.07, -0.64, z - 0.015, "messing", r=0.012, hoehe=0.006)
    w.rohr(0.0, 0.48, 0.016, -0.07, "kupfer", z=-0.16, n=8, fase=0.0)                     # Leitung zum Lauf
    return splitter


def instanz(w, ausbau):
    """Die Letzte Instanz (Dienstpistole): ein Dienstgerät, das zu Ende ermittelt. Verlängerter Schlitten mit
    Kompensator; ab VII die Kristallkammer im Griff; auf X der zweite Lauf darunter und die Dienstmarke mit Zählwerk."""
    kompensator(w, doppelt=ausbau == 3)
    if ausbau >= 2:
        kristallkammer(w)
    if ausbau == 3:
        # zweiter Lauf unter dem ersten, mit Schellen am Rahmen, eigene Mündung im Kompensator
        w.rohr(0.42, 1.44, 0.06, 0.02, "stahl", bohrung=0.036, tiefe=0.2, n=18)
        for x in (0.5, 0.8):
            w.ring(x, x + 0.05, 0.06, 0.078, "messing", y=0.02, n=18)
        # Dienstmarke links am Schlitten: Messingschild, Kristallstern, darüber das Zählwerk bis fünfzehn
        mx, my, z = 0.36, 0.25, -0.16
        w.profil([(mx - 0.13, my + 0.11), (mx + 0.13, my + 0.11), (mx + 0.12, my - 0.03), (mx, my - 0.12), (mx - 0.12, my - 0.03)],
                 0.02, "messing", z=z - 0.008, fase=0.006)
        w.profil([(mx - 0.1, my + 0.09), (mx + 0.1, my + 0.09), (mx + 0.09, my - 0.02), (mx, my - 0.095), (mx - 0.09, my - 0.02)],
                 0.012, "dunkel", z=z - 0.02, fase=0.0)
        stern = []
        for k in range(10):
            a = math.tau * k / 10 + math.pi / 2
            r = 0.06 if k % 2 == 0 else 0.026
            stern.append((mx + math.cos(a) * r, my + 0.005 + math.sin(a) * r))
        w.profil(stern, 0.012, "kristall", z=z - 0.028, fase=0.0)
        for k in range(15):   # Teilung des Zählwerks rund um den Stern
            a = math.tau * k / 15 + math.pi / 2
            w.bolzen(mx + math.cos(a) * 0.078, my + 0.005 + math.sin(a) * 0.078, z - 0.03, 0.006, 0.006, "email", n=6)
        w.gruppe("zeiger", (mx, my + 0.005, z - 0.036))
        w.profil([(mx - 0.005, my + 0.005), (mx + 0.005, my + 0.005), (mx + 0.002, my + 0.085), (mx - 0.002, my + 0.085)],
                 0.006, "rot", z=z - 0.036, fase=0.0)
        w.gruppe("fest")


def senkrecht(w, kontur, stoff, x, y, z=0.0, n=16, ring=False):
    """Drehteil mit senkrechter Achse: kontur = (Höhe über y, r)-Paare; Achse bei (x, z)."""
    teil = w.dreh(kontur, stoff, y=0.0, z=z, n=n, ring=ring)
    w.drehe(teil, 90.0, (0.0, 0.0))
    w.verschiebe(teil, dx=x, dy=y)
    return teil


def laterne(w, x, y):
    """Sturmlaterne unter dem Lauf: Messingfuß, Glaszylinder, vier Stäbe, Kegeldach mit Ring, innen die Flamme;
    oben ein Bügel zum Rahmen. y = Unterkante."""
    senkrecht(w, [(0.0, 0.0), (0.0, 0.13), (0.015, 0.15), (0.04, 0.15), (0.045, 0.12), (0.045, 0.0)], "messing", x, y, n=20)
    senkrecht(w, [(0.045, 0.105), (0.215, 0.105)], "glas", x, y, n=20, ring=False)
    senkrecht(w, [(0.05, 0.0), (0.05, 0.035), (0.11, 0.022), (0.165, 0.0)], "lampe", x, y, n=10)     # Flamme
    senkrecht(w, [(0.045, 0.0), (0.045, 0.02), (0.06, 0.02), (0.06, 0.0)], "dunkel", x, y, n=10)     # Docht
    for k in range(4):
        a = math.tau * (k + 0.5) / 4
        stab = w.rohr(0.04, 0.225, 0.012, 0.0, "messing", z=math.sin(a) * 0.118, n=6, fase=0.0)
        w.drehe(stab, 90.0, (0.0, 0.0))
        w.verschiebe(stab, dx=x + math.cos(a) * 0.118, dy=y)
    senkrecht(w, [(0.215, 0.0), (0.215, 0.15), (0.235, 0.15), (0.29, 0.06), (0.31, 0.045), (0.31, 0.0)], "messing", x, y, n=20)
    w.ring(x - 0.012, x + 0.012, 0.03, 0.05, "messing", y=y + 0.335, n=12)                       # Tragring oben
    w.kasten(x - 0.13, x + 0.13, y + 0.3, -0.06, 0.1, "dunkel", fase=0.01)                       # Bügel zum Rahmen
    w.kasten(x - 0.15, x + 0.15, -0.1, -0.04, 0.14, "messing", fase=0.008)


def nachtwaechter(w, ausbau):
    """Der Nachtwächter (Wachpistole): macht die Runde mit Laterne. Messingbeschläge und langer Lauf; ab VII die
    Laterne unter dem Lauf; auf X das Trommelmagazin aus Laternenglas mit warmem Licht."""
    w.rohr(1.3, 1.7, 0.07, 0.22, "stahl", bohrung=0.04, tiefe=0.2, n=18)              # langer Lauf
    w.dreh([(1.62, 0.07), (1.62, 0.09), (1.66, 0.1), (1.72, 0.1), (1.72, 0.07)], "messing", y=0.22, n=18, ring=True)
    w.ring(1.36, 1.42, 0.07, 0.095, "messing", y=0.22, n=18)
    for x in (-0.3, 0.7):                                                                # Messingbeschläge am Schlitten
        w.kasten(x, x + 0.05, 0.11, 0.39, 0.31, "messing", fase=0.008)
    for s in (-1, 1):
        for x in (0.0, 0.45):
            w.niete(x, 0.25, s * 0.155, "messing", r=0.02, hoehe=0.01)
    if ausbau >= 2:
        laterne(w, 0.97, -0.38)
    if ausbau == 3:
        # Trommelmagazin aus Laternenglas unter dem Griff: Messingreifen, Glasdeckel, innen glimmt es
        mx, my = -0.22, -1.0
        w.kasten(-0.36, -0.06, -0.9, -0.8, 0.22, "dunkel", fase=0.01)                    # Hals am Griff
        w.bolzen(mx, my, 0.0, 0.24, 0.3, "messing", n=28, kopf=0.02)
        for z in (-0.16, 0.16):
            w.bolzen(mx, my, z, 0.2, 0.025, "glas", n=24)
        w.gruppe("lauf", (mx, my, 0.0))
        w.bolzen(mx, my, 0.0, 0.17, 0.27, "lampe", n=12)
        w.gruppe("fest")
        for k in range(6):
            a = math.tau * k / 6
            w.niete(mx + math.cos(a) * 0.21, my + math.sin(a) * 0.21, -0.17, "stahl", r=0.016)


def naeherin(w, ausbau):
    """Die Näherin (Schnellfeuerpistole): näht im Takt der Nähmaschine. Stangenmagazin und Drahtschaft; ab VII
    der gelochte Kühlmantel mit glühendem Lauf; auf X zwei Läufe nebeneinander und die Fadenspule als Trommel."""
    if ausbau < 3:
        w.profil([(0.5, -0.78), (0.84, -0.78), (0.95, -1.5), (0.61, -1.5)], 0.18, "dunkel", fase=0.015)   # Stangenmagazin
        for y in (-1.0, -1.3):
            w.kasten(0.56, 0.92, y, y + 0.05, 0.2, "stahl", fase=0.006)
        w.kasten(0.6, 0.98, -1.56, -1.5, 0.22, "messing", fase=0.01)
    # Drahtschaft hinter dem Griff: zwei Drähte, Schulterbügel
    for s in (-1, 1):
        draht = w.rohr(-1.15, -0.32, 0.018, 0.0, "stahl", z=s * 0.09, n=8, fase=0.0)
        w.drehe(draht, -8.0, (-0.32, 0.0))
    w.kasten(-1.2, -1.12, -0.4, 0.12, 0.24, "gummi", fase=0.02)
    w.kasten(-0.4, -0.3, -0.12, 0.08, 0.22, "stahl", fase=0.01)
    if ausbau >= 2:
        mantel = w.rohr(1.42, 1.86, 0.12, 0.17, "dunkel", n=20, fase=0.0)
        w.schneide(mantel, *[w.bolzen(1.48 + i * 0.07, 0.17, 0.0, 0.02, 0.4, "stahl", n=8, behalten=False) for i in range(5)])
        w.rohr(1.4, 1.95, 0.055, 0.17, "glut", bohrung=0.03, tiefe=0.2, n=14)
        w.ring(1.84, 1.88, 0.12, 0.14, "kupfer", y=0.17, n=20)
    if ausbau == 3:
        # zweiter Lauf daneben, gemeinsame Mündungsplatte; die Fadenspule sitzt im Magazinschacht und dreht sich
        w.rohr(1.42, 1.95, 0.05, 0.17, "glut", z=-0.15, bohrung=0.028, tiefe=0.2, n=14)
        w.kasten(1.88, 1.94, 0.04, 0.3, 0.36, "messing", z=-0.06, fase=0.01)
        w.kasten(0.5, 0.86, -0.3, -0.1, 0.22, "dunkel", fase=0.015)
        w.gruppe("lauf", (0.0, -0.5, 0.0))
        w.dreh([(0.48, 0.0), (0.48, 0.24), (0.52, 0.24), (0.52, 0.15), (0.84, 0.15), (0.84, 0.24), (0.88, 0.24), (0.88, 0.0)],
               "messing", y=-0.5, n=20)
        w.dreh([(0.53, 0.15), (0.53, 0.205), (0.83, 0.205), (0.83, 0.15)], "rot", y=-0.5, n=20, ring=True)    # Faden
        for k in range(6):
            band_ = w.rohr(0.53, 0.83, 0.008, -0.5 + 0.207, "rot", n=6, fase=0.0)
            w.drehe(band_, 6.0 if k % 2 else -6.0, (0.68, -0.293))
            w.rolle(band_, 60.0 * k, y=-0.5)
        w.gruppe("fest")
        w.bolzen(0.68, -0.5, -0.0, 0.05, 0.52, "kristall", n=10)                         # Achse aus Kristall
        w.kasten(0.6, 0.76, -0.78, -0.72, 0.5, "stahl", fase=0.01)
        # Nadel unter der Mündung
        w.dreh([(1.9, 0.0), (1.9, 0.016), (2.12, 0.0)], "zinn", y=0.02, z=-0.07, n=8)


def richter(w, ausbau):
    """Der Richter (Revolver): spricht das Urteil. Schwerer achtkantiger Lauf; ab VII die Trommel aus Kristall;
    auf X der Hammer als Richterhammer und die Gravur im Rahmen."""
    w.dreh([(0.62, 0.0), (0.62, 0.17), (1.68, 0.17), (1.68, 0.0)], "dunkel", y=0.2, n=8, versatz=0.5, fase=0.006)
    w.ring(1.68, 1.76, 0.05, 0.15, "messing", y=0.2, n=16)
    w.rohr(1.6, 1.78, 0.05, 0.2, "stahl", bohrung=0.035, tiefe=0.15, n=14)
    for x in (0.8, 1.2):
        w.kasten(x, x + 0.05, 0.04, 0.37, 0.26, "messing", fase=0.006)
    # Korn als Rampe auf dem Achtkant (das alte Korn sitzt auf dem abgebauten Lauf)
    w.profil([(1.44, 0.34), (1.6, 0.34), (1.6, 0.55), (1.55, 0.55)], 0.05, "dunkel", fase=0.006)
    w.kasten(1.565, 1.59, 0.5, 0.535, 0.056, "messing", fase=0.003)
    if ausbau >= 2:
        # Kristalltrommel: Mantel mit sechs Kehlen, darin die Kammern aus Kristall (auf X leuchtet die nächste)
        mantel = w.dreh([(0.07, 0.0), (0.07, 0.29), (0.1, 0.32), (0.56, 0.32), (0.6, 0.29), (0.6, 0.0)], "dunkel", y=0.155, n=30)
        w.schneide(mantel, *[w.rohr(0.12, 0.55, 0.075, 0.155 + math.cos(math.tau * k / 6) * 0.3, "stahl",
                                    z=math.sin(math.tau * k / 6) * 0.3, n=12, fase=0.0, behalten=False) for k in range(6)])
        w.ring(0.07, 0.1, 0.29, 0.335, "messing", y=0.155, n=30)
        w.ring(0.57, 0.6, 0.29, 0.335, "messing", y=0.155, n=30)
        for k in range(6):
            a = math.tau * k / 6
            if ausbau == 3:
                w.gruppe("ton%d" % k)
            w.rohr(0.1, 0.57, 0.06, 0.155 + math.cos(a) * 0.255, "kristall", z=math.sin(a) * 0.255, n=10, fase=0.0)
        w.gruppe("fest")
    if ausbau == 3:
        # Richterhammer statt des Hahns: Kopf quer, Messingbänder, schlägt bei jedem Schuss
        w.gruppe("stoss", (0.0, 0.0, 0.0))
        w.bolzen(-0.31, 0.35, 0.0, 0.055, 0.28, "holz", n=14, kopf=0.012)      # bleibt unter der Visierlinie
        for z in (-0.1, 0.1):
            w.bolzen(-0.31, 0.35, z, 0.062, 0.03, "messing", n=14, kopf=0.004)
        w.kasten(-0.33, -0.29, 0.22, 0.31, 0.05, "holz", fase=0.008)
        w.gruppe("fest")
        # Gravur: Messingplatte auf dem Rahmen, Waage und Linien eingraviert
        w.profil([(-0.2, 0.02), (0.06, 0.02), (0.06, 0.28), (-0.16, 0.28)], 0.016, "messing", z=-0.15, fase=0.004)
        for y in (0.07, 0.11, 0.23):
            w.kasten(-0.16, 0.03, y, y + 0.008, 0.006, "schwarz", z=-0.16, fase=0.0)
        w.kasten(-0.07, -0.06, 0.12, 0.22, 0.006, "schwarz", z=-0.16, fase=0.0)
        w.kasten(-0.13, 0.0, 0.205, 0.215, 0.006, "schwarz", z=-0.16, fase=0.0)
        for x in (-0.12, 0.0):
            w.bolzen(x, 0.16, -0.16, 0.022, 0.006, "kristall", n=10)


# ---------------------------------------------------------------------------------------------------- Zwillingsschlund
# Doppelflinte (Bunkerstahl): Läufe nebeneinander y 0.19, z ±0.133, r ≈ 0.13, bis x 2.54; Basküle bei x 0.5,
# Schaft bis x −1.58, Griff bis y −0.89. Die eigenen Läufe ersetzen die alten (Endbild.BAU „weg“).

DF_Y = 0.19
DF_Z = 0.133


def schlund_laeufe(w, ende, glut=False):
    """Abgesägte Läufe mit Stahlbändern, oben die Laufschiene mit Korn."""
    for s in (-1, 1):
        w.rohr(0.56, ende, 0.12, DF_Y, "dunkel", z=s * DF_Z, bohrung=0.085, tiefe=0.3, n=20)
        if glut:   # die vordere Hälfte glüht durch: Glutringe zwischen den Bändern
            for x in (ende - 0.38, ende - 0.22):
                w.ring(x, x + 0.07, 0.118, 0.126, "glut", y=DF_Y, z=s * DF_Z, n=20)
    w.kasten(0.56, ende - 0.02, 0.28, 0.335, 0.08, "stahl", fase=0.008)                 # Laufschiene
    w.bolzen(ende - 0.08, 0.36, 0.0, 0.022, 0.03, "messing", n=10)                      # Korn
    w.kasten(0.56, ende - 0.04, 0.05, 0.11, 0.07, "dunkel", fase=0.008)                 # untere Schiene
    w.gruppe("fest")
    for x in (0.95, ende - 0.52, ende - 0.12):
        band(w, x, x + 0.07, [(DF_Y, -DF_Z, 0.12), (DF_Y, DF_Z, 0.12)], "stahl", dicke=0.026)


def zaehne(w, x, y, z, r, anzahl, stoff, laenge=0.1, dicke=0.03):
    """Zähne rund um eine Mündung, nach vorn und leicht nach außen."""
    for k in range(anzahl):
        a = math.tau * (k + 0.5) / anzahl
        zahn = w.dreh([(x, 0.0), (x, dicke), (x + laenge, 0.0)], stoff, y=y + math.cos(a) * r, z=z + math.sin(a) * r, n=4)
        w.drehe(zahn, math.degrees(math.cos(a)) * 0.25, (x, y + math.cos(a) * r))


def zwillingsschlund(w, ausbau):
    """Zwillingsschlund (Doppelflinte): ein Maul mit zwei Kehlen. Abgesägt mit Stahlbändern; ab VII glühen die Läufe,
    Zähne an den Mündungen; auf X vier Läufe im Quadrat in einem Maul aus Kristall."""
    if ausbau < 3:
        ende = 2.0
        schlund_laeufe(w, ende, glut=ausbau >= 2)
        if ausbau >= 2:
            w.gruppe("fest")
            for s in (-1, 1):
                w.ring(ende - 0.05, ende + 0.02, 0.1, 0.14, "zinn", y=DF_Y, z=s * DF_Z, n=20)
                zaehne(w, ende + 0.02, DF_Y, s * DF_Z, 0.115, 7, "zinn", laenge=0.09, dicke=0.026)
        return
    # vier Läufe im Quadrat, durch einen Block aus Stahl gefasst, vorn das Maul aus Kristall
    ende = 2.08
    for y in (0.1, 0.28):
        for s in (-1, 1):
            w.rohr(0.56, ende, 0.085, y, "dunkel", z=s * 0.1, bohrung=0.06, tiefe=0.3, n=16)
            w.ring(ende - 0.34, ende - 0.28, 0.083, 0.09, "glut", y=y, z=s * 0.1, n=16)
    w.gruppe("fest")
    for x in (0.9, 1.45):
        w.kasten(x, x + 0.09, 0.0, 0.38, 0.4, "stahl", fase=0.012)
        for s in (-1, 1):
            w.niete(x + 0.045, 0.19, s * 0.2, "messing", r=0.02, hoehe=0.012)
    w.kasten(0.56, ende - 0.1, 0.37, 0.41, 0.06, "stahl", fase=0.006)                    # Schiene oben
    w.gruppe("fest")
    # Maul: Kristallkragen, der sich nach vorn öffnet, mit Zähnen am Rand; innen dunkel
    w.dreh([(ende - 0.12, 0.2), (ende - 0.12, 0.25), (ende + 0.1, 0.27), (ende + 0.14, 0.255), (ende + 0.02, 0.2)],
           "kristall", y=0.19, n=24, ring=True)
    w.dreh([(ende - 0.14, 0.0), (ende - 0.14, 0.21), (ende - 0.02, 0.21), (ende - 0.02, 0.0)], "dunkel", y=0.19, n=24)
    w.ring(ende - 0.16, ende - 0.1, 0.2, 0.27, "messing", y=0.19, n=24)
    zaehne(w, ende + 0.12, 0.19, 0.0, 0.25, 10, "kristall", laenge=0.12, dicke=0.03)
    w.bolzen(ende + 0.1, 0.45, 0.0, 0.022, 0.03, "messing", n=10)                        # Korn über dem Maul
    w.kasten(ende + 0.06, ende + 0.14, 0.4, 0.44, 0.03, "stahl", fase=0.004)


# ---------------------------------------------------------------------------------------------------- Markscheider
# Zerleger (Sonderwaffe, Bunkerstahl): Gehäuse x −0.4 … 1.0, Lauf mit Mantel bis x 2.43 (Mitte y ≈ 0.14), Platte oben
# vorn bis y 0.62, Griff bis y −0.8, Breite z ±0.31 … 0.35. Visier oben (Sondermodell.VISIER_OBEN): Anbauten nur seitlich.

def messschiene(w, x0, x1, y, z, teilung=0.1):
    """Messschiene aus Messing mit schwarzer Teilung und Nonius."""
    w.kasten(x0, x1, y - 0.035, y + 0.035, 0.03, "messing", z=z, fase=0.006)
    k = 0
    x = x0 + 0.04
    while x < x1 - 0.03:
        lang = 0.03 if k % 5 == 0 else 0.016
        w.kasten(x, x + 0.008, y + 0.035 - lang, y + 0.036, 0.034, "schwarz", z=z, fase=0.0)
        x += teilung / 2
        k += 1
    w.kasten(x0 + 0.3, x0 + 0.42, y - 0.045, y + 0.045, 0.045, "dunkel", z=z, fase=0.006)       # Nonius-Schieber


def theodolit(w, x, y, z):
    """Theodolit seitlich am Gehäuse: Fuß mit Teilkreis, darüber das Fernrohr im Bügel (dreht sich)."""
    w.bolzen(x, y, z + 0.02, 0.17, 0.05, "messing", n=28, kopf=0.008)                      # Teilkreis
    for k in range(24):
        a = math.tau * k / 24
        w.kasten(x + math.cos(a) * 0.155, x + math.cos(a) * 0.155 + 0.008, y + math.sin(a) * 0.155,
                 y + math.sin(a) * 0.155 + 0.008, 0.06, "schwarz", z=z + 0.02, fase=0.0)
    w.gruppe("dreh_theodolit", (x, y, z - 0.08))
    w.bolzen(x, y, z - 0.04, 0.12, 0.06, "dunkel", n=20, kopf=0.006)
    for s in (-1, 1):
        w.kasten(x + s * 0.1 - 0.02, x + s * 0.1 + 0.02, y - 0.02, y + 0.16, 0.05, "messing", z=z - 0.1, fase=0.005)
    w.rohr(x - 0.2, x + 0.22, 0.05, y + 0.12, "dunkel", z=z - 0.1, n=14, fase=0.006)
    w.ring(x + 0.16, x + 0.24, 0.05, 0.064, "messing", y=y + 0.12, z=z - 0.1, n=14)
    w.rohr(x + 0.22, x + 0.25, 0.042, y + 0.12, "kristall", z=z - 0.1, n=14, fase=0.0)     # Objektiv
    w.ring(x - 0.22, x - 0.17, 0.04, 0.056, "messing", y=y + 0.12, z=z - 0.1, n=14)
    w.gruppe("fest")


def markscheider(w, ausbau):
    """Der Markscheider (Zerleger): vermisst, bevor er teilt. Messschienen am Lauf; ab VII ein drehender Theodolit
    links am Gehäuse; auf X ein Stativ aus Licht vor der Mündung, das die Ziele vorzeichnet."""
    for s in (-1, 1):
        messschiene(w, 1.05, 2.3, 0.1, s * 0.3)
        for x in (1.15, 2.15):
            w.kasten(x, x + 0.05, 0.03, 0.17, 0.62, "stahl", fase=0.006)                   # Schellen
    w.gruppe("fest")
    # Lot unter der Mündung
    w.rohr(2.2, 2.22, 0.006, -0.2, "messing", n=6, fase=0.0)
    w.kasten(2.205, 2.215, -0.32, -0.18, 0.01, "messing", fase=0.0)
    lot = w.dreh([(2.18, 0.0), (2.18, 0.02), (2.21, 0.035), (2.24, 0.0)], "messing", y=-0.34, n=10)
    w.drehe(lot, -90.0, (2.21, -0.34))
    if ausbau >= 2:
        w.kasten(0.35, 0.85, -0.05, 0.2, 0.1, "dunkel", z=-0.36, fase=0.01)              # Sockel am Gehäuse
        theodolit(w, 0.6, 0.08, -0.43)
    if ausbau == 3:
        # Stativ aus Licht: drei Kristallstäbe laufen vor der Mündung zusammen, Messingfassungen, Lichtkern
        spitze = (2.85, 0.14, 0.0)
        fuesse = [(2.38, 0.42, 0.0), (2.38, -0.1, 0.24), (2.38, -0.1, -0.24)]
        for fx, fy, fz in fuesse:
            dx, dy, dz = spitze[0] - fx, spitze[1] - fy, spitze[2] - fz
            laenge = math.sqrt(dx * dx + dy * dy + dz * dz)
            stab = w.rohr(fx, fx + laenge, 0.016, fy, "kristall", z=fz, n=8, fase=0.0)
            w.drehe(stab, math.degrees(math.atan2(dy, math.hypot(dx, dz))), (fx, fy))
            if abs(fz) > 1e-6:
                from mathutils import Matrix
                # um die Hochachse zur Spitze schwenken (Godot y = Blender z)
                p0 = (fx, -fz, fy)
                stab.data.transform(Matrix.Translation(p0) @ Matrix.Rotation(math.atan2(-dz, dx), 4, "Z") @ Matrix.Translation(
                    tuple(-c for c in p0)))
            w.bolzen(fx, fy, fz, 0.035, 0.05, "messing", n=10)
        w.gruppe("lauf", (spitze[0], spitze[1], 0.0))
        w.dreh([(spitze[0] - 0.05, 0.0), (spitze[0], 0.04), (spitze[0] + 0.05, 0.0)], "lampe", y=spitze[1], n=8)
        w.gruppe("fest")
        # Lichtgitter am Gehäuse: Glasplatte mit Kristallnetz
        w.kasten(-0.2, 0.3, 0.05, 0.4, 0.02, "glas", z=-0.34, fase=0.004)
        for i in range(4):
            w.kasten(-0.18 + i * 0.13, -0.17 + i * 0.13, 0.07, 0.38, 0.026, "kristall", z=-0.34, fase=0.0)
            w.kasten(-0.18, 0.28, 0.08 + i * 0.09, 0.09 + i * 0.09, 0.026, "kristall", z=-0.34, fase=0.0)


# ---------------------------------------------------------------------------------------------------------- Vernieter
# Nietkanone (Sonderwaffe, Bunkerstahl): Lauf y ≈ 0.14 (−0.14 … 0.42) bis x 2.19 mit Kühlringen, Gehäuse x −0.54 … 0.9,
# Magazin unten bei x 0.8 bis y −0.68, Zielrohr oben hinten bis y 0.76. Anbauten seitlich (z < −0.3) und unten.

def nietgurt(w, glut=False):
    """Kettenzufuhr: Kasten links unten, Gurt mit Nieten in einem Bogen hinauf ins Gehäuse."""
    w.gruppe("fest")
    w.kasten(0.05, 0.62, -0.62, -0.2, 0.22, "dunkel", z=-0.38, fase=0.02)
    w.kasten(0.03, 0.64, -0.24, -0.18, 0.25, "stahl", z=-0.38, fase=0.008)
    w.niete(0.12, -0.4, -0.5, "messing", r=0.022)
    w.niete(0.55, -0.4, -0.5, "messing", r=0.022)
    stoff = "glut" if glut else "messing"
    for k in range(9):
        t = k / 8
        a = math.pi * 0.5 * t
        y = -0.2 + t * 0.34
        x = 0.6 + 0.3 * math.sin(a)
        w.kasten(x - 0.03, x + 0.03, y - 0.02, y + 0.02, 0.12, "stahl", z=-0.38, fase=0.004)        # Kettenglied
        w.bolzen(x, y, -0.45, 0.022, 0.08, stoff, n=8, kopf=0.012)                                # Niet
    w.gruppe("fest")


def gluehofen(w):
    """Glühofen links am Gehäuse: Ziegelkasten mit Klappe, durch das Gitter glüht es, oben ein Schlot."""
    w.kasten(0.95, 1.55, -0.12, 0.36, 0.18, "dunkel", z=-0.38, fase=0.02)
    w.kasten(1.05, 1.45, -0.02, 0.26, 0.05, "glut", z=-0.47, fase=0.0)
    for i in range(5):
        w.kasten(1.06 + i * 0.09, 1.08 + i * 0.09, -0.03, 0.27, 0.07, "stahl", z=-0.48, fase=0.0)
    w.kasten(1.02, 1.48, 0.27, 0.31, 0.08, "messing", z=-0.47, fase=0.004)
    w.kasten(1.02, 1.48, -0.07, -0.03, 0.08, "messing", z=-0.47, fase=0.004)
    w.rohr(1.42, 1.5, 0.06, 0.4, "stahl", z=-0.38, n=12)
    schlot = w.rohr(0.0, 0.16, 0.045, 0.0, "dunkel", n=12, fase=0.0)
    w.verschiebe(schlot, 1.46, 0.34, -0.38)
    w.drehe(schlot, 90.0, (1.46, 0.34))
    w.ring(1.4, 1.52, 0.04, 0.07, "messing", y=0.34, z=-0.38, n=12)
    for x in (1.0, 1.5):
        w.niete(x, 0.3, -0.48, "messing", r=0.018)
        w.niete(x, -0.06, -0.48, "messing", r=0.018)


def vernieter(w, ausbau):
    """Der Vernieter (Nietkanone): heftet, was ihm vor die Köpfe kommt. Kettenzufuhr mit Nieten; ab VII der Glühofen
    am Gehäuse, die Nieten glühen weiß; auf X zwei Köpfe und ein Druckschlauch nach hinten zum Rücken."""
    # Nietkopf vorn am Lauf: Stahlring mit Zahnkranz
    w.ring(2.12, 2.24, 0.2, 0.3, "stahl", y=0.14, n=24)
    zaehne(w, 2.24, 0.14, 0.0, 0.25, 10, "zinn", laenge=0.07, dicke=0.025)
    nietgurt(w, glut=ausbau >= 2)
    if ausbau >= 2:
        w.gruppe("fest")
        gluehofen(w)
    if ausbau == 3:
        w.gruppe("fest")
        # zweiter Kopf links unter dem Lauf: kurzer Nietkopf mit Zahnkranz und Glutkern
        w.rohr(1.2, 2.05, 0.1, -0.1, "dunkel", z=-0.28, bohrung=0.05, tiefe=0.2, n=18)
        for x in (1.35, 1.55, 1.75):
            w.ring(x, x + 0.06, 0.1, 0.13, "rot", y=-0.1, z=-0.28, n=18)
        w.ring(1.95, 2.08, 0.08, 0.14, "stahl", y=-0.1, z=-0.28, n=18)
        w.rohr(1.99, 2.03, 0.05, -0.1, "glut", z=-0.28, n=12, fase=0.0)
        zaehne(w, 2.08, -0.1, -0.28, 0.11, 8, "zinn", laenge=0.06, dicke=0.022)
        w.kasten(1.25, 1.95, -0.02, 0.06, 0.12, "stahl", z=-0.22, fase=0.006)               # Steg zum Hauptlauf
        # Druckschlauch: aus dem Gehäuse nach hinten und unten (zum Rücken des Schützen), mit Messingschellen
        punkte = [(-0.4, 0.25, -0.34), (-0.7, 0.18, -0.4), (-0.95, 0.02, -0.42), (-1.15, -0.2, -0.4), (-1.3, -0.45, -0.36)]
        for (x0, y0, z0), (x1, y1, z1) in zip(punkte, punkte[1:]):
            laenge = math.dist((x0, y0, z0), (x1, y1, z1))
            stueck = w.rohr(x0 - laenge, x0, 0.055, y0, "gummi", z=z0, n=12, fase=0.0)
            w.drehe(stueck, math.degrees(math.atan2(y0 - y1, x0 - x1)), (x0, y0))
            w.ring(x0 - 0.04, x0 + 0.02, 0.05, 0.068, "messing", y=y0, z=z0, n=12)
        w.kasten(-0.45, -0.3, 0.15, 0.36, 0.1, "messing", z=-0.32, fase=0.01)               # Anschluss


# ---------------------------------------------------------------------------------------------------------- Der Schwarm
# Wespe (Sonderwaffe, Wand): Lauf mit Mantel x 1.0 … 1.85, Mitte y ≈ −0.06, z ±0.22; Gehäuse x −0.46 … 0.9, oben y 0.23,
# Kimme bei x 0.3 bis y 0.44; Holzmagazin vorn bei x 0.9 bis y −0.88.

WE_Y = -0.06


def fluegel(w, s, offen):
    """Ein Flügel seitlich am Gehäuse: Messingrahmen, Glashaut, Adern aus Kristall; offen = weiter abgespreizt."""
    z = s * 0.25
    umriss = [(0.05, 0.05), (0.62, 0.2), (0.74, 0.3), (0.5, 0.33), (0.1, 0.2)]
    haut = w.profil(umriss, 0.012, "glas", z=z, fase=0.0)
    teile = [haut]
    for (x0, y0), (x1, y1) in zip(umriss, umriss[1:] + umriss[:1]):
        laenge = math.hypot(x1 - x0, y1 - y0)
        stab = w.kasten(x0, x0 + laenge, y0 - 0.008, y0 + 0.008, 0.02, "messing", z=z, fase=0.0)
        w.drehe(stab, math.degrees(math.atan2(y1 - y0, x1 - x0)), (x0, y0))
        teile.append(stab)
    for (x0, y0), (x1, y1) in [((0.08, 0.12), (0.6, 0.26)), ((0.2, 0.15), (0.45, 0.3))]:
        laenge = math.hypot(x1 - x0, y1 - y0)
        ader = w.kasten(x0, x0 + laenge, y0 - 0.006, y0 + 0.006, 0.018, "kristall", z=z, fase=0.0)
        w.drehe(ader, math.degrees(math.atan2(y1 - y0, x1 - x0)), (x0, y0))
        teile.append(ader)
    if offen:
        for t in teile:
            w.rolle(t, s * -25.0, y=0.05, z=z)


def schwarm(w, ausbau):
    """Der Schwarm (Wespe): ein Nest, das mitschießt. Goldene Kühlrippen um den Lauf; ab VII Flügel aus Glas seitlich
    am Gehäuse; auf X kreisen Kristallsplitter um den Lauf."""
    for i in range(8):
        x = 1.0 + i * 0.1
        w.ring(x, x + 0.03, 0.2, 0.27 if i % 2 else 0.25, "messing", y=WE_Y, n=20)
    w.gruppe("fest")
    w.kasten(0.98, 1.82, 0.19, 0.23, 0.08, "messing", fase=0.006)
    w.gruppe("fest")
    if ausbau >= 2:
        w.kasten(0.02, 0.2, 0.02, 0.12, 0.54, "dunkel", fase=0.01)                        # Flügelwurzel
        for s in (-1, 1):
            fluegel(w, s, offen=ausbau == 3)
        w.gruppe("fest")
    if ausbau == 3:
        # Bahn der Splitter: zwei Messingreifen, die Splitter kreisen darauf
        for x in (1.22, 1.62):
            w.ring(x, x + 0.03, 0.29, 0.31, "messing", y=WE_Y, n=24)
            for k in range(3):
                a = math.tau * k / 3 + 0.5
                w.kasten(x, x + 0.03, WE_Y + math.cos(a) * 0.22, WE_Y + math.cos(a) * 0.3, 0.02, "messing",
                         z=math.sin(a) * 0.26, fase=0.0)
        w.gruppe("lauf", (0.0, WE_Y, 0.0))
        for k in range(5):
            a = math.tau * k / 5
            y, z = WE_Y + math.cos(a) * 0.36, math.sin(a) * 0.36
            splitter = w.dreh([(1.3, 0.0), (1.36, 0.05), (1.5, 0.035), (1.6, 0.0)], "kristall", y=y, z=z, n=5)
            w.rolle(splitter, math.degrees(a) * 0.5, y=y, z=z)
        w.gruppe("fest")


# --------------------------------------------------------------------------------------------------------- Grubenbrand
# Schlagwetter (Sonderwaffe, Wand): Flammrohr x 1.2 … 2.58, Mitte y ≈ 0.05, z ±0.23; Trommel unten x 0.3 … 0.9 bis y −0.79
# (z ±0.41), Gehäuse oben y 0.34, Kolben bis x −1.1. Korn vorn bei x 2.4 bis y 0.44.

def manometer(w, x, y, z, r=0.1):
    """Manometer: Messinggehäuse, Zifferblatt aus Email, roter Zeiger."""
    w.bolzen(x, y, z, r, 0.05, "messing", n=20, kopf=0.006)
    w.bolzen(x, y, z - 0.03, r * 0.85, 0.01, "email", n=20)
    for k in range(9):
        a = math.radians(-135 + k * 33.75)
        w.kasten(x + math.sin(a) * r * 0.7, x + math.sin(a) * r * 0.7 + 0.008, y + math.cos(a) * r * 0.7,
                 y + math.cos(a) * r * 0.7 + 0.008, 0.012, "schwarz" if k < 6 else "rot", z=z - 0.036, fase=0.0)
    w.gruppe("zeiger", (x, y, z - 0.04))
    w.kasten(x - 0.006, x + 0.006, y, y + r * 0.72, 0.01, "rot", z=z - 0.04, fase=0.0)
    w.gruppe("fest")


def davylampe(w, x, y):
    """Sicherheitslampe als Korn: Messingfuß, Glas, Drahtkorb, Deckel mit Haken; innen die blaue Flamme."""
    senkrecht(w, [(0.0, 0.0), (0.0, 0.055), (0.03, 0.055), (0.03, 0.0)], "messing", x, y, n=14)
    senkrecht(w, [(0.03, 0.04), (0.03, 0.045), (0.09, 0.045), (0.09, 0.04)], "glas", x, y, n=14, ring=True)
    senkrecht(w, [(0.035, 0.0), (0.035, 0.014), (0.075, 0.0)], "flamme", x, y, n=8)
    senkrecht(w, [(0.09, 0.034), (0.09, 0.04), (0.2, 0.034), (0.2, 0.028)], "zinn", x, y, n=10, ring=True)
    senkrecht(w, [(0.2, 0.0), (0.2, 0.045), (0.225, 0.04), (0.235, 0.0)], "messing", x, y, n=14)
    for k in range(4):   # Stäbe des Korbs
        a = math.tau * (k + 0.5) / 4
        w.kasten(x + math.cos(a) * 0.05 - 0.006, x + math.cos(a) * 0.05 + 0.006, y + 0.04, y + 0.2, 0.012, "messing",
                 z=math.sin(a) * 0.05, fase=0.0)
    # Haken oben
    w.ring(x - 0.02, x + 0.02, 0.02, 0.03, "messing", y=y + 0.255, n=10)


def grubenbrand(w, ausbau):
    """Grubenbrand (Schlagwetter): bringt das Wetter zum Zünden. Größere Druckflasche mit Manometer; ab VII die blaue
    Zündflamme unter der Mündung; auf X drei Düsen und die Sicherheitslampe als Korn."""
    # Druckflasche links am Flammrohr: rot, Messingkappe, Ventil, Manometer
    w.dreh([(1.0, 0.0), (1.0, 0.1), (1.06, 0.14), (1.9, 0.14), (1.98, 0.08), (2.02, 0.0)], "rot", y=-0.12, z=-0.33, n=22)
    w.ring(1.12, 1.18, 0.14, 0.152, "messing", y=-0.12, z=-0.33, n=22)
    w.ring(1.76, 1.82, 0.14, 0.152, "messing", y=-0.12, z=-0.33, n=22)
    w.rohr(0.88, 1.0, 0.045, -0.12, "messing", z=-0.33, n=12)
    w.bolzen(0.86, -0.12, -0.33, 0.07, 0.03, "stahl", n=8, kopf=0.008)                   # Handrad
    w.kasten(1.2, 1.7, -0.02, 0.06, 0.16, "stahl", z=-0.25, fase=0.006)                    # Halter
    manometer(w, 0.62, 0.02, -0.43)
    w.kasten(0.55, 0.69, -0.12, -0.04, 0.06, "messing", z=-0.41, fase=0.006)
    if ausbau >= 2:
        # Zündbrenner unter der Mündung, blaue Flamme, Gasleitung zur Flasche
        w.rohr(1.95, 2.55, 0.025, -0.16, "kupfer", n=8, fase=0.0)
        w.rohr(2.5, 2.6, 0.04, -0.16, "messing", bohrung=0.02, tiefe=0.05, n=10)
        w.gruppe("lauf", (2.6, -0.16, 0.0))
        w.dreh([(2.6, 0.0), (2.6, 0.035), (2.68, 0.03), (2.78, 0.0)], "flamme", y=-0.16, n=8)
        w.gruppe("fest")
    if ausbau == 3:
        # drei Düsen im Dreieck um das Flammrohr, ein Messingring fasst sie
        for k in range(3):
            a = math.tau * k / 3 + math.pi
            y, z = 0.05 + math.cos(a) * 0.17, math.sin(a) * 0.17
            w.rohr(2.1, 2.72, 0.055, y, "dunkel", z=z, bohrung=0.035, tiefe=0.15, n=14)
            w.ring(2.62, 2.7, 0.055, 0.075, "kupfer", y=y, z=z, n=14)
        w.ring(2.3, 2.4, 0.2, 0.25, "messing", y=0.05, n=24)
        w.ring(2.55, 2.6, 0.2, 0.25, "messing", y=0.05, n=24)
        davylampe(w, 2.3, 0.26)


# ---------------------------------------------------------------------------------------------------------- Die Teufe
# Bohrkopf (Sonderwaffe): Bohrkegel x 1.2 … 2.45, Achse y ≈ 0.14, hinten r ≈ 0.37; Gehäuse x −0.42 … 1.2, oben y 0.52,
# Kimme bis y 0.62. Kronen drehen um die Achse (dreh / gegen).

BK_Y = 0.14


def krone(w, x, r, zaehne_anzahl, stoff_zahn="kristall", laenge=0.12):
    """Bohrkrone: Stahlring mit Zähnen nach vorn."""
    w.ring(x - 0.08, x, r - 0.06, r, "dunkel", y=BK_Y, n=28)
    w.ring(x - 0.1, x - 0.08, r - 0.04, r + 0.01, "messing", y=BK_Y, n=28)
    zaehne(w, x, BK_Y, 0.0, r - 0.03, zaehne_anzahl, stoff_zahn, laenge=laenge, dicke=0.035)


def teufe(w, ausbau):
    """Die Teufe (Bohrkopf): bohrt sich durch alles. Größere Krone mit Kristallzähnen; ab VII eine zweite, die
    gegenläufig dreht; auf X die Dreifach-Krone und Spülwasser aus Licht."""
    w.gruppe("dreh_krone1", (0.0, BK_Y, 0.0))
    krone(w, 1.36, 0.44, 12)
    w.gruppe("fest")
    w.kasten(1.1, 1.24, -0.05, 0.33, 0.8, "stahl", fase=0.012)                           # Lagerbock
    for s in (-1, 1):
        w.niete(1.17, 0.14, s * 0.4, "messing", r=0.022)
    if ausbau >= 2:
        w.gruppe("gegen_krone2", (0.0, BK_Y, 0.0))
        krone(w, 1.84, 0.3, 9, laenge=0.1)
        w.gruppe("fest")
    if ausbau == 3:
        w.gruppe("dreh_krone3", (0.0, BK_Y, 0.0))
        krone(w, 2.24, 0.19, 7, laenge=0.08)
        w.gruppe("fest")
        # Spülwasser aus Licht: Glastank links am Gehäuse, Leitungen aus Kristall zu den Kronen
        w.rohr(0.2, 0.9, 0.11, 0.05, "glas", z=-0.45, n=18, fase=0.0)
        w.rohr(0.22, 0.88, 0.085, 0.05, "kristall", z=-0.45, n=14, fase=0.0)
        for x in (0.18, 0.92):
            w.ring(x - 0.03, x + 0.03, 0.1, 0.13, "messing", y=0.05, z=-0.45, n=18)
        for y, x1 in ((0.0, 1.3), (0.1, 1.78), (0.2, 2.18)):
            w.rohr(0.92, x1, 0.016, y, "kristall", z=-0.38 + (x1 - 1.3) * 0.25, n=8, fase=0.0)
        w.kasten(0.3, 0.8, -0.06, 0.0, 0.1, "stahl", z=-0.4, fase=0.004)


WAFFEN = {
    "pumpgun": schrotorgel,
    "maschinenpistole": hornisse,
    "sturmgewehr": schichtende,
    "dienstpistole": instanz,
    "wachpistole": nachtwaechter,
    "schnellfeuerpistole": naeherin,
    "revolver": richter,
    "doppelflinte": zwillingsschlund,
    "zerleger": markscheider,
    "nietkanone": vernieter,
    "wespe": schwarm,
    "schlagwetter": grubenbrand,
    "bohrkopf": teufe,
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
