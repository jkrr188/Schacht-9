#!/usr/bin/env python3
"""Rauch, Feuer und Schleier als Bildfolgen für die Effekte der Waffen (spiel/effekte/effektwerk.gd), selbst gerechnet.

    python3 blender/effekte_wolken.py                  alle Folgen (spiel/assets/effekte/*.webp, etwa eine Viertelstunde)
    python3 blender/effekte_wolken.py rauch schleier   nur diese

Ein kleiner Strömungsrechner (Gitter, Advektion nach MacCormack, Druck über FFT, Wirbelverstärkung) lässt Rauch und
Feuer quellen. Belichtet wird die Wolke aus sechs Richtungen einzeln („Sechs-Wege-Licht“): Der Shader mischt die sechs
Bilder nach dem Stand der Lampe, darum bekommt der Rauch im Spiel eine echte Lichtseite und glüht im Gegenlicht.

  rauch_a / rauch_b    8 × 8 Bilder: Pulverdampf und Qualm, der aufquillt, zerfasert und verweht
  feuer_a / feuer_b    8 × 8 Bilder: Feuerball mit Ruß
      _a: Rot Licht von rechts, Grün von links, Blau von oben, Alpha Deckung
      _b: Rot Licht von unten, Grün von vorn, Blau von hinten (Gegenlicht), Alpha Hitze (0 = kalt)
  schleier             8 × 8 Bilder: dünne Schlieren wie Tinte in Wasser (Seelen, Sog, Dunst); R, G, B drei Spielarten
Braucht numpy, scipy und pillow; keine fremden Vorlagen.
"""

from __future__ import annotations

import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import fft, ndimage

from effekte import import_schreiben

ZIEL = Path(__import__("os").environ.get("EFFEKTE_ZIEL") or Path(__file__).resolve().parent.parent / "spiel" / "assets" / "effekte")
KERNE = ThreadPoolExecutor(4)


def rauschfeld(form, laenge, saat, exponent=1.9):
    """Nahtloses Rauschen (fraktal) mit Wellen ab laenge Zellen, Mittel 0, Streuung 1."""
    z = np.random.default_rng(saat)
    f = fft.rfftn(z.standard_normal(form).astype(np.float32), workers=4)
    k = np.zeros(f.shape, np.float32)
    for i, n in enumerate(form):
        w = fft.rfftfreq(n) if i == len(form) - 1 else fft.fftfreq(n)
        k += (w.astype(np.float32) ** 2).reshape([-1 if j == i else 1 for j in range(len(form))])
    k = np.sqrt(k)
    grenze = 1.0 / laenge
    f *= np.where(k > 0, 1.0 / np.maximum(k, grenze) ** exponent, 0.0) * (k > grenze * 0.35)
    r = fft.irfftn(f, form, workers=4)
    return ((r - r.mean()) / r.std()).astype(np.float32)


