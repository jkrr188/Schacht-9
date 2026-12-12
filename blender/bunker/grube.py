"""Requisiten der Kristallgrube (unterste Etage): Fels, Krater, Ausbau der Stollen, Kristalle, Gleis und Seilbahn.

Der Krater ist ein einziges Modell, gerechnet aus denselben Maßen wie BunkerPlan (KRATER_*, STEG_*): Wer dort etwas
ändert, ändert es hier mit und baut `krater`, `krater_adern` und `foerderinsel` neu.
"""

from __future__ import annotations

import math
import random

import bmesh
from mathutils import Matrix, Vector, noise

from stoffe import *  # noqa: F401,F403
from stoffe import modell
from werkzeug import Modell, Stoff

# Fels trägt seine Farbe aus Stoffe.fels (Godot); im Modell steht nur die Verdeckung (weiß)
FELS = Stoff("fels", (1.0, 1.0, 1.0), 0.9)
FELS_ALT = Stoff("fels-alt", (1.0, 1.0, 1.0), 0.9, eigen=True)
KRISTALL = Stoff("leucht-kristall", (0.35, 0.85, 1.0), 0.15, 0.0, 2.4)
ADER = Stoff("leucht-ader", (0.3, 0.8, 1.0), 0.2, 0.0, 2.0)
GRUBENHOLZ = Stoff("holz-grube", (0.3, 0.21, 0.13), 0.85)
GRUBENHOLZ_ALT = Stoff("holz-grube-alt", (0.2, 0.15, 0.1), 0.9)
BOHLE = Stoff("holz-bohle", (0.36, 0.27, 0.17), 0.85)
ROST = Stoff("stahl-rost", (0.3, 0.19, 0.12), 0.75, 0.5)
SEIL = Stoff("farbe-seil", (0.42, 0.34, 0.2), 0.95)
SCHOTTER = Stoff("beton-schotter", (0.2, 0.19, 0.18), 0.95)

# --- Maße des Kraters (wie BunkerPlan) ---------------------------------------------------------------------------------
KR = 18.2            # Radius der Kraterwand
STEG = 3.2           # Breite des Stegs
KI = KR - STEG       # Radius der Wand unter dem Steg (= Rand des Grunds)
TIEFE = 14.0
STEG_OBEN = 9.0      # bis hier (und ab −9°) liegt das Podest am Zugang auf Höhe 0
STEG_UNTEN = 340.0   # ab hier liegt der Steg auf dem Grund
KLIPPE = -9.0        # hier bricht das Podest zum Grund ab
KUPPEL = 6.5         # ab dieser Höhe wölbt sich die Decke
# Öffnungen in der Wand: Winkel, Breite, Höhe (Zugang West, Balkon Süd, Balkon Ost, Balkon Nord)
OEFFNUNGEN = [(0.0, 4.2, 3.6), (90.0, 5.6, 3.8), (180.0, 4.2, 3.6), (270.0, 5.6, 3.8)]


def steg_hoehe(w: float) -> float:
    if w < STEG_OBEN:
        return 0.0
    return -TIEFE * min(1.0, (w - STEG_OBEN) / (STEG_UNTEN - STEG_OBEN))


def _punkt(w: float, r: float, y: float) -> Vector:
    """Punkt im Krater: Winkel ab Westen über Süden (Godot: −cos, y, +sin) in Blender-Koordinaten (z oben, −y = Godot +z)."""
    a = math.radians(w)
    return Vector((-math.cos(a) * r, -math.sin(a) * r, y))


def _rauschen(p: Vector, freq: float, saat: float = 0.0, okt: int = 3) -> float:
    return noise.fractal(p * freq + Vector((saat, saat * 0.7, -saat * 1.3)), 1.0, 2.0, okt)


def _winkelabstand(a: float, b: float) -> float:
    return abs((a - b + 180.0) % 360.0 - 180.0)


def _oeffnung_bei(w: float):
    """(Abstand in Grad zur nächsten Öffnung, halber Öffnungswinkel, Höhe)."""
    beste = None
    for mitte, breite, hoehe in OEFFNUNGEN:
        halb = math.degrees(math.atan(breite / 2.0 / KR))
        d = _winkelabstand(w, mitte)
        if beste is None or d - halb < beste[0] - beste[1]:
            beste = (d, halb, hoehe)
    return beste


def _wandradius(w: float) -> float:
    """Radius der Kraterwand: an den Öffnungen eben (liegt in der Ebene der Stollenmündung), dazwischen rund."""
    d, halb, _h = _oeffnung_bei(w)
    eben = KR / math.cos(math.radians(min(d, halb + 3.0)))
    t = min(1.0, max(0.0, (d - halb - 3.0) / 9.0))
    return eben + (KR - eben) * t * t * (3 - 2 * t)


def _ruhe(w: float, y: float) -> float:
    """0 an den Rändern der Öffnungen (dort bleibt die Wand glatt, damit der Stollen anschließt), sonst 1."""
    d, halb, hoehe = _oeffnung_bei(w)
    if y > hoehe + 2.5 or y < -2.0:
        return 1.0
    t = min(1.0, max(0.0, (d - halb - 0.5) / 7.0))
    return t * t * (3 - 2 * t)


def krater_wand(w: float, y: float, steg_y: float) -> Vector:
    """Punkt auf der Kraterwand über dem Steg, mit Bänken und Buckeln."""
    r = _wandradius(w)
    p = _punkt(w, r, y)
    ruhe = _ruhe(w, y)
    buckel = _rauschen(p, 0.16, 3.0) * 0.55 + _rauschen(p, 0.6, 7.0, 2) * 0.16
    bank = math.sin(y * 1.9 + _rauschen(p, 0.1, 11.0) * 3.0) * 0.14
    # die Wand weicht nach außen zurück (nie in den Steg hinein), nach oben hin stärker
    aus = (0.25 + buckel * 0.5 + bank) * ruhe
    aus = max(aus, -0.05)
    nah = min(1.0, max(0.0, (y - steg_y) / 1.2))      # am Fuß bleibt sie am Steg
    return _punkt(w, r + aus * (0.35 + 0.65 * nah), y)


def _spalten() -> list[float]:
    """Winkel der Spalten des Netzes: alle 3°, dazu die Kanten der Öffnungen und des Podests."""
    w = {round(KLIPPE + i * 3.0, 3) for i in range(121)}
    for mitte, breite, _h in OEFFNUNGEN:
        halb = math.degrees(math.atan(breite / 2.0 / KR))
        for kante in (mitte - halb, mitte + halb):
            k = (kante - KLIPPE) % 360.0 + KLIPPE
            # nächste Rasterspalte durch die Kante ersetzen
            nah = min(w, key=lambda x: abs(x - k))
            if abs(nah - k) < 1.4 and nah not in (KLIPPE, KLIPPE + 360.0):
                w.discard(nah)
            w.add(round(k, 3))
    w.add(STEG_OBEN)
    w.add(STEG_UNTEN)
    return sorted(w)


