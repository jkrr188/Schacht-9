"""Falsche Räume der Zechenkolonie (maps/bunker/kolonie/): Herzkammer (der Raum lebt) und Riesenstube (man ist geschrumpft),
dazu der Türflügel und das Schild der Raumtür.

Herzkammer: Die Haut kleidet den ganzen Raum aus (Ursprung Raummitte am Boden, Maße KAMMER), der Eingang liegt bei +x.
Alles Fleischige trägt den eigenen Stoff „fleisch“, dafür setzt Godot den Shader fleisch.gdshader ein.
Riesenstube: Möbel in etwa 5,5-facher Größe; das Gesicht am Fenster hat seinen Ursprung in der Mitte des Augapfels.
Achsen wie überall im Bausatz: Blender x = Godot x, Blender −y = Godot +z (Vorderseite), z = oben.
"""

from __future__ import annotations

import math
import random

import bmesh
import bpy
from mathutils import Matrix, Vector, noise
from mathutils.bvhtree import BVHTree

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff, _drehmatrix

FLEISCH = Stoff("fleisch", (0.32, 0.06, 0.05), 0.4, eigen=True)
KNOCHEN = Stoff("knochen", (0.62, 0.52, 0.4), 0.55, eigen=True)
ADER = Stoff("leucht-ader", (1.0, 0.2, 0.05), 0.3, 0.0, 2.0)
KOKON = Stoff("glut", (1.0, 0.36, 0.1), 0.4, eigen=True)
KOKONHAUT = Stoff("glas-kokon", (0.42, 0.1, 0.05), 0.12, 0.0, 0.0, 0.2)
SCHATTEN = Stoff("dunkel", (0.01, 0.01, 0.012), 1.0)

# Raum der Herzkammer (Bauplatz Lohnbüro): halbe Länge (x), halbe Breite (y), Höhe; Tür in der Mitte der Seite +x
KAMMER = (7.7, 6.3, 4.6)
TUER = (2.1, 3.2)
HERZ_HOCH = 2.45   # Mitte des Herzens über dem Boden (Herzkammer.HERZ)


# --- Werkzeug für Gewachsenes ----------------------------------------------------------------------------------------

def _kugel_form(ort, radien, dreh=(0, 0, 0), stufen: int = 3) -> bmesh.types.BMesh:
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=stufen, radius=1.0)
    m = Matrix.Translation(Vector(ort)) @ _drehmatrix(dreh) @ Matrix.Diagonal((*radien, 1.0))
    bmesh.ops.transform(t, matrix=m, verts=t.verts)
    return t


def _glatt(punkte, teile: int) -> list[Vector]:
    """Catmull-Rom durch die Punkte, je Abschnitt teile Stücke (Punkte beliebiger Dimension als Tupel erlaubt)."""
    p = [Vector(q) for q in punkte]
    aus = []
    for i in range(len(p) - 1):
        a = p[i - 1] if i > 0 else p[i] * 2 - p[i + 1]
        d = p[i + 2] if i + 2 < len(p) else p[i + 1] * 2 - p[i]
        b, c = p[i], p[i + 1]
        for k in range(teile):
            u = k / teile
            aus.append(0.5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (-a + 3 * b - 3 * c + d) * u ** 3))
    aus.append(p[-1])
    return aus


def _schlauch_form(punkte, radien, seiten: int = 10, flach: float = 1.0, knubbel: float = 0.0, saat: float = 0.0,
                   hoch=(0, 0, 1)) -> bmesh.types.BMesh:
    """Schlauch entlang der Punkte mit eigenem Radius je Punkt. flach = Höhe zu Breite des Querschnitts (quer zu hoch),
    knubbel = Unruhe der Oberfläche (Anteil des Radius)."""
    p = [Vector(q) for q in punkte]
    t = bmesh.new()
    ringe = []
    vor = None
    for i, q in enumerate(p):
        tang = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
        if vor is None:
            h = Vector(hoch)
            if abs(tang.dot(h)) > 0.95:
                h = Vector((1, 0, 0))
            vor = (h - tang * h.dot(tang)).normalized()
        else:
            vor = (vor - tang * vor.dot(tang)).normalized()
        seit = tang.cross(vor).normalized()
        r = radien[i] if isinstance(radien, (list, tuple)) else radien
        ring = []
        for k in range(seiten):
            w = 2 * math.pi * k / seiten
            v = vor * math.cos(w) * flach + seit * math.sin(w)
            rr = r
            if knubbel:
                rr *= 1.0 + knubbel * noise.noise((q + v * r) * (0.9 / max(r, 0.05)) * 0.5 + Vector((saat, saat * 0.7, 0)))
            ring.append(t.verts.new(q + v * rr))
        ringe.append(ring)
    for a, b in zip(ringe, ringe[1:]):
        for k in range(seiten):
            t.faces.new((a[k], a[(k + 1) % seiten], b[(k + 1) % seiten], b[k]))
    t.faces.new(list(reversed(ringe[0])))
    t.faces.new(ringe[-1])
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    return t


def _schlauch(m: Modell, punkte, radien, s: Stoff, seiten: int = 10, flach: float = 1.0, knubbel: float = 0.0, saat: float = 0.0,
              hoch=(0, 0, 1)) -> None:
    m._einfuegen(_schlauch_form(punkte, radien, seiten, flach, knubbel, saat, hoch), s, Matrix.Identity(4))


def _verschmelzen(formen: list, voxel: float, glatt: int = 6, dreiecke: int = 3000, unruhe: float = 0.0, weite: float = 1.0) -> bmesh.types.BMesh:
    """Mehrere geschlossene Formen zu einer Haut verschmelzen (Voxel), glätten, mit Rauschen beulen und ausdünnen."""
    alle = bmesh.new()
    for f in formen:
        netz = bpy.data.meshes.new("_form")
        f.to_mesh(netz)
        f.free()
        alle.from_mesh(netz)
        bpy.data.meshes.remove(netz)
    netz = bpy.data.meshes.new("_haut")
    alle.to_mesh(netz)
    alle.free()
    o = bpy.data.objects.new("_haut", netz)
    bpy.context.scene.collection.objects.link(o)
    r = o.modifiers.new("r", "REMESH")
    r.mode = "VOXEL"
    r.voxel_size = voxel
    if glatt:
        g = o.modifiers.new("g", "SMOOTH")
        g.factor = 0.5
        g.iterations = glatt
    stand = o.evaluated_get(bpy.context.evaluated_depsgraph_get())
    fein = bpy.data.meshes.new_from_object(stand)
    bpy.data.objects.remove(o, do_unlink=True)
    if unruhe:
        for v in fein.vertices:
            v.co += v.normal * (noise.noise(v.co / weite) * unruhe + noise.noise(v.co * 2.3 / weite + Vector((7, 3, 1))) * unruhe * 0.4)
    o = bpy.data.objects.new("_haut2", fein)
    bpy.context.scene.collection.objects.link(o)
    zahl = sum(len(p.vertices) - 2 for p in fein.polygons)
    if zahl > dreiecke:
        d = o.modifiers.new("d", "DECIMATE")
        d.ratio = dreiecke / zahl
    ende = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    bpy.data.objects.remove(o, do_unlink=True)
    t = bmesh.new()
    t.from_mesh(ende)
    bpy.data.meshes.remove(ende)
    return t


def _kopie(t: bmesh.types.BMesh) -> bmesh.types.BMesh:
    netz = bpy.data.meshes.new("_kopie")
    t.to_mesh(netz)
    k = bmesh.new()
    k.from_mesh(netz)
    bpy.data.meshes.remove(netz)
    return k


# --- Herzkammer ------------------------------------------------------------------------------------------------------

RIPPEN_X = [6.0, 4.0, 2.0, 0.0, -2.0, -4.2, -6.3]   # wie Herzkammer.RIPPEN (herzkammer.gd)


def _kammer_abstand(q: Vector) -> float:
    """Abstand zur Innenhaut der Herzkammer (negativ = im Raum): Quader mit runden Kanten, Wülste zwischen den Rippen."""
    hx, hy, h = KAMMER
    rund = 1.45
    unten = max(0.0, 1.0 - q.z / 0.75)
    hoch = min(1.0, max(0.0, (q.z - 1.9) / 1.6))
    dick = 0.05 + 0.2 * unten * unten + 0.16 * hoch
    bx, by, oben = hx - dick, hy - dick, h - 0.12
    d = Vector((abs(q.x) - (bx - rund), abs(q.y) - (by - rund), max(q.z, 1.0) - (oben - rund)))
    aussen = Vector((max(d.x, 0), max(d.y, 0), max(d.z, 0))).length
    sd = aussen + min(max(d.x, d.y, d.z), 0.0) - rund
    stark = 0.05 + 0.2 * hoch
    beule = noise.noise(q * 0.75) * 1.0 + noise.noise(q * 1.7 + Vector((3, 9, 4))) * 0.5
    # Falten: Die Haut spannt sich über die Rippen und hängt dazwischen durch
    naechst = min(abs(q.x + 0.18 * noise.noise(q * 0.6) * 2.0 - x) for x in RIPPEN_X)
    falte = 0.11 * (0.35 + hoch) * math.cos(min(naechst, 1.0) * math.pi)
    return sd + beule * stark * 0.7 - falte * 0.8


def _auf_haut(p: Vector) -> Vector:
    hx, hy, h = KAMMER
    c = Vector((max(-hx + 2.6, min(hx - 2.6, p.x)), max(-hy + 2.6, min(hy - 2.6, p.y)), max(0.0, min(h - 2.0, p.z))))
    if p.z >= h - 0.01:
        c = Vector((c.x, c.y, 1.4))
    a, b = 0.0, 1.25
    for _ in range(26):
        u = (a + b) / 2
        if _kammer_abstand(c + (p - c) * u) < 0.0:
            a = u
        else:
            b = u
    return c + (p - c) * min(a, 1.0)


