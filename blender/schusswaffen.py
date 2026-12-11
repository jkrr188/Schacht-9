"""Die Schusswaffen von Schacht 9 als Blender-Modelle (headless, per Skript):

    pip install bpy==5.3.1            (Python 3.13; oder Blender 5.x: blender -b -P blender/schusswaffen.py -- [kennung …])
    python3 blender/schusswaffen.py [kennung …]          ohne Kennung: alle

Schreibt spiel/assets/waffen/<kennung>.glb und die Quellatlanten werkstoff/<kennung>_farbe.png und _orm.png.
Danach in Godot die Pixel-Atlanten backen und importieren:

    godot --headless --path spiel --script res://waffen/optik_backen.gd
    godot --headless --path spiel --import

Stil: düsterer Bunker, dunkler brünierter Stahl und geöltes Holz, gefaste Kanten, gestanzte Bleche mit Nieten, Lack
(wird im Spiel von der Lackierung gefärbt) auf den großen Flächen. Die Maße folgen den Plätzen in waffen/halterungen.gd
(Griff am Ursprung, Lauf längs x); die Oberkante von Kimme und Korn ist der höchste Punkt (Visierlinie beim Zielen).
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from schusswaffen_baukasten import Waffe, holz_schraeg  # noqa: E402

ZIEL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "spiel", "assets", "waffen")


def bogen_magazin(w, oben, winkel, kruemmung, laenge, breite, dicke, stoff="lack", schritte=10, rand=0.0):
    """Gebogenes Stangenmagazin: Mittellinie von oben (x, y) abwärts, Neigung nach vorn von winkel bis winkel+kruemmung.
    Gibt (Profilpunkte, Endpunkt, Endwinkel) zurück; baut den Körper als Profil."""
    x, y = oben
    mitte = [(x, y)]
    phi = []
    for i in range(schritte + 1):
        t = i / schritte
        p = math.radians(winkel + kruemmung * t)
        phi.append(p)
        if i > 0:
            ds = laenge / schritte
            x += math.sin(p) * ds
            y -= math.cos(p) * ds
            mitte.append((x, y))
    vorn = [(mx + math.cos(p) * (breite / 2 - rand), my + math.sin(p) * (breite / 2 - rand)) for (mx, my), p in zip(mitte, phi)]
    hinten = [(mx - math.cos(p) * (breite / 2 - rand), my - math.sin(p) * (breite / 2 - rand)) for (mx, my), p in zip(mitte, phi)]
    return vorn, hinten, mitte, phi


def rillen(w, teil, x_von, x_bis, anzahl, y0, y1, halbe_dicke, tiefe=0.02, breite=0.022):
    """Griffrillen beidseitig in ein Teil fräsen (Verschluss von Pistolen)."""
    schritt = (x_bis - x_von) / max(anzahl - 1, 1)
    werkzeuge = []
    for i in range(anzahl):
        x = x_von + i * schritt
        for s in (-1, 1):
            werkzeuge.append(w.kasten(x - breite / 2, x + breite / 2, y0, y1, tiefe * 2, "stahl", z=s * halbe_dicke,
                                      fase=0.0, behalten=False))
    return w.schneide(teil, *werkzeuge)


def loecher(w, teil, punkte, r, laenge=0.6, n=10):
    """Löcher quer durch ein Teil (Achse z) an den Punkten (x, y)."""
    return w.schneide(teil, *[w.bolzen(x, y, 0.0, r, laenge, "stahl", n=n, behalten=False) for x, y in punkte])


def kimme(w, x0, x1, oben, fuss, breite, spalt, stoff="stahl"):
    """Kimme: Fuß und zwei Backen mit Spalt, Oberkante = oben."""
    w.kasten(x0, x1, fuss, oben - 0.035, breite, stoff, fase=0.008)
    backe = (breite - spalt) / 2
    for s in (-1, 1):
        w.kasten(x0, x1, oben - 0.04, oben, backe, stoff, z=s * (spalt / 2 + backe / 2), fase=0.004)


def korn(w, x0, x1, oben, fuss, breite=0.035, stoff="stahl"):
    w.profil([(x0, fuss), (x1, fuss), (x1 - 0.01, oben), (x0 + 0.02, oben)], breite, stoff, fase=0.004)


# ---------------------------------------------------------------------------------------------------------- Pistolen

def dienstpistole(w):
    """Dienstpistole: Stahlrahmen mit Zubehörschiene, lackierter Verschluss mit Griffrillen vorn und hinten,
    Auswurffenster rechts mit Laufkammer, geriffelte Griffschalen, Schlittenfanghebel links, Magazinboden."""
    Y = 0.55
    schlitten = w.profil([(-0.36, 0.40), (1.40, 0.40), (1.40, 0.615), (1.36, 0.66), (-0.32, 0.66), (-0.36, 0.62)], 0.26,
                         "lack", fase=0.022)
    w.schneide(schlitten, w.kasten(0.36, 0.78, 0.535, 0.72, 0.16, "stahl", z=0.11, fase=0.0, behalten=False),
               w.rohr(1.30, 1.50, 0.074, Y, "stahl", n=14, fase=0.0, behalten=False))
    rillen(w, schlitten, -0.30, -0.04, 7, 0.44, 0.63, 0.13, 0.018)
    rillen(w, schlitten, 1.08, 1.26, 5, 0.46, 0.63, 0.13, 0.016)
    w.kasten(0.37, 0.77, 0.54, 0.645, 0.13, "stahl", z=0.03, fase=0.008)               # Laufkammer im Fenster
    w.rohr(1.20, 1.45, 0.066, Y, "stahl", bohrung=0.034, tiefe=0.2, n=14)
    w.kasten(-0.385, -0.355, 0.43, 0.63, 0.16, "stahl", fase=0.006)                    # Schlittenplatte hinten
    kimme(w, -0.25, -0.11, 0.72, 0.655, 0.20, 0.05)
    korn(w, 1.20, 1.32, 0.72, 0.655, 0.045)
    w.schild(0.20, 0.52, 0.47, 0.535, -0.13, "D-01")
    # Rahmen: Staubschutz mit Schienenrillen, Griff mit Biberschwanz
    rahmen = w.profil([(-0.34, 0.40), (1.30, 0.40), (1.30, 0.31), (1.24, 0.27), (0.20, 0.27), (0.18, 0.24),
                       (0.15, 0.10), (0.17, 0.02), (0.14, -0.08), (0.16, -0.16), (0.13, -0.28), (0.14, -0.36),
                       (0.12, -0.44), (-0.30, -0.44), (-0.33, -0.38), (-0.36, -0.15), (-0.36, 0.10), (-0.34, 0.28),
                       (-0.45, 0.35), (-0.44, 0.40)], 0.22, "stahl", fase=0.02)
    w.schneide(rahmen, *[w.kasten(x, x + 0.035, 0.24, 0.295, 0.3, "stahl", fase=0.0, behalten=False)
                         for x in (0.82, 0.94, 1.06, 1.18)])
    w.profil([(0.12, 0.30), (0.10, 0.0), (0.08, -0.30), (0.07, -0.39), (-0.27, -0.39), (-0.31, -0.15), (-0.31, 0.10),
              (-0.29, 0.30)], 0.25, "griff", fase=0.02)
    for s in (-0.125, 0.125):
        w.niete(-0.10, -0.04, s, r=0.026)
    w.profil([(-0.32, -0.44), (0.14, -0.44), (0.16, -0.47), (0.12, -0.49), (-0.32, -0.49)], 0.21, "stahl", fase=0.012)
    w.profil([(0.05, 0.36), (0.46, 0.38), (0.50, 0.43), (0.44, 0.445), (0.05, 0.42)], 0.012, "stahl", z=-0.116,
             fase=0.003)
    w.bolzen(0.62, 0.35, 0.0, 0.024, 0.25, "stahl", n=8, kopf=0.005)
    w.bolzen(0.86, 0.35, -0.115, 0.032, 0.02, "stahl", n=10, kopf=0.006)
    w.buegel(0.20, 0.74, 0.06, 0.28, 0.05, 0.10, eckig=True)
    w.profil([(0.355, 0.28), (0.415, 0.28), (0.415, 0.22), (0.40, 0.165), (0.37, 0.15), (0.375, 0.20), (0.365, 0.25)],
             0.04, "stahl", fase=0.006)


def wachpistole(w):
    """Wachpistole: ältere Wachmann-Pistole mit freiliegendem Hahn, feinen Rillen, Laufbuchse vorn,
    Holzgriffschalen mit Schrauben und Plakette, Fangriemenöse, Sicherungsflügel links."""
    Y = 0.58
    schlitten = w.profil([(-0.31, 0.43), (1.40, 0.43), (1.40, 0.655), (1.36, 0.70), (-0.27, 0.70), (-0.31, 0.66)], 0.25,
                         "lack", fase=0.02)
    w.schneide(schlitten, w.kasten(0.38, 0.76, 0.57, 0.75, 0.15, "stahl", z=0.11, fase=0.0, behalten=False))
    rillen(w, schlitten, -0.26, 0.0, 10, 0.47, 0.66, 0.125, 0.014, breite=0.014)
    w.kasten(0.39, 0.75, 0.575, 0.68, 0.12, "stahl", z=0.03, fase=0.008)
    w.dreh([(1.36, 0.0), (1.36, 0.085), (1.47, 0.085), (1.48, 0.078), (1.48, 0.038), (1.30, 0.038), (1.30, 0.0)], "stahl",
           y=Y, n=16, fase=0.006)                                                          # Laufbuchse mit Mündung
    kimme(w, -0.20, -0.08, 0.75, 0.695, 0.18, 0.045)
    korn(w, 1.24, 1.34, 0.75, 0.695, 0.04)
    w.schild(0.16, 0.48, 0.50, 0.565, -0.125, "W-02")
    w.profil([(-0.34, 0.50), (-0.28, 0.50), (-0.30, 0.62), (-0.37, 0.67), (-0.45, 0.675), (-0.46, 0.64), (-0.40, 0.62),
              (-0.36, 0.56)], 0.07, "stahl", fase=0.008)                                   # Hahn
    w.profil([(-0.32, 0.43), (1.36, 0.43), (1.36, 0.35), (1.30, 0.31), (0.22, 0.31), (0.19, 0.20), (0.18, 0.0),
              (0.16, -0.36), (0.12, -0.40), (-0.30, -0.40), (-0.33, -0.34), (-0.31, 0.0), (-0.30, 0.24), (-0.36, 0.34),
              (-0.36, 0.40)], 0.21, "stahl", fase=0.02)
    schalen = w.profil([(0.13, 0.26), (0.11, -0.34), (-0.26, -0.34), (-0.26, 0.26)], 0.26, "holz", fase=0.03, seg=2)
    w.maserung(schalen, holz_schraeg(-88))
    for y in (0.17, -0.25):
        for s in (-0.13, 0.13):
            w.niete(-0.065, y, s, r=0.022)
    for s in (-0.13, 0.13):
        w.niete(-0.065, -0.04, s, "messing", r=0.045, hoehe=0.008)                      # Plakette
    w.kasten(-0.30, 0.14, -0.44, -0.40, 0.2, "stahl", fase=0.01)
    w.bolzen(-0.27, -0.45, 0.0, 0.03, 0.08, "stahl", n=8)
    w.dreh([(-0.30, 0.03), (-0.30, 0.048), (-0.24, 0.048), (-0.24, 0.03)], "stahl", y=-0.49, n=10, ring=True)
    w.profil([(-0.26, 0.40), (-0.02, 0.40), (0.02, 0.44), (-0.02, 0.47), (-0.26, 0.45)], 0.012, "stahl", z=-0.111,
             fase=0.003)                                                                   # Sicherungsflügel
    w.buegel(0.22, 0.72, 0.08, 0.31, 0.05, 0.10)
    w.profil([(0.35, 0.31), (0.41, 0.31), (0.41, 0.25), (0.395, 0.19), (0.365, 0.17), (0.37, 0.22), (0.36, 0.27)], 0.04,
             "stahl", fase=0.006)


def schnellfeuerpistole(w):
    """Schnellfeuerpistole: Verschluss mit Rillen, langer Kühlmantel mit Lochreihen (Lauf dahinter sichtbar),
    Schiene oben, Kompensator mit Schlitzen, Feuerwahlhebel, Haken für den Klappschaft."""
    Y = 0.56
    schlitten = w.profil([(-0.33, 0.42), (1.00, 0.42), (1.00, 0.70), (-0.29, 0.70), (-0.33, 0.66)], 0.25, "lack",
                         fase=0.02)
    w.schneide(schlitten, w.kasten(0.34, 0.74, 0.56, 0.75, 0.15, "stahl", z=0.11, fase=0.0, behalten=False))
    rillen(w, schlitten, -0.28, -0.02, 7, 0.46, 0.66, 0.125, 0.018)
    w.kasten(0.35, 0.73, 0.565, 0.67, 0.12, "stahl", z=0.03, fase=0.008)
    mantel = w.kasten(1.00, 2.00, 0.42, 0.68, 0.23, "stahl", fase=0.02)
    loecher(w, mantel, [(1.10 + i * 0.13, y) for i in range(7) for y in (0.495, 0.605)], 0.034)
    w.rohr(0.95, 2.04, 0.05, Y, "stahl", n=12, fase=0.0)
    komp = w.dreh([(2.00, 0.0), (2.00, 0.082), (2.13, 0.082), (2.13, 0.04), (2.05, 0.04), (2.05, 0.0)], "stahl", y=Y, n=16,
                  fase=0.008)
    w.schneide(komp, *[w.kasten(x, x + 0.025, Y + 0.02, Y + 0.12, 0.05, "stahl", fase=0.0, behalten=False)
                       for x in (2.065, 2.095)])
    schiene = w.kasten(0.25, 1.90, 0.68, 0.72, 0.14, "stahl", fase=0.006)
    w.schneide(schiene, *[w.kasten(0.33 + i * 0.1, 0.37 + i * 0.1, 0.705, 0.73, 0.2, "stahl", fase=0.0, behalten=False)
                          for i in range(15)])
    kimme(w, -0.22, -0.10, 0.76, 0.69, 0.20, 0.05)
    korn(w, 1.85, 1.95, 0.76, 0.715, 0.035)
    for s in (-0.05, 0.05):
        w.profil([(1.82, 0.715), (1.97, 0.715), (1.97, 0.745), (1.93, 0.76), (1.86, 0.76)], 0.02, "stahl", z=s,
                 fase=0.004)
    w.schild(0.10, 0.50, 0.48, 0.545, -0.125, "SF-03")
    rahmen = w.profil([(-0.34, 0.42), (2.0, 0.42), (2.0, 0.31), (1.95, 0.25), (0.24, 0.25), (0.20, 0.31), (0.18, 0.18),
                       (0.15, 0.06), (0.17, -0.02), (0.13, -0.12), (0.15, -0.20), (0.11, -0.30), (0.10, -0.39),
                       (-0.30, -0.39), (-0.34, -0.30), (-0.36, -0.10), (-0.35, 0.14), (-0.33, 0.28), (-0.42, 0.36),
                       (-0.41, 0.41)], 0.22, "stahl", fase=0.02)
    w.schneide(rahmen, *[w.kasten(x, x + 0.035, 0.22, 0.28, 0.3, "stahl", fase=0.0, behalten=False)
                         for x in (1.30, 1.42, 1.54, 1.66, 1.78)])
    w.profil([(0.12, 0.26), (0.09, -0.34), (-0.28, -0.34), (-0.30, 0.0), (-0.28, 0.26)], 0.25, "griff", fase=0.02)
    for s in (-0.125, 0.125):
        w.niete(-0.09, -0.04, s, r=0.026)
    w.kasten(-0.31, 0.12, -0.44, -0.39, 0.2, "stahl", fase=0.012)
    w.kasten(-0.44, -0.34, 0.27, 0.40, 0.12, "stahl", fase=0.012)                     # Haken für den Klappschaft
    w.profil([(-0.22, 0.34), (0.06, 0.35), (0.10, 0.39), (0.05, 0.41), (-0.22, 0.39)], 0.012, "stahl", z=-0.116,
             fase=0.003)
    w.bolzen(-0.20, 0.365, -0.116, 0.04, 0.02, "stahl", n=10, kopf=0.006)
    w.kasten(0.03, 0.07, 0.37, 0.40, 0.006, "rot", z=-0.124, fase=0.0)
    w.buegel(0.22, 0.74, 0.08, 0.26, 0.05, 0.10, eckig=True)
    w.profil([(0.355, 0.29), (0.415, 0.29), (0.41, 0.23), (0.395, 0.18), (0.365, 0.165), (0.37, 0.21), (0.36, 0.26)],
             0.04, "stahl", fase=0.006)


def revolver(w):
    """Schwerer Revolver: Vollmantel-Lauf mit Lüftungsschiene, kannelierte Trommel mit sichtbaren Kammern,
    Hahn mit Sporn, Holzgriff mit Stahlkappe, Plakette und Fangriemenring."""
    Y = 0.53
    w.profil([(0.06, 0.46), (0.14, 0.585), (0.30, 0.62), (0.82, 0.62), (0.82, 0.30), (0.76, 0.24), (0.68, 0.19),
              (0.34, 0.19), (0.28, 0.24), (0.20, 0.30), (0.06, 0.30)], 0.17, "lack", fase=0.02)
    trommel = w.dreh([(0.42, 0.0), (0.42, 0.13), (0.445, 0.152), (0.715, 0.152), (0.74, 0.13), (0.74, 0.0)], "stahl",
                     y=0.40, n=24, fase=0.0)
    werkzeuge = []
    for k in range(6):
        a = math.radians(30 + 60 * k)
        werkzeuge.append(w.dreh([(0.47, 0.0), (0.50, 0.046), (0.66, 0.046), (0.69, 0.0)], "stahl",
                                y=0.40 + 0.168 * math.cos(a), z=0.168 * math.sin(a), n=10, behalten=False))
        b = math.radians(60 * k)
        werkzeuge.append(w.rohr(0.69, 0.80, 0.032, 0.40 + 0.088 * math.cos(b), "stahl", z=0.088 * math.sin(b), n=10,
                                fase=0.0, behalten=False))
    w.schneide(trommel, *werkzeuge)
    for k in range(6):   # Geschossspitzen aus Messing in den Kammern
        b = math.radians(60 * k)
        w.dreh([(0.66, 0.0), (0.66, 0.026), (0.71, 0.026), (0.725, 0.014), (0.73, 0.0)], "messing",
               y=0.40 + 0.088 * math.cos(b), z=0.088 * math.sin(b), n=8)
    w.rohr(0.38, 0.80, 0.03, 0.40, "stahl", n=10, fase=0.0)                            # Achse
    w.rohr(0.74, 1.79, 0.075, Y, "stahl", bohrung=0.036, tiefe=0.25, n=16)
    w.profil([(0.80, 0.50), (1.79, 0.50), (1.79, 0.42), (1.74, 0.37), (0.84, 0.37), (0.80, 0.40)], 0.13, "lack",
             fase=0.03, seg=2)
    schiene = w.kasten(0.80, 1.79, 0.58, 0.625, 0.07, "stahl", fase=0.006)
    w.schneide(schiene, *[w.kasten(0.92 + i * 0.1, 0.97 + i * 0.1, 0.60, 0.64, 0.1, "stahl", fase=0.0, behalten=False)
                          for i in range(7)])
    w.profil([(1.56, 0.62), (1.78, 0.62), (1.78, 0.655), (1.74, 0.67), (1.66, 0.67)], 0.04, "stahl", fase=0.004)
    kimme(w, 0.36, 0.48, 0.67, 0.61, 0.14, 0.04)
    w.profil([(0.04, 0.46), (0.16, 0.48), (0.17, 0.55), (0.10, 0.60), (0.0, 0.63), (-0.05, 0.63), (-0.06, 0.60),
              (0.02, 0.57), (0.05, 0.52)], 0.07, "stahl", fase=0.008)                    # Hahn mit Sporn
    w.kasten(0.24, 0.36, 0.44, 0.49, 0.02, "stahl", z=-0.095, fase=0.004)               # Trommelriegel
    w.schild(1.10, 1.42, 0.41, 0.465, -0.065, "R-04")
    w.buegel(0.30, 0.70, -0.04, 0.20, 0.045, 0.09)
    w.profil([(0.43, 0.20), (0.47, 0.20), (0.47, 0.13), (0.46, 0.08), (0.44, 0.05), (0.445, 0.10), (0.435, 0.15)], 0.035,
             "stahl", fase=0.005)
    griff = w.profil([(0.06, 0.30), (0.28, 0.24), (0.30, 0.20), (0.24, 0.08), (0.17, -0.06), (0.12, -0.20),
                      (0.10, -0.28), (-0.16, -0.30), (-0.20, -0.24), (-0.10, -0.02), (-0.04, 0.16), (0.0, 0.30)], 0.19,
                     "holz", fase=0.05, seg=2, winkel=30)
    w.maserung(griff, holz_schraeg(-65))
    w.profil([(0.0, 0.30), (-0.04, 0.16), (-0.10, -0.02), (-0.20, -0.24), (-0.235, -0.235), (-0.135, -0.02),
              (-0.075, 0.16), (-0.035, 0.30)], 0.12, "stahl", fase=0.01)                 # Griffrücken
    w.profil([(-0.18, -0.29), (0.10, -0.275), (0.10, -0.32), (-0.18, -0.34)], 0.17, "stahl", fase=0.012)
    w.dreh([(-0.07, 0.028), (-0.07, 0.044), (-0.02, 0.044), (-0.02, 0.028)], "stahl", y=-0.385, n=10, ring=True)
    for s in (-0.095, 0.095):
        w.niete(0.06, -0.03, s, "messing", r=0.035, hoehe=0.008)


# ---------------------------------------------------------------------------------------------------------- Schrot

def pumpgun(w):
    """Pumpgun: lackiertes Gehäuse mit Auswurffenster links, Lauf mit gelochtem Hitzeschild, Röhrenmagazin mit
    Kappe, gerippter Holzvorderschaft an Aktionsstangen, Holzschaft mit Gummikappe, Lochkimme und Korn."""
    Y = 0.22
    gehaeuse = w.profil([(0.30, -0.13), (1.34, -0.13), (1.34, 0.31), (0.42, 0.31), (0.30, 0.25)], 0.24, "lack", fase=0.02)
    w.schneide(gehaeuse, w.kasten(0.62, 1.06, 0.09, 0.25, 0.1, "stahl", z=-0.12, fase=0.0, behalten=False),
               w.kasten(0.55, 1.15, -0.16, -0.08, 0.14, "stahl", fase=0.0, behalten=False))
    w.kasten(0.98, 1.04, 0.10, 0.24, 0.03, "stahl", z=-0.075, fase=0.006)               # Verschluss im Fenster …
    w.dreh([(0.66, 0.0), (0.66, 0.056), (0.73, 0.056), (0.73, 0.0)], "messing", y=0.17, z=-0.05, n=14, fase=0.006)
    w.dreh([(0.73, 0.0), (0.73, 0.05), (0.97, 0.05), (0.98, 0.04), (0.98, 0.0)], "rot", y=0.17, z=-0.05, n=14)  # … Hülse
    for x in (0.45, 1.24):
        for s in (-0.12, 0.12):
            w.niete(x, 0.22, s)
    w.schild(0.55, 0.95, -0.06, 0.01, -0.12, "P-05")
    w.rohr(1.30, 4.35, 0.085, Y, "stahl", bohrung=0.062, tiefe=0.4, n=18)
    schild = w.kasten(1.45, 2.95, 0.15, 0.335, 0.20, "stahl", fase=0.03, seg=2)
    loecher(w, schild, [(1.56 + i * 0.165, 0.27) for i in range(9)], 0.042)
    w.rohr(1.30, 4.10, 0.072, 0.0, "stahl", n=14)
    w.dreh([(4.08, 0.0), (4.08, 0.085), (4.20, 0.085), (4.22, 0.06), (4.22, 0.0)], "stahl", y=0.0, n=12, fase=0.0)
    w.kasten(3.90, 4.02, -0.07, 0.30, 0.17, "stahl", fase=0.012)                       # Laufschelle
    w.bolzen(3.96, 0.11, 0.0, 0.028, 0.2, "stahl", n=8)
    # Vorderschaft: Rippen aus der Drehkontur, Aktionsstangen zum Gehäuse
    kontur = [(1.40, 0.0), (1.40, 0.11)]
    for i in range(7):
        x = 1.47 + i * 0.13
        kontur += [(x, 0.13), (x + 0.08, 0.13), (x + 0.09, 0.118), (x + 0.12, 0.118)]
    kontur += [(2.38, 0.13), (2.42, 0.11), (2.42, 0.0)]
    vorder = w.dreh(kontur, "holz", y=0.03, n=16, sz=0.95)
    w.maserung(vorder, lambda x, y, z: holz_schraeg(0)(x, y * 1.4, z))
    for s in (-0.085, 0.085):
        w.kasten(1.32, 1.42, -0.02, 0.05, 0.02, "stahl", z=s, fase=0.003)
    # Lochkimme hinten auf dem Gehäuse, Korn vorn (Oberkante 0.38)
    w.kasten(0.40, 0.62, 0.30, 0.335, 0.14, "stahl", fase=0.008)
    w.dreh([(0.47, 0.022), (0.47, 0.045), (0.53, 0.045), (0.53, 0.022)], "stahl", y=0.335, n=16, ring=True)
    for s in (-0.06, 0.06):
        w.profil([(0.42, 0.33), (0.60, 0.33), (0.58, 0.38), (0.45, 0.38)], 0.02, "stahl", z=s, fase=0.004)
    w.kasten(4.12, 4.30, 0.29, 0.325, 0.06, "stahl", fase=0.006)
    korn(w, 4.19, 4.27, 0.36, 0.32, 0.03)
    w.dreh([(4.205, 0.0), (4.205, 0.014), (4.23, 0.02), (4.255, 0.014), (4.255, 0.0)], "messing", y=0.36, n=10)
    # Abzug, Bügel, Schaft
    w.buegel(0.19, 0.73, -0.34, -0.12, 0.05, 0.10)
    w.profil([(0.38, -0.13), (0.43, -0.13), (0.43, -0.17), (0.415, -0.22), (0.385, -0.24), (0.39, -0.19)], 0.035,
             "stahl", fase=0.005)
    schaft = w.profil([(0.30, 0.28), (0.30, -0.12), (0.12, -0.16), (0.02, -0.26), (-0.08, -0.40), (-0.16, -0.47),
                       (-0.32, -0.47), (-0.36, -0.40), (-0.50, -0.36), (-1.36, -0.52), (-1.36, 0.20), (-1.30, 0.24),
                       (-0.40, 0.26)], 0.18, "holz", fase=0.04, seg=2, winkel=30)
    w.maserung(schaft, holz_schraeg(-8))
    w.profil([(-1.36, -0.53), (-1.45, -0.56), (-1.45, 0.235), (-1.36, 0.215)], 0.19, "griff", fase=0.02, seg=2)
    w.kasten(-0.30, -0.12, -0.50, -0.465, 0.15, "stahl", fase=0.008)                  # Griffkappe
    w.bolzen(-1.05, -0.43, 0.0, 0.03, 0.2, "stahl", n=8)                               # Riemenbügel


def doppelflinte(w):
    """Abgesägte Doppelflinte: zwei Läufe nebeneinander mit Mittelschiene und Perlkorn, lackierte Basküle mit zwei
    freiliegenden Hähnen und Öffnerhebel, Holzvorderschaft mit Stahlspitze, Pistolengriff aus Holz, zwei Abzüge."""
    Y = 0.405
    for s in (-0.105, 0.105):
        w.rohr(0.85, 3.29, 0.112, Y, "stahl", z=s, bohrung=0.088, tiefe=0.5, n=20, fase=0.006)
    w.kasten(0.9, 3.27, 0.48, 0.525, 0.07, "stahl", fase=0.006)                         # Schiene oben
    w.kasten(1.0, 3.2, 0.30, 0.36, 0.08, "stahl", fase=0.006)
    w.dreh([(3.18, 0.0), (3.18, 0.018), (3.21, 0.022), (3.24, 0.018), (3.24, 0.0)], "messing", y=0.545, n=10)  # Perlkorn
    w.kasten(3.17, 3.25, 0.52, 0.545, 0.03, "stahl", fase=0.0)
    bask = w.profil([(0.80, 0.06), (1.10, 0.04), (1.64, 0.10), (1.64, 0.50), (0.98, 0.51), (0.82, 0.44)], 0.40, "lack",
                    fase=0.035, seg=2)
    w.schneide(bask, w.kasten(0.86, 0.98, 0.30, 0.60, 0.22, "stahl", fase=0.0, behalten=False))
    for x, y in ((1.05, 0.38), (1.40, 0.38), (1.40, 0.18)):
        for s in (-0.2, 0.2):
            w.niete(x, y, s, r=0.028)
    w.schild(1.10, 1.50, 0.22, 0.29, -0.2, "DF-02")
    for s in (-0.12, 0.12):   # Hähne
        w.profil([(0.70, 0.36), (0.88, 0.40), (0.90, 0.47), (0.82, 0.535), (0.70, 0.555), (0.66, 0.54), (0.68, 0.50),
                  (0.76, 0.47), (0.72, 0.42)], 0.05, "stahl", z=s, fase=0.008)
        w.bolzen(0.80, 0.40, s * 1.55, 0.04, 0.04, "stahl", n=10, kopf=0.008)
    w.profil([(0.62, 0.44), (0.96, 0.47), (0.96, 0.51), (0.62, 0.48)], 0.08, "stahl", fase=0.01)   # Öffnerhebel
    vorder = w.profil([(1.64, 0.10), (2.92, 0.14), (2.97, 0.20), (2.94, 0.33), (1.64, 0.33)], 0.30, "holz", fase=0.045,
                      seg=2)
    w.maserung(vorder, holz_schraeg(2))
    w.kasten(2.86, 2.95, 0.15, 0.33, 0.31, "stahl", fase=0.01)
    w.buegel(0.29, 0.76, -0.17, 0.06, 0.05, 0.10)
    for x in (0.40, 0.56):
        w.profil([(x, 0.06), (x + 0.05, 0.06), (x + 0.05, 0.0), (x + 0.035, -0.06), (x + 0.005, -0.08), (x + 0.01, -0.02)],
                 0.035, "stahl", fase=0.005)
    griff = w.profil([(0.80, 0.42), (0.80, 0.04), (0.70, 0.0), (0.30, 0.02), (0.15, -0.10), (0.02, -0.30),
                      (-0.10, -0.44), (-0.36, -0.44), (-0.40, -0.34), (-0.20, -0.10), (0.0, 0.20), (0.30, 0.40),
                      (0.62, 0.46)], 0.22, "holz", fase=0.05, seg=2, winkel=30)
    w.maserung(griff, holz_schraeg(-40))
    w.profil([(-0.36, -0.44), (-0.10, -0.44), (-0.12, -0.49), (-0.37, -0.49), (-0.41, -0.40)], 0.2, "stahl", fase=0.012)


# ---------------------------------------------------------------------------------------------------------- Dauerfeuer

def maschinenpistole(w):
    """Maschinenpistole: gestanztes Kastengehäuse mit Rippen, Spannschieber oben links, Schiene, Lochkimme und Korn
    mit Schutzohren, gelochter Laufmantel, gerades Stangenmagazin vor dem Abzug, Drahtklappschaft."""
    Y = 0.42
    gehaeuse = w.profil([(-0.30, 0.12), (1.86, 0.12), (1.86, 0.62), (1.80, 0.66), (-0.24, 0.66), (-0.30, 0.60)], 0.22,
                        "lack", fase=0.02)
    w.schneide(gehaeuse, w.kasten(0.10, 1.10, 0.50, 0.56, 0.06, "stahl", z=-0.11, fase=0.0, behalten=False),
               w.kasten(0.95, 1.40, 0.30, 0.52, 0.1, "stahl", z=0.11, fase=0.0, behalten=False))
    w.kasten(0.97, 1.38, 0.32, 0.50, 0.04, "stahl", z=0.07, fase=0.006)                 # Verschluss rechts
    w.bolzen(0.78, 0.53, -0.13, 0.03, 0.08, "stahl", n=8)                               # Spannschieber …
    w.profil([(0.70, 0.50), (0.86, 0.50), (0.88, 0.56), (0.70, 0.58)], 0.05, "stahl", z=-0.18, fase=0.01)
    for x in (-0.15, 0.30, 0.65, 1.55, 1.75):   # Nieten unten an den Blechen
        for s in (-0.11, 0.11):
            w.niete(x, 0.20, s)
    for x0 in (1.45,):                                                                  # Prägerippe vorn
        for s in (-0.11, 0.11):
            w.kasten(x0, x0 + 0.32, 0.30, 0.48, 0.02, "lack", z=s, fase=0.008)
    w.schild(0.25, 0.65, 0.27, 0.34, -0.11, "MP-05")
    schiene = w.kasten(0.20, 1.70, 0.66, 0.71, 0.15, "stahl", fase=0.006)
    w.schneide(schiene, *[w.kasten(0.28 + i * 0.1, 0.32 + i * 0.1, 0.69, 0.72, 0.2, "stahl", fase=0.0, behalten=False)
                          for i in range(14)])
    # Lochkimme hinten, Korn mit Schutzohren vorn (Oberkante 0.92)
    w.kasten(-0.28, -0.04, 0.66, 0.72, 0.18, "stahl", fase=0.01)
    w.profil([(-0.24, 0.72), (-0.08, 0.72), (-0.10, 0.92), (-0.22, 0.92)], 0.12, "stahl", fase=0.01)
    w.schneide(w.teile[-1][0], w.bolzen(-0.16, 0.85, 0.0, 0.025, 0.3, "stahl", n=10, behalten=False))
    w.kasten(1.70, 1.86, 0.66, 0.74, 0.14, "stahl", fase=0.01)
    for s in (-0.055, 0.055):
        w.profil([(1.70, 0.74), (1.86, 0.74), (1.86, 0.86), (1.82, 0.92), (1.74, 0.92), (1.70, 0.86)], 0.022, "stahl",
                 z=s, fase=0.004)
    korn(w, 1.75, 1.83, 0.92, 0.74, 0.03)
    # Laufmantel und Mündung
    mantel = w.dreh([(1.86, 0.0), (1.86, 0.105), (2.18, 0.105), (2.18, 0.0)], "stahl", y=Y, n=16, fase=0.01)
    loecher(w, mantel, [(1.93 + i * 0.07, Y) for i in range(4)], 0.026)
    w.rohr(1.80, 2.25, 0.055, Y, "stahl", bohrung=0.03, tiefe=0.2, n=14)
    # Griff, Bügel, Abzug, Magazin
    w.profil([(0.20, 0.12), (0.18, 0.02), (0.14, -0.10), (0.16, -0.18), (0.12, -0.28), (0.10, -0.42), (0.06, -0.46),
              (-0.26, -0.46), (-0.30, -0.40), (-0.24, -0.10), (-0.24, 0.12)], 0.19, "griff", fase=0.03, seg=2)
    w.kasten(-0.27, 0.08, -0.50, -0.455, 0.17, "stahl", fase=0.008)
    w.buegel(0.20, 0.62, -0.06, 0.13, 0.045, 0.09)
    w.profil([(0.355, 0.20), (0.405, 0.20), (0.40, 0.13), (0.385, 0.07), (0.355, 0.045), (0.36, 0.10), (0.35, 0.15)],
             0.035, "stahl", fase=0.005)
    w.kasten(0.66, 1.04, -0.10, 0.14, 0.20, "stahl", fase=0.015)                       # Magazinschacht
    w.kasten(0.70, 1.00, -0.86, 0.10, 0.15, "lack", fase=0.016)                        # Magazin …
    for y in (-0.72, -0.52, -0.32):
        w.kasten(0.73, 0.97, y, y + 0.06, 0.165, "lack", fase=0.01)                    # … mit Prägerippen
    w.kasten(0.68, 1.02, -0.90, -0.855, 0.17, "stahl", fase=0.01)
    # Drahtklappschaft
    w.kasten(-0.36, -0.26, 0.22, 0.62, 0.12, "stahl", fase=0.012)                     # Gelenk
    for s in (-0.07, 0.07):
        w.dreh([(-1.74, 0.0), (-1.74, 0.025), (-0.36, 0.025), (-0.36, 0.0)], "stahl", y=0.56, z=s, n=8)
        stange = w.dreh([(-1.74, 0.0), (-1.74, 0.025), (-0.36, 0.025), (-0.36, 0.0)], "stahl", y=0.0, z=s, n=8)
        w.drehe(stange, 10.5, (-0.36, 0.0))
        w.verschiebe(stange, dy=0.26)
    w.profil([(-1.82, -0.10), (-1.72, -0.10), (-1.72, 0.74), (-1.82, 0.74)], 0.2, "stahl", fase=0.02, seg=2)
    w.profil([(-1.80, -0.06), (-1.74, -0.06), (-1.74, 0.70), (-1.80, 0.70)], 0.22, "griff", fase=0.012)


# ---------------------------------------------------------------------------------------------------------- Sturmgewehr

def sturmgewehr(w):
    """Schwerer Bunkerkarabiner: gestanztes Gehäuse mit Nieten, Spannhebel links im offenen Fenster, Holzschaft,
    Holzhandschutz zweiteilig, gebogenes Magazin, Mündungsbremse mit Schlitzen, Korn mit Schutzohren."""
    Y = 0.58   # Laufachse
    # Gehäuse (Lack) mit Magazinschacht unten
    gehaeuse = w.profil([(-0.20, 0.36), (-0.16, 0.32), (0.70, 0.32), (0.73, 0.27), (1.10, 0.27), (1.13, 0.32),
                         (1.45, 0.32), (1.45, 0.70), (-0.20, 0.70)], 0.18, "lack", fase=0.016)
    fenster = w.kasten(0.62, 1.12, 0.50, 0.645, 0.10, "stahl", z=-0.09, fase=0.0, behalten=False)
    w.schneide(gehaeuse, fenster)
    w.kasten(0.66, 1.08, 0.525, 0.62, 0.03, "stahl", z=-0.055, fase=0.006)             # Verschluss im Fenster
    w.bolzen(1.0, 0.572, -0.115, 0.032, 0.11, "stahl", n=10, kopf=0.008)               # Spannhebel …
    w.bolzen(1.0, 0.572, -0.175, 0.048, 0.035, "stahl", n=12, kopf=0.012)              # … mit Knauf
    # Sicherungshebel links: Platte mit Griffnase
    w.profil([(0.02, 0.615), (0.52, 0.595), (0.56, 0.555), (0.50, 0.545), (0.02, 0.575)], 0.012, "stahl", z=-0.097,
             fase=0.003)
    w.bolzen(0.04, 0.595, -0.098, 0.038, 0.02, "stahl", n=10, kopf=0.006)
    for x in (0.0, 0.26, 0.52, 1.24, 1.38):   # Nieten der Stanzteile
        for s in (-0.09, 0.09):
            w.niete(x, 0.45, s)
    w.schild(0.10, 0.50, 0.37, 0.43, -0.09, "S9-08")
    # Deckel oben (Stahl) mit Rippen und Rastknopf hinten
    w.profil([(-0.24, 0.70), (1.36, 0.70), (1.36, 0.775), (1.31, 0.795), (-0.18, 0.795), (-0.24, 0.765)], 0.17, "stahl",
             fase=0.03, seg=2)
    for x in (0.12, 0.42, 0.72, 1.02):
        w.kasten(x, x + 0.05, 0.79, 0.81, 0.11, "stahl", fase=0.008)
    w.dreh([(-0.31, 0.0), (-0.31, 0.028), (-0.24, 0.028), (-0.24, 0.0)], "stahl", y=0.735, n=10, fase=0.006)
    # Kimme auf dem Visierfuß: Blatt mit zwei Backen, Oberkante 0.86 = Visierlinie
    w.kasten(1.36, 1.66, 0.68, 0.78, 0.16, "stahl", fase=0.015)
    w.kasten(1.40, 1.62, 0.775, 0.80, 0.10, "stahl", fase=0.006)
    for s in (-0.03, 0.03):
        w.kasten(1.44, 1.50, 0.795, 0.86, 0.028, "stahl", z=s, fase=0.004)
    # Laufring vorn am Gehäuse, Handschutz aus Holz (unten mit Fingermulden, oben um das Gasrohr)
    w.kasten(1.45, 1.56, 0.34, 0.70, 0.19, "stahl", fase=0.012)
    w.profil([(1.56, 0.37), (1.62, 0.335), (1.74, 0.35), (1.86, 0.335), (1.98, 0.35), (2.10, 0.335), (2.40, 0.335),
              (2.52, 0.37), (2.52, 0.625), (1.56, 0.625)], 0.21, "holz", fase=0.04, seg=2, winkel=40)
    w.kasten(2.52, 2.61, 0.35, 0.67, 0.20, "stahl", fase=0.012)                       # Halteband vorn
    w.bolzen(2.565, 0.40, -0.11, 0.03, 0.03, "stahl", n=8, kopf=0.006)
    w.dreh([(1.67, 0.0), (1.67, 0.062), (1.71, 0.078), (2.46, 0.078), (2.50, 0.066), (2.50, 0.0)], "holz", y=0.73, n=14,
           sz=1.05)
    # Gasrohr, Gasblock, Lauf, Reinigungsstab
    w.rohr(2.50, 3.00, 0.048, 0.73, "stahl", n=12)
    w.kasten(2.96, 3.15, 0.50, 0.79, 0.15, "stahl", fase=0.02)
    w.bolzen(3.055, 0.73, 0.0, 0.03, 0.17, "stahl", n=8, kopf=0.006)
    w.rohr(1.50, 3.60, 0.055, Y, "stahl", n=16)
    w.rohr(2.64, 3.36, 0.016, 0.45, "stahl", n=8, fase=0.0)
    w.dreh([(3.34, 0.0), (3.34, 0.026), (3.41, 0.026), (3.42, 0.0)], "stahl", y=0.45, n=8)
    w.kasten(3.28, 3.40, 0.46, 0.53, 0.07, "stahl", fase=0.008)                       # Bajonettnase
    # Kornfuß mit Schutzohren und Kornstift (Oberkante 0.86)
    w.kasten(3.38, 3.56, 0.50, 0.70, 0.15, "stahl", fase=0.02)
    w.profil([(3.42, 0.69), (3.52, 0.69), (3.50, 0.79), (3.44, 0.79)], 0.11, "stahl", fase=0.008)
    for s in (-0.055, 0.055):
        w.profil([(3.40, 0.69), (3.54, 0.69), (3.54, 0.80), (3.50, 0.86), (3.44, 0.86), (3.40, 0.80)], 0.022, "stahl",
                 z=s, fase=0.005)
    w.kasten(3.463, 3.483, 0.78, 0.86, 0.018, "stahl", fase=0.0)
    # Mündungsbremse mit Bohrung und Schlitzen
    bremse = w.dreh([(3.56, 0.0), (3.56, 0.068), (3.60, 0.074), (3.82, 0.074), (3.82, 0.034), (3.64, 0.034),
                     (3.64, 0.0)], "stahl", y=Y, n=16, fase=0.008)
    w.schneide(bremse, *[w.kasten(x, x + 0.04, Y - 0.045, Y + 0.045, 0.3, "stahl", fase=0.0, behalten=False)
                         for x in (3.66, 3.725)])
    # Abzugsbügel, Abzug, Pistolengriff (Holz) mit Stahlkappe
    w.profil([(0.26, 0.32), (0.26, 0.20), (0.30, 0.13), (0.70, 0.13), (0.76, 0.20), (0.76, 0.32), (0.71, 0.32),
              (0.71, 0.21), (0.68, 0.18), (0.33, 0.18), (0.31, 0.21), (0.31, 0.32)], 0.07, "stahl", fase=0.012)
    w.profil([(0.37, 0.32), (0.43, 0.32), (0.425, 0.26), (0.41, 0.21), (0.38, 0.19), (0.39, 0.23), (0.385, 0.28)],
             0.035, "stahl", fase=0.006)
    griff = w.profil([(-0.15, 0.32), (0.25, 0.32), (0.22, 0.15), (0.16, 0.0), (0.13, -0.12), (0.10, -0.24),
                      (0.05, -0.30), (-0.30, -0.30), (-0.33, -0.25), (-0.26, -0.05), (-0.20, 0.15)], 0.15, "holz",
                     fase=0.04, seg=2, winkel=30)
    w.maserung(griff, holz_schraeg(-75))
    w.kasten(-0.30, 0.05, -0.335, -0.295, 0.13, "stahl", fase=0.01)
    for s in (-0.075, 0.075):
        w.niete(-0.09, 0.02, s, r=0.028)
    # Magazin: gebogen, Lack, mit gepresster Mittelbahn und Stahlboden
    vorn, hinten, mitte, phi = bogen_magazin(w, (0.91, 0.31), 8.0, 32.0, 1.05, 0.30, 0.12)
    w.profil(vorn + hinten[::-1], 0.12, "lack", fase=0.014)
    v2, h2, _, _ = bogen_magazin(w, (0.91, 0.25), 8.0, 32.0, 0.92, 0.30, 0.12, rand=0.05)
    w.profil(v2[1:] + h2[1:][::-1], 0.14, "lack", fase=0.01)
    ex, ey = mitte[-1]
    p = phi[-1]
    c, s = math.cos(p), math.sin(p)
    d = (math.sin(p), -math.cos(p))
    w.profil([(ex + c * 0.17, ey + s * 0.17), (ex + c * 0.17 + d[0] * 0.045, ey + s * 0.17 + d[1] * 0.045),
              (ex - c * 0.17 + d[0] * 0.045, ey - s * 0.17 + d[1] * 0.045), (ex - c * 0.17, ey - s * 0.17)],
             0.14, "stahl", fase=0.01)
    # Schaft (Holz) mit Stahlkappe und Verbindung zum Gehäuse
    w.profil([(-0.20, 0.68), (-0.20, 0.36), (-0.40, 0.33), (-0.75, 0.22), (-1.20, 0.05), (-1.58, -0.10), (-1.60, -0.06),
              (-1.60, 0.54), (-1.56, 0.58), (-0.60, 0.645)], 0.17, "holz", fase=0.035, seg=2, winkel=30)
    w.profil([(-1.60, -0.085), (-1.665, -0.105), (-1.665, 0.565), (-1.60, 0.555)], 0.18, "stahl", fase=0.012)
    for s in (-0.085, 0.085):
        w.niete(-0.42, 0.50, s, r=0.026)


WAFFEN = {
    "dienstpistole": dienstpistole,
    "wachpistole": wachpistole,
    "schnellfeuerpistole": schnellfeuerpistole,
    "revolver": revolver,
    "pumpgun": pumpgun,
    "doppelflinte": doppelflinte,
    "maschinenpistole": maschinenpistole,
    "sturmgewehr": sturmgewehr,
}


def main(namen):
    for kennung in namen or list(WAFFEN):
        w = Waffe(kennung)
        WAFFEN[kennung](w)
        werte = w.fertig(ZIEL)
        print("%s: %d Dreiecke aus %d Teilen" % (kennung, werte["dreiecke"], werte["teile"]))


if __name__ == "__main__":
    argumente = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    main([a for a in argumente if not a.startswith("-")])
