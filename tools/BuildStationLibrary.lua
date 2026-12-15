-- Edit mode. Creates all 20 authored models in ServerStorage for reuse.
assert(not game:GetService("RunService"):IsRunning(),"Stop Play before building the asset library")
local Factory = require(game.ReplicatedStorage.Shared.ShootingStation)
local folder = game.ServerStorage:FindFirstChild("ShootingStationTemplates")
if not folder then
	folder=Instance.new("Model");folder.Name="ShootingStationTemplates";folder.Parent=game.ServerStorage
end
for i=1,20 do
	local name=string.format("Style_%02d",i)
	if not folder:FindFirstChild(name) then
		local m=Factory.Build(folder,i,CFrame.new(),i)
		m.Name=name
		Factory.SetState(m,"empty")
	end
end
print("[StationLibrary] 20 native Roblox designs available in ServerStorage/ShootingStationTemplates")
