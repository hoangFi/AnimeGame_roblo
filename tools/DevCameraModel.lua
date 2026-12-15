-- Dung khi dang Play (tab Client): moi lan chay can canh 1 model trong Plot_1.NPCs (NPC_*, Bench_*), lan luot.
-- Goc: chinh dien -> 3/4 phai -> sau lung, roi sang model ke tiep. Lan cuoi tra camera.
local cam = workspace.CurrentCamera
local list = {}
for _, m in ipairs(workspace.PlayerPlots.Plot_1.NPCs:GetChildren()) do
	if m:IsA("Model") then
		list[#list + 1] = m
	end
end
table.sort(list, function(a, b)
	return a.Name < b.Name
end)
local VIEWS = { CFrame.new(0, 0.6, -8.5), CFrame.new(5.5, 1.2, -6.5), CFrame.new(-1, 1, 8.5) }
local step = (cam:GetAttribute("ModelStep") or 0) + 1
if step > #list * #VIEWS then
	cam:SetAttribute("ModelStep", 0)
	cam.CameraType = Enum.CameraType.Custom
	print("[CamModel] restored")
	return
end
cam:SetAttribute("ModelStep", step)
local m = list[math.floor((step - 1) / #VIEWS) + 1]
local view = VIEWS[(step - 1) % #VIEWS + 1]
local base = m:GetAttribute("BaseCF") or (m:GetPivot() * CFrame.new(0, -3, 0))
local center = base * CFrame.new(0, 2.7, 0)
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 40
cam.CFrame = CFrame.lookAt((center * view).Position, center.Position)
print(("[CamModel] %s view %d"):format(m.Name, (step - 1) % #VIEWS + 1))