@modell
def herzkammer_haut():
    """Innenhaut der Herzkammer: Wände und Decke als gewachsene Höhle, die Tür bei +x bleibt frei und wird zum Maul
    (fleischiger Wulst mit Zähnen). Unter 2 m bleibt die Haut höchstens 0,3 m vor der Wand (Ecken: 0,9 m schräg)."""
    m = Modell("herzkammer_haut")
    hx, hy, h = KAMMER
    t = bmesh.new()
    ecken: dict = {}

    def ecke(p):
        k = (round(p[0], 3), round(p[1], 3), round(p[2], 3))
        if k not in ecken:
            ecken[k] = t.verts.new(_auf_haut(Vector(p)))
        return ecken[k]

    def reihe(a, b, n):
        return [a + (b - a) * i / n for i in range(n + 1)]

    xs, ys = reihe(-hx, hx, 32), reihe(-hy, hy, 26)
    zs = [0.0, 0.18, 0.45, 0.85, 1.3, 1.8, 2.3, 2.75, 3.2, 3.6, 4.0, 4.3, h]
    for s in (-1, 1):
        for i in range(len(xs) - 1):
            for k in range(len(zs) - 1):
                f = [(xs[i], s * hy, zs[k]), (xs[i + 1], s * hy, zs[k]), (xs[i + 1], s * hy, zs[k + 1]), (xs[i], s * hy, zs[k + 1])]
                t.faces.new([ecke(p) for p in f])
        for i in range(len(ys) - 1):
            for k in range(len(zs) - 1):
                if s > 0 and abs((ys[i] + ys[i + 1]) / 2) < TUER[0] + 0.05 and zs[k + 1] <= TUER[1] + 0.05:
                    continue
                f = [(s * hx, ys[i], zs[k]), (s * hx, ys[i + 1], zs[k]), (s * hx, ys[i + 1], zs[k + 1]), (s * hx, ys[i], zs[k + 1])]
                t.faces.new([ecke(p) for p in f])
    for i in range(len(xs) - 1):
        for j in range(len(ys) - 1):
            t.faces.new([ecke(p) for p in [(xs[i], ys[j], h), (xs[i + 1], ys[j], h), (xs[i + 1], ys[j + 1], h), (xs[i], ys[j + 1], h)]])
    # Flächen nach innen ausrichten
    for f in t.faces:
        f.normal_update()
        if f.normal.dot(Vector((0, 0, 1.8)) - f.calc_center_median()) < 0:
            f.normal_flip()
    m._einfuegen(t, FLEISCH, Matrix.Identity(4))
    # Maul um die Tür: zwei Wülste, dazwischen das Zahnfleisch
    b, th = TUER
    for versatz, r, s in ((0.0, 0.3, 1.0), (0.34, 0.24, 5.0)):
        weg = _glatt([(hx - 0.02 - versatz, -b - 0.36, -0.1), (hx - 0.04 - versatz, -b - 0.33, 1.2), (hx - 0.05 - versatz, -b - 0.3, 2.5),
                      (hx - 0.08 - versatz, -b - 0.12, th + 0.18), (hx - 0.12 - versatz, -b * 0.5, th + 0.36), (hx - 0.14 - versatz, 0, th + 0.42),
                      (hx - 0.12 - versatz, b * 0.5, th + 0.36), (hx - 0.08 - versatz, b + 0.12, th + 0.18), (hx - 0.05 - versatz, b + 0.3, 2.5),
                      (hx - 0.04 - versatz, b + 0.33, 1.2), (hx - 0.02 - versatz, b + 0.36, -0.1)], 4)
        _schlauch(m, weg, [r * (1.0 + 0.16 * math.sin(i * 1.3 + s)) for i in range(len(weg))], FLEISCH, 10, 1.0, 0.25, s, (1, 0, 0))
    # hinter dem Herzen (Wand bei −x) laufen dicke Adern sternförmig auseinander: Blickfang vom Eingang aus
    strahl = random.Random(21)
    for k in range(15):
        kurs = math.radians(k * 24 + strahl.uniform(-9, 9))
        lang = strahl.uniform(3.0, 6.0)
        q = Vector((math.cos(kurs), math.sin(kurs))) * 0.1
        weg = []
        for i in range(12):
            z = HERZ_HOCH + q.y
            if z < 0.05 or z > 4.1 or abs(q.x) > 5.6:
                break
            p = _auf_haut(Vector((-hx, q.x, z)))
            weg.append(p + Vector((0.03, 0, 0)))
            kurs += strahl.uniform(-0.4, 0.4)
            q += Vector((math.cos(kurs), math.sin(kurs))) * lang / 11
        n = len(weg)
        if n < 4:
            continue
        dick = strahl.uniform(0.15, 0.24)
        _schlauch(m, weg, [dick * (1 - 0.85 * i / (n - 1)) for i in range(n)], FLEISCH, 7, 1.0, 0.2, k)
        kern = [w + Vector((dick * (1 - 0.85 * i / (n - 1)) * 0.72, 0, 0)) for i, w in enumerate(weg)]
        _schlauch(m, kern, [max(0.004, dick * 0.36 * (1 - 1.25 * i / (n - 1))) for i in range(n)], ADER, 5)
    zufall = random.Random(4)
    for i in range(15):
        y = -b * 0.93 + i * (2 * b * 0.93) / 14 + zufall.uniform(-0.05, 0.05)
        lang = 0.42 + 0.26 * abs(math.sin(i * 1.9)) + (0.24 if i in (3, 11) else 0.0)
        oben = th + 0.34 - 0.10 * (y / b) ** 2
        x = hx - 0.3
        krumm = zufall.uniform(-0.05, 0.05)
        r = zufall.uniform(0.09, 0.125)
        _schlauch(m, _glatt([(x + 0.05, y, oben), (x - 0.03, y + krumm * 0.4, oben - lang * 0.45), (x + 0.04, y + krumm, oben - lang)], 3),
                  [r, r * 0.95, r * 0.9, r * 0.75, r * 0.55, r * 0.32, 0.006], KNOCHEN, 7)
    for s in (-1, 1):
        for i in range(6):
            z = 0.35 + i * 0.44 + zufall.uniform(-0.05, 0.05)
            lang = zufall.uniform(0.24, 0.36)
            r = zufall.uniform(0.06, 0.085)
            y = s * (b + 0.26)
            _schlauch(m, [(hx - 0.34, y, z), (hx - 0.4, y - s * lang * 0.5, z - 0.02), (hx - 0.38, y - s * lang, z - 0.07)],
                      [r, r * 0.75, 0.005], KNOCHEN, 6)
    m.fertig(verdeckung=0.7, weite=1.1, strahlen=28)


def _rippe(name: str, seite: float) -> None:
    """Halber Rippenbogen (seite = Vorzeichen von y): vom Rückgrat unter der Decke in weitem Bogen zur Wand und in den Boden, Kopf am
    Wirbel, nach vorn (+x) geneigt. Ursprung am Boden in der Raummitte."""
    m = Modell(name)
    a, hoch, z0 = 5.92, 3.92, 0.25
    p, r = [], []
    n = 32
    for i in range(n + 1):
        u = i / n
        w = math.pi / 2 * (1 - u) - u * 0.12
        c, s = max(0.0, math.cos(w)), math.sin(w)
        y = a * c ** 0.86
        z = z0 + hoch * (abs(s) ** 0.9 * (1 if s >= 0 else -1))
        x = 0.85 * math.sin(u * math.pi * 0.5) ** 1.5 - 0.1
        p.append((x, y * seite, z - 0.16 * math.exp(-(u / 0.06) ** 2)))
        r.append(0.105 + 0.1 * math.sin(math.pi * min(1, u * 1.1)) ** 1.5 + 0.1 * math.exp(-(u / 0.05) ** 2) + 0.07 * max(0, u - 0.86) / 0.14)
    _schlauch(m, p, r, KNOCHEN, 9, 1.45, 0.13, 2.0, (1, 0, 0))
    # Wulst aus Fleisch am Fuß, aus dem die Rippe kommt
    fuss = Vector(p[-1])
    m._einfuegen(_verschmelzen([_kugel_form((fuss.x, fuss.y, 0.0), (0.5, 0.4, 0.3)), _kugel_form((fuss.x - 0.35, fuss.y + seite * 0.1, 0.0), (0.5, 0.32, 0.2)),
                                _kugel_form((fuss.x, fuss.y, 0.25), (0.3, 0.26, 0.34))], 0.08, 3, 260, 0.05, 0.3), FLEISCH, Matrix.Identity(4))
    # Sehnen, mit denen die Rippe an der Haut hängt
    zufall = random.Random(2)
    for i in (5, 9, 13, 17):
        q = Vector(p[i])
        aussen = Vector((zufall.uniform(-0.5, 0.5), seite * (0.55 if i > 9 else 0.35), 0.55 if i <= 13 else 0.1))
        for s in (-1, 1):
            _schlauch(m, [q + Vector((s * 0.05, 0, 0)), q + aussen * 0.45 + Vector((s * 0.16, 0, -0.04)), q + aussen + Vector((s * 0.36, 0, 0))],
                      [0.07, 0.035, 0.09], FLEISCH, 6)
    m.fertig(verdeckung=0.6, weite=0.6, strahlen=24)


@modell
def herzkammer_rippe_n():
    """Halber Rippenbogen auf der Nordseite (Godot −z)."""
    _rippe("herzkammer_rippe_n", 1.0)


@modell
def herzkammer_rippe_s():
    """Halber Rippenbogen auf der Südseite (Godot +z)."""
    _rippe("herzkammer_rippe_s", -1.0)


@modell
def herzkammer_wirbel():
    """Ein Wirbel des Rückgrats (Achse längs x, 1,0 m lang), Dornfortsatz nach unten, Querfortsätze zu den Rippen."""
    m = Modell("herzkammer_wirbel")
    formen = [_kugel_form((0, 0, 0), (0.36, 0.3, 0.24)), _kugel_form((-0.24, 0, 0), (0.13, 0.35, 0.28)), _kugel_form((0.24, 0, 0), (0.13, 0.35, 0.28)),
              _schlauch_form([(0.0, 0, -0.1), (-0.06, 0, -0.36), (-0.2, 0, -0.62)], [0.17, 0.12, 0.03], 8),
              _schlauch_form([(0.0, 0.1, 0.02), (0.0, 0.45, 0.02), (0.08, 0.68, -0.05)], [0.17, 0.11, 0.09], 8),
              _schlauch_form([(0.0, -0.1, 0.02), (0.0, -0.45, 0.02), (0.08, -0.68, -0.05)], [0.17, 0.11, 0.09], 8)]
    m._einfuegen(_verschmelzen(formen, 0.045, 3, 620, 0.03, 0.2), KNOCHEN, Matrix.Identity(4))
    for s in (-1, 1):
        m._einfuegen(_kugel_form((s * 0.46, 0, 0.02), (0.14, 0.27, 0.21), stufen=2), FLEISCH, Matrix.Identity(4))
    m.fertig(verdeckung=0.7, boden=False, weite=0.5, strahlen=24)


