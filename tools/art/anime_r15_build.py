"""Chuyen nhan vat anime R6 (khoi vuong, texture GPT) sang R15: tay = UpperArm/LowerArm/Hand, chan = UpperLeg/LowerLeg/Foot,
than = UpperTorso/LowerTorso -> gap duoc khuyu tay, dau goi, eo. Giu nguyen hinh khoi + UV + texture cua ban R6.

Cach lam: lay mesh R6 (toa do the gioi: z len, mat huong -y, +x = ben TRAI nhan vat), cat 3 vong sat nhau o moi khop
(c+d, c, c-d): tren -> xuong tren (weight 1), giua -> chia 0.5/0.5, duoi -> xuong duoi. Mesh van lien, gap khop khong ho.
Toc / phu kien gan vao Head (hoac LowerTorso cho duoi).

Chay: blender -b --python tools/art/anime_r15_build.py -- Goko
Ra:   assets/exports/Anime_R15/<Key>/<Key>_R15.blend + <Key>_R15_Preview.png (KHONG dung vao file R6 / file owner da sua)"""
import bpy, bmesh, math, sys
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
OUT_ROOT = ROOT / 'assets/exports/Anime_R15'
SRC = {'Goko': ROOT / 'assets/exports/Goko_R6_v8/Goko_R6.blend'}
for _k in ('Kurilo', 'Gohen', 'Pikolo', 'ThePrince', 'Frezza',
           'Saibo', 'AlienSoldier', 'Ginyo', 'Sello', 'MajinBo'):  # + 5 phan dien lane 01 (Villain_Lanes_Spec)
    SRC[_k] = ROOT / 'assets/exports/Anime_R6' / _k / (_k + '_R6.blend')

# Khop (toa do the gioi cua khoi R6: chan -2..0, than 0..2, tay 0..2 o x +-1..2, dau 2..3.1)
WAIST, SHOULDER, ELBOW, WRIST, KNEE, ANKLE = .45, 1.55, 1.0, .28, -1.0, -1.72
D = .07  # nua be rong dai khop

# xuong: ten -> (dau, duoi, cha)
def bones_spec():
    b = {'LowerTorso': ((0, 0, WAIST), (0, 0, 0), None),
         'UpperTorso': ((0, 0, WAIST), (0, 0, 2), 'LowerTorso'),
         'Head': ((0, 0, 2), (0, 0, 3.1), 'UpperTorso')}
    for side, sx in (('Left', 1), ('Right', -1)):
        ax, lx = 1.5 * sx, .5 * sx
        b[side + 'UpperArm'] = ((ax, 0, SHOULDER), (ax, 0, ELBOW), 'UpperTorso')
        b[side + 'LowerArm'] = ((ax, 0, ELBOW), (ax, 0, WRIST), side + 'UpperArm')
        b[side + 'Hand'] = ((ax, 0, WRIST), (ax, 0, 0), side + 'LowerArm')
        b[side + 'UpperLeg'] = ((lx, 0, 0), (lx, 0, KNEE), 'LowerTorso')
        b[side + 'LowerLeg'] = ((lx, 0, KNEE), (lx, 0, ANKLE), side + 'UpperLeg')
        b[side + 'Foot'] = ((lx, 0, ANKLE), (lx, 0, -2), side + 'LowerLeg')
    return b


# nhom R6 -> [(z cat, xuong tren, xuong duoi)] (tu tren xuong)
def splits():
    s = {'Torso': [(WAIST, 'UpperTorso', 'LowerTorso')], 'Head': []}
    for side in ('Left', 'Right'):
        s[side + ' Arm'] = [(ELBOW, side + 'UpperArm', side + 'LowerArm'), (WRIST, side + 'LowerArm', side + 'Hand')]
        s[side + ' Leg'] = [(KNEE, side + 'UpperLeg', side + 'LowerLeg'), (ANKLE, side + 'LowerLeg', side + 'Foot')]
    return s


ATTACH = {'Head': 'Head', 'Torso': 'LowerTorso'}  # nhom cua toc / duoi -> xuong R15