class Stroemung:
    """Gasströmung auf einem Gitter (Achsen z, y, x; Geschwindigkeit in Zellen je Schritt, Ränder nahtlos)."""

    def __init__(self, form):
        self.form = form
        self.d = len(form)
        self.u = [np.zeros(form, np.float32) for _ in form]
        self.felder = {}
        self.gitter = np.meshgrid(*[np.arange(n, dtype=np.float32) for n in form], indexing="ij")
        self.k = [((fft.rfftfreq(n) if i == self.d - 1 else fft.fftfreq(n)) * 2 * np.pi).astype(np.float32).reshape(
            [-1 if j == i else 1 for j in range(self.d)]) for i, n in enumerate(form)]
        self.k2 = sum(k ** 2 for k in self.k)
        self.k2[(0,) * self.d] = 1.0

    def druck(self, quelle=None):
        """Nimmt der Strömung alles, was Volumen schafft oder schluckt (quelle: gewollte Ausdehnung je Zelle)."""
        f = [fft.rfftn(u, workers=4) for u in self.u]
        div = sum(1j * k * w for k, w in zip(self.k, f))
        if quelle is not None:
            div = div - fft.rfftn(quelle, workers=4)
        p = div / self.k2
        p[(0,) * self.d] = 0
        self.u = [fft.irfftn(w + 1j * k * p, self.form, workers=4).astype(np.float32) for k, w in zip(self.k, f)]

    def wirbel(self, staerke):
        """Wirbelverstärkung: gibt kleinen Wirbeln zurück, was die Rechnung verschmiert."""
        g = lambda a, i: np.gradient(a, axis=i)
        if self.d == 3:
            uz, uy, ux = self.u
            w = [g(ux, 1) - g(uy, 2), g(uz, 2) - g(ux, 0), g(uy, 0) - g(uz, 1)]   # z, y, x
            betrag = np.sqrt(sum(a * a for a in w)) + 1e-5
            n = np.gradient(betrag)
            l = np.sqrt(sum(a * a for a in n)) + 1e-5
            nz, ny, nx = (a / l for a in n)
            wz, wy, wx = w
            self.u[0] += staerke * (nx * wy - ny * wx)
            self.u[1] += staerke * (nz * wx - nx * wz)
            self.u[2] += staerke * (ny * wz - nz * wy)
        else:
            uy, ux = self.u
            w = g(uy, 1) - g(ux, 0)
            n = np.gradient(np.abs(w))
            l = np.sqrt(sum(a * a for a in n)) + 1e-5
            self.u[0] += staerke * (-n[1] / l) * w
            self.u[1] += staerke * (n[0] / l) * w

    def tragen(self, scharf=True):
        """Bewegt Geschwindigkeit und Felder mit der Strömung (MacCormack, begrenzt)."""
        zurueck = [g - u for g, u in zip(self.gitter, self.u)]
        vor = [g + u for g, u in zip(self.gitter, self.u)]

        def eins(a, genau):
            b = ndimage.map_coordinates(a, zurueck, order=1, mode="wrap")
            if not genau:
                return b
            c = ndimage.map_coordinates(b, vor, order=1, mode="wrap")
            r = b + 0.5 * (a - c)
            unten = ndimage.minimum_filter(a, 3, mode="wrap")
            oben = ndimage.maximum_filter(a, 3, mode="wrap")
            lo = ndimage.map_coordinates(unten, zurueck, order=0, mode="wrap")
            hi = ndimage.map_coordinates(oben, zurueck, order=0, mode="wrap")
            return np.clip(r, lo, hi)

        namen = list(self.felder)
        neu = list(KERNE.map(lambda a: eins(*a), [(u, False) for u in self.u] + [(self.felder[n], scharf) for n in namen]))
        self.u = neu[:self.d]
        for n, a in zip(namen, neu[self.d:]):
            self.felder[n] = a


def sechs_wege(dichte, hitze, k, bild):
    """Belichtet die Wolke aus sechs Richtungen (Sicht entlang z, +z zum Betrachter); gibt zwei RGBA-Bilder zurück."""
    d = np.clip(dichte, 0, None) * k
    auge = np.cumsum(d[::-1], 0)[::-1]            # was zwischen Zelle und Betrachter liegt
    auge = np.exp(-(auge - d * 0.5))
    teil = auge * (1 - np.exp(-d))
    deckung = teil.sum(0)

    def von(achse, umkehren):
        a = np.flip(d, achse) if umkehren else d
        tau = np.cumsum(a, achse) - a * 0.5
        tau = np.flip(tau, achse) if umkehren else tau
        licht = 0.62 * np.exp(-tau) + 0.38 * np.exp(-0.22 * tau)   # gestreutes Licht dringt tiefer ein
        return (teil * licht).sum(0) / np.maximum(deckung, 1e-4)

    # y zeigt im Gitter nach oben, im Bild nach unten: am Ende gespiegelt
    wege = [von(2, True), von(2, False), von(1, True), von(1, False), von(0, True), von(0, False)]
    glut = (auge * np.clip(hitze, 0, None) ** 2.0).sum(0) if hitze is not None else np.zeros_like(deckung)
    alle = [ndimage.zoom(a[::-1], bild / a.shape[0], order=3, mode="nearest", grid_mode=True) for a in wege + [deckung, glut]]
    return alle


