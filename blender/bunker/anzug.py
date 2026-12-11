"""Anzugstation im Anzugraum: der Schutzanzug in der Mitte, die Module in den Vitrinen, Kopflampe und Feldspulen.

Der Anzug steht in den Maßen der Puppe aus kaufen/anzugstation.gd (Ursprung = Puppe, Füße bei z ≈ 0,37, die Rückwand der
Station 0,14 m hinter der Mitte); die Anbauten der Module setzt Godot an dieselben Stellen (Anzugstation.ANKER).
Die Module sind etwa 0,3 m groß, Mitte im Ursprung, Vorderseite nach −y (in Godot +z), wie sie in der Vitrine stehen.
"""

from __future__ import annotations

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

ANZUG = Stoff("farbe-anzug", (0.74, 0.39, 0.09), 0.82)
ANZUG_DUNKEL = Stoff("farbe-anzugnaht", (0.42, 0.21, 0.06), 0.85)
REFLEX = Stoff("farbe-reflex", (0.78, 0.78, 0.72), 0.35)
VISIER = Stoff("leucht-visier", (0.3, 0.75, 0.7), 0.1, 0.0, 0.7)
FILTER = Stoff("lack-filter", (0.26, 0.29, 0.27), 0.55, 0.4)
KUPFER = Stoff("kupfer", (0.62, 0.36, 0.2), 0.35, 0.9)
KERAMIK = Stoff("farbe-keramik", (0.78, 0.76, 0.7), 0.3)
SPULE = Stoff("leucht-spule", (0.35, 0.85, 1.0), 0.2, 0.0, 2.0)
LAMPE = Stoff("leucht-lampe", (1.0, 0.92, 0.78), 0.15, 0.0, 3.0)
FLUESSIG = Stoff("leucht-ampulle", (1.0, 0.15, 0.1), 0.1, 0.0, 2.0)
LEUCHT_BLAU = Stoff("leucht-handschuh", (0.3, 0.7, 1.0), 0.2, 0.0, 2.0)
LEUCHT_TUERKIS = Stoff("leucht-sohle", (0.3, 0.9, 0.85), 0.2, 0.0, 1.0)
LEDER_GURT = Stoff("leder", (0.36, 0.2, 0.09), 0.6, eigen=True)


def g(x: float, y: float, z: float) -> tuple:
    """Godot-Maß der Puppe (y oben, +z vorn) → Blender (z oben, −y vorn)."""
    return (x, -z, y)


# --- Der Anzug -------------------------------------------------------------------------------------------------------

