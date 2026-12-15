--[[
	VillainLanes (server): phản diện trên lane (Config/Villains). NPCService gọi khi dựng NPC và mỗi lượt đánh.

	- Phản diện thay hình nộm: đứng chỗ rổ cũ, tên "Dummy_<slot>" trong plot.Dummies (CombatVisualizer dùng lại được),
	  attribute RootCF / Scale / HitHeight / Villain. Model lấy từ ServerStorage/VillainModels/<model>
	  (import 3D, BỎ tick Upload); thiếu model -> hình nộm tạm, vẫn chạy đủ cơ chế.
	- Máu, số đã hạ, cấp: server giữ. Thanh máu = BillboardGui trên đầu (server cập nhật, tự sao chép xuống client).
	- Hạ được: +Kills, +tiền thưởng, đủ số thì lên cấp (đổi phản diện); hồi sinh sau RespawnTime, NPC chờ.
	- Tiến độ lưu ở PlayerData: data.lanes[tostring(lane)] = { tier, kills, total, bosses, cleared }.

	Remote: VillainDefeated (RE, tất cả client): plotId, slot, info = { name, cash, tierUp, cleared, nextName, nextTier, boss }
]]

local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Villains = require(Shared:WaitForChild("Config"):WaitForChild("Villains"))
local TrainingDummy = require(Shared:WaitForChild("TrainingDummy"))
local BallerLook = require(Shared:WaitForChild("BallerLook"))
local PlayerData = require(script.Parent:WaitForChild("PlayerData"))

local VillainLanes = {}

local defeatedEvent
local live = setmetatable({}, { __mode = "k" }) -- villain đang sống (dev hook tìm theo người chơi + lane)
local prepared = {} -- tên model -> template đã chuẩn bị (pivot = giữa đáy, không xoay)

local RED = Color3.fromRGB(235, 60, 60)
local BOSS_RED = Color3.fromRGB(255, 70, 40)

---------------------------------------------------------------------------
-- Tiến độ
---------------------------------------------------------------------------
function VillainLanes.Has(lane)
	return Villains.Lane(lane) ~= nil
end

function VillainLanes.Progress(data, lane)
	data.lanes = data.lanes or {}
	local key = tostring(lane)
	local p = data.lanes[key]
	if type(p) ~= "table" then
		p = { tier = 1, kills = 0, total = 0, bosses = 0, cleared = false }
		data.lanes[key] = p
	end
	p.tier = math.clamp(math.floor(tonumber(p.tier) or 1), 1, #Villains.Kills)
	p.kills = math.max(0, math.floor(tonumber(p.kills) or 0))
	p.total = math.max(0, math.floor(tonumber(p.total) or 0))
	p.bosses = math.max(0, math.floor(tonumber(p.bosses) or 0))
	return p
end

---------------------------------------------------------------------------
-- Model
---------------------------------------------------------------------------
local function templateFor(name)
	if prepared[name] ~= nil then
		return prepared[name] or nil
	end
	local folder = ServerStorage:FindFirstChild("VillainModels")
	local src = folder and folder:FindFirstChild(name)
	if not (src and src:IsA("Model")) then
		warn("[VillainLanes] thieu ServerStorage/VillainModels/" .. name .. " -> dung hinh nom tam")
		prepared[name] = false
		return nil
	end
	local m = src:Clone()
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.CastShadow = true
		elseif d:IsA("Humanoid") then
			d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
		end
	end
	-- pivot = giữa đáy, không xoay (model import nhìn về -Z = LookVector, đúng như hàng review trong Studio).
	-- Bỏ PrimaryPart: vài model import có PrimaryPart = <Key>_Body xoay 90° (trục Z hướng lên) -> khung bao lệch trục.
	m.PrimaryPart = nil
	m.WorldPivot = CFrame.new(m.WorldPivot.Position)
	local cf, size = m:GetBoundingBox()
	m.WorldPivot = CFrame.new(cf.Position - Vector3.new(0, size.Y / 2, 0))
	m:SetAttribute("BaseHeight", size.Y)
	prepared[name] = m
	return m
end

local function label(parent, name, y, h, size, color)
	local t = Instance.new("TextLabel")
	t.Name = name
	t.BackgroundTransparency = 1
	t.Position = UDim2.fromScale(0, y)
	t.Size = UDim2.fromScale(1, h)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Parent = parent
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = size
	c.Parent = t
	return t
end

local function buildBar(model, height, boss)
	local anchor = model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart", true)
	local bb = Instance.new("BillboardGui")
	bb.Name = "VillainBar"
	bb.Adornee = anchor
	bb.Size = UDim2.fromOffset(boss and 200 or 170, boss and 66 or 58)
	bb.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
	bb.MaxDistance = 80
	bb.LightInfluence = 0
	bb.AlwaysOnTop = false
	bb.ResetOnSpawn = false
	label(bb, "Title", 0, 0.36, boss and 24 or 20, boss and BOSS_RED or Color3.new(1, 1, 1))
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.Position = UDim2.fromScale(0.06, 0.4)
	back.Size = UDim2.fromScale(0.88, 0.26)
	back.BackgroundColor3 = Color3.fromRGB(30, 20, 26)
	back.BorderSizePixel = 0
	back.Parent = bb
	Instance.new("UICorner", back).CornerRadius = UDim.new(0, 6)
	local stroke = Instance.new("UIStroke")
	stroke.Thickness = 2
	stroke.Color = Color3.fromRGB(10, 6, 8)
	stroke.Parent = back
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = boss and BOSS_RED or RED
	fill.BorderSizePixel = 0
	fill.Parent = back
	Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 6)
	local hp = label(back, "HP", 0, 1, 14)
	hp.ZIndex = 2
	label(bb, "Progress", 0.7, 0.3, 14, Color3.fromRGB(255, 224, 120))
	-- đặt trên đỉnh đầu: tính từ đáy model
	local root = model:GetAttribute("RootCF")
	bb.Adornee = anchor
	bb.StudsOffsetWorldSpace = (root.Position + Vector3.new(0, height + 1.4, 0)) - anchor.Position
	bb.Parent = model
	return bb
