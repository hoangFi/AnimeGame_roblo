"""
Blender (headless): lap rap 6 Baller tu assets/ballers/<key>/obj, gan texture, render anh duyet, luu .blend + FBX.
Chay:  D:\\blender.exe -b --python tools/art/blender_cast.py
Ra:    assets/ballers/cast.blend (moi nhan vat 1 collection, co the mo de chinh tay)
       assets/ballers/<key>/<key>.fbx
       assets/ballers/_preview/lineup_front.png, lineup_34.png, <key>_turn.png
"""

import json
import math
import os

import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
BASE = os.path.join(ROOT, "assets", "ballers")
PREV = os.path.join(BASE, "_preview")
os.makedirs(PREV, exist_ok=True)
ORDER = ["rookie", "buck", "duck", "airking", "void", "solarius"]
# tuy chon: -- <ten dot> <key...>  -> chi dung cac key nay, anh ra _preview/<ten dot>_lineup_*.png, khong ghi de cast.blend
import sys  # noqa: E402
_args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
TAG = _args[0] + "_" if _args else ""
if _args:
    ORDER = _args[1:]
SPACING = 4.2

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene


def material(name, tex_path):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.65
    img = bpy.data.images.load(tex_path, check_existing=True)
    tn = nt.nodes.new("ShaderNodeTexImage")
    tn.image = img
    tn.interpolation = "Closest" if "atlas" in tex_path else "Linear"
    nt.links.new(tn.outputs["Color"], bsdf.inputs["Base Color"])
    return m


chars = {}
for i, key in enumerate(ORDER):
    folder = os.path.join(BASE, key)
    if not os.path.isdir(folder):
        continue
    info = json.load(open(os.path.join(folder, "info.json")))
    coll = bpy.data.collections.new(info["name"])
    scene.collection.children.link(coll)
    body_mat = material(key + "_body", os.path.join(folder, "body_atlas.png"))
    head_mat = material(key + "_head", os.path.join(folder, "head_default.png"))
    objs = []
    for fn in sorted(os.listdir(os.path.join(folder, "obj"))):
        if not fn.endswith(".obj"):
            continue
        bpy.ops.wm.obj_import(filepath=os.path.join(folder, "obj", fn), forward_axis="NEGATIVE_Z", up_axis="Y")
        for o in bpy.context.selected_objects:
            o.name = key + "_" + fn[:-4]
            o.data.materials.clear()
            o.data.materials.append(material(key + "_hair", os.path.join(folder, "hair.png")) if fn.startswith("Hair") else head_mat if fn.startswith("Head") else body_mat)
            for c in o.users_collection:
                c.objects.unlink(o)
            coll.objects.link(o)
            objs.append(o)
    # FBX cua rieng nhan vat (o goc toa do)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=os.path.join(folder, key + ".fbx"), use_selection=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", add_leaf_bones=False, bake_anim=False, path_mode="COPY", embed_textures=True)
    # xep hang (OBJ -Z truoc -> Blender: mat truoc nhin ve +Y)
    for o in objs:
        o.location.x += (i - (len(ORDER) - 1) / 2) * SPACING
    chars[key] = objs

# San + den + troi
bpy.ops.mesh.primitive_plane_add(size=60, location=(0, 0, -3.192))
floor = bpy.context.object
fm = bpy.data.materials.new("floor")
fm.use_nodes = True
fm.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.24, 0.26, 0.29, 1)
floor.data.materials.append(fm)
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.78, 0.95, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.8
scene.world = world
bpy.ops.object.light_add(type="SUN", location=(-4, 6, 10))
sun = bpy.context.object
sun.data.energy = 4.0
sun.rotation_euler = (math.radians(-42), math.radians(8), math.radians(152))
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam


def shoot(path, loc, target, lens=50, res=(1600, 700)):
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.data.lens = lens
    cam.location = Vector(loc)
    cam.rotation_euler = (Vector(target) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


W_ = max(1.0, len(ORDER) / 6)
shoot(os.path.join(PREV, TAG + "lineup_front.png"), (0, 26 * W_, 1.2), (0, 0, -0.6), lens=42, res=(int(1600 * min(W_, 2.2)), 700))
shoot(os.path.join(PREV, TAG + "lineup_34.png"), (-16 * W_, 20 * W_, 6 * W_), (0, 0, -0.8), lens=40, res=(int(1600 * min(W_, 2.2)), 700))
for i, key in enumerate(ORDER):
    if key not in chars:
        continue
    x = (i - (len(ORDER) - 1) / 2) * SPACING
    shoot(os.path.join(PREV, key + "_front.png"), (x, 9.5, 0.8), (x, 0, -0.4), lens=50, res=(700, 900))
    shoot(os.path.join(PREV, key + "_back.png"), (x - 3.5, -8.5, 2.0), (x, 0, -0.2), lens=50, res=(700, 900))
if not TAG:
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BASE, "cast.blend"))
print("[blender_cast] done")
