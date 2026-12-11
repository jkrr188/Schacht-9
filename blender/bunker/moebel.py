"""Möbel, Lagergut, Technik und Lampen für alle Etagen (gemeinsamer Bausatz)."""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

# --- Kantine und Arbeitsplätze ---------------------------------------------------------------------------------------

@modell
def stuhl():
    """Stahlrohrstuhl mit Sitzschale (Kantine, Büros). 0,46 × 0,5 × 0,88 m."""
    m = Modell("stuhl")
    r = 0.011
    for x in (-0.19, 0.19):
        m.rohr([(x, -0.2, 0.0), (x, -0.19, 0.42), (x, 0.17, 0.42), (x, 0.2, 0.0)], r, STAHL_HELL, 10, glatt=0)
        m.rohr([(x, 0.17, 0.42), (x, 0.205, 0.62), (x, 0.235, 0.86)], r, STAHL_HELL, 10)
        for y in (-0.2, 0.2):
            m.zylinder(0.016, 0.012, (x, y, 0.0), GUMMI, 10)
    m.rohr([(-0.19, 0.16, 0.25), (0.19, 0.16, 0.25)], 0.008, STAHL_HELL, 8)
    m.polster((0.45, 0.43, 0.035), (0, -0.01, 0.425), SITZ, rund=5, teilung=6, bauch=0.008)
    m.polster((0.42, 0.03, 0.24), (0, 0.225, 0.62), SITZ, rund=5, teilung=6, dreh=(-8, 0, 0))
    m.fertig()


@modell
def tisch_kantine():
    """Langer Kantinentisch, Kunststoffplatte mit Umleimer, zwei T-Füße. 2,6 × 1,64 × 0,75 m."""
    m = Modell("tisch_kantine")
    m.kasten((2.6, 1.64, 0.035), (0, 0, 0.715), PLATTE, fase=0.01, segmente=3)
    m.kasten((2.6, 1.64, 0.012), (0, 0, 0.705), STAHL_DUNKEL, fase=0.004)
    for x in (-0.95, 0.95):
        m.kasten((0.08, 0.08, 0.68), (x, 0, 0.02), STAHL, fase=0.008, boden=True)
        m.kasten((0.08, 1.2, 0.05), (x, 0, 0.0), STAHL, fase=0.012, boden=True)
        m.kasten((0.07, 1.1, 0.04), (x, 0, 0.66), STAHL, fase=0.008, boden=True)
        for y in (-0.58, 0.58):
            m.zylinder(0.03, 0.012, (x, y, 0.0), GUMMI, 12)
    m.kasten((1.9, 0.06, 0.06), (0, 0, 0.6), STAHL, fase=0.008)
    m.fertig()


@modell
def schreibtisch():
    """Stahlschreibtisch mit Schubladenblock rechts. 1,6 × 0,8 × 0,76 m."""
    m = Modell("schreibtisch")
    m.kasten((1.6, 0.8, 0.03), (0, 0, 0.73), PLATTE, fase=0.008)
    m.kasten((1.56, 0.76, 0.02), (0, 0, 0.72), LACK_GRAU, fase=0.004)
    m.kasten((0.45, 0.72, 0.7), (0.53, 0.02, 0.02), LACK_GRAU, fase=0.008, boden=True)
    for i in range(3):
        z = 0.08 + i * 0.22
        m.kasten((0.41, 0.02, 0.2), (0.53, -0.35, z), LACK_GRAU, fase=0.005, boden=True)
        m.kasten((0.12, 0.025, 0.018), (0.53, -0.37, z + 0.15), CHROM, fase=0.004)
    m.kasten((0.03, 0.72, 0.7), (-0.77, 0.02, 0.02), LACK_GRAU, fase=0.006, boden=True)
    m.kasten((1.1, 0.02, 0.45), (-0.2, 0.36, 0.27), LACK_GRAU, fase=0.004, boden=True)
    for x in (-0.77, 0.53):
        m.kasten((0.06 if x < 0 else 0.45, 0.74, 0.02), (x, 0.02, 0.0), GUMMI, fase=0.004, boden=True)
    m.fertig()


@modell
def monitor():
    """Röhrenmonitor auf Fuß, Bild nach −y. 0,46 × 0,46 × 0,44 m."""
    m = Modell("monitor")
    m.polster((0.44, 0.06, 0.38), (0, -0.16, 0.06), GEHAEUSE, rund=6, teilung=6)
    # Röhre nach hinten: Pyramidenstumpf (vierkantiges Drehteil)
    m.drehteil([(0.0, 0.0), (0.27, 0.0), (0.16, 0.34), (0.0, 0.34)], (0, -0.13, 0.25), GEHAEUSE, 4, dreh=(-90, 45, 0))
    m.kasten((0.36, 0.012, 0.29), (0, -0.192, 0.105), SCHWARZ, fase=0.01, boden=True)
    m.polster((0.33, 0.012, 0.26), (0, -0.196, 0.12), SCHIRM, rund=4, teilung=4)
    m.kasten((0.03, 0.006, 0.016), (0.17, -0.192, 0.075), LAMPE_GRUEN, fase=0.002)
    for i in range(4):
        m.kasten((0.018, 0.01, 0.018), (0.06 + i * 0.03, -0.193, 0.072), GEHAEUSE_DUNKEL, fase=0.002)
    m.zylinder(0.14, 0.03, (0, -0.06, 0.0), GEHAEUSE, 24)
    m.kasten((0.1, 0.1, 0.04), (0, -0.08, 0.03), GEHAEUSE, fase=0.01, boden=True)
    m.fertig()


@modell
def tastatur():
    """Tastatur mit Tastenblock. 0,46 × 0,17 m."""
    m = Modell("tastatur")
    m.kasten((0.46, 0.17, 0.025), (0, 0, 0.0), GEHAEUSE, fase=0.006, boden=True, dreh=(4, 0, 0))
    for reihe in range(4):
        for spalte in range(15):
            if reihe == 3 and 4 <= spalte <= 10:
                continue
            m.kasten((0.022, 0.022, 0.012), (-0.2 + spalte * 0.0285, -0.05 + reihe * 0.03, 0.026 + reihe * 0.002),
                     GEHAEUSE_DUNKEL if spalte > 12 else Stoff("farbe-taste", (0.72, 0.7, 0.64), 0.5), fase=0.003,
                     boden=True)
    m.kasten((0.18, 0.022, 0.012), (-0.03, 0.04, 0.032), Stoff("farbe-taste", (0.72, 0.7, 0.64), 0.5), fase=0.003, boden=True)
    m.fertig(weite=0.1)


@modell
def rechner():
    """Rechnerturm mit Laufwerken und Lämpchen. 0,2 × 0,45 × 0,48 m."""
    m = Modell("rechner")
    m.kasten((0.2, 0.45, 0.46), (0, 0, 0.015), GEHAEUSE, fase=0.008, boden=True)
    for x in (-0.07, 0.07):
        for y in (-0.18, 0.18):
            m.zylinder(0.012, 0.015, (x, y, 0.0), GUMMI, 8)
    for i in range(3):
        m.kasten((0.15, 0.01, 0.04), (0, -0.228, 0.36 - i * 0.055), GEHAEUSE_DUNKEL, fase=0.003)
    m.kasten((0.08, 0.01, 0.006), (0.02, -0.234, 0.36), SCHWARZ, fase=0.001)
    for i in range(6):
        m.kasten((0.15, 0.01, 0.006), (0, -0.228, 0.08 + i * 0.016), GEHAEUSE_DUNKEL, fase=0.001)
    m.zylinder(0.012, 0.01, (0.05, -0.226, 0.2), LAMPE_GRUEN, 10, dreh=(90, 0, 0))
    m.zylinder(0.006, 0.01, (-0.05, -0.226, 0.2), LAMPE_GELB, 8, dreh=(90, 0, 0))
    m.fertig()