def folge(rahmen, spalten):
    zeilen = [np.concatenate(rahmen[i:i + spalten], 1) for i in range(0, len(rahmen), spalten)]
    return np.concatenate(zeilen, 0)


def rand(n, weich=0.14):
    """Blendet zum Bildrand aus, damit an den Grenzen der Folge nichts abgeschnitten aussieht."""
    a = np.linspace(-1, 1, n)
    r = np.sqrt(a[None] ** 2 + a[:, None] ** 2)
    return 1 - np.clip((r - (1 - weich * 2)) / (weich * 2), 0, 1) ** 2 * (3 - 2 * np.clip((r - (1 - weich * 2)) / (weich * 2), 0, 1))


def wolke(name, n, bild, feuer, saat):
    s = Stroemung((n, n, n))
    z, y, x = [(g - n / 2) / n for g in s.gitter]
    y0 = y + (0.04 if not feuer else 0.1)
    r = np.sqrt(x ** 2 + y0 ** 2 + z ** 2) + 1e-4
    grob = rauschfeld(s.form, n / 5, saat)
    kern = 1 / (1 + np.exp((r - (0.115 if not feuer else 0.09) * (1 + 0.32 * grob)) * 95))
    s.felder["dichte"] = kern * (0.75 + 0.35 * np.clip(rauschfeld(s.form, n / 9, saat + 1), -1, 2))
    s.felder["hitze"] = kern * (1.0 if feuer else 0.55)
    # Stoß nach außen, von Rauschen zerrissen
    stoss = n * (0.05 if not feuer else 0.034)
    for i, a in enumerate((z, y0, x)):
        s.u[i] += (a / r) * np.exp(-(r / 0.17) ** 2) * stoss * (1 + 0.75 * rauschfeld(s.form, n / 6, saat + 2)) \
            + rauschfeld(s.form, n / 7, saat + 4 + i) * np.exp(-(r / 0.2) ** 2) * stoss * 0.55
    zug = [rauschfeld(s.form, n / 3.5, saat + 20 + i) for i in range(3)]
    rahmen = []
    for bildnr in range(64):
        for _ in range(2):
            h = s.felder["hitze"]
            d = s.felder["dichte"]
            s.u[1] += (0.05 if feuer else 0.012) * n / 128 * h * 2.2 + 0.0016 * n / 128 * d
            # Feuer dehnt sich aus, solange es brennt
            quelle = (0.1 if feuer else 0.05) * np.exp(-bildnr / (9.0 if feuer else 5.0)) * np.clip(h, 0, 1)
            s.wirbel(0.3 if not feuer else 0.36)
            # Luftzug: ruhige, große Wirbel halten die Wolke in Bewegung
            for i in range(3):
                s.u[i] += zug[i] * np.clip(d, 0, 0.6) * (0.012 * n / 128)
            s.druck(quelle)
            s.tragen()
            for i in range(3):
                s.u[i] *= 0.988
            s.felder["hitze"] = np.clip(s.felder["hitze"] - (0.0048 if feuer else 0.05), 0, None) * (0.99 if feuer else 0.9)
            s.felder["dichte"] *= 0.9965 if feuer else 0.994
        d = s.felder["dichte"]
        alter = bildnr / 63
        # verweht zum Schluss: dünne Stellen zuerst
        d = np.clip(d - 0.16 * max(0.0, alter - 0.45) ** 1.3, 0, None) * (1 - max(0.0, alter - 0.7) / 0.3 * 0.9)
        ruß = np.clip(d - (s.felder["hitze"] * 1.1 if feuer else 0), 0, None) + d * (0.18 if feuer else 0)
        rahmen.append(sechs_wege(ruß if feuer else d, s.felder["hitze"] if feuer else None, (26.0 if feuer else 17.0) * 128 / n / 10, bild))
        if bildnr % 8 == 0:
            print(name, bildnr, "Dichte %.3f Hitze %.3f Deckung %.2f" % (d.max(), s.felder["hitze"].max(), rahmen[-1][6].max()), flush=True)
    maske = rand(bild)
    a = [folge([f[i] for f in rahmen], 8) for i in range(6)]
    deckung = folge([np.clip(f[6], 0, 1) * maske for f in rahmen], 8)
    glut = folge([f[7] * maske for f in rahmen], 8)
    oben = np.percentile(glut[:bild], 99.7) if feuer else 1.0
    glut = np.clip(glut / max(oben, 1e-4), 0, 1) ** 0.5
    acht = lambda k: (np.clip(np.stack(k, -1), 0, 1) * 255 + 0.5).astype(np.uint8)
    speichern(name + "_a", acht([a[0], a[1], a[2], deckung]))
    speichern(name + "_b", acht([a[3], a[4], a[5], glut]))


