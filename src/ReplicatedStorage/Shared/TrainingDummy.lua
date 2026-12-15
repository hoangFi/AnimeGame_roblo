--[[
	TrainingDummy (PROTOTYPE, Config/Combat): hình nộm tập võ bằng Part (không cần upload asset).
	  Build(rootCFrame, scale) -> Model   (server) rootCFrame = điểm giữa đế, chạm sàn, mặt trước (-Z) nhìn về NPC
	  Hit(model, strength, opts)          (client) rung / ngửa ra sau như lò xo; opts.spin = xoay 1 vòng (K.O.)
	  HitPoint(model)                     (client) điểm đòn trúng: giữa hồng tâm trước ngực
	Model chỉ dời ở client (server giữ nguyên vị trí): mỗi client tự rung bản của mình.
]]

local RunService = game:GetService("RunService")

local TrainingDummy = {}

local WOOD = Color3.fromRGB(122, 84, 52)
local WOOD_DARK = Color3.fromRGB(86, 58, 36)
local BURLAP = Color3.fromRGB(201, 170, 118)
local ROPE = Color3.fromRGB(150, 112, 66)
local RED = Color3.fromRGB(206, 52, 46)
local WHITE = Color3.fromRGB(245, 240, 228)

local UPRIGHT = CFrame.Angles(0, 0, math.pi / 2) -- trục Cylinder (X) dựng đứng
local FACING = CFrame.Angles(0, math.pi / 2, 0) -- trục Cylinder (X) hướng ra trước (-Z)

