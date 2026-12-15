--[[
	BallerRig v4 — cầu thủ khối có khớp (kiểu R15 đơn giản), dựng từ Part, không Humanoid.
	Server dựng model; client điều khiển tư thế bằng CFrame cục bộ.

	Bộ xương (bone) — mỗi Part gắn vào 1 bone với 1 offset cục bộ (attributes Bone + Local):
	  Root (mặt đất) → Hips (hông, nghiêng được) → Torso / Head
	  Hips → UpperArmL/R → ForearmL/R (có khuỷu) · ThighL/R → ShinL/R (có gối) → FootL/R

	Dáng người theo preset (spec: rarity KHÔNG phụ thuộc kích thước): Normal · Slim · Bulky · Short
	Độ hiếm thể hiện bằng phụ kiện, mắt phát sáng và hiệu ứng (chỉ Epic trở lên).

	API
	  BallerRig.Build(spec, rarityColor, info) -> Model   (spec từ BallerLook.Spec; info = { odds, income })
	  BallerRig.SetInfo(model, info)           cập nhật dòng "1 in X" và "$/s" trên bảng tên
	  BallerRig.Place(model, baseCFrame) · BallerRig.Pose(model, pose) · BallerRig.SetFace(model, faceName)
	  BallerRig.Hand(model, side, pose) · BallerRig.BothHands(model, pose) · BallerRig.BouncePoint(model, forward)
	  BallerRig.REST = tư thế đứng nghỉ
]]

local BallerRig = {}
local BallerR15 = require(script.Parent:WaitForChild("BallerR15"))

local function isR15(model)
	return model:GetAttribute("RigType") == "R15"
end

local INK = Color3.fromRGB(30, 30, 30)
local WHITE = Color3.new(1, 1, 1)

-- Kích thước gốc (preset Normal)
local HIP_Y, THIGH, SHIN = 2.0, 0.95, 0.95
local TORSO_H, TORSO_W = 1.8, 2.2
local UPPER, FORE, HEAD = 1.0, 1.05, 1.35
local HIP_X = 0.55

local BODY = {
	Normal = { tw = 1, lw = 1, s = 1 },
	Slim = { tw = 0.84, lw = 0.86, s = 1.03 },
	Bulky = { tw = 1.25, lw = 1.15, s = 1.02 },
	Short = { tw = 1.05, lw = 1, s = 0.82 },
}

-- Texture hạt có sẵn trong Roblox (không cần upload)
local TEX = {
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	sparks = "rbxasset://textures/particles/fire_sparks_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	vortex = "rbxasset://textures/particles/forcefield_vortex_main.dds",
}
BallerRig.Textures = TEX

local RARITY_RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Divine = 8 }

BallerRig.REST = { armL = 0.05, armR = 0.05, elbowL = 0.15, elbowR = 0.15, crouch = 0, jump = 0, lean = 0 }

---------------------------------------------------------------------------
-- Dựng part
---------------------------------------------------------------------------
local function part(m, name, size, color, bone, localCF, material, s)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size * s
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("Bone", bone)
	p:SetAttribute("Local", localCF - localCF.Position + localCF.Position * s)
	p.Parent = m
	return p
end

local function surfaceGui(p, face, pps)
	local g = Instance.new("SurfaceGui")
	g.Name = "Gui"
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = pps or 100
	g.LightInfluence = 1
	g.Parent = p
	return g
end

local function blob(parent, x, y, w, h, color, round, rot)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	if round then
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(round, 0)
		c.Parent = f
	end
	f.Parent = parent
	return f
end

local function glyph(parent, text, x, y, size, rot, color)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(size, size)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or INK
	t.Rotation = rot or 0
	t.Parent = parent
	return t
end

---------------------------------------------------------------------------
-- Mặt
---------------------------------------------------------------------------
local EYE_GLOW = nil
local function eyes(g, h, skin, opts)
	opts = opts or {}
	for i, x in ipairs({ 0.32, 0.68 }) do
		local y = 0.42
		blob(g, x, y, 0.13, h, EYE_GLOW or INK, 0.5)
		blob(g, x + 0.025, y - h * 0.22, 0.045, 0.045, WHITE, 0.5)
		if opts.lid then
			blob(g, x, y - h * 0.32, 0.18, h * 0.5, skin)
		end
		if opts.brow then
			blob(g, x, y - h / 2 - 0.08, 0.2, 0.05, INK, nil, opts.brow * (i == 1 and 1 or -1))
		end
	end
end

local FACES = {}
function FACES.Smile(g, skin)
	eyes(g, 0.2, skin)
	glyph(g, ")", 0.5, 0.7, 0.42, 90)
end
function FACES.Grin(g, skin)
	eyes(g, 0.2, skin, { brow = -6 })
	local mouth = blob(g, 0.5, 0.72, 0.46, 0.2, INK, 0.45)
	blob(mouth, 0.5, 0.22, 0.8, 0.28, WHITE, 0.3)
	blob(mouth, 0.5, 0.82, 0.45, 0.25, Color3.fromRGB(230, 90, 100), 0.5)
end
function FACES.Determined(g, skin)
	eyes(g, 0.15, skin, { brow = 14 })
	blob(g, 0.5, 0.74, 0.28, 0.05, INK, 0.5)
end
function FACES.Smug(g, skin)
	eyes(g, 0.2, skin, { lid = true })
	glyph(g, ")", 0.58, 0.7, 0.34, 70)
