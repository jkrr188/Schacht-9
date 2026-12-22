#!/usr/bin/env python3
"""Netze für die Effekte der Waffen: Kristalle, Scherben, Brocken und Uhrwerk (spiel/assets/effekte/netze.glb).

    python3 blender/effekte_netze.py        (braucht pip install bpy==5.3.1)

Alles klein und kantig genug für Dutzende Teilchen (20 bis 300 Dreiecke), Flächen hart schattiert. Maße: Kristalle stehen
mit dem Fuß im Ursprung und sind einen Meter hoch (Godot +y), alles andere hat seine Mitte im Ursprung und ist etwa einen
Meter groß. Die Eckfarbe trägt Daten für kristall.gdshader: Rot = Höhe im Kristall (0 Fuß, 1 Spitze), Grün = Zufall je Teil.
"""

import math
import random
from pathlib import Path

import bpy   # isort: skip (bmesh gibt es erst, wenn bpy geladen ist)
import bmesh
from mathutils import Matrix, Vector

ZIEL = Path(__file__).resolve().parent.parent / "spiel" / "assets" / "effekte" / "netze.glb"


def leer():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def netz(name, bm, hoehe=None):
    """bm (Blender: z oben) als Objekt mit Eckfarben anhängen."""
    farbe = bm.loops.layers.color.new("Col")
    unten = min(v.co.z for v in bm.verts)
    oben = max(v.co.z for v in bm.verts)
    teil = bm.faces.layers.int.get("teil")
    for f in bm.faces:
        f.smooth = False
        z = random.Random(f[teil] if teil else 0).random()
        for l in f.loops:
            l[farbe] = ((l.vert.co.z - unten) / max(oben - unten, 1e-6), z, 0, 1)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(ob)
    return ob


def kristall_in(bm, z, laenge, dicke, lage=Matrix(), nr=0, spitz=0.3):
    """Sechskantiger Quarz: leicht verjüngt, ungleiche Kanten, schiefe Spitze aus mehreren Flächen."""
    teil = bm.faces.layers.int.get("teil") or bm.faces.layers.int.new("teil")
    n = 6
    r = [dicke * z.uniform(0.75, 1.15) for _ in range(n)]
    w = [2 * math.pi * (i + z.uniform(-0.16, 0.16)) / n for i in range(n)]
    ringe = []
    for h, k in ((0.0, 0.82), (laenge * 0.12, 1.0), (laenge * (1 - spitz), 0.86)):
        ringe.append([bm.verts.new(lage @ Vector((math.cos(a) * q * k, math.sin(a) * q * k, h + (z.uniform(-0.07, 0.07) * laenge if h > laenge * 0.5 else 0)))) for a, q in zip(w, r)])
    spitze = bm.verts.new(lage @ Vector((z.uniform(-0.3, 0.3) * dicke, z.uniform(-0.3, 0.3) * dicke, laenge)))
    flaechen = []
    for a, b in zip(ringe, ringe[1:]):
        for i in range(n):
            flaechen.append(bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i])))
    for i in range(n):
        flaechen.append(bm.faces.new((ringe[-1][i], ringe[-1][(i + 1) % n], spitze)))
    flaechen.append(bm.faces.new(ringe[0][::-1]))
    for f in flaechen:
        f[teil] = nr


def huelle(z, punkte, masse):
    bm = bmesh.new()
    for _ in range(punkte):
        v = Vector((z.gauss(0, 1), z.gauss(0, 1), z.gauss(0, 1))).normalized() * z.uniform(0.35, 0.5)
        bm.verts.new((v.x * masse[0], v.y * masse[1], v.z * masse[2]))
    e = bmesh.ops.convex_hull(bm, input=bm.verts)
    bmesh.ops.delete(bm, geom=[g for g in e["geom_interior"] if isinstance(g, bmesh.types.BMVert)], context="VERTS")
    return bm


