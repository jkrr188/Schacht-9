"""Technik der unteren Etage: Labor (Labortisch, Abzug, Probenregal, Röhre, Roboterarm, Seziertisch, Tankrahmen,
Messwand), Reaktorhalle (Kern, Leitpult, Abschirmblock, Flutlicht), Generatorraum (Hauptschalter, Dieseltank, Kessel)
und Küche (Herd, Haube, Arbeitstisch, Regal, Topf).

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben.
Wandmöbel haben den Ursprung an der Wand (Unterkante) und reichen nach −y in den Raum."""

from __future__ import annotations

import math
import random

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

LABOR_WEISS = Stoff("lack-labor", (0.7, 0.72, 0.7), 0.5, 0.25)
LABOR_PLATTE = Stoff("farbe-laborplatte", (0.1, 0.12, 0.12), 0.3)
LABOR_SOCKEL = Stoff("farbe-sockel", (0.08, 0.08, 0.08), 0.8)
EDEL = Stoff("stahl-edel", (0.62, 0.64, 0.64), 0.28, 0.9)
BRAUNGLAS = Stoff("farbe-braunglas", (0.22, 0.1, 0.03), 0.15)
GIFTGRUEN = Stoff("farbe-gift", (0.25, 0.6, 0.3), 0.3)
PROBE_GELB = Stoff("farbe-probe", (0.7, 0.6, 0.25), 0.3)
KANISTER_WEISS = Stoff("farbe-kanister", (0.78, 0.78, 0.72), 0.6)
LAMPE_BLAU = Stoff("leucht-blau", (0.25, 0.8, 1.0), 0.3, 0.0, 1.5)
BETON = Stoff("beton", (0.34, 0.34, 0.32), 0.9)
LACK_KERN = Stoff("stahl-kern", (0.16, 0.17, 0.18), 0.45, 0.9)


def _flasche(m: Modell, x: float, y: float, z: float, r: float, h: float, s: Stoff, hals: float = 0.4) -> None:
    """Laborflasche mit Schulter und Hals (Drehteil)."""
    m.drehteil([(0.0, 0.0), (r, 0.0), (r, h * 0.7), (r * hals, h * 0.85), (r * hals, h), (0.0, h)], (x, y, z), s, 12)


def _kolben(m: Modell, x: float, y: float, z: float, r: float, inhalt: Stoff | None) -> None:
    """Erlenmeyerkolben aus Glas, unten mit Flüssigkeit."""
    m.drehteil([(0.0, 0.0), (r, 0.0), (r * 0.35, r * 1.8), (r * 0.3, r * 2.5), (0.0, r * 2.5)], (x, y, z), GLAS, 14)
    if inhalt:
        m.drehteil([(0.0, 0.004), (r * 0.94, 0.004), (r * 0.7, r * 0.6), (0.0, r * 0.6)], (x, y, z), inhalt, 14)


# --- Labor -----------------------------------------------------------------------------------------------------------

@modell
def labortisch():
    """Labortisch 3,2 × 1,0 m, Arbeitsfläche in 0,91 m: zwei Unterschränke, Kniefreiraum, dunkle Kunststeinplatte,
    hinten ein Aufsatz mit Medienleiste, Gashähnen und Reagenzienflaschen. Vorne = −y."""
    m = Modell("labortisch")
    m.kasten((3.2, 1.0, 0.05), (0, 0, 0.86), LABOR_PLATTE, fase=0.012, boden=True)
    m.kasten((3.24, 1.04, 0.012), (0, 0, 0.85), LABOR_PLATTE, fase=0.004, boden=True)
    for x in (-1.0, 1.0):
        m.kasten((1.15, 0.86, 0.78), (x, 0.03, 0.07), LABOR_WEISS, fase=0.01, boden=True)
        m.kasten((1.1, 0.8, 0.07), (x, 0.06, 0.0), LABOR_SOCKEL, fase=0.006, boden=True)
        # links Schubladen, rechts zwei Türen
        if x < 0:
            for i in range(4):
                z = 0.1 + i * 0.185
                m.kasten((1.08, 0.02, 0.17), (x, -0.41, z), LABOR_WEISS, fase=0.006, boden=True)
                m.kasten((0.3, 0.03, 0.02), (x, -0.43, z + 0.13), CHROM, fase=0.006)
        else:
            for dx in (-0.28, 0.28):
                m.kasten((0.53, 0.02, 0.72), (x + dx, -0.41, 0.1), LABOR_WEISS, fase=0.006, boden=True)
                m.kasten((0.02, 0.03, 0.22), (x + dx - math.copysign(0.2, dx), -0.43, 0.6), CHROM, fase=0.006)
    m.kasten((0.86, 0.04, 0.78), (0, 0.44, 0.07), LABOR_WEISS, fase=0.006, boden=True)
    # Aufsatz: Medienleiste mit Steckdosen und Gashähnen, Bord mit Flaschen
    m.kasten((3.1, 0.12, 0.22), (0, 0.44, 0.91), LABOR_WEISS, fase=0.01, boden=True)
    for i in range(6):
        x = -1.35 + i * 0.54
        m.kasten((0.09, 0.012, 0.09), (x, 0.375, 1.01), SCHWARZ, fase=0.004)
        m.kasten((0.06, 0.006, 0.06), (x, 0.37, 1.01), LACK_ORANGE, fase=0.002)
        m.zylinder(0.012, 0.09, (x + 0.2, 0.38, 0.98), MESSING, 8, dreh=(90, 0, 0))
        m.kasten((0.025, 0.03, 0.05), (x + 0.2, 0.3, 0.98), LACK_BLAU if i % 2 else LACK_GELB, fase=0.004)
    for x in (-1.5, 0.0, 1.5):
        m.kasten((0.04, 0.04, 0.6), (x, 0.47, 1.13), STAHL, fase=0.006, boden=True)
    m.kasten((3.1, 0.22, 0.025), (0, 0.43, 1.42), STAHL_HELL, fase=0.005, boden=True)
    m.kasten((3.1, 0.01, 0.04), (0, 0.325, 1.445), STAHL_HELL, fase=0.002, boden=True)
    rnd = random.Random(7)
    x = -1.45
    while x < 1.45:
        s = rnd.choice([BRAUNGLAS, BRAUNGLAS, GLAS, KANISTER_WEISS])
        r = rnd.uniform(0.035, 0.055)
        if s is GLAS:
            _kolben(m, x, 0.43, 1.445, r * 0.9, rnd.choice([GIFTGRUEN, PROBE_GELB]))
        else:
            _flasche(m, x, 0.43, 1.445, r, rnd.uniform(0.16, 0.24), s)
        x += r * 2 + rnd.uniform(0.04, 0.14)
    m.fertig(verdeckung=0.65)


@modell
def abzug():
    """Laborabzug an der Wand: Unterschrank, Arbeitsraum mit dunkler Rückwand und Prallblech, Glasschieber mit Griff,
    Leuchte im Abluftkasten („leucht-abzug“), Abluftstutzen. 1,6 × 0,8 × 2,5 m, Ursprung an der Wand."""
    m = Modell("abzug")
    t = -0.4
    m.kasten((1.6, 0.78, 0.86), (0, t, 0.07), LABOR_WEISS, fase=0.01, boden=True)
    m.kasten((1.56, 0.72, 0.07), (0, t + 0.03, 0.0), LABOR_SOCKEL, fase=0.006, boden=True)
    for dx in (-0.4, 0.4):
        m.kasten((0.76, 0.02, 0.76), (dx, -0.79, 0.1), LABOR_WEISS, fase=0.006, boden=True)
        m.kasten((0.2, 0.03, 0.02), (dx, -0.81, 0.78), CHROM, fase=0.006)
    m.kasten((1.6, 0.8, 0.05), (0, t, 0.93), LABOR_PLATTE, fase=0.01, boden=True)
    for sx in (-0.77, 0.77):
        m.kasten((0.06, 0.8, 1.07), (sx, t, 0.98), LABOR_WEISS, fase=0.01, boden=True)
    m.kasten((1.48, 0.04, 1.07), (0, -0.04, 0.98), SCHWARZ, fase=0.0, boden=True)
    m.kasten((1.46, 0.02, 0.9), (0, -0.12, 1.06), STAHL_DUNKEL, fase=0.0, boden=True)
    for i in range(3):
        m.kasten((1.3, 0.022, 0.025), (0, -0.13, 1.1 + i * 0.3), SCHWARZ, fase=0.0)
    m.kasten((1.6, 0.8, 0.45), (0, t, 2.05), LABOR_WEISS, fase=0.012, boden=True)
    m.kasten((1.4, 0.02, 0.06), (0, -0.81, 2.36), Stoff("leucht-abzug", (0.85, 0.95, 1.0), 0.3, 0.0, 2.0), fase=0.004)
    m.kasten((1.3, 0.3, 0.02), (0, -0.55, 2.04), Stoff("leucht-abzug", (0.85, 0.95, 1.0), 0.3, 0.0, 2.0), fase=0.0)
    # Glasschieber halb offen
    m.kasten((1.5, 0.03, 0.72), (0, -0.76, 1.32), STAHL_HELL, fase=0.006, boden=True)
    m.kasten((1.44, 0.035, 0.66), (0, -0.76, 1.35), GLAS, fase=0.0, boden=True)
    m.rohr([(-0.55, -0.8, 1.36), (0.55, -0.8, 1.36)], 0.014, CHROM, 10)
    for x in (-0.55, 0.55):
        m.rohr([(x, -0.8, 1.36), (x, -0.78, 1.36)], 0.01, CHROM, 8)
    m.kasten((0.5, 0.004, 0.14), (0.4, -0.802, 2.15), PAPIER, fase=0.0)
    m.kasten((0.08, 0.004, 0.08), (-0.6, -0.802, 2.2), LAMPE_GRUEN, fase=0.0)
    m.zylinder(0.15, 0.25, (0, -0.4, 2.5), STAHL, 20, fase=0.01)
    # Kolben auf der Arbeitsfläche
    for i, inhalt in enumerate((GIFTGRUEN, None, PROBE_GELB)):
        _kolben(m, -0.4 + i * 0.35, -0.4, 0.98, 0.06, inhalt)
    m.zylinder(0.04, 0.3, (0.5, -0.25, 0.98), STAHL_DUNKEL, 10)
    m.rohr([(0.5, -0.25, 1.28), (0.5, -0.32, 1.28)], 0.012, STAHL_DUNKEL, 8)
    m.fertig(verdeckung=0.7, wand=0.0)


