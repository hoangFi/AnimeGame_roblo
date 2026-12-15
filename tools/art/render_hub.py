"""Render the geometry actually constructed by HubBuilder.lua, not concept art."""
import bpy,json,math
from pathlib import Path
from mathutils import Vector,Matrix
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/HubV1'
bpy.ops.wm.read_factory_settings(use_empty=True);scene=bpy.context.scene
R=Matrix(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
materials={}
def material(rgb,kind,alpha=1):
 key=(tuple(rgb),kind,alpha)
 if key not in materials:
  m=bpy.data.materials.new(kind+str(len(materials)));m.use_nodes=True
  linear=[c/12.92 if c<=.04045 else ((c+.055)/1.055)**2.4 for c in rgb]
  bs=m.node_tree.nodes['Principled BSDF'];bs.inputs['Base Color'].default_value=(*linear,1);bs.inputs['Roughness'].default_value=.75
  if kind=='Metal':bs.inputs['Metallic'].default_value=.5;bs.inputs['Roughness'].default_value=.48
  if alpha<1:
   bs.inputs['Alpha'].default_value=alpha;bs.inputs['Roughness'].default_value=.18
   if hasattr(m,'surface_render_method'):m.surface_render_method='DITHERED'
  if kind in ('Asphalt','Concrete','WoodPlanks'):
   noise=m.node_tree.nodes.new('ShaderNodeTexNoise');noise.inputs['Scale'].default_value=18 if kind=='Asphalt' else 8
   noise.inputs['Detail'].default_value=2
   geo=m.node_tree.nodes.new('ShaderNodeNewGeometry');m.node_tree.links.new(geo.outputs['Position'],noise.inputs['Vector'])
   ramp=m.node_tree.nodes.new('ShaderNodeValToRGB')
   ramp.color_ramp.elements[0].color=tuple(c*.8 for c in linear)+(1,)
   ramp.color_ramp.elements[1].color=tuple(min(1,c*1.12) for c in linear)+(1,)
   m.node_tree.links.new(noise.outputs['Fac'],ramp.inputs[0]);m.node_tree.links.new(ramp.outputs['Color'],bs.inputs['Base Color'])
   bump=m.node_tree.nodes.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.25;bump.inputs['Distance'].default_value=.035
   m.node_tree.links.new(noise.outputs['Fac'],bump.inputs['Height']);m.node_tree.links.new(bump.outputs['Normal'],bs.inputs['Normal'])
   bs.inputs['Roughness'].default_value=.9
  if kind=='Neon':bs.inputs['Emission Color'].default_value=(*linear,1);bs.inputs['Emission Strength'].default_value=.35
  materials[key]=m
 return materials[key]
cube=[(-.5,-.5,-.5),(.5,-.5,-.5),(.5,.5,-.5),(-.5,.5,-.5),(-.5,-.5,.5),(.5,-.5,.5),(.5,.5,.5),(-.5,.5,.5)]
cubeFaces=[(0,3,2,1),(4,5,6,7),(0,1,5,4),(3,7,6,2),(0,4,7,3),(1,2,6,5)]
tree_sources={};tree_records={}
tree_folder=OUT/'CatmaxxingTrees'
if (tree_folder/'TreeLibrary.json').exists():
 for record in json.loads((tree_folder/'TreeLibrary.json').read_text()):
  for p in record['parts']:tree_records[p['mesh']]=p
 names={p['sourceObject'] for p in tree_records.values()}
 with bpy.data.libraries.load(str(tree_folder/'Catmaxxing_TreeGrand_Source.blend'),link=False) as (src,dst):dst.objects=[n for n in src.objects if n in names]
 tree_sources={o.name:o for o in dst.objects}
def primitive(row):
 if row['shape']=='Ball':
  n,k=12,8
  v=[(.5*math.sin(i*math.pi/k)*math.cos(j*math.tau/n),.5*math.cos(i*math.pi/k),.5*math.sin(i*math.pi/k)*math.sin(j*math.tau/n)) for i in range(k+1) for j in range(n)]
  return v,[(i*n+j,i*n+(j+1)%n,(i+1)*n+(j+1)%n,(i+1)*n+j) for i in range(k) for j in range(n)]
 if row['shape']=='Cylinder':
  n=32;v=[(x,.5*math.cos(i*math.tau/n),.5*math.sin(i*math.tau/n)) for x in (-.5,.5) for i in range(n)]
  return v,[tuple(reversed(range(n))),tuple(range(n,n*2))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
 return cube,cubeFaces
def frame(c):return Matrix(((c[3],c[4],c[5],c[0]),(c[6],c[7],c[8],c[1]),(c[9],c[10],c[11],c[2]),(0,0,0,1)))
v=[];f=[];mi=[];mats=[]
for row in json.loads((OUT/'hub_geometry.json').read_text()):
 cf=frame(row['cframe']);s=row['size']
 if row.get('mesh') in tree_records:
  record=tree_records[row['mesh']];source=tree_sources[record['sourceObject']]
  ob=source.copy();ob.data=source.data.copy();scene.collection.objects.link(ob)
  rotation=R.inverted().to_3x3()@source.matrix_world.to_3x3()
  points=[rotation@p.co for p in source.data.vertices]
  lo=[min(p[a] for p in points) for a in range(3)];hi=[max(p[a] for p in points) for a in range(3)]
  for vertex,p in zip(ob.data.vertices,points):vertex.co=tuple(((p[a]-lo[a])/max(hi[a]-lo[a],.0001)-.5)*s[a] for a in range(3))
  ob.matrix_world=R@cf
  # Existing Roblox asset IDs retain their original faceted normals. The copied
  # source also contains a smooth alternative for a later optional reimport.
  for polygon in ob.data.polygons:polygon.use_smooth=False
  continue
 if 'label' in row:
  if not row['label']:continue
  cu=bpy.data.curves.new('SignText','FONT');cu.body=row['label'];cu.align_x='CENTER';cu.align_y='CENTER';cu.extrude=.015
  cu.size=min(s[0]/max(1,len(row['label']))*1.45,s[1]*.8) if row['face']!='Top' else min(s[0]/max(1,len(row['label']))*1.3,s[2]*.5)
  o=bpy.data.objects.new('Text_'+cu.body,cu);scene.collection.objects.link(o)
  if row.get('font')=='SourceSansBold':cu.font=bpy.data.fonts.load('C:/Windows/Fonts/arialbd.ttf',check_existing=True)
  if row['face']=='Front':basis=Matrix(((-1,0,0,0),(0,1,0,0),(0,0,-1,-s[2]/2-.04),(0,0,0,1)))
  elif row['face']=='Back':basis=Matrix.Translation(Vector((0,0,s[2]/2+.04)))
  else:basis=Matrix(((-1,0,0,0),(0,0,1,s[1]/2+.04),(0,1,0,0),(0,0,0,1)))
  o.matrix_world=R@cf@basis;cu.materials.append(material(row['color'],'SmoothPlastic'));continue
 pv,pf=primitive(row);off=len(v);matrix=R@cf@Matrix.Diagonal((*s,1))
 v.extend(tuple(matrix@Vector(p)) for p in pv);f.extend(tuple(off+i for i in face) for face in pf)
 m=material(row['color'],row['material'],1-row.get('transparency',0))
 if m not in mats:mats.append(m)
 mi.extend([mats.index(m)]*len(pf))
mesh=bpy.data.meshes.new('NativeHubGeometry');mesh.from_pydata(v,[],f);mesh.update()
hub=bpy.data.objects.new('SocialHub_LuaBuilt',mesh);scene.collection.objects.link(hub)
for m in mats:mesh.materials.append(m)
for p,i in zip(mesh.polygons,mi):p.material_index=i
bevel=hub.modifiers.new('EdgeHighlights','BEVEL');bevel.width=.035;bevel.segments=1
bpy.ops.mesh.primitive_plane_add(size=1100,location=(0,0,-.06));bpy.context.object.name='ContextGround';bpy.context.object.data.materials.append(material((.44,.67,.3),'Grass'))
world=bpy.data.worlds.new('Daylight');world.use_nodes=True;world.node_tree.nodes['Background'].inputs[0].default_value=(.65,.8,1,1);world.node_tree.nodes['Background'].inputs[1].default_value=.65;scene.world=world
bpy.ops.object.light_add(type='SUN');sun=bpy.context.object;sun.data.energy=2.4;sun.data.angle=.2;sun.rotation_euler=(.45,-.3,-.6)
bpy.ops.object.camera_add();cam=bpy.context.object;cam.data.type='ORTHO';scene.camera=cam
scene.render.engine='BLENDER_EEVEE';scene.view_settings.view_transform='Standard';scene.view_settings.look='None';scene.view_settings.exposure=-.35
def shot(name,eye,target,scale,res):
 cam.location=eye;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=scale
 scene.render.resolution_x,scene.render.resolution_y=res;scene.render.resolution_percentage=100
 scene.render.filepath=str(OUT/(name+'.png'));bpy.ops.render.render(write_still=True)
shot('Hub_Overview',(330,480,440),(0,0,0),650,(1800,1400))
shot('Hub_Welcome',(110,305,105),(0,158,8),230,(1700,1100))
shot('Hub_Court',(135,140,115),(0,-30,5),215,(1700,1100))
shot('Court_Detail',(58,70,24),(0,-4,7),105,(1700,1000))
shot('Hub_Leaderboards',(105,-65,75),(0,-182,10),185,(1600,1000))
shot('Hub_Top',(0,0,650),(0,0,0),650,(1200,2000))
cam.location=(330,480,440);cam.rotation_euler=(Vector((0,0,0))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=650
bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'SocialHub.blend'))
print('HUB_RENDERED')
