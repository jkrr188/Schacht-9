"""Requisiten der Geheimquest „Die letzte Schicht“ (quest/ in Godot): Tonbandgerät, Stellrad, Klangstab, Haspel,
Adernknoten der Mutterader, Kristallsporn.

Wandgeräte stehen mit dem Rücken an der Wand (y = 0), die Front zeigt nach −y (in Godot +z). Was sich dreht, ist ein
eigenes Teil mit dem Ursprung im Drehpunkt. Was in der Farbe eines Tons oder der Ader glüht, heißt „leucht-ton“ bzw.
„leucht-knoten“ und bekommt in Godot sein eigenes Material.
"""

from __future__ import annotations

import math
import random

from mathutils import Vector

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

from grube import FELS, GRUBENHOLZ, KRISTALL, KUPFER, KUPFER_ALT, LAMPE_WARM, ROST, SEIL, _brocken, _druse, _kristall
from stationen import ZIFFERBLATT

BAKELIT = Stoff("farbe-bakelit", (0.1, 0.07, 0.05), 0.35)
BAND = Stoff("farbe-tonband", (0.2, 0.12, 0.07), 0.4)
SPULE = Stoff("stahl-spule", (0.6, 0.6, 0.58), 0.3, 0.9)
GUSS = Stoff("stahl-guss", (0.25, 0.24, 0.23), 0.7, 0.6)
RADROT = Stoff("lack-rad", (0.5, 0.1, 0.07), 0.5, 0.4)
TON = Stoff("leucht-ton", (0.4, 0.9, 1.0), 0.15, 0.0, 2.2)
KNOTEN = Stoff("leucht-knoten", (0.4, 0.9, 1.0), 0.15, 0.0, 3.0)
AUGE = Stoff("leucht-auge", (1.0, 0.25, 0.1), 0.3, 0.0, 2.5)


@modell
def tonbandgeraet():
    """Tonbandgerät der letzten Schicht auf einer Wandkonsole: Koffergerät aus Bakelit mit zwei Spulentellern (die Spulen
    sind ein eigenes Teil), Aussteuerungsanzeige, fünf Tasten, Lautsprechergitter, ein rotes Lämpchen. Konsole aus
    Grubenholz auf 1,0 m, Gerät 0,46 m breit. Rücken bei y = 0."""
    m = Modell("tonbandgeraet")
    # Konsole: Brett auf zwei Knaggen
    m.kasten((0.62, 0.36, 0.04), (0, -0.18, 1.0), GRUBENHOLZ, 0.006)
    for sx in (-1, 1):
        m.kasten((0.04, 0.3, 0.04), (sx * 0.24, -0.15, 0.84), GRUBENHOLZ, 0.004, (45, 0, 0))
        m.kasten((0.04, 0.03, 0.32), (sx * 0.24, -0.015, 0.86), GRUBENHOLZ, 0.004)
    # Koffer, Deck leicht zum Hörer geneigt
    m.kasten((0.46, 0.3, 0.12), (0, -0.18, 1.08), BAKELIT, 0.012)
    m.kasten((0.44, 0.28, 0.012), (0, -0.18, 1.146), STAHL_DUNKEL, 0.003)
    for sx in (-1, 1):
        m.zylinder(0.012, 0.03, (sx * 0.11, -0.13, 1.15), CHROM, 8, fase=0.002)        # Dorn der Spule
    # Tonkopf und Bandführung
    m.kasten((0.09, 0.035, 0.022), (0, -0.225, 1.158), CHROM, 0.004)
    for sx in (-1, 1):
        m.zylinder(0.007, 0.022, (sx * 0.07, -0.215, 1.15), CHROM, 6, fase=0.0)
    m.kasten((0.22, 0.004, 0.012), (0, -0.2, 1.163), BAND, 0.0)
    # Tasten vorn, Anzeige, Lämpchen
    for i in range(5):
        m.kasten((0.04, 0.03, 0.02), (-0.12 + i * 0.06, -0.295, 1.15), PAPIER if i != 2 else LACK_ROT, 0.004)
    m.kasten((0.1, 0.01, 0.05), (-0.14, -0.332, 1.08), ZIFFERBLATT, 0.002)
    m.kasten((0.004, 0.004, 0.036), (-0.13, -0.338, 1.08), SCHWARZ, 0.0, (0, 25, 0))
    m.zylinder(0.012, 0.012, (0.0, -0.33, 1.08), AUGE, 8, (90, 0, 0), 0.0)
    # Lautsprecher: Schlitze
    for i in range(5):
        m.kasten((0.12, 0.006, 0.008), (0.14, -0.332, 1.05 + i * 0.016), SCHWARZ, 0.0)
    # Griff und Kabel zur Wand
    m.rohr([(-0.1, -0.33, 1.13), (-0.1, -0.37, 1.13), (0.1, -0.37, 1.13), (0.1, -0.33, 1.13)], 0.008, CHROM, 6)
    m.rohr([(0.2, -0.05, 1.06), (0.26, -0.03, 1.1), (0.27, -0.01, 1.4), (0.27, -0.01, 1.7)], 0.008, GUMMI, 6, glatt=2)
    # Zettel an der Konsole
    m.kasten((0.16, 0.004, 0.1), (-0.18, -0.362, 0.99), PAPIER, 0.0, (8, 0, -4))
    m.fertig(verdeckung=0.6, wand=0.0, weite=0.4, strahlen=24)


