"""Kiem Igris v3 (Igrys / IgrysRed, 2026-12-08): dua tren mo hinh chu du an gui (igris-broadsword.zip -> source/1.zip -> 1.fbx:
Blade_low 1.6k tam giac (luoi loe co rang cua), Hand_low 364 (chuoi + num gai), Bend_low 23k (vai quan chuoi)).
Chu du an: giu hinh chi tiet cua mau, BO hoa van sam set (hoa van lua vang + vet nut do tren texture luoi), keo dai luoi,
mau theo anh manhwa: VIEN LUOI VANG, LOI DEN. -> luoi duoc ve lai theo hinh hoc (ty le khoang cach toi duong tam / nua be ngang),
khong dung lai hoa van goc; chuoi toi, vai quan nau toi. CHU Y GIAY PHEP: chu du an tu kiem tra trang nguon truoc khi dang Roblox.
(Ban kiem tu dung tools/art/igris_sword_proc.py bi chu du an che: it chi tiet hon mau.)

D:/blender.exe -b --python tools/art/igris_sword_prep.py -- <1.fbx> <phong1_Base_color_1002.png> [tong dai stud]
Ra: assets/models_ref/igris/sword.obj (+ .mtl) + sword.png (1024). Truc dai +Y (day num y=0 -> mui), be ngang X, day Z, don vi stud.
"""
import sys
from pathlib import Path
import bpy
import numpy as np
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/models_ref/igris'
args = sys.argv[sys.argv.index('--') + 1:]
fbx, tex_path = args[:2]
TOTAL = float(args[2]) if len(args) > 2 else 11.6  # tong dai sau khi keo (stud)
WRAP_TRIS = 2500
STRETCH_FROM, STRETCH_K = 1.08, 1.5                 # (toa do goc, truc dai z) phan luoi tren rang cua keo dai x1.5
GOLD_R = .68                                        # |x - tam| / nua be ngang > GOLD_R -> vien vang
T = 1024

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.fbx(filepath=fbx)
ms = [o for o in bpy.data.objects if o.type == 'MESH']
for o in ms:
    for uvl in o.data.uv_layers:
        uvl.name = 'UVMap'
    mw = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = mw
    bpy.context.view_layer.objects.active = o
    for x in bpy.data.objects:
        x.select_set(x is o)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if o.name.startswith('Bend'):
        n = sum(len(p.vertices) - 2 for p in o.data.polygons)
        dm = o.modifiers.new('Decimate', 'DECIMATE'); dm.ratio = WRAP_TRIS / n; dm.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier='Decimate')
for x in list(bpy.data.objects):
    if x.type != 'MESH':
        bpy.data.objects.remove(x)
part = {o.name.split('_')[0]: o for o in ms}          # Bend / Blade / Hand
print('PARTS', {k: len(v.data.polygons) for k, v in part.items()}, flush=True)

# --- truc: goc dai theo z (num duoi, mui tren), be ngang x, day y. Tam truc = trung binh x,y cua chuoi.
hv = np.array([v.co[:] for v in part['Hand'].data.vertices])
cx, cy = hv[:, 0].mean(), hv[:, 1].mean()
allz = np.concatenate([np.array([v.co.z for v in o.data.vertices]) for o in ms])
z0 = allz.min()
zs = lambda z: z if z <= STRETCH_FROM else STRETCH_FROM + (z - STRETCH_FROM) * STRETCH_K
length = zs(allz.max()) - z0
S = TOTAL / length
for o in ms:
    for v in o.data.vertices:
        x, y, z = v.co
        v.co = Vector(((x - cx) * S, (zs(z) - z0) * S, -(y - cy) * S))   # (x,y,z)->(x,z,-y): giu chieu mat (det +1)
print('LEN', round(length, 3), '->', TOTAL, 'scale', round(S, 3), flush=True)

# --- profile luoi: tam + nua be ngang theo y
bv = np.array([v.co[:] for v in part['Blade'].data.vertices])
NB = 120
ylo, yhi = bv[:, 1].min(), bv[:, 1].max()
edges = np.linspace(ylo, yhi, NB + 1)
mid, hw = np.zeros(NB), np.zeros(NB)
mid[:], hw[:] = np.nan, np.nan
for i in range(NB):
    m = (bv[:, 1] >= edges[i] - 1e-6) & (bv[:, 1] <= edges[i + 1] + 1e-6)
    if m.sum() >= 2:
        mid[i] = (bv[m, 0].min() + bv[m, 0].max()) / 2; hw[i] = (bv[m, 0].max() - bv[m, 0].min()) / 2
yc = (edges[:-1] + edges[1:]) / 2
okb = ~np.isnan(hw)  # o trong (doan thang it dinh) -> noi suy, roi lam muot de loi den co vien tron (khong rang cua theo hinh luoi)
mid = np.interp(yc, yc[okb], mid[okb]); hw = np.interp(yc, yc[okb], hw[okb])
ker = np.ones(11) / 11
hw = np.convolve(np.pad(hw, 5, mode='edge'), ker, 'valid'); mid = np.convolve(np.pad(mid, 5, mode='edge'), ker, 'valid')

