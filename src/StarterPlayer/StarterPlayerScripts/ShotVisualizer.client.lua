--[[
	ShotVisualizer (client) v2

	Nhận NPCShot từ server (kết quả + tiền đã được server quyết định) và diễn một chu kỳ ném:
	  Ready → Dribble (nhồi bóng) → Crossover / qua háng (kèm tiếng "huss") → Gather (gom bóng, nhún)
	  → Jump & release → bóng bay (vệt quỹ đạo mọc dần theo bóng) → kết quả → Follow-through → Recovery
	Kiểu ném theo họ động tác của nhân vật trong Catalog (BallerLook.StyleFor):
	  Common: SetShot · Uncommon: JumpShot · Rare: Crossover · Epic: BetweenLegs · Legendary+: Signature
	LOD: plot của mình diễn đầy đủ; plot người khác giảm dần hiệu ứng theo khoảng cách camera.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local ShotResults = require(Config:WaitForChild("ShotResults"))
local Catalog = require(Config:WaitForChild("Catalog"))
local BallerLook = require(Shared:WaitForChild("BallerLook"))
local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Divine = 8 }
local Sounds = require(Config:WaitForChild("Sounds"))
local Basketballs = require(Config:WaitForChild("Basketballs"))
local ShotArc = require(Shared:WaitForChild("ShotArc"))
local BallerRig = require(Shared:WaitForChild("BallerRig"))
local BallerR15 = require(Shared:WaitForChild("BallerR15"))
local BallerAnims = require(Shared:WaitForChild("BallerAnims"))
local BallFactory = require(Shared:WaitForChild("BallFactory"))
local Rarities = require(Config:WaitForChild("Rarities"))
local PlotTargets = require(Shared:WaitForChild("PlotTargets"))
local KiVFX = require(Shared:WaitForChild("KiVFX"))
local KI_IDLE = 0.15 -- cuong do hao quang khi dung yen (owner: giam bot, 2026-12-04)
local KI_SHOT = { Hold = 0.8, Idle = KI_IDLE, Peak = 0.55, Scale = 0.5 } -- bung suc truoc khi nem: ban nhe
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local npcShot = remotes:WaitForChild("NPCShot")

-- Vệt quỹ đạo trung tính: màu kết quả chỉ nằm ở popup + vành rổ (spec: không để màu bóng / vệt lẫn với màu kết quả)
local TRACER_COLOR = Color3.fromRGB(255, 255, 255)

local localPlayer = Players.LocalPlayer
local plotsFolder = Workspace:WaitForChild("PlayerPlots")

local fxFolder = Instance.new("Folder")
fxFolder.Name = "ShotFX_Local"
fxFolder.Parent = Workspace
local anchor = Instance.new("Part")
anchor.Name = "FXAnchor"
anchor.Anchored = true
anchor.CanCollide = false
anchor.CanQuery = false
anchor.CanTouch = false
anchor.Transparency = 1
anchor.Size = Vector3.new(0.2, 0.2, 0.2)
anchor.CFrame = CFrame.new()
anchor.Parent = fxFolder

local DEFAULT_STYLE = {
	Common = "SetShot", Uncommon = "JumpShot", Rare = "Crossover", Epic = "BetweenLegs",
	Legendary = "Signature", Mythic = "Signature", Secret = "Signature", Divine = "Signature",
}

-- LOD (stud, khoảng cách camera → rổ)
local LOD_FULL, LOD_MEDIUM, LOD_MIN = 70, 140, 230
local OWN_PLOT_FULL = 220

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function rng(a, b)
	return a + math.random() * (b - a)
end

local function animate(duration, step)
	local t0 = os.clock()
	while true do
		local a = (os.clock() - t0) / duration
		if a >= 1 then
			step(1)
			return
		end
		step(a)
		RunService.Heartbeat:Wait()
	end
end

local function smooth(a)
	return a * a * (3 - 2 * a)
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function lerpPose(p0, p1, t)
	local out = {}
	for k, v in pairs(p1) do
		out[k] = lerp(p0[k] or 0, v, t)
	end
	for k, v in pairs(p0) do
		if out[k] == nil then
			out[k] = v
		end
	end
	return out
end

local function playSound(name, position, enabled)
	if not enabled then
		return
	end
	local cfg = Sounds[name]
	if not cfg then
		return
	end
	local att = Instance.new("Attachment")
	att.CFrame = CFrame.new(position)
	att.Parent = anchor
	local s = Instance.new("Sound")
	s.SoundId = cfg.Id
	s.Volume = cfg.Volume or 0.5
	s.PlaybackSpeed = (cfg.Pitch or 1) * rng(0.92, 1.08) -- lệch pitch nhẹ để 10 NPC không nghe giống hệt nhau
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 90
	s.Parent = att
	s:Play()
	task.delay(cfg.Length or 1, function()
		s:Stop()
		att:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Hiệu ứng
---------------------------------------------------------------------------
local function makeTracer(color)
	local att0 = Instance.new("Attachment")
	att0.Parent = anchor
	local att1 = Instance.new("Attachment")
	att1.Parent = anchor
	local beam = Instance.new("Beam")
	beam.Segments = 32
	beam.Width0 = 0.1
	beam.Width1 = 0.3
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(color)
	-- đuôi mờ, đầu (chỗ quả bóng) sáng
	beam.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.95),
		NumberSequenceKeypoint.new(0.6, 0.45),
		NumberSequenceKeypoint.new(1, 0.05),
	})
	beam.Parent = anchor
	return {
		beam = beam, att0 = att0, att1 = att1,
		destroy = function()
			beam:Destroy()
			att0:Destroy()
			att1:Destroy()
		end,
	}
