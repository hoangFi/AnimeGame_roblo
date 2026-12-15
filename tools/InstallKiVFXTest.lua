local RS=game:GetService("ReplicatedStorage")
local shared=RS:FindFirstChild("Shared") or Instance.new("Folder",RS);shared.Name="Shared"
local old=shared:FindFirstChild("KiVFX");if old then old:Destroy() end
local m=Instance.new("ModuleScript");m.Name="KiVFX";m.Source=[====[-- KiVFX: hieu ung "khi" kieu anime cho NPC (client-only, khong can upload: chi dung texture rbxasset co san).
-- Dung cho moi rig (R6 / R15 / rig Part): tu tim than, goc va chan.
--
--   local aura = KiVFX.Aura(model, "Ki")          -- hao quang thuong truc; aura:SetIntensity(0..1), aura:SetPreset("Gold"), aura:Destroy()
--   KiVFX.PowerUp(model, "Gold", {Hold = 1.2})    -- bung suc: song xung kich duoi chan, bui, loe sang, toc doi mau (neu co)
--   local stop = KiVFX.ChargeBall(ball, "Ki")     -- tu khi vao bong trong tay; stop() khi nem
--   local stop = KiVFX.BallTrail(ball, "Ki")      -- vet khi theo bong khi bay; stop() khi cham ro
--   KiVFX.Impact(position, "Ki", scale)           -- no khi o vanh ro
--
-- Preset: Ki (trang, trang thai thuong), Gold (vang + tia dien), Crimson (do), Violet (tim). Them preset moi trong PRESETS.
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local KiVFX = {}

local TEX = {
	fire = "rbxasset://textures/particles/fire_main.dds",
	sparkle = "rbxasset://textures/particles/sparkles_main.dds",
	sparks = "rbxasset://textures/particles/fire_sparks_main.dds",
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	glow = "rbxasset://textures/particles/forcefield_glow_main.dds",
	chip = "rbxasset://textures/particles/SquareParticle.png",
}
-- Texture lua trang tu ve (tools/art/make_ki_aura_texture.py: ki_aura_spikes, ki_streak). Trong Studio doc ban cuc bo;
-- game that can upload anh roi dien id vao AURA_TEXTURE_ID (chua co -> tam dung quang trang mem).
local AURA_TEXTURE_ID = ""
local STREAK_TEXTURE_ID = ""
TEX.aura = RunService:IsStudio() and "rbxasset://hustle/vfx/ki_aura_spikes.png"
	or (AURA_TEXTURE_ID ~= "" and AURA_TEXTURE_ID or TEX.glow)
TEX.streak = RunService:IsStudio() and "rbxasset://hustle/vfx/ki_streak.png"
	or (STREAK_TEXTURE_ID ~= "" and STREAK_TEXTURE_ID or TEX.glow)
-- Hao quang theo tutorial DBZ aura (Threasto): khoi hao quang ve san (ki_aura_body), vong dat (ki_ground), xoay (ki_swirl)
local BODY_TEXTURE_ID, GROUND_TEXTURE_ID, SWIRL_TEXTURE_ID = "", "", ""
local function localTex(file, id, fallback)
	return RunService:IsStudio() and ("rbxasset://hustle/vfx/" .. file) or (id ~= "" and id or fallback)
end
TEX.body = localTex("ki_aura_body.png", BODY_TEXTURE_ID, TEX.glow)
TEX.ground = localTex("ki_ground.png", GROUND_TEXTURE_ID, TEX.glow)
TEX.swirl = localTex("ki_swirl.png", SWIRL_TEXTURE_ID, TEX.sparkle)
KiVFX.Textures = TEX

local rgb = Color3.fromRGB
local PRESETS = {
	Ki = { core = rgb(255, 255, 255), edge = rgb(200, 222, 255), spark = rgb(235, 245, 255) }, -- trang thai thuong: hao quang trang
	Gold = { core = rgb(255, 248, 200), edge = rgb(255, 196, 40), spark = rgb(175, 230, 255), bolts = true, hair = rgb(255, 214, 70) },
	Crimson = { core = rgb(255, 225, 220), edge = rgb(255, 60, 70), spark = rgb(255, 190, 150) },
	Violet = { core = rgb(245, 230, 255), edge = rgb(170, 90, 255), spark = rgb(225, 200, 255) },
}
KiVFX.Presets = PRESETS

local LOD_AURA = 120 -- xa hon: tat hao quang thuong truc
local LOD_FX = 180 -- xa hon: bo qua hieu ung tuc thoi
local MAX_BURSTS = 8
-- Ngan sach (gia thuyet ban dau, phai do lai bang MicroProfiler tren may yeu nhat):
--   1 hao quang ~30 hat luc dung yen (0.3), ~105 hat luc bung suc (1.0) o muc High.
--   Toi da MAX_AURAS hao quang hien cung luc (gan camera truoc) -> dinh ~300 hat cho hao quang dung yen.
local TIERS = {
	Low = { rate = 0.4, bolts = false, rocks = 0, auras = 4, light = false },
	Mid = { rate = 0.75, bolts = true, rocks = 6, auras = 7, light = true },
	High = { rate = 1, bolts = true, rocks = 10, auras = 10, light = true },
}
local BOLT_SEGMENTS = 12 -- 3 tia x 4 doan, tao 1 lan/hao quang roi dung lai (khong cap phat moi frame)

local rng = Random.new()
local handles = {} -- hao quang dang song
local bursts = 0

-- Muc do hoa (Graphics quality cua nguoi choi) va Reduced Motion: doc lai moi 0.5s
local tier, reducedMotion = TIERS.High, false
local function readSettings()
	local ok, level = pcall(function()
		return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
	end)
	level = ok and level or 0
	if level == 0 then
		tier = TIERS.Mid -- Automatic
	elseif level <= 3 then
		tier = TIERS.Low
	elseif level <= 7 then
		tier = TIERS.Mid
	else
		tier = TIERS.High
	end
	local ok2, reduced = pcall(function()
		return game:GetService("GuiService").ReducedMotionEnabled
	end)
	reducedMotion = ok2 and reduced == true
end
readSettings()
function KiVFX.Settings()
	return tier, reducedMotion
end

local function preset(name)
	return PRESETS[name] or PRESETS.Ki
end

local function cs(a, b)
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, a), ColorSequenceKeypoint.new(1, b) })
end