@modell
def anzug_puppe():
    """Schutzanzug an der Anzugstation: Haube mit Sichtscheibe und Atemfilter, Anzug mit Reißverschluss und
    Reflexstreifen, Gürtel mit Tasche, Handschuhe, Knieschützer, Stiefel; hängt an einem Bügel."""
    m = Modell("anzug_puppe")
    # Bügel und Haken
    m.zylinder(0.016, 0.5, g(-0.25, 2.36, -0.1), STAHL, 12, dreh=(0, 90, 0))
    m.rohr([g(0, 2.36, -0.1), g(0, 2.3, -0.08), g(0, 2.21, -0.04)], 0.012, STAHL, 8)
    # Haube: weich, oben etwas spitzer, vorn die Sichtscheibe im Gummirahmen, darunter der Atemfilter
    m.polster((0.29, 0.28, 0.31), g(0, 1.91, 0), ANZUG, rund=3.0, teilung=8)
    m.polster((0.25, 0.03, 0.17), g(0, 1.995, 0.13), GUMMI, rund=4.0, teilung=6)
    m.polster((0.215, 0.022, 0.135), g(0, 2.012, 0.143), VISIER, rund=4.0, teilung=6, bauch=0.004)
    m.zylinder(0.05, 0.05, g(0, 1.935, 0.13), GUMMI, 16, dreh=(90, 0, 0))
    m.zylinder(0.047, 0.035, g(0, 1.935, 0.175), FILTER, 16, dreh=(90, 0, 0), fase=0.006)
    for i in range(6):
        m.kasten((0.006, 0.004, 0.05), g(-0.028 + i * 0.011, 1.935, 0.212), SCHWARZ, fase=0.0)
    m.ring(0.15, 0.03, g(0, 1.875, 0), GUMMI, 28, 8)
    # Rumpf mit Reißverschluss, Nähten und Reflexstreifen
    m.polster((0.46, 0.26, 0.6), g(0, 1.25, 0), ANZUG, rund=3.6, teilung=8, bauch=0.01)
    m.kasten((0.022, 0.01, 0.52), g(0, 1.29, 0.13), GUMMI, fase=0.002, boden=True)
    m.kasten((0.016, 0.01, 0.03), g(0.016, 1.76, 0.136), STAHL_HELL, fase=0.002)
    for x in (-0.12, 0.12):
        m.kasten((0.008, 0.012, 0.5), g(x, 1.3, 0.126), ANZUG_DUNKEL, fase=0.0, boden=True)
    for y in (1.68, 1.4):
        m.kasten((0.4, 0.012, 0.035), g(0, y, 0.128), REFLEX, fase=0.002)
    m.kasten((0.09, 0.014, 0.06), g(-0.12, 1.74, 0.128), REFLEX, fase=0.003)   # Namensschild
    # Gürtel mit Schnalle und Tasche
    m.polster((0.49, 0.29, 0.07), g(0, 1.225, 0), GUMMI, rund=3.6, teilung=6)
    m.kasten((0.07, 0.016, 0.05), g(0, 1.26, 0.145), STAHL_HELL, fase=0.004)
    m.polster((0.1, 0.06, 0.12), g(0.17, 1.2, 0.13), FILTER, rund=4.0, teilung=6)
    # Arme: Schulter, Ellbogen, Handgelenk mit Klebeband, Handschuh mit Daumen
    for s in (-1, 1):
        m.kugel(0.085, g(s * 0.25, 1.78, 0), ANZUG, 16)
        m.rohr([g(s * 0.26, 1.8, 0), g(s * 0.31, 1.56, 0.02), g(s * 0.33, 1.42, 0.03), g(s * 0.34, 1.29, 0.0)], 0.066,
               ANZUG, 14, glatt=3)
        m.zylinder(0.072, 0.05, g(s * 0.34, 1.26, 0.0), REFLEX, 14, fase=0.004)
        m.polster((0.1, 0.12, 0.13), g(s * 0.34, 1.12, 0.0), GUMMI, rund=3.0, teilung=6)
        m.polster((0.035, 0.04, 0.07), g(s * 0.29, 1.15, 0.045), GUMMI, rund=3.0, teilung=5, dreh=(0, s * 25, 0))
    # Beine mit Knieschützern, Stiefel mit Sohle und Kappe
    for s in (-1, 1):
        m.rohr([g(s * 0.11, 1.24, 0), g(s * 0.115, 0.86, 0.015), g(s * 0.11, 0.54, 0.0)], 0.084, ANZUG, 14, glatt=3)
        m.polster((0.13, 0.05, 0.15), g(s * 0.115, 0.79, 0.085), GUMMI, rund=3.0, teilung=6)
        m.polster((0.17, 0.29, 0.15), g(s * 0.11, 0.37, 0.035), GUMMI, rund=4.0, teilung=6)
        m.kasten((0.175, 0.3, 0.025), g(s * 0.11, 0.37, 0.035), SCHWARZ, fase=0.006, boden=True)
        m.zylinder(0.09, 0.05, g(s * 0.11, 0.5, 0.0), REFLEX, 14, fase=0.004)
    m.fertig(verdeckung=0.6, boden=False, wand=0.14, weite=0.25, strahlen=24)


# --- Kopflampe und Feldspule ------------------------------------------------------------------------------------------

