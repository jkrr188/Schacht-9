"""Requisiten der unteren Etage: Schachthalle, Lager, Labor, Reaktor, Generator, Kantine, Rüstkammer, Anzugraum."""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

LACK_TURM = Stoff("lack-turm", (0.36, 0.2, 0.12), 0.55, 0.55)
NIETE = Stoff("stahl-niete", (0.3, 0.18, 0.11), 0.5, 0.6)
BETON = Stoff("beton", (0.34, 0.34, 0.32), 0.9)


# --- Lager -----------------------------------------------------------------------------------------------------------

def _rahmen(m: Modell, y: float, hoehe: float = 5.2, tief: float = 1.1) -> None:
    """Stützrahmen eines Hochregals: zwei gelochte Stützen, Querriegel und Diagonalen in der Rahmenebene, Fußplatten."""
    for x in (-tief / 2 + 0.05, tief / 2 - 0.05):
        m.kasten((0.09, 0.07, hoehe), (x, y, 0.0), LACK_BLAU, fase=0.006, boden=True)
        m.kasten((0.16, 0.14, 0.012), (x, y, 0.0), STAHL, fase=0.003, boden=True)
        for i in range(int((hoehe - 0.3) / 0.12)):
            m.kasten((0.014, 0.074, 0.035), (x - math.copysign(0.025, x), y, 0.22 + i * 0.12), SCHWARZ, fase=0.0)
    z = 0.25
    stufe = 0.95
    links = True
    while z + stufe < hoehe - 0.1:
        a, b = (-tief / 2 + 0.09, tief / 2 - 0.09) if links else (tief / 2 - 0.09, -tief / 2 + 0.09)
        m.rohr([(a, y, z), (b, y, z + stufe)], 0.016, LACK_BLAU, 6)
        m.rohr([(-tief / 2 + 0.09, y, z), (tief / 2 - 0.09, y, z)], 0.016, LACK_BLAU, 6)
        z += stufe
        links = not links
    m.rohr([(-tief / 2 + 0.09, y, hoehe - 0.15), (tief / 2 - 0.09, y, hoehe - 0.15)], 0.016, LACK_BLAU, 6)


@modell
def hochregal_feld():
    """Ein Feld eines Hochregals (5,2 m): Stützrahmen am Anfang (y = −1,35), Stufentraversen in 0,15 · 1,6 · 3,05 · 4,5 m,
    Gitterböden, Kopfriegel. 1,1 × 2,7 m; mehrere Felder hintereinander, am Ende ein hochregal_rahmen."""
    m = Modell("hochregal_feld")
    lang = 2.7
    _rahmen(m, -lang / 2)
    for z in (0.15, 1.6, 3.05, 4.5):
        for x in (-0.52, 0.52):
            m.kasten((0.05, lang - 0.08, 0.12), (x, 0, z - 0.12), LACK_ORANGE, fase=0.008, boden=True)
            m.kasten((0.03, lang - 0.08, 0.02), (x * 0.95, 0, z - 0.02), LACK_ORANGE, fase=0.004, boden=True)
            for y in (-lang / 2 + 0.06, lang / 2 - 0.06):
                m.kasten((0.06, 0.06, 0.16), (x, y, z - 0.14), STAHL, fase=0.006, boden=True)
        m.kasten((1.0, lang - 0.1, 0.025), (0, 0, z - 0.025), GITTER, fase=0.0, boden=True)
        for y in (-0.9, 0.0, 0.9):
            m.kasten((1.0, 0.03, 0.035), (0, y, z - 0.06), STAHL, fase=0.004, boden=True)
    m.kasten((0.06, lang, 0.08), (-0.5, 0, 5.08), LACK_BLAU, fase=0.006, boden=True)
    m.kasten((0.06, lang, 0.08), (0.5, 0, 5.08), LACK_BLAU, fase=0.006, boden=True)
    m.kasten((0.12, 0.004, 0.4), (-0.555, -lang / 2 + 0.25, 4.6), Stoff("farbe-traglast", (0.85, 0.75, 0.25), 0.7), fase=0.0, boden=True)
    m.fertig(verdeckung=0.55, strahlen=24, weite=0.6)


