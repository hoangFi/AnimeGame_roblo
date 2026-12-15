"""Dung 1 nhan vat anime R6 theo dung quy trinh Goko (v1 UV + v3 torso + toc + v7 atlas), roi xuat FBX cho Roblox.
Chay sau anime_r6_bake.py:
  blender -b --python tools/art/anime_r6_build.py -- <Key>
Ra: assets/exports/Anime_R6/<Key>/<Key>_R6_Rigged.fbx (+ .blend, textures/<Key>_Atlas.png, _HairAtlas.png, anh xem truoc)."""
import bpy, bmesh, json, math, sys
import numpy as np
from pathlib import Path
from mathutils import Vector, Matrix

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import build_goko_r6 as base
import build_goko_r6_v3 as v3
from anime_r6_chars import CHARS, out_dir
from anime_scalp import scalp, hairline

KEY = sys.argv[sys.argv.index('--') + 1]
CFG = CHARS[KEY]
OUT = out_dir(KEY)
WORK = OUT / 'work'
FLAT = json.loads((WORK / 'flat_colors.json').read_text())
HEAD_C = Vector((0, 0, 2.5))  # tam dau R6 (dau rong 1.2, z 1.9..3.1)


# ---------------------------------------------------------------- than: UV Goko + mau phang rieng tung mat
def texture_body(ob):
    bounds = v3.texture_body(ob)
    slots = {}
    for name in ('arm_top', 'hand', 'leg_top', 'sole'):
        slots[name] = len(ob.data.materials)
        ob.data.materials.append(base.mat('Goko_Flat_' + name, color=tuple(FLAT[name])))
    names = {g.index: g.name for g in ob.vertex_groups}
    nm = ob.matrix_world.to_3x3().inverted().transposed()
    for p in ob.data.polygons:
        groups = {names[max(ob.data.vertices[i].groups, key=lambda g: g.weight).group] for i in p.vertices}
        if len(groups) != 1:
            continue
        g = groups.pop()
        n = (nm @ p.normal).normalized()
        if abs(n.z) < max(abs(n.x), abs(n.y)):
            continue
        if 'Arm' in g:
            p.material_index = slots['arm_top' if n.z > 0 else 'hand']
        elif 'Leg' in g:
            p.material_index = slots['leg_top' if n.z > 0 else 'sole']
    return bounds


# ---------------------------------------------------------------- toc / mu
def head_shell(body, bm, lift=.035, scale=1.045, hem=None, stretch=1.0):
    """Vo om dau R6 (lay tu dinh cua chinh cai dau): chom toc, khan, lop lot."""
    hg = body.vertex_groups['Head'].index
    cap = {}
    for vertex in body.data.vertices:
        if not any(g.group == hg and g.weight > .5 for g in vertex.groups):
            continue
        q = body.matrix_world @ vertex.co
        z = q.z + lift
        z = HEAD_C.z + (z - HEAD_C.z) * stretch if z > HEAD_C.z else z
        if hem:
            z = max(z, hem(q))
        cap[vertex.index] = bm.verts.new((q.x * scale, q.y * scale, z))
    faces = []
    for polygon in body.data.polygons:
        if all(i in cap for i in polygon.vertices):
            vs = [cap[i] for i in polygon.vertices]
            a, b, c = (v.co for v in vs[:3])
            if (b - a).cross(c - a).length > 1e-7:
                try:
                    faces.append(bm.faces.new(vs))
                except ValueError:
                    pass
    return faces


def roundify(verts, center, radius, z0, z1):
    """Lam tron phan tren cua vo dau (hop bo goc) thanh vom: tu z0 (giu nguyen) toi z1 (cau han)."""
    for v in verts:
        t = max(0.0, min(1.0, (v.co.z - z0) / (z1 - z0)))
        if t <= 0:
            continue
        d = v.co - center
        v.co = center + d.lerp(d.normalized() * radius, t * t * (3 - 2 * t))


def finish_hair(o, rig, colors, facet_rule=None):
    o.data.materials.clear()
    for i, col in enumerate(colors):
        o.data.materials.append(base.mat(('Goko_HairInk', 'Goko_HairFacet', 'Goko_HairExtra', 'Goko_HairExtra2', 'Goko_HairExtra3', 'Goko_HairExtra4')[i], color=col))
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces)); bm.to_mesh(o.data); bm.free()
    for p in o.data.polygons:
        p.use_smooth = False
        if facet_rule:
            p.material_index = facet_rule(p)
    if not o.data.uv_layers:
        o.data.uv_layers.new(name='HairUV')
    vg = o.vertex_groups.new(name='Head'); vg.add(list(range(len(o.data.vertices))), 1, 'REPLACE')
    world = o.matrix_world.copy(); o.parent = rig; o.matrix_world = world
    mod = o.modifiers.new('R6_HeadSkin', 'ARMATURE'); mod.object = rig
    return o


def darker(c, k=.45):
    return tuple(x * k for x in c)


def lighter(c, k=1.6):
    return tuple(min(1, x * k + .02) for x in c)