end

local function fadeTracer(tr, duration)
	task.spawn(function()
		animate(duration, function(a)
			tr.beam.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.95),
				NumberSequenceKeypoint.new(0.6, lerp(0.45, 1, a)),
				NumberSequenceKeypoint.new(1, lerp(0.05, 1, a)),
			})
		end)
		tr.destroy()
	end)
end

local activePopups = {} -- hoop -> số popup đang bay (để xếp chồng, không đè nhau)

local function popup(hoop, position, title, subtitle, color, big)
	local stack = activePopups[hoop] or 0
	activePopups[hoop] = stack + 1
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(position)
	holder.Parent = fxFolder

	local w, h = big and 280 or 210, big and 100 or 74
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(0, 0)
	bb.StudsOffset = Vector3.new(0, 2.2 + stack * 1.6, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 160
	bb.LightInfluence = 0
	bb.Parent = holder

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0.6, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = title
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.Parent = bb
	local s = Instance.new("TextLabel")
	s.Position = UDim2.new(0, 0, 0.6, 0)
	s.Size = UDim2.new(1, 0, 0.4, 0)
	s.BackgroundTransparency = 1
	s.Font = Enum.Font.FredokaOne
	s.TextScaled = true
	s.Text = subtitle
	s.TextColor3 = Color3.fromRGB(110, 255, 110)
	s.TextStrokeTransparency = 0
	s.Parent = bb

	-- bật to nhẹ 0.12s → bay lên + mờ dần 0.8s
	TweenService:Create(bb, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromOffset(w, h) }):Play()
	task.delay(0.15, function()
		local info = TweenInfo.new(0.8, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(bb, info, { StudsOffset = bb.StudsOffset + Vector3.new(0, 3, 0) }):Play()
		TweenService:Create(t, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		TweenService:Create(s, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
	end)
	task.delay(1.0, function()
		activePopups[hoop] = math.max(0, (activePopups[hoop] or 1) - 1)
		holder:Destroy()
	end)
end

local function burst(position, color, count, speed)
	local holder = Instance.new("Part")
	holder.Anchored = true
	holder.CanCollide = false
	holder.CanQuery = false
	holder.CanTouch = false
	holder.Transparency = 1
	holder.Size = Vector3.new(0.2, 0.2, 0.2)
	holder.CFrame = CFrame.new(position)
	holder.Parent = fxFolder
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 1
	pe.Lifetime = NumberRange.new(0.4, 0.8)
	pe.Speed = NumberRange.new(speed or 6, (speed or 6) * 2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 4
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	pe.Rate = 0
	pe.Parent = holder
	pe:Emit(count)
	task.delay(1, function()
		holder:Destroy()
	end)
end

-- Vòng sáng loang ra ở vành rổ (Great / Perfect)
local function ringPulse(position, color, maxSize)
	local ring = Instance.new("Part")
	ring.Shape = Enum.PartType.Cylinder
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Size = Vector3.new(0.1, 3.2, 3.2)
	ring.CFrame = CFrame.new(position) * CFrame.Angles(0, 0, math.rad(90))
	ring.Transparency = 0.3
	ring.Parent = fxFolder
	TweenService:Create(ring, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Size = Vector3.new(0.05, maxSize, maxSize), Transparency = 1 }):Play()
	task.delay(0.5, function()
		ring:Destroy()
	end)
end

-- Vành rổ loé màu kết quả rồi trở lại màu cam
local function rimFlash(hoop, color)
	for _, p in ipairs(hoop:GetChildren()) do
		if p.Name == "RimSeg" then
			local orig = p:GetAttribute("OrigColor") or p.Color
			p:SetAttribute("OrigColor", orig)
			p.Color = color
			p.Material = Enum.Material.Neon
			task.delay(0.35, function()
				p.Color = orig
				p.Material = Enum.Material.Metal
			end)
		end
	end
end

local netBusy = {}
local function shakeNet(hoop, strength)
	local net = hoop and hoop:FindFirstChild("Net")
	local rim = hoop and hoop:FindFirstChild("Rim")
	if not (net and rim) or netBusy[net] then
		return
	end
	netBusy[net] = true
	local topY = rim.Position.Y
	local strands = {}
	for _, p in ipairs(net:GetChildren()) do
		if p:IsA("BasePart") then
			strands[#strands + 1] = { part = p, base = p.CFrame, depth = math.clamp((topY - p.Position.Y) / 2.5, 0, 1) }
		end
	end
	task.spawn(function()
		animate(0.45, function(a)
			local s = math.sin(a * math.pi * 3) * (1 - a) * (strength or 1)
			for _, st in ipairs(strands) do
				st.part.CFrame = st.base + Vector3.new(0, -0.9 * s * st.depth, 0)
			end
		end)
		for _, st in ipairs(strands) do
			st.part.CFrame = st.base
		end
		netBusy[net] = nil
	end)
end

---------------------------------------------------------------------------
-- Động tác (mỗi hàm cập nhật tư thế NPC + vị trí bóng trong tay)
---------------------------------------------------------------------------
local READY = { armL = 0.45, armR = 0.45, elbowL = 0.9, elbowR = 0.9, crouch = 0.25, jump = 0, lean = 0 }

local function dribblePose(side)
	-- tay nhồi bóng hạ thấp ra trước, tay kia che bóng
	local p = { crouch = 0.3, jump = 0, lean = side * 0.06 }
	if side > 0 then
		p.armR, p.elbowR, p.armL, p.elbowL = 0.45, 0.35, 0.5, 1.1
	else
		p.armL, p.elbowL, p.armR, p.elbowR = 0.45, 0.35, 0.5, 1.1
	end
	return p
end

local Moves = {}

-- Nhồi bóng 1 lần bằng tay side
function Moves.Bounce(ctx, side)
	local pose = dribblePose(side)
	local from = ctx.pose
	local floor = BallerRig.BouncePoint(ctx.npc, 0.7) + ctx.right * side * 0.9 * ctx.s
	local hit = false
	animate(0.3, function(a)
		ctx.pose = lerpPose(from, pose, smooth(math.min(a * 2, 1)))
		BallerRig.Pose(ctx.npc, ctx.pose)
		local hand = BallerRig.Hand(ctx.npc, side, ctx.pose) - Vector3.new(0, 0.7, 0)
		local k = a < 0.5 and (a / 0.5) ^ 2 or 1 - ((a - 0.5) / 0.5)
		ctx.ball.CFrame = CFrame.new(hand:Lerp(floor, k))
		if not hit and a >= 0.5 then
			hit = true
			playSound("Bounce", floor, ctx.sound)
		end
	end)
	ctx.side = side
end

-- Đảo bóng sang tay kia: qua trước mặt (between = false) hoặc qua háng (between = true)
function Moves.Cross(ctx, between)
	local from, to = ctx.side, -ctx.side
	local startPose = ctx.pose
	local endPose = dribblePose(to)
	if between then
		endPose.crouch = 0.55
	end
	local floor = BallerRig.BouncePoint(ctx.npc, between and 0.1 or 0.9)
	playSound("Huss", ctx.ball.Position, ctx.sound)
	local hit = false
	animate(between and 0.3 or 0.26, function(a)
		ctx.pose = lerpPose(startPose, endPose, smooth(a))
		ctx.pose.lean = lerp(from * 0.12, to * 0.12, smooth(a))
		BallerRig.Pose(ctx.npc, ctx.pose)
		local h0 = BallerRig.Hand(ctx.npc, from, ctx.pose) - Vector3.new(0, 0.7, 0)
		local h1 = BallerRig.Hand(ctx.npc, to, ctx.pose) - Vector3.new(0, 0.7, 0)
		local p
		if a < 0.5 then
			p = h0:Lerp(floor, (a / 0.5) ^ 2)
		else
			p = floor:Lerp(h1, 1 - (1 - (a - 0.5) / 0.5) ^ 2)
		end
		ctx.ball.CFrame = CFrame.new(p)
		if not hit and a >= 0.5 then
			hit = true
			playSound("Bounce", floor, ctx.sound)
		end
	end)
	ctx.side = to
end

-- Gom bóng lên ngực, nhún gối lấy đà
function Moves.Gather(ctx)
	local startPose = ctx.pose
	-- tay phải (tay ném) cao hơn, tay trái đỡ bên hông bóng; khuỵu gối sâu, người xoay nhẹ
	local gather = { armL = 1.05, armR = 1.55, elbowL = 1.2, elbowR = 1.6, armSpreadL = 0.25, crouch = 0.6, jump = 0, lean = 0.08 }
	local from = ctx.ball.Position
	animate(0.22, function(a)
		ctx.pose = lerpPose(startPose, gather, smooth(a))
		BallerRig.Pose(ctx.npc, ctx.pose)
		ctx.ball.CFrame = CFrame.new(from:Lerp(BallerRig.Hand(ctx.npc, 1, ctx.pose) + Vector3.new(0, 0.6, 0), smooth(a)))
	end)
end

-- Bật nhảy + duỗi tay ném; trả về vị trí bóng rời tay
function Moves.Release(ctx, jumpH, fadeaway)
	local startPose = ctx.pose
	-- tay phải duỗi thẳng ném, tay trái (tay đỡ) rời bóng sớm và thấp hơn
	local top = { armL = 2.1, armR = 2.85, elbowL = 0.8, elbowR = 0.1, armSpreadL = 0.35, crouch = 0, jump = jumpH, lean = 0.05 }
	local releasePos
	animate(0.26, function(a)
		local e = smooth(a)
		ctx.pose = lerpPose(startPose, top, e)
		ctx.pose.jump = jumpH * math.sin(e * math.pi * 0.5)
		if fadeaway then
			ctx.pose.crouch = 0
		end
		BallerRig.Pose(ctx.npc, ctx.pose)
		ctx.ball.CFrame = CFrame.new(BallerRig.Hand(ctx.npc, 1, ctx.pose) + Vector3.new(0, 0.7, 0) - ctx.right * 0.2 * ctx.s)
	end)
	releasePos = ctx.ball.Position
	playSound("Release", releasePos, ctx.sound)
	return releasePos
end

-- Giữ cổ tay sau khi ném rồi về tư thế nghỉ
function Moves.Recover(ctx)
	local startPose = ctx.pose
	-- giữ cổ tay tay ném (follow-through), tay đỡ hạ xuống
	local follow = { armL = 1.2, armR = 2.7, elbowL = 0.7, elbowR = 0.35, armSpreadL = 0.15, crouch = 0.2, jump = 0, lean = 0 }
	animate(0.3, function(a)
		ctx.pose = lerpPose(startPose, follow, smooth(a))
		ctx.pose.jump = startPose.jump * (1 - smooth(a))
		BallerRig.Pose(ctx.npc, ctx.pose)
	end)
	task.wait(0.15)
	local p2 = ctx.pose
	animate(0.3, function(a)
		ctx.pose = lerpPose(p2, BallerRig.REST, smooth(a))
		BallerRig.Pose(ctx.npc, ctx.pose)
	end)
end

local STYLES = {
	SetShot = function(ctx)
		Moves.Bounce(ctx, 1)
		Moves.Gather(ctx)
		return Moves.Release(ctx, 0.35)
	end,
	JumpShot = function(ctx)
		Moves.Bounce(ctx, 1)
		Moves.Bounce(ctx, 1)
		Moves.Gather(ctx)
		return Moves.Release(ctx, 1.0)
	end,
	Crossover = function(ctx)
		Moves.Bounce(ctx, 1)
		Moves.Cross(ctx, false)
		Moves.Gather(ctx)
		return Moves.Release(ctx, 1.1)
	end,
	BetweenLegs = function(ctx)
		Moves.Bounce(ctx, 1)
		Moves.Cross(ctx, true)
		Moves.Cross(ctx, true)
		Moves.Gather(ctx)
		return Moves.Release(ctx, 1.2)
	end,
	Signature = function(ctx)
		Moves.Bounce(ctx, 1)
		Moves.Cross(ctx, true)
		Moves.Cross(ctx, false)
		Moves.Cross(ctx, true)
		Moves.Gather(ctx)
		return Moves.Release(ctx, 1.6, true)
	end,
	Fadeaway = function(ctx)
		Moves.Bounce(ctx, 1)
		Moves.Cross(ctx, false)
		Moves.Gather(ctx)
		return Moves.Release(ctx, 1.3, true)
	end,
	Quick = function(ctx) -- dùng khi NPC đang bận hoặc ở xa
		Moves.Gather(ctx)
		return Moves.Release(ctx, 0.6)
	end,
}

---------------------------------------------------------------------------
-- Animation R15 (P2): clip KeyframeSequence + bóng bám tay thật theo marker
---------------------------------------------------------------------------
local animTracks = setmetatable({}, { __mode = "k" })

local function isR15(npc)
	return npc:GetAttribute("RigType") == "R15"
end

local function loadTrack(npc, name)
	local cache = animTracks[npc]
	if not cache then
		cache = {}
		animTracks[npc] = cache
	end
	if cache[name] ~= nil then
		return cache[name] or nil
	end
	local hum = npc:FindFirstChildOfClass("Humanoid")
	if not hum then
		return nil
	end
	local anim = BallerAnims.Animation(name, function(pose)
		return BallerR15.Transforms(npc, pose)
	end)
	if not anim then
		cache[name] = false
		return nil
	end
	local animator = hum:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = hum
	end
	local ok, track = pcall(function()
		return animator:LoadAnimation(anim)
	end)
	cache[name] = ok and track or false
	return ok and track or nil
end

local function startIdle(npc)
	if not isR15(npc) then
		return
	end
	local track = loadTrack(npc, npc:GetAttribute("IdleClip") or "Idle") -- vd. khỉ đột: "IdleGorilla"
	if track and not track.IsPlaying then
		track:Play(0.3, 1, 1)
		track.TimePosition = math.random() * 2.5 -- lệch pha để các NPC không thở cùng nhịp
	end
end

-- Vị trí bóng khi nằm trong bàn tay (side 1 = phải, -1 = trái): qua đầu ngón tay theo trục cẳng tay
local function ballInHand(npc, side, radius)
	local cf = BallerR15.LiveHand(npc, side)
	local h = npc:FindFirstChild(side < 0 and "LeftHand" or "RightHand")
	return (cf * CFrame.new(0, -(h.Size.Y * 0.5 + radius * 0.8), 0)).Position
end

-- Diễn clip ném; trả về vị trí bóng rời tay, hoặc nil nếu không có animation (dùng đường procedural cũ)
local function animShot(ctx, styleName)
	local npc, ball = ctx.npc, ctx.ball
	if not isR15(npc) then
		return nil
	end
	local clip = BallerAnims.Clips[styleName]
	local track = clip and loadTrack(npc, styleName)
	if not track then
		return nil
	end
	local t0 = os.clock()
	while track.Length <= 0 and os.clock() - t0 < 0.5 do
		RunService.Heartbeat:Wait()
	end
	track:Play(0.12, 1, 1)
	ctx.track = track
	local radius = ball.Size.X * 0.5
	local bounced, hussed = {}, {}
	local releasePos
	while true do
		RunService.Heartbeat:Wait()
		if not npc.Parent then
			break
		end
		local t = track.TimePosition
		local holder, pos = 1, nil
		for i, d in ipairs(clip.dribbles or {}) do
			local push, catch, from, to, fwd, huss = d[1], d[2], d[3], d[4], d[5], d[6]
			if t >= catch then
				holder = to
			elseif t >= push then
				local u = (t - push) / (catch - push)
				local lateral = from == to and from * 0.9 or 0
				local floor = BallerRig.BouncePoint(npc, fwd) + ctx.right * lateral * ctx.s
				if u < 0.5 then
					pos = ballInHand(npc, from, radius):Lerp(floor, (u / 0.5) ^ 2)
				else
					pos = floor:Lerp(ballInHand(npc, to, radius), 1 - (1 - (u - 0.5) / 0.5) ^ 2)
				end
				if huss and not hussed[i] then
					hussed[i] = true
					playSound("Huss", ball.Position, ctx.sound)
				end
				if u >= 0.5 and not bounced[i] then
					bounced[i] = true
					playSound("Bounce", floor, ctx.sound)
				end
				break
			else
				holder = from
				break
			end
		end
		if not pos then
			local g = clip.gather
			if g and t >= g[1] and t < g[2] then
				pos = ballInHand(npc, holder, radius):Lerp(ballInHand(npc, 1, radius), smooth((t - g[1]) / (g[2] - g[1])))
			elseif g and t >= g[2] then
				pos = ballInHand(npc, 1, radius)
			else
				pos = ballInHand(npc, holder, radius)
			end
		end
		ball.CFrame = CFrame.new(pos)
		if t >= clip.release or not track.IsPlaying then
			releasePos = pos
			break
		end
	end
	releasePos = releasePos or ball.Position
	playSound("Release", releasePos, ctx.sound)
	return releasePos
end

---------------------------------------------------------------------------
-- Siêu năng lực (Frezza): bóng rời tay, được nâng lên rồi trôi chậm tới trên rổ, lơ lửng, hạ xuống đích.
-- Một sợi năng lượng nối ngón tay với bóng; vỏ năng lượng tím quanh bóng là KiVFX (ChargeBall/BallTrail, preset Violet).
---------------------------------------------------------------------------
local TELE_LIFT, TELE_GLIDE, TELE_HOVER, TELE_DROP = 0.5, 1.6, 0.3, 0.5

local function telekinesis(ctx, from, target, color, full)
	local ball, npc = ctx.ball, ctx.npc
	local hand = npc:FindFirstChild("RightHand")
	local beam
	if hand and full then
		local a0 = Instance.new("Attachment")
		a0.Name = "TeleFinger"
		a0.Position = Vector3.new(0, -hand.Size.Y * 0.5, 0)
		a0.Parent = hand
		local a1 = Instance.new("Attachment")
		a1.Parent = ball
		beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Color = ColorSequence.new(Color3.new(1, 1, 1), color)
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Width0, beam.Width1 = 0.22, 0.1
		beam.FaceCamera = true
		beam.Segments = 12
		beam.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.5, 0.55), NumberSequenceKeypoint.new(1, 0.25),
		})
		beam.Parent = ball
		task.delay(TELE_LIFT + TELE_GLIDE + TELE_HOVER + TELE_DROP + 0.1, function()
			beam:Destroy()
			a0:Destroy()
		end)
	end
	local t0 = os.clock()
	local function place(p, wob)
		local t = os.clock() - t0
		local w = Vector3.new(math.sin(t * 7.3) * 0.07, math.sin(t * 5.1) * 0.09, math.cos(t * 6.2) * 0.07) * wob
		ball.CFrame = CFrame.new(p + w) * CFrame.Angles(t * 1.6, t * 2.3, 0)
		if beam then
			beam.CurveSize0 = math.sin(t * 9) * 0.6
			beam.CurveSize1 = math.cos(t * 7) * 0.4
		end
	end
	local up = from + Vector3.new(0, 1.3, 0)
	local over = target + Vector3.new(0, 2.2, 0)
	local mid = (up + over) / 2 + Vector3.new(0, 1.6, 0)
	animate(TELE_LIFT, function(a)
		place(from:Lerp(up, smooth(a)), a)
	end)
	animate(TELE_GLIDE, function(a)
		local e = smooth(a)
		place(up:Lerp(mid, e):Lerp(mid:Lerp(over, e), e), 1)
	end)
	animate(TELE_HOVER, function()
		place(over, 1)
	end)
	animate(TELE_DROP, function(a)
		place(over:Lerp(target, a * a), 1 - a)
	end)
end

---------------------------------------------------------------------------
-- Dịch chuyển tức thời (Goko): hai ngón tay lên trán ~1s -> vỡ thành các vệt sọc dọc rồi biến mất ->
-- hiện ra cạnh rổ trong tư thế bay, xoay người 1 vòng, úp rổ -> bám vành một chút -> dịch chuyển về chỗ cũ.
-- Model NPC chỉ dời ở client (server không đổi vị trí).
---------------------------------------------------------------------------
local IT_HOLD, IT_GAP, IT_SPIN, IT_SLAM, IT_HANG = 1.25, 0.16, 0.5, 0.14, 0.45

local function setHidden(root, hidden)
	local list = root:GetDescendants()
	table.insert(list, root)
	for _, d in ipairs(list) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

-- Các vệt sọc dọc màu nhân vật (giống hiệu ứng dịch chuyển trong anime). out = true: tan ra; false: tụ lại
local function streakFX(center, height, colors, out)
	local cam = Workspace.CurrentCamera
	local toCam = cam and (cam.CFrame.Position - center) or Vector3.new(0, 0, 1)
	toCam = Vector3.new(toCam.X, 0, toCam.Z)
	toCam = toCam.Magnitude > 0.01 and toCam.Unit or Vector3.new(0, 0, 1)
	local frame = CFrame.lookAt(center, center + toCam) -- mặt phẳng các vệt quay về camera
	local life = out and 0.3 or 0.22
	for i = 1, 18 do
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		local c = colors[(i - 1) % #colors + 1]
		p.Color = c
		p.Material = c == Color3.new(1, 1, 1) and Enum.Material.Neon or Enum.Material.SmoothPlastic
		local h = height * rng(0.35, 0.95)
		local body = frame * CFrame.new(rng(-0.9, 0.9), rng(-0.3, 0.3) * height, rng(-0.2, 0.2))
		local smear = body * CFrame.new(rng(-0.25, 0.25), rng(-0.5, 0.5) * height, 0)
		local small, big = Vector3.new(rng(0.08, 0.24), h, 0.04), Vector3.new(0.05, h * 2.4, 0.04)
		p.CFrame, p.Size, p.Transparency = out and body or smear, out and small or big, out and 0.05 or 1
		p.Parent = fxFolder
		local goal = out and { CFrame = smear, Size = big, Transparency = 1 } or { CFrame = body, Size = small, Transparency = 0.1 }
		TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, out and Enum.EasingDirection.In or Enum.EasingDirection.Out), goal):Play()
		Debris:AddItem(p, life + 0.05)
	end
	return life
