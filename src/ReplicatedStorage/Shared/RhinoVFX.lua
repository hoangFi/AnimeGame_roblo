-- Client-only, asset-free impact VFX. Call from animation markers Dunk / Land.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")

local VFX = {}
local rng = Random.new()
local active = 0
local GOLD = Color3.fromRGB(255, 191, 75)

local function tween(object, duration, properties)
	TweenService:Create(object, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties):Play()
end

local function part(parent, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name = "RhinoFX"
	p.Size, p.CFrame = size, cf
	p.Color, p.Material = color, material or Enum.Material.Slate
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
	p.CastShadow = false
	p.Parent = parent
	return p
end

local function begin(position, lifetime)
	assert(RunService:IsClient(), "RhinoVFX must run on the client")
	local camera = workspace.CurrentCamera
	if active >= 6 or (camera and (camera.CFrame.Position - position).Magnitude > 160) then return nil end
	active += 1
	local folder = Instance.new("Folder")
	folder.Name = "RhinoImpactFX"
	folder.Parent = workspace
	Debris:AddItem(folder, lifetime)
	task.delay(lifetime, function() active -= 1 end)
	return folder
end

local function line(folder, a, b, width, color, material)
	return part(folder, Vector3.new(width, width * 0.55, (b - a).Magnitude),
		CFrame.lookAt((a + b) * 0.5, b), color, material)
end

local function impactSound(folder, position, pitch, volume, soundId)
	local host = part(folder, Vector3.one * 0.1, CFrame.new(position), GOLD)
	host.Transparency = 1
	local sound = Instance.new("Sound")
	sound.SoundId = soundId or "rbxasset://sounds/action_jump_land.mp3"
	sound.PlaybackSpeed, sound.Volume = pitch, volume
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 8, 65
	sound.Parent = host
	sound:Play()
end

local function ring(folder, center, radius, color, normal)
	normal = normal or Vector3.yAxis
	local axis = math.abs(normal:Dot(Vector3.xAxis)) < 0.9 and Vector3.xAxis or Vector3.zAxis
	local u = normal:Cross(axis).Unit
	local v = normal:Cross(u).Unit
	for i = 1, 24 do
		local a, b = (i - 1) * math.pi / 12, i * math.pi / 12
		local d1, d2 = u * math.cos(a) + v * math.sin(a), u * math.cos(b) + v * math.sin(b)
		local p = line(folder, center + d1 * radius * 0.2, center + d2 * radius * 0.2, 0.09, color, Enum.Material.Neon)
		tween(p, 0.32, {CFrame = CFrame.lookAt(center + (d1 + d2) * radius * 0.5, center + d2 * radius),
			Size = Vector3.new(0.03, 0.03, (d2 - d1).Magnitude * radius), Transparency = 1})
	end
end

local function dust(folder, position, color, count, scale)
	local host = part(folder, Vector3.one * 0.1, CFrame.new(position), color)
	host.Transparency = 1
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = "rbxasset://textures/particles/smoke_main.dds"
	emitter.Rate = 0
	emitter.Color = ColorSequence.new(color)
	emitter.LightInfluence = 0.8
	emitter.Lifetime = NumberRange.new(0.45, 1.1)
	emitter.Speed = NumberRange.new(5 * scale, 12 * scale)
	emitter.Drag = 5
	emitter.Acceleration = Vector3.new(0, 2, 0)
	emitter.SpreadAngle = Vector2.new(80, 80)
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.RotSpeed = NumberRange.new(-60, 60)
	emitter.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.4 * scale), NumberSequenceKeypoint.new(0.4, 2.5 * scale), NumberSequenceKeypoint.new(1, 3.8 * scale)})
	emitter.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.5, 0.65), NumberSequenceKeypoint.new(1, 1)})
	emitter.Parent = host
	emitter:Emit(count)
end

-- Call at the instant the ball crosses the rim. Does not alter the real hoop.
function VFX.Dunk(position, scale)
	scale = math.clamp(scale or 1, 0.4, 2)
	local folder = begin(position, 2)
	if not folder then return end
	impactSound(folder, position, 0.85, 0.65)
	ring(folder, position, 3 * scale, GOLD)
	ring(folder, position, 2 * scale, Color3.new(1, 1, 1), Vector3.zAxis)
	for i = 1, 12 do
		local direction = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.8, 0.7), rng:NextNumber(-1, 1)).Unit
		local spark = part(folder, Vector3.new(0.09, 0.09, 0.6) * scale, CFrame.lookAt(position, position + direction), GOLD, Enum.Material.Neon)
		tween(spark, 0.22, {CFrame = spark.CFrame + direction * 3.5 * scale, Transparency = 1})
	end
	local flash = part(folder, Vector3.one * 0.1, CFrame.new(position), GOLD)
	flash.Transparency = 1
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = GOLD, 16 * scale, 4
	light.Parent = flash
	tween(light, 0.2, {Brightness = 0})
	return folder
