#!/usr/bin/env python3
"""Zifferblatt des Zeitfelds (magie/zeitboden.gdshader): vergoldetes Guilloché, wie in den Boden geätzt.

    python3 blender/effekte_zeit.py          spiel/assets/effekte/zeitblatt.webp

Rot/Grün Relief (Normale x/y), Blau Gold, Alpha das dunkle, geätzte Bett. Die Ringe (Minuterie, Ziffern, Guilloché, Räderwerk) liegen auf festen
Radien, der Shader dreht sie einzeln; die Zeiger zeichnet er selbst. Alles gerechnet, ohne fremde Vorlagen und Schriften.
"""

from __future__ import annotations

import numpy as np
from PIL import Image, ImageDraw

from effekte import glatt, rauschen, relief, speichern, weich

N = 2048
S = 2.2 / N        # weiche Kante, etwa ein Bildpunkt


def ring(r, radius, dicke):
    return glatt(dicke / 2 + S, dicke / 2 - S, np.abs(r - radius))


def ziffer(text, hoehe):
    """Römische Zahl aus Strichen: dicke Schäfte links, dünne rechts, feine Serifen. Maße in Bildpunkten."""
    h = hoehe
    dick, duenn, serif = h * 0.155, h * 0.05, h * 0.045
    breiten = {"I": h * 0.30, "V": h * 0.66, "X": h * 0.66}
    b = sum(breiten[c] for c in text)
    bild = Image.new("L", (int(b + h * 0.2), int(h * 1.1)), 0)
    z = ImageDraw.Draw(bild)
    x = h * 0.1
    o, u = h * 0.05, h * 1.05

    def schaft(xo, xu, d):
        z.polygon([(xo - d / 2, o), (xo + d / 2, o), (xu + d / 2, u), (xu - d / 2, u)], fill=255)

    def serife(xm, y, w):
        z.rectangle([xm - w / 2, y - serif / 2, xm + w / 2, y + serif / 2], fill=255)

    for c in text:
        w = breiten[c]
        m = x + w / 2
        if c == "I":
            schaft(m, m, dick)
            serife(m, o + serif / 2, w * 0.92)
            serife(m, u - serif / 2, w * 0.92)
        else:
            a, e = x + w * 0.2, x + w * 0.8
            if c == "V":
                schaft(a, m, dick)
                schaft(e, m, duenn)
            else:
                schaft(a, e, dick)
                schaft(e, a, duenn)
                serife(a, u - serif / 2, w * 0.4)
                serife(e, u - serif / 2, w * 0.4)
            serife(a, o + serif / 2, w * 0.4)
            serife(e, o + serif / 2, w * 0.4)
        x += w
    return bild


def zahnrad(x, y, cx, cy, radius, zaehne, speichen, dreh):
    """Rad als [Gold, Höhe]: Kranz mit Zähnen, geschwungene Speichen, Nabe."""
    dx, dy = x - cx, y - cy
    r = np.hypot(dx, dy)
    w = np.arctan2(dy, dx) + dreh
    aussen = radius * (0.95 + 0.05 * np.clip(np.sin(w * zaehne) * 4, -1, 1))
    voll = glatt(S, -S, r - aussen)
    kranz = voll * glatt(-S, S, r - radius * 0.80)
    nabe = glatt(S, -S, r - radius * 0.20) * glatt(-S, S, r - radius * 0.07)
    sp = glatt(S, -S, np.abs(np.sin((w + r / radius * 0.5) * speichen / 2)) * r - radius * 0.035) * glatt(S, -S, r - radius * 0.82) * glatt(-S, S, r - radius * 0.1)
    rille = 0.5 + 0.5 * np.cos((r / radius - 0.875) / 0.04 * np.pi)
    gold = np.maximum(np.maximum(kranz, nabe), sp)
    return voll, gold, gold * (0.8 + 0.2 * rille * kranz)


