"""Requisiten der Zeche (mittlere Etage, maps/bunker/zeche/): die alte Zechenverwaltung, die zum Bunker wurde.

Hängebank (Schachtgerüst, Kreiselwipper, Signaltafel), Lohnhalle (Lohnschalter, Markenschrank, Lichtgaden, Bank, Uhr),
Wagenhalle (Drehscheibe, Brückenkran, Radsatzbock), Grubenwehr (Geräteregal, Prüfstand, Einsatztafel),
Markscheiderei und Archiv (Rollregal, Planschrank, Leuchttisch, Theodolit, Aktenvernichter, Glaswand), Grubenwarte
(Grubenbild, Steuerpult, Linienschreiber, Schachtverschluss), Fernmelde (Klappenschrank, Fernschreiber, Hauptverteiler),
Wetterwarte (Hauptlüfter, Wetterklappe, Gasmesstafel), Werkschutz (Zellengitter) und Waffenkammer (Tresortür).

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben. Wandmöbel haben den
Ursprung an der Wand (Unterkante) und reichen nach −y in den Raum. Bewegliche Teile sind eigene Modelle
(kreiselwipper_trommel, hauptluefter_rotor).
"""

from __future__ import annotations

import math
import random

from mathutils import Vector

from grube import KRISTALL, ROST, _fahrgestell, _kristall
from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

EICHE = Stoff("holz-eiche", (0.42, 0.27, 0.14), 0.45)
EICHE_DUNKEL = Stoff("holz-eiche-dunkel", (0.24, 0.14, 0.07), 0.45)
TEAK = Stoff("holz-teak", (0.38, 0.22, 0.11), 0.4)
GUSS = Stoff("stahl-guss", (0.13, 0.13, 0.13), 0.6, 0.6)
NIET = Stoff("stahl-niet", (0.21, 0.22, 0.21), 0.6, 0.7)
GERUEST = Stoff("lack-geruest", (0.2, 0.26, 0.24), 0.55, 0.5)          # Grün der Schachtgerüste
WARTE = Stoff("lack-warte", (0.52, 0.56, 0.52), 0.5, 0.25)              # Grau-Grün der Sechziger
WARTE_DUNKEL = Stoff("lack-warte-dunkel", (0.22, 0.25, 0.24), 0.5, 0.3)
WEHR = Stoff("lack-wehr", (0.55, 0.1, 0.07), 0.5, 0.35)                 # Rot der Grubenwehr
GERAET = Stoff("lack-geraet", (0.3, 0.34, 0.3), 0.55, 0.35)
BAKELIT = Stoff("farbe-bakelit", (0.08, 0.06, 0.05), 0.35)
EMAIL = Stoff("farbe-email", (0.86, 0.86, 0.82), 0.25)
MARMOR = Stoff("beton-marmor", (0.7, 0.68, 0.62), 0.25)
TAFEL = Stoff("lack-tafel", (0.09, 0.11, 0.1), 0.8, 0.0)
FILZ = Stoff("stoff-filz", (0.18, 0.3, 0.22), 1.0)
KABEL = [Stoff("gummi-rot", (0.5, 0.08, 0.05), 0.7), Stoff("gummi-gelb", (0.7, 0.55, 0.1), 0.7),
         Stoff("gummi-blau", (0.1, 0.2, 0.45), 0.7), Stoff("gummi-grau", (0.4, 0.4, 0.38), 0.7)]
ORDNER = [Stoff("farbe-ordner-1", (0.5, 0.42, 0.28), 0.8), Stoff("farbe-ordner-2", (0.22, 0.3, 0.42), 0.8),
          Stoff("farbe-ordner-3", (0.46, 0.14, 0.1), 0.8), Stoff("farbe-ordner-4", (0.24, 0.32, 0.22), 0.8)]
TAG = Stoff("leucht-tag", (0.78, 0.88, 1.0), 0.5, 0.0, 1.6)              # falsches Tageslicht hinter Milchglas
TISCHLICHT = Stoff("leucht-tisch", (0.96, 0.95, 0.86), 0.3, 0.0, 1.3)
ZIFFER = Stoff("leucht-ziffer", (0.95, 0.94, 0.88), 0.4, 0.0, 0.5)
BANKERLAMPE = Stoff("leucht-banker", (0.25, 0.85, 0.45), 0.3, 0.0, 1.2)
SAUERSTOFF = Stoff("lack-sauerstoff", (0.2, 0.32, 0.6), 0.45, 0.4)


def _instrument(m: Modell, ort, r: float = 0.07, rot: bool = False) -> None:
    """Rundes Zeigerinstrument mit Blick nach −y (Gehäuse, hell leuchtendes Blatt, Zeiger)."""
    x, y, z = ort
    m.zylinder(r, 0.05, (x, y + 0.025, z), SCHWARZ, 20, dreh=(90, 0, 0))
    m.zylinder(r * 0.86, 0.006, (x, y - 0.026, z), ZIFFER, 20, dreh=(90, 0, 0), fase=0.0)
    m.kasten((0.006, 0.004, r * 0.75), (x + 0.012, y - 0.032, z + r * 0.18), LACK_ROT if rot else SCHWARZ, fase=0.0, dreh=(0, 38, 0))


def _nieten(m: Modell, a, b, schritt: float = 0.12, r: float = 0.014, s: Stoff = None) -> None:
    """Eine Nietreihe von a nach b (kleine Halbkugeln, Blick nach −y)."""
    a, b = Vector(a), Vector(b)
    n = max(1, int((b - a).length / schritt))
    for i in range(n + 1):
        m.zylinder(r, 0.012, tuple(a.lerp(b, i / n)), s or NIET, 6, dreh=(90, 0, 0), fase=0.0)


def _gitterstab(m: Modell, a, b, breite: float, s: Stoff) -> None:
    """Gitterträger zwischen a und b: zwei Gurte, dazwischen ein Zickzack aus Flachstahl (für Gerüst und Kran)."""
    a, b = Vector(a), Vector(b)
    lang = (b - a).length
    rich = (b - a).normalized()
    quer = rich.cross(Vector((0, 0, 1))) if abs(rich.z) < 0.9 else Vector((1, 0, 0))
    quer.normalize()
    for s_ in (-1, 1):
        m.rohr([a + quer * s_ * breite / 2, b + quer * s_ * breite / 2], 0.045, s, 4)
    n = max(2, int(lang / breite))
    for i in range(n):
        p = a + rich * (lang * i / n)
        q = a + rich * (lang * (i + 1) / n)
        m.rohr([p + quer * (breite / 2 if i % 2 == 0 else -breite / 2), q + quer * (-breite / 2 if i % 2 == 0 else breite / 2)],
               0.02, s, 4)


# --- Hängebank -------------------------------------------------------------------------------------------------------

@modell
def schachtgeruest():
    """Schachtgerüst der Hängebank um den Förderschacht (Ursprung = Schachtmitte auf dem Boden): vier genietete Stützen
    aus Gitterträgern, oben ein umlaufender Rahmen auf 8 m, Andreaskreuze an Ost- und Westseite, Signallampen an der
    Korbtür (−y). Die Stützen stehen 2,55 m von der Mitte; dazwischen bleibt alles frei für Korb und Schachttore."""
    m = Modell("schachtgeruest")
    a = 2.55
    h = 8.2
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * a, sy * a
            m.kasten((0.62, 0.62, 0.32), (x, y, 0), Stoff("beton-fuss", (0.38, 0.37, 0.35), 0.9), 0.03, boden=True)
            m.kasten((0.4, 0.4, 0.04), (x, y, 0.32), NIET, 0.004, boden=True)
            for ex in (-1, 1):
                for ey in (-1, 1):
                    m.kasten((0.08, 0.08, h - 0.36), (x + ex * 0.13, y + ey * 0.13, 0.36), GERUEST, 0.006, boden=True)
            k = 0.36
            while k < h - 0.5:
                for dx, dy in ((1, 0), (0, 1)):
                    for s_ in (-1, 1):
                        p = (x + (s_ * 0.13 if dx == 0 else -0.13), y + (s_ * 0.13 if dy == 0 else -0.13), k)
                        q = (x + (s_ * 0.13 if dx == 0 else 0.13), y + (s_ * 0.13 if dy == 0 else 0.13), k + 0.34)
                        m.rohr([p, q], 0.015, GERUEST, 4)
                k += 0.34
    # Rahmen oben: Gitterträger zwischen den Stützen, darüber eine Bühne mit Geländer
    for s_ in (-1, 1):
        _gitterstab(m, (-a, s_ * a, h - 0.55), (a, s_ * a, h - 0.55), 0.5, GERUEST)
        _gitterstab(m, (s_ * a, -a, h - 0.55), (s_ * a, a, h - 0.55), 0.5, GERUEST)
        m.kasten((2 * a + 0.5, 0.36, 0.06), (0, s_ * a, h - 0.25), NIET, 0.006)
        m.kasten((0.36, 2 * a + 0.5, 0.06), (s_ * a, 0, h - 0.25), NIET, 0.006)
    # Andreaskreuze an Ost- und Westseite, Querriegel auf halber Höhe
    for sx in (-1, 1):
        for z0, z1 in ((0.5, 4.0), (4.0, 7.3)):
            m.rohr([(sx * a, -a, z0), (sx * a, a, z1)], 0.05, GERUEST, 6)
            m.rohr([(sx * a, a, z0), (sx * a, -a, z1)], 0.05, GERUEST, 6)
        m.kasten((0.22, 2 * a, 0.3), (sx * a, 0, 4.0), GERUEST, 0.01)
    m.kasten((2 * a, 0.22, 0.3), (0, a, 4.6), GERUEST, 0.01)
    m.kasten((2 * a, 0.22, 0.3), (0, -a, 4.6), GERUEST, 0.01)
    # Schild und Signallampen über der Korbtür (−y)
    m.kasten((2.4, 0.05, 0.55), (0, -a - 0.14, 4.25), EMAIL, 0.008)
    m.kasten((2.5, 0.04, 0.63), (0, -a - 0.11, 4.25), GUSS, 0.006)
    for i, lampe in enumerate((LAMPE_ROT, LAMPE_GELB, LAMPE_GRUEN)):
        x = -0.5 + i * 0.5
        m.zylinder(0.13, 0.12, (x, -a - 0.1, 5.15), GUSS, 16, dreh=(90, 0, 0))
        m.drehteil([(0.0, 0.0), (0.1, 0.0), (0.1, 0.04), (0.06, 0.09), (0.0, 0.1)], (x, -a - 0.22, 5.15), lampe, 16, dreh=(90, 0, 0))
        m.kasten((0.3, 0.12, 0.03), (x, -a - 0.24, 5.3), GUSS, 0.004)
    m.fertig(verdeckung=0.55, weite=1.0)


@modell
def kreiselwipper():
    """Kreiselwipper (Gestell): Grube mit Rost, zwei Lagerböcke mit je zwei Laufrollen, Antrieb mit Zahnkranzritzel
    und Motor. Die Trommel (kreiselwipper_trommel) dreht sich um die y-Achse auf Höhe 1,25 m. 2,8 m lang (y), 3,2 m breit."""
    m = Modell("kreiselwipper")
    m.kasten((2.6, 2.4, 0.06), (0, 0, 0.0), GITTER, 0.004, boden=True)
    m.kasten((2.9, 0.12, 0.08), (0, 1.26, 0), WARN, 0.004, boden=True)
    m.kasten((2.9, 0.12, 0.08), (0, -1.26, 0), WARN, 0.004, boden=True)
    for sy in (-1, 1):
        y = sy * 0.95
        m.kasten((2.7, 0.3, 0.32), (0, y, 0.0), GUSS, 0.02, boden=True)
        for sx in (-1, 1):
            m.kasten((0.3, 0.26, 0.3), (sx * 0.72, y, 0.3), GUSS, 0.02, boden=True)
            m.zylinder(0.15, 0.14, (sx * 0.72, y - 0.07, 0.72 - 0.42 + 0.3), STAHL, 20, dreh=(-90, 0, 0))
    # Antrieb an +x: Motor, Getriebe, Ritzel am Zahnkranz
    m.kasten((0.6, 0.5, 0.55), (1.65, 0.95, 0.0), GERUEST, 0.03, boden=True)
    m.zylinder(0.26, 0.7, (1.65, 0.6, 0.85), GERUEST, 20, dreh=(-90, 0, 0))
    for i in range(10):
        m.ring(0.27, 0.012, (1.65, 0.65 + i * 0.06, 0.85), GUSS, 20, 4, dreh=(90, 0, 0))
    m.zylinder(0.14, 0.12, (1.25, 0.95, 0.6), STAHL_DUNKEL, 12, dreh=(-90, 0, 0))
    m.kasten((0.5, 0.2, 0.4), (1.4, 1.05, 0.55), STAHL_DUNKEL, 0.02)
    # Bedienstand mit Pilztaster
    m.kasten((0.4, 0.3, 1.05), (-1.6, -1.1, 0.0), GERUEST, 0.02, boden=True)
    m.kasten((0.44, 0.34, 0.06), (-1.6, -1.1, 1.05), STAHL_DUNKEL, 0.01, boden=True)
    m.zylinder(0.05, 0.05, (-1.66, -1.14, 1.11), LACK_ROT, 12)
    m.zylinder(0.035, 0.04, (-1.5, -1.14, 1.11), LACK_GRUEN, 12)
    m.fertig(verdeckung=0.6, weite=0.6)


@modell
def kreiselwipper_trommel():
    """Trommel des Kreiselwippers (dreht um die y-Achse, Ursprung = Achse): zwei Laufringe mit Zahnkranz, Längsträger,
    Gleisstück und Klemmbügel für den Hunt."""
    m = Modell("kreiselwipper_trommel")
    for sy in (-1, 1):
        y = sy * 0.95
        m.drehteil([(1.05, -0.12), (1.22, -0.12), (1.22, 0.12), (1.05, 0.12), (1.05, -0.12)], (0, y, 0), STAHL, 40, dreh=(90, 0, 0))
        for i in range(36):
            w = math.radians(i * 10)
            m.kasten((0.05, 0.08, 0.06), (math.cos(w) * 1.25, y + sy * 0.06, math.sin(w) * 1.25), STAHL_DUNKEL, 0.0,
                     dreh=(0, -i * 10, 0))
        for i in range(6):
            w = math.radians(i * 60 + 30)
            m.rohr([(0, y, 0), (math.cos(w) * 1.06, y, math.sin(w) * 1.06)], 0.04, GERUEST, 6)
    for w in (45, 135, 225, 315):
        r = math.radians(w)
        m.kasten((0.14, 2.2, 0.14), (math.cos(r) * 1.0, 0, math.sin(r) * 1.0), GERUEST, 0.01, dreh=(0, -w, 0))
    # Gleisstück unten, Klemmbügel oben
    m.kasten((1.1, 2.2, 0.1), (0, 0, -0.78), GERUEST, 0.01)
    for sx in (-1, 1):
        m.kasten((0.07, 2.2, 0.1), (sx * 0.45, 0, -0.68), STAHL, 0.006)
    m.kasten((1.3, 0.12, 0.1), (0, 0, 0.92), GERUEST, 0.01)
    for sx in (-1, 1):
        m.rohr([(sx * 0.6, 0, 0.92), (sx * 0.62, 0, 0.35)], 0.04, GERUEST, 6)
    m.fertig(verdeckung=0.4, boden=False, weite=0.5)


