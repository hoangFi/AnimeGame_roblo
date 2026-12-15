"""
Mesh phu kien P3 cho Old Man Buck (placeholder co chu dich, thay duoc bang mesh model tay sau):
  buck_mustache   ria bac, uon theo mat cong cua dau, hai dau rủ xuong
  buck_goggles    gong kinh the thao om dau + quai sau dau (mau toi)
  buck_lens       mat kinh cong (xanh nhat, ban trong)
  buck_hairring   vong toc bac quanh gay va hai ben (hoi dinh), bong xu

Toa do: don vi stud, goc toa do = tam dau, -Z = phia truoc mat (giong Roblox), dau coi nhu tru ban kinh R.
Ra: assets/meshes/<ten>.obj (de import/upload) + <ten>.mesh (Roblox mesh v2.00, de xem truoc qua rbxasset:// trong Studio)

Chay: python tools/art/make_meshes.py [R]
"""

import math
import os
import struct
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "meshes")
os.makedirs(OUT, exist_ok=True)

def _radius_arg():
    try:
        return float(sys.argv[1]) if __name__ == "__main__" and len(sys.argv) > 1 else 0.6
    except ValueError:
        return 0.6


R = _radius_arg()  # ban kinh dau (do trong Studio)


def v_add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def v_sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def v_mul(a, k):
    return (a[0] * k, a[1] * k, a[2] * k)


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def norm(a):
    l = math.sqrt(dot(a, a)) or 1.0
    return (a[0] / l, a[1] / l, a[2] / l)


class Mesh:
    def __init__(self):
        self.v = []
        self.f = []

    def add(self, p):
        self.v.append(p)
        return len(self.v) - 1

    def tri(self, a, b, c):
        self.f.append((a, b, c))

    def quad(self, a, b, c, d):
        self.tri(a, b, c)
        self.tri(a, c, d)

    def merge(self, other):
        off = len(self.v)
        self.v += other.v
        self.f += [(a + off, b + off, c + off) for a, b, c in other.f]

    def normals(self):
        n = [(0.0, 0.0, 0.0)] * len(self.v)
        for a, b, c in self.f:
            fn = cross(v_sub(self.v[b], self.v[a]), v_sub(self.v[c], self.v[a]))
            for i in (a, b, c):
                n[i] = v_add(n[i], fn)
        return [norm(x) for x in n]

    def orient_outward(self, center_fn):
        """Lat tam giac de phap tuyen huong ra ngoai (so voi diem tam cua tung tiet dien)."""
        out = []
        for a, b, c in self.f:
            fn = cross(v_sub(self.v[b], self.v[a]), v_sub(self.v[c], self.v[a]))
            mid = v_mul(v_add(v_add(self.v[a], self.v[b]), self.v[c]), 1 / 3)
            if dot(fn, v_sub(mid, center_fn(mid))) < 0:
                out.append((a, c, b))
            else:
                out.append((a, b, c))
        self.f = out


def sweep(path, frames, profile_fn, ring=12, closed=False, caps=True):
    """path: list diem; frames: list (side, up) don vi; profile_fn(i, k) -> (w, h, offset_side, offset_up) cua ellipse."""
    m = Mesh()
    rings = []
    centers = []
    for i, p in enumerate(path):
        side, up = frames[i]
        w, h, os_, ou = profile_fn(i, i / (len(path) - 1))
        c = v_add(p, v_add(v_mul(side, os_), v_mul(up, ou)))
        centers.append(c)
        idx = []
        for j in range(ring):
            a = j / ring * 2 * math.pi
            q = v_add(c, v_add(v_mul(side, math.cos(a) * w), v_mul(up, math.sin(a) * h)))
            idx.append(m.add(q))
        rings.append(idx)
    n = len(rings)
    for i in range(n - 1 + (1 if closed else 0)):
        r0, r1 = rings[i], rings[(i + 1) % n]
        for j in range(ring):
            m.quad(r0[j], r0[(j + 1) % ring], r1[(j + 1) % ring], r1[j])
    if caps and not closed:
        for k, r in ((0, rings[0]), (n - 1, rings[-1])):
            ci = m.add(centers[k])
            for j in range(ring):
                m.tri(ci, r[j], r[(j + 1) % ring])

    # huong phap tuyen: so voi tam tiet dien gan nhat
    def center_of(pt):
        best, bd = centers[0], 1e9
        for c in centers:
            d = dot(v_sub(pt, c), v_sub(pt, c))
            if d < bd:
                best, bd = c, d
        return best

    m.orient_outward(center_of)
    return m


