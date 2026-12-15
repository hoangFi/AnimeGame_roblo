"""V2 shoulder UV bridge and temple locks; body geometry remains the user's R6.
Also render an actual 12-angle inspection set and turntable image sequence.
"""
import bpy,json,math,shutil,sys
from pathlib import Path
from mathutils import Vector
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
import build_goko_r6 as base
OUT=base.ROOT/'assets/exports/Goko_R6_v2';TEX=OUT/'textures'

def texture_body(ob):
 bounds=old_texture(ob);m=base.mat('Goko_OrangeShoulderBridge',image=TEX/'Goko_ShoulderTop_Texture.png')
 index=len(ob.data.materials);ob.data.materials.append(m)
 names={g.index:g.name for g in ob.vertex_groups};normal=ob.matrix_world.to_3x3().inverted().transposed()
 uv=ob.data.uv_layers.active
 for p in ob.data.polygons:
  if all(any(names[g.group]=='Head' and g.weight>.5 for g in ob.data.vertices[i].groups) for i in p.vertices):
   n=(normal@p.normal).normalized()
   if not (abs(n.y)>abs(n.x) and abs(n.y)>abs(n.z) and n.y<0):
    p.material_index=1
    edge_u=.026 if n.x<=0 else .974
    for li in p.loop_indices:
     q=ob.matrix_world@ob.data.vertices[ob.data.loops[li].vertex_index].co
     v=(q.z-bounds['Head'][0][2])/(bounds['Head'][1][2]-bounds['Head'][0][2])
     uv.data[li].uv=(edge_u,.015+.97*v)
   continue
  if not all(any(names[g.group]=='Torso' and g.weight>.5 for g in ob.data.vertices[i].groups) for i in p.vertices):continue
  n=(normal@p.normal).normalized()
  if n.z>.35:
   p.material_index=index
   for li in p.loop_indices:
    q=ob.matrix_world@ob.data.vertices[ob.data.loops[li].vertex_index].co
    uv.data[li].uv=(.006+.988*(q.x+1)/2,.006+.988*(q.y+.5))
  elif n.z<-.35:p.material_index=4
 return bounds

def shot(name,eye,target,scale,res=(900,1000)):
 scene=bpy.context.scene;cam=scene.camera
 cam.location=eye;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
 scene.render.resolution_x,scene.render.resolution_y=res;scene.render.filepath=str(OUT/(name+'.png'));bpy.ops.render.render(write_still=True)

old_texture=base.texture_body
def main():
 TEX.mkdir(parents=True,exist_ok=True)
 for name in ('Goko_Body_Texture.png','Goko_Face_Texture.png'):shutil.copy2(base.TEX/name,TEX/name)
 base.OUT=OUT;base.TEX=TEX;base.texture_body=texture_body
 # Short layered strands on both temples, like the in-game reference; retain
 # the approved large outer silhouette and the three front fringe locks.
 extra=[]
 for s in (-1,1):
  extra.extend([
   ([(s*.53,-.1,3.03),(s*.66,-.29,2.91),(s*.68,-.43,2.73),(s*.65,-.46,2.51)],.31,.55,0),
   ([(s*.58,.2,2.95),(s*.69,.08,2.81),(s*.69,-.03,2.60),(s*.66,-.09,2.42)],.29,.6,0),
   ([(s*.58,.4,2.94),(s*.7,.32,2.79),(s*.71,.25,2.63),(s*.68,.18,2.48)],.29,.6,0),
  ])
 base.EXTRA_HAIR_LOCKS=extra;base.main()
 manifest=json.loads((OUT/'Manifest.json').read_text());manifest['name']='Goko R6 prototype v2'
 manifest['textures'].append('textures/Goko_ShoulderTop_Texture.png');manifest['changes']=['Top and bevel shoulder UVs show orange outer gi over navy undershirt','Six short temple hair locks','Torso bottom no longer assigned navy','Head sides sample skin margins of face texture','Body geometry and skin unchanged']
 (OUT/'Manifest.json').write_text(json.dumps(manifest,indent=2))
 views=[('01_Front',0,1.05),('02_FrontLeft',-math.pi/4,3.1),('03_Left',-math.pi/2,1.05),('04_BackLeft',-math.pi*3/4,3.1),('05_Back',math.pi,1.05),('06_BackRight',math.pi*3/4,3.1),('07_Right',math.pi/2,1.05),('08_FrontRight',math.pi/4,3.1)]
 for name,a,z in views:shot('Review_'+name,(math.sin(a)*17,-math.cos(a)*17,z),(0,.05,1.05),7.7)
 shot('Review_09_Top',(0,-.01,13),(0,.1,1.0),5.3,(1200,800))
 bpy.data.objects['PreviewFloor'].hide_render=True
 shot('Review_10_Underside',(3.4,-10,-3.9),(0,0,.7),7.5)
 bpy.data.objects['PreviewFloor'].hide_render=False
 shot('Review_11_Temple',(5,-4,3.8),(0,-.05,2.98),4.7)
 body=bpy.data.objects['Goko_Body'];hair=bpy.data.objects['Goko_Hair']
 hair.hide_render=True;mask=body.modifiers.new('TorsoOnlyInspection','MASK');mask.vertex_group='Torso'
 shot('Review_12_ShoulderUV',(2.8,-3.5,5.6),(0,0,1.5),3.9)
 body.modifiers.remove(mask);hair.hide_render=False
 # Restore a useful opening camera, with the model in its neutral rest pose.
 cam=bpy.context.scene.camera;cam.location=(-6,-16,4.7);cam.rotation_euler=(Vector((0,.05,1.05))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=7.7
 for screen in bpy.data.screens:
  for area in screen.areas:
   if area.type=='VIEW_3D':area.spaces.active.region_3d.view_perspective='CAMERA'
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Goko_R6.blend'))
 frames=OUT/'turntable_frames';frames.mkdir(exist_ok=True)
 for i in range(48):
  a=math.tau*i/48;shot('turntable_frames/frame_%03d'%i,(math.sin(a)*17,-math.cos(a)*17,3.8),(0,.05,1.05),7.7,(720,800))
 print('GOKO_V2_MULTIVIEW_READY',flush=True)

if __name__=='__main__':main()