end

local function refreshBar(v)
	local bb = v.model and v.model:FindFirstChild("VillainBar")
	if not bb then
		return
	end
	local p = v.progress
	local cfg = v.cfg
	bb.Title.Text = ("%s · %s"):format(Villains.TierNames[p.tier] or ("Lv " .. p.tier), cfg.name)
	local frac = math.clamp(v.hp / v.maxHp, 0, 1)
	bb.Back.Fill.Size = UDim2.fromScale(frac, 1)
	bb.Back.Fill.Visible = frac > 0
	bb.Back.HP.Text = ("%s / %s"):format(BallerLook.Format(math.max(0, math.ceil(v.hp))), BallerLook.Format(v.maxHp))
	local need = Villains.Kills[p.tier]
	if p.tier == #Villains.Kills and p.cleared then
		bb.Progress.Text = ("LANE CLEARED · bosses %d"):format(p.bosses)
	else
		bb.Progress.Text = ("Defeated %d / %d"):format(p.kills, need)
	end
end

-- Dựng phản diện của cấp hiện tại. root: CFrame giữa đáy, mặt trước (-Z) nhìn về NPC. s: Scale NPC.
local function buildModel(v)
	local cfg = v.cfg
	local s = v.scale
	local height = (cfg.height or 5.2) * s
	local tpl = templateFor(cfg.model or cfg.key)
	local m
	if tpl then
		m = tpl:Clone()
		local base = tpl:GetAttribute("BaseHeight")
		if base and base > 0 then
			m:ScaleTo(m:GetScale() * height / base)
		end
		m:PivotTo(v.root)
	else
		m = TrainingDummy.Build(v.root, height / 5.6, v.theme) -- hình nộm cao ~5.6 stud ở scale 1
	end
	m.Name = "Dummy_" .. v.slot
	m:SetAttribute("SlotIndex", v.slot)
	m:SetAttribute("RootCF", v.root)
	m:SetAttribute("Scale", s)
	m:SetAttribute("HitHeight", height * 0.58)
	m:SetAttribute("Villain", cfg.key)
	m:SetAttribute("Boss", cfg.boss == true)
	m.Parent = v.folder
	buildBar(m, height, cfg.boss)
	return m
end

local function spawnCurrent(v)
	if v.model then
		v.model:Destroy()
	end
	local lane = Villains.Lane(v.lane)
	v.cfg = lane.villains[v.progress.tier]
	v.maxHp = Villains.MaxHP(v.lane, v.progress.tier)
	v.hp = v.maxHp
	v.dead = false
	v.model = buildModel(v)
	refreshBar(v)
end

