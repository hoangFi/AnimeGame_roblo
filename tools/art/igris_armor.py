"""Giap 3D cho Igrys (158) theo mo hinh mau chu du an gui (igris-solo-leveling-roblox-model.zip - chi xem tham khao, khong dung luoi):
giap vai to co gai bang xanh, dai xanh noi quanh tay/chan, that lung, ao choang den 3D rach mep sau lung,
chum long do dai bay ra sau tu dinh mu, chu V xanh noi tren mat mu.
Goi tu anime_r6_build.py khi CFG co 'armor' (spec dict, xem anime42_hair.chars). Toa do R6 Blender: mat truoc = -Y, dau z 1.9..3.1,
than x +-1 z 0..2, tay x 1..2 (Left Arm = +X), chan z -2..0.
"""
import math
import random
import bmesh
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

# vung mau (thu tu = material_index)
MATS = ['armor', 'glow', 'ice', 'cape', 'cape_in', 'plume', 'plume_dk']
DEF_COL = dict(armor=(.035, .035, .045), glow=(.12, .5, 1.0), ice=(.45, .78, 1.0), cape=(.02, .02, .025), cape_in=(.06, .02, .03),
               plume=(.45, .02, .04), plume_dk=(.22, .01, .02))
GROUPS = ['Torso', 'Head', 'Left Arm', 'Right Arm', 'Left Leg', 'Right Leg']


class Builder:
    def __init__(self):
        self.bm = bmesh.new()
        self.dl = self.bm.verts.layers.deform.verify()

    def add(self, verts, faces, mat, group, bevel=0.0):
        """Them 1 khoi (verts list, faces chi so 0-based) vao bm chung, vung mau + nhom xuong."""
        tmp = bmesh.new()
        vs = [tmp.verts.new(v) for v in verts]
        for f in faces:
            try:
                tmp.faces.new([vs[i] for i in f])
            except ValueError:
                pass
        bmesh.ops.recalc_face_normals(tmp, faces=list(tmp.faces))
        if bevel:
            bmesh.ops.bevel(tmp, geom=list(tmp.edges), offset=bevel, segments=2, affect='EDGES', profile=.5)
        me = bpy.data.meshes.new('tmp'); tmp.to_mesh(me); tmp.free()
        base = len(self.bm.verts)
        nv = [self.bm.verts.new(v.co) for v in me.vertices]
        gi = GROUPS.index(group)
        for v in nv:
            v[self.dl][gi] = 1.0
        for p in me.polygons:
            try:
                f = self.bm.faces.new([nv[i] for i in p.vertices]); f.material_index = MATS.index(mat)
            except ValueError:
                pass
        bpy.data.meshes.remove(me)
        return base


def box(c, s, rot=None):
    """Hop tam c, kich thuoc s (x, y, z); rot = Matrix 3x3 tuy chon."""
    c = Vector(c); hx, hy, hz = (x / 2 for x in s)
    vs = []
    for z in (-hz, hz):
        for y in (-hy, hy):
            for x in (-hx, hx):
                p = Vector((x, y, z))
                vs.append(c + (rot @ p if rot else p))
    fs = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    return vs, fs


def cone(base_c, axis, r, h, n=8):
    axis = Vector(axis).normalized(); a = axis.orthogonal().normalized(); b = axis.cross(a)
    vs = [Vector(base_c) + (a * math.cos(math.tau * k / n) + b * math.sin(math.tau * k / n)) * r for k in range(n)]
    vs.append(Vector(base_c) + axis * h)
    fs = [(k, (k + 1) % n, n) for k in range(n)] + [tuple(reversed(range(n)))]
    return vs, fs


def ring(B, cx, cy, z, hx, hy, h, t, mat, group):
    """Dai noi quanh khoi chu nhat (tay/chan/than): 4 thanh hop om sat be mat, day t, cao h."""
    for (c, s) in [((cx, cy - hy - t / 2, z), (2 * hx + 2 * t, t, h)), ((cx, cy + hy + t / 2, z), (2 * hx + 2 * t, t, h)),
                   ((cx - hx - t / 2, cy, z), (t, 2 * hy, h)), ((cx + hx + t / 2, cy, z), (t, 2 * hy, h))]:
        B.add(*box(c, s), mat, group)


