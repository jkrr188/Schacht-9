"""Tiefe Börse: der Schwarzmarkt im alten Wetterschacht (maps/bunker/markt/boersenbau.gd). Buden aus aufgeschnittenen
Grubenwagen, Birnen der Lichterketten, die Grube (Käfig mit zwei Toren), Tribüne und Wettstand, der Stuhl für die
Implantate, die Kopfgeld-Tafel, die Tor-Uhr über dem Rolltor und die Tresortür zum Pokerraum.

Gedacht wird in den Maßen von Godot (x rechts, y oben, +z vorn), G() und K() kommen aus anzugraum.py. Was in Godot
schaltet oder umgefärbt wird, ist ein eigener Stoff:
    stoff-markise (Tuch der Bude, je Bude eine Farbe) · leucht-bude (Hängelampe) · leucht-auslage (Licht im Wagenbauch) ·
    leucht-kette (Birne der Lichterkette) · leucht-kaefig (Lampe im Käfigdach) · leucht-ecke-rot / leucht-ecke-blau
    (Lampen über den beiden Toren und am Wettstand) · leucht-stuhl, leucht-implantat (der Stuhl) · leucht-warnung
    (Tor-Uhr, Tresortür).
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

from anzug import KUPFER
from anzugraum import G, K, VORN, RECHTS, ZIFFER, _niete, _uhr

ROST = Stoff("stahl-rost", (0.36, 0.2, 0.12), 0.8, 0.4)
WAGEN = Stoff("lack-wagen", (0.16, 0.2, 0.19), 0.6, 0.55)
WAGEN_ALT = Stoff("lack-wagenalt", (0.33, 0.19, 0.1), 0.7, 0.45)
MARKISE = Stoff("stoff-markise", (0.5, 0.12, 0.08), 0.95, eigen=True)
TUCH = Stoff("stoff-tuch", (0.62, 0.56, 0.42), 0.95)
KAEFIGROT = Stoff("farbe-kaefigrot", (0.55, 0.17, 0.1), 0.7)
SAND = Stoff("farbe-sand", (0.42, 0.34, 0.25), 1.0)
BLUT = Stoff("farbe-blut", (0.15, 0.02, 0.02), 0.55)
SCHIEFER = Stoff("farbe-schiefer", (0.05, 0.06, 0.06), 0.9)
POLSTER_ROT = Stoff("farbe-polsterrot", (0.27, 0.05, 0.05), 0.5)
GURT = Stoff("farbe-gurt", (0.18, 0.1, 0.05), 0.6)
FLASCHE_GRUEN = Stoff("farbe-flaschegruen", (0.07, 0.22, 0.11), 0.15)
FLASCHE_BRAUN = Stoff("farbe-flaschebraun", (0.25, 0.11, 0.03), 0.15)
L_BUDE = Stoff("leucht-bude", (1.0, 0.72, 0.38), 0.3, 0.0, 1.8)
L_AUSLAGE = Stoff("leucht-auslage", (1.0, 0.6, 0.2), 0.3, 0.0, 1.4)
L_KETTE = Stoff("leucht-kette", (1.0, 0.75, 0.4), 0.3, 0.0, 2.2)
L_KAEFIG = Stoff("leucht-kaefig", (1.0, 0.86, 0.7), 0.3, 0.0, 2.4)
L_ROT = Stoff("leucht-ecke-rot", (1.0, 0.2, 0.1), 0.3, 0.0, 1.8)
L_BLAU = Stoff("leucht-ecke-blau", (0.2, 0.55, 1.0), 0.3, 0.0, 1.8)
L_STUHL = Stoff("leucht-stuhl", (0.7, 0.45, 1.0), 0.3, 0.0, 2.0)
L_IMPLANTAT = Stoff("leucht-implantat", (0.5, 1.0, 0.8), 0.3, 0.0, 1.6)
L_WARN = Stoff("leucht-warnung", (1.0, 0.2, 0.08), 0.3, 0.0, 2.0)

KAEFIG_RADIUS = 3.6      ## dieselbe Zahl in boersenbau.gd (Kollision, Wege der Kämpfer)
TOR_WINKEL = 11.0        ## halbe Breite eines Tors in Grad


def _ware(m: Modell, x0: float, x1: float, y: float, z: float) -> None:
    """Füllt ein Brett von x0 bis x1 mit Kistchen, Flaschen und Dosen."""
    x = x0
    while x < x1 - 0.12:
        art = m.zufall.choice("kkfd")
        if art == "k":
            b = m.zufall.uniform(0.14, 0.26)
            h = m.zufall.uniform(0.09, 0.19)
            K(m, b, h, 0.16, x + b / 2, y, z, m.zufall.choice((HOLZ_KISTE, KARTON, LACK_OLIV, LACK_ROT, LACK_BLAU)), 0.006,
              boden=True)
            x += b + 0.025
        elif art == "f":
            s = m.zufall.choice((FLASCHE_GRUEN, FLASCHE_BRAUN))
            m.zylinder(0.034, 0.15, G(x + 0.04, y, z), s, 10, fase=0.008)
            m.zylinder(0.012, 0.07, G(x + 0.04, y + 0.15, z), s, 8, fase=0.0)
            x += 0.1
        else:
            m.zylinder(0.045, 0.1, G(x + 0.05, y, z), m.zufall.choice((STAHL_HELL, MESSING, LACK_CREME)), 10, fase=0.004)
            x += 0.12


# --- Bude aus einem aufgeschnittenen Grubenwagen ---------------------------------------------------------------------

@modell
def boerse_bude():
    """Bude: Ein Förderwagen auf seinem Gleisstück ist der Tresen. Die Mulde ist vorn aufgeschnitten und verglast
    (Auslage im Wagenbauch, eigenes Licht), obenauf liegen Bohlen. Dahinter zwei Pfosten mit Blechwand, zwei Brettern
    Ware und dem Schildbrett (Mitte y = 3,0; z = −0,57), davor die Markise mit Hängelampe. Tresen 1,21 m hoch,
    2,7 m breit; Händler steht hinter dem Wagen (z < −0,7)."""
    m = Modell("boerse_bude")
    for i in range(5):
        K(m, 0.18, 0.05, 1.2, -1.2 + i * 0.6, 0, 0, HOLZ_DUNKEL, 0.008, boden=True)
    for s in (-1, 1):
        K(m, 3.0, 0.08, 0.05, 0, 0.05, s * 0.36, STAHL, 0.008, boden=True)
        K(m, 3.0, 0.02, 0.09, 0, 0.13, s * 0.36, STAHL_HELL, 0.004, boden=True)
    for x in (-0.75, 0.75):
        m.zylinder(0.035, 0.9, G(x, 0.35, -0.45), STAHL, 10, VORN)
        for s in (-1, 1):
            m.zylinder(0.2, 0.07, G(x, 0.35, s * 0.36 - 0.035), STAHL_DUNKEL, 18, VORN, 0.012)
            m.zylinder(0.235, 0.018, G(x, 0.35, s * 0.31 - 0.009), STAHL_DUNKEL, 18, VORN, 0.004)
            m.zylinder(0.07, 0.03, G(x, 0.35, s * 0.36 + (0.035 if s > 0 else -0.065)), ROST, 10, VORN, 0.006)
    K(m, 2.5, 0.1, 0.7, 0, 0.52, 0, STAHL_DUNKEL, 0.01, boden=True)
    for s in (-1, 1):
        K(m, 0.12, 0.14, 0.5, s * 1.31, 0.5, 0, STAHL, 0.02, boden=True)
        for z in (-0.16, 0.16):
            m.zylinder(0.065, 0.1, G(1.37 if s > 0 else -1.47, 0.57, z), STAHL_DUNKEL, 12, RECHTS, 0.01)
    # Mulde, vorn aufgeschnitten
    K(m, 2.4, 0.04, 1.0, 0, 0.62, 0, WAGEN, 0.004, boden=True)
    K(m, 2.4, 0.5, 0.04, 0, 0.62, -0.48, WAGEN, 0.006, boden=True)
    for s in (-1, 1):
        K(m, 0.04, 0.5, 1.0, s * 1.18, 0.62, 0, WAGEN, 0.006, boden=True)
        K(m, 0.35, 0.3, 0.04, s * 1.025, 0.72, 0.48, WAGEN, 0.006, boden=True)
        K(m, 0.05, 0.5, 0.03, s * 1.1, 0.62, 0.505, WAGEN_ALT, 0.006, boden=True)
        for z in (-0.3, 0.0, 0.3):
            K(m, 0.03, 0.5, 0.05, s * 1.205, 0.62, z, WAGEN_ALT, 0.006, boden=True)
    K(m, 2.4, 0.1, 0.04, 0, 0.62, 0.48, WAGEN, 0.006, boden=True)
    K(m, 2.4, 0.1, 0.04, 0, 1.02, 0.48, WAGEN, 0.006, boden=True)
    for i in range(13):
        _niete(m, -1.14 + i * 0.19, 1.07, 0.502)
        _niete(m, -1.14 + i * 0.19, 0.67, 0.502)
    K(m, 0.26, 0.14, 0.008, -1.02, 0.87, 0.503, LACK_CREME, 0.002)
    # Auslage im Wagenbauch
    K(m, 1.72, 0.32, 0.02, 0, 0.71, 0.05, TUCH, 0.0, boden=True)
    K(m, 1.72, 0.02, 0.4, 0, 0.7, 0.27, HOLZ_DUNKEL, 0.0, boden=True)
    K(m, 1.6, 0.025, 0.03, 0, 0.995, 0.42, L_AUSLAGE, 0.004)
    _ware(m, -0.8, 0.8, 0.72, 0.25)
    K(m, 1.7, 0.3, 0.008, 0, 0.87, 0.487, GLAS, 0.0)
    # Tresen aus Bohlen
    for i in range(5):
        K(m, 2.7, 0.04, 0.21, 0, 1.17, -0.36 + i * 0.22, HOLZ if i % 2 else HOLZ_KISTE, 0.006, boden=True)
    K(m, 2.72, 0.03, 0.02, 0, 1.185, 0.64, MESSING, 0.004)
    # Waage, Kasse, Klingel
    K(m, 0.22, 0.03, 0.12, -0.8, 1.21, 0.2, MESSING, 0.006, boden=True)
    m.zylinder(0.012, 0.28, G(-0.8, 1.24, 0.2), MESSING, 8)
    K(m, 0.36, 0.012, 0.012, -0.8, 1.52, 0.2, MESSING, 0.002)
    for s in (-1, 1):
        m.zylinder(0.07, 0.012, G(-0.8 + s * 0.17, 1.36, 0.2), MESSING, 12, fase=0.003)
        m.rohr([G(-0.8 + s * 0.17, 1.52, 0.2), G(-0.8 + s * 0.17, 1.37, 0.2)], 0.003, STAHL_HELL, 4)
    K(m, 0.3, 0.14, 0.2, 0.85, 1.21, 0.15, LACK_GRUEN, 0.012, boden=True)
    K(m, 0.31, 0.02, 0.21, 0.85, 1.3, 0.15, MESSING, 0.004)
    K(m, 0.04, 0.05, 0.01, 0.85, 1.27, 0.253, MESSING, 0.003)
    m.zylinder(0.05, 0.035, G(0.25, 1.21, 0.42), MESSING, 12, radius_oben=0.02)
    m.zylinder(0.008, 0.02, G(0.25, 1.245, 0.42), STAHL_DUNKEL, 6)
    # Aufbau: Pfosten, Blechwand, Bretter mit Ware, Schildbrett
    for s in (-1, 1):
        K(m, 0.07, 3.25, 0.07, s * 1.3, 0, -0.62, STAHL_DUNKEL, 0.008, boden=True)
        K(m, 0.2, 0.02, 0.2, s * 1.3, 0, -0.62, STAHL, 0.004, boden=True)
        m.rohr([G(s * 1.3, 2.9, -0.62), G(s * 1.3, 2.45, 1.0)], 0.022, STAHL, 8)
        m.rohr([G(s * 1.3, 1.75, -0.62), G(s * 1.3, 2.53, 0.7)], 0.015, STAHL, 6)
    K(m, 2.6, 1.4, 0.02, 0, 1.22, -0.66, ROST, 0.0, boden=True)
    for i in range(20):
        K(m, 0.05, 1.4, 0.03, -1.235 + i * 0.13, 1.22, -0.648, WAGEN_ALT, 0.012, boden=True)
    for y in (1.62, 2.08):
        K(m, 2.5, 0.03, 0.26, 0, y, -0.5, HOLZ, 0.006, boden=True)
        _ware(m, -1.18, 1.18, y + 0.03, -0.5)
        for s in (-1, 1):
            m.rohr([G(s * 1.2, y, -0.38), G(s * 1.2, y + 0.22, -0.63)], 0.008, STAHL, 5)
    K(m, 2.4, 0.44, 0.05, 0, 3.0, -0.6, HOLZ_DUNKEL, 0.01)
    for y in (2.77, 3.23):
        K(m, 2.44, 0.025, 0.06, 0, y, -0.6, MESSING, 0.006)
    # Markise mit Streifen und Zackenkante
    K(m, 2.8, 0.018, 1.68, 0, 2.675, 0.19, MARKISE, 0.004, dreh=(15.5, 0, 0))
    for i in range(5):
        K(m, 0.28, 0.026, 1.68, -1.12 + i * 0.56, 2.675, 0.19, TUCH, 0.003, dreh=(15.5, 0, 0))
    m.rohr([G(-1.4, 2.45, 1.0), G(1.4, 2.45, 1.0)], 0.02, STAHL, 8)
    for i in range(10):
        K(m, 0.28, 0.2, 0.012, -1.26 + i * 0.28, 2.34, 1.0, MARKISE if i % 2 == 0 else TUCH, 0.003)
    # Hängelampe
    m.rohr([G(0.5, 2.6, 0.45), G(0.5, 2.15, 0.45)], 0.008, GUMMI, 6)
    m.zylinder(0.17, 0.09, G(0.5, 2.06, 0.45), LACK_GRUEN, 14, radius_oben=0.03)
    m.kugel(0.045, G(0.5, 2.04, 0.45), L_BUDE, 10)
    m.fertig(verdeckung=0.75, boden=True, weite=0.5, strahlen=24)


@modell
def boerse_birne():
    """Eine Birne der Lichterkette: Fassung und Glas, hängt am Ursprung (das Kabel spannt boersenbau.gd)."""
    m = Modell("boerse_birne")
    m.zylinder(0.016, 0.05, G(0, -0.05, 0), GUMMI, 6, fase=0.0)
    m.kugel(0.042, G(0, -0.088, 0), L_KETTE, 8)
    m.fertig(verdeckung=0.2, boden=False, strahlen=8)


# --- Die Grube -------------------------------------------------------------------------------------------------------

def _kreis(a: float, r: float, y: float) -> tuple:
    """Punkt auf dem Kreis um die Käfigmitte: Winkel in Grad (0 = +x, 90 = −z in Godot), Radius, Höhe."""
    w = math.radians(a)
    return (r * math.cos(w), r * math.sin(w), y)


def _rad(m: Modell, b: float, t: float, h: float, a: float, r: float, y: float, s: Stoff, fase: float = 0.006) -> None:
    """Kasten am Kreis: Breite längs des Umfangs, Tiefe radial, ab Höhe y."""
    m.kasten((b, t, h), _kreis(a, r, y + h / 2), s, fase, (0, 0, a + 90))


@modell
def boerse_kaefig():
    """Die Grube: runder Käfig (Radius 3,6 m). Brüstung aus genieteten Platten, Stäbe bis 3,66 m, Kuppel aus Rippen mit
    der Lampe in der Mitte. Zwei Tore bei +x (rote Ecke) und −x (blaue Ecke), Sandboden mit alten Flecken."""
    m = Modell("boerse_kaefig")
    R = KAEFIG_RADIUS
    T = TOR_WINKEL
    m.zylinder(R - 0.1, 0.05, G(0, 0, 0), SAND, 40, fase=0.0)
    for x, z, r in ((0.6, -0.4, 0.55), (-1.1, 0.8, 0.38), (1.5, 1.2, 0.3), (-0.3, -1.7, 0.42), (-1.9, -0.6, 0.24)):
        m.zylinder(r, 0.004, G(x, 0.05, z), BLUT, 12, fase=0.0)
    for start in (T, 180 + T):
        teile = 26
        breite = 2 * (R + 0.16) * math.sin(math.radians((180 - 2 * T) / teile / 2)) + 0.012
        for i in range(teile):
            a = start + (180 - 2 * T) * (i + 0.5) / teile
            _rad(m, breite, 0.28, 0.88, a, R + 0.02, 0.0, KAEFIGROT if i % 13 not in (0, 12) else WARN, 0.004)
            _rad(m, breite, 0.2, 0.09, a, R + 0.01, 0.87, STAHL_DUNKEL, 0.01)
        n = 12
        for i in range(n + 1):
            a = start + (180 - 2 * T) * i / n
            if i < n:
                _rad(m, 0.08, 0.03, 0.9, a + 6.6, R + 0.17, 0.02, WAGEN_ALT, 0.008)
                for y in (0.14, 0.78):
                    m.zylinder(0.014, 0.01, _kreis(a + 3.3, R + 0.16, y), STAHL_HELL, 6, (0, 90, a + 3.3), 0.002)
            dick = i % 3 == 0
            m.zylinder(0.045 if dick else 0.014, 2.72, _kreis(a, R, 0.95), STAHL_DUNKEL, 8 if dick else 6, fase=0.0)
            if i < n:
                for k in range(1, 4):
                    m.zylinder(0.014, 2.72, _kreis(a + (180 - 2 * T) / n * k / 4, R, 0.95), STAHL_DUNKEL, 6, fase=0.0)
    m.ring(R, 0.035, (0, 0, 2.38), STAHL, 64, 6)
    m.ring(R, 0.05, (0, 0, 3.66), STAHL_DUNKEL, 64, 8)
    # Kuppel
    for i in range(12):
        a = i * 30 + 15
        m.rohr([_kreis(a, R, 3.66), _kreis(a, 2.5, 4.12), _kreis(a, 1.2, 4.42), _kreis(a, 0.3, 4.5)], 0.03, STAHL_DUNKEL, 8,
               glatt=3)
        for d in (10, 20):
            m.rohr([_kreis(a + d, R, 3.66), _kreis(a + d, 2.5, 4.12), _kreis(a + d, 1.2, 4.42)], 0.011, STAHL, 5, glatt=2)
    m.ring(2.5, 0.025, (0, 0, 4.12), STAHL_DUNKEL, 48, 6)
    m.ring(1.2, 0.025, (0, 0, 4.42), STAHL_DUNKEL, 32, 6)
    m.zylinder(0.34, 0.16, (0, 0, 4.42), STAHL_DUNKEL, 16, fase=0.02)
    m.zylinder(0.5, 0.22, (0, 0, 4.2), LACK_GRUEN, 20, radius_oben=0.2, fase=0.01)
    m.zylinder(0.3, 0.02, (0, 0, 4.185), L_KAEFIG, 16, fase=0.0)
    for a, lang in ((70, 1.1), (200, 0.8), (310, 1.3)):
        o = _kreis(a, 2.5, 4.12)
        m.rohr([o, (o[0], o[1], o[2] - lang)], 0.012, STAHL, 5)
        m.ring(0.05, 0.012, (o[0], o[1], o[2] - lang - 0.05), STAHL_HELL, 10, 5, (90, 0, a))
    # Tore: rote Ecke bei +x, blaue bei −x
    for a, lampe in ((0, L_ROT), (180, L_BLAU)):
        rt = R * math.cos(math.radians(T))
        for s in (-1, 1):
            _rad(m, 0.12, 0.14, 2.5, a + s * T, R, 0.0, STAHL_DUNKEL, 0.012)
        _rad(m, 1.55, 0.16, 0.18, a, rt, 2.32, STAHL_DUNKEL, 0.012)
        w = math.radians(a)
        tx, ty = -math.sin(w), math.cos(w)
        cx, cy = rt * math.cos(w), rt * math.sin(w)
        for i in range(9):
            o = -0.6 + i * 0.15
            m.zylinder(0.013, 2.2, (cx + tx * o, cy + ty * o, 0.1), STAHL, 6, fase=0.0)
        for y in (0.1, 1.2, 2.28):
            _rad(m, 1.3, 0.035, 0.05, a, rt, y, STAHL, 0.006)
        _rad(m, 0.16, 0.06, 0.22, a + 5, rt + 0.03, 1.1, STAHL_HELL, 0.01)
        _rad(m, 0.6, 0.2, 0.24, a, rt + 0.02, 2.52, STAHL_DUNKEL, 0.012)
        _rad(m, 0.44, 0.03, 0.14, a, rt + 0.135, 2.57, lampe, 0.004)
        _rad(m, 0.44, 0.03, 0.14, a, rt - 0.095, 2.57, lampe, 0.004)
    m.fertig(verdeckung=0.4, boden=True, weite=0.5, strahlen=12)


@modell
def boerse_tribuene():
    """Tribüne am Käfig: drei Stufen aus Bohlen auf einem Stahlgestell, 3,2 m breit, Rückenstange. Blick nach +z."""
    m = Modell("boerse_tribuene")
    for i in range(3):
        y = 0.45 + 0.38 * i
        zc = 0.55 - 0.6 * i
        for k in range(2):
            K(m, 3.2, 0.045, 0.23, 0, y - 0.045, zc - 0.12 + k * 0.245, HOLZ if (i + k) % 2 else HOLZ_KISTE, 0.008, boden=True)
        K(m, 3.2, 0.14, 0.02, 0, y - 0.3, zc + 0.24, STAHL_DUNKEL, 0.004, boden=True)
        for x in (-1.5, 0.0, 1.5):
            for dz in (-0.18, 0.18):
                K(m, 0.06, y - 0.045, 0.06, x, 0, zc + dz, STAHL_DUNKEL, 0.006, boden=True)
            K(m, 0.05, 0.05, 0.5, x, y - 0.095, zc, STAHL, 0.006, boden=True)
    for x in (-1.5, 0.0, 1.5):
        m.rohr([G(x, 0.05, 0.75), G(x, 1.15, -0.85)], 0.022, STAHL, 6)
        K(m, 0.05, 1.75, 0.05, x, 0, -0.93, STAHL_DUNKEL, 0.006, boden=True)
    for y in (1.45, 1.75):
        m.rohr([G(-1.56, y, -0.93), G(1.56, y, -0.93)], 0.025, STAHL, 8)
    m.fertig(verdeckung=0.75, boden=True, weite=0.5, strahlen=20)


@modell
def boerse_wettstand():
    """Wettstand an der Grube: Pult aus Wagenblech mit Bohlenplatte, Zahlschale und Kurbel, dahinter die Schiefertafel
    der Quoten (2,3 × 1,3 m, Mitte y = 2,25; z = −0,33) mit roter und blauer Lampe und der Glocke. Blick nach +z."""
    m = Modell("boerse_wettstand")
    K(m, 1.6, 1.05, 0.6, 0, 0, 0, WAGEN, 0.012, boden=True)
    for x in (-0.52, 0.0, 0.52):
        K(m, 0.05, 1.0, 0.03, x, 0.02, 0.305, WAGEN_ALT, 0.008, boden=True)
    K(m, 1.72, 0.05, 0.72, 0, 1.05, 0, HOLZ, 0.01, boden=True)
    K(m, 1.74, 0.03, 0.02, 0, 1.075, 0.365, MESSING, 0.004)
    m.zylinder(0.13, 0.03, G(-0.45, 1.1, 0.1), MESSING, 16, radius_oben=0.16)
    K(m, 0.2, 0.06, 0.14, 0.1, 1.1, 0.05, PAPIER, 0.004, boden=True)
    K(m, 0.16, 0.16, 0.16, 0.55, 1.1, 0.0, STAHL_DUNKEL, 0.01, boden=True)
    m.rohr([G(0.63, 1.2, 0.0), G(0.75, 1.2, 0.0), G(0.75, 1.32, 0.0)], 0.012, STAHL_HELL, 6)
    m.kugel(0.025, G(0.75, 1.34, 0.0), LACK_ROT, 8)
    for s in (-1, 1):
        K(m, 0.08, 3.05, 0.08, s * 1.2, 0, -0.38, STAHL_DUNKEL, 0.008, boden=True)
        K(m, 0.24, 0.02, 0.24, s * 1.2, 0, -0.38, STAHL, 0.004, boden=True)
    K(m, 2.3, 1.3, 0.04, 0, 2.25, -0.36, SCHIEFER, 0.004)
    for y in (1.57, 2.93):
        K(m, 2.42, 0.07, 0.07, 0, y, -0.36, HOLZ_DUNKEL, 0.008)
    for s in (-1, 1):
        K(m, 0.07, 1.36, 0.07, s * 1.175, 2.25, -0.36, HOLZ_DUNKEL, 0.008)
    K(m, 0.015, 1.2, 0.006, 0, 2.25, -0.337, LACK_CREME, 0.0)
    K(m, 2.2, 0.03, 0.06, 0, 1.63, -0.31, HOLZ, 0.006)
    m.zylinder(0.075, 0.07, G(-0.9, 3.08, -0.38), L_ROT, 12, VORN, 0.01)
    m.zylinder(0.075, 0.07, G(0.9, 3.08, -0.38), L_BLAU, 12, VORN, 0.01)
    for x in (-0.9, 0.9):
        m.zylinder(0.095, 0.05, G(x, 3.08, -0.4), STAHL_DUNKEL, 12, VORN, 0.01)
    m.rohr([G(0, 3.05, -0.38), G(0, 3.3, -0.38), G(0, 3.3, -0.2)], 0.012, STAHL, 6)
    m.zylinder(0.11, 0.1, G(0, 3.14, -0.2), MESSING, 14, radius_oben=0.03)
    m.fertig(verdeckung=0.75, boden=True, weite=0.5, strahlen=24)


# --- Der Stuhl -------------------------------------------------------------------------------------------------------

@modell
def boerse_stuhl():
    """Der Stuhl: alter Behandlungsstuhl mit Gurten an Armen und Brust, Kopfklammer, darüber der Arm mit dem
    Nadelkopf, Reflektorlampe, Tablett mit drei Implantaten, Tropf und Pumpe. Blick nach +z, 2,5 m hoch."""
    m = Modell("boerse_stuhl")
    m.drehteil([(0.0, 0.0), (0.42, 0.0), (0.42, 0.04), (0.3, 0.1), (0.12, 0.14), (0.1, 0.44), (0.0, 0.44)], G(0, 0, 0),
               STAHL_HELL, 24)
    m.zylinder(0.07, 0.08, G(0, 0.4, 0), CHROM, 14)
    K(m, 0.5, 0.05, 0.5, 0, 0.46, 0.05, STAHL_DUNKEL, 0.01, boden=True)
    m.polster((0.56, 0.56, 0.13), G(0, 0.5, 0.05), POLSTER_ROT, 4.0, bauch=0.015)
    m.polster((0.52, 0.12, 0.84), G(0, 1.06, -0.36), POLSTER_ROT, 4.0, dreh=(-16, 0, 0), boden=False)
    K(m, 0.4, 0.8, 0.03, 0, 1.05, -0.43, STAHL_DUNKEL, 0.008, dreh=(-16, 0, 0))
    m.polster((0.26, 0.1, 0.18), G(0, 1.58, -0.5), POLSTER_ROT, 3.5, dreh=(-16, 0, 0), boden=False)
    m.ring(0.125, 0.012, G(0, 1.6, -0.42), STAHL_HELL, 18, 6)
    for s in (-1, 1):
        m.zylinder(0.012, 0.05, G(s * 0.125, 1.6, -0.42), MESSING, 6, RECHTS if s > 0 else (0, -90, 0))
        K(m, 0.04, 0.22, 0.04, s * 0.36, 0.52, 0.12, STAHL, 0.006, boden=True)
        K(m, 0.04, 0.22, 0.04, s * 0.36, 0.52, -0.12, STAHL, 0.006, boden=True)
        K(m, 0.1, 0.05, 0.52, s * 0.36, 0.74, 0.05, HOLZ_DUNKEL, 0.012, boden=True)
        K(m, 0.115, 0.07, 0.055, s * 0.36, 0.735, 0.2, GURT, 0.006, boden=True)
        K(m, 0.035, 0.02, 0.04, s * 0.36, 0.805, 0.2, MESSING, 0.004, boden=True)
        m.rohr([G(s * 0.2, 0.5, 0.33), G(s * 0.2, 0.26, 0.62)], 0.016, STAHL, 6)
    K(m, 0.56, 0.055, 0.02, 0, 1.2, -0.325, GURT, 0.004, dreh=(-16, 0, 0))
    K(m, 0.06, 0.05, 0.03, 0, 1.2, -0.31, MESSING, 0.004, dreh=(-16, 0, 0))
    K(m, 0.44, 0.03, 0.3, 0, 0.26, 0.68, STAHL, 0.006, dreh=(-28, 0, 0))
    # Arm mit Nadelkopf
    m.zylinder(0.16, 0.03, G(-0.72, 0, -0.5), STAHL_DUNKEL, 14)
    m.zylinder(0.05, 2.3, G(-0.72, 0, -0.5), STAHL, 12)
    m.kugel(0.07, G(-0.72, 2.3, -0.5), STAHL_DUNKEL, 10)
    m.rohr([G(-0.72, 2.3, -0.5), G(-0.3, 2.46, -0.36), G(0, 2.32, -0.22)], 0.035, STAHL, 10, glatt=2)
    m.kugel(0.06, G(0, 2.32, -0.22), STAHL_DUNKEL, 10)
    m.rohr([G(0, 2.32, -0.22), G(0, 1.98, -0.25)], 0.028, STAHL, 8)
    m.zylinder(0.09, 0.15, G(0, 1.84, -0.25), STAHL_DUNKEL, 12, fase=0.012)
    m.ring(0.1, 0.012, G(0, 1.86, -0.25), L_STUHL, 16, 6)
    for dx, dz in ((0.0, 0.035), (-0.03, -0.02), (0.03, -0.02)):
        m.zylinder(0.005, 0.17, G(dx, 1.67, -0.25 + dz), CHROM, 6, fase=0.0)
    m.rohr([G(-0.72, 2.0, -0.5), G(-0.5, 2.2, -0.4), G(-0.1, 2.05, -0.3), G(0, 1.96, -0.25)], 0.012, GUMMI, 6, glatt=3)
    # Reflektorlampe
    m.zylinder(0.14, 0.03, G(0.78, 0, -0.45), STAHL_DUNKEL, 14)
    m.zylinder(0.035, 2.0, G(0.78, 0, -0.45), STAHL, 10)
    m.rohr([G(0.78, 2.0, -0.45), G(0.7, 2.25, -0.2), G(0.45, 2.2, 0.1)], 0.02, STAHL, 8, glatt=3)
    m.zylinder(0.21, 0.13, G(0.45, 2.06, 0.1), STAHL_HELL, 16, radius_oben=0.07)
    m.zylinder(0.17, 0.015, G(0.45, 2.05, 0.1), L_STUHL, 14, fase=0.0)
    # Tablett mit Implantaten
    m.zylinder(0.15, 0.025, G(0.78, 0, 0.4), STAHL_DUNKEL, 14)
    m.zylinder(0.018, 0.95, G(0.78, 0, 0.4), CHROM, 8)
    K(m, 0.46, 0.022, 0.3, 0.78, 0.95, 0.4, STAHL_HELL, 0.008, boden=True)
    K(m, 0.24, 0.05, 0.08, 0.7, 0.972, 0.46, STAHL_DUNKEL, 0.006, boden=True)
    for i in range(3):
        m.zylinder(0.022, 0.1, G(0.62 + i * 0.08, 0.99, 0.46), L_IMPLANTAT, 8, fase=0.006)
        m.zylinder(0.024, 0.015, G(0.62 + i * 0.08, 1.09, 0.46), MESSING, 8, fase=0.003)
    for i in range(4):
        K(m, 0.012, 0.008, 0.2, 0.88 + i * 0.03, 0.972, 0.38, CHROM, 0.002, boden=True)
    # Tropf und Pumpe
    m.zylinder(0.14, 0.025, G(-0.8, 0, 0.3), STAHL_DUNKEL, 14)
    m.zylinder(0.014, 2.0, G(-0.8, 0, 0.3), CHROM, 8)
    m.rohr([G(-0.92, 1.98, 0.3), G(-0.68, 1.98, 0.3)], 0.008, CHROM, 6)
    m.polster((0.13, 0.05, 0.22), G(-0.68, 1.72, 0.3), L_IMPLANTAT, 3.0)
    m.rohr([G(-0.68, 1.72, 0.3), G(-0.66, 1.2, 0.28), G(-0.42, 0.85, 0.2)], 0.006, GLAS, 5, glatt=3)
    K(m, 0.46, 0.9, 0.4, -1.3, 0, -0.3, LACK_CREME, 0.02, boden=True)
    K(m, 0.48, 0.05, 0.42, -1.3, 0.9, -0.3, STAHL_DUNKEL, 0.01, boden=True)
    _uhr(m, -1.38, 0.68, -0.1)
    _uhr(m, -1.2, 0.68, -0.1)
    for i in range(4):
        K(m, 0.3, 0.018, 0.012, -1.3, 0.2 + i * 0.05, -0.098, SCHWARZ, 0.0)
    m.rohr([G(-1.1, 0.5, -0.3), G(-0.95, 0.3, -0.4), G(-0.78, 0.12, -0.5)], 0.02, GUMMI, 8, glatt=3)
    m.zylinder(0.12, 0.01, G(0.25, 0, 0.75), GITTER, 12, fase=0.0)
    m.fertig(verdeckung=0.75, boden=True, weite=0.5, strahlen=24)


# --- Kopfgeld-Tafel, Tor-Uhr, Tresortür ------------------------------------------------------------------------------

@modell
def boerse_kopfgeld():
    """Kopfgeld-Tafel für die Wand: Bohlenwand unter einem Blechdach, Kopfbrett (Mitte y = 2,14; z = 0,07), drei
    Steckbriefe (Mitten x = −0,78 / 0 / 0,78; y = 1,38; 0,58 × 0,8), Bord mit Kladde und zwei Helmen, Lampe am
    Schwanenhals. Rücken bei z = 0, 2,6 m breit."""
    m = Modell("boerse_kopfgeld")
    for i in range(5):
        K(m, 0.5, 1.75, 0.04, -1.04 + i * 0.52, 0.55, 0.02, HOLZ if i % 2 else HOLZ_KISTE, 0.008, boden=True)
    for y in (0.6, 2.24):
        K(m, 2.7, 0.08, 0.06, 0, y, 0.05, HOLZ_DUNKEL, 0.008)
    K(m, 2.2, 0.27, 0.03, 0, 2.14, 0.055, HOLZ_DUNKEL, 0.008)
    K(m, 2.95, 0.03, 0.5, 0, 2.44, 0.22, ROST, 0.004, dreh=(-14, 0, 0))
    for i in range(12):
        K(m, 0.05, 0.04, 0.5, -1.38 + i * 0.251, 2.455, 0.22, WAGEN_ALT, 0.012, dreh=(-14, 0, 0))
    for i, x in enumerate((-0.78, 0.0, 0.78)):
        kipp = (2.5, -1.5, 3.0)[i]
        K(m, 0.58, 0.8, 0.006, x, 1.38, 0.045, PAPIER, 0.0, dreh=(0, kipp, 0))
        K(m, 0.42, 0.36, 0.004, x, 1.53, 0.05, SCHIEFER, 0.0, dreh=(0, kipp, 0))
        m.zylinder(0.012, 0.02, G(x, 1.75, 0.045), STAHL_HELL, 6, VORN, 0.002)
    # ein Messer steckt im mittleren Steckbrief
    K(m, 0.025, 0.004, 0.16, 0.12, 1.2, 0.12, CHROM, 0.001, dreh=(20, 0, 0))
    K(m, 0.03, 0.03, 0.1, 0.12, 1.245, 0.24, HOLZ_DUNKEL, 0.008, dreh=(20, 0, 0))
    K(m, 2.6, 0.04, 0.22, 0, 0.6, 0.13, HOLZ, 0.008, boden=True)
    K(m, 0.3, 0.05, 0.2, -0.3, 0.64, 0.13, LEDER, 0.008, boden=True)
    K(m, 0.28, 0.012, 0.18, -0.3, 0.69, 0.13, PAPIER, 0.002, boden=True)
    for x, s in ((0.6, LACK_GELB), (0.95, LACK_WEISS)):
        m.drehteil([(0.13, 0.0), (0.13, 0.05), (0.1, 0.12), (0.0, 0.15)], G(x, 0.64, 0.13), s, 14)
        m.zylinder(0.15, 0.012, G(x, 0.64, 0.13), s, 14, fase=0.003)
    m.rohr([G(0, 2.5, 0.1), G(0, 2.75, 0.3), G(0, 2.62, 0.55)], 0.014, STAHL, 6, glatt=3)
    m.zylinder(0.15, 0.1, G(0, 2.5, 0.55), LACK_GRUEN, 14, radius_oben=0.04)
    m.kugel(0.04, G(0, 2.49, 0.55), L_BUDE, 8)
    m.fertig(verdeckung=0.75, boden=False, wand=0.0, weite=0.4, strahlen=24)


@modell
def boerse_toruhr():
    """Tor-Uhr: runde Uhr (Radius 0,75) am Wandträger, links und rechts eine Warnlampe, darüber das Schildfeld
    (Mitte y = 0,98; z = 0,065). Ursprung in der Mitte des Zifferblatts an der Wand; der Zeiger ist ein eigenes Teil
    (z = 0,25)."""
    m = Modell("boerse_toruhr")
    K(m, 2.5, 0.16, 0.1, 0, 0, 0.05, STAHL_DUNKEL, 0.012)
    m.zylinder(0.75, 0.22, G(0, 0, 0), STAHL_DUNKEL, 36, VORN, 0.02)
    m.zylinder(0.66, 0.012, G(0, 0, 0.216), ZIFFER, 36, VORN, 0.0)
    m.ring(0.7, 0.05, G(0, 0, 0.21), MESSING, 44, 8, (90, 0, 0))
    for i in range(48):
        w = math.radians(i * 7.5)
        gross = i % 12 == 0
        mittel = i % 4 == 0
        h = 0.16 if gross else (0.09 if mittel else 0.04)
        r = 0.64 - h / 2
        m.kasten((0.03 if gross else 0.014, 0.006, h), (r * math.sin(w), -0.231, r * math.cos(w)),
                 LACK_ROT if i > 36 else SCHWARZ, 0.0, (0, math.degrees(w), 0))
    m.zylinder(0.05, 0.05, G(0, 0, 0.225), MESSING, 12, VORN, 0.01)
    for s in (-1, 1):
        m.zylinder(0.1, 0.1, G(s * 1.05, 0, 0.1), STAHL_DUNKEL, 14, VORN, 0.012)
        m.kugel(0.085, G(s * 1.05, 0, 0.21), L_WARN, 12)
        for k in range(3):
            m.ring(0.095, 0.006, G(s * 1.05, 0, 0.22 + k * 0.03), STAHL, 14, 4, (90, 0, 0))
    K(m, 1.3, 0.24, 0.05, 0, 0.98, 0.04, SCHWARZ, 0.006)
    K(m, 1.36, 0.3, 0.03, 0, 0.98, 0.02, STAHL, 0.008)
    for s in (-1, 1):
        K(m, 0.05, 0.3, 0.05, s * 0.4, 0.82, 0.04, STAHL_DUNKEL, 0.006)
    m.fertig(verdeckung=0.6, boden=False, wand=0.0, weite=0.4, strahlen=20)


@modell
def boerse_toruhr_zeiger():
    """Zeiger der Tor-Uhr: Ursprung in der Achse, zeigt nach oben, dreht um z."""
    m = Modell("boerse_toruhr_zeiger")
    K(m, 0.04, 0.66, 0.008, 0, 0.25, 0, LACK_ROT, 0.002)
    K(m, 0.09, 0.09, 0.008, 0, -0.12, 0, LACK_ROT, 0.02)
    m.zylinder(0.03, 0.02, G(0, 0, 0), MESSING, 10, VORN, 0.004)
    m.fertig(verdeckung=0.2, boden=False, strahlen=8)


@modell
def boerse_tresortuer():
    """Tresortür zum Pokerraum: Stahlrahmen 2,7 × 2,8 m, runde Tür mit Riegelkranz, Messing-Handrad, Zahlenschloss,
    zwei Scharnieren und der Lampe darüber. Rücken bei z = 0, Blick nach +z."""
    m = Modell("boerse_tresortuer")
    K(m, 2.7, 2.8, 0.14, 0, 0, 0.07, STAHL_DUNKEL, 0.02, boden=True)
    for x in (-1.2, 1.2):
        for i in range(7):
            _niete(m, x, 0.25 + i * 0.38, 0.142, 0.02)
    m.zylinder(1.15, 0.22, G(0, 1.35, 0.14), STAHL, 44, VORN, 0.03)
    m.zylinder(0.98, 0.05, G(0, 1.35, 0.36), STAHL_HELL, 44, VORN, 0.012)
    m.ring(0.8, 0.03, G(0, 1.35, 0.41), STAHL_DUNKEL, 44, 8, (90, 0, 0))
    for i in range(12):
        w = math.radians(i * 30)
        m.zylinder(0.055, 0.07, G(1.06 * math.cos(w), 1.35 + 1.06 * math.sin(w), 0.36), STAHL_DUNKEL, 10, VORN, 0.01)
    for s in (-1, 1):
        K(m, 0.46, 0.09, 0.05, s * 0.52, 1.35, 0.435, STAHL_DUNKEL, 0.012)
        K(m, 0.09, 0.46, 0.05, 0, 1.35 + s * 0.52, 0.435, STAHL_DUNKEL, 0.012)
    m.zylinder(0.08, 0.2, G(0, 1.35, 0.4), MESSING, 14, VORN, 0.012)
    m.ring(0.36, 0.026, G(0, 1.35, 0.57), MESSING, 32, 8, (90, 0, 0))
    for i in range(5):
        w = math.radians(i * 72 + 18)
        m.rohr([G(0, 1.35, 0.57), G(0.36 * math.cos(w), 1.35 + 0.36 * math.sin(w), 0.57)], 0.016, MESSING, 6)
    m.zylinder(0.11, 0.05, G(0.62, 1.82, 0.41), MESSING, 18, VORN, 0.01)
    m.zylinder(0.085, 0.01, G(0.62, 1.82, 0.46), ZIFFER, 18, VORN, 0.0)
    m.zylinder(0.03, 0.03, G(0.62, 1.82, 0.465), STAHL_DUNKEL, 10, VORN, 0.004)
    for y in (0.75, 1.95):
        K(m, 0.22, 0.34, 0.22, -1.2, y, 0.25, STAHL_DUNKEL, 0.02)
        m.zylinder(0.05, 0.4, G(-1.2, y - 0.2, 0.36), STAHL_HELL, 10)
    K(m, 0.44, 0.17, 0.012, 0, 0.72, 0.415, MESSING, 0.004)
    K(m, 0.5, 0.16, 0.16, 0, 2.86, 0.1, STAHL_DUNKEL, 0.012)
    K(m, 0.36, 0.09, 0.03, 0, 2.86, 0.19, L_WARN, 0.006)
    m.fertig(verdeckung=0.7, boden=True, wand=0.0, weite=0.5, strahlen=20)