@modell
def krater():
    """Der Kristallkrater als ein Fels: Grund, Wand unter dem Steg, Steg, Kraterwand mit vier Öffnungen und Kuppel.
    Ursprung = Kratermitte auf Höhe der Etage. Kollision und Wegenetz baut Krater (kristallgrube/krater.gd) aus Quadern."""
    m = Modell("krater")
    t = bmesh.new()
    hoehen = [-14.0, -12.5, -11.0, -9.5, -8.0, -6.5, -5.0, -3.5, -2.0, -1.0, 0.0, 1.2, 2.4, 3.6, 3.8, 5.0, KUPPEL]
    spalten = _spalten()
    netz = []
    for w in spalten:
        klippe_unten = w >= KLIPPE + 360.0 - 1e-6
        sy = -TIEFE if klippe_unten else steg_hoehe(w)
        spalte = []
        # Grund von innen nach außen
        for r in (3.5, 6.5, 9.5, 12.0, 14.0, KI - 0.25):
            p = _punkt(w, r, -TIEFE)
            p.z += _rauschen(p, 0.25, 21.0) * 0.12 * min(1.0, (KI - r) / 1.5)
            spalte.append(t.verts.new(p))
        # Wand unter dem Steg
        for f in (0.0, 0.25, 0.5, 0.75, 1.0):
            y = -TIEFE + (sy + TIEFE) * f
            p = _punkt(w, KI, y)
            ein = (_rauschen(p, 0.2, 31.0) * 0.4 + math.sin(y * 2.1) * 0.1) * math.sin(f * math.pi)
            spalte.append(t.verts.new(_punkt(w, KI - 0.1 + ein * min(1.0, (sy + TIEFE) / 2.0), y)))
        # Steg (eben, nur ganz leicht bucklig)
        rw = _wandradius(w)
        for f in (0.33, 0.66, 1.0):
            p = _punkt(w, KI + (rw - KI) * f, sy)
            p.z += _rauschen(p, 0.5, 41.0) * 0.03
            spalte.append(t.verts.new(p))
        # Kraterwand über dem Steg
        for y in hoehen:
            if y <= sy + 1e-6:
                spalte.append(spalte[-1])
            else:
                spalte.append(t.verts.new(krater_wand(w, y, sy)))
        # Kuppel bis zur Mitte
        for k in range(1, 7):
            a = math.radians(k * 15.0)
            r = max(1.6, (rw + 0.3) * math.cos(a) ** 0.85)
            p = _punkt(w, r, KUPPEL + 4.6 * math.sin(a))
            p.z += _rauschen(p, 0.18, 51.0) * 0.7 * math.sin(a) - abs(_rauschen(p, 0.5, 53.0, 2)) * 0.5
            spalte.append(t.verts.new(p))
        netz.append((w, spalte))
    zeile0 = 6 + 5 + 3            # erste Zeile der Kraterwand
    for i in range(len(netz)):
        w0, a = netz[i]
        w1, b = netz[(i + 1) % len(netz)]
        if i == len(netz) - 1:
            w1 = w0 + 1e-3
        mitte_w = (w0 + w1) / 2.0
        d, halb, hoehe = _oeffnung_bei(mitte_w)
        for k in range(len(a) - 1):
            ecken = [a[k], b[k], b[k + 1], a[k + 1]]
            if len({v.index if v.index >= 0 else id(v) for v in ecken}) < 3:
                continue
            einzig = []
            for v in ecken:
                if v not in einzig:
                    einzig.append(v)
            if len(einzig) < 3:
                continue
            j = k - zeile0
            if 0 <= j < len(hoehen) - 1 and d < halb and hoehen[j] >= -1e-6 and hoehen[j + 1] <= hoehe + 1e-6:
                continue          # Öffnung
            try:
                t.faces.new(einzig)
            except ValueError:
                pass
    # Schlussstein der Kuppel
    oben = [s[-1] for _w, s in netz[:-1]]
    spitze = t.verts.new((0.3, -0.2, KUPPEL + 3.9))
    for i in range(len(oben)):
        try:
            t.faces.new((oben[i], oben[(i + 1) % len(oben)], spitze))
        except ValueError:
            pass
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    # Normalen zeigen in den Krater: Probe an einer Fläche des Grunds (muss nach oben zeigen)
    t.faces.ensure_lookup_table()
    grund = min(t.faces, key=lambda f: (f.calc_center_median() - Vector((6.0, 0.0, -TIEFE))).length)
    if grund.normal.z < 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    m._einfuegen(t, FELS, Matrix.Identity(4))
    # Tropfsteine unter der Kuppel
    z = random.Random(7)
    for _ in range(26):
        w = z.uniform(0, 360)
        r = z.uniform(2.0, 15.0)
        a = math.acos(min(1.0, (r / (KR + 0.3)) ** (1 / 0.85)))
        fuss = _punkt(w, r, KUPPEL + 4.6 * math.sin(a) + 0.2)
        lang = z.uniform(0.6, 2.4)
        m.zylinder(z.uniform(0.14, 0.3), lang, (fuss.x, fuss.y, fuss.z - lang), FELS, seiten=6, radius_oben=None, fase=0.0,
                   dreh=(z.uniform(-4, 4), z.uniform(-4, 4), z.uniform(0, 60)))
        # Spitze
        m.zylinder(0.02, 0.5, (fuss.x, fuss.y, fuss.z - lang - 0.5), FELS, seiten=6, radius_oben=z.uniform(0.14, 0.2), fase=0.0)
    m.fertig(verdeckung=0.8, boden=False, weite=2.2, strahlen=24)


def _ader(m: Modell, punkte: list[Vector], normalen: list[Vector], breite: float, s: Stoff) -> None:
    """Leuchtende Ader als flaches Band auf einer Fläche: punkte auf der Fläche, normalen zeigen von ihr weg."""
    t = bmesh.new()
    vor = None
    n = len(punkte)
    for i, (p, nrm) in enumerate(zip(punkte, normalen)):
        tang = (punkte[min(i + 1, n - 1)] - punkte[max(i - 1, 0)]).normalized()
        seit = tang.cross(nrm).normalized()
        b = breite * (0.35 + 0.65 * math.sin(math.pi * (i + 0.5) / n))      # läuft an den Enden aus
        mitte = p + nrm * 0.07
        paar = (t.verts.new(mitte - seit * b + nrm * -0.05), t.verts.new(mitte + nrm * 0.03), t.verts.new(mitte + seit * b + nrm * -0.05))
        if vor is not None:
            t.faces.new((vor[0], vor[1], paar[1], paar[0]))
            t.faces.new((vor[1], vor[2], paar[2], paar[1]))
        vor = paar
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    m._einfuegen(t, s, Matrix.Identity(4))


def _kristall(m: Modell, fuss: Vector, richtung: Vector, laenge: float, dicke: float, s: Stoff, seiten: int = 6) -> None:
    """Ein Kristall: sechseckige Säule mit schiefer Spitze, fuss = Mitte der Unterseite, entlang richtung."""
    r = richtung.normalized()
    hilfe = Vector((0, 0, 1)) if abs(r.z) < 0.9 else Vector((1, 0, 0))
    a = r.cross(hilfe).normalized()
    b = r.cross(a)
    t = bmesh.new()
    ringe = []
    for anteil, rad in ((0.0, dicke * 0.82), (0.72, dicke), (0.8, dicke * 0.97)):
        ringe.append([t.verts.new(fuss + r * laenge * anteil + (a * math.cos(k * math.tau / seiten) + b * math.sin(k * math.tau / seiten)) * rad)
                      for k in range(seiten)])
    spitze = t.verts.new(fuss + r * laenge + a * dicke * 0.25)
    for u, o in zip(ringe, ringe[1:]):
        for k in range(seiten):
            t.faces.new((u[k], u[(k + 1) % seiten], o[(k + 1) % seiten], o[k]))
    for k in range(seiten):
        t.faces.new((ringe[-1][k], ringe[-1][(k + 1) % seiten], spitze))
    t.faces.new(list(reversed(ringe[0])))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    for f in t.faces:
        f.smooth = False
    i = m._platz(s)
    for f in t.faces:
        f.material_index = i
    import bpy
    netz = bpy.data.meshes.new("_k")
    t.to_mesh(netz)
    t.free()
    m.bm.from_mesh(netz)
    bpy.data.meshes.remove(netz)


