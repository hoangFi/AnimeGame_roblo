"""Kenseikan (kep toc trang gap khuc) cho Byakuo (134): gan them vao hair.obj da tach tu Toolbox (Toolbox khong co mau toc co kenseikan).
Toa do Roblox quanh tam dau (dau 1.2 -> +-0.6), mat truoc = -Z, +Y len.
Theo mo hinh mau chu du an gui (byakuya-kuchiki.zip, chi xem tham khao, khong dung luoi): 1 dai DOC giua dau tu tran qua dinh
ra sau, mat cat 3 nep gap song song (kieu xep quat), dau phia tran rang cua nhon theo tung nep + kep nho gap o thai duong ben +X. Vung vat lieu 'ken' (mau trong SPEC opts).

python tools/art/kenseikan.py [hair.obj]   (mac dinh assets/hair_refs/toolbox/byakuo/hair.obj; goi lai sau moi lan extract)
"""
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# tam tren dinh: (tam z, nua be rong z, goc dau, goc cuoi) - goc trong mat XY, 90 = dinh dau, 0 = ben +X
# dai doc: goc t trong mat YZ (0 = truoc tran, 90 = dinh, 180 = sau gay); X0 lech ngang, W rong, H cao nep, TIP rang cua tran (do)
BAND = dict(t0=34, t1=150, X0=0.0, W=.42, H=.08, TIP=10, ROWS=24)
# kep thai duong (+X, truoc): 1 tam ngan gap nep
CLIP = [(-.36, .08, -10, 26)]
T, CREASE, SEG = .05, .035, 12  # do day, do nho nep giua, so doan cung


def radius(vs, ang, z, dz=.1, da=9):
    """Ban kinh mat toc theo huong goc `ang` (do) tai lat cat z."""
    a = math.radians(ang)
    best = None
    for x, y, zz in vs:
        if abs(zz - z) > dz:
            continue
        r = math.hypot(x, y)
        if r < 1e-6:
            continue
        d = abs((math.degrees(math.atan2(y, x)) - ang + 180) % 360 - 180)
        if d < da:
            p = x * math.cos(a) + y * math.sin(a)
            best = p if best is None or p > best else best
    return best if best is not None else .8


def plate(vs, zc, hw, a0, a1, base, lift=0.):
    """Mot tam cong: luoi 3 lan cat theo z (mep - nep - mep), mat trong + mat ngoai. Tra ve (dinh, mat) voi chi so tu base+1."""
    V, F = [], []
    zs = (zc - hw, zc, zc + hw)
    ring = []
    angs = [a0 + (a1 - a0) * i / SEG for i in range(SEG + 1)]
    rs = [max(radius(vs, ang, z) for z in zs) for ang in angs]
    for _ in range(3):  # lam muot ban kinh (toc nhon tung lon -> tam khong gon song); giu max de khong chim vao toc
        rs = [max(rs[i], (rs[max(i - 1, 0)] + rs[i] + rs[min(i + 1, SEG)]) / 3) if 0 < i < SEG else rs[i] for i in range(SEG + 1)]
    for i, ang in enumerate(angs):
        a = math.radians(ang)
        r = rs[i] + .015 + lift
        col = []
        for j, z in enumerate(zs):
            up = CREASE if j == 1 else 0
            for rr in (r, r + T + up):  # trong, ngoai
                V.append((rr * math.cos(a), rr * math.sin(a), z))
                col.append(base + len(V))
        ring.append(col)  # col: [z0 in, z0 out, zm in, zm out, z1 in, z1 out]
    for i in range(SEG):
        p, q = ring[i], ring[i + 1]
        for j in (0, 1):  # 2 dai giua 3 lan cat
            F.append((p[2 * j + 1], q[2 * j + 1], q[2 * j + 3], p[2 * j + 3]))  # ngoai
            F.append((p[2 * j], p[2 * j + 2], q[2 * j + 2], q[2 * j]))          # trong
        F.append((p[0], q[0], q[1], p[1]))   # mep truoc
        F.append((p[4], p[5], q[5], q[4]))   # mep sau
    for c, rev in ((ring[0], True), (ring[-1], False)):  # 2 dau tam
        f = (c[0], c[2], c[4], c[5], c[3], c[1])
        F.append(tuple(reversed(f)) if rev else f)
    return V, F