def hair_obj(rig, body, path, opts):
    before = set(bpy.context.scene.objects)
    bpy.ops.wm.obj_import(filepath=str(path), forward_axis='NEGATIVE_Z', up_axis='Y')
    new = [o for o in bpy.context.scene.objects if o not in before and o.type == 'MESH']
    for o in new:
        o.select_set(True)
    bpy.context.view_layer.objects.active = new[0]
    if len(new) > 1:
        bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # .obj tu toolbox_pack_extract.py: vat lieu = vung (hair/band/plate); hair la slot 0. Can theo phan toc thoi (bo duoi bang tran)
    regions = [m.name.split('.')[0] for m in o.data.materials]
    regions = regions if 'hair' in regions and len(regions) > 1 else None
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=.0001)
    if regions:
        hi_ = regions.index('hair')
        ps = list({v.index: v.co.copy() for f in bm.faces if f.material_index == hi_ for v in f.verts}.values())
    else:
        ps = [v.co.copy() for v in bm.verts]
    lo = Vector([min(p[i] for p in ps) for i in range(3)]); hi = Vector([max(p[i] for p in ps) for i in range(3)])
    # Lo dau (socket): cac dinh thuoc 30% thap nhat. Do rong socket ~ be ngang dau.
    zc = lo.z + (hi.z - lo.z) * .3
    low = [p for p in ps if p.z <= zc]
    slo = Vector([min(p[i] for p in low) for i in range(3)]); shi = Vector([max(p[i] for p in low) for i in range(3)])
    sock_w = max(shi.x - slo.x, shi.y - slo.y)
    # rot = quay quanh truc dung; pitch = nghieng dinh toc ra truoc (do, +: dinh ngả ve phia mat)
    rot = Matrix.Rotation(math.radians(opts.get('rot', 0)), 3, 'Z') @ Matrix.Rotation(math.radians(opts.get('pitch', 0)), 3, 'X')
    if opts.get('cf'):
        # Dat dung nhu Roblox gan Accessory kieu cu (AttachmentPoint): cf = 12 so CFrame M (Roblox, khong gian dau R6:
        # goc = tam Head part) bien dinh .obj (toa do Roblox quanh pivot luc export) -> toa do dau.
        # Lay M trong Studio: CFrame.new(0,0.5,0) * acc.AttachmentPoint:Inverse() * model:GetPivot():ToObjectSpace(handle.CFrame):Inverse()
        q = opts['cf']
        R = Matrix(((q[3], q[4], q[5]), (q[6], q[7], q[8]), (q[9], q[10], q[11])))
        P = Vector(q[:3])
        A = Matrix(((1, 0, 0), (0, 0, -1), (0, 1, 0)))  # cach obj_import doc file: Roblox (x,y,z) -> Blender (x,-z,y)
        # rig R6 Blender mat huong -Y = Roblox -Z (mat truoc) -> Roblox (x,y,z) -> Blender (-x, z, y)
        B = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))
        off = Vector((opts.get('dx', 0), opts.get('dy', 0), 2.5 + opts.get('dz', 0)))  # tam dau R6 trong Blender
        s = opts.get('scale', 1.0)
        for v in bm.verts:
            v.co = B @ (R @ (A.inverted() @ (v.co * s)) + P) + off
        print('HAIR_FIT', KEY, 'cf', flush=True)
        if opts.get('mirror'):  # lat guong trai-phai (mai che mat ben kia, khop texture long may xoan Sanjy)
            for v in bm.verts:
                v.co.x = 2 * opts.get('dx', 0) - v.co.x
            bmesh.ops.reverse_faces(bm, faces=list(bm.faces))
    elif opts.get('native'):
        # Giu ty le goc (stud): mau Toolbox lam san cho dau Roblox ~1.2 stud = dau R6 nay (x,y +-.6, z 1.9..3.1).
        # Do mat TRONG cua toc bang tia tu trong hoc toc: dinh hoc -> sat dinh dau, vach sau -> sat sau dau, 2 vach ben -> can giua.
        from mathutils.bvhtree import BVHTree
        s = opts.get('scale', 1.0)
        for v in bm.verts:
            v.co = rot @ (v.co * s)
        bm.verts.index_update(); bm.verts.ensure_lookup_table()
        fh =[f for f in bm.faces if not regions or f.material_index == hi_]
        bvh = BVHTree.FromPolygons([v.co.copy() for v in bm.verts], [[v.index for v in f.verts] for f in fh])
        hp = [v.co for f in fh for v in f.verts]
        lo = Vector([min(p[i] for p in hp) for i in range(3)]); hi = Vector([max(p[i] for p in hp) for i in range(3)])
        c = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z + (hi.z - lo.z) * opts.get('probe', .3)))
        up = bvh.ray_cast(c, Vector((0, 0, 1)), 5)[0]
        crown = up.z if up else hi.z - .3
        zw = crown - .45

        def wall(d):
            return bvh.ray_cast(Vector((c.x, c.y, zw)), Vector(d), 3)[0]
        back, left, right = wall((0, 1, 0)), wall((-1, 0, 0)), wall((1, 0, 0))
        cx = (left.x + right.x) / 2 if left and right else c.x
        cy = back.y - .63 if back else c.y
        shift = Vector((opts.get('dx', 0) - cx, opts.get('dy', 0) - cy, 3.13 + opts.get('dz', 0) - crown))
        print('HAIR_FIT', KEY, 'crown', round(crown - lo.z, 2), 'back', back is not None, 'sides', bool(left and right),
              'size', tuple(round(x, 2) for x in hi - lo), 'shift', tuple(round(x, 2) for x in shift), flush=True)
        for v in bm.verts:
            v.co += shift
    else:
        s = 1.32 / sock_w * opts.get('scale', 1.0)
        sc = Vector(((slo.x + shi.x) / 2, (slo.y + shi.y) / 2, lo.z))
        target = Vector((opts.get('dx', 0), opts.get('dy', -.05), 2.45 + opts.get('dz', 0)))
        for v in bm.verts:
            v.co = target + rot @ ((v.co - sc) * s)
    trim = opts.get('trim')  # cat lon toc ru truoc mat: bo mat co tam y < trim['y'] (phia truoc) va z < trim['z']
    if trim:
        bm.faces.ensure_lookup_table()
        bad = [f for f in bm.faces if f.calc_center_median().y < trim['y'] and f.calc_center_median().z < trim['z']]
        bmesh.ops.delete(bm, geom=bad, context='FACES')
    pull = opts.get('pull')  # keo lon toc thap hai ben/sau vao sat dau: dict(k=ti le, z=tu do cao nay tro xuong, x0=mep dau)
    if pull:
        k, z0, x0 = pull.get('k', .4), pull.get('z', 2.95), pull.get('x0', .62)
        for v in bm.verts:
            w = max(0.0, min(1.0, (z0 - v.co.z) / .45)) * k
            if abs(v.co.x) > x0:
                v.co.x = math.copysign(x0 + (abs(v.co.x) - x0) * (1 - w), v.co.x)
            if v.co.y > x0:
                v.co.y = x0 + (v.co.y - x0) * (1 - w)
    if opts.get('cap', True):  # lop da dau om sat dau, duong chan toc theo opts['hem'] (xem anime_scalp.hairline)
        uvl = bm.loops.layers.uv.active
        patches = opts.get('patches') or [dict(hem=opts.get('hem', {}), **opts.get('scalp', {}))]
        for patch in patches:  # moi mieng: hem = tham so hairline, con lai = tham so scalp (arc, back_only, top_el)
            patch = dict(patch); hem = hairline(**patch.pop('hem', {}))
            for f in scalp(bm, body, hem, **patch):
                for lp in (f.loops if uvl else ()):
                    lp[uvl].uv = (0, 0)
    hb = opts.get('headband')
    if hb:
        add_headband(bm, body, hb)
    bd = opts.get('bandana')
    if bd:
        add_bandana(bm, body, bd)
    gg = opts.get('goggles')  # kinh doc lap tren luoi Toolbox san co mu (Usop v3)
    if gg:
        add_goggles(bm, gg)
    bm.to_mesh(o.data); bm.free()
    o.name = KEY + '_Hair'
    o.matrix_world = Matrix.Identity(4)
    col = CFG['hair_color']
    used = sorted({p.material_index for p in o.data.polygons if p.material_index >= 100})
    if used:  # do 3D them: material_index 100 = vai bang tran, 101 = kim loai, 102 = mat kinh, 103 = mu bandana
        base = regions or ['hair']
        names = [{100: 'band', 101: 'plate', 102: 'lens', 103: 'scarf'}[i] for i in used]
        remap = {i: len(base) + k for k, i in enumerate(used)}
        keep = bool(regions)
        regions = base + names
        for p in o.data.polygons:
            p.material_index = remap.get(p.material_index, p.material_index if keep else 0)
    # facet=False: khong rai mat sang (luoi Toolbox day tam giac -> mat sang ngau nhien trong nhu qua thong)
    use_facet = opts.get('facet', True)
    facet = lambda p: 1 if use_facet and p.normal.x > .3 and p.normal.y < -.2 else 0  # noqa: E731
    if regions:  # band/plate: mau phang rieng (opts band=..., plate=...); mat lop da dau them vao co material_index 0 = toc
        cls = [regions[p.material_index] if p.material_index < len(regions) else 'hair' for p in o.data.polygons]
        extra = [n for n in dict.fromkeys(regions) if n != 'hair']
        cols = [col, lighter(col, opts.get('hi', 2.2))] + [tuple(opts.get(n, (.6, .62, .66))) for n in extra]
        o = finish_hair(o, rig, cols, facet_rule=lambda p: facet(p) if cls[p.index] == 'hair' else 2 + extra.index(cls[p.index]))
    else:
        o = finish_hair(o, rig, [col, lighter(col, opts.get('hi', 2.2))], facet_rule=facet)
    if opts.get('decimate'):  # giam tam giac (Roblox MeshPart toi da 20k tam giac): opts decimate = ti le giu lai
        o.select_set(True); bpy.context.view_layer.objects.active = o
        dm = o.modifiers.new('Decimate', 'DECIMATE'); dm.ratio = opts['decimate']
        bpy.ops.object.modifier_move_to_index(modifier='Decimate', index=0)
        bpy.ops.object.modifier_apply(modifier='Decimate')
        print('HAIR_DECIMATE', KEY, len(o.data.polygons), flush=True)
    if opts.get('smooth'):  # do bong muot thay vi tung mat phang (bang tran / kinh 3D giu mat phang cho canh sac)
        for p in o.data.polygons:
            p.use_smooth = not (regions and (cls[p.index] == 'ken' or (hb or bd or gg) and cls[p.index] in ('band', 'plate', 'lens')))  # ken = kenseikan Byakuo, giu canh gap
    return o


