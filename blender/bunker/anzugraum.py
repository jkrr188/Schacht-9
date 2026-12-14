"""Anzugraum hinter der Rüstkammer: das Gehäuse der Anzugstation, das Anzuggerüst mit seinen vier Werkzeugarmen, die
Röhren für Mark II bis V mit ihren Ausbausätzen, das Drohnen-Dock mit der Schulterdrohne und die Prüfstrecke für
Schubdüsen (Lichttore, Prallwand, Zeittafel, Schubstand), dazu Sauerstoffgestell und Lichtring.

Gedacht wird in den Maßen von Godot (x rechts, y oben, +z vorn = in den Raum): G() rechnet nach Blender um, K() baut
einen Kasten aus Breite, Höhe, Tiefe. Was in Godot schaltet oder umgefärbt wird, ist ein eigener Leuchtstoff:
    leucht-geruest (Lichtleisten des Gerüsts) · leucht-spule (Ring im Boden, glüht mit dem Prallschild) ·
    leucht-mark (Lampe der Mark-Leiter, Glut der Ausbausätze) · leucht-werkzeug (Spitze eines Werkzeugs) ·
    leucht-roehre (Ringe der Röhren) · leucht-dock, leucht-auge (Dock und Drohne) · leucht-tor (Lichttor) ·
    leucht-flamme (Schubstand).
Die Arme sind Einzelteile mit dem Ursprung im Gelenk; sie zeigen nach +z (Godot) und werden dort gedreht
(kaufen/anzuggeruest.gd, dieselben Längen: ARM_OBER, ARM_UNTER).
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

from anzug import ANZUG, KERAMIK, KUPFER

SCHRANK = Stoff("lack-schrank", (0.2, 0.24, 0.27), 0.5, 0.6)
SCHRANK_HELL = Stoff("lack-schrankhell", (0.33, 0.37, 0.39), 0.45, 0.55)
GERUEST = Stoff("lack-geruest", (0.7, 0.36, 0.07), 0.5, 0.45)            # Signalorange wie der Anzug
GERUEST_DUNKEL = Stoff("lack-geruestdunkel", (0.13, 0.14, 0.15), 0.5, 0.7)
RIFFEL = Stoff("stahl-riffel", (0.17, 0.18, 0.19), 0.6, 0.75)
ZIFFER = Stoff("farbe-ziffer", (0.86, 0.84, 0.76), 0.35)
POLSTER = Stoff("farbe-polster", (0.3, 0.13, 0.09), 0.8)
RUSS = Stoff("farbe-russ", (0.03, 0.03, 0.03), 1.0)
FLASCHE = Stoff("lack-flasche", (0.72, 0.74, 0.72), 0.4, 0.3)
KAPPE = Stoff("lack-kappe", (0.14, 0.3, 0.58), 0.45, 0.4)
L_GERUEST = Stoff("leucht-geruest", (1.0, 0.62, 0.22), 0.3, 0.0, 1.6)
L_SPULE = Stoff("leucht-spule", (0.35, 0.85, 1.0), 0.2, 0.0, 2.0)
L_MARK = Stoff("leucht-mark", (1.0, 0.55, 0.15), 0.3, 0.0, 1.8)
L_WERKZEUG = Stoff("leucht-werkzeug", (0.6, 0.85, 1.0), 0.2, 0.0, 2.5)
L_ROEHRE = Stoff("leucht-roehre", (0.35, 0.95, 0.85), 0.3, 0.0, 1.5)
L_DOCK = Stoff("leucht-dock", (0.3, 0.9, 1.0), 0.3, 0.0, 1.6)
L_AUGE = Stoff("leucht-auge", (1.0, 0.3, 0.12), 0.2, 0.0, 2.6)
L_TOR = Stoff("leucht-tor", (1.0, 0.6, 0.15), 0.3, 0.0, 1.8)
L_FLAMME = Stoff("leucht-flamme", (0.5, 0.8, 1.0), 0.3, 0.0, 3.0)
GLAS_ROEHRE = Stoff("glas-roehre", (0.7, 0.88, 0.9), 0.05, 0.0, 0.0, 0.14)

ARM_OBER = 1.15
ARM_UNTER = 1.0
VORN = (90, 0, 0)       # Zylinderachse nach +z (Godot)
HINTEN = (-90, 0, 0)
RECHTS = (0, 90, 0)     # nach +x
UNTEN = (180, 0, 0)


def G(x: float, y: float, z: float) -> tuple:
    """Godot (y oben, +z vorn) → Blender (z oben, −y vorn)."""
    return (x, -z, y)


def K(m: Modell, b: float, h: float, t: float, x: float, y: float, z: float, s: Stoff, fase: float = 0.006,
      dreh=(0, 0, 0), boden: bool = False) -> None:
    """Kasten in Godot-Maßen: Breite, Höhe, Tiefe; Ort = Mitte (boden: Mitte der Unterseite)."""
    m.kasten((b, t, h), G(x, y, z), s, fase, dreh, boden=boden)


def _niete(m: Modell, x: float, y: float, z: float, r: float = 0.012, s: Stoff = STAHL_HELL) -> None:
    m.zylinder(r, 0.008, G(x, y, z), s, 6, VORN, 0.002)


def _uhr(m: Modell, x: float, y: float, z: float, r: float = 0.07) -> None:
    """Rundes Messgerät, Blick nach +z."""
    m.zylinder(r, 0.04, G(x, y, z), MESSING, 16, VORN, 0.006)
    m.zylinder(r * 0.84, 0.01, G(x, y, z + 0.036), ZIFFER, 16, VORN, 0.0)
    m.kasten((0.006, 0.005, r * 0.7), G(x + r * 0.15, y + r * 0.1, z + 0.05), SCHWARZ, 0.0, (0, 30, 0))


# --- Gehäuse der Anzugstation ----------------------------------------------------------------------------------------

@modell
def anzug_schrank():
    """Gehäuse der Anzugstation (kaufen/anzugstation.gd): Rückwand, Sockel mit Warnkante, zwei Pilaster mit Lüftung und
    Druckuhren, Krone mit Schildfeld und Kabelsträngen, in der Mitte die Bucht für den Anzug, links und rechts je drei
    Vitrinenrahmen (Mitten bei x = ±1,0 und y = 2,0 / 1,45 / 0,9; Öffnung 0,62 × 0,38). 3,4 m breit, 2,8 m hoch."""
    m = Modell("anzug_schrank")
    K(m, 3.04, 2.5, 0.06, 0, 0, 0.03, SCHRANK, 0.004, boden=True)
    # Sockel: dunkle Stufe, Warnkante, Trittblech
    K(m, 3.4, 0.16, 0.46, 0, 0, 0.23, GERUEST_DUNKEL, 0.012, boden=True)
    K(m, 3.0, 0.1, 0.012, 0, 0.08, 0.462, WARN, 0.002)
    K(m, 3.3, 0.012, 0.3, 0, 0.166, 0.28, RIFFEL, 0.002)
    # Pilaster mit Lüftungsschlitzen, Druckuhr und Handrad
    for s in (-1, 1):
        x = s * 1.6
        K(m, 0.2, 2.5, 0.44, x, 0.16, 0.22, SCHRANK_HELL, 0.014, boden=True)
        K(m, 0.24, 0.1, 0.48, x, 0.16, 0.24, GERUEST_DUNKEL, 0.008, boden=True)
        for i in range(5):
            K(m, 0.12, 0.018, 0.012, x, 2.3 - i * 0.05, 0.442, SCHWARZ, 0.0)
        _uhr(m, x, 1.72, 0.44)
        K(m, 0.13, 0.46, 0.012, x, 1.2, 0.444, GERUEST_DUNKEL, 0.004)
        for i in range(3):
            m.zylinder(0.018, 0.014, G(x, 1.36 - i * 0.14, 0.45), (LAMPE_GELB, STAHL_HELL, STAHL_HELL)[i], 10, VORN, 0.003)
        K(m, 0.16, 0.34, 0.014, x, 0.5, 0.444, WARN, 0.003)
        m.rohr([G(x + s * 0.06, 2.66, 0.2), G(x + s * 0.06, 2.95, 0.2), G(x + s * 0.06, 3.08, 0.05)], 0.035, GUMMI, 10, glatt=3)
    m.ring(0.06, 0.012, G(1.6, 0.86, 0.47), LACK_ROT, 16, 6, VORN)
    m.zylinder(0.014, 0.05, G(1.6, 0.86, 0.44), STAHL, 8, VORN)
    # Krone: Kasten mit Überstand (darunter läuft die Schiene des Greifers), Schildfeld, Warnlampen, Kabelstränge
    K(m, 3.4, 0.26, 0.54, 0, 2.5, 0.27, GERUEST_DUNKEL, 0.016, boden=True)
    K(m, 2.2, 0.17, 0.012, 0, 2.63, 0.544, SCHWARZ, 0.003)
    K(m, 2.26, 0.2, 0.01, 0, 2.63, 0.54, STAHL, 0.004)
    for s in (-1, 1):
        m.zylinder(0.045, 0.03, G(s * 1.42, 2.63, 0.54), STAHL_DUNKEL, 14, VORN, 0.006)
        m.zylinder(0.034, 0.02, G(s * 1.42, 2.63, 0.565), LAMPE_GELB, 12, VORN, 0.006)
        for x in (0.55, 0.75):
            m.rohr([G(s * x, 2.74, 0.26), G(s * x, 3.0, 0.26), G(s * x, 3.16, 0.14), G(s * x, 3.2, 0.02)], 0.03, GUMMI, 10, glatt=3)
    K(m, 0.9, 0.09, 0.3, 0, 2.76, 0.2, STAHL_DUNKEL, 0.01, boden=True)
    for i in range(9):
        _niete(m, -1.5 + i * 0.375, 2.53, 0.542)
    # Bucht für den Anzug: zwei Holme, Bogen, Rückblech mit Rippen
    for s in (-1, 1):
        K(m, 0.06, 2.34, 0.4, s * 0.675, 0.16, 0.2, STAHL_DUNKEL, 0.01, boden=True)
        K(m, 0.02, 2.2, 0.012, s * 0.675, 1.33, 0.404, STAHL_HELL, 0.003)
    K(m, 1.3, 0.1, 0.4, 0, 2.4, 0.2, STAHL_DUNKEL, 0.01, boden=True)
    for i in range(7):
        K(m, 0.012, 2.1, 0.012, -0.42 + i * 0.14, 1.3, 0.066, SCHRANK_HELL, 0.0)
    # Vitrinenrahmen mit Schildfeld darunter
    for s in (-1, 1):
        for y in (2.0, 1.45, 0.9):
            x = s * 1.0
            for o in (-1, 1):
                K(m, 0.7, 0.035, 0.28, x, y + o * 0.2075, 0.2, STAHL_DUNKEL, 0.006)
                K(m, 0.035, 0.45, 0.28, x + o * 0.3325, y, 0.2, STAHL_DUNKEL, 0.006)
            K(m, 0.46, 0.1, 0.01, x, y - 0.27, 0.335, SCHWARZ, 0.002)
            K(m, 0.5, 0.012, 0.03, x, y - 0.33, 0.33, STAHL, 0.003)
            for ex in (-1, 1):
                for ey in (-1, 1):
                    _niete(m, x + ex * 0.33, y + ey * 0.205, 0.342, 0.009)
    m.fertig(verdeckung=0.7, boden=True, wand=0.0, weite=0.5, strahlen=24)


# --- Anzuggerüst -----------------------------------------------------------------------------------------------------

@modell
def anzug_geruest():
    """Anzuggerüst: flache Plattform mit Rost und Emitterring im Boden, zwei orange Portalsäulen mit Lichtleisten,
    oben der Ring, an dem die vier Werkzeugarme hängen (Ansätze bei 45°), Querhaupt mit Kabelsträngen, an der rechten
    Säule die Mark-Leiter (fünf Felder, die Lampen setzt Godot). Ursprung = Mitte der Plattform, vorn = +z."""
    m = Modell("anzug_geruest")
    # Plattform
    m.drehteil([(0.0, 0.0), (1.6, 0.0), (1.56, 0.03), (0.0, 0.03)], G(0, 0, 0), RIFFEL, 40)
    m.zylinder(1.28, 0.034, G(0, 0, 0), WARN, 40, fase=0.0)
    m.zylinder(1.16, 0.037, G(0, 0, 0), GERUEST_DUNKEL, 40, fase=0.0)
    m.zylinder(0.62, 0.04, G(0, 0, 0), GITTER, 32, fase=0.0)
    m.ring(0.66, 0.022, G(0, 0.04, 0), L_SPULE, 40, 6)
    for s in (-1, 1):
        K(m, 0.13, 0.006, 0.3, s * 0.14, 0.042, 0.02, LACK_GELB, 0.002)
    for i in range(12):
        w = math.radians(i * 30 + 15)
        m.zylinder(0.022, 0.012, G(1.42 * math.cos(w), 0.03, 1.42 * math.sin(w)), STAHL_HELL, 6, fase=0.003)
    # Säulen
    for s in (-1, 1):
        x = s * 1.78
        K(m, 0.56, 0.26, 0.66, x, 0, 0, GERUEST_DUNKEL, 0.02, boden=True)
        K(m, 0.5, 0.2, 0.014, x, 0.14, 0.332, WARN, 0.003)
        K(m, 0.34, 2.9, 0.42, x, 0.26, 0, GERUEST, 0.02, boden=True)
        K(m, 0.4, 0.12, 0.48, x, 3.1, 0, GERUEST_DUNKEL, 0.012, boden=True)
        # Lichtleiste nach innen, Kabelkanal außen, Sprossen
        K(m, 0.012, 2.3, 0.07, x - s * 0.172, 1.75, 0, L_GERUEST, 0.0)
        K(m, 0.03, 2.4, 0.13, x - s * 0.168, 1.75, 0, GERUEST_DUNKEL, 0.004)
        K(m, 0.06, 2.7, 0.1, x + s * 0.2, 1.7, -0.1, STAHL_DUNKEL, 0.006)
        for i in range(7):
            m.zylinder(0.012, 0.2, G(x + s * 0.17, 0.6 + i * 0.36, 0.12), STAHL, 8, (0, s * 90, 0))
        for y in (0.9, 2.5):
            K(m, 0.36, 0.05, 0.44, x, y, 0, GERUEST_DUNKEL, 0.006)
        m.rohr([G(x, 3.2, -0.1), G(x, 3.7, -0.12), G(x - s * 0.3, 4.3, -0.3), G(x - s * 0.5, 4.6, -0.7)], 0.045, GUMMI, 10, glatt=3)
    # Schaltkasten an der linken Säule, Mark-Leiter an der rechten (beide zeigen zum Eingang)
    K(m, 0.26, 0.4, 0.1, -1.78, 1.35, 0.26, STAHL_DUNKEL, 0.01)
    K(m, 0.18, 0.13, 0.012, -1.78, 1.44, 0.314, SCHIRM, 0.002)
    for i in range(3):
        m.zylinder(0.016, 0.014, G(-1.84 + i * 0.06, 1.26, 0.31), (LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT)[i], 10, VORN, 0.003)
    K(m, 0.26, 1.34, 0.05, 1.78, 1.65, 0.235, GERUEST_DUNKEL, 0.01)
    for i in range(5):
        K(m, 0.2, 0.2, 0.012, 1.78, 1.13 + i * 0.26, 0.262, SCHWARZ, 0.003)
    # Querhaupt und Ring
    K(m, 3.9, 0.22, 0.3, 0, 3.22, 0, GERUEST, 0.016, boden=True)
    K(m, 1.2, 0.16, 0.34, 0, 3.44, 0, GERUEST_DUNKEL, 0.012, boden=True)
    for i in range(8):
        _niete(m, -1.4 + i * 0.4, 3.33, 0.152, 0.014)
    m.ring(1.45, 0.085, G(0, 3.1, 0), STAHL_DUNKEL, 48, 10)
    m.ring(1.3, 0.028, G(0, 3.04, 0), L_GERUEST, 48, 6)
    for w in (0, 180):
        x = 1.45 * math.cos(math.radians(w + 90))
        z = 1.45 * math.sin(math.radians(w + 90))
        K(m, 0.12, 0.2, 0.2, x, 3.2, z * 0.93, STAHL_DUNKEL, 0.01)
        m.rohr([G(x, 3.3, z * 0.9), G(x, 3.36, z * 0.4), G(x, 3.36, 0.1)], 0.04, STAHL_DUNKEL, 8)
    for w in (45, 135, 225, 315):
        x = 1.45 * math.cos(math.radians(w))
        z = 1.45 * math.sin(math.radians(w))
        m.zylinder(0.16, 0.1, G(x, 3.0, z), GERUEST, 20, fase=0.01)
    for s in (-1, 1):
        m.rohr([G(s * 0.3, 3.6, 0), G(s * 0.34, 4.0, -0.1), G(s * 0.2, 4.5, -0.5)], 0.05, GUMMI, 10, glatt=3)
    m.fertig(verdeckung=0.65, boden=True, weite=0.6, strahlen=24)


@modell
def anzug_arm_schulter():
    """Drehkopf eines Werkzeugarms: hängt unter dem Ring (Ursprung = Ansatz), das Gelenk liegt 0,24 m tiefer."""
    m = Modell("anzug_arm_schulter")
    m.zylinder(0.13, 0.07, G(0, -0.07, 0), STAHL_DUNKEL, 20, fase=0.008)
    m.zylinder(0.09, 0.1, G(0, -0.16, 0), STAHL, 16, fase=0.006)
    for s in (-1, 1):
        K(m, 0.03, 0.22, 0.16, s * 0.1, -0.22, 0, GERUEST_DUNKEL, 0.008)
        m.zylinder(0.04, 0.02, G(s * 0.115, -0.24, 0), STAHL_HELL, 12, (0, s * 90, 0), 0.004)
    m.fertig(verdeckung=0.4, boden=False, weite=0.15, strahlen=12)


def _gelenk(m: Modell, z: float, r: float, b: float, s: Stoff) -> None:
    m.zylinder(r, b, G(-b / 2, 0, z), s, 18, RECHTS, 0.008)
    for sx in (-1, 1):
        m.zylinder(r * 0.45, 0.012, G(sx * (b / 2 + 0.004), 0, z), STAHL_HELL, 8, (0, sx * 90, 0), 0.003)


@modell
def anzug_arm_ober():
    """Oberarm eines Werkzeugarms: Gelenktrommel im Ursprung, oranger Kastenholm nach +z, Hubzylinder darunter,
    Kabelschlauch darüber. 1,15 m bis zum Ellbogen."""
    m = Modell("anzug_arm_ober")
    L = ARM_OBER
    _gelenk(m, 0, 0.085, 0.15, STAHL_DUNKEL)
    K(m, 0.1, 0.13, L - 0.16, 0, 0, L / 2, GERUEST, 0.016)
    K(m, 0.104, 0.05, 0.3, 0, 0, L * 0.55, GERUEST_DUNKEL, 0.006)
    for z in (0.22, L - 0.22):
        K(m, 0.112, 0.14, 0.04, 0, 0, z, STAHL_DUNKEL, 0.006)
    # Hubzylinder: Rohr und blanke Stange
    m.zylinder(0.032, 0.5, G(0, -0.1, 0.16), STAHL_DUNKEL, 12, VORN, 0.006)
    m.zylinder(0.016, 0.42, G(0, -0.1, 0.62), CHROM, 10, VORN, 0.0)
    K(m, 0.04, 0.08, 0.05, 0, -0.07, 0.16, STAHL, 0.006)
    K(m, 0.04, 0.08, 0.05, 0, -0.07, L - 0.12, STAHL, 0.006)
    m.rohr([G(0.03, 0.07, 0.1), G(0.045, 0.1, 0.4), G(0.045, 0.1, 0.8), G(0.03, 0.07, L - 0.08)], 0.016, GUMMI, 8, glatt=3)
    for sx in (-1, 1):
        m.zylinder(0.07, 0.03, G(sx * 0.065, 0, L), STAHL, 16, (0, sx * 90, 0), 0.006)
    m.fertig(verdeckung=0.4, boden=False, weite=0.15, strahlen=12)


@modell
def anzug_arm_unter():
    """Unterarm: Ellbogentrommel im Ursprung, schlanker dunkler Holm mit gelber Binde, vorn der Flansch fürs Werkzeug. 1,0 m."""
    m = Modell("anzug_arm_unter")
    L = ARM_UNTER
    _gelenk(m, 0, 0.066, 0.1, STAHL_DUNKEL)
    m.zylinder(0.045, L - 0.14, G(0, 0, 0.05), GERUEST_DUNKEL, 14, VORN, 0.008)
    m.zylinder(0.05, 0.1, G(0, 0, 0.3), LACK_GELB, 14, VORN, 0.004)
    m.zylinder(0.052, 0.05, G(0, 0, 0.62), STAHL, 14, VORN, 0.006)
    m.rohr([G(0.03, 0.05, 0.08), G(0.04, 0.07, 0.4), G(0.03, 0.05, 0.8)], 0.012, GUMMI, 8, glatt=3)
    m.zylinder(0.062, 0.05, G(0, 0, L - 0.09), STAHL_DUNKEL, 16, VORN, 0.008)
    m.zylinder(0.07, 0.03, G(0, 0, L - 0.04), STAHL_HELL, 16, VORN, 0.006)
    for i in range(6):
        w = math.radians(i * 60)
        m.zylinder(0.008, 0.008, G(0.052 * math.cos(w), 0.052 * math.sin(w), L - 0.012), STAHL_DUNKEL, 6, VORN, 0.002)
    m.fertig(verdeckung=0.4, boden=False, weite=0.12, strahlen=12)


@modell
def anzug_werkzeug_schweisser():
    """Schweißkopf: Keramikhals, Kupferdüse, glühende Spitze, Schutzblech. Ursprung am Flansch, 0,3 m nach +z."""
    m = Modell("anzug_werkzeug_schweisser")
    m.zylinder(0.05, 0.06, G(0, 0, 0), STAHL_DUNKEL, 14, VORN, 0.006)
    m.zylinder(0.034, 0.1, G(0, 0, 0.06), KERAMIK, 12, VORN, 0.004)
    m.zylinder(0.028, 0.09, G(0, 0, 0.16), KUPFER, 12, VORN, 0.003, radius_oben=0.012)
    m.zylinder(0.009, 0.035, G(0, 0, 0.25), L_WERKZEUG, 8, VORN, 0.0, radius_oben=0.003)
    K(m, 0.13, 0.012, 0.09, 0, 0.065, 0.1, STAHL_DUNKEL, 0.004, (-18, 0, 0))
    m.rohr([G(0.04, 0, 0.02), G(0.07, -0.03, 0.1), G(0.035, -0.01, 0.17)], 0.008, KUPFER, 6, glatt=2)
    m.fertig(verdeckung=0.4, boden=False, weite=0.08, strahlen=12)


@modell
def anzug_werkzeug_schrauber():
    """Schrauber: Getriebetrommel, Sechskantnuss, seitlich der Motor."""
    m = Modell("anzug_werkzeug_schrauber")
    m.zylinder(0.055, 0.11, G(0, 0, 0), LACK_GELB, 16, VORN, 0.008)
    m.zylinder(0.03, 0.1, G(0, 0, 0.11), STAHL, 6, VORN, 0.003)
    m.zylinder(0.02, 0.05, G(0, 0, 0.21), STAHL_HELL, 6, VORN, 0.002)
    m.zylinder(0.035, 0.12, G(0, -0.08, 0.01), STAHL_DUNKEL, 12, VORN, 0.006)
    m.ring(0.056, 0.006, G(0, 0, 0.06), STAHL_DUNKEL, 16, 5, VORN)
    m.fertig(verdeckung=0.4, boden=False, weite=0.08, strahlen=12)


@modell
def anzug_werkzeug_greifer():
    """Greifer: Handwurzel und drei gekrümmte Finger mit Gummikuppen."""
    m = Modell("anzug_werkzeug_greifer")
    m.zylinder(0.05, 0.07, G(0, 0, 0), STAHL_DUNKEL, 14, VORN, 0.006)
    for i in range(3):
        w = math.radians(90 + i * 120)
        c, s = math.cos(w), math.sin(w)
        m.rohr([G(0.035 * c, 0.035 * s, 0.06), G(0.075 * c, 0.075 * s, 0.13), G(0.07 * c, 0.07 * s, 0.2), G(0.03 * c, 0.03 * s, 0.26)],
               0.013, STAHL, 8, glatt=3)
        m.kugel(0.016, G(0.03 * c, 0.03 * s, 0.262), GUMMI, 8)
        m.kugel(0.018, G(0.075 * c, 0.075 * s, 0.13), STAHL_DUNKEL, 8)
    m.fertig(verdeckung=0.4, boden=False, weite=0.08, strahlen=12)


@modell
def anzug_werkzeug_taster():
    """Taster: Messkopf mit Linse im Chromring und zwei Fühlern, die Linse leuchtet."""
    m = Modell("anzug_werkzeug_taster")
    m.zylinder(0.05, 0.05, G(0, 0, 0), STAHL_DUNKEL, 14, VORN, 0.006)
    K(m, 0.13, 0.1, 0.1, 0, 0, 0.1, SCHRANK_HELL, 0.014)
    m.zylinder(0.04, 0.03, G(0, 0, 0.15), CHROM, 16, VORN, 0.005)
    m.zylinder(0.03, 0.008, G(0, 0, 0.176), L_WERKZEUG, 14, VORN, 0.0)
    for s in (-1, 1):
        m.zylinder(0.006, 0.12, G(s * 0.055, 0.03, 0.15), STAHL_HELL, 6, VORN, 0.0)
        m.kugel(0.01, G(s * 0.055, 0.03, 0.27), MESSING, 8)
    m.fertig(verdeckung=0.4, boden=False, weite=0.08, strahlen=12)


@modell
def anzug_marklampe():
    """Ein Feld der Mark-Leiter: flache Lampe hinter Rillenglas, 0,18 m breit. Ursprung = Mitte der Rückseite."""
    m = Modell("anzug_marklampe")
    K(m, 0.18, 0.18, 0.02, 0, 0, 0.01, L_MARK, 0.006)
    for o in (-1, 1):
        K(m, 0.2, 0.012, 0.03, 0, o * 0.096, 0.015, STAHL, 0.003)
    m.fertig(verdeckung=0.0, boden=False, weite=0.05, strahlen=8)


# --- Röhren für Mark II bis V und ihre Ausbausätze ---------------------------------------------------------------------

@modell
def anzug_roehre():
    """Anzugröhre: gestufter Sockel mit Lüftung und Schildfeld, Glaszylinder, Haube mit Schlauchstutzen, innen unten
    und oben ein Leuchtring, hinten zwei Holme. 3,15 m hoch, Glas 0,66 m Radius; der Anzug steht auf y = 0,34."""
    m = Modell("anzug_roehre")
    m.drehteil([(0.0, 0.0), (0.86, 0.0), (0.86, 0.1), (0.8, 0.14), (0.8, 0.28), (0.74, 0.34), (0.0, 0.34)], G(0, 0, 0), GERUEST_DUNKEL, 28)
    m.ring(0.82, 0.016, G(0, 0.21, 0), WARN, 28, 6)
    m.ring(0.6, 0.02, G(0, 0.35, 0), L_ROEHRE, 28, 6)
    m.zylinder(0.56, 0.012, G(0, 0.34, 0), GITTER, 24, fase=0.0)
    K(m, 0.34, 0.12, 0.012, 0, 0.2, 0.802, SCHWARZ, 0.003)
    for i in range(8):
        w = math.radians(22.5 + i * 45)
        if abs(math.sin(w)) > 0.95 and math.sin(w) > 0:
            continue
        K(m, 0.1, 0.03, 0.012, 0.81 * math.cos(w), 0.21, 0.81 * math.sin(w), SCHWARZ, 0.0, (0, 0, 90 - math.degrees(w)))
    m.zylinder(0.66, 2.42, G(0, 0.34, 0), GLAS_ROEHRE, 28, fase=0.0, deckel=False)
    m.drehteil([(0.0, 2.74), (0.74, 2.74), (0.8, 2.8), (0.8, 2.96), (0.62, 3.08), (0.3, 3.15), (0.0, 3.15)], G(0, 0, 0), GERUEST_DUNKEL, 28)
    m.ring(0.6, 0.02, G(0, 2.73, 0), L_ROEHRE, 28, 6)
    m.ring(0.8, 0.014, G(0, 2.88, 0), STAHL, 28, 6)
    for s in (-1, 1):
        K(m, 0.07, 2.5, 0.07, s * 0.5, 0.3, -0.56, STAHL_DUNKEL, 0.008, boden=True)
        m.zylinder(0.07, 0.1, G(s * 0.3, 3.1, -0.2), STAHL, 12, fase=0.008)
        m.rohr([G(s * 0.3, 3.2, -0.2), G(s * 0.3, 3.5, -0.3), G(s * 0.3, 3.7, -0.6), G(s * 0.3, 3.75, -0.86)], 0.05, GUMMI, 10, glatt=3)
    m.fertig(verdeckung=0.6, boden=True, weite=0.5, strahlen=20)


@modell
def anzug_mark2():
    """Ausbausatz Mark II (Schubdüsen), in den Maßen der Puppe: Tornister auf dem Rücken mit zwei Düsenglocken,
    Hüftdüsen, Wadenaggregate. Die Düsenringe glühen."""
    m = Modell("anzug_mark2")
    K(m, 0.38, 0.46, 0.16, 0, 1.52, -0.2, STAHL_DUNKEL, 0.02)
    K(m, 0.3, 0.06, 0.17, 0, 1.76, -0.2, GERUEST, 0.01)
    for s in (-1, 1):
        m.drehteil([(0.035, 0.0), (0.05, 0.03), (0.05, 0.1), (0.085, 0.22), (0.08, 0.225), (0.045, 0.1), (0.03, 0.0)],
                   G(s * 0.12, 1.3, -0.22), STAHL, 16, UNTEN)
        m.ring(0.078, 0.008, G(s * 0.12, 1.08, -0.22), L_MARK, 16, 5)
        m.zylinder(0.04, 0.16, G(s * 0.2, 1.5, -0.3), KUPFER, 10, fase=0.006)
        # Hüftdüse und Wadenaggregat
        m.zylinder(0.04, 0.09, G(s * 0.27, 1.2, -0.06), STAHL_DUNKEL, 12, UNTEN, 0.006, radius_oben=0.055)
        m.ring(0.05, 0.006, G(s * 0.27, 1.1, -0.06), L_MARK, 12, 5)
        m.polster((0.1, 0.09, 0.24), G(s * 0.115, 0.58, -0.1), STAHL_DUNKEL, rund=4.0, teilung=6)
        m.zylinder(0.03, 0.06, G(s * 0.115, 0.58, -0.11), STAHL, 10, UNTEN, 0.004, radius_oben=0.042)
        m.ring(0.038, 0.005, G(s * 0.115, 0.515, -0.11), L_MARK, 10, 5)
        m.rohr([G(s * 0.16, 1.32, -0.24), G(s * 0.2, 1.1, -0.16), G(s * 0.14, 0.84, -0.12)], 0.012, GUMMI, 6, glatt=3)
    m.fertig(verdeckung=0.5, boden=False, weite=0.15, strahlen=14)


@modell
def anzug_mark3():
    """Ausbausatz Mark III (Schulterdrohne): Schulterpanzer rechts mit Dockring und Drohnenkörper darauf, links eine
    Schulterplatte mit Antenne, am Helm das Zielgerät."""
    m = Modell("anzug_mark3")
    m.polster((0.24, 0.26, 0.1), G(0.3, 1.82, 0), STAHL_DUNKEL, rund=3.4, teilung=6)
    m.ring(0.085, 0.014, G(0.31, 1.94, 0), STAHL_HELL, 18, 6)
    m.polster((0.2, 0.22, 0.12), G(0.31, 1.96, 0), GERUEST_DUNKEL, rund=3.0, teilung=6)
    m.zylinder(0.03, 0.02, G(0.31, 2.02, 0.105), CHROM, 12, VORN, 0.004)
    m.zylinder(0.022, 0.006, G(0.31, 2.02, 0.125), L_MARK, 10, VORN, 0.0)
    for s in (-1, 1):
        m.ring(0.06, 0.01, G(0.31 + s * 0.15, 2.03, 0), STAHL, 14, 5)
    m.polster((0.22, 0.24, 0.07), G(-0.3, 1.83, 0), STAHL_DUNKEL, rund=3.4, teilung=6)
    m.zylinder(0.006, 0.4, G(-0.34, 1.9, -0.06), STAHL_HELL, 6, fase=0.0)
    m.kugel(0.012, G(-0.34, 2.31, -0.06), LACK_ROT, 8)
    K(m, 0.06, 0.05, 0.08, -0.17, 2.05, 0.1, STAHL_DUNKEL, 0.008)
    m.zylinder(0.018, 0.012, G(-0.17, 2.05, 0.14), L_MARK, 8, VORN, 0.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.12, strahlen=14)


@modell
def anzug_mark4():
    """Ausbausatz Mark IV (Schildkuppel): Emitterkragen um die Schultern, drei Finnen über dem Rücken, Kern auf der Brust."""
    m = Modell("anzug_mark4")
    m.ring(0.3, 0.03, G(0, 1.84, -0.02), STAHL_DUNKEL, 28, 8)
    m.ring(0.3, 0.012, G(0, 1.875, -0.02), L_MARK, 28, 5)
    for i, x in enumerate((-0.16, 0.0, 0.16)):
        h = 0.5 if i == 1 else 0.38
        m.platte([(-0.04, 0.0), (0.04, 0.0), (0.015, h), (-0.015, h)], 0.025, G(x - 0.0, 1.78, -0.2), STAHL_DUNKEL, (90, 0, 0))
        K(m, 0.012, h * 0.7, 0.008, x, 1.78 + h * 0.5, -0.2 + 0.006, L_MARK, 0.0)
    m.zylinder(0.075, 0.03, G(0, 1.6, 0.13), STAHL_DUNKEL, 18, VORN, 0.006)
    m.zylinder(0.05, 0.012, G(0, 1.6, 0.156), L_MARK, 16, VORN, 0.0)
    for i in range(6):
        w = math.radians(i * 60)
        m.rohr([G(0.07 * math.cos(w), 1.6 + 0.07 * math.sin(w), 0.14), G(0.13 * math.cos(w), 1.6 + 0.13 * math.sin(w), 0.135)], 0.008, KUPFER, 6)
    m.fertig(verdeckung=0.5, boden=False, weite=0.12, strahlen=14)


@modell
def anzug_mark5():
    """Ausbausatz Mark V (Überladung): Reaktortrommel quer auf dem Rücken mit glühendem Kern, Leitungen um die Rippen,
    Armschienen mit Glutschlitzen, Kamm auf dem Helm."""
    m = Modell("anzug_mark5")
    m.zylinder(0.11, 0.44, G(-0.22, 1.86, -0.24), STAHL_DUNKEL, 18, RECHTS, 0.012)
    m.zylinder(0.085, 0.3, G(-0.15, 1.86, -0.24), L_MARK, 16, RECHTS, 0.0)
    for x in (-0.16, -0.06, 0.04, 0.14):
        m.ring(0.112, 0.012, G(x, 1.86, -0.24), STAHL, 18, 5, RECHTS)
    for s in (-1, 1):
        for y in (1.62, 1.48, 1.34):
            m.rohr([G(s * 0.1, y + 0.1, -0.2), G(s * 0.25, y + 0.04, -0.08), G(s * 0.25, y, 0.08), G(s * 0.12, y - 0.02, 0.15)],
                   0.012, KUPFER, 6, glatt=3)
        m.polster((0.11, 0.12, 0.2), G(s * 0.335, 1.3, 0.0), STAHL_DUNKEL, rund=3.4, teilung=6)
        for i in range(3):
            K(m, 0.012, 0.03, 0.09, s * 0.392, 1.34 + i * 0.05, 0.0, L_MARK, 0.0)
    m.platte([(-0.13, 0.0), (0.13, 0.0), (0.06, 0.09), (-0.1, 0.05)], 0.03, G(-0.015, 2.19, 0.0), STAHL_DUNKEL, (90, 0, 90))
    K(m, 0.012, 0.02, 0.16, 0, 2.21, 0.0, L_MARK, 0.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.12, strahlen=14)


# --- Drohnen-Dock ------------------------------------------------------------------------------------------------------

@modell
def anzug_drohnendock():
    """Drohnen-Dock an der Wand: Wandplatte mit Schirm, Ausleger mit Dockring und Ladekontakten in 1,6 m Höhe (die
    Drohne sitzt bei z = 0,62), darunter der Akkuschrank; links die Ersatzteilwand mit Mantelringen und Schubfächern,
    rechts der Ladeschrank mit sechs Akkus, oben Antennenschüssel und Rundumlicht. 3,1 m breit, Rücken bei z = 0."""
    m = Modell("anzug_drohnendock")
    K(m, 1.1, 1.7, 0.06, 0, 0.9, 0.03, SCHRANK, 0.01, boden=True)
    K(m, 1.2, 0.08, 0.1, 0, 2.6, 0.05, GERUEST_DUNKEL, 0.01, boden=True)
    for s in (-1, 1):
        K(m, 0.05, 1.6, 0.09, s * 0.5, 0.95, 0.06, GERUEST_DUNKEL, 0.008, boden=True)
        K(m, 0.016, 1.3, 0.012, s * 0.5, 1.75, 0.108, L_DOCK, 0.0)
    K(m, 0.4, 0.26, 0.04, -0.2, 2.25, 0.08, STAHL_DUNKEL, 0.008)
    K(m, 0.34, 0.2, 0.01, -0.2, 2.25, 0.104, SCHIRM, 0.002)
    _uhr(m, 0.3, 2.28, 0.06, 0.06)
    for i in range(3):
        m.zylinder(0.016, 0.014, G(0.2 + i * 0.07, 2.12, 0.06), (LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT)[i], 10, VORN, 0.003)
    # Ausleger: zwei Holme, Dockring, Ladekontakte, Fangklauen
    for s in (-1, 1):
        K(m, 0.05, 0.07, 0.6, s * 0.26, 1.52, 0.33, GERUEST, 0.01)
        m.rohr([G(s * 0.26, 1.2, 0.06), G(s * 0.26, 1.34, 0.3), G(s * 0.26, 1.5, 0.5)], 0.018, STAHL, 8)
        K(m, 0.03, 0.1, 0.04, s * 0.2, 1.6, 0.62, STAHL_HELL, 0.006)
    m.ring(0.27, 0.03, G(0, 1.52, 0.62), STAHL_DUNKEL, 28, 8)
    m.ring(0.2, 0.012, G(0, 1.535, 0.62), L_DOCK, 24, 5)
    for i in range(3):
        w = math.radians(90 + i * 120)
        m.zylinder(0.014, 0.05, G(0.2 * math.cos(w), 1.53, 0.62 + 0.2 * math.sin(w)), KUPFER, 8, fase=0.003)
    m.rohr([G(0.0, 1.5, 0.36), G(0.0, 1.3, 0.2), G(0.1, 1.0, 0.12)], 0.022, GUMMI, 8, glatt=3)
    # Akkuschrank am Boden mit Kühlrippen und Griffen
    K(m, 0.9, 0.82, 0.4, 0, 0, 0.2, STAHL_DUNKEL, 0.016, boden=True)
    K(m, 0.94, 0.06, 0.44, 0, 0.82, 0.22, GERUEST, 0.008, boden=True)
    for i in range(9):
        K(m, 0.6, 0.02, 0.014, 0, 0.2 + i * 0.06, 0.404, SCHWARZ, 0.0)
    for s in (-1, 1):
        m.rohr([G(s * 0.38, 0.3, 0.4), G(s * 0.38, 0.3, 0.45), G(s * 0.38, 0.6, 0.45), G(s * 0.38, 0.6, 0.4)], 0.012, STAHL_HELL, 6)
    K(m, 0.3, 0.07, 0.012, 0, 0.76, 0.404, WARN, 0.002)
    # Flügel links: Ersatzteilwand mit zwei Mantelringen an Haken, Rotorblättern und einem Schubfachschrank
    K(m, 0.9, 1.7, 0.05, -1.05, 0.9, 0.025, SCHRANK_HELL, 0.01, boden=True)
    K(m, 0.86, 0.86, 0.36, -1.05, 0, 0.18, STAHL_DUNKEL, 0.014, boden=True)
    for i in range(3):
        K(m, 0.76, 0.22, 0.012, -1.05, 0.16 + i * 0.26, 0.364, SCHRANK_HELL, 0.006)
        K(m, 0.2, 0.025, 0.03, -1.05, 0.2 + i * 0.26, 0.38, STAHL_HELL, 0.006)
    for x, y in ((-1.25, 2.1), (-0.85, 1.7)):
        m.ring(0.105, 0.016, G(x, y, 0.08), STAHL_DUNKEL, 22, 6, VORN)
        m.ring(0.105, 0.006, G(x, y, 0.1), GERUEST, 22, 4, VORN)
        m.zylinder(0.012, 0.09, G(x, y + 0.1, 0.05), STAHL_HELL, 8, VORN, 0.0)
    for i in range(4):
        K(m, 0.03, 0.2, 0.008, -1.35 + i * 0.07, 1.42, 0.06, GUMMI, 0.0, (0, 0, 0))
    K(m, 0.34, 0.03, 0.06, -1.25, 1.3, 0.07, STAHL, 0.004)
    m.rohr([G(-0.78, 2.3, 0.07), G(-0.72, 2.0, 0.09), G(-0.8, 1.5, 0.08), G(-0.7, 1.05, 0.09)], 0.014, GUMMI, 6, glatt=3)
    # Flügel rechts: Ladeschrank mit sechs Akkus in Fächern, über jedem ein Lämpchen
    K(m, 0.9, 1.7, 0.05, 1.05, 0.9, 0.025, SCHRANK_HELL, 0.01, boden=True)
    K(m, 0.86, 0.86, 0.36, 1.05, 0, 0.18, STAHL_DUNKEL, 0.014, boden=True)
    K(m, 0.8, 0.5, 0.012, 1.05, 0.48, 0.364, GITTER, 0.0)
    K(m, 0.82, 0.9, 0.22, 1.05, 1.25, 0.14, STAHL_DUNKEL, 0.012, boden=True)
    for i in range(3):
        for k in range(2):
            x = 0.79 + i * 0.26
            y = 1.36 + k * 0.4
            K(m, 0.2, 0.28, 0.012, x, y + 0.14, 0.256, SCHWARZ, 0.0)
            K(m, 0.15, 0.2, 0.1, x, y + 0.02, 0.24, LACK_GELB if (i + k) % 3 else GERUEST, 0.01, boden=True)
            K(m, 0.07, 0.03, 0.03, x, y + 0.235, 0.26, KUPFER, 0.004)
            m.zylinder(0.012, 0.012, G(x, y + 0.31, 0.25), LAMPE_GRUEN if (i * 2 + k) % 4 else LAMPE_GELB, 8, VORN, 0.002)
    K(m, 3.1, 0.07, 0.12, 0, 2.62, 0.06, GERUEST_DUNKEL, 0.01, boden=True)
    for s in (-1, 1):
        K(m, 0.012, 1.5, 0.014, s * 1.5, 1.75, 0.03, L_DOCK, 0.0)
    # Antennenschüssel und Rundumlicht auf dem Kopfholm
    m.drehteil([(0.0, 0.0), (0.1, 0.01), (0.19, 0.06), (0.2, 0.075), (0.1, 0.025), (0.0, 0.018)], G(-1.2, 2.86, 0.14), STAHL_HELL, 18, (60, 0, 20))
    m.zylinder(0.014, 0.18, G(-1.2, 2.69, 0.1), STAHL, 8, fase=0.0)
    m.zylinder(0.05, 0.03, G(1.25, 2.69, 0.08), STAHL_DUNKEL, 12, fase=0.006)
    m.zylinder(0.04, 0.07, G(1.25, 2.72, 0.08), LAMPE_GELB, 12, fase=0.012)
    m.fertig(verdeckung=0.65, boden=True, wand=0.0, weite=0.4, strahlen=20)


@modell
def anzug_drohne():
    """Schulterdrohne: gedrungener Rumpf mit oranger Binde, vorn das Auge im Chromring, links und rechts ein Mantelring
    (der Rotor ist ein eigenes Teil), unten ein kurzer Lauf, hinten Antenne. Ursprung = Mitte, 0,66 m breit."""
    m = Modell("anzug_drohne")
    m.polster((0.24, 0.3, 0.15), G(0, -0.075, 0), GERUEST_DUNKEL, rund=3.2, teilung=8)
    K(m, 0.246, 0.03, 0.2, 0, 0.02, -0.03, GERUEST, 0.004)
    m.zylinder(0.055, 0.03, G(0, 0.0, 0.135), CHROM, 18, VORN, 0.006)
    m.zylinder(0.04, 0.008, G(0, 0.0, 0.162), L_AUGE, 16, VORN, 0.0)
    for s in (-1, 1):
        K(m, 0.1, 0.03, 0.05, s * 0.16, 0.0, 0, STAHL_DUNKEL, 0.008)
        m.ring(0.105, 0.016, G(s * 0.23, 0.0, 0), STAHL_DUNKEL, 22, 6)
        m.ring(0.105, 0.006, G(s * 0.23, 0.022, 0), GERUEST, 22, 4)
        K(m, 0.012, 0.012, 0.2, s * 0.23, -0.02, 0, STAHL, 0.0)
        m.zylinder(0.006, 0.05, G(s * 0.07, -0.13, 0.05), STAHL_HELL, 6, fase=0.0)
    m.zylinder(0.016, 0.16, G(0, -0.085, 0.02), STAHL, 10, VORN, 0.003)
    m.zylinder(0.022, 0.03, G(0, -0.085, 0.15), STAHL_DUNKEL, 10, VORN, 0.004)
    K(m, 0.05, 0.04, 0.1, 0, -0.085, -0.02, STAHL_DUNKEL, 0.006)
    m.zylinder(0.004, 0.16, G(0.06, 0.07, -0.1), STAHL_HELL, 6, (-20, 0, 0), 0.0)
    for i in range(4):
        K(m, 0.012, 0.012, 0.08, -0.06 + i * 0.04, 0.078, -0.06, SCHWARZ, 0.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.1, strahlen=14)


@modell
def anzug_drohne_rotor():
    """Rotor der Schulterdrohne: Nabe und drei Blätter, dreht um y. Ursprung = Nabe."""
    m = Modell("anzug_drohne_rotor")
    m.zylinder(0.018, 0.03, G(0, -0.015, 0), STAHL_HELL, 10, fase=0.004)
    for i in range(3):
        K(m, 0.085, 0.004, 0.026, 0.05 * math.cos(math.radians(i * 120)), 0.0, 0.05 * math.sin(math.radians(i * 120)), GUMMI, 0.0,
          (8, 0, -i * 120))
    m.fertig(verdeckung=0.0, boden=False, weite=0.05, strahlen=8)


# --- Prüfstrecke -------------------------------------------------------------------------------------------------------

@modell
def anzug_lichttor():
    """Lichttor der Prüfstrecke: zwei Pfosten auf Fußplatten, Kopfholm mit Nummernfeld, innen Leuchtleisten und je drei
    Lichtschranken. Lichte Weite 3,0 m, 2,6 m hoch, Ursprung = Mitte am Boden, die Strecke läuft längs z."""
    m = Modell("anzug_lichttor")
    for s in (-1, 1):
        x = s * 1.6
        K(m, 0.34, 0.03, 0.34, x, 0, 0, RIFFEL, 0.006, boden=True)
        K(m, 0.14, 2.56, 0.14, x, 0.03, 0, GERUEST_DUNKEL, 0.012, boden=True)
        K(m, 0.15, 0.5, 0.15, x, 0.28, 0, WARN, 0.004)
        K(m, 0.012, 1.7, 0.05, x - s * 0.074, 1.5, 0, L_TOR, 0.0)
        for y in (0.5, 1.1, 1.7):
            m.zylinder(0.022, 0.03, G(x - s * 0.07, y, 0.045), CHROM, 10, (0, -s * 90, 0), 0.004)
        K(m, 0.2, 0.012, 0.2, x, 0.0, 0, STAHL_DUNKEL, 0.0, (0, 0, 45), True)
    K(m, 3.34, 0.14, 0.14, 0, 2.59, 0, GERUEST_DUNKEL, 0.012, boden=True)
    K(m, 0.5, 0.3, 0.05, 0, 2.5, 0.08, STAHL_DUNKEL, 0.01)
    K(m, 0.42, 0.22, 0.01, 0, 2.5, 0.108, SCHWARZ, 0.002)
    m.rohr([G(-1.6, 2.76, 0), G(-0.8, 2.82, -0.04), G(0.8, 2.82, -0.04), G(1.6, 2.76, 0)], 0.016, GUMMI, 8, glatt=2)
    m.fertig(verdeckung=0.5, boden=True, weite=0.3, strahlen=16)


@modell
def anzug_prallwand():
    """Prallwand am Ende der Prüfstrecke: Stahlrahmen mit Streben nach hinten, davor sechs dicke Polster, auf den
    mittleren ein Zielring. 3,2 m breit, 2,4 m hoch, Rücken bei z = 0."""
    m = Modell("anzug_prallwand")
    K(m, 3.3, 2.4, 0.08, 0, 0, 0.12, STAHL_DUNKEL, 0.012, boden=True)
    for s in (-1, 1):
        K(m, 0.12, 2.5, 0.2, s * 1.62, 0, 0.1, GERUEST_DUNKEL, 0.014, boden=True)
        K(m, 0.13, 0.5, 0.21, s * 1.62, 0.28, 0.1, WARN, 0.004)
    K(m, 3.4, 0.12, 0.22, 0, 2.4, 0.11, GERUEST_DUNKEL, 0.012, boden=True)
    for i in range(3):
        for k in range(2):
            m.polster((1.0, 0.26, 1.12), G(-1.04 + i * 1.04, 0.08 + k * 1.16, 0.29), POLSTER, rund=5.0, teilung=8, bauch=0.02)
            for ex in (-1, 1):
                for ey in (-1, 1):
                    m.zylinder(0.02, 0.01, G(-1.04 + i * 1.04 + ex * 0.4, 0.64 + k * 1.16 + ey * 0.44, 0.41), STAHL, 8, VORN, 0.003)
    m.ring(0.36, 0.022, G(0, 1.25, 0.425), ZIFFER, 28, 4, VORN)
    m.ring(0.16, 0.02, G(0, 1.25, 0.43), LACK_ROT, 20, 4, VORN)
    m.fertig(verdeckung=0.6, boden=True, wand=0.0, weite=0.4, strahlen=20)


@modell
def anzug_zeittafel():
    """Zeittafel der Prüfstrecke: dunkler Kasten mit zwei Anzeigefeldern (die Ziffern setzt Godot), Kühlrippen oben,
    zwei Wandarme. 1,7 m breit, Ursprung = Mitte der Rückseite an der Wand."""
    m = Modell("anzug_zeittafel")
    K(m, 1.7, 0.8, 0.14, 0, 0, 0.19, STAHL_DUNKEL, 0.016)
    K(m, 1.56, 0.34, 0.01, 0, 0.17, 0.262, SCHWARZ, 0.003)
    K(m, 1.56, 0.24, 0.01, 0, -0.2, 0.262, SCHWARZ, 0.003)
    K(m, 1.74, 0.04, 0.16, 0, 0.0, 0.19, GERUEST, 0.004)
    for i in range(10):
        K(m, 0.02, 0.05, 0.1, -0.72 + i * 0.16, 0.42, 0.19, STAHL, 0.002)
    for s in (-1, 1):
        K(m, 0.06, 0.08, 0.14, s * 0.6, 0.2, 0.06, GERUEST_DUNKEL, 0.008)
        m.zylinder(0.03, 0.02, G(s * 0.79, -0.3, 0.262), (LAMPE_GRUEN if s < 0 else LAMPE_ROT), 12, VORN, 0.006)
    m.fertig(verdeckung=0.5, boden=False, wand=0.0, weite=0.2, strahlen=14)


@modell
def anzug_schubstand():
    """Schubstand: Auf einer Kufe hält ein Bock den Düsentornister (Prototyp Mark II) waagrecht, die beiden Düsenglocken
    zeigen nach +x in die Strahlhaube mit schrägem Prallblech und verrußtem Rost. Links die Druckflasche mit Leitungen,
    vorn das Pult mit Hebel und Druckuhr. Die Düsenmünder liegen bei x = 0,5, y = 1,25, z = 0,5 ± 0,13.
    3,4 m lang, Rücken bei z = 0."""
    m = Modell("anzug_schubstand")
    K(m, 3.4, 0.1, 0.9, 0, 0, 0.5, GERUEST_DUNKEL, 0.014, boden=True)
    K(m, 3.3, 0.012, 0.8, 0, 0.1, 0.5, RIFFEL, 0.002, boden=True)
    K(m, 3.4, 0.05, 0.014, 0, 0.05, 0.952, WARN, 0.002)
    # Bock: zwei A-Rahmen und die Klammer um den Tornister
    for z in (0.24, 0.76):
        for s in (-1, 1):
            m.rohr([G(-0.1 + s * 0.42, 0.1, z), G(-0.1 + s * 0.08, 1.02, z)], 0.035, GERUEST, 8)
        K(m, 0.3, 0.07, 0.07, -0.1, 1.04, z, GERUEST_DUNKEL, 0.01)
    K(m, 0.1, 0.1, 0.66, -0.1, 1.04, 0.5, GERUEST_DUNKEL, 0.01)
    K(m, 0.44, 0.5, 0.4, -0.02, 1.08, 0.5, STAHL_DUNKEL, 0.03, boden=True)
    K(m, 0.3, 0.06, 0.42, -0.02, 1.52, 0.5, GERUEST, 0.01)
    for x in (-0.18, 0.14):
        K(m, 0.05, 0.56, 0.46, x, 1.33, 0.5, STAHL, 0.008)
    for s in (-1, 1):
        z = 0.5 + s * 0.13
        m.drehteil([(0.04, 0.0), (0.06, 0.03), (0.06, 0.1), (0.1, 0.28), (0.094, 0.285), (0.052, 0.1), (0.032, 0.0)],
                   G(0.2, 1.25, z), STAHL, 18, RECHTS)
        m.ring(0.092, 0.008, G(0.485, 1.25, z), KUPFER, 18, 5, RECHTS)
        m.zylinder(0.045, 0.2, G(-0.3, 1.42, z), KUPFER, 12, RECHTS, 0.006)
    # Druckflasche mit Ventil und zwei Leitungen zum Tornister
    m.zylinder(0.17, 1.2, G(-1.3, 0.12, 0.4), GERUEST, 20, fase=0.03)
    m.zylinder(0.06, 0.1, G(-1.3, 1.32, 0.4), STAHL, 12, fase=0.008)
    m.ring(0.06, 0.01, G(-1.3, 1.46, 0.4), LACK_ROT, 14, 5)
    for y in (0.4, 1.0):
        m.ring(0.18, 0.014, G(-1.3, y, 0.4), STAHL_DUNKEL, 20, 5)
    K(m, 0.44, 0.06, 0.06, -1.3, 0.4, 0.2, STAHL_DUNKEL, 0.008)
    m.rohr([G(-1.3, 1.42, 0.4), G(-1.0, 1.6, 0.45), G(-0.6, 1.52, 0.42), G(-0.32, 1.42, 0.37)], 0.02, KUPFER, 8, glatt=3)
    m.rohr([G(-1.3, 1.42, 0.4), G(-1.0, 1.5, 0.62), G(-0.6, 1.46, 0.66), G(-0.32, 1.42, 0.63)], 0.02, KUPFER, 8, glatt=3)
    # Strahlhaube: Kasten ohne Vorderwand zur Düse hin, innen Ruß, schräges Prallblech, Abzug nach oben
    K(m, 0.06, 1.5, 0.84, 1.62, 0.1, 0.5, STAHL_DUNKEL, 0.01, boden=True)
    for z in (0.1, 0.9):
        K(m, 0.86, 1.5, 0.05, 1.22, 0.1, z, STAHL_DUNKEL, 0.01, boden=True)
    K(m, 0.9, 0.06, 0.86, 1.22, 1.6, 0.5, STAHL_DUNKEL, 0.01, boden=True)
    K(m, 0.05, 1.2, 0.74, 1.4, 0.92, 0.5, RUSS, 0.004, (0, -24, 0))
    K(m, 0.012, 1.44, 0.74, 1.585, 0.84, 0.5, RUSS, 0.0)
    for i in range(6):
        K(m, 0.02, 1.3, 0.02, 0.8, 0.85, 0.2 + i * 0.12, STAHL, 0.002)
    m.zylinder(0.16, 0.6, G(1.3, 1.66, 0.45), STAHL_DUNKEL, 16, fase=0.01)
    m.zylinder(0.2, 0.06, G(1.3, 2.26, 0.45), STAHL, 16, fase=0.01)
    K(m, 0.7, 0.24, 0.012, 1.22, 1.3, 0.932, WARN, 0.003)
    # Pult: Säule, schräge Platte, Hebel (eigenes Teil in Godot wäre zu viel: er steht), Druckuhr, Schirm
    K(m, 0.3, 0.9, 0.24, -0.75, 0.1, 0.8, SCHRANK_HELL, 0.014, boden=True)
    K(m, 0.4, 0.05, 0.34, -0.75, 1.02, 0.8, STAHL_DUNKEL, 0.01, (25, 0, 0))
    _uhr(m, -0.86, 1.0, 0.9, 0.05)
    m.zylinder(0.012, 0.16, G(-0.66, 1.03, 0.86), STAHL_HELL, 8, (20, 0, 0), 0.0)
    m.kugel(0.026, G(-0.66, 1.19, 0.92), LACK_ROT, 10)
    m.fertig(verdeckung=0.65, boden=True, wand=0.0, weite=0.5, strahlen=22)


@modell
def anzug_schubflamme():
    """Schubstrahl einer Düse: zwei ineinander steckende Kegel nach +x, 0,9 m lang. Ursprung = Düsenmund."""
    m = Modell("anzug_schubflamme")
    m.zylinder(0.075, 0.9, G(0, 0, 0), L_FLAMME, 14, RECHTS, 0.0, radius_oben=0.012, deckel=False)
    m.zylinder(0.04, 0.5, G(0.0, 0, 0), L_FLAMME, 10, RECHTS, 0.0, radius_oben=0.008, deckel=False)
    m.fertig(verdeckung=0.0, boden=False, weite=0.05, strahlen=8)


# --- Sauerstoff und Licht --------------------------------------------------------------------------------------------

@modell
def anzug_sauerstoff():
    """Sauerstoffgestell: sechs weiße Flaschen mit blauen Kappen und Ventilen im Stahlgestell, Sammelleitung mit
    Druckuhr, Kette davor, darüber ein Bord mit vier Hauben. 3,0 m breit, Rücken bei z = 0."""
    m = Modell("anzug_sauerstoff")
    K(m, 3.0, 0.1, 0.56, 0, 0, 0.28, GERUEST_DUNKEL, 0.012, boden=True)
    for s in (-1, 1):
        K(m, 0.06, 2.1, 0.5, s * 1.47, 0.1, 0.27, STAHL_DUNKEL, 0.01, boden=True)
    for y in (0.6, 1.25):
        K(m, 2.94, 0.05, 0.04, 0, y, 0.5, STAHL_DUNKEL, 0.006)
    for i in range(6):
        x = -1.15 + i * 0.46
        m.zylinder(0.16, 1.26, G(x, 0.1, 0.27), FLASCHE, 18, fase=0.04)
        m.zylinder(0.07, 0.1, G(x, 1.36, 0.27), KAPPE, 12, fase=0.02)
        m.zylinder(0.022, 0.07, G(x, 1.46, 0.27), MESSING, 8, fase=0.004)
        m.ring(0.04, 0.007, G(x, 1.55, 0.27), LACK_ROT, 12, 5)
        m.rohr([G(x, 1.5, 0.27), G(x, 1.66, 0.2), G(x, 1.74, 0.12)], 0.01, KUPFER, 6, glatt=2)
        K(m, 0.2, 0.08, 0.006, x, 0.9, 0.428, KAPPE, 0.0)
    m.zylinder(0.022, 2.7, G(-1.35, 1.74, 0.12), KUPFER, 8, RECHTS, 0.0)
    _uhr(m, 1.3, 1.9, 0.1, 0.07)
    m.rohr([G(-1.47, 1.0, 0.54), G(-0.7, 0.9, 0.56), G(0.0, 0.96, 0.56), G(0.7, 0.9, 0.56), G(1.47, 1.0, 0.54)], 0.008, STAHL_HELL, 6, glatt=3)
    K(m, 3.04, 0.04, 0.44, 0, 2.2, 0.24, STAHL, 0.008, boden=True)
    for i in range(4):
        x = -1.05 + i * 0.7
        m.polster((0.29, 0.31, 0.28), G(x, 2.24, 0.24), ANZUG, rund=3.0, teilung=6)
        m.polster((0.215, 0.022, 0.135), G(x, 2.33, 0.383), Stoff("leucht-visier", (0.3, 0.75, 0.7), 0.1, 0.0, 0.5), rund=4.0, teilung=5)
        m.ring(0.15, 0.025, G(x, 2.25, 0.24), GUMMI, 18, 6)
    m.fertig(verdeckung=0.65, boden=True, wand=0.0, weite=0.4, strahlen=20)


@modell
def anzug_lichtring():
    """Lichtring über dem Anzuggerüst: Fachwerkring von 4,2 m Durchmesser an vier Stangen, unten acht Leuchtfelder
    (leucht-birne, hängt in Godot am Netz), dazwischen kleine Strahlerköpfe. Ursprung = Mitte des Rings."""
    m = Modell("anzug_lichtring")
    m.ring(2.1, 0.05, G(0, 0.0, 0), STAHL_DUNKEL, 48, 8)
    m.ring(2.1, 0.035, G(0, 0.3, 0), STAHL_DUNKEL, 48, 6)
    m.ring(1.8, 0.035, G(0, 0.0, 0), STAHL_DUNKEL, 48, 6)
    birne = Stoff("leucht-birne", (0.85, 0.93, 1.0), 0.3, 0.0, 2.2)
    for i in range(16):
        w = math.radians(i * 22.5)
        c, s = math.cos(w), math.sin(w)
        m.rohr([G(2.1 * c, 0.0, 2.1 * s), G(2.1 * c, 0.3, 2.1 * s)], 0.018, STAHL_DUNKEL, 6)
        m.rohr([G(2.1 * c, 0.0, 2.1 * s), G(1.8 * c, 0.0, 1.8 * s)], 0.018, STAHL_DUNKEL, 6)
        if i % 2 == 0:
            K(m, 0.62, 0.035, 0.2, 1.95 * c, -0.05, 1.95 * s, STAHL_DUNKEL, 0.006, (0, 0, 90 - math.degrees(w)))
            K(m, 0.56, 0.012, 0.15, 1.95 * c, -0.072, 1.95 * s, birne, 0.0, (0, 0, 90 - math.degrees(w)))
        else:
            m.zylinder(0.07, 0.12, G(1.95 * c, -0.02, 1.95 * s), STAHL_DUNKEL, 12, UNTEN, 0.01, radius_oben=0.09)
            m.zylinder(0.07, 0.01, G(1.95 * c, -0.145, 1.95 * s), birne, 12, fase=0.0)
    for i in range(4):
        w = math.radians(45 + i * 90)
        m.zylinder(0.02, 2.0, G(2.1 * math.cos(w), 0.3, 2.1 * math.sin(w)), STAHL, 8, fase=0.0)
    m.fertig(verdeckung=0.4, boden=False, weite=0.3, strahlen=12)
