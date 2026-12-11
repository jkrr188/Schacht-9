"""Die Einzelstücke von Schacht 9 als Blender-Modelle: die drei Wunderwaffen der Rohrpost (Zerleger, Nietkanone,
Bohrkopf), die goldene Wespe des Direktors und die glühende Schlagwetter der Geheimkammer.

    python3 blender/sonderwaffen.py [kennung …]          (pip-Modul bpy 5.3.1 wie schusswaffen.py)

Schreibt spiel/assets/waffen/sonder/<kennung>.glb: ein Netz mit einer Fläche je Stoff. Die Flächen heißen nach ihrem
Stoff (stahl, hell, gummi, lack, kern, gold, altgold, schwarz, stein, glut0 … glut3); waffen/sondermodell.gd setzt
dafür die Pixel-Kacheln aus Werkstoffe, die Kennfarbe der Waffe, glimmende Kerne und die Glut-Tarnung ein.
Maße wie bisher in Sondermodell: Griff am Ursprung, Lauf längs x; bei Wespe und Schlagwetter enden Kimme und Korn
auf VISIER_OBEN = 0.44, dem höchsten Punkt (Visierlinie beim Zielen).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from schusswaffen import bogen_magazin, loecher  # noqa: E402
from schusswaffen_baukasten import Waffe  # noqa: E402

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "spiel", "assets", "waffen", "sonder")
VISIER_OBEN = 0.44


# ---------------------------------------------------------------------------------------------------------- Wunderwaffen

def _geraet(w):
    """Gemeinsamer Körper der Wunderwaffen: schweres Bunkergerät mit Kühlrippen, Seitenfenstern, in denen je eine
    glimmende Energiezelle hinter Gitterstäben sitzt, Kabeln, Anzeige hinten und Gummigriff."""
    gehaeuse = w.profil([(-0.32, -0.10), (0.86, -0.10), (0.92, -0.04), (0.92, 0.36), (0.84, 0.42), (-0.26, 0.42),
                         (-0.32, 0.36)], 0.62, "stahl", fase=0.04, seg=2)
    platten = w.profil([(-0.12, 0.02), (0.74, 0.02), (0.78, 0.06), (0.78, 0.34), (-0.12, 0.34)], 0.66, "lack",
                       fase=0.012)
    fenster = [w.kasten(0.12, 0.58, 0.10, 0.27, 0.3, "stahl", z=s * 0.35, fase=0.0, behalten=False) for s in (-1, 1)]
    w.schneide(platten, *fenster)
    fenster = [w.kasten(0.12, 0.58, 0.10, 0.27, 0.3, "stahl", z=s * 0.35, fase=0.0, behalten=False) for s in (-1, 1)]
    w.schneide(gehaeuse, *fenster)
    for s in (-1, 1):
        w.dreh([(0.14, 0.0), (0.14, 0.07), (0.56, 0.07), (0.56, 0.0)], "kern", y=0.185, z=s * 0.2, n=14)   # Energiezelle
        for x in (0.14, 0.53):
            w.dreh([(x, 0.0), (x, 0.082), (x + 0.03, 0.082), (x + 0.03, 0.0)], "hell", y=0.185, z=s * 0.2, n=14)
        for x in (0.24, 0.35, 0.46):
            w.kasten(x - 0.012, x + 0.012, 0.10, 0.27, 0.025, "hell", z=s * 0.31, fase=0.0)              # Gitter
        for x in (-0.04, 0.68):
            for y in (0.08, 0.29):
                w.niete(x, y, s * 0.33, "hell", r=0.024, hoehe=0.014)
    for i in range(6):
        w.kasten(0.02 + i * 0.15, 0.065 + i * 0.15, 0.40, 0.485, 0.5, "stahl", fase=0.012)            # Kühlrippen
    w.profil([(-0.86, 0.02), (-0.32, 0.02), (-0.32, 0.34), (-0.80, 0.32), (-0.86, 0.26)], 0.42, "gummi", fase=0.03,
             seg=2)
    w.kasten(-0.38, -0.26, -0.04, 0.38, 0.52, "hell", fase=0.015)                                      # Klemmring
    w.profil([(-0.62, 0.30), (-0.38, 0.33), (-0.38, 0.37), (-0.62, 0.35)], 0.22, "stahl", fase=0.01)    # Anzeige …
    w.profil([(-0.60, 0.335), (-0.40, 0.36), (-0.40, 0.375), (-0.60, 0.35)], 0.15, "kern", fase=0.0)   # … glimmt
    w.profil([(-0.36, -0.10), (0.04, -0.10), (-0.02, -0.28), (0.02, -0.36), (-0.04, -0.46), (0.0, -0.54),
              (-0.08, -0.74), (-0.40, -0.74), (-0.38, -0.50), (-0.34, -0.28)], 0.40, "gummi", fase=0.06, seg=2)
    w.kasten(-0.42, -0.06, -0.80, -0.74, 0.42, "hell", fase=0.015)
    w.buegel(0.04, 0.46, -0.36, -0.10, 0.05, 0.12, "hell")
    w.profil([(0.16, -0.10), (0.22, -0.10), (0.22, -0.16), (0.20, -0.24), (0.16, -0.27), (0.17, -0.20)], 0.05, "hell",
             fase=0.008)
    for s in (-1, 1):   # Kabel an der Unterseite mit Schellen
        w.rohr(-0.70, 0.86, 0.035, -0.07, "hell", z=s * 0.30, n=10, fase=0.0)
        for x in (-0.5, 0.2, 0.7):
            w.kasten(x, x + 0.05, -0.12, -0.02, 0.09, "stahl", z=s * 0.30, fase=0.008)
    w.dreh([(0.90, 0.0), (0.90, 0.24), (1.0, 0.24), (1.0, 0.0)], "hell", y=0.16, n=20, fase=0.015)        # Frontring


def zerleger(w):
    """Zerleger: Gabel aus zwei Zinken oben und unten, mit glimmenden Bahnen außen und innen; im Spalt dazwischen
    sieht man den Emitterstab mit seinen leuchtenden Spulenringen."""
    _geraet(w)
    for s in (1, -1):   # s = 1 oberer Zinken, −1 unterer (gespiegelt um die Laufmitte y = 0.16)
        def y(v):
            return 0.16 + s * v
        zinken = [(0.98, y(0.09)), (1.66, y(0.11)), (1.84, y(0.15)), (1.80, y(0.22)), (1.60, y(0.245)),
                  (0.98, y(0.245))]
        w.profil(zinken if s > 0 else zinken[::-1], 0.2, "hell", fase=0.02)
        for seite in (-1, 1):   # Bahn an der Außenseite
            bahn = [(1.02, y(0.15)), (1.58, y(0.165)), (1.58, y(0.19)), (1.02, y(0.19))]
            w.profil(bahn if s > 0 else bahn[::-1], 0.012, "kern", z=seite * 0.1, fase=0.0)
            for x in (1.12, 1.36):
                w.niete(x, y(0.215), seite * 0.1, "stahl", r=0.018)
        w.kasten(1.0, 1.7, min(y(0.085), y(0.095)), max(y(0.085), y(0.095)), 0.12, "kern", fase=0.0)   # Bahn innen
    w.rohr(0.98, 1.74, 0.045, 0.16, "stahl", n=12)
    for i, x in enumerate((1.06, 1.22, 1.38, 1.54)):
        w.dreh([(x, 0.055), (x, 0.075 - i * 0.004), (x + 0.06, 0.075 - i * 0.004), (x + 0.06, 0.055)], "kern", y=0.16,
               n=16, ring=True)
    w.dreh([(1.74, 0.0), (1.74, 0.06), (1.80, 0.06), (1.88, 0.0)], "kern", y=0.16, n=12)


def nietkanone(w):
    """Nietkanone: dicker Stufenlauf mit großer Mündung (eine Niete steckt im Rohr), Trommel mit Nietköpfen unter
    dem Lauf, Drucktank mit glimmender Anzeige an der linken Seite."""
    _geraet(w)
    w.dreh([(0.98, 0.0), (0.98, 0.17), (1.30, 0.16), (1.34, 0.19), (1.42, 0.19), (1.46, 0.16), (1.60, 0.16),
            (1.60, 0.22), (1.78, 0.22), (1.78, 0.11), (1.62, 0.11), (1.62, 0.0)], "hell", y=0.18, n=20, fase=0.01)
    w.dreh([(1.58, 0.0), (1.58, 0.225), (1.64, 0.225), (1.64, 0.0)], "lack", y=0.18, n=20, fase=0.008)
    w.dreh([(1.64, 0.0), (1.64, 0.05), (1.70, 0.09), (1.72, 0.0)], "hell", y=0.18, n=12)                # Niete im Rohr
    trommel = w.bolzen(0.86, -0.26, 0.0, 0.24, 0.40, "lack", n=20, kopf=0.03)
    w.schneide(trommel, *[w.bolzen(0.86 + 0.17 * math.cos(a), -0.26 + 0.17 * math.sin(a), 0.0, 0.035, 0.5, "stahl",
                                   n=8, behalten=False) for a in [k * math.tau / 8 for k in range(8)]])
    for k in range(8):
        a = k * math.tau / 8
        for s in (-1, 1):
            w.niete(0.86 + 0.17 * math.cos(a), -0.26 + 0.17 * math.sin(a), s * 0.16, "hell", r=0.028, hoehe=0.03)
    w.bolzen(0.86, -0.26, 0.0, 0.07, 0.44, "kern", n=12)
    w.dreh([(0.0, 0.0), (0.0, 0.07), (0.04, 0.09), (0.70, 0.09), (0.74, 0.07), (0.74, 0.0)], "hell", y=0.30, z=-0.42,
           n=14)
    w.bolzen(0.37, 0.30, -0.52, 0.06, 0.02, "stahl", n=14)
    w.bolzen(0.37, 0.30, -0.535, 0.045, 0.012, "kern", n=14)
    for x in (0.12, 0.62):
        w.kasten(x, x + 0.05, 0.20, 0.32, 0.16, "stahl", z=-0.36, fase=0.008)


def bohrkopf(w):
    """Bohrkopf: runder Motorkopf mit glimmendem Lüftungsring, Spannfutter und gewendelter Bohrspitze."""
    _geraet(w)
    w.dreh([(0.98, 0.0), (0.98, 0.30), (1.10, 0.32), (1.20, 0.29), (1.20, 0.0)], "lack", y=0.17, n=22, fase=0.02)
    w.dreh([(1.06, 0.30), (1.06, 0.335), (1.13, 0.335), (1.13, 0.30)], "kern", y=0.17, n=22, ring=True)
    w.dreh([(1.20, 0.0), (1.20, 0.21), (1.34, 0.18), (1.34, 0.0)], "hell", y=0.17, n=12, fase=0.01)
    for k in range(3):   # Backen des Spannfutters
        teil = w.kasten(1.22, 1.38, 0.17 + 0.15, 0.17 + 0.2, 0.06, "stahl", fase=0.008)
        w.rolle(teil, k * 120.0, y=0.17)
    w.dreh([(1.34, 0.0), (1.34, 0.15), (2.0, 0.025), (2.04, 0.0)], "hell", y=0.17, n=14)
    for i in range(14):   # Wendel
        x = 1.38 + i * 0.044
        r = 0.15 * (1.0 - (x - 1.34) / 0.70)
        teil = w.kasten(x - 0.03, x + 0.03, 0.17 + r * 0.6, 0.17 + r + 0.035, 0.05, "hell", fase=0.006)
        w.rolle(teil, i * 52.0, y=0.17)


# ---------------------------------------------------------------------------------------------------------- Wespe

def wespe(w):
    """Die Wespe: kurze Maschinenpistole aus poliertem Gold mit schwarzen Wespenstreifen, gelochtem Laufmantel,
    Stachel-Mündung, Stangenmagazin, Drahtschulterstütze, Bernsteinaugen und einem Bernstein als Korn."""
    w.profil([(-0.33, 0.0), (0.73, 0.0), (0.76, 0.04), (0.76, 0.27), (0.72, 0.30), (-0.30, 0.30), (-0.33, 0.26)], 0.22,
             "gold", fase=0.025, seg=2)
    for i in range(4):
        x = -0.20 + i * 0.2
        w.profil([(x, -0.005), (x + 0.08, -0.005), (x + 0.08, 0.305), (x, 0.305)], 0.235, "schwarz", fase=0.01)
    schiene = w.kasten(-0.28, 0.72, 0.30, 0.345, 0.14, "altgold", fase=0.008)
    w.schneide(schiene, *[w.kasten(-0.2 + i * 0.09, -0.17 + i * 0.09, 0.325, 0.36, 0.2, "stahl", fase=0.0,
                                   behalten=False) for i in range(5)])
    mantel = w.dreh([(0.72, 0.0), (0.72, 0.085), (1.40, 0.085), (1.40, 0.0)], "altgold", y=0.17, n=16, fase=0.008)
    loecher(w, mantel, [(0.82 + i * 0.12, 0.17) for i in range(5)], 0.03)
    w.schneide(mantel, *[w.kasten(0.80 + i * 0.12, 0.84 + i * 0.12, 0.20, 0.30, 0.04, "stahl", fase=0.0,
                                  behalten=False) for i in range(5)])
    w.rohr(0.70, 1.42, 0.04, 0.17, "schwarz", n=10, fase=0.0)
    w.dreh([(1.40, 0.0), (1.40, 0.1), (1.46, 0.1), (1.56, 0.05), (1.56, 0.024), (1.48, 0.024), (1.48, 0.0)], "gold",
           y=0.17, n=16, fase=0.006)                                                        # Stachel-Mündung
    for s in (-1, 1):   # Bernsteinaugen
        w.bolzen(0.61, 0.15, s * 0.11, 0.062, 0.022, "stein", n=16, kopf=0.01)
    griff = w.profil([(-0.31, 0.0), (-0.05, 0.0), (-0.08, -0.12), (-0.05, -0.20), (-0.10, -0.30), (-0.08, -0.38),
                      (-0.14, -0.45), (-0.36, -0.45), (-0.33, -0.20)], 0.18, "schwarz", fase=0.03, seg=2)
    w.drehe(griff, 0.0, (-0.2, -0.2))
    w.kasten(-0.38, -0.12, -0.49, -0.445, 0.2, "gold", fase=0.01)
    w.buegel(-0.05, 0.24, -0.14, 0.0, 0.035, 0.06, "gold")
    w.profil([(0.06, 0.0), (0.10, 0.0), (0.10, -0.05), (0.085, -0.09), (0.065, -0.10), (0.07, -0.05)], 0.03, "gold",
             fase=0.004)
    magazin = w.kasten(0.305, 0.455, -0.75, 0.03, 0.13, "schwarz", fase=0.014)
    w.drehe(magazin, 5.0, (0.38, 0.0))
    boden = w.kasten(0.28, 0.48, -0.80, -0.745, 0.15, "gold", fase=0.01)
    w.drehe(boden, 5.0, (0.38, 0.0))
    w.kasten(0.26, 0.46, -0.08, 0.02, 0.17, "gold", fase=0.012)                           # Magazinschacht
    for s in (-1, 1):   # Drahtschulterstütze
        w.rohr(-0.93, -0.31, 0.02, 0.22, "gold", z=s * 0.085, n=8, fase=0.0)
        stange = w.rohr(-0.93, -0.31, 0.018, 0.0, "gold", z=s * 0.085, n=8, fase=0.0)
        w.drehe(stange, -8.0, (-0.31, 0.0))
        w.verschiebe(stange, dy=0.04)
    w.profil([(-0.96, -0.08), (-0.91, -0.08), (-0.91, 0.30), (-0.96, 0.30)], 0.22, "gold", fase=0.015, seg=2)
    # Kimme (weit vorn auf der Schiene) und Korn mit Bernsteinperle, beide enden auf VISIER_OBEN
    w.kasten(0.41, 0.49, 0.345, 0.375, 0.1, "altgold", fase=0.006)
    for s in (-1, 1):
        w.kasten(0.43, 0.47, 0.375, VISIER_OBEN, 0.022, "wlack", z=s * 0.027, fase=0.0)
    w.kasten(1.275, 1.325, 0.24, 0.34, 0.05, "altgold", fase=0.006)
    w.kasten(1.289, 1.311, 0.34, VISIER_OBEN - 0.03, 0.022, "wlack", fase=0.0)
    w.dreh([(1.285, 0.0), (1.285, 0.015), (1.315, 0.015), (1.315, 0.0)], "stein", y=VISIER_OBEN - 0.015, n=10)


# ---------------------------------------------------------------------------------------------------------- Schlagwetter

def schlagwetter(w):
    """Die Schlagwetter: Magazin-Schrotflinte, Gehäuse, Handschutz, Magazin und Lochschaft tragen die Glut-Tarnung;
    durch die Schlitze im Handschutz und in der Mündungsbremse sieht man den glühenden Kern."""
    w.profil([(-0.40, -0.01), (0.70, -0.01), (0.70, 0.29), (-0.36, 0.29), (-0.40, 0.25)], 0.20, "glut0", fase=0.02)
    w.kasten(-0.34, 0.66, 0.285, 0.355, 0.16, "stahl", fase=0.025, seg=2)
    handschutz = w.profil([(0.67, 0.0), (1.33, 0.02), (1.37, 0.06), (1.37, 0.20), (0.67, 0.20)], 0.22, "glut1",
                          fase=0.02)
    w.schneide(handschutz, *[w.kasten(0.80 + i * 0.18, 0.92 + i * 0.18, 0.075, 0.145, 0.1, "stahl", z=s * 0.11,
                                      fase=0.0, behalten=False) for i in range(3) for s in (-1, 1)])
    w.rohr(0.72, 1.32, 0.072, 0.11, "kern", n=12, fase=0.0)                                # glühender Kern
    w.rohr(0.65, 1.95, 0.06, 0.12, "stahl", n=14)
    w.rohr(0.68, 1.48, 0.04, 0.26, "stahl", n=10)
    w.kasten(1.465, 1.535, 0.10, 0.30, 0.09, "stahl", fase=0.008)
    bremse = w.dreh([(1.90, 0.0), (1.90, 0.1), (2.14, 0.1), (2.14, 0.05), (2.02, 0.05), (2.02, 0.0)], "stahl", y=0.12,
                    n=16, fase=0.01)
    w.schneide(bremse, *[w.kasten(x, x + 0.05, 0.05, 0.19, 0.4, "stahl", fase=0.0, behalten=False) for x in (1.94, 2.04)])
    for x in (1.95, 2.05):
        w.kasten(x, x + 0.03, 0.055, 0.185, 0.17, "kern", fase=0.0)
    # Kimme auf dem Deckel, Korn auf einem Turm, beide auf VISIER_OBEN
    w.kasten(0.46, 0.54, 0.355, 0.385, 0.12, "stahl", fase=0.006)
    for s in (-1, 1):
        w.kasten(0.48, 0.52, 0.385, VISIER_OBEN, 0.024, "stahl", z=s * 0.03, fase=0.0)
    w.kasten(1.79, 1.85, 0.18, 0.30, 0.07, "stahl", fase=0.008)
    w.kasten(1.808, 1.832, 0.30, VISIER_OBEN - 0.03, 0.024, "stahl", fase=0.0)
    w.dreh([(1.805, 0.0), (1.805, 0.015), (1.835, 0.015), (1.835, 0.0)], "kern", y=VISIER_OBEN - 0.015, n=10)
    w.kasten(0.31, 0.39, 0.175, 0.225, 0.1, "stahl", z=0.15, fase=0.006)                 # Spannhebel
    griff = w.profil([(-0.28, -0.01), (-0.04, -0.01), (-0.08, -0.14), (-0.05, -0.24), (-0.10, -0.34), (-0.08, -0.42),
                      (-0.15, -0.46), (-0.34, -0.46), (-0.32, -0.20)], 0.17, "gummi", fase=0.03, seg=2)
    w.drehe(griff, 0.0, (-0.18, -0.2))
    w.buegel(-0.06, 0.26, -0.15, 0.0, 0.035, 0.06, "stahl")
    w.profil([(0.08, -0.01), (0.12, -0.01), (0.12, -0.06), (0.105, -0.10), (0.085, -0.11), (0.09, -0.06)], 0.03,
             "stahl", fase=0.004)
    vorn, hinten, mitte, phi = bogen_magazin(w, (0.50, 0.02), 6.0, 24.0, 0.78, 0.30, 0.17)
    w.profil(vorn + hinten[::-1], 0.17, "glut2", fase=0.02)
    ex, ey = mitte[-1]
    p = phi[-1]
    c, s = math.cos(p), math.sin(p)
    d = (math.sin(p), -math.cos(p))
    w.profil([(ex + c * 0.17, ey + s * 0.17), (ex + c * 0.17 + d[0] * 0.05, ey + s * 0.17 + d[1] * 0.05),
              (ex - c * 0.17 + d[0] * 0.05, ey - s * 0.17 + d[1] * 0.05), (ex - c * 0.17, ey - s * 0.17)], 0.19, "stahl",
             fase=0.01)
    schaft = w.profil([(-0.38, 0.26), (-1.16, 0.26), (-1.16, -0.16), (-1.02, -0.16), (-0.62, -0.06), (-0.38, 0.06)], 0.17,
                      "glut3", fase=0.03, seg=2)
    w.schneide(schaft, w.profil([(-0.98, 0.02), (-0.62, 0.08), (-0.56, 0.16), (-0.98, 0.16)], 0.4, "stahl", fase=0.0,
                                behalten=False))
    w.profil([(-1.16, -0.17), (-1.24, -0.18), (-1.24, 0.28), (-1.16, 0.27)], 0.19, "gummi", fase=0.02, seg=2)
    w.kasten(-0.08, 0.08, 0.115, 0.165, 0.215, "kern", fase=0.0)                          # Glutband


SONDER = {
    "zerleger": zerleger,
    "nietkanone": nietkanone,
    "bohrkopf": bohrkopf,
    "wespe": wespe,
    "schlagwetter": schlagwetter,
}


def main(namen):
    for kennung in namen or list(SONDER):
        w = Waffe(kennung)
        SONDER[kennung](w)
        werte = w.fertig_sonder(os.path.join(ZIEL, kennung + ".glb"))
        print("%s: %d Dreiecke aus %d Teilen, Stoffe %s" % (kennung, werte["dreiecke"], werte["teile"],
                                                          ", ".join(werte["stoffe"])))


if __name__ == "__main__":
    argumente = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main([a for a in argumente if not a.startswith("-")])