def _herz_form() -> bmesh.types.BMesh:
    return _verschmelzen([
        _kugel_form((0.16, 0.08, -0.28), (0.74, 0.68, 1.12), (0, 14, 0)),        # linke Kammer mit Spitze
        _kugel_form((0.36, 0.0, -1.02), (0.36, 0.34, 0.5), (0, 24, 0)),
        _kugel_form((-0.36, -0.24, -0.1), (0.62, 0.52, 0.92), (0, 24, 10)),      # rechte Kammer davor
        _kugel_form((-0.66, 0.0, 0.62), (0.44, 0.42, 0.42)),                     # Vorhöfe
        _kugel_form((0.6, 0.2, 0.66), (0.42, 0.4, 0.36)),
        _kugel_form((0.7, -0.22, 0.56), (0.24, 0.2, 0.3), (0, 30, 0)),           # Herzohr
        _kugel_form((0.0, 0.0, 0.62), (0.62, 0.5, 0.46)),
        _schlauch_form([(-0.2, -0.36, 0.5), (-0.12, -0.36, 1.0), (0.14, -0.16, 1.36), (0.34, 0.1, 1.52)], [0.3, 0.27, 0.24, 0.24], 14),   # Lungenstamm
        _schlauch_form([(0.12, 0.05, 0.6), (0.06, 0.05, 1.1), (-0.08, 0.05, 1.62)], [0.34, 0.31, 0.29], 14),                                # Aorta
        _schlauch_form([(-0.74, 0.08, 0.7), (-0.72, 0.1, 1.2), (-0.62, 0.1, 1.56)], [0.24, 0.2, 0.2], 12),                                  # Hohlvene
    ], 0.055, 5, 3000, 0.05, 0.45)


@modell
def herzkammer_herz():
    """Das große Herz (2,9 m hoch, 2,0 m breit): Kammern, Vorhöfe, große Gefäße; Kranzadern leuchten (leucht-ader).
    Ursprung in der Mitte (schlägt durch Skalieren), Vorderseite −y."""
    m = Modell("herzkammer_herz")
    t = _herz_form()
    baum = BVHTree.FromBMesh(t)
    m._einfuegen(_kopie(t), FLEISCH, Matrix.Identity(4))
    t.free()

    def auf(w: float, z: float, tief: float = 0.02) -> Vector:
        """Punkt auf der Oberfläche in Höhe z, Winkel w (0 = vorn −y, 90 = +x)."""
        r = Vector((math.sin(math.radians(w)), -math.cos(math.radians(w)), 0))
        ort, n, _i, _d = baum.ray_cast(Vector((0.04, 0, z)) + r * 3.0, -r)
        return ort - n * tief if ort else Vector((0, 0, z))

    def ader(punkte, r0: float, r1: float, s: Stoff = ADER) -> None:
        weg = _glatt([(w, z, 0.0) for w, z in punkte], 4)
        p = [auf(q.x, q.y, 0.35 * r0) for q in weg]
        n = len(p) - 1
        _schlauch(m, p, [r0 + (r1 - r0) * i / n for i in range(n + 1)], s, 6, 1.0, 0.2, r0 * 40)

    # vordere Kranzader in der Furche mit Ästen, dazu die Ringfurche und Äste rundum
    ader([(12, 0.62), (16, 0.2), (26, -0.3), (34, -0.8), (40, -1.25)], 0.05, 0.016)
    ader([(16, 0.2), (42, -0.05), (62, -0.45), (74, -0.9)], 0.034, 0.01)
    ader([(26, -0.3), (54, -0.6), (62, -1.0)], 0.028, 0.009)
    ader([(20, 0.0), (-6, -0.2), (-26, -0.55), (-30, -0.85)], 0.03, 0.009)
    ader([(30, -0.55), (6, -0.75), (-8, -0.95)], 0.024, 0.008)
    ader([(12, 0.62), (-26, 0.42), (-60, 0.3), (-100, 0.3), (-150, 0.36)], 0.046, 0.02)
    ader([(-40, 0.38), (-48, 0.0), (-44, -0.4), (-38, -0.66)], 0.03, 0.009)
    ader([(-80, 0.3), (-86, -0.15), (-74, -0.6)], 0.028, 0.009)
    ader([(12, 0.62), (52, 0.42), (90, 0.36), (140, 0.36)], 0.042, 0.02)
    ader([(86, 0.36), (92, -0.1), (98, -0.6), (86, -1.05)], 0.032, 0.009)
    ader([(180, 0.4), (176, 0.0), (168, -0.5), (150, -1.0)], 0.038, 0.01)
    ader([(176, 0.0), (206, -0.3), (220, -0.65)], 0.026, 0.008)
    m.fertig(verdeckung=0.55, boden=False, weite=0.5, strahlen=28)


@modell
def herzkammer_straenge():
    """Stränge, an denen das Herz hängt (Ursprung = Mitte des Herzens): Gefäße, die sich unter der Decke (z = 1,75) in
    Wurzeln teilen, und Sehnen zu den Rippen links und rechts. Alles über 2,2 m, der Weg darunter bleibt frei."""
    m = Modell("herzkammer_straenge")
    zufall = random.Random(11)
    decke = 1.72
    staemme = [((-0.08, 0.05, 1.45), 0.29, (-0.3, 0.1)), ((0.34, 0.1, 1.42), 0.24, (0.7, 0.35)), ((-0.62, 0.1, 1.4), 0.2, (-0.95, -0.15))]
    for (x, y, z), r, (zx, zy) in staemme:
        _schlauch(m, _glatt([(x, y, z - 0.15), (x * 1.05, y, z + 0.12), (zx, zy, decke + 0.05)], 3), [r, r, r * 1.02, r * 1.05, r * 1.15, r * 1.3, r * 1.6], FLEISCH, 10,
                  1.0, 0.25, x)
        for k in range(5):
            w = math.radians(k * 72 + zufall.uniform(-22, 22))
            lang = zufall.uniform(1.2, 2.3)
            e = Vector((zx + math.cos(w) * lang, zy + math.sin(w) * lang, decke + 0.04))
            mitte = Vector((zx + math.cos(w + 0.3) * lang * 0.5, zy + math.sin(w + 0.3) * lang * 0.5, decke - 0.06))
            _schlauch(m, _glatt([(zx, zy, decke - 0.05), mitte, e], 4), [r * (0.85 - 0.75 * i / 8) for i in range(9)], FLEISCH, 7, 1.0, 0.3, k + r)
    # Sehnen: vom Herzen zu den Seiten, straff, mit Ansatz
    for x, y, z, ex, ey, ez in [(-0.8, 0.1, 0.75, -1.5, 5.2, 0.7), (0.85, 0.15, 0.7, 1.5, 5.3, 0.55), (-0.7, -0.2, 0.55, -1.7, -5.2, 0.8), (0.8, -0.25, 0.7, 1.4, -5.3, 0.5),
                                (-0.5, 0.35, 0.3, -0.9, 3.3, 1.5), (0.6, -0.3, 0.35, 0.4, -3.4, 1.5), (-0.45, 0.4, 0.9, -3.6, 1.6, 1.3), (-0.5, -0.3, 0.9, -3.6, -1.8, 1.3)]:
        a, b = Vector((x, y, z)), Vector((ex, ey, ez))
        weg = [a + (b - a) * u + Vector((0, 0, -0.16 * 4 * u * (1 - u))) for u in (0.0, 0.12, 0.3, 0.5, 0.7, 0.88, 1.0)]
        _schlauch(m, weg, [0.17, 0.085, 0.05, 0.042, 0.052, 0.095, 0.2], FLEISCH, 7, 1.0, 0.2, ex)
    m.fertig(verdeckung=0.6, boden=False, weite=0.6, strahlen=24)


@modell
def herzkammer_wurzel():
    """Wurzelstock unter dem Herzen (Ursprung am Boden): Hügel aus Fleisch, Wurzeln laufen flach über den Boden, nach +x
    (zum Bodengitter) kurz; in der Mitte eine glühende Spalte, ringsum Dornen."""
    m = Modell("herzkammer_wurzel")
    zufall = random.Random(7)
    formen = [_kugel_form((0, 0, -0.12), (1.0, 1.0, 0.5)), _kugel_form((0.3, 0.4, 0.0), (0.5, 0.45, 0.42)), _kugel_form((-0.4, 0.2, 0.0), (0.5, 0.5, 0.5)),
              _kugel_form((0.05, -0.5, 0.0), (0.55, 0.42, 0.4))]
    for k in range(13):
        w = k * 360 / 13 + zufall.uniform(-9, 9)
        nah = abs((w + 180) % 360 - 180)
        lang = 2.3 if nah < 40 else (3.0 if nah < 70 else zufall.uniform(3.4, 4.6))
        p = []
        kurs = math.radians(w)
        q = Vector((math.cos(kurs) * 0.5, math.sin(kurs) * 0.5, 0.14))
        stufen = 7
        for i in range(stufen + 1):
            p.append(q.copy())
            kurs += zufall.uniform(-0.28, 0.28)
            q += Vector((math.cos(kurs), math.sin(kurs), 0)) * (lang / stufen)
            q.z = 0.14 * (1 - (i + 1) / stufen) - 0.02
        q0 = [0.24, 0.19, 0.155, 0.13, 0.105, 0.085, 0.06, 0.03]
        formen.append(_schlauch_form(p, q0, 8, 0.9))
        if k % 2 == 0:
            a = p[3 + k % 3]
            ast = kurs + (1.0 if k % 4 else -1.0)
            formen.append(_schlauch_form([a, a + Vector((math.cos(ast), math.sin(ast), 0)) * 0.6, a + Vector((math.cos(ast + 0.3), math.sin(ast + 0.3), 0)) * 1.2],
                                         [0.1, 0.07, 0.02], 7))
    haut = _verschmelzen(formen, 0.06, 3, 3800, 0.035, 0.3)
    # unter dem Boden abschneiden
    bmesh.ops.bisect_plane(haut, geom=list(haut.verts) + list(haut.edges) + list(haut.faces), plane_co=(0, 0, -0.03), plane_no=(0, 0, 1), clear_inner=True)
    bmesh.ops.dissolve_degenerate(haut, edges=list(haut.edges), dist=0.004)
    m._einfuegen(haut, FLEISCH, Matrix.Identity(4))
    for k in range(9):
        w = math.radians(k * 40 + zufall.uniform(-10, 10))
        r = zufall.uniform(0.72, 0.95)
        fuss = Vector((math.cos(w) * r, math.sin(w) * r, 0.1))
        lang = zufall.uniform(0.55, 1.15)
        innen = Vector((-math.cos(w), -math.sin(w), 0))
        dick = zufall.uniform(0.075, 0.12)
        _schlauch(m, _glatt([fuss, fuss - innen * 0.16 + Vector((0, 0, lang * 0.55)), fuss + innen * 0.14 + Vector((0, 0, lang))], 3),
                  [dick, dick, dick * 0.9, dick * 0.75, dick * 0.55, dick * 0.3, 0.005], KNOCHEN, 7)
    m._einfuegen(_kugel_form((0, 0, 0.27), (0.42, 0.2, 0.16), (0, 0, 60), 2), ADER, Matrix.Identity(4))
    m.fertig(verdeckung=0.7, weite=0.5, strahlen=24)