# Dang: {xuong: [(truc, do), ...]} truc theo nhan vat: R = sang phai (+ : dua ra truoc / khuyu gap len; goi gap = am),
# F = huong mat (+ : chi ve phia trai nhan vat), U = len (+ : quay ve trai). Xoay xuong con truoc, cha sau
# -> moi goc la so voi khuc cha o tu the dung thang.
POSE = {
    'Goko': {  # "lai day": tay trai gio canh mat ngoac tay, tay phai nam dam thu ben hong, tan rong, nguoi xoay nghieng
        'LeftUpperArm': [('R', 62), ('F', 22), ('U', -18)],
        'LeftLowerArm': [('R', 100)],
        'LeftHand': [('R', 30)],
        'RightUpperArm': [('R', -30), ('F', -12)],
        'RightLowerArm': [('R', 100)],
        'LeftUpperLeg': [('R', 28), ('F', 22)],
        'LeftLowerLeg': [('R', -38)],
        'LeftFoot': [('R', 10)],
        'RightUpperLeg': [('R', -12), ('F', -24)],
        'RightLowerLeg': [('R', -30)],
        'RightFoot': [('R', 12)],
        'Head': [('R', -6), ('U', 12)],
        'UpperTorso': [('U', -10), ('R', 6)],
        'LowerTorso': [('U', -12)],
    },
    'Kurilo': {  # tay phai gio cao tren dau, tay trai dua ra truoc ngang nguc, tan rong ha thap
        'RightUpperArm': [('R', 165), ('F', -14)],
        'RightLowerArm': [('R', 25)],
        'RightHand': [('R', 15)],
        'LeftUpperArm': [('R', 45), ('F', 22)],
        'LeftLowerArm': [('R', 65)],
        'LeftHand': [('R', -15)],
        'LeftUpperLeg': [('R', 22), ('F', 24)],
        'LeftLowerLeg': [('R', -42)],
        'LeftFoot': [('R', 18)],
        'RightUpperLeg': [('R', -4), ('F', -26)],
        'RightLowerLeg': [('R', -34)],
        'RightFoot': [('R', 34)],
        'Head': [('R', -6)],
        'UpperTorso': [('U', 12)],
        'LowerTorso': [('U', 6)],
    },
    'Gohen': {  # tay phai dua ra truoc chech ngoai, tay trai che ngang nguc, tan rat rong
        'RightUpperArm': [('R', 58), ('F', -28)],
        'RightLowerArm': [('R', 25)],
        'RightHand': [('R', -10)],
        'LeftUpperArm': [('R', 50), ('U', -30)],
        'LeftLowerArm': [('R', 75), ('U', -40)],
        'LeftUpperLeg': [('R', 16), ('F', 30)],
        'LeftLowerLeg': [('R', -44)],
        'LeftFoot': [('R', 26), ('F', -12)],
        'RightUpperLeg': [('R', -8), ('F', -30)],
        'RightLowerLeg': [('R', -40)],
        'RightFoot': [('R', 46), ('F', 12)],
        'Head': [('R', -6)],
        'UpperTorso': [('U', -10)],
        'LowerTorso': [('U', -6)],
    },
    'Pikolo': {  # khoanh tay truoc nguc, dung dang chan
        'RightUpperArm': [('R', 80), ('U', 35)],
        'RightLowerArm': [('R', 8), ('F', 55)],
        'LeftUpperArm': [('R', 72), ('U', -35)],
        'LeftLowerArm': [('R', 2), ('F', -55)],
        'LeftUpperLeg': [('F', 11)],
        'LeftFoot': [('F', -11)],
        'RightUpperLeg': [('F', -11)],
        'RightFoot': [('F', 11)],
        'Head': [('R', -5)],
    },
    'ThePrince': {  # theo anh owner gui: dung tan thap (goi banh rong), tay trai khuyu chia ngang, nam dam truoc tran;
        # tay phai khuyu chia ngang, nam dam dung len ngang vai; nguoi hoi chui ve truoc, cui dau gam ghe
        'LeftUpperArm': [('A', (.45, -.75, .5))],
        'LeftLowerArm': [('A', (-.88, -.2, .45))],
        'LeftHand': [('A', (-.88, -.2, .45))],
        'RightUpperArm': [('A', (-.85, -.25, -.42))],
        'RightLowerArm': [('A', (.08, -.3, .95))],
        'RightHand': [('A', (.08, -.3, .95))],
        'LeftUpperLeg': [('A', (.62, -.3, -.72))],
        'LeftLowerLeg': [('A', (.14, .05, -1))],
        'LeftFoot': [('A', (0, 0, -1))],
        'RightUpperLeg': [('A', (-.62, -.3, -.72))],
        'RightLowerLeg': [('A', (-.14, .05, -1))],
        'RightFoot': [('A', (0, 0, -1))],
        'Head': [('R', -10)],
        'UpperTorso': [('R', -8)],
    },
    'Frezza': {  # hai tay xoe xuong hai ben, cang tay ngua ra truoc, chan bat cheo nhe, cui dau
        'RightUpperArm': [('R', 8), ('F', -28)],
        'RightLowerArm': [('R', 45)],
        'RightHand': [('R', 25)],
        'LeftUpperArm': [('R', 8), ('F', 28)],
        'LeftLowerArm': [('R', 45)],
        'LeftHand': [('R', 25)],
        'LeftUpperLeg': [('F', -7), ('R', 4)],
        'LeftLowerLeg': [('R', -6)],
        'LeftFoot': [('F', 7)],
        'RightUpperLeg': [('F', 4)],
        'RightFoot': [('F', -4)],
        'Head': [('R', -7)],
        'UpperTorso': [('R', 4)],
    },
    # --- phan dien Dragon Ball (lane 01) ---
    'Saibo': {  # khom nguoi, hai tay vuot ra hai ben nhu thu, tan rong thap
        'RightUpperArm': [('R', 40), ('F', -40)],
        'RightLowerArm': [('R', 55)],
        'RightHand': [('R', 20)],
        'LeftUpperArm': [('R', 40), ('F', 40)],
        'LeftLowerArm': [('R', 55)],
        'LeftHand': [('R', 20)],
        'LeftUpperLeg': [('R', 20), ('F', 22)],
        'LeftLowerLeg': [('R', -40)],
        'LeftFoot': [('R', 20)],
        'RightUpperLeg': [('R', 20), ('F', -22)],
        'RightLowerLeg': [('R', -40)],
        'RightFoot': [('R', 20)],
        'Head': [('R', 10)],
        'UpperTorso': [('R', -14)],
    },
    'AlienSoldier': {  # thu the chien dau: hai nam dam gio truoc nguc, chan truoc chan sau
        'LeftUpperArm': [('R', 45), ('F', 18)],
        'LeftLowerArm': [('R', 95)],
        'LeftHand': [('R', 10)],
        'RightUpperArm': [('R', 25), ('F', -18)],
        'RightLowerArm': [('R', 110)],
        'LeftUpperLeg': [('R', 24), ('F', 14)],
        'LeftLowerLeg': [('R', -30)],
        'LeftFoot': [('R', 6)],
        'RightUpperLeg': [('R', -14), ('F', -14)],
        'RightLowerLeg': [('R', -22)],
        'RightFoot': [('R', 14)],
        'Head': [('R', -4)],
        'UpperTorso': [('U', -12)],
        'LowerTorso': [('U', -8)],
    },
    'Ginyo': {  # tao dang khoe: tay phai gio cao gap khuyu, tay trai chong hong, chan dang rong
        'RightUpperArm': [('R', 10), ('F', -95)],
        'RightLowerArm': [('R', 100)],
        'RightHand': [('R', 10)],
        'LeftUpperArm': [('R', -15), ('F', 40)],
        'LeftLowerArm': [('R', 95)],
        'LeftUpperLeg': [('F', 16), ('R', 6)],
        'LeftFoot': [('F', -16)],
        'RightUpperLeg': [('F', -16), ('R', -4)],
        'RightFoot': [('F', 16)],
        'Head': [('R', -6), ('U', -8)],
        'UpperTorso': [('U', 8)],
    },
    'Sello': {  # v2 theo anh owner gui: tay phai gio len canh dau (chao kieu ngao man), tay trai buong thong, dung thang chan dang
        'RightUpperArm': [('R', 105), ('F', -40)],
        'RightLowerArm': [('R', 115)],
        'RightHand': [('R', 15)],
        'LeftUpperArm': [('R', 4), ('F', 12)],
        'LeftLowerArm': [('R', 18)],
        'LeftUpperLeg': [('F', 9)],
        'LeftFoot': [('F', -9)],
        'RightUpperLeg': [('F', -9)],
        'RightFoot': [('F', 9)],
        'Head': [('R', -4), ('U', 6)],
        'UpperTorso': [('U', -6)],
    },
    'MajinBo': {  # hon nhien: dang rong hai tay ra hai ben, khuyu nhe, chan dang rong
        'RightUpperArm': [('R', 12), ('F', -72)],
        'RightLowerArm': [('R', 35)],
        'RightHand': [('R', 15)],
        'LeftUpperArm': [('R', 12), ('F', 72)],
        'LeftLowerArm': [('R', 35)],
        'LeftHand': [('R', 15)],
        'LeftUpperLeg': [('F', 18), ('R', 8)],
        'LeftLowerLeg': [('R', -14)],
        'LeftFoot': [('F', -18)],
        'RightUpperLeg': [('F', -18), ('R', 8)],
        'RightLowerLeg': [('R', -14)],
        'RightFoot': [('F', 18)],
        'Head': [('R', -10)],
    },
}
AX = {'R': Vector((-1, 0, 0)), 'U': Vector((0, 0, 1)), 'F': Vector((0, -1, 0))}