@modell
def probenregal():
    """Probenregal an der Wand: Winkelstützen, vier Böden mit Kante, Gläser mit Proben, Kanister, Kästen.
    1,75 × 0,5 × 2,2 m, Ursprung an der Wand."""
    m = Modell("probenregal")
    t = -0.25
    for x in (-0.85, 0.85):
        for y in (-0.03, -0.47):
            m.kasten((0.04, 0.04, 2.2), (x, y, 0.0), STAHL_HELL, fase=0.004, boden=True)
    rnd = random.Random(11)
    for i in range(4):
        z = 0.25 + i * 0.6
        m.kasten((1.72, 0.46, 0.025), (0, t, z - 0.025), STAHL_HELL, fase=0.004, boden=True)
        m.kasten((1.72, 0.012, 0.05), (0, -0.48, z - 0.03), STAHL_HELL, fase=0.003, boden=True)
        x = -0.75
        while x < 0.75:
            wahl = rnd.random()
            if wahl < 0.45:
                r = rnd.uniform(0.05, 0.07)
                h = rnd.uniform(0.2, 0.3)
                m.zylinder(r, h, (x + r, t + rnd.uniform(-0.08, 0.08), z), GLAS, 12, fase=0.0)
                m.zylinder(r * 0.9, h * rnd.uniform(0.4, 0.8), (x + r, t, z + 0.004),
                           rnd.choice([GIFTGRUEN, PROBE_GELB, Stoff("farbe-probe-rot", (0.45, 0.08, 0.06), 0.3)]), 12, fase=0.0)
                m.zylinder(r + 0.004, 0.03, (x + r, t, z + h), SCHWARZ, 12)
                x += 2 * r + 0.05
            elif wahl < 0.7:
                m.kasten((0.18, 0.24, 0.26), (x + 0.09, t, z), KANISTER_WEISS, fase=0.02, boden=True)
                m.zylinder(0.03, 0.04, (x + 0.13, t - 0.06, z + 0.26), LACK_BLAU, 10)
                m.kasten((0.1, 0.004, 0.08), (x + 0.09, t - 0.121, z + 0.1), PAPIER, fase=0.0)
                x += 0.24
            elif wahl < 0.85:
                m.kasten((0.3, 0.3, 0.12), (x + 0.15, t, z), Stoff("farbe-kasten-probe", (0.2, 0.26, 0.3), 0.6), fase=0.01, boden=True)
                x += 0.36
            else:
                x += 0.2
    m.kasten((0.25, 0.004, 0.1), (0.5, -0.49, 2.1), Stoff("farbe-warnschild", (0.85, 0.65, 0.1), 0.6), fase=0.0)
    m.fertig(verdeckung=0.6, wand=0.0)


@modell
def roehre():
    """Ganzkörper-Röhre (Scanner): ringförmiges Gehäuse mit leuchtendem Innenrand („leucht-scan“), Sockel, Liege auf
    Säule, die aus der Röhre nach −y ragt, Bedienteil. Röhrenachse längs y, Ursprung unter der Röhrenmitte."""
    m = Modell("roehre")
    z0 = 1.15
    profil = [(0.42, -0.5), (1.0, -0.5), (1.1, -0.42), (1.12, 0.0), (1.1, 0.42), (1.0, 0.5), (0.42, 0.5), (0.4, 0.0), (0.42, -0.5)]
    m.drehteil(profil, (0, 0, z0), LACK_WEISS, 48, dreh=(90, 0, 0))
    m.ring(0.43, 0.025, (0, -0.5, z0), Stoff("leucht-scan", (0.3, 0.85, 1.0), 0.3, 0.0, 2.5), 48, 6, dreh=(90, 0, 0))
    m.ring(0.43, 0.025, (0, 0.5, z0), Stoff("leucht-scan", (0.3, 0.85, 1.0), 0.3, 0.0, 2.5), 48, 6, dreh=(90, 0, 0))
    m.ring(1.06, 0.03, (0, -0.51, z0), STAHL_DUNKEL, 48, 6, dreh=(90, 0, 0))
    m.kasten((1.7, 1.06, 0.3), (0, 0, 0.0), STAHL_DUNKEL, fase=0.03, boden=True)
    m.kasten((1.5, 0.9, 0.05), (0, 0, 0.3), LACK_GRAU, fase=0.01, boden=True)
    m.kasten((0.9, 0.012, 0.16), (0, -0.505, z0 + 0.75), Stoff("farbe-schrift-blau", (0.12, 0.25, 0.45), 0.5), fase=0.0)
    # Liege auf Säule
    m.kasten((0.5, 0.6, 0.62), (0, -1.75, 0.0), LACK_WEISS, fase=0.03, boden=True)
    m.kasten((0.62, 1.0, 0.08), (0, -1.75, 0.0), STAHL_DUNKEL, fase=0.02, boden=True)
    m.kasten((0.56, 2.6, 0.1), (0, -1.2, 0.68), LACK_WEISS, fase=0.03, boden=True)
    m.polster((0.5, 2.5, 0.07), (0, -1.2, 0.78), Stoff("stoff-liege", (0.18, 0.3, 0.36), 0.7), rund=6, teilung=8)
    for y in (-1.9, -0.9):
        m.kasten((0.6, 0.06, 0.03), (0, y, 0.86), Stoff("stoff-gurt", (0.1, 0.1, 0.1), 0.8), fase=0.006, boden=True)
    # Bedienteil an der Seite
    m.kasten((0.08, 0.5, 0.36), (0.92, -0.45, 1.3), LACK_WEISS, fase=0.02, boden=True, dreh=(0, 0, 0))
    m.kasten((0.01, 0.36, 0.22), (0.965, -0.45, 1.38), SCHIRM, fase=0.0, boden=True)
    m.kasten((0.05, 0.05, 0.05), (0.95, -0.62, 1.34), LAMPE_ROT, fase=0.01)
    m.rohr([(0.9, -0.2, 1.4), (1.0, 0.0, 1.0), (0.9, 0.3, 0.32)], 0.025, GUMMI, 8, glatt=3)
    m.fertig(verdeckung=0.55, strahlen=28)