@modell
def hochregal_rahmen():
    """Stützrahmen für das Ende eines Hochregals (siehe hochregal_feld)."""
    m = Modell("hochregal_rahmen")
    _rahmen(m, 0.0)
    m.fertig(verdeckung=0.5, strahlen=24)


@modell
def container():
    """Seecontainer (20 Fuß) mit Sicken, Eckbeschlägen, Flügeltüren und Verriegelungsstangen. 6,06 × 2,44 × 2,59 m
    (längs x). Lack umfärbbar („lack-container“)."""
    m = Modell("container")
    lack = Stoff("lack-container", (0.5, 0.11, 0.07), 0.55, 0.45, eigen=True)
    L, B, H = 6.06, 2.44, 2.59
    m.kasten((L - 0.2, B - 0.12, H - 0.2), (0, 0, 0.1), lack, fase=0.01, boden=True)
    n = 26
    for i in range(n):
        x = -L / 2 + 0.25 + i * (L - 0.5) / (n - 1)
        for y in (-B / 2 + 0.035, B / 2 - 0.035):
            m.kasten((0.11, 0.05, H - 0.32), (x, y, 0.16), lack, fase=0.02, boden=True)
    for z in (0.0, H - 0.16):
        for y in (-B / 2 + 0.06, B / 2 - 0.06):
            m.kasten((L - 0.1, 0.12, 0.16), (0, y, z), lack, fase=0.01, boden=True)
    for x in (-L / 2 + 0.09, L / 2 - 0.09):
        for y in (-B / 2 + 0.09, B / 2 - 0.09):
            m.kasten((0.18, 0.18, H), (x, y, 0.0), lack, fase=0.01, boden=True)
            for z in (0.0, H - 0.12):
                m.kasten((0.2, 0.2, 0.12), (x, y, z), STAHL_DUNKEL, fase=0.012, boden=True)
    # Türen am +x-Ende
    for y in (-B / 4, B / 4):
        m.kasten((0.04, B / 2 - 0.12, H - 0.36), (L / 2 - 0.03, y, 0.18), lack, fase=0.008, boden=True)
        for k in range(4):
            m.kasten((0.03, 0.08, H - 0.5), (L / 2 - 0.0, y - 0.38 + k * 0.25, 0.25), lack, fase=0.012, boden=True)
        for dy in (-0.32, 0.32):
            m.rohr([(L / 2 + 0.04, y + dy * 0.5, 0.12), (L / 2 + 0.04, y + dy * 0.5, H - 0.1)], 0.018, STAHL, 8)
            m.kasten((0.06, 0.08, 0.06), (L / 2 + 0.03, y + dy * 0.5, 1.1), STAHL, fase=0.01)
    m.kasten((0.004, 0.9, 0.3), (-L / 2 - 0.002, 0, H - 0.6), Stoff("farbe-schablone-hell", (0.75, 0.72, 0.6), 0.9), fase=0.0)
    m.fertig(verdeckung=0.5, strahlen=24, weite=0.8)


@modell
def laufkatze():
    """Laufkatze des Brückenkrans: gelber Rahmen auf vier Rädern, Seiltrommel mit Motor, Unterflasche mit Haken.
    Mitte des Rahmens im Ursprung, Fahrschienen längs x bei y = ±0,9."""
    m = Modell("laufkatze")
    m.kasten((2.4, 2.2, 0.28), (0, 0, -0.14), LACK_GELB, fase=0.02, boden=True)
    for x in (-1.1, 1.1):
        m.kasten((0.2, 2.3, 0.4), (x, 0, -0.2), LACK_GELB, fase=0.02, boden=True)
        for y in (-0.9, 0.9):
            m.zylinder(0.15, 0.08, (x, y + 0.0, 0.15), STAHL_DUNKEL, 18, dreh=(90, 0, 0))
    m.zylinder(0.34, 1.5, (-0.75, 0.0, 0.35), STAHL, 24, dreh=(0, 90, 0), fase=0.02)
    for i in range(10):
        m.ring(0.345, 0.012, (-0.68 + i * 0.13, 0.0, 0.35), STAHL_DUNKEL, 24, 5, dreh=(0, 90, 0))
    m.kasten((0.6, 0.5, 0.5), (0.55, 0.2, 0.14), LACK_GELB, fase=0.03, boden=True)
    m.zylinder(0.22, 0.5, (0.85, 0.2, 0.39), STAHL_DUNKEL, 20, dreh=(0, 90, 0), fase=0.02)
    for i in range(6):
        m.kasten((0.5, 0.012, 0.05), (1.1, 0.2, 0.26 + i * 0.05), STAHL_DUNKEL, fase=0.0)
    m.kasten((0.4, 0.25, 0.3), (0.55, -0.6, 0.14), STAHL_DUNKEL, fase=0.02, boden=True)
    m.kasten((2.2, 0.01, 0.16), (0, -1.155, -0.04), WARN, fase=0.0)
    m.fertig(verdeckung=0.5, boden=False, strahlen=24)


