"""Import every exported FBX independently, so validation covers saved files."""
import json
import math
from pathlib import Path
import bpy
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'assets/exports/StationModels_20'
results=[]
for i in range(1,21):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=str(OUT/f'Style_{i:02d}.fbx'))
    meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
    assert meshes and all(o.data.materials for o in meshes)
    assert all(math.isfinite(c) for o in meshes for v in o.data.vertices for c in v.co)
    count=sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in meshes)
    assert count>500
    results.append({'id':i,'mesh_objects':len(meshes),'triangles':count,'reimport':'passed'})
(OUT/'FBX_Validation.json').write_text(json.dumps(results,indent=2),encoding='utf-8')
print('FBX REIMPORT PASS: all 20 saved assets')