def detach(o):
    mw = o.matrix_world.copy()
    for m in list(o.modifiers):
        if m.type == 'ARMATURE':
            o.modifiers.remove(m)
    o.parent = None
    o.data.transform(mw)
    o.matrix_world = Matrix.Identity(4)


def group_of(o, v):
    best = max(v.groups, key=lambda g: g.weight, default=None)
    return o.vertex_groups[best.group].name if best else None


def cut_body(body):
    """Cat vong o moi khop + gan weight R15. Tra ve so dinh moi."""
    me = body.data
    sp = splits()
    names = {v.index: group_of(body, v) for v in me.vertices}
    bm = bmesh.new(); bm.from_mesh(me)
    dl = bm.verts.layers.deform.verify()
    gidx = {g.name: g.index for g in body.vertex_groups}
    for g, cuts in sp.items():
        for c, _, _ in cuts:
            for z in (c + D, c, c - D):
                faces = [f for f in bm.faces if all(gidx[g] in v[dl] and v[dl][gidx[g]] > .5 for v in f.verts)]
                geom = list({v for f in faces for v in f.verts}) + list({e for f in faces for e in f.edges}) + faces
                bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, z), plane_no=(0, 0, 1))
    # gan nhom R15 theo do cao
    new_w = []
    for v in bm.verts:
        g = next((n for n, i in gidx.items() if i in v[dl] and v[dl][i] > .5), None)
        z = v.co.z
        w = {}
        if g in sp:
            cuts = sp[g]
            bone = cuts[0][1] if cuts else ATTACH.get(g, g)
            for c, up, lo in cuts:
                if z <= c - D + 1e-4:
                    bone = lo
                elif z < c + D - 1e-4:  # giua dai khop
                    t = (z - (c - D)) / (2 * D)
                    w = {up: t, lo: 1 - t}
                    break
            if not w:
                w = {bone: 1.0}
        new_w.append(w)
    bm.to_mesh(me); bm.free(); me.update()
    for g in list(body.vertex_groups):
        body.vertex_groups.remove(g)
    for v, w in zip(me.vertices, new_w):
        for n, x in w.items():
            vg = body.vertex_groups.get(n) or body.vertex_groups.new(name=n)
            if x > 1e-4:
                vg.add([v.index], x, 'REPLACE')
    return len(me.vertices)


