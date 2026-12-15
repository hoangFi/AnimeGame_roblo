-- Xep hang 6 nhan vat Dragon Ball ban R15 sau khi Import 3D (bo tick Upload to Roblox):
--   assets/exports/Anime_R15/<Key>/<Key>_R15_Posed.fbx   (dang da nuong san trong FBX -> khong can xoay Bone)
-- Chay trong Command Bar, chay lai bao nhieu lan cung duoc:
--   * ban R6 cu (khong co Bone "UpperTorso") -> chuyen vao ServerStorage/AnimeR6_Backup (khong xoa)
--   * dat ten hien thi, scale theo chieu cao THAN (HEIGHT, giong ban R6), dat chan cham san, xep hang, dat camera
local ORDER = { "Goko", "Kurilo", "Gohen", "Pikolo", "The Prince", "Frezza" }
local DISPLAY = { ThePrince = "The Prince" }
local HEIGHT = { Goko = 5.1, ["The Prince"] = 4.95, Pikolo = 5.7, Gohen = 4.2, Kurilo = 4.1, Frezza = 3.8 }
local NECK_TO_WAIST = 1.55 -- khoang cach xuong UpperTorso -> Head trong Blender (than chuan 5.1)
local FLOOR_TOP = 0.5

local function keyOf(m)
	for _, d in ipairs(m:GetDescendants()) do
		local k = d:IsA("BasePart") and d.Name:match("^(%w+)_Body$")
		if k then return k, d end
	end
end

local function bone(m, name)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Bone") and d.Name == name then return d end
	end
end

local function minY(part)
	local cf, h, y = part.CFrame, part.Size / 2, math.huge
	for _, sx in ipairs({ -1, 1 }) do
		for _, sy in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				y = math.min(y, (cf * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y)
			end
		end
	end
	return y
end

local backup = game.ServerStorage:FindFirstChild("AnimeR6_Backup")
for _, c in ipairs(workspace:GetChildren()) do
	if c:IsA("Model") and c ~= workspace.CurrentCamera then
		local k, body = keyOf(c)
		if k then
			if not bone(c, "UpperTorso") then -- ban R6 cu
				if not backup then
					backup = Instance.new("Folder")
					backup.Name = "AnimeR6_Backup"
					backup.Parent = game.ServerStorage
				end
				c.Parent = backup
				print("[ArrangeR15] R6 cu -> ServerStorage/AnimeR6_Backup:", c.Name)
			else
				local name = DISPLAY[k] or k
				for _, old in ipairs(workspace:GetChildren()) do -- ban R15 cu cung ten (import lai)
					if old ~= c and old:IsA("Model") and old.Name == name and bone(old, "UpperTorso") and c.Name ~= name then
						old:Destroy()
					end
				end
				c.Name = name
				local unit = (bone(c, "Head").WorldPosition - bone(c, "UpperTorso").WorldPosition).Magnitude / NECK_TO_WAIST
				c:ScaleTo(c:GetScale() * ((HEIGHT[name] or 5.1) / 5.1) / unit)
				for _, d in ipairs(c:GetDescendants()) do
					if d:IsA("BasePart") then d.Anchored = true end
				end
				print("[ArrangeR15]", name, "unit", unit)
			end
		end
	end
end

for i, k in ipairs(ORDER) do
	local m = workspace:FindFirstChild(k)
	if m and bone(m, "UpperTorso") then
		local _, body = keyOf(m)
		local p = body.Position
		local target = Vector3.new((i - 3.5) * 4.6, p.Y + (FLOOR_TOP - minY(body)), -12)
		m:PivotTo(m:GetPivot() + (target - p))
	end
end

if not workspace:FindFirstChild("ReviewFloor") then
	local f = Instance.new("Part")
	f.Name, f.Anchored, f.Size = "ReviewFloor", true, Vector3.new(40, 1, 20)
	f.Position, f.Color = Vector3.new(0, 0, -12), Color3.fromRGB(120, 125, 130)
	f.Parent = workspace
end
local cam = workspace.CurrentCamera
local CAM = CFrame.lookAt(Vector3.new(-3, 4.6, -24.5), Vector3.new(0, 3, -12))
cam.CFrame = CAM
cam.Focus = CFrame.new(0, 3.2, -12)
task.defer(function() cam.CFrame = CAM end)
