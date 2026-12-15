-- Dung khi dang Play (tab Client): camera nhin ca hang NPC (NPC_* + Bench_*) tren Plot_1 tu phia ro.
-- Chay lap: 1 = can (toan than), 2 = khoang cach gameplay, 3 = tra camera.
local cam = workspace.CurrentCamera
local plot = workspace.PlayerPlots.Plot_1
local rim = plot.Hoop.Rim
local sum, n, list = Vector3.zero, 0, {}
for _, m in ipairs(plot.NPCs:GetChildren()) do
	local b = m:GetAttribute("BaseCF")
	local p = b and b.Position or (m:IsA("Model") and m:GetPivot().Position - Vector3.new(0, 3, 0))
	if p then
		sum = sum + p
		n = n + 1
		list[#list + 1] = p
	end
end
if n == 0 then
	warn("[CamLineup] no NPCs")
	return
end
local c = sum / n
local spread = 0
for _, p in ipairs(list) do
	spread = math.max(spread, (p - c).Magnitude)
end
local toRim = (Vector3.new(rim.Position.X, c.Y, rim.Position.Z) - c).Unit
local mode = (cam:GetAttribute("LineupMode") or 0) % 3 + 1
cam:SetAttribute("LineupMode", mode)
if mode == 3 then
	cam.CameraType = Enum.CameraType.Custom
	print("[CamLineup] restored")
	return
end
cam.CameraType = Enum.CameraType.Scriptable
local dist = mode == 1 and math.max(9, spread * 1.6 + 6) or 30
local height = mode == 1 and 3.4 or 14
cam.FieldOfView = mode == 1 and 50 or 70
cam.CFrame = CFrame.lookAt(c + toRim * dist + Vector3.new(0, height, 0), c + Vector3.new(0, 2.6, 0))
print("[CamLineup] mode " .. mode .. " npcs " .. n)
