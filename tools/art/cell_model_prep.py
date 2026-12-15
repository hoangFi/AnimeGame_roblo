"""Sello v3 (2026-12-11): owner xuat model Cell tu Studio (C:/Users/.../Downloads/CELL.obj, ca place) -> tach phan Cell.
Nguon (ban sao): assets/source/CELL_obj/CELL.obj + Cell1_diff.png. Nhom OBJ: '1' = dau, '2'..'6' = 6 khoi R6 (ao quan),
'Cell1' = mu/mao + vom toi + ma vang (mesh co texture), 'Wing11'/'Wing21' = 2 canh (mau Kd tim den, texture xam).
Lam 2 viec:
  1. Chup (ortho, emission) mat truoc/sau cua than, tay phai, chan phai -> work/cell/*.png; ghep atlas 6 o bang
     tools/art/cell_body_atlas.py -> textures/Body_Texture.png
  2. Gop Cell1 + 2 canh thanh 1 OBJ o toa do R6 pipeline (truoc = -Y, z 0..2 = than, dau 1.9..3.1), UV canh tro vao o mau
     tim den ve them goc atlas -> assets/exports/Anime_R6/Sello/model/Sello_CellParts.obj + Sello_CellParts.png
Chay: blender -b --python tools/art/cell_model_prep.py
LUU Y: model lay tu Toolbox/nguon ngoai - chua ro license, nhac owner truoc khi upload/publish.
"""
import bpy, math, shutil
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'assets/source/CELL_obj'
DST = ROOT / 'assets/exports/Anime_R6/Sello'
WORK = DST / 'work/cell'
WING_RGB = (26, 6, 58)  # ~ Kd (.0104, .001, .062) tuyen tinh -> sRGB, nang nhe cho khoi den thui
PATCH = (1000, 0, 1024, 24)  # o mau canh ve vao goc tren phai atlas Cell1 (vung nen den khong dung)


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.wm.obj_import(filepath=str(SRC / 'CELL.obj'), use_split_groups=True, use_split_objects=True)
    keep = {'Wing21', 'Wing11', 'Cell1', '1', '2', '3', '4', '5', '6'}
    for o in list(bpy.data.objects):
        if o.name.split('.')[0] not in keep:
            bpy.data.objects.remove(o)
    # file: tam than x=-2.61, y(sau->truoc)=12.56, day than z=5.53; canh nam phia -y -> quay 180 do quanh Z cho truoc = -Y
    T = Matrix.Rotation(math.pi, 4, 'Z') @ Matrix.Translation((2.61, -12.56, -5.53))
    for o in bpy.data.objects:
        o.data.transform(T @ o.matrix_world); o.matrix_world = Matrix.Identity(4)
    bpy.context.view_layer.update()
    return {o.name.split('.')[0]: o for o in bpy.data.objects}


def emission_only(o):
    for m in o.data.materials:
        nt = m.node_tree
        if any(n.type == 'EMISSION' for n in nt.nodes):
            continue  # vat lieu dung chung (than + chan) da doi roi
        tex = next((n for n in nt.nodes if n.type == 'TEX_IMAGE'), None)
        if tex is None:  # vat lieu khong gan anh trong file -> anh ao quan chung
            tex = nt.nodes.new('ShaderNodeTexImage'); tex.image = bpy.data.images.load(str(SRC / '1_diff.png'))
        keep = tex.name  # so sanh theo ten: wrapper bpy moi lan truy cap la doi tuong Python khac ('is' luon sai)
        for n in list(nt.nodes):
            if n.name != keep:
                nt.nodes.remove(n)
        em = nt.nodes.new('ShaderNodeEmission'); out = nt.nodes.new('ShaderNodeOutputMaterial')
        nt.links.new(tex.outputs['Color'], em.inputs['Color']); nt.links.new(em.outputs[0], out.inputs['Surface'])
        tex.interpolation = 'Linear'


def panels(objs):
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
    sc.view_settings.view_transform = 'Standard'; sc.render.film_transparent = False
    sc.world = bpy.data.worlds.new('w'); sc.world.color = (0, 0, 0)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'
    WORK.mkdir(parents=True, exist_ok=True)
    shots = {  # ten: (doi tuong, tam x, tam z, rong, cao)
        'torso': ('6', 0.0, 1.0, 2.0, 2.0), 'arm': ('2', -1.5, 1.0, 1.0, 2.0), 'leg': ('4', -.5, -1.0, 1.0, 2.0)}
    for name, (key, cx, cz, w, h) in shots.items():
        for o in bpy.data.objects:
            o.hide_render = o is not objs[key] and o.type == 'MESH'
        emission_only(objs[key])
        sc.render.resolution_x, sc.render.resolution_y = int(256 * w), int(256 * h)
        cam.data.ortho_scale = max(w, h)
        for side, y in (('front', -6), ('back', 6)):
            cam.location = (cx, y, cz)
            cam.rotation_euler = (Vector((cx, 0, cz)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
            sc.render.filepath = str(WORK / ('%s_%s.png' % (name, side)))
            bpy.ops.render.render(write_still=True)


def export_parts(objs):
    import numpy as np
    img = bpy.data.images.load(str(SRC / 'Cell1_diff.png'))
    w, h = img.size
    px = np.array(img.pixels[:]).reshape(h, w, 4)
    x0, y0, x1, y1 = PATCH  # toa do anh (goc tren trai) -> pixels Blender (goc duoi trai)
    px[h - y1:h - y0, x0:x1, :3] = [c / 255 for c in WING_RGB]; px[h - y1:h - y0, x0:x1, 3] = 1
    img.pixels = px.ravel().tolist()
    (DST / 'model').mkdir(parents=True, exist_ok=True)
    img.filepath_raw = str(DST / 'model/Sello_CellParts.png'); img.file_format = 'PNG'; img.save()
    uv = ((x0 + x1) / 2 / w, 1 - (y0 + y1) / 2 / h)
    for k in ('Wing11', 'Wing21'):
        o = objs[k]
        for d in o.data.uv_layers[0].data:
            d.uv = uv
        o.data.materials.clear(); o.data.materials.append(objs['Cell1'].data.materials[0])
    for o in bpy.data.objects:
        o.select_set(o.name.split('.')[0] in ('Cell1', 'Wing11', 'Wing21'))
    bpy.context.view_layer.objects.active = objs['Cell1']
    bpy.ops.object.join()
    o = bpy.context.active_object; o.name = 'Sello_CellParts'
    zs = [v.co.z for v in o.data.vertices]
    print('CELL_PARTS', len(o.data.vertices), 'verts', len(o.data.polygons), 'faces', 'z', round(min(zs), 3), round(max(zs), 3))
    bpy.ops.wm.obj_export(filepath=str(DST / 'model/Sello_CellParts.obj'), export_selected_objects=True, forward_axis='Y', up_axis='Z',
                          export_materials=False, export_normals=True, export_uv=True)


if __name__ == '__main__':
    objs = load()
    panels(objs)
    objs = load()  # nap lai (panels da thay vat lieu)
    export_parts(objs)
    print('CELL_PREP_OK', flush=True)
