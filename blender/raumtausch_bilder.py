"""Bilder für die falschen Räume der Zechenkolonie (maps/bunker/kolonie/), selbst gerechnet, alle nahtlos wiederholbar:

    python3.13 blender/raumtausch_bilder.py            schreibt nach spiel/assets/kolonie/

fleisch_form.png    Herzkammer: R = Höhe, G = Adern (Glut im Kern), B = Glanz (nass), A = kleine Äderchen
fleisch_normal.png  Normalen dazu (OpenGL, y nach oben)
tapete.png          Riesenstube: Rankenmuster der Tapete, verblichen, mit Bahnen und Flecken
dielen_riese.png    Riesenstube: vier Dielen mit Maserung, Ästen und Nägeln; dielen_riese_normal.png das Relief
haut_form.png       Riesenstube: Haut des Gesichts am Fenster; R = Relief (Poren, Felder), G = Rötung, B = Flecken
Braucht numpy und Pillow. Danach in Godot importieren.
"""

from __future__ import annotations

from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ZIEL = Path(__file__).resolve().parents[1] / "spiel" / "assets" / "kolonie"


def wolke(n: int, saat: int, grob: float, steil: float = 2.0, zug=(1.0, 1.0)) -> np.ndarray:
    """Nahtloses Rauschen über das Spektrum: grob = Wellen je Kachel, bei denen es am stärksten ist; Werte um 0, Streuung 1."""
    r = np.random.default_rng(saat)
    f = np.fft.fft2(r.standard_normal((n, n)))
    ky = np.fft.fftfreq(n)[:, None] * n * zug[1]
    kx = np.fft.fftfreq(n)[None, :] * n * zug[0]
    k = np.sqrt(kx * kx + ky * ky)
    huelle = 1.0 / (1.0 + (k / grob) ** (steil * 2.0)) * (k > 0)
    a = np.real(np.fft.ifft2(f * huelle))
    return a / a.std()


def verziehen(bild: np.ndarray, dx: np.ndarray, dy: np.ndarray) -> np.ndarray:
    """Bild an verschobenen Stellen ablesen (dx, dy in Bildpunkten), bilinear und nahtlos."""
    n = bild.shape[0]
    y, x = np.mgrid[0:n, 0:n].astype(float)
    x = (x + dx) % n
    y = (y + dy) % n
    x0, y0 = np.floor(x).astype(int) % n, np.floor(y).astype(int) % n
    x1, y1 = (x0 + 1) % n, (y0 + 1) % n
    u, v = x - np.floor(x), y - np.floor(y)
    return (bild[y0, x0] * (1 - u) * (1 - v) + bild[y0, x1] * u * (1 - v) + bild[y1, x0] * (1 - u) * v + bild[y1, x1] * u * v)


def zellen(n: int, g: int, saat: int, unruhe: float = 0.8) -> tuple[np.ndarray, np.ndarray]:
    """Voronoi (g × g Punkte, nahtlos): Abstand zur Zellgrenze und zum Punkt, in Bildpunkten."""
    r = np.random.default_rng(saat)
    p = (np.stack(np.meshgrid(np.arange(g), np.arange(g)), -1) + 0.5 + (r.random((g, g, 2)) - 0.5) * unruhe) * n / g
    y, x = np.mgrid[0:n, 0:n].astype(float)
    ci, cj = (x * g / n).astype(int), (y * g / n).astype(int)
    abst, orte = [], []
    for dj in range(-2, 3):
        for di in range(-2, 3):
            q = p[(cj + dj) % g, (ci + di) % g]
            vx = q[..., 0] - x
            vy = q[..., 1] - y
            vx -= np.round(vx / n) * n
            vy -= np.round(vy / n) * n
            abst.append(vx * vx + vy * vy)
            orte.append(np.stack([vx, vy], -1))
    abst = np.array(abst)
    orte = np.array(orte)
    erst = np.argmin(abst, 0)
    a = np.take_along_axis(orte, erst[None, ..., None], 0)[0]
    d1 = np.sqrt(np.min(abst, 0))
    rand = np.full((n, n), 1e9)
    for k in range(len(abst)):
        b = orte[k]
        d = b - a
        lang = np.sqrt((d * d).sum(-1))
        gut = lang > 1e-3
        m = ((a + b) * 0.5 * d).sum(-1) / np.where(gut, lang, 1.0)
        rand = np.where(gut & (m < rand), m, rand)
    return rand, d1


