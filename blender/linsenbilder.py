"""Bilder fürs Licht: Kegel der Kopflampe und Schmutz auf der Linse der Helmkamera (kein Blender nötig, nur Pillow
und NumPy).

    python3 blender/linsenbilder.py

lampenkegel.png  Was die Kopflampe an die Wand wirft (Light3D.light_projector): heller Fleck in der Mitte, Ring vom
                 Reflektor, breiter schwacher Saum, dazu Riefen und Staub auf dem Glas. Schwarz am Rand.
linsenschmutz.png  Wo Licht auf der Linse aufglüht (Environment.glow_map): Fingerabdruck, Schlieren vom Abwischen,
                 Tröpfchen und Staub. Dunkel = sauber.
Beide landen in spiel/assets/licht/. Danach: godot --headless --path spiel --import.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ORDNER = Path(__file__).resolve().parent.parent / "spiel" / "assets" / "licht"
SAAT = 1961


def rauschen(rng: np.random.Generator, h: int, w: int, raster: int) -> np.ndarray:
    """Weiches Wertrauschen 0..1."""
    klein = (rng.random((h // raster + 3, w // raster + 3)) * 255).astype(np.uint8)
    gross = Image.fromarray(klein).resize(((w // raster + 3) * raster, (h // raster + 3) * raster), Image.BICUBIC)
    return np.asarray(gross, dtype=np.float32)[:h, :w] / 255.0


def weich(a: np.ndarray, radius: float) -> np.ndarray:
    bild = Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(radius))
    return np.asarray(bild, dtype=np.float32) / 255.0


def stufe(a: float, b: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lampenkegel(g: int = 512) -> Image.Image:
    rng = np.random.default_rng(SAAT)
    y, x = np.mgrid[0:g, 0:g].astype(np.float32)
    x = (x + 0.5) / g * 2.0 - 1.0
    y = (y + 0.5) / g * 2.0 - 1.0
    # der Reflektor ist alt und verbeult: Mitte leicht daneben, Rand nicht ganz rund
    winkel = np.arctan2(y, x)
    r = np.hypot(x, y)
    beule = 1.0 + 0.022 * np.sin(winkel * 3.0 + 0.7) + 0.014 * np.sin(winkel * 7.0 + 2.1)
    rk = r * beule
    mitte = np.hypot(x - 0.02, y + 0.015)
    fleck = np.exp(-(mitte / 0.23) ** 2)                      # Brennfleck
    hof = np.exp(-(rk / 0.5) ** 2.4) * 0.36                   # Hof ringsum
    ring = np.exp(-((rk - 0.5) / 0.05) ** 2) * 0.05           # Ring vom Rand des Reflektors
    ring2 = np.exp(-((rk - 0.31) / 0.03) ** 2) * 0.035
    saum = (1.0 - stufe(0.66, 0.98, rk)) * 0.14                # breiter Saum: damit sieht man, wohin man tritt
    licht = fleck * 0.78 + hof + ring + ring2 + saum
    # Riefen im Reflektor (Strahlen), Schlieren und Staub auf dem Glas
    strahl = rauschen(rng, 1, 720, 6)[0]
    riefen = strahl[((winkel + np.pi) / (2 * np.pi) * 719).astype(int)]
    licht *= 0.9 + 0.2 * (riefen - 0.5) * stufe(0.12, 0.5, r)
    licht *= 0.9 + 0.2 * rauschen(rng, g, g, 40)
    staub = Image.new("L", (g, g), 0)
    d = ImageDraw.Draw(staub)
    for _ in range(46):
        a, b = rng.random(2) * g
        s = rng.uniform(1.0, 4.5)
        d.ellipse((a - s, b - s, a + s, b + s), fill=int(rng.uniform(60, 190)))
    licht *= 1.0 - 0.55 * weich(np.asarray(staub, dtype=np.float32) / 255.0, 2.2)
    licht *= 1.0 - stufe(0.93, 0.995, r)                      # am Rand ganz schwarz, sonst sieht man das Quadrat
    licht = np.clip(licht / licht.max(), 0.0, 1.0)
    # leichte Farbe: innen weißer, außen gelblicher (Rand des Reflektors)
    warm = stufe(0.12, 0.7, r)
    rgb = np.stack([licht, licht * (1.0 - 0.05 * warm), licht * (1.0 - 0.16 * warm)], axis=-1)
    # sRGB: Godot liest die Textur als Farbe
    rgb = np.where(rgb <= 0.0031308, rgb * 12.92, 1.055 * np.power(np.maximum(rgb, 1e-6), 1 / 2.4) - 0.055)
    rgb += (rng.random(rgb.shape) - 0.5) / 255.0              # gegen Streifen im Dunkeln
    return Image.fromarray((np.clip(rgb, 0, 1) * 255 + 0.5).astype(np.uint8))


def linsenschmutz(w: int = 1024, h: int = 576) -> Image.Image:
    rng = np.random.default_rng(SAAT + 1)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    schicht = np.zeros((h, w), dtype=np.float32)
    # Schlieren vom Abwischen mit dem Ärmel: Bögen in einer Richtung, sehr schwach
    lauf = (x * 0.82 + y * 0.57) + 0.00045 * (x - w * 0.4) ** 2
    linien = rauschen(rng, 1, 4096, 7)[0][np.clip(lauf * 1.6, 0, 4095).astype(int)]
    schlieren = stufe(0.62, 0.95, linien) * stufe(0.45, 0.8, rauschen(rng, h, w, 150)) * rauschen(rng, h, w, 26)
    schicht += weich(schlieren, 1.6) * 0.34
    # Flecken und Schleier
    schicht += stufe(0.55, 0.95, rauschen(rng, h, w, 90) * 0.6 + rauschen(rng, h, w, 34) * 0.4) * 0.2
    # Fingerabdruck am Rand
    fx, fy = w * 0.83, h * 0.24
    dx, dy = (x - fx) / 74.0, (y - fy) / 100.0
    rr = np.hypot(dx, dy)
    rillen = 0.5 + 0.5 * np.sin(np.hypot(dx * 1.1, dy * 0.8 + 0.3) * 74.0 + 16.0 * rauschen(rng, h, w, 48))
    abdruck = (1.0 - stufe(0.45, 1.0, rr)) * stufe(0.35, 0.85, rillen) * stufe(0.25, 0.8, rauschen(rng, h, w, 18))
    schicht += weich(abdruck, 0.9) * 0.5
    # Staub, Fussel und Tröpfchen
    bild = Image.new("L", (w * 2, h * 2), 0)
    d = ImageDraw.Draw(bild)
    for _ in range(520):
        a, b = rng.random() * w * 2, rng.random() * h * 2
        s = rng.exponential(2.2) + 0.8
        d.ellipse((a - s, b - s, a + s, b + s), fill=int(rng.uniform(40, 210)))
    for _ in range(26):
        a, b = rng.random() * w * 2, rng.random() * h * 2
        s = rng.uniform(9, 30)
        d.ellipse((a - s, b - s * rng.uniform(0.8, 1.1), a + s, b + s), outline=int(rng.uniform(90, 200)),
                  fill=int(rng.uniform(20, 60)), width=3)
    for _ in range(16):
        a, b = rng.random() * w * 2, rng.random() * h * 2
        p = [(a, b)]
        r = rng.uniform(0, 6.28)
        for _ in range(9):
            r += rng.normal(0, 0.4)
            p.append((p[-1][0] + np.cos(r) * 9, p[-1][1] + np.sin(r) * 9))
        d.line(p, fill=int(rng.uniform(50, 130)), width=2)
    klein = bild.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.1))
    schicht += np.asarray(klein, dtype=np.float32) / 255.0 * 0.75
    # in der Mitte sauberer: dort schaut man hin
    mitte = np.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2))
    schicht *= 0.35 + 0.65 * stufe(0.15, 0.85, mitte)
    schicht = np.clip(schicht, 0, 1)
    rgb = np.stack([schicht, schicht * 0.97, schicht * 0.92], axis=-1)
    return Image.fromarray((rgb * 255).astype(np.uint8))


if __name__ == "__main__":
    ORDNER.mkdir(parents=True, exist_ok=True)
    lampenkegel().save(ORDNER / "lampenkegel.png")
    linsenschmutz().save(ORDNER / "linsenschmutz.png")
    print("geschrieben:", ORDNER)
