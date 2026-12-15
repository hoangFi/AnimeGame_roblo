"""V3: continuous torso UV surfaces + adapted user-provided OBJ hair."""
import bpy,bmesh,json,math,shutil,sys,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
import build_goko_r6 as base
OUT=base.ROOT/'assets/exports/Goko_R6_v3';TEX=OUT/'textures'
original_texture=base.texture_body

def texture_body(ob):
 bounds=original_texture(ob)
 slots={}
 for key,file in [('top','Goko_TorsoTop_Baked.png'),('bottom','Goko_TorsoBottom_Baked.png'),('left','Goko_TorsoLeft_Baked.png'),('right','Goko_TorsoRight_Baked.png')]:
  m=base.mat('Goko_Torso_'+key+'_SharedEdges',image=TEX/file)
  for n in m.node_tree.nodes:
   if n.type=='TEX_IMAGE':n.extension='EXTEND'
  slots[key]=len(ob.data.materials);ob.data.materials.append(m)
 names={g.index:g.name for g in ob.vertex_groups};nm=ob.matrix_world.to_3x3().inverted().transposed();uv=ob.data.uv_layers.active
 for p in ob.data.polygons:
  groups=[names[max(ob.data.vertices[i].groups,key=lambda g:g.weight).group] for i in p.vertices]
  n=(nm@p.normal).normalized();axis=max(range(3),key=lambda a:abs(n[a]))
  if all(g=='Head' for g in groups) and not (axis==1 and n.y<0):
   p.material_index=1;edge=.026 if n.x<=0 else .974
   for li in p.loop_indices:
    q=ob.matrix_world@ob.data.vertices[ob.data.loops[li].vertex_index].co
    v=(q.z-bounds['Head'][0][2])/(bounds['Head'][1][2]-bounds['Head'][0][2]);uv.data[li].uv=(edge,.015+.97*v)
  if not all(g=='Torso' for g in groups):continue
  if axis==1:continue
  key='top' if axis==2 and n.z>0 else 'bottom' if axis==2 else 'left' if n.x<0 else 'right'
  p.material_index=slots[key]
  width,height=(1024,512) if axis==2 else (512,1024)
  for li in p.loop_indices:
   q=ob.matrix_world@ob.data.vertices[ob.data.loops[li].vertex_index].co
   u,v=((q.x+1)/2,q.y+.5) if axis==2 else (q.y+.5,q.z/2)
   uv.data[li].uv=(.5/width+(1-1/width)*u,.5/height+(1-1/height)*v)
 return bounds

def hair(rig,body):
 previous=set(bpy.context.scene.objects)
 bpy.ops.wm.obj_import(filepath=str(OUT/'source_hair/goku hair.obj'),forward_axis='NEGATIVE_Z',up_axis='Y')
 imported=[o for o in bpy.context.scene.objects if o not in previous and o.type=='MESH'];assert len(imported)==1
 o=imported[0];bm=bmesh.new();bm.from_mesh(o.data)
 bad=[f for f in bm.faces if 'MeshesgokuBaseHair1Mtl' not in o.data.materials[f.material_index].name]
 bmesh.ops.delete(bm,geom=bad,context='FACES');bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
 # Imported OBJ also has a small flat plate sharing the hair material. Remove
 # flat low components after welding split UV vertices, not any long hair lock.
 bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=.0001)
 seen=set();remove=[]
 for v in bm.verts:
  if v in seen:continue
  stack=[v];component=[]
  while stack:
   q=stack.pop()
   if q in seen:continue
   seen.add(q);component.append(q);stack.extend(e.other_vert(q) for e in q.link_edges)
  ps=[o.matrix_world@q.co for q in component]
  if max(p.z for p in ps)<2 and max(p.z for p in ps)-min(p.z for p in ps)<1.5:remove.extend(component)
 bmesh.ops.delete(bm,geom=remove,context='VERTS');bm.to_mesh(o.data);bm.free()
 # Source is an asymmetrical fan around x=-10, front -Y after Y-up import.
 # Fit the head socket, then slightly shorten rear spikes and lift side tips.
 source_points=[o.matrix_world@v.co for v in o.data.vertices]
 for v,q in zip(o.data.vertices,source_points):
  x=(q.x+9.9972)*.067;y=q.y*.054-.25;z=q.z*.064+2.03
  rear=max(0,min(1,(y-.5)/1.2));y-=.15*rear
  x+=.035*math.sin(z*2.2)*max(0,(abs(x)-.6))
  z+=.05*rear+.025*math.sin(x*2)
  v.co=(x,y,z)
 o.matrix_world=Matrix.Identity(4);o.name='Goko_Hair'
 # Remove needle-like accidental slivers from the exported mesh, while keeping
 # the broad source hair locks and their pointed tips.
 bm=bmesh.new();bm.from_mesh(o.data)
 slivers=[]
 for f in bm.faces:
  longest=max(e.calc_length() for e in f.edges)
  if longest>.08 and longest*longest/max(f.calc_area(),1e-10)>500:slivers.append(f)
 bmesh.ops.delete(bm,geom=slivers,context='FACES');bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
 # Fit an inconspicuous scalp underlay to this R6 head. The supplied asset's
 # socket was made for a different head; the underlay fills temple gaps without
 # replacing its silhouette or adding the old procedural outer hair locks.
 hg=body.vertex_groups['Head'].index;cap={}
 for vertex in body.data.vertices:
  if not any(g.group==hg and g.weight>.5 for g in vertex.groups):continue
  q=body.matrix_world@vertex.co
  hem=2.62+.36*max(0,-q.y/.6)**4-.12*max(0,q.y/.6)
  cap[vertex.index]=bm.verts.new((q.x*1.045,q.y*1.045,max(q.z+.035,hem)))
 for polygon in body.data.polygons:
  if all(i in cap for i in polygon.vertices):
   vs=[cap[i] for i in polygon.vertices];a,b,c=(v.co for v in vs[:3])
   if (b-a).cross(c-a).length>1e-7:
    try:bm.faces.new(vs)
    except ValueError:pass
 for s in (-1,1):
  vs=[bm.verts.new(p) for p in [(s*.57,-.42,2.99),(s*.66,-.4,2.87),(s*.64,-.39,2.53),(s*.64,-.18,2.92)]]
  for face in [(0,1,2),(1,3,2),(3,0,2),(0,3,1)]:bm.faces.new([vs[i] for i in face])
 bm.to_mesh(o.data);bm.free()
 o.data.materials.clear()
 for name,col in [('Goko_HairInk',(.025,.029,.043)),('Goko_HairFacet',(.06,.065,.09))]:o.data.materials.append(base.mat(name,color=col))
 for p in o.data.polygons:p.use_smooth=False;p.material_index=1 if p.normal.x>.3 and p.normal.y<-.2 else 0
 bm=bmesh.new();bm.from_mesh(o.data);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(o.data);bm.free()
 if not o.data.uv_layers:o.data.uv_layers.new(name='HairUV')
 vg=o.vertex_groups.new(name='Head');vg.add(list(range(len(o.data.vertices))),1,'REPLACE')
 world=o.matrix_world.copy();o.parent=rig;o.matrix_world=world
 mod=o.modifiers.new('R6_HeadSkin','ARMATURE');mod.object=rig
 for m in list(bpy.data.materials):
  if not m.users:bpy.data.materials.remove(m)
 for image in list(bpy.data.images):
  if not image.users and image.source=='FILE':bpy.data.images.remove(image)
 return o