@modell
def roboterarm():
    """Industrieroboter mit sechs Achsen in einer greifenden Pose: Sockelplatte, Drehturm, Ober- und Unterarm,
    Handgelenk, Greifer, Schlauchpaket. Lack umfärbbar („lack-arm“). Etwa 1,1 × 0,6 × 1,9 m, greift nach −y."""
    m = Modell("roboterarm")
    lack = Stoff("lack-arm", (0.78, 0.42, 0.07), 0.45, 0.35, eigen=True)
    m.kasten((0.7, 0.7, 0.06), (0, 0, 0.0), STAHL_DUNKEL, fase=0.012, boden=True)
    for x in (-0.28, 0.28):
        for y in (-0.28, 0.28):
            m.zylinder(0.025, 0.03, (x, y, 0.06), STAHL, 8)
    m.drehteil([(0.0, 0.0), (0.3, 0.0), (0.3, 0.12), (0.26, 0.16), (0.26, 0.32), (0.0, 0.32)], (0, 0, 0.06), lack, 32)
    m.zylinder(0.27, 0.03, (0, 0, 0.2), SCHWARZ, 32, fase=0.0)
    # Schulter: Gehäuse und Motor quer
    m.polster((0.42, 0.42, 0.38), (0, 0, 0.38), lack, rund=4, teilung=8)
    m.zylinder(0.15, 0.52, (-0.26, 0, 0.62), STAHL_DUNKEL, 24, dreh=(0, 90, 0), fase=0.02)
    m.zylinder(0.11, 0.14, (0.26, 0, 0.62), lack, 20, dreh=(0, 90, 0), fase=0.02)
    # Oberarm von (0, 0.05, 0.62) nach (0, -0.35, 1.45)
    a = (0.0, 0.05, 0.62)
    e = (0.0, -0.35, 1.45)
    lang = math.dist(a, e)
    w = math.degrees(math.atan2(e[1] - a[1], e[2] - a[2]))
    mitte = tuple((p + q) / 2 for p, q in zip(a, e))
    m.polster((0.24, 0.22, lang + 0.1), (mitte[0], mitte[1], mitte[2] - (lang + 0.1) / 2), lack, rund=4, teilung=8, boden=True,
              dreh=(-w, 0, 0))
    m.zylinder(0.14, 0.32, (-0.16, e[1], e[2]), STAHL_DUNKEL, 22, dreh=(0, 90, 0), fase=0.02)
    # Unterarm nach vorn unten bis zum Handgelenk
    h = (0.0, -1.0, 1.3)
    lang2 = math.dist(e, h)
    w2 = math.degrees(math.atan2(h[1] - e[1], h[2] - e[2]))
    mitte2 = tuple((p + q) / 2 for p, q in zip(e, h))
    m.polster((0.17, 0.17, lang2 + 0.16), (mitte2[0], mitte2[1], mitte2[2] - (lang2 + 0.16) / 2), lack, rund=4, teilung=8,
              boden=True, dreh=(-w2, 0, 0))
    m.zylinder(0.13, 0.2, (0, e[1] + 0.1, e[2] - 0.06), lack, 20, dreh=(90, 0, 0), fase=0.02)
    # Handgelenk, Flansch, Greifer nach unten
    m.kugel(0.09, h, STAHL_DUNKEL, 16)
    m.zylinder(0.07, 0.2, (h[0], h[1] - 0.02, h[2] - 0.22), lack, 18, fase=0.01)
    m.zylinder(0.09, 0.04, (h[0], h[1] - 0.02, h[2] - 0.26), STAHL, 20, fase=0.008)
    for s in (-1, 1):
        m.kasten((0.03, 0.06, 0.16), (s * 0.05, h[1] - 0.02, h[2] - 0.42), STAHL_HELL, fase=0.006, boden=True)
        m.kasten((0.02, 0.05, 0.04), (s * 0.035, h[1] - 0.02, h[2] - 0.42), GUMMI, fase=0.004, boden=True)
    # Schlauchpaket
    m.rohr([(0.2, 0.12, 0.3), (0.22, 0.2, 0.7), (0.15, 0.0, 1.2), (0.13, -0.3, 1.55), (0.1, -0.7, 1.45), (0.08, -0.95, 1.4)],
           0.03, GUMMI, 8, glatt=3)
    m.kasten((0.004, 0.14, 0.08), (0.212, 0.0, 0.3), WARN, fase=0.0)
    m.fertig(verdeckung=0.5, strahlen=28)


@modell
def seziertisch():
    """Obduktionstisch aus Edelstahl: Säule mit Fuß, Wanne mit Rand und Ablauf, Kopfstütze, Brause am Schwenkarm.
    0,9 × 2,2 × 1,0 m, Kopf bei +y."""
    m = Modell("seziertisch")
    m.drehteil([(0.0, 0.0), (0.42, 0.0), (0.42, 0.04), (0.2, 0.1), (0.15, 0.14), (0.15, 0.86), (0.22, 0.9), (0.0, 0.9)],
               (0, 0, 0), EDEL, 28)
    m.kasten((0.86, 2.2, 0.04), (0, 0, 0.9), EDEL, fase=0.012, boden=True)
    for x in (-0.42, 0.42):
        m.kasten((0.03, 2.2, 0.08), (x, 0, 0.94), EDEL, fase=0.008, boden=True)
    for y in (-1.09, 1.09):
        m.kasten((0.86, 0.03, 0.08), (0, y, 0.94), EDEL, fase=0.008, boden=True)
    for i in range(14):
        m.kasten((0.6, 0.03, 0.006), (0, -0.95 + i * 0.145, 0.94), STAHL_DUNKEL, fase=0.0)
    m.zylinder(0.05, 0.01, (0, -1.0, 0.94), SCHWARZ, 16, fase=0.0)
    m.zylinder(0.04, 0.6, (0, -1.0, 0.33), EDEL, 12)
    m.polster((0.24, 0.16, 0.07), (0, 0.98, 0.94), Stoff("farbe-kopfstuetze", (0.12, 0.13, 0.13), 0.6), rund=3, teilung=6)
    m.rohr([(0.4, 1.1, 0.9), (0.4, 1.12, 1.6), (0.3, 0.7, 1.75), (0.15, 0.5, 1.6)], 0.018, EDEL, 10, glatt=2)
    m.zylinder(0.04, 0.08, (0.15, 0.5, 1.52), STAHL_DUNKEL, 12)
    m.rohr([(-0.43, -0.5, 0.95), (-0.5, -0.5, 0.7), (-0.42, -0.6, 0.2), (-0.2, -0.8, 0.02)], 0.015, GUMMI, 8, glatt=2)
    m.kasten((0.14, 0.004, 0.06), (0, -1.105, 0.96), PAPIER, fase=0.0)
    m.fertig(verdeckung=0.6)


@modell
def messwand():
    """Messwand an der Wand: Pult in Tischhöhe, darüber eine schräge Tafel mit drei Bildschirmen, Rundinstrumenten,
    Kippschaltern, Lampen und einem Schreiber. 2,4 × 0,7 × 2,3 m, Ursprung an der Wand."""
    m = Modell("messwand")
    m.kasten((2.4, 0.66, 0.86), (0, -0.33, 0.07), LACK_GRAU, fase=0.012, boden=True)
    m.kasten((2.36, 0.6, 0.07), (0, -0.3, 0.0), LABOR_SOCKEL, fase=0.006, boden=True)
    for i in range(4):
        x = -0.9 + i * 0.6
        m.kasten((0.56, 0.02, 0.74), (x, -0.665, 0.1), LACK_GRAU, fase=0.006, boden=True)
        m.kasten((0.14, 0.03, 0.02), (x, -0.68, 0.76), CHROM, fase=0.005)
    m.kasten((2.44, 0.7, 0.04), (0, -0.35, 0.93), LABOR_PLATTE, fase=0.01, boden=True)
    # schräge Tafel
    m.kasten((2.4, 0.12, 1.3), (0, -0.22, 0.97), LACK_GRAU, fase=0.015, boden=True, dreh=(-12, 0, 0))
    m.kasten((2.4, 0.3, 0.12), (0, -0.15, 2.18), LACK_GRAU, fase=0.015, boden=True)
    m.kasten((2.3, 0.01, 0.06), (0, -0.305, 2.22), Stoff("leucht-messwand", (0.9, 0.95, 1.0), 0.3, 0.0, 1.6), fase=0.0, boden=True)
    import mathutils
    kipp = mathutils.Matrix.Rotation(math.radians(-12), 4, "X")

    def tafel(x: float, z: float, tiefe: float = 0.0):
        # z von der Unterkante der Tafel; die Tafel dreht sich um ihre Mitte (0, −0,22, 1,62)
        p = kipp @ mathutils.Vector((x, -0.06 - tiefe, z - 0.65))
        return (p.x, p.y - 0.22, p.z + 1.62)

    for i, x in enumerate((-0.75, 0.0, 0.75)):
        m.kasten((0.6, 0.03, 0.42), tafel(x, 0.82, 0.0), SCHWARZ, fase=0.01, dreh=(-12, 0, 0))
        m.kasten((0.52, 0.01, 0.34), tafel(x, 0.82, 0.016), SCHIRM, fase=0.0, dreh=(-12, 0, 0))
    for i in range(6):
        x = -1.0 + i * 0.4
        m.zylinder(0.075, 0.03, tafel(x, 0.38, 0.0), SCHWARZ, 20, dreh=(78, 0, 0))
        m.zylinder(0.065, 0.006, tafel(x, 0.38, 0.03), PAPIER, 20, dreh=(78, 0, 0), fase=0.0)
        m.kasten((0.005, 0.004, 0.05), tafel(x + 0.012, 0.39, 0.037), LACK_ROT, fase=0.0, dreh=(-12, 0, -30 + i * 17))
        for k in range(3):
            m.kasten((0.02, 0.04, 0.035), tafel(x - 0.1 + k * 0.1, 0.16, 0.02), CHROM, fase=0.004, dreh=(-12, 0, 0))
        m.kasten((0.035, 0.02, 0.035), tafel(x, 0.06, 0.012), [LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT][i % 3], fase=0.006,
                 dreh=(-12, 0, 0))
    # Schreiber auf dem Pult mit Papierstreifen
    m.kasten((0.5, 0.36, 0.16), (-0.8, -0.45, 0.97), STAHL_DUNKEL, fase=0.015, boden=True)
    m.kasten((0.4, 0.2, 0.004), (-0.8, -0.47, 1.131), PAPIER, fase=0.0, boden=True)
    m.rohr([(-0.98, -0.62, 1.11), (-0.95, -0.72, 1.0), (-0.9, -0.74, 0.96)], 0.004, PAPIER, 4)
    for i in range(5):
        m.kasten((0.006, 0.12, 0.002), (-0.95 + i * 0.07, -0.47, 1.135), [LACK_ROT, LACK_BLAU][i % 2], fase=0.0, boden=True,
                 dreh=(0, 0, 15 * (i - 2)))
    m.kasten((0.5, 0.2, 0.03), (0.4, -0.55, 0.97), GEHAEUSE_DUNKEL, fase=0.006, boden=True, dreh=(4, 0, 0))
    m.fertig(verdeckung=0.65, wand=0.0)


