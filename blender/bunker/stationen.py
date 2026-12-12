"""Requisiten der Stationen in der Kristallgrube: was jede Halle unverwechselbar macht.

Füllort (Gewölbebögen, Markentafel, Schichtuhr, Anschlägerbude), Brecherhalle (Backenbrecher, Förderband, Siebtrommel,
Verladebunker), Stimmlabor (Schallkeile, Stimmring, Messpult), Kristallreaktor, Turbinenhalle (Turbosatz, Schalttafel,
Bogenfenster), Kaue (Kleiderhaken an Ketten, Bänke, Lampenstube), Lazarett und Fundort.
Bewegliche Teile sind eigene Modelle (brecherrad, siebtrommel_trommel, stimmkristall, reaktorkristall, turbokupplung).
"""

from __future__ import annotations

import math
import random

import bmesh
from mathutils import Matrix, Vector

from grube import (BOHLE, FELS, GRUBENHOLZ, GRUBENHOLZ_ALT, KRISTALL, KUPFER, KUPFER_ALT, LACK_GRUBE, LAMPE_WARM, ROST, SEIL,
                   _brocken, _druse, _kristall, _rad)
from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

ZIEGEL = Stoff("ziegel", (0.95, 0.95, 0.95), 0.9)
ZIEGEL_DUNKEL = Stoff("ziegel-dunkel", (0.62, 0.6, 0.6), 0.9)
SANDSTEIN = Stoff("beton-sandstein", (0.5, 0.45, 0.36), 0.85)
SANDSTEIN_HELL = Stoff("beton-sandstein-hell", (0.58, 0.53, 0.43), 0.85)
MARMOR_TAFEL = Stoff("beton-tafel", (0.62, 0.62, 0.6), 0.3)
SCHAUM = Stoff("farbe-schaum", (0.13, 0.13, 0.14), 1.0)
BRECHER = Stoff("lack-brecher", (0.34, 0.14, 0.09), 0.6, 0.4)          # Oxidrot der schweren Maschinen
MASCHINE = Stoff("lack-maschine", (0.2, 0.27, 0.25), 0.55, 0.45)       # Maschinengrün
PULT = Stoff("lack-pult", (0.24, 0.27, 0.26), 0.5, 0.4)
TUCH = Stoff("stoff-kluft", (0.2, 0.22, 0.2), 1.0)
TUCH_HELL = Stoff("stoff-hemd", (0.5, 0.48, 0.42), 1.0)
TUCH_BLAU = Stoff("stoff-blau", (0.16, 0.2, 0.3), 1.0)
KACHEL = Stoff("farbe-kachel", (0.72, 0.72, 0.68), 0.25)
ZIFFERBLATT = Stoff("leucht-uhr", (1.0, 0.9, 0.7), 0.4, 0.0, 0.9)
ANZEIGE = Stoff("leucht-anzeige", (1.0, 0.85, 0.5), 0.3, 0.0, 1.2)
KERN = Stoff("leucht-kern", (0.35, 0.85, 1.0), 0.2, 0.0, 3.0)
FENSTER = Stoff("leucht-fenster", (1.0, 0.8, 0.5), 0.5, 0.0, 1.4)
FLAMME = Stoff("leucht-flamme", (1.0, 0.65, 0.25), 0.4, 0.0, 3.0)
WACHS = Stoff("farbe-wachs", (0.8, 0.76, 0.62), 0.5)


def _vierkant_trichter(m: Modell, unten: float, oben: float, z0: float, z1: float, s: Stoff, ort=(0, 0), wand: float = 0.05) -> None:
    """Viereckiger Trichter (halbe Kantenlängen unten/oben) mit Wandstärke, offen."""
    w2 = math.sqrt(2.0)
    m.drehteil([(unten * w2, z0), (oben * w2, z1), ((oben - wand) * w2, z1), (max(0.01, unten - wand) * w2, z0), (unten * w2, z0)],
               (ort[0], ort[1], 0), s, 4, (0, 0, 45))


def _leiter(m: Modell, fuss, hoehe: float, s: Stoff, breite: float = 0.42, dreh_z: float = 0.0) -> None:
    """Steigleiter (Holme längs z, Sprossen längs x), fuss = Mitte unten."""
    x, y, z = fuss
    c, si = math.cos(math.radians(dreh_z)), math.sin(math.radians(dreh_z))
    for sx in (-1, 1):
        m.kasten((0.04, 0.04, hoehe), (x + sx * breite / 2 * c, y + sx * breite / 2 * si, z), s, 0.0, (0, 0, dreh_z), boden=True)
    for i in range(int(hoehe / 0.3)):
        m.kasten((breite, 0.025, 0.025), (x, y, z + 0.25 + i * 0.3), s, 0.0, (0, 0, dreh_z))


def _gelaender(m: Modell, punkte, s: Stoff, hoehe: float = 1.0, r: float = 0.022) -> None:
    """Geländer entlang eines Polygonzugs (Punkte auf dem Boden der Bühne): Pfosten, Handlauf, Knieleiste."""
    p = [Vector(q) for q in punkte]
    for a, b in zip(p, p[1:]):
        n = max(1, int(round((b - a).length / 1.1)))
        for i in range(n + 1):
            q = a.lerp(b, i / n)
            m.zylinder(r, hoehe, q, s, 6, fase=0.0)
        for h in (hoehe, hoehe * 0.5):
            m.rohr([a + Vector((0, 0, h)), b + Vector((0, 0, h))], r, s, 6)


# --- Füllort ----------------------------------------------------------------------------------------------------------

@modell
def gewoelbebogen():
    """Gurtbogen des Füllorts: gemauerte Pfeiler, darüber ein Segmentbogen aus Sandsteinquadern mit Schlussstein, unten
    ein eiserner Zuganker. Spannt 16,4 m (längs x), Scheitel bei 7,5 m, 0,55 m tief."""
    m = Modell("gewoelbebogen")
    halb = 7.45
    kaempfer = 4.2
    stich = 3.25
    radius = (stich * stich + halb * halb) / (2.0 * stich)
    mitte_z = kaempfer + stich - radius
    winkel = math.degrees(math.asin(halb / radius))
    for sx in (-1, 1):
        x = sx * (halb + 0.38)
        m.kasten((0.95, 0.66, 0.5), (x, 0, 0), ZIEGEL_DUNKEL, 0.02, boden=True)
        m.kasten((0.78, 0.55, kaempfer - 0.5), (x, 0, 0.5), ZIEGEL, 0.012, boden=True)
        m.kasten((0.98, 0.7, 0.3), (x - sx * 0.06, 0, kaempfer - 0.05), SANDSTEIN_HELL, 0.03, boden=True)
        # Hintermauerung über dem Kämpfer bis unter die Decke
        m.kasten((0.5, 0.5, 3.6), (sx * (halb + 0.52), 0, kaempfer + 0.25), ZIEGEL, 0.012, boden=True)
        # Ankerplatte des Zugankers
        m.kasten((0.06, 0.34, 0.34), (sx * (halb - 0.03), 0, kaempfer + 0.5), STAHL_DUNKEL, 0.01, (45, 0, 0))
    steine = 27
    for i in range(steine):
        w = -winkel + (i + 0.5) * 2.0 * winkel / steine
        a = math.radians(w)
        mitte = i == steine // 2
        dick = 0.74 if mitte else 0.56
        r = radius - 0.28 + (0.07 if mitte else 0.0)
        lang = 2.0 * radius * math.sin(math.radians(winkel / steine)) - 0.012
        m.kasten((lang, 0.62 if mitte else (0.55 if i % 2 else 0.5), dick), (r * math.sin(a), 0, mitte_z + r * math.cos(a)),
                 SANDSTEIN_HELL if mitte or i % 2 else SANDSTEIN, 0.02, (0, w, 0))
    # Zuganker mit Spannschloss, daran der Haken für die Lampe
    m.rohr([(-halb, 0, kaempfer + 0.5), (halb, 0, kaempfer + 0.5)], 0.028, STAHL_DUNKEL, 8)
    m.kasten((0.5, 0.09, 0.09), (0, 0, kaempfer + 0.5), STAHL, 0.01)
    for x in (-3.7, 3.7):
        m.rohr([(x, 0, kaempfer + 0.5), (x, 0, mitte_z + math.sqrt(radius * radius - x * x) - 0.55)], 0.016, STAHL_DUNKEL, 6)
    m.fertig(verdeckung=0.7, weite=0.9)


@modell
def markentafel():
    """Markentafel am Füllort: grüne Tafel im Holzrahmen, sechs Reihen Haken mit Messingmarken (viele fehlen: Die hängen
    noch an den Leuten). 3,2 m breit, 1,9 m hoch, an der Wand (Rückseite y = 0), Unterkante 0,8 m."""
    m = Modell("markentafel")
    z = random.Random(212)
    tafel = Stoff("lack-tafel", (0.13, 0.19, 0.16), 0.8, 0.0)
    m.kasten((3.2, 0.05, 1.9), (0, -0.03, 1.75), tafel, 0.004)
    for sx in (-1, 1):
        m.kasten((0.09, 0.09, 2.06), (sx * 1.62, -0.045, 1.75), HOLZ_DUNKEL, 0.012)
    for zz in (0.76, 2.74):
        m.kasten((3.36, 0.1, 0.09), (0, -0.05, zz), HOLZ_DUNKEL, 0.012)
    m.kasten((3.5, 0.16, 0.05), (0, -0.08, 2.81), HOLZ_DUNKEL, 0.012)
    # Kopfschild
    m.kasten((1.5, 0.02, 0.17), (0, -0.065, 2.56), MESSING, 0.008)
    for sx in (-1, 1):
        m.zylinder(0.012, 0.01, (sx * 0.7, -0.08, 2.56), STAHL_DUNKEL, 6, (90, 0, 0), 0.0)
    # Hakenreihen: Leiste, Haken, Marken
    for reihe in range(6):
        hz = 2.34 - reihe * 0.27
        m.kasten((3.0, 0.014, 0.022), (0, -0.062, hz + 0.045), STAHL_DUNKEL, 0.0)
        m.kasten((3.0, 0.004, 0.05), (0, -0.057, hz + 0.105), PAPIER, 0.0)
        for i in range(18):
            x = -1.4 + i * (2.8 / 17)
            m.kasten((0.01, 0.035, 0.01), (x, -0.075, hz + 0.04), STAHL_DUNKEL, 0.0)
            if z.random() < 0.42:
                schief = z.uniform(-9, 9)
                m.zylinder(0.036, 0.005, (x, -0.083, hz - 0.012), MESSING if z.random() < 0.85 else KUPFER_ALT, 8, (90, schief, 0), 0.0)
    # Ablage mit dem Kasten für abgegebene Marken (leer)
    m.kasten((1.1, 0.2, 0.03), (-0.9, -0.1, 0.66), HOLZ_DUNKEL, 0.006)
    m.kasten((0.5, 0.16, 0.12), (-1.0, -0.1, 0.68), HOLZ_KISTE, 0.006, boden=True)
    m.kasten((0.44, 0.1, 0.02), (-1.0, -0.1, 0.795), SCHWARZ, 0.0)
    m.fertig(verdeckung=0.7, boden=False, wand=0.0, weite=0.25)