def shot(name,eye,target,scale,res=(900,1000)):
 scene=bpy.context.scene;cam=scene.camera;cam.location=eye;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
 scene.render.resolution_x,scene.render.resolution_y=res;scene.render.filepath=str(OUT/(name+'.png'));bpy.ops.render.render(write_still=True)

def main():
 for name in ('Goko_Body_Texture.png','Goko_Face_Texture.png'):shutil.copy2(base.TEX/name,TEX/name)
 base.OUT=OUT;base.TEX=TEX;base.texture_body=texture_body;base.build_hair=hair;base.main()
 m=json.loads((OUT/'Manifest.json').read_text());m['name']='Goko R6 prototype v3'
 m['textures']+=['textures/Goko_TorsoTop_Baked.png','textures/Goko_TorsoBottom_Baked.png','textures/Goko_TorsoLeft_Baked.png','textures/Goko_TorsoRight_Baked.png']
 m['hairSource']='User-supplied goku hair.obj; adapted, not original authored hair';m['hairSourceSha256']=hashlib.sha256((OUT/'source_hair/goku hair.obj').read_bytes()).hexdigest()
 (OUT/'Manifest.json').write_text(json.dumps(m,indent=2))
 for name,a in [('01_Front',0),('02_FrontLeft',-math.pi/4),('03_Left',-math.pi/2),('04_BackLeft',-math.pi*3/4),('05_Back',math.pi),('06_BackRight',math.pi*3/4),('07_Right',math.pi/2),('08_FrontRight',math.pi/4)]:
  shot('Review_'+name,(math.sin(a)*17,-math.cos(a)*17,3.2),(0,.05,1.2),8.2)
 shot('Review_09_Top',(0,-.01,13),(0,.1,1),5.4,(1200,800))
 bpy.data.objects['PreviewFloor'].hide_render=True;shot('Review_10_Underside',(3.4,-10,-3.9),(0,0,.7),7.8);bpy.data.objects['PreviewFloor'].hide_render=False
 shot('Review_11_Temple',(5,-4,3.8),(0,-.05,3.05),4.8)
 b=bpy.data.objects['Goko_Body'];h=bpy.data.objects['Goko_Hair'];h.hide_render=True;mask=b.modifiers.new('TorsoOnlyInspection','MASK');mask.vertex_group='Torso'
 shot('Review_12_ShoulderUV',(2.8,-3.5,5.6),(0,0,1.5),3.9);b.modifiers.remove(mask);h.hide_render=False
 cam=bpy.context.scene.camera;cam.location=(-6,-16,4.7);cam.rotation_euler=(Vector((0,.05,1.2))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=8.2
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Goko_R6.blend'))
 if '--turntable' in sys.argv:
  (OUT/'turntable_frames').mkdir(exist_ok=True)
  for i in range(48):
   a=math.tau*i/48;shot('turntable_frames/frame_%03d'%i,(math.sin(a)*17,-math.cos(a)*17,3.8),(0,.05,1.2),8.2,(720,800))
 print('GOKO_V3_BUILT',flush=True)

if __name__=='__main__':main()