end
function FACES.Fierce(g, skin)
	eyes(g, 0.16, skin, { brow = 22 })
	local mouth = blob(g, 0.5, 0.74, 0.36, 0.12, INK, 0.3)
	blob(mouth, 0.5, 0.5, 0.85, 0.35, WHITE, 0.2)
end
function FACES.Cool(g, skin)
	if EYE_GLOW then
		eyes(g, 0.12, skin, { brow = 10 })
	end
	glyph(g, ")", 0.56, 0.72, 0.34, 80)
end
function FACES.Hype(g)
	for _, x in ipairs({ 0.32, 0.68 }) do
		glyph(g, "^", x, 0.42, 0.3, 0)
	end
	local mouth = blob(g, 0.5, 0.72, 0.4, 0.26, INK, 0.5)
	blob(mouth, 0.5, 0.78, 0.5, 0.3, Color3.fromRGB(230, 90, 100), 0.5)
	blob(g, 0.2, 0.62, 0.12, 0.07, Color3.fromRGB(255, 140, 140), 0.5)
	blob(g, 0.8, 0.62, 0.12, 0.07, Color3.fromRGB(255, 140, 140), 0.5)
end
function FACES.Sleepy(g)
	for _, x in ipairs({ 0.32, 0.68 }) do
		blob(g, x, 0.44, 0.16, 0.04, INK, 0.5)
	end
	blob(g, 0.5, 0.72, 0.12, 0.12, INK, 0.5)
	glyph(g, "z", 0.86, 0.2, 0.18, 15, Color3.fromRGB(90, 110, 200))
end
function FACES.Robot(g)
	for _, x in ipairs({ 0.3, 0.7 }) do
		blob(g, x, 0.42, 0.16, 0.14, EYE_GLOW or Color3.fromRGB(80, 220, 255))
	end
	local m = blob(g, 0.5, 0.72, 0.44, 0.1, INK)
	for i = 1, 3 do
		blob(m, i / 4, 0.5, 0.06, 1, Color3.fromRGB(150, 150, 150))
	end
end
function FACES.Skull(g)
	for _, x in ipairs({ 0.3, 0.7 }) do
		blob(g, x, 0.4, 0.2, 0.2, INK, 0.5)
	end
	blob(g, 0.5, 0.56, 0.08, 0.1, INK, 0.3)
	local m = blob(g, 0.5, 0.76, 0.46, 0.1, INK)
	for i = 1, 4 do
		blob(m, i / 5, 0.5, 0.08, 0.8, WHITE)
	end
end
FACES.Visor = FACES.Robot
FACES.Clock = FACES.Robot

---------------------------------------------------------------------------
-- Tóc + phụ kiện. add(name, size, color, bone, localCF, material) — offset theo preset Normal.
---------------------------------------------------------------------------
local H = HEAD / 2
local HAIR = {}
function HAIR.Buzz(add, c)
	add("Hair", Vector3.new(1.4, 0.22, 1.4), c, "Head", CFrame.new(0, H + 0.08, 0))
	add("Hair", Vector3.new(1.4, 0.7, 0.16), c, "Head", CFrame.new(0, H - 0.3, 0.64))
	add("Hair", Vector3.new(0.12, 0.5, 1.0), c, "Head", CFrame.new(-0.7, H - 0.25, 0.15))
	add("Hair", Vector3.new(0.12, 0.5, 1.0), c, "Head", CFrame.new(0.7, H - 0.25, 0.15))
end
function HAIR.Flat(add, c)
	add("Hair", Vector3.new(1.46, 0.55, 1.46), c, "Head", CFrame.new(0, H + 0.25, 0.02))
	add("Hair", Vector3.new(1.46, 0.75, 0.18), c, "Head", CFrame.new(0, H - 0.25, 0.66))
	add("Hair", Vector3.new(0.14, 0.55, 1.1), c, "Head", CFrame.new(-0.71, H - 0.2, 0.12))
	add("Hair", Vector3.new(0.14, 0.55, 1.1), c, "Head", CFrame.new(0.71, H - 0.2, 0.12))
	add("Hair", Vector3.new(0.8, 0.22, 0.2), c, "Head", CFrame.new(-0.25, H + 0.02, -0.66))
end
function HAIR.SideSwept(add, c)
	add("Hair", Vector3.new(1.46, 0.45, 1.46), c, "Head", CFrame.new(0, H + 0.2, 0.02))
	add("Hair", Vector3.new(1.46, 0.75, 0.18), c, "Head", CFrame.new(0, H - 0.25, 0.66))
	add("Hair", Vector3.new(1.0, 0.5, 0.22), c, "Head", CFrame.new(-0.25, H - 0.08, -0.66) * CFrame.Angles(0, 0, math.rad(-12)))
	add("Hair", Vector3.new(0.16, 0.8, 1.2), c, "Head", CFrame.new(-0.72, H - 0.25, 0.05))
end
function HAIR.Afro(add, c)
	add("Hair", Vector3.new(2.0, 1.2, 1.9), c, "Head", CFrame.new(0, H + 0.35, 0.12))
	add("Hair", Vector3.new(1.6, 0.9, 1.6), c, "Head", CFrame.new(0, H + 0.85, 0.1))
	add("Hair", Vector3.new(2.1, 0.8, 0.5), c, "Head", CFrame.new(0, H - 0.05, 0.7))
