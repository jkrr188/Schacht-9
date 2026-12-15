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


# --- Was die Marks und Module an den Armen tragen (gebaut für die rechte Hand: außen = +x; links spiegelt Godot) ---

GLUT = Stoff("leucht-glut", (0.35, 0.8, 1.0), 0.2, 0.0, 2.0, eigen=True)
ADER = Stoff("leucht-ader", (0.3, 0.75, 1.0), 0.15, 0.0, 2.0, eigen=True)
SERUM = Stoff("leucht-serum", (0.35, 1.0, 0.45), 0.1, 0.0, 2.2, eigen=True)
KOLBEN = Stoff("farbe-kolben", (0.62, 0.1, 0.08), 0.5)
KUPFER_HELL = Stoff("kupfer-duese", (0.66, 0.4, 0.22), 0.35, 0.8)


@modell
def arm_duese():
    """Schubdüse (Mark II): Gondel oben außen am Unterarm. Einlass mit Lamellen, Brennkammer mit Sichtfenstern,
    Kühlrippen, Schubdüse aus Kupferblättern, Spange über den Ärmel und Treibstoffleitung."""
    m = Modell("arm_duese")
    x, y = 0.058, 0.034
    # Rumpf als Drehkörper längs des Arms (Einlass vorn bei z = 0, Düse hinten)
    m.drehteil([(0.0, 0.0), (0.012, 0.0), (0.021, 0.006), (0.024, 0.02), (0.024, 0.1), (0.021, 0.122), (0.021, 0.15),
                (0.025, 0.156), (0.027, 0.185), (0.022, 0.196), (0.0, 0.196)], g(x, y, -0.002), PANZER, 14, dreh=(90, 0, 0))
    # Einlass: dunkler Schlund mit Nabenkegel und Lamellenkranz
    m.zylinder(0.017, 0.004, g(x, y, -0.004), SCHWARZ, 12, dreh=(90, 0, 0), fase=0.0)
    m.zylinder(0.006, 0.014, g(x, y, -0.012), KANTE, 10, dreh=(90, 0, 0), radius_oben=0.001, fase=0.0)
    m.ring(0.021, 0.005, g(x, y, 0.0), KANTE, 14, 6, dreh=(90, 0, 0))
    # Brennkammer-Fenster: drei Schlitze oben, zwei außen (glimmen mit der Ladung)
    for i in range(3):
        m.kasten(k(0.008, 0.004, 0.02), g(x, y + 0.0235, 0.034 + i * 0.027), GLUT, fase=0.001)
    for i in range(2):
        m.kasten(k(0.004, 0.01, 0.026), g(x + 0.0235, y + 0.002, 0.04 + i * 0.036), GLUT, fase=0.001)
    # Kühlrippen
    for z in (0.126, 0.136, 0.146):
        m.ring(0.023, 0.006, g(x, y, z), STAHL_DUNKEL, 14, 6, dreh=(90, 0, 0))
    # Schubdüse: Kupferblätter um den Auslass, innen die Glut
    for i in range(8):
        w = math.tau * i / 8
        m.kasten(k(0.014, 0.004, 0.03), g(x + math.cos(w) * 0.025, y + math.sin(w) * 0.025, 0.184), KUPFER_HELL, fase=0.001,
                 dreh=(0, -math.degrees(w) + 90.0, 0))
    m.zylinder(0.019, 0.004, g(x, y, 0.196), GLUT, 12, dreh=(90, 0, 0), fase=0.0)
    # Spange über den Ärmel mit Schnalle, Treibstoffleitung zum Handgelenk
    m.kasten(k(0.1, 0.008, 0.022), g(0.008, 0.047, 0.075), STAHL_DUNKEL, fase=0.003)
    m.kasten(k(0.02, 0.012, 0.028), g(-0.02, 0.049, 0.075), KANTE, fase=0.002)
    m.rohr([g(x - 0.016, y + 0.016, 0.02), g(x - 0.03, y + 0.018, 0.04), g(x - 0.03, y + 0.016, 0.11), g(x - 0.018, y + 0.016, 0.13)],
           0.0035, MESSING, 8, glatt=1)
    m.fertig(verdeckung=0.6, boden=False, weite=0.06, strahlen=16)


