"""Requisiten der Resonanzen: das Stimmwerk der Resonanzkammer (Gestell, Zinken, Hämmer), das Stimmpult mit den sechs
Resonanzkristallen, der Resonanzkern (Wurfgranate) und sein Koffer an der Wand.

Die Kammer (kaufen/resonanzkammer.gd) stellt die Teile auf und bewegt sie; die Maße hier passen zu ihren Konstanten
(GABEL_X 0,56, Zinkenfuß 1,08 m, Hammer 1,7 m, Pfosten ±1,2 m, Waffe schwebt bei 1,85 m, Pult auf dem Bogen r = 1,75 m).
Leuchtende Stoffe tragen eigene Namen (leucht-rinne, leucht-ader, leucht-f1 … f6, leucht-kern), die Kammer setzt dort
ihre eigenen Materialien ein und färbt sie je Resonanz.

Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite, zum Spieler), z = oben."""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

LACK_WERK = Stoff("lack-stimmwerk", (0.12, 0.13, 0.145), 0.42, 0.75)
LACK_PULT = Stoff("lack-stimmpult", (0.1, 0.105, 0.115), 0.4, 0.7)
KUPFER = Stoff("kupfer", (0.62, 0.32, 0.16), 0.32, 1.0)
SCHWARZGLANZ = Stoff("lack-schwarz", (0.008, 0.008, 0.01), 0.06, 0.4)
STEIN = Stoff("beton-stein", (0.16, 0.15, 0.15), 0.85)
SCHAUM = Stoff("stoff-schaum", (0.05, 0.05, 0.06), 1.0)
RINNE = Stoff("leucht-rinne", (0.7, 0.76, 0.95), 0.3, 0.0, 2.0)
STRAHLER = Stoff("leucht-strahler", (0.7, 0.76, 0.95), 0.2, 0.0, 3.0)
ADER = Stoff("leucht-ader", (0.7, 0.76, 0.95), 0.3, 0.0, 2.0)
KERN = Stoff("leucht-kern", (0.85, 0.88, 1.0), 0.25, 0.0, 4.0)
GLAS_KRISTALL = Stoff("glas-kristall", (0.85, 0.9, 1.0), 0.03, 0.0, 0.0, 0.28)

R_PULT = 1.75          # Bogen der Kristalle um die Mitte der Kammer
PULT_SCHRITT = 12.0    # Grad zwischen zwei Kristallen
PULT_OBEN = 1.05       # Oberkante des Pults
FASSUNG = 0.055        # Höhe einer Fassung über dem Pult


def _polar(r: float, w: float, z: float = 0.0):
    a = math.radians(w)
    return (r * math.cos(a), r * math.sin(a), z)


def _niete(m: Modell, ort, r: float = 0.011) -> None:
    m.kugel(r, ort, STAHL, 8)


# --- Stimmwerk -------------------------------------------------------------------------------------------------------

