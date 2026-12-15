"""Goko v7 = v6 + texture atlas cho Roblox.
Roblox MeshPart chi nhan 1 texture; Goko_Body v6 co 9 material (mat, ao, 4 mat than bake, 3 mau phang)
dung chung UV 0..1 -> Studio dan texture ao len ca nguoi. Script nay ghep tat ca vao 1 anh 1024 (o rieng
cho tung material, co vien dem chong lem), doi UV vao o do, gop thanh 1 material. Toc: anh nho 2 o mau.
Chay: blender -b --python tools/art/goko_atlas_v7.py"""
import bpy, json
import numpy as np
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'assets/exports/Goko_R6_v6'
OUT = ROOT / 'assets/exports/Goko_R6_v7'
S = 1024  # Roblox ha moi texture ve toi da 1024
G = 3     # vien dem (px) quanh moi o
# o atlas theo toa do pixel goc duoi-trai (giong UV): x0, y0, w, h
TILES = {
    'Goko_Face_Ink': (0, 512, 512, 512),
    'Goko_Outfit_Ink': (512, 512, 512, 512),
    'Goko_Torso_top_SharedEdges': (0, 320, 384, 192),
    'Goko_Torso_bottom_SharedEdges': (0, 128, 384, 192),
    'Goko_Torso_left_SharedEdges': (384, 128, 192, 384),
    'Goko_Torso_right_SharedEdges': (576, 128, 192, 384),
}
SWATCH = 32
SWATCH_ORIGIN = (800, 448)


def to_srgb(c):
    c = max(0.0, min(1.0, c))
    return c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055


def mat_image(m):
    for n in m.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image:
            return n.image
    return None


def base_color(m):
    b = m.node_tree.nodes.get('Principled BSDF')
    return tuple(to_srgb(x) for x in b.inputs['Base Color'].default_value[:3])


def pixels_of(img, w, h):
    tmp = img.copy()
    tmp.scale(w, h)
    a = np.array(tmp.pixels[:], dtype=np.float32).reshape(h, w, 4)
    bpy.data.images.remove(tmp)
    return a


def bake_atlas(obj, name, size, tiles, swatch_origin, rgba=None):
    rgba = rgba or {}
    me = obj.data
    atlas = np.zeros((size[1], size[0], 4), dtype=np.float32)
    atlas[..., 3] = 1
    rects = {}  # material index -> (uv offset, uv scale) hoac diem giua o mau
    sx, sy = swatch_origin
    for i, m in enumerate(me.materials):
        img = mat_image(m)
        if img and m.name in tiles:
            x0, y0, w, h = tiles[m.name]
            atlas[y0:y0 + h, x0:x0 + w] = pixels_of(img, w, h)  # lop ngoai = vien dem
            atlas[y0 + G:y0 + h - G, x0 + G:x0 + w - G] = pixels_of(img, w - 2 * G, h - 2 * G)
            rects[i] = ('tile', (x0 + G) / size[0], (y0 + G) / size[1], (w - 2 * G) / size[0], (h - 2 * G) / size[1])
        else:
            c = rgba.get(m.name) or base_color(m) + (1.0,)
            atlas[sy:sy + SWATCH, sx:sx + SWATCH] = c
            rects[i] = ('flat', (sx + SWATCH / 2) / size[0], (sy + SWATCH / 2) / size[1])
            print('SWATCH', obj.name, m.name, [round(v * 255) for v in c])
            sx += SWATCH + 8
    uv = me.uv_layers.active
    for p in me.polygons:
        r = rects[p.material_index]
        for li in p.loop_indices:
            if r[0] == 'tile':
                u, v = uv.data[li].uv
                uv.data[li].uv = (r[1] + u * r[3], r[2] + v * r[4])
            else:
                uv.data[li].uv = (r[1], r[2])
    img = bpy.data.images.new(name, size[0], size[1], alpha=bool(rgba))
    img.pixels = atlas.ravel()
    img.filepath_raw = str(OUT / 'textures' / (name + '.png'))
    img.file_format = 'PNG'
    img.save()
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    tex.extension = 'EXTEND'
    bsdf = nt.nodes['Principled BSDF']
    bsdf.inputs['Roughness'].default_value = 0.8
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    me.materials.clear()
    me.materials.append(mat)
    for p in me.polygons:
        p.material_index = 0
    return img


def main():
    (OUT / 'textures').mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(SRC / 'Goko_R6.blend'))
    body, hair = bpy.data.objects['Goko_Body'], bpy.data.objects['Goko_Hair']
    rig = bpy.data.objects['Goko_R6_Rig']
    bake_atlas(body, 'Goko_Atlas', (S, S), TILES, SWATCH_ORIGIN)
    # Toc: o trong suot -> lo MeshPart.Color (game dat mau toc, KiVFX doi sang vang khi bung suc);
    # mat highlight chi phu lop toi mo nen van giu khoi khi doi mau.
    bake_atlas(hair, 'Goko_HairAtlas', (96, 32), {}, (0, 0),
               rgba={'Goko_HairInk': (0.0, 0.0, 0.0, 0.0), 'Goko_HairFacet': (0.0, 0.0, 0.0, 0.35)})
    for o in bpy.context.scene.objects:
        o.select_set(o in (body, hair, rig))
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.fbx(filepath=str(OUT / 'Goko_R6_Rigged.fbx'), use_selection=True, object_types={'MESH', 'ARMATURE'},
                             add_leaf_bones=False, bake_anim=False, axis_forward='-Z', axis_up='Y', path_mode='COPY', embed_textures=True)
    bpy.ops.file.pack_all()
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'Goko_R6.blend'))
    sc = bpy.context.scene
    sc.render.filepath = str(OUT / 'Goko_v7_AtlasCheck.png')
    sc.render.resolution_x, sc.render.resolution_y = 900, 900
    bpy.ops.render.render(write_still=True)
    m = json.loads((SRC / 'Manifest.json').read_text())
    m['name'] = 'Goko R6 prototype v7 (Roblox atlas)'
    m['textures'] = ['textures/Goko_Atlas.png', 'textures/Goko_HairAtlas.png']
    m['atlas'] = {'size': S, 'gutter': G, 'tiles': TILES, 'note': '1 material per MeshPart for Roblox Import 3D'}
    m['RobloxStudio'] = 'Import 3D: FBX comes in at 100x (cm) -> ScaleTo to ~5.9 studs tall.'
    (OUT / 'Manifest.json').write_text(json.dumps(m, indent=2))
    print('GOKO_V7_ATLAS_OK', flush=True)


main()