def add_headband(bm, body, hb):
    """Bang tran 3D (Kakashe): dai vai vong quanh dau tu z0 toi z1 + tam kim loai tron phia truoc (khong ky hieu).
    Ban tia ngang tu truc dau ra be mat dau R6 roi day ra ngoai -> om theo dang dau. Mat moi: material_index 100 vai / 101 tam."""
    from mathutils.bvhtree import BVHTree
    hg = body.vertex_groups['Head'].index
    hv = {v.index for v in body.data.vertices if any(g.group == hg and g.weight > .5 for g in v.groups)}
    pts = [body.matrix_world @ v.co for v in body.data.vertices]
    bvh = BVHTree.FromPolygons(pts, [list(p.vertices) for p in body.data.polygons if all(i in hv for i in p.vertices)])
    # on_hair: bang nam TREN mat ngoai toc (toc xu day nhu Usop) -> ban tia tu ngoai vao, lay cho xa truc hon giua toc va dau
    hbvh = BVHTree.FromBMesh(bm) if hb.get('on_hair') else None

    def surf(a, z, push):  # a = 0 -> chinh dien (-Y)
        d = Vector((math.sin(a), -math.cos(a), 0))
        hit = bvh.ray_cast(Vector((0, 0, z)), d, 3)[0]
        base = hit if hit is not None else Vector((0, 0, z)) + d * .6
        if hbvh:
            h2 = hbvh.ray_cast(Vector((0, 0, z)) + d * 3, -d, 3)[0]
            if h2 is not None and h2.xy.length > base.xy.length:
                base = Vector((h2.x, h2.y, z)) - d * hb.get('sink', .02)
        return base + d * push

    def slab(a0, a1, za, zb, pin, pout, na, nz, mi, wrap):
        cols = na if wrap else na + 1
        g = {}
        for side, p in (('i', pin), ('o', pout)):
            for i in range(nz + 1):
                for j in range(cols):
                    g[side, i, j] = bm.verts.new(surf(a0 + (a1 - a0) * j / na, za + (zb - za) * i / nz, p))

        def quad(vs):
            bm.faces.new(vs).material_index = mi
        for j in range(na):
            j2 = (j + 1) % cols
            for i in range(nz):
                quad([g['o', i, j], g['o', i, j2], g['o', i + 1, j2], g['o', i + 1, j]])
                quad([g['i', i, j], g['i', i + 1, j], g['i', i + 1, j2], g['i', i, j2]])
            quad([g['i', 0, j], g['i', 0, j2], g['o', 0, j2], g['o', 0, j]])
            quad([g['o', nz, j], g['o', nz, j2], g['i', nz, j2], g['i', nz, j]])
        if not wrap:
            for i in range(nz):
                quad([g['i', i, 0], g['o', i, 0], g['o', i + 1, 0], g['i', i + 1, 0]])
                quad([g['o', i, na], g['i', i, na], g['i', i + 1, na], g['o', i + 1, na]])
    z0, z1, t = hb.get('z0', 2.72), hb.get('z1', 3.02), hb.get('thick', .04)
    slab(0, math.tau, z0, z1, .004, .004 + t, 48, 4, 100, True)
    w, m = hb.get('plate_w', .62), hb.get('plate_m', .045)  # nua goc tam (rad), le tren/duoi
    slab(-w, w, z0 + m, z1 - m, .004 + t - .01, .004 + t + hb.get('plate_t', .03), 12, 3, 101, False)
    lens = hb.get('lens')  # kinh tron (Usop): dia kinh mau 'lens' trong vanh tam kim loai, chinh giua truoc
    if lens:
        zc = (z0 + z1) / 2; c = surf(0, zc, .004 + t + hb.get('plate_t', .03)); n = 20
        ring = [bm.verts.new(c + Vector((math.cos(math.tau * k / n) * lens, 0, math.sin(math.tau * k / n) * lens))) for k in range(n)]
        front = [bm.verts.new(v.co + Vector((0, -.025, 0))) for v in ring]
        bm.faces.new(front).material_index = 102
        for k in range(n):
            bm.faces.new([ring[k], ring[(k + 1) % n], front[(k + 1) % n], front[k]]).material_index = 101


def add_bandana(bm, body, bd):
    """Mu bandana om toc (Usop): mat cong phu phan tren toc xu, tu vanh (thap o sau, cao o tran) len dinh, day ra theo
    MAT NGOAI toc (ban tia tu ngoai vao) -> phong theo khoi toc; vanh gap vao trong. + 2 kinh tron tren dinh-truoc.
    bd: cz (tam), off (day ra khoi toc), rim_front/rim_back (do cao vanh, do), goggles=dict(a=nua goc ngang rad, e=do cao do, r, depth).
    material_index 103 = vai mu, 101 = vanh kinh, 102 = mat kinh."""
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromBMesh(bm)
    C = Vector((0, 0, bd.get('cz', 2.55)))
    off = bd.get('off', .04)
    el_f, el_b = math.radians(bd.get('rim_front', 18)), math.radians(bd.get('rim_back', 0))
    na, ne = 48, 12

    def dirv(a, e):  # a = 0 -> chinh dien (-Y)
        return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))

    # bo mat toc nam duoi mu (cao hon vanh + bien) -> khong con gai toc dam xuyen qua vai
    cut = []
    for f in bm.faces:
        q = f.calc_center_median() - C
        if f.material_index < 100 and q.length > 1e-6:
            a = math.atan2(q.x, -q.y); e = math.asin(max(-1.0, min(1.0, q.z / q.length)))
            if e > el_b + (el_f - el_b) * (1 + math.cos(a)) / 2 + math.radians(bd.get('cut_margin', 6)):
                cut.append(f)
    bmesh.ops.delete(bm, geom=cut, context='FACES')

    def pt(a, e, extra=0.0):
        d = dirv(a, e)
        h = tree.ray_cast(C + d * 3, -d, 3)[0]
        return (h if h is not None else C + d * .62) + d * (off + extra)
    rings = []
    for i in range(ne):
        row = []
        for j in range(na):
            a = math.tau * j / na
            rim = el_b + (el_f - el_b) * (1 + math.cos(a)) / 2
            row.append(bm.verts.new(pt(a, rim + (math.radians(88) - rim) * i / ne)))
        rings.append(row)
    top = bm.verts.new(pt(0, math.pi / 2))
    for i in range(ne - 1):
        for j in range(na):
            j2 = (j + 1) % na
            bm.faces.new([rings[i][j], rings[i][j2], rings[i + 1][j2], rings[i + 1][j]]).material_index = 103
    for j in range(na):
        bm.faces.new([rings[-1][j], rings[-1][(j + 1) % na], top]).material_index = 103
    inner = []
    for j in range(na):  # vanh gap vao trong (nhin tu duoi khong thay ho)
        d = (rings[0][j].co - C).normalized()
        inner.append(bm.verts.new(rings[0][j].co - d * (off + .05)))
    for j in range(na):
        j2 = (j + 1) % na
        bm.faces.new([rings[0][j], inner[j], inner[j2], rings[0][j2]]).material_index = 103
    if bd.get('goggles'):
        add_goggles(bm, bd['goggles'], C, off)


