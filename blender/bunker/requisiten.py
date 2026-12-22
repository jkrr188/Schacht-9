"""Requisiten des Bunkers aus Blender: Möbel, Lagergut, Technik und Licht für alle drei Etagen.

    python3.13 blender/bunker/requisiten.py              alle Modelle bauen (spiel/assets/bunker/*.glb)
    python3.13 blender/bunker/requisiten.py stuhl fass   nur diese
    python3.13 blender/bunker/requisiten.py --liste      Namen zeigen

Braucht Blender als Python-Modul (pip install bpy==5.3.1, Python 3.13) oder läuft in Blender: blender -b -P requisiten.py -- …
Danach in Godot importieren (godot --headless --path spiel --import). Die Modelle stellt Requisit (maps/baukasten/requisit.gd) auf.
Maße in Metern, Fußpunkt z = 0, Vorderseite nach −y (in Godot +z, „Blick nach +z“).
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from werkzeug import leeren  # noqa: E402

import moebel  # noqa: E402,F401  (meldet die Modelle an)
import unten  # noqa: E402,F401
import technik  # noqa: E402,F401
import oben  # noqa: E402,F401
import chef  # noqa: E402,F401
import anzug  # noqa: E402,F401
import anzugraum  # noqa: E402,F401
import anzugarm  # noqa: E402,F401
import stimmwerk  # noqa: E402,F401
import grube  # noqa: E402,F401
import stationen  # noqa: E402,F401
import bahn  # noqa: E402,F401
import maschinen  # noqa: E402,F401
import schilder  # noqa: E402,F401
import quest  # noqa: E402,F401
import zeche  # noqa: E402,F401
import zeche_raeume  # noqa: E402,F401
import ruestwerk  # noqa: E402,F401
import boerse  # noqa: E402,F401
import spielsaal  # noqa: E402,F401
import kolonie  # noqa: E402,F401
import raumtausch  # noqa: E402,F401
import schaltwarte  # noqa: E402,F401
from stoffe import MODELLE  # noqa: E402

# --- Ausgabe ---------------------------------------------------------------------------------------------------------

def bauen(namen: list[str]) -> None:
    for n in namen:
        leeren()
        MODELLE[n]()


if __name__ == "__main__":
    argumente = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    if "--liste" in argumente:
        print("\n".join(MODELLE))
        sys.exit(0)
    wahl = [a for a in argumente if not a.startswith("-")] or list(MODELLE)
    unbekannt = [a for a in wahl if a not in MODELLE]
    if unbekannt:
        sys.exit("Unbekannt: " + ", ".join(unbekannt))
    bauen(wahl)