end

local IT_COLORS = {
	Color3.fromRGB(245, 124, 0), Color3.fromRGB(21, 101, 192), Color3.fromRGB(20, 20, 20), Color3.fromRGB(250, 215, 185), Color3.new(1, 1, 1),
}

-- Trả về true nếu diễn được (R15 + có clip). onHome() chạy sau khi đã về chỗ cũ.
local function instantTransmission(ctx, rimPos, toShooter, target, full, onHome)
	local npc, ball = ctx.npc, ctx.ball
	local it, dunk = loadTrack(npc, "GokoIT"), loadTrack(npc, "GokoDunk")
	if not (it and dunk and npc.PrimaryPart) then
		return false
	end
	local radius = ball.Size.X * 0.5
	local home = npc:GetPivot()
	local height = npc:GetExtentsSize().Y
	local function hold(dur, side)
		animate(dur, function()
			ball.CFrame = CFrame.new(ballInHand(npc, side, radius))
		end)
	end
	local function vanish(fade)
		playSound("Huss", npc.PrimaryPart.Position, ctx.sound)
		if full then
			streakFX(npc.PrimaryPart.Position, height, IT_COLORS, true)
		end
		setHidden(npc, true)
		if fade then
			setHidden(ball, true)
		end
	end
	local function appear(cf)
		npc:PivotTo(cf)
		if full then
			streakFX(cf.Position, height, IT_COLORS, false)
		end
		task.wait(IT_GAP * 0.6)
		setHidden(npc, false)
		setHidden(ball, false)
	end
	local flat = Vector3.new(rimPos.X, 0, rimPos.Z)
	local function at(p, spin)
		return CFrame.lookAt(p, Vector3.new(flat.X, p.Y, flat.Z)) * CFrame.Angles(0, spin, 0) * CFrame.Angles(-0.3, 0, 0)
	end
	-- Đo đầu + tay phải thật (theo tư thế clip lúc đó) rồi dời người: đầu luôn ở ngoài vòng vành (phía người ném),
	-- tay phải thẳng giữa rổ theo chiều ngang. w = mức áp dụng (0..1) để lúc xoay người không bị giật.
	local s = ctx.s or 1
	local RIM_R, HEAD_CLEAR = 1.5, 0.8 * s
	local sideV = toShooter:Cross(Vector3.yAxis)
	local headPart, handPart = npc:FindFirstChild("Head"), npc:FindFirstChild("RightHand")
	local function place(cf, w)
		npc:PivotTo(cf)
		if w <= 0 or not (headPart and handPart) then
			return
		end
		local hv, nv = headPart.Position - rimPos, handPart.Position - rimPos
		local push = math.max(0, RIM_R + HEAD_CLEAR - hv:Dot(toShooter))
		npc:PivotTo(cf + (toShooter * push - sideV * nv:Dot(sideV)) * w)
	end

	it:Play(0.15)
	ctx.track = it
	hold(IT_HOLD, -1) -- bóng ở tay trái, tay phải đặt hai ngón lên trán
	vanish(true)
	task.wait(IT_GAP)
	it:Stop(0)
	dunk:Play(0)
	ctx.track = dunk
	local A = rimPos + toShooter * (RIM_R + 3 * s) + Vector3.new(0, -1.6 * s, 0)
	local B = rimPos + toShooter * (RIM_R + 0.6 * s) + Vector3.new(0, -2.5 * s, 0)
	appear(at(A, 0))
	animate(IT_SPIN, function(a)
		local e = smooth(a)
		place(at(A:Lerp(B, e), e * math.pi * 2), e * e * e)
		ball.CFrame = CFrame.new(ballInHand(npc, 1, radius))
	end)
	local from = ball.Position
	animate(IT_SLAM, function(a)
		place(at(B - Vector3.new(0, 0.5 * s * a, 0), 0), 1)
		ball.CFrame = CFrame.new(from:Lerp(target, a * a))
	end)
	playSound("Rim", target, ctx.sound)
	-- bám vành một chút (vẫn giữ đầu ngoài vành khi tư thế đổi sang "hang") rồi dịch chuyển về
	local hangAt = at(B - Vector3.new(0, 0.5 * s, 0), 0)
	local hanging = true
	task.spawn(function()
		while hanging and npc.Parent do
			place(hangAt, 1)
			RunService.RenderStepped:Wait()
		end
	end)
	task.spawn(function()
		task.wait(IT_HANG)
		hanging = false
		if not npc.Parent then
			return
		end
		vanish(false)
		task.wait(IT_GAP)
		dunk:Stop(0)
		appear(home)
		ctx.track = nil
		if onHome then
			onHome()
		end
	end)
	return true