def _druse(m: Modell, mitte: Vector, hoch: Vector, anzahl: int, groesse: float, z: random.Random, s: Stoff = KRISTALL,
           streuung: float = 0.55) -> None:
    """Kristallgruppe: ein paar große in der Mitte, kleine schräg außen herum."""
    h = hoch.normalized()
    hilfe = Vector((0, 0, 1)) if abs(h.z) < 0.9 else Vector((1, 0, 0))
    a = h.cross(hilfe).normalized()
    b = h.cross(a)
    for i in range(anzahl):
        aussen = (i / max(1, anzahl - 1)) ** 0.7
        w = z.uniform(0, math.tau)
        versatz = (a * math.cos(w) + b * math.sin(w)) * aussen * groesse * 0.45
        neigung = (a * math.cos(w) + b * math.sin(w)) * aussen * streuung * z.uniform(0.6, 1.5)
        lang = groesse * (1.0 - 0.62 * aussen) * z.uniform(0.75, 1.15)
        _kristall(m, mitte + versatz - h * 0.08, h + neigung, lang, lang * z.uniform(0.11, 0.17), s)


@modell
def krater_adern():
    """Leuchtende Kristalladern in der Kraterwand und über den Grund: Bänder, die dem Fels folgen (zum Krater passend),
    dazu kleine Drusen an den Verzweigungen. Eigenes Modell, damit die Adern am Stück pulsieren können."""
    m = Modell("krater_adern")
    z = random.Random(19)
    # Adern in der Wand: steigen schräg vom Steg zur Kuppel
    for i in range(22):
        w = z.uniform(14.0, 346.0)
        d, halb, _h = _oeffnung_bei(w)
        if d < halb + 9.0:
            continue
        sy = steg_hoehe(w)
        y = sy + z.uniform(0.6, 3.0)
        ende = min(KUPPEL - 0.3, y + z.uniform(3.0, 9.0))
        schritt = z.choice((-1.0, 1.0)) * z.uniform(0.5, 1.6)
        punkte, normalen = [], []
        while y < ende:
            d, halb, hoehe = _oeffnung_bei(w)
            if d < halb + 4.0 and y < hoehe + 1.0:
                break
            p = krater_wand(w, y, steg_hoehe(w))
            punkte.append(p)
            normalen.append(Vector((-p.x, -p.y, 0.0)).normalized())
            y += 0.45
            w += schritt + z.uniform(-0.7, 0.7)
            if w < 12.0 or w > 348.0:
                break
        if len(punkte) > 4:
            _ader(m, punkte, normalen, z.uniform(0.06, 0.16), ADER)
            if z.random() < 0.6:
                k = z.randrange(1, len(punkte) - 1)
                _druse(m, punkte[k], normalen[k], z.randint(3, 6), z.uniform(0.35, 0.8), z)
    # Adern unter dem Steg (Wand zwischen Grund und Steg)
    for i in range(9):
        w = z.uniform(40.0, 300.0)
        sy = steg_hoehe(w)
        punkte, normalen = [], []
        y = -TIEFE + 0.2
        while y < sy - 0.3:
            p = _punkt(w, KI - 0.12, y)
            punkte.append(p)
            normalen.append(Vector((-p.x, -p.y, 0.0)).normalized())
            y += 0.4
            w += z.uniform(-1.2, 1.2)
        if len(punkte) > 4:
            _ader(m, punkte, normalen, z.uniform(0.08, 0.18), ADER)
    # Adern über den Grund: von der Insel strahlenförmig zur Wand, verzweigt
    for i in range(11):
        w = i * 360.0 / 11 + z.uniform(-9, 9)
        r = 5.4
        punkte, normalen = [], []
        while r < KI - 0.5:
            p = _punkt(w, r, -TIEFE + 0.02)
            punkte.append(p)
            normalen.append(Vector((0, 0, 1)))
            r += 0.55
            w += z.uniform(-3.0, 3.0)
            if z.random() < 0.09 and len(punkte) > 3:        # Abzweig
                zw, zr, zweig, zn = w, r, [punkte[-1]], [Vector((0, 0, 1))]
                richtung = z.choice((-1, 1))
                for _ in range(z.randint(4, 9)):
                    zr += 0.4
                    zw += richtung * z.uniform(1.5, 5.0)
                    if zr > KI - 0.5:
                        break
                    zweig.append(_punkt(zw, zr, -TIEFE + 0.02))
                    zn.append(Vector((0, 0, 1)))
                if len(zweig) > 3:
                    _ader(m, zweig, zn, 0.07, ADER)
        if len(punkte) > 4:
            _ader(m, punkte, normalen, z.uniform(0.1, 0.22), ADER)
    m.fertig(verdeckung=0.0, boden=False)


@modell
def foerderinsel():
    """Felsnadel in der Mitte des Kraters: unten breit, oben eine Plattform (INSEL_Y = −1,2) mit Stahlrost und Kante.
    Ursprung = Kratermitte auf Höhe der Etage."""
    m = Modell("foerderinsel")
    t = bmesh.new()
    oben = -1.2
    ringe = []
    profil = [(-TIEFE - 0.2, 7.4), (-13.2, 6.6), (-11.5, 5.7), (-9.0, 5.1), (-6.0, 4.5), (-3.5, 4.7), (-2.0, 4.4), (oben - 0.35, 4.75), (oben, 4.6)]
    n = 28
    for y, r in profil:
        ring = []
        for k in range(n):
            a = k * math.tau / n
            p = Vector((math.cos(a) * r, math.sin(a) * r, y))
            if y < oben - 0.2:
                staerke = 0.9 if y > -13.5 else 0.3
                p += Vector((math.cos(a), math.sin(a), 0)) * (_rauschen(p, 0.22, 61.0) * staerke + math.sin(y * 2.3 + a * 2.0) * 0.14)
            ring.append(t.verts.new(p))
        ringe.append(ring)
    for u, o in zip(ringe, ringe[1:]):
        for k in range(n):
            t.faces.new((u[k], u[(k + 1) % n], o[(k + 1) % n], o[k]))
    t.faces.new(ringe[-1])
    # (die Flächen sind schon nach außen gewunden; ein Neuberechnen der Normalen stülpte die offene Röhre um)
    m._einfuegen(t, FELS, Matrix.Identity(4))
    # Plattform: Betonkranz, Riffelblech, darauf die Mutterader, die durch den Fels nach oben bricht
    m.zylinder(4.5, 0.14, (0, 0, oben - 0.02), Stoff("beton", (0.3, 0.3, 0.29), 0.9), seiten=28, fase=0.02)
    z = random.Random(3)
    for i in range(7):
        a = z.uniform(0, math.tau)
        hoehe = z.uniform(-12.0, -3.0)
        r = 4.3 + (6.4 - 4.3) * min(1.0, (-hoehe - 2.0) / 11.0)
        p = Vector((math.cos(a) * r, math.sin(a) * r, hoehe))
        _druse(m, p, Vector((math.cos(a), math.sin(a), 0.5)), z.randint(4, 8), z.uniform(0.7, 1.9), z)
    m.fertig(verdeckung=0.8, boden=False, weite=1.6, strahlen=24)


