"""Build the approved ten meme coach concepts as original textured, skinned assets.
Run: blender -b --python tools/art/build_meme_coaches.py
Front -Y, Z up; measurements in game studs, custom R15-named skeletons.
"""
import bpy,sys,math,json,os
from pathlib import Path
from mathutils import Vector
HERE=Path(__file__).resolve().parent
sys.path.insert(0,str(HERE))
from coach_geometry import Character,rx,ry,rz
ROOT=HERE.parents[1];OUT=ROOT/'assets/exports/MemeCoaches_10'
PALETTE=json.loads((OUT/'textures/Palette.json').read_text())['slots']
CATALOG=[('01_BananaGorilla','Banana Gorilla'),('02_SneakerShark','Sneaker Shark'),('03_PilotCrocodile','Pilot Crocodile'),('04_TungTungSahur','Tung Tung Sahur'),('05_CappuccinoNinja','Cappuccino Ninja'),('06_LatteBallerina','Latte Ballerina'),('07_BlockyTRex','Blocky T-Rex'),('08_TreeBeard','Tree Beard'),('09_ChubbyGoose','Chubby Goose'),('10_CactusElephant','Cactus Elephant')]

def cup(c,z=5.5,ninja=False):
 c.tube('Head',[(0,0,z-.8),(0,0,z+.55)],[.78,1.05],'cup',seg=24)
 c.ring('Head',(0,0,z+.57),1.055,1.055,.085,'cream',plane='XY')
 c.disk('Head',(0,0,z+.64),.97,.97,'coffee',mode='latte' if not ninja else None,seg=32)
 c.ring('Head',(1.04,0,z-.05),.48,.52,.14,'cup',start=-math.pi*.65,end=math.pi*.65)
 if ninja:
  c.box('Head',(0,-.88,z+.02),(1.85,.18,.48),'black',.08)
  c.tube('Head',[(-.9,.2,z+.08),(-1.4,.4,z-.2),(-1.6,.5,z-.55)],[.13,.12,.07],'black')
  c.tube('Head',[(-.85,.25,z+.1),(-1.3,.6,z+.2),(-1.7,.7,z+.05)],[.12,.1,.04],'black')
 c.eyes('Head',0,-.99,z+.03,space=.4,size=.22,brow='black' if ninja else 'coffee')
 c.ellipsoid('Head',(0,-.96,z-.4),(.54,.09,.36),'mouth')
 c.box('Head',(0,-1.025,z-.28),(.32,.035,.09),'teeth',.02)
 c.ellipsoid('Head',(0,-1.02,z-.49),(.28,.03,.1),'tongue')

def banana(c):
 c.limbs(width=2.45,arm='fur',leg='fur',hand='tan',foot='green',arm_width=.96,leg_width=.88)
 c.belly('yellow',3.0,1.95,z=3.65,height=2.65)
 # Five curved peel lobes open around the shoulders, dark edges separate the peel.
 for j in range(5):
  a=math.tau*j/5
  p=lambda r,z:(math.sin(a)*r,math.cos(a)*r,z)
  c.tube('UpperTorso',[p(.65,2.55),p(1.22,3.35),p(1.32,4.25),p(1.65,4.67),p(1.8,4.5)],[.26,.38,.37,.24,.045],'banana_light',seg=8)
 c.ellipsoid('Head',(0,0,5.2),(1.95,1.55,1.85),'fur',power=.65)
 for s in (-1,1):
  c.ellipsoid('Head',(s*.97,-.05,5.2),(.48,.4,.63),'fur_light')
  c.ellipsoid('Head',(s*.99,-.25,5.2),(.25,.08,.35),'tan')
 c.ellipsoid('Head',(0,-.8,4.92),(1.5,.6,.85),'tan',power=.75)
 c.ellipsoid('Head',(0,-1.05,5.13),(.6,.25,.32),'fur_light')
 for s in (-1,1):c.ellipsoid('Head',(s*.14,-1.19,5.14),(.09,.035,.07),'black')
 c.eyes('Head',0,-.76,5.49,.38,.22,brow='fur')
 c.ellipsoid('Head',(0,-1.12,4.8),(.8,.08,.4),'mouth')
 c.box('Head',(0,-1.17,4.92),(.52,.03,.11),'teeth',.025)
 c.ring('Head',(0,-.02,5.88),.95,.74,.13,'green',plane='XY')
 for i in range(3):c.cone('Head',(-.25+i*.22,0,6.04),(-.32+i*.2,-.02,6.37-abs(i-1)*.1),.17,'fur')
 c.whistle(3.88,-1.06)

