"""Chuyen 6 nhan vat Dragon Ball (khoi R6 + texture GPT, owner da duyet) sang dang CAST cua game
(giong tools/art/build_cast.py): 15 khuc R15 rieng + atlas than + texture dau (+ toc, + duoi Frezza).
Game han tung khuc vao rig R15 that (Humanoid + Motor6D) -> chay duoc toan bo animation BallerAnims.

Bo cuc khuc (toa do HumanoidRootPart, Y len, +X = ben PHAI nhan vat, -Z = mat truoc), giong build_cast.py:
  UpperTorso y -0.6..1.0 · LowerTorso -1.0..-0.6 · tay x +-1.5: UpperArm 0..1 · LowerArm -0.75..0 · Hand -1..-0.75
  chan x +-0.5: UpperLeg -2.05..-1 · LowerLeg -2.882..-2.05 · Foot -3.192..-2.882 (chan R6 dai 2 -> keo dai x1.096)
Moi khuc luu theo toa do CUC BO cua part (tru PART_CENTER), mat cat o khop duoc bit lai bang mau ngay canh vet cat.

Chay: blender -b --python tools/art/anime_cast_export.py [-- Goko ...]
Ra:   assets/ballers/<key>/<Part>.mesh, body_atlas.png, head_{default,Determined,Hype}.png, Hair.mesh + hair.png,
      (Frezza) Tail.mesh + tail.png, info.json, preview.png"""
import bpy, bmesh, json, math, shutil, struct, sys
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/ballers'
SRC = {'Goko': ROOT / 'assets/exports/Goko_R6_v8/Goko_R6.blend'}
for _k in ('Kurilo', 'Gohen', 'Pikolo', 'ThePrince', 'Frezza'):
    SRC[_k] = ROOT / 'assets/exports/Anime_R6' / _k / (_k + '_R6.blend')
CAST_KEY = {'Goko': 'goko', 'Kurilo': 'kurilo', 'Gohen': 'gohen', 'Pikolo': 'pikolo', 'ThePrince': 'theprince', 'Frezza': 'frezza'}
CAT_ID = {'Kurilo': '101', 'Gohen': '102', 'Pikolo': '103', 'ThePrince': '104', 'Goko': '105', 'Frezza': '106'}

PART_CENTER = {  # = build_cast.PART_CENTER
    "LowerTorso": (0, -0.8, 0), "UpperTorso": (0, 0.2, 0), "Head": (0, 1.586, 0),
    "LeftUpperArm": (-1.5, 0.369, 0), "LeftLowerArm": (-1.5, -0.224, 0), "LeftHand": (-1.5, -0.85, 0),
    "RightUpperArm": (1.5, 0.369, 0), "RightLowerArm": (1.5, -0.224, 0), "RightHand": (1.5, -0.85, 0),
    "LeftUpperLeg": (-0.5, -1.421, 0), "LeftLowerLeg": (-0.5, -2.201, 0), "LeftFoot": (-0.5, -2.85, 0),
    "RightUpperLeg": (0.5, -1.421, 0), "RightLowerLeg": (0.5, -2.201, 0), "RightFoot": (0.5, -2.85, 0),
}
GROUND = -3.192
LEG_K = (-1.0 - GROUND) / 2.0  # chan R6 dai 2 stud -> dai bang chan cast
WAIST, ELBOW, WRIST, KNEE, ANKLE = -0.6, 0.0, -0.75, -2.05, GROUND + 0.31
ATTACH = {'Hair': 'Head', 'Tail': 'LowerTorso'}  # khuc phu -> khuc R15 duoc han vao


def to_hrp(v):
    """Blender (z len, mat -y, +x = trai nhan vat, than 0..2) -> HRP Roblox."""
    return Vector((-v.x, v.z - 1.0, v.y))


def stretch_leg(p):
    return Vector((p.x, -1.0 + (p.y + 1.0) * LEG_K, p.z)) if p.y < -1.0 + 1e-6 else p


def leg_cut_z(y_cast):
    """Do cao cat trong Blender (truoc khi keo chan) ung voi y cua cast."""
    return 1.0 + (-1.0 + (y_cast + 1.0) / LEG_K)


