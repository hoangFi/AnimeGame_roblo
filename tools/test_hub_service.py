"""Run actual HubService sorting and refresh logic against offline Instance data."""
import sys
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1];sys.path.insert(0,str(ROOT/'tools/.runtime'))
from lupa.lua54 import LuaRuntime
lua=LuaRuntime(unpack_returned_tuples=True);lua.execute((ROOT/'tools/plot_test_runtime.lua').read_text())
g=lua.globals()
lua.execute("local p=Instance.new('Players');p.Name='Players';p.Parent=game;p.GetPlayers=function(self)return self:GetChildren()end")
lua.execute("local m=Instance.new('ModuleScript');m.Name='HubCourt';m.Parent=game.ReplicatedStorage.Shared")
g.loadModule('HubCourt',(ROOT/'src/ReplicatedStorage/Shared/HubCourt.lua').read_text(),g.game.ReplicatedStorage.Shared.HubCourt)
hub=g.loadModule('HubBuilder',(ROOT/'src/ReplicatedStorage/Shared/HubBuilder.lua').read_text())
hub.Rebuild()
service=g.loadModule('HubService',(ROOT/'src/ServerScriptService/Services/HubService.lua').read_text())
lua.execute('''
local function player(id,name,cash,makes)
 local p=Instance.new('Model');p.Name=name;p.UserId=id;p.DisplayName=name;p.Parent=game.Players
 local ls=Instance.new('Folder');ls.Name='leaderstats';ls.Parent=p
 for k,v in pairs({Cash=cash,Makes=makes})do local n=Instance.new('NumberValue');n.Name=k;n.Value=v;n.Parent=ls end
 return p
end
MODULES.HubService.Update()
assert(workspace.SocialHub.CashLeaderboard.Rows.Row_1.SurfaceGui.Text.Text=='01   --')
local a=player(5,'Ada',1250,18);local b=player(2,'Bo',1250,4)
MODULES.HubService.Update()
assert(workspace.SocialHub.CashLeaderboard.Rows.Row_1.SurfaceGui.Text.Text=='01  Bo   1.2K')
assert(workspace.SocialHub.MakesLeaderboard.Rows.Row_1.SurfaceGui.Text.Text=='01  Ada   18')
a.leaderstats.Cash.Value=2500000
MODULES.HubService.Update()
assert(workspace.SocialHub.CashLeaderboard.Rows.Row_1.SurfaceGui.Text.Text=='01  Ada   2.5M')
a:Destroy();MODULES.HubService.Update()
assert(workspace.SocialHub.CashLeaderboard.Rows.Row_2.SurfaceGui.Text.Text=='02   --')
MODULES.HubBuilder.Rebuild();MODULES.HubService.Update()
assert(workspace.SocialHub.CashLeaderboard.Rows.Row_1.SurfaceGui.Text.Text=='01  Bo   1.2K')
-- A user can Insert from File into Workspace. Hide templates in ServerStorage
-- and switch an existing placeholder hub to cloned trees on the next Ensure.
local lib=Instance.new('Model');lib.Name='HubTreeLibrary';lib.Parent=workspace
for _,name in ipairs({'TreeGrand','TreeGrandWide','TreeGrandLean','TreeGrandTall','TreeGrandTwin','TreeGrandAutumn'})do
 local m=Instance.new('Model');m.Name=name;m.Parent=lib
 for _,suffix in ipairs({'Trunk','Leaves'})do
  local p=Instance.new('MeshPart');p.Name=name..suffix;p.Size=Vector3.new(2,4,2);p.CFrame=CFrame.new(0,2,0);p.Parent=m
 end
end
MODULES.HubBuilder.Ensure()
assert(lib.Parent==game.ServerStorage,'Imported templates stayed visible in Workspace')
assert(workspace.SocialHub:GetAttribute('UsesCatmaxxingTrees'))
local count=0
for _,o in ipairs(workspace.SocialHub.Gardens:GetChildren())do if o.Name=='CatmaxxingTree'then
 count=count+1;assert(#o:GetChildren()==2)
end end
assert(count==14,'Trees were not cloned from imported library')
assert(lib.TreeGrand.TreeGrandTrunk.Size.Y==4,'Source template was resized')
''')
print('PASS: empty boards, deterministic tie order, independent Cash/Makes ranking, live updates, departures, hub rebuild, late tree-library import, 14 tree clones, unchanged templates')
