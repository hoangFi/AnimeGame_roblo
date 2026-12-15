"""Goko prototype on the supplied R6 mesh. Body vertices, topology and skin retained.
Only body UVs/materials are changed; a separate original hair mesh is added.
"""
import bpy,bmesh,json,math,hashlib
from pathlib import Path
from mathutils import Vector,Matrix
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/Goko_R6_v1'
SOURCE=ROOT/'assets/exports/AnimeR6_Concepts/Reference_R6_Rigged.fbx'
TEX=OUT/'textures'
EXTRA_HAIR_LOCKS=[]

def srgb(c):return c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4
def mat(name,color=None,image=None):
 m=bpy.data.materials.new(name);m.use_nodes=True
 bs=m.node_tree.nodes['Principled BSDF'];bs.inputs['Roughness'].default_value=.88
 bs.inputs['Specular IOR Level'].default_value=.18
 if color:bs.inputs['Base Color'].default_value=tuple(srgb(x) for x in color)+(1,)
 if image:
  t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(image),check_existing=True)
  m.node_tree.links.new(t.outputs['Color'],bs.inputs['Base Color'])
 return m

def body_fingerprint(o):
 return hashlib.sha256(repr(([(tuple(v.co),[(g.group,round(g.weight,7)) for g in v.groups]) for v in o.data.vertices],
  [tuple(p.vertices) for p in o.data.polygons],[g.name for g in o.vertex_groups], [list(r) for r in o.matrix_world])).encode()).hexdigest()

def texture_body(ob):
 group_names={g.index:g.name for g in ob.vertex_groups}
 owner={v.index:group_names[max(v.groups,key=lambda x:x.weight).group] for v in ob.data.vertices}
 points={v.index:ob.matrix_world@v.co for v in ob.data.vertices};bounds={}
 for name in sorted(set(owner.values())):
  ps=[points[i] for i in points if owner[i]==name]
  bounds[name]=([min(v[a] for v in ps) for a in range(3)],[max(v[a] for v in ps) for a in range(3)])
 print('BODY_GROUP_BOUNDS',json.dumps(bounds),flush=True)
 body=mat('Goko_Outfit_Ink',image=TEX/'Goko_Body_Texture.png')
 face=mat('Goko_Face_Ink',image=TEX/'Goko_Face_Texture.png')
 skin=mat('Goko_Skin',color=(1,.665,.445));navy=mat('Goko_Navy',color=(.095,.12,.27));orange=mat('Goko_Orange',color=(1,.36,.025))
 ob.data.materials.clear()
 for m in (body,face,skin,navy,orange):ob.data.materials.append(m)
 uv=ob.data.uv_layers.active or ob.data.uv_layers.new(name='Goko_UV')
 uv.name='Goko_UV';normal_matrix=ob.matrix_world.to_3x3().inverted().transposed()
 for p in ob.data.polygons:
  votes={}
  for i in p.vertices:votes[owner[i]]=votes.get(owner[i],0)+1
  name=max(votes,key=votes.get);lo,hi=bounds[name]
  n=(normal_matrix@p.normal).normalized();axis=max(range(3),key=lambda i:abs(n[i]))
  front=axis==1 and n.y<0;back=axis==1 and n.y>0
  p.material_index=0
  for li in p.loop_indices:
   point=points[ob.data.loops[li].vertex_index]
   u=(point.x-lo[0])/max(.001,hi[0]-lo[0]);v=(point.z-lo[2])/max(.001,hi[2]-lo[2])
   side=(point.y-lo[1])/max(.001,hi[1]-lo[1])
   if name=='Head':
    if front:p.material_index=1;co=(.045+.91*u,.015+.97*v)
    else:p.material_index=2;co=(.5,.5)
   elif name=='Torso':
    if front:co=(.004+.492*u,.504+.492*v)
    elif back:co=(.504+.492*(1-u),.504+.492*v)
    elif axis==2:p.material_index=3;co=(.5,.5)
    else:co=(.006+.06*side,.504+.492*v)
   elif 'Arm' in name:
    # Matching sleeve and cuff heights wrap around all four rectangular faces.
    uu=u if front else 1-u if back else side
    col=0 if front else .25
    co=(col+.004+.242*uu,.004+.492*v)
    if axis==2:p.material_index=3 if n.z>0 else 2
   elif 'Leg' in name:
    uu=(u if 'Left' in name else 1-u) if front else (1-u if back else side)
    col=.5 if front else .75
    co=(col+.004+.242*uu,.004+.492*v)
    if axis==2:p.material_index=4 if n.z>0 else 3
   else:co=(.5,.5)
   uv.data[li].uv=co
 return bounds

