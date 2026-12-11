"""Requisiten der Chefetage: Messing, Gold, dunkles Holz und Marmor. Grundriss und Anordnung bleiben in chefetage.gd,
hier stehen nur die Formen (Kronleuchter, Wandleuchten, Goldrahmen, Tischbeine, Kandelaber, Säulen, Flügel, Kamin,
Standuhr, Globus, Leselampe, Büste).

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben.
Wandstücke haben den Ursprung an der Wand (Unterkante) und reichen nach −y in den Raum."""

from __future__ import annotations

import math

import bmesh
from mathutils import Matrix, Vector

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

MARMOR = Stoff("beton-marmor", (0.6, 0.57, 0.5), 0.35)
MARMOR_DUNKEL = Stoff("beton-marmor-dunkel", (0.24, 0.22, 0.21), 0.35)
KERZE = Stoff("farbe-kerze", (0.86, 0.82, 0.7), 0.6)
FLAMME = Stoff("leucht-flamme", (1.0, 0.72, 0.3), 0.3, 0.0, 5.0)
BIRNE = Stoff("leucht-birne", (1.0, 0.8, 0.55), 0.3, 0.0, 6.0)
KRISTALL = Stoff("glas-kristall", (0.92, 0.94, 1.0), 0.04, 0.0, 0.0, 0.35)
TULPE = Stoff("glas-tulpe", (1.0, 0.9, 0.75), 0.1, 0.0, 0.0, 0.3)
GOLD_ALT = Stoff("gold-alt", (0.42, 0.3, 0.11), 0.4, 1.0)
LACK_FLUEGEL = Stoff("lack-fluegel", (0.015, 0.015, 0.018), 0.12, 0.3)
BRONZE = Stoff("kupfer-bronze", (0.28, 0.2, 0.11), 0.4, 0.9)
EISEN = Stoff("stahl-eisen", (0.05, 0.05, 0.05), 0.7, 0.6)
RUSS = Stoff("dunkel-russ", (0.02, 0.018, 0.016), 1.0)
FEUER = Stoff("leucht-feuer", (1.0, 0.45, 0.1), 0.3, 0.0, 3.5)
GLUT = Stoff("leucht-glut", (1.0, 0.25, 0.04), 0.3, 0.0, 2.0)
MEER = Stoff("farbe-meer", (0.14, 0.24, 0.25), 0.5)
LAND = Stoff("farbe-land", (0.56, 0.46, 0.29), 0.6)
SAITEN = Stoff("stahl-saiten", (0.5, 0.48, 0.42), 0.35, 0.9)


def _flamme(m: Modell, ort, h: float = 0.05, r: float = 0.01, s: Stoff = FLAMME) -> None:
    """Kerzenflamme: Tropfen mit Spitze nach oben, ort = Fuß."""
    m.drehteil([(0.0, 0.0), (r * 0.8, h * 0.22), (r, h * 0.48), (r * 0.6, h * 0.76), (0.0, h)], ort, s, 8)


def _rahmenring(m: Modell, aussen, innen, tiefe: float, dicke: float, s: Stoff, fase: float = 0.004) -> None:
    """Rechteckiger Rahmen (vier Gehrungsstücke) in der Wandebene: aussen/innen = halbe Breite und Höhe, tiefe = Abstand
    der Rückseite von der Wand, dicke nach vorn (−y). Mitte im Ursprung."""
    aw, ah = aussen
    iw, ih = innen
    stuecke = [
        [(-aw, -ah), (aw, -ah), (iw, -ih), (-iw, -ih)],
        [(aw, -ah), (aw, ah), (iw, ih), (iw, -ih)],
        [(aw, ah), (-aw, ah), (-iw, ih), (iw, ih)],
        [(-aw, ah), (-aw, -ah), (-iw, -ih), (-iw, ih)],
    ]
    for p in stuecke:
        m.platte(p, dicke, (0, -tiefe, 0), s, dreh=(90, 0, 0), fase=fase)


# --- Licht ---------------------------------------------------------------------------------------------------------

