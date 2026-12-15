"""Mu da cho Smiling Statue (160): vuong mien 3 chop nhon (chop giua cao nhat) + khan trum xoa 2 ben/sau mat, tu dung
(Toolbox khong co mau). Toa do Roblox quanh tam dau (dau 1.2 -> +-0.6), mat truoc = -Z, giong .obj tu toolbox_pack_extract.py.
Vung: 'hair' = da (khan + dai vuong mien), 'crown' = chop.

python tools/art/statue_crown.py  -> assets/hair_refs/procedural/statue_crown.obj (+ .mtl)
"""
import math
from pathlib import Path

OUT = Path(__file__).resolve().parents[2] / 'assets/hair_refs/procedural/statue_crown.obj'
V, F = [], {'hair': [], 'crown': []}


def v(x, y, z):
    V.append((x, y, z))
    return len(V)


def quad(reg, a, b, c, d):
    F[reg].append((a, b, c, d))


def shell(reg, angs, ys, rad, th=.06):
    """Mat cong quanh truc dung: goc (0 = truoc -Z), do cao ys, ban kinh rad(y, a); day th, dong kin 4 canh."""
    def ring(r_off):
        return [[v(math.sin(a) * (rad(y, a) + r_off), y, -math.cos(a) * (rad(y, a) + r_off)) for a in angs] for y in ys]
    out, inn = ring(0), ring(-th)
    n, m = len(ys), len(angs)
    for i in range(n - 1):
        for j in range(m - 1):
            quad(reg, out[i][j], out[i][j + 1], out[i + 1][j + 1], out[i + 1][j])
            quad(reg, inn[i][j], inn[i + 1][j], inn[i + 1][j + 1], inn[i][j + 1])
    for i in range(n - 1):  # 2 canh dung
        quad(reg, out[i][0], out[i + 1][0], inn[i + 1][0], inn[i][0])
        quad(reg, out[i][-1], inn[i][-1], inn[i + 1][-1], out[i + 1][-1])
    for j in range(m - 1):  # canh tren / duoi
        quad(reg, out[0][j], inn[0][j], inn[0][j + 1], out[0][j + 1])
        quad(reg, out[-1][j], out[-1][j + 1], inn[-1][j + 1], inn[-1][j])


def spike(reg, cx, cz, base, y0, h, lean=0., sides=4):
    """Chop nhon (chop 4 mat), nghieng ra ngoai theo x."""
    pts = [v(cx + math.cos(k * 2 * math.pi / sides + math.pi / 4) * base, y0, cz + math.sin(k * 2 * math.pi / sides + math.pi / 4) * base)
           for k in range(sides)]
    tip = v(cx + lean, y0 + h, cz)
    for k in range(sides):
        F[reg].append((pts[k], pts[(k + 1) % sides], tip))
    F[reg].append(tuple(reversed(pts)))


# khan trum: tu dinh dau xuong vai, chua mat truoc (goc 55..305 do), loe dan xuong duoi
angs = [math.radians(a) for a in range(55, 306, 10)]
ys = [.72 - k * .12 for k in range(14)]  # .72 -> -.84
shell('hair', angs, ys, lambda y, a: .66 + max(0, .5 - y) * .12)
# chom dau tron phia tren khan (phu dinh dau)
for k in range(6):
    y0, y1 = .72 + k * .03, .72 + (k + 1) * .03
    r0, r1 = .66 * math.cos(math.asin(min(1, k / 6))), .66 * math.cos(math.asin(min(1, (k + 1) / 6)))
    a = [math.radians(t) for t in range(0, 361, 15)]
    shell('hair', a, [y1, y0], lambda y, _a, y0=y0, r0=r0, r1=r1: r0 + (r1 - r0) * (y - y0) / .03, th=.03)
# dai vuong mien quanh tran
shell('crown', [math.radians(t) for t in range(0, 361, 10)], [.86, .62], lambda y, a: .7, th=.08)
# 3 chop: giua cao, 2 ben thap hon nghieng ra ngoai; them 2 chop sau nho
spike('crown', 0, -.05, .26, .84, 1.25)
spike('crown', -.42, -.05, .2, .84, .8, lean=-.12)
spike('crown', .42, -.05, .2, .84, .8, lean=.12)

OUT.parent.mkdir(parents=True, exist_ok=True)
mtl = OUT.with_suffix('.mtl')
mtl.write_text('newmtl hair\nKd .7 .65 .58\n\nnewmtl crown\nKd .6 .55 .5\n')
with open(OUT, 'w') as f:
    f.write(f'mtllib {mtl.name}\n')
    for p in V:
        f.write('v %.5f %.5f %.5f\n' % p)
    f.write('o Hair\n')
    for reg in ('hair', 'crown'):
        f.write(f'usemtl {reg}\n')
        for fc in F[reg]:
            f.write('f ' + ' '.join(map(str, fc)) + '\n')
print('CROWN', OUT, len(V), sum(len(x) for x in F.values()))
