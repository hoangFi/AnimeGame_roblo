"""Inspect the user-supplied mesh without changing the source file."""
import bpy,bmesh,json,math,shutil
from pathlib import Path
from mathutils import Vector
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/Goko_R6_v3';REF=OUT/'source_hair';REF.mkdir(parents=True,exist_ok=True)
for name in ('goku hair.obj','goku hair.mtl','MeshesgokuBaseHair1_diff.png','MeshesgokuBaseHair1_nmap.png'):
 p=Path('C:/Users/HOANG PHI/Downloads')/name
 if p.exists():shutil.copy2(p,REF/name)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=str(REF/'goku hair.obj'),forward_axis='NEGATIVE_Z',up_axis='Y')
for ob in [o for o in bpy.context.scene.objects if o.type=='MESH']:
 bm=bmesh.new();bm.from_mesh(ob.data)
 remove=[f for f in bm.faces if 'MeshesgokuBaseHair1Mtl' not in ob.data.materials[f.material_index].name]
 bmesh.ops.delete(bm,geom=remove,context='FACES')
 bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
 bm.to_mesh(ob.data);bm.free();ob.data.update()
meshes=[o for o in bpy.context.scene.objects if o.type=='MESH'];points=[o.matrix_world@v.co for o in meshes for v in o.data.vertices]
lo=Vector(tuple(min(p[a] for p in points) for a in range(3)));hi=Vector(tuple(max(p[a] for p in points) for a in range(3)));c=(lo+hi)/2;h=max(hi-lo)
info={'bounds':[list(lo),list(hi)],'objects':[{'name':o.name,'vertices':len(o.data.vertices),'triangles':sum(len(p.vertices)-2 for p in o.data.polygons),'materials':[m.name for m in o.data.materials]} for o in meshes]}
(OUT/'Source_Hair_Inspection.json').write_text(json.dumps(info,indent=2));print(json.dumps(info),flush=True)
world=bpy.data.worlds.new('Inspection');world.use_nodes=True;world.node_tree.nodes['Background'].inputs['Strength'].default_value=.7;bpy.context.scene.world=world
for o in meshes:
 if not o.data.materials:
  m=bpy.data.materials.new('Black');m.diffuse_color=(.025,.025,.03,1);o.data.materials.append(m)
bpy.ops.object.light_add(type='AREA',location=c+Vector((-h,-h,h)));lamp=bpy.context.object;lamp.data.energy=h*h*20;lamp.data.size=h;lamp.rotation_euler=(c-lamp.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.camera_add(location=c+Vector((h*.55,-h*2,h*.25)));cam=bpy.context.object;cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.type='ORTHO';cam.data.ortho_scale=h*1.4
scene=bpy.context.scene;scene.camera=cam;scene.render.engine='BLENDER_EEVEE';scene.render.resolution_x=1000;scene.render.resolution_y=900;scene.render.resolution_percentage=100
scene.render.filepath=str(OUT/'Source_Hair_Preview.png');bpy.ops.render.render(write_still=True)