@modell
def signaltafel():
    """Schachtsignal an der Wand: Emailtafel mit den Signalen (Text setzt Godot), darüber die Signalglocke mit Hammer,
    daneben der Signalzug mit Griff. 1,2 m breit, Unterkante 1,1 m."""
    m = Modell("signaltafel")
    m.kasten((1.2, 0.03, 1.4), (0, -0.04, 1.8), EMAIL, 0.008)
    m.kasten((1.28, 0.025, 1.48), (0, -0.02, 1.8), GUSS, 0.006)
    for z in (2.32, 1.28):
        m.kasten((1.1, 0.01, 0.02), (0, -0.057, z), LACK_ROT, 0.0)
    for x, z in ((-0.6, 2.48), (0.6, 2.48), (-0.6, 1.12), (0.6, 1.12)):
        m.zylinder(0.015, 0.01, (x, -0.055, z), MESSING, 6, dreh=(90, 0, 0), fase=0.0)
    # Glocke mit Hammer
    m.kasten((0.08, 0.2, 0.08), (0, -0.1, 2.66), GUSS, 0.01)
    m.drehteil([(0.0, 0.0), (0.21, 0.0), (0.19, 0.04), (0.14, 0.14), (0.08, 0.2), (0.0, 0.21)], (0, -0.28, 2.5), MESSING, 24)
    m.rohr([(0.32, -0.16, 2.78), (0.24, -0.28, 2.62)], 0.012, STAHL_DUNKEL, 6)
    m.kugel(0.03, (0.23, -0.3, 2.6), STAHL_DUNKEL, 8)
    m.kasten((0.16, 0.12, 0.2), (0.38, -0.08, 2.8), GERUEST, 0.01)
    # Signalzug: Stange von oben, Griff unten
    m.rohr([(0.85, -0.12, 3.2), (0.85, -0.12, 1.5)], 0.01, STAHL, 6)
    m.kasten((0.2, 0.04, 0.04), (0.85, -0.12, 1.48), HOLZ_DUNKEL, 0.01)
    m.fertig(verdeckung=0.6, boden=False, wand=0.0, weite=0.3)


# --- Lohnhalle --------------------------------------------------------------------------------------------------------