def norm01(a: np.ndarray) -> np.ndarray:
    lo, hi = np.percentile(a, 0.2), np.percentile(a, 99.8)
    return np.clip((a - lo) / (hi - lo), 0, 1)


def normalen(hoehe: np.ndarray, staerke: float) -> np.ndarray:
    dx = (np.roll(hoehe, -1, 1) - np.roll(hoehe, 1, 1)) * staerke
    dy = (np.roll(hoehe, -1, 0) - np.roll(hoehe, 1, 0)) * staerke
    v = np.stack([-dx, dy, np.ones_like(dx)], -1)
    v /= np.linalg.norm(v, axis=-1, keepdims=True)
    return v * 0.5 + 0.5


def speichern(name: str, a: np.ndarray) -> None:
    ZIEL.mkdir(parents=True, exist_ok=True)
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(ZIEL / name, optimize=True)
    print("  ", name, a.shape)


def fleisch(n: int = 1024) -> None:
    y, x = np.mgrid[0:n, 0:n].astype(float)
    wx, wy = wolke(n, 1, 3.0) * 34, wolke(n, 2, 3.0) * 34
    # Muskelstränge: gezogene Fasern, die um Wirbel fließen
    fasern = np.sin((y + verziehen(wolke(n, 3, 3.5), wx, wy) * 60 + wolke(n, 14, 14.0, 1.6, (0.5, 1.0)) * 7) * 2 * np.pi * 13 / n)
    fein = verziehen(wolke(n, 4, 46.0, 1.4, (0.22, 1.0)), wx * 1.4, wy * 1.4 + wolke(n, 3, 2.5) * 40)
    stark = np.clip(0.55 + wolke(n, 15, 4.0) * 0.4, 0.05, 1.2)          # nicht überall gleich gespannt
    haeute = 1.0 - np.abs(np.tanh(verziehen(wolke(n, 16, 9.0, 1.7), wx, wy) * 1.3))      # Häute und Grate dazwischen
    straenge = np.abs(fasern) ** 0.6 * 0.36 * stark + fein * 0.12 + haeute ** 2 * 0.52
    # grobe Wülste und Höhlen
    wulst = wolke(n, 5, 4.0, 2.2)
    beulen = wolke(n, 6, 13.0, 2.4)
    # Adern: verzogene Zellgrenzen in zwei Größen, die Dicke schwankt und stirbt stellenweise ab
    ux, uy = wolke(n, 7, 6.0) * 15, wolke(n, 8, 6.0) * 15
    gross, _ = zellen(n, 4, 21, 0.95)
    klein, _ = zellen(n, 11, 22, 0.95)
    gross = verziehen(gross, ux + wx * 0.5, uy + wy * 0.5)
    klein = verziehen(klein, ux * 0.9 + wx * 0.5, uy * 0.9 + wy * 0.5)
    dicke = np.clip(0.75 + wolke(n, 9, 3.0) * 0.42, 0.0, 1.7)
    dicke_k = np.clip(0.45 + wolke(n, 10, 5.0) * 0.6, 0.0, 1.5)
    r_gross = 15.0 * dicke + 0.01
    r_klein = 5.4 * dicke_k + 0.01
    rohr_g = np.sqrt(np.clip(1 - (gross / r_gross) ** 2, 0, 1)) * np.clip(dicke, 0, 1)
    rohr_k = np.sqrt(np.clip(1 - (klein / r_klein) ** 2, 0, 1)) * np.clip(dicke_k, 0, 1)
    hof = np.exp(-(gross / (r_gross * 2.2)) ** 2) * np.clip(dicke, 0, 1)
    glut_g = np.clip(1 - (gross / (r_gross * 0.85)) ** 2, 0, 1) ** 1.2 * np.clip(dicke, 0, 1)
    glut_k = np.clip(1 - (klein / (r_klein * 0.9)) ** 2, 0, 1) * np.clip(dicke_k, 0, 1)
    hoehe = straenge * 0.30 + wulst * 0.15 + beulen * 0.10 + rohr_g * 0.42 + rohr_k * 0.16 - hof * 0.05
    # Poren und Gruben
    gruben, zu = zellen(n, 26, 23, 0.9)
    loch = np.clip(1 - zu / (8.0 + 4.0 * wolke(n, 11, 8.0)).clip(2, 16), 0, 1) * (wolke(n, 12, 4.0) > 0.9)
    loch = np.asarray(Image.fromarray((loch * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))) / 255.0
    hoehe -= loch * 0.35
    h = norm01(hoehe)
    glanz = norm01(wolke(n, 13, 7.0) + wulst * -0.6) * 0.7 + rohr_g * 0.3
    adern = np.clip(glut_g * 0.95 + hof * 0.22, 0, 1)
    speichern("fleisch_form.png", np.stack([h, adern, np.clip(glanz, 0, 1), np.clip(glut_k, 0, 1) * 0.98 + 0.02], -1))
    speichern("fleisch_normal.png", normalen(h, 16.0))