def add_goggles(bm, g, C=None, off=0.0):
    """2 kinh bao ho tron dat len be mat hien co (mu/toc) theo tia tu ngoai vao. g: a (nua goc ngang, rad), e (do cao, do),
    r, depth, cz (tam ban tia), lift (day them ra khoi be mat). material_index 101 = vanh kinh, 102 = mat kinh."""
    from mathutils.bvhtree import BVHTree
    tree = BVHTree.FromBMesh(bm)
    C = C if C is not None else Vector((g.get('cx', 0), g.get('cy', 0), g.get('cz', 2.55)))

    def dirv(a, e):
        return Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    for a in (g.get('a', .4), -g.get('a', .4)):
        e = math.radians(g.get('e', 50)); n = dirv(a, e)
        h = tree.ray_cast(C + n * 3, -n, 3)[0]
        c = (h if h is not None else C + n * .62) + n * (off - .01 + g.get('lift', 0))
        r = g.get('r', .12); dep = g.get('depth', .06)
        u = n.cross(Vector((0, 0, 1))).normalized(); v = n.cross(u).normalized()
        k = 16
        circ = [u * math.cos(math.tau * t / k) + v * math.sin(math.tau * t / k) for t in range(k)]
        back = [bm.verts.new(c + w * r) for w in circ]
        front = [bm.verts.new(c + n * dep + w * r) for w in circ]
        lens = [bm.verts.new(c + n * dep + w * r * .72) for w in circ]
        fs = [bm.faces.new(list(reversed(back)))]
        for t in range(k):
            t2 = (t + 1) % k
            fs.append(bm.faces.new([back[t], back[t2], front[t2], front[t]]))
            fs.append(bm.faces.new([front[t], front[t2], lens[t2], lens[t]]))
        for f in fs:
            f.material_index = 101
        disc = bm.faces.new(lens); disc.material_index = 102
        bmesh.ops.recalc_face_normals(bm, faces=fs + [disc])


def hair_mesh(rig, name):
    me = bpy.data.meshes.new(name + 'Geometry')
    o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o)
    return o


def hair_dome(rig, body, color):
    """Khoi ngoc tim kieu Frezza: 1 khoi bau duc nhan, nho len giua, chay doc tu tran qua dinh xuong sau gay;
    hai ben dau van de da trang. Dung tia ban tu tam dau len be mat dau R6 roi day ra theo phap tuyen."""
    from mathutils.bvhtree import BVHTree
    hg = body.vertex_groups['Head'].index
    hv = {v.index for v in body.data.vertices if any(g.group == hg and g.weight > .5 for g in v.groups)}
    pts = [body.matrix_world @ v.co for v in body.data.vertices]
    polys = [list(p.vertices) for p in body.data.polygons if all(i in hv for i in p.vertices)]
    bvh = BVHTree.FromPolygons(pts, polys)
    C = Vector((0, 0, 2.5))
    a_c, a_r, b_r, H = math.radians(4), math.radians(66), math.radians(31), .17
    rings, segs = 10, 32
    verts, faces, ring_of = [], [], []

    def surf(r, phi):
        al = a_c + a_r * r * math.cos(phi); be = b_r * r * math.sin(phi)
        d = Vector((math.sin(be), math.sin(al) * math.cos(be), math.cos(al) * math.cos(be))).normalized()
        hit, n, _, _ = bvh.ray_cast(C, d, 3)
        if hit is None:
            hit, n = C + d * .62, d
        out = (n.normalized() + (hit - C).normalized()).normalized()
        return hit + out * (.012 + H * (1 - r * r) ** .55)
    verts.append(tuple(surf(0, 0))); ring_of.append(0)
    for i in range(1, rings + 1):
        r = i / rings
        for j in range(segs):
            verts.append(tuple(surf(r, math.tau * j / segs))); ring_of.append(r)
    for j in range(segs):
        faces.append((0, 1 + j, 1 + (j + 1) % segs))
    for i in range(1, rings):
        o0, o1 = 1 + (i - 1) * segs, 1 + i * segs
        for j in range(segs):
            faces.append((o0 + j, o1 + j, o1 + (j + 1) % segs, o0 + (j + 1) % segs))
    me = bpy.data.meshes.new(KEY + '_HairGeometry'); me.from_pydata(verts, [], faces); me.update()
    o = bpy.data.objects.new(KEY + '_Hair', me); bpy.context.collection.objects.link(o)

    def rule(p):
        rr = sum(ring_of[i] for i in p.vertices) / len(p.vertices)
        c = sum((o.data.vertices[i].co for i in p.vertices), Vector()) / len(p.vertices)
        return 1 if rr < .42 and c.y < .25 else 0  # vet sang o giua phia truoc nhu ngoc bong
    o = finish_hair(o, rig, [color, lighter(color, 1.75)], facet_rule=rule)
    for p in o.data.polygons:
        p.use_smooth = True
    return o


def tube(points_list, r0, r1, nr=10, ns=8):
    """Ong cong (nhieu doan bezier bac 3 noi nhau), ban kinh giam tu r0 -> r1. Tra ve verts, faces."""
    segs = [[Vector(p) for p in seg] for seg in points_list]

    def bez(ps, t):
        return ps[0] * (1 - t) ** 3 + ps[1] * 3 * t * (1 - t) ** 2 + ps[2] * 3 * t * t * (1 - t) + ps[3] * t ** 3
    pts = []
    for k, ps in enumerate(segs):
        for i in range(nr + (1 if k == len(segs) - 1 else 0)):
            pts.append(bez(ps, i / nr))
    verts, faces = [], []
    n = len(pts)
    for i, c in enumerate(pts):
        d = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized()
        a = d.cross(Vector((0, 0, 1)))
        a = (a if a.length > 1e-4 else d.cross(Vector((1, 0, 0)))).normalized(); b = d.cross(a).normalized()
        t = i / (n - 1); r = r0 + (r1 - r0) * t ** .8
        for j in range(ns):
            q = math.tau * j / ns; verts.append(tuple(c + a * math.cos(q) * r + b * math.sin(q) * r))
    for i in range(n - 1):
        for j in range(ns):
            faces.append((i * ns + j, i * ns + (j + 1) % ns, (i + 1) * ns + (j + 1) % ns, (i + 1) * ns + j))
    faces.append(tuple((n - 1) * ns + j for j in range(ns)))
    faces.append(tuple(reversed(range(ns))))
    return verts, faces