end

---------------------------------------------------------------------------
-- Một cú ném
---------------------------------------------------------------------------
local busy = {}

local function playShot(plotId, slotIndex, resultIndex, payout)
	local plot = plotsFolder:FindFirstChild("Plot_" .. plotId)
	local npc = plot and plot:FindFirstChild("NPCs") and plot.NPCs:FindFirstChild("NPC_" .. slotIndex)
	local hoop = PlotTargets.Hoop(plot, slotIndex)
	local rim = hoop and hoop:FindFirstChild("Rim")
	if not (npc and rim and npc:GetAttribute("BaseCF")) then
		return
	end

	local cam = Workspace.CurrentCamera
	local dist = cam and (cam.CFrame.Position - rim.Position).Magnitude or 0
	local own = plot:GetAttribute("OwnerUserId") == localPlayer.UserId
	local full = own and dist <= OWN_PLOT_FULL or dist <= LOD_FULL
	local medium = full or dist <= LOD_MEDIUM
	if dist > LOD_MIN and not own then
		return
	end

	local result = ShotResults[resultIndex]
	local record = Catalog.ById[npc:GetAttribute("CharacterId")]
	local defaultFace = record and record.v and record.v.f or "Smile"
	local fxColor = record and record.fx and Color3.fromHex(record.fx.color)
	local rank = record and RANK[record.rarity] or 1
	local rimPos = rim.Position
	local base = npc:GetAttribute("BaseCF")
	local toShooter = Vector3.new(base.Position.X - rimPos.X, 0, base.Position.Z - rimPos.Z).Unit
	local side = toShooter:Cross(Vector3.new(0, 1, 0))
	local ballId = plot:GetAttribute("Ball") or Basketballs.Default
	local ballCfg = BallFactory.Get(ballId)

	local styleName = record and BallerLook.StyleFor(record) or "JumpShot"
	local look = record and record.look
	local ownClip = look and look.shot ~= nil and isR15(npc) -- nhân vật có clip riêng: luôn diễn clip của mình
	if (busy[npc] or not medium) and not ownClip then
		styleName = "Quick"
	end
	local stoic = look and look.stoic -- Pikolo: mặt không đổi
	busy[npc] = true

	local ball = BallFactory.Create(ballId, { trail = medium, idle = full })
	ball.Parent = fxFolder
	ball.CFrame = CFrame.new(BallerRig.Hand(npc, 1, READY))

	local ctx = {
		npc = npc,
		ball = ball,
		pose = BallerRig.REST,
		side = 1,
		right = base.RightVector,
		s = npc:GetAttribute("Scale") or 1,
		sound = full,
	}
	if full and record and defaultFace ~= "Cool" and not stoic then
		BallerRig.SetFace(npc, "Determined")
	end

	-- nhan vat anime co khi (Catalog fx.type = "Ki"): bung suc + gom khi vao bong truoc khi nem
	local ki = KiVFX.PresetFor(record)
	local teleport = styleName == "InstantTransmission" and isR15(npc)
	local kiStop, kiShell
	if ki and full and not teleport then
		KiVFX.PowerUp(npc, ki, KI_SHOT)
		kiStop = KiVFX.ChargeBall(ball, ki)
	end

	-- Đích theo kết quả
	local target
	if result.Name == "Miss" then
		target = rimPos - toShooter * 1.7 + side * rng(-0.9, 0.9) + Vector3.new(0, 0.4, 0)
	elseif result.Name == "Bad" then
		target = rimPos + toShooter * 1.4 + Vector3.new(0, 0.35, 0)
	else
		target = rimPos + Vector3.new(0, 0.25, 0)
	end

	local perfect = result.Name == "Perfect" and full
	local releasePos
	if teleport then
		-- Goko: ăn mừng (nếu Perfect) sau khi đã dịch chuyển về chỗ cũ
		local ok = instantTransmission(ctx, rimPos, toShooter, target, full, function()
			if perfect then
				local cel = loadTrack(npc, look and look.celebrate or "Celebrate")
				if cel then
					cel:Play(0.15, 1, 1)
				end
			end
			ctx.returned = true
		end)
		if ok then
			releasePos = target
		else
			teleport = false
		end
	end
	releasePos = releasePos or animShot(ctx, styleName) or (STYLES[styleName] or STYLES.JumpShot)(ctx)
	local tele = styleName == "Telekinesis" and ctx.track ~= nil
	if kiStop then
		kiShell = kiStop()
	end
	local kiTrail = ki and medium and not teleport and KiVFX.BallTrail(ball, ki, kiShell)
	local d = (target - releasePos).Magnitude
	local flight = math.clamp(0.55 + d / 45, 0.7, 1.45)
	local arc = ShotArc.new(releasePos, target, result.ArcHeight + d * 0.06)

	task.spawn(function()
		if teleport then
			local t0 = os.clock()
			while not ctx.returned and os.clock() - t0 < 4 do
				RunService.Heartbeat:Wait()
			end
		elseif ctx.track then
			-- clip đã có follow-through + về tư thế nghỉ; Idle (ưu tiên thấp) tự chạy tiếp bên dưới
			local t0 = os.clock()
			while ctx.track.IsPlaying and os.clock() - t0 < 5 do
				RunService.Heartbeat:Wait()
			end
		else
			Moves.Recover(ctx)
		end
		busy[npc] = nil
	end)

	-- Bóng bay + vệt quỹ đạo mọc dần theo bóng
	local tracer = medium and not tele and not teleport and makeTracer(TRACER_COLOR)
	if teleport then
		-- bóng đã được úp vào đích
	elseif tele then
		telekinesis(ctx, releasePos, target, ki and KiVFX.Presets[ki] and KiVFX.Presets[ki].edge or Color3.fromRGB(170, 90, 255), full)
	else
		animate(flight, function(a)
			ball.CFrame = CFrame.new(arc:At(a)) * CFrame.Angles(-a * 14, 0, 0)
			if tracer then
				arc:ApplyPartial(tracer.beam, tracer.att0, tracer.att1, a)
			end
		end)
	end
	if tracer then
		fadeTracer(tracer, 0.4)
	end
	if kiTrail then
		kiTrail()
	end

	-- Kết quả
	if result.Made then
		if result.Name == "Bad" then
			playSound("Rim", ball.Position, full)
			local bounce = ShotArc.new(ball.Position, rimPos + Vector3.new(0, 0.2, 0), 1.3)
			animate(0.3, function(a)
				ball.CFrame = CFrame.new(bounce:At(a))
			end)
		end
		playSound("Swish", rimPos, full)
		shakeNet(hoop, result.Name == "Perfect" and 1.4 or 1)
		local top = ball.Position
		animate(0.25, function(a)
			ball.CFrame = CFrame.new(top - Vector3.new(0, 3.2 * a, 0))
		end)
		if full and result.Name ~= "Bad" then
			rimFlash(hoop, result.Color)
		end
		if full then
			local big = result.Name == "Perfect"
			popup(hoop, rimPos, result.Label, "+$" .. tostring(payout), result.Color, big)
			if big then
				burst(rimPos, result.Color, 45, 8)
				ringPulse(rimPos, result.Color, 9)
				if ballCfg.Impact then
					burst(rimPos, ballCfg.Impact, 20, 5)
				end
				if not stoic then
					BallerRig.SetFace(npc, "Hype")
				end
				if ctx.track and not teleport then
					local cel = loadTrack(npc, look and look.celebrate or "Celebrate")
					if cel then
						cel:Play(0.15, 1, 1)
					end
				end
				-- Pikolo: không đổi sắc mặt, chỉ hào quang bùng lên
				if stoic and ki then
					KiVFX.PowerUp(npc, ki, KI_SHOT)
				end
			elseif result.Name == "Great" then
				burst(rimPos, result.Color, 18, 6)
				ringPulse(rimPos, result.Color, 6)
			end
			-- nhân vật có hào quang: hiệu ứng ghi điểm riêng theo màu hào quang
			if ki and result.Name ~= "Bad" then
				KiVFX.Impact(rimPos, ki, big and 1.4 or 1)
			end
			if fxColor and result.Name ~= "Bad" then
				burst(rimPos, fxColor, 14, 7)
				-- Mythic trở lên: sóng nổ ở rổ mỗi lần ghi điểm
				if rank >= 6 then
					ringPulse(rimPos, fxColor, 14)
					burst(rimPos, Color3.new(1, 1, 1), 24, 12)
				end
			end
		end
		task.spawn(function()
			local p = ball.Position
			animate(0.35, function(a)
				ball.CFrame = CFrame.new(p - Vector3.new(0, 4 * a * a, 0))
			end)
			ball:Destroy()
		end)
	else
		playSound("Rim", ball.Position, full)
		if full then
			popup(hoop, rimPos, result.Label, "", result.Color, false)
		end
		local landing = rimPos + toShooter * rng(4, 8) + side * rng(-5, 5)
		landing = Vector3.new(landing.X, base.Position.Y + 0.75, landing.Z)
		local out = ShotArc.new(ball.Position, landing, 2.5)
		animate(0.6, function(a)
			ball.CFrame = CFrame.new(out:At(a))
		end)
		playSound("Bounce", ball.Position, full)
		ball:Destroy()
	end

	-- trả lại biểu cảm mặc định
	if full and record and not stoic then
		task.delay(result.Name == "Perfect" and 1.2 or 0.3, function()
			if npc.Parent then
				BallerRig.SetFace(npc, defaultFace)
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Chỉ chủ plot thấy nút mở khoá slot của plot đó
---------------------------------------------------------------------------
local function filterPrompt(obj)
	if obj:IsA("ProximityPrompt") and obj.Name == "UnlockPrompt" then
		obj.Enabled = obj:GetAttribute("OwnerUserId") == localPlayer.UserId
	end
end
plotsFolder.DescendantAdded:Connect(filterPrompt)
for _, d in ipairs(plotsFolder:GetDescendants()) do
	filterPrompt(d)
end

-- Slot "ready" (đủ điều kiện mở) trong plot của mình nhấp nháy nhẹ
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		if plot:GetAttribute("OwnerUserId") == localPlayer.UserId and plot:FindFirstChild("Slots") then
			for _, pad in ipairs(plot.Slots:GetChildren()) do
				local label = pad:FindFirstChild("SlotLabel")
				local text = label and label:FindFirstChild("Text")
				if text and pad:GetAttribute("SlotState") == "ready" then
					-- đĩa đã ẩn: cho chữ "SLOT n" nhấp nháy xanh khi đủ điều kiện mở
					local k = 0.5 + 0.5 * math.sin(t * 5)
					text.TextColor3 = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(90, 255, 130), k)
				end
			end
		end
	end