@modell
def lohnschalter():
    """Ein Lohnschalter (2,4 m breit, 1,35 m tief, 3,3 m hoch, Rückseite an der Wand): Kassenkabine aus Eiche mit
    Schreibpult, Geldkassette und grüner Bankerlampe, davor die Brüstung, der Zahltisch aus Marmor mit Messingteller
    und darüber das Schalterfenster mit Rundbogen (die Scheibe setzt Godot, 1,3 × 1,15 m, Mitte 1,75 m, Ebene y = −0.88)."""
    m = Modell("lohnschalter")
    tief = 0.88
    # Kabine: Seitenwände, Decke, Rückwand
    for sx in (-1, 1):
        m.kasten((0.1, tief, 3.0), (sx * 1.15, -tief / 2, 0.0), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((2.4, tief, 0.08), (0, -tief / 2, 3.0), EICHE_DUNKEL, 0.01)
    m.kasten((2.2, 0.03, 3.0), (0, -0.02, 0.0), Stoff("farbe-kabine", (0.55, 0.5, 0.38), 0.85), 0.0, boden=True)
    m.kasten((2.2, 0.6, 0.05), (0, -0.32, 0.92), EICHE, 0.006)
    m.kasten((0.35, 0.25, 0.12), (-0.55, -0.3, 0.95), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((0.3, 0.22, 0.04), (0.2, -0.32, 0.95), PAPIER, 0.003, boden=True)
    m.kasten((0.32, 0.24, 0.012), (0.2, -0.32, 0.99), Stoff("farbe-ledger", (0.3, 0.1, 0.08), 0.6), 0.002, boden=True)
    m.zylinder(0.07, 0.02, (0.75, -0.2, 0.95), MESSING, 12)
    m.rohr([(0.75, -0.2, 0.97), (0.75, -0.2, 1.3)], 0.01, MESSING, 6)
    m.drehteil([(0.0, 0.0), (0.14, 0.0), (0.12, 0.08), (0.0, 0.1)], (0.75, -0.32, 1.28), BANKERLAMPE, 12, dreh=(0, 90, 0), bogen=180)
    for i in range(6):
        m.kasten((0.05, 0.22, 0.3), (-0.95 + i * 0.06, -0.12, 1.55), ORDNER[i % 4], 0.004, boden=True)
    m.kasten((0.5, 0.25, 0.03), (-0.8, -0.13, 1.52), EICHE, 0.004, boden=True)
    # Front: Brüstung mit Füllungen, Zahltisch, Fensterrahmen mit Bogen, Blende mit Schild
    m.kasten((2.4, 0.08, 1.05), (0, -tief, 0.0), EICHE, 0.008, boden=True)
    for sx in (-1, 1):
        m.kasten((0.95, 0.02, 0.7), (sx * 0.58, -tief - 0.045, 0.2), EICHE_DUNKEL, 0.006, boden=True)
    m.kasten((2.4, 0.12, 0.1), (0, -tief - 0.02, 0.0), EICHE_DUNKEL, 0.008, boden=True)
    m.kasten((2.5, 0.55, 0.06), (0, -tief - 0.17, 1.05), MARMOR, 0.008, boden=True)
    m.kasten((2.5, 0.04, 0.04), (0, -tief - 0.43, 1.07), MESSING, 0.004)
    m.drehteil([(0.0, 0.0), (0.22, 0.0), (0.2, 0.025), (0.0, 0.015)], (0, -tief - 0.2, 1.11), MESSING, 24)
    for sx in (-1, 1):
        m.kasten((0.5, 0.1, 1.75), (sx * 0.95, -tief, 1.11), EICHE, 0.008, boden=True)
        m.kasten((0.06, 0.14, 1.75), (sx * 0.7, -tief - 0.02, 1.11), EICHE_DUNKEL, 0.006, boden=True)
    # Rundbogen über dem Fenster (Halbkreis aus Segmenten), Füllung bis unter die Blende
    for i in range(12):
        w0 = math.pi * i / 12
        w1 = math.pi * (i + 1) / 12
        r = 0.65
        p0 = (math.cos(w0) * r, -tief, 2.3 + math.sin(w0) * 0.3)
        p1 = (math.cos(w1) * r, -tief, 2.3 + math.sin(w1) * 0.3)
        m.rohr([p0, p1], 0.035, EICHE_DUNKEL, 6)
    m.platte([(-0.7, 0), (0.7, 0), (0.7, 0.32), (0.45, 0.26), (0.2, 0.3), (0.0, 0.31), (-0.2, 0.3), (-0.45, 0.26), (-0.7, 0.32)],
             0.08, (0, -tief + 0.04, 2.36), EICHE, (90, 0, 0), 0.004)
    m.kasten((1.4, 0.1, 0.08), (0, -tief, 2.3), EICHE_DUNKEL, 0.006, boden=True)
    m.kasten((2.4, 0.12, 0.62), (0, -tief, 2.68), EICHE, 0.01, boden=True)
    m.kasten((2.56, 0.2, 0.1), (0, -tief - 0.03, 3.28), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((0.8, 0.015, 0.2), (0, -tief - 0.065, 2.98), MESSING, 0.004)
    # Sprechgitter und Zahlschlitz
    m.zylinder(0.07, 0.015, (0, -tief - 0.06, 1.78), MESSING, 16, dreh=(90, 0, 0), fase=0.0)
    m.kasten((0.5, 0.1, 0.03), (0, -tief, 1.15), SCHWARZ, 0.0)
    m.fertig(verdeckung=0.65, wand=0.0, weite=0.5)


@modell
def markenschrank():
    """Markenkontrolle der Lohnhalle: großer Eichenschrank (4,2 m breit, Rückseite an der Wand) mit zehn Reihen zu
    vierundzwanzig Haken und Nummernschildchen. Fast alle leer: Wer seine Marke nicht abgab, ist noch unten."""
    m = Modell("markenschrank")
    z = random.Random(1961)
    m.kasten((4.2, 0.32, 0.6), (0, -0.16, 0.0), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((4.3, 0.42, 0.06), (0, -0.2, 0.6), EICHE, 0.01, boden=True)
    m.kasten((4.2, 0.06, 2.3), (0, -0.04, 0.66), TAFEL, 0.006, boden=True)
    for sx in (-1, 1):
        m.kasten((0.12, 0.26, 2.42), (sx * 2.12, -0.13, 0.66), EICHE, 0.01, boden=True)
    m.kasten((4.36, 0.3, 0.16), (0, -0.15, 3.0), EICHE, 0.01, boden=True)
    m.kasten((4.5, 0.36, 0.06), (0, -0.18, 3.16), EICHE_DUNKEL, 0.008, boden=True)
    m.kasten((1.8, 0.02, 0.22), (0, -0.31, 3.08), MESSING, 0.006)
    for reihe in range(10):
        hz = 2.8 - reihe * 0.21
        m.kasten((4.0, 0.012, 0.03), (0, -0.072, hz + 0.05), MESSING, 0.0)
        for i in range(24):
            x = -1.9 + i * (3.8 / 23)
            m.kasten((0.06, 0.006, 0.03), (x, -0.075, hz + 0.1), PAPIER, 0.0)
            m.kasten((0.008, 0.04, 0.008), (x, -0.09, hz + 0.03), STAHL_DUNKEL, 0.0)
            if z.random() < 0.09:
                m.zylinder(0.03, 0.005, (x, -0.1, hz - 0.015), MESSING, 8, (90, z.uniform(-10, 10), 0), 0.0)
    # Schiebetüren aus Glas links und rechts (nur die Rahmen) und die Ablage
    for sx in (-1, 1):
        m.kasten((0.04, 0.05, 2.3), (sx * 1.05, -0.3, 0.66), EICHE_DUNKEL, 0.004, boden=True)
    m.kasten((4.0, 0.06, 0.03), (0, -0.32, 2.96), MESSING, 0.0)
    m.fertig(verdeckung=0.7, wand=0.0, weite=0.3)


@modell
def lichtgaden():
    """Hohes Fenster der Lohnhalle (Lichtgaden): dahinter kein Himmel, nur Leuchtfelder in kaltem Tageslicht. Gusseiserne
    Sprossen (vier mal drei Felder), Sohlbank aus Sandstein. 3,0 m breit, 2,2 m hoch, Ursprung unten an der Wand."""
    m = Modell("lichtgaden")
    m.kasten((2.9, 0.06, 2.1), (0, -0.03, 0.05), TAG, 0.0, boden=True)
    m.kasten((3.2, 0.32, 0.12), (0, -0.16, -0.04), Stoff("beton-sandstein", (0.55, 0.5, 0.4), 0.85), 0.01, boden=True)
    for i in range(5):
        x = -1.45 + i * 0.725
        m.kasten((0.07, 0.14, 2.1), (x, -0.1, 0.05), GUSS, 0.006, boden=True)
    for k in range(4):
        z = 0.05 + k * 0.7
        m.kasten((2.96, 0.14, 0.07), (0, -0.1, z), GUSS, 0.006)
    # Rundbogen oben als Abschluss
    for i in range(10):
        w0, w1 = math.pi * i / 10, math.pi * (i + 1) / 10
        m.rohr([(math.cos(w0) * 1.5, -0.1, 2.15 + math.sin(w0) * 0.35), (math.cos(w1) * 1.5, -0.1, 2.15 + math.sin(w1) * 0.35)], 0.05, GUSS, 6)
    m.fertig(verdeckung=0.4, boden=False, wand=0.0, weite=0.3)


@modell
def hallenbank():
    """Wartebank der Lohnhalle: gusseiserne Wangen mit Schnörkel, Sitz und Lehne aus Eichenlatten. 2,4 m lang, Blick −y."""
    m = Modell("hallenbank")
    for x in (-1.05, 0.0, 1.05):
        m.rohr([(x, 0.22, 0.0), (x, 0.18, 0.42), (x, 0.25, 0.9), (x, 0.32, 1.0)], 0.03, GUSS, 6, glatt=3)
        m.rohr([(x, -0.25, 0.0), (x, -0.22, 0.3), (x, -0.2, 0.43), (x, 0.18, 0.44)], 0.03, GUSS, 6, glatt=3)
        m.rohr([(x, -0.22, 0.43), (x, -0.28, 0.58), (x, -0.15, 0.62), (x, -0.12, 0.52)], 0.02, GUSS, 6, glatt=3)
    for i in range(5):
        m.kasten((2.4, 0.075, 0.03), (0, -0.2 + i * 0.09, 0.44), EICHE, 0.006)
    for i in range(3):
        m.kasten((2.4, 0.03, 0.08), (0, 0.22 + i * 0.03, 0.6 + i * 0.13), EICHE, 0.006, dreh=(-12, 0, 0))
    m.fertig(verdeckung=0.6, weite=0.4)


@modell
def hallenuhr():
    """Doppelseitige Hallenuhr wie auf dem Bahnsteig, hängt an einer Stange (Ursprung oben, 1,2 m Stange): Gehäuse
    aus Gusseisen, zwei hell leuchtende Zifferblätter (Blick −y und +y). Stehen geblieben um 6:12."""
    m = Modell("hallenuhr")
    m.zylinder(0.035, 1.2, (0, 0, -1.2), GUSS, 8, fase=0.0)
    m.zylinder(0.12, 0.08, (0, 0, -0.06), GUSS, 12)
    m.zylinder(0.46, 0.22, (0, 0.11, -1.68), GUSS, 32, dreh=(90, 0, 0))
    m.ring(0.46, 0.035, (0, 0.11, -1.68), GUSS, 32, 6, dreh=(90, 0, 0))
    m.ring(0.46, 0.035, (0, -0.11, -1.68), GUSS, 32, 6, dreh=(90, 0, 0))
    for sy in (-1, 1):
        y = sy * 0.112
        m.zylinder(0.43, 0.004, (0, y, -1.68), ZIFFER, 32, dreh=(90 * sy, 0, 0), fase=0.0)
        for i in range(12):
            w = math.radians(i * 30)
            lang = 0.08 if i % 3 == 0 else 0.045
            m.kasten((0.022 if i % 3 == 0 else 0.012, 0.004, lang), (math.sin(w) * 0.35, y + sy * 0.006, -1.68 + math.cos(w) * 0.35),
                     SCHWARZ, 0.0, dreh=(0, math.degrees(w), 0))
        # Stunde 6:12 (kurz, fast senkrecht nach unten), Minute auf 12 nach (Zeiger auf der 2,4)
        for winkel, lang, dick in ((186.0, 0.22, 0.03), (72.0, 0.33, 0.02)):
            w = math.radians(winkel)
            m.kasten((dick, 0.006, lang), (math.sin(w) * lang / 2 * sy, y + sy * 0.012, -1.68 + math.cos(w) * lang / 2), SCHWARZ, 0.0,
                     dreh=(0, math.degrees(w) * sy, 0))
        m.zylinder(0.025, 0.01, (0, y + sy * 0.01, -1.68), SCHWARZ, 10, dreh=(90 * sy, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.3, boden=False, weite=0.3)


# --- Wagenhalle -------------------------------------------------------------------------------------------------------

@modell
def drehscheibe():
    """Gleisdrehscheibe im Boden der Wagenhalle (Ursprung Mitte, bündig): Bordring, Bohlenbelag, Gleisstück quer, Mittelzapfen,
    zwei Drehbäume. 5,4 m Durchmesser, kaum höher als der Boden (läuft man drüber)."""
    m = Modell("drehscheibe")
    m.ring(2.68, 0.04, (0, 0, 0.0), GUSS, 48, 6)
    m.drehteil([(0.0, -0.02), (2.62, -0.02), (2.62, 0.015), (0.0, 0.015)], (0, 0, 0), Stoff("holz-bohle", (0.26, 0.2, 0.14), 0.85), 48)
    for i in range(-8, 9):
        m.kasten((0.02, 5.0 * math.sqrt(max(0.0, 1 - (i * 0.3 / 2.6) ** 2)), 0.006), (i * 0.3, 0, 0.016), SCHWARZ, 0.0)
    for sx in (-1, 1):
        m.kasten((0.07, 5.2, 0.03), (sx * 0.45, 0, 0.016), STAHL, 0.004)
    m.zylinder(0.3, 0.03, (0, 0, 0.0), GUSS, 16)
    for sy in (-1, 1):
        m.rohr([(1.6 * sy, 2.0 * sy, 0.02), (1.9 * sy, 2.4 * sy, 0.75), (2.2 * sy, 2.75 * sy, 0.95)], 0.035, STAHL_DUNKEL, 6, glatt=2)
    m.fertig(verdeckung=0.3, weite=0.5)


@modell
def brueckenkran():
    """Brückenkran der Wagenhalle (Ursprung Mitte der Brücke, Unterkante der Träger, Spannweite 21,6 m längs x): zwei
    Kastenträger mit Laufsteg, Kopfträger mit Rädern an den Enden, Katze mit Seiltrommel, Unterflasche mit Haken 3 m tiefer."""
    m = Modell("brueckenkran")
    spann = 21.6
    for sy in (-1, 1):
        m.kasten((spann - 0.6, 0.3, 0.75), (0, sy * 0.7, 0.0), LACK_GELB, 0.02, boden=True)
        _nieten(m, (-spann / 2 + 0.6, sy * 0.7 - 0.16 * sy, 0.65), (spann / 2 - 0.6, sy * 0.7 - 0.16 * sy, 0.65), 0.5)
    m.kasten((spann - 0.8, 1.1, 0.04), (0, 0, 0.75), GITTER, 0.004, boden=True)
    for sx in (-1, 1):
        m.kasten((0.7, 2.6, 0.6), (sx * (spann / 2 - 0.35), 0, 0.1), LACK_GELB, 0.02, boden=True)
        for sy in (-1, 1):
            m.zylinder(0.22, 0.14, (sx * (spann / 2 - 0.35) - 0.07, sy * 1.05, 0.35), STAHL_DUNKEL, 16, dreh=(0, 90, 0))
        m.kasten((0.6, 0.3, 0.06), (sx * (spann / 2 - 0.35), -1.32, 0.55), WARN, 0.004)
    # Katze
    kx = 3.2
    m.kasten((1.6, 1.8, 0.5), (kx, 0, 0.8), LACK_GELB, 0.03, boden=True)
    m.zylinder(0.32, 1.2, (kx - 0.6, 0, 1.55), STAHL_DUNKEL, 20, dreh=(0, 90, 0))
    m.kasten((0.5, 0.6, 0.5), (kx + 0.55, 0.4, 1.3), GERUEST, 0.02, boden=True)
    for sx in (-1, 1):
        m.rohr([(kx + sx * 0.15, 0, 0.8), (kx + sx * 0.15, 0, -2.9)], 0.012, STAHL_DUNKEL, 6)
    m.kasten((0.4, 0.3, 0.45), (kx, 0, -3.3), LACK_GELB, 0.02, boden=True)
    m.rohr([(kx, 0, -3.3), (kx, 0, -3.5), (kx + 0.12, 0, -3.62), (kx + 0.18, 0, -3.5)], 0.03, STAHL_DUNKEL, 8, glatt=2)
    m.fertig(verdeckung=0.4, boden=False, weite=1.0)


@modell
def radsatzbock():
    """Bock mit drei Radsätzen der Hunte (Achse, zwei Räder mit Spurkranz) auf Kanthölzern. 1,4 × 0,9 m."""
    m = Modell("radsatzbock")
    for sy in (-1, 1):
        m.kasten((1.5, 0.14, 0.14), (0, sy * 0.3, 0.0), HOLZ_KISTE, 0.01, boden=True)
    for i, (y, z) in enumerate(((-0.3, 0.32), (0.3, 0.32), (0.0, 0.66))):
        m.zylinder(0.035, 1.1, (-0.55, y, z), STAHL, 8, (0, 90, 0), 0.003)
        for sx in (-1, 1):
            x = sx * 0.45
            m.zylinder(0.18, 0.07, (x - 0.035, y, z), STAHL_DUNKEL, 20, (0, 90, 0))
            m.zylinder(0.2, 0.02, (x + sx * 0.035, y, z), ROST, 20, (0, 90 * sx, 0), 0.0)
    m.fertig(verdeckung=0.6, weite=0.4)


# --- Grubenwehr -------------------------------------------------------------------------------------------------------

def _kreislaufgeraet(m: Modell, x: float, y: float, z: float) -> None:
    """Ein Atemschutzgerät am Haken (Rückentrage mit Gehäuse, Flasche darunter, zwei Faltenschläuche zur Maske)."""
    m.kasten((0.36, 0.16, 0.56), (x, y - 0.08, z), GERAET, 0.03, boden=True)
    m.kasten((0.3, 0.02, 0.2), (x, y - 0.165, z + 0.32), EMAIL, 0.004, boden=True)
    m.zylinder(0.07, 0.42, (x - 0.21, y - 0.09, z + 0.05), SAUERSTOFF, 12, (0, 90, 0))
    for sx in (-1, 1):
        m.rohr([(x + sx * 0.12, y - 0.17, z + 0.5), (x + sx * 0.18, y - 0.3, z + 0.35), (x + sx * 0.06, y - 0.34, z + 0.1)],
               0.028, GUMMI, 8, glatt=3)
    m.kugel(0.09, (x, y - 0.36, z + 0.05), Stoff("gummi-maske", (0.12, 0.12, 0.11), 0.8), 10)
    m.zylinder(0.05, 0.03, (x, y - 0.44, z + 0.06), GLAS, 10, (90, 0, 0), 0.0)
    for sx in (-1, 1):
        m.kasten((0.04, 0.03, 0.62), (x + sx * 0.15, y - 0.17, z - 0.05), Stoff("stoff-gurt", (0.3, 0.26, 0.16), 1.0), 0.004, boden=True)


@modell
def geraeteregal():
    """Geräteregal der Grubenwehr (2,6 m breit, Rückseite an der Wand): vier Kreislaufgeräte an Haken, darüber die Helme
    mit Lampen auf einem Bord, darunter Stiefel. Rot lackierter Rahmen."""
    m = Modell("geraeteregal")
    for sx in (-1, 1):
        m.kasten((0.06, 0.45, 2.3), (sx * 1.27, -0.225, 0.0), WEHR, 0.008, boden=True)
    for z in (0.35, 1.92):
        m.kasten((2.6, 0.45, 0.04), (0, -0.225, z), WEHR, 0.006, boden=True)
    m.kasten((2.6, 0.04, 0.08), (0, -0.04, 1.6), WEHR, 0.006)
    for i in range(4):
        x = -0.93 + i * 0.62
        m.kasten((0.03, 0.06, 0.08), (x, -0.06, 1.58), STAHL, 0.004)
        _kreislaufgeraet(m, x, -0.04, 0.82)
        m.drehteil([(0.0, 0.0), (0.17, 0.0), (0.16, 0.07), (0.12, 0.15), (0.0, 0.18)], (x, -0.22, 1.96), EMAIL, 16)
        m.drehteil([(0.0, -0.01), (0.2, -0.01), (0.2, 0.01), (0.0, 0.01)], (x, -0.22, 1.97), EMAIL, 16)
        m.zylinder(0.035, 0.04, (x, -0.38, 2.04), STAHL_DUNKEL, 10, (90, 0, 0))
        for sx in (-1, 1):
            m.kasten((0.11, 0.26, 0.3), (x + sx * 0.07, -0.25, 0.39), SCHWARZ, 0.03, boden=True)
        m.kasten((0.2, 0.01, 0.06), (x, -0.45, 1.93), PAPIER, 0.0)
    m.fertig(verdeckung=0.6, wand=0.0, weite=0.35)


@modell
def pruefstand():
    """Prüfstand für die Geräte: Werktisch mit Messtafel (drei Manometer), Prüfkopf mit aufgesetzter Maske, Schläuche,
    Sauerstoff-Flasche am Tischbein. 1,8 × 0,8 m, Blick −y."""
    m = Modell("pruefstand")
    m.kasten((1.8, 0.8, 0.05), (0, 0, 0.88), STAHL, 0.006, boden=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.05, 0.05, 0.88), (sx * 0.85, sy * 0.35, 0.0), WEHR, 0.004, boden=True)
    m.kasten((1.7, 0.7, 0.03), (0, 0, 0.25), WEHR, 0.004, boden=True)
    m.kasten((1.4, 0.06, 0.7), (0, 0.33, 0.93), WARTE_DUNKEL, 0.01, boden=True)
    for i in range(3):
        _instrument(m, (-0.45 + i * 0.45, 0.3, 1.38), 0.11, rot=i == 1)
    m.kasten((0.18, 0.18, 0.3), (0.45, -0.05, 0.93), GERAET, 0.02, boden=True)
    m.kugel(0.13, (0.45, -0.05, 1.33), Stoff("farbe-pruefkopf", (0.6, 0.55, 0.45), 0.6), 14)
    m.kugel(0.09, (0.45, -0.15, 1.3), Stoff("gummi-maske", (0.12, 0.12, 0.11), 0.8), 10)
    m.rohr([(0.45, -0.22, 1.28), (0.2, -0.3, 1.05), (-0.2, 0.1, 0.96), (-0.45, 0.28, 1.2)], 0.025, GUMMI, 8, glatt=3)
    _kreislaufgeraet(m, -0.4, 0.2, 0.93)
    m.zylinder(0.1, 1.1, (0.95, 0.2, 0.0), SAUERSTOFF, 14)
    m.fertig(verdeckung=0.6, weite=0.4)


@modell
def einsatztafel():
    """Einsatztafel der Grubenwehr (2,4 × 1,5 m, an der Wand, Unterkante 0,9 m): Tafel im roten Rahmen mit vier Spalten
    für die Trupps, Namensschilder, Magnete und eine Lampe „EINSATZ“ oben. Die Schrift setzt Godot."""
    m = Modell("einsatztafel")
    m.kasten((2.4, 0.04, 1.5), (0, -0.03, 1.65), TAFEL, 0.006)
    m.kasten((2.52, 0.03, 1.62), (0, -0.015, 1.65), WEHR, 0.006)
    for i in range(1, 4):
        m.kasten((0.015, 0.006, 1.3), (-1.2 + i * 0.6, -0.052, 1.6), PAPIER, 0.0)
    for k in range(4):
        for i in range(4):
            if k == 0 or random.Random(k * 7 + i).random() < 0.5:
                m.kasten((0.44, 0.006, 0.12), (-0.9 + k * 0.6, -0.054, 2.05 - i * 0.25), PAPIER, 0.0)
                m.zylinder(0.02, 0.012, (-0.7 + k * 0.6, -0.056, 2.08 - i * 0.25), LACK_ROT, 8, (90, 0, 0), 0.0)
    m.kasten((0.6, 0.1, 0.16), (0, -0.07, 2.56), GUSS, 0.01)
    m.kasten((0.54, 0.02, 0.11), (0, -0.125, 2.56), LAMPE_ROT, 0.004)
    m.kasten((2.3, 0.12, 0.04), (0, -0.08, 0.92), WEHR, 0.004)
    m.fertig(verdeckung=0.5, boden=False, wand=0.0, weite=0.3)


# --- Markscheiderei und Archiv -----------------------------------------------------------------------------------------

@modell
def rollregal():
    """Rollregal (3,6 m lang längs x, 0,95 m tief, 2,3 m hoch, Ursprung Mitte unten): Fahrgestell auf zwei Bodenschienen,
    Stirnwand mit Handrad bei +x, sechs Böden voller Ordner auf beiden Seiten."""
    m = Modell("rollregal")
    z = random.Random(77)
    for sy in (-1, 1):
        m.kasten((3.8, 0.06, 0.03), (0, sy * 0.4, 0.0), STAHL, 0.004, boden=True)
    m.kasten((3.6, 0.9, 0.12), (0, 0, 0.03), WARTE_DUNKEL, 0.01, boden=True)
    for sx in (-1, 1):
        m.kasten((0.05, 0.95, 2.25), (sx * 1.8, 0, 0.05), WARTE, 0.008, boden=True)
    m.kasten((0.04, 0.9, 2.2), (0, 0, 0.1), WARTE_DUNKEL, 0.004, boden=True)
    for k in range(6):
        hz = 0.18 + k * 0.36
        m.kasten((3.55, 0.9, 0.025), (0, 0, hz), WARTE, 0.004, boden=True)
        for sy in (-1, 1):
            x = -1.72
            while x < 1.7:
                b = z.uniform(0.055, 0.08)
                if z.random() > 0.1:
                    # ohne Fase: zwölf Regale stehen im Raum, jede Ecke zählt (MultiMesh, rund 600 Ordner je Regal)
                    m.kasten((b - 0.006, 0.3, 0.3), (x + b / 2, sy * 0.22, hz + 0.025), ORDNER[z.randrange(4)], 0.0, boden=True)
                    if z.random() < 0.35:
                        m.kasten((0.02, 0.005, 0.05), (x + b / 2, sy * 0.375, hz + 0.21), PAPIER, 0.0)
                x += b
    # Stirnwand mit Handrad und Schild
    m.kasten((0.06, 0.97, 2.3), (1.85, 0, 0.0), WARTE, 0.01, boden=True)
    m.kasten((0.01, 0.3, 0.14), (1.885, 0, 1.6), PAPIER, 0.0)
    m.zylinder(0.05, 0.1, (1.88, 0, 1.15), STAHL_DUNKEL, 10, (0, 90, 0))
    m.ring(0.26, 0.022, (1.98, 0, 1.15), STAHL, 24, 6, dreh=(0, 90, 0))
    for i in range(3):
        w = math.radians(i * 120)
        m.rohr([(1.98, 0, 1.15), (1.98, math.cos(w) * 0.25, 1.15 + math.sin(w) * 0.25)], 0.014, STAHL, 6)
    m.zylinder(0.025, 0.12, (1.98, 0.25, 1.15), BAKELIT, 8, (0, 90, 0))
    m.fertig(verdeckung=0.6, weite=0.4)


@modell
def planschrank():
    """Planschrank der Markscheiderei: flacher Stahlschrank (1,5 × 1,0 × 0,95 m) mit zehn Planschubladen, oben ein
    aufgeschlagener Grubenriss und eine Rolle. Blick −y."""
    m = Modell("planschrank")
    m.kasten((1.5, 1.0, 0.9), (0, 0, 0.05), WARTE, 0.01, boden=True)
    m.kasten((1.46, 0.96, 0.05), (0, 0, 0.0), SCHWARZ, 0.004, boden=True)
    for i in range(10):
        z = 0.12 + i * 0.08
        m.kasten((1.44, 0.01, 0.002), (0, -0.505, z + 0.035), WARTE_DUNKEL, 0.0)
        m.kasten((0.3, 0.03, 0.02), (0, -0.52, z), STAHL, 0.004)
        m.kasten((0.08, 0.006, 0.03), (-0.4, -0.505, z), PAPIER, 0.0)
    m.kasten((1.3, 0.85, 0.004), (0.05, 0, 0.952), PAPIER, 0.0, dreh=(0, 0, 4))
    for i in range(7):
        m.kasten((0.9, 0.006, 0.0025), (0.0, -0.3 + i * 0.1, 0.956), LACK_BLAU if i % 2 else LACK_ROT, 0.0, dreh=(0, 0, 4 + i * 7))
    m.zylinder(0.05, 1.1, (-0.55, 0.35, 1.0), PAPIER, 12, (0, 90, 0))
    m.fertig(verdeckung=0.6, weite=0.4)


@modell
def leuchttisch():
    """Leuchttisch für die Grubenrisse: geneigte, von unten leuchtende Milchglasplatte (2,0 × 1,2 m) in Stahlrahmen,
    darauf ein halber Riss, Lineal und Reißschiene. Blick −y."""
    m = Modell("leuchttisch")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.05, 0.05, 0.9 + (0.1 if sy > 0 else 0.0)), (sx * 0.95, sy * 0.55, 0.0), WARTE_DUNKEL, 0.004, boden=True)
    m.kasten((2.0, 1.2, 0.12), (0, 0, 0.92), WARTE, 0.01, dreh=(-8, 0, 0))
    m.kasten((1.85, 1.05, 0.02), (0, 0, 0.99), TISCHLICHT, 0.0, dreh=(-8, 0, 0))
    m.kasten((1.1, 0.8, 0.004), (-0.3, 0.05, 1.005), Stoff("farbe-transparent", (0.85, 0.83, 0.74), 0.6), 0.0, dreh=(-8, 0, 0))
    for i in range(9):
        m.kasten((0.6 + (i % 3) * 0.1, 0.004, 0.004), (-0.3 + (i % 3) * 0.05, -0.25 + i * 0.07, 1.01 + i * 0.0098), LACK_BLAU, 0.0,
                 dreh=(-8, 0, i * 13))
    m.kasten((1.9, 0.04, 0.02), (0, -0.4, 0.97), HOLZ, 0.002, dreh=(-8, 0, 0))
    m.kasten((0.4, 0.04, 0.006), (0.5, -0.1, 1.03), CHROM, 0.0, dreh=(-8, 0, 30))
    m.fertig(verdeckung=0.5, weite=0.4)


@modell
def theodolit():
    """Theodolit auf hölzernem Dreibein: Messinggehäuse mit Fernrohr und Libelle. 1,55 m hoch."""
    m = Modell("theodolit")
    for i in range(3):
        w = math.radians(i * 120 + 30)
        m.rohr([(math.cos(w) * 0.5, math.sin(w) * 0.5, 0.0), (math.cos(w) * 0.06, math.sin(w) * 0.06, 1.3)], 0.022, HOLZ, 6)
        m.kasten((0.03, 0.03, 0.06), (math.cos(w) * 0.5, math.sin(w) * 0.5, 0.0), STAHL, 0.002, boden=True)
    m.zylinder(0.1, 0.04, (0, 0, 1.3), MESSING, 16)
    m.zylinder(0.06, 0.16, (0, 0, 1.34), MESSING, 16)
    for sx in (-1, 1):
        m.kasten((0.03, 0.06, 0.12), (sx * 0.06, 0, 1.5), MESSING, 0.004, boden=True)
    m.zylinder(0.035, 0.32, (0, 0.16, 1.58), SCHWARZ, 12, (90, 0, 0))
    m.zylinder(0.045, 0.04, (0, -0.16, 1.58), MESSING, 12, (90, 0, 0))
    m.zylinder(0.012, 0.08, (-0.04, 0, 1.52), GLAS, 8, (0, 90, 0), 0.0)
    m.fertig(verdeckung=0.4, weite=0.3)


@modell
def aktenvernichter():
    """Aktenvernichter mit vollem Sack, daneben ausgeschüttete Streifen und ein halber Stapel, der nicht mehr hineinpasste.
    0,6 × 0,45 m, 1,0 m hoch. Blick −y."""
    m = Modell("aktenvernichter")
    z = random.Random(5)
    m.kasten((0.5, 0.4, 0.62), (0, 0, 0.0), WARTE, 0.02, boden=True)
    m.kasten((0.54, 0.44, 0.3), (0, 0, 0.62), WARTE_DUNKEL, 0.02, boden=True)
    m.kasten((0.36, 0.03, 0.008), (0, 0, 0.92), SCHWARZ, 0.0)
    m.zylinder(0.02, 0.01, (0.18, -0.15, 0.92), LAMPE_GRUEN, 8)
    m.kasten((0.3, 0.03, 0.2), (0, 0.02, 0.92), PAPIER, 0.0, boden=True, dreh=(-10, 0, 0))
    for i in range(70):
        x, y = z.uniform(-0.6, 0.7), z.uniform(-0.7, 0.2)
        if abs(x) < 0.28 and abs(y) < 0.24:
            continue
        m.kasten((0.004, z.uniform(0.1, 0.3), 0.002), (x, y, 0.002 + z.uniform(0, 0.03)), PAPIER, 0.0, dreh=(z.uniform(-20, 20), 0, z.uniform(0, 180)))
    for i in range(14):
        m.kasten((0.21, 0.3, 0.004), (0.5 + z.uniform(-0.03, 0.03), 0.05 + z.uniform(-0.03, 0.03), 0.002 + i * 0.006), PAPIER, 0.0,
                 dreh=(0, 0, z.uniform(-12, 12)))
    m.fertig(verdeckung=0.5, weite=0.3)


@modell
def glaswand():
    """Ein Feld einer Bürotrennwand (2,4 m breit, 2,9 m hoch, 0,12 m dick, Ursprung Mitte unten, beidseitig): Brüstung
    aus Eiche bis 1,0 m, Pfosten, Kämpfer auf 2,4 m und Oberlicht-Füllung. Die Scheibe (2,24 × 1,36 m, Mitte 1,72 m)
    setzt Godot. Kollision nur für die Brüstung."""
    m = Modell("glaswand")
    m.kasten((2.4, 0.12, 1.0), (0, 0, 0.0), EICHE, 0.008, boden=True)
    for sy in (-1, 1):
        m.kasten((2.0, 0.02, 0.62), (0, sy * 0.065, 0.2), EICHE_DUNKEL, 0.006, boden=True)
    m.kasten((2.46, 0.16, 0.05), (0, 0, 1.0), EICHE_DUNKEL, 0.008, boden=True)
    for sx in (-1, 1):
        m.kasten((0.08, 0.12, 2.9), (sx * 1.18, 0, 0.0), EICHE_DUNKEL, 0.008, boden=True)
    m.kasten((2.4, 0.12, 0.08), (0, 0, 2.4), EICHE_DUNKEL, 0.008, boden=True)
    m.kasten((2.3, 0.08, 0.42), (0, 0, 2.48), Stoff("farbe-milchglas", (0.82, 0.84, 0.8), 0.5), 0.004, boden=True)
    m.kasten((2.4, 0.14, 0.06), (0, 0, 2.9), EICHE_DUNKEL, 0.008, boden=True)
    for sy in (-1, 1):
        m.kasten((2.3, 0.02, 0.025), (0, sy * 0.05, 1.05), EICHE_DUNKEL, 0.004)
        m.kasten((2.3, 0.02, 0.025), (0, sy * 0.05, 2.38), EICHE_DUNKEL, 0.004)
    m.fertig(verdeckung=0.4, weite=0.4)


# --- Grubenwarte -------------------------------------------------------------------------------------------------------

@modell
def grubenbild():
    """Das Grubenbild der Warte (11 × 3,3 m, an der Wand, Unterkante 1,1 m): Blindschaltbild der drei Sohlen als
    aufgesetzte Bahnen, Schacht in der Mitte, der Ring der Kristallgrube mit dem Krater unten. Grüne Lampen oben und in
    der Mitte, auf der dritten Sohle fast nur noch rote. Rahmen aus Teak, Lüftungsgitter darunter."""
    m = Modell("grubenbild")
    b, h, z0 = 11.0, 3.3, 1.1
    zm = z0 + h / 2
    m.kasten((b, 0.08, h), (0, -0.05, zm), WARTE, 0.006)
    m.kasten((b + 0.24, 0.06, h + 0.24), (0, -0.02, zm), TEAK, 0.01)
    m.kasten((b + 0.4, 0.3, 0.08), (0, -0.15, z0 + h + 0.16), TEAK, 0.01)
    m.kasten((b, 0.03, 1.0), (0, -0.04, 0.5), Stoff("farbe-gitter", (0.2, 0.2, 0.2), 0.7), 0.0)
    bahn = Stoff("lack-bahn", (0.12, 0.13, 0.13), 0.6, 0.3)
    gelb = Stoff("lack-bahn-gelb", (0.75, 0.6, 0.15), 0.5, 0.2)
    vorn = -0.1
    # drei Sohlen als waagrechte Bänder, Schacht senkrecht
    sohlen = (z0 + 2.75, z0 + 1.75, z0 + 0.65)
    for i, zz in enumerate(sohlen):
        m.kasten((8.6 if i < 2 else 9.6, 0.02, 0.05), (0, vorn, zz), bahn, 0.0)
    m.kasten((0.16, 0.02, 2.4), (0, vorn, z0 + 1.65), gelb, 0.0)
    # Zeche (Mitte): Räume als Rechtecke um den Schacht
    for x, w in ((-3.2, 1.6), (-1.4, 1.2), (1.4, 1.2), (3.2, 1.6)):
        for dz in (0.0, 0.35):
            m.kasten((w, 0.02, 0.03), (x, vorn, sohlen[1] - 0.15 + dz), bahn, 0.0)
        for sx in (-1, 1):
            m.kasten((0.03, 0.02, 0.38), (x + sx * w / 2, vorn, sohlen[1] + 0.02), bahn, 0.0)
    # Chefetage: drei Räume oben
    for x in (-2.4, 2.4):
        m.kasten((2.0, 0.02, 0.03), (x, vorn, sohlen[0] + 0.25), bahn, 0.0)
    # Kristallgrube: Ring (gerundetes Rechteck), Krater als Kreis, Stationen als Kästen
    for zz in (sohlen[2] + 0.35, sohlen[2] - 0.45):
        m.kasten((7.0, 0.02, 0.04), (0, vorn, zz), bahn, 0.0)
    for sx in (-1, 1):
        m.kasten((0.04, 0.02, 0.8), (sx * 3.5, vorn, sohlen[2] - 0.05), bahn, 0.0)
    m.ring(0.32, 0.02, (0, vorn, sohlen[2] - 0.05), Stoff("lack-krater", (0.2, 0.45, 0.55), 0.5, 0.2), 24, 4, dreh=(90, 0, 0))
    for x in (-3.5, -2.0, 2.0, 3.5, -1.0, 1.0):
        for zz in (sohlen[2] + 0.35, sohlen[2] - 0.45):
            m.kasten((0.36, 0.025, 0.2), (x, vorn - 0.005, zz), WARTE_DUNKEL, 0.004)
    # Lampen: oben und Mitte grün, unten rot (eine einzelne grüne im Krater)
    z = random.Random(9)
    for i, zz in enumerate(sohlen):
        for k in range(12 if i < 2 else 14):
            x = -4.2 + k * (8.4 / 11 if i < 2 else 9.0 / 13)
            if i == 2 and abs(x) < 0.5:
                continue
            rot = i == 2 and z.random() < 0.85
            m.zylinder(0.04, 0.03, (x, vorn - 0.01, zz + 0.12), LAMPE_ROT if rot else LAMPE_GRUEN, 10, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.05, 0.03, (0, vorn - 0.01, sohlen[2] - 0.05), LAMPE_GRUEN, 10, dreh=(90, 0, 0), fase=0.0)
    # Messfelder rechts und links: Rundinstrumente
    for sx in (-1, 1):
        for k in range(3):
            _instrument(m, (sx * 5.0, -0.1, z0 + 0.6 + k * 0.95), 0.16, rot=k == 2)
    m.fertig(verdeckung=0.5, boden=False, wand=0.0, weite=0.4)


@modell
def steuerpult():
    """Ein Feld des Steuerpults der Grubenwarte (2,0 m breit, 0,95 m tief, Blick −y = Bediener): Unterbau mit Kniefreiheit,
    schräges Tastenfeld mit Drehknöpfen, Kippschaltern, Leuchttasten und drei Anzeigen, Telefon, Aschenbecher."""
    m = Modell("steuerpult")
    z = random.Random(3)
    m.kasten((2.0, 0.55, 0.72), (0, 0.2, 0.0), WARTE, 0.02, boden=True)
    m.kasten((1.96, 0.06, 0.5), (0, -0.09, 0.22), WARTE_DUNKEL, 0.01, boden=True)
    m.kasten((2.04, 0.95, 0.05), (0, 0.0, 0.72), TEAK, 0.01, boden=True)
    m.platte([(-1.0, 0.0), (1.0, 0.0), (1.0, 0.5), (-1.0, 0.5)], 0.04, (0, 0.0, 0.77), WARTE, (32, 0, 0), 0.004)
    m.kasten((2.0, 0.3, 0.36), (0, 0.32, 0.77), WARTE, 0.01, boden=True)
    for k in range(3):
        _instrument(m, (-0.6 + k * 0.6, 0.165, 1.0), 0.08, rot=k == 1)
    for r in range(3):
        for i in range(12):
            x = -0.88 + i * 0.16
            y = -0.02 + r * 0.12
            zz = 0.8 + r * 0.12 * math.tan(math.radians(32)) + 0.025
            wahl = z.random()
            if wahl < 0.35:
                m.zylinder(0.022, 0.03, (x, y, zz), BAKELIT, 10, dreh=(32, 0, 0))
            elif wahl < 0.6:
                m.kasten((0.012, 0.012, 0.04), (x, y, zz), CHROM, 0.0, dreh=(32 + z.choice((-25, 25)), 0, 0))
            elif wahl < 0.8:
                m.kasten((0.04, 0.04, 0.015), (x, y, zz), z.choice((LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT)), 0.002, dreh=(32, 0, 0))
    # Telefon und Aschenbecher
    m.kasten((0.22, 0.2, 0.09), (0.78, -0.3, 0.77), BAKELIT, 0.02, boden=True)
    m.rohr([(0.69, -0.3, 0.9), (0.72, -0.3, 0.93), (0.84, -0.3, 0.93), (0.87, -0.3, 0.9)], 0.025, BAKELIT, 8, glatt=2)
    m.zylinder(0.06, 0.02, (-0.75, -0.35, 0.77), GLAS, 12)
    m.fertig(verdeckung=0.6, weite=0.4)


@modell
def linienschreiber():
    """Schrank mit drei Linienschreibern (0,8 × 0,5 × 2,1 m, an der Wand): hinter Glas laufende Papierbahnen mit
    roten und blauen Kurven, darunter Knöpfe, oben eine Lampe."""
    m = Modell("linienschreiber")
    m.kasten((0.8, 0.5, 2.1), (0, -0.25, 0.0), WARTE, 0.02, boden=True)
    m.kasten((0.82, 0.52, 0.08), (0, -0.25, 0.0), WARTE_DUNKEL, 0.01, boden=True)
    z = random.Random(12)
    for i in range(3):
        zz = 0.55 + i * 0.5
        m.kasten((0.62, 0.02, 0.36), (0, -0.505, zz + 0.18), WARTE_DUNKEL, 0.006, boden=True)
        m.kasten((0.54, 0.01, 0.3), (0, -0.512, zz + 0.21), PAPIER, 0.0, boden=True)
        for k in range(14):
            m.kasten((0.04, 0.004, 0.006), (-0.25 + k * 0.038, -0.519, zz + 0.33 + math.sin(k * 0.9 + i) * 0.06 + z.uniform(-0.01, 0.01)),
                     LACK_ROT, 0.0, dreh=(0, z.uniform(-30, 30), 0))
            m.kasten((0.04, 0.004, 0.006), (-0.25 + k * 0.038, -0.519, zz + 0.27 + math.cos(k * 0.6) * 0.04), LACK_BLAU, 0.0)
        m.kasten((0.6, 0.012, 0.34), (0, -0.52, zz + 0.19), GLAS, 0.0, boden=True)
    for i in range(4):
        m.zylinder(0.025, 0.03, (-0.27 + i * 0.18, -0.5, 0.35), BAKELIT, 10, dreh=(90, 0, 0))
    m.zylinder(0.04, 0.04, (0.3, -0.5, 2.0), LAMPE_GELB, 10, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.6, wand=0.0, weite=0.3)


@modell
def schachtverschluss():
    """Der Hebel für den Schachtverschluss: Sockel aus Gusseisen mit Kulisse, roter Hebel (unten = zu), offenes
    Schutzgitter, an einem Draht die aufgerissene Plombe. 1,0 × 0,8 m, Hebel bis 1,7 m. Blick −y."""
    m = Modell("schachtverschluss")
    m.kasten((0.9, 0.7, 0.12), (0, 0, 0.0), GUSS, 0.02, boden=True)
    m.kasten((0.5, 0.4, 0.95), (0, 0, 0.12), GUSS, 0.03, boden=True)
    m.kasten((0.12, 0.3, 0.02), (0, 0, 1.07), SCHWARZ, 0.0)
    m.kasten((0.06, 0.06, 0.4), (0, -0.05, 1.07), STAHL, 0.006, dreh=(48, 0, 0))
    m.rohr([(0, -0.05, 1.07), (0, -0.55, 1.5)], 0.03, LACK_ROT, 8)
    m.zylinder(0.045, 0.16, (0, -0.58, 1.52), LACK_ROT, 10, dreh=(0, 90, 0))
    m.kasten((0.3, 0.02, 0.15), (0, -0.21, 0.9), EMAIL, 0.004)
    m.kasten((0.32, 0.015, 0.17), (0, -0.2, 0.9), LACK_ROT, 0.004)
    # Schutzgitter, aufgeklappt nach rechts
    for z_ in (0.15, 1.75):
        m.rohr([(0.3, 0.25, z_), (0.75, -0.25, z_)], 0.012, STAHL_DUNKEL, 6)
    for i in range(6):
        u = i / 5
        m.rohr([(0.3 + 0.45 * u, 0.25 - 0.5 * u, 0.15), (0.3 + 0.45 * u, 0.25 - 0.5 * u, 1.75)], 0.008, STAHL_DUNKEL, 4)
    for sx in (-1, 1):
        m.rohr([(sx * 0.3, 0.25, 1.07), (sx * 0.3, 0.25, 1.75)], 0.015, STAHL_DUNKEL, 6)
    m.rohr([(-0.3, 0.25, 1.75), (0.3, 0.25, 1.75)], 0.015, STAHL_DUNKEL, 6)
    # Plombe am Draht
    m.rohr([(-0.2, -0.2, 1.07), (-0.25, -0.24, 0.85), (-0.22, -0.26, 0.72)], 0.003, STAHL, 4, glatt=2)
    m.zylinder(0.025, 0.012, (-0.22, -0.26, 0.69), Stoff("farbe-plombe", (0.42, 0.42, 0.44), 0.4), 10, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.5, weite=0.4)


# --- Fernmeldezentrale --------------------------------------------------------------------------------------------------

@modell
def klappenschrank():
    """Klappenschrank (Handvermittlung, 1,6 m breit, 0,8 m tief, 1,95 m hoch, Blick −y = Vermittlerin): Tischplatte mit
    Abfrageschlüsseln und Schnurpaaren, darüber das Klinkenfeld mit Fallklappen und Lampen, hängende Stöpselschnüre."""
    m = Modell("klappenschrank")
    z = random.Random(31)
    m.kasten((1.6, 0.8, 0.74), (0, 0, 0.0), TEAK, 0.02, boden=True)
    m.kasten((1.5, 0.06, 0.55), (0, -0.37, 0.12), EICHE_DUNKEL, 0.01, boden=True)
    m.kasten((1.64, 0.5, 0.04), (0, -0.15, 0.74), TEAK, 0.01, boden=True)
    m.kasten((1.6, 0.3, 1.2), (0, 0.25, 0.74), TEAK, 0.02, boden=True)
    m.kasten((1.4, 0.02, 1.0), (0, 0.09, 0.84), BAKELIT, 0.004, boden=True)
    for r in range(10):
        for i in range(14):
            x = -0.62 + i * 0.095
            zz = 0.9 + r * 0.095
            m.zylinder(0.012, 0.01, (x, 0.078, zz), MESSING, 6, dreh=(90, 0, 0), fase=0.0)
            if r % 3 == 2:
                m.kasten((0.06, 0.012, 0.03), (x, 0.07, zz + 0.04), MESSING if z.random() < 0.8 else LACK_GELB, 0.0)
    for i in range(14):
        m.zylinder(0.008, 0.01, (-0.62 + i * 0.095, 0.078, 1.88), LAMPE_GELB if z.random() < 0.2 else SCHWARZ, 6, dreh=(90, 0, 0), fase=0.0)
    m.kasten((1.66, 0.36, 0.06), (0, 0.25, 1.94), EICHE_DUNKEL, 0.01, boden=True)
    # Schlüssel und Stöpsel auf dem Tisch, Schnüre
    for i in range(10):
        x = -0.6 + i * 0.13
        m.kasten((0.02, 0.04, 0.05), (x, -0.25, 0.78), BAKELIT, 0.004, boden=True)
        m.zylinder(0.012, 0.08, (x, -0.08, 0.78), BAKELIT, 8)
        if z.random() < 0.4:
            ziel = (-0.62 + z.randrange(14) * 0.095, 0.07, 0.9 + z.randrange(10) * 0.095)
            m.rohr([(x, -0.08, 0.86), (x, -0.15, 0.6), (ziel[0], -0.05, 0.55), ziel], 0.006, KABEL[i % 4], 5, glatt=3)
    # Hörer mit Sprechtrichter und Stuhl-Fußraste
    m.rohr([(0.55, -0.45, 0.78), (0.6, -0.4, 0.82), (0.72, -0.4, 0.82)], 0.02, BAKELIT, 8)
    m.kasten((1.4, 0.05, 0.05), (0, -0.38, 0.12), STAHL, 0.004)
    m.fertig(verdeckung=0.6, weite=0.4)


@modell
def fernschreiber():
    """Fernschreiber auf Stahlständer (0,7 × 0,6 m): grau-grüne Haube, Tastatur, Walze mit Papierrolle, ein Streifen
    hängt bis zum Boden. 1,15 m hoch. Blick −y."""
    m = Modell("fernschreiber")
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.04, 0.04, 0.7), (sx * 0.3, sy * 0.25, 0.0), STAHL_DUNKEL, 0.004, boden=True)
    m.kasten((0.66, 0.56, 0.03), (0, 0, 0.7), STAHL_DUNKEL, 0.004, boden=True)
    m.kasten((0.58, 0.5, 0.25), (0, 0.02, 0.73), WARTE, 0.04, boden=True)
    m.platte([(-0.28, 0.0), (0.28, 0.0), (0.28, 0.16), (-0.28, 0.16)], 0.04, (0, -0.25, 0.73), WARTE, (15, 0, 0), 0.004)
    for r in range(4):
        for i in range(10):
            m.kasten((0.03, 0.03, 0.015), (-0.22 + i * 0.048, -0.22 + r * 0.035, 0.785 + r * 0.01), BAKELIT, 0.003)
    m.zylinder(0.04, 0.5, (-0.25, 0.12, 1.0), GUMMI, 12, (0, 90, 0))
    m.zylinder(0.06, 0.24, (-0.12, 0.2, 1.06), PAPIER, 16, (0, 90, 0))
    m.rohr([(0, 0.08, 1.0), (0, -0.05, 1.12), (0, -0.25, 1.05), (0, -0.32, 0.8), (0.05, -0.36, 0.3), (0.12, -0.45, 0.0)],
           0.004, PAPIER, 4, glatt=3)
    m.kasten((0.2, 0.004, 0.9), (0.06, -0.36, 0.45), PAPIER, 0.0, dreh=(-8, 0, 4))
    m.fertig(verdeckung=0.6, weite=0.4)


