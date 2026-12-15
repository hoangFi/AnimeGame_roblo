"""
Plot kit phase 1 (Blender 5, chay nen): nha khoi dau, san, ro tang 1, cay to.
Phong cach: khoi chunky vat canh (Bevel), mau phang tu 1 bang mau 256x256 dung chung (spec GPT, docs/reference/plot_redesign).

Chay:  D:\\blender.exe -b --python tools/art/plotkit_blender.py
Ra (assets/plotkit/):
  palette.png                     bang mau 8x8 o, moi o 32px (cho mesh "Plain")
  <Piece>__<Variant>__<tint>.mesh moi mon TACH THEO VAT LIEU: 1 mesh = 1 MaterialVariant Stud_<Variant>, Color = tint
  <Piece>__Plain.mesh             phan khong hoa tiet (vien, kinh, kim loai, hoa) - UV bang mau
                                  (Roblox mesh v2, toa do Roblox, dinh tinh tu tam nhom; tam ghi trong manifest)
  <Piece>.fbx                     de Import 3D: cac object cung ten nhu tren, dat dung vi tri trong mon
  src/ReplicatedStorage/Shared/Config/PlotKitManifest.lua   danh sach nhom (ten, variant, tint, tam, kich thuoc)
  plotkit.blend               file Blender de chinh tay
  _preview/*.png              anh render kiem tra
Toa do trong file nay viet theo Roblox (x phai, y len, z sau); ham R() doi sang Blender.
"""

import math
import os
import struct

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "plotkit")
PREV = os.path.join(OUT, "_preview")
os.makedirs(PREV, exist_ok=True)

# ---------------------------------------------------------------------------
# Bang mau (spec GPT + vai mau phu)
# ---------------------------------------------------------------------------
PALETTE = [
    "586A88", "505F7B", "E6A34E", "FFF1DB",  # san
    "79A9BE", "91B9A0", "DCC29D", "EEE2D0", "394B70", "FFF0D8", "BC9059", "795034",  # nha
    "91CA43", "75C72D", "93DD4A", "5DA526", "B77B45", "8F6040", "9395A6", "B9BEC7",  # cay co / dat
    "333D50", "F99A26", "DA5042", "FFD575", "F487B0", "F9D84C", "FFF5E7", "A68ACF",  # diem nhan
    "6A97AB", "36425E", "B9634F", "C9BBAE", "2A3346", "FFFFFF", "8C6A4E", "E8DCC8",  # phu: siding toi, mai toi, gach...
]
CELL, GRID, SIZE = 32, 8, 256