-- state: NPCService state (owner, plot, data). Trả về đối tượng villain cho slot.
function VillainLanes.Spawn(state, slot, root, s, folder, theme)
	local v = {
		owner = state.owner, plot = state.plot, data = state.data,
		lane = slot, slot = slot, root = root, scale = s or 1, folder = folder, theme = theme,
		progress = VillainLanes.Progress(state.data, slot),
		readyAt = 0, active = true,
	}
	spawnCurrent(v)
	live[v] = true
	return v
end

function VillainLanes.Remove(v)
	if not v then
		return
	end
	v.active = false
	live[v] = nil
	if v.model then
		v.model:Destroy()
		v.model = nil
	end
end

-- NPC chỉ đánh khi phản diện đang sống (sau khi hạ phải chờ con mới)
function VillainLanes.ReadyAt(v)
	return v and v.readyAt or 0
end

function VillainLanes.IsDead(v)
	return v == nil or v.dead or not v.active
end

---------------------------------------------------------------------------
-- Sát thương
---------------------------------------------------------------------------
local function defeat(v)
	v.dead = true
	local p = v.progress
	local owner = v.owner
	local cash = math.floor(v.maxHp * Villains.KillCashRate + 0.5)
	p.kills = p.kills + 1
	p.total = p.total + 1
	PlayerData.Add(owner, "Kills", 1)
	if cash > 0 then
		PlayerData.Add(owner, "Cash", cash)
	end
	local info = { name = v.cfg.name, cash = cash, boss = v.cfg.boss == true, tier = p.tier }
	local last = #Villains.Kills
	if info.boss then
		p.bosses = p.bosses + 1
	end
	if p.tier < last and p.kills >= Villains.Kills[p.tier] then
		p.tier = p.tier + 1
		p.kills = 0
		info.tierUp = true
	elseif p.tier == last and p.kills >= Villains.Kills[last] then
		if not p.cleared then
			info.cleared = true
		end
		p.cleared = true
		p.kills = 0 -- boss farm: đếm lại từng vòng 5 con
	end
	local nextCfg = Villains.Lane(v.lane).villains[p.tier]
	info.nextName, info.nextTier = nextCfg.name, p.tier
	v.readyAt = os.clock() + Villains.RespawnTime
	refreshBar(v)
	if defeatedEvent then
		defeatedEvent:FireAllClients(v.plot:GetAttribute("PlotId"), v.slot, info)
	end
	task.delay(Villains.RespawnTime, function()
		if v.active and v.plot.Parent then
			spawnCurrent(v)
		end
	end)
end

function VillainLanes.Damage(v, amount)
	if VillainLanes.IsDead(v) or not (amount and amount > 0) then
		return
	end
	v.hp = v.hp - amount
	if v.hp <= 0 then
		v.hp = 0
		defeat(v)
	else
		refreshBar(v)
	end
end

function VillainLanes.Init(remotes)
	local ok, errors = Villains.Validate()
	if not ok then
		for _, e in ipairs(errors) do
			warn("[Config] " .. e)
		end
	end
	defeatedEvent = remotes:FindFirstChild("VillainDefeated")
	if not defeatedEvent then
		defeatedEvent = Instance.new("RemoteEvent")
		defeatedEvent.Name = "VillainDefeated"
		defeatedEvent.Parent = remotes
	end
	-- Chỉ trong Studio: chỉnh tiến độ lane để thử lên cấp / boss (Command Bar ở server):
	--   game.ServerStorage.DevVillainProgress:Invoke(player, lane, tier, kills[, hp])   hp: đặt máu con hiện tại
	-- Phiên đó KHÔNG lưu dữ liệu (canSave = false).
	if game:GetService("RunService"):IsStudio() then
		local dev = ServerStorage:FindFirstChild("DevVillainProgress") or Instance.new("BindableFunction")
		dev.Name = "DevVillainProgress"
		dev.OnInvoke = function(player, lane, tier, kills, hp)
			local d = PlayerData.GetData(player)
			if not d then
				return "no data"
			end
			d.canSave = false
			local p = VillainLanes.Progress(d, lane)
			p.tier = math.clamp(tier or p.tier, 1, #Villains.Kills)
			p.kills = kills or p.kills
			if p.tier < #Villains.Kills then
				p.cleared = false
			end
			for v in pairs(live) do
				if v.owner == player and v.lane == lane and v.active then
					spawnCurrent(v)
					if hp then
						v.hp = math.min(hp, v.maxHp)
						refreshBar(v)
					end
				end
			end
			return ("lane %d tier %d kills %d (session not saved)"):format(lane, p.tier, p.kills)
		end
		dev.Parent = ServerStorage
	end
end

return VillainLanes
