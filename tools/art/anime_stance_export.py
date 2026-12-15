"""Xuat dang dung (da duyet trong Blender, assets/exports/Anime_R15/<Key>/<Key>_R15.blend) thanh goc khop R15 cho game.
Moi khop: phep xoay CUC BO so voi khuc cha (khung nhan vat luc dung thang), doi sang truc Roblox
(+X = phai nhan vat, Y len, -Z = truoc), viet duoi dang Euler cho CFrame.Angles(x, y, z) (= Rx * Ry * Rz).
BallerR15 dung no qua tham so tu the `raw` (M = raw * tham so cu) -> clip BallerAnims tron duoc voi dang nay.
Chay: blender -b --python tools/art/anime_stance_export.py
Ra:   src/ReplicatedStorage/Shared/AnimeStances.lua"""
import bpy
from pathlib import Path
from mathutils import Matrix

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'assets/exports/Anime_R15'
OUT = ROOT / 'src/ReplicatedStorage/Shared/AnimeStances.lua'
KEYS = {'Goko': 'goko', 'Kurilo': 'kurilo', 'Gohen': 'gohen', 'Pikolo': 'pikolo', 'ThePrince': 'theprince', 'Frezza': 'frezza'}
JOINT = {'LowerTorso': 'Root', 'UpperTorso': 'Waist', 'Head': 'Neck'}
for s in ('Left', 'Right'):
    JOINT.update({s + 'UpperArm': s + 'Shoulder', s + 'LowerArm': s + 'Elbow', s + 'Hand': s + 'Wrist',
                  s + 'UpperLeg': s + 'Hip', s + 'LowerLeg': s + 'Knee', s + 'Foot': s + 'Ankle'})
B = Matrix(((-1, 0, 0), (0, 0, 1), (0, 1, 0)))  # Blender -> Roblox: (x, y, z) -> (-x, z, y)


def world_delta(pb):
    return pb.matrix.to_3x3() @ pb.bone.matrix_local.to_3x3().inverted()


def main():
    lines = ['-- TU DONG SINH boi tools/art/anime_stance_export.py tu cac dang owner da duyet trong Blender. Dung sua tay.',
             '-- Goc khop R15 (rad) cho CFrame.Angles(x, y, z), cuc bo so voi khuc cha; dung qua tu the { raw = ..., ground = true }.',
             'return {']
    for key, ck in KEYS.items():
        bpy.ops.wm.open_mainfile(filepath=str(SRC / key / (key + '_R15.blend')))
        rig = bpy.data.objects[key + '_R15_Rig']
        lines.append('\t%s = {' % ck)
        for pb in rig.pose.bones:
            r = world_delta(pb)
            if pb.parent:
                r = world_delta(pb.parent).inverted() @ r
            m = B @ r @ B.transposed()
            e = m.to_euler('ZYX')  # ma tran = Rx @ Ry @ Rz = CFrame.Angles(x, y, z)
            if max(abs(e.x), abs(e.y), abs(e.z)) < 1e-4:
                continue
            lines.append('\t\t%s = { %.4f, %.4f, %.4f },' % (JOINT[pb.name], e.x, e.y, e.z))
        lines.append('\t},')
    lines.append('}')
    OUT.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print('STANCES_OK', OUT, flush=True)


main()