@modell
def grosstank_fuss():
    """Sockel des großen Tanks (Probe 7): gestufter Ring mit Rippen und Bolzen, Leuchtring („leucht-tank“) um das Glas,
    Schlauchstutzen, drei Säulen bis 4,2 m. Glas und Probe setzt Godot. Ursprung = Tankmitte am Boden."""
    m = Modell("grosstank_fuss")
    m.drehteil([(0.0, 0.0), (2.2, 0.0), (2.2, 0.3), (2.1, 0.42), (1.85, 0.48), (1.85, 0.58), (1.78, 0.62), (0.0, 0.62)],
               (0, 0, 0), STAHL_DUNKEL, 48)
    m.ring(1.72, 0.035, (0, 0, 0.62), Stoff("leucht-tank", (0.3, 1.0, 0.5), 0.3, 0.0, 2.4), 48, 6)
    for i in range(16):
        w = math.radians(i * 22.5)
        m.kasten((0.08, 0.36, 0.28), (2.12 * math.cos(w), 2.12 * math.sin(w), 0.02), STAHL, fase=0.01, boden=True,
                 dreh=(0, 0, math.degrees(w) + 90))
        m.zylinder(0.025, 0.04, (1.95 * math.cos(w + 0.2), 1.95 * math.sin(w + 0.2), 0.46), CHROM, 8)
    for w in (30, 150, 270):
        r = math.radians(w)
        x, y = 1.85 * math.cos(r), 1.85 * math.sin(r)
        m.kasten((0.14, 0.14, 3.6), (x, y, 0.6), STAHL, fase=0.012, boden=True, dreh=(0, 0, w))
        m.kasten((0.26, 0.26, 0.12), (x, y, 0.58), STAHL_DUNKEL, fase=0.012, boden=True, dreh=(0, 0, w))
        for z in (1.6, 2.8):
            m.kasten((0.2, 0.2, 0.06), (x, y, z), STAHL_DUNKEL, fase=0.008, boden=True, dreh=(0, 0, w))
    for w in (45, 135, 225, 315):
        r = math.radians(w)
        m.zylinder(0.09, 0.22, (2.2 * math.cos(r), 2.2 * math.sin(r), 0.12), STAHL, 14, dreh=(0, 90, w), fase=0.01)
    m.fertig(verdeckung=0.45, strahlen=24, weite=0.8)


@modell
def grosstank_kopf():
    """Deckel des großen Tanks bis unter die Decke (0,6 m): Ring mit Leuchtring unten („leucht-tank“), Flansche,
    Kabel und Schläuche nach oben. Ursprung = Tankmitte an der Unterkante des Deckels."""
    m = Modell("grosstank_kopf")
    m.drehteil([(0.0, 0.04), (1.78, 0.0), (1.85, 0.04), (1.85, 0.14), (2.1, 0.2), (2.2, 0.32), (2.2, 0.6), (0.0, 0.6)],
               (0, 0, 0), STAHL_DUNKEL, 48)
    m.ring(1.72, 0.035, (0, 0, 0.0), Stoff("leucht-tank", (0.3, 1.0, 0.5), 0.3, 0.0, 2.4), 48, 6)
    for i in range(16):
        w = math.radians(i * 22.5 + 11)
        m.zylinder(0.025, 0.04, (1.95 * math.cos(w), 1.95 * math.sin(w), 0.13), CHROM, 8, dreh=(180, 0, 0))
    for i, (x, y) in enumerate(((0.9, 0.5), (-0.7, 0.8), (-0.4, -1.0), (1.0, -0.7))):
        m.rohr([(x, y, -0.05), (x * 1.6, y * 1.6, 0.3), (x * 2.6, y * 2.6, 0.58)], 0.05 + 0.02 * (i % 2), GUMMI, 10, glatt=3)
    m.fertig(verdeckung=0.3, boden=False, strahlen=20)


@modell
def tankpult():
    """Schrägpult am großen Tank: Sockel mit Lüftungsschlitzen, Schräge mit Tasten, Bildschirm auf einem Arm
    („leucht-pult“ umfärbbar). 1,3 × 0,6 × 1,4 m, Bedienseite −y."""
    m = Modell("tankpult")
    lack = Stoff("lack-pult", (0.24, 0.28, 0.27), 0.5, 0.6)
    m.kasten((1.3, 0.5, 0.82), (0, 0.05, 0.06), lack, fase=0.015, boden=True)
    m.kasten((1.26, 0.46, 0.06), (0, 0.05, 0.0), LABOR_SOCKEL, fase=0.006, boden=True)
    for i in range(6):
        m.kasten((0.8, 0.012, 0.02), (0, -0.2, 0.2 + i * 0.06), SCHWARZ, fase=0.0)
    m.kasten((1.34, 0.6, 0.08), (0, 0.0, 0.86), lack, fase=0.015, boden=True, dreh=(14, 0, 0))
    m.kasten((1.1, 0.3, 0.012), (0, -0.05, 0.945), STAHL_DUNKEL, fase=0.004, boden=True, dreh=(14, 0, 0))
    for i in range(8):
        m.kasten((0.06, 0.06, 0.02), (-0.45 + i * 0.13, -0.12, 0.93 + 0.0), [LAMPE_GELB, CHROM, CHROM, LAMPE_ROT][i % 4],
                 fase=0.006, boden=True, dreh=(14, 0, 0))
    m.kasten((0.08, 0.08, 0.5), (0.0, 0.22, 0.9), STAHL_DUNKEL, fase=0.01, boden=True)
    m.kasten((1.2, 0.08, 0.36), (0, 0.2, 1.25), STAHL_DUNKEL, fase=0.015, boden=True, dreh=(-8, 0, 0))
    m.kasten((1.08, 0.01, 0.26), (0, 0.155, 1.3), Stoff("leucht-pult", (0.3, 1.0, 0.5), 0.3, 0.0, 1.1), fase=0.0, boden=True,
             dreh=(-8, 0, 0))
    m.fertig(verdeckung=0.6)


@modell
def tankrahmen():
    """Rahmen eines Wandtanks (r 0,7 m, 3,2 m hoch): Fuß- und Kopfring mit Bolzen, drei Streben, Ablassventil mit
    Handrad, Messleiste, Stutzen nach oben. Glas und Flüssigkeit setzt Godot. Ursprung = Tankmitte am Boden."""
    m = Modell("tankrahmen")
    r = 0.7
    m.drehteil([(0.0, 0.0), (r + 0.16, 0.0), (r + 0.16, 0.3), (r + 0.1, 0.4), (r - 0.04, 0.42), (0.0, 0.42)], (0, 0, 0), STAHL, 32)
    m.drehteil([(0.0, 2.9), (r - 0.04, 2.9), (r + 0.1, 2.92), (r + 0.16, 3.0), (r + 0.16, 3.2), (0.3, 3.28), (0.0, 3.28)],
               (0, 0, 0), STAHL, 32)
    for i in range(12):
        w = math.radians(i * 30 + 15)
        for z in (0.36, 2.94):
            m.zylinder(0.02, 0.04, ((r + 0.08) * math.cos(w), (r + 0.08) * math.sin(w), z), CHROM, 6)
    for w in (0, 120, 240):
        a = math.radians(w)
        m.kasten((0.06, 0.06, 2.5), ((r + 0.03) * math.cos(a), (r + 0.03) * math.sin(a), 0.42), STAHL_DUNKEL, fase=0.008,
                 boden=True, dreh=(0, 0, w))
    m.zylinder(0.12, 0.3, (0, 0, 3.26), STAHL_DUNKEL, 16, fase=0.01)
    m.zylinder(0.16, 0.06, (0, 0, 3.4), STAHL, 16, fase=0.01)
    # Ablass mit Handrad vorn (−y)
    m.rohr([(0, -0.85, 0.2), (0, -1.0, 0.2)], 0.05, STAHL, 12)
    m.ring(0.1, 0.012, (0, -1.0, 0.2), LACK_ROT, 20, 6, dreh=(90, 0, 0))
    m.kasten((0.18, 0.008, 0.016), (0, -1.0, 0.2), LACK_ROT, fase=0.0)
    m.kasten((0.04, 0.04, 2.3), (0.35, -0.68, 0.5), STAHL_DUNKEL, fase=0.006, boden=True)
    for i in range(10):
        m.kasten((0.03, 0.005, 0.004), (0.35, -0.703, 0.6 + i * 0.22), PAPIER, fase=0.0)
    m.fertig(verdeckung=0.5, strahlen=24)


