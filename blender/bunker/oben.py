"""Requisiten der mittleren Etage (Hängebank, Leitstand, Archiv) und der Flügel (Krankenstation, Pumpwerk, Funk,
Lüftung, Waffenkammer).

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben.
Wandmöbel haben den Ursprung an der Wand (Unterkante) und reichen nach −y in den Raum."""

from __future__ import annotations

import math
import random

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

BETON = Stoff("beton", (0.32, 0.32, 0.31), 0.9)
LACK_MASCHINE = Stoff("lack-maschine", (0.16, 0.24, 0.2), 0.55, 0.5)
LACK_PULT = Stoff("lack-pult", (0.2, 0.24, 0.23), 0.5, 0.6)
LACK_KLINIK = Stoff("lack-klinik", (0.78, 0.8, 0.78), 0.45, 0.3)
LACK_PUMPE = Stoff("lack-pumpe", (0.26, 0.38, 0.3), 0.55, 0.35)
LACK_FUNK = Stoff("lack-funk", (0.3, 0.36, 0.34), 0.55, 0.35)
SOCKEL = Stoff("farbe-sockel", (0.08, 0.08, 0.08), 0.8)
TASTEN = Stoff("leucht-tasten", (0.1, 0.4, 0.32), 0.3, 0.0, 0.6)
SKALA = Stoff("leucht-skala", (0.9, 0.55, 0.15), 0.3, 0.0, 1.0)
LAMPE_BLAU = Stoff("leucht-blau", (0.25, 0.8, 1.0), 0.3, 0.0, 1.5)


def _rundinstrument(m: Modell, ort, r: float = 0.07, dreh=(90, 0, 0)) -> None:
    """Zeigerinstrument (Gehäuse, Zifferblatt), Blick nach −y."""
    x, y, z = ort
    m.zylinder(r, 0.04, (x, y + 0.02, z), SCHWARZ, 20, dreh=dreh)
    m.zylinder(r * 0.86, 0.006, (x, y - 0.02, z), PAPIER, 20, dreh=dreh, fase=0.0)
    m.kasten((0.005, 0.004, r * 0.75), (x + 0.01, y - 0.026, z + r * 0.2), LACK_ROT, fase=0.0, dreh=(0, 35, 0))


# --- Hängebank -------------------------------------------------------------------------------------------------------

@modell
def foerdermaschine():
    """Fördermaschine 3,4 × 2,6 m: Betonsockel, zwei Lagerböcke, Seiltrommel mit Seilwindungen und Bremsscheiben,
    Bremsbacken mit Gestänge, Getriebe, Motor mit Rippen (bei +y), Schaltkasten mit drei Leuchten (−y, +x)."""
    m = Modell("foerdermaschine")
    m.kasten((3.4, 2.6, 0.3), (0, 0, 0.0), BETON, fase=0.03, boden=True)
    m.kasten((3.44, 0.1, 0.06), (0, -1.25, 0.3), WARN, fase=0.004, boden=True)
    for x in (-1.0, 1.0):
        m.kasten((0.34, 1.0, 0.75), (x, 0, 0.3), LACK_MASCHINE, fase=0.03, boden=True)
        m.drehteil([(0.0, -0.17), (0.32, -0.17), (0.34, -0.15), (0.34, 0.15), (0.32, 0.17), (0.0, 0.17)], (x, 0, 1.25),
                   LACK_MASCHINE, 24, dreh=(0, 90, 0))
        m.zylinder(0.12, 0.08, (x + math.copysign(0.17, x), 0, 1.25), STAHL, 16, dreh=(0, 90 * (1 if x > 0 else -1), 0))
    # Trommel mit Seilwindungen
    m.zylinder(0.72, 1.5, (-0.75, 0, 1.25), Stoff("stahl-trommel", (0.22, 0.2, 0.17), 0.6, 0.7), 32, dreh=(0, 90, 0), fase=0.02)
    for i in range(22):
        m.ring(0.74, 0.03, (-0.62 + i * 0.06, 0, 1.25), Stoff("stahl-seil", (0.18, 0.17, 0.15), 0.7, 0.8), 32, 6, dreh=(0, 90, 0))
    for x in (-0.79, 0.79):
        m.zylinder(0.95, 0.06, (x - 0.03, 0, 1.25), STAHL_DUNKEL, 36, dreh=(0, 90, 0), fase=0.01)
        m.kasten((0.1, 0.16, 0.5), (x, -0.98, 1.0), LACK_GELB, fase=0.015, boden=True)
        m.rohr([(x, -1.0, 1.0), (x, -1.15, 0.45), (x, -1.0, 0.32)], 0.025, STAHL, 8, glatt=2)
    m.rohr([(-0.6, 0.0, 1.97), (-0.55, -0.1, 3.0), (-0.5, -0.2, 4.6)], 0.022, Stoff("stahl-seil", (0.18, 0.17, 0.15), 0.7, 0.8), 6)
    # Getriebe und Motor
    m.kasten((0.7, 0.7, 0.7), (1.0, 0.95, 0.3), LACK_MASCHINE, fase=0.04, boden=True)
    m.zylinder(0.34, 0.9, (-0.4, 0.95, 0.75), LACK_MASCHINE, 24, dreh=(0, 90, 0), fase=0.03)
    for i in range(10):
        m.ring(0.345, 0.012, (-0.35 + i * 0.08, 0.95, 0.75), STAHL_DUNKEL, 24, 5, dreh=(0, 90, 0))
    m.kasten((0.3, 0.3, 0.25), (-0.2, 0.95, 1.05), STAHL_DUNKEL, fase=0.02, boden=True)
    m.zylinder(0.08, 0.5, (0.5, 0.95, 0.75), STAHL, 14, dreh=(0, 90, 0))
    # Schaltkasten mit Leuchten
    m.kasten((0.5, 0.4, 1.6), (1.35, -0.95, 0.3), LACK_PULT, fase=0.02, boden=True)
    for i, s in enumerate((LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT)):
        m.zylinder(0.05, 0.03, (1.35, -1.15, 1.6 - i * 0.2), s, 14, dreh=(90, 0, 0))
    _rundinstrument(m, (1.35, -1.16, 1.15), 0.09)
    m.kasten((0.3, 0.006, 0.12), (1.35, -1.153, 0.8), PAPIER, fase=0.0)
    m.rohr([(1.6, -0.95, 0.5), (1.75, -0.6, 0.32), (1.7, 0.4, 0.32)], 0.03, GUMMI, 8, glatt=2)
    m.fertig(verdeckung=0.55, strahlen=28, weite=0.7)


