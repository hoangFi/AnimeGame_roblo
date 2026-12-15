"""Toc Goko v5: toc tu dung (khong dung mesh cua nguoi khac), phong cach anime toc dung.
Cap om dau lay tu chinh dinh dau R6 (nhu v2), cac lon la luoi dep cong Bezier, mui nhon,
xep theo 4 nhom: dinh, hai ben, sau gay, mai truoc. Toa do Blender: Z len, -Y la mat truoc,
dau R6 x/y +-0.6, z 1.9..3.1 (stud).
Moi lon: (4 diem Bezier, be rong, ty le day, huong mat phang det 'fn').
"""
import bpy, bmesh, math
from mathutils import Vector

FRONT = (0, -1, 0)
UP = (0, 0, 1)

LOCKS = [
    # dinh: 3 lon lon dung len, hoi nghieng ra sau
    ([(0, .1, 3.0), (0, .15, 3.7), (-.05, .35, 4.25), (.1, .45, 4.65)], .74, .6, FRONT),
    ([(-.25, .05, 3.0), (-.45, .05, 3.65), (-.8, .1, 4.05), (-1.2, .15, 4.3)], .72, .45, FRONT),
    ([(.25, .05, 3.0), (.45, .1, 3.6), (.85, .15, 3.95), (1.25, .2, 4.15)], .7, .45, FRONT),
    # hai ben: tren / giua / duoi, xoe ngang
    ([(-.45, 0, 2.95), (-.85, 0, 3.3), (-1.35, .02, 3.5), (-1.85, .05, 3.55)], .64, .45, FRONT),
    ([(.45, 0, 2.95), (.85, .02, 3.25), (1.35, .05, 3.4), (1.85, .08, 3.4)], .62, .45, FRONT),
    ([(-.5, .05, 2.75), (-.9, .05, 2.95), (-1.4, .08, 3.0), (-1.9, .1, 2.92)], .52, .45, FRONT),
    ([(.5, .05, 2.75), (.9, .08, 2.9), (1.4, .1, 2.92), (1.85, .12, 2.78)], .5, .45, FRONT),
    ([(-.55, .1, 2.55), (-.85, .12, 2.6), (-1.15, .15, 2.5), (-1.42, .2, 2.28)], .4, .45, FRONT),
    ([(.55, .1, 2.55), (.85, .12, 2.6), (1.12, .15, 2.48), (1.36, .2, 2.3)], .38, .45, FRONT),
    # sau gay: xoe ra sau va xuong
    ([(0, .3, 3.0), (0, .75, 3.4), (0, 1.15, 3.6), (.05, 1.45, 3.85)], .72, .45, UP),
    ([(-.35, .35, 3.05), (-.6, .65, 3.45), (-.85, .9, 3.65), (-1.1, 1.05, 3.85)], .6, .45, UP),
    ([(.35, .35, 3.05), (.6, .65, 3.4), (.85, .9, 3.6), (1.1, 1.05, 3.75)], .58, .45, UP),
    ([(-.3, .4, 2.85), (-.55, .8, 2.9), (-.8, 1.1, 2.75), (-1.0, 1.25, 2.5)], .6, .45, UP),
    ([(.3, .4, 2.85), (.55, .8, 2.9), (.8, 1.05, 2.72), (.98, 1.2, 2.45)], .58, .45, UP),
    ([(0, .45, 2.6), (0, .8, 2.5), (.03, .98, 2.3), (0, 1.05, 2.02)], .6, .45, UP),
    ([(-.4, .45, 2.5), (-.6, .7, 2.4), (-.72, .85, 2.25), (-.78, .9, 2.05)], .44, .45, UP),
    ([(.4, .45, 2.5), (.6, .7, 2.4), (.72, .85, 2.25), (.78, .9, 2.05)], .44, .45, UP),
    # mai truoc: 4 lon cong rui xuong tran
    ([(.05, -.2, 3.12), (-.2, -.62, 3.2), (-.42, -.72, 2.95), (-.5, -.72, 2.66)], .46, .4, FRONT),
    ([(.35, -.18, 3.1), (.3, -.64, 3.12), (.1, -.74, 2.92), (.02, -.74, 2.72)], .4, .4, FRONT),
    ([(.5, -.1, 3.06), (.6, -.5, 3.02), (.5, -.7, 2.85), (.42, -.72, 2.75)], .34, .4, FRONT),
    ([(-.3, -.18, 3.1), (-.5, -.6, 3.1), (-.62, -.7, 2.92), (-.63, -.69, 2.74)], .32, .4, FRONT),
    # toc mai thai duong
    ([(-.6, -.3, 2.95), (-.68, -.42, 2.75), (-.68, -.48, 2.55), (-.66, -.5, 2.38)], .26, .4, (-1, 0, 0)),
    ([(.6, -.3, 2.95), (.68, -.42, 2.75), (.68, -.48, 2.55), (.66, -.5, 2.38)], .26, .4, (1, 0, 0)),
]


