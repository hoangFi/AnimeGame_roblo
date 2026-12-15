"""Read-only extraction of existing Catmaxxing tree mesh assets into this project."""
import copy,json,re,shutil,hashlib
from pathlib import Path
import numpy as np
import xml.etree.ElementTree as E
ROOT=Path(__file__).resolve().parents[1];SOURCE=Path('D:/CatMaxxing')
OUT=ROOT/'assets/exports/HubV1/CatmaxxingTrees';OUT.mkdir(parents=True,exist_ok=True)
place=SOURCE/'TheRanchSimulator.rbxlx';before=hashlib.sha256(place.read_bytes()).hexdigest()
root=E.parse(place).getroot()
def props(i):return {p.get('name'):p for p in i.find('Properties')}
def name(i):return props(i).get('Name').text or ''
def cf(p):
 a=p['CFrame'];m=np.eye(4);m[:3,3]=[float(a.findtext(k)) for k in ('X','Y','Z')]
 m[:3,:3]=[[float(a.findtext('R'+str(i)+str(j))) for j in range(3)] for i in range(3)];return m
def size(p):
 a=p.get('size');a=p.get('Size') if a is None else a
 return np.array([float(a.findtext(k)) for k in ('X','Y','Z')])
def matrix_xml(parent,m):
 a=E.SubElement(parent,'CoordinateFrame',name='CFrame')
 for k,v in zip(('X','Y','Z'),m[:3,3]):E.SubElement(a,k).text=str(v)
 for i in range(3):
  for j in range(3):E.SubElement(a,'R'+str(i)+str(j)).text=str(m[i,j])
def vec_xml(parent,n,v):
 a=E.SubElement(parent,'Vector3',name=n)
 for k,value in zip(('X','Y','Z'),v):E.SubElement(a,k).text=str(value)
meshes=[i for i in root.iter('Item') if i.get('class')=='MeshPart' and 'TreeGrand' in name(i)]
variants=['TreeGrand','TreeGrandWide','TreeGrandLean','TreeGrandTall','TreeGrandTwin','TreeGrandAutumn']
library=E.Element('roblox',version='4');model=E.SubElement(library,'Item',{'class':'Model','referent':'CatTreeLibrary'})
E.SubElement(E.SubElement(model,'Properties'),'string',name='Name').text='HubTreeLibrary'
manifest=[]
for idx,variant in enumerate(variants):
 trunks=[i for i in meshes if name(i).endswith('_'+variant+'Trunk')]
 leaves=[i for i in meshes if name(i).endswith('_'+variant+'Leaves')]
 assert trunks and leaves,variant
 trunk=trunks[0];tp=props(trunk);tc=cf(tp)
 leaf=min(leaves,key=lambda i:np.linalg.norm((cf(props(i))[:3,3]-tc[:3,3])[[0,2]]))
 lp=props(leaf);lc=cf(lp)
 origin=np.eye(4);origin[:3,:3]=tc[:3,:3];origin[:3,3]=[tc[0,3],tc[1,3]-size(tp)[1]/2,tc[2,3]]
 height=max(tc[1,3]+size(tp)[1]/2,lc[1,3]+size(lp)[1]/2)-origin[1,3];scale=24/height
 mi=E.SubElement(model,'Item',{'class':'Model','referent':f'Tree{idx}'})
 pr=E.SubElement(mi,'Properties');E.SubElement(pr,'string',name='Name').text=variant
 records=[]
 for suffix,source in [('Trunk',trunk),('Leaves',leaf)]:
  p=props(source);m=np.linalg.inv(origin)@cf(p);m[:3,3]*=scale;s=size(p)*scale
  part=E.SubElement(mi,'Item',{'class':'MeshPart','referent':f'Tree{idx}{suffix}'})
  pp=E.SubElement(part,'Properties');E.SubElement(pp,'string',name='Name').text=variant+suffix
  for key in ['MeshContent','TextureContent','InitialSize','DoubleSided','Color3uint8','Material','RenderFidelity']:
   if key in p:pp.append(copy.deepcopy(p[key]))
  E.SubElement(pp,'bool',name='Anchored').text='true';E.SubElement(pp,'bool',name='CanCollide').text='false'
  E.SubElement(pp,'bool',name='CanTouch').text='false';E.SubElement(pp,'bool',name='CanQuery').text='false'
  matrix_xml(pp,m);vec_xml(pp,'size',s)
  color=int(p['Color3uint8'].text);rgb=[((color>>shift)&255)/255 for shift in (16,8,0)]
  record={'name':variant+suffix,'mesh':p['MeshContent'].findtext('uri'),'texture':p['TextureContent'].findtext('uri'),
   'size':s.tolist(),'cframe':m[:3,3].tolist()+m[:3,:3].flatten().tolist(),'color':rgb,'sourceObject':'Nature_'+variant+'_'+variant+suffix}
  record['initialSize']=[float(p['InitialSize'].findtext(a)) for a in ('X','Y','Z')]
  records.append(record)
 manifest.append({'variant':variant,'parts':records})
E.ElementTree(library).write(OUT/'HubTreeLibrary.rbxmx',encoding='utf-8',xml_declaration=True)
(OUT/'TreeLibrary.json').write_text(json.dumps(manifest,indent=2))
shutil.copy2(SOURCE/'assets/meshes/nature_kit/tree_grand.blend',OUT/'Catmaxxing_TreeGrand_Source.blend')
assert hashlib.sha256(place.read_bytes()).hexdigest()==before
(OUT/'Source.json').write_text(json.dumps({'project':'D:/CatMaxxing','sourcePlaceSha256':before,'sourceUnchanged':True,'variants':variants,'usesExistingUploadedMeshAndTextureIds':True,'smoothNormals':'Local Blender source has smooth leaves; existing Roblox mesh IDs retain their original normals until reimported.','StudioCrossExperienceAssetAccess':'Not verified'},indent=2))
print('CAT_TREE_LIBRARY_EXTRACTED',len(manifest),'variants; source unchanged')
