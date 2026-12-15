"""Jinwu Shadow (159) sword (2026-12-08, from the owner's reference image): a long glowing cyan blade with a pale-cyan edge and a deeper
cyan core, a small dark guard, and a black grip with a pommel. Built from scratch, the same way as tools/art/igris_sword_proc.py.
Tattered shadow ribbons are part of the gear (jinwu_shadow_gear.py), not this mesh.

python tools/art/jinwu_sword_proc.py  -> assets/models_ref/jinwu/sword.obj (+ .mtl) + sword.png (64x64, 4 flat color cells)
Coordinates: long axis +Y (pommel y=0 -> tip), width X, thickness Z; unit = R6 stud.
"""
import math
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/models_ref/jinwu'
L = 3.5                    # blade length
W0, T0 = .2, .045          # blade half-width at the base, half-thickness
CORE = .5                  # deep-cyan core = 50% of the width
GUARD = (.3, .12, .1)      # guard half-width, height, half-depth
HANDLE = (.16, .95, .06)   # grip from y .16 -> .95, radius
PATCH = {'edge': (.25, .75), 'core': (.75, .75), 'grip': (.25, .25), 'guard': (.75, .25)}
COLORS = {'edge': (175, 255, 255), 'core': (10, 200, 235), 'grip': (16, 16, 20), 'guard': (38, 42, 52)}

V, F = [], []


def quad(a, b, c, d, m):
    F.append(((a, b, c, d), m))


def prism(y0, y1, r0, r1, n, m, cap=True):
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


prism(0, .16, .1, .075, 8, 'guard')                                   # pommel
prism(HANDLE[0], HANDLE[1], HANDLE[2], HANDLE[2], 8, 'grip')
for y in (.35, .6):
    prism(y, y + .04, HANDLE[2] + .012, HANDLE[2] + .012, 8, 'guard')
gy = HANDLE[1] + GUARD[1] / 2
box(0, gy, 0, GUARD[0], GUARD[1] / 2, GUARD[2], 'guard')
box(0, gy + .03, 0, .12, GUARD[1] / 2 + .05, GUARD[2] + .015, 'grip')
y0 = HANDLE[1] + GUARD[1]
stations = [(0, 1.0), (.82, .96), (.94, .55), (1.0, 0.0)]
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
SIDE = ['edge', 'core', 'edge', 'edge', 'core', 'edge']
for r0, r1 in zip(rings, rings[1:]):
    for i in range(6):
        j = (i + 1) % 6
        a, b, c, d = r0[i], r0[j], r1[j], r1[i]
        if c == d:
            F.append(((a, b, c), SIDE[i]))
        else:
            quad(a, b, c, d, SIDE[i])
F.append((tuple(reversed(rings[0])), 'edge'))

OUT.mkdir(parents=True, exist_ok=True)
img = Image.new('RGB', (64, 64))
for name, (u, v) in PATCH.items():
    x0, y0_ = int((u - .25) * 64), int((1 - v - .25) * 64)
    img.paste(COLORS[name], (x0, y0_, x0 + 32, y0_ + 32))
img.save(OUT / 'sword.png')
uv_idx = {n: i + 1 for i, n in enumerate(PATCH)}
with open(OUT / 'sword.mtl', 'w') as fh:
    fh.write('newmtl JinwuSword\nKd 1 1 1\nmap_Kd sword.png\n')
with open(OUT / 'sword.obj', 'w') as fh:
    fh.write('mtllib sword.mtl\no JinwuSword\n')
    for p in V:
        fh.write('v %.5f %.5f %.5f\n' % p)
    for n, (u, v) in PATCH.items():
        fh.write('vt %.4f %.4f\n' % (u, v))
    fh.write('usemtl JinwuSword\n')
    for idx, m in F:
        fh.write('f ' + ' '.join('%d/%d' % (i + 1, uv_idx[m]) for i in idx) + '\n')
print('JINWU_SWORD', len(V), 'verts', sum(len(i) - 2 for i, _ in F), 'tris', 'length', round(y0 + L, 2))