@modell
def kronleuchter():
    """Kronleuchter mit Kerzenring 0,7 m: gedrehter Messingschaft, acht geschwungene Arme mit Tüllen und Kerzenbirnen
    („leucht-birne“), Kristalltropfen und Perlgirlanden, Kette bis zur Deckenrosette auf 1,8 m.
    Ursprung = Mitte des Kerzenrings. Andere Größen: in Godot in x/z strecken."""
    m = Modell("kronleuchter")
    r = 0.7
    m.drehteil([(0.0, -0.42), (0.02, -0.4), (0.05, -0.32), (0.034, -0.24), (0.085, -0.15), (0.1, -0.06), (0.07, 0.02),
                (0.03, 0.08), (0.03, 0.14), (0.05, 0.22), (0.07, 0.3), (0.052, 0.38), (0.024, 0.44), (0.04, 0.5),
                (0.018, 0.56), (0.0, 0.6)], (0, 0, 0), MESSING, 20)
    m.drehteil([(0.0, -0.66), (0.032, -0.57), (0.026, -0.5), (0.0, -0.42)], (0, 0, 0), KRISTALL, 8)
    # Kette mit wechselnden Gliedern, Rosette an der Decke
    for i in range(10):
        m.ring(0.028, 0.006, (0, 0, 0.66 + i * 0.108), MESSING, 10, 5, dreh=(90, 0, 90 * (i % 2)))
    m.zylinder(0.006, 0.2, (0, 0, 1.6), MESSING, 6)
    m.drehteil([(0.0, 1.7), (0.05, 1.7), (0.11, 1.74), (0.15, 1.78), (0.15, 1.8), (0.0, 1.8)], (0, 0, 0), MESSING, 24)
    # Kerzenring und oberer Kranz
    m.ring(r, 0.016, (0, 0, 0.03), MESSING, 56, 8)
    m.ring(r * 0.45, 0.013, (0, 0, 0.36), MESSING, 36, 8)
    for i in range(8):
        w = 2 * math.pi * i / 8
        c, s = math.cos(w), math.sin(w)
        m.rohr([(c * 0.07, s * 0.07, 0.0), (c * 0.24, s * 0.24, -0.11), (c * 0.46, s * 0.46, -0.09),
                (c * 0.62, s * 0.62, 0.0), (c * r, s * r, 0.1)], 0.013, MESSING, 8, glatt=3)
        m.rohr([(c * 0.06, s * 0.06, 0.44), (c * 0.2, s * 0.2, 0.46), (c * 0.3, s * 0.3, 0.4), (c * 0.32, s * 0.32, 0.3),
                (c * 0.26, s * 0.26, 0.27)], 0.008, MESSING, 6, glatt=3)
        x, y = c * r, s * r
        m.drehteil([(0.0, 0.1), (0.014, 0.1), (0.05, 0.128), (0.056, 0.142), (0.02, 0.138), (0.0, 0.138)], (x, y, 0), MESSING, 14)
        m.zylinder(0.017, 0.1, (x, y, 0.138), KERZE, 10)
        m.drehteil([(0.0, 0.0), (0.012, 0.015), (0.02, 0.04), (0.013, 0.07), (0.0, 0.09)], (x, y, 0.238), BIRNE, 10)
        m.drehteil([(0.0, -0.06), (0.016, -0.02), (0.01, 0.03), (0.0, 0.06)], (x, y, 0.0), KRISTALL, 6)
        for k in range(1, 6):
            u = k / 6
            wk = w + (2 * math.pi / 8) * u
            m.kugel(0.011, (math.cos(wk) * r, math.sin(wk) * r, 0.0 - 0.13 * math.sin(math.pi * u)), KRISTALL, 6)
    m.fertig(verdeckung=0.3, boden=False)


@modell
def wandleuchte():
    """Wandleuchte aus Messing: ovale Wandplatte, zwei geschwungene Arme, Tüllen mit Kerzenbirnen („leucht-birne“)
    unter Tulpengläsern. Ursprung an der Wand am Boden, Birnen auf etwa 1,95 m, 0,2 m vor der Wand."""
    m = Modell("wandleuchte")
    oval = [(0.075 * math.cos(2 * math.pi * k / 28), 0.17 * math.sin(2 * math.pi * k / 28)) for k in range(28)]
    m.platte(oval, 0.02, (0, 0, 1.74), MESSING, dreh=(90, 0, 0), fase=0.006)
    oval_innen = [(0.05 * math.cos(2 * math.pi * k / 24), 0.13 * math.sin(2 * math.pi * k / 24)) for k in range(24)]
    m.platte(oval_innen, 0.012, (0, -0.02, 1.74), GOLD_ALT, dreh=(90, 0, 0), fase=0.004)
    m.kugel(0.03, (0, -0.045, 1.7), MESSING, 12)
    m.drehteil([(0.0, 1.5), (0.018, 1.53), (0.012, 1.58), (0.0, 1.6)], (0, -0.03, 0), MESSING, 10)
    for sx in (-1, 1):
        m.rohr([(0, -0.04, 1.69), (sx * 0.05, -0.1, 1.63), (sx * 0.12, -0.17, 1.66), (sx * 0.15, -0.2, 1.74),
                (sx * 0.15, -0.2, 1.8)], 0.01, MESSING, 8, glatt=3)
        x = sx * 0.15
        m.drehteil([(0.0, 1.8), (0.012, 1.8), (0.042, 1.825), (0.046, 1.838), (0.016, 1.834), (0.0, 1.834)], (x, -0.2, 0), MESSING, 14)
        m.zylinder(0.015, 0.08, (x, -0.2, 1.834), KERZE, 10)
        m.drehteil([(0.0, 0.0), (0.011, 0.014), (0.018, 0.036), (0.012, 0.062), (0.0, 0.08)], (x, -0.2, 1.914), BIRNE, 10)
        m.drehteil([(0.02, 1.86), (0.045, 1.9), (0.066, 1.97), (0.072, 2.03)], (x, -0.2, 0), TULPE, 14)
    m.fertig(verdeckung=0.4, boden=False, wand=0.0)


@modell
def kandelaber():
    """Dreiarmiger Kerzenständer aus Messing mit brennenden Kerzen (die mittlere höher), Wachsnasen. Ursprung = Tischplatte."""
    m = Modell("kandelaber")
    m.drehteil([(0.0, 0.0), (0.07, 0.0), (0.074, 0.012), (0.05, 0.028), (0.022, 0.05), (0.016, 0.1), (0.028, 0.14),
                (0.014, 0.18), (0.012, 0.22), (0.022, 0.24), (0.0, 0.25)], (0, 0, 0), MESSING, 18)
    for sx in (-1, 1):
        m.rohr([(0, 0, 0.2), (sx * 0.08, 0, 0.165), (sx * 0.15, 0, 0.2), (sx * 0.16, 0, 0.25)], 0.008, MESSING, 8, glatt=3)
    for x, h in ((-0.16, 0.12), (0.0, 0.16), (0.16, 0.1)):
        z0 = 0.25
        m.drehteil([(0.0, z0), (0.01, z0), (0.034, z0 + 0.014), (0.037, z0 + 0.024), (0.016, z0 + 0.02), (0.0, z0 + 0.02)],
                   (x, 0, 0), MESSING, 12)
        m.zylinder(0.014, h, (x, 0, z0 + 0.02), KERZE, 10)
        m.kugel(0.006, (x + 0.012, -0.006, z0 + 0.02 + h * 0.75), KERZE, 6)
        m.kugel(0.005, (x - 0.01, 0.008, z0 + 0.02 + h * 0.55), KERZE, 6)
        _flamme(m, (x, 0, z0 + 0.025 + h), 0.05, 0.01)
    m.fertig(verdeckung=0.4, boden=True)


