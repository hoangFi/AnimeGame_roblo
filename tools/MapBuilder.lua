--[[
	Hustle for a Better Life — Map Builder v0.3 - ten private shooting lanes per plot

	CÁCH CHẠY: Roblox Studio > Window > Script > Run Script > chọn file này.
	Chạy lại bao nhiêu lần cũng được: script xoá Map / PlayerPlots / SocialHub cũ rồi dựng lại.

	Bố cục (nhìn từ trên xuống, X = trái/phải, Z = trên/dưới):
	  - Thung lũng chữ nhật, vách đá bao quanh.
	  - 4 plot cột trái (Plot_1..4) + 4 plot cột phải (Plot_5..8), 10 lanes, Coach and Ball Upgrade inside each plot.
	  - Trung tâm (Social Hub): sân bóng lớn, leaderboard, spawn, các quầy, ô dự trữ.

	Mỗi plot có sẵn các điểm cho code gameplay:
	  Plot_N (Model, attributes: PlotId, Side, OwnerUserId)
	    Ground (PrimaryPart) · OwnerSpawn · OwnerSign
	    Hoop > Rim (vị trí vành rổ) · Hoop > Net (các sợi lưới)
	    ThrowSpots > Spot_1..4 (vô hình; attributes: DistanceIndex, Label, DistanceFromRim)
	    Slots > Slot_1..10 (each pad references its own hoop; attributes: SlotIndex, Locked)
]]

local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")

------------------------------------------------------------------------
-- CONFIG (đơn vị: stud). Sửa ở đây rồi chạy lại để thử kích thước khác.
------------------------------------------------------------------------
local C = {
	PLOT_W = 120,           -- bề ngang 1 plot (dọc theo cột, trục Z)
	PLOT_D = 150,           -- chiều sâu 1 plot (từ vách vào giữa, trục X)
	PLOT_GAP = 16,          -- khe giữa 2 plot
	PLOTS_PER_SIDE = 4,
	WALK_W = 16,            -- vỉa hè trước mỗi dãy plot
	PLAZA_W = 320,          -- bề ngang khu trung tâm (trục X)
	VALLEY_L = 640,         -- chiều dài thung lũng (trục Z)
	HOUSE_SCALE = 1.6,      -- phóng to nhà cho cân với plot lớn
	-- Slot NPC xếp thành 2 vòng cung quanh rổ (bán kính, góc độ; 0° = hướng ra trung tâm)
	SLOT_ARCS = {
		{ radius = 20, angles = { -60, -25, 25, 60 } },
		{ radius = 34, angles = { -70, -45, -20, 20, 45, 70 } },
	},
	THROW_DISTANCES = {     -- vị trí đứng ném của người chơi (vô hình), tính từ vành rổ
		{ label = "FREE THROW", dist = 14 },
		{ label = "3PT", dist = 26 },
		{ label = "HALF COURT", dist = 40 },
		{ label = "DEEP", dist = 56 },
	},
	REMOVE_DEFAULT_BASEPLATE = true, -- xoá "Baseplate" và "SpawnLocation" của template mặc định
	SEED = 42,
}

local HALF_X = C.PLAZA_W / 2 + C.WALK_W + C.PLOT_D -- 326
local HALF_Z = C.VALLEY_L / 2                      -- 320
local PLOT_PITCH = C.PLOT_W + C.PLOT_GAP

