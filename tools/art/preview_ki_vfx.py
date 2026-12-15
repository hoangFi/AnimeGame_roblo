"""Anh minh hoa (concept) KiVFX tren Goko v6 - KHONG phai anh chup Roblox Studio.
Ngon lua khi = hinh non mong phat sang trong suot xep quanh nguoi; Gold: toc vang + tia dien + vong song duoi chan + bong khi.
Chay: blender -b assets/exports/Goko_R6_v6/Goko_R6.blend --python tools/art/preview_ki_vfx.py -- <out_dir>"""
import bpy, bmesh, math, random, sys
from mathutils import Vector, Matrix
out = sys.argv[sys.argv.index('--') + 1]
sc = bpy.context.scene

def srgb(c): return tuple((x / 255) ** 2.2 for x in c)

def emat(name, col, strength, alpha):
    m = bpy.data.materials.new(name); m.use_nodes = True
    bs = m.node_tree.nodes['Principled BSDF']
    bs.inputs['Base Color'].default_value = srgb(col) + (1,)
    bs.inputs['Emission Color'].default_value = srgb(col) + (1,)
    bs.inputs['Emission Strength'].default_value = strength
    bs.inputs['Alpha'].default_value = alpha
    try: m.surface_render_method = 'BLENDED'
    except Exception: m.blend_method = 'BLEND'
    m.use_backface_culling = False
    return m

def tongue(col, base, h, w, tilt, mat):
    bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=w, radius2=0, depth=h, location=(0, 0, 0))
    o = bpy.context.object; o.data.materials.append(mat)
    for v in o.data.vertices: v.co.z += h / 2
    # cong nhe: dinh nghieng theo tilt
    for v in o.data.vertices:
        t = v.co.z / h
        v.co.x += tilt.x * t * t * h; v.co.y += tilt.y * t * t * h
        v.co.y *= .45
    o.location = base
    o.rotation_euler = (0, 0, math.atan2(base.y, base.x) - math.pi / 2)
    col.objects.link(o); bpy.context.scene.collection.objects.unlink(o)
    return o

def aura(name, edge, core, seed):
    random.seed(seed)
    col = bpy.data.collections.new(name); sc.collection.children.link(col)
    m_edge = emat(name + 'Edge', edge, 5, .22); m_core = emat(name + 'Core', core, 7, .25)
    m_glow = emat(name + 'Glow', edge, 2.5, .07)
    # ngon lua chi o vien ngoai va phia sau (mat truoc de trong cho thay nhan vat), giong tham so KiVFX:
    # hat sinh tren be mat tru om nguoi, bay len va keo dai (Squash am)
    for layer, mat, n in [(0, m_edge, 60), (1, m_core, 26)]:
        for i in range(n):
            a = random.uniform(-.15 * math.pi, 1.15 * math.pi)  # nua sau + hai ben (y >= 0 la phia sau)
            z = random.uniform(-2.0, 3.2)
            rx = 2.25 + random.uniform(-.15, .25) - (.5 if z > 2.4 else 0)
            ry = 1.0 + (.3 if layer == 0 else 0)
            base = Vector((math.cos(a) * rx * (1 if layer == 0 else .92), math.sin(a) * ry + .1, z))
            h = random.uniform(1.3, 2.4) * (1.35 if z > 1.8 else 1) * (1 if layer == 0 else .75)
            tongue(col, base, h, random.uniform(.25, .42) * (1 if layer == 0 else .7), Vector((math.cos(a) * .3, 0, 0)), mat)
    # ngon dinh: vuon cao tren dau
    for i in range(9):
        x = random.uniform(-1.4, 1.4)
        tongue(col, Vector((x, random.uniform(.4, .9), 3.5)), random.uniform(1.8, 3.0) * (1 - abs(x) / 3), random.uniform(.35, .55), Vector((x * .15, 0, 0)), m_edge)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1, location=(0, .5, .9))
    g = bpy.context.object; g.scale = (3.0, 1.2, 4.2); g.data.materials.append(m_glow)
    col.objects.link(g); sc.collection.objects.unlink(g)
    return col