def build_rig(name):
    arm = bpy.data.armatures.new(name)
    rig = bpy.data.objects.new(name, arm); bpy.context.scene.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode='EDIT')
    spec = bones_spec()
    for n, (h, t, _) in spec.items():
        eb = arm.edit_bones.new(n); eb.head, eb.tail = h, t
        eb.roll = 0
    for n, (_, _, p) in spec.items():
        if p:
            arm.edit_bones[n].parent = arm.edit_bones[p]
    bpy.ops.object.mode_set(mode='OBJECT')
    rig.show_in_front = True
    return rig


def skin(o, rig):
    o.parent = rig
    m = o.modifiers.new('Armature', 'ARMATURE'); m.object = rig


def retarget_attach(o):
    for g in o.vertex_groups:
        if g.name in ATTACH:
            g.name = 'UpperTorso' if o.name.endswith(('_Wings', '_CellParts')) and g.name == 'Torso' else ATTACH[g.name]  # canh gan lung tren


def chain_order(rig):
    """Con truoc, cha sau (la -> goc)."""
    depth = lambda b: 0 if b.parent is None else 1 + depth(b.parent)
    return sorted(rig.pose.bones, key=lambda pb: -depth(pb.bone))


def _turn(pb, rot):
    """Xoay xuong quanh khop (dau xuong) bang rot (khung the gioi cua rig); xuong con di theo."""
    p = pb.head.copy()
    target = Matrix.Translation(p) @ rot @ Matrix.Translation(-p) @ pb.matrix
    if pb.parent is None:  # Blender 5.2: gan pb.matrix cho xuong goc lam crash
        pb.matrix_basis = pb.bone.matrix_local.inverted() @ target
    else:
        pb.matrix = target
    bpy.context.view_layer.update()