end
function HAIR.Mohawk(add, c)
	add("Hair", Vector3.new(1.4, 0.14, 1.4), c, "Head", CFrame.new(0, H + 0.05, 0))
	add("Hair", Vector3.new(0.36, 0.45, 0.5), c, "Head", CFrame.new(0, H + 0.3, -0.45))
	add("Hair", Vector3.new(0.36, 0.65, 0.5), c, "Head", CFrame.new(0, H + 0.4, 0.05))
	add("Hair", Vector3.new(0.36, 0.5, 0.5), c, "Head", CFrame.new(0, H + 0.32, 0.55))
end
function HAIR.Spiky(add, c, c2)
	add("Hair", Vector3.new(1.44, 0.3, 1.44), c, "Head", CFrame.new(0, H + 0.12, 0.02))
	for i, o in ipairs({ { -0.4, -0.35 }, { 0.4, -0.35 }, { 0, 0.05 }, { -0.4, 0.45 }, { 0.4, 0.45 } }) do
		add("Hair", Vector3.new(0.46, 0.46, 0.46), (c2 and i % 2 == 0) and c2 or c, "Head",
			CFrame.new(o[1], H + 0.38, o[2]) * CFrame.Angles(math.rad(35), math.rad(45), 0))
	end
end
function HAIR.Braids(add, c)
	add("Hair", Vector3.new(1.42, 0.2, 1.42), c, "Head", CFrame.new(0, H + 0.08, 0))
	for _, x in ipairs({ -0.45, -0.15, 0.15, 0.45 }) do
		add("Hair", Vector3.new(0.18, 0.16, 1.5), c, "Head", CFrame.new(x, H + 0.2, 0.02))
	end
end
function HAIR.Bun(add, c)
	add("Hair", Vector3.new(1.44, 0.3, 1.44), c, "Head", CFrame.new(0, H + 0.12, 0.02))
	add("Hair", Vector3.new(1.44, 0.7, 0.18), c, "Head", CFrame.new(0, H - 0.25, 0.66))
	add("Hair", Vector3.new(0.7, 0.6, 0.7), c, "Head", CFrame.new(0, H + 0.5, 0.35))
end
function HAIR.Crystal(add, c)
	local glass = Enum.Material.Glass
	add("Hair", Vector3.new(1.44, 0.3, 1.44), c, "Head", CFrame.new(0, H + 0.12, 0.02), glass)
	for _, o in ipairs({ { -0.35, -0.3, 0.7 }, { 0.35, -0.2, 0.9 }, { 0, 0.3, 1.1 }, { -0.4, 0.45, 0.8 } }) do
		add("Hair", Vector3.new(0.35, o[3], 0.35), c, "Head",
			CFrame.new(o[1], H + 0.3 + o[3] / 2, o[2]) * CFrame.Angles(math.rad(10), math.rad(45), math.rad(10)), Enum.Material.Neon)
	end
end

local function hat(add, c, crownH, brimW, brimD, brimZ, y)
	add("Accessory", Vector3.new(1.46, crownH, 1.46), c, "Head", CFrame.new(0, H + (y or 0) + crownH / 2 - 0.1, 0))
	if brimW then
		add("Accessory", Vector3.new(brimW, 0.1, brimD), c, "Head", CFrame.new(0, H + (y or 0) - 0.08, brimZ or -0.95))
	end
end

local ACC = {}
function ACC.Headband(add, c) add("Accessory", Vector3.new(1.42, 0.24, 1.42), c or WHITE, "Head", CFrame.new(0, H - 0.25, 0)) end
function ACC.Shades(add)
	local p = add("Accessory", Vector3.new(1.2, 0.32, 0.1), INK, "Head", CFrame.new(0, 0.1, -0.72))
	p.Material = Enum.Material.Glass
	add("Accessory", Vector3.new(0.28, 0.08, 0.11), WHITE, "Head", CFrame.new(-0.3, 0.18, -0.73))
end
function ACC.SportGlasses(add, c) add("Accessory", Vector3.new(1.25, 0.22, 0.1), c or Color3.fromRGB(255, 90, 60), "Head", CFrame.new(0, 0.12, -0.72), Enum.Material.Neon) end
function ACC.Glasses(add, c)
	for _, x in ipairs({ -0.3, 0.3 }) do
		add("Accessory", Vector3.new(0.42, 0.34, 0.06), c or INK, "Head", CFrame.new(x, 0.12, -0.71)).Transparency = 0.35
	end
end
function ACC.Crown(add)
	local gold = Color3.fromRGB(255, 205, 50)
	add("Accessory", Vector3.new(1.42, 0.32, 1.42), gold, "Head", CFrame.new(0, H + 0.75, 0), Enum.Material.Foil)
	for _, o in ipairs({ { -0.55, -0.55 }, { 0.55, -0.55 }, { -0.55, 0.55 }, { 0.55, 0.55 }, { 0, -0.6 } }) do
		add("Accessory", Vector3.new(0.28, 0.45, 0.28), gold, "Head", CFrame.new(o[1], H + 1.1, o[2]), Enum.Material.Foil)
	end
	add("Accessory", Vector3.new(0.22, 0.22, 0.08), Color3.fromRGB(230, 40, 60), "Head", CFrame.new(0, H + 0.77, -0.72), Enum.Material.Neon)