@modell
def herzkammer_dorn():
    """Dornengruppe am Fuß der Wand (Ursprung an der Wand, Vorderseite −y): fünf gebogene Knochensporne aus einem Wulst."""
    m = Modell("herzkammer_dorn")
    zufall = random.Random(3)
    m._einfuegen(_verschmelzen([_kugel_form((0, 0.05, 0.05), (0.75, 0.38, 0.34)), _kugel_form((-0.45, 0.1, 0.0), (0.4, 0.3, 0.26)),
                                _kugel_form((0.5, 0.1, 0.02), (0.4, 0.28, 0.24))], 0.06, 3, 420, 0.05, 0.3), FLEISCH, Matrix.Identity(4))
    for x, lang, neig, r in [(-0.5, 0.8, -0.3, 0.085), (-0.22, 1.25, -0.12, 0.12), (0.08, 1.75, 0.02, 0.15), (0.36, 1.1, 0.16, 0.11), (0.62, 0.62, 0.34, 0.075)]:
        y = -0.1 + zufall.uniform(-0.05, 0.05)
        _schlauch(m, _glatt([(x, y, 0.08), (x + neig * 0.5, y - 0.12, lang * 0.5), (x + neig * 1.1, y + 0.12, lang)], 4),
                  [r, r, r * 0.95, r * 0.88, r * 0.76, r * 0.6, r * 0.42, r * 0.22, 0.006], KNOCHEN, 8, 1.0, 0.12, x)
    m.fertig(verdeckung=0.7, weite=0.5, strahlen=24)


@modell
def herzkammer_kokon():
    """Kokon an der Wand (Ursprung an der Wand am Boden, Vorderseite −y, 2,7 m hoch): glühender Sack, darin als Schatten
    eine zusammengesunkene Gestalt, davor eine dünne Haut; oben und unten mit Strängen verwachsen."""
    m = Modell("herzkammer_kokon")
    mitte = Vector((0, 0.02, 1.5))
    m._einfuegen(_kugel_form(mitte + Vector((0, 0.06, 0)), (0.56, 0.34, 1.0)), KOKON, Matrix.Identity(4))
    # Gestalt: Kopf gesenkt, Arme verschränkt, Knie angezogen
    koerper = _verschmelzen([_kugel_form((0.02, -0.36, 2.06), (0.13, 0.13, 0.17)), _kugel_form((0, -0.34, 1.72), (0.25, 0.1, 0.26)), _kugel_form((0, -0.36, 1.4), (0.18, 0.1, 0.25)),
                             _schlauch_form([(-0.25, -0.35, 1.82), (-0.33, -0.38, 1.5), (-0.1, -0.44, 1.38)], [0.07, 0.06, 0.05], 8),
                             _schlauch_form([(0.25, -0.35, 1.82), (0.34, -0.38, 1.55), (0.12, -0.44, 1.5)], [0.07, 0.06, 0.05], 8),
                             _schlauch_form([(-0.1, -0.36, 1.22), (-0.2, -0.42, 0.95), (-0.12, -0.36, 0.66)], [0.1, 0.08, 0.06], 8),
                             _schlauch_form([(0.1, -0.36, 1.22), (0.19, -0.44, 1.02), (0.13, -0.36, 0.7)], [0.1, 0.08, 0.06], 8)], 0.035, 3, 700)
    m._einfuegen(koerper, SCHATTEN, Matrix.Identity(4))
    m._einfuegen(_verschmelzen([_kugel_form(mitte, (0.68, 0.56, 1.14)), _kugel_form((0.05, 0, 0.75), (0.45, 0.42, 0.5))], 0.07, 4, 900, 0.05, 0.4), KOKONHAUT, Matrix.Identity(4))
    # Rahmen aus Strängen
    for s in (-1, 1):
        _schlauch(m, _glatt([(s * 0.2, 0.0, 0.0), (s * 0.62, -0.3, 0.5), (s * 0.72, -0.36, 1.3), (s * 0.6, -0.34, 2.1), (s * 0.2, -0.1, 2.75), (s * 0.3, 0.1, 3.3)], 3),
                  [0.2, 0.18, 0.15, 0.12, 0.11, 0.1, 0.1, 0.1, 0.11, 0.12, 0.12, 0.12, 0.13, 0.15, 0.17, 0.2], FLEISCH, 8, 1.0, 0.25, s)
        _schlauch(m, _glatt([(s * 0.66, -0.36, 1.6), (s * 0.3, -0.62, 1.32 + s * 0.12), (-s * 0.35, -0.6, 0.9 + s * 0.1), (-s * 0.66, -0.3, 0.7)], 3),
                  [0.07, 0.05, 0.04, 0.035, 0.03, 0.03, 0.035, 0.04, 0.05, 0.07], FLEISCH, 6, 1.0, 0.25, s * 3)
    _schlauch(m, _glatt([(-0.6, -0.3, 2.3), (-0.1, -0.56, 2.42), (0.6, -0.3, 2.2)], 4), [0.09, 0.07, 0.06, 0.055, 0.055, 0.06, 0.065, 0.075, 0.09], FLEISCH, 6, 1.0, 0.25, 9)
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=20)


# --- Riesenstube -----------------------------------------------------------------------------------------------------

R_HOLZ = Stoff("holz-riese", (0.37, 0.225, 0.135), 0.5)
R_HOLZ_DUNKEL = Stoff("holz-riesedunkel", (0.27, 0.16, 0.1), 0.45)
R_HOLZ_HELL = Stoff("holz-riesehell", (0.6, 0.43, 0.28), 0.55)
R_LEISTE = Stoff("farbe-leiste", (0.3, 0.185, 0.12), 0.42)      # wie Riesenstube.leiste()
R_LEDER = Stoff("leder-stiefel", (0.2, 0.145, 0.115), 0.5)
R_SOHLE = Stoff("gummi-sohle", (0.1, 0.095, 0.09), 0.9)
R_KAPPE = Stoff("stahl-kappe", (0.55, 0.53, 0.5), 0.45, 0.85)
R_EMAIL = Stoff("email-blau", (0.15, 0.25, 0.34), 0.18)
R_EMAIL_WEISS = Stoff("email-weiss", (0.6, 0.57, 0.5), 0.2)
R_ROST = Stoff("farbe-abplatzer", (0.1, 0.055, 0.035), 0.9)
R_GUSS = Stoff("farbe-guss", (0.13, 0.125, 0.125), 0.42)
R_NICKEL = Stoff("chrom-nickel", (0.5, 0.48, 0.44), 0.3, 0.9)
R_MESSING = Stoff("messing", (0.55, 0.4, 0.17), 0.32, 0.95)
R_OFENGLUT = Stoff("leucht-ofen", (1.0, 0.36, 0.08), 0.3, 0.0, 2.2)
R_SCHIRM = Stoff("leucht-schirm", (1.0, 0.72, 0.38), 0.3, 0.0, 2.2)
R_MAUS = Stoff("leucht-maus", (1.0, 0.16, 0.06), 0.3, 0.0, 2.6)
R_RAHMEN = Stoff("lack-rahmen", (0.45, 0.42, 0.34), 0.55, 0.05)
R_TUCH = Stoff("tuch", (0.8, 0.76, 0.68), 0.95, eigen=True)
R_VORHANG = Stoff("vorhang", (0.24, 0.05, 0.05), 0.95, eigen=True)
R_HAUT = Stoff("haut", (0.62, 0.46, 0.4), 0.55, eigen=True)
R_LIDRAND = Stoff("farbe-lidrand", (0.36, 0.12, 0.1), 0.2)
R_WIMPER = Stoff("dunkel-wimper", (0.012, 0.01, 0.01), 0.6)
R_AUGE = Stoff("auge", (0.85, 0.82, 0.76), 0.08, eigen=True)

TISCH = (5.6, 8.8, 4.2)        # Breite (x), Länge (y), Höhe bis Oberkante; dieselben Zahlen in Riesenstube.TISCH
AUGE = 1.5                     # Halbmesser des Augapfels


@modell
def riesentisch():
    """Küchentisch in Riesengröße (TISCH): gedrechselte Beine an den Ecken, Zarge mit Schublade nach −y (Norden), Platte
    aus Bohlen. Man läuft darunter hindurch: lichte Höhe 3,3 m unter der Zarge."""
    m = Modell("riesentisch")
    b, l, h = TISCH
    bx, by = b / 2 - 0.42, l / 2 - 0.5
    for i in range(6):
        x = -b / 2 + (i + 0.5) * b / 6
        m.kasten((b / 6 - 0.012, l, 0.2), (x, 0, h - 0.2), R_HOLZ if i % 2 else R_HOLZ_HELL, 0.03, boden=True)
    for s in (-1, 1):
        m.kasten((0.16, 2 * by, 0.62), (s * bx, 0, h - 0.84), R_HOLZ_DUNKEL, 0.02, boden=True)
        m.kasten((2 * bx, 0.16, 0.62), (0, s * by, h - 0.84), R_HOLZ_DUNKEL, 0.02, boden=True)
        for t in (-1, 1):
            o = (s * bx, t * by, 0)
            m.kasten((0.46, 0.46, 1.05), (o[0], o[1], h - 1.25), R_HOLZ, 0.03, boden=True)
            m.drehteil([(0.0, 0.0), (0.17, 0.0), (0.2, 0.06), (0.17, 0.16), (0.125, 0.3), (0.15, 0.7), (0.2, 1.5), (0.225, 2.05), (0.2, 2.32), (0.13, 2.42),
                        (0.13, 2.48), (0.235, 2.56), (0.235, 2.64), (0.14, 2.72), (0.14, 2.78), (0.22, 2.95), (0.0, 2.96)], o, R_HOLZ, 18)
    # Unterzüge und Schublade
    for y in (-l * 0.18, l * 0.18):
        m.kasten((2 * bx, 0.2, 0.22), (0, y, h - 0.42), R_HOLZ_DUNKEL, 0.02, boden=True)
    m.kasten((2.3, 0.1, 0.5), (0, -by - 0.08, h - 0.78), R_HOLZ, 0.03, boden=True)
    m.drehteil([(0.0, 0.0), (0.05, 0.0), (0.05, 0.08), (0.13, 0.14), (0.15, 0.22), (0.1, 0.29), (0.0, 0.3)], (0, -by - 0.13, h - 0.53), R_MESSING, 14, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.7, weite=0.9, strahlen=24)