# --- Leitstand -------------------------------------------------------------------------------------------------------

@modell
def leitpult():
    """Pult des Leitstands 2,6 × 0,95 m: Unterbau mit Fußleiste, Arbeitsplatte, schräges Tastenfeld („leucht-tasten“),
    hinten eine Brücke mit zwei Bildschirmen, Zeigern und Meldeleuchten. Bedienseite −y (Godot +z)."""
    m = Modell("leitpult")
    m.kasten((2.6, 0.8, 0.86), (0, 0.05, 0.06), LACK_PULT, fase=0.015, boden=True)
    m.kasten((2.56, 0.7, 0.06), (0, 0.1, 0.0), SOCKEL, fase=0.006, boden=True)
    m.kasten((2.0, 0.3, 0.6), (0, -0.32, 0.06), SCHWARZ, fase=0.0, boden=True)
    m.kasten((2.66, 0.95, 0.05), (0, -0.02, 0.92), Stoff("farbe-pultplatte", (0.12, 0.13, 0.13), 0.5), fase=0.012, boden=True)
    m.kasten((2.4, 0.4, 0.06), (0, 0.12, 0.97), LACK_PULT, fase=0.012, boden=True, dreh=(-20, 0, 0))
    m.kasten((1.5, 0.26, 0.012), (0, 0.11, 1.04), TASTEN, fase=0.002, boden=True, dreh=(-20, 0, 0))
    for i in range(10):
        m.kasten((0.05, 0.05, 0.02), (-0.95 + i * 0.21 if i < 5 else 0.05 + i * 0.1, 0.02, 0.985), [CHROM, LAMPE_GELB][i % 2],
                 fase=0.006, boden=True, dreh=(-20, 0, 0))
    # Brücke mit Bildschirmen
    m.kasten((2.6, 0.32, 0.62), (0, 0.3, 1.0), LACK_PULT, fase=0.02, boden=True, dreh=(8, 0, 0))
    for x in (-0.65, 0.65):
        m.kasten((0.8, 0.02, 0.48), (x, 0.13, 1.07), SCHWARZ, fase=0.006, boden=True, dreh=(8, 0, 0))
        m.kasten((0.7, 0.01, 0.38), (x, 0.118, 1.12), SCHIRM, fase=0.0, boden=True, dreh=(8, 0, 0))
    for i in range(3):
        _rundinstrument(m, (-0.12 + i * 0.12, 0.128, 1.42), 0.045, dreh=(98, 0, 0))
    for i in range(6):
        m.kasten((0.035, 0.02, 0.035), (-1.15 + i * 0.07, 0.13, 1.5), [LAMPE_GRUEN, LAMPE_GRUEN, LAMPE_GELB, LAMPE_GRUEN, LAMPE_ROT,
                 LAMPE_GRUEN][i], fase=0.006)
    m.kasten((0.3, 0.2, 0.004), (0.9, -0.25, 0.97), PAPIER, fase=0.0, boden=True, dreh=(0, 0, -12))
    m.rohr([(1.2, 0.2, 0.97), (1.25, 0.0, 1.1), (1.15, -0.15, 0.99)], 0.008, GUMMI, 6, glatt=2)
    m.kasten((0.12, 0.1, 0.04), (1.12, -0.18, 0.97), SCHWARZ, fase=0.01, boden=True)
    m.fertig(verdeckung=0.6)


@modell
def lagetisch():
    """Lagetisch 3,4 × 2,2 m: Korpus mit umlaufender Schattenfuge, Rahmen mit Handlauf, Vertiefung für die Leuchtplatte
    (setzt Godot in 0,965 m), an den Stirnseiten Schubkästen und Bedienknöpfe."""
    m = Modell("lagetisch")
    m.kasten((3.0, 1.8, 0.8), (0, 0, 0.08), LACK_PULT, fase=0.02, boden=True)
    m.kasten((2.9, 1.7, 0.08), (0, 0, 0.0), SOCKEL, fase=0.008, boden=True)
    m.kasten((3.3, 2.1, 0.06), (0, 0, 0.88), STAHL_DUNKEL, fase=0.012, boden=True)
    for s in (-1, 1):
        m.kasten((3.4, 0.12, 0.05), (0, s * 1.04, 0.94), STAHL, fase=0.015, boden=True)
        m.kasten((0.12, 2.2, 0.05), (s * 1.64, 0, 0.94), STAHL, fase=0.015, boden=True)
        m.rohr([(-1.5, s * 1.14, 0.85), (1.5, s * 1.14, 0.85)], 0.018, CHROM, 10)
        for x in (-1.5, 1.5):
            m.rohr([(x, s * 1.14, 0.85), (x, s * 1.04, 0.85)], 0.014, CHROM, 8)
        for i in range(3):
            m.kasten((0.7, 0.02, 0.18), (-0.9 + i * 0.9, s * 0.91, 0.5), LACK_PULT, fase=0.006, boden=True)
            m.kasten((0.16, 0.03, 0.02), (-0.9 + i * 0.9, s * 0.93, 0.62), CHROM, fase=0.004)
    for i in range(4):
        m.kasten((0.03, 0.05, 0.05), (1.505, -0.45 + i * 0.3, 0.75), [LAMPE_GRUEN, CHROM, CHROM, LAMPE_ROT][i], fase=0.008)
    m.fertig(verdeckung=0.6)


