"""Die Grubenbahn zum Selberfahren und die Gondel der Kraterseilbahn (fahrzeuge/ in Godot).

Die Bahn ist ein Baukasten: Fahrwerk, darauf je nach Ausbaustufe Wippe (Handdraisine), Akkutrog, Schienenräumer,
Scheinwerfer und Bordgeschütz. Alle festen Teile stehen im selben Koordinatensystem (Ursprung = Gleismitte unter der
Fahrzeugmitte, Schienenoberkante z = 0, Front bei −y, in Godot +z) und werden ohne Versatz zusammengesteckt.
Bewegliche Teile (Radsatz, Wippe, Fahrhebel, Geschütz, Weichenhebel) haben ihren Ursprung im Drehpunkt.

    Deck: 3,2 m lang, 1,3 m breit, Oberkante z = 0,46
    Schützenplatz vorn (y = −1,0), Fahrerplatz hinten (y = +1,0), Fahrhebel rechts hinten
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

from grube import BOHLE, GRUBENHOLZ, GRUBENHOLZ_ALT, KUPFER, LACK_GRUBE, LACK_LOK, LAMPE_WARM, ROST, _rad

DECK = 0.46          # Oberkante der Bohlen
LANG = 3.2
BREIT = 1.3
ACHSEN = 1.05        # Abstand der Achsen von der Mitte
RAD = 0.2

LICHT_VORN = Stoff("leucht-vorn", (1.0, 0.9, 0.7), 0.3, 0.0, 3.0)
LICHT_HINTEN = Stoff("leucht-hinten", (1.0, 0.9, 0.7), 0.3, 0.0, 3.0)
ANZEIGE = Stoff("leucht-anzeige", (1.0, 0.8, 0.45), 0.3, 0.0, 1.6)
SIGNAL = Stoff("leucht-signal", (1.0, 0.75, 0.2), 0.3, 0.0, 2.2)


@modell
def bahn_fahrwerk():
    """Fahrwerk der Grubenbahn: Rahmen aus zwei Langträgern, Bohlendeck, Pufferbohlen mit Puffern und Kuppelhaken an
    beiden Enden, Trittbretter, Achslager (die Radsätze drehen sich als eigenes Teil), Handlauf am Fahrerplatz hinten."""
    m = Modell("bahn_fahrwerk")
    # Rahmen
    for sx in (-1, 1):
        m.kasten((0.08, LANG - 0.1, 0.14), (sx * 0.32, 0, 0.33), STAHL_DUNKEL, 0.01)
        for sy in (-1, 1):
            # Achslager mit Blattfeder
            m.kasten((0.1, 0.24, 0.2), (sx * 0.56, sy * ACHSEN, 0.2), ROST, 0.02)
            m.kasten((0.05, 0.62, 0.035), (sx * 0.56, sy * ACHSEN, 0.34), STAHL, 0.006)
            m.kasten((0.05, 0.44, 0.03), (sx * 0.56, sy * ACHSEN, 0.375), STAHL, 0.006)
            m.zylinder(0.045, 0.03, (sx * 0.615, sy * ACHSEN, 0.2), STAHL_HELL, 10, (0, sx * 90, 0))
    for y in (-1.3, -0.45, 0.45, 1.3):
        m.kasten((1.2, 0.07, 0.1), (0, y, 0.35), STAHL_DUNKEL, 0.008)
    # Deck: neun Bohlen, zwei davon geflickt
    n = 9
    b = LANG / n
    for i in range(n):
        m.kasten((BREIT, b - 0.012, 0.05), (0, -LANG / 2 + b * (i + 0.5), DECK - 0.025),
                 GRUBENHOLZ_ALT if i in (2, 6) else BOHLE, 0.008)
    m.kasten((BREIT + 0.04, LANG + 0.04, 0.05), (0, 0, DECK - 0.075), ROST, 0.008)
    for sx in (-1, 1):
        m.kasten((0.03, LANG - 0.3, 0.012), (sx * 0.52, 0, DECK + 0.004), ROST, 0.002)      # Riffelleisten am Rand
        # Trittbrett unter der Mitte
        m.kasten((0.22, 0.9, 0.03), (sx * 0.77, 0, 0.2), ROST, 0.006)
        for y in (-0.38, 0.38):
            m.rohr([(sx * 0.64, y, DECK - 0.08), (sx * 0.78, y, 0.33), (sx * 0.78, y, 0.2)], 0.014, STAHL, 6)
    # Pufferbohlen, Puffer, Kuppelhaken
    for sy in (-1, 1):
        m.kasten((BREIT + 0.06, 0.1, 0.24), (0, sy * (LANG / 2 + 0.03), 0.36), GRUBENHOLZ, 0.015)
        m.kasten((BREIT + 0.08, 0.014, 0.1), (0, sy * (LANG / 2 + 0.086), 0.36), WARN, 0.0)
        for sx in (-1, 1):
            m.zylinder(0.04, 0.16, (sx * 0.42, sy * (LANG / 2 + 0.08), 0.36), STAHL, 10, (-sy * 90, 0, 0))
            m.zylinder(0.095, 0.035, (sx * 0.42, sy * (LANG / 2 + 0.24), 0.36), STAHL, 14, (-sy * 90, 0, 0))
        m.rohr([(0, sy * (LANG / 2 + 0.06), 0.27), (0, sy * (LANG / 2 + 0.2), 0.27), (0, sy * (LANG / 2 + 0.24), 0.21),
                (0, sy * (LANG / 2 + 0.18), 0.17)], 0.02, STAHL_DUNKEL, 6)
    # Handlauf hinten am Fahrerplatz: Bügel mit Querstange, daran die Handbremse (Kurbel)
    for sx in (-1, 1):
        m.rohr([(sx * 0.58, 1.5, DECK), (sx * 0.58, 1.5, DECK + 0.95), (sx * 0.58, 1.38, DECK + 1.02)], 0.022, LACK_GRUBE, 8)
    m.rohr([(-0.58, 1.5, DECK + 0.95), (0.58, 1.5, DECK + 0.95)], 0.022, LACK_GRUBE, 8)
    m.rohr([(-0.58, 1.5, DECK + 0.5), (0.58, 1.5, DECK + 0.5)], 0.016, LACK_GRUBE, 6)
    m.zylinder(0.022, 0.75, (-0.36, 1.42, DECK), STAHL, 8)
    m.ring(0.13, 0.014, (-0.36, 1.42, DECK + 0.76), STAHL_HELL, 16, 6)
    for a in (0, 60, 120):
        m.kasten((0.26, 0.014, 0.014), (-0.36, 1.42, DECK + 0.76), STAHL_HELL, 0.0, (0, 0, a))
    # Werkzeugkiste und Haken an der linken Seite, Grubenlampe am Handlauf
    m.kasten((0.3, 0.5, 0.2), (-0.44, 0.45, DECK), LACK_GRUBE, 0.012, boden=True)
    m.kasten((0.32, 0.52, 0.03), (-0.44, 0.45, DECK + 0.2), ROST, 0.008)
    m.kasten((0.05, 0.03, 0.06), (-0.44, 0.19, DECK + 0.13), STAHL_HELL, 0.004)
    m.kasten((0.1, 0.1, 0.16), (0.58, 1.5, DECK + 1.08), STAHL_DUNKEL, 0.01)
    m.zylinder(0.035, 0.1, (0.58, 1.5, DECK + 1.1), LAMPE_WARM, 8)
    m.fertig(verdeckung=0.75, weite=0.4)


@modell
def bahn_radsatz():
    """Ein Radsatz: Achse mit zwei Speichenrädern (Spur 0,9 m, Radius 0,2). Ursprung = Achsmitte, dreht um x."""
    m = Modell("bahn_radsatz")
    m.zylinder(0.035, 1.14, (-0.57, 0, 0), STAHL, 8, (0, 90, 0), 0.003)
    for sx in (-1, 1):
        _rad(m, RAD, 0.07, (sx * 0.45, 0, 0), STAHL_DUNKEL, speichen=3)
        m.zylinder(RAD + 0.035, 0.018, (sx * 0.45 - sx * 0.04 - 0.009, 0, 0), STAHL_DUNKEL, 20, (0, 90, 0), 0.003)
        m.zylinder(0.06, 0.1, (sx * 0.45 - 0.05, 0, 0), ROST, 10, (0, 90, 0))
    m.fertig(verdeckung=0.5, boden=False, weite=0.3)


@modell
def bahn_wippe_bock():
    """Bock der Handdraisine in der Deckmitte: zwei A-Stützen, Welle, Schubstange hinunter zur Achse, Ölkanne."""
    m = Modell("bahn_wippe_bock")
    for sx in (-1, 1):
        m.rohr([(sx * 0.3, -0.3, DECK), (sx * 0.12, 0, DECK + 0.84), (sx * 0.3, 0.3, DECK)], 0.03, LACK_GRUBE, 8)
        m.kasten((0.12, 0.12, 0.02), (sx * 0.3, -0.3, DECK), ROST, 0.004, boden=True)
        m.kasten((0.12, 0.12, 0.02), (sx * 0.3, 0.3, DECK), ROST, 0.004, boden=True)
        m.kasten((0.03, 0.4, 0.04), (sx * 0.21, 0, DECK + 0.42), LACK_GRUBE, 0.006)
    m.zylinder(0.032, 0.36, (-0.18, 0, DECK + 0.84), STAHL_HELL, 10, (0, 90, 0))
    m.rohr([(0.06, 0.2, DECK + 0.8), (0.07, 0.3, DECK + 0.3), (0.07, 0.62, DECK - 0.12)], 0.018, STAHL, 6)
    m.drehteil([(0.0, 0.0), (0.05, 0.0), (0.05, 0.08), (0.02, 0.11), (0.012, 0.2), (0.0, 0.2)], (0.36, -0.42, DECK), KUPFER, 10)
    m.fertig(verdeckung=0.7, weite=0.3)


@modell
def bahn_wippe():
    """Der Wippbalken mit den zwei Quergriffen (wippt beim Fahren). Ursprung = Welle, Balken längs y, 1,8 m."""
    m = Modell("bahn_wippe")
    m.kasten((0.09, 1.8, 0.07), (0, 0, 0.05), LACK_GRUBE, 0.012)
    m.kasten((0.13, 0.16, 0.1), (0, 0, 0.03), ROST, 0.015)
    for sy in (-1, 1):
        m.zylinder(0.022, 0.92, (-0.46, sy * 0.86, 0.05), HOLZ, 10, (0, 90, 0))
        m.kasten((0.11, 0.07, 0.09), (0, sy * 0.86, 0.05), ROST, 0.01)
    m.fertig(verdeckung=0.5, boden=False, weite=0.3)


@modell
def bahn_hebelbock():
    """Fahrhebelbock rechts hinten auf dem Deck: Kasten mit gezahntem Rastbogen (rück – halt – vor), Messingschild.
    Der Hebel ist ein eigenes Teil (bahn_fahrhebel), sein Drehpunkt liegt bei (0,45; 0,62; DECK + 0,3)."""
    m = Modell("bahn_hebelbock")
    x, y = 0.45, 0.62
    m.kasten((0.2, 0.36, 0.3), (x, y, DECK), STAHL_DUNKEL, 0.015, boden=True)
    m.kasten((0.24, 0.4, 0.03), (x, y, DECK), ROST, 0.006, boden=True)
    # Rastbogen: Viertelkreis längs y über dem Kasten
    for i in range(9):
        a = math.radians(-40 + i * 10)
        m.kasten((0.03, 0.03, 0.05), (x - 0.07, y + math.sin(a) * 0.34, DECK + 0.3 + math.cos(a) * 0.34), STAHL_HELL, 0.004,
                 (math.degrees(-a), 0, 0))
    m.rohr([(x - 0.07, y + math.sin(math.radians(-44)) * 0.34, DECK + 0.3 + math.cos(math.radians(-44)) * 0.34),
            (x - 0.07, y, DECK + 0.64), (x - 0.07, y + math.sin(math.radians(44)) * 0.34, DECK + 0.3 + math.cos(math.radians(44)) * 0.34)],
           0.012, STAHL, 6, glatt=3)
    for sy in (-1, 1):
        m.rohr([(x - 0.07, y + sy * 0.236, DECK + 0.3), (x - 0.07, y + sy * 0.236, DECK + 0.545)], 0.012, STAHL, 6)
    m.kasten((0.012, 0.2, 0.08), (x + 0.106, y, DECK + 0.18), MESSING, 0.002)
    m.zylinder(0.03, 0.26, (x - 0.13, y, DECK + 0.3), STAHL_HELL, 10, (0, 90, 0))
    m.fertig(verdeckung=0.7, weite=0.3)


@modell
def bahn_fahrhebel():
    """Fahrhebel: Flachstahl mit Kugelgriff und Klinke. Ursprung = Drehpunkt, Hebel nach oben (z), 0,78 m lang."""
    m = Modell("bahn_fahrhebel")
    m.kasten((0.022, 0.05, 0.7), (0, 0, 0.0), STAHL_HELL, 0.006, boden=True)
    m.kugel(0.045, (0, 0, 0.74), LACK_ROT, 14)
    m.kasten((0.016, 0.02, 0.3), (0.02, 0.035, 0.4), STAHL, 0.004, boden=True)
    m.kasten((0.03, 0.06, 0.02), (0.02, 0.05, 0.68), STAHL, 0.004)
    m.fertig(verdeckung=0.4, boden=False, weite=0.2)


@modell
def bahn_akkutrog():
    """Akkuantrieb in der Deckmitte (der Trog von Lok 9): Batteriekasten mit zwei Deckeln und Lüftungsschlitzen,
    Fahrschalter-Kasten mit leuchtendem Amperemeter, Kabel, Kettenkasten hinunter zur Hinterachse, Glocke.
    1,1 m breit, 1,0 m lang, 0,72 m hoch über dem Deck."""
    m = Modell("bahn_akkutrog")
    y0 = -0.08
    m.kasten((1.1, 1.0, 0.62), (0, y0, DECK), LACK_LOK, 0.03, boden=True)
    m.kasten((1.14, 1.04, 0.05), (0, y0, DECK), ROST, 0.01, boden=True)
    for sy in (-1, 1):
        m.kasten((1.0, 0.44, 0.045), (0, y0 + sy * 0.245, DECK + 0.64), LACK_LOK, 0.01)
        m.kasten((0.14, 0.05, 0.03), (0, y0 + sy * 0.4, DECK + 0.675), STAHL_HELL, 0.004)
        for sx in (-1, 1):
            m.zylinder(0.012, 0.03, (sx * 0.42, y0 + sy * 0.245, DECK + 0.66), STAHL_HELL, 6)
    for sx in (-1, 1):
        for i in range(6):
            m.kasten((0.012, 0.1, 0.03), (sx * 0.555, y0 - 0.34 + i * 0.135, DECK + 0.42), SCHWARZ, 0.0)
        m.kasten((0.014, 0.96, 0.07), (sx * 0.556, y0, DECK + 0.15), WARN, 0.0)
    # Pole und dicke Kabel zum Fahrschalter hinten
    for sx, st in ((-0.3, LACK_ROT), (0.3, GUMMI)):
        m.zylinder(0.035, 0.06, (sx, y0 + 0.3, DECK + 0.66), MESSING, 8)
        m.rohr([(sx, y0 + 0.3, DECK + 0.72), (sx, y0 + 0.46, DECK + 0.78), (sx * 0.6 + 0.2, y0 + 0.62, DECK + 0.6),
                (0.34, y0 + 0.64, DECK + 0.36)], 0.022, st, 6, glatt=2)
    # Fahrschalter-Kasten hinten rechts am Trog mit Amperemeter (schaut zum Fahrer, +y)
    m.kasten((0.4, 0.14, 0.34), (0.3, y0 + 0.57, DECK + 0.18), STAHL_DUNKEL, 0.015, boden=True)
    m.zylinder(0.085, 0.03, (0.3, y0 + 0.64, DECK + 0.38), MESSING, 16, (-90, 0, 0))
    m.zylinder(0.07, 0.012, (0.3, y0 + 0.665, DECK + 0.38), ANZEIGE, 16, (-90, 0, 0))
    m.kasten((0.006, 0.008, 0.06), (0.31, y0 + 0.68, DECK + 0.4), SCHWARZ, 0.0, (0, 25, 0))
    m.kugel(0.022, (0.16, y0 + 0.645, DECK + 0.26), LAMPE_GRUEN, 8)
    m.kugel(0.022, (0.44, y0 + 0.645, DECK + 0.26), LAMPE_ROT, 8)
    # Kettenkasten zur Hinterachse (links), Motor unter dem Deck
    m.kasten((0.09, 0.5, 0.22), (-0.48, 0.8, 0.27), STAHL_DUNKEL, 0.02, (-18, 0, 0))
    m.zylinder(0.15, 0.36, (-0.4, 0.62, 0.26), LACK_LOK, 14, (0, 90, 0), 0.01)
    for i in range(5):
        m.ring(0.155, 0.01, (-0.34 + i * 0.07, 0.62, 0.26), STAHL_DUNKEL, 14, 4, (0, 90, 0))
    # Glocke vorn links, Nummernschild
    m.rohr([(-0.42, y0 - 0.5, DECK + 0.62), (-0.42, y0 - 0.56, DECK + 0.86), (-0.42, y0 - 0.5, DECK + 0.9)], 0.014, STAHL, 6)
    m.drehteil([(0.0, 0.0), (0.085, 0.0), (0.075, 0.06), (0.04, 0.11), (0.0, 0.12)], (-0.42, y0 - 0.5, DECK + 0.76), MESSING, 14)
    m.kasten((0.3, 0.012, 0.22), (0, y0 - 0.508, DECK + 0.36), WARN, 0.0)
    m.fertig(verdeckung=0.75, weite=0.4)


@modell
def bahn_pflug():
    """Schienenräumer für die Front (für hinten um 180° gedreht aufstellen): Keil aus zwei schrägen Stahlblechen mit
    Rippen und Zähnen an der Unterkante, Warnanstrich, Streben zur Pufferbohle. Reicht von y = −1,66 bis −2,45."""
    m = Modell("bahn_pflug")
    spitze = -2.45
    hinten = -1.72
    lang = math.hypot(0.74, hinten - spitze)
    w = math.degrees(math.atan2(hinten - spitze, 0.74))
    for sx in (-1, 1):
        mx = sx * 0.37
        my = (spitze + hinten) / 2
        m.kasten((lang, 0.035, 0.62), (mx, my, 0.4), STAHL_DUNKEL, 0.008, (0, 0, sx * w))
        m.kasten((lang - 0.06, 0.012, 0.12), (mx + sx * 0.014, my - 0.014, 0.62), WARN, 0.0, (0, 0, sx * w))
        for i in range(3):
            t = 0.2 + i * 0.3
            px = sx * 0.74 * t
            py = spitze + (hinten - spitze) * t
            m.kasten((0.03, 0.09, 0.56), (px, py + 0.05, 0.4), ROST, 0.006, (0, 0, sx * w))
        for i in range(5):
            t = 0.1 + i * 0.2
            px = sx * 0.74 * t
            py = spitze + (hinten - spitze) * t - 0.07
            m.platte([(-0.05, 0), (0.05, 0), (0, -0.1)], 0.02, (px, py, 0.14), STAHL_HELL, (90, 0, sx * w))
        m.rohr([(sx * 0.42, -1.66, 0.36), (sx * 0.5, -1.9, 0.42)], 0.03, ROST, 6)
        m.rohr([(sx * 0.3, -1.64, 0.6), (sx * 0.22, -2.0, 0.52)], 0.022, ROST, 6)
    m.kasten((0.07, 0.07, 0.66), (0, spitze + 0.03, 0.07), STAHL, 0.012, (0, 0, 45), boden=True)
    m.fertig(verdeckung=0.7, weite=0.4)


@modell
def bahn_scheinwerfer():
    """Lichtmast links neben dem Akkutrog: Rohrmast, oben am Ausleger ein großer Scheinwerfer nach vorn (−y, Stoff
    leucht-vorn), auf halber Höhe einer nach hinten (+y, leucht-hinten; tiefer, damit er dem Fahrer nicht vor den Augen
    hängt), Schutzgitter, Kabel hinunter zum Trog. 2,0 m über dem Deck."""
    m = Modell("bahn_scheinwerfer")
    x = -0.58
    m.zylinder(0.03, 1.56, (x, -0.08, DECK), STAHL_DUNKEL, 10)
    m.kasten((0.14, 0.14, 0.02), (x, -0.08, DECK), ROST, 0.004, boden=True)
    m.rohr([(x, -0.08, DECK + 0.5), (x + 0.1, -0.08, DECK + 0.3), (x + 0.1, -0.08, DECK + 0.05)], 0.012, GUMMI, 6)
    for sy, st, hoch in ((-1, LICHT_VORN, 1.62), (1, LICHT_HINTEN, 0.95)):
        y = -0.08 + sy * 0.26
        m.kasten((0.08, 0.3, 0.06), (x, -0.08 + sy * 0.12, DECK + hoch - 0.06), STAHL_DUNKEL, 0.01)
        m.drehteil([(0.0, 0.0), (0.08, 0.0), (0.13, 0.08), (0.14, 0.2), (0.13, 0.2), (0.0, 0.2)], (x, y - sy * 0.02, DECK + hoch),
                   STAHL_DUNKEL, 16, (-sy * 90, 0, 0))
        m.zylinder(0.122, 0.012, (x, y + sy * 0.17, DECK + hoch), st, 16, (-sy * 90, 0, 0), 0.0)
        for i in range(3):
            m.kasten((0.27, 0.008, 0.008), (x, y + sy * 0.2, DECK + hoch - 0.07 + i * 0.07), STAHL, 0.0)
        m.kasten((0.008, 0.008, 0.26), (x, y + sy * 0.2, DECK + hoch), STAHL, 0.0)
    m.kugel(0.04, (x, -0.08, DECK + 1.58), STAHL_DUNKEL, 8)
    m.fertig(verdeckung=0.6, weite=0.3)


@modell
def bahn_drehkranz():
    """Drehkranz am Schützenplatz vorn: Stahlring in Hüfthöhe auf drei Stützen (Mitte bei y = −1,0, Radius 0,5),
    vorn offen gestützt, mit Munitionskasten. Auf dem Ring läuft der Schlitten des Bordgeschützes (bahn_geschuetz)."""
    m = Modell("bahn_drehkranz")
    my = -1.0
    h = DECK + 1.02
    m.ring(0.5, 0.022, (0, my, h), STAHL, 28, 8)
    m.ring(0.5, 0.012, (0, my, h - 0.07), STAHL_DUNKEL, 28, 6)
    for w in (35, 145, 270):
        a = math.radians(w)
        px, py = math.cos(a) * 0.5, my + math.sin(a) * 0.5
        fx, fy = math.cos(a) * 0.6, my + math.sin(a) * 0.56
        fx = max(-0.6, min(0.6, fx))
        m.rohr([(fx, fy, DECK), (px, py, h - 0.35), (px, py, h - 0.02)], 0.022, LACK_GRUBE, 8)
        m.kasten((0.1, 0.1, 0.02), (fx, fy, DECK), ROST, 0.004, boden=True)
    for i in range(12):
        a = math.radians(i * 30 + 15)
        m.kasten((0.012, 0.012, 0.07), (math.cos(a) * 0.5, my + math.sin(a) * 0.5, h - 0.035), STAHL_DUNKEL, 0.0)
    m.kasten((0.26, 0.2, 0.22), (0.46, -0.5, DECK), LACK_OLIV, 0.012, boden=True)
    m.kasten((0.28, 0.22, 0.03), (0.46, -0.5, DECK + 0.22), ROST, 0.006)
    m.fertig(verdeckung=0.65, weite=0.3)


@modell
def bahn_geschuetz():
    """Bordgeschütz: Schlitten, der auf dem Drehkranz läuft, Schwanenhals hinauf zur Wiege, darin das Geschütz mit
    gelochtem Kühlmantel, Ringvisier, zwei Spatengriffen und Gurtkasten. Ursprung = Schildzapfen (Wiege), Lauf nach −y.
    Der Schlitten hängt 0,4 m unter dem Zapfen und 0,1 m dahinter (also auf dem Ring, wenn der Zapfen 0,6 m vor der
    Ringmitte in 0,4 m Höhe darüber sitzt)."""
    m = Modell("bahn_geschuetz")
    # Schlitten und Schwanenhals (hinter und unter dem Zapfen)
    m.kasten((0.16, 0.1, 0.1), (0, 0.1, -0.4), STAHL_DUNKEL, 0.015)
    for sx in (-1, 1):
        m.zylinder(0.025, 0.03, (sx * 0.05 - 0.015, 0.1, -0.45), STAHL_HELL, 8, (0, 90, 0))
    m.rohr([(0, 0.1, -0.36), (0, 0.14, -0.2), (0, 0.06, -0.08), (0, 0, -0.06)], 0.03, STAHL_DUNKEL, 8, glatt=3)
    # Wiege: Gabel um den Zapfen
    m.kasten((0.2, 0.07, 0.03), (0, 0, -0.075), STAHL_DUNKEL, 0.008)
    for sx in (-1, 1):
        m.kasten((0.02, 0.07, 0.12), (sx * 0.095, 0, -0.02), STAHL_DUNKEL, 0.006)
        m.zylinder(0.025, 0.03, (sx * 0.1 - 0.015, 0, 0), STAHL_HELL, 8, (0, 90, 0))
    # Gehäuse, Lauf mit Kühlmantel, Mündungstrichter
    m.kasten((0.13, 0.42, 0.15), (0, 0.06, 0.02), STAHL_DUNKEL, 0.015)
    m.kasten((0.1, 0.3, 0.03), (0, 0.06, 0.105), STAHL, 0.008)
    m.zylinder(0.052, 0.62, (0, -0.15, 0.02), STAHL, 14, (90, 0, 0), 0.006)
    for i in range(5):
        m.ring(0.054, 0.006, (0, -0.24 - i * 0.1, 0.02), STAHL_DUNKEL, 12, 4, (90, 0, 0))
    for i in range(4):
        for a in (45, 135, 225, 315):
            r = math.radians(a)
            m.kugel(0.012, (math.cos(r) * 0.046, -0.29 - i * 0.1, 0.02 + math.sin(r) * 0.046), SCHWARZ, 6)
    m.zylinder(0.022, 0.14, (0, -0.76, 0.02), STAHL_DUNKEL, 10, (90, 0, 0))
    m.drehteil([(0.022, 0.0), (0.04, 0.06), (0.038, 0.065), (0.02, 0.0)], (0, -0.9, 0.02), STAHL_DUNKEL, 12, (90, 0, 0))
    # Ringvisier und Korn
    m.rohr([(0, -0.02, 0.12), (0, -0.02, 0.18)], 0.006, STAHL, 6)
    m.ring(0.05, 0.005, (0, -0.02, 0.23), STAHL, 16, 4, (90, 0, 0))
    m.kasten((0.004, 0.004, 0.1), (0, -0.02, 0.23), STAHL, 0.0)
    m.kasten((0.1, 0.004, 0.004), (0, -0.02, 0.23), STAHL, 0.0)
    m.kasten((0.008, 0.01, 0.08), (0, -0.72, 0.1), STAHL, 0.002)
    # Spatengriffe hinten, Abzugsplatte
    for sx in (-1, 1):
        m.rohr([(sx * 0.045, 0.27, 0.06), (sx * 0.075, 0.36, 0.06), (sx * 0.075, 0.36, -0.04), (sx * 0.045, 0.27, -0.04)], 0.012, STAHL, 8)
        m.zylinder(0.02, 0.1, (sx * 0.075, 0.36, -0.04), HOLZ, 10)
    m.kasten((0.05, 0.02, 0.05), (0, 0.3, 0.01), MESSING, 0.006)
    # Gurtkasten links, Gurt hinein
    m.kasten((0.14, 0.24, 0.18), (-0.15, 0.05, -0.06), LACK_OLIV, 0.012)
    m.kasten((0.15, 0.25, 0.02), (-0.15, 0.05, 0.04), ROST, 0.004)
    m.rohr([(-0.15, 0.05, 0.05), (-0.11, 0.05, 0.09), (-0.065, 0.05, 0.07)], 0.018, MESSING, 6, glatt=2)
    m.fertig(verdeckung=0.6, boden=False, weite=0.3)


@modell
def haengetaster():
    """Hängetaster des Krans: gelber Kasten mit vier Druckknöpfen (zwei leuchten), Zugentlastung und Kabelstutzen oben.
    Ursprung = Mitte der Unterkante, 0,34 m hoch. Das Kabel zur Laufkatze zieht Godot."""
    m = Modell("haengetaster")
    m.kasten((0.11, 0.075, 0.3), (0, 0, 0), LACK_GELB, 0.012, boden=True)
    m.zylinder(0.02, 0.05, (0, 0, 0.3), GUMMI, 8)
    for i, st in enumerate((LAMPE_GRUEN, SCHWARZ, SCHWARZ, LAMPE_ROT)):
        m.zylinder(0.017, 0.012, (0, -0.0375, 0.245 - i * 0.062), st, 10, (90, 0, 0), 0.002)
        m.ring(0.02, 0.004, (0, -0.039, 0.245 - i * 0.062), STAHL_HELL, 10, 4, (90, 0, 0))
    m.rohr([(-0.04, 0, 0.0), (-0.04, 0, -0.03), (0.04, 0, -0.03), (0.04, 0, 0.0)], 0.006, STAHL, 6)
    m.fertig(verdeckung=0.4, boden=False, weite=0.2)


@modell
def weichenbock():
    """Weichenbock neben der Weiche: gusseiserner Ständer mit Stellgewicht-Lager, oben die Laterne des Weichensignals
    (das drehbare Signalbild ist ein eigenes Teil, weichensignal, Drehpunkt bei z = 1,5; der Hebel weichenhebel dreht
    bei z = 0,35 um x). 1,75 m hoch."""
    m = Modell("weichenbock")
    m.kasten((0.5, 0.3, 0.06), (0, 0, 0), ROST, 0.01, boden=True)
    m.drehteil([(0.0, 0.0), (0.13, 0.0), (0.1, 0.1), (0.06, 0.22), (0.05, 1.2), (0.07, 1.24), (0.07, 1.3), (0.0, 1.3)], (0, 0, 0.06),
               STAHL_DUNKEL, 12)
    for sx in (-1, 1):
        m.kasten((0.03, 0.16, 0.22), (sx * 0.09, 0, 0.28), STAHL_DUNKEL, 0.008)
    m.zylinder(0.02, 0.24, (-0.12, 0, 0.35), STAHL_HELL, 8, (0, 90, 0))
    m.zylinder(0.018, 0.16, (0, 0, 1.36), STAHL, 8)
    for i in range(4):
        m.zylinder(0.02, 0.02, (0.2 if i % 2 else -0.2, 0.1 if i < 2 else -0.1, 0.06), STAHL_HELL, 6)
    m.fertig(verdeckung=0.7, weite=0.3)


@modell
def weichenhebel():
    """Stellhebel der Weiche mit Gewicht (weiß-schwarz gestrichen). Ursprung = Drehpunkt, Hebel schräg nach oben (+y)."""
    m = Modell("weichenhebel")
    m.rohr([(0, 0, 0), (0, 0.5, 0.42)], 0.02, STAHL_HELL, 8)
    m.zylinder(0.024, 0.16, (0, 0.5, 0.42), HOLZ, 10, (-50, 0, 0))
    m.zylinder(0.11, 0.09, (-0.045, -0.2, -0.17), LACK_WEISS, 16, (0, 90, 0), 0.012)
    m.zylinder(0.112, 0.03, (-0.015, -0.2, -0.17), SCHWARZ, 16, (0, 90, 0), 0.0)
    m.rohr([(0, 0, 0), (0, -0.2, -0.17)], 0.018, STAHL, 6)
    m.fertig(verdeckung=0.4, boden=False, weite=0.2)


@modell
def weichensignal():
    """Signalbild der Weiche: Laternenkasten mit zwei Bildern. Nach ±y eine runde Scheibe (Fahrt geradeaus auf dem
    Ring), nach ±x ein Pfeil (Abzweig). Die Bilder leuchten (leucht-signal). Ursprung = Drehpunkt unten, dreht um z."""
    m = Modell("weichensignal")
    m.kasten((0.24, 0.24, 0.3), (0, 0, 0), STAHL_DUNKEL, 0.02, boden=True)
    m.drehteil([(0.0, 0.0), (0.14, 0.0), (0.1, 0.05), (0.03, 0.09), (0.03, 0.13), (0.0, 0.13)], (0, 0, 0.3), STAHL_DUNKEL, 4)
    for sy in (-1, 1):
        m.zylinder(0.085, 0.012, (0, sy * 0.115, 0.15), SIGNAL, 16, (-sy * 90, 0, 0), 0.0)
    for sx in (-1, 1):
        m.platte([(-0.09, -0.03), (0.02, -0.03), (0.02, -0.075), (0.1, 0.0), (0.02, 0.075), (0.02, 0.03), (-0.09, 0.03)], 0.012,
                 (sx * 0.121, 0, 0.15), SIGNAL, (90, 0, sx * 90), 0.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.2)


@modell
def seilbahnpult():
    """Fahrstand einer Seilbahnstation: Fußplatte, niedriger Kasten mit gezahntem Rastbogen (der Hebel ist bahn_fahrhebel,
    Drehpunkt bei x = −0,07, z = 0,45, schwenkt längs y), Messingschild, daneben ein Rohrmast mit der Meldelampe
    (leucht-signal) und der Abfahrtsglocke. 1,7 m hoch."""
    m = Modell("seilbahnpult")
    m.kasten((0.46, 0.5, 0.04), (0.03, 0, 0), ROST, 0.008, boden=True)
    m.kasten((0.2, 0.36, 0.41), (0, 0, 0.04), LACK_GRUBE, 0.015, boden=True)
    m.kasten((0.24, 0.4, 0.03), (0, 0, 0.04), ROST, 0.006, boden=True)
    for i in range(9):
        a = math.radians(-40 + i * 10)
        m.kasten((0.03, 0.03, 0.05), (-0.07, math.sin(a) * 0.34, 0.45 + math.cos(a) * 0.34), STAHL_HELL, 0.004, (math.degrees(-a), 0, 0))
    m.rohr([(-0.07, math.sin(math.radians(-44)) * 0.34, 0.45 + math.cos(math.radians(-44)) * 0.34), (-0.07, 0, 0.79),
            (-0.07, math.sin(math.radians(44)) * 0.34, 0.45 + math.cos(math.radians(44)) * 0.34)], 0.012, STAHL, 6, glatt=3)
    for sy in (-1, 1):
        m.rohr([(-0.07, sy * 0.236, 0.45), (-0.07, sy * 0.236, 0.695)], 0.012, STAHL, 6)
    m.kasten((0.012, 0.2, 0.08), (0.106, 0, 0.3), MESSING, 0.002)
    m.zylinder(0.03, 0.26, (-0.13, 0, 0.45), STAHL_HELL, 10, (0, 90, 0))
    # Mast mit Meldelampe und Glocke
    m.zylinder(0.022, 1.5, (0.2, 0.18, 0.04), STAHL_DUNKEL, 8)
    m.kasten((0.1, 0.1, 0.12), (0.2, 0.18, 1.5), STAHL_DUNKEL, 0.01, boden=True)
    m.kugel(0.05, (0.2, 0.18, 1.67), SIGNAL, 10)
    m.rohr([(0.2, 0.18, 1.3), (0.2, 0.02, 1.34), (0.2, -0.02, 1.3)], 0.01, STAHL, 6, glatt=2)
    m.drehteil([(0.0, 0.0), (0.075, 0.0), (0.066, 0.05), (0.035, 0.09), (0.0, 0.1)], (0.2, -0.02, 1.2), MESSING, 12)
    m.rohr([(0.2, -0.02, 1.2), (0.2, -0.02, 0.95)], 0.004, STAHL_DUNKEL, 4)
    m.kugel(0.015, (0.2, -0.02, 0.94), HOLZ, 6)
    m.fertig(verdeckung=0.7, weite=0.3)


@modell
def krantraverse():
    """Lastgeschirr des Werkstattkrans: Unterflasche mit Seilrolle, darunter der Tragbalken mit zwei Kettensträngen und
    Lasthaken. Ursprung = Unterkante der Haken (dort hängt die Last), die Seile greifen 0,9 m darüber an (x = ±0,09)."""
    m = Modell("krantraverse")
    m.kasten((1.0, 0.09, 0.11), (0, 0, 0.4), LACK_GELB, 0.012, boden=True)
    for i in range(5):
        m.kasten((0.06, 0.094, 0.114), (-0.4 + i * 0.2, 0, 0.398), SCHWARZ, 0.0, boden=True)
    m.kasten((0.2, 0.14, 0.34), (0, 0, 0.51), STAHL_DUNKEL, 0.02, boden=True)
    _rad(m, 0.13, 0.05, (0, 0, 0.72), STAHL_HELL, speichen=3, achse="y")
    m.zylinder(0.02, 0.2, (0, -0.1, 0.72), STAHL, 8, (-90, 0, 0))
    for sx in (-1, 1):
        m.kasten((0.05, 0.03, 0.08), (sx * 0.42, 0, 0.33), STAHL_DUNKEL, 0.006, boden=True)
        m.rohr([(sx * 0.42, 0, 0.34), (sx * 0.42, 0, 0.1)], 0.014, STAHL, 6)
        for k in range(4):
            m.ring(0.022, 0.006, (sx * 0.42, 0, 0.31 - k * 0.055), STAHL_HELL, 8, 4, (0, 90 if k % 2 else 0, 90))
        m.rohr([(sx * 0.42, 0, 0.1), (sx * 0.42, 0, 0.03), (sx * 0.42 - sx * 0.05, 0, 0.0), (sx * 0.42 - sx * 0.09, 0, 0.04)], 0.012,
               STAHL_HELL, 6, glatt=3)
    m.fertig(verdeckung=0.5, boden=False, weite=0.3)


@modell
def gondel():
    """Gondel der Kraterseilbahn: offener Korb aus Winkelstahl mit Bohlenboden für vier, an beiden Stirnseiten eine
    Kette statt Brüstung (dort steigt man ein), Gehänge seitlich versetzt: Der Bügel greift von der linken Seite hinauf
    zum Laufwerk, zwei Rollen hintereinander auf dem Tragseil, 3,3 m über dem Gondelboden und 0,4 m links der Mitte
    (so kommt der Korb an den Masten vorbei). 1,9 m lang (längs y, Fahrtrichtung), 1,1 m breit.
    Ursprung = Mitte des Bodens."""
    m = Modell("gondel")
    b, t, h = 0.55, 0.95, 1.1
    for i in range(7):
        m.kasten((2 * b, 0.26, 0.04), (0, -t + 0.14 + i * 0.27, 0), BOHLE if i != 3 else GRUBENHOLZ_ALT, 0.006, boden=True)
    m.kasten((2 * b + 0.06, 2 * t + 0.06, 0.05), (0, 0, -0.04), ROST, 0.008)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.05, 0.05, h), (sx * b, sy * t, 0), LACK_GRUBE, 0.006, boden=True)
        for zz in (0.55, h):
            m.kasten((0.04, 2 * t + 0.05, 0.04), (sx * b, 0, zz), LACK_GRUBE, 0.005)
        m.kasten((0.012, 2 * t, 0.5), (sx * (b - 0.01), 0, 0.28), GITTER, 0.0)
        m.kasten((0.03, 2 * t, 0.1), (sx * b, 0, 0.06), LACK_GRUBE, 0.005)
    # Ketten an den Stirnseiten (durchhängend), Haken
    for sy in (-1, 1):
        m.rohr([(-b, sy * t, 0.95), (-b * 0.4, sy * t, 0.84), (b * 0.4, sy * t, 0.84), (b, sy * t, 0.95)], 0.012, STAHL, 6, glatt=3)
        m.kasten((0.3, 0.012, 0.1), (0, sy * t, 0.8), WARN, 0.0)
    # Gehänge: zwei Bügel von der linken Seite (−x) zum Laufwerk bei x = −0,4, darüber die Rollen längs y
    lx = -0.4
    for sy in (-1, 1):
        m.rohr([(-b, sy * t, h), (-b - 0.12, sy * 0.6, 1.9), (lx, sy * 0.32, 2.9), (lx, sy * 0.28, 3.16)], 0.03, ROST, 8, glatt=3)
        _rad(m, 0.14, 0.05, (lx, sy * 0.28, 3.44), STAHL_DUNKEL, speichen=3, achse="x")
        m.kasten((0.03, 0.08, 0.34), (lx - 0.045, sy * 0.28, 3.32), ROST, 0.006)
        m.kasten((0.03, 0.08, 0.34), (lx + 0.045, sy * 0.28, 3.32), ROST, 0.006)
    m.kasten((0.1, 0.72, 0.1), (lx, 0, 3.15), ROST, 0.012)
    m.rohr([(-b - 0.12, -0.6, 1.9), (-b - 0.12, 0.6, 1.9)], 0.02, ROST, 6)
    # Lampe am Gehänge, Glocke
    m.kasten((0.12, 0.12, 0.16), (-b - 0.06, 0, 1.98), STAHL_DUNKEL, 0.01)
    m.kugel(0.055, (-b + 0.02, 0, 1.94), LAMPE_WARM, 10)
    m.drehteil([(0.0, 0.0), (0.06, 0.0), (0.05, 0.05), (0.025, 0.08), (0.0, 0.085)], (b, t - 0.2, h + 0.03), MESSING, 12)
    m.fertig(verdeckung=0.65, boden=False, weite=0.4)


# --- Zahnradrampe hinauf zur Zeche --------------------------------------------------------------------------------

ZAHN_TEILUNG = 0.1   # Abstand der Sprossen der Zahnstange


@modell
def zahnstange():
    """Ein Stück Leiterzahnstange (2,0 m) für die Gleismitte der Zahnradrampe: zwei U-Wangen, dazwischen runde Sprossen im
    Abstand ZAHN_TEILUNG, unter jedem Meter ein Stuhl, der auf der Schwelle sitzt. Ursprung = Gleismitte auf dem Boden,
    längs y; Unterkante der Stühle bei z = 0,1 (Oberkante der Schwellen), Oberkante der Wangen bei z = 0,19."""
    m = Modell("zahnstange")
    lang = 2.0
    for sx in (-1, 1):
        m.kasten((0.022, lang - 0.004, 0.09), (sx * 0.06, 0, 0.145), STAHL_DUNKEL, 0.004)
        m.kasten((0.05, lang - 0.004, 0.012), (sx * 0.075, 0, 0.106), STAHL_DUNKEL, 0.002)
    n = int(round(lang / ZAHN_TEILUNG))
    for i in range(n):
        y = -lang / 2 + ZAHN_TEILUNG * (i + 0.5)
        m.zylinder(0.022, 0.1, (-0.05, y, 0.16), STAHL_HELL, 8, (0, 90, 0), 0.002)
    for y in (-0.5, 0.5):
        m.kasten((0.3, 0.12, 0.03), (0, y, 0.1), ROST, 0.005, boden=True)
        for sx in (-1, 1):
            m.zylinder(0.014, 0.03, (sx * 0.12, y, 0.13), STAHL_HELL, 6)
    m.fertig(verdeckung=0.55, boden=False, weite=0.15)


@modell
def bahn_zahnrad():
    """Treibzahnrad unter der Mitte der Grubenbahn (greift auf der Rampe in die Zahnstange): Zahnkranz mit 16 Zähnen,
    Nabe, zwei Bremsscheiben, darüber ein Schutzblech am Rahmen ist nicht dabei (dreht mit). Ursprung = Achse, dreht um x."""
    m = Modell("bahn_zahnrad")
    r = 0.125
    m.zylinder(r, 0.07, (-0.035, 0, 0), STAHL_DUNKEL, 24, (0, 90, 0), 0.004)
    zaehne = 16
    for i in range(zaehne):
        w = 2 * math.pi * i / zaehne
        m.kasten((0.07, 0.032, 0.04), (0, math.cos(w) * (r + 0.016), math.sin(w) * (r + 0.016)), STAHL, 0.004,
                 (math.degrees(w) - 90, 0, 0))
    for sx in (-1, 1):
        m.zylinder(0.1, 0.012, (sx * 0.05 - (0.012 if sx > 0 else 0.0), 0, 0), ROST, 20, (0, 90, 0), 0.002)
    m.zylinder(0.04, 0.2, (-0.1, 0, 0), STAHL_HELL, 10, (0, 90, 0))
    m.fertig(verdeckung=0.5, boden=False, weite=0.2)


ROT = Stoff("leucht-rot", (1.0, 0.18, 0.1), 0.3, 0.0, 2.4)
GRUEN = Stoff("leucht-gruen", (0.3, 1.0, 0.45), 0.3, 0.0, 2.4)


@modell
def rampensignal():
    """Signal am Fuß und am Kopf der Zahnradrampe: Mast mit Schirmkasten, zwei Lichter (oben rot = Schott oben zu,
    unten grün = Fahrt frei), Mastschild. Leuchtet nach −y (in Godot +z). 2,4 m hoch."""
    m = Modell("rampensignal")
    m.kasten((0.36, 0.36, 0.05), (0, 0, 0), ROST, 0.01, boden=True)
    m.zylinder(0.045, 1.9, (0, 0, 0.05), STAHL_DUNKEL, 10)
    m.kasten((0.3, 0.18, 0.62), (0, 0, 1.95), STAHL_DUNKEL, 0.02, boden=True)
    for i, (z, s) in enumerate(((2.4, ROT), (2.14, GRUEN))):
        m.zylinder(0.075, 0.012, (0, -0.092, z), s, 18, (90, 0, 0), 0.0)
        m.zylinder(0.095, 0.14, (0, -0.09, z), STAHL_DUNKEL, 18, (90, 0, 0), 0.004, deckel=False)
        m.kasten((0.2, 0.12, 0.012), (0, -0.15, z + 0.1), STAHL_DUNKEL, 0.002, (-20, 0, 0))
    m.kasten((0.22, 0.012, 0.3), (0, -0.05, 1.3), LACK_WEISS, 0.004)
    m.kasten((0.16, 0.014, 0.06), (0, -0.052, 1.3), SCHWARZ, 0.002)
    m.fertig(verdeckung=0.6, weite=0.3)
