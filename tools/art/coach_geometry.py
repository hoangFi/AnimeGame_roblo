"""Reusable mesh construction for game-ready, rigid-skinned meme coaches.
All dimensions in studs; Blender Z up, front is -Y. No external mesh assets.
"""
import math
import random
import bmesh
from mathutils import Vector,Matrix

class Character:
 def __init__(self,palette):
  self.palette=palette;self.vertices=[];self.faces=[];self.uvs=[];self.bones=[];self.smooth=[];self.mats=[]
  self.joints={};self.extra={}
 def add(self,verts,faces,color,bone='UpperTorso',mode=None,smooth=False,mat=0):
  off=len(self.vertices);self.vertices.extend(tuple(p) for p in verts);self.bones.extend([bone]*len(verts))
  for face in faces:
   self.faces.append(tuple(off+i for i in face));self.smooth.append(smooth);self.mats.append(mat)
   pts=[Vector(verts[i]) for i in face]
   normal=(pts[1]-pts[0]).cross(pts[2]-pts[0]) if len(pts)>2 else Vector((0,-1,0))
   axis=max(range(3),key=lambda i:abs(normal[i]))
   aa,bb=(0,2) if axis==1 else (1,2) if axis==0 else (0,1)
   mins=[min(p[a] for p in verts) for a in (aa,bb)]
   maxs=[max(p[a] for p in verts) for a in (aa,bb)]
   uv=[]
   for p in pts:
    u=(p[aa]-mins[0])/max(.001,maxs[0]-mins[0]);v=(p[bb]-mins[1])/max(.001,maxs[1]-mins[1])
    if mode=='wood':uu,vv=.505+u*.49,.505+v*.49
    elif mode=='latte':uu,vv=.005+u*.49,.005+v*.49
    elif mode=='rings':uu,vv=.505+u*.49,.005+v*.49
    else:
     i=self.palette.index(color);uu=(i%8*64+5+u*54)/1024;vv=1-(i//8*64+59-v*54)/1024
    uv.append((uu,vv))
   self.uvs.append(uv)
 def box(self,bone,c,size,color,bevel=.06,rot=None,mode=None,mat=0):
  bm=bmesh.new();bmesh.ops.create_cube(bm,size=1)
  for v in bm.verts:v.co=Vector(tuple(v.co[i]*size[i] for i in range(3)))
  if bevel:
   bmesh.ops.bevel(bm,geom=list(bm.edges),offset=min(bevel,min(size)*.3),segments=2,affect='EDGES')
  bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.verts.ensure_lookup_table()
  idx={v:i for i,v in enumerate(bm.verts)}
  r=rot or Matrix.Identity(3)
  vertices=[tuple(r@v.co+Vector(c)) for v in bm.verts]
  faces=[tuple(idx[v] for v in f.verts) for f in bm.faces]
  self.add(vertices,faces,color,bone,mode,False,mat);bm.free()
 def ellipsoid(self,bone,c,size,color,seg=12,rings=8,power=1,mode=None,mat=0,rot=None):
  verts=[]
  def sp(x):return math.copysign(abs(x)**power,x)
  r=rot or Matrix.Identity(3)
  for i in range(rings+1):
   ph=math.pi*i/rings
   for j in range(seg):
    th=math.tau*j/seg
    p=Vector((sp(math.sin(ph)*math.cos(th))*size[0]/2,sp(math.sin(ph)*math.sin(th))*size[1]/2,sp(math.cos(ph))*size[2]/2))
    verts.append(tuple(r@p+Vector(c)))
  faces=[]
  for i in range(rings):
   for j in range(seg):
    a=i*seg+j;b=i*seg+(j+1)%seg;d=(i+1)*seg+j;cc=(i+1)*seg+(j+1)%seg
    if i==0:faces.append((a,cc,d))
    elif i==rings-1:faces.append((a,b,cc))
    else:faces.append((a,b,cc,d))
  self.add(verts,faces,color,bone,mode,True,mat)
 def tube(self,bone,points,radii,color,seg=10,mode=None,flat=False):
  points=[Vector(p) for p in points];verts=[]
  for i,c in enumerate(points):
   tangent=(points[min(i+1,len(points)-1)]-points[max(i-1,0)]).normalized()
   ref=Vector((0,1,0)) if abs(tangent.y)<.95 else Vector((1,0,0))
   a=tangent.cross(ref).normalized();b=tangent.cross(a).normalized()
   radius=radii[i];rx,ry=radius if isinstance(radius,tuple) else (radius,radius)
   for j in range(seg):
    t=math.tau*j/seg;verts.append(tuple(c+a*math.cos(t)*rx+b*math.sin(t)*ry))
  faces=[tuple(reversed(range(seg)))]
  for i in range(len(points)-1):
   for j in range(seg):faces.append((i*seg+j,i*seg+(j+1)%seg,(i+1)*seg+(j+1)%seg,(i+1)*seg+j))
  faces.append(tuple((len(points)-1)*seg+j for j in range(seg)))
  self.add(verts,faces,color,bone,mode,not flat)
 def cone(self,bone,base,tip,radius,color):
  b,t=Vector(base),Vector(tip)
  self.tube(bone,[tuple(b),tuple(b.lerp(t,.65)),tuple(t)],[radius,radius*.4,.009],color,seg=6)
 def disk(self,bone,c,rx,ry,color,mode=None,seg=24):
  v=[c]+[(c[0]+rx*math.cos(i*math.tau/seg),c[1]+ry*math.sin(i*math.tau/seg),c[2]) for i in range(seg)]
  self.add(v,[(0,1+i,1+(i+1)%seg) for i in range(seg)],color,bone,mode)
 def ring(self,bone,c,rx,rz,thickness,color,plane='XZ',start=0,end=math.tau):
  pts=[]
  for i in range(25):
   t=start+(end-start)*i/24
   pts.append((c[0]+rx*math.cos(t),c[1]+(rz*math.sin(t) if plane=='XY' else 0),c[2]+(rz*math.sin(t) if plane=='XZ' else 0)))
  self.tube(bone,pts,[thickness]*len(pts),color,seg=6)
 def eyes(self,bone,x,y,z,space=.4,size=.23,iris='black',brow='black',happy=False):
  for sign in (-1,1):
   xx=x+sign*space
   self.ellipsoid(bone,(xx,y,z),(size*1.35,.12,size*1.65),'white',seg=12,rings=8,mat=1)
   self.ellipsoid(bone,(xx+.015,y-.075,z),(size*.77,.09,size*1.13),iris,seg=12,rings=8,mat=1)
   self.ellipsoid(bone,(xx+.015,y-.125,z),(size*.5,.04,size*.8),'black',seg=10,rings=6,mat=1)
   self.ellipsoid(bone,(xx-.035,y-.15,z+.06),(.055,.025,.065),'white',seg=8,rings=4,mat=1)
   self.tube(bone,[(xx-sign*.17,y-.02,z+size),(xx,y-.06,z+size+.055),(xx+sign*.16,y-.01,z+size+.025)],[.065,.075,.045],brow,seg=6)
 def smile(self,bone,x,y,z,width=.6,color='mouth'):
  self.tube(bone,[(x-width/2,y,z+.09),(x-width*.24,y-.035,z-.03),(x,y-.05,z-.08),(x+width*.25,y-.035,z-.03),(x+width/2,y,z+.09)],[.035]*5,color,seg=6)
 def whistle(self,z=4,y=-.95,color='silver',cord='cream_stripe'):
  for sign in (-1,1):self.tube('UpperTorso',[(sign*.48,y+.12,z+.72),(sign*.26,y-.04,z+.25),(0,y-.07,z)],[.025]*3,cord,seg=6)
  self.box('UpperTorso',(0,y-.13,z-.12),(.25,.16,.38),color,.035,mat=2)
  self.box('UpperTorso',(0,y-.23,z+.04),(.28,.11,.12),color,.02,mat=2)
 def clipboard(self,bone,c,scale=1):
  x,y,z=c
  self.box(bone,c,(.8*scale,.12,1.2*scale),'leather',.035)
  self.box(bone,(x,y-.075,z),(.64*scale,.025,.95*scale),'paper',.01)
  self.box(bone,(x,y-.11,z+.52*scale),(.32*scale,.06,.16*scale),'silver',.02,mat=2)
  for i in range(3):self.box(bone,(x,y-.1,z+(.2-i*.2)*scale),(.38*scale,.015,.025),'gray',.002)
 def sneaker(self,side,x,upper='green',height=.55,scale=1):
  bone=side+'Foot'
  self.box(bone,(x,-.22,.19),(1.0*scale,1.5*scale,.3),'sole',.09)
  self.ellipsoid(bone,(x,-.22,.35+height/2),(1.0*scale,1.4*scale,height*1.22),upper,seg=16,rings=10,power=.55)
  self.ellipsoid(bone,(x,-.61,.43),(.94*scale,.65*scale,.42),'white',seg=12,rings=8,power=.55)
  self.box(bone,(x,.1,.4+height*.65),(.92*scale,.72*scale,height*.8),upper,.1)
  self.box(bone,(x,-.43,.52+height*.2),(.56*scale,.7*scale,.12),upper,.05)
  for i in range(3):self.box(bone,(x,-.25-i*.16,.64+height*.18),(.48*scale,.07,.055),'white',.018)
 def limbs(self,width=2.2,shoulder=4.35,hip=2.6,arm='green',leg='green',hand='tan',foot='green',arm_width=.65,leg_width=.75,shorts=False,short_arms=False,shoes=True):
  for side,sg in [('Left',-1),('Right',1)]:
   sx=sg*(width/2+.18);ex=sg*(width/2+.35);wx=sg*(width/2+.4)
   ez=shoulder-(.45 if short_arms else .85);wz=ez-(.32 if short_arms else .78)
   self.joints[side+'Shoulder']=(sx,0,shoulder);self.joints[side+'Elbow']=(ex,-.04,ez);self.joints[side+'Wrist']=(wx,-.16,wz)
   self.tube(side+'UpperArm',[(sx,0,shoulder),(ex,-.04,ez)],[arm_width/2]*2,arm,seg=10)
   self.tube(side+'LowerArm',[(ex,-.04,ez+.05),(wx,-.16,wz)],[arm_width*.48]*2,arm,seg=10)
   self.box(side+'Hand',(wx,-.2,wz-.22),(arm_width*.95,.7,.56),hand,.12)
   self.ring(side+'LowerArm',(wx,-.16,wz+.12),arm_width*.52,arm_width*.52,.07,foot,plane='XY')
   lx=sg*.56;self.joints[side+'Hip']=(lx,0,hip);self.joints[side+'Knee']=(lx,.02,1.5);self.joints[side+'Ankle']=(lx,0,.62)
   self.box(side+'UpperLeg',(lx,.03,(hip+1.5)/2),(leg_width,.86,hip-1.5+.14),leg,.11)
   self.box(side+'LowerLeg',(lx,0,1.05),(leg_width*.94,.8,.92),hand if shorts else leg,.1)
   if shoes:self.sneaker(side,lx,foot)
 def belly(self,color='green',width=2.5,depth=1.7,z=3.7,height=2.2):
  self.ellipsoid('UpperTorso',(0,-.05,z),(width,depth,height),color,seg=16,rings=12,power=.75)
  self.box('LowerTorso',(0,0,2.65),(width*.78,depth*.83,.5),color,.15)

def rz(angle):return Matrix.Rotation(angle,3,'Z')
def ry(angle):return Matrix.Rotation(angle,3,'Y')
def rx(angle):return Matrix.Rotation(angle,3,'X')
