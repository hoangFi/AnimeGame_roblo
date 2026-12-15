"""Ban xem truoc Dragon Ball trong Blender (truoc khi dua vao Studio): 6 nhan vat, chieu cao + tu the lay tu
tools/DevArrangeAnimeImports.lua (HEIGHT, POSE) de Blender va Studio giong nhau.
Chay: blender -b --python tools/art/anime_lineup_preview.py
Ra: assets/exports/Anime_R6/DragonBall_Pose_Preview.blend + .png
(KHONG ghi de DragonBall_Lineup_Preview.blend: owner da chinh tay file do, ban sao DragonBall_Lineup_UserEdit_1819.blend)"""
import bpy, math, re
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
LUA = (ROOT / 'tools/DevArrangeAnimeImports.lua').read_text(encoding='utf-8')
OUT = ROOT / 'assets/exports/Anime_R6'
SRC = {'Goko': ROOT / 'assets/exports/Goko_R6_v8/Goko_R6.blend'}
for k in ('Kurilo', 'Gohen', 'Pikolo', 'ThePrince', 'Frezza'):
    SRC[k] = OUT / k / (k + '_R6.blend')


def lua_table(name):
    m = re.search(r'local %s = (\{[^\n]*\})' % name, LUA) or re.search(r'local %s = (\{.*?\n\})' % name, LUA, re.S)
    t = re.sub(r'--[^\n]*', '', m.group(1))
    t = re.sub(r'\{\s*"(\w)",\s*(-?[\d.]+)\s*\}', r'["\1", \2]', t)
    t = re.sub(r'\{(\s*\[[^{}]*?\]\s*(?:,\s*\[[^{}]*?\]\s*)*),?\s*\}', r'[\1]', t)
    t = re.sub(r'\["([^"]+)"\]\s*=', r'"\1":', t)
    t = re.sub(r'(?<![\w"])(\w+)\s*=', r'"\1":', t)
    return eval(t)


HEIGHT, POSE = lua_table('HEIGHT'), lua_table('POSE')
DISPLAY = {'ThePrince': 'The Prince'}
ORDER = ['Goko', 'Kurilo', 'Gohen', 'Pikolo', 'ThePrince', 'Frezza']
AX = {'R': Vector((-1, 0, 0)), 'U': Vector((0, 0, 1)), 'F': Vector((0, -1, 0))}  # truc nhan vat (mat huong -y)


BONE_ORDER = ['Head', 'Left Arm', 'Right Arm', 'Left Leg', 'Right Leg', 'Torso']  # Torso sau cung (giong Lua)


def pose(rig, spec):
    """Tra ve do ha nguoi (don vi Blender) de ban chan thap nhat cham san khi chan dang rong."""
    lift = [0.0, 0.0]
    bpy.context.view_layer.update()  # rig vua append: phai cap nhat pose truoc khi gan matrix (khong thi crash)
    for bone_name in BONE_ORDER:
        steps = spec.get(bone_name)
        pb = rig.pose.bones.get(bone_name)
        if not steps or not pb:
            continue
        p = pb.head.copy()  # khop hien tai (da theo Torso neu co)
        if 'Arm' in bone_name:
            p.z -= .5  # khop vai R6
        rot = Matrix.Identity(4)
        for axis, deg in steps:
            rot = Matrix.Rotation(math.radians(deg), 4, AX[axis]) @ rot
        if 'Leg' in bone_name:
            foot = Vector((0, 0, -2))
            lift[0 if 'Left' in bone_name else 1] = (rot.to_3x3() @ foot - foot).z
        target = Matrix.Translation(p) @ rot @ Matrix.Translation(-p) @ pb.matrix
        if pb.parent is None:  # xuong goc (Torso): gan pb.matrix lam Blender 5.2 crash -> dat basis truc tiep
            pb.matrix_basis = pb.bone.matrix_local.inverted() @ target
        else:
            pb.matrix = target
        bpy.context.view_layer.update()
    return max(0.0, min(lift))


def main():
    bpy.ops.wm.open_mainfile(filepath=str(SRC['Goko']))
    sc = bpy.context.scene
    for i, key in enumerate(ORDER):
        if key == 'Goko':
            objs = [o for o in sc.objects if o.name.startswith('Goko_')]
        else:
            with bpy.data.libraries.load(str(SRC[key])) as (src, dst):
                dst.objects = [n for n in src.objects if n.startswith(key + '_')]
            objs = [o for o in dst.objects if o]
            for o in objs:
                sc.collection.objects.link(o)
        rig = next(o for o in objs if o.type == 'ARMATURE')
        name = DISPLAY.get(key, key)
        s = HEIGHT.get(name, 5.1) / 5.1
        root = bpy.data.objects.new(name, None); sc.collection.objects.link(root)
        for o in objs:
            if o.parent is None:
                o.parent = root
        root.scale = (s, s, s)
        drop = pose(rig, POSE.get(name, {}))
        root.location = ((i - 2.5) * 4.6, 0, -2 + 2 * s - drop * s)
        print('PREVIEW', name, 'scale', round(s, 3), 'pose', list(POSE.get(name, {})))
    for o in sc.objects:
        if o.type == 'MESH' and o.name.startswith('Preview'):
            o.scale = (6, 3, 1)
    cam = sc.camera; cam.data.type = 'ORTHO'
    cam.location = (-6, -30, 6); cam.rotation_euler = (Vector((0, 0, .8)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.ortho_scale = 30
    sc.render.resolution_x, sc.render.resolution_y = 1800, 760
    sc.render.filepath = str(OUT / 'DragonBall_Pose_Preview.png')
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'DragonBall_Pose_Preview.blend'))
    print('LINEUP_PREVIEW_OK', flush=True)


main()
