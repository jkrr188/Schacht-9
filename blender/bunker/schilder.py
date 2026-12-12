"""Schilder für die Beschriftung des Bunkers: Emailschilder (untere Etagen, Kristallgrube) und Messingschilder (Chefetage).

Jedes Schild gibt es in mehreren Seitenverhältnissen (Breite : Höhe = SEITEN / 10) bei 0,3 m Höhe; Godot (Schilder in
maps/baukasten/schilder.gd) nimmt das passende, skaliert es auf die Größe der Schrift und streckt höchstens wenig.
Ursprung = Mitte der Rückseite an der Wand, Vorderseite nach −y. Die Schrift legt Godot als Label3D davor.

Email: gewölbte Stahlplatte mit Bördelrand, Zierlinie, vier Schrauben; um die Löcher und an den Kanten ist das Email
abgeplatzt (dunkles Eisen). „email“ und „linie“ sind eigene Stoffe, Godot färbt sie je Schild um.
Messing: gefaste Platte mit gravierter Randlinie und vier Linsenkopfschrauben.
"""

from __future__ import annotations

import math
import random

from stoffe import modell
from werkzeug import Modell, Stoff

HOEHE = 0.3
SEITEN = (10, 15, 20, 30, 40, 55, 75, 100, 140)   # Seitenverhältnis × 10

EMAIL = Stoff("email", (0.1, 0.16, 0.3), 0.22, 0.0, eigen=True)
LINIE = Stoff("linie", (0.92, 0.9, 0.84), 0.25, 0.0, eigen=True)
EISEN = Stoff("rost-abplatzer", (0.09, 0.07, 0.055), 0.85, 0.3)
SCHRAUBE = Stoff("rost-schraube", (0.24, 0.23, 0.22), 0.85, 0.3)
GRAVUR = Stoff("dunkel-gravur", (0.05, 0.035, 0.02), 0.7)
# Messing nur halb metallisch: Voll spiegelndes Metall wirkt im Schummerlicht der Chefetage schwarz, die Gravur verschwände.
MESSING = Stoff("lack-messing", (0.74, 0.57, 0.26), 0.35, 0.45)
MESSING_ALT = Stoff("lack-messing-alt", (0.55, 0.41, 0.19), 0.35, 0.45)


def _rundrechteck(b: float, h: float, r: float, n: int = 3) -> list[tuple[float, float]]:
    """Umriss eines Rechtecks b × h mit Eckradius r (in xz, gegen den Uhrzeigersinn von vorn gesehen)."""
    punkte = []
    for mx, mz, start in ((b / 2 - r, -h / 2 + r, -90), (b / 2 - r, h / 2 - r, 0), (-b / 2 + r, h / 2 - r, 90),
                          (-b / 2 + r, -h / 2 + r, 180)):
        for k in range(n + 1):
            w = math.radians(start + 90 * k / n)
            punkte.append((mx + r * math.cos(w), mz + r * math.sin(w)))
    return punkte


def _flecken(m: Modell, mitte: tuple[float, float], groesse: float, y: float, rng: random.Random, s: Stoff) -> None:
    """Unregelmäßiger flacher Fleck (abgeplatztes Email) in der Wandebene bei y."""
    n = 7
    umriss = []
    for k in range(n):
        w = 2 * math.pi * k / n
        r = groesse * rng.uniform(0.55, 1.0)
        umriss.append((mitte[0] + r * math.cos(w), mitte[1] + r * math.sin(w)))
    m.platte(umriss, 0.0006, (0, y, 0), s, dreh=(90, 0, 0), fase=0.0)


def _email(seiten: int) -> None:
    b = HOEHE * seiten / 10.0
    h = HOEHE
    r = 0.022
    rng = random.Random(seiten * 7 + 3)
    m = Modell(f"emailschild_{seiten}")
    # Platte (leicht vor der Wand), Bördelrand rundherum
    umriss = _rundrechteck(b, h, r)
    m.platte(umriss, 0.004, (0, -0.001, 0), EMAIL, dreh=(90, 0, 0), fase=0.0015)
    rand = _rundrechteck(b - 0.006, h - 0.006, r - 0.003)
    m.rohr([(x, -0.0048, z) for x, z in rand + rand[:1]], 0.003, EMAIL, seiten=4, deckel=False)
    # Zierlinie innen
    innen = _rundrechteck(b - 0.05, h - 0.05, r * 0.6)
    m.rohr([(x, -0.0052, z) for x, z in innen + innen[:1]], 0.0014, LINIE, seiten=3, deckel=False)
    # Schrauben an den Ecken, das Email drumherum abgeplatzt
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (b / 2 - 0.035), sz * (h / 2 - 0.035)
            _flecken(m, (x, z), rng.uniform(0.012, 0.02), -0.0052, rng, EISEN)
            m.drehteil([(0.0, 0.0), (0.0075, 0.0), (0.007, 0.0018), (0.004, 0.0032), (0.0, 0.0036)], (x, -0.005, z),
                       SCHRAUBE, 10, dreh=(90, 0, 0))
    # Abplatzer an den Kanten (mehr bei langen Schildern)
    for _ in range(2 + seiten // 15):
        seite = rng.choice(("oben", "unten", "links", "rechts"))
        if seite in ("oben", "unten"):
            x = rng.uniform(-b / 2 + 0.06, b / 2 - 0.06)
            z = (h / 2 - 0.012) * (1 if seite == "oben" else -1)
        else:
            x = (b / 2 - 0.012) * (1 if seite == "rechts" else -1)
            z = rng.uniform(-h / 2 + 0.06, h / 2 - 0.06)
        _flecken(m, (x, z), rng.uniform(0.008, 0.018), -0.0052, rng, EISEN)
    m.fertig(verdeckung=0.35, boden=False, wand=0.0, weite=0.05, strahlen=16)


def _messing(seiten: int) -> None:
    b = HOEHE * seiten / 10.0
    h = HOEHE
    m = Modell(f"messingschild_{seiten}")
    m.kasten((b, 0.006, h), (0, -0.003, 0), MESSING, fase=0.0035, segmente=2)
    # gravierte Randlinie
    innen = _rundrechteck(b - 0.04, h - 0.04, 0.004, 1)
    m.rohr([(x, -0.0061, z) for x, z in innen + innen[:1]], 0.0011, GRAVUR, seiten=4, deckel=False)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (b / 2 - 0.022), sz * (h / 2 - 0.022)
            m.drehteil([(0.0, 0.0), (0.008, 0.0), (0.0075, 0.002), (0.005, 0.0035), (0.0, 0.004)], (x, -0.0058, z),
                       MESSING_ALT, 12, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.35, boden=False, wand=0.0, weite=0.05, strahlen=16)


def _anmelden() -> None:
    for s in SEITEN:
        modell_email = (lambda s=s: _email(s))
        modell_email.__name__ = f"emailschild_{s}"
        modell(modell_email)
        modell_messing = (lambda s=s: _messing(s))
        modell_messing.__name__ = f"messingschild_{s}"
        modell(modell_messing)


_anmelden()
