#!/usr/bin/env python3
"""Leistung von Schacht 9 auf diesem Rechner messen:  python3 messen.py  [stufen=0,1] [bilder=240] [lichtblick=aus] [raumschlaf=aus]
                                                      [kosten=1] [aufloesung=0.9] [karten=kolonie] [ansichten=halle,strasse]

Startet erst die Zechenkolonie, dann den Bunker im Vollbild (Auflösung des Bildschirms), schaltet den Strom ein, lässt
Zombies vor dem Spieler laufen und misst an acht Blickpunkten der Kolonie und elf des Bunkers (Kristallgrube, Zeche,
Chefetage) je Grafikstufe (0 Ultra, 1 Hoch, 2 Mittel, 3 Leistung) Bildzeit, fps und die Zeit auf der Grafikkarte.
karten=kolonie oder karten=bunker misst nur eine von beiden. Dazu kommt je Stufe, welche Arbeitsschritte der Grafikkarte
(Licht, globale Beleuchtung, Nebel, Spiegelungen …) wie viele Millisekunden kosten. Die Ausgabe kann man so weitergeben. Dauert mit allen Stufen etwa zehn Minuten.
kosten=1 misst auf Ultra zusätzlich, was jeder Effekt kostet (SDFGI, Spiegelungen, Nebel, Schatten, MSAA …) und
was TAA oder 90 %/80 % 3D-Auflösung sparen würden; am Ende steht eine Liste, sortiert nach Ersparnis. Am besten so:
    python3 messen.py stufen=0 kosten=1          (etwa 25 Minuten, nur die Kolonie zehn)
varianten="ohne SSR,mit SSIL" misst dabei nur diese Effekte (Namen in spiel/tests/messen.gd).
aufloesung=0.9 misst mit 90 % 3D-Auflösung (Einstellung „3D-Auflösung“).
raumschlaf=aus lässt alle Räume wach (zum Vergleich: sonst ruhen Räume, die mehr als einen Raum entfernt sind).
Die ersten Zeilen nennen auch die Ladezeit bis zum ersten Bild.
Godot wird wie in bauen.py gefunden oder nach ~/.cache/schacht-9/ geladen.
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

HIER = Path(__file__).resolve().parent
import bauen  # noqa: E402

SCHRITT = re.compile(r"^\s*-(.+?): ([0-9.]+)ms\s*$")
UNWICHTIG = 0.05   # Arbeitsschritte unter so vielen Millisekunden weglassen


def arbeitsschritte(zeilen: list[str]) -> dict[str, dict[str, float]]:
    """Mittlere Zeit je Arbeitsschritt der Grafikkarte, je Grafikstufe und Karte über alle Ansichten (aus --gpu-profile)."""
    summen: dict[str, dict[str, float]] = {}
    bilder: dict[str, int] = {}
    stufe = None
    for z in zeilen:
        if z.startswith("MESSUNG ENDE"):
            stufe = None
        elif z.startswith("MESSUNG "):
            stufe = z.split()[1]
        elif stufe and z.startswith("GPU PROFILE"):
            bilder[stufe] = bilder.get(stufe, 0) + 1
        elif stufe and (treffer := SCHRITT.match(z)):
            name = treffer.group(1)
            if name.startswith(("vp_begin", "vp_end")):
                continue
            ziel = summen.setdefault(stufe, {})
            ziel[name] = ziel.get(name, 0.0) + float(treffer.group(2))
    return {s: {n: v / bilder[s] for n, v in werte.items()} for s, werte in summen.items() if bilder.get(s)}


def main() -> int:
    godot = bauen.godot()
    spiel = HIER / "spiel"
    subprocess.run([godot, "--headless", "--path", str(spiel), "--import"], capture_output=True, timeout=600)
    lauf = subprocess.run([godot, "--path", str(spiel), "--gpu-profile", "--script", "res://tests/messen.gd", "--",
                           *sys.argv[1:]], capture_output=True, text=True)
    ausgabe = lauf.stdout.splitlines()
    print("\n".join(z for z in ausgabe if z.startswith("Auflösung")))
    if "--- Ergebnis ---" in ausgabe:
        print("\n".join(ausgabe[ausgabe.index("--- Ergebnis ---") + 1:]).split("WARNING")[0].rstrip())
    else:
        print("Messung abgebrochen:\n" + "\n".join((lauf.stdout + lauf.stderr).splitlines()[-20:]))
        return 1
    for stufe, werte in arbeitsschritte(ausgabe).items():
        print(f"\nGrafikkarte, {stufe} (ms je Bild, Mittel über alle Ansichten):")
        for name, ms in sorted(werte.items(), key=lambda e: -e[1]):
            if ms >= UNWICHTIG:
                print(f"  {ms:6.2f}  {name}")
    return lauf.returncode


if __name__ == "__main__":
    sys.exit(main())