@modell
def anzeigetafel():
    """Feld der Anzeigewand (3,2 m breit, 3,0 m hoch) an der Wand: Schalttafel mit Rahmen, großer Schirm („leucht-bild“)
    und zwei kleine („leucht-feld“, beide umfärbbar), davor ein Pult mit Meldeleuchten und Zeigern. Ursprung an der Wand."""
    m = Modell("anzeigetafel")
    tafel = Stoff("lack-tafel", (0.11, 0.13, 0.13), 0.55, 0.6)
    m.kasten((3.2, 0.28, 3.0), (0, -0.14, 0.1), tafel, fase=0.015, boden=True)
    m.kasten((3.2, 0.5, 1.0), (0, -0.5, 0.0), tafel, fase=0.015, boden=True)
    m.kasten((3.24, 0.56, 0.04), (0, -0.5, 1.0), STAHL, fase=0.008, boden=True)
    m.kasten((2.76, 0.02, 1.02), (0, -0.29, 1.62), STAHL_DUNKEL, fase=0.006, boden=True)
    m.kasten((2.6, 0.012, 0.88), (0, -0.3, 1.69), Stoff("leucht-bild", (0.12, 0.55, 0.45), 0.3, 0.0, 1.1), fase=0.0, boden=True)
    for k in range(2):
        x = -0.72 + k * 1.44
        m.kasten((1.18, 0.02, 0.5), (x, -0.29, 1.13), STAHL_DUNKEL, fase=0.006, boden=True)
        m.kasten((1.1, 0.012, 0.42), (x, -0.3, 1.17), Stoff("leucht-feld", (0.7, 0.45, 0.1), 0.3, 0.0, 0.9), fase=0.0, boden=True)
    rnd = random.Random(3)
    for k in range(8):
        x = -1.2 + k * 0.34
        m.kasten((0.08, 0.08, 0.03), (x, -0.62, 1.04), rnd.choice([LAMPE_ROT, LAMPE_GRUEN, LAMPE_GRUEN, LAMPE_GELB]), fase=0.008,
                 boden=True)
        m.kasten((0.03, 0.04, 0.05), (x + 0.12, -0.7, 1.04), CHROM, fase=0.005, boden=True)
    for k in range(5):
        _rundinstrument(m, (-1.2 + k * 0.6, -0.31, 2.8), 0.07)
    m.kasten((3.2, 0.3, 0.12), (0, -0.15, 2.98), STAHL, fase=0.01, boden=True)
    m.fertig(verdeckung=0.55, wand=0.0)


# --- Archiv ----------------------------------------------------------------------------------------------------------

def _aktenregal(name: str, saat: int) -> None:
    m = Modell(name)
    blech = Stoff("lack-regal", (0.2, 0.2, 0.19), 0.6, 0.55)
    for y in (-1.2, 1.2):
        for x in (-0.23, 0.23):
            m.kasten((0.04, 0.04, 2.3), (x, y, 0.0), blech, fase=0.005, boden=True)
        m.kasten((0.5, 0.012, 2.3), (0, y, 0.0), blech, fase=0.003, boden=True)
    for x in (-0.23, 0.23):
        m.rohr([(x, -1.18, 0.15), (x, 1.18, 2.1)], 0.008, blech, 6)
    farben = [Stoff("farbe-ordner-braun", (0.3, 0.26, 0.2), 0.85), Stoff("farbe-ordner-gruen", (0.2, 0.25, 0.22), 0.85),
              Stoff("farbe-ordner-rot", (0.34, 0.2, 0.16), 0.85), Stoff("farbe-ordner-grau", (0.42, 0.4, 0.34), 0.85),
              Stoff("farbe-ordner-blau", (0.16, 0.2, 0.28), 0.85)]
    rnd = random.Random(saat)
    for i in range(5):
        z = 0.1 + i * 0.55
        m.kasten((0.5, 2.4, 0.03), (0, 0, z - 0.03), blech, fase=0.004, boden=True)
        if i == 4:
            break
        y = -1.15
        while y < 1.1:
            breite = rnd.uniform(0.06, 0.08)
            if rnd.random() < 0.08:
                y += rnd.uniform(0.15, 0.4)
                continue
            hoch = rnd.uniform(0.28, 0.32)
            kipp = rnd.uniform(-12, 12) if rnd.random() < 0.12 else 0.0
            s = rnd.choice(farben)
            for seite in (-1, 1):
                m.kasten((0.22, breite - 0.006, hoch), (seite * 0.12, y + breite / 2, z), s, fase=0.0, boden=True,
                         dreh=(kipp, 0, 0))
                m.kasten((0.004, breite * 0.6, 0.06), (seite * 0.232, y + breite / 2, z + hoch * 0.62), PAPIER, fase=0.0)
                m.kasten((0.004, 0.022, 0.022), (seite * 0.232, y + breite / 2, z + 0.06), SCHWARZ, fase=0.0)
            y += breite
    m.fertig(verdeckung=0.65)


@modell
def aktenregal_a():
    """Aktenregal 0,5 × 2,45 × 2,3 m (längs y, zweiseitig): Winkelstützen, Kreuzverband, fünf Böden, Ordner mit
    Rückenschild und Griffloch (Farben in den Eckfarben)."""
    _aktenregal("aktenregal_a", 21)


@modell
def aktenregal_b():
    """Aktenregal wie aktenregal_a, andere Ordnerfolge."""
    _aktenregal("aktenregal_b", 34)


# --- Krankenstation --------------------------------------------------------------------------------------------------

