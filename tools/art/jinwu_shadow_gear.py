"""Jinwu Shadow (159) v2 gear (2026-12-08, from the owner's reference images of a realistic Jinwoo model, adapted to the R6 block style):
 - COAT: a real 3D long open dark coat. Shell over the shoulders/back/front lapels (white T-shirt shows in the front gap), sleeves over
   both arms, a hood bunched behind the neck, and a long skirt from the waist to mid-calf that flares and swings open at the front.
 - (Beru, the shadow ant on the right shoulder, was tried with shadow-smoke VFX and dropped by the owner 2026-12-08.)
Called from anime_r6_build.py when CFG has 'gear'. R6 Blender coordinates: front = -Y, head z 1.9..3.1, torso x +-1 z 0..2,
arms x 1..2 (Left Arm = +X), legs z -2..0.
"""
import math
import random
import bmesh
import bpy
from mathutils import Vector, Matrix

GROUPS = ['Torso', 'Head', 'Left Arm', 'Right Arm', 'Left Leg', 'Right Leg']
D = .06  # coat thickness away from the body


class Builder:
    def __init__(self, mats):
        self.mats = mats
        self.bm = bmesh.new()
        self.dl = self.bm.verts.layers.deform.verify()

    def add(self, verts, faces, mat, group, bevel=0.0):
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
        nv = [self.bm.verts.new(v.co) for v in me.vertices]
        gi = GROUPS.index(group)
        for v in nv:
            v[self.dl][gi] = 1.0
        for p in me.polygons:
            try:
                f = self.bm.faces.new([nv[i] for i in p.vertices]); f.material_index = self.mats.index(mat)
            except ValueError:
                pass
        bpy.data.meshes.remove(me)

    def finish(self, name, rig, mat_fn, colors, smooth=()):
        me = bpy.data.meshes.new(name + 'Geometry'); self.bm.to_mesh(me); self.bm.free()
        o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
        for g in GROUPS:
            o.vertex_groups.new(name=g)
        for m in self.mats:
            o.data.materials.append(mat_fn(name + '_' + m, color=colors[m]))
        for p in me.polygons:
            p.use_smooth = self.mats[p.material_index] in smooth
        me.uv_layers.new(name='GearUV')
        o.parent = rig; o.matrix_world = Matrix.Identity(4)
        mod = o.modifiers.new('R6_Skin', 'ARMATURE'); mod.object = rig
        print('GEAR', name, len(me.polygons), 'faces', flush=True)
        return o


def box(c, s, rot=None):
    c = Vector(c); hx, hy, hz = (x / 2 for x in s)
    vs = []
    for z in (-hz, hz):
        for y in (-hy, hy):
            for x in (-hx, hx):
                p = Vector((x, y, z))
                vs.append(c + (rot @ p if rot else p))
    return vs, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]