end
function ACC.Chain(add, c)
	local gold = c or Color3.fromRGB(255, 210, 70)
	add("Accessory", Vector3.new(1.1, 0.12, 0.06), gold, "Torso", CFrame.new(0, 0.6, -0.56), Enum.Material.Foil)
	add("Accessory", Vector3.new(0.3, 0.3, 0.08), gold, "Torso", CFrame.new(0, 0.38, -0.57), Enum.Material.Foil)
end
function ACC.Hood(add, c)
	add("Accessory", Vector3.new(1.5, 0.9, 0.45), c, "Torso", CFrame.new(0, 0.85, 0.68))
	add("Accessory", Vector3.new(1.55, 0.5, 1.45), c, "Head", CFrame.new(0, H + 0.12, 0.08))
end
function ACC.Cap(add, c) hat(add, c, 0.42, 1.0, 0.6, 0.95) end -- đội ngược
function ACC.Beanie(add, c) hat(add, c, 0.55) end
function ACC.HardHat(add, c) hat(add, c or Color3.fromRGB(255, 214, 0), 0.5, 1.7, 1.7, 0) end
function ACC.PoliceCap(add, c) hat(add, c, 0.4, 1.0, 0.55, -0.9) end
function ACC.ChefHat(add, c) hat(add, c or WHITE, 1.1, nil, nil, nil, 0.1) end
function ACC.StrawHat(add, c) hat(add, c or Color3.fromRGB(230, 200, 120), 0.45, 2.3, 2.3, 0) end
function ACC.FireHelmet(add, c) hat(add, c or Color3.fromRGB(211, 47, 47), 0.55, 1.6, 1.0, 0.45) end
function ACC.Mustache(add, c) add("Accessory", Vector3.new(0.6, 0.14, 0.06), c or INK, "Head", CFrame.new(0, -0.12, -0.7)) end
function ACC.Beard(add, c)
	add("Accessory", Vector3.new(1.3, 0.45, 0.12), c or INK, "Head", CFrame.new(0, -0.42, -0.66))
	add("Accessory", Vector3.new(0.12, 0.6, 0.9), c or INK, "Head", CFrame.new(-0.68, -0.25, -0.15))
	add("Accessory", Vector3.new(0.12, 0.6, 0.9), c or INK, "Head", CFrame.new(0.68, -0.25, -0.15))
end
function ACC.Tie(add, c) add("Accessory", Vector3.new(0.28, 1.1, 0.06), c or Color3.fromRGB(21, 101, 192), "Torso", CFrame.new(0, 0.2, -0.55)) end
function ACC.Scarf(add, c) add("Accessory", Vector3.new(1.3, 0.35, 1.2), c, "Torso", CFrame.new(0, 0.95, 0)) end
function ACC.Towel(add, c) add("Accessory", Vector3.new(1.3, 0.3, 1.15), c or WHITE, "Torso", CFrame.new(0, 0.95, 0)) end
function ACC.Armband(add, c) add("Accessory", Vector3.new(1.0, 0.22, 1.0), c, "UpperArmL", CFrame.new(0, -0.35, 0)) end
function ACC.Gloves(add, c)
	for _, s in ipairs({ "L", "R" }) do
		add("Accessory", Vector3.new(0.95, 0.4, 0.95), c or Color3.fromRGB(255, 235, 59), "Forearm" .. s, CFrame.new(0, -FORE + 0.2, 0))
	end
end
function ACC.Apron(add, c) add("Accessory", Vector3.new(1.6, 1.9, 0.08), c or WHITE, "Torso", CFrame.new(0, -0.3, -0.55)) end
function ACC.SafetyVest(add, c)
	add("Accessory", Vector3.new(2.25, 1.6, 1.08), c or Color3.fromRGB(255, 214, 0), "Torso", CFrame.new(0, 0.05, 0))
	add("Accessory", Vector3.new(2.27, 0.14, 1.1), Color3.fromRGB(220, 220, 220), "Torso", CFrame.new(0, -0.3, 0), Enum.Material.Neon)
end
function ACC.LabCoat(add, c)
	add("Accessory", Vector3.new(2.3, 1.85, 1.12), c or WHITE, "Torso", CFrame.new(0, 0, 0))
	add("Accessory", Vector3.new(2.3, 0.9, 1.12), c or WHITE, "Hips", CFrame.new(0, -0.35, 0))
end
function ACC.FireCoat(add, c)
	add("Accessory", Vector3.new(2.3, 1.85, 1.12), Color3.fromRGB(40, 40, 40), "Torso", CFrame.new(0, 0, 0))
	add("Accessory", Vector3.new(2.32, 0.14, 1.14), Color3.fromRGB(255, 214, 0), "Torso", CFrame.new(0, -0.4, 0), Enum.Material.Neon)
end
function ACC.VarsityJacket(add, c)
	add("Accessory", Vector3.new(2.28, 1.82, 1.1), c, "Torso", CFrame.new(0, 0, 0))
	for _, s in ipairs({ "L", "R" }) do
		add("Accessory", Vector3.new(1.0, 1.02, 1.0), WHITE, "UpperArm" .. s, CFrame.new(0, -UPPER / 2, 0))
	end
end
function ACC.ShoulderJacket(add, c)
	for _, x in ipairs({ -1.0, 1.0 }) do
		add("Accessory", Vector3.new(0.9, 0.5, 1.15), c, "Torso", CFrame.new(x, 0.75, 0))
	end
	add("Accessory", Vector3.new(2.3, 1.0, 0.2), c, "Torso", CFrame.new(0, 0.4, 0.62))
