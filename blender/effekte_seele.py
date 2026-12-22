#!/usr/bin/env python3
"""Seelen aus Rauchfäden für den Seelenfaden: ganze Gestalten und schreiende Gesichter (spiel/assets/effekte/seele_*.webp).

    python3 blender/effekte_seele.py            beides
    python3 blender/effekte_seele.py gesicht    nur die Gesichter

Eine Gestalt wird als Höhenfeld gebaut (Schädel, Rippen, Glieder), beleuchtet und dann aus Fäden gewebt: Rauschen, das entlang der
Muskeln und nach unten gezogen wird (Linienintegral). Der Umriss franst entlang derselben Fäden aus. Kanäle:
  Rot  Licht auf den Fäden · Grün Deckung (auch die schwarzen Augenhöhlen und der Mund) · Blau Reihenfolge (0 löst sich zuletzt auf)
seele_gestalt: zwei Gestalten nebeneinander (je 1,2 × 2,4 m) · seele_gesicht: 2 × 2 Gesichter. Braucht numpy, scipy und pillow.
"""

from __future__ import annotations

import os
import sys

import numpy as np
from scipy import ndimage

sys.path.insert(0, os.path.dirname(__file__))
from effekte import glatt, speichern   # noqa: E402


def rauschbild(form, welle, saat, exponent=1.8):
    """Fraktales Rauschen um 0 (Streuung 1), welle = größte Länge in Bildpunkten."""
    z = np.random.default_rng(saat)
    f = np.fft.rfft2(z.standard_normal(form))
    k = np.hypot(np.fft.fftfreq(form[0])[:, None], np.fft.rfftfreq(form[1])[None])
    f *= 1 / np.maximum(k, 1 / welle) ** exponent
    r = np.fft.irfft2(f, form)
    return (r - r.mean()) / r.std()


def ziehen(bild, vx, vy, weit, einseitig=False, schwund=0.0):
    """Zieht ein Bild entlang des Felds (Linienintegral). einseitig: nur gegen den Strom gesammelt, das Bild weht mit ihm fort."""
    y0, x0 = np.mgrid[0:bild.shape[0], 0:bild.shape[1]].astype(float)
    summe = bild.copy()
    gewicht = np.ones_like(bild)
    for seite in ((-1,) if einseitig else (-1, 1)):
        x, y = x0.copy(), y0.copy()
        for i in range(weit):
            u = ndimage.map_coordinates(vx, (y, x), order=1, mode="nearest")
            v = ndimage.map_coordinates(vy, (y, x), order=1, mode="nearest")
            x += seite * u
            y += seite * v
            g = np.exp(-schwund * i / weit)
            summe += g * ndimage.map_coordinates(bild, (y, x), order=1, mode="constant")
            gewicht += g
    return summe / gewicht


def schaedel(u, v, z):
    """Höhe, Höhlen und Zeichnung eines ausgezehrten, schreienden Schädels; u, v von −1 bis 1 (v nach unten), Mitte zwischen den Augen."""
    schief = z.uniform(-0.10, 0.10)
    u = u + schief * v
    # Hirnschale, Jochbogen, langer aufgerissener Kiefer
    schale = 1 - (u / 0.70) ** 2 - ((v + 0.22) / 0.74) ** 2
    kiefer = 1 - (u / (0.50 - 0.10 * np.clip(v, 0, 1))) ** 2 - ((v - 0.50) / 0.86) ** 2
    h = np.maximum(np.sqrt(np.clip(schale, 0, 1)), 0.92 * np.sqrt(np.clip(kiefer, 0, 1)))
    seite = np.abs(u)
    stirn = np.exp(-((v + 0.24 - 0.10 * seite) / 0.09) ** 2) * glatt(0.66, 0.2, seite)
    joch = np.exp(-((v - 0.17 + 0.18 * seite) / 0.09) ** 2) * np.exp(-((seite - 0.46) / 0.17) ** 2)
    nase = np.exp(-(u / 0.075) ** 2) * glatt(-0.18, 0.12, v) * glatt(0.26, 0.10, v)
    wange = np.exp(-((v - 0.50) / 0.22) ** 2) * np.exp(-((seite - 0.42) / 0.13) ** 2)
    h = h + 0.20 * stirn + 0.24 * joch + 0.16 * nase - 0.34 * wange
    # Augen: schräg nach außen fallend, ungleich groß
    augen = np.zeros_like(u)
    for s in (-1, 1):
        g = z.uniform(0.88, 1.18)
        a, b = u - s * 0.285, v + 0.03 - z.uniform(-0.02, 0.03)
        c, d = np.cos(s * 0.35), np.sin(s * 0.35)
        a, b = a * c + b * d, -a * d + b * c
        augen = np.maximum(augen, glatt(1.12, 0.72, np.hypot(a / (0.185 * g), b / (0.165 * g))))
    nasenloch = glatt(1.1, 0.6, np.hypot(u / 0.085, (v - 0.255) / 0.075)) * 0.85
    lang = z.uniform(0.40, 0.50)
    breit = z.uniform(0.17, 0.235)
    unten = np.clip((v - 0.72) / lang, -1, 1)
    mund = glatt(1.10, 0.80, np.hypot((u + 0.05 * schief) / (breit * (1 + 0.18 * unten)), (v - 0.79) / lang))
    hoehlen = np.clip(augen + nasenloch + mund, 0, 1)
    rand = ndimage.gaussian_filter(hoehlen, 3.0)
    h = h + 0.16 * rand * (1 - hoehlen) - 0.75 * hoehlen
    innen = np.maximum(schale, kiefer) > 0
    return h * innen, hoehlen * innen, np.maximum(schale, kiefer)