@modell
def mutterader():
    """Die Mutterader am Grund des Kraters: ein Feld riesiger Resonanzkristalle um einen Riss im Fels. 9 × 7 m, bis 6,5 m hoch."""
    m = Modell("mutterader")
    z = random.Random(41)
    # aufgeworfener Fels um den Riss
    for i in range(14):
        a = i * math.tau / 14 + z.uniform(-0.15, 0.15)
        r = z.uniform(2.6, 4.2)
        _brocken(m, (math.cos(a) * r * 1.25, math.sin(a) * r, 0.0), (z.uniform(0.9, 1.8), z.uniform(0.8, 1.5), z.uniform(0.5, 1.3)), z, FELS)
    _druse(m, Vector((0, 0, 0.0)), Vector((0.08, -0.05, 1.0)), 9, 6.4, z, streuung=0.5)
    _druse(m, Vector((2.4, 0.6, 0.0)), Vector((0.5, 0.1, 1.0)), 7, 3.6, z)
    _druse(m, Vector((-2.2, -0.8, 0.0)), Vector((-0.45, -0.2, 1.0)), 7, 3.9, z)
    _druse(m, Vector((0.5, 2.0, 0.0)), Vector((0.1, 0.7, 1.0)), 6, 2.6, z)
    _druse(m, Vector((-0.6, -2.3, 0.0)), Vector((-0.1, -0.8, 1.0)), 6, 2.8, z)
    for i in range(10):
        a = z.uniform(0, math.tau)
        r = z.uniform(2.5, 4.4)
        _druse(m, Vector((math.cos(a) * r * 1.2, math.sin(a) * r, 0.0)), Vector((math.cos(a) * 0.5, math.sin(a) * 0.5, 1.0)), z.randint(3, 5), z.uniform(0.6, 1.4), z)
    m.fertig(verdeckung=0.7, weite=1.2, strahlen=24)


def _brocken(m: Modell, ort, groesse, z: random.Random, s: Stoff = FELS, teilung: int = 2, halb: bool = True) -> None:
    """Felsbrocken: verbeulte Kugel, kantig. ort = Mitte der Unterseite; halb: unten abgeschnitten (liegt auf)."""
    t = bmesh.new()
    bmesh.ops.create_icosphere(t, subdivisions=teilung, radius=1.0)
    saat = z.uniform(0, 100)
    g = Vector(groesse)
    for v in t.verts:
        p = v.co.copy()
        f = 1.0 + _rauschen(p, 0.9, saat, 2) * 0.38
        p *= f
        if halb and p.z < -0.35:
            p.z = -0.35
        v.co = Vector((p.x * g.x / 2, p.y * g.y / 2, (p.z + 0.35) * g.z / 1.35))
    dreh = Matrix.Rotation(z.uniform(0, math.tau), 4, "Z")
    m._einfuegen(t, s, Matrix.Translation(Vector(ort)) @ dreh)


def _felsnase(name: str, saat: int, breite: float, hoehe: float, tiefe: float, s: Stoff = FELS):
    """Felsnase an einer Wand: Relief, Rücken bei y = 0, wölbt sich nach −y. Die Ränder laufen in die Wand aus."""
    m = Modell(name)
    t = bmesh.new()
    nx, nz = 12, 12
    gitter = []
    for i in range(nx + 1):
        reihe = []
        for k in range(nz + 1):
            u = i / nx * 2 - 1
            v = k / nz
            rand = (1 - u * u) ** 0.8 * math.sin(v * math.pi) ** 0.6
            p = Vector((u * breite / 2, 0, v * hoehe))
            aus = rand * tiefe * (0.55 + 0.45 * _rauschen(p, 0.9, saat * 3.1)) + rand * math.sin(v * hoehe * 2.3 + saat) * 0.05
            reihe.append(t.verts.new((p.x + _rauschen(p, 0.7, saat + 9.0) * 0.12 * rand, -max(0.0, aus) - 0.01 * rand, p.z)))
        gitter.append(reihe)
    for i in range(nx):
        for k in range(nz):
            t.faces.new((gitter[i][k], gitter[i + 1][k], gitter[i + 1][k + 1], gitter[i][k + 1]))
    bmesh.ops.recalc_face_normals(t, faces=t.faces)
    if t.faces[0].normal.y > 0:
        bmesh.ops.reverse_faces(t, faces=t.faces)
    m._einfuegen(t, s, Matrix.Identity(4))
    m.fertig(verdeckung=0.7, wand=0.0, weite=0.8, strahlen=24)


@modell
def felsnase_1():
    """Felsnase an der Stollenwand, 2,6 × 3,2 m, 0,55 m tief."""
    _felsnase("felsnase_1", 1, 2.6, 3.2, 0.55)


@modell
def felsnase_2():
    """Breite, flache Felsbank an der Wand, 3,6 × 2,2 m."""
    _felsnase("felsnase_2", 2, 3.6, 2.2, 0.45)


@modell
def felsnase_3():
    """Schmaler Felspfeiler an der Wand, 1,5 × 3,6 m."""
    _felsnase("felsnase_3", 3, 1.5, 3.6, 0.5)


@modell
def geroell_1():
    """Haufwerk: ein Dutzend Brocken, 2,2 × 1,6 m, kniehoch."""
    m = Modell("geroell_1")
    z = random.Random(11)
    for i in range(13):
        r = z.uniform(0, 0.9)
        a = z.uniform(0, math.tau)
        g = z.uniform(0.25, 0.75) * (1.2 - r * 0.6)
        _brocken(m, (math.cos(a) * r * 1.1, math.sin(a) * r * 0.75, max(0.0, 0.25 - r * 0.3) * z.random()), (g * 1.2, g, g * 0.8), z)
    m.fertig(verdeckung=0.75, weite=0.6, strahlen=24)


@modell
def geroell_2():
    """Großer Versturz: Brocken bis 1,4 m, 3,4 × 2,4 m, dazwischen geknickte Stempel."""
    m = Modell("geroell_2")
    z = random.Random(12)
    for i in range(16):
        r = z.uniform(0, 1.4)
        a = z.uniform(0, math.tau)
        g = z.uniform(0.4, 1.3) * (1.25 - r * 0.45)
        _brocken(m, (math.cos(a) * r * 1.2, math.sin(a) * r * 0.85, max(0.0, 0.6 - r * 0.4) * z.random()), (g * 1.2, g, g * 0.85), z)
    m.zylinder(0.11, 2.6, (-0.9, 0.3, 0.2), GRUBENHOLZ_ALT, seiten=8, dreh=(38, 62, 0), fase=0.0)
    m.zylinder(0.1, 2.2, (0.8, -0.4, 0.15), GRUBENHOLZ_ALT, seiten=8, dreh=(-52, 40, 30), fase=0.0)
    m.fertig(verdeckung=0.75, weite=0.8, strahlen=24)


@modell
def felsspalt():
    """Riss im Fels, aus dem etwas kriecht: schwarzer Spalt, aufgeworfene Felslippen, Schutt davor. Rücken bei y = 0."""
    m = Modell("felsspalt")
    z = random.Random(5)
    umriss = [(-0.55, 0.0), (0.6, 0.0), (0.5, 0.7), (0.22, 1.35), (0.05, 1.75), (-0.2, 1.3), (-0.5, 0.8)]
    m.platte([(x, y) for x, y in umriss], 0.02, (0, -0.03, 0), SCHWARZ, dreh=(90, 0, 0), fase=0.0)
    for i, (x, y) in enumerate(umriss[2:] + [umriss[0], umriss[1]]):
        g = z.uniform(0.35, 0.7)
        _brocken(m, (x * 1.25, -0.12, max(0.0, y - g * 0.3)), (g, g * 0.6, g * 1.1), z, halb=False)
    for i in range(6):
        g = z.uniform(0.15, 0.4)
        _brocken(m, (z.uniform(-0.9, 0.9), -z.uniform(0.3, 1.0), 0.0), (g * 1.2, g, g * 0.7), z)
    m.fertig(verdeckung=0.8, wand=0.0, weite=0.6, strahlen=24)


