"""Ausrüstung der Gegner aus Blender: Helme, Werkzeug, Schild, Rucksäcke und Bossteile für die Etagen-Gegner und Bosse.

    python3.13 blender/gegner.py                 alles bauen (spiel/assets/gegner/ausruestung/*.glb)
    python3.13 blender/gegner.py grubenhelm      nur diese
    python3.13 blender/gegner.py --liste         Namen zeigen

Braucht Blender als Python-Modul (pip install bpy==5.3.1, Python 3.13), Werkzeug aus blender/bunker/werkzeug.py.
Danach in Godot importieren (godot --headless --path spiel --import). Aufgesetzt werden die Teile von Montur
(spiel/gegner/montur.gd) an die Knochen der Blockmänner.

Maße in Metern für einen gewöhnlichen Blockmann (Kopf 0,45 m, Brust etwa 0,5 m breit). Achsen wie im Bausatz:
Blender x = Godot x, Blender −y = Godot +z (vorn, Blickrichtung des Zombies), z = oben.
Ursprung je nach Platz: Kopfteile = Mitte des Kopfkastens · Rückenteile = Mitte der Rückseite der Brust, das Teil
reicht nach +y (hinten) · Schild = Mitte seiner Rückseite, die Front zeigt nach −y · Handteile = Griffpunkt der Faust,
das Werkzeug liegt längs z (Kopf des Werkzeugs nach +z) · Spule = Mitte ihrer Unterseite.
Stil: kantig und grob (wenige Segmente) passend zu den Kästen, dunkler Stahl, abgestoßener Lack, wenig Leuchtendes.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "bunker"))

import werkzeug  # noqa: E402
from werkzeug import Modell, Stoff, leeren  # noqa: E402

werkzeug.ZIEL = Path(__file__).resolve().parent.parent / "spiel" / "assets" / "gegner" / "ausruestung"

STAHL = Stoff("stahl", (0.3, 0.31, 0.31), 0.45, 0.85)
STAHL_DUNKEL = Stoff("stahl-dunkel", (0.1, 0.1, 0.105), 0.55, 0.7)
STAHL_ROST = Stoff("stahl-rost", (0.27, 0.15, 0.08), 0.8, 0.5)
CHROM = Stoff("chrom", (0.7, 0.7, 0.72), 0.2, 1.0)
MESSING = Stoff("messing", (0.6, 0.45, 0.2), 0.35, 1.0)
KUPFER = Stoff("kupfer", (0.62, 0.3, 0.14), 0.35, 1.0)
GUMMI = Stoff("gummi", (0.05, 0.05, 0.05), 0.9)
DUNKEL = Stoff("dunkel", (0.01, 0.01, 0.012), 1.0)
HOLZ = Stoff("holz", (0.36, 0.22, 0.11), 0.6)
HOLZ_DUNKEL = Stoff("holz-dunkel", (0.12, 0.06, 0.035), 0.3)
LACK_GELB = Stoff("lack-gelb", (0.72, 0.52, 0.1), 0.55, 0.3)
LACK_OLIV = Stoff("lack-oliv", (0.22, 0.25, 0.16), 0.6, 0.35)
LACK_ROT = Stoff("lack-rot", (0.42, 0.08, 0.06), 0.5, 0.4)
LACK_GRAU = Stoff("lack-grau", (0.27, 0.29, 0.28), 0.55, 0.45)
PORZELLAN = Stoff("farbe-porzellan", (0.86, 0.84, 0.8), 0.15)
WANGE = Stoff("farbe-wange", (0.72, 0.38, 0.36), 0.3)
LIPPE = Stoff("farbe-lippe", (0.42, 0.04, 0.05), 0.3)
FILZ = Stoff("farbe-filz", (0.035, 0.032, 0.03), 0.95)
BAND = Stoff("farbe-band", (0.32, 0.03, 0.04), 0.6)
KOCHSTOFF = Stoff("farbe-kochstoff", (0.82, 0.8, 0.75), 0.9)
ETIKETT = Stoff("farbe-etikett", (0.75, 0.68, 0.5), 0.8)
KERAMIK = Stoff("farbe-keramik", (0.36, 0.2, 0.12), 0.25)
WARN = Stoff("warn", (0.8, 0.6, 0.1), 0.7)
FLASCHE = Stoff("glas-flasche", (0.08, 0.22, 0.1), 0.08, 0.0, 0.0, 0.75)
LAMPE = Stoff("leucht-lampe", (1.0, 0.86, 0.55), 0.3, 0.0, 3.0)
STRAHLER = Stoff("leucht-strahler", (1.0, 0.9, 0.62), 0.3, 0.0, 6.0)
GIFT = Stoff("leucht-gift", (0.45, 1.0, 0.3), 0.3, 0.0, 3.0)
FUNK = Stoff("leucht-funk", (1.0, 0.15, 0.08), 0.3, 0.0, 4.0)
STROM = Stoff("leucht-strom", (0.45, 0.8, 1.0), 0.3, 0.0, 5.0)
AUGE = Stoff("leucht-auge", (1.0, 0.12, 0.08), 0.3, 0.0, 4.0)

KOPF = 0.225   # halbe Kantenlänge des Kopfkastens

MODELLE: dict = {}


def modell(f):
    MODELLE[f.__name__] = f
    return f


def _kreis(r: float, n: int, oval: float = 1.0, vorn: float = 0.0):
    """Umriss in xy (gegen den Uhrzeigersinn); oval streckt in y, vorn schiebt die Vorderseite (−y) weiter hinaus."""
    punkte = []
    for k in range(n):
        w = 2 * math.pi * k / n
        y = math.sin(w) * r * oval
        if y < 0:
            y *= 1.0 + vorn
        punkte.append((math.cos(w) * r, y))
    return punkte


# --- Kopf ----------------------------------------------------------------------------------------------------------

@modell
def grubenhelm():
    """Grubenhelm mit Stirnlampe: gelbe Schale mit Grat, umlaufende Krempe (vorn länger), Lampe mit Bügel und Kabel
    nach hinten zum Akku am Gürtel. Ursprung = Mitte des Kopfkastens."""
    m = Modell("grubenhelm")
    z0 = KOPF - 0.07
    m.drehteil([(0.25, 0.0), (0.25, 0.04), (0.235, 0.1), (0.2, 0.15), (0.13, 0.19), (0.0, 0.205)], (0, 0, z0), LACK_GELB, 12)
    m.platte(_kreis(0.29, 16, 1.0, 0.25), 0.016, (0, 0, z0 - 0.004), LACK_GELB, fase=0.004)
    m.kasten((0.035, 0.36, 0.03), (0, 0.0, z0 + 0.19), LACK_GELB, fase=0.008)
    m.ring(0.25, 0.012, (0, 0, z0 + 0.02), STAHL_DUNKEL, 16, 6)
    # Stirnlampe
    m.kasten((0.07, 0.03, 0.06), (0, -0.255, z0 + 0.08), STAHL_DUNKEL, fase=0.006)
    m.zylinder(0.045, 0.06, (0, -0.27, z0 + 0.09), STAHL_DUNKEL, 10, dreh=(90, 0, 0), fase=0.006)
    m.zylinder(0.036, 0.008, (0, -0.33, z0 + 0.09), LAMPE, 10, dreh=(90, 0, 0), fase=0.0)
    m.ring(0.042, 0.007, (0, -0.33, z0 + 0.09), CHROM, 10, 5, dreh=(90, 0, 0))
    m.rohr([(0.03, -0.24, z0 + 0.08), (0.2, -0.12, z0 + 0.05), (0.25, 0.08, z0 + 0.02), (0.18, 0.24, -0.05),
            (0.1, 0.26, -0.2)], 0.008, GUMMI, 6, glatt=2)
    m.fertig(verdeckung=0.5, boden=False)


@modell
def vogthelm():
    """Helm des Grubenvogts: schwere Stahlschale mit Nieten, großer runder Scheinwerfer vorn (Chromring, Glas leuchtet),
    Akku hinten am Helm, dazu eine Atemmaske mit zwei Filtern über Mund und Nase. Ursprung = Mitte des Kopfkastens."""
    m = Modell("vogthelm")
    z0 = KOPF - 0.08
    m.drehteil([(0.27, 0.0), (0.27, 0.05), (0.255, 0.11), (0.215, 0.165), (0.14, 0.205), (0.0, 0.22)], (0, 0, z0), STAHL_DUNKEL, 12)
    m.platte(_kreis(0.31, 16, 1.0, 0.3), 0.022, (0, 0, z0 - 0.006), STAHL_DUNKEL, fase=0.005)
    m.ring(0.272, 0.016, (0, 0, z0 + 0.03), LACK_GELB, 16, 6)
    for k in range(10):
        w = 2 * math.pi * k / 10
        m.kugel(0.012, (math.cos(w) * 0.272, math.sin(w) * 0.272, z0 + 0.075), STAHL, 6)
    # Scheinwerfer
    m.kasten((0.12, 0.05, 0.1), (0, -0.27, z0 + 0.1), STAHL_DUNKEL, fase=0.01)
    m.zylinder(0.095, 0.1, (0, -0.28, z0 + 0.13), STAHL_DUNKEL, 12, dreh=(90, 0, 0), fase=0.01, radius_oben=0.085)
    m.ring(0.09, 0.012, (0, -0.38, z0 + 0.13), CHROM, 12, 6, dreh=(90, 0, 0))
    m.zylinder(0.08, 0.01, (0, -0.375, z0 + 0.13), STRAHLER, 12, dreh=(90, 0, 0), fase=0.0)
    m.kasten((0.16, 0.012, 0.012), (0, -0.39, z0 + 0.13), STAHL_DUNKEL, fase=0.0)   # Schutzbügel
    m.kasten((0.012, 0.012, 0.16), (0, -0.39, z0 + 0.13), STAHL_DUNKEL, fase=0.0)
    # Akku hinten und Kabel
    m.kasten((0.18, 0.08, 0.1), (0, 0.29, z0 + 0.06), LACK_OLIV, fase=0.01)
    m.rohr([(0.06, -0.27, z0 + 0.1), (0.24, -0.1, z0 + 0.12), (0.26, 0.14, z0 + 0.1), (0.08, 0.29, z0 + 0.08)], 0.01, GUMMI, 6, glatt=2)
    # Atemmaske
    m.polster((0.24, 0.1, 0.16), (0, -KOPF - 0.03, -0.09), GUMMI, rund=3.0, teilung=5, boden=False)
    for sx in (-1, 1):
        m.zylinder(0.055, 0.07, (sx * 0.13, -KOPF - 0.05, -0.11), LACK_OLIV, 10, dreh=(90, 0, sx * -35), fase=0.008)
        m.ring(0.05, 0.008, (sx * 0.17, -KOPF - 0.1, -0.11), STAHL, 10, 4, dreh=(90, 0, sx * -35))
    m.rohr([(-0.12, -KOPF - 0.02, -0.04), (-0.23, -0.1, 0.0), (-0.23, 0.12, -0.02)], 0.01, GUMMI, 6, glatt=2)
    m.rohr([(0.12, -KOPF - 0.02, -0.04), (0.23, -0.1, 0.0), (0.23, 0.12, -0.02)], 0.01, GUMMI, 6, glatt=2)
    m.fertig(verdeckung=0.5, boden=False)


@modell
def porzellanmaske():
    """Porzellanmaske mit starrem Lächeln: gewölbte weiße Gesichtsschale vor dem Kopf, schwarze Augenhöhlen mit
    glimmenden Punkten, rote Wangen, schmaler roter Mund, Sprünge. Ursprung = Mitte des Kopfkastens."""
    m = Modell("porzellanmaske")
    y0 = -KOPF - 0.012
    m.polster((0.4, 0.07, 0.44), (0, y0, 0.0), PORZELLAN, rund=2.6, teilung=7, boden=False, bauch=0.0)
    for sx in (-1, 1):
        m.polster((0.09, 0.03, 0.05), (sx * 0.09, y0 - 0.03, 0.05), DUNKEL, rund=2.5, teilung=4, boden=False)
        m.kugel(0.011, (sx * 0.09, y0 - 0.045, 0.05), AUGE, 6)
        m.polster((0.06, 0.02, 0.035), (sx * 0.12, y0 - 0.034, -0.06), WANGE, rund=2.5, teilung=4, boden=False)
        m.kasten((0.08, 0.012, 0.01), (sx * 0.09, y0 - 0.034, 0.105), DUNKEL, fase=0.0, dreh=(0, sx * 12, 0))   # Brauen
    m.kasten((0.1, 0.02, 0.012), (0, y0 - 0.034, -0.12), LIPPE, fase=0.003)
    m.kasten((0.03, 0.02, 0.012), (-0.06, y0 - 0.032, -0.112), LIPPE, fase=0.0, dreh=(0, 25, 0))
    m.kasten((0.03, 0.02, 0.012), (0.06, y0 - 0.032, -0.112), LIPPE, fase=0.0, dreh=(0, -25, 0))
    # Sprünge
    m.kasten((0.006, 0.01, 0.12), (0.05, y0 - 0.034, 0.14), DUNKEL, fase=0.0, dreh=(0, 18, 0))
    m.kasten((0.006, 0.01, 0.07), (0.075, y0 - 0.034, 0.18), DUNKEL, fase=0.0, dreh=(0, -30, 0))
    m.kasten((0.006, 0.01, 0.09), (-0.14, y0 - 0.03, -0.15), DUNKEL, fase=0.0, dreh=(0, -20, 0))
    m.fertig(verdeckung=0.35, boden=False)


@modell
def zylinder():
    """Zylinderhut des Gastgebers: schwarzer Filz, geschwungene Krempe, dunkelrotes Band. Ursprung = Mitte des Kopfkastens."""
    m = Modell("zylinder")
    z0 = KOPF - 0.02
    m.platte(_kreis(0.27, 14, 0.85), 0.016, (0, 0, z0), FILZ, fase=0.005)
    m.drehteil([(0.17, 0.0), (0.165, 0.12), (0.168, 0.26), (0.18, 0.34), (0.0, 0.34)], (0, 0, z0), FILZ, 12)
    m.drehteil([(0.172, 0.012), (0.17, 0.07)], (0, 0, z0 + 0.005), BAND, 12)
    m.fertig(verdeckung=0.35, boden=False)


@modell
def kochmuetze():
    """Hohe Kochmütze mit Bund und Falten. Ursprung = Mitte des Kopfkastens."""
    m = Modell("kochmuetze")
    z0 = KOPF - 0.05
    m.drehteil([(0.235, 0.0), (0.235, 0.08)], (0, 0, z0), KOCHSTOFF, 12)
    m.drehteil([(0.22, 0.08), (0.27, 0.16), (0.29, 0.24), (0.27, 0.3), (0.18, 0.33), (0.0, 0.335)], (0, 0, z0), KOCHSTOFF, 12)
    m.fertig(verdeckung=0.6, boden=False)


# --- Hände ---------------------------------------------------------------------------------------------------------

@modell
def spitzhacke():
    """Spitzhacke des Wühlers: Eschenstiel, Stahlkopf mit Spitze und Breitseite, Keil im Auge. Griff im Ursprung."""
    m = Modell("spitzhacke")
    m.zylinder(0.024, 0.9, (0, 0, -0.22), HOLZ, 8, fase=0.004, radius_oben=0.02)
    m.kasten((0.07, 0.07, 0.11), (0, 0, 0.64), STAHL_DUNKEL, fase=0.008)
    m.zylinder(0.03, 0.34, (0.03, 0, 0.64), STAHL_DUNKEL, 6, dreh=(0, 100, 0), fase=0.0, radius_oben=0.004)
    m.zylinder(0.03, 0.3, (-0.03, 0, 0.64), STAHL_DUNKEL, 6, dreh=(0, -100, 0), fase=0.0, radius_oben=0.012)
    m.kasten((0.06, 0.012, 0.05), (-0.31, 0, 0.6), STAHL, fase=0.003, dreh=(0, -10, 0))
    m.kasten((0.02, 0.075, 0.03), (0, 0, 0.705), STAHL, fase=0.003)
    m.fertig(verdeckung=0.4, boden=False)


@modell
def presslufthammer():
    """Presslufthammer des Grubenvogts: T-Griff mit Gummi, roter Zylinder mit Kühlrippen, Meißel unten, Schlauch.
    Griff im Ursprung, der Hammer hängt nach −z."""
    m = Modell("presslufthammer")
    m.rohr([(-0.28, 0, 0), (0.28, 0, 0)], 0.025, STAHL_DUNKEL, 8)
    for sx in (-1, 1):
        m.zylinder(0.034, 0.16, (sx * 0.12, 0, 0), GUMMI, 8, dreh=(0, 90, 0), fase=0.006)
    m.kasten((0.12, 0.1, 0.1), (0, 0, -0.06), STAHL_DUNKEL, fase=0.01)
    m.zylinder(0.085, 0.42, (0, 0, -0.52), LACK_ROT, 10, fase=0.01)
    for k in range(5):
        m.ring(0.088, 0.01, (0, 0, -0.18 - k * 0.055), STAHL_DUNKEL, 10, 4)
    m.zylinder(0.06, 0.08, (0, 0, -0.6), STAHL_DUNKEL, 10, fase=0.006)
    m.zylinder(0.025, 0.42, (0, 0, -1.02), STAHL, 6, fase=0.0, radius_oben=0.025)
    m.zylinder(0.025, 0.06, (0, 0, -1.08), STAHL, 6, fase=0.0, radius_oben=0.002)
    m.rohr([(0.08, 0, -0.3), (0.2, 0.05, -0.35), (0.24, 0.15, -0.6), (0.18, 0.3, -0.9)], 0.018, GUMMI, 6, glatt=2)
    m.fertig(verdeckung=0.45, boden=False)


@modell
def gehstock():
    """Gehstock des Gastgebers: schwarz lackierter Schaft, silberner Knauf als Totenkopf-Kugel, Metallspitze.
    Griff im Ursprung, der Stock zeigt nach −z."""
    m = Modell("gehstock")
    m.zylinder(0.015, 0.95, (0, 0, -0.9), HOLZ_DUNKEL, 8, fase=0.0)
    m.zylinder(0.017, 0.04, (0, 0, -0.93), CHROM, 8, fase=0.0)
    m.drehteil([(0.0, 0.03), (0.022, 0.035), (0.04, 0.07), (0.045, 0.1), (0.035, 0.13), (0.0, 0.145)], (0, 0, 0), CHROM, 10)
    m.kasten((0.03, 0.02, 0.012), (0, -0.04, 0.1), DUNKEL, fase=0.0)
    m.ring(0.02, 0.006, (0, 0, 0.035), MESSING, 10, 4)
    m.fertig(verdeckung=0.3, boden=False)


@modell
def weinflasche():
    """Weinflasche des Sommeliers (auch das Wurfgeschoss): dunkelgrünes Glas, Etikett, Goldkapsel.
    Ursprung = Mitte des Bauchs, Hals nach +z."""
    m = Modell("weinflasche")
    m.drehteil([(0.0, -0.11), (0.04, -0.11), (0.043, -0.1), (0.043, 0.06), (0.035, 0.1), (0.016, 0.14), (0.014, 0.2),
                (0.0, 0.2)], (0, 0, 0), FLASCHE, 10)
    m.drehteil([(0.0445, -0.04), (0.0445, 0.04)], (0, 0, 0), ETIKETT, 10)
    m.drehteil([(0.0155, 0.16), (0.0155, 0.205), (0.0, 0.205)], (0, 0, 0), MESSING, 8)
    m.fertig(verdeckung=0.2, boden=False)


# --- Rücken und Schild -----------------------------------------------------------------------------------------------

@modell
def kuehltank():
    """Kühlmitteltank des Glühers: Stahlzylinder mit Warnband, leuchtendes Sichtfenster, Handrad, Schlauch über die
    Schulter, Gurte. Ursprung = Mitte der Rückseite der Brust."""
    m = Modell("kuehltank")
    yt = 0.17
    m.zylinder(0.15, 0.52, (0, yt, -0.27), STAHL, 10, fase=0.02)
    m.drehteil([(0.153, -0.1), (0.153, -0.02)], (0, yt, 0), WARN, 10)
    m.kasten((0.06, 0.02, 0.3), (0, yt + 0.145, 0.02), GIFT, fase=0.004)
    m.kasten((0.08, 0.02, 0.33), (0, yt + 0.138, 0.02), STAHL_DUNKEL, fase=0.004)
    m.zylinder(0.03, 0.06, (0, yt, 0.25), STAHL_DUNKEL, 8, fase=0.0)
    m.ring(0.06, 0.01, (0, yt, 0.31), LACK_ROT, 10, 5)
    m.rohr([(-0.1, yt, 0.2), (-0.18, 0.05, 0.28), (-0.2, -0.12, 0.24), (-0.16, -0.24, 0.1)], 0.022, GUMMI, 6, glatt=2)
    for z in (-0.18, 0.12):
        m.kasten((0.36, 0.02, 0.04), (0, 0.02, z), GUMMI, fase=0.004)
    m.fertig(verdeckung=0.5, boden=False)


@modell
def funkgeraet():
    """Tornister-Funkgerät des Peilers: olivgrüner Kasten mit Skalen und Knöpfen, Handhörer, hohe Peitschenantenne
    mit roter Warnlampe. Ursprung = Mitte der Rückseite der Brust."""
    m = Modell("funkgeraet")
    yk = 0.12
    m.kasten((0.38, 0.22, 0.48), (0, yk, 0.0), LACK_OLIV, fase=0.015)
    m.kasten((0.3, 0.02, 0.18), (0, yk + 0.115, 0.1), STAHL_DUNKEL, fase=0.004)
    for x in (-0.09, 0.0, 0.09):
        m.zylinder(0.022, 0.025, (x, yk + 0.125, 0.04), GUMMI, 8, dreh=(-90, 0, 0), fase=0.0)
    m.kasten((0.12, 0.012, 0.05), (0.06, yk + 0.128, 0.14), LAMPE, fase=0.0)
    m.kasten((0.4, 0.04, 0.03), (0, yk, -0.2), STAHL_DUNKEL, fase=0.004)
    m.kasten((0.4, 0.04, 0.03), (0, yk, 0.2), STAHL_DUNKEL, fase=0.004)
    # Handhörer an der Seite
    m.kasten((0.04, 0.05, 0.2), (0.21, yk, 0.0), GUMMI, fase=0.01)
    m.rohr([(0.21, yk, -0.1), (0.25, yk + 0.05, -0.2), (0.2, yk + 0.08, -0.24)], 0.006, GUMMI, 5, glatt=2)
    # Antenne
    m.zylinder(0.025, 0.06, (-0.13, yk + 0.04, 0.24), STAHL_DUNKEL, 8, fase=0.0)
    m.rohr([(-0.13, yk + 0.04, 0.3), (-0.14, yk + 0.06, 0.7), (-0.17, yk + 0.12, 1.1), (-0.22, yk + 0.2, 1.4)], 0.007, STAHL, 5, glatt=2)
    m.kugel(0.03, (-0.06, yk + 0.04, 0.27), FUNK, 8)
    m.fertig(verdeckung=0.45, boden=False)


@modell
def trafo():
    """Trafo-Tornister des Schaltwärters: dunkler Stahlkasten mit Kühlrippen, Warnschild mit Blitz, zwei Isolatoren
    oben (darauf sitzen die Spulen), dicke Kabel nach vorn zu den Händen. Ursprung = Mitte der Rückseite der Brust."""
    m = Modell("trafo")
    yk = 0.15
    m.kasten((0.5, 0.28, 0.56), (0, yk, -0.02), STAHL_DUNKEL, fase=0.015)
    for k in range(6):
        for sx in (-1, 1):
            m.kasten((0.04, 0.24, 0.018), (sx * 0.27, yk, -0.24 + k * 0.08), STAHL, fase=0.003)
    m.kasten((0.18, 0.012, 0.16), (0, yk + 0.145, 0.06), LACK_GELB, fase=0.003, dreh=(0, 45, 0))
    m.kasten((0.03, 0.014, 0.1), (0.0, yk + 0.152, 0.06), DUNKEL, fase=0.0, dreh=(0, 25, 0))
    m.kasten((0.36, 0.014, 0.05), (0, yk + 0.145, -0.2), WARN, fase=0.0)
    for sx in (-1, 1):
        for k in range(3):
            m.zylinder(0.05 - k * 0.006, 0.03, (sx * 0.17, yk, 0.26 + k * 0.035), KERAMIK, 10, fase=0.006)
        m.rohr([(sx * 0.2, yk - 0.1, 0.18), (sx * 0.3, 0.0, 0.2), (sx * 0.34, -0.12, 0.05), (sx * 0.3, -0.18, -0.2)],
               0.026, GUMMI, 6, glatt=2)
    m.fertig(verdeckung=0.5, boden=False)


@modell
def spule():
    """Spule auf dem Trafo des Schaltwärters (Schwachstelle): Kupferwicklung um einen leuchtenden Kern, Kappen aus
    Keramik. Ursprung = Mitte der Unterseite."""
    m = Modell("spule")
    m.zylinder(0.07, 0.025, (0, 0, 0), KERAMIK, 10, fase=0.005)
    m.zylinder(0.042, 0.2, (0, 0, 0.02), STROM, 8, fase=0.0)
    for k in range(4):   # Lücken zwischen den Wicklungen: der blaue Kern leuchtet durch
        m.ring(0.058, 0.01, (0, 0, 0.055 + k * 0.044), KUPFER, 12, 5)
    m.zylinder(0.065, 0.025, (0, 0, 0.21), KERAMIK, 10, fase=0.005)
    m.kugel(0.028, (0, 0, 0.25), CHROM, 8)
    m.fertig(verdeckung=0.4, boden=False)


@modell
def schottschild():
    """Schild des Schildträgers aus einem Stück Schott: genietetes Blech mit Sehschlitz, Warnstreifen unten, Beulen,
    Griff auf der Rückseite. Ursprung = Mitte der Rückseite, Front nach −y."""
    m = Modell("schottschild")
    b, h, d = 0.66, 0.98, 0.05
    m.kasten((b, d, h), (0, -d / 2, 0), STAHL_DUNKEL, fase=0.012)
    m.kasten((b * 0.92, 0.012, h * 0.92), (0, -d - 0.004, 0), STAHL, fase=0.006)
    m.kasten((b * 0.94, 0.016, 0.1), (0, -d - 0.01, -h * 0.38), WARN, fase=0.004)
    m.kasten((0.3, 0.02, 0.035), (0, -d - 0.012, h * 0.3), DUNKEL, fase=0.0)
    m.kasten((0.36, 0.024, 0.012), (0, -d - 0.016, h * 0.3 + 0.03), STAHL_DUNKEL, fase=0.0)
    for sx in (-1, 1):
        for k in range(6):
            m.kugel(0.013, (sx * (b / 2 - 0.035), -d - 0.01, -h / 2 + 0.07 + k * (h - 0.14) / 5), STAHL, 6)
    for k in range(5):
        x = -b / 2 + 0.09 + k * (b - 0.18) / 4
        m.kugel(0.013, (x, -d - 0.01, h / 2 - 0.035), STAHL, 6)
        m.kugel(0.013, (x, -d - 0.01, -h / 2 + 0.035), STAHL, 6)
    m.polster((0.16, 0.02, 0.12), (0.12, -d - 0.008, 0.05), STAHL_ROST, rund=2.2, teilung=4, boden=False)
    m.polster((0.1, 0.016, 0.08), (-0.18, -d - 0.006, -0.12), STAHL_ROST, rund=2.2, teilung=4, boden=False)
    m.rohr([(-0.12, 0.0, 0.05), (-0.12, 0.07, 0.05), (0.12, 0.07, 0.05), (0.12, 0.0, 0.05)], 0.014, STAHL_DUNKEL, 6)
    m.fertig(verdeckung=0.45, boden=False)


ADER = Stoff("leucht-ader", (0.4, 0.9, 1.0), 0.15, 0.0, 3.2)
EMAILLE = Stoff("farbe-emaille", (0.8, 0.79, 0.74), 0.3)
LEDER = Stoff("farbe-leder", (0.09, 0.06, 0.04), 0.6)


def _zacke(m: Modell, ort, dreh, laenge: float, dicke: float, s: Stoff = ADER) -> None:
    """Ein Kristall: sechskantige Säule, die spitz zuläuft. ort = Mitte des Fußes, dreh kippt ihn aus der Senkrechten."""
    m.zylinder(dicke, laenge * 0.7, ort, s, 6, dreh=dreh, fase=0.0, radius_oben=dicke * 0.85)
    r = [math.radians(a) for a in dreh]
    # Achse nach der Drehung (x, dann y, dann z wie in Blender)
    x, y, z = 0.0, 0.0, 1.0
    y, z = y * math.cos(r[0]) - z * math.sin(r[0]), y * math.sin(r[0]) + z * math.cos(r[0])
    x, z = x * math.cos(r[1]) + z * math.sin(r[1]), -x * math.sin(r[1]) + z * math.cos(r[1])
    x, y = x * math.cos(r[2]) - y * math.sin(r[2]), x * math.sin(r[2]) + y * math.cos(r[2])
    spitze = (ort[0] + x * laenge * 0.7, ort[1] + y * laenge * 0.7, ort[2] + z * laenge * 0.7)
    m.zylinder(dicke * 0.85, laenge * 0.3, spitze, s, 6, dreh=dreh, fase=0.0, radius_oben=0.004)


@modell
def obersteigerhelm():
    """Schachthut des Obersteigers: weiße Emaille mit breiter Krempe, Messingwappen (Schlägel und Eisen) an der Stirn,
    tote Karbidlampe am Haken. Aus der linken Schläfe ist die Ader durch den Helm gewachsen: ein Bündel Kristalle,
    das Auge darunter ist zugewachsen. Ursprung = Mitte des Kopfkastens."""
    m = Modell("obersteigerhelm")
    z0 = KOPF - 0.07
    m.drehteil([(0.265, 0.0), (0.262, 0.06), (0.24, 0.13), (0.18, 0.185), (0.0, 0.2)], (0, 0, z0), EMAILLE, 12)
    m.platte(_kreis(0.335, 16, 1.0, 0.12), 0.02, (0, 0, z0 - 0.004), EMAILLE, fase=0.005)
    m.ring(0.266, 0.014, (0, 0, z0 + 0.025), LEDER, 16, 6)
    # Wappen: Schlägel und Eisen gekreuzt auf einem Schild
    m.kasten((0.1, 0.012, 0.11), (0, -0.262, z0 + 0.1), MESSING, fase=0.006)
    m.kasten((0.014, 0.008, 0.1), (0, -0.271, z0 + 0.1), STAHL_DUNKEL, fase=0.0, dreh=(0, 40, 0))
    m.kasten((0.014, 0.008, 0.1), (0, -0.271, z0 + 0.1), STAHL_DUNKEL, fase=0.0, dreh=(0, -40, 0))
    # Karbidlampe am Haken, erloschen und verbeult
    m.kasten((0.03, 0.05, 0.02), (0.11, -0.25, z0 + 0.15), STAHL_DUNKEL, fase=0.004)
    m.zylinder(0.04, 0.07, (0.11, -0.3, z0 + 0.07), MESSING, 8, fase=0.006)
    m.zylinder(0.05, 0.03, (0.11, -0.335, z0 + 0.11), MESSING, 10, dreh=(90, 0, 0), fase=0.004, radius_oben=0.03)
    m.zylinder(0.028, 0.004, (0.11, -0.337, z0 + 0.11), DUNKEL, 8, dreh=(90, 0, 0), fase=0.0)
    # die Ader: Kristalle brechen links aus Helm und Schläfe
    for ort, dreh, lang, dick in (((-0.2, -0.06, z0 + 0.08), (10, -48, 0), 0.34, 0.05), ((-0.17, 0.05, z0 + 0.12), (-18, -30, 0), 0.26, 0.04),
            ((-0.23, -0.12, z0 - 0.02), (25, -72, 0), 0.22, 0.036), ((-0.12, -0.02, z0 + 0.16), (4, -14, 0), 0.2, 0.034),
            ((-0.225, -0.2, -0.02), (60, -80, 0), 0.16, 0.03), ((-0.21, 0.02, z0 + 0.02), (-30, -64, 0), 0.18, 0.03)):
        _zacke(m, ort, dreh, lang, dick)
    m.polster((0.14, 0.05, 0.12), (-0.13, -KOPF - 0.005, 0.03), ADER, rund=2.0, teilung=3, boden=False)
    m.fertig(verdeckung=0.5, boden=False)


@modell
def schulterkristall():
    """Die Ader im Rücken des Obersteigers: Ein Kristallstock ist ihm durch Schulterblatt und Kittel gewachsen und ragt
    über die linke Schulter, an der Wurzel aufgerissener Stoff und dunkle Krusten. Ursprung = Mitte der Rückseite der
    Brust, reicht nach +y (hinten) und nach oben."""
    m = Modell("schulterkristall")
    m.polster((0.34, 0.1, 0.3), (-0.06, 0.03, 0.08), DUNKEL, rund=2.4, teilung=4, boden=False)
    for ort, dreh, lang, dick in (((-0.1, 0.06, 0.1), (-28, -8, 0), 0.62, 0.075), ((0.02, 0.07, 0.12), (-40, 14, 0), 0.46, 0.06),
            ((-0.2, 0.05, 0.06), (-22, -30, 0), 0.5, 0.058), ((-0.04, 0.08, 0.0), (-62, 4, 0), 0.36, 0.05),
            ((-0.16, 0.07, 0.18), (-12, -16, 0), 0.4, 0.046), ((0.08, 0.06, 0.04), (-50, 30, 0), 0.3, 0.04),
            ((-0.24, 0.04, -0.04), (-45, -42, 0), 0.28, 0.04)):
        _zacke(m, ort, dreh, lang, dick)
    for sx, sz in ((-0.2, -0.08), (0.1, -0.06), (-0.02, -0.12)):
        m.kasten((0.09, 0.02, 0.14), (sx, 0.02, sz), LEDER, fase=0.004, dreh=(0, sx * 90, 0))   # Fetzen des Kittels
    m.fertig(verdeckung=0.45, boden=False)


@modell
def haeckel():
    """Steigerhäckel: der Stock des Obersteigers, langer dunkler Schaft mit einem kleinen Messingbeil als Griff, in das
    die Ader gewachsen ist (die Schneide ist Kristall). Griff im Ursprung, der Schaft zeigt nach −z."""
    m = Modell("haeckel")
    m.zylinder(0.018, 1.25, (0, 0, -1.2), HOLZ_DUNKEL, 8, fase=0.0, radius_oben=0.02)
    m.zylinder(0.022, 0.06, (0, 0, -1.22), STAHL, 6, fase=0.0, radius_oben=0.018)
    m.zylinder(0.016, 0.05, (0, 0, -1.27), STAHL, 6, fase=0.0, radius_oben=0.022)
    # Beil: Haus um den Schaft, Blatt nach vorn (−y), Hammerbahn nach hinten
    m.kasten((0.05, 0.07, 0.07), (0, 0, 0.07), MESSING, fase=0.008)
    m.kasten((0.022, 0.11, 0.05), (0, -0.085, 0.07), MESSING, fase=0.004)
    m.kasten((0.012, 0.05, 0.15), (0, -0.16, 0.06), ADER, fase=0.0, dreh=(12, 0, 0))
    _zacke(m, (0, -0.17, 0.12), (-40, 0, 0), 0.18, 0.022)
    _zacke(m, (0, -0.16, 0.0), (-130, 0, 0), 0.13, 0.018)
    m.kasten((0.04, 0.05, 0.045), (0, 0.055, 0.07), MESSING, fase=0.006)
    for k in range(3):
        m.ring(0.021, 0.005, (0, 0, -0.08 - k * 0.14), MESSING, 8, 4)
    m.fertig(verdeckung=0.4, boden=False)


@modell
def schichtlampe():
    """Wetterlampe des Schichtführers: Messinglampe mit Drahtkorb und glühendem Glas, am Bügel getragen. Griff im
    Ursprung, die Lampe hängt nach −z."""
    m = Modell("schichtlampe")
    m.rohr([(-0.05, 0, -0.1), (-0.05, 0, -0.02), (0.05, 0, -0.02), (0.05, 0, -0.1)], 0.008, MESSING, 6)
    m.zylinder(0.06, 0.05, (0, 0, -0.15), MESSING, 10, fase=0.008, radius_oben=0.03)
    m.zylinder(0.045, 0.13, (0, 0, -0.28), LAMPE, 8, fase=0.0)
    for k in range(6):
        w = 2 * math.pi * k / 6
        m.zylinder(0.004, 0.13, (math.cos(w) * 0.052, math.sin(w) * 0.052, -0.28), STAHL_DUNKEL, 4, fase=0.0)
    m.ring(0.054, 0.006, (0, 0, -0.215), STAHL_DUNKEL, 10, 4)
    m.zylinder(0.065, 0.07, (0, 0, -0.35), MESSING, 10, fase=0.008)
    m.fertig(verdeckung=0.4, boden=False)


# --- Zeche (mittlere Etage): Werksleitung --------------------------------------------------------------------------

STEMPELFARBE = Stoff("leucht-stempel", (0.62, 0.42, 1.0), 0.5, 0.0, 1.4)
KASSETTE = Stoff("lack-kassette", (0.3, 0.34, 0.3), 0.5, 0.35)
AKTE = Stoff("farbe-akte", (0.5, 0.42, 0.28), 0.8)
SCHONER = Stoff("farbe-schoner", (0.12, 0.12, 0.14), 0.9)


@modell
def stempel():
    """Riesenstempel des Betriebsführers: gedrechselter Holzknauf als Griff im Ursprung, Messinghals, darunter der
    schwere Holzblock mit Gummiplatte, die violett von Stempelfarbe glänzt. Hängt nach −z."""
    m = Modell("stempel")
    m.kugel(0.05, (0, 0, 0.02), HOLZ_DUNKEL, 10)
    m.drehteil([(0.0, -0.16), (0.035, -0.16), (0.025, -0.1), (0.03, -0.04), (0.0, -0.02)], (0, 0, 0), HOLZ_DUNKEL, 10)
    m.zylinder(0.04, 0.04, (0, 0, -0.2), MESSING, 10, fase=0.006)
    m.kasten((0.26, 0.17, 0.09), (0, 0, -0.29), HOLZ, fase=0.012, boden=True)
    m.kasten((0.27, 0.18, 0.012), (0, 0, -0.3), MESSING, fase=0.002, boden=True)
    m.kasten((0.25, 0.16, 0.03), (0, 0, -0.33), GUMMI, fase=0.004, boden=True)
    m.kasten((0.24, 0.15, 0.006), (0, 0, -0.336), STEMPELFARBE, fase=0.0, boden=True)
    m.fertig(verdeckung=0.4, boden=False)


@modell
def aktenkoffer():
    """Aktenkoffer aus dunklem Leder (Griff im Ursprung, hängt nach −z): Messingschlösser, Nähte, ein Zipfel des
    Berichts klemmt im Deckel."""
    m = Modell("aktenkoffer")
    m.rohr([(-0.06, 0, -0.04), (-0.05, 0, 0.0), (0.05, 0, 0.0), (0.06, 0, -0.04)], 0.012, LEDER, 6, glatt=2)
    m.kasten((0.44, 0.11, 0.32), (0, 0, -0.37), LEDER, fase=0.02, boden=True)
    m.kasten((0.45, 0.115, 0.02), (0, 0, -0.1), LEDER, fase=0.006, boden=True)
    for sx in (-1, 1):
        m.kasten((0.04, 0.12, 0.03), (sx * 0.14, 0, -0.08), MESSING, fase=0.004)
    m.kasten((0.16, 0.004, 0.06), (0.08, 0.0, -0.06), PORZELLAN, fase=0.0, dreh=(0, 12, 0))
    m.fertig(verdeckung=0.4, boden=False)


@modell
def geldkassette():
    """Geldkassette der Lohnhalle (Griff im Ursprung, hängt nach −z): grau-grüner Blechkasten mit Klappgriff und
    Schloss, aus dem Spalt schauen Lohntüten."""
    m = Modell("geldkassette")
    m.rohr([(-0.05, 0, -0.03), (-0.05, 0, 0.0), (0.05, 0, 0.0), (0.05, 0, -0.03)], 0.007, STAHL, 6, glatt=1)
    m.kasten((0.26, 0.14, 0.12), (0, 0, -0.16), KASSETTE, fase=0.012, boden=True)
    m.kasten((0.265, 0.145, 0.012), (0, 0, -0.06), STAHL_DUNKEL, fase=0.003, boden=True)
    m.kasten((0.04, 0.006, 0.035), (0, -0.073, -0.1), MESSING, fase=0.002)
    for i in range(3):
        m.kasten((0.06, 0.004, 0.05), (-0.07 + i * 0.05, 0.02 * (i - 1), -0.03), AKTE, fase=0.0, dreh=(0, -8 + i * 8, 0))
    m.fertig(verdeckung=0.4, boden=False)


@modell
def aermelschoner():
    """Ärmelschoner aus schwarzem Glanzstoff um den Unterarm (Ursprung Mitte, längs z), oben und unten ein Gummizug."""
    m = Modell("aermelschoner")
    m.zylinder(0.085, 0.24, (0, 0, -0.12), SCHONER, 8, fase=0.0, radius_oben=0.075)
    for z in (-0.12, 0.11):
        m.ring(0.082, 0.008, (0, 0, z), GUMMI, 8, 4)
    m.fertig(verdeckung=0.3, boden=False)


@modell
def aktenordner():
    """Aktenordner (Griff = Rückenloch im Ursprung, hängt nach −z): Pappdeckel, Rückenschild, Papiere."""
    m = Modell("aktenordner")
    m.kasten((0.08, 0.3, 0.32), (0, 0, -0.34), AKTE, fase=0.006, boden=True)
    m.kasten((0.06, 0.29, 0.31), (0.012, 0, -0.335), PORZELLAN, fase=0.0, boden=True)
    m.kasten((0.004, 0.08, 0.12), (-0.042, 0, -0.16), PORZELLAN, fase=0.0)
    m.ring(0.02, 0.004, (-0.042, 0, -0.06), STAHL, 8, 4, dreh=(0, 90, 0))
    m.fertig(verdeckung=0.4, boden=False)


@modell
def ehrennadel():
    """Ehrennadel der Werksleitung am Revers (Ursprung Brust): kleines Emailschild mit Schlägel und Eisen."""
    m = Modell("ehrennadel")
    m.zylinder(0.03, 0.01, (0, -0.012, 0), MESSING, 12, dreh=(90, 0, 0))
    m.zylinder(0.022, 0.003, (0, -0.022, 0), EMAILLE, 12, dreh=(90, 0, 0), fase=0.0)
    for w in (40, -40):
        m.kasten((0.03, 0.004, 0.006), (0, -0.025, 0), MESSING, fase=0.0, dreh=(0, w, 0))
    m.fertig(verdeckung=0.3, boden=False)


# --- Elite: Kristallpanzer (spiel/gegner/elite/) --------------------------------------------------------------------
# Die Ader ist den Elite-Zombies als Panzer über Brust, Kopf und Arme gewachsen: dunkler Rauchkristall in Schuppen,
# dazwischen kalt leuchtende Nähte. Nur im Rücken ist die Kruste aufgebrochen, dort glüht die offene Ader heiß
# (Schwachstelle). Stoffe mit „kristall“ im Namen bekommen in Godot das glatte Kristall-Material (Montur).

RAUCH = Stoff("kristall-rauch", (0.07, 0.13, 0.2), 0.18, 0.5)
RAUCH_HELL = Stoff("kristall-hell", (0.2, 0.42, 0.55), 0.12, 0.4)
EIS = Stoff("kristall-eis", (0.5, 0.82, 0.92), 0.1, 0.3)
WUNDE = Stoff("leucht-wunde", (1.0, 0.33, 0.04), 0.3, 0.0, 2.2)
KRUSTE = Stoff("kruste", (0.045, 0.04, 0.045), 0.9)


def _schuppe(m: Modell, groesse, ort, dreh=(0, 0, 0), s: Stoff = RAUCH) -> None:
    """Eine Schuppe des Panzers: Platte mit breit gebrochenen Kanten (eine Facette je Kante)."""
    m.kasten(groesse, ort, s, fase=min(groesse) * 0.42, dreh=dreh, segmente=1)


def _stock(m: Modell, ort, liste, s: Stoff = RAUCH_HELL, spitze: Stoff = EIS) -> None:
    """Ein Kristallstock: mehrere Zacken um einen Fuß. liste = [(dx, dy, dz, (dreh), länge, dicke), …]; die längste
    Zacke jedes Stocks ist heller (Eis), damit der Stock Tiefe bekommt."""
    lang = max(e[4] for e in liste)
    for dx, dy, dz, dreh, laenge, dicke in liste:
        _zacke(m, (ort[0] + dx, ort[1] + dy, ort[2] + dz), dreh, laenge, dicke, spitze if laenge == lang else s)


def _naht(m: Modell, von, nach, dicke: float = 0.012, s: Stoff = ADER) -> None:
    """Leuchtende Naht zwischen zwei Schuppen (dünner Stab von–nach)."""
    m.rohr([von, nach], dicke * 0.5, s, 4)


@modell
def kristallbrust():
    """Brustpanzer des Panzerhauers: ein Bug aus zwei großen Schuppen vor dem Brustbein, je drei Rippenschuppen, die
    um die Flanken greifen, Kragenzacken am Hals und zwei Kristallstöcke auf den Schultern (links größer). Der Rücken
    bleibt frei. Ursprung = Mitte der Vorderseite der Brust, die Front zeigt nach −y."""
    m = Modell("kristallbrust")
    for sx in (-1, 1):
        _schuppe(m, (0.25, 0.07, 0.46), (sx * 0.105, -0.045, 0.01), (0, sx * 4, sx * 20))            # Bug
        _schuppe(m, (0.14, 0.045, 0.16), (sx * 0.07, -0.085, 0.13), (-12, 0, sx * 24), RAUCH_HELL)   # Auflage oben
        for k, z in enumerate((0.15, 0.0, -0.15)):
            _schuppe(m, (0.17, 0.05, 0.135), (sx * 0.235, -0.01 + k * 0.004, z), (0, sx * (8 - k * 5), sx * 38))
            _schuppe(m, (0.06, 0.3, 0.13), (sx * 0.292, 0.15, z + 0.005), (0, sx * (6 - k * 4), sx * 4))   # Flanke
            _naht(m, (sx * 0.16, -0.062, z + 0.07), (sx * 0.3, 0.0, z + 0.075))
        _schuppe(m, (0.2, 0.3, 0.07), (sx * 0.24, 0.13, 0.255), (0, sx * -14, 0))                    # Schulterdach
    _naht(m, (0, -0.118, 0.22), (0, -0.112, -0.2), 0.02)
    _schuppe(m, (0.11, 0.06, 0.13), (0, -0.09, -0.19), (20, 0, 45), RAUCH_HELL)                      # Schlussstein
    # Kragen: kurze Zacken schützen den Hals
    for x, dreh, lang in ((-0.15, (24, -22, 0), 0.2), (-0.06, (34, -8, 0), 0.16), (0.06, (34, 8, 0), 0.15), (0.15, (24, 22, 0), 0.19)):
        _zacke(m, (x, -0.05, 0.2), dreh, lang, 0.032, RAUCH_HELL)
    # Schulterstöcke: links (x < 0 ist die rechte Körperseite des Zombies im Bild links) groß, rechts klein
    _stock(m, (-0.27, 0.12, 0.27), [(0, 0, 0, (-8, -22, 0), 0.5, 0.062), (0.07, 0.05, 0, (-22, 6, 0), 0.34, 0.048),
        (-0.07, -0.04, -0.01, (10, -44, 0), 0.36, 0.05), (-0.02, 0.1, 0, (-40, -18, 0), 0.28, 0.04),
        (0.05, -0.08, 0, (22, -6, 0), 0.24, 0.036), (-0.1, 0.05, -0.03, (-14, -66, 0), 0.26, 0.04)])
    _stock(m, (0.27, 0.12, 0.27), [(0, 0, 0, (-6, 26, 0), 0.3, 0.05), (-0.06, 0.06, 0, (-26, 4, 0), 0.22, 0.04),
        (0.07, -0.03, -0.01, (8, 50, 0), 0.24, 0.042), (0.02, 0.1, 0, (-44, 22, 0), 0.18, 0.034)])
    m.fertig(verdeckung=0.55, boden=False)


@modell
def kristallhaube():
    """Haube des Panzerhauers: Die Ader ist über Schädel, Stirn und Wangen gewachsen, ein Steg über der Nase lässt
    zwei Sehschlitze frei, darüber ein Kamm aus Zacken. Der Hinterkopf ist offen. Ursprung = Mitte des Kopfkastens."""
    m = Modell("kristallhaube")
    k = KOPF
    _schuppe(m, (0.36, 0.4, 0.09), (0, -0.04, k + 0.02), (6, 0, 0))                       # Scheitel
    for sx in (-1, 1):
        _schuppe(m, (0.27, 0.07, 0.17), (sx * 0.125, -k - 0.012, 0.15), (-8, 0, sx * 10))            # Stirn
        _schuppe(m, (0.07, 0.34, 0.2), (sx * (k + 0.012), -0.07, 0.13), (0, sx * 8, 0))               # Schläfe
        _schuppe(m, (0.065, 0.26, 0.2), (sx * (k + 0.01), -0.1, -0.08), (0, sx * -6, 0), RAUCH_HELL)  # Wange
        _schuppe(m, (0.17, 0.06, 0.16), (sx * 0.15, -k - 0.008, -0.13), (10, 0, sx * -12))            # Kiefer
        _naht(m, (sx * 0.03, -k - 0.045, 0.06), (sx * 0.22, -k - 0.03, 0.065), 0.01)                  # Brauen
    _schuppe(m, (0.07, 0.07, 0.24), (0, -k - 0.03, -0.03), (6, 0, 0), RAUCH_HELL)                     # Nasensteg
    # Kamm von der Stirn nach hinten, wird höher
    for i, (y, lang, dick, neig) in enumerate(((-0.2, 0.17, 0.036, 26), (-0.1, 0.24, 0.042, 6), (0.0, 0.3, 0.048, -10),
            (0.09, 0.24, 0.042, -26), (0.16, 0.17, 0.034, -42))):
        _zacke(m, (0.0 if i % 2 == 0 else 0.03, y, k + 0.04), (neig, 0, 0), lang, dick, EIS if i == 2 else RAUCH_HELL)
    _zacke(m, (-0.17, -0.02, k + 0.02), (-8, -34, 0), 0.2, 0.036, RAUCH_HELL)
    _zacke(m, (0.18, 0.04, k + 0.0), (-18, 40, 0), 0.15, 0.03, RAUCH_HELL)
    m.fertig(verdeckung=0.5, boden=False)


def _armschuppen(m: Modell, von: float, bis: float, radius: float = 0.1) -> None:
    """Vier Schuppen rund um den Unterarm (längs z von–bis), außen eine Naht."""
    lang = bis - von
    mitte = (von + bis) * 0.5
    for w, s in ((0, RAUCH), (90, RAUCH), (180, RAUCH_HELL), (270, RAUCH)):
        r = math.radians(w)
        _schuppe(m, (0.13, 0.045, lang), (math.sin(r) * radius, -math.cos(r) * radius, mitte), (0, 0, w), s)
    _naht(m, (0.0, -radius - 0.026, von + 0.03), (0.0, -radius - 0.026, bis - 0.03), 0.012)


@modell
def kristallschiene():
    """Armschiene des Panzerhauers: vier Schuppen um den Unterarm, am Ellbogen zwei Zacken. Ursprung = Mitte, längs z
    (+z zur Faust)."""
    m = Modell("kristallschiene")
    _armschuppen(m, -0.14, 0.14)
    _zacke(m, (0.0, 0.09, -0.08), (-60, 0, 0), 0.2, 0.034, RAUCH_HELL)
    _zacke(m, (0.05, 0.08, 0.0), (-50, 20, 0), 0.14, 0.028, EIS)
    m.fertig(verdeckung=0.4, boden=False)


@modell
def splitterbrust():
    """Harnisch des Splitterläufers: schmale, scharfe Schuppen wie ein Schrägband von der Schulter zur Hüfte, darunter
    ein Brustbein-Splitter; über der Schulter stehen lange Nadeln nach hinten ab (er zieht sie beim Rennen wie eine
    Mähne hinter sich her). Ursprung = Mitte der Vorderseite der Brust."""
    m = Modell("splitterbrust")
    for i in range(5):
        a = i / 4.0
        x = -0.2 + a * 0.4
        z = 0.2 - a * 0.4
        _schuppe(m, (0.2, 0.05, 0.13), (x, -0.03 - 0.012 * (i % 2), z), (0, -38, (i - 2) * 9), RAUCH if i % 2 == 0 else RAUCH_HELL)
        if i < 4:
            _naht(m, (x + 0.02, -0.066, z - 0.07), (x + 0.12, -0.066, z - 0.03), 0.01)
    _schuppe(m, (0.14, 0.05, 0.3), (0.13, -0.03, 0.08), (0, 6, -8))
    _schuppe(m, (0.14, 0.05, 0.24), (-0.14, -0.03, -0.1), (0, -6, 8))
    for sx in (-1, 1):
        for z in (0.12, -0.06):
            _schuppe(m, (0.05, 0.26, 0.15), (sx * 0.285, 0.13, z), (0, sx * 5, sx * 3))
    # Nadeln über der Schulter, nach hinten gefegt
    _stock(m, (-0.24, 0.1, 0.25), [(0, 0, 0, (-58, -10, 0), 0.62, 0.034), (0.06, 0.0, 0.0, (-66, 4, 0), 0.5, 0.03),
        (-0.06, 0.02, -0.02, (-50, -24, 0), 0.46, 0.03), (0.02, -0.04, 0.0, (-38, -6, 0), 0.34, 0.028),
        (-0.03, 0.06, 0.0, (-74, -14, 0), 0.4, 0.026)])
    _stock(m, (0.24, 0.1, 0.25), [(0, 0, 0, (-60, 12, 0), 0.4, 0.03), (-0.05, 0.02, 0.0, (-70, 0, 0), 0.32, 0.026),
        (0.04, -0.03, 0.0, (-44, 20, 0), 0.26, 0.026)])
    m.fertig(verdeckung=0.5, boden=False)


@modell
def splitterkamm():
    """Kopf des Splitterläufers: eine Maske aus zwei Kieferschuppen, die Stirn frei, und über dem Schädel ein hoher,
    nach hinten gefegter Kamm aus dünnen Klingen. Ursprung = Mitte des Kopfkastens."""
    m = Modell("splitterkamm")
    k = KOPF
    for sx in (-1, 1):
        _schuppe(m, (0.25, 0.06, 0.2), (sx * 0.115, -k - 0.012, -0.11), (8, 0, sx * -16))
        _schuppe(m, (0.06, 0.24, 0.18), (sx * (k + 0.01), -0.1, -0.1), (0, sx * -8, 0), RAUCH_HELL)
        _zacke(m, (sx * 0.12, -k - 0.03, -0.2), (150, sx * 14, 0), 0.14, 0.03, RAUCH_HELL)          # Hauer am Kinn
    _naht(m, (0, -k - 0.045, -0.02), (0, -k - 0.045, -0.2), 0.012)
    _schuppe(m, (0.2, 0.36, 0.07), (0, 0.0, k + 0.015), (0, 0, 0))
    for i, (y, lang, neig) in enumerate(((-0.17, 0.26, -24), (-0.08, 0.38, -36), (0.02, 0.5, -48), (0.1, 0.44, -58), (0.17, 0.3, -70))):
        m.kasten((0.05, 0.11, lang), (0.0, y + math.sin(math.radians(-neig)) * lang * 0.5, k + 0.03 + math.cos(math.radians(neig)) * lang * 0.5),
                 EIS if i == 2 else RAUCH_HELL, fase=0.013, dreh=(neig, 0, 0), segmente=1)
    # zwei Seitenklingen fächern den Kamm auf, damit er auch von vorn liest
    for sx in (-1, 1):
        m.kasten((0.04, 0.1, 0.34), (sx * 0.14, 0.04, k + 0.15), RAUCH_HELL, fase=0.015, dreh=(-40, sx * 30, 0), segmente=1)
        m.kasten((0.035, 0.09, 0.24), (sx * 0.2, 0.0, k + 0.07), RAUCH, fase=0.013, dreh=(-34, sx * 52, 0), segmente=1)
    m.fertig(verdeckung=0.5, boden=False)


@modell
def kristallklinge():
    """Armklinge des Splitterläufers: Schiene um den Unterarm, aus dem Handrücken wächst eine lange Kristallklinge über
    die Faust hinaus, zwei kurze daneben. Ursprung = Griffpunkt der Faust, die Klinge zeigt nach +z."""
    m = Modell("kristallklinge")
    _armschuppen(m, -0.36, -0.1, 0.095)
    m.kasten((0.036, 0.1, 0.7), (0.0, -0.1, 0.2), EIS, fase=0.016, dreh=(4, 0, 0), segmente=1)
    m.zylinder(0.03, 0.2, (0.0, -0.105, 0.52), EIS, 4, dreh=(4, 0, 0), fase=0.0, radius_oben=0.003)
    _zacke(m, (0.06, -0.09, -0.08), (8, 10, 0), 0.34, 0.03, RAUCH_HELL)
    _zacke(m, (-0.06, -0.09, -0.1), (10, -12, 0), 0.26, 0.028, RAUCH_HELL)
    _naht(m, (0.0, -0.155, -0.08), (0.0, -0.165, 0.46), 0.012)
    m.fertig(verdeckung=0.4, boden=False)


@modell
def drusenpanzer():
    """Panzer des Drusenkolosses: dicke Schollen über Brust und Bauch, breite Flanken, und auf beiden Schultern eine
    aufgebrochene Druse, aus der mannshohe Zacken stehen. Ursprung = Mitte der Vorderseite der Brust."""
    m = Modell("drusenpanzer")
    for sx in (-1, 1):
        _schuppe(m, (0.3, 0.11, 0.3), (sx * 0.15, -0.06, 0.13), (-6, sx * 6, sx * 12))
        _schuppe(m, (0.28, 0.1, 0.26), (sx * 0.14, -0.07, -0.13), (8, sx * 4, sx * -8), RAUCH_HELL if sx > 0 else RAUCH)
        _schuppe(m, (0.18, 0.08, 0.5), (sx * 0.33, 0.0, 0.0), (0, sx * 4, sx * 44))
        _schuppe(m, (0.09, 0.36, 0.46), (sx * 0.385, 0.2, 0.0), (0, sx * 4, sx * 3))
        _naht(m, (sx * 0.02, -0.125, 0.0), (sx * 0.3, -0.1, 0.01), 0.018)
        # Druse auf der Schulter: dunkle Schale, innen Zacken
        m.polster((0.34, 0.36, 0.2), (sx * 0.33, 0.14, 0.22), KRUSTE, rund=2.6, teilung=4, boden=True)
    _naht(m, (0, -0.13, 0.28), (0, -0.135, -0.26), 0.026)
    _schuppe(m, (0.2, 0.1, 0.2), (0, -0.1, 0.0), (0, 0, 45), RAUCH_HELL)
    _stock(m, (-0.33, 0.14, 0.36), [(0, 0, 0, (-6, -14, 0), 0.72, 0.085), (0.09, 0.05, 0, (-20, 10, 0), 0.5, 0.066),
        (-0.09, -0.04, 0, (12, -36, 0), 0.52, 0.07), (-0.02, 0.11, 0, (-38, -10, 0), 0.4, 0.056),
        (0.07, -0.09, 0, (26, 4, 0), 0.34, 0.05), (-0.13, 0.06, -0.02, (-10, -58, 0), 0.38, 0.056)])
    _stock(m, (0.33, 0.14, 0.36), [(0, 0, 0, (-10, 20, 0), 0.52, 0.075), (-0.08, 0.06, 0, (-26, -4, 0), 0.38, 0.058),
        (0.09, -0.03, 0, (8, 44, 0), 0.4, 0.06), (0.02, 0.11, 0, (-42, 16, 0), 0.3, 0.05), (-0.05, -0.09, 0, (24, 0, 0), 0.26, 0.044)])
    for x, dreh, lang in ((-0.2, (30, -24, 0), 0.24), (-0.07, (40, -8, 0), 0.18), (0.08, (40, 8, 0), 0.18), (0.2, (30, 24, 0), 0.22)):
        _zacke(m, (x, -0.07, 0.25), dreh, lang, 0.042, RAUCH_HELL)
    m.fertig(verdeckung=0.55, boden=False)


@modell
def drusenhaube():
    """Kopf des Drusenkolosses: fast ganz zugewachsen, nur ein schmaler Sehschlitz glüht; rechts ist ein Horn aus der
    Schläfe gebrochen. Der Hinterkopf ist offen. Ursprung = Mitte des Kopfkastens."""
    m = Modell("drusenhaube")
    k = KOPF
    _schuppe(m, (0.5, 0.44, 0.13), (0, -0.04, k + 0.03), (5, 0, 0))
    _schuppe(m, (0.5, 0.1, 0.19), (0, -k - 0.02, 0.145), (-6, 0, 0))                       # Stirn
    _schuppe(m, (0.5, 0.1, 0.25), (0, -k - 0.02, -0.12), (6, 0, 0), RAUCH_HELL)            # Maul
    m.kasten((0.4, 0.02, 0.034), (0, -k - 0.012, 0.025), ADER, fase=0.004)                 # Sehschlitz
    for sx in (-1, 1):
        _schuppe(m, (0.1, 0.36, 0.42), (sx * (k + 0.02), -0.06, 0.02), (0, sx * 4, 0))
        _zacke(m, (sx * 0.13, -k - 0.05, -0.22), (160, sx * 16, 0), 0.16, 0.04, RAUCH_HELL)
    _stock(m, (0.2, -0.04, k + 0.02), [(0, 0, 0, (4, 34, 0), 0.44, 0.07), (-0.06, 0.06, 0, (-22, 10, 0), 0.26, 0.05),
        (0.05, -0.06, -0.02, (24, 52, 0), 0.24, 0.046)])
    _zacke(m, (-0.16, 0.0, k + 0.05), (-6, -20, 0), 0.2, 0.05, RAUCH_HELL)
    m.fertig(verdeckung=0.5, boden=False)


@modell
def kristallfaust():
    """Faust des Drusenkolosses: Die Hand steckt in einem Kristallklumpen wie in einem Schlägel, Schuppen den Unterarm
    hinauf. Ursprung = Griffpunkt der Faust, der Klumpen sitzt bei +z."""
    m = Modell("kristallfaust")
    _armschuppen(m, -0.4, -0.12, 0.13)
    m.polster((0.3, 0.3, 0.32), (0, 0, -0.1), KRUSTE, rund=2.8, teilung=4, boden=True)
    for dreh, lang, dick, s in (((0, 0, 0), 0.4, 0.085, EIS), ((38, 0, 0), 0.3, 0.07, RAUCH_HELL), ((-38, 0, 0), 0.3, 0.07, RAUCH_HELL),
            ((0, 40, 0), 0.3, 0.07, RAUCH_HELL), ((0, -40, 0), 0.3, 0.07, RAUCH_HELL), ((70, 30, 0), 0.22, 0.056, RAUCH),
            ((-70, -30, 0), 0.22, 0.056, RAUCH), ((64, -50, 0), 0.2, 0.05, RAUCH), ((-64, 50, 0), 0.2, 0.05, RAUCH)):
        _zacke(m, (0, 0, 0.06), dreh, lang, dick, s)
    m.ring(0.15, 0.014, (0, 0, -0.1), ADER, 8, 4)
    m.fertig(verdeckung=0.45, boden=False)


@modell
def kristallader():
    """Die offene Ader im Rücken (Schwachstelle der Elite): Die Kruste ist aufgeplatzt, in dem Riss liegt die Ader bloß
    und glüht heiß, drumherum stehen die Schollen wie ein aufgebrochener Rand. Ursprung = Mitte der Rückseite der
    Brust, reicht nach +y (hinten)."""
    m = Modell("kristallader")
    m.polster((0.34, 0.05, 0.42), (0, 0.0, -0.21), KRUSTE, rund=3.0, teilung=4, boden=True)
    m.polster((0.17, 0.1, 0.3), (0, 0.02, -0.15), WUNDE, rund=2.2, teilung=5, boden=True)        # die Ader
    for x, z, r in ((0.05, 0.11, 0.045), (-0.06, 0.04, 0.05), (0.04, -0.07, 0.04), (-0.03, -0.13, 0.034)):
        m.kugel(r, (x, 0.075, z), WUNDE, 8)
    for w in range(0, 360, 45):                                                                  # Risse in die Kruste
        r = math.radians(w + 12)
        _naht(m, (math.cos(r) * 0.07, 0.05, math.sin(r) * 0.12), (math.cos(r) * 0.16, 0.03, math.sin(r) * 0.2), 0.012, WUNDE)
    # aufgebrochener Rand: Schollen stehen nach hinten ab
    for w, lang in ((20, 0.15), (70, 0.12), (115, 0.16), (160, 0.12), (205, 0.15), (250, 0.11), (295, 0.16), (340, 0.12)):
        r = math.radians(w)
        x, z = math.cos(r) * 0.17, math.sin(r) * 0.21
        _schuppe(m, (0.1, 0.05, lang), (x, 0.045, z), (-55, 0, w - 90), RAUCH if w % 50 else RAUCH_HELL)
    m.fertig(verdeckung=0.5, boden=False)


if __name__ == "__main__":
    argumente = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if "--liste" in argumente:
        print("\n".join(MODELLE))
        sys.exit(0)
    wahl = [a for a in argumente if not a.startswith("-")] or list(MODELLE)
    unbekannt = [a for a in wahl if a not in MODELLE]
    if unbekannt:
        sys.exit("Unbekannt: " + ", ".join(unbekannt))
    for n in wahl:
        leeren()
        MODELLE[n]()
