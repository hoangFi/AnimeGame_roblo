"""V2: continuous organic limbs, blended elbow/knee weights, rounded accessories.
Keeps the V1 sources and exports intact for an honest geometry comparison.
"""
import math,bmesh
from mathutils import Vector,Matrix
from coach_geometry import Character

class SoftCharacter(Character):
 def ellipsoid(self,bone,c,size,color,seg=12,rings=8,power=1,mode=None,mat=0,rot=None):
  return super().ellipsoid(bone,c,size,color,max(seg,24),max(rings,16),max(power,.72),mode,mat,rot)
 def box(self,bone,c,size,color,bevel=.06,rot=None,mode=None,mat=0):
  # Rounded cuboids with enough corner rings for stable weighted normals.
  bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
  for v in bm.verts:v.co=Vector(tuple(v.co[i]*size[i] for i in range(3)))
  amount=min(max(bevel,min(size)*.22),min(size)*.47)
  bmesh.ops.bevel(bm,geom=list(bm.edges),offset=amount,segments=5,affect='EDGES',clamp_overlap=True)
  bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.verts.ensure_lookup_table()
  ids={v:i for i,v in enumerate(bm.verts)};r=rot or Matrix.Identity(3)
  self.add([tuple(r@v.co+Vector(c)) for v in bm.verts],[tuple(ids[v] for v in f.verts) for f in bm.faces],color,bone,mode,True,mat)
  bm.free()
 def tube(self,bone,points,radii,color,seg=10,mode=None,flat=False):
  # Smooth Catmull-Rom centreline instead of straight intersecting cylinders.
  if len(points)>2 and not flat:
   pp=[Vector(p) for p in points];rr=[Vector(r if isinstance(r,tuple) else (r,r)) for r in radii];np=[];nr=[]
   for i in range(len(pp)-1):
    a,b,c,d=pp[max(0,i-1)],pp[i],pp[i+1],pp[min(len(pp)-1,i+2)]
    for j in range(4):
     t=j/4;p=.5*((2*b)+(-a+c)*t+(2*a-5*b+4*c-d)*t*t+(-a+3*b-3*c+d)*t*t*t)
     np.append(tuple(p));nr.append(tuple(rr[i].lerp(rr[i+1],t)))
   np.append(tuple(pp[-1]));nr.append(tuple(rr[-1]));points,radii=np,nr
  super().tube(bone,points,radii,color,max(seg,16) if not flat else seg,mode,flat)
 def skin_tube(self,side,kind,points,radii,color,transition):
  # Generate continuous rings; assign two influences around every hinge.
  start=len(self.vertices);self.tube(side+kind[0],points,radii,color,seg=20)
  for i in range(start,len(self.vertices)):
   z=self.vertices[i][2];weights={side+kind[0]:1.}
   for level,spread,left,right in transition:
    if z<level+spread:
     t=max(0,min(1,(level+spread-z)/(2*spread)))
     t=t*t*(3-2*t);weights={side+left:1-t,side+right:t}
   self.bones[i]={k:v for k,v in weights.items() if v>1e-6}
 def mitten(self,side,p,width,color):
  x,y,z=p
  self.ellipsoid(side+'Hand',(x,y,z),(width,.59,width*1.05),color,rot=Matrix.Rotation(.1 if side=='Left' else -.1,3,'Y'))
  s=-1 if side=='Left' else 1
  self.ellipsoid(side+'Hand',(x-s*width*.34,y-.1,z+.11),(width*.45,.42,width*.6),color)
  # Shallow finger folds on the palm, instead of cube fingers.
  for j in range(2):
   xx=x+(j-.5)*width*.23
   self.tube(side+'Hand',[(xx,y-.286,z-.08),(xx,y-.29,z-.22)],[.012,.006],color,seg=8)
 def sneaker(self,side,x,upper='green',height=.55,scale=1):
  b=side+'Foot'
  self.ellipsoid(b,(x,-.25,.2),(1.02*scale,1.6*scale,.39),'cream',power=.75)
  self.ellipsoid(b,(x,-.26,.47),(1.01*scale,1.53*scale,.7),upper,power=.8)
  self.ellipsoid(b,(x,-.69,.42),(.96*scale,.65*scale,.48),'cream',power=.8)
  self.ellipsoid(b,(x,.13,.69),(.86*scale,.81*scale,.7),upper,power=.8)
  self.ellipsoid(b,(x,-.22,.78),(.51*scale,.57*scale,.18),'cream')
  for j in range(3):
   y=-.18-j*.14;z=.82-j*.065
   self.tube(b,[(x-.25,y,z),(x,y-.015,z+.02),(x+.25,y,z)],[.035]*3,'white',seg=8)
  for s in (-1,1):self.tube(b,[(x+s*.46,-.27,.48),(x+s*.45,.19,.66)],[.045,.045],'cream_stripe',seg=8)
 def limbs(self,width=2.2,shoulder=4.35,hip=2.6,arm='green',leg='green',hand='tan',foot='green',arm_width=.65,leg_width=.75,shorts=False,short_arms=False,shoes=True):
  for side,s in [('Left',-1),('Right',1)]:
   sx=s*(width*.46);ex=s*(width*.5+.48);wx=s*(width*.5+.22)
   ez=shoulder-(.38 if short_arms else .71);wz=ez-(.23 if short_arms else .56)
   sh=(sx,0,shoulder);el=(ex,-.18,ez);wr=(wx,-.63,wz)
   self.joints.update({side+'Shoulder':sh,side+'Elbow':el,side+'Wrist':wr})
   r=arm_width*.62
   self.skin_tube(side,('UpperArm','LowerArm','Hand'),[(sx,0,shoulder+.15),sh,(s*(width*.5+.36),-.06,shoulder-.27),el,wr,(wx,-.69,wz-.17)],
    [.08,r,r*1.08,r*.93,r*.69,.06],arm,[(ez,.27,'UpperArm','LowerArm'),(wz,.14,'LowerArm','Hand')])
   self.mitten(side,(wx,-.68,wz-.18),arm_width*.9,hand)
   # Actual clothing cuff, fitted across wrist, not a floating rigid ring.
   self.tube(side+'LowerArm',[(wx,-.58,wz+.15),(wx,-.62,wz+.015)],[r*.75,r*.75],foot)
   lx=s*.58;self.joints.update({side+'Hip':(lx,0,hip),side+'Knee':(lx,-.02,1.5),side+'Ankle':(lx,0,.62)})
   self.skin_tube(side,('UpperLeg','LowerLeg'),[(lx,0,hip+.18),(lx,0,hip),(lx,.03,2.05),(lx,-.02,1.5),(lx,0,.71),(lx,0,.56)],
    [.12,leg_width*.56,leg_width*.58,leg_width*.47,leg_width*.39,.1],hand if shorts else leg,[(1.5,.3,'UpperLeg','LowerLeg')])
   if shorts:
    self.tube(side+'UpperLeg',[(lx,0,hip+.13),(lx,.02,2.05),(lx,-.02,1.6)],[leg_width*.61,leg_width*.63,leg_width*.57],leg)
   if shoes:self.sneaker(side,lx,foot)
 def belly(self,color='green',width=2.5,depth=1.7,z=3.7,height=2.2):
  self.ellipsoid('UpperTorso',(0,-.02,z),(width,depth,height),color,power=.92,seg=32,rings=24)
  self.ellipsoid('LowerTorso',(0,0,2.7),(width*.79,depth*.82,.73),color,power=.9)

