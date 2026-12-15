-- Plot kit phase 1: xem truoc bo mesh Blender (assets/plotkit) tren Plot_1 + anh sang de xuat (docs/reference/plot_redesign).
-- Chay bang Run Script: o Edit mode hoac khi dang Play (tab SERVER). Chay lan 2 = khoi phuc nguyen trang.
-- Moi mon = nhieu MeshPart tach theo vat lieu (Config/PlotKitManifest, sinh tu tools/art/plotkit_blender.py):
--   nhom stud -> Material Plastic + MaterialVariant "Stud_<Ten>" (thu vien trong MaterialService) + Color = tint
--   nhom Plain -> TextureID = palette.png
-- Nguon mesh: uu tien ServerStorage.PlotKit.<Mon> (Model tu Import 3D, MeshPart dat ten nhu manifest);
-- khong co thi tao MeshPart tu file cuc bo rbxasset://hustle/plotkit/<ten>.mesh (chi chay trong Studio).
local Lighting = game:GetService("Lighting")
local RS = game:GetService("ReplicatedStorage")
local AssetService = game:GetService("AssetService")
local ServerStorage = game:GetService("ServerStorage")
local P = "rbxasset://hustle/plotkit/"

local plot = workspace.PlayerPlots.Plot_1
local existing = workspace:FindFirstChild("PlotKitPreview")

local function restore(prev)
	for _, d in ipairs(plot:GetDescendants()) do
		if d:IsA("BasePart") and d:GetAttribute("PKT") ~= nil then
			d.Transparency = d:GetAttribute("PKT")
			d:SetAttribute("PKT", nil)
		end
		if d:GetAttribute("PKE") ~= nil then
			d.Enabled = d:GetAttribute("PKE")
			d:SetAttribute("PKE", nil)
		end
		if d:IsA("BasePart") and d:GetAttribute("PKCF") then
			d.CFrame = d:GetAttribute("PKCF")
			d:SetAttribute("PKCF", nil)
		end
	end
	local g = plot.Ground
	if g:GetAttribute("PKColor") then
		g.Color = g:GetAttribute("PKColor")
		g.Material = Enum.Material[g:GetAttribute("PKMat")]
		g.MaterialVariant = g:GetAttribute("PKMV") or ""
		g:SetAttribute("PKColor", nil)
		g:SetAttribute("PKMat", nil)
		g:SetAttribute("PKMV", nil)
	end
	for _, t in ipairs(g:GetChildren()) do
		if t:GetAttribute("PKAdded") then
			t:Destroy()
		elseif (t:IsA("Texture") or t:IsA("Decal")) and t:GetAttribute("PKTr") ~= nil then
			t.Transparency = t:GetAttribute("PKTr")
			t:SetAttribute("PKTr", nil)
		end
	end
	for k, v in pairs(prev:GetAttributes()) do
		local prop = k:match("^L_(.+)$")
		if prop then
			pcall(function()
				Lighting[prop] = v
			end)
		end
	end
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:GetAttribute("PKAdded") then
			e:Destroy()
		elseif e:GetAttribute("PKE") ~= nil then
			e.Enabled = e:GetAttribute("PKE")
			e:SetAttribute("PKE", nil)
		end
	end
	prev:Destroy()
end

if existing then
	restore(existing)
	print("[PlotKit] preview removed, Plot_1 + lighting restored")
	return
end

local folder = Instance.new("Folder")
folder.Name = "PlotKitPreview"
folder.Parent = workspace

-- He toa do plot: Ground.CFrame (truc -Z huong ve hub), mat co y = dinh Ground
local ground = plot.Ground
local plotCF = ground.CFrame * CFrame.new(0, ground.Size.Y / 2, 0)

-- 1) an hinh cu cua plot (giu Ground, Slots, ThrowSpots, OwnerSpawn, NPCs)
local KEEP = { Ground = true, Slots = true, ThrowSpots = true, OwnerSpawn = true, NPCs = true, ShootRing = true }
local function kept(d)
	local x = d
	while x and x ~= plot do
		if KEEP[x.Name] then
			return true
		end
		x = x.Parent
	end
	return false
