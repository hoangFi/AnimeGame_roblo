--[[
	CombatVisualizer (client) — PROTOTYPE Config/Combat: NPC đánh hình nộm thay cho ném bóng.

	Nhận cùng NPCShot (plotId, slotIndex, resultIndex, payout) như ShotVisualizer (server không đổi gì về kết quả / tiền).
	Hình nộm đứng chỗ rổ cũ; NPC bắn từ xa / lướt tới / chạy tới đánh rồi về (Combat.Plan, cùng mốc thời gian với server):
	  Miss -> vung hụt · Bad/Good -> trúng · Great -> trúng mạnh · Perfect -> K.O. (hình nộm xoay 1 vòng) + ăn mừng
	Kiểu đánh theo Combat.AttackFor: Punch + chạy · Combo (3 đòn) + lướt · KiBlast (gom khí -> quả cầu khí bay tới) tại chỗ
	Đòn trúng: hình nộm rung (TrainingDummy.Hit), tia lửa, số sát thương, xu văng ra.
	Tuyển được Baller (Recruited) -> hình nộm rơi ra 1 viên ngọc màu rarity kèm cột sáng, bay về người chơi.
	Khi Combat bật: ẩn rổ (chỉ ở client) và ShotVisualizer bỏ qua NPCShot.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Combat = require(Config:WaitForChild("Combat"))
if not Combat.Enabled then
	return
end
local ShotResults = require(Config:WaitForChild("ShotResults"))
local Catalog = require(Config:WaitForChild("Catalog"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Sounds = require(Config:WaitForChild("Sounds"))
local BallerLook = require(Shared:WaitForChild("BallerLook"))
local BallerR15 = require(Shared:WaitForChild("BallerR15"))
local BallerAnims = require(Shared:WaitForChild("BallerAnims"))
local KiVFX = require(Shared:WaitForChild("KiVFX"))
local TrainingDummy = require(Shared:WaitForChild("TrainingDummy"))

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local npcShot = remotes:WaitForChild("NPCShot")
local recruited = remotes:WaitForChild("Recruited")
local villainDefeated = remotes:WaitForChild("VillainDefeated", 10) -- lane phản diện (VillainLanes)

local localPlayer = Players.LocalPlayer
local plotsFolder = Workspace:WaitForChild("PlayerPlots")

local LOD_FULL, LOD_MEDIUM, LOD_MIN = 70, 140, 230
local OWN_PLOT_FULL = 220
local KI_ATTACK = { Hold = 0.8, Idle = 0.15, Peak = 0.55, Scale = 0.5 }
-- góc ngửa tối đa của hình nộm theo kết quả (rad)
local STRENGTH = { Bad = 0.12, Good = 0.2, Great = 0.3, Perfect = 0.42 }
local COINS = { Bad = 3, Good = 5, Great = 8, Perfect = 14 }
local SPARK = Color3.fromRGB(255, 236, 170)
local GOLD = Color3.fromRGB(255, 200, 40)

local fxFolder = Instance.new("Folder")
fxFolder.Name = "CombatFX_Local"
fxFolder.Parent = Workspace

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function rng(a, b)
	return a + math.random() * (b - a)
end

local function fxPart(name, shape, size, color, cf)
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.Neon
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = cf or CFrame.new()
	p.Parent = fxFolder
	return p
end

local function playSound(name, position, enabled)
	local cfg = enabled and Sounds[name]
	if not cfg then
		return
	end
	local holder = fxPart("Sound", nil, Vector3.new(0.1, 0.1, 0.1), Color3.new(), CFrame.new(position))
	holder.Transparency = 1
	local s = Instance.new("Sound")
	s.SoundId = cfg.Id
	s.Volume = cfg.Volume or 0.5
	s.PlaybackSpeed = (cfg.Pitch or 1) * rng(0.92, 1.08)
	s.RollOffMode = Enum.RollOffMode.InverseTapered
	s.RollOffMinDistance = 8
	s.RollOffMaxDistance = 90
	s.Parent = holder
	s:Play()
	task.delay(cfg.Length or 1, function()
		holder:Destroy()
	end)
end

local function burst(position, color, count, speed)
	local holder = fxPart("Burst", nil, Vector3.new(0.2, 0.2, 0.2), color, CFrame.new(position))
	holder.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color)
	pe.LightEmission = 1
	pe.Lifetime = NumberRange.new(0.2, 0.45)
	pe.Speed = NumberRange.new(speed, speed * 2)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Drag = 6
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	pe.Rate = 0
	pe.Parent = holder
	pe:Emit(count)
	task.delay(0.8, function()
		holder:Destroy()
	end)
end

-- vòng sáng loé ra tại điểm trúng, hướng về người đánh
local function impactRing(position, facing, color, size)
	local ring = fxPart("ImpactRing", Enum.PartType.Cylinder, Vector3.new(0.05, 0.4, 0.4), color,
		CFrame.lookAt(position, position + facing) * CFrame.Angles(0, math.pi / 2, 0))
	ring.Transparency = 0.2
	local info = TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(ring, info, { Size = Vector3.new(0.05, size, size), Transparency = 1 }):Play()
	task.delay(0.25, function()
		ring:Destroy()
	end)
end

-- chữ bay lên (số sát thương / kết quả)
local function floatText(position, title, subtitle, color, big)
	local holder = fxPart("Text", nil, Vector3.new(0.2, 0.2, 0.2), color, CFrame.new(position))
	holder.Transparency = 1
	local w, h = big and 260 or (subtitle and 190 or 110), big and 96 or (subtitle and 70 or 42)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(0, 0)
	bb.StudsOffset = Vector3.new(rng(-0.6, 0.6), 1.2, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 160
	bb.LightInfluence = 0
	bb.Parent = holder
	local labels = {}
	local function label(text, y, hh, c)
		local t = Instance.new("TextLabel")
		t.Position = UDim2.fromScale(0, y)
		t.Size = UDim2.fromScale(1, hh)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = text
		t.TextColor3 = c
		t.TextStrokeTransparency = 0
		t.Parent = bb
		table.insert(labels, t)
	end
	label(title, 0, subtitle and 0.6 or 1, color)
	if subtitle then
		label(subtitle, 0.6, 0.4, Color3.fromRGB(110, 255, 110))
	end
	TweenService:Create(bb, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Size = UDim2.fromOffset(w, h) }):Play()
	task.delay(0.2, function()
		local info = TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		TweenService:Create(bb, info, { StudsOffset = bb.StudsOffset + Vector3.new(0, 2.6, 0) }):Play()
		for _, t in ipairs(labels) do
			TweenService:Create(t, info, { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		end
	end)
	task.delay(1.0, function()
		holder:Destroy()
	end)
end

-- xu văng ra khỏi hình nộm, rơi xuống sàn, xoay rồi biến mất
local function coins(position, away, floorY, n)
	local list = {}
	for _ = 1, n do
		local dir = (away + Vector3.new(rng(-1, 1), 0, rng(-1, 1))).Unit
		local c = fxPart("Coin", Enum.PartType.Cylinder, Vector3.new(0.12, 0.5, 0.5), GOLD, CFrame.new(position))
		c.Material = Enum.Material.Metal
		c.Reflectance = 0.25
		table.insert(list, { part = c, v = dir * rng(5, 10) + Vector3.new(0, rng(9, 14), 0), p = position, spin = rng(8, 16) })
	end
	local t0 = os.clock()
	local last = t0
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local now = os.clock()
		local dt = math.min(now - last, 0.05)
		last = now
		local age = now - t0
		for _, c in ipairs(list) do
			c.v += Vector3.new(0, -50 * dt, 0)
			c.p += c.v * dt
			if c.p.Y < floorY + 0.25 then
				c.p = Vector3.new(c.p.X, floorY + 0.25, c.p.Z)
				c.v = Vector3.new(c.v.X * 0.5, math.abs(c.v.Y) * 0.35, c.v.Z * 0.5)
			end
			local k = math.clamp((1.3 - age) / 0.3, 0, 1)
			c.part.Size = Vector3.new(0.12, 0.5 * k, 0.5 * k)
			c.part.CFrame = CFrame.new(c.p) * CFrame.Angles(0, age * c.spin, 0) * CFrame.Angles(0, 0, math.pi / 2)
		end
		if age > 1.3 then
			conn:Disconnect()
			for _, c in ipairs(list) do
				c.part:Destroy()
			end
		end
	end)
end

---------------------------------------------------------------------------
-- Animation (cùng cách nạp clip như ShotVisualizer)
---------------------------------------------------------------------------
local tracks = setmetatable({}, { __mode = "k" })

local function isR15(npc)
	return npc:GetAttribute("RigType") == "R15"
end

local function loadTrack(npc, name)
	local cache = tracks[npc]
	if not cache then
		cache = {}
		tracks[npc] = cache
	end
	if cache[name] ~= nil then
		return cache[name] or nil
	end
	local hum = npc:FindFirstChildOfClass("Humanoid")
	local anim = hum and BallerAnims.Animation(name, function(pose)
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

-- điểm giữa hai bàn tay (gom khí); rig không phải R15 -> trước ngực
local function handsMid(npc)
	if isR15(npc) and npc:FindFirstChild("RightHand") and npc:FindFirstChild("LeftHand") then
		return (npc.RightHand.Position + npc.LeftHand.Position) / 2
	end
	local base = npc:GetAttribute("BaseCF")
	local s = npc:GetAttribute("Scale") or 1
	return (base * CFrame.new(0, 3 * s, -1 * s)).Position
end

-- Quả cầu khí: lớn dần giữa hai tay -> bay vào hình nộm đúng lúc đòn trúng (launchAt / hitAt tính từ t0)
local function kiBlast(npc, dummy, t0, launchAt, hitAt, preset, color, full)
	local orb = fxPart("KiOrb", Enum.PartType.Ball, Vector3.new(0.3, 0.3, 0.3), color, CFrame.new(handsMid(npc)))
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 8
	light.Brightness = 2
	light.Parent = orb
	local stopCharge = full and KiVFX.ChargeBall(orb, preset)
	local stopTrail
	local from
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		if not (orb.Parent and npc.Parent and dummy.Parent) or t >= hitAt then
			conn:Disconnect()
			if stopCharge then stopCharge() end
			if stopTrail then stopTrail() end
			orb:Destroy()
			return
		end
		if t < launchAt then
			local d = 0.3 + 0.75 * math.clamp((t - 0.25) / (launchAt - 0.25), 0, 1)
			orb.Size = Vector3.new(d, d, d)
			orb.CFrame = CFrame.new(handsMid(npc))
		else
			if not from then
				from = orb.Position
				if full then
					stopTrail = KiVFX.BallTrail(orb, preset)
				end
			end
			local u = (t - launchAt) / (hitAt - launchAt)
			orb.CFrame = CFrame.new(from:Lerp(TrainingDummy.HitPoint(dummy), u))
		end
	end)
end

-- Vệt mờ sau lưng khi lướt: bản sao nhạt màu của các Part nhân vật, tan dần
local function afterimage(npc, color)
	for _, d in ipairs(npc:GetDescendants()) do
		if d:IsA("BasePart") and d.Transparency < 0.9 and d.Size.Magnitude > 0.3 and d.Name ~= "HumanoidRootPart" then
			local g = fxPart("Ghost", nil, d.Size, color, d.CFrame)
			g.Transparency = 0.55
			TweenService:Create(g, TweenInfo.new(0.25), { Transparency = 1 }):Play()
			task.delay(0.27, function()
				g:Destroy()
			end)
		end
	end
end

-- Dich chuyen tuc thoi (Goko): an / hien ca model + cac vet soc doc mau nhan vat (cung kieu ShotVisualizer)
local function setHidden(model, hidden)
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = hidden and 1 or 0
		end
	end
end

local IT_COLORS = {
	Color3.fromRGB(245, 124, 0), Color3.fromRGB(21, 101, 192), Color3.fromRGB(20, 20, 20), Color3.fromRGB(250, 215, 185), Color3.new(1, 1, 1),
}

-- out = true: tan ra (bien mat); false: tu lai (hien ra)
local function streakFX(center, height, out)
	local cam = Workspace.CurrentCamera
	local toCam = cam and (cam.CFrame.Position - center) or Vector3.new(0, 0, 1)
	toCam = Vector3.new(toCam.X, 0, toCam.Z)
	toCam = toCam.Magnitude > 0.01 and toCam.Unit or Vector3.new(0, 0, 1)
	local frame = CFrame.lookAt(center, center + toCam)
	local life = out and 0.3 or 0.22
	for i = 1, 18 do
		local c = IT_COLORS[(i - 1) % #IT_COLORS + 1]
		local h = height * rng(0.35, 0.95)
		local body = frame * CFrame.new(rng(-0.9, 0.9), rng(-0.3, 0.3) * height, rng(-0.2, 0.2))
		local smear = body * CFrame.new(rng(-0.25, 0.25), rng(-0.5, 0.5) * height, 0)
		local small, big = Vector3.new(rng(0.08, 0.24), h, 0.04), Vector3.new(0.05, h * 2.4, 0.04)
		local p = fxPart("Streak", nil, out and small or big, c, out and body or smear)
		p.Material = c == Color3.new(1, 1, 1) and Enum.Material.Neon or Enum.Material.SmoothPlastic
		p.Transparency = out and 0.05 or 1
		local goal = out and { CFrame = smear, Size = big, Transparency = 1 } or { CFrame = body, Size = small, Transparency = 0.1 }
		TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, out and Enum.EasingDirection.In or Enum.EasingDirection.Out), goal):Play()
		task.delay(life + 0.05, function()
			p:Destroy()
		end)
	end
end

---------------------------------------------------------------------------
-- Một lượt đánh. Model NPC chỉ dời ở client (server không đổi vị trí); hết lượt luôn về đúng BaseCF.
---------------------------------------------------------------------------
local moving = setmetatable({}, { __mode = "k" })

-- đặt NPC: chân tại pos, mặt nhìn theo look (vector ngang)
local function placeNPC(npc, pos, look)
	npc:PivotTo(CFrame.lookAt(pos, pos + look) * CFrame.new(0, npc:GetAttribute("HipOffset") or 3, 0))
end

-- đi từ a tới b trong dur giây (theo đồng hồ t0 + t1 -> t1 + dur), mặt nhìn look
local function travel(npc, a, b, look, t0, t1, dur, onStep)
	while npc.Parent do
		local u = math.clamp((os.clock() - t0 - t1) / dur, 0, 1)
		local e = u * u * (3 - 2 * u)
		placeNPC(npc, a:Lerp(b, e), look)
		if onStep then
			onStep(u)
		end
		if u >= 1 then
			return
		end
		RunService.RenderStepped:Wait()
	end
end

local function waitUntil(t0, t)
	local dt = t0 + t - os.clock()
	if dt > 0 then
		task.wait(dt)
	end
end

local function playAttack(plotId, slotIndex, resultIndex, payout, damage)
	local t0 = os.clock()
	local plot = plotsFolder:FindFirstChild("Plot_" .. plotId)
	local npc = plot and plot:FindFirstChild("NPCs") and plot.NPCs:FindFirstChild("NPC_" .. slotIndex)
	local dummy = plot and plot:FindFirstChild("Dummies") and plot.Dummies:FindFirstChild("Dummy_" .. slotIndex)
	local base = npc and npc:GetAttribute("BaseCF")
	if not (npc and dummy and base and dummy:GetAttribute("RootCF")) then
		return
	end
	local cam = Workspace.CurrentCamera
	local root = dummy:GetAttribute("RootCF")
	local dist = cam and (cam.CFrame.Position - root.Position).Magnitude or 0
	local own = plot:GetAttribute("OwnerUserId") == localPlayer.UserId
	local full = own and dist <= OWN_PLOT_FULL or dist <= LOD_FULL
	local medium = full or dist <= LOD_MEDIUM
	if dist > LOD_MIN and not own then
		return
	end

	local result = ShotResults[resultIndex]
	local record = Catalog.ById[npc:GetAttribute("CharacterId")]
	local s = npc:GetAttribute("Scale") or 1
	local home = base.Position
	local target = root.Position
	local flat = Vector3.new(target.X - home.X, 0, target.Z - home.Z)
	local plan = Combat.Plan(record, flat.Magnitude, s)
	local attack = plan.attack
	local toDummy = flat.Unit
	local toNpc = (root.LookVector * Vector3.new(1, 0, 1)).Unit -- hình nộm nhìn về NPC
	local preset = KiVFX.PresetFor(record)
	local kiColor = record and record.fx and record.fx.color and Color3.fromHex(record.fx.color) or Color3.fromRGB(200, 230, 255)

	-- Diễn: đi tới -> đánh -> đi về (Ranged: đứng tại chỗ)
	local r15 = isR15(npc) and npc.PrimaryPart ~= nil
	task.spawn(function()
		if moving[npc] then
			return -- lượt trước chưa xong (không nên xảy ra: server chờ hết lượt)
		end
		moving[npc] = true
		local stand = Vector3.new(target.X, home.Y, target.Z) - toDummy * (attack.standoff or Combat.Standoff) * s
		local move = (plan.approach == "Run" or plan.approach == "Dash") and r15
		local teleport = plan.approach == "Teleport" and r15
		local moveTrack = move and loadTrack(npc, plan.approach == "Dash" and "Dash" or "Run")
		local function go(a, b, look, t1, sound)
			if not move then
				return
			end
			if moveTrack then
				moveTrack:Play(0.08, 1, 1)
			end
			playSound(sound, npc.PrimaryPart.Position, full)
			local lastGhost = 0
			travel(npc, a, b, look, t0, t1, plan.travel, plan.approach == "Dash" and full and function(u)
				if u - lastGhost > 0.3 then
					lastGhost = u
					afterimage(npc, kiColor)
				end
			end or nil)
			if moveTrack then
				moveTrack:Stop(0.08)
			end
		end
		go(home, stand, toDummy, 0, "Whoosh")
		if teleport then
			-- 2 ngon tay len tran -> tan thanh vet soc -> hien ra canh hinh nom
			local it = loadTrack(npc, attack.prep)
			if it then
				it:Play(0.15, 1, 1)
			end
			local height = npc:GetExtentsSize().Y
			waitUntil(t0, attack.prepTime)
			playSound("Whoosh", npc.PrimaryPart.Position, full)
			if medium then
				streakFX(npc.PrimaryPart.Position, height, true)
			end
			setHidden(npc, true)
			waitUntil(t0, plan.start)
			if it then
				it:Stop(0)
			end
			placeNPC(npc, stand, toDummy)
			if medium then
				streakFX(stand + Vector3.new(0, height / 2, 0), height, false)
			end
			setHidden(npc, false)
		end
		waitUntil(t0, plan.start)
		local track = r15 and loadTrack(npc, attack.clip)
		if track then
			track:Play(0.08, 1, 1)
		end
		if preset and full then
			KiVFX.PowerUp(npc, preset, KI_ATTACK)
		end
		if plan.launch and medium then
			kiBlast(npc, dummy, t0, plan.launch, plan.hits[1], preset or "Ki", kiColor, full)
		end
		waitUntil(t0, plan.back)
		-- đánh xong: về ngay chỗ cũ (không diễn đoạn đi về)
		if (move or teleport) and track then
			track:Stop(0)
		end
		if npc.Parent then
			npc:PivotTo(base * CFrame.new(0, npc:GetAttribute("HipOffset") or 3, 0))
		end
		moving[npc] = nil
		-- Perfect: ăn mừng sau khi đã về chỗ
		if result.Name == "Perfect" and r15 and npc.Parent then
			local look = record and record.look
			local cel = loadTrack(npc, look and look.celebrate or "Celebrate")
			if cel then
				cel:Play(0.15, 1, 1)
			end
		end
	end)

	-- Đòn trúng (cùng mốc thời gian với server)
	local n = #plan.hits
	for i, t in ipairs(plan.hits) do
		task.delay(t, function()
			if not dummy.Parent then
				return
			end
			local last = i == n
			local pos = TrainingDummy.HitPoint(dummy)
			if not result.Made then
				playSound("Whoosh", pos, full)
				if last then
					TrainingDummy.Hit(dummy, 0.04)
					floatText(pos + Vector3.new(0, 1.5 * s, 0), result.Label, nil, result.Color, false)
				end
				return
			end
			local strength = (STRENGTH[result.Name] or 0.2) * (last and 1 or 0.55)
			local villain = dummy:GetAttribute("Villain") ~= nil
			-- phản diện: K.O. chỉ khi thật sự bị hạ (VillainDefeated), Perfect chỉ là đòn mạnh
			local ko = last and result.Name == "Perfect" and not villain
			TrainingDummy.Hit(dummy, strength, { spin = ko and 1 or nil })
			if plan.launch then
				if medium then
					KiVFX.Impact(pos, preset or "Ki", ko and 0.9 or 0.6)
				end
				playSound("KiBoom", pos, full)
			else
				playSound("Punch", pos, full)
			end
			if medium then
				burst(pos, SPARK, last and 16 or 8, 10)
				impactRing(pos, toNpc, last and result.Color or SPARK, (last and 3.2 or 2) * s)
			end
			-- số sát thương mỗi đòn: phản diện = sát thương thật server gửi (damage); hình nộm = số tượng trưng theo tiền
			local dmg = damage and math.max(1, math.floor(damage / n + 0.5)) or math.max(1, math.floor(payout * 10 / n * rng(0.85, 1.15)))
			if damage then
				floatText(pos + Vector3.new(rng(-0.8, 0.8) * s, -0.4 * s, 0), "-" .. BallerLook.Format(dmg), nil, Color3.fromRGB(255, 90, 80), false)
			end
			if not last then
				if not damage then
					floatText(pos, tostring(dmg), nil, Color3.new(1, 1, 1), false)
				end
			else
				local big = result.Name == "Great" or result.Name == "Perfect"
				floatText(pos + Vector3.new(0, 1.2 * s, 0), ko and "K.O.!" or result.Label, "+$" .. BallerLook.Format(payout),
					result.Color, big)
				if full then
					coins(pos, -toNpc, root.Position.Y, COINS[result.Name] or 4)
				end
			end
		end)
	end
end

---------------------------------------------------------------------------
-- Rơi vật phẩm: tuyển được Baller -> viên ngọc màu rarity + cột sáng rơi ra từ hình nộm, bay về người chơi
---------------------------------------------------------------------------
local function ownDummy(slot)
	for _, plot in ipairs(plotsFolder:GetChildren()) do
		if plot:GetAttribute("OwnerUserId") == localPlayer.UserId then
			local folder = plot:FindFirstChild("Dummies")
			return folder and folder:FindFirstChild("Dummy_" .. tostring(slot))
		end
	end
end

local function dropLoot(recruit)
	local dummy = ownDummy(recruit.slot)
	if not (dummy and dummy:GetAttribute("RootCF")) then
		return
	end
	local root = dummy:GetAttribute("RootCF")
	local s = dummy:GetAttribute("Scale") or 1
	local data = Rarities.Data[recruit.rarity]
	local color = data and data.Color or Color3.new(1, 1, 1)
	local from = TrainingDummy.HitPoint(dummy)
	local side = root.RightVector * (math.random() < 0.5 and -1 or 1)
	local land = root.Position + side * 2.2 * s - root.LookVector * 0.8 * s + Vector3.new(0, 0.9 * s, 0)

	local gem = fxPart("LootGem", nil, Vector3.new(0.7, 0.7, 0.7) * s, color, CFrame.new(from))
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = 12
	light.Brightness = 3
	light.Parent = gem
	local beam = fxPart("LootBeam", Enum.PartType.Cylinder, Vector3.new(14, 0.5 * s, 0.5 * s), color,
		CFrame.new(land + Vector3.new(0, 7, 0)) * CFrame.Angles(0, 0, math.pi / 2))
	beam.Transparency = 1
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(180, 34)
	bb.StudsOffset = Vector3.new(0, 1.4 * s, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Parent = gem
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = string.upper(recruit.rarity or "") .. " DROP!"
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.Parent = bb
	burst(from, color, 24, 12)

	local t0 = os.clock()
	local conn
	conn = RunService.RenderStepped:Connect(function()
		local age = os.clock() - t0
		local cf
		if age < 0.55 then -- văng ra theo đường cong rồi chạm đất
			local u = age / 0.55
			local p = from:Lerp(land, u) + Vector3.new(0, 3.5 * s * 4 * u * (1 - u), 0)
			cf = CFrame.new(p) * CFrame.Angles(age * 9, age * 7, 0)
			beam.Transparency = 1
		elseif age < 2.4 then -- lơ lửng + cột sáng
			local k = age - 0.55
			cf = CFrame.new(land + Vector3.new(0, 0.25 * s * math.sin(k * 5), 0)) * CFrame.Angles(0.6, k * 3, 0.6)
			beam.Transparency = 0.55 + 0.2 * math.sin(k * 8)
		else -- hút về người chơi
			local u = math.clamp((age - 2.4) / 0.45, 0, 1)
			local hrp = localPlayer.Character and localPlayer.Character:FindFirstChild("HumanoidRootPart")
			local target = hrp and (hrp.Position - land).Magnitude < 200 and hrp.Position or land + Vector3.new(0, 6, 0)
			cf = CFrame.new(land:Lerp(target, u * u)) * CFrame.Angles(0.6, age * 3, 0.6)
			gem.Size = Vector3.new(0.7, 0.7, 0.7) * s * (1 - 0.6 * u)
			beam.Transparency = 0.75 + 0.25 * u
			if u >= 1 then
				conn:Disconnect()
				burst(target, color, 14, 6)
				gem:Destroy()
				beam:Destroy()
				return
			end
		end
		gem.CFrame = cf
	end)
end

---------------------------------------------------------------------------
-- Ẩn rổ (chỉ client): Hoop / Hoops/Hoop_n trong mỗi plot
---------------------------------------------------------------------------
local function hideHoopThing(d)
	if not (d:FindFirstAncestor("Hoops") or d:FindFirstAncestor("Hoop")) then
		return
	end
	if d:IsA("BasePart") then
		d.LocalTransparencyModifier = 1
		d.Transparency = 1
		d.CanCollide = false
		d.CastShadow = false
	elseif d:IsA("Decal") or d:IsA("Texture") then
		d.Transparency = 1
	elseif d:IsA("SurfaceGui") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Beam")
		or d:IsA("Trail") or d:IsA("Light") then
		d.Enabled = false
	end
end
plotsFolder.DescendantAdded:Connect(hideHoopThing)
for _, d in ipairs(plotsFolder:GetDescendants()) do
	hideHoopThing(d)
end

npcShot.OnClientEvent:Connect(function(plotId, slotIndex, resultIndex, payout, damage)
	task.spawn(playAttack, plotId, slotIndex, resultIndex, payout, damage)
end)

---------------------------------------------------------------------------
-- Lane phản diện: bị hạ -> xoay ngã + mờ dần, chữ DEFEATED + tiền thưởng, lên cấp / qua lane thì báo to
---------------------------------------------------------------------------
local BOSS_COLOR = Color3.fromRGB(255, 80, 50)
local function onDefeated(plotId, slotIndex, info)
	local plot = plotsFolder:FindFirstChild("Plot_" .. tostring(plotId))
	local dummy = plot and plot:FindFirstChild("Dummies") and plot.Dummies:FindFirstChild("Dummy_" .. tostring(slotIndex))
	if not (dummy and dummy:GetAttribute("RootCF")) or type(info) ~= "table" then
		return
	end
	local root = dummy:GetAttribute("RootCF")
	local s = dummy:GetAttribute("Scale") or 1
	local cam = Workspace.CurrentCamera
	local own = plot:GetAttribute("OwnerUserId") == localPlayer.UserId
	local dist = cam and (cam.CFrame.Position - root.Position).Magnitude or 0
	if dist > LOD_MIN and not own then
		return
	end
	local pos = TrainingDummy.HitPoint(dummy)
	TrainingDummy.Hit(dummy, 0.5, { spin = 1 })
	playSound("KiBoom", pos, own or dist <= LOD_FULL)
	burst(pos, info.boss and BOSS_COLOR or GOLD, info.boss and 40 or 22, 14)
	floatText(pos + Vector3.new(0, 2 * s, 0), info.boss and "BOSS DOWN!" or "DEFEATED!",
		(info.cash and info.cash > 0) and ("+$" .. BallerLook.Format(info.cash)) or nil, info.boss and BOSS_COLOR or GOLD, true)
	if own or dist <= LOD_FULL then
		coins(pos, root.LookVector, root.Position.Y, info.boss and 22 or 10)
	end
	-- mờ dần (chỉ client); server thay model mới sau Villains.RespawnTime
	task.delay(0.35, function()
		local fade = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, d in ipairs(dummy:GetDescendants()) do
			if d:IsA("BasePart") then
				TweenService:Create(d, fade, { LocalTransparencyModifier = 1 }):Play()
			elseif d:IsA("BillboardGui") then
				d.Enabled = false
			end
		end
	end)
	if own and (info.tierUp or info.cleared) then
		task.delay(0.9, function()
			local title = info.cleared and "LANE CLEARED!" or ("LEVEL UP!")
			local sub = info.cleared and "Boss farm unlocked" or ("Next: " .. tostring(info.nextName))
			floatText(root.Position + Vector3.new(0, 7.5 * s, 0), title, sub, info.cleared and GOLD or Color3.fromRGB(120, 200, 255), true)
			burst(root.Position + Vector3.new(0, 3 * s, 0), Color3.fromRGB(255, 255, 255), 30, 16)
		end)
	end
end
if villainDefeated then
	villainDefeated.OnClientEvent:Connect(function(plotId, slotIndex, info)
		task.spawn(onDefeated, plotId, slotIndex, info)
	end)
end

-- phản diện mới xuất hiện: loé sáng ở chân
plotsFolder.DescendantAdded:Connect(function(d)
	if d:IsA("Model") and d.Parent and d.Parent.Name == "Dummies" then
		task.defer(function()
			local root = d:GetAttribute("RootCF")
			if root and d:GetAttribute("Villain") then
				local s = d:GetAttribute("Scale") or 1
				burst(root.Position + Vector3.new(0, 1.5 * s, 0), d:GetAttribute("Boss") and BOSS_COLOR or Color3.fromRGB(190, 120, 255), 18, 9)
			end
		end)
	end
end)
recruited.OnClientEvent:Connect(function(recruit)
	if type(recruit) == "table" then
		task.spawn(dropLoot, recruit)
	end
end)