@modell
def tonband_spule():
    """Eine Spule des Tonbandgeräts: dreispeichiger Teller mit braunem Band, liegt flach. Ursprung = Achse, Unterseite."""
    m = Modell("tonband_spule")
    m.zylinder(0.085, 0.004, (0, 0, 0.0), SPULE, 16, fase=0.0)
    m.zylinder(0.06, 0.014, (0, 0, 0.004), BAND, 16, fase=0.0)
    m.zylinder(0.085, 0.003, (0, 0, 0.018), SPULE, 16, fase=0.0)
    m.zylinder(0.022, 0.024, (0, 0, 0.0), SPULE, 8, fase=0.002)
    for k in range(3):
        w = math.radians(120 * k)
        m.kasten((0.02, 0.05, 0.006), (math.cos(w) * 0.05, math.sin(w) * 0.05, 0.02), SCHWARZ, 0.0, (0, 0, 120 * k + 90))
    m.fertig(verdeckung=0.3, boden=False)


@modell
def stellrad_sockel():
    """Stellwerk eines Schiebers: Gusssäule an der Wand mit dicker Rohrleitung, Skala 1 bis 5 im Halbkreis über der
    Spindel, Schild. Das Handrad und der Zeiger sind eigene Teile (Achse in 1,2 m Höhe, 0,34 m vor der Wand).
    Rücken bei y = 0."""
    m = Modell("stellrad_sockel")
    m.kasten((0.36, 0.24, 0.1), (0, -0.14, 0.0), GUSS, 0.012, boden=True)
    m.zylinder(0.09, 1.1, (0, -0.14, 0.1), GUSS, 10, fase=0.008, radius_oben=0.075)
    m.kasten((0.3, 0.28, 0.3), (0, -0.14, 1.2), GUSS, 0.02)
    # Rohr quer hinter dem Stellwerk, zwei Flansche
    m.zylinder(0.085, 1.3, (-0.65, -0.11, 1.2), KUPFER_ALT, 12, (0, 90, 0), 0.006)
    for sx in (-1, 1):
        m.zylinder(0.12, 0.04, (sx * 0.3 - 0.02, -0.11, 1.2), ROST, 12, (0, 90, 0), 0.006)
        for k in range(6):
            w = math.radians(60 * k)
            m.zylinder(0.012, 0.06, (sx * 0.3 - 0.03, -0.11 + math.cos(w) * 0.1, 1.2 + math.sin(w) * 0.1), STAHL_HELL, 6, (0, 90, 0), 0.002)
    # Spindel nach vorn
    m.zylinder(0.03, 0.08, (0, -0.28, 1.2), STAHL_HELL, 8, (90, 0, 0), 0.004)
    # Skala: Messingbogen mit fünf Marken, darüber
    m.kasten((0.5, 0.02, 0.26), (0, -0.265, 1.56), MESSING, 0.008)
    m.kasten((0.46, 0.006, 0.22), (0, -0.277, 1.56), ZIFFERBLATT, 0.002)
    for i in range(5):
        w = math.radians(150 - i * 30)
        m.kasten((0.012, 0.006, 0.04), (math.cos(w) * 0.17, -0.282, 1.47 + math.sin(w) * 0.17), SCHWARZ, 0.0, (0, 90 - (150 - i * 30), 0))
    m.zylinder(0.018, 0.02, (0, -0.275, 1.47), MESSING, 8, (90, 0, 0), 0.002)
    m.fertig(verdeckung=0.7, wand=0.0, weite=0.5, strahlen=24)