def arc_path(a0, a1, n, radius, y_fn):
    """Cung quanh truc Y: goc a (rad), a=0 la chinh dien (-Z). Tra ve path + frame (side = tiep tuyen? khong: side = huong ra ngoai)."""
    path, frames = [], []
    for i in range(n):
        k = i / (n - 1)
        a = a0 + (a1 - a0) * k
        outward = (math.sin(a), 0.0, -math.cos(a))
        p = v_mul(outward, radius)
        p = (p[0], y_fn(k), p[2])
        path.append(p)
        frames.append((outward, (0.0, 1.0, 0.0)))  # tiet dien nam trong mat phang (huong ra ngoai, len tren)
    return path, frames


# ---------------------------------------------------------------------------
def mustache():
    span = math.radians(34)
    path, frames = arc_path(-span, span, 41, R + 0.035, lambda k: -0.07 - 0.075 * abs(2 * k - 1) ** 2.4)

    def prof(i, k):
        u = abs(2 * k - 1)
        h = (0.085 * (1 - 0.6 * u ** 1.6) + 0.018) * (1 - 0.28 * math.exp(-((2 * k - 1) / 0.1) ** 2))
        d = 0.05 * (1 - 0.5 * u) + 0.014
        return d, h, 0.0, 0.0

    return sweep(path, frames, prof, ring=12)


def goggles():
    # gong: hai ong tron chay theo mep tren / duoi cua mat kinh + hai thanh doc o hai dau; quai vong ra sau dau
    span = math.radians(50)
    yc = 0.07
    top_y = lambda k: yc + 0.12 - 0.02 * abs(2 * k - 1) ** 2
    bot_y = lambda k: yc - 0.1 + 0.03 * abs(2 * k - 1) ** 2 + 0.05 * math.exp(-((2 * k - 1) / 0.12) ** 2)
    m = Mesh()
    for yf in (top_y, bot_y):
        path, frames = arc_path(-span, span, 37, R + 0.075, yf)
        m.merge(sweep(path, frames, lambda i, k: (0.03, 0.03, 0, 0), ring=8))
    for sgn in (-1, 1):  # thanh doc hai dau
        a = sgn * span
        out = (math.sin(a), 0, -math.cos(a))
        p0 = v_mul(out, R + 0.075)
        path = [(p0[0], bot_y(1) - 0.005 + t * (top_y(1) - bot_y(1) + 0.01), p0[2]) for t in [x / 8 for x in range(9)]]
        side = norm(cross((0, 1, 0), out))
        frames = [(out, side)] * len(path)
        m.merge(sweep(path, frames, lambda i, k: (0.034, 0.034, 0, 0), ring=8))
    # quai: dai det quanh gay
    path, frames = arc_path(span, 2 * math.pi - span, 49, R + 0.02, lambda k: yc + 0.01)
    m.merge(sweep(path, frames, lambda i, k: (0.022, 0.05, 0, 0), ring=8, caps=True))
    return m


def lens():
    span = math.radians(48)
    yc = 0.07
    n_a, n_y = 33, 9
    m = Mesh()
    grid = []
    for i in range(n_a):
        k = i / (n_a - 1)
        a = -span + 2 * span * k
        top = yc + 0.115 - 0.02 * abs(2 * k - 1) ** 2
        bot = yc - 0.095 + 0.03 * abs(2 * k - 1) ** 2 + 0.05 * math.exp(-((2 * k - 1) / 0.12) ** 2)
        row = []
        for j in range(n_y):
            y = bot + (top - bot) * j / (n_y - 1)
            out = (math.sin(a), 0, -math.cos(a))
            bulge = 0.012 * math.sin(math.pi * j / (n_y - 1))
            p = v_mul(out, R + 0.07 + bulge)
            row.append(m.add((p[0], y, p[2])))
        grid.append(row)
    for i in range(n_a - 1):
        for j in range(n_y - 1):
            m.quad(grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j])
    # mat kinh 1 lop (2 mat de nhin tu ca hai phia)
    back = [(a, c, b) for a, b, c in m.f]
    m.orient_outward(lambda p: (0.0, p[1], 0.0))
    m.f = m.f + [(a, c, b) for a, b, c in m.f]
    return m


