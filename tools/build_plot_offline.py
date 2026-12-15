"""Execute the real map builder with a small offline Roblox data adapter.

Produces a baked .rbxlx and geometry JSON for Blender. Engine behavior must still
be checked in Studio. The original .rbxl is never changed.
"""
import json
import base64
import struct
import sys
import xml.etree.ElementTree as ET
import argparse
import math
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
args=argparse.ArgumentParser()
args.add_argument('--decor-preview',action='store_true')
args.add_argument('--hub-preview',action='store_true')
args=args.parse_args()
sys.path.insert(0,str(ROOT/'tools/.runtime'))
from lupa.lua54 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True)
lua.execute((ROOT/'tools/plot_test_runtime.lua').read_text(encoding='utf-8'))
g=lua.globals()
shared=ROOT/'src/ReplicatedStorage/Shared'
if args.hub_preview:
    lua.execute("local m=Instance.new('ModuleScript');m.Name='HubCourt';m.Parent=game.ReplicatedStorage.Shared")
    g.loadModule('HubCourt',(shared/'HubCourt.lua').read_text(encoding='utf-8'),g.game.ReplicatedStorage.Shared.HubCourt)
    lua.execute("local m=Instance.new('ModuleScript');m.Name='HubBuilder';m.Parent=game.ReplicatedStorage.Shared")
    g.loadModule('HubBuilder',(shared/'HubBuilder.lua').read_text(encoding='utf-8'),g.game.ReplicatedStorage.Shared.HubBuilder)
    tree_file=ROOT/'assets/exports/HubV1/CatmaxxingTrees/TreeLibrary.json'
    if tree_file.exists():
        library=g.Instance.new('Model');library.Name='HubTreeLibrary';library.Parent=g.game.ServerStorage
        for variant in json.loads(tree_file.read_text()):
            model=g.Instance.new('Model');model.Name=variant['variant'];model.Parent=library
            for row in variant['parts']:
                p=g.Instance.new('MeshPart');p.Name=row['name'];p.Size=g.Vector3.new(*row['size']);p.InitialSize=g.Vector3.new(*row.get('initialSize',row['size']))
                c=row['cframe'];p.CFrame=g.CFrame.fromMatrix(g.Vector3.new(*c[:3]),g.Vector3.new(c[3],c[6],c[9]),g.Vector3.new(c[4],c[7],c[10]),g.Vector3.new(c[5],c[8],c[11]))
                p.Color=g.Color3.new(*row['color']);p.MeshContent=row['mesh'];p.TextureContent=row['texture'];p.Material=g.Enum.Material.SmoothPlastic;p.Anchored=True;p.CanCollide=False;p.CanTouch=False;p.Parent=model
g.loadModule('StationStyles',(shared/'Config/StationStyles.lua').read_text(encoding='utf-8'),g.game.ReplicatedStorage.Shared.Config.StationStyles)
for name in ('ShootingStation','PlotDecor','PlotBuilder','PlotTargets'):
    g.loadModule(name,(shared/(name+'.lua')).read_text(encoding='utf-8'))