@modell
def konsole():
    """Bedienkonsole mit Pultfläche, zwei Bildschirmen und Tastenfeldern (Leitstand, Funk, Labor). 1,6 × 0,9 × 1,25 m."""
    m = Modell("konsole")
    m.kasten((1.6, 0.75, 0.78), (0, 0.05, 0.06), LACK_GRAU, fase=0.012, boden=True)
    m.kasten((1.56, 0.7, 0.06), (0, 0.05, 0.0), GUMMI, fase=0.006, boden=True)
    # schräges Pult
    m.kasten((1.62, 0.5, 0.05), (0, -0.18, 0.86), LACK_GRAU, fase=0.01, dreh=(16, 0, 0))
    m.kasten((1.5, 0.42, 0.012), (0, -0.19, 0.89), GEHAEUSE_DUNKEL, fase=0.004, dreh=(16, 0, 0))
    farben = (LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT, SCHWARZ, GEHAEUSE)
    for reihe in range(3):
        for spalte in range(18):
            s = farben[(spalte * 7 + reihe * 3) % 5]
            y = -0.32 + reihe * 0.1
            m.kasten((0.035, 0.035, 0.018), (-0.65 + spalte * 0.076, y, 0.86 + (y + 0.18) * -math.tan(math.radians(16)) + 0.02),
                     s, fase=0.004, dreh=(16, 0, 0))
    # Aufsatz mit zwei Schirmen
    m.kasten((1.5, 0.32, 0.45), (0, 0.27, 0.9), LACK_GRAU, fase=0.012, boden=True)
    for x in (-0.38, 0.38):
        m.kasten((0.6, 0.02, 0.36), (x, 0.105, 0.945), SCHWARZ, fase=0.012, boden=True)
        m.polster((0.54, 0.012, 0.3), (x, 0.097, 0.975), SCHIRM, rund=4, teilung=4)
    m.kasten((1.56, 0.36, 0.03), (0, 0.27, 1.35), LACK_GRAU, fase=0.008, boden=True)
    for i in range(10):
        m.kasten((0.08, 0.01, 0.01), (-0.6 + i * 0.13, -0.1, 0.1), SCHWARZ, fase=0.0, boden=True)
    m.fertig()