@modell
def schichtuhr():
    """Schichtuhr, hängt an einer Stange von der Decke (Ursprung oben): zwei Zifferblätter (leuchten am Netz), Messingreif.
    Stehen geblieben um 4:17. Trommel 1,2 m, hängt 2,3 m herab."""
    m = Modell("schichtuhr")
    m.zylinder(0.035, 1.1, (0, 0, -1.1), STAHL_DUNKEL, 8, fase=0.0)
    m.drehteil([(0.0, 0.0), (0.14, 0.0), (0.1, -0.07), (0.05, -0.1), (0.0, -0.1)][::-1], (0, 0, 0), STAHL_DUNKEL, 10)
    mz = -1.72
    m.kasten((0.5, 0.3, 0.1), (0, 0, -1.1), STAHL_DUNKEL, 0.02)
    for sx in (-1, 1):
        m.rohr([(sx * 0.2, 0, -1.12), (sx * 0.42, 0, -1.25), (sx * 0.5, 0, mz + 0.38)], 0.02, STAHL_DUNKEL, 6, glatt=2)
    m.zylinder(0.6, 0.34, (0, -0.17, mz), STAHL_DUNKEL, 28, (-90, 0, 0), 0.02)
    for sy in (-1, 1):
        y = sy * 0.172
        m.zylinder(0.53, 0.008, (0, y - (0.008 if sy > 0 else 0.0) + sy * 0.004, mz), ZIFFERBLATT, 28, (-90, 0, 0), 0.0)
        m.ring(0.575, 0.035, (0, y, mz), MESSING, 28, 8, (90, 0, 0))
        for i in range(12):
            a = math.radians(i * 30)
            lang = 0.1 if i % 3 == 0 else 0.055
            r = 0.47 - lang / 2
            m.kasten((0.022 if i % 3 == 0 else 0.012, 0.006, lang), (r * math.sin(a), y + sy * 0.012, mz + r * math.cos(a)), SCHWARZ, 0.0,
                     (0, math.degrees(a), 0))
        # Zeiger: 4:17 (von der Rückseite gesehen gespiegelt)
        for winkel, lang, breit in ((128.5, 0.27, 0.034), (102.0, 0.4, 0.022)):
            a = math.radians(-sy * winkel)
            m.kasten((breit, 0.006, lang), (lang * 0.42 * math.sin(a), y + sy * 0.02, mz + lang * 0.42 * math.cos(a)), SCHWARZ, 0.0,
                     (0, math.degrees(a), 0))
        m.zylinder(0.03, 0.014, (0, y + sy * 0.016 - (0.014 if sy > 0 else 0.0), mz), MESSING, 8, (-90, 0, 0), 0.0)
    # Schildchen mit der Schachtnummer obenauf
    m.kasten((0.3, 0.04, 0.2), (0, 0, mz + 0.72), LACK_GRUBE, 0.01)
    m.fertig(verdeckung=0.6, boden=False, weite=0.3)


@modell
def anschlagbude():
    """Bude des Anschlägers (gibt die Signale für den Korb): Fachwerk aus Grubenholz, unten Bretter, oben Scheiben, Dach
    aus Blech. 3,4 × 3,0 m, 2,75 m hoch; Tür vorn (−y) bei x = 0,7 … 1,6. Drinnen Pult und Signaltafel."""
    m = Modell("anschlagbude")
    b, t, h = 3.4, 3.0, 2.5
    pfosten = [(-b / 2, -t / 2), (b / 2, -t / 2), (-b / 2, t / 2), (b / 2, t / 2), (0.7, -t / 2), (1.6, -t / 2), (-0.5, -t / 2),
               (b / 2, 0.0), (0.0, t / 2), (-b / 2, 0.0)]
    for x, y in pfosten:
        m.kasten((0.11, 0.11, h), (x, y, 0), GRUBENHOLZ, 0.012, boden=True)
    # Rähm oben, Brüstungsriegel
    for y in (-t / 2, t / 2):
        m.kasten((b + 0.1, 0.12, 0.12), (0, y, h), GRUBENHOLZ, 0.012)
    for x in (-b / 2, b / 2):
        m.kasten((0.12, t + 0.1, 0.12), (x, 0, h), GRUBENHOLZ, 0.012)
    # Wände: vorn (mit Türlücke), links, rechts, hinten. Unten Bretter, darüber Scheiben mit Sprossen
    def wand(a, b_, laengs_x: bool, fest: float) -> None:
        lang = b_ - a
        mitte = (a + b_) / 2
        if laengs_x:
            m.kasten((lang, 0.035, 1.0), (mitte, fest, 0), BOHLE, 0.004, boden=True)
            m.kasten((lang, 0.09, 0.07), (mitte, fest, 1.0), GRUBENHOLZ, 0.008)
            m.kasten((lang, 0.012, 1.3), (mitte, fest, 1.07), GLAS, 0.0, boden=True)
            n = max(1, int(round(lang / 0.6)))
            for i in range(1, n):
                m.kasten((0.035, 0.04, 1.3), (a + i * lang / n, fest, 1.07), GRUBENHOLZ, 0.0, boden=True)
            m.kasten((lang, 0.04, 0.035), (mitte, fest, 1.7), GRUBENHOLZ, 0.0)
            for i in range(int(lang / 0.17)):
                m.kasten((0.012, 0.042, 1.0), (a + 0.085 + i * 0.17, fest, 0), GRUBENHOLZ_ALT, 0.0, boden=True)
        else:
            m.kasten((0.035, lang, 1.0), (fest, mitte, 0), BOHLE, 0.004, boden=True)
            m.kasten((0.09, lang, 0.07), (fest, mitte, 1.0), GRUBENHOLZ, 0.008)
            m.kasten((0.012, lang, 1.3), (fest, mitte, 1.07), GLAS, 0.0, boden=True)
            n = max(1, int(round(lang / 0.6)))
            for i in range(1, n):
                m.kasten((0.04, 0.035, 1.3), (fest, a + i * lang / n, 1.07), GRUBENHOLZ, 0.0, boden=True)
            m.kasten((0.04, lang, 0.035), (fest, mitte, 1.7), GRUBENHOLZ, 0.0)
            for i in range(int(lang / 0.17)):
                m.kasten((0.042, 0.012, 1.0), (fest, a + 0.085 + i * 0.17, 0), GRUBENHOLZ_ALT, 0.0, boden=True)

    wand(-b / 2, 0.7, True, -t / 2)
    wand(1.6, b / 2, True, -t / 2)
    wand(-t / 2, t / 2, False, -b / 2)
    # rechts und hinten geschlossen (stehen an der Hallenwand): Bretter bis oben
    m.kasten((0.035, t, h), (b / 2, 0, 0), BOHLE, 0.004, boden=True)
    m.kasten((b, 0.035, h), (0, t / 2, 0), BOHLE, 0.004, boden=True)
    # Sturz über der Tür, Schalterbrett unter dem vorderen Fenster
    m.kasten((0.9, 0.1, 0.3), (1.15, -t / 2, h - 0.2), BOHLE, 0.006)
    m.kasten((1.3, 0.26, 0.04), (-1.0, -t / 2 - 0.1, 1.04), GRUBENHOLZ, 0.008)
    # Dach: Wellblech mit Gefälle nach vorn, Traufbrett
    m.kasten((b + 0.5, t + 0.6, 0.05), (0, -0.05, h + 0.24), ROST, 0.004, (5, 0, 0))
    for i in range(12):
        m.kasten((0.04, t + 0.6, 0.03), (-b / 2 - 0.2 + i * (b + 0.4) / 11, -0.05, h + 0.275), ROST, 0.0, (5, 0, 0))
    m.kasten((b + 0.5, 0.03, 0.16), (0, -t / 2 - 0.34, h + 0.2), GRUBENHOLZ_ALT, 0.004)
    # drinnen: Pult an der Rückwand, Signaltafel mit Hebeln, Glocke, Hocker
    m.kasten((2.2, 0.6, 0.05), (-0.5, t / 2 - 0.34, 0.86), GRUBENHOLZ, 0.008)
    for x in (-1.5, 0.5):
        m.kasten((0.06, 0.5, 0.86), (x, t / 2 - 0.34, 0), GRUBENHOLZ, 0.006, boden=True)
    m.kasten((1.3, 0.06, 0.8), (-0.6, t / 2 - 0.06, 1.25), STAHL_DUNKEL, 0.006, boden=True)
    for i in range(5):
        x = -1.1 + i * 0.25
        m.kasten((0.03, 0.05, 0.3), (x, t / 2 - 0.13, 1.5), MESSING, 0.004, (20 if i != 2 else -25, 0, 0))
        m.kugel(0.028, (x, t / 2 - (0.19 if i != 2 else 0.07), 1.66), SCHWARZ, 8)
        m.zylinder(0.03, 0.012, (x, t / 2 - 0.1, 1.92), LAMPE_ROT if i == 2 else GLAS, 8, (90, 0, 0), 0.0)
    m.drehteil([(0.0, 0.0), (0.04, 0.0), (0.13, 0.06), (0.14, 0.14), (0.02, 0.2), (0.0, 0.2)], (0.35, t / 2 - 0.25, 1.9), MESSING, 12,
               (180, 0, 0))
    m.zylinder(0.16, 0.04, (0.0, 0.3, 0.46), GRUBENHOLZ, 10)
    for i in range(3):
        a = i * math.tau / 3
        m.rohr([(0.12 * math.cos(a), 0.3 + 0.12 * math.sin(a), 0.46), (0.2 * math.cos(a), 0.3 + 0.2 * math.sin(a), 0)], 0.018, GRUBENHOLZ, 5)
    m.fertig(verdeckung=0.65, weite=0.6)


# --- Brecherhalle -----------------------------------------------------------------------------------------------------

@modell
def backenbrecher():
    """Backenbrecher: der Brocken von Maschine, der den Rohkristall aus dem Gestein schlägt. Rahmen aus Stahlguss mit
    Rippen, oben der Trichter mit den Brechbacken, hinten der Motor mit Riemenschutz, vorn (−y) die Schurre; links
    eine Bühne mit Leiter. 3,6 × 5 m, 5,6 m hoch. Die Schwungräder (brecherrad) sitzen bei x = ±1,62, y = 0,5, z = 2,5."""
    m = Modell("backenbrecher")
    # Fundament und Grundrahmen
    m.kasten((3.3, 4.8, 0.35), (0, 0.1, 0), Stoff("beton-sockel", (0.3, 0.3, 0.29), 0.9), 0.03, boden=True)
    for sx in (-1, 1):
        m.kasten((0.3, 4.4, 0.36), (sx * 1.15, 0.1, 0.35), STAHL_DUNKEL, 0.02, boden=True)
        for y in (-1.8, -0.6, 0.6, 1.8):
            m.zylinder(0.05, 0.06, (sx * 1.15, y + 0.1, 0.71), STAHL, 6, fase=0.0)
    # Rahmen: zwei schwere Wangen, Stirn- und Rückwand, Rippen
    for sx in (-1, 1):
        m.platte([(-1.6, 0.0), (1.7, 0.0), (1.7, 1.5), (1.2, 2.9), (-1.6, 2.9)], 0.16, (sx * 1.05 - 0.08, 0.1, 0.7), BRECHER, (90, 0, 90), 0.02)
        for y in (-1.2, -0.5, 0.2, 0.9):
            m.kasten((0.09, 0.1, 2.75), (sx * 1.2, y, 0.75), BRECHER, 0.01, boden=True)
        m.kasten((0.1, 3.2, 0.12), (sx * 1.2, 0.1, 3.55), BRECHER, 0.01)
        # Lagerbock der Exzenterwelle
        m.kasten((0.3, 0.9, 0.5), (sx * 1.2, 0.5, 2.25), STAHL_DUNKEL, 0.03, boden=True)
        m.zylinder(0.32, 0.3, (sx * 1.2 - 0.15, 0.5, 2.5), STAHL_DUNKEL, 14, (0, 90, 0), 0.02)
        m.zylinder(0.12, 0.42, (sx * 1.2 - (0.0 if sx > 0 else 0.42), 0.5, 2.5), STAHL_HELL, 10, (0, 90, 0), 0.005)
    m.kasten((2.1, 0.16, 2.9), (0, -1.5, 0.7), BRECHER, 0.02, boden=True)
    m.kasten((2.1, 0.16, 1.6), (0, 1.8, 0.7), BRECHER, 0.02, boden=True)
    # Brechbacken: feste Backe vorn, Schwinge hinten (geriffelt), dazwischen der Spalt
    m.kasten((1.9, 0.14, 2.2), (0, -1.3, 1.35), STAHL_DUNKEL, 0.01, (-4, 0, 0), boden=True)
    m.kasten((1.9, 0.3, 2.3), (0, -0.25, 1.35), STAHL_DUNKEL, 0.02, (16, 0, 0), boden=True)
    for i in range(9):
        x = -0.84 + i * 0.21
        m.kasten((0.07, 0.07, 2.1), (x, -1.2, 1.4), STAHL, 0.0, (-4, 0, 0), boden=True)
        m.kasten((0.07, 0.07, 2.1), (x + 0.1, -0.42, 1.45), STAHL, 0.0, (16, 0, 0), boden=True)
    # Trichter obenauf
    _vierkant_trichter(m, 1.12, 1.75, 3.6, 4.75, BRECHER, (0, -0.55), 0.07)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.1, 0.1, 1.3), (sx * 1.45, -0.55 + sy * 1.45, 4.15), STAHL_DUNKEL, 0.008, (sy * -28, sx * 28, 0))
    m.kasten((3.62, 0.09, 0.09), (0, -0.55 - 1.75, 4.76), STAHL_DUNKEL, 0.01)
    m.kasten((3.62, 0.09, 0.09), (0, -0.55 + 1.75, 4.76), STAHL_DUNKEL, 0.01)
    for sx in (-1, 1):
        m.kasten((0.09, 3.5, 0.09), (sx * 1.76, -0.55, 4.76), STAHL_DUNKEL, 0.01)
    # Zugstange mit Feder hinten
    m.rohr([(0, 0.2, 1.1), (0, 2.25, 1.0)], 0.05, STAHL_HELL, 8)
    for i in range(7):
        m.ring(0.11, 0.022, (0, 1.95 + i * 0.045, 1.01), STAHL_DUNKEL, 10, 5, (90, 0, 0))
    m.zylinder(0.14, 0.05, (0, 2.27, 1.0), STAHL_DUNKEL, 8, (-90, 0, 0), 0.005)
    # Motor auf der Konsole hinten rechts, Riemenschutz zum Schwungrad
    m.kasten((1.3, 1.0, 0.12), (1.55, 2.0, 0.95), STAHL_DUNKEL, 0.015)
    for x in (1.05, 2.05):
        m.kasten((0.1, 0.9, 0.95), (x, 2.0, 0), STAHL_DUNKEL, 0.01, boden=True)
    m.zylinder(0.42, 1.0, (1.05, 2.0, 1.45), MASCHINE, 16, (0, 90, 0), 0.03)
    for i in range(9):
        m.ring(0.43, 0.018, (1.2 + i * 0.085, 2.0, 1.45), MASCHINE, 16, 4, (0, 90, 0))
    m.kasten((0.3, 0.3, 0.22), (1.55, 2.0, 1.95), STAHL_DUNKEL, 0.02)
    m.platte([(-0.55, -0.5), (0.55, -0.5), (0.5, 0.2), (0.35, 1.35), (-0.35, 1.35), (-0.5, 0.2)], 0.2, (2.0, 1.25, 1.5), LACK_GRUBE, (90, 0, 90),
             0.03)
    # Schurre vorn: Rutsche aus dem Brechspalt
    m.kasten((1.7, 1.5, 0.06), (0, -2.1, 0.75), STAHL_DUNKEL, 0.006, (-28, 0, 0))
    for sx in (-1, 1):
        m.kasten((0.06, 1.5, 0.4), (sx * 0.86, -2.1, 0.93), STAHL_DUNKEL, 0.006, (-28, 0, 0))
    # Bühne links mit Geländer und Leiter
    m.kasten((1.0, 3.2, 0.05), (-2.05, -0.2, 3.3), GITTER, 0.0)
    for y in (-1.7, -0.2, 1.3):
        m.kasten((1.0, 0.08, 0.12), (-2.05, y, 3.2), STAHL_DUNKEL, 0.008)
        m.rohr([(-2.5, y, 3.2), (-1.3, y, 2.2)], 0.03, STAHL_DUNKEL, 6)
    _gelaender(m, [(-2.5, 1.35, 3.32), (-2.5, -1.75, 3.32), (-1.6, -1.75, 3.32)], LACK_GRUBE)
    _leiter(m, (-2.05, 1.5, 0), 3.35, STAHL_DUNKEL, 0.45)
    # Typenschild und Schmierleitungen
    m.kasten((0.46, 0.012, 0.26), (0, -1.59, 2.6), MESSING, 0.006)
    for sx in (-1, 1):
        m.rohr([(sx * 0.9, -1.59, 3.3), (sx * 0.9, -1.62, 2.2), (sx * 1.28, -1.3, 2.2), (sx * 1.28, 0.3, 2.6)], 0.014, KUPFER, 5)
    m.fertig(verdeckung=0.7, weite=0.9)