def build_tail(rig, spec):
    """Duoi (Frezza): ong cong tu xuong cut ra sau, vong xuong dat sang ben; gan vao xuong Torso."""
    verts, faces = tube(spec['path'], spec.get('r0', .24), spec.get('r1', .05))
    me = bpy.data.meshes.new(KEY + '_TailGeometry'); me.from_pydata(verts, [], faces); me.update()
    o = bpy.data.objects.new(KEY + '_Tail', me); bpy.context.collection.objects.link(o)
    col = tuple(spec.get('color', FLAT['hand']))
    o.data.materials.append(base.mat('Goko_TailSkin', color=col))
    o.data.materials.append(base.mat('Goko_TailShade', color=darker(col, .78)))
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces)); bm.to_mesh(me); bm.free()
    for p in me.polygons:
        p.use_smooth = True
        p.material_index = 1 if p.normal.z < -.35 else 0
    me.uv_layers.new(name='TailUV')
    vg = o.vertex_groups.new(name='Torso'); vg.add(list(range(len(me.vertices))), 1, 'REPLACE')
    o.parent = rig; o.matrix_world = Matrix.Identity(4)
    mod = o.modifiers.new('R6_TorsoSkin', 'ARMATURE'); mod.object = rig
    return o


def build_nose(rig, spec):
    """Mui dai 3D (Usop): ong thon nhe tu giua mat chia thang ra truoc (-Y), dau mui tron; gan vao xuong Head.
    spec: base (x, y, z) goc mui tren mat, len (do dai ra truoc), r0/r1 ban kinh goc/ngon, lift (ngon hoi vong len), color (linear)."""
    p0 = Vector(spec.get('base', (0, -.55, 2.42))); L = spec.get('len', .55); up = spec.get('lift', .03)
    path = [[p0, p0 + Vector((0, -L * .35, up * .2)), p0 + Vector((0, -L * .7, up * .6)), p0 + Vector((0, -L, up))]]
    r0, r1 = spec.get('r0', .085), spec.get('r1', .06)
    verts, faces = tube(path, r0, r1, nr=8, ns=12)
    faces = faces[:-2] + [tuple(reversed(range(12)))]  # bo nap phang o ngon, thay bang chom tron
    tip = p0 + Vector((0, -L, up)); ring = len(verts) - 12
    for k in (1, 2):
        rr = r1 * math.cos(k * math.pi / 6); off = r1 * math.sin(k * math.pi / 6)
        for j in range(12):
            q = math.tau * j / 12; verts.append(tuple(tip + Vector((math.cos(q) * rr, -off, math.sin(q) * rr))))
        b = ring + (k - 1) * 12 if k > 1 else ring; nb = len(verts) - 12
        for j in range(12):
            faces.append((b + j, b + (j + 1) % 12, nb + (j + 1) % 12, nb + j))
    verts.append(tuple(tip + Vector((0, -r1, 0)))); c = len(verts) - 1; last = c - 12
    for j in range(12):
        faces.append((last + j, last + (j + 1) % 12, c))
    me = bpy.data.meshes.new(KEY + '_NoseGeometry'); me.from_pydata(verts, [], faces); me.update()
    o = bpy.data.objects.new(KEY + '_Nose', me); bpy.context.collection.objects.link(o)
    col = tuple(spec.get('color', FLAT['hand']))
    o.data.materials.append(base.mat('Goko_NoseSkin', color=col))
    o.data.materials.append(base.mat('Goko_NoseShade', color=darker(col, .8)))
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces)); bm.to_mesh(me); bm.free()
    for p in me.polygons:
        p.use_smooth = True
        p.material_index = 1 if p.normal.z < -.5 else 0
    me.uv_layers.new(name='NoseUV')
    vg = o.vertex_groups.new(name='Head'); vg.add(list(range(len(me.vertices))), 1, 'REPLACE')
    o.parent = rig; o.matrix_world = Matrix.Identity(4)
    mod = o.modifiers.new('R6_HeadSkin', 'ARMATURE'); mod.object = rig
    return o


def build_gourd(rig, spec):
    """Ho lo cat (Gara) deo sau lung: khoi tien low-poly (bau duoi, co, bau tren, nut go) + dai xanh.
    Dat ten KEY_Tail de pipeline R15/cast coi nhu khuc phu gan than (giong duoi Frezza)."""
    prof = [(0, 0), (.04, .24), (.17, .42), (.38, .5), (.6, .45), (.76, .3), (.86, .17), (.95, .2), (1.07, .27),
            (1.2, .24), (1.29, .13), (1.29, .085), (1.42, .085), (1.44, 0)]
    seg, sc = 14, spec.get('scale', 1.0)
    verts, faces = [], []
    for z, r in prof:
        for j in range(seg):
            a = math.tau * j / seg
            verts.append((r * math.cos(a) * sc, r * math.sin(a) * sc, z * sc))
    n = len(prof)
    for i in range(n - 1):
        for j in range(seg):
            faces.append((i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j))
    tilt = Matrix.Rotation(math.radians(spec.get('tilt', 12)), 4, 'Y') @ Matrix.Rotation(math.radians(-8), 4, 'X')
    loc = Matrix.Translation(Vector(spec.get('pos', (.15, .95, .9))))
    me = bpy.data.meshes.new(KEY + '_TailGeometry'); me.from_pydata(verts, [], faces); me.update()
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-5)
    bmesh.ops.transform(bm, matrix=loc @ tilt, verts=list(bm.verts))
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces)); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(KEY + '_Tail', me); bpy.context.collection.objects.link(o)
    tan = tuple(spec.get('color', (.8, .62, .4)))
    for name, col in (('Goko_TailSkin', tan), ('Goko_TailShade', darker(tan, .72)), ('Goko_TailBand', tuple(spec.get('band', (.22, .3, .5)))),
                      ('Goko_TailCork', tuple(spec.get('cork', (.55, .36, .2))))):
        me.materials.append(base.mat(name, color=col))
    inv = (loc @ tilt).inverted()
    for p in me.polygons:
        z = (inv @ p.center).z / sc
        p.use_smooth = False
        p.material_index = 3 if z > 1.28 else 2 if .44 < z < .55 else 1 if p.normal.z < -.35 else 0
    me.uv_layers.new(name='TailUV')
    vg = o.vertex_groups.new(name='Torso'); vg.add(list(range(len(me.vertices))), 1, 'REPLACE')
    o.parent = rig; o.matrix_world = Matrix.Identity(4)
    mod = o.modifiers.new('R6_TorsoSkin', 'ARMATURE'); mod.object = rig
    return o