@modell
def arm_kristallader():
    """Kristalladern (Mark V): Eine Ader wächst aus dem Handrücken über die Manschette den Ärmel hinauf, verzweigt sich
    und treibt Splitter. Alles ein Leuchtstoff: Godot lässt ihn mit der Ladung der Überladung heller werden."""
    m = Modell("arm_kristallader")
    # Hauptader oben innen am Ärmel (innen = −x), in leichten Knicken
    haupt = [g(0.006, 0.047, -0.02), g(-0.012, 0.05, 0.03), g(-0.03, 0.053, 0.075), g(-0.026, 0.045, 0.13), g(-0.036, 0.044, 0.2),
             g(-0.028, 0.045, 0.28), g(-0.038, 0.044, 0.36), g(-0.03, 0.045, 0.45), g(-0.036, 0.044, 0.54)]
    m.rohr(haupt, 0.0032, ADER, 6)
    # Zweige: über den Handrücken zu den Knöcheln, innen am Ärmel hinunter
    for zweig in ([g(-0.012, 0.05, 0.03), g(-0.026, 0.055, 0.005), g(-0.03, 0.054, -0.016)],
                  [g(0.006, 0.047, -0.02), g(0.02, 0.055, -0.004), g(0.03, 0.054, -0.018)],
                  [g(-0.026, 0.045, 0.13), g(-0.041, 0.02, 0.15), g(-0.041, -0.01, 0.185)],
                  [g(-0.028, 0.045, 0.28), g(-0.01, 0.045, 0.3), g(0.004, 0.045, 0.335)],
                  [g(-0.038, 0.044, 0.36), g(-0.041, 0.015, 0.385), g(-0.041, -0.012, 0.43)],
                  [g(-0.03, 0.045, 0.45), g(-0.012, 0.045, 0.47), g(0.0, 0.045, 0.51)]):
        m.rohr(zweig, 0.0022, ADER, 6)
    # Splitter: schlanke Kristalle, die aus der Ader wachsen (gekippt, verschieden groß)
    for (x, y, z, h, kx, kz) in ((-0.03, 0.053, 0.075, 0.022, 20, 25), (-0.036, 0.044, 0.2, 0.03, -25, 30), (-0.03, 0.045, 0.245, 0.016, 15, -20),
                                 (-0.038, 0.044, 0.36, 0.034, -18, 35), (-0.03, 0.045, 0.45, 0.02, 25, 15), (0.004, 0.045, 0.335, 0.014, 10, -25),
                                 (-0.004, 0.052, -0.004, 0.012, 0, 20), (-0.036, 0.044, 0.52, 0.026, 20, 28)):
        m.zylinder(0.0065, h, g(x, y - 0.002, z), ADER, 5, dreh=(kx, 0, kz), radius_oben=0.001, fase=0.0)
        m.zylinder(0.004, h * 0.6, g(x + 0.007, y - 0.002, z + 0.006), ADER, 5, dreh=(kx - 20, 0, kz - 30), radius_oben=0.0008, fase=0.0)
    m.fertig(verdeckung=0.2, boden=False, weite=0.04, strahlen=8)


@modell
def arm_handplatte():
    """Panzerplatte, Stufe 1: gewölbte Platte auf dem Handrücken mit Mittelgrat, Warnkante und Nieten."""
    m = Modell("arm_handplatte")
    m.polster(k(0.074, 0.014, 0.062), g(0, 0.056, 0.012), PANZER, rund=5.0, teilung=6, bauch=0.004)
    m.kasten(k(0.01, 0.008, 0.058), g(0, 0.071, 0.012), STAHL_DUNKEL, fase=0.003)
    m.kasten(k(0.074, 0.006, 0.008), g(0, 0.066, 0.043), WARN, fase=0.001)
    for x in (-0.027, 0.027):
        for z in (-0.008, 0.03):
            m.kugel(0.004, g(x, 0.07, z), MESSING, 8)
    m.fertig(verdeckung=0.5, boden=False, weite=0.04, strahlen=12)


@modell
def arm_handplatte2():
    """Verbundpanzer, Stufe 2: dazu vier Fingerschalen vorn an der Faust und eine Schuppe über der Manschette."""
    m = Modell("arm_handplatte2")
    for i in range(4):
        x = -0.029 + i * 0.0193
        m.polster(k(0.0165, 0.012, 0.034), g(x, 0.004, -0.05), PANZER, rund=4.0, teilung=4, dreh=(90, 0, 0), bauch=0.002, boden=False)
        m.kasten(k(0.0165, 0.004, 0.004), g(x, 0.016, -0.054), KANTE, fase=0.001)
    m.polster(k(0.082, 0.012, 0.03), g(0, 0.058, 0.058), STAHL_DUNKEL, rund=5.0, teilung=6, bauch=0.003)
    m.kasten(k(0.07, 0.004, 0.005), g(0, 0.071, 0.07), KANTE, fase=0.001)
    for x in (-0.03, 0.03):
        m.kugel(0.0035, g(x, 0.071, 0.058), MESSING, 8)
    m.fertig(verdeckung=0.5, boden=False, weite=0.04, strahlen=12)


