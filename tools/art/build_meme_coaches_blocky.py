"""Blocky coach variant: faceted broad shapes, continuous bent limbs.
No game meshes downloaded or reused. Built from our original coach geometry.
"""
import sys,math,json,os
from pathlib import Path
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
import build_meme_coaches_v2 as v2
from coach_geometry import Character
from coach_soft_geometry import SoftCharacter,skin_mesh
from mathutils import Matrix

def rebuild_tree_feet(c):
 # Remove both old foot pads and the detached cylindrical toe roots.
 keep=[i for i,b in enumerate(c.bones) if b not in ('LeftFoot','RightFoot')]
 remap={old:new for new,old in enumerate(keep)}
 faces=[];uvs=[];smooth=[];mats=[]
 for f,uv,sm,mat in zip(c.faces,c.uvs,c.smooth,c.mats):
  if all(i in remap for i in f):
   faces.append(tuple(remap[i] for i in f));uvs.append(uv);smooth.append(sm);mats.append(mat)
 c.vertices=[c.vertices[i] for i in keep];c.bones=[c.bones[i] for i in keep]
 c.faces,c.uvs,c.smooth,c.mats=faces,uvs,smooth,mats
 # One closed surface per foot. Three broad front roots grow from the ankle;
 # no separate toe cylinders or flat shoe-like block sits above them.
 outline=[(-.35,.4),(.2,.43),(.4,.25),(.47,-.14),(.64,-.62),(.56,-.9),(.38,-.95),(.25,-.73),(.18,-1.06),(-.03,-1.16),(-.19,-1.03),(-.22,-.76),(-.45,-1.),(-.64,-.88),(-.6,-.62),(-.4,-.18)]
 n=len(outline)
 for side,s in [('Left',-1),('Right',1)]:
  verts=[];faces=[]
  for z,scale in [(.025,1),(.14,1),(.35,.83),(.58,.53),(.83,.34)]:
   for x,y in outline:verts.append((s*.58+x*.85*scale,y*scale,z))
  faces.append(tuple(reversed(range(n))))
  for layer in range(4):
   for j in range(n):
    a=layer*n+j;b=layer*n+(j+1)%n;faces.append((a,b,b+n,a+n))
  faces.append(tuple(4*n+j for j in range(n)))
  start=len(c.vertices);c.add(verts,faces,'wood_dark',side+'Foot',mode='wood',smooth=False)
  for i in range(start,len(c.vertices)):
   t=max(0,min(.8,(c.vertices[i][2]-.53)/.4))
   if t>0:c.bones[i]={side+'Foot':1-t,side+'LowerLeg':t}

class BlockyCharacter(SoftCharacter):
 def ellipsoid(self,bone,c,size,color,seg=12,rings=8,power=1,mode=None,mat=0,rot=None):
  small=max(size)<.45
  # Eyes/whistle details retain their simple contours; main masses are faceted.
  p=.48 if max(size)>1 and mode is None else .7
  if color in ('mouth','tongue','white','teeth') and min(size)<.15:p=.75
  off=len(self.smooth)
  Character.ellipsoid(self,bone,c,size,color,12 if small else 12,8 if small else 8,p,mode,mat,rot)
  if not small:
   for i in range(off,len(self.smooth)):self.smooth[i]=False
 def tube(self,bone,points,radii,color,seg=10,mode=None,flat=False):
  # One continuous six/eight-sided mesh across each elbow, no stacked cylinders.
  Character.tube(self,bone,points,radii,color,8 if not flat else seg,mode,flat=True)
 def box(self,bone,c,size,color,bevel=.06,rot=None,mode=None,mat=0):
  Character.box(self,bone,c,size,color,min(bevel,min(size)*.15),rot,mode,mat)
 def mitten(self,side,p,width,color):
  x,y,z=p;s=-1 if side=='Left' else 1
  self.box(side+'Hand',(x,y,z),(width,.58,width*.91),color,.09)
  self.box(side+'Hand',(x-s*width*.35,y-.1,z+.12),(width*.42,.4,width*.53),color,.07)
 def sneaker(self,side,x,upper='green',height=.55,scale=1):
  b=side+'Foot'
  self.box(b,(x,-.27,.16),(1.02*scale,1.5*scale,.3),'cream',.07)
  self.box(b,(x,-.25,.46),(.98*scale,1.42*scale,.5),upper,.08)
  self.box(b,(x,-.68,.38),(.96*scale,.53*scale,.36),'cream',.08)
  self.box(b,(x,.1,.7),(.84*scale,.73*scale,.58),upper,.07)
  self.box(b,(x,-.16,.77),(.5*scale,.62*scale,.12),'cream',.025)
  for i in range(3):self.box(b,(x,-.24-i*.14,.81-i*.06),(.48,.055,.04),'white',.01)

def main():
 v2.OUT=v2.base.ROOT/'assets/exports/MemeCoaches_Blocky'
 (v2.OUT/'textures').mkdir(parents=True,exist_ok=True)
 for name in ('CoachAtlas.png','Palette.json'):v2.shutil.copy2(v2.base.OUT/'textures'/name,v2.OUT/'textures'/name)
 v2.SoftCharacter=BlockyCharacter
 # Raise the shark eyes above its protruding snout; keep the face readable.
 original_shark=v2.base.shark
 def shark(c):
  eyes=c.eyes
  def higher(bone,x,y,z,*args,**kwargs):return eyes(bone,x,y-.15,z+.32,*args,**kwargs)
  c.eyes=higher
  try:original_shark(c)
  finally:c.eyes=eyes
 v2.base.shark=shark
 original_tree=v2.tree
 def tree(c):
  original_tree(c);rebuild_tree_feet(c)
 v2.tree=tree
 v2.run()

if __name__=='__main__':main()
