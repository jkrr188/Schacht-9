"""Anzug in der Ich-Sicht: was man an den eigenen Armen trägt (spieler/haende.gd baut es an).

Alle Teile stehen im Maß der Hand aus haende.gd (vor Haende.GROESSE): Ursprung an der Faust bzw. am genannten Punkt,
+z zum Ellbogen, +y Handrücken. Der Armschild steht in seinem eigenen Maß: Ursprung auf der Achse der Nabe an der
Außenseite des Ärmels, +y nach außen (vom Arm weg), die Platten liegen in der xz-Ebene und zeigen nach +z.
"""

from __future__ import annotations

import math

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

FELD = Stoff("leucht-feld", (0.4, 0.88, 1.0), 0.2, 0.0, 2.0, eigen=True)
LINSE = Stoff("leucht-linse", (0.4, 0.88, 1.0), 0.15, 0.0, 2.6, eigen=True)
PANZER = Stoff("stahl-panzer", (0.3, 0.32, 0.345), 0.5, 0.4)
KANTE = Stoff("stahl-kante", (0.62, 0.63, 0.62), 0.35, 0.55)
INNEN = Stoff("farbe-schildinnen", (0.2, 0.21, 0.225), 0.7, 0.2)


def g(x: float, y: float, z: float) -> tuple:
    """Godot-Maß (y oben, +z zum Ellbogen) → Blender."""
    return (x, -z, y)


def k(x: float, y: float, z: float) -> tuple:
    """Größe eines Kastens im Godot-Maß → Blender."""
    return (x, z, y)


@modell
def arm_schildnabe():
    """Nabe des Armschilds: zwei Spannbänder um den Ärmel, Sockel, Drehkranz mit Feldlinse, Hydraulik zum Aufklappen."""
    m = Modell("arm_schildnabe")
    # Spannbänder um den Ärmel (der Ärmel liegt 0,038 unter dem Ursprung), mit Schnallen
    for z in (-0.045, 0.045):
        m.kasten(k(0.094, 0.088, 0.02), g(0, -0.04, z), GUMMI, fase=0.004)
        m.kasten(k(0.03, 0.012, 0.026), g(0.03, 0.004, z), KANTE, fase=0.002)
    # Sockelplatte mit gefasten Ecken und vier Schrauben
    m.kasten(k(0.07, 0.012, 0.13), g(0, 0.006, 0), PANZER, fase=0.004)
    for x in (-0.026, 0.026):
        for z in (-0.054, 0.054):
            m.zylinder(0.005, 0.004, g(x, 0.012, z), MESSING, 8, dreh=(0, 0, 0), fase=0.001)
    # Drehkranz: breiter Fuß, Lagerring, Deckel mit Linse
    m.zylinder(0.036, 0.008, g(0, 0.012, 0), STAHL_DUNKEL, 20, fase=0.002)
    m.zylinder(0.03, 0.034, g(0, 0.02, 0), PANZER, 20, fase=0.003)
    m.ring(0.031, 0.006, g(0, 0.054, 0), KANTE, 20, 6)
    m.zylinder(0.022, 0.006, g(0, 0.054, 0), STAHL_DUNKEL, 16, fase=0.002)
    m.kugel(0.013, g(0, 0.058, 0), LINSE, 12)
    # Hydraulik: zwei Zylinder vom Sockel zum Kranz, Leitung zum Handgelenk
    for x in (-0.024, 0.024):
        m.rohr([g(x, 0.014, 0.05), g(x, 0.03, 0.03)], 0.005, CHROM, 8)
        m.rohr([g(x, 0.014, 0.058), g(x, 0.022, 0.045)], 0.007, STAHL_DUNKEL, 8)
    m.rohr([g(0.012, 0.016, -0.06), g(0.016, 0.012, -0.1), g(0.02, -0.002, -0.14)], 0.004, GUMMI, 8, glatt=1)
    # Feldleiter: schmale Leuchtbahn längs des Sockels
    for x in (-0.031, 0.031):
        m.kasten(k(0.004, 0.004, 0.1), g(x, 0.013, 0), FELD, fase=0.001)
    m.fertig(verdeckung=0.6, boden=False, weite=0.06, strahlen=16)


@modell
def arm_schildplatte():
    """Eine Platte des Fächers: gehärtetes Blatt mit Mittelrippe, heller Schneide, Nieten und zwei Kristalladern."""
    m = Modell("arm_schildplatte")
    laenge = 0.27
    # Blatt: an der Nabe schmal, zur Mitte breit, vorn spitz (Umriss in Blender-xy = Godot x, −z)
    blatt = [(-0.016, -0.026), (-0.046, -0.17), (-0.04, -0.225), (-0.01, -laenge), (0.01, -laenge), (0.04, -0.225),
             (0.046, -0.17), (0.016, -0.026)]
    m.platte(blatt, 0.006, (0, 0, 0), PANZER, fase=0.002)
    # helle Schneide außen: schmaler Saum, etwas dünner
    saum = [(-0.05, -0.168), (-0.044, -0.23), (-0.012, -laenge - 0.006), (0.012, -laenge - 0.006), (0.044, -0.23), (0.05, -0.168),
            (0.04, -0.19), (0.036, -0.222), (0.008, -laenge + 0.008), (-0.008, -laenge + 0.008), (-0.036, -0.222), (-0.04, -0.19)]
    m.platte(saum, 0.003, (0, 0, 0.0015), KANTE, fase=0.001)
    # Auge an der Nabe
    m.zylinder(0.022, 0.006, g(0, 0, 0), STAHL_DUNKEL, 16, fase=0.002)
    # Mittelrippe und Querstege
    m.kasten(k(0.01, 0.006, 0.2), g(0, 0.007, 0.13), STAHL_DUNKEL, fase=0.002)
    for z, b in ((0.09, 0.046), (0.17, 0.076)):
        m.kasten(k(b, 0.004, 0.008), g(0, 0.007, z), STAHL_DUNKEL, fase=0.001)
    # Kristalladern links und rechts der Rippe: leuchten, wenn das Feld steht
    for s in (-1, 1):
        m.platte([(s * 0.009, -0.05), (s * 0.03, -0.16), (s * 0.026, -0.215), (s * 0.009, -0.235)][:: s],
                 0.003, (0, 0, 0.0055), FELD, fase=0.001)
    # Innenseite (die sieht der Träger): Polsterleiste, Stege und dieselben Adern, dazu ein Griffsteg
    m.kasten(k(0.014, 0.005, 0.19), g(0, -0.0025, 0.125), INNEN, fase=0.002)
    for z, b in ((0.07, 0.036), (0.125, 0.062), (0.18, 0.078), (0.225, 0.064)):
        m.kasten(k(b, 0.003, 0.006), g(0, -0.0015, z), KANTE, fase=0.001)
    for s in (-1, 1):
        m.platte([(s * 0.011, -0.05), (s * 0.03, -0.16), (s * 0.026, -0.215), (s * 0.011, -0.235)][:: s],
                 0.003, (0, 0, -0.0025), FELD, fase=0.001)
    # Nieten
    for z, x in ((0.06, 0.016), (0.13, 0.03), (0.2, 0.034)):
        for s in (-1, 1):
            m.kugel(0.004, g(s * x, 0.007, z), MESSING, 8)
    m.fertig(verdeckung=0.5, boden=False, weite=0.05, strahlen=16)