def slab(B, x0, x1, y0, y1, z0, z1, mat, group, bevel=0.0):
    B.add(*box(((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), (abs(x1 - x0), abs(y1 - y0), abs(z1 - z0))), mat, group, bevel)


def sheet(B, grid, mat_out, mat_in, group, th=.025):
    """Double-sided sheet from a grid of points grid[j][k] (rows top->bottom): outer + inner layers and an edge rim."""
    NZ, NX = len(grid) - 1, len(grid[0]) - 1
    outer, inner = [], []
    for j in range(NZ + 1):
        for k in range(NX + 1):
            p = grid[j][k]
            a = grid[j][min(k + 1, NX)] - grid[j][max(k - 1, 0)]
            b = grid[min(j + 1, NZ)][k] - grid[max(j - 1, 0)][k]
            n = a.cross(b).normalized()
            outer.append(p + n * th); inner.append(p - n * th)
    N = len(outer)
    idx = lambda j, k: j * (NX + 1) + k  # noqa: E731
    fo, fi, fw = [], [], []
    for j in range(NZ):
        for k in range(NX):
            q = (idx(j, k), idx(j, k + 1), idx(j + 1, k + 1), idx(j + 1, k))
            fo.append(q); fi.append(tuple(reversed([i + N for i in q])))
    border = [(idx(0, k), idx(0, k + 1)) for k in range(NX)] + [(idx(NZ, k + 1), idx(NZ, k)) for k in range(NX)] + \
             [(idx(j + 1, 0), idx(j, 0)) for j in range(NZ)] + [(idx(j, NX), idx(j + 1, NX)) for j in range(NZ)]
    fw = [(a, b, b + N, a + N) for a, b in border]
    vs = outer + inner
    B.add(vs, fo + fw, mat_out, group)
    B.add(vs, fi, mat_in, group)


def ring_path(hx, hy, gap, n, y_front):
    """Points along a rounded rectangle (half sizes hx, hy) starting at the front-right opening edge, around the back, to the
    front-left opening edge. gap = half-width of the front opening. Right = -X."""
    pts = []
    r = min(hx, hy) * .45
    # path: front right (x=-gap..-hx+r) -> right side -> back -> left side -> front left (x=hx-r..gap)
    segs = []
    def line(a, b, m):
        for i in range(m):
            t = i / m; segs.append(a.lerp(b, t))
    def arc(c, a0, a1, m):
        for i in range(m):
            t = a0 + (a1 - a0) * i / m; segs.append(c + Vector((math.cos(t), math.sin(t), 0)) * r)
    line(Vector((-gap, -hy, 0)), Vector((-hx + r, -hy, 0)), 3)
    arc(Vector((-hx + r, -hy + r, 0)), -math.pi / 2, -math.pi, 3)
    line(Vector((-hx, -hy + r, 0)), Vector((-hx, hy - r, 0)), 4)
    arc(Vector((-hx + r, hy - r, 0)), math.pi, math.pi / 2, 3)
    line(Vector((-hx + r, hy, 0)), Vector((hx - r, hy, 0)), 8)
    arc(Vector((hx - r, hy - r, 0)), math.pi / 2, 0, 3)
    line(Vector((hx, hy - r, 0)), Vector((hx, -hy + r, 0)), 4)
    arc(Vector((hx - r, -hy + r, 0)), 0, -math.pi / 2, 3)
    line(Vector((hx - r, -hy, 0)), Vector((gap, -hy, 0)), 3)
    segs.append(Vector((gap, -hy, 0)))
    return segs


def coat(B, spec):
    rnd = random.Random(159)
    top, waist, hem = 2.0 + D, .1, spec.get('hem', -1.45)
    # --- upper coat (torso shell, open front): back, two front lapel panels, shoulder tops (around the neck)
    g0 = spec.get('gap', .3)
    slab(B, -1 - D, 1 + D, .5, .5 + D, waist, top, 'coat', 'Torso')                                   # back
    for s in (-1, 1):
        slab(B, s * g0, s * (1 + D), -.5 - D, -.5, waist, top, 'coat', 'Torso')                      # front panels
        slab(B, s * g0, s * (g0 + .1), -.5 - D - .035, -.5 - D, waist + .05, top - .05, 'coat_in', 'Torso')  # lapel facing (lighter)
        slab(B, s * .56, s * (1 + D), -.5 - D, .5 + D, 2.0, top, 'coat', 'Torso')                       # shoulder tops
    slab(B, -.56, .56, .22, .5 + D, 2.0, top, 'coat', 'Torso')                                        # top behind the neck
    # --- hood down, ONE continuous draped sheet (owner 2026-12-08: two boxes looked square, roll + pouch looked stuck on):
    # the top edge wraps the back of the neck shoulder to shoulder, the cloth narrows and puffs out as it falls down the back
    # into a rounded hood tip. Rows top -> bottom, columns across the U.
    NV, NU = 10, 16
    grid = []
    for j in range(NV + 1):
        v = .97 * j / NV
        span = math.radians(112) * (1 - v) ** .7
        R = (.9 if j == 0 else 1.0) + .1 * math.sin(math.pi * v)   # first row tucked in = rolled lip
        row = []
        for k in range(NU + 1):
            u = -1 + 2 * k / NU
            q = u * span
            row.append(Vector((.74 * R * math.sin(q),
                               .14 + .5 * R * math.cos(q) + .1 * math.sin(math.pi * v) * math.cos(q),
                               top + .22 - .85 * v ** 1.1 - .14 * u * u * (1 - v) - (.05 if j == 0 else 0))))
        grid.append(row)
    sheet(B, grid, 'hood', 'coat_lin', 'Torso', th=.05)
    # --- sleeves on both arms (shell around the arm box), cuff at the wrist
    for s in (-1, 1):
        g = 'Left Arm' if s > 0 else 'Right Arm'
        cx = s * 1.5
        z0 = .32
        slab(B, cx - .5 - D, cx + .5 + D, -.5 - D, -.5, z0, top, 'coat', g)
        slab(B, cx - .5 - D, cx + .5 + D, .5, .5 + D, z0, top, 'coat', g)
        slab(B, cx + s * .5, cx + s * (.5 + D), -.5, .5, z0, top, 'coat', g)
        slab(B, cx - .5 - D, cx + .5 + D, -.5 - D, .5 + D, 2.0, top, 'coat', g)
        for (a, b, c, d) in ((-.5 - D - .02, .5 + D + .02, -.5 - D - .02, -.5 - D), (-.5 - D - .02, .5 + D + .02, .5 + D, .5 + D + .02)):
            slab(B, cx + a, cx + b, c, d, z0, z0 + .12, 'coat_in', g)
    # --- long skirt: open front, flares out, swings slightly back; outer coat + inner lining
    NZ = 12
    grid = []
    for j in range(NZ + 1):
        t = j / NZ
        z = waist + .02 + (hem - waist) * t
        hx = 1 + D + .02 + .32 * t ** 1.1
        hy = .5 + D + .02 + .2 * t ** 1.1
        gap = g0 + .02 + .4 * t ** 1.3
        row = ring_path(hx, hy, gap, 0, -hy)
        sway = .18 * t ** 1.6
        wave = [.04 * math.sin(k * .9 + 1.3) * t for k in range(len(row))]
        grid.append([Vector((p.x, p.y + sway + wave[k] * (1 if p.y > 0 else .5), z - (rnd.uniform(0, .05) if j == NZ else 0)))
                     for k, p in enumerate(row)])
    sheet(B, grid, 'coat', 'coat_lin', 'Torso')


COAT_MATS = ['coat', 'coat_in', 'coat_lin', 'hood']
COAT_COL = dict(coat=(.1, .1, .11), coat_in=(.16, .16, .17), coat_lin=(.04, .04, .045), hood=(.1, .1, .11))  # dark charcoal (ref), lighter than the black pants


def build_gear(rig, spec, key, mat_fn):
    out = {}
    B = Builder(COAT_MATS)
    coat(B, spec)
    out['Coat'] = B.finish(key + '_Coat', rig, mat_fn, dict(COAT_COL, **spec.get('coat_colors', {})), smooth=('coat_lin', 'hood'))
    return out