@modell
def riesentischtuch():
    """Tischdecke über dem Riesentisch: Überhang rundum mit Falten, Zipfel an den Ecken, Bogenkante (Ursprung wie der
    Tisch, Boden Mitte). Das Karo legt Godot auf (eigener Stoff „tuch“)."""
    m = Modell("riesentischtuch")
    b, l, h = TISCH
    hx, hy = b / 2 + 0.05, l / 2 + 0.05
    ueber = 0.86
    t = bmesh.new()
    # Umlauf der Kante: Punkte mit Richtung nach außen, an den Ecken fächert die Decke auf
    umlauf = []

    def gerade(p, q, r):
        n = int((Vector(q) - Vector(p)).length / 0.16)
        for i in range(n):
            u = i / n
            umlauf.append((p[0] + (q[0] - p[0]) * u, p[1] + (q[1] - p[1]) * u, r[0], r[1], 0.0))

    def ecke(x, y, w0):
        for i in range(10):
            u = i / 10
            w = math.radians(w0 + 90 * u)
            umlauf.append((x, y, math.cos(w), math.sin(w), math.sin(u * math.pi)))

    gerade((hx, -hy), (hx, hy), (1, 0))
    ecke(hx, hy, 0)
    gerade((hx, hy), (-hx, hy), (0, 1))
    ecke(-hx, hy, 90)
    gerade((-hx, hy), (-hx, -hy), (-1, 0))
    ecke(-hx, -hy, 180)
    gerade((-hx, -hy), (hx, -hy), (0, -1))
    ecke(hx, -hy, 270)
    stufen = [(-0.35, 0.0), (0.0, 0.0), (0.03, 0.05), (0.05, 0.2), (0.07, 0.45), (0.09, 0.72), (0.1, 1.0)]
    reihen = []
    for i, (x, y, rx, ry, e) in enumerate(umlauf):
        welle = math.sin(i * 0.62 + 0.8 * math.sin(i * 0.13)) * 0.5 + math.sin(i * 0.29 + 1.0) * 0.5
        lang = ueber * (1.0 + 0.42 * e ** 0.8) + 0.05 * math.sin(i * 0.17) + 0.035 * abs(math.sin(i * 1.571))
        r = []
        for aus, tief in stufen:
            if tief == 0.0:
                r.append(t.verts.new((x + rx * aus, y + ry * aus, h + 0.012 + (0.0 if aus < 0 else -0.004))))
                continue
            a = aus + (0.05 + 0.13 * tief) * (0.5 + 0.5 * welle) * tief ** 0.5 + 0.12 * e * tief
            r.append(t.verts.new((x + rx * a, y + ry * a, h - tief * lang)))
        reihen.append(r)
    for i in range(len(reihen)):
        p, q = reihen[i], reihen[(i + 1) % len(reihen)]
        for k in range(len(stufen) - 1):
            if (p[k].co - q[k].co).length < 1e-5 and (p[k + 1].co - q[k + 1].co).length < 1e-5:
                continue
            if (p[k].co - q[k].co).length < 1e-5:
                t.faces.new((p[k], q[k + 1], p[k + 1]))
            else:
                t.faces.new((p[k], q[k], q[k + 1], p[k + 1]))
    m._einfuegen(t, R_TUCH, Matrix.Identity(4))
    m.fertig(verdeckung=0.5, boden=False, weite=0.5, strahlen=20)


@modell
def riesenstuhl():
    """Bauernstuhl in Riesengröße (2,5 m breit, Sitz 2,55 m hoch, Lehne bis 5,3 m, Front nach −y): Man läuft zwischen
    den Beinen durch (lichte Höhe 2,25 m)."""
    m = Modell("riesenstuhl")
    m.polster((2.5, 2.45, 0.24), (0, 0, 2.36), R_HOLZ_HELL, 9.0, 5)
    for x in (-0.95, 0.95):
        m.drehteil([(0.0, 0.0), (0.115, 0.0), (0.13, 0.05), (0.1, 0.5), (0.15, 1.5), (0.17, 1.9), (0.11, 2.02), (0.17, 2.12), (0.17, 2.4), (0.0, 2.4)], (x, -0.92, 0), R_HOLZ, 14, dreh=(-2, 0, 0))
        _schlauch(m, _glatt([(x * 0.98, 1.12, 0.0), (x * 0.97, 1.0, 1.3), (x * 0.96, 0.98, 2.4), (x * 1.0, 1.1, 3.6), (x * 1.04, 1.42, 5.15)], 3),
                  [0.12, 0.125, 0.13, 0.135, 0.14, 0.15, 0.15, 0.145, 0.14, 0.13, 0.125, 0.12, 0.11], R_HOLZ, 10)
        m.kasten((0.14, 1.9, 0.2), (x, 0.05, 2.1), R_HOLZ, 0.03, boden=True)
    for y in (-0.92, 0.98):
        m.kasten((1.9, 0.14, 0.2), (0, y, 2.1), R_HOLZ, 0.03, boden=True)
    # Lehne: geschwungene Querbretter, oben ein breites mit Griffloch
    for z, y, hoch in ((3.25, 1.07, 0.26), (3.95, 1.17, 0.26)):
        m.kasten((2.0, 0.1, hoch), (0, y, z), R_HOLZ, 0.03, dreh=(-9, 0, 0))
    umriss = [(-1.12, -0.32), (1.12, -0.32), (1.16, 0.1), (0.85, 0.34), (0.35, 0.44), (0.0, 0.47), (-0.35, 0.44), (-0.85, 0.34), (-1.16, 0.1)]
    m.platte(umriss, 0.13, (0, 1.42, 4.86), R_HOLZ_HELL, dreh=(81, 0, 0), fase=0.03)
    m.fertig(verdeckung=0.7, weite=0.7, strahlen=24)


@modell
def riesenstiefel():
    """Grubenstiefel in Riesengröße (2,5 m hoch, 1,95 m lang, Spitze nach −y): Leder mit Falten, Stahlkappe, genagelte
    Sohle, Schnürung mit Ösen; der Schaft ist oben offen und dunkel."""
    m = Modell("riesenstiefel")
    formen = [_kugel_form((0, -0.62, 0.42), (0.37, 0.56, 0.34)), _kugel_form((0, -0.2, 0.5), (0.36, 0.6, 0.42)), _kugel_form((0, 0.36, 0.48), (0.35, 0.42, 0.42)),
              _schlauch_form([(0, 0.24, 0.45), (0, 0.3, 0.95), (0, 0.34, 1.35), (0, 0.36, 1.85), (0, 0.34, 2.36)], [0.37, 0.36, 0.385, 0.42, 0.435], 20, 1.08),
              _schlauch_form([(0, -0.48, 0.62), (0, -0.12, 0.98), (0, 0.14, 1.3)], [0.24, 0.27, 0.27], 14)]
    for z, y, r in ((0.86, 0.2, 0.40), (1.04, 0.25, 0.405), (1.24, 0.3, 0.41), (1.62, 0.34, 0.425)):
        ring = [(math.cos(w) * r, y + math.sin(w) * r * 1.08, z + 0.07 * math.sin(w * 2 + z * 9)) for w in [i * math.tau / 18 for i in range(19)]]
        formen.append(_schlauch_form(ring, 0.05, 7))
    m._einfuegen(_verschmelzen(formen, 0.05, 4, 1900, 0.03, 0.3), R_LEDER, Matrix.Identity(4))
    # Kappe, Fersenleder, Sohle mit Absatz und Nägeln
    m._einfuegen(_kugel_form((0, -0.72, 0.36), (0.4, 0.5, 0.36), stufen=2), R_KAPPE, Matrix.Identity(4))
    umriss = []
    for i in range(28):
        w = i * math.tau / 28
        c, s = math.cos(w), math.sin(w)
        umriss.append((0.43 * c * (1.0 - 0.16 * max(0, s) * 1.0 - 0.10 * math.exp(-((s - 0.25) / 0.25) ** 2)), -0.22 + 1.02 * s if s < 0 else -0.22 + 1.0 * s))
    m.platte(umriss, 0.13, (0, 0, 0.1), R_SOHLE, fase=0.02)
    ab_ferse = umriss[7:] + umriss[:7]      # beginnt an der Ferse: So liegen Absatz und Ballen jeweils am Stück
    m.platte([(x * 0.99, y) for x, y in umriss if y > 0.28], 0.13, (0, 0, 0.0), R_SOHLE, fase=0.015)
    m.platte([(x * 0.97, y) for x, y in ab_ferse if y < -0.1], 0.1, (0, 0, 0.02), R_SOHLE, fase=0.015)
    # Schaftrand, dunkle Öffnung, Schlaufe
    m.ring(0.43, 0.045, (0, 0.34, 2.38), R_LEDER, 24, 8)
    m.zylinder(0.42, 0.02, (0, 0.34, 2.37), SCHATTEN, 20, fase=0.0)
    _schlauch(m, _glatt([(-0.1, 0.8, 2.2), (-0.1, 0.86, 2.52), (0.1, 0.86, 2.52), (0.1, 0.8, 2.2)], 3), 0.035, R_LEDER, 6)
    # Schnürung: Ösen auf zwei Leisten, gekreuzte Senkel, Schleife
    baum_p = [(-0.36, 0.86), (-0.22, 1.02), (-0.1, 1.2), (-0.06, 1.4), (-0.06, 1.6), (-0.07, 1.8), (-0.08, 2.0), (-0.09, 2.2)]
    for i, (y, z) in enumerate(baum_p):
        vor = 0.055
        for s in (-1, 1):
            m.ring(0.04, 0.014, (s * 0.15, y - vor, z), R_MESSING, 8, 4, dreh=(70 if z > 1.2 else 40, 0, 0))
        if i + 1 < len(baum_p):
            y2, z2 = baum_p[i + 1]
            for s in (-1, 1):
                m.rohr([(s * 0.15, y - vor - 0.02, z), (0, (y + y2) / 2 - vor - 0.05, (z + z2) / 2), (-s * 0.15, y2 - vor - 0.02, z2)], 0.026, R_HOLZ_HELL, 6)
    for s in (-1, 1):
        _schlauch(m, _glatt([(0, -0.2, 2.2), (s * 0.24, -0.3, 2.3), (s * 0.34, -0.26, 2.08), (s * 0.05, -0.2, 2.17)], 4), 0.026, R_HOLZ_HELL, 6)
        _schlauch(m, _glatt([(0, -0.2, 2.18), (s * 0.12, -0.27, 1.95), (s * 0.2, -0.22, 1.62)], 4), 0.026, R_HOLZ_HELL, 6)
    m.fertig(verdeckung=0.65, weite=0.5, strahlen=24)


