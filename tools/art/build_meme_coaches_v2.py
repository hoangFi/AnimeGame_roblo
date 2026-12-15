"""Softer reconstruction of the approved coach cast. V1 exports are preserved."""
import bpy,sys,json,math,shutil,os
from pathlib import Path
from mathutils import Vector
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
import build_meme_coaches as base
from coach_soft_geometry import SoftCharacter,skin_mesh
from coach_geometry import ry,rx,rz
OUT=base.ROOT/'assets/exports/MemeCoaches_10_v2'
(OUT/'textures').mkdir(parents=True,exist_ok=True)
for name in ('CoachAtlas.png','Palette.json'):shutil.copy2(base.OUT/'textures'/name,OUT/'textures'/name)

def peel(c,sign):
 # Actual broad, curled banana peel sheets; yellow exterior / cream interior.
 stations=[(sign*.75,.1,2.48,.22),(sign*1.12,.02,3.25,.4),(sign*1.08,.02,4.18,.48),(sign*1.23,.04,4.82,.5),(sign*1.76,.04,4.96,.48),(sign*2.13,.06,4.6,.27),(sign*2.19,.06,4.18,.035)]
 verts=[];faces=[];cols=8
 for x,y,z,w in stations:
  for j in range(cols+1):
   t=(j/cols-.5)*2;verts.append((x,y+t*w,z+.1*(1-t*t)))
 for i in range(len(stations)-1):
  for j in range(cols):a=i*(cols+1)+j;faces.append((a,a+1,a+cols+2,a+cols+1))
 c.add(verts,faces,'banana_light','UpperTorso',smooth=True)
 for sy in (-1,1):c.tube('UpperTorso',[(x,y+sy*w,z) for x,y,z,w in stations],[.045]*len(stations),'yellow')

def banana(c):
 c.limbs(width=2.6,arm='fur',leg='fur',hand='fur',foot='green',arm_width=1.05,leg_width=.93)
 c.belly('yellow',3.15,2.0,3.55,2.85)
 for s in (-1,1):peel(c,s)
 # Long curved ridges, integrated with the round banana belly.
 for x in (-.7,0,.7):c.tube('UpperTorso',[(x*.4,-.72,2.33),(x,-1.02,3.1),(x,-.95,3.98)],[.018,.026,.018],'banana_dark')
 c.ellipsoid('Head',(0,.01,5.18),(2.1,1.65,1.94),'fur')
 for s in (-1,1):
  c.ellipsoid('Head',(s*1.0,-.03,5.24),(.48,.41,.6),'fur')
  c.ellipsoid('Head',(s*1.04,-.25,5.24),(.26,.08,.35),'tan')
  c.ellipsoid('Head',(s*.39,-.74,5.5),(.64,.22,.7),'fur_light')
 c.ellipsoid('Head',(0,-.81,4.98),(1.65,.64,1.02),'tan')
 c.ellipsoid('Head',(0,-1.13,5.19),(.64,.2,.3),'fur_light')
 for s in (-1,1):c.ellipsoid('Head',(s*.15,-1.24,5.18),(.095,.04,.075),'black')
 c.eyes('Head',0,-.88,5.55,.37,.24,brow='fur')
 c.ellipsoid('Head',(0,-1.14,4.83),(.9,.07,.49),'mouth')
 c.box('Head',(0,-1.19,5.00),(.65,.03,.12),'teeth',.03)
 c.ellipsoid('Head',(0,-1.19,4.68),(.42,.025,.13),'tongue')
 c.ring('Head',(0,.01,5.91),.98,.78,.14,'green',plane='XY')
 for i in range(3):c.ellipsoid('Head',(-.28+i*.22,.08,6.08+(.12 if i==1 else 0)),(.51,.55,.38),'fur',rot=ry(-.5))
 c.whistle(3.87,-1.07)

def cup(c,z=5.5,ninja=False):
 # Rounded cup base, hollow-looking top and a smoothly curved ceramic handle.
 c.tube('Head',[(0,0,z-.83),(0,0,z-.72),(0,0,z+.44),(0,0,z+.56)],[.72,.8,1.02,1.02],'cup',seg=32)
 c.ring('Head',(0,0,z+.57),1.02,1.02,.08,'cream',plane='XY')
 c.disk('Head',(0,0,z+.60),.94,.94,'coffee',seg=48)
 # Latte art is modeled above the coffee, so its shape survives texture filtering.
 if not ninja:
  for i in range(5):
   w=.45-i*.075;y=-.29+i*.12
   for s in (-1,1):c.ellipsoid('Head',(s*w*.39,y,z+.614),(.72*w,.17,.009),'cream',seg=16,rings=8,rot=rz(s*-.25))
  c.tube('Head',[(0,-.43,z+.625),(0,-.06,z+.625),(.02,.39,z+.625)],[.025,.025,.012],'cream',seg=8)
 else:
  for r in (.5,.68):c.ring('Head',(0,0,z+.612),r,r,.012,'latte',plane='XY')
 c.ring('Head',(1.03,.04,z-.04),.48,.5,.15,'cup',start=-math.pi*.65,end=math.pi*.65)
 if ninja:
  # Wrap the mask around the cup instead of hanging a rectangular plate on it.
  for h in (-.1,.1):c.ring('Head',(0,0,z+h),.92,.92,.14,'black',plane='XY')
  for dz in (-.2,.18):c.tube('Head',[(-.88,.16,z),(-1.3,.45,z+dz),(-1.72,.57,z+dz-.1)],[.14,.13,.025],'black')
 c.eyes('Head',0,-1.005,z+.02,.39,.24,brow='black' if ninja else 'coffee')
 c.ellipsoid('Head',(0,-.94,z-.39),(.56,.07,.36),'mouth')
 c.box('Head',(0,-.99,z-.28),(.34,.025,.08),'teeth',.02)
 c.ellipsoid('Head',(0,-.99,z-.49),(.28,.02,.085),'tongue')

