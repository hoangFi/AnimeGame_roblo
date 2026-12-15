"""
San slot (moi Baller 1 san nho) theo anh mau GPT chu game chon: so 01 "Street concrete"
(docs/reference/plot_redesign/slot_courts/01_street.webp).
  - mat nhua toi + vach kem, vung key cam, cung 3 diem, vach cham trong key
  - vien be tong xam vat canh xen khoi cam, khoi cam giua mat truoc co so "01"
  - o nem nho cao: mat nhua, vien cam, 4 goc kep mau kem
  - cuoi san: tuong be tong thap vach cheo cam, 2 bon cay (cum la xanh), 2 tam hang rao luoi, cot ro xam, bang trang vien cam

Chay:  D:\\blender.exe -b --python tools/art/slotcourt_blender.py
Ra:    assets/plotkit/_preview/slot01_*.png, assets/plotkit/slotcourt01.blend
Toa do viet theo Roblox (x phai, y len, z sau; mat truoc san huong -Z).
"""

import math
import os

import bmesh
import bpy
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "plotkit")
PREV = os.path.join(OUT, "_preview")
os.makedirs(PREV, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
MATS = {}


def mat(hexcol, rough=0.85, emit=0.0):
    key = (hexcol, rough, emit)
    if key in MATS:
        return MATS[key]
    m = bpy.data.materials.new("C_" + hexcol)
    m.use_nodes = True
    r, g, b = (int(hexcol[k:k + 2], 16) / 255 for k in (0, 2, 4))
    bsdf = m.node_tree.nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (r ** 2.2, g ** 2.2, b ** 2.2, 1)
    bsdf.inputs["Roughness"].default_value = rough
    MATS[key] = m
    return m


def R(p):
    return Vector((p[0], -p[2], p[1]))


class Piece:
    def __init__(self, name):
        self.coll = bpy.data.collections.new(name)
        scene.collection.children.link(self.coll)

    def _add(self, obj, color, bevel, seg, rough=0.85):
        obj.data.materials.append(mat(color, rough))
        if bevel > 0:
            b = obj.modifiers.new("Bevel", "BEVEL")
            b.width = bevel
            b.segments = seg
            b.limit_method = "ANGLE"
            b.angle_limit = math.radians(35)
        for c in obj.users_collection:
            c.objects.unlink(obj)
        self.coll.objects.link(obj)
        return obj

    def box(self, center, size, color, bevel=0.0, seg=1, roty=0.0, rough=0.85):
        bpy.ops.mesh.primitive_cube_add(size=1, location=R(center))
        o = bpy.context.object
        o.scale = (size[0], size[2], size[1])
        o.rotation_euler = (0.0, 0.0, roty)
        bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
        return self._add(o, color, bevel, seg, rough)

    def prism(self, pts_xz, y0, y1, color, bevel=0.0):
        """da giac (x, z) dun theo truc y (Roblox) tu y0 len y1"""
        n = len(pts_xz)
        vs = [(x, y0, z) for x, z in pts_xz] + [(x, y1, z) for x, z in pts_xz]
        faces = [list(range(n)), list(range(n, 2 * n))[::-1]]
        for i in range(n):
            j = (i + 1) % n
            faces.append([i, j, n + j, n + i])
        me = bpy.data.meshes.new("p")
        me.from_pydata([R(v) for v in vs], [], faces)
        o = bpy.data.objects.new("p", me)
        scene.collection.objects.link(o)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        return self._add(o, color, bevel, 1)

    def segment(self, p0, p1, y, width, height, color):
        dx, dz = p1[0] - p0[0], p1[1] - p0[1]
        L = math.hypot(dx, dz)
        c = ((p0[0] + p1[0]) / 2, y + height / 2, (p0[1] + p1[1]) / 2)
        return self.box(c, (L + width * 0.5, height, width), color, roty=math.atan2(-dz, dx))

    def arc(self, cx, cz, radius, a0, a1, n, y, width, height, color):
        pts = [(cx + math.sin(a0 + (a1 - a0) * i / n) * radius, cz - math.cos(a0 + (a1 - a0) * i / n) * radius) for i in range(n + 1)]
        for i in range(n):
            self.segment(pts[i], pts[i + 1], y, width, height, color)

    def cyl(self, center, r, h, color, seg=12, rough=0.6):
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, vertices=seg, location=R(center))
        return self._add(bpy.context.object, color, 0, 1, rough)

    def torus(self, center, R_, r, color, seg=28, ring=8):
        bpy.ops.mesh.primitive_torus_add(major_radius=R_, minor_radius=r, major_segments=seg, minor_segments=ring, location=R(center))
        return self._add(bpy.context.object, color, 0, 1, 0.5)

    def panel(self, pts_xy, z0, z1, color):
        """da giac (x, y) dun theo truc z (Roblox): mieng son mong tren mat tuong"""
        n = len(pts_xy)
        vs = [(x, y, z0) for x, y in pts_xy] + [(x, y, z1) for x, y in pts_xy]
        faces = [list(range(n)), list(range(n, 2 * n))[::-1]]
        for i in range(n):
            j = (i + 1) % n
            faces.append([i, j, n + j, n + i])
        me = bpy.data.meshes.new("pn")
        me.from_pydata([R(v) for v in vs], [], faces)
        o = bpy.data.objects.new("pn", me)
        scene.collection.objects.link(o)
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(me)
        bm.free()
        return self._add(o, color, 0, 1)

    def rod(self, p0, p1, r, color, seg=6):
        a, b = Vector(R(p0)), Vector(R(p1))
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=(b - a).length, vertices=seg, location=(a + b) / 2)
        o = bpy.context.object
        o.rotation_euler = (b - a).to_track_quat("Z", "Y").to_euler()
        return self._add(o, color, 0, 1, 0.6)

    def sphere(self, center, r, color):
        bpy.ops.mesh.primitive_uv_sphere_add(radius=r, segments=16, ring_count=8, location=R(center))
        bpy.ops.object.shade_smooth()
        return self._add(bpy.context.object, color, 0, 1, 0.5)

    def cyl_x(self, p0, p1, r, color):
        return self.rod(p0, p1, r, color, seg=12)

    def diamond_mesh(self, xa, xb, ya, yb, z, step, r, color):
        """luoi mat cao: 2 ho duong cheo 45 do, cat theo khung chu nhat"""
        for d in (1, -1):
            c = (xa - (yb - ya)) if d == 1 else xa
            cmax = xb if d == 1 else xb + (yb - ya)
            while c <= cmax:
                # duong: x = c + d*(y - ya)
                pts = []
                for y in (ya, yb):
                    x = c + d * (y - ya)
                    if xa - 1e-6 <= x <= xb + 1e-6:
                        pts.append((x, y))
                for x in (xa, xb):
                    y = ya + (x - c) * d
                    if ya - 1e-6 <= y <= yb + 1e-6:
                        pts.append((x, y))
                pts = sorted(set((round(px, 4), round(py, 4)) for px, py in pts))
                if len(pts) >= 2 and math.dist(pts[0], pts[-1]) > 0.05:
                    self.rod((pts[0][0], pts[0][1], z), (pts[-1][0], pts[-1][1], z), r, color, seg=4)
                c += step * math.sqrt(2)

    def text(self, s, center, size, color, depth=0.06):
        bpy.ops.object.text_add(location=R(center))
        o = bpy.context.object
        o.data.body = s
        o.data.size = size
        o.data.extrude = depth
        o.data.align_x = "CENTER"
        o.data.align_y = "CENTER"
        o.rotation_euler = (math.pi / 2, 0, math.pi)  # mat chu huong -Z Roblox (= +Y Blender), doc xuoi tu phia truoc
        for f in ("ariblk.ttf", "arialbd.ttf"):
            fp = os.path.join("C:/Windows/Fonts", f)
            if os.path.exists(fp):
                o.data.font = bpy.data.fonts.load(fp, check_existing=True)
                break
        return self._add(o, color, 0, 1)


