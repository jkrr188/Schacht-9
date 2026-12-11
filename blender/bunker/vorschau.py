"""Vorschau der Requisiten: rendert jedes .glb aus spiel/assets/bunker/ schräg von vorn (Cycles, CPU) und legt die Bilder
zu einem Kontaktbogen zusammen.

    python3.13 blender/bunker/vorschau.py /tmp/bogen.png [name …]
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

ORDNER = Path(__file__).resolve().parents[2] / "spiel" / "assets" / "bunker"
GROESSE = 300


def _szene() -> None:
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.cycles.use_denoising = True
    sc.render.resolution_x = GROESSE
    sc.render.resolution_y = GROESSE
    sc.render.film_transparent = False
    welt = sc.world or bpy.data.worlds.new("welt")
    sc.world = welt
    welt.color = (0.05, 0.05, 0.055)
    try:
        welt.use_nodes = True
        welt.node_tree.nodes["Background"].inputs[0].default_value = (0.08, 0.08, 0.09, 1)
        welt.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    except Exception:
        pass


def _aufnehmen(pfad: Path, ziel: Path) -> None:
    _szene()
    bpy.ops.import_scene.gltf(filepath=str(pfad))
    netze = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    lo = Vector((1e9, 1e9, 1e9))
    hi = -lo
    for o in netze:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            lo = Vector(map(min, lo, w))
            hi = Vector(map(max, hi, w))
        # Eckfarben sichtbar machen: Farbe × Eckfarbe
        for mat in o.data.materials:
            if mat is None or not mat.node_tree:
                continue
            nodes = mat.node_tree.nodes
            bsdf = nodes.get("Principled BSDF")
            if bsdf is None or bsdf.inputs["Base Color"].is_linked:
                continue
            attr = nodes.new("ShaderNodeVertexColor")
            attr.layer_name = "Color"
            mix = nodes.new("ShaderNodeMix")
            mix.data_type = "RGBA"
            mix.blend_type = "MULTIPLY"
            mix.inputs[0].default_value = 1.0
            mix.inputs[6].default_value = bsdf.inputs["Base Color"].default_value
            mat.node_tree.links.new(attr.outputs[0], mix.inputs[7])
            mat.node_tree.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
    mitte = (lo + hi) / 2
    groesse = (hi - lo).length
    boden = bpy.data.objects.new("boden", bpy.data.meshes.new("boden"))
    bpy.context.scene.collection.objects.link(boden)
    import bmesh
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=groesse * 3)
    bm.to_mesh(boden.data)
    boden.location = (mitte.x, mitte.y, lo.z)
    mat = bpy.data.materials.new("boden")
    mat.diffuse_color = (0.25, 0.25, 0.25, 1)
    try:
        mat.use_nodes = True
        mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.2, 0.2, 0.2, 1)
    except Exception:
        pass
    boden.data.materials.append(mat)
    cam = bpy.data.objects.new("kamera", bpy.data.cameras.new("kamera"))
    bpy.context.scene.collection.objects.link(cam)
    cam.data.lens = 50
    richtung = Vector((0.55, -1.0, 0.45)).normalized()
    cam.location = mitte + richtung * groesse * 1.55
    cam.rotation_euler = (mitte - cam.location).to_track_quat("-Z", "Y").to_euler()
    bpy.context.scene.camera = cam
    for ort, kraft in (((2.5, -3, 4), 900), ((-3, -1, 2.5), 250), ((0, 3, 3), 300)):
        licht = bpy.data.objects.new("licht", bpy.data.lights.new("licht", "POINT"))
        licht.data.energy = kraft * groesse * groesse / 4
        licht.data.shadow_soft_size = 0.5 * groesse
        licht.location = mitte + Vector(ort) * groesse / 2
        bpy.context.scene.collection.objects.link(licht)
    bpy.context.scene.render.filepath = str(ziel)
    bpy.ops.render.render(write_still=True)


def main() -> None:
    argumente = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    bogen = Path(argumente[0] if argumente else "/tmp/bogen.png")
    namen = argumente[1:]
    dateien = sorted(ORDNER.glob("*.glb"))
    if namen:
        dateien = [d for d in dateien if d.stem in namen]
    bilder = []
    tmp = Path("/tmp/vorschau_einzeln")
    tmp.mkdir(exist_ok=True)
    for d in dateien:
        ziel = tmp / f"{d.stem}.png"
        _aufnehmen(d, ziel)
        bilder.append((d.stem, ziel))
    from PIL import Image, ImageDraw
    spalten = min(5, len(bilder))
    zeilen = math.ceil(len(bilder) / spalten)
    gesamt = Image.new("RGB", (spalten * GROESSE, zeilen * GROESSE), (20, 20, 20))
    stift = ImageDraw.Draw(gesamt)
    for i, (name, pfad) in enumerate(bilder):
        x, y = (i % spalten) * GROESSE, (i // spalten) * GROESSE
        gesamt.paste(Image.open(pfad).convert("RGB"), (x, y))
        stift.text((x + 6, y + 6), name, fill=(240, 220, 160))
    gesamt.save(bogen)
    print("Bogen:", bogen)


if __name__ == "__main__":
    main()
