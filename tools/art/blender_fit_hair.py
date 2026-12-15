"""
Dat thu 1 mon toc tu file .glb len dau Baller (de xem "tan dung lam goc"): can theo kich thuoc dau, xoay mat truoc,
chinh sua (lat, quat, bo bot dai, thu gon, chinh do dai tung dai, doi mau), render 4 goc.
File .glb la du lieu khong tin cay: chi lay hinh + texture de xem.

Chay:  D:\\blender.exe -b --python tools/art/blender_fit_hair.py -- <file.glb> <ten mesh toc> <ten mesh dau>
          <thu muc nhan vat khong toc> <out_dir> <ten> [tint hex|-] [front back rand] [key=value ...]
  front/back/rand: he so do dai tung dai (mai truoc, gay, lech ngau nhien +-rand)
  key=value: mirror=1 (lat trai<->phai) | fan=0.1 (quat tung dai quanh truc dau, rad) | drop=0.25 (ty le dai mai bo di)
             | tight=0.96 (thu xy ve truc dau) | pitch=0.0 (nga toc ra sau, rad) | seed=7
             | export=<file.json> (xuat mesh toc da chinh, toa do Roblox, de build_cast nap)
  ten mesh dau = "-": file chi co toc -> can theo khung toc: hw=1.36 (rong) top=0.16 (cao hon dinh dau) dy= dz= yaw= (rad)
Ra:    <out_dir>/<ten>_front|34|side|back.png  (+ <ten>.obj de nap vao pipeline)
"""

import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