def tapete(n: int = 1024) -> None:
    """Rapport 2 × 2 Bahnen: Damastblüte im Versatz, Ranken dazwischen, senkrechte Streifen."""
    g = 2 * n
    muster = Image.new("L", (g, g), 0)
    z = ImageDraw.Draw(muster)

    def blatt(cx, cy, lang, breit, w, wert):
        p = []
        for i in range(25):
            u = i / 24
            p.append((u * lang, np.sin(np.pi * u ** 0.75) * breit))
        p += [(q[0], -q[1]) for q in reversed(p)]
        c, s = np.cos(w), np.sin(w)
        for ox in (-g, 0, g):
            for oy in (-g, 0, g):
                z.polygon([(cx + ox + q[0] * c - q[1] * s, cy + oy + q[0] * s + q[1] * c) for q in p], fill=wert)

    def punkt(cx, cy, r, wert):
        for ox in (-g, 0, g):
            for oy in (-g, 0, g):
                z.ellipse([cx + ox - r, cy + oy - r, cx + ox + r, cy + oy + r], fill=wert)

    def ranke(punkte, dick, wert):
        for ox in (-g, 0, g):
            for oy in (-g, 0, g):
                z.line([(a + ox, b + oy) for a, b in punkte], fill=wert, width=dick, joint="curve")

    def bluete(cx, cy, m):
        hoch = -np.pi / 2
        for k, (w, l, b) in enumerate([(0.0, 250, 62), (0.62, 215, 50), (-0.62, 215, 50), (1.25, 165, 40), (-1.25, 165, 40), (1.9, 120, 30), (-1.9, 120, 30)]):
            blatt(cx, cy, l * m, b * m, hoch + w, 255)
        for w, l, b in [(0.0, 170, 26), (0.62, 140, 20), (-0.62, 140, 20), (1.25, 100, 16), (-1.25, 100, 16)]:
            blatt(cx, cy - 10 * m, l * m, b * m, hoch + w, 70)
        punkt(cx, cy, 34 * m, 255)
        punkt(cx, cy, 20 * m, 70)
        for s in (-1, 1):
            bogen = [(cx + s * (30 + 150 * np.sin(t)) * m, cy + (40 + 210 * t / 1.6) * m) for t in np.linspace(0, 2.4, 30)]
            ranke(bogen, int(15 * m), 255)
            blatt(cx + s * 178 * m, cy + 165 * m, 120 * m, 34 * m, (0.35 if s > 0 else np.pi - 0.35), 255)
            blatt(cx + s * 150 * m, cy + 262 * m, 120 * m, 32 * m, (0.9 if s > 0 else np.pi - 0.9), 255)
        blatt(cx, cy + 60 * m, 250 * m, 26 * m, np.pi / 2, 255)

    for i in range(2):
        for j in range(2):
            bluete(g * (0.25 + 0.5 * i), g * (0.25 * (1 + (i % 2) * 1.0) + 0.5 * j - 0.03), 1.42)
    # Ranken in Schlangenlinien zwischen den Blüten
    for i in range(4):
        x0 = g * 0.25 * i
        sinn = 1 if i % 2 == 0 else -1
        linie = [(x0 + sinn * 46 * np.sin(t * 2 * np.pi * 2 / g), t) for t in np.linspace(0, g, 90)]
        ranke(linie, 13, 200)
        for k in range(16):
            t = g * (k + 0.5) / 16
            s2 = 1 if k % 2 else -1
            blatt(x0 + sinn * 46 * np.sin(t * 2 * np.pi * 2 / g), t, 105, 26, -np.pi / 2 + s2 * 0.95, 200)
            punkt(x0 + sinn * 46 * np.sin(t * 2 * np.pi * 2 / g) - s2 * 34, t + 26, 13, 200)
    form = np.asarray(muster.filter(ImageFilter.GaussianBlur(1.6)).resize((n, n), Image.LANCZOS)) / 255.0
    y, x = np.mgrid[0:n, 0:n].astype(float)
    streifen = 0.5 + 0.5 * np.cos(x / n * 2 * np.pi * 2)
    fein = 0.5 + 0.5 * np.cos(x / n * 2 * np.pi * 64)
    grund = np.array([0.47, 0.44, 0.31])[None, None] * (0.86 + 0.14 * streifen[..., None]) * (0.95 + 0.05 * fein[..., None])
    druck = np.array([0.27, 0.135, 0.085])[None, None]
    alt = np.clip(0.80 + 0.16 * wolke(n, 31, 9.0), 0.25, 1.0) * np.clip(1.0 + 0.08 * wolke(n, 32, 90.0, 1.5), 0.6, 1.0)
    farbe = grund * (1 - form[..., None] * alt[..., None]) + druck * form[..., None] * alt[..., None]
    fleck = np.clip(wolke(n, 33, 3.0) * 0.5 + wolke(n, 34, 12.0, 1.8) * 0.18, 0, 1)
    farbe *= 1 - fleck[..., None] * np.array([0.16, 0.20, 0.26])[None, None]
    farbe *= 1 + 0.035 * wolke(n, 35, 160.0, 1.2)[..., None]
    for b in (0, n // 2):   # Stoß der Bahnen
        d = np.minimum(np.abs(x - b), n - np.abs(x - b))
        farbe *= 1 - 0.55 * np.exp(-(d / 1.6) ** 2)[..., None] + 0.1 * np.exp(-((d - 5) / 3) ** 2)[..., None]
    speichern("tapete.png", farbe)


def dielen(n: int = 1024, bretter: int = 4) -> None:
    """Vier Dielen nebeneinander (Fugen senkrecht im Bild), je Diele ein Stoß, geschmiedete Nägel, Äste."""
    y, x = np.mgrid[0:n, 0:n].astype(float)
    b = n / bretter
    nr = (x // b).astype(int)
    r = np.random.default_rng(40)
    versatz = r.random(bretter) * n
    stoss = np.array([0.12, 0.62, 0.36, 0.87]) * n
    lx = x - nr * b
    maser_feld = wolke(n, 41, 6.0, 2.0, (1.0, 5.0))
    maser = np.zeros((n, n))
    ast = np.zeros((n, n))
    aeste = [(0, 0.45, 0.62), (1, 0.62, 0.20), (2, 0.35, 0.82), (3, 0.55, 0.45), (1, 0.3, 0.86)]
    ring = np.zeros((n, n))
    for k, ax, ay in aeste:
        dx = (lx - ax * b) / 26.0
        dy = (y - ay * n)
        dy -= np.round(dy / n) * n
        d = np.sqrt(dx ** 2 + (dy / 52.0) ** 2)
        m = (nr == k)
        ast = np.maximum(ast, m * np.clip(1.35 - d, 0, 1))
        ring += m * np.exp(-d * 0.55) * 5.0
    for k in range(bretter):
        s = np.roll(maser_feld, int(versatz[k]), 0)
        maser += (nr == k) * (lx / b * 9.0 + s * 1.1)
    linien = np.abs(np.sin((maser + ring) * 2.6)) ** 0.7
    faser = wolke(n, 42, 260.0, 1.2, (0.9, 0.035))
    ton = np.array([0.94, 0.78, 1.0, 0.70])[nr]
    grund = np.array([0.34, 0.205, 0.115])[None, None] * ton[..., None]
    farbe = grund * (0.72 + 0.34 * linien[..., None]) * (1 + 0.07 * faser[..., None])
    farbe = farbe * (1 - ast[..., None] * 0.72)
    schmutz = np.clip(0.5 + wolke(n, 43, 4.0) * 0.3, 0, 1)
    farbe *= (0.78 + 0.3 * schmutz)[..., None]
    fuge = np.minimum(lx, b - lx)
    dy = y - stoss[nr]
    dy = np.abs(dy - np.round(dy / n) * n)
    rand = np.minimum(fuge, dy)
    tief = np.clip(1 - rand / 5.0, 0, 1) ** 0.6
    kante = np.exp(-((rand - 9) / 5.0) ** 2)
    farbe = farbe * (1 - 0.94 * tief[..., None]) * (1 + 0.16 * kante[..., None])
    hoehe = 0.62 + 0.05 * linien + 0.012 * faser - 0.1 * ast
    hoehe = hoehe * np.clip(rand / 11.0, 0, 1) ** 0.5
    # Wölbung der Dielen
    hoehe += 0.10 * (1 - (2 * lx / b - 1) ** 2)
    for k in range(bretter):
        for sx in (0.2, 0.8):
            for sy in (-34, 34):
                px, py = k * b + sx * b, (stoss[k] + sy) % n
                ddy = y - py
                ddy -= np.round(ddy / n) * n
                d = np.sqrt((x - px) ** 2 + ddy ** 2)
                kopf = np.clip(1 - (d / 12.0) ** 4, 0, 1)
                rost = np.exp(-(d / 21.0) ** 2)
                farbe = farbe * (1 - 0.35 * rost[..., None]) * (1 - kopf[..., None]) + kopf[..., None] * np.array([0.075, 0.07, 0.068])[None, None] * (1.5 - d / 14.0)[..., None].clip(0.5, 1.5)
                hoehe = hoehe * (1 - kopf) + kopf * (0.80 - 0.10 * (d / 12.0) ** 2) - 0.10 * np.exp(-((d - 14) / 2.5) ** 2)
    speichern("dielen_riese.png", farbe)
    speichern("dielen_riese_normal.png", normalen(hoehe, 9.0))


def haut(n: int = 512) -> None:
    """Haut aus nächster Nähe: Hautfelder mit Furchen, Poren, darüber unruhige Rötung und Flecken."""
    dx, dy = wolke(n, 51, 10.0) * 3.0, wolke(n, 52, 10.0) * 3.0
    grob, _ = zellen(n, 26, 53, 0.95)
    fein, _ = zellen(n, 58, 54, 0.95)
    _, punkt = zellen(n, 20, 55, 0.95)
    feld = np.clip(verziehen(grob, dx, dy) / 3.2, 0, 1) ** 0.6 * 0.6 + np.clip(verziehen(fein, dx, dy) / 2.4, 0, 1) ** 0.6 * 0.4
    pore = np.exp(-(verziehen(punkt, dx, dy) / 2.6) ** 2)
    h = np.clip(0.18 + 0.62 * feld - 0.5 * pore + 0.05 * wolke(n, 56, 40.0), 0, 1)
    rot = norm01(wolke(n, 57, 5.0) + 0.5 * wolke(n, 58, 18.0))
    fleck = np.clip(wolke(n, 59, 14.0) * 0.6 - 0.75, 0, 1)
    speichern("haut_form.png", np.stack([h, rot, fleck], -1))


if __name__ == "__main__":
    fleisch()
    tapete()
    dielen()
    haut()
