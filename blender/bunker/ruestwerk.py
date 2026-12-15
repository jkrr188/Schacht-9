"""Das Rüstwerk in der Grubenwehr (Zeche): die Schmiede für Waffenstufe IV bis X (kaufen/ruestwerk.gd).

In der Mitte der runde Sockel mit dem Kristallbrunnen, um ihn sechs Werkzeugarme (Schulter am Sockel, Oberarm, Unterarm,
je ein eigener Werkzeugkopf), darüber die Krone an der Decke, an deren Spindel der Kreisel aus drei Ringen hängt: In ihm
schwebt die Waffe. An der Westwand die Schmelze, von der flüssiger Kristall durch eine Bodenrinne zum Sockel läuft, im
Osten das Mutationspult mit drei Hebeln, an der Nordwand die Wand der Meisterstücke (Vitrinen), im Südwesten der
Prüfstand mit Schadenszahl.

Die Maße hier passen zu den Konstanten in kaufen/ruestwerk.gd (SOCKEL_R, ARM_R, SCHULTER, OBERARM, UNTERARM, WAFFE_Y,
RINGE). Was sich bewegt, ist ein eigenes Teil mit dem Ursprung im Drehpunkt. Leuchtende Stoffe tragen eigene Namen
(leucht-fluss = flüssiger Kristall, leucht-kern, leucht-kranz, leucht-ring, leucht-glut, leucht-m1 … m3, leucht-vitrine),
Godot setzt dort eigene Materialien ein.

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben.
"""

from __future__ import annotations

import math
import random

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

WEHR = Stoff("lack-wehr", (0.5, 0.09, 0.06), 0.45, 0.4)                  # Rot der Grubenwehr: Arme, Schmelze
WEHR_DUNKEL = Stoff("lack-wehrdunkel", (0.26, 0.05, 0.04), 0.5, 0.4)
DECK = Stoff("stahl-deck", (0.14, 0.145, 0.15), 0.5, 0.8)
GUSS = Stoff("stahl-guss", (0.2, 0.19, 0.185), 0.7, 0.6)
KUPFER = Stoff("kupfer", (0.62, 0.34, 0.17), 0.32, 1.0)
SCHAMOTT = Stoff("ziegel-schamott", (0.5, 0.36, 0.26), 0.9)
BETON = Stoff("beton-sockel", (0.33, 0.33, 0.32), 0.9)
EICHE = Stoff("holz-eiche", (0.24, 0.15, 0.08), 0.55)
EICHE_HELL = Stoff("holz-eichehell", (0.33, 0.21, 0.11), 0.55)
SAMT = Stoff("stoff-samt", (0.05, 0.012, 0.014), 1.0)
ZIFFER = Stoff("farbe-ziffer", (0.86, 0.84, 0.74), 0.4)
FLUSS = Stoff("leucht-fluss", (0.45, 0.95, 1.0), 0.2, 0.0, 2.5)          # flüssiger Kristall in den Rinnen
KERN = Stoff("leucht-kern", (0.7, 0.95, 1.0), 0.2, 0.0, 3.0)             # Kristallbrunnen in der Mitte
KRANZ = Stoff("leucht-kranz", (0.7, 0.8, 0.95), 0.3, 0.0, 2.0)           # Lichtband der Krone
STRAHLER = Stoff("leucht-strahler", (1.0, 0.93, 0.8), 0.2, 0.0, 3.0)     # Strahler der Krone (am Netz)
RINGLICHT = Stoff("leucht-ring", (0.7, 0.9, 1.0), 0.3, 0.0, 2.0)         # Einlage der Kreiselringe
GLUT = Stoff("leucht-glut", (1.0, 0.5, 0.14), 0.4, 0.0, 3.0)             # Feuerraum der Schmelze
ROH = Stoff("leucht-roh", (0.35, 0.85, 0.9), 0.25, 0.0, 1.2)             # Rohkristalle im Trichter
STATUS = Stoff("leucht-status", (0.3, 1.0, 0.45), 0.3, 0.0, 1.5)         # Lämpchen an den Armen
SPITZE = Stoff("leucht-spitze", (0.75, 0.9, 1.0), 0.2, 0.0, 3.0)         # Arbeitsspitze eines Werkzeugs
VITRINE = Stoff("leucht-vitrine", (1.0, 0.82, 0.55), 0.3, 0.0, 1.6)      # Lichtleiste einer Vitrine
ANZEIGE = Stoff("leucht-anzeige", (1.0, 0.55, 0.15), 0.3, 0.0, 0.6)      # Glimmfeld (Prüfstand, Ablage)
VITRINENGLAS = Stoff("glas-vitrine", (0.8, 0.9, 0.95), 0.04, 0.0, 0.0, 0.07)
OFEN = Stoff("lack-ofen", (0.3, 0.12, 0.08), 0.6, 0.5)                    # Mantel der Schmelze: eingebranntes Oxidrot
KRISTALLGLAS = Stoff("glas-kristall", (0.8, 0.95, 1.0), 0.03, 0.0, 0.0, 0.3)

SOCKEL_R = 1.95        # Radius des Sockels
SOCKEL_H = 0.3
RINNE_R = 1.72         # Ringrinne auf dem Sockel
ARM_R = 1.3            # hier stehen die sechs Arme
SCHULTER = 0.8         # Höhe des Schultergelenks über dem Boden
OBERARM = 0.95
UNTERARM = 0.72
WAFFE_Z = 1.62         # hier schwebt die Waffe
RINGE = (0.84, 0.7, 0.56)
DECKE = 5.0


def _polar(r: float, w: float, z: float = 0.0):
    a = math.radians(w)
    return (r * math.cos(a), r * math.sin(a), z)


def _reif(m: Modell, r_innen: float, r_aussen: float, z0: float, z1: float, s: Stoff, seiten: int = 48, ort=(0, 0, 0),
          dreh=(0, 0, 0)) -> None:
    """Flacher Reif (Rohrstück mit rechteckigem Querschnitt) um die Hochachse."""
    m.drehteil([(r_innen, z0), (r_aussen, z0), (r_aussen, z1), (r_innen, z1), (r_innen, z0)], ort, s, seiten, dreh)


def _niete(m: Modell, ort, r: float = 0.012, s: Stoff = STAHL_HELL) -> None:
    m.kugel(r, ort, s, 6)


def _uhr(m: Modell, x: float, y: float, z: float, r: float = 0.09) -> None:
    """Rundes Messinstrument an einer Front (Blick nach −y)."""
    m.zylinder(r, 0.045, (x, y, z), MESSING, 16, (90, 0, 0), 0.008)
    m.zylinder(r * 0.84, 0.01, (x, y - 0.042, z), ZIFFER, 16, (90, 0, 0), 0.0)
    m.kasten((0.007, 0.005, r * 0.7), (x + r * 0.18, y - 0.055, z + r * 0.12), SCHWARZ, 0.0, (0, 35, 0))


def _handrad(m: Modell, ort, r: float = 0.13, dreh=(90, 0, 0), s: Stoff = WEHR) -> None:
    """Ventilrad mit vier Speichen; die Achse zeigt wie dreh (Standard: nach vorn)."""
    x, y, z = ort
    m.ring(r, 0.016, ort, s, 20, 6, dreh)
    for k in range(2):
        d = (dreh[0], dreh[1] + 90 * k, dreh[2]) if dreh[0] else (dreh[0], dreh[1], dreh[2] + 90 * k)
        if dreh == (90, 0, 0):
            m.kasten((r * 2, 0.014, 0.022) if k == 0 else (0.022, 0.014, r * 2), ort, s, 0.004)
        else:
            m.kasten((r * 2, 0.022, 0.014) if k == 0 else (0.022, r * 2, 0.014), ort, s, 0.004, d)
    m.zylinder(0.03, 0.05, (x, y, z), STAHL_DUNKEL, 10, dreh, 0.004)


# --- Sockel mit Kristallbrunnen ---------------------------------------------------------------------------------------

