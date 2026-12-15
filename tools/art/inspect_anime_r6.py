"""Inspect the user-provided R6 rig and render its unchanged body proportions."""
import bpy,json,shutil
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/AnimeR6_Concepts';OUT.mkdir(parents=True,exist_ok=True)
src=Path('C:/Users/HOANG PHI/Downloads/roblox-r6/source/roblox-r6-rigged/source/r6_rigged.fbx')
shutil.copy2(src,OUT/'Reference_R6_Rigged.fbx')
bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=str(src))
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH'];rigs=[o for o in bpy.context.scene.objects if o.type=='ARMATURE']
points=[o.matrix_world@Vector(c) for o in meshes for c in o.bound_box]
lo=Vector(tuple(min(p[a] for p in points) for a in range(3)));hi=Vector(tuple(max(p[a] for p in points) for a in range(3)));target=(lo+hi)/2
report={'source':str(src),'meshes':[{'name':o.name,'dimensions':list(o.dimensions),'vertices':len(o.data.vertices)} for o in meshes],
 'rigs':[{'name':o.name,'bones':[b.name for b in o.data.bones]} for o in rigs],'bounds':[list(lo),list(hi)]}
(OUT/'R6_Reference_Inspection.json').write_text(json.dumps(report,indent=2));print(json.dumps(report),flush=True)
m=bpy.data.materials.new('NeutralReference');m.diffuse_color=(.55,.58,.63,1);m.use_nodes=True;m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.55,.58,.63,1)
for o in meshes:o.data.materials.clear();o.data.materials.append(m)
height=(hi-lo).z
bpy.ops.mesh.primitive_plane_add(size=height*6,location=(target.x,target.y,lo.z-.03));floor=bpy.context.object
fm=bpy.data.materials.new('Backdrop');fm.diffuse_color=(.7,.74,.8,1);floor.data.materials.append(fm)
world=bpy.data.worlds.new('ReferenceWorld');world.use_nodes=True;world.node_tree.nodes['Background'].inputs['Strength'].default_value=.6;bpy.context.scene.world=world
bpy.ops.object.light_add(type='AREA',location=target+Vector((-height,-height,height*1.5)));light=bpy.context.object;light.data.energy=height*height*30;light.data.size=height;light.rotation_euler=(target-light.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=target+Vector((height*.6,-height*2,height*.35)));cam=bpy.context.object;cam.rotation_euler=(target-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=height*1.45
scene=bpy.context.scene;scene.camera=cam;scene.render.engine='BLENDER_EEVEE';scene.render.resolution_x=1000;scene.render.resolution_y=1000;scene.render.resolution_percentage=100
scene.render.filepath=str(OUT/'Reference_R6_Proportions.png');bpy.ops.render.render(write_still=True)
print('R6_REFERENCE_READY')