@modell
def stellrad():
    """Handrad des Stellwerks: roter Radkranz mit fünf Speichen und Knauf, 0,5 m. Ursprung = Achse, Blick nach −y."""
    m = Modell("stellrad")
    m.ring(0.25, 0.022, (0, 0, 0), RADROT, 20, 8, (90, 0, 0))
    for k in range(5):
        w = math.radians(72 * k + 90)
        m.zylinder(0.014, 0.24, (0, 0, 0), RADROT, 6, (0, 90 - (72 * k + 90), 0), 0.0)
    m.zylinder(0.05, 0.05, (0, 0.02, 0), STAHL_HELL, 10, (90, 0, 0), 0.006)
    m.zylinder(0.016, 0.09, (0, -0.02, 0.25), HOLZ, 8, (90, 0, 0), 0.004)   # Kurbelknauf am Kranz (oben)
    m.fertig(verdeckung=0.3, boden=False)


@modell
def stellzeiger():
    """Zeiger der Skala: schwarze Nadel, 0,16 m, zeigt nach +z. Ursprung = Drehpunkt."""
    m = Modell("stellzeiger")
    m.kasten((0.014, 0.006, 0.16), (0, 0, 0.07), LACK_ROT, 0.0)
    m.zylinder(0.02, 0.012, (0, 0.004, 0), SCHWARZ, 8, (90, 0, 0), 0.002)
    m.fertig(verdeckung=0.0, boden=False)


@modell
def klangstab():
    """Klangstab im Stimmlabor: Messinggalgen an der Wand, daran hängt an zwei Drähten ein langer Kristallstab (glüht in
    der Farbe seines Tons, „leucht-ton“), darunter (0,7 m hoch) eine Messingplatte mit der Nummer. Stab in 1,35 m Höhe, 0,3 m vor
    der Wand. Rücken bei y = 0."""
    m = Modell("klangstab")
    m.kasten((0.1, 0.03, 0.5), (0, -0.015, 1.75), MESSING, 0.006)
    m.rohr([(0, -0.02, 1.95), (0, -0.3, 1.95)], 0.014, MESSING, 8)
    m.rohr([(0, -0.03, 1.6), (0, -0.16, 1.82), (0, -0.28, 1.93)], 0.008, MESSING, 6)
    m.kugel(0.022, (0, -0.31, 1.95), MESSING, 8)
    for sz in (1.72, 1.0):
        m.ring(0.04, 0.004, (0, -0.3, sz), CHROM, 10, 4)
    for sx in (-0.012, 0.012):
        m.rohr([(sx, -0.3, 1.95), (sx, -0.3, 1.72)], 0.002, STAHL_HELL, 4)
    # der Stab: sechskantig, oben und unten spitz
    m.zylinder(0.035, 0.74, (0, -0.3, 0.98), TON, 6, fase=0.0)
    m.zylinder(0.035, 0.08, (0, -0.3, 1.72), TON, 6, fase=0.0, radius_oben=0.004)
    m.zylinder(0.004, 0.08, (0, -0.3, 0.9), TON, 6, fase=0.0, radius_oben=0.035)
    # Schild und Anschlaghammer an der Kette
    m.kasten((0.17, 0.012, 0.13), (0, -0.008, 0.7), MESSING, 0.004)   # unter dem Stab, damit er die Nummer nicht verdeckt
    m.rohr([(0.06, -0.02, 1.6), (0.14, -0.1, 1.35), (0.13, -0.16, 1.15)], 0.003, STAHL_HELL, 4, glatt=2)
    m.zylinder(0.012, 0.2, (0.13, -0.16, 0.95), HOLZ, 6, fase=0.0)
    m.zylinder(0.03, 0.07, (0.095, -0.16, 0.96), GUMMI, 8, (0, 90, 0), 0.006)
    m.fertig(verdeckung=0.5, wand=0.0, weite=0.4, strahlen=24)


