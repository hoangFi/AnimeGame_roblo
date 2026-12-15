--[[
	BallFactory: dựng quả bóng theo Config/Basketballs.

	BallFactory.Create(ballId, opts) -> Part "Ball" (anchored, đường may hàn vào nên chỉ cần đặt Ball.CFrame)
	  opts.trail  (bool) thêm vệt bay
	  opts.idle   (bool) thêm hạt quanh bóng
	  opts.size   (number) đường kính, mặc định 1.5
]]

local Basketballs = require(script.Parent:WaitForChild("Config"):WaitForChild("Basketballs"))

local BallFactory = {}

local SEAM_SEGS = 12

local function seamRing(ball, radius, u, v, color, thickness)
	local segLen = 2 * math.pi * radius / SEAM_SEGS + 0.02
	for i = 0, SEAM_SEGS - 1 do
		local a = (i + 0.5) / SEAM_SEGS * math.pi * 2
		local dir = u * math.cos(a) + v * math.sin(a)
		local tangent = -u * math.sin(a) + v * math.cos(a)
		local p = Instance.new("Part")
		p.Name = "Seam"
		p.Size = Vector3.new(segLen, thickness, thickness)
		p.CFrame = ball.CFrame * CFrame.fromMatrix(dir * radius, tangent, dir)
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.Anchored = false
		p.Massless = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		local w = Instance.new("WeldConstraint")
		w.Part0 = ball
		w.Part1 = p
		w.Parent = p
		p.Parent = ball
	end
end

function BallFactory.Get(ballId)
	return Basketballs.ById[ballId] or Basketballs.ById[Basketballs.Default]
end

function BallFactory.Create(ballId, opts)
	opts = opts or {}
	local cfg = BallFactory.Get(ballId)
	local d = opts.size or 1.5
	local ball = Instance.new("Part")
	ball.Name = "Ball"
	ball.Shape = Enum.PartType.Ball
	ball.Size = Vector3.new(d, d, d)
	ball.Color = cfg.Base
	ball.Material = cfg.Material
	if cfg.Material == Enum.Material.Metal then
		ball.Reflectance = 0.15
	end
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CanTouch = false
	ball:SetAttribute("BallId", cfg.Id)

	local r = d / 2 + 0.005
	local t = math.max(0.05, d * 0.04)
	seamRing(ball, r, Vector3.new(1, 0, 0), Vector3.new(0, 0, 1), cfg.Seam, t) -- xích đạo
	seamRing(ball, r, Vector3.new(0, 1, 0), Vector3.new(0, 0, 1), cfg.Seam, t) -- kinh tuyến

	if opts.idle and cfg.Idle then
		local pe = Instance.new("ParticleEmitter")
		pe.Name = "Idle"
		pe.Color = ColorSequence.new(cfg.Idle)
		pe.LightEmission = 1
		pe.Rate = 8
		pe.Lifetime = NumberRange.new(0.5, 1)
		pe.Speed = NumberRange.new(0.5, 1.5)
		pe.SpreadAngle = Vector2.new(180, 180)
		pe.Acceleration = cfg.Id == "Flame" and Vector3.new(0, 4, 0) or Vector3.new(0, 1, 0)
		pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, d * 0.16), NumberSequenceKeypoint.new(1, 0) })
		pe.Parent = ball
	end
	if cfg.Halo or cfg.Material == Enum.Material.Metal then
		local light = Instance.new("PointLight")
		light.Color = cfg.Accent
		light.Range = d * 5
		light.Brightness = 1
		light.Parent = ball
	end
	if opts.trail and cfg.Trail then
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.new(0, d * 0.3, 0)
		a0.Parent = ball
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.new(0, -d * 0.3, 0)
		a1.Parent = ball
		local trail = Instance.new("Trail")
		trail.Attachment0 = a0
		trail.Attachment1 = a1
		trail.Lifetime = 0.28
		trail.LightEmission = 0.8
		trail.FaceCamera = true
		trail.Color = ColorSequence.new(cfg.Trail[1], cfg.Trail[2])
		trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) })
		trail.Parent = ball
	end
	return ball
end

return BallFactory