def build_hair(rig, body, locks=LOCKS, mat=None):
    verts, faces, mats = [], [], []

    def add(v, f, shade):
        off = len(verts)
        verts.extend(tuple(x) for x in v)
        faces.extend(tuple(off + i for i in face) for face in f)
        mats.extend([shade] * len(f))

    # cap: vo om dau lay tu dinh dau R6, chan toc cao o tran, thap o gay
    hg = body.vertex_groups['Head'].index
    ids = [v.index for v in body.data.vertices if any(g.group == hg and g.weight > .5 for g in v.groups)]
    remap = {old: i for i, old in enumerate(ids)}
    cap = []
    for i in ids:
        q = body.matrix_world @ body.data.vertices[i].co
        hem = 2.6 + .36 * max(0, -q.y / .6) ** 4 - .1 * max(0, q.y / .6)
        cap.append((q.x * 1.05, q.y * 1.05, max(q.z + .04, hem)))
    fs = []
    for p in body.data.polygons:
        if all(i in remap for i in p.vertices):
            f = tuple(remap[i] for i in p.vertices)
            a, b, c = (Vector(cap[j]) for j in f[:3])
            if (b - a).cross(c - a).length > 1e-7:
                fs.append(f)
    add(cap, fs, 0)

    def lock(ctrl, width, depth, fn):
        ps = [Vector(p) for p in ctrl]
        fnv = Vector(fn)
        nr, ns = 12, 6
        vs, fs = [], []

        def bez(t):
            return ps[0] * (1 - t) ** 3 + ps[1] * 3 * t * (1 - t) ** 2 + ps[2] * 3 * t * t * (1 - t) + ps[3] * t ** 3

        for i in range(nr + 1):
            t = i / nr
            c = bez(t)
            d = (bez(min(1, t + .001)) - bez(max(0, t - .001))).normalized()
            a = d.cross(fnv)
            if a.length < .2:
                a = d.cross(Vector((0, 0, 1)) if abs(d.z) < .9 else Vector((1, 0, 0)))
            a.normalize()
            b = a.cross(d).normalized()
            rad = max(.003, width * .5 * (1 - t) ** 1.05 * (.8 + 1.1 * math.sin(math.pi * t)))
            for j in range(ns):
                q = math.tau * j / ns
                vs.append(tuple(c + a * math.cos(q) * rad + b * math.sin(q) * rad * depth))
        fs.append(tuple(reversed(range(ns))))
        for i in range(nr):
            for j in range(ns):
                fs.append((i * ns + j, i * ns + (j + 1) % ns, (i + 1) * ns + (j + 1) % ns, (i + 1) * ns + j))
        fs.append(tuple(nr * ns + j for j in range(ns)))
        add(vs, fs, 0)

    for args in locks:
        lock(*args)
    mesh = bpy.data.meshes.new('Goko_HairGeometry')
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    hair = bpy.data.objects.new('Goko_Hair', mesh)
    bpy.context.collection.objects.link(hair)
    for name, col in [('HairInk', (.028, .033, .047)), ('HairHighlight', (.068, .074, .098)), ('HairShadow', (.014, .018, .028))]:
        if mat:
            mesh.materials.append(mat(name, color=col))
        else:
            m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
            m.diffuse_color = col + (1,)
            if m.use_nodes and m.node_tree.nodes.get('Principled BSDF'):
                m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = tuple(x ** 2.2 for x in col) + (1,)
            mesh.materials.append(m)
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(mesh)
    bm.free()
    for p in mesh.polygons:
        p.use_smooth = False
        if p.normal.y < -.45 and p.normal.x > .15:
            p.material_index = 1
        elif p.normal.z < -.55:
            p.material_index = 2
    uv = mesh.uv_layers.new(name='HairUV')
    for p in mesh.polygons:
        for li in p.loop_indices:
            co = mesh.vertices[mesh.loops[li].vertex_index].co
            uv.data[li].uv = ((co.x + 2) / 4, (co.z - 2) / 2.8)
    vg = hair.vertex_groups.new(name='Head')
    vg.add(list(range(len(mesh.vertices))), 1, 'REPLACE')
    if rig:
        world = hair.matrix_world.copy()
        hair.parent = rig
        hair.matrix_world = world
        mod = hair.modifiers.new('R6_HeadSkin', 'ARMATURE')
        mod.object = rig
    return hair
