"""Requisiten für die Aufwertung der Zeche-Räume (Paket 9 „Langzeitspaß“, maps/bunker/zeche/).

Werkschutz: Brustwehr (Betonfertigteil mit Panzerschild), Wasserwerfer des alten Werkschutzes (Stand, Drehteil, Rohr),
Wassertank mit Schauglas, Überwachungskamera (Halter und Kopf), Wandflutlicht, Schlüsselbrett, Wappen.
Waffenkammer: Schießbahn mit Klappscheiben (Fuß, Zombie, Kumpel), Kugelfang, Schützenstand mit Startpult, Hochblende,
Anzeigetafel, Ampel und Bestentafel.

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben. Wandstücke haben den
Ursprung an der Wand (Unterkante) und reichen nach −y in den Raum. Bewegliche Teile sind eigene Modelle.
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff
from zeche import EICHE, EICHE_DUNKEL, EMAIL, NIET, TAFEL, WARTE, WARTE_DUNKEL, _instrument, _nieten, _warnfeld

BETON_WEHR = Stoff("beton-wehr", (0.43, 0.43, 0.4), 0.9)              # Fertigteil, heller als die Wände
BETON_ALT = Stoff("beton-alt", (0.32, 0.32, 0.3), 0.95)
PANZER = Stoff("stahl-panzer", (0.17, 0.19, 0.17), 0.6, 0.65)
WERKBLAU = Stoff("lack-werkblau", (0.15, 0.25, 0.43), 0.5, 0.35)         # Blau des Werkschutzes (Uniform, Gerät)
WERKBLAU_HELL = Stoff("lack-werkblau-hell", (0.27, 0.39, 0.57), 0.5, 0.35)
STANDGRAU = Stoff("lack-standgrau", (0.32, 0.34, 0.32), 0.55, 0.2)
SCHLAUCH = Stoff("gummi-schlauch", (0.08, 0.08, 0.07), 0.8)
FEUERROT = Stoff("lack-feuerrot", (0.55, 0.07, 0.05), 0.45, 0.35)
WASSERGLAS = Stoff("glas-schauglas", (0.7, 0.85, 0.95), 0.05, 0.0, 0.0, 0.25)
FLUTGLAS = Stoff("leucht-flut", (1.0, 0.92, 0.78), 0.3, 0.0, 2.6)
WERFERGLAS = Stoff("leucht-werfer", (0.92, 0.95, 1.0), 0.3, 0.0, 2.4)
KAMERA_LED = Stoff("leucht-kamera", (1.0, 0.12, 0.06), 0.3, 0.0, 2.0)
RIFFELBLECH = Stoff("stahl-riffel", (0.4, 0.41, 0.4), 0.55, 0.35)
SCHILDLACK = Stoff("lack-email-blau", (0.08, 0.15, 0.32), 0.3, 0.1)
SAND = Stoff("farbe-sand", (0.55, 0.46, 0.32), 1.0)
DAEMM = Stoff("stoff-daemm", (0.3, 0.31, 0.28), 1.0)                      # Schallschluckplatten der Stände
SCHEIBENLACK = Stoff("lack-scheibe", (0.74, 0.7, 0.6), 0.7, 0.0)           # Kreideweiß der Klappscheiben
TREFFERROT = Stoff("lack-trefferrot", (0.62, 0.08, 0.05), 0.6, 0.0)
KUMPELBLAU = Stoff("lack-kumpelblau", (0.16, 0.3, 0.55), 0.6, 0.0)
HELMGELB = Stoff("lack-helmgelb", (0.9, 0.66, 0.12), 0.5, 0.0)
BLENDEHOLZ = Stoff("holz-blende", (0.36, 0.24, 0.13), 0.7)
BLENDELICHT = Stoff("leucht-blende", (1.0, 0.86, 0.66), 0.3, 0.0, 1.8)
PULTKNOPF = Stoff("leucht-pultknopf", (1.0, 0.2, 0.08), 0.3, 0.0, 1.6)
AMPEL_ROT = Stoff("leucht-ampelrot", (1.0, 0.16, 0.06), 0.3, 0.0, 2.0)
AMPEL_GELB = Stoff("leucht-ampelgelb", (1.0, 0.7, 0.12), 0.3, 0.0, 2.0)
AMPEL_GRUEN = Stoff("leucht-ampelgruen", (0.3, 1.0, 0.35), 0.3, 0.0, 2.0)
MEDAILLE_SILBER = Stoff("leucht-silber", (0.82, 0.86, 0.92), 0.3, 0.0, 1.4)
MEDAILLE_GOLD = Stoff("leucht-gold", (1.0, 0.74, 0.26), 0.3, 0.0, 1.4)
TAFELLICHT = Stoff("leucht-bestenlampe", (1.0, 0.86, 0.6), 0.3, 0.0, 2.0)


# --- Werkschutz ------------------------------------------------------------------------------------------------------

def _jersey(m: Modell, lang: float, x0: float = 0.0, s: Stoff = None) -> None:
    """Profil einer Betonschutzwand (Ursprung Mitte unten, längs x): breiter Fuß, schräge Flanke, schmaler Kopf."""
    profil = [(-0.33, 0.0), (0.33, 0.0), (0.33, 0.08), (0.25, 0.3), (0.14, 0.98), (0.11, 1.02), (-0.11, 1.02),
              (-0.14, 0.98), (-0.25, 0.3), (-0.33, 0.08)]
    m.platte(profil, lang, (x0 - lang / 2, 0, 0), s or BETON_WEHR, dreh=(90, 0, 90), fase=0.012)


@modell
def brustwehr():
    """Brustwehr des Werkschutzes (3,0 m lang, 1,02 m hoch, Ursprung Mitte unten, Vorderseite −y): Betonfertigteil im
    Schutzwandprofil mit Warnanstrich am Fuß und zwei Hebeösen, darauf am rechten Ende ein Panzerschild mit Sehschlitz
    (0,95 m breit, 0,56 m hoch) an zwei Konsolen. Über den Rest kann man hinwegschießen."""
    m = Modell("brustwehr")
    _jersey(m, 3.0)
    # Fugen der Fertigteile, Bewehrungsrost an einer Kante, Warnanstrich am Fuß beidseits
    for x in (-0.75, 0.75):
        m.kasten((0.018, 0.68, 0.06), (x, 0.0, 0.0), BETON_ALT, 0.0, boden=True)
    for sy in (-1, 1):
        for i in range(7):
            x = -1.35 + i * 0.45
            m.kasten((0.2, 0.012, 0.075), (x, sy * 0.333, 0.005), LACK_GELB if i % 2 == 0 else SCHWARZ, 0.0, dreh=(0, 0, 0),
                     boden=True)
    for x in (-1.0, 0.2):
        m.ring(0.05, 0.012, (x, 0.0, 1.06), STAHL_DUNKEL, 12, 6, dreh=(90, 0, 0))
    # Panzerschild am rechten Ende
    sx = 0.95
    for kx in (sx - 0.4, sx + 0.4):
        m.kasten((0.06, 0.26, 0.12), (kx, 0.04, 1.02), PANZER, 0.008, boden=True)
        for sy in (-1, 1):
            m.zylinder(0.016, 0.02, (kx + 0.0, 0.04 + sy * 0.08, 1.14), STAHL, 6)
    plat = [(-0.475, 0.0), (0.475, 0.0), (0.475, 0.5), (0.38, 0.56), (-0.38, 0.56), (-0.475, 0.5)]
    m.platte(plat, 0.025, (sx, -0.04, 1.06), PANZER, dreh=(90, 0, 0), fase=0.006)
    # Sehschlitz mit Klappe
    m.kasten((0.36, 0.04, 0.06), (sx, -0.06, 1.38), SCHWARZ, 0.0)
    m.kasten((0.42, 0.03, 0.05), (sx, -0.075, 1.44), PANZER, 0.004, dreh=(-25, 0, 0))
    _nieten(m, (sx - 0.43, -0.068, 1.1), (sx + 0.43, -0.068, 1.1), 0.1, 0.011, STAHL)
    _nieten(m, (sx - 0.43, -0.068, 1.55), (sx + 0.43, -0.068, 1.55), 0.1, 0.011, STAHL)
    # Schablonennummer als helles Feld (Text setzt Godot nicht: nur das Feld)
    m.kasten((0.34, 0.006, 0.16), (-0.6, -0.27, 0.55), LACK_WEISS, 0.0, dreh=(-12, 0, 0))
    m.fertig(verdeckung=0.55, weite=0.4)


@modell
def wassertank():
    """Wassertank des Wasserwerfers (Ursprung = Mitte unten, 1,7 m Durchmesser, 3,3 m hoch, Vorderseite −y):
    genieteter Kessel auf vier Füßen, gewölbter Deckel mit Mannloch, Füllrohr nach oben, vorn das Schauglas in einem
    Messingrahmen mit Skala (das Wasser darin setzt Godot), Absperrschieber mit Handrad, Abgang zum Wasserwerfer nach
    +x, Steigleiter rechts, Manometer und Typenschild."""
    m = Modell("wassertank")
    r = 0.85
    unten = 0.45
    hoch = 2.5
    m.drehteil([(0.0, 0.0), (r - 0.06, 0.0), (r, 0.06), (r, hoch - 0.06), (r - 0.06, hoch), (0.0, hoch)],
               (0, 0, unten), WERKBLAU, 40)
    m.drehteil([(r - 0.02, 0.0), (r - 0.2, 0.18), (0.4, 0.3), (0.0, 0.33)], (0, 0, unten + hoch), WERKBLAU, 40)
    for z in (unten + 0.05, unten + 0.9, unten + 1.7, unten + hoch - 0.05):
        m.ring(r + 0.005, 0.018, (0, 0, z), WERKBLAU_HELL, 48, 6)
        for i in range(36):
            w = math.radians(i * 10)
            m.kugel(0.013, (math.cos(w) * (r + 0.012), math.sin(w) * (r + 0.012), z + 0.03), NIET, 5)
    # Füße
    for i in range(4):
        w = math.radians(45 + i * 90)
        x, y = math.cos(w) * (r - 0.12), math.sin(w) * (r - 0.12)
        m.kasten((0.12, 0.12, unten + 0.1), (x, y, 0.0), STAHL_DUNKEL, 0.01, boden=True)
        m.kasten((0.26, 0.26, 0.02), (x, y, 0.0), STAHL_DUNKEL, 0.004, boden=True)
    # Mannloch und Füllrohr
    m.zylinder(0.26, 0.08, (0.2, 0.1, unten + hoch + 0.26), STAHL_DUNKEL, 24)
    for i in range(10):
        w = math.radians(i * 36)
        m.zylinder(0.018, 0.04, (0.2 + math.cos(w) * 0.22, 0.1 + math.sin(w) * 0.22, unten + hoch + 0.33), STAHL, 6)
    m.rohr([(-0.35, -0.1, unten + hoch + 0.2), (-0.35, -0.1, 4.6)], 0.07, STAHL_DUNKEL, 12)
    m.ring(0.085, 0.02, (-0.35, -0.1, unten + hoch + 0.3), STAHL, 16, 6)
    # Schauglas vorn (−y): Rahmen, Glasrohr, Skala
    sy = -r - 0.07
    for z in (unten + 0.15, unten + hoch - 0.2):
        m.kasten((0.18, 0.1, 0.06), (0.0, sy + 0.03, z), MESSING, 0.006)
    m.kasten((0.16, 0.02, hoch - 0.35), (0.0, sy + 0.06, unten + 0.15), MESSING, 0.004, boden=True)
    m.zylinder(0.045, hoch - 0.45, (0.0, sy - 0.02, unten + 0.2), WASSERGLAS, 16, fase=0.0)
    for k in range(9):
        z = unten + 0.3 + k * (hoch - 0.6) / 8
        m.kasten((0.06 if k % 2 == 0 else 0.035, 0.006, 0.008), (0.1, sy + 0.04, z), SCHWARZ, 0.0)
    # Absperrschieber mit Handrad und Abgang nach +x (Rohr endet 1,2 m neben dem Tank in Bodennähe)
    m.rohr([(r - 0.05, 0.0, unten + 0.25), (r + 0.35, 0.0, unten + 0.25), (r + 0.35, 0.0, 0.12), (r + 0.5, 0.0, 0.12)],
           0.075, STAHL_DUNKEL, 14, glatt=0)
    m.kasten((0.2, 0.2, 0.24), (r + 0.2, 0.0, unten + 0.13), FEUERROT, 0.01)
    m.rohr([(r + 0.2, 0.0, unten + 0.37), (r + 0.2, 0.0, unten + 0.55)], 0.02, CHROM, 8)
    m.ring(0.13, 0.016, (r + 0.2, 0.0, unten + 0.56), FEUERROT, 24, 6)
    for i in range(4):
        w = math.radians(i * 90 + 20)
        m.rohr([(r + 0.2, 0.0, unten + 0.56), (r + 0.2 + math.cos(w) * 0.12, math.sin(w) * 0.12, unten + 0.56)], 0.008, FEUERROT, 6)
    # Manometer am Tank (vorn links)
    m.rohr([(-0.4, -r + 0.05, unten + 1.4), (-0.4, -r - 0.1, unten + 1.4)], 0.015, CHROM, 6)
    _instrument(m, (-0.4, -r - 0.14, unten + 1.4), 0.09, rot=True)
    # Steigleiter rechts hinten
    for sxl in (-0.22, 0.22):
        m.rohr([(r + 0.12, 0.55 + sxl, 0.0), (r + 0.12, 0.55 + sxl, unten + hoch + 0.2)], 0.018, STAHL, 8)
    for k in range(9):
        z = 0.35 + k * 0.33
        m.rohr([(r + 0.12, 0.33, z), (r + 0.12, 0.77, z)], 0.014, STAHL, 6)
    # Typenschild und weißes Feld für die Schablone
    m.kasten((0.36, 0.01, 0.22), (0.42, -r + 0.12, unten + 1.9), EMAIL, 0.003, dreh=(0, 0, -28))
    m.fertig(verdeckung=0.55, weite=0.6)


@modell
def wasserwerfer_stand():
    """Stand des Wasserwerfers (Ursprung Mitte unten, Vorderseite −y): Plattform 2,4 × 2,4 m auf 0,8 m aus Riffelblech
    über einem Pumpengehäuse, Geländer an den Seiten, hinten (+y) eine Treppe mit drei Stufen. In der Mitte die Säule
    mit Drehkranz (Oberkante 1,35 m), auf den Godot das Drehteil setzt. Schlauchanschluss hinten links."""
    m = Modell("wasserwerfer_stand")
    h = 0.8
    m.kasten((2.4, 2.4, 0.06), (0, 0, h - 0.06), RIFFELBLECH, 0.006, boden=True)
    # Rahmen und Stützen
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.1, 0.1, h - 0.06), (sx * 1.12, sy * 1.12, 0.0), STANDGRAU, 0.006, boden=True)
    for sy in (-1, 1):
        m.kasten((2.4, 0.08, 0.14), (0, sy * 1.16, h - 0.2), STANDGRAU, 0.006, boden=True)
    for sx in (-1, 1):
        m.kasten((0.08, 2.4, 0.14), (sx * 1.16, 0, h - 0.2), STANDGRAU, 0.006, boden=True)
    # Warnkante rundum
    for sy in (-1, 1):
        _warnfeld(m, 0.0, sy * 1.17, h - 0.06, 2.4, 0.06, 14)
    # Pumpengehäuse unter der Plattform: Motor, Kreiselpumpe, Rohre
    m.kasten((1.3, 0.9, 0.62), (-0.2, -0.1, 0.0), WERKBLAU, 0.02, boden=True)
    for k in range(6):
        m.kasten((0.02, 0.92, 0.4), (-0.75 + k * 0.2, -0.1, 0.1), WERKBLAU_HELL, 0.0, boden=True)
    m.drehteil([(0.0, 0.0), (0.32, 0.0), (0.34, 0.05), (0.34, 0.25), (0.3, 0.3), (0.0, 0.3)], (0.75, -0.1, 0.32),
               FEUERROT, 24, dreh=(0, 90, 0))
    m.rohr([(0.9, -0.1, 0.32), (0.9, 0.7, 0.32), (0.9, 1.25, 0.12)], 0.07, STAHL_DUNKEL, 12, glatt=2)
    # Säule mit Drehkranz
    m.zylinder(0.2, 0.55, (0, 0, h), STANDGRAU, 24)
    m.zylinder(0.36, 0.08, (0, 0, h + 0.47), WARTE, 32)
    m.ring(0.37, 0.02, (0, 0, h + 0.51), MESSING, 32, 6)
    for i in range(16):
        w = math.radians(i * 22.5)
        m.zylinder(0.014, 0.03, (math.cos(w) * 0.3, math.sin(w) * 0.3, h + 0.55), STAHL, 6)
    # Geländer links und rechts, vorn ein Spritzschutz aus Panzerblech bis Hüfthöhe
    for sx in (-1, 1):
        x = sx * 1.15
        for y in (-1.15, 0.0, 0.85):
            m.rohr([(x, y, h), (x, y, h + 1.0)], 0.022, LACK_GELB, 8)
        m.rohr([(x, -1.15, h + 1.0), (x, 0.85, h + 1.0)], 0.025, LACK_GELB, 8)
        m.rohr([(x, -1.15, h + 0.5), (x, 0.85, h + 0.5)], 0.018, LACK_GELB, 8)
    m.kasten((2.3, 0.03, 0.55), (0, -1.15, h), WERKBLAU, 0.006, boden=True)
    _nieten(m, (-1.1, -1.17, h + 0.5), (1.1, -1.17, h + 0.5), 0.15, 0.01, STAHL)
    # Treppe hinten (+y), drei Stufen
    for k in range(3):
        z = 0.2 + k * 0.2
        y = 1.2 + (2 - k) * 0.26
        m.kasten((0.9, 0.28, 0.04), (0.6, y, z), STAHL_DUNKEL, 0.004, boden=True)
    for sx in (0.12, 1.08):
        m.rohr([(sx, 1.95, 0.0), (sx, 1.2, h)], 0.03, STANDGRAU, 6)
        m.rohr([(sx, 1.95, 0.9), (sx, 1.2, h + 0.95)], 0.02, LACK_GELB, 6)
    # Schlauchanschluss hinten links mit Kupplung
    m.rohr([(-0.9, 1.0, 0.3), (-0.9, 1.25, 0.3), (-0.9, 1.25, 0.08)], 0.06, STAHL_DUNKEL, 12, glatt=0)
    m.ring(0.075, 0.02, (-0.9, 1.25, 0.15), MESSING, 16, 6)
    # Schaltkasten der Pumpe an der rechten Stütze, Leuchtmelder
    m.kasten((0.3, 0.16, 0.4), (1.25, -0.6, 0.25), WARTE, 0.01, boden=True)
    m.zylinder(0.03, 0.02, (1.25, -0.69, 0.55), LAMPE_GRUEN, 12, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.03, 0.02, (1.25, -0.69, 0.47), LAMPE_ROT, 12, dreh=(90, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.6, weite=0.6)


@modell
def wasserwerfer_dreh():
    """Drehteil des Wasserwerfers (Ursprung = Mitte des Drehkranzes, dreht um z, Blick nach −y): Drehteller, Gabel mit
    den Lagern der Rohrwiege auf 0,45 m, gebogener Spritzschild bis knapp über das Rohr (der Bediener zielt darüber), oben
    der Suchscheinwerfer-Bügel, hinten der Druckmesser für den Bediener."""
    m = Modell("wasserwerfer_dreh")
    m.zylinder(0.34, 0.06, (0, 0, 0.0), WERKBLAU, 32)
    m.zylinder(0.18, 0.18, (0, 0, 0.06), WERKBLAU, 24)
    for sx in (-1, 1):
        m.kasten((0.06, 0.22, 0.42), (sx * 0.24, 0.0, 0.12), WERKBLAU, 0.01, boden=True)
        m.zylinder(0.075, 0.08, (sx * 0.27, 0.0, 0.45), STAHL_DUNKEL, 16, dreh=(0, 90, 0))
    m.kasten((0.54, 0.24, 0.06), (0, 0, 0.12), WERKBLAU, 0.01, boden=True)
    # Spritzschild: gebogen, vorn, nur bis knapp über das Rohr, damit der Bediener darüber zielt (0,14–0,64 m)
    for i in range(7):
        w = math.radians(-45 + i * 15)
        x, y = math.sin(w) * 0.62, -math.cos(w) * 0.62 + 0.15
        breite = 0.62 * math.radians(15) + 0.01
        if i == 3:
            m.kasten((breite, 0.02, 0.2), (x, y, 0.14), WERKBLAU, 0.003, dreh=(0, 0, math.degrees(w)), boden=True)
            m.kasten((breite, 0.02, 0.06), (x, y, 0.58), WERKBLAU, 0.003, dreh=(0, 0, math.degrees(w)), boden=True)
            continue
        m.kasten((breite, 0.02, 0.5), (x, y, 0.14), WERKBLAU, 0.003, dreh=(0, 0, math.degrees(w)), boden=True)
    # Rohrschlitz 0,34–0,58 m mit Gummilappen links und rechts, oben eine Kante aus Stahl
    for sx in (-1, 1):
        m.kasten((0.06, 0.02, 0.24), (sx * 0.1, -0.47, 0.34), GUMMI, 0.0, boden=True)
    m.rohr([(-0.44, -0.3, 0.645), (-0.22, -0.43, 0.645), (0.0, -0.475, 0.645), (0.22, -0.43, 0.645), (0.44, -0.3, 0.645)],
           0.014, STAHL_DUNKEL, 8, glatt=2)
    _nieten(m, (-0.4, -0.36, 0.6), (0.4, -0.36, 0.6), 0.08, 0.009, STAHL)
    # Druckmesser für den Bediener (hinten links auf der Kante, Blatt nach +y)
    m.rohr([(-0.3, -0.3, 0.62), (-0.3, -0.24, 0.66)], 0.012, CHROM, 6)
    m.zylinder(0.075, 0.04, (-0.3, -0.2, 0.7), SCHWARZ, 20, dreh=(-70, 0, 0))
    m.zylinder(0.065, 0.006, (-0.3, -0.18, 0.706), EMAIL, 20, dreh=(-70, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.45, boden=False, weite=0.3)


@modell
def wasserwerfer_rohr():
    """Rohrwiege des Wasserwerfers (Ursprung = Kippachse, kippt um x, Rohr nach −y = Godot +z… nach vorn): Wiege mit
    Zapfen, Strahlrohr 1,2 m mit Kupplungsringen und Strahlregler, Düse mit Prallring, hinten zwei Spatengriffe mit
    Abzugshebel, rechts der Suchscheinwerfer (Glas leuchtet)."""
    m = Modell("wasserwerfer_rohr")
    m.kasten((0.4, 0.26, 0.16), (0, 0.02, -0.08), WERKBLAU, 0.012, boden=True)
    for sx in (-1, 1):
        m.zylinder(0.05, 0.1, (sx * 0.2, 0.0, 0.0), STAHL, 12, dreh=(0, 90, 0))
    # Strahlrohr nach −y
    m.zylinder(0.07, 0.9, (0, 0.1, 0.0), STAHL_DUNKEL, 20, dreh=(90, 0, 0))
    for y in (-0.1, -0.45, -0.75):
        m.ring(0.075, 0.016, (0, y, 0.0), MESSING, 20, 6, dreh=(90, 0, 0))
    m.drehteil([(0.07, 0.0), (0.07, 0.12), (0.055, 0.28), (0.035, 0.36), (0.04, 0.38), (0.0, 0.38)], (0, -0.8, 0.0),
               MESSING, 20, dreh=(90, 0, 0))
    m.ring(0.06, 0.012, (0, -1.15, 0.0), CHROM, 16, 6, dreh=(90, 0, 0))
    m.ring(0.085, 0.022, (0, -0.62, 0.0), FEUERROT, 20, 6, dreh=(90, 0, 0))
    # Spatengriffe hinten
    for sx in (-1, 1):
        m.rohr([(sx * 0.1, 0.12, -0.02), (sx * 0.22, 0.3, -0.02), (sx * 0.22, 0.42, -0.02)], 0.02, STAHL, 8)
        m.zylinder(0.03, 0.14, (sx * 0.22, 0.36, -0.09), GUMMI, 12)
    m.kasten((0.1, 0.03, 0.02), (0.22, 0.36, 0.05), FEUERROT, 0.004, dreh=(20, 0, 0))
    # Suchscheinwerfer rechts neben dem Rohr (oben säße er dem Bediener genau im Blick)
    m.kasten((0.16, 0.1, 0.06), (0.13, -0.1, -0.03), WERKBLAU, 0.006, boden=True)
    m.drehteil([(0.0, 0.0), (0.1, 0.0), (0.115, 0.035), (0.115, 0.17), (0.1, 0.2), (0.0, 0.2)], (0.24, -0.08, 0.12),
               STAHL_DUNKEL, 24, dreh=(90, 0, 0))
    m.zylinder(0.1, 0.012, (0.24, -0.29, 0.12), WERFERGLAS, 24, dreh=(90, 0, 0), fase=0.0)
    m.ring(0.108, 0.012, (0.24, -0.29, 0.12), CHROM, 24, 6, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.4, boden=False, weite=0.25)


@modell
def wachkamera():
    """Halter einer Überwachungskamera (an der Wand, Ursprung Wand/Unterkante der Platte, Arm nach −y): Wandplatte, Arm
    mit Stellmotor; den Kopf (wachkamera_kopf) setzt Godot ans Armende (0, −0,42, −0,12) und schwenkt ihn."""
    m = Modell("wachkamera")
    m.kasten((0.18, 0.03, 0.24), (0, -0.015, 0.0), WARTE_DUNKEL, 0.006, boden=True)
    for sx in (-1, 1):
        for sz in (0.04, 0.2):
            m.zylinder(0.012, 0.015, (sx * 0.06, -0.035, sz), STAHL, 6, dreh=(90, 0, 0))
    m.rohr([(0, -0.03, 0.12), (0, -0.3, 0.12), (0, -0.42, 0.02)], 0.022, WARTE_DUNKEL, 10, glatt=2)
    m.zylinder(0.05, 0.08, (0, -0.42, -0.06), WARTE, 16)
    m.rohr([(0.02, -0.03, 0.05), (0.03, -0.1, -0.2), (0.03, -0.05, -0.6)], 0.008, SCHWARZ, 6, glatt=2)
    m.fertig(verdeckung=0.3, boden=False, wand=0.0, weite=0.2)


@modell
def wachkamera_kopf():
    """Kopf der Überwachungskamera (Ursprung = Schwenkachse oben, Objektiv nach −y): Gehäuse mit Sonnendach, Objektiv mit
    Glas, rote Betriebslampe."""
    m = Modell("wachkamera_kopf")
    m.zylinder(0.025, 0.06, (0, 0, -0.06), STAHL_DUNKEL, 10)
    m.kasten((0.13, 0.36, 0.13), (0, -0.1, -0.2), LACK_CREME, 0.014, boden=True)
    m.kasten((0.17, 0.42, 0.012), (0, -0.13, -0.065), LACK_CREME, 0.004, boden=True)
    m.zylinder(0.048, 0.06, (0, -0.3, -0.135), SCHWARZ, 16, dreh=(90, 0, 0))
    m.zylinder(0.038, 0.006, (0, -0.335, -0.135), GLAS, 16, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.012, 0.01, (0.05, -0.285, -0.09), KAMERA_LED, 8, dreh=(90, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.3, boden=False, weite=0.15)


@modell
def wandflutlicht():
    """Flutlicht hoch an der Wand (Ursprung Wand, Mitte der Konsole, Blick nach −y und schräg nach unten): Konsole,
    Bügel, kastenförmiger Strahler mit Kühlrippen, Schutzgitter vor dem leuchtenden Glas."""
    m = Modell("wandflutlicht")
    m.kasten((0.22, 0.04, 0.3), (0, -0.02, -0.15), STAHL_DUNKEL, 0.006, boden=True)
    m.kasten((0.06, 0.3, 0.06), (0, -0.17, -0.03), STAHL_DUNKEL, 0.006, boden=True)
    for sx in (-1, 1):
        m.kasten((0.02, 0.05, 0.3), (sx * 0.22, -0.32, -0.2), STAHL_DUNKEL, 0.004, boden=True)
    m.kasten((0.42, 0.12, 0.3), (0, -0.4, -0.24), WARTE_DUNKEL, 0.012, dreh=(-35, 0, 0), boden=True)
    for k in range(6):
        m.kasten((0.4, 0.012, 0.02), (0, -0.36 + 0.02 * k, -0.08 + 0.013 * k), WARTE_DUNKEL, 0.0, dreh=(-35, 0, 0))
    m.kasten((0.36, 0.01, 0.24), (0, -0.5, -0.27), FLUTGLAS, 0.0, dreh=(-35, 0, 0), boden=True)
    for k in range(5):
        m.kasten((0.006, 0.012, 0.25), (-0.16 + k * 0.08, -0.51, -0.275), STAHL, 0.0, dreh=(-35, 0, 0), boden=True)
    m.fertig(verdeckung=0.3, boden=False, wand=0.0, weite=0.2)


@modell
def schluesselbrett():
    """Schlüsselbrett der Wache (an der Wand, Ursprung Wand/Unterkante, 0,8 × 0,55 m): Holzbrett mit Rahmen, 24 Haken in
    vier Reihen, an den meisten hängt ein Schlüssel mit Messingmarke, drei Haken sind leer."""
    m = Modell("schluesselbrett")
    m.kasten((0.8, 0.025, 0.55), (0, -0.0125, 0.0), HOLZ_DUNKEL, 0.005, boden=True)
    for sz in (0.0, 0.53):
        m.kasten((0.82, 0.035, 0.025), (0, -0.018, sz), HOLZ, 0.004, boden=True)
    leer = {(1, 3), (2, 0), (3, 5)}
    for r in range(4):
        for c in range(6):
            x = -0.3 + c * 0.12
            z = 0.47 - r * 0.12
            m.zylinder(0.006, 0.03, (x, -0.04, z), MESSING, 6, dreh=(90, 0, 0), fase=0.0)
            if (r, c) in leer:
                continue
            m.kasten((0.012, 0.004, 0.05), (x, -0.055, z - 0.06), STAHL_HELL, 0.0)
            m.zylinder(0.016, 0.004, (x, -0.05, z - 0.09), MESSING, 10, dreh=(90, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.4, wand=0.0, weite=0.15)


@modell
def wappen():
    """Wappenschild des Werkschutzes (Ursprung Wand/Unterkante, 1,1 × 1,3 m, Emaille): Schild mit Messingrand, blaues
    Feld mit gekreuzten Schlägeln aus Messing und einem Schlüssel darüber."""
    m = Modell("wappen")
    umriss = [(-0.55, 0.45), (-0.55, 1.3), (0.55, 1.3), (0.55, 0.45), (0.35, 0.15), (0.0, 0.0), (-0.35, 0.15)]
    innen = [(x * 0.9, 0.06 + z * 0.9) for x, z in umriss]
    m.platte(umriss, 0.03, (0, 0, 0), MESSING, dreh=(90, 0, 0), fase=0.006)
    m.platte(innen, 0.012, (0, -0.03, 0), SCHILDLACK, dreh=(90, 0, 0), fase=0.002)
    for w in (-40, 40):
        m.kasten((0.05, 0.02, 0.72), (0, -0.05, 0.36), MESSING, 0.005, dreh=(0, w, 0))
        sx = math.sin(math.radians(w)) * 0.34
        m.kasten((0.16, 0.03, 0.08), (sx, -0.055, 0.98), MESSING, 0.008, dreh=(0, w, 0))
    m.ring(0.07, 0.015, (0, -0.06, 1.12), MESSING, 20, 6, dreh=(90, 0, 0))
    m.kasten((0.02, 0.02, 0.22), (0, -0.06, 0.86), MESSING, 0.004, boden=True)
    m.kasten((0.06, 0.02, 0.02), (0.03, -0.06, 0.88), MESSING, 0.003)
    m.fertig(verdeckung=0.3, wand=0.0, weite=0.2)


# --- Waffenkammer: Schießbahn ------------------------------------------------------------------------------------------

@modell
def klappscheibe_fuss():
    """Fuß einer Klappscheibe (Ursprung Mitte unten, Schütze vorn = −y): Kasten mit Klappwerk und Feder, davor ein
    schräges Prallblech, das den Mechanismus vor Treffern schützt. Die Scheibe (klappscheibe_zombie/_kumpel) sitzt
    auf der Achse bei z = 0,3 und klappt nach hinten (+y) um."""
    m = Modell("klappscheibe_fuss")
    m.kasten((0.62, 0.34, 0.24), (0, 0.06, 0.0), STANDGRAU, 0.012, boden=True)
    m.kasten((0.66, 0.38, 0.03), (0, 0.06, 0.0), STAHL_DUNKEL, 0.004, boden=True)
    for sx in (-1, 1):
        m.kasten((0.04, 0.12, 0.14), (sx * 0.24, 0.0, 0.22), STAHL_DUNKEL, 0.006, boden=True)
        m.zylinder(0.035, 0.05, (sx * 0.24, 0.0, 0.3), STAHL, 12, dreh=(0, 90, 0))
    m.zylinder(0.02, 0.5, (-0.25, 0.0, 0.3), STAHL, 8, dreh=(0, 90, 0))
    # Zugfeder und Hubmagnet hinten
    m.rohr([(0.12, 0.2, 0.12), (0.12, 0.2, 0.26)], 0.03, SCHWARZ, 10)
    for k in range(5):
        m.ring(0.03, 0.006, (-0.12, 0.21, 0.12 + k * 0.03), STAHL_HELL, 10, 4)
    m.rohr([(0.28, 0.22, 0.06), (0.4, 0.4, 0.0)], 0.012, GUMMI, 6)
    # Prallblech vorn, schräg nach hinten geneigt (bis 0,42 m)
    m.kasten((0.8, 0.02, 0.5), (0, -0.2, 0.0), PANZER, 0.004, dreh=(-28, 0, 0), boden=True)
    _nieten(m, (-0.36, -0.235, 0.08), (0.36, -0.235, 0.08), 0.12, 0.01, STAHL)
    m.kasten((0.8, 0.02, 0.06), (0, -0.26, 0.0), LACK_GELB, 0.0, dreh=(-28, 0, 0), boden=True)
    # Einschläge im Prallblech
    for x, z in ((-0.2, 0.25), (0.05, 0.32), (0.26, 0.2), (-0.31, 0.36)):
        m.zylinder(0.018, 0.006, (x, -0.33 + z * 0.2, z), STAHL_HELL, 8, dreh=(62, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.5, weite=0.3)


def _scheibe(m: Modell, umriss, lack: Stoff, loecher) -> None:
    """Stahlscheibe mit Lack davor (Umriss in x/Höhe über der Achse) und zwei Laschen hinunter zur Achse."""
    m.platte(umriss, 0.018, (0, 0.012, 0.0), PANZER, dreh=(90, 0, 0), fase=0.003)
    innen = [(x * 0.95, 0.03 + z * 0.97) for x, z in umriss]
    m.platte(innen, 0.004, (0, -0.006, 0.0), lack, dreh=(90, 0, 0), fase=0.0)
    for sx in (-1, 1):
        m.kasten((0.05, 0.02, 0.3), (sx * 0.12, 0.03, -0.02), STAHL_DUNKEL, 0.004, boden=True)
        m.zylinder(0.03, 0.06, (sx * 0.12, 0.0, 0.0), STAHL, 10, dreh=(0, 90, 0))
    m.kasten((0.04, 0.02, 0.9), (0, 0.032, 0.1), STAHL_DUNKEL, 0.004, boden=True)
    for x, z in loecher:
        m.zylinder(0.012, 0.004, (x, -0.011, z), SCHWARZ, 8, dreh=(90, 0, 0), fase=0.0)


@modell
def klappscheibe_zombie():
    """Klappscheibe „Zombie“ (Ursprung = Klappachse, Schütze vorn = −y): Stahlschnitt eines gebückten Untoten mit
    ausgestreckten Armen in Kreideweiß, Rumpf 0,06–1,0 m über der Achse, Kopfscheibe mit rotem Ring (Mitte 1,15 m,
    Radius 0,15 m), Einschusslöcher."""
    m = Modell("klappscheibe_zombie")
    umriss = [(-0.2, 0.06), (0.2, 0.06), (0.24, 0.42), (0.3, 0.68), (0.5, 0.6), (0.6, 0.64), (0.62, 0.72), (0.44, 0.82),
              (0.28, 0.9), (0.1, 0.96), (0.07, 1.02), (-0.07, 1.02), (-0.1, 0.96), (-0.28, 0.9), (-0.5, 0.86),
              (-0.62, 0.9), (-0.64, 0.82), (-0.46, 0.74), (-0.3, 0.66), (-0.24, 0.42)]
    _scheibe(m, umriss, SCHEIBENLACK, [(-0.08, 0.5), (0.11, 0.62), (0.02, 0.33), (-0.15, 0.78), (0.4, 0.7)])
    m.zylinder(0.15, 0.018, (0, 0.012, 1.15), PANZER, 28, dreh=(90, 0, 0), fase=0.003)
    m.zylinder(0.142, 0.004, (0, -0.006, 1.15), TREFFERROT, 28, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.09, 0.004, (0, -0.009, 1.15), SCHEIBENLACK, 24, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.03, 0.004, (0, -0.012, 1.15), TREFFERROT, 12, dreh=(90, 0, 0), fase=0.0)
    # gemalte Rippen und Augenhöhlen (dunkel), damit die Silhouette nach Untotem aussieht
    for k in range(3):
        m.kasten((0.22 - k * 0.03, 0.003, 0.025), (0, -0.01, 0.62 + k * 0.09), STAHL_DUNKEL, 0.0)
    for sx in (-1, 1):
        m.zylinder(0.022, 0.003, (sx * 0.05, -0.013, 1.18), SCHWARZ, 10, dreh=(90, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.25, boden=False, weite=0.2)


@modell
def klappscheibe_kumpel():
    """Klappscheibe „Kumpel“ (Ursprung = Klappachse, Schütze vorn = −y): ein Bergmann mit erhobenen Händen in Blau,
    gelber Helm mit Lampe. Wer ihn trifft, verliert Punkte."""
    m = Modell("klappscheibe_kumpel")
    rechts = [(0.2, 0.06), (0.24, 0.5), (0.3, 0.76), (0.36, 0.86), (0.47, 1.3), (0.45, 1.38), (0.37, 1.38), (0.33, 1.3),
              (0.24, 0.98), (0.1, 0.97), (0.07, 1.02)]
    links = [(-x, z) for x, z in reversed(rechts)]
    _scheibe(m, rechts + links, KUMPELBLAU, [(0.33, 1.1), (-0.12, 0.3)])
    m.zylinder(0.15, 0.018, (0, 0.012, 1.15), PANZER, 28, dreh=(90, 0, 0), fase=0.003)
    m.zylinder(0.142, 0.004, (0, -0.006, 1.15), SCHEIBENLACK, 28, dreh=(90, 0, 0), fase=0.0)
    # Helm mit Krempe und Lampe
    m.platte([(-0.17, 1.2), (0.17, 1.2), (0.15, 1.27), (0.08, 1.33), (-0.08, 1.33), (-0.15, 1.27)], 0.01,
             (0, -0.008, 0.0), HELMGELB, dreh=(90, 0, 0), fase=0.0)
    m.kasten((0.4, 0.012, 0.03), (0, -0.014, 1.19), HELMGELB, 0.0)
    m.zylinder(0.03, 0.006, (0, -0.02, 1.26), AMPEL_GELB, 12, dreh=(90, 0, 0), fase=0.0)
    # Hosenträger und Reflexstreifen
    for sx in (-1, 1):
        m.kasten((0.03, 0.003, 0.4), (sx * 0.1, -0.011, 0.55), HELMGELB, 0.0, boden=True)
    m.kasten((0.4, 0.003, 0.03), (0, -0.011, 0.32), LACK_WEISS, 0.0)
    m.fertig(verdeckung=0.25, boden=False, weite=0.2)


@modell
def kugelfang():
    """Kugelfang an der Stirnwand der Schießbahn (Ursprung Wand/Unterkante, 6,9 m breit, 3,4 m hoch, ragt 1,2 m nach
    −y): schräge Stahllamellen zwischen Doppel-T-Trägern, unten ein Sandwall mit Holzbohle, oben eine Haube, die
    Bahngrenzen gelb markiert."""
    m = Modell("kugelfang")
    b, h = 6.9, 3.4
    m.kasten((b, 0.05, h), (0, -0.025, 0.0), STAHL_DUNKEL, 0.004, boden=True)
    for x in (-b / 2 + 0.08, -1.15, 1.15, b / 2 - 0.08):
        m.kasten((0.16, 0.02, h), (x, -0.3, 0.0), STANDGRAU, 0.004, boden=True)
        m.kasten((0.02, 0.5, h), (x, -0.3, 0.0), STANDGRAU, 0.003, boden=True)
        m.kasten((0.16, 0.02, h), (x, -0.55, 0.0), STANDGRAU, 0.004, boden=True)
    for k in range(10):
        z = 0.95 + k * 0.24
        m.kasten((b - 0.2, 0.36, 0.015), (0, -0.25, z), STANDGRAU, 0.003, dreh=(-38, 0, 0))
    # Haube oben
    m.kasten((b, 0.9, 0.03), (0, -0.45, h - 0.12), STAHL_DUNKEL, 0.004, dreh=(12, 0, 0))
    m.kasten((b, 0.03, 0.3), (0, -0.88, h - 0.4), STANDGRAU, 0.004, boden=True)
    _warnfeld(m, 0.0, -0.9, h - 0.22, b - 0.1, 0.12, 30)
    # Sandwall mit Bohle
    m.platte([(-1.2, 0.0), (0.0, 0.0), (0.0, 0.95), (-0.35, 0.92), (-0.8, 0.5)], b - 0.1, (-(b - 0.1) / 2, 0, 0), SAND,
             dreh=(90, 0, 90), fase=0.03)
    m.kasten((b - 0.1, 0.06, 0.24), (0, -1.22, 0.0), HOLZ_DUNKEL, 0.01, boden=True)
    # Bahngrenzen: gelbe Streifen an den Trägern vor den Lamellen
    for x in (-1.15, 1.15):
        m.kasten((0.18, 0.01, 2.4), (x, -0.565, 0.95), LACK_GELB, 0.0, boden=True)
    m.fertig(verdeckung=0.7, wand=0.0, weite=0.8)


@modell
def schuetzenstand():
    """Schützenstand quer vor der Schießbahn (Ursprung Mitte unten an der Kante, an der der Schütze steht; die Bahn liegt
    nach −y): drei Stände zu je 2,3 m, Ablage aus Eiche auf 0,95 m über einer Panzerblende, Trennwände 1,9 m hoch mit
    Schallschluckplatten, an jeder eine Nummer und ein Gehörschutz. Das Startpult steht auf der Ablage des
    mittleren Stands (eigenes Modell)."""
    m = Modell("schuetzenstand")
    b = 6.9
    # Panzerblende unter der Ablage, Ablage aus Eiche mit Messingkante
    m.kasten((b, 0.04, 0.9), (0, -0.52, 0.0), PANZER, 0.005, boden=True)
    for x in (-2.3, 0.0, 2.3):
        _nieten(m, (x - 1.05, -0.545, 0.82), (x + 1.05, -0.545, 0.82), 0.15, 0.01, STAHL)
    m.kasten((b, 0.56, 0.05), (0, -0.28, 0.9), EICHE, 0.01, boden=True)
    m.kasten((b, 0.02, 0.02), (0, -0.002, 0.93), MESSING, 0.004)
    m.kasten((b, 0.08, 0.04), (0, -0.48, 0.86), STAHL_DUNKEL, 0.004, boden=True)
    # Trennwände (Rahmen, Dämmplatten, Eichenkappe)
    for x in (-3.45, -1.15, 1.15, 3.45):
        m.kasten((0.08, 1.45, 1.9), (x, -0.08, 0.0), STAHL_DUNKEL, 0.006, boden=True)
        for sx in (-1, 1):
            m.kasten((0.012, 1.35, 1.6), (x + sx * 0.046, -0.08, 0.18), DAEMM, 0.0, boden=True)
            for k in range(4):
                m.kasten((0.004, 1.35, 0.012), (x + sx * 0.053, -0.08, 0.5 + k * 0.4), STAHL_DUNKEL, 0.0)
        m.kasten((0.12, 1.5, 0.05), (x, -0.08, 1.9), EICHE, 0.008, boden=True)
    # Nummernschilder (Email) an den Stirnseiten zur Bahn hin und Gehörschutz an der Wand
    for i, x in enumerate((-2.3, 0.0, 2.3)):
        m.kasten((0.34, 0.012, 0.26), (x, -0.55, 0.45), EMAIL, 0.004, boden=True)
        m.kasten((0.36, 0.008, 0.28), (x, -0.545, 0.44), SCHILDLACK, 0.002, boden=True)
        hx = x + 1.04
        m.zylinder(0.008, 0.05, (hx, 0.3, 1.55), MESSING, 6, dreh=(0, 90, 0))
        m.ring(0.1, 0.012, (hx - 0.06, 0.3, 1.47), STAHL_DUNKEL, 16, 4, dreh=(0, 90, 0))
        for sy in (-1, 1):
            m.zylinder(0.055, 0.05, (hx - 0.07, 0.3 + sy * 0.09, 1.38), FEUERROT, 16, dreh=(90, 0, 0))
    # Fußleiste mit gelber Linie (Schützenlinie)
    m.kasten((b, 0.1, 0.006), (0, 0.06, 0.0), LACK_GELB, 0.0, boden=True)
    m.fertig(verdeckung=0.6, weite=0.6)


@modell
def bahnpult():
    """Startpult der Schießbahn (Ursprung Mitte unten, Bedienseite vorn −y, zur Bahn +y): Keilgehäuse mit rotem
    Pilztaster, Schlüsselschalter, Sichtfenster der Anzeige (Ziffern setzt Godot) und einer Messingplakette."""
    m = Modell("bahnpult")
    # Gehäuse als Keil: vorn (−y, Bediener) 0,08 m hoch, hinten (+y) 0,2 m
    m.platte([(-0.16, 0.0), (0.16, 0.0), (0.16, 0.2), (-0.16, 0.08)], 0.5, (-0.25, 0, 0), WARTE_DUNKEL,
             dreh=(90, 0, 90), fase=0.008)
    w = math.degrees(math.atan2(0.12, 0.32))

    def auf(x: float, y: float, ueber: float = 0.0):
        z = 0.08 + (y + 0.16) / 0.32 * 0.12
        return (x, y - math.sin(math.radians(w)) * ueber, z + math.cos(math.radians(w)) * ueber)

    m.kasten((0.46, 0.3, 0.006), auf(0, 0.0, 0.001), WARTE, 0.0, dreh=(w, 0, 0))
    m.zylinder(0.05, 0.025, auf(0.13, -0.02), STAHL_DUNKEL, 16, dreh=(w, 0, 0))
    m.drehteil([(0.0, 0.0), (0.05, 0.0), (0.056, 0.02), (0.042, 0.042), (0.0, 0.048)], auf(0.13, -0.02, 0.025),
               PULTKNOPF, 18, dreh=(w, 0, 0))
    m.zylinder(0.026, 0.02, auf(-0.02, -0.04), MESSING, 12, dreh=(w, 0, 0))
    m.kasten((0.006, 0.02, 0.006), auf(-0.02, -0.04, 0.022), SCHWARZ, 0.0, dreh=(w, 0, 0))
    m.kasten((0.14, 0.08, 0.006), auf(-0.15, 0.04, 0.003), SCHWARZ, 0.0, dreh=(w, 0, 0))
    m.kasten((0.1, 0.03, 0.004), auf(-0.15, -0.08, 0.003), MESSING, 0.0, dreh=(w, 0, 0))
    m.fertig(verdeckung=0.4, weite=0.15)


@modell
def blende():
    """Hochblende über der Schießbahn (Ursprung Mitte oben an der Decke, hängt 0,8 m herab, 6,9 m breit): Stahlkasten
    mit Holzbeplankung zum Schützen (−y), unten eine Lichtleiste, die nach hinten auf die Bahn strahlt."""
    m = Modell("blende")
    b, t = 6.9, 0.8
    m.kasten((b, 0.28, t), (0, 0, -t), STAHL_DUNKEL, 0.008, boden=True)
    for k in range(5):
        m.kasten((b - 0.04, 0.03, 0.15), (0, -0.155, -t + 0.02 + k * 0.155), BLENDEHOLZ, 0.004, boden=True)
    for x in (-2.6, -0.9, 0.9, 2.6):
        m.kasten((0.1, 0.32, 0.1), (x, 0, -0.1), STANDGRAU, 0.006, boden=True)
    m.kasten((b - 0.3, 0.08, 0.03), (0, 0.1, -t - 0.03), STANDGRAU, 0.004, boden=True)
    m.kasten((b - 0.4, 0.05, 0.012), (0, 0.1, -t - 0.035), BLENDELICHT, 0.0, boden=True)
    m.fertig(verdeckung=0.4, boden=False, weite=0.4)


@modell
def bahntafel():
    """Anzeigetafel der Schießbahn (Ursprung Mitte oben, hängt an der Blende, Blick −y, 2,6 × 0,9 m): schwarzes Feld im
    Messingrahmen mit drei Sichtfenstern (Zeit, Punkte, Bestwert), dazu zwei Medaillenlampen Silber und Gold."""
    m = Modell("bahntafel")
    b, h = 2.6, 0.9
    for sx in (-1, 1):
        m.kasten((0.03, 0.03, 0.3), (sx * 0.9, 0.0, -0.3), STAHL_DUNKEL, 0.004, boden=True)
    m.kasten((b, 0.08, h), (0, 0.0, -0.3 - h), WARTE_DUNKEL, 0.01, boden=True)
    m.kasten((b - 0.08, 0.01, h - 0.08), (0, -0.045, -0.26 - h), TAFEL, 0.0, boden=True)
    for z in (-0.3, -0.3 - h):
        m.kasten((b + 0.02, 0.1, 0.03), (0, 0.0, z - 0.015), MESSING, 0.004)
    for x in (-b / 2, b / 2):
        m.kasten((0.03, 0.1, h + 0.02), (x, 0.0, -0.31 - h), MESSING, 0.004, boden=True)
    for x, w in ((-0.82, 0.62), (0.0, 0.8), (0.82, 0.62)):
        m.kasten((w, 0.012, 0.38), (x, -0.05, -0.92), SCHWARZ, 0.002, boden=True)
        m.kasten((w + 0.03, 0.006, 0.4), (x, -0.047, -0.93), STAHL_DUNKEL, 0.0, boden=True)
    for x, s in ((-0.25, MEDAILLE_SILBER), (0.25, MEDAILLE_GOLD)):
        m.zylinder(0.06, 0.03, (x, -0.06, -1.06), s, 18, dreh=(90, 0, 0))
        m.ring(0.065, 0.01, (x, -0.075, -1.06), MESSING, 18, 4, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.4, boden=False, weite=0.3)


@modell
def bahnampel():
    """Ampel der Schießbahn (Ursprung Mitte unten, Lichter nach −y, 1,1 m hoch): Mast mit Fuß, drei Lichter
    Rot/Gelb/Grün unter Schirmen. Godot schaltet die Lichter über eigene Stoffe."""
    m = Modell("bahnampel")
    m.kasten((0.2, 0.2, 0.02), (0, 0, 0.0), STAHL_DUNKEL, 0.004, boden=True)
    m.zylinder(0.025, 0.7, (0, 0, 0.02), STANDGRAU, 10)
    m.kasten((0.16, 0.12, 0.42), (0, 0, 0.7), STAHL_DUNKEL, 0.01, boden=True)
    for k, s in enumerate((AMPEL_ROT, AMPEL_GELB, AMPEL_GRUEN)):
        z = 1.03 - k * 0.13
        m.zylinder(0.048, 0.01, (0, -0.062, z), s, 16, dreh=(90, 0, 0), fase=0.0)
        m.kasten((0.12, 0.08, 0.008), (0, -0.09, z + 0.055), STAHL_DUNKEL, 0.0, dreh=(-15, 0, 0))
    m.fertig(verdeckung=0.4, weite=0.2)


@modell
def bestentafel():
    """Bestenliste der Schießbahn (an der Wand, Ursprung Wand/Unterkante, 1,4 × 1,15 m): Eichentafel mit
    Messingtitelschild, fünf schwarze Zeilenfelder (Einträge setzt Godot), oben eine Bilderleuchte."""
    m = Modell("bestentafel")
    m.kasten((1.4, 0.04, 1.15), (0, -0.02, 0.0), EICHE_DUNKEL, 0.008, boden=True)
    m.kasten((1.3, 0.015, 1.05), (0, -0.045, 0.05), EICHE, 0.004, boden=True)
    m.kasten((0.9, 0.01, 0.14), (0, -0.056, 0.88), MESSING, 0.003, boden=True)
    for k in range(5):
        m.kasten((1.12, 0.006, 0.12), (0, -0.054, 0.68 - k * 0.15), TAFEL, 0.0, boden=True)
        m.zylinder(0.03, 0.006, (-0.5, -0.058, 0.74 - k * 0.15), MESSING if k else GOLD, 12, dreh=(90, 0, 0), fase=0.0)
    m.rohr([(0, -0.03, 1.15), (0, -0.2, 1.3)], 0.01, MESSING, 6)
    m.zylinder(0.025, 0.9, (-0.45, -0.24, 1.3), MESSING, 12, dreh=(0, 90, 0))
    m.kasten((0.86, 0.012, 0.02), (0, -0.25, 1.27), TAFELLICHT, 0.0)
    m.fertig(verdeckung=0.4, wand=0.0, weite=0.2)