# ---------------------------------------------------------------------------
# San 01 (tam san o goc, san dai theo z, ro o phia sau +Z)
# ---------------------------------------------------------------------------
ASPH, ASPH_D, LINE, ORANGE, ORANGE_D = "45474C", "34363B", "F3E6C8", "F07A1E", "C85E12"
CON, CON_L, CON_D, GREEN, GREEN_D, MET = "9A9A9C", "B2B2B4", "7C7C80", "5CC93A", "3F9E2A", "4A4E57"
W, L = 16.0, 23.0          # kich thuoc mat san (trong vien)
HW, HL = W / 2, L / 2
FLOOR_Y = 0.5
P = Piece("SlotCourt_01")

# nen + mat nhua
P.box((0, 0.2, 0), (W + 2.4, 0.4, L + 2.4), CON_D, 0.05)
P.box((0, 0.45, 0), (W, 0.1, L), ASPH, 0.0, rough=0.95)
# vet nut nhua (vach toi mong)
for (x0, z0, x1, z1) in ((-5, -3, -2.6, -1.2), (-2.6, -1.2, -2.9, 1.6), (4.2, -7, 6.4, -5.8), (3.0, 3.0, 4.8, 4.2)):
    P.segment((x0, z0), (x1, z1), FLOOR_Y, 0.06, 0.012, ASPH_D)

