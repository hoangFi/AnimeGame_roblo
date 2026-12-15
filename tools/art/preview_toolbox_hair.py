"""Xem nhanh mon toc xuat tu Toolbox (.obj): 4 goc (truoc, nghieng, ben, sau) ghep 1 anh.
blender -b --python tools/art/preview_toolbox_hair.py -- <hair.obj> <out.png>"""
import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index('--') + 1:]
src, out = a[0], a[1]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=src, forward_axis='NEGATIVE_Z', up_axis='Y')
obs = [o for o in bpy.context.scene.objects if o.type == 'MESH']
pts = [o.matrix_world @ v.co for o in obs for v in o.data.vertices]
lo = Vector([min(p[i] for p in pts) for i in range(3)]); hi = Vector([max(p[i] for p in pts) for i in range(3)])
c = (lo + hi) / 2; size = max(hi - lo)
print('HAIR_BOUNDS', [round(x, 3) for x in lo], [round(x, 3) for x in hi], 'verts', len(pts), 'objects', [o.name for o in obs])
m = bpy.data.materials.new('h'); m.use_nodes = True
m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (.08, .09, .12, 1)
for o in obs:
    o.data.materials.clear(); o.data.materials.append(m)
sc = bpy.context.scene; sc.render.engine = 'BLENDER_EEVEE'; sc.render.resolution_x = sc.render.resolution_y = 400
sc.world = bpy.data.worlds.new('w'); sc.world.use_nodes = True
sc.world.node_tree.nodes['Background'].inputs['Color'].default_value = (.75, .78, .85, 1)
for loc in ((-3, -4, 5), (4, -2, 3), (0, 5, 4)):
    l = bpy.data.lights.new('l', 'SUN'); l.energy = 3; ob = bpy.data.objects.new('l', l); sc.collection.objects.link(ob)
    ob.rotation_euler = (Vector((0, 0, 0)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.data.type = 'ORTHO'; cam.data.ortho_scale = size * 1.25
import tempfile, os
tiles = []
for i, ang in enumerate((0, -math.pi / 4, -math.pi / 2, math.pi)):
    cam.location = c + Vector((math.sin(ang), -math.cos(ang), 0.15)) * size * 4
    cam.rotation_euler = (c - cam.location).to_track_quat('-Z', 'Y').to_euler()
    p = os.path.join(tempfile.gettempdir(), 'hairprev_%d.png' % i); sc.render.filepath = p; bpy.ops.render.render(write_still=True); tiles.append(p)
imgs = [bpy.data.images.load(p) for p in tiles]
W = 400; res = bpy.data.images.new('sheet', W * 4, W)
import array
px = array.array('f', [0.0]) * (W * 4 * W * 4)
for k, im in enumerate(imgs):
    s = array.array('f', [0.0]) * (W * W * 4); im.pixels.foreach_get(s)
    for y in range(W):
        px[(y * W * 4 + k * W) * 4:(y * W * 4 + k * W + W) * 4] = s[y * W * 4:(y + 1) * W * 4]
res.pixels.foreach_set(px); res.filepath_raw = out; res.file_format = 'PNG'; res.save()
print('PREVIEW_OK', out)