def swatch_uv(hexcol):
    i = PALETTE.index(hexcol)
    u = ((i % GRID) * CELL + CELL / 2) / SIZE
    v = ((i // GRID) * CELL + CELL / 2) / SIZE  # goc tren-trai (Roblox mesh)
    return u, v


def write_palette():
    img = bpy.data.images.new("palette", SIZE, SIZE, alpha=False)
    px = [0.0] * (SIZE * SIZE * 4)
    for i, h in enumerate(PALETTE):
        r, g, b = (int(h[k:k + 2], 16) / 255 for k in (0, 2, 4))
        cx, cy = (i % GRID) * CELL, (i // GRID) * CELL
        for y in range(cy, cy + CELL):
            row = SIZE - 1 - y  # anh Blender: goc duoi-trai
            for x in range(cx, cx + CELL):
                o = (row * SIZE + x) * 4
                px[o:o + 4] = [r, g, b, 1.0]
    img.pixels = px
    img.filepath_raw = os.path.join(OUT, "palette.png")
    img.file_format = "PNG"
    img.save()
    return img


# ---------------------------------------------------------------------------
# Dung hinh
# ---------------------------------------------------------------------------
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
MATS = {}


def mat(hexcol):
    if hexcol in MATS:
        return MATS[hexcol]
    m = bpy.data.materials.new("C_" + hexcol)
    m.use_nodes = True
    r, g, b = (int(hexcol[k:k + 2], 16) / 255 for k in (0, 2, 4))
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (r ** 2.2, g ** 2.2, b ** 2.2, 1)
    bsdf.inputs["Roughness"].default_value = 0.85
    MATS[hexcol] = m
    return m


def R(p):
    """Roblox (x, y, z) -> Blender (x, -z, y)"""
    return Vector((p[0], -p[2], p[1]))


class Piece:
    def __init__(self, name):
        self.name = name
        self.coll = bpy.data.collections.new("KIT_" + name)
        scene.collection.children.link(self.coll)
        self.objs = []

    def _add(self, obj, color, bevel, seg):
        obj.data.materials.append(mat(color))
        if bevel > 0:
            b = obj.modifiers.new("Bevel", "BEVEL")
            b.width = bevel
            b.segments = seg
            b.limit_method = "ANGLE"
            b.angle_limit = math.radians(35)
            b.miter_outer = "MITER_ARC"
        for c in obj.users_collection:
            c.objects.unlink(obj)
        self.coll.objects.link(obj)
        self.objs.append(obj)
        return obj

    def box(self, center, size, color, bevel=0.0, seg=1, rot=(0, 0, 0)):
        """center/size theo Roblox (size = rong x, cao y, sau z); rot = (rx, ry, 0) do theo truc Roblox."""
        bpy.ops.mesh.primitive_cube_add(size=1, location=R(center))
        o = bpy.context.object
        o.scale = (size[0], size[2], size[1])
        o.rotation_euler = (rot[0], 0.0, rot[1])
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return self._add(o, color, bevel, seg)

    def mesh(self, verts_r, faces, color, bevel=0.0, seg=1):
        """Da giac tu do (toa do Roblox)."""
        me = bpy.data.meshes.new(self.name + "_m")
        me.from_pydata([R(v) for v in verts_r], [], faces)
        me.update()
        o = bpy.data.objects.new(self.name + "_p", me)
        scene.collection.objects.link(o)
        return self._add(o, color, bevel, seg)

    def prism(self, pts_xy, z0, z1, color, bevel=0.0, axis="z"):
        """Lang tru: da giac pts (x,y) dun theo truc z tu z0 den z1 (dung cho tuong hoi tam giac)."""
        n = len(pts_xy)
        if axis == "z":
            vs = [(x, y, z0) for x, y in pts_xy] + [(x, y, z1) for x, y in pts_xy]
        else:  # dun theo x: pts la (z, y)
            vs = [(z0, y, z) for z, y in pts_xy] + [(z1, y, z) for z, y in pts_xy]
        faces = [list(range(n))[::-1], list(range(n, 2 * n))]
        for i in range(n):
            j = (i + 1) % n
            faces.append([i, j, n + j, n + i])
        o = self.mesh(vs, faces, color, bevel)
        # dam bao phap tuyen huong ra ngoai
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(o.data)
        bm.free()
        return o

    def torus(self, center, R_, r, color, seg=24, ring=6, vertical=False):
        bpy.ops.mesh.primitive_torus_add(major_radius=R_, minor_radius=r, major_segments=seg, minor_segments=ring, location=R(center))
        o = bpy.context.object
        if vertical:
            o.rotation_euler = (math.pi / 2, 0, 0)
            bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
        return self._add(o, color, 0, 1)

    def segment(self, p0, p1, y, width, height, color):
        """Vach son / thanh ngang tu p0 -> p1 tren mat phang XZ (Roblox)."""
        dx, dz = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dz)
        ry = math.atan2(-dz, dx)
        c = ((p0[0] + p1[0]) / 2, y + height / 2, (p0[1] + p1[1]) / 2)
        return self.box(c, (L + width * 0.5, height, width), color, rot=(0, ry))

    def arc(self, cx, cz, radius, a0, a1, n, y, width, height, color):
        """Cung tron: goc a do tu truc -Z (0 = ve phia truoc), chieu duong ve +X."""
        pts = []
        for i in range(n + 1):
            a = a0 + (a1 - a0) * i / n
            pts.append((cx + math.sin(a) * radius, cz - math.cos(a) * radius))
        for i in range(n):
            self.segment(pts[i], pts[i + 1], y, width, height, color)


# ---------------------------------------------------------------------------
# NHA KHOI DAU (goc = day-giua, mat truoc huong -Z)
# ---------------------------------------------------------------------------
def build_house():
    P = Piece("House_Starter")
    SID, SID_D, TRIM, ROOF, ROOF_D = "79A9BE", "6A97AB", "FFF0D8", "394B70", "36425E"
    WOOD, WOOD_D, STONE = "BC9059", "795034", "9395A6"
    P.box((0, 0.5, 0), (38, 1, 26), STONE, 0.18)  # mong
    P.box((0, 6.5, 0), (36, 11, 24), SID, 0.35)  # tuong
    for y in (2.6, 4.6, 6.6, 8.6, 10.6):  # van op ngang (mat truoc + 2 ben)
        P.box((0, y, -12.08), (34, 0.22, 0.2), SID_D)
        for s in (-1, 1):
            P.box((s * 18.08, y, 0), (0.2, 0.22, 22), SID_D)
    for sx in (-1, 1):  # nep goc
        for sz in (-1, 1):
            P.box((sx * 17.8, 6.5, sz * 11.8), (1.1, 11, 1.1), TRIM, 0.12)
    P.box((0, 12.2, 0), (37.2, 0.8, 25.2), TRIM, 0.12)  # dai tren tuong
    # cua chinh
    P.box((0, 4.9, -12.15), (5.4, 8.0, 0.6), TRIM, 0.12)
    P.box((0, 4.6, -12.4), (4.2, 7.0, 0.4), WOOD_D, 0.08)
    for y in (2.6, 6.6):
        P.box((0, y, -12.62), (3.2, 2.2, 0.15), "8C6A4E", 0.05)
    P.box((1.4, 4.6, -12.7), (0.45, 0.45, 0.3), "F9D84C", 0.08)
    # 2 cua so (phai bi dong van -> nha "ngheo nhung de thuong")
    for sx in (-1, 1):
        x = sx * 10
        P.box((x, 7.0, -12.2), (7.0, 6.0, 0.7), TRIM, 0.15)
        P.box((x, 7.0, -12.5), (5.6, 4.6, 0.2), "FFD575" if sx < 0 else "2A3346")
        P.box((x, 7.0, -12.62), (0.35, 4.6, 0.12), TRIM)
        P.box((x, 7.0, -12.62), (5.6, 0.35, 0.12), TRIM)
        P.box((x, 3.6, -12.4), (7.6, 0.6, 1.0), TRIM, 0.1)  # bau cua so
    for ang in (0.5, -0.45):  # van dong cheo cua so phai
        P.box((10, 7.0, -12.85), (6.4, 0.9, 0.3), WOOD, 0.08, rot=(0, 0)).rotation_euler = (0, -ang, 0)
    # hop hoa duoi cua so trai
    P.box((-10, 2.9, -13.1), (6.4, 1.3, 1.4), WOOD, 0.12)
    for i, col in enumerate(("F487B0", "F9D84C", "FFF5E7", "F487B0", "A68ACF")):
        P.box((-12.4 + i * 1.2, 3.85, -13.1), (0.9, 0.8, 0.9), col, 0.2, 2)
        P.box((-11.8 + i * 1.2, 3.6, -13.0), (0.8, 0.6, 0.8), "75C72D", 0.2, 2)
    # mai doc: nep doc theo truc X, 2 mat mai day
    H0, PEAK, HALF, OVER = 12.6, 21.0, 12.0, 2.2
    rise, run = PEAK - H0, HALF + OVER
    L = math.hypot(rise, run) + 0.6
    ang = math.atan2(rise, HALF)
    for s in (-1, 1):  # s=-1 mat truoc
        zc = s * run / 2
        yc = H0 + rise / 2 - (OVER / HALF) * rise / 2 + 0.5
        P.box((0, yc, zc), (40.5, 1.1, L), ROOF, 0.3, 2, rot=(s * ang, 0))
        slope = rise / HALF
        for k in range(1, 5):  # 4 hang ngoi nam tren mat mai
            t = k / 5
            dz = run * (1 - t)
            y = PEAK - slope * dz + 0.5 + 0.55 / math.cos(ang)
            P.box((0, y, s * dz), (40.6, 0.35, 0.9), ROOF_D, 0.1, rot=(s * ang, 0))
        P.box((0, H0 - 0.9, s * (HALF + OVER - 0.2)), (40.8, 0.8, 0.8), TRIM, 0.15)  # dai diem mai
    P.box((0, PEAK + 0.55, 0), (40.8, 0.9, 1.2), ROOF_D, 0.25)  # nep noc
    for sx in (-1, 1):  # tuong hoi tam giac 2 ben
        P.prism([(-HALF, H0), (HALF, H0), (0, PEAK - 0.4)], sx * 17.9, sx * 18.3, SID, axis="x")
    # ong khoi gach
    P.box((11, 18.5, 5), (3.2, 9, 3.2), "B9634F", 0.2)
    P.box((11, 23.2, 5), (3.9, 0.7, 3.9), TRIM, 0.15)
    # hien nha
    P.box((0, 0.75, -16.2), (30, 1.5, 8.4), WOOD, 0.18)
    for k in range(7):
        P.box((0, 1.52, -12.8 - k * 1.15), (29.6, 0.06, 0.12), WOOD_D)
    for x in (-14, -5, 5, 14):
        P.box((x, 5.75, -19.6), (1.25, 8.5, 1.25), TRIM, 0.15)
    P.box((0, 10.3, -19.6), (31, 0.9, 1.0), TRIM, 0.15)  # dam hien
    P.box((0, 10.9, -16.3), (32, 0.7, 9.4), ROOF, 0.2, rot=(-0.14, 0))  # mai hien
    for x0, x1 in ((-14, -5), (5, 14)):  # lan can
        for y in (2.6, 4.4):
            P.box(((x0 + x1) / 2, y, -19.6), (x1 - x0, 0.4, 0.45), TRIM, 0.08)
        for k in range(1, 7):
            P.box((x0 + k * (x1 - x0) / 7, 3.2, -19.6), (0.35, 2.4, 0.35), TRIM, 0.05)
    for k, (z, h) in enumerate(((-21.4, 1.0), (-22.6, 0.5))):  # bac them (2 bac + mat hien)
        P.box((0, h / 2, z), (9, h, 1.3), "B9BEC7", 0.1)
    # chau cay + thung go canh hien (ke chuyen)
    P.box((-12.5, 2.2, -21.6), (1.8, 1.4, 1.8), "B77B45", 0.15)
    P.box((-12.5, 3.3, -21.6), (1.6, 1.4, 1.6), "75C72D", 0.35, 2)
    return P


# ---------------------------------------------------------------------------
# SAN (goc = tam san). Ro nam o z=+27 (phia sau, sat nha), mat truoc huong hub (-Z)
# ---------------------------------------------------------------------------
def build_court():
    P = Piece("Court")
    P.box((0, 0.1, 0), (96, 0.2, 72), "B9BEC7", 0.08)  # vien lat gach
    for i in range(-5, 6):  # vach ron gach
        P.box((i * 8.6, 0.21, -35.0), (0.18, 0.02, 2.0), "C9BBAE")
        P.box((i * 8.6, 0.21, 35.0), (0.18, 0.02, 2.0), "C9BBAE")
    P.box((0, 0.18, 0), (92, 0.36, 68), "505F7B", 0.1)  # mep
    P.box((0, 0.24, 0), (88, 0.48, 64), "586A88", 0.06)  # mat san
    Y, W, H = 0.48, 0.42, 0.04
    LINE = "FFF1DB"
    HOOP_Z = 27.0
    P.box((0, Y + 0.01, HOOP_Z - 11), (20, 0.02, 22), "E6A34E")  # vung key cam
    # vien san
    for a, b in (((-42.5, -30.5), (42.5, -30.5)), ((-42.5, 30.5), (42.5, 30.5)), ((-42.5, -30.5), (-42.5, 30.5)),
                 ((42.5, -30.5), (42.5, 30.5))):
        P.segment(a, b, Y, W, H, LINE)
    # vien key + vach nem phat
    for a, b in (((-10, 32 - 1.5), (-10, 10)), ((10, 32 - 1.5), (10, 10)), ((-10, 10), (10, 10))):
        P.segment(a, b, Y, W, H, LINE)
    P.arc(0, 10, 6, -math.pi / 2, math.pi / 2, 16, Y, W, H, LINE)  # nua vong tron nem phat (ve phia truoc)
    # vach 3 diem: cung ban kinh 23.75 quanh ro + 2 doan thang toi duong bien sau
    R3, ang = 23.75, math.radians(62)
    P.arc(0, HOOP_Z, R3, -ang, ang, 32, Y, W, H, LINE)
    ex, ez = math.sin(ang) * R3, HOOP_Z - math.cos(ang) * R3
    P.segment((-ex, ez), (-ex, 30.5), Y, W, H, LINE)
    P.segment((ex, ez), (ex, 30.5), Y, W, H, LINE)
    P.arc(0, -30.5, 6, math.pi / 2, 3 * math.pi / 2, 16, Y, W, H, LINE)  # nua vong tron giua san (phia sau duong bien truoc)
    return P


# ---------------------------------------------------------------------------
# RO TANG 1 (goc = chan cot; bang ro + vanh huong -Z)
# ---------------------------------------------------------------------------
def build_hoop():
    P = Piece("Hoop_T1")
    MET, PAD, WHITE, RED = "333D50", "505F7B", "FFF1DB", "DA5042"
    P.box((0, 0.5, 0.3), (3.0, 1.0, 3.4), PAD, 0.2)  # de
    P.box((0, 5.5, 0), (1.3, 11, 1.3), MET, 0.12)  # cot
    P.box((0, 3.4, 0), (2.2, 6.4, 2.6), PAD, 0.35, 2)  # dem bao ve
    P.box((0, 11.2, -1.8), (1.0, 1.0, 4.4), MET, 0.12)  # tay vuon
    P.box((0, 10.0, -1.4), (0.6, 0.6, 3.2), MET, 0.08, rot=(0.6, 0))  # thanh giang
    P.box((0, 11.0, -4.15), (7.4, 4.8, 0.7), WHITE, 0.22)  # bang ro
    for (cx, cy, sx, sy) in ((0, 13.3, 7.0, 0.3), (0, 8.7, 7.0, 0.3), (-3.55, 11.0, 0.3, 4.6), (3.55, 11.0, 0.3, 4.6),
                             (0, 11.6, 2.8, 0.25), (0, 10.2, 2.8, 0.25), (-1.3, 10.9, 0.25, 1.65), (1.3, 10.9, 0.25, 1.65)):
        P.box((cx, cy, -4.55), (sx, sy, 0.12), RED)
    P.box((0, 10.0, -4.9), (0.8, 0.35, 0.9), RED, 0.05)  # gia vanh
    P.torus((0, 10.0, -6.0), 1.05, 0.11, RED, seg=24, ring=6)
    # luoi: soi cheo 2 chieu, thu nho dan xuong duoi
    n, top_r, bot_r, top_y, bot_y = 12, 0.98, 0.62, 9.92, 8.3
    for d in (1, -1):
        for i in range(n):
            a0 = i / n * 2 * math.pi
            a1 = a0 + d * 2 * math.pi / n * 1.5
            p0 = (math.sin(a0) * top_r, top_y, -6.0 - math.cos(a0) * top_r)
            p1 = (math.sin(a1) * bot_r, bot_y, -6.0 - math.cos(a1) * bot_r)
            mid = tuple((p0[k] + p1[k]) / 2 for k in range(3))
            dv = Vector(R(p1)) - Vector(R(p0))
            bpy.ops.mesh.primitive_cube_add(size=1, location=R(mid))
            o = bpy.context.object
            o.scale = (0.09, 0.09, dv.length)
            o.rotation_euler = dv.to_track_quat("Z", "Y").to_euler()
            bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
            P._add(o, WHITE, 0, 1)
    P.torus((0, 8.3, -6.0), 0.62, 0.07, WHITE, seg=16, ring=4)
    return P


# ---------------------------------------------------------------------------
# CAY TO (goc = goc cay)
# ---------------------------------------------------------------------------
def build_tree(k=1.35):
    P = Piece("Tree_Large")
    TR = "795034"
    _box = P.box

    def box(c, s, col, bev=0.0, seg=1, rot=(0, 0, 0)):  # phong to toan bo cay theo he so k
        return _box(tuple(v * k for v in c), tuple(v * k for v in s), col, bev * k, seg, rot)
    P.box = box
    P.box((0, 4.5, 0), (1.9, 9, 1.9), TR, 0.3)
    for ry, (dx, dz) in ((0.0, (1.0, 0)), (1.6, (0, 1.0)), (3.1, (-1.0, 0)), (4.6, (0, -1.0))):
        P.box((dx * 1.1, 0.5, dz * 1.1), (1.2, 1.0, 1.2), TR, 0.25)
    P.box((1.6, 8.0, 0.2), (0.9, 3.6, 0.9), TR, 0.2, rot=(0, 0)).rotation_euler = (0, -0.6, 0)
    P.box((-1.4, 8.6, -0.4), (0.8, 3.2, 0.8), TR, 0.2).rotation_euler = (0.2, 0.55, 0)
    for (c, s) in (((0, 12.0, 0), (8.4, 6.4, 8.4)), ((3.6, 10.6, 1.4), (6.0, 5.0, 6.0)), ((-3.5, 10.8, -1.2), (6.2, 5.2, 6.2)),
                   ((0.6, 10.4, -3.4), (5.6, 4.6, 5.6)), ((-0.4, 15.4, 0.4), (5.6, 4.2, 5.6))):
        P.box(c, s, "75C72D", 0.9, 2)
    P.box = _box
    return P


# ---------------------------------------------------------------------------
# Xuat: gop tung mon thanh 1 mesh, UV theo o mau, phap tuyen phang theo mat
# ---------------------------------------------------------------------------
TONE = {}  # (truoc: la sang/toi theo mat) -> bo, MaterialVariant + anh sang Roblox tu lo; giu 1 mesh la/khoi


def collect(piece):
    dg = bpy.context.evaluated_depsgraph_get()
    tris = []  # (3 dinh Roblox, mau)
    for o in piece.objs:
        ev = o.evaluated_get(dg)
        me = ev.to_mesh()
        me.calc_loop_triangles()
        mw = o.matrix_world
        cols = [m.name[2:] for m in o.data.materials]
        for t in me.loop_triangles:
            vs = [mw @ me.vertices[i].co for i in t.vertices]
            col = cols[me.polygons[t.polygon_index].material_index] if cols else "FFFFFF"
            n = (vs[1] - vs[0]).cross(vs[2] - vs[0])
            if n.length < 1e-9:
                continue
            n.normalize()
            if col in TONE:
                if n.z > 0.55:
                    col = TONE[col][0]
                elif n.z < -0.35:
                    col = TONE[col][1]
            # Blender (x, y, z) -> Roblox (x, z, -y)
            rv = [(v.x, v.z, -v.y) for v in vs]
            rn = (n.x, n.z, -n.y)
            tris.append((rv, rn, col))
        ev.to_mesh_clear()
    return tris


palette_img = write_palette()
pal = bpy.data.materials.new("MAT_EnvironmentPalette")
pal.use_nodes = True
tn = pal.node_tree.nodes.new("ShaderNodeTexImage")
tn.image = palette_img
tn.interpolation = "Closest"
pal.node_tree.links.new(tn.outputs["Color"], pal.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
pal.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85

# ---------------------------------------------------------------------------
# Tach theo nhom vat lieu (spec GPT, docs/reference/plot_redesign/material_test.md):
#   moi mon -> nhieu mesh, moi mesh = 1 MaterialVariant "Stud_<Ten>" (thu vien dung chung trong MaterialService)
#   + 1 mesh "Plain" (vien, kinh, kim loai, hoa...) dung UV bang mau palette.png.
#   Mau toi / mau khac cua cung vat lieu = Part.Color (nhan voi anh, chi lam toi) -> tint = mau / mau goc.
# ---------------------------------------------------------------------------
VARIANT_OF = {
    "79A9BE": "WallBlue", "6A97AB": "WallBlue",
    "394B70": "Roof", "36425E": "Roof",
    "BC9059": "Wood", "795034": "Wood", "8C6A4E": "Wood", "B77B45": "Wood",
    "9395A6": "Sidewalk", "B9BEC7": "Sidewalk", "B9634F": "Sidewalk",  # gach ong khoi = Sidewalk nhuom do
    "586A88": "Court", "505F7B": "Court",
    "E6A34E": "CourtKey",
    "75C72D": "Foliage", "93DD4A": "Foliage", "5DA526": "Foliage",
}
BASE = {"WallBlue": "79A9BE", "Roof": "394B70", "Wood": "BC9059", "Sidewalk": "B9BEC7", "Court": "586A88",
        "CourtKey": "E6A34E", "Foliage": "75C72D", "Grass": "85D83A"}
SPT = {"WallBlue": 6, "Roof": 6, "Wood": 4, "Sidewalk": 6, "Court": 8, "CourtKey": 8, "Foliage": 6, "Grass": 12}
PLAIN_ONLY = {"Hoop_T1"}  # ro: khong hoa tiet (GPT)
MANIFEST = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "Config", "PlotKitManifest.lua")


def hexrgb(h):
    return [int(h[k:k + 2], 16) for k in (0, 2, 4)]


def tint_of(col, var):
    c, b = hexrgb(col), hexrgb(BASE[var])
    return "%02X%02X%02X" % tuple(min(255, round(255 * c[i] / b[i])) for i in range(3))


def tri_uvs(rv, rn, var, col):
    if var is None:
        return [swatch_uv(col)] * 3
    spt = SPT[var]  # chieu hop theo truc troi nhat (chi de FBX / Blender hien dung; Roblox tu chieu MaterialVariant)
    ax = max(range(3), key=lambda i: abs(rn[i]))
    ia, ib = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[ax]
    return [(q[ia] / spt, -q[ib] / spt) for q in rv]


def split_groups(piece, tris):
    G = {}
    for rv, rn, col in tris:
        var = None if piece.name in PLAIN_ONLY else VARIANT_OF.get(col)
        key = ("Plain", "") if var is None else (var, tint_of(col, var))
        G.setdefault(key, []).append((rv, rn, col, tri_uvs(rv, rn, var, col)))
    out = []
    for (var, tint), rows in sorted(G.items()):
        name = piece.name + "__Plain" if var == "Plain" else "%s__%s__%s" % (piece.name, var, tint)
        xs = [q for r in rows for q in r[0]]
        lo = [min(q[i] for q in xs) for i in range(3)]
        hi = [max(q[i] for q in xs) for i in range(3)]
        center = tuple((lo[i] + hi[i]) / 2 for i in range(3))
        size = tuple(hi[i] - lo[i] for i in range(3))
        out.append({"name": name, "variant": var, "tint": tint, "rows": rows, "center": center, "size": size})
    return out


def write_group_mesh(g, path):
    """Roblox mesh v2, dinh tinh tu tam hop bao cua nhom (MeshPart tu can giua) -> dat lai bang center."""
    c = g["center"]
    with open(path, "wb") as f:
        f.write(b"version 2.00\n")
        f.write(struct.pack("<HBBII", 12, 40, 12, len(g["rows"]) * 3, len(g["rows"])))
        for rv, rn, col, uvs in g["rows"]:
            for q, (u, v) in zip(rv, uvs):
                f.write(struct.pack("<fff fff fff BBBB", q[0] - c[0], q[1] - c[1], q[2] - c[2], rn[0], rn[1], rn[2], u, v, 0.0,
                                    255, 255, 255, 255))
        for i in range(len(g["rows"])):
            f.write(struct.pack("<III", 3 * i, 3 * i + 1, 3 * i + 2))


FBX_MATS = {}


def fbx_mat(var):
    """Vat lieu cho FBX: nhom stud = mau phang ten Stud_<Ten> (KHONG anh, de Import 3D khong gan TextureID de len MaterialVariant)."""
    if var == "Plain":
        return pal
    if var not in FBX_MATS:
        m = bpy.data.materials.new("Stud_" + var)
        m.use_nodes = True
        r, gg, b = (x / 255 for x in hexrgb(BASE[var]))
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (r ** 2.2, gg ** 2.2, b ** 2.2, 1)
        FBX_MATS[var] = m
    return FBX_MATS[var]


RENDER_MATS = {}


def stud_render_mat(var, tint):
    """Mo phong MaterialVariant: anh mat_<Ten>.png chieu hop theo toa do vat (1 tile = SPT stud) x Color (tint)."""
    key = var + tint
    if key in RENDER_MATS:
        return RENDER_MATS[key]
    m = bpy.data.materials.new("R_%s_%s" % (var, tint))
    m.use_nodes = True
    nt = m.node_tree
    tc = nt.nodes.new("ShaderNodeTexCoord")
    mp = nt.nodes.new("ShaderNodeMapping")
    k = 1.0 / SPT[var]
    mp.inputs["Scale"].default_value = (k, k, k)
    nt.links.new(tc.outputs["Object"], mp.inputs["Vector"])
    im = nt.nodes.new("ShaderNodeTexImage")
    im.image = bpy.data.images.load(os.path.join(OUT, "mat_%s.png" % var), check_existing=True)
    im.projection = "BOX"
    im.projection_blend = 0.0
    nt.links.new(mp.outputs["Vector"], im.inputs["Vector"])
    mix = nt.nodes.new("ShaderNodeMix")
    mix.data_type = "RGBA"
    mix.blend_type = "MULTIPLY"
    mix.inputs[0].default_value = 1.0
    r, gg, b = (x / 255 for x in hexrgb(tint or "FFFFFF"))
    socket(mix, "A_Color").default_value = (r ** 2.2, gg ** 2.2, b ** 2.2, 1)
    nt.links.new(im.outputs["Color"], socket(mix, "B_Color"))
    bsdf = nt.nodes["Principled BSDF"]
    nt.links.new(socket(mix, "Result_Color", True), bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    RENDER_MATS[key] = m
    return m


def socket(node, ident, outputs=False):
    for sck in (node.outputs if outputs else node.inputs):
        if sck.identifier == ident:
            return sck
    raise KeyError(ident)


def group_object(g):
    c = g["center"]
    me = bpy.data.meshes.new(g["name"])
    verts, faces = [], []
    for rv, rn, col, uvs in g["rows"]:
        bi = len(verts)
        verts += [R((q[0] - c[0], q[1] - c[1], q[2] - c[2])) for q in rv]
        faces.append((bi, bi + 1, bi + 2))
    me.from_pydata(verts, [], faces)
    uv = me.uv_layers.new(name="UVMap")
    for poly, row in zip(me.polygons, g["rows"]):
        for li, (u, v) in zip(poly.loop_indices, row[3]):
            uv.data[li].uv = (u, 1 - v)
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bm.to_mesh(me)
    bm.free()
    me.materials.append(fbx_mat(g["variant"]))
    o = bpy.data.objects.new(g["name"], me)
    o.location = R(c)
    export_coll.objects.link(o)
    return o


def build_testcube():
    """Khoi thu cho bang so sanh vat lieu: lap phuong 6 stud vat canh 0.4."""
    P = Piece("TestCube")
    P.box((0, 3, 0), (6, 6, 6), "79A9BE", 0.4, 2)
    return P


def lua_v3(v):
    return "Vector3.new(%.3f, %.3f, %.3f)" % tuple(v)


pieces = [build_house(), build_court(), build_hoop(), build_tree(), build_testcube()]
export_coll = bpy.data.collections.new("EXPORT")
scene.collection.children.link(export_coll)
report = []
finals = {}
lua = ["-- AUTO-GENERATED by tools/art/plotkit_blender.py -- do not edit by hand.",
       "-- Plot kit split by material group. Each entry = 1 MeshPart.",
       "--   name     = mesh file assets/plotkit/<name>.mesh = object name in <Piece>.fbx (Import 3D)",
       "--   variant  = MaterialVariant \"Stud_<variant>\" (Config/StudMaterials), \"Plain\" = palette.png TextureID",
       "--   tint     = Part.Color (hex), multiplies the variant map (darker / other tone of same material)",
       "--   center   = MeshPart CFrame offset from the piece origin (bottom-center, front = -Z)",
       "return {"]
for p in pieces:
    tris = collect(p)
    groups = split_groups(p, tris)
    objs = []
    lua.append("\t%s = {" % p.name)
    for g in groups:
        write_group_mesh(g, os.path.join(OUT, g["name"] + ".mesh"))
        o = group_object(g)
        o["variant"], o["tint"] = g["variant"], g["tint"]
        objs.append(o)
        lua.append('\t\t{ name = "%s", variant = "%s", tint = "%s", center = %s, size = %s, tris = %d },' % (
            g["name"], g["variant"], g["tint"] or "FFFFFF", lua_v3(g["center"]), lua_v3(g["size"]), len(g["rows"])))
    lua.append("\t},")
    finals[p.name] = objs
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=os.path.join(OUT, p.name + ".fbx"), use_selection=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", path_mode="COPY", embed_textures=True, bake_anim=False)
    report.append("%s %d tris / %d mesh" % (p.name, len(tris), len(groups)))
lua.append("}")
with open(MANIFEST, "w", encoding="ascii", newline="\n") as f:
    f.write("\n".join(lua) + "\n")
# sau khi xuat FBX: doi vat lieu sang ban mo phong MaterialVariant de render
for objs in finals.values():
    for o in objs:
        if o["variant"] != "Plain":
            o.data.materials[0] = stud_render_mat(o["variant"], o["tint"])

# ---------------------------------------------------------------------------
# Render xem truoc: lap tam plot theo bo cuc GPT (toa do Roblox, tam plot)
# ---------------------------------------------------------------------------
for p in pieces:  # an ban nguon, chi render ban da tach
    p.coll.hide_render = True
    p.coll.hide_viewport = True
LAYOUT = [("House_Starter", (0, 0, 48), 0), ("Court", (0, 0, -23), 0), ("Hoop_T1", (0, 0, 10), 0),
          ("Tree_Large", (-43, 0, 45), 0), ("Tree_Large", (43, 0, 45), 1.7)]
for name, pos, ry in LAYOUT:
    for src in finals[name]:
        inst = src.copy()
        inst.name = "PREVIEW_" + src.name
        inst.matrix_world = Matrix.Translation(R(pos)) @ Matrix.Rotation(ry, 4, "Z") @ src.matrix_world
        scene.collection.objects.link(inst)
for o in export_coll.objects:
    o.hide_render = True
bpy.ops.mesh.primitive_plane_add(size=1, location=(0, 0, 0))
g = bpy.context.object
g.scale = (120, 150, 1)
bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
gm = bpy.data.materials.new("GroundChecker")
gm.use_nodes = True
gt = gm.node_tree
gtc = gt.nodes.new("ShaderNodeTexCoord")
gmp = gt.nodes.new("ShaderNodeMapping")
gmp.inputs["Scale"].default_value = (1 / 12, 1 / 12, 1)
gt.links.new(gtc.outputs["Object"], gmp.inputs["Vector"])
gimg = gt.nodes.new("ShaderNodeTexImage")
gimg.image = bpy.data.images.load(os.path.join(OUT, "ground_checker.png"), check_existing=True)
gt.links.new(gmp.outputs["Vector"], gimg.inputs["Vector"])
gmix = gt.nodes.new("ShaderNodeMix")
gmix.data_type = "RGBA"
gmix.blend_type = "MULTIPLY"
gmix.inputs[0].default_value = 1.0
socket(gmix, "A_Color").default_value = (1, 1, 1, 1)
gt.links.new(gimg.outputs["Color"], socket(gmix, "B_Color"))
gt.links.new(socket(gmix, "Result_Color", True), gt.nodes["Principled BSDF"].inputs["Base Color"])
g.data.materials.append(gm)
for (pos, size) in (((0, 0.05, -67), (16, 0.1, 14)), ((0, 0.05, 19.5), (10, 0.1, 9))):
    bpy.ops.mesh.primitive_cube_add(size=1, location=R(pos))
    o = bpy.context.object
    o.scale = (size[0], size[2], size[1])
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.data.materials.append(stud_render_mat("Sidewalk", "FFFFFF"))

world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.55, 0.72, 0.95, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.9
scene.world = world
bpy.ops.object.light_add(type="SUN")
sun = bpy.context.object
sun.data.energy = 3.6
sun.rotation_euler = (math.radians(50), math.radians(10), math.radians(200))
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam


def shoot(name, eye_r, at_r, lens=35, res=(1400, 1000)):
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.data.lens = lens
    cam.location = R(eye_r)
    cam.rotation_euler = (R(at_r) - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(PREV, name + ".png")
    bpy.ops.render.render(write_still=True)


# 6 nhan vat benchmark (assets/ballers) dung o 10 cho moi, quay mat ve ro (xem bo cuc co nhan vat)
SLOTS = [(-34, -2), (-31, -13), (-25, -23), (-16, -30), (-5.5, -33), (5.5, -33), (16, -30), (25, -23), (31, -13), (34, -2)]
CAST = ["rookie", "buck", "duck", "airking", "void", "solarius"]
ROOT_H = 3.192  # tam HumanoidRootPart cao hon mat dat
for k, key in enumerate(CAST):
    folder = os.path.join(ROOT, "assets", "ballers", key)
    if not os.path.isdir(folder):
        continue
    sx, sz = SLOTS[k + 2]
    # xoay quanh truc dung de mat truoc (-Z Roblox) nhin ve vanh ro (0, z=4): theta = atan2(sx, sz - 4)
    ang = math.atan2(sx, sz - 4)
    for fn in sorted(os.listdir(os.path.join(folder, "obj"))):
        if not fn.endswith(".obj"):
            continue
        bpy.ops.wm.obj_import(filepath=os.path.join(folder, "obj", fn), forward_axis="NEGATIVE_Z", up_axis="Y")
        tex = os.path.join(folder, "head_default.png" if fn.startswith("Head") else "body_atlas.png")
        mname = key + ("_head" if fn.startswith("Head") else "_body")
        m = bpy.data.materials.get(mname)
        if m is None:
            m = bpy.data.materials.new(mname)
            m.use_nodes = True
            t = m.node_tree.nodes.new("ShaderNodeTexImage")
            t.image = bpy.data.images.load(tex, check_existing=True)
            m.node_tree.links.new(t.outputs["Color"], m.node_tree.nodes["Principled BSDF"].inputs["Base Color"])
        for o in bpy.context.selected_objects:
            o.data.materials.clear()
            o.data.materials.append(m)
            # nhan vat dung quay -Z (Roblox) = +Y (Blender); xoay quanh Z Blender de nhin ve ro
            o.matrix_world = Matrix.Translation(R((sx, ROOT_H, sz))) @ Matrix.Rotation(ang, 4, "Z") @ o.matrix_world
shoot("plot_34", (0, 95, -150), (0, 0, -5), lens=32)
shoot("plot_gameplay", (18, 28, -95), (0, 6, 10), lens=30)
shoot("house_close", (14, 16, 5), (0, 9, 46), lens=32)
shoot("hoop_close", (6, 13, -14), (0, 10, 4), lens=40, res=(900, 1000))
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "plotkit.blend"))
print("[plotkit] " + " | ".join(report))
print("[plotkit] done")
