"""Stoffe (Farben wie in Godot, sRGB) und die Liste aller Requisiten (MODELLE, gefüllt über @modell)."""

from __future__ import annotations

from werkzeug import Stoff


STAHL = Stoff("stahl", (0.32, 0.33, 0.33), 0.45, 0.85)
STAHL_HELL = Stoff("stahl-hell", (0.55, 0.56, 0.55), 0.35, 0.9)
STAHL_DUNKEL = Stoff("stahl-dunkel", (0.11, 0.11, 0.115), 0.55, 0.7)
CHROM = Stoff("chrom", (0.72, 0.72, 0.74), 0.18, 1.0)
MESSING = Stoff("messing", (0.62, 0.46, 0.2), 0.3, 1.0)
GOLD = Stoff("gold", (0.75, 0.58, 0.25), 0.25, 1.0)
GUMMI = Stoff("gummi", (0.05, 0.05, 0.05), 0.9)
SCHWARZ = Stoff("dunkel", (0.01, 0.01, 0.012), 1.0)
LACK_GRUEN = Stoff("lack-gruen", (0.29, 0.36, 0.33), 0.5, 0.45)
LACK_GRAU = Stoff("lack-grau", (0.3, 0.33, 0.31), 0.55, 0.5)
LACK_BLAU = Stoff("lack-blau", (0.12, 0.2, 0.36), 0.5, 0.5)
LACK_ORANGE = Stoff("lack-orange", (0.66, 0.33, 0.08), 0.5, 0.45)
LACK_GELB = Stoff("lack-gelb", (0.85, 0.6, 0.1), 0.45, 0.35)
LACK_ROT = Stoff("lack-rot", (0.45, 0.08, 0.06), 0.45, 0.4)
LACK_OLIV = Stoff("lack-oliv", (0.24, 0.27, 0.18), 0.55, 0.4)
LACK_WEISS = Stoff("lack-weiss", (0.66, 0.68, 0.66), 0.45, 0.3)
LACK_CREME = Stoff("lack-creme", (0.7, 0.66, 0.55), 0.5, 0.3)
HOLZ_KISTE = Stoff("holz-kiste", (0.46, 0.34, 0.21), 0.8)
HOLZ_DUNKEL = Stoff("holz-dunkel", (0.17, 0.09, 0.05), 0.45)
HOLZ = Stoff("holz", (0.32, 0.18, 0.09), 0.4)
SITZ = Stoff("farbe-sitz", (0.52, 0.3, 0.12), 0.45)
KARTON = Stoff("farbe-karton", (0.56, 0.42, 0.27), 0.95)
KLEBEBAND = Stoff("farbe-band", (0.62, 0.55, 0.38), 0.5)
PAPIER = Stoff("farbe-papier", (0.82, 0.8, 0.72), 0.9)
PLATTE = Stoff("farbe-platte", (0.62, 0.62, 0.58), 0.4)
GEHAEUSE = Stoff("farbe-gehaeuse", (0.6, 0.58, 0.52), 0.55)
GEHAEUSE_DUNKEL = Stoff("farbe-gehaeuse-dunkel", (0.16, 0.16, 0.15), 0.55)
MATRATZE = Stoff("stoff-matratze", (0.38, 0.4, 0.34), 0.95)
DECKE = Stoff("stoff-decke", (0.25, 0.28, 0.22), 1.0)
LEDER = Stoff("leder", (0.24, 0.1, 0.05), 0.45, eigen=True)
SCHIRM = Stoff("leucht-schirm", (0.25, 0.75, 0.5), 0.3, 0.0, 1.2)
LAMPE_ROT = Stoff("leucht-rot", (1.0, 0.18, 0.08), 0.3, 0.0, 1.5)
LAMPE_GRUEN = Stoff("leucht-gruen", (0.3, 1.0, 0.4), 0.3, 0.0, 1.5)
LAMPE_GELB = Stoff("leucht-gelb", (1.0, 0.7, 0.15), 0.3, 0.0, 1.5)
GLAS = Stoff("glas", (0.75, 0.85, 0.9), 0.05, 0.0, 0.0, 0.2)
WARN = Stoff("warn", (0.8, 0.6, 0.1), 0.7)
GITTER = Stoff("gitter", (0.16, 0.16, 0.17), 0.5, 0.8)

MODELLE: dict = {}


def modell(f):
    """Markiert eine Funktion als Requisit: Der Name der Funktion ist der Name der .glb."""
    MODELLE[f.__name__] = f
    return f
