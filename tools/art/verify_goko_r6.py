"""Round-trip verification of the real R6 prototype, original body and skin."""
import bpy,json,math,sys,os
from pathlib import Path
from mathutils import Vector,kdtree
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
from build_goko_r6 import OUT,SOURCE,body_fingerprint
if os.environ.get('GOKO_ASSET_DIR'):OUT=Path(os.environ['GOKO_ASSET_DIR'])
manifest=json.loads((OUT/'Manifest.json').read_text())
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=str(SOURCE))
source=next(o for o in bpy.context.scene.objects if o.type=='MESH')
assert len(source.data.vertices)==545
original=[source.matrix_world@v.co for v in source.data.vertices]
kd=kdtree.KDTree(len(original))
for i,p in enumerate(original):kd.insert(p,i)
kd.balance()

def meshes_and_rig():
 rigs=[o for o in bpy.context.scene.objects if o.type=='ARMATURE'];assert len(rigs)==1
 shapes={b.custom_shape for b in rigs[0].pose.bones if b.custom_shape}
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH' and o not in shapes]
 return meshes,rigs[0]
def deformed(obj):
 dep=bpy.context.evaluated_depsgraph_get();bpy.context.view_layer.update()
 return [v.co.copy() for v in obj.evaluated_get(dep).data.vertices]
reports={}
for kind in ('blend','fbx','gltf'):
 if kind=='blend':bpy.ops.wm.open_mainfile(filepath=str(OUT/'Goko_R6.blend'))
 else:
  bpy.ops.wm.read_factory_settings(use_empty=True)
  if kind=='fbx':bpy.ops.import_scene.fbx(filepath=str(OUT/'Goko_R6_Rigged.fbx'))
  else:bpy.ops.import_scene.gltf(filepath=str(OUT/'Goko_R6.gltf'))
 meshes,rig=meshes_and_rig()
 meshes=[o for o in meshes if o.name!='PreviewFloor']
 assert len(meshes)==2,(kind,[o.name for o in meshes])
 body=next(o for o in meshes if 'Body' in o.name);hair=next(o for o in meshes if 'Hair' in o.name)
 assert len(rig.data.bones)==len(manifest['bones'])
 if kind=='blend':
  assert body_fingerprint(body)==manifest['bodyFingerprint'],'Original body/skin altered'
  if any('ShoulderTop' in t for t in manifest['textures']):
   names={g.index:g.name for g in body.vertex_groups};nm=body.matrix_world.to_3x3().inverted().transposed();top_count=0
   for p in body.data.polygons:
    if all(any(names[g.group]=='Head' and g.weight>.5 for g in body.data.vertices[i].groups) for i in p.vertices):
     n=(nm@p.normal).normalized()
     if not (abs(n.y)>abs(n.x) and abs(n.y)>abs(n.z) and n.y<0):
      us=[body.data.uv_layers.active.data[li].uv.x for li in p.loop_indices]
      assert max(us)-min(us)<1e-5,'Skin margins interpolate across facial features on back of head'
    if all(any(names[g.group]=='Torso' and g.weight>.5 for g in body.data.vertices[i].groups) for i in p.vertices):
     n=(nm@p.normal).normalized()
     if n.z>.35:
      assert body.data.materials[p.material_index].name.startswith('Goko_OrangeShoulderBridge')
      assert all(0<=c<=1 for li in p.loop_indices for c in body.data.uv_layers.active.data[li].uv)
      top_count+=1
   assert top_count>0
 tris=sum(len(p.vertices)-2 for o in meshes for p in o.data.polygons)
 assert tris==manifest['bodyTriangles']+manifest['hairTriangles'],(kind,tris)
 error=max(kd.find(body.matrix_world@v.co)[2] for v in body.data.vertices)
 assert error<.0002,(kind,'Body coordinates changed',error)
 for obj in meshes:
  assert obj.data.uv_layers and obj.data.materials
  assert all(v.groups and abs(sum(g.weight for g in v.groups)-1)<1e-4 for v in obj.data.vertices)
  assert all(math.isfinite(c) for v in obj.data.vertices for c in v.co)
 images=[n.image for m in body.data.materials for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image]
 assert len(images)>=2 and all(i.packed_file or Path(bpy.path.abspath(i.filepath)).exists() for i in images)
 # Pose each of the six driven R6 bones. Hair follows only the head hierarchy.
 posed=[]
 for name in ('Torso','Head','Left Arm','Right Arm','Left Leg','Right Leg'):
  before=deformed(body);hair_before=deformed(hair)
  bone=rig.pose.bones[name];bone.rotation_mode='XYZ';bone.rotation_euler[0]=.25
  after=deformed(body);hair_after=deformed(hair)
  moved=max((a-b).length for a,b in zip(before,after));hair_moved=max((a-b).length for a,b in zip(hair_before,hair_after))
  assert moved>.01,(kind,name,'No body deformation')
  if name=='Head':assert hair_moved>.05,(kind,'Hair does not follow head')
  if 'Arm' in name or 'Leg' in name:assert hair_moved<1e-4,(kind,name,'Limb pulls hair')
  bone.rotation_euler=(0,0,0);bpy.context.view_layer.update();posed.append(name)
 reports[kind]={'triangles':tris,'bodyCoordinateMaxError':error,'texturesUVWeights':'passed','posedBones':posed,'hairFollowsHeadOnly':'passed'}
 print('GOKO_VERIFIED',kind,flush=True)
data=json.loads((OUT/'Goko_R6.gltf').read_text())
for resource in data.get('buffers',[])+data.get('images',[]):assert (OUT/resource['uri']).exists()
reports['RobloxStudio']='Not imported or runtime-tested. Use 3D Importer as a custom skinned NPC; source bone names may require mapping.'
(OUT/'Validation.json').write_text(json.dumps(reports,indent=2))
print('GOKO_R6_VALIDATED',json.dumps(reports),flush=True)