def hair_ring():
    # vong toc bong quanh gay va hai ben, dinh hoi; bum toc to hon tren tai
    a0, a1 = math.radians(62), math.radians(298)
    n_a, ring = 61, 14
    m = Mesh()
    rings, centers = [], []
    for i in range(n_a):
        k = i / (n_a - 1)
        a = a0 + (a1 - a0) * k
        out = (math.sin(a), 0, -math.cos(a))
        ear = math.exp(-((a - math.radians(90)) / 0.35) ** 2) + math.exp(-((a - math.radians(270)) / 0.35) ** 2)
        end = min(k, 1 - k)
        taper = min(1.0, end / 0.08)
        back = math.exp(-((a - math.pi) / 0.9) ** 2)
        h = (0.16 + 0.05 * ear + 0.06 * back) * (0.35 + 0.65 * taper)
        d = (0.07 + 0.07 * ear) * (0.4 + 0.6 * taper)
        cy = -0.06 + 0.02 * ear - 0.03 * back
        c = v_add(v_mul(out, R + d * 0.45), (0, cy, 0))
        centers.append(c)
        idx = []
        for j in range(ring):
            t = j / ring * 2 * math.pi
            fluff = 1 + 0.12 * math.sin(3 * t + i * 0.9) * math.sin(i * 0.55)
            q = v_add(c, v_add(v_mul(out, math.cos(t) * d * fluff), (0, math.sin(t) * h * fluff, 0)))
            idx.append(m.add(q))
        rings.append(idx)
    for i in range(n_a - 1):
        for j in range(ring):
            m.quad(rings[i][j], rings[i][(j + 1) % ring], rings[i + 1][(j + 1) % ring], rings[i + 1][j])
    for k, r in ((0, rings[0]), (n_a - 1, rings[-1])):
        ci = m.add(centers[k])
        for j in range(ring):
            m.tri(ci, r[j], r[(j + 1) % ring])

    def center_of(pt):
        best, bd = centers[0], 1e9
        for c in centers:
            dd = dot(v_sub(pt, c), v_sub(pt, c))
            if dd < bd:
                best, bd = c, dd
        return best

    m.orient_outward(center_of)
    return m


# ---------------------------------------------------------------------------
def write_obj(m, name):
    p = os.path.join(OUT, name + ".obj")
    nrm = m.normals()
    with open(p, "w") as f:
        f.write("# Hustle for a Better Life - %s (studs, -Z forward)\n" % name)
        for x, y, z in m.v:
            f.write("v %.5f %.5f %.5f\n" % (x, y, z))
        for x, y, z in nrm:
            f.write("vn %.5f %.5f %.5f\n" % (x, y, z))
        for a, b, c in m.f:
            f.write("f %d//%d %d//%d %d//%d\n" % (a + 1, a + 1, b + 1, b + 1, c + 1, c + 1))
    return p


def write_mesh_v2(m, name):
    """Roblox mesh v2.00: header 12 byte, vertex 40 byte (pos, normal, uvw, rgba), face 12 byte."""
    p = os.path.join(OUT, name + ".mesh")
    nrm = m.normals()
    with open(p, "wb") as f:
        f.write(b"version 2.00\n")
        f.write(struct.pack("<HBBII", 12, 40, 12, len(m.v), len(m.f)))
        for (x, y, z), (nx, ny, nz) in zip(m.v, nrm):
            f.write(struct.pack("<fff fff fff BBBB", x, y, z, nx, ny, nz, 0.0, 0.0, 0.0, 255, 255, 255, 255))
        for a, b, c in m.f:
            f.write(struct.pack("<III", a, b, c))
    return p


if __name__ == "__main__":
    for name, fn in (("buck_mustache", mustache), ("buck_goggles", goggles), ("buck_lens", lens), ("buck_hairring", hair_ring)):
        m = fn()
        write_obj(m, name)
        write_mesh_v2(m, name)
        print("%-16s verts %5d  tris %5d" % (name, len(m.v), len(m.f)))