# --- Schachthalle ----------------------------------------------------------------------------------------------------

def _gitterstuetze(m: Modell, x0: float, y0: float, hoehe: float, b: float = 0.62) -> None:
    """Genietete Gitterstütze: vier Winkel an den Ecken, Zickzack-Bindebleche auf allen Seiten, Fußplatte, Sockel."""
    h2 = b / 2
    m.kasten((1.0, 1.0, 0.32), (x0, y0, 0.0), BETON, fase=0.02, boden=True)
    m.kasten((0.86, 0.86, 0.03), (x0, y0, 0.32), STAHL_DUNKEL, fase=0.006, boden=True)
    for dx in (-0.34, 0.34):
        for dy in (-0.34, 0.34):
            m.zylinder(0.025, 0.06, (x0 + dx, y0 + dy, 0.35), STAHL_DUNKEL, 6)
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = x0 + sx * (h2 - 0.04), y0 + sy * (h2 - 0.04)
            m.kasten((0.1, 0.012, hoehe - 0.35), (cx, y0 + sy * (h2 - 0.006), 0.35), LACK_TURM, fase=0.003, boden=True)
            m.kasten((0.012, 0.1, hoehe - 0.35), (x0 + sx * (h2 - 0.006), cy, 0.35), LACK_TURM, fase=0.003, boden=True)
    # Bindebleche: Zickzack auf jeder Seite
    stufe = 0.55
    for seite in range(4):
        z = 0.5
        hoch = True
        while z + stufe < hoehe - 0.2:
            u0, u1 = (-h2 + 0.06, h2 - 0.06) if hoch else (h2 - 0.06, -h2 + 0.06)
            if seite == 0:
                a, e = (x0 + u0, y0 - h2), (x0 + u1, y0 - h2)
            elif seite == 1:
                a, e = (x0 + u0, y0 + h2), (x0 + u1, y0 + h2)
            elif seite == 2:
                a, e = (x0 - h2, y0 + u0), (x0 - h2, y0 + u1)
            else:
                a, e = (x0 + h2, y0 + u0), (x0 + h2, y0 + u1)
            lx, ly = e[0] - a[0], e[1] - a[1]
            laenge = math.sqrt(lx * lx + ly * ly + stufe * stufe)
            mx, my = (a[0] + e[0]) / 2, (a[1] + e[1]) / 2
            neig = math.degrees(math.atan2(stufe, math.sqrt(lx * lx + ly * ly)))
            gier = math.degrees(math.atan2(ly, lx))
            m.kasten((laenge, 0.012, 0.07), (mx, my, z + stufe / 2), LACK_TURM, fase=0.002, dreh=(0, -neig, gier))
            m.zylinder(0.012, 0.012, (a[0], a[1], z), NIETE, 6, dreh=(90 if seite < 2 else 0, 0 if seite < 2 else 90, 0), fase=0.0)
            z += stufe
            hoch = not hoch
        # Querbleche alle 2 m
    for z in (0.4, hoehe - 0.15):
        m.kasten((b + 0.04, b + 0.04, 0.03), (x0, y0, z), LACK_TURM, fase=0.004, boden=True)
    # Warnanstrich unten
    m.kasten((b + 0.03, b + 0.03, 1.2), (x0, y0, 0.36), WARN, fase=0.004, boden=True)