def ninja(c):
 c.limbs(width=1.92,arm='cup',leg='red_dark',hand='cup',foot='red_dark',arm_width=.66,leg_width=.86)
 c.belly('cup',2.24,1.59,3.68,2.14)
 c.ellipsoid('LowerTorso',(0,0,2.72),(2.02,1.4,.66),'red_dark')
 c.ring('UpperTorso',(0,0,2.99),.98,.68,.11,'black',plane='XY')
 cup(c,5.5,True);c.whistle(3.85,-.88,'gold',cord='black')
 c.clipboard('RightHand',(1.38,-1.03,3.02),.94)
 for s,side in [(-1,'Left'),(1,'Right')]:
  for dx in (0,.12):c.tube(side+'UpperLeg',[(s*(.91+dx),-.15,2.61),(s*(.97+dx),-.12,2.07),(s*(.92+dx),-.12,1.63)],[.034]*3,'cream_stripe')

def ballerina(c):
 c.limbs(width=1.75,arm='orange',leg='charcoal',hand='cup',foot='orange',arm_width=.64,leg_width=.5)
 c.belly('orange',2.03,1.53,3.7,2.0)
 c.tube('UpperTorso',[(0,-.57,4.5),(0,-.78,3.77),(0,-.59,3.02)],[.025]*3,'cream_stripe')
 # One continuous fluted fabric skirt, with two scalloped layers.
 for layer in range(2):
  v=[];f=[];n=96
  for row in range(5):
   t=row/4
   for j in range(n):
    a=math.tau*j/n;r=.71+t*.59+.075*t*math.cos(a*12);z=3.01-t*(.54+layer*.14)+.045*t*math.cos(a*12)
    v.append((math.cos(a)*r,math.sin(a)*r*.79,z))
  for row in range(4):
   for j in range(n):a=row*n+j;b=row*n+(j+1)%n;f.append((a,b,b+n,a+n))
  c.add(v,f,'pink' if layer==0 else 'pink_dark','LowerTorso',smooth=True)
 cup(c);c.whistle(3.92,-.86)
 for s in (-1,1):
  c.ellipsoid('Head',(s*.66,-.84,5.25),(.24,.025,.1),'blush')
  for j in range(2):c.tube('Head',[(s*(.5+j*.14),-1.01,5.66),(s*(.61+j*.14),-1,5.8)],[.023,.01],'coffee')
  side='Left' if s<0 else 'Right'
  for dx in (0,.11):c.tube(side+'UpperArm',[(s*.91,-.25,4.4),(s*(1.24+dx),-.36,4.12),(s*(1.32+dx),-.42,3.9)],[.025]*3,'cream_stripe')

def tree(c):
 base.tree(c)
 # Pointed leaf clusters replace spherical green blocks.
 for group,z0,radius in [('Head',5.97,1.03),('Head',4.57,.78),('UpperTorso',4.48,1.1)]:
  for i in range(19 if z0>5 else 12):
   a=i*2.399;z=z0+math.sin(i*2.1)*.23
   x=math.cos(a)*radius;y=math.sin(a)*radius*.64-.13
   c.ellipsoid(group,(x,y,z),(.25,.19,.62),'leaf_light' if i%3==0 else 'leaf',rot=ry(math.sin(a)*.85))
 for s,side in [(-1,'Left'),(1,'Right')]:
  c.ellipsoid(side+'Foot',(s*.58,-.27,.38),(.88,1.38,.62),'wood_dark')

def goose(c):
 # Retain the head/belly design, but replace the generic arms with broad wings.
 class WingCharacter:
  pass
 base.goose(c)
 # White lower belly and the arm-feather fan blend into the vest outline.
 c.ellipsoid('LowerTorso',(0,-.12,2.5),(2.5,1.97,.91),'white')
 for s,side in [(-1,'Left'),(1,'Right')]:
  c.ellipsoid(side+'UpperArm',(s*1.38,-.19,4.01),(1.05,.81,1.22),'white',rot=ry(s*.32))
  for i in range(5):
   c.ellipsoid(side+'LowerArm',(s*(1.4+i*.1),-.53,3.7-i*.18),(.42,.31,.77),'white',rot=ry(s*-.35))

def run():
 base.OUT=OUT;base.Character=SoftCharacter;base.mesh_object=skin_mesh
 base.BUILDERS=[banana,base.shark,base.croc,base.sahur,ninja,ballerina,base.trex,tree,goose,base.elephant]
 base.main()
 file=OUT/('Manifest_'+os.environ['COACH_ONLY']+'.json' if os.environ.get('COACH_ONLY') else 'Manifest.json')
 data=json.loads(file.read_text())
 for e in data:e['rig']='custom smooth skinned NPC with blended limb joints';e['version']='2.0'
 file.write_text(json.dumps(data,indent=2))

if __name__=='__main__':run()