@modell
def krankenbett():
    """Krankenhausbett 1,0 × 2,1 m: Rohrgestell auf Rollen, Matratze, Kissen, Kopf- und Fußteil mit Paneel, Seitengitter,
    Infusionsständer mit Beutel. Kopf bei +y (Godot −z); Ursprung = Bettmitte am Boden, 0,15 m zum Fuß versetzt."""
    m = Modell("krankenbett")
    y0 = -0.15
    for x in (-0.44, 0.44):
        m.rohr([(x, y0 - 0.95, 0.38), (x, y0 + 0.97, 0.38)], 0.022, LACK_KLINIK, 10)
        for y in (y0 - 0.88, y0 + 0.9):
            m.rohr([(x, y, 0.12), (x, y, 0.38)], 0.02, LACK_KLINIK, 10)
            m.zylinder(0.045, 0.03, (x - 0.015, y, 0.045), GUMMI, 14, dreh=(0, 90, 0))
            m.kasten((0.04, 0.06, 0.06), (x, y, 0.08), STAHL, fase=0.008, boden=True)
    m.kasten((0.9, 1.9, 0.05), (0, y0, 0.4), STAHL, fase=0.008, boden=True)
    m.polster((0.86, 1.9, 0.15), (0, y0, 0.45), MATRATZE, rund=6, teilung=8)
    m.polster((0.6, 0.36, 0.1), (0, y0 + 0.72, 0.6), Stoff("stoff-kissen", (0.75, 0.76, 0.72), 0.9), rund=3, teilung=8)
    m.polster((0.9, 1.2, 0.04), (0, y0 - 0.35, 0.6), Stoff("stoff-laken", (0.55, 0.58, 0.55), 0.95), rund=8, teilung=8)
    # Kopf- und Fußteil
    for y, h in ((y0 + 1.0, 1.05), (y0 - 0.98, 0.85)):
        for x in (-0.46, 0.46):
            m.rohr([(x, y, 0.1), (x, y, h)], 0.022, LACK_KLINIK, 10)
        m.rohr([(-0.46, y, h), (0.46, y, h)], 0.022, LACK_KLINIK, 10)
        m.kasten((0.88, 0.03, h - 0.52), (0, y, 0.45), Stoff("lack-paneel", (0.55, 0.62, 0.62), 0.5, 0.2), fase=0.008, boden=True)
    m.kasten((0.22, 0.004, 0.16), (0.1, y0 - 1.0, 0.62), PAPIER, fase=0.0)
    for x in (-0.47, 0.47):
        m.rohr([(x, y0 + 0.1, 0.62), (x, y0 + 0.75, 0.62)], 0.012, CHROM, 8)
        for y in (y0 + 0.1, y0 + 0.42, y0 + 0.75):
            m.rohr([(x, y, 0.45), (x, y, 0.62)], 0.01, CHROM, 6)
    # Infusionsständer
    sx, sy = 0.7, y0 + 0.75 - 0.15
    m.drehteil([(0.0, 0.0), (0.22, 0.0), (0.2, 0.03), (0.0, 0.05)], (sx, sy, 0.03), STAHL, 5)
    m.zylinder(0.012, 1.78, (sx, sy, 0.05), CHROM, 8)
    m.rohr([(sx - 0.15, sy, 1.78), (sx + 0.15, sy, 1.78)], 0.008, CHROM, 6)
    m.polster((0.12, 0.04, 0.2), (sx - 0.12, sy, 1.5), Stoff("glas", (0.85, 0.95, 0.9), 0.05, 0.0, 0.0, 0.5), rund=3, teilung=4)
    m.rohr([(sx - 0.12, sy, 1.5), (sx - 0.2, sy - 0.05, 1.1), (sx - 0.5, sy - 0.2, 0.7)], 0.004, Stoff("glas", (0.85, 0.95, 0.9), 0.05, 0.0, 0.0, 0.5), 4,
           glatt=2)
    m.fertig(verdeckung=0.6)


@modell
def tresen():
    """Stationstresen in U-Form (Öffnung nach −x): zwei Schenkel 3,4 × 0,5 m bei y = ±1,2, Querstück bei x = +1,45, Höhe
    1,05 m, Front mit Paneelen, Kunststoffplatte, innen Ablagefach."""
    m = Modell("tresen")
    holz = Stoff("farbe-tresen", (0.34, 0.3, 0.24), 0.7)
    platte = Stoff("farbe-platte", (0.62, 0.64, 0.6), 0.45)
    teile = [((0, -1.2), (3.4, 0.5)), ((0, 1.2), (3.4, 0.5)), ((1.45, 0), (0.5, 1.9))]
    for (x, y), (gx, gy) in teile:
        m.kasten((gx, gy, 0.98), (x, y, 0.06), holz, fase=0.01, boden=True)
        m.kasten((gx - 0.04, gy - 0.04, 0.06), (x, y, 0.0), SOCKEL, fase=0.006, boden=True)
        m.kasten((gx + 0.1, gy + 0.1, 0.04), (x, y, 1.04), platte, fase=0.01, boden=True)
    for (x, y), (gx, gy) in teile[:2]:
        s = 1 if y > 0 else -1
        for i in range(4):
            m.kasten((0.76, 0.012, 0.7), (-1.25 + i * 0.83, y + s * 0.255, 0.18), Stoff("lack-paneel", (0.55, 0.62, 0.62), 0.5, 0.2),
                     fase=0.006, boden=True)
        m.kasten((3.3, 0.3, 0.02), (0, y - s * 0.12, 0.7), platte, fase=0.004, boden=True)
    for i in range(2):
        m.kasten((0.012, 0.7, 0.7), (1.705, -0.4 + i * 0.8, 0.18), Stoff("lack-paneel", (0.55, 0.62, 0.62), 0.5, 0.2), fase=0.006,
                 boden=True)
    m.kasten((0.5, 0.004, 0.14), (0.0, -1.456, 0.82), Stoff("farbe-schild-gruen", (0.2, 0.5, 0.3), 0.6), fase=0.0)
    m.fertig(verdeckung=0.6)