@modell
def ruestwerk_sockel():
    """Sockel des Rüstwerks (Radius 1,95 m, 0,3 m hoch): genieteter Stahlring, oben das Deck mit der Ringrinne für den
    flüssigen Kristall, sechs Speichenrinnen zum Kristallbrunnen in der Mitte, zwischen ihnen die Schultern der sechs
    Werkzeugarme (bei 0°, 60° …; Gelenk in 0,8 m Höhe). Bei 180° (−x) kommt die Bodenrinne der Schmelze an."""
    m = Modell("ruestwerk_sockel")
    h = SOCKEL_H
    # Fußring mit Fase und Warnkante, Mantel aus zwölf genieteten Platten
    m.drehteil([(0.0, 0.0), (SOCKEL_R + 0.07, 0.0), (SOCKEL_R + 0.07, 0.05), (SOCKEL_R + 0.02, 0.075), (SOCKEL_R, 0.075),
                (SOCKEL_R, h - 0.03), (SOCKEL_R - 0.03, h), (RINNE_R + 0.09, h)], (0, 0, 0), GUSS, 48)
    for i in range(12):
        w = i * 30.0 + 15.0
        x, y, _ = _polar(SOCKEL_R + 0.004, w)
        m.kasten((0.012, 0.86, 0.15), (x, y, 0.165), DECK if i % 2 else WEHR_DUNKEL, 0.004, (0, 0, w))
        for dz in (0.11, 0.22):
            for dw in (-11.5, 11.5):
                _niete(m, _polar(SOCKEL_R + 0.012, w + dw, dz), 0.011)
    _reif(m, SOCKEL_R - 0.005, SOCKEL_R + 0.012, 0.255, 0.27, MESSING, 48)
    # Ringrinne: Trog mit flüssigem Kristall, darüber Stege
    _reif(m, RINNE_R - 0.09, RINNE_R + 0.09, 0.0, h - 0.05, STAHL_DUNKEL, 48)
    _reif(m, RINNE_R - 0.075, RINNE_R + 0.075, h - 0.052, h - 0.035, FLUSS, 48)
    for i in range(36):
        w = i * 10.0 + 5.0
        x, y, _ = _polar(RINNE_R, w)
        m.kasten((0.2, 0.018, 0.016), (x, y, h - 0.008), GUSS, 0.003, (0, 0, w))
    # Deck innen (dunkler Stahl), Fugen der sechs Deckplatten
    m.drehteil([(0.6, 0.0), (0.6, h), (RINNE_R - 0.09, h), (RINNE_R - 0.09, 0.0)], (0, 0, 0), DECK, 48)
    _reif(m, RINNE_R - 0.13, RINNE_R - 0.09, h - 0.002, h + 0.008, MESSING, 48)
    # Speichenrinnen bei 30°, 90° …: gusseiserner Rahmen, Kristall darin, drei Stege
    for i in range(6):
        w = i * 60.0 + 30.0
        mitte = (RINNE_R - 0.09 + 0.56) / 2.0
        lang = RINNE_R - 0.09 - 0.56
        x, y, _ = _polar(mitte, w)
        m.kasten((lang, 0.2, 0.024), (x, y, h - 0.004), GUSS, 0.005, (0, 0, w), boden=True)
        m.kasten((lang + 0.02, 0.1, 0.028), (x, y, h - 0.004), FLUSS, 0.0, (0, 0, w), boden=True)
        for k in range(4):
            sx, sy, _ = _polar(0.72 + k * 0.27, w)
            m.kasten((0.03, 0.2, 0.014), (sx, sy, h + 0.02), GUSS, 0.003, (0, 0, w), boden=True)
    # Kristallbrunnen: Kragen aus Guss und Messing, glühender Grund, Gitter, Kupferspule, Dorn
    m.drehteil([(0.6, h), (0.6, h + 0.1), (0.56, h + 0.13), (0.5, h + 0.13), (0.47, h + 0.05), (0.47, h - 0.06)], (0, 0, 0), GUSS, 36)
    _reif(m, 0.5, 0.565, h + 0.128, h + 0.142, MESSING, 36)
    for i in range(12):
        _niete(m, _polar(0.585, i * 30.0, h + 0.115), 0.013, MESSING)
    m.drehteil([(0.0, h - 0.06), (0.47, h - 0.06)], (0, 0, 0), KERN, 36)
    for r in (0.16, 0.3, 0.42):
        m.ring(r, 0.012, (0, 0, h + 0.04), STAHL_DUNKEL, 32, 6)
    for k in range(3):
        m.kasten((0.94, 0.022, 0.022), (0, 0, h + 0.04), STAHL_DUNKEL, 0.004, (0, 0, k * 60.0))
    for k in range(5):
        m.ring(0.085, 0.014, (0, 0, h + 0.07 + k * 0.03), KUPFER, 20, 6)
    m.drehteil([(0.0, h + 0.03), (0.06, h + 0.03), (0.05, h + 0.2), (0.018, h + 0.34), (0.0, h + 0.36)], (0, 0, 0), CHROM, 16)
    m.kugel(0.022, (0, 0, h + 0.365), KERN, 10)
    # sechs Schultern: Fuß, Drehkranz, Gabel bis zum Gelenk, Bolzen, Schlauch, Lämpchen
    for i in range(6):
        w = i * 60.0
        a = math.radians(w)
        cx, cy = ARM_R * math.cos(a), ARM_R * math.sin(a)

        def lok(dx: float, dy: float, dz: float):
            """dx = zur Mitte hin, dy = quer."""
            return (cx - dx * math.cos(a) + dy * math.sin(a), cy - dx * math.sin(a) - dy * math.cos(a), dz)

        m.zylinder(0.31, 0.07, (cx, cy, h), GUSS, 24, fase=0.012)
        for k in range(8):
            _niete(m, (cx + 0.265 * math.cos(k * math.pi / 4 + 0.39), cy + 0.265 * math.sin(k * math.pi / 4 + 0.39), h + 0.07), 0.016)
        m.zylinder(0.24, 0.16, (cx, cy, h + 0.07), WEHR, 24, fase=0.01)
        _reif(m, 0.235, 0.25, h + 0.13, h + 0.16, MESSING, 24, (cx, cy, 0))
        m.zylinder(0.2, 0.04, (cx, cy, h + 0.23), STAHL_DUNKEL, 24, fase=0.006)
        for s in (-1, 1):
            # Wange der Gabel: unten breit, oben rund um den Bolzen
            m.kasten((0.2, 0.045, SCHULTER - h - 0.27), lok(0, s * 0.135, h + 0.27), WEHR, 0.012, (0, 0, w), boden=True)
            m.zylinder(0.11, 0.045, lok(0, s * 0.1575, SCHULTER), WEHR, 18, (90, 0, w), 0.008)
            m.zylinder(0.045, 0.03, lok(0, s * 0.16 + s * 0.012, SCHULTER), STAHL_HELL, 12, (90 if s > 0 else -90, 0, w), 0.006)
        m.kasten((0.06, 0.26, 0.1), lok(-0.1, 0, h + 0.27), WEHR_DUNKEL, 0.01, (0, 0, w), boden=True)
        # Schlauch von hinten in das Deck, Lämpchen außen
        m.rohr([lok(-0.2, 0.06, h + 0.2), lok(-0.33, 0.07, h + 0.16), lok(-0.4, 0.05, h + 0.02)], 0.022, GUMMI, 8, glatt=3)
        m.rohr([lok(-0.2, -0.06, h + 0.2), lok(-0.31, -0.08, h + 0.14), lok(-0.37, -0.06, h + 0.02)], 0.016, KUPFER, 8, glatt=3)
        m.zylinder(0.022, 0.03, lok(-0.245, 0, h + 0.12), MESSING, 10, (90, 0, w + 90), 0.004)
        m.kugel(0.02, lok(-0.275, 0, h + 0.12), STATUS, 8)
        # Kabelkanal vom Fuß bis zum Rand (Brücke über die Ringrinne)
        kx, ky, _ = _polar((ARM_R + 0.31 + SOCKEL_R - 0.03) / 2.0, w)
        m.kasten((SOCKEL_R - 0.03 - ARM_R - 0.31, 0.11, 0.035), (kx, ky, h), STAHL_DUNKEL, 0.008, (0, 0, w), boden=True)
    # Zulauf der Schmelze bei 180°: Rutsche vom Boden auf das Deck, mit Kristall
    m.kasten((0.34, 0.26, 0.05), (-SOCKEL_R - 0.11, 0, 0.19), GUSS, 0.008, (0, -52, 0))
    m.kasten((0.36, 0.1, 0.056), (-SOCKEL_R - 0.11, 0, 0.19), FLUSS, 0.0, (0, -52, 0))
    m.kasten((0.3, 0.2, 0.03), (-SOCKEL_R + 0.09, 0, h - 0.012), GUSS, 0.005, boden=True)
    m.kasten((0.32, 0.1, 0.034), (-SOCKEL_R + 0.09, 0, h - 0.012), FLUSS, 0.0, boden=True)
    m.fertig(verdeckung=0.7, weite=0.45, strahlen=28)