@modell
def hauptverteiler():
    """Hauptverteiler der Fernmeldezentrale (3,0 m breit, 0,45 m tief, 2,6 m hoch, an der Wand): Stahlgestell mit
    senkrechten Trennleisten, Reihen von Lötleisten und Bündeln bunter Drähte, die oben in die Kabelpritsche laufen."""
    m = Modell("hauptverteiler")
    z = random.Random(44)
    for i in range(7):
        x = -1.5 + i * 0.5
        m.kasten((0.05, 0.4, 2.6), (x, -0.2, 0.0), WARTE_DUNKEL, 0.004, boden=True)
    m.kasten((3.1, 0.45, 0.08), (0, -0.22, 2.6), WARTE_DUNKEL, 0.006, boden=True)
    m.kasten((3.0, 0.3, 0.05), (0, -0.15, 2.72), GITTER, 0.004, boden=True)
    for k in range(6):
        for i in range(6):
            x = -1.25 + i * 0.5
            for r in range(5):
                zz = 0.35 + k * 0.38 + r * 0.06
                m.kasten((0.38, 0.03, 0.035), (x, -0.36, zz), Stoff("farbe-loetleiste", (0.85, 0.82, 0.72), 0.5), 0.002)
    for i in range(36):
        x = -1.4 + z.random() * 2.8
        zz = 0.4 + z.random() * 2.0
        m.rohr([(x, -0.38, zz), (x + z.uniform(-0.1, 0.1), -0.43, zz + 0.2), (x + z.uniform(-0.2, 0.2), -0.42, 2.4),
                (x + z.uniform(-0.3, 0.3), -0.2, 2.74)], 0.008, KABEL[i % 4], 4, glatt=2)
    m.fertig(verdeckung=0.6, wand=0.0, weite=0.35)


