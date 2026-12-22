#!/usr/bin/env python3
"""Fotografierte Werkstoffe für den Bunker aufbereiten (Poly Haven, CC0) und eigene Kacheln rechnen.

    python3 blender/werkstoffe.py                 alles (spiel/assets/werkstoffe/*.webp)
    python3 blender/werkstoffe.py ziegel fliesen  nur diese
    python3 blender/werkstoffe.py --mittel        nur die mittleren Farben zeigen (Tabelle Stoffe.SCAN)

Je Werkstoff drei Bilder: <name>_farbe (sRGB), <name>_normal (OpenGL, y nach oben) und <name>_arh: Rot Verdeckung,
Grün Rauheit, Blau Höhe (bei Metallen, art "metall": Metallanteil statt Höhe). Die Originale liegen im Zwischenspeicher
~/.cache/schacht-9/werkstoffe. Danach in Godot importieren; die .import-Dateien schreibt dieses Skript mit (VRAM-Format).
Braucht numpy, scipy und pillow.
"""

from __future__ import annotations

import io
import json
import sys
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ZIEL = Path(__file__).resolve().parent.parent / "spiel" / "assets" / "werkstoffe"
LAGER = Path.home() / ".cache" / "schacht-9" / "werkstoffe"

# Name → (Kennung bei Poly Haven, Auflösung, Metall?)
SCANS = {
    "ziegel": ("red_brick_plaster_patch_02", 2, False),
    "klinker": ("brick_wall_10", 1, False),
    "kalkziegel": ("painted_worn_brick", 1, False),
    "putz": ("damaged_plaster", 2, False),
    "putz_glatt": ("yellow_plaster", 1, False),
    "anstrich": ("painted_concrete", 2, False),
    "beton": ("dirty_concrete", 1, False),
    "schalbeton": ("concrete_wall_006", 2, False),
    "betonboden": ("damaged_concrete_floor", 2, False),
    "hallenboden": ("concrete_floor_damaged_01", 1, False),
    "fels": ("rock_face_03", 2, False),
    "kopfstein": ("cobblestone_05", 2, False),
    "pflaster": ("floor_klinkers_04", 1, False),
    "wellblech": ("factory_wall", 1, True),
    "paneel": ("metal_plate_02", 2, True),
    "riffel": ("metal_plate", 1, True),
    "dielen": ("dark_wooden_planks", 2, False),
    "parkett": ("old_wooden_floor_02", 1, False),
    "taefelung": ("wood_cabinet_worn_long", 1, False),
    "holz": ("wood_table_worn", 1, False),
    "schach": ("floor_tiles_06", 1, False),
    "stahl": ("rusty_metal_sheet", 1, True),
    "lack": ("green_metal_rust", 1, True),
    "rost": ("rusty_metal_04", 1, True),
    "leder": ("fabric_leather_02", 1, False),
    "stoff": ("denim_fabric_05", 1, False),
}


def _hole(url: str) -> bytes:
    anfrage = urllib.request.Request(url, headers={"User-Agent": "texture-fetch/1.0"})
    with urllib.request.urlopen(anfrage, timeout=120) as antwort:
        return antwort.read()


def _karte(kennung: str, karten: tuple, k: int) -> Image.Image | None:
    """Karte eines Werkstoffs in k mal 1024 Bildpunkten (die erste vorhandene der genannten Arten)."""
    LAGER.mkdir(parents=True, exist_ok=True)
    liste = LAGER / f"{kennung}.json"
    if not liste.exists():
        liste.write_bytes(_hole(f"https://api.polyhaven.com/files/{kennung}"))
    daten = json.loads(liste.read_text())
    for karte in karten:
        if karte in daten:
            arten = daten[karte][f"{k}k"]
            wahl = arten.get("jpg") or arten.get("png")
            datei = LAGER / f"{kennung}_{karte}_{k}k{Path(wahl['url']).suffix}"
            if not datei.exists():
                datei.write_bytes(_hole(wahl["url"]))
            return Image.open(datei)
    return None


def _grau(bild: Image.Image | None, n: int, ersatz: float) -> np.ndarray:
    if bild is None:
        return np.full((n, n), ersatz, np.float32)
    a = np.asarray(bild)
    if a.ndim == 3:
        a = a[..., 0]
    a = a.astype(np.float32) / (65535.0 if a.dtype == np.uint16 or a.max() > 255 else 255.0)
    return a


def scan(name: str) -> None:
    kennung, k, metall = SCANS[name]
    n = k * 1024
    farbe = _karte(kennung, ("Diffuse", "diff_png", "col_1"), k).convert("RGB")
    normal = _karte(kennung, ("nor_gl",), k).convert("RGB")
    ao = _grau(_karte(kennung, ("AO",), k), n, 1.0)
    rau = _grau(_karte(kennung, ("Rough",), k), n, 0.8)
    if metall:
        drei = _grau(_karte(kennung, ("Metal",), k), n, 0.0)
    else:
        drei = _grau(_karte(kennung, ("Displacement",), k), n, 0.5)
        lo, hi = np.percentile(drei, [0.5, 99.5])
        drei = np.clip((drei - lo) / max(hi - lo, 1e-4), 0, 1)
    sichern(name, np.asarray(farbe).astype(np.float32) / 255.0, np.asarray(normal).astype(np.float32) / 255.0, ao, rau, drei)


