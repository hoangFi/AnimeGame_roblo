"""Igrys (158) v3: dung mo hinh Igris chu du an gui (igris-solo-leveling-roblox-model.zip, model.glb - 2 ban dat canh nhau, ~453k tam giac,
1429 manh roi, texture 2048) -> 1 ban, bot gai vai, giam tam giac < 20k (gioi han MeshPart Roblox), dua ve toa do R6 Blender.
CHU Y GIAY PHEP: chu du an tu kiem tra giay phep trang nguon truoc khi dang len Roblox.

D:/blender.exe -b --python tools/art/igris_model_prep.py -- <model.glb> [so tam giac dich]
Ra: assets/models_ref/igris/igris_model.obj (+ .mtl) + igris_base.png (base color + emission cong lai, 1024).
Do dac (scratchpad igris_measure.py): ban mat truoc o x < 0, tam x = -0.5736, hong z = -0.181 (day tay = dinh chan),
ban chan z = -0.519 -> ti le 2 / 0.338 = 5.92; tam y chan = -0.087. Mat truoc = -Y ca 2 he.
"""
import sys
from pathlib import Path
import bpy
import bmesh
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/models_ref/igris'
args = sys.argv[sys.argv.index('--') + 1:]
SRC = args[0]
TARGET = int(args[1]) if len(args) > 1 else 19000
XC, YC, ZH, S = -.5736, -.087, -.181, 5.92
YS = 1.0  # giu ti le goc (keo day 1.3-1.5 lam nguoi bi dep/be khi nhin cheo - chu du an 2026-12-08); than R6 ben trong duoc an thay vi boc
# 2026-12-08 (chu du an): bo HET gai bang tren vai (4 gai dinh + 1 gai ngang moi vai), va lo de lai; chi tiet xanh o chan -> den
# + ban 'Red Knight' (IgrysRed, truoc khi thanh linh bong toi): giap do tham, vien sang vang, ao choang toi.

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
o = next(x for x in bpy.data.objects if x.type == 'MESH')
base_img, emi_img = bpy.data.images['Image_1'], bpy.data.images['Image_2']
W, H = base_img.size
px = np.array(base_img.pixels[:], dtype=np.float32).reshape(H, W, 4)

bm = bmesh.new(); bm.from_mesh(o.data)
uv = bm.loops.layers.uv.active


def col(f):
    u = sum(l[uv].uv.x for l in f.loops) / len(f.loops); v = sum(l[uv].uv.y for l in f.loops) / len(f.loops)
    return px[int((v % 1) * H) % H, int((u % 1) * W) % W, :3]


def is_ice(c):
    return c[2] > .35 and c[2] > c[0] * 1.3


kill = []
for f in bm.faces:
    c = f.calc_center_median()
    if c.x > 0:  # ban thu 2 (quay lung)
        kill.append(f); continue
    dx = c.x - XC
    if abs(dx) < .14 or c.z < .155:
        continue
    if not is_ice(col(f)):
        continue
    if (abs(dx) > .33 and c.z < .195) or c.z > .185:  # gai ngang / gai tren dinh
        kill.append(f)
print('DELETE faces', len(kill), flush=True)
bmesh.ops.delete(bm, geom=kill, context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-5)
# va lo chan gai tren mat giap vai: canh bien trong vung dinh vai -> holes_fill, UV lay tu mat ke ben (mau giap toi)
rim = [e for e in bm.edges if e.is_boundary and (lambda m: .17 < abs(m.x - XC) < .4 and .15 < m.z < .23 and -.13 < m.y < .05)((e.verts[0].co + e.verts[1].co) / 2)]
new_f = bmesh.ops.holes_fill(bm, edges=rim, sides=0)['faces']
for f in new_f:
    for l in f.loops:
        for g in l.vert.link_faces:
            if g is not f and g not in new_f:
                l[uv].uv = next(x[uv].uv for x in g.loops if x.vert is l.vert).copy(); break
print('HOLES_FILLED', len(rim), 'rim edges ->', len(new_f), 'faces', flush=True)
for v in bm.verts:
    v.co = (v.co - Vector((XC, YC, ZH))) * S
    v.co.y *= YS
bm.to_mesh(o.data); bm.free()
o.matrix_world.identity()
tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
bpy.context.view_layer.objects.active = o; o.select_set(True)
dm = o.modifiers.new('Decimate', 'DECIMATE'); dm.ratio = min(1.0, TARGET / tris); dm.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier='Decimate')
tris2 = sum(len(p.vertices) - 2 for p in o.data.polygons)
print('TRIS', tris, '->', tris2, flush=True)
assert tris2 <= 20000, 'van qua 20k tam giac'

# texture: base color + emission (vien xanh sang) -> 1024
OUT.mkdir(parents=True, exist_ok=True)
emi = np.array(emi_img.pixels[:], dtype=np.float32).reshape(emi_img.size[1], emi_img.size[0], 4)
comb = px.copy(); comb[..., :3] = np.clip(px[..., :3] + emi[..., :3] * .9, 0, 1)
img = bpy.data.images.new('igris_base', W, H); img.pixels = comb.ravel(); img.scale(1024, 1024)
T = 1024
tex = np.array(img.pixels[:], dtype=np.float32).reshape(T, T, 4)
rgb = tex[..., :3]
L = rgb.max(-1)
glow = (rgb[..., 2] > .3) & (rgb[..., 2] > rgb[..., 0] * 1.3)
glow_d = glow.copy()  # vien xanh noi rong 3 texel (de bat ca mat cham mep vien o chan/vai)
for dy in (-3, 0, 3):
    for dx in (-3, 0, 3):
        glow_d |= np.roll(np.roll(glow, dy, 0), dx, 1)