g.loadModule('Basketballs',(shared/'Config/Basketballs.lua').read_text(encoding='utf-8'),g.game.ReplicatedStorage.Shared.Config.Basketballs)
g.loadModule('BallFactory',(shared/'BallFactory.lua').read_text(encoding='utf-8'))
lua.execute((ROOT/'tools/MapBuilder.lua').read_text(encoding='utf-8'))
if args.hub_preview:
    lua.execute('''
    local originals={}
    for _,p in ipairs(workspace.PlayerPlots:GetChildren())do
      originals[#originals+1]={plot=p,count=#p:GetDescendants(),rim=p.Slots.Slot_1.Hoop.Value.Rim}
    end
    local hub=MODULES.HubBuilder.Ensure();local count=#hub:GetDescendants()
    assert(hub==MODULES.HubBuilder.Ensure(),'Ensure rebuilt current hub')
    assert(count==#hub:GetDescendants(),'Hub duplicated')
    MODULES.HubBuilder.Rebuild()
    for _,entry in ipairs(originals)do
      assert(entry.count==#entry.plot:GetDescendants(),'Hub changed plot geometry')
      assert(entry.rim==entry.plot.Slots.Slot_1.Hoop.Value.Rim,'Hub replaced a plot target')
    end
    hub=workspace.SocialHub
    assert(hub.HubSpawn:IsA('SpawnLocation'))
    assert(hub.ShootoutCourt and hub.CashLeaderboard and hub.MakesLeaderboard)
    assert(not hub:FindFirstChild('Reserved'))
    local links=0
    for _,p in ipairs(hub.Paths:GetChildren())do if p.Name=='PlotLink'then
      links=links+1;assert(math.abs(p.Position.X)==137)
    end end
    assert(links==8,'Hub needs eight plot connections')
    if game.ServerStorage:FindFirstChild('HubTreeLibrary') then
      local trees,meshes=0,0
      for _,o in ipairs(hub.Gardens:GetDescendants())do
        if o.Name=='CatmaxxingTree'then trees=trees+1;assert(#o:GetChildren()==2)end
        if o:IsA('MeshPart')then meshes=meshes+1;assert(o.MeshContent:find('rbxassetid://',1,true)==1)end
        assert(o.Name~='ParkTree','A placeholder tree remained')
      end
      assert(trees==14 and meshes==28,'Expected 14 original Catmaxxing trees')
    end
    ''')
    print('PASS: hub rebuild preserves all 8 plots and target identities; Ensure idempotent; 8 plot connections')
