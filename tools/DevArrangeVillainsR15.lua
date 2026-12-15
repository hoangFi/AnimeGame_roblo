-- Xep hang 5 phan dien Dragon Ball (lane 01) ban R15 sau khi Import 3D (BO TICK Upload to Roblox):
--   assets/exports/Anime_R15/<Key>/<Key>_R15_Posed.fbx   (Saibo, AlienSoldier, Ginyo, Sello, MajinBo)
-- Chay trong Command Bar, chay lai bao nhieu lan cung duoc:
--   * dat ten hien thi, scale theo chieu cao than (5.1 = chuan), anchor, dat chan cham san, xep 1 hang rieng (z = -38), camera nhin tu -Z nen +X nam ben trai -> dao thu tu cho giong lineup Blender
--   * ban cu cung ten (import lai) bi xoa
-- LUU Y: Sello dung model Cell cua owner (license chua ro) -> hoi owner truoc khi upload/publish.
local ORDER = { "Saibo", "AlienSoldier", "Ginyo", "Sello", "MajinBo" }
local DISPLAY = { AlienSoldier = "Alien Soldier", MajinBo = "Majin Bo" }
local HEIGHT = {} -- mac dinh 5.1 (giong preview Blender)
local NECK_TO_WAIST = 1.55
local ROW_Z, FLOOR_TOP = -38, 0.5

local isVillain = {}
for _, k in ipairs(ORDER) do isVillain[k] = true end

local function keyOf(m)
	for _, d in ipairs(m:GetDescendants()) do
		local k = d:IsA("BasePart") and d.Name:match("^(%w+)_Body$")
		if k and isVillain[k] then return k, d end
	end
end

local function bone(m, name)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Bone") and d.Name == name then return d end
	end
end

local function minY(m)
	local y = math.huge
	for _, part in ipairs(m:GetDescendants()) do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local cf, h = part.CFrame, part.Size / 2
			for _, sx in ipairs({ -1, 1 }) do
				for _, sy in ipairs({ -1, 1 }) do
					for _, sz in ipairs({ -1, 1 }) do
						y = math.min(y, (cf * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y)
					end
				end
			end
		end
	end
	return y
end

for _, c in ipairs(workspace:GetChildren()) do
	if c:IsA("Model") and c ~= workspace.CurrentCamera then
		local k = keyOf(c)
		if k and bone(c, "UpperTorso") then
			local name = DISPLAY[k] or k
			if c.Name ~= name then
				for _, old in ipairs(workspace:GetChildren()) do
					if old ~= c and old:IsA("Model") and old.Name == name then old:Destroy() end
				end
				c.Name = name
				local unit = (bone(c, "Head").WorldPosition - bone(c, "UpperTorso").WorldPosition).Magnitude / NECK_TO_WAIST
				c:ScaleTo(c:GetScale() * ((HEIGHT[k] or 5.1) / 5.1) / unit)
			end
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true end
			end
			print("[ArrangeVillains]", name)
		end
	end
end

for i, k in ipairs(ORDER) do
	local m = workspace:FindFirstChild(DISPLAY[k] or k)
	if m then
		local _, body = keyOf(m)
		local p = body.Position
		local target = Vector3.new((3 - i) * 4.6, p.Y + (FLOOR_TOP - minY(m)), ROW_Z)
		m:PivotTo(m:GetPivot() + (target - p))
	end
end

local floor = workspace:FindFirstChild("VillainReviewFloor") or Instance.new("Part")
floor.Name, floor.Anchored, floor.Size = "VillainReviewFloor", true, Vector3.new(30, 1, 12)
floor.Position, floor.Color = Vector3.new(0, 0, ROW_Z), Color3.fromRGB(110, 100, 120)
floor.Parent = workspace
local cam = workspace.CurrentCamera
local CAM = CFrame.lookAt(Vector3.new(-2, 4.6, ROW_Z - 13), Vector3.new(0, 3, ROW_Z))
cam.CFrame = CAM
cam.Focus = CFrame.new(0, 3.2, ROW_Z)
task.defer(function() cam.CFrame = CAM end)
