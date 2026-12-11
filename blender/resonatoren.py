"""Bauteile der Resonanzen als Blender-Modelle, in Einheitsgröße (ResonanzOptik skaliert sie an die Waffe):

    python3 blender/resonatoren.py [name …]          (pip-Modul bpy 5.3.1 wie schusswaffen.py)

Schreibt spiel/assets/resonanz/<name>.glb, ein Netz mit einer Fläche je Stoff. ResonanzOptik setzt die Stoffe ein:
„metall“ (dunkles Messing), „leucht“ (Farbe der Resonanz, glimmt), „keramik“ (Isolator), „kristall“ (durchscheinend).

- zahnrad (Zeitriss): Zahnkranz um die Achse x, Innenradius 1, mit Zifferblatt-Strichen und glimmendem Innenring.
- kardan (Singularität): Ring eines Kardangelenks um x, Radius 1, mit Lagerzapfen und glimmenden Runen.
- spule (Überspannung): Isolator mit Keramikscheiben, Kupferwendel und Polkugel, längs x von −0.5 bis +0.5 (Pol vorn).
- kristall_a … kristall_c (Kristallsaat): Kristallgruppen, die vom Ursprung entlang +y wachsen, Länge 1.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402,F401  (vor bmesh)
import bmesh  # noqa: E402

from schusswaffen_baukasten import Waffe, bl  # noqa: E402

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "spiel", "assets", "resonanz")


def zahnrad(w):
    w.dreh([(-0.07, 1.0), (0.07, 1.0), (0.07, 1.13), (-0.07, 1.13)], "metall", n=60, ring=True)
    for k in range(30):   # Zähne
        teil = w.profil([(-0.055, 1.11), (0.055, 1.11), (0.04, 1.24), (-0.04, 1.24)], 0.13, "metall", fase=0.0)
        # Profil liegt in der x-y-Ebene: Zahn quer stellen (Breite tangential) und um die Achse verteilen
        w.rolle(teil, k * 12.0)
    for k in range(12):   # Striche auf beiden Stirnseiten, jeder dritte lang
        lang = k % 3 == 0
        for s in (-1, 1):
            teil = w.kasten(0.07 if s > 0 else -0.085, 0.085 if s > 0 else -0.07, 1.02, 1.11 if lang else 1.07, 0.035,
                            "leucht", fase=0.0)
            w.rolle(teil, k * 30.0 + 6.0)
    w.dreh([(-0.05, 0.97), (0.05, 0.97), (0.05, 1.0), (-0.05, 1.0)], "leucht", n=60, ring=True)   # Innenring


def kardan(w):
    w.dreh([(-0.075, 0.95), (0.075, 0.95), (0.075, 1.05), (-0.075, 1.05)], "metall", n=56, ring=True, fase=0.0)
    w.dreh([(-0.03, 1.05), (0.03, 1.05), (0.03, 1.075), (-0.03, 1.075)], "leucht", n=56, ring=True)   # Leuchtnut
    for s in (-1, 1):   # Lagerzapfen oben und unten
        w.kasten(-0.06, 0.06, min(s * 1.04, s * 1.2), max(s * 1.04, s * 1.2), 0.12, "metall", fase=0.015)
        w.kasten(-0.035, 0.035, min(s * 1.2, s * 1.24), max(s * 1.2, s * 1.24), 0.07, "leucht", fase=0.0)
    for k in range(8):   # Runen: Kerben auf der Stirnseite
        for s in (-1, 1):
            teil = w.kasten(0.07 if s > 0 else -0.09, 0.09 if s > 0 else -0.07, 0.97, 1.03, 0.07 if k % 2 else 0.04,
                            "leucht", fase=0.0)
            w.rolle(teil, k * 45.0 + 22.5)


def spule(w):
    w.rohr(-0.5, 0.36, 0.045, 0.0, "metall", n=10, fase=0.0)                                   # Kern
    for x in (-0.48, -0.40):          # Isolatorscheiben hinten
        w.dreh([(x, 0.0), (x, 0.1), (x + 0.012, 0.125), (x + 0.03, 0.125), (x + 0.042, 0.1), (x + 0.042, 0.0)],
               "keramik", n=16)
    for x in (0.27,):                 # vorn
        w.dreh([(x, 0.0), (x, 0.09), (x + 0.01, 0.11), (x + 0.025, 0.11), (x + 0.035, 0.09), (x + 0.035, 0.0)],
               "keramik", n=16)
    w.dreh([(-0.32, 0.0), (-0.32, 0.075), (0.25, 0.075), (0.25, 0.0)], "metall", n=14)            # Spulenkörper
    _wendel(w, -0.3, 0.23, 0.1, 0.032, 6.5, "leucht")
    w.dreh([(0.36, 0.0)] + [(0.47 + 0.085 * math.cos(a), 0.085 * math.sin(a)) for a in
                            [math.pi * (1 - i / 8) for i in range(1, 8)]] + [(0.555, 0.0)], "leucht", n=14)   # Polkugel
    w.dreh([(0.34, 0.0), (0.34, 0.05), (0.39, 0.05), (0.39, 0.0)], "metall", n=10)


def _wendel(w, x0, x1, r, dicke, windungen, stoff, n=6):
    """Wendel um die Achse x: Rohr mit Radius dicke auf einer Schraubenlinie mit Radius r."""
    bm = bmesh.new()
    schritte = int(windungen * 24)
    kreise = []
    for i in range(schritte + 1):
        t = i / schritte
        a = t * windungen * math.tau
        mitte = (x0 + (x1 - x0) * t, r * math.cos(a), r * math.sin(a))
        radial = (0.0, math.cos(a), math.sin(a))
        quer = (1.0, 0.0, 0.0)
        kreis = []
        for k in range(n):
            b = k * math.tau / n
            p = [mitte[j] + dicke * (math.cos(b) * radial[j] + math.sin(b) * quer[j]) for j in range(3)]
            kreis.append(bm.verts.new(bl(p[0], p[1], p[2])))
        kreise.append(kreis)
    for a, b in zip(kreise, kreise[1:]):
        for k in range(n):
            bm.faces.new([a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]])
    bm.faces.new(kreise[0])
    bm.faces.new(kreise[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return w._teil(bm, stoff, 0.0, 1, 35.0, True)


def _kristall(w, laenge, r, kipp, roll, x=0.0, z=0.0):
    """Sechskantiger Kristall mit Spitze, vom Fuß (x, 0, z) aus gekippt (kipp: in der Seitenansicht, roll: um x)."""
    teil = w.dreh([(-0.05, 0.0), (-0.05, r), (laenge * 0.78, r * 0.92), (laenge, 0.0)], "kristall", n=6, versatz=0.0)
    w.drehe(teil, 90.0 - kipp, (0.0, 0.0))
    w.rolle(teil, roll)
    w.verschiebe(teil, dx=x, dz=z)
    return teil


def kristall_a(w):
    _kristall(w, 1.0, 0.2, 4.0, 0.0)
    _kristall(w, 0.62, 0.13, 28.0, 30.0, x=0.05)
    _kristall(w, 0.45, 0.1, -32.0, -20.0, x=-0.06, z=0.03)
    _fuss(w)


def kristall_b(w):
    _kristall(w, 1.0, 0.17, -6.0, 8.0)
    _kristall(w, 0.8, 0.15, 22.0, -35.0, x=0.06, z=-0.02)
    _kristall(w, 0.4, 0.09, -38.0, 40.0, x=-0.05)
    _kristall(w, 0.3, 0.07, 45.0, 10.0, x=0.08, z=0.05)
    _fuss(w)


def kristall_c(w):
    _kristall(w, 1.0, 0.22, 0.0, 0.0)
    _kristall(w, 0.5, 0.12, -26.0, 60.0, x=-0.05, z=0.04)
    _fuss(w)


def _fuss(w):
    """Bruchstück, aus dem die Gruppe wächst."""
    w.dreh([(-0.12, 0.0), (-0.12, 0.17), (0.0, 0.2), (0.06, 0.12), (0.08, 0.0)], "metall", n=7, versatz=0.3)
    teil = w.teile[-1][0]
    w.drehe(teil, 90.0, (0.0, 0.0))
    w.verschiebe(teil, dy=-0.05)


TEILE = {
    "zahnrad": zahnrad,
    "kardan": kardan,
    "spule": spule,
    "kristall_a": kristall_a,
    "kristall_b": kristall_b,
    "kristall_c": kristall_c,
}


def main(namen):
    for name in namen or list(TEILE):
        w = Waffe(name)
        TEILE[name](w)
        werte = w.fertig_sonder(os.path.join(ZIEL, name + ".glb"), glatt=35.0)
        print("%s: %d Dreiecke aus %d Teilen, Stoffe %s" % (name, werte["dreiecke"], werte["teile"],
                                                          ", ".join(werte["stoffe"])))


if __name__ == "__main__":
    argumente = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main([a for a in argumente if not a.startswith("-")])