def shark(c):
 c.limbs(width=2.1,arm='shark',leg='shark',hand='shark',foot='blue',arm_width=.65,leg_width=.84)
 c.belly('shark',2.65,1.85,3.6,2.65)
 c.ellipsoid('UpperTorso',(0,-.87,3.7),(1.75,.29,2.13),'shark_white',power=.7)
 for s in (-1,1):
  c.box('UpperTorso',(s*.96,-.53,3.88),(.58,.66,2.12),'navy',.12,rot=ry(s*-.09))
  c.box('UpperTorso',(s*.7,-.91,3.92),(.08,.06,1.8),'white',.02)
 c.ellipsoid('Head',(0,-.06,5.35),(2.55,2.1,1.85),'shark',power=.68)
 c.ellipsoid('Head',(0,-.89,5.54),(2.4,1.23,.6),'shark',power=.65)
 c.ellipsoid('Head',(0,-1.01,5.18),(1.88,.45,.8),'shark_white',power=.65)
 c.box('Head',(0,-1.25,5.15),(1.38,.1,.36),'mouth',.11)
 for i in range(7):
  x=(i-3)*.17
  c.cone('Head',(x,-1.33,5.3),(x,-1.35,5.14),.075,'teeth')
  c.cone('Head',(x+.04,-1.33,5.01),(x+.04,-1.35,5.12),.065,'teeth')
 c.eyes('Head',0,-.94,5.72,.66,.23,brow='shark_dark')
 c.cone('UpperTorso',(0,.68,4.48),(0,1.65,5.25),.48,'shark_dark')
 c.extra['Tail']=((0,.7,2.8),(0,2.35,3.25),'LowerTorso')
 c.tube('Tail',[(0,.6,2.8),(0,1.5,2.7),(.3,2.25,3.1)],[.44,.32,.12],'shark')
 for s in (-1,1):c.cone('Tail',(.25,2.12,3.1),(.25+s*.75,2.45,3.72),.25,'shark_dark')
 c.clipboard('LeftHand',(-1.72,-.65,2.94),.9);c.whistle(3.8,-1.08)

def croc(c):
 c.limbs(width=2.3,arm='olive',leg='olive',hand='olive',foot='cream',arm_width=.66,leg_width=.84,shorts=True)
 c.belly('orange',2.65,1.75,3.55,2.15)
 c.ellipsoid('UpperTorso',(0,-.75,3.57),(1.7,.72,1.48),'orange_dark')
 for s in (-1,1):
  c.box('UpperTorso',(s*1.6,.12,3.95),(1.35,1.25,.22),'orange',.09,rot=ry(s*.08))
  c.box('UpperTorso',(s*2.18,.12,4.04),(.16,1.2,.3),'cream',.03)
 c.ellipsoid('UpperTorso',(0,-1.14,3.64),(.52,.4,.52),'silver',mat=2)
 c.extra['Propeller']=((0,-1.17,3.64),(0,-1.6,3.64),'UpperTorso')
 for a in (0,math.pi):
  c.box('Propeller',(math.sin(a+.55)*.45,-1.36,3.64+math.cos(a+.55)*.45),(.2,.13,1.18),'leather_dark',.075,rot=ry(a+.55))
 c.ellipsoid('Propeller',(0,-1.47,3.64),(.24,.2,.24),'gold',mat=2)
 c.box('Head',(0,.05,5.18),(1.8,1.5,1.5),'olive',.24)
 c.box('Head',(0,-1.0,4.95),(1.75,1.62,.63),'olive',.19)
 c.box('Head',(0,-.99,4.6),(1.67,1.56,.22),'cream',.07)
 c.box('Head',(0,-1.2,4.72),(1.65,1.4,.09),'mouth',.03)
 for s in (-1,1):
  c.ellipsoid('Head',(s*.58,-1.7,5.18),(.18,.12,.1),'olive_dark')
  for i in range(4):c.cone('Head',(s*.74,-.65-i*.26,4.78),(s*.74,-.65-i*.26,4.62),.065,'teeth')
 c.eyes('Head',0,-.72,5.53,.48,.25,brow='olive_dark')
 c.ellipsoid('Head',(0,.07,5.86),(1.85,1.5,.68),'leather',power=.6)
 for s in (-1,1):
  c.box('Head',(s*.91,.02,5.45),(.23,.78,.9),'leather',.08)
  c.ring('Head',(s*.45,-.66,5.99),.32,.23,.07,'gold')
  c.ellipsoid('Head',(s*.45,-.68,5.99),(.55,.09,.34),'sky',mat=1)
 c.box('UpperTorso',(-.78,-.59,4.05),(.47,.2,1.68),'white',.08)
 for i in range(3):c.box('UpperTorso',(-.78,-.71,3.3+i*.08),(.38,.02,.025),'gray',.005)
 c.whistle(4.1,-.94)