def beleuchten(h, massstab):
    """Licht von oben links vorn und ein kräftiger Saum: h in Bildpunkten Tiefe."""
    gy, gx = np.gradient(ndimage.gaussian_filter(h, 0.8) * massstab)
    n = 1 / np.sqrt(1 + gx * gx + gy * gy)
    licht = np.clip((gx * -(-0.35) + gy * 0.62 + 0.66) * n, 0, 1)   # gy > 0: die Fläche steigt nach unten an, zeigt also nach oben
    saum = (1 - n) ** 1.4
    return licht, saum


def weben(h, hoehlen, innen, vx, vy, saat, massstab, fransen, fahne, faden=26):
    """Macht aus dem Höhenfeld Fäden. fransen: wie weit der Umriss aufreißt (Feld), fahne: Bildpunkte, die es nach unten weht."""
    form = h.shape
    z = np.random.default_rng(saat)
    korn = ndimage.gaussian_filter(z.standard_normal(form), 0.7)
    fein = ziehen(korn / korn.std(), vx, vy, faden)
    fein = np.clip(0.5 + fein / fein.std() * 0.27, 0, 1)
    grob = ziehen(rauschbild(form, 14, saat + 1, 1.2), vx, vy, faden * 2)
    grob = np.clip(0.5 + grob / grob.std() * 0.27, 0, 1)
    straehnen = glatt(0.30, 0.85, 0.45 * fein + 0.55 * grob)
    kern = glatt(-0.02, 0.10, innen - fransen * (grob * 0.75 + fein * 0.25))
    licht, saum = beleuchten(h, massstab)
    # Löcher im Gewebe: große Stellen sind schon verweht, dort bleiben nur die dichtesten Strähnen
    loch = glatt(-0.3, 1.5, ziehen(rauschbild(form, 60, saat + 2, 2.0), vx, vy, faden) * 1.6 + fransen * 1.4)
    dicht = glatt(0.10 + 0.55 * loch, 0.55 + 0.50 * loch, 0.45 * fein + 0.55 * grob)
    hell = (0.04 + 0.85 * licht ** 1.7 + 0.95 * saum) * (0.12 + 1.05 * dicht) * (1 - hoehlen) * kern
    # Fahne: was sich löst, weht als dünne Fäden mit dem Strom davon
    weht = ziehen(kern * (1 - hoehlen) * straehnen ** 2, vx, vy, fahne, True, 1.6)
    weht = weht * glatt(0.40, 0.95, 0.5 * fein + 0.5 * grob) * 2.6
    hell = np.maximum(hell, weht * (1 - hoehlen * kern))
    decke = np.clip(np.maximum(kern * (0.30 * (1 - 0.7 * loch) + 0.70 * dicht), weht * 0.7) + hoehlen * kern, 0, 1)
    hell = np.clip(hell - ndimage.gaussian_filter(hell, 5) * 0.12, 0, 1)
    return np.clip(hell * 1.12, 0, 1), decke, kern, straehnen


def saum_ab(a, rand):
    n, m = a.shape
    y, x = np.mgrid[0:n, 0:m]
    d = np.minimum(np.minimum(x, m - 1 - x), np.minimum(y, n - 1 - y))
    return a * glatt(0, rand, d)