def zahnrad(bm, r, zaehne, dicke, speichen):
    """Kleines Messingrad mit Zähnen, Speichen und Nabe."""
    aussen, innen = [], []
    schritte = zaehne * 4
    for seite in (-1, 1):
        a, i = [], []
        for k in range(schritte):
            w = 2 * math.pi * k / schritte
            q = r if k % 4 < 2 else r * 0.86
            a.append(bm.verts.new((math.cos(w) * q, math.sin(w) * q, seite * dicke / 2)))
            i.append(bm.verts.new((math.cos(w) * r * 0.68, math.sin(w) * r * 0.68, seite * dicke / 2)))
        aussen.append(a), innen.append(i)
    n = schritte
    for k in range(n):
        m = (k + 1) % n
        bm.faces.new((aussen[1][k], aussen[1][m], innen[1][m], innen[1][k]))
        bm.faces.new((aussen[0][m], aussen[0][k], innen[0][k], innen[0][m]))
        bm.faces.new((aussen[0][k], aussen[0][m], aussen[1][m], aussen[1][k]))
        bm.faces.new((innen[0][m], innen[0][k], innen[1][k], innen[1][m]))
    for s in range(speichen):
        bmesh.ops.create_cube(bm, size=1, matrix=Matrix.Rotation(2 * math.pi * s / speichen, 4, "Z") @ Matrix.Translation((r * 0.36, 0, 0)) @ Matrix.Diagonal((r * 0.7, r * 0.09, dicke * 0.7, 1)))
    bmesh.ops.create_cone(bm, cap_ends=True, segments=10, radius1=r * 0.16, radius2=r * 0.13, depth=dicke * 1.7)


def alles():
    leer()
    for i in range(3):
        z = random.Random(11 + i)
        bm = bmesh.new()
        kristall_in(bm, z, 1.0, 0.15 + 0.03 * i, nr=i, spitz=[0.26, 0.42, 0.2][i])
        netz(f"kristall_{i + 1}", bm)
    for i in range(2):   # Druse: Strauß aus Kristallen, die große Spitze in der Mitte
        z = random.Random(31 + i)
        bm = bmesh.new()
        kristall_in(bm, z, 1.0, 0.13, nr=1)
        for k in range(7 + 3 * i):
            w = 2 * math.pi * k / (7 + 3 * i) + z.uniform(-0.3, 0.3)
            neig = z.uniform(0.3, 0.95)
            lage = Matrix.Translation((math.cos(w) * 0.07, math.sin(w) * 0.07, 0)) @ Matrix.Rotation(w, 4, "Z") @ Matrix.Rotation(neig, 4, "Y")
            kristall_in(bm, z, z.uniform(0.35, 0.75) * (1.15 - neig * 0.4), z.uniform(0.045, 0.085), lage, nr=k + 2)
        netz(f"druse_{i + 1}", bm)
    for i in range(4):   # Scherben: flach, scharfkantig
        z = random.Random(51 + i)
        netz(f"scherbe_{i + 1}", huelle(z, 9, (0.55 + 0.2 * i % 0.4, 0.14, 1.15)))
    for i in range(3):
        z = random.Random(71 + i)
        netz(f"brocken_{i + 1}", huelle(z, 16, (1.0, 0.85, 0.75)))
    bm = bmesh.new()
    zahnrad(bm, 0.5, 18, 0.09, 4)
    netz("zahnrad_1", bm)
    bm = bmesh.new()
    zahnrad(bm, 0.5, 11, 0.13, 3)
    netz("zahnrad_2", bm)
    # Zeiger: verjüngte Klinge mit Ring, Drehpunkt im Ursprung, zeigt nach +y (Godot)
    bm = bmesh.new()
    p = [(-0.03, -0.18), (0.03, -0.18), (0.022, 0.3), (0.06, 0.42), (0.018, 0.56), (0.0, 1.0), (-0.018, 0.56), (-0.06, 0.42), (-0.022, 0.3)]
    u = [bm.verts.new((x, -0.012, y)) for x, y in p]
    o = [bm.verts.new((x, 0.012, y)) for x, y in p]
    bm.faces.new(u), bm.faces.new(o[::-1])
    for k in range(len(p)):
        m = (k + 1) % len(p)
        bm.faces.new((u[m], u[k], o[k], o[m]))
    netz("zeiger", bm)
    ZIEL.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(ZIEL), export_format="GLB", export_yup=True, export_materials="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=True)
    for o in bpy.context.collection.objects:
        print(o.name, len(o.data.polygons), "Dreiecke")


alles()
