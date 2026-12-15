-- Edit mode: run InstallScripts.lua first, then this file. Save a separate place.
assert(not game:GetService("RunService"):IsRunning(), "Stop Play before rebuilding plots")
local Builder = require(game.ReplicatedStorage.Shared.PlotBuilder)
Builder.EnsureAll()
require(game.ServerScriptService.Services.ShowcaseService).Init()
local plot = workspace.PlayerPlots:FindFirstChild("Plot_1")
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 55
local cf = plot.Ground.CFrame
cam.CFrame = CFrame.lookAt((cf * CFrame.new(110, 140, -150)).Position, (cf * CFrame.new(0, 2, -4)).Position)
game:GetService("Selection"):Set({plot})
print("[PlotV2] 8 plots rebuilt: 10 lanes, Coach, Ball Upgrade; hub shops removed")