end
function ACC.Overalls(add, c)
	add("Accessory", Vector3.new(1.3, 1.1, 0.08), c or Color3.fromRGB(21, 101, 192), "Torso", CFrame.new(0, -0.35, -0.55))
	for _, x in ipairs({ -0.5, 0.5 }) do
		add("Accessory", Vector3.new(0.2, 1.0, 1.1), c or Color3.fromRGB(21, 101, 192), "Torso", CFrame.new(x, 0.4, 0))
	end
end
function ACC.Stethoscope(add) add("Accessory", Vector3.new(1.0, 0.1, 0.06), INK, "Torso", CFrame.new(0, 0.55, -0.56)) end
function ACC.Pouch(add, c) add("Accessory", Vector3.new(1.4, 0.7, 0.3), c, "Torso", CFrame.new(0, -0.55, -0.6)) end
function ACC.Tail(add, c) add("Accessory", Vector3.new(0.45, 0.45, 1.6), c, "Hips", CFrame.new(0, 0.1, 1.1) * CFrame.Angles(math.rad(25), 0, 0)) end
function ACC.RobotArm(add, c)
	add("Accessory", Vector3.new(1.0, 1.02, 1.0), c or Color3.fromRGB(0, 184, 212), "UpperArmR", CFrame.new(0, -UPPER / 2, 0), Enum.Material.Metal)
	add("Accessory", Vector3.new(0.96, 1.07, 0.96), c or Color3.fromRGB(0, 184, 212), "ForearmR", CFrame.new(0, -FORE / 2, 0), Enum.Material.Metal)
end

---------------------------------------------------------------------------
-- Hào quang nhiều lớp (Epic+). Nhân vật vẫn phải nhận ra được khi tắt hết hạt.
---------------------------------------------------------------------------
local function emitter(parent, texture, color, props)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Aura"
	pe.Texture = texture
	pe.Color = ColorSequence.new(color)
	-- LightEmission vừa phải: phát sáng cộng dồn = 1 bị chìm mất trên nền sáng (sân, trời)
	pe.LightEmission = 0.45
	pe.LightInfluence = 0
	pe.Rate = 6
	pe.Lifetime = NumberRange.new(0.6, 1.2)
	pe.Speed = NumberRange.new(1, 2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.05), NumberSequenceKeypoint.new(1, 1) })
	pe.RotSpeed = NumberRange.new(-60, 60)
	pe.Rotation = NumberRange.new(0, 360)
	for k, v in pairs(props or {}) do
		pe[k] = v
	end
	pe.Parent = parent
	return pe
end

local function attachment(part, pos)
	local a = Instance.new("Attachment")
	a.Position = pos
	a.Parent = part
	return a
end