@modell
def stimmwerk_gestell():
    """Stimmwerk ohne bewegte Teile (≈ 3,7 × 2,9 × 4,2 m): achteckiger Sockel mit Leuchtrinne und Resonanzkreis,
    Fuß und Joch der Stimmgabel, zwei Pressenpfosten mit Pegelfassung, außen liegende Hydraulikzylinder mit Schläuchen,
    Querhaupt mit Namensfeld und zwei Polkugeln, Strahler mit Kristall, Windlade mit sechs Orgelpfeifen.
    Ursprung = Mitte am Boden; vorn (−y) steht das Pult."""
    m = Modell("stimmwerk_gestell")
    # Sockel: achteckig und gestuft, eine flache Seite nach vorn
    m.drehteil([(0.0, 0.0), (1.42, 0.0), (1.42, 0.07), (1.37, 0.09), (1.37, 0.12), (1.3, 0.13), (1.3, 0.3), (1.25, 0.325),
                (0.0, 0.325)], (0, 0, 0), STAHL_DUNKEL, 8, dreh=(0, 0, 22.5))
    m.drehteil([(1.304, 0.185), (1.304, 0.235)], (0, 0, 0), RINNE, 8, dreh=(0, 0, 22.5))
    for z in (0.177, 0.243):
        m.drehteil([(1.302, z - 0.008), (1.312, z - 0.004), (1.312, z + 0.004), (1.302, z + 0.008)], (0, 0, 0), MESSING, 8,
                   dreh=(0, 0, 22.5))
    m.ring(1.24, 0.016, (0, 0, 0.325), MESSING, 8, 6, dreh=(0, 0, 22.5))
    # Resonanzkreis auf der Platte: zwei Ringe und acht Speichen (leuchten in der Farbe der Resonanz)
    m.ring(0.98, 0.011, (0, 0, 0.325), RINNE, 64, 6)
    m.ring(0.6, 0.009, (0, 0, 0.325), RINNE, 48, 6)
    for k in range(8):
        w = k * 45 + 22.5
        m.kasten((0.36, 0.014, 0.008), _polar(0.79, w, 0.327), RINNE, fase=0.0, dreh=(0, 0, w))
    for k in range(8):   # Nieten auf jeder Seite des Achtecks
        w = k * 45
        for t in (-0.3, 0.0, 0.3):
            x, y, _ = _polar(1.203, w)
            tx, ty = -math.sin(math.radians(w)) * t, math.cos(math.radians(w)) * t
            _niete(m, (x + tx, y + ty, 0.275))
            _niete(m, (x + tx, y + ty, 0.145))
    # Fuß der Gabel und Joch
    m.drehteil([(0.0, 0.32), (0.42, 0.32), (0.42, 0.36), (0.36, 0.4), (0.26, 0.43), (0.22, 0.6), (0.19, 0.84), (0.24, 0.86),
                (0.24, 0.9), (0.0, 0.9)], (0, 0, 0), STAHL, 16)
    m.ring(0.212, 0.016, (0, 0, 0.56), MESSING, 24, 6)
    m.ring(0.198, 0.016, (0, 0, 0.74), MESSING, 24, 6)
    joch = [(0.0, 0.83), (0.3, 0.855), (0.52, 0.915), (0.65, 0.985), (0.68, 1.03), (0.68, 1.1), (-0.68, 1.1), (-0.68, 1.03),
            (-0.65, 0.985), (-0.52, 0.915), (-0.3, 0.855)]
    m.platte(joch, 0.34, (0, 0.17, 0), STAHL, dreh=(90, 0, 0), fase=0.012)
    m.zylinder(0.1, 0.02, (0, -0.17, 0.97), MESSING, 24, dreh=(90, 0, 0), fase=0.004)
    m.zylinder(0.06, 0.012, (0, -0.19, 0.97), STAHL_DUNKEL, 16, dreh=(90, 0, 0), fase=0.003)
    for s in (-1, 1):
        for z in (1.0, 1.06):
            m.zylinder(0.016, 0.012, (s * 0.5, -0.17, z), STAHL_HELL, 6, dreh=(90, 0, 0), fase=0.002)
    # Pfosten (Presse) mit Pegelfassung, Hydraulikzylinder außen
    for s in (-1, 1):
        x = s * 1.2
        m.kasten((0.5, 0.56, 0.3), (x, 0, 0.0), STAHL_DUNKEL, fase=0.02, boden=True)
        m.kasten((0.3, 0.36, 3.5), (x, 0, 0.0), LACK_WERK, fase=0.02, boden=True)
        m.kasten((0.04, 0.42, 3.1), (x + s * 0.17, 0, 0.3), STAHL, fase=0.008, boden=True)
        m.kasten((0.38, 0.44, 0.14), (x, 0, 3.32), STAHL_DUNKEL, fase=0.015, boden=True)
        # Pegelfassung vorn: dunkler Rahmen um die Leuchtsäule (die Säule selbst ist ein Shader in der Kammer)
        m.kasten((0.25, 0.03, 1.66), (x, -0.193, 2.55), STAHL_DUNKEL, fase=0.008)
        for z in (2.55 - 0.85, 2.55 + 0.85):
            m.kasten((0.28, 0.05, 0.05), (x, -0.2, z), MESSING, fase=0.008)
        for z in [0.55 + 0.22 * i for i in range(5)] + [3.0, 3.2]:
            _niete(m, (x - 0.11, -0.181, z))
            _niete(m, (x + 0.11, -0.181, z))
        # Hydraulikzylinder: liegt außen am Pfosten, die Kolbenstange fährt durch den Pfosten zur Ramme
        m.zylinder(0.13, 0.5, (s * 1.33, 0, 1.7), STAHL, 24, dreh=(0, s * 90, 0), fase=0.012)
        for xa in (1.33, 1.78):
            m.zylinder(0.16, 0.05, (s * xa, 0, 1.7), STAHL_DUNKEL, 24, dreh=(0, s * 90, 0), fase=0.008)
        for dy, dz in ((0.115, 0.115), (-0.115, 0.115), (0.115, -0.115), (-0.115, -0.115)):
            m.rohr([(s * 1.33, dy, 1.7 + dz), (s * 1.83, dy, 1.7 + dz)], 0.011, CHROM, 6)
            m.zylinder(0.018, 0.02, (s * 1.83, dy, 1.7 + dz), STAHL_HELL, 6, dreh=(0, s * 90, 0), fase=0.0)
        m.zylinder(0.075, 0.035, (s * 1.05, 0, 1.7), STAHL_DUNKEL, 16, dreh=(0, -s * 90, 0), fase=0.006)
        m.kasten((0.06, 0.08, 0.06), (s * 1.6, 0, 1.86), MESSING, fase=0.008)
        m.rohr([(s * 1.6, 0, 1.86), (s * 1.62, 0.02, 2.0), (s * 1.5, 0.1, 2.1), (s * 1.38, 0.18, 2.0)], 0.022, GUMMI, 8,
               glatt=3)
        m.rohr([(s * 1.72, 0.05, 1.6), (s * 1.78, 0.12, 1.2), (s * 1.6, 0.2, 0.5), (s * 1.42, 0.24, 0.08)], 0.028, GUMMI, 8,
               glatt=3)
        m.kasten((0.22, 0.16, 0.12), (s * 1.48, 0.25, 0.0), STAHL_DUNKEL, fase=0.012, boden=True)
        # Kabel außen hinten am Pfosten hinunter
        m.rohr([(s * 1.3, 0.2, 3.46), (s * 1.36, 0.26, 3.1), (s * 1.39, 0.25, 2.2), (s * 1.37, 0.24, 0.3)], 0.03, GUMMI, 8,
               glatt=2)
    # Querhaupt mit Namensfeld, Warnband und zwei Polkugeln
    m.kasten((2.96, 0.46, 0.34), (0, 0, 3.46), LACK_WERK, fase=0.02, boden=True)
    m.kasten((2.04, 0.012, 0.21), (0, -0.232, 3.635), SCHWARZ, fase=0.0)
    for z in (3.635 - 0.115, 3.635 + 0.115):
        m.kasten((2.1, 0.02, 0.02), (0, -0.236, z), MESSING, fase=0.005)
    for x in (-1.04, 1.04):
        m.kasten((0.02, 0.02, 0.25), (x, -0.236, 3.635), MESSING, fase=0.005)
    m.kasten((2.96, 0.012, 0.045), (0, -0.234, 3.49), WARN, fase=0.0)
    for s in (-1, 1):
        m.kasten((2.96, 0.05, 0.05), (0, s * 0.21, 3.8), STAHL_DUNKEL, fase=0.01)
        m.zylinder(0.05, 0.1, (s * 1.3, 0, 3.8), STAHL_DUNKEL, 16, fase=0.006)
        m.zylinder(0.035, 0.08, (s * 1.3, 0, 3.9), MESSING, 12, fase=0.004)
        m.kugel(0.12, (s * 1.3, 0, 4.08), CHROM, 24)
        m.ring(0.122, 0.011, (s * 1.3, 0, 4.08), RINNE, 32, 6)
        for x in (-0.9, -0.3, 0.3, 0.9):
            _niete(m, (x, -0.232, 3.77), 0.013)
    # Strahler unter dem Querhaupt: Gehäuse mit Rippen, drei Krallen, Kristall mit der Spitze nach unten
    m.drehteil([(0.0, 3.46), (0.17, 3.46), (0.17, 3.41), (0.13, 3.36), (0.08, 3.33), (0.0, 3.33)], (0, 0, 0), STAHL_DUNKEL, 16)
    for k in range(8):
        m.kasten((0.08, 0.012, 0.09), _polar(0.17, k * 45, 3.37), STAHL, fase=0.0, dreh=(0, 0, k * 45))
    m.drehteil([(0.0, 3.08), (0.05, 3.17), (0.058, 3.26), (0.0, 3.36)], (0, 0, 0), STRAHLER, 6)
    for k in range(3):
        w = k * 120 + 90
        a = _polar(0.12, w, 3.36)
        b = _polar(0.085, w, 3.24)
        c = _polar(0.05, w, 3.17)
        m.rohr([a, b, c], 0.008, MESSING, 6, glatt=2)
    # Windlade mit sechs Orgelpfeifen hinter der Gabel (Höhen wie Resonanzkammer._pfeifen_bauen)
    m.kasten((2.0, 0.36, 0.25), (0, 0.8, 0.3), HOLZ_DUNKEL, fase=0.012, boden=True)
    m.kasten((2.04, 0.4, 0.03), (0, 0.8, 0.52), MESSING, fase=0.006, boden=True)
    for x in (-0.5, 0.0, 0.5):
        m.kasten((0.3, 0.01, 0.14), (x, 0.618, 0.36), HOLZ, fase=0.002, boden=True)
    hoehen = [1.5, 1.95, 2.4, 2.4, 1.95, 1.5]
    for i, h in enumerate(hoehen):
        x = (i - 2.5) * 0.32
        oben = 0.34 + h
        m.drehteil([(0.0, 0.55), (0.02, 0.55), (0.03, 0.6), (0.068, 0.78), (0.068, oben), (0.075, oben), (0.075, oben + 0.02),
                    (0.056, oben + 0.02), (0.056, oben - 0.12), (0.0, oben - 0.12)], (x, 0.8, 0), MESSING, 20)
        # Mund (Labium): dunkler Aufschnitt und Oberlabium
        m.kasten((0.07, 0.03, 0.075), (x, 0.8 - 0.058, 0.825), SCHWARZ, fase=0.0)
        m.kasten((0.076, 0.016, 0.014), (x, 0.8 - 0.068, 0.868), MESSING, fase=0.003)
        m.kasten((0.06, 0.016, 0.01), (x, 0.8 - 0.064, 0.785), MESSING, fase=0.002)
    m.fertig(verdeckung=0.55, strahlen=24, weite=0.6)


