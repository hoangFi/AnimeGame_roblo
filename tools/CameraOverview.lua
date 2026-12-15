-- Xoay vòng các góc camera xem map. Mỗi lần chạy (Window > Script > Run Script) chuyển sang góc tiếp theo.
local VIEWS = {
	{ name = "Toan canh",       from = Vector3.new(0, 420, -620),   to = Vector3.new(0, 0, -40) },
	{ name = "Plot trai",       from = Vector3.new(-150, 70, -10),  to = Vector3.new(-262, 2, -68) },
	{ name = "Social Hub",      from = Vector3.new(0, 90, -230),    to = Vector3.new(0, 0, 20) },
	{ name = "Tu tren xuong",   from = Vector3.new(0, 900, -1),     to = Vector3.new(0, 0, 0) },
}
local cam = workspace.CurrentCamera
local i = (workspace:GetAttribute("DevCamView") or 0) % #VIEWS + 1
workspace:SetAttribute("DevCamView", i)
local v = VIEWS[i]
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 70
cam.CFrame = CFrame.lookAt(v.from, v.to)
task.delay(0.5, function() cam.CameraType = Enum.CameraType.Custom end)
print(("[Cam] %d/%d %s"):format(i, #VIEWS, v.name))