local function part(model, name, shape, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = model
	return p
end

-- Mau than/day/dau theo theme san (Theme trong Config/StationStyles). Theme khong co trong bang -> hinh nom bao bo goc.
local BODY = {
	LeafForest = { body = Color3.fromRGB(176, 122, 70), band = Color3.fromRGB(226, 190, 128), head = Color3.fromRGB(184, 130, 76), mat = Enum.Material.Wood },
	PirateDeck = { body = Color3.fromRGB(160, 92, 44), band = Color3.fromRGB(96, 98, 104), head = BURLAP, mat = Enum.Material.WoodPlanks },
}

function TrainingDummy.Build(root, s, theme)
	s = s or 1
	local look = BODY[theme] or {}
	local m = Instance.new("Model")
	m.Name = "TrainingDummy"
	local function at(x, y, z)
		return root * CFrame.new(x * s, y * s, z * s)
	end
	local cyl, ball, block = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
	local base = part(m, "Base", cyl, Vector3.new(0.45, 3, 3) * s, at(0, 0.225, 0) * UPRIGHT, WOOD_DARK, Enum.Material.Wood)
	base.CanCollide = true
	part(m, "Post", cyl, Vector3.new(1.6, 0.5, 0.5) * s, at(0, 1.2, 0) * UPRIGHT, WOOD, Enum.Material.Wood)
	local body = part(m, "Body", cyl, Vector3.new(2.3, 1.7, 1.7) * s, at(0, 3.0, 0) * UPRIGHT, look.body or BURLAP, look.mat or Enum.Material.Fabric)
	body.CanCollide = true
	for _, y in ipairs({ 2.08, 3.92 }) do
		part(m, "Band", cyl, Vector3.new(0.2, 1.76, 1.76) * s, at(0, y, 0) * UPRIGHT, look.band or ROPE, theme == "PirateDeck" and Enum.Material.Metal or Enum.Material.Fabric)
	end
	-- xa ngang lam tay, hai dau boc nem
	part(m, "Arms", cyl, Vector3.new(3.4, 0.32, 0.32) * s, at(0, 3.55, 0), WOOD, Enum.Material.Wood)
	for _, x in ipairs({ -1.75, 1.75 }) do
		part(m, "Pad", ball, Vector3.new(0.62, 0.62, 0.62) * s, at(x, 3.55, 0), look.body or BURLAP, look.mat or Enum.Material.Fabric)
	end
	part(m, "Neck", cyl, Vector3.new(0.35, 0.9, 0.9) * s, at(0, 4.3, 0) * UPRIGHT, look.band or ROPE, Enum.Material.Fabric)
	local head = part(m, "Head", ball, Vector3.new(1.35, 1.35, 1.35) * s, at(0, 4.95, 0), look.head or BURLAP, look.mat or Enum.Material.Fabric)
	-- mat chu X bang chi khau
	for _, x in ipairs({ -0.24, 0.24 }) do
		for _, r in ipairs({ 0.7, -0.7 }) do
			part(m, "Stitch", block, Vector3.new(0.05, 0.26, 0.05) * s, at(x, 5.05, -0.62) * CFrame.Angles(0, 0, r), WOOD_DARK)
		end
	end
	-- trang phuc theo anime cua san; front = ban kinh lop ngoai cung truoc nguc (de hong tam khong bi che)
	local front = 0.85
	local costume = TrainingDummy.Costumes[theme]
	if costume then
		front = costume(m, at, s) or front
	end
	-- hong tam truoc nguc (3 vong)
	for i, d in ipairs({ { 1.05, RED }, { 0.7, WHITE }, { 0.32, RED } }) do
		part(m, "Target", cyl, Vector3.new(0.05, d[1], d[1]) * s, at(0, 3.1, -front - i * 0.02) * FACING, d[2])
	end
	m.PrimaryPart = base
	m:SetAttribute("RootCF", root)
	m:SetAttribute("Scale", s)
	m:SetAttribute("Theme", theme or "")
	head:SetAttribute("Top", true)
	return m
end

---------------------------------------------------------------------------
-- Trang phuc 10 san anime (docs/reference/anime_dummies/dummies_v2.png). Chi goi khong khi, khong bieu tuong/chu.
-- Moi ham: (model, at, s) -> ban kinh lop ngoai truoc nguc
---------------------------------------------------------------------------
local function P(m, name, shape, size, cf, color, mat)
	return part(m, name, shape, size, cf, color, mat)
end
local CYL, BALL, BLOCK = Enum.PartType.Cylinder, Enum.PartType.Ball, Enum.PartType.Block
local M = Enum.Material
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end

TrainingDummy.Costumes = {
	-- 01 vo si (Dragon Ball): ao vo cam, ao trong + dai + bang co tay xanh, toc rom dung, da vun lo lung
	Namek = function(m, at, s)
		local ORANGE, BLUE, STRAW = rgb(240, 134, 38), rgb(46, 74, 186), rgb(232, 190, 104)
		P(m, "GiUnder", CYL, Vector3.new(0.5, 1.74, 1.74) * s, at(0, 3.85, 0) * UPRIGHT, BLUE, M.Fabric)
		P(m, "Gi", CYL, Vector3.new(1.95, 1.84, 1.84) * s, at(0, 2.75, 0) * UPRIGHT, ORANGE, M.Fabric)
		for _, sx in ipairs({ -1, 1 }) do
			-- 2 vat ao cheo chu V truoc nguc
			P(m, "GiLapel", BLOCK, Vector3.new(0.34, 1.2, 0.08) * s, at(sx * 0.32, 3.6, -0.9) * CFrame.Angles(0, 0, sx * 0.45), ORANGE, M.Fabric)
			P(m, "GiSleeve", CYL, Vector3.new(0.75, 0.7, 0.7) * s, at(sx * 0.95, 3.55, 0), ORANGE, M.Fabric)
			P(m, "Wristband", CYL, Vector3.new(0.3, 0.68, 0.68) * s, at(sx * 1.45, 3.55, 0), BLUE, M.Fabric)
		end
		P(m, "Sash", CYL, Vector3.new(0.34, 1.92, 1.92) * s, at(0, 2.2, 0) * UPRIGHT, BLUE, M.Fabric)
		P(m, "SashKnot", BALL, Vector3.new(0.42, 0.42, 0.3) * s, at(0, 2.2, -0.98), BLUE, M.Fabric)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, "SashTail", BLOCK, Vector3.new(0.22, 0.7, 0.06) * s, at(sx * 0.14, 1.82, -0.98) * CFrame.Angles(0, 0, sx * 0.25), BLUE, M.Fabric)
		end
		-- toc rom dung: cac la nhon toa ra tu dinh dau
		for i = 0, 8 do
			local a = i * (2 * math.pi / 9)
			local tilt = 0.55 + (i % 2) * 0.25
			P(m, "StrawSpike", BLOCK, Vector3.new(0.26, 0.95 + (i % 3) * 0.2, 0.26) * s,
				at(0, 5.45, 0) * CFrame.Angles(0, a, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(0, 0.38 * s, 0), STRAW, M.Fabric)
		end
		P(m, "StrawSpike", BLOCK, Vector3.new(0.3, 1.1, 0.3) * s, at(0, 5.85, 0.05), STRAW, M.Fabric)
		for i, r in ipairs({ { -1.6, 1.4, -0.3, 0.45 }, { 1.7, 2.1, 0.2, 0.38 }, { -1.3, 0.9, 0.7, 0.3 }, { 1.4, 0.75, -0.6, 0.26 } }) do
			P(m, "FloatRock", BLOCK, Vector3.new(r[4], r[4] * 0.8, r[4]) * s, at(r[1], r[2], r[3]) * CFrame.Angles(i, i * 0.7, 0), rgb(150, 140, 150), M.Slate)
		end
		return 0.95
	end,
	-- 02 ninja (Naruto): khuc go quan day, bang tran kim loai tron, 2 phi tieu cam
	LeafForest = function(m, at, s)
		local ROPE_L, CLOTH, METAL, DARK = rgb(226, 190, 128), rgb(54, 56, 66), rgb(176, 180, 190), rgb(70, 72, 80)
		for _, y in ipairs({ 2.5, 3.5 }) do
			P(m, "Rope", CYL, Vector3.new(0.18, 1.78, 1.78) * s, at(0, y, 0) * UPRIGHT, ROPE_L, M.Fabric)
		end
		for _, x in ipairs({ -1.2, 1.2 }) do
			P(m, "ArmRope", CYL, Vector3.new(0.34, 0.42, 0.42) * s, at(x, 3.55, 0), ROPE_L, M.Fabric)
		end
		P(m, "Headband", CYL, Vector3.new(0.3, 1.38, 1.38) * s, at(0, 5.28, 0) * UPRIGHT, CLOTH, M.Fabric)
		P(m, "HeadPlate", BLOCK, Vector3.new(0.82, 0.3, 0.08) * s, at(0, 5.28, -0.66), METAL, M.Metal)
		for i, r in ipairs({ 0.35, -0.15 }) do
			P(m, "BandTail", BLOCK, Vector3.new(0.18, 0.06, 0.95) * s, at(0.25 * i - 0.1, 5.2 - i * 0.12, 1.05) * CFrame.Angles(0.5, r, 0), CLOTH, M.Fabric)
		end
		-- phi tieu cam cheo vao than
		for _, k in ipairs({ { 0.62, 2.7, -0.55, 0.7 }, { -0.66, 3.35, -0.5, -0.6 } }) do
			local cf = at(k[1], k[2], k[3]) * CFrame.Angles(0, k[4], 0) * CFrame.Angles(0, 0, 0.25)
			P(m, "KunaiBlade", BLOCK, Vector3.new(0.12, 0.2, 0.55) * s, cf * CFrame.new(0, 0, 0.1 * s), METAL, M.Metal)
			P(m, "KunaiGrip", CYL, Vector3.new(0.4, 0.1, 0.1) * s, cf * CFrame.new(0, 0, -0.35 * s) * CFrame.Angles(0, math.pi / 2, 0), DARK, M.Fabric)
			P(m, "KunaiRing", CYL, Vector3.new(0.04, 0.2, 0.2) * s, cf * CFrame.new(0, 0, -0.62 * s) * CFrame.Angles(0, 0, math.pi / 2), DARK, M.Metal)
		end
		return 0.85
	end,
	-- 03 hai tac (One Piece): than thung ruou dai sat, khan do, bit mat, xu vang duoi de
	PirateDeck = function(m, at, s)
		local RED_B, BLACK, GOLD, IRON = rgb(208, 46, 44), rgb(32, 30, 34), rgb(244, 190, 52), rgb(96, 98, 104)
		P(m, "BarrelBulge", CYL, Vector3.new(0.9, 1.86, 1.86) * s, at(0, 3.0, 0) * UPRIGHT, rgb(150, 86, 40), M.WoodPlanks)
		for _, y in ipairs({ 2.55, 3.45 }) do
			P(m, "Hoop", CYL, Vector3.new(0.14, 1.9, 1.9) * s, at(0, y, 0) * UPRIGHT, IRON, M.Metal)
		end
		P(m, "Bandana", BALL, Vector3.new(1.42, 0.95, 1.42) * s, at(0, 5.22, 0.04), RED_B, M.Fabric)
		P(m, "BandanaKnot", BALL, Vector3.new(0.38, 0.38, 0.38) * s, at(0.3, 5.15, 0.68), RED_B, M.Fabric)
		for i, r in ipairs({ 0.5, -0.1 }) do
			P(m, "BandanaTail", BLOCK, Vector3.new(0.3, 0.06, 0.6) * s, at(0.3 + i * 0.12, 5.0 - i * 0.1, 0.95) * CFrame.Angles(0.6, r, 0), RED_B, M.Fabric)
		end
		P(m, "EyePatch", CYL, Vector3.new(0.05, 0.42, 0.42) * s, at(0.24, 5.05, -0.66) * FACING, BLACK, M.SmoothPlastic)
		P(m, "PatchStrap", CYL, Vector3.new(0.08, 1.37, 1.37) * s, at(0, 5.12, 0) * CFrame.Angles(0, 0, math.pi / 2 + 0.35), BLACK, M.Fabric)
		for i, c in ipairs({ { 0.9, -0.6 }, { 1.05, -0.25 }, { 0.75, -0.95 }, { -0.95, -0.7 } }) do
			P(m, "Coin", CYL, Vector3.new(0.08 + (i % 2) * 0.08, 0.42, 0.42) * s, at(c[1], 0.5 + (i % 2) * 0.04, c[2]) * UPRIGHT, GOLD, M.Metal)
		end
		return 0.95
	end,
	-- 04 tho san quy (Demon Slayer): haori tim than tron co co trang, dai trang, mat na quy do co sung, canh tu dang
	WisteriaNight = function(m, at, s)
		local INDIGO, INDIGO_D, WHITE_C, ONI, HORN = rgb(64, 52, 112), rgb(46, 38, 84), rgb(240, 236, 228), rgb(206, 48, 42), rgb(240, 226, 196)
		local PURPLE, PURPLE_L, TWIG = rgb(160, 100, 220), rgb(201, 149, 242), rgb(92, 62, 48)
		P(m, "Haori", CYL, Vector3.new(2.05, 1.86, 1.86) * s, at(0, 2.85, 0) * UPRIGHT, INDIGO, M.Fabric)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, "Collar", BLOCK, Vector3.new(0.26, 1.35, 0.08) * s, at(sx * 0.28, 3.4, -0.93) * CFrame.Angles(0, 0, sx * 0.38), WHITE_C, M.Fabric)
			P(m, "Sleeve", BLOCK, Vector3.new(0.9, 1.25, 0.95) * s, at(sx * 1.15, 3.05, 0), INDIGO_D, M.Fabric)
		end
		P(m, "Belt", CYL, Vector3.new(0.3, 1.9, 1.9) * s, at(0, 2.2, 0) * UPRIGHT, WHITE_C, M.Fabric)
		-- mat na quy deo lech sang ben phai dau
		local mask = at(0.5, 5.05, -0.38) * CFrame.Angles(0, -0.75, 0)
		P(m, "OniMask", BALL, Vector3.new(0.85, 1.0, 0.45) * s, mask, ONI, M.SmoothPlastic)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, "OniHorn", CYL, Vector3.new(0.5, 0.14, 0.14) * s, mask * CFrame.new(sx * 0.24 * s, 0.55 * s, 0) * CFrame.Angles(0, 0, math.pi / 2 - sx * 0.35), HORN, M.SmoothPlastic)
			P(m, "OniEye", BLOCK, Vector3.new(0.2, 0.07, 0.05) * s, mask * CFrame.new(sx * 0.18 * s, 0.1 * s, -0.22 * s) * CFrame.Angles(0, 0, sx * 0.3), rgb(40, 20, 20), M.SmoothPlastic)
		end
		P(m, "OniMouth", BLOCK, Vector3.new(0.4, 0.08, 0.05) * s, mask * CFrame.new(0, -0.25 * s, -0.22 * s), rgb(250, 244, 230), M.SmoothPlastic)
		-- canh tu dang cam sau dau ben trai
		P(m, "Twig", CYL, Vector3.new(1.3, 0.12, 0.12) * s, at(-0.7, 5.6, 0.1) * CFrame.Angles(0, 0.3, 0.5), TWIG, M.Wood)
		for i = 0, 5 do
			local x, z = -1.0 - (i % 3) * 0.22, 0.05 + math.floor(i / 3) * 0.3
			for q = 0, 2 do
				P(m, "WisteriaBud", BALL, Vector3.new(0.3 - q * 0.06, 0.3 - q * 0.06, 0.3 - q * 0.06) * s, at(x, 5.6 - (i % 3) * 0.1 - q * 0.24, z), q % 2 == 0 and PURPLE or PURPLE_L, M.SmoothPlastic)
			end
		end
		return 0.95
	end,
}