@modell
def optisch():
    """Operationstisch: Säule mit Hydraulik, Fußplatte, gepolsterte Liegefläche in drei Segmenten, Armstützen.
    0,8 × 2,1 m, längs y."""
    m = Modell("optisch")
    m.kasten((0.9, 0.9, 0.06), (0, 0, 0.0), STAHL, fase=0.012, boden=True)
    m.drehteil([(0.0, 0.0), (0.22, 0.0), (0.2, 0.08), (0.16, 0.12), (0.16, 0.78), (0.24, 0.84), (0.0, 0.84)], (0, 0, 0.06),
               LACK_KLINIK, 24)
    m.kasten((0.7, 2.0, 0.06), (0, 0, 0.9), STAHL, fase=0.01, boden=True)
    for y, lang in ((-0.7, 0.58), (0.0, 0.78), (0.72, 0.56)):
        m.polster((0.68, lang, 0.08), (0, y, 0.96), Stoff("stoff-op", (0.22, 0.3, 0.3), 0.6), rund=5, teilung=6)
    for s in (-1, 1):
        m.kasten((0.03, 1.9, 0.03), (s * 0.36, 0, 0.93), CHROM, fase=0.004, boden=True)
    m.rohr([(0.38, 0.2, 0.94), (0.6, 0.25, 0.94), (0.68, 0.3, 0.93)], 0.02, CHROM, 8, glatt=2)
    m.polster((0.12, 0.5, 0.05), (0.7, 0.45, 0.92), Stoff("stoff-op", (0.22, 0.3, 0.3), 0.6), rund=4, teilung=4)
    m.fertig(verdeckung=0.6)


@modell
def sanitaetsschrank():
    """Weißer Sanitätsschrank an der Wand (1,4 × 0,4 × 1,6 m, Unterkante 0,6 m): Korpus, Glastür im Rahmen, zwei
    Böden mit Verbandskästen. Kreuz, Spritzen und Licht setzt Godot. Ursprung an der Wand am Boden."""
    m = Modell("sanitaetsschrank")
    weiss = Stoff("lack-sani", (0.82, 0.84, 0.82), 0.4, 0.4)
    m.kasten((1.4, 0.4, 1.6), (0, -0.2, 0.6), weiss, fase=0.015, boden=True)
    m.kasten((1.3, 0.3, 1.46), (0, -0.25, 0.67), SCHWARZ, fase=0.0, boden=True)
    m.kasten((1.32, 0.03, 1.5), (0, -0.415, 0.65), weiss, fase=0.008, boden=True)
    m.kasten((1.22, 0.035, 1.38), (0, -0.415, 0.71), GLAS, fase=0.0, boden=True)
    m.kasten((0.03, 0.04, 0.3), (0.55, -0.44, 1.3), CHROM, fase=0.006, boden=True)
    for z in (0.82, 1.42):
        m.kasten((1.3, 0.34, 0.025), (0, -0.22, z), STAHL_HELL, fase=0.004, boden=True)
    for i, x in enumerate((-0.45, -0.15, 0.2, 0.48)):
        m.kasten((0.24, 0.2, 0.14), (x, -0.22, 1.445), [weiss, Stoff("farbe-verband", (0.7, 0.2, 0.15), 0.6)][i % 2], fase=0.01,
                 boden=True)
    m.kasten((0.7, 0.004, 0.08), (0, -0.432, 0.62), Stoff("farbe-schild-gruen", (0.2, 0.5, 0.3), 0.6), fase=0.0)
    m.fertig(verdeckung=0.55, wand=0.0)


# --- Pumpwerk --------------------------------------------------------------------------------------------------------

@modell
def pumpe():
    """Große Kreiselpumpe auf Betonsockel 3,6 m: Spiralgehäuse mit Flanschen, Druckstutzen nach vorn (−y), Laterne und
    Motor obenauf, Handrad, Manometer mit Leuchtskala („leucht-pumpe“). Das Rohr zur Decke setzt Godot ab 3,5 m."""
    m = Modell("pumpe")
    m.kasten((3.6, 3.6, 0.5), (0, 0, 0.0), BETON, fase=0.04, boden=True)
    m.kasten((3.64, 3.64, 0.04), (0, 0, 0.5), WARN, fase=0.004, boden=True)
    m.drehteil([(0.0, 0.0), (1.1, 0.0), (1.2, 0.08), (1.2, 0.2), (1.15, 0.3), (1.15, 2.5), (1.2, 2.6), (1.2, 2.72),
                (0.9, 2.85), (0.7, 2.95), (0.0, 2.95)], (0, 0, 0.5), LACK_PUMPE, 40)
    for z in (1.4, 2.4):
        m.ring(1.16, 0.04, (0, 0, z), STAHL_DUNKEL, 40, 6)
        for i in range(16):
            w = math.radians(i * 22.5)
            m.zylinder(0.03, 0.06, (1.2 * math.cos(w), 1.2 * math.sin(w), z - 0.03), STAHL, 6)
    # Druckstutzen nach vorn
    m.zylinder(0.45, 1.1, (0, -1.05, 1.1), LACK_PUMPE, 24, dreh=(90, 0, 0), fase=0.02)
    m.zylinder(0.58, 0.1, (0, -2.0, 1.1), STAHL_DUNKEL, 24, dreh=(90, 0, 0), fase=0.01)
    m.kasten((0.9, 0.5, 0.6), (0, -1.55, 0.5), LACK_PUMPE, fase=0.03, boden=True)
    # Laterne und Motor
    for w in (0, 90, 180, 270):
        a = math.radians(w + 45)
        m.kasten((0.12, 0.12, 0.6), (0.45 * math.cos(a), 0.45 * math.sin(a), 3.45), LACK_PUMPE, fase=0.01, boden=True)
    m.zylinder(0.7, 0.3, (0, 0, 3.45), STAHL_DUNKEL, 32, fase=0.02)
    m.zylinder(0.18, 0.6, (0, 0, 3.45), STAHL, 16)
    # Handrad und Manometer
    m.rohr([(-1.2, 0, 1.6), (-1.35, 0, 1.6)], 0.04, STAHL, 10)
    m.ring(0.3, 0.025, (-1.36, 0, 1.6), LACK_ROT, 28, 6, dreh=(0, 90, 0))
    for k in range(3):
        w = math.radians(k * 120)
        m.rohr([(-1.36, 0, 1.6), (-1.36, 0.28 * math.cos(w), 1.6 + 0.28 * math.sin(w))], 0.014, LACK_ROT, 6)
    m.rohr([(1.15, 0, 2.2), (1.3, 0, 2.2)], 0.02, STAHL, 8)
    m.zylinder(0.17, 0.08, (1.3, 0, 2.2), SCHWARZ, 20, dreh=(0, 90, 0))
    m.zylinder(0.15, 0.006, (1.38, 0, 2.2), Stoff("leucht-pumpe", (0.9, 0.75, 0.4), 0.3, 0.0, 0.8), 20, dreh=(0, 90, 0), fase=0.0)
    m.kasten((0.4, 0.004, 0.2), (0, -1.155, 1.9), Stoff("farbe-schild-gelb", (0.85, 0.65, 0.1), 0.6), fase=0.0)
    m.fertig(verdeckung=0.5, strahlen=28, weite=0.8)


