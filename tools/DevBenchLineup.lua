-- P3+: Dung khi dang Play, tab SERVER. Dat cac Baller benchmark (ban ghi Catalog co `look`) len Plot_1 tu Slot_2,
-- cung huong ve ro, co Idle (client tu chay). Them 1 rig mac template_test de kiem layout Shirt/Pants.
-- Chay lan 2 de xoa. Khong anh huong du lieu nguoi choi.
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local BallerRig = require(RS.Shared.BallerRig)
local BallerLook = require(RS.Shared.BallerLook)
local BallerAssets = require(RS.Shared.Config.BallerAssets)
local Catalog = require(RS.Shared.Config.Catalog)
local Rarities = require(RS.Shared.Config.Rarities)

local plot = workspace.PlayerPlots.Plot_1
local npcs = plot:FindFirstChild("NPCs")
local old = {}
for _, m in ipairs(npcs:GetChildren()) do
	if m:GetAttribute("Bench") then
		old[#old + 1] = m
	end
end
if #old > 0 then
	for _, m in ipairs(old) do
		m:Destroy()
	end
	print("[Bench] removed " .. #old)
	return
end

local rim = plot.Hoop.Rim
local function slotCF(i)
	local pad = plot.Slots:FindFirstChild("Slot_" .. i)
	local feet = pad.Position + Vector3.new(0, 0.08, 0)
	return CFrame.lookAt(feet, Vector3.new(rim.Position.X, feet.Y, rim.Position.Z))
end

local slot = 2
for _, r in ipairs(Catalog.List) do
	if r.look then
		local m = BallerRig.Build(BallerLook.Spec(r), Rarities.Data[r.rarity].Color, { odds = "bench", income = r.id })
		m.Name = "Bench_" .. r.id
		m:SetAttribute("Bench", true)
		m:SetAttribute("CharacterId", r.id)
		BallerRig.Place(m, slotCF(slot))
		m.Parent = npcs
		print(("[Bench] %s %s rig=%s clothed=%s"):format(r.id, r.name, tostring(m:GetAttribute("RigType")), tostring(m:GetAttribute("Clothed"))))
		slot = slot + 1
	end
end

-- rig kiem layout template
local tex = BallerAssets.Resolve("template_test")
if tex then
	local d = Instance.new("HumanoidDescription")
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	end)
	if ok then
		for _, kind in ipairs({ "Shirt", "Pants" }) do
			local c = Instance.new(kind)
			c[kind .. "Template"] = tex
			c.Parent = m
		end
		m.Name = "Bench_TemplateTest"
		m:SetAttribute("Bench", true)
		m.HumanoidRootPart.Anchored = true
		local hum = m:FindFirstChildOfClass("Humanoid")
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		m:PivotTo(slotCF(slot) * CFrame.new(0, hum.HipHeight + m.HumanoidRootPart.Size.Y / 2, 0))
		m.Parent = npcs
		print("[Bench] template test rig at Slot_" .. slot)
	end
end