# --- texture moi: bat dau tu texture goc (chi de lap cho trong), roi ve lai tung phan theo mat
src = bpy.data.images.load(tex_path); src.scale(T, T)
orig = np.array(src.pixels[:], dtype=np.float32).reshape(T, T, 4)
tex = orig.copy()
GOLD, GOLD_HI, GOLD_LN = np.array([.91, .70, .24]), np.array([1.0, .86, .42]), np.array([.42, .27, .06])
BLACK, RIDGE = np.array([.045, .04, .05]), np.array([.16, .14, .17])


def blade_col(p, o):
    r = np.abs(p[:, 0] - np.interp(p[:, 1], yc, mid)) / np.maximum(np.interp(p[:, 1], yc, hw), 1e-4)
    t = np.clip((r - GOLD_R) / (1 - GOLD_R), 0, 1)[:, None]
    c = GOLD * (1 - t) + GOLD_HI * t
    c = np.where((r < GOLD_R)[:, None], BLACK, c)
    c = np.where(((r >= GOLD_R - .05) & (r < GOLD_R))[:, None], GOLD_LN, c)   # duong chi vang toi ngan vien / loi
    c = np.where((r < .035)[:, None], RIDGE, c)                                 # gan song giua luoi
    return c


def hand_col(p, o):
    L = o[:, :3].max(1)[:, None]
    return np.array([.035, .033, .04]) + L * np.array([.32, .3, .34])            # chuoi + num: den kim loai


def wrap_col(p, o):
    L = o[:, :3].max(1)[:, None]
    return np.array([.07, .045, .035]) + L * np.array([.16, .11, .08])           # vai quan: nau toi


def paint(ob, fn):
    me = ob.data; uvl = me.uv_layers.active.data; me.calc_loop_triangles()
    n = 0
    for lt in me.loop_triangles:
        uv = np.array([uvl[li].uv[:] for li in lt.loops]) * T
        P = np.array([me.vertices[vi].co[:] for vi in lt.vertices])
        x0, y0 = np.floor(uv.min(0)).astype(int); x1, y1 = np.ceil(uv.max(0)).astype(int)
        xs, ys = np.meshgrid(np.arange(x0 - 1, x1 + 2), np.arange(y0 - 1, y1 + 2))
        px = np.stack([xs.ravel() + .5, ys.ravel() + .5], 1)
        a, b, c = uv
        den = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(den) < 1e-9:
            continue
        l1 = ((b[1] - c[1]) * (px[:, 0] - c[0]) + (c[0] - b[0]) * (px[:, 1] - c[1])) / den
        l2 = ((c[1] - a[1]) * (px[:, 0] - c[0]) + (a[0] - c[0]) * (px[:, 1] - c[1])) / den
        l3 = 1 - l1 - l2
        e = -.6 / max(abs(den), 1) ** .5                                        # noi nhe 1 chut de khong ho mep
        ok = (l1 >= e) & (l2 >= e) & (l3 >= e)
        if not ok.any():
            continue
        q = px[ok].astype(int); w = np.stack([l1[ok], l2[ok], l3[ok]], 1)
        pos = w @ P
        col, row = q[:, 0] % T, q[:, 1] % T
        tex[row, col, :3] = fn(pos, orig[row, col])
        n += ok.sum()
    return n


print('PAINT', {k: paint(part[k], f) for k, f in (('Hand', hand_col), ('Bend', wrap_col), ('Blade', blade_col))}, flush=True)

OUT.mkdir(parents=True, exist_ok=True)
im = bpy.data.images.new('sword', T, T); im.pixels = np.clip(tex, 0, 1).ravel()
im.filepath_raw = str(OUT / 'sword.png'); im.file_format = 'PNG'; im.save()

for x in bpy.data.objects:
    x.select_set(x in ms)
bpy.context.view_layer.objects.active = part['Blade']
bpy.ops.object.join()
o = bpy.context.view_layer.objects.active; o.name = 'IgrisSword'
o.data.materials.clear()
m = bpy.data.materials.new('IgrisSword'); m.use_nodes = True
tn = m.node_tree.nodes.new('ShaderNodeTexImage'); tn.image = im
m.node_tree.links.new(tn.outputs['Color'], m.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
o.data.materials.append(m)
o.select_set(True)
bpy.ops.wm.obj_export(filepath=str(OUT / 'sword.obj'), export_selected_objects=True, export_materials=True,
                      forward_axis='Y', up_axis='Z', path_mode='STRIP', export_normals=True, export_uv=True)
vs = np.array([v.co[:] for v in o.data.vertices])
print('TRIS', sum(len(p.vertices) - 2 for p in o.data.polygons), 'BBOX', vs.min(0).round(3), vs.max(0).round(3))
hy = np.array([v.co[1] for v in o.data.vertices])
print('SWORD_DONE', flush=True)