@modell
def stimmwerk_zinke():
    """Eine Zinke der Stimmgabel (2,1 m), Ursprung am Fuß (Drehpunkt beim Schwingen). Innen (+x) eine Leuchtbahn
    in einer Nut, drei Messingbänder, oben rund. Die rechte Zinke ist dieselbe, um 180° gedreht."""
    m = Modell("stimmwerk_zinke")
    umriss = [(-0.1, 0.0), (0.1, 0.0), (0.1, 2.0)]
    umriss += [(0.1 * math.cos(math.radians(w)), 2.0 + 0.1 * math.sin(math.radians(w))) for w in range(15, 180, 15)]
    umriss += [(-0.1, 2.0)]
    m.platte(umriss, 0.32, (0, 0.16, 0), STAHL, dreh=(90, 0, 0), fase=0.012)
    m.kasten((0.014, 0.13, 1.84), (0.1, 0, 0.1), SCHWARZ, fase=0.0, boden=True)
    m.kasten((0.012, 0.055, 1.8), (0.104, 0, 0.12), ADER, fase=0.0, boden=True)
    for z in (0.22, 1.0, 1.78):
        m.kasten((0.216, 0.336, 0.05), (0, 0, z), MESSING, fase=0.008)
    for i in range(7):   # Stimmkerben außen
        m.kasten((0.012, 0.18, 0.012), (-0.101, 0, 0.42 + i * 0.075 * (1 + i * 0.12)), SCHWARZ, fase=0.0)
    for z in (0.1, 1.9):
        for y in (-0.1, 0.1):
            _niete(m, (-0.101, y, z), 0.012)
    m.fertig(verdeckung=0.4, boden=False, strahlen=20, weite=0.3)