@modell
def wartenpult():
    """Pult der Schaltwarte 2,4 × 0,8 × 1,0 m: Korpus, Platte mit fünf Leuchtfeldern, kleiner Bildschirm auf Arm, Zeiger,
    Telefon. Bedienseite −y."""
    m = Modell("wartenpult")
    m.kasten((2.4, 0.8, 0.96), (0, 0, 0.04), LACK_PULT, fase=0.015, boden=True)
    m.kasten((2.36, 0.74, 0.05), (0, 0.02, 0.0), SOCKEL, fase=0.006, boden=True)
    for i in range(3):
        m.kasten((0.74, 0.02, 0.7), (-0.8 + i * 0.8, -0.405, 0.14), LACK_PULT, fase=0.006, boden=True)
    m.kasten((2.44, 0.84, 0.04), (0, 0, 1.0), Stoff("farbe-pultplatte", (0.12, 0.13, 0.13), 0.5), fase=0.01, boden=True)
    for i, s in enumerate((LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT, LAMPE_GRUEN, LAMPE_GELB)):
        m.kasten((0.3, 0.2, 0.02), (-0.9 + i * 0.45, -0.1, 1.035), s, fase=0.006, boden=True)
    m.kasten((0.06, 0.06, 0.4), (0.6, 0.25, 1.04), STAHL_DUNKEL, fase=0.008, boden=True)
    m.kasten((0.56, 0.2, 0.4), (0.6, 0.22, 1.4), GEHAEUSE, fase=0.03, boden=True, dreh=(-6, 0, 0))
    m.kasten((0.44, 0.01, 0.3), (0.6, 0.114, 1.45), SCHIRM, fase=0.0, boden=True, dreh=(-6, 0, 0))
    for i in range(3):
        _rundinstrument(m, (-0.7 + i * 0.3, 0.3, 1.25), 0.07)
        m.kasten((0.18, 0.06, 0.2), (-0.7 + i * 0.3, 0.33, 1.04), LACK_PULT, fase=0.01, boden=True)
    m.kasten((0.2, 0.14, 0.08), (-1.0, 0.15, 1.04), SCHWARZ, fase=0.02, boden=True)
    m.rohr([(-1.08, 0.15, 1.13), (-1.0, 0.15, 1.16), (-0.92, 0.15, 1.13)], 0.022, SCHWARZ, 8, glatt=2)
    m.fertig(verdeckung=0.6)


# --- Funkzentrale ----------------------------------------------------------------------------------------------------

@modell
def funkpult():
    """Funkpult 4,2 × 0,8 m: Tisch mit drei Funkgeräten (Skalen leuchten, „leucht-skala“), Drehknöpfe, Morsetaste,
    Kopfhörer, Mikrofon, Kabel. Bedienseite −y; Geräte stehen hinten auf der Platte."""
    m = Modell("funkpult")
    m.kasten((4.2, 0.75, 0.82), (0, 0, 0.02), LACK_FUNK, fase=0.015, boden=True)
    m.kasten((4.3, 0.85, 0.05), (0, 0, 0.84), Stoff("farbe-pultplatte", (0.12, 0.13, 0.13), 0.5), fase=0.01, boden=True)
    for i in range(4):
        m.kasten((0.98, 0.02, 0.66), (-1.5 + i * 1.0, -0.38, 0.1), LACK_FUNK, fase=0.006, boden=True)
        m.kasten((0.2, 0.03, 0.02), (-1.5 + i * 1.0, -0.4, 0.66), CHROM, fase=0.004)
    for x in (-1.4, 0.0, 1.4):
        m.kasten((0.9, 0.35, 0.4), (x, 0.15, 0.89), Stoff("farbe-funkgeraet", (0.14, 0.15, 0.14), 0.5), fase=0.02, boden=True)
        m.kasten((0.5, 0.01, 0.14), (x - 0.1, -0.026, 1.12), SKALA, fase=0.0, boden=True)
        m.kasten((0.003, 0.012, 0.12), (x - 0.05, -0.032, 1.13), LACK_ROT, fase=0.0, boden=True)
        for k in range(4):
            m.zylinder(0.035 if k else 0.06, 0.04, (x - 0.3 + k * 0.18, -0.02, 0.98), CHROM if k else SCHWARZ, 16, dreh=(90, 0, 0))
        m.kasten((0.06, 0.02, 0.06), (x + 0.36, -0.03, 1.15), LAMPE_GRUEN if x < 1 else LAMPE_ROT, fase=0.008)
        m.kasten((0.75, 0.25, 0.02), (x, 0.15, 1.29), Stoff("gitter", (0.16, 0.16, 0.17), 0.5, 0.8), fase=0.004, boden=True)
    # Morsetaste, Kopfhörer, Mikrofon
    m.kasten((0.16, 0.1, 0.03), (-0.7, -0.22, 0.89), STAHL_DUNKEL, fase=0.006, boden=True)
    m.kasten((0.1, 0.02, 0.012), (-0.72, -0.22, 0.93), MESSING, fase=0.002, boden=True, dreh=(0, 6, 0))
    m.kugel(0.016, (-0.77, -0.22, 0.95), SCHWARZ, 10)
    m.ring(0.09, 0.012, (0.7, -0.2, 0.98), SCHWARZ, 20, 6, dreh=(90, 0, 0))
    for s in (-1, 1):
        m.zylinder(0.045, 0.035, (0.7 + s * 0.09, -0.2, 0.92), SCHWARZ, 16, dreh=(0, 90, 0))
    m.drehteil([(0.0, 0.0), (0.06, 0.0), (0.05, 0.02), (0.012, 0.03), (0.012, 0.2), (0.0, 0.2)], (1.9, -0.1, 0.89), STAHL_DUNKEL, 14)
    m.kugel(0.035, (1.9, -0.13, 1.11), SCHWARZ, 12)
    m.rohr([(1.9, -0.05, 0.9), (2.0, 0.2, 0.89), (2.1, 0.38, 0.6), (2.1, 0.4, 0.1)], 0.008, GUMMI, 6, glatt=2)
    m.kasten((0.32, 0.22, 0.004), (0.2, -0.22, 0.89), PAPIER, fase=0.0, boden=True, dreh=(0, 0, 8))
    m.fertig(verdeckung=0.6)