def pauldron(B, s, spec):
    g = 'Left Arm' if s > 0 else 'Right Arm'
    cx = s * 1.52
    B.add(*box((cx, 0, 1.78), (1.3, 1.26, .58)), 'armor', g, bevel=.09)
    B.add(*box((cx + s * .04, 0, 2.1), (1.06, 1.0, .16)), 'armor', g, bevel=.05)
    B.add(*box((cx, 0, 1.53), (1.36, 1.32, .09)), 'glow', g)           # vien xanh duoi mep giap vai
    B.add(*box((cx + s * .66, 0, 1.86), (.05, .7, .07)), 'glow', g)     # vach xanh mat ngoai
    # gai bang: 3 gai lon tren dinh lech ra ngoai + 1 gai nho xien ngang
    for (dx, dy, h, tilt) in [(.12, -.3, .5, 14), (.36, .02, .62, 20), (.52, .32, .46, 26), (.62, -.18, .32, 60)]:
        ax = Vector((s * math.sin(math.radians(tilt)), 0, math.cos(math.radians(tilt))))  # nghieng ra ngoai vai
        B.add(*cone((cx + s * dx, dy, 2.16), ax, .1, h), 'ice', g)


def cape(B, spec):
    """Ao choang 2 lop (ngoai den, trong do tham) + vien, mep duoi rang cua rach; gan Torso."""
    rnd = random.Random(158)
    NX, NZ = 16, 20
    top, bot = 1.96, spec.get('cape_bottom', -1.72)
    jag = [rnd.uniform(.0, .5) if k % 2 else rnd.uniform(.0, .12) for k in range(NX + 1)]  # do rach theo cot
    outer, inner = [], []
    for j in range(NZ + 1):
        t = j / NZ
        for k in range(NX + 1):
            u = k / NX
            w = 1.06 + (1.42 - 1.06) * t ** 1.2
            x = (u * 2 - 1) * w
            z = top + (bot - jag[k] - top) * t
            e = abs(u * 2 - 1)
            y = .56 + .2 * t ** 1.3 + .06 * math.sin(u * math.pi * 5 + .6) * t - .28 * e ** 2.5 * (.4 + .6 * t)  # phong ra sau, hai mep cong ra truoc om than, nep gap
            if j == 0 or t < .08:  # mep tren om vai: hai dau keo ra truoc
                y -= .18 * max(0, abs(u * 2 - 1) - .75) / .25 * (1 - t / .08 if t < .08 else 1)
            n = Vector((0, 1, 0))
            outer.append(Vector((x, y + .02, z))); inner.append(Vector((x, y - .02, z)))
    vs = outer + inner
    N = len(outer)
    idx = lambda j, k: j * (NX + 1) + k  # noqa: E731
    fo, fi, fw = [], [], []
    for j in range(NZ):
        for k in range(NX):
            q = (idx(j, k), idx(j, k + 1), idx(j + 1, k + 1), idx(j + 1, k))
            # vai lo rach gan mep duoi
            if j >= NZ - 4 and (k, j) in {(3, NZ - 3), (11, NZ - 2), (7, NZ - 4)}:
                continue
            fo.append(q); fi.append(tuple(reversed([i + N for i in q])))
    border = [(idx(0, k), idx(0, k + 1)) for k in range(NX)] + [(idx(NZ, k + 1), idx(NZ, k)) for k in range(NX)] + \
             [(idx(j + 1, 0), idx(j, 0)) for j in range(NZ)] + [(idx(j, NX), idx(j + 1, NX)) for j in range(NZ)]
    for a, b in border:
        fw.append((a, b, b + N, a + N))
    B.add(vs, fo + fw, 'cape', 'Torso')
    B.add(vs, fi, 'cape_in', 'Torso')
    # moc cai ao choang truoc vai (2 nut xanh)
    for s in (-1, 1):
        B.add(*box((s * .78, -.53, 1.72), (.2, .06, .2)), 'glow', 'Torso', bevel=.03)