local function ns(points)
	local kp = {}
	for i, p in ipairs(points) do
		kp[i] = NumberSequenceKeypoint.new(p[1], p[2])
	end
	return NumberSequence.new(kp)
end

local function tween(object, duration, props, style)
	local t = TweenService:Create(object, TweenInfo.new(duration, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

local function fxPart(parent, size, cf, color, material, name)
	local p = Instance.new("Part")
	p.Name = name or "KiFX"
	p.Size, p.CFrame = size, cf
	p.Color, p.Material = color, material or Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = false
	p.Parent = parent
	return p
end

-- phan than gan vao nhan vat (khong anchored, khong khoi luong, han vao goc)
local function rider(root, size, offset, name)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Transparency = 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = false, false, false, false
	p.Massless = true
	p.CastShadow = false
	p.CFrame = root.CFrame * offset
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = root, p
	w.Parent = p
	p.Parent = root.Parent
	return p
end

local function emitter(parent, texture, props)
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Ki"
	pe.Texture = texture
	pe.LightInfluence = 0
	pe.Rotation = NumberRange.new(0, 360)
	for k, v in pairs(props) do
		pe[k] = v
	end
	pe.Parent = parent
	return pe
end

local function cameraDistance(position)
	local cam = workspace.CurrentCamera
	return cam and (cam.CFrame.Position - position).Magnitude or 0
end

-- Tim cac phan chinh cua rig
local function body(model)
	local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	local torso = model:FindFirstChild("UpperTorso") or model:FindFirstChild("Torso") or root
	local head = model:FindFirstChild("Head")
	if not root then
		return nil
	end
	local _, size = model:GetBoundingBox()
	return root, torso, head, math.max(size.Y, 4)
end

local function hairParts(model)
	local out = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") and string.find(string.lower(d.Name), "hair") then
			table.insert(out, d)
		end
	end
	return out
end

---------------------------------------------------------------------------
-- Hao quang thuong truc
---------------------------------------------------------------------------
local Aura = {}
Aura.__index = Aura

local function point(root, offset, name)
	local a = Instance.new("Attachment")
	a.Name = name
	a.Position = offset
	a.Parent = root
	return a
end

function KiVFX.Aura(model, presetName, intensity)
	assert(RunService:IsClient(), "KiVFX chi chay tren client")
	local existing = model:FindFirstChild("KiAuraGround")
	if existing then
		for _, h in ipairs(handles) do
			if h.model == model then
				h:SetPreset(presetName or h.presetName)
				if intensity then h:SetIntensity(intensity) end
				return h
			end
		end
	end
	local root, torso, _, height = body(model)
	if not root then
		return nil
	end
	local self = setmetatable({ model = model, root = root, torso = torso, height = height, intensity = 0, bolts = {} }, Aura)
	-- Cach dung theo tutorial DBZ aura (Threasto): hinh khoi hao quang nam san trong texture (ki_aura_body: day tron,
	-- mep la cac luoi lua, long rong). Phat rat day, song rat ngan, moi hat lech goc +-15 do va to nho khac nhau
	-- -> cac ban chong len nhau thanh khoi lua "song" quanh nguoi. Them vong dat xoay o chan va vong xoay quanh than.
	local h = height
	local rootToFeet = root.Position.Y - (model:GetBoundingBox().Position.Y - height / 2)
	local function at(y) return Vector3.new(0, y - rootToFeet, 0) end -- y tinh tu ban chan
	local S = h * 1.25 -- canh texture khoi hao quang (dinh ~1 dau tren dau nhan vat)
	self.size = S
	self.center = at(h * 0.42)
	self.mainAt = point(root, at(S * 0.5), "KiAuraMain") -- day texture cham ban chan
	self.groundAt = point(root, at(0.12), "KiAuraFloor")
	self.swirlAt = point(root, at(h * 0.45), "KiAuraSwirl")
	self.feet = rider(root, Vector3.new(h * 0.32, 0.2, h * 0.32), CFrame.new(at(0.15)), "KiAuraFeet") -- tia cheo
	self.ground = rider(root, Vector3.new(h * 1.1, 0.2, h * 1.1), CFrame.new(at(0.15)), "KiAuraGround") -- da vun
	local face = { LightEmission = 1, LightInfluence = 0, EmissionDirection = Enum.NormalId.Top }
	local function with(t, extra)
		local o = {}
		for k, v in pairs(t) do o[k] = v end
		for k, v in pairs(extra) do o[k] = v end
		return o
	end
	-- 1) khoi chinh: rat day, song ngan, gan nhu dung yen, lech goc nhe
	self.main = emitter(self.mainAt, TEX.body, with(face, {
		Speed = NumberRange.new(0, 0.6), SpreadAngle = Vector2.new(3, 3),
		Rotation = NumberRange.new(-15, 15), RotSpeed = NumberRange.new(0, 0),
		Squash = ns({ { 0, 0.12 }, { 1, 0.18 } }), -- Squash duong (FacingCamera): hep ngang, cao len -> bup thon
		Brightness = 1.3, ZOffset = -0.6, -- hoi lui ra sau de khong phu trang mat truoc nhan vat
	}))
	-- 2) lop vien to hon, mau preset.edge, thua hon (lam day khoi o mep)
	self.outer = emitter(self.mainAt, TEX.body, with(face, {
		Speed = NumberRange.new(0, 0.4), SpreadAngle = Vector2.new(3, 3),
		Rotation = NumberRange.new(-12, 12), RotSpeed = NumberRange.new(0, 0),
		Squash = ns({ { 0, 0.1 }, { 1, 0.16 } }),
		Brightness = 1, ZOffset = -0.8,
	}))
	-- 3) vong dat: nam ngang (VelocityPerpendicular + bay len), lon dan, xoay
	self.ring = emitter(self.groundAt, TEX.ground, with(face, {
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular,
		Speed = NumberRange.new(0.1, 0.1), Drag = 10, SpreadAngle = Vector2.new(0, 0),
		Lifetime = NumberRange.new(1, 1), RotSpeed = NumberRange.new(180, 180),
		Size = ns({ { 0, h * 0.3 }, { 1, h * 1.4 } }),
		Transparency = ns({ { 0, 1 }, { 0.2, 0.45 }, { 0.7, 0.45 }, { 1, 1 } }),
		Brightness = 2, ZOffset = 0,
	}))
	-- 4) xoay quanh than: vong cung bay moi huong, xoay nhanh, ve de len tren
	self.swirl = emitter(self.swirlAt, TEX.swirl, with(face, {
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Speed = NumberRange.new(1, 1.5), Drag = 5, SpreadAngle = Vector2.new(360, 360),
		Lifetime = NumberRange.new(0.5, 0.5), RotSpeed = NumberRange.new(180, 360),
		Size = ns({ { 0, h * 0.3 }, { 0.2, h * 0.5 }, { 0.8, h * 0.5 }, { 1, h * 0.35 } }),
		Brightness = 2, ZOffset = 1,
	}))
	-- tia cheo bat ra tu ban chan
	self.sprays = emitter(self.feet, TEX.streak, with(face, {
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		Orientation = Enum.ParticleOrientation.VelocityParallel, Rotation = NumberRange.new(-90, -90),
		SpreadAngle = Vector2.new(72, 72), Speed = NumberRange.new(14, 22), Drag = 4,
		Acceleration = Vector3.new(0, h * 1.5, 0), Lifetime = NumberRange.new(0.15, 0.3),
		Size = ns({ { 0, h * 0.16 }, { 0.3, h * 0.22 }, { 1, h * 0.08 } }),
		Squash = ns({ { 0, 1.2 }, { 1, 1.6 } }), Brightness = 2.5, ZOffset = -1,
		Transparency = ns({ { 0, 1 }, { 0.1, 0.15 }, { 0.7, 0.5 }, { 1, 1 } }),
	}))
	self.debris = emitter(self.ground, TEX.chip, {
		Shape = Enum.ParticleEmitterShape.Box, ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
		EmissionDirection = Enum.NormalId.Top, SpreadAngle = Vector2.new(12, 12),
		Color = ColorSequence.new(rgb(62, 58, 54)), LightInfluence = 1,
		Lifetime = NumberRange.new(1.4, 2.4), Speed = NumberRange.new(1.5, 3.5), Drag = 0.6,
		Acceleration = Vector3.new(0, 0.8, 0), RotSpeed = NumberRange.new(-180, 180),
		Size = ns({ { 0, 0.16 }, { 1, 0.12 } }), Transparency = ns({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
	})
	self.light = Instance.new("PointLight")
	self.light.Range, self.light.Shadows = 12, false
	self.light.Parent = torso
	self:SetPreset(presetName or "Ki")
	self:SetIntensity(intensity or 0.35)
	table.insert(handles, self)
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then self:Destroy() end
	end)
	return self
end

local function hideBolts(self)
	if self.boltsShown then
		for _, b in ipairs(self.bolts) do b.Transparency = 1 end
		self.boltsShown = false
	end
end

function Aura:SetPreset(name)
	self.presetName = name
	local p = preset(name)
	self.preset = p
	for _, e in ipairs({ self.main, self.ring, self.swirl, self.sprays }) do
		e.Color = ColorSequence.new(p.core)
	end
	self.outer.Color = ColorSequence.new(p.edge)
	self.light.Color = p.edge
	if not p.bolts then hideBolts(self) end
end

-- 0 = tat, ~0.3 = dung yen, 1 = bung suc toi da
function Aura:SetIntensity(k)
	self.intensity = math.clamp(k, 0, 1)
	self:_apply(true)
end

function Aura:_apply(visible)
	local k = visible and self.intensity or 0
	local m = tier.rate
	local h = self.height
	-- dung yen (~0.35): khoi nho, thua, mo; bung suc (1): to hon ~25%, day, sang
	local S = self.size * (0.82 + 0.25 * k)
	self.main.Rate = k > 0.02 and (20 + 22 * k) * m or 0
	self.outer.Rate = k > 0.02 and (5 + 10 * k) * m or 0
	self.ring.Rate = reducedMotion and 0 or 5 * k * m
	self.swirl.Rate = reducedMotion and 0 or 12 * k * m
	self.sprays.Rate = reducedMotion and 0 or 40 * k * k * m
	self.debris.Rate = reducedMotion and 0 or 14 * k * k * m
	self.main.Lifetime = NumberRange.new(0.18, 0.3)
	self.outer.Lifetime = NumberRange.new(0.25, 0.4)
	-- moi hat: lon nhanh roi bien mat
	self.main.Size = ns({ { 0, S * 0.86 }, { 0.3, S * 0.97 }, { 0.6, S }, { 1, S * 1.06 } })
	self.outer.Size = ns({ { 0, S * 0.95 }, { 0.5, S * 1.08 }, { 1, S * 1.15 } })
	local t0 = 0.86 - 0.16 * k -- nhieu ban chong len nhau -> moi ban phai rat mo
	self.main.Transparency = ns({ { 0, 1 }, { 0.15, t0 }, { 0.6, t0 + 0.12 }, { 1, 1 } })
	self.outer.Transparency = ns({ { 0, 1 }, { 0.2, math.min(0.95, t0 + 0.08) }, { 0.6, math.min(0.97, t0 + 0.12) }, { 1, 1 } })
	self.swirl.Transparency = ns({ { 0, 1 }, { 0.15, 0.2 + 0.3 * (1 - k) }, { 0.7, 0.4 + 0.3 * (1 - k) }, { 1, 1 } })
	self.light.Brightness = 1.2 * k
	self.light.Enabled = tier.light and k > 0.05
	self.visible = visible
	self.tierRef = tier
end

-- tia dien quanh nguoi (preset co bolts): ve lai moi 0.06-0.2s bang pool doan co san (khong tao Part moi)
function Aura:_bolts(now)
	if not (self.preset.bolts and tier.bolts and not reducedMotion and self.visible and self.intensity > 0.2) then
		hideBolts(self)
		return
	end
	if self.nextBolt and now < self.nextBolt then
		return
	end
	self.nextBolt = now + rng:NextNumber(0.06, 0.2)
	if #self.bolts == 0 then
		local folder = workspace:FindFirstChild("KiFX") or Instance.new("Folder")
		folder.Name = "KiFX"
		folder.Parent = workspace
		for i = 1, BOLT_SEGMENTS do
			local seg = fxPart(folder, Vector3.new(0.07, 0.07, 0.5), self.root.CFrame, self.preset.spark, Enum.Material.Neon, "KiBolt")
			seg.Transparency = 1
			self.bolts[i] = seg
		end
	end
	local count = self.intensity > 0.7 and 3 or 1
	local c = self.root.CFrame + self.center
	local used = 0
	for _ = 1, count do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = self.height * 0.3
		local prev = c.Position + Vector3.new(math.cos(a) * r, rng:NextNumber(-0.4, 0.3) * self.height, math.sin(a) * r)
		local dir = Vector3.new(rng:NextNumber(-0.6, 0.6), 1, rng:NextNumber(-0.6, 0.6)).Unit
		for _ = 1, 4 do
			local nxt = prev + dir * rng:NextNumber(0.4, 0.8) + Vector3.new(rng:NextNumber(-0.35, 0.35), 0, rng:NextNumber(-0.35, 0.35))
			used = used + 1
			local seg = self.bolts[used]
			seg.Size = Vector3.new(0.07, 0.07, (nxt - prev).Magnitude)
			seg.CFrame = CFrame.lookAt((prev + nxt) / 2, nxt)
			seg.Color = self.preset.spark
			seg.Transparency = 0
			prev = nxt
		end
	end
	for i = used + 1, #self.bolts do self.bolts[i].Transparency = 1 end
	self.boltsShown = true
end

function Aura:Destroy()
	if self.dead then return end
	self.dead = true
	for _, b in ipairs(self.bolts) do b:Destroy() end
	for _, part in ipairs({ self.mainAt, self.groundAt, self.swirlAt, self.feet, self.ground }) do part:Destroy() end
	if self.light then self.light:Destroy() end
	for i, h in ipairs(handles) do
		if h == self then
			table.remove(handles, i)
			break
		end
	end
end

-- 1 vong lap cho moi hao quang: moi 0.5s doc cai dat + chon toi da tier.auras hao quang gan camera nhat; tia dien moi frame
local lastLod = 0
local order = {}
RunService.Heartbeat:Connect(function()
	local now = os.clock()
	if now - lastLod > 0.5 then
		lastLod = now
		readSettings()
		table.clear(order)
		for _, h in ipairs(handles) do
			h.dist = cameraDistance(h.root.Position)
			table.insert(order, h)
		end
		table.sort(order, function(a, b) return a.dist < b.dist end)
		for i, h in ipairs(order) do
			local visible = h.dist <= LOD_AURA and i <= tier.auras
			if visible ~= h.visible or h.tierRef ~= tier then h:_apply(visible) end
		end
	end
	for _, h in ipairs(handles) do
		h:_bolts(now)
	end
end)

---------------------------------------------------------------------------
-- Hieu ung tuc thoi
---------------------------------------------------------------------------
local function begin(position, lifetime)
	if bursts >= MAX_BURSTS or cameraDistance(position) > LOD_FX then
		return nil
	end
	bursts = bursts + 1
	local folder = Instance.new("Folder")
	folder.Name = "KiBurst"
	folder.Parent = workspace
	Debris:AddItem(folder, lifetime)
	task.delay(lifetime, function() bursts = bursts - 1 end)
	return folder
end

local function shockRing(folder, center, radius, color, width)
	local n = 28
	for i = 1, n do
		local a0, a1 = (i - 1) / n * math.pi * 2, i / n * math.pi * 2
		local d0 = Vector3.new(math.cos(a0), 0, math.sin(a0))
		local d1 = Vector3.new(math.cos(a1), 0, math.sin(a1))
		local p = fxPart(folder, Vector3.new(width, width * 0.4, 0.3 * radius * (d1 - d0).Magnitude),
			CFrame.lookAt(center + (d0 + d1) * 0.3 * 0.5, center + d1 * 0.3), color)
		tween(p, 0.45, {
			CFrame = CFrame.lookAt(center + (d0 + d1) * radius * 0.5, center + d1 * radius),
			Size = Vector3.new(width * 0.2, width * 0.1, radius * (d1 - d0).Magnitude + 0.05),
			Transparency = 1,
		})
	end
end

local function emitOnce(folder, position, texture, count, props)
	local host = fxPart(folder, Vector3.one * 0.2, CFrame.new(position), Color3.new(1, 1, 1))
	host.Transparency = 1
	props.Rate = 0
	local pe = emitter(host, texture, props)
	pe:Emit(count)
	return pe
end

local function flash(folder, position, color, range, brightness, duration)
	local host = fxPart(folder, Vector3.one * 0.2, CFrame.new(position), color)
	host.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, range, brightness, false
	light.Parent = host
	tween(light, duration, { Brightness = 0 })
end

-- Bung suc: hao quang len 100%, song xung kich + bui + da vun duoi chan, toc doi mau theo preset (vd Gold)
function KiVFX.PowerUp(model, presetName, options)
	options = options or {}
	local root, _, _, height = body(model)
	if not root then return nil end
	local p = preset(presetName)
	local aura = KiVFX.Aura(model, presetName, 0)
	if not aura then return nil end
	local idle = options.Idle or 0.35
	local hold = options.Hold or 1
	aura:SetIntensity(1)
	local cf, size = model:GetBoundingBox()
	local feet = Vector3.new(root.Position.X, cf.Position.Y - size.Y / 2 + 0.1, root.Position.Z)
	local folder = begin(feet, 2.5)
	if folder then
		shockRing(folder, feet + Vector3.new(0, 0.15, 0), height * 2.2, p.edge, 0.35)
		if not reducedMotion then
			shockRing(folder, feet + Vector3.new(0, 0.25, 0), height * 1.4, p.core, 0.22)
		end
		emitOnce(folder, feet + Vector3.new(0, 0.3, 0), TEX.smoke, math.floor(28 * tier.rate), {
			Color = ColorSequence.new(rgb(205, 195, 175)), LightInfluence = 0.8,
			Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(10, 18), Drag = 5,
			SpreadAngle = Vector2.new(85, 10), EmissionDirection = Enum.NormalId.Top,
			Acceleration = Vector3.new(0, 3, 0),
			Size = ns({ { 0, 0.8 }, { 0.4, 2.6 }, { 1, 3.6 } }), Transparency = ns({ { 0, 0.35 }, { 1, 1 } }),
		})
		emitOnce(folder, root.Position, TEX.sparkle, math.floor(30 * tier.rate), {
			Color = ColorSequence.new(p.spark), LightEmission = 1, Lifetime = NumberRange.new(0.3, 0.6),
			Speed = NumberRange.new(14, 22), SpreadAngle = Vector2.new(180, 180), Drag = 4,
			Size = ns({ { 0, 0.6 }, { 1, 0 } }),
		})
		for _ = 1, (reducedMotion and 0 or tier.rocks) do
			local a = rng:NextNumber(0, math.pi * 2)
			local start = feet + Vector3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(0.8, 1.8)
			local rock = fxPart(folder, Vector3.one * rng:NextNumber(0.2, 0.45), CFrame.new(start), rgb(150, 135, 115), Enum.Material.Slate)
			local apex = start + Vector3.new(math.cos(a) * 0.6, rng:NextNumber(2, 4), math.sin(a) * 0.6)
			tween(rock, 0.5, { CFrame = CFrame.new(apex) * CFrame.Angles(a, 1, 2) })
			task.delay(0.9, function()
				if rock.Parent then tween(rock, 0.4, { CFrame = CFrame.new(start), Transparency = 1 }) end
			end)
		end
		flash(folder, root.Position, p.edge, 22, reducedMotion and 2 or 5, 0.6)
	end
	-- doi mau toc (chi khi preset co mau toc, vd Gold); tra lai sau Hold
	local hair = p.hair and options.Hair ~= false and hairParts(model) or {}
	local old = {}
	for i, h in ipairs(hair) do
		old[i] = h.Color
		tween(h, 0.15, { Color = p.hair })
	end
	task.delay(hold, function()
		if aura.dead then return end
		aura:SetIntensity(idle)
		if options.KeepHair then return end
		for i, h in ipairs(hair) do
			if h.Parent then tween(h, 0.5, { Color = old[i] }) end
		end
	end)
	return aura
end

-- Qua cau khi bao quanh bong luc gom suc (bong dang duoc dat bang CFrame moi frame -> han vao bong)
local function orb(ball, p, scale)
	local r = ball.Size.X
	local shell = Instance.new("Part")
	shell.Name = "KiOrb"
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.one * r * scale
	shell.Color, shell.Material = p.edge, Enum.Material.Neon
	shell.Transparency = 0.55
	shell.Anchored, shell.CanCollide, shell.CanTouch, shell.CanQuery, shell.Massless = false, false, false, false, true
	shell.CastShadow = false
	shell.CFrame = ball.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = ball, shell
	w.Parent = shell
	shell.Parent = ball
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = p.edge, 10, 2, false
	light.Parent = shell
	return shell
end

function KiVFX.ChargeBall(ball, presetName)
	local p = preset(presetName)
	local shell = orb(ball, p, 1.5)
	tween(shell, 0.4, { Size = Vector3.one * ball.Size.X * 1.9, Transparency = 0.45 })
	-- hat khi hut vao tu mat cau lon
	local catcher = Instance.new("Part")
	catcher.Name = "KiGather"
	catcher.Shape = Enum.PartType.Ball
	catcher.Size = Vector3.one * 7
	catcher.Transparency = 1
	catcher.Anchored, catcher.CanCollide, catcher.CanTouch, catcher.CanQuery, catcher.Massless = false, false, false, false, true
	catcher.CFrame = ball.CFrame
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = ball, catcher
	w.Parent = catcher
	catcher.Parent = ball
	emitter(catcher, TEX.sparkle, {
		Shape = Enum.ParticleEmitterShape.Sphere, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface,
		ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward,
		Rate = 70 * tier.rate, Lifetime = NumberRange.new(0.3, 0.4), Speed = NumberRange.new(9, 11),
		Color = cs(p.core, p.edge), LightEmission = 1,
		Size = ns({ { 0, 0.15 }, { 1, 0.45 } }), Transparency = ns({ { 0, 1 }, { 0.3, 0.2 }, { 1, 0.4 } }),
	})
	return function()
		if catcher.Parent then catcher:Destroy() end
		return shell
	end
end

function KiVFX.BallTrail(ball, presetName, shell)
	local p = preset(presetName)
	shell = shell or orb(ball, p, 1.9)
	local r = ball.Size.X * 0.6
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = Vector3.new(0, r, 0), Vector3.new(0, -r, 0)
	a0.Parent, a1.Parent = shell, shell
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a0, a1
	trail.Color = cs(p.core, p.edge)
	trail.LightEmission = 0.8
	trail.Lifetime = 0.35
	trail.FaceCamera = true
	trail.WidthScale = ns({ { 0, 1 }, { 1, 0.1 } })
	trail.Transparency = ns({ { 0, 0.1 }, { 1, 1 } })
	trail.Parent = shell
	local sparks = emitter(shell, TEX.sparks, {
		Rate = 45 * tier.rate, Lifetime = NumberRange.new(0.2, 0.35), Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180), Color = ColorSequence.new(p.spark), LightEmission = 1,
		Size = ns({ { 0, 0.5 }, { 1, 0 } }),
	})
	return function()
		sparks.Enabled = false
		trail.Enabled = false
		if shell.Parent then
			tween(shell, 0.2, { Transparency = 1 })
			Debris:AddItem(shell, 0.4)
		end
	end