@modell
def brecherrad():
    """Schwungrad des Backenbrechers (dreht sich um x, Ursprung in der Nabe): Speichenrad mit schwerem Kranz, 2,5 m."""
    m = Modell("brecherrad")
    m.drehteil([(1.02, -0.17), (1.25, -0.17), (1.25, 0.17), (1.02, 0.17), (1.02, -0.17)], (0, 0, 0), STAHL_DUNKEL, 32, (0, 90, 0))
    m.zylinder(0.24, 0.46, (-0.23, 0, 0), STAHL_DUNKEL, 14, (0, 90, 0), 0.02)
    m.zylinder(0.09, 0.56, (-0.28, 0, 0), STAHL_HELL, 10, (0, 90, 0), 0.008)
    for i in range(6):
        a = math.degrees(i * math.pi / 3)
        m.kasten((0.09, 0.2, 0.86), (0, -0.62 * math.sin(math.radians(a)), 0.62 * math.cos(math.radians(a))), STAHL_DUNKEL, 0.02, (a, 0, 0))
    # Gegengewicht im Kranz: daran sieht man, dass es sich dreht
    m.drehteil([(0.7, -0.12), (1.02, -0.12), (1.02, 0.12), (0.7, 0.12), (0.7, -0.12)], (0, 0, 0), LACK_GRUBE, 8, (0, 90, 0), 70.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.3)


@modell
def foerderband():
    """Steigband vom Bunker zum Brecher: Gurt auf Rollen im Fachwerkträger, steigt auf 9 m Länge (längs y, hoch bei +y) von
    0,9 auf 4,4 m. Auf dem Gurt liegt noch Haufwerk mit Kristallsplittern. 1,3 m breit."""
    m = Modell("foerderband")
    z = random.Random(31)
    lang, z0, z1 = 9.0, 0.9, 4.4
    w = math.degrees(math.atan2(z1 - z0, lang))
    schraeg = math.hypot(lang, z1 - z0)
    mitte = Vector((0, 0, (z0 + z1) / 2))
    laengs = Vector((0, math.cos(math.radians(w)), math.sin(math.radians(w))))
    hoch = Vector((0, -math.sin(math.radians(w)), math.cos(math.radians(w))))
    m.kasten((0.9, schraeg, 0.035), mitte, GUMMI, 0.004, (w, 0, 0))
    m.kasten((0.9, schraeg, 0.02), mitte - hoch * 0.3, GUMMI, 0.0, (w, 0, 0))
    for sx in (-1, 1):
        m.kasten((0.07, schraeg + 0.3, 0.2), mitte + Vector((sx * 0.56, 0, 0)) - hoch * 0.1, MASCHINE, 0.01, (w, 0, 0))
        m.kasten((0.05, schraeg, 0.06), mitte + Vector((sx * 0.56, 0, 0)) - hoch * 0.62, MASCHINE, 0.006, (w, 0, 0))
        # Fachwerk zwischen Ober- und Untergurt
        n = 12
        for i in range(n):
            a = mitte + Vector((sx * 0.56, 0, 0)) + laengs * (-schraeg / 2 + i * schraeg / n) - hoch * (0.62 if i % 2 else 0.18)
            b = mitte + Vector((sx * 0.56, 0, 0)) + laengs * (-schraeg / 2 + (i + 1) * schraeg / n) - hoch * (0.18 if i % 2 else 0.62)
            m.rohr([a, b], 0.018, MASCHINE, 4)
        # Bordwand
        m.kasten((0.02, schraeg, 0.14), mitte + Vector((sx * 0.48, 0, 0)) + hoch * 0.08, STAHL_DUNKEL, 0.0, (w, 0, 0))
    for i in range(14):
        p = mitte + laengs * (-schraeg / 2 + 0.3 + i * (schraeg - 0.6) / 13) - hoch * 0.07
        m.zylinder(0.05, 1.0, p - Vector((0.5, 0, 0)), STAHL, 8, (0, 90, 0), 0.0)
    for ende in (-1, 1):
        p = mitte + laengs * ende * schraeg / 2 - hoch * 0.14
        m.zylinder(0.17, 0.96, p - Vector((0.48, 0, 0)), STAHL_DUNKEL, 14, (0, 90, 0), 0.01)
    # Stützen: Böcke aus Profilstahl mit Kreuzverband
    for y in (-3.4, -0.4, 2.6, 4.2):
        oben = (z0 + z1) / 2 + y * (z1 - z0) / lang - 0.55
        for sx in (-1, 1):
            m.rohr([(sx * 0.56, y, oben), (sx * 0.95, y, 0)], 0.045, MASCHINE, 6)
            m.kasten((0.3, 0.3, 0.03), (sx * 0.95, y, 0), STAHL_DUNKEL, 0.004, boden=True)
        if oben > 1.2:
            m.rohr([(-0.62, y, oben - 0.1), (0.9, y, 0.25)], 0.02, MASCHINE, 4)
            m.rohr([(0.62, y, oben - 0.1), (-0.9, y, 0.25)], 0.02, MASCHINE, 4)
    # Antrieb am Kopf, Aufgabetrichter am Fuß
    kopf = mitte + laengs * schraeg / 2
    m.kasten((0.5, 0.6, 0.5), kopf + Vector((0.85, -0.3, -0.3)), MASCHINE, 0.03)
    m.zylinder(0.2, 0.5, kopf + Vector((0.85, -0.9, -0.3)), STAHL_DUNKEL, 12, (-90, 0, 0), 0.02)
    _vierkant_trichter(m, 0.42, 0.8, z0 + 0.25, z0 + 1.0, STAHL_DUNKEL, (0, -lang / 2 + 0.6), 0.04)
    # Haufwerk auf dem Gurt
    for i in range(16):
        p = mitte + laengs * z.uniform(-schraeg / 2 + 1.0, schraeg / 2 - 0.5) + Vector((z.uniform(-0.28, 0.28), 0, 0)) + hoch * 0.0
        g = z.uniform(0.16, 0.34)
        _brocken(m, p, (g, g, g * 0.8), z, FELS, 1, True)
        if i % 2 == 0:
            _kristall(m, p + hoch * 0.05, hoch + Vector((z.uniform(-0.7, 0.7), z.uniform(-0.7, 0.7), 0)), z.uniform(0.18, 0.34), 0.04, KRISTALL)
    m.fertig(verdeckung=0.7, weite=0.5)


@modell
def siebtrommel():
    """Gestell der Siebtrommel: Rahmen mit Laufrollen, Antrieb, Aufgabe hinten (+y), drei Trichter für grob, mittel,
    fein darunter. Die Trommel selbst (siebtrommel_trommel) liegt mit der Achse längs y bei z = 2,45. 2,6 × 5,4 m."""
    m = Modell("siebtrommel")
    for sx in (-1, 1):
        m.kasten((0.14, 5.0, 0.18), (sx * 1.15, 0, 1.25), MASCHINE, 0.012)
        for y in (-2.3, 0.0, 2.3):
            m.kasten((0.14, 0.14, 1.25), (sx * 1.15, y, 0), MASCHINE, 0.012, boden=True)
            m.kasten((0.34, 0.34, 0.03), (sx * 1.15, y, 0), STAHL_DUNKEL, 0.004, boden=True)
        m.rohr([(sx * 1.15, -2.3, 0.2), (sx * 1.15, 0, 1.15)], 0.025, MASCHINE, 4)
        m.rohr([(sx * 1.15, 2.3, 0.2), (sx * 1.15, 0, 1.15)], 0.025, MASCHINE, 4)
        # Laufrollen, auf denen die Trommel liegt
        for y in (-1.7, 1.7):
            m.kasten((0.3, 0.4, 0.3), (sx * 0.8, y, 1.34), STAHL_DUNKEL, 0.02, boden=True)
            m.zylinder(0.16, 0.24, (sx * 0.8, y - 0.12, 1.72), STAHL_HELL, 12, (-90, 0, 0), 0.01)
    for y in (-2.3, 0.0, 2.3):
        m.kasten((2.3, 0.12, 0.14), (0, y, 1.25), MASCHINE, 0.012)
    # Trichter unter der Trommel und ihre Ausläufe
    for i, y in enumerate((-1.5, 0.0, 1.5)):
        _vierkant_trichter(m, 0.2, 0.7, 0.55, 1.2, STAHL_DUNKEL, (0, y), 0.03)
        m.kasten((0.34, 0.34, 0.16), (0, y, 0.42), STAHL_DUNKEL, 0.01, boden=True)
    # Aufgabeschurre hinten, Auswurf vorn
    m.kasten((1.1, 1.3, 0.05), (0, 2.95, 2.75), STAHL_DUNKEL, 0.006, (22, 0, 0))
    for sx in (-1, 1):
        m.kasten((0.05, 1.3, 0.35), (sx * 0.55, 2.95, 2.9), STAHL_DUNKEL, 0.006, (22, 0, 0))
    m.kasten((1.2, 1.0, 0.05), (0, -2.75, 1.55), STAHL_DUNKEL, 0.006, (-30, 0, 0))
    # Antrieb: Motor, Getriebe, Kettenschutz
    m.zylinder(0.3, 0.8, (1.55, 1.3, 0.75), MASCHINE, 14, (-90, 0, 0), 0.03)
    m.kasten((0.5, 0.5, 0.55), (1.55, 1.0, 0.45), STAHL_DUNKEL, 0.03, boden=True)
    m.kasten((0.5, 1.0, 0.45), (1.55, 1.6, 0), STAHL_DUNKEL, 0.02, boden=True)
    m.platte([(-0.3, -0.3), (0.3, -0.3), (0.25, 1.0), (-0.25, 1.0)], 0.14, (1.2, 0.95, 0.9), LACK_GRUBE, (90, 0, 55), 0.02)
    m.fertig(verdeckung=0.7, weite=0.6)


