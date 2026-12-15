"""Hinh nom anime (10 stage) dung bang mesh trong Blender, theo docs/reference/anime_dummies/dummies_v2.png.
Kich thuoc khop TrainingDummy.lua (1 don vi = 1 stud, Z len, mat truoc huong -Y):
  de go r1.5 cao .45 | cot r.25 | than giua z3.0 cao 2.3 r.85 | tay ngang z3.55 dai 3.4 | dau giua z4.95 r.675 | hong tam z3.1
Chay:  D:/blender.exe -b --python tools/art/anime_dummy_build.py -- Namek
Ra:    assets/exports/AnimeDummies/<Theme>/<Theme>_Dummy.blend + _front.png + _34.png
"""
import bpy, bmesh, math, sys, random
from pathlib import Path
from mathutils import Vector, Matrix, Euler

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/exports/AnimeDummies'
THEME = sys.argv[sys.argv.index('--') + 1] if '--' in sys.argv else 'Namek'
rng = random.Random(7)


def hexc(h, a=1.0):
    h = h.lstrip('#')
    c = [int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return tuple((x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4) for x in c) + (a,)


# ---------------------------------------------------------------- vat lieu
MATS = {}


def mat(name, color, rough=.42, kind=None, emit=0.0):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes['Principled BSDF']
    bsdf.inputs['Base Color'].default_value = hexc(color)
    bsdf.inputs['Roughness'].default_value = rough
    if emit:
        bsdf.inputs['Emission Color'].default_value = hexc(color)
        bsdf.inputs['Emission Strength'].default_value = emit
    if kind in ('burlap', 'wood', 'cloth', 'stone'):
        # van vai / van go nho bang bump thu tuc (chi de xem truoc; khi xuat se bake ra texture)
        tc = nt.nodes.new('ShaderNodeTexCoord')
        bump = nt.nodes.new('ShaderNodeBump')
        bump.inputs['Strength'].default_value = {'burlap': .35, 'wood': .25, 'cloth': .12, 'stone': .4}[kind]
        if kind == 'burlap':
            wave1 = nt.nodes.new('ShaderNodeTexWave'); wave1.inputs['Scale'].default_value = 9
            wave2 = nt.nodes.new('ShaderNodeTexWave'); wave2.inputs['Scale'].default_value = 9
            wave2.bands_direction = 'Y'
            mix = nt.nodes.new('ShaderNodeMath'); mix.operation = 'MULTIPLY'
            for w in (wave1, wave2):
                nt.links.new(tc.outputs['Object'], w.inputs['Vector'])
            nt.links.new(wave1.outputs['Fac'], mix.inputs[0]); nt.links.new(wave2.outputs['Fac'], mix.inputs[1])
            nt.links.new(mix.outputs[0], bump.inputs['Height'])
        else:
            tex = nt.nodes.new('ShaderNodeTexWave' if kind == 'wood' else 'ShaderNodeTexNoise')
            tex.inputs['Scale'].default_value = {'wood': 2.5, 'cloth': 12, 'stone': 3}[kind]
            if kind == 'wood':
                tex.inputs['Distortion'].default_value = 6
            nt.links.new(tc.outputs['Object'], tex.inputs['Vector'])
            nt.links.new(tex.outputs['Fac'], bump.inputs['Height'])
        nt.links.new(bump.outputs['Normal'], bsdf.inputs['Normal'])
    MATS[name] = m
    return m


# ---------------------------------------------------------------- hinh co ban
COL = None


def link(ob, m=None, smooth=True, sub=0, bevel=0.0):
    COL.objects.link(ob)
    if m:
        ob.data.materials.append(m)
    if smooth and ob.type == 'MESH':
        for p in ob.data.polygons:
            p.use_smooth = True
    if bevel:
        b = ob.modifiers.new('Bevel', 'BEVEL'); b.width = bevel; b.segments = 3; b.limit_method = 'ANGLE'
    if sub:
        s = ob.modifiers.new('Sub', 'SUBSURF'); s.levels = sub; s.render_levels = sub
    return ob


def mesh_from_bm(name, bm):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me); bm.free()
    return bpy.data.objects.new(name, me)


