"""
Render can canh dau / toc cua 1 Baller de duyet kieu toc (hair_locks.py).
Chay:  D:\\blender.exe -b --python tools/art/blender_hair_preview.py -- rookie [out_dir]
Ra:    <out_dir>/<key>_hair_front.png, _34.png, _side.png, _back.png, _top.png, _body.png
"""

import math
import os
import sys

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
KEY = argv[0] if argv else "rookie"
OUT = argv[1] if len(argv) > 1 else os.path.join(ROOT, "docs", "reference", "npc_hair_ui", "v2")
os.makedirs(OUT, exist_ok=True)
folder = argv[2] if len(argv) > 2 else os.path.join(ROOT, "assets", "ballers", KEY)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def material(name, tex_path, closest):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.72
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = bpy.data.images.load(tex_path, check_existing=True)
    tn.interpolation = "Closest" if closest else "Linear"
    nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
    return m


body_mat = material("body", os.path.join(folder, "body_atlas.png"), True)
head_mat = material("head", os.path.join(folder, "head_default.png"), False)
for fn in sorted(os.listdir(os.path.join(folder, "obj"))):
    if not fn.endswith(".obj"):
        continue
    bpy.ops.wm.obj_import(filepath=os.path.join(folder, "obj", fn), forward_axis="NEGATIVE_Z", up_axis="Y")
    for o in bpy.context.selected_objects:
        o.data.materials.clear()
        o.data.materials.append(material("hair", os.path.join(folder, "hair.png"), False) if fn.startswith("Hair") else head_mat if fn.startswith("Head") else body_mat)
        if fn.startswith(("Head", "Hair")):  # dung phap tuyen min cua file (Roblox cung dung phap tuyen trong .mesh)
            o.data.polygons.foreach_set("use_smooth", [True] * len(o.data.polygons))

world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.74, 0.9, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
scene.world = world
bpy.ops.object.light_add(type="SUN", location=(-4, 6, 10))
sun = bpy.context.object
sun.data.energy = 3.8
sun.rotation_euler = (math.radians(-40), math.radians(10), math.radians(150))
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam

# OBJ (-Z truoc) -> Blender: mat truoc nhin ve +Y; dau tai z ~ 1.6 (toa do HRP)
HEAD = Vector((0, 0, 1.75))


def shoot(name, direction, dist=4.2, lens=60, target=HEAD, res=(700, 700)):
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.data.lens = lens
    d = Vector(direction).normalized()
    cam.location = target + d * dist
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, "%s_hair_%s.png" % (KEY, name))
    bpy.ops.render.render(write_still=True)


shoot("front", (0, 1, 0.12))
shoot("34", (0.75, 0.75, 0.3))
shoot("side", (1, 0.05, 0.12))
shoot("back", (-0.35, -1, 0.3))
shoot("top", (0.2, 0.5, 1.2))
shoot("body", (0.35, 1, 0.15), dist=9.5, lens=50, target=Vector((0, 0, -0.3)), res=(600, 900))
print("[hair_preview] done -> " + OUT)