@modell
def siebtrommel_trommel():
    """Die Trommel: Reifen, Längsstäbe und Lochblech, innen die Welle auf Speichen (Ursprung auf der Achse, längs y).
    2 m Durchmesser, 4,4 m lang."""
    m = Modell("siebtrommel_trommel")
    for y in (-2.1, -1.7, -0.7, 0.3, 1.3, 1.7, 2.1):
        m.ring(1.0, 0.045 if abs(y) != 1.7 else 0.075, (0, y, 0), STAHL_DUNKEL, 28, 6, (90, 0, 0))
    for i in range(14):
        a = i * math.tau / 14
        m.kasten((0.05, 4.2, 0.03), (0.98 * math.cos(a), 0, 0.98 * math.sin(a)), STAHL_DUNKEL, 0.0, (0, -math.degrees(a) + 90, 0))
    m.zylinder(0.96, 4.2, (0, -2.1, 0), GITTER, 28, (-90, 0, 0), 0.0, deckel=False)
    m.zylinder(0.07, 4.9, (0, -2.45, 0), STAHL_HELL, 8, (-90, 0, 0), 0.0)
    for y in (-2.0, 2.0):
        for i in range(3):
            a = i * math.pi / 3
            m.kasten((1.94, 0.05, 0.07), (0, y, 0), STAHL_DUNKEL, 0.0, (0, math.degrees(a), 0))
    # eine gelbe Markierung am Reifen
    m.kasten((0.2, 0.2, 0.04), (0, -1.7, 1.08), LACK_GRUBE, 0.006)
    m.fertig(verdeckung=0.4, boden=False, weite=0.3)


@modell
def silo():
    """Verladebunker über dem Gleis: Stahlkasten auf vier Stützen, darunter die Schurre mit Schieber und Hebel. Die Bahn
    fährt längs y hindurch (lichte Weite 3,3 m, Höhe 2,7 m). 4 × 3,6 m, 6,6 m hoch; oben quillt Kristallbruch heraus."""
    m = Modell("silo")
    z = random.Random(77)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.22, 0.22, 5.0), (sx * 1.8, sy * 1.5, 0), ROST, 0.015, boden=True)
            m.kasten((0.5, 0.5, 0.04), (sx * 1.8, sy * 1.5, 0), STAHL_DUNKEL, 0.004, boden=True)
        # Verband nur in den Seitenfeldern (das Gleis bleibt frei)
        m.rohr([(sx * 1.8, -1.5, 0.3), (sx * 1.8, 1.5, 3.3)], 0.03, ROST, 5)
        m.rohr([(sx * 1.8, 1.5, 0.3), (sx * 1.8, -1.5, 3.3)], 0.03, ROST, 5)
        m.kasten((0.16, 3.2, 0.2), (sx * 1.8, 0, 3.4), ROST, 0.012)
    for sy in (-1, 1):
        m.kasten((3.8, 0.16, 0.2), (0, sy * 1.5, 3.4), ROST, 0.012)
        m.rohr([(-1.8, sy * 1.5, 3.3), (-0.9, sy * 1.5, 2.85)], 0.025, ROST, 5)
        m.rohr([(1.8, sy * 1.5, 3.3), (0.9, sy * 1.5, 2.85)], 0.025, ROST, 5)
    grau = Stoff("stahl-bunker", (0.26, 0.23, 0.2), 0.7, 0.55)
    _vierkant_trichter(m, 0.42, 1.95, 3.25, 5.0, grau, (0, 0), 0.05)
    _vierkant_trichter(m, 1.95, 1.95, 5.0, 6.5, grau, (0, 0), 0.05)
    for zz in (5.0, 5.75, 6.5):
        for sy in (-1, 1):
            m.kasten((4.02, 0.08, 0.1), (0, sy * 1.97, zz), ROST, 0.008)
        for sx in (-1, 1):
            m.kasten((0.08, 3.9, 0.1), (sx * 1.97, 0, zz), ROST, 0.008)
    for sx in (-1, 0, 1):
        for sy in (-1, 1):
            m.kasten((0.07, 0.05, 1.5), (sx * 1.0, sy * 1.99, 5.0), ROST, 0.0, boden=True)
    # Schurre mit Schieber, Hebel und Gegengewicht
    m.kasten((0.84, 0.84, 0.5), (0, 0, 2.78), STAHL_DUNKEL, 0.012, boden=True)
    m.kasten((1.3, 0.9, 0.04), (0.2, 0, 3.02), STAHL_HELL, 0.004)
    m.rohr([(0.85, 0, 3.02), (1.35, 0, 3.02), (1.5, 0.0, 2.2)], 0.025, STAHL_DUNKEL, 6)
    m.kugel(0.06, (1.5, 0, 2.15), LACK_ROT, 8)
    m.zylinder(0.14, 0.12, (-0.9, -0.06, 2.9), STAHL_DUNKEL, 10, (-90, 0, 0), 0.01)
    m.rohr([(-0.45, 0, 3.02), (-0.9, 0, 2.95)], 0.02, STAHL_DUNKEL, 5)
    # Leiter an der Stütze hinten rechts, Bühnchen
    _leiter(m, (1.8, 1.72, 0), 6.5, STAHL_DUNKEL, 0.42)
    # Kristallbruch quillt oben heraus, darunter glimmt es aus der Schurre
    for i in range(18):
        p = (z.uniform(-1.5, 1.5), z.uniform(-1.5, 1.5), 6.3 + z.uniform(0, 0.25))
        g = z.uniform(0.4, 0.8)
        _brocken(m, p, (g, g, g * 0.7), z, FELS, 1, True)
    for i in range(16):
        _kristall(m, Vector((z.uniform(-1.4, 1.4), z.uniform(-1.4, 1.4), 6.4)), Vector((z.uniform(-0.6, 0.6), z.uniform(-0.6, 0.6), 1.0)),
                  z.uniform(0.35, 0.8), z.uniform(0.05, 0.1), KRISTALL)
    for i in range(4):
        _kristall(m, Vector((z.uniform(-0.25, 0.25), z.uniform(-0.25, 0.25), 2.92)), Vector((z.uniform(-0.4, 0.4), z.uniform(-0.4, 0.4), -1.0)),
                  z.uniform(0.2, 0.34), 0.045, KRISTALL)
    m.fertig(verdeckung=0.7, weite=0.9)


@modell
def kristallhaufen():
    """Haufwerk: gebrochenes Gestein mit Kristallsplittern, wie es aus dem Brecher fällt. 2,6 m breit, 1,1 m hoch."""
    m = Modell("kristallhaufen")
    z = random.Random(5)
    for i in range(22):
        r = z.uniform(0, 1.0) ** 0.7
        a = z.uniform(0, math.tau)
        g = z.uniform(0.35, 0.75) * (1.2 - r * 0.5)
        _brocken(m, (r * 1.1 * math.cos(a), r * 1.1 * math.sin(a), (1.0 - r) * 0.55), (g, g, g * 0.8), z, FELS, 1, True)
    for i in range(20):
        r = z.uniform(0, 1.0)
        a = z.uniform(0, math.tau)
        _kristall(m, Vector((r * 0.95 * math.cos(a), r * 0.95 * math.sin(a), (1.0 - r) * 0.6 + 0.12)),
                  Vector((math.cos(a) * r * 1.2 + z.uniform(-0.3, 0.3), math.sin(a) * r * 1.2 + z.uniform(-0.3, 0.3), 1.0)),
                  z.uniform(0.2, 0.55), z.uniform(0.035, 0.075), KRISTALL)
    m.fertig(verdeckung=0.7, weite=0.4)


# --- Stimmlabor -------------------------------------------------------------------------------------------------------

@modell
def schallkeil():
    """Eine Kachel der schalltoten Verkleidung: zwei Schaumkeile, 0,8 × 0,8 m, 0,5 m tief, Rückseite auf der Wand (y = 0),
    Schneiden senkrecht. Jede zweite Kachel wird um 90° gedreht verbaut."""
    m = Modell("schallkeil")
    for x in (-0.2, 0.2):
        m.platte([(-0.195, 0.0), (0.0, -0.5), (0.195, 0.0)], 0.79, (x, 0, -0.395), SCHAUM, (0, 0, 0), 0.0)
    m.fertig(verdeckung=0.85, boden=False, wand=0.0, weite=0.45)


@modell
def stimmring():
    """Der Stimmring: In ihm werden Rohkristalle auf ihren Ton gebracht. Gestufter Sockel, zwei Ständer, darin der große
    Kupferring mit zwölf Spulen (ihre Polschuhe leuchten), davor und dahinter drei mannshohe Stimmgabeln.
    Ring 3,7 m, Mitte bei z = 2,6; der Kristall (stimmkristall) schwebt in der Mitte."""
    m = Modell("stimmring")
    m.drehteil([(0.0, 0.0), (2.1, 0.0), (2.1, 0.1), (1.8, 0.1), (1.8, 0.26), (1.35, 0.26), (1.35, 0.4), (0.0, 0.4)], (0, 0, 0), STAHL_DUNKEL, 32)
    m.ring(1.82, 0.025, (0, 0, 0.19), MESSING, 32, 5)
    m.ring(1.37, 0.02, (0, 0, 0.34), MESSING, 32, 5)
    mz, r = 2.6, 1.75
    for sx in (-1, 1):
        m.platte([(-0.28, 0.0), (0.28, 0.0), (0.16, 2.3), (-0.16, 2.3)], 0.2, (sx * (r + 0.22) - 0.1, 0, 0.26), STAHL_DUNKEL, (90, 0, 90), 0.02)
        m.zylinder(0.2, 0.34, (sx * (r + 0.22) - 0.17, 0, mz), STAHL_DUNKEL, 14, (0, 90, 0), 0.02)
        m.zylinder(0.07, 0.4, (sx * (r + 0.22) - 0.2, 0, mz), MESSING, 10, (0, 90, 0), 0.01)
    m.ring(r, 0.11, (0, 0, mz), KUPFER, 40, 10, (90, 0, 0))
    m.ring(r + 0.2, 0.022, (0, 0.14, mz), MESSING, 40, 5, (90, 0, 0))
    m.ring(r + 0.2, 0.022, (0, -0.14, mz), MESSING, 40, 5, (90, 0, 0))
    for i in range(12):
        a = math.radians(i * 30 + 15)
        c, s = math.cos(a), math.sin(a)
        w = -math.degrees(a) + 90
        m.kasten((0.34, 0.36, 0.3), (r * c, 0, mz + r * s), STAHL_DUNKEL, 0.03, (0, w, 0))
        m.zylinder(0.14, 0.4, ((r - 0.02) * c, -0.2, mz + (r - 0.02) * s), KUPFER_ALT, 10, (-90, 0, 0), 0.0)
        # Polschuh nach innen, glimmt
        m.kasten((0.12, 0.12, 0.16), ((r - 0.26) * c, 0, mz + (r - 0.26) * s), KERN, 0.02, (0, w, 0))
        # Speiseleitung außen zum Messingring
        m.rohr([((r + 0.15) * c, 0, mz + (r + 0.15) * s), ((r + 0.2) * c, 0.14, mz + (r + 0.2) * s)], 0.012, KUPFER, 4)
    # Stimmgabeln: eine hinten in der Mitte, zwei vorn außen
    for x, y in ((0.0, 1.15), (-1.45, -0.95), (1.45, -0.95)):
        m.zylinder(0.16, 0.12, (x, y, 0.26), STAHL_DUNKEL, 12, fase=0.02)
        m.zylinder(0.045, 0.7, (x, y, 0.38), CHROM, 10, fase=0.0)
        m.rohr([(x - 0.14, y, 2.5), (x - 0.14, y, 1.2), (x - 0.1, y, 1.1), (x, y, 1.06), (x + 0.1, y, 1.1), (x + 0.14, y, 1.2), (x + 0.14, y, 2.5)],
               0.04, CHROM, 8)
    # Kabel vom Sockel zu den Ständern
    for sx in (-1, 1):
        m.rohr([(sx * 1.2, 0.5, 0.4), (sx * 1.6, 0.5, 0.7), (sx * 1.95, 0.25, 1.1), (sx * 1.99, 0.11, 1.8)], 0.02, GUMMI, 5, glatt=2)
    m.fertig(verdeckung=0.65, weite=0.6)