def part_of(group, y):
    if group == 'Head':
        return 'Head'
    if group == 'Torso':
        return 'UpperTorso' if y > WAIST else 'LowerTorso'
    side = 'Right' if group.startswith('Right') else 'Left'
    if 'Arm' in group:
        return side + ('UpperArm' if y > ELBOW else 'LowerArm' if y > WRIST else 'Hand')
    return side + ('UpperLeg' if y > KNEE else 'LowerLeg' if y > ANKLE else 'Foot')


# mat cat can bit: khuc -> [(y, huong phap tuyen y)]
CAPS = {'UpperTorso': [(WAIST, -1)], 'LowerTorso': [(WAIST, 1)]}
for _s in ('Left', 'Right'):
    CAPS[_s + 'UpperArm'] = [(ELBOW, -1)]
    CAPS[_s + 'LowerArm'] = [(ELBOW, 1), (WRIST, -1)]
    CAPS[_s + 'Hand'] = [(WRIST, 1)]
    CAPS[_s + 'UpperLeg'] = [(KNEE, -1)]
    CAPS[_s + 'LowerLeg'] = [(KNEE, 1), (ANKLE, -1)]
    CAPS[_s + 'Foot'] = [(ANKLE, 1)]


class Mesh:
    def __init__(self):
        self.p, self.n, self.uv, self.f = [], [], [], []

    def tri(self, pts, nrm, uvs, face_n):
        a, b, c = pts
        if (b - a).cross(c - a).dot(face_n) < 0:
            pts, nrm, uvs = pts[::-1], nrm[::-1], uvs[::-1]
        base = len(self.p)
        self.p += [tuple(q) for q in pts]
        self.n += [tuple(q) for q in nrm]
        self.uv += [tuple(q) for q in uvs]
        self.f.append((base, base + 1, base + 2))


def write_mesh_v2(m, path):
    with open(path, 'wb') as f:
        f.write(b"version 2.00\n")
        f.write(struct.pack("<HBBII", 12, 40, 12, len(m.p), len(m.f)))
        for (x, y, z), (nx, ny, nz), (u, v) in zip(m.p, m.n, m.uv):
            f.write(struct.pack("<fff fff fff BBBB", x, y, z, nx, ny, nz, u, v, 0.0, 255, 255, 255, 255))
        for a, b, c in m.f:
            f.write(struct.pack("<III", a, b, c))


def detach(o):
    mw = o.matrix_world.copy()
    for md in list(o.modifiers):
        if md.type == 'ARMATURE':
            o.modifiers.remove(md)
    o.parent = None
    o.data.transform(mw)
    o.matrix_world.identity()


def cut(body):
    """Cat than R6 tai cac ranh gioi khuc cast (toa do Blender)."""
    me = body.data
    bm = bmesh.new(); bm.from_mesh(me)
    dl = bm.verts.layers.deform.verify()
    gi = {g.name: g.index for g in body.vertex_groups}
    plans = [('Torso', 1.0 + WAIST), ('Left Arm', 1.0 + ELBOW), ('Left Arm', 1.0 + WRIST), ('Right Arm', 1.0 + ELBOW),
             ('Right Arm', 1.0 + WRIST), ('Left Leg', leg_cut_z(KNEE)), ('Left Leg', leg_cut_z(ANKLE)),
             ('Right Leg', leg_cut_z(KNEE)), ('Right Leg', leg_cut_z(ANKLE))]
    for g, z in plans:
        faces = [f for f in bm.faces if all(gi[g] in v[dl] and v[dl][gi[g]] > .5 for v in f.verts)]
        geom = list({v for f in faces for v in f.verts}) + list({e for f in faces for e in f.edges}) + faces
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, z), plane_no=(0, 0, 1))
    bm.to_mesh(me); bm.free(); me.update()


