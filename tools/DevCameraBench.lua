-- Dung khi dang Play (tab Client): camera benchmark cho NPC_1 trong plot cua ban.
-- Moi lan chay doi goc: 1 = chinh dien toan than, 2 = 3/4 tam trung, 3 = khoang cach gameplay (~30 stud), 4 = tra camera.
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
	warn("[DevBench] NPC_1 not found")
	return
end
local mode = (cam:GetAttribute("BenchMode") or 0) % 4 + 1
cam:SetAttribute("BenchMode", mode)
if mode == 4 then
	cam.CameraType = Enum.CameraType.Custom
	print("[DevBench] camera restored")
	return
end
cam.CameraType = Enum.CameraType.Scriptable
local eye, at, fov
if mode == 1 then
	eye, at, fov = base * CFrame.new(0, 3, -10), base * CFrame.new(0, 2.6, 0), 45
elseif mode == 2 then
	eye, at, fov = base * CFrame.new(5, 5, -9), base * CFrame.new(0, 2.4, 0), 50
else
	eye, at, fov = base * CFrame.new(14, 16, -26), base * CFrame.new(0, 2, 0), 70
end
cam.FieldOfView = fov
cam.CFrame = CFrame.lookAt(eye.Position, at.Position)
print("[DevBench] view " .. mode)
