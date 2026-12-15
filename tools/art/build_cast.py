"""
Dung 6 Baller benchmark thanh asset hoan chinh (pipeline D, asset cuoi cung lam o Blender).

Moi nhan vat -> assets/ballers/<key>/
  body_atlas.png          1024x1024: quan ao (layout classic 585x559 o goc trai tren) + bang mau phu kien than
  head_<expr>.png         512x512: mat (phan tren 448px chieu thang mat truoc) + dai mau phu kien dau (64px duoi)
  <Part>.mesh             Roblox mesh v2 cho 15 khuc R15, toa do cuc bo cua khuc (de han vao rig R15)
  obj/<Part>.obj          cung hinh, toa do HumanoidRootPart (de Blender lap rap / render / xuat FBX)
Toa do Roblox: Y len, -Z la mat truoc, +X la ben PHAI nhan vat. Don vi stud.

Chay: python tools/art/build_cast.py   (roi D:\\blender.exe -b --python tools/art/blender_cast.py)
"""

import json
import math
import os
import random
import struct
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cast_textures as CT  # noqa: E402
import make_meshes as MM  # noqa: E402
import make_textures as T  # noqa: E402
import hair_locks as HL  # noqa: E402
import cast_generic as CG  # noqa: E402
from PIL import Image  # noqa: E402

OUT = os.path.join(T.ROOT, "assets", "ballers")
ATLAS = 1024
HEAD_TEX = 512
FACE_H = 448  # chieu cao vung mat trong head texture

# Tam tung khuc R15 o tu the nghi, so voi HumanoidRootPart (do bang tools/DevDumpR15.lua)
PART_CENTER = {
    "LowerTorso": (0, -0.8, 0), "UpperTorso": (0, 0.2, 0), "Head": (0, 1.586, 0),
    "LeftUpperArm": (-1.5, 0.369, 0), "LeftLowerArm": (-1.5, -0.224, 0), "LeftHand": (-1.5, -0.85, 0),
    "RightUpperArm": (1.5, 0.369, 0), "RightLowerArm": (1.5, -0.224, 0), "RightHand": (1.5, -0.85, 0),
    "LeftUpperLeg": (-0.5, -1.421, 0), "LeftLowerLeg": (-0.5, -2.201, 0), "LeftFoot": (-0.5, -2.85, 0),
    "RightUpperLeg": (0.5, -1.421, 0), "RightLowerLeg": (0.5, -2.201, 0), "RightFoot": (0.5, -2.85, 0),
}
GROUND = -3.192
LEG_DY = 271  # vung chan (Pants) duoc chep xuong duoi atlas: tranh de len vung tay (Shirt) vi template dung chung vung limb
HEAD_C = (0.0, 1.6, 0.0)  # tam dau "co dien" (than tren den y=1.0, dau cao 1.2)


# ---------------------------------------------------------------------------
# Mesh co UV
# ---------------------------------------------------------------------------
class Mesh:
    def __init__(self):
        self.p, self.n, self.uv, self.f = [], [], [], []

    def vert(self, p, n, uv):
        self.p.append(p)
        self.n.append(n)
        self.uv.append(uv)
        return len(self.p) - 1

    def tri(self, a, b, c):
        self.f.append((a, b, c))

    def extend(self, other):
        o = len(self.p)
        self.p += other.p
        self.n += other.n
        self.uv += other.uv
        self.f += [(a + o, b + o, c + o) for a, b, c in other.f]

    def translated(self, d):
        m = Mesh()
        m.p = [(x + d[0], y + d[1], z + d[2]) for x, y, z in self.p]
        m.n, m.uv, m.f = list(self.n), list(self.uv), list(self.f)
        return m


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def norm(a):
    l = math.sqrt(dot(a, a)) or 1.0
    return (a[0] / l, a[1] / l, a[2] / l)


def from_simple(sm, uv, double=False):
    """make_meshes.Mesh (chi vi tri) -> Mesh co phap tuyen min + 1 diem UV (mau dac)."""
    m = Mesh()
    if getattr(sm, "flat", False):  # khoi hop: do bong PHANG (moi mat 1 phap tuyen), khong loang nhu goi
        for a_, b_, c_ in sm.f:
            pa, pb, pc = sm.v[a_], sm.v[b_], sm.v[c_]
            n = norm(cross(sub(pb, pa), sub(pc, pa)))
            ids = [m.vert(q, n, uv) for q in (pa, pb, pc)]
            m.tri(*ids)
        return m
    nrm = sm.normals()
    for p, n in zip(sm.v, nrm):
        m.vert(p, n, uv)
    m.f = list(sm.f)
    if double:
        o = len(m.p)
        for p, n in zip(sm.v, nrm):
            m.vert(p, (-n[0], -n[1], -n[2]), uv)
        m.f += [(a + o, c + o, b + o) for a, b, c in sm.f]
    return m


def quad(m, corners, uvs, normal):
    idx = [m.vert(c, normal, u) for c, u in zip(corners, uvs)]
    a, b, c, d = idx
    # dam bao chieu tam giac CCW nhin tu phia phap tuyen
    if dot(cross(sub(corners[1], corners[0]), sub(corners[2], corners[0])), normal) < 0:
        m.tri(a, c, b)
        m.tri(a, d, c)
    else:
        m.tri(a, b, c)
        m.tri(a, c, d)