# --- Reaktorhalle ----------------------------------------------------------------------------------------------------

@modell
def reaktorkern():
    """Reaktorkern (≈ 10,6 m): Druckbehälter mit 24 Rippen und Flanschen, fünf leuchtende Ringbänder und senkrechte
    Sichtschlitze („leucht-kern“), Haube mit 19 Steuerstabantrieben, Kabelbündel, zwölf Kühlstutzen am Fuß.
    Ursprung = Kernmitte am Boden des Beckens."""
    m = Modell("reaktorkern")
    kern = Stoff("leucht-kern", (0.25, 0.8, 1.0), 0.3, 0.0, 6.0)
    r = 2.3
    m.drehteil([(0.0, 0.5), (r + 0.2, 0.5), (r + 0.2, 0.9), (r, 1.0), (r, 9.3), (r + 0.25, 9.4), (r + 0.6, 9.4),
                (r + 0.6, 10.0), (1.6, 10.2), (0.0, 10.2)], (0, 0, 0), LACK_KERN, 48)
    for y in (1.5, 3.2, 4.9, 6.6, 8.3):
        m.drehteil([(r + 0.02, y - 0.13), (r + 0.06, y - 0.11), (r + 0.06, y + 0.11), (r + 0.02, y + 0.13)], (0, 0, 0), kern, 48)
        m.ring(r + 0.07, 0.03, (0, 0, y - 0.15), STAHL, 48, 6)
        m.ring(r + 0.07, 0.03, (0, 0, y + 0.15), STAHL, 48, 6)
    for i in range(24):
        w = math.radians(i * 15)
        c, s = math.cos(w), math.sin(w)
        m.kasten((0.14, 0.06, 8.2), ((r + 0.05) * c, (r + 0.05) * s, 1.0), STAHL_DUNKEL, fase=0.012, boden=True,
                 dreh=(0, 0, math.degrees(w) + 90))
        if i % 3 == 1:
            for y0 in (1.75, 3.45, 5.15, 6.85):
                m.kasten((0.05, 0.16, 1.2), ((r + 0.01) * c, (r + 0.01) * s, y0), kern, fase=0.0, boden=True,
                         dreh=(0, 0, math.degrees(w)))
    # Haube: Steuerstabantriebe im Sechseckmuster
    stellen = [(0.0, 0.0)] + [(0.55 * math.cos(math.radians(k * 60)), 0.55 * math.sin(math.radians(k * 60))) for k in range(6)]
    stellen += [(1.05 * math.cos(math.radians(k * 30 + 15)), 1.05 * math.sin(math.radians(k * 30 + 15))) for k in range(12)]
    for i, (x, y) in enumerate(stellen):
        hoch = 0.6 + 0.15 * (i % 3)
        m.zylinder(0.11, hoch, (x, y, 10.15), STAHL, 14, fase=0.01)
        m.zylinder(0.14, 0.06, (x, y, 10.15 + hoch), STAHL_DUNKEL, 14, fase=0.01)
        m.kasten((0.05, 0.05, 0.04), (x + 0.1, y, 10.15 + hoch * 0.6), [LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT][i % 3], fase=0.005)
    for k in range(8):
        w = math.radians(k * 45 + 10)
        m.rohr([(1.2 * math.cos(w), 1.2 * math.sin(w), 10.5), (1.9 * math.cos(w), 1.9 * math.sin(w), 10.4),
                (2.7 * math.cos(w), 2.7 * math.sin(w), 10.0), (2.85 * math.cos(w), 2.85 * math.sin(w), 9.5)], 0.04, GUMMI, 8, glatt=2)
    # Kühlstutzen am Fuß
    for i in range(12):
        w = math.radians(i * 30)
        c, s = math.cos(w), math.sin(w)
        m.zylinder(0.14, 1.9, (2.9 * c, 2.9 * s, 0.0), STAHL, 14, fase=0.01)
        m.zylinder(0.2, 0.08, (2.9 * c, 2.9 * s, 1.0), STAHL_DUNKEL, 14, fase=0.01)
        m.rohr([(2.9 * c, 2.9 * s, 1.8), (2.85 * c, 2.85 * s, 2.0), ((r + 0.3) * c, (r + 0.3) * s, 2.05)], 0.1, STAHL, 12, glatt=2)
    m.kasten((1.6, 0.01, 0.5), (0, -(r + 0.12), 7.5), Stoff("farbe-schrift-gelb", (0.85, 0.65, 0.1), 0.6), fase=0.0,
             boden=True)
    m.fertig(verdeckung=0.35, boden=False, strahlen=20, weite=1.0)


@modell
def reaktorpult():
    """Reaktorleitpult 4,4 m: Unterbau, Schräge mit Leuchttastern, hohe Rückwand mit Feldern für zwei Bildschirme,
    Zeigerinstrumente und Leuchtleiste. Bedienseite −y, Rückwand bei y = +0,32 … +0,4."""
    m = Modell("reaktorpult")
    lack = Stoff("lack-pult", (0.26, 0.29, 0.28), 0.5, 0.65)
    m.kasten((4.4, 0.7, 0.9), (0, -0.05, 0.06), lack, fase=0.015, boden=True)
    m.kasten((4.36, 0.66, 0.06), (0, -0.05, 0.0), LABOR_SOCKEL, fase=0.006, boden=True)
    for i in range(7):
        m.kasten((0.58, 0.02, 0.7), (-1.86 + i * 0.62, -0.41, 0.12), lack, fase=0.006, boden=True)
    m.kasten((4.44, 0.66, 0.07), (0, -0.08, 0.95), lack, fase=0.015, boden=True, dreh=(12, 0, 0))
    m.kasten((4.2, 0.44, 0.01), (0, -0.1, 1.025), STAHL_DUNKEL, fase=0.003, boden=True, dreh=(12, 0, 0))
    for i in range(9):
        x = -1.8 + i * 0.45
        m.kasten((0.18, 0.18, 0.03), (x, -0.1, 1.0), STAHL_DUNKEL, fase=0.008, boden=True, dreh=(12, 0, 0))
        m.kasten((0.14, 0.14, 0.03), (x, -0.1, 1.02), [LAMPE_ROT, LAMPE_BLAU, LAMPE_GELB][i % 3], fase=0.008, boden=True,
                 dreh=(12, 0, 0))
        m.kasten((0.03, 0.05, 0.05), (x + 0.15, -0.25, 1.0), CHROM, fase=0.005, boden=True, dreh=(12, 0, 0))
    m.kasten((4.4, 0.08, 1.3), (0, 0.36, 1.05), lack, fase=0.015, boden=True)
    m.kasten((4.44, 0.2, 0.1), (0, 0.3, 2.35), lack, fase=0.015, boden=True)
    m.kasten((4.2, 0.01, 0.04), (0, 0.205, 2.33), Stoff("leucht-messwand", (0.9, 0.95, 1.0), 0.3, 0.0, 1.6), fase=0.0, boden=True)
    for x in (-1.2, 1.2):
        m.kasten((1.66, 0.02, 1.0), (x, 0.315, 1.2), SCHWARZ, fase=0.0, boden=True)
    for i in range(5):
        x = -0.4 + i * 0.2
        m.zylinder(0.075, 0.03, (x * 1.0, 0.31, 1.95), SCHWARZ, 20, dreh=(90, 0, 0))
        m.zylinder(0.065, 0.006, (x * 1.0, 0.285, 1.95), PAPIER, 20, dreh=(90, 0, 0), fase=0.0)
        m.kasten((0.005, 0.004, 0.05), (x * 1.0 + 0.01, 0.28, 1.97), LACK_ROT, fase=0.0, dreh=(0, 30 - i * 15, 0))
    for i in range(4):
        m.kasten((0.06, 0.02, 0.06), (-0.3 + i * 0.2, 0.31, 1.55), [LAMPE_GRUEN, LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT][i], fase=0.008)
    m.kasten((0.35, 0.25, 0.02), (1.7, -0.25, 1.06), PAPIER, fase=0.0, boden=True, dreh=(12, 0, 8))
    m.fertig(verdeckung=0.6)