@modell
def stimmwerk_ramme():
    """Ramme eines Hydraulikhammers, Ursprung = Mitte des Kopfs. Schlagfläche aus Messing nach −x, die Kolbenstange
    läuft nach +x in den Pfosten (die linke Ramme ist dieselbe, um 180° gedreht)."""
    m = Modell("stimmwerk_ramme")
    m.kasten((0.1, 0.27, 0.27), (0, 0, 0), STAHL_DUNKEL, fase=0.014)
    m.kasten((0.016, 0.21, 0.21), (-0.056, 0, 0), MESSING, fase=0.005)
    for z in (-0.08, 0.0, 0.08):
        m.kasten((0.06, 0.29, 0.02), (0.01, 0, z), STAHL, fase=0.004)
    m.zylinder(0.075, 0.04, (0.05, 0, 0), STAHL, 16, dreh=(0, 90, 0), fase=0.006)
    m.zylinder(0.045, 0.85, (0.08, 0, 0), CHROM, 16, dreh=(0, 90, 0), fase=0.004)
    m.fertig(verdeckung=0.4, boden=False, strahlen=16, weite=0.2)


# --- Stimmpult -------------------------------------------------------------------------------------------------------

def pult_winkel(i: int) -> float:
    """Winkel (Grad, Blender-xy) des Kristalls i auf dem Bogen; −90 = genau vorn."""
    return -90.0 + (i - 2.5) * PULT_SCHRITT