@modell
def arm_handplatte3():
    """Kristallpanzer, Stufe 3: Kristalldorne über den Knöcheln und ein Kristallgrat auf der Platte (leuchten)."""
    m = Modell("arm_handplatte3")
    for i in range(4):
        x = -0.029 + i * 0.0193
        h = 0.03 if i in (1, 2) else 0.022
        m.zylinder(0.0075, h, g(x, 0.058, -0.02), ADER, 5, dreh=(118, 0, (i - 1.5) * -9), radius_oben=0.001, fase=0.0)
    for z, h in ((-0.004, 0.012), (0.012, 0.018), (0.028, 0.013)):
        m.zylinder(0.006, h, g(0, 0.073, z), ADER, 5, dreh=(-12, 0, 0), radius_oben=0.001, fase=0.0)
    m.kasten(k(0.004, 0.004, 0.05), g(0, 0.075, 0.012), ADER, fase=0.001)
    m.fertig(verdeckung=0.2, boden=False, weite=0.04, strahlen=8)


@modell
def arm_spritze():
    """Notfallinjektor: Spritze oben auf dem Unterarm. Glaszylinder in zwei Schellen, Kanüle mit Leitung zum Handgelenk,
    hinten der Federtopf. Füllung und Kolben sind eigene Teile (Godot bewegt sie)."""
    m = Modell("arm_spritze")
    y, z0 = 0.066, 0.3
    m.kasten(k(0.046, 0.008, 0.15), g(0, 0.046, z0), STAHL_DUNKEL, fase=0.003)                    # Träger
    for z in (z0 - 0.052, z0 + 0.052):
        m.ring(0.019, 0.007, g(0, y, z), KANTE, 14, 6, dreh=(90, 0, 0))                           # Schellen
        m.kasten(k(0.03, 0.012, 0.012), g(0, 0.052, z), STAHL, fase=0.002)
    m.zylinder(0.0165, 0.116, g(0, y, z0 - 0.058), GLAS, 14, dreh=(90, 0, 0), fase=0.0, deckel=False)    # Glas
    # Kanüle: Kegel, Nadel, Leitung in den Handschuh
    m.zylinder(0.012, 0.018, g(0, y, z0 - 0.076), STAHL, 12, dreh=(90, 0, 0), radius_oben=0.0165, fase=0.0)
    m.rohr([g(0, y, z0 - 0.076), g(0, y - 0.006, z0 - 0.11), g(0.004, 0.05, z0 - 0.17), g(0.006, 0.05, z0 - 0.23)], 0.003, CHROM, 8, glatt=1)
    # Federtopf hinten mit Druckknopf
    m.zylinder(0.02, 0.03, g(0, y, z0 + 0.058), PANZER, 14, dreh=(90, 0, 0), fase=0.004)
    m.zylinder(0.008, 0.008, g(0, y, z0 + 0.088), KOLBEN, 10, dreh=(90, 0, 0), fase=0.002)
    # Skala: feine Striche auf dem Träger neben dem Glas
    for i in range(6):
        m.kasten(k(0.006 if i % 2 else 0.01, 0.002, 0.002), g(0.02, 0.051, z0 - 0.045 + i * 0.018), LACK_WEISS, fase=0.0)
    m.fertig(verdeckung=0.5, boden=False, weite=0.05, strahlen=12)


@modell
def arm_spritze_kolben():
    """Kolben der Spritze: rote Dichtscheibe mit Stange (Ursprung an der Scheibe, Stange nach +z zum Federtopf)."""
    m = Modell("arm_spritze_kolben")
    m.zylinder(0.0145, 0.008, g(0, 0, -0.004), KOLBEN, 12, dreh=(90, 0, 0), fase=0.002)
    m.zylinder(0.004, 0.11, g(0, 0, 0.004), CHROM, 8, dreh=(90, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.2, boden=False, weite=0.03, strahlen=8)