lua.execute("local f=Instance.new('Folder');f.Name='Services';f.Parent=game.ServerScriptService;local m=Instance.new('ModuleScript');m.Name='ShowcaseService';m.Parent=f")
showcase=g.loadModule('ShowcaseService',(ROOT/'src/ServerScriptService/Services/ShowcaseService.lua').read_text(encoding='utf-8'),g.game.ServerScriptService.Services.ShowcaseService)
showcase.Init()
lua.execute((ROOT/'tools/DevTestPlotV2.lua').read_text(encoding='utf-8').replace('count += 1','count = count + 1'))
lua.execute('''
local B=MODULES.PlotBuilder
local p=workspace.PlayerPlots.Plot_1
B.StyleSlot(p,1,'occupied',Color3.fromRGB(255,145,45))
B.StyleSlot(p,2,'next')
assert(p.Stations.Station_1.Status.SurfaceGui.Text.Text=='')
assert(p.Stations.Station_2.Status.SurfaceGui.Text.Text=='UNLOCK')
B.StyleSlot(p,2,'ready')
assert(p.Stations.Station_2.Edge.Material==Enum.Material.Neon)
B.StyleSlot(p,2,'empty')
assert(p.Stations.Station_2.Status.SurfaceGui.Text.Text=='EQUIP')
B.StyleSlot(p,2,'locked')
local count=#p:GetDescendants()
B.EnsureAll()
assert(#p:GetDescendants()==count,'EnsureAll should not duplicate current plots')
''')
print('PASS: ten unique targets per plot, outward trajectories, counters, state styles and idempotence')
if not args.decor_preview:lua.execute('''
local p=workspace.PlayerPlots.Plot_1
local rim=p.Slots.Slot_1.Hoop.Value.Rim
local position=rim.Position
for id=1,20 do
 local oldNet=p.Slots.Slot_1.Hoop.Value.Net
 MODULES.PlotBuilder.SetStationStyle(p,1,id)
 assert(p.Slots.Slot_1.Hoop.Value.Rim==rim,'Rim identity changed')
 assert((rim.Position-position).Magnitude<.00001,'Rim moved')
 assert(p.Slots.Slot_1.Hoop.Value.Net==oldNet,'Net identity changed')
 assert(p.Stations.Station_1:GetAttribute('StyleId')==id)
end
MODULES.PlotBuilder.SetStationStyle(p,1,1)
local templates=Instance.new('Model');templates.Name='ShootingStationTemplates';templates.Parent=game.ServerStorage
for id=1,20 do
 local m=MODULES.ShootingStation.Build(templates,id,CFrame.new(),id)
 m.Name=string.format('Style_%02d',id)
 local h=m.HoopModel.Value
 assert((h.Rim.Position-Vector3.new(0,10,-18.85)).Magnitude<.00001)
 assert((m.StandingPad.Position-Vector3.new(0,.58,16.2)).Magnitude<.00001)
 MODULES.ShootingStation.SetState(m,'empty')
end
''')
if not args.decor_preview:print('PASS: all 20 styles build; live reskin preserves Rim/Net identities and target positions')
if args.decor_preview:
    lua.execute('''
    local p=workspace.PlayerPlots.Plot_1
    local targets,models,pads={},{},{}
    for i=1,10 do
      targets[i]=p.Slots['Slot_'..i].Hoop.Value.Rim
      models[i]=p.Stations['Station_'..i]
      pads[i]=p.Slots['Slot_'..i]
    end
    local sign=p.OwnerSign.SurfaceGui.Text
    sign.Text='Garden owner'
    MODULES.PlotBuilder.RefreshDecor(p)
    for i=1,10 do
      assert(targets[i]==p.Slots['Slot_'..i].Hoop.Value.Rim,'Decor replaced a target')
      assert(models[i]==p.Stations['Station_'..i],'Decor rebuilt an authored lane')
      assert(pads[i]==p.Slots['Slot_'..i],'Decor replaced a slot marker')
    end
    assert(p.OwnerSign.SurfaceGui.Text.Text=='Garden owner')
    assert(#p.Shops.BasketballShop.DisplayAnchors:GetChildren()==8)
    local pickets,leaves,trees=0,0,0
    for _,o in ipairs(p.Garden:GetDescendants())do
      if o.Name=='FencePicket' then pickets=pickets+1 end
      if o.Name=='LeafCluster' then leaves=leaves+1;assert(o.Shape==Enum.PartType.Ball) end
      if o.Name=='TreeTrunk' then trees=trees+1 end
    end
    assert(pickets>300 and leaves>80 and trees==4)
    MODULES.ShowcaseService.Init()
    for i=1,8 do
      local ball=p.Shops.BasketballShop.BallShowcase:GetChildren()[i]
      assert((ball.Position-p.Shops.BasketballShop.DisplayAnchors['Display_'..i].Position).Magnitude<.0001)
    end
    p.OwnerSign.SurfaceGui.Text.Text='MY PLOT'
    ''')
    print('PASS: decor refresh preserves all 10 authored lanes/targets; full fence, clustered foliage and 8 shelf anchors')

def children(o):return list(o.GetChildren(o).values())
def props(o):return dict(o['_props'].items())
def tag(v):
    try:return v['__type']
    except (TypeError,KeyError):return None
def vec(v):return [v[k] for k in ('X','Y','Z')]
def color(v):return [v[k] for k in ('R','G','B')]
def cf(v):
    result=vec(v['p'])+[v['r'][i] for i in range(1,10)]
    assert all(math.isfinite(x) for x in result),'Non-finite placement matrix'
    return result