def lathe(name, prof, m, segs=48, cap_bottom=True, cap_top=True, cut=None, sub=1, smooth=True):
    """prof = [(r, z), ...] tu duoi len; cut(angle, z) -> True thi bo mat do (vd co ao chu V)."""
    bm = bmesh.new()
    rings = []
    for r, z in prof:
        ring = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            ring.append(bm.verts.new((r * math.sin(a), -r * math.cos(a), z)))  # a=0 o mat truoc (-Y)
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(segs):
            j = (i + 1) % segs
            f = bm.faces.new((rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]))
            if cut:
                a = 2 * math.pi * (i + .5) / segs
                a = a if a <= math.pi else a - 2 * math.pi
                z = (prof[k][1] + prof[k + 1][1]) / 2
                if cut(a, z):
                    bm.faces.remove(f)
    if cap_bottom:
        bm.faces.new(list(reversed(rings[0])))
    if cap_top:
        bm.faces.new(rings[-1])
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    ob = mesh_from_bm(name, bm)
    return link(ob, m, smooth=smooth, sub=sub)


def cyl(name, r, h, loc, m, rot=(0, 0, 0), bevel=.06, segs=40, r2=None):
    bpy.ops.mesh.primitive_cone_add(vertices=segs, radius1=r, radius2=r if r2 is None else r2, depth=h, location=(0, 0, 0))
    ob = bpy.context.active_object
    bpy.context.collection.objects.unlink(ob)
    ob.name = name
    ob.rotation_euler = rot
    ob.location = loc
    return link(ob, m, bevel=bevel)


def sphere(name, r, loc, m, scale=(1, 1, 1), sub=0, segs=32, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=segs, ring_count=segs // 2, radius=r, location=(0, 0, 0))
    ob = bpy.context.active_object
    bpy.context.collection.objects.unlink(ob)
    ob.name = name; ob.scale = scale; ob.rotation_euler = rot; ob.location = loc
    return link(ob, m, sub=sub)


def box(name, size, loc, m, rot=(0, 0, 0), bevel=.05):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 0))
    ob = bpy.context.active_object
    bpy.context.collection.objects.unlink(ob)
    ob.name = name; ob.scale = size; ob.rotation_euler = rot; ob.location = loc
    bpy.context.view_layer.objects.active = None
    ob2 = link(ob, m, smooth=True, bevel=0)
    # ap scale de bevel deu
    ob2.data.transform(Matrix.Diagonal(Vector(size)).to_4x4()); ob2.scale = (1, 1, 1)
    if bevel:
        b = ob2.modifiers.new('Bevel', 'BEVEL'); b.width = bevel; b.segments = 3
    return ob2


def rock(name, r, loc, m):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r, location=(0, 0, 0))
    ob = bpy.context.active_object
    bpy.context.collection.objects.unlink(ob)
    for v in ob.data.vertices:
        v.co *= rng.uniform(.75, 1.15)
    ob.name = name; ob.location = loc
    ob.rotation_euler = (rng.uniform(0, 3), rng.uniform(0, 3), rng.uniform(0, 3))
    ob.scale = (1, rng.uniform(.8, 1.1), rng.uniform(.65, .85))
    link(ob, m, smooth=False)
    b = ob.modifiers.new('Bevel', 'BEVEL'); b.width = r * .12; b.segments = 2
    return ob


def tube(name, pts, r, m):
    """Ong tron doc theo diem (chi khau, day thung)."""
    cu = bpy.data.curves.new(name, 'CURVE'); cu.dimensions = '3D'
    cu.bevel_depth = r; cu.bevel_resolution = 4; cu.use_fill_caps = True
    sp = cu.splines.new('POLY'); sp.points.add(len(pts) - 1)
    for p, q in zip(sp.points, pts):
        p.co = (q[0], q[1], q[2], 1)
    ob = bpy.data.objects.new(name, cu)
    COL.objects.link(ob)
    ob.data.materials.append(m)
    return ob


HEAD_Z, HEAD_R = 4.88, .82


def on_head(x, z, cz=HEAD_Z, r=HEAD_R, sy=1.0, out=0.0):
    """diem tren mat truoc qua cau dau (x, z the gioi) -> (x, y, z)."""
    dz = z - cz
    y = -math.sqrt(max(r * r - x * x - dz * dz, 0)) * sy - out
    return (x, y, z)