def radius_yz(vs, t, x, dx=.09, da=8):
    """Ban kinh mat toc trong mat YZ theo goc t (do) quanh lat cat x."""
    a = math.radians(t)
    best = None
    for vx, vy, vz in vs:
        if abs(vx - x) > dx:
            continue
        d = abs((math.degrees(math.atan2(vy, -vz)) - t + 180) % 360 - 180)
        if d < da:
            p = vy * math.sin(a) - vz * math.cos(a)
            best = p if best is None or p > best else best
    return best


def band(vs, base):
    """Dai kenseikan doc giua dau. Tra ve (dinh, mat), chi so tu base+1."""
    b = BAND
    n = 7
    xs = [b['X0'] + b['W'] * (k / (n - 1) - .5) for k in range(n)]
    hs = [b['H'] if k % 2 else 0 for k in range(n)]  # 3 song nep (k = 1, 3, 5)
    # ban kinh theo t (chung ca dai -> dai cung, khong gon theo tung lon toc), lam muot, giu max
    grid = list(range(b['t0'] - b['TIP'] - 2, b['t1'] + 3, 2))
    rg = []
    for t in grid:
        r = [radius_yz(vs, t, x) for x in xs]
        r = [q for q in r if q is not None]
        rg.append(max(r) if r else None)
    good = [q for q in rg if q is not None] or [.8]
    rg = [q if q is not None else max(good) for q in rg]
    for _ in range(4):
        rg = [max(rg[i], (rg[max(i - 1, 0)] + rg[i] + rg[min(i + 1, len(rg) - 1)]) / 3) for i in range(len(rg))]

    def rf(t):
        f = (t - grid[0]) / 2
        i = max(0, min(len(rg) - 2, int(f)))
        u = min(1, max(0, f - i))
        return rg[i] * (1 - u) + rg[i + 1] * u
    V, F = [], []
    O = [[0] * (b['ROWS'] + 1) for _ in range(n)]
    I = [[0] * (b['ROWS'] + 1) for _ in range(n)]
    for k in range(n):
        t0 = b['t0'] - (b['TIP'] if k % 2 else 0)  # song nep nho ve truoc -> rang cua
        for i in range(b['ROWS'] + 1):
            t = t0 + (b['t1'] - t0) * i / b['ROWS']
            a = math.radians(t)
            r = rf(t) + .015
            for arr, rr in ((I, r), (O, r + .04 + hs[k])):
                V.append((xs[k], rr * math.sin(a), -rr * math.cos(a)))
                arr[k][i] = base + len(V)
    R = b['ROWS']
    for k in range(n - 1):
        for i in range(R):
            F.append((O[k][i], O[k][i + 1], O[k + 1][i + 1], O[k + 1][i]))
            F.append((I[k][i], I[k + 1][i], I[k + 1][i + 1], I[k][i + 1]))
        for i in (0, R):
            F.append((O[k][i], O[k + 1][i], I[k + 1][i], I[k][i]))
    for k in (0, n - 1):
        for i in range(R):
            F.append((O[k][i], I[k][i], I[k][i + 1], O[k][i + 1]))
    return V, F


def add(path):
    path = Path(path)
    lines = path.read_text().splitlines()
    if 'usemtl ken' in lines:  # goi lai nhieu lan khong nhan doi
        lines = lines[:lines.index('usemtl ken')]
    vs = [tuple(map(float, ln.split()[1:4])) for ln in lines if ln.startswith('v ')]
    base = len(vs)
    new_v, new_f = [], []
    v, f = band(vs, base)
    new_v += v; new_f += f
    for zc, hw, a0, a1 in CLIP:
        v, f = plate(vs, zc, hw, a0, a1, base + len(new_v), lift=.04)
        new_v += v; new_f += f
    out = lines + ['usemtl ken'] + ['v %.5f %.5f %.5f' % p for p in new_v] + ['f ' + ' '.join(map(str, f)) for f in new_f]
    path.write_text('\n'.join(out) + '\n')
    mtl = path.with_suffix('.mtl')
    if mtl.exists() and 'newmtl ken' not in mtl.read_text():
        mtl.write_text(mtl.read_text() + '\nnewmtl ken\nKd 0.95 0.95 0.95\n')
    print('KENSEIKAN', path, len(new_v), 'verts', len(new_f), 'faces')


if __name__ == '__main__':
    add(sys.argv[1] if len(sys.argv) > 1 else ROOT / 'assets/hair_refs/toolbox/byakuo/hair.obj')