out=ROOT/('assets/exports/HubV1' if args.hub_preview else 'assets/exports/PlotGardenV5' if args.decor_preview else 'assets/exports/PlotV2');out.mkdir(parents=True,exist_ok=True)
plot=g.workspace.PlayerPlots.Plot_1
origin=plot.Ground.CFrame
rows=[]
for o in plot.GetDescendants(plot).values():
    p=props(o)
    if o.IsA(o,'BasePart') and p.get('Transparency',0)<1:
        local=origin.ToObjectSpace(origin,o.CFrame)
        rows.append({'name':o.Name,'class':o.ClassName,'size':vec(o.Size),'cframe':cf(local),
            'color':color(o.Color),'shape':p['Shape']['Name'] if p.get('Shape') else 'Block',
            'material':p['Material']['Name'] if p.get('Material') else 'SmoothPlastic'})
    elif o.ClassName=='TextLabel':
        panel=o.Parent.Parent
        if panel.IsA(panel,'BasePart') and panel.FindFirstChildOfClass(panel,'SurfaceGui') is not None:
            local=origin.ToObjectSpace(origin,panel.CFrame)
            rows.append({'label':p.get('Text',''),'face':panel.FindFirstChildOfClass(panel,'SurfaceGui').Face['Name'],
                         'size':vec(panel.Size),'cframe':cf(local),'color':color(p.get('TextColor3',g.Color3.new(1,1,1)))})
(out/'plot_geometry.json').write_text(json.dumps(rows),encoding='utf-8')

def geometry(model,reference=None):
    result=[]
    for o in model.GetDescendants(model).values():
        p=props(o)
        if o.IsA(o,'BasePart') and p.get('Transparency',0)<1:
            matrix=reference.ToObjectSpace(reference,o.CFrame) if reference else o.CFrame
            result.append({'name':o.Name,'class':o.ClassName,'size':vec(o.Size),'cframe':cf(matrix),
                'color':color(o.Color),'shape':p['Shape']['Name'] if p.get('Shape') else 'Block',
                'material':p['Material']['Name'] if p.get('Material') else 'SmoothPlastic',
                'transparency':p.get('Transparency',0),'mesh':p.get('MeshContent'),'texture':p.get('TextureContent')})
        elif o.ClassName=='TextLabel' and o.Parent.ClassName=='SurfaceGui' and o.Parent.Parent.IsA(o.Parent.Parent,'BasePart'):
            panel=o.Parent.Parent
            result.append({'label':p.get('Text',''),'face':o.Parent.Face['Name'],'size':vec(panel.Size),
                'cframe':cf(reference.ToObjectSpace(reference,panel.CFrame) if reference else panel.CFrame),'color':color(p.get('TextColor3',g.Color3.new(1,1,1))),'font':p['Font']['Name'] if p.get('Font') else ''})
    return result
if args.hub_preview:
    (out/'hub_geometry.json').write_text(json.dumps(geometry(g.workspace.SocialHub)),encoding='utf-8')
style_out=ROOT/'assets/exports/StationModels_20';style_out.mkdir(parents=True,exist_ok=True)
style_rows=[]
for model in children(g.game.ServerStorage.ShootingStationTemplates) if not args.decor_preview else []:
    style_rows.append({'id':model.GetAttribute(model,'StyleId'),'name':model.GetAttribute(model,'StyleName'),'geometry':geometry(model)})
if not args.decor_preview and not args.hub_preview:(style_out/'station_geometry.json').write_text(json.dumps(style_rows),encoding='utf-8')
if args.decor_preview:
    for name in ('CoachShop','BasketballShop'):
        shop=plot.Shops[name]
        reference=lua.eval('function(cf)return cf*CFrame.new(0,-.35,0)end')(shop.Floor.CFrame)
        (out/(name+'_geometry.json')).write_text(json.dumps(geometry(shop,reference)),encoding='utf-8')

# XML save uses standard Roblox property types. Unneeded transient beam sequence
# values are omitted; full game sources rebuild ball displays when Play starts.
root=ET.Element('roblox',{'version':'4'})
ET.SubElement(root,'External').text='null';ET.SubElement(root,'External').text='nil'
all_objects=[]
def gather(o):
    all_objects.append(o)
    for c in children(o):gather(c)