# ---------------------------------------------------------------- than hinh nom chung
C = dict(
    WOOD='6E4226', WOOD_D='4A2C18', BURLAP='E0A85E', BURLAP_D='B98445', STITCH='4A3022', ROPE='A8783F',
    RED='D8403A', WHITE='F4EDE0', STONE='8F8A96',
)


def base_dummy(look=None):
    look = look or {}
    m_wood = mat('Wood', C['WOOD'], .55, 'wood')
    m_wood_d = mat('WoodDark', C['WOOD_D'], .6, 'wood')
    m_body = mat('Body', look.get('body', C['BURLAP']), .7, look.get('body_kind', 'burlap'))
    m_head = mat('Head', look.get('head', C['BURLAP']), .7, look.get('head_kind', 'burlap'))
    m_stitch = mat('Stitch', C['STITCH'], .6)
    m_rope = mat('Rope', C['ROPE'], .75, 'cloth')
    # de go + cot
    m_stone = mat('BaseStone', '8E8794', .8, 'stone')
    m_stone_l = mat('BaseStoneTop', 'A39CA8', .75, 'stone')
    lathe('Base', [(1.55, 0), (1.6, .38), (1.5, .55), (0, .56)], m_stone, cap_top=False, sub=1)
    for i in range(5):
        a = 2 * math.pi * i / 5
        box('BaseSlab', (.55, .55, .04), (.9 * math.sin(a), -.9 * math.cos(a), .56), m_stone_l, rot=(0, 0, a + .3), bevel=.04)
    cyl('Post', .26, 1.7, (0, 0, 1.2), m_wood, bevel=.04)
    # than: tru bo tron 2 dau
    lathe('Body', [(0, 1.85), (.78, 1.86), (.92, 1.98), (.95, 2.3), (.96, 3.0), (.95, 3.7), (.9, 4.05), (.66, 4.15), (0, 4.16)],
          m_body, cap_bottom=False, cap_top=False, sub=2)
    # tay: xa ngang + nam tay bo tron
    cyl('Arms', .3, 3.0, (0, 0, 3.55), m_body, rot=(0, math.pi / 2, 0), bevel=.08)
    for sx in (-1, 1):
        cyl('Fist', .42, .5, (sx * 1.68, 0, 3.55), m_body, rot=(0, math.pi / 2, 0), bevel=.16, segs=40)
        pts = [(sx * 1.47, .43 * math.sin(2 * math.pi * i / 24), 3.55 + .43 * math.cos(2 * math.pi * i / 24)) for i in range(25)]
        tube('FistSeam', pts, .022, m_stitch)
    # co + dau
    cyl('Neck', .42, .2, (0, 0, 4.16), m_rope, bevel=.06)
    sphere('Head', HEAD_R, (0, 0, HEAD_Z), m_head, scale=(1, .97, .95), sub=1, segs=48)
    # mat chu X + mieng khau (ong tron nam tren mat cau)
    ez = HEAD_Z + .1
    for ex in (-.29, .29):
        for d in (1, -1):
            a = on_head(ex - .14, ez + .14 * d, out=.01)
            b = on_head(ex + .14, ez - .14 * d, out=.01)
            tube('EyeStitch', [a, on_head(ex, ez, out=.035), b], .045, m_stitch)
    mz = HEAD_Z - .24
    tube('Mouth', [on_head(x / 10, mz - .02 * abs(x) / 3, out=.01) for x in range(-3, 4)], .03, m_stitch)
    for x in (-.3, -.15, 0, .15, .3):
        tube('MouthTick', [on_head(x, mz + .1, out=.01), on_head(x, mz - .1, out=.01)], .024, m_stitch)
    # duong may doc giua dau
    tube('HeadSeam', [on_head(0, HEAD_Z + .42 + z * .05, out=.004) for z in range(0, 8)], .02, m_stitch)
    return dict(wood=m_wood, body=m_body, head=m_head, stitch=m_stitch, rope=m_rope)


def target(front_r, z=3.1, scale=1.0):
    m_r, m_w = mat('TargetRed', C['RED'], .35), mat('TargetWhite', C['WHITE'], .35)
    for i, (r, m) in enumerate(((.55, m_r), (.4, m_w), (.25, m_r), (.11, m_w))):
        cyl('Target', r * scale, .04, (0, -front_r - .02 - i * .012, z), m, rot=(math.pi / 2, 0, 0), bevel=.012, segs=48)