def sahur(c):
 c.limbs(width=1.75,shoulder=4.1,arm='wood',leg='wood',hand='wood',foot='wood_dark',arm_width=.29,leg_width=.37,hip=2.45,shoes=False)
 # One uninterrupted log, including the head; face stays attached to trunk bone.
 c.tube('UpperTorso',[(0,0,2.35),(0,0,6.02)],[.99,1.0],'wood',seg=10,mode='wood',flat=True)
 c.disk('UpperTorso',(0,0,6.025),1,1,'wood',mode='rings',seg=10)
 c.eyes('UpperTorso',0,-.96,5.25,.39,.27,brow='wood_dark')
 c.box('UpperTorso',(0,-1.05,4.87),(.25,.31,.43),'wood_light',.05)
 c.smile('UpperTorso',0,-1.025,4.49,.75,'wood_dark')
 c.whistle(3.56,-1.025,cord='teal')
 c.tube('RightHand',[(1.36,-.26,2.6),(1.65,-.15,1.65),(1.95,-.08,.8)],[.08,.16,.22],'wood_dark',seg=10,mode='wood')
 for s,side in [(-1,'Left'),(1,'Right')]:
  c.box(side+'Foot',(s*.56,-.3,.45),(.7,1.35,.42),'wood',.1,mode='wood')
  c.box(side+'LowerArm',(s*1.28,-.13,2.66),(.38,.43,.2),'teal',.04)

def ninja(c):
 c.limbs(width=1.75,arm='cup',leg='red_dark',hand='cup',foot='cream',arm_width=.52,leg_width=.78)
 c.belly('cup',2.05,1.5,3.65,2.0)
 c.box('LowerTorso',(0,-.03,2.67),(1.88,1.34,.44),'red_dark',.1)
 c.box('UpperTorso',(0,-.78,3.04),(2.0,.17,.22),'black',.04)
 cup(c,5.5,True);c.whistle(3.86,-.86,'gold',cord='black')
 c.clipboard('RightHand',(1.42,-.7,2.95),.84)
 for s,side in [(-1,'Left'),(1,'Right')]:c.box(side+'UpperLeg',(s*.85,-.05,2.05),(.055,.77,.95),'cream_stripe',.015)

def ballerina(c):
 c.limbs(width=1.6,arm='orange',leg='charcoal',hand='cup',foot='orange',arm_width=.5,leg_width=.43)
 c.belly('orange',1.95,1.42,3.68,1.9)
 c.box('UpperTorso',(0,-.78,3.69),(.055,.05,1.5),'cream_stripe',.01)
 for s in (-1,1):c.box('UpperTorso',(s*.5,-.72,3.32),(.48,.08,.12),'cream_stripe',.02)
 # Bell skirt, with alternating individual radial pleats.
 for i in range(16):
  a=math.tau*i/16
  c.tube('LowerTorso',[(.66*math.cos(a),.5*math.sin(a),2.98),(1.23*math.cos(a),.95*math.sin(a),2.48)],[.18,.25],'pink' if i%2 else 'pink_dark',seg=6)
 c.ring('LowerTorso',(0,0,2.98),.76,.58,.09,'pink',plane='XY')
 cup(c,5.5);c.whistle(3.92,-.84,'silver')
 # Extra thumb on the raised-looking hand silhouette.
 c.tube('RightHand',[(1.14,-.3,2.67),(1.48,-.4,3.02),(1.47,-.4,3.3)],[.16,.16,.13],'cup')
 for s in (-1,1):
  c.ellipsoid('Head',(s*.7,-.81,5.23),(.26,.045,.12),'blush')
  for j in range(2):c.tube('Head',[(s*(.58+j*.14),-.99,5.67),(s*(.68+j*.14),-1,5.8)],[.025,.018],'coffee',seg=5)