@modell
def ruestwerk_ablage():
    """Ablage vor dem Sockel (Ursprung = Standfläche, Blick −y): gusseiserner Fuß, schräge Platte mit zwei Gabeln, in die
    man die Waffe legt, Messingschild, Glimmfeld für Stufe und Preis, Schlagknopf rechts."""
    m = Modell("ruestwerk_ablage")
    m.drehteil([(0.0, 0.0), (0.3, 0.0), (0.3, 0.04), (0.2, 0.08), (0.11, 0.14), (0.09, 0.8), (0.14, 0.88), (0.0, 0.88)], (0, 0, 0), GUSS, 20)
    _reif(m, 0.09, 0.105, 0.3, 0.33, MESSING, 20)
    _reif(m, 0.09, 0.105, 0.7, 0.73, MESSING, 20)
    m.kasten((1.1, 0.46, 0.05), (0, 0.0, 0.93), DECK, 0.012, (18, 0, 0))
    m.kasten((1.0, 0.4, 0.01), (0, -0.004, 0.958), SAMT, 0.0, (18, 0, 0))
    for sx in (-1, 1):
        m.kasten((0.05, 0.05, 0.14), (sx * 0.3, 0.06, 0.95), MESSING, 0.008, boden=True)
        for sy in (-1, 1):
            m.kasten((0.05, 0.022, 0.07), (sx * 0.3, 0.06 + sy * 0.045, 1.09), MESSING, 0.006, boden=True)
        m.kasten((0.03, 0.44, 0.08), (sx * 0.56, 0.0, 0.93), WEHR, 0.008, (18, 0, 0))
    # Glimmfeld vorn an der Kante, Schild darüber
    m.kasten((0.5, 0.03, 0.13), (-0.16, -0.235, 0.83), STAHL_DUNKEL, 0.008, (18, 0, 0))
    m.kasten((0.44, 0.012, 0.09), (-0.16, -0.252, 0.826), ANZEIGE, 0.002, (18, 0, 0))
    # Schlagknopf rechts auf eigenem Sockel
    m.zylinder(0.075, 0.05, (0.36, -0.14, 0.905), STAHL_DUNKEL, 16, (18, 0, 0), 0.008)
    m.zylinder(0.055, 0.035, (0.36, -0.155, 0.95), WEHR, 16, (18, 0, 0), 0.012)
    m.rohr([(0.36, 0.2, 0.9), (0.3, 0.26, 0.6), (0.12, 0.2, 0.2), (0.08, 0.3, 0.02)], 0.02, GUMMI, 8, glatt=3)
    m.fertig(verdeckung=0.6, weite=0.3)


# --- Krone und Kreisel -----------------------------------------------------------------------------------------------

@modell
def ruestwerk_krone():
    """Krone über dem Sockel (Ursprung = Mitte am Boden, hängt an der Decke in 5 m): Deckenplatte, vier Hänger, doppelter
    Ringträger (Radius 1,45 m) mit Lichtband und sechs Strahlern, in der Mitte der Bündler mit Kühlrippen und Kupferspule,
    darunter die Spindel, an der der Kreisel hängt (Lager bei z = 2,5)."""
    m = Modell("ruestwerk_krone")
    m.zylinder(1.0, 0.06, (0, 0, DECKE - 0.06), GUSS, 32, fase=0.01)
    for i in range(8):
        _niete(m, _polar(0.9, i * 45.0 + 22.5, DECKE - 0.06), 0.022)
    r = 1.45
    for z in (3.62, 3.9):
        m.ring(r, 0.04, (0, 0, z), DECK, 48, 8)
    _reif(m, r - 0.012, r + 0.012, 3.67, 3.85, WEHR_DUNKEL, 48)
    _reif(m, r - 0.03, r - 0.012, 3.72, 3.8, KRANZ, 48)
    for i in range(24):
        w = i * 15.0
        x, y, _ = _polar(r + 0.016, w)
        m.kasten((0.014, 0.03, 0.3), (x, y, 3.76), DECK, 0.004, (0, 0, w))
    for i in range(4):
        w = i * 90.0 + 45.0
        m.rohr([_polar(0.78, w, DECKE - 0.06), _polar(r, w, 3.94)], 0.028, STAHL_DUNKEL, 8)
        m.rohr([_polar(0.3, w, 4.3), _polar(r, w, 3.9)], 0.02, STAHL_DUNKEL, 8)
    # sechs Strahler am Ring, nach innen unten gerichtet (über den Lücken zwischen den Armen)
    for i in range(6):
        w = i * 60.0 + 30.0
        x, y, _ = _polar(r - 0.02, w)
        m.kasten((0.08, 0.06, 0.12), (x, y, 3.56), STAHL_DUNKEL, 0.008, (0, 0, w))
        lx, ly, _ = _polar(r - 0.16, w)
        m.zylinder(0.1, 0.2, (lx, ly, 3.52), DECK, 16, (0, -128, w), 0.012, radius_oben=0.075)
        m.zylinder(0.085, 0.012, (lx, ly, 3.52), STRAHLER, 16, (0, 52, w), 0.0)
    # Bündler: Hals, Kühlrippen, Spule, Düse; die Spindel reicht bis zum Lager des Kreisels
    m.zylinder(0.3, 0.42, (0, 0, DECKE - 0.48), DECK, 24, fase=0.02)
    for k in range(7):
        m.zylinder(0.4, 0.022, (0, 0, 4.08 + k * 0.062), STAHL_DUNKEL, 28, fase=0.005)
    m.zylinder(0.24, 0.5, (0, 0, 4.04), GUSS, 24, fase=0.01)
    m.zylinder(0.27, 0.34, (0, 0, 3.7), WEHR, 24, fase=0.02)
    for k in range(7):
        m.ring(0.2, 0.024, (0, 0, 3.4 + k * 0.045), KUPFER, 24, 6)
    m.zylinder(0.17, 0.36, (0, 0, 3.36), STAHL_DUNKEL, 20, fase=0.01)
    m.drehteil([(0.0, 3.36), (0.21, 3.36), (0.21, 3.3), (0.13, 3.16), (0.075, 3.08), (0.075, 2.62), (0.11, 2.58), (0.11, 2.5),
                (0.0, 2.5)], (0, 0, 0), DECK, 24)
    _reif(m, 0.11, 0.122, 2.52, 2.56, MESSING, 24)
    _reif(m, 0.075, 0.09, 3.0, 3.04, MESSING, 24)
    _reif(m, 0.072, 0.082, 2.7, 2.95, KRANZ, 24)
    # Kabelbündel von der Decke zum Ring und Schläuche zum Bündler
    z = random.Random(41)
    for i in range(6):
        w = i * 60.0 + z.uniform(-8, 8)
        m.rohr([_polar(0.55, w, DECKE - 0.06), _polar(0.95, w + 6, 4.35), _polar(1.25, w + 3, 3.85), _polar(r - 0.03, w, 3.94)],
               0.022, GUMMI, 8, glatt=4)
    for w in (20.0, 140.0, 260.0):
        m.rohr([_polar(0.36, w, 4.5), _polar(0.52, w + 10, 4.0), _polar(0.36, w + 20, 3.62), _polar(0.22, w + 20, 3.55)], 0.03,
               KUPFER, 8, glatt=4)
    m.fertig(verdeckung=0.6, boden=False, weite=0.4, strahlen=24)


