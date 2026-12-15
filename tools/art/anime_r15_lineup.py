"""Xem truoc hang 6 nhan vat Dragon Ball ban R15 (da tao dang) trong Blender, truoc khi dua vao Studio.
Lay tung file assets/exports/Anime_R15/<Key>/<Key>_R15.blend (da tao dang + ha chan cham san z=-2),
scale theo chieu cao than HEIGHT trong tools/DevArrangeAnimeImports.lua, xep 1 hang.
Chay: blender -b --python tools/art/anime_r15_lineup.py
Ra:   assets/exports/Anime_R15/DragonBall_R15_Lineup.blend + .png"""
import bpy, re, sys
from pathlib import Path
from mathutils import Matrix, Vector

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/exports/Anime_R15'
LUA = (ROOT / 'tools/DevArrangeAnimeImports.lua').read_text(encoding='utf-8')
ORDER = ['Goko', 'Kurilo', 'Gohen', 'Pikolo', 'ThePrince', 'Frezza']
NAME = 'DragonBall_R15_Lineup'
_a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else []
if _a:  # vd: -- DB_Villains_R15_Lineup Saibo AlienSoldier Ginyo Sello MajinBo
    NAME, ORDER = _a[0], _a[1:]
DISPLAY = {'ThePrince': 'The Prince', 'AlienSoldier': 'Alien Soldier', 'MajinBo': 'Majin Bo'}
HEIGHT = {(a or b): float(h) for a, b, h in re.findall(r'(?:\["([^"]+)"\]|(\w+))\s*=\s*([\d.]+)', re.search(r'local HEIGHT = \{([^}]*)\}', LUA).group(1))}


def main():
    bpy.ops.wm.open_mainfile(filepath=str(OUT / ORDER[0] / (ORDER[0] + '_R15.blend')))
    sc = bpy.context.scene
    for i, key in enumerate(ORDER):
        if i == 0:
            objs = [o for o in sc.objects if o.name.startswith(key + '_')]
        else:
            with bpy.data.libraries.load(str(OUT / key / (key + '_R15.blend'))) as (src, dst):
                dst.objects = [n for n in src.objects if n.startswith(key + '_')]
            objs = [o for o in dst.objects if o]
            for o in objs:
                sc.collection.objects.link(o)
        name = DISPLAY.get(key, key)
        s = HEIGHT.get(name, 5.1) / 5.1
        root = bpy.data.objects.new(name, None); sc.collection.objects.link(root)
        root.location = (0, 0, -2)  # diem san duoi chan -> scale giu chan cham san
        bpy.context.view_layer.update()
        for o in objs:
            if o.parent is None:
                o.parent = root
                o.matrix_parent_inverse = root.matrix_world.inverted()
        root.scale = (s, s, s)
        root.location = ((i - (len(ORDER) - 1) / 2) * 4.6, 0, -2)
        print('LINEUP', name, 'scale', round(s, 3))
    for o in sc.objects:
        if o.type == 'MESH' and o.name.startswith('Preview'):
            o.scale = (6, 3, 1)
    cam = sc.camera; cam.data.type = 'ORTHO'
    cam.location = (-6, -30, 6); cam.rotation_euler = (Vector((0, 0, .8)) - cam.location).to_track_quat('-Z', 'Y').to_euler()
    cam.data.ortho_scale = 30
    sc.render.resolution_x, sc.render.resolution_y = 1800, 760
    sc.render.filepath = str(OUT / (NAME + '.png'))
    bpy.ops.render.render(write_still=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / (NAME + '.blend')))
    print('R15_LINEUP_OK', flush=True)


main()