def hair_turban(rig, body, color, band):
    o = hair_mesh(rig, KEY + '_Hair')
    bm = bmesh.new()
    faces = head_shell(body, bm, lift=.06, scale=1.1, stretch=1.5, hem=lambda q: 2.66 + .08 * max(0, q.y / .6))
    roundify(bm.verts, Vector((0, 0, 2.62)), .86, 2.95, 3.45)
    bm.to_mesh(o.data); bm.free()
    def band_rule(p):  # dai tim quanh chan khan, chay vong ra ca phia sau (chan khan sau gay cao hon)
        c = sum((o.data.vertices[i].co for i in p.vertices), Vector()) / len(p.vertices)
        return 1 if c.z < 2.86 + .14 * max(0, c.y / .6) else 0
    if not CFG.get('antennae', False):  # doi khan thi khong con rau loi ra
        return finish_hair(o, rig, [color, band], facet_rule=band_rule)
    # 2 rau tren tran (cong ra truoc)
    verts, fs = [], []

    def lock(control, width):
        ps = [Vector(p) for p in control]; nr, ns = 8, 6

        def bez(t):
            return ps[0] * (1 - t) ** 3 + ps[1] * 3 * t * (1 - t) ** 2 + ps[2] * 3 * t * t * (1 - t) + ps[3] * t ** 3
        off = len(verts)
        for i in range(nr + 1):
            t = i / nr; c = bez(t); d = (bez(min(1, t + .001)) - bez(max(0, t - .001))).normalized()
            a = d.cross(Vector((0, 1, 0))).normalized(); b = d.cross(a).normalized()
            r = width * (1 - .7 * t)
            for j in range(ns):
                q = math.tau * j / ns; verts.append(tuple(c + a * math.cos(q) * r + b * math.sin(q) * r))
        for i in range(nr):
            for j in range(ns):
                fs.append((off + i * ns + j, off + i * ns + (j + 1) % ns, off + (i + 1) * ns + (j + 1) % ns, off + (i + 1) * ns + j))
        fs.append(tuple(off + nr * ns + j for j in range(ns)))
    for s in (-1, 1):
        lock([(s * .16, -.5, 3.2), (s * .2, -.66, 3.45), (s * .26, -.8, 3.55), (s * .3, -.9, 3.5)], .045)
    m2 = bpy.data.meshes.new('antennae'); m2.from_pydata(verts, [], fs); m2.update()
    bm = bmesh.new(); bm.from_mesh(o.data); bm.from_mesh(m2); bm.to_mesh(o.data); bm.free()
    bpy.data.meshes.remove(m2)
    skin = tuple(FLAT['hand'])
    nv_turban = len(o.data.vertices) - len(verts)

    def rule(p):
        if p.vertices[0] >= nv_turban:
            return 2  # rau = mau da
        z = sum(o.data.vertices[i].co.z for i in p.vertices) / len(p.vertices)
        return 1 if z < 2.86 else 0  # dai mau quanh chan khan
    return finish_hair(o, rig, [color, band, skin], facet_rule=rule)


def hair_blend(rig, path, name):
    """Toc da duoc owner chinh tay trong Blender (luu rieng 1 file): giu nguyen luoi + vat lieu atlas, chi gan lai vao rig."""
    with bpy.data.libraries.load(str(path)) as (src, dst):
        dst.objects = [name]
    o = dst.objects[0]; bpy.context.collection.objects.link(o)
    o.name = KEY + '_Hair'
    world = o.matrix_world.copy(); o.parent = rig; o.matrix_world = world
    o.modifiers.clear(); mod = o.modifiers.new('R6_HeadSkin', 'ARMATURE'); mod.object = rig
    o.vertex_groups.clear(); vg = o.vertex_groups.new(name='Head'); vg.add(list(range(len(o.data.vertices))), 1, 'REPLACE')
    img = mat_image(o.data.materials[0])
    if img:  # giu file anh atlas toc trong textures/ cho Manifest
        img.filepath_raw = str(OUT / 'textures' / (KEY + '_HairAtlas.png')); img.file_format = 'PNG'; img.save()
    o['prebaked'] = True
    return o


def build_model(rig, spec):
    """Mo hinh nguyen bo da xu ly san o toa do R6 (Igrys v3, tools/art/igris_model_prep.py): gan xuong theo vung vi tri."""
    bpy.ops.wm.obj_import(filepath=str(spec['obj']), forward_axis='Y', up_axis='Z')
    o = bpy.context.selected_objects[0]
    nm = KEY + '_' + spec.get('name', 'Model')  # 'Model' = thay toan than (Studio an <Key>_Body); ten khac = phu kien giu than
    o.name = nm; o.data.name = nm + 'Geometry'
    o.data.materials.clear(); o.data.materials.append(base.mat(nm + 'Mat', image=spec['tex']))
    groups = {g: o.vertex_groups.new(name=g) for g in ('Torso', 'Head', 'Left Arm', 'Right Arm', 'Left Leg', 'Right Leg')}
    side = lambda x, a, b: a if x > 0 else b  # noqa: E731  (+X = Left)
    buckets = {g: [] for g in groups}
    hz = spec.get('head_z')  # Sello v3 (Cell): tren hz = mu/mao -> Head, duoi = canh -> Torso
    for v in o.data.vertices:
        p = o.matrix_world @ v.co
        if hz is not None:
            g = 'Head' if p.z > hz else 'Torso'
        elif p.z > 1.93 and abs(p.x) < .95:
            g = 'Head'
        elif abs(p.x) > 1.0 and p.z > -.25 and p.y < .62:
            g = side(p.x, 'Left Arm', 'Right Arm')
        elif p.z < 0 and abs(p.x) <= 1.0 and p.y < .6:
            g = side(p.x, 'Left Leg', 'Right Leg')
        else:
            g = 'Torso'  # than, ao choang, duoi chum long sau lung
        buckets[g].append(v.index)
    for g, ids in buckets.items():
        groups[g].add(ids, 1.0, 'REPLACE')
    print('MODEL_WEIGHTS', KEY, {g: len(i) for g, i in buckets.items()}, len(o.data.polygons), 'faces', flush=True)
    for p in o.data.polygons:
        p.use_smooth = True
    o.parent = rig; o.matrix_world = Matrix.Identity(4)
    mod = o.modifiers.new('R6_Skin', 'ARMATURE'); mod.object = rig
    return o