def collect(obj, part_fn, leg_groups=()):
    """-> {part: Mesh} toa do cuc bo cua part. part_fn(group, centroid_y) -> ten khuc."""
    me = obj.data
    uvl = me.uv_layers.active.data
    cn = me.corner_normals if hasattr(me, 'corner_normals') else None
    groups = {g.index: g.name for g in obj.vertex_groups}

    def grp(vi):
        gs = me.vertices[vi].groups
        return groups[max(gs, key=lambda g: g.weight).group] if len(gs) else None
    out = {}
    raw = {}  # part -> list of (pts, nrm, uv, face_n) toa do HRP (de bit mat cat)
    for poly in me.polygons:
        g = grp(poly.vertices[0])
        pts, nrm, uvs = [], [], []
        for li in poly.loop_indices:
            vi = me.loops[li].vertex_index
            p = to_hrp(me.vertices[vi].co)
            if g in leg_groups:
                p = stretch_leg(p)
            pts.append(p)
            n = cn[li].vector if cn else poly.normal
            nrm.append(to_hrp(Vector(n)) + Vector((0, 1, 0)))  # to_hrp tru 1 o y -> cong lai
            u, v = uvl[li].uv
            uvs.append((u, 1.0 - v))
        fn = to_hrp(poly.normal) + Vector((0, 1, 0))
        cy = sum(p.y for p in pts) / len(pts)
        part = part_fn(g, cy)
        raw.setdefault(part, []).append((pts, nrm, uvs, fn))
    for part, faces in raw.items():
        c = Vector(PART_CENTER[ATTACH.get(part, part)])
        m = Mesh()
        for pts, nrm, uvs, fn in faces:
            for i in range(1, len(pts) - 1):
                m.tri([pts[0] - c, pts[i] - c, pts[i + 1] - c], [nrm[0], nrm[i], nrm[i + 1]], [uvs[0], uvs[i], uvs[i + 1]], fn)
        for y, sgn in CAPS.get(part, []):
            add_cap(m, faces, y - c.y, sgn, c)
        out[part] = m
    return out


def add_cap(m, faces, y, sgn, c):
    """Bit mat cat o do cao y (toa do cuc bo) bang 1 tu giac, mau = UV mat truoc ngay sat vet cat."""
    pts = [p - c for pts, _, _, _ in faces for p in pts]
    near = [p for p in pts if abs(p.y - y) < 1e-3]
    if not near:
        return
    x0, x1 = min(p.x for p in near), max(p.x for p in near)
    z0, z1 = min(p.z for p in near), max(p.z for p in near)
    best, uv = 9e9, (0.5, 0.5)  # UV dinh mat truoc (-Z) gan tam vet cat nhat, lui vao trong 1 chut
    for fp, _, fuv, fn in faces:
        if fn.z > -0.7:
            continue
        for p, u in zip(fp, fuv):
            q = p - c
            d = abs(q.y - (y - sgn * 0.06)) + abs(q.x - (x0 + x1) / 2) * 0.5
            if d < best:
                best, uv = d, u
    n = Vector((0, sgn, 0))
    corners = [Vector((x0, y, z0)), Vector((x1, y, z0)), Vector((x1, y, z1)), Vector((x0, y, z1))]
    for tri in ((0, 1, 2), (0, 2, 3)):
        m.tri([corners[i] for i in tri], [n] * 3, [uv] * 3, n)


def image_of(obj):
    for mat in obj.data.materials:
        for nd in (mat.node_tree.nodes if mat and mat.use_nodes else []):
            if nd.type == 'TEX_IMAGE' and nd.image:
                return nd.image
    return None


def save_image(img, path, opaque=False):
    img2 = img.copy()
    if opaque and img2.channels == 4:
        px = list(img2.pixels); px[3::4] = [1.0] * (len(px) // 4); img2.pixels[:] = px
    img2.filepath_raw = str(path); img2.file_format = 'PNG'; img2.save()


def export(key):
    ck = CAST_KEY[key]
    d = OUT / ck
    d.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(SRC[key]))
    sc = bpy.context.scene
    rig = next(o for o in sc.objects if o.type == 'ARMATURE')
    parts = [o for o in sc.objects if o.type == 'MESH' and o.parent == rig]
    for o in parts:
        detach(o)
    body = next(o for o in parts if o.name.endswith('_Body'))
    cut(body)
    meshes = collect(body, part_of, leg_groups=('Left Leg', 'Right Leg'))
    tris = {}
    for part, m in meshes.items():
        write_mesh_v2(m, d / (part + '.mesh'))
        tris[part] = len(m.f)
    atlas = image_of(body)
    save_image(atlas, d / 'body_atlas.png')
    for e in ('default', 'Determined', 'Hype'):  # dau dung chung atlas than (mat ve san tren atlas)
        shutil.copyfile(d / 'body_atlas.png', d / ('head_%s.png' % e))
    extra = {}
    for o in parts:
        if o is body:
            continue
        kind = 'Tail' if o.name.endswith('_Tail') else 'Hair'
        mm = collect(o, lambda g, y, kind=kind: kind)[kind]
        write_mesh_v2(mm, d / (kind + '.mesh'))
        save_image(image_of(o), d / (kind.lower() + '.png'), opaque=True)
        tris[kind] = len(mm.f)
        extra[kind] = ATTACH[kind]
    info = {'key': ck, 'id': CAT_ID[key], 'name': key, 'source': str(SRC[key].relative_to(ROOT)), 'tris': tris,
            'total_tris': sum(tris.values()), 'extra': extra, 'leg_stretch': round(LEG_K, 4)}
    (d / 'info.json').write_text(json.dumps(info, indent=1))
    preview(key, d)
    print('CAST_OK', ck, info['total_tris'], 'tris', sorted(tris), flush=True)


