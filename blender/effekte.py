#!/usr/bin/env python3
"""Bilder für die Effekte der Waffen: der „Befall“ der sechs Resonanzen, Mündungsfeuer, Flocken, Brandspuren, Rauschen.

    python3 blender/effekte.py                       alles (spiel/assets/effekte/*.webp)
    python3 blender/effekte.py befall flocken        nur diese (auch einzeln: befall:zeitriss)

Alles ist gerechnet, ohne fremde Vorlagen. Befall = was eine Resonanz über Waffe und Zombie wachsen lässt
(magie/befall.gdshader, magie/verwandlung.gdshader), nahtlose Kacheln, je Resonanz zwei Bilder:
  befall_<art>_form   Rot/Grün Relief (Normale x/y), Blau Höhe, Alpha Reihenfolge (0 wächst zuerst, 1 zuletzt)
  befall_<art>_glut   Rot Glut (Adern, Risse), Grün Rauheit, Blau Lauf (Weg längs der Ader, für wandernde Pulse)
Rauch, Feuer und Schleier rechnet blender/effekte_wolken.py, die Netze (Kristalle, Scherben) blender/effekte_netze.py.
Danach in Godot importieren; die .import-Dateien stehen im Repo. Braucht numpy, scipy und pillow.
"""

from __future__ import annotations

import os
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import fft, ndimage, sparse
from scipy.sparse import csgraph
from scipy.spatial import cKDTree

ZIEL = Path(os.environ.get("EFFEKTE_ZIEL") or Path(__file__).resolve().parent.parent / "spiel" / "assets" / "effekte")
N = 1024


# --- Bausteine -------------------------------------------------------------------------------------------------

def rauschen(n, wellen, saat, exponent=1.8, hoch=0.5):
    """Nahtloses fraktales Rauschen, wellen = größte Wellen je Kachel; 0…1 (gleich verteilt um 0,5)."""
    z = np.random.default_rng(saat)
    f = fft.rfft2(z.standard_normal((n, n)))
    k = np.hypot(fft.fftfreq(n)[:, None], fft.rfftfreq(n)[None]) * n
    f *= np.where(k > 0, 1 / np.maximum(k, wellen) ** exponent, 0) * (k >= wellen * 0.4) * (k < n * hoch)
    r = fft.irfft2(f, (n, n))
    return np.clip(0.5 + (r - r.mean()) / r.std() * 0.19, 0, 1)