@modell
def stimmkristall():
    """Der Kristall im Stimmring: ein großer Doppelender mit Trabanten (Ursprung in der Mitte, schwebt und dreht sich)."""
    m = Modell("stimmkristall")
    z = random.Random(8)
    _kristall(m, Vector((0, 0, -0.05)), Vector((0.05, 0, 1)), 0.85, 0.2, KRISTALL)
    _kristall(m, Vector((0, 0, 0.05)), Vector((-0.08, 0.04, -1)), 0.7, 0.19, KRISTALL)
    for i in range(7):
        a = i * math.tau / 7 + z.uniform(-0.3, 0.3)
        hoch = z.choice((-1, 1))
        _kristall(m, Vector((0.08 * math.cos(a), 0.08 * math.sin(a), z.uniform(-0.15, 0.15))),
                  Vector((math.cos(a) * 0.8, math.sin(a) * 0.8, hoch * z.uniform(0.4, 1.2))), z.uniform(0.3, 0.5), z.uniform(0.05, 0.09), KRISTALL)
    m.fertig(verdeckung=0.3, boden=False, weite=0.2)


@modell
def messpult():
    """Messpult des Stimmlabors: Pultkasten mit schräger Front, rundes Oszilloskop (leuchtet), Zeigerinstrumente,
    Drehknöpfe, Bandspulen. 1,8 m breit, 0,8 m tief, 1,35 m hoch; Bedienseite vorn (−y)."""
    m = Modell("messpult")
    m.kasten((1.8, 0.75, 0.74), (0, 0.02, 0), PULT, 0.02, boden=True)
    m.kasten((1.9, 0.9, 0.05), (0, -0.04, 0.74), HOLZ_DUNKEL, 0.012, boden=True)
    m.kasten((1.6, 0.4, 0.5), (0, -0.2, 0.08), SCHWARZ, 0.0, boden=True)
    # Aufsatz mit schräger Front
    m.platte([(-0.22, 0.0), (0.22, 0.0), (0.22, 0.56), (0.02, 0.56)], 1.8, (-0.9, 0.2, 0.79), PULT, (90, 0, 90), 0.012)
    neig = math.degrees(math.atan2(0.24, 0.56))
    front = lambda x, hz, vor=0.0: (x, 0.2 - 0.22 + 0.24 * (hz / 0.56) - vor * math.cos(math.radians(neig)), 0.79 + hz + vor * math.sin(math.radians(neig)) * 0.0)
    # Oszilloskop
    p = front(-0.45, 0.3)
    m.zylinder(0.19, 0.05, (p[0], p[1] - 0.03, p[2]), STAHL_DUNKEL, 20, (-90 + neig, 0, 0), 0.01)
    m.zylinder(0.155, 0.012, (p[0], p[1] - 0.04, p[2] + 0.004), SCHIRM, 20, (-90 + neig, 0, 0), 0.0)
    # Zeigerinstrumente
    for i in range(3):
        p = front(0.1 + i * 0.3, 0.38)
        m.kasten((0.22, 0.03, 0.17), (p[0], p[1] - 0.012, p[2]), SCHWARZ, 0.006, (neig, 0, 0))
        m.kasten((0.18, 0.012, 0.11), (p[0], p[1] - 0.03, p[2] + 0.015), ANZEIGE, 0.0, (neig, 0, 0))
    # Knöpfe und Schalter
    for i in range(7):
        p = front(0.0 + i * 0.125, 0.15)
        m.zylinder(0.028, 0.035, (p[0], p[1] - 0.035, p[2]), SCHWARZ, 8, (-90 + neig, 0, 0), 0.004)
    for i in range(4):
        p = front(-0.75 + i * 0.2, 0.07)
        m.kasten((0.015, 0.04, 0.05), (p[0], p[1] - 0.02, p[2]), CHROM, 0.0, (neig + 30 * (i % 2), 0, 0))
    m.kasten((0.06, 0.02, 0.03), front(0.78, 0.47), LAMPE_ROT, 0.004, (neig, 0, 0))
    # Bandspulen auf dem Aufsatz
    for x in (-0.55, -0.15):
        m.zylinder(0.15, 0.025, (x, 0.3, 1.36), GEHAEUSE_DUNKEL, 14, fase=0.004)
        m.zylinder(0.05, 0.035, (x, 0.3, 1.36), CHROM, 8, fase=0.0)
    m.kasten((0.9, 0.36, 0.02), (-0.35, 0.3, 1.345), STAHL_DUNKEL, 0.004)
    # Papierstreifen, der noch heraushängt
    m.rohr([(0.55, -0.3, 0.8), (0.55, -0.48, 0.8), (0.56, -0.5, 0.55), (0.52, -0.47, 0.3)], 0.022, PAPIER, 4, glatt=1)
    m.fertig(verdeckung=0.7, weite=0.4)


@modell
def mikrofon():
    """Messmikrofon auf Dreibein: Stange, Galgen, federnd aufgehängte Kapsel (zeigt nach −y). 1,7 m hoch."""
    m = Modell("mikrofon")
    for i in range(3):
        a = i * math.tau / 3 + 0.5
        m.rohr([(0, 0, 0.6), (0.42 * math.cos(a), 0.42 * math.sin(a), 0.0)], 0.014, STAHL_DUNKEL, 5)
        m.kugel(0.025, (0.42 * math.cos(a), 0.42 * math.sin(a), 0.02), GUMMI, 6)
    m.zylinder(0.03, 0.12, (0, 0, 0.54), STAHL_DUNKEL, 8, fase=0.004)
    m.zylinder(0.014, 0.95, (0, 0, 0.6), CHROM, 6, fase=0.0)
    m.zylinder(0.022, 0.06, (0, 0, 1.52), STAHL_DUNKEL, 8, fase=0.0)
    m.rohr([(0, 0.25, 1.5), (0, -0.42, 1.66)], 0.011, CHROM, 5)
    m.ring(0.075, 0.008, (0, -0.45, 1.67), STAHL_DUNKEL, 12, 4, (90, 0, 0))
    m.zylinder(0.032, 0.2, (0, -0.56, 1.67), CHROM, 10, (-90, 0, 0), 0.006)
    m.zylinder(0.036, 0.05, (0, -0.6, 1.67), GEHAEUSE_DUNKEL, 10, (-90, 0, 0), 0.006)
    m.rohr([(0, -0.36, 1.67), (0, -0.1, 1.45), (0.02, 0.02, 0.9), (0.1, 0.2, 0.3), (0.3, 0.5, 0.02)], 0.008, GUMMI, 4, glatt=2)
    m.fertig(verdeckung=0.5, weite=0.2)


# --- Kristallreaktor --------------------------------------------------------------------------------------------------

def _umriss(punkte):
    """Umriss gegen den Uhrzeigersinn (für Modell.platte)."""
    flaeche = sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(punkte, punkte[1:] + punkte[:1]))
    return punkte if flaeche > 0 else punkte[::-1]


def _radialplatte(m: Modell, umriss, dicke: float, winkel: float, s: Stoff, fase: float = 0.02) -> None:
    """Platte, die senkrecht steht und von der Mitte nach außen zeigt: Umriss in (Radius, Höhe), winkel in Grad um z."""
    a = math.radians(winkel)
    m.platte(_umriss(umriss), dicke, (-dicke / 2 * math.sin(a), dicke / 2 * math.cos(a), 0), s, (90, 0, winkel), fase)


@modell
def kristallreaktor():
    """Der Kristallreaktor: Drei stählerne Klauen greifen von einem gestuften Sockel nach oben und halten zwischen ihren
    Zündlanzen den Reaktorkristall (reaktorkristall, schwebt bei z = 5,2). Leuchtende Leiter laufen die Klauen hinauf,
    oben schließt eine Krone mit der Säule zur Decke (bis 11,9 m). Sockel 7,6 m."""
    m = Modell("kristallreaktor")
    stahl = Stoff("stahl-reaktor", (0.17, 0.18, 0.2), 0.45, 0.85)
    m.drehteil([(0.0, 0.0), (3.8, 0.0), (3.8, 0.16), (3.45, 0.16), (3.45, 0.34), (3.0, 0.34), (3.0, 0.5), (1.9, 0.5), (1.75, 0.36), (0.0, 0.36)],
               (0, 0, 0), stahl, 48)
    m.ring(3.47, 0.03, (0, 0, 0.25), MESSING, 48, 5)
    m.ring(3.02, 0.03, (0, 0, 0.42), MESSING, 48, 5)
    # Schale im Boden unter dem Kristall, darin glimmt es
    m.drehteil([(0.0, 0.38), (0.5, 0.38), (1.3, 0.56), (1.42, 0.74), (1.5, 0.74), (1.5, 0.4), (0.0, 0.4)], (0, 0, 0), KUPFER_ALT, 32)
    m.drehteil([(0.0, 0.4), (0.48, 0.4), (0.48, 0.44), (0.0, 0.44)], (0, 0, 0), KERN, 16)
    m.ring(1.75, 0.05, (0, 0, 0.5), KERN, 48, 6)
    for i in range(3):
        w = i * 120.0 + 90.0
        a = math.radians(w)
        c, s = math.cos(a), math.sin(a)
        # Klaue
        _radialplatte(m, [(2.75, 0.34), (3.75, 0.34), (4.0, 3.2), (3.5, 6.4), (2.3, 8.6), (1.05, 9.5), (0.95, 9.0), (1.9, 8.0), (2.85, 6.1), (3.3, 3.2)],
                      0.42, w, stahl, 0.04)
        _radialplatte(m, [(3.2, 0.34), (4.3, 0.34), (4.15, 1.5), (3.7, 2.4), (3.3, 2.4)], 0.9, w, stahl, 0.04)
        # leuchtender Leiter an der Innenkante
        innen = [(2.78, 0.6), (3.26, 3.2), (2.82, 6.05), (1.88, 7.95), (0.98, 8.95)]
        m.rohr([(r * c, r * s, z) for r, z in innen], 0.06, KERN, 6)
        aussen = [(3.78, 0.5), (4.04, 3.2), (3.54, 6.42), (2.33, 8.64), (1.1, 9.52)]
        for versatz in (-0.16, 0.16):
            m.rohr([(r * c - versatz * s, r * s + versatz * c, z) for r, z in aussen], 0.035, KUPFER, 6)
        # Zündlanze: zeigt auf den Kristall
        fuss = Vector((3.05 * c, 3.05 * s, 5.2))
        m.zylinder(0.26, 0.5, fuss, stahl, 12, (0, -90, w), 0.03)
        m.zylinder(0.13, 1.25, Vector((2.6 * c, 2.6 * s, 5.2)), KUPFER_ALT, 10, (0, -90, w), 0.0, 0.07)
        for k in range(6):
            r = 2.5 - k * 0.17
            m.ring(0.15 - k * 0.009, 0.022, (r * c, r * s, 5.2), KUPFER, 10, 4, (0, 90, w))
        m.kugel(0.09, (1.33 * c, 1.33 * s, 5.2), KERN, 10)
        # Bolzenkränze an den Gelenken
        for r, z in ((3.72, 3.2), (3.18, 6.3), (2.1, 8.3)):
            m.zylinder(0.16, 0.5, (r * c + 0.25 * s, r * s - 0.25 * c, z), STAHL_DUNKEL, 8, (90, 0, w), 0.02)
        # Leitung im Boden nach außen
        m.kasten((1.6, 0.14, 0.03), (4.5 * c, 4.5 * s, 0.015), KERN, 0.0, (0, 0, w))
        m.kasten((1.7, 0.4, 0.05), (4.5 * c, 4.5 * s, 0.0), stahl, 0.01, (0, 0, w), boden=True)
    # Krone und Säule zur Decke
    m.ring(1.05, 0.16, (0, 0, 9.35), stahl, 32, 8)
    m.ring(1.05, 0.05, (0, 0, 9.14), KERN, 32, 6)
    m.drehteil([(0.0, 9.0), (0.25, 9.0), (0.55, 9.5), (0.55, 10.3), (0.75, 10.5), (0.75, 10.75), (0.5, 10.9), (0.5, 11.9), (0.0, 11.9)], (0, 0, 0),
               stahl, 20)
    m.kugel(0.2, (0, 0, 8.92), KERN, 12)
    for i in range(6):
        a = i * math.tau / 6
        m.rohr([(0.6 * math.cos(a), 0.6 * math.sin(a), 11.9), (0.62 * math.cos(a), 0.62 * math.sin(a), 10.6), (1.0 * math.cos(a), 1.0 * math.sin(a), 9.5)],
               0.05, GUMMI, 5, glatt=2)
    for i in range(3):
        a = math.radians(i * 120.0 + 30.0)
        m.rohr([(1.05 * math.cos(a), 1.05 * math.sin(a), 9.35), (0.55 * math.cos(a), 0.55 * math.sin(a), 9.9)], 0.05, stahl, 6)
    m.fertig(verdeckung=0.7, weite=1.2)