@modell
def abschirmblock():
    """Abschirmblock aus Beton 2,4 × 1,1 × 1,2 m: gefaste Kanten, zwei Hebeösen, Warnband oben, Schablonennummer."""
    m = Modell("abschirmblock")
    m.kasten((2.4, 1.1, 1.2), (0, 0, 0.0), BETON, fase=0.05, boden=True, segmente=2)
    m.kasten((2.44, 0.3, 0.05), (0, 0, 1.2), WARN, fase=0.01, boden=True)
    for x in (-0.8, 0.8):
        m.kasten((0.16, 0.16, 0.04), (x, 0.3, 1.2), STAHL_DUNKEL, fase=0.01, boden=True)
        m.ring(0.07, 0.018, (x, 0.3, 1.3), STAHL, 16, 6, dreh=(90, 0, 0))
    for y in (-0.552, 0.552):
        m.kasten((0.5, 0.004, 0.25), (0.7, y, 0.7), Stoff("farbe-schablone-hell", (0.75, 0.72, 0.6), 0.9), fase=0.0)
        m.kasten((2.3, 0.006, 0.04), (0, y, 0.12), Stoff("farbe-schmutz", (0.18, 0.17, 0.15), 0.95), fase=0.0)
    m.fertig(verdeckung=0.6)


@modell
def flutlicht():
    """Flutlicht-Kopf 0,7 × 0,4 × 0,5: Gehäuse mit Kühlrippen hinten, Reflektorrand, Scheibe („leucht-flut“), Bügel mit
    Stellrad. Strahlt nach +y (Godot −z, für look_at); Ursprung in der Gehäusemitte."""
    m = Modell("flutlicht")
    m.kasten((0.7, 0.3, 0.5), (0, -0.05, -0.25), STAHL_DUNKEL, fase=0.03, boden=True)
    for i in range(9):
        m.kasten((0.012, 0.1, 0.44), (-0.3 + i * 0.075, -0.25, -0.22), STAHL_DUNKEL, fase=0.0, boden=True)
    m.kasten((0.74, 0.08, 0.54), (0, 0.13, -0.27), STAHL, fase=0.02, boden=True)
    m.kasten((0.62, 0.02, 0.42), (0, 0.17, -0.21), Stoff("leucht-flut", (0.95, 0.97, 1.0), 0.2, 0.0, 8.0), fase=0.0, boden=True)
    for k in range(3):
        m.kasten((0.64, 0.012, 0.012), (0, 0.182, -0.1 + k * 0.1), STAHL, fase=0.0)
    for x in (-0.4, 0.4):
        m.kasten((0.04, 0.08, 0.5), (x, 0.0, -0.25), LACK_GRAU, fase=0.008, boden=True)
        m.zylinder(0.07, 0.04, (x + (0.02 if x > 0 else -0.06), 0.0, 0.0), STAHL_DUNKEL, 16, dreh=(0, 90, 0))
    m.rohr([(-0.4, 0.0, 0.25), (0.0, 0.0, 0.4), (0.4, 0.0, 0.25)], 0.02, LACK_GRAU, 8, glatt=2)
    m.fertig(verdeckung=0.4, boden=False, strahlen=16)


# --- Generatorraum ---------------------------------------------------------------------------------------------------

@modell
def hauptschalter():
    """Hauptstrompult an der Wand: Unterbau, Schräge mit Messinstrumenten, Rückwand mit Rahmen, großer Messerschalter
    mit Hebel (rot). 1,8 × 0,7 × 2,6 m, Ursprung = Pultmitte am Boden, Bedienseite −y."""
    m = Modell("hauptschalter")
    lack = Stoff("lack-pult", (0.28, 0.3, 0.29), 0.5, 0.65)
    m.kasten((1.8, 0.7, 1.16), (0, 0, 0.06), lack, fase=0.015, boden=True)
    m.kasten((1.76, 0.66, 0.06), (0, 0, 0.0), LABOR_SOCKEL, fase=0.006, boden=True)
    for dx in (-0.45, 0.45):
        m.kasten((0.84, 0.02, 0.98), (dx, -0.355, 0.12), lack, fase=0.006, boden=True)
        m.kasten((0.04, 0.03, 0.2), (dx + (0.36 if dx < 0 else -0.36), -0.37, 0.55), CHROM, fase=0.006, boden=True)
    m.kasten((1.84, 0.6, 0.06), (0, -0.05, 1.22), STAHL_DUNKEL, fase=0.01, boden=True)
    m.kasten((1.6, 0.12, 1.02), (0, 0.3, 1.28), lack, fase=0.015, boden=True)
    m.kasten((1.5, 0.01, 0.9), (0, 0.235, 1.34), STAHL_DUNKEL, fase=0.0, boden=True)
    for i in range(4):
        x = -0.6 + i * 0.4
        m.zylinder(0.11, 0.03, (x, 0.235, 1.6), SCHWARZ, 20, dreh=(90, 0, 0))
        m.zylinder(0.1, 0.006, (x, 0.205, 1.6), PAPIER, 20, dreh=(90, 0, 0), fase=0.0)
        m.kasten((0.006, 0.004, 0.08), (x - 0.02, 0.2, 1.62), LACK_ROT, fase=0.0, dreh=(0, 50, 0))
    # Messerschalter: Grundplatte, Kontakte, Hebel nach oben-vorn
    m.kasten((0.6, 0.4, 0.06), (0, -0.05, 1.28), SCHWARZ, fase=0.01, boden=True)
    for x in (-0.18, 0.0, 0.18):
        m.kasten((0.05, 0.08, 0.16), (x, 0.08, 1.34), MESSING, fase=0.006, boden=True)
        m.kasten((0.03, 0.34, 0.02), (x, -0.06, 1.44), MESSING, fase=0.004, boden=True, dreh=(-35, 0, 0))
    m.zylinder(0.025, 0.46, (-0.23, -0.12, 1.4), CHROM, 12, dreh=(0, 90, 0))
    m.rohr([(0.0, -0.12, 1.4), (0.0, -0.3, 1.62)], 0.025, LACK_ROT, 10)
    m.zylinder(0.045, 0.18, (0.0, -0.3, 1.6), LACK_ROT, 14, dreh=(-40, 0, 0), fase=0.015)
    m.kasten((0.5, 0.004, 0.08), (0, -0.356, 1.0), Stoff("farbe-warnschild", (0.85, 0.65, 0.1), 0.6), fase=0.0)
    m.fertig(verdeckung=0.6, wand=0.4)


@modell
def dieseltank():
    """Liegender Dieseltank (r 1,25 m, 5,4 m lang, längs y) auf zwei Betonsätteln mit Spannbändern, Domdeckel, Leiter,
    Füllstutzen und Füllstandsanzeige. Ursprung = Mitte am Boden."""
    m = Modell("dieseltank")
    lack = Stoff("lack-diesel", (0.34, 0.25, 0.16), 0.7, 0.55)
    z = 1.75
    m.drehteil([(0.0, -2.7), (0.9, -2.7), (1.2, -2.6), (1.25, -2.45), (1.25, 2.45), (1.2, 2.6), (0.9, 2.7), (0.0, 2.7)],
               (0, 0, z), lack, 40, dreh=(90, 0, 0))
    for y in (-2.45, -1.2, 0.0, 1.2, 2.45):
        m.ring(1.255, 0.02, (0, y, z), STAHL_DUNKEL, 40, 6, dreh=(90, 0, 0))
    for y in (-1.8, 1.8):
        m.kasten((2.2, 0.5, 0.6), (0, y, 0.0), BETON, fase=0.03, boden=True)
        m.drehteil([(1.25, -0.25), (1.31, -0.25), (1.31, 0.25), (1.25, 0.25)], (0, y, z), STAHL_DUNKEL, 40, dreh=(90, 0, 0), bogen=180)
        m.kasten((0.6, 0.3, 0.6), (-0.8, y, 0.5), BETON, fase=0.02, boden=True)
        m.kasten((0.6, 0.3, 0.6), (0.8, y, 0.5), BETON, fase=0.02, boden=True)
    m.zylinder(0.36, 0.2, (0, 0.6, z + 1.2), lack, 24, fase=0.02)
    m.zylinder(0.4, 0.05, (0, 0.6, z + 1.4), STAHL_DUNKEL, 24, fase=0.01)
    for i in range(12):
        w = math.radians(i * 30)
        m.zylinder(0.02, 0.04, (0.36 * math.cos(w), 0.6 + 0.36 * math.sin(w), z + 1.45), CHROM, 6)
    m.zylinder(0.07, 0.35, (0.0, -1.0, z + 1.2), STAHL, 12)
    m.zylinder(0.1, 0.06, (0.0, -1.0, z + 1.55), LACK_GELB, 12, fase=0.01)
    # Leiter an der +x-Seite
    for y in (-0.35, 0.05):
        m.rohr([(1.45, y, 0.0), (1.45, y, z + 0.4), (1.1, y, z + 1.0)], 0.025, LACK_GELB, 8, glatt=2)
    for i in range(7):
        m.rohr([(1.45, -0.35, 0.3 + i * 0.3), (1.45, 0.05, 0.3 + i * 0.3)], 0.016, LACK_GELB, 6)
    # Füllstandsrohr an der −x-Seite
    m.zylinder(0.03, 2.0, (-1.32, 1.6, 0.75), GLAS, 10, fase=0.0)
    m.zylinder(0.022, 1.0, (-1.32, 1.6, 0.75), Stoff("farbe-diesel", (0.55, 0.35, 0.1), 0.2), 10, fase=0.0)
    for zz in (0.72, 2.75):
        m.kasten((0.1, 0.1, 0.06), (-1.3, 1.6, zz), STAHL, fase=0.01, boden=True)
    m.fertig(verdeckung=0.5, strahlen=24, weite=0.8)