def trex(c):
 c.limbs(width=2.2,shoulder=4.1,arm='green',leg='purple',hand='green',foot='purple',arm_width=.42,leg_width=.85,shorts=True,short_arms=True)
 c.belly('purple',2.65,1.9,3.55,2.3)
 c.box('UpperTorso',(0,-1.0,3.62),(.065,.05,1.8),'cream_stripe',.01)
 for s in (-1,1):
  c.box('UpperTorso',(s*.87,-.79,3.7),(.1,.08,1.75),'cream_stripe',.02)
  c.box('UpperTorso',(s*.65,-.91,3.2),(.44,.05,.09),'cream_stripe',.02)
 c.box('Head',(0,-.08,5.25),(2.5,1.85,1.75),'green',.24)
 c.box('Head',(0,-1.1,5.06),(2.3,1.28,.92),'green',.19)
 c.box('Head',(0,-1.12,4.69),(2.22,1.24,.28),'cream',.07)
 c.box('Head',(0,-1.55,4.85),(2.12,.3,.17),'mouth',.035)
 for s in (-1,1):
  c.ellipsoid('Head',(s*.75,-1.65,5.36),(.19,.07,.12),'green_dark')
  for i in range(4):c.cone('Head',(s*(.24+i*.22),-1.72,4.96),(s*(.24+i*.22),-1.74,4.8),.075,'teeth')
  for i in range(2):c.cone(('Left' if s<0 else 'Right')+'Hand',(s*1.51,-.53-i*.2,3.0),(s*1.52,-.72-i*.2,2.94),.075,'cream')
 c.eyes('Head',0,-.98,5.72,.68,.26,brow='green_dark')
 c.extra['Tail']=((0,.8,2.8),(1.3,2.2,2.6),'LowerTorso')
 c.tube('Tail',[(0,.6,2.85),(.45,1.45,2.45),(1.3,2.1,2.55),(1.95,2.13,2.97)],[.65,.46,.27,.04],'green',seg=12)
 for i in range(3):c.cone('Tail',(.42+i*.45,1.4+i*.27,2.95),(.42+i*.45,1.4+i*.27,3.27),.13,'green_dark')
 c.whistle(3.95,-1.03,'gold')

def tree(c):
 c.limbs(width=1.95,arm='wood_dark',leg='wood_dark',hand='wood',foot='wood_dark',arm_width=.5,leg_width=.64,shoes=False)
 c.belly('wood_dark',2.35,1.8,3.7,2.5)
 c.ellipsoid('Head',(0,.05,5.12),(2.15,1.7,1.94),'wood',power=.7,mode='wood')
 c.tube('Head',[(0,-.86,5.4),(0,-1.18,5.05),(.02,-1.39,4.77)],[.16,.15,.08],'wood_dark')
 c.eyes('Head',0,-.86,5.46,.46,.2,brow='wood_dark')
 c.smile('Head',0,-.91,4.72,.67,'wood_dark')
 # Distinct asymmetrical branch crown and foliage clusters.
 for i in range(9):
  a=i*2.4;xx=math.sin(a)*(.75 if i<6 else .4);yy=math.cos(a)*.6;zz=5.85+(i%3)*.18
  c.tube('Head',[(xx*.65,yy*.65,5.55),(xx,yy,zz+.3)],[.14,.045],'wood_dark')
  c.ellipsoid('Head',(xx,yy,zz),(.9,.8,.67),'leaf' if i%2 else 'leaf_light',seg=8,rings=6,power=.6)
 for s in (-1,1):
  for i in range(3):c.ellipsoid('Head',(s*(.18+i*.22),-.78,4.53-i*.11),(.65,.55,.7),'leaf_dark',seg=8,rings=6)
  for i in range(3):
   c.tube(('Left' if s<0 else 'Right')+'Foot',[(s*.56,.1,.7),(s*(.65+i*.22),-.65,.3),(s*(.7+i*.25),-1.05,.2)],[.22,.18,.1],'wood_dark',mode='wood')
  c.ellipsoid('UpperTorso',(s*1.1,0,4.51),(.76,.85,.54),'leaf',seg=8,rings=6)
 # Referee front bib, separate narrow black stripes.
 c.box('UpperTorso',(0,-.9,3.62),(1.65,.15,1.7),'white',.06)
 for i in range(5):c.box('UpperTorso',(-.64+i*.32,-.99,3.62),(.15,.04,1.61),'black',.01)
 c.whistle(3.8,-1.06)
 c.ellipsoid('LeftHand',(-1.5,-.64,2.78),(.6,.17,.65),'silver',mat=2)
 c.ellipsoid('LeftHand',(-1.5,-.74,2.78),(.47,.045,.5),'white')
 c.box('LeftHand',(-1.5,-.77,2.83),(.035,.025,.23),'black',.005,rot=ry(-.6))