def build_hair(rig,body):
 verts=[];faces=[];materials=[]
 def add(v,f,shade):
  off=len(verts);verts.extend(tuple(x) for x in v);faces.extend(tuple(off+i for i in face) for face in f);materials.extend([shade]*len(f))
 # Derive the scalp shell from the supplied head itself. This follows its exact
 # rounded-corner shape and prevents patches of skin poking through at the back.
 head_group=body.vertex_groups['Head'].index
 ids=[v.index for v in body.data.vertices if any(g.group==head_group and g.weight>.5 for g in v.groups)]
 remap={old:i for i,old in enumerate(ids)};cap=[]
 for i in ids:
  q=body.matrix_world@body.data.vertices[i].co
  hem=2.58+.36*max(0,-q.y/.6)**4-.08*max(0,q.y/.6)
  cap.append((q.x*1.045,q.y*1.045,max(q.z+.035,hem)))
 fs=[]
 for p in body.data.polygons:
  if all(i in remap for i in p.vertices):
   f=tuple(remap[i] for i in p.vertices)
   a,b,c=(Vector(cap[j]) for j in f[:3])
   if (b-a).cross(c-a).length>1e-7:fs.append(f)
 add(cap,fs,0)
 def lock(control,width,depth=.6,shade=0):
  ps=[Vector(p) for p in control];vs=[];fs=[];nr=10;ns=8
  def bez(t):return ps[0]*(1-t)**3+ps[1]*3*t*(1-t)**2+ps[2]*3*t*t*(1-t)+ps[3]*t**3
  for i in range(nr+1):
   t=i/nr;c=bez(t);d=(bez(min(1,t+.001))-bez(max(0,t-.001))).normalized()
   a=d.cross(Vector((0,1,0))).normalized();b=d.cross(a).normalized()
   rad=max(.002,width*.5*(1-t)**.8*(.72+1.15*math.sin(math.pi*t)))
   for j in range(ns):
    q=math.tau*j/ns;vs.append(tuple(c+a*math.cos(q)*rad+b*math.sin(q)*rad*depth))
  fs.append(tuple(reversed(range(ns))))
  for i in range(nr):
   for j in range(ns):fs.append((i*ns+j,i*ns+(j+1)%ns,(i+1)*ns+(j+1)%ns,(i+1)*ns+j))
  fs.append(tuple(nr*ns+j for j in range(ns)))
  add(vs,fs,shade)
 # Broad swept outer locks define the silhouette; each has a curved tapered volume.
 locks=[
  ([(-.28,.08,3.22),(-.32,.08,3.9),(-.61,.06,4.25),(-1.08,.06,4.3)],.78,.72,0),
  ([(-.46,.02,3.14),(-.83,.03,3.57),(-1.35,.02,3.65),(-1.78,.02,3.52)],.76,.7,0),
  ([(-.51,.11,2.98),(-.94,.15,3.23),(-1.36,.17,3.2),(-1.63,.18,2.98)],.57,.7,0),
  ([(.16,.14,3.21),(.54,.15,3.73),(1.03,.19,3.82),(1.45,.21,3.91)],.74,.7,0),
  ([(.46,.14,3.12),(.87,.18,3.49),(1.35,.2,3.43),(1.74,.24,3.35)],.62,.7,0),
  ([(.52,.23,2.94),(.89,.25,3.14),(1.25,.33,3.16),(1.47,.34,2.94)],.47,.7,0),
  ([(0,.42,3.17),(.1,.8,3.53),(.35,1.12,3.64),(.7,1.3,3.75)],.71,.72,0),
  ([(-.37,.38,3.0),(-.65,.68,3.29),(-.8,1.04,3.36),(-1.08,1.14,3.45)],.59,.75,0),
  ([(.42,.42,2.94),(.72,.73,3.1),(1.0,.9,3.11),(1.24,1.05,3.19)],.53,.7,0),
 ]
 for args in locks:lock(*args)
 # Separate curved fringe locks hang in front of the forehead, not straight cones.
 for args in [
  ([(.1,-.38,3.34),(-.18,-.64,3.3),(-.44,-.72,2.96),(-.5,-.72,2.63)],.49,.42,1),
  ([(.34,-.27,3.3),(.3,-.62,3.2),(.06,-.77,2.91),(-.02,-.77,2.68)],.43,.42,0),
  ([(.51,-.12,3.22),(.59,-.49,3.04),(.47,-.69,2.84),(.37,-.72,2.72)],.36,.4,0),
 ]:lock(*args)
 for args in EXTRA_HAIR_LOCKS:lock(*args)
 mesh=bpy.data.meshes.new('Goko_HairGeometry');mesh.from_pydata(verts,[],faces);mesh.update()
 hair=bpy.data.objects.new('Goko_Hair',mesh);bpy.context.collection.objects.link(hair)
 for name,col in [('HairInk',(.028,.033,.047)),('HairHighlight',(.068,.074,.098)),('HairShadow',(.014,.018,.028))]:mesh.materials.append(mat(name,color=col))
 for p,mi in zip(mesh.polygons,materials):p.material_index=mi;p.use_smooth=False
 # Broad facet highlights emphasize lock direction without individual hair strands.
 for p in mesh.polygons:
  if p.normal.y<-.45 and p.normal.x>.15 and p.material_index==0:p.material_index=1
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
 uv=mesh.uv_layers.new(name='HairUV')
 for p in mesh.polygons:
  for li in p.loop_indices:
   co=mesh.vertices[mesh.loops[li].vertex_index].co;uv.data[li].uv=((co.x+2)/4,(co.z-2)/2.5)
 vg=hair.vertex_groups.new(name='Head');vg.add(list(range(len(mesh.vertices))),1,'REPLACE')
 world=hair.matrix_world.copy();hair.parent=rig;hair.matrix_world=world
 mod=hair.modifiers.new('R6_HeadSkin','ARMATURE');mod.object=rig
 return hair

