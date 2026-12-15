-- Bang thu 4 o so sanh cach lam hoa tiet stud (docs/reference/plot_redesign/stud_texture_gpt.md).
-- Ban 2: MaterialVariant dung anh DA UPLOAD (ID trong src/ReplicatedStorage/Shared/Config/StudMaterials.lua).
-- Chay bang Run Script o Edit mode. Chay lan 2 = xoa bang thu + MaterialVariant thu.
--   A = mesh BAKE (cach hien tai)  B = MaterialVariant  C = Texture tren Part
--   D = MaterialVariant tren mesh bi XOAY / PHONG TO + ca can nha Blender (kiem cach Roblox chieu vat lieu)
-- Moi o: nen 24x24, khoi tuong 6x6x6, mai nghieng (WedgePart), khoi vat canh tu Blender (TestCube).
-- Anh doc tu content cua Studio (rbxasset://hustle/plotkit/...), chi chay trong Studio.
local MS = game:GetService("MaterialService")
local AssetService = game:GetService("AssetService")
local P = "rbxasset://hustle/plotkit/"

local old = workspace:FindFirstChild("MaterialTest")
if old then
	old:Destroy()
	for _, v in ipairs(MS:GetChildren()) do
		if v:GetAttribute("MatTest") then
			v:Destroy()
		end
	end
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	print("[MatTest] removed")
	return
end

pcall(function()
	MS.Use2022Materials = true
end)
local IDS = { Grass = 81571878276170, WallBlue = 101444592295459, Roof = 78761138718613, Court = 107175624659170 }
local function variant(name, key, spt)
	local mv = Instance.new("MaterialVariant")
	mv.Name = name
	mv.BaseMaterial = Enum.Material.Plastic
	local ok, err = pcall(function()
		mv.ColorMap = "rbxassetid://" .. IDS[key]
	end)
	if not ok then
		warn("[MatTest] ColorMap " .. name .. ": " .. tostring(err))
	end
	mv.StudsPerTile = spt
	pcall(function()
		mv.MaterialPattern = Enum.MaterialPattern.Regular
	end)
	mv:SetAttribute("MatTest", true)
	mv.Parent = MS
end
variant("Test_Grass", "Grass", 12)
variant("Test_WallBlue", "WallBlue", 6)
variant("Test_Roof", "Roof", 6)

local root = Instance.new("Folder")
root.Name = "MaterialTest"
root.Parent = workspace
local Y = 150

local function part(cls, name, size, cf, parent)
	local p = Instance.new(cls)
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.Plastic
	p.Color = Color3.new(1, 1, 1)
	p.Parent = parent
	return p
end

local function label(parent, text)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.new(0, 220, 0, 40)
	bb.StudsOffset = Vector3.new(0, 12, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = bb
	bb.Parent = parent
end

local function specialMesh(p, mesh, tex)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.FileMesh
	m.MeshId = P .. mesh
	m.TextureId = tex and (P .. tex) or ""
	m.Parent = p
end

local function bevelCube(parent, cf, variantName, meshFile, scale)
	-- thu tao MeshPart that tu mesh cuc bo (de gan MaterialVariant); khong duoc thi dung SpecialMesh
	meshFile = meshFile or "TestCube.mesh"
	local mp
	for _, try in ipairs({
		function()
			return AssetService:CreateMeshPartAsync(P .. meshFile)
		end,
		function()
			return AssetService:CreateMeshPartAsync(Content.fromUri(P .. meshFile))
		end,
	}) do
		local ok, res = pcall(try)
		if ok and res then
			mp = res
			break
		end
	end
	if mp then
		mp.Name = "MeshPart_" .. meshFile
		mp.Anchored = true
		if scale then
			mp.Size = mp.Size * scale
		end
		mp.CFrame = cf * CFrame.new(0, mp.Size.Y / 2, 0)
		mp.Material = Enum.Material.Plastic
		mp.MaterialVariant = variantName
		mp.Color = Color3.new(1, 1, 1)
		mp.Parent = parent
		return "MeshPart"
	end
	local p = part("Part", "BevelCube_SpecialMesh", Vector3.new(6, 6, 6), cf * CFrame.new(0, 3, 0), parent)
	specialMesh(p, "TestCube.mesh", nil)
	p.Color = Color3.fromHex("79A9BE")
	return "SpecialMesh (khong tao duoc MeshPart)"
end

local PANELS = { "A  BAKE (hien tai)", "B  MaterialVariant", "C  Texture tren Part", "D  MatVariant xoay/scale + nha" }
for k, title in ipairs(PANELS) do
	local f = Instance.new("Folder")
	f.Name = "Panel_" .. string.sub(title, 1, 1)
	f.Parent = root
	local c = CFrame.new((k - 2.5) * 32, Y, 0)
	local floor = part("Part", "Floor", Vector3.new(24, 1, 24), c * CFrame.new(0, -0.5, 0), f)
	local wall = part("Part", "Wall", Vector3.new(6, 6, 6), c * CFrame.new(-6, 3, 5), f)
	local roof = part("WedgePart", "Roof", Vector3.new(6, 4, 8), c * CFrame.new(5, 2, 5), f)
	local note = ""
	if k == 1 then
		-- A: moi thu la mesh bake (texture rieng): nen = tam san bake thu nho, khoi = TestCube bake
		floor.Transparency = 1
		local cp = part("Part", "CourtBaked", Vector3.new(24, 1, 24), c, f)
		specialMesh(cp, "Court.mesh", "Court_tex.png")
		cp.Mesh.Scale = Vector3.new(0.25, 1, 0.333)
		local cube = part("Part", "BevelCube_Baked", Vector3.new(6, 6, 6), c * CFrame.new(0, 0, -5), f)
		specialMesh(cube, "TestCube.mesh", "TestCube_tex.png")
		wall.Color, roof.Color = Color3.fromHex("79A9BE"), Color3.fromHex("394B70")
		note = "nen = san bake (1024px / 96 stud)"
	elseif k == 2 then
		floor.MaterialVariant = "Test_Grass"
		wall.MaterialVariant = "Test_WallBlue"
		roof.MaterialVariant = "Test_Roof"
		note = bevelCube(f, c * CFrame.new(0, 0, -5), "Test_WallBlue")
	elseif k == 4 then
		floor.MaterialVariant = "Test_Grass"
		wall.MaterialVariant = "Test_WallBlue"
		wall.CFrame = wall.CFrame * CFrame.Angles(0, math.rad(30), math.rad(20))
		roof.MaterialVariant = "Test_Roof"
		roof.Size = roof.Size * 1.5
		roof.CFrame = roof.CFrame * CFrame.Angles(0, math.rad(-25), 0)
		local a = bevelCube(f, c * CFrame.new(-7, 0, -6) * CFrame.Angles(math.rad(15), math.rad(35), 0), "Test_WallBlue", nil, 1.5)
		local b = bevelCube(f, c * CFrame.new(5, 0, -6) * CFrame.Angles(0, math.pi, 0), "Test_Roof", "House_Starter.mesh", 0.35)
		note = "xoay/scale: " .. a .. " | nha: " .. b
	else
		floor.Material = Enum.Material.SmoothPlastic
		wall.Material = Enum.Material.SmoothPlastic
		roof.Material = Enum.Material.SmoothPlastic
		local function tex(p, file, spt, faces)
			for _, face in ipairs(faces) do
				local t = Instance.new("Texture")
				t.Face = face
				t.Texture = P .. file
				t.StudsPerTileU, t.StudsPerTileV = spt, spt
				t.Parent = p
			end
		end
		local all = { Enum.NormalId.Top, Enum.NormalId.Bottom, Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
		tex(floor, "mat_Grass.png", 12, { Enum.NormalId.Top })
		tex(wall, "mat_WallBlue.png", 6, all)
		tex(roof, "mat_Roof.png", 6, all)
		note = "Texture khong ap duoc cho mesh"
	end
	label(floor, title)
	print(("[MatTest] %s  -> %s"):format(title, note))
end

local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 50
cam.CFrame = CFrame.lookAt(Vector3.new(0, Y + 28, -62), Vector3.new(0, Y + 2, 0))
print("[MatTest] 4 panels at y=" .. Y)