end

-- Visual crater on the hit surface; does not edit terrain or court collision.
-- exclude: array of characters/ball/hoop to ignore in the ground raycast.
function VFX.Land(position, options)
	options = options or {}
	local scale = math.clamp(options.Scale or 1, 0.4, 2)
	local hold = math.clamp(options.Hold or 3, 0.5, 8)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local exclusions = table.clone(options.Exclude or {})
	for _, child in workspace:GetChildren() do
		if child.Name == "RhinoImpactFX" then table.insert(exclusions, child) end
	end
	params.FilterDescendantsInstances = exclusions
	local hit = workspace:Raycast(position + Vector3.yAxis * 3, Vector3.new(0, -14, 0), params)
	if not hit then return nil end
	local center, normal = hit.Position + hit.Normal * 0.035, hit.Normal
	local folder = begin(center, hold + 2)
	if not folder then return end
	impactSound(folder, center, 0.55, 1, options.SoundId)
	local baseColor = options.Color or (hit.Instance:IsA("BasePart") and hit.Instance.Color or workspace.Terrain:GetMaterialColor(hit.Material))
	local axis = math.abs(normal:Dot(Vector3.xAxis)) < 0.9 and Vector3.xAxis or Vector3.zAxis
	local u = normal:Cross(axis).Unit
	local v = normal:Cross(u).Unit
	local function point(angle, radius) return center + (u * math.cos(angle) + v * math.sin(angle)) * radius end
	ring(folder, center + normal * 0.1, 7 * scale, GOLD, normal)
	dust(folder, center + normal * 0.15, baseColor:Lerp(Color3.fromRGB(190, 180, 160), 0.45), 35, scale)
	-- Dark inset and tilted rim chunks create a shallow crater illusion.
	local disk = part(folder, Vector3.new(0.025, 5.5 * scale, 5.5 * scale),
		CFrame.fromMatrix(center, normal, u, v), baseColor:Lerp(Color3.new(0, 0, 0), 0.65))
	disk.Shape = Enum.PartType.Cylinder
	for i = 1, 14 do
		local angle = i * math.pi * 2 / 14
		local target = CFrame.fromMatrix(point(angle, 2.8 * scale) + normal * 0.18 * scale, u, normal, -v)
			* CFrame.Angles(rng:NextNumber(-0.3, 0.3), angle, rng:NextNumber(-0.35, 0.35))
		local rock = part(folder, Vector3.new(rng:NextNumber(0.7, 1.2), 0.5, rng:NextNumber(0.7, 1.3)) * scale,
			target - normal * 0.5 * scale, baseColor, hit.Material)
		tween(rock, 0.12, {CFrame = target})
	end
	for i = 1, 9 do
		local angle = i * math.pi * 2 / 9 + rng:NextNumber(-0.15, 0.15)
		local previous = point(angle, 1.2 * scale)
		for j = 1, 4 do
			local nextPoint = point(angle + rng:NextNumber(-0.12, 0.12), (1.2 + j * 1.05) * scale)
			line(folder, previous, nextPoint, (0.17 - j * 0.025) * scale, Color3.fromRGB(25, 23, 23))
			if j == 2 then
				line(folder, nextPoint, point(angle + 0.25, 4 * scale), 0.055 * scale, Color3.fromRGB(25, 23, 23))
			end
			previous = nextPoint
		end
	end
	for _ = 1, 12 do
		local angle = rng:NextNumber(0, math.pi * 2)
		local start = point(angle, rng:NextNumber(1.3, 2.6) * scale)
		local stone = part(folder, Vector3.one * rng:NextNumber(0.16, 0.38) * scale, CFrame.new(start), baseColor, hit.Material)
		local apex = point(angle, rng:NextNumber(3, 5) * scale) + normal * rng:NextNumber(1, 3) * scale
		tween(stone, 0.22, {CFrame = CFrame.new(apex) * CFrame.Angles(angle, 1, 2)})
		task.delay(0.22, function()
			if stone.Parent then tween(stone, 0.35, {CFrame = CFrame.new(apex - normal * 2 * scale), Transparency = 1}) end
		end)
	end
	task.delay(hold, function()
		if not folder.Parent then return end
		for _, object in folder:GetDescendants() do
			if object:IsA("BasePart") then tween(object, 0.8, {Transparency = 1}) end
		end
	end)
	return folder
end

return VFX
