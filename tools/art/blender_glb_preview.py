"""
Render xem 1 file .glb (mau tham khao): 4 goc (truoc, 3/4, ben, sau) + anh gop.
Chay:  D:\\blender.exe -b --python tools/art/blender_glb_preview.py -- <file.glb> <out_dir> [ten]
File .glb la du lieu khong tin cay: chi import hinh/texture de xem, khong chay gi trong do.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
GLB, OUT = argv[0], argv[1]
NAME = argv[2] if len(argv) > 2 else os.path.splitext(os.path.basename(GLB))[0]
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=GLB)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
mn = Vector((1e9, 1e9, 1e9))
mx = Vector((-1e9, -1e9, -1e9))
for o in meshes:
    for c in o.bound_box:
        w = o.matrix_world @ Vector(c)
        mn = Vector((min(mn[i], w[i]) for i in range(3)))
        mx = Vector((max(mx[i], w[i]) for i in range(3)))
ctr = (mn + mx) / 2
size = max((mx - mn)[i] for i in range(3))
tris = sum(len(o.data.polygons) for o in meshes)
print("[glb_preview] %s meshes=%d polys=%d size=%.2f center=%s" % (NAME, len(meshes), tris, size, tuple(round(v, 2) for v in ctr)))

world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.82, 0.84, 0.88, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 1.0
scene.world = world
bpy.ops.object.light_add(type="SUN", location=(4, -6, 10))
sun = bpy.context.object
sun.data.energy = 3.2
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(30))
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam
scene.render.resolution_x = scene.render.resolution_y = 600
cam.data.lens = 60
dist = size * 2.1
for nm, d in (("front", (0, -1, 0.15)), ("34", (0.75, -0.75, 0.3)), ("side", (1, 0, 0.15)), ("back", (-0.3, 1, 0.3))):
    v = Vector(d).normalized()
    cam.location = ctr + v * dist
    cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, "%s_%s.png" % (NAME, nm))
    bpy.ops.render.render(write_still=True)
print("[glb_preview] done")
