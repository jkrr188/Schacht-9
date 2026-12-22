"""Requisiten der Zechenkolonie unter Tage (maps/bunker/kolonie/): Häuserfronten, Laternen, Barbara-Kapelle, Trinkhalle,
Marktstände, Litfaßsäule, Kneipe mit Kegelbahn, Glückauf-Lichtspiele, Taubenschlag und das Zeichen von Schacht 09.

Die Häuser stehen als Fronten an den Wänden der Felshalle: Ursprung an der Wand (Mitte unten), die Front reicht nach −y
in die Straße. Fenster leuchten mit dem eigenen Stoff „leucht-fenster“ (Godot färbt je Haus um: hell, warm, dunkel).
Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben.
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff
from zeche import EICHE, EICHE_DUNKEL, EMAIL, GUSS, NIET

# Ziegel: Godot nimmt die Ziegelkachel und färbt mit der Eckfarbe (1,0 = Rot der Zeche); „kalk“ ist die helle Kachel.
ZIEGEL_ROT = Stoff("ziegel-haus", (1.0, 0.92, 0.9), 0.9)
ZIEGEL_BRAUN = Stoff("ziegel-hausbraun", (0.62, 0.5, 0.46), 0.9)
ZIEGEL_GELB = Stoff("ziegel-gelb-kalk", (0.98, 0.78, 0.5), 0.9)
ZIEGEL_KALK = Stoff("ziegel-kalk", (0.9, 0.88, 0.84), 0.9)
SANDSTEIN = Stoff("beton-sandstein", (0.6, 0.52, 0.4), 0.85)
SOCKEL = Stoff("beton-sockel", (0.24, 0.23, 0.22), 0.9)
PUTZ = Stoff("farbe-putz", (0.7, 0.66, 0.56), 0.9)
FENSTERWEISS = Stoff("lack-fensterweiss", (0.78, 0.76, 0.7), 0.5, 0.1)
LADENGRUEN = Stoff("lack-ladengruen", (0.13, 0.27, 0.2), 0.5, 0.2)
TUERGRUEN = Stoff("lack-tuergruen", (0.1, 0.2, 0.16), 0.5, 0.15)
TUERROT = Stoff("lack-tuerrot", (0.36, 0.07, 0.05), 0.5, 0.15)
FIGUR = Stoff("beton-figur", (0.5, 0.46, 0.4), 0.85)      # verwitterter Sandstein der Heiligenfigur
SCHIEFER = Stoff("farbe-schiefer", (0.13, 0.14, 0.15), 0.7)
ZINK = Stoff("stahl-zink", (0.42, 0.44, 0.44), 0.5, 0.6)
FENSTER = Stoff("leucht-fenster", (1.0, 0.72, 0.4), 0.3, 0.0, 1.1, eigen=True)
AUSLAGE = Stoff("leucht-auslage", (1.0, 0.82, 0.58), 0.3, 0.0, 1.5, eigen=True)
LATERNE = Stoff("leucht-laterne", (1.0, 0.76, 0.42), 0.3, 0.0, 3.0)
BUNTGLAS = [Stoff("leucht-bunt-rot", (0.9, 0.15, 0.08), 0.3, 0.0, 1.6), Stoff("leucht-bunt-gold", (1.0, 0.68, 0.18), 0.3, 0.0, 1.6),
            Stoff("leucht-bunt-blau", (0.15, 0.32, 0.9), 0.3, 0.0, 1.6)]
NEON = Stoff("leucht-neon", (0.27, 0.92, 0.85), 0.3, 0.0, 3.2, eigen=True)
GLUT = Stoff("leucht-glut", (1.0, 0.45, 0.12), 0.3, 0.0, 3.0, eigen=True)
MARKISE_ROT = Stoff("farbe-markise-rot", (0.5, 0.09, 0.07), 0.9)
MARKISE_HELL = Stoff("farbe-markise-hell", (0.78, 0.72, 0.58), 0.9)
SAMT = Stoff("stoff-samt", (0.21, 0.02, 0.026), 1.0)
SAMT_DUNKEL = Stoff("stoff-samt-dunkel", (0.11, 0.012, 0.018), 1.0)
LEINWAND = Stoff("farbe-leinwand", (0.85, 0.84, 0.8), 0.9)
FLASCHE = [Stoff("glas-flasche-gruen", (0.18, 0.4, 0.2), 0.1, 0.0, 0.0, 0.6),
           Stoff("glas-flasche-braun", (0.35, 0.18, 0.06), 0.1, 0.0, 0.0, 0.6),
           Stoff("glas-flasche-klar", (0.8, 0.85, 0.85), 0.1, 0.0, 0.0, 0.35)]
PLAKAT = [Stoff("farbe-plakat-1", (0.75, 0.55, 0.2), 0.9), Stoff("farbe-plakat-2", (0.55, 0.12, 0.08), 0.9),
          Stoff("farbe-plakat-3", (0.2, 0.3, 0.45), 0.9), Stoff("farbe-plakat-4", (0.82, 0.78, 0.66), 0.9)]
KEGEL = Stoff("lack-kegel", (0.86, 0.84, 0.78), 0.35, 0.05)
BAHNHOLZ = Stoff("holz-bahn", (0.55, 0.38, 0.2), 0.25)


HOLZ_ALT = Stoff("holz-verschlag-kiste", (0.34, 0.26, 0.18), 0.85)

# --- Bausteine der Häuser --------------------------------------------------------------------------------------------

FRONT = 0.3   # Tiefe der Mauer vor der Felswand


def _mauerwerk(m: Modell, breite: float, hoehe: float, s: Stoff, loecher=()) -> None:
    """Mauer (FRONT tief) mit echten Öffnungen: loecher = [(Mitte x, Unterkante z, Breite, Höhe)]. Fenster und Türen
    sitzen darin zurückgesetzt; ohne Öffnung verschwänden sie im Mauerwerk."""
    hoehen = sorted({0.0, hoehe, *(z for _, z, _, _ in loecher), *(z + h for _, z, _, h in loecher)})
    for unten, oben in zip(hoehen, hoehen[1:]):
        if oben - unten < 0.001:
            continue
        a = -breite / 2
        frei = sorted((x - b / 2, x + b / 2) for x, z, b, h in loecher if z < oben - 0.001 and z + h > unten + 0.001)
        for von, bis in [*frei, (breite / 2, breite / 2)]:
            if von - a > 0.001:
                m.kasten((von - a, FRONT, oben - unten), ((a + von) / 2, -FRONT / 2, unten), s, 0.0, boden=True)
            a = max(a, bis)


def _loch_tuer(x: float, b: float, h: float, stufen: int = 2) -> tuple:
    return (x, 0.0, b, h + stufen * 0.15 + 0.52)


def _verschlag(m: Modell, x: float, z: float, b: float, h: float) -> None:
    """Vernageltes Fenster: Bretter kreuz und quer über der Öffnung, dahinter schimmert das Licht."""
    for i, (zz, w, dx) in enumerate(((0.16, 3, 0.02), (0.42, -5, -0.04), (0.7, 2, 0.05), (0.9, -8, 0.0))):
        m.kasten((b + 0.3 + 0.08 * (i % 2), 0.028, 0.17), (x + dx, -FRONT - 0.035 - 0.012 * (i % 2), z + h * zz - 0.08), HOLZ_ALT, 0.004,
                 dreh=(0, w, 0), boden=True)
        for sx in (-1, 1):
            m.kugel(0.012, (x + sx * (b / 2 + 0.08), -FRONT - 0.066, z + h * zz), NIET, 6)


def _kabel(m: Modell, von: float, bis: float, z: float, haken: int = 4) -> None:
    """Nachträglich verlegte Leitung quer über die Front, mit Schellen und Durchhang, am Ende eine Abzweigdose."""
    punkte = []
    for i in range(haken * 4 + 1):
        t = i / (haken * 4)
        punkte.append((von + (bis - von) * t, -FRONT - 0.03, z - 0.07 * math.sin(math.pi * ((i % 4) / 4))))
    m.rohr(punkte, 0.013, SCHWARZ, 5)
    m.kasten((0.16, 0.07, 0.16), (bis, -FRONT - 0.035, z - 0.08), GUSS, 0.01, boden=True)


def _fenster(m: Modell, x: float, z: float, b: float, h: float, laden: Stoff | None = None, kasten: bool = False,
             bogen: bool = False) -> None:
    """Sprossenfenster in der Front (z = Unterkante): Laibung, leuchtende Scheibe etwas zurückgesetzt, weißer Rahmen
    mit Kreuz, Sohlbank aus Sandstein, Sturz; laden = offene Klappläden, kasten = Blumenkasten mit roten Blüten."""
    y = -FRONT
    m.kasten((b, 0.03, h), (x, y + 0.08, z), FENSTER, 0.0, boden=True)
    m.kasten((b + 0.06, 0.08, h + 0.06), (x, y + 0.13, z - 0.03), SCHWARZ, 0.0, boden=True)
    r = 0.07
    for dx in (-1, 1):
        m.kasten((r, 0.06, h), (x + dx * (b / 2 - r / 2), y + 0.06, z), FENSTERWEISS, 0.008, boden=True)
    m.kasten((b, 0.06, r), (x, y + 0.06, z), FENSTERWEISS, 0.008, boden=True)
    m.kasten((b, 0.06, r), (x, y + 0.06, z + h - r), FENSTERWEISS, 0.008, boden=True)
    m.kasten((0.045, 0.05, h), (x, y + 0.055, z), FENSTERWEISS, 0.006, boden=True)
    m.kasten((b, 0.05, 0.045), (x, y + 0.055, z + h * 0.62), FENSTERWEISS, 0.006, boden=True)
    # Sohlbank, Sturz (gerade oder flacher Bogen aus Rollschicht)
    m.kasten((b + 0.32, 0.2, 0.08), (x, y - 0.06, z - 0.08), SANDSTEIN, 0.012, boden=True)
    if bogen:
        for i in range(9):
            w = math.radians(-60 + i * 15)
            m.kasten((0.16, 0.08, 0.26), (x + math.sin(w) * (b * 0.62), y - 0.02, z + h - 0.12 + math.cos(w) * 0.3 - 0.2),
                     SANDSTEIN, 0.01, dreh=(0, -math.degrees(w), 0), boden=True)
    else:
        m.kasten((b + 0.36, 0.1, 0.2), (x, y - 0.03, z + h), SANDSTEIN, 0.012, boden=True)
    if laden is not None:
        for dx in (-1, 1):
            lx = x + dx * (b / 2 + b / 4 + 0.05)
            m.kasten((b / 2, 0.04, h), (lx, y - 0.04, z), laden, 0.008, boden=True)
            for k in range(5):
                m.kasten((b / 2 - 0.06, 0.012, 0.04), (lx, y - 0.065, z + 0.12 + k * (h - 0.24) / 4), laden, 0.0, boden=True)
            m.zylinder(0.012, 0.05, (x + dx * (b / 2 + 0.02), y - 0.02, z + 0.25), SCHWARZ, 6, dreh=(90, 0, 0))
    if kasten:
        m.kasten((b + 0.1, 0.22, 0.2), (x, y - 0.16, z - 0.3), EICHE_DUNKEL, 0.012, boden=True)
        for i in range(7):
            m.kugel(0.07, (x - b / 2 + 0.1 + i * (b - 0.2) / 6, y - 0.16 + (0.04 if i % 2 else -0.04), z - 0.05),
                    LACK_ROT if i % 3 else LACK_GRUEN, 8)


def _tuer(m: Modell, x: float, b: float, h: float, s: Stoff, stufen: int = 2, vordach: bool = True) -> None:
    """Haustür mit Oberlicht, Kassetten, Klinke, Sandsteingewände und Stufen nach −y (z = 0 ist die Straße)."""
    y = -FRONT
    oben = h + stufen * 0.15
    m.kasten((b, 0.05, h), (x, y + 0.12, stufen * 0.15), s, 0.006, boden=True)
    for k in range(2):
        for j in range(3):
            m.kasten((b * 0.36, 0.02, h * 0.22), (x + (k - 0.5) * b * 0.46, y + 0.09, stufen * 0.15 + 0.2 + j * h * 0.29), s, 0.01, boden=True)
    m.kugel(0.035, (x + b * 0.38, y + 0.07, stufen * 0.15 + h * 0.48), MESSING, 8)
    m.kasten((b * 0.24, 0.015, 0.05), (x, y + 0.08, stufen * 0.15 + h * 0.66), MESSING, 0.002, boden=True)
    m.kasten((b, 0.03, 0.44), (x, y + 0.1, oben + 0.06), FENSTER, 0.0, boden=True)
    m.kasten((b, 0.05, 0.06), (x, y + 0.07, oben), FENSTERWEISS, 0.006, boden=True)
    for dx in (-1, 1):
        m.kasten((0.24, 0.32, oben + 0.56), (x + dx * (b / 2 + 0.12), y - 0.01, 0), SANDSTEIN, 0.014, boden=True)
    m.kasten((b + 0.7, 0.34, 0.24), (x, y - 0.02, oben + 0.5), SANDSTEIN, 0.014, boden=True)
    m.kasten((0.38, 0.12, 0.14), (x, y - 0.18, oben + 0.53), SANDSTEIN, 0.02, boden=True)   # Schlussstein
    for i in range(stufen):
        tief = 0.35 * (stufen - i)
        m.kasten((b + 0.6 - i * 0.1, tief, 0.15), (x, y - tief / 2 + 0.05, i * 0.15), SANDSTEIN, 0.012, boden=True)
    if vordach:
        m.kasten((b + 1.0, 0.85, 0.05), (x, y - 0.42, oben + 0.95), ZINK, 0.006, dreh=(-8, 0, 0), boden=True)
        for dx in (-1, 1):
            m.rohr([(x + dx * (b / 2 + 0.3), y + 0.0, oben + 0.62), (x + dx * (b / 2 + 0.3), y - 0.78, oben + 0.94)], 0.018, GUSS, 6)


def _mauer(m: Modell, breite: float, hoehe: float, s: Stoff, gesims: float = 4.0, lisenen: bool = True, loecher=()) -> None:
    """Hausmauer vor der Felswand mit Sockel, Gurtgesims, Lisenen an den Seiten, Traufgesims und Regenrinne."""
    _mauerwerk(m, breite, hoehe, s, loecher)
    # Sockel: links und rechts der Türen (Öffnungen, die bis zum Boden reichen)
    a = -breite / 2 - 0.02
    for von, bis in [*sorted((x - b / 2 - 0.02, x + b / 2 + 0.02) for x, z, b, _ in loecher if z < 0.1), (breite / 2 + 0.02, 0.0)]:
        if von - a > 0.01:
            m.kasten((von - a, FRONT + 0.08, 0.85), ((a + von) / 2, -FRONT / 2 - 0.04, 0), SOCKEL, 0.02, boden=True)
            m.kasten((von - a, FRONT + 0.12, 0.08), ((a + von) / 2, -FRONT / 2 - 0.06, 0.85), SANDSTEIN, 0.012, boden=True)
        a = bis
    m.kasten((breite + 0.06, FRONT + 0.14, 0.2), (0, -FRONT / 2 - 0.07, gesims - 0.1), SANDSTEIN, 0.015, boden=True)
    m.kasten((breite + 0.06, FRONT + 0.08, 0.1), (0, -FRONT / 2 - 0.04, gesims - 0.22), s, 0.01, boden=True)
    if lisenen:
        for dx in (-1, 1):
            m.kasten((0.46, 0.12, hoehe - 0.9), (dx * (breite / 2 - 0.23), -FRONT - 0.06, 0.9), s, 0.012, boden=True)
    # Traufe: Zahnfries, Gesims, Rinne
    for i in range(int(breite / 0.36)):
        m.kasten((0.14, 0.12, 0.14), (-breite / 2 + 0.2 + i * 0.36, -FRONT - 0.06, hoehe - 0.55), s, 0.01, boden=True)
    m.kasten((breite + 0.16, FRONT + 0.3, 0.2), (0, -FRONT / 2 - 0.15, hoehe - 0.4), SANDSTEIN, 0.015, boden=True)
    m.kasten((breite + 0.3, FRONT + 0.5, 0.14), (0, -FRONT / 2 - 0.25, hoehe - 0.2), SCHIEFER, 0.01, boden=True)
    m.zylinder(0.08, breite + 0.3, (-(breite + 0.3) / 2, -FRONT - 0.62, hoehe - 0.18), ZINK, 10, dreh=(0, 90, 0))
    rx = breite / 2 - 0.62
    m.rohr([(rx, -FRONT - 0.62, hoehe - 0.18), (rx, -FRONT - 0.3, hoehe - 0.6), (rx, -FRONT - 0.12, hoehe - 0.9),
            (rx, -FRONT - 0.12, 0.45), (rx, -FRONT - 0.32, 0.12)], 0.055, ZINK, 10)
    for z in (1.4, 3.4, 5.6, 7.2):
        if z < hoehe - 1.0:
            m.kasten((0.16, 0.14, 0.04), (rx, -FRONT - 0.05, z), GUSS, 0.004, boden=True)


def _wandlaterne(m: Modell, x: float, z: float) -> None:
    """Kleine Wandlaterne aus Guss an einem Ausleger (leuchtet mit „leucht-laterne“)."""
    y = -FRONT
    m.kasten((0.14, 0.04, 0.24), (x, y - 0.02, z - 0.12), GUSS, 0.006, boden=True)
    m.rohr([(x, y - 0.03, z), (x, y - 0.3, z + 0.08), (x, y - 0.38, z + 0.02)], 0.014, GUSS, 6)
    m.drehteil([(0.0, -0.36), (0.06, -0.36), (0.1, -0.3), (0.1, -0.08), (0.12, -0.06), (0.04, 0.0), (0.0, 0.02)],
               (x, y - 0.38, z), GUSS, 6)
    m.drehteil([(0.0, -0.3), (0.085, -0.3), (0.09, -0.08), (0.0, -0.08)], (x, y - 0.38, z), LATERNE, 6)


# --- Häuser ----------------------------------------------------------------------------------------------------------

@modell
def zechenhaus():
    """Zechenhaus (7,0 m breit, 8,4 m hoch, Ursprung an der Wand Mitte unten, Front nach −y): rotes Ziegelhaus mit
    Sockel, Gurt- und Traufgesims, Haustür mit Oberlicht und Vordach in der Mitte, unten zwei, oben drei Sprossenfenster
    mit grünen Klappläden und Blumenkästen, Hausnummer, Wandlaterne und Fallrohr."""
    m = Modell("zechenhaus")
    _mauer(m, 7.0, 8.4, ZIEGEL_ROT, loecher=[_loch_tuer(0.0, 1.15, 2.35), *((x, 1.25, 1.1, 1.65) for x in (-2.25, 2.25)),
                                             *((x, 4.75, 1.1, 1.75) for x in (-2.25, 0.0, 2.25))])
    _tuer(m, 0.0, 1.15, 2.35, TUERGRUEN)
    for x in (-2.25, 2.25):
        _fenster(m, x, 1.25, 1.1, 1.65, LADENGRUEN)
    for x in (-2.25, 0.0, 2.25):
        _fenster(m, x, 4.75, 1.1, 1.75, LADENGRUEN, kasten=(x != 0.0))
    _verschlag(m, 0.0, 4.75, 1.1, 1.75)
    _kabel(m, -3.3, 1.35, 3.62)
    m.kasten((0.28, 0.02, 0.2), (0.95, -FRONT - 0.33, 2.35), EMAIL, 0.004, boden=True)
    _wandlaterne(m, -1.05, 2.75)
    m.fertig(verdeckung=0.55, wand=0.0, weite=0.6, strahlen=24)


@modell
def zechenhaus_laden():
    """Zechenhaus mit Laden (7,0 × 8,4 m): unten ein breites Schaufenster mit Auslage (leucht-auslage) und gestreifter
    Markise, Ladentür links, darüber eine dunkle Schildleiste (Schrift setzt Godot), oben drei Fenster ohne Läden."""
    m = Modell("zechenhaus_laden")
    _mauer(m, 7.0, 8.4, ZIEGEL_BRAUN, loecher=[_loch_tuer(-1.95, 1.0, 2.3, 1), *((x, 4.75, 1.1, 1.75) for x in (-2.25, 0.0, 2.25))])
    # Ladenfront aus grünem Holz über dem Sockel
    y = -FRONT
    m.kasten((4.55, 0.12, 3.3), (1.025, y - 0.04, 0.0), LADENGRUEN, 0.01, boden=True)
    m.kasten((0.15, 0.12, 3.3), (-2.525, y - 0.04, 0.0), LADENGRUEN, 0.01, boden=True)
    m.kasten((1.2, 0.12, 0.33), (-1.85, y - 0.04, 2.97), LADENGRUEN, 0.01, boden=True)
    m.kasten((3.5, 0.04, 2.0), (1.1, y - 0.11, 0.85), AUSLAGE, 0.0, boden=True)
    for x in (-0.65, 1.1, 2.85):
        m.kasten((0.08, 0.06, 2.0), (x, y - 0.14, 0.85), LADENGRUEN, 0.006, boden=True)
    m.kasten((3.6, 0.1, 0.08), (1.1, y - 0.14, 2.82), LADENGRUEN, 0.006, boden=True)
    m.kasten((3.7, 0.3, 0.1), (1.1, y - 0.2, 0.78), EICHE_DUNKEL, 0.01, boden=True)
    # Auslage: Regalbretter, Gläser, Dosen
    for k, z in enumerate((1.1, 1.65)):
        m.kasten((3.3, 0.3, 0.03), (1.1, y - 0.0, z), EICHE, 0.004, boden=True)
        for i in range(11):
            s = FLASCHE[(i + k) % 3] if i % 3 else LACK_ROT
            m.zylinder(0.06, 0.22 if i % 3 else 0.14, (-0.4 + i * 0.3, y - 0.02, z + 0.03), s, 10)
    _tuer(m, -1.95, 1.0, 2.3, LADENGRUEN, stufen=1, vordach=False)
    m.kasten((5.6, 0.08, 0.62), (0.35, y - 0.12, 3.35), SCHWARZ, 0.01, boden=True)   # Schildleiste
    m.kasten((5.7, 0.12, 0.05), (0.35, y - 0.14, 3.98), MESSING, 0.006, boden=True)
    # Markise: Streifen, schräg nach vorn, mit Volant
    for i in range(14):
        s = MARKISE_ROT if i % 2 == 0 else MARKISE_HELL
        x = 1.1 - 1.82 + i * 0.26 + 0.13
        m.kasten((0.26, 1.3, 0.02), (x, y - 0.68, 3.05), s, 0.0, dreh=(-24, 0, 0))
        m.kasten((0.26, 0.02, 0.22), (x, y - 1.28, 2.6), s, 0.0, boden=True)
    m.zylinder(0.04, 3.7, (1.1 - 1.85, y - 0.08, 3.3), MESSING, 8, dreh=(0, 90, 0))
    for x in (-2.25, 0.0, 2.25):
        _fenster(m, x, 4.75, 1.1, 1.75, bogen=True)
    _verschlag(m, 2.25, 4.75, 1.1, 1.75)
    _kabel(m, -3.3, 2.6, 4.45, 5)
    _wandlaterne(m, -3.0, 2.8)
    m.fertig(verdeckung=0.55, wand=0.0, weite=0.6, strahlen=24)


@modell
def zechenhaus_giebel():
    """Giebelhaus (7,0 m breit, Traufe 8,0 m, Giebel bis 10,2 m): gelber Klinker, Erker im Obergeschoss auf Konsolen,
    unten Tür rechts und zwei Fenster, im Giebel ein Rundfenster mit Schlägel und Eisen."""
    m = Modell("zechenhaus_giebel")
    _mauer(m, 7.0, 8.0, ZIEGEL_GELB, lisenen=False,
           loecher=[_loch_tuer(2.0, 1.1, 2.3), *((x, 1.25, 1.05, 1.6) for x in (-2.3, -0.7))])
    # Giebeldreieck mit Ortgang
    m.platte([(-3.5, 0.0), (3.5, 0.0), (0.0, 2.2)], FRONT, (0, 0, 8.0), ZIEGEL_GELB, dreh=(90, 0, 0), fase=0.01)
    for dx in (-1, 1):
        lang = math.hypot(3.7, 2.3)
        w = math.degrees(math.atan2(2.3, 3.7))
        m.kasten((lang, FRONT + 0.4, 0.18), (dx * 1.8, -FRONT / 2 - 0.2, 9.1), SANDSTEIN, 0.012, dreh=(0, dx * w, 0))
    m.ring(0.42, 0.07, (0, -FRONT - 0.04, 9.0), SANDSTEIN, 24, 8, dreh=(90, 0, 0))
    m.zylinder(0.4, 0.04, (0, -FRONT - 0.03, 9.0), FENSTER, 24, dreh=(90, 0, 0), fase=0.0)
    m.kasten((0.5, 0.04, 0.06), (0, -FRONT - 0.04, 9.0), GUSS, 0.0, dreh=(0, 45, 0))
    m.kasten((0.5, 0.04, 0.06), (0, -FRONT - 0.04, 9.0), GUSS, 0.0, dreh=(0, -45, 0))
    # Erker: Kasten auf Konsolen, drei Fenster, Zinkdach
    ey = -FRONT
    m.kasten((3.0, 0.9, 2.6), (0, ey - 0.45, 4.3), ZIEGEL_GELB, 0.02, boden=True)
    for i, x in enumerate((-1.0, 0.0, 1.0)):
        m.kasten((0.7, 0.04, 1.6), (x, ey - 0.91, 4.85), FENSTER, 0.0, boden=True)
        m.kasten((0.78, 0.06, 0.06), (x, ey - 0.92, 4.82), FENSTERWEISS, 0.004, boden=True)
        m.kasten((0.78, 0.06, 0.06), (x, ey - 0.92, 6.42), FENSTERWEISS, 0.004, boden=True)
        m.kasten((0.04, 0.05, 1.6), (x, ey - 0.93, 4.85), FENSTERWEISS, 0.004, boden=True)
    m.kasten((3.2, 1.05, 0.14), (0, ey - 0.5, 4.16), SANDSTEIN, 0.015, boden=True)
    for x in (-1.2, 0.0, 1.2):
        m.platte([(0.0, 0.0), (0.0, 0.55), (-0.8, 0.55)], 0.2, (x + 0.1, ey, 3.6), SANDSTEIN, dreh=(90, 0, 90))
    m.kasten((3.3, 1.1, 0.12), (0, ey - 0.5, 6.9), ZINK, 0.01, dreh=(6, 0, 0), boden=True)
    _tuer(m, 2.0, 1.1, 2.3, TUERROT)
    for x in (-2.3, -0.7):
        _fenster(m, x, 1.25, 1.05, 1.6, kasten=True)
    _verschlag(m, -2.3, 1.25, 1.05, 1.6)
    _kabel(m, -3.3, 0.6, 3.5)
    m.kasten((0.28, 0.02, 0.2), (2.95, -FRONT - 0.33, 2.2), EMAIL, 0.004, boden=True)
    _wandlaterne(m, 0.85, 2.6)
    m.fertig(verdeckung=0.55, wand=0.0, weite=0.6, strahlen=24)


@modell
def hausdurchfahrt():
    """Haus mit Durchfahrt (7,0 × 8,4 m): unten eine offene Toreinfahrt 4,2 m breit und 3,2 m hoch (für Gänge der
    Kolonie, die Öffnung der Wand bleibt frei), Sandsteinbogen mit Schlussstein, Prellsteine, oben drei Fenster."""
    m = Modell("hausdurchfahrt")
    b, h = 7.0, 8.4
    s = ZIEGEL_ROT
    y = -FRONT / 2
    seite = (b - 4.2) / 2
    _mauerwerk(m, b, h, s, [(0.0, 0.0, 4.2, 3.2), *((x, 4.75, 1.1, 1.75) for x in (-2.25, 0.0, 2.25))])
    for dx in (-1, 1):
        m.kasten((seite + 0.02, FRONT + 0.08, 0.85), (dx * (2.1 + seite / 2), y - 0.04, 0), SOCKEL, 0.02, boden=True)
        m.kasten((0.36, FRONT + 0.2, 3.3), (dx * 2.28, y - 0.1, 0), SANDSTEIN, 0.015, boden=True)
        m.drehteil([(0.0, 0.0), (0.22, 0.0), (0.22, 0.4), (0.12, 0.6), (0.0, 0.62)], (dx * 2.0, -FRONT - 0.2, 0), SANDSTEIN, 10)
    # flacher Bogen aus Sandstein über der Einfahrt
    for i in range(13):
        w = math.radians(-54 + i * 9)
        m.kasten((0.3, FRONT + 0.14, 0.42), (math.sin(w) * 2.6, y - 0.07, 3.0 + math.cos(w) * 0.9 - 0.45), SANDSTEIN, 0.01,
                 dreh=(0, math.degrees(w), 0), boden=True)
    m.kasten((0.46, FRONT + 0.2, 0.62), (0, y - 0.1, 3.3), SANDSTEIN, 0.02, boden=True)
    m.kasten((b + 0.06, FRONT + 0.14, 0.2), (0, y - 0.07, 3.9), SANDSTEIN, 0.015, boden=True)
    for i in range(int(b / 0.36)):
        m.kasten((0.14, 0.12, 0.14), (-b / 2 + 0.2 + i * 0.36, -FRONT - 0.06, h - 0.55), s, 0.01, boden=True)
    m.kasten((b + 0.16, FRONT + 0.3, 0.2), (0, y - 0.15, h - 0.4), SANDSTEIN, 0.015, boden=True)
    m.kasten((b + 0.3, FRONT + 0.5, 0.14), (0, y - 0.25, h - 0.2), SCHIEFER, 0.01, boden=True)
    m.zylinder(0.08, b + 0.3, (-(b + 0.3) / 2, -FRONT - 0.62, h - 0.18), ZINK, 10, dreh=(0, 90, 0))
    for x in (-2.25, 0.0, 2.25):
        _fenster(m, x, 4.75, 1.1, 1.75, LADENGRUEN, kasten=(x == 0.0))
    _verschlag(m, -2.25, 4.75, 1.1, 1.75)
    _kabel(m, -3.3, 3.2, 4.4, 6)
    # Schild über der Einfahrt: Tafel vor dem Schlussstein, die Schrift setzt Godot (Koloniebau._hausschild)
    m.kasten((3.7, 0.05, 0.62), (0, -FRONT - 0.24, 3.45), SCHWARZ, 0.01, boden=True)
    m.kasten((3.8, 0.12, 0.06), (0, -FRONT - 0.23, 4.05), SCHIEFER, 0.01, boden=True)
    m.fertig(verdeckung=0.5, wand=0.0, weite=0.6, strahlen=24)


# --- Straße ----------------------------------------------------------------------------------------------------------

@modell
def gaslaterne():
    """Gaslaterne der Kolonie (4,4 m): gusseiserner Mast mit Sockel und Leitersprosse, Laternenkopf mit sechs Scheiben
    und Haube, die Scheiben leuchten (leucht-laterne)."""
    m = Modell("gaslaterne")
    m.drehteil([(0.0, 0.0), (0.2, 0.0), (0.2, 0.08), (0.16, 0.12), (0.15, 0.5), (0.11, 0.62), (0.1, 0.7), (0.075, 0.74),
                (0.07, 3.6), (0.09, 3.64), (0.09, 3.7), (0.0, 3.7)], (0, 0, 0), GUSS, 16)
    m.kasten((0.5, 0.04, 0.04), (0, 0, 3.4), GUSS, 0.006)
    m.drehteil([(0.0, 0.0), (0.13, 0.0), (0.2, 0.08), (0.24, 0.55), (0.0, 0.55)], (0, 0, 3.72), LATERNE, 6)
    for i in range(6):
        w = math.radians(30 + i * 60)
        m.kasten((0.025, 0.025, 0.58), (math.cos(w) * 0.235, math.sin(w) * 0.235, 3.72), GUSS, 0.004, dreh=(0, 0, 0),
                 boden=True)
    m.drehteil([(0.28, 0.0), (0.32, 0.03), (0.14, 0.22), (0.05, 0.32), (0.06, 0.4), (0.0, 0.44)], (0, 0, 4.27), GUSS, 12)
    m.drehteil([(0.0, 0.0), (0.12, 0.0), (0.13, 0.04), (0.0, 0.06)], (0, 0, 3.68), GUSS, 12)
    m.fertig(verdeckung=0.4, weite=0.4, strahlen=24)


@modell
def trinkhalle():
    """Trinkhalle (Büdchen, 3,2 × 2,6 m, 3,3 m hoch, Vorderseite −y): grünes Holzhäuschen mit großem Verkaufsfenster
    (leucht-auslage), Klappe als Vordach, Regale mit Flaschen und Gläsern, Zeitungsständer, Dachkranz für ein Schild."""
    m = Modell("trinkhalle")
    b, t, h = 3.2, 2.6, 2.9
    m.kasten((b + 0.1, t + 0.1, 0.25), (0, 0, 0), SOCKEL, 0.02, boden=True)
    for dx in (-1, 1):
        m.kasten((0.12, t, h), (dx * (b / 2 - 0.06), 0, 0.25), LADENGRUEN, 0.01, boden=True)
    m.kasten((b, 0.12, h), (0, t / 2 - 0.06, 0.25), LADENGRUEN, 0.01, boden=True)
    m.kasten((b, 0.12, 1.15), (0, -t / 2 + 0.06, 0.25), LADENGRUEN, 0.01, boden=True)
    m.kasten((b, 0.12, 0.5), (0, -t / 2 + 0.06, 0.25 + h - 0.5), LADENGRUEN, 0.01, boden=True)
    for k in range(6):
        m.kasten((b - 0.2, 0.02, 0.025), (0, -t / 2 - 0.005, 0.35 + k * 0.17), TUERGRUEN, 0.0, boden=True)
    m.kasten((b - 0.2, 0.03, h - 1.65), (0, -t / 2 + 0.5, 1.4), AUSLAGE, 0.0, boden=True)
    m.kasten((b + 0.1, 0.55, 0.06), (0, -t / 2 - 0.2, 1.4), EICHE, 0.01, boden=True)   # Theke
    # Regale innen hinter dem Fenster
    for z in (1.6, 2.05, 2.45):
        m.kasten((b - 0.4, 0.28, 0.03), (0, -t / 2 + 0.38, z), EICHE, 0.004, boden=True)
        for i in range(10):
            m.zylinder(0.045, 0.2 if i % 2 else 0.26, (-1.25 + i * 0.28, -t / 2 + 0.36, z + 0.03), FLASCHE[i % 3], 8)
    # Klappe als Vordach, Dachkranz
    m.kasten((b + 0.2, 1.1, 0.05), (0, -t / 2 - 0.5, 0.25 + h - 0.38), LADENGRUEN, 0.006, dreh=(-14, 0, 0))
    for dx in (-1, 1):
        m.rohr([(dx * (b / 2 - 0.1), -t / 2 - 0.02, 0.25 + h - 0.55), (dx * (b / 2 - 0.1), -t / 2 - 0.95, 0.25 + h - 0.45)], 0.015, GUSS, 6)
    m.kasten((b + 0.5, t + 0.5, 0.16), (0, 0, 0.25 + h), ZINK, 0.01, boden=True)
    m.kasten((b + 0.2, 0.1, 0.5), (0, -t / 2 - 0.14, 0.25 + h + 0.12), SCHWARZ, 0.01, boden=True)   # Schild vorn
    # Zeitungsständer links
    m.kasten((0.6, 0.35, 1.1), (-b / 2 - 0.34, -t / 2 + 0.3, 0.0), GUSS, 0.01, boden=True)
    for k in range(3):
        m.kasten((0.5, 0.02, 0.28), (-b / 2 - 0.34, -t / 2 + 0.11, 0.3 + k * 0.3), PLAKAT[(k + 1) % 4], 0.0, dreh=(-12, 0, 0))
    m.fertig(verdeckung=0.6, weite=0.5, strahlen=24)


@modell
def litfass():
    """Litfaßsäule (1,3 m Durchmesser, 3,4 m hoch): Säule mit Plakaten in vier Farben, Ring, Kuppel mit Knauf."""
    m = Modell("litfass")
    m.drehteil([(0.0, 0.0), (0.68, 0.0), (0.68, 0.3), (0.62, 0.34), (0.0, 0.34)], (0, 0, 0), SOCKEL, 24)
    m.zylinder(0.6, 2.6, (0, 0, 0.34), PLAKAT[3], 24, fase=0.0)
    for i in range(8):
        w = i * 45
        s = PLAKAT[i % 3]
        m.drehteil([(0.612, 0.0), (0.612, 0.95 + (i % 2) * 0.4)], (0, 0, 0.6 + (i % 3) * 0.35), s, 4, dreh=(0, 0, w), bogen=40)
    m.drehteil([(0.0, 0.0), (0.7, 0.0), (0.72, 0.08), (0.66, 0.16), (0.5, 0.36), (0.2, 0.5), (0.06, 0.56), (0.0, 0.62)],
               (0, 0, 2.94), LADENGRUEN, 24)
    m.kugel(0.07, (0, 0, 3.62), MESSING, 10)
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=24)


@modell
def parkbank():
    """Parkbank (1,9 m): gusseiserne Wangen, Sitz und Lehne aus Holzlatten, Vorderseite −y."""
    m = Modell("parkbank")
    for x in (-0.8, 0.8):
        m.rohr([(x, -0.25, 0.0), (x, -0.2, 0.42), (x, 0.18, 0.45), (x, 0.24, 0.95)], 0.03, GUSS, 6, glatt=2)
        m.rohr([(x, 0.2, 0.0), (x, 0.16, 0.42)], 0.03, GUSS, 6)
        m.rohr([(x, -0.3, 0.6), (x, -0.25, 0.65), (x, 0.1, 0.65)], 0.02, GUSS, 6)
    for k in range(4):
        m.kasten((1.9, 0.09, 0.035), (0, -0.2 + k * 0.11, 0.44 + k * 0.005), BAHNHOLZ, 0.008)
    for k in range(3):
        m.kasten((1.9, 0.035, 0.09), (0, 0.2 + k * 0.012, 0.6 + k * 0.13), BAHNHOLZ, 0.008, dreh=(-14, 0, 0))
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=24)


@modell
def marktstand():
    """Marktstand (2,8 × 1,6 m): Holztisch mit Kisten voller Ware, vier Pfosten und ein gestreiftes Dach."""
    m = Modell("marktstand")
    m.kasten((2.8, 1.2, 0.08), (0, 0, 0.86), EICHE, 0.01, boden=True)
    m.kasten((2.7, 1.1, 0.05), (0, 0, 0.25), EICHE_DUNKEL, 0.006, boden=True)
    for dx in (-1.35, 1.35):
        for dy in (-0.55, 0.55):
            m.kasten((0.08, 0.08, 2.5 if dy > 0 else 2.2), (dx, dy, 0), EICHE_DUNKEL, 0.008, boden=True)
    for i in range(10):
        s = MARKISE_ROT if i % 2 == 0 else MARKISE_HELL
        m.kasten((0.3, 1.5, 0.02), (-1.35 + 0.15 + i * 0.3, -0.05, 2.35), s, 0.0, dreh=(-11, 0, 0))
    for i in range(4):
        x = -1.0 + i * 0.66
        m.kasten((0.55, 0.42, 0.18), (x, -0.25, 0.94), HOLZ_KISTE, 0.01, boden=True)
        for k in range(6):
            m.kugel(0.07, (x - 0.18 + (k % 3) * 0.18, -0.33 + (k // 3) * 0.16, 1.14),
                    [LACK_ROT, LACK_GELB, LACK_GRUEN, LACK_ORANGE][i], 8)
    m.fertig(verdeckung=0.55, weite=0.45, strahlen=24)


# --- Kapelle ---------------------------------------------------------------------------------------------------------

def _spitzfenster(m: Modell, x: float, y: float, z: float, b: float, h: float, glas: Stoff, dreh: float = 0.0) -> None:
    """Spitzbogenfenster mit Buntglas, nach −y (dreh dreht um z um den Punkt (x, y))."""
    pkt = [(-b / 2, 0.0), (b / 2, 0.0), (b / 2, h - b * 0.6), (b * 0.25, h - b * 0.15), (0.0, h), (-b * 0.25, h - b * 0.15),
           (-b / 2, h - b * 0.6)]
    m.platte(pkt, 0.03, (x, y, z), glas, dreh=(90, 0, dreh), fase=0.0)
    gross = [(px * 1.25, py * 1.08 - 0.08) for px, py in pkt]
    m.platte(gross, 0.08, (x, y - 0.01, z), SANDSTEIN, dreh=(90, 0, dreh), fase=0.006)


@modell
def kapelle():
    """Barbara-Kapelle (Grundfläche 6,4 × 10,0 m, Ursprung Mitte unten, Portal nach −y): Backsteinkapelle mit Strebepfeilern,
    je Seite drei Spitzbogenfenster mit Buntglas, Schieferdach, Portal mit Holztür unter dem Bogen, Dachreiter mit
    Glocke und Schlägel und Eisen auf der Spitze, Fensterrose über dem Portal."""
    m = Modell("kapelle")
    b, t, h = 6.4, 10.0, 5.2
    m.kasten((b + 0.3, t + 0.3, 0.5), (0, 0, 0), SOCKEL, 0.02, boden=True)
    m.kasten((b, t, h), (0, 0, 0.5), ZIEGEL_ROT, 0.02, boden=True)
    # Satteldach
    for dx in (-1, 1):
        m.kasten((math.hypot(b / 2 + 0.5, 2.6), t + 0.6, 0.18), (dx * (b / 4 + 0.2), 0, 0.5 + h + 1.25), SCHIEFER, 0.01,
                 dreh=(0, dx * math.degrees(math.atan2(2.6, b / 2 + 0.5)), 0))
    m.kasten((0.2, t + 0.7, 0.2), (0, 0, 0.5 + h + 2.55), ZINK, 0.01)
    for sy in (-1, 1):
        m.platte([(-b / 2, 0.0), (b / 2, 0.0), (0.0, 2.6)], 0.3, (0, sy * (t / 2) + (0.0 if sy > 0 else 0.3), 0.5 + h),
                 ZIEGEL_ROT, dreh=(90, 0, 0), fase=0.01)
    # Strebepfeiler und Fenster an den Langseiten
    for sx in (-1, 1):
        for i in range(4):
            yy = -t / 2 + 0.6 + i * (t - 1.2) / 3
            m.kasten((0.5, 0.6, h - 0.6), (sx * (b / 2 + 0.25), yy, 0.5), ZIEGEL_ROT, 0.02, boden=True)
            m.kasten((0.56, 0.66, 0.12), (sx * (b / 2 + 0.25), yy, 0.5 + h - 0.6), SANDSTEIN, 0.01, boden=True)
        for i in range(3):
            yy = -t / 2 + 0.6 + (i + 0.5) * (t - 1.2) / 3
            _spitzfenster(m, sx * (b / 2 + 0.02), yy, 1.7, 1.1, 3.0, BUNTGLAS[i], dreh=sx * -90)
    # Portal mit Bogen, Tür, Rose
    y0 = -t / 2
    _spitzfenster(m, 0, y0 - 0.02, 0.5, 2.2, 3.4, SCHWARZ)
    m.kasten((1.7, 0.08, 2.5), (0, y0 - 0.06, 0.5), EICHE_DUNKEL, 0.01, boden=True)
    for k in range(5):
        m.kasten((1.7, 0.02, 0.04), (0, y0 - 0.11, 0.8 + k * 0.45), GUSS, 0.0, boden=True)
    m.kugel(0.05, (0.3, y0 - 0.13, 1.6), MESSING, 8)
    m.kugel(0.05, (-0.3, y0 - 0.13, 1.6), MESSING, 8)
    for i in range(3):
        m.kasten((2.8 - i * 0.3, 0.45, 0.17), (0, y0 - 0.45 - (2 - i) * 0.0 + 0.2 - (2 - i) * 0.35, i * 0.17), SANDSTEIN, 0.01, boden=True)
    m.ring(0.75, 0.1, (0, y0 - 0.05, 0.5 + h + 0.9), SANDSTEIN, 32, 8, dreh=(90, 0, 0))
    m.zylinder(0.72, 0.04, (0, y0 + 0.04, 0.5 + h + 0.9), BUNTGLAS[1], 24, dreh=(90, 0, 0), fase=0.0)
    for i in range(8):
        m.kasten((1.4, 0.05, 0.05), (0, y0 - 0.06, 0.5 + h + 0.9), SANDSTEIN, 0.0, dreh=(0, i * 22.5, 0))
    # Dachreiter mit Glocke
    zr = 0.5 + h + 2.0
    m.kasten((1.3, 1.3, 1.2), (0, -t / 2 + 2.0, zr), ZINK, 0.02, boden=True)
    for dx in (-1, 1):
        for dy in (-1, 1):
            m.kasten((0.14, 0.14, 1.2), (dx * 0.55, -t / 2 + 2.0 + dy * 0.55, zr + 1.2), GUSS, 0.01, boden=True)
    m.drehteil([(0.0, -0.5), (0.3, -0.5), (0.28, -0.4), (0.2, -0.08), (0.15, 0.0), (0.0, 0.02)], (0, -t / 2 + 2.0, zr + 2.2), MESSING, 16)
    m.drehteil([(0.95, 0.0), (0.0, 1.6)], (0, -t / 2 + 2.0, zr + 2.4), SCHIEFER, 4, dreh=(0, 0, 45))
    # Schlägel und Eisen auf der Spitze
    zs = zr + 4.0
    m.kasten((0.06, 0.06, 0.6), (0, -t / 2 + 2.0, zs), GUSS, 0.006, boden=True)
    for w in (35, -35):
        m.kasten((0.05, 0.05, 0.75), (0, -t / 2 + 2.0, zs + 0.55), MESSING, 0.006, dreh=(0, w, 0))
        m.kasten((0.24, 0.1, 0.1), (math.sin(math.radians(w)) * 0.32, -t / 2 + 2.0, zs + 0.55 + math.cos(math.radians(w)) * 0.32),
                 MESSING, 0.01, dreh=(0, w, 0))
    m.fertig(verdeckung=0.5, weite=0.8, strahlen=24)


@modell
def barbara():
    """Heilige Barbara auf dem Sockel neben dem Portal (1,9 m): Figur mit Mantel, Krone und Turm im Arm, davor eine
    Bank mit Grubenlampen und Kerzen (leucht-laterne)."""
    m = Modell("barbara")
    m.kasten((0.8, 0.8, 0.9), (0, 0, 0), SANDSTEIN, 0.02, boden=True)
    m.kasten((0.9, 0.9, 0.1), (0, 0, 0.9), SANDSTEIN, 0.015, boden=True)
    # Gewand: Rock mit Faltenwurf, Gürtel, Schultern unter dem Mantel
    m.drehteil([(0.0, 0.0), (0.27, 0.0), (0.24, 0.12), (0.2, 0.5), (0.15, 0.8), (0.14, 0.86), (0.17, 1.02), (0.15, 1.14), (0.06, 1.2),
                (0.0, 1.2)], (0, 0, 1.0), FIGUR, 20)
    for i in range(15):
        w = math.radians(i * 24 + (i % 3) * 5)
        cx, cy = math.sin(w), -math.cos(w)
        weit = 1.0 + 0.12 * (i % 2)
        m.rohr([(cx * 0.265 * weit, cy * 0.265 * weit, 1.0), (cx * 0.225, cy * 0.225, 1.25), (cx * 0.185, cy * 0.185, 1.55),
                (cx * 0.135, cy * 0.135, 1.83)], 0.034 - 0.006 * (i % 3), FIGUR, 6, glatt=1)
    m.ring(0.146, 0.016, (0, 0, 1.85), GOLD, 20, 6)
    m.polster((0.44, 0.24, 0.2), (0, 0.02, 2.0), FIGUR, 2.6, 6)
    # Mantel hinten, von den Schultern bis zum Saum
    for i in range(9):
        w = math.radians(100 + i * 20)
        cx, cy = math.sin(w), -math.cos(w)
        m.rohr([(cx * 0.32, cy * 0.31, 1.0), (cx * 0.27, cy * 0.26, 1.4), (cx * 0.22, cy * 0.18, 1.85), (cx * 0.15, cy * 0.11, 2.14)],
               0.05, FIGUR, 6, glatt=1)
    # Kopf leicht gesenkt unter dem Schleier, das Gesicht liegt im Schatten
    m.polster((0.15, 0.17, 0.22), (0, -0.045, 2.2), FIGUR, 2.2, 6, dreh=(14, 0, 0))
    m.polster((0.035, 0.05, 0.07), (0, -0.135, 2.27), FIGUR, 2.2, 3, dreh=(14, 0, 0))
    m.drehteil([(0.17, -0.12), (0.135, 0.0), (0.125, 0.14), (0.1, 0.22), (0.05, 0.265), (0.0, 0.27)], (0, 0.0, 2.2), FIGUR, 18,
               dreh=(10, 0, 125), bogen=290.0)
    m.drehteil([(0.085, 0.0), (0.1, 0.07)], (0, 0.03, 2.42), GOLD, 10, dreh=(10, 0, 0))
    for i in range(5):
        w = math.radians(i * 72)
        m.kasten((0.025, 0.012, 0.06), (math.sin(w) * 0.1, 0.02 - math.cos(w) * 0.1, 2.47), GOLD, 0.004, boden=True, dreh=(0, 0, math.degrees(w)))
    # Arme halten den Turm vor der Brust
    m.rohr([(0.2, 0.0, 2.08), (0.25, -0.08, 1.86), (0.2, -0.22, 1.76), (0.1, -0.27, 1.8)], 0.05, FIGUR, 8, glatt=2)
    m.rohr([(-0.2, 0.0, 2.08), (-0.25, -0.08, 1.88), (-0.14, -0.22, 1.86), (0.0, -0.26, 1.9)], 0.048, FIGUR, 8, glatt=2)
    m.zylinder(0.075, 0.34, (0.05, -0.235, 1.76), SANDSTEIN, 10, fase=0.004)
    m.zylinder(0.095, 0.05, (0.05, -0.235, 2.08), SANDSTEIN, 10, fase=0.004)
    for i in range(5):
        w = math.radians(i * 72)
        m.kasten((0.034, 0.03, 0.04), (0.05 + math.sin(w) * 0.075, -0.235 - math.cos(w) * 0.075, 2.13), SANDSTEIN, 0.003, boden=True, dreh=(0, 0, math.degrees(w)))
    for z in (1.85, 1.98):
        m.kasten((0.025, 0.02, 0.06), (0.05, -0.309, z), SCHWARZ, 0.002, boden=True)
    for i in range(5):
        x = -0.32 + i * 0.16
        m.zylinder(0.03, 0.08 + (i % 3) * 0.06, (x, -0.42, 0.9), PAPIER, 8)
        m.kugel(0.018, (x, -0.42, 0.98 + (i % 3) * 0.06 + 0.02), LATERNE, 6)
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=24)


# --- Zeichen von Schacht 09 ----------------------------------------------------------------------------------------

@modell
def zeichen09():
    """Zeichen von Schacht 09 (2,4 m Durchmesser, an der Wand, nach −y): Ring aus Neonröhre (leucht-neon), darin die
    Ziffern 0 und 9 als Röhren, gekreuzte Schlägel und Eisen in Glut (leucht-glut) dahinter, Halter und Trafo."""
    m = Modell("zeichen09")
    y = -0.18
    m.zylinder(1.28, 0.07, (0, 0.0, 1.3), SCHWARZ, 48, dreh=(90, 0, 0))
    m.ring(1.28, 0.03, (0, -0.07, 1.3), GUSS, 48, 6, dreh=(90, 0, 0))
    m.ring(1.15, 0.035, (0, y, 1.3), NEON, 64, 8, dreh=(90, 0, 0))
    m.ring(1.02, 0.02, (0, y, 1.3), GLUT, 64, 6, dreh=(90, 0, 0))
    # Ziffer 0
    pkt = [(-0.42 + math.sin(math.radians(a)) * 0.24, y, 1.3 + math.cos(math.radians(a)) * 0.42) for a in range(0, 361, 20)]
    m.rohr(pkt, 0.04, NEON, 8)
    # Ziffer 9: Kopf als Ring, Stiel nach unten mit Bogen
    kopf = [(0.42 + math.sin(math.radians(a)) * 0.22, y, 1.48 + math.cos(math.radians(a)) * 0.22) for a in range(0, 361, 24)]
    m.rohr(kopf, 0.04, NEON, 8)
    m.rohr([(0.64, y, 1.48), (0.64, y, 1.1), (0.58, y, 0.94), (0.44, y, 0.88), (0.28, y, 0.94)], 0.04, NEON, 8, glatt=2)
    # Schlägel und Eisen gekreuzt hinter den Ziffern
    for w, kopfx in ((40, 1), (-40, -1)):
        r = math.radians(w)
        m.kasten((0.05, 0.04, 1.6), (0, y + 0.08, 1.3), GLUT, 0.006, dreh=(0, w, 0))
        m.kasten((0.34, 0.06, 0.13), (math.sin(r) * 0.72, y + 0.08, 1.3 + math.cos(r) * 0.72), GLUT, 0.01, dreh=(0, w, 0))
    for dx in (-1, 1):
        m.kasten((0.06, 0.16, 0.06), (dx * 1.15, -0.1, 1.3), GUSS, 0.006)
        m.kasten((0.06, 0.16, 0.06), (0, -0.1, 1.3 + dx * 1.15), GUSS, 0.006)
    m.kasten((0.3, 0.14, 0.22), (0.95, -0.1, 0.25), GUSS, 0.01, boden=True)
    m.fertig(verdeckung=0.3, wand=0.0, weite=0.3, strahlen=16)


# --- Kneipe ----------------------------------------------------------------------------------------------------------

@modell
def kneipentheke():
    """Theke der Kneipe „Zum Förderkorb“ (5,0 m, Vorderseite −y): Eichentheke mit Messingstange, Zapfhähne mit Tropfblech,
    dahinter (+y) ein Buffet mit Spiegel, Flaschenregal und Schnapsgläsern. Ursprung Mitte unten an der Thekenfront."""
    m = Modell("kneipentheke")
    lang = 5.0
    m.kasten((lang, 0.7, 1.06), (0, 0.35, 0), EICHE_DUNKEL, 0.02, boden=True)
    for i in range(6):
        m.kasten((0.7, 0.03, 0.7), (-lang / 2 + 0.45 + i * 0.82, -0.01, 0.2), EICHE, 0.012, boden=True)
    m.kasten((lang + 0.16, 0.82, 0.06), (0, 0.33, 1.06), EICHE, 0.012, boden=True)
    m.zylinder(0.025, lang, (-lang / 2, -0.18, 0.18), MESSING, 10, dreh=(0, 90, 0))
    for x in (-1.6, 0.0, 1.6):
        m.kasten((0.05, 0.12, 0.04), (x, -0.12, 0.16), MESSING, 0.004, boden=True)
    # Zapfanlage
    m.kasten((1.3, 0.24, 0.05), (0.6, 0.35, 1.12), STAHL_HELL, 0.004, boden=True)
    for i in range(3):
        x = 0.2 + i * 0.4
        m.zylinder(0.035, 0.36, (x, 0.42, 1.12), MESSING, 10)
        m.rohr([(x, 0.42, 1.46), (x, 0.3, 1.46), (x, 0.28, 1.4)], 0.018, MESSING, 6)
        m.kasten((0.03, 0.03, 0.16), (x, 0.44, 1.5), EICHE_DUNKEL, 0.006, boden=True)
    # Buffet hinten
    yb = 1.4
    m.kasten((lang, 0.55, 0.95), (0, yb + 0.28, 0), EICHE_DUNKEL, 0.015, boden=True)
    m.kasten((lang, 0.2, 2.2), (0, yb + 0.5, 0.95), EICHE_DUNKEL, 0.015, boden=True)
    m.kasten((lang - 1.6, 0.02, 1.2), (0, yb + 0.39, 1.35), CHROM, 0.0, boden=True)
    for z in (1.15, 1.6, 2.05, 2.5):
        m.kasten((lang - 0.1, 0.28, 0.03), (0, yb + 0.26, z), EICHE, 0.004, boden=True)
        for i in range(18):
            x = -lang / 2 + 0.25 + i * 0.27
            hoch = 0.28 if i % 3 else 0.2
            m.zylinder(0.04, hoch, (x, yb + 0.24, z + 0.03), FLASCHE[(i + int(z * 3)) % 3], 8)
    m.kasten((lang + 0.2, 0.62, 0.12), (0, yb + 0.3, 3.15), EICHE, 0.015, boden=True)
    m.fertig(verdeckung=0.55, weite=0.5, strahlen=24)


@modell
def kegelbahn():
    """Kegelbahn (13,0 m lang, 1,6 m breit, läuft nach +x): Bahn aus hellem Holz mit Rinnen, Anlaufbrett, am Ende der
    Kegelstand mit Fangpolster und Kugelrücklauf an der Seite, Anzeigetafel über dem Kegelstand."""
    m = Modell("kegelbahn")
    lang = 13.0
    m.kasten((lang, 1.6, 0.08), (lang / 2, 0, 0), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((lang - 1.6, 0.36, 0.02), (lang / 2 - 0.2, 0, 0.08), BAHNHOLZ, 0.002, boden=True)
    for sy in (-1, 1):
        m.kasten((lang - 1.6, 0.18, 0.03), (lang / 2 - 0.2, sy * 0.36, 0.04), SCHWARZ, 0.0, boden=True)
        m.kasten((lang, 0.08, 0.32), (lang / 2, sy * 0.76, 0), EICHE, 0.01, boden=True)
    m.kasten((1.2, 1.4, 0.1), (0.6, 0, 0.0), BAHNHOLZ, 0.01, boden=True)
    # Kegelstand: Raute mit neun Punkten, Fangpolster, Rückwand
    m.kasten((1.6, 1.5, 0.1), (lang - 0.8, 0, 0.0), EICHE, 0.01, boden=True)
    m.kasten((0.3, 1.5, 1.4), (lang + 0.15, 0, 0.0), SAMT_DUNKEL, 0.03, boden=True)
    m.kasten((1.8, 1.6, 0.1), (lang - 0.8, 0, 1.9), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((1.4, 0.06, 0.55), (lang - 0.6, -0.78, 2.0), SCHWARZ, 0.01, boden=True)
    # Kugelrücklauf
    m.rohr([(lang - 0.3, 0.95, 0.4), (lang * 0.6, 0.95, 0.3), (1.0, 0.95, 0.55), (0.6, 0.95, 0.6)], 0.09, EICHE, 10)
    for i in range(3):
        m.kugel(0.08, (0.9 - i * 0.18, 0.95, 0.72), [LACK_ROT, SCHWARZ, LACK_BLAU][i], 12)
    m.fertig(verdeckung=0.5, weite=0.5, strahlen=24)


@modell
def kegel():
    """Ein Kegel (0,4 m) aus lackiertem Holz mit rotem Ring (beweglich, ohne Kollision aufgestellt)."""
    m = Modell("kegel")
    m.drehteil([(0.0, 0.0), (0.05, 0.0), (0.06, 0.06), (0.07, 0.15), (0.05, 0.25), (0.03, 0.3), (0.035, 0.35), (0.025, 0.39),
                (0.0, 0.4)], (0, 0, 0), KEGEL, 14)
    m.drehteil([(0.052, 0.0), (0.05, 0.03)], (0, 0, 0.24), LACK_ROT, 14)
    m.fertig(verdeckung=0.0)


# --- Lichtspiele -----------------------------------------------------------------------------------------------------

@modell
def kinosessel():
    """Sitzreihe der Glückauf-Lichtspiele (6 Klappsitze, 3,3 m, Vorderseite −y): roter Samt, Holzlehnen, Messingnummern."""
    m = Modell("kinosessel")
    for i in range(6):
        x = -1.375 + i * 0.55
        m.polster((0.48, 0.48, 0.12), (x, -0.08, 0.42), SAMT, 4.0, 6)
        m.polster((0.48, 0.1, 0.62), (x, 0.2, 0.5), SAMT, 4.0, 6, dreh=(-8, 0, 0))
        m.kasten((0.5, 0.04, 0.68), (x, 0.27, 0.45), EICHE_DUNKEL, 0.01, dreh=(-8, 0, 0), boden=True)
        m.kasten((0.03, 0.02, 0.03), (x, 0.3, 1.0), MESSING, 0.002, boden=True)
    for i in range(7):
        x = -1.65 + i * 0.55
        m.kasten((0.06, 0.55, 0.6), (x, 0.02, 0.0), GUSS, 0.01, boden=True)
        m.kasten((0.08, 0.5, 0.05), (x, 0.02, 0.6), EICHE, 0.01, boden=True)
    m.fertig(verdeckung=0.55, weite=0.4, strahlen=24)


@modell
def kinobuehne():
    """Bühne mit Leinwandrahmen der Lichtspiele (11,0 m breit, 5,6 m hoch, Vorderseite −y, an der Wand): Bühne aus Holz
    mit Rampe, roter Vorhang zu beiden Seiten in Falten, Lambrequin oben, goldene Leisten. Die Leinwand selbst (mit
    Film) setzt Godot in die Öffnung von 8,0 × 3,6 m (Unterkante 1,1 m)."""
    m = Modell("kinobuehne")
    b = 11.0
    m.kasten((b, 1.8, 0.9), (0, -0.9, 0), EICHE_DUNKEL, 0.02, boden=True)
    m.kasten((b + 0.1, 0.1, 0.12), (0, -1.82, 0.84), GOLD, 0.01, boden=True)
    for i in range(18):
        m.kasten((0.5, 0.04, 0.3), (-b / 2 + 0.3 + i * 0.6, -1.81, 0.3), SAMT_DUNKEL, 0.004, boden=True)
    m.kasten((8.4, 0.12, 3.9), (0, -0.06, 0.95), SCHWARZ, 0.0, boden=True)
    for dx in (-1, 1):
        for k in range(9):
            x = dx * (4.2 + k * 0.17)
            m.zylinder(0.11, 4.6, (x, -0.35 - (k % 2) * 0.08, 0.9), SAMT if k % 2 else SAMT_DUNKEL, 8, fase=0.0)
    m.kasten((b, 0.3, 0.9), (0, -0.3, 4.7), SAMT, 0.03, boden=True)
    for i in range(11):
        m.zylinder(0.32, 0.06, (-b / 2 + 0.5 + i * 1.0, -0.46, 4.62), SAMT_DUNKEL, 12, dreh=(90, 0, 0), fase=0.0)
    m.kasten((b + 0.1, 0.12, 0.1), (0, -0.48, 5.6), GOLD, 0.01, boden=True)
    m.kasten((b + 0.1, 0.12, 0.08), (0, -0.48, 4.66), GOLD, 0.01, boden=True)
    m.fertig(verdeckung=0.5, wand=0.0, weite=0.6, strahlen=24)


@modell
def projektor():
    """Filmprojektor im Vorführraum (1,4 m hoch, Objektiv nach −y): Standfuß, Gehäuse mit Lampenhaus, zwei Spulen."""
    m = Modell("projektor")
    m.kasten((0.6, 0.6, 0.06), (0, 0, 0), GUSS, 0.01, boden=True)
    m.zylinder(0.07, 0.8, (0, 0, 0.06), GUSS, 10)
    m.kasten((0.4, 0.75, 0.42), (0, -0.05, 0.85), LACK_GRAU, 0.02, boden=True)
    m.zylinder(0.16, 0.36, (0, 0.38, 1.0), LACK_GRAU, 16, dreh=(90, 0, 0))
    m.zylinder(0.07, 0.25, (0, -0.42, 1.06), STAHL_DUNKEL, 14, dreh=(90, 0, 0))
    m.zylinder(0.055, 0.02, (0, -0.68, 1.06), LATERNE, 14, dreh=(90, 0, 0), fase=0.0)
    for dy, dz in ((-0.2, 1.62), (0.25, 1.62)):
        m.zylinder(0.3, 0.05, (0.0, dy, dz), STAHL, 24, dreh=(0, 90, 0))
        m.zylinder(0.05, 0.08, (-0.01, dy, dz), SCHWARZ, 10, dreh=(0, 90, 0))
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=24)


# --- Hinterhof -------------------------------------------------------------------------------------------------------

@modell
def taubenschlag():
    """Taubenschlag der Bergleute (2,4 × 1,8 m auf Stelzen, 4,6 m hoch, Vorderseite −y): Holzhaus mit Flugbrett,
    Einflugklappen, Pultdach aus Teerpappe, Leiter, oben die Uhr für den Taubensport."""
    m = Modell("taubenschlag")
    for dx in (-1.0, 1.0):
        for dy in (-0.7, 0.7):
            m.kasten((0.12, 0.12, 2.4), (dx, dy, 0), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((2.5, 1.9, 0.1), (0, 0, 2.4), EICHE, 0.01, boden=True)
    m.kasten((2.4, 1.8, 1.6), (0, 0, 2.5), LACK_CREME, 0.015, boden=True)
    for i in range(12):
        m.kasten((0.02, 0.02, 1.6), (-1.1 + i * 0.2, -0.91, 2.5), EICHE_DUNKEL, 0.0, boden=True)
    m.kasten((2.6, 0.6, 0.05), (0, -1.15, 3.0), EICHE, 0.006, boden=True)
    for x in (-0.7, 0.0, 0.7):
        m.kasten((0.4, 0.04, 0.32), (x, -0.92, 3.05), SCHWARZ, 0.0, boden=True)
        m.kasten((0.42, 0.04, 0.05), (x, -0.93, 3.38), GUSS, 0.0, boden=True)
    m.kasten((2.8, 2.3, 0.08), (0, -0.05, 4.2), SCHIEFER, 0.01, dreh=(-9, 0, 0), boden=True)
    for k in range(9):
        m.kasten((0.5, 0.05, 0.05), (1.45, -1.1, 0.25 + k * 0.3), GUSS, 0.004)
    for dx in (1.25, 1.65):
        m.kasten((0.05, 0.05, 2.9), (dx, -1.1, 0), GUSS, 0.004, boden=True)
    for i in range(5):
        m.kugel(0.07, (-0.9 + i * 0.4, -1.25, 3.11), LACK_GRAU, 8)
    m.fertig(verdeckung=0.55, weite=0.5, strahlen=24)


@modell
def waschkessel():
    """Waschkessel im Hinterhof (gemauerter Herd mit Kupferkessel und Ofenrohr, 1,2 m)."""
    m = Modell("waschkessel")
    m.kasten((1.1, 1.1, 0.85), (0, 0, 0), ZIEGEL_ROT, 0.02, boden=True)
    m.kasten((0.4, 0.04, 0.3), (0, -0.56, 0.15), GUSS, 0.004, boden=True)
    m.drehteil([(0.0, 0.0), (0.44, 0.0), (0.46, 0.3), (0.44, 0.34), (0.0, 0.34)], (0, 0, 0.85), MESSING, 20)
    m.drehteil([(0.0, 0.0), (0.46, 0.0), (0.4, 0.06), (0.06, 0.12), (0.0, 0.16)], (0, 0, 1.19), MESSING, 20)
    m.rohr([(0.35, 0.35, 0.8), (0.35, 0.35, 2.6)], 0.07, GUSS, 10)
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=24)


# --- Schichtwechsel in Bajos Börse -------------------------------------------------------------------------------------

KARTENLICHT = Stoff("leucht-karte", (1.0, 0.74, 0.4), 0.3, 0.0, 1.4, eigen=True)
TAFELGRUEN = Stoff("farbe-tafelgruen", (0.08, 0.13, 0.1), 0.95)


@modell
def schichttafel():
    """Bajos Schichttafel (2,8 × 3,1 m, frei stehend): Gestell aus Grubenholz mit Messingbeschlägen, oben das Schild für
    den Akt, darunter drei Kartenfächer mit eigener Lampe (Umbaukarten), rechts die Schichtglocke am Galgen."""
    m = Modell("schichttafel")
    for dx in (-1.35, 1.35):
        m.kasten((0.16, 0.5, 0.1), (dx, 0, 0), EICHE_DUNKEL, 0.01, boden=True)
        m.kasten((0.14, 0.14, 3.0), (dx, 0, 0.1), EICHE, 0.012, boden=True)
        m.kasten((0.18, 0.18, 0.06), (dx, 0, 3.1), MESSING, 0.006, boden=True)
    m.kasten((2.84, 0.12, 0.14), (0, 0, 0.7), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((2.6, 0.08, 2.05), (0, 0.02, 0.84), TAFELGRUEN, 0.01, boden=True)
    m.kasten((2.84, 0.14, 0.12), (0, 0, 2.9), EICHE_DUNKEL, 0.01, boden=True)
    # Schild für den Akt
    m.kasten((2.2, 0.06, 0.42), (0, -0.05, 2.4), SCHWARZ, 0.006, boden=True)
    for x in (-1.12, 1.12):
        m.kasten((0.04, 0.08, 0.46), (x, -0.06, 2.38), MESSING, 0.003, boden=True)
    # drei Kartenfächer mit Rahmen, Leuchtfläche und Schirmlampe darüber
    for x in (-0.82, 0.0, 0.82):
        m.kasten((0.66, 0.05, 1.12), (x, -0.04, 1.06), MESSING, 0.004, boden=True)
        m.kasten((0.58, 0.04, 1.04), (x, -0.06, 1.1), KARTENLICHT, 0.002, boden=True)
        m.rohr([(x, 0.0, 2.32), (x, -0.22, 2.32), (x, -0.32, 2.22)], 0.012, MESSING, 8)
        m.drehteil([(0.0, 0.0), (0.09, 0.0), (0.03, 0.08), (0.0, 0.08)], (x, -0.32, 2.14), LACK_GRUEN, 14)
    # Schichtglocke am Galgen rechts
    m.rohr([(1.35, 0.0, 3.1), (1.35, 0.0, 3.3), (1.85, 0.0, 3.3)], 0.03, GUSS, 10)
    m.drehteil([(0.0, 0.0), (0.2, 0.0), (0.17, 0.06), (0.1, 0.28), (0.04, 0.34), (0.0, 0.34)], (1.85, 0.0, 2.86), MESSING, 20)
    m.kugel(0.04, (1.85, 0.0, 2.84), GUSS, 8)
    m.fertig(verdeckung=0.55, weite=0.5, strahlen=24)


SCHMELZGLUT = Stoff("leucht-schmelzglut", (1.0, 0.42, 0.1), 0.3, 0.0, 2.6, eigen=True)


@modell
def umschmelze():
    """Bajos Umschmelze (2,6 m breit, frei stehend, Front −y): gemauerte Esse mit glühendem Tiegel unter einer Haube aus
    Kupfer, Abzugsrohr nach oben, links ein Blasebalg, rechts das Gestell mit drei Haken für die Waffen zur Wahl."""
    m = Modell("umschmelze")
    m.kasten((1.3, 1.1, 0.9), (-0.45, 0, 0), ZIEGEL_BRAUN, 0.02, boden=True)
    m.kasten((1.4, 1.2, 0.08), (-0.45, 0, 0.9), GUSS, 0.01, boden=True)
    m.kasten((0.9, 0.7, 0.06), (-0.45, -0.05, 0.98), SCHMELZGLUT, 0.01, boden=True)
    m.drehteil([(0.0, 0.0), (0.26, 0.0), (0.32, 0.36), (0.34, 0.4), (0.0, 0.4)], (-0.45, -0.05, 1.0), GUSS, 20)
    m.zylinder(0.27, 0.02, (-0.45, -0.05, 1.38), SCHMELZGLUT, 20)
    for dx, dy in ((-0.7, -0.3), (-0.2, -0.3), (-0.45, 0.3)):
        m.rohr([(dx, dy, 0.98), (-0.45, -0.05, 1.36)], 0.015, GUSS, 6)
    m.drehteil([(0.0, 0.0), (0.7, 0.0), (0.66, 0.06), (0.2, 0.62), (0.16, 0.7), (0.0, 0.7)], (-0.45, 0.0, 1.9), MESSING, 24)
    m.rohr([(-0.45, 0.0, 2.55), (-0.45, 0.0, 3.6)], 0.14, GUSS, 14)
    for dx in (-1.0, 0.1):
        m.kasten((0.08, 0.08, 1.0), (dx, -0.5, 0.9), GUSS, 0.004, boden=True)
    # Blasebalg links
    m.kasten((0.5, 0.3, 0.06), (-1.3, -0.2, 0.55), EICHE_DUNKEL, 0.01, dreh=(0, 12, 0), boden=True)
    m.kasten((0.46, 0.28, 0.16), (-1.3, -0.2, 0.62), LEDER, 0.02, boden=True)
    m.rohr([(-1.05, -0.2, 0.7), (-0.9, -0.2, 0.75)], 0.03, MESSING, 8)
    # Waffengestell rechts
    for dx in (0.45, 1.25):
        m.kasten((0.1, 0.1, 2.0), (dx, 0.1, 0), EICHE_DUNKEL, 0.01, boden=True)
    for z in (0.75, 1.3, 1.85):
        m.kasten((0.9, 0.08, 0.06), (0.85, 0.06, z), EICHE, 0.006, boden=True)
        for dx in (0.6, 1.1):
            m.rohr([(dx, 0.02, z + 0.03), (dx, -0.12, z + 0.08)], 0.012, MESSING, 6)
    m.fertig(verdeckung=0.55, weite=0.5, strahlen=24)


# --- Armory 09 (Rüstwerk der Kolonie, maps/bunker/kolonie/armory.gd) --------------------------------------------------

MK_LICHT = [Stoff("leucht-mk1", (1.0, 0.72, 0.36), 0.3, 0.0, 2.0, eigen=True),
            Stoff("leucht-mk2", (1.0, 0.3, 0.12), 0.3, 0.0, 2.0, eigen=True),
            Stoff("leucht-mk3", (0.55, 0.35, 1.0), 0.3, 0.0, 2.0, eigen=True)]
ARMORY_LICHT = Stoff("leucht-armory", (1.0, 0.7, 0.35), 0.3, 0.0, 2.4, eigen=True)
ROEHRENGLAS = Stoff("glas-roehre", (0.75, 0.82, 0.86), 0.05, 0.0, 0.0, 0.25)


@modell
def armory_mkleiter():
    """Mk-Leiter der Armory 09 an der Wand (2,4 × 3,4 m, Front −y): drei Glasröhren mit glühendem Kern in einem
    Stahlrahmen, je Röhre ein eigener Stoff (leucht-mk1 … mk3, Godot schaltet sie mit dem Akt), unten ein Sockel mit
    Warnstreifen, oben ein Kopfschild für die Schrift, Kabel aus der Decke."""
    m = Modell("armory_mkleiter")
    y = -0.22
    m.kasten((2.4, 0.08, 3.3), (0, -0.04, 0), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((2.3, 0.44, 0.5), (0, -0.22, 0), GEHAEUSE_DUNKEL, 0.012, boden=True)
    for i in range(7):
        m.kasten((0.16, 0.02, 0.3), (-0.98 + i * 0.33, -0.445, 0.1), WARN, 0.0, dreh=(0, 35, 0), boden=True)
    m.kasten((2.3, 0.02, 0.06), (0, -0.445, 0.44), SCHWARZ, 0.0, boden=True)
    for i, x in enumerate((-0.72, 0.0, 0.72)):
        m.zylinder(0.24, 0.08, (x, y, 0.5), STAHL, 24)
        m.zylinder(0.2, 2.0, (x, y, 0.58), ROEHRENGLAS, 24)
        m.zylinder(0.075, 1.94, (x, y, 0.61), MK_LICHT[i], 16)
        for z in (0.95, 1.55, 2.15):
            m.ring(0.205, 0.012, (x, y, z), STAHL, 24, 6)
        m.zylinder(0.24, 0.1, (x, y, 2.58), STAHL, 24)
        m.kasten((0.5, 0.05, 0.3), (x, -0.47, 0.12), STAHL_DUNKEL, 0.008, boden=True)   # Zahlenschild
        m.rohr([(x, y, 2.68), (x, y, 2.95), (x * 0.4, -0.1, 3.25)], 0.025, SCHWARZ, 8)
    for dx in (-1.16, 1.16):
        m.kasten((0.1, 0.3, 3.3), (dx, -0.16, 0), STAHL, 0.01, boden=True)
    m.kasten((2.4, 0.3, 0.42), (0, -0.16, 2.92), STAHL_DUNKEL, 0.012, boden=True)
    m.kasten((2.0, 0.02, 0.06), (0, -0.315, 2.9), ARMORY_LICHT, 0.0, boden=True)
    m.fertig(verdeckung=0.5, weite=0.5, strahlen=24)


@modell
def armory_schild():
    """Grundplatte für den Schriftzug ARMORY 09 (5,6 × 1,1 m, an der Wand, Front −y): geschwärzter Stahl mit
    genieteten Kanten, oben und unten je eine Lichtleiste (leucht-armory), links und rechts Warnfelder."""
    m = Modell("armory_schild")
    m.kasten((5.6, 0.1, 1.1), (0, -0.05, 0), STAHL_DUNKEL, 0.012, boden=True)
    m.kasten((5.7, 0.14, 0.06), (0, -0.08, -0.03), STAHL, 0.006, boden=True)
    m.kasten((5.7, 0.14, 0.06), (0, -0.08, 1.07), STAHL, 0.006, boden=True)
    m.kasten((5.2, 0.03, 0.035), (0, -0.115, 0.08), ARMORY_LICHT, 0.0, boden=True)
    m.kasten((5.2, 0.03, 0.035), (0, -0.115, 0.99), ARMORY_LICHT, 0.0, boden=True)
    for dx in (-1, 1):
        x = dx * 2.6
        m.kasten((0.36, 0.11, 1.1), (x, -0.06, 0), SCHWARZ, 0.006, boden=True)
        for i in range(4):
            m.kasten((0.08, 0.02, 0.36), (x, -0.12, 0.12 + i * 0.24), WARN, 0.0, dreh=(0, 40 * dx, 0), boden=True)
        for z in (0.15, 0.95):
            m.kugel(0.025, (dx * 2.3, -0.105, z), STAHL, 8)
    m.fertig(verdeckung=0.4, weite=0.4, strahlen=16)


BEFEHLSLICHT = Stoff("leucht-befehl", (1.0, 0.62, 0.22), 0.3, 0.0, 2.4, eigen=True)


@modell
def befehlstafel():
    """Tafel des Schichtbefehls im Bahnhof (2,4 × 3,0 m, frei stehend, Front −y): zwei Stahlstützen auf Füßen mit
    Warnanstrich, schwarzes Brett mit genietetem Rahmen, oben ein Kopf mit Lichtleiste (leucht-befehl, färbt Godot je
    Befehl um) unter einem Blechschirm, unten ein Messingschild mit der 09."""
    m = Modell("befehlstafel")
    for dx in (-1.1, 1.1):
        m.kasten((0.34, 0.5, 0.08), (dx, 0, 0), STAHL_DUNKEL, 0.01, boden=True)
        for i in range(3):
            m.kasten((0.06, 0.02, 0.22), (dx - 0.1 + i * 0.1, -0.26, 0.1), WARN, 0.0, dreh=(0, 35, 0), boden=True)
        m.kasten((0.12, 0.12, 2.95), (dx, 0, 0.08), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((2.36, 0.1, 1.9), (0, 0.0, 0.62), STAHL, 0.008, boden=True)
    m.kasten((2.2, 0.06, 1.76), (0, -0.04, 0.69), SCHWARZ, 0.004, boden=True)
    for x in (-1.1, 1.1):
        for z in (0.68, 1.5, 2.44):
            m.kugel(0.022, (x * 0.98, -0.06, z), STAHL, 8)
    # Kopf mit Lichtleiste und Schirm
    m.kasten((2.44, 0.22, 0.34), (0, 0.0, 2.58), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((2.2, 0.04, 0.08), (0, -0.12, 2.68), BEFEHLSLICHT, 0.0, boden=True)
    m.kasten((2.5, 0.42, 0.04), (0, -0.16, 2.95), STAHL, 0.004, dreh=(-12, 0, 0), boden=True)
    # Messingschild unten
    m.kasten((0.7, 0.04, 0.2), (0, -0.06, 0.38), MESSING, 0.004, boden=True)
    m.fertig(verdeckung=0.45, weite=0.4, strahlen=16)


# --- Raumvorrat: Sprengmeisterei -------------------------------------------------------------------------------------

SPRENGHOLZ = Stoff("holz-sprengkiste", (0.5, 0.36, 0.2), 0.8)
SPRENGROT = Stoff("lack-sprengrot", (0.55, 0.07, 0.04), 0.45, 0.1)
ZUENDLICHT = Stoff("leucht-zuend", (1.0, 0.22, 0.08), 0.3, 0.0, 2.2, eigen=True)
SCHNUR = Stoff("farbe-zuendschnur", (0.62, 0.12, 0.06), 0.8)


def _warnraute(m: Modell, x: float, y: float, z: float, g: float, dreh_z: float = 0.0) -> None:
    """Orange Warnraute mit schwarzem Rand und Sprengzeichen (Kugel mit Strahlen), Vorderseite −y."""
    m.kasten((g, 0.012, g), (x, y, z - g * 0.7), SCHWARZ, 0.0, dreh=(0, 45, dreh_z), boden=True)
    m.kasten((g * 0.86, 0.016, g * 0.86), (x, y - 0.004, z - g * 0.61), LACK_ORANGE, 0.0, dreh=(0, 45, dreh_z), boden=True)
    m.kugel(g * 0.12, (x, y - 0.012, z), SCHWARZ, 10)
    for i in range(6):
        w = i * 60.0
        m.kasten((g * 0.05, 0.01, g * 0.2), (x + math.sin(math.radians(w)) * g * 0.22, y - 0.012,
                                             z - g * 0.1 + math.cos(math.radians(w)) * g * 0.22), SCHWARZ, 0.0, dreh=(0, w, 0), boden=True)


@modell
def sprengkiste():
    """Kiste Sprengstoff (0,8 × 0,5 × 0,42 m, Vorderseite −y): Holz mit Leisten und Eckbeschlägen, roter Deckelrand,
    Tragseile an den Seiten, vorn und oben die orange Warnraute. Ursprung Mitte unten."""
    m = Modell("sprengkiste")
    m.kasten((0.8, 0.5, 0.36), (0, 0, 0), SPRENGHOLZ, 0.012, boden=True)
    m.kasten((0.82, 0.52, 0.06), (0, 0, 0.36), SPRENGROT, 0.01, boden=True)
    for x in (-0.36, 0.36):
        for y in (-0.235, 0.235):
            m.kasten((0.07, 0.07, 0.42), (x, y, 0), STAHL_DUNKEL, 0.006, boden=True)
    for z in (0.08, 0.26):
        m.kasten((0.72, 0.02, 0.05), (0, -0.255, z), HOLZ, 0.004, boden=True)
        m.kasten((0.72, 0.02, 0.05), (0, 0.255, z), HOLZ, 0.004, boden=True)
    for sx in (-1, 1):
        m.rohr([(sx * 0.405, -0.12, 0.26), (sx * 0.44, -0.08, 0.2), (sx * 0.44, 0.08, 0.2), (sx * 0.405, 0.12, 0.26)], 0.012, SCHWARZ, 6)
    _warnraute(m, 0.0, -0.262, 0.25, 0.2)
    m.kasten((0.36, 0.02, 0.08), (0.0, -0.262, 0.03), PAPIER, 0.0, boden=True)
    m.kasten((0.3, 0.3, 0.012), (0.12, 0.02, 0.42), PAPIER, 0.0, dreh=(0, 0, 8), boden=True)
    m.fertig(verdeckung=0.5, weite=0.3, strahlen=16)


@modell
def pulverschrank():
    """Pulverschrank (1,4 × 0,7 × 2,1 m, an der Wand, Front −y): Stahl mit zwei Türen, Lüftungsschlitzen und Riegelstange,
    rote Warnlampe oben, Warnraute und Füße. Ursprung Mitte unten an der Wand."""
    m = Modell("pulverschrank")
    m.kasten((1.4, 0.7, 2.0), (0, -0.35, 0.1), LACK_GRAU, 0.012, boden=True)
    for x in (-0.62, 0.62):
        m.kasten((0.08, 0.6, 0.1), (x, -0.35, 0.0), STAHL_DUNKEL, 0.006, boden=True)
    m.kasten((0.012, 0.03, 1.9), (0, -0.705, 0.15), SCHWARZ, 0.0, boden=True)
    for sx in (-1, 1):
        for i in range(5):
            m.kasten((0.4, 0.02, 0.03), (sx * 0.34, -0.705, 1.72 + i * 0.06), SCHWARZ, 0.0, boden=True)
        m.kasten((0.03, 0.05, 0.22), (sx * 0.06, -0.72, 1.05), STAHL_HELL, 0.004, boden=True)
    m.zylinder(0.015, 1.86, (0.12, -0.73, 0.16), STAHL_HELL, 8)
    _warnraute(m, -0.34, -0.708, 1.35, 0.34)
    _warnraute(m, 0.34, -0.708, 1.35, 0.34)
    m.kasten((0.5, 0.02, 0.14), (0, -0.708, 0.55), SPRENGROT, 0.0, boden=True)
    m.zylinder(0.09, 0.06, (0, -0.3, 2.1), STAHL_DUNKEL, 16)
    m.zylinder(0.07, 0.16, (0, -0.3, 2.16), LAMPE_ROT, 16)
    m.ring(0.075, 0.01, (0, -0.3, 2.24), GITTER, 16, 6)
    m.fertig(verdeckung=0.55, wand=0.0, weite=0.4, strahlen=16)


@modell
def zuendmaschine():
    """Zündmaschine auf ihrem Bock (0,9 m hoch, Front −y): Stahlkasten mit Kurbelloch, zwei Polklemmen, Kontrolllampe
    (leucht-zuend) und Messinganzeige, daneben die Kabeltrommel; der Drücker ist ein eigenes Teil (zuendgriff) und sitzt
    oben in der Mitte bei z = 1,22. Ursprung Mitte unten."""
    m = Modell("zuendmaschine")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.rohr([(sx * 0.3, sy * 0.22, 0.0), (sx * 0.24, sy * 0.17, 0.82)], 0.025, STAHL_DUNKEL, 8)
    m.kasten((0.7, 0.5, 0.06), (0, 0, 0.82), HOLZ, 0.008, boden=True)
    m.kasten((0.44, 0.32, 0.32), (0, 0, 0.88), LACK_OLIV, 0.012, boden=True)
    m.kasten((0.46, 0.34, 0.03), (0, 0, 1.2), STAHL_DUNKEL, 0.004, boden=True)
    m.zylinder(0.03, 0.05, (0, 0, 1.2), STAHL_HELL, 12)
    for x in (-0.14, 0.14):
        m.zylinder(0.022, 0.05, (x, -0.1, 1.2), MESSING, 10)
        m.zylinder(0.03, 0.012, (x, -0.1, 1.24), MESSING, 10)
    m.zylinder(0.035, 0.03, (0.13, -0.17, 1.04), ZUENDLICHT, 12, dreh=(90, 0, 0))
    m.zylinder(0.05, 0.02, (-0.1, -0.165, 1.04), MESSING, 16, dreh=(90, 0, 0))
    m.zylinder(0.042, 0.022, (-0.1, -0.17, 1.04), PAPIER, 16, dreh=(90, 0, 0))
    m.kasten((0.26, 0.02, 0.06), (0, -0.165, 0.93), PAPIER, 0.0, boden=True)
    # Kabeltrommel daneben (rechts), Kabel zu den Polklemmen
    m.zylinder(0.2, 0.04, (0.48, 0.0, 0.2), STAHL_DUNKEL, 20, dreh=(0, 90, 0))
    m.zylinder(0.2, 0.04, (0.72, 0.0, 0.2), STAHL_DUNKEL, 20, dreh=(0, 90, 0))
    m.zylinder(0.15, 0.22, (0.5, 0.0, 0.2), SCHNUR, 20, dreh=(0, 90, 0))
    m.kasten((0.04, 0.3, 0.04), (0.6, 0.0, 0.0), STAHL_DUNKEL, 0.004, boden=True)
    m.rohr([(0.14, -0.1, 1.25), (0.3, -0.12, 1.1), (0.55, -0.1, 0.55), (0.6, -0.02, 0.38)], 0.01, SCHNUR, 6, glatt=2)
    m.rohr([(-0.14, -0.1, 1.25), (-0.24, -0.2, 1.0), (-0.1, -0.3, 0.3), (0.2, -0.5, 0.01), (0.8, -0.6, 0.01)], 0.01, SCHNUR, 6, glatt=2)
    m.fertig(verdeckung=0.45, weite=0.35, strahlen=16)


@modell
def zuendgriff():
    """Drücker der Zündmaschine: Stange mit T-Griff (Ursprung unten an der Stange, Griff bei z = 0,34)."""
    m = Modell("zuendgriff")
    m.zylinder(0.016, 0.34, (0, 0, 0), STAHL_HELL, 10)
    m.zylinder(0.03, 0.34, (-0.17, 0, 0.34), HOLZ_DUNKEL, 12, dreh=(0, 90, 0))
    m.fertig(verdeckung=0.0)


@modell
def sprengregal():
    """Regal der Sprengmeisterei (2,0 × 0,5 × 2,0 m, an der Wand, Front −y): Stahlwinkel, vier Böden mit Rollen
    Zündschnur, Kartons Sprengpatronen, Kästchen Sprengkapseln (rot) und einem Prüfgerät."""
    m = Modell("sprengregal")
    for x in (-0.97, 0.97):
        for y in (-0.47, -0.03):
            m.kasten((0.04, 0.04, 2.0), (x, y, 0), STAHL, 0.004, boden=True)
    for i, z in enumerate((0.12, 0.6, 1.08, 1.56)):
        m.kasten((2.0, 0.48, 0.03), (0, -0.25, z), LACK_GRAU, 0.004, boden=True)
        for k in range(5):
            x = -0.76 + k * 0.38
            match (i + k) % 4:
                case 0:
                    m.ring(0.11, 0.035, (x, -0.26, z + 0.07), SCHNUR, 18, 6)
                    m.ring(0.11, 0.035, (x, -0.26, z + 0.13), SCHNUR, 18, 6)
                case 1:
                    m.kasten((0.3, 0.34, 0.22), (x, -0.25, z + 0.03), KARTON, 0.006, boden=True)
                    m.kasten((0.2, 0.01, 0.06), (x, -0.425, z + 0.13), SPRENGROT, 0.0, boden=True)
                case 2:
                    for j in range(3):
                        m.kasten((0.1, 0.16, 0.08), (x - 0.11 + j * 0.11, -0.3, z + 0.03), SPRENGROT, 0.004, boden=True)
                case _:
                    m.kasten((0.26, 0.2, 0.16), (x, -0.3, z + 0.03), LACK_OLIV, 0.008, boden=True)
                    m.zylinder(0.04, 0.012, (x, -0.405, z + 0.12), MESSING, 12, dreh=(90, 0, 0))
    m.kasten((2.0, 0.03, 0.1), (0, -0.48, 1.9), LACK_ORANGE, 0.0, boden=True)
    m.fertig(verdeckung=0.55, wand=0.0, weite=0.4, strahlen=16)


# --- Raumvorrat: Kristallgarten --------------------------------------------------------------------------------------

ERDE = Stoff("farbe-erde", (0.09, 0.065, 0.05), 1.0)
BLATT = Stoff("farbe-blatt", (0.16, 0.24, 0.14), 0.8)
BLATT_HELL = Stoff("farbe-blatt-hell", (0.3, 0.38, 0.2), 0.8)
GARTENGRUEN = Stoff("lack-gartengruen", (0.08, 0.17, 0.12), 0.5, 0.2)
TREIBLICHT = Stoff("leucht-treib", (0.78, 0.46, 1.0), 0.3, 0.0, 2.6, eigen=True)
KEIM = Stoff("leucht-kristall", (0.35, 0.85, 1.0), 0.15, 0.0, 2.4)
TREIBGLAS = Stoff("glas-treibhaus", (0.7, 0.86, 0.8), 0.05, 0.0, 0.0, 0.22)


def _keim(m: Modell, x: float, y: float, z: float, g: float, z_rand) -> None:
    """Kristallkeim: drei schlanke Prismen aus der Erde."""
    for i in range(3):
        w = z_rand.uniform(0, 360)
        k = z_rand.uniform(8, 22)
        m.zylinder(g * 0.22, g * z_rand.uniform(0.7, 1.2), (x + math.sin(math.radians(w)) * g * 0.12, y + math.cos(math.radians(w)) * g * 0.12, z),
                   KEIM, 6, dreh=(k * math.cos(math.radians(w)), k * math.sin(math.radians(w)), 0))


def _farn(m: Modell, x: float, y: float, z: float, g: float, z_rand) -> None:
    """Farnbüschel aus flachen, schräg gestellten Blättern."""
    for i in range(7):
        w = i * 360.0 / 7 + z_rand.uniform(-15, 15)
        m.kasten((0.07 * g, 0.5 * g, 0.01), (x, y, z + 0.02), BLATT if i % 2 else BLATT_HELL, 0.0, dreh=(-38, 0, w), boden=True)


@modell
def pflanzbeet():
    """Hochbeet des Kristallgartens (4,0 × 1,4 × 0,7 m): Klinkerrand mit Holzkante, dunkle Erde, Kristallkeime, Farne und
    eine Tropfleitung; an der Stirnseite (+x) bleibt Platz für eine Druse. Ursprung Mitte unten."""
    m = Modell("pflanzbeet")
    import random
    z = random.Random(21)
    m.kasten((4.0, 1.4, 0.62), (0, 0, 0), ZIEGEL_ROT, 0.01, boden=True)
    m.kasten((4.1, 1.5, 0.06), (0, 0, 0.62), HOLZ, 0.01, boden=True)
    m.kasten((3.8, 1.2, 0.02), (0, 0, 0.66), ERDE, 0.0, boden=True)
    for i in range(7):
        x = -1.6 + i * 0.5
        if i % 2:
            _farn(m, x, z.uniform(-0.35, 0.35), 0.66, z.uniform(0.8, 1.2), z)
        else:
            _keim(m, x, z.uniform(-0.3, 0.3), 0.66, z.uniform(0.25, 0.45), z)
    m.rohr([(-1.95, -0.5, 0.72), (1.95, -0.5, 0.72)], 0.012, SCHWARZ, 6)
    for i in range(8):
        m.kugel(0.016, (-1.75 + i * 0.5, -0.5, 0.71), STAHL_HELL, 6)
    m.kasten((0.4, 0.02, 0.16), (-1.6, -0.71, 0.4), PAPIER, 0.0, boden=True)
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=16)


@modell
def treiblampe():
    """Treiblampe über den Beeten (2,4 m lang, hängt an zwei Ketten 1,4 m tief): Blechschirm, darunter zwei violette
    Leuchtröhren (leucht-treib), Vorschaltkasten. Ursprung oben in der Mitte (an der Decke)."""
    m = Modell("treiblampe")
    for x in (-1.0, 1.0):
        for i in range(9):
            m.ring(0.03, 0.006, (x, 0, -0.08 - i * 0.12), STAHL, 8, 4, dreh=(0, 0, 90 * (i % 2)))
    m.kasten((2.4, 0.36, 0.06), (0, 0, -1.2), GARTENGRUEN, 0.006, boden=True)
    m.kasten((2.4, 0.03, 0.1), (0, -0.18, -1.28), GARTENGRUEN, 0.004, dreh=(30, 0, 0), boden=True)
    m.kasten((2.4, 0.03, 0.1), (0, 0.18, -1.28), GARTENGRUEN, 0.004, dreh=(-30, 0, 0), boden=True)
    for y in (-0.08, 0.0, 0.08):
        m.zylinder(0.03, 2.2, (-1.1, y, -1.33), TREIBLICHT, 10, dreh=(0, 90, 0))
    m.kasten((0.3, 0.18, 0.1), (0, 0, -1.12), STAHL_DUNKEL, 0.006, boden=True)
    m.fertig(verdeckung=0.3, boden=False, weite=0.3, strahlen=12)


@modell
def treibschrank():
    """Schaltschrank des Treiblichts (1,1 × 0,45 × 2,0 m, an der Wand, Front −y): grüner Stahl, Rundinstrument, drei
    violette Meldelampen (leucht-treib), großer Hebel rechts (Teil treibhebel bei x = 0,62, z = 1,1). Ursprung unten."""
    m = Modell("treibschrank")
    m.kasten((1.1, 0.45, 1.9), (0, -0.225, 0.1), GARTENGRUEN, 0.012, boden=True)
    m.kasten((1.1, 0.4, 0.1), (0, -0.2, 0.0), STAHL_DUNKEL, 0.006, boden=True)
    m.kasten((0.9, 0.02, 1.2), (0, -0.455, 0.55), STAHL_DUNKEL, 0.004, boden=True)
    m.zylinder(0.16, 0.04, (0, -0.47, 1.45), MESSING, 24, dreh=(90, 0, 0))
    m.zylinder(0.14, 0.02, (0, -0.48, 1.45), PAPIER, 24, dreh=(90, 0, 0))
    m.kasten((0.01, 0.005, 0.12), (0.03, -0.495, 1.48), SCHWARZ, 0.0, dreh=(0, 35, 0), boden=True)
    for i in range(3):
        m.zylinder(0.035, 0.04, (-0.25 + i * 0.25, -0.47, 1.05), TREIBLICHT, 12, dreh=(90, 0, 0))
        m.ring(0.04, 0.008, (-0.25 + i * 0.25, -0.49, 1.05), MESSING, 12, 4, dreh=(90, 0, 0))
    for i in range(4):
        m.kasten((0.7, 0.01, 0.02), (0, -0.462, 0.7 + i * 0.06), SCHWARZ, 0.0, boden=True)
    m.kasten((0.12, 0.12, 0.4), (0.62, -0.25, 0.9), STAHL_DUNKEL, 0.008, boden=True)
    m.rohr([(0, -0.1, 2.0), (0, -0.1, 2.6)], 0.04, STAHL, 8)
    m.fertig(verdeckung=0.55, wand=0.0, weite=0.4, strahlen=16)


@modell
def treibhebel():
    """Hebel am Schaltschrank des Treiblichts (Drehachse x, Ursprung an der Achse, zeigt nach oben 0,5 m)."""
    m = Modell("treibhebel")
    m.zylinder(0.05, 0.14, (-0.07, 0, 0), STAHL, 12, dreh=(0, 90, 0))
    m.kasten((0.04, 0.04, 0.5), (0, 0, 0), STAHL_HELL, 0.004, boden=True)
    m.zylinder(0.035, 0.14, (0, 0, 0.5), SPRENGROT, 12, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.0)


@modell
def glashaus():
    """Anlehn-Glashaus an der Wand des Kristallgartens (8,0 m breit, 3,0 m tief, 5,0 m hoch, Front −y): grüne Sprossen
    aus Stahl, Glasflächen, Pultdach mit Firstzier, vorn eine zweiflüglige Glastür (geschlossen), drinnen Stufen für
    den Mutterkristall (setzt Godot). Ursprung Mitte unten an der Wand."""
    m = Modell("glashaus")
    b, t, h = 8.0, 3.0, 3.6
    m.kasten((b, t, 0.3), (0, -t / 2, 0), ZIEGEL_ROT, 0.01, boden=True)
    # Pfosten und Riegel vorn und an den Seiten
    for i in range(9):
        x = -b / 2 + i * b / 8
        m.kasten((0.07, 0.07, h), (x, -t, 0.3), GARTENGRUEN, 0.006, boden=True)
        m.kasten((0.06, t * 1.08, 0.07), (x, -t / 2 + 0.05, h + 0.3 + 0.75), GARTENGRUEN, 0.006, dreh=(-24, 0, 0), boden=True)
    for z in (0.3, 1.1, h + 0.25):
        m.kasten((b, 0.08, 0.07), (0, -t, z), GARTENGRUEN, 0.006, boden=True)
    for sx in (-1, 1):
        for y in (-t * 0.5,):
            m.kasten((0.07, 0.07, h + 1.2), (sx * b / 2, y, 0.3), GARTENGRUEN, 0.006, boden=True)
        m.kasten((0.03, t, h), (sx * b / 2, -t / 2, 0.3), TREIBGLAS, 0.0, boden=True)
    m.kasten((b, 0.03, h - 0.05), (0, -t + 0.02, 0.32), TREIBGLAS, 0.0, boden=True)
    m.kasten((b, t * 1.1, 0.03), (0, -t / 2 + 0.02, h + 0.3 + 0.62), TREIBGLAS, 0.0, dreh=(-24, 0, 0), boden=True)
    # Tür in der Mitte: Rahmen, Griffe
    m.kasten((1.8, 0.1, 0.08), (0, -t - 0.02, 2.5), GARTENGRUEN, 0.006, boden=True)
    for x in (-0.05, 0.05):
        m.kasten((0.03, 0.06, 0.3), (x, -t - 0.06, 1.2), MESSING, 0.004, boden=True)
    # Firstzier: Gusskamm mit Spitzen
    m.kasten((b + 0.2, 0.12, 0.12), (0, -0.06, h + 1.65), GARTENGRUEN, 0.006, boden=True)
    for i in range(17):
        m.kasten((0.03, 0.03, 0.22), (-b / 2 + i * b / 16, -0.06, h + 1.77), GUSS, 0.003, boden=True)
        m.kugel(0.035, (-b / 2 + i * b / 16, -0.06, h + 2.0), MESSING, 8)
    # Stufen für den Kristall
    for i in range(3):
        m.kasten((3.2 - i * 0.8, 1.6 - i * 0.4, 0.25), (0, -t / 2 + 0.1, 0.3 + i * 0.25), SANDSTEIN, 0.01, boden=True)
    m.fertig(verdeckung=0.4, wand=0.0, weite=0.5, strahlen=16)
