-- Tao / cap nhat thu vien MaterialVariant "Stud_<Ten>" trong MaterialService tu Config/StudMaterials (anh da upload).
-- Chay bang Run Script o Edit mode roi Ctrl+S de luu vao place. Chay lai bao nhieu lan cung duoc (cap nhat).
local MS = game:GetService("MaterialService")
local RS = game:GetService("ReplicatedStorage")
local mats = require(RS.Shared.Config.StudMaterials)

pcall(function()
	MS.Use2022Materials = true
end)
local n = 0
for name, m in pairs(mats) do
	local vname = "Stud_" .. name
	local mv = MS:FindFirstChild(vname) or Instance.new("MaterialVariant")
	mv.Name = vname
	mv.BaseMaterial = Enum.Material.Plastic
	mv.ColorMap = "rbxassetid://" .. tostring(m.id)
	mv.StudsPerTile = m.studsPerTile
	pcall(function()
		mv.MaterialPattern = Enum.MaterialPattern.Regular
	end)
	mv.Parent = MS
	n = n + 1
end
print(("[MatLib] %d MaterialVariant Stud_* ready in MaterialService"):format(n))