def glatt(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def weich(a, s):
    return ndimage.gaussian_filter(a, s, mode="wrap")


def zellen(n, anzahl, saat, verzug=None, strecken=1.0):
    """Nahtloses Voronoi: Abstand zur Zellgrenze (in Bildpunkten), Nummer der Zelle, Vektor zum Zellkern."""
    z = np.random.default_rng(saat)
    seite = int(np.ceil(np.sqrt(anzahl)))
    gx, gy = np.meshgrid(np.arange(seite), np.arange(seite))
    p = (np.stack([gx.ravel(), gy.ravel()], 1) + z.uniform(0.05, 0.95, (seite * seite, 2))) / seite * n
    m = len(p)
    alle = np.concatenate([p + np.array([i, j]) * n for i in (-1, 0, 1) for j in (-1, 0, 1)])
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if verzug is not None:
        x, y = x + verzug[0], y + verzug[1]
    o = np.stack([x.ravel(), y.ravel() * strecken], 1)
    baum = cKDTree(alle * [1, strecken])
    d, i = baum.query(o, k=4, workers=4)
    a = alle * [1, strecken]
    # Abstand zur Mittelsenkrechten zwischen dem nächsten und den folgenden Kernen
    rand = np.full(len(o), 1e9)
    for k in (1, 2, 3):
        v = a[i[:, k]] - a[i[:, 0]]
        l = np.maximum(np.linalg.norm(v, axis=1), 1e-6)
        rand = np.minimum(rand, ((a[i[:, k]] + a[i[:, 0]]) / 2 - o)[:, 0] * v[:, 0] / l + ((a[i[:, k]] + a[i[:, 0]]) / 2 - o)[:, 1] * v[:, 1] / l)
    kern = o - a[i[:, 0]]
    return rand.reshape(n, n), (i[:, 0] % m).reshape(n, n), kern.reshape(n, n, 2), m


def aeste(n, quellen, saat, rauh=2.2, wellen=6, nahtlos=True, maske=None):
    """Verästelung wie Blitze, Adern und Flüsse: kürzeste Wege von den Quellen durch zufälliges Gelände.
    Gibt Last (wie viele Punkte an einem Ast hängen) und Weg (Abstand zur Quelle, 0…1) zurück."""
    z = np.random.default_rng(saat)
    gelaende = np.exp((rauschen(n, wellen, saat + 1, 1.2) - 0.5) * 6 * rauh * 0.5 + z.standard_normal((n, n)) * rauh * 0.35)
    if maske is not None:
        gelaende = gelaende * maske
    nr = np.arange(n * n).reshape(n, n)
    von, nach, wert = [], [], []
    for dy, dx in ((0, 1), (1, 0), (1, 1), (1, -1)):
        a = nr
        b = np.roll(nr, (-dy, -dx), (0, 1))
        w = (gelaende + np.roll(gelaende, (-dy, -dx), (0, 1))) * 0.5 * np.hypot(dy, dx)
        if not nahtlos:
            gut = np.ones((n, n), bool)
            if dy:
                gut[-1] = False
            if dx == 1:
                gut[:, -1] = False
            if dx == -1:
                gut[:, 0] = False
            a, b, w = a[gut], b[gut], w[gut]
        von.append(a.ravel()), nach.append(b.ravel()), wert.append(w.ravel())
    g = sparse.csr_matrix((np.concatenate(wert), (np.concatenate(von), np.concatenate(nach))), (n * n, n * n))
    if isinstance(quellen, int):
        quellen = z.integers(0, n * n, quellen)
    d, vor, _ = csgraph.dijkstra(g, directed=False, indices=quellen, return_predecessors=True, min_only=True)
    folge = np.argsort(-d)
    last = np.ones(n * n)
    # von außen nach innen aufsummieren (in Scheiben gleicher Tiefe wäre schneller, so ist es einfach und genau)
    vor_l, last_l = vor.tolist(), last.tolist()
    for i in folge.tolist():
        v = vor_l[i]
        if v >= 0:
            last_l[v] += last_l[i]
    return np.array(last_l).reshape(n, n), (d / d.max()).reshape(n, n)


def relief(hoehe, staerke):
    """Normale (x, y) aus der Höhe, OpenGL (y nach oben)."""
    gx = (np.roll(hoehe, -1, 1) - np.roll(hoehe, 1, 1)) * 0.5 * staerke
    gy = (np.roll(hoehe, -1, 0) - np.roll(hoehe, 1, 0)) * 0.5 * staerke
    l = np.sqrt(gx * gx + gy * gy + 1)
    return -gx / l * 0.5 + 0.5, gy / l * 0.5 + 0.5


def gleich(a):
    """Verteilt die Werte gleichmäßig auf 0…1 (Reihenfolge des Wachsens: Stufe = Anteil der Fläche)."""
    r = np.empty(a.size)
    r[np.argsort(a, axis=None)] = np.linspace(0, 1, a.size)
    return r.reshape(a.shape)


def speichern(name, *kanaele, guete=90):
    ZIEL.mkdir(parents=True, exist_ok=True)
    feld = (np.clip(np.stack(np.broadcast_arrays(*kanaele), -1), 0, 1) * 255 + 0.5).astype(np.uint8)
    b = Image.fromarray(feld)
    b.save(ZIEL / f"{name}.webp", quality=guete, method=6, exact=True, alpha_quality=96)
    import_schreiben(ZIEL / f"{name}.webp")
    print("→", name, b.size, (ZIEL / f"{name}.webp").stat().st_size // 1024, "kB", flush=True)


def import_schreiben(datei, verlustfrei=False):
    """Import-Vorgaben für Godot (einmal; Godot ergänzt den Rest): BC7 mit Mipmaps, weil jeder Farbkanal eigene Daten trägt."""
    ziel = datei.with_name(datei.name + ".import")
    if not ziel.exists():
        ziel.write_text('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\n'
                        f'source_file="res://assets/effekte/{datei.name}"\n\n[params]\n\n'
                        f"compress/mode={0 if verlustfrei else 2}\ncompress/high_quality=true\ncompress/normal_map=2\n"
                        "mipmaps/generate=true\nroughness/mode=1\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n")


def befall_speichern(art, hoehe, reihenfolge, glut, rauheit, lauf, staerke):
    nx, ny = relief(hoehe, staerke)
    speichern(f"befall_{art}_form", nx, ny, hoehe, reihenfolge)
    speichern(f"befall_{art}_glut", glut, rauheit, lauf)


# --- Befall -----------------------------------------------------------------------------------------------------

def befall_singularitaet():
    """Zersprungenes schwarzes Glas: Platten kippen gegeneinander, in den Spalten steht das Nichts und leuchtet."""
    verzug = [(rauschen(N, 5, 1 + i) - 0.5) * 90 + (rauschen(N, 30, 3 + i) - 0.5) * 16 for i in range(2)]
    gross, nr, kern, m = zellen(N, 46, 5, verzug)
    klein, nr2, kern2, m2 = zellen(N, 420, 6, [v * 1.4 for v in verzug])
    z = np.random.default_rng(7)
    kipp = z.uniform(-1, 1, (m, 2))
    kipp2 = z.uniform(-1, 1, (m2, 2))
    offen = rauschen(N, 3, 8)
    breite = 1.2 + 7.5 * glatt(0.42, 0.75, offen)
    riss = 1 - glatt(breite * 0.45, breite, gross)
    fein = (1 - glatt(0.4, 2.2, klein)) * glatt(0.4, 0.62, rauschen(N, 5, 9))
    platte = 0.62 + (kern[..., 0] * kipp[nr, 0] + kern[..., 1] * kipp[nr, 1]) / N * 1.6 + (kern2[..., 0] * kipp2[nr2, 0] + kern2[..., 1] * kipp2[nr2, 1]) / N * 1.8
    platte += 0.10 * np.exp(-gross / 9.0)          # Kanten wölben sich auf
    platte += (rauschen(N, 40, 10) - 0.5) * 0.05
    hoehe = np.clip(platte - riss * 0.6 - fein * 0.14, 0, 1)
    ordnung = gleich(rauschen(N, 4, 11) * 0.55 + z.uniform(0, 0.35, m)[nr] + 0.2 * np.minimum(gross / 40, 1))
    glut = np.clip(riss * 1.0 + fein * 0.55 + 0.22 * np.exp(-gross / 14.0) * glatt(0.45, 0.7, offen), 0, 1)
    befall_speichern("singularitaet", hoehe, ordnung, glut, 0.18 + 0.35 * rauschen(N, 24, 12) + 0.4 * fein, rauschen(N, 3, 13), 60)


def befall_ueberspannung():
    """Lichtenberg-Figuren: Der Strom hat sich in den Stahl gebrannt, die Äste glühen, daneben ist er blau angelaufen."""
    last, weg = aeste(N, 5, 21, 2.6, 7)
    ast = np.log(last) / np.log(last.max())
    dick = ndimage.maximum_filter(np.where(ast > 0.36, ast, 0), 3, mode="wrap")
    stamm = ndimage.maximum_filter(np.where(ast > 0.55, ast, 0), 7, mode="wrap")
    glut = np.clip(weich(np.clip((dick - 0.3) * 1.9, 0, 1), 0.8) * 0.75 + weich(np.clip((stamm - 0.42) * 2.2, 0, 1), 1.6) * 0.9, 0, 1)
    hof = weich(np.clip((ast - 0.3) * 2, 0, 1), 7)
    hoehe = np.clip(0.6 + 0.1 * rauschen(N, 30, 22) - glut * 0.32 + (hof / hof.max()) * 0.18, 0, 1)
    ordnung = gleich(weg + (rauschen(N, 6, 23) - 0.5) * 0.18)
    befall_speichern("ueberspannung", hoehe, ordnung, glut, 0.3 + 0.4 * rauschen(N, 16, 24), weg * 6 % 1.0, 26)


def befall_echo():
    """Chladnische Klangfiguren: Asche wandert auf dem schwingenden Metall in die Knotenlinien und bleibt dort liegen."""
    y, x = np.mgrid[0:N, 0:N] / N * 2 * np.pi
    verzug = [(rauschen(N, 2, 31 + i, 2.4) - 0.5) * 1.5 for i in range(2)]
    x, y = x + verzug[0], y + verzug[1]
    f = lambda a, b: np.cos(a * x) * np.cos(b * y) - np.cos(b * x) * np.cos(a * y)
    w = rauschen(N, 2, 33, 2.4)
    feld = f(3, 8) * w + f(5, 9) * (1 - w) + 0.55 * f(11, 4) * glatt(0.35, 0.7, rauschen(N, 2, 34, 2.4))
    g = np.hypot(np.roll(feld, -1, 1) - np.roll(feld, 1, 1), np.roll(feld, -1, 0) - np.roll(feld, 1, 0)) * N / 12 + 0.55
    linie = np.exp(-((np.abs(feld) / g) / 0.052) ** 2)
    korn = np.random.default_rng(35).uniform(0, 1, (N, N))
    korn = weich(korn, 0.7)
    korn = (korn - korn.min()) / (korn.max() - korn.min())
    staub = np.clip(linie * 1.15 + (rauschen(N, 9, 36) - 0.62) * 0.8, 0, 1)
    haufen = glatt(0.28, 0.75, staub * (0.55 + 0.9 * korn))
    hoehe = np.clip(0.35 + haufen * 0.3 + weich(linie, 5) * 0.25 + (korn - 0.5) * 0.18 * haufen, 0, 1)
    ordnung = gleich(1 - weich(linie, 9) * 0.65 - rauschen(N, 4, 37) * 0.6 + korn * 0.06)
    befall_speichern("echo", hoehe, ordnung, haufen, 0.75 + 0.25 * korn, np.clip(feld * 0.25 + 0.5, 0, 1), 34)


def befall_kristallsaat():
    """Kristallrasen: dicht an dicht stehende Spitzen mit Facetten, zwischen ihnen leuchtet es aus der Tiefe."""
    hoehe = np.zeros((N, N))
    ordnung = np.zeros((N, N))
    glut = np.zeros((N, N))
    z = np.random.default_rng(41)
    y, x = np.mgrid[0:N, 0:N].astype(float)
    gelaende = rauschen(N, 4, 42)
    kerne = z.uniform(0, N, (1500, 2))
    dichte = gelaende[kerne[:, 1].astype(int), kerne[:, 0].astype(int)]
    kerne = kerne[dichte > z.uniform(0.32, 0.66, len(kerne))]
    for px, py in kerne:
        g = gelaende[int(py), int(px)]
        r = z.uniform(9, 26) * (0.45 + 1.25 * g)
        ecken = z.integers(5, 7)
        dreh = z.uniform(0, np.pi)
        neig = z.uniform(-0.55, 0.55, 2)          # Spitze sitzt schief über dem Fuß
        lang = z.uniform(1.0, 1.7)
        dx = (x - px + N / 2) % N - N / 2
        dy = (y - py + N / 2) % N - N / 2
        nah = (np.abs(dx) < r * 2.4) & (np.abs(dy) < r * 2.4)
        a, b = dx[nah], dy[nah]
        a, b = (a * np.cos(dreh) + b * np.sin(dreh)) / lang, -a * np.sin(dreh) + b * np.cos(dreh)
        h = np.full(a.shape, 1e9)
        for k in range(ecken):
            wi = 2 * np.pi * k / ecken + z.uniform(-0.12, 0.12)
            steil = 1.0 + 0.55 * (np.cos(wi) * neig[0] + np.sin(wi) * neig[1])
            h = np.minimum(h, (r - (a * np.cos(wi) + b * np.sin(wi))) * steil)
        h = np.minimum(h, r * z.uniform(0.62, 0.95)) / 34.0 * (0.8 + 0.4 * g)
        alt = hoehe[nah]
        oben = h > alt
        nr = z.uniform(0, 1)
        wert = ordnung[nah]
        wert[oben] = nr * 0.45 + (1 - g) * 0.55
        ordnung[nah] = wert
        hoehe[nah] = np.maximum(alt, h)
    hoehe = hoehe / hoehe.max()
    grund = hoehe < 0.02
    tal = np.exp(-hoehe * 9.0)
    kante = np.abs(ndimage.gaussian_laplace(hoehe, 1.2, mode="wrap"))
    glut = np.clip(tal * 0.8 * (weich(hoehe, 12) > 0.05) + kante * 2.2 + 0.12, 0, 1)
    ordnung = np.where(grund, 1.0, ordnung)
    ordnung = gleich(ordnung + rauschen(N, 20, 44) * 0.02)
    befall_speichern("kristallsaat", hoehe, ordnung, glut, np.where(grund, 0.8, 0.1) + 0.12 * rauschen(N, 30, 45), rauschen(N, 4, 46), 75)


def befall_seelenfaden():
    """Rohes Fleisch: dicke Adern verzweigen sich zu Kapillaren, dazwischen Sehnen und feuchte Falten."""
    last, weg = aeste(N, 4, 51, 1.5, 5)
    ast = np.log(last) / np.log(last.max())
    hoehe = np.zeros((N, N))
    for grenze, radius in ((0.72, 15), (0.62, 10.5), (0.52, 7), (0.43, 4.2), (0.36, 2.4)):
        d = ndimage.distance_transform_edt(np.tile(ast < grenze, (3, 3)))[N:2 * N, N:2 * N]
        hoehe = np.maximum(hoehe, np.sqrt(np.clip(1 - (d / radius) ** 2, 0, 1)) * radius / 15)
    hoehe = weich(hoehe, 1.3)
    ader = np.clip(hoehe * 1.6, 0, 1)
    falten = 1 - np.abs(rauschen(N, 9, 52, 1.5) - 0.5) * 5
    sehnen = 1 - np.abs(rauschen(N, 26, 53, 1.4) - 0.5) * 5
    gewebe = np.clip(falten, 0, 1) * 0.5 + np.clip(sehnen, 0, 1) * 0.32
    h = np.clip(0.18 + gewebe * 0.24 + hoehe * 0.62, 0, 1)
    ordnung = gleich(weg * 1.0 - ader * 0.32 + (rauschen(N, 6, 54) - 0.5) * 0.3)
    befall_speichern("seelenfaden", h, ordnung, ader, np.clip(0.42 - ader * 0.2 + 0.25 * rauschen(N, 20, 55), 0, 1), weg * 5 % 1.0, 46)


def befall_zeitriss():
    """Uhrwerk: guillochierter Goldgrund wie auf alten Taschenuhren, darin Zifferblätter und ineinandergreifende Räder."""
    y, x = np.mgrid[0:N, 0:N].astype(float)
    s = 1.5
    # Grund: Guilloche aus zwei gegenläufigen Wellenscharen
    w1 = np.sin((y + 9 * np.sin(x / N * 2 * np.pi * 16)) / N * 2 * np.pi * 64)
    w2 = np.sin((y - 9 * np.sin(x / N * 2 * np.pi * 16)) / N * 2 * np.pi * 64)
    hoehe = 0.42 + 0.05 * np.maximum(w1, w2)
    gold = 0.25 + 0.2 * (np.maximum(w1, w2) > 0.55)
    ordnung = 0.55 + 0.4 * rauschen(N, 4, 61)
    lauf = np.zeros((N, N))
    raeder = [(300, 330, 250, 60), (770, 240, 168, 40), (705, 690, 262, 64), (215, 790, 176, 42), (470, 985, 96, 24), (985, 480, 92, 22), (520, 520, 62, 16), (20, 560, 88, 22)]
    z = np.random.default_rng(62)
    for i, (cx, cy, r, zaehne) in enumerate(raeder):
        dx = (x - cx + N / 2) % N - N / 2
        dy = (y - cy + N / 2) % N - N / 2
        rr = np.hypot(dx, dy)
        wi = np.arctan2(dy, dx) + z.uniform(0, 6)
        zahn = r * (0.93 + 0.07 * np.clip(np.sin(wi * zaehne) * 3, -1, 1) * 0.9)
        in_rad = glatt(s, -s, rr - zahn)
        kranz = in_rad * glatt(-s, s, rr - r * 0.78)
        nabe = glatt(s, -s, rr - r * 0.2)
        speichen = 3 + i % 3
        speiche = glatt(s, -s, np.abs(np.sin(wi * speichen / 2)) * rr - r * 0.05) * glatt(s, -s, rr - r * 0.8)
        # Zifferblatt im Inneren der großen Räder: Minutenstriche und Doppelring
        strich = np.zeros_like(rr)
        if r > 150:
            m = np.abs((wi / (2 * np.pi) * 60 + 0.5) % 1 - 0.5) / 60 * 2 * np.pi * rr
            fuenf = np.abs((wi / (2 * np.pi) * 12 + 0.5) % 1 - 0.5) / 12 * 2 * np.pi * rr
            band = glatt(-s, s, rr - r * 0.62) * glatt(s, -s, rr - r * 0.72)
            strich = np.maximum(glatt(2.2, 0.6, m) * band * glatt(-s, s, rr - r * 0.66), glatt(5.0, 2.5, fuenf) * band)
        gross = np.clip(np.maximum(np.maximum(kranz, nabe), speiche), 0, 1)
        rosette = 0.5 + 0.5 * np.sin(rr / 5.2 + 2.2 * np.sin(wi * 24))
        innen = in_rad * (1 - gross)
        hoehe = hoehe * (1 - in_rad) + in_rad * (0.2 + 0.05 * rosette)
        hoehe = hoehe * (1 - gross) + gross * (0.72 + 0.03 * np.sin(rr / 2.6))
        hoehe = np.maximum(hoehe, strich * 0.6)
        gold = gold * (1 - in_rad) + in_rad * (0.16 + 0.16 * (rosette > 0.75))
        gold = np.maximum(gold * (1 - gross) + gross * 0.95, strich)
        fuge = np.exp(-((rr - zahn) / 3.0) ** 2) * 0.35
        hoehe -= fuge
        ordnung = np.where(in_rad > 0.5, 0.08 * i + 0.05 * rr / r, ordnung)
        lauf = np.where(in_rad > 0.5, (wi / (2 * np.pi)) % 1.0, lauf)
    patina = rauschen(N, 10, 63)
    hoehe = np.clip(weich(hoehe, 0.7) + (patina - 0.5) * 0.04, 0, 1)
    befall_speichern("zeitriss", hoehe, gleich(ordnung + rauschen(N, 12, 64) * 0.05), np.clip(gold, 0, 1), 0.16 + 0.5 * glatt(0.45, 0.75, patina) + 0.1 * rauschen(N, 60, 65), lauf, 40)


# --- Rauschen, Flocken, Mündung, Brandspuren ----------------------------------------------------------------------

def bild_rauschen():
    """Gemeinsames Rauschen der Shader: Rot weich, Grün Adern (gefaltet), Blau Zellen, Alpha fein."""
    n = 512
    grat = 1 - np.abs(rauschen(n, 6, 72, 1.5) - 0.5) * 4
    rand, _, kern, _ = zellen(n, 90, 73)
    d = np.hypot(kern[..., 0], kern[..., 1])
    speichern("rauschen", gleich(rauschen(n, 4, 71)), np.clip(grat, 0, 1) ** 1.6, 1 - np.clip(d / d.max() * 1.3, 0, 1), gleich(rauschen(n, 40, 74, 0.8)), guete=96)


def bild_flocken():
    """4 × 4 Flocken (Asche, Blattgold, Rost, Haut): Rot/Grün Relief, Blau Dicke, Alpha Form."""
    n = 256
    teile = []
    for i in range(16):
        z = np.random.default_rng(100 + i)
        y, x = (np.mgrid[0:n, 0:n] - n / 2 + 0.5) / (n / 2)
        a = z.uniform(0, 6.28)
        x, y = x * np.cos(a) + y * np.sin(a), (-x * np.sin(a) + y * np.cos(a)) * z.uniform(1.15, 1.9)
        wi = np.arctan2(y, x)
        r = np.hypot(x, y)
        form = 0.62 + sum(z.uniform(-1, 1) * 0.16 / k ** 0.8 * np.cos(k * wi + z.uniform(0, 6)) for k in range(2, 9))
        zack = (rauschen(n, 7, 200 + i, 2.0) - 0.5) * 0.75
        rand = form + zack - r
        alpha = glatt(-0.012, 0.02, rand)
        loch = rauschen(n, 6, 300 + i, 2.1)
        alpha = alpha * glatt(0.27, 0.31, loch + glatt(0.05, 0.4, rand) * 0.12)
        hoehe = 0.42 * rauschen(n, 4, 400 + i, 2.8) + 0.035 * rauschen(n, 20, 500 + i, 2.0) + 0.2 * (x * z.uniform(-1, 1) + y * z.uniform(-1, 1)) ** 2
        nx, ny = relief(hoehe, 90)
        teile.append(np.stack([nx, ny, 0.4 + 0.6 * glatt(0, 0.25, rand) * (0.5 + 0.5 * loch), alpha], -1))
    b = np.concatenate([np.concatenate(teile[k:k + 4], 1) for k in range(0, 16, 4)], 0)
    speichern("flocken", *[b[..., k] for k in range(4)], guete=92)


def bild_muendung():
    """Mündungsfeuer, 4 × 4: Reihe 1 und 2 von der Seite (Lauf links, Feuer nach rechts), Reihe 3 und 4 von vorn.
    Rot Hitze (Kern weiß, Rand rot), Grün dünnes Gas, Blau Funkenbahnen."""
    n = 256
    teile = []
    for i in range(16):
        z = np.random.default_rng(600 + i)
        y, x = (np.mgrid[0:n, 0:n] + 0.5) / n
        seite = i < 8
        w1 = rauschen(n, 5, 700 + i, 2.0) - 0.5
        w2 = rauschen(n, 5, 800 + i, 2.0) - 0.5
        f1 = rauschen(n, 7, 900 + i, 2.1) - 0.5
        if seite:
            u = x * 1.06 - 0.03 + w1 * 0.12
            v = (y - 0.5) * 2 + w2 * 0.35 * np.clip(x * 1.6, 0, 1)
            laenge = z.uniform(0.62, 0.86)
            t = np.clip(u / laenge, 0, 1.4)
            bauch = 0.05 + 0.62 * np.sqrt(np.clip(t, 0, 1)) * (1 - np.clip(t, 0, 1)) ** 0.62
            kern = 1 - np.abs(v) / np.maximum(bauch, 1e-3)
            feuer = np.clip(kern * 1.15 + f1 * 2.1 * np.clip(0.35 + u * 1.6, 0, 1), -1, 1) * glatt(0.0, 0.03, u) * (1 - glatt(0.75, 1.12, t))
            hitze = np.clip(feuer, 0, 1) ** 0.8 * (1.18 - 0.72 * t)
            innen = np.exp(-(v / 0.09) ** 2) * np.exp(-u * 5.2) * glatt(0.0, 0.02, u)
            hitze = np.clip(hitze + innen * 1.2, 0, 1)
            # Seitenstrahlen aus der Mündungsbremse
            for k in range(z.integers(1, 4)):
                a = z.uniform(0.5, 1.25) * z.choice([-1, 1])
                dx, dy = x - 0.03, y - 0.5
                l = dx * np.cos(a) + dy * np.sin(a)
                q = -dx * np.sin(a) + dy * np.cos(a) + w1 * 0.05
                hitze = np.maximum(hitze, np.clip(1 - np.abs(q) / (0.012 + 0.13 * l), 0, 1) * glatt(z.uniform(0.2, 0.34), 0.02, l) * glatt(0, 0.02, l) * 0.8)
            gas = np.clip(weich(np.clip(feuer, 0, 1), 9) * 1.2, 0, 1) * (1 - glatt(0.82, 1, x))
            mx, my = 0.03, 0.5
        else:
            dx, dy = x - 0.5 + w1 * 0.07, y - 0.5 + w2 * 0.07
            r = np.hypot(dx, dy) * 2
            wi = np.arctan2(dy, dx)
            zacken = sum(z.uniform(0.3, 1) * np.maximum(0, np.cos((wi - z.uniform(-3.1, 3.1)) * 0.5)) ** z.uniform(60, 260) * z.uniform(0.3, 0.58) for _ in range(z.integers(5, 9)))
            weite = 0.2 + z.uniform(0.02, 0.09) + zacken + f1 * 0.3
            hitze = np.clip(1.15 - r / np.maximum(weite, 0.02), 0, 1) ** 0.75
            hitze = np.clip(hitze + np.exp(-(r / 0.13) ** 2), 0, 1)
            gas = np.clip(weich(hitze, 8) * 1.25, 0, 1)
            mx, my = 0.5, 0.5
        bahn = np.zeros((n, n))
        for _ in range(z.integers(10, 20)):
            a = z.normal(0, 0.42) if seite else z.uniform(-np.pi, np.pi)
            l0, l1 = sorted(z.uniform(0.08, 0.92 if seite else 0.47, 2))
            dx, dy = x - mx, y - my
            l = dx * np.cos(a) + dy * np.sin(a)
            q = -dx * np.sin(a) + dy * np.cos(a) + (l - l0) ** 2 * z.uniform(-0.15, 0.15)
            bahn = np.maximum(bahn, np.exp(-(q * n / 0.9) ** 2) * glatt(l0 - 0.02, l0 + 0.01, l) * (1 - glatt(l0, l1 + 0.03, l)) * z.uniform(0.5, 1))
        ramme = glatt(0, 0.05, y) * glatt(0, 0.05, 1 - y) * glatt(0, 0.05, 1 - x) * (1 if seite else glatt(0, 0.05, x))
        teile.append(np.stack([hitze, gas, bahn], -1) * ramme[..., None])
    b = np.concatenate([np.concatenate(teile[k:k + 4], 1) for k in range(0, 16, 4)], 0)
    speichern("muendung", b[..., 0], b[..., 1], b[..., 2], guete=93)


def glut_speichern(name, glut, farbe):
    """Glut eines Brandflecks in der Farbe seiner Resonanz (ein Decal kann sein Leuchtbild nicht färben): dunkle Farbe, heller Kern."""
    glut = np.clip(glut, 0, 1)
    speichern(name, *[glut ** 1.2 * f + (1 - f) * glut ** 4 * 0.8 for f in farbe])


def bild_brand():
    """Brandspuren für Decals (Farbe mit Alpha) und ihr Leuchtbild: Blitzfigur, Sog, Frost und Zifferblatt."""
    n = 512
    y, x = (np.mgrid[0:n, 0:n] - n / 2 + 0.5) / (n / 2)
    r = np.hypot(x, y)
    wi = np.arctan2(y, x)
    rauh = rauschen(n, 6, 81)
    fein = rauschen(n, 30, 82)
    aus = 1 - glatt(0.62, 0.97, r + (rauh - 0.5) * 0.35)
    # Blitzfigur: von der Mitte nach außen, dahinter verbrannter Boden
    mitte = (n // 2) * n + n // 2
    last, weg = aeste(n, np.array([mitte]), 83, 2.9, 6, nahtlos=False, maske=1 + 14 * glatt(0.7, 1.0, r))
    ast = np.log(last) / np.log(last.max())
    linie = np.clip(weich(np.clip((ndimage.maximum_filter(np.where(ast > 0.42, ast, 0), 3) - 0.36) * 2.2, 0, 1), 0.8), 0, 1) * aus
    russ = np.clip(np.exp(-(r / 0.3) ** 2) * 0.95 + weich(linie, 5) * 0.8, 0, 1) * (0.65 + 0.5 * fein) * aus
    speichern("brand_blitz", 0.02 + 0.03 * fein, 0.018 + 0.025 * fein, 0.02 + 0.03 * fein, np.clip(russ + linie * 0.4, 0, 1))
    glut_speichern("brand_blitz_glut", linie * (1 - 0.55 * np.clip(weg / max(weg[linie > 0.1].max(), 1e-3), 0, 1)) + np.exp(-(r / 0.10) ** 2) * aus, (0.25, 0.9, 1.0))
    # Sog: Boden spiralförmig aufgeschürft
    spirale = 0.5 + 0.5 * np.sin(wi * 5 + np.log(r + 0.04) * 9 + (rauh - 0.5) * 7)
    schurf = glatt(0.45, 0.9, spirale * 0.62 + fein * 0.55) * aus * glatt(0.02, 0.2, r)
    dunkel = np.clip(np.exp(-(r / 0.34) ** 2) * 0.95 + schurf * 0.72, 0, 1) * aus
    speichern("brand_sog", 0.015 + 0.02 * fein, 0.012 + 0.015 * fein, 0.02 + 0.03 * fein, dunkel)
    glut_speichern("brand_sog_glut", np.clip(schurf * np.exp(-(r / 0.5) ** 2) * 1.3 + np.exp(-((r - 0.16) / 0.035) ** 2) * (0.4 + fein), 0, 1), (0.62, 0.3, 1.0))
    # Explosion: Ruß mit Strahlen
    strahl = rauschen(n, 3, 84)
    sch = np.clip(1.15 - r * 1.35 + 0.42 * (np.interp((wi + np.pi) / (2 * np.pi) * n, np.arange(n), rauschen(n, 14, 85, 1.0)[0]) - 0.5) * 2 + (fein - 0.5) * 0.5, 0, 1)
    speichern("brand_russ", 0.025 + 0.05 * fein * strahl, 0.022 + 0.04 * fein * strahl, 0.02 + 0.035 * fein * strahl, glatt(0.05, 0.75, sch) * (1 - glatt(0.8, 0.99, r)))
    # Zifferblatt: in den Boden geätzt
    s = 0.004
    b = np.zeros((n, n))
    for rad, dicke in ((0.95, 0.008), (0.9, 0.004), (0.66, 0.004), (0.3, 0.006)):
        b = np.maximum(b, glatt(dicke + s, dicke, np.abs(r - rad)))
    m = np.abs((wi / (2 * np.pi) * 60 + 0.5) % 1 - 0.5) / 60 * 2 * np.pi * r
    f = np.abs((wi / (2 * np.pi) * 12 + 0.5) % 1 - 0.5) / 12 * 2 * np.pi * r
    b = np.maximum(b, glatt(0.006, 0.003, m) * (r > 0.86) * (r < 0.9))
    b = np.maximum(b, glatt(0.02 + s, 0.02, f) * (r > 0.7) * (r < 0.86) * glatt(0.0, 0.05, 0.9 - r))
    rosette = glatt(0.72, 0.95, 0.5 + 0.5 * np.sin(r * 90 + 3 * np.sin(wi * 12))) * (r > 0.31) * (r < 0.655) * 0.42
    b = np.maximum(b, rosette)
    abrieb = glatt(0.24, 0.5, rauh * 0.6 + fein * 0.5)
    speichern("brand_uhr", 0.05 + 0.05 * fein, 0.035 + 0.035 * fein, 0.015 + 0.01 * fein, np.clip(b * 0.9 + np.exp(-(r / 0.95) ** 8) * 0.28 * fein, 0, 1) * abrieb)
    glut_speichern("brand_uhr_glut", b * abrieb, (1.0, 0.70, 0.20))


def bild_riss():
    """Zerschlagener Boden: Risse laufen vom Schlag aus nach außen und verästeln sich, dazwischen zersprungene Schollen. Das Leuchtbild ist
    weiß (Glut in den Rissen, heiß in der Mitte), die Farbe gibt der Decal über modulate."""
    n = N
    z = np.random.default_rng(91)
    b = Image.new("L", (n * 2, n * 2), 0)
    d = ImageDraw.Draw(b)
    ringe = {0.2: [], 0.36: [], 0.55: []}

    def riss(x, y, a, laenge, dicke, tiefe):
        weg = 0.0
        while weg < laenge and np.hypot(x, y) < 0.95:
            s = z.uniform(0.015, 0.05)
            a += z.normal(0, 0.33)
            aussen = np.arctan2(y, x) if np.hypot(x, y) > 0.05 else a
            a += np.arctan2(np.sin(aussen - a), np.cos(aussen - a)) * 0.35
            x2, y2 = x + np.cos(a) * s, y + np.sin(a) * s
            w = dicke * (1 - 0.85 * weg / laenge)
            d.line([(x + 1) * n, (y + 1) * n, (x2 + 1) * n, (y2 + 1) * n], fill=255, width=max(int(w), 1))
            for r in ringe:
                if np.hypot(x, y) < r <= np.hypot(x2, y2) and tiefe == 0:
                    ringe[r].append((x2, y2))
            if tiefe < 2 and z.random() < 0.13:
                riss(x2, y2, a + z.choice([-1, 1]) * z.uniform(0.5, 1.1), (laenge - weg) * z.uniform(0.3, 0.6), w * 0.6, tiefe + 1)
            x, y, weg = x2, y2, weg + s

    for i in range(11):
        riss(0, 0, 2 * np.pi * (i + z.uniform(-0.3, 0.3)) / 11, z.uniform(0.55, 1.05), z.uniform(9, 17), 0)
    for r, orte in ringe.items():   # Querrisse von Strahl zu Strahl: So brechen Schollen heraus
        orte.sort(key=lambda o: np.arctan2(o[1], o[0]))
        for (x, y), (x2, y2) in zip(orte, orte[1:] + orte[:1]):
            if z.random() < 0.72 and np.hypot(x2 - x, y2 - y) < r * 0.95:
                p = [(x, y)] + [(x + (x2 - x) * t + z.normal(0, 0.012), y + (y2 - y) * t + z.normal(0, 0.012)) for t in (0.25, 0.5, 0.75)] + [(x2, y2)]
                d.line([((u + 1) * n, (v + 1) * n) for u, v in p], fill=230, width=int(7 - 5 * r))
    linie = np.asarray(b.resize((n, n), Image.LANCZOS), float) / 255
    y, x = (np.mgrid[0:n, 0:n] + 0.5) / n * 2 - 1
    r = np.hypot(x, y)
    aus = 1 - glatt(0.72, 0.97, r)
    fein = rauschen(n, 30, 92, 0.9)
    hof = weich(linie, 5)
    tief = np.exp(-(r / 0.13) ** 2)
    deckung = np.clip(linie * 1.2 + hof * 0.9 + tief * 0.8 + np.exp(-(r / 0.4) ** 2) * (0.25 + 0.6 * fein), 0, 1) * aus
    speichern("brand_riss", 0.02 + 0.04 * fein, 0.018 + 0.035 * fein, 0.017 + 0.03 * fein, deckung)
    glut_speichern("brand_riss_glut", np.clip(linie * (0.35 + 1.1 * np.exp(-(r / 0.42) ** 2)) + weich(linie, 7) * 0.8 * np.exp(-(r / 0.5) ** 2) + tief * 0.6, 0, 1) * aus,
        (1.0, 1.0, 1.0))


TEILE = {"rauschen": bild_rauschen, "flocken": bild_flocken, "muendung": bild_muendung, "brand": bild_brand, "riss": bild_riss}
BEFALL = {k[7:]: v for k, v in list(globals().items()) if k.startswith("befall_") and k != "befall_speichern"}

if __name__ == "__main__":
    wahl = sys.argv[1:] or list(TEILE) + ["befall"]
    for w in wahl:
        if w == "befall":
            for f in BEFALL.values():
                f()
        elif w.startswith("befall:"):
            BEFALL[w[7:]]()
        else:
            TEILE[w]()