def read_mesh_v2(path):
    b = path.read_bytes()
    i = b.index(b'\n') + 1
    _, _, _, nv, nf = struct.unpack_from("<HBBII", b, i); i += 12
    verts, uvs = [], []
    for k in range(nv):
        x, y, z, nx, ny, nz, u, v, w = struct.unpack_from("<fffffffff", b, i); i += 40
        verts.append((x, y, z)); uvs.append((u, v))
    faces = [struct.unpack_from("<III", b, i + 12 * k) for k in range(nf)]
    return verts, uvs, faces


def preview(key, d):
    """Lap lai cast tu cac file .mesh vua ghi (dung tam khuc) va chup 1 anh de kiem tra."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    imgs = {n: bpy.data.images.load(str(d / f)) for n, f in (('body', 'body_atlas.png'), ('hair', 'hair.png'), ('tail', 'tail.png'))
            if (d / f).exists()}
    mats = {}
    for n, im in imgs.items():
        mt = bpy.data.materials.new(n); mt.use_nodes = True
        tx = mt.node_tree.nodes.new('ShaderNodeTexImage'); tx.image = im; tx.interpolation = 'Closest'
        mt.node_tree.links.new(tx.outputs['Color'], mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
        mats[n] = mt
    for f in sorted(d.glob('*.mesh')):
        part = f.stem
        verts, uvs, faces = read_mesh_v2(f)
        c = Vector(PART_CENTER[ATTACH.get(part, part)])
        me = bpy.data.meshes.new(part)
        me.from_pydata([(x + c.x, -(z + c.z), y + c.y) for x, y, z in verts], [], faces)  # HRP -> Blender (nhin tu truoc)
        uv = me.uv_layers.new()
        for poly in me.polygons:
            for li in poly.loop_indices:
                u, v = uvs[me.loops[li].vertex_index]; uv.data[li].uv = (u, 1 - v)
        me.materials.append(mats['hair' if part == 'Hair' else 'tail' if part == 'Tail' else 'body'])
        ob = bpy.data.objects.new(part, me); sc.collection.objects.link(ob)
    cam = bpy.data.objects.new('C', bpy.data.cameras.new('C')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 7.5
    sun = bpy.data.objects.new('S', bpy.data.lights.new('S', 'SUN')); sc.collection.objects.link(sun)
    sun.rotation_euler = (0.9, 0.15, -0.5); sun.data.energy = 3.5
    sc.world = bpy.data.worlds.new('W'); sc.world.color = (.45, .47, .52)
    sc.render.resolution_x, sc.render.resolution_y = 600, 700
    shots = []
    for name, loc in (('front', (0, 14, 0.2)), ('three_q', (9, 11, 1.5)), ('back', (0, -14, 0.2))):
        # luu y: tu HRP doi sang Blender o tren dao truc z -> mat nhan vat huong +y Blender
        cam.location = loc
        cam.rotation_euler = (Vector((0, 0, -0.4)) - Vector(loc)).to_track_quat('-Z', 'Y').to_euler()
        p = d / 'work' / ('preview_%s.png' % name); p.parent.mkdir(exist_ok=True)
        sc.render.filepath = str(p); bpy.ops.render.render(write_still=True); shots.append(p)


if __name__ == '__main__':
    keys = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else list(CAST_KEY)
    for k in keys:
        export(k)
    print('ANIME_CAST_DONE', flush=True)