def zeitblatt():
    y, x = (np.mgrid[0:N, 0:N] - N / 2 + 0.5) / (N / 2)
    r = np.hypot(x, y)
    w = np.arctan2(x, -y)          # 0 oben, im Uhrzeigersinn
    grob = rauschen(N, 5, 91)
    fein = rauschen(N, 60, 92)
    gold = np.zeros((N, N))
    for rad, dicke in ((0.985, 0.012), (0.965, 0.003), (0.915, 0.004), (0.755, 0.004), (0.742, 0.009), (0.418, 0.010), (0.402, 0.003)):
        gold = np.maximum(gold, ring(r, rad, dicke))
    # Perlrand
    k = (w / (2 * np.pi) * 180 + 0.5) % 1 - 0.5
    gold = np.maximum(gold, glatt(0.0052, 0.0052 - S, np.hypot(k / 180 * 2 * np.pi * 0.975, r - 0.975)))
    # Minuterie: feine Striche, alle fünf Minuten ein Keil
    m = np.abs((w / (2 * np.pi) * 60 + 0.5) % 1 - 0.5) / 60 * 2 * np.pi * r
    f = np.abs((w / (2 * np.pi) * 12 + 0.5) % 1 - 0.5) / 12 * 2 * np.pi * r
    band = glatt(-S, S, r - 0.918) * glatt(S, -S, r - 0.962)
    gold = np.maximum(gold, glatt(0.0020 + S, 0.0020 - S, m) * band * glatt(-S, S, r - 0.935))
    gold = np.maximum(gold, glatt(S, -S, f - (r - 0.915) * 0.32) * band)
    # Ziffern, dazwischen Rauten
    ziffern = Image.new("L", (N, N), 0)
    for i, t in enumerate(["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]):
        b = ziffer(t, int(N / 2 * 0.118 * 2))
        b = b.resize((b.width // 2, b.height // 2), Image.LANCZOS)
        voll = Image.new("L", (N, N), 0)
        voll.paste(b, (N // 2 - b.width // 2, int(N / 2 * (1 - 0.835)) - b.height // 2))
        ziffern = Image.fromarray(np.maximum(np.asarray(ziffern), np.asarray(voll.rotate(-30 * i, Image.BICUBIC))))
    gold = np.maximum(gold, np.asarray(ziffern) / 255.0)
    h = np.abs((w / (2 * np.pi) * 12) % 1 - 0.5) / 12 * 2 * np.pi * r
    gold = np.maximum(gold, glatt(S, -S, h * 1.7 + np.abs(r - 0.835) - 0.016))
    # Guilloché: zwei gegenläufige Wellenscharen, die sich zu einer Rosette durchdringen
    t = (r - 0.42) / (0.735 - 0.42)
    innen = glatt(-S, S, r - 0.425) * glatt(S, -S, r - 0.735)
    g1 = np.sin(w * 72 + 5.5 * np.sin(t * np.pi * 3))
    g2 = np.sin(w * 72 - 5.5 * np.sin(t * np.pi * 3))
    linien = np.maximum(glatt(0.80, 0.97, g1), glatt(0.80, 0.97, g2))
    gold = np.maximum(gold, linien * innen * 0.75)
    hoehe = 0.35 + 0.12 * np.maximum(g1, g2) * innen
    # Räderwerk in der Mitte: ein großes Rad, drei kleine greifen von innen
    werk = glatt(S, -S, r - 0.398)
    gold *= 1 - werk
    hoehe = hoehe * (1 - werk) + werk * 0.12
    raeder = [(0, 0, 0.21, 48, 5, 0.0)]
    for i in range(3):
        a = np.pi * 2 * i / 3 + 0.5
        d = 0.21 + 0.085 - 0.008
        raeder.append((d * np.cos(a), d * np.sin(a), 0.085, 20, 3 + i % 2, i * 0.9 + 0.1))
    for cx, cy, rad, zaehne, speichen, dreh in raeder:
        voll, g, hr = zahnrad(x, y, cx, cy, rad, zaehne, speichen, dreh)
        gold = np.maximum(gold, g)
        hoehe = np.maximum(hoehe, hr * 0.8)
    hoehe = np.maximum(hoehe, gold * 0.62)
    # Alter: abgeriebene Stellen, das Gold ist nicht überall gleich dicht
    abrieb = glatt(0.20, 0.42, grob * 0.55 + fein * 0.45)
    gold = np.clip(gold * (0.35 + 0.65 * abrieb), 0, 1)
    bett = np.clip(weich(np.maximum(gold, 0), 9) * 1.3, 0, 1)
    rand = glatt(1.0, 0.985, r + (fein - 0.5) * 0.012)
    bett = np.clip(0.42 + 0.45 * bett + 0.25 * (fein - 0.5), 0, 1) * rand
    n = relief(weich(hoehe, 0.9) + (fein - 0.5) * 0.02, 26)
    speichern("zeitblatt", n[0], n[1], np.clip(gold, 0, 1) * rand, bett)


if __name__ == "__main__":
    zeitblatt()