a = sys.argv[sys.argv.index("--") + 1:]
GLB, HAIR_N, HEAD_N, CHAR, OUT, NAME = a[:6]
TINT = a[6] if len(a) > 6 and a[6] != "-" else None
LEN = tuple(float(v) for v in a[7:10]) if len(a) >= 10 else None  # (front, back, rand)
OPTS = dict(kv.split("=") for kv in a[10:] if "=" in kv)
MIRROR = OPTS.get("mirror", "0") == "1"
FAN = float(OPTS.get("fan", 0))
DROP = float(OPTS.get("drop", 0))
TIGHT = float(OPTS.get("tight", 1))
PITCH = float(OPTS.get("pitch", 0))
SEED = int(OPTS.get("seed", 7))
os.makedirs(OUT, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene

# 1) nhan vat khong toc (OBJ: -Z truoc -> Blender mat truoc nhin ve +Y, dau tai z = 1.6)
for fn in sorted(os.listdir(os.path.join(CHAR, "obj"))):
    if fn.endswith(".obj"):
        bpy.ops.wm.obj_import(filepath=os.path.join(CHAR, "obj", fn), forward_axis="NEGATIVE_Z", up_axis="Y")
        for o in bpy.context.selected_objects:
            m = bpy.data.materials.new(fn)
            m.use_nodes = True
            t = m.node_tree.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(os.path.join(CHAR, "head_default.png" if fn.startswith("Head") else "body_atlas.png"),
                                           check_existing=True)
            t.interpolation = "Closest" if not fn.startswith("Head") else "Linear"
            m.node_tree.links.new(t.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
            o.data.materials.clear()
            o.data.materials.append(m)

# 2) glb
before = set(scene.objects)
bpy.ops.import_scene.gltf(filepath=GLB)
new = [o for o in scene.objects if o not in before]
dg = bpy.context.evaluated_depsgraph_get()


def world_pts(o):
    ev = o.evaluated_get(dg)
    me = ev.to_mesh()
    pts = [ev.matrix_world @ v.co for v in me.vertices]
    ev.to_mesh_clear()
    return pts


def find(name):
    for o in new:
        if o.type == "MESH" and o.name.startswith(name):
            return o
    raise SystemExit("khong thay mesh " + name)


hair = find(HAIR_N)
target = Vector((0.0, 0.0, 1.6))
rot = Matrix.Rotation(math.pi + float(OPTS.get("yaw", 0)), 3, "Z")  # file glb: mat nhin ve -Y -> quay de nhin ve +Y
if HEAD_N != "-":
    head = find(HEAD_N)
    hp = world_pts(head)
    hmin = Vector((min(p[i] for p in hp) for i in range(3)))
    hmax = Vector((max(p[i] for p in hp) for i in range(3)))
    hc = (hmin + hmax) / 2
    s = 1.2 / (hmax - hmin).x  # dau cua ta rong 1.2
else:  # file chi co toc: can theo khung toc (hw = do rong toc, top = dinh toc cao hon dinh dau, dz = ha/nang)
    hp = world_pts(hair)
    hmin = Vector((min(p[i] for p in hp) for i in range(3)))
    hmax = Vector((max(p[i] for p in hp) for i in range(3)))
    s = float(OPTS.get("hw", 1.36)) / (hmax - hmin).x
    hc = Vector(((hmin.x + hmax.x) / 2, (hmin.y + hmax.y) / 2, hmax.z - (0.6 + float(OPTS.get("top", 0.16))) / s))
    hc.y += float(OPTS.get("dy", 0)) / s
    target.z += float(OPTS.get("dz", 0))
print("[fit] dau file: dims=%s scale=%.3f" % (tuple(round(v, 3) for v in (hmax - hmin)), s))

# 3) mesh toc (dinh the gioi -> can theo dau cua ta)
ev = hair.evaluated_get(dg)
me = ev.to_mesh()
verts = [target + (rot @ ((ev.matrix_world @ v.co) - hc)) * s for v in me.vertices]
uvl = me.uv_layers.active
polys = [(tuple(p.vertices), list(p.loop_indices), p.material_index) for p in me.polygons]
rnd = random.Random(SEED)

if MIRROR:  # lat trai <-> phai (huong ria ngoi doi ben); dao thu tu dinh de giu mat ngoai
    for v in verts:
        v.x = 2 * target.x - v.x
    polys = [(tuple(reversed(vs)), list(reversed(ls)), mi) for vs, ls, mi in polys]

# cac dai = thanh phan lien thong
par = list(range(len(verts)))


def uf(x):
    while par[x] != x:
        par[x] = par[par[x]]
        x = par[x]
    return x


for vs, _, _ in polys:
    for v in vs[1:]:
        par[uf(v)] = uf(vs[0])
isl = {}
for vi in range(len(verts)):
    isl.setdefault(uf(vi), []).append(vi)
isl = {k: v for k, v in isl.items() if len(v) >= 4}
print("[fit] so dai (island) = %d" % len(isl))


def island_info(vis):
    cx = sum(verts[i].x for i in vis) / len(vis)
    cy = sum(verts[i].y for i in vis) / len(vis)
    cz = sum(verts[i].z for i in vis) / len(vis)
    return math.atan2(cx - target.x, cy - target.y), cz  # goc: 0 = truoc (+Y)


# quat: xoay tung dai nhe quanh truc dung cua dau (cac dai khong con thang hang nhu ban goc)
if FAN:
    for vis in isl.values():
        ang = rnd.uniform(-FAN, FAN)
        ca, sa = math.cos(ang), math.sin(ang)
        for i in vis:
            dx, dy = verts[i].x - target.x, verts[i].y - target.y
            verts[i].x, verts[i].y = target.x + dx * ca - dy * sa, target.y + dx * sa + dy * ca

# bo bot dai o mai truoc (khong dung dai tren dinh / sau gay de khong lo da dau)
dropped = set()
if DROP:
    zmax = max(v.z for v in verts)
    cand = []
    for key, vis in isl.items():
        ang, cz = island_info(vis)
        if abs(ang) < 1.1 and cz < zmax - 0.35:  # phia truoc, khong phai lop dinh
            cand.append(key)
    rnd.shuffle(cand)
    for key in cand[:int(round(len(cand) * DROP))]:
        dropped.add(key)
    print("[fit] bo %d / %d dai o mai" % (len(dropped), len(cand)))

# thu gon + nga ra sau
if TIGHT != 1:
    for v in verts:
        v.x = target.x + (v.x - target.x) * TIGHT
        v.y = target.y + (v.y - target.y) * TIGHT
if PITCH:
    R = Matrix.Rotation(PITCH, 3, "X")
    for i, v in enumerate(verts):
        verts[i] = target + R @ (v - target)

# chinh do dai tung dai
if LEN:
    front, back, ramp = LEN
    for key, vis in isl.items():
        ang, _ = island_info(vis)
        c = math.cos(ang)
        base = (front + back) / 2 - (front - back) / 2 * c  # truoc -> front, sau -> back
        k = base * (1 + rnd.uniform(-ramp, ramp))
        top = max(verts[i].z for i in vis)
        for i in vis:
            verts[i].z = top - (top - verts[i].z) * k

keep = [i for i, (vs, _, _) in enumerate(polys) if uf(vs[0]) not in dropped]
nm = bpy.data.meshes.new(NAME)
nm.from_pydata(verts, [], [polys[i][0] for i in keep])
if uvl:
    nu = nm.uv_layers.new(name="UVMap")
    for npi, oi in enumerate(keep):
        _, loops_old, _ = polys[oi]
        for j, li in enumerate(nm.polygons[npi].loop_indices):
            nu.data[li].uv = uvl.data[loops_old[j]].uv
for p in nm.polygons:
    p.use_smooth = True
for m in [sl.material for sl in hair.material_slots]:
    nm.materials.append(m)
for npi, oi in enumerate(keep):
    nm.polygons[npi].material_index = polys[oi][2]
ev.to_mesh_clear()
obj = bpy.data.objects.new(NAME, nm)
scene.collection.objects.link(obj)
for o in new:
    o.hide_render = True
    o.hide_viewport = True
obj.hide_render = obj.hide_viewport = False

if TINT:
    r, g, b = (int(TINT[i:i + 2], 16) / 255 for i in (0, 2, 4))
    for m in nm.materials:
        if not (m and m.use_nodes):
            continue
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if not bsdf or not bsdf.inputs["Base Color"].links:
            continue
        src = bsdf.inputs["Base Color"].links[0].from_socket
        bw = m.node_tree.nodes.new("ShaderNodeRGBToBW")
        m.node_tree.links.new(src, bw.inputs["Color"])
        mix = m.node_tree.nodes.new("ShaderNodeMix")
        mix.data_type = "RGBA"
        mix.blend_type = "MULTIPLY"
        mix.inputs[0].default_value = 1.0
        for sck in mix.inputs:
            if sck.identifier == "B_Color":
                sck.default_value = (r ** 2.2 * 1.9, g ** 2.2 * 1.9, b ** 2.2 * 1.9, 1)
            if sck.identifier == "A_Color":
                m.node_tree.links.new(bw.outputs["Val"], sck)
        for sck in mix.outputs:
            if sck.identifier == "Result_Color":
                m.node_tree.links.new(sck, bsdf.inputs["Base Color"])

# 3b) xuat mesh toc da chinh de nap vao pipeline (build_cast): toa do Roblox (x, y len, -z truoc), tam giac + uv anh goc
if OPTS.get("export"):
    import json
    nm.calc_loop_triangles()
    uvd = nm.uv_layers.active.data if nm.uv_layers.active else None
    tris = []
    for lt in nm.loop_triangles:
        tri = []
        for li in lt.loops:
            vi = nm.loops[li].vertex_index
            co, no = nm.vertices[vi].co, nm.vertices[vi].normal
            uv = tuple(uvd[li].uv) if uvd else (0.0, 0.0)
            tri.append([[co.x, co.z, -co.y], [no.x, no.z, -no.y], [uv[0], uv[1]]])
        tris.append(tri)
    with open(OPTS["export"], "w") as f:
        json.dump({"source": os.path.basename(GLB), "hair": HAIR_N, "tris": tris}, f)
    print("[fit] export %d tam giac -> %s" % (len(tris), OPTS["export"]))

# 4) render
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
scene.render.resolution_x = scene.render.resolution_y = 700
cam.data.lens = 60
HEADC = Vector((0, 0, 1.75))
for nmv, d in (("front", (0, 1, 0.12)), ("34", (0.75, 0.75, 0.3)), ("side", (1, 0.05, 0.12)), ("back", (-0.35, -1, 0.3))):
    v = Vector(d).normalized()
    cam.location = HEADC + v * 4.2
    cam.rotation_euler = (HEADC - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(OUT, "%s_%s.png" % (NAME, nmv))
    bpy.ops.render.render(write_still=True)
print("[fit] done tris=%d" % len(nm.polygons))