end

-- No khi o vanh: cau sang phinh ra, vong xung kich dung, tia toa, hat
function KiVFX.Impact(position, presetName, scale)
	scale = math.clamp(scale or 1, 0.4, 2.5)
	local p = preset(presetName)
	local folder = begin(position, 1.6)
	if not folder then return nil end
	local sphere = fxPart(folder, Vector3.one * 0.6 * scale, CFrame.new(position), p.core)
	sphere.Shape = Enum.PartType.Ball
	sphere.Transparency = 0.2
	tween(sphere, 0.35, { Size = Vector3.one * 5 * scale, Transparency = 1 })
	local shell = fxPart(folder, Vector3.one * 0.8 * scale, CFrame.new(position), p.edge, Enum.Material.ForceField)
	shell.Shape = Enum.PartType.Ball
	tween(shell, 0.5, { Size = Vector3.one * 8 * scale, Transparency = 1 })
	for i = 1, (reducedMotion and 6 or 14) do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.6, 1), rng:NextNumber(-1, 1)).Unit
		local ray = fxPart(folder, Vector3.new(0.12, 0.12, 1.4) * scale, CFrame.lookAt(position, position + dir), i % 2 == 0 and p.core or p.edge)
		tween(ray, 0.28, { CFrame = CFrame.lookAt(position + dir * 4.5 * scale, position + dir * 6 * scale), Size = Vector3.new(0.03, 0.03, 2.2) * scale, Transparency = 1 })
	end
	emitOnce(folder, position, TEX.sparkle, math.floor(26 * tier.rate), {
		Color = cs(p.core, p.edge), LightEmission = 1, Lifetime = NumberRange.new(0.35, 0.7),
		Speed = NumberRange.new(10, 18), SpreadAngle = Vector2.new(180, 180), Drag = 3,
		Size = ns({ { 0, 0.7 * scale }, { 1, 0 } }),
	})
	flash(folder, position, p.edge, 20 * scale, reducedMotion and 2.5 or 6, 0.4)
	return folder
