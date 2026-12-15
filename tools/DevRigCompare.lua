-- P0: so sanh rig cu (BallerRig, Part) voi rig R15 blocky chuan cua Roblox, dat tren plot that.
-- Chay o che do Edit (khong Play): Window > Script > Run Script. Chay lan 2 de xoa. KHONG Ctrl+S khi con DevRigCompare.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local BallerRig = require(RS.Shared.BallerRig)
local BallerLook = require(RS.Shared.BallerLook)
local Catalog = require(RS.Shared.Config.Catalog)
local Rarities = require(RS.Shared.Config.Rarities)

local old = workspace:FindFirstChild("DevRigCompare")
if old then
	old:Destroy()
	print("[RigCompare] removed")
	return
end

local plot = workspace.PlayerPlots:FindFirstChild("Plot_1")
local slots = plot.Slots
local rim = plot:FindFirstChild("Hoop") and plot.Hoop:FindFirstChild("Rim")
local folder = Instance.new("Folder")
folder.Name = "DevRigCompare"
folder.Parent = workspace

local function hex(h)
	return Color3.fromHex(h)
end
local function find(id)
	for _, r in ipairs(Catalog.List) do
		if r.id == id then
			return r
		end
	end
end

local function standCF(pad)
	local feet = pad.Position + Vector3.new(0, 0.08, 0) -- giong NPCService
	local look = rim and Vector3.new(rim.Position.X, feet.Y, rim.Position.Z) or feet + Vector3.new(0, 0, -1)
	return CFrame.lookAt(feet, look), feet
end

local function r15(record, cf)
	local v = record.v
	local d = Instance.new("HumanoidDescription")
	local skin = hex(v.k)
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
	d.TorsoColor = hex(v.j)
	d.LeftLegColor, d.RightLegColor = hex(v.s), hex(v.s)
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	end)
	if not ok then
		ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(d, Enum.HumanoidRigType.R15)
		end)
	end
	if not ok then
		warn("[RigCompare] R15 create failed: " .. tostring(m))
		return nil
	end
	m.Name = "R15_" .. record.name
	local hrp = m:FindFirstChild("HumanoidRootPart")
	hrp.Anchored = true
	m.Parent = folder
	local hip = m.Humanoid.HipHeight + hrp.Size.Y / 2
	m:PivotTo(cf * CFrame.new(0, hip, 0))
	m.Humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local n = 0
	for _, x in ipairs(m:GetDescendants()) do
		if x:IsA("BasePart") then
			n = n + 1
		end
	end
	print(("[RigCompare] R15 %s parts=%d height=%.2f"):format(record.name, n, m:GetExtentsSize().Y))
	return m
end

local function legacy(record, cf)
	local m = BallerRig.Build(BallerLook.Spec(record), Rarities.Data[record.rarity].Color, { odds = "", income = "" })
	m.Name = "OLD_" .. record.name
	m.Parent = folder
	BallerRig.Place(m, cf)
	local n = 0
	for _, x in ipairs(m:GetDescendants()) do
		if x:IsA("BasePart") then
			n = n + 1
		end
	end
	print(("[RigCompare] OLD %s parts=%d height=%.2f"):format(record.name, n, m:GetExtentsSize().Y))
	return m
end

-- slot 2..5: OLD Rookie, R15 Rookie, OLD Buck, R15 Buck
local rookie, buck = find("001"), find("037")
local order = { { legacy, rookie }, { r15, rookie }, { legacy, buck }, { r15, buck } }
-- dung thanh 1 hang ngang quanh Slot_2 (cach 4.5 stud), cung huong ve ro
local baseCF, center = standCF(slots:FindFirstChild("Slot_2"))
for i, item in ipairs(order) do
	item[1](item[2], baseCF * CFrame.new((i - (#order + 1) / 2) * 4.5, 0, 0))
end

-- camera kieu gameplay: tu phia sau-tren, cach ~30 stud
local cam = workspace.CurrentCamera
local toRim = rim and (Vector3.new(rim.Position.X, center.Y, rim.Position.Z) - center).Unit or Vector3.new(0, 0, -1)
local eye = center + toRim * 18 + Vector3.new(0, 9, 0)
cam.CFrame = CFrame.lookAt(eye, center + Vector3.new(0, 2.5, 0))
print("[RigCompare] placed on Plot_1 slots 2-5; camera set")