def _fachwerktraeger(m: Modell, a, e, z: float, hoch: float = 0.62) -> None:
    """Fachwerkträger von a nach e (Punkte in xy) in Höhe z (Unterkante): Gurte, Pfosten, Diagonalen, Knotenbleche."""
    ax, ay = a
    ex, ey = e
    lx, ly = ex - ax, ey - ay
    laenge = math.hypot(lx, ly)
    ux, uy = lx / laenge, ly / laenge
    gier = math.degrees(math.atan2(ly, lx))
    for zz in (z, z + hoch - 0.08):
        m.kasten((laenge, 0.22, 0.08), ((ax + ex) / 2, (ay + ey) / 2, zz), LACK_TURM, fase=0.006, dreh=(0, 0, gier), boden=True)
        m.kasten((laenge, 0.02, 0.16), ((ax + ex) / 2, (ay + ey) / 2, zz + (0.08 if zz == z else -0.16)), LACK_TURM, fase=0.003, dreh=(0, 0, gier), boden=True)
    felder = max(2, int(round(laenge / 0.75)))
    for i in range(felder + 1):
        t = i / felder
        px, py = ax + lx * t, ay + ly * t
        m.kasten((0.06, 0.16, hoch - 0.16), (px, py, z + 0.08), LACK_TURM, fase=0.004, dreh=(0, 0, gier), boden=True)
        if i < felder:
            t2 = (i + 1) / felder
            qx, qy = ax + lx * t2, ay + ly * t2
            mz = z + hoch / 2
            d = math.hypot(qx - px, qy - py)
            neig = math.degrees(math.atan2(hoch - 0.16, d)) * (1 if i % 2 == 0 else -1)
            m.kasten((math.hypot(d, hoch - 0.16), 0.1, 0.03), ((px + qx) / 2, (py + qy) / 2, mz), LACK_TURM, fase=0.003,
                     dreh=(0, -neig, gier))
        for k in range(3):
            for zz in (z + 0.04, z + hoch - 0.04):
                m.zylinder(0.014, 0.012, (px + ux * (k - 1) * 0.1, py + uy * (k - 1) * 0.1 - 0.115, zz), NIETE, 6, dreh=(90, 0, 0), fase=0.0)


@modell
def foerderturm():
    """Fördergerüst in der Schachthalle (8 m): vier genietete Gitterstützen um den Schacht (±3,3 m), Fachwerkriegel
    in 5,3 m, Kreuzverband darüber bis unter die Decke, Kopfbänder. Ursprung = Schachtmitte am Boden."""
    m = Modell("foerderturm")
    a = 3.3
    h = 8.0
    for sx in (-1, 1):
        for sy in (-1, 1):
            _gitterstuetze(m, sx * a, sy * a, h)
    for s in (-1, 1):
        _fachwerktraeger(m, (-a + 0.32, s * a), (a - 0.32, s * a), 5.3)
        _fachwerktraeger(m, (s * a, -a + 0.32), (s * a, a - 0.32), 5.3)
        # Kreuzverband über den Riegeln und Kopfbänder in den Ecken
        for quer in (False, True):
            if quer:
                p0, p1 = (s * a, -a + 0.35), (s * a, a - 0.35)
            else:
                p0, p1 = (-a + 0.35, s * a), (a - 0.35, s * a)
            m.rohr([(p0[0], p0[1], 6.0), (p1[0], p1[1], 7.85)], 0.04, LACK_TURM, 8)
            m.rohr([(p1[0], p1[1], 6.0), (p0[0], p0[1], 7.85)], 0.04, LACK_TURM, 8)
            for q, r in ((p0, p1), (p1, p0)):
                dx, dy = (r[0] - q[0]) * 0.18, (r[1] - q[1]) * 0.18
                m.kasten((0.08, 0.08, 0.08), (q[0], q[1], 4.2), LACK_TURM, fase=0.005)
                m.rohr([(q[0], q[1], 4.2), (q[0] + dx, q[1] + dy, 5.3)], 0.035, LACK_TURM, 8)
    m.fertig(verdeckung=0.45, strahlen=20, weite=0.6)


# --- Generatorraum ---------------------------------------------------------------------------------------------------