def _drusenmodell(name: str, saat: int, anzahl: int, groesse: float, fuss: float = 0.5):
    m = Modell(name)
    z = random.Random(saat)
    for i in range(5):
        a = i * math.tau / 5 + z.uniform(-0.3, 0.3)
        g = fuss * z.uniform(0.5, 0.9)
        _brocken(m, (math.cos(a) * fuss * 0.6, math.sin(a) * fuss * 0.6, 0.0), (g * 1.3, g * 1.1, g * 0.6), z)
    _druse(m, Vector((0, 0, 0.05)), Vector((z.uniform(-0.2, 0.2), z.uniform(-0.2, 0.2), 1.0)), anzahl, groesse, z)
    m.fertig(verdeckung=0.6, weite=0.5, strahlen=24)


@modell
def kristall_1():
    """Kleine Druse am Boden: fünf Kristalle bis 0,7 m auf einem Felsfuß."""
    _drusenmodell("kristall_1", 1, 5, 0.7, 0.4)


@modell
def kristall_2():
    """Druse: acht Kristalle bis 1,3 m."""
    _drusenmodell("kristall_2", 2, 8, 1.3, 0.6)


@modell
def kristall_3():
    """Große Druse: elf Kristalle bis 2,4 m."""
    _drusenmodell("kristall_3", 3, 11, 2.4, 0.9)


@modell
def kristall_wand():
    """Druse, die aus der Wand wächst (Rücken bei y = 0, Kristalle nach −y und oben), bis 1,1 m."""
    m = Modell("kristall_wand")
    z = random.Random(8)
    for i in range(4):
        g = z.uniform(0.3, 0.55)
        _brocken(m, (z.uniform(-0.4, 0.4), -0.08, z.uniform(-0.3, 0.3) + 0.3), (g * 1.3, g * 0.5, g), z, halb=False)
    _druse(m, Vector((0, -0.05, 0.3)), Vector((0.1, -1.0, 0.45)), 8, 1.1, z)
    m.fertig(verdeckung=0.6, wand=0.0, boden=False, weite=0.5, strahlen=24)


# --- Ausbau der Stollen ------------------------------------------------------------------------------------------------

def _stempel(m: Modell, a, b, dicke: float, s: Stoff, z: random.Random) -> None:
    """Rundholz von a nach b, leicht krumm, mit abgeplatzter Rinde (zwei Farbtöne)."""
    a, b = Vector(a), Vector(b)
    mitte = (a + b) / 2 + Vector((z.uniform(-0.03, 0.03), z.uniform(-0.03, 0.03), 0))
    m.rohr([a, mitte, b], dicke, s, 9, glatt=2)


@modell
def tuerstock():
    """Türstock aus Grubenholz: zwei schräge Stempel, Kappe mit Überstand, Keile, Kopfhölzer. Lichte Weite 4,3 m,
    3,35 m hoch (für 4,9 m breite Stollen; schmalere über skala.x). Tiefe 0,3 m."""
    m = Modell("tuerstock")
    z = random.Random(2)
    b, h = 2.28, 3.2
    for sx in (-1, 1):
        _stempel(m, (sx * (b + 0.12), 0, 0.0), (sx * (b - 0.1), 0, h), 0.13, GRUBENHOLZ, z)
        m.kasten((0.36, 0.3, 0.07), (sx * (b + 0.12), 0, 0.0), GRUBENHOLZ_ALT, fase=0.01, boden=True)          # Fußholz
        m.kasten((0.12, 0.2, 0.16), (sx * (b - 0.28), 0, h - 0.02), GRUBENHOLZ_ALT, fase=0.01, dreh=(0, sx * 24, 0))   # Keil
        m.kasten((0.03, 0.03, 0.5), (sx * (b + 0.02), -0.13, 1.5), ROST, fase=0.003, dreh=(0, sx * -3, 0))     # Klammer
    _stempel(m, (-b - 0.32, 0, h + 0.13), (b + 0.32, 0, h + 0.13), 0.145, GRUBENHOLZ, z)
    # Kopfhölzer zwischen Kappe und Firste
    for x in (-1.6, -0.5, 0.7, 1.7):
        m.kasten((0.5, 0.26, 0.09), (x, 0, h + 0.3), BOHLE, fase=0.008, dreh=(0, z.uniform(-4, 4), z.uniform(-10, 10)))
    m.fertig(verdeckung=0.75, weite=0.5)


@modell
def stahlbogen():
    """Stahlbogen (Gleitbogenausbau) der Bahnstollen: dreiteiliger Rinnenbogen mit Laschen, Fußplatten. Lichte Weite
    4,4 m, 3,5 m hoch, 0,14 m tief. Rostig, an den Laschen blank."""
    m = Modell("stahlbogen")
    b, h = 2.3, 3.48
    pfad = [(-b - 0.06, 0, 0.0), (-b, 0, 1.7)]
    for i in range(1, 12):
        a = math.pi - i * math.pi / 12
        pfad.append((math.cos(a) * b, 0, 1.7 + math.sin(a) * (h - 1.7)))
    pfad += [(b, 0, 1.7), (b + 0.06, 0, 0.0)]
    # Rinnenprofil: zwei schmale Stege und ein Rücken
    for dy, r in ((-0.05, 0.035), (0.05, 0.035)):
        m.rohr([(x, dy, zz) for x, _y, zz in pfad], r, ROST, 6, deckel=True)
    m.rohr([(x * 1.02, 0, zz * 1.008) for x, _y, zz in pfad], 0.05, ROST, 6)
    for sx in (-1, 1):
        m.kasten((0.3, 0.26, 0.03), (sx * (b + 0.06), 0, 0.0), ROST, fase=0.004, boden=True)
        # Laschen am Übergang Stiel/Kappe mit Schrauben
        a = math.radians(52)
        x, zz = sx * math.cos(a) * b, 1.7 + math.sin(a) * (h - 1.7)
        m.kasten((0.34, 0.2, 0.12), (x * 1.01, 0, zz), STAHL, fase=0.006, dreh=(0, sx * -(90 - 52), 0))
        for dy in (-0.07, 0.07):
            m.zylinder(0.02, 0.2, (x * 1.01, dy, zz - 0.1), STAHL_HELL, seiten=6, fase=0.002)
    m.fertig(verdeckung=0.7, weite=0.4)


@modell
def verzug():
    """Verzug unter der Firste: 2,4 m lange Schwartenbretter quer über zwei Ausbaubögen, lückig, eines gebrochen.
    4,5 × 2,4 m, hängt bei z = 0 (Unterkante) und folgt dem Bogen leicht."""
    m = Modell("verzug")
    z = random.Random(6)
    n = 15
    for i in range(n):
        x = -2.1 + i * 4.2 / (n - 1)
        if i in (4, 11) and z.random() < 0.9:
            continue
        hoch = -0.32 * (x / 2.1) ** 2
        lang = 2.4 if i != 7 else 1.3
        m.kasten((0.24, lang, 0.035), (x + z.uniform(-0.02, 0.02), 0 if i != 7 else -0.55, hoch + z.uniform(0, 0.03)), BOHLE if i % 3 else GRUBENHOLZ_ALT,
                 fase=0.006, dreh=(z.uniform(-1.5, 1.5), math.degrees(math.atan(-0.64 * x / 2.1 / 2.1)) * 1.0, z.uniform(-1.5, 1.5)))
    m.fertig(verdeckung=0.6, boden=False, weite=0.4)


