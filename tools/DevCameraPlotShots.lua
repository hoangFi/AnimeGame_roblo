-- Dung khi dang Play (tab Client): chup plot cua ban theo 3 goc de danh gia thiet ke.
-- Chay lap: 1 = goc nguoi choi dung o cong nhin vao, 2 = 3/4 tren cao, 3 = toan canh tu tren, 4 = tra camera.
local cam = workspace.CurrentCamera
local me = game:GetService("Players").LocalPlayer
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
plot = plot or workspace.PlayerPlots.Plot_1
local cf, size = plot:GetBoundingBox()
local rim = plot.Hoop.Rim.Position
local c = cf.Position
local toRim = Vector3.new(rim.X - c.X, 0, rim.Z - c.Z).Unit
local side = toRim:Cross(Vector3.yAxis)
local mode = (cam:GetAttribute("PlotShot") or 0) % 4 + 1
cam:SetAttribute("PlotShot", mode)
if mode == 4 then
	cam.CameraType = Enum.CameraType.Custom
	print("[PlotShot] restored")
	return
end
cam.CameraType = Enum.CameraType.Scriptable
local ground = c.Y - size.Y / 2
local eye, at
if mode == 1 then
	eye = c - toRim * (size.Z * 0.55) + Vector3.new(0, 0, 0) + Vector3.new(0, ground - c.Y + 9, 0)
	at = Vector3.new(rim.X, ground + 4, rim.Z)
	cam.FieldOfView = 70
elseif mode == 2 then
	eye = c - toRim * size.Z * 0.45 + side * size.X * 0.55 + Vector3.new(0, ground - c.Y + 45, 0)
	at = Vector3.new(c.X, ground + 2, c.Z)
	cam.FieldOfView = 60
else
	eye = Vector3.new(c.X, ground + 150, c.Z) - toRim * 40
	at = Vector3.new(c.X, ground, c.Z)
	cam.FieldOfView = 55
end
cam.CFrame = CFrame.lookAt(eye, at)
print("[PlotShot] mode " .. mode)
