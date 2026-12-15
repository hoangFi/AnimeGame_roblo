-- Dùng khi đang Play (tab Client): camera cận cảnh NPC ở slot 1 trong plot của bạn (nhìn chính diện).
-- Chạy DevCameraPlot.lua 2 lần để trả camera về nhân vật.
local cam = workspace.CurrentCamera
local me = game:GetService("Players").LocalPlayer
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if me and p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
plot = plot or workspace.PlayerPlots:FindFirstChild("Plot_1")
local npc = plot:FindFirstChild("NPCs") and plot.NPCs:FindFirstChild("NPC_1")
local base = npc and npc:GetAttribute("BaseCF")
if not base then
	warn("[DevCam] NPC_1 not found")
	return
end
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 50
local eye = (base * CFrame.new(2.5, 4.6, -8)).Position
cam.CFrame = CFrame.lookAt(eye, (base * CFrame.new(0, 3.4, 0)).Position)
print("[DevCam] camera -> NPC_1 close-up")