@modell
def haspel():
    """Förderhaspel auf der Förderinsel: schwerer Gussrahmen mit zwei Lagerböcken, Getriebekasten, Bremshebel, Schalthebel
    mit rotem Knauf, Druckuhr. Die Seiltrommel ist ein eigenes Teil (Achse quer in 0,95 m Höhe). 2,2 × 1,4 m,
    Ursprung = Mitte der Standfläche, Bedienseite nach −y."""
    m = Modell("haspel")
    m.kasten((2.2, 1.4, 0.14), (0, 0, 0.0), GUSS, 0.02, boden=True)
    for sx in (-1, 1):
        m.kasten((0.22, 0.9, 0.9), (sx * 0.86, 0.1, 0.14), GUSS, 0.03, boden=True)
        m.zylinder(0.16, 0.26, (sx * 0.86 - 0.13, 0.1, 0.95), STAHL_DUNKEL, 12, (0, 90, 0), 0.01)
        for k in range(4):
            m.zylinder(0.03, 0.05, (sx * 0.86, 0.1 + (k % 2 * 2 - 1) * 0.36, 0.14), STAHL_HELL, 6, fase=0.004)
    # Getriebe und Motor links
    m.kasten((0.5, 0.7, 0.7), (-1.0, 0.25, 0.14), LACK_GRUEN, 0.03, boden=True)
    m.zylinder(0.24, 0.5, (-1.3, -0.3, 0.5), LACK_GRUEN, 12, (0, 90, 0), 0.02)
    for k in range(5):
        m.ring(0.245, 0.012, (-1.25 + k * 0.09, -0.3, 0.5), STAHL_DUNKEL, 12, 4, (0, 90, 0))
    # Bedienstand vorn: Hebelbock, Schalthebel, Bremshebel, Uhr
    m.kasten((0.5, 0.2, 0.5), (0.55, -0.62, 0.14), GUSS, 0.02, boden=True)
    m.zylinder(0.02, 0.62, (0.45, -0.62, 0.6), STAHL_HELL, 8, (-18, 0, 0), 0.002)
    m.kugel(0.05, (0.45, -0.81, 1.19), LACK_ROT, 10)
    m.zylinder(0.016, 0.5, (0.7, -0.62, 0.6), STAHL_HELL, 8, (12, 0, 0), 0.002)
    m.kasten((0.04, 0.04, 0.12), (0.7, -0.52, 1.1), GUMMI, 0.008)
    m.zylinder(0.1, 0.05, (0.2, -0.66, 0.72), MESSING, 14, (90, 0, 0), 0.008)
    m.zylinder(0.084, 0.012, (0.2, -0.706, 0.72), ZIFFERBLATT, 14, (90, 0, 0), 0.0)
    m.kasten((0.008, 0.006, 0.07), (0.215, -0.72, 0.74), SCHWARZ, 0.0, (0, 30, 0))
    # Warnlampe
    m.zylinder(0.02, 0.5, (-0.86, 0.1, 1.04), STAHL_DUNKEL, 8, fase=0.0)
    m.zylinder(0.06, 0.1, (-0.86, 0.1, 1.54), LAMPE_GELB, 10, fase=0.01)
    m.fertig(verdeckung=0.75, weite=0.7, strahlen=24)


@modell
def haspel_trommel():
    """Seiltrommel der Haspel: zwei Bordscheiben, dazwischen das aufgewickelte Seil, ein Seil läuft schräg nach oben ab.
    1,3 m breit, Ø 0,9 m, Ursprung = Mitte der Achse (Achse längs x)."""
    m = Modell("haspel_trommel")
    m.zylinder(0.07, 1.6, (-0.8, 0, 0), STAHL_HELL, 10, (0, 90, 0), 0.006)
    for sx in (-1, 1):
        m.zylinder(0.45, 0.04, (sx * 0.62 - 0.02, 0, 0), GUSS, 16, (0, 90, 0), 0.008)
        for k in range(6):
            w = math.radians(60 * k)
            m.zylinder(0.03, 0.05, (sx * 0.62 - 0.025, math.cos(w) * 0.3, math.sin(w) * 0.3), STAHL_HELL, 6, (0, 90, 0), 0.004)
    m.zylinder(0.33, 1.2, (-0.6, 0, 0), SEIL, 14, (0, 90, 0), 0.01)
    for k in range(9):
        m.ring(0.335, 0.012, (-0.52 + k * 0.13, 0, 0), SEIL, 14, 4, (0, 90, 0))
    m.fertig(verdeckung=0.5, boden=False)


@modell
def adernknoten():
    """Knoten einer Ader der Mutterader: ein Wulst aus Fels, aus dem ein Bündel greller Kristalle bricht („leucht-knoten“,
    in Godot in der Farbe seiner Resonanz), um einen dunklen Kern. Etwa 1,6 m breit und 2,2 m hoch.
    Ursprung = Mitte der Standfläche."""
    m = Modell("adernknoten")
    z = random.Random(77)
    for i in range(7):
        a = i * math.tau / 7 + z.uniform(-0.2, 0.2)
        g = z.uniform(0.45, 0.8)
        _brocken(m, (math.cos(a) * 0.62, math.sin(a) * 0.62, 0.0), (g * 1.2, g, g * 0.9), z, FELS)
    _druse(m, Vector((0, 0, 0.1)), Vector((0.05, -0.05, 1.0)), 7, 2.1, z, KNOTEN, 0.7)
    for i in range(5):
        a = i * math.tau / 5 + 0.4
        _kristall(m, Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 0.2)), Vector((math.cos(a) * 0.9, math.sin(a) * 0.9, 0.7)), z.uniform(0.5, 0.9), 0.08, KNOTEN)
    m.fertig(verdeckung=0.6, weite=0.6, strahlen=24)