@modell
def stimmpult():
    """Stimmpult vor der Kammer: ein Bogenstück um die Mitte des Stimmwerks (r 1,52 … 1,97 m, 76°), Wangen aus Messing,
    sechs Fassungen mit je drei Krallen und einer Leuchtscheibe (leucht-f1 … f6), darunter Kontrolllampen und
    Namensfelder, vorn ein Messingemblem, hinten Kabel zum Sockel. Ursprung = Mitte des Stimmwerks am Boden."""
    m = Modell("stimmpult")
    bogen = 76.0
    start = -90.0 - bogen / 2
    m.drehteil([(1.5, 0.0), (1.5, 0.06), (1.53, 0.08), (1.53, 1.0), (1.56, PULT_OBEN), (1.93, PULT_OBEN), (1.97, 1.0),
                (1.97, 0.12), (1.94, 0.1), (1.94, 0.0)], (0, 0, 0), LACK_PULT, 28, dreh=(0, 0, start), bogen=bogen)
    m.drehteil([(1.952, 1.025), (1.982, 1.025), (1.982, 1.062), (1.952, 1.062), (1.952, 1.025)], (0, 0, 0), MESSING, 28,
               dreh=(0, 0, start), bogen=bogen)
    m.drehteil([(1.945, 0.0), (1.976, 0.0), (1.976, 0.1), (1.945, 0.1), (1.945, 0.0)], (0, 0, 0), WARN, 28,
               dreh=(0, 0, start), bogen=bogen)
    m.drehteil([(1.58, PULT_OBEN), (1.58, PULT_OBEN + 0.004), (1.9, PULT_OBEN + 0.004), (1.9, PULT_OBEN)], (0, 0, 0),
               STAHL_DUNKEL, 28, dreh=(0, 0, start), bogen=bogen)
    for w in (start, start + bogen):   # Wangen
        m.kasten((0.52, 0.05, 1.12), _polar(1.745, w, 0.0), STAHL_DUNKEL, fase=0.012, boden=True, dreh=(0, 0, w))
        m.kasten((0.56, 0.054, 0.04), _polar(1.745, w, 1.09), MESSING, fase=0.008, dreh=(0, 0, w))
        m.kasten((0.04, 0.054, 1.0), _polar(1.99, w, 0.06), MESSING, fase=0.008, boden=True, dreh=(0, 0, w))
    for k in range(7):   # Felder vorn zwischen den Fassungen
        w = -90.0 + (k - 3) * PULT_SCHRITT
        m.kasten((0.008, 0.012, 0.78), _polar(1.972, w, 0.16), SCHWARZ, fase=0.0, boden=True, dreh=(0, 0, w))
        for z in (0.2, 0.55, 0.9):
            _niete(m, _polar(1.973, w + 1.6, z), 0.009)
            _niete(m, _polar(1.973, w - 1.6, z), 0.009)
    # Emblem: Stimmgabel in einer Messingscheibe
    m.zylinder(0.13, 0.016, _polar(1.968, -90.0, 0.48), MESSING, 32, dreh=(0, 90, -90), fase=0.004)
    m.zylinder(0.11, 0.008, _polar(1.982, -90.0, 0.48), SCHWARZ, 32, dreh=(0, 90, -90), fase=0.0)
    for dx in (-0.025, 0.025):
        m.kasten((0.014, 0.012, 0.1), (dx, -1.992, 0.5), MESSING, fase=0.002)
    m.kasten((0.064, 0.012, 0.014), (0, -1.992, 0.45), MESSING, fase=0.002)
    m.kasten((0.014, 0.012, 0.06), (0, -1.992, 0.41), MESSING, fase=0.002)
    for i in range(6):
        w = pult_winkel(i)
        x, y, _ = _polar(R_PULT, w)
        leucht = Stoff(f"leucht-f{i + 1}", (0.8, 0.85, 1.0), 0.3, 0.0, 2.0)
        # Fassung: Sockel, Messingring, Leuchtscheibe, drei Krallen mit Polspitzen
        m.drehteil([(0.0, 0.0), (0.095, 0.0), (0.095, 0.014), (0.08, 0.03), (0.062, 0.036), (0.062, 0.05), (0.048, FASSUNG),
                    (0.0, FASSUNG)], (x, y, PULT_OBEN), STAHL_DUNKEL, 20)
        m.ring(0.092, 0.009, (x, y, PULT_OBEN + 0.012), MESSING, 24, 6)
        m.zylinder(0.04, 0.006, (x, y, PULT_OBEN + FASSUNG - 0.002), leucht, 20, fase=0.0)
        for k in range(3):
            b = k * 120 + w + 180
            pkt = [_polar(r, b, PULT_OBEN + z) for r, z in ((0.07, 0.034), (0.1, 0.11), (0.098, 0.2), (0.078, 0.27))]
            pkt = [(x + p[0], y + p[1], p[2]) for p in pkt]
            m.rohr(pkt, 0.008, MESSING, 6, glatt=3)
            m.kugel(0.013, pkt[-1], CHROM, 10)
        # Kontrolllampe und Namensfeld vorn
        m.zylinder(0.024, 0.014, _polar(1.968, w, 0.86), MESSING, 16, dreh=(0, 90, w), fase=0.003)
        m.zylinder(0.016, 0.01, _polar(1.98, w, 0.86), leucht, 12, dreh=(0, 90, w), fase=0.002)
        m.kasten((0.016, 0.26, 0.07), _polar(1.972, w, 0.95), MESSING, fase=0.004, dreh=(0, 0, w))
        m.kasten((0.014, 0.24, 0.055), _polar(1.976, w, 0.95), SCHWARZ, fase=0.0, dreh=(0, 0, w))
    # Kabel hinten zum Sockel
    for w in (-118.0, -90.0, -62.0):
        m.rohr([_polar(1.53, w, 0.75), _polar(1.47, w, 0.6), _polar(1.42, w, 0.2), _polar(1.36, w, 0.06)], 0.026, GUMMI, 8,
               glatt=2)
    m.fertig(verdeckung=0.5, strahlen=24, weite=0.4)