# ---------------------------------------------------------------------------
# Atlas than: vung template + bang mau
# ---------------------------------------------------------------------------
class Palette:
    def __init__(self, origin, cell, cols, size):
        self.origin, self.cell, self.cols, self.size = origin, cell, cols, size
        self.colors = []

    def reserve(self, painter, ncells=1, along_x=False):
        """Giu ncells o lien nhau (cung hang) cho noi dung rieng (vd. texture toc). painter(img, (x, y, w, h)).
           -> ham uv(u, v). along_x: v (chieu dai) chay theo truc X cua vung (vung rong ncells o)."""
        i = len(self.colors)
        if (i % self.cols) + ncells > self.cols:  # khong du cho tren hang: lap o trong toi het hang
            while len(self.colors) % self.cols:
                self.colors.append("#FFFFFF")
            i = len(self.colors)
        self.colors.append(painter)
        for _ in range(ncells - 1):
            self.colors.append(None)
        x = self.origin[0] + (i % self.cols) * self.cell
        y = self.origin[1] + (i // self.cols) * self.cell
        w, h = self.cell * ncells, self.cell
        pad = 3 if ncells > 1 else 8  # o don: chua le rong de khong lem sang o ben canh
        self._regions = getattr(self, "_regions", {})
        self._regions[i] = (x, y, w, h)

        def uvf(u, v):
            if along_x:
                return ((x + pad + v * (w - 2 * pad)) / self.size, (y + pad + u * (h - 2 * pad)) / self.size)
            return ((x + pad + u * (w - 2 * pad)) / self.size, (y + pad + v * (h - 2 * pad)) / self.size)
        return uvf

    def uv(self, hexcolor):
        if hexcolor not in self.colors:
            self.colors.append(hexcolor)
        i = self.colors.index(hexcolor)
        px = self.origin[0] + (i % self.cols) * self.cell + self.cell / 2
        py = self.origin[1] + (i // self.cols) * self.cell + self.cell / 2
        return (px / self.size, py / self.size)

    def paint(self, img):
        from PIL import ImageDraw
        d = ImageDraw.Draw(img)
        for i, h in enumerate(self.colors):
            x = self.origin[0] + (i % self.cols) * self.cell
            y = self.origin[1] + (i // self.cols) * self.cell
            if h is None:
                continue
            if callable(h):
                h(img, getattr(self, "_regions", {}).get(i, (x, y, self.cell, self.cell)))
                continue
            d.rectangle([x, y, x + self.cell - 1, y + self.cell - 1], fill=T.hexc(h))


def region_uv(rect, a, b, size=ATLAS):
    """rect (x,y,w,h) template; lat ngang theo ty le chieu cao [a,b] -> 4 goc UV (TL,TR,BR,BL)."""
    x, y, w, h = rect
    # thu vao 0.6px de khong lem sang vung ben canh
    x0, x1 = (x + 0.6) / size, (x + w - 0.6) / size
    y0, y1 = (y + h * a + 0.6) / size, (y + h * b - 0.6) / size
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def box(m, x0, x1, y0, y1, z0, z1, faces):
    """faces: dict F,B,R,L,U,D -> list 4 UV (TL,TR,BR,BL) hoac 1 UV (mau dac). Toa do Roblox."""
    def uvs(k):
        v = faces[k]
        return v if isinstance(v, list) else [v] * 4
    # F (z0, -Z): trai anh = +X
    quad(m, [(x1, y1, z0), (x0, y1, z0), (x0, y0, z0), (x1, y0, z0)], uvs("F"), (0, 0, -1))
    # B (z1, +Z): trai anh = -X
    quad(m, [(x0, y1, z1), (x1, y1, z1), (x1, y0, z1), (x0, y0, z1)], uvs("B"), (0, 0, 1))
    # R (x1, +X): trai anh = +Z (sau)
    quad(m, [(x1, y1, z1), (x1, y1, z0), (x1, y0, z0), (x1, y0, z1)], uvs("R"), (1, 0, 0))
    # L (x0, -X): trai anh = -Z (truoc)
    quad(m, [(x0, y1, z0), (x0, y1, z1), (x0, y0, z1), (x0, y0, z0)], uvs("L"), (-1, 0, 0))
    # U (y1): tren anh = sau
    quad(m, [(x1, y1, z1), (x0, y1, z1), (x0, y1, z0), (x1, y1, z0)], uvs("U"), (0, 1, 0))
    # D (y0): tren anh = truoc
    quad(m, [(x1, y0, z0), (x0, y0, z0), (x0, y0, z1), (x1, y0, z1)], uvs("D"), (0, -1, 0))


def body_parts(skin_uv):
    """15 khuc than blocky (toa do HRP) theo template classic."""
    P = {}
    TT, RL, LL = T.TORSO, T.RIGHT_LIMB, T.LEFT_LIMB
    s = skin_uv
    m = Mesh()
    box(m, -1, 1, -0.6, 1.0, -0.5, 0.5, {"F": region_uv(TT["F"], 0, 0.8), "B": region_uv(TT["B"], 0, 0.8),
                                       "R": region_uv(TT["R"], 0, 0.8), "L": region_uv(TT["L"], 0, 0.8),
                                       "U": region_uv(TT["U"], 0, 1), "D": s})
    P["UpperTorso"] = m
    m = Mesh()
    box(m, -1, 1, -1.0, -0.6, -0.5, 0.5, {"F": region_uv(TT["F"], 0.8, 1), "B": region_uv(TT["B"], 0.8, 1),
                                        "R": region_uv(TT["R"], 0.8, 1), "L": region_uv(TT["L"], 0.8, 1),
                                        "U": s, "D": region_uv(TT["D"], 0, 1)})
    P["LowerTorso"] = m

    def limb(side, xc, segs, reg):
        outer, inner = ("R", "L") if side == "Right" else ("L", "R")
        for name, y0, y1, a, b, top, bottom in segs:
            m = Mesh()
            faces = {"F": region_uv(reg["F"], a, b), "B": region_uv(reg["B"], a, b)}
            # +X la ben phai nhan vat
            plus_x = outer if side == "Right" else inner
            minus_x = inner if side == "Right" else outer
            faces["R"] = region_uv(reg[plus_x], a, b)
            faces["L"] = region_uv(reg[minus_x], a, b)
            faces["U"] = region_uv(reg["U"], 0, 1) if top else s
            faces["D"] = region_uv(reg["D"], 0, 1) if bottom else s
            box(m, xc - 0.5, xc + 0.5, y0, y1, -0.5, 0.5, faces)
            P[side + name] = m

    arm = [("UpperArm", 0.0, 1.0, 0, 0.5, True, False), ("LowerArm", -0.75, 0.0, 0.5, 0.875, False, False),
           ("Hand", -1.0, -0.75, 0.875, 1, False, True)]
    leg_len = -1.0 - GROUND
    k1, k2 = 1.05 / leg_len, (1.05 + 0.83) / leg_len
    leg = [("UpperLeg", -2.05, -1.0, 0, k1, True, False), ("LowerLeg", GROUND + 0.31, -2.05, k1, k2, False, False),
           ("Foot", GROUND, GROUND + 0.31, k2, 1, False, True)]
    def shifted(reg):
        return {k: (x, y + LEG_DY, w, h) for k, (x, y, w, h) in reg.items()}
    limb("Right", 1.5, arm, RL)
    limb("Left", -1.5, arm, LL)
    limb("Right", 0.5, leg, shifted(RL))
    limb("Left", -0.5, leg, shifted(LL))
    return P


# ---------------------------------------------------------------------------
# Dau co dien (tru bo goc) + UV chieu mat truoc
# ---------------------------------------------------------------------------
HEAD_RC_TOP = 0.17  # bo goc dinh dau / ham cua dau nguoi (hair_locks.set_head phai khop)
HEAD_RC_BOT = 0.17
# 2 kieu dau nguoi chu game da duyet (2026-12-01); CAST[key]["head"] chon 1 kieu, khong ghi = dung HEAD_RC_TOP/BOT
HEAD_SHAPES = {"square": (0.17, 0.17), "round": (0.38, 0.22)}


def head_mesh(face_uv_fn, back_uv, width=1.2, height=1.2, depth=1.2, rc=0.17, seg=40, center=HEAD_C, squash=1.0,
              rc_top=None, rc_bot=None):
    rx, ry, rz = width / 2, height / 2, depth / 2
    rt = rc if rc_top is None else rc_top
    rb = rc if rc_bot is None else rc_bot
    nb, nt = max(6, round(rb / 0.17 * 6)), max(6, round(rt / 0.17 * 6))
    prof = [(0.0, -ry)]
    for i in range(1, nb + 1):
        t = i / nb * math.pi / 2
        prof.append((1 - rb / rx + rb / rx * math.sin(t), -ry + rb - rb * math.cos(t)))
    for i in range(0, nt + 1):
        t = i / nt * math.pi / 2
        prof.append((1 - rt / rx + rt / rx * math.cos(t), ry - rt + rt * math.sin(t)))
    prof.append((0.0, ry))
    ring = []
    m = Mesh()
    grid = []
    for (r, y) in prof:
        row = []
        for j in range(seg + 1):
            a = j / seg * 2 * math.pi
            x = math.sin(a) * rx * r
            z = -math.cos(a) * rz * r
            row.append((x + center[0], y * squash + center[1], z + center[2]))
        grid.append(row)
    # phap tuyen tu sai phan
    def normal_at(i, j):
        p = grid[i][j]
        q = grid[min(i + 1, len(grid) - 1)][j]
        o = grid[max(i - 1, 0)][j]
        rgt = grid[i][(j + 1) % seg]
        lft = grid[i][(j - 1) % seg]
        n = cross(sub(rgt, lft), sub(q, o))
        if dot(n, sub(p, center)) < 0:
            n = (-n[0], -n[1], -n[2])
        return norm(n)
    for i in range(len(grid) - 1):
        for j in range(seg):
            c4 = [grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1], grid[i][j]]
            fn = norm(cross(sub(c4[1], c4[0]), sub(c4[2], c4[0])))
            mid = tuple(sum(c[k] for c in c4) / 4 for k in range(3))
            if dot(fn, sub(mid, center)) < 0:
                fn = (-fn[0], -fn[1], -fn[2])
            front = fn[2] < -0.3
            uvs = [face_uv_fn(c) if front else back_uv for c in c4]
            nrms = [normal_at(i + 1, j), normal_at(i + 1, (j + 1) % seg), normal_at(i, (j + 1) % seg), normal_at(i, j)]
            idx = [m.vert(c, n, u) for c, n, u in zip(c4, nrms, uvs)]
            a, b, c, d = idx
            if dot(cross(sub(c4[1], c4[0]), sub(c4[2], c4[0])), fn) < 0:
                m.tri(a, c, b)
                m.tri(a, d, c)
            else:
                m.tri(a, b, c)
                m.tri(a, c, d)
    return m


def face_projector(width, height, center):
    def fn(p):
        u = 0.5 - (p[0] - center[0]) / width
        v = (center[1] + height / 2 - p[1]) / height
        return (min(max(u, 0.002), 0.998), min(max(v, 0.002), 0.998) * FACE_H / HEAD_TEX)
    return fn


# ---------------------------------------------------------------------------
# Hinh khoi phu kien (make_meshes.Mesh: chi vi tri)
# ---------------------------------------------------------------------------
def ellipsoid(c, r, seg=14, rings=10, rot=None):
    sm = MM.Mesh()
    grid = []
    for i in range(rings + 1):
        ph = i / rings * math.pi
        row = []
        for j in range(seg):
            th = j / seg * 2 * math.pi
            p = (math.sin(ph) * math.cos(th) * r[0], math.cos(ph) * r[1], math.sin(ph) * math.sin(th) * r[2])
            if rot:
                p = rot(p)
            row.append(sm.add((p[0] + c[0], p[1] + c[1], p[2] + c[2])))
        grid.append(row)
    for i in range(rings):
        for j in range(seg):
            sm.quad(grid[i][j], grid[i][(j + 1) % seg], grid[i + 1][(j + 1) % seg], grid[i + 1][j])
    sm.orient_outward(lambda p: c)
    return sm


def rot_axis(axis, ang):
    ax = norm(axis)
    ca, sa = math.cos(ang), math.sin(ang)

    def f(p):
        d = dot(ax, p)
        cr = cross(ax, p)
        return tuple(p[k] * ca + cr[k] * sa + ax[k] * d * (1 - ca) for k in range(3))
    return f


def compose(*fs):
    def f(p):
        for g in fs:
            p = g(p)
        return p
    return f


def cone(base, tip, r, seg=10, bend=(0, 0, 0)):
    """Chop non cong (tuft toc / tia vuong mien): base -> tip, ban kinh day r, uon theo vector bend."""
    sm = MM.Mesh()
    axis = sub(tip, base)
    L = math.sqrt(dot(axis, axis))
    ax = norm(axis)
    up = (0, 1, 0) if abs(ax[1]) < 0.9 else (1, 0, 0)
    s1 = norm(cross(ax, up))
    s2 = cross(ax, s1)
    rings = []
    n = 5
    centers = []
    for i in range(n):
        t = i / n
        c = tuple(base[k] + axis[k] * t + bend[k] * (t * t) for k in range(3))
        centers.append(c)
        rr = r * (1 - t) ** 0.9
        rings.append([sm.add(tuple(c[k] + (s1[k] * math.cos(a) + s2[k] * math.sin(a)) * rr for k in range(3)))
                      for a in [j / seg * 2 * math.pi for j in range(seg)]])
    tipv = sm.add(tuple(tip[k] + bend[k] for k in range(3)))
    for i in range(n - 1):
        for j in range(seg):
            sm.quad(rings[i][j], rings[i][(j + 1) % seg], rings[i + 1][(j + 1) % seg], rings[i + 1][j])
    for j in range(seg):
        sm.tri(rings[-1][j], rings[-1][(j + 1) % seg], tipv)
    bc = sm.add(base)
    for j in range(seg):
        sm.tri(bc, rings[0][(j + 1) % seg], rings[0][j])
    allc = centers + [tip]

    def center_of(p):
        best, bd = allc[0], 1e9
        for c in allc:
            d = dot(sub(p, c), sub(p, c))
            if d < bd:
                best, bd = c, d
        return best
    sm.orient_outward(center_of)
    return sm


def torus(center, R, r, axis="y", seg=40, ring=10, arc=(0, 2 * math.pi)):
    sm = MM.Mesh()
    grid = []
    for i in range(seg + 1):
        a = arc[0] + (arc[1] - arc[0]) * i / seg
        row = []
        for j in range(ring):
            b = j / ring * 2 * math.pi
            rr = R + r * math.cos(b)
            if axis == "y":
                p = (math.sin(a) * rr, r * math.sin(b), -math.cos(a) * rr)
            else:  # vong dung (mat phang XY)
                p = (math.sin(a) * rr, math.cos(a) * rr, r * math.sin(b))
            row.append(sm.add((p[0] + center[0], p[1] + center[1], p[2] + center[2])))
        grid.append(row)
    closed = abs(arc[1] - arc[0] - 2 * math.pi) < 1e-6
    for i in range(seg if not closed else seg):
        for j in range(ring):
            sm.quad(grid[i][j], grid[i][(j + 1) % ring], grid[i + 1][(j + 1) % ring], grid[i + 1][j])

    def center_of(p):
        if axis == "y":
            a = math.atan2(p[0] - center[0], -(p[2] - center[2]))
            return (center[0] + math.sin(a) * R, center[1], center[2] - math.cos(a) * R)
        a = math.atan2(p[0] - center[0], p[1] - center[1])
        return (center[0] + math.sin(a) * R, center[1] + math.cos(a) * R, center[2])
    sm.orient_outward(center_of)
    return sm


def shell(fn, nu, nv, double=True):
    """Be mat tham so fn(u,v)->p (u,v trong [0,1]); 2 mat."""
    sm = MM.Mesh()
    grid = [[sm.add(fn(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
    for i in range(nu):
        for j in range(nv):
            sm.quad(grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])
    return sm


def hair_cap(top=0.66, crown=0.08, front_y=0.38, side_y=0.06, back_y=-0.08, r=0.64, bumps=0.0, seed=1, hc=HEAD_C):
    """Mu toc om dau co dien; duong chan toc cao o truoc, thap o sau. Toa do HRP."""
    rnd = random.Random(seed)
    noise = [[rnd.uniform(-1, 1) for _ in range(41)] for _ in range(13)]

    def fn(u, v):
        a = u * 2 * math.pi  # 0 = truoc
        hl = (front_y * (0.5 + 0.5 * math.cos(a)) + back_y * (0.5 - 0.5 * math.cos(a))) * (1 - 0.35 * abs(math.sin(a))) \
            + side_y * 0.35 * abs(math.sin(a))
        if v < 0.45:  # vom dinh
            t = v / 0.45
            ph = t * math.pi / 2
            rr = r * math.sin(ph) ** 0.75
            y = 0.6 - 0.15 + (top - 0.45) * math.cos(ph) + 0.15 * math.cos(ph) ** 0.3
        else:
            t = (v - 0.45) / 0.55
            rr = r
            y = 0.45 + (hl - 0.45) * t
        bump = bumps * noise[int(v * 12)][int(u * 40)]
        rr += bump
        return (math.sin(a) * rr + hc[0], y + hc[1] + bump * 0.5, -math.cos(a) * rr + hc[2])
    return shell(fn, 40, 12)


# ---------------------------------------------------------------------------
# Nhan vat
# ---------------------------------------------------------------------------
# Toc kieu moi (tools/art/hair_locks.py): key -> (ham dung kieu toc, mau toc)
# (build_hair_styles.py ghi de de xem truoc). NPC trong game chon toc bang CAST[key]["hair"] (ten kieu da duyet trong
# hair_locks.STYLES) hoac CAST[key]["hair_mesh"] (mon toc dung san, la khuc Hair rieng co texture rieng).
HAIR_V2 = {}
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

CAST = {
    # toc Rookie: Roblox-Bacon-Hair chinh thuc (CC-BY 4.0, ghi cong: assets/hair_refs/CREDITS.md), da chinh do dai
    # (blender_fit_hair.py ... 6E4A33 0.78 1.1 0.14 export=...) -> khuc Hair rieng + texture hair.png
    "rookie": {"id": "001", "name": "Street Rookie", "skin": "#EAB892",
               "hair_mesh": {"json": "assets/hair_refs/_fit/rookie_bacon.json", "tex": "assets/hair_refs/_fit/rookie_bacon_tex.png",
                             "uv_rect": (0.75, 0.5, 1.0, 1.0)}},
    "buck": {"id": "037", "name": "Old Man Buck", "skin": "#D6A076"},
    "duck": {"id": "059", "name": "Dunky Duck", "skin": "#FAFAFA"},
    "airking": {"id": "034", "name": "Air King", "skin": "#6E442A", "hair": "buzz_cut", "head": "round"},
    "void": {"id": "099", "name": "Void Walker", "skin": "#140F1E"},
    "solarius": {"id": "100", "name": "Solarius", "skin": "#F5E6C8"},
}


# NPC dung tu dong tu Catalog (cast_generic.py): key "b<id>". Dot dang dung: Street Ballers 002-018.
GEN_IDS = set(range(2, 51)) | set(range(65, 77)) | {92, 95, 96, 97, 98} | set(range(51, 65))
# dot 1: 002-018; dot 2: 019-050; dot 3: Anime + Legend; dot 4: dau thu 051-064
for _rec in CG.parse_catalog():
    if (_rec["head"] == "Human" or _rec["head"] in CG.ANIMALS) and not _rec["has_look"] and int(_rec["id"]) in GEN_IDS:
        CAST[CG.key_for(_rec)] = CG.cast_entry(_rec)


# te giac "Rumble Rhino" = o 053 trong Catalog (thay Doggy Dribbler 2026-12-02), dung qua key b053


def head_accessories(key, hp):
    """-> list (simple_mesh, hexcolor, double_sided) toa do HRP, gan vao khuc Head. hp: Palette dau."""
    H = HEAD_C
    out = []

    def T_(sm, d=H):
        sm.v = [(x + d[0], y + d[1], z + d[2]) for x, y, z in sm.v]
        return sm
    if "gen" in CAST.get(key, {}):
        for sm, col, dbl in CG.head_acc_generic(CAST[key]["gen"], sys.modules[__name__], MM):
            out.append((T_(sm), col, dbl))
    elif key == "rookie":
        pass  # toc V2 (lon xep lop) dung hair_locks trong build(): HAIR_V2
    elif key == "buck":
        for name, col, dbl in (("buck_hairring", "#D2D2D2", False), ("buck_mustache", "#C8C8C8", False),
                               ("buck_goggles", "#2A2A2E", False), ("buck_lens", "#9ED8F2", True)):
            fn = {"buck_hairring": MM.hair_ring, "buck_mustache": MM.mustache, "buck_goggles": MM.goggles, "buck_lens": MM.lens}[name]
            sm = fn()
            out.append((T_(sm), col, dbl))
    elif key == "duck":
        # dau vit thay cho dau nguoi: xem duck_head(); o day la mo, chom long, kinh, bang do
        beak_up = ellipsoid((0, -0.06, -0.78), (0.36, 0.11, 0.3))
        beak_lo = ellipsoid((0, -0.17, -0.72), (0.3, 0.07, 0.24))
        out += [(T_(beak_up), "#FF9800", False), (T_(beak_lo), "#F57C00", False)]
        for i, (dx, h, lean) in enumerate(((-0.1, 0.32, -0.3), (0.0, 0.42, 0.0), (0.11, 0.3, 0.3))):
            base = (dx, 0.66, 0.05)
            out.append((T_(cone(base, (dx + lean * 0.3, 0.66 + h, 0.12), 0.1, bend=(lean * 0.1, -0.05, 0.12))), "#FFFFFF", False))
        sh = MM.goggles()
        sh.v = [(x * 1.08, (y - 0.07) * 1.0 + 0.11, z * 1.1) for x, y, z in sh.v]
        out.append((T_(sh), "#151515", False))
        ln = MM.lens()
        ln.v = [(x * 1.08, (y - 0.07) * 1.25 + 0.11, z * 1.1) for x, y, z in ln.v]
        out.append((T_(ln), "#1E1E24", True))
        out.append((T_(torus((0, 0.42, 0), 0.69, 0.07, seg=48, ring=8)), "#D32F2F", False))
        for s in (-1, 1):  # 2 duoi bang do sau gay
            out.append((T_(ellipsoid((0.12 * s, 0.25, 0.75), (0.07, 0.24, 0.04), rot=rot_axis((0, 0, 1), 0.5 * s))), "#D32F2F", False))
    elif key == "airking":
        # toc: CAST["airking"]["hair"] (buzz cut da duyet, build())
        out.append((T_(ellipsoid((0.61, -0.02, -0.02), (0.03, 0.04, 0.04))), "#FFD54F", False))  # khuyen tai
    elif key == "void":
        def hood(u, v):
            a = u * 2 * math.pi
            if v < 0.32:  # vom dau tron, hoi nhon ve sau
                ph = v / 0.32 * math.pi / 2
                rr = 0.78 * math.sin(ph)
                y = 0.48 + 0.42 * math.cos(ph)
                back = 0.12 * math.cos(ph) * (0.5 - 0.5 * math.cos(a))
            else:  # than mu rui xuong vai, loe dan
                t = (v - 0.32) / 0.68
                rr = 0.78 + 0.26 * t ** 1.4
                y = 0.48 - 1.25 * t
                back = 0.0
            hem = 0.07 * math.sin(a * 9) * max(v - 0.8, 0) / 0.2
            return (math.sin(a) * rr + H[0], y + hem + H[1], -math.cos(a) * rr + back + H[2])
        sm = MM.Mesh()
        nu, nv = 44, 14
        grid = [[sm.add(hood(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            a = (i + 0.5) / nu * 2 * math.pi
            for j in range(nv):
                v = (j + 0.5) / nv
                if math.cos(a) > 0.74 and 0.3 < v < 0.68:
                    continue  # khoang ho mat
                sm.quad(grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])
        out.append((sm, "#231937", True))
        out.append((T_(torus((0, -0.55, -0.62), 0.13, 0.04, axis="xy", seg=20, ring=6)), "#8E7AB5", False))  # khoa ao
    elif key == "solarius":
        out.append((hair_cap(top=0.7, front_y=0.42, side_y=-0.1, back_y=-0.45, r=0.67, bumps=0.01, seed=5), "#FFFFFA", True))
        for s in (-1, 1):  # 2 bim toc dai xuong nguc
            for k in range(11):
                t = k / 10
                y = -0.15 - 1.25 * t
                x = s * (0.5 - 0.12 * t) + (0.045 if k % 2 else -0.045) * s
                z = -0.25 - 0.32 * min(t * 2.2, 1)
                out.append((ellipsoid((x + H[0], y + H[1], z + H[2]), (0.13, 0.11, 0.11), seg=10, rings=7), "#FFFFFA", False))
            out.append((ellipsoid((s * 0.39 + H[0], -1.45 + H[1], -0.57 + H[2]), (0.1, 0.06, 0.1), seg=10, rings=6), "#E6B43C", False))
        out.append((T_(torus((0, 0.5, 0), 0.66, 0.05, seg=48, ring=8)), "#E6B43C", False))
        for i in range(7):  # tia vuong mien phia truoc
            a = (-0.5 + i / 6) * math.pi * 0.8
            hgt = 0.42 - abs(i - 3) * 0.08
            base = (math.sin(a) * 0.66, 0.52, -math.cos(a) * 0.66)
            out.append((T_(cone(base, (base[0] * 1.08, 0.52 + hgt, base[2] * 1.08), 0.07, seg=8)), "#E6B43C", False))
        out.append((T_(ellipsoid((0, 0.72, -0.66), (0.07, 0.07, 0.04))), "#FF7043", False))  # hong ngoc
    return out


def torso_accessories(key):
    """-> list (simple_mesh, hexcolor, double, part) toa do HRP, gan vao khuc than (UpperTorso / LowerTorso)."""
    if "gen" in CAST.get(key, {}):
        return CG.torso_acc_generic(CAST[key]["gen"], sys.modules[__name__], MM)
    out = []
    if key == "airking" and False:  # canh: chu game bo (2026-12-02)
        for s in (-1, 1):  # canh: 3 lop long vu xoe len - ra - sau
            root = (0.3 * s, 0.55, 0.56)
            # lop ngoai cung (nhin tu sau) la long ngan trang; long dai xanh ngoc nam sat lung
            rows = [(1.55, 0.14, 7, "#00BFA5", 0.0, 0), (1.15, 0.15, 6, "#E0F7F4", 0.06, 6), (0.75, 0.16, 6, "#FFFFFF", 0.12, 12)]
            for L, w, n, col, back, off in rows:
                for i in range(n):
                    a = math.radians(2 + off + i * ((68 - off) / max(n - 1, 1)))
                    d = (s * math.cos(a), math.sin(a), 0.22)
                    d = norm(d)
                    c = (root[0] + d[0] * L * 0.55, root[1] + d[1] * L * 0.55, root[2] + d[2] * L * 0.55 + back)
                    # ellipsoid dai theo huong d
                    def rot(p, d=d):
                        # xoay truc Y (0,1,0) -> d
                        ax = cross((0, 1, 0), d)
                        if dot(ax, ax) < 1e-9:
                            return p
                        ang = math.acos(max(-1, min(1, dot((0, 1, 0), d))))
                        return rot_axis(ax, ang)(p)
                    out.append((ellipsoid(c, (w, L * 0.5, 0.035), seg=10, rings=8, rot=rot), col, False, "UpperTorso"))
    elif key == "void":
        def cape(u, v):
            # u: ngang (trai->phai), v: doc (vai -> duoi)
            x = (-1.05 - 0.35 * v) + u * (2.1 + 0.7 * v)
            y = 0.95 - 2.55 * v
            z = 0.53 + 0.32 * v + 0.12 * math.sin(u * math.pi) * v
            rag = 0.0
            if v > 0.85:
                rag = 0.12 * math.sin(u * 37) * (v - 0.85) / 0.15
            return (x, y + rag, z)
        out.append((shell(cape, 24, 14), "#2A1E40", True, "UpperTorso"))
        for s in (-1, 1):
            out.append((ellipsoid((0.8 * s, 0.95, 0.0), (0.42, 0.14, 0.55)), "#231937", False, "UpperTorso"))  # vai ao
    elif key == "solarius":
        # vong hao quang lon sau lung + tia + 4 sao
        hc = (0, 1.75, 0.95)
        out.append((torus(hc, 1.15, 0.06, axis="xy", seg=64, ring=8), "#E6B43C", False, "UpperTorso"))
        for i in range(16):
            a = i / 16 * 2 * math.pi
            L = 0.3 if i % 2 else 0.18
            base = (hc[0] + math.sin(a) * 1.2, hc[1] + math.cos(a) * 1.2, hc[2])
            tip = (hc[0] + math.sin(a) * (1.2 + L), hc[1] + math.cos(a) * (1.2 + L), hc[2])
            out.append((cone(base, tip, 0.06, seg=6), "#E6B43C", False, "UpperTorso"))
        for i in range(4):
            a = i / 4 * 2 * math.pi + math.pi / 4
            c = (hc[0] + math.sin(a) * 1.15, hc[1] + math.cos(a) * 1.15, hc[2] - 0.05)
            out.append((ellipsoid(c, (0.12, 0.12, 0.05), seg=4, rings=2), "#FFF3C4", False, "UpperTorso"))
        # vat ao truoc / sau (tren LowerTorso)
        for zs in (-1, 1):
            def panel(u, v, zs=zs):
                x = (-0.55 - 0.1 * v) + u * (1.1 + 0.2 * v)
                return (x, -0.62 - 1.75 * v, zs * (0.53 + 0.05 * v))
            out.append((shell(panel, 6, 8), "#FAF6EB", True, "LowerTorso"))
            for s in (-1, 1):
                def trim(u, v, s=s, zs=zs):
                    x = s * (0.55 + 0.1 * v) - s * 0.07 * u
                    return (x, -0.62 - 1.75 * v, zs * (0.535 + 0.05 * v))
                out.append((shell(trim, 1, 8), "#E6B43C", True, "LowerTorso"))
            def hemf(u, v, zs=zs):
                return (-0.65 + 1.3 * u, -2.3 - 0.07 * v, zs * 0.585)
            out.append((shell(hemf, 4, 1), "#E6B43C", True, "LowerTorso"))
    return out


def duck_head(face_fn, back_uv):
    # dau vit: tru bo goc rong / cao hon dau nguoi
    return head_mesh(face_fn, back_uv, width=1.3, height=1.32, depth=1.24, rc=0.3, center=(HEAD_C[0], HEAD_C[1] + 0.06, HEAD_C[2]))


# ---------------------------------------------------------------------------
# Xuat
# ---------------------------------------------------------------------------
def write_mesh_v2(m, path):
    with open(path, "wb") as f:
        f.write(b"version 2.00\n")
        f.write(struct.pack("<HBBII", 12, 40, 12, len(m.p), len(m.f)))
        for (x, y, z), (nx, ny, nz), (u, v) in zip(m.p, m.n, m.uv):
            f.write(struct.pack("<fff fff fff BBBB", x, y, z, nx, ny, nz, u, v, 0.0, 255, 255, 255, 255))
        for a, b, c in m.f:
            f.write(struct.pack("<III", a, b, c))


def write_obj(m, path, mtl_name, tex_file):
    base = os.path.splitext(path)[0]
    with open(base + ".mtl", "w") as f:
        f.write("newmtl %s\nKd 1 1 1\nmap_Kd %s\n" % (mtl_name, tex_file))
    with open(path, "w") as f:
        f.write("mtllib %s\n" % os.path.basename(base + ".mtl"))
        for x, y, z in m.p:
            f.write("v %.5f %.5f %.5f\n" % (x, y, z))
        for u, v in m.uv:
            f.write("vt %.5f %.5f\n" % (u, 1 - v))
        for x, y, z in m.n:
            f.write("vn %.5f %.5f %.5f\n" % (x, y, z))
        f.write("usemtl %s\n" % mtl_name)
        for a, b, c in m.f:
            f.write("f %d/%d/%d %d/%d/%d %d/%d/%d\n" % (a + 1, a + 1, a + 1, b + 1, b + 1, b + 1, c + 1, c + 1, c + 1))


def build(key):
    info = CAST[key]
    d = os.path.join(OUT, key)
    os.makedirs(os.path.join(d, "obj"), exist_ok=True)
    skin = info["skin"]
    # --- atlas than ---
    atlas = Image.new("RGBA", (ATLAS, ATLAS), T.hexc(skin))
    shirt, pants = CG.clothing_generic(info["gen"]) if "gen" in info else CT.clothing(key)
    shirt, pants = shirt.convert("RGBA"), pants.convert("RGBA")

    def layer(*imgs):
        base = Image.new("RGBA", (T.W, T.H), T.hexc(skin))
        for im in imgs:
            base.alpha_composite(im)
        return base
    full, arms, legs = layer(pants, shirt), layer(shirt), layer(pants)
    torso_box = (165, 8, 555, 268)
    limb_box = (19, 289, 570, 549)
    atlas.paste(full.crop(torso_box), torso_box[:2])  # than: ao de len quan (nhu classic)
    atlas.paste(arms.crop(limb_box), limb_box[:2])  # tay: chi ao
    atlas.paste(legs.crop(limb_box), (limb_box[0], limb_box[1] + LEG_DY))  # chan: chi quan
    bp = Palette((640, 0), 48, 8, ATLAS)
    skin_uv = bp.uv(skin)
    parts = body_parts(skin_uv)
    if info.get("animal") in ("Rhino", "Duck"):  # tay tu dung bang khoi (torso_animal): bo tay R15 mac dinh
        for sd in ("Left", "Right"):
            for k_ in ("UpperArm", "LowerArm", "Hand"):
                parts[sd + k_] = Mesh()
    if info.get("animal") == "Rhino":
        # than chu V (GPT): nguc rong + day, eo hep; giu nguyen texture ao dau
        ut = parts["UpperTorso"]
        ut.p = [(x * (0.95 + 0.22 * min(max((y + 0.6) / 1.6, 0), 1)), y, z * 1.28) for x, y, z in ut.p]
        lt = parts["LowerTorso"]
        lt.p = [(x * 0.92, y, z * 1.12) for x, y, z in lt.p]
        for sd, sg in (("Left", -1), ("Right", 1)):  # 2 ong quan / chan tach nhau
            for k_ in ("UpperLeg", "LowerLeg", "Foot"):
                pm = parts[sd + k_]
                pm.p = [(sg * 0.55 + (x - sg * 0.5) * 0.9, y, z) for x, y, z in pm.p]
    if info.get("animal") == "Duck":  # than mum mim (bung tron to), 2 chan tach
        ut = parts["UpperTorso"]
        ut.p = [(x * 1.02, y, z * 1.04) for x, y, z in ut.p]  # GPT: bung thu vao trong ao (khong 2 tang than)
        lt = parts["LowerTorso"]
        lt.p = [(x * 0.98, y, z * 1.0) for x, y, z in lt.p]
        for sd, sg in (("Left", -1), ("Right", 1)):  # chan thon lai (ong quan khoi rieng boc ngoai)
            for k_ in ("UpperLeg", "LowerLeg"):
                pm = parts[sd + k_]
                pm.p = [(sg * 0.5 + (x - sg * 0.5) * 0.8, y, z * 0.85) for x, y, z in pm.p]
    if info.get("animal") == "Gorilla":  # ca than khi dot (giu khung R15, thay hinh tung khuc)
        parts.update(CG.gorilla_body(sys.modules[__name__], bp, info["gen"]))
    for sm, col, dbl, part in torso_accessories(key):
        parts[part].extend(from_simple(sm, bp.uv(col), dbl))
    if info.get("animal") == "Duck":  # chan dang chu V (GPT): dui 12, ong chan 6 do ra ngoai; ban chan phang, mui hoi xoe
        def rz(p_, piv, deg):
            t = math.radians(deg)
            x, y = p_[0] - piv[0], p_[1] - piv[1]
            return (piv[0] + x * math.cos(t) - y * math.sin(t), piv[1] + x * math.sin(t) + y * math.cos(t), p_[2])
        for sd, sg in (("Left", -1), ("Right", 1)):
            hip = (sg * 0.5, -1.0)
            knee = rz((sg * 0.5, -2.05, 0), hip, sg * 10)  # GPT: dui 10 do, ong chan gan thang (3 do)
            ank0 = (sg * 0.5, -2.85, 0)
            ank = rz(rz(ank0, hip, sg * 10), knee, -sg * 7)
            parts[sd + "UpperLeg"].p = [rz(q, hip, sg * 10) for q in parts[sd + "UpperLeg"].p]
            parts[sd + "LowerLeg"].p = [rz(rz(q, hip, sg * 10), knee, -sg * 7) for q in parts[sd + "LowerLeg"].p]
            dx = ank[0] - ank0[0]
            parts[sd + "Foot"].p = [(x + dx, y, z) for x, y, z in parts[sd + "Foot"].p]
    bp.paint(atlas)
    atlas.convert("RGB").save(os.path.join(d, "body_atlas.png"))
    # --- dau ---
    if info.get("animal") in CG.BLOCK_HEADS:  # dau khoi nhieu mau: palette rieng phu ca texture dau (khong dung mat ve)
        hp = Palette((0, 0), 32, 16, HEAD_TEX)
    else:
        hp = Palette((0, FACE_H), 64, 8, HEAD_TEX)
    head_skin = hp.uv(skin)
    isduck = key == "duck" or info.get("animal") == "Duck"
    face_w = 1.3 if isduck else 1.2
    face_h = 1.32 if isduck else 1.2
    fc = (HEAD_C[0], HEAD_C[1] + (0.06 if isduck else 0), HEAD_C[2])
    proj = face_projector(face_w, face_h, fc)
    rc_top, rc_bot = HEAD_SHAPES[info["head"]] if "head" in info else (HEAD_RC_TOP, HEAD_RC_BOT)
    HL.set_head(rc_top, rc_bot)  # toc bam dung hinh dau nay
    if info.get("animal") in CG.BLOCK_HEADS:
        head = CG.block_head(sys.modules[__name__], hp, HEAD_C, info["gen"])
    elif info.get("animal") in CG.CUSTOM_HEADS:  # dau dong vat dung rieng (khong dung tru dau nguoi)
        off = CG.GORILLA_HEAD_OFF if info["animal"] == "Gorilla" else (0.0, 0.0, 0.0)
        hc_ = (HEAD_C[0] + off[0], HEAD_C[1] + off[1], HEAD_C[2] + off[2])
        if info["animal"] == "Gorilla":  # khi dot khoi hop co num (kieu Roblox classic)
            head = CG.gorilla_block_head(sys.modules[__name__], hp, hc_)
        else:
            head = CG.custom_head(CG.CUSTOM_HEADS[info["animal"]], sys.modules[__name__], face_projector(1.2, 1.2, hc_), head_skin, hc_)
    else:
        head = duck_head(proj, head_skin) if isduck else head_mesh(proj, head_skin, rc_top=rc_top, rc_bot=rc_bot)
    for sm, col, dbl in head_accessories(key, hp):
        head.extend(from_simple(sm, hp.uv(col), dbl))
    entry = HAIR_V2.get(key) or (HL.style_entry(info["hair"], skin, info.get("hair_color")) if "hair" in info else None)
    if entry:  # toc gop vao mesh dau + o texture rieng trong dai palette
        style, col = entry[0], entry[1]
        if len(entry) > 2 and entry[2]:  # kieu moi: texture rieng (vd. fade da), 1 o palette
            uvf = hp.reserve(lambda img, rect, c=col, pt=entry[2]: pt(img, rect, c), ncells=1, along_x=False)
        else:
            uvf = hp.reserve(lambda img, rect, c=col: HL.paint_strands(img, rect, c), ncells=4, along_x=True)
        if len(entry) > 3 and entry[3]:  # kieu can them texture thu 2 (van soi cho cac manh), 4 o palette
            uvf2 = hp.reserve(lambda img, rect, c=col, pt=entry[3]: pt(img, rect, c), ncells=4, along_x=True)
            hm = style(uvf, uvf2)
        else:
            hm = style(uvf)
        hair = Mesh()
        hair.p, hair.n, hair.uv, hair.f = hm.p, hm.n, hm.uv, hm.f
        head.extend(hair)
    parts["Head"] = head
    hair_part = None
    if "hair_mesh" in info:  # mon toc dung san: khuc rieng, texture rieng (khong chen vao texture dau)
        hmc = info["hair_mesh"]
        u0, v0, u1, v1 = hmc["uv_rect"]
        src = json.load(open(os.path.join(ROOT, hmc["json"])))
        hair_part = Mesh()
        for tri in src["tris"]:
            ids = [hair_part.vert(tuple(p), norm(tuple(n)), ((uv[0] - u0) / (u1 - u0), (v1 - uv[1]) / (v1 - v0))) for p, n, uv in tri]
            hair_part.tri(*ids)
    if "gen" in info:
        faces = {}

        def _save(c, name):
            faces[name] = c.img.resize((512, 512), Image.LANCZOS)
        CG.faces_generic(_save, T.hexc(skin), info["gen"])
    else:
        faces = CT.draw_faces(key, T.hexc(skin))
    for expr, img in faces.items():
        tex = Image.new("RGBA", (HEAD_TEX, HEAD_TEX), T.hexc(skin))
        # phong mat 1.12 lan quanh tam roi ep vao vung FACE_H
        crop = img.crop((28, 28, 484, 484)).resize((HEAD_TEX, FACE_H), Image.LANCZOS)
        tex.alpha_composite(crop, (0, 0))
        hp.paint(tex)
        tex.convert("RGB").save(os.path.join(d, "head_%s.png" % expr))
    # --- xuat ---
    stats = {}
    for name, m in parts.items():
        c = PART_CENTER[name]
        write_mesh_v2(m.translated((-c[0], -c[1], -c[2])), os.path.join(d, name + ".mesh"))
        tex_file = "../head_default.png" if name == "Head" else "../body_atlas.png"
        write_obj(m, os.path.join(d, "obj", name + ".obj"), key + ("_head" if name == "Head" else "_body"), tex_file)
        stats[name] = len(m.f)
    if hair_part is not None:
        c = PART_CENTER["Head"]  # gan cung tam voi khuc Head (Weld khong lech)
        write_mesh_v2(hair_part.translated((-c[0], -c[1], -c[2])), os.path.join(d, "Hair.mesh"))
        write_obj(hair_part, os.path.join(d, "obj", "Hair.obj"), key + "_hair", "../hair.png")
        hmc = info["hair_mesh"]
        if "color" in hmc:  # toc mau phang (khoi tao bang mat cat), vd. toc anime
            Image.new("RGB", (16, 16), T.hexc(hmc["color"])[:3]).save(os.path.join(d, "hair.png"))
        else:
            img = Image.open(os.path.join(ROOT, hmc["tex"])).convert("RGB")
            if "tint" in hmc:  # doi mau: giu sang-toi cua texture goc, nhan voi mau toc (chuan hoa theo do sang trung binh)
                tc = T.hexc(hmc["tint"])
                lum = img.convert("L")
                mean = max(1.0, sum(i * n for i, n in enumerate(lum.histogram())) / (img.size[0] * img.size[1]))
                lum = lum.point(lambda x: min(255, int(x / mean * 128)))
                img = Image.merge("RGB", [lum.point(lambda x, c=c: min(255, int(x / 128 * c))) for c in tc[:3]])
            img.save(os.path.join(d, "hair.png"))
        stats["Hair"] = len(hair_part.f)
    else:
        for f_ in ("Hair.mesh", "hair.png", os.path.join("obj", "Hair.obj"), os.path.join("obj", "Hair.mtl")):
            if os.path.exists(os.path.join(d, f_)):
                os.remove(os.path.join(d, f_))
    with open(os.path.join(d, "info.json"), "w") as f:
        json.dump({"key": key, "id": info["id"], "name": info["name"], "skin": skin, "tris": stats,
                   "total_tris": sum(stats.values())}, f, indent=1)
    print("%-9s tris %5d  head %5d  upper %5d" % (key, sum(stats.values()), stats["Head"], stats["UpperTorso"]))


if __name__ == "__main__":
    keys = sys.argv[1:] or list(CAST.keys())
    for k in keys:
        build(k)
    for f in ("_tmp_shirt.png", "_tmp_pants.png"):
        p = os.path.join(T.OUT, f)
        if os.path.exists(p):
            os.remove(p)
