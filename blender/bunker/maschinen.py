"""Die sechs Stationsmaschinen der Kristallgrube, ihre gemeinsame Ausgabe und die Schichtmarken (schicht/ in Godot).

Jede Maschine steht mit dem Rücken an der Wand (y = 0), die Front zeigt nach −y (in Godot +z). Ihr Körper bleibt in
x = ±1,2 und y = −1,3 … 0; davor steht die Ausgabe (maschine_ausgabe, Mitte bei y = −1,6) mit drei Klappen
(maschine_klappe). Was sich in der Show bewegt, ist ein eigenes Teil mit dem Ursprung im Drehpunkt bzw. an der
Unterkante. Was in der Farbe des Zweigs glüht, heißt „leucht-zweig“ und bekommt in Godot das Material der Maschine.

    Fallhammer (Eisen) · Klangbad (Klang) · Blutwäsche (Blut) · Zündkammer (Glut) · Umformer (Strom) ·
    Lampenkarussell (Schatten)
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

from grube import GRUBENHOLZ, KUPFER, KUPFER_ALT, LAMPE_WARM, ROST
from stationen import BRECHER, MARMOR_TAFEL, MASCHINE, PULT, ZIFFERBLATT

ZWEIG = Stoff("leucht-zweig", (1.0, 0.7, 0.35), 0.3, 0.0, 2.0)
EMAILLE = Stoff("farbe-emaille", (0.85, 0.2, 0.12), 0.25, 0.0, eigen=True)
SOCKEL = Stoff("beton-sockel", (0.3, 0.3, 0.29), 0.9)
GUSS = Stoff("stahl-guss", (0.25, 0.24, 0.23), 0.7, 0.6)
HAMMERROT = Stoff("lack-hammer", (0.52, 0.2, 0.1), 0.55, 0.4)            # Oxidrot, heller als der Brecher (steht im Dunkeln)
PULTLACK = Stoff("lack-ausgabe", (0.36, 0.43, 0.39), 0.5, 0.45)          # Maschinengrün der Ausgabe
PORZELLAN = Stoff("farbe-porzellan", (0.78, 0.76, 0.68), 0.25)
EMAIL_WEISS = Stoff("lack-email", (0.72, 0.74, 0.7), 0.3, 0.2)
SAFT_GLAS = Stoff("glas", (0.75, 0.9, 0.82), 0.05, 0.0, 0.0, 0.22)

# Ausgabe: Pultplatte um NEIGUNG Grad nach vorn geneigt, Mitte der Platte in dieser Höhe (dieselben Zahlen in Godot:
# Stationsmaschine.NEIGUNG, PULT_HOEHE, FACH_BREITE, FACH_TIEFE, FACH_ABSTAND)
NEIGUNG = 35.0
PULT_HOEHE = 1.12
FACH_BREITE = 0.54
FACH_TIEFE = 0.36
FACH_ABSTAND = 0.62


def _niete(m: Modell, x: float, y: float, z: float, r: float = 0.014, s: Stoff = STAHL_HELL, dreh=(90, 0, 0)) -> None:
    m.zylinder(r, 0.008, (x, y, z), s, 6, dreh, 0.002)


def _uhr(m: Modell, x: float, y: float, z: float, r: float = 0.11) -> None:
    """Rundes Messinstrument an einer Front (Blick nach −y)."""
    m.zylinder(r, 0.05, (x, y, z), MESSING, 16, (90, 0, 0), 0.008)
    m.zylinder(r * 0.84, 0.012, (x, y - 0.046, z), ZIFFERBLATT, 16, (90, 0, 0), 0.0)
    m.kasten((0.008, 0.006, r * 0.7), (x + r * 0.2, y - 0.06, z + r * 0.12), SCHWARZ, 0.0, (0, 35, 0))


@modell
def maschine_ausgabe():
    """Ausgabe einer Stationsmaschine: Pult aus Stahlblech, die Platte nach vorn geneigt, darin drei Fächer mit dunklem
    Grund (dort steht in Godot der Ausbau) und einer Glimmleiste. Die Klappen sind ein eigenes Teil. 1,96 m breit,
    0,56 m tief, Ursprung = Mitte der Standfläche."""
    m = Modell("maschine_ausgabe")
    t = math.radians(NEIGUNG)
    # Unterbau: Kasten mit Sockelleiste, Wartungsklappe, Füße
    m.kasten((1.9, 0.44, 0.78), (0, 0.03, 0.08), PULTLACK, 0.012, boden=True)
    m.kasten((1.96, 0.5, 0.08), (0, 0.03, 0), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((0.7, 0.012, 0.42), (0, -0.196, 0.46), PULT, 0.006)
    for sx in (-1, 1):
        m.zylinder(0.012, 0.01, (sx * 0.28, -0.204, 0.46), STAHL_HELL, 6, (90, 0, 0), 0.002)
        m.kasten((0.05, 0.46, 0.5), (sx * 0.955, 0.03, 0.86), PULTLACK, 0.012, boden=True)
    # Keil unter der Platte und die Platte selbst
    # (zwei Stufen, damit nichts durch die geneigte Platte ragt und die Fächer frei bleiben)
    m.kasten((1.9, 0.5, 0.06), (0, 0.06, 0.86), PULTLACK, 0.0, boden=True)
    m.kasten((1.9, 0.26, 0.21), (0, 0.18, 0.86), PULTLACK, 0.0, boden=True)
    m.kasten((1.96, 0.66, 0.05), (0, 0, PULT_HOEHE - 0.03), STAHL, 0.008, (NEIGUNG, 0, 0))
    for i in (-1, 0, 1):
        x = i * FACH_ABSTAND
        # Grund des Fachs, Rahmen, Glimmleiste an der Unterkante
        m.kasten((FACH_BREITE, FACH_TIEFE, 0.012), (x, 0, PULT_HOEHE), SCHWARZ, 0.0, (NEIGUNG, 0, 0))
        for sx in (-1, 1):
            m.kasten((0.025, FACH_TIEFE + 0.05, 0.03), (x + sx * (FACH_BREITE / 2 + 0.012), 0.002, PULT_HOEHE + 0.004), STAHL, 0.004,
                     (NEIGUNG, 0, 0))
        for sy in (-1, 1):
            oy = sy * (FACH_TIEFE / 2 + 0.012)
            m.kasten((FACH_BREITE + 0.05, 0.025, 0.03), (x, oy * math.cos(t) + 0.002, PULT_HOEHE + 0.004 + oy * math.sin(t)),
                     STAHL, 0.004, (NEIGUNG, 0, 0))
        uy = -(FACH_TIEFE / 2 + 0.06)
        m.kasten((FACH_BREITE * 0.7, 0.022, 0.012), (x, uy * math.cos(t), PULT_HOEHE + 0.008 + uy * math.sin(t)), ZWEIG, 0.003,
                 (NEIGUNG, 0, 0))
    # Kabelstrang zur Maschine dahinter
    for sx in (-1, 1):
        m.rohr([(sx * 0.7, 0.2, 0.9), (sx * 0.7, 0.3, 0.75), (sx * 0.7, 0.3, 0.1)], 0.03, GUMMI, 8)
    m.fertig(verdeckung=0.5, weite=0.4)


@modell
def maschine_klappe():
    """Klappe über einem Fach der Ausgabe: Stahlblech mit Sicke, Warnkante und Griffleiste. Ursprung = Scharnier an der
    Oberkante, die Klappe liegt flach und reicht nach −y."""
    m = Modell("maschine_klappe")
    b, tf = FACH_BREITE + 0.03, FACH_TIEFE + 0.03
    m.kasten((b, tf, 0.016), (0, -tf / 2, 0.008), STAHL, 0.004)
    m.kasten((b - 0.1, tf - 0.14, 0.008), (0, -tf / 2 + 0.01, 0.019), STAHL_DUNKEL, 0.003)
    m.kasten((b, 0.045, 0.004), (0, -tf + 0.03, 0.018), WARN, 0.0)
    m.rohr([(-0.1, -tf + 0.075, 0.016), (-0.1, -tf + 0.075, 0.045), (0.1, -tf + 0.075, 0.045), (0.1, -tf + 0.075, 0.016)], 0.008,
           STAHL_HELL, 6)
    m.zylinder(0.014, b + 0.02, (-(b + 0.02) / 2, 0, 0.008), STAHL_DUNKEL, 8, (0, 90, 0), 0.002)
    for sx in (-1, 1):
        for y in (-0.05, -tf + 0.12):
            m.zylinder(0.009, 0.006, (sx * (b / 2 - 0.03), y, 0.016), STAHL_HELL, 6, (0, 0, 0), 0.002)
    m.fertig(verdeckung=0.3, boden=False, weite=0.15)


# --- Fallhammer (Brecherhalle, Eisen) -----------------------------------------------------------------------------

@modell
def fallhammer():
    """Fallhammer: Fundament, Schabotte mit Gesenk und glühendem Werkstück, zwei Ständer mit Führungen, Querhaupt mit
    Hubzylinder und Riemenscheibe, Steuerhebel. Der Bär (fallhammer_baer) läuft zwischen den Ständern: unten auf dem
    Werkstück bei z = 1,25, oben gehalten bei z = 2,5. 2,3 m breit, 4,6 m hoch."""
    m = Modell("fallhammer")
    y = -0.65
    m.kasten((2.3, 1.25, 0.3), (0, y, 0), SOCKEL, 0.03, boden=True)
    # Schabotte, Gesenk, Werkstück
    m.kasten((1.0, 0.85, 0.62), (0, y, 0.3), GUSS, 0.04, boden=True)
    m.kasten((0.78, 0.7, 0.14), (0, y, 0.92), GUSS, 0.02, boden=True)
    m.kasten((0.52, 0.46, 0.12), (0, y, 1.06), STAHL_DUNKEL, 0.012, boden=True)
    m.kasten((0.3, 0.15, 0.07), (0, y, 1.18), ZWEIG, 0.012, boden=True)
    for sx in (-1, 1):
        # Ständer mit Rippen, Führungsleisten, Fußplatte und Ankerschrauben
        m.kasten((0.26, 0.46, 3.3), (sx * 0.82, y, 0.3), HAMMERROT, 0.03, boden=True)
        m.kasten((0.5, 0.7, 0.1), (sx * 0.82, y, 0.3), GUSS, 0.015, boden=True)
        m.kasten((0.04, 0.12, 2.5), (sx * 0.68, y, 1.0), STAHL_HELL, 0.006, boden=True)
        for zz in (0.9, 1.9, 2.9):
            m.kasten((0.3, 0.5, 0.07), (sx * 0.82, y, zz), GUSS, 0.012)
        for sy in (-1, 1):
            m.zylinder(0.03, 0.05, (sx * 0.98, y + sy * 0.27, 0.4), STAHL_HELL, 6)
            m.zylinder(0.03, 0.05, (sx * 0.66, y + sy * 0.27, 0.4), STAHL_HELL, 6)
    # Querhaupt, Hubzylinder, Riemenscheibe an der Seite
    m.kasten((2.1, 0.66, 0.42), (0, y, 3.6), HAMMERROT, 0.04, boden=True)
    m.kasten((0.9, 0.012, 0.16), (0, y - 0.336, 3.82), MESSING, 0.004)
    m.zylinder(0.26, 0.66, (0, y, 4.02), GUSS, 20, (0, 0, 0), 0.03)
    m.zylinder(0.3, 0.06, (0, y, 4.66), GUSS, 20, (0, 0, 0), 0.01)
    for i in range(8):
        w = math.radians(i * 45)
        m.zylinder(0.022, 0.05, (math.cos(w) * 0.25, y + math.sin(w) * 0.25, 4.7), STAHL_HELL, 6)
    m.zylinder(0.5, 0.14, (1.08, y, 3.82), GUSS, 24, (0, 90, 0), 0.02)
    m.zylinder(0.12, 0.2, (1.05, y, 3.82), STAHL_HELL, 12, (0, 90, 0), 0.01)
    # Dampfrohr vom Zylinder an die Wand, Steuerhebel rechts
    m.rohr([(0.2, y + 0.2, 4.4), (0.4, -0.15, 4.4), (0.4, -0.15, 0.3)], 0.06, KUPFER_ALT, 10)
    m.kasten((0.1, 0.1, 1.2), (1.08, y - 0.4, 0.3), GUSS, 0.01, boden=True)
    m.rohr([(1.08, y - 0.4, 1.5), (1.08, y - 0.62, 1.85)], 0.02, STAHL_HELL, 8)
    m.kugel(0.045, (1.08, y - 0.64, 1.88), LACK_ROT, 10)
    # Zunderwanne links, Zange
    m.kasten((0.4, 0.5, 0.3), (-1.0, y - 0.3, 0.3), ROST, 0.01, boden=True)
    m.rohr([(-1.0, y - 0.45, 0.6), (-0.86, y - 0.1, 1.05)], 0.012, STAHL_DUNKEL, 6)
    m.fertig(verdeckung=0.8, weite=0.6, wand=0.0)


@modell
def fallhammer_baer():
    """Der Bär des Fallhammers: Stahlklotz mit Obergesenk, Führungsschuhen und Kolbenstange. Ursprung = Mitte der
    Schlagfläche unten."""
    m = Modell("fallhammer_baer")
    m.kasten((0.52, 0.46, 0.12), (0, 0, 0), STAHL_DUNKEL, 0.012, boden=True)
    m.kasten((1.3, 0.52, 0.85), (0, 0, 0.12), GUSS, 0.05, boden=True)
    m.kasten((0.7, 0.012, 0.3), (0, -0.265, 0.56), HAMMERROT, 0.004)
    for sx in (-1, 1):
        m.kasten((0.1, 0.3, 0.6), (sx * 0.64, 0, 0.25), STAHL_HELL, 0.01, boden=True)
        for zz in (0.3, 0.8):
            _niete(m, sx * 0.4, -0.262, zz, 0.022)
    m.zylinder(0.075, 2.3, (0, 0, 0.97), STAHL_HELL, 14, (0, 0, 0), 0.008)
    m.zylinder(0.13, 0.1, (0, 0, 0.97), GUSS, 14, (0, 0, 0), 0.01)
    m.fertig(verdeckung=0.5, boden=False, weite=0.4)


# --- Klangbad (Stimmlabor, Klang) ----------------------------------------------------------------------------------

@modell
def klangbad():
    """Klangbad: achteckiger Sockel, darauf die Kupferschale mit dem leuchtenden Bad, drei Stimmgabel-Arme tragen den
    Messingring, durch den der Kristall (klangbad_kristall) ins Bad taucht; an der Wand sieben Pfeifen. Mitte der Schale
    bei y = −0,75, Spiegel des Bads bei z = 1,06. 2,2 m breit, 3,1 m hoch."""
    m = Modell("klangbad")
    y = -0.75
    m.zylinder(1.0, 0.16, (0, y, 0), STAHL_DUNKEL, 8, (0, 0, 22.5), 0.02)
    m.zylinder(0.86, 0.2, (0, y, 0.16), HOLZ_DUNKEL, 8, (0, 0, 22.5), 0.02)
    m.zylinder(0.3, 0.2, (0, y, 0.36), MESSING, 16, (0, 0, 0), 0.02, radius_oben=0.2)
    # Schale: außen Kupfer, innen das Bad
    m.drehteil([(0.0, 0.52), (0.22, 0.52), (0.62, 0.7), (0.84, 0.94), (0.9, 1.1), (0.9, 1.13), (0.84, 1.13), (0.83, 1.08), (0.0, 1.07)],
               (0, y, 0), KUPFER, 32)
    m.zylinder(0.825, 0.012, (0, y, 1.05), ZWEIG, 32, (0, 0, 0), 0.0)
    m.ring(0.9, 0.022, (0, y, 1.12), MESSING, 32, 8)
    # drei Arme mit Gabelzinken, oben der Tragring
    for k in range(3):
        w = math.radians(90 + k * 120)
        cx, cy = math.cos(w), math.sin(w)
        fuss = (cx * 0.92, y + cy * 0.92, 0.36)
        m.rohr([fuss, (cx * 1.02, y + cy * 1.02, 1.3), (cx * 0.96, y + cy * 0.96, 2.2), (cx * 0.6, y + cy * 0.6, 2.72),
                (cx * 0.34, y + cy * 0.34, 2.82)], 0.03, STAHL_HELL, 10, True, 4)
        qx, qy = -cy, cx
        for s in (-1, 1):
            m.kasten((0.03, 0.03, 0.5), (cx * 1.0 + qx * s * 0.05, y + cy * 1.0 + qy * s * 0.05, 1.5), MESSING, 0.006, (0, 0, math.degrees(w)),
                     boden=True)
        m.zylinder(0.06, 0.06, fuss, MESSING, 10, (0, 0, 0), 0.01)
    m.ring(0.34, 0.028, (0, y, 2.82), MESSING, 28, 8)
    m.zylinder(0.06, 0.1, (0, y, 2.77), MESSING, 12, (0, 0, 0), 0.01)
    # Pfeifen an der Wand, auf einer Windlade
    m.kasten((2.0, 0.26, 0.5), (0, -0.14, 0), HOLZ_DUNKEL, 0.012, boden=True)
    for i in range(7):
        x = -0.84 + i * 0.28
        h = 2.5 - abs(i - 3) * 0.3
        r = 0.085 - abs(i - 3) * 0.008
        m.zylinder(r, h, (x, -0.14, 0.5), STAHL_HELL if i % 2 else MESSING, 14, (0, 0, 0), 0.006)
        m.kasten((r * 1.3, 0.02, 0.05), (x, -0.14 - r, 0.82), SCHWARZ, 0.0)
        m.zylinder(r * 0.7, 0.12, (x, -0.14, 0.42), STAHL_DUNKEL, 10, (0, 0, 0), 0.004, radius_oben=r)
    m.fertig(verdeckung=0.75, weite=0.5, wand=0.0)


@modell
def klangbad_kristall():
    """Kristall des Klangbads an seiner Stange: doppelendiger Kristall in einer Messingfassung. Ursprung = Mitte des
    Kristalls, die Stange reicht 1,5 m nach oben."""
    m = Modell("klangbad_kristall")
    kristall = Stoff("leucht-kristall", (0.35, 0.85, 1.0), 0.15, 0.0, 2.4)
    m.drehteil([(0.0, -0.36), (0.12, -0.2), (0.15, 0.0), (0.12, 0.2), (0.0, 0.36)], (0, 0, 0), kristall, 6)
    m.ring(0.155, 0.018, (0, 0, 0.0), MESSING, 12, 6)
    for k in range(3):
        w = math.radians(k * 120)
        m.rohr([(math.cos(w) * 0.155, math.sin(w) * 0.155, 0.0), (math.cos(w) * 0.1, math.sin(w) * 0.1, 0.34), (0, 0, 0.44)], 0.009, MESSING, 6)
    m.zylinder(0.014, 1.5, (0, 0, 0.44), STAHL_HELL, 8, (0, 0, 0), 0.002)
    m.fertig(verdeckung=0.3, boden=False, weite=0.2)


# --- Blutwäsche (Lazarett, Blut) -----------------------------------------------------------------------------------

@modell
def blutwaesche():
    """Blutwäsche: emaillierter Schrank, darauf drei Glaszylinder (der Saft darin ist ein eigenes Teil, blutwaesche_saft,
    bei x = −0,6 / 0 / 0,6, y = −0,5, z = 1,1), Rückwand mit Uhren, Sammelrohr und Schläuchen, rechts der Sockel für den
    Blasebalg (blutwaesche_balg bei x = 0,98, y = −0,95, z = 0,62). 2,3 m breit, 2,7 m hoch."""
    m = Modell("blutwaesche")
    m.kasten((2.3, 0.8, 0.08), (0, -0.5, 0), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((1.7, 0.72, 0.94), (-0.26, -0.5, 0.08), EMAIL_WEISS, 0.03, boden=True)
    m.kasten((1.76, 0.78, 0.05), (-0.26, -0.5, 1.02), CHROM, 0.012, boden=True)
    # Türen mit Griffen, grünes Kreuz
    for i in range(2):
        x = -0.68 + i * 0.84
        m.kasten((0.78, 0.012, 0.74), (x, -0.866, 0.52), EMAIL_WEISS, 0.012)
        m.zylinder(0.012, 0.16, (x + 0.3 - i * 0.6, -0.89, 0.44), CHROM, 8, (0, 0, 0), 0.003)
    m.kasten((0.2, 0.008, 0.06), (-0.26, -0.876, 0.88), LAMPE_GRUEN, 0.0)
    m.kasten((0.06, 0.008, 0.2), (-0.26, -0.876, 0.88), LAMPE_GRUEN, 0.0)
    # drei Glaszylinder mit Messingkappen
    for x in (-0.86, -0.26, 0.34):
        m.zylinder(0.19, 0.05, (x, -0.5, 1.07), MESSING, 20, (0, 0, 0), 0.01)
        m.zylinder(0.17, 1.02, (x, -0.5, 1.1), SAFT_GLAS, 20, (0, 0, 0), 0.0)
        m.zylinder(0.19, 0.06, (x, -0.5, 2.1), MESSING, 20, (0, 0, 0), 0.01)
        m.zylinder(0.03, 0.1, (x, -0.5, 2.16), CHROM, 8, (0, 0, 0), 0.004)
        m.rohr([(x, -0.5, 2.24), (x, -0.3, 2.42), (x, -0.1, 2.42)], 0.022, GUMMI, 8, True, 3)
        for k in range(3):
            w = math.radians(k * 120 + 30)
            m.zylinder(0.012, 1.02, (x + math.cos(w) * 0.2, -0.5 + math.sin(w) * 0.2, 1.1), CHROM, 6, (0, 0, 0), 0.0)
    # Rückwand, Sammelrohr, Uhren, Tropfflasche
    m.kasten((2.3, 0.06, 1.62), (0, -0.03, 1.07), EMAIL_WEISS, 0.012, boden=True)
    m.rohr([(-1.05, -0.1, 2.42), (1.05, -0.1, 2.42)], 0.04, CHROM, 10)
    _uhr(m, -0.56, -0.06, 1.78, 0.13)
    _uhr(m, 0.04, -0.06, 1.78, 0.13)
    m.kasten((0.42, 0.012, 0.1), (-0.26, -0.066, 1.42), MESSING, 0.004)
    m.rohr([(0.72, -0.5, 1.07), (0.72, -0.5, 2.6), (0.92, -0.5, 2.6)], 0.014, CHROM, 8)
    m.zylinder(0.07, 0.24, (0.92, -0.5, 2.3), SAFT_GLAS, 12, (0, 0, 0), 0.01)
    m.zylinder(0.03, 0.06, (0.92, -0.5, 2.54), GUMMI, 8)
    # Sockel des Blasebalgs mit Gestänge
    m.kasten((0.5, 0.5, 0.62), (0.98, -0.95, 0), EMAIL_WEISS, 0.03, boden=True)
    m.kasten((0.56, 0.56, 0.04), (0.98, -0.95, 0.58), CHROM, 0.01, boden=True)
    m.rohr([(0.98, -0.72, 0.3), (0.98, -0.5, 0.3), (0.6, -0.5, 0.5)], 0.03, GUMMI, 8, True, 3)
    for sx in (-1, 1):
        m.zylinder(0.014, 0.75, (0.98 + sx * 0.23, -0.95, 0.62), CHROM, 6, (0, 0, 0), 0.0)
    m.kasten((0.54, 0.06, 0.03), (0.98, -0.95, 1.37), CHROM, 0.008, boden=True)
    m.fertig(verdeckung=0.75, weite=0.5, wand=0.0)


@modell
def blutwaesche_saft():
    """Der Saft in einem Glaszylinder der Blutwäsche: glimmende Säule, 1 m hoch, Ursprung = Mitte der Unterseite (Godot
    staucht sie beim Pumpen), oben ein dunkler Kolbenboden."""
    m = Modell("blutwaesche_saft")
    m.zylinder(0.15, 0.96, (0, 0, 0), ZWEIG, 16, (0, 0, 0), 0.0)
    m.zylinder(0.158, 0.04, (0, 0, 0.96), GUMMI, 16, (0, 0, 0), 0.006)
    m.fertig(verdeckung=0.0, boden=False)


@modell
def blutwaesche_balg():
    """Blasebalg der Blutwäsche: sechs Falten aus Gummi mit Messingdeckel. Ursprung = Mitte der Unterseite, 0,7 m hoch
    (Godot staucht ihn im Takt)."""
    m = Modell("blutwaesche_balg")
    for i in range(6):
        z0 = i * 0.11
        m.drehteil([(0.0, z0), (0.13, z0), (0.2, z0 + 0.055), (0.13, z0 + 0.11), (0.0, z0 + 0.11)], (0, 0, 0), GUMMI, 16)
    m.zylinder(0.21, 0.04, (0, 0, 0.66), MESSING, 16, (0, 0, 0), 0.008)
    m.fertig(verdeckung=0.4, boden=False, weite=0.2)


# --- Zündkammer (Kristallreaktor, Glut) ----------------------------------------------------------------------------

@modell
def zuendkammer():
    """Zündkammer: liegender Gusskessel auf zwei Sätteln, vorn die Tür mit Bullauge (glüht in der Zweigfarbe) und der Nabe
    für das Handrad (zuendkammer_rad bei y = −1,33, z = 0,98), oben zwei Porzellanstützer mit Kupferkugeln (Funkenstrecke
    zwischen x = ±0,2 bei z = 2,86), hinten der Abzug. 2,1 m breit, 3,5 m hoch."""
    m = Modell("zuendkammer")
    y = -0.65
    m.kasten((2.1, 1.25, 0.3), (0, y, 0), SOCKEL, 0.03, boden=True)
    for yy in (-1.0, -0.3):
        m.kasten((1.5, 0.2, 0.36), (0, yy, 0.3), GUSS, 0.02, boden=True)
    # Kessel (Achse nach vorn), Spannringe, Nietenreihen
    m.zylinder(0.82, 1.16, (0, -0.06, 1.28), GUSS, 32, (90, 0, 0), 0.04)
    for yy in (-0.25, -0.65, -1.05):
        m.ring(0.83, 0.03, (0, yy, 1.28), STAHL_DUNKEL, 32, 6, (90, 0, 0))
    for k in range(16):
        w = math.radians(k * 22.5)
        m.zylinder(0.022, 0.03, (math.cos(w) * 0.7, -1.22, 1.28 + math.sin(w) * 0.7), STAHL_HELL, 6, (90, 0, 0), 0.004)
    # Tür: Scheibe mit Bullauge oben, Nabe für das Handrad unten, Scharniere links
    m.zylinder(0.62, 0.07, (0, -1.22, 1.28), BRECHER, 28, (90, 0, 0), 0.02)
    m.zylinder(0.21, 0.03, (0, -1.29, 1.58), ZWEIG, 20, (90, 0, 0), 0.0)
    m.ring(0.225, 0.03, (0, -1.3, 1.58), MESSING, 20, 8, (90, 0, 0))
    m.zylinder(0.07, 0.1, (0, -1.29, 0.98), STAHL_HELL, 12, (90, 0, 0), 0.01)
    for zz in (1.05, 1.5):
        m.kasten((0.16, 0.08, 0.1), (-0.66, -1.24, zz), GUSS, 0.012)
    # Porzellanstützer mit Kupferkugeln, schräg zueinander
    for sx in (-1, 1):
        profil = [(0.0, 0.0), (0.1, 0.0), (0.1, 0.06)]
        for i in range(5):
            z0 = 0.06 + i * 0.13
            profil += [(0.06, z0 + 0.02), (0.115, z0 + 0.08), (0.06, z0 + 0.13)]
        profil += [(0.04, 0.74), (0.0, 0.74)]
        m.drehteil(profil, (sx * 0.5, y, 2.06), PORZELLAN, 14, (0, -sx * 22, 0))
        m.rohr([(sx * 0.23, y, 2.74), (sx * 0.2, y, 2.86)], 0.016, KUPFER, 8)
        m.kugel(0.065, (sx * 0.2, y, 2.86), KUPFER, 12)
        m.kasten((0.3, 0.3, 0.06), (sx * 0.5, y, 2.04), GUSS, 0.012)
    # Abzug nach hinten oben, Zuleitungen
    m.rohr([(0, -0.3, 2.05), (0, -0.2, 2.6), (0, -0.16, 3.5)], 0.15, STAHL_DUNKEL, 14, True, 3)
    m.ring(0.17, 0.025, (0, -0.16, 3.3), STAHL, 14, 6)
    for sx in (-1, 1):
        m.rohr([(sx * 0.5, y, 2.1), (sx * 0.95, y, 1.9), (sx * 0.95, y + 0.4, 0.3)], 0.035, GUMMI, 8, True, 3)
    m.kasten((0.5, 0.012, 0.16), (0.72, -1.262, 0.75), WARN, 0.004)
    m.fertig(verdeckung=0.8, weite=0.6, wand=0.0)


@modell
def zuendkammer_rad():
    """Handrad der Zündkammer: Kranz, vier Speichen, Nabe, ein Kurbelgriff. Ursprung = Mitte, Achse längs y."""
    m = Modell("zuendkammer_rad")
    m.ring(0.3, 0.024, (0, 0, 0), STAHL_HELL, 28, 8, (90, 0, 0))
    for k in range(4):
        w = k * 90
        m.zylinder(0.014, 0.3, (0, 0, 0), STAHL_HELL, 8, (0, w, 0), 0.0)
    m.zylinder(0.06, 0.07, (0, 0.035, 0), STAHL_DUNKEL, 12, (90, 0, 0), 0.01)
    m.zylinder(0.018, 0.1, (0.3, 0, 0), LACK_ROT, 8, (90, 0, 0), 0.004)
    m.fertig(verdeckung=0.2, boden=False, weite=0.15)


# --- Umformer (Turbinenhalle, Strom) -------------------------------------------------------------------------------

@modell
def umformer():
    """Umformer: Grundplatte mit zwei Lagerböcken, dazwischen das Joch mit vier Feldspulen (der Läufer umformer_laeufer
    dreht bei y = −0,7, z = 1,15 um die x-Achse), dahinter die Schiefertafel mit Uhren, Sicherungen und den Fassungen
    der fünf Birnen (umformer_birne bei x = −0,8 … 0,8, y = −0,12, z = 3,0; der Hebel umformer_hebel bei x = 0,75,
    y = −0,1, z = 2,15). 2,3 m breit, 3,4 m hoch."""
    m = Modell("umformer")
    y = -0.7
    m.kasten((2.3, 1.2, 0.22), (0, y, 0), GUSS, 0.03, boden=True)
    for sx in (-1, 1):
        # Lagerbock mit Lagerschale und Ölglas
        m.kasten((0.26, 0.56, 0.7), (sx * 0.92, y, 0.22), MASCHINE, 0.03, boden=True)
        m.zylinder(0.17, 0.3, (sx * 0.92 - 0.15, y, 1.15), MASCHINE, 16, (0, 90, 0), 0.02)
        m.zylinder(0.035, 0.09, (sx * 0.92, y, 1.32), SAFT_GLAS, 8, (0, 0, 0), 0.004)
        m.zylinder(0.04, 0.02, (sx * 0.92, y, 1.41), MESSING, 8, (0, 0, 0), 0.004)
    # Joch: Ring um den Läufer, vier Feldspulen, Füße
    m.ring(0.72, 0.09, (-0.2, y, 1.15), MASCHINE, 32, 10, (0, 90, 0))
    for k in range(4):
        w = math.radians(45 + k * 90)
        m.kasten((0.42, 0.24, 0.16), (-0.2, y + math.cos(w) * 0.6, 1.15 + math.sin(w) * 0.6), KUPFER, 0.03, (45 + k * 90 - 90, 0, 0))
    for sy in (-1, 1):
        m.kasten((0.4, 0.14, 0.36), (-0.2, y + sy * 0.6, 0.22), MASCHINE, 0.02, boden=True)
    # Bürstenbrücke am Stromwender
    m.ring(0.36, 0.03, (0.52, y, 1.15), STAHL_DUNKEL, 20, 6, (0, 90, 0))
    for k in range(4):
        w = math.radians(k * 90)
        m.kasten((0.1, 0.07, 0.07), (0.52, y + math.cos(w) * 0.33, 1.15 + math.sin(w) * 0.33), KUPFER_ALT, 0.008, (k * 90, 0, 0))
    # Schiefertafel an der Wand: Rahmen, Uhren, Sicherungen, Fassungen, Sammelschienen
    m.kasten((2.3, 0.07, 1.7), (0, -0.035, 1.65), MARMOR_TAFEL, 0.01, boden=True)
    for sx in (-1, 1):
        m.kasten((0.07, 0.1, 3.35), (sx * 1.115, -0.05, 0), STAHL_DUNKEL, 0.012, boden=True)
    _uhr(m, -0.7, -0.07, 2.45, 0.15)
    _uhr(m, -0.25, -0.07, 2.45, 0.15)
    for i in range(4):
        m.zylinder(0.035, 0.16, (-0.82 + i * 0.2, -0.1, 1.92), PORZELLAN, 10, (0, 0, 0), 0.008)
        m.kasten((0.08, 0.03, 0.02), (-0.82 + i * 0.2, -0.09, 1.9), KUPFER, 0.004)
    for i in range(5):
        x = -0.8 + i * 0.4
        m.zylinder(0.05, 0.07, (x, -0.07, 3.0), PORZELLAN, 12, (90, 0, 0), 0.01)
    for zz in (2.78, 2.7):
        m.kasten((1.9, 0.02, 0.035), (0, -0.085, zz), KUPFER, 0.004)
    m.kasten((0.2, 0.05, 0.5), (0.75, -0.085, 1.85), PORZELLAN, 0.01, boden=True)
    for zz in (1.93, 2.27):
        m.kasten((0.09, 0.06, 0.05), (0.75, -0.11, zz), KUPFER, 0.008)
    m.kasten((0.5, 0.012, 0.1), (0.35, -0.076, 3.22), MESSING, 0.004)
    # Kabel von der Tafel zur Maschine
    for x in (-0.5, 0.52):
        m.rohr([(x, -0.1, 1.7), (x, -0.25, 1.3), (x, y + 0.5, 0.3)], 0.03, GUMMI, 8, True, 3)
    m.fertig(verdeckung=0.8, weite=0.6, wand=0.0)


@modell
def umformer_laeufer():
    """Läufer des Umformers: Welle, Ankertrommel mit Nuten (helle Stäbe, damit man die Drehung sieht), Stromwender aus
    Kupferlamellen, Lüfterrad. Ursprung = Mitte der Welle, Achse längs x; die Trommel sitzt bei x = −0,2."""
    m = Modell("umformer_laeufer")
    m.zylinder(0.06, 2.0, (-1.0, 0, 0), STAHL_HELL, 12, (0, 90, 0), 0.006)
    m.zylinder(0.5, 0.62, (-0.51, 0, 0), KUPFER_ALT, 28, (0, 90, 0), 0.02)
    for k in range(14):
        w = math.radians(k * 360 / 14)
        m.kasten((0.6, 0.05, 0.03), (-0.2, math.cos(w) * 0.5, math.sin(w) * 0.5), STAHL_HELL if k % 2 else KUPFER, 0.006,
                 (math.degrees(w) - 90, 0, 0))
    m.zylinder(0.27, 0.32, (0.36, 0, 0), KUPFER, 24, (0, 90, 0), 0.01)
    for k in range(12):
        w = math.radians(k * 30)
        m.kasten((0.3, 0.012, 0.012), (0.52, math.cos(w) * 0.27, math.sin(w) * 0.27), STAHL_DUNKEL, 0.0, (math.degrees(w) - 90, 0, 0))
    for k in range(6):
        w = math.radians(k * 60)
        m.kasten((0.03, 0.12, 0.3), (-0.6, math.cos(w) * 0.3, math.sin(w) * 0.3), STAHL, 0.006, (math.degrees(w) - 90, 0, 0))
    m.fertig(verdeckung=0.3, boden=False, weite=0.3)


@modell
def umformer_hebel():
    """Messerschalter des Umformers: zwei Kupfermesser mit Quersteg und Porzellangriff. Ursprung = Drehpunkt unten, die
    Messer zeigen nach oben (eingelegt); zum Ausschalten kippt Godot ihn nach vorn."""
    m = Modell("umformer_hebel")
    for sx in (-1, 1):
        m.kasten((0.012, 0.035, 0.36), (sx * 0.035, -0.02, 0), KUPFER, 0.003, boden=True)
    m.kasten((0.1, 0.03, 0.03), (0, -0.02, 0.36), GUMMI, 0.006)
    m.zylinder(0.022, 0.14, (0, -0.03, 0.36), PORZELLAN, 10, (90, 0, 0), 0.006)
    m.kugel(0.03, (0, -0.18, 0.36), GUMMI, 10)
    m.fertig(verdeckung=0.2, boden=False, weite=0.1)


@modell
def umformer_birne():
    """Glühbirne an der Tafel des Umformers (jede leuchtet einzeln): Kolben nach vorn, Ursprung = Fassung."""
    m = Modell("umformer_birne")
    m.zylinder(0.03, 0.04, (0, 0, 0), MESSING, 10, (90, 0, 0), 0.004)
    m.drehteil([(0.0, 0.0), (0.03, 0.0), (0.06, 0.07), (0.05, 0.12), (0.0, 0.14)], (0, -0.04, 0), ZWEIG, 12, (90, 0, 0))
    m.fertig(verdeckung=0.0, boden=False)


# --- Lampenkarussell (Kaue, Schatten) ------------------------------------------------------------------------------

@modell
def lampenkarussell():
    """Lampenkarussell der Lampenstube: Füllbank an der Wand mit Karbidtrommeln, Trichter und Lampenteilen, davor die
    Säule mit Getriebekasten; das Rad mit den Lampen (lampenkarussell_rad) dreht bei y = −0,8, z = 2,45 um die Säule.
    2,2 m breit, 2,6 m hoch."""
    m = Modell("lampenkarussell")
    # Füllbank
    m.kasten((2.2, 0.5, 0.06), (0, -0.27, 0.86), GRUBENHOLZ, 0.012, boden=True)
    for sx in (-1, 1):
        m.kasten((0.08, 0.44, 0.86), (sx * 1.02, -0.27, 0), GRUBENHOLZ, 0.01, boden=True)
    m.kasten((2.0, 0.03, 0.5), (0, -0.06, 0.3), GRUBENHOLZ, 0.008, boden=True)
    m.kasten((2.2, 0.04, 1.2), (0, -0.02, 0.95), HOLZ_DUNKEL, 0.008, boden=True)
    for i, x in enumerate((-0.8, -0.4)):
        m.zylinder(0.17, 0.46, (x, -0.28, 0.92), LACK_GRAU if i else LACK_GELB, 16, (0, 0, 0), 0.015)
        m.ring(0.172, 0.012, (x, -0.28, 1.2), STAHL_DUNKEL, 16, 5)
        m.zylinder(0.05, 0.03, (x, -0.28, 1.38), STAHL_DUNKEL, 8)
    m.drehteil([(0.0, 0.0), (0.02, 0.0), (0.02, 0.1), (0.12, 0.24), (0.12, 0.26), (0.0, 0.26)], (0.05, -0.3, 0.92), STAHL_HELL, 12)
    # drei zerlegte Lampen auf der Bank, Haken mit Marken an der Rückwand
    for i, x in enumerate((0.42, 0.66, 0.9)):
        m.zylinder(0.05, 0.1, (x, -0.3, 0.92), MESSING, 12, (0, 0, 0), 0.008)
        if i != 1:
            m.zylinder(0.042, 0.09, (x, -0.3, 1.02), SAFT_GLAS, 12, (0, 0, 0), 0.0)
            m.zylinder(0.05, 0.03, (x, -0.3, 1.11), MESSING, 12, (0, 0, 0), 0.006)
    for i in range(9):
        x = -0.9 + i * 0.225
        m.kasten((0.01, 0.04, 0.01), (x, -0.06, 1.86), STAHL_DUNKEL, 0.0)
        if i % 3 != 1:
            m.zylinder(0.035, 0.005, (x, -0.065, 1.79), MESSING, 8, (90, 0, 0), 0.0)
    # Säule mit Fuß und Getriebekasten, oben das Lager
    y = -0.8
    m.zylinder(0.36, 0.07, (0, y, 0), GUSS, 20, (0, 0, 0), 0.015)
    m.zylinder(0.07, 2.38, (0, y, 0.07), STAHL_DUNKEL, 14, (0, 0, 0), 0.006)
    m.kasten((0.36, 0.3, 0.36), (0, y, 0.07), MASCHINE, 0.02, boden=True)
    m.zylinder(0.09, 0.12, (0.2, y, 0.25), STAHL_HELL, 12, (0, 90, 0), 0.01)
    m.zylinder(0.12, 0.08, (0, y, 2.37), GUSS, 14, (0, 0, 0), 0.01)
    m.fertig(verdeckung=0.75, weite=0.5, wand=0.0)


@modell
def lampenkarussell_rad():
    """Das Rad des Lampenkarussells: Nabe, sechs Speichen, Kranz mit acht Haken, an jedem hängt eine Grubenlampe (Topf
    aus Messing, Glas glimmt in der Zweigfarbe, Schutzkorb, Haken). Ursprung = Mitte der Nabe, Achse z."""
    m = Modell("lampenkarussell_rad")
    m.zylinder(0.1, 0.1, (0, 0, -0.05), GUSS, 14, (0, 0, 0), 0.01)
    m.ring(0.7, 0.02, (0, 0, 0), STAHL_DUNKEL, 32, 6)
    for k in range(6):
        w = math.radians(k * 60)
        m.rohr([(0, 0, 0), (math.cos(w) * 0.7, math.sin(w) * 0.7, 0)], 0.012, STAHL_DUNKEL, 6)
    for k in range(8):
        w = math.radians(k * 45 + 22.5)
        x, y = math.cos(w) * 0.7, math.sin(w) * 0.7
        m.rohr([(x, y, 0), (x, y, -0.1), (x + 0.02, y, -0.13), (x, y, -0.16)], 0.006, STAHL_HELL, 6)
        # Lampe: Bügel, Deckel, Glas mit Korbstäben, Topf
        m.ring(0.03, 0.005, (x, y, -0.19), STAHL_HELL, 10, 4, (90, 0, math.degrees(w)))
        m.zylinder(0.05, 0.035, (x, y, -0.255), MESSING, 12, (0, 0, 0), 0.008, radius_oben=0.03)
        m.zylinder(0.04, 0.1, (x, y, -0.355), ZWEIG, 12, (0, 0, 0), 0.0)
        for j in range(4):
            a = math.radians(j * 90 + 45)
            m.zylinder(0.004, 0.1, (x + math.cos(a) * 0.046, y + math.sin(a) * 0.046, -0.355), STAHL_HELL, 4, (0, 0, 0), 0.0)
        m.zylinder(0.052, 0.11, (x, y, -0.465), MESSING, 12, (0, 0, 0), 0.01)
    m.fertig(verdeckung=0.2, boden=False, weite=0.15)


# --- Schichtmarken (Füllort) ---------------------------------------------------------------------------------------

@modell
def markenbrett():
    """Brett für die sechs Schichtmarken neben der Markentafel: dunkles Holz im Rahmen, Messingschild oben, sechs Haken
    (x = −0,875 + i · 0,35, z = 1,56, 6 cm vor der Wand) und unter jedem ein Emailleschild für den Namen. An der Wand
    (Rückseite y = 0), 2,3 m breit, Unterkante 1,0 m."""
    m = Modell("markenbrett")
    m.kasten((2.3, 0.04, 0.86), (0, -0.02, 1.0), HOLZ_DUNKEL, 0.006, boden=True)
    for sx in (-1, 1):
        m.kasten((0.07, 0.07, 0.96), (sx * 1.15, -0.035, 0.95), HOLZ, 0.012, boden=True)
    for zz in (0.97, 1.87):
        m.kasten((2.37, 0.075, 0.07), (0, -0.037, zz), HOLZ, 0.012)
    m.kasten((2.5, 0.13, 0.04), (0, -0.065, 1.925), HOLZ, 0.01)
    m.kasten((1.0, 0.012, 0.1), (0, -0.046, 1.76), MESSING, 0.006)
    for sx in (-1, 1):
        _niete(m, sx * 0.46, -0.052, 1.76, 0.009, STAHL_DUNKEL)
    for i in range(6):
        x = -0.875 + i * 0.35
        m.kasten((0.2, 0.01, 0.022), (x, -0.045, 1.6), STAHL_DUNKEL, 0.0)
        m.rohr([(x, -0.04, 1.6), (x, -0.07, 1.585), (x, -0.07, 1.555), (x, -0.058, 1.548)], 0.006, STAHL_HELL, 6)
        m.kasten((0.3, 0.008, 0.085), (x, -0.044, 1.13), EMAIL_WEISS, 0.004)
        for sx in (-1, 1):
            _niete(m, x + sx * 0.13, -0.048, 1.13, 0.006, STAHL_DUNKEL)
    m.fertig(verdeckung=0.6, boden=False, weite=0.3, wand=0.0)


@modell
def grubenmarke():
    """Schichtmarke: große Messingscheibe mit Rand, Loch und einem Emaillering in der Farbe der Rolle (farbe-emaille,
    eigen), dazu ein Lederriemen. Ursprung = das Loch, an dem sie am Haken hängt; die Scheibe hängt nach unten und zeigt
    nach −y. 15 cm Durchmesser (größer als echte Marken, damit man sie liest)."""
    m = Modell("grubenmarke")
    mz = -0.062
    m.zylinder(0.075, 0.008, (0, 0.004, mz), MESSING, 28, (90, 0, 0), 0.002)
    m.ring(0.07, 0.006, (0, -0.004, mz), MESSING, 28, 6, (90, 0, 0))
    m.ring(0.053, 0.005, (0, -0.0045, mz), EMAILLE, 28, 6, (90, 0, 0))
    m.ring(0.011, 0.004, (0, -0.004, 0.0), STAHL_DUNKEL, 10, 5, (90, 0, 0))
    m.rohr([(-0.008, 0.002, 0.0), (-0.016, 0.002, 0.03), (0.0, 0.002, 0.05), (0.016, 0.002, 0.03), (0.008, 0.002, 0.0)], 0.004,
           Stoff("leder", (0.2, 0.11, 0.06), 0.6), 5, False, 2)
    m.fertig(verdeckung=0.1, boden=False, weite=0.05)


# --- Trichter und Dinge (Fertigen: Kristall rein, Ding raus) ------------------------------------------------------

@modell
def maschine_trichter():
    """Trichter für Rohkristalle, der an der Außenseite der Ausgabe steht: genieteter Blechtrichter mit Messingrand
    (Rand bei z = 1,42), Schauglas am Hals, darunter ein Mahlkasten mit Kurbel auf einem Rohrständer, Schlauch zur
    Maschine. Ursprung = Fuß des Ständers; ragt ±0,22 m in x, damit er auf beiden Seiten des Pults passt."""
    m = Modell("maschine_trichter")
    # Fußplatte und Ständer
    m.kasten((0.3, 0.3, 0.03), (0, 0, 0), STAHL_DUNKEL, 0.006, boden=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            _niete(m, sx * 0.11, sy * 0.11, 0.032, 0.012, STAHL_HELL, (0, 0, 0))
    m.zylinder(0.035, 0.8, (0, 0, 0.03), PULTLACK, 12, (0, 0, 0), 0.004)
    # Mahlkasten mit Kurbel und Schauglas
    m.kasten((0.2, 0.18, 0.2), (0, 0, 0.8), PULTLACK, 0.01, boden=True)
    m.kasten((0.16, 0.012, 0.12), (0, -0.092, 0.86), STAHL_DUNKEL, 0.003)
    m.kasten((0.1, 0.008, 0.06), (0, -0.1, 0.89), ZWEIG, 0.002)
    m.zylinder(0.03, 0.04, (0.1, 0, 0.9), STAHL, 10, (0, 90, 0), 0.003)
    m.kasten((0.016, 0.016, 0.12), (0.125, 0, 0.95), STAHL_HELL, 0.003)
    m.zylinder(0.014, 0.06, (0.125, 0, 1.01), HOLZ_DUNKEL, 8, (0, 90, 0), 0.003)
    # Hals mit Schauglas und Trichter
    m.zylinder(0.055, 0.18, (0, 0, 1.0), STAHL, 14, (0, 0, 0), 0.004)
    m.zylinder(0.04, 0.1, (0, -0.02, 1.04), ZWEIG, 10, (0, 0, 0), 0.0)
    m.ring(0.056, 0.008, (0, 0, 1.03), MESSING, 14, 6)
    m.ring(0.056, 0.008, (0, 0, 1.15), MESSING, 14, 6)
    m.drehteil([(0.05, 1.17), (0.07, 1.2), (0.16, 1.34), (0.2, 1.4), (0.205, 1.42), (0.19, 1.42), (0.15, 1.36),
                (0.06, 1.21), (0.0, 1.2)], (0, 0, 0), STAHL, 16)
    m.ring(0.2, 0.012, (0, 0, 1.42), MESSING, 20, 6)
    for k in range(8):
        w = k * math.tau / 8
        _niete(m, math.cos(w) * 0.18, math.sin(w) * 0.18, 1.37, 0.008, STAHL_HELL, (0, 0, 0))
    # ein paar Rohkristalle im Trichter
    from grube import KRISTALL, _kristall as kristall
    from mathutils import Vector
    for v in ((0.04, 0.02, 1.0), (-0.05, 0.03, 0.85), (0.01, -0.05, 0.7)):
        kristall(m, Vector((v[0], v[1], 1.24)), Vector((v[0], v[1], v[2])), 0.1, 0.02, KRISTALL)
    # Schlauch nach hinten zur Maschine
    m.rohr([(0, 0.09, 0.86), (0, 0.2, 0.82), (0, 0.26, 0.6), (0, 0.26, 0.04)], 0.025, GUMMI, 8)
    m.fertig(verdeckung=0.5, boden=True, weite=0.3)


def _ding_brett(m: Modell, b: float, t: float) -> None:
    """Filzunterlage, auf der ein Ding im Fach liegt (b × t)."""
    m.kasten((b, t, 0.008), (0, 0, 0), Stoff("stoff-filz", (0.16, 0.2, 0.17), 1.0), 0.002, boden=True)


@modell
def ding_patronen():
    """Kristallpatronen: offene Holzschachtel mit zwölf Messingpatronen, deren Spitzen in der Zweigfarbe glimmen.
    Liegt im mittleren Fach der Ausgabe (Ursprung = Mitte der Unterseite, Fach ist 0,54 × 0,36)."""
    m = Modell("ding_patronen")
    _ding_brett(m, 0.34, 0.2)
    m.kasten((0.3, 0.16, 0.05), (0, 0, 0.008), HOLZ_KISTE, 0.004, boden=True)
    m.kasten((0.28, 0.14, 0.01), (0, 0, 0.05), SCHWARZ, 0.0, boden=True)
    for i in range(6):
        for k in range(2):
            x, y = -0.11 + i * 0.044, -0.03 + k * 0.06
            m.zylinder(0.011, 0.05, (x, y, 0.035), MESSING, 10, (0, 0, 0), 0.002)
            m.drehteil([(0.0105, 0.085), (0.009, 0.1), (0.004, 0.115), (0.0, 0.118)], (x, y, 0), ZWEIG, 8)
    m.kasten((0.3, 0.012, 0.04), (0, 0.085, 0.07), HOLZ_KISTE, 0.003, (-60, 0, 0))   # Deckel aufgeklappt
    m.fertig(verdeckung=0.4, weite=0.1)


@modell
def ding_kern():
    """Resonanzkern: glimmender Kristall in einem Käfig aus Messingbändern, der in einer Holzwiege liegt."""
    m = Modell("ding_kern")
    _ding_brett(m, 0.26, 0.2)
    m.kasten((0.16, 0.12, 0.03), (0, 0, 0.008), HOLZ_DUNKEL, 0.006, boden=True)
    m.kugel(0.05, (0, 0, 0.09), ZWEIG, 12)
    for w in (0, 60, 120):
        m.ring(0.058, 0.005, (0, 0, 0.09), MESSING, 18, 6, (90, 0, w))
    m.ring(0.058, 0.005, (0, 0, 0.09), MESSING, 18, 6)
    m.zylinder(0.012, 0.02, (0, 0, 0.148), STAHL, 8, (0, 0, 0), 0.002)
    m.fertig(verdeckung=0.4, weite=0.1)


@modell
def ding_ampulle():
    """Blutampulle: Glasröhre mit leuchtendem Saft zwischen zwei Messingkappen, Nadel an einem Ende, in einer Polsterschale."""
    m = Modell("ding_ampulle")
    _ding_brett(m, 0.34, 0.16)
    m.polster((0.3, 0.1, 0.03), (0, 0, 0.008), Stoff("stoff-polster", (0.45, 0.42, 0.36), 0.9), 4.0)
    m.zylinder(0.024, 0.18, (-0.09, 0, 0.065), SAFT_GLAS, 14, (0, 90, 0), 0.0)
    m.zylinder(0.018, 0.17, (-0.085, 0, 0.065), ZWEIG, 12, (0, 90, 0), 0.0)
    for x in (-0.11, 0.09):
        m.zylinder(0.027, 0.025, (x, 0, 0.065), MESSING, 14, (0, 90, 0), 0.003)
    m.zylinder(0.004, 0.05, (0.115, 0, 0.065), CHROM, 6, (0, 90, 0), 0.0)
    m.fertig(verdeckung=0.4, weite=0.1)


@modell
def ding_ladung():
    """Sprengladung: drei Sprengpatronen im Bündel, mit Leinengurt geschnürt, Zündkapsel mit glimmender Lunte."""
    m = Modell("ding_ladung")
    _ding_brett(m, 0.34, 0.2)
    for i, (y, z) in enumerate(((-0.04, 0.04), (0.04, 0.04), (0.0, 0.105))):
        m.zylinder(0.035, 0.24, (-0.12, y, z), Stoff("papier-ladung", (0.55, 0.18, 0.1), 0.8), 14, (0, 90, 0), 0.006)
    for x in (-0.06, 0.06):
        m.ring(0.068, 0.008, (x, 0, 0.065), Stoff("stoff-gurt", (0.48, 0.42, 0.3), 0.95), 18, 6, (0, 90, 0))
    m.kasten((0.04, 0.03, 0.03), (0.135, 0, 0.09), MESSING, 0.004, boden=True)
    m.rohr([(0.15, 0, 0.11), (0.17, 0.02, 0.13), (0.16, 0.05, 0.14)], 0.004, Stoff("stoff-lunte", (0.25, 0.22, 0.18), 0.9), 6)
    m.kugel(0.008, (0.16, 0.05, 0.14), ZWEIG, 8)
    m.fertig(verdeckung=0.4, weite=0.1)


@modell
def ding_kondensator():
    """Kondensator: Porzellankörper mit Rippen, zwei Messingklemmen, ein Leuchtband in der Zweigfarbe."""
    m = Modell("ding_kondensator")
    _ding_brett(m, 0.3, 0.18)
    m.zylinder(0.05, 0.2, (-0.1, 0, 0.058), PORZELLAN, 18, (0, 90, 0), 0.008)
    for x in (-0.07, -0.03, 0.03, 0.07):
        m.ring(0.052, 0.006, (x, 0, 0.058), PORZELLAN, 18, 6, (0, 90, 0))
    m.ring(0.052, 0.007, (0.0, 0, 0.058), ZWEIG, 18, 6, (0, 90, 0))
    for sx in (-1, 1):
        m.zylinder(0.03, 0.02, (sx * 0.1 - (0.02 if sx > 0 else 0), 0, 0.058), MESSING, 12, (0, 90, 0), 0.003)
        m.zylinder(0.008, 0.04, (sx * 0.115 - 0.02, 0, 0.058), STAHL_HELL, 8, (0, 90, 0), 0.002)
    m.fertig(verdeckung=0.4, weite=0.1)


@modell
def ding_russbeutel():
    """Rußbeutel: Lederbeutel, oben zugeschnürt, ein Hauch Ruß quillt heraus; daneben ein Lappen."""
    m = Modell("ding_russbeutel")
    _ding_brett(m, 0.3, 0.2)
    m.polster((0.14, 0.12, 0.09), (-0.02, 0, 0.008), LEDER, 2.6, 8, bauch=0.01)
    m.zylinder(0.03, 0.03, (0.06, 0, 0.05), LEDER, 10, (0, 90, 0), 0.004)
    m.ring(0.03, 0.005, (0.065, 0, 0.05), Stoff("stoff-kordel", (0.4, 0.33, 0.22), 0.95), 12, 6, (0, 90, 0))
    m.polster((0.05, 0.05, 0.03), (0.1, 0, 0.035), SCHWARZ, 2.2)
    m.kasten((0.12, 0.1, 0.01), (0.07, 0.04, 0.008), Stoff("stoff-lappen", (0.2, 0.19, 0.18), 1.0), 0.002, (0, 0, 20), boden=True)
    m.fertig(verdeckung=0.4, weite=0.1)
