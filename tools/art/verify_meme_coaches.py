"""Independent FBX/glTF reimport checks; no Roblox runtime is emulated here."""
import bpy,json,math,os
from pathlib import Path
from mathutils import Vector
OUT=Path(os.environ['COACH_ASSET_DIR']) if os.environ.get('COACH_ASSET_DIR') else Path(__file__).resolve().parents[2]/'assets/exports/MemeCoaches_10'
manifest=json.loads((OUT/os.environ.get('COACH_MANIFEST','Manifest.json')).read_text())
results=[]
for entry in manifest:
 key=entry['key'];folder=OUT/key
 for ext in ('fbx','gltf'):
  bpy.ops.wm.read_factory_settings(use_empty=True)
  file=folder/(key+'_Rigged.fbx' if ext=='fbx' else key+'.gltf')
  if ext=='fbx':bpy.ops.import_scene.fbx(filepath=str(file))
  else:bpy.ops.import_scene.gltf(filepath=str(file))
  rigs=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
  assert len(rigs)==1,(key,ext,'rig count')
  rig=rigs[0];shapes={b.custom_shape for b in rig.pose.bones if b.custom_shape}
  meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in shapes]
  assert len(meshes)==1,(key,ext,'body count',len(meshes))
  obj=meshes[0]
  assert len(rig.data.bones)==entry['bones'],(key,ext,'bone count')
  tris=sum(len(p.vertices)-2 for p in obj.data.polygons)
  assert tris==entry['triangles'],(key,ext,'triangle count',tris)
  assert obj.data.uv_layers and all(math.isfinite(x) for v in obj.data.vertices for x in v.co)
  assert all(v.groups and abs(sum(g.weight for g in v.groups)-1)<1e-4 for v in obj.data.vertices),(key,ext,'skin weights')
  assert all(0<=x<=1 for uv in obj.data.uv_layers.active.data for x in uv.uv),(key,ext,'UV range')
  images=[n.image for mat in obj.data.materials for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
  assert images and all(i.packed_file or Path(bpy.path.abspath(i.filepath)).exists() for i in images),(key,ext,'texture files')
  assert all(g.name in rig.data.bones for g in obj.vertex_groups),(key,ext,'unknown bone')
  # Evaluate actual deformed positions before/after, on every weighted body bone.
  dep=bpy.context.evaluated_depsgraph_get()
  before=[v.co.copy() for v in obj.evaluated_get(dep).data.vertices]
  deformed=[]
  for group in obj.vertex_groups:
   ids=[v.index for v in obj.data.vertices if any(g.group==group.index and g.weight>.5 for g in v.groups)]
   if not ids:continue
   bone=rig.pose.bones[group.name];bone.rotation_mode='XYZ';bone.rotation_euler[2]=.22
   bpy.context.view_layer.update()
   after=obj.evaluated_get(dep).data.vertices
   moved=max((after[i].co-before[i]).length for i in ids)
   assert moved>1e-5,(key,ext,group.name,'does not deform')
   assert all(math.isfinite(x) for i in ids for x in after[i].co)
   bone.rotation_euler=(0,0,0);bpy.context.view_layer.update();deformed.append(group.name)
  results.append({'coach':key,'format':ext,'triangles':tris,'bones':len(rig.data.bones),'weightedBonesTested':deformed,'uvTexturesWeights':'passed'})
  print('VERIFIED',key,ext,flush=True)
 data=json.loads((folder/(key+'.gltf')).read_text())
 for resource in data.get('buffers',[])+data.get('images',[]):assert (folder/resource['uri']).is_file(),resource
report={'assets':results,'RobloxStudio':'Not imported or runtime-tested. Studio sign-in unavailable.','rigNote':'Custom skinned NPC skeletons with R15 body bone names; not certified standard R15 avatars. Sahur face is bound to UpperTorso to keep the log continuous.'}
(OUT/'Validation.json').write_text(json.dumps(report,indent=2),encoding='utf-8')
print('COACH_EXPORTS_VALIDATED',len(results),flush=True)
