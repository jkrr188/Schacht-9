"""Werkzeug für die Requisiten des Bunkers: baut Modelle aus Python (Blender als Modul `bpy`, headless) und speichert sie als .glb.

Jedes Modell entsteht in einem einzigen Netz (ein Draw Call je Stoff). Bausteine: Kasten mit Fase, Zylinder, Drehteil
(Profil um die Hochachse), Rohr entlang eines Pfads, Ring, Polster (abgerundeter Quader). Am Ende glättet `fertig` die
Normalen (scharf ab 40°, gewichtete Normalen, damit große Flächen eben bleiben) und backt eine Umgebungsverdeckung in die
Eckfarben (COLOR_0): Fugen, Unterseiten und der Boden darunter werden dunkler. Godot multipliziert die Farbe mit dem Stoff.

Stoffe heißen `art` oder `art-zusatz` (z. B. `holz-dunkel`, `lack-rot`). In Godot ersetzt `Requisit` sie durch die
Werkstoffe des Bunkers (Stoffe.holz, Stoffe.metall, …) in der Grundfarbe aus dem Modell. Arten: siehe Requisit.ARTEN.

Koordinaten: Blender z oben, Modell-Vorderseite nach −y (in Godot +z). Maße in Metern, Fußpunkt bei z = 0.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import bpy  # noqa: I001  (bpy zuerst: richtet bmesh und mathutils ein)
import bmesh
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree

ZIEL = Path(__file__).resolve().parents[2] / "spiel" / "assets" / "bunker"


def leeren() -> None:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    for sammlung in (bpy.data.meshes, bpy.data.materials):
        for d in list(sammlung):
            if d.users == 0:
                sammlung.remove(d)


def _linear(c: float) -> float:
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _stoff(name: str, farbe, rau: float, metall: float, leucht: float, alpha: float = 1.0) -> bpy.types.Material:
    """Material im Modell. farbe wie in Godot (sRGB); glTF speichert linear, Godot rechnet beim Import zurück."""
    farbe = tuple(_linear(c) for c in farbe[:3])
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    if bsdf is None:
        bsdf = m.node_tree.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.inputs["Base Color"].default_value = (farbe[0], farbe[1], farbe[2], 1.0)
    bsdf.inputs["Roughness"].default_value = rau
    bsdf.inputs["Metallic"].default_value = metall
    if leucht > 0.0:
        bsdf.inputs["Emission Color"].default_value = (farbe[0], farbe[1], farbe[2], 1.0)
        bsdf.inputs["Emission Strength"].default_value = leucht
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            m.blend_method = "BLEND"
    m.diffuse_color = (farbe[0], farbe[1], farbe[2], alpha)
    return m


class Stoff:
    """Name und Aussehen eines Stoffs im Modell (Grundfarbe sRGB wie in Godot, Rauheit, Metall, Leuchtkraft, Deckkraft)."""

    def __init__(self, name: str, farbe, rau: float = 0.6, metall: float = 0.0, leucht: float = 0.0, alpha: float = 1.0,
                 eigen: bool = False):
        self.name = name
        self.eigen = eigen
        self.farbe = farbe
        self.rau = rau
        self.metall = metall
        self.leucht = leucht
        self.alpha = alpha


def _drehmatrix(dreh) -> Matrix:
    rx, ry, rz = (math.radians(w) for w in dreh)
    return (Matrix.Rotation(rz, 4, "Z") @ Matrix.Rotation(ry, 4, "Y") @ Matrix.Rotation(rx, 4, "X"))


class Modell:
    """Ein Requisit im Bau. Alle Bausteine landen in einem bmesh; Stoffe als Materialplätze."""

    def __init__(self, name: str):
        self.name = name
        self.bm = bmesh.new()
        self.stoffe: list[Stoff] = []
        self.zufall = random.Random(hash(name) & 0xFFFF)

    # --- Stoffe ------------------------------------------------------------------------------------------------

    def _platz(self, s: Stoff) -> int:
        for i, t in enumerate(self.stoffe):
            if t.name == s.name:
                return i
        self.stoffe.append(s)
        return len(self.stoffe) - 1

    def _einfuegen(self, teil: bmesh.types.BMesh, s: Stoff, m: Matrix) -> None:
        i = self._platz(s)
        for f in teil.faces:
            f.material_index = i
            f.smooth = True
        bmesh.ops.transform(teil, matrix=m, verts=teil.verts)
        netz = bpy.data.meshes.new("_teil")
        teil.to_mesh(netz)
        teil.free()
        self.bm.from_mesh(netz)
        bpy.data.meshes.remove(netz)

    # --- Bausteine ---------------------------------------------------------------------------------------------

    def kasten(self, groesse, ort=(0, 0, 0), s: Stoff = None, fase: float = 0.006, dreh=(0, 0, 0), segmente: int = 2,
               boden: bool = False) -> None:
        """Quader mit gefasten Kanten. ort = Mitte (boden=True: Mitte der Unterseite)."""
        g = Vector(groesse)
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        bmesh.ops.scale(t, vec=g, verts=t.verts)
        fase = min(fase, min(g) * 0.45)
        if fase > 0.0005:
            bmesh.ops.bevel(t, geom=list(t.edges), offset=fase, segments=segmente, profile=0.5, affect="EDGES",
                            clamp_overlap=True)
        o = Vector(ort) + (Vector((0, 0, g.z / 2)) if boden else Vector())
        self._einfuegen(t, s, Matrix.Translation(o) @ _drehmatrix(dreh))

    def zylinder(self, radius: float, hoehe: float, ort=(0, 0, 0), s: Stoff = None, seiten: int = 24, dreh=(0, 0, 0),
                 fase: float = 0.004, radius_oben: float | None = None, deckel: bool = True) -> None:
        """Zylinder (oder Kegelstumpf) längs der lokalen z-Achse, ort = Mitte der Unterseite."""
        ro = radius if radius_oben is None else radius_oben
        if fase > 0.0005 and deckel:
            f = min(fase, hoehe * 0.3, min(radius, ro) * 0.3)
            profil = [(0.0, 0.0), (radius - f, 0.0), (radius, f), (ro, hoehe - f), (ro - f, hoehe), (0.0, hoehe)]
        else:
            profil = [(0.0, 0.0), (radius, 0.0), (ro, hoehe), (0.0, hoehe)] if deckel else [(radius, 0.0), (ro, hoehe)]
        self.drehteil(profil, ort, s, seiten, dreh)

    def drehteil(self, profil, ort=(0, 0, 0), s: Stoff = None, seiten: int = 24, dreh=(0, 0, 0), bogen: float = 360.0) -> None:
        """Drehkörper: profil = [(radius, höhe), …] von unten nach oben; radius 0 schließt den Körper (Pol)."""
        t = bmesh.new()
        ringe = []
        voll = bogen >= 359.9
        n = seiten if voll else seiten + 1
        for r, z in profil:
            if r <= 1e-6:
                ringe.append([t.verts.new((0.0, 0.0, z))])
                continue
            ring = []
            for i in range(n):
                w = math.radians(bogen) * i / seiten
                ring.append(t.verts.new((r * math.cos(w), r * math.sin(w), z)))
            ringe.append(ring)
        for a, b in zip(ringe, ringe[1:]):
            if len(a) == 1 and len(b) == 1:
                continue
            for i in range(seiten if voll else seiten):
                j = (i + 1) % n if voll else i + 1
                if len(a) == 1:
                    t.faces.new((a[0], b[j], b[i]))
                elif len(b) == 1:
                    t.faces.new((a[i], a[j], b[0]))
                else:
                    t.faces.new((a[i], a[j], b[j], b[i]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        self._einfuegen(t, s, Matrix.Translation(Vector(ort)) @ _drehmatrix(dreh))

    def rohr(self, punkte, radius: float, s: Stoff = None, seiten: int = 12, deckel: bool = True, glatt: int = 0) -> None:
        """Rohr entlang eines Polygonzugs (Punkte im Modell). glatt = Unterteilungen je Abschnitt (Catmull-Rom)."""
        p = [Vector(q) for q in punkte]
        if glatt > 0 and len(p) > 2:
            fein = []
            for i in range(len(p) - 1):
                a = p[i - 1] if i > 0 else p[i]
                d = p[i + 2] if i + 2 < len(p) else p[i + 1]
                b, c = p[i], p[i + 1]
                for k in range(glatt + 1):
                    u = k / (glatt + 1)
                    fein.append(0.5 * ((2 * b) + (-a + c) * u + (2 * a - 5 * b + 4 * c - d) * u * u
                                       + (-a + 3 * b - 3 * c + d) * u * u * u))
            fein.append(p[-1])
            p = fein
        t = bmesh.new()
        ringe = []
        vor = None
        for i, q in enumerate(p):
            if i == 0:
                tang = (p[1] - p[0]).normalized()
            elif i == len(p) - 1:
                tang = (p[-1] - p[-2]).normalized()
            else:
                tang = ((p[i] - p[i - 1]).normalized() + (p[i + 1] - p[i]).normalized()).normalized()
            if vor is None:
                hilfe = Vector((0, 0, 1)) if abs(tang.z) < 0.9 else Vector((1, 0, 0))
                vor = tang.cross(hilfe).normalized()
            else:
                vor = (vor - tang * vor.dot(tang)).normalized()
            seit = tang.cross(vor).normalized()
            # an Knicken den Ring aufweiten, damit das Rohr nicht dünner wird
            skala = 1.0
            if 0 < i < len(p) - 1:
                cosw = max(0.3, (p[i] - p[i - 1]).normalized().dot(tang))
                skala = 1.0 / cosw
            ring = []
            for k in range(seiten):
                w = 2 * math.pi * k / seiten
                ring.append(t.verts.new(q + (vor * math.cos(w) * skala + seit * math.sin(w)) * radius))
            ringe.append(ring)
        for a, b in zip(ringe, ringe[1:]):
            for k in range(seiten):
                t.faces.new((a[k], a[(k + 1) % seiten], b[(k + 1) % seiten], b[k]))
        if deckel:
            t.faces.new(list(reversed(ringe[0])))
            t.faces.new(ringe[-1])
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        self._einfuegen(t, s, Matrix.Identity(4))

    def ring(self, radius: float, dicke: float, ort=(0, 0, 0), s: Stoff = None, seiten: int = 32, quer: int = 10,
             dreh=(0, 0, 0)) -> None:
        """Torus in der lokalen xy-Ebene."""
        t = bmesh.new()
        ringe = []
        for i in range(seiten):
            w = 2 * math.pi * i / seiten
            mitte = Vector((math.cos(w), math.sin(w), 0))
            ring = []
            for k in range(quer):
                v = 2 * math.pi * k / quer
                ring.append(t.verts.new(mitte * (radius + dicke * math.cos(v)) + Vector((0, 0, dicke * math.sin(v)))))
            ringe.append(ring)
        for i in range(seiten):
            a, b = ringe[i], ringe[(i + 1) % seiten]
            for k in range(quer):
                t.faces.new((a[k], b[k], b[(k + 1) % quer], a[(k + 1) % quer]))
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        self._einfuegen(t, s, Matrix.Translation(Vector(ort)) @ _drehmatrix(dreh))

    def polster(self, groesse, ort=(0, 0, 0), s: Stoff = None, rund: float = 5.0, teilung: int = 8, dreh=(0, 0, 0),
                boden: bool = True, bauch: float = 0.0) -> None:
        """Abgerundeter Quader (Superellipsoid): Kissen, Sitze, Lehnen. rund 2 = Kugel, groß = Kasten.
        bauch wölbt Ober- und Unterseite zusätzlich (Meter in der Mitte)."""
        g = Vector(groesse) / 2
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=2.0)
        bmesh.ops.subdivide_edges(t, edges=list(t.edges), cuts=teilung - 1, use_grid_fill=True)
        for v in t.verts:
            p = v.co
            n = (abs(p.x) ** rund + abs(p.y) ** rund + abs(p.z) ** rund) ** (1.0 / rund)
            m = max(abs(p.x), abs(p.y), abs(p.z))
            q = p * (m / n if n > 0 else 1.0)
            w = Vector((q.x * g.x, q.y * g.y, q.z * g.z))
            if bauch:
                w.z += math.copysign(bauch, q.z) * max(0.0, 1 - q.x * q.x) * max(0.0, 1 - q.y * q.y) * abs(q.z)
            v.co = w
        o = Vector(ort) + (Vector((0, 0, g.z)) if boden else Vector())
        self._einfuegen(t, s, Matrix.Translation(o) @ _drehmatrix(dreh))

    def platte(self, punkte, dicke: float, ort=(0, 0, 0), s: Stoff = None, dreh=(0, 0, 0), fase: float = 0.004) -> None:
        """Flaches Prisma aus einem Umriss (Punkte in xy, gegen den Uhrzeigersinn), dicke nach oben."""
        t = bmesh.new()
        unten = [t.verts.new((x, y, 0.0)) for x, y in punkte]
        f = t.faces.new(unten)
        r = bmesh.ops.extrude_face_region(t, geom=[f])
        neu = [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]
        bmesh.ops.translate(t, vec=(0, 0, dicke), verts=neu)
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        if fase > 0.0005:
            bmesh.ops.bevel(t, geom=list(t.edges), offset=min(fase, dicke * 0.4), segments=2, profile=0.5,
                            affect="EDGES", clamp_overlap=True)
        self._einfuegen(t, s, Matrix.Translation(Vector(ort)) @ _drehmatrix(dreh))

    def kugel(self, radius: float, ort=(0, 0, 0), s: Stoff = None, seiten: int = 16) -> None:
        ringe = max(4, seiten // 2)
        profil = [(radius * math.sin(math.pi * i / ringe), -radius * math.cos(math.pi * i / ringe)) for i in range(ringe + 1)]
        profil[0] = (0.0, -radius)
        profil[-1] = (0.0, radius)
        self.drehteil(profil, ort, s, seiten)

    def spiegeln_x(self, baustein, *args, **kw) -> None:
        """Ruft einen Baustein zweimal auf: wie angegeben und an x gespiegelt (ort[0] → −ort[0])."""
        baustein(*args, **kw)
        if "ort" in kw:
            o = list(kw["ort"])
            o[0] = -o[0]
            kw["ort"] = tuple(o)
        baustein(*args, **kw)

    # --- Fertigstellen -----------------------------------------------------------------------------------------

    def fertig(self, verdeckung: float = 0.75, boden: bool = True, wand: float | None = None, weite: float = 0.5,
               strahlen: int = 40) -> Path:
        """Netz bauen, Normalen glätten, Verdeckung backen und als glb unter spiel/assets/bunker/ speichern.
        boden: Der Fußboden bei z = 0 verdeckt mit. wand: y-Wert einer Wand hinter dem Modell (Wandmöbel).

        Stoffe gleicher Art, Rauheit und Metall werden zu einem Material zusammengelegt (ein Draw Call); ihre Farbe
        steht dann in den Eckfarben, das Material ist weiß. Eigene Materialien behalten nur leuchtende, durchsichtige
        und mit eigen=True markierte Stoffe (in Godot einzeln umfärbbar)."""
        bmesh.ops.remove_doubles(self.bm, verts=self.bm.verts, dist=0.0002)
        gruppen: list[tuple] = []
        zuordnung = []
        for st in self.stoffe:
            art = st.name.split("-")[0]
            if st.eigen or st.leucht > 0 or st.alpha < 1.0:
                schluessel = ("eigen", st.name)
            else:
                # Rauheit und Metall in groben Stufen, damit möglichst wenige Materialien entstehen
                rau = min((0.3, 0.6, 0.9), key=lambda w: abs(w - st.rau))
                metall = min((0.0, 0.5, 0.9), key=lambda w: abs(w - st.metall))
                schluessel = (art, rau, metall)
            if schluessel not in gruppen:
                gruppen.append(schluessel)
            zuordnung.append(gruppen.index(schluessel))
        farbe_je_flaeche = []
        for f in self.bm.faces:
            st = self.stoffe[f.material_index]
            eigen = gruppen[zuordnung[f.material_index]][0] == "eigen"
            farbe_je_flaeche.append((1.0, 1.0, 1.0) if eigen else tuple(_linear(c) for c in st.farbe[:3]))
            f.material_index = zuordnung[f.material_index]
        netz = bpy.data.meshes.new(self.name)
        self.bm.to_mesh(netz)
        self.bm.free()
        namen: dict[str, int] = {}
        for g in gruppen:
            if g[0] == "eigen":
                st = next(t for t in self.stoffe if t.name == g[1])
                netz.materials.append(_stoff(st.name, st.farbe, st.rau, st.metall, st.leucht, st.alpha))
            else:
                art, rau, metall = g
                namen[art] = namen.get(art, 0) + 1
                name = art if namen[art] == 1 else f"{art}.{namen[art]}"
                netz.materials.append(_stoff(f"{self.name}:{name}", (1.0, 1.0, 1.0), rau, metall, 0.0))
                netz.materials[-1].name = f"{self.name}:{name}"
        obj = bpy.data.objects.new(self.name, netz)
        bpy.context.scene.collection.objects.link(obj)
        netz.set_sharp_from_angle(angle=math.radians(40.0))
        mod = obj.modifiers.new("gewichtet", "WEIGHTED_NORMAL")
        mod.keep_sharp = True
        mod.weight = 50
        bpy.context.view_layer.objects.active = obj
        obj.select_set(True)
        bpy.ops.object.modifier_apply(modifier=mod.name)
        hell = _verdeckung(obj, weite, boden, wand, strahlen) if verdeckung > 0 else [0.0] * len(netz.vertices)
        attr = netz.color_attributes.new("Color", "FLOAT_COLOR", "CORNER")
        for poly in netz.polygons:
            fr, fg, fb = farbe_je_flaeche[poly.index]
            for li in poly.loop_indices:
                h = max(0.18, 1.0 - verdeckung * hell[netz.loops[li].vertex_index])
                attr.data[li].color = (fr * h, fg * h, fb * h, 1.0)
        netz.color_attributes.active_color = attr
        ZIEL.mkdir(parents=True, exist_ok=True)
        pfad = ZIEL / f"{self.name}.glb"
        for o in bpy.context.scene.objects:
            o.select_set(o == obj)
        bpy.ops.export_scene.gltf(filepath=str(pfad), export_format="GLB", use_selection=True, export_apply=True,
                                  export_yup=True, export_normals=True, export_vertex_color="ACTIVE",
                                  export_all_vertex_colors=False, export_materials="EXPORT", export_image_format="NONE",
                                  export_extras=False, export_cameras=False, export_lights=False)
        dreiecke = sum(len(p.vertices) - 2 for p in netz.polygons)
        print(f"  {self.name}: {len(netz.vertices)} Ecken, {dreiecke} Dreiecke, {len(gruppen)} Materialien")
        bpy.data.objects.remove(obj, do_unlink=True)
        return pfad


def _verdeckung(obj, weite: float, boden: bool, wand, strahlen: int) -> list[float]:
    """Umgebungsverdeckung je Ecke (Strahlen in die Halbkugel um die Normale), 0 = frei, 1 = ganz verdeckt."""
    netz = obj.data
    bm = bmesh.new()
    bm.from_mesh(netz)
    bm.verts.ensure_lookup_table()
    bvh = BVHTree.FromBMesh(bm)
    zufall = random.Random(5)
    richtungen = []
    for i in range(strahlen):
        # gleichmäßig über die Halbkugel (Fibonacci), kosinusgewichtet
        u = (i + 0.5) / strahlen
        w = i * 2.399963
        r = math.sqrt(u)
        richtungen.append(Vector((r * math.cos(w), r * math.sin(w), math.sqrt(max(0.0, 1 - u)))))
    werte = []
    for v in bm.verts:
        n = v.normal if v.normal.length > 0.1 else Vector((0, 0, 1))
        hilfe = Vector((1, 0, 0)) if abs(n.x) < 0.9 else Vector((0, 1, 0))
        a = n.cross(hilfe).normalized()
        b = n.cross(a)
        start = v.co + n * 0.002
        zu = 0.0
        dreh = zufall.random() * math.tau
        for d in richtungen:
            x = d.x * math.cos(dreh) - d.y * math.sin(dreh)
            y = d.x * math.sin(dreh) + d.y * math.cos(dreh)
            r = (a * x + b * y + n * d.z).normalized()
            treffer = bvh.ray_cast(start, r, weite)
            dist = treffer[3] if treffer[0] is not None else None
            if dist is not None and treffer[1].dot(r) > 0.0:
                dist = None   # Rückseite getroffen: Die Ecke liegt in einem anderen Teil, das zählt nicht
            if boden and r.z < -1e-4:
                t = max(0.0, start.z) / -r.z
                if t < weite and (dist is None or t < dist):
                    dist = t
            if wand is not None and r.y > 1e-4:
                t = (wand - start.y) / r.y
                if 0 <= t < weite and (dist is None or t < dist):
                    dist = t
            if dist is not None:
                zu += 1.0 - (max(0.0, dist) / weite) ** 0.5 * 0.6
        werte.append(zu / strahlen)
    bm.free()
    return werte
