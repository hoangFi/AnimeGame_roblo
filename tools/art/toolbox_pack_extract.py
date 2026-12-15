"""Tach 1 mau toc tu file .obj Studio "Export Place" (ca place, nhieu mau xep hang) ra file .obj rieng, phan vung mat theo mau texture.

Chay: D:/blender.exe -b --python tools/art/toolbox_pack_extract.py -- <place.obj> <out.obj> <cx> <cy> <cz> <palette>
  cx, cy, cz : tam mau toc trong toa do Roblox (stud) khi export (vd. mau dat bang PivotTo(CFrame.new(cx,cy,cz)))
  palette    : 'ten=r,g,b;ten=r,g,b' (sRGB 0..1). Moi mat lay mau texture tai tam UV -> gan vao ten gan nhat.
               Ten dau tien = toc (ghi truoc, la slot vat lieu 0). Vd 'hair=.85,.72,.2;band=.15,.15,.17;plate=.6,.62,.66'
  [flags]    : tuy chon, 'absorb' (mat band trong hop bao tam plate -> plate; xoa net khac ky hieu), 'vote' (moi manh lien khoi theo da so)
Ket qua: <out.obj> (+ .mtl) chi gom mat cua mau do, vat lieu = ten vung (khong texture -> mat het ky hieu ve tren texture).
Toc Toolbox = noi dung khong tin cay: chi lay luoi, khong lay script (kiem tra script trong Studio truoc khi export).
"""
import bpy, sys
from mathutils import Vector

args = sys.argv[sys.argv.index('--') + 1:]
src, out = args[0], args[1]
cx, cy, cz = (float(a) for a in args[2:5])
pal = []
for item in args[5].split(';'):
    n, rgb = item.split('=')
    pal.append((n, tuple(float(x) for x in rgb.split(','))))
R = 1.55  # nua be ngang hop lay mat quanh tam (stud)
# flag dang key=value (sau palette, cach nhau dau phay): r=<nua be ngang>, ymin=<cat bo mat thap hon tam dau (stud, am = duoi)>,
# ymax=<cat mat cao hon>, zmin/zmax = gioi han truoc(-)/sau(+) theo truc Z Roblox, xmin/xmax tuong tu
KV = {}
# dropimg=<ten anh|ten object>+<...>: bo moi mat dung anh/object do (vd khoi mat da di kem mau)
DROPIMG = set()
KEEP = set()  # keep=<group>+<group>: chi giu cac nhom 'g' cua obj (import tach nhom; vd mau ca nguoi R15 khong texture)
DROPUV = []
IMGREG = {}
if len(args) > 6:
    for f in args[6].split(','):
        if '=' in f:
            k, v = f.split('=')
            if k == 'dropuv':  # dropuv=u0:v0:u1:v1 -> bo mat co tam UV trong o nay (vd vung mat ve tren texture dau)
                DROPUV.append(tuple(float(x) for x in v.split(':')))
            elif k == 'imgreg':  # imgreg=<anh>><vung>+<anh>><vung>: moi mat dung anh do vao thang vung (khong theo mau)
                IMGREG.update(dict(x.split('>') for x in v.split('+')))
            elif k == 'dropimg':
                DROPIMG.update(v.split('+'))
            elif k == 'keep':
                KEEP.update(v.split('+'))
            else:
                KV[k] = float(v)
R = KV.get('r', R)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=src, forward_axis='NEGATIVE_Z', up_axis='Y', use_split_groups=bool(KEEP))
# Roblox (x, y, z) -> Blender (x, -z, y)
C = Vector((cx, -cz, cy))
cache = {}


def pixels(img):
    if img.name not in cache:
        cache[img.name] = (img.size[0], img.size[1], list(img.pixels))
    return cache[img.name]


def image_of(mat):
    if mat and mat.use_nodes:
        for nd in mat.node_tree.nodes:
            if nd.type == 'TEX_IMAGE' and nd.image:
                return nd.image
    return None


def lin2srgb(c):
    return c * 12.92 if c <= .0031308 else 1.055 * c ** (1 / 2.4) - .055


verts, faces, cls = [], [], []
HIST = {}
OBJS = {}
vmap = {}
for o in [o for o in bpy.context.scene.objects if o.type == 'MESH' and (not KEEP or o.name.split('.')[0] in KEEP)]:
    me = o.data; mw = o.matrix_world
    uv = me.uv_layers.active
    for p in me.polygons:
        ws = [mw @ me.vertices[i].co for i in p.vertices]
        c = sum(ws, Vector()) / len(ws)
        d = c - C  # hop: ngang +-R (cac mau cach nhau 3.2), doc +-3 (duoi bang tran dai)
        if abs(d.x) > R or abs(d.y) > R or abs(d.z) > 3:
            continue
        # d (Blender) = (x, -z, y) Roblox
        if d.z < KV.get('ymin', -9) or d.z > KV.get('ymax', 9) or d.x < KV.get('xmin', -9) or d.x > KV.get('xmax', 9)                 or -d.y < KV.get('zmin', -9) or -d.y > KV.get('zmax', 9):
            continue
        mat = me.materials[p.material_index] if me.materials else None
        img = image_of(mat)
        col = (.5, .5, .5)
        if img and uv and img.size[0] > 0:
            u = sum(uv.data[li].uv[0] for li in p.loop_indices) / p.loop_total
            v = sum(uv.data[li].uv[1] for li in p.loop_indices) / p.loop_total
            w, h, px = pixels(img)
            x = int((u % 1) * w) % w; y = int((v % 1) * h) % h
            k = (y * w + x) * 4
            col = tuple(px[k:k + 3])  # anh 8-bit: gia tri sRGB tho
            if any(a <= u % 1 <= c and b <= v % 1 <= e for a, b, c, e in DROPUV):
                continue
        if KV.get('hist'):
            HIST[tuple(round(x * 5) / 5 for x in col)] = HIST.get(tuple(round(x * 5) / 5 for x in col), 0) + 1
        if KV.get('objs'):
            ok_ = (o.name, img.name if img else None)
            st = OBJS.setdefault(ok_, [0, 0, 0, 0, [9] * 3, [-9] * 3])
            st[0] += 1; st[1] += col[0]; st[2] += col[1]; st[3] += col[2]
            for a, val in enumerate((d.x, d.z, -d.y)):  # Roblox x, y, z
                st[4][a] = min(st[4][a], val); st[5][a] = max(st[5][a], val)
        if (img.name if img else '') in DROPIMG or o.name in DROPIMG:
            continue
        best = IMGREG.get(img.name if img else '') or min(pal, key=lambda e: sum((a - b) ** 2 for a, b in zip(col, e[1])))[0]
        idx = []
        for i in p.vertices:
            key = (o.name, i)
            if key not in vmap:
                vmap[key] = len(verts)
                q = mw @ me.vertices[i].co - C
                verts.append((q.x, q.z, -q.y))  # ve lai toa do Roblox (tam = 0)
            idx.append(vmap[key] + 1)
        faces.append(idx); cls.append(best)