def bolts(name, colr, seed):
    random.seed(seed)
    col = bpy.data.collections.new(name); sc.collection.children.link(col)
    m = emat(name + 'M', colr, 14, 1)
    for k in range(5):
        a = random.uniform(0, math.tau)
        p = Vector((math.cos(a) * 2.1, math.sin(a) * 1.0 - .3, random.uniform(-1.2, 2.6)))
        d = Vector((random.uniform(-.5, .5), random.uniform(-.2, .2), 1)).normalized()
        for s in range(5):
            q = p + d * random.uniform(.35, .6) + Vector((random.uniform(-.3, .3), 0, 0))
            bpy.ops.mesh.primitive_cylinder_add(vertices=5, radius=.035, depth=(q - p).length, location=(p + q) / 2)
            o = bpy.context.object; o.rotation_mode = 'QUATERNION'
            o.rotation_quaternion = Vector((0, 0, 1)).rotation_difference((q - p).normalized())
            o.data.materials.append(m); col.objects.link(o); sc.collection.objects.unlink(o)
            p = q
    # vong song duoi chan
    bpy.ops.mesh.primitive_torus_add(major_radius=3.2, minor_radius=.06, location=(0, 0, -1.98))
    r = bpy.context.object; r.scale.z = .3; r.data.materials.append(emat(name + 'Ring', (255, 200, 60), 8, .8))
    col.objects.link(r); sc.collection.objects.unlink(r)
    bpy.ops.mesh.primitive_torus_add(major_radius=2.2, minor_radius=.04, location=(0, 0, -1.96))
    r = bpy.context.object; r.scale.z = .3; r.data.materials.append(emat(name + 'Ring2', (255, 248, 210), 10, .8))
    col.objects.link(r); sc.collection.objects.unlink(r)
    # bong khi trong tay phai (nhan vat: +x la ben trai anh nhin tu truoc -> tay phai o -x)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=.75, location=(-2.7, -1.0, 1.4))
    b = bpy.context.object; b.data.materials.append(emat(name + 'Ball', (255, 140, 30), .6, 1)); col.objects.link(b); sc.collection.objects.unlink(b)
    bpy.ops.mesh.primitive_uv_sphere_add(radius=1.2, location=(-2.7, -1.0, 1.4))
    b = bpy.context.object; b.data.materials.append(emat(name + 'Orb', (255, 210, 80), 4, .22)); col.objects.link(b); sc.collection.objects.unlink(b)
    return col

ki = aura('KiAura', (110, 195, 255), (240, 248, 255), 3)
gold = aura('GoldAura', (255, 196, 40), (255, 248, 200), 5)
gx = bolts('GoldExtra', (175, 230, 255), 7)
hair_mats = [m for m in bpy.data.objects['Goko_Hair'].data.materials]
old = [tuple(m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value) for m in hair_mats]
sc.render.resolution_x, sc.render.resolution_y = 900, 1000
cam = sc.camera; cam.data.ortho_scale = 10.5
a = -.3
cam.location = (math.sin(a) * 17, -math.cos(a) * 17, 3.6)
cam.rotation_euler = (Vector((0, .05, 1.3)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
for o in ('PreviewFloor',):
    if o in bpy.data.objects: bpy.data.objects[o].data.materials[0].node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = srgb((70, 78, 92)) + (1,)
sc.world.node_tree.nodes['Background'].inputs['Color'].default_value = srgb((60, 68, 84)) + (1,)

def show(c, v): c.hide_render = not v
for name, vis, hair in [('ki_base', (1, 0, 0), None), ('ki_gold', (0, 1, 1), (255, 205, 60))]:
    show(ki, vis[0]); show(gold, vis[1]); show(gx, vis[2])
    for m, o in zip(hair_mats, old):
        m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = (srgb(hair) + (1,)) if hair else o
        if hair:
            m.node_tree.nodes['Principled BSDF'].inputs['Emission Color'].default_value = srgb(hair) + (1,)
            m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = .5
        else:
            m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 0
    sc.render.filepath = f"{out}/{name}.png"
    bpy.ops.render.render(write_still=True)