@modell
def reaktorkristall():
    """Der Reaktorkristall: ein Doppelender, 3 m hoch, mit Trabanten (Ursprung in der Mitte; schwebt und dreht sich)."""
    m = Modell("reaktorkristall")
    z = random.Random(99)
    _kristall(m, Vector((0, 0, -0.1)), Vector((0.04, 0.02, 1)), 1.75, 0.46, KRISTALL)
    _kristall(m, Vector((0, 0, 0.1)), Vector((-0.06, 0.03, -1)), 1.35, 0.44, KRISTALL)
    for i in range(11):
        a = i * math.tau / 11 + z.uniform(-0.25, 0.25)
        hoch = 1 if i % 2 else -1
        _kristall(m, Vector((0.2 * math.cos(a), 0.2 * math.sin(a), z.uniform(-0.3, 0.3))),
                  Vector((math.cos(a) * 0.75, math.sin(a) * 0.75, hoch * z.uniform(0.5, 1.5))), z.uniform(0.55, 1.05), z.uniform(0.1, 0.19), KRISTALL)
    m.fertig(verdeckung=0.3, boden=False, weite=0.3)


# --- Turbinenhalle ----------------------------------------------------------------------------------------------------

@modell
def turbosatz():
    """Turbosatz I: Dampfturbine und Generator auf einem Welle, längs y auf dem Betontisch. Vorn (−y) der Regler mit den
    Fliehkugeln und das Hochdruckgehäuse, dann der dicke Niederdruckteil, die offene Kupplung (turbokupplung dreht sich
    bei y = 1,25, z = 2,3) und hinten Generator und Erreger. Zwei Dampfleitungen steigen zur Decke. 3 × 11 m, 8,8 m hoch."""
    m = Modell("turbosatz")
    email = Stoff("lack-turbine", (0.1, 0.27, 0.21), 0.4, 0.1)
    az = 2.3
    m.kasten((3.0, 11.0, 0.3), (0, 0, 0), Stoff("beton-tisch", (0.3, 0.3, 0.29), 0.9), 0.03, boden=True)
    m.kasten((2.7, 10.7, 0.7), (0, 0, 0.3), Stoff("beton-tisch-hell", (0.36, 0.35, 0.33), 0.85), 0.04, boden=True)
    m.kasten((2.74, 10.74, 0.06), (0, 0, 0.9), WARN, 0.0)
    # Regler mit Fliehkugeln, vorderes Lager
    m.kasten((0.9, 0.9, 1.0), (0, -4.85, 1.0), email, 0.05, boden=True)
    m.zylinder(0.07, 0.75, (0, -4.85, 2.0), STAHL_HELL, 8, fase=0.0)
    for sx in (-1, 1):
        m.rohr([(0, -4.85, 2.7), (sx * 0.3, -4.85, 2.4)], 0.016, STAHL_HELL, 5)
        m.rohr([(sx * 0.3, -4.85, 2.4), (0, -4.85, 2.15)], 0.016, STAHL_HELL, 5)
        m.kugel(0.1, (sx * 0.32, -4.85, 2.4), MESSING, 12)
    m.zylinder(0.05, 0.08, (0, -4.85, 2.72), MESSING, 8, fase=0.01)
    m.ring(0.24, 0.022, (0.62, -4.85, 1.6), LACK_ROT, 14, 5, (0, 90, 0))
    for k in range(3):
        m.kasten((0.03, 0.46, 0.03), (0.62, -4.85, 1.6), LACK_ROT, 0.0, (k * 60, 0, 0))
    m.zylinder(0.04, 0.2, (0.42, -4.85, 1.6), STAHL_HELL, 6, (0, 90, 0), 0.0)
    # Hochdruckgehäuse: gerippt, mit Teilfuge
    m.drehteil([(0.0, -4.35), (0.5, -4.35), (0.62, -4.2), (0.9, -4.0), (0.95, -2.6), (0.7, -2.35), (0.0, -2.35)], (0, 0, az), email, 24, (-90, 0, 0))
    for y in (-3.9, -3.55, -3.2, -2.85):
        m.ring(0.95, 0.04, (0, y, az), email, 24, 5, (90, 0, 0))
    m.kasten((2.2, 1.7, 0.1), (0, -3.3, az), STAHL_DUNKEL, 0.02)
    for sx in (-1, 1):
        for y in (-3.95, -3.5, -3.05, -2.6):
            m.zylinder(0.04, 0.16, (sx * 1.02, y, az - 0.08), STAHL_HELL, 6, fase=0.0)
        m.kasten((0.5, 1.5, az - 0.95), (sx * 0.75, -3.3, 0.9), email, 0.03, boden=True)
    # Niederdruckteil: der dicke Bauch
    m.drehteil([(0.0, -2.35), (0.8, -2.35), (1.2, -2.1), (1.5, -1.6), (1.55, -0.2), (1.25, 0.3), (0.6, 0.55), (0.0, 0.55)], (0, 0, az), email, 28,
               (-90, 0, 0))
    for y in (-1.6, -0.9, -0.2):
        m.ring(1.55, 0.05, (0, y, az), MESSING, 28, 5, (90, 0, 0))
    m.kasten((3.3, 2.4, 0.12), (0, -0.95, az), STAHL_DUNKEL, 0.02)
    for sx in (-1, 1):
        for i in range(6):
            m.zylinder(0.045, 0.2, (sx * 1.56, -2.0 + i * 0.42, az - 0.1), STAHL_HELL, 6, fase=0.0)
        m.kasten((0.7, 2.2, az - 1.0), (sx * 0.95, -0.95, 0.9), email, 0.03, boden=True)
    m.kasten((0.5, 0.012, 0.22), (0, -2.37, az + 0.95), MESSING, 0.006, (-35, 0, 0))
    # Lagerböcke beiderseits der Kupplung
    for y in (0.75, 1.75):
        m.kasten((1.0, 0.36, az - 0.9), (0, y, 0.9), email, 0.04, boden=True)
        m.zylinder(0.36, 0.36, (0, y - 0.18, az), email, 16, (-90, 0, 0), 0.03)
        m.zylinder(0.05, 0.1, (0, y, az + 0.36), MESSING, 8, fase=0.01)
    # Generator: gerippte Trommel auf Füßen, Stirnhauben, Klemmenkasten
    m.zylinder(1.25, 3.0, (0, 2.0, az), MASCHINE, 28, (-90, 0, 0), 0.05)
    for i in range(12):
        m.ring(1.26, 0.035, (0, 2.25 + i * 0.23, az), MASCHINE, 28, 4, (90, 0, 0))
    for y, richt in ((2.0, -1), (5.0, 1)):
        m.drehteil([(0.0, 0.0), (0.45, 0.0), (1.0, 0.12), (1.22, 0.32), (1.22, 0.36), (0.0, 0.36)][::1], (0, y - (0.36 if richt > 0 else 0.0), az),
                   email, 24, (-90, 0, 0) if richt < 0 else (-90, 0, 0))
    for sx in (-1, 1):
        m.kasten((0.5, 2.6, az - 1.5), (sx * 0.95, 3.5, 0.9), MASCHINE, 0.03, boden=True)
    m.kasten((0.7, 0.9, 0.5), (0, 3.5, az + 1.2), STAHL_DUNKEL, 0.04, boden=True)
    for sx in (-0.2, 0.0, 0.2):
        m.zylinder(0.05, 0.22, (sx, 3.5, az + 1.7), Stoff("farbe-porzellan", (0.75, 0.73, 0.68), 0.3), 8, fase=0.01)
        m.rohr([(sx, 3.5, az + 1.9), (sx, 3.5, 8.8)], 0.03, KUPFER, 5)
    # Erreger hinten mit Schleifringen
    m.zylinder(0.5, 0.75, (0, 5.0, az), email, 18, (-90, 0, 0), 0.04)
    for i in range(3):
        m.ring(0.5, 0.03, (0, 5.15 + i * 0.2, az), KUPFER, 18, 5, (90, 0, 0))
    m.kasten((0.8, 0.7, az - 1.3), (0, 5.35, 0.9), email, 0.03, boden=True)
    # Dampfleitungen: zwei weiß ummantelte Rohre zur Decke, Überströmrohr zum Niederdruckteil
    mantel = Stoff("farbe-mantel", (0.6, 0.58, 0.52), 0.9)
    for sx in (-1, 1):
        m.rohr([(sx * 0.42, -3.3, az + 0.8), (sx * 0.42, -3.3, az + 1.6), (sx * 0.9, -3.3, az + 2.3), (sx * 0.9, -3.3, 8.8)], 0.2, mantel, 12, glatt=2)
        for zz in (4.3, 5.4, 6.5, 7.6):
            m.ring(0.21, 0.02, (sx * 0.9, -3.3, zz + 0.4), MESSING, 12, 4)
        m.zylinder(0.3, 0.1, (sx * 0.42, -3.3, az + 0.85), STAHL_DUNKEL, 12, fase=0.01)
        # Absperrventil mit Handrad
        m.zylinder(0.26, 0.4, (sx * 0.9, -3.3, 5.0), email, 12, fase=0.03)
        m.zylinder(0.03, 0.45, (sx * 0.9 + sx * 0.2, -3.3, 5.2), STAHL_HELL, 6, (0, sx * 90, 0), 0.0)
        m.ring(0.2, 0.02, (sx * 0.9 + sx * 0.65, -3.3, 5.2), LACK_ROT, 12, 5, (0, 90, 0))
    m.rohr([(0, -3.0, az + 0.9), (0, -2.7, az + 1.75), (0, -1.7, az + 2.3), (0, -1.0, az + 2.25), (0, -0.9, az + 1.5)], 0.17, KUPFER, 12, glatt=3)
    # Instrumentensäule vorn links mit drei Manometern
    m.kasten((0.5, 0.16, 1.5), (-1.05, -4.9, 0.9), email, 0.02, boden=True)
    for i in range(3):
        m.zylinder(0.13, 0.06, (-1.05, -4.99, 1.4 + i * 0.36), MESSING, 14, (90, 0, 0), 0.01)
        m.zylinder(0.105, 0.012, (-1.05, -5.055, 1.4 + i * 0.36), ANZEIGE, 14, (90, 0, 0), 0.0)
        m.kasten((0.012, 0.006, 0.09), (-1.05 + 0.02, -5.07, 1.42 + i * 0.36), SCHWARZ, 0.0, (0, 30 + i * 40, 0))
    # Geländer auf dem Tisch und Treppe vorn
    _gelaender(m, [(-1.32, -5.3, 0.93), (-1.32, 5.3, 0.93)], MESSING, 0.95, 0.02)
    _gelaender(m, [(1.32, -5.3, 0.93), (1.32, 5.3, 0.93)], MESSING, 0.95, 0.02)
    m.fertig(verdeckung=0.7, weite=1.0)