@modell
def leselampe():
    """Bankierslampe: Messingfuß, Stiel, Bügel, grüner Glasschirm als Halbzylinder („leucht-schirm“), Zugkette.
    Ursprung = Tischplatte, Schirm quer (längs x) auf 0,3 m."""
    m = Modell("leselampe")
    m.drehteil([(0.0, 0.0), (0.085, 0.0), (0.09, 0.01), (0.065, 0.024), (0.025, 0.034), (0.018, 0.05), (0.0, 0.05)],
               (0, 0, 0), MESSING, 24)
    m.zylinder(0.011, 0.21, (0, 0, 0.05), MESSING, 10)
    m.kugel(0.018, (0, 0, 0.26), MESSING, 10)
    m.rohr([(-0.15, 0.0, 0.285), (-0.15, 0.0, 0.26), (0.15, 0.0, 0.26), (0.15, 0.0, 0.285)], 0.006, MESSING, 6)
    m.drehteil([(0.0, -0.17), (0.072, -0.17), (0.072, 0.17), (0.0, 0.17)], (0, 0, 0.285), SCHIRM, 20, dreh=(90, 0, 90), bogen=180)
    for sx in (-1, 1):
        m.rohr([(sx * 0.172, 0.072 * math.cos(math.pi * k / 12),
                 0.285 + 0.072 * math.sin(math.pi * k / 12)) for k in range(13)], 0.004, MESSING, 6, deckel=False)
    for sy in (-1, 1):
        m.rohr([(-0.172, sy * 0.072, 0.285), (0.172, sy * 0.072, 0.285)], 0.004, MESSING, 6)
    m.zylinder(0.002, 0.09, (0.05, -0.02, 0.19), MESSING, 4)
    m.kugel(0.007, (0.05, -0.02, 0.19), MESSING, 6)
    m.fertig(verdeckung=0.4, boden=True)


# --- Rahmen, Säulen, Büste --------------------------------------------------------------------------------------------

@modell
def goldrahmen():
    """Goldrahmen für ein Hochformat 1,1 × 1,5 m (Godot streckt ihn auf ähnliche Größen)."""
    _goldrahmen("goldrahmen", 0.55, 0.75)


@modell
def goldrahmen_quer():
    """Goldrahmen für ein Querformat 1,5 × 1,1 m."""
    _goldrahmen("goldrahmen_quer", 0.75, 0.55)


def _goldrahmen(name: str, bw: float, bh: float) -> None:
    """Goldrahmen für ein Bild 2·bw × 2·bh: Rückbrett, Wulst außen, Hohlkehle, Perlstab, Rosetten an den Ecken,
    Muschel oben. Ursprung = Bildmitte an der Wand; das Bild selbst liegt 0,055–0,09 m vor der Wand, der Rahmen reicht
    bis 0,11 m."""
    m = Modell(name)
    _rahmenring(m, (bw + 0.13, bh + 0.13), (bw - 0.02, bh - 0.02), 0.0, 0.05, GOLD_ALT)
    _rahmenring(m, (bw + 0.13, bh + 0.13), (bw + 0.095, bh + 0.095), 0.05, 0.05, GOLD, 0.014)
    _rahmenring(m, (bw + 0.095, bh + 0.095), (bw + 0.045, bh + 0.045), 0.05, 0.022, GOLD_ALT, 0.008)
    _rahmenring(m, (bw + 0.045, bh + 0.045), (bw - 0.018, bh - 0.018), 0.05, 0.045, GOLD, 0.012)
    # Perlstab auf der Kehle
    for laenge, festes, waagrecht in ((2 * (bw + 0.07), bh + 0.07, True), (2 * (bw + 0.07), -(bh + 0.07), True),
                                      (2 * (bh + 0.07), bw + 0.07, False), (2 * (bh + 0.07), -(bw + 0.07), False)):
        n = int(laenge / 0.045)
        for k in range(n + 1):
            t = -laenge / 2 + laenge * k / n
            x, z = (t, festes) if waagrecht else (festes, t)
            m.kugel(0.009, (x, -0.074, z), GOLD, 6)
    for sx in (-1, 1):
        for sz in (-1, 1):
            x, z = sx * (bw + 0.11), sz * (bh + 0.11)
            m.drehteil([(0.0, 0.0), (0.06, 0.0), (0.05, 0.02), (0.03, 0.035), (0.0, 0.04)], (x, -0.095, z), GOLD, 14, dreh=(90, 0, 0))
            for k in range(4):
                w = math.pi / 4 + k * math.pi / 2
                m.kugel(0.016, (x + 0.045 * math.cos(w), -0.105, z + 0.045 * math.sin(w)), GOLD_ALT, 8)
    # Muschel oben, kleine Kartusche unten
    muschel = [(0.17 * math.cos(math.pi * k / 12) * (1.0 + 0.08 * (k % 2)),
                0.13 * math.sin(math.pi * k / 12) * (1.0 + 0.08 * (k % 2))) for k in range(13)]
    m.platte(muschel, 0.04, (0, -0.06, bh + 0.11), GOLD, dreh=(90, 0, 0), fase=0.008)
    for k in range(5):
        w = math.pi * (0.15 + 0.7 * k / 4)
        m.rohr([(0.0, -0.1, bh + 0.11), (0.13 * math.cos(w), -0.1, bh + 0.11 + 0.1 * math.sin(w))], 0.007, GOLD_ALT, 6)
    m.kasten((0.22, 0.04, 0.08), (0, -0.09, -bh - 0.1), GOLD, fase=0.015)
    m.fertig(verdeckung=0.4, boden=False, wand=0.0)