end)

-- NPC R15: thở nhẹ (Idle) khi không ném
local function watchNPC(obj)
	if obj:IsA("Model") and obj.Parent and obj.Parent.Name == "NPCs" then
		task.defer(function()
			-- hao quang khi thuong truc cho nhan vat co fx.type = "Ki" (moi rig, KiVFX tu tat khi xa camera)
			local ki = KiVFX.PresetFor(Catalog.ById[obj:GetAttribute("CharacterId")])
			if ki and obj.Parent then
				KiVFX.Aura(obj, ki, KI_IDLE)
			end
			if obj:WaitForChild("Humanoid", 5) and obj:WaitForChild("RightHand", 5) then
				startIdle(obj)
			end
		end)
	end
end
plotsFolder.DescendantAdded:Connect(watchNPC)
for _, d in ipairs(plotsFolder:GetDescendants()) do
	watchNPC(d)
end

-- PROTOTYPE Combat bật -> CombatVisualizer diễn đánh hình nộm thay cho ném bóng (idle + hào quang ở trên vẫn chạy)
local combatOn = require(Config:WaitForChild("Combat")).Enabled
npcShot.OnClientEvent:Connect(function(plotId, slotIndex, resultIndex, payout)
	if combatOn then
		return
	end
	task.spawn(playShot, plotId, slotIndex, resultIndex, payout)
end)