@modell
def riesenkanne():
    """Henkelmann in Riesengröße (2,3 m hoch, 1,36 m dick): drei Töpfe aus blauem Email im Traggestell, Deckel mit Knopf,
    Bügel mit Holzgriff, Abplatzer am Rand."""
    m = Modell("riesenkanne")
    z = 0.05
    for i, hoch in enumerate((0.62, 0.5, 0.44)):
        m.drehteil([(0.0, 0.0), (0.6, 0.0), (0.64, 0.04), (0.645, hoch - 0.05), (0.0, hoch - 0.05)], (0, 0, z), R_EMAIL, 32)
        m.ring(0.65, 0.032, (0, 0, z + hoch - 0.04), R_EMAIL_WEISS, 32, 8)
        for k in range(4):
            w = math.radians(37 + 97 * k + i * 41)
            m.kasten((0.1 + 0.03 * k, 0.012, 0.07), (math.cos(w) * 0.643, math.sin(w) * 0.643, z + 0.1 + 0.08 * k), R_ROST, 0.005, dreh=(0, 12 * k, math.degrees(w) + 90))
        z += hoch
    m.drehteil([(0.0, 0.0), (0.66, 0.0), (0.665, 0.05), (0.58, 0.1), (0.38, 0.17), (0.12, 0.21), (0.0, 0.215)], (0, 0, z - 0.02), R_EMAIL, 32)
    m.drehteil([(0.0, 0.0), (0.05, 0.0), (0.045, 0.05), (0.1, 0.1), (0.1, 0.15), (0.0, 0.18)], (0, 0, z + 0.18), R_EMAIL_WEISS, 14)
    for s in (-1, 1):
        m.kasten((0.035, 0.12, z + 0.16), (s * 0.7, 0, 0.0), R_NICKEL, 0.01, boden=True)
        m.kasten((0.09, 0.17, 0.12), (s * 0.715, 0, z + 0.02), R_NICKEL, 0.02, boden=True)
        for k in range(3):
            m.kugel(0.035, (s * 0.725, 0, 0.35 + k * 0.48), R_NICKEL, 8)
    m.kasten((1.42, 0.12, 0.03), (0, 0, 0.0), R_NICKEL, 0.008, boden=True)
    bogen = [(math.cos(w) * 0.7, 0, z + 0.12 + math.sin(w) * 0.52) for w in [i * math.pi / 12 for i in range(13)]]
    m.rohr(bogen, 0.032, R_NICKEL, 8)
    m.zylinder(0.07, 0.5, (-0.25, 0, z + 0.64), R_HOLZ, 14, dreh=(0, 90, 0), fase=0.02)
    m.fertig(verdeckung=0.65, weite=0.5, strahlen=24)


@modell
def riesenherd():
    """Kohleherd in Riesengröße (4,6 m breit, 3,0 m tief, 4,3 m hoch, Ursprung an der Wand, Front nach −y): Gusseisen auf
    geschwungenen Füßen, Feuerklappe mit glühenden Schlitzen, Backofen, Nickelstange, Ofenrohr zur Decke."""
    m = Modell("riesenherd")
    b, t, h = 4.6, 3.0, 4.0
    y0 = -t / 2 - 0.1
    m.kasten((b, t, h - 0.9), (0, y0, 0.75), R_GUSS, 0.06, boden=True)
    m.kasten((b + 0.2, t + 0.2, 0.16), (0, y0, 0.66), R_GUSS, 0.05, boden=True)
    m.kasten((b + 0.3, t + 0.3, 0.18), (0, y0, h - 0.18), R_GUSS, 0.05, boden=True)
    for s in (-1, 1):
        for y in (y0 - t / 2 + 0.25, y0 + t / 2 - 0.25):
            _schlauch(m, _glatt([(s * (b / 2 - 0.2), y, 0.72), (s * (b / 2 + 0.06), y, 0.42), (s * (b / 2 - 0.14), y, 0.18), (s * (b / 2 + 0.06), y, 0.0)], 3),
                      [0.24, 0.23, 0.21, 0.18, 0.15, 0.13, 0.13, 0.14, 0.17, 0.18], R_GUSS, 8)
    f = y0 - t / 2
    # Feuerklappe links mit Glutschlitzen, darunter der Aschkasten, rechts der Backofen
    m.kasten((1.5, 0.12, 1.15), (-1.32, f - 0.05, 2.2), R_GUSS, 0.04, boden=True)
    for i in range(5):
        m.kasten((1.02, 0.03, 0.075), (-1.32, f - 0.115, 2.42 + i * 0.165), R_OFENGLUT, 0.0, boden=True)
    for i in range(6):
        m.kasten((1.1, 0.06, 0.06), (-1.32, f - 0.13, 2.335 + i * 0.165), R_GUSS, 0.015, boden=True)
    m.kasten((1.5, 0.12, 0.72), (-1.32, f - 0.05, 1.12), R_GUSS, 0.04, boden=True)
    m.kasten((2.35, 0.12, 2.1), (0.88, f - 0.05, 1.16), R_GUSS, 0.05, boden=True)
    m.kasten((1.75, 0.05, 1.4), (0.88, f - 0.12, 1.5), R_GUSS, 0.05, boden=True)
    m.ring(0.34, 0.03, (0.88, f - 0.15, 2.2), R_NICKEL, 24, 6, dreh=(90, 0, 0))
    for x, z in ((-0.72, 2.75), (-0.72, 1.48), (-0.12, 2.3)):
        m.zylinder(0.05, 0.2, (x, f - 0.1, z), R_NICKEL, 10, dreh=(90, 0, 0))
        m.kugel(0.1, (x, f - 0.34, z), R_NICKEL, 10)
    for x, z0 in ((-2.02, 2.3), (-2.02, 3.1), (2.02, 1.5), (2.02, 2.9)):
        m.zylinder(0.055, 0.26, (x, f - 0.13, z0), R_NICKEL, 8)
    # Stange vorn, Knöpfe
    m.zylinder(0.055, b - 0.2, (-(b - 0.2) / 2, f - 0.42, h - 0.42), R_NICKEL, 12, dreh=(0, 90, 0))
    for x in (-b / 2 + 0.3, 0, b / 2 - 0.3):
        m.rohr([(x, f, h - 0.42), (x, f - 0.42, h - 0.42)], 0.045, R_NICKEL, 8)
        m.kugel(0.09, (x, f - 0.42, h - 0.42), R_NICKEL, 10)
    for x in (-1.1, 1.0):
        for r in (0.62, 0.44, 0.24):
            m.ring(r, 0.025, (x, y0 - 0.2, h + 0.005), R_GUSS, 24, 5)
    m.zylinder(0.42, 2.3, (1.35, y0 + 0.75, h), R_GUSS, 20)
    m.ring(0.44, 0.06, (1.35, y0 + 0.75, h + 0.12), R_NICKEL, 24, 8)
    m.fertig(verdeckung=0.65, wand=0.0, weite=0.8, strahlen=24)


@modell
def riesenleuchte():
    """Petroleumlampe in Riesengröße für den Tisch (1,75 m hoch): Messingfuß, Glaszylinder, leuchtender Milchglasschirm."""
    m = Modell("riesenleuchte")
    m.drehteil([(0.0, 0.0), (0.42, 0.0), (0.44, 0.05), (0.36, 0.1), (0.14, 0.2), (0.1, 0.34), (0.16, 0.44), (0.34, 0.56), (0.38, 0.7), (0.3, 0.84), (0.13, 0.92), (0.15, 1.0), (0.0, 1.0)],
               (0, 0, 0), R_MESSING, 28)
    m.drehteil([(0.6, 0.98), (0.63, 1.0), (0.54, 1.18), (0.36, 1.36), (0.18, 1.44), (0.16, 1.44), (0.34, 1.33), (0.5, 1.16), (0.58, 0.99), (0.6, 0.98)], (0, 0, 0), R_SCHIRM, 28)
    m.drehteil([(0.11, 1.0), (0.13, 1.2), (0.09, 1.45), (0.08, 1.75), (0.07, 1.75), (0.08, 1.45)], (0, 0, 0), GLAS, 16)
    m.zylinder(0.035, 0.14, (0.2, 0, 0.93), R_MESSING, 8, dreh=(0, 90, 0))
    m.zylinder(0.08, 0.03, (0.34, 0, 0.93), R_MESSING, 14, dreh=(0, 90, 0))
    for k in range(3):
        w = math.radians(k * 120)
        m.rohr([(math.cos(w) * 0.13, math.sin(w) * 0.13, 0.96), (math.cos(w) * 0.58, math.sin(w) * 0.58, 1.0)], 0.014, R_MESSING, 5)
    m.fertig(verdeckung=0.5, weite=0.4, strahlen=20)


@modell
def riesenfenster():
    """Stubenfenster in Riesengröße (Ursprung Mitte der Unterkante der Öffnung, 7,0 × 4,4 m, Front nach −y): Rahmen,
    zwei Pfosten bei x = ±1,95, Kämpfer bei z = 3,75, Fensterbank, Griff. Ohne Glas: Dahinter liegt das Gesicht."""
    m = Modell("riesenfenster")
    b, h = 7.0, 4.4
    for s in (-1, 1):
        m.kasten((0.34, 0.5, h + 0.5), (s * (b / 2 + 0.08), 0, -0.1), R_RAHMEN, 0.05, boden=True)
        m.kasten((0.2, 0.3, h), (s * (b / 2 - 0.12), 0.04, 0), R_RAHMEN, 0.04, boden=True)
        m.kasten((0.2, 0.26, h), (s * 1.95, 0.05, 0), R_RAHMEN, 0.045, boden=True)
        m.kasten((0.07, 0.34, h - 0.1), (s * 1.95, 0.05, 0.05), R_RAHMEN, 0.02, boden=True)
        for i in range(3):
            m.kasten((0.09, 0.09, 0.34), (s * (b / 2 - 0.06), -0.17, 0.5 + i * 1.5), R_MESSING, 0.02, boden=True)
    m.kasten((b + 0.5, 0.5, 0.34), (0, 0, h), R_RAHMEN, 0.05, boden=True)
    m.kasten((b, 0.24, 0.17), (0, 0.05, 3.68), R_RAHMEN, 0.04, boden=True)
    m.kasten((b, 0.3, 0.16), (0, 0.04, 0.0), R_RAHMEN, 0.04, boden=True)
    m.polster((b + 1.0, 1.05, 0.2), (0, -0.28, -0.2), R_RAHMEN, 10.0, 4)
    m.kasten((b + 0.6, 0.2, 0.2), (0, 0.02, -0.4), R_RAHMEN, 0.05, boden=True)
    m.zylinder(0.055, 0.16, (1.95, -0.08, 1.7), R_MESSING, 10, dreh=(90, 0, 0))
    m.rohr([(1.95, -0.24, 1.7), (1.95, -0.26, 1.45), (1.95, -0.22, 1.15)], 0.05, R_MESSING, 8)
    m.fertig(verdeckung=0.65, boden=False, weite=0.6, strahlen=24)