@modell
def saeule_fuss():
    """Fuß einer Marmorsäule: Plinthe 1,1 m, darauf Wulst, Kehle, Wulst und ein Messingring, bis 0,4 m."""
    m = Modell("saeule_fuss")
    m.kasten((1.1, 1.1, 0.22), (0, 0, 0), MARMOR, fase=0.02, boden=True)
    m.drehteil([(0.0, 0.22), (0.5, 0.22), (0.5, 0.245), (0.47, 0.27), (0.47, 0.29), (0.44, 0.31), (0.415, 0.335),
                (0.425, 0.36), (0.4, 0.385), (0.395, 0.4), (0.0, 0.4)], (0, 0, 0), MARMOR, 40)
    m.ring(0.405, 0.014, (0, 0, 0.385), MESSING, 48, 6)
    m.fertig(verdeckung=0.6, boden=True)


@modell
def saeule_schaft():
    """Kannelierter Säulenschaft, 1 m hoch (Godot streckt ihn), Radius 0,38 m, 24 Kehlen."""
    m = Modell("saeule_schaft")
    punkte = []
    kehlen, teile = 24, 6
    for k in range(kehlen * teile):
        w = 2 * math.pi * k / (kehlen * teile)
        r = 0.38 - 0.02 * math.sin(math.pi * (k % teile) / teile)
        punkte.append((r * math.cos(w), r * math.sin(w)))
    m.platte(punkte, 1.0, (0, 0, 0), MARMOR, fase=0.0)
    m.fertig(verdeckung=0.2, boden=False)


@modell
def saeule_kopf():
    """Kapitell: Messingring, Halsring, Wulst, Voluten an Vorder- und Rückseite, Deckplatte 1,1 m. Ursprung = Oberkante
    des Schafts, reicht 0,4 m hinauf."""
    m = Modell("saeule_kopf")
    m.ring(0.385, 0.016, (0, 0, -0.06), MESSING, 48, 6)
    m.drehteil([(0.0, 0.0), (0.38, 0.0), (0.4, 0.02), (0.39, 0.04), (0.42, 0.08), (0.48, 0.14), (0.52, 0.18),
                (0.52, 0.2), (0.0, 0.2)], (0, 0, 0), MARMOR, 40)
    m.kasten((1.1, 1.1, 0.2), (0, 0, 0.2), MARMOR, fase=0.025, boden=True)
    for sy in (-1, 1):
        for sx in (-1, 1):
            # Volute: Schnecke in der Ansichtsebene, von außen nach innen eingerollt
            punkte = []
            for k in range(25):
                w = -sx * (math.pi * 0.5 + 3.2 * math.pi * k / 24)
                r = 0.09 * (1.0 - 0.8 * k / 24)
                punkte.append((sx * 0.4 + r * math.cos(w), sy * 0.53, 0.12 + r * math.sin(w)))
            m.rohr(punkte, 0.016, MARMOR, 8)
        m.rohr([(-0.42, sy * 0.5, 0.2), (0.0, sy * 0.52, 0.17), (0.42, sy * 0.5, 0.2)], 0.022, MARMOR, 8, glatt=2)
    m.fertig(verdeckung=0.6, boden=False)


@modell
def bueste():
    """Büste eines Direktors aus Bronze auf einem Marmorsockel (1,2 m). Blick nach −y."""
    m = Modell("bueste")
    m.kasten((0.66, 0.66, 0.12), (0, 0, 0), MARMOR, fase=0.015, boden=True)
    m.kasten((0.5, 0.5, 0.96), (0, 0, 0.12), MARMOR, fase=0.01, boden=True)
    m.kasten((0.62, 0.62, 0.06), (0, 0, 1.08), MARMOR, fase=0.012, boden=True)
    m.kasten((0.58, 0.58, 0.06), (0, 0, 1.14), MARMOR, fase=0.02, boden=True)
    m.kasten((0.36, 0.03, 0.26), (0, -0.25, 0.77), MARMOR_DUNKEL, fase=0.008, boden=True)
    m.drehteil([(0.0, 1.2), (0.11, 1.2), (0.12, 1.22), (0.09, 1.25), (0.07, 1.28), (0.0, 1.28)], (0, 0, 0), BRONZE, 20)
    m.polster((0.5, 0.26, 0.3), (0, 0.0, 1.25), BRONZE, rund=3.0, teilung=8)
    m.polster((0.18, 0.04, 0.12), (0, -0.115, 1.38), BRONZE, rund=3.0, teilung=5)      # Krawattenknoten / Kragen
    m.zylinder(0.058, 0.12, (0, 0.0, 1.5), BRONZE, 14)
    m.polster((0.2, 0.235, 0.27), (0, 0.0, 1.58), BRONZE, rund=2.6, teilung=10)
    m.polster((0.205, 0.22, 0.1), (0, 0.012, 1.76), BRONZE, rund=2.4, teilung=8)        # Haar
    m.kasten((0.032, 0.05, 0.07), (0, -0.12, 1.66), BRONZE, fase=0.01, dreh=(-12, 0, 0))  # Nase
    m.kasten((0.15, 0.03, 0.025), (0, -0.108, 1.735), BRONZE, fase=0.008)                # Brauen
    m.kasten((0.08, 0.025, 0.018), (0, -0.104, 1.6), BRONZE, fase=0.006)                 # Mund
    for sx in (-1, 1):
        m.polster((0.03, 0.05, 0.07), (sx * 0.1, 0.0, 1.64), BRONZE, rund=2.5, teilung=5)
        m.kugel(0.012, (sx * 0.038, -0.108, 1.7), RUSS, 6)                                # Augenhöhlen
    m.fertig(verdeckung=0.6, boden=True)