@modell
def haengebruecke():
    """Hängebrücke von der Förderinsel zum Steg: 10,7 m lang (längs −y ab dem Ursprung), 1,7 m breit, Bohlen auf zwei
    Tragseilen, Handseile mit Hängern. Hängt in der Mitte 0,45 m durch; das Ende liegt 0,45 m tiefer als der Anfang
    (Krater._insel rechnet die Kollision mit denselben Zahlen)."""
    m = Modell("haengebruecke")
    z = random.Random(4)
    lang, breit, fall, durch = 10.7, 1.7, 0.45, 0.45

    def hoehe(s: float) -> float:
        u = s / lang
        return -fall * u - durch * 4 * u * (1 - u)

    n = 31
    for i in range(n):
        s = 0.2 + i * (lang - 0.4) / (n - 1)
        if i in (9, 22):
            continue                                   # zwei Bohlen fehlen
        steig = math.degrees(math.atan((hoehe(s + 0.1) - hoehe(s - 0.1)) / 0.2))
        m.kasten((breit + z.uniform(-0.06, 0.06), 0.27, 0.045), (z.uniform(-0.02, 0.02), -s, hoehe(s)), BOHLE if i % 4 else GRUBENHOLZ_ALT, fase=0.008,
                 dreh=(-steig, 0, z.uniform(-2.5, 2.5)))
    for sx in (-1, 1):
        m.rohr([(sx * (breit / 2 - 0.08), -s, hoehe(s) - 0.04) for s in [k * lang / 24 for k in range(25)]], 0.028, SEIL, 6)
        hand = [(sx * (breit / 2 + 0.04), -s, hoehe(s) + 1.05 - 0.12 * 4 * (s / lang) * (1 - s / lang))
                for s in [k * lang / 24 for k in range(25)]]
        m.rohr(hand, 0.022, SEIL, 6)
        for k in range(1, 24, 2):
            s = k * lang / 24
            m.rohr([(sx * (breit / 2 - 0.08), -s, hoehe(s)), hand[k]], 0.012, SEIL, 4)
        for ende, s in ((0, 0.0), (1, lang)):
            m.zylinder(0.09, 1.5, (sx * (breit / 2 + 0.04), -s, hoehe(s) - 0.25), GRUBENHOLZ, seiten=8, fase=0.01)
    m.fertig(verdeckung=0.6, boden=False, weite=0.4)


# --- Seilbahn und Grubenbahn ---------------------------------------------------------------------------------------------

LACK_GRUBE = Stoff("lack-grube", (0.5, 0.36, 0.08), 0.6, 0.45)        # abgegriffenes Grubengelb
LACK_LOK = Stoff("lack-lok", (0.2, 0.3, 0.24), 0.6, 0.45)
LAMPE_WARM = Stoff("leucht-lampe", (1.0, 0.78, 0.45), 0.3, 0.0, 2.5)
KUPFER = Stoff("kupfer", (0.72, 0.4, 0.22), 0.35, 1.0)
KUPFER_ALT = Stoff("kupfer-alt", (0.45, 0.3, 0.2), 0.5, 0.9)


def _rad(m: Modell, r: float, breite: float, ort, s: Stoff = None, speichen: int = 0, achse: str = "x") -> None:
    """Rad oder Scheibe um die x-Achse (achse „y“: um y); ort = Mitte. Mit Spurkranz, optional Speichen."""
    s = s or STAHL_DUNKEL
    dreh = (0, 90, 0) if achse == "x" else (-90, 0, 0)
    x, y, zz = ort
    start = (x - breite / 2, y, zz) if achse == "x" else (x, y - breite / 2, zz)
    if speichen:
        m.ring(r, breite * 0.5, (x, y, zz), s, 24, 6, (0, 90, 0) if achse == "x" else (90, 0, 0))
        m.zylinder(r * 0.22, breite, start, s, 10, dreh, 0.004)
        for i in range(speichen):
            a = i * math.pi / speichen
            if achse == "x":
                m.kasten((breite * 0.4, 2 * r, r * 0.12), (x, y, zz), s, 0.003, (math.degrees(a), 0, 0))
            else:
                m.kasten((2 * r, breite * 0.4, r * 0.12), (x, y, zz), s, 0.003, (0, math.degrees(a), 0))
    else:
        m.zylinder(r, breite, start, s, 18, dreh, 0.008)
        innen = (x - breite / 2 - 0.012, y, zz) if achse == "x" else (x, y - breite / 2 - 0.012, zz)
        m.zylinder(r + 0.03, 0.02, innen, s, 18, dreh, 0.004)


@modell
def seilbahnmast():
    """Mast der Kraterseilbahn: Fachwerkstütze aus zwei Stielen, oben das Joch mit zwei Seilscheiben (Tragseile bei
    x = ±0,55 in 3,55 m Höhe), am Fuß die Winde mit Handkurbel und eine Lampe. 3,9 m hoch."""
    m = Modell("seilbahnmast")
    for sx in (-1, 1):
        m.kasten((0.12, 0.12, 3.5), (sx * 0.2, 0, 0), ROST, 0.008, boden=True)
        m.kasten((0.3, 0.3, 0.03), (sx * 0.2, 0, 0), STAHL, 0.004, boden=True)
    for i in range(5):
        zz = 0.35 + i * 0.68
        m.rohr([(-0.2, 0, zz), (0.2, 0, zz + 0.6)] if i % 2 else [(0.2, 0, zz), (-0.2, 0, zz + 0.6)], 0.022, ROST, 6)
    m.kasten((1.5, 0.16, 0.14), (0, 0, 3.5), ROST, 0.01)
    for sx in (-1, 1):
        m.rohr([(sx * 0.2, 0, 2.9), (sx * 0.62, 0, 3.45)], 0.03, ROST, 6)
        _rad(m, 0.24, 0.07, (sx * 0.55, 0, 3.72), STAHL_DUNKEL, speichen=3, achse="x")
        m.kasten((0.05, 0.3, 0.42), (sx * 0.62, 0, 3.72), ROST, 0.006)
        m.kasten((0.05, 0.3, 0.42), (sx * 0.48, 0, 3.72), ROST, 0.006)
    # Winde am Fuß
    m.kasten((0.7, 0.5, 0.6), (0, -0.4, 0), LACK_GRUBE, 0.02, boden=True)
    m.zylinder(0.16, 0.5, (-0.25, -0.4, 0.78), STAHL_DUNKEL, 14, (0, 90, 0))
    m.rohr([(0.38, -0.4, 0.78), (0.52, -0.4, 0.78), (0.52, -0.4, 1.02), (0.62, -0.4, 1.02)], 0.018, STAHL_HELL, 6)
    m.zylinder(0.03, 0.14, (0.6, -0.4, 0.96), HOLZ, 8, (0, 90, 0))
    m.kasten((0.2, 0.16, 0.2), (0, -0.12, 2.55), STAHL_DUNKEL, 0.01)
    m.kugel(0.07, (0, -0.2, 2.47), LAMPE_WARM, 10)
    m.fertig(verdeckung=0.7, weite=0.5)