@modell
def anzug_kopflampe():
    """Kopflampe: Gehäuse mit Kühlrippen, Chromring um die Linse, Drehschalter, Halter hinten. Etwa 9 cm, Mitte im Ursprung."""
    m = Modell("anzug_kopflampe")
    m.kasten((0.075, 0.055, 0.058), (0, 0, -0.029), STAHL_DUNKEL, fase=0.008, boden=True)
    for i in range(4):
        m.kasten((0.005, 0.042, 0.009), (-0.018 + i * 0.012, 0.004, 0.029), STAHL_DUNKEL, fase=0.001, boden=True)
    m.zylinder(0.03, 0.014, (0, -0.026, 0), CHROM, 24, dreh=(90, 0, 0), fase=0.003)
    m.ring(0.027, 0.004, (0, -0.041, 0), CHROM, 24, 6, dreh=(90, 0, 0))
    m.zylinder(0.024, 0.004, (0, -0.04, 0), LAMPE, 24, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.009, 0.012, (0.0375, 0.005, 0.008), LACK_ROT, 12, dreh=(0, 90, 0))
    m.kasten((0.05, 0.012, 0.04), (0, 0.034, 0), GUMMI, fase=0.003)
    m.kasten((0.06, 0.008, 0.012), (0, 0.042, 0.0), STAHL, fase=0.002)
    m.fertig(verdeckung=0.5, boden=False, weite=0.05, strahlen=16)


@modell
def anzug_feldspule():
    """Feldspule des Prallschilds neben dem Anzug: Fuß, Stab mit neun Kupferwicklungen zwischen Keramikscheiben, über
    jeder ein Leuchtring (schaltet Godot), oben eine Kappe mit Abstrahlkugel. 1,95 m hoch."""
    m = Modell("anzug_feldspule")
    m.zylinder(0.07, 0.05, (0, 0, 0), STAHL_DUNKEL, 20, fase=0.008)
    m.zylinder(0.045, 0.12, (0, 0, 0.05), KERAMIK, 16, fase=0.006)
    m.zylinder(0.018, 1.75, (0, 0, 0.12), STAHL, 12)
    for i in range(9):
        z = 0.24 + i * 0.18
        m.zylinder(0.06, 0.012, (0, 0, z - 0.012), KERAMIK, 20, fase=0.003)
        m.zylinder(0.049, 0.11, (0, 0, z), KUPFER, 20, fase=0.0)
        for k in range(3):
            m.ring(0.05, 0.004, (0, 0, z + 0.02 + k * 0.035), KUPFER, 16, 4)
        m.ring(0.058, 0.005, (0, 0, z + 0.122), SPULE, 20, 5)
    m.zylinder(0.06, 0.03, (0, 0, 1.86), STAHL_DUNKEL, 20, fase=0.006)
    m.zylinder(0.04, 0.03, (0, 0, 1.89), CHROM, 20, fase=0.006)
    m.kugel(0.03, (0, 0, 1.94), SPULE, 16)
    m.fertig(verdeckung=0.5, boden=True, weite=0.2, strahlen=16)


# --- Module in den Vitrinen -------------------------------------------------------------------------------------------

@modell
def modul_panzerplatte():
    """Brustpanzer: gewölbte Platte mit Rippen, Nieten und Warnkante, seitlich Gurtlaschen."""
    m = Modell("modul_panzerplatte")
    m.polster((0.24, 0.04, 0.27), (0, 0, -0.135), STAHL, rund=6.0, teilung=8, bauch=0.0)
    for z in (-0.06, 0.0, 0.06):
        m.kasten((0.19, 0.012, 0.022), (0, -0.024, z), STAHL_DUNKEL, fase=0.004)
    for x in (-0.095, 0.095):
        for z in (-0.11, 0.11):
            m.kugel(0.008, (x, -0.021, z), MESSING, 8)
    m.kasten((0.24, 0.01, 0.025), (0, -0.02, 0.122), WARN, fase=0.002)
    for s in (-1, 1):
        m.kasten((0.04, 0.012, 0.09), (s * 0.135, 0.004, 0.0), GUMMI, fase=0.003)
        m.kasten((0.03, 0.016, 0.02), (s * 0.15, -0.004, 0.0), STAHL_HELL, fase=0.002)
    m.fertig(verdeckung=0.5, boden=False, weite=0.08, strahlen=16)