# --- Wetterwarte ------------------------------------------------------------------------------------------------------

@modell
def hauptluefter():
    """Hauptgrubenlüfter (Gehäuse, Ursprung Mitte unten, Achse längs y, Ansaugseite −y zum Raum): Betonsockel, Mantelring
    aus genietetem Stahl (5,6 m außen), Leitschaufeln, Motor in der Nabe mit vier Streben, Diffusor nach hinten (+y).
    Die Achse liegt auf 3,1 m; den Läufer (hauptluefter_rotor) setzt Godot davor."""
    m = Modell("hauptluefter")
    za = 3.1
    m.kasten((5.4, 3.2, 0.5), (0, 0.6, 0.0), Stoff("beton-sockel", (0.36, 0.36, 0.34), 0.9), 0.04, boden=True)
    m.kasten((5.5, 0.12, 0.1), (0, -1.02, 0.5), WARN, 0.004)
    m.drehteil([(2.55, -0.9), (2.8, -0.9), (2.8, 1.4), (2.55, 1.4), (2.55, -0.9)], (0, 0, za), NIET, 48, dreh=(90, 0, 0))
    m.ring(2.8, 0.07, (0, 0.9, za), STAHL_DUNKEL, 48, 6, dreh=(90, 0, 0))
    m.ring(2.8, 0.07, (0, -1.4, za), STAHL_DUNKEL, 48, 6, dreh=(90, 0, 0))
    for i in range(24):
        w = math.radians(i * 15)
        m.kasten((0.05, 2.2, 0.05), (math.cos(w) * 2.83, -0.25, za + math.sin(w) * 2.83), NIET, 0.0, dreh=(0, -i * 15, 0))
    # Motor in der Nabe, Streben
    m.zylinder(0.75, 1.6, (0, 1.3, za), GERUEST, 32, dreh=(90, 0, 0))
    m.drehteil([(0.0, 0.0), (0.75, 0.0), (0.6, 0.4), (0.0, 0.5)], (0, 1.3, za), GERUEST, 24, dreh=(-90, 0, 0))
    for i in range(4):
        w = math.radians(45 + i * 90)
        m.kasten((0.14, 0.3, 1.85), (math.cos(w) * 1.65, 0.6, za + math.sin(w) * 1.65), GERUEST, 0.01, dreh=(0, -(45 + i * 90) + 90, 0))
    # Leitschaufeln hinter dem Läufer
    for i in range(12):
        w = math.radians(i * 30)
        m.kasten((0.04, 0.3, 1.75), (math.cos(w) * 1.65, 0.2, za + math.sin(w) * 1.65), STAHL, 0.004, dreh=(25, -i * 30 + 90, 0))
    # Diffusor nach hinten zur Wand
    m.drehteil([(2.8, 1.4), (3.0, 2.0), (2.85, 2.0), (2.65, 1.4)], (0, 0, za), NIET, 48, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.5, weite=1.2)


