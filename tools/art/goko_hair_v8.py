"""Goko v8 = v7 + sua toc theo gop y owner (2026-12-04):
 - bo lop da dau cu (bi phong to + dich ra truoc 0.33 stud -> thanh cai gờ tron loi ra tren tran);
   KHONG them lop boc moi (owner: mau toc goc khong co, nhin nhu 1 lop mong boc quanh dau);
 - keo cac lon toc ngang tai / sau gay sat vao dau hon de khong con nhin 'bay bay'.
Chay: blender -b --python tools/art/goko_hair_v8.py"""
import bpy, bmesh, json, math, sys
from pathlib import Path
from collections import Counter

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from anime_scalp import scalp, hairline

ROOT = HERE.parents[1]
SRC = ROOT / 'assets/exports/Goko_R6_v7'
OUT = ROOT / 'assets/exports/Goko_R6_v8'
HEM = hairline(front=2.8, side=2.3, back=2.15, teeth=.05, teeth_n=9, teeth_span=60)
PULL = .3  # lon toc thap (z < 2.9) ngoai dau keo vao toi 30%
SCALP = False  # owner: mau goc khong co lop boc quanh dau -> khong them


def components(bm):
    seen, out = set(), []
    for v in bm.verts:
        if v in seen:
            continue
        st, comp = [v], []
        while st:
            q = st.pop()
            if q in seen:
                continue
            seen.add(q); comp.append(q); st.extend(e.other_vert(q) for e in q.link_edges)
        out.append(comp)
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.open_mainfile(filepath=str(SRC / 'Goko_R6.blend'))
    body, hair, rig = bpy.data.objects['Goko_Body'], bpy.data.objects['Goko_Hair'], bpy.data.objects['Goko_R6_Rig']
    me = hair.data
    uv = me.uv_layers.active
    ink_uv = Counter(tuple(round(c, 4) for c in uv.data[p.loop_indices[0]].uv) for p in me.polygons).most_common(1)[0][0]
    bm = bmesh.new(); bm.from_mesh(me)
    uvl = bm.loops.layers.uv.active
    removed = 0
    for comp in components(bm):
        inside = all(abs(v.co.x) < .8 and -1 < v.co.y < .6 and 2.5 < v.co.z < 3.4 for v in comp)
        if inside:  # vo dau cu + 2 mieng tam giac thai duong
            removed += len(comp)
            bmesh.ops.delete(bm, geom=comp, context='VERTS')
    for v in bm.verts:
        w = max(0.0, min(1.0, (2.9 - v.co.z) / .45)) * PULL
        if abs(v.co.x) > .62:
            v.co.x = math.copysign(.62 + (abs(v.co.x) - .62) * (1 - w), v.co.x)
        if v.co.y > .62:
            v.co.y = .62 + (v.co.y - .62) * (1 - w)
    n_old = len(bm.verts)
    faces = scalp(bm, body, HEM) if SCALP else []
    for f in faces:
        f.smooth = False
        for lp in f.loops:
            lp[uvl].uv = ink_uv
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    bm.to_mesh(me); bm.free(); me.update()
    vg = hair.vertex_groups['Head']; vg.add(list(range(n_old, len(me.vertices))), 1, 'REPLACE')
    for o in bpy.context.scene.objects:
        o.select_set(o in (body, hair, rig))
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.fbx(filepath=str(OUT / 'Goko_R6_Rigged.fbx'), use_selection=True, object_types={'MESH', 'ARMATURE'},
                             add_leaf_bones=False, bake_anim=False, axis_forward='-Z', axis_up='Y', path_mode='COPY', embed_textures=True)
    bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=str(OUT / 'Goko_R6.blend'))
    m = json.loads((SRC / 'Manifest.json').read_text())
    m['name'] = 'Goko R6 prototype v8 (scalp fix)'
    m['hairVertices'] = len(me.vertices)
    m['hairFix_v8'] = {'removedOldCapVerts': removed, 'scalp': SCALP, 'pull': PULL}
    (OUT / 'Manifest.json').write_text(json.dumps(m, indent=2))
    print('GOKO_V8_OK removed', removed, 'verts', len(me.vertices), flush=True)


main()