# --- Möbel -------------------------------------------------------------------------------------------------------------

@modell
def tischbein():
    """Gedrechseltes Tischbein, 0,7 m (Godot streckt es auf die Tischhöhe): Vierkant oben, Vase, Ringe, Kugelfuß."""
    m = Modell("tischbein")
    m.kasten((0.13, 0.13, 0.16), (0, 0, 0.54), HOLZ_DUNKEL, fase=0.01, boden=True)
    m.drehteil([(0.0, 0.0), (0.045, 0.0), (0.062, 0.03), (0.056, 0.06), (0.034, 0.08), (0.03, 0.12), (0.052, 0.2),
                (0.06, 0.26), (0.052, 0.32), (0.034, 0.4), (0.028, 0.44), (0.046, 0.47), (0.03, 0.5), (0.042, 0.53),
                (0.0, 0.54)], (0, 0, 0), HOLZ_DUNKEL, 16)
    m.fertig(verdeckung=0.5)


def _fluegel_umriss() -> list[tuple[float, float]]:
    """Umriss eines Konzertflügels von oben (x −0,75…0,75, y −1,1 vorn … 1,1 hinten), gegen den Uhrzeigersinn."""
    p = [(-0.75, -1.1), (0.75, -1.1), (0.75, -0.55)]
    for k in range(1, 13):
        t = k / 12
        s = 3 * t * t - 2 * t * t * t
        p.append((0.75 - 0.72 * s, -0.55 + 1.4 * t))
    for k in range(1, 9):
        w = math.pi * k / 8
        p.append((0.03 - 0.39 * (1 - math.cos(w)), 0.85 + 0.22 * math.sin(w)))
    p.append((-0.75, 0.9))
    return p


@modell
def fluegel():
    """Konzertflügel aus schwarzem Lack: geschwungene Zarge, goldene Gussplatte mit Saiten, Tastatur mit 52 weißen und
    36 schwarzen Tasten, Notenpult, drei gedrechselte Beine, Lyra mit Pedalen, aufgestellter Deckel mit Stütze,
    Bank mit Lederpolster. Tastatur vorn (−y), Bank davor; Grundfläche 1,5 × 2,9 m."""
    m = Modell("fluegel")
    umriss = _fluegel_umriss()
    m.platte(umriss, 0.32, (0, 0, 0.7), LACK_FLUEGEL, fase=0.012)
    innen = [(x * 0.9, y * 0.93 + 0.02) for x, y in umriss]
    m.platte(innen, 0.012, (0, 0, 1.02), GOLD_ALT, fase=0.003)
    for k in range(24):
        x = -0.62 + k * 0.05
        lang = 1.6 if x < 0.0 else 1.6 - (x / 0.75) * 1.05
        m.kasten((0.006, lang, 0.004), (x, -0.78 + lang / 2, 1.034), SAITEN, fase=0.0)
    for x in (-0.45, -0.1, 0.25):
        m.kasten((0.04, 1.2, 0.04), (x, -0.25, 1.03), GOLD, fase=0.01, boden=True)
    # Tastatur
    m.kasten((1.42, 0.3, 0.1), (0, -1.24, 0.66), LACK_FLUEGEL, fase=0.01, boden=True)
    for sx in (-1, 1):
        m.kasten((0.06, 0.32, 0.14), (sx * 0.69, -1.24, 0.66), LACK_FLUEGEL, fase=0.012, boden=True)
    weisse = 52
    breite = 1.3 / weisse
    for k in range(weisse):
        m.kasten((breite - 0.002, 0.15, 0.022), (-0.65 + breite * (k + 0.5), -1.3, 0.76), LACK_WEISS, fase=0.002, boden=True)
    for k in range(weisse - 1):
        if (k + 5) % 7 in (2, 6):   # keine schwarze Taste zwischen E/F und H/C
            continue
        m.kasten((breite * 0.55, 0.09, 0.016), (-0.65 + breite * (k + 1), -1.27, 0.782), SCHWARZ, fase=0.002, boden=True)
    m.kasten((1.34, 0.04, 0.08), (0, -1.15, 0.78), LACK_FLUEGEL, fase=0.008, boden=True)
    m.kasten((0.9, 0.02, 0.3), (0, -0.98, 1.06), LACK_FLUEGEL, fase=0.006, boden=True, dreh=(-14, 0, 0))
    m.kasten((0.9, 0.05, 0.02), (0, -1.0, 1.05), LACK_FLUEGEL, fase=0.006, boden=True)
    # Beine mit Rollen
    for x, y in ((-0.62, -0.9), (0.62, -0.9), (-0.3, 0.8)):
        m.drehteil([(0.0, 0.03), (0.05, 0.03), (0.06, 0.08), (0.045, 0.14), (0.05, 0.35), (0.07, 0.55), (0.085, 0.64),
                    (0.09, 0.7), (0.0, 0.7)], (x, y, 0), LACK_FLUEGEL, 16)
        m.zylinder(0.03, 0.03, (x, y, 0.0), MESSING, 12)
    # Lyra mit Pedalen
    for sx in (-1, 1):
        m.rohr([(sx * 0.04, -0.75, 0.7), (sx * 0.12, -0.75, 0.45), (sx * 0.06, -0.75, 0.14)], 0.018, LACK_FLUEGEL, 8, glatt=3)
    m.kasten((0.32, 0.1, 0.08), (0, -0.75, 0.06), LACK_FLUEGEL, fase=0.01, boden=True)
    for x in (-0.08, 0.0, 0.08):
        m.kasten((0.035, 0.12, 0.012), (x, -0.84, 0.08), MESSING, fase=0.004, boden=True)
    # Deckel: Scharnier an der geraden Seite (−x), aufgestellt, mit Stütze
    deckel = [(x + 0.76, y) for x, y in umriss]
    m.platte(deckel, 0.025, (-0.76, 0, 1.02), LACK_FLUEGEL, dreh=(0, -36, 0), fase=0.006)
    m.rohr([(0.45, -0.15, 1.02), (0.31, -0.15, 1.82)], 0.012, LACK_FLUEGEL, 8)
    # Bank
    for x in (-0.3, 0.3):
        for y in (-1.75, -2.05):
            m.drehteil([(0.0, 0.0), (0.025, 0.0), (0.03, 0.1), (0.022, 0.3), (0.028, 0.44), (0.0, 0.44)], (x, y, 0), LACK_FLUEGEL, 10)
    m.kasten((0.74, 0.38, 0.06), (0, -1.9, 0.42), LACK_FLUEGEL, fase=0.01, boden=True)
    m.polster((0.7, 0.34, 0.08), (0, -1.9, 0.47), LEDER, rund=4, teilung=6, bauch=0.01)
    m.fertig(verdeckung=0.6, boden=True)