GOKO_BLEND = ROOT / 'assets/exports/Goko_R6_v8/Goko_R6.blend'


def goko_hair(m, head_size=1.2, head_center=2.5):
    """Nap Goko_Hair (dau R6 la khoi 1.2 stud, tam z2.5) -> scale theo dau cau cua hinh nom."""
    with bpy.data.libraries.load(str(GOKO_BLEND), link=False) as (src, dst):
        dst.objects = ['Goko_Hair']
    ob = dst.objects[0]
    mw = ob.matrix_world.copy()
    ob.parent = None
    for md in list(ob.modifiers):
        ob.modifiers.remove(md)
    ob.vertex_groups.clear()
    s = HEAD_R * 2 / head_size * .98
    ob.data.transform(Matrix.Translation((0, 0, HEAD_Z)) @ Matrix.Scale(s, 4) @ Matrix.Translation((0, 0, -head_center)) @ mw)
    ob.matrix_world = Matrix.Identity(4)
    ob.data.materials.clear()
    ob.name = 'Hair'
    link(ob, m)
    return ob


# ---------------------------------------------------------------- 01 vo si (Dragon Ball): ao vo cam, dai + bang tay xanh, toc rom dung, da vun
def build_namek():
    k = base_dummy()
    ORANGE, BLUE, STRAW = 'F7801A', '2440C8', 'E9A93A'
    m_gi = mat('Gi', ORANGE, .5, 'cloth')
    m_blue = mat('GiBlue', BLUE, .5, 'cloth')
    m_straw = mat('Straw', STRAW, .65, 'cloth')
    m_rock = mat('Rock', C['STONE'], .8, 'stone')
    # ao trong xanh (lo ra o co chu V)
    lathe('Undershirt', [(.97, 2.8), (.98, 3.6), (.95, 3.95), (.7, 4.12), (.45, 4.18)], m_blue, cap_bottom=False, cap_top=False, sub=1)

    # ao vo cam: vo ao co vai (khep ve co), loe nhe o vat duoi; co chu V sau tu co xuong z2.75
    def vcut(a, z):
        return z > 2.85 and abs(a) < min(.8, (z - 2.85) * .95)

    prof = [(1.34, 1.66), (1.26, 1.82), (1.15, 2.05), (1.06, 2.3), (1.04, 2.55)]
    z = 2.55
    while z < 3.75:
        z += .1
        prof.append((1.04 - max(0, z - 3.5) * .1, round(z, 3)))
    prof += [(.99, 3.95), (.85, 4.07), (.65, 4.15), (.48, 4.2)]
    gi = lathe('Gi', prof, m_gi, cap_bottom=False, cap_top=False, cut=vcut, segs=72, sub=1)
    sol = gi.modifiers.new('Solid', 'SOLIDIFY'); sol.thickness = .07; sol.offset = 1
    gi.modifiers.move(gi.modifiers.find('Solid'), 0)
    # vien co ao (2 vat dam mau hon chay theo canh chu V)
    m_gi_d = mat('GiDark', 'D9701A', .5, 'cloth')
    for sx in (-1, 1):
        pts = []
        for i in range(12):
            zz = 2.87 + i * .12
            ang = sx * (min(.8, (zz - 2.85) * .95) + .05)
            rr = 1.1 if zz < 3.55 else 1.1 - (zz - 3.55) * .65
            pts.append((rr * math.sin(ang), -rr * math.cos(ang), zz))
        tube('GiCollar', pts, .12, m_gi_d)
    # nep vai lon o vat ao
    for a in (-2.4, -1.2, -.5, .55, 1.25, 2.5):
        pts = [((1.08 + (2.3 - z) * .5) * math.sin(a), -(1.08 + (2.3 - z) * .5) * math.cos(a), z) for z in (2.25, 2.0, 1.8, 1.68)]
        tube('GiFold', pts, .07, m_gi_d)
    # gau ao rach so le
    for i in range(18):
        a = 2 * math.pi * i / 18
        h = .22 + (i % 3) * .07
        box('GiHem', (.44, .08, h), (1.36 * math.sin(a), -1.36 * math.cos(a), 1.66 - h / 2 + .04), m_gi, rot=(0, 0, a), bevel=.03)
    # tay ao ngan + bang co tay
    for sx in (-1, 1):
        sl = cyl('Sleeve', .48, .62, (sx * 1.08, 0, 3.52), m_gi, rot=(0, sx * math.pi / 2, 0), r2=.54, bevel=.05)
        cyl('Wristband', .45, .24, (sx * 1.48, 0, 3.55), m_blue, rot=(0, math.pi / 2, 0), bevel=.05)
    # dai xanh + nut + 2 duoi
    cyl('Sash', 1.16, .38, (0, 0, 2.38), m_blue, bevel=.08, segs=64)
    sphere('SashKnot', .26, (0, -1.2, 2.38), m_blue, scale=(1.3, .7, 1), sub=1)
    for sx in (-1, 1):
        box('SashTail', (.26, .09, .72), (sx * .2, -1.24, 1.92), m_blue, rot=(0, sx * .06, 0), bevel=.04)
    target(1.24, z=3.38, scale=.9)
    # toc: dung lai mesh toc cua Goko (Goko_R6_v8, mau Toolbox mien phi chu game da duyet), dat len dau hinh nom
    goko_hair(m_straw)
    # da trang tri dat tren mat de (khong bay)
    for x, y, r in ((-1.05, -.55, .3), (-.75, -1.05, .18), (1.15, .35, .26), (.95, .85, .16), (-.5, 1.15, .2), (1.25, -.6, .14)):
        rock('BaseRock', r, (x, y, .56 + r * .45), m_rock)
    # bui la mum mim tren de
    m_leaf = mat('Leaf', '5DB03C', .55)
    for x, y in ((-1.05, -.95), (1.15, -.75), (.3, 1.25)):
        for j in range(5):
            ang = j * 1.26
            sphere('Leaf', .16, (x + .14 * math.cos(ang), y + .14 * math.sin(ang), .66), m_leaf, scale=(1, .45, 1.9), rot=(0, (.5 if j % 2 else -.5), ang), segs=16)