@modell
def gondel():
    """Gondel der Kraterseilbahn: offener Korb aus Winkelstahl mit Bohlenboden für zwei, Brüstung, Gehänge mit Laufwerk
    (zwei Rollen in 3,3 m Höhe über dem Gondelboden). 1,5 × 1,2 m. Ursprung = Mitte des Bodens."""
    m = Modell("gondel")
    b, t, h = 0.75, 0.6, 1.1
    for i in range(6):
        m.kasten((0.24, 2 * t, 0.04), (-b + 0.13 + i * 0.25, 0, 0), BOHLE, 0.006, boden=True)
    for sx in (-1, 1):
        for sy in (-1, 1):
            m.kasten((0.05, 0.05, h), (sx * b, sy * t, 0), LACK_GRUBE, 0.006, boden=True)
    for zz in (0.02, 0.55, h):
        for sy in (-1, 1):
            m.kasten((2 * b + 0.05, 0.04, 0.04), (0, sy * t, zz), LACK_GRUBE, 0.005)
        m.kasten((0.04, 2 * t, 0.04), (-b, 0, zz), LACK_GRUBE, 0.005)
        if zz < 0.3:
            m.kasten((0.04, 2 * t, 0.04), (b, 0, zz), LACK_GRUBE, 0.005)
    for sy in (-1, 1):
        m.kasten((2 * b, 0.012, 0.5), (0, sy * (t - 0.01), 0.28), GITTER, 0.0)
    m.kasten((0.012, 2 * t, 0.5), (-b + 0.01, 0, 0.28), GITTER, 0.0)
    # Gehänge: Bügel von den Stirnseiten zum Laufwerk
    for sx in (-1, 1):
        m.rohr([(sx * b, 0, h), (sx * 0.3, 0, 2.6), (sx * 0.22, 0, 3.1)], 0.028, ROST, 6, glatt=2)
    m.kasten((0.7, 0.1, 0.16), (0, 0, 3.12), ROST, 0.01)
    for sx in (-1, 1):
        _rad(m, 0.13, 0.05, (sx * 0.24, 0, 3.3), STAHL_DUNKEL, achse="y")
    m.kasten((0.16, 0.12, 0.12), (0, -t - 0.02, h + 0.14), STAHL_DUNKEL, 0.01)
    m.kugel(0.05, (0, -t - 0.09, h + 0.14), LAMPE_WARM, 8)
    m.fertig(verdeckung=0.65, boden=False, weite=0.4)


def _fahrgestell(m: Modell, lang: float, spur: float = 0.9, r: float = 0.2, s: Stoff = None) -> None:
    """Rahmen und vier Räder mit Achsen für alles, was auf dem Gleis steht (längs y)."""
    s = s or STAHL_DUNKEL
    for sy in (-1, 1):
        y = sy * (lang / 2 - 0.35)
        m.zylinder(0.035, spur + 0.2, (-(spur + 0.2) / 2, y, r), STAHL, 8, (0, 90, 0), 0.003)
        for sx in (-1, 1):
            _rad(m, r, 0.07, (sx * spur / 2, y, r), s)
    for sx in (-1, 1):
        m.kasten((0.07, lang, 0.12), (sx * (spur / 2 - 0.13), 0, r + 0.1), s, 0.008)


@modell
def draisine():
    """Handdraisine der Grube: Bohlenplattform auf vier Rädern (Spur 0,9 m), Wippe auf einem Bock in der Mitte, Sitzbank
    hinten, Handbremse, Grubenlampe vorn. 2,5 m lang (längs y, Fahrtrichtung −y), 1,35 m breit."""
    m = Modell("draisine")
    _fahrgestell(m, 2.5)
    for i in range(7):
        m.kasten((1.35, 0.33, 0.045), (0, -1.08 + i * 0.36, 0.44), BOHLE if i % 3 else GRUBENHOLZ_ALT, 0.008)
    m.kasten((1.39, 2.54, 0.06), (0, 0, 0.39), ROST, 0.008)
    # Bock mit Wippe
    for sx in (-1, 1):
        m.rohr([(sx * 0.3, -0.25, 0.46), (sx * 0.1, 0, 1.25), (sx * 0.3, 0.25, 0.46)], 0.03, LACK_GRUBE, 6)
    m.zylinder(0.03, 0.34, (-0.17, 0, 1.25), STAHL_HELL, 8, (0, 90, 0))
    m.kasten((0.08, 1.7, 0.07), (0, 0, 1.3), LACK_GRUBE, 0.01, dreh=(9, 0, 0))
    for sy, zz in ((-1, 1.43), (1, 1.17)):
        m.zylinder(0.022, 0.9, (-0.45, sy * 0.84, zz), HOLZ, 8, (0, 90, 0))
    m.rohr([(0, 0.25, 1.26), (0.05, 0.3, 0.6), (0.05, 0.6, 0.3)], 0.018, STAHL, 6)        # Schubstange zur Achse
    # Bank hinten, Bremse, Lampe vorn
    m.kasten((1.1, 0.3, 0.04), (0, 1.0, 0.82), BOHLE, 0.008)
    for sx in (-1, 1):
        m.kasten((0.05, 0.05, 0.36), (sx * 0.5, 1.0, 0.46), ROST, 0.005, boden=True)
    m.rohr([(0.6, 0.55, 0.46), (0.6, 0.5, 1.15), (0.6, 0.42, 1.2)], 0.018, STAHL_HELL, 6)
    m.kasten((0.14, 0.12, 0.2), (0, -1.2, 0.56), STAHL_DUNKEL, 0.01)
    m.zylinder(0.07, 0.04, (0, -1.28, 0.6), LAMPE_WARM, 10, (90, 0, 0))
    m.fertig(verdeckung=0.7, weite=0.4)


@modell
def hunt():
    """Förderwagen (Hunt) voller Rohkristall: genieteter Kasten mit schrägen Wänden auf vier Rädern, Kupplungshaken.
    1,7 m lang (längs y), 1,05 m breit, 1,15 m hoch. Die Kristalle leuchten schwach."""
    m = Modell("hunt")
    z = random.Random(21)
    _fahrgestell(m, 1.7, r=0.17)
    grau = Stoff("stahl-hunt", (0.24, 0.2, 0.17), 0.7, 0.6)
    # Kasten: Boden, vier schräge Wände
    m.kasten((0.7, 1.5, 0.04), (0, 0, 0.42), grau, 0.006)
    for sx in (-1, 1):
        m.kasten((0.035, 1.56, 0.74), (sx * 0.44, 0, 0.76), grau, 0.006, dreh=(0, sx * 13, 0))
        for i in range(4):
            m.kasten((0.03, 0.05, 0.74), (sx * 0.46, -0.6 + i * 0.4, 0.76), ROST, 0.004, dreh=(0, sx * 13, 0))
    for sy in (-1, 1):
        m.platte([(-0.36, 0), (0.36, 0), (0.53, 0.72), (-0.53, 0.72)], 0.035, (0, sy * 0.77 + 0.017, 0.42), grau, (90, 0, 0), 0.004)
        m.rohr([(0, sy * 0.8, 0.5), (0, sy * 0.95, 0.5), (0, sy * 0.95, 0.42)], 0.022, STAHL_DUNKEL, 6)
    m.kasten((1.14, 1.6, 0.04), (0, 0, 1.12), ROST, 0.008)
    m.kasten((0.98, 1.46, 0.06), (0, 0, 1.12), SCHWARZ, 0.0)
    # Ladung
    for i in range(9):
        _brocken(m, (z.uniform(-0.3, 0.3), z.uniform(-0.55, 0.55), 1.0 + z.uniform(0, 0.1)), (z.uniform(0.25, 0.45),) * 3, z, FELS, 1, False)
    for i in range(8):
        _kristall(m, Vector((z.uniform(-0.3, 0.3), z.uniform(-0.55, 0.55), 1.05)), Vector((z.uniform(-0.6, 0.6), z.uniform(-0.6, 0.6), 1.0)),
                  z.uniform(0.25, 0.5), z.uniform(0.04, 0.07), KRISTALL)
    m.fertig(verdeckung=0.75, weite=0.4)


