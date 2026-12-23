"""Gebrauchsspuren und Werkstoffe für alles, was man in der Hand hält (Waffen, Ausbauteile, Aufsätze, Hände).

Rechnet nur mit numpy (kein Blender nötig), Ergebnis in spiel/assets/waffen/stoffe/:
  gebrauch.webp                 R Fingerabdrücke und Schmierfilm (Rauheit), G Kratzer, B Dreck in Flecken, A feines Korn
  <art>_farbe/_normal/_rau      Kacheln für Werkstoffe.stoff: stahl (gebürstet, brüniert), platte (Einbrennlack mit Abplatzern),
                                gummi (Rautenriffelung, abgegriffen), anzug (Köpergewebe), holz (geölter Nussbaum, Poly Haven, CC0)

Aufruf: python3 blender/waffenstoffe.py [gebrauch stahl platte gummi anzug holz]
"""
import io
import json
import sys
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, str(Path(__file__).parent))
from effekte import glatt, rauschen, relief   # noqa: E402

ZIEL = Path(__file__).parent.parent / "spiel/assets/waffen/stoffe"


def speichern(name, *kanaele, guete=92, normal=False):
    ZIEL.mkdir(parents=True, exist_ok=True)
    feld = (np.clip(np.stack(np.broadcast_arrays(*kanaele), -1), 0, 1) * 255 + 0.5).astype(np.uint8)
    datei = ZIEL / f"{name}.webp"
    Image.fromarray(feld).save(datei, quality=guete, method=6, exact=True)
    ziel = datei.with_name(datei.name + ".import")
    if not ziel.exists():
        ziel.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                        f'source_file="res://assets/waffen/stoffe/{datei.name}"\n\n[params]\n\n'
                        f"compress/mode=2\ncompress/high_quality=true\ncompress/normal_map={1 if normal else 2}\n"
                        "mipmaps/generate=true\nroughness/mode=1\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n")
    print("→", name, feld.shape, datei.stat().st_size // 1024, "kB", flush=True)


def wickeln(f, sigma):
    return ndimage.gaussian_filter(f, sigma, mode="wrap")


def kratzer(n, menge, saat, lang=(40, 260), winkel=None, streu=0.25, dick=0.7):
    """Dünne, leicht gebogene Kratzer mit wechselndem Druck, nahtlos."""
    z = np.random.default_rng(saat)
    b = np.zeros((n, n), np.float32)
    for _ in range(menge):
        w = (winkel if winkel is not None else z.uniform(0, np.pi)) + z.normal(0, streu)
        l = z.uniform(*lang)
        x, y = z.uniform(0, n, 2)
        bogen = z.normal(0, 0.0012)
        t = np.arange(0, l, 0.5)
        wi = w + bogen * t
        xs = x + np.cumsum(np.cos(wi)) * 0.5
        ys = y + np.cumsum(np.sin(wi)) * 0.5
        druck = z.uniform(0.35, 1.0) * np.sin(np.pi * np.clip(t / l, 0, 1)) ** 0.5 * (0.7 + 0.3 * np.sin(t * z.uniform(0.02, 0.1)))
        np.maximum.at(b, (ys.astype(int) % n, xs.astype(int) % n), druck)
    return np.clip(wickeln(b, dick) * (1 + 2.2 * dick), 0, 1)


def fingerabdruecke(n, menge, saat, gross=52):
    """Abdrücke: gebogene Rillen um einen Wirbel, unvollständig aufgedrückt, manche verwischt."""
    z = np.random.default_rng(saat)
    aus = np.zeros((n, n), np.float32)
    s = int(gross * 1.6)
    y, x = np.mgrid[-s:s + 1, -s:s + 1].astype(np.float32)
    for _ in range(menge):
        w = z.uniform(0, 2 * np.pi)
        u = x * np.cos(w) + y * np.sin(w)
        v = -x * np.sin(w) + y * np.cos(w)
        a, b = gross * z.uniform(0.75, 1.0), gross * z.uniform(1.0, 1.35)
        weit = np.sqrt((u / a) ** 2 + (v / b) ** 2)
        mitte = np.hypot(u - z.uniform(-8, 8), (v + gross * 0.25) * 0.72)
        rillen = 0.5 + 0.5 * np.sin(mitte * 2 * np.pi / 4.6 + np.sin(u * 0.05) * 2.0 + np.sin(v * 0.07) * 1.4)
        form = 1 - glatt(0.7, 1.02, weit + (rauschen(2 * s + 2, 5, int(z.integers(1e6)))[:2 * s + 1, :2 * s + 1] - 0.5) * 0.8)
        druck = form * (0.35 + 0.65 * rillen) * z.uniform(0.4, 1.0)
        if z.random() < 0.4:
            druck = ndimage.uniform_filter1d(druck, int(z.integers(8, 26)), axis=0)
        cx, cy = z.integers(0, n, 2)
        yy = (cy + np.arange(-s, s + 1)) % n
        xx = (cx + np.arange(-s, s + 1)) % n
        aus[np.ix_(yy, xx)] = np.maximum(aus[np.ix_(yy, xx)], druck)
    return aus


def bild_gebrauch():
    n = 1024
    finger = fingerabdruecke(n, 26, 3)
    film = glatt(0.45, 0.75, rauschen(n, 4, 5)) * (0.55 + 0.45 * rauschen(n, 60, 6))
    wisch = ndimage.uniform_filter1d(rauschen(n, 90, 7), 90, axis=1, mode="wrap")
    wisch = np.clip((wisch - wisch.mean()) * 4 + 0.5, 0, 1)
    ritz = np.maximum(kratzer(n, 210, 11, (14, 130), dick=0.55) * 0.8, kratzer(n, 90, 12, (60, 420), 0.12, 0.14, 0.7))
    dreck = np.clip(glatt(0.42, 0.72, rauschen(n, 6, 13)) * 0.7 + glatt(0.5, 0.8, rauschen(n, 26, 14)) * 0.5, 0, 1)
    korn = rauschen(n, 260, 15)
    speichern("gebrauch", np.clip(finger * 0.75 + film * 0.35 + (wisch - 0.5) * 0.3, 0, 1), ritz, dreck, korn)


def ausgeben(name, farbe, hoehe, rau, staerke):
    nx, ny = relief(hoehe, staerke)
    nz = np.sqrt(np.clip(1 - (nx * 2 - 1) ** 2 - (ny * 2 - 1) ** 2, 0, 1)) * 0.5 + 0.5
    speichern(name + "_normal", nx, ny, nz, normal=True)
    speichern(name + "_farbe", *(farbe if isinstance(farbe, tuple) else (farbe, farbe, farbe)))
    speichern(name + "_rau", rau, rau, rau)


def bild_stahl():
    n = 512
    buerste = ndimage.uniform_filter1d(np.random.default_rng(1).random((n, n)), 140, axis=1, mode="wrap")
    buerste = np.clip((buerste - 0.5) * 9 + 0.5, 0, 1)
    ritz = kratzer(n, 80, 21, (10, 120), 0.1, 0.5, 0.55)
    fleck = rauschen(n, 5, 22)
    hoehe = 0.5 + (buerste - 0.5) * 0.05 - ritz * 0.25 + (rauschen(n, 120, 23) - 0.5) * 0.06
    farbe = np.clip(0.62 + (buerste - 0.5) * 0.10 + (fleck - 0.5) * 0.22 + ritz * 0.33, 0, 1)
    rau = np.clip(0.62 + (rauschen(n, 9, 24) - 0.5) * 0.45 + (buerste - 0.5) * 0.12 - ritz * 0.2, 0.1, 1)
    ausgeben("stahl", (farbe, farbe * 1.005, farbe * 1.02), hoehe, rau, 9)


def bild_platte():
    n = 512
    haut = rauschen(n, 55, 31)          # Orangenhaut des Einbrennlacks
    platz = glatt(0.70, 0.73, rauschen(n, 9, 32) * 0.7 + rauschen(n, 60, 33) * 0.3)
    ritz = kratzer(n, 60, 34, (14, 150), None, 0.4, 0.6)
    hoehe = 0.5 + (haut - 0.5) * 0.12 - platz * 0.30 - ritz * 0.22
    farbe = np.clip(0.66 + (rauschen(n, 4, 35) - 0.5) * 0.2 + ritz * 0.26 - platz * 0.30, 0, 1)
    rau = np.clip(0.60 + (rauschen(n, 10, 36) - 0.5) * 0.4 + platz * 0.25 - ritz * 0.1, 0.1, 1)
    ausgeben("platte", farbe, hoehe, rau, 9)


def bild_gummi():
    n = 512
    y, x = np.mgrid[0:n, 0:n] / n
    k = 16
    u = np.abs(((x + y) * k) % 1 - 0.5) * 2
    v = np.abs(((x - y) * k) % 1 - 0.5) * 2
    pyramide = np.minimum(1 - u, 1 - v)
    kopf = np.clip(pyramide * 2.1, 0, 1) ** 0.8
    ab = glatt(0.45, 0.7, rauschen(n, 4, 41))      # abgegriffen: die Spitzen sind rund und glänzen
    hoehe = np.minimum(kopf, 1 - 0.35 * ab) + (rauschen(n, 130, 42) - 0.5) * 0.10
    farbe = np.clip(0.34 + 0.34 * kopf + ab * 0.10 * kopf + (rauschen(n, 40, 43) - 0.5) * 0.10, 0, 1)
    ausgeben("gummi", farbe, hoehe, np.clip(0.9 - ab * kopf * 0.35, 0.1, 1), 14)


def bild_anzug():
    """Köper: Kettfäden laufen über zwei, unter zwei Schussfäden, je Reihe um einen versetzt; Fäden aus verdrillten Fasern."""
    n, k = 512, 48
    y, x = np.mgrid[0:n, 0:n] / n * k
    verzug = (rauschen(n, 12, 51) - 0.5) * 0.5
    x, y = x + verzug, y + (rauschen(n, 12, 52) - 0.5) * 0.5
    fx, fy = x % 1 - 0.5, y % 1 - 0.5
    ix, iy = np.floor(x).astype(int), np.floor(y).astype(int)
    kette = ((ix + iy) % 4) < 2
    rund_k = np.sqrt(np.clip(1 - (fx * 2.05) ** 2, 0, 1))
    rund_s = np.sqrt(np.clip(1 - (fy * 2.05) ** 2, 0, 1))
    faser_k = 0.5 + 0.5 * np.sin((y * 3.2 + fx * 5.0) * 2 * np.pi)
    faser_s = 0.5 + 0.5 * np.sin((x * 3.2 + fy * 5.0) * 2 * np.pi)
    hoehe = np.where(kette, 0.45 + 0.5 * rund_k + 0.06 * faser_k, 0.25 + 0.5 * rund_s + 0.06 * faser_s)
    fussel = rauschen(n, 200, 53)
    farbe = np.clip(0.30 + 0.42 * hoehe + (fussel - 0.5) * 0.18 + (rauschen(n, 5, 54) - 0.5) * 0.16, 0, 1)
    ausgeben("anzug", farbe, wickeln(hoehe, 0.6), np.clip(0.92 + (fussel - 0.5) * 0.1, 0, 1), 5)


def bild_holz():
    """Geölter Nussbaum von Poly Haven (CC0), Maserung längs der Bildhöhe, grau gerechnet wie die anderen Kacheln (Farbe aus dem Stoff)."""
    kopf = {"User-Agent": "texture-fetch/1.0"}
    lies = lambda u: urllib.request.urlopen(urllib.request.Request(u, headers=kopf), timeout=60).read()   # noqa: E731
    d = json.loads(lies("https://api.polyhaven.com/files/black_walnut_veneer_02"))
    karte = {}
    for art, weg in {"farbe": "Diffuse", "normal": "nor_gl", "rau": "Rough"}.items():
        bild = Image.open(io.BytesIO(lies(d[weg]["1k"]["jpg"]["url"]))).convert("RGB")
        karte[art] = np.asarray(bild, np.float32) / 255
    f = karte["farbe"]
    if np.abs(np.diff(f.mean(-1), axis=0)).mean() > np.abs(np.diff(f.mean(-1), axis=1)).mean():   # Maserung quer: drehen
        karte = {k: np.rot90(v) for k, v in karte.items()}
        nn = karte["normal"].copy()
        nn[..., 0], nn[..., 1] = 1 - karte["normal"][..., 1], karte["normal"][..., 0]
        karte["normal"] = nn
    f = karte["farbe"]
    f = f / f.mean((0, 1)) * 0.60
    speichern("holz_farbe", *[f[..., i] * 0.5 + f.mean(-1) * 0.5 for i in range(3)])
    speichern("holz_normal", *[karte["normal"][..., i] for i in range(3)], normal=True)
    speichern("holz_rau", *[np.clip(karte["rau"][..., 0] * 1.0, 0, 1)] * 3)


TEILE = {"gebrauch": bild_gebrauch, "stahl": bild_stahl, "platte": bild_platte, "gummi": bild_gummi, "anzug": bild_anzug, "holz": bild_holz}

if __name__ == "__main__":
    for name in sys.argv[1:] or TEILE:
        TEILE[name]()