@modell
def akkuregal():
    """Regal mit Akkublöcken für den Notstrom: drei Böden, je fünf Blöcke mit Polen, Kabelbrücken und Ladeanzeige
    (grün, einer rot). 3,0 × 0,7 × 1,8 m, längs x."""
    m = Modell("akkuregal")
    rahmen = Stoff("lack-regal", (0.2, 0.22, 0.22), 0.55, 0.65)
    for x in (-1.47, 1.47):
        for y in (-0.32, 0.32):
            m.kasten((0.05, 0.05, 1.8), (x, y, 0.0), rahmen, fase=0.006, boden=True)
    for zi, z in enumerate((0.1, 0.8, 1.5)):
        m.kasten((3.0, 0.7, 0.05), (0, 0, z - 0.05), rahmen, fase=0.006, boden=True)
        for i in range(5):
            x = -1.2 + i * 0.6
            m.kasten((0.45, 0.55, 0.42), (x, 0, z), Stoff("farbe-akku", (0.26, 0.3, 0.34), 0.55), fase=0.02, boden=True)
            m.kasten((0.47, 0.57, 0.04), (x, 0, z + 0.42), SCHWARZ, fase=0.01, boden=True)
            for s, st in ((-0.12, LACK_ROT), (0.12, SCHWARZ)):
                m.zylinder(0.03, 0.05, (x + s, 0.1, z + 0.46), st, 10)
            m.kasten((0.06, 0.01, 0.04), (x, -0.28, z + 0.36), LAMPE_ROT if (i + zi) % 4 == 3 else LAMPE_GRUEN, fase=0.0)
            if i < 4:
                m.rohr([(x + 0.12, 0.1, z + 0.5), (x + 0.3, 0.1, z + 0.56), (x + 0.48, 0.1, z + 0.5)], 0.012, GUMMI, 6, glatt=2)
    m.fertig(verdeckung=0.6)


# --- Lüftungszentrale ------------------------------------------------------------------------------------------------

@modell
def luefter_rahmen():
    """Rahmen eines Riesenlüfters in der Wand (5,2 × 5,2 m, Mitte im Ursprung, Wand bei y = 0): Blechrahmen mit Ecksteifen,
    Düsenring, Warnlicht hinter dem Rotor („leucht-luefter“), Schutzgitter aus Stäben, Motorstreben zur Nabe."""
    m = Modell("luefter_rahmen")
    r = 2.2
    rahmen = Stoff("lack-luefter", (0.2, 0.21, 0.21), 0.55, 0.7)
    a = r + 0.4
    for s in (-1, 1):
        m.kasten((2 * a, 0.3, 0.4), (0, -0.15, s * (a - 0.2)), rahmen, fase=0.02)
        m.kasten((0.4, 0.3, 2 * a), (s * (a - 0.2), -0.15, 0), rahmen, fase=0.02)
    for sx in (-1, 1):
        for sz in (-1, 1):
            winkel = {(-1, -1): 0, (1, -1): -90, (1, 1): 180, (-1, 1): 90}[(sx, sz)]
            m.platte([(0, 0), (0.9, 0), (0, 0.9)], 0.3, (sx * (a - 0.4), 0.0, sz * (a - 0.4)), rahmen, dreh=(90, winkel, 0))
    m.drehteil([(r + 0.05, -0.0), (r + 0.25, -0.02), (r + 0.25, -0.12), (r + 0.1, -0.2), (r + 0.02, -0.6), (r + 0.02, 0.0)],
               (0, 0, 0), STAHL, 48, dreh=(90, 0, 0))
    m.zylinder(r - 0.05, 0.02, (0, 0.0, 0), Stoff("leucht-luefter", (0.9, 0.38, 0.12), 0.3, 0.0, 0.6), 40, dreh=(90, 0, 0), fase=0.0)
    for k in range(9):
        z = -r + 0.25 + k * (2.0 * r - 0.5) / 8.0
        w = 2.0 * math.sqrt(max(r * r - z * z, 0.1))
        m.zylinder(0.022, w, (-w / 2, -0.75, z), STAHL_DUNKEL, 8, dreh=(0, 90, 0), fase=0.0)
    for k in range(5):
        x = -1.6 + k * 0.8
        h = 2.0 * math.sqrt(max(r * r - x * x, 0.1))
        m.zylinder(0.018, h, (x, -0.74, -h / 2), STAHL_DUNKEL, 8, fase=0.0)
    for w in (45, 135, 225, 315):
        aw = math.radians(w)
        m.rohr([(0.3 * math.cos(aw), -0.1, 0.3 * math.sin(aw)), ((r + 0.1) * math.cos(aw), -0.1, (r + 0.1) * math.sin(aw))], 0.05,
               rahmen, 8)
    m.zylinder(0.4, 0.3, (0, 0.0, 0), STAHL_DUNKEL, 24, dreh=(90, 0, 0), fase=0.02)
    m.kasten((1.0, 0.01, 0.3), (0, -0.305, a - 0.2), WARN, fase=0.0)
    m.fertig(verdeckung=0.4, boden=False, strahlen=20, weite=0.8)