def pose(rig, spec):
    """spec: {xuong: [buoc]}; buoc = (truc R/U/F, do) xoay so voi khuc cha dung thang (lam tu la -> goc),
    hoac ('A', (x, y, z)) = chi khuc theo huong do trong khung nhan vat (+x trai, -y truoc, z len), lam tu goc -> la
    TRUOC cac buoc xoay -> xoay than / dau sau do se mang ca tay chan da chi huong theo."""
    bpy.context.view_layer.update()
    for pb in reversed(chain_order(rig)):  # goc -> la
        aim = next((s[1] for s in spec.get(pb.name, []) if s[0] == 'A'), None)
        if aim:
            cur = (pb.tail - pb.head).normalized()
            _turn(pb, cur.rotation_difference(Vector(aim).normalized()).to_matrix().to_4x4())
    for pb in chain_order(rig):  # la -> goc
        steps = [s for s in spec.get(pb.name, []) if s[0] != 'A']
        if not steps:
            continue
        rot = Matrix.Identity(4)
        for axis, deg in steps:
            rot = Matrix.Rotation(math.radians(deg), 4, AX[axis]) @ rot
        _turn(pb, rot)

def lowest(body):
    """z thap nhat cua than sau khi tao dang (de ha nguoi cho ban chan cham san z = -2), tung ban chan."""
    dg = bpy.context.evaluated_depsgraph_get()
    ev = body.evaluated_get(dg); me = ev.to_mesh()
    feet = {}
    for v in me.vertices:
        w = body.matrix_world @ v.co
        side = 'L' if w.x > 0 else 'R'
        feet[side] = min(feet.get(side, 9), w.z)
    ev.to_mesh_clear()
    return feet


def main(key):
    out = OUT_ROOT / key; out.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(SRC[key]))
    sc = bpy.context.scene
    old = next(o for o in sc.objects if o.type == 'ARMATURE')
    parts = [o for o in sc.objects if o.type == 'MESH' and o.parent == old]
    body = next(o for o in parts if o.name.endswith('_Body'))
    for o in parts:
        detach(o)
    bpy.data.objects.remove(old)
    nv = cut_body(body)
    rig = build_rig(key + '_R15_Rig')
    for o in parts:
        if o is not body:
            retarget_attach(o)
        skin(o, rig)
    bpy.ops.wm.save_as_mainfile(filepath=str(out / (key + '_R15_Rest.blend')))
    pose(rig, POSE.get(key, {}))
    feet = lowest(body)
    low = min(feet.values())
    rig.location.z += -2 - low
    print('FEET', {k: round(v - low, 3) for k, v in feet.items()})
    for o in parts:
        print('PART', o.name, len(o.data.vertices), [g.name for g in o.vertex_groups])
    print('R15 body verts', nv, 'foot low', round(low, 3))
    render(sc, out, key, rig)
    bpy.ops.wm.save_as_mainfile(filepath=str(out / (key + '_R15.blend')))
    print('R15_BUILD_OK', key, flush=True)


def render(sc, out, key, rig):
    cam = sc.camera
    sc.render.resolution_x, sc.render.resolution_y = 900, 1000
    views = {'front': (Vector((0, -14, 1.2)), 0), 'three_q': (Vector((-8.5, -11, 1.6)), 0), 'side': (Vector((-14, -1.5, 1.2)), 0)}
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 7.2
    for n, (loc, _) in views.items():
        cam.location = loc
        cam.rotation_euler = (Vector((0, 0, .6)) - loc).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = str(out / 'work' / ('%s_R15_%s.png' % (key, n)))
        bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    argv = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['Goko']
    for k in argv:
        main(k)