# --- Resonanzkristalle (je Resonanz eine Form, Ursprung = Mitte, ≈ 0,15–0,2 m) -----------------------------------------

def _kristall(m: Modell, laenge: float, r: float, s: Stoff, ort=(0, 0, 0), dreh=(0, 0, 0), seiten: int = 6,
              spitze: float = 0.25) -> None:
    """Sechskantkristall mit Spitze, wächst von ort entlang der lokalen z-Achse."""
    m.drehteil([(0.0, 0.0), (r * 0.8, laenge * 0.04), (r, laenge * 0.1), (r, laenge * (1 - spitze)), (0.0, laenge)], ort, s,
               seiten, dreh)


@modell
def resonanzkristall_singularitaet():
    """Singularität: schwarze Kugel hinter einer Glashülle, darum drei glühende Bahnen der Akkretionsscheibe (schräg)
    und ein Messingring wie ein Kardangelenk."""
    m = Modell("resonanzkristall_singularitaet")
    m.kugel(0.03, (0, 0, 0), SCHWARZGLANZ, 24)
    m.kugel(0.04, (0, 0, 0), GLAS_KRISTALL, 20)
    for r, d in ((0.05, 0.0045), (0.062, 0.0035), (0.072, 0.0025)):
        m.ring(r, d, (0, 0, 0), KERN, 48, 6, dreh=(20, 0, 0))
    m.ring(0.08, 0.0045, (0, 0, 0), MESSING, 48, 6, dreh=(90, 0, 35))
    for s in (-1, 1):
        m.kugel(0.008, (s * 0.08 * math.cos(math.radians(35)), s * 0.08 * math.sin(math.radians(35)), 0), MESSING, 8)
    m.fertig(verdeckung=0.0, boden=False)


@modell
def resonanzkristall_ueberspannung():
    """Überspannung: doppelendiger Quarz, in der Mitte eine Kupferwendel zwischen zwei Messingbunden, unten drei
    kleine Splitter."""
    m = Modell("resonanzkristall_ueberspannung")
    m.drehteil([(0.0, -0.09), (0.026, -0.045), (0.028, 0.045), (0.0, 0.1)], (0, 0, 0), KERN, 6)
    for z in (-0.04, 0.04):
        m.ring(0.031, 0.005, (0, 0, z), MESSING, 24, 6)
    punkte = []
    for k in range(72):
        t = k / 71
        w = t * 5 * math.tau
        punkte.append((0.032 * math.cos(w), 0.032 * math.sin(w), -0.032 + 0.064 * t))
    m.rohr(punkte, 0.0028, KUPFER, 6)
    for k in range(3):
        w = k * 120 + 30
        _kristall(m, 0.045, 0.008, KERN, _polar(0.018, w, -0.05), dreh=(0, 38, w), spitze=0.35)
    m.fertig(verdeckung=0.0, boden=False)


@modell
def resonanzkristall_echo():
    """Echo: glühendes Oktaeder in einer größeren gläsernen Hülle (um 45° versetzt), darum drei Ringe wie Schallwellen."""
    m = Modell("resonanzkristall_echo")
    m.drehteil([(0.0, -0.052), (0.04, 0.0), (0.0, 0.052)], (0, 0, 0), KERN, 4)
    m.drehteil([(0.0, -0.088), (0.066, 0.0), (0.0, 0.088)], (0, 0, 0), GLAS_KRISTALL, 4, dreh=(0, 0, 45))
    for z, r in ((-0.045, 0.058), (0.0, 0.08), (0.045, 0.058)):
        m.ring(r, 0.0028, (0, 0, z), KERN, 40, 6)
    m.fertig(verdeckung=0.0, boden=False)