@modell
def turbokupplung():
    """Kupplung zwischen Turbine und Generator (dreht sich um y, Ursprung auf der Achse): zwei verschraubte Flansche auf
    der Welle; ein gelber Bolzen und die Passfeder zeigen die Drehung."""
    m = Modell("turbokupplung")
    m.zylinder(0.17, 0.66, (0, -0.33, 0), STAHL_HELL, 14, (-90, 0, 0), 0.0)
    for y in (-0.1, 0.01):
        m.zylinder(0.5, 0.09, (0, y, 0), STAHL_DUNKEL, 24, (-90, 0, 0), 0.012)
    for i in range(8):
        a = i * math.tau / 8
        m.zylinder(0.045, 0.3, (0.38 * math.cos(a), -0.15, 0.38 * math.sin(a)), LACK_GRUBE if i == 0 else STAHL_HELL, 6, (-90, 0, 0), 0.006)
    m.kasten((0.07, 0.2, 0.05), (0, 0.2, 0.18), LACK_GRUBE, 0.006)
    m.fertig(verdeckung=0.4, boden=False, weite=0.25)


@modell
def schalttafel():
    """Schalttafel der Zentrale: drei Marmorplatten im Eisenrahmen. Zeigerinstrumente mit Messingrand, Messerschalter aus
    Kupfer, Meldelampen, Sicherungen aus Porzellan; darüber Sammelschienen und drei Schwanenhalslampen. 5,4 m breit,
    3,3 m hoch, an der Wand (Rückseite y = 0)."""
    m = Modell("schalttafel")
    porzellan = Stoff("farbe-porzellan", (0.75, 0.73, 0.68), 0.3)
    m.kasten((5.5, 0.12, 0.25), (0, -0.12, 0), STAHL_DUNKEL, 0.02, boden=True)
    for x in (-2.7, -0.9, 0.9, 2.7):
        m.kasten((0.1, 0.14, 2.95), (x, -0.13, 0.2), STAHL_DUNKEL, 0.012, boden=True)
    m.kasten((5.5, 0.16, 0.12), (0, -0.13, 3.15), STAHL_DUNKEL, 0.015, boden=True)
    for p in range(3):
        px = -1.8 + p * 1.8
        m.kasten((1.7, 0.05, 2.75), (px, -0.16, 0.32), MARMOR_TAFEL, 0.01, boden=True)
        for sx in (-1, 1):
            for zz in (0.42, 2.97):
                m.zylinder(0.022, 0.012, (px + sx * 0.76, -0.19, zz), MESSING, 6, (90, 0, 0), 0.0)
        # Instrumente oben
        if p == 1:
            m.zylinder(0.34, 0.07, (px, -0.185, 2.5), MESSING, 24, (90, 0, 0), 0.012)
            m.zylinder(0.3, 0.012, (px, -0.262, 2.5), ANZEIGE, 24, (90, 0, 0), 0.0)
            m.kasten((0.016, 0.006, 0.27), (px + 0.05, -0.275, 2.58), SCHWARZ, 0.0, (0, 32, 0))
            m.kasten((0.5, 0.012, 0.11), (px, -0.19, 2.02), MESSING, 0.006)
        else:
            for sx in (-1, 1):
                m.zylinder(0.22, 0.06, (px + sx * 0.38, -0.185, 2.55), MESSING, 18, (90, 0, 0), 0.01)
                m.zylinder(0.19, 0.012, (px + sx * 0.38, -0.252, 2.55), ANZEIGE, 18, (90, 0, 0), 0.0)
                m.kasten((0.012, 0.006, 0.17), (px + sx * 0.38 - 0.04, -0.265, 2.6), SCHWARZ, 0.0, (0, -35 * sx - 10 * p, 0))
        # Messerschalter in der Mitte
        for i in range(3):
            x = px - 0.5 + i * 0.5
            offen = (p + i) % 3 == 0
            for zz in (1.45, 1.85):
                m.kasten((0.09, 0.07, 0.06), (x, -0.215, zz), KUPFER, 0.006)
            if offen:
                m.kasten((0.035, 0.012, 0.44), (x, -0.36, 1.58), KUPFER, 0.0, (48, 0, 0))
                m.zylinder(0.03, 0.14, (x, -0.52, 1.74), SCHWARZ, 8, (48, 0, 0), 0.006)
            else:
                m.kasten((0.035, 0.012, 0.46), (x, -0.25, 1.65), KUPFER, 0.0)
                m.zylinder(0.03, 0.14, (x, -0.26, 1.88), SCHWARZ, 8, (-90, 0, 0), 0.006)
        # Meldelampen und Sicherungen unten
        for i in range(5):
            x = px - 0.6 + i * 0.3
            m.zylinder(0.04, 0.035, (x, -0.185, 1.1), LAMPE_ROT if (i + p) % 3 else LAMPE_GRUEN, 8, (90, 0, 0), 0.006)
            m.zylinder(0.038, 0.16, (x, -0.24, 0.62), porzellan, 8, fase=0.008)
            for zz in (0.6, 0.8):
                m.kasten((0.09, 0.07, 0.03), (x, -0.215, zz), MESSING, 0.004)
    # Sammelschienen über der Tafel und Schwanenhalslampen
    for i in range(3):
        m.kasten((5.3, 0.012, 0.06), (0, -0.06 - i * 0.05, 3.42 + i * 0.0), KUPFER, 0.0)
    for x in (-2.4, -0.9, 0.9, 2.4):
        m.zylinder(0.045, 0.16, (x, -0.11, 3.27), porzellan, 8, fase=0.008)
    for x in (-1.8, 0.0, 1.8):
        m.rohr([(x, -0.14, 3.27), (x, -0.2, 3.6), (x, -0.5, 3.72), (x, -0.72, 3.56)], 0.016, MESSING, 6, glatt=2)
        m.drehteil([(0.0, 0.0), (0.04, 0.0), (0.16, -0.12), (0.17, -0.14), (0.0, -0.14)][::-1], (x, -0.74, 3.57), STAHL_DUNKEL, 12, (-25, 0, 0))
        m.kugel(0.05, (x, -0.77, 3.47), LAMPE_WARM, 8)
    m.fertig(verdeckung=0.7, boden=False, wand=0.0, weite=0.4)


@modell
def bogenfenster():
    """Blindfenster der Turbinenhalle: Rundbogen aus Sandstein, dahinter Milchglas im Eisensprossenwerk, das am Netz warm
    leuchtet. 2,6 m breit, 5,9 m hoch (Unterkante der Bank bei 0,9 m), an der Wand (Rückseite y = 0)."""
    m = Modell("bogenfenster")
    halb, unten, kaempfer = 1.0, 1.05, 4.9
    # Glas mit Bogen
    umriss = [(-halb, unten), (halb, unten), (halb, kaempfer)]
    for i in range(1, 12):
        a = math.pi * i / 12
        umriss.append((halb * math.cos(a), kaempfer + halb * math.sin(a)))
    umriss.append((-halb, kaempfer))
    m.platte(_umriss(umriss), 0.02, (0, -0.05, 0), FENSTER, (90, 0, 0), 0.0)
    # Sprossen
    for x in (-0.5, 0.0, 0.5):
        hoch = kaempfer + math.sqrt(max(0.0, halb * halb - x * x)) - unten
        m.kasten((0.035, 0.04, hoch), (x, -0.085, unten), STAHL_DUNKEL, 0.0, boden=True)
    zz = unten + 0.64
    while zz < kaempfer + 0.05:
        m.kasten((2.0, 0.04, 0.03), (0, -0.085, zz), STAHL_DUNKEL, 0.0)
        zz += 0.64
    for i in (1, 2, 3):
        a = math.pi * i / 4
        m.rohr([(0, -0.085, kaempfer), (0.98 * math.cos(a), -0.085, kaempfer + 0.98 * math.sin(a))], 0.016, STAHL_DUNKEL, 4)
    m.ring(0.36, 0.018, (0, -0.085, kaempfer), STAHL_DUNKEL, 16, 4, (90, 0, 0))
    # Gewände, Bank, Bogensteine
    for sx in (-1, 1):
        for i in range(8):
            hz = unten + i * (kaempfer - unten) / 8
            m.kasten((0.32 if i % 2 else 0.26, 0.2, (kaempfer - unten) / 8 - 0.012), (sx * (halb + (0.16 if i % 2 else 0.13)), -0.1, hz),
                     SANDSTEIN_HELL if i % 2 else SANDSTEIN, 0.012, boden=True)
    m.kasten((2.9, 0.34, 0.16), (0, -0.17, unten - 0.16), SANDSTEIN_HELL, 0.02, boden=True)
    steine = 11
    for i in range(steine):
        w = -90 + (i + 0.5) * 180 / steine
        a = math.radians(w)
        mitte = i == steine // 2
        r = halb + (0.2 if mitte else 0.15)
        m.kasten((0.36 if not mitte else 0.42, 0.24 if mitte else 0.2, 0.4 if mitte else 0.3), (r * math.sin(a), -0.1, kaempfer + r * math.cos(a)),
                 SANDSTEIN_HELL if mitte or i % 2 else SANDSTEIN, 0.014, (0, w, 0))
    m.fertig(verdeckung=0.7, boden=False, wand=0.0, weite=0.4)


# --- Kaue -------------------------------------------------------------------------------------------------------------

def _kette(m: Modell, x: float, y: float, z0: float, z1: float, s: Stoff) -> None:
    n = max(1, int((z1 - z0) / 0.085))
    for i in range(n):
        m.kasten((0.03, 0.008, 0.095) if i % 2 else (0.008, 0.03, 0.095), (x, y, z0 + (i + 0.5) * (z1 - z0) / n), s, 0.0)


def _haken(m: Modell, z: random.Random, jacke: Stoff, hose: Stoff, helm, stiefel: bool) -> None:
    """Kleiderhaken der Kaue (Ursprung oben an der Kette, hängt 2,6 m herab): Hakenkreuz mit Korb, daran die Kluft."""
    _kette(m, 0, 0, -1.5, 0.0, STAHL_DUNKEL)
    kz = -1.55
    m.zylinder(0.025, 0.1, (0, 0, kz - 0.02), STAHL_DUNKEL, 6, fase=0.0)
    for i in range(4):
        a = i * math.pi / 2 + 0.4
        c, s = math.cos(a), math.sin(a)
        m.rohr([(0, 0, kz), (0.2 * c, 0.2 * s, kz - 0.05), (0.24 * c, 0.24 * s, kz - 0.14), (0.2 * c, 0.2 * s, kz - 0.18)], 0.01, STAHL_DUNKEL, 4)
    # Seifenkorb obenauf
    m.drehteil([(0.0, 0.0), (0.12, 0.0), (0.17, 0.1), (0.165, 0.1), (0.115, 0.01), (0.0, 0.01)], (0, 0, kz + 0.06), GITTER, 10)
    # Jacke: hängt an den Schultern, Ärmel herab
    m.polster((0.46, 0.2, 0.66), (0.02, 0.0, kz - 0.86), jacke, 3.2, 5, (0, 0, z.uniform(-25, 25)))
    for sx in (-1, 1):
        m.polster((0.13, 0.14, 0.62), (sx * 0.27, z.uniform(-0.04, 0.04), kz - 0.95), jacke, 3.0, 4, (0, sx * 7, 0))
    # Hose über dem Haken gegenüber
    m.polster((0.3, 0.1, 0.78), (-0.05, 0.2, kz - 1.0), hose, 3.5, 4, (4, 0, z.uniform(-20, 20)))
    if helm is not None:
        m.drehteil([(0.0, 0.17), (0.09, 0.15), (0.14, 0.08), (0.15, 0.0), (0.19, -0.01), (0.19, 0.0), (0.0, 0.0)][::-1], (0.2, -0.16, kz - 0.42),
                   helm, 12, (z.uniform(60, 110), 0, 0))
    if stiefel:
        for sx in (-1, 1):
            m.rohr([(sx * 0.05, -0.22, kz - 0.18), (sx * 0.07, -0.2, kz - 0.5)], 0.006, SEIL, 3)
            m.polster((0.11, 0.12, 0.34), (sx * 0.08, -0.2, kz - 0.85), GUMMI, 3.0, 4, (0, sx * 8, 0))
            m.polster((0.11, 0.26, 0.1), (sx * 0.08, -0.26, kz - 0.9), GUMMI, 3.0, 4, (0, sx * 8, 0))


@modell
def kleiderhaken_1():
    """Kleiderhaken der Kaue mit Kluft, Helm und Stiefeln (hängt an der Kette unter der Decke, Ursprung oben)."""
    m = Modell("kleiderhaken_1")
    _haken(m, random.Random(1), TUCH, TUCH_BLAU, Stoff("lack-helm", (0.62, 0.6, 0.52), 0.5, 0.2), True)
    m.fertig(verdeckung=0.6, boden=False, weite=0.3)