@modell
def modul_handschuh():
    """Schnelllade-Handschuh: Gummifaust mit Fingern und Daumen, Manschette im Anzugstoff, Ladeclips, Leuchtstreifen."""
    m = Modell("modul_handschuh")
    m.polster((0.1, 0.05, 0.11), (0, 0, -0.03), GUMMI, rund=3.4, teilung=6)
    for i in range(4):
        m.polster((0.022, 0.03, 0.075), (-0.036 + i * 0.024, 0.0, 0.08 - (0.006 if i in (0, 3) else 0)), GUMMI,
                  rund=3.0, teilung=5, boden=False)
    m.polster((0.026, 0.03, 0.06), (0.06, -0.004, 0.0), GUMMI, rund=3.0, teilung=5, dreh=(0, -35, 0))
    m.kasten((0.075, 0.012, 0.016), (0, -0.027, 0.035), STAHL, fase=0.003)
    m.kasten((0.06, 0.006, 0.008), (0, -0.034, 0.035), LEUCHT_BLAU, fase=0.0)
    m.zylinder(0.06, 0.06, (0, 0, -0.1), ANZUG, 18, fase=0.005)
    m.zylinder(0.063, 0.016, (0, 0, -0.05), REFLEX, 18, fase=0.003)
    for z in (-0.085, -0.065):
        m.kasten((0.022, 0.03, 0.014), (0.062, 0.0, z), STAHL, fase=0.003)
        m.kasten((0.024, 0.032, 0.004), (0.062, 0.0, z + 0.008), LACK_ROT, fase=0.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.06, strahlen=16)


@modell
def modul_leisesohlen():
    """Leisesohlen: zwei dicke Dämpfsohlen nebeneinander, Rippenprofil, ein Leuchtrand."""
    m = Modell("modul_leisesohlen")
    for x in (-0.05, 0.05):
        m.polster((0.08, 0.03, 0.26), (x, 0, -0.13), GUMMI, rund=4.0, teilung=6)
        for k in range(7):
            m.kasten((0.066, 0.008, 0.012), (x, -0.017, -0.105 + k * 0.035), LACK_GRAU, fase=0.002)
        m.kasten((0.082, 0.032, 0.004), (x, 0, -0.06), LEUCHT_TUERKIS, fase=0.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.05, strahlen=16)


@modell
def modul_injektor():
    """Notfallinjektor: Glaskolben mit roter Füllung, Kappen, Daumendrücker, Griffring und Nadel (liegt quer)."""
    m = Modell("modul_injektor")
    m.zylinder(0.016, 0.13, (-0.07, 0, 0), FLUESSIG, 16, dreh=(0, 90, 0), fase=0.0)
    m.zylinder(0.022, 0.15, (-0.08, 0, 0), GLAS, 20, dreh=(0, 90, 0), fase=0.003)
    for x in (-0.09, 0.07):
        m.zylinder(0.025, 0.02, (x, 0, 0), STAHL_DUNKEL, 20, dreh=(0, 90, 0), fase=0.004)
    m.zylinder(0.008, 0.04, (-0.13, 0, 0), STAHL, 12, dreh=(0, 90, 0))
    m.zylinder(0.024, 0.01, (-0.135, 0, 0), LACK_ROT, 16, dreh=(0, 90, 0), fase=0.003)
    m.ring(0.03, 0.006, (-0.06, 0, 0), STAHL_HELL, 20, 6, dreh=(0, 90, 0))
    m.zylinder(0.008, 0.02, (0.09, 0, 0), STAHL, 12, dreh=(0, 90, 0))
    m.zylinder(0.0025, 0.05, (0.11, 0, 0), CHROM, 8, dreh=(0, 90, 0), fase=0.0)
    m.fertig(verdeckung=0.4, boden=False, weite=0.05, strahlen=16)


@modell
def modul_rueckenhalfter():
    """Rückenhalfter: zwei gekreuzte Ledergurte mit Messingschnalle, unten die Tasche für den Lauf."""
    m = Modell("modul_rueckenhalfter")
    for w in (34, -34):
        m.kasten((0.045, 0.012, 0.3), (0, 0, 0), LEDER_GURT, fase=0.003, dreh=(0, w, 0))
    m.kasten((0.06, 0.02, 0.06), (0, -0.01, 0), MESSING, fase=0.006)
    m.kasten((0.035, 0.024, 0.035), (0, -0.012, 0), STAHL_DUNKEL, fase=0.004)
    m.polster((0.085, 0.045, 0.13), (0.07, 0.005, -0.15), LEDER_GURT, rund=4.0, teilung=6)
    m.kasten((0.06, 0.01, 0.012), (0.07, -0.02, -0.03), MESSING, fase=0.002)
    m.fertig(verdeckung=0.5, boden=False, weite=0.06, strahlen=16)
