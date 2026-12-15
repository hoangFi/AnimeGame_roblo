-- Dùng khi đang Play (tab Client): đưa nhân vật tới slot đang chờ mở khoá trong plot của bạn,
-- trả camera về nhân vật. Sau đó giữ E để mở khoá.
local Players = game:GetService("Players")
local me = Players.LocalPlayer
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
if not plot then
	warn("[DevGo] you have no plot")
	return
end
local target
for _, pad in ipairs(plot.Slots:GetChildren()) do
	if pad:FindFirstChild("UnlockPrompt") then
		target = pad
	end
end
if not target then
	warn("[DevGo] no slot left to unlock")
	return
end
local rim = plot.Hoop.Rim.Position
local stand = target.Position + (target.Position - Vector3.new(rim.X, target.Position.Y, rim.Z)).Unit * 5 + Vector3.new(0, 3, 0)
me.Character:PivotTo(CFrame.lookAt(stand, Vector3.new(target.Position.X, stand.Y, target.Position.Z)))
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Custom
local ls = me:FindFirstChild("leaderstats")
print(("[DevGo] -> %s | Cash %s | Shots %s"):format(target.Name, ls and ls.Cash.Value or "?", ls and ls.Shots.Value or "?"))