@modell
def standuhr():
    """Standuhr aus dunklem Holz: Sockel, Kasten mit Glastür und Messingpendel, Haube mit Zifferblatt, Säulchen,
    Bogengiebel und Messingknäufen; steht still (12 vor 4). Ursprung an der Wand, 2,6 m hoch."""
    m = Modell("standuhr")
    m.kasten((0.72, 0.54, 0.08), (0, -0.27, 0), HOLZ_DUNKEL, fase=0.012, boden=True)
    m.kasten((0.66, 0.5, 0.44), (0, -0.25, 0.08), HOLZ_DUNKEL, fase=0.015, boden=True)
    m.kasten((0.4, 0.02, 0.26), (0, -0.505, 0.17), HOLZ, fase=0.01, boden=True)
    m.kasten((0.6, 0.46, 0.06), (0, -0.23, 0.52), HOLZ, fase=0.012, boden=True)
    m.kasten((0.5, 0.4, 1.02), (0, -0.21, 0.58), HOLZ_DUNKEL, fase=0.01, boden=True)
    # Tür mit Glas, dahinter Pendel
    _tuer = [((0.04, 0.03, 0.86), (-0.17, -0.42, 0.66)), ((0.04, 0.03, 0.86), (0.17, -0.42, 0.66)),
             ((0.38, 0.03, 0.05), (0.0, -0.42, 0.62)), ((0.38, 0.03, 0.05), (0.0, -0.42, 1.52))]
    for groesse, ort in _tuer:
        m.kasten(groesse, ort, HOLZ, fase=0.006, boden=True)
    m.kasten((0.3, 0.006, 0.86), (0, -0.412, 0.66), GLAS, fase=0.0, boden=True)
    m.zylinder(0.006, 0.8, (0.03, -0.3, 0.8), MESSING, 6)
    m.zylinder(0.075, 0.016, (0.03, -0.29, 0.8), MESSING, 24, dreh=(90, 0, 0))
    for x in (-0.06, 0.1):
        m.zylinder(0.022, 0.2, (x, -0.28, 1.22), MESSING, 10)
        m.rohr([(x, -0.28, 1.42), (x, -0.28, 1.58)], 0.002, MESSING, 4)
    m.kasten((0.6, 0.48, 0.06), (0, -0.23, 1.6), HOLZ, fase=0.015, boden=True)
    # Haube mit Zifferblatt
    m.kasten((0.62, 0.48, 0.64), (0, -0.24, 1.66), HOLZ_DUNKEL, fase=0.012, boden=True)
    for sx in (-1, 1):
        m.zylinder(0.024, 0.54, (sx * 0.27, -0.5, 1.7), HOLZ, 10)
        m.zylinder(0.032, 0.03, (sx * 0.27, -0.5, 1.68), MESSING, 10)
        m.zylinder(0.032, 0.03, (sx * 0.27, -0.5, 2.24), MESSING, 10)
    m.zylinder(0.215, 0.012, (0, -0.48, 1.98), GOLD_ALT, 32, dreh=(90, 0, 0))
    m.zylinder(0.19, 0.01, (0, -0.49, 1.98), PAPIER, 32, dreh=(90, 0, 0), fase=0.0)
    m.ring(0.19, 0.008, (0, -0.5, 1.98), MESSING, 40, 6, dreh=(90, 0, 0))
    for k in range(12):
        w = 2 * math.pi * k / 12
        m.kasten((0.01, 0.004, 0.03 if k % 3 else 0.045), (0.16 * math.sin(w), -0.502, 1.98 + 0.16 * math.cos(w)), SCHWARZ,
                 fase=0.0, dreh=(0, math.degrees(w), 0))
    for winkel, laenge, breite in ((116, 0.1, 0.012), (-72, 0.15, 0.008)):
        w = math.radians(winkel)
        m.kasten((breite, 0.004, laenge), (laenge / 2 * math.sin(w), -0.506, 1.98 + laenge / 2 * math.cos(w)), SCHWARZ,
                 fase=0.0, dreh=(0, winkel, 0))
    m.kugel(0.012, (0, -0.508, 1.98), MESSING, 8)
    # Gesims, Bogengiebel, Knäufe
    m.kasten((0.72, 0.54, 0.08), (0, -0.25, 2.3), HOLZ, fase=0.015, boden=True)
    bogen = [(0.3 * math.cos(math.pi * k / 16), 0.16 * math.sin(math.pi * k / 16)) for k in range(17)]
    m.platte(bogen, 0.42, (0, -0.04, 2.38), HOLZ_DUNKEL, dreh=(90, 0, 0), fase=0.01)
    for x in (-0.3, 0.0, 0.3):
        z = 2.38 if x else 2.54
        m.drehteil([(0.0, 0.0), (0.03, 0.0), (0.02, 0.03), (0.035, 0.07), (0.012, 0.11), (0.0, 0.14)], (x, -0.3, z), MESSING, 12)
    m.fertig(verdeckung=0.6, boden=True, wand=0.0)