@modell
def rechnerschrank():
    """Großrechner mit zwei Bandlaufwerken und Lämpchenfeld. 1,5 × 0,75 × 1,95 m."""
    m = Modell("rechnerschrank")
    m.kasten((1.5, 0.75, 1.88), (0, 0, 0.07), LACK_CREME, fase=0.014, boden=True)
    m.kasten((1.46, 0.7, 0.07), (0, 0, 0.0), GEHAEUSE_DUNKEL, fase=0.006, boden=True)
    m.kasten((1.52, 0.77, 0.04), (0, 0, 1.92), GEHAEUSE_DUNKEL, fase=0.01, boden=True)
    for x in (-0.38, 0.38):
        m.kasten((0.62, 0.02, 0.72), (x, -0.38, 1.02), SCHWARZ, fase=0.01, boden=True)
        m.kasten((0.6, 0.02, 0.7), (x, -0.39, 1.03), GLAS, fase=0.008, boden=True)
        for xx in (-0.14, 0.14):
            m.zylinder(0.115, 0.025, (x + xx, -0.37, 1.5), Stoff("stahl-spule", (0.6, 0.6, 0.62), 0.3, 0.9), 28, dreh=(90, 0, 0))
            m.zylinder(0.075, 0.03, (x + xx, -0.37, 1.5), Stoff("farbe-band", (0.18, 0.12, 0.08), 0.6), 24, dreh=(90, 0, 0))
            m.zylinder(0.025, 0.04, (x + xx, -0.37, 1.5), CHROM, 12, dreh=(90, 0, 0))
        m.kasten((0.4, 0.012, 0.12), (x, -0.385, 1.15), GEHAEUSE_DUNKEL, fase=0.003, boden=True)
    farben = (LAMPE_ROT, LAMPE_GELB, LAMPE_GRUEN, GEHAEUSE_DUNKEL, LAMPE_GELB, GEHAEUSE_DUNKEL)
    for reihe in range(5):
        for spalte in range(16):
            s = farben[(spalte * 5 + reihe * 7 + spalte // 3) % 6]
            m.zylinder(0.011, 0.012, (-0.62 + spalte * 0.083, -0.37, 0.48 + reihe * 0.075), s, 8, dreh=(90, 0, 0), fase=0.0)
    m.kasten((1.3, 0.012, 0.4), (0, -0.377, 0.43), GEHAEUSE_DUNKEL, fase=0.004, boden=True)
    for i in range(8):
        m.kasten((1.3, 0.016, 0.012), (0, -0.38, 0.12 + i * 0.03), GEHAEUSE_DUNKEL, fase=0.0)
    m.fertig()


# --- Spinde, Schränke, Betten ----------------------------------------------------------------------------------------

def _spindtuer(m: Modell, x: float, breite: float, y: float, s: Stoff, nummer: int) -> None:
    hoehe = 1.72
    m.kasten((breite - 0.02, 0.018, hoehe), (x, y, 0.12), s, fase=0.006, boden=True)
    for i in range(5):
        for oben in (0.0, 1.32):
            m.kasten((breite * 0.55, 0.012, 0.012), (x, y - 0.012, 0.3 + oben + i * 0.035), SCHWARZ, fase=0.0)
    m.kasten((0.03, 0.03, 0.13), (x + breite * 0.32, y - 0.02, 1.0), CHROM, fase=0.008)
    m.kasten((0.09, 0.006, 0.05), (x, y - 0.012, 1.58), PAPIER, fase=0.0)


@modell
def spinde():
    """Zwei Spinde nebeneinander mit Lüftungsschlitzen, Griffen und Namensschildern. 1,2 × 0,5 × 1,9 m."""
    m = Modell("spinde")
    m.kasten((1.2, 0.48, 1.86), (0, 0.01, 0.04), LACK_GRUEN, fase=0.01, boden=True)
    m.kasten((1.16, 0.44, 0.1), (0, 0.02, 0.0), GEHAEUSE_DUNKEL, fase=0.004, boden=True)
    m.kasten((1.22, 0.5, 0.025), (0, 0.01, 1.89), LACK_GRUEN, fase=0.008, boden=True)
    for i, x in enumerate((-0.3, 0.3)):
        _spindtuer(m, x, 0.58, -0.235, LACK_GRUEN, i)
    m.fertig(wand=0.26)


@modell
def spinde_offen():
    """Wie spinde, die linke Tür steht offen, dahinter ein Haken mit Jacke und ein Brett."""
    m = Modell("spinde_offen")
    m.kasten((1.2, 0.48, 1.86), (0, 0.01, 0.04), LACK_GRUEN, fase=0.01, boden=True)
    m.kasten((1.16, 0.44, 0.1), (0, 0.02, 0.0), GEHAEUSE_DUNKEL, fase=0.004, boden=True)
    m.kasten((1.22, 0.5, 0.025), (0, 0.01, 1.89), LACK_GRUEN, fase=0.008, boden=True)
    m.kasten((0.54, 0.4, 1.7), (-0.3, 0.02, 0.13), SCHWARZ, fase=0.0, boden=True)
    m.kasten((0.54, 0.4, 0.02), (-0.3, 0.0, 1.5), LACK_GRUEN, fase=0.003, boden=True)
    m.polster((0.36, 0.14, 0.7), (-0.3, 0.05, 0.72), DECKE, rund=3, teilung=5)
    _spindtuer(m, 0.3, 0.58, -0.235, LACK_GRUEN, 1)
    # offene Tür, um das linke Scharnier aufgeschwenkt
    import math as _m
    w = 105.0
    mx = -0.59 + 0.29 * _m.cos(_m.radians(w))
    my = -0.245 - 0.29 * _m.sin(_m.radians(w))
    m.kasten((0.56, 0.018, 1.72), (mx, my, 0.12), LACK_GRUEN, fase=0.006, boden=True, dreh=(0, 0, -w))
    m.fertig(wand=0.26)


@modell
def schrank():
    """Blechschrank mit Flügeltüren, Sockel, Lüftung und Schild (Lack umfärbbar: „lack-schrank“). 1,0 × 0,5 × 1,9 m."""
    m = Modell("schrank")
    lack = Stoff("lack-schrank", (0.3, 0.33, 0.31), 0.55, 0.5, eigen=True)
    m.kasten((1.0, 0.48, 1.82), (0, 0.01, 0.06), lack, fase=0.01, boden=True)
    m.kasten((0.96, 0.45, 0.08), (0, 0.02, 0.0), GEHAEUSE_DUNKEL, fase=0.004, boden=True)
    for x in (-0.25, 0.25):
        m.kasten((0.48, 0.018, 1.74), (x, -0.24, 0.1), lack, fase=0.006, boden=True)
        for i in range(4):
            m.kasten((0.28, 0.01, 0.01), (x, -0.251, 1.62 + i * 0.035), SCHWARZ, fase=0.0)
            m.kasten((0.28, 0.01, 0.01), (x, -0.251, 0.22 + i * 0.035), SCHWARZ, fase=0.0)
    m.kasten((0.025, 0.035, 0.22), (-0.03, -0.265, 0.98), CHROM, fase=0.008)
    m.kasten((0.025, 0.035, 0.22), (0.03, -0.265, 0.98), CHROM, fase=0.008)
    m.kasten((0.14, 0.006, 0.07), (0.25, -0.251, 1.4), PAPIER, fase=0.0)
    m.kasten((1.02, 0.5, 0.03), (0, 0.01, 1.88), lack, fase=0.008, boden=True)
    m.fertig(wand=0.26)


@modell
def aktenschrank():
    """Hängeregistratur mit vier Schubladen, Griffmulden und Beschriftungsfeldern. 0,7 × 0,62 × 1,36 m."""
    m = Modell("aktenschrank")
    lack = Stoff("lack-akten", (0.36, 0.37, 0.33), 0.5, 0.45)
    m.kasten((0.7, 0.6, 1.3), (0, 0.01, 0.04), lack, fase=0.01, boden=True)
    m.kasten((0.66, 0.56, 0.05), (0, 0.02, 0.0), GEHAEUSE_DUNKEL, fase=0.004, boden=True)
    for i in range(4):
        z = 0.08 + i * 0.315
        m.kasten((0.66, 0.02, 0.3), (0, -0.29, z), lack, fase=0.006, boden=True)
        m.kasten((0.2, 0.025, 0.03), (0, -0.305, z + 0.19), CHROM, fase=0.006, boden=True)
        m.kasten((0.1, 0.006, 0.045), (0, -0.302, z + 0.235), PAPIER, fase=0.0)
    m.kasten((0.72, 0.62, 0.025), (0, 0.01, 1.34), lack, fase=0.008, boden=True)
    m.fertig(wand=0.31)


@modell
def werkzeugschrank():
    """Werkzeugschrank mit zwei Türen, Griffleisten und Rollen-Unterbau. 1,0 × 0,5 × 1,95 m."""
    m = Modell("werkzeugschrank")
    m.kasten((1.0, 0.48, 1.86), (0, 0.01, 0.04), LACK_ROT, fase=0.01, boden=True)
    m.kasten((0.96, 0.44, 0.06), (0, 0.02, 0.0), GEHAEUSE_DUNKEL, fase=0.004, boden=True)
    for x in (-0.25, 0.25):
        m.kasten((0.48, 0.016, 1.1), (x, -0.235, 0.8), LACK_ROT, fase=0.005, boden=True)
        m.kasten((0.025, 0.03, 0.18), (x * 0.2, -0.255, 1.3), CHROM, fase=0.006)
    for i in range(5):
        m.kasten((0.96, 0.016, 0.12), (0, -0.235, 0.1 + i * 0.14), LACK_ROT, fase=0.004, boden=True)
        m.kasten((0.6, 0.02, 0.018), (0, -0.25, 0.19 + i * 0.14), STAHL_HELL, fase=0.004)
    m.kasten((1.04, 0.52, 0.04), (0, 0.01, 1.9), GEHAEUSE_DUNKEL, fase=0.008, boden=True)
    m.fertig(wand=0.26)


@modell
def schaltschrank():
    """Schaltschrank mit Sichtfenster, Meldeleuchten, Typenschild und Kabelkanal. 0,9 × 0,5 × 2,1 m (+ Kanal)."""
    m = Modell("schaltschrank")
    m.kasten((0.88, 0.48, 2.04), (0, 0.01, 0.06), LACK_GRAU, fase=0.01, boden=True)
    m.kasten((0.84, 0.44, 0.08), (0, 0.02, 0.0), GEHAEUSE_DUNKEL, fase=0.004, boden=True)
    m.kasten((0.84, 0.016, 1.94), (0, -0.235, 0.1), LACK_GRAU, fase=0.006, boden=True)
    m.kasten((0.5, 0.01, 0.32), (0, -0.245, 1.3), SCHWARZ, fase=0.004, boden=True)
    m.kasten((0.48, 0.01, 0.3), (0, -0.25, 1.31), GLAS, fase=0.004, boden=True)
    for i in range(6):
        m.kasten((0.06, 0.02, 0.18), (-0.17 + i * 0.07, -0.24, 1.38), Stoff("farbe-schalter", (0.18, 0.18, 0.2), 0.5), fase=0.004, boden=True)
    for i, s in enumerate((LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT)):
        m.zylinder(0.022, 0.02, (-0.2 + i * 0.1, -0.245, 1.82), STAHL_DUNKEL, 16, dreh=(90, 0, 0))
        m.zylinder(0.016, 0.012, (-0.2 + i * 0.1, -0.262, 1.82), s, 14, dreh=(90, 0, 0))
    m.kasten((0.3, 0.006, 0.14), (0.15, -0.247, 1.05), PAPIER, fase=0.0)
    m.kasten((0.04, 0.04, 0.14), (0.33, -0.26, 1.0), STAHL_DUNKEL, fase=0.008)
    m.kasten((0.2, 0.12, 0.6), (0, 0.15, 2.1), GEHAEUSE_DUNKEL, fase=0.008, boden=True)
    m.kasten((0.14, 0.006, 0.1), (0, -0.247, 0.25), WARN, fase=0.0)
    m.fertig(wand=0.26)


@modell
def stockbett():
    """Etagenbett aus Stahlrohr mit Matratzen, Decken, Kissen und Leiter. 1,0 × 2,05 × 1,85 m (längs y)."""
    m = Modell("stockbett")
    s = LACK_OLIV
    for x in (-0.46, 0.46):
        for y in (-0.98, 0.98):
            m.rohr([(x, y, 0.0), (x, y, 1.85)], 0.022, s, 10)
            m.zylinder(0.028, 0.02, (x, y, 0.0), GUMMI, 10)
    for z in (0.32, 1.32):
        for x in (-0.46, 0.46):
            m.rohr([(x, -0.98, z), (x, 0.98, z)], 0.018, s, 10)
        for y in (-0.98, 0.98):
            m.rohr([(-0.46, y, z), (0.46, y, z)], 0.018, s, 10)
            m.rohr([(-0.46, y, z + 0.33), (0.46, y, z + 0.33)], 0.014, s, 8)
        m.kasten((0.9, 1.94, 0.02), (0, 0, z + 0.0), GITTER, fase=0.0)
        m.polster((0.88, 1.92, 0.14), (0, 0, z + 0.015), MATRATZE, rund=5, teilung=6)
        m.polster((0.9, 1.25, 0.05), (0, 0.3, z + 0.135), DECKE, rund=4, teilung=6, bauch=0.02)
        m.polster((0.55, 0.3, 0.11), (0, -0.72, z + 0.14), Stoff("stoff-kissen", (0.6, 0.6, 0.55), 0.95), rund=3, teilung=6)
    for z in (0.55, 0.8, 1.05, 1.55):
        m.rohr([(0.46, 0.6, z), (0.46, 0.98, z)], 0.012, s, 8)
    m.rohr([(0.46, 0.6, 0.32), (0.46, 0.6, 1.66)], 0.016, s, 8)
    m.fertig()


# --- Lager -----------------------------------------------------------------------------------------------------------

@modell
def regal_schwer():
    """Schwerlastregal: gelochte Stützen, Traversen, Gitterböden, Kreuzverband. 1,0 × 2,5 × 3,6 m (längs y), Böden bei
    0,15 · 1,3 · 2,45 · 3,55 m."""
    m = Modell("regal_schwer")
    for x in (-0.46, 0.46):
        for y in (-1.21, 1.21):
            m.kasten((0.08, 0.06, 3.6), (x, y, 0.0), LACK_BLAU, fase=0.006, boden=True)
            m.kasten((0.14, 0.12, 0.01), (x, y, 0.0), STAHL, fase=0.002, boden=True)
            for i in range(34):
                m.kasten((0.012, 0.062, 0.03), (x - math.copysign(0.02, x), y, 0.2 + i * 0.1), SCHWARZ, fase=0.0)
        # Kreuzverband an der Stirnseite
        for y in (-1.21, 1.21):
            for z0 in (0.3, 1.5, 2.7):
                m.rohr([(-0.42, y, z0), (0.42, y, z0 + 1.0)], 0.012, LACK_BLAU, 6)
                m.rohr([(0.42, y, z0), (-0.42, y, z0 + 1.0)], 0.012, LACK_BLAU, 6)
    for z in (0.15, 1.3, 2.45, 3.55):
        for x in (-0.47, 0.47):
            m.kasten((0.05, 2.36, 0.11), (x, 0, z - 0.11), LACK_ORANGE, fase=0.006, boden=True)
        m.kasten((0.9, 2.36, 0.02), (0, 0, z - 0.02), GITTER, fase=0.0, boden=True)
        for y in (-0.8, 0.0, 0.8):
            m.kasten((0.88, 0.04, 0.03), (0, y, z - 0.05), STAHL, fase=0.004, boden=True)
    m.fertig(verdeckung=0.6, strahlen=24)


@modell
def kiste_holz():
    """Holzkiste mit Rahmenlatten und Eckleisten. 0,8 × 0,6 × 0,6 m."""
    m = Modell("kiste_holz")
    gx, gy, gz = 0.8, 0.6, 0.6
    m.kasten((gx - 0.04, gy - 0.04, gz - 0.04), (0, 0, 0.02), HOLZ_KISTE, fase=0.004, boden=True)
    latte = Stoff("holz-latte", (0.52, 0.39, 0.24), 0.85)
    for y in (-gy / 2, gy / 2):
        for z in (0.04, gz - 0.04):
            m.kasten((gx, 0.03, 0.08), (0, y, z), latte, fase=0.006)
        for x in (-gx / 2 + 0.04, gx / 2 - 0.04):
            m.kasten((0.08, 0.03, gz), (x, y, 0.0), latte, fase=0.006, boden=True)
        m.kasten((0.06, 0.025, math.hypot(gx - 0.16, gz - 0.16)), (0, y, gz / 2), latte, fase=0.005,
                 dreh=(0, math.degrees(math.atan2(gx - 0.16, gz - 0.16)), 0))
    for x in (-gx / 2, gx / 2):
        for z in (0.04, gz - 0.04):
            m.kasten((0.03, gy, 0.08), (x, 0, z), latte, fase=0.006)
    m.kasten((0.3, 0.004, 0.12), (0.12, -gy / 2 - 0.016, 0.3), Stoff("farbe-schablone", (0.12, 0.12, 0.1), 0.9), fase=0.0)
    m.fertig()


@modell
def kiste_stahl():
    """Transportkiste aus Stahlblech mit Sicken, Griffen und Spannverschlüssen. 0,9 × 0,5 × 0,45 m."""
    m = Modell("kiste_stahl")
    m.kasten((0.9, 0.5, 0.36), (0, 0, 0.0), LACK_OLIV, fase=0.02, boden=True, segmente=3)
    m.kasten((0.92, 0.52, 0.1), (0, 0, 0.35), LACK_OLIV, fase=0.025, boden=True, segmente=3)
    for x in (-0.25, 0.0, 0.25):
        m.kasten((0.06, 0.505, 0.26), (x, 0, 0.05), LACK_OLIV, fase=0.012, boden=True)
    for y in (-0.262, 0.262):
        for x in (-0.3, 0.3):
            m.kasten((0.06, 0.02, 0.08), (x, y, 0.3), STAHL_HELL, fase=0.006, boden=True)
    for x in (-0.47, 0.47):
        m.rohr([(x, -0.07, 0.24), (x * 1.04, -0.07, 0.2), (x * 1.04, 0.07, 0.2), (x, 0.07, 0.24)], 0.01, STAHL_DUNKEL, 8)
    m.kasten((0.2, 0.004, 0.08), (0, -0.252, 0.18), Stoff("farbe-schablone-hell", (0.75, 0.72, 0.6), 0.9), fase=0.0)
    m.fertig()


@modell
def munitionsdose():
    """Munitionsdose aus Blech mit Klappgriff und Verschlusshebel. 0,3 × 0,16 × 0,2 m (längs x)."""
    m = Modell("munitionsdose")
    m.kasten((0.3, 0.155, 0.17), (0, 0, 0.0), LACK_OLIV, fase=0.008, boden=True)
    m.kasten((0.31, 0.165, 0.03), (0, 0, 0.165), LACK_OLIV, fase=0.008, boden=True)
    m.rohr([(-0.07, 0, 0.196), (-0.06, 0, 0.215), (0.06, 0, 0.215), (0.07, 0, 0.196)], 0.006, STAHL_DUNKEL, 6)
    m.kasten((0.04, 0.02, 0.08), (0.17, 0, 0.12), STAHL_DUNKEL, fase=0.004, boden=True)
    m.kasten((0.12, 0.003, 0.05), (0, -0.079, 0.07), Stoff("farbe-schablone-gelb", (0.8, 0.65, 0.2), 0.8), fase=0.0)
    m.fertig(weite=0.15)


@modell
def karton():
    """Pappkarton mit Klebeband und leicht gewölbtem Deckel. 0,6 × 0,4 × 0,4 m."""
    m = Modell("karton")
    m.polster((0.6, 0.4, 0.4), (0, 0, 0.0), KARTON, rund=14, teilung=5, bauch=0.008)
    m.kasten((0.62, 0.07, 0.006), (0, 0, 0.406), KLEBEBAND, fase=0.0)
    m.kasten((0.07, 0.006, 0.12), (0, -0.203, 0.34), KLEBEBAND, fase=0.0)
    m.kasten((0.07, 0.006, 0.12), (0, 0.203, 0.34), KLEBEBAND, fase=0.0)
    m.kasten((0.14, 0.003, 0.1), (-0.16, -0.201, 0.2), PAPIER, fase=0.0)
    m.fertig()


@modell
def fass():
    """Stahlfass mit Rollsicken, Falz und Spundlöchern. Ø 0,58 × 0,88 m."""
    m = Modell("fass")
    r = 0.29
    profil = [(0.0, 0.0), (r - 0.02, 0.0), (r, 0.012), (r + 0.006, 0.03), (r, 0.05), (r, 0.27), (r + 0.012, 0.29),
              (r + 0.012, 0.31), (r, 0.33), (r, 0.55), (r + 0.012, 0.57), (r + 0.012, 0.59), (r, 0.61), (r, 0.83),
              (r + 0.006, 0.85), (r, 0.868), (r - 0.012, 0.874), (r - 0.018, 0.862), (0.0, 0.862)]
    m.drehteil(profil, (0, 0, 0), Stoff("lack-fass", (0.12, 0.2, 0.36), 0.5, 0.5, eigen=True), 32)
    m.zylinder(0.03, 0.012, (0.17, 0.0, 0.862), STAHL_DUNKEL, 12)
    m.zylinder(0.022, 0.012, (-0.18, 0.05, 0.862), STAHL_DUNKEL, 10)
    m.kasten((0.2, 0.004, 0.16), (0, -r - 0.001, 0.4), Stoff("farbe-etikett", (0.75, 0.7, 0.45), 0.8), fase=0.0)
    m.fertig()


@modell
def kanister():
    """Benzinkanister mit drei Griffen und Prägung. 0,35 × 0,17 × 0,47 m."""
    m = Modell("kanister")
    m.polster((0.35, 0.165, 0.42), (0, 0, 0.0), LACK_ROT, rund=10, teilung=6)
    for x in (-0.09, 0.0, 0.09):
        m.kasten((0.03, 0.06, 0.05), (x, 0, 0.42), LACK_ROT, fase=0.008, boden=True)
    m.kasten((0.22, 0.06, 0.02), (0, 0, 0.46), LACK_ROT, fase=0.008, boden=True)
    m.zylinder(0.025, 0.05, (0.13, 0, 0.4), STAHL, 12, dreh=(0, 35, 0))
    for y in (-0.084, 0.084):
        m.polster((0.26, 0.01, 0.3), (0, y, 0.06), LACK_ROT, rund=8, teilung=4)
    m.fertig()


@modell
def palette():
    """Holzpalette (Europalette). 1,2 × 0,8 × 0,144 m (längs y)."""
    m = Modell("palette")
    holz = Stoff("holz-palette", (0.56, 0.44, 0.3), 0.9)
    for x in (-0.33, 0.0, 0.33):
        for y in (-0.53, 0.0, 0.53):
            m.kasten((0.14 if x else 0.14, 0.14 if y else 0.14, 0.078), (x + (0.0 if x else 0.0), y, 0.022), Stoff("holz-klotz", (0.48, 0.38, 0.27), 0.9), fase=0.004, boden=True)
        m.kasten((0.1, 1.2, 0.022), (x, 0, 0.0), holz, fase=0.003, boden=True)
    for y in (-0.53, 0.0, 0.53):
        m.kasten((0.8, 0.145, 0.022), (0, y, 0.1), holz, fase=0.003, boden=True)
    for x in (-0.345, -0.17, 0.0, 0.17, 0.345):
        m.kasten((0.1 if abs(x) < 0.3 else 0.145, 1.2, 0.022), (x, 0, 0.122), holz, fase=0.003, boden=True)
    m.fertig()


@modell
def gabelstapler():
    """Gabelstapler: Fahrerkabine mit Schutzdach, Hubmast, Gabel; Gabel nach −y. 1,2 × 2,9 × 2,35 m."""
    m = Modell("gabelstapler")
    gelb = LACK_GELB
    # Rahmen und Gegengewicht
    m.kasten((1.1, 1.6, 0.55), (0, 0.15, 0.3), gelb, fase=0.03, boden=True, segmente=3)
    m.polster((1.12, 0.55, 0.75), (0, 0.78, 0.28), gelb, rund=6, teilung=6)
    m.kasten((0.9, 0.2, 0.1), (0, 1.0, 0.95), STAHL_DUNKEL, fase=0.02, boden=True)
    # Räder
    for x in (-0.5, 0.5):
        for y in (-0.42, 0.72):
            rr = 0.27 if y < 0 else 0.23
            m.zylinder(rr, 0.2, (x * 1.0 - (0.1 if x < 0 else -0.1) * 0, y, rr), GUMMI, 24, dreh=(0, 90, 0), fase=0.03)
            m.zylinder(rr * 0.55, 0.205, (x, y, rr), STAHL_DUNKEL, 16, dreh=(0, 90, 0), fase=0.01)
    # Sitz und Lenkung
    m.polster((0.48, 0.45, 0.1), (0, 0.45, 0.86), Stoff("farbe-sitz-schwarz", (0.07, 0.07, 0.07), 0.7), rund=4, teilung=5)
    m.polster((0.48, 0.1, 0.45), (0, 0.66, 0.95), Stoff("farbe-sitz-schwarz", (0.07, 0.07, 0.07), 0.7), rund=4, teilung=5, dreh=(-10, 0, 0))
    m.rohr([(0, -0.25, 0.85), (0, -0.05, 1.2)], 0.025, STAHL_DUNKEL, 10)
    m.ring(0.17, 0.016, (0, -0.02, 1.23), GUMMI, 24, 8, dreh=(-60, 0, 0))
    m.kasten((0.9, 0.35, 0.3), (0, -0.33, 0.85), gelb, fase=0.03, boden=True)
    # Schutzdach
    for x in (-0.5, 0.5):
        m.rohr([(x, -0.42, 1.12), (x, -0.4, 2.3)], 0.035, STAHL_DUNKEL, 10)
        m.rohr([(x, 0.85, 1.0), (x, 0.8, 2.3)], 0.035, STAHL_DUNKEL, 10)
    m.kasten((1.1, 1.35, 0.05), (0, 0.2, 2.3), STAHL_DUNKEL, fase=0.01, boden=True)
    for i in range(6):
        m.kasten((1.06, 0.04, 0.06), (0, -0.3 + i * 0.2, 2.28), gelb, fase=0.01, boden=True)
    # Hubmast und Gabel
    for x in (-0.3, 0.3):
        m.kasten((0.09, 0.12, 2.45), (x, -0.65, 0.05), STAHL_DUNKEL, fase=0.01, boden=True)
        m.kasten((0.07, 0.1, 2.3), (x * 0.78, -0.7, 0.12), STAHL, fase=0.01, boden=True)
    for z in (0.3, 1.4, 2.4):
        m.kasten((0.72, 0.1, 0.08), (0, -0.66, z), STAHL_DUNKEL, fase=0.01)
    m.kasten((0.86, 0.06, 0.44), (0, -0.76, 0.75), STAHL_DUNKEL, fase=0.01, boden=True)
    for x in (-0.25, 0.25):
        m.kasten((0.1, 0.05, 0.42), (x, -0.8, 0.43), STAHL, fase=0.01, boden=True)
        m.kasten((0.1, 1.05, 0.045), (x, -1.32, 0.43), STAHL, fase=0.008, boden=True)
    m.rohr([(-0.2, -0.6, 0.6), (-0.2, -0.58, 2.2)], 0.012, GUMMI, 8)
    m.rohr([(0.2, -0.6, 0.6), (0.2, -0.58, 2.2)], 0.012, GUMMI, 8)
    # Warnleuchte und Streifen am Heck
    m.zylinder(0.06, 0.04, (0.35, 0.75, 2.35), STAHL_DUNKEL, 14)
    m.zylinder(0.05, 0.08, (0.35, 0.75, 2.39), LAMPE_GELB, 14, radius_oben=0.035)
    m.kasten((1.0, 0.01, 0.12), (0, 1.056, 0.55), WARN, fase=0.0)
    m.fertig()


@modell
def lore():
    """Förderwagen (Lore) mit Schutt auf vier Rädern. 1,1 × 1,7 × 1,15 m (längs y)."""
    m = Modell("lore")
    rost = Stoff("stahl-rost", (0.32, 0.22, 0.14), 0.75, 0.6)
    # Mulde: oben weiter als unten
    m.drehteil([(0.0, 0.38), (0.62, 0.38), (0.82, 1.12), (0.78, 1.12), (0.58, 0.42), (0.0, 0.42)], (0, 0, 0), rost, 4,
               dreh=(0, 0, 45))
    for z in (0.6, 0.95):
        m.kasten((1.1, 0.04, 0.05), (0, -0.0, z), rost, fase=0.005, dreh=(0, 0, 0))
    m.kasten((0.9, 1.5, 0.1), (0, 0, 0.3), STAHL_DUNKEL, fase=0.01, boden=True)
    m.polster((0.95, 0.95, 0.2), (0, 0, 0.95), Stoff("beton-schutt", (0.3, 0.29, 0.27), 0.95), rund=2.6, teilung=7)
    for x in (-0.5, 0.5):
        for y in (-0.5, 0.5):
            m.zylinder(0.2, 0.07, (x, y, 0.2), STAHL_DUNKEL, 20, dreh=(0, 90, 0), fase=0.01)
            m.zylinder(0.22, 0.02, (x - math.copysign(0.035, x), y, 0.2), STAHL_DUNKEL, 20, dreh=(0, 90, 0), fase=0.004)
    m.rohr([(-0.5, -0.5, 0.2), (0.5, -0.5, 0.2)], 0.025, STAHL_DUNKEL, 8)
    m.rohr([(-0.5, 0.5, 0.2), (0.5, 0.5, 0.2)], 0.025, STAHL_DUNKEL, 8)
    for y in (-0.88, 0.88):
        m.kasten((0.2, 0.1, 0.1), (0, y, 0.32), STAHL_DUNKEL, fase=0.01)
    m.fertig()


@modell
def kabeltrommel():
    """Kabeltrommel aus Holz, auf der Seite liegend (Achse x). Ø 1,7 × 1,0 m."""
    m = Modell("kabeltrommel")
    holz = Stoff("holz-trommel", (0.4, 0.28, 0.17), 0.9)
    for x in (-0.45, 0.45):
        m.zylinder(0.85, 0.07, (x - 0.035, 0, 0.85), holz, 28, dreh=(0, 90, 0), fase=0.012)
        for w in range(0, 360, 45):
            m.kasten((0.08, 0.02, 1.5), (x + math.copysign(0.045, x), 0, 0.85), Stoff("holz-trommel-dunkel", (0.3, 0.2, 0.12), 0.9),
                     fase=0.004, dreh=(w, 0, 0))
        m.zylinder(0.09, 0.02, (x + math.copysign(0.035, x) - 0.01, 0, 0.85), STAHL_DUNKEL, 14, dreh=(0, 90, 0))
    m.zylinder(0.55, 0.82, (-0.41, 0, 0.85), Stoff("gummi-kabel", (0.06, 0.06, 0.06), 0.7), 28, dreh=(0, 90, 0), fase=0.0)
    for i in range(14):
        m.ring(0.55, 0.028, (-0.38 + i * 0.058, 0, 0.85), Stoff("gummi-kabel", (0.06, 0.06, 0.06), 0.7), 28, 6, dreh=(0, 90, 0))
    m.rohr([(0.35, -0.5, 1.12), (0.4, -0.75, 0.6), (0.45, -0.85, 0.02), (0.3, -1.2, 0.02)], 0.028,
           Stoff("gummi-kabel", (0.06, 0.06, 0.06), 0.7), 8, glatt=3)
    m.fertig()


@modell
def leitwand():
    """Betonleitwand mit Profil, Hebeösen und Warnstreifen. 2,4 × 0,62 × 0,9 m (längs x)."""
    m = Modell("leitwand")
    beton = Stoff("beton-leitwand", (0.55, 0.54, 0.5), 0.9)
    m.platte([(-1.2, -0.31), (1.2, -0.31), (1.2, 0.31), (-1.2, 0.31)], 0.08, (0, 0, 0), beton, fase=0.01)
    for seite in (-1, 1):
        m.kasten((2.4, 0.1, 0.24), (0, seite * 0.25, 0.08), beton, fase=0.01, boden=True, dreh=(seite * 24, 0, 0))
        m.kasten((2.4, 0.1, 0.6), (0, seite * 0.135, 0.29), beton, fase=0.012, boden=True, dreh=(seite * 6, 0, 0))
        m.kasten((2.38, 0.008, 0.1), (0, seite * 0.27, 0.2), WARN, fase=0.0, dreh=(seite * 24, 0, 0))
    m.kasten((2.4, 0.22, 0.1), (0, 0, 0.8), beton, fase=0.012, boden=True)
    for x in (-0.7, 0.7):
        m.ring(0.05, 0.012, (x, 0, 0.92), STAHL_DUNKEL, 14, 6, dreh=(90, 0, 0))
    m.fertig()


@modell
def automat():
    """Getränkeautomat mit leuchtender Front, Wahltasten, Münzschlitz und Ausgabe. 1,0 × 0,8 × 1,9 m."""
    m = Modell("automat")
    lack = Stoff("lack-automat", (0.45, 0.08, 0.06), 0.4, 0.5, eigen=True)
    m.kasten((1.0, 0.78, 1.82), (0, 0.01, 0.06), lack, fase=0.02, boden=True, segmente=3)
    m.kasten((0.96, 0.74, 0.06), (0, 0.02, 0.0), GEHAEUSE_DUNKEL, fase=0.006, boden=True)
    m.kasten((0.7, 0.2, 1.22), (-0.12, -0.31, 0.59), CHROM, fase=0.01, boden=True)
    m.kasten((0.64, 0.02, 1.15), (-0.12, -0.2, 0.625), Stoff("leucht-front", (1.0, 0.85, 0.7), 0.3, 0.0, 1.4), fase=0.004, boden=True)
    m.kasten((0.64, 0.01, 1.15), (-0.12, -0.405, 0.625), GLAS, fase=0.003, boden=True)
    for i in range(4):
        m.kasten((0.64, 0.18, 0.015), (-0.12, -0.3, 0.76 + i * 0.25), STAHL_HELL, fase=0.003)
        for k in range(5):
            m.zylinder(0.032, 0.12, (-0.37 + k * 0.125, -0.33, 0.768 + i * 0.25), Stoff("farbe-dose" if (i + k) % 3 else "farbe-dose-hell", (0.75, 0.12, 0.08) if (i + k) % 3 else (0.85, 0.8, 0.75), 0.35), 12)
    m.kasten((0.16, 0.02, 0.5), (0.34, -0.4, 1.0), STAHL_DUNKEL, fase=0.006, boden=True)
    for i in range(6):
        m.kasten((0.1, 0.012, 0.045), (0.34, -0.412, 1.1 + i * 0.06), Stoff("farbe-taste", (0.72, 0.7, 0.64), 0.5), fase=0.003)
    m.kasten((0.06, 0.012, 0.012), (0.34, -0.412, 1.05), SCHWARZ, fase=0.0)
    m.kasten((0.6, 0.04, 0.2), (-0.12, -0.4, 0.22), SCHWARZ, fase=0.01, boden=True)
    m.kasten((0.62, 0.02, 0.04), (-0.12, -0.42, 0.42), CHROM, fase=0.006, boden=True)
    m.kasten((1.02, 0.8, 0.12), (0, 0.01, 1.88), lack, fase=0.02, boden=True)
    m.kasten((0.8, 0.012, 0.08), (0, -0.396, 1.9), Stoff("leucht-band", (1.0, 0.9, 0.75), 0.3, 0.0, 1.0), fase=0.0, boden=True)
    m.fertig(wand=0.42)


# --- Wohnen (alle Etagen) --------------------------------------------------------------------------------------------

@modell
def sofa():
    """Ledersofa mit drei Sitzkissen, Rückenpolstern, gerollten Armlehnen und gedrechselten Füßen. 2,3 × 0,95 × 0,85 m."""
    m = Modell("sofa")
    s = LEDER
    m.polster((2.1, 0.85, 0.28), (0, 0.03, 0.12), s, rund=7, teilung=8)
    for i in range(3):
        m.polster((0.66, 0.68, 0.16), (-0.68 + i * 0.68, -0.04, 0.36), s, rund=4.5, teilung=7, bauch=0.012)
        m.polster((0.66, 0.2, 0.44), (-0.68 + i * 0.68, 0.32, 0.4), s, rund=4, teilung=7, dreh=(-12, 0, 0))
    m.polster((2.1, 0.2, 0.62), (0, 0.4, 0.22), s, rund=7, teilung=8)
    for x in (-1.08, 1.08):
        m.polster((0.2, 0.9, 0.44), (x, 0.02, 0.12), s, rund=6, teilung=7)
        m.zylinder(0.13, 0.9, (x, -0.43, 0.58), s, 20, dreh=(-90, 0, 0), fase=0.04)
        for y in (-0.36, 0.38):
            m.drehteil([(0.0, 0.0), (0.022, 0.0), (0.03, 0.04), (0.035, 0.1), (0.0, 0.1)], (x * 0.95, y, 0.02), HOLZ_DUNKEL, 12)
    m.fertig()


@modell
def sessel():
    """Ohrensessel: Sitzkissen, hohe Lehne mit Ohren, Armlehnen, kurze Füße. 0,9 × 0,85 × 1,1 m."""
    m = Modell("sessel")
    s = LEDER
    m.polster((0.86, 0.8, 0.3), (0, 0.0, 0.1), s, rund=6, teilung=7)
    m.polster((0.62, 0.62, 0.14), (0, -0.06, 0.38), s, rund=4.5, teilung=7, bauch=0.012)
    m.polster((0.78, 0.2, 0.75), (0, 0.32, 0.32), s, rund=5, teilung=7, dreh=(-8, 0, 0))
    for x in (-0.36, 0.36):
        m.polster((0.15, 0.72, 0.32), (x, 0.0, 0.32), s, rund=5, teilung=6)
        m.polster((0.16, 0.26, 0.42), (x * 1.02, 0.28, 0.62), s, rund=4, teilung=6, dreh=(-8, 0, math.copysign(10, x)))
        for y in (-0.34, 0.34):
            m.drehteil([(0.0, 0.0), (0.02, 0.0), (0.028, 0.06), (0.03, 0.1), (0.0, 0.1)], (x * 1.05, y, 0.0), HOLZ_DUNKEL, 12)
    m.fertig()


@modell
def stuhl_lehne():
    """Stuhl mit hoher Lehne, gepolstertem Sitz und Rückenfeld (Chefetage). 0,48 × 0,5 × 1,08 m."""
    m = Modell("stuhl_lehne")
    samt = Stoff("samt", (0.34, 0.06, 0.08), 0.95, eigen=True)
    for x in (-0.2, 0.2):
        m.drehteil([(0.0, 0.0), (0.018, 0.0), (0.022, 0.05), (0.02, 0.2), (0.026, 0.25), (0.022, 0.3), (0.024, 0.44), (0.0, 0.44)],
                   (x, -0.2, 0.0), HOLZ_DUNKEL, 12)
        m.kasten((0.045, 0.045, 1.06), (x, 0.21, 0.0), HOLZ_DUNKEL, fase=0.008, boden=True, dreh=(-6, 0, 0))
    m.kasten((0.46, 0.46, 0.05), (0, 0.0, 0.42), HOLZ_DUNKEL, fase=0.01, boden=True)
    m.polster((0.42, 0.42, 0.07), (0, -0.01, 0.46), samt, rund=4, teilung=6, bauch=0.012)
    m.kasten((0.44, 0.04, 0.08), (0, 0.24, 0.98), HOLZ_DUNKEL, fase=0.012, boden=True, dreh=(-6, 0, 0))
    m.polster((0.34, 0.03, 0.42), (0, 0.205, 0.52), samt, rund=4, teilung=6, dreh=(-6, 0, 0))
    m.rohr([(-0.18, 0.0, 0.2), (0.18, 0.0, 0.2)], 0.012, HOLZ_DUNKEL, 8)
    m.fertig()



# --- Lampen (Beleuchtung): Leuchtendes heißt leucht-…, Beleuchtung gibt jeder Lampe ihr eigenes Material ----------------

ROEHRE = Stoff("leucht-roehre", (0.92, 0.95, 1.0), 0.3, 0.0, 5.0)
BIRNE = Stoff("leucht-birne", (1.0, 0.8, 0.55), 0.3, 0.0, 6.0)
NOTGLAS = Stoff("leucht-not", (1.0, 0.12, 0.05), 0.3, 0.0, 4.0)


@modell
def neonleuchte():
    """Feuchtraum-Leuchte: Wanne mit weißem Spiegel, zwei Röhren, Schutzgitter, Abhänger. Röhren längs y, Mitte z = 0."""
    m = Modell("neonleuchte")
    lang = 1.66
    m.kasten((0.24, lang, 0.07), (0, 0, 0.055), LACK_GRAU, fase=0.012, boden=True)
    m.kasten((0.2, lang - 0.04, 0.02), (0, 0, 0.04), LACK_WEISS, fase=0.006, boden=True)
    for x in (-0.05, 0.05):
        m.zylinder(0.016, lang - 0.1, (x, -(lang - 0.1) / 2, 0.0), ROEHRE, 10, dreh=(-90, 0, 0), fase=0.0)
    for y in (-lang / 2 + 0.03, lang / 2 - 0.03):
        m.kasten((0.2, 0.05, 0.07), (0, y, -0.03), STAHL_DUNKEL, fase=0.008, boden=True)
    for i in range(6):
        y = -0.6 + i * 0.24
        m.rohr([(-0.1, y, 0.04), (-0.1, y, -0.03), (0.1, y, -0.03), (0.1, y, 0.04)], 0.004, STAHL, 6)
    m.rohr([(-0.1, -lang / 2 + 0.06, -0.03), (-0.1, lang / 2 - 0.06, -0.03)], 0.004, STAHL, 6)
    m.rohr([(0.1, -lang / 2 + 0.06, -0.03), (0.1, lang / 2 - 0.06, -0.03)], 0.004, STAHL, 6)
    for y in (-0.6, 0.6):
        m.rohr([(0, y, 0.12), (0, y, 0.5)], 0.004, STAHL_DUNKEL, 6, deckel=False)
        m.zylinder(0.02, 0.02, (0, y, 0.12), STAHL_DUNKEL, 10)
    m.fertig(verdeckung=0.5, boden=False, weite=0.15, strahlen=24)


@modell
def haengelampe():
    """Emaillierte Hängelampe: dunkelgrüner Schirm, innen weiß, Fassung, Birne im Gitter, Kabel. Schirmrand bei z = −0.14."""
    m = Modell("haengelampe")
    aussen = Stoff("lack-schirm", (0.16, 0.22, 0.19), 0.4, 0.3)
    innen = Stoff("lack-email", (0.85, 0.84, 0.78), 0.25, 0.1)
    m.drehteil([(0.4, -0.14), (0.405, -0.13), (0.3, -0.04), (0.13, 0.08), (0.07, 0.12), (0.0, 0.13)], (0, 0, 0), aussen, 32)
    m.drehteil([(0.0, 0.11), (0.065, 0.105), (0.12, 0.065), (0.29, -0.05), (0.392, -0.14)], (0, 0, 0), innen, 32)
    m.ring(0.398, 0.008, (0, 0, -0.138), aussen, 32, 6)
    m.zylinder(0.045, 0.08, (0, 0, -0.02), STAHL_DUNKEL, 14)
    m.kugel(0.07, (0, 0, -0.1), BIRNE, 14)
    for w in range(0, 360, 60):
        x, y = 0.09 * math.cos(math.radians(w)), 0.09 * math.sin(math.radians(w))
        m.rohr([(x * 0.5, y * 0.5, -0.03), (x, y, -0.1), (x * 0.4, y * 0.4, -0.19)], 0.003, STAHL_DUNKEL, 5, glatt=2)
    m.zylinder(0.03, 0.06, (0, 0, 0.12), STAHL_DUNKEL, 12)
    m.rohr([(0, 0, 0.18), (0, 0, 1.7)], 0.007, GUMMI, 6, deckel=False)
    m.fertig(verdeckung=0.4, boden=False, weite=0.2, strahlen=24)


@modell
def notlampe():
    """Notleuchte an der Wand: Gussgehäuse, rote Haube, Schutzbügel. Mitte des Gehäuses im Ursprung, Haube nach −y."""
    m = Modell("notlampe")
    guss = Stoff("stahl-guss", (0.14, 0.14, 0.14), 0.6, 0.6)
    m.kasten((0.36, 0.08, 0.2), (0, 0.02, 0), guss, fase=0.014, segmente=2)
    m.polster((0.3, 0.06, 0.13), (0, -0.04, 0), NOTGLAS, rund=4, teilung=5, boden=False)
    for x in (-0.09, 0.0, 0.09):
        m.rohr([(x, -0.02, 0.085), (x, -0.085, 0.07), (x, -0.095, 0.0), (x, -0.085, -0.07), (x, -0.02, -0.085)], 0.005, guss, 6, glatt=2)
    for x in (-0.16, 0.16):
        m.zylinder(0.012, 0.01, (x, -0.02, 0.07), STAHL, 8, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.5, boden=False, wand=0.06, weite=0.1, strahlen=24)


@modell
def kaefiglampe():
    """Glühbirne im Drahtkorb mit Fassung und Deckenplatte. Birnenmitte im Ursprung."""
    m = Modell("kaefiglampe")
    m.kugel(0.06, (0, 0, 0), BIRNE, 14)
    m.zylinder(0.035, 0.08, (0, 0, 0.04), STAHL_DUNKEL, 12)
    m.zylinder(0.07, 0.02, (0, 0, 0.12), STAHL_DUNKEL, 16)
    for w in range(0, 360, 45):
        x, y = math.cos(math.radians(w)), math.sin(math.radians(w))
        m.rohr([(x * 0.06, y * 0.06, 0.12), (x * 0.1, y * 0.1, 0.05), (x * 0.1, y * 0.1, -0.06), (x * 0.03, y * 0.03, -0.11)], 0.004, STAHL_DUNKEL, 5, glatt=2)
    m.ring(0.1, 0.004, (0, 0, 0.0), STAHL_DUNKEL, 20, 5)
    m.fertig(verdeckung=0.3, boden=False, weite=0.1, strahlen=16)


@modell
def stativ():
    """Dreibeinstativ des Akku-Scheinwerfers mit Mittelsäule, Akku-Kasten und Kabel. Kopf sitzt bei z = 1,8."""
    m = Modell("stativ")
    for w in (0, 120, 240):
        x, y = math.sin(math.radians(w)), math.cos(math.radians(w))
        m.rohr([(x * 0.42, y * 0.42, 0.0), (x * 0.05, y * 0.05, 1.35)], 0.014, STAHL_DUNKEL, 8)
        m.zylinder(0.022, 0.02, (x * 0.42, y * 0.42, 0.0), GUMMI, 8)
        m.rohr([(x * 0.27, y * 0.27, 0.48), (0, 0, 0.62)], 0.008, STAHL_DUNKEL, 6)
    m.zylinder(0.03, 0.12, (0, 0, 1.28), STAHL_DUNKEL, 12)
    m.zylinder(0.018, 0.42, (0, 0, 1.38), STAHL, 10)
    m.kasten((0.16, 0.06, 0.04), (0, 0, 1.78), STAHL_DUNKEL, fase=0.008)
    m.kasten((0.3, 0.2, 0.22), (0.3, -0.25, 0.0), LACK_GELB, fase=0.02, boden=True, dreh=(0, 0, 20))
    m.kasten((0.06, 0.04, 0.03), (0.3, -0.25, 0.22), GUMMI, fase=0.008, boden=True, dreh=(0, 0, 20))
    m.rohr([(0.32, -0.2, 0.2), (0.25, -0.05, 0.05), (0.05, 0.0, 0.4), (0.02, 0.0, 1.2), (0.0, 0.0, 1.7)], 0.01, GUMMI, 6, glatt=3)
    m.fertig()


@modell
def scheinwerfer_kopf():
    """Kopf des Akku-Scheinwerfers: gelbes Gehäuse mit Kühlrippen, Glas nach +y (in Godot −z, wie look_at), Bügel."""
    m = Modell("scheinwerfer_kopf")
    m.kasten((0.42, 0.18, 0.3), (0, 0.0, 0.0), LACK_GELB, fase=0.025, segmente=3)
    for i in range(7):
        m.kasten((0.012, 0.06, 0.26), (-0.15 + i * 0.05, -0.11, 0.0), STAHL_DUNKEL, fase=0.002)
    m.kasten((0.4, 0.02, 0.28), (0, 0.095, 0.0), STAHL_DUNKEL, fase=0.008)
    m.polster((0.36, 0.012, 0.24), (0, 0.105, 0.0), Stoff("leucht-scheibe", (1.0, 0.8, 0.55), 0.2, 0.0, 8.0), rund=6, teilung=4, boden=False)
    for i in range(5):
        m.kasten((0.36, 0.01, 0.006), (0, 0.112, -0.1 + i * 0.05), STAHL_DUNKEL, fase=0.0)
    m.rohr([(-0.23, 0.0, 0.0), (-0.24, 0.0, -0.2), (0.24, 0.0, -0.2), (0.23, 0.0, 0.0)], 0.012, STAHL_DUNKEL, 8)
    m.rohr([(-0.12, -0.05, 0.16), (-0.1, -0.05, 0.22), (0.1, -0.05, 0.22), (0.12, -0.05, 0.16)], 0.012, GUMMI, 8)
    m.fertig(verdeckung=0.5, boden=False, weite=0.15)
