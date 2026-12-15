"""Xuat FBX R15 cho 6 nhan vat Dragon Ball (sau khi owner duyet dang trong Blender).
Moi nhan vat -> assets/exports/Anime_R15/<Key>/
  <Key>_R15_Posed.fbx   dang da 'nuong' vao tu the goc (rest = dang) -> import vao Studio la thay dang ngay, khong can script xoay
  <Key>_R15_Rigged.fbx  tu the dung thang + 15 xuong R15 (de lam animation ve sau)
Chay: blender -b --python tools/art/anime_r15_export.py [-- Goko Kurilo ...]"""
import bpy, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/exports/Anime_R15'
KEYS = ['Goko', 'Kurilo', 'Gohen', 'Pikolo', 'ThePrince', 'Frezza']


def opaque(objs):
    """Texture co kenh alpha < 1 (vd Goko_HairAtlas: den + mat na trong suot) -> FBX noi Alpha vao vat lieu,
    Studio/Blender ve toc trong suot. Ep alpha = 1 (giu nguyen mau) roi pack lai."""
    for o in objs:
        for m in (o.data.materials if o.type == 'MESH' else []):
            for n in (m.node_tree.nodes if m and m.use_nodes else []):
                im = getattr(n, 'image', None)
                if n.type != 'TEX_IMAGE' or not im or im.channels < 4:
                    continue
                px = list(im.pixels)
                if min(px[3::4]) < 1:
                    px[3::4] = [1.0] * (len(px) // 4)
                    im.pixels[:] = px
                    im.pack()
                    print('OPAQUE', im.name, flush=True)


def export(key, path):
    sc = bpy.context.scene
    keep = [o for o in sc.objects if o.name.startswith(key + '_') and o.type in ('MESH', 'ARMATURE')]
    opaque(keep)
    for o in sc.objects:
        o.select_set(o in keep)
    bpy.context.view_layer.objects.active = next(o for o in keep if o.type == 'ARMATURE')
    bpy.ops.export_scene.fbx(filepath=str(path), use_selection=True, object_types={'MESH', 'ARMATURE'},
                             add_leaf_bones=False, bake_anim=False, axis_forward='-Z', axis_up='Y',
                             path_mode='COPY', embed_textures=True)
    print('FBX', path.name, round(path.stat().st_size / 1024), 'KB', [o.name for o in keep], flush=True)


def bake_pose(key):
    """Ap dang hien tai thanh tu the goc: mesh deform xong -> armature_apply -> gan lai modifier."""
    sc = bpy.context.scene
    rig = sc.objects[key + '_R15_Rig']
    meshes = [o for o in sc.objects if o.type == 'MESH' and o.parent == rig]
    for o in meshes:
        bpy.context.view_layer.objects.active = o
        for m in list(o.modifiers):
            if m.type == 'ARMATURE':
                with bpy.context.temp_override(object=o, active_object=o):
                    bpy.ops.object.modifier_apply(modifier=m.name)
    bpy.context.view_layer.objects.active = rig
    with bpy.context.temp_override(object=rig, active_object=rig):
        bpy.ops.object.mode_set(mode='POSE')
        bpy.ops.pose.armature_apply(selected=False)
        bpy.ops.object.mode_set(mode='OBJECT')
    for o in meshes:
        m = o.modifiers.new('Armature', 'ARMATURE'); m.object = rig


def main(keys):
    for key in keys:
        d = OUT / key
        bpy.ops.wm.open_mainfile(filepath=str(d / (key + '_R15_Rest.blend')))
        export(key, d / (key + '_R15_Rigged.fbx'))
        bpy.ops.wm.open_mainfile(filepath=str(d / (key + '_R15.blend')))
        bake_pose(key)
        export(key, d / (key + '_R15_Posed.fbx'))  # khong luu de len <Key>_R15.blend
    print('R15_EXPORT_OK', flush=True)


if __name__ == '__main__':
    main(sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else KEYS)