def plume(B, spec, top, tube):
    """Chum long do day kieu duoi ngua: nhieu ong cong tu dinh mu vong len roi buong ra sau lung, xuong qua vai."""
    rnd = random.Random(7)
    tx, ty, tz = top
    n = 16
    for i in range(n):
        a = (i / (n - 1)) * 2 - 1           # -1..1 ngang
        b = rnd.uniform(0, 1)               # truoc / sau trong bo
        p0 = Vector((tx + a * .12, ty - .1 + .3 * b, tz - .08))
        p1 = p0 + Vector((a * .08, .05, .5 + rnd.uniform(0, .12)))
        p2 = Vector((tx + a * .22, ty + .95 + rnd.uniform(-.08, .12), tz + .2 + rnd.uniform(-.08, .08)))
        p3 = Vector((tx + a * .4 + rnd.uniform(-.08, .08), ty + 1.0 + rnd.uniform(0, .25), tz - 2.0 - rnd.uniform(0, .6)))
        vs, fs = tube([[p0, p1, p2, p3]], .13 - .03 * abs(a), .045, nr=16, ns=8)
        B.add([Vector(v) for v in vs], fs, 'plume' if i % 4 else 'plume_dk', 'Head')
    # dai giu chum long tren dinh mu
    B.add(*box((tx, ty + .05, tz - .04), (.36, .5, .14)), 'armor', 'Head', bevel=.04)
    B.add(*box((tx, ty + .05, tz - .04), (.38, .52, .05)), 'glow', 'Head')


def helmet_v(B, hair):
    """Chu V xanh noi tren mat mu: ban tia tu truoc vao luoi mu, dat thanh hop nho doc theo 2 canh chu V."""
    me = hair.data
    bvh = BVHTree.FromPolygons([hair.matrix_world @ v.co for v in me.vertices], [list(p.vertices) for p in me.polygons])
    for s in (-1, 1):
        pts = []
        for i in range(7):
            t = i / 6
            x, z = s * (.04 + .36 * t), 2.42 + .36 * t
            hit = bvh.ray_cast(Vector((x, -3, z)), Vector((0, 1, 0)), 6)[0]
            if hit:
                pts.append(hit + Vector((0, -.025, 0)))
        for p, q in zip(pts, pts[1:]):
            c = (p + q) / 2; d = q - p
            rot = Vector((1, 0, 0)).rotation_difference(d.normalized()).to_matrix()
            B.add(*box(c, (d.length + .03, .05, .07), rot), 'glow', 'Head')
    top = None
    for y in (0, -.1, .1):
        hit = bvh.ray_cast(Vector((0, y, 6)), Vector((0, 0, -1)), 6)[0]
        if hit and (top is None or hit.z > top[2]):
            top = (0, y, hit.z)
    return top or (0, 0, 3.3)


def build_armor(rig, hair, spec, key, mat_fn, tube):
    B = Builder()
    for s in (1, -1):
        pauldron(B, s, spec)
        arm = 'Left Arm' if s > 0 else 'Right Arm'
        ring(B, s * 1.5, 0, .95, .5, .5, .09, .05, 'glow', arm)
        ring(B, s * 1.5, 0, .3, .5, .5, .14, .06, 'armor', arm)
        ring(B, s * 1.5, 0, .3, .5, .5, .05, .08, 'glow', arm)
        leg = 'Left Leg' if s > 0 else 'Right Leg'
        ring(B, s * .5, 0, -1.82, .5, .5, .16, .06, 'armor', leg)
        ring(B, s * .5, 0, -1.82, .5, .5, .06, .085, 'glow', leg)
        ring(B, s * .5, 0, -.95, .5, .5, .07, .05, 'glow', leg)
    ring(B, 0, 0, .14, 1.0, .5, .22, .06, 'armor', 'Torso')   # that lung
    B.add(*box((0, -.6, .14), (.3, .06, .2)), 'glow', 'Torso', bevel=.03)
    cape(B, spec)
    top = helmet_v(B, hair) if hair else (0, 0, 3.3)
    plume(B, spec, top, tube)
    me = bpy.data.meshes.new(key + '_ArmorGeometry'); B.bm.to_mesh(me); B.bm.free()
    o = bpy.data.objects.new(key + '_Armor', me); bpy.context.collection.objects.link(o)
    for g in GROUPS:
        o.vertex_groups.new(name=g)
    cols = dict(DEF_COL, **spec.get('colors', {}))
    for m in MATS:
        o.data.materials.append(mat_fn('Igris_' + m, color=cols[m]))
    for p in me.polygons:
        p.use_smooth = MATS[p.material_index] in ('plume', 'plume_dk', 'cape', 'cape_in')
    me.uv_layers.new(name='ArmorUV')
    o.parent = rig; o.matrix_world = Matrix.Identity(4)
    mod = o.modifiers.new('R6_Skin', 'ARMATURE'); mod.object = rig
    print('ARMOR', key, len(me.polygons), 'faces', flush=True)
    return o