@modell
def aggregat():
    """Dieselaggregat auf Betonsockel (längs y in Blender = z in Godot, Motor im Norden bei −z): Motorblock mit sechs
    Zylinderköpfen, Ventildeckeln, Krümmer, Lader und Auspuffstutzen, Generatortrommel mit Kühlrippen und Klemmkasten,
    Schaltkasten mit Warnlampen („leucht-aggregat“). Das Schwungrad (schwungrad) setzt Godot extra. 3,2 × 8,2 m."""
    m = Modell("aggregat")
    gruen = Stoff("lack-aggregat", (0.22, 0.34, 0.27), 0.55, 0.35)
    dunkel = Stoff("stahl-aggregat", (0.14, 0.14, 0.15), 0.6, 0.6)
    m.kasten((3.2, 8.2, 0.4), (0, 0, 0.0), BETON, fase=0.03, boden=True)
    m.kasten((3.24, 8.24, 0.02), (0, 0, 0.4), WARN, fase=0.0, boden=True)
    for y in (-2.05, 2.05):   # Rahmen mit Grube fürs Schwungrad
        m.kasten((2.4, 3.3, 0.2), (0, y, 0.42), STAHL_DUNKEL, fase=0.02, boden=True)
    m.zylinder(0.1, 1.4, (0, 0.5, 1.75), STAHL, 16, dreh=(90, 0, 0))
    # Motorblock (Godot −z = Blender +y)
    m.kasten((1.7, 3.3, 1.5), (0, 2.1, 0.62), gruen, fase=0.05, boden=True, segmente=3)
    m.kasten((1.9, 3.4, 0.25), (0, 2.1, 0.62), gruen, fase=0.04, boden=True)
    m.kasten((1.3, 3.3, 0.25), (0, 2.1, 2.12), gruen, fase=0.04, boden=True)
    for i in range(6):
        y = 3.5 - i * 0.56
        m.kasten((1.1, 0.46, 0.22), (0, y, 2.36), dunkel, fase=0.04, boden=True, segmente=3)
        m.kasten((0.9, 0.38, 0.1), (0, y, 2.58), gruen, fase=0.035, boden=True, segmente=3)
        for sx in (-0.38, 0.38):
            m.zylinder(0.03, 0.05, (sx, y + 0.16, 2.58), STAHL, 8)
        # Krümmer zur Seite
        m.rohr([(0.55, y, 2.2), (0.85, y, 2.15), (1.0, y, 1.95)], 0.07, Stoff("stahl-krümmer", (0.3, 0.2, 0.15), 0.7, 0.6), 10, glatt=2)
    m.rohr([(1.0, 3.6, 1.95), (1.0, 0.6, 1.95)], 0.12, Stoff("stahl-krümmer", (0.3, 0.2, 0.15), 0.7, 0.6), 14)
    m.rohr([(1.0, 3.6, 1.95), (1.0, 3.9, 2.2), (0.6, 3.95, 2.7), (0.0, 3.2, 2.7)], 0.16, Stoff("stahl-krümmer", (0.3, 0.2, 0.15), 0.7, 0.6), 14, glatt=3)
    m.zylinder(0.3, 0.5, (0, 3.2, 2.6), dunkel, 20, fase=0.03)
    m.zylinder(0.28, 1.4, (0, 3.2, 2.9), STAHL, 20, fase=0.0)
    m.ring(0.3, 0.025, (0, 3.2, 3.5), dunkel, 24, 6)
    m.zylinder(0.32, 0.12, (0, 3.2, 4.25), dunkel, 20)
    # Lader und Luftfilter auf der anderen Seite
    m.drehteil([(0.0, 0.0), (0.28, 0.0), (0.3, 0.1), (0.3, 0.5), (0.25, 0.6), (0.0, 0.6)], (-1.05, 3.0, 1.3), gruen, 20, dreh=(0, 90, 0))
    m.zylinder(0.32, 0.7, (-1.3, 1.6, 1.6), STAHL_DUNKEL, 20, dreh=(90, 0, 0), fase=0.03)
    for i in range(8):
        m.ring(0.325, 0.012, (-1.3, 1.62 - i * 0.08, 1.6), GUMMI, 22, 5, dreh=(90, 0, 0))
    # Kurbelgehäuse zum Schwungrad
    m.drehteil([(0.0, 0.0), (0.7, 0.0), (0.8, 0.15), (0.8, 0.3), (0.0, 0.3)], (0, 0.45, 1.75), gruen, 24, dreh=(90, 0, 0))
    # Generator (Godot +z = Blender −y)
    m.zylinder(1.25, 2.8, (0, -0.9, 1.75), Stoff("stahl-trommel", (0.3, 0.31, 0.32), 0.5, 0.8), 32, dreh=(90, 0, 0), fase=0.04)
    for y in (-0.92, -3.62):
        m.zylinder(1.33, 0.14, (0, y + 0.07, 1.75), dunkel, 32, dreh=(90, 0, 0), fase=0.02)
    for i in range(14):
        m.ring(1.27, 0.025, (0, -1.15 - i * 0.17, 1.75), dunkel, 32, 5, dreh=(90, 0, 0))
    m.kasten((2.0, 2.6, 0.6), (0, -2.3, 0.62), dunkel, fase=0.03, boden=True)
    m.kasten((0.8, 1.0, 0.5), (0, -2.3, 2.95), gruen, fase=0.03, boden=True)
    m.kasten((0.12, 0.5, 0.36), (0.46, -2.3, 3.0), STAHL_DUNKEL, fase=0.01, boden=True)
    for i in range(3):
        m.rohr([(0.2 - i * 0.2, -2.1, 3.45), (0.2 - i * 0.2, -1.6, 3.6), (0.2 - i * 0.2, -0.9, 3.0)], 0.035, GUMMI, 8, glatt=3)
    m.drehteil([(0.0, 0.0), (0.3, 0.0), (0.25, 0.2), (0.0, 0.2)], (0, -3.7, 1.75), dunkel, 20, dreh=(90, 0, 0))
    # Schaltkasten mit Lampen an der Motorseite
    for sx in (-1, 1):
        m.kasten((0.06, 0.5, 0.4), (sx * 0.9, 1.2, 1.8), STAHL_DUNKEL, fase=0.01, boden=True)
        m.kasten((0.04, 0.12, 0.12), (sx * 0.95, 1.2, 2.0), Stoff("leucht-aggregat", (1.0, 0.5, 0.1), 0.3, 0.0, 3.0), fase=0.005)
        m.kasten((0.01, 0.3, 0.12), (sx * 0.935, 1.2, 1.88), PAPIER, fase=0.0)
    m.fertig(verdeckung=0.5, strahlen=20, weite=0.8)


