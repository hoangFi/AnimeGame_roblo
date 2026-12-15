"""Verify the actual new park-court geometry and its accessible layout."""
import sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools/.runtime'))
from lupa.lua54 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True);lua.execute((ROOT/'tools/plot_test_runtime.lua').read_text())
g=lua.globals();g.loadModule('HubCourt',(ROOT/'src/ReplicatedStorage/Shared/HubCourt.lua').read_text())
lua.execute('''
local hub=Instance.new('Folder');hub.Name='SocialHub';hub.Parent=workspace
local court=MODULES.HubCourt.Build(hub)
assert(court.Floor.Material==Enum.Material.Asphalt)
assert(court.Floor.Size.Y<.1 and court.Floor.Position.Y<.7)
local hoops,panels,lights,glass,net=0,0,0,0,0
for _,o in ipairs(court:GetDescendants())do
 if o.Name=='Hoop'then
  hoops=hoops+1;assert(o.Rim.Transparency==1 and not o.Rim.CanCollide)
  assert(math.abs(o.Rim.Position.Z-30)>60,'Rim encroaches too far into court')
 end
 if o.Name=='BackstopPanel'then panels=panels+1 end
 if o.Name=='CourtLighting'then lights=lights+1 end
 if o.Name=='AcrylicBackboard'then glass=glass+1;assert(o.Transparency==.42 and o.Size.Z==.13)end
 if o.Name=='NetCord'then net=net+1;assert(not o.CanCollide)end
 if o:IsA('BasePart')then assert(o.Anchored and not o.CanTouch)end
end
assert(hoops==2 and panels==4 and lights==4 and glass==2 and net>80)
local bleachers=0
for _,m in ipairs(hub:GetChildren())do if m.Name=='Bleachers'then
 bleachers=bleachers+1
 for _,p in ipairs(m:GetChildren())do
  assert(p.Name~='TierBase','Solid old bleacher blocks remain')
  if p.Name=='SeatSlat'then assert(p.Size.Y<.2)end
  assert(math.abs(p.Position.X)>49 and math.abs(p.Position.X)<61)
  assert(p.Position.Z<19 or p.Position.Z>41,'Central spectator entrance blocked')
 end
end end
assert(bleachers==4)
''')
print('PASS: thin asphalt surface, 2 glass backboards, 4 fence panels, 4 floodlights, nets without collision, 4 open-frame seating sections, clear spectator entrances')