def schleier(name="schleier", n=512, bild=256):
    """Tinte in Wasser: dünne Fahnen, die sich eindrehen. Drei Spielarten in Rot, Grün und Blau."""
    kanaele = []
    for art in range(3):
        s = Stroemung((n, n))
        y, x = [(g - n / 2) / n for g in s.gitter]
        saat = 40 + art * 11
        r = np.sqrt(x ** 2 + (y + 0.12) ** 2)
        fein = rauschfeld(s.form, n / 16, saat)
        s.felder["d"] = (1 / (1 + np.exp((r - 0.07 * (1 + 0.5 * rauschfeld(s.form, n / 5, saat + 3))) * 160))) * (0.7 + 0.5 * np.clip(fein, -1, 1.5))
        for i in range(2):
            s.u[i] = rauschfeld(s.form, n / 5, saat + 5 + i, 2.4) * 2.6 * np.exp(-(r / 0.34) ** 2)
        s.u[0] += np.exp(-(r / 0.09) ** 2) * (5.2 - art * 0.8)
        rahmen = []
        for bildnr in range(64):
            for _ in range(3):
                s.u[0] += s.felder["d"] * 0.05
                s.wirbel(0.16)
                s.druck()
                s.tragen()
                s.u = [u * 0.995 for u in s.u]
            d = s.felder["d"]
            # feine Fäden betonen: Abweichung vom weichgezeichneten Bild
            faden = np.clip(d - ndimage.gaussian_filter(d, 7) * 0.62, 0, None)
            alter = bildnr / 63
            b = np.clip(faden * 1.15 + d * 0.28, 0, 1) * (1 - max(0, alter - 0.55) / 0.45) ** 1.2
            b = ndimage.zoom(ndimage.gaussian_filter(b, n / bild * 0.4)[::-1], bild / n, order=1, grid_mode=True, mode="nearest")
            rahmen.append(b * rand(bild))
        kanaele.append(folge(rahmen, 8))
        print(name, art, flush=True)
    speichern(name, (np.clip(np.stack(kanaele, -1), 0, 1) * 255 + 0.5).astype(np.uint8))


def speichern(name, feld):
    ZIEL.mkdir(parents=True, exist_ok=True)
    b = Image.fromarray(feld)
    b.save(ZIEL / f"{name}.webp", quality=92, method=6, exact=True, alpha_quality=95)
    import_schreiben(ZIEL / f"{name}.webp")
    print("→", name, b.size, (ZIEL / f"{name}.webp").stat().st_size // 1024, "kB", flush=True)


if __name__ == "__main__":
    wahl = sys.argv[1:] or ["rauch", "feuer", "schleier"]
    probe = "--probe" in wahl
    if "rauch" in wahl:
        wolke("rauch", 64 if probe else 128, 64 if probe else 256, False, 3)
    if "feuer" in wahl:
        wolke("feuer", 64 if probe else 128, 64 if probe else 256, True, 21)
    if "schleier" in wahl:
        schleier(n=256 if probe else 512, bild=64 if probe else 256)