# vach san (kem) + key cam (key rong, cung 3 diem gan cham 2 vien nhu anh mau)
Y, LW, LH = FLOOR_Y, 0.3, 0.02
KEY_W, KEY_L = 7.4, 7.6
P.box((0, Y + 0.008, HL - KEY_L / 2), (KEY_W, 0.016, KEY_L), ORANGE, rough=0.9)
for a, b in (((-KEY_W / 2, HL), (-KEY_W / 2, HL - KEY_L)), ((KEY_W / 2, HL), (KEY_W / 2, HL - KEY_L)),
             ((-KEY_W / 2, HL - KEY_L), (KEY_W / 2, HL - KEY_L)), ((-HW + 0.3, HL - 0.15), (HW - 0.3, HL - 0.15))):
    P.segment(a, b, Y, LW, LH, LINE)
for s in (-1, 1):  # vach cham hai ben key (3 cap, ngoai vach key)
    for k in range(3):
        z = HL - 1.7 - k * 1.9
        P.box((s * (KEY_W / 2 + 0.85), Y + 0.012, z), (0.9, 0.02, 0.36), LINE)
R3 = HW - 1.0
ARC_Z = HL - 4.4
P.segment((-R3, HL - 0.15), (-R3, ARC_Z), Y, LW, LH, LINE)
P.segment((R3, HL - 0.15), (R3, ARC_Z), Y, LW, LH, LINE)
P.arc(0, ARC_Z, R3, -math.pi / 2, math.pi / 2, 32, Y, LW, LH, LINE)

# vien be tong: khoi xam vat canh, khoi cam ngan hon xen giua
CB_H, CB_T = 1.25, 1.4
CB_TOP = 0.2 + CB_H


def curb(x0, z0, x1, z1, pattern):
    """day khoi doc canh (x0,z0)->(x1,z1); pattern: list (mau, do dai tuong doi)"""
    tot = sum(w for _, w in pattern)
    acc = 0.0
    horiz = abs(z1 - z0) < 1e-6
    for col, w in pattern:
        t0, t1 = acc / tot, (acc + w) / tot
        acc += w
        a = (x0 + (x1 - x0) * t0, z0 + (z1 - z0) * t0)
        b = (x0 + (x1 - x0) * t1, z0 + (z1 - z0) * t1)
        c = ((a[0] + b[0]) / 2, 0.2 + CB_H / 2, (a[1] + b[1]) / 2)
        Lb = math.hypot(b[0] - a[0], b[1] - a[1]) - 0.1
        size = (Lb, CB_H, CB_T) if horiz else (CB_T, CB_H, Lb)
        P.box(c, size, col, 0.12)


EX, EZ = HW + CB_T / 2, HL + CB_T / 2
G, O = (CON, 1.0), (ORANGE, 0.62)
side = [G, O, G, G, O, G, G, O, G]
curb(-EX, -EZ + 0.7, -EX, HL - 0.9, side)
curb(EX, -EZ + 0.7, EX, HL - 0.9, side)
PLATE_W = 3.1
curb(-HW, -EZ, -PLATE_W / 2, -EZ, [G, G])
curb(PLATE_W / 2, -EZ, HW, -EZ, [G, G])
# khoi cam so 01 giua mat truoc: cung chieu cao vien, chu kem to
P.box((0, 0.2 + CB_H / 2, -EZ - 0.04), (PLATE_W - 0.1, CB_H, CB_T + 0.08), ORANGE, 0.12)
P.text("01", (0, 0.2 + CB_H / 2 - 0.02, -EZ - CB_T / 2 - 0.1), 1.6, LINE, depth=0.05)
# 2 goc truoc: khoi to vat 1 goc 45 do (cao hon vien chut)
for sx in (-1, 1):
    x = sx * EX
    h, cut = 0.75, 0.55
    if sx < 0:
        pts = [(x - h + cut, -EZ - h), (x + h, -EZ - h), (x + h, -EZ + h), (x - h, -EZ + h), (x - h, -EZ - h + cut)]
    else:
        pts = [(x - h, -EZ - h), (x + h - cut, -EZ - h), (x + h, -EZ - h + cut), (x + h, -EZ + h), (x - h, -EZ + h)]
    P.prism(pts, 0.2, CB_TOP + 0.12, CON_L, 0.1)