def goose(c):
 c.limbs(width=2.1,arm='white',leg='orange',hand='white',foot='blue',arm_width=.68,leg_width=.46,shoulder=4.25)
 c.belly('blue',3.12,2.28,3.45,2.5)
 c.ellipsoid('UpperTorso',(0,-1.08,3.63),(2.15,.32,1.95),'sky')
 c.tube('Head',[(0,0,4.25),(0,0,5.15),(0,-.2,5.65)],[.5,.4,.56],'white',seg=16)
 c.ellipsoid('Head',(0,-.23,5.8),(1.55,1.36,1.42),'white',power=.7)
 c.ellipsoid('Head',(0,-1.06,5.57),(1.25,1.04,.3),'orange',power=.55)
 c.ellipsoid('Head',(0,-1.08,5.28),(1.04,.67,.48),'mouth',power=.6)
 c.ellipsoid('Head',(0,-1.01,5.1),(1.13,.94,.15),'orange',power=.55)
 c.eyes('Head',0,-.8,6.0,.4,.2,brow='gray')
 c.ring('Head',(0,-.18,6.24),.71,.61,.12,'sweat_blue',plane='XY')
 for s,side in [(-1,'Left'),(1,'Right')]:
  for i in range(3):c.ellipsoid(side+'LowerArm',(s*(1.42+i*.13),-.35,3.25-i*.12),(.37,.52,.99),'white',seg=10,rings=8,rot=ry(s*-.17))
 # Basketball under right wing, genuinely modeled dark seams.
 c.ellipsoid('RightHand',(1.83,-.7,2.93),(1.1,1.1,1.1),'orange',seg=20,rings=12)
 c.ring('RightHand',(1.83,-.7,2.93),.557,.557,.022,'leather_dark',plane='XY')
 c.ring('RightHand',(1.83,-.7,2.93),.557,.557,.022,'leather_dark')
 c.whistle(4.01,-1.12)

def elephant(c):
 c.limbs(width=2.5,arm='cactus',leg='cactus',hand='cactus',foot='red',arm_width=.72,leg_width=.79)
 c.belly('red_dark',2.8,1.95,3.6,2.35)
 c.ellipsoid('UpperTorso',(0,-.95,3.6),(1.3,.18,1.9),'cream',power=.6)
 for s in (-1,1):
  c.box('UpperTorso',(s*.79,-.82,3.7),(.36,.19,1.94),'red',.06)
  for i in range(2):c.ellipsoid('UpperTorso',(s*.65,-.99,3.5+i*.4),(.08,.045,.08),'gold',seg=8,rings=4)
 c.ellipsoid('Head',(0,-.02,5.4),(2.15,1.7,1.95),'cactus',power=.6)
 for s in (-1,1):
  c.ellipsoid('Head',(s*1.25,.02,5.42),(1.19,.59,1.85),'cactus',seg=12,rings=10,power=.65)
  for i in range(3):c.tube('Head',[(s*(.94+i*.2),-.3,4.85),(s*(1.01+i*.2),-.32,5.4),(s*(.96+i*.2),-.29,6.01)],[.033]*3,'cactus_light',seg=5)
  c.tube('Head',[(s*.69,-.74,5.03),(s*.74,-1.11,4.78),(s*.84,-1.26,4.98)],[.15,.11,.015],'teeth')
 c.eyes('Head',0,-.84,5.66,.45,.22,brow='cactus_dark')
 c.extra['Trunk']=((0,-.72,5.25),(0,-1.6,4.55),'Head')
 c.tube('Trunk',[(0,-.76,5.22),(0,-1.14,4.99),(0,-1.35,4.5),(.2,-1.54,4.28),(.45,-1.65,4.47)],[.3,.29,.24,.19,.15],'cactus',seg=12)
 for i in range(4):c.box('Trunk',(0,-1.54,4.68+i*.13),(.31,.025,.025),'cactus_dark',.006)
 c.ellipsoid('Head',(0,.02,6.28),(2.08,1.66,.66),'red',power=.65)
 c.box('Head',(0,-.91,6.16),(1.91,.94,.14),'red',.06)
 c.box('Head',(0,-.81,6.38),(.31,.04,.25),'cream',.04)
 for s in (-1,1):
  for i in range(3):c.cone('Head',(s*1.74,.03,5.03+i*.38),(s*1.89,.01,5.09+i*.38),.05,'cream')
 c.clipboard('LeftHand',(-1.8,-.7,2.94),.87);c.whistle(3.9,-1.09,'silver')