@modell
def resonanzkristall_kristallsaat():
    """Kristallsaat: dunkler Stein, aus dem eine Gruppe glühender Kristalle in alle Richtungen wächst."""
    m = Modell("resonanzkristall_kristallsaat")
    m.polster((0.075, 0.065, 0.032), (0, 0, -0.088), STEIN, rund=2.6, teilung=5)
    for dx, dy, laenge, r in ((20, 10, 0.12, 0.014), (-18, 16, 0.11, 0.013), (8, -26, 0.13, 0.015), (-14, -20, 0.09, 0.012),
                              (30, -6, 0.08, 0.011), (-32, 0, 0.075, 0.01)):
        _kristall(m, laenge, r, KERN, (dy * 0.0006, -dx * 0.0006, -0.075), dreh=(dx, dy, 0))
    _kristall(m, 0.17, 0.02, KERN, (0, 0, -0.08), dreh=(0, 0, 15))
    m.fertig(verdeckung=0.0, boden=False)


@modell
def resonanzkristall_seelenfaden():
    """Seelenfaden: gläserne Ampulle mit Messingkappen, darin ein glühender Faden als Wendel und eine Flamme."""
    m = Modell("resonanzkristall_seelenfaden")
    m.drehteil([(0.0, -0.075), (0.028, -0.072), (0.042, -0.05), (0.046, -0.02), (0.04, 0.02), (0.026, 0.05), (0.013, 0.07),
                (0.0, 0.076)], (0, 0, 0), GLAS_KRISTALL, 20)
    m.drehteil([(0.0, -0.092), (0.034, -0.092), (0.037, -0.082), (0.03, -0.07), (0.0, -0.07)], (0, 0, 0), MESSING, 20)
    m.drehteil([(0.0, 0.066), (0.016, 0.066), (0.018, 0.08), (0.008, 0.088), (0.0, 0.088)], (0, 0, 0), MESSING, 16)
    m.ring(0.01, 0.0025, (0, 0, 0.097), MESSING, 16, 6, dreh=(90, 0, 0))
    punkte = []
    for k in range(64):
        t = k / 63
        w = t * 3.2 * math.tau
        r = 0.03 * (1 - t) + 0.008
        punkte.append((r * math.cos(w), r * math.sin(w), -0.062 + 0.12 * t))
    m.rohr(punkte, 0.0022, KERN, 6)
    m.drehteil([(0.0, -0.03), (0.012, -0.018), (0.015, 0.0), (0.009, 0.02), (0.0, 0.042)], (0, 0, 0), KERN, 12)
    m.fertig(verdeckung=0.0, boden=False)


@modell
def resonanzkristall_zeitriss():
    """Zeitriss: Sanduhr aus zwei glühenden Kegeln zwischen Messingscheiben mit drei Säulen, darum ein stehendes
    Zahnrad."""
    m = Modell("resonanzkristall_zeitriss")
    m.drehteil([(0.0, -0.072), (0.036, -0.068), (0.005, -0.003), (0.005, 0.003), (0.036, 0.068), (0.0, 0.072)], (0, 0, 0),
               KERN, 10)
    for z in (-0.084, 0.074):
        m.zylinder(0.05, 0.01, (0, 0, z), MESSING, 24, fase=0.002)
    for k in range(3):
        m.zylinder(0.0035, 0.148, _polar(0.044, k * 120 + 90, -0.074), MESSING, 6, fase=0.0)
    m.ring(0.07, 0.005, (0, 0, 0), MESSING, 48, 6, dreh=(90, 0, 0))
    for k in range(18):
        t = k * 20
        a = math.radians(t)
        m.kasten((0.008, 0.007, 0.011), (0.078 * math.cos(a), 0, 0.078 * math.sin(a)), MESSING, fase=0.0, dreh=(0, 90 - t, 0))
    m.fertig(verdeckung=0.0, boden=False)


# --- Resonanzkern und Koffer -------------------------------------------------------------------------------------------

