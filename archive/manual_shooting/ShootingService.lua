--[[
	ShootingService — người chơi tự ném để tuyển Baller (spec Baller Collection mục 7, chế độ Direct).

	Luồng:
	  1. Client đứng trong vòng ném của plot mình → gọi BeginShot. Server tạo phiên (sessionId, start = giờ server).
	  2. Client vẽ thanh timing bằng ShotTiming.Position(giờ server - start) → server và client thấy cùng vị trí.
	  3. Client thả → gọi ReleaseShot(sessionId, clientServerTime). Server:
	     - phiên phải tồn tại, đúng chủ, chưa xử lý (mỗi phiên xử lý đúng 1 lần), người chơi vẫn trong vòng ném
	     - thời điểm thả = giờ client báo, nhưng bị kẹp trong [lúc nhận - bù trễ, lúc nhận]
	       (bù trễ = ping × 2 + 0.12, tối đa MaxLagCompensation) → client không thể "chọn" thời điểm tuỳ ý
	     - server tự tính vị trí thanh + kết quả (không tin kết quả do client gửi)
	     - vào rổ (Bad trở lên) → Makes + 1 → roll 1 Baller theo tầng rổ + luck của cú ném → vào inventory
	  4. Server phát PlayerShot cho mọi client để diễn bóng bay (chỉ hình ảnh).
	  5. Nhịp ném: sau mỗi lần thả, server khoá ném lại tới nextShotAt = lúc nhận + Lock[kết quả]
	     + RarityExtraLock[rarity] (Config/Shooting). Client diễn cutscene trong khoảng này; reply có
	     lockUntil (giờ server) và recruit.odds (tỉ lệ ra đúng Baller đó, hiển thị "1 in N").

	Hạn chế đã biết (prototype): trong khoảng bù trễ, client gian lận vẫn có thể báo thời điểm tốt nhất.
	Cần đo lại với độ trễ thật trước khi phát hành.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Shooting = require(Config:WaitForChild("Shooting"))
local Hoops = require(Config:WaitForChild("Hoops"))
local ShotResults = require(Config:WaitForChild("ShotResults"))
local Catalog = require(Config:WaitForChild("Catalog"))
local ShotTiming = require(Shared:WaitForChild("ShotTiming"))
local Recruitment = require(Shared:WaitForChild("Recruitment"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local PlotService = require(script.Parent:WaitForChild("PlotService"))
local NPCService = require(script.Parent:WaitForChild("NPCService"))

local ShootingService = {}

local rng = Random.new()
local sessions = {} -- player -> { id, start }
local nextShotAt = {} -- player -> giờ server sớm nhất được mở phiên ném mới (khoá nhịp / cutscene)
local playerShot

local RESULT_INDEX = {}
for i, r in ipairs(ShotResults) do
	RESULT_INDEX[r.Name] = i
end

local function now()
	return Workspace:GetServerTimeNow()
end

local function spotOf(plot)
	local spots = plot and plot:FindFirstChild("ThrowSpots")
	return spots and spots:FindFirstChild("Spot_" .. Shooting.SpotIndex)
end

local function inZone(player)
	local plot = PlotService.GetPlot(player)
	local spot = spotOf(plot)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not (spot and hrp) then
		return false
	end
	local d = Vector3.new(hrp.Position.X - spot.Position.X, 0, hrp.Position.Z - spot.Position.Z).Magnitude
	return d <= Shooting.SpotRadius + 1 -- dư 1 stud cho sai lệch vị trí do mạng
end

-- Vòng ném nhìn thấy được trên plot của người chơi
local function buildRing(plot)
	local spot = spotOf(plot)
	if not spot or spot:FindFirstChild("ShootRing") then
		return
	end
	local ring = Instance.new("Part")
	ring.Name = "ShootRing"
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.08, Shooting.SpotRadius * 2, Shooting.SpotRadius * 2)
	ring.CFrame = CFrame.new(spot.Position.X, 0.46, spot.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.Material = Enum.Material.Neon
	ring.Color = Color3.fromRGB(255, 196, 60)
	ring.Transparency = 0.55
	ring.Parent = spot
	local inner = ring:Clone()
	inner.Name = "ShootRingInner"
	inner.Size = Vector3.new(0.09, Shooting.SpotRadius * 2 - 0.8, Shooting.SpotRadius * 2 - 0.8)
	inner.Material = Enum.Material.SmoothPlastic
	inner.Color = Color3.fromRGB(65, 70, 77)
	inner.Transparency = 0
	inner.Parent = spot
	local bb = Instance.new("BillboardGui")
	bb.Name = "ShootLabel"
	bb.Size = UDim2.fromOffset(200, 40)
	bb.StudsOffset = Vector3.new(0, 3, 0)
	bb.MaxDistance = 60
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.fromRGB(255, 210, 80)
	t.TextStrokeTransparency = 0
	t.Text = "🏀 SHOOT HERE"
	t.Parent = bb
	bb.Parent = ring
end

local function onBegin(player)
	if not inZone(player) then
		return nil, "not_in_zone"
	end
	local t = now()
	if nextShotAt[player] and t < nextShotAt[player] then
		return nil, "locked"
	end
	local s = sessions[player]
	if s and t - s.start < Shooting.RenewAfter then
		return { id = s.id, start = s.start } -- phiên đang chạy: trả lại phiên cũ
	end
	-- phiên cũ quá RenewAfter (client xin gia hạn) hoặc không có: tạo phiên mới
	s = { id = HttpService:GenerateGUID(false), start = t }
	sessions[player] = s
	return { id = s.id, start = s.start }
end

local function onRelease(player, sessionId, clientTime)
	local s = sessions[player]
	if type(sessionId) ~= "string" or not s or s.id ~= sessionId then
		return { ok = false, reason = "no_session" }
	end
	sessions[player] = nil -- xử lý đúng 1 lần
	local recv = now()
	nextShotAt[player] = recv + Shooting.Cooldown -- bị từ chối bên dưới: chỉ khoá ngắn
	if recv - s.start > Shooting.MaxSession then
		return { ok = false, reason = "expired" }
	end
	if not inZone(player) then
		return { ok = false, reason = "not_in_zone" }
	end

	-- kẹp thời điểm thả theo độ trễ mạng
	local lag = math.min(Shooting.MaxLagCompensation, player:GetNetworkPing() * 2 + 0.12)
	local t = type(clientTime) == "number" and clientTime or recv
	t = math.clamp(t, recv - lag, recv)
	local elapsed = t - s.start
	local result
	if elapsed < Shooting.MinHold then
		result = "Miss"
	else
		result = ShotTiming.Grade(ShotTiming.Position(elapsed))
	end

	local reply = { ok = true, result = result, position = ShotTiming.Position(math.max(elapsed, 0)) }
	local d = PlayerData.GetData(player)
	if result ~= "Miss" and d then
		PlayerData.Add(player, "Makes", 1)
		local luck = Hoops.ShotLuck[result] or 1
		local baller, rarity = Recruitment.Roll(rng, d.hoopTier, luck)
		local entry = PlayerData.AddBaller(player, baller.id)
		NPCService.NotifyInventory(player)
		reply.recruit = { uid = entry and entry.uid, id = baller.id, name = baller.name, rarity = rarity, group = baller.group }
		-- tỉ lệ ra đúng Baller này ở cú ném vừa rồi = % rarity / số Baller cùng rarity
		local pct = Recruitment.EffectiveWeights(d.hoopTier, luck)[rarity] or 0
		local pool = Catalog.ByRarity[rarity]
		if pct > 0 and pool and #pool > 0 then
			reply.recruit.odds = math.max(1, math.floor(100 * #pool / pct + 0.5))
			reply.recruit.rarityOdds = 100 / pct -- tỉ lệ ra rarity này (chọn nhãn LUCKY!...)
		end
	end
	local lock = Shooting.Lock[result] or Shooting.Cooldown
	if reply.recruit then
		lock += Shooting.RarityExtraLock[reply.recruit.rarity] or 0
	end
	nextShotAt[player] = recv + lock
	reply.lockUntil = nextShotAt[player]

	local plot = PlotService.GetPlot(player)
	playerShot:FireAllClients(player.UserId, plot and plot:GetAttribute("PlotId"), RESULT_INDEX[result],
		reply.recruit and reply.recruit.name, reply.recruit and reply.recruit.rarity)
	return reply
end

function ShootingService.SetupPlot(_, plot)
	buildRing(plot)
end

function ShootingService.Init()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	local begin = Instance.new("RemoteFunction")
	begin.Name = "BeginShot"
	begin.Parent = remotes
	local release = Instance.new("RemoteFunction")
	release.Name = "ReleaseShot"
	release.Parent = remotes
	playerShot = Instance.new("RemoteEvent")
	playerShot.Name = "PlayerShot"
	playerShot.Parent = remotes

	begin.OnServerInvoke = onBegin
	release.OnServerInvoke = onRelease
	game:GetService("Players").PlayerRemoving:Connect(function(p)
		sessions[p] = nil
		nextShotAt[p] = nil
	end)
end

return ShootingService