@modell
def riesenvorhang():
    """Ein Vorhangschal (Ursprung oben an der Stange, hängt 5,3 m, zur Seite gerafft; die Fenstermitte liegt bei +x)."""
    m = Modell("riesenvorhang")
    t = bmesh.new()
    n, k = 46, 13
    hoch = 5.3
    reihen = []
    for j in range(k + 1):
        v = j / k
        z = -hoch * v
        # oben breit, bei 58 % gerafft, unten wieder weiter
        eng = math.exp(-((v - 0.58) / 0.2) ** 2)
        breit = 2.3 * (1 - 0.62 * eng) * (1.0 - 0.25 * max(0, v - 0.6))
        links = -1.15 - 0.1 * eng
        r = []
        for i in range(n + 1):
            u = i / n
            tief = (0.13 + 0.05 * v) * (1.0 - 0.45 * eng)
            falte = math.sin(u * math.tau * 6.5 + 0.7 * math.sin(v * 3)) * tief + math.sin(u * math.tau * 2.3 + v * 2) * 0.05
            r.append(t.verts.new((links + u * breit + 0.25 * math.sin(math.pi * u) * v * (1 - eng) * 0.6, falte, z - 0.2 * math.sin(math.pi * u) * eng * 0.5)))
        reihen.append(r)
    for a, b in zip(reihen, reihen[1:]):
        for i in range(n):
            t.faces.new((a[i], a[i + 1], b[i + 1], b[i]))
    m._einfuegen(t, R_VORHANG, Matrix.Identity(4))
    _schlauch(m, _glatt([(-1.4, 0.3, -3.0), (-1.1, -0.26, -3.12), (-0.5, -0.24, -3.14), (-0.3, 0.1, -3.0)], 4), 0.06, R_MESSING, 8)
    m.fertig(verdeckung=0.6, boden=False, weite=0.35, strahlen=24)


def _lidkante(x: float, oben: bool) -> float:
    """Höhe der Öffnung (z) über x: Mandel, innen (−x) tiefer als außen."""
    u = max(-1.0, min(1.0, x / 1.34))
    w = (1.0 - abs(u) ** 2.1) ** 0.8
    return (0.74 * w + 0.03 - 0.05 * u) if oben else (-0.60 * w - 0.03 - 0.05 * u + 0.0)


@modell
def riesengesicht():
    """Haut um das Auge (Ursprung = Mitte des Augapfels, Blick nach −y, 7,2 × 5,0 m): Braue, Nasenwurzel bei −x,
    Tränensack, Wange; in der Mitte die Mandelöffnung mit feuchtem Rand."""
    m = Modell("riesengesicht")

    def tiefe(x, z):
        """wie weit die Haut nach vorn steht (−y)"""
        r2 = x * x + z * z
        kugel = math.sqrt(max(0.0, 1.70 ** 2 - r2)) if r2 < 1.70 ** 2 else 0.0
        grund = 0.95
        braue = 1.0 * math.exp(-((z - 1.75 + 0.12 * (x - 0.3) ** 2) / 0.52) ** 2) * math.exp(-((x - 0.1) / 2.5) ** 4)
        nase = 0.85 * math.exp(-((x + 3.1) / 0.95) ** 2) * (1.0 if z < 0.9 else math.exp(-((z - 0.9) / 1.1) ** 2))
        wange = 0.62 * math.exp(-((z + 2.5) / 0.95) ** 2) * math.exp(-((x - 0.7) / 2.4) ** 2)
        sack = 0.34 * math.exp(-((z + 1.28 + 0.10 * x * x) / 0.26) ** 2) * math.exp(-(x / 1.4) ** 4)
        # weiches Maximum aus Augapfel und Gesicht
        a, b = kugel, grund + braue * 0.62 + nase + wange
        k = 0.42
        hh = max(0.0, min(1.0, 0.5 + 0.5 * (a - b) / k))
        y = b * (1 - hh) + a * hh + k * hh * (1 - hh) * 0.6 + sack
        # Falten: Oberlid, Krähenfüße, unter dem Auge
        y -= 0.16 * math.exp(-((z - 1.02 + 0.16 * x * x) / 0.075) ** 2) * math.exp(-(x / 1.45) ** 4)
        y -= 0.07 * math.exp(-((z + 1.62 + 0.09 * x * x) / 0.07) ** 2) * math.exp(-(x / 1.7) ** 4)
        if x > 1.45:
            y -= 0.055 * (0.5 + 0.5 * math.cos((z + 0.1) * 15.0 / (0.55 + 0.45 * (x - 1.0)))) * min(1, (x - 1.45) * 3) * math.exp(-((x - 2.1) / 0.7) ** 2) * math.exp(-(z / 1.0) ** 2)
        y += 0.05 * noise.noise(Vector((x, 0, z)) * 1.4) + 0.025 * noise.noise(Vector((x, 5, z)) * 4.0)
        return y

    t = bmesh.new()
    # Ringe von der Lidkante nach außen bis zum Rechteck
    n = 72
    ringe = []
    kanten = []
    for i in range(n):
        w = i * math.tau / n
        x = 1.36 * math.cos(w)
        z = _lidkante(x, math.sin(w) >= 0)
        kanten.append((x, z))
    aussen = []
    for i in range(n):
        w = i * math.tau / n
        c, s = math.cos(w), math.sin(w)
        f = 1.0 / max(abs(c) / 3.7, abs(s) / 2.6)
        aussen.append((c * f, s * f))
    stufen = [0.0, 0.035, 0.08, 0.13, 0.19, 0.26, 0.34, 0.43, 0.54, 0.67, 0.83, 1.0]
    for u in stufen:
        r = []
        for i in range(n):
            x = kanten[i][0] + (aussen[i][0] - kanten[i][0]) * u
            z = kanten[i][1] + (aussen[i][1] - kanten[i][1]) * u
            r.append(t.verts.new((x, -tiefe(x, z), z)))
        ringe.append(r)
    for a, b in zip(ringe, ringe[1:]):
        for i in range(n):
            t.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    for f in t.faces:
        f.normal_update()
        if f.normal.y > 0:
            f.normal_flip()
    m._einfuegen(t, R_HAUT, Matrix.Identity(4))
    # feuchter Rand der Öffnung, Tränenkarunkel
    rand = [Vector((x, -tiefe(x, z) + 0.05, z)) for x, z in kanten]
    _schlauch(m, rand + rand[:1], 0.05, R_LIDRAND, 6)
    m._einfuegen(_kugel_form((-1.3, -0.78, -0.02), (0.17, 0.2, 0.13), stufen=2), R_LIDRAND, Matrix.Identity(4))
    # Braue: dichte, gebogene Haare
    zufall = random.Random(8)
    for i in range(70):
        u = i / 69
        x = -1.9 + 4.2 * u + zufall.uniform(-0.05, 0.05)
        z = 1.72 - 0.12 * (x - 0.3) ** 2 + zufall.uniform(-0.17, 0.2) + 0.1
        y = -tiefe(x, z)
        r = Vector((0.24 + 0.1 * u, -0.10, 0.18 * (1 - 1.7 * u) + zufall.uniform(-0.04, 0.04))) * zufall.uniform(0.9, 1.4)
        _schlauch(m, [(x, y + 0.02, z), Vector((x, y - 0.03, z)) + r * 0.55, Vector((x, y + 0.04, z)) + r], [0.026, 0.02, 0.004], R_WIMPER, 3)
    m.fertig(verdeckung=0.7, boden=False, weite=0.7, strahlen=28)


def _lid(name: str, oben: bool) -> None:
    """Augenlid als Kugelschale um den Augapfel (Ursprung = Mitte des Augapfels), Kante wie die Öffnung, mit Wimpern.
    Zum Blinzeln um die x-Achse drehen: Das Oberlid schließt mit etwa +50° (Godot), offen steht es bei 0."""
    m = Modell(name)
    r = AUGE + 0.075
    t = bmesh.new()
    spalten, reihen = 30, 9
    gitter = []
    for i in range(spalten + 1):
        x = -1.5 + 3.0 * i / spalten
        rx = math.sqrt(max(0.02, r * r - x * x))
        z0 = _lidkante(x, oben) - (0.09 if oben else -0.05)
        w0 = math.asin(max(-0.98, min(0.98, z0 / rx)))
        w1 = math.radians(112 if oben else -80)
        zeile = []
        for j in range(reihen + 1):
            w = w0 + (w1 - w0) * (j / reihen) ** 1.2
            zeile.append(t.verts.new((x, -rx * math.cos(w), rx * math.sin(w))))
        gitter.append(zeile)
    for a, b in zip(gitter, gitter[1:]):
        for j in range(reihen):
            t.faces.new((a[j], b[j], b[j + 1], a[j + 1]))
    for f in t.faces:
        f.normal_update()
        if f.normal.dot(f.calc_center_median()) < 0:
            f.normal_flip()
    kante = [v[0].co.copy() for v in gitter]
    m._einfuegen(t, R_HAUT, Matrix.Identity(4))
    _schlauch(m, [k * 0.985 for k in kante], 0.045, R_LIDRAND, 6)
    zufall = random.Random(5)
    anzahl = 34 if oben else 22
    for i in range(anzahl):
        u = (i + 0.5) / anzahl + zufall.uniform(-0.01, 0.01)
        q = kante[int(2 + u * (spalten - 4))]
        x = q.x + zufall.uniform(-0.03, 0.03)
        lang = (0.42 if oben else 0.24) * (0.7 + 0.5 * math.sin(math.pi * u)) * zufall.uniform(0.85, 1.15)
        seit = (u - 0.45) * 0.7
        hoch = 1.0 if oben else -1.0
        p = Vector((x, q.y * 1.0, q.z))
        _schlauch(m, [p, p + Vector((seit * 0.4, -0.75, -0.1 * hoch)) * lang * 0.5, p + Vector((seit, -1.0, 0.42 * hoch)) * lang], [0.02, 0.015, 0.003], R_WIMPER, 3)
    m.fertig(verdeckung=0.4, boden=False, weite=0.3, strahlen=16)


@modell
def riesenlid():
    """Oberlid."""
    _lid("riesenlid", True)


@modell
def riesenlid_unten():
    """Unterlid (bewegt sich beim Blinzeln nur wenig)."""
    _lid("riesenlid_unten", False)


@modell
def riesenauge():
    """Augapfel (Halbmesser AUGE, Ursprung Mitte, Blick nach −y, in Godot +z) mit gewölbter Hornhaut; Iris, Pupille und
    Äderchen zeichnet riesenauge.gdshader (eigener Stoff „auge“)."""
    m = Modell("riesenauge")
    profil = []
    n = 26
    for i in range(n + 1):
        w = math.pi * i / n
        r = AUGE
        vom = math.degrees(w)
        if vom < 34:
            r += 0.085 * math.cos(math.radians(vom / 34 * 90)) ** 1.3
        profil.append((max(0.0, r * math.sin(w)), r * math.cos(w)))
    profil[0] = (0.0, profil[0][1])
    profil[-1] = (0.0, profil[-1][1])
    m.drehteil(profil[::-1], (0, 0, 0), R_AUGE, 44, dreh=(90, 0, 0))
    m.fertig(verdeckung=0.0, boden=False)