@modell
def luefter_rotor():
    """Rotor des Riesenlüfters: Nabe mit Kappe und fünf verwundene Flügel (r 2,0 m). Achse = Blender y; dreht in Godot um z."""
    m = Modell("luefter_rotor")
    m.drehteil([(0.0, -0.25), (0.25, -0.22), (0.35, -0.1), (0.36, 0.1), (0.0, 0.1)], (0, 0, 0), STAHL_DUNKEL, 28, dreh=(90, 0, 0))
    rotor = Stoff("lack-rotor", (0.22, 0.23, 0.22), 0.5, 0.5)
    for i in range(5):
        w = i * 72
        c, s_ = math.cos(math.radians(w)), math.sin(math.radians(w))
        for k in range(9):
            r0 = 0.42 + k * 0.2
            breite = 0.62 - k * 0.03
            # lokal x = radial, z = quer; erst um x verwinden (Anstellwinkel nimmt nach außen ab), dann um y in die Lage
            m.kasten((0.205, 0.035, breite), (r0 * c, 0.0, r0 * s_), rotor, fase=0.006, dreh=(32 - k * 2.2, -w, 0))
    m.zylinder(0.38, 0.06, (0, -0.06, 0), STAHL, 28, dreh=(90, 0, 0), fase=0.01)
    m.fertig(verdeckung=0.3, boden=False, strahlen=12)


@modell
def filterbank():
    """Filterbank 4,2 × 1,2 × 2,8 m: Gehäuse mit Rahmenprofilen, je Seite drei Filterkassetten hinter Gittern, Spannhebel,
    Differenzdruckanzeigen, Kanalstutzen auf dem Dach, Warnleuchte."""
    m = Modell("filterbank")
    gehaeuse = Stoff("lack-filter", (0.42, 0.44, 0.42), 0.6, 0.3)
    m.kasten((4.2, 1.2, 2.8), (0, 0, 0.0), gehaeuse, fase=0.02, boden=True)
    m.kasten((4.3, 1.3, 0.12), (0, 0, 2.8), STAHL_DUNKEL, fase=0.01, boden=True)
    m.kasten((4.24, 1.24, 0.1), (0, 0, 0.0), SOCKEL, fase=0.006, boden=True)
    for x in (-1.4, 0.0, 1.4):
        for s in (-1, 1):
            m.kasten((1.16, 0.03, 2.26), (x, s * 0.61, 0.27), STAHL_DUNKEL, fase=0.008, boden=True)
            m.kasten((1.1, 0.02, 2.2), (x, s * 0.625, 0.3), Stoff("farbe-filter", (0.55, 0.52, 0.42), 0.95), fase=0.0, boden=True)
            m.kasten((1.1, 0.02, 2.2), (x, s * 0.64, 0.3), GITTER, fase=0.0, boden=True)
            for z in (0.7, 2.0):
                m.kasten((0.12, 0.05, 0.05), (x + 0.45, s * 0.66, z), LACK_GELB, fase=0.008, boden=True)
        m.zylinder(0.35, 0.5, (x, 0, 2.92), STAHL, 24, fase=0.01)
        m.zylinder(0.4, 0.06, (x, 0, 3.4), STAHL_DUNKEL, 24, fase=0.01)
    for x in (-2.1, 2.1):
        m.kasten((0.1, 1.24, 2.8), (x, 0, 0.0), STAHL_DUNKEL, fase=0.01, boden=True)
    for s in (-1, 1):
        _rundinstrument(m, (-1.9 * s, s * 0.64, 2.4), 0.06, dreh=(90 * s, 0, 0))
    m.kasten((0.18, 0.04, 0.1), (-1.9, -0.63, 2.62), Stoff("leucht-gelb", (1.0, 0.7, 0.15), 0.3, 0.0, 1.4), fase=0.006)
    m.fertig(verdeckung=0.55)


# --- Waffenkammer ----------------------------------------------------------------------------------------------------

@modell
def gestell():
    """Waffengestell 2,8 × 0,3 × 2,4 m: Rahmen aus Vierkantrohr, Rückwand aus Lochblech, zwei Auflageleisten mit Gummi
    und Kolbenmulden, Kette mit Vorhängeschloss. Waffen legt Godot auf. Vorderseite −y."""
    m = Modell("gestell")
    rahmen = Stoff("lack-gestell", (0.2, 0.22, 0.2), 0.55, 0.65)
    for x in (-1.38, 1.38):
        m.kasten((0.06, 0.3, 2.4), (x, 0, 0.0), rahmen, fase=0.008, boden=True)
    for z in (0.02, 2.32):
        m.kasten((2.8, 0.3, 0.06), (0, 0, z), rahmen, fase=0.008, boden=True)
    m.kasten((2.72, 0.02, 2.26), (0, 0.13, 0.08), GITTER, fase=0.0, boden=True)
    for z in (0.87, 1.57):
        m.kasten((2.7, 0.12, 0.06), (0, -0.2, z), STAHL_DUNKEL, fase=0.008, boden=True)
        m.kasten((2.7, 0.122, 0.012), (0, -0.2, z + 0.06), GUMMI, fase=0.0, boden=True)
        for i in range(6):
            m.kasten((0.04, 0.124, 0.05), (-1.2 + i * 0.48, -0.2, z + 0.06), STAHL_DUNKEL, fase=0.006, boden=True)
    for i in range(6):
        m.kasten((0.2, 0.2, 0.05), (-1.2 + i * 0.48, -0.08, 0.08), Stoff("farbe-mulde", (0.14, 0.12, 0.1), 0.8), fase=0.01,
                 boden=True)
    pts = [(-1.3 + k * 0.13, -0.29, 1.3 - 0.06 * math.sin(k / 20 * math.pi) - 0.0) for k in range(21)]
    for k in range(20):
        m.ring(0.03, 0.007, pts[k], STAHL_HELL, 10, 4, dreh=(0, 90 if k % 2 else 0, 0))
    m.kasten((0.08, 0.04, 0.1), (0.0, -0.3, 1.18), MESSING, fase=0.01, boden=True)
    m.ring(0.03, 0.007, (0.0, -0.3, 1.3), STAHL_HELL, 10, 4, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.55)
