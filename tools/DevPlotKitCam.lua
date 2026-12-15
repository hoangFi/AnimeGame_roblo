-- Dat camera xem PlotKitPreview (chay sau tools/DevPlotKitPreview.lua). Chay lai de chuyen goc: 1 -> 2 -> 3 -> 4 -> tra camera.
-- Goc (toa do plot, -Z = phia hub): 1 toan canh 3/4, 2 goc choi, 3 can nha, 4 can ro.
local f = workspace:FindFirstChild("PlotKitPreview")
assert(f, "[PlotKitCam] chua co PlotKitPreview")
local plotCF = f:GetAttribute("PlotCF")
local cam = workspace.CurrentCamera
local VIEWS = {
	{ eye = Vector3.new(0, 95, -150), at = Vector3.new(0, 0, -5), fov = 40 },
	{ eye = Vector3.new(18, 28, -95), at = Vector3.new(0, 6, 10), fov = 45 },
	{ eye = Vector3.new(14, 16, 5), at = Vector3.new(0, 9, 46), fov = 50 },
	{ eye = Vector3.new(6, 13, -14), at = Vector3.new(0, 10, 4), fov = 45 },
}
local k = (f:GetAttribute("CamView") or 0) + 1
if k > #VIEWS then
	f:SetAttribute("CamView", nil)
	cam.CameraType = Enum.CameraType.Custom
	print("[PlotKitCam] camera released")
	return
end
f:SetAttribute("CamView", k)
local v = VIEWS[k]
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = v.fov
cam.CFrame = CFrame.lookAt((plotCF * CFrame.new(v.eye)).Position, (plotCF * CFrame.new(v.at)).Position)
print("[PlotKitCam] view " .. k)
