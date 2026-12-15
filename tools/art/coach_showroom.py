"""One editable Blender scene containing all ten separate imported coach rigs."""
import bpy,json,sys,os
from pathlib import Path
from mathutils import Vector
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
from build_meme_coaches import OUT,stage
if os.environ.get('COACH_ASSET_DIR'):OUT=Path(os.environ['COACH_ASSET_DIR'])
bpy.ops.wm.read_factory_settings(use_empty=True)
camera=stage();camera.data.ortho_scale=37
camera.location=(0,-29,25);camera.rotation_euler=(Vector((0,3.5,3))-camera.location).to_track_quat('-Z','Y').to_euler()
bpy.context.scene.render.resolution_x=1800;bpy.context.scene.render.resolution_y=1050
for i,e in enumerate(json.loads((OUT/'Manifest.json').read_text())):
 key=e['key']
 with bpy.data.libraries.load(str(OUT/key/(key+'.blend')),link=False) as (src,dst):
  dst.objects=[n for n in src.objects if n in (key+'_Rig',key+'_Body')]
 for ob in dst.objects:bpy.context.collection.objects.link(ob)
 rig=next(o for o in dst.objects if o.type=='ARMATURE');rig.location=((i%5-2)*6.5,0 if i<5 else 9,0)
 d=bpy.data.lights.new(key+'_Softbox','AREA');d.energy=950;d.size=5;d.use_shadow=False
 o=bpy.data.objects.new(key+'_Softbox',d);bpy.context.collection.objects.link(o);o.location=rig.location+Vector((-2,-4,10));o.rotation_euler=(rig.location+Vector((0,0,3))-o.location).to_track_quat('-Z','Y').to_euler()
bpy.ops.object.select_all(action='DESELECT')
for screen in bpy.data.screens:
 for area in screen.areas:
  if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA'
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'MemeCoaches_All10.blend'))
bpy.context.scene.render.filepath=str(OUT/'Coach_Showroom_3D.png');bpy.ops.render.render(write_still=True)
print('COACH_SHOWROOM_READY')