@modell
def hauptluefter_rotor():
    """Läufer des Hauptlüfters (Ursprung = Nabe, dreht um y): Nabe mit Haube und acht verwundenen Schaufeln bis 2,45 m."""
    m = Modell("hauptluefter_rotor")
    m.drehteil([(0.0, -0.55), (0.3, -0.5), (0.5, -0.3), (0.55, 0.0), (0.55, 0.25), (0.0, 0.25)], (0, 0, 0), GERUEST, 24, dreh=(90, 0, 0))
    for i in range(8):
        w = math.radians(i * 45)
        for k in range(4):
            r = 0.75 + k * 0.45
            anstellung = 38 - k * 7   # innen steiler angestellt als außen: verwundene Schaufel
            m.kasten((0.47, 0.04, 0.46 - k * 0.05), (math.cos(w) * r, -0.05, math.sin(w) * r), STAHL, 0.006,
                     dreh=(0, -math.degrees(w), anstellung))
    m.fertig(verdeckung=0.3, boden=False, weite=0.6)


@modell
def wetterklappe():
    """Wetterklappe (2,6 × 2,6 m, an der Wand): Stahlrahmen mit fünf schräg gestellten Lamellen, Gestänge zum Handrad
    mit Kette. Ursprung unten an der Wand."""
    m = Modell("wetterklappe")
    m.kasten((2.6, 0.3, 0.12), (0, -0.15, 0.4), NIET, 0.01, boden=True)
    m.kasten((2.6, 0.3, 0.12), (0, -0.15, 2.9), NIET, 0.01, boden=True)
    for sx in (-1, 1):
        m.kasten((0.12, 0.3, 2.62), (sx * 1.24, -0.15, 0.4), NIET, 0.01, boden=True)
    m.kasten((2.4, 0.04, 2.4), (0, -0.02, 0.52), SCHWARZ, 0.0, boden=True)
    for i in range(5):
        m.kasten((2.36, 0.04, 0.5), (0, -0.18, 0.78 + i * 0.47), STAHL, 0.006, dreh=(35, 0, 0))
        m.zylinder(0.03, 0.08, (1.18, -0.18, 0.78 + i * 0.47), STAHL_DUNKEL, 8, (0, 90, 0))
    m.rohr([(1.32, -0.2, 0.78), (1.32, -0.2, 2.66)], 0.02, STAHL_DUNKEL, 6)
    m.ring(0.22, 0.02, (1.5, -0.35, 1.4), LACK_ROT, 20, 5, dreh=(0, 90, 0))
    for i in range(4):
        w = math.radians(i * 90)
        m.rohr([(1.5, -0.35, 1.4), (1.5, -0.35 + math.cos(w) * 0.21, 1.4 + math.sin(w) * 0.21)], 0.012, LACK_ROT, 6)
    m.kasten((0.5, 0.02, 0.18), (0, -0.33, 3.15), EMAIL, 0.004)
    m.fertig(verdeckung=0.5, wand=0.0, weite=0.5)


@modell
def gasmesstafel():
    """Gasmesstafel der Wetterwarte (2,2 × 1,7 m, an der Wand, Unterkante 0,8 m): vier große Anzeigen (Grubengas,
    Kohlenmonoxid, Sauerstoff, Wettermenge), ein Trommelschreiber, eine Warnlampe, ein Fernsprecher."""
    m = Modell("gasmesstafel")
    m.kasten((2.2, 0.1, 1.7), (0, -0.05, 1.65), WARTE, 0.01)
    m.kasten((2.3, 0.06, 1.8), (0, -0.02, 1.65), WARTE_DUNKEL, 0.008)
    for i in range(4):
        _instrument(m, (-0.78 + i * 0.52, -0.1, 2.1), 0.17, rot=i < 2)
        m.kasten((0.34, 0.005, 0.06), (-0.78 + i * 0.52, -0.103, 1.83), PAPIER, 0.0)
    m.kasten((0.7, 0.14, 0.5), (-0.5, -0.17, 1.25), WARTE_DUNKEL, 0.01)
    m.zylinder(0.1, 0.5, (-0.75, -0.2, 1.3), PAPIER, 16, (0, 90, 0))
    m.kasten((0.5, 0.01, 0.3), (-0.5, -0.245, 1.25), GLAS, 0.0)
    m.drehteil([(0.0, 0.0), (0.09, 0.0), (0.09, 0.06), (0.05, 0.13), (0.0, 0.14)], (0.85, -0.1, 2.62), LAMPE_ROT, 14, dreh=(90, 0, 0))
    m.kasten((0.22, 0.12, 0.3), (0.65, -0.16, 1.3), BAKELIT, 0.02)
    m.rohr([(0.6, -0.24, 1.4), (0.6, -0.25, 1.2)], 0.03, BAKELIT, 8)
    m.fertig(verdeckung=0.5, boden=False, wand=0.0, weite=0.3)


# --- Werkschutz und Waffenkammer ---------------------------------------------------------------------------------------

@modell
def zellengitter():
    """Gitterfront einer Arrestzelle (3,0 m breit, 2,8 m hoch, Ursprung Mitte unten, beidseitig): senkrechte Stäbe,
    Flachstahlriegel, eine Tür mit Schlosskasten und Essensklappe (Tür bei x = +0,9)."""
    m = Modell("zellengitter")
    for i in range(23):
        x = -1.45 + i * (2.9 / 22)
        m.zylinder(0.02, 2.8, (x, 0, 0.0), STAHL_DUNKEL, 6, fase=0.0)
    for zz in (0.05, 1.1, 2.0, 2.75):
        m.kasten((3.0, 0.05, 0.06), (0, 0, zz), STAHL_DUNKEL, 0.004)
    for x in (0.38, 1.42):
        m.kasten((0.06, 0.08, 2.8), (x, 0, 0.0), STAHL_DUNKEL, 0.006, boden=True)
    m.kasten((0.22, 0.14, 0.3), (0.48, -0.02, 1.05), NIET, 0.01)
    m.kasten((0.3, 0.04, 0.2), (0.9, 0, 1.2), NIET, 0.006)
    for z_ in (0.4, 2.3):
        m.zylinder(0.035, 0.18, (1.42, 0.04, z_), STAHL, 10)
    m.fertig(verdeckung=0.3, weite=0.4)


@modell
def tresortuer():
    """Runde Tresortür der Waffenkammer, offen an ihrem Scharnierbock (Ursprung = Fuß des Bocks an der Wand): Türblatt
    2,3 m Durchmesser, 0,5 m dick, zwölf Riegelbolzen, Handrad mit Speichen, Zahlenschloss. Das Blatt steht senkrecht
    zur Wand (Fläche längs y)."""
    m = Modell("tresortuer")
    za = 1.35
    m.kasten((0.4, 0.5, 2.7), (0, -0.25, 0.0), NIET, 0.02, boden=True)
    for z_ in (0.55, 2.15):
        m.zylinder(0.12, 0.5, (0.05, -0.45, z_ - 0.25), STAHL, 16)
    r = 1.15
    m.drehteil([(0.0, -0.25), (r, -0.25), (r + 0.04, -0.2), (r + 0.04, 0.2), (r, 0.25), (0.0, 0.25)], (0.45, -0.45 - r, za),
               STAHL_HELL, 48, dreh=(0, 90, 0))
    for i in range(12):
        w = math.radians(i * 30)
        m.zylinder(0.07, 0.3, (0.32, -0.45 - r + math.cos(w) * (r - 0.12), za + math.sin(w) * (r - 0.12)), CHROM, 12, (0, 90, 0))
    for i in range(3):
        m.ring(0.25 + i * 0.28, 0.012, (0.72, -0.45 - r, za), STAHL_DUNKEL, 40, 4, dreh=(0, 90, 0))
    m.zylinder(0.12, 0.2, (0.7, -0.45 - r, za), STAHL_DUNKEL, 16, (0, 90, 0))
    m.ring(0.48, 0.035, (0.92, -0.45 - r, za), CHROM, 36, 8, dreh=(0, 90, 0))
    for i in range(4):
        w = math.radians(i * 90 + 45)
        m.rohr([(0.9, -0.45 - r, za), (0.92, -0.45 - r + math.cos(w) * 0.47, za + math.sin(w) * 0.47)], 0.025, CHROM, 8)
    m.zylinder(0.13, 0.06, (0.72, -0.45 - r - 0.55, za + 0.55), STAHL_DUNKEL, 24, (0, 90, 0))
    m.zylinder(0.1, 0.015, (0.78, -0.45 - r - 0.55, za + 0.55), CHROM, 24, (0, 90, 0), 0.0)
    m.fertig(verdeckung=0.5, wand=0.0, weite=0.6)


# --- Mechaniken der Mitte (Grubensteuerung, Wachanlage, Wetterkanal) ----------------------------------------------------

VERZINKT = Stoff("stahl-verzinkt", (0.4, 0.42, 0.41), 0.5, 0.7)
VERZINKT_DUNKEL = Stoff("stahl-verzinkt-dunkel", (0.22, 0.23, 0.22), 0.6, 0.6)
STAUB = Stoff("farbe-staub", (0.16, 0.14, 0.12), 1.0)
KANALLICHT = Stoff("leucht-kanal", (1.0, 0.72, 0.38), 0.4, 0.0, 1.1)      # Licht aus dem Raum unter dem Gitter
KANALBIRNE = Stoff("leucht-kanalbirne", (1.0, 0.8, 0.5), 0.3, 0.0, 2.2)


def _warnfeld(m: Modell, x: float, y: float, z: float, b: float, t: float, streifen: int = 6) -> None:
    """Gelb-schwarz gestreiftes Feld (b × t), flach auf z."""
    m.kasten((b, t, 0.004), (x, y, z), LACK_GELB, 0.0, boden=True)
    for i in range(streifen):
        u = -b / 2 + (i + 0.5) * b / streifen
        m.kasten((b / streifen * 0.45, t, 0.003), (x + u, y, z + 0.004), SCHWARZ, 0.0, boden=True)


@modell
def fernsteuerung():
    """Fernsteuerfeld der Grubenwarte, auf das schräge Steuerpult gesetzt (1,12 × 0,40 m, Ursprung Mitte unten, Blick −y =
    Bediener, z = Normale des Pults; darunter ein Sockel bis 0,1 m unter den Ursprung): links die Skala des Wahlschalters für acht Stationen (Knebel: fernsteuerung_knebel),
    in der Mitte der Hebel der Wettertüren, rechts unter aufgeklappter Schutzhaube der rote Schlagwetterknopf im
    Warnfeld. Messingrahmen, Emailschildchen (Text setzt Godot)."""
    m = Modell("fernsteuerung")
    m.kasten((1.12, 0.40, 0.03), (0, 0, 0), WARTE, 0.006, boden=True)
    m.kasten((1.08, 0.38, 0.1), (0, 0, -0.1), WARTE_DUNKEL, 0.01, boden=True)
    for sx in (-1, 1):
        m.kasten((0.015, 0.40, 0.012), (sx * 0.553, 0, 0.03), MESSING, 0.002, boden=True)
    for sy in (-1, 1):
        m.kasten((1.12, 0.015, 0.012), (0, sy * 0.193, 0.03), MESSING, 0.002, boden=True)
    for x in (-0.17, 0.21):
        m.kasten((0.006, 0.36, 0.006), (x, 0, 0.03), MESSING, 0.0, boden=True)
    # Wahlschalter: Messingscheibe mit acht Rasten
    m.zylinder(0.13, 0.006, (-0.34, 0.02, 0.03), MESSING, 32)
    m.zylinder(0.105, 0.003, (-0.34, 0.02, 0.036), EMAIL, 32, fase=0.0)
    for i in range(8):
        w = math.radians(90 - i * 45)
        x, y = -0.34 + math.cos(w) * 0.088, 0.02 + math.sin(w) * 0.088
        m.kasten((0.008, 0.02, 0.004), (x, y, 0.039), SCHWARZ, 0.0, dreh=(0, 0, math.degrees(w) - 90), boden=True)
    # Wettertüren: Kulisse mit Hebel (gekippt), blauer Knauf
    m.kasten((0.05, 0.2, 0.012), (0.02, 0.02, 0.03), SCHWARZ, 0.002, boden=True)
    m.rohr([(0.02, 0.06, 0.04), (0.02, 0.0, 0.16)], 0.009, CHROM, 8)
    m.kugel(0.026, (0.02, -0.005, 0.17), LACK_BLAU, 12)
    for k in range(3):
        m.kasten((0.03, 0.006, 0.003), (0.085, -0.05 + k * 0.05, 0.03), EMAIL, 0.0, boden=True)
    # Schlagwetter: Warnfeld, roter Pilzknopf, Schutzhaube aus Glas aufgeklappt nach hinten
    _warnfeld(m, 0.38, 0.0, 0.03, 0.24, 0.24, 7)
    m.zylinder(0.065, 0.02, (0.38, 0.0, 0.034), SCHWARZ, 20)
    m.zylinder(0.05, 0.02, (0.38, 0.0, 0.054), LACK_ROT, 20)
    m.drehteil([(0.05, 0.0), (0.045, 0.012), (0.03, 0.022), (0.0, 0.026)], (0.38, 0.0, 0.074), LACK_ROT, 20)
    m.kasten((0.2, 0.012, 0.012), (0.38, 0.115, 0.04), CHROM, 0.002, boden=True)
    m.kasten((0.18, 0.006, 0.16), (0.38, 0.13, 0.05), GLAS, 0.003, dreh=(-15, 0, 0), boden=True)
    # Schildchen vorn
    for x in (-0.34, 0.03, 0.38):
        m.kasten((0.25, 0.04, 0.004), (x, -0.165, 0.03), EMAIL, 0.0, boden=True)
    m.fertig(verdeckung=0.4, boden=False, weite=0.15)


