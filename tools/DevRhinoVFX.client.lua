-- Put in StarterPlayerScripts as a LocalScript, then Play. Press V to replay.
-- This previews the impact timing, not a finished Rhino skeletal animation.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local VFX = require(RS:WaitForChild("Shared"):WaitForChild("RhinoVFX"))
local busy = false

local function preview()
	if busy then return end
	local character = Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	busy = true
	local floor = root.Position + root.CFrame.LookVector * 10 - Vector3.yAxis * 3
	local rim = floor + Vector3.new(0, 9, 0)
	local ball = Instance.new("Part")
	ball.Name, ball.Shape = "RhinoDemoBall", Enum.PartType.Ball
	ball.Size, ball.Color = Vector3.one * 1.5, Color3.fromRGB(255, 125, 20)
	ball.Anchored, ball.CanCollide, ball.CanTouch, ball.CanQuery = true, false, false, false
	ball.Position = rim + Vector3.new(0, 3, 0)
	ball.Parent = workspace
	Debris:AddItem(ball, 2)
	TweenService:Create(ball, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = rim}):Play()
	task.wait(0.22)
	VFX.Dunk(rim)
	TweenService:Create(ball, TweenInfo.new(0.24), {Position = rim - Vector3.yAxis * 5, Transparency = 1}):Play()
	task.wait(0.48)
	VFX.Land(floor, {Exclude = {character, ball}})
	task.wait(1)
	busy = false
end

UIS.InputBegan:Connect(function(input, processed)
	if not processed and input.KeyCode == Enum.KeyCode.V then task.spawn(preview) end
end)
task.delay(2, preview)
print("[RhinoVFX] Press V for dunk + ground impact preview")