def gesicht(n, saat):
    z = np.random.default_rng(saat)
    y, x = np.mgrid[0:n, 0:n] / n * 2 - 1
    u, v = x / 0.76, (y + 0.28) / 0.64
    u = u + 0.03 * rauschbild((n, n), n / 3, saat + 9, 2.2)
    h, hoehlen, innen = schaedel(u, v, z)
    # Fäden laufen vom Scheitel nach unten, um Augen und Mund herum
    gy, gx = np.gradient(ndimage.gaussian_filter(hoehlen, n / 60))
    vx = 0.55 * u * glatt(-0.9, 0.0, v) * 0.6 - 0.35 * u * glatt(0.2, 1.0, v) + 0.35 * rauschbild((n, n), n / 4, saat + 3, 2.4)
    vy = np.ones((n, n))
    vx += -gx * n * 0.10 * 0.6
    vy += -gy * n * 0.10 * 0.35
    l = np.hypot(vx, vy)
    vx, vy = vx / l, vy / l
    fransen = 0.10 + 0.22 * glatt(0.2, 1.4, v) + 0.32 * glatt(0.35, 0.8, np.abs(u))
    hell, decke, kern, str_ = weben(h, hoehlen, innen, vx, vy, saat, n * 0.30, fransen, int(n * 0.55), int(n / 20))
    ordnung = np.clip(0.55 * np.hypot(u, v * 0.8) + 0.45 * (1 - str_), 0, 1)
    return [saum_ab(k, n / 24) for k in (hell, decke)] + [ordnung]


def strecke(px, py, a, b, ra, rb):
    """Glied von a nach b: Anteil, Abstand geteilt durch den Radius, Richtung."""
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    t = np.clip(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy), 0, 1)
    d = np.hypot(px - ax - t * dx, py - ay - t * dy)
    l = np.hypot(dx, dy)
    return t, d / (ra + (rb - ra) * t), dx / l, dy / l


def gestalt(b, hoch, saat, glieder, kopf, neigung):
    """Ganze Gestalt, 1,2 m breit und 2,4 m hoch; Orte in Metern von oben Mitte. glieder: (a, b, Radius a, Radius b)."""
    z = np.random.default_rng(saat)
    y, x = np.mgrid[0:hoch, 0:b].astype(float)
    m = b / 1.2
    px, py = (x - b / 2) / m, y / m
    form = (hoch, b)
    px = px + 0.010 * rauschbild(form, b / 4, saat + 7, 2.2) * glatt(0.5, 1.2, py)
    h = np.zeros(form)
    innen = np.full(form, -1.0)
    vx, vy, gewicht = np.zeros(form), np.full(form, 0.15), np.full(form, 0.15)
    for a, e, ra, rb in glieder:
        t, d, dx, dy = strecke(px, py, a, e, ra, rb)
        r = ra + (rb - ra) * t
        h = np.maximum(h, np.sqrt(np.clip(1 - d * d, 0, 1)) * r)
        innen = np.maximum(innen, 1 - d * d)
        g = np.exp(-(d * 1.1) ** 2) + 1e-4
        nach_unten = 1 if dy > -0.2 else -1
        vx += g * dx * nach_unten
        vy += g * dy * nach_unten
        gewicht += g
    # Brustkorb: Rippenbögen, Schlüsselbein, eingefallener Bauch
    rx, ry = px / 0.17, (py - 0.60) / 0.21
    korb = glatt(1.15, 0.75, np.hypot(rx, ry))
    rippen = np.cos((py - 0.42 + 0.5 * px * px / 0.17) * 2 * np.pi / 0.062) * korb * glatt(0.05, 0.35, np.abs(rx))
    h += 0.013 * rippen - 0.03 * np.exp(-(px / 0.10) ** 2 - ((py - 0.93) / 0.12) ** 2)
    h -= 0.012 * np.exp(-(px / 0.014) ** 2) * korb
    kx, ky, kg = kopf
    c, s = np.cos(neigung), np.sin(neigung)
    u, v = (px - kx) / kg, (py - ky) / (kg * 1.12)
    u, v = u * c + v * s, -u * s + v * c
    hk, hoehlen, ik = schaedel(u, v, z)
    davor = glatt(-0.02, 0.06, ik)
    h = h * (1 - davor) + (0.07 + hk * kg * 0.9) * davor
    innen = np.maximum(innen, ik)
    vx = vx * (1 - davor) + (0.4 * u * gewicht) * davor
    vy = vy * (1 - davor) + gewicht * davor
    # Umrisse zerfließen nach unten: je tiefer, desto mehr nur noch Fäden
    vx = vx / gewicht + 0.32 * rauschbild(form, b / 3, saat + 3, 2.4) * (0.4 + 0.9 * glatt(0.7, 1.7, py))
    vy = vy / gewicht + 0.25
    l = np.hypot(vx, vy)
    vx, vy = vx / l, vy / l
    fransen = 0.22 + 1.0 * glatt(0.70, 1.45, py) - 0.12 * davor
    hell, decke, _, straehnen = weben(h, hoehlen, innen, vx, vy, saat, m * 1.0, fransen, int(b * 0.8), int(b / 18))
    matt = 1 - 0.65 * glatt(1.3, 2.3, py)
    ordnung = np.clip(0.62 * np.hypot(px * 1.3, py - 0.45) + 0.38 * (1 - straehnen), 0, 1)
    return [saum_ab(hell * matt, b / 20), saum_ab(decke * matt, b / 20), ordnung]