local function addAura(m, add, fx, rarity, parts)
	local c = fx.Color
	local rank = RARITY_RANK[rarity] or 4
	local torso, root = parts.Torso, parts.Root
	if fx.FootRing then
		local ring = add("FootRing", Vector3.new(0.08, 3.4, 3.4), fx.FootRing, "Root", CFrame.new(0, 0.05, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.Neon)
		ring.Shape = Enum.PartType.Cylinder
		ring.Transparency = 0.55
		ring.CastShadow = false
	end
	-- Lớp 1 (Epic+): lấp lánh quanh người
	emitter(torso, TEX.sparkle, c, { Rate = 8 + rank * 3, Lifetime = NumberRange.new(0.8, 1.6), Speed = NumberRange.new(1.5, 3),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.1), NumberSequenceKeypoint.new(1, 0) }) })
	-- Lớp năng lượng bao quanh người (Legendary+): vật liệu ForceField có vân sáng chuyển động sẵn
	if rank >= 5 then
		local shell = add("AuraShell", Vector3.new(5.6, 3.4, 3.4), c, "Root", CFrame.new(0, 2.9, 0) * CFrame.Angles(0, 0, math.rad(90)), Enum.Material.ForceField)
		shell.Shape = Enum.PartType.Cylinder
		shell.CastShadow = false
		shell.Transparency = rank >= 7 and 0 or 0.25
	end
	-- Lớp 2 (Legendary+): quầng sáng lớn sau lưng
	if rank >= 5 then
		emitter(attachment(torso, Vector3.new(0, 0.3, 0.9)), TEX.glow, c, {
			Rate = 3, Lifetime = NumberRange.new(1, 1.4), Speed = NumberRange.new(0, 0.2),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 8) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.4, 0.4), NumberSequenceKeypoint.new(1, 1) }),
			LightEmission = 0.7, ZOffset = -2,
		})
	end
	-- Lớp 3 (Mythic+): vòng xoáy dưới chân
	if rank >= 6 then
		emitter(attachment(root, Vector3.new(0, 0.2, 0)), TEX.vortex, c, {
			Rate = 4, Lifetime = NumberRange.new(1.2, 1.6),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4.5), NumberSequenceKeypoint.new(1, 6.5) }),
			LightEmission = 0.8, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
			Speed = NumberRange.new(0.01), RotSpeed = NumberRange.new(120, 180),
		})
	end
	-- Lớp chủ đề theo loại hiệu ứng của nhân vật
	local t = fx.Type
	if t == "HandStreaks" then
		for _, side in ipairs({ "L", "R" }) do
			local fore = parts["Forearm" .. side]
			local a0, a1 = attachment(fore, Vector3.new(0, -0.4, 0.3)), attachment(fore, Vector3.new(0, -0.4, -0.3))
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Color = ColorSequence.new(c)
			tr.LightEmission = 1
			tr.Lifetime = 0.25
			tr.Transparency = NumberSequence.new(0.2, 1)
			tr.Parent = fore
		end
	elseif t == "Sparks" or t == "Target" then
		emitter(torso, TEX.sparks, c, { Rate = 24, Speed = NumberRange.new(6, 10), Lifetime = NumberRange.new(0.2, 0.4),
			LightEmission = 0.9, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) })
	elseif t == "Embers" then
		for _, shoe in ipairs({ parts.ShoeL, parts.ShoeR }) do
			emitter(shoe, TEX.fire, c, { Rate = 30, Speed = NumberRange.new(2, 5), Acceleration = Vector3.new(0, 6, 0),
				SpreadAngle = Vector2.new(25, 25), Lifetime = NumberRange.new(0.5, 0.9), LightEmission = 0.8,
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2), NumberSequenceKeypoint.new(1, 0.4) }) })
		end
		emitter(torso, TEX.sparks, Color3.fromRGB(255, 200, 80), { Rate = 6, Acceleration = Vector3.new(0, 3, 0) })
	elseif t == "Orbit" or t == "Gears" or t == "FloatingRocks" then
		emitter(torso, TEX.sparkle, c, { Rate = 24, Speed = NumberRange.new(2, 3), Lifetime = NumberRange.new(1.2, 2), Drag = 1.5,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 0.2) }) })
	elseif t == "Bubbles" then
		emitter(torso, TEX.glow, c, { Rate = 6, Speed = NumberRange.new(1, 2), Acceleration = Vector3.new(0, 2, 0),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 0.6) }) })
	elseif t == "Smoke" or t == "Mist" or t == "Afterimage" then
		emitter(attachment(root, Vector3.new(0, 0.5, 0)), TEX.smoke, c, { Rate = 8, Speed = NumberRange.new(0.3, 0.8),
			Lifetime = NumberRange.new(1, 1.6), LightEmission = 0.3,
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 5) }),
			Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) }) })
	elseif t == "Petals" then
		emitter(attachment(torso, Vector3.new(0, 2, 0)), TEX.sparkle, c, { Rate = 10, Acceleration = Vector3.new(0, -2, 0),
			Speed = NumberRange.new(0.5, 1.5), Lifetime = NumberRange.new(1.5, 2) })
	elseif t == "Halo" then
		local R, N = 0.85, 14
		for i = 0, N - 1 do
			local a = (i + 0.5) / N * math.pi * 2
			local seg = add("Halo", Vector3.new(2 * math.pi * R / N + 0.04, 0.14, 0.14), c, "Head",
				CFrame.new(math.cos(a) * R, H + 1.75, math.sin(a) * R) * CFrame.Angles(0, -(a + math.pi / 2), 0), Enum.Material.Neon)
			seg.CastShadow = false
		end
		emitter(torso, TEX.glow, c, { Rate = 6, Speed = NumberRange.new(0.3, 0.8), Lifetime = NumberRange.new(1.5, 2.5),
			Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 0) }) })
	end
	local light = Instance.new("PointLight")
	light.Color = c
	light.Range = 8 + rank
	light.Brightness = 1.1
	light.Parent = torso
end