plume = (rgb[..., 0] > rgb[..., 1] * 1.6) & (rgb[..., 0] > rgb[..., 2] * 1.4) & (rgb[..., 0] > .12)


def patch(pred, k=6):
    """Tam o k x k ma moi texel thoa pred (mau dong nhat) - dung lam o mau phang cho mat doi mau."""
    ok = pred.astype(np.int32)
    ii = ok.cumsum(0).cumsum(1)
    best = None
    for y in range(k, T - k, 7):
        for x in range(k, T - k, 7):
            sm = ii[y + k, x + k] - ii[y - k, x + k] - ii[y + k, x - k] + ii[y - k, x - k]
            if sm == (2 * k) ** 2:
                return (x + .5) / T, (y + .5) / T, (y, x)
    raise SystemExit('khong tim duoc o mau')


DARK = patch((L < .09) & ~glow & ~plume)      # o giap den
BLUE = patch(glow & (L > .6))                  # o xanh sang (mat mu)
# doi mau theo MAT (texture dung chung nhieu vung sau decimate -> khong to theo texel duoc):
#   vien xanh o chan + dinh giap vai (vet gai cu) -> o den; vien xanh ngang mat mu -> o xanh (ban do: to lai cyan = mat sang)
me = o.data; uvl = me.uv_layers.active.data
cnt = dict(dark=0, eye=0)
for p in me.polygons:
    c = sum((me.vertices[i].co for i in p.vertices), Vector()) / p.loop_total
    q = [Vector(uvl[li].uv) for li in p.loop_indices]
    m0 = sum(q, Vector((0, 0))) / len(q)
    samp = q + [m0] + [(a + m0) / 2 for a in q] + [(q[i] + q[(i + 1) % len(q)]) / 2 for i in range(len(q))]
    hit = sum(bool(glow[int(t.y % 1 * T) % T, int(t.x % 1 * T) % T]) for t in samp) / len(samp)
    hit_d = any(glow_d[int(t.y % 1 * T) % T, int(t.x % 1 * T) % T] for t in samp)
    if not hit_d:
        continue  # vien xanh manh hon mat -> lay nhieu diem: cham 1 diem cung tinh (chan/vai), mat mu can >= nua
    leg = c.z < -.02 and abs(c.x) <= 1.05 and c.y < .62
    ptop = abs(c.x) > .95 and c.z > 1.95
    eye = abs(c.x) < .5 and 2.45 < c.z < 2.85 and c.y < -.3 and hit >= .5
    tgt = DARK if (leg or ptop) else BLUE if eye else None
    if tgt is BLUE and hit == 0:
        tgt = None
    if tgt:
        for li in p.loop_indices:
            uvl[li].uv = tgt[:2]
        cnt['eye' if tgt is BLUE else 'dark'] += 1
print('FACE_RECOLOR', cnt, flush=True)


def save(arr, name):
    im = bpy.data.images.new(name, T, T); im.pixels = np.clip(arr, 0, 1).ravel()
    im.filepath_raw = str(OUT / (name + '.png')); im.file_format = 'PNG'; im.save()
    return im


img = save(tex, 'igris_base')
# Red Knight theo anh chu du an: giap do hong bong toan than (ca ao choang), vien xanh -> ranh do tham, chum long do tuoi, mat cyan
red = tex.copy(); out = red[..., :3]
t = np.clip(L / .2, 0, 1)[..., None] ** .85  # do sang goc giap (rat toi) -> tuong phan manh: ranh toi, mat cong bat sang
crim = np.array([.17, .0, .015]) * (1 - t) + np.array([.9, .1, .14]) * t
out[~glow & ~plume] = crim[~glow & ~plume]
out[glow] = np.array([.3, .01, .03])  # vien xanh cu -> ranh giap do sam
out[plume] = np.stack([np.minimum(1, rgb[..., 0] * 1.6 + .1), rgb[..., 1] * .6, rgb[..., 2] * .8], -1)[plume]
y, x = BLUE[2]
out[y - 6:y + 6, x - 6:x + 6] = (.35, .95, 1.0)
save(red, 'igris_red')
o.data.materials.clear()
m = bpy.data.materials.new('IgrisModel'); m.use_nodes = True
t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = img
m.node_tree.links.new(t.outputs['Color'], m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
o.data.materials.append(m)
for x in list(bpy.data.objects):
    if x is not o:
        bpy.data.objects.remove(x)
bpy.ops.wm.obj_export(filepath=str(OUT / 'igris_model.obj'), export_selected_objects=True, export_materials=True,
                      forward_axis='Y', up_axis='Z', path_mode='STRIP', export_normals=True, export_uv=True)
vs = [v.co for v in o.data.vertices]
print('BBOX', [round(min(p[i] for p in vs), 2) for i in range(3)], [round(max(p[i] for p in vs), 2) for i in range(3)])
print('PREP_DONE', OUT, flush=True)