BUILDERS=[banana,shark,croc,sahur,ninja,ballerina,trex,tree,goose,elephant]

def material(name,roughness,metallic=0):
 m=bpy.data.materials.new(name);m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF');bs.inputs['Roughness'].default_value=roughness;bs.inputs['Metallic'].default_value=metallic
 t=m.node_tree.nodes.new('ShaderNodeTexImage');t.image=bpy.data.images.load(str(OUT/'textures/CoachAtlas.png'),check_existing=True)
 m.node_tree.links.new(t.outputs['Color'],bs.inputs['Base Color']);return m

def create_rig(c,key):
 arm=bpy.data.armatures.new(key+'_Skeleton');rig=bpy.data.objects.new(key+'_Rig',arm);bpy.context.collection.objects.link(rig)
 bpy.context.view_layer.objects.active=rig;rig.select_set(True);bpy.ops.object.mode_set(mode='EDIT')
 defs={'HumanoidRootPart':((0,0,2.5),(0,0,2.9),None),'LowerTorso':((0,0,2.5),(0,0,3.05),'HumanoidRootPart'),'UpperTorso':((0,0,3.05),(0,0,4.35),'LowerTorso'),'Head':((0,0,4.35),(0,0,5.8),'UpperTorso')}
 for side,sg in [('Left',-1),('Right',1)]:
  j=c.joints
  sh=j[side+'Shoulder'];el=j[side+'Elbow'];wr=j[side+'Wrist'];hi=j[side+'Hip'];kn=j[side+'Knee'];an=j[side+'Ankle']
  defs.update({side+'UpperArm':(sh,el,'UpperTorso'),side+'LowerArm':(el,wr,side+'UpperArm'),side+'Hand':(wr,(wr[0],wr[1],wr[2]-.4),side+'LowerArm'),side+'UpperLeg':(hi,kn,'LowerTorso'),side+'LowerLeg':(kn,an,side+'UpperLeg'),side+'Foot':(an,(an[0],-.7,.4),side+'LowerLeg')})
 defs.update(c.extra)
 for name,(head,tail,parent) in defs.items():
  b=arm.edit_bones.new(name);b.head=head;b.tail=tail
  if parent:b.parent=arm.edit_bones[parent]
 bpy.ops.object.mode_set(mode='OBJECT');rig.show_in_front=True;rig.select_set(False)
 return rig

def mesh_object(c,key,mats):
 mesh=bpy.data.meshes.new(key+'_Geometry');mesh.from_pydata(c.vertices,[],c.faces);mesh.update()
 ob=bpy.data.objects.new(key+'_Body',mesh);bpy.context.collection.objects.link(ob)
 for m in mats:mesh.materials.append(m)
 uv=mesh.uv_layers.new(name='CoachAtlasUV')
 for p,coords,sm,mi in zip(mesh.polygons,c.uvs,c.smooth,c.mats):
  p.use_smooth=sm;p.material_index=mi
  for li,co in zip(p.loop_indices,coords):uv.data[li].uv=co
 for b in sorted(set(c.bones)):
  vg=ob.vertex_groups.new(name=b);vg.add([i for i,x in enumerate(c.bones) if x==b],1,'REPLACE')
 # Recalculate all closed primitive normals after construction.
 import bmesh
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
 return ob