---------------------------------------------------------------------------
-- Bảng tên: tên · rarity · 1 in X · $/s
---------------------------------------------------------------------------
local function tagLine(bb, name, y, h, color, text)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.Position = UDim2.new(0, 0, y, 0)
	t.Size = UDim2.new(1, 0, h, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = bb
	return t
end

local function nameTag(m, head, spec, rarityColor, info, offsetY)
	local bb = Instance.new("BillboardGui")
	bb.Name = "NameTag"
	bb.Adornee = head
	bb.Size = UDim2.new(0, 160, 0, 78)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.MaxDistance = 55
	bb.LightInfluence = 0
	tagLine(bb, "Mutation", 0, 0.16, WHITE, "") -- dành cho mutation (Golden / Diamond / Galaxy) sau này
	tagLine(bb, "Name", 0.16, 0.28, WHITE, spec.Name)
	tagLine(bb, "Rarity", 0.44, 0.2, rarityColor, string.upper(spec.Rarity))
	tagLine(bb, "Odds", 0.64, 0.18, Color3.fromRGB(255, 235, 140), "")
	tagLine(bb, "Income", 0.82, 0.18, Color3.fromRGB(120, 255, 120), "")
	bb.Parent = head
	BallerRig.SetInfo(m, info)
end

function BallerRig.SetInfo(model, info)
	local head = model:FindFirstChild("Head")
	local bb = head and head:FindFirstChild("NameTag")
	if not (bb and info) then
		return
	end
	if info.odds then
		bb.Odds.Text = info.odds
	end
	if info.income then
		bb.Income.Text = info.income
	end
end

---------------------------------------------------------------------------
-- Build
---------------------------------------------------------------------------
function BallerRig.Build(spec, rarityColor, info)
	-- Pipeline D: nhân vật đã có template R15 (server) dùng thân R15 chuẩn; còn lại dùng rig Part cũ
	local r15 = BallerR15.Build(spec)
	if r15 then
		nameTag(r15, r15.Head, spec, rarityColor, info, 2.4)
		return r15
	end
	local body = BODY[spec.Body or "Normal"] or BODY.Normal
	local s, tw, lw = body.s, body.tw, body.lw
	local m = Instance.new("Model")
	m.Name = spec.Name
	m:SetAttribute("Scale", s)
	m:SetAttribute("TW", tw)
	m:SetAttribute("LW", lw)
	m:SetAttribute("Face", spec.Face or "Smile")
	m:SetAttribute("Skin", spec.Skin)
	if spec.EyeGlow then
		m:SetAttribute("EyeGlow", spec.EyeGlow)
	end

	local function add(name, size, color, bone, localCF, material)
		-- phụ kiện trên thân / hông giãn theo bề ngang thân của preset (Slim / Bulky)
		if name == "Accessory" and (bone == "Torso" or bone == "Hips") then
			size = Vector3.new(size.X * tw, size.Y, size.Z)
			localCF = localCF - localCF.Position + Vector3.new(localCF.Position.X * tw, localCF.Position.Y, localCF.Position.Z)
		end
		return part(m, name, size, color, bone, localCF, material, s)
	end

	local root = add("Root", Vector3.new(2, 0.2, 1), WHITE, "Root", CFrame.new(0, 0.1, 0))
	root.Transparency = 1
	m.PrimaryPart = root

	local skin, jersey, trim = spec.Skin, spec.Jersey, spec.Trim
	local TW = TORSO_W * tw
	for _, side in ipairs({ "L", "R" }) do
		local sx = side == "L" and -1 or 1
		add("Thigh" .. side, Vector3.new(1.06 * lw, THIGH + 0.1, 1.06 * lw), spec.Shorts, "Thigh" .. side, CFrame.new(0, -THIGH / 2 + 0.05, 0))
		add("ShortsStripe", Vector3.new(0.06, THIGH, 0.45), trim, "Thigh" .. side, CFrame.new(sx * 0.54 * lw, -THIGH / 2 + 0.05, 0))
		add("Shin" .. side, Vector3.new(0.92 * lw, SHIN, 0.92 * lw), spec.Socks or skin, "Shin" .. side, CFrame.new(0, -SHIN / 2, 0))
		add("Shoe" .. side, Vector3.new(1.12 * lw, 0.45, 1.5), spec.Shoes, "Foot" .. side, CFrame.new(0, 0.2, -0.17))
		add("Sole" .. side, Vector3.new(1.16 * lw, 0.14, 1.56), WHITE, "Foot" .. side, CFrame.new(0, -0.03, -0.17))
		add("UpperArm" .. side, Vector3.new(0.95 * lw, UPPER, 0.95 * lw), spec.Sleeve or skin, "UpperArm" .. side, CFrame.new(0, -UPPER / 2, 0))
		add("Forearm" .. side, Vector3.new(0.9 * lw, FORE, 0.9 * lw), spec.Sleeve or skin, "Forearm" .. side, CFrame.new(0, -FORE / 2, 0))
		if spec.Wristband then
			add("Wristband", Vector3.new(0.96 * lw, 0.25, 0.96 * lw), spec.Wristband, "Forearm" .. side, CFrame.new(0, -FORE + 0.25, 0))
		end
	end
	add("Waistband", Vector3.new(TW + 0.04, 0.26, 1.1), trim, "Hips", CFrame.new(0, 0.05, 0))
	local torso = add("Torso", Vector3.new(TW, TORSO_H, 1.05), jersey, "Torso", CFrame.new(0, 0, 0))
	add("Collar", Vector3.new(0.95, 0.14, 1.08), trim, "Torso", CFrame.new(0, TORSO_H / 2 - 0.05, 0))
	add("ArmholeL", Vector3.new(0.14, 0.7, 1.08), trim, "Torso", CFrame.new(-TW / 2 + 0.05, TORSO_H / 2 - 0.4, 0))
	add("ArmholeR", Vector3.new(0.14, 0.7, 1.08), trim, "Torso", CFrame.new(TW / 2 - 0.05, TORSO_H / 2 - 0.4, 0))
	add("JerseyHem", Vector3.new(TW + 0.02, 0.14, 1.08), trim, "Torso", CFrame.new(0, -TORSO_H / 2 + 0.1, 0))
	if (spec.Number or 0) > 0 then
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
			local g = surfaceGui(torso, face, 60)
			local num = glyph(g, tostring(spec.Number), 0.5, 0.52, 0.6, 0, trim)
			num.TextStrokeTransparency = 0
			num.TextStrokeColor3 = WHITE
		end
	end

	local head = add("Head", Vector3.new(HEAD, HEAD * 0.95, HEAD), skin, "Head", CFrame.new(0, 0, 0))
	BallerRig.SetFace(m, spec.Face or "Smile")
	if spec.HairStyle and HAIR[spec.HairStyle] then
		HAIR[spec.HairStyle](add, spec.Hair, spec.Hair2)
	end
	for _, acc in ipairs(spec.Accessories or {}) do
		if ACC[acc] then
			ACC[acc](add, spec.AccessoryColor)
		end
	end

	nameTag(m, head, spec, rarityColor, info, 3.1 * s)

	if spec.Fx then
		addAura(m, add, spec.Fx, spec.Rarity, {
			Torso = torso, Root = root,
			ForearmL = m:FindFirstChild("ForearmL"), ForearmR = m:FindFirstChild("ForearmR"),
			ShoeL = m:FindFirstChild("ShoeL"), ShoeR = m:FindFirstChild("ShoeR"),
		})
	end
	return m
end

function BallerRig.SetFace(model, faceName)
	if isR15(model) then
		return BallerR15.SetFace(model, faceName) -- đổi decal mặt (bộ biểu cảm trong Catalog look.faces)
	end
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local old = head:FindFirstChild("Gui")
	if old then
		old:Destroy()
	end
	local g = surfaceGui(head, Enum.NormalId.Front, 100)
	local glow = model:GetAttribute("EyeGlow")
	if glow then
		g.LightInfluence = 0
	end
	EYE_GLOW = glow
	local draw = FACES[faceName] or FACES.Smile
	draw(g, model:GetAttribute("Skin") or Color3.new(1, 0.8, 0.6))
	EYE_GLOW = nil
end

---------------------------------------------------------------------------
-- Tư thế
---------------------------------------------------------------------------
local function bones(model, pose)
	local base = model:GetAttribute("BaseCF")
	if not base then
		return nil
	end
	local s = model:GetAttribute("Scale") or 1
	local tw = model:GetAttribute("TW") or 1
	local lw = model:GetAttribute("LW") or 1
	pose = pose or BallerRig.REST
	local function T(x, y, z)
		return CFrame.new(x * s, y * s, z * s)
	end
	local crouch = math.clamp(pose.crouch or 0, 0, 0.9)
	-- cùng tham số với rig R15 (BallerR15 solve): turn, slide, back, waist, waistPitch, headYaw, split, tuck, armIn
	local root = base * T(0, pose.jump or 0, pose.slide or 0) * CFrame.Angles(0, pose.turn or 0, 0)
	local hips = root * T(0, HIP_Y - crouch, 0) * CFrame.Angles(math.rad(-8) * crouch + (pose.back or 0), 0, -(pose.lean or 0))
	local upperBody = hips * CFrame.Angles(pose.waistPitch or 0, pose.waist or 0, 0)
	local b = { Root = root, Hips = hips }
	b.Torso = upperBody * T(0, TORSO_H / 2 + 0.1, 0)
	b.Head = upperBody * T(0, TORSO_H + 0.1 + HEAD * 0.48, 0) * CFrame.Angles(pose.head or 0, pose.headYaw or 0, 0)
	local tuck, split = pose.tuck or 0, pose.split or 0
	local legLen = THIGH + SHIN
	local theta = math.acos(math.clamp((legLen - crouch) / legLen, -1, 1))
	local shoulderX = TORSO_W * tw / 2 + 0.5 * lw
	for _, side in ipairs({ "L", "R" }) do
		local sx = side == "L" and -1 or 1
		local sign = side == "L" and 1 or -1 -- split > 0: chân trái bước lên trước
		local thigh = root * T(sx * HIP_X * lw, HIP_Y - crouch, 0) * CFrame.Angles(theta + tuck + sign * split, 0, 0)
		local shin = thigh * T(0, -THIGH, 0) * CFrame.Angles(-2 * theta - 1.6 * (tuck + math.max(sign * split, 0)), 0, 0)
		b["Thigh" .. side] = thigh
		b["Shin" .. side] = shin
		b["Foot" .. side] = CFrame.new((shin * T(0, -SHIN, 0)).Position) * (root - root.Position)
		local spread = side == "L" and -(pose.armSpreadL or 0) or (pose.armSpreadR or 0)
		local shoulder = upperBody * T(sx * shoulderX, TORSO_H - 0.1, 0)
		local armIn = side == "L" and -(pose.armInL or 0) or (pose.armInR or 0)
		local upper = shoulder * CFrame.Angles((side == "L" and pose.armL or pose.armR) or 0, armIn, -spread)
		local fore = upper * T(0, -UPPER, 0) * CFrame.Angles(side == "L" and (pose.elbowL or 0) or (pose.elbowR or 0), 0, 0)
		b["UpperArm" .. side] = upper
		b["Forearm" .. side] = fore
		b["Hand" .. side] = fore * T(0, -FORE - 0.1, 0)
	end
	return b
end

function BallerRig.Pose(model, pose)
	if isR15(model) then
		return BallerR15.Pose(model, pose)
	end
	local b = bones(model, pose)
	if not b then
		return
	end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			local bone = b[p:GetAttribute("Bone")]
			if bone then
				p.CFrame = bone * p:GetAttribute("Local")
			end
		end
	end
end

function BallerRig.Place(model, baseCFrame)
	if isR15(model) then
		return BallerR15.Place(model, baseCFrame)
	end
	model:SetAttribute("BaseCF", baseCFrame)
	BallerRig.Pose(model, BallerRig.REST)
end

function BallerRig.Hand(model, side, pose)
	if isR15(model) then
		return BallerR15.Hand(model, side, pose)
	end
	local b = bones(model, pose)
	return b and b[side < 0 and "HandL" or "HandR"].Position
end

function BallerRig.BothHands(model, pose)
	if isR15(model) then
		return BallerR15.BothHands(model, pose)
	end
	local b = bones(model, pose)
	local mid = (b.HandL.Position + b.HandR.Position) / 2
	return mid + b.Root.LookVector * 0.5 * (model:GetAttribute("Scale") or 1)
end

function BallerRig.BouncePoint(model, forward)
	local base = model:GetAttribute("BaseCF")
	return (base * CFrame.new(0, 0.75, -(forward or 0.35))).Position
end

return BallerRig