@modell
def kessel():
    """Stehender Kühlwasserkessel auf vier Beinen: Mantel mit Schweißnähten, Klöpperboden, kegeliger Auslauf mit Schieber,
    Manometer, Sicherheitsventil, Steigleiter. r 0,8 m, 3,4 m hoch."""
    m = Modell("kessel")
    lack = Stoff("lack-kessel", (0.2, 0.3, 0.33), 0.55, 0.5)
    m.drehteil([(0.0, 0.6), (0.15, 0.6), (0.15, 0.75), (0.8, 1.25), (0.8, 2.9), (0.7, 3.15), (0.4, 3.3), (0.0, 3.34)],
               (0, 0, 0), lack, 32)
    for z in (1.3, 2.1, 2.85):
        m.ring(0.802, 0.012, (0, 0, z), STAHL_DUNKEL, 32, 5)
    for w in (45, 135, 225, 315):
        a = math.radians(w)
        m.rohr([(0.95 * math.cos(a), 0.95 * math.sin(a), 0.0), (0.78 * math.cos(a), 0.78 * math.sin(a), 1.6)], 0.05, STAHL_DUNKEL, 10)
        m.kasten((0.2, 0.2, 0.03), (0.95 * math.cos(a), 0.95 * math.sin(a), 0.0), STAHL_DUNKEL, fase=0.006, boden=True)
    m.zylinder(0.1, 0.3, (0, 0, 0.3), STAHL, 14)
    m.ring(0.12, 0.015, (0, -0.12, 0.42), LACK_ROT, 18, 6, dreh=(90, 0, 0))
    m.rohr([(0, 0, 0.42), (0, -0.12, 0.42)], 0.015, STAHL, 6)
    m.zylinder(0.08, 0.05, (0.0, -0.8, 2.2), SCHWARZ, 18, dreh=(90, 0, 0))
    m.zylinder(0.07, 0.006, (0.0, -0.85, 2.2), PAPIER, 18, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.05, 0.3, (0.25, 0.0, 3.25), STAHL, 12)
    m.zylinder(0.07, 0.1, (0.25, 0.0, 3.55), LACK_ROT, 12, fase=0.01)
    m.rohr([(-0.3, 0.2, 3.2), (-0.3, 0.2, 3.9)], 0.07, STAHL, 12)
    for x in (0.86, 1.18):
        m.rohr([(x, -0.3, 0.0), (x, -0.3, 3.1)], 0.02, LACK_GELB, 6)
    for i in range(10):
        m.rohr([(0.86, -0.3, 0.3 + i * 0.3), (1.18, -0.3, 0.3 + i * 0.3)], 0.014, LACK_GELB, 6)
    m.kasten((0.4, 0.004, 0.2), (0, -0.803, 1.7), Stoff("farbe-warnschild", (0.85, 0.65, 0.1), 0.6), fase=0.0)
    m.fertig(verdeckung=0.55, strahlen=24)


# --- Küche -----------------------------------------------------------------------------------------------------------

@modell
def herd():
    """Großküchenherd aus Edelstahl 1,4 × 0,85 × 0,9 m: vier gusseiserne Kochstellen, Backofentür mit Fenster,
    Drehknöpfe, Griffstange, Spritzschutz hinten. Bedienseite −y."""
    m = Modell("herd")
    m.kasten((1.4, 0.82, 0.8), (0, 0.0, 0.08), EDEL, fase=0.01, boden=True)
    m.kasten((1.36, 0.78, 0.08), (0, 0.02, 0.0), STAHL_DUNKEL, fase=0.006, boden=True)
    m.kasten((1.44, 0.86, 0.04), (0, 0.0, 0.88), EDEL, fase=0.008, boden=True)
    m.kasten((1.44, 0.04, 0.25), (0, 0.41, 0.9), EDEL, fase=0.008, boden=True)
    for dx in (-0.35, 0.35):
        for dy in (-0.18, 0.2):
            m.zylinder(0.15, 0.02, (dx, dy, 0.915), STAHL_DUNKEL, 20, fase=0.004)
            for k in range(4):
                m.kasten((0.3, 0.025, 0.02), (dx, dy, 0.935), SCHWARZ, fase=0.003, dreh=(0, 0, k * 45))
    m.kasten((1.1, 0.02, 0.5), (0, -0.42, 0.22), EDEL, fase=0.008, boden=True)
    m.kasten((0.6, 0.025, 0.25), (0, -0.425, 0.32), SCHWARZ, fase=0.006, boden=True)
    m.rohr([(-0.45, -0.47, 0.76), (0.45, -0.47, 0.76)], 0.016, CHROM, 10)
    for x in (-0.45, 0.45):
        m.rohr([(x, -0.47, 0.76), (x, -0.42, 0.76)], 0.012, CHROM, 8)
    for i in range(6):
        m.zylinder(0.03, 0.03, (-0.55 + i * 0.22, -0.41, 0.82), SCHWARZ, 12, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.6)


@modell
def haube():
    """Dunstabzugshaube 4,8 × 1,0 m mit Fettfiltern, Lampen („leucht-haube“) und Abluftschacht bis zur Decke (0,9 m).
    Ursprung = Mitte der Unterkante, Wand bei y = +0,5."""
    m = Modell("haube")
    m.kasten((4.8, 1.0, 0.1), (0, 0, 0.0), EDEL, fase=0.01, boden=True)
    m.platte([(-2.4, -0.5), (2.4, -0.5), (2.4, 0.5), (-2.4, 0.5)], 0.02, (0, 0, 0.1), EDEL)
    m.kasten((4.6, 0.7, 0.4), (0, 0.15, 0.1), EDEL, fase=0.02, boden=True, dreh=(0, 0, 0))
    m.kasten((4.8, 0.3, 0.4), (0, -0.4, 0.1), EDEL, fase=0.01, boden=True, dreh=(-25, 0, 0))
    for i in range(6):
        m.kasten((0.7, 0.6, 0.01), (-1.95 + i * 0.78, 0.05, -0.005), STAHL, fase=0.0, boden=True)
        for k in range(8):
            m.kasten((0.66, 0.012, 0.004), (-1.95 + i * 0.78, -0.2 + k * 0.07, -0.009), STAHL_DUNKEL, fase=0.0, boden=True)
    for x in (-1.6, 0.0, 1.6):
        m.kasten((0.3, 0.12, 0.01), (x, -0.4, -0.006), Stoff("leucht-haube", (1.0, 0.92, 0.75), 0.3, 0.0, 2.0), fase=0.0, boden=True)
    m.kasten((1.0, 0.6, 0.9), (0, 0.15, 0.5), EDEL, fase=0.01, boden=True)
    m.fertig(verdeckung=0.4, boden=False, strahlen=20)


@modell
def kuechentisch():
    """Arbeitstisch aus Edelstahl 2,6 × 0,9 × 0,9 m mit Aufkantung, Unterboden voller Töpfe und Bleche, Schneidbrett."""
    m = Modell("kuechentisch")
    m.kasten((2.6, 0.9, 0.04), (0, 0, 0.86), EDEL, fase=0.008, boden=True)
    m.kasten((2.6, 0.03, 0.08), (0, 0.435, 0.9), EDEL, fase=0.006, boden=True)
    for x in (-1.24, 1.24):
        for y in (-0.39, 0.39):
            m.kasten((0.045, 0.045, 0.86), (x, y, 0.0), EDEL, fase=0.006, boden=True)
            m.zylinder(0.03, 0.03, (x, y, 0.0), GUMMI, 10)
    m.kasten((2.5, 0.82, 0.025), (0, 0, 0.18), EDEL, fase=0.004, boden=True)
    for i, x in enumerate((-0.9, -0.45, 0.1, 0.65)):
        r = 0.16 + 0.03 * (i % 2)
        m.drehteil([(0.0, 0.0), (r, 0.0), (r, 0.22 - 0.04 * i), (r + 0.01, 0.22 - 0.04 * i), (r - 0.01, 0.2 - 0.04 * i),
                    (r - 0.01, 0.01), (0.0, 0.01)], (x, 0.0, 0.205), STAHL_HELL, 18)
    for k in range(4):
        m.kasten((0.6, 0.4, 0.012), (1.0, 0.0, 0.205 + k * 0.014), STAHL, fase=0.002, boden=True, dreh=(0, 0, 3 * k))
    m.kasten((0.6, 0.4, 0.04), (-0.6, 0.0, 0.9), Stoff("holz-brett", (0.45, 0.33, 0.2), 0.7), fase=0.006, boden=True)
    m.fertig(verdeckung=0.6)


