from pathlib import Path
import xml.etree.ElementTree as ET
root=ET.parse('D:/CatMaxxing/TheRanchSimulator.rbxlx').getroot()
def name(i):
 return next((p.text or '' for p in i.find('Properties') if p.get('name')=='Name'),'')
items=[i for i in root.iter('Item') if i.get('class')=='MeshPart' and 'TreeGrand' in name(i)]
print('TREE MESHES',len(items))
seen=set()
for i in items:
 if name(i) in seen:continue
 seen.add(name(i))
 props={p.get('name'):p for p in i.find('Properties')}
 size=props.get('size')
 if size is None:size=props.get('Size')
 print(name(i),props['MeshContent'].findtext('uri'), [float(size.findtext(a)) for a in ('X','Y','Z')])
