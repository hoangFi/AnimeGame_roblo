--[[
	PlayerData: dữ liệu người chơi + lưu DataStore (schema v1).

	leaderstats (bảng người chơi): Cash · Kills (phản diện đã hạ, mọi lane) · Shots (lượt đánh của NPC, để mở slot) · Makes (đòn trúng) · Ballers
	Dữ liệu ẩn:
	  schemaVersion, hoopTier, highestHoopTier
	  slotsUnlocked  : số slot đã mở (slot 1..n)
	  inventory      : { { uid, id, at } }  — mỗi Baller một bản ghi, bản trùng giữ riêng
	  equipped       : { ["slotIndex"] = uid }
	  lanes          : { ["lane"] = { tier, kills, total, cleared } }  — tiến độ phản diện từng lane (Config/Villains)

	Lưu: khi rời game, tự lưu mỗi AUTOSAVE giây, và khi server tắt.
	An toàn dữ liệu:
	  - Tải lỗi (vd place chưa publish / chưa bật Studio API access) → chạy theo phiên, KHÔNG lưu
	    để không ghi đè dữ liệu thật bằng dữ liệu rỗng.
	  - Dùng UpdateAsync; dữ liệu cũ có schemaVersion lạ (mới hơn) → không ghi đè.
]]

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local MenuRules = require(game:GetService('ReplicatedStorage'):WaitForChild('Shared'):WaitForChild('MenuRules'))

local PlayerData = {}

local SCHEMA_VERSION = 1
local STORE_NAME = "HustlePlayer_v1"
local AUTOSAVE = 120
local STAT_TYPES = { Cash = "NumberValue", Kills = "IntValue", Shots = "IntValue", Makes = "IntValue", Ballers = "IntValue" }
local STAT_ORDER = { "Cash", "Kills", "Shots", "Makes", "Ballers" }

local data = {} -- player -> bảng dữ liệu
local loadedEvent = Instance.new("BindableEvent")
local store
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	store = ok and result or nil
end

local function stats(player)
	return player:FindFirstChild("leaderstats")
end

local function newData()
	return {
		schemaVersion = SCHEMA_VERSION,
		cash = 0, npcShots = 0, makes = 0, kills = 0,
		hoopTier = 1, highestHoopTier = 1,
		slotsUnlocked = 1,
		inventory = {},
		equipped = {},
		lanes = {},
		isNew = true,
	}
end

local function key(player)
	return "u_" .. player.UserId
end

local function syncStats(player)
	local d, ls = data[player], stats(player)
	if not (d and ls) then
		return
	end
	ls.Cash.Value = d.cash
	ls.Shots.Value = d.npcShots
	ls.Makes.Value = d.makes
	ls.Kills.Value = d.kills or 0
	ls.Ballers.Value = #d.inventory
end

local function payload(d)
	return {
		schemaVersion = SCHEMA_VERSION,
		cash = d.cash, npcShots = d.npcShots, makes = d.makes, kills = d.kills,
		hoopTier = d.hoopTier, highestHoopTier = d.highestHoopTier,
		slotsUnlocked = d.slotsUnlocked,
		inventory = d.inventory,
		equipped = d.equipped,
		lanes = d.lanes,
		menu = MenuRules.Ensure(d),
	}
end

local function load(player)
	if not store then
		return nil, "datastore unavailable"
	end
	local saved, err
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok then
			return result, nil
		end
		err = result
		task.wait(0.5 * attempt)
	end
	return nil, err
end

function PlayerData.Save(player)
	local d = data[player]
	if not (d and store and d.canSave) then
		return false
	end
	local body = payload(d)
	local ok, err = pcall(function()
		store:UpdateAsync(key(player), function(old)
			if type(old) == "table" and (old.schemaVersion or 0) > SCHEMA_VERSION then
				return nil -- dữ liệu từ phiên bản mới hơn: không ghi đè
			end
			return body
		end)
	end)
	if not ok then
		warn("[PlayerData] save failed for", player.Name, err)
	end
	return ok
end

function PlayerData.Setup(player)
	if data[player] then
		return
	end
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, k in ipairs(STAT_ORDER) do
		local v = Instance.new(STAT_TYPES[k])
		v.Name = k
		v.Parent = ls
	end
	ls.Parent = player

	local d = newData()
	local saved, err = load(player)
	if err then
		warn(("[PlayerData] %s: không tải được dữ liệu (%s) -> chạy theo phiên, KHÔNG lưu"):format(player.Name, tostring(err)))
		d.canSave = false
	else
		d.canSave = true
		if type(saved) == "table" and (saved.schemaVersion or 0) <= SCHEMA_VERSION then
			for k, v in pairs(saved) do
				d[k] = v
			end
			d.isNew = false
		end
	end
	MenuRules.Ensure(d)
	d.loaded = true
	data[player] = d
	syncStats(player)
	loadedEvent:Fire(player)
end

-- Chờ tới khi dữ liệu của người chơi tải xong (dùng trước khi dựng plot)
function PlayerData.WaitForData(player, timeout)
	local t0 = os.clock()
	while player.Parent and not (data[player] and data[player].loaded) do
		if os.clock() - t0 > (timeout or 30) then
			return nil
		end
		loadedEvent.Event:Wait()
	end
	return data[player]
end

function PlayerData.GetData(player)
	return data[player]
end

local FIELD = { Cash = "cash", Shots = "npcShots", Makes = "makes", Kills = "kills" }

function PlayerData.Get(player, k)
	local d = data[player]
	return d and d[FIELD[k]] or 0
end

function PlayerData.Add(player, k, delta)
	local d = data[player]
	if not (d and FIELD[k]) then
		return
	end
	d[FIELD[k]] = (d[FIELD[k]] or 0) + delta
	syncStats(player)
end

function PlayerData.AddBaller(player, ballerId)
	local d = data[player]
	if not d then
		return nil
	end
	local entry = { uid = HttpService:GenerateGUID(false), id = ballerId, at = os.time() }
	table.insert(d.inventory, entry)
	MenuRules.Ensure(d).discovered[ballerId] = true
	syncStats(player)
	return entry
end

function PlayerData.FindBaller(player, uid)
	local d = data[player]
	if not d then
		return nil
	end
	for _, e in ipairs(d.inventory) do
		if e.uid == uid then
			return e
		end
	end
	return nil
end

function PlayerData.Init()
	Players.PlayerAdded:Connect(PlayerData.Setup)
	Players.PlayerRemoving:Connect(function(player)
		PlayerData.Save(player)
		data[player] = nil
	end)
	for _, p in ipairs(Players:GetPlayers()) do
		task.spawn(PlayerData.Setup, p)
	end
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for p in pairs(data) do
				task.spawn(PlayerData.Save, p)
			end
		end
	end)
	game:BindToClose(function()
		for p in pairs(data) do
			PlayerData.Save(p)
		end
	end)
end

return PlayerData