end
for _, d in ipairs(plot:GetDescendants()) do
	if not kept(d) then
		if d:IsA("BasePart") then
			d:SetAttribute("PKT", d.Transparency)
			d.Transparency = 1
		elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") or d:IsA("Light") or d:IsA("ParticleEmitter") or d:IsA("Beam") then
			d:SetAttribute("PKE", d.Enabled)
			d.Enabled = false
		end
	end
end
ground:SetAttribute("PKColor", ground.Color)
ground:SetAttribute("PKMat", ground.Material.Name)
ground:SetAttribute("PKMV", ground.MaterialVariant)
for _, t in ipairs(ground:GetChildren()) do
	if t:IsA("Texture") or t:IsA("Decal") then
		t:SetAttribute("PKTr", t.Transparency)
		t.Transparency = 1
	end
end
-- nen co caro 2 tong + o vuong (Stud_Grass, 1 tile = 12x12 stud)
local function stud(part, name, tint)
	part.Material = Enum.Material.Plastic
	part.MaterialVariant = "Stud_" .. name
	part.Color = Color3.fromHex(tint or "FFFFFF")
end
stud(ground, "Grass")
if not game:GetService("MaterialService"):FindFirstChild("Stud_Grass") then
	warn("[PlotKit] thieu thu vien MaterialVariant Stud_* -> chay tools/DevMaterialLibrary.lua truoc")
end

-- 2) dat bo kit theo bo cuc (toa do plot: x ngang, z: -75 = cong/hub, +75 = vach)
local okM, MANIFEST = pcall(function()
	return require(RS.Shared.Config.PlotKitManifest)
end)
assert(okM, "[PlotKit] thieu Config/PlotKitManifest -> chay InstallScripts.lua truoc")
local imported = ServerStorage:FindFirstChild("PlotKit")
local stats = { imported = 0, localMesh = 0, failed = 0 }

local function meshPart(pieceName, e)
	local lib = imported and imported:FindFirstChild(pieceName)
	local src = lib and lib:FindFirstChild(e.name, true)
	if src and src:IsA("MeshPart") then
		stats.imported += 1
		return src:Clone()
	end
	for _, try in ipairs({
		function()
			return AssetService:CreateMeshPartAsync(P .. e.name .. ".mesh")
		end,
		function()
			return AssetService:CreateMeshPartAsync(Content.fromUri(P .. e.name .. ".mesh"))
		end,
	}) do
		local ok, res = pcall(try)
		if ok and res then
			stats.localMesh += 1
			return res
		end
	end
	stats.failed += 1
	warn("[PlotKit] khong tao duoc MeshPart " .. e.name)
	return nil
end

local function kit(name, pos, rotY)
	local model = Instance.new("Model")
	model.Name = name
	local base = plotCF * CFrame.new(pos) * CFrame.Angles(0, rotY or 0, 0)
	for _, e in ipairs(MANIFEST[name]) do
		local mp = meshPart(name, e)
		if mp then
			mp.Name = e.name
			mp.Anchored = true
			mp.CanCollide, mp.CanTouch, mp.CanQuery = false, false, false
			mp.CFrame = base * CFrame.new(e.center)
			if e.variant == "Plain" then
				mp.Material = Enum.Material.SmoothPlastic
				mp.MaterialVariant = ""
				mp.Color = Color3.new(1, 1, 1)
				local ok, err = pcall(function()
					mp.TextureID = P .. "palette.png"
				end)
				if not ok then
					warn("[PlotKit] TextureID " .. e.name .. ": " .. tostring(err))
				end
			else
				stud(mp, e.variant, e.tint)
			end
			mp.Parent = model
		end
	end
	model.WorldPivot = base
	model.Parent = folder
	return model