@modell
def kristallsporn():
    """Sporn, der aus dem Boden schießt (Kristallsaat des Obersteigers und der Mutterader): drei spitze Kristalle, der
    größte 1,7 m, an der Wurzel aufgeworfene Bodensplitter. Ursprung = Mitte der Standfläche."""
    m = Modell("kristallsporn")
    z = random.Random(5)
    _kristall(m, Vector((0, 0, -0.1)), Vector((0.06, 0.03, 1.0)), 1.8, 0.2, KNOTEN)
    _kristall(m, Vector((0.22, 0.1, -0.1)), Vector((0.45, 0.2, 1.0)), 1.1, 0.13, KNOTEN)
    _kristall(m, Vector((-0.2, -0.12, -0.1)), Vector((-0.5, -0.25, 1.0)), 0.9, 0.11, KNOTEN)
    for i in range(6):
        a = i * math.tau / 6 + z.uniform(-0.3, 0.3)
        g = z.uniform(0.12, 0.24)
        _brocken(m, (math.cos(a) * 0.36, math.sin(a) * 0.36, 0.0), (g * 1.3, g, g * 0.7), z, FELS, 1)
    m.fertig(verdeckung=0.4, weite=0.4, strahlen=16)


HERZ = Stoff("leucht-herz", (0.6, 0.95, 1.0), 0.1, 0.0, 4.0)


@modell
def aderherz():
    """Das Herz der Mutterader: ein großer, doppelt spitzer Kristall („leucht-herz“) mit einem Kranz kleinerer, die wie
    Splitter um ihn stehen. Schwebt über der Ader und dreht sich. 1,5 m hoch, Ursprung = Mitte."""
    m = Modell("aderherz")
    m.zylinder(0.36, 0.5, (0, 0, 0.0), HERZ, 6, fase=0.0, radius_oben=0.02)
    m.zylinder(0.36, 0.2, (0, 0, -0.2), HERZ, 6, fase=0.0, radius_oben=0.36)
    m.zylinder(0.02, 0.55, (0, 0, -0.75), HERZ, 6, fase=0.0, radius_oben=0.36)
    z = random.Random(31)
    for k in range(6):
        a = k * math.tau / 6 + 0.3
        r = 0.52 + z.uniform(-0.05, 0.08)
        _kristall(m, Vector((math.cos(a) * r, math.sin(a) * r, z.uniform(-0.45, -0.1))), Vector((math.cos(a) * 0.15, math.sin(a) * 0.15, 1.0)),
            z.uniform(0.35, 0.6), 0.06, HERZ)
    m.fertig(verdeckung=0.2, boden=False)


@modell
def aderschale():
    """Eine Schale um das Herz der Mutterader: gebogene Platte aus dunklem Fels mit Kristalladern, innen glüht sie.
    Sechs davon schließen das Herz ein und klappen nach außen auf. 1,9 m hoch, Ursprung = Gelenk unten (innen),
    die Schale steht nach +z und liegt vor dem Herzen in −y."""
    m = Modell("aderschale")
    z = random.Random(12)
    for i in range(4):
        h = 0.48
        breite = (0.5, 0.74, 0.7, 0.42)[i]
        vor = (0.0, -0.16, -0.16, 0.02)[i]
        m.kasten((breite, 0.16, h + 0.04), (0, -0.62 + vor, i * h), FELS, 0.03, (-(i - 1.5) * 14, 0, 0), boden=True)
        m.kasten((breite * 0.55, 0.03, h * 0.8), (0, -0.53 + vor, i * h + 0.04), KNOTEN, 0.0, (-(i - 1.5) * 14, 0, 0), boden=True)
    for i in range(4):
        _kristall(m, Vector((z.uniform(-0.25, 0.25), -0.72 + z.uniform(-0.1, 0.0), 0.3 + i * 0.4)), Vector((z.uniform(-0.4, 0.4), -1.0, 0.5)),
            z.uniform(0.2, 0.36), 0.04, KNOTEN)
    m.fertig(verdeckung=0.4, boden=False)