@modell
def schwungrad():
    """Schwungrad des Aggregats: Kranz mit Wulst, sechs geschwungene Speichen, Nabe mit Keil. Achse = Blender y."""
    m = Modell("schwungrad")
    rot = Stoff("lack-schwungrad", (0.36, 0.1, 0.07), 0.5, 0.6)
    dunkel = Stoff("stahl-aggregat", (0.14, 0.14, 0.15), 0.6, 0.6)
    profil = [(1.3, -0.13), (1.55, -0.13), (1.57, -0.1), (1.57, 0.1), (1.55, 0.13), (1.3, 0.13), (1.28, 0.08), (1.28, -0.08), (1.3, -0.13)]
    m.drehteil(profil, (0, 0, 0), rot, 48, dreh=(90, 0, 0))
    for i in range(6):
        w = math.radians(i * 60)
        pts = []
        for k in range(5):
            t = k / 4
            r = 0.25 + t * 1.05
            ww = w + 0.25 * math.sin(t * math.pi)
            pts.append((r * math.cos(ww), 0.0, r * math.sin(ww)))
        m.rohr(pts, 0.07, rot, 10, glatt=2)
    m.zylinder(0.3, 0.32, (0, 0.16, 0), rot, 24, dreh=(90, 0, 0), fase=0.03)
    m.zylinder(0.12, 0.4, (0, 0.2, 0), dunkel, 16, dreh=(90, 0, 0))
    m.kasten((0.05, 0.42, 0.06), (0, 0.0, 0.13), dunkel, fase=0.005)
    m.kasten((0.3, 0.004, 0.12), (0, -0.135, 1.42), WARN, fase=0.0)
    m.fertig(verdeckung=0.3, boden=False, strahlen=16, weite=0.4)
