--[[
	RecruitCutscene (client): cảnh tuyển quân kiểu điện ảnh khi NPC tuyển được Baller Legendary+ (RecruitController).
	Tham khảo nhịp "Throw Food For Animals" + yêu cầu của chủ game (2026-11-29):

	  0. Mờ đen → chuyển sang một sân bóng trong nhà riêng (dựng cục bộ ở xa, chỉ client này thấy)
	  1. Baller vừa tuyển chạy lại gần rổ, vừa chạy vừa dắt bóng (tay phải), máy quay bám ngang
	     người (side profile) / sau lưng — KHÔNG thấy mặt (decal mặt ẩn tới cảnh cuối)
	  2. Đứng lại, đảo bóng qua háng 3 lần (đổi chân trước mỗi lần) + 1 lần crossover về tay phải
	  3. Jump shot đúng kỹ thuật (BEEF: Balance · Eyes · Elbow · Follow-through):
	       dip bóng về ngang hông → đưa lên set point trên trán, khuỷu tay ném dưới bóng, tay trái đỡ cạnh
	       → bật nhảy, duỗi tay ném cùng lúc duỗi chân → nhả bóng gần đỉnh cú nhảy, búng cổ tay
	       (gooseneck), tay đỡ không đẩy → giữ follow-through tới khi bóng vào rổ
	  4. Cắt đen → Baller đứng quay lưng dưới đèn, một tay kẹp bóng sát hông, quay nửa người + đầu
	     lại nhìn máy quay (mặt hiện ra) → opts.onReveal() để UI hiện tên / tỉ lệ
	  5. Giữ cảnh tới khi opts.isDone() → mờ đen → trả camera

	Tư thế đặt thẳng bằng BallerRig.Pose mỗi khung hình (không cần animation đã publish → chạy cả
	trong game thật). Dùng được cho rig R15 lẫn rig khối cũ (BallerRig hỗ trợ cùng bộ tham số).

	RecruitCutscene.Play(recruit, plot, opts) -> ok   (yield tới khi xong; lỗi → trả false để dùng thẻ cũ)
	  recruit = { id, name, rarity, ... } (sự kiện Recruited của NPCService)
	  opts.onReveal()  gọi 1 lần khi Baller bắt đầu quay đầu lại
	  opts.isDone()    true → kết thúc cảnh cuối
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local MaterialService = game:GetService("MaterialService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Catalog = require(Config:WaitForChild("Catalog"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Sounds = require(Config:WaitForChild("Sounds"))
local Basketballs = require(Config:WaitForChild("Basketballs"))
local BallFactory = require(Shared:WaitForChild("BallFactory"))
local BallerRig = require(Shared:WaitForChild("BallerRig"))
local BallerLook = require(Shared:WaitForChild("BallerLook"))
local ShotArc = require(Shared:WaitForChild("ShotArc"))
local ShotPoses = require(Shared:WaitForChild("ShotPoses"))

local player = Players.LocalPlayer

local RecruitCutscene = {}

-- Sân dựng ở xa trên cao. Toạ độ "local": vành rổ ở (0, ~10, 0), sân trải về phía +Z.
local STAGE = CFrame.new(0, 1400, 0)
local R, L = 1, -1

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function W(x, y, z)
	return (STAGE * CFrame.new(x, y, z)).Position
end

local function lerp(a, b, t)
	return a + (b - a) * t
end

local function smooth(a)
	a = math.clamp(a, 0, 1)
	return a * a * (3 - 2 * a)
end

local function lerpPose(p0, p1, t)
	local out = {}
	for k, v in pairs(p1) do
		out[k] = lerp(p0[k] or 0, v, t)
	end
	for k, v in pairs(p0) do
		if out[k] == nil then
			out[k] = lerp(v, 0, t)
		end
	end
	return out
end

local function with(p, extra)
	local o = table.clone(p)
	for k, v in pairs(extra) do
		o[k] = v
	end
	return o
end

local function runFor(duration, step)
	local t0 = os.clock()
	while true do
		local t = math.min(os.clock() - t0, duration)
		step(t, duration > 0 and t / duration or 1)
		if t >= duration then
			return
		end
		RunService.RenderStepped:Wait()
	end
end

local function playSound(name, position)
	local cfg = Sounds[name]
	if not cfg then
		return
	end
	local att = Instance.new("Attachment")
	att.CFrame = CFrame.new(position)
	att.Parent = Workspace.Terrain
	local s = Instance.new("Sound")
	s.SoundId = cfg.Id
	s.Volume = cfg.Volume or 0.5
	s.PlaybackSpeed = (cfg.Pitch or 1) * (0.95 + math.random() * 0.1)
	s.Parent = att
	s:Play()
	task.delay(cfg.Length or 1, function()
		att:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Tư thế (cùng tham số BallerRig / BallerR15: crouch, jump, split, tuck, back, turn, waist, waistPitch,
-- head, headYaw, armL/R, elbowL/R, wristL/R, armSpreadL/R, armInL/R)
---------------------------------------------------------------------------
local POSE = {
	DIP = ShotPoses.DIP, SET = ShotPoses.SET, RELEASE = ShotPoses.RELEASE, FOLLOW = ShotPoses.FOLLOW, LAND = ShotPoses.LAND,
}
-- cảnh cuối: đứng quay lưng, tay phải kẹp bóng sát hông
POSE.HOLD = { crouch = 0.04, armR = 0.22, elbowR = 1.05, armInR = 0.05, armSpreadR = 0.16, wristR = 0.25, armL = 0.1,
	elbowL = 0.25, armSpreadL = 0.06, head = 0.02 }
-- quay nửa người + đầu qua vai phải nhìn lại máy quay (đứng phía sau-phải)
POSE.LOOKBACK = with(POSE.HOLD, { turn = -0.3, waist = -0.5, headYaw = -0.95, head = -0.06 })

local btlStance = ShotPoses.Between

---------------------------------------------------------------------------
-- Sân + UI điện ảnh
---------------------------------------------------------------------------
local stage, stageRim, revealLight

local function part(props)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in pairs(props) do
		p[k] = v
	end
	p.Parent = stage
	return p
end

local function studVariant(p, name, fallback)
	if MaterialService:FindFirstChild("Stud_" .. name) then
		p.Material = Enum.Material.Plastic
		p.MaterialVariant = "Stud_" .. name
		p.Color = Color3.new(1, 1, 1)
	else
		p.Color = fallback
	end
end

local function line(x0, z0, x1, z1)
	local a, b = W(x0, 0.06, z0), W(x1, 0.06, z1)
	part({ Name = "Line", Size = Vector3.new(0.35, 0.05, (b - a).Magnitude + 0.35), CFrame = CFrame.lookAt((a + b) / 2, b),
		Color = Color3.fromRGB(255, 241, 219) })
end

local function buildStage(plot)
	if stage then
		stage:Destroy()
	end
	stage = Instance.new("Folder")
	stage.Name = "RecruitStage_Local"
	stage.Parent = Workspace

	-- sàn + vạch
	local floor = part({ Name = "Floor", Size = Vector3.new(56, 1, 86), CFrame = STAGE * CFrame.new(0, -0.5, 26) })
	studVariant(floor, "Court", Color3.fromHex("586A88"))
	local key = part({ Name = "Key", Size = Vector3.new(14, 0.04, 20), CFrame = STAGE * CFrame.new(0, 0.02, 6) })
	studVariant(key, "CourtKey", Color3.fromHex("E6A34E"))
	line(-27, -4, 27, -4)
	line(-27, -4, -27, 68)
	line(27, -4, 27, 68)
	line(-7, -4, -7, 16)
	line(7, -4, 7, 16)
	line(-7, 16, 7, 16)
	line(-27, 43, 27, 43)
	local R3, n = 22, 18
	for i = 0, n - 1 do
		local a0 = math.rad(-78 + 156 * i / n)
		local a1 = math.rad(-78 + 156 * (i + 1) / n)
		line(math.sin(a0) * R3, math.cos(a0) * R3, math.sin(a1) * R3, math.cos(a1) * R3)
	end

	-- nhà thi đấu tối: tường + trần (ánh nắng không lọt vào), đèn trần chiếu xuống sân
	local wall = Color3.fromRGB(24, 27, 40)
	part({ Name = "WallBack", Size = Vector3.new(60, 40, 1), CFrame = STAGE * CFrame.new(0, 20, -17.5), Color = wall })
	part({ Name = "WallFront", Size = Vector3.new(60, 40, 1), CFrame = STAGE * CFrame.new(0, 20, 69.5), Color = wall })
	part({ Name = "WallL", Size = Vector3.new(1, 40, 88), CFrame = STAGE * CFrame.new(-29.5, 20, 26), Color = wall })
	part({ Name = "WallR", Size = Vector3.new(1, 40, 88), CFrame = STAGE * CFrame.new(29.5, 20, 26), Color = wall })
	part({ Name = "Ceiling", Size = Vector3.new(60, 1, 88), CFrame = STAGE * CFrame.new(0, 40, 26), Color = wall })
	part({ Name = "Floor2", Size = Vector3.new(60, 1, 88), CFrame = STAGE * CFrame.new(0, -1.2, 26), Color = wall })
	for _, z in ipairs({ 2, 20, 38 }) do
		local lamp = part({ Name = "Lamp", Size = Vector3.new(6, 0.4, 2), CFrame = STAGE * CFrame.new(0, 39.3, z),
			Color = Color3.fromRGB(255, 238, 200), Material = Enum.Material.Neon })
		local s = Instance.new("SpotLight")
		s.Face = Enum.NormalId.Bottom
		s.Brightness = 3
		s.Range = 60
		s.Angle = 80
		s.Color = Color3.fromRGB(255, 236, 205)
		s.Shadows = true
		s.Parent = lamp
	end
	-- đèn riêng cho cảnh cuối (bật lúc reveal)
	local rl = part({ Name = "RevealLamp", Size = Vector3.new(1, 1, 1), Transparency = 1, CFrame = STAGE * CFrame.new(0, 16, 25) })
	revealLight = Instance.new("SpotLight")
	revealLight.Face = Enum.NormalId.Bottom
	revealLight.Brightness = 0
	revealLight.Range = 24
	revealLight.Angle = 45
	revealLight.Shadows = true
	revealLight.Parent = rl

	-- rổ: copy rổ đang dùng trên plot của người chơi (đúng tầng rổ), đặt sao cho mặt trước hướng về +Z
	local hoop = plot and plot:FindFirstChild("Hoop")
	local rim = hoop and hoop:FindFirstChild("Rim")
	if not rim then
		return false
	end
	local spots = plot:FindFirstChild("ThrowSpots")
	local spot = spots and spots:FindFirstChild("Spot_1")
	local bbCF, bbSize = hoop:GetBoundingBox()
	local groundY = bbCF.Position.Y - bbSize.Y / 2
	local out = spot and (spot.Position - rim.Position) or -hoop:GetPivot().LookVector
	out = Vector3.new(out.X, 0, out.Z)
	out = out.Magnitude > 0.01 and out.Unit or Vector3.new(0, 0, 1)
	local rimFlat = Vector3.new(rim.Position.X, groundY, rim.Position.Z)
	local fPlot = CFrame.lookAt(rimFlat, rimFlat + out)
	local fStage = CFrame.lookAt(W(0, 0, 0), W(0, 0, 1))
	local h = hoop:Clone()
	for _, d in ipairs(h:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
		end
	end
	h:PivotTo(fStage * fPlot:ToObjectSpace(hoop:GetPivot()))
	h.Parent = stage
	stageRim = (fStage * fPlot:ToObjectSpace(rim.CFrame)).Position
	return true
end

-- UI: viền điện ảnh trên/dưới + màn đen để cắt cảnh (DisplayOrder cao hơn UI ném)
local cine, barTop, barBottom, black
local function ensureUI()
	if cine and cine.Parent then
		return
	end
	cine = Instance.new("ScreenGui")
	cine.Name = "CinemaUI"
	cine.IgnoreGuiInset = true
	cine.ResetOnSpawn = false
	cine.DisplayOrder = 20
	cine.Parent = player:WaitForChild("PlayerGui")
	local function bar(y, anchorY)
		local f = Instance.new("Frame")
		f.BackgroundColor3 = Color3.new(0, 0, 0)
		f.BorderSizePixel = 0
		f.AnchorPoint = Vector2.new(0, anchorY)
		f.Position = UDim2.fromScale(0, y)
		f.Size = UDim2.fromScale(1, 0)
		f.Parent = cine
		return f
	end
	barTop = bar(0, 0)
	barBottom = bar(1, 1)
	black = Instance.new("Frame")
	black.BackgroundColor3 = Color3.new(0, 0, 0)
	black.BorderSizePixel = 0
	black.Size = UDim2.fromScale(1, 1)
	black.BackgroundTransparency = 1
	black.Visible = false
	black.ZIndex = 5
	black.Parent = cine
end

local function fadeBlack(to, t)
	black.Visible = true
	local tw = TweenService:Create(black, TweenInfo.new(t, Enum.EasingStyle.Quad), { BackgroundTransparency = to })
	tw:Play()
	tw.Completed:Wait()
	if to >= 1 then
		black.Visible = false
	end
end

local function bars(show)
	local h = show and 0.1 or 0
	TweenService:Create(barTop, TweenInfo.new(0.35), { Size = UDim2.fromScale(1, h) }):Play()
	TweenService:Create(barBottom, TweenInfo.new(0.35), { Size = UDim2.fromScale(1, h) }):Play()
end

---------------------------------------------------------------------------
-- Diễn viên
---------------------------------------------------------------------------
local function buildActor(recruit)
	local record = Catalog.ById[recruit.id]
	if not record then
		return nil
	end
	local m = BallerRig.Build(BallerLook.Spec(record), Rarities.Data[record.rarity].Color, {})
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BillboardGui") then
			d:Destroy() -- bảng tên trên đầu: tên chỉ lộ ở cảnh cuối
		end
	end
	m.Name = "Actor"
	m.Parent = stage
	return m
end

-- ẩn / hiện mặt (decal trên Head / FaceHead, SurfaceGui mặt của rig khối)
local function setFace(m, visible)
	for _, d in ipairs(m:GetDescendants()) do
		local par = d.Parent
		if par and (par.Name == "Head" or par.Name == "FaceHead") then
			if d:IsA("Decal") then
				if not visible then
					d:SetAttribute("CineT", d:GetAttribute("CineT") or d.Transparency)
					d.Transparency = 1
				else
					d.Transparency = d:GetAttribute("CineT") or 0
				end
			elseif d:IsA("SurfaceGui") then
				d.Enabled = visible
			end
		end
	end
end

local function place(m, baseCF, pose)
	m:SetAttribute("BaseCF", baseCF)
	if m:GetAttribute("RigType") == "R15" then
		m:PivotTo(baseCF * CFrame.new(0, m:GetAttribute("HipOffset") or 3, 0))
	end
	BallerRig.Pose(m, pose)
end

---------------------------------------------------------------------------
-- Diễn
---------------------------------------------------------------------------
function RecruitCutscene.Play(recruit, plot, opts)
	opts = opts or {}
	ensureUI()
	local cam = Workspace.CurrentCamera
	local oldFov = cam.FieldOfView

	-- 0. mờ đen, ẩn UI khác, dựng sân + diễn viên
	bars(true)
	fadeBlack(0, 0.3)
	local hiddenGuis = {}
	for _, g in ipairs(player.PlayerGui:GetChildren()) do
		if g:IsA("ScreenGui") and g.Enabled and g ~= cine and g.Name ~= "RecruitUI" then
			g.Enabled = false
			hiddenGuis[#hiddenGuis + 1] = g
		end
	end
	local okStage = buildStage(plot)
	local actor = okStage and buildActor(recruit)
	local function cleanup()
		if stage then
			stage:Destroy()
			stage = nil
		end
		for _, g in ipairs(hiddenGuis) do
			if g.Parent then
				g.Enabled = true
			end
		end
		cam.FieldOfView = oldFov
		cam.CameraType = Enum.CameraType.Custom
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
		bars(false)
		fadeBlack(1, 0.35)
	end
	if not actor then
		cleanup()
		return false
	end
	setFace(actor, false)
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 55

	local ball = BallFactory.Create(plot:GetAttribute("Ball") or Basketballs.Default, { trail = false, idle = false })
	ball.Anchored = true
	ball.CanCollide = false
	ball.Parent = stage
	local r = ball.Size.X * 0.5
	local rarityColor = Rarities.Data[recruit.rarity] and Rarities.Data[recruit.rarity].Color or Color3.new(1, 1, 1)

	local function handBall(side, pose)
		return BallerRig.Hand(actor, side, pose) - Vector3.new(0, r * 0.85, 0)
	end
	local function topBall(pose, baseCF)
		return BallerRig.Hand(actor, R, pose) + Vector3.new(0, r * 0.95, 0) + baseCF.LookVector * 0.15
	end
	local function look(eye, at)
		cam.CFrame = CFrame.lookAt(eye, at)
	end
	local rimFlat = Vector3.new(stageRim.X, W(0, 0, 0).Y, stageRim.Z)
	local function faceRim(pos)
		return CFrame.lookAt(pos, Vector3.new(rimFlat.X, pos.Y, rimFlat.Z))
	end

	local ok, err = pcall(function()
		-- 1. chạy + dắt bóng (tay phải), máy quay bám ngang bên phải, hơi sau lưng, góc thấp
		local A0, A1 = W(-5, 0, 40), W(-1.6, 0, 19)
		local STRIDE, BOUNCE = 0.62, 0.62
		local last
		local bounced = -1
		place(actor, faceRim(A0), {})
		fadeBlack(1, 0.3)
		runFor(2.2, function(t, u)
			local s = 1 - (1 - u) ^ 1.35 -- chậm dần ở cuối
			local base = faceRim(A0:Lerp(A1, s))
			local ph = (t % STRIDE) / STRIDE * math.pi * 2
			local b = (t % BOUNCE) / BOUNCE
			local push = b < 0.18 and smooth(b / 0.18) or (b < 0.85 and 1 - smooth((b - 0.18) / 0.67) or 0)
			local pose = {
				crouch = 0.3, split = 0.5 * math.sin(ph) * (1 - u * 0.4), jump = 0.14 * math.abs(math.sin(ph)), back = -0.14,
				armL = 0.35 - 0.4 * math.sin(ph), elbowL = 1.15, armSpreadL = 0.12, head = -0.06,
				armR = 0.6 - 0.28 * push, elbowR = 0.75 - 0.45 * push, wristR = 0.55 * push, armSpreadR = 0.14,
			}
			place(actor, base, pose)
			local hand = handBall(R, pose)
			local floorPt = (base * CFrame.new(0.95, r, -1.7)).Position
			if b < 0.5 then
				ball.CFrame = CFrame.new(hand:Lerp(floorPt, (b / 0.5) ^ 2))
			else
				ball.CFrame = CFrame.new(floorPt:Lerp(hand, 1 - (1 - (b - 0.5) / 0.5) ^ 2))
			end
			local k = math.floor(t / BOUNCE + 0.5)
			if b >= 0.5 and k ~= bounced then
				bounced = k
				playSound("Bounce", floorPt)
			end
			look((base * CFrame.new(7.5, 2.4, 4.5)).Position, (base * CFrame.new(0, 2.4, -2.5)).Position)
			last = pose
		end)

		-- 2. đảo bóng qua háng x3 (đổi chân mỗi lần) + crossover về tay phải; máy quay thấp ngang hông
		local A2 = W(-1.2, 0, 17)
		local moves = {
			{ from = R, to = L, stance = 1, btl = true },
			{ from = L, to = R, stance = -1, btl = true },
			{ from = R, to = L, stance = 1, btl = true },
			{ from = L, to = R, stance = 0, btl = false },
		}
		local MOVE = 0.32
		for i, mv in ipairs(moves) do
			local prev = last
			local target = mv.btl and btlStance(mv.stance, mv.from) or ShotPoses.CROSS
			local huss = false
			runFor(MOVE, function(_, u)
				local g = (i - 1 + u) / #moves
				local base = faceRim(A1:Lerp(A2, g))
				local pose = lerpPose(prev, target, smooth(u / 0.45))
				place(actor, base, pose)
				local floorPt = mv.btl and (base * CFrame.new(0, r, -0.2)).Position or (base * CFrame.new(0, r, -1.15)).Position
				local from, to = handBall(mv.from, pose), handBall(mv.to, pose)
				if u < 0.5 then
					ball.CFrame = CFrame.new(from:Lerp(floorPt, (u / 0.5) ^ 2))
				else
					ball.CFrame = CFrame.new(floorPt:Lerp(to, 1 - (1 - (u - 0.5) / 0.5) ^ 2))
				end
				if not huss and u > 0.1 then
					huss = true
					playSound("Huss", floorPt)
				end
				if u >= 0.5 and huss ~= "b" then
					huss = "b"
					playSound("Bounce", floorPt)
				end
				local orbit = (i - 1 + u) / #moves
				look((base * CFrame.new(7, 2.1, lerp(2.2, -0.2, orbit))).Position, (base * CFrame.new(0, 2, -0.6)).Position)
				last = pose
			end)
		end

		-- 3. jump shot: dip → set point → nhả bóng ở đỉnh → follow-through
		local shooter = faceRim(A2)
		local function shotCam(at)
			look((shooter * CFrame.new(4.8, 4.6, 9.5)).Position, at)
		end
		local head = (shooter * CFrame.new(0, 4.6, 0)).Position
		local prev = last
		runFor(0.22, function(_, u)
			local pose = lerpPose(prev, POSE.DIP, smooth(u))
			place(actor, shooter, pose)
			ball.CFrame = CFrame.new(handBall(R, pose):Lerp(BallerRig.BothHands(actor, pose), smooth(u)))
			shotCam(head)
		end)
		local releasePos
		runFor(0.42, function(_, u)
			local pose
			if u < 0.55 then
				pose = lerpPose(POSE.DIP, POSE.SET, smooth(u / 0.55))
				ball.CFrame = CFrame.new(BallerRig.BothHands(actor, pose):Lerp(topBall(pose, shooter), smooth(u / 0.55)))
			else
				pose = lerpPose(POSE.SET, POSE.RELEASE, smooth((u - 0.55) / 0.45))
				ball.CFrame = CFrame.new(topBall(pose, shooter))
			end
			place(actor, shooter, pose)
			shotCam(head)
			releasePos = ball.Position
		end)
		playSound("Release", releasePos)
		local target = stageRim + Vector3.new(0, 0.25, 0)
		local d = (target - releasePos).Magnitude
		local arc = ShotArc.new(releasePos, target, 4 + d * 0.08)
		runFor(0.95, function(_, u)
			ball.CFrame = CFrame.new(arc:At(u)) * CFrame.Angles(-u * 12, 0, 0)
			-- người: giữ follow-through khi rơi xuống, chạm đất
			local pose = u < 0.6 and lerpPose(POSE.RELEASE, POSE.FOLLOW, smooth(u / 0.6))
				or lerpPose(POSE.FOLLOW, POSE.LAND, smooth((u - 0.6) / 0.4))
			place(actor, shooter, pose)
			shotCam(head:Lerp(stageRim, smooth(u)))
		end)
		playSound("Swish", stageRim)
		local top = ball.Position
		runFor(0.4, function(_, u)
			ball.CFrame = CFrame.new(top - Vector3.new(0, 3.4 * u, 0))
			shotCam(stageRim)
		end)

		-- 4. cắt đen → quay lưng dưới đèn, kẹp bóng sát hông, quay lại nhìn máy quay
		black.BackgroundTransparency = 0
		black.Visible = true
		local spotPos = W(0, 0, 25)
		local hold = CFrame.lookAt(spotPos, W(0, 0, 0)) -- quay lưng về máy quay (máy ở phía +Z)
		place(actor, hold, POSE.HOLD)
		revealLight.Brightness = 6
		revealLight.Color = rarityColor:Lerp(Color3.new(1, 1, 1), 0.55)
		local rimLight = Instance.new("PointLight")
		rimLight.Color = rarityColor
		rimLight.Brightness = 4
		rimLight.Range = 10
		rimLight.Parent = actor:FindFirstChild("HumanoidRootPart") or actor:FindFirstChild("Torso") or actor.PrimaryPart
		local function holdBall(pose)
			local hand = BallerRig.Hand(actor, R, pose)
			-- bóng kẹp giữa cẳng tay phải và hông, lệch ra ngoài để máy quay (sau-phải) thấy được
			return hand + hold.RightVector * (r * 0.35) + hold.LookVector * (r * 0.3) + Vector3.new(0, r * 0.35, 0)
		end
		-- máy quay sau lưng, lệch sang PHẢI Baller (phía Baller quay đầu lại); nhìn hơi lệch phải
		-- để Baller đứng ở 1/3 trái khung hình, chữ tên nằm bên phải
		local camFrom, camTo = hold * CFrame.new(2.6, 4.1, 10), hold * CFrame.new(2.1, 4.0, 7.6)
		local function revealCam(u)
			look(camFrom.Position:Lerp(camTo.Position, smooth(u)), (hold * CFrame.new(1.9, 3.3, 0)).Position)
		end
		ball.CFrame = CFrame.new(holdBall(POSE.HOLD))
		revealCam(0)
		task.wait(0.35)
		fadeBlack(1, 0.25)
		local t0 = os.clock()
		local revealed = false
		while true do
			local t = os.clock() - t0
			local pose
			if t < 0.7 then
				pose = POSE.HOLD
			else
				if not revealed then
					revealed = true
					setFace(actor, true)
					if opts.onReveal then
						task.spawn(opts.onReveal)
					end
				end
				pose = lerpPose(POSE.HOLD, POSE.LOOKBACK, smooth((t - 0.7) / 0.55))
			end
			pose = with(pose, { crouch = (pose.crouch or 0) + 0.02 * math.sin(t * 2.2) }) -- thở nhẹ
			place(actor, hold, pose)
			ball.CFrame = CFrame.new(holdBall(pose))
			revealCam(math.min(t / 3.5, 1))
			if revealed and t > 1.4 and (not opts.isDone or opts.isDone()) then
				break
			end
			if t > 30 then
				break
			end
			RunService.RenderStepped:Wait()
		end
	end)
	if not ok then
		warn("[RecruitCutscene] " .. tostring(err))
	end
	fadeBlack(0, 0.25)
	cleanup()
	return ok
end

return RecruitCutscene