@modell
def fernsteuerung_knebel():
    """Knebel des Wahlschalters (Ursprung = Achse auf der Scheibe, dreht um z): Bakelitknopf mit Zeigerbalken nach +y,
    weißer Strich darauf."""
    m = Modell("fernsteuerung_knebel")
    m.zylinder(0.035, 0.03, (0, 0, 0), BAKELIT, 20)
    m.kasten((0.026, 0.15, 0.028), (0, 0.035, 0.0), BAKELIT, 0.006, boden=True)
    m.kasten((0.005, 0.07, 0.002), (0, 0.07, 0.028), EMAIL, 0.0, boden=True)
    m.fertig(verdeckung=0.3, boden=False, weite=0.05)


@modell
def selbstschuss():
    """Aufhängung einer Selbstschussanlage an der Decke (Ursprung = Decke, hängt nach unten): Deckenplatte mit
    Schrauben, Säule, Lagerring; Kabel in einem Schutzrohr. Den Kopf (selbstschuss_kopf) setzt Godot auf −0,72 m."""
    m = Modell("selbstschuss")
    m.kasten((0.6, 0.6, 0.04), (0, 0, -0.04), WARTE_DUNKEL, 0.008, boden=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.zylinder(0.022, 0.02, (sx * 0.24, sy * 0.24, -0.06), STAHL, 6)
    m.zylinder(0.08, 0.52, (0, 0, -0.58), STAHL_DUNKEL, 16)
    m.zylinder(0.13, 0.08, (0, 0, -0.66), WARTE_DUNKEL, 24)
    m.ring(0.13, 0.012, (0, 0, -0.62), MESSING, 24, 6)
    m.kasten((0.16, 0.1, 0.14), (0.0, 0.14, -0.26), WARTE, 0.01)
    m.rohr([(0.0, 0.2, -0.26), (0.0, 0.32, -0.2), (0.0, 0.34, -0.04)], 0.02, STAHL_DUNKEL, 8, glatt=2)
    _warnfeld(m, 0.0, -0.31, -0.04, 0.6, 0.04, 8)
    m.fertig(verdeckung=0.4, boden=False, weite=0.3)


@modell
def selbstschuss_kopf():
    """Kopf der Selbstschussanlage (Ursprung = Drehpunkt, Läufe nach +y = Godot −z): Gabel, Gehäuse mit zwei Läufen in
    gelochten Kühlmänteln, seitlicher Patronenkasten mit Gurt, oben das rote Auge des Zielgeräts."""
    m = Modell("selbstschuss_kopf")
    m.kasten((0.36, 0.08, 0.06), (0, -0.02, 0.03), WARTE_DUNKEL, 0.01)
    for sx in (-1, 1):
        m.kasten((0.04, 0.1, 0.16), (sx * 0.2, -0.02, -0.08), WARTE_DUNKEL, 0.008)
    m.kasten((0.32, 0.42, 0.2), (0, 0.04, -0.12), WARTE, 0.025)
    m.kasten((0.3, 0.06, 0.18), (0, -0.19, -0.12), WARTE_DUNKEL, 0.01)
    for sx in (-1, 1):
        m.zylinder(0.042, 0.34, (sx * 0.075, 0.24, -0.14), STAHL_DUNKEL, 14, dreh=(-90, 0, 0))
        for k in range(5):
            m.ring(0.043, 0.006, (sx * 0.075, 0.29 + k * 0.06, -0.14), SCHWARZ, 14, 4, dreh=(90, 0, 0))
        m.zylinder(0.02, 0.2, (sx * 0.075, 0.56, -0.14), STAHL, 10, dreh=(-90, 0, 0))
        m.zylinder(0.028, 0.04, (sx * 0.075, 0.74, -0.14), SCHWARZ, 10, dreh=(-90, 0, 0))
    # Patronenkasten mit Gurt
    m.kasten((0.12, 0.24, 0.18), (-0.24, 0.0, -0.14), LACK_OLIV, 0.01)
    for k in range(6):
        m.kasten((0.03, 0.012, 0.05), (-0.17, -0.06 + k * 0.025, -0.06), MESSING, 0.003)
    # Zielgerät: Kasten mit rotem Auge
    m.kasten((0.12, 0.14, 0.08), (0.06, 0.12, 0.02), STAHL_DUNKEL, 0.01)
    m.zylinder(0.03, 0.01, (0.06, 0.19, 0.02), LAMPE_ROT, 12, dreh=(-90, 0, 0), fase=0.0)
    m.ring(0.034, 0.008, (0.06, 0.19, 0.02), CHROM, 12, 4, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.4, boden=False, weite=0.2)


@modell
def alarmkasten():
    """Alarmkasten des Werkschutzes (an der Wand, Ursprung Wand/Unterkante, 0,38 × 0,5 m): rotes Gehäuse, hinter Glas
    ein großer Pilzknopf im Warnfeld, oben die Hupe, daneben an der Kette das Hämmerchen."""
    m = Modell("alarmkasten")
    m.kasten((0.38, 0.12, 0.5), (0, -0.06, 0.0), LACK_ROT, 0.015, boden=True)
    m.kasten((0.3, 0.01, 0.3), (0, -0.124, 0.08), LACK_GELB, 0.0, boden=True)
    for i in range(5):
        m.kasten((0.03, 0.012, 0.42), (-0.12 + i * 0.06, -0.126, 0.02), SCHWARZ, 0.0, dreh=(0, 40, 0), boden=True)
    m.kasten((0.2, 0.012, 0.2), (0, -0.13, 0.13), LACK_ROT, 0.004, boden=True)
    m.zylinder(0.06, 0.03, (0, -0.135, 0.23), SCHWARZ, 20, dreh=(90, 0, 0))
    m.drehteil([(0.055, 0.0), (0.052, 0.02), (0.035, 0.035), (0.0, 0.04)], (0, -0.165, 0.23), LACK_ROT, 20, dreh=(90, 0, 0))
    m.kasten((0.32, 0.01, 0.32), (0, -0.215, 0.07), GLAS, 0.003, boden=True)
    for sx in (-1, 1):
        m.kasten((0.012, 0.1, 0.34), (sx * 0.165, -0.165, 0.06), CHROM, 0.002, boden=True)
    m.kasten((0.34, 0.012, 0.06), (0, -0.13, 0.42), EMAIL, 0.003, boden=True)
    # Hupe oben
    m.zylinder(0.05, 0.08, (0, -0.06, 0.5), STAHL_DUNKEL, 16)
    m.drehteil([(0.03, 0.0), (0.05, 0.05), (0.09, 0.1), (0.085, 0.1)], (0, -0.08, 0.58), LACK_ROT, 20, dreh=(90, 0, 0))
    # Hämmerchen an der Kette
    m.rohr([(0.2, -0.05, 0.4), (0.22, -0.06, 0.25), (0.215, -0.07, 0.16)], 0.003, CHROM, 4, glatt=2)
    m.kasten((0.015, 0.015, 0.09), (0.215, -0.07, 0.07), LACK_ROT, 0.003, boden=True)
    m.kasten((0.05, 0.02, 0.02), (0.215, -0.07, 0.16), STAHL, 0.003)
    m.fertig(verdeckung=0.5, wand=0.0, weite=0.2)


@modell
def wetterluke():
    """Luke des Wetterkanals in der Decke (Ursprung = Deckenunterseite, Mitte; hängt nach unten): Winkelrahmen 1,0 m,
    dunkle Öffnung, der Deckel hängt aufgeklappt herab, gelb-schwarz gestrichener Rand."""
    m = Modell("wetterluke")
    for sx in (-1, 1):
        m.kasten((0.1, 1.0, 0.08), (sx * 0.45, 0, -0.08), STAHL_DUNKEL, 0.008, boden=True)
        m.kasten((1.0, 0.1, 0.08), (0, sx * 0.45, -0.08), STAHL_DUNKEL, 0.008, boden=True)
    m.kasten((0.8, 0.8, 0.01), (0, 0, -0.015), SCHWARZ, 0.0, boden=True)
    for i in range(10):
        u = -0.45 + i * 0.1
        for sx in (-1, 1):
            if i % 2 == 0:
                m.kasten((0.1, 0.1, 0.004), (u + 0.05, sx * 0.45, -0.084), LACK_GELB, 0.0, boden=True)
                m.kasten((0.1, 0.1, 0.004), (sx * 0.45, u + 0.05, -0.084), LACK_GELB, 0.0, boden=True)
    # Deckel hängt am Scharnier (+y) herab
    m.kasten((0.78, 0.04, 0.78), (0, 0.38, -0.86), VERZINKT, 0.006, boden=True)
    for z_ in (-0.3, -0.6):
        m.kasten((0.7, 0.02, 0.04), (0, 0.35, z_), VERZINKT_DUNKEL, 0.0)
    m.zylinder(0.02, 0.7, (-0.35, 0.4, -0.08), STAHL, 8, dreh=(0, 90, 0))
    m.fertig(verdeckung=0.4, boden=False, weite=0.3)


@modell
def steigleiter():
    """Ein Meter Steigleiter an der Wand (Ursprung Wand, Unterkante; Holme 0,18 m vor der Wand, 0,44 m auseinander, vier
    Sprossen, ein Wandhalter). Für höhere Leitern stapelt Godot die Stücke, darüber den Rückenschutz (steigleiter_korb)."""
    m = Modell("steigleiter")
    for sx in (-1, 1):
        m.kasten((0.06, 0.02, 1.0), (sx * 0.22, -0.18, 0.0), GERUEST, 0.004, boden=True)
        m.kasten((0.04, 0.18, 0.04), (sx * 0.22, -0.09, 0.48), GERUEST, 0.004, boden=True)
    for k in range(4):
        m.zylinder(0.014, 0.44, (-0.22, -0.18, 0.125 + k * 0.25), STAHL, 8, dreh=(0, 90, 0))
    m.fertig(verdeckung=0.4, boden=False, wand=0.0, weite=0.2)


@modell
def steigleiter_korb():
    """Ein Meter Rückenschutz der Steigleiter: ein Bügel (Halbkreis 0,7 m) und fünf senkrechte Flachstäbe."""
    m = Modell("steigleiter_korb")
    pk = []
    for i in range(13):
        w = math.radians(i * 15)
        pk.append((math.cos(w) * 0.36, -0.18 - math.sin(w) * 0.36, 0.5))
    pk = [(0.22, -0.18, 0.5)] + pk[1:-1] + [(-0.22, -0.18, 0.5)]
    m.rohr([(0.36, -0.18, 0.5)] + [(math.cos(math.radians(i * 15)) * 0.36, -0.18 - math.sin(math.radians(i * 15)) * 0.36, 0.5) for i in range(1, 12)] + [(-0.36, -0.18, 0.5)], 0.012, GERUEST, 6)
    for i in range(5):
        w = math.radians(15 + i * 37.5)
        m.kasten((0.04, 0.008, 1.0), (math.cos(w) * 0.36, -0.18 - math.sin(w) * 0.36, 0.0), GERUEST, 0.002,
                 dreh=(0, 0, 90 - math.degrees(w)), boden=True)
    m.fertig(verdeckung=0.3, boden=False, weite=0.2)


@modell
def wetterkanal_muendung():
    """Mündung des Wetterkanals hoch in der Wand der Wetterwarte (Ursprung Wand, Unterkante der Öffnung; 1,4 × 1,1 m):
    vorgesetzter Rahmen aus Blech mit dunklem Inneren, das Gitter steht offen, davor ein Podest aus Gitterrost mit
    Geländer. Die Steigleiter kommt rechts (x +0,95) am Podest an."""
    m = Modell("wetterkanal_muendung")
    b, h, t = 1.4, 1.1, 0.32
    m.kasten((b + 0.06, t, 0.04), (0, -t / 2, -0.04), VERZINKT, 0.006, boden=True)
    m.kasten((b + 0.06, t, 0.04), (0, -t / 2, h), VERZINKT, 0.006, boden=True)
    for sx in (-1, 1):
        m.kasten((0.04, t, h + 0.08), (sx * (b / 2 + 0.01), -t / 2, -0.04), VERZINKT, 0.006, boden=True)
    m.kasten((b, 0.01, h), (0, -0.01, 0.0), SCHWARZ, 0.0, boden=True)
    for sx in (-1, 1):
        m.kasten((0.12, 0.04, h + 0.3), (sx * (b / 2 + 0.08), -t - 0.02, -0.15), STAHL_DUNKEL, 0.006, boden=True)
    m.kasten((b + 0.4, 0.04, 0.12), (0, -t - 0.02, h + 0.04), STAHL_DUNKEL, 0.006, boden=True)
    _nieten(m, (-b / 2 - 0.08, -t - 0.045, -0.1), (-b / 2 - 0.08, -t - 0.045, h + 0.1))
    _nieten(m, (b / 2 + 0.08, -t - 0.045, -0.1), (b / 2 + 0.08, -t - 0.045, h + 0.1))
    # Gitter offen nach links geklappt
    gx, gy = -b / 2 - 0.12, -t - 0.06
    for i in range(8):
        u = 0.06 + i * 0.17
        m.kasten((0.015, 0.015, h), (gx - 0.02, gy - u, 0.0), STAHL_DUNKEL, 0.0, boden=True)
    for z_ in (0.04, h / 2, h - 0.04):
        m.kasten((0.02, 1.3, 0.03), (gx - 0.02, gy - 0.65, z_), STAHL_DUNKEL, 0.0)
    # Podest: Gitterrost auf zwei Konsolen, Geländer vorn und rechts
    p0, pb, pt = -0.04, 2.4, 1.15
    m.kasten((pb, pt, 0.04), (0.25, -t - pt / 2 - 0.04, p0 - 0.04), GITTER, 0.004, boden=True)
    for i in range(12):
        m.kasten((0.01, pt, 0.042), (0.25 - pb / 2 + 0.1 + i * 0.2, -t - pt / 2 - 0.04, p0 - 0.041), STAHL_DUNKEL, 0.0, boden=True)
    for x in (-0.6, 1.1):
        m.rohr([(x, -0.02, p0 - 0.9), (x, -t - pt + 0.05, p0 - 0.05)], 0.03, STAHL_DUNKEL, 6)
        m.kasten((0.06, t + pt, 0.08), (x, -(t + pt) / 2, p0 - 0.12), STAHL_DUNKEL, 0.006, boden=True)
    gy0 = -t - pt
    for x in (-0.95, -0.2, 0.55):
        m.rohr([(x, gy0, p0), (x, gy0, p0 + 1.05)], 0.02, LACK_GELB, 6)
    m.rohr([(-0.95, gy0, p0 + 1.05), (1.45, gy0, p0 + 1.05), (1.45, -0.05, p0 + 1.05)], 0.022, LACK_GELB, 6)
    m.rohr([(-0.95, gy0, p0 + 0.55), (0.55, gy0, p0 + 0.55)], 0.016, LACK_GELB, 6)
    m.rohr([(1.45, gy0 + 0.5, p0), (1.45, gy0 + 0.5, p0 + 1.05)], 0.02, LACK_GELB, 6)
    m.rohr([(1.45, -0.05, p0), (1.45, -0.05, p0 + 1.05)], 0.02, LACK_GELB, 6)
    m.fertig(verdeckung=0.4, boden=False, wand=0.0, weite=0.4)


def _kanalstueck(m: Modell, lang: float = 2.0, boden: bool = True) -> None:
    """Gemeinsamer Teil der Kanalstücke: Boden (optional), Wände und Decke aus verzinktem Blech, innen 1,3 × 1,0 m,
    längs y von −lang/2 bis +lang/2; ein Flansch mit Nieten am Anfang, Sicken in den Wänden, Staub auf dem Boden."""
    w, h = 1.3, 1.0
    if boden:
        m.kasten((w + 0.08, lang, 0.04), (0, 0, -0.04), VERZINKT_DUNKEL, 0.0, boden=True)
    for sx in (-1, 1):
        m.kasten((0.04, lang, h + 0.08), (sx * (w / 2 + 0.02), 0, -0.04), VERZINKT, 0.0, boden=True)
        for k in range(2):
            y = -lang / 2 + lang * (k + 0.5) / 2
            m.kasten((0.012, 0.03, h - 0.1), (sx * (w / 2 - 0.006), y, 0.05), VERZINKT_DUNKEL, 0.004, dreh=(25, 0, 0), boden=True)
    m.kasten((w + 0.08, lang, 0.04), (0, 0, h), VERZINKT, 0.0, boden=True)
    # Flansch am Anfang (innen umlaufend) mit Nieten
    y0 = -lang / 2 + 0.03
    for sx in (-1, 1):
        m.kasten((0.03, 0.05, h), (sx * (w / 2 - 0.015), y0, 0.0), VERZINKT_DUNKEL, 0.004, boden=True)
        _nieten(m, (sx * (w / 2 - 0.032), y0, 0.08), (sx * (w / 2 - 0.032), y0, h - 0.08), 0.18, 0.01, STAHL)
    m.kasten((w, 0.05, 0.03), (0, y0, h - 0.03), VERZINKT_DUNKEL, 0.004, boden=True)
    if boden:
        m.kasten((w, 0.05, 0.02), (0, y0, 0.0), VERZINKT_DUNKEL, 0.004, boden=True)
        z = random.Random(int(lang * 100))
        for _ in range(3):
            m.kasten((z.uniform(0.2, 0.5), z.uniform(0.3, 0.8), 0.003), (z.uniform(-0.35, 0.35), z.uniform(-0.6, 0.6), 0.0),
                     STAUB, 0.0, dreh=(0, 0, z.uniform(-30, 30)), boden=True)


@modell
def wetterkanal():
    """Zwei Meter Wetterkanal (Ursprung Mitte des Bodens innen, längs y, beide Enden offen). Innen 1,3 × 1,0 m: man
    kriecht hindurch. Verzinktes Blech, Flansch mit Nieten, Sicken, Staub."""
    m = Modell("wetterkanal")
    _kanalstueck(m)
    m.fertig(verdeckung=0.6, boden=False, weite=0.5)


@modell
def wetterkanal_gitter():
    """Kanalstück mit Gitter im Boden: darunter warmes Licht aus dem Raum (leuchtet selbst), Gitterstäbe darüber."""
    m = Modell("wetterkanal_gitter")
    _kanalstueck(m, boden=False)
    w = 1.38
    for sy in (-1, 1):
        m.kasten((w, 0.65, 0.04), (0, sy * 0.675, -0.04), VERZINKT_DUNKEL, 0.0, boden=True)
    for sx in (-1, 1):
        m.kasten((0.29, 0.7, 0.04), (sx * 0.545, 0, -0.04), VERZINKT_DUNKEL, 0.0, boden=True)
    m.kasten((0.8, 0.7, 0.01), (0, 0, -0.12), KANALLICHT, 0.0, boden=True)
    for i in range(9):
        m.kasten((0.02, 0.72, 0.03), (-0.36 + i * 0.09, 0, -0.03), STAHL_DUNKEL, 0.0, boden=True)
    for y in (-0.2, 0.2):
        m.kasten((0.8, 0.02, 0.03), (0, y, -0.03), STAHL_DUNKEL, 0.0, boden=True)
    m.fertig(verdeckung=0.6, boden=False, weite=0.5)


@modell
def wetterkanal_lampe():
    """Kanalstück mit einer vergitterten Birne unter der Decke (Licht setzt Godot)."""
    m = Modell("wetterkanal_lampe")
    _kanalstueck(m)
    m.zylinder(0.07, 0.03, (0, 0.2, 0.97), STAHL_DUNKEL, 12)
    m.kugel(0.045, (0, 0.2, 0.92), KANALBIRNE, 12)
    m.ring(0.065, 0.006, (0, 0.2, 0.9), STAHL_DUNKEL, 12, 4)
    for i in range(4):
        w = math.radians(i * 90 + 45)
        m.rohr([(math.cos(w) * 0.065, 0.2 + math.sin(w) * 0.065, 0.97), (math.cos(w) * 0.06, 0.2 + math.sin(w) * 0.06, 0.88),
                (0, 0.2, 0.86)], 0.004, STAHL_DUNKEL, 4)
    m.rohr([(0.6, -1.0, 0.95), (0.6, 1.0, 0.95)], 0.012, GUMMI, 6)
    m.fertig(verdeckung=0.6, boden=False, weite=0.5)


@modell
def wetterkanal_ecke():
    """Eckstück (Ursprung Mitte des Bodens, 1,38 × 1,38 m): offen nach −y und +x, Wände an −x und +y."""
    m = Modell("wetterkanal_ecke")
    w, h = 1.3, 1.0
    a = w + 0.08
    m.kasten((a, a, 0.04), (0, 0, -0.04), VERZINKT_DUNKEL, 0.0, boden=True)
    m.kasten((a, a, 0.04), (0, 0, h), VERZINKT, 0.0, boden=True)
    m.kasten((0.04, a, h + 0.08), (-(w / 2 + 0.02), 0, -0.04), VERZINKT, 0.0, boden=True)
    m.kasten((a, 0.04, h + 0.08), (0, w / 2 + 0.02, -0.04), VERZINKT, 0.0, boden=True)
    m.rohr([(-0.6, 0.6, 0.05), (-0.6, 0.6, h - 0.05)], 0.03, VERZINKT_DUNKEL, 6)
    m.fertig(verdeckung=0.6, boden=False, weite=0.5)


@modell
def wetterkanal_ende():
    """Abschluss eines Kanals (Ursprung Mitte des Bodens an der Wand, Wand quer bei y = 0, Kanal liegt bei −y): Blech mit
    einem Ausblasgitter, dahinter Licht."""
    m = Modell("wetterkanal_ende")
    w, h = 1.3, 1.0
    m.kasten((w + 0.08, 0.04, h + 0.08), (0, 0.02, -0.04), VERZINKT, 0.0, boden=True)
    m.kasten((0.8, 0.01, 0.5), (0, -0.002, 0.25), KANALLICHT, 0.0, boden=True)
    for i in range(7):
        m.kasten((0.86, 0.04, 0.025), (0, -0.02, 0.24 + i * 0.075), STAHL_DUNKEL, 0.0, dreh=(-30, 0, 0), boden=True)
    for sx in (-1, 1):
        m.kasten((0.03, 0.04, 0.56), (sx * 0.43, -0.02, 0.22), STAHL_DUNKEL, 0.0, boden=True)
    m.fertig(verdeckung=0.6, boden=False, weite=0.5)


# --- Verwaltungs-Grusel (grusel/): Wandtelefon und Werkslautsprecher ------------------------------------------------

@modell
def wandtelefon():
    """Wandtelefon der Zeche (Ursprung Wand, Unterkante; 0,22 × 0,3 m, Blick −y): schwarzer Bakelitkasten mit
    Wählscheibe aus Chrom und Emailblatt, oben zwei Weckerglocken mit Klöppel, links die Gabel (den Hörer setzt Godot
    als eigenes Teil, wandtelefon_hoerer, auf x −0,15, z 0,13). Darunter ein Messingschild für die Nummer."""
    m = Modell("wandtelefon")
    m.kasten((0.22, 0.012, 0.32), (0, -0.006, -0.01), EICHE_DUNKEL, 0.004, boden=True)        # Brett an der Wand
    m.kasten((0.18, 0.1, 0.24), (0, -0.062, 0.02), BAKELIT, 0.02, boden=True)
    m.kasten((0.16, 0.012, 0.2), (0, -0.115, 0.04), BAKELIT, 0.01, boden=True)
    # Wählscheibe
    m.zylinder(0.055, 0.012, (0, -0.118, 0.13), CHROM, 20, dreh=(90, 0, 0))
    m.zylinder(0.045, 0.004, (0, -0.13, 0.13), EMAIL, 20, dreh=(90, 0, 0), fase=0.0)
    for k in range(10):
        w = math.radians(60 + k * 27)
        m.zylinder(0.007, 0.006, (math.cos(w) * 0.036, -0.135, 0.13 + math.sin(w) * 0.036), SCHWARZ, 8, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.014, 0.008, (0, -0.136, 0.13), SCHWARZ, 12, dreh=(90, 0, 0))
    m.kasten((0.004, 0.006, 0.02), (0.045, -0.137, 0.1), CHROM, 0.0)                          # Fingeranschlag
    # Weckerglocken mit Klöppel
    for sx in (-1, 1):
        m.drehteil([(0.0, 0.0), (0.04, 0.0), (0.045, 0.012), (0.03, 0.04), (0.0, 0.045)], (sx * 0.048, -0.06, 0.27),
                   CHROM, 16)
    m.zylinder(0.006, 0.03, (0, -0.06, 0.26), STAHL_DUNKEL, 6)
    m.kugel(0.009, (0, -0.06, 0.295), STAHL, 8)
    # Gabel links
    m.kasten((0.03, 0.05, 0.03), (-0.1, -0.06, 0.2), BAKELIT, 0.006)
    for sy in (-0.075, -0.045):
        m.kasten((0.06, 0.008, 0.012), (-0.135, sy, 0.21), CHROM, 0.002)
    # Kurbel rechts (Ruf der Vermittlung) und Schnur
    m.zylinder(0.012, 0.03, (0.09, -0.06, 0.1), CHROM, 8, dreh=(0, 90, 0))
    m.kasten((0.01, 0.01, 0.06), (0.125, -0.06, 0.08), CHROM, 0.002)
    m.kugel(0.012, (0.125, -0.06, 0.05), BAKELIT, 8)
    m.rohr([(-0.08, -0.07, 0.03), (-0.13, -0.08, 0.0), (-0.16, -0.06, 0.05)], 0.005, GUMMI, 5, glatt=2)
    # Nummernschild
    m.kasten((0.08, 0.004, 0.025), (0, -0.014, -0.006), MESSING, 0.002, boden=True)
    m.fertig(verdeckung=0.5, wand=0.0, weite=0.15)


@modell
def wandtelefon_hoerer():
    """Hörer des Wandtelefons (Ursprung = Mitte, hängt senkrecht in der Gabel): Bakelitgriff, oben die Hörmuschel, unten
    die Sprechmuschel, beide nach −y; die Schnur führt zum Kasten."""
    m = Modell("wandtelefon_hoerer")
    m.kasten((0.03, 0.03, 0.16), (0, -0.02, 0.0), BAKELIT, 0.012)
    for sz, r in ((0.09, 0.034), (-0.09, 0.03)):
        m.zylinder(r, 0.035, (0, -0.005, sz), BAKELIT, 16, dreh=(90, 0, 0))
        m.zylinder(r * 0.6, 0.004, (0, -0.042, sz), SCHWARZ, 12, dreh=(90, 0, 0), fase=0.0)
    m.rohr([(0, -0.02, -0.08), (0.02, -0.03, -0.14), (0.05, -0.04, -0.15)], 0.004, GUMMI, 5, glatt=2)
    m.fertig(verdeckung=0.4, boden=False, weite=0.1)


@modell
def lautsprecher():
    """Trichterlautsprecher der Werksdurchsage (Ursprung Wand, Höhe des Halters; Blick −y, etwas nach unten): Wandarm
    mit Gelenk, Druckkammer und ein grauer Blechtrichter, innen dunkel, Kabel in die Wand."""
    m = Modell("lautsprecher")
    m.kasten((0.12, 0.012, 0.16), (0, -0.006, -0.08), WARTE_DUNKEL, 0.004)
    m.rohr([(0, -0.01, 0.0), (0, -0.16, 0.0)], 0.014, STAHL_DUNKEL, 8)
    m.kugel(0.026, (0, -0.18, 0.0), STAHL_DUNKEL, 10)
    # Druckkammer und Trichter, 15° nach unten geneigt
    m.zylinder(0.05, 0.1, (0, -0.2, -0.01), WARTE_DUNKEL, 14, dreh=(105, 0, 0))
    m.drehteil([(0.035, 0.0), (0.06, 0.12), (0.12, 0.26), (0.2, 0.36), (0.19, 0.36), (0.11, 0.26), (0.05, 0.12), (0.025, 0.0)],
               (0, -0.29, -0.035), WARTE, 18, dreh=(105, 0, 0))
    m.zylinder(0.18, 0.004, (0, -0.37, -0.06), SCHWARZ, 18, dreh=(105, 0, 0), fase=0.0)
    m.ring(0.2, 0.01, (0, -0.64, -0.13), STAHL_DUNKEL, 18, 4, dreh=(105, 0, 0))
    m.rohr([(0, -0.2, -0.06), (0, -0.12, -0.14), (0, -0.01, -0.16)], 0.006, GUMMI, 5, glatt=2)
    m.fertig(verdeckung=0.5, boden=False, weite=0.25)
