#!/usr/bin/env python3
"""Einschusslöcher für die Decals der Waffen (Effekte.einschlag): Stein mit ausgebrochenem Krater, Blech mit aufgeworfenem Rand,
Holz mit Splittern längs der Maserung. Alles gerechnet, ohne Vorlagen.

    python3 blender/effekte_einschuss.py          alles (spiel/assets/effekte/einschuss_*.webp)

je Bild: einschuss_<art>_farbe (Farbe mit Alpha; grau, die Wand färbt sie über Decal.modulate), einschuss_<art>_normal (Relief: Der
Krater fängt das Licht der Kopflampe). Danach in Godot importieren. Braucht numpy, scipy und pillow (Werkzeug aus effekte.py).
"""

import numpy as np
from PIL import Image
from scipy import ndimage

from effekte import ZIEL, glatt, rauschen, weich, zellen

N = 256


def feld():
    y, x = (np.mgrid[0:N, 0:N] + 0.5) / N * 2 - 1
    return x, y, np.hypot(x, y), np.arctan2(y, x)


def ring(saat, wellen):
    """Rauschen entlang des Umfangs (Zufall je Winkel, nahtlos), -1…1."""
    z = np.random.default_rng(saat)
    w = np.linspace(-np.pi, np.pi, 1024)
    s = sum(z.normal() / k ** 0.7 * np.cos(k * w + z.uniform(0, 6.3)) for k in range(2, wellen))
    return w, s / np.abs(s).max()


def schatten(hoehe, weite):
    """Dunkel, wo es tiefer liegt als ringsum: Der Krater liest sich auch bei Licht genau von vorn."""
    return np.clip(1 + (hoehe - weich(hoehe, weite)) * 1.5, 0.25, 1.5)


def ablegen(name, farbe, alpha, hoehe, relief):
    gx = np.gradient(weich(hoehe, 0.7), axis=1) * relief
    gy = np.gradient(weich(hoehe, 0.7), axis=0) * relief
    n = np.stack([-gx, gy, np.ones_like(gx)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    f = np.dstack([np.clip(farbe, 0, 1), np.clip(alpha, 0, 1)])
    Image.fromarray((f * 255 + 0.5).astype(np.uint8), "RGBA").save(ZIEL / f"einschuss_{name}_farbe.webp", quality=92, exact=True)
    Image.fromarray(((n * 0.5 + 0.5) * 255 + 0.5).astype(np.uint8), "RGB").save(ZIEL / f"einschuss_{name}_normal.webp", quality=94)


def stein(nr):
    x, y, r, wi = feld()
    z = np.random.default_rng(40 + nr)
    w, s = ring(50 + nr, 6)
    rand = 0.42 + 0.15 * np.interp(wi, w, s)
    grob, fein = rauschen(N, 5, 60 + nr), rauschen(N, 26, 70 + nr)
    kante, nummer, kern, m = zellen(N, 260, 80 + nr, verzug=((grob - 0.5) * 26, (fein - 0.5) * 12))
    stufe = z.uniform(0, 1, m)[nummer]                 # jede abgeplatzte Scholle liegt anders tief und kippt anders
    kipp = (kern * z.normal(0, 1, (m, 2))[nummer]).sum(-1) / 18
    innen = glatt(rand + 0.035, rand - 0.035, r + (stufe - 0.5) * 0.30 + (fein - 0.5) * 0.10)
    tief = innen * (0.35 + 0.65 * np.clip(1 - r / rand, 0, 1)) + innen * (stufe * 0.12 + kipp * 0.09)
    loch = glatt(0.17, 0.10, r + (fein - 0.5) * 0.09)
    tief += loch * 1.1
    # feine Risse laufen über den Krater hinaus
    riss = np.zeros((N, N))
    for _ in range(6):
        a = z.uniform(-np.pi, np.pi)
        l = x * np.cos(a) + y * np.sin(a)
        q = -x * np.sin(a) + y * np.cos(a) + (grob - 0.5) * 0.42 * l
        riss = np.maximum(riss, np.exp(-(q / 0.012) ** 2) * glatt(0.2, 0.35, l) * glatt(z.uniform(0.6, 0.92), 0.4, l))
    hell = 0.62 + 0.32 * fein + 0.12 * (stufe - 0.5)   # frischer Bruch ist heller als die alte Wand
    hell *= 1 - 0.45 * glatt(0.34, 0.10, r)            # zur Mitte Blei und Schmauch
    staub = np.exp(-((r - rand) / 0.16) ** 2) * (r > rand) * glatt(0.35, 0.75, fein) * 0.5
    hell *= schatten(-tief, 9) * (0.62 + 0.5 * glatt(0.12, 0.55, r))
    f = hell * (1 - loch) + 0.012 * loch
    f = np.where(innen + loch > 0.02, f, 0.78)
    f = f * (1 - riss * (1 - innen)) + 0.05 * riss * (1 - innen)
    ablegen(f"stein_{nr}", np.dstack([f, f * 0.985, f * 0.96]), np.maximum.reduce([innen, loch, staub, riss * 0.85]) * glatt(1.0, 0.9, r), -tief, 15.0)


def metall():
    x, y, r, wi = feld()
    w, s = ring(91, 9)
    rand = 0.27 + 0.03 * np.interp(wi, w, s)
    fein = rauschen(N, 30, 92)
    loch = glatt(rand + 0.015, rand - 0.02, r)
    wulst = np.exp(-((r - rand - 0.07) / 0.055) ** 2) * (0.75 + 0.35 * np.interp(wi, *ring(93, 7)))
    delle = np.exp(-(r / 0.62) ** 2)
    blank = np.clip(wulst * 1.1, 0, 1) * (0.55 + 0.5 * fein)     # Lack ab, blankes Blech
    russ = np.exp(-((r - 0.42) / 0.24) ** 2) * (0.35 + 0.8 * fein) * 0.8
    f = np.dstack([0.05 + 0.75 * blank, 0.05 + 0.72 * blank, 0.05 + 0.69 * blank]) * (1 - loch[..., None]) + 0.004 * loch[..., None]
    ablegen("metall", f, np.maximum.reduce([loch, np.clip(blank * 1.4, 0, 1), russ]) * glatt(1.0, 0.85, r), wulst * 0.8 - loch * 1.6 - delle * 0.7, 9.0)


def holz():
    x, y, r, wi = feld()
    z = np.random.default_rng(95)
    fein = rauschen(N, 26, 96)
    faser = zug(z.uniform(0, 1, (N, N)))
    q = np.abs(x + (fein - 0.5) * 0.10)
    laenge = 0.34 + 0.6 * faser                                  # Splitter reißen unterschiedlich weit längs der Maserung aus
    auf = glatt(0.02, -0.03, q - 0.27 * np.clip(1 - np.abs(y) / laenge, 0, 1) ** 0.7)
    loch = glatt(0.17, 0.12, np.hypot(x, y * 0.8) + (fein - 0.5) * 0.06)
    f = (0.35 + 0.75 * faser) * schatten(-auf * (0.3 + 0.7 * faser), 5) * (1 - loch) + 0.01 * loch
    ablegen("holz", np.dstack([f, f * 0.80, f * 0.56]), np.maximum(auf, loch) * glatt(1.0, 0.9, r), -auf * (0.4 + 0.6 * faser) - loch, 14.0)


def zug(a):
    """Längs verwischt: Maserung."""
    b = ndimage.gaussian_filter(a, (16, 0.9), mode="wrap")
    return np.clip((b - b.min()) / (b.max() - b.min()), 0, 1)


if __name__ == "__main__":
    stein(1)
    stein(2)
    metall()
    holz()