names = [n for n, _ in pal]
flags = {f for f in args[6].split(',') if '=' not in f} if len(args) > 6 else set()
# absorb: mat 'band' nam trong hop bao cua tam 'plate' -> to mau plate (net khac ky hieu tren tam bi doan thanh mau bang)
if 'absorb' in flags and 'plate' in names:
    pv = [Vector(verts[i - 1]) for fc, c in zip(faces, cls) if c == 'plate' for i in fc]
    plo = Vector([min(p[i] for p in pv) - .02 for i in range(3)]); phi = Vector([max(p[i] for p in pv) + .02 for i in range(3)])
    for k, (fc, c) in enumerate(zip(faces, cls)):
        if c == 'band':
            ce = sum((Vector(verts[i - 1]) for i in fc), Vector()) / len(fc)
            if all(plo[i] <= ce[i] <= phi[i] for i in range(3)):
                cls[k] = 'plate'
# vote: moi manh lien khoi (chung dinh) lay vung theo da so
if 'vote' in flags and len(pal) > 1:
    par = list(range(len(verts) + 1))

    def root(a):
        while par[a] != a:
            par[a] = par[par[a]]; a = par[a]
        return a
    for fc in faces:
        for b in fc[1:]:
            ra, rb = root(fc[0]), root(b)
            if ra != rb:
                par[ra] = rb
    votes = {}
    for fc, c in zip(faces, cls):
        votes.setdefault(root(fc[0]), {}).setdefault(c, 0)
        votes[root(fc[0])][c] += 1
    cls = [max(votes[root(fc[0])].items(), key=lambda kv: kv[1])[0] for fc in faces]
# smooth=N: N luot moi mat lay vung da so cua cac mat chung dinh (lam sach vung loang lo do lay mau texture tung mat)
for _ in range(int(KV.get('smooth', 0))):
    vf = {}
    for k, fc in enumerate(faces):
        for i in fc:
            vf.setdefault(i, []).append(k)
    new = []
    for k, fc in enumerate(faces):
        cnt = {}
        for j in {j for i in fc for j in vf[i]}:
            cnt[cls[j]] = cnt.get(cls[j], 0) + 1
        new.append(max(cnt.items(), key=lambda kv: (kv[1], kv[0] == cls[k]))[0])
    cls = new
counts = {n: cls.count(n) for n in names}
# vung ten bat dau '_' (vd _skin = da mat/co dinh kem mau) -> bo mat do sau khi phan vung
drop = {n for n in names if n.startswith('_')}
if drop:
    print('DROP', {n: counts[n] for n in drop})
    faces = [fc for fc, c in zip(faces, cls) if c not in drop]
    cls = [c for c in cls if c not in drop]
    names = [n for n in names if n not in drop]
    pal = [e for e in pal if e[0] not in drop]
    used = sorted({i for fc in faces for i in fc})
    rm = {o: n + 1 for n, o in enumerate(used)}
    verts = [verts[o - 1] for o in used]
    faces = [[rm[i] for i in fc] for fc in faces]
if OBJS:
    for (on, im), st in sorted(OBJS.items(), key=lambda kv: -kv[1][0]):
        print('OBJ', on, im, st[0], tuple(round(x / st[0], 2) for x in st[1:4]), 'lo', [round(x, 2) for x in st[4]], 'hi', [round(x, 2) for x in st[5]])
if HIST:
    print('HIST', sorted(HIST.items(), key=lambda kv: -kv[1])[:12])
print('EXTRACT faces', len(faces), 'verts', len(verts), counts)
mtl = out[:-4] + '.mtl'
with open(mtl, 'w') as f:
    for n, rgb in pal:
        f.write(f'newmtl {n}\nKd {rgb[0]} {rgb[1]} {rgb[2]}\n\n')
with open(out, 'w') as f:
    f.write(f'mtllib {mtl.replace(chr(92), "/").split("/")[-1]}\n')
    for v in verts:
        f.write('v %.5f %.5f %.5f\n' % v)
    f.write('o Hair\n')
    for n in names:  # toc truoc -> slot 0
        f.write(f'usemtl {n}\n')
        for fc, c in zip(faces, cls):
            if c == n:
                f.write('f ' + ' '.join(map(str, fc)) + '\n')
print('EXTRACT_DONE', out)