end

-- Kiem tra nhanh 1 ban ghi Catalog co dung khi khong; tra ve ten preset
function KiVFX.PresetFor(record)
	local fx = record and record.fx
	if not fx then return nil end
	if fx.type == "Ki" then return fx.preset or "Ki" end
	return nil
end

return KiVFX
]====];m.Parent=shared
local sps=game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
local o2=sps:FindFirstChild("DevKiVFX");if o2 then o2:Destroy() end
local l=Instance.new("LocalScript");l.Name="DevKiVFX";l.Source=[====[-- Xem thu KiVFX tren model "Goko" trong Workspace, hoac tren avatar cua ban (R6 hoac R15). Dat vao StarterPlayerScripts (LocalScript) roi Play.
--   1: bat/tat hao quang (mac dinh Ki = trang, trang thai thuong)   2: bung suc theo preset dang chon
--   3: nem bong khi bay toi truoc 25 stud     4: doi preset Ki -> Gold (toc vang + set) -> Crimson -> Violet
--   5: bat/tat camera xem thu (dung truoc mat Goko)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local KiVFX = require(RS:WaitForChild("Shared"):WaitForChild("KiVFX"))

local order = { "Ki", "Gold", "Crimson", "Violet" }
local current = 1
local aura
local busy = false

-- Uu tien model ten "Goko" trong Workspace (Goko_R6_Rigged.fbx import bang Import 3D, dat ten Goko);
-- khong co thi dung avatar cua ban. Model can co phan goc (HumanoidRootPart hoac PrimaryPart).
local function character()
	local goko = workspace:FindFirstChild("Goko", true)
	if goko and goko:IsA("Model") and (goko:FindFirstChild("HumanoidRootPart") or goko.PrimaryPart) then
		return goko, goko:FindFirstChild("HumanoidRootPart") or goko.PrimaryPart
	end
	local c = Players.LocalPlayer.Character
	return c, c and c:FindFirstChild("HumanoidRootPart")
end

local function toggle()
	local c = character()
	if not c then return end
	if aura and not aura.dead then
		aura:Destroy()
		aura = nil
	else
		aura = KiVFX.Aura(c, order[current], 0.35)
	end
end

local function shot()
	if busy then return end
	local c, root = character()
	if not root then return end
	busy = true
	local p = order[current]
	local ball = Instance.new("Part")
	ball.Name, ball.Shape = "KiDemoBall", Enum.PartType.Ball
	ball.Size, ball.Color = Vector3.one * 1.5, Color3.fromRGB(255, 125, 20)
	ball.Anchored, ball.CanCollide, ball.CanTouch, ball.CanQuery = true, false, false, false
	local hand = root.CFrame * CFrame.new(0, 1.5, -2)
	ball.CFrame = hand
	ball.Parent = workspace
	KiVFX.PowerUp(c, p, { Hold = 1.2 })
	local stop = KiVFX.ChargeBall(ball, p)
	task.wait(0.9)
	local shell = stop()
	local trailStop = KiVFX.BallTrail(ball, p, shell)
	local a, b = hand.Position, (root.CFrame * CFrame.new(0, 8, -25)).Position
	local t0 = os.clock()
	while os.clock() - t0 < 0.9 do
		local u = (os.clock() - t0) / 0.9
		ball.CFrame = CFrame.new(a:Lerp(b, u) + Vector3.new(0, math.sin(u * math.pi) * 6, 0))
		RunService.Heartbeat:Wait()
	end
	trailStop()
	KiVFX.Impact(b, p, 1.3)
	ball:Destroy()
	task.wait(0.4)
	busy = false
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.One then
		toggle()
	elseif input.KeyCode == Enum.KeyCode.Two then
		local c = character()
		if c then aura = KiVFX.PowerUp(c, order[current], { Hold = 2.5 }) end
	elseif input.KeyCode == Enum.KeyCode.Three then
		task.spawn(shot)
	elseif input.KeyCode == Enum.KeyCode.Five then
		local cam = workspace.CurrentCamera
		local _, root = character()
		if cam.CameraType == Enum.CameraType.Scriptable or not root then
			cam.CameraType = Enum.CameraType.Custom
		else
			cam.CameraType = Enum.CameraType.Scriptable
			local eye = root.CFrame * CFrame.new(2.5, 2, -10) -- truoc mat (mat nhin -Z), lech trai 1 chut
			cam.CFrame = CFrame.lookAt(eye.Position, (root.CFrame * CFrame.new(0, 1.8, 0)).Position)
		end
	elseif input.KeyCode == Enum.KeyCode.Four then
		current = current % #order + 1
		if aura and not aura.dead then aura:SetPreset(order[current]) end
		print("[KiVFX] preset:", order[current])
	end
end)
print("[KiVFX] 1 hao quang | 2 bung suc | 3 nem bong khi | 4 doi preset | 5 camera")
]====];l.Parent=sps
print("[KiVFX] installed")