function TrainingDummy.HitPoint(model)
	local root = model:GetAttribute("RootCF")
	local s = model:GetAttribute("Scale") or 1
	local hh = model:GetAttribute("HitHeight") -- phản diện (VillainLanes): ngực ở độ cao này, trước mặt một chút
	if hh then
		return root.Position + Vector3.new(0, hh, 0) + root.LookVector * 0.7 * s
	end
	local body = model:FindFirstChild("Body")
	if body then
		local front = root.LookVector
		return body.Position + Vector3.new(0, 0.1 * s, 0) + front * 0.9 * s
	end
	return root.Position + Vector3.new(0, 3 * s, 0)
end

---------------------------------------------------------------------------
-- Rung khi trúng đòn (client)
---------------------------------------------------------------------------
local OMEGA, DAMP = 17, 5.5
local states = setmetatable({}, { __mode = "k" })

local function step(model, st)
	local now = os.clock()
	local tilt, roll, yaw, alive = 0, 0, 0, false
	for i = #st.impulses, 1, -1 do
		local imp = st.impulses[i]
		local t = now - imp.t0
		if t > 1.6 then
			table.remove(st.impulses, i)
		else
			alive = true
			local k = math.sin(OMEGA * t) * math.exp(-DAMP * t)
			tilt += imp.a * k
			roll += imp.r * k
			if imp.spin then
				local u = math.clamp(t / 0.75, 0, 1)
				yaw += imp.spin * (1 - (1 - u) ^ 3)
			end
		end
	end
	local rot = CFrame.Angles(0, yaw, 0) * CFrame.Angles(tilt, 0, roll)
	local pivot = st.pivot
	local m = pivot * rot * pivot:Inverse()
	for p, cf in pairs(st.rest) do
		if p.Parent then
			p.CFrame = m * cf
		end
	end
	if not alive then
		for p, cf in pairs(st.rest) do
			if p.Parent then
				p.CFrame = cf
			end
		end
		st.conn:Disconnect()
		st.conn = nil
	end
end

-- strength ~ góc ngửa tối đa (rad). opts.spin: số vòng xoay (K.O.), opts.side: nghiêng trái/phải (-1..1)
function TrainingDummy.Hit(model, strength, opts)
	opts = opts or {}
	local st = states[model]
	if not st then
		local root = model:GetAttribute("RootCF")
		local s = model:GetAttribute("Scale") or 1
		if not root then
			return
		end
		st = { impulses = {}, rest = {}, pivot = root * CFrame.new(0, 0.45 * s, 0) }
		for _, d in ipairs(model:GetDescendants()) do
			if d:IsA("BasePart") and d.Name ~= "Base" then
				st.rest[d] = d.CFrame
			end
		end
		states[model] = st
	end
	table.insert(st.impulses, {
		t0 = os.clock(),
		a = strength,
		r = strength * 0.35 * (opts.side or (math.random() * 2 - 1)),
		spin = opts.spin and opts.spin * 2 * math.pi or nil,
	})
	if not st.conn then
		st.conn = RunService.RenderStepped:Connect(function()
			step(model, st)
		end)
	end
end

return TrainingDummy