for service in children(g.game):gather(service)
# Lua wrappers can be recreated, so key referents by their stable Lua tostring.
key=lua.eval('function(o)return tostring(o)end')
refs={key(o):f'RBX{i}' for i,o in enumerate(all_objects)}
enums={'NormalId':{'Right':0,'Top':1,'Back':2,'Left':3,'Bottom':4,'Front':5},
 'PartType':{'Ball':0,'Block':1,'Cylinder':2},'SurfaceType':{'Smooth':0,'Studs':3},
 'SurfaceGuiSizingMode':{'FixedSize':0,'PixelsPerStud':1},
 'Material':{'Plastic':256,'SmoothPlastic':272,'Neon':288,'Wood':512,'WoodPlanks':528,'Marble':784,'Slate':800,'Concrete':816,'Brick':848,'Grass':1280,'Metal':1088,'DiamondPlate':1056,'Asphalt':1376,'Sandstone':912,'Ice':1536,'Glass':1568,'Ground':1360},
 'Font':{'FredokaOne':26,'SourceSansBold':4}}
attributes=[]
def write_property(parent,name,value):
    if name in ('Parent','ClassName') or value is None:return
    if isinstance(value,bool): ET.SubElement(parent,'bool',name=name).text=str(value).lower();return
    if isinstance(value,(int,float)): ET.SubElement(parent,'float',name=name).text=str(value);return
    if isinstance(value,str):
        if name in ('MeshContent','TextureContent'):ET.SubElement(ET.SubElement(parent,'Content',name=name),'uri').text=value
        else:ET.SubElement(parent,'string',name=name).text=value
        return
    t=tag(value)
    if t=='Vector3':
        if name=='Size':name='size'
        e=ET.SubElement(parent,'Vector3',name=name)
        for k in ('X','Y','Z'):ET.SubElement(e,k).text=str(value[k])
    elif t=='CFrame':
        e=ET.SubElement(parent,'CoordinateFrame',name=name)
        for k,v in zip(('X','Y','Z','R00','R01','R02','R10','R11','R12','R20','R21','R22'),cf(value)):ET.SubElement(e,k).text=str(v)
    elif t=='Color3':
        if name=='Color':
            packed=0xff000000+sum(round(value[k]*255)<<shift for k,shift in [('R',16),('G',8),('B',0)])
            ET.SubElement(parent,'Color3uint8',name='Color3uint8').text=str(packed)
            return
        e=ET.SubElement(parent,'Color3',name=name)
        for k in ('R','G','B'):ET.SubElement(e,k).text=str(value[k])
    elif t=='Enum':
        if name=='Shape':name='shape'
        group,n=value['group'],value['Name']
        if n in enums.get(group,{}):ET.SubElement(parent,'token',name=name).text=str(enums[group][n])
    elif t=='UDim2':
        e=ET.SubElement(parent,'UDim2',name=name)
        for k,n in zip(('XS','XO','YS','YO'),('a','b','c','d')):ET.SubElement(e,k).text=str(value[n])
    elif t=='Vector2':
        e=ET.SubElement(parent,'Vector2',name=name)
        for k in ('X','Y'):ET.SubElement(e,k).text=str(value[k])
    elif value['_props'] is not None:
        ET.SubElement(parent,'Ref',name=name).text=refs.get(key(value),'null')

def save(o,parent,path):
    e=ET.SubElement(parent,'Item',{'class':o.ClassName,'referent':refs[key(o)]})
    pr=ET.SubElement(e,'Properties')
    for k,v in props(o).items():write_property(pr,k,v)
    attrs=dict(o['_attrs'].items())
    if attrs:
        def string(s):
            b=s.encode('utf-8');return struct.pack('<I',len(b))+b
        encoded=struct.pack('<I',len(attrs))
        for k,v in attrs.items():
            encoded+=string(k)
            if isinstance(v,bool):encoded+=b'\x03'+bytes([v])
            elif isinstance(v,(int,float)):encoded+=b'\x06'+struct.pack('<d',v)
            elif isinstance(v,str):encoded+=b'\x02'+string(v)
            elif tag(v)=='Color3':encoded+=b'\x0f'+struct.pack('<fff',*color(v))
            else:raise TypeError('Unsupported attribute '+k)
        ET.SubElement(pr,'BinaryString',name='AttributesSerialize').text=base64.b64encode(encoded).decode()
    for c in children(o):save(c,e,path+[c.Name])
    return e