# --- Eigene Kacheln ----------------------------------------------------------------------------------------------------


def rauschen(n: int, zellen: int, saat: int, oktaven: int = 5, faktor: float = 0.5, zellen_y: int | None = None) -> np.ndarray:
    """Nahtloses fraktales Wertrauschen, 0..1. zellen_y: andere Teilung in y (gezogene Fahnen)."""
    z = np.random.default_rng(saat)
    summe = np.zeros((n, n), np.float32)
    gewicht, ges = 1.0, 0.0
    zy = zellen_y or zellen
    for o in range(oktaven):
        gx, gy = zellen * 2**o, zy * 2**o
        if gx > n or gy > n:
            break
        g = z.random((gy, gx)).astype(np.float32)
        x = np.arange(n) * gx / n
        y = np.arange(n) * gy / n
        x0, y0 = x.astype(int), y.astype(int)
        fx, fy = x - x0, y - y0
        fx, fy = (fx**3 * (fx * (fx * 6 - 15) + 10)).astype(np.float32), (fy**3 * (fy * (fy * 6 - 15) + 10)).astype(np.float32)
        a = g[y0][:, x0]
        b = g[y0][:, (x0 + 1) % gx]
        c = g[(y0 + 1) % gy][:, x0]
        d = g[(y0 + 1) % gy][:, (x0 + 1) % gx]
        summe += gewicht * ((a * (1 - fx) + b * fx) * (1 - fy[:, None]) + (c * (1 - fx) + d * fx) * fy[:, None])
        ges += gewicht
        gewicht *= faktor
    s = summe / ges
    return (s - s.min()) / (s.max() - s.min())


