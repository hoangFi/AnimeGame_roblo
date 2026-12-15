"""V6: than/ao v3 + toc mau tu Toolbox (mien phi) chinh lai:
 - dat lai vi tri cho om dau R6 (dich ra truoc 0.22, nang 0.1, phong to 1.14 quanh tam dau) = ban v4 da duyet
 - bo cac soi toc manh lo ra ngoai (thanh phan rat mong so voi chieu dai)
 - lam day nhe cac lon xoe hai ben (gian theo chieu doc quanh tam tung lon)."""
import bpy,bmesh,json,math,shutil,sys
from pathlib import Path
from mathutils import Vector
HERE=Path(__file__).resolve().parent;sys.path.insert(0,str(HERE))
import build_goko_r6 as base
import build_goko_r6_v3 as v3
SRC=base.ROOT/'assets/exports/Goko_R6_v3'
OUT=base.ROOT/'assets/exports/Goko_R6_v6';TEX=OUT/'textures'
FIT_D,FIT_S,PIV=Vector((0,-.22,.1)),1.14,Vector((0,0,2.5))
SIDE_THICKEN=1.18
STATS=[]

def components(bm):
 seen=set();out=[]
 for v in bm.verts:
  if v in seen:continue
  stack=[v];comp=[]
  while stack:
   q=stack.pop()
   if q in seen:continue
   seen.add(q);comp.append(q);stack.extend(e.other_vert(q) for e in q.link_edges)
  out.append(comp)
 return out

def hair(rig,body):
 o=v3.hair(rig,body)
 bm=bmesh.new();bm.from_mesh(o.data)
 for v in bm.verts:v.co=PIV+(v.co-PIV)*FIT_S+FIT_D
 remove=[]
 for comp in components(bm):
  faces={f for v in comp for f in v.link_faces}
  area=sum(f.calc_area() for f in faces)
  ps=[v.co for v in comp];lo=Vector([min(p[i] for p in ps) for i in range(3)]);hi=Vector([max(p[i] for p in ps) for i in range(3)])
  diag=(hi-lo).length;thin=area/max(diag*diag,1e-6)
  c=sum(ps,Vector())/len(ps)
  STATS.append((round(diag,3),round(area,4),round(thin,4),len(comp),tuple(round(x,2) for x in c)))
  if len(comp)<40 and thin<.1:remove.extend(comp)  # soi toc manh (dien tich rat nho so voi chieu dai)
 bmesh.ops.delete(bm,geom=remove,context='VERTS')
 # lam day lon xoe hai ben: tach phan ngoai dau (|x|>.8) thanh tung mui lon, gian doc quanh tam mui,
 # muc gian tang dan theo |x| de khong rach cho noi voi phan trong
 out={f for f in bm.faces if all(abs(v.co.x)>.8 and 2.3<v.co.z<3.9 for v in f.verts)}
 seen=set()
 for f0 in out:
  if f0 in seen:continue
  stack=[f0];group=set()
  while stack:
   f=stack.pop()
   if f in seen:continue
   seen.add(f);group.add(f)
   for e in f.edges:
    for g in e.link_faces:
     if g in out and g not in seen:stack.append(g)
  vs={v for f in group for v in f.verts}
  if len(vs)<6:continue
  cz=sum(v.co.z for v in vs)/len(vs)
  for v in vs:
   w=max(0,min(1,(abs(v.co.x)-.8)/.35))
   v.co.z=cz+(v.co.z-cz)*(1+(SIDE_THICKEN-1)*w)
 bm.to_mesh(o.data);bm.free();o.data.update()
 return o

def main():
 TEX.mkdir(parents=True,exist_ok=True)
 for f in (SRC/'textures').glob('*.png'):shutil.copy2(f,TEX/f.name)
 (OUT/'source_hair').mkdir(exist_ok=True)
 for f in (SRC/'source_hair').iterdir():shutil.copy2(f,OUT/'source_hair'/f.name)
 v3.OUT=OUT;v3.TEX=TEX
 base.OUT=OUT;base.TEX=TEX;base.texture_body=v3.texture_body;base.build_hair=hair
 base.main()
 m=json.loads((OUT/'Manifest.json').read_text());m['name']='Goko R6 prototype v6'
 m['textures']+=['textures/Goko_TorsoTop_Baked.png','textures/Goko_TorsoBottom_Baked.png','textures/Goko_TorsoLeft_Baked.png','textures/Goko_TorsoRight_Baked.png']
 m['hairSource']='Free Roblox Toolbox/Creator Store hair model (user-supplied goku hair.obj), refit + thin strands removed + side locks thickened'
 m['hairFit']={'offset':list(FIT_D),'scale':FIT_S,'pivot':list(PIV),'sideThicken':SIDE_THICKEN}
 (OUT/'Manifest.json').write_text(json.dumps(m,indent=2))
 for name,a in [('01_Front',0),('02_FrontLeft',-math.pi/4),('03_Left',-math.pi/2),('04_BackLeft',-math.pi*3/4),('05_Back',math.pi),('06_BackRight',math.pi*3/4),('07_Right',math.pi/2),('08_FrontRight',math.pi/4)]:
  v3.shot('Review_'+name,(math.sin(a)*17,-math.cos(a)*17,3.2),(0,.05,1.4),8.6)
 cam=bpy.context.scene.camera;cam.location=(-6,-16,4.7);cam.rotation_euler=(Vector((0,.05,1.4))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.ortho_scale=8.6
 bpy.ops.file.pack_all();bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'Goko_R6.blend'))
 for s in sorted(STATS):print('COMP',s)
 print('GOKO_V6_BUILT',flush=True)

if __name__=='__main__':main()