# Gestalt 1 greift nach oben und zur Seite, den Kopf in den Nacken geworfen; Gestalt 2 presst die Hände an den Kopf
def glieder(arme):
    rumpf = [((0, 0.36), (0, 0.47), 0.045, 0.06), ((-0.17, 0.47), (0.17, 0.47), 0.055, 0.055), ((-0.07, 0.50), (-0.05, 0.86), 0.115, 0.075),
        ((0.07, 0.50), (0.05, 0.86), 0.115, 0.075), ((0, 0.80), (0, 1.06), 0.085, 0.10)]
    beine = [((-0.07, 1.04), (-0.13, 1.46), 0.085, 0.05), ((-0.13, 1.46), (-0.06, 1.98), 0.05, 0.02), ((0.07, 1.04), (0.09, 1.48), 0.085, 0.05),
        ((0.09, 1.48), (0.17, 2.02), 0.05, 0.02)]
    return rumpf + beine + arme


def hand(ort, richtung, laenge=0.10, saat=0):
    z = np.random.default_rng(saat)
    aus = []
    for i in range(5):
        w = np.arctan2(richtung[1], richtung[0]) + (i - 2) * 0.27 + z.uniform(-0.06, 0.06)
        l = laenge * [0.75, 1.05, 1.15, 1.05, 0.8][i]
        mitte = (ort[0] + np.cos(w) * l * 0.55, ort[1] + np.sin(w) * l * 0.55)
        w += z.uniform(-0.3, 0.3)
        aus.append((ort, mitte, 0.017, 0.012))
        aus.append((mitte, (mitte[0] + np.cos(w) * l * 0.6, mitte[1] + np.sin(w) * l * 0.6), 0.012, 0.005))
    return aus


def alle_gestalten():
    greift = [((-0.18, 0.47), (-0.36, 0.66), 0.045, 0.034), ((-0.36, 0.66), (-0.44, 0.35), 0.034, 0.022), ((0.18, 0.47), (0.35, 0.36), 0.045, 0.034),
        ((0.35, 0.36), (0.41, 0.10 + 0.03), 0.034, 0.022)] + hand((-0.44, 0.35), (-0.1, -1), 0.11, 1) + hand((0.41, 0.15), (0.15, -1), 0.10, 2)
    presst = [((-0.18, 0.47), (-0.37, 0.60), 0.045, 0.034), ((-0.37, 0.60), (-0.175, 0.30), 0.034, 0.022), ((0.18, 0.47), (0.37, 0.62), 0.045, 0.034),
        ((0.37, 0.62), (0.18, 0.31), 0.034, 0.022)] + hand((-0.175, 0.30), (0.25, -1), 0.10, 3) + hand((0.18, 0.31), (-0.25, -1), 0.10, 4)
    return [gestalt(512, 1024, 5, glieder(greift), (0.02, 0.19, 0.17), 0.22), gestalt(512, 1024, 23, glieder(presst), (0.0, 0.205, 0.17), -0.12)]


if __name__ == "__main__":
    wahl = sys.argv[1:] or ["gestalt", "gesicht"]
    if "gestalt" in wahl:
        a, c = alle_gestalten()
        speichern("seele_gestalt", *[np.concatenate([p, q], 1) for p, q in zip(a, c)])
    if "gesicht" in wahl:
        g = [gesicht(512, s) for s in (3, 14, 27, 41)]
        speichern("seele_gesicht", *[np.concatenate([np.concatenate([g[0][k], g[1][k]], 1), np.concatenate([g[2][k], g[3][k]], 1)], 0) for k in range(3)])