def skin_mesh(c,key,mats):
 import bpy
 mesh=bpy.data.meshes.new(key+'_Geometry');mesh.from_pydata(c.vertices,[],c.faces);mesh.update()
 ob=bpy.data.objects.new(key+'_Body',mesh);bpy.context.collection.objects.link(ob)
 for m in mats:mesh.materials.append(m)
 uv=mesh.uv_layers.new(name='CoachAtlasUV')
 for p,coords,sm,mi in zip(mesh.polygons,c.uvs,c.smooth,c.mats):
  p.use_smooth=sm;p.material_index=mi
  for li,co in zip(p.loop_indices,coords):uv.data[li].uv=co
 weights={}
 for i,b in enumerate(c.bones):
  for name,w in (b.items() if isinstance(b,dict) else [(b,1)]):weights.setdefault(name,[]).append((i,w))
 for b,values in weights.items():
  vg=ob.vertex_groups.new(name=b)
  for i,w in values:vg.add([i],w,'REPLACE')
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
 bpy.context.view_layer.objects.active=ob;ob.select_set(True)
 mod=ob.modifiers.new('SurfaceNormals','WEIGHTED_NORMAL');mod.keep_sharp=True;mod.weight=50
 bpy.ops.object.modifier_apply(modifier=mod.name);ob.select_set(False)
 return ob