@modell
def aderpfropfen():
    """Der Pfropfen in der Mutterader: eine schwere Eisenglocke, mit der die letzte Schicht die Ader verschlossen hat.
    Genietete Segmente, oben eine Öse mit Schäkel fürs Seil, unten ist die Ader an ihr hochgewachsen (Kristalle,
    „leucht-knoten“). Ø 1,5 m, 1,5 m hoch. Ursprung = Öse oben (hängt am Seil)."""
    m = Modell("aderpfropfen")
    m.ring(0.1, 0.022, (0, 0, -0.1), STAHL_HELL, 10, 6, (90, 0, 0))
    m.zylinder(0.09, 0.14, (0, 0, -0.34), GUSS, 8, fase=0.01)
    m.drehteil([(0.0, -1.16), (0.7, -1.16), (0.75, -1.12), (0.75, -1.0), (0.7, -0.55), (0.55, -0.2), (0.3, -0.02), (0.0, 0.0)], (0, 0, -0.3), GUSS, 12)
    for hoch in (-0.62, -1.3):
        m.ring(0.74 if hoch < -1.0 else 0.6, 0.03, (0, 0, hoch), ROST, 12, 6)
    for k in range(12):
        w = k * math.tau / 12
        m.kugel(0.03, (math.cos(w) * 0.755, math.sin(w) * 0.755, -1.38), STAHL_HELL, 6)
        m.kugel(0.026, (math.cos(w) * 0.62, math.sin(w) * 0.62, -0.68), STAHL_HELL, 6)
    for k in range(4):
        w = k * math.tau / 4 + 0.4
        m.rohr([(math.cos(w) * 0.12, math.sin(w) * 0.12, -0.22), (math.cos(w) * 0.5, math.sin(w) * 0.5, -0.5),
                (math.cos(w) * 0.72, math.sin(w) * 0.72, -0.9)], 0.02, ROST, 6)
    z = random.Random(41)
    for k in range(9):
        w = k * math.tau / 9 + z.uniform(-0.2, 0.2)
        _kristall(m, Vector((math.cos(w) * 0.6, math.sin(w) * 0.6, -1.46)), Vector((math.cos(w) * 0.7, math.sin(w) * 0.7, z.uniform(0.2, 1.0))),
            z.uniform(0.3, 0.7), z.uniform(0.05, 0.09), KNOTEN)
    m.fertig(verdeckung=0.5, boden=False)


BOMBE = Stoff("leucht-bombe", (1.0, 0.35, 0.55), 0.15, 0.0, 2.6)
ZUENDER = Stoff("leucht-zuender", (1.0, 0.12, 0.06), 0.3, 0.0, 3.0)


@modell
def kristallbombe():
    """Die Kristallbombe der Geschichte „Der Chor“ (Kapitel 2): Splitter der Mutterader in einem genieteten Käfig auf
    einer Stahlkufe, festgezurrt für die Grubenbahn. Vorn ein Zündkasten mit roter Lampe („leucht-zuender“), die
    Kristalle glühen im Farbton des Chors („leucht-bombe“). 1,3 × 0,9 m, 1,25 m hoch, Fußpunkt Mitte der Kufe."""
    m = Modell("kristallbombe")
    # Kufe: zwei Längsträger, Querhäupter, Bodenblech
    for x in (-0.38, 0.38):
        m.kasten((0.08, 1.3, 0.12), (x, 0, 0.06), STAHL_DUNKEL)
    for y in (-0.55, 0.0, 0.55):
        m.kasten((0.86, 0.08, 0.08), (0, y, 0.16), STAHL)
    m.kasten((0.8, 1.2, 0.02), (0, 0, 0.2), STAHL_DUNKEL, fase=0.003)
    # Käfig: zwei Ringe und Stäbe um einen Kern aus Kristall
    m.zylinder(0.36, 0.06, (0, 0, 0.24), GUSS, 16, fase=0.008)
    m.zylinder(0.36, 0.06, (0, 0, 1.1), GUSS, 16, fase=0.008)
    for k in range(10):
        w = k * math.tau / 10
        m.rohr([(math.cos(w) * 0.34, math.sin(w) * 0.34, 0.28), (math.cos(w) * 0.34, math.sin(w) * 0.34, 1.12)], 0.016, STAHL_HELL, 6)
    for hoch in (0.55, 0.85):
        m.ring(0.35, 0.02, (0, 0, hoch), ROST, 16, 6)
    z = random.Random(9)
    _kristall(m, Vector((0, 0, 0.3)), Vector((0, 0, 1)), 0.75, 0.14, BOMBE)
    for k in range(7):
        w = k * math.tau / 7 + z.uniform(-0.3, 0.3)
        r = z.uniform(0.08, 0.2)
        _kristall(m, Vector((math.cos(w) * r, math.sin(w) * r, 0.3)), Vector((math.cos(w) * 0.35, math.sin(w) * 0.35, 1.0)),
            z.uniform(0.35, 0.6), z.uniform(0.05, 0.08), BOMBE)
    # Deckel mit Öse, Zurrgurte zur Kufe
    m.drehteil([(0.0, 0.0), (0.37, 0.0), (0.3, 0.08), (0.08, 0.12), (0.0, 0.12)], (0, 0, 1.13), GUSS, 16)
    m.ring(0.06, 0.015, (0, 0, 1.3), STAHL_HELL, 10, 6, (90, 0, 0))
    for x in (-1, 1):
        for y in (-1, 1):
            m.rohr([(x * 0.38, y * 0.5, 0.14), (x * 0.25, y * 0.25, 1.1)], 0.012, SEIL, 5)
    # Zündkasten vorn mit Lampe und Kabeln in den Käfig
    m.kasten((0.34, 0.16, 0.24), (0, -0.52, 0.34), LACK_ROT)
    m.kasten((0.3, 0.02, 0.06), (0, -0.605, 0.4), WARN, fase=0.002)
    m.kugel(0.045, (0.1, -0.6, 0.5), ZUENDER, 10)
    m.zylinder(0.02, 0.06, (-0.1, -0.6, 0.48), STAHL_HELL, 8, dreh=(90, 0, 0))
    for k in range(3):
        m.rohr([(-0.08 + k * 0.08, -0.45, 0.42), (-0.06 + k * 0.06, -0.3, 0.5), (-0.05 + k * 0.05, -0.2, 0.62)], 0.01,
            [LACK_ROT, SCHWARZ, LACK_GELB][k], 5)
    m.fertig(verdeckung=0.5)


