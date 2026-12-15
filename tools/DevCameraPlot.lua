-- Dùng khi đang Play (tab Client): khoá camera nhìn vào plot của bạn để xem NPC ném bóng.
-- Chạy lại lần nữa để trả camera về nhân vật.
local cam = workspace.CurrentCamera
if cam.CameraType == Enum.CameraType.Scriptable then
	cam.CameraType = Enum.CameraType.Custom
	print("[DevCam] camera -> character")
	return
end
local me = game:GetService("Players").LocalPlayer
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if me and p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
plot = plot or workspace.PlayerPlots:FindFirstChild("Plot_1")
local rim = plot.Hoop.Rim.Position
local ground = plot.Ground.CFrame
-- đứng chéo phía trước sân, nhìn về rổ và vòng slot
local eye = (ground * CFrame.new(42, 34, -48)).Position
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 60
cam.CFrame = CFrame.lookAt(eye, (ground * CFrame.new(0, 2, 6)).Position:Lerp(rim, 0.3))
print("[DevCam] camera -> " .. plot.Name)