def _kreiselring(name: str, r: float, aussen: str, innen: str) -> None:
    """Ein Ring des Kreisels, stehend in der xz-Ebene (Blick −y): Reif aus dunklem Stahl mit Messingkanten und leuchtender
    Einlage, Zapfen außen (aussen: 'z' oben/unten oder 'x' links/rechts), Lageraugen innen (innen ebenso, '' = Halter
    der Waffe)."""
    m = Modell(name)
    kipp = (90, 0, 0)
    b = 0.05     # halbe Breite des Reifs (quer zur Ringebene)
    m.drehteil([(r - 0.022, -b), (r + 0.022, -b), (r + 0.03, -b + 0.012), (r + 0.03, b - 0.012), (r + 0.022, b), (r - 0.022, b),
                (r - 0.022, -b)], (0, 0, 0), DECK, 56, kipp)
    for s in (-1, 1):
        m.ring(r + 0.027, 0.008, (0, s * (b - 0.006), 0), MESSING, 56, 6, kipp)
        m.drehteil([(r - 0.012, 0.0), (r + 0.012, 0.0)], (0, s * (b + 0.001), 0), RINGLICHT, 56, kipp)
    # Kerben außen, wie ein Zahnkranz
    for i in range(36):
        w = math.radians(i * 10.0 + 5.0)
        m.kasten((0.02, 0.07, 0.03), ((r + 0.036) * math.cos(w), 0, (r + 0.036) * math.sin(w)), GUSS, 0.004,
                 (0, -math.degrees(w), 0))
    for achse, weg in ((aussen, 1), (innen, -1)):
        if achse == "":
            continue
        for s in (-1, 1):
            rr = r + (0.03 if weg > 0 else -0.022)
            if achse == "z":
                ort = (0, 0, s * rr)
                d = (0, 0, 0) if s * weg > 0 else (180, 0, 0)
            else:
                ort = (s * rr, 0, 0)
                d = (0, 90 if s * weg > 0 else -90, 0)
            m.zylinder(0.036, 0.05 if weg > 0 else 0.035, ort, STAHL_HELL, 14, d, 0.006)
            m.zylinder(0.052, 0.016, ort, MESSING, 14, d, 0.004)
    if innen == "":
        # innerster Ring: zwei Halter mit glühender Spitze, zwischen denen die Waffe schwebt
        for s in (-1, 1):
            m.zylinder(0.03, 0.07, (s * (r - 0.022), 0, 0), MESSING, 12, (0, -90 * s, 0), 0.006, radius_oben=0.014)
            m.kugel(0.016, (s * (r - 0.1), 0, 0), RINGLICHT, 8)
    m.fertig(verdeckung=0.45, boden=False, weite=0.12, strahlen=16)


@modell
def ruestwerk_ring_a():
    """Äußerer Kreiselring (Radius 0,84 m): hängt mit dem oberen Zapfen an der Spindel der Krone, dreht um die Hochachse."""
    _kreiselring("ruestwerk_ring_a", RINGE[0], "z", "x")


@modell
def ruestwerk_ring_b():
    """Mittlerer Kreiselring (Radius 0,7 m): kippt im äußeren um die Querachse."""
    _kreiselring("ruestwerk_ring_b", RINGE[1], "x", "z")


@modell
def ruestwerk_ring_c():
    """Innerer Kreiselring (Radius 0,56 m): dreht im mittleren um die Hochachse, hält die Waffe."""
    _kreiselring("ruestwerk_ring_c", RINGE[2], "z", "")


# --- Werkzeugarme ----------------------------------------------------------------------------------------------------

@modell
def ruestarm_oberarm():
    """Oberarm eines Werkzeugarms (Ursprung = Schultergelenk, Achse quer = x, Arm längs +z, 0,95 m bis zum Ellbogen;
    die Vorderseite −y zeigt zur Mitte des Sockels): zwei rote Wangen, Querstege, Hydraulikzylinder auf dem Rücken."""
    m = Modell("ruestarm_oberarm")
    m.zylinder(0.1, 0.225, (-0.1125, 0, 0), STAHL_DUNKEL, 18, (0, 90, 0), 0.01)
    for s in (-1, 1):
        m.platte([(-0.085, -0.06), (0.085, -0.06), (0.06, OBERARM + 0.03), (-0.06, OBERARM + 0.03)], 0.03,
                 (s * 0.082 - 0.015, 0, 0), WEHR, (90, 0, 90), 0.006)
        m.zylinder(0.085, 0.03, (s * 0.082 - 0.015, 0, OBERARM), WEHR, 16, (0, 90, 0), 0.006)
        for z in (0.2, 0.48, 0.74):
            _niete(m, (s * 0.099, -0.035, z), 0.009)
            _niete(m, (s * 0.099, 0.035, z), 0.009)
    for z in (0.22, 0.5, 0.76):
        m.kasten((0.15, 0.09, 0.03), (0, 0, z), WEHR_DUNKEL, 0.006)
    m.zylinder(0.07, 0.19, (-0.095, 0, OBERARM), STAHL_DUNKEL, 16, (0, 90, 0), 0.008)
    # Hydraulik auf dem Rücken (+y): Zylinder, Kolbenstange, Augen
    m.zylinder(0.042, 0.42, (0, 0.105, 0.1), DECK, 14, fase=0.008)
    m.zylinder(0.02, 0.3, (0, 0.105, 0.52), CHROM, 10, fase=0.0)
    _reif(m, 0.042, 0.05, 0.5, 0.53, MESSING, 14, (0, 0.105, 0))
    for z in (0.1, 0.82):
        m.zylinder(0.03, 0.07, (-0.035, 0.105, z), STAHL_HELL, 10, (0, 90, 0), 0.005)
        m.kasten((0.05, 0.07, 0.05), (0, 0.065, z), WEHR_DUNKEL, 0.008)
    # Schlauch und Kabel an der Vorderseite
    m.rohr([(0.045, -0.07, 0.08), (0.05, -0.085, 0.4), (0.04, -0.08, 0.78), (0.03, -0.06, 0.92)], 0.014, GUMMI, 8, glatt=3)
    m.rohr([(-0.045, -0.07, 0.1), (-0.05, -0.08, 0.5), (-0.035, -0.07, 0.9)], 0.009, KUPFER, 6, glatt=3)
    m.kasten((0.1, 0.012, 0.16), (0, -0.066, 0.34), WARN, 0.002)
    m.fertig(verdeckung=0.55, boden=False, weite=0.15, strahlen=20)


@modell
def ruestarm_unterarm():
    """Unterarm (Ursprung = Ellbogen, längs +z, 0,72 m bis zum Flansch für den Werkzeugkopf): Kastenträger, der sich zum
    Flansch verjüngt, Drehkranz, Schlauchbogen."""
    m = Modell("ruestarm_unterarm")
    m.zylinder(0.075, 0.13, (-0.065, 0, 0), WEHR, 16, (0, 90, 0), 0.008)
    m.platte([(-0.062, -0.05), (0.062, -0.05), (0.04, 0.58), (-0.04, 0.58)], 0.1, (-0.05, 0, 0), WEHR, (90, 0, 90), 0.008)
    m.kasten((0.105, 0.06, 0.2), (0, 0, 0.16), WEHR_DUNKEL, 0.008, boden=True)
    for z in (0.14, 0.44):
        for s in (-1, 1):
            _niete(m, (s * 0.052, 0, z), 0.009)
    m.zylinder(0.055, 0.07, (0, 0, 0.56), DECK, 16, fase=0.008)
    m.zylinder(0.07, 0.035, (0, 0, 0.63), STAHL_DUNKEL, 18, fase=0.006)
    _reif(m, 0.07, 0.078, 0.64, 0.655, MESSING, 18)
    m.zylinder(0.06, 0.055, (0, 0, 0.665), STAHL_HELL, 18, fase=0.006)
    m.rohr([(0.03, -0.055, 0.02), (0.04, -0.11, 0.2), (0.03, -0.09, 0.45), (0.02, -0.06, 0.6)], 0.013, GUMMI, 8, glatt=3)
    m.kugel(0.014, (0, -0.056, 0.36), STATUS, 8)
    m.fertig(verdeckung=0.55, boden=False, weite=0.12, strahlen=20)