# o nem (sat vien truoc): be nhua cao, vien cam, 4 goc kep kem
PAD = 5.6
PZ = -HL + PAD / 2 + 0.15
P.box((0, 0.68, PZ), (PAD, 0.46, PAD), ORANGE, 0.14)
P.box((0, 0.82, PZ), (PAD - 0.8, 0.4, PAD - 0.8), ASPH, 0.06, rough=0.95)
for sx in (-1, 1):
    for sz in (-1, 1):
        cx, cz = sx * 1.75, PZ + sz * 1.75
        P.box((cx - sx * 0.35, 1.03, cz), (0.9, 0.04, 0.24), LINE)
        P.box((cx, 1.03, cz - sz * 0.35), (0.24, 0.04, 0.9), LINE)

# cuoi san: 2 bon cay o 2 goc sau, tuong be tong 4 khoi o giua (2 khoi ngoai son 2 vach cheo cam)
BZ = HL + 0.75
WALL_H, WALL_T = 1.75, 1.3
WALL_TOP = 0.2 + WALL_H
for s in (-1, 1):
    x = s * (HW - 0.1)
    P.box((x, 0.2 + 0.9, BZ - 0.15), (3.0, 1.8, 2.4), CON_L, 0.14)
    P.box((x, 2.01, BZ - 0.15), (2.5, 0.04, 1.9), "3B2E25")
    # cum la kieu tinh the: cac cot vuong cao thap, nghieng ra ngoai
    for k, (dx, dz, h) in enumerate(((0, 0, 1.5), (-0.55, -0.35, 1.05), (0.55, -0.35, 1.15), (-0.6, 0.4, 1.2), (0.6, 0.4, 1.0),
                                     (0, -0.6, 0.95), (0, 0.6, 1.25), (-0.95, 0, 0.8), (0.95, 0, 0.85))):
        o = P.box((x + dx, 2.0 + h / 2 - 0.15, BZ - 0.15 + dz), (0.5, h, 0.5), GREEN if k % 3 else GREEN_D, 0.05)
        o.rotation_euler = (-dz * 0.35, dx * 0.3, 0.3 * k)
WX = HW - 1.55
nb = 4
for i in range(nb):
    x0 = -WX + 2 * WX * i / nb
    x1 = -WX + 2 * WX * (i + 1) / nb
    P.box(((x0 + x1) / 2, 0.2 + WALL_H / 2, BZ), (x1 - x0 - 0.08, WALL_H, WALL_T), CON, 0.1)
    if i in (0, nb - 1):  # 2 vach cheo son tren mat truoc
        xm = (x0 + x1) / 2
        for k in (-1, 1):
            cx, w, lean = xm + k * 0.85, 0.85, -1.3  # Roblox +x hien ben trai khi nhin tu truoc -> lean am = //
            y0, y1 = 0.35, WALL_TOP - 0.12
            pts = [(cx - w / 2 - lean / 2, y0), (cx + w / 2 - lean / 2, y0), (cx + w / 2 + lean / 2, y1), (cx - w / 2 + lean / 2, y1)]
            P.panel(pts, BZ - WALL_T / 2 - 0.02, BZ - WALL_T / 2 + 0.01, ORANGE)
# hang rao luoi mat cao tren dinh tuong (2 tam, chua khe cho cot ro)
FZ = BZ + 0.15
for s in (-1, 1):
    xa, xb = sorted((s * 1.25, s * WX))
    ya, yb = WALL_TOP + 0.1, WALL_TOP + 2.6
    for x in (xa, xb):
        P.cyl((x, (WALL_TOP + yb + 0.3) / 2, FZ), 0.22, yb + 0.3 - WALL_TOP, MET, seg=16)
        P.sphere((x, yb + 0.45, FZ), 0.3, MET)
    for y in (ya, yb):
        P.cyl_x((xa, y, FZ), (xb, y, FZ), 0.12, MET)
    P.diamond_mesh(xa + 0.12, xb - 0.12, ya + 0.06, yb - 0.06, FZ, 0.34, 0.028, "5D626C")