@modell
def resonanzkern():
    """Resonanzkern (Wurfkern, ≈ 10 cm): glühender Kristall in einem Käfig aus vier gebogenen Stäben zwischen zwei
    Kappen, Messingband in der Mitte, oben der Zünder. Ursprung = Mitte."""
    m = Modell("resonanzkern")
    m.drehteil([(0.0, -0.036), (0.022, 0.0), (0.0, 0.036)], (0, 0, 0), KERN, 6)
    m.kugel(0.03, (0, 0, 0), GLAS_KRISTALL, 14)
    for s in (-1, 1):
        prof = [(0.0, 0.03), (0.03, 0.03), (0.035, 0.036), (0.028, 0.044), (0.0, 0.046)]
        if s < 0:
            prof = [(r, -z) for r, z in reversed(prof)]
        m.drehteil(prof, (0, 0, 0), STAHL_DUNKEL, 16)
    for k in range(4):
        w = k * 90 + 45
        m.rohr([_polar(r, w, z) for r, z in ((0.029, -0.032), (0.04, -0.016), (0.043, 0.0), (0.04, 0.016), (0.029, 0.032))],
               0.0035, STAHL_DUNKEL, 6, glatt=2)
    m.ring(0.043, 0.004, (0, 0, 0), MESSING, 24, 6)
    m.zylinder(0.008, 0.012, (0, 0, 0.045), MESSING, 10, fase=0.001)
    m.ring(0.01, 0.002, (0, 0, 0.06), MESSING, 12, 4, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.0, boden=False)


@modell
def resonanzkern_koffer():
    """Offener Stahlkoffer für Resonanzkerne an der Wand (1,3 × 0,8 m): Kanten- und Eckschutz, Griffe, Schlösser,
    Schaumeinlage mit sechs Mulden, der Deckel lehnt offen an der Wand, vorn ein Leuchtstreifen (leucht-koffer).
    Ursprung = Wand am Boden, Koffer reicht nach −y."""
    m = Modell("resonanzkern_koffer")
    leucht = Stoff("leucht-koffer", (0.62, 0.3, 1.0), 0.3, 0.0, 2.0)
    tief = 0.72
    y0 = -0.09 - tief / 2
    m.kasten((1.3, tief, 0.72), (0, y0, 0.0), LACK_WERK, fase=0.02, boden=True)
    m.kasten((1.34, tief + 0.04, 0.05), (0, y0, 0.69), STAHL_DUNKEL, fase=0.01, boden=True)
    m.kasten((1.34, tief + 0.04, 0.06), (0, y0, 0.0), STAHL_DUNKEL, fase=0.01, boden=True)
    for z in (0.22, 0.46):
        m.kasten((1.31, tief + 0.01, 0.02), (0, y0, z), STAHL_DUNKEL, fase=0.004)
    for sx in (-1, 1):
        for sy in (-1, 1):
            for z in (0.0, 0.64):
                m.kasten((0.09, 0.09, 0.1), (sx * 0.63, y0 + sy * (tief / 2 - 0.02), z), STAHL, fase=0.012, boden=True)
        m.rohr([(sx * 0.66, y0 - 0.14, 0.5), (sx * 0.71, y0 - 0.14, 0.5), (sx * 0.71, y0 + 0.14, 0.5), (sx * 0.66, y0 + 0.14, 0.5)],
               0.014, STAHL, 8)
        m.kasten((0.09, 0.03, 0.12), (sx * 0.38, y0 - tief / 2 - 0.01, 0.58), MESSING, fase=0.008)
    m.kasten((0.86, 0.012, 0.06), (0, y0 - tief / 2 - 0.005, 0.36), leucht, fase=0.0)
    m.kasten((0.92, 0.014, 0.1), (0, y0 - tief / 2 - 0.002, 0.36), STAHL_DUNKEL, fase=0.004)
    # Schaumeinlage mit sechs Mulden (2 × 3), die Kerne setzt die Einrichtung ein
    m.kasten((1.22, tief - 0.06, 0.04), (0, y0, 0.7), SCHAUM, fase=0.008, boden=True)
    for i in range(6):
        x = -0.4 + (i % 3) * 0.4
        y = y0 - 0.16 + (i // 3) * 0.32
        m.zylinder(0.062, 0.006, (x, y, 0.737), SCHWARZ, 20, fase=0.0)
    # Deckel lehnt offen an der Wand
    m.kasten((1.3, 0.06, 0.74), (0, -0.05, 0.74), LACK_WERK, fase=0.02, boden=True, dreh=(-6, 0, 0))
    m.kasten((1.18, 0.02, 0.62), (0, -0.09, 0.8), SCHAUM, fase=0.006, boden=True, dreh=(-6, 0, 0))
    for sx in (-1, 1):
        m.kasten((0.09, 0.08, 0.09), (sx * 0.63, -0.05, 1.4), STAHL, fase=0.01, boden=True, dreh=(-6, 0, 0))
    m.fertig(verdeckung=0.6, strahlen=24, weite=0.3)
