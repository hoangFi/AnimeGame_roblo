"""Sync just hub script sources into the baked copy and verify the deliverable."""
from pathlib import Path
import xml.etree.ElementTree as E
import sys,json,hashlib
ROOT=Path(__file__).resolve().parents[1];OUT=ROOT/'assets/exports/HubV1'
place=ROOT/'place/HustleForABetterLife_HubV1.rbxlx';root=E.parse(place).getroot()
def name(i):return next((p.text for p in i.find('Properties') if p.get('name')=='Name'),'')
for script,source in [('HubBuilder','src/ReplicatedStorage/Shared/HubBuilder.lua'),('HubCourt','src/ReplicatedStorage/Shared/HubCourt.lua'),('HubService','src/ServerScriptService/Services/HubService.lua'),('HubMain','src/ServerScriptService/HubMain.server.lua')]:
 items=[i for i in root.iter('Item') if name(i)==script and i.get('class') in ('Script','ModuleScript')]
 assert len(items)==1
 items[0].find('Properties/ProtectedString').text=(ROOT/source).read_text(encoding='utf-8')
ws=next(i for i in root.findall('Item') if i.get('class')=='Workspace')
hub=next(i for i in ws.findall('Item') if name(i)=='SocialHub')
trees=[i for i in hub.iter('Item') if i.get('class')=='MeshPart']
assert len(trees)==28
court=next(i for i in hub.findall('Item') if name(i)=='ShootoutCourt')
assert sum(name(i)=='AcrylicBackboard' for i in court.iter('Item'))==2
assert sum(i.get('class')=='SurfaceLight' for i in court.iter('Item'))==8
for t in trees:
 p={x.get('name'):x for x in t.find('Properties')}
 assert p['MeshContent'].findtext('uri').startswith('rbxassetid://')
 assert p['TextureContent'].findtext('uri').startswith('rbxassetid://')
 assert p['InitialSize'] is not None
plots=next(i for i in ws.findall('Item') if name(i)=='PlayerPlots')
assert len(plots.findall('Item'))==8
E.ElementTree(root).write(place,encoding='utf-8',xml_declaration=True)
sys.path.insert(0,str(ROOT/'tools/.runtime'))
from lupa.lua54 import LuaRuntime
lua=LuaRuntime()
lua.execute('assert(load(...))',(OUT/'InstallHub.lua').read_text())
print('PASS: 8 plots, 28 original tree mesh instances with textures/bounds, current hub sources, installer Lua syntax')
