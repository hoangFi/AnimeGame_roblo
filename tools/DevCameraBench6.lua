-- Dung khi dang Play (tab Client) sau DevBenchLineup: moi lan chay can canh 3/4 truoc 1 nhan vat Bench_* (lan luot), roi tra camera.
local cam = workspace.CurrentCamera
local list = {}
for _, m in ipairs(workspace.PlayerPlots.Plot_1.NPCs:GetChildren()) do
	if m.Name:match("^Bench_%d") then
		list[#list + 1] = m
	end
end
table.sort(list, function(a, b)
	return a.Name < b.Name
end)
local i = (cam:GetAttribute("Bench6") or 0) + 1
if i > #list then
	cam:SetAttribute("Bench6", 0)
	cam.CameraType = Enum.CameraType.Custom
	print("[Bench6] restored")
	return
end
cam:SetAttribute("Bench6", i)
local m = list[i]
local base = m:GetAttribute("BaseCF")
local center = base * CFrame.new(0, 2.6, 0)
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 40
cam.CFrame = CFrame.lookAt((center * CFrame.new(3.2, 0.9, -8.5)).Position, (center * CFrame.new(0, 0.3, 0)).Position)
print("[Bench6] " .. m.Name)
