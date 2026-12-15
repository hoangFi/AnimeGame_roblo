-- Edit mode: run InstallScripts.lua first, then this script. Preserves existing lanes.
assert(not game:GetService('RunService'):IsRunning(),'Stop Play before refreshing plot decor')
local Builder=require(game.ReplicatedStorage.Shared.PlotBuilder)
for _,plot in ipairs(workspace.PlayerPlots:GetChildren())do
	if plot:GetAttribute('PlotId') then Builder.RefreshDecor(plot) end
end
require(game.ServerScriptService.Services.ShowcaseService).Init()
local p=workspace.PlayerPlots.Plot_1
workspace.CurrentCamera.CFrame=CFrame.lookAt((p.Ground.CFrame*CFrame.new(-105,105,-155)).Position,(p.Ground.CFrame*CFrame.new(0,3,0)).Position)
print('[PlotDecor] Gardens, fences and kiosks refreshed; shooting stations preserved')