SENDER = Stoff("leucht-sender", (1.0, 0.35, 0.55), 0.15, 0.0, 3.0)
VERSTAERKER = Stoff("leucht-verstaerker", (1.0, 0.35, 0.55), 0.15, 0.0, 2.6)


@modell
def sendemast():
    """Der Sendemast des Direktors (Geschichte „Der Chor“, Kapitel 3): mitten in der Direktion durch das Parkett
    gebrochen. Ein Gittermast aus Stahl mit Isolatoren aus Messing, in seinem Inneren eine Säule aus Kristall der
    Mutterader („leucht-sender“), am Fuß wuchert die Ader aus dem Boden. Oben ein Ring als Antenne, Kabel laufen
    zu den Wänden. 5,4 m hoch, Fußpunkt Mitte."""
    m = Modell("sendemast")
    z = random.Random(31)
    # Sockel: achteckiger Gussfuß, darauf eine Messingplatte
    m.drehteil([(0.0, 0.0), (0.95, 0.0), (0.95, 0.12), (0.78, 0.22), (0.62, 0.3), (0.0, 0.3)], (0, 0, 0), GUSS, 8)
    m.zylinder(0.6, 0.04, (0, 0, 0.3), MESSING, 8, fase=0.006)
    # Gittermast: vier Stiele, die sich nach oben verjüngen, dazu Streben im Zickzack
    unten, oben, hoehe = 0.5, 0.22, 5.0
    def eck(k, t):
        b = unten + (oben - unten) * t
        return (b * (1 if k in (0, 3) else -1), b * (1 if k in (0, 1) else -1), 0.34 + t * (hoehe - 0.34))
    for k in range(4):
        m.rohr([eck(k, 0.0), eck(k, 1.0)], 0.035, STAHL_DUNKEL, 6)
    stufen = 8
    for s in range(stufen):
        t0, t1 = s / stufen, (s + 1) / stufen
        for k in range(4):
            n = (k + 1) % 4
            m.rohr([eck(k, t0), eck(n, t1)], 0.015, STAHL, 5)
            m.rohr([eck(k, t1), eck(n, t1)], 0.018, STAHL, 5)
    # Kristallsäule im Inneren, gehalten von Isolatoren
    m.zylinder(0.13, hoehe - 0.5, (0, 0, 0.36), SENDER, 6)
    for t in (0.2, 0.45, 0.7, 0.92):
        hz = 0.34 + t * (hoehe - 0.34)
        for k in range(4):
            m.ring(0.07, 0.022, (0, 0, hz + k * 0.05 - 0.07), MESSING, 12, 6)
        m.zylinder(0.2, 0.03, (0, 0, hz + 0.12), STAHL_DUNKEL, 8)
    # Antenne: Ring mit Speichen und Spitze
    m.ring(0.55, 0.035, (0, 0, hoehe + 0.1), STAHL_HELL, 32, 8)
    m.ring(0.32, 0.025, (0, 0, hoehe + 0.18), MESSING, 24, 6)
    for k in range(6):
        w = k * math.tau / 6
        m.rohr([(0, 0, hoehe + 0.02), (math.cos(w) * 0.55, math.sin(w) * 0.55, hoehe + 0.1)], 0.012, STAHL, 5)
    m.rohr([(0, 0, hoehe - 0.1), (0, 0, hoehe + 0.4)], 0.02, STAHL_HELL, 6)
    m.kugel(0.06, (0, 0, hoehe + 0.42), SENDER, 10)
    # Die Ader wächst aus dem Boden in den Mast
    for k in range(9):
        w = k * math.tau / 9 + z.uniform(-0.25, 0.25)
        r = z.uniform(0.55, 1.05)
        _kristall(m, Vector((math.cos(w) * r, math.sin(w) * r, 0.0)),
            Vector((math.cos(w) * 0.6, math.sin(w) * 0.6, 1.0)), z.uniform(0.35, 0.9), z.uniform(0.06, 0.13), SENDER)
    for k in range(4):
        w = k * math.tau / 4 + 0.4
        m.rohr([(math.cos(w) * 1.0, math.sin(w) * 1.0, 0.01), (math.cos(w) * 0.6, math.sin(w) * 0.6, 0.3),
            (math.cos(w) * 0.35, math.sin(w) * 0.35, 1.1 + k * 0.3)], 0.03, SENDER, 6, glatt=2)
    # Kabelbündel vom Fuß über den Boden
    for k in range(3):
        w = k * math.tau / 3 + 0.9
        m.rohr([(math.cos(w) * 0.5, math.sin(w) * 0.5, 0.25), (math.cos(w) * 0.9, math.sin(w) * 0.9, 0.04),
            (math.cos(w) * 1.6, math.sin(w) * 1.6, 0.02)], 0.03, GUMMI, 6, glatt=2)
    m.fertig(verdeckung=0.5)


