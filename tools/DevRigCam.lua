-- P0: doi goc camera cho DevRigCompare. Chay lap lai de doi qua lai: 1 = can canh, 2 = khoang cach gameplay (~30 stud).
local f = workspace:FindFirstChild("DevRigCompare")
if not f then
	warn("[RigCam] run DevRigCompare.lua first")
	return
end
local plot = workspace.PlayerPlots.Plot_1
local rim = plot.Hoop.Rim
local sum, n = Vector3.zero, 0
for _, m in ipairs(f:GetChildren()) do
	sum = sum + m:GetPivot().Position
	n = n + 1
end
local c = sum / n
c = Vector3.new(c.X, c.Y - 2.5, c.Z)
local toRim = (Vector3.new(rim.Position.X, c.Y, rim.Position.Z) - c).Unit
local right = toRim:Cross(Vector3.yAxis).Unit
local mode = (f:GetAttribute("CamMode") or 0) % 2 + 1
f:SetAttribute("CamMode", mode)
local cam = workspace.CurrentCamera
cam.FieldOfView = 70
local eye
if mode == 1 then
	eye = c + toRim * 13 + right * 3 + Vector3.new(0, 4.5, 0)
else
	eye = c + toRim * 24 + right * 12 + Vector3.new(0, 15, 0)
end
cam.CFrame = CFrame.lookAt(eye, c + Vector3.new(0, 2.6, 0))
print("[RigCam] mode " .. mode)