def build_prop(rig, spec):
    """Vat cam tay (kiem Igris, tools/art/igris_sword_prep.py): obj truc dai +Y (chuoi -> mui), don vi spec['unit'];
    tam chuoi (dinh co y trong spec['grip_y']) dat tai spec['grip'] (toa do R6), mui chi xuong dat nghieng ra ngoai spec['angle'] do;
    mat luoi huong ra truoc. Gan xuong spec['bone']."""
    bpy.ops.wm.obj_import(filepath=str(spec['obj']), forward_axis='Y', up_axis='Z')
    o = bpy.context.selected_objects[0]
    o.name = KEY + '_' + spec.get('name', 'Prop'); o.data.name = o.name + 'Geometry'
    o.data.materials.clear(); o.data.materials.append(base.mat(o.name + 'Mat', image=spec['tex']))
    u = spec.get('unit', 1.0); y0, y1 = spec['grip_y']
    hv = [v.co for v in o.data.vertices if y0 <= v.co.y <= y1]
    c = sum(hv, Vector()) / len(hv)
    a = math.radians(spec.get('angle', 30)); side = -1 if spec.get('bone') == 'Right Arm' else 1
    up = 1 if spec.get('up') else -1                              # up: luoi chi len (cam ngang hong, mui len cao ngang dau)
    d = Vector((side * math.sin(a), 0, up * math.cos(a)))       # huong chuoi -> mui
    w = Vector((math.cos(a), 0, -up * side * math.sin(a)))
    t = w.cross(d)                                               # be day luoi -> truc Y (truoc/sau)
    if spec.get('lean'):                                         # nghieng mui ra truoc (do)
        rx = Matrix.Rotation(math.radians(spec['lean']), 3, 'X'); d, w, t = rx @ d, rx @ w, rx @ t
    if spec.get('drag'):  # keo le phia sau (Igris): luoi chi ra SAU (+Y) va xuong, mui cham dat z = drag['tip_z']; mat luoi huong sang ben
        dg = spec['drag']; s0 = u * spec.get('scale', 1.0)
        reach = (max(v.co.y for v in o.data.vertices) - c.y) * s0          # chuoi -> mui (stud)
        sn = max(-1.0, min(1.0, (spec['grip'][2] - dg['tip_z']) / reach)); hz = math.sqrt(1 - sn * sn)
        out = dg.get('out', .15)
        d = Vector((side * out * hz, math.sqrt(1 - out * out) * hz, -sn)).normalized()
        w = d.cross(Vector((1, 0, 0))).normalized()                  # be ngang luoi ~ dung (canh tren / canh duoi)
        t = w.cross(d)
    bone = spec.get('bone', 'Right Arm'); steps = (CFG.get('pose') or {}).get(bone)
    posed = spec.get('posed') and steps
    if posed:  # cam theo dang tay da xoay (CFG['pose'], giong DevArrange POSE): dat kiem trong khong gian da xoay roi dua nguoc ve tu the nghi
        import r6_pose
        G = r6_pose.to_posed(rig, bone, steps, spec['grip'])
        d = Vector(spec['posed']['dir']).normalized()
        t = Vector(spec['posed'].get('face', (0, -1, 0)))                 # mat luoi huong ve phia nay (mac dinh: ra truoc)
        t = (t - d * t.dot(d)).normalized(); w = t.cross(d)
        t = w.cross(d)
    else:
        G = Vector(spec['grip'])
    M = Matrix((w, d, t)).transposed()
    s = u * spec.get('scale', 1.0)
    for v in o.data.vertices:
        v.co = G + M @ ((v.co - c) * s)
    if spec.get('ribbons'):  # dai bong toi rach rua buong xuong tu chan kiem (Jinwu Shadow), dung o mau toi 'grip' cua texture kiem
        guard = G + d * (spec['ribbons'].get('at', .95) - c.y) * s
        rnd = __import__('random').Random(159)
        bm = bmesh.new(); bm.from_mesh(o.data)
        uvl = bm.loops.layers.uv.active
        for i in range(spec['ribbons'].get('n', 4)):
            p0 = guard + Vector((rnd.uniform(-.08, .08), rnd.uniform(-.08, .08), -.02))
            ln = rnd.uniform(1.1, 1.9)
            p3 = p0 + Vector((rnd.uniform(-.35, .35), rnd.uniform(.1, .5), -ln))
            p1 = p0 + Vector((rnd.uniform(-.2, .2), .15, -ln * .3)); p2 = p3 + Vector((rnd.uniform(-.25, .25), -.1, ln * .35))
            vs, fs = tube([[p0, p1, p2, p3]], rnd.uniform(.05, .08), .006, nr=12, ns=5)
            nv = [bm.verts.new(v) for v in vs]
            for f in fs:
                try:
                    bf = bm.faces.new([nv[j] for j in f])
                    for l in bf.loops:
                        l[uvl].uv = spec['ribbons'].get('uv', (.25, .25))
                except ValueError:
                    pass
        bm.to_mesh(o.data); bm.free()
    if posed:
        for v in o.data.vertices:
            v.co = r6_pose.to_rest(rig, bone, steps, v.co)
    o.matrix_world = Matrix.Identity(4)
    vg = o.vertex_groups.new(name=spec.get('bone', 'Right Arm')); vg.add(list(range(len(o.data.vertices))), 1.0, 'REPLACE')
    o.parent = rig; o.matrix_world = Matrix.Identity(4)
    mod = o.modifiers.new('R6_Skin', 'ARMATURE'); mod.object = rig
    zs = [v.co.z for v in o.data.vertices]
    print('PROP', KEY, o.name, len(o.data.polygons), 'faces', 'z', round(min(zs), 2), round(max(zs), 2), flush=True)
    return o


def build_hair(rig, body):
    h = CFG['hair']
    if h[0] == 'blend':
        return hair_blend(rig, h[1], h[2])
    if h[0] == 'obj':
        return hair_obj(rig, body, h[1], h[2])
    if h[0] == 'dome':
        return hair_dome(rig, body, h[1])
    if h[0] == 'turban':
        return hair_turban(rig, body, h[1], h[2])
    return None


# ---------------------------------------------------------------- atlas (giong goko_atlas_v7)
S, G, SWATCH = 1024, 3, 32
TILES = {
    'Goko_Face_Ink': (0, 512, 512, 512), 'Goko_Outfit_Ink': (512, 512, 512, 512),
    'Goko_Torso_top_SharedEdges': (0, 320, 384, 192), 'Goko_Torso_bottom_SharedEdges': (0, 128, 384, 192),
    'Goko_Torso_left_SharedEdges': (384, 128, 192, 384), 'Goko_Torso_right_SharedEdges': (576, 128, 192, 384),
}


def to_srgb(c):
    c = max(0.0, min(1.0, c))
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def mat_image(m):
    for n in m.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image:
            return n.image


def pixels_of(img, w, h):
    tmp = img.copy(); tmp.scale(w, h)
    a = np.array(tmp.pixels[:], dtype=np.float32).reshape(h, w, 4); bpy.data.images.remove(tmp)
    return a


def bake_atlas(obj, name, size, tiles, swatch_origin):
    me = obj.data
    atlas = np.zeros((size[1], size[0], 4), dtype=np.float32); atlas[..., 3] = 1
    rects = {}; sx, sy = swatch_origin
    used = {p.material_index for p in me.polygons}
    for i, m in enumerate(me.materials):
        if i not in used:
            continue
        img = mat_image(m)
        if img and m.name in tiles:
            x0, y0, w, h = tiles[m.name]
            atlas[y0:y0 + h, x0:x0 + w] = pixels_of(img, w, h)
            atlas[y0 + G:y0 + h - G, x0 + G:x0 + w - G] = pixels_of(img, w - 2 * G, h - 2 * G)
            rects[i] = ('tile', (x0 + G) / size[0], (y0 + G) / size[1], (w - 2 * G) / size[0], (h - 2 * G) / size[1])
        else:
            b = m.node_tree.nodes.get('Principled BSDF')
            c = tuple(to_srgb(x) for x in b.inputs['Base Color'].default_value[:3]) + (1.0,)
            atlas[sy:sy + SWATCH, sx:sx + SWATCH] = c
            rects[i] = ('flat', (sx + SWATCH / 2) / size[0], (sy + SWATCH / 2) / size[1])
            sx += SWATCH + 8
            if sx + SWATCH > size[0]:
                sx, sy = swatch_origin[0], sy + SWATCH + 8
    uv = me.uv_layers.active
    for p in me.polygons:
        r = rects[p.material_index]
        for li in p.loop_indices:
            if r[0] == 'tile':
                u, v = uv.data[li].uv; uv.data[li].uv = (r[1] + u * r[3], r[2] + v * r[4])
            else:
                uv.data[li].uv = (r[1], r[2])
    img = bpy.data.images.new(name, size[0], size[1])
    img.pixels = atlas.ravel(); img.filepath_raw = str(OUT / 'textures' / (name + '.png')); img.file_format = 'PNG'; img.save()
    mat = bpy.data.materials.new(name); mat.use_nodes = True
    tex = mat.node_tree.nodes.new('ShaderNodeTexImage'); tex.image = img; tex.extension = 'EXTEND'
    bsdf = mat.node_tree.nodes['Principled BSDF']; bsdf.inputs['Roughness'].default_value = .8
    mat.node_tree.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    me.materials.clear(); me.materials.append(mat)
    for p in me.polygons:
        p.material_index = 0


