"""
Render RIENG TUNG mesh trong 1 file .glb (an cac mesh khac), anh gop vao 1 luoi.
Chay:  D:\\blender.exe -b --python tools/art/blender_glb_each.py -- <file.glb> <out.png> [cot]
In ra: ten, so tam giac, kich thuoc the gioi, ten anh (texture) cua tung mesh.
File .glb la du lieu khong tin cay: chi import hinh de xem.
"""

import math
import os
import sys

import bpy
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
GLB, OUT = argv[0], argv[1]
COLS = int(argv[2]) if len(argv) > 2 else 4
CELL = 320

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=GLB)
dg = bpy.context.evaluated_depsgraph_get()
meshes = [o for o in scene.objects if o.type == "MESH"]


def wbox(o):
    ev = o.evaluated_get(dg)
    me = ev.to_mesh()
    pts = [ev.matrix_world @ v.co for v in me.vertices]
    ev.to_mesh_clear()
    if not pts:
        return None
    mn = Vector((min(p[i] for p in pts) for i in range(3)))
    mx = Vector((max(p[i] for p in pts) for i in range(3)))
    return mn, mx


world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.82, 0.84, 0.88, 1)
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
cam.data.lens = 60
scene.render.resolution_x = scene.render.resolution_y = CELL

shots = []
for i, o in enumerate(meshes):
    b = wbox(o)
    if not b:
        continue
    mn, mx = b
    ctr, size = (mn + mx) / 2, max((mx - mn)[k] for k in range(3))
    imgs = []
    for s in o.material_slots:
        if s.material and s.material.use_nodes:
            for n in s.material.node_tree.nodes:
                if n.type == "TEX_IMAGE" and n.image:
                    imgs.append(n.image.name)
    print("[each] %d %s tris=%d size=%.2f dims=(%.2f,%.2f,%.2f) imgs=%s" % (i, o.name, len(o.data.polygons), size, *(mx - mn), imgs[:2]))
    for p in meshes:
        p.hide_render = p is not o
    for nm, d in (("front", (0, -1, 0.15)), ("34", (0.75, -0.75, 0.3))):
        v = Vector(d).normalized()
        cam.data.clip_start = size * 0.02
        cam.data.clip_end = size * 20
        cam.location = ctr + v * size * 2.0
        cam.rotation_euler = (ctr - cam.location).to_track_quat("-Z", "Y").to_euler()
        path = os.path.join(os.path.dirname(OUT), "%s_%02d_%s.png" % (os.path.splitext(os.path.basename(OUT))[0], i, nm))
        scene.render.filepath = path
        bpy.ops.render.render(write_still=True)
        shots.append((i, nm, path))

print("[each] done")