@modell
def kuechenregal():
    """Wandregal der Küche aus gelochtem Blech: drei Böden in 0,5 · 1,1 · 1,7 m, Seitenwangen. 0,4 × 2,6 × 1,8 m,
    längs y, Ursprung an der Wand (Wand bei x = +0,2 … Regal reicht nach −x)."""
    m = Modell("kuechenregal")
    for y in (-1.3, 1.3):
        m.kasten((0.4, 0.04, 1.8), (-0.2, y, 0.0), STAHL_HELL, fase=0.006, boden=True)
    for z in (0.5, 1.1, 1.7):
        m.kasten((0.4, 2.6, 0.03), (-0.2, 0.0, z - 0.03), STAHL_HELL, fase=0.004, boden=True)
        m.kasten((0.012, 2.6, 0.05), (-0.395, 0.0, z - 0.035), STAHL_HELL, fase=0.002, boden=True)
    rnd = random.Random(5)
    for z in (1.7,):   # unten stellt Godot Dosen zum Beschießen hin
        y = -1.15
        while y < 1.15:
            if rnd.random() < 0.55:
                y += 0.25
                continue
            r = rnd.uniform(0.07, 0.11)
            m.drehteil([(0.0, 0.0), (r, 0.0), (r, 0.3), (r * 0.9, 0.34), (0.0, 0.34)], (-0.2, y + r, z), STAHL_HELL, 14)
            m.kasten((0.004, r * 1.6, 0.14), (-0.2 - r - 0.002, y + r, z + 0.08), PAPIER, fase=0.0, boden=True)
            y += 2 * r + 0.05
    m.fertig(verdeckung=0.55)


@modell
def topf():
    """Großer Suppentopf mit Henkeln und schräg aufgelegtem Deckel (r 0,34 × 0,44 m), oben offen für den Eintopf."""
    m = Modell("topf")
    m.drehteil([(0.0, 0.0), (0.33, 0.0), (0.34, 0.02), (0.34, 0.44), (0.355, 0.45), (0.33, 0.45), (0.32, 0.43),
                (0.32, 0.02), (0.0, 0.02)], (0, 0, 0), STAHL_HELL, 28)
    for s in (-1, 1):
        m.rohr([(s * 0.33, -0.08, 0.36), (s * 0.43, -0.06, 0.38), (s * 0.43, 0.06, 0.38), (s * 0.33, 0.08, 0.36)], 0.014,
               STAHL_HELL, 8, glatt=2)
    m.fertig(verdeckung=0.5)


# --- Rüstkammer ------------------------------------------------------------------------------------------------------

@modell
def drehbank():
    """Leit- und Zugspindeldrehbank 2,4 × 0,8 × 1,4 m: zwei Unterschränke, Bett mit Prismenführung, Spindelkasten mit
    Wahlhebeln, Futter, Bettschlitten mit Planschlitten und Stahlhalter, Reitstock, Spindeln, Spänewanne, Schutzwand,
    Maschinenleuchte. Bedienseite −y."""
    m = Modell("drehbank")
    lack = Stoff("lack-maschine", (0.27, 0.33, 0.3), 0.5, 0.45)
    for x in (-0.85, 0.75):
        m.kasten((0.62, 0.56, 0.8), (x, 0.0, 0.0), lack, fase=0.012, boden=True)
        m.kasten((0.5, 0.02, 0.6), (x, -0.29, 0.1), lack, fase=0.006, boden=True)
        m.kasten((0.02, 0.03, 0.14), (x + 0.2, -0.31, 0.45), CHROM, fase=0.004, boden=True)
    m.kasten((2.3, 0.62, 0.06), (0, 0.0, 0.8), STAHL_DUNKEL, fase=0.008, boden=True)
    m.kasten((2.3, 0.42, 0.18), (0, 0.05, 0.86), lack, fase=0.012, boden=True)
    for y in (-0.08, 0.18):
        m.kasten((2.2, 0.06, 0.03), (0.05, y, 1.04), STAHL_HELL, fase=0.006, boden=True, dreh=(0, 45, 0))
    # Spindelkasten links
    m.kasten((0.55, 0.5, 0.46), (-0.88, 0.05, 1.04), lack, fase=0.02, boden=True)
    m.kasten((0.5, 0.02, 0.36), (-0.88, -0.205, 1.09), lack, fase=0.006, boden=True)
    for i, x in enumerate((-1.02, -0.88, -0.74)):
        m.zylinder(0.035, 0.03, (x, -0.21, 1.36), SCHWARZ, 14, dreh=(90, 0, 0))
        m.rohr([(x, -0.23, 1.36), (x + 0.03, -0.32, 1.42 - 0.04 * i)], 0.009, CHROM, 6)
        m.kugel(0.022, (x + 0.03, -0.33, 1.42 - 0.04 * i), SCHWARZ, 10)
    m.kasten((0.18, 0.012, 0.1), (-0.88, -0.216, 1.18), PAPIER, fase=0.0, boden=True)
    # Futter mit Backen
    m.zylinder(0.13, 0.12, (-0.6, 0.05, 1.27), STAHL, 24, dreh=(0, 90, 0), fase=0.01)
    for k in range(3):
        w = math.radians(k * 120 + 90)
        m.kasten((0.04, 0.03, 0.06), (-0.47, 0.05 + 0.08 * math.cos(w), 1.27 + 0.08 * math.sin(w)), STAHL_HELL, fase=0.004,
                 dreh=(math.degrees(w), 0, 0))
    m.zylinder(0.025, 0.35, (-0.48, 0.05, 1.27), STAHL_HELL, 12, dreh=(0, 90, 0))
    # Bettschlitten mit Planschlitten und Stahlhalter
    m.kasten((0.36, 0.52, 0.12), (0.05, 0.03, 1.04), lack, fase=0.012, boden=True)
    m.kasten((0.32, 0.04, 0.3), (0.05, -0.25, 0.82), lack, fase=0.01, boden=True)
    m.ring(0.07, 0.012, (0.0, -0.29, 0.96), CHROM, 18, 6, dreh=(90, 0, 0))
    m.kasten((0.2, 0.26, 0.06), (0.05, 0.0, 1.16), STAHL_DUNKEL, fase=0.008, boden=True)
    m.kasten((0.09, 0.09, 0.09), (0.05, -0.02, 1.22), STAHL, fase=0.006, boden=True)
    m.kasten((0.02, 0.14, 0.02), (0.05, 0.08, 1.27), STAHL_HELL, fase=0.003, boden=True)
    # Reitstock rechts
    m.kasten((0.26, 0.3, 0.2), (0.85, 0.05, 1.04), lack, fase=0.012, boden=True)
    m.zylinder(0.06, 0.25, (0.72, 0.05, 1.27), lack, 18, dreh=(0, 90, 0), fase=0.008)
    m.zylinder(0.03, 0.08, (0.64, 0.05, 1.27), STAHL_HELL, 12, dreh=(0, 90, 0), radius_oben=0.005)
    m.ring(0.06, 0.01, (1.0, 0.05, 1.27), CHROM, 16, 6, dreh=(0, 90, 0))
    # Leit- und Zugspindel, Spänewanne, Schutzwand, Leuchte
    for z in (0.95, 0.9):
        m.zylinder(0.012, 1.7, (-0.6, -0.24, z), STAHL_HELL, 8, dreh=(0, 90, 0))
    m.kasten((2.3, 0.7, 0.04), (0, 0.0, 0.8), STAHL, fase=0.004, boden=True)
    m.kasten((2.2, 0.03, 0.5), (0.05, 0.33, 1.04), STAHL, fase=0.006, boden=True)
    m.rohr([(-1.0, 0.33, 1.5), (-0.9, 0.25, 1.75), (-0.6, 0.0, 1.8)], 0.014, STAHL_DUNKEL, 8, glatt=2)
    m.zylinder(0.07, 0.12, (-0.6, 0.0, 1.68), LACK_GELB, 16, fase=0.01, radius_oben=0.04)
    m.zylinder(0.06, 0.005, (-0.6, 0.0, 1.677), Stoff("leucht-dreh", (1.0, 0.9, 0.7), 0.3, 0.0, 2.0), 16, fase=0.0)
    m.fertig(verdeckung=0.6)
