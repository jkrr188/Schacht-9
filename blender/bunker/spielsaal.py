"""Bajos Spielsaal im alten Lohntresor hinter der Tiefen Börse (maps/bunker/markt/spielsaal/): Tresortür mit Flügel,
Pokertisch mit vier Clubsesseln, Blackjack-Tisch, der Geber (ein Zombie an der Kette, Kopf und Arme einzeln beweglich),
die drei Casino-Geräte (Grubenrad, Druckkessel, Schmuggelaufzug mit Plombenkiste), Schließfachwand, Tischlampe,
Empfangspult, Barwagen und der Kristall-Chip.

Gedacht wird in den Maßen von Godot (x rechts, y oben, +z vorn), G() und K() kommen aus anzugraum.py. Was in Godot
schaltet oder umgefärbt wird, ist ein eigener Stoff:
    filz-tisch (Filz, je Tisch eine Farbe) · leder (Wulst, Sessel) · stoff-weste (Weste des Gebers, der Gäste) ·
    leucht-auge (Augen) · leucht-schirm (Glas der Tischlampe) · leucht-rad (Birnen am Grubenrad) · leucht-kessel
    (Schauglas des Druckkessels) · leucht-fach (Licht im Schmuggelaufzug) · leucht-plombe (Kristalle in der Kiste) ·
    leucht-riegel (Lampe über der Tresortür) · kristall-chip (Chip, je Wert eine Farbe) · leucht-pult (Empfangspult).

Maße, die Godot kennt (markt/spielsaal/saalplan.gd): Sitze am Pokertisch, Plätze am Blackjack-Tisch, Achse des Rads
(y = 1,5; z = 0,3), 20 Felder zu 18° (Feld 0 beginnt bei 0° = rechts, gegen den Uhrzeigersinn von vorn gesehen),
Zeiger des Kessels (Achse y = 1,95; z = 0,47; 0 % = 120° nach links, 100 % = 120° nach rechts).
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

from anzug import KUPFER
from anzugraum import G, K, VORN, RECHTS, ZIFFER, _niete
from boerse import FLASCHE_BRAUN, FLASCHE_GRUEN

FILZ = Stoff("filz-tisch", (0.04, 0.22, 0.12), 0.95, eigen=True)
WESTE = Stoff("stoff-weste", (0.07, 0.2, 0.13), 0.8, eigen=True)
HEMD = Stoff("stoff-hemd", (0.62, 0.6, 0.52), 0.9)
HOSE = Stoff("stoff-hose", (0.06, 0.06, 0.07), 0.9)
HAUT = Stoff("farbe-zombiehaut", (0.36, 0.42, 0.33), 0.85)
HAUT_DUNKEL = Stoff("farbe-zombiewunde", (0.2, 0.1, 0.09), 0.7)
FLIEGE = Stoff("stoff-fliege", (0.45, 0.05, 0.05), 0.7)
ROT = Stoff("lack-radrot", (0.6, 0.07, 0.05), 0.4, 0.1)
SCHWARZ_LACK = Stoff("lack-radschwarz", (0.03, 0.03, 0.035), 0.4, 0.1)
GRUEN = Stoff("lack-radgruen", (0.05, 0.42, 0.2), 0.4, 0.1)
ELFENBEIN = Stoff("farbe-elfenbein", (0.85, 0.8, 0.66), 0.5)
KARTE = Stoff("farbe-kartenruecken", (0.3, 0.06, 0.07), 0.6)
L_AUGE = Stoff("leucht-auge", (0.75, 1.0, 0.45), 0.3, 0.0, 2.2)
L_SCHIRM = Stoff("leucht-schirm", (0.1, 0.5, 0.25), 0.3, 0.0, 0.7)
L_BIRNE = Stoff("leucht-birne", (1.0, 0.8, 0.55), 0.3, 0.0, 3.0)
L_RAD = Stoff("leucht-rad", (1.0, 0.72, 0.32), 0.3, 0.0, 2.4)
L_KESSEL = Stoff("leucht-kessel", (0.5, 0.95, 0.85), 0.3, 0.0, 1.8)
L_FACH = Stoff("leucht-fach", (1.0, 0.7, 0.35), 0.3, 0.0, 1.6)
L_PLOMBE = Stoff("leucht-plombe", (0.55, 0.95, 0.9), 0.3, 0.0, 2.2)
L_RIEGEL = Stoff("leucht-riegel", (1.0, 0.2, 0.08), 0.3, 0.0, 2.0)
L_PULT = Stoff("leucht-pult", (1.0, 0.75, 0.4), 0.3, 0.0, 1.4)
CHIP = Stoff("kristall-chip", (0.45, 0.9, 0.85), 0.2, 0.0, 0.5, eigen=True)
GURT_LEDER = Stoff("farbe-gurt", (0.18, 0.1, 0.05), 0.6)
GLAS_GRUEN = Stoff("glas-gruen", (0.1, 0.5, 0.25), 0.1, 0.0, 0.0, 0.45)

POKER_X = 1.5          ## halbe Länge des Pokertischs
POKER_Z = 0.82         ## halbe Tiefe
TISCH_Y = 0.8          ## Oberkante Filz
BJ_RADIUS = 1.5        ## Bogen des Blackjack-Tischs
RAD_ACHSE = (1.5, 0.3)   ## y, z
RAD_RADIUS = 0.78
RAD_FELDER = 20
KESSEL_ZEIGER = (1.95, 0.47)


def _stadion(hx: float, hz: float, n: int = 14) -> list:
    """Umriss einer Rennbahn (x, y in Blender), gegen den Uhrzeigersinn."""
    r = hz
    a = hx - r
    p = []
    for i in range(n + 1):
        w = -math.pi / 2 + math.pi * i / n
        p.append((a + r * math.cos(w), r * math.sin(w)))
    for i in range(n + 1):
        w = math.pi / 2 + math.pi * i / n
        p.append((-a + r * math.cos(w), r * math.sin(w)))
    return p


def _halbmond(r: float, hinten: float, n: int = 22) -> list:
    """Halbkreis nach vorn (+z in Godot = −y in Blender), gerade Kante hinten bei z = −hinten."""
    p = [(r, hinten)]
    p += [(-r, hinten)]
    for i in range(n + 1):
        w = math.pi + math.pi * i / n
        p.append((r * math.cos(w), r * math.sin(w)))
    return p


def _chipreihe(m: Modell, x: float, y: float, z: float, anzahl: int, s: Stoff, laengs: bool = True) -> None:
    """Liegende Rolle Chips im Tablett."""
    for i in range(anzahl):
        d = i * 0.0075
        m.zylinder(0.021, 0.0065, G(x, y + 0.021, z + d) if laengs else G(x + d, y + 0.021, z), s, 6, VORN if laengs else RECHTS, 0.001)


def _tablett(m: Modell, x: float, z: float, y: float = TISCH_Y) -> None:
    """Chiptablett des Gebers: Stahlwanne mit fünf Rollen."""
    K(m, 0.3, 0.012, 0.24, x, y, z, STAHL_DUNKEL, 0.004, boden=True)
    for s in (-1, 1):
        K(m, 0.012, 0.03, 0.24, x + s * 0.15, y, z, STAHL_DUNKEL, 0.003, boden=True)
    farben = (Stoff("kristall-tuerkis", (0.3, 0.85, 0.8), 0.25), Stoff("kristall-violett", (0.6, 0.4, 0.95), 0.25),
              Stoff("kristall-bernstein", (0.95, 0.6, 0.15), 0.25))
    for i in range(5):
        _chipreihe(m, x - 0.112 + i * 0.056, y + 0.012, z - 0.1, 14 + (i * 7) % 12, farben[i % 3])


def _schlitten(m: Modell, x: float, z: float, y: float = TISCH_Y) -> None:
    """Kartenschlitten: schräger Kasten aus Messing und dunklem Holz, vorn schaut eine Karte heraus."""
    K(m, 0.11, 0.075, 0.2, x, y, z, HOLZ_DUNKEL, 0.008, boden=True)
    K(m, 0.115, 0.012, 0.205, x, y + 0.075, z, MESSING, 0.004, boden=True)
    K(m, 0.07, 0.004, 0.1, x, y + 0.012, z + 0.12, KARTE, 0.001, (-12, 0, 0))
    K(m, 0.115, 0.03, 0.012, x, y, z + 0.1, MESSING, 0.004, boden=True)


# --- Tische ----------------------------------------------------------------------------------------------------------

@modell
def saal_pokertisch():
    """Pokertisch, Rennbahn 3,0 × 1,64 m. Der Geber steht hinten (z = −1,05), die vier Sitze vorn im Bogen. Filz auf
    0,8 m, Lederwulst mit vier Messingringen für Gläser, davor Kartenschlitten und Chiptablett des Gebers. Zwei
    gedrechselte Säulen auf einer Fußplatte aus Grubenschienen."""
    m = Modell("saal_pokertisch")
    for s in (-1, 1):
        x = s * 0.72
        m.drehteil([(0.0, 0.0), (0.3, 0.0), (0.3, 0.03), (0.12, 0.09), (0.09, 0.2), (0.14, 0.34), (0.09, 0.5), (0.13, 0.6),
                    (0.2, 0.66), (0.0, 0.66)], G(x, 0, 0), HOLZ_DUNKEL, 20)
        m.ring(0.125, 0.014, G(x, 0.34, 0), MESSING, 20, 8)
        m.ring(0.3, 0.012, G(x, 0.035, 0), MESSING, 24, 8)
    K(m, 1.5, 0.07, 0.09, 0, 0.06, 0, STAHL_DUNKEL, 0.012)
    m.rohr([G(-0.72, 0.2, 0), G(0.72, 0.2, 0)], 0.022, MESSING, 10)
    m.platte(_stadion(POKER_X - 0.06, POKER_Z - 0.06), 0.13, G(0, 0.64, 0), HOLZ_DUNKEL, fase=0.012)
    m.platte(_stadion(POKER_X, POKER_Z), 0.075, G(0, 0.765, 0), LEDER, fase=0.03)
    m.platte(_stadion(POKER_X - 0.15, POKER_Z - 0.15), 0.02, G(0, 0.8245, 0), MESSING, fase=0.003)
    m.platte(_stadion(POKER_X - 0.165, POKER_Z - 0.165), 0.02, G(0, 0.8255, 0), HOLZ_DUNKEL, fase=0.0)
    m.platte(_stadion(POKER_X - 0.17, POKER_Z - 0.17), 0.012, G(0, TISCH_Y + 0.036, 0), FILZ, fase=0.0)
    # die Wulst liegt höher als der Filz: der Filz sitzt in der Mulde
    for x, z in ((-1.17, 0.5), (-0.42, 0.745), (0.42, 0.745), (1.17, 0.5), (0.55, -0.745), (-0.55, -0.745)):
        m.zylinder(0.047, 0.012, G(x, 0.832, z), MESSING, 16, fase=0.004)
        m.zylinder(0.038, 0.004, G(x, 0.842, z), STAHL_DUNKEL, 16, fase=0.0)
    y = TISCH_Y + 0.048
    _tablett(m, 0.0, -0.42, y)
    _schlitten(m, -0.4, -0.45, y)
    K(m, 0.09, 0.014, 0.13, 0.36, y, -0.48, STAHL_DUNKEL, 0.004, boden=True)      # Ablage
    for i in range(3):
        K(m, 0.064, 0.0025, 0.09, 0.36 + i * 0.002, y + 0.014 + i * 0.0025, -0.48, KARTE, 0.0006, (0, 0, i * 4.0), boden=True)
    m.fertig(verdeckung=0.7, boden=True, weite=0.5, strahlen=24)


@modell
def saal_blackjacktisch():
    """Blackjack-Tisch: Halbmond mit Radius 1,5 m nach vorn, der Geber steht hinten an der geraden Kante (z = −0,75).
    Korpus aus dunklem Holz mit Messing-Fußstange, Lederwulst am Bogen, vier Messingringe für die Einsätze auf
    Radius 0,98 (Winkel ±22°, ±64° von vorn), Kartenschlitten links, Ablage rechts, Chiptablett in der Mitte."""
    m = Modell("saal_blackjacktisch")
    m.platte(_halbmond(BJ_RADIUS - 0.34, 0.3), 0.7, G(0, 0, 0), HOLZ_DUNKEL, fase=0.015)
    m.platte(_halbmond(BJ_RADIUS - 0.3, 0.32), 0.05, G(0, 0, 0), STAHL_DUNKEL, fase=0.01)
    for i in range(7):
        w = math.radians(-78 + i * 26)
        x, z = (BJ_RADIUS - 0.335) * math.sin(w), (BJ_RADIUS - 0.335) * math.cos(w)
        K(m, 0.1, 0.5, 0.02, x, 0.12, z, HOLZ, 0.006, (0, 0, -math.degrees(w)), boden=True)
    punkte = []
    for i in range(13):
        w = math.radians(-84 + i * 14)
        punkte.append(G((BJ_RADIUS - 0.2) * math.sin(w), 0.16, (BJ_RADIUS - 0.2) * math.cos(w)))
    m.rohr(punkte, 0.02, MESSING, 8)
    for i in (0, 4, 8, 12):
        w = math.radians(-84 + i * 14)
        m.rohr([G((BJ_RADIUS - 0.2) * math.sin(w), 0.16, (BJ_RADIUS - 0.2) * math.cos(w)),
                G((BJ_RADIUS - 0.33) * math.sin(w), 0.16, (BJ_RADIUS - 0.33) * math.cos(w))], 0.014, MESSING, 6)
    m.platte(_halbmond(BJ_RADIUS, 0.42), 0.075, G(0, 0.7, 0), LEDER, fase=0.03)
    m.platte(_halbmond(BJ_RADIUS - 0.14, 0.4), 0.02, G(0, 0.7595, 0), MESSING, fase=0.003)
    m.platte(_halbmond(BJ_RADIUS - 0.155, 0.385), 0.012, G(0, TISCH_Y - 0.03, 0), FILZ, fase=0.0)
    y = TISCH_Y - 0.018
    for w_grad in (-64, -22, 22, 64):
        w = math.radians(w_grad)
        m.ring(0.085, 0.006, G(0.98 * math.sin(w), y + 0.002, 0.98 * math.cos(w)), MESSING, 24, 6)
    _tablett(m, 0.0, -0.18, y)
    _schlitten(m, -0.55, -0.16, y)
    K(m, 0.1, 0.05, 0.14, 0.55, y, -0.2, STAHL_DUNKEL, 0.006, boden=True)
    K(m, 0.07, 0.006, 0.1, 0.55, y + 0.05, -0.2, KARTE, 0.001, boden=True)
    K(m, 0.3, 0.012, 0.1, 0, y, 0.2, MESSING, 0.003, boden=True)              # Schild „Bank zieht bis 16“
    m.fertig(verdeckung=0.7, boden=True, weite=0.5, strahlen=24)


@modell
def saal_sessel():
    """Clubsessel am Pokertisch: Sitz auf 0,47 m, niedrige runde Lehne, Armlehnen, Messingnägel, vier Holzfüße.
    Wer sitzt, schaut nach +z."""
    m = Modell("saal_sessel")
    for x in (-0.24, 0.24):
        for z in (-0.22, 0.24):
            m.zylinder(0.028, 0.2, G(x, 0, z), HOLZ_DUNKEL, 8, radius_oben=0.04)
            m.zylinder(0.03, 0.02, G(x, 0, z), MESSING, 8, fase=0.004)
    K(m, 0.6, 0.12, 0.58, 0, 0.2, 0, HOLZ_DUNKEL, 0.02, boden=True)
    m.polster((0.54, 0.52, 0.17), G(0, 0.31, 0.03), LEDER, 4.0, bauch=0.02)
    m.polster((0.62, 0.16, 0.52), G(0, 0.36, -0.27), LEDER, 3.2, dreh=(8, 0, 0))
    for s in (-1, 1):
        m.polster((0.13, 0.56, 0.34), G(s * 0.3, 0.3, -0.02), LEDER, 3.2)
        m.zylinder(0.07, 0.1, G(s * 0.3, 0.64, 0.2), LEDER, 12, VORN, 0.02)
        for i in range(5):
            _niete(m, s * 0.3, 0.36 + i * 0.05, 0.265, 0.008, MESSING)
    m.fertig(verdeckung=0.75, boden=True, weite=0.4, strahlen=24)


# --- Der Geber und die Stammgäste ------------------------------------------------------------------------------------

def _glied(m: Modell, a: tuple, b: tuple, dicke: float, s: Stoff) -> None:
    """Kantiges Glied von a nach b (Godot-Maße)."""
    m.rohr([G(*a), G(*b)], dicke, s, 4)


def _kette(m: Modell, a: tuple, b: tuple, glieder: int, durchhang: float = 0.0, s: Stoff = STAHL) -> None:
    for i in range(glieder):
        t = (i + 0.5) / glieder
        p = [a[j] + (b[j] - a[j]) * t for j in range(3)]
        p[1] -= durchhang * 4.0 * t * (1.0 - t)
        m.ring(0.022, 0.006, G(*p), s, 8, 5, (0, 90, 0) if i % 2 else (90, 0, 0))


def _rumpf(m: Modell, sitzt: bool) -> None:
    """Kantiger Zombie in Hemd und Weste bis zum Hals (Schultern auf 1,42 bzw. sitzend 1,1; x = ±0,25)."""
    y0 = 0.5 if sitzt else 0.82
    if sitzt:
        for s in (-1, 1):
            K(m, 0.16, 0.15, 0.44, s * 0.11, 0.47, 0.2, HOSE, 0.02, boden=True)
            K(m, 0.14, 0.46, 0.14, s * 0.11, 0.02, 0.38, HOSE, 0.02, boden=True)
            K(m, 0.15, 0.07, 0.27, s * 0.11, 0, 0.42, SCHWARZ, 0.015, boden=True)
    else:
        for s in (-1, 1):
            K(m, 0.17, 0.8, 0.19, s * 0.11, 0.04, 0, HOSE, 0.02, boden=True)
            K(m, 0.18, 0.08, 0.3, s * 0.11, 0, 0.04, SCHWARZ, 0.015, boden=True)
    K(m, 0.4, 0.14, 0.24, 0, y0 - 0.02, 0, HOSE, 0.02, boden=True)
    K(m, 0.44, 0.52, 0.27, 0, y0 + 0.1, 0, WESTE, 0.03, boden=True)
    K(m, 0.18, 0.5, 0.02, 0, y0 + 0.12, 0.132, HEMD, 0.004, boden=True)
    for i in range(4):
        m.zylinder(0.014, 0.008, G(0.065, y0 + 0.17 + i * 0.09, 0.136), MESSING, 8, VORN, 0.002)
    for s in (-1, 1):
        K(m, 0.13, 0.11, 0.25, s * 0.25, y0 + 0.5, 0, HEMD, 0.03, boden=True)
        K(m, 0.07, 0.4, 0.012, s * 0.155, y0 + 0.2, 0.137, WESTE, 0.004, (0, 0, s * 7.0), boden=True)
    K(m, 0.13, 0.08, 0.13, 0, y0 + 0.6, 0, HAUT, 0.02, boden=True)
    K(m, 0.2, 0.03, 0.2, 0, y0 + 0.6, 0, HEMD, 0.008, boden=True)
    for s in (-1, 1):
        K(m, 0.075, 0.05, 0.02, s * 0.05, y0 + 0.555, 0.12, FLIEGE, 0.008, (0, 0, s * 14.0))
    K(m, 0.03, 0.035, 0.025, 0, y0 + 0.555, 0.122, FLIEGE, 0.006)


@modell
def saal_geber():
    """Der Geber ohne Kopf und Arme: Zombie in Hose, Hemd, Weste und Fliege, steht hinter dem Tisch. Um den Hals ein
    Eisenkragen mit Kette zum Bodenring hinter ihm, Fußeisen. Schultern bei (±0,25; 1,42; 0), Hals bei (0; 1,5; 0)."""
    m = Modell("saal_geber")
    _rumpf(m, False)
    m.ring(0.085, 0.016, G(0, 1.47, 0), STAHL_DUNKEL, 14, 6)
    _kette(m, (0, 1.45, -0.09), (0, 0.05, -0.55), 22, 0.12)
    m.ring(0.07, 0.014, G(0, 0.03, -0.55), STAHL_DUNKEL, 12, 6, (90, 0, 0))
    K(m, 0.2, 0.02, 0.2, 0, 0, -0.55, STAHL_DUNKEL, 0.004, boden=True)
    for s in (-1, 1):
        m.ring(0.105, 0.016, G(s * 0.11, 0.14, 0.0), STAHL_DUNKEL, 12, 6)
    _kette(m, (-0.11, 0.14, 0.1), (0.11, 0.14, 0.1), 5, 0.03)
    m.fertig(verdeckung=0.75, boden=True, weite=0.4, strahlen=24)


@modell
def saal_gast():
    """Stammgast im Sessel, ohne Kopf und Arme: sitzender Zombie in Weste. Schultern bei (±0,25; 1,1; 0)."""
    m = Modell("saal_gast")
    _rumpf(m, True)
    m.fertig(verdeckung=0.75, boden=True, weite=0.4, strahlen=24)


@modell
def saal_geber_kopf():
    """Kopf des Gebers, Ursprung am Hals: kantiger Schädel, Maulkorb aus Stahlbügeln mit Lederriemen, grüner
    Augenschirm, zwei glimmende Augen, eine Wunde an der Schläfe."""
    m = Modell("saal_geber_kopf")
    K(m, 0.23, 0.24, 0.24, 0, 0.02, 0, HAUT, 0.03, boden=True)
    K(m, 0.19, 0.07, 0.03, 0, 0.03, 0.12, HAUT, 0.012, boden=True)
    K(m, 0.08, 0.07, 0.012, -0.08, 0.15, 0.118, HAUT_DUNKEL, 0.004)
    K(m, 0.012, 0.1, 0.1, 0.116, 0.13, 0.02, HAUT_DUNKEL, 0.004)
    for s in (-1, 1):
        K(m, 0.045, 0.03, 0.012, s * 0.055, 0.165, 0.121, L_AUGE, 0.004)
        K(m, 0.03, 0.07, 0.07, s * 0.122, 0.12, -0.01, HAUT, 0.01)
    K(m, 0.035, 0.05, 0.03, 0, 0.11, 0.13, HAUT, 0.008)
    # Maulkorb
    for x in (-0.085, -0.03, 0.03, 0.085):
        m.rohr([G(x, 0.1, 0.125), G(x, 0.07, 0.175), G(x, 0.02, 0.165), G(x, 0.005, 0.12)], 0.005, STAHL_HELL, 5)
    for y in (0.025, 0.065):
        m.rohr([G(-0.1, y, 0.12), G(-0.09, y, 0.17), G(0.09, y, 0.17), G(0.1, y, 0.12)], 0.005, STAHL_HELL, 5)
    K(m, 0.245, 0.03, 0.255, 0, 0.09, 0, GURT_LEDER, 0.006)
    K(m, 0.03, 0.2, 0.255, 0, 0.09, 0, GURT_LEDER, 0.006, boden=True)
    # Augenschirm
    K(m, 0.25, 0.035, 0.26, 0, 0.215, 0, GURT_LEDER, 0.006)
    m.platte([(-0.13, 0.0), (0.13, 0.0), (0.1, 0.12), (-0.1, 0.12)], 0.006, G(0, 0.2, 0.12), GLAS_GRUEN, (-18, 0, 180), 0.001)
    for i in range(5):
        K(m, 0.012, 0.05, 0.012, -0.08 + i * 0.04, 0.26, -0.05 + (i % 2) * 0.05, HAUT_DUNKEL, 0.003, (i * 9.0, 0, i * 7.0 - 14))
    m.fertig(verdeckung=0.6, boden=False, weite=0.3, strahlen=20)




def _arm(name: str, s: int) -> None:
    """Arm, Ursprung in der Schulter: Oberarm nach unten vorn, Unterarm nach vorn zur Tischkante, Hand mit vier
    Fingern. Hemdärmel hochgekrempelt, Ärmelhalter aus Messing, Handeisen mit drei Kettengliedern."""
    m = Modell(name)
    ell = (s * 0.03, -0.27, 0.1)
    hand = (-s * 0.05, -0.5, 0.42)
    _glied(m, (0, 0, 0), ell, 0.07, HEMD)
    _glied(m, ell, (ell[0] * 0.4 + hand[0] * 0.6, ell[1] * 0.4 + hand[1] * 0.6, ell[2] * 0.4 + hand[2] * 0.6), 0.064, HEMD)
    _glied(m, (ell[0] * 0.45 + hand[0] * 0.55, ell[1] * 0.45 + hand[1] * 0.55, ell[2] * 0.45 + hand[2] * 0.55), hand, 0.05, HAUT)
    m.ring(0.075, 0.008, G(ell[0] * 0.6, ell[1] * 0.6, ell[2] * 0.6), MESSING, 10, 5, (20, 0, 0))
    m.ring(0.058, 0.012, G(hand[0], hand[1] + 0.03, hand[2] - 0.04), STAHL_DUNKEL, 10, 5, (50, 0, 0))
    K(m, 0.09, 0.035, 0.1, hand[0], hand[1] - 0.012, hand[2] + 0.05, HAUT, 0.012)
    for i in range(4):
        K(m, 0.018, 0.022, 0.07, hand[0] - 0.036 + i * 0.024, hand[1] - 0.02, hand[2] + 0.125, HAUT, 0.006, (12, 0, 0))
    K(m, 0.022, 0.024, 0.06, hand[0] + s * -0.055, hand[1] - 0.015, hand[2] + 0.06, HAUT, 0.006, (0, 0, -s * 35.0))
    K(m, 0.02, 0.01, 0.03, hand[0] + 0.02, hand[1] + 0.008, hand[2] + 0.07, HAUT_DUNKEL, 0.003)
    m.fertig(verdeckung=0.5, boden=False, weite=0.3, strahlen=16)


@modell
def saal_geber_arm_r():
    _arm("saal_geber_arm_r", -1)


@modell
def saal_geber_arm_l():
    _arm("saal_geber_arm_l", 1)


# --- Casino-Geräte ---------------------------------------------------------------------------------------------------

@modell
def saal_rad():
    """Gestell des Grubenrads: Bock aus zwei Grubenstempeln mit Querhaupt, Achse bei y = 1,5 und z = 0,3, oben der
    Zeiger (Lederzunge an einer Messingfeder), ringsum ein Kranz Birnen, unten ein Münzbrett. Rücken bei z = 0."""
    m = Modell("saal_rad")
    K(m, 1.9, 0.1, 0.7, 0, 0, 0.35, STAHL_DUNKEL, 0.015, boden=True)
    for s in (-1, 1):
        K(m, 0.14, 2.5, 0.14, s * 0.86, 0.1, 0.12, HOLZ_DUNKEL, 0.015, boden=True)
        K(m, 0.18, 0.1, 0.18, s * 0.86, 0.1, 0.12, MESSING, 0.012, boden=True)
        _glied(m, (s * 0.86, 0.2, 0.2), (s * 0.86, 0.9, 0.62), 0.04, STAHL_DUNKEL)
    K(m, 1.9, 0.16, 0.16, 0, 2.5, 0.12, HOLZ_DUNKEL, 0.015, boden=True)
    K(m, 1.86, 2.3, 0.03, 0, 0.2, 0.03, HOLZ, 0.006, boden=True)
    m.zylinder(0.05, 0.3, G(0, RAD_ACHSE[0], 0.04), STAHL, 14, VORN)
    m.zylinder(0.12, 0.04, G(0, RAD_ACHSE[0], 0.04), STAHL_DUNKEL, 16, VORN)
    # Zeiger
    K(m, 0.1, 0.12, 0.26, 0, 2.44, 0.3, MESSING, 0.012)
    K(m, 0.05, 0.2, 0.012, 0, RAD_ACHSE[0] + RAD_RADIUS + 0.03, 0.4, GURT_LEDER, 0.004)
    # Birnenkranz
    for i in range(18):
        w = math.radians(i * 20 + 10)
        x, y = 0.96 * math.cos(w), RAD_ACHSE[0] + 0.96 * math.sin(w)
        if abs(x) < 0.84 and y < 2.5:
            m.zylinder(0.022, 0.02, G(x, y, 0.045), MESSING, 8, VORN, 0.003)
            m.kugel(0.026, G(x, y, 0.085), L_RAD, 8)
    # Münzbrett mit drei Mulden (Rot, Schwarz, Bajo)
    K(m, 1.2, 0.06, 0.34, 0, 0.84, 0.62, HOLZ_DUNKEL, 0.012, boden=True)
    K(m, 1.22, 0.02, 0.02, 0, 0.9, 0.79, MESSING, 0.006)
    for x, s in ((-0.38, ROT), (0.0, GRUEN), (0.38, SCHWARZ_LACK)):
        m.zylinder(0.11, 0.012, G(x, 0.9, 0.62), s, 20, fase=0.003)
        m.ring(0.11, 0.008, G(x, 0.912, 0.62), MESSING, 20, 6)
    for s in (-1, 1):
        _glied(m, (s * 0.5, 0.86, 0.6), (s * 0.5, 0.3, 0.2), 0.03, STAHL_DUNKEL)
    m.fertig(verdeckung=0.7, boden=True, wand=0.0, weite=0.5, strahlen=24)


@modell
def saal_rad_scheibe():
    """Scheibe des Grubenrads, Ursprung in der Achse, dreht um z. 20 Felder zu 18°: Feld 0 und 10 grün (Bajo), die
    anderen abwechselnd rot und schwarz (9 und 9). An jeder Feldgrenze ein Messingstift, in der Mitte die Nabe mit
    Kristall."""
    m = Modell("saal_rad_scheibe")
    r = RAD_RADIUS
    m.zylinder(r, 0.05, G(0, 0, -0.025), HOLZ_DUNKEL, 40, VORN, 0.008)
    m.ring(r - 0.01, 0.014, G(0, 0, 0.028), MESSING, 40, 6, VORN)
    for i in range(RAD_FELDER):
        a, b = math.radians(i * 18 + 0.8), math.radians((i + 1) * 18 - 0.8)
        mitte = (a + b) / 2
        s = GRUEN if i % 10 == 0 else ((ROT if i % 2 else SCHWARZ_LACK) if i < 10 else (SCHWARZ_LACK if i % 2 else ROT))
        ri, ra = 0.2, r - 0.04
        m.platte([(ri * math.cos(a), ri * math.sin(a)), (ra * math.cos(a), ra * math.sin(a)), (ra * math.cos(mitte), ra * math.sin(mitte)),
                  (ra * math.cos(b), ra * math.sin(b)), (ri * math.cos(b), ri * math.sin(b))], 0.008, G(0, 0, 0.024), s, VORN, 0.001)
        w = math.radians(i * 18)
        m.zylinder(0.012, 0.07, G((r - 0.03) * math.cos(w), (r - 0.03) * math.sin(w), 0.02), MESSING, 6, VORN, 0.003)
        # Zeichen im Feld: Elfenbeinpunkt (rot/schwarz) oder Kristall (Bajo)
        if i % 10 == 0:
            m.zylinder(0.045, 0.01, G(0.56 * math.cos(mitte), 0.56 * math.sin(mitte), 0.03), CHIP, 6, VORN, 0.002)
        else:
            m.zylinder(0.02, 0.006, G(0.6 * math.cos(mitte), 0.6 * math.sin(mitte), 0.03), ELFENBEIN, 8, VORN, 0.001)
    m.zylinder(0.19, 0.03, G(0, 0, 0.022), MESSING, 24, VORN, 0.008)
    m.zylinder(0.09, 0.05, G(0, 0, 0.05), STAHL_DUNKEL, 6, VORN, 0.01)
    m.zylinder(0.06, 0.02, G(0, 0, 0.1), CHIP, 6, VORN, 0.006)
    m.fertig(verdeckung=0.4, boden=False, weite=0.3, strahlen=16)


@modell
def saal_kessel():
    """Druckkessel „Grubendruck“: stehender Kupferkessel (Radius 0,42; bis 1,5 m) auf drei Füßen mit Nietbändern,
    Feuertür, Schauglas mit Kristallschlamm (leucht-kessel), rechts das Ablassrohr mit Platz für das Handrad
    (x = 0,62; y = 1,1; z = 0,2), obenauf die große Druckuhr (Achse y = 1,95; z = 0,47) mit grünem, gelbem und rotem
    Bogen, Sicherheitsventil mit Pfeife, vorn die Auszahlschale. Blick nach +z."""
    m = Modell("saal_kessel")
    for i in range(3):
        w = math.radians(i * 120 + 90)
        _glied(m, (0.34 * math.cos(w), 0.3, 0.34 * math.sin(w)), (0.46 * math.cos(w), 0, 0.46 * math.sin(w)), 0.05, STAHL_DUNKEL)
    m.drehteil([(0.0, 0.22), (0.3, 0.24), (0.42, 0.36), (0.42, 1.3), (0.34, 1.44), (0.16, 1.5), (0.0, 1.5)], G(0, 0, 0), KUPFER, 28)
    for y in (0.42, 0.86, 1.28):
        m.ring(0.425, 0.014, G(0, y, 0), MESSING, 28, 6)
        for i in range(14):
            w = math.radians(i * 360 / 14)
            m.kugel(0.012, G(0.438 * math.cos(w), y, 0.438 * math.sin(w)), MESSING, 6)
    K(m, 0.3, 0.24, 0.06, 0, 0.44, 0.41, STAHL_DUNKEL, 0.02, boden=True)
    K(m, 0.2, 0.03, 0.02, 0, 0.5, 0.445, L_KESSEL, 0.004)
    m.zylinder(0.02, 0.05, G(0.11, 0.56, 0.44), MESSING, 8, VORN)
    # Schauglas
    K(m, 0.12, 0.44, 0.05, -0.2, 0.78, 0.375, MESSING, 0.012, boden=True)
    K(m, 0.07, 0.38, 0.03, -0.2, 0.81, 0.395, L_KESSEL, 0.006, boden=True)
    K(m, 0.075, 0.4, 0.01, -0.2, 0.8, 0.412, GLAS, 0.0, boden=True)
    # Ablassrohr mit Flansch für das Handrad
    m.rohr([G(0.38, 1.1, 0.05), G(0.62, 1.1, 0.05), G(0.62, 1.1, 0.18)], 0.045, KUPFER, 10)
    m.zylinder(0.075, 0.03, G(0.62, 1.1, 0.16), MESSING, 12, VORN, 0.006)
    m.rohr([G(0.62, 1.06, 0.05), G(0.62, 0.72, 0.05), G(0.62, 0.72, 0.5)], 0.03, KUPFER, 8)
    m.zylinder(0.045, 0.05, G(0.62, 0.72, 0.5), MESSING, 10, VORN, 0.01)
    # Druckuhr
    m.zylinder(0.05, 0.3, G(0, 1.48, 0.2), KUPFER, 10)
    m.rohr([G(0, 1.75, 0.2), G(0, 1.95, 0.2), G(0, 1.95, 0.36)], 0.04, KUPFER, 10)
    m.zylinder(0.34, 0.09, G(0, KESSEL_ZEIGER[0], 0.36), MESSING, 32, VORN, 0.02)
    m.zylinder(0.3, 0.01, G(0, KESSEL_ZEIGER[0], 0.446), ZIFFER, 32, VORN, 0.0)
    for i in range(25):
        wert = i / 24.0
        w = math.radians(120 - 240 * wert)
        s = Stoff("lack-uhrrot", (0.75, 0.08, 0.05), 0.5) if wert >= 0.9 else (
            Stoff("lack-uhrgelb", (0.9, 0.6, 0.1), 0.5) if wert >= 0.65 else Stoff("lack-uhrgruen", (0.15, 0.45, 0.2), 0.5))
        K(m, 0.05 if i % 4 else 0.07, 0.026, 0.006, -0.25 * math.sin(w), KESSEL_ZEIGER[0] + 0.25 * math.cos(w), 0.458, s, 0.002,
          (0, 0, 0))
    m.zylinder(0.035, 0.03, G(0, KESSEL_ZEIGER[0], 0.45), MESSING, 12, VORN, 0.006)
    # Sicherheitsventil und Pfeife
    m.zylinder(0.035, 0.22, G(-0.2, 1.46, -0.05), MESSING, 10)
    m.zylinder(0.05, 0.1, G(-0.2, 1.68, -0.05), MESSING, 10, radius_oben=0.02)
    m.rohr([G(-0.2, 1.6, -0.05), G(-0.36, 1.66, -0.05)], 0.012, STAHL_HELL, 6)
    m.kugel(0.035, G(-0.38, 1.67, -0.05), STAHL_DUNKEL, 8)
    # Auszahlschale
    m.drehteil([(0.0, 0.0), (0.16, 0.0), (0.2, 0.05), (0.19, 0.055), (0.15, 0.012), (0.0, 0.012)], G(0.62, 0.6, 0.5), MESSING, 18)
    m.zylinder(0.02, 0.6, G(0.62, 0, 0.5), STAHL_DUNKEL, 8)
    m.zylinder(0.14, 0.02, G(0.62, 0, 0.5), STAHL_DUNKEL, 14)
    m.fertig(verdeckung=0.7, boden=True, weite=0.5, strahlen=24)


@modell
def saal_kessel_zeiger():
    """Zeiger der Druckuhr, Ursprung in der Achse, zeigt nach oben, dreht um z."""
    m = Modell("saal_kessel_zeiger")
    m.platte([(-0.014, -0.06), (0.014, -0.06), (0.004, 0.25), (-0.004, 0.25)], 0.005, G(0, 0, 0), LACK_ROT, VORN, 0.001)
    m.zylinder(0.022, 0.012, G(0, 0, 0), STAHL_DUNKEL, 10, VORN, 0.003)
    m.fertig(verdeckung=0.0, boden=False, strahlen=4)


@modell
def saal_kessel_rad():
    """Handrad des Ablassventils, Ursprung in der Achse, dreht um z."""
    m = Modell("saal_kessel_rad")
    m.ring(0.15, 0.016, G(0, 0, 0.04), LACK_ROT, 24, 8, VORN)
    for i in range(4):
        w = math.radians(i * 90 + 45)
        m.rohr([G(0, 0, 0.04), G(0.15 * math.cos(w), 0.15 * math.sin(w), 0.04)], 0.011, LACK_ROT, 6)
    m.zylinder(0.03, 0.06, G(0, 0, 0), STAHL_DUNKEL, 10, VORN, 0.006)
    m.fertig(verdeckung=0.2, boden=False, strahlen=8)


@modell
def saal_aufzug():
    """Schmuggelaufzug: genieteter Stahlschrank 1,3 × 2,3 × 0,7 m an der Wand (Rücken z = 0) mit einem Schacht hinter
    der Öffnung (y 0,95 bis 1,55), darin das Tablett für die Plombenkiste (Oberkante y = 1,0; z = 0,36), Licht im
    Fach, darüber Seilrolle und Gegengewicht, rechts der Einwurf, unten Stapel versiegelter Kisten hinter Gitter."""
    m = Modell("saal_aufzug")
    K(m, 1.3, 0.95, 0.7, 0, 0, 0.35, STAHL_DUNKEL, 0.015, boden=True)
    K(m, 1.3, 0.75, 0.7, 0, 1.55, 0.35, STAHL_DUNKEL, 0.015, boden=True)
    for s in (-1, 1):
        K(m, 0.2, 0.6, 0.7, s * 0.55, 0.95, 0.35, STAHL_DUNKEL, 0.01, boden=True)
        K(m, 0.06, 2.3, 0.06, s * 0.64, 0, 0.7, STAHL, 0.01, boden=True)
        for i in range(9):
            _niete(m, s * 0.64, 0.14 + i * 0.26, 0.732, 0.014)
    K(m, 0.9, 0.6, 0.04, 0, 0.95, 0.04, SCHWARZ, 0.0, boden=True)
    K(m, 0.86, 0.04, 0.6, 0, 0.955, 0.36, STAHL_HELL, 0.006, boden=True)
    K(m, 0.8, 0.02, 0.03, 0, 1.52, 0.6, L_FACH, 0.004)
    K(m, 1.0, 0.07, 0.05, 0, 0.9, 0.71, MESSING, 0.012, boden=True)
    K(m, 1.0, 0.07, 0.05, 0, 1.55, 0.71, MESSING, 0.012, boden=True)
    # Seilrolle
    m.zylinder(0.16, 0.05, G(0, 2.42, 0.33), STAHL, 20, VORN, 0.01)
    m.zylinder(0.03, 0.3, G(0, 2.42, 0.2), STAHL_DUNKEL, 8, VORN)
    for s in (-1, 1):
        K(m, 0.05, 0.3, 0.05, s * 0.12, 2.3, 0.35, STAHL_DUNKEL, 0.008, boden=True)
    # Einwurf rechts, Hebel
    K(m, 0.16, 0.22, 0.03, 0.55, 1.62, 0.715, MESSING, 0.008, boden=True)
    K(m, 0.07, 0.012, 0.012, 0.55, 1.75, 0.735, SCHWARZ, 0.002)
    m.zylinder(0.03, 0.03, G(0.55, 1.67, 0.73), CHIP, 6, VORN, 0.004)
    # Kisten hinter Gitter unten
    K(m, 0.9, 0.62, 0.02, 0, 0.16, 0.66, SCHWARZ, 0.0, boden=True)
    for i, (x, y) in enumerate(((-0.24, 0.18), (0.22, 0.18), (-0.02, 0.44))):
        K(m, 0.36, 0.25, 0.26, x, y, 0.55, HOLZ_KISTE, 0.008, (0, 0, (i - 1) * 4.0), boden=True)
        K(m, 0.37, 0.03, 0.27, x, y + 0.11, 0.55, STAHL, 0.004, (0, 0, (i - 1) * 4.0), boden=True)
    for i in range(8):
        m.zylinder(0.008, 0.64, G(-0.42 + i * 0.12, 0.15, 0.705), STAHL_HELL, 5)
    K(m, 0.94, 0.03, 0.03, 0, 0.15, 0.705, STAHL, 0.004, boden=True)
    K(m, 0.94, 0.03, 0.03, 0, 0.77, 0.705, STAHL, 0.004, boden=True)
    m.fertig(verdeckung=0.7, boden=True, wand=0.0, weite=0.5, strahlen=24)


@modell
def saal_aufzug_klappe():
    """Rollklappe vor dem Fach (0,9 × 0,6 m), Ursprung unten Mitte, fährt nach oben."""
    m = Modell("saal_aufzug_klappe")
    for i in range(8):
        K(m, 0.9, 0.07, 0.022, 0, i * 0.075, 0, STAHL, 0.008, boden=True)
    K(m, 0.3, 0.03, 0.04, 0, 0.03, 0.02, MESSING, 0.008, boden=True)
    m.fertig(verdeckung=0.3, boden=False, strahlen=8)


@modell
def saal_plombenkiste():
    """Plombenkiste ohne Deckel, Ursprung unten Mitte: Holzkiste 0,4 × 0,22 × 0,28 m mit Stahlbändern, vorn die
    Bleiplombe am Draht, innen Holzwolle und fünf Kristalle (leucht-plombe)."""
    m = Modell("saal_plombenkiste")
    K(m, 0.4, 0.02, 0.28, 0, 0, 0, HOLZ_KISTE, 0.004, boden=True)
    for s in (-1, 1):
        K(m, 0.02, 0.22, 0.28, s * 0.19, 0, 0, HOLZ_KISTE, 0.004, boden=True)
        K(m, 0.4, 0.22, 0.02, 0, 0, s * 0.13, HOLZ_KISTE, 0.004, boden=True)
        K(m, 0.03, 0.225, 0.29, s * 0.12, 0, 0, STAHL, 0.003, boden=True)
    K(m, 0.36, 0.1, 0.24, 0, 0.02, 0, KARTON, 0.02, boden=True)
    for i, (x, z, h) in enumerate(((-0.1, 0.03, 0.1), (0.0, -0.04, 0.13), (0.1, 0.04, 0.09), (-0.03, 0.06, 0.07), (0.07, -0.05, 0.08))):
        m.zylinder(0.028, h, G(x, 0.1, z), L_PLOMBE, 6, (i * 9.0 - 14, i * 7.0 - 10, 0), 0.004, radius_oben=0.008)
    m.zylinder(0.03, 0.012, G(0, 0.13, 0.142), STAHL_HELL, 10, VORN, 0.003)
    m.rohr([G(-0.05, 0.2, 0.142), G(0, 0.14, 0.146), G(0.05, 0.2, 0.142)], 0.003, STAHL_HELL, 4)
    m.fertig(verdeckung=0.6, boden=False, weite=0.2, strahlen=16)


@modell
def saal_plombenkiste_deckel():
    """Deckel der Plombenkiste, Ursprung an der hinteren Oberkante (Scharnier), klappt um x."""
    m = Modell("saal_plombenkiste_deckel")
    K(m, 0.42, 0.025, 0.3, 0, 0, 0.14, HOLZ_KISTE, 0.005, boden=True)
    for s in (-1, 1):
        K(m, 0.03, 0.03, 0.31, s * 0.12, 0, 0.14, STAHL, 0.003, boden=True)
    m.fertig(verdeckung=0.2, boden=False, strahlen=8)


# --- Raum ------------------------------------------------------------------------------------------------------------

@modell
def saal_tresorrahmen():
    """Rahmen der Tresortür in der Mündung des Tresorgangs: 3,08 × 3,0 m, Durchgang 1,7 × 2,35 m in der Mitte.
    Panzerstahl mit Nietreihen, zwei Scharnierböcke links (x = −0,95), Riegellöcher rechts, darüber die Lampe
    (leucht-riegel) und ein Messingschild. Rücken bei z = 0, die Tür schlägt nach +z auf."""
    m = Modell("saal_tresorrahmen")
    for s in (-1, 1):
        K(m, 0.69, 3.0, 0.3, s * 1.195, 0, 0.15, STAHL_DUNKEL, 0.02, boden=True)
        for i in range(10):
            _niete(m, s * 1.42, 0.2 + i * 0.28, 0.302, 0.02)
            _niete(m, s * 0.95, 0.2 + i * 0.28, 0.302, 0.02)
    K(m, 1.7, 0.65, 0.3, 0, 2.35, 0.15, STAHL_DUNKEL, 0.02, boden=True)
    K(m, 1.7, 0.03, 0.3, 0, 0, 0.15, STAHL, 0.006, boden=True)
    for y in (0.6, 1.75):
        K(m, 0.2, 0.36, 0.16, -0.97, y, 0.36, STAHL, 0.02, boden=True)
    for y in (0.5, 1.2, 1.9):
        m.zylinder(0.05, 0.04, G(0.86, y, 0.15), SCHWARZ, 10, RECHTS, 0.0)
    K(m, 0.9, 0.2, 0.012, 0, 2.52, 0.305, MESSING, 0.006)
    K(m, 0.5, 0.16, 0.14, 0, 2.8, 0.34, STAHL, 0.012)
    K(m, 0.36, 0.09, 0.03, 0, 2.8, 0.42, L_RIEGEL, 0.006)
    m.fertig(verdeckung=0.7, boden=True, wand=0.0, weite=0.5, strahlen=20)


@modell
def saal_tresorfluegel():
    """Flügel der Tresortür, Ursprung in der Scharnierachse am Boden (die Tür reicht von x = 0,1 bis 1,8, steht
    0,04 über dem Boden, 2,3 m hoch, 0,26 dick, Vorderseite +z): Panzerplatte, Riegelwerk mit vier Riegelstangen,
    Zahlenschloss, in der Mitte die Nabe für das Handrad (x = 0,95; y = 1,2; z = 0,3)."""
    m = Modell("saal_tresorfluegel")
    K(m, 1.7, 2.3, 0.22, 0.95, 0.04, 0.0, STAHL, 0.025, boden=True)
    K(m, 1.46, 2.06, 0.05, 0.95, 0.16, 0.13, STAHL_HELL, 0.015, boden=True)
    for x in (0.3, 1.6):
        for i in range(8):
            _niete(m, x, 0.3 + i * 0.26, 0.157, 0.018, STAHL_DUNKEL)
    m.zylinder(0.5, 0.05, G(0.95, 1.2, 0.15), STAHL_DUNKEL, 36, VORN, 0.012)
    m.ring(0.42, 0.02, G(0.95, 1.2, 0.2), MESSING, 36, 8, VORN)
    for w_grad in (0, 90, 180, 270):
        w = math.radians(w_grad)
        m.rohr([G(0.95 + 0.3 * math.cos(w), 1.2 + 0.3 * math.sin(w), 0.19), G(0.95 + 0.78 * math.cos(w), 1.2 + 0.78 * math.sin(w) * 1.3, 0.19)],
               0.03, STAHL_HELL, 8)
        K(m, 0.12, 0.12, 0.07, 0.95 + 0.78 * math.cos(w), 1.2 + 0.78 * math.sin(w) * 1.3, 0.19, STAHL_DUNKEL, 0.012)
    m.zylinder(0.1, 0.12, G(0.95, 1.2, 0.18), MESSING, 16, VORN, 0.012)
    m.zylinder(0.1, 0.05, G(1.5, 1.85, 0.15), MESSING, 18, VORN, 0.01)
    m.zylinder(0.078, 0.01, G(1.5, 1.85, 0.2), ZIFFER, 18, VORN, 0.0)
    m.zylinder(0.028, 0.03, G(1.5, 1.85, 0.205), STAHL_DUNKEL, 10, VORN, 0.004)
    for y in (0.6, 1.75):
        m.zylinder(0.06, 0.44, G(0, y - 0.04, 0.0), STAHL_HELL, 12)
        K(m, 0.3, 0.2, 0.06, 0.2, y + 0.08, 0.13, STAHL_DUNKEL, 0.012, boden=True)
    K(m, 0.4, 0.12, 0.012, 0.95, 0.5, 0.185, MESSING, 0.004)
    m.fertig(verdeckung=0.5, boden=False, weite=0.4, strahlen=20)


@modell
def saal_tresorrad():
    """Handrad der Tresortür, Ursprung in der Achse, dreht um z: fünf Speichen mit Kugelgriffen."""
    m = Modell("saal_tresorrad")
    m.ring(0.33, 0.024, G(0, 0, 0.1), MESSING, 32, 8, VORN)
    for i in range(5):
        w = math.radians(i * 72 + 18)
        m.rohr([G(0, 0, 0.1), G(0.42 * math.cos(w), 0.42 * math.sin(w), 0.1)], 0.016, MESSING, 6)
        m.kugel(0.035, G(0.42 * math.cos(w), 0.42 * math.sin(w), 0.1), MESSING, 8)
    m.zylinder(0.07, 0.14, G(0, 0, 0), STAHL_DUNKEL, 12, VORN, 0.01)
    m.fertig(verdeckung=0.2, boden=False, strahlen=8)


@modell
def saal_schliessfach():
    """Schließfachwand des alten Lohntresors, 2,4 × 2,3 × 0,32 m, Rücken bei z = 0: 8 × 6 Fächer aus Stahl mit
    Messingschildchen und zwei Schlössern, einige stehen offen und sind leer, eines ist aufgebrochen."""
    m = Modell("saal_schliessfach")
    K(m, 2.4, 2.3, 0.3, 0, 0, 0.15, STAHL_DUNKEL, 0.012, boden=True)
    K(m, 2.46, 0.1, 0.34, 0, 0, 0.17, STAHL, 0.012, boden=True)
    K(m, 2.46, 0.08, 0.34, 0, 2.3, 0.17, STAHL, 0.012, boden=True)
    b, h = 0.285, 0.33
    for i in range(8):
        for j in range(6):
            x = -1.0 + i * b + 0.0025
            y = 0.16 + j * (h + 0.02)
            offen = (i * 7 + j * 5) % 11 == 0
            if offen:
                K(m, b - 0.03, h - 0.02, 0.02, x, y, 0.1, SCHWARZ, 0.0, boden=True)
                K(m, 0.02, h - 0.02, b - 0.03, x - b / 2 + 0.01, y, 0.3 + b / 2 - 0.02, STAHL_HELL, 0.004, (0, 0, 16.0), boden=True)
                continue
            K(m, b - 0.02, h - 0.012, 0.02, x, y, 0.305, STAHL_HELL if (i + j) % 3 else STAHL, 0.006, boden=True)
            K(m, 0.09, 0.035, 0.006, x, y + h - 0.08, 0.317, MESSING, 0.002)
            for s in (-1, 1):
                m.zylinder(0.016, 0.01, G(x + s * 0.07, y + 0.1, 0.314), MESSING, 8, VORN, 0.002)
    m.fertig(verdeckung=0.75, boden=True, wand=0.0, weite=0.4, strahlen=20)


@modell
def saal_lampe():
    """Tischlampe an zwei Ketten, Ursprung am Deckenhaken (y = 0), die Lampe hängt 2,3 m tiefer: Messingbalken 1,7 m
    mit drei grünen Glasschirmen (leucht-schirm), darin Birnen (leucht-birne)."""
    m = Modell("saal_lampe")
    y = -2.3
    for s in (-1, 1):
        _kette(m, (s * 0.6, 0.0, 0), (s * 0.6, y + 0.3, 0), 30, 0.0, MESSING)
        m.zylinder(0.05, 0.03, G(s * 0.6, -0.03, 0), MESSING, 10)
    m.rohr([G(-0.85, y + 0.3, 0), G(0.85, y + 0.3, 0)], 0.022, MESSING, 10)
    for x in (-0.6, 0.0, 0.6):
        m.zylinder(0.016, 0.1, G(x, y + 0.2, 0), MESSING, 8)
        m.drehteil([(0.05, 0.2), (0.1, 0.16), (0.24, 0.0), (0.25, 0.0), (0.11, 0.18), (0.06, 0.22)], G(x, y, 0), L_SCHIRM, 20)
        m.drehteil([(0.0, 0.215), (0.06, 0.215), (0.06, 0.225), (0.0, 0.225)], G(x, y, 0), MESSING, 12)
        m.kugel(0.045, G(x, y + 0.09, 0), L_BIRNE, 10)
    m.fertig(verdeckung=0.2, boden=False, strahlen=8)


@modell
def saal_pult():
    """Empfangspult für die Tischwahl: schlankes Stehpult aus dunklem Holz und Messing (0,8 breit, Schräge auf 1,05
    bis 1,25), darauf fünf Messingtafeln mit je einem Kristall für die Tische, Tischglocke, Leselampe (leucht-pult)."""
    m = Modell("saal_pult")
    K(m, 0.5, 0.06, 0.4, 0, 0, 0, HOLZ_DUNKEL, 0.012, boden=True)
    m.drehteil([(0.0, 0.06), (0.14, 0.06), (0.07, 0.14), (0.055, 0.5), (0.08, 0.6), (0.055, 0.7), (0.07, 0.96), (0.12, 1.0), (0.0, 1.0)],
               G(0, 0, 0), HOLZ_DUNKEL, 16)
    m.ring(0.085, 0.01, G(0, 0.6, 0), MESSING, 16, 6)
    K(m, 0.36, 0.1, 0.3, 0, 0.97, 0.0, HOLZ_DUNKEL, 0.01, boden=True)
    K(m, 0.84, 0.04, 0.5, 0, 1.12, 0.0, HOLZ_DUNKEL, 0.01, (-22, 0, 0))
    for s in (-1, 1):
        K(m, 0.04, 0.2, 0.4, s * 0.38, 1.02, 0.0, HOLZ_DUNKEL, 0.006, (-22, 0, 0))
    K(m, 0.86, 0.03, 0.03, 0, 1.03, 0.235, MESSING, 0.008)
    for i in range(5):
        x = -0.31 + i * 0.155
        K(m, 0.13, 0.008, 0.3, x, 1.145, 0.0, MESSING if i else STAHL_HELL, 0.003, (-22, 0, 0))
        m.zylinder(0.022, 0.012, G(x, 1.19, -0.09), CHIP, 6, (22, 0, 0), 0.003)
    m.drehteil([(0.0, 0.0), (0.05, 0.0), (0.045, 0.03), (0.02, 0.05), (0.0, 0.05)], G(0.3, 1.2, -0.2), MESSING, 14)
    m.rohr([G(-0.36, 1.2, -0.22), G(-0.36, 1.5, -0.22), G(-0.3, 1.56, -0.12)], 0.01, MESSING, 6, glatt=3)
    m.zylinder(0.05, 0.09, G(-0.3, 1.5, -0.1), L_SCHIRM, 10, (-40, 0, 0), 0.004, radius_oben=0.03)
    m.kugel(0.03, G(-0.3, 1.47, -0.08), L_PULT, 8)
    m.fertig(verdeckung=0.7, boden=True, weite=0.4, strahlen=20)


@modell
def saal_barwagen():
    """Barwagen aus Messing mit zwei Glasböden: Karaffen, Flaschen, Gläser, ein Eiskübel. 0,9 × 0,5 m, 0,85 hoch."""
    m = Modell("saal_barwagen")
    for x in (-0.42, 0.42):
        for z in (-0.22, 0.22):
            m.zylinder(0.012, 0.8, G(x, 0.08, z), MESSING, 8)
            m.zylinder(0.045, 0.03, G(x, 0.02, z - 0.015), GUMMI, 12, VORN)
    for y in (0.3, 0.8):
        K(m, 0.86, 0.012, 0.46, 0, y, 0, GLAS, 0.0, boden=True)
        for s in (-1, 1):
            m.rohr([G(-0.42, y + 0.05, s * 0.22), G(0.42, y + 0.05, s * 0.22)], 0.008, MESSING, 6)
            m.rohr([G(s * 0.42, y + 0.05, -0.22), G(s * 0.42, y + 0.05, 0.22)], 0.008, MESSING, 6)
    m.rohr([G(0.42, 0.88, -0.22), G(0.52, 0.95, -0.22), G(0.52, 0.95, 0.22), G(0.42, 0.88, 0.22)], 0.01, MESSING, 6)
    for i, x in enumerate((-0.3, -0.14, 0.04)):
        s = (FLASCHE_BRAUN, FLASCHE_GRUEN, FLASCHE_BRAUN)[i]
        m.drehteil([(0.0, 0.0), (0.05, 0.0), (0.055, 0.12), (0.02, 0.18), (0.018, 0.26), (0.0, 0.26)], G(x, 0.812, -0.08), s, 12)
        m.kugel(0.022, G(x, 1.085, -0.08), GLAS, 8)
    for i in range(4):
        m.zylinder(0.03, 0.07, G(-0.3 + i * 0.09, 0.812, 0.12), GLAS, 10, fase=0.0, radius_oben=0.034)
    m.zylinder(0.08, 0.14, G(0.28, 0.812, 0.02), CHROM, 16, radius_oben=0.095)
    for x in (-0.25, 0.0, 0.25):
        m.zylinder(0.04, 0.22, G(x, 0.312, 0.0), FLASCHE_GRUEN if x else FLASCHE_BRAUN, 10, fase=0.008)
        m.zylinder(0.014, 0.08, G(x, 0.53, 0.0), FLASCHE_GRUEN if x else FLASCHE_BRAUN, 8, fase=0.0)
    m.fertig(verdeckung=0.6, boden=True, weite=0.4, strahlen=20)


@modell
def saal_chip():
    """Ein Chip aus Kristall: sechseckige Scheibe, Radius 2 cm, 7 mm dick, Ursprung unten Mitte (stapelbar)."""
    m = Modell("saal_chip")
    m.zylinder(0.02, 0.007, G(0, 0, 0), CHIP, 6, fase=0.0015)
    m.fertig(verdeckung=0.0, boden=False, strahlen=4)


@modell
def saal_teppich():
    """Teppich unter dem Pokertisch: Rennbahn 5,4 × 3,8 m, dunkelrot mit Bordüre."""
    m = Modell("saal_teppich")
    m.platte(_stadion(2.7, 1.9, 18), 0.012, G(0, 0, 0), Stoff("stoff-teppichrand", (0.1, 0.08, 0.05), 1.0), fase=0.004)
    m.platte(_stadion(2.56, 1.76, 18), 0.004, G(0, 0.0115, 0), Stoff("stoff-teppich", (0.26, 0.05, 0.05), 1.0), fase=0.0)
    m.platte(_stadion(2.2, 1.4, 18), 0.004, G(0, 0.0125, 0), Stoff("stoff-teppichgold", (0.4, 0.28, 0.1), 1.0), fase=0.0)
    m.platte(_stadion(2.14, 1.34, 18), 0.004, G(0, 0.0135, 0), Stoff("stoff-teppich", (0.26, 0.05, 0.05), 1.0), fase=0.0)
    m.fertig(verdeckung=0.0, boden=False, strahlen=4)


def _rundeck(hx: float, hz: float, r: float, n: int = 4) -> list:
    """Rechteck mit runden Ecken (x, y in Blender), gegen den Uhrzeigersinn."""
    p = []
    for ecke, (cx, cy) in enumerate(((hx - r, -hz + r), (hx - r, hz - r), (-hx + r, hz - r), (-hx + r, -hz + r))):
        for i in range(n + 1):
            w = -math.pi / 2 + math.pi / 2 * (ecke + i / n)
            p.append((cx + r * math.cos(w), cy + r * math.sin(w)))
    return p


KARTE_VORN = Stoff("karte-vorn", (0.9, 0.87, 0.78), 0.55)
KARTE_RUECKEN = Stoff("karte-ruecken", (0.32, 0.05, 0.06), 0.6)
KARTE_GOLD = Stoff("karte-gold", (0.75, 0.55, 0.2), 0.35, 0.6)


@modell
def saal_karte():
    """Spielkarte 63 × 88 mm, Ursprung in der Mitte der Unterseite, Bildseite oben (+y). Rücken dunkelrot mit goldenem
    Rahmen und Raute (die „09“ des Klubs); Rang und Farbe setzt Godot als Schrift auf die Bildseite."""
    m = Modell("saal_karte")
    m.platte(_rundeck(0.0315, 0.044, 0.004), 0.0006, G(0, 0, 0), KARTE_RUECKEN, fase=0.0)
    m.platte(_rundeck(0.0313, 0.0438, 0.0038), 0.0004, G(0, 0.0006, 0), KARTE_VORN, fase=0.0)
    # Rücken: Rahmen und Raute knapp unter der Karte
    for (x, z, bx, bz) in ((0, 0.0395, 0.054, 0.0015), (0, -0.0395, 0.054, 0.0015), (0.027, 0, 0.0015, 0.08), (-0.027, 0, 0.0015, 0.08)):
        K(m, bx, 0.0002, bz, x, -0.0002, z, KARTE_GOLD, 0.0)
    raute = [(0.0, -0.016), (0.011, 0.0), (0.0, 0.016), (-0.011, 0.0)]
    m.platte(raute, 0.0002, G(0, -0.0002, 0), KARTE_GOLD, fase=0.0)
    m.fertig(verdeckung=0.0, boden=False, strahlen=4)


@modell
def saal_knopf():
    """Geberknopf: Messingscheibe mit Elfenbeinring, 7 cm, liegt vor dem, der gibt."""
    m = Modell("saal_knopf")
    m.zylinder(0.035, 0.009, G(0, 0, 0), MESSING, 24, fase=0.0015)
    m.zylinder(0.026, 0.002, G(0, 0.009, 0), ELFENBEIN, 24, fase=0.0)
    m.zylinder(0.012, 0.0025, G(0, 0.009, 0), MESSING, 6, fase=0.0)
    m.fertig(verdeckung=0.0, boden=False, strahlen=4)
