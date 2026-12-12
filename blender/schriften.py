"""Abgenutzte Schablonenschrift für die Wandbeschriftung des Bunkers (kein Blender nötig, nur Pillow und NumPy).

    python3 blender/schriften.py

Liest die Schablonenschrift spiel/assets/schriften/big_shoulders_stencil.ttf (SIL OFL), zeichnet jedes Zeichen in
96 px und nutzt es ab wie Farbe, die durch eine Schablone gesprüht wurde und seitdem an der Wand altert: fransige
Ränder, abgeplatzte Stellen, verblasste Flecken und ein Hauch Sprühnebel um die Buchstaben. Ergebnis ist eine
Bitmap-Schrift (BMFont, Text-.fnt + .png), die Godot als FontFile lädt: spiel/assets/schriften/schablone_abgenutzt.*
Jedes Zeichen nutzt sich anders ab (Rauschen über den ganzen Atlas). Danach: godot --headless --path spiel --import.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ORDNER = Path(__file__).resolve().parent.parent / "spiel" / "assets" / "schriften"
QUELLE = ORDNER / "big_shoulders_stencil.ttf"
ZIEL = "schablone_abgenutzt"
GROESSE = 96          # = font_size der Label3D in Schilder
GEWICHT = 780         # Achse wght der variablen Schrift
RAND = 6              # Platz um jedes Zeichen (Sprühnebel)
ATLAS = 1024
ZEICHEN = ("".join(chr(c) for c in range(0x20, 0x7F)) + "ÄÖÜäöüß·–—„“”‚‘’…°±×←→↑↓½éèáàóç§€")
SAAT = 1961


def _rauschen(rng: np.random.Generator, h: int, w: int, raster: int) -> np.ndarray:
    """Weiches Wertrauschen 0..1 (Zufallsgitter, bikubisch vergrößert)."""
    klein = rng.random((h // raster + 2, w // raster + 2)).astype(np.float32)
    bild = Image.fromarray((klein * 255).astype(np.uint8)).resize(((w // raster + 2) * raster, (h // raster + 2) * raster),
                                                                   Image.BICUBIC)
    return np.asarray(bild, dtype=np.float32)[:h, :w] / 255.0


def _abnutzen(deckung: np.ndarray, rng: np.random.Generator) -> np.ndarray:
    """deckung 0..1 (ganzer Atlas) → abgenutzte Deckkraft 0..1."""
    h, w = deckung.shape
    weich = np.asarray(Image.fromarray((deckung * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.6)),
                       dtype=np.float32) / 255.0
    # fransige Ränder: die weichgezeichnete Form an einer verrauschten Schwelle schneiden
    fein = _rauschen(rng, h, w, 3) * 0.6 + _rauschen(rng, h, w, 7) * 0.4
    schwelle = 0.32 + (fein - 0.5) * 0.5
    kante = np.clip((weich - schwelle) * 7.0, 0.0, 1.0)
    form = np.minimum(kante, np.clip(deckung * 1.6, 0.0, 1.0))
    # abgeplatzte Stellen: kleine Löcher, wo zwei Rauschlagen zugleich hoch sind
    loch = _rauschen(rng, h, w, 5) * _rauschen(rng, h, w, 17)
    form *= 1.0 - np.clip((loch - 0.55) * 9.0, 0.0, 1.0)
    # verblasste Flecken (große Wolken) und Körnung der Farbe
    blass = 0.76 + 0.24 * np.clip(_rauschen(rng, h, w, 40) * 1.3, 0.0, 1.0)
    korn = 0.86 + 0.14 * rng.random((h, w)).astype(np.float32)
    form *= blass * korn
    # Sprühnebel: ein weicher, schwacher Hof um die Buchstaben
    nebel = np.asarray(Image.fromarray((deckung * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3.5)),
                       dtype=np.float32) / 255.0
    nebel *= 0.16 * _rauschen(rng, h, w, 9)
    return np.clip(np.maximum(form, nebel), 0.0, 1.0)


def bauen() -> None:
    schrift = ImageFont.truetype(str(QUELLE), GROESSE)
    schrift.set_variation_by_axes([GEWICHT])
    oben, unten = schrift.getmetrics()
    zeilen = oben + unten
    deckung = np.zeros((ATLAS, ATLAS), dtype=np.float32)
    eintraege = []
    x = y = 1
    zeilen_hoehe = 0
    for z in ZEICHEN:
        links, kopf, rechts, fuss = schrift.getbbox(z, anchor="ls")
        breite = max(rechts - links, 1) + 2 * RAND
        hoehe = max(fuss - kopf, 1) + 2 * RAND
        if x + breite >= ATLAS:
            x = 1
            y += zeilen_hoehe + 1
            zeilen_hoehe = 0
        if y + hoehe >= ATLAS:
            raise SystemExit("Atlas zu klein")
        feld = Image.new("L", (breite, hoehe), 0)
        ImageDraw.Draw(feld).text((RAND - links, RAND - kopf), z, font=schrift, fill=255, anchor="ls")
        deckung[y:y + hoehe, x:x + breite] = np.asarray(feld, dtype=np.float32) / 255.0
        eintraege.append((ord(z), x, y, breite, hoehe, links - RAND, oben + kopf - RAND, round(schrift.getlength(z))))
        x += breite + 1
        zeilen_hoehe = max(zeilen_hoehe, hoehe)
    alpha = _abnutzen(deckung, np.random.default_rng(SAAT))
    bild = np.zeros((ATLAS, ATLAS, 4), dtype=np.uint8)
    bild[..., :3] = 255
    bild[..., 3] = (alpha * 255).astype(np.uint8)
    Image.fromarray(bild, "RGBA").save(ORDNER / f"{ZIEL}.png", optimize=True)
    zeilen_text = [
        f'info face="Schablone abgenutzt" size={GROESSE} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 '
        f'padding=0,0,0,0 spacing=1,1 outline=0',
        f"common lineHeight={zeilen} base={oben} scaleW={ATLAS} scaleH={ATLAS} pages=1 packed=0 alphaChnl=0 redChnl=0 "
        f"greenChnl=0 blueChnl=0",
        f'page id=0 file="{ZIEL}.png"',
        f"chars count={len(eintraege)}",
    ]
    for code, ex, ey, eb, eh, dx, dy, vor in eintraege:
        zeilen_text.append(f"char id={code} x={ex} y={ey} width={eb} height={eh} xoffset={dx} yoffset={dy} "
                           f"xadvance={vor} page=0 chnl=15")
    (ORDNER / f"{ZIEL}.fnt").write_text("\n".join(zeilen_text) + "\n", encoding="utf-8")
    print(f"{len(eintraege)} Zeichen → {ORDNER / ZIEL}.fnt/.png")


if __name__ == "__main__":
    bauen()