@modell
def kamin():
    """Kamin aus Marmor, 3,5 m breit: Herdplatte, Pfeiler mit Füllungen und Konsolen, Sturz mit Messingschild, Sims
    auf 2,1 m, Aufsatz mit Rahmenfeld bis 5,1 m. Rußige Feuerstelle mit Rost, Feuerböcken, Scheiten, Glut und Flammen
    („leucht-feuer“, „leucht-glut“). Ursprung an der Wand."""
    m = Modell("kamin")
    m.kasten((3.3, 1.0, 0.12), (0, -0.5, 0), MARMOR_DUNKEL, fase=0.02, boden=True)
    for sx in (-1, 1):
        x = sx * 1.3
        m.kasten((0.62, 0.68, 0.2), (x, -0.32, 0.12), MARMOR, fase=0.02, boden=True)
        m.kasten((0.5, 0.6, 1.44), (x, -0.3, 0.32), MARMOR, fase=0.012, boden=True)
        m.kasten((0.34, 0.04, 1.14), (x, -0.61, 0.46), MARMOR_DUNKEL, fase=0.01, boden=True)
        m.kasten((0.28, 0.03, 1.04), (x, -0.63, 0.51), MARMOR, fase=0.012, boden=True)
        m.kasten((0.56, 0.66, 0.16), (x, -0.33, 1.76), MARMOR, fase=0.02, boden=True)
        m.ring(0.07, 0.025, (x, -0.62, 1.66), MARMOR, 18, 8, dreh=(0, 90, 0))
    # Sturz mit Schild, Simse
    m.kasten((2.1, 0.5, 0.4), (0, -0.25, 1.52), MARMOR, fase=0.015, boden=True)
    m.kasten((0.36, 0.03, 0.24), (0, -0.51, 1.6), MESSING, fase=0.012, boden=True)
    m.kasten((0.26, 0.01, 0.14), (0, -0.53, 1.65), GOLD_ALT, fase=0.004, boden=True)
    m.kasten((3.3, 0.7, 0.08), (0, -0.33, 1.92), MARMOR, fase=0.012, boden=True)
    m.kasten((3.5, 0.76, 0.1), (0, -0.36, 2.0), MARMOR, fase=0.02, boden=True)
    # Aufsatz mit Rahmenfeld
    m.kasten((2.4, 0.44, 3.0), (0, -0.22, 2.1), MARMOR, fase=0.02, boden=True)
    m.kasten((1.7, 0.02, 1.9), (0, -0.445, 2.55), MARMOR_DUNKEL, fase=0.0, boden=True)
    for groesse, ort in (((1.9, 0.06, 0.1), (0, -0.47, 2.45)), ((1.9, 0.06, 0.1), (0, -0.47, 4.45)),
                         ((0.1, 0.06, 2.1), (-0.9, -0.47, 2.45)), ((0.1, 0.06, 2.1), (0.9, -0.47, 2.45))):
        m.kasten(groesse, ort, MARMOR, fase=0.02, boden=True)
    m.kasten((2.6, 0.5, 0.12), (0, -0.25, 4.98), MARMOR, fase=0.02, boden=True)
    # Feuerstelle: Ruß, schräge Wangen, Decke, Rost, Feuerböcke
    m.kasten((2.1, 0.06, 1.42), (0, -0.03, 0.12), RUSS, fase=0.0, boden=True)
    for sx in (-1, 1):
        m.kasten((0.06, 0.5, 1.4), (sx * 0.98, -0.25, 0.12), RUSS, fase=0.0, boden=True, dreh=(0, 0, sx * 12))
    m.kasten((2.1, 0.5, 0.04), (0, -0.25, 1.48), RUSS, fase=0.0, boden=True)
    m.kasten((1.2, 0.5, 0.02), (0, -0.3, 0.12), GLUT, fase=0.0, boden=True)
    for k in range(6):
        y = -0.12 - k * 0.07
        m.rohr([(-0.55, y, 0.24), (0.55, y, 0.24)], 0.012, EISEN, 6)
    for sx in (-1, 1):
        m.rohr([(sx * 0.5, -0.1, 0.24), (sx * 0.5, -0.5, 0.24), (sx * 0.5, -0.62, 0.14)], 0.018, EISEN, 8)
        m.drehteil([(0.0, 0.12), (0.035, 0.12), (0.02, 0.2), (0.025, 0.36), (0.0, 0.42)], (sx * 0.5, -0.64, 0), EISEN, 10)
        m.kugel(0.04, (sx * 0.5, -0.64, 0.45), MESSING, 12)
    # Scheite und Feuer
    m.zylinder(0.075, 0.95, (-0.48, -0.3, 0.33), HOLZ_DUNKEL, 10, dreh=(0, 90, 0))
    m.zylinder(0.07, 0.9, (-0.44, -0.45, 0.33), HOLZ_DUNKEL, 10, dreh=(0, 90, 8))
    m.zylinder(0.065, 0.8, (-0.35, -0.38, 0.47), HOLZ_DUNKEL, 10, dreh=(0, 80, -14))
    for x, y, h, r in ((-0.25, -0.34, 0.48, 0.12), (0.05, -0.3, 0.6, 0.14), (0.3, -0.36, 0.44, 0.11),
                       (-0.05, -0.46, 0.34, 0.09), (0.18, -0.48, 0.3, 0.08)):
        m.drehteil([(0.0, 0.0), (r * 0.9, h * 0.15), (r, h * 0.35), (r * 0.65, h * 0.65), (r * 0.25, h * 0.88), (0.0, h)],
                   (x, y, 0.3), FEUER, 10)
    for x, y in ((-0.3, -0.25), (0.15, -0.22), (0.35, -0.3), (-0.1, -0.55)):
        m.kugel(0.04, (x, y, 0.27), GLUT, 6)
    m.fertig(verdeckung=0.6, boden=True, wand=0.0)