def shot(name, eye, target, scale, res=(700, 800)):
    sc = bpy.context.scene; cam = sc.camera
    cam.location = eye; cam.rotation_euler = (Vector(target) - cam.location).to_track_quat('-Z', 'Y').to_euler(); cam.data.ortho_scale = scale
    sc.render.resolution_x, sc.render.resolution_y = res; sc.render.filepath = str(OUT / 'review' / (name + '.png'))
    bpy.ops.render.render(write_still=True)


def main():
    (OUT / 'textures').mkdir(parents=True, exist_ok=True); (OUT / 'review').mkdir(exist_ok=True)
    v3.TEX = WORK; base.TEX = WORK; base.OUT = OUT
    base.texture_body = texture_body
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.fbx(filepath=str(base.SOURCE))
    ob = next(o for o in bpy.context.scene.objects if o.type == 'MESH'); rig = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
    before = base.body_fingerprint(ob)
    ob.name = KEY + '_Body'; rig.name = KEY + '_R6_Rig'
    texture_body(ob)
    for m in list(bpy.data.materials):
        if not m.users:
            bpy.data.materials.remove(m)
    for img in list(bpy.data.images):
        if not img.users and img.source == 'FILE':
            bpy.data.images.remove(img)
    assert base.body_fingerprint(ob) == before, 'Body geometry or skin changed'
    hair = build_hair(rig, ob)
    tail = build_tail(rig, CFG['tail']) if CFG.get('tail') else build_gourd(rig, CFG['gourd']) if CFG.get('gourd') else None
    nose = build_nose(rig, CFG['nose']) if CFG.get('nose') else None
    model = build_model(rig, CFG['model']) if CFG.get('model') else None
    prop = build_prop(rig, CFG['prop']) if CFG.get('prop') else None
    armor = None
    if CFG.get('armor'):  # giap 3D (Igrys): giap vai, dai, ao choang, chum long, V tren mu - tools/art/igris_armor.py
        from igris_armor import build_armor
        armor = build_armor(rig, hair, CFG['armor'], KEY, base.mat, tube)
    gear = {}
    if CFG.get('gear'):  # do 3D rieng tung nhan vat (Jinwu Shadow: ao khoac dai + Beru) - tools/art/jinwu_shadow_gear.py
        build_gear = __import__(CFG['gear'].get('module', 'jinwu_shadow_gear')).build_gear  # villain_db_gear: sung/mao/rau phan dien
        gear = build_gear(rig, CFG['gear'], KEY, base.mat)
    cam = base.stage()
    bake_atlas(ob, KEY + '_Atlas', (S, S), TILES, (800, 448))
    if hair and not hair.get('prebaked'):
        bake_atlas(hair, KEY + '_HairAtlas', (max(128, 40 * len(hair.data.materials)), 32), {}, (0, 0))
    if tail:
        bake_atlas(tail, KEY + '_TailAtlas', (max(128, 40 * len(tail.data.materials)), 32), {}, (0, 0))
    if nose:
        bake_atlas(nose, KEY + '_NoseAtlas', (128, 32), {}, (0, 0))
    if armor:
        bake_atlas(armor, KEY + '_ArmorAtlas', (max(128, 40 * len(armor.data.materials)), 32), {}, (0, 0))
    for gname, go in gear.items():
        bake_atlas(go, KEY + '_' + gname + 'Atlas', (max(128, 40 * len(go.data.materials)), 32), {}, (0, 0))
    sel = [ob, rig] + ([hair] if hair else []) + ([tail] if tail else []) + ([nose] if nose else []) + ([armor] if armor else []) + ([model] if model else []) + ([prop] if prop else []) + list(gear.values())
    for o in bpy.context.scene.objects:
        o.select_set(o in sel)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.fbx(filepath=str(OUT / (KEY + '_R6_Rigged.fbx')), use_selection=True, object_types={'MESH', 'ARMATURE'},
                             add_leaf_bones=False, bake_anim=False, axis_forward='-Z', axis_up='Y', path_mode='COPY', embed_textures=True)
    if CFG.get('pose'):  # anh duyet theo dang (FBX van o tu the nghi; Studio xoay bang DevArrange POSE cung thong so)
        import r6_pose
        r6_pose.apply_pose(rig, CFG['pose'])
    if model and not CFG['model'].get('name'):  # than R6 an trong mo hinh: van xuat FBX (DevArrangeAnimeImports nhan dien <Key>_Body roi dat Transparency = 1), anh duyet an than
        ob.hide_render = True
    for name, a in [('01_Front', 0), ('02_FrontLeft', -math.pi / 4), ('03_Left', -math.pi / 2), ('05_Back', math.pi)]:
        shot('Review_' + name, (math.sin(a) * 17, -math.cos(a) * 17, 3.2), (0, .05, 1.2), 8.2)
    shot('Review_06_Head', (2.2, -6, 3.6), (0, 0, 2.9), 3.2, (600, 600))
    if prop:  # anh ngang rong thay tron vat cam (kiem dai keo le sau lung bi cat trong cac goc tren)
        ys = [(prop.matrix_world @ v.co).y for v in prop.data.vertices]
        cy = (min(ys + [-1.2]) + max(ys + [1.2])) / 2; span = max(ys + [1.2]) - min(ys + [-1.2])
        side = -1 if prop.vertex_groups[0].name == 'Right Arm' else 1
        shot('Review_07_Prop', (side * 17, cy, 1.0), (0, cy, .6), max(11.5, span * 1.12), (1400, 800))
    for img in list(bpy.data.images):
        if img.source == 'FILE' and not img.packed_file and not Path(bpy.path.abspath(img.filepath)).exists():
            bpy.data.images.remove(img)
    bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=str(OUT / (KEY + '_R6.blend')))
    manifest = {'name': KEY + ' R6', 'catalogId': CFG['id'], 'hair': [str(x) for x in CFG['hair'][:2]],
                'bodyFingerprint': before, 'flatColors': FLAT, 'textures': ['textures/%s_Atlas.png' % KEY] + (['textures/%s_HairAtlas.png' % KEY] if hair else []) + (['textures/%s_TailAtlas.png' % KEY] if tail else []) + (['textures/%s_NoseAtlas.png' % KEY] if nose else []) + (['textures/%s_ArmorAtlas.png' % KEY] if armor else []) + ([str(CFG['model']['tex'])] if model else []) + ([str(CFG['prop']['tex'])] if prop else []) + ['textures/%s_%sAtlas.png' % (KEY, g) for g in gear],
                'RobloxStudio': 'Import 3D: FBX comes in at 100x (cm) -> ScaleTo ~5.9 studs tall; untick Upload for local tests.'}
    (OUT / 'Manifest.json').write_text(json.dumps(manifest, indent=2))
    print('ANIME_R6_BUILT', KEY, flush=True)


main()