def stage():
 scene=bpy.context.scene;scene.render.engine='BLENDER_EEVEE';scene.render.resolution_x=1000;scene.render.resolution_y=1100;scene.render.resolution_percentage=100
 scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=-.5
 scene.world=bpy.data.worlds.new('SoftStudio');scene.world.use_nodes=True
 scene.world.node_tree.nodes['Background'].inputs['Color'].default_value=(.7,.75,.85,1)
 scene.world.node_tree.nodes['Background'].inputs['Strength'].default_value=.7
 bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-2.015));floor=bpy.context.object;floor.name='PreviewFloor'
 floor.data.materials.append(mat('PreviewGround',color=(.73,.77,.82)))
 for name,loc,power,size in [('Key',(-4,-6,8),750,6),('Fill',(5,-2,5),400,5),('Rim',(1,5,6),850,5)]:
  d=bpy.data.lights.new(name,'AREA');d.energy=power;d.size=size
  ob=bpy.data.objects.new(name,d);scene.collection.objects.link(ob);ob.location=loc;ob.rotation_euler=(Vector((0,0,1))-ob.location).to_track_quat('-Z','Y').to_euler()
 d=bpy.data.cameras.new('GokoCamera');cam=bpy.data.objects.new('GokoCamera',d);scene.collection.objects.link(cam);scene.camera=cam;d.type='ORTHO';d.ortho_scale=7.7
 return cam
def render(cam,name,angle):
 cam.location=(math.sin(angle)*17,-math.cos(angle)*17,4.7)
 cam.rotation_euler=(Vector((0,.05,1.05))-cam.location).to_track_quat('-Z','Y').to_euler()
 bpy.context.scene.render.filepath=str(OUT/(name+'.png'));bpy.ops.render.render(write_still=True)

def main():
 bpy.ops.wm.read_factory_settings(use_empty=True);bpy.ops.import_scene.fbx(filepath=str(SOURCE))
 ob=next(o for o in bpy.context.scene.objects if o.type=='MESH');rig=next(o for o in bpy.context.scene.objects if o.type=='ARMATURE')
 before=body_fingerprint(ob);original_triangles=sum(len(p.vertices)-2 for p in ob.data.polygons)
 ob.name='Goko_Body';rig.name='Goko_R6_Rig';bounds=texture_body(ob)
 # The supplied FBX refers to an absent old head image. It is not used by Goko;
 # discard only orphaned source materials/images before packing our new textures.
 for m in list(bpy.data.materials):
  if not m.users:bpy.data.materials.remove(m)
 for img in list(bpy.data.images):
  if not img.users and img.source=='FILE':bpy.data.images.remove(img)
 assert body_fingerprint(ob)==before,'Body geometry or skin changed'
 hair=build_hair(rig,ob);cam=stage()
 bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);hair.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=rig
 bpy.ops.export_scene.fbx(filepath=str(OUT/'Goko_R6_Rigged.fbx'),use_selection=True,object_types={'MESH','ARMATURE'},add_leaf_bones=False,bake_anim=False,axis_forward='-Z',axis_up='Y',path_mode='COPY',embed_textures=True)
 bpy.ops.export_scene.gltf(filepath=str(OUT/'Goko_R6.gltf'),export_format='GLTF_SEPARATE',use_selection=True,export_animations=False,export_yup=True)
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Goko_R6.blend'))
 render(cam,'Goko_ThreeQuarter',-.37);render(cam,'Goko_Front',0);render(cam,'Goko_Back',math.pi-.35);render(cam,'Goko_Side',math.pi/2)
 manifest={'name':'Goko R6 prototype v1','bodySource':str(SOURCE),'bodyGeometryAndSkinUnchanged':True,'bodyVertices':len(ob.data.vertices),'bodyTriangles':original_triangles,'bodyFingerprint':before,
 'hairVertices':len(hair.data.vertices),'hairTriangles':sum(len(p.vertices)-2 for p in hair.data.polygons),'bones':[b.name for b in rig.data.bones],'bodyBoundsByGroup':bounds,'textures':['textures/Goko_Body_Texture.png','textures/Goko_Face_Texture.png'],'RobloxStudio':'Not imported or tested; source rig has its own bone naming.'}
 (OUT/'Manifest.json').write_text(json.dumps(manifest,indent=2));print('GOKO_MODEL_BUILT',json.dumps(manifest),flush=True)

if __name__=='__main__':main()