def _globuskugel(m: Modell, mitte, radius: float, neigung: float) -> None:
    """Erdkugel mit Land und Meer (zwei Stoffe), Achse um neigung Grad gekippt. Erdteile als weiche Flecken."""
    flecken = [((0.6, 0.3, 0.5), 0.55), ((-0.4, 0.7, 0.3), 0.5), ((0.2, -0.8, 0.1), 0.45), ((-0.7, -0.3, -0.4), 0.5),
               ((0.3, 0.4, -0.75), 0.38), ((0.0, 0.0, 0.95), 0.3), ((-0.2, -0.5, 0.7), 0.3)]
    flecken = [(Vector(d).normalized(), math.cos(r)) for d, r in flecken]
    lage = Matrix.Translation(Vector(mitte)) @ Matrix.Rotation(math.radians(neigung), 4, "Y")

    def land(d: Vector) -> bool:
        stoerung = (0.09 * math.sin(9 * d.x + 2 * d.z) * math.sin(7 * d.y - 3 * d.x) + 0.05 * math.sin(17 * d.z + 5 * d.y)
                    + 0.03 * math.sin(29 * d.x - 23 * d.y + 11 * d.z))
        return max(d.dot(c) - g for c, g in flecken) + stoerung > 0.0

    for ist_land, stoff in ((False, MEER), (True, LAND)):
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=72, v_segments=36, radius=radius)
        weg = [f for f in t.faces if land(f.calc_center_median().normalized()) != ist_land]
        bmesh.ops.delete(t, geom=weg, context="FACES")
        m._einfuegen(t, stoff, lage)


@modell
def globus():
    """Standglobus: gedrechselte Säule auf drei geschwungenen Füßen, Horizontring aus Holz mit Papierauflage auf vier
    Bögen, Messing-Meridian, Kugel mit Land und Meer (Achse 23° gekippt). Kugelmitte auf 1,2 m."""
    m = Modell("globus")
    hoehe = 1.2
    m.drehteil([(0.0, 0.08), (0.07, 0.08), (0.08, 0.12), (0.05, 0.18), (0.045, 0.3), (0.07, 0.45), (0.05, 0.6),
                (0.035, 0.66), (0.06, 0.72), (0.0, 0.74)], (0, 0, 0), HOLZ_DUNKEL, 16)
    for k in range(3):
        w = 2 * math.pi * k / 3 + math.pi / 2
        c, s = math.cos(w), math.sin(w)
        m.rohr([(c * 0.04, s * 0.04, 0.2), (c * 0.2, s * 0.2, 0.14), (c * 0.33, s * 0.33, 0.05), (c * 0.38, s * 0.38, 0.03)],
               0.025, HOLZ_DUNKEL, 8, glatt=3)
        m.kugel(0.035, (c * 0.38, s * 0.38, 0.035), MESSING, 10)
    for k in range(4):
        w = 2 * math.pi * k / 4 + math.pi / 4
        c, s = math.cos(w), math.sin(w)
        m.rohr([(c * 0.03, s * 0.03, 0.7), (c * 0.25, s * 0.25, 0.78), (c * 0.48, s * 0.48, 0.95), (c * 0.52, s * 0.52, 1.17)],
               0.018, HOLZ_DUNKEL, 8, glatt=3)
    m.drehteil([(0.48, hoehe - 0.03), (0.57, hoehe - 0.03), (0.57, hoehe), (0.48, hoehe), (0.48, hoehe - 0.03)], (0, 0, 0), HOLZ, 48)
    m.drehteil([(0.49, hoehe + 0.001), (0.56, hoehe + 0.001), (0.56, hoehe + 0.004), (0.49, hoehe + 0.004), (0.49, hoehe + 0.001)],
               (0, 0, 0), PAPIER, 48)
    m.ring(0.455, 0.012, (0, 0, hoehe), MESSING, 48, 6, dreh=(90, 0, 0))
    m.kugel(0.03, (0, 0, hoehe - 0.47), MESSING, 10)
    a = math.radians(23)
    for sz in (-1, 1):
        m.kugel(0.018, (sz * 0.44 * math.sin(a), 0, hoehe + sz * 0.44 * math.cos(a)), MESSING, 8)
    _globuskugel(m, (0, 0, hoehe), 0.42, 23)
    m.fertig(verdeckung=0.5, boden=True)