-- Toạ độ Z của các khe giữa 2 plot (nơi đặt cột điện, lối đi)
local function gapZs()
	local zs = {}
	for i = 1, C.PLOTS_PER_SIDE - 1 do
		zs[#zs + 1] = (i - C.PLOTS_PER_SIDE / 2) * PLOT_PITCH
	end
	return zs
end

------------------------------------------------------------------------
-- PALETTE (màu sáng, bão hoà kiểu Roblox)
------------------------------------------------------------------------
local RGB = Color3.fromRGB
local COL = {
	grass = RGB(131, 202, 80),
	grassDark = RGB(92, 184, 64),
	yard = RGB(124, 196, 82),
	dirt = RGB(176, 130, 88),
	cliff = RGB(150, 102, 64),
	cliffDark = RGB(128, 86, 54),
	cliffLight = RGB(163, 113, 72),
	pine = RGB(56, 140, 70),
	pineDark = RGB(44, 120, 60),
	flowers = { RGB(255, 90, 90), RGB(255, 230, 80), RGB(250, 250, 250), RGB(255, 140, 200), RGB(140, 170, 255) },
	rock = RGB(120, 124, 132),
	sidewalk = RGB(205, 205, 198),
	plaza = RGB(214, 210, 198),
	path = RGB(196, 190, 176),
	concrete = RGB(172, 172, 166),
	asphalt = RGB(65, 70, 77),
	asphaltDark = RGB(60, 65, 72),
	crack = RGB(120, 120, 116),
	paint = RGB(176, 108, 80),
	line = RGB(236, 228, 205),
	courtBlue = RGB(62, 128, 230),
	courtOrange = RGB(245, 150, 60),
	roof = RGB(66, 70, 78),
	trim = RGB(245, 245, 240),
	door = RGB(120, 84, 60),
	window = RGB(150, 205, 240),
	wood = RGB(110, 78, 52),
	fence = RGB(52, 62, 70),
	metal = RGB(60, 62, 68),
	rim = RGB(255, 110, 40),
	slot = RGB(255, 214, 64),
	slotLocked = RGB(150, 150, 150),
	leaf = { RGB(84, 176, 60), RGB(70, 160, 52), RGB(104, 194, 72) },
	siding = { RGB(142, 175, 164), RGB(205, 196, 176), RGB(176, 160, 132), RGB(150, 170, 190) }, -- sơn phai (Broke Life)
	cardboard = RGB(196, 154, 100),
	bulb = RGB(255, 226, 150),
	red = RGB(230, 60, 60),
	blue = RGB(60, 120, 230),
	green = RGB(70, 180, 90),
	white = RGB(250, 250, 250),
	yellow = RGB(255, 205, 60),
}

local M = Enum.Material
local rng = Random.new(C.SEED)

------------------------------------------------------------------------
-- HELPERS
------------------------------------------------------------------------
local function newPart(parent, name, size, cf, color, material, opts)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or M.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts then
		for k, v in pairs(opts) do
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Part có núm (stud) trên mặt trên — dùng cho cỏ, vách, mái
local function studPart(parent, name, size, cf, color)
	return newPart(parent, name, size, cf, color, M.Plastic, { TopSurface = Enum.SurfaceType.Studs })
end

local function newWedge(parent, name, size, cf, color, material)
	local w = Instance.new("WedgePart")
	w.Name = name
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = material or M.SmoothPlastic
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Parent = parent
	return w
end

-- Cột trụ đứng (Cylinder trong Roblox nằm theo trục X nên phải xoay)
local function vCylinder(parent, name, height, diameter, baseCF, color, material)
	return newPart(parent, name, Vector3.new(height, diameter, diameter),
		baseCF * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		color, material, { Shape = Enum.PartType.Cylinder })
end

local function folder(parent, name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function model(parent, name)
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

local function addLabel(part, face, text, textColor, bgColor)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bgColor and 0 or 1
	if bgColor then
		t.BackgroundColor3 = bgColor
	end
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = textColor or COL.white
	t.TextStrokeTransparency = 0
	t.TextStrokeColor3 = RGB(30, 30, 30)
	t.Parent = g
	g.Parent = part
	return t
end

-- Cây khối: thân + 2-3 khối lá
local function blockyTree(parent, pos, scale)
	scale = scale or 1
	local m = model(parent, "Tree")
	local trunkH = 8 * scale
	local tw = 2 * math.sqrt(scale)
	newPart(m, "Trunk", Vector3.new(tw, trunkH, tw),
		CFrame.new(pos + Vector3.new(0, trunkH / 2, 0)), COL.wood, M.Wood)
	local top = pos + Vector3.new(0, trunkH, 0)
	local n = rng:NextInteger(2, 3)
	for i = 1, n do
		local s = rng:NextNumber(6, 9) * scale
		local off = Vector3.new(rng:NextNumber(-2, 2), (i - 1) * 3 * scale + s / 3, rng:NextNumber(-2, 2))
		local leaf = studPart(m, "Leaves", Vector3.new(s, s * 0.8, s),
			CFrame.new(top + off) * CFrame.Angles(0, math.rad(rng:NextInteger(0, 45)), 0),
			COL.leaf[rng:NextInteger(1, #COL.leaf)])
		leaf.CastShadow = true
	end
	return m
end

-- Hàng rào lưới B40 giữa 2 điểm (world), cao 5
local function fenceLine(parent, a, b)
	local len = (b - a).Magnitude
	local n = math.max(1, math.ceil(len / 10))
	for i = 0, n do
		local p = a:Lerp(b, i / n)
		vCylinder(parent, "FencePost", 5.4, 0.4, CFrame.new(p), COL.metal, M.Metal)
	end
	local mid = (a + b) / 2
	local look = CFrame.lookAt(mid, b)
	newPart(parent, "FenceMesh", Vector3.new(0.15, 4.6, len), look * CFrame.new(0, 2.6, 0),
		COL.fence, M.DiamondPlate, { Transparency = 0.55, CastShadow = false })
	newPart(parent, "FenceRail", Vector3.new(0.3, 0.3, len), look * CFrame.new(0, 5.2, 0), COL.metal, M.Metal)
end

-- Rổ bóng: baseCF đặt ở chân trụ, LookVector = hướng người ném đứng
local function buildHoop(parent, baseCF)
	local m = model(parent, "Hoop")
	vCylinder(m, "Pole", 12, 0.8, baseCF, COL.metal, M.Metal)
	newPart(m, "Arm", Vector3.new(0.6, 0.6, 2.4), baseCF * CFrame.new(0, 11.5, -1.2), COL.metal, M.Metal)
	newPart(m, "Backboard", Vector3.new(6, 4, 0.3), baseCF * CFrame.new(0, 11.5, -2.4), COL.white)
	newPart(m, "BoardSquare", Vector3.new(2.2, 1.6, 0.1), baseCF * CFrame.new(0, 10.9, -2.6), COL.red)
	local rimCenter = baseCF * CFrame.new(0, 10, -4.35)
	local r = 1.6
	-- Vành tròn: 16 đoạn
	local RIM_SEGS = 16
	for i = 0, RIM_SEGS - 1 do
		local a = (i + 0.5) / RIM_SEGS * math.pi * 2
		newPart(m, "RimSeg", Vector3.new(2 * math.pi * r / RIM_SEGS + 0.05, 0.2, 0.2),
			rimCenter * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r) * CFrame.Angles(0, -(a + math.pi / 2), 0),
			COL.rim, M.Metal, { CanCollide = false })
	end
	-- Lưới: các sợi đan chéo (kiểu mắt cáo) thon dần từ vành xuống
	local net = model(m, "Net")
	local N = 12
	local levels = { { y = 0, r = r - 0.05 }, { y = -0.9, r = 1.3 }, { y = -1.8, r = 1.05 }, { y = -2.5, r = 0.95 } }
	local function strand(a, b)
		local len = (b - a).Magnitude
		newPart(net, "Strand", Vector3.new(0.07, 0.07, len), CFrame.lookAt((a + b) / 2, b), COL.white,
			M.SmoothPlastic, { CanCollide = false, CastShadow = false, CanTouch = false })
	end
	local function ringPoint(level, k)
		local L = levels[level]
		local a = (k + (level % 2) * 0.5) / N * math.pi * 2
		return (rimCenter * CFrame.new(math.cos(a) * L.r, L.y, math.sin(a) * L.r)).Position
	end
	for level = 1, #levels - 1 do
		for k = 0, N - 1 do
			local p = ringPoint(level, k)
			-- mỗi điểm nối chéo xuống 2 điểm kề nhau ở tầng dưới -> mắt lưới hình thoi
			local off = (level % 2 == 1) and 0 or -1
			strand(p, ringPoint(level + 1, k + off))
			strand(p, ringPoint(level + 1, k + off + 1))
		end
	end
	-- vòng dưới cùng
	for k = 0, N - 1 do
		strand(ringPoint(#levels, k), ringPoint(#levels, k + 1))
	end
	-- Marker vô hình: code ném bóng dùng vị trí này làm đích
	newPart(m, "Rim", Vector3.new(1, 1, 1), rimCenter, COL.rim, nil,
		{ Transparency = 1, CanCollide = false, CanTouch = false })
	return m, rimCenter
end

------------------------------------------------------------------------
-- DỌN MAP CŨ
------------------------------------------------------------------------
for _, name in ipairs({ "Map", "PlayerPlots", "SocialHub" }) do
	local old = Workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
end
if C.REMOVE_DEFAULT_BASEPLATE then
	for _, name in ipairs({ "Baseplate", "SpawnLocation" }) do
		local old = Workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

local MapF = folder(Workspace, "Map")
local PlotsF = folder(Workspace, "PlayerPlots")
local HubF = folder(Workspace, "SocialHub")

------------------------------------------------------------------------
-- NỀN + VÁCH ĐÁ
------------------------------------------------------------------------
local groundF = folder(MapF, "Ground")
studPart(groundF, "ValleyGrass", Vector3.new(2048, 4, 2048),
	CFrame.new(0, -2, 0), COL.grass)

local cliffF = folder(MapF, "Cliffs")
local cliffDetailF = folder(MapF, "CliffDetails")
local SEG = 20
local TILE = 5 -- kích thước ô caro trên mặt vách

local function pineTree(parent, pos, scale)
	scale = scale or 1
	local m = model(parent, "PineTree")
	local trunkH = 5 * scale
	local tw = 1.6 * math.sqrt(scale)
	newPart(m, "Trunk", Vector3.new(tw, trunkH, tw),
		CFrame.new(pos + Vector3.new(0, trunkH / 2, 0)), COL.wood, M.Wood)
	local y = trunkH
	for i, w in ipairs({ 8, 6, 4, 2.2 }) do
		local s = w * scale
		studPart(m, "Needles", Vector3.new(s, 3 * scale, s),
			CFrame.new(pos + Vector3.new(0, y + 1.5 * scale, 0)) * CFrame.Angles(0, math.rad(i * 20), 0),
			i % 2 == 0 and COL.pineDark or COL.pine)
		y = y + 2.6 * scale
	end
	return m
end

local function randomTree(parent, pos, scale)
	if rng:NextNumber() < 0.35 then
		return pineTree(parent, pos, scale)
	end
	return blockyTree(parent, pos, scale)
end

local function bush(parent, pos)
	local n = rng:NextInteger(1, 3)
	for _ = 1, n do
		local s = rng:NextNumber(2, 3.6)
		studPart(parent, "Bush", Vector3.new(s, s * 0.8, s),
			CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5), s * 0.4, rng:NextNumber(-1.5, 1.5)))
				* CFrame.Angles(0, math.rad(rng:NextInteger(0, 90)), 0),
			COL.leaf[rng:NextInteger(1, #COL.leaf)])
	end
end

local function flowers(parent, center, alongVec, inward, topY)
	for _ = 1, rng:NextInteger(2, 4) do
		local p = center + alongVec * rng:NextNumber(-SEG / 2 + 1, SEG / 2 - 1) - inward * rng:NextNumber(1.5, 12)
		newPart(parent, "Flower", Vector3.new(0.8, 0.8, 0.8), CFrame.new(p.X, topY + 0.4, p.Z),
			COL.flowers[rng:NextInteger(1, #COL.flowers)], M.SmoothPlastic, { CanCollide = false })
	end
end

-- visible: mặt trong nhìn thấy từ thung lũng; ledgeOk: được phép đặt gờ đất (không chen vào plot)
local function cliffSegment(center, alongX, inward, visible, ledgeOk)
	-- center: điểm giữa mép trong của đoạn vách; inward: vector chỉ vào thung lũng
	local alongVec = alongX and Vector3.new(1, 0, 0) or Vector3.new(0, 0, 1)
	local h1 = 30 + rng:NextInteger(-3, 6)
	local h2 = h1 + 10 + rng:NextInteger(0, 6)
	local t1, t2 = 14, 20
	local sizeAlong = SEG + 0.05
	local function sz(along, h, thick)
		return alongX and Vector3.new(along, h, thick) or Vector3.new(thick, h, along)
	end
	local function block(depthOffset, thick, h)
		local pos = center - inward * (depthOffset + thick / 2)
		newPart(cliffF, "CliffDirt", sz(sizeAlong, h, thick), CFrame.new(pos.X, h / 2 - 2, pos.Z), COL.cliff, M.Plastic)
		studPart(cliffF, "CliffTop", sz(sizeAlong, 2, thick), CFrame.new(pos.X, h - 1, pos.Z), COL.grassDark)
		return pos, h
	end
	local p1, top1 = block(0, t1, h1)
	local p2, top2 = block(t1, t2, h2)

	if visible then
		-- Mặt vách ô caro hai tông nâu (căn theo toạ độ thế giới để các đoạn nối liền)
		local a0 = (alongX and center.X or center.Z) - SEG / 2
		local faceH = h1 - 2
		for col = 0, SEG / TILE - 1 do
			local a = a0 + col * TILE
			local colIdx = math.floor(a / TILE + 0.5)
			local row = 0
			local y0 = 0
			while y0 < faceH - 0.5 do
				local th = math.min(TILE, faceH - y0)
				if (colIdx + row) % 2 == 0 then
					local p = center + inward * 0.1 + alongVec * (a + TILE / 2 - (alongX and center.X or center.Z))
					newPart(cliffDetailF, "FaceTile", sz(TILE, th, 0.2), CFrame.new(p.X, y0 + th / 2, p.Z),
						COL.cliffLight, M.Plastic, { CanCollide = false, CastShadow = false })
				end
				y0 = y0 + TILE
				row = row + 1
			end
		end
		-- Mép cỏ chìa ra + các khối cỏ rủ xuống
		local lip = center + inward * 0.8
		studPart(cliffDetailF, "GrassLip", sz(sizeAlong, 1.4, 1.8), CFrame.new(lip.X, h1 - 0.7, lip.Z), COL.grassDark)
		for _ = 1, rng:NextInteger(3, 6) do
			local w = rng:NextNumber(1.5, 3.5)
			local dh = rng:NextNumber(1, 3.5)
			local p = lip + alongVec * rng:NextNumber(-SEG / 2 + w / 2, SEG / 2 - w / 2)
			newPart(cliffDetailF, "GrassDrip", sz(w, dh, 1.4), CFrame.new(p.X, h1 - 1.4 - dh / 2, p.Z),
				COL.grassDark, M.Plastic, { CanCollide = false })
		end
		-- Khối đất lồi ra trên mặt vách
		for _ = 1, rng:NextInteger(0, 2) do
			local s = rng:NextNumber(2, 4)
			local p = center + inward * (s / 2 - 0.6) + alongVec * rng:NextNumber(-SEG / 2 + s, SEG / 2 - s)
			newPart(cliffDetailF, "DirtBump", Vector3.new(s, s, s), CFrame.new(p.X, rng:NextNumber(3, faceH - 6), p.Z),
				COL.cliffDark, M.Plastic)
		end
		-- Gờ đất thấp phía trước vách
		if ledgeOk and rng:NextNumber() < 0.4 then
			local lh = rng:NextInteger(6, 13)
			local la = rng:NextNumber(8, 14)
			local lp = center + inward * 3 + alongVec * rng:NextNumber(-3, 3)
			newPart(cliffDetailF, "LedgeDirt", sz(la, lh, 6), CFrame.new(lp.X, lh / 2 - 1, lp.Z), COL.cliffDark, M.Plastic)
			studPart(cliffDetailF, "LedgeTop", sz(la, 1.4, 6.6), CFrame.new(lp.X, lh - 0.3, lp.Z), COL.grass)
			if rng:NextNumber() < 0.6 then
				bush(cliffDetailF, Vector3.new(lp.X, lh + 0.4, lp.Z))
			end
		end
		-- Bụi cây dưới chân vách
		if rng:NextNumber() < 0.5 then
			local bp = center + inward * 1.5 + alongVec * rng:NextNumber(-SEG / 2 + 2, SEG / 2 - 2)
			bush(cliffDetailF, Vector3.new(bp.X, 0, bp.Z))
		end
	end

	-- Mặt trên: mảng cỏ sáng, hoa, cây, đá
	if rng:NextNumber() < 0.6 then
		local pp = p1 + alongVec * rng:NextNumber(-4, 4)
		newPart(cliffDetailF, "GrassPatch", sz(rng:NextNumber(5, 10), 0.2, rng:NextNumber(4, 9)),
			CFrame.new(pp.X, top1 + 0.1, pp.Z), COL.grass, M.Plastic, { CanCollide = false })
	end
	flowers(cliffDetailF, center, alongVec, inward, top1)
	if rng:NextNumber() < 0.5 then
		randomTree(cliffF, Vector3.new(p1.X, top1, p1.Z) - inward * 2 + alongVec * rng:NextNumber(-5, 5), rng:NextNumber(0.9, 1.3))
	end
	if rng:NextNumber() < 0.45 then
		randomTree(cliffF, Vector3.new(p2.X, top2, p2.Z) + alongVec * rng:NextNumber(-6, 6), rng:NextNumber(1, 1.5))
	end
	if rng:NextNumber() < 0.2 then
		local rp = p2 + alongVec * rng:NextNumber(-5, 5)
		local s = rng:NextNumber(6, 12)
		newPart(cliffF, "Rock", Vector3.new(s, s * 0.9, s),
			CFrame.new(rp.X, top2 + s * 0.3, rp.Z) * CFrame.Angles(0, math.rad(rng:NextInteger(0, 60)), 0),
			COL.rock, M.Slate)
	end
end

-- Vách Bắc / Nam (chạy dọc X), Tây / Đông (chạy dọc Z). Kéo dài qua góc để kín.
local extra = 34
local plotZ = C.PLOTS_PER_SIDE / 2 * (C.PLOT_W + C.PLOT_GAP)
for x = -HALF_X - extra + SEG / 2, HALF_X + extra, SEG do
	local vis = math.abs(x) < HALF_X
	cliffSegment(Vector3.new(x, 0, HALF_Z), true, Vector3.new(0, 0, -1), vis, vis)
	cliffSegment(Vector3.new(x, 0, -HALF_Z), true, Vector3.new(0, 0, 1), vis, vis)
end
for z = -HALF_Z + SEG / 2, HALF_Z, SEG do
	local ledgeOk = math.abs(z) > plotZ + 4
	cliffSegment(Vector3.new(HALF_X, 0, z), false, Vector3.new(-1, 0, 0), true, ledgeOk)
	cliffSegment(Vector3.new(-HALF_X, 0, z), false, Vector3.new(1, 0, 0), true, ledgeOk)
end

------------------------------------------------------------------------
-- VỈA HÈ + CỘT ĐIỆN
------------------------------------------------------------------------
local streetF = folder(MapF, "Street")
local wireAnchor = newPart(streetF, "WireAnchor", Vector3.new(1, 1, 1), CFrame.new(), COL.metal, nil,
	{ Transparency = 1, CanCollide = false, CanTouch = false })

local function wireAttachment(worldPos)
	local a = Instance.new("Attachment")
	-- trục X của attachment hướng xuống -> Beam võng xuống
	a.CFrame = CFrame.new(worldPos) * CFrame.Angles(0, 0, math.rad(-90))
	a.Parent = wireAnchor
	return a
end

for _, side in ipairs({ -1, 1 }) do
	local sx = side * (C.PLAZA_W / 2 + C.WALK_W / 2)
	newPart(streetF, "Sidewalk", Vector3.new(C.WALK_W, 0.6, HALF_Z * 2), CFrame.new(sx, 0.3, 0), COL.sidewalk, M.Plastic)
	newPart(streetF, "Curb", Vector3.new(0.8, 0.8, HALF_Z * 2),
		CFrame.new(side * (C.PLAZA_W / 2 + 0.4), 0.4, 0), COL.concrete, M.Plastic)

	-- Cột điện chỉ đặt ở khe giữa 2 plot và 2 đầu dãy -> không chắn cổng nhà nào
	local poleX = side * (C.PLAZA_W / 2 + C.WALK_W - 1.5)
	local poleZs = { -(HALF_Z - 30) }
	for _, gz in ipairs(gapZs()) do
		poleZs[#poleZs + 1] = gz
	end
	poleZs[#poleZs + 1] = HALF_Z - 30
	local prev = nil
	for _, z in ipairs(poleZs) do
		local base = CFrame.new(poleX, 0.6, z)
		vCylinder(streetF, "TelephonePole", 22, 1.2, base, COL.wood, M.Wood)
		newPart(streetF, "CrossBar", Vector3.new(6, 0.6, 0.6), base * CFrame.new(0, 20, 0), COL.wood, M.Wood)
		local atts = {}
		for k, ox in ipairs({ -2.6, 0, 2.6 }) do
			atts[k] = wireAttachment(Vector3.new(poleX + ox, 20.6, z))
		end
		if prev then
			for k = 1, 3 do
				local beam = Instance.new("Beam")
				beam.Attachment0 = prev[k]
				beam.Attachment1 = atts[k]
				beam.CurveSize0 = 5
				beam.CurveSize1 = -5
				beam.Width0 = 0.15
				beam.Width1 = 0.15
				beam.Color = ColorSequence.new(RGB(35, 35, 40))
				beam.LightInfluence = 1
				beam.FaceCamera = true
				beam.Segments = 12
				beam.Parent = wireAnchor
			end
		end
		prev = atts
	end
end

------------------------------------------------------------------------
-- PLOT
------------------------------------------------------------------------
local function buildHouse(parent, Lplot, sidingColor, S, dBase)
	-- Lplot(x, y, d): CFrame trong hệ toạ độ plot (d = 0 ở sát vách, tăng dần về phía trung tâm)
	-- S: hệ số phóng to; dBase: khoảng lùi từ vách. Bên dưới viết theo kích thước gốc (S = 1).
	local m = model(parent, "House")
	local function L(x, y, d)
		return Lplot(x * S, y * S, dBase + d * S)
	end
	local rawNewPart, rawWedge, rawCyl = newPart, newWedge, vCylinder
	local function newPart(p, n, size, cf, col, mat, opts)
		return rawNewPart(p, n, size * S, cf, col, mat, opts)
	end
	local function newWedge(p, n, size, cf, col, mat)
		return rawWedge(p, n, size * S, cf, col, mat)
	end
	local function vCylinder(p, n, h, dia, cf, col, mat)
		return rawCyl(p, n, h * S, dia * S, cf, col, mat)
	end
	local W, D0, D1, H = 22, 0, 18, 10
	local dc = (D0 + D1) / 2
	local depth = D1 - D0
	newPart(m, "Foundation", Vector3.new(W + 1, 1, depth + 1), L(0, 0.5, dc), COL.concrete, M.Plastic)
	newPart(m, "Walls", Vector3.new(W, H, depth), L(0, 1 + H / 2, dc), sidingColor, M.WoodPlanks)
	-- Mái đầu hồi (nóc chạy dọc chiều sâu, đầu hồi quay ra trung tâm như nhà shotgun)
	local roofH, over = 6, 1.5
	local half = W / 2 + over
	newWedge(m, "RoofL", Vector3.new(depth + over * 2, roofH, half),
		L(-half / 2, 1 + H + roofH / 2, dc) * CFrame.Angles(0, math.rad(90), 0), COL.roof, M.Plastic)
	newWedge(m, "RoofR", Vector3.new(depth + over * 2, roofH, half),
		L(half / 2, 1 + H + roofH / 2, dc) * CFrame.Angles(0, math.rad(-90), 0), COL.roof, M.Plastic)
	newPart(m, "Chimney", Vector3.new(2, 6, 2), L(-6, 1 + H + 4, dc + 3), RGB(160, 80, 64), M.Brick)
	-- Mặt tiền
	newPart(m, "Door", Vector3.new(3.6, 7, 0.4), L(0, 1 + 3.5, D1 + 0.1), COL.door, M.Wood)
	for _, wx in ipairs({ -6.5, 6.5 }) do
		newPart(m, "Window", Vector3.new(3.6, 3.6, 0.3), L(wx, 6.5, D1 + 0.1), COL.window, M.Glass, { Transparency = 0.2 })
		newPart(m, "WindowTrim", Vector3.new(4.4, 4.4, 0.2), L(wx, 6.5, D1 + 0.02), COL.trim)
	end
	-- Hiên trước
	local P0, P1 = D1, D1 + 6
	newPart(m, "PorchFloor", Vector3.new(16, 1.2, P1 - P0), L(0, 0.6, (P0 + P1) / 2), COL.trim, M.WoodPlanks)
	newPart(m, "PorchStep", Vector3.new(5, 0.6, 1.5), L(0, 0.3, P1 + 0.75), COL.trim, M.WoodPlanks)
	for _, px in ipairs({ -7.5, 7.5 }) do
		newPart(m, "PorchPost", Vector3.new(0.6, 7.5, 0.6), L(px, 1.2 + 3.75, P1 - 0.4), COL.trim)
		newPart(m, "PorchRail", Vector3.new(4.5, 0.4, 0.3), L(px + (px < 0 and 2.4 or -2.4), 3.6, P1 - 0.4), COL.trim)
	end
	newPart(m, "PorchRoof", Vector3.new(17, 0.6, P1 - P0 + 1),
		L(0, 9.2, (P0 + P1) / 2 + 0.5) * CFrame.Angles(math.rad(-8), 0, 0), COL.roof, M.Plastic)
	-- Ván gỗ ngang (đường kẻ tối) trên mặt tiền và 2 hông
	local plankColor = sidingColor:Lerp(Color3.new(0, 0, 0), 0.25)
	for y = 2.2, 1 + H - 0.6, 1.2 do
		newPart(m, "Plank", Vector3.new(W + 0.05, 0.09, 0.05), L(0, y, D1 + 0.03), plankColor)
		newPart(m, "Plank", Vector3.new(0.05, 0.09, depth), L(-W / 2 - 0.03, y, dc), plankColor)
		newPart(m, "Plank", Vector3.new(0.05, 0.09, depth), L(W / 2 + 0.03, y, dc), plankColor)
	end
	-- Một mảng ván vá màu khác
	newPart(m, "Patch", Vector3.new(3.2, 2.4, 0.08), L(-8.6, 3.2, D1 + 0.06), RGB(170, 140, 100), M.WoodPlanks)
	-- Cửa sổ phải bị đóng ván chéo
	for _, rot in ipairs({ 35, -35 }) do
		newPart(m, "BoardUp", Vector3.new(4.6, 0.55, 0.15), L(6.5, 6.5, D1 + 0.3) * CFrame.Angles(0, 0, math.rad(rot)), COL.wood, M.WoodPlanks)
	end
	-- Bóng đèn hiên
	local bulb = newPart(m, "PorchBulb", Vector3.new(0.5, 0.5, 0.5), L(-2.8, 8.2, D1 + 1), COL.bulb, M.Neon)
	local light = Instance.new("PointLight")
	light.Color = COL.bulb
	light.Range = 14
	light.Brightness = 0.8
	light.Parent = bulb
	-- Thùng carton cũ trên hiên, củi, thùng rác cạnh nhà
	newPart(m, "Box", Vector3.new(2, 1.6, 1.8), L(-6, 2, D1 + 2), COL.cardboard, M.Cardboard)
	newPart(m, "Box", Vector3.new(1.5, 1.2, 1.4), L(-6.2, 3.4, D1 + 2.1) * CFrame.Angles(0, math.rad(20), 0), COL.cardboard, M.Cardboard)
	newPart(m, "Firewood", Vector3.new(3, 1.6, 1.6), L(9.5, 1.0, D1 + 2.5), COL.wood, M.Wood)
	vCylinder(m, "TrashCan", 3, 2.2, L(-13, 0.2, D1 - 2), COL.metal, M.Metal)
	newPart(m, "TrashLid", Vector3.new(2.4, 0.2, 2.4), L(-13, 3.35, D1 - 2) * CFrame.Angles(0, 0, math.rad(12)), COL.metal, M.Metal)
	return m
end

local function buildPlot(id, side, zCenter)
	local xCenter = side * (C.PLAZA_W / 2 + C.WALK_W + C.PLOT_D / 2)
	local origin = CFrame.lookAt(Vector3.new(xCenter, 0, zCenter), Vector3.new(xCenter - side, 0, zCenter))
	local plot = model(PlotsF, "Plot_" .. id)
	plot:SetAttribute("PlotId", id)
	plot:SetAttribute("Side", side < 0 and "Left" or "Right")
	plot:SetAttribute("OwnerUserId", 0)
	local ground = studPart(plot, "Ground", Vector3.new(C.PLOT_W, 0.2, C.PLOT_D), origin * CFrame.new(0, 0.1, 0), COL.yard)
	plot.PrimaryPart = ground
	local builder = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PlotBuilder"))
	return builder.Build(plot)
end

local id = 0
for _, side in ipairs({ -1, 1 }) do
	for i = 1, C.PLOTS_PER_SIDE do
		id = id + 1
		local z = (i - (C.PLOTS_PER_SIDE + 1) / 2) * PLOT_PITCH
		buildPlot(id, side, z)
	end
end

------------------------------------------------------------------------
-- SOCIAL HUB
------------------------------------------------------------------------
local PAVE_X, PAVE_Z = 90, HALF_Z - 20
newPart(HubF, "PlazaFloor", Vector3.new(PAVE_X * 2, 0.4, PAVE_Z * 2), CFrame.new(0, 0.2, 0), COL.plaza, M.Plastic)

-- Lối đi nối plaza với 2 vỉa hè, trùng khe giữa các plot
local pathF = folder(HubF, "Paths")
local pathLen = C.PLAZA_W / 2 - PAVE_X
for _, side in ipairs({ -1, 1 }) do
	for _, z in ipairs(gapZs()) do
		newPart(pathF, "Path", Vector3.new(pathLen, 0.4, 10), CFrame.new(side * (PAVE_X + pathLen / 2), 0.2, z), COL.path, M.Plastic)
	end
end

-- Sân trung tâm (dùng cho Solo Shootout)
local court = model(HubF, "ShootoutCourt")
local CW, CL = 70, 120
newPart(court, "Floor", Vector3.new(CW, 0.2, CL), CFrame.new(0, 0.5, 0), COL.courtBlue, M.SmoothPlastic)
for _, zs in ipairs({ -1, 1 }) do
	newPart(court, "Key", Vector3.new(16, 0.04, 19), CFrame.new(0, 0.62, zs * (CL / 2 - 9.5)), COL.courtOrange)
	newPart(court, "Baseline", Vector3.new(CW, 0.05, 0.6), CFrame.new(0, 0.64, zs * (CL / 2 - 0.3)), COL.line)
	buildHoop(court, CFrame.lookAt(Vector3.new(0, 0.6, zs * (CL / 2 + 1)), Vector3.new(0, 0.6, 0)))
end
for _, xs in ipairs({ -1, 1 }) do
	newPart(court, "Sideline", Vector3.new(0.6, 0.05, CL), CFrame.new(xs * (CW / 2 - 0.3), 0.64, 0), COL.line)
end
newPart(court, "HalfLine", Vector3.new(CW, 0.05, 0.6), CFrame.new(0, 0.64, 0), COL.line)
newPart(court, "CenterCircle", Vector3.new(0.05, 14, 14), CFrame.new(0, 0.63, 0) * CFrame.Angles(0, 0, math.rad(90)),
	COL.line, nil, { Shape = Enum.PartType.Cylinder })
newPart(court, "CenterCircleIn", Vector3.new(0.06, 13, 13), CFrame.new(0, 0.635, 0) * CFrame.Angles(0, 0, math.rad(90)),
	COL.courtOrange, nil, { Shape = Enum.PartType.Cylinder })

-- Khán đài 2 bên
for _, xs in ipairs({ -1, 1 }) do
	local base = CFrame.lookAt(Vector3.new(xs * (CW / 2 + 3.5), 0.4, 0), Vector3.new(0, 0.4, 0))
	for step = 0, 2 do
		local h = 1.4 * (step + 1)
		newPart(court, "Bleacher", Vector3.new(80, h, 3), base * CFrame.new(0, h / 2, step * 3),
			step % 2 == 0 and RGB(200, 205, 215) or RGB(170, 178, 192), M.Metal)
	end
end

-- Leaderboard
local lb = model(HubF, "Leaderboard")
local lbCF = CFrame.lookAt(Vector3.new(0, 0.4, CL / 2 + 18), Vector3.new(0, 0.4, 0))
for _, px in ipairs({ -14, 14 }) do
	newPart(lb, "Post", Vector3.new(1.2, 20, 1.2), lbCF * CFrame.new(px, 10, 0.8), COL.metal, M.Metal)
end
local board = newPart(lb, "Board", Vector3.new(32, 16, 1), lbCF * CFrame.new(0, 13, 0), RGB(30, 34, 48))
addLabel(board, Enum.NormalId.Front, "TOP HUSTLERS", COL.yellow)

-- Spawn
local spawn = Instance.new("SpawnLocation")
spawn.Name = "HubSpawn"
spawn.Anchored = true
spawn.Size = Vector3.new(14, 1, 14)
spawn.CFrame = CFrame.new(0, 0.5, -(CL / 2 + 34))
spawn.Color = COL.yellow
spawn.Material = M.Neon
spawn.Transparency = 0.3
spawn.Neutral = true
spawn.Duration = 0
spawn.TopSurface = Enum.SurfaceType.Smooth
spawn.Parent = HubF

-- Quầy hàng có mái sọc
local function booth(name, title, pos, facing, stripeA, stripeB)
	local m = model(HubF, name)
	local cf = CFrame.lookAt(pos, pos + facing)
	newPart(m, "Floor", Vector3.new(16, 0.3, 12), cf * CFrame.new(0, 0.55, 1), COL.wood, M.WoodPlanks)
	newPart(m, "Counter", Vector3.new(12, 4, 2.5), cf * CFrame.new(0, 2.4, -2), COL.wood, M.WoodPlanks)
	newPart(m, "CounterTop", Vector3.new(12.6, 0.4, 3), cf * CFrame.new(0, 4.6, -2), COL.trim)
	newPart(m, "BackWall", Vector3.new(12, 10, 1), cf * CFrame.new(0, 5.4, 4), COL.wood, M.WoodPlanks)
	for _, px in ipairs({ -5.6, 5.6 }) do
		newPart(m, "Post", Vector3.new(0.6, 9, 0.6), cf * CFrame.new(px, 5, -3), COL.trim)
	end
	for i = 0, 5 do
		newPart(m, "Awning", Vector3.new(2.1, 0.4, 7.5),
			cf * CFrame.new(-5.25 + i * 2.1, 10, -0.5) * CFrame.Angles(math.rad(-14), 0, 0),
			i % 2 == 0 and stripeA or stripeB)
	end
	local sign = newPart(m, "Sign", Vector3.new(12, 2.6, 0.4), cf * CFrame.new(0, 12.6, 3.2), COL.white)
	addLabel(sign, Enum.NormalId.Front, title, stripeA)
	-- Vùng tương tác (dùng cho ProximityPrompt sau này)
	newPart(m, "InteractZone", Vector3.new(10, 6, 6), cf * CFrame.new(0, 3.4, -6), COL.yellow, nil,
		{ Transparency = 1, CanCollide = false })
	return m
end

local edgeZ = PAVE_Z - 14
booth("SellStand", "SELL", Vector3.new(-40, 0.4, -edgeZ), Vector3.new(0, 0, 1), COL.green, COL.white)

-- Ô dự trữ cho công trình sau này (minigame khác, sự kiện, VIP...)
local reservedF = folder(HubF, "Reserved")
local reservedSpots = {
	Vector3.new(40, 0, -edgeZ),
	Vector3.new(-125, 0, -68), Vector3.new(125, 0, -68), Vector3.new(-125, 0, 68), Vector3.new(125, 0, 68),
	Vector3.new(-125, 0, -220), Vector3.new(125, 0, -220), Vector3.new(-125, 0, 220), Vector3.new(125, 0, 220),
}
for i, rp in ipairs(reservedSpots) do
	local s = i == 1 and 16 or 44
	local pad = newPart(reservedF, "Reserved_" .. i, Vector3.new(s, 0.1, s), CFrame.new(rp.X, i == 1 and 0.45 or 0.05, rp.Z),
		COL.white, M.SmoothPlastic, { Transparency = 0.7, CanCollide = false })
	addLabel(pad, Enum.NormalId.Top, "RESERVED", RGB(90, 90, 90))
end

-- Đèn đường quanh sân
local lightF = folder(HubF, "StreetLights")
for _, xs in ipairs({ -1, 1 }) do
	for _, z in ipairs({ -90, -30, 30, 90 }) do
		local base = CFrame.new(xs * 58, 0.4, z)
		newPart(lightF, "LampPost", Vector3.new(0.8, 14, 0.8), base * CFrame.new(0, 7, 0), COL.metal, M.Metal)
		local head = newPart(lightF, "LampHead", Vector3.new(1.6, 1, 1.6), base * CFrame.new(0, 14.4, 0), RGB(255, 236, 180), M.Neon)
		local light = Instance.new("PointLight")
		light.Range = 28
		light.Brightness = 1.2
		light.Color = RGB(255, 225, 170)
		light.Parent = head
	end
end

-- Cây trang trí
local treeF = folder(MapF, "Trees")
for _, p in ipairs({
	Vector3.new(-105, 0, -150), Vector3.new(105, 0, -150), Vector3.new(-105, 0, 150), Vector3.new(105, 0, 150),
	Vector3.new(-105, 0, -20), Vector3.new(105, 0, 20), Vector3.new(-105, 0, 20), Vector3.new(105, 0, -20),
	Vector3.new(-100, 0, -290), Vector3.new(100, 0, -290), Vector3.new(-100, 0, 290), Vector3.new(100, 0, 290),
	Vector3.new(-145, 0, -145), Vector3.new(145, 0, 145), Vector3.new(-145, 0, 300), Vector3.new(145, 0, -300),
}) do
	blockyTree(treeF, p + Vector3.new(0, 0.2, 0), rng:NextNumber(1, 1.3))
end
for _, side in ipairs({ -1, 1 }) do
	for _, z in ipairs({ -(HALF_Z - 26), HALF_Z - 26 }) do
		blockyTree(treeF, Vector3.new(side * (HALF_X - C.PLOT_D / 2), 0, z), rng:NextNumber(1, 1.4))
	end
end

------------------------------------------------------------------------
-- ÁNH SÁNG
------------------------------------------------------------------------
Lighting.ClockTime = 14
Lighting.Brightness = 3
Lighting.GlobalShadows = true
Lighting.OutdoorAmbient = RGB(150, 150, 160)
Lighting.EnvironmentDiffuseScale = 0.5
Lighting.EnvironmentSpecularScale = 0.3
local atm = Lighting:FindFirstChildOfClass("Atmosphere")
if not atm then
	atm = Instance.new("Atmosphere")
	atm.Parent = Lighting
end
atm.Density = 0.12
atm.Offset = 0
atm.Color = RGB(199, 225, 255)
atm.Decay = RGB(106, 160, 220)
atm.Glare = 0
atm.Haze = 0

local count = 0
for _, f in ipairs({ MapF, PlotsF, HubF }) do
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("BasePart") then
			count = count + 1
		end
	end
end
local shared=game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
local hubBuilder=shared and shared:FindFirstChild("HubBuilder")
if hubBuilder then require(hubBuilder).Rebuild()end
print(("[MapBuilder] Done: %d plots, %d parts before hub refresh. Valley %dx%d studs."):format(id, count, HALF_X * 2, HALF_Z * 2))