services={}
for service in children(g.game):services[service.Name]=save(service,root,[service.Name])

# Add the same script tree installed by InstallScripts.lua.
def find_or_create(parent,name,cls='Folder'):
    if name in ('StarterPlayerScripts','StarterCharacterScripts'):cls=name
    for item in parent.findall('Item'):
        if item.findtext("Properties/string[@name='Name']")==name:return item
    e=ET.SubElement(parent,'Item',{'class':cls,'referent':f'SCRIPT{len(root.findall(".//Item"))}'})
    ET.SubElement(ET.SubElement(e,'Properties'),'string',name='Name').text=name
    return e
for file in (ROOT/'src').rglob('*.lua'):
    rel=file.relative_to(ROOT/'src');parts=list(rel.parts);parent=services[parts.pop(0)]
    for foldername in parts[:-1]:parent=find_or_create(parent,foldername)
    filename=parts[-1]
    suffix,cls=next((s,c) for s,c in [('.server.lua','Script'),('.client.lua','LocalScript'),('.lua','ModuleScript')] if filename.endswith(s))
    obj=find_or_create(parent,filename[:-len(suffix)],cls)
    obj.set('class',cls)
    pr=obj.find('Properties')
    ET.SubElement(pr,'ProtectedString',name='Source').text=file.read_text(encoding='utf-8')

place=ROOT/('place/HustleForABetterLife_HubV1.rbxlx' if args.hub_preview else 'place/HustleForABetterLife_PlotGardenV5.rbxlx' if args.decor_preview else 'place/HustleForABetterLife_PlotV3.rbxlx')
ET.ElementTree(root).write(place,encoding='utf-8',xml_declaration=True)
ET.parse(place)
assert len(rows)>500
print('Baked offline preview:',place,'parts/labels in Plot_1:',len(rows))
# Standalone model library: insert into any place, no uploads or mesh IDs needed.
if args.hub_preview:
    model_root=ET.Element('roblox',{'version':'4'})
    save(g.workspace.SocialHub,model_root,['SocialHub'])
    ET.ElementTree(model_root).write(out/'SocialHub.rbxmx',encoding='utf-8',xml_declaration=True)
elif not args.decor_preview:
    model_root=ET.Element('roblox',{'version':'4'})
    library=g.game.ServerStorage.ShootingStationTemplates
    save(library,model_root,['ShootingStationTemplates'])
    ET.ElementTree(model_root).write(style_out/'ShootingStations_20.rbxmx',encoding='utf-8',xml_declaration=True)
    for model in children(library):
        single=ET.Element('roblox',{'version':'4'})
        save(model,single,[model.Name])
        ET.ElementTree(single).write(style_out/(model.Name+'.rbxmx'),encoding='utf-8',xml_declaration=True)
    print('Exported 20 native Roblox models and combined library')
else:
    for name in ('CoachShop','BasketballShop'):
        single=ET.Element('roblox',{'version':'4'})
        save(plot.Shops[name],single,[name])
        ET.ElementTree(single).write(out/(name+'.rbxmx'),encoding='utf-8',xml_declaration=True)
(out/'Validation.txt').write_text('Passed offline Lua construction tests using the real MapBuilder/PlotBuilder/ShowcaseService code: 8 plots, 80 distinct hoop targets, 16 service counters, 64 ball displays; outward trajectories; state transitions; idempotent rebuild.\nRoblox Studio runtime/rendering not tested: sign-in unavailable. XML re-parsed successfully.\n',encoding='utf-8')
