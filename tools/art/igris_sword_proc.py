"""Kiem Igris tu dung (2026-12-08, theo anh manhwa chu du an gui): truong kiem thang, luoi dai, VIEN VANG + LOI DEN chay doc giua,
chan kiem + num chuoi vang, chuoi den - khong hoa van/sam set (mau igris-broadsword.zip bi chu du an che: nhieu chi tiet, sai mau).
Thay cho tools/art/igris_sword_prep.py (giu lai, khong dung).

python tools/art/igris_sword_proc.py  -> assets/models_ref/igris/sword.obj (+ .mtl) + sword.png (64x64, 4 o mau phang)
Toa do: truc dai +Y (num chuoi y=0 -> mui), be ngang X, day Z; don vi = stud R6. anime_r6_build.build_prop dat vao tay.
"""
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/models_ref/igris'
L = 3.7                    # chieu dai luoi
W0, T0 = .34, .055         # nua be ngang luoi o goc, nua be day
CORE = .42                 # loi den = 42% be ngang giua
GUARD = (.52, .16, .12)    # nua ngang, cao, nua day chan kiem
HANDLE = (.22, 1.08, .075) # chuoi tu y .22 -> 1.08, ban kinh
# o mau trong sword.png (u, v tam o)
PATCH = {'gold': (.25, .75), 'black': (.75, .75), 'grip': (.25, .25), 'gold_dk': (.75, .25)}
COLORS = {'gold': (232, 178, 62), 'black': (14, 13, 16), 'grip': (30, 22, 20), 'gold_dk': (170, 118, 34)}

V, F = [], []  # F: (chi so dinh 0-based, o mau)


def quad(a, b, c, d, m):
    F.append(((a, b, c, d), m))


def prism(y0, y1, r0, r1, n, m, cap=True):
    """Ong n canh doc truc Y (chuoi / num)."""
    base = len(V)
    for y, r in ((y0, r0), (y1, r1)):
        for k in range(n):
            q = math.tau * (k + .5) / n
            V.append((math.cos(q) * r, y, math.sin(q) * r))
    for k in range(n):
        k2 = (k + 1) % n
        quad(base + k, base + k2, base + n + k2, base + n + k, m)
    if cap:
        F.append((tuple(base + k for k in reversed(range(n))), m))
        F.append((tuple(base + n + k for k in range(n)), m))


def box(cx, cy, cz, hx, hy, hz, m):
    b = len(V)
    for z in (-hz, hz):
        for y in (-hy, hy):
            for x in (-hx, hx):
                V.append((cx + x, cy + y, cz + z))
    for f in ((0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)):
        F.append((tuple(b + i for i in f), m))


# num chuoi + chuoi + vong vang
prism(0, .22, .13, .1, 8, 'gold')
prism(HANDLE[0], HANDLE[1], HANDLE[2], HANDLE[2], 8, 'grip')
for y in (.45, .75):
    prism(y, y + .05, HANDLE[2] + .015, HANDLE[2] + .015, 8, 'gold_dk')
# chan kiem: than ngang + 2 dau nho nhon nhe
gy = HANDLE[1] + GUARD[1] / 2
box(0, gy, 0, GUARD[0], GUARD[1] / 2, GUARD[2], 'gold')
box(0, gy + .02, 0, .2, GUARD[1] / 2 + .05, GUARD[2] + .02, 'gold_dk')
# luoi: mat cat luc giac (mep, vai loi tren/duoi), loi den giua, vien vang; thon dan ve mui
y0 = HANDLE[1] + GUARD[1]
stations = [(0, 1.0), (.72, .9), (.9, .55), (1.0, 0.0)]
rings = []
for f, k in stations:
    y = y0 + L * f; w = W0 * k; t = T0 * max(k, .25)
    if k == 0:
        V.append((0, y, 0)); rings.append([len(V) - 1] * 6); continue
    pts = [(w, 0), (CORE * w, t), (-CORE * w, t), (-w, 0), (-CORE * w, -t), (CORE * w, -t)]
    b = len(V)
    for x, z in pts:
        V.append((x, y, z))
    rings.append([b + i for i in range(6)])
SIDE = ['gold', 'black', 'gold', 'gold', 'black', 'gold']  # canh 0: mep+ -> vai tren, 1: loi tren, ...
for r0, r1 in zip(rings, rings[1:]):
    for i in range(6):
        j = (i + 1) % 6
        a, b, c, d = r0[i], r0[j], r1[j], r1[i]
        if c == d:
            F.append(((a, b, c), SIDE[i]))
        else:
            quad(a, b, c, d, SIDE[i])
F.append((tuple(reversed(rings[0])), 'gold'))

OUT.mkdir(parents=True, exist_ok=True)
img = Image.new('RGB', (64, 64))
for name, (u, v) in PATCH.items():
    x0, y0_ = int((u - .25) * 64), int((1 - v - .25) * 64)
    img.paste(COLORS[name], (x0, y0_, x0 + 32, y0_ + 32))
img.save(OUT / 'sword.png')
uv_idx = {n: i + 1 for i, n in enumerate(PATCH)}
with open(OUT / 'sword.mtl', 'w') as fh:
    fh.write('newmtl IgrisSword\nKd 1 1 1\nmap_Kd sword.png\n')
with open(OUT / 'sword.obj', 'w') as fh:
    fh.write('mtllib sword.mtl\no IgrisSword\n')
    for p in V:
        fh.write('v %.5f %.5f %.5f\n' % p)
    for n, (u, v) in PATCH.items():
        fh.write('vt %.4f %.4f\n' % (u, v))
    fh.write('usemtl IgrisSword\n')
    for idx, m in F:
        fh.write('f ' + ' '.join('%d/%d' % (i + 1, uv_idx[m]) for i in idx) + '\n')
tris = sum(len(i) - 2 for i, _ in F)
print('SWORD_PROC', len(V), 'verts', tris, 'tris', 'length', round(y0 + L, 2))