# cot ro vuong + de bat bulong o vach cuoi, bang trang vien cam to, vanh cam day + luoi trang
POST_Z = HL - 0.55
P.box((0, FLOOR_Y + 0.1, POST_Z), (2.0, 0.2, 1.7), "3C4049", 0.05)
for sx in (-1, 1):
    for sz in (-1, 1):
        P.cyl((sx * 0.72, FLOOR_Y + 0.24, POST_Z + sz * 0.58), 0.11, 0.12, "8A8F99", seg=8)
P.box((0, 4.9, POST_Z), (1.15, 8.8, 1.15), MET, 0.08)
BB_Y, BB_Z = 10.6, POST_Z - 0.85
P.box((0, 8.9, POST_Z - 0.4), (0.6, 0.6, 1.0), MET, 0.05)
P.box((0, BB_Y, BB_Z), (7.8, 4.9, 0.4), ORANGE, 0.14)
P.box((0, BB_Y, BB_Z - 0.21), (7.0, 4.1, 0.04), "FFFBF4")
P.box((0, BB_Y - 0.55, BB_Z - 0.24), (3.1, 2.3, 0.04), ORANGE)
P.box((0, BB_Y - 0.55, BB_Z - 0.26), (2.45, 1.75, 0.04), "FFFBF4")
RIM_R = 1.55
RIM = (0, 8.75, BB_Z - 0.3 - RIM_R)
P.box((0, RIM[1] - 0.05, BB_Z - 0.45), (0.8, 0.35, 0.5), ORANGE, 0.04)
P.torus(RIM, RIM_R, 0.17, ORANGE, seg=36, ring=10)
n, top_r, bot_r, top_y, bot_y = 16, RIM_R - 0.08, RIM_R * 0.6, RIM[1] - 0.1, RIM[1] - 1.8
for d in (1, -1):
    for i in range(n):
        a0 = i / n * 2 * math.pi
        a1 = a0 + d * 2 * math.pi / n * 1.5
        p0 = (math.sin(a0) * top_r, top_y, RIM[2] - math.cos(a0) * top_r)
        p1 = (math.sin(a1) * bot_r, bot_y, RIM[2] - math.cos(a1) * bot_r)
        P.rod(p0, p1, 0.075, "FFFFFF")
P.torus((0, bot_y, RIM[2]), bot_r, 0.06, "FFFFFF", seg=20, ring=4)

# ---------------------------------------------------------------------------
# Den + camera + render (goc nhin giong anh mau: truoc-trai, tu tren cao)
# ---------------------------------------------------------------------------
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[0].default_value = (0.62, 0.70, 0.86, 1)
world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
scene.world = world
bpy.ops.object.light_add(type="SUN", location=(0, 0, 30))
sun = bpy.context.object
sun.data.energy = 2.6
sun.data.angle = math.radians(8)
sun.rotation_euler = R((0.55, -1.0, 0.3)).to_track_quat("-Z", "Y").to_euler()  # nang tu truoc-trai, bong do sang phai-sau
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
ground = bpy.context.object
ground.data.materials.append(mat("C7D3EA", 1.0))
eng = [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
scene.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in eng else "BLENDER_EEVEE"
scene.view_settings.view_transform = "Standard"
bpy.ops.object.camera_add()
cam = bpy.context.object
scene.camera = cam


def shoot(name, eye, at, lens=40, res=(1448, 1086)):
    scene.render.resolution_x, scene.render.resolution_y = res
    cam.data.lens = lens
    cam.location = R(eye)
    cam.rotation_euler = (R(at) - R(eye)).to_track_quat("-Z", "Y").to_euler()
    scene.render.filepath = os.path.join(PREV, "slot01_%s.png" % name)
    bpy.ops.render.render(write_still=True)


shoot("34", (-9.5, 26, -38), (1.3, 2.6, 0.2), lens=43)
shoot("front", (0, 14, -34), (0, 2.5, 2.0), lens=40)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(OUT, "slotcourt01.blend"))
print("[slotcourt] done")