end
kit("House_Starter", Vector3.new(0, 0, 48), 0)
kit("Court", Vector3.new(0, 0, -23), 0)
kit("Hoop_T1", Vector3.new(0, 0, 10), 0)
kit("Tree_Large", Vector3.new(-43, 0, 45), 0)
kit("Tree_Large", Vector3.new(43, 0, 45), 1.7)
local function slab(name, pos, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.Size = size
	p.CFrame = plotCF * CFrame.new(pos)
	p.TopSurface = Enum.SurfaceType.Smooth
	stud(p, "Sidewalk")
	p.Parent = folder
end
slab("EntrancePath", Vector3.new(0, 0.05, -64), Vector3.new(16, 0.1, 18))
slab("HousePath", Vector3.new(0, 0.05, 19.5), Vector3.new(10, 0.1, 9))
print(("[PlotKit] MeshPart: %d tu Import 3D (ServerStorage.PlotKit), %d tu mesh cuc bo, %d loi"):format(stats.imported, stats.localMesh, stats.failed))

-- 3) vanh ro gameplay (Hoop.Rim) + 10 cho dung NPC (Slots) doi toi vi tri moi
local SLOTS = { { -34, -2 }, { -31, -13 }, { -25, -23 }, { -16, -30 }, { -5.5, -33 }, { 5.5, -33 }, { 16, -30 }, { 25, -23 }, { 31, -13 }, { 34, -2 } }
local hoop = plot:FindFirstChild("Hoop")
local rim = hoop and hoop:FindFirstChild("Rim")
local newRim = plotCF * CFrame.new(0, 10, 4)
if rim then
	local delta = newRim.Position - rim.Position
	for _, d in ipairs(hoop:GetDescendants()) do
		if d:IsA("BasePart") then
			d:SetAttribute("PKCF", d.CFrame)
			d.CFrame = d.CFrame + delta
		end
	end
end
local slots = plot:FindFirstChild("Slots")
for i, xz in ipairs(SLOTS) do
	local pad = slots and slots:FindFirstChild("Slot_" .. i)
	if pad then
		pad:SetAttribute("PKCF", pad.CFrame)
		local pos = (plotCF * CFrame.new(xz[1], 0.05, xz[2])).Position
		pad.CFrame = CFrame.new(pos) * (pad.CFrame - pad.CFrame.Position)
	end
end
-- NPC dang dung: dat lai theo slot moi, quay ve ro
local okRig, BallerRig = pcall(function()
	return require(RS.Shared.BallerRig)
end)
local npcs = plot:FindFirstChild("NPCs")
for _, m in ipairs(npcs and npcs:GetChildren() or {}) do
	local idx = m:GetAttribute("SlotIndex")
	local pad = idx and slots:FindFirstChild("Slot_" .. idx)
	if okRig and pad and m:GetAttribute("BaseCF") then
		local feet = pad.Position + Vector3.new(0, 0.08, 0)
		BallerRig.Place(m, CFrame.lookAt(feet, Vector3.new(newRim.Position.X, feet.Y, newRim.Position.Z)))
	end
end
folder:SetAttribute("PlotCF", plotCF)

-- 4) anh sang de xuat (luu gia tri cu de khoi phuc)
local L = {
	ClockTime = 14, Brightness = 2.2, ExposureCompensation = 0.05, GlobalShadows = true, ShadowSoftness = 0.4,
	Ambient = Color3.fromRGB(110, 108, 122), OutdoorAmbient = Color3.fromRGB(150, 155, 170),
	EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.15, GeographicLatitude = 25,
}
for k, v in pairs(L) do
	local ok, old = pcall(function()
		return Lighting[k]
	end)
	if ok then
		folder:SetAttribute("L_" .. k, old)
		pcall(function()
			Lighting[k] = v
		end)
	end
end
for _, e in ipairs(Lighting:GetChildren()) do
	if e:IsA("PostEffect") or e:IsA("Atmosphere") then
		if e:IsA("PostEffect") then
			e:SetAttribute("PKE", e.Enabled)
			e.Enabled = false
		end
	end
end
local function add(class, props)
	local e = Instance.new(class)
	for k, v in pairs(props) do
		e[k] = v
	end
	e:SetAttribute("PKAdded", true)
	e.Parent = Lighting
end
add("ColorCorrectionEffect", { Brightness = 0.02, Contrast = 0.07, Saturation = 0.08, TintColor = Color3.fromRGB(255, 247, 235) })
add("BloomEffect", { Intensity = 0.12, Size = 24, Threshold = 1.8 })
if not Lighting:FindFirstChildOfClass("Atmosphere") then
	add("Atmosphere", { Density = 0.12, Offset = 0.1, Color = Color3.fromRGB(210, 230, 255), Decay = Color3.fromRGB(240, 218, 185), Glare = 0, Haze = 0.3 })
end
print("[PlotKit] preview placed on Plot_1 (house, court, hoop T1, 2 trees) + lighting")