@modell
def grubenlok():
    """Akku-Grubenlok „9“: niedriger Kasten mit Batterietrog, offener Führerstand hinten, Scheinwerfer und Glocke vorn,
    Puffer, Kuppelstangen. 3,6 m lang (längs y, Front bei −y), 1,25 m breit, 1,75 m hoch. Steht seit dem letzten Tag."""
    m = Modell("grubenlok")
    _fahrgestell(m, 3.0, r=0.26)
    m.kasten((1.2, 3.4, 0.22), (0, 0, 0.5), STAHL_DUNKEL, 0.015)
    # Batterietrog vorn mit Deckeln und Lüftungsschlitzen
    m.kasten((1.16, 2.0, 0.75), (0, -0.62, 0.6), LACK_LOK, 0.03, boden=True)
    for i in range(3):
        m.kasten((1.0, 0.56, 0.04), (0, -1.25 + i * 0.63, 1.36), LACK_LOK, 0.008)
        m.kasten((0.12, 0.05, 0.03), (0, -1.25 + i * 0.63 - 0.2, 1.39), STAHL_HELL, 0.004)
    for sx in (-1, 1):
        for i in range(8):
            m.kasten((0.012, 0.14, 0.03), (sx * 0.585, -1.4 + i * 0.22, 1.05), SCHWARZ, 0.0)
        m.kasten((0.02, 1.9, 0.09), (sx * 0.59, -0.62, 0.78), WARN, 0.0)
        m.rohr([(sx * 0.52, -1.02, 0.26), (sx * 0.52, 1.02, 0.26)], 0.025, STAHL_HELL, 6)       # Kuppelstange
    # Führerstand hinten: Rückwand, Dach auf vier Pfosten, Sitz, Fahrschalter
    m.kasten((1.16, 0.06, 1.1), (0, 1.62, 0.6), LACK_LOK, 0.01, boden=True)
    for sx in (-1, 1):
        m.kasten((0.05, 0.05, 1.12), (sx * 0.55, 0.45, 0.6), LACK_LOK, 0.006, boden=True)
        m.kasten((0.05, 0.05, 1.12), (sx * 0.55, 1.6, 0.6), LACK_LOK, 0.006, boden=True)
        m.kasten((0.04, 0.6, 0.5), (sx * 0.56, 1.3, 0.6), LACK_LOK, 0.008, boden=True)
    m.kasten((1.24, 1.3, 0.05), (0, 1.02, 1.74), LACK_LOK, 0.012)
    m.polster((0.5, 0.4, 0.1), (0, 1.3, 0.92), GUMMI, 4.0)
    m.kasten((0.3, 0.3, 0.45), (0, 1.3, 0.6), STAHL_DUNKEL, 0.01, boden=True)
    m.kasten((0.3, 0.22, 0.3), (-0.32, 0.52, 1.36), STAHL_DUNKEL, 0.015, boden=True)
    m.rohr([(-0.32, 0.56, 1.66), (-0.32, 0.66, 1.84)], 0.016, STAHL_HELL, 6)
    m.kugel(0.035, (-0.32, 0.67, 1.86), LAMPE_ROT, 8)
    # Front: Scheinwerfer, Glocke, Puffer, Nummer
    m.zylinder(0.15, 0.16, (0, -1.66, 1.12), STAHL_DUNKEL, 14, (90, 0, 0))
    m.zylinder(0.12, 0.02, (0, -1.83, 1.12), LAMPE_WARM, 14, (90, 0, 0))
    m.drehteil([(0.0, 0.0), (0.1, 0.0), (0.09, 0.07), (0.05, 0.13), (0.0, 0.14)], (0.38, -1.5, 1.4), MESSING, 12)
    for sx in (-1, 1):
        m.zylinder(0.045, 0.2, (sx * 0.4, -1.7, 0.52), STAHL, 10, (90, 0, 0))
        m.zylinder(0.1, 0.04, (sx * 0.4, -1.9, 0.52), STAHL, 12, (90, 0, 0))
        m.zylinder(0.045, 0.2, (sx * 0.4, 1.7, 0.52), STAHL, 10, (-90, 0, 0))
        m.zylinder(0.1, 0.04, (sx * 0.4, 1.9, 0.52), STAHL, 12, (-90, 0, 0))
    m.kasten((0.4, 0.015, 0.4), (0, -1.63, 0.82), WARN, 0.0)
    m.fertig(verdeckung=0.75, weite=0.5)


@modell
def prellbock():
    """Prellbock am Gleisende: zwei schräge Schienenstützen, Pufferbohle mit Warnanstrich. 1,5 m breit, 1,1 m hoch."""
    m = Modell("prellbock")
    for sx in (-1, 1):
        m.rohr([(sx * 0.45, 0.9, 0.0), (sx * 0.45, 0, 0.85)], 0.05, ROST, 6)
        m.kasten((0.09, 0.09, 0.95), (sx * 0.45, 0, 0), ROST, 0.008, boden=True)
    m.kasten((1.5, 0.18, 0.28), (0, -0.06, 0.82), GRUBENHOLZ, 0.015)
    m.kasten((1.52, 0.02, 0.2), (0, -0.16, 0.82), WARN, 0.0)
    m.fertig(verdeckung=0.7, weite=0.4)


@modell
def ladegestell():
    """Ladestation der Akku-Loks: Gestell mit vier Batterietrögen in zwei Etagen, dicke Kabel, Schalttafel mit
    Zeigerinstrumenten und Kontrolllampen. 3,0 m breit, 0,9 m tief, 2,3 m hoch. Rücken bei y = +0,45."""
    m = Modell("ladegestell")
    for sx in (-1.45, 0, 1.45):
        for sy in (-0.4, 0.4):
            m.kasten((0.07, 0.07, 2.0), (sx, sy, 0), ROST, 0.006, boden=True)
    for zz in (0.25, 1.15):
        m.kasten((3.0, 0.9, 0.06), (0, 0, zz), ROST, 0.008)
        for sx in (-0.72, 0.72):
            m.kasten((1.25, 0.72, 0.62), (sx, 0, zz + 0.03), LACK_LOK, 0.02, boden=True)
            m.kasten((1.1, 0.6, 0.03), (sx, 0, zz + 0.66), STAHL_DUNKEL, 0.006)
            for k in (-0.4, 0.4):
                m.zylinder(0.035, 0.07, (sx + k, 0.15, zz + 0.67), MESSING, 8)
            m.rohr([(sx + 0.4, 0.15, zz + 0.74), (sx + 0.55, 0.3, zz + 0.95), (sx + 0.62, 0.42, zz + 0.4)], 0.025, GUMMI, 6, glatt=2)
    m.kasten((1.3, 0.1, 0.5), (0, -0.38, 1.95), GEHAEUSE_DUNKEL, 0.012, boden=True)
    for i in range(3):
        m.zylinder(0.1, 0.03, (-0.4 + i * 0.4, -0.44, 2.25), MESSING, 14, (90, 0, 0))
        m.zylinder(0.085, 0.01, (-0.4 + i * 0.4, -0.465, 2.25), PAPIER, 14, (90, 0, 0))
    for i, st in enumerate((LAMPE_GRUEN, LAMPE_GRUEN, LAMPE_GELB, LAMPE_ROT)):
        m.kugel(0.03, (-0.45 + i * 0.3, -0.44, 2.05), st, 8)
    m.fertig(verdeckung=0.75, weite=0.5, wand=0.47)
