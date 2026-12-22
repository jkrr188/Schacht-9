"""Requisiten der Schaltwarte (maps/bunker/kolonie/schaltwarte.gd): Umspanner, Hörnerblitzableiter, Schaltwand aus Marmor
mit Messerschaltern und Zeigern, ihr großer Hebel und die Blitzmasten der Stromfallen.

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben.
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

PORZELLAN = Stoff("lack-porzellan", (0.4, 0.17, 0.08), 0.2, 0.05)      # braun glasiert, wie auf alten Zechen
PORZELLAN_HELL = Stoff("lack-porzellan-hell", (0.8, 0.78, 0.7), 0.2, 0.05)
KUPFER = Stoff("kupfer", (0.72, 0.34, 0.17), 0.3, 1.0)
MARMOR = Stoff("farbe-marmor", (0.72, 0.71, 0.67), 0.25)
MARMOR_ADER = Stoff("farbe-marmor-ader", (0.4, 0.41, 0.4), 0.3)
KESSEL = Stoff("lack-kessel", (0.2, 0.26, 0.25), 0.5, 0.4)
SCHALTLICHT = Stoff("leucht-schalt", (0.45, 0.85, 1.0), 0.3, 0.0, 2.2, eigen=True)
ZEIGERLICHT = Stoff("leucht-zeiger", (1.0, 0.8, 0.5), 0.3, 0.0, 1.0)


def _isolator(m: Modell, x: float, y: float, z: float, hoehe: float, radius: float = 0.09, s: Stoff = PORZELLAN) -> float:
    """Porzellanstapel mit Schirmen, gibt die Oberkante zurück."""
    n = max(3, round(hoehe / 0.09))
    profil = [(0.0, 0.0), (radius * 0.6, 0.0)]
    for i in range(n):
        u = hoehe * i / n
        d = hoehe / n
        r = radius * (1.0 - 0.18 * i / n)
        profil += [(r * 0.55, u + d * 0.1), (r, u + d * 0.35), (r * 0.96, u + d * 0.5), (r * 0.55, u + d * 0.85)]
    profil += [(radius * 0.4, hoehe), (0.0, hoehe)]
    m.drehteil(profil, (x, y, z), s, 18)
    m.zylinder(radius * 0.42, 0.05, (x, y, z + hoehe), KUPFER, 12)
    return z + hoehe + 0.05


@modell
def umspanner():
    """Umspanner (1,9 × 1,2 × 2,75 m, Front −y): Ölkessel mit Kühlrippen, drei Durchführungen aus Porzellan mit
    Kupferschienen, Ausdehnungsgefäß, Ventilrad, Typenschild. Ursprung Mitte unten."""
    m = Modell("umspanner")
    for x in (-0.6, 0.6):
        m.kasten((0.16, 1.1, 0.12), (x, 0, 0), STAHL_DUNKEL, 0.01, boden=True)
        for y in (-0.4, 0.4):
            m.zylinder(0.09, 0.07, (x - 0.035, y, 0.09), STAHL, 16, dreh=(0, 90, 0))
    m.kasten((1.5, 0.8, 1.35), (0, 0, 0.14), KESSEL, 0.03, boden=True)
    m.kasten((1.62, 0.92, 0.07), (0, 0, 1.49), STAHL_DUNKEL, 0.012, boden=True)
    for i in range(10):   # Schrauben am Deckel
        m.zylinder(0.018, 0.025, (-0.72 + i * 0.16, -0.42, 1.56), STAHL_HELL, 6)
    for i in range(11):   # Kühlrippen vorn und hinten
        x = -0.68 + i * 0.136
        for y in (-0.5, 0.5):
            m.kasten((0.028, 0.2, 1.1), (x, y, 0.26), KESSEL, 0.006, boden=True)
    for y in (-0.5, 0.5):
        for z in (0.32, 1.28):
            m.rohr([(-0.74, y * 1.08, z), (0.74, y * 1.08, z)], 0.035, KESSEL, 10)
    for x in (-0.48, 0.0, 0.48):
        o = _isolator(m, x, -0.12, 1.56, 0.62, 0.11)
        m.kugel(0.055, (x, -0.12, o + 0.03), KUPFER, 14)
        m.rohr([(x, -0.12, o + 0.05), (x, -0.05, o + 0.28), (x, 0.3, o + 0.42)], 0.016, KUPFER, 8, glatt=3)
    # Ausdehnungsgefäß quer hinten, Rohr zum Kessel
    m.zylinder(0.17, 1.1, (-0.55, 0.3, 1.86), KESSEL, 20, dreh=(0, 90, 0), fase=0.02)
    m.rohr([(0.3, 0.3, 1.72), (0.3, 0.3, 1.5)], 0.04, STAHL, 10)
    m.zylinder(0.05, 0.012, (0.56, 0.3, 1.86), ZEIGERLICHT, 14, dreh=(0, 90, 0))
    # Typenschild, Ventilrad, Warnblitz
    m.kasten((0.34, 0.012, 0.2), (0.0, -0.612, 0.9), MESSING, 0.003)
    m.ring(0.085, 0.014, (0.62, -0.66, 0.42), LACK_ROT, 20, 8, dreh=(90, 0, 0))
    m.rohr([(0.62, -0.4, 0.42), (0.62, -0.67, 0.42)], 0.016, STAHL_HELL, 8)
    m.fertig(verdeckung=0.6, weite=0.4, strahlen=16)


@modell
def funkenhorn():
    """Hörnerblitzableiter (2,4 m): Sockel mit zwei Isolatoren und zwei auseinanderlaufenden Kupferhörnern, zwischen denen
    der Lichtbogen aufsteigt (unten 0,14 m bei z = 1,0, oben 0,9 m bei z = 2,35). Ursprung Mitte unten."""
    m = Modell("funkenhorn")
    m.kasten((0.9, 0.6, 0.12), (0, 0, 0), STAHL_DUNKEL, 0.012, boden=True)
    m.kasten((0.7, 0.44, 0.34), (0, 0, 0.12), KESSEL, 0.02, boden=True)
    m.kasten((0.3, 0.012, 0.16), (0, -0.226, 0.3), MESSING, 0.003)
    for s in (-1, 1):
        o = _isolator(m, s * 0.2, 0, 0.46, 0.46, 0.1, PORZELLAN_HELL)
        m.rohr([(s * 0.2, 0, o - 0.02), (s * 0.09, 0, o + 0.04), (s * 0.07, 0, o + 0.12), (s * 0.13, 0, o + 0.55),
                (s * 0.27, 0, o + 1.0), (s * 0.47, 0, o + 1.38)], 0.022, KUPFER, 10, glatt=4)
        m.kugel(0.04, (s * 0.47, 0, o + 1.39), KUPFER, 12)
    m.fertig(verdeckung=0.5, weite=0.35, strahlen=16)


HEBEL_X = (-1.8, -0.6, 0.6, 1.8)


@modell
def schaltwand():
    """Schaltwand (5,2 × 0,55 × 2,7 m, an der Wand, Front −y): vier Marmorfelder im Stahlrahmen, je Feld ein Zeigergerät,
    Messerschalter und eine Lampe, darunter die Drehachse des Hebels (z = 1,05, HEBEL_X; Hebel = schalthebel), oben eine
    Leiste mit Lampen (leucht-schalt), unten Lochblech. Ursprung an der Wand, Mitte unten."""
    m = Modell("schaltwand")
    for x in (-2.55, -1.2, 0.0, 1.2, 2.55):
        m.kasten((0.09, 0.3, 2.6), (x, -0.15, 0), STAHL_DUNKEL, 0.008, boden=True)
    m.kasten((5.2, 0.36, 0.1), (0, -0.18, 2.6), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((5.2, 0.42, 0.12), (0, -0.21, 0), STAHL_DUNKEL, 0.01, boden=True)
    for i, x in enumerate(HEBEL_X):
        b = 1.24 if abs(x) < 1.0 else 1.26
        m.kasten((b - 0.04, 0.05, 1.95), (x, -0.24, 0.62), MARMOR, 0.006, boden=True)
        z0 = 0.8 + 0.17 * i
        for k in range(3):   # Adern im Marmor
            m.rohr([(x - 0.55, -0.2655, z0 + k * 0.5), (x - 0.12, -0.2655, z0 + 0.14 + k * 0.5), (x + 0.2, -0.2655, z0 + 0.05 + k * 0.5),
                    (x + 0.55, -0.2655, z0 + 0.24 + k * 0.5)], 0.0035, MARMOR_ADER, 4, glatt=2)
        m.kasten((b - 0.06, 0.02, 0.46), (x, -0.25, 0.14), GITTER, 0.0, boden=True)
        # Zeigergerät
        m.zylinder(0.19, 0.07, (x, -0.26, 2.2), MESSING, 32, dreh=(90, 0, 0), fase=0.012)
        m.zylinder(0.165, 0.012, (x, -0.325, 2.2), ZEIGERLICHT, 32, dreh=(90, 0, 0))
        w = math.radians(140 - i * 28)
        m.kasten((0.13, 0.006, 0.008), (x + 0.055 * math.cos(w), -0.341, 2.17 + 0.055 * math.sin(w)), SCHWARZ, 0.0, dreh=(0, -math.degrees(w), 0))
        for k in range(7):
            a = math.radians(20 + k * 23.3)
            m.kasten((0.022, 0.005, 0.005), (x + 0.135 * math.cos(a), -0.339, 2.16 + 0.135 * math.sin(a)), SCHWARZ, 0.0, dreh=(0, -math.degrees(a), 0))
        # Messerschalter links und rechts vom Hebel
        for s in (-1, 1):
            xs = x + s * 0.42
            for z in (1.35, 1.72):
                m.kasten((0.1, 0.05, 0.05), (xs, -0.285, z), KUPFER, 0.005)
            m.kasten((0.03, 0.022, 0.4), (xs, -0.32, 1.54), KUPFER, 0.003)
            m.kugel(0.028, (xs, -0.35, 1.76), HOLZ_DUNKEL, 12)
            m.rohr([(xs, -0.29, 1.33), (xs, -0.29, 0.95), (x + s * 0.2, -0.29, 0.8), (x + s * 0.2, -0.29, 0.64)], 0.011, KUPFER, 8, glatt=2)
        # Lampe über dem Hebel, Lagerbock des Hebels, Schlitzplatte
        m.zylinder(0.045, 0.05, (x, -0.26, 1.86), MESSING, 18, dreh=(90, 0, 0))
        m.kugel(0.04, (x, -0.32, 1.86), SCHALTLICHT, 14)
        m.kasten((0.2, 0.03, 0.62), (x, -0.275, 1.2), STAHL, 0.004)
        for s in (-1, 1):
            m.kasten((0.03, 0.16, 0.16), (x + s * 0.07, -0.34, 1.05), STAHL_DUNKEL, 0.006)
        m.zylinder(0.022, 0.2, (x - 0.1, -0.38, 1.05), STAHL_HELL, 12, dreh=(0, 90, 0))
    for i in range(20):
        m.kugel(0.02, (-2.38 + i * 0.25, -0.375, 2.65), SCHALTLICHT, 8)
    m.fertig(verdeckung=0.45, wand=0.0, weite=0.35, strahlen=16)


@modell
def schalthebel():
    """Großer Hebel der Schaltwand: Gabel und Stange mit Bakelitgriff (Ursprung in der Drehachse, Griff bei z = 0,55)."""
    m = Modell("schalthebel")
    m.zylinder(0.045, 0.1, (-0.05, 0, 0), STAHL_DUNKEL, 18, dreh=(0, 90, 0))
    m.kasten((0.05, 0.028, 0.42), (0, 0, 0.02), STAHL_HELL, 0.006, boden=True)
    m.zylinder(0.03, 0.2, (0, 0, 0.42), SCHWARZ, 16, fase=0.012)
    m.kugel(0.043, (0, 0, 0.63), LACK_ROT, 16)
    m.fertig(verdeckung=0.0)


@modell
def blitzmast():
    """Blitzmast der Stromfallen (3,3 m): Stahlfuß, Rohrmast mit drei Auslegern aus Porzellan, an jedem eine Kupferkugel
    (z = 0,75, 1,7, 2,65; 0,34 m vor dem Mast in +x), oben ein Kupferring. Ursprung Mitte unten, Kugeln zeigen nach +x."""
    m = Modell("blitzmast")
    m.kasten((0.42, 0.42, 0.05), (0, 0, 0), STAHL_DUNKEL, 0.008, boden=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.zylinder(0.022, 0.035, (sx * 0.16, sy * 0.16, 0.05), STAHL_HELL, 6)
    m.zylinder(0.075, 3.05, (0, 0, 0.05), STAHL, 18, radius_oben=0.055)
    for z in (0.75, 1.7, 2.65):
        m.zylinder(0.095, 0.1, (0, 0, z - 0.05), STAHL_DUNKEL, 18)
        profil = [(0.0, 0.0), (0.035, 0.0), (0.075, 0.03), (0.04, 0.06), (0.07, 0.09), (0.036, 0.12), (0.062, 0.15), (0.03, 0.18), (0.0, 0.2)]
        m.drehteil(profil, (0.08, 0, z), PORZELLAN, 16, dreh=(0, 90, 0))
        m.kugel(0.065, (0.33, 0, z), KUPFER, 16)
        m.rohr([(0.0, -0.08, z), (0.0, -0.1, z - 0.3), (0.0, -0.075, z - 0.62)], 0.012, KUPFER, 6, glatt=2)
    m.zylinder(0.03, 0.12, (0, 0, 3.1), PORZELLAN, 12)
    m.ring(0.13, 0.02, (0, 0, 3.25), KUPFER, 24, 8)
    m.kasten((0.02, 0.2, 0.2), (0.075, 0, 1.22), LACK_GELB, 0.003)
    m.fertig(verdeckung=0.45, weite=0.3, strahlen=16)