@modell
def verstaerker():
    """Ein Verstärker des Sendemasts (Kapitel 3): hängt an der Wand der Direktion. Rückplatte mit zwei Konsolen, davor
    eine Glasröhre mit Kristall der Ader („leucht-verstaerker“), umwickelt mit Kupferspulen, oben und unten Kappen
    aus Messing, seitlich ein Zeigerinstrument. 0,8 m breit, 1,1 m hoch, 0,45 m tief; Rückseite auf y = 0, die
    Vorderseite zeigt nach −y. Fußpunkt Mitte der Rückplatte unten."""
    m = Modell("verstaerker")
    m.kasten((0.8, 0.05, 1.1), (0, -0.025, 0.55), STAHL_DUNKEL, fase=0.008)
    for x in (-0.3, 0.3):
        for zz in (0.06, 1.04):
            m.zylinder(0.025, 0.02, (x, -0.06, zz), STAHL_HELL, 8, dreh=(90, 0, 0))
    for zz in (0.12, 0.98):
        m.kasten((0.3, 0.3, 0.06), (0, -0.2, zz - 0.03), STAHL, fase=0.006)
    # Röhre: Messingkappen, Glas, Kristall, Spulen
    m.zylinder(0.15, 0.1, (0, -0.25, 0.14), MESSING, 16, fase=0.01)
    m.zylinder(0.15, 0.1, (0, -0.25, 0.86), MESSING, 16, fase=0.01)
    m.zylinder(0.12, 0.62, (0, -0.25, 0.24), GLAS, 16)
    _kristall(m, Vector((0, -0.25, 0.25)), Vector((0, 0, 1)), 0.6, 0.07, VERSTAERKER)
    for k in range(5):
        m.ring(0.125, 0.012, (0, -0.25, 0.32 + k * 0.11), KUPFER, 20, 6)
    # Zeigerinstrument und Kabel zur Wand
    m.zylinder(0.08, 0.04, (0.3, -0.07, 0.62), MESSING, 16, dreh=(90, 0, 0))
    m.zylinder(0.065, 0.01, (0.3, -0.11, 0.62), ZIFFERBLATT, 16, dreh=(90, 0, 0))
    m.kugel(0.03, (-0.3, -0.08, 0.62), VERSTAERKER, 8)
    for k in range(3):
        x = -0.06 + k * 0.06
        m.rohr([(x, -0.25, 0.96), (x, -0.2, 1.1), (x * 2, -0.05, 1.16)], 0.012, [GUMMI, KUPFER, GUMMI][k], 5)
    m.fertig(verdeckung=0.5)