def _kopf(name: str) -> Modell:
    """Werkzeugkopf: Ursprung = Flansch des Unterarms, Werkzeug längs +z."""
    m = Modell(name)
    m.zylinder(0.058, 0.03, (0, 0, 0), STAHL_DUNKEL, 16, fase=0.005)
    return m


@modell
def ruestkopf_schweiss():
    """Schweißbrenner: Griffstück, Kupferdüse mit glühender Spitze, Gasrohr."""
    m = _kopf("ruestkopf_schweiss")
    m.zylinder(0.045, 0.12, (0, 0, 0.03), DECK, 14, fase=0.008)
    m.drehteil([(0.0, 0.15), (0.04, 0.15), (0.03, 0.22), (0.014, 0.3), (0.0, 0.3)], (0, 0, 0), KUPFER, 14)
    m.kugel(0.014, (0, 0, 0.305), SPITZE, 8)
    m.rohr([(0.05, 0, 0.02), (0.075, 0, 0.12), (0.045, 0, 0.21)], 0.01, MESSING, 6, glatt=3)
    m.fertig(verdeckung=0.45, boden=False, weite=0.08, strahlen=14)
    return m


@modell
def ruestkopf_fraese():
    """Fräse: Motorgehäuse mit Kühlrippen, Welle, Fräskopf mit acht Schneiden (dreht um die Längsachse)."""
    m = _kopf("ruestkopf_fraese")
    m.zylinder(0.066, 0.13, (0, 0, 0.03), WEHR_DUNKEL, 16, fase=0.01)
    for k in range(4):
        m.zylinder(0.076, 0.012, (0, 0, 0.05 + k * 0.026), STAHL_DUNKEL, 16, fase=0.003)
    m.zylinder(0.022, 0.07, (0, 0, 0.16), CHROM, 10, fase=0.0)
    m.zylinder(0.075, 0.04, (0, 0, 0.22), STAHL_HELL, 16, fase=0.006)
    for k in range(8):
        w = k * 45.0
        x, y, _ = _polar(0.078, w)
        m.kasten((0.03, 0.012, 0.044), (x, y, 0.24), CHROM, 0.002, (0, 0, w + 25))
    m.fertig(verdeckung=0.45, boden=False, weite=0.08, strahlen=14)
    return m


@modell
def ruestkopf_bohrer():
    """Bohrer: Futter mit drei Backen, Spiralbohrer (dreht um die Längsachse)."""
    m = _kopf("ruestkopf_bohrer")
    m.zylinder(0.055, 0.09, (0, 0, 0.03), DECK, 14, fase=0.008)
    m.drehteil([(0.0, 0.12), (0.05, 0.12), (0.045, 0.15), (0.022, 0.19), (0.0, 0.19)], (0, 0, 0), STAHL_HELL, 12)
    m.zylinder(0.012, 0.16, (0, 0, 0.18), CHROM, 8, fase=0.0, radius_oben=0.003)
    wendel = [(0.014 * math.cos(t * 2.4), 0.014 * math.sin(t * 2.4), 0.19 + t * 0.012) for t in range(12)]
    m.rohr(wendel, 0.005, STAHL_DUNKEL, 5, glatt=1)
    m.fertig(verdeckung=0.45, boden=False, weite=0.08, strahlen=14)
    return m


@modell
def ruestkopf_niet():
    """Niethammer: Druckluftzylinder, Kolbenstange, Döpper; Luftschlauch seitlich."""
    m = _kopf("ruestkopf_niet")
    m.zylinder(0.06, 0.16, (0, 0, 0.03), WEHR, 16, fase=0.012)
    _reif(m, 0.06, 0.066, 0.05, 0.07, MESSING, 16)
    _reif(m, 0.06, 0.066, 0.15, 0.17, MESSING, 16)
    m.zylinder(0.026, 0.07, (0, 0, 0.19), CHROM, 12, fase=0.0)
    m.zylinder(0.04, 0.045, (0, 0, 0.255), STAHL_DUNKEL, 12, fase=0.008)
    m.rohr([(0.06, 0, 0.14), (0.1, 0, 0.1), (0.085, 0, 0.0)], 0.012, GUMMI, 6, glatt=3)
    m.fertig(verdeckung=0.45, boden=False, weite=0.08, strahlen=14)
    return m


@modell
def ruestkopf_greifer():
    """Greifer: Handwurzel, drei gekrümmte Finger mit Gummibacken."""
    m = _kopf("ruestkopf_greifer")
    m.zylinder(0.055, 0.07, (0, 0, 0.03), DECK, 14, fase=0.008)
    for k in range(3):
        w = k * 120.0 + 90.0
        a = math.radians(w)
        c, s = math.cos(a), math.sin(a)
        m.rohr([(0.04 * c, 0.04 * s, 0.09), (0.085 * c, 0.085 * s, 0.17), (0.07 * c, 0.07 * s, 0.25), (0.035 * c, 0.035 * s, 0.3)],
               0.016, STAHL_HELL, 8, glatt=3)
        m.kugel(0.022, (0.085 * c, 0.085 * s, 0.17), WEHR, 8)
        m.kugel(0.018, (0.03 * c, 0.03 * s, 0.305), GUMMI, 8)
    m.fertig(verdeckung=0.45, boden=False, weite=0.08, strahlen=14)
    return m


@modell
def ruestkopf_nadel():
    """Kristallnadel: Glasampulle mit flüssigem Kristall zwischen Messingkappen, lange Hohlnadel."""
    m = _kopf("ruestkopf_nadel")
    m.zylinder(0.05, 0.03, (0, 0, 0.03), MESSING, 14, fase=0.006)
    m.zylinder(0.03, 0.14, (0, 0, 0.06), SPITZE, 12, fase=0.0)
    m.zylinder(0.044, 0.14, (0, 0, 0.06), KRISTALLGLAS, 14, fase=0.0, deckel=False)
    m.drehteil([(0.0, 0.2), (0.05, 0.2), (0.045, 0.225), (0.016, 0.25), (0.0, 0.25)], (0, 0, 0), MESSING, 14)
    for w in (0.0, 120.0, 240.0):
        x, y, _ = _polar(0.047, w)
        m.zylinder(0.005, 0.14, (x, y, 0.06), MESSING, 6, fase=0.0)
    m.zylinder(0.006, 0.1, (0, 0, 0.245), CHROM, 6, fase=0.0, radius_oben=0.0015)
    m.fertig(verdeckung=0.4, boden=False, weite=0.08, strahlen=14)
    return m


# --- Schmelze und Bodenrinne ------------------------------------------------------------------------------------------

