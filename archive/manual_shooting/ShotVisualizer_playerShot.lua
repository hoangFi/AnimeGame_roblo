-- Doan da cat khoi ShotVisualizer.client.lua (2026-12-04): dien cu nem cua NGUOI CHOI
---------------------------------------------------------------------------
-- Cú ném của NGƯỜI CHƠI (server đã quyết kết quả + Baller tuyển được; ở đây chỉ diễn)
---------------------------------------------------------------------------
local PreSim = RunService.PreSimulation or RunService.Stepped

-- Avatar R15 dắt bóng trước khi ném (Shooting.ComboTime giây): nhồi bóng → qua háng R→L → qua háng L→R
-- → dip → set point → nhả bóng. Tư thế ghi đè Animator sau bước animation (PreSimulation), chỉ trên máy này;
-- mỗi client tự diễn cho mọi người ném gần camera. Trả về vị trí nhả bóng + hàm diễn follow-through,
-- hoặc nil nếu avatar không phải R15 (R6...) → bay thẳng như cũ.
local function avatarCombo(char, ball, rimPos, sound)
	if not BallerR15.PrepareAvatar(char) then
		return nil
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	local hip = char:GetAttribute("HipOffset")
	local r = ball.Size.X * 0.5
	local R, L = ShotPoses.R, ShotPoses.L
	local yaw, faced = 0, nil
	local function frame()
		local cf = hrp.CFrame
		local base = cf * CFrame.new(0, -hip, 0)
		char:SetAttribute("BaseCF", base)
		local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		local dir = Vector3.new(rimPos.X - cf.Position.X, 0, rimPos.Z - cf.Position.Z)
		yaw = 0
		if look.Magnitude > 0.01 and dir.Magnitude > 0.01 then
			look, dir = look.Unit, dir.Unit
			yaw = math.atan2(look:Cross(dir).Y, look:Dot(dir)) -- xoay thân về phía rổ bằng tư thế
		end
		faced = base * CFrame.Angles(0, yaw, 0)
	end
	local function pose(p)
		local q = ShotPoses.With(p, { turn = (p.turn or 0) + yaw })
		BallerR15.Pose(char, q)
		return q
	end
	local function hand(side, q)
		return BallerR15.Hand(char, side, q) - Vector3.new(0, r * 0.85, 0)
	end
	local function both(q)
		return (BallerR15.Hand(char, L, q) + BallerR15.Hand(char, R, q)) / 2 + faced.LookVector * 0.45
	end
	local function top(q)
		return BallerR15.Hand(char, R, q) + Vector3.new(0, r * 0.95, 0) + faced.LookVector * 0.15
	end
	local function run(duration, step)
		local t0 = os.clock()
		while true do
			local u = math.min((os.clock() - t0) / duration, 1)
			if not (char.Parent and hrp.Parent) then
				error("character gone")
			end
			frame()
			step(u)
			if u >= 1 then
				return
			end
			PreSim:Wait()
		end
	end
	local trails = {}
	for _, d in ipairs(ball:GetDescendants()) do
		if d:IsA("Trail") and d.Enabled then
			d.Enabled = false
			trails[#trails + 1] = d
		end
	end
	local function dribble(q, from, to, floorLocal, u)
		local floor = (faced * floorLocal).Position
		local a, b = hand(from, q), hand(to, q)
		if u < 0.5 then
			ball.CFrame = CFrame.new(a:Lerp(floor, (u / 0.5) ^ 2))
		else
			ball.CFrame = CFrame.new(floor:Lerp(b, 1 - (1 - (u - 0.5) / 0.5) ^ 2))
		end
		return floor
	end
	local function untwist(q)
		return ShotPoses.With(q, { turn = (q.turn or 0) - yaw })
	end
	local T = Shooting.ComboTime / 1.42 -- giữ đúng tỉ lệ các nhịp nếu đổi ComboTime
	local last = ShotPoses.READY
	local releasePos
	local ok, err = pcall(function()
		-- 1 lần nhồi bóng tay phải
		local bounced = false
		run(0.32 * T, function(u)
			local push = u < 0.18 and u / 0.18 or math.max(0, 1 - (u - 0.18) / 0.6)
			local q = pose(ShotPoses.Lerp(ShotPoses.READY, ShotPoses.Pound(push), math.min(u / 0.3, 1)))
			local fl = dribble(q, R, R, CFrame.new(0.9, r, -1), u)
			if u >= 0.5 and not bounced then
				bounced = true
				playSound("Bounce", fl, sound)
			end
			last = q
		end)
		-- qua háng 2 lần, đổi chân trước mỗi lần
		for _, mv in ipairs({ { R, L, 1 }, { L, R, -1 } }) do
			local prev = untwist(last)
			local target = ShotPoses.Between(mv[3], mv[1])
			local hussed, bnc = false, false
			run(0.27 * T, function(u)
				local q = pose(ShotPoses.Lerp(prev, target, smooth(math.min(u / 0.45, 1))))
				local fl = dribble(q, mv[1], mv[2], CFrame.new(0, r, -0.2), u)
				if not hussed then
					hussed = true
					playSound("Huss", fl, sound)
				end
				if u >= 0.5 and not bnc then
					bnc = true
					playSound("Bounce", fl, sound)
				end
				last = q
			end)
		end
		-- dip: gom bóng về ngang hông
		local prev = untwist(last)
		run(0.2 * T, function(u)
			local q = pose(ShotPoses.Lerp(prev, ShotPoses.DIP, smooth(u)))
			ball.CFrame = CFrame.new(hand(R, q):Lerp(both(q), smooth(u)))
		end)
		-- bật nhảy: set point → nhả bóng gần đỉnh
		run(0.36 * T, function(u)
			local q
			if u < 0.55 then
				q = pose(ShotPoses.Lerp(ShotPoses.DIP, ShotPoses.SET, smooth(u / 0.55)))
				ball.CFrame = CFrame.new(both(q):Lerp(top(q), smooth(u / 0.55)))
			else
				q = pose(ShotPoses.Lerp(ShotPoses.SET, ShotPoses.RELEASE, smooth((u - 0.55) / 0.45)))
				ball.CFrame = CFrame.new(top(q))
			end
			releasePos = ball.Position
		end)
	end)
	for _, d in ipairs(trails) do
		d.Enabled = true
	end
	if not ok then
		warn("[ShotVisualizer] avatar combo: " .. tostring(err))
	end
	if not (ok and releasePos) then
		return nil
	end
	-- giữ follow-through khi bóng bay rồi chạm đất; sau đó Animator tự lấy lại
	local function followThrough(duration)
		pcall(function()
			run(duration, function(u)
				if u < 0.6 then
					pose(ShotPoses.Lerp(ShotPoses.RELEASE, ShotPoses.FOLLOW, smooth(u / 0.6)))
				else
					pose(ShotPoses.Lerp(ShotPoses.FOLLOW, ShotPoses.LAND, smooth((u - 0.6) / 0.4)))
				end
			end)
		end)
	end
	return releasePos, followThrough
end

local function playPlayerShot(userId, plotId, resultIndex, recruitName, recruitRarity)
	local shooter = Players:GetPlayerByUserId(userId)
	local char = shooter and shooter.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local plot = plotsFolder:FindFirstChild("Plot_" .. tostring(plotId))
	local hoop = plot and plot:FindFirstChild("Hoop")
	local rim = hoop and hoop:FindFirstChild("Rim")
	local result = ShotResults[resultIndex]
	if not (hrp and rim and result) then
		return
	end
	local cam = Workspace.CurrentCamera
	local dist = cam and (cam.CFrame.Position - rim.Position).Magnitude or 0
	local own = shooter == localPlayer
	if not own and dist > LOD_MEDIUM then
		return
	end
	local full = own or dist <= LOD_FULL
	local rimPos = rim.Position
	local flat = Vector3.new(rimPos.X, hrp.Position.Y, rimPos.Z)
	local toShooter = (hrp.Position - flat).Unit
	local side = toShooter:Cross(Vector3.new(0, 1, 0))

	local ball = BallFactory.Create(plot:GetAttribute("Ball") or Basketballs.Default, { trail = true, idle = false })
	ball.CFrame = hrp.CFrame * CFrame.new(0.9, -2, -1)
	ball.Parent = fxFolder
	-- avatar R15 dắt bóng rồi mới ném; không được (R6, ở xa) thì chờ cùng nhịp rồi bật nhảy ném như cũ
	local releasePos, followThrough
	if full then
		releasePos, followThrough = avatarCombo(char, ball, rimPos, full)
	end
	if not releasePos then
		ball.Transparency = 1
		task.wait(Shooting.ComboTime)
		ball.Transparency = 0
		if own then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Jump = true -- bật nhảy khi ném
			end
		end
		releasePos = hrp.Position + Vector3.new(0, 3, 0) - toShooter * 1.2
		ball.CFrame = CFrame.new(releasePos)
	end
	playSound("Release", releasePos, full)

	local target
	if result.Name == "Miss" then
		target = rimPos - toShooter * 1.7 + side * rng(-0.9, 0.9) + Vector3.new(0, 0.4, 0)
	elseif result.Name == "Bad" then
		target = rimPos + toShooter * 1.4 + Vector3.new(0, 0.35, 0)
	else
		target = rimPos + Vector3.new(0, 0.25, 0)
	end
	local d = (target - releasePos).Magnitude
	local arc = ShotArc.new(releasePos, target, result.ArcHeight + d * 0.06)
	local tracer = makeTracer(TRACER_COLOR)
	local flight = math.clamp(0.55 + d / 45, 0.7, 1.45)
	if followThrough then
		task.spawn(followThrough, flight + 0.35)
	end
	animate(flight, function(a)
		ball.CFrame = CFrame.new(arc:At(a)) * CFrame.Angles(-a * 14, 0, 0)
		arc:ApplyPartial(tracer.beam, tracer.att0, tracer.att1, a)
	end)
	fadeTracer(tracer, 0.4)

	local subtitle = ""
	local recruitColor = recruitRarity and Rarities.Data[recruitRarity] and Rarities.Data[recruitRarity].Color
	if recruitName then
		subtitle = recruitName
	end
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
		if result.Name ~= "Bad" then
			rimFlash(hoop, result.Color)
		end
		if full then
			popup(hoop, rimPos, result.Label, subtitle, result.Color, result.Name == "Perfect")
			if recruitColor then
				burst(rimPos, recruitColor, 24, 7) -- màu rarity của Baller vừa tuyển
			end
			if result.Name == "Perfect" then
				ringPulse(rimPos, result.Color, 9)
			end
		end
		local top = ball.Position
		animate(0.25, function(a)
			ball.CFrame = CFrame.new(top - Vector3.new(0, 3.2 * a, 0))
		end)
		ball:Destroy()
	else
		playSound("Rim", ball.Position, full)
		if full then
			popup(hoop, rimPos, result.Label, "", result.Color, false)
		end
		local landing = rimPos + toShooter * rng(4, 8) + side * rng(-5, 5)
		landing = Vector3.new(landing.X, hrp.Position.Y - 2, landing.Z)
		local out = ShotArc.new(ball.Position, landing, 2.5)
		animate(0.6, function(a)
			ball.CFrame = CFrame.new(out:At(a))
		end)
		ball:Destroy()
	end
end

playerShotEvent.OnClientEvent:Connect(function(...)
	task.spawn(playPlayerShot, ...)
end)