@modell
def mauseloch():
    """Sockelleiste in Riesengröße mit Mauseloch (Ursprung an der Wand Mitte unten, 2,6 m breit, 1,3 m hoch): ein
    Bogen, 0,9 m breit und 1,0 m hoch, dahinter Schwarz und zwei glühende Augen."""
    m = Modell("mauseloch")
    bogen = [(0.45 * math.cos(w), 0.55 + 0.45 * math.sin(w)) for w in [i * math.pi / 12 for i in range(13)]]
    rechts = [(1.3, 0.0), (1.3, 1.3), (0.0, 1.3)] + [(x, z) for x, z in reversed(bogen) if x <= 1e-6][-1:]
    # zwei Hälften, damit die Platte einfach bleibt
    halb = [(0.45, 0.0), (1.3, 0.0), (1.3, 1.3), (0.0, 1.3), (0.0, 1.0)] + [(x, z) for x, z in reversed(bogen) if x > 0.01]
    m.platte(halb, 0.1, (0, 0, 0), R_LEISTE, dreh=(90, 0, 0), fase=0.012)
    m.platte([(-x, z) for x, z in reversed(halb)], 0.1, (0, 0, 0), R_LEISTE, dreh=(90, 0, 0), fase=0.012)
    m.kasten((2.6, 0.17, 0.09), (0, -0.085, 1.26), R_LEISTE, 0.03, boden=True)
    m.kasten((1.1, 0.01, 1.08), (0, -0.052, 0.0), SCHATTEN, 0.0, boden=True)
    for s in (-1, 1):
        m.kugel(0.045, (s * 0.1 + 0.05, -0.055, 0.34), R_MAUS, 10)
    # angenagter Rand: heller Holzkeil rund um den Bogen, die Zähne haben ihn ungleich tief geschnitten
    zufall = random.Random(6)
    rand = [(0.45, 0.0), (0.45, 0.18), (0.45, 0.36)] + bogen + [(-0.45, 0.36), (-0.45, 0.18), (-0.45, 0.0)]
    t = bmesh.new()
    innen = [t.verts.new((x * 0.985, -0.054, 0.55 + (z - 0.55) * 0.985)) for x, z in rand]
    aussen = []
    for x, z in rand:
        f = zufall.uniform(1.05, 1.17)
        aussen.append(t.verts.new((x * f, -0.1015, z if z < 0.02 else 0.55 + (z - 0.55) * (f if z > 0.55 else 1.0))))
    for i in range(len(rand) - 1):
        t.faces.new((innen[i], aussen[i], aussen[i + 1], innen[i + 1]))
    for f in t.faces:
        f.normal_update()
        if f.normal.y > 0:
            f.normal_flip()
    m._einfuegen(t, R_HOLZ_HELL, Matrix.Identity(4))
    m.fertig(verdeckung=0.35, boden=False, weite=0.15, strahlen=20)


# --- Raumtür ---------------------------------------------------------------------------------------------------------

T_LACK = Stoff("lack-raumtuer", (0.27, 0.055, 0.045), 0.5, 0.4)
T_LACK_ALT = Stoff("lack-raumtuer-alt", (0.17, 0.045, 0.038), 0.62, 0.4)
T_ROST = Stoff("farbe-rost", (0.2, 0.09, 0.045), 0.9)
T_STAHL = Stoff("stahl-tuer", (0.24, 0.235, 0.23), 0.5, 0.8)
T_GLAS = Stoff("leucht-bullauge", (1.0, 0.52, 0.2), 0.25, 0.0, 0.8)


def _abplatzer(m: Modell, x: float, y: float, z: float, r: float, seite: float, zufall: random.Random) -> None:
    """Fleck abgeblätterter Farbe: flache, unregelmäßige Platte Rost mit blankem Kern, seite = ±1 (vorn −y, hinten +y)."""
    n = 9
    p = [(math.cos(i * math.tau / n) * r * zufall.uniform(0.55, 1.1), math.sin(i * math.tau / n) * r * zufall.uniform(0.5, 1.2)) for i in range(n)]
    for mass, vor, stoff in ((1.0, 0.0025, T_ROST), (0.56, 0.004, T_STAHL)):
        t = bmesh.new()
        ecken = [t.verts.new((x + a * mass, y + seite * vor, z + c * mass)) for a, c in p]
        f = t.faces.new(ecken)
        f.normal_update()
        if f.normal.y * seite < 0:
            f.normal_flip()
        m._einfuegen(t, stoff, Matrix.Identity(4))


def _niete(m: Modell, x: float, y: float, z: float, r: float = 0.018) -> None:
    m.drehteil([(r, 0.0), (r * 0.75, 0.007), (0.0, 0.01)], (x, y, z), T_STAHL, 6, dreh=(90, 0, 0) if y < 0 else (-90, 0, 0))


@modell
def raumtuer_fluegel():
    """Ein Flügel der zweiteiligen Raumtür (x von 0 = Naht bis 2,1, 3,2 m hoch, 0,14 m dick, Ursprung unten an der Naht,
    Mitte der Dicke): genieteter Zechenstahl in dunkelrotem, abgeblättertem Lack, Querriegel, unten Warnstreifen, an der
    Naht Gummi, Bullauge bei x = 1,05, z = 2,2 (Stoff leucht-bullauge). Von beiden Seiten gleich."""
    m = Modell("raumtuer_fluegel")
    b, h, d = 2.1, 3.2, 0.14
    zufall = random.Random(12)
    m.kasten((b - 0.06, 0.07, h - 0.02), (b / 2 + 0.03, 0, 0.01), T_LACK, 0.004, boden=True, segmente=1)
    m.kasten((0.06, 0.1, h - 0.02), (0.03, 0, 0.01), GUMMI, 0.018, boden=True, segmente=1)
    for s in (-1, 1):
        y = s * 0.0475
        for x, breit in ((0.13, 0.14), (b - 0.09, 0.18)):                         # senkrechte Rahmenbänder
            m.kasten((breit, 0.035, h - 0.02), (x, y, 0.01), T_LACK_ALT, 0.006, boden=True, segmente=1)
        for z, hoch in ((0.02, 0.1), (0.36, 0.12), (1.46, 0.14), (h - 0.17, 0.15)):   # waagrechte Bänder
            m.kasten((b - 0.38, 0.033, hoch), (b / 2 + 0.01, y, z), T_LACK_ALT, 0.006, boden=True, segmente=1)
        # Diagonale im unteren Feld
        lang = math.hypot(1.72, 0.94)
        m.kasten((lang, 0.024, 0.09), (b / 2 + 0.01, s * 0.045, 0.97), T_LACK_ALT, 0.005, dreh=(0, s * -math.degrees(math.atan2(0.94, 1.72)) * (1 if s < 0 else -1), 0))
        # Warnstreifen
        m.kasten((b - 0.4, 0.012, 0.22), (b / 2 + 0.01, s * 0.038, 0.13), WARN, 0.0, boden=True, segmente=1)
        # Querriegel mit Führungen und Griff
        m.kasten((1.55, 0.026, 0.085), (0.9, s * 0.057, 1.487), T_STAHL, 0.006, boden=True, segmente=1)
        for x in (0.34, 1.5):
            m.kasten((0.1, 0.03, 0.15), (x, s * 0.055, 1.455), T_STAHL, 0.006, boden=True, segmente=1)
        # Nieten
        for x in (0.13, b - 0.09):
            for i in range(14):
                _niete(m, x, s * 0.0645, 0.16 + i * 0.222)
        for z in (0.42, h - 0.095):
            for i in range(9):
                _niete(m, 0.33 + i * 0.185, s * 0.0635, z)
        # Bullauge
        dr = (90, 0, 0)
        m.ring(0.225, 0.034, (1.05, s * 0.045, 2.2), T_STAHL, 24, 6, dreh=dr)
        for i in range(8):
            w = i * math.tau / 8 + 0.2
            _niete(m, 1.05 + math.cos(w) * 0.29, s * 0.044, 2.2 + math.sin(w) * 0.29, 0.021)
        m.kasten((0.72, 0.016, 0.72), (1.05, s * 0.036, 2.2), T_LACK_ALT, 0.006, segmente=1)
        m.zylinder(0.2, 0.012, (1.05, s * 0.046 + 0.006, 2.2), T_GLAS, 28, dreh=dr, fase=0.0)
        for w in (0, 90):
            m.kasten((0.4, 0.012, 0.018), (1.05, s * 0.056, 2.2), T_STAHL, 0.0, dreh=(0, w, 0), segmente=1)
        # abgeblätterter Lack: an Kanten, unten und um den Riegel
        for i in range(17):
            x = zufall.choice([zufall.uniform(0.24, 0.5), zufall.uniform(1.6, 1.86), zufall.uniform(0.3, 1.8)])
            z = zufall.choice([zufall.uniform(0.52, 0.9), zufall.uniform(1.66, 1.8), zufall.uniform(2.62, 2.98), zufall.uniform(0.6, 1.4)])
            _abplatzer(m, x, s * 0.0352, z, zufall.uniform(0.02, 0.065), s, zufall)
        for i in range(9):
            z = zufall.uniform(0.3, 3.0)
            _abplatzer(m, zufall.choice([0.13, b - 0.09]) + zufall.uniform(-0.04, 0.04), s * 0.0652, z, zufall.uniform(0.018, 0.035), s, zufall)
    m.fertig(verdeckung=0.6, boden=False, weite=0.16, strahlen=24)


@modell
def raumtuer_schild():
    """Rundes Emailschild (Durchmesser 0,42, 0,03 dick, Ursprung Mitte, Front nach −y): cremeweiß, schwarzer Rand, oben ein
    Nagel. Die Ziffer schreibt Godot darauf."""
    m = Modell("raumtuer_schild")
    creme = Stoff("email-creme", (0.8, 0.76, 0.64), 0.18)
    rand = Stoff("email-schwarz", (0.03, 0.03, 0.032), 0.2)
    m.drehteil([(0.0, 0.0), (0.2, 0.0), (0.21, 0.006), (0.21, 0.016), (0.2, 0.023), (0.183, 0.0255)], (0, 0.015, 0), rand, 40, dreh=(90, 0, 0))
    m.drehteil([(0.183, 0.0255), (0.1, 0.0285), (0.0, 0.03)], (0, 0.015, 0), creme, 40, dreh=(90, 0, 0))
    m._einfuegen(_kugel_form((0, -0.016, 0.16), (0.012, 0.008, 0.012), stufen=2), T_STAHL, Matrix.Identity(4))
    zufall = random.Random(1)
    for w, r in ((200, 0.17), (318, 0.185), (75, 0.19)):
        x, z = math.cos(math.radians(w)) * r, math.sin(math.radians(w)) * r
        n = 8
        p = [(math.cos(i * math.tau / n) * 0.017 * zufall.uniform(0.6, 1.2), math.sin(i * math.tau / n) * 0.014 * zufall.uniform(0.6, 1.2)) for i in range(n)]
        m.platte(p, 0.002, (x, -0.0105, z), T_ROST, dreh=(90, 0, 0), fase=0.0)
    m.fertig(verdeckung=0.3, boden=False, weite=0.05, strahlen=16)