@modell
def schmelze():
    """Kristallschmelze (3,0 m breit, 1,75 m tief, bis zur Decke; Rücken an der Wand y = 0, Front −y): Betonsockel,
    stehender Ofen aus genietetem Stahl mit Schamott, Feuertür mit Schauglas, Haube und Abzug, links der Trichter für
    Rohkristalle mit Rutsche in den Ofen, rechts der Bedienstand mit Ventilrädern und Manometern, vorn der Abstich: Der
    flüssige Kristall läuft über eine Rinne zum Boden (Ende bei y = −1,75)."""
    m = Modell("schmelze")
    z = random.Random(9)
    m.kasten((3.0, 1.45, 0.22), (0, -0.725, 0), BETON, 0.015, boden=True)
    m.kasten((3.02, 0.04, 0.06), (0, -1.45, 0.16), WARN, 0.004, boden=True)
    oy = -0.82      # Mitte des Ofens
    # Ofen: Mantel in drei Schüssen, Bänder, Nieten
    m.drehteil([(0.0, 0.22), (0.86, 0.22), (0.86, 0.34), (0.8, 0.38), (0.8, 2.1), (0.74, 2.3), (0.5, 2.52), (0.36, 2.6), (0.36, 2.9),
                (0.0, 2.9)], (0, oy, 0), OFEN, 32)
    for zz in (0.42, 1.02, 1.62, 2.08):
        _reif(m, 0.8, 0.83, zz, zz + 0.07, GUSS, 32, (0, oy, 0))
        for i in range(16):
            x, y, _ = _polar(0.836, i * 22.5 + 11.0)
            _niete(m, (x, oy + y, zz + 0.035), 0.014)
    # Feuertür vorn: Schamottrahmen, Türblatt mit Schauglas, Riegel, Scharniere
    m.kasten((0.74, 0.14, 0.72), (0, oy - 0.8, 0.82), SCHAMOTT, 0.02, boden=True)
    m.kasten((0.56, 0.06, 0.54), (0, oy - 0.86, 0.91), GUSS, 0.02, boden=True)
    m.zylinder(0.17, 0.05, (0, oy - 0.86, 1.2), MESSING, 20, (90, 0, 0), 0.01)
    m.zylinder(0.135, 0.02, (0, oy - 0.9, 1.2), GLUT, 20, (90, 0, 0), 0.0)
    for k in (-1, 0, 1):
        m.kasten((0.012, 0.014, 0.27), (k * 0.06, oy - 0.92, 1.2), GUSS, 0.002)
    m.kasten((0.3, 0.03, 0.045), (0.12, oy - 0.9, 0.99), STAHL_DUNKEL, 0.006)
    for zz in (1.0, 1.36):
        m.zylinder(0.026, 0.1, (-0.3, oy - 0.88, zz - 0.05), STAHL_DUNKEL, 8, fase=0.004)
    # drei Schaugläser am Mantel (Glut)
    for w, zz in ((-52.0, 1.36), (-128.0, 1.36), (-90.0, 1.86)):
        x, y, _ = _polar(0.8, w)
        m.zylinder(0.085, 0.05, (x, oy + y, zz), MESSING, 14, (90, 0, w + 90), 0.008)
        m.zylinder(0.06, 0.012, (x * 1.06, oy + y * 1.06, zz), GLUT, 14, (90, 0, w + 90), 0.0)
    # Haube und Abzug bis zur Decke, mit Schelle und Wandhalter
    m.kasten((0.62, 0.62, 0.26), (0, oy, 2.86), GUSS, 0.02, boden=True)
    m.kasten((0.46, 0.46, DECKE - 3.1), (0, oy, 3.1), DECK, 0.012, boden=True)
    for zz in (3.5, 4.3):
        m.kasten((0.52, 0.52, 0.06), (0, oy, zz), STAHL_DUNKEL, 0.008, boden=True)
    m.kasten((0.08, 0.6, 0.06), (0, -0.3, 4.3), STAHL_DUNKEL, 0.008, boden=True)
    # Abstich: Schnauze unter der Tür, Rinne schräg hinunter bis vor den Sockel, dann flach bis y = −1,75
    m.kasten((0.3, 0.3, 0.16), (0, oy - 0.86, 0.62), GUSS, 0.02, boden=True)
    m.kasten((0.13, 0.32, 0.03), (0, oy - 0.87, 0.75), FLUSS, 0.0, boden=True)
    lang = 0.62
    m.kasten((0.26, lang, 0.07), (0, -1.5, 0.41), GUSS, 0.01, (48, 0, 0))
    m.kasten((0.1, lang + 0.02, 0.076), (0, -1.5, 0.412), FLUSS, 0.0, (48, 0, 0))
    m.kasten((0.3, 0.2, 0.16), (0, -1.66, 0.0), GUSS, 0.012, boden=True)
    m.kasten((0.1, 0.22, 0.166), (0, -1.66, 0.0), FLUSS, 0.0, boden=True)
    for s in (-1, 1):
        m.kasten((0.03, 0.05, 0.42), (s * 0.15, -1.36, 0.22), STAHL_DUNKEL, 0.006, boden=True)
    # links: Trichter auf vier Beinen, voll Rohkristall, Rutsche in den Ofen
    tx, ty = -1.05, -0.62
    m.drehteil([(0.12, 1.9), (0.5, 2.5), (0.5, 2.62), (0.47, 2.62), (0.47, 2.52), (0.1, 1.93)], (tx, ty, 0), WEHR, 4, (0, 0, 45))
    m.kasten((0.2, 0.2, 0.22), (tx, ty, 1.7), GUSS, 0.012, boden=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.rohr([(tx + sx * 0.4, ty + sy * 0.4, 0.22), (tx + sx * 0.33, ty + sy * 0.33, 2.52)], 0.028, STAHL_DUNKEL, 8)
    for zz in (0.9, 1.6):
        for sx, sy, lx, ly in ((0, -1, 0.72, 0.03), (0, 1, 0.72, 0.03), (-1, 0, 0.03, 0.72), (1, 0, 0.03, 0.72)):
            m.kasten((lx, ly, 0.03), (tx + sx * 0.37, ty + sy * 0.37, zz), STAHL_DUNKEL, 0.004)
    m.rohr([(tx + 0.1, ty - 0.02, 1.76), (tx + 0.42, ty - 0.1, 1.6), (tx + 0.62, ty - 0.16, 1.5)], 0.085, GUSS, 10, glatt=2)
    for i in range(16):
        w = z.uniform(0, 360)
        rr = z.uniform(0.0, 0.33)
        x, y, _ = _polar(rr, w)
        hh = z.uniform(0.1, 0.24)
        m.zylinder(z.uniform(0.04, 0.075), hh, (tx + x, ty + y, 2.46), ROH, 5, (z.uniform(-28, 28), z.uniform(-28, 28), w),
                   0.0, radius_oben=0.008)
    # rechts: Bedienstand mit Tafel, Manometern, zwei Ventilrädern, Rohren in die Wand und zum Ofen
    bx = 1.12
    m.kasten((0.62, 0.1, 1.5), (bx, -1.18, 0.22), DECK, 0.014, boden=True)
    m.kasten((0.56, 0.02, 0.62), (bx, -1.24, 1.36), EICHE, 0.006)
    for i in range(3):
        _uhr(m, bx - 0.17 + i * 0.17, -1.25, 1.52, 0.07)
    m.kasten((0.36, 0.012, 0.09), (bx, -1.256, 1.2), MESSING, 0.004)
    _handrad(m, (bx - 0.13, -1.28, 0.86), 0.12)
    _handrad(m, (bx + 0.15, -1.28, 0.62), 0.1)
    m.rohr([(bx - 0.13, -1.2, 0.86), (bx - 0.13, -0.95, 0.86), (0.84, -0.9, 0.86)], 0.04, KUPFER, 10, glatt=2)
    m.rohr([(bx + 0.15, -1.2, 0.62), (bx + 0.15, -0.5, 0.62), (bx + 0.15, -0.3, 1.2), (bx + 0.15, -0.3, 3.4), (bx + 0.15, 0.0, 3.6)],
           0.045, STAHL, 10, glatt=2)
    m.rohr([(bx - 0.2, -0.24, 0.22), (bx - 0.2, -0.24, 4.2), (bx - 0.2, 0.0, 4.4)], 0.06, WEHR_DUNKEL, 10, glatt=2)
    for zz in (1.3, 2.6, 3.8):
        m.kasten((0.2, 0.26, 0.04), (bx - 0.2, -0.13, zz), STAHL_DUNKEL, 0.006)
    # großer Abstichhebel links der Tür
    m.kasten((0.08, 0.1, 0.14), (-0.52, oy - 0.74, 0.7), STAHL_DUNKEL, 0.01, boden=True)
    m.rohr([(-0.52, oy - 0.78, 0.78), (-0.56, oy - 0.98, 1.28)], 0.018, STAHL_HELL, 8)
    m.kugel(0.04, (-0.56, oy - 0.99, 1.3), WEHR, 10)
    m.fertig(verdeckung=0.7, wand=0.0, weite=0.5, strahlen=28)


@modell
def schmelzrinne():
    """Ein Meter Bodenrinne (längs x, Mitte im Ursprung, 0,26 m breit, 4 cm hoch): gusseiserner Rahmen mit schrägen
    Kanten, darin der flüssige Kristall, vier Stege. Man läuft darüber."""
    m = Modell("schmelzrinne")
    m.platte([(-0.13, 0.0), (0.13, 0.0), (0.085, 0.036), (-0.085, 0.036)], 1.0, (-0.5, 0, 0), GUSS, (90, 0, 90), 0.003)
    m.kasten((1.004, 0.1, 0.04), (0, 0, 0), FLUSS, 0.0, boden=True)
    for i in range(4):
        m.kasten((0.03, 0.17, 0.012), (-0.375 + i * 0.25, 0, 0.032), GUSS, 0.003, boden=True)
    for i in range(2):
        for s in (-1, 1):
            _niete(m, (-0.25 + i * 0.5, s * 0.1, 0.022), 0.009)
    m.fertig(verdeckung=0.4, weite=0.1, strahlen=14)


# --- Mutationspult ---------------------------------------------------------------------------------------------------

PULT_BREITE = 2.3
HEBEL_X = 0.68         # Abstand der drei Hebel
HEBEL_Y = -0.2         # Drehpunkt der Hebel (y, z)
HEBEL_Z = 0.98
ROEHRE_Y = 0.16
ROEHRE_Z = 1.2         # Unterkante der Glasröhren


@modell
def mutationspult():
    """Mutationspult (2,3 m breit, 0,8 m tief, Ursprung = Mitte der Standfläche, Front −y): schweres Pult aus Guss und
    Eiche. Auf dem Aufsatz drei Glasröhren, in denen je eine Kristallprobe schwebt (leucht-m1 … m3), davor je ein
    Schlitz für den Hebel (mutationshebel) und ein dunkles Feld für den Namen. Oben ein Sammelrohr, links ein Manometer."""
    m = Modell("mutationspult")
    m.kasten((PULT_BREITE, 0.8, 0.1), (0, 0, 0), GUSS, 0.015, boden=True)
    m.kasten((PULT_BREITE - 0.1, 0.66, 0.74), (0, 0.02, 0.1), EICHE, 0.012, boden=True)
    for i in (-1, 0, 1):
        m.kasten((0.56, 0.012, 0.5), (i * HEBEL_X, -0.316, 0.47), EICHE_HELL, 0.008)
        m.kasten((0.4, 0.008, 0.34), (i * HEBEL_X, -0.323, 0.47), EICHE, 0.006)
    for s in (-1, 1):
        m.kasten((0.06, 0.74, 0.86), (s * (PULT_BREITE / 2 - 0.03), 0.0, 0.1), GUSS, 0.012, boden=True)
    # Pultplatte nach vorn geneigt, Messingkante
    m.kasten((PULT_BREITE, 0.56, 0.05), (0, -0.14, 0.92), DECK, 0.01, (20, 0, 0))
    m.kasten((PULT_BREITE, 0.03, 0.03), (0, -0.405, 0.825), MESSING, 0.008, (20, 0, 0))
    # Aufsatz hinten mit den Fassungen der Röhren
    m.kasten((PULT_BREITE, 0.36, 0.34), (0, 0.2, 0.84), GUSS, 0.012, boden=True)
    m.kasten((PULT_BREITE - 0.16, 0.012, 0.2), (0, 0.018, 1.02), EICHE, 0.006)
    for i in (-1, 0, 1):
        x = i * HEBEL_X
        st = Stoff(f"leucht-m{i + 2}", (0.75, 0.9, 1.0), 0.2, 0.0, 2.5)
        # Schlitz des Hebels: Kulisse aus Messing mit zwei Rasten
        m.kasten((0.13, 0.36, 0.014), (x, HEBEL_Y, HEBEL_Z - 0.008), MESSING, 0.004, (20, 0, 0))
        m.kasten((0.045, 0.3, 0.018), (x, HEBEL_Y, HEBEL_Z - 0.006), SCHWARZ, 0.0, (20, 0, 0))
        # Namensfeld vorn auf der Platte
        m.kasten((0.5, 0.15, 0.014), (x, -0.33, 0.862), MESSING, 0.004, (20, 0, 0))
        m.kasten((0.46, 0.115, 0.018), (x, -0.33, 0.862), SCHWARZ, 0.0, (20, 0, 0))
        # Röhre: Fuß, Glas, Probe (Doppelpyramide) zwischen zwei Elektroden, Kappe, Zuleitung zum Sammelrohr
        m.zylinder(0.17, 0.06, (x, ROEHRE_Y, 1.18), MESSING, 20, fase=0.012)
        m.zylinder(0.14, 0.62, (x, ROEHRE_Y, ROEHRE_Z + 0.04), GLAS, 20, fase=0.0, deckel=False)
        m.drehteil([(0.0, 0.0), (0.075, 0.17), (0.0, 0.36)], (x, ROEHRE_Y, ROEHRE_Z + 0.17), st, 6)
        m.zylinder(0.012, 0.1, (x, ROEHRE_Y, ROEHRE_Z + 0.04), KUPFER, 6, fase=0.0)
        m.zylinder(0.012, 0.1, (x, ROEHRE_Y, ROEHRE_Z + 0.56), KUPFER, 6, fase=0.0)
        m.zylinder(0.17, 0.07, (x, ROEHRE_Y, ROEHRE_Z + 0.66), MESSING, 20, fase=0.014)
        m.zylinder(0.035, 0.16, (x, ROEHRE_Y, ROEHRE_Z + 0.73), KUPFER, 10, fase=0.0)
        for w in (45.0, 165.0, 285.0):
            px, py, _ = _polar(0.155, w)
            m.zylinder(0.008, 0.62, (x + px, ROEHRE_Y + py, ROEHRE_Z + 0.04), MESSING, 6, fase=0.0)
    m.rohr([(-PULT_BREITE / 2 + 0.1, ROEHRE_Y, 2.1), (PULT_BREITE / 2 - 0.1, ROEHRE_Y, 2.1)], 0.05, KUPFER, 12)
    for s in (-1, 1):
        m.rohr([(s * (PULT_BREITE / 2 - 0.1), ROEHRE_Y, 2.1), (s * (PULT_BREITE / 2 - 0.1), ROEHRE_Y + 0.12, 1.9),
                (s * (PULT_BREITE / 2 - 0.1), ROEHRE_Y + 0.12, 1.18)], 0.035, KUPFER, 10, glatt=2)
        m.ring(0.058, 0.012, (s * (PULT_BREITE / 2 - 0.1), ROEHRE_Y, 2.1), MESSING, 12, 5, (0, 90, 0))
    _uhr(m, -PULT_BREITE / 2 + 0.24, 0.02, 1.1, 0.07)
    _uhr(m, PULT_BREITE / 2 - 0.24, 0.02, 1.1, 0.07)
    m.rohr([(0.9, 0.38, 0.6), (1.0, 0.5, 0.3), (0.9, 0.62, 0.02)], 0.03, GUMMI, 8, glatt=3)
    m.fertig(verdeckung=0.65, weite=0.4, strahlen=28)


@modell
def mutationshebel():
    """Hebel des Mutationspults (Ursprung = Drehpunkt, Achse x, Hebel nach oben, 0,42 m): Flachstahl, roter Kugelgriff."""
    m = Modell("mutationshebel")
    m.zylinder(0.03, 0.06, (-0.03, 0, 0), STAHL_DUNKEL, 10, (0, 90, 0), 0.004)
    m.kasten((0.028, 0.016, 0.36), (0, 0, 0), STAHL_HELL, 0.004, boden=True)
    m.zylinder(0.014, 0.04, (0, 0, 0.35), MESSING, 8, fase=0.002)
    m.kugel(0.045, (0, 0, 0.42), WEHR, 12)
    m.fertig(verdeckung=0.3, boden=False, weite=0.06, strahlen=12)


# --- Wand der Meisterstücke ------------------------------------------------------------------------------------------

@modell
def meistervitrine():
    """Ein Feld der Wand der Meisterstücke (0,96 m breit, 0,34 m tief, 2,72 m hoch; Rücken an der Wand y = 0): unten
    ein Eichenschrank mit zwei Schubladen und Messinggriffen, darüber die Vitrine mit Samt, zwei Messinghaken für die
    Waffe, Glas und einer Lichtleiste oben (leucht-vitrine), ganz oben das Gesims. Unter dem Glas das Namensfeld."""
    m = Modell("meistervitrine")
    b = 0.96
    m.kasten((b, 0.34, 0.08), (0, -0.17, 0), GUSS, 0.008, boden=True)
    m.kasten((b, 0.32, 0.82), (0, -0.16, 0.08), EICHE, 0.008, boden=True)
    for zz in (0.3, 0.66):
        m.kasten((b - 0.12, 0.014, 0.3), (0, -0.324, zz), EICHE_HELL, 0.008)
        m.kasten((b - 0.22, 0.008, 0.2), (0, -0.332, zz), EICHE, 0.006)
        m.rohr([(-0.09, -0.336, zz), (-0.07, -0.37, zz), (0.07, -0.37, zz), (0.09, -0.336, zz)], 0.009, MESSING, 6, glatt=2)
    m.kasten((b + 0.02, 0.37, 0.045), (0, -0.175, 0.9), EICHE_HELL, 0.012, boden=True)
    # Namensfeld
    m.kasten((b - 0.2, 0.014, 0.12), (0, -0.325, 1.03), MESSING, 0.004)
    m.kasten((b - 0.25, 0.018, 0.085), (0, -0.325, 1.03), SCHWARZ, 0.0)
    # Vitrine: Rückwand mit Samt, Seiten, Glas, Messingrahmen
    m.kasten((b, 0.03, 1.5), (0, -0.015, 1.1), EICHE, 0.004, boden=True)
    m.kasten((b - 0.1, 0.008, 1.38), (0, -0.034, 1.16), SAMT, 0.0, boden=True)
    for s in (-1, 1):
        m.kasten((0.05, 0.3, 1.5), (s * (b / 2 - 0.025), -0.15, 1.1), EICHE, 0.006, boden=True)
        m.kasten((0.014, 0.014, 1.38), (s * (b / 2 - 0.058), -0.3, 1.16), MESSING, 0.003, boden=True)
    m.kasten((b, 0.3, 0.06), (0, -0.15, 1.1), EICHE, 0.006, boden=True)
    m.kasten((b - 0.1, 0.006, 1.38), (0, -0.296, 1.16), VITRINENGLAS, 0.0, boden=True)
    for zz in (1.16, 2.54):
        m.kasten((b - 0.1, 0.014, 0.014), (0, -0.3, zz), MESSING, 0.003)
    # Haken für die Waffe (zwei Gabeln aus Messing)
    for s in (-1, 1):
        m.zylinder(0.009, 0.12, (s * 0.2, -0.04, 1.74), MESSING, 6, (90, 0, 0), 0.0)
        m.zylinder(0.009, 0.05, (s * 0.2, -0.155, 1.735), MESSING, 6, fase=0.0)
    # Lichtleiste oben hinter einer Blende, Gesims
    m.kasten((b, 0.3, 0.08), (0, -0.15, 2.54), EICHE, 0.006, boden=True)
    m.kasten((b - 0.14, 0.05, 0.016), (0, -0.2, 2.532), VITRINE, 0.0)
    m.kasten((b + 0.04, 0.38, 0.05), (0, -0.18, 2.62), EICHE_HELL, 0.014, boden=True)
    m.kasten((b + 0.02, 0.35, 0.05), (0, -0.165, 2.67), EICHE, 0.012, boden=True)
    m.kasten((b + 0.045, 0.01, 0.016), (0, -0.372, 2.645), MESSING, 0.003)
    m.fertig(verdeckung=0.65, wand=0.0, weite=0.35, strahlen=24)


# --- Prüfstand -------------------------------------------------------------------------------------------------------

@modell
def pruefziel():
    """Testziel des Prüfstands (Ursprung = Standfläche, Blick −y, 1,95 m hoch): Schlitten auf zwei Schienen, federnder
    Mast, Panzerplatte in Form von Rumpf und Kopf mit Ringmarken, davor Splitterschutz am Fuß."""
    m = Modell("pruefziel")
    for s in (-1, 1):
        m.kasten((0.06, 1.2, 0.05), (s * 0.34, 0, 0), STAHL, 0.006, boden=True)
    for y in (-0.5, 0.0, 0.5):
        m.kasten((0.86, 0.1, 0.03), (0, y, 0), GUSS, 0.004, boden=True)
    m.kasten((0.8, 0.5, 0.1), (0, 0.05, 0.05), WEHR_DUNKEL, 0.014, boden=True)
    m.kasten((0.78, 0.03, 0.34), (0, -0.2, 0.1), DECK, 0.008, boden=True)
    m.kasten((0.78, 0.034, 0.07), (0, -0.2, 0.3), WARN, 0.004, boden=True)
    m.zylinder(0.07, 0.5, (0, 0.08, 0.15), GUSS, 14, fase=0.01)
    for k in range(6):
        m.ring(0.085, 0.014, (0, 0.08, 0.68 + k * 0.045), STAHL_HELL, 16, 6)
    m.zylinder(0.045, 0.34, (0, 0.08, 0.65), STAHL_DUNKEL, 10, fase=0.0)
    # Panzerplatte: Rumpf (Trapez), Hals, Kopf; Ringmarken aus Messing
    m.platte([(-0.3, 0.0), (0.3, 0.0), (0.36, 0.62), (0.16, 0.72), (-0.16, 0.72), (-0.36, 0.62)], 0.045, (0, 0.06, 0.98), STAHL,
             (90, 0, 0), 0.008)
    m.zylinder(0.17, 0.045, (0, 0.06, 1.84), STAHL, 20, (90, 0, 0), 0.008)
    m.kasten((0.14, 0.045, 0.1), (0, 0.0375, 1.66), STAHL, 0.006, boden=True)
    for r in (0.07, 0.15, 0.23):
        m.ring(r, 0.006, (0, 0.012, 1.34), MESSING, 24, 4, (90, 0, 0))
    m.ring(0.07, 0.006, (0, 0.012, 1.84), MESSING, 20, 4, (90, 0, 0))
    m.kasten((0.12, 0.09, 0.4), (0, 0.11, 1.0), GUSS, 0.01, boden=True)
    m.fertig(verdeckung=0.6, weite=0.35, strahlen=20)


@modell
def pruefanzeige():
    """Anzeige des Prüfstands an der Wand (1,5 × 0,8 m, Rücken an der Wand y = 0, Ursprung = Mitte): Gussgehäuse mit
    Messingrahmen, dunkles Glimmfeld für die Schadenszahl (die Ziffern setzt Godot), darunter drei Lämpchen."""
    m = Modell("pruefanzeige")
    m.kasten((1.5, 0.12, 0.8), (0, -0.06, 0), GUSS, 0.02)
    m.kasten((1.34, 0.02, 0.5), (0, -0.125, 0.08), MESSING, 0.008)
    m.kasten((1.28, 0.026, 0.44), (0, -0.125, 0.08), SCHWARZ, 0.0)
    m.kasten((0.6, 0.014, 0.09), (-0.3, -0.125, -0.27), MESSING, 0.004)
    m.kasten((0.56, 0.018, 0.06), (-0.3, -0.125, -0.27), SCHWARZ, 0.0)
    for i in range(3):
        m.zylinder(0.035, 0.03, (0.25 + i * 0.16, -0.12, -0.27), MESSING, 12, (90, 0, 0), 0.006)
        m.kugel(0.026, (0.25 + i * 0.16, -0.155, -0.27), ANZEIGE if i else LAMPE_ROT, 10)
    for sx in (-1, 1):
        for sz in (-1, 1):
            _niete(m, (sx * 0.7, -0.122, sz * 0.35), 0.016)
    m.rohr([(0.6, -0.06, -0.4), (0.62, -0.1, -0.7), (0.6, -0.03, -1.0)], 0.022, GUMMI, 8, glatt=3)
    m.fertig(verdeckung=0.5, boden=False, wand=0.0, weite=0.2, strahlen=18)