def zellen(n: int, anzahl: int, saat: int, dehnung: float = 1.0) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Nahtloses Voronoi: Nummer der Zelle, Abstand zur Mitte, Abstand zum Rand (in Kachelbreiten)."""
    from scipy.spatial import cKDTree
    z = np.random.default_rng(saat)
    p = z.random((anzahl, 2))
    alle = np.concatenate([p + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    nr = np.tile(np.arange(anzahl), 9)
    y, x = np.mgrid[0:n, 0:n] / n
    d, i = cKDTree(alle * [1, dehnung]).query(np.stack([x.ravel(), y.ravel() * dehnung], 1), k=2, workers=-1)
    return nr[i[:, 0]].reshape(n, n), d[:, 0].reshape(n, n).astype(np.float32), (d[:, 1] - d[:, 0]).reshape(n, n).astype(np.float32)


def stufe(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def normalen(h: np.ndarray, staerke: float) -> np.ndarray:
    """Normalen (OpenGL) aus einer Höhe in Bildpunkten mal staerke."""
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 * staerke
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 * staerke
    v = np.stack([-dx, dy, np.ones_like(h)], -1)
    return v / np.linalg.norm(v, axis=-1, keepdims=True) * 0.5 + 0.5


def fliesen() -> None:
    """Glasierte Wandfliesen, 4 × 4 je Kachel: gewölbte Kanten, jede leicht verkippt, Haarrisse, Abplatzer, dreckige Fugen."""
    n, m = 2048, 4
    z = np.random.default_rng(9)
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n * m
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = x - ix, y - iy
    rand = np.minimum(np.minimum(fx, 1 - fx), np.minimum(fy, 1 - fy)) + (rauschen(n, 40, 1, 3) - 0.5) * 0.006
    ton, kx, ky = z.uniform(-1, 1, (m, m)), z.uniform(-1, 1, (m, m)), z.uniform(-1, 1, (m, m))
    flaeche = stufe(0.005, 0.017, rand)
    # Haarrisse in der Glasur (Craquelé), nur auf manchen Fliesen
    _, _, krake = zellen(n, 5200, 3)
    alt = z.random((m, m)) > 0.6
    riss = 0.45 * (1 - stufe(0.0001, 0.0007, krake)) * alt[iy, ix] * stufe(0.35, 0.6, rauschen(n, 5, 4))
    # Bruch quer durch einzelne Fliesen, Abplatzer an den Ecken
    _, _, grob = zellen(n, 26, 5)
    bruch = (1 - stufe(0.0006, 0.002, grob + (rauschen(n, 60, 6, 3) - 0.5) * 0.002)) * (z.random((m, m)) > 0.72)[iy, ix]
    ecke = np.minimum(np.hypot(fx - np.round(fx), fy - np.round(fy)), 9) + (rauschen(n, 24, 7, 4) - 0.5) * 0.22
    platz = (1 - stufe(0.07, 0.085, ecke)) * (z.random((m + 1, m + 1)) > 0.82)[np.round(y).astype(int), np.round(x).astype(int)]
    platz = np.maximum(platz, stufe(0.92, 0.93, rauschen(n, 7, 8, 5)))
    glasur = flaeche * (1 - platz) * (1 - bruch)
    dreck = rauschen(n, 6, 10, 6)
    fahne = rauschen(n, 64, 11, 3, zellen_y=3)
    h = glasur * (0.8 + 0.02 * (kx[iy, ix] * (fx - 0.5) + ky[iy, ix] * (fy - 0.5)) * 4) + platz * flaeche * (0.45 + 0.12 * rauschen(n, 90, 12, 3))
    h = h - riss * 0.03 + (rauschen(n, 14, 13, 2) - 0.5) * 0.035 * glasur
    hell = 0.80 * (1 + 0.07 * ton[iy, ix])
    f = np.stack([hell, hell, hell * 0.985], -1).astype(np.float32)
    f *= (1 - 0.30 * stufe(0.5, 0.95, dreck) - 0.22 * stufe(0.55, 0.9, fahne))[..., None] * [1.0, 0.985, 0.94]
    f = f * (1 - 0.5 * riss[..., None])
    scherben = np.array([0.52, 0.43, 0.34]) * (0.75 + 0.4 * rauschen(n, 60, 14, 4))[..., None]
    f = f * (1 - (platz * flaeche)[..., None]) + scherben * (platz * flaeche)[..., None]
    fuge = np.array([0.20, 0.18, 0.15]) * (0.6 + 0.8 * rauschen(n, 80, 15, 4))[..., None]
    f = f * (flaeche * (1 - bruch))[..., None] + fuge * (1 - flaeche * (1 - bruch))[..., None]
    rau = 0.10 + 0.32 * stufe(0.45, 0.9, dreck) + 0.12 * rauschen(n, 30, 16, 4)
    rau = rau * glasur + 0.92 * (1 - glasur)
    ao = 0.45 + 0.55 * stufe(0.0, 0.035, rand)
    sichern("fliesen", f, normalen(h, 9.0), ao, rau, np.clip(h, 0, 1))


def terrazzo() -> None:
    """Terrazzo: Splitt in drei Größen in Zement, geschliffen; Messingschiene am Rand der Kachel, matte Laufspuren, Risse."""
    n = 2048
    z = np.random.default_rng(21)
    f = np.ones((n, n, 3), np.float32) * [0.62, 0.59, 0.52] * (0.88 + 0.2 * rauschen(n, 8, 22, 6))[..., None]
    toene = np.array([[0.86, 0.84, 0.78], [0.16, 0.15, 0.15], [0.52, 0.27, 0.18], [0.70, 0.62, 0.48], [0.42, 0.42, 0.40]])
    for anzahl, saat, anteil in ((26000, 23, 0.5), (7000, 24, 0.4), (1500, 25, 0.2)):
        nr, _, rand = zellen(n, anzahl, saat)
        dran = z.random(anzahl) < anteil
        ton = toene[z.integers(0, len(toene), anzahl)] * z.uniform(0.85, 1.1, (anzahl, 1))
        maske = 0.85 * stufe(0.0008, 0.002, rand - 0.12 / np.sqrt(anzahl)) * dran[nr]
        f = f * (1 - maske[..., None]) + ton[nr] * maske[..., None]
    _, _, riss = zellen(n, 9, 26)
    riss = (1 - stufe(0.0004, 0.002, riss + (rauschen(n, 40, 27, 4) - 0.5) * 0.02)) * stufe(0.5, 0.7, rauschen(n, 4, 39, 3))
    y, x = np.mgrid[0:n, 0:n]
    kante = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y))
    schiene = kante < 8
    f *= (1 - 0.6 * riss)[..., None] * (1 - 0.22 * stufe(0.5, 0.9, rauschen(n, 5, 28, 6)))[..., None]
    f[schiene] = [0.55, 0.42, 0.2]
    f[(kante >= 8) & (kante < 13)] *= 0.45
    h = 0.6 + 0.05 * rauschen(n, 50, 29, 3) - 0.35 * riss
    h[(kante >= 8) & (kante < 13)] -= 0.25
    rau = 0.16 + 0.42 * stufe(0.4, 0.85, rauschen(n, 6, 30, 6)) + 0.4 * riss
    sichern("terrazzo", f, normalen(h, 4.0), 1 - 0.5 * riss, rau, h)


def linoleum() -> None:
    """Altes Linoleum in Platten (4 × 4 je Kachel): marmoriert, jede Platte um 90° gedreht verlegt, feine Stöße, matt
    getretene Stellen, schwarze Absatzstriemen und Löcher bis auf den Jutegrund."""
    n, m = 1024, 4
    z = np.random.default_rng(30)
    y, x = np.mgrid[0:n, 0:n]
    zug1, zug2 = rauschen(n, 10, 31, 4), rauschen(n, 10, 40, 4)
    bild = rauschen(n, 48, 32, 4, zellen_y=16)
    quer = ((x * m // n) + (y * m // n)) % 2 == 1
    u = np.where(quer, y, x) + ((zug1 - 0.5) * 90).astype(int)
    v = np.where(quer, x, y) + ((zug2 - 0.5) * 90).astype(int)
    maser = bild[v % n, u % n]
    ton = z.uniform(0.93, 1.05, (m, m))[y * m // n, x * m // n]
    wolke = rauschen(n, 4, 33, 6)
    f = np.ones((n, n, 3), np.float32) * [0.60, 0.59, 0.55] * (0.82 + 0.16 * maser + 0.13 * stufe(0.60, 0.74, maser) - 0.10 * stufe(0.40, 0.26, maser))[..., None]
    f *= (ton * (1 - 0.32 * stufe(0.5, 0.95, wolke)))[..., None]
    weg = stufe(0.88, 0.94, rauschen(n, 7, 34, 6))
    jute = np.array([0.36, 0.28, 0.18]) * (0.6 + 0.7 * rauschen(n, 200, 35, 2))[..., None]
    f = f * (1 - weg[..., None]) + jute * weg[..., None]
    striemen = np.zeros((n, n), np.float32)
    for _ in range(26):                      # kurze Bögen von Absätzen und Stuhlbeinen
        cx, cy, r, w = z.uniform(0.15, 0.85), z.uniform(0.15, 0.85), z.uniform(0.05, 0.4), z.uniform(0, 6.283)
        px, py = x / n - cx + np.cos(w) * r, y / n - cy + np.sin(w) * r
        bogen = np.angle(np.exp(1j * (np.arctan2(py, px) - w)))
        striemen = np.maximum(striemen, stufe(0.0022, 0.0004, np.abs(np.hypot(px, py) - r)) * stufe(z.uniform(0.02, 0.07) / r, 0.0, np.abs(bogen)))
    f *= (1 - 0.55 * striemen)[..., None]
    t = n // m
    stoss = np.minimum(np.minimum(x % t, t - 1 - x % t), np.minimum(y % t, t - 1 - y % t)) + (rauschen(n, 40, 38, 3) - 0.5) * 1.6
    fuge = 1 - stufe(0.2, 2.2, stoss)
    f *= (1 - 0.6 * fuge)[..., None]
    h = 0.6 + 0.012 * maser - 0.2 * weg - 0.35 * fuge + 0.05 * wolke + 0.04 * ton
    rau = 0.32 + 0.3 * stufe(0.35, 0.9, wolke) + 0.4 * weg + 0.15 * fuge
    sichern("linoleum", f, normalen(h, 6.0), 1 - 0.4 * fuge, rau, h)


def lochplatte() -> None:
    """Akustikplatten (2 × 2 je Kachel) mit Löchern, vergilbt, mit Wasserrändern."""
    n = 1024
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    k = n // 2
    kante = np.minimum(np.minimum(x % k, k - x % k), np.minimum(y % k, k - y % k))
    fuge = 1 - stufe(3, 7, kante)
    schritt = k / 24
    lx, ly = (x % schritt) - schritt / 2, (y % schritt) - schritt / 2
    loch = (1 - stufe(3.0, 5.0, np.hypot(lx, ly))) * stufe(14, 16, kante)
    fleck = rauschen(n, 3, 61, 6)
    rand = 0.5 * np.exp(-((fleck - 0.76) / 0.012) ** 2)
    nass = 0.6 * stufe(0.7, 0.86, fleck)
    korn = rauschen(n, 180, 62, 2)
    f = np.array([0.80, 0.77, 0.69]) * (0.88 + 0.2 * rauschen(n, 6, 63))[..., None] * (0.95 + 0.1 * korn)[..., None]
    f = f * (1 - 0.35 * nass[..., None] * np.array([0.3, 0.6, 1.0])) * (1 - 0.45 * rand[..., None] * np.array([0.5, 0.75, 1.0]))
    f = f * (1 - 0.85 * loch[..., None]) * (1 - 0.7 * fuge[..., None])
    h = 0.8 - 0.6 * loch - 0.7 * fuge + 0.05 * korn
    sichern("lochplatte", f, normalen(h, 5.0), 1 - 0.7 * np.maximum(loch, fuge), 0.88 + 0.08 * korn, h)


def schmutz() -> None:
    """Gemeinsames Schmutzbild aller Stoffe (Kachel 1024): Rot große Flecken, Grün Laufspuren (senkrecht), Blau feine
    Spritzer und Kratzer, Alpha Feuchte (Pfützen, nasse Stellen)."""
    n = 1024
    r = rauschen(n, 4, 41, 7, 0.55)
    fahne = rauschen(n, 72, 42, 3, zellen_y=2)
    dicht = rauschen(n, 9, 43, 4, zellen_y=2)
    g = np.clip(stufe(0.42, 0.95, fahne) * (0.35 + 0.9 * stufe(0.35, 0.8, dicht)), 0, 1)
    b = np.zeros((n, n), np.float32)
    nr, d, _ = zellen(n, 2600, 44)
    gross = np.random.default_rng(45).random(2600) ** 5 * 0.011
    b = np.maximum(b, 1 - stufe(gross[nr] * 0.75, gross[nr] + 1e-4, d + (rauschen(n, 90, 46, 3) - 0.5) * 0.004))
    for k, dehn in enumerate((0.05, 9.0, 0.12)):
        _, _, kr = zellen(n, 70, 47 + k, dehn)
        b = np.maximum(b, (1 - stufe(0.0003, 0.0016, kr)) * stufe(0.55, 0.75, rauschen(n, 11, 50 + k, 4)) * 0.8)
    b = np.maximum(b, 0.55 * stufe(0.62, 0.9, rauschen(n, 40, 53, 5, 0.65)))
    a = rauschen(n, 3, 54, 5, 0.42)
    bild = np.stack([r, g, b, a], -1)
    Image.fromarray((np.clip(bild, 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA").save(ZIEL / "schmutz.webp", quality=92, exact=True)
    _import_schreiben(ZIEL / "schmutz.webp", False, True)
    print("schmutz")


def _nur_bild(name: str, f: np.ndarray) -> None:
    datei = ZIEL / f"{name}.webp"
    Image.fromarray((np.clip(f, 0, 1) * 255).astype(np.uint8)).save(datei, quality=88, method=6)
    _import_schreiben(datei, False)


def scheiben() -> None:
    """Was hinter erleuchteten Scheiben zu sehen ist (Leuchtbild in Weltmetern, 3 m je Kachel, Unterkante auf dem Boden der
    Etage): „vorhang“ für Wohnungen, „auslage“ für Läden mit Regalen voller Flaschen, Dosen und Schachteln."""
    n = 1024
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n
    z = np.random.default_rng(71)
    schlier = rauschen(n, 5, 72, 6)
    lauf = rauschen(n, 70, 73, 3, zellen_y=4)
    blind = (0.45 + 0.75 * stufe(0.25, 0.8, schlier)) * (0.8 + 0.3 * lauf)
    falten = 0.5 + 0.5 * np.sin(2 * np.pi * (x * 21 + 0.35 * np.sin(2 * np.pi * x * 5) + 0.05 * rauschen(n, 6, 74, 3)))
    spitze = 0.92 + 0.08 * np.sin(2 * np.pi * x * 128) * np.sin(2 * np.pi * y * 128)
    v = (0.30 + 0.55 * falten ** 1.6) * blind * spitze
    _nur_bild("vorhang", np.stack([v, v * 0.93, v * 0.80], -1))
    # Auslage: vier Bretter, davor Ware als Schattenriss gegen die Lampe dahinter
    bild = np.ones((n, n), np.float32) * (0.5 + 0.35 * np.exp(-(((y % 0.25) - 0.03) / 0.09) ** 2))
    farbe = np.ones((n, n, 3), np.float32)
    px, py = (x * n).astype(int), (y * n).astype(int)
    for brett in range(4):
        unten = int((brett + 1) * n / 4) - 14
        a = 6
        while a < n - 40:
            art = z.integers(0, 4)
            b, hoch = [(z.integers(16, 24), z.integers(90, 125)), (z.integers(30, 44), z.integers(48, 70)),
                       (z.integers(44, 86), z.integers(40, 110)), (z.integers(18, 28), z.integers(60, 85))][art]
            if z.random() < 0.22:
                a += int(z.integers(20, 70))      # Lücke
                continue
            m = (px >= a) & (px < a + b) & (py > unten - hoch) & (py <= unten)
            if art in (0, 3):                      # Flasche: Hals
                hals = unten - hoch * 0.62
                m &= (py > hals) | (np.abs(px - a - b / 2) < b * 0.19)
            rund = 0.35 + 0.65 * np.sqrt(np.clip(1 - ((px - a - b / 2) / (b / 2 + 1)) ** 2, 0, 1)) if art != 2 else np.full((n, n), 0.75)
            ton = np.array([[0.25, 0.42, 0.2], [0.55, 0.2, 0.12], [0.5, 0.4, 0.24], [0.3, 0.18, 0.08], [0.2, 0.28, 0.36]])[z.integers(0, 5)]
            etikett = m & (py > unten - hoch * 0.45) & (py < unten - hoch * 0.12) & (art != 2)
            farbe[m] = ton * 0.6
            farbe[etikett] = [0.62, 0.56, 0.42]
            bild = np.where(m, 0.75 * rund, bild)
            a += int(b + z.integers(2, 12))
        bild = np.where((py > unten) & (py <= unten + 14), 0.10, bild)
    w = bild * blind * 1.05
    f = farbe * w[..., None] * [1.0, 0.95, 0.85]
    _nur_bild("auslage", ndimage.gaussian_filter(f, (1.6, 1.6, 0)))


def kristall() -> None:
    """Glut im Kristall (Leuchtbild, vervielfacht die Leuchtfarbe): Bruchflächen im Innern, trüb und klar im Wechsel, dazu
    helle Adern. Der Stein bleibt an vielen Stellen dunkel, sonst leuchtet er wie ein Leuchtkasten ohne Form."""
    n = 512
    nr, d, rand1 = zellen(n, 26, 201, 0.45)
    ton = np.random.default_rng(202).random(26)[nr]
    nr2, _, rand2 = zellen(n, 90, 203, 0.6)
    ton2 = np.random.default_rng(204).random(90)[nr2]
    trueb, fein = rauschen(n, 4, 205, 6), rauschen(n, 60, 206, 3)
    v = 0.07 + 0.30 * ton ** 2.2 + 0.12 * ton2 ** 2
    v *= 0.35 + 1.3 * stufe(0.25, 0.85, trueb)
    v += 0.55 * (1 - stufe(0.0, 0.016, rand1)) * stufe(0.35, 0.75, rauschen(n, 7, 207, 4))
    v += 0.16 * (1 - stufe(0.0, 0.007, rand2)) * stufe(0.4, 0.7, rauschen(n, 9, 208, 3))
    v = v * (0.9 + 0.2 * fein) + 0.25 * stufe(0.8, 1.0, fein) * trueb
    _nur_bild("kristall", np.stack([v] * 3, -1))


def spuren() -> None:
    """Abziehbilder (Decal) für Wände und Böden, je 512 Bildpunkte mit Alpha: Blut (Lache, Schleifspur, Spritzer mit
    Läufern, Handabdruck), Riss, Ruß, Schimmel, Wasserrand. Dazu „spur_nass_orm“: glänzend (für frisches Blut)."""
    n = 512
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n * 2 - 1
    r = np.hypot(x, y)
    z = np.random.default_rng(90)
    w1, w2, fein = rauschen(n, 5, 91, 6), rauschen(n, 14, 92, 4), rauschen(n, 90, 93, 3)
    rand = stufe(1.0, 0.86, np.maximum(np.abs(x), np.abs(y)))

    def blut(maske: np.ndarray, dick: np.ndarray, name: str) -> None:
        maske = np.clip(maske * rand, 0, 1)
        dick = np.clip(dick, 0, 1)[..., None]
        f = np.array([0.17, 0.013, 0.008]) * (1 - dick) + np.array([0.045, 0.004, 0.0035]) * dick
        f = f * (0.8 + 0.4 * fein[..., None])
        _spur(name, f, maske * (0.72 + 0.28 * dick[..., 0]))

    feld = 0.62 + (w1 - 0.5) * 0.75 + (w2 - 0.5) * 0.18 - r
    tropfen = np.zeros((n, n), np.float32)
    for _ in range(46):
        a, d, g = z.uniform(0, 6.283), z.uniform(0.5, 0.95), z.uniform(0.006, 0.03)
        tropfen = np.maximum(tropfen, stufe(g, g * 0.6, np.hypot(x - np.cos(a) * d, y - np.sin(a) * d)))
    blut(np.maximum(stufe(0.0, 0.03, feld), tropfen), stufe(0.02, 0.35, feld), "spur_lache")

    # Umriss einer Pfütze ohne Farbe (Einrichtung._fleck färbt ihn): Öl, Wasser, Blut; am Rand dünner und heller
    pfuetze = 0.66 + (w1[:, ::-1] - 0.5) * 0.7 + (w2 - 0.5) * 0.12 - r
    dick = stufe(0.0, 0.3, pfuetze)[..., None]
    _spur("fleck", np.ones((n, n, 3)) * (1 - 0.35 * dick), stufe(0.0, 0.05, pfuetze) * rand * (0.72 + 0.28 * dick[..., 0]))

    klein = 0.34 + (w2 - 0.5) * 0.55 + (w1[::-1, ::-1] - 0.5) * 0.4 - np.hypot(x * 1.25, y + 0.2)
    blut(np.maximum(stufe(0.0, 0.03, klein), tropfen[::-1]), stufe(0.02, 0.3, klein), "spur_lache_klein")

    # Schleifspur: oben die Lache, aus der gezogen wurde, dann ein Band aus Streifen, das nach unten dünner wird und abreißt
    weg = np.clip((y + 0.62) / 1.5, 0, 1)
    mitte = 0.16 * np.sin(weg * 4.2) - 0.05
    streif = rauschen(n, 44, 94, 4, zellen_y=3)[np.arange(n)[:, None], ((x - mitte) * 0.5 + 0.5).clip(0, 0.999).__mul__(n).astype(int)]
    quer = np.abs(x - mitte) / (0.27 - 0.1 * weg + (w2 - 0.5) * 0.12 + (w1 - 0.5) * 0.16)
    band = stufe(1.0, 0.55, quer) * stufe(0.22 + 0.5 * weg, 0.5 + 0.5 * weg, streif) * stufe(-0.72, -0.6, y) * stufe(0.86, 0.45, y)
    ansatz = 0.24 + (w2 - 0.5) * 0.45 + (w1 - 0.5) * 0.35 - np.hypot(x - mitte, (y + 0.6) * 1.2)
    blut(np.maximum(np.maximum(band * (0.95 - 0.45 * weg), stufe(0.0, 0.04, ansatz)), tropfen * 0.5 * stufe(0.75, 0.6, r)),
         np.maximum(stufe(0.02, 0.25, ansatz), 0.55 * band * (1 - weg)), "spur_schleif")

    kern = stufe(0.0, 0.05, 0.30 + (w2 - 0.5) * 0.5 + (w1 - 0.5) * 0.3 - np.hypot(x, (y + 0.35) * 1.15))
    spritz = np.zeros((n, n), np.float32)
    for _ in range(130):
        a, d = z.uniform(0, 6.283), 0.25 + abs(z.normal(0, 0.28))
        g = z.uniform(0.005, 0.026) * (1.15 - min(d, 0.9))
        u = (x - np.cos(a) * d) * np.cos(a) + (y + 0.35 - np.sin(a) * d) * np.sin(a)
        v = -(x - np.cos(a) * d) * np.sin(a) + (y + 0.35 - np.sin(a) * d) * np.cos(a)
        spritz = np.maximum(spritz, stufe(g, g * 0.6, np.hypot(u / z.uniform(1.0, 4.0), v)))
    laeufer = np.zeros((n, n), np.float32)
    for _ in range(11):
        lx, lang, b = z.uniform(-0.26, 0.26), z.uniform(0.25, 1.15), z.uniform(0.008, 0.018)
        dy = np.clip((y + 0.35) / lang, 0, 1)
        an = (y > -0.35) & (y < -0.35 + lang)
        laeufer = np.maximum(laeufer, stufe(b, b * 0.5, np.abs(x - lx - 0.012 * np.sin(y * 9 + lx * 20)) * (1.25 - 0.5 * dy)) * an)
    blut(np.maximum(np.maximum(kern, spritz), laeufer * 0.92), np.maximum(kern * 0.8, laeufer * 0.5), "spur_spritzer")

    hand = np.zeros((n, n), np.float32)
    def oval(cx, cy, a, b, w):
        u, v = (x - cx) * np.cos(w) + (y - cy) * np.sin(w), -(x - cx) * np.sin(w) + (y - cy) * np.cos(w)
        return stufe(1.0, 0.8, np.hypot(u / a, v / b))
    hand = np.maximum(hand, oval(0.0, -0.05, 0.25, 0.28, 0))
    for fx, fy, l, w in ((-0.23, -0.42, 0.2, -0.22), (-0.08, -0.5, 0.23, -0.06), (0.08, -0.49, 0.22, 0.08), (0.22, -0.4, 0.18, 0.25), (0.36, -0.08, 0.17, 0.95)):
        hand = np.maximum(hand, oval(fx, fy, 0.062, l, w))
    zug = np.maximum.accumulate(hand, axis=0) * stufe(0.95, -0.1, y) * stufe(0.35, 0.7, streif)
    m = np.maximum(hand * stufe(0.22, 0.5, w2 * 0.6 + fein * 0.5), zug * 0.75)
    blut(m, 0.35 * hand, "spur_hand")

    riss = np.zeros((n, n), np.float32)
    aeste = [(0.0, -0.95, 1.57, 0.012, 330)]
    while aeste:
        ax, ay, a, b, rest = aeste.pop()
        ziel = a
        for _ in range(rest):
            a += z.normal(0, 0.16) - 0.05 * (a - ziel)
            ax, ay = ax + np.cos(a) * 0.006, ay + np.sin(a) * 0.006
            if max(abs(ax), abs(ay)) > 0.97:
                break
            riss = np.maximum(riss, stufe(b, b * 0.35, np.hypot(x - ax, y - ay)))
            if z.random() < 0.022 and b > 0.004:
                aeste.append((ax, ay, a + z.choice([-0.9, 0.9]), b * 0.62, int(rest * 0.45)))
    hof = ndimage.gaussian_filter(riss, 5) * 0.9
    _spur("spur_riss", np.ones((n, n, 3)) * [0.035, 0.03, 0.026], np.clip(np.maximum(riss * 0.95, hof * 0.55), 0, 1) * rand)

    russ = np.exp(-((x / (0.28 + 0.3 * stufe(0.9, -0.9, y))) ** 2)) * stufe(-1.0, -0.2, y) * stufe(1.0, 0.45, y)
    _spur("spur_russ", np.ones((n, n, 3)) * [0.012, 0.011, 0.01], np.clip(russ * (0.55 + 0.8 * w1) * 0.95, 0, 1) * rand)

    flecken = rauschen(n, 40, 95, 3) * 0.55 + w1 * 0.75 - r * 0.42
    pilz = stufe(0.46, 0.56, flecken) * stufe(1.0, 0.6, r)
    _spur("spur_schimmel", np.array([0.045, 0.055, 0.035]) * (0.6 + 0.8 * fein[..., None]), pilz * 0.85)

    ab = 0.72 + (w1 - 0.5) * 0.7 + (w2 - 0.5) * 0.12 - r
    ring = np.exp(-(ab / 0.022) ** 2) * 0.75 + np.exp(-((ab - 0.13) / 0.02) ** 2) * 0.4 + stufe(0.0, 0.3, ab) * 0.28
    _spur("spur_wasser", np.ones((n, n, 3)) * [0.16, 0.09, 0.035], np.clip(ring, 0, 1) * rand)
    orm = np.ones((8, 8, 3)) * [1.0, 0.16, 0.0]
    Image.fromarray((orm * 255).astype(np.uint8)).save(ZIEL / "spur_nass_orm.png")


def _spur(name: str, f: np.ndarray, alpha: np.ndarray) -> None:
    """Abziehbild: Farbe (linear) in sRGB, Alpha."""
    srgb = np.where(f <= 0.0031308, f * 12.92, 1.055 * np.power(np.maximum(f, 1e-6), 1 / 2.4) - 0.055)
    bild = np.concatenate([np.clip(srgb, 0, 1), np.clip(alpha, 0, 1)[..., None]], -1)
    datei = ZIEL / f"{name}.webp"
    Image.fromarray((bild * 255).astype(np.uint8), "RGBA").save(datei, quality=90, method=6)
    _import_schreiben(datei, False)


EIGENE = {"kristall": kristall, "spuren": spuren, "scheiben": scheiben, "fliesen": fliesen, "terrazzo": terrazzo, "linoleum": linoleum, "lochplatte": lochplatte, "schmutz": schmutz}

# --- Ausgabe -----------------------------------------------------------------------------------------------------------


def sichern(name: str, farbe, normal, ao, rau, drei) -> None:
    ZIEL.mkdir(parents=True, exist_ok=True)
    arh = np.stack([ao, rau, drei], -1)
    for teil, bild, guete in (("farbe", farbe, 88), ("normal", normal, 93), ("arh", arh, 86)):
        datei = ZIEL / f"{name}_{teil}.webp"
        Image.fromarray((np.clip(bild, 0, 1) * 255 + 0.5).astype(np.uint8), "RGB").save(datei, quality=guete, method=5)
        _import_schreiben(datei, teil == "normal")
    print(name, " ".join(f"{(ZIEL / f'{name}_{t}.webp').stat().st_size // 1024} KB" for t in ("farbe", "normal", "arh")))


def _import_schreiben(datei: Path, normal: bool, verlustfrei: bool = False) -> None:
    """Import-Vorgaben für Godot (einmal; Godot ergänzt den Rest): VRAM-Format mit Mipmaps, Normalen als zwei Kanäle.
    verlustfrei: Bilder, deren Werte der Shader an einer Grenze abschneidet (sonst zeichnet die Kompression 4er-Blöcke)."""
    ziel = datei.with_name(datei.name + ".import")
    if ziel.exists():
        return
    ziel.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                    f'source_file="res://assets/werkstoffe/{datei.name}"\n\n[params]\n\n'
                    f"compress/mode={0 if verlustfrei else 2}\ncompress/high_quality=false\ncompress/normal_map={1 if normal else 2}\n"
                    "mipmaps/generate=true\nroughness/mode=1\ndetect_3d/compress_to=0\n")


def mittel() -> None:
    """Mittlere Farbe je Werkstoff (linear): Stoffe tönt damit auf den gewünschten Grundton."""
    for datei in sorted(ZIEL.glob("*_farbe.webp")):
        a = np.asarray(Image.open(datei).convert("RGB").resize((256, 256), Image.BOX)).astype(np.float32) / 255.0
        lin = np.where(a <= 0.04045, a / 12.92, ((a + 0.055) / 1.055) ** 2.4).reshape(-1, 3).mean(0)
        print(f'\t"{datei.name[:-11]}": Vector3({lin[0]:.3f}, {lin[1]:.3f}, {lin[2]:.3f}),')


if __name__ == "__main__":
    wahl = [a for a in sys.argv[1:] if not a.startswith("-")]
    if "--mittel" not in sys.argv:
        ZIEL.mkdir(parents=True, exist_ok=True)
        namen = wahl or [*SCANS, *EIGENE]
        with ThreadPoolExecutor(3) as faeden:
            list(faeden.map(scan, [x for x in namen if x in SCANS]))
        for x in namen:
            if x in EIGENE:
                EIGENE[x]()
    mittel()