BUILD = {'Namek': build_namek}


# ---------------------------------------------------------------- canh + render
def setup_scene():
    for ob in list(bpy.data.objects):
        bpy.data.objects.remove(ob, do_unlink=True)
    sc = bpy.context.scene
    global COL
    COL = bpy.data.collections.new('Dummy_' + THEME)
    sc.collection.children.link(COL)
    sc.render.engine = 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = 1100, 1300
    sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('W'); sc.world = w; w.use_nodes = True
    w.node_tree.nodes['Background'].inputs['Color'].default_value = hexc('CFE3F7')
    w.node_tree.nodes['Background'].inputs['Strength'].default_value = .9
    for name, rot, e in (('Key', (55, 0, -35), 3.2), ('Fill', (60, 0, 40), 1.2), ('Rim', (110, 0, 180), 2.0)):
        ld = bpy.data.lights.new(name, 'SUN'); ld.energy = e; ld.angle = math.radians(8)
        lo = bpy.data.objects.new(name, ld); lo.rotation_euler = [math.radians(v) for v in rot]
        sc.collection.objects.link(lo)
    cd = bpy.data.cameras.new('Cam'); cd.lens = 70
    cam = bpy.data.objects.new('Cam', cd); sc.collection.objects.link(cam); sc.camera = cam
    return sc, cam


def shoot(sc, cam, loc, look, path):
    cam.location = loc
    d = Vector(look) - Vector(loc)
    cam.rotation_euler = d.to_track_quat('-Z', 'Y').to_euler()
    sc.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def main():
    sc, cam = setup_scene()
    BUILD[THEME]()
    d = OUT / THEME
    d.mkdir(parents=True, exist_ok=True)
    look = (0, 0, 3.6)
    shoot(sc, cam, (0, -18, 4.3), look, d / f'{THEME}_front.png')
    shoot(sc, cam, (10, -14.5, 7.0), look, d / f'{THEME}_34.png')
    bpy.ops.wm.save_as_mainfile(filepath=str(d / f'{THEME}_Dummy.blend'))
    print('[dummy] saved', d)


main()