def stage():
 scene=bpy.context.scene;scene.render.engine='BLENDER_EEVEE'
 scene.render.resolution_x=700;scene.render.resolution_y=800;scene.render.resolution_percentage=100
 scene.render.image_settings.file_format='PNG';scene.render.film_transparent=False
 if not scene.world:scene.world=bpy.data.worlds.new('CoachWorld')
 scene.world.use_nodes=True
 scene.world.node_tree.nodes.get('Background').inputs['Color'].default_value=(.55,.67,.85,1)
 scene.world.node_tree.nodes.get('Background').inputs['Strength'].default_value=.35
 scene.view_settings.view_transform='AgX'
 scene.view_settings.look='AgX - Medium High Contrast'
 bpy.ops.mesh.primitive_plane_add(size=200,location=(0,0,-.025));floor=bpy.context.object;floor.name='PreviewFloor'
 m=bpy.data.materials.new('PreviewBackdrop');m.use_nodes=True;m.node_tree.nodes.get('Principled BSDF').inputs['Base Color'].default_value=(.38,.56,.73,1);floor.data.materials.append(m)
 for name,loc,power,size in [('Key',(-5,-8,12),1700,7),('Fill',(6,-3,8),1100,6),('Rim',(2,6,10),1900,5)]:
  d=bpy.data.lights.new(name,'AREA');d.energy=power;d.shape='DISK';d.size=size
  o=bpy.data.objects.new(name,d);scene.collection.objects.link(o);o.location=loc;o.rotation_euler=(Vector((0,0,3))-o.location).to_track_quat('-Z','Y').to_euler()
 d=bpy.data.cameras.new('PreviewCamera');camera=bpy.data.objects.new('PreviewCamera',d);scene.collection.objects.link(camera);scene.camera=camera;d.type='ORTHO';d.ortho_scale=8.6
 return camera

def render(camera,path,angle=-.32):
 camera.location=(math.sin(angle)*16,-math.cos(angle)*16,9.2)
 camera.rotation_euler=(Vector((0,0,3.1))-camera.location).to_track_quat('-Z','Y').to_euler()
 bpy.context.scene.render.filepath=str(path);bpy.ops.render.render(write_still=True)

def main():
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
 mats=[material('CoachFabric',.66),material('CoachEyes',.22),material('CoachMetal',.28,.68)]
 camera=stage();manifest=[]
 select=os.environ.get('COACH_ONLY')
 for index,((key,title),build) in enumerate(zip(CATALOG,BUILDERS)):
  if select and select not in key:continue
  folder=OUT/key;folder.mkdir(parents=True,exist_ok=True)
  c=Character(PALETTE);build(c);ob=mesh_object(c,key,mats);rig=create_rig(c,key)
  ob.parent=rig;mod=ob.modifiers.new('CoachSkin','ARMATURE');mod.object=rig
  bpy.context.scene.unit_settings.system='NONE'
  ob['CoachId']=index+1;ob['DisplayName']=title;ob['FrontAxis']='-Y';ob['AssetVersion']='1.0'
  bpy.ops.object.select_all(action='DESELECT');ob.select_set(True);rig.select_set(True);bpy.context.view_layer.objects.active=rig
  bpy.ops.export_scene.fbx(filepath=str(folder/(key+'_Rigged.fbx')),use_selection=True,object_types={'MESH','ARMATURE'},add_leaf_bones=False,bake_anim=False,axis_forward='-Z',axis_up='Y',path_mode='COPY',embed_textures=True,use_armature_deform_only=False)
  bpy.ops.export_scene.gltf(filepath=str(folder/(key+'.gltf')),export_format='GLTF_SEPARATE',use_selection=True,export_animations=False,export_yup=True,export_all_influences=True)
  bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(folder/(key+'.blend')))
  render(camera,folder/'Preview_ThreeQuarter.png')
  render(camera,folder/'Preview_Front.png',0)
  render(camera,folder/'Preview_Back.png',math.pi-.45)
  tris=sum(len(p.vertices)-2 for p in ob.data.polygons)
  bounds=[min(v.co[a] for v in ob.data.vertices) for a in range(3)]+[max(v.co[a] for v in ob.data.vertices) for a in range(3)]
  manifest.append({'id':index+1,'key':key,'name':title,'vertices':len(ob.data.vertices),'triangles':tris,'bones':len(rig.data.bones),'bounds':bounds,'rig':'custom rigid skin with R15 body bone names','texture':'textures/CoachAtlas.png','specialBones':list(c.extra)})
  print('COACH_DONE',key,tris,flush=True)
  bpy.data.objects.remove(ob,do_unlink=True);bpy.data.objects.remove(rig,do_unlink=True)
 (OUT/('Manifest_'+select+'.json' if select else 'Manifest.json')).write_text(json.dumps(manifest,indent=2),encoding='utf-8')
 print('ALL_COACHES_BUILT',len(manifest),flush=True)

if __name__=='__main__':main()