@modell
def kleiderhaken_2():
    """Kleiderhaken mit Straßenkleidung: heller Mantel, Hose, keine Stiefel."""
    m = Modell("kleiderhaken_2")
    _haken(m, random.Random(2), TUCH_HELL, TUCH, None, False)
    m.fertig(verdeckung=0.6, boden=False, weite=0.3)


@modell
def kleiderhaken_3():
    """Kleiderhaken mit dunkler Kluft und gelbem Helm, ohne Stiefel."""
    m = Modell("kleiderhaken_3")
    _haken(m, random.Random(3), Stoff("stoff-kluft-braun", (0.24, 0.19, 0.14), 1.0), TUCH, LACK_GRUBE, False)
    m.fertig(verdeckung=0.6, boden=False, weite=0.3)


@modell
def kauenbank():
    """Bank der Kaue: Lattensitz auf Gussfüßen, dahinter die Kettenleiste mit nummerierten Schlössern (dort werden die
    Ketten der Haken festgemacht). 2,6 m breit, Sitz 0,46 m, Leiste 1,25 m hoch; Sitzseite vorn (−y)."""
    m = Modell("kauenbank")
    for x in (-1.1, 0.0, 1.1):
        m.platte([(-0.2, 0.0), (0.24, 0.0), (0.2, 0.42), (-0.16, 0.42)], 0.05, (x - 0.025, -0.02, 0), STAHL_DUNKEL, (90, 0, 90), 0.008)
        m.kasten((0.05, 0.05, 1.25), (x, 0.24, 0), STAHL_DUNKEL, 0.006, boden=True)
    for i in range(5):
        m.kasten((2.6, 0.075, 0.03), (0, -0.2 + i * 0.09, 0.44), BOHLE, 0.006)
    m.kasten((2.6, 0.03, 0.09), (0, 0.24, 1.2), STAHL_DUNKEL, 0.006)
    m.kasten((2.5, 0.2, 0.02), (0, 0.02, 0.14), GITTER, 0.0)
    for i in range(12):
        x = -1.2 + i * 0.218
        m.kasten((0.07, 0.008, 0.05), (x, 0.222, 1.2), PAPIER, 0.0)
        m.kasten((0.04, 0.03, 0.05), (x, 0.275, 1.14), MESSING, 0.006)
        m.ring(0.016, 0.004, (x, 0.275, 1.18), STAHL_HELL, 6, 3, (0, 90, 0))
    m.fertig(verdeckung=0.7, weite=0.35)


@modell
def brause():
    """Brauseplatz der Kaue: gekachelte Trennwand (rechts), Steigrohr an der Wand, Brausekopf, zwei Ventile, Ablauf.
    1,1 m breit, Rückseite an der Wand (y = 0), 2,3 m hoch."""
    m = Modell("brause")
    m.kasten((0.1, 0.95, 1.95), (0.5, -0.475, 0), KACHEL, 0.012, boden=True)
    m.kasten((0.12, 0.97, 0.05), (0.5, -0.485, 1.95), Stoff("farbe-kachel-gruen", (0.2, 0.32, 0.28), 0.25), 0.01, boden=True)
    m.rohr([(-0.1, -0.04, 0.0), (-0.1, -0.04, 2.15), (-0.1, -0.2, 2.25), (-0.1, -0.45, 2.2)], 0.017, CHROM, 6, glatt=1)
    m.drehteil([(0.0, 0.0), (0.03, 0.0), (0.11, -0.07), (0.11, -0.085), (0.0, -0.085)][::-1], (-0.1, -0.47, 2.2), CHROM, 12, (-20, 0, 0))
    for zz, s in ((1.15, LACK_ROT), (1.0, LACK_BLAU)):
        m.zylinder(0.02, 0.07, (-0.1, -0.05, zz), CHROM, 6, (90, 0, 0), 0.0)
        m.zylinder(0.04, 0.02, (-0.1, -0.12, zz), s, 8, (90, 0, 0), 0.004)
    m.zylinder(0.07, 0.008, (-0.05, -0.5, 0.0), STAHL_DUNKEL, 10, fase=0.0)
    m.kasten((0.16, 0.09, 0.02), (0.36, -0.3, 1.1), CHROM, 0.004)
    m.kasten((0.08, 0.05, 0.03), (0.36, -0.3, 1.125), WACHS, 0.008)
    m.fertig(verdeckung=0.7, wand=0.0, weite=0.35)


@modell
def lampenregal():
    """Regal der Lampenstube: vier Böden voller Grubenlampen an der Ladeschiene. Wer einfuhr, nahm seine Lampe mit:
    Die Lücken sind die, die nicht zurückkamen. Einige Lampen brennen noch (leucht-lampe). 2,6 × 0,45 m, 2,1 m hoch."""
    m = Modell("lampenregal")
    z = random.Random(40)
    for sx in (-1, 1):
        for y in (-0.2, 0.2):
            m.kasten((0.05, 0.05, 2.1), (sx * 1.27, y, 0), STAHL_DUNKEL, 0.006, boden=True)
        m.rohr([(sx * 1.27, -0.2, 0.15), (sx * 1.27, 0.2, 0.95)], 0.012, STAHL_DUNKEL, 4)
    m.kasten((2.6, 0.02, 2.0), (0, 0.22, 0.08), STAHL_DUNKEL, 0.0, boden=True)
    for b in range(4):
        hz = 0.35 + b * 0.47
        m.kasten((2.56, 0.42, 0.03), (0, 0, hz), BOHLE, 0.006)
        m.kasten((2.5, 0.012, 0.03), (0, 0.2, hz + 0.34), KUPFER, 0.0)
        for i in range(9):
            x = -1.08 + i * 0.27
            m.kasten((0.09, 0.006, 0.04), (x, -0.213, hz), PAPIER, 0.0)
            if z.random() < 0.38:
                continue
            brennt = z.random() < 0.3
            y = z.uniform(-0.04, 0.04)
            m.zylinder(0.055, 0.1, (x, y, hz + 0.015), STAHL_DUNKEL if z.random() < 0.6 else MESSING, 8, fase=0.006)
            m.zylinder(0.042, 0.1, (x, y, hz + 0.115), LAMPE_WARM if brennt else GLAS, 8, fase=0.0)
            for k in range(3):
                a = k * math.tau / 3
                m.kasten((0.006, 0.006, 0.1), (x + 0.048 * math.cos(a), y + 0.048 * math.sin(a), hz + 0.165), STAHL_DUNKEL, 0.0)
            m.zylinder(0.056, 0.035, (x, y, hz + 0.215), STAHL_DUNKEL, 8, fase=0.006)
            m.ring(0.03, 0.005, (x, y, hz + 0.275), STAHL_DUNKEL, 8, 3, (90, 0, 0))
            m.rohr([(x, y + 0.05, hz + 0.06), (x, 0.19, hz + 0.34)], 0.005, GUMMI, 3)
    m.kasten((1.4, 0.02, 0.16), (0, -0.23, 2.02), LACK_GRUBE, 0.006)
    m.fertig(verdeckung=0.7, weite=0.3)


# --- Lazarett und Fundort ---------------------------------------------------------------------------------------------

@modell
def schleifkorb():
    """Schleifkorb der Grubenwehr: Korbtrage aus Stahlrohr mit Segeltuch und drei Gurten, 2,1 m lang (längs y)."""
    m = Modell("schleifkorb")
    for sx in (-1, 1):
        m.rohr([(sx * 0.2, -1.05, 0.1), (sx * 0.3, -0.85, 0.22), (sx * 0.3, 0.85, 0.22), (sx * 0.2, 1.05, 0.1)], 0.018, STAHL_HELL, 6, glatt=1)
        m.rohr([(sx * 0.17, -0.95, 0.03), (sx * 0.2, 0.95, 0.03)], 0.016, STAHL_HELL, 5)
    for y in (-1.05, 1.05):
        m.rohr([(-0.2, y, 0.1), (0.2, y, 0.1)], 0.018, STAHL_HELL, 6)
    for y in (-0.8, -0.4, 0.0, 0.4, 0.8):
        m.rohr([(-0.3, y, 0.22), (-0.19, y, 0.03), (0.19, y, 0.03), (0.3, y, 0.22)], 0.012, STAHL_HELL, 5)
    m.polster((0.44, 1.9, 0.06), (0, 0, 0.045), TUCH_HELL, 4.0, 4)
    for y in (-0.55, 0.05, 0.6):
        m.kasten((0.62, 0.06, 0.012), (0, y, 0.235), LEDER, 0.0)
        m.kasten((0.05, 0.07, 0.02), (0.12, y, 0.245), MESSING, 0.004)
    m.polster((0.3, 0.26, 0.1), (0, -0.82, 0.08), TUCH, 3.0, 4)
    m.fertig(verdeckung=0.7, weite=0.3)


@modell
def kerzen():
    """Kerzen, wie sie die Kumpel aufgestellt haben: sieben Stück verschieden weit herabgebrannt auf einem Brett,
    Wachsnasen, eine Messingmarke davor. 0,6 m breit."""
    m = Modell("kerzen")
    z = random.Random(4)
    m.kasten((0.62, 0.26, 0.03), (0, 0, 0), GRUBENHOLZ_ALT, 0.006, boden=True)
    for i in range(7):
        x = -0.25 + i * 0.083 + z.uniform(-0.015, 0.015)
        y = z.uniform(-0.07, 0.07)
        h = z.uniform(0.05, 0.24)
        m.zylinder(0.022, h, (x, y, 0.03), WACHS, 8, fase=0.004)
        m.zylinder(0.045, 0.008, (x, y, 0.03), WACHS, 8, fase=0.0)
        m.kasten((0.004, 0.004, 0.02), (x, y, 0.04 + h), SCHWARZ, 0.0)
        if i != 2:
            m.drehteil([(0.0, 0.0), (0.012, 0.012), (0.009, 0.03), (0.0, 0.055)], (x, y, 0.045 + h), FLAMME, 6)
    m.zylinder(0.035, 0.005, (0.12, -0.17, 0.0), MESSING, 10, fase=0.0)
    m.fertig(verdeckung=0.6, weite=0.15)


@modell
def barbaraschrein():
    """Schrein der heiligen Barbara, Schutzpatronin der Bergleute: Holzkasten mit Giebel an der Wand (Rückseite y = 0),
    darin die geschnitzte Figur mit Turm, davor Kerzenstümpfe. 0,7 m breit, 1,1 m hoch."""
    m = Modell("barbaraschrein")
    blau = Stoff("farbe-barbara", (0.16, 0.24, 0.42), 0.7)
    m.kasten((0.7, 0.3, 0.04), (0, -0.15, 0), GRUBENHOLZ, 0.006, boden=True)
    m.kasten((0.62, 0.02, 0.8), (0, -0.01, 0.04), GRUBENHOLZ_ALT, 0.0, boden=True)
    for sx in (-1, 1):
        m.kasten((0.04, 0.26, 0.8), (sx * 0.31, -0.13, 0.04), GRUBENHOLZ, 0.006, boden=True)
        m.kasten((0.5, 0.32, 0.035), (sx * 0.18, -0.15, 0.97), GRUBENHOLZ, 0.006, (0, sx * 32, 0))
    # Figur: Gewand, Kopf, Krone, Turm im Arm
    m.drehteil([(0.0, 0.0), (0.11, 0.0), (0.085, 0.2), (0.06, 0.36), (0.075, 0.42), (0.04, 0.46), (0.0, 0.46)], (0, -0.12, 0.04), blau, 10)
    m.kugel(0.045, (0, -0.12, 0.54), Stoff("farbe-gesicht", (0.72, 0.6, 0.48), 0.7), 8)
    m.zylinder(0.04, 0.03, (0, -0.12, 0.58), GOLD, 8, fase=0.004, radius_oben=0.05)
    m.zylinder(0.03, 0.16, (0.1, -0.16, 0.3), Stoff("farbe-turm", (0.6, 0.56, 0.48), 0.8), 8, fase=0.004)
    m.drehteil([(0.0, 0.0), (0.038, 0.0), (0.0, 0.05)], (0.1, -0.16, 0.46), LACK_ROT, 8)
    for x, h in ((-0.2, 0.07), (-0.12, 0.04), (0.22, 0.09)):
        m.zylinder(0.018, h, (x, -0.22, 0.04), WACHS, 6, fase=0.0)
        m.drehteil([(0.0, 0.0), (0.01, 0.01), (0.007, 0.025), (0.0, 0.045)], (x, -0.22, 0.045 + h), FLAMME, 6)
    m.fertig(verdeckung=0.7, boden=False, wand=0.0, weite=0.2)
