--[[
	NPCService: NPC (Baller đã equip) trong plot tự ném kiếm tiền · mở khoá slot · equip / unequip.

	- NPC tự ném ra tiền + Shots; cú vào rổ cộng Makes và có thể tuyển thêm Baller cho chủ sân
	  (Config/Recruit: 20% mỗi cú vào, cả sân cách nhau tối thiểu PlotCooldown giây). Đã bỏ ném bóng thủ công
	  (chủ game chốt 2026-12-04; code cũ ở archive/manual_shooting).
	- Mở slot (Shots + Cash, Config/Slots — không đổi) chỉ mở ra slot TRỐNG; người chơi equip Baller vào.
	- Người chơi mới được tặng Street Rookie (001), equip sẵn ở slot 1 (giá trị tạm, xem kế hoạch tích hợp).
	- Server quyết định kết quả ném và tiền; client (ShotVisualizer) chỉ diễn.

	Lane phản diện (Config/Villains, VillainLanes): lane = slot; lane có phản diện thì NPC đánh phản diện (máu, cấp, Kills),
	  NPCShot gửi thêm damage (tham số 5) cho client hiện số sát thương.

	Remotes: GetInventory (RF) · EquipBaller (RF uid[, slot]) · UnequipBaller (RF uid) · UnlockSlot (RF) · InventoryChanged (RE)
	         Recruited (RE, chỉ gửi chủ sân: recruit = { uid, id, name, rarity, group, odds, rarityOdds, slot })
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Catalog = require(Config:WaitForChild("Catalog"))
local Rarities = require(Config:WaitForChild("Rarities"))
local ShotResults = require(Config:WaitForChild("ShotResults"))
local Slots = require(Config:WaitForChild("Slots"))
local Hoops = require(Config:WaitForChild("Hoops"))
local Recruit = require(Config:WaitForChild("Recruit"))
local BallerRig = require(Shared:WaitForChild("BallerRig"))
local BallerLook = require(Shared:WaitForChild("BallerLook"))
local BallerR15 = require(Shared:WaitForChild("BallerR15"))
local PlotTargets = require(Shared:WaitForChild("PlotTargets"))
local PlotBuilder = require(Shared:WaitForChild("PlotBuilder"))
local Recruitment = require(Shared:WaitForChild("Recruitment"))
local Combat = require(Config:WaitForChild("Combat"))
local StationStyles = require(Config:WaitForChild("StationStyles"))
local TrainingDummy = require(Shared:WaitForChild("TrainingDummy"))

local PlayerData = require(script.Parent:WaitForChild("PlayerData"))
local VillainLanes = require(script.Parent:WaitForChild("VillainLanes"))

local NPCService = {}

local PAYOUT_DELAY = 2.4

local rng = Random.new()
local states = {} -- plot -> state
local statesByPlayer = {} -- player -> state
local npcShot, inventoryChanged, recruited

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function rollResult(record)
	local tbl = record.shotTable or Rarities.Data[record.rarity].ShotTable
	local r = rng:NextNumber()
	local acc = 0
	for i, p in ipairs(tbl) do
		acc = acc + p
		if r <= acc then
			return i
		end
	end
	return #tbl
end

-- Cú ném vào rổ của NPC ở slotIndex: thử tuyển 1 Baller cho chủ sân (Config/Recruit). Trả về bảng recruit hoặc nil.
local function tryRecruit(state, slotIndex, resultIndex)
	local now = os.clock()
	if now < (state.nextRecruitAt or 0) or rng:NextNumber() >= Recruit.Chance then
		return nil
	end
	local owner = state.owner
	local d = PlayerData.GetData(owner)
	if not d then
		return nil
	end
	state.nextRecruitAt = now + Recruit.PlotCooldown
	local tier = d.hoopTier or 1
	local luck = Hoops.ShotLuck[ShotResults[resultIndex].Name] or 1
	local baller, rarity = Recruitment.Roll(rng, tier, luck)
	local entry = PlayerData.AddBaller(owner, baller.id)
	local recruit = { uid = entry and entry.uid, id = baller.id, name = baller.name, rarity = rarity,
		group = baller.group, slot = slotIndex }
	local pct = Recruitment.EffectiveWeights(tier, luck)[rarity] or 0
	local pool = Catalog.ByRarity[rarity]
	if pct > 0 and pool and #pool > 0 then
		recruit.odds = math.max(1, math.floor(100 * #pool / pct + 0.5)) -- tỉ lệ ra đúng Baller này ("1 in N")
		recruit.rarityOdds = 100 / pct -- tỉ lệ ra rarity này (chọn nhãn LUCKY!...)
	end
	return recruit
end

local function getPad(plot, index)
	local slots = plot:FindFirstChild("Slots")
	return slots and slots:FindFirstChild("Slot_" .. index)
end

local function slotCount(plot)
	local slots = plot:FindFirstChild("Slots")
	return slots and #slots:GetChildren() or 0
end

local function ensureLabel(pad)
	local bb = pad:FindFirstChild("SlotLabel")
	if bb then
		return bb
	end
	bb = Instance.new("BillboardGui")
	bb.Name = "SlotLabel"
	bb.Size = UDim2.new(0, 150, 0, 56)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.MaxDistance = 26
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Name = "Text"
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextStrokeTransparency = 0
	t.Parent = bb
	bb.Parent = pad
	return bb
end

local function clearSlotExtras(pad)
	for _, name in ipairs({ "SlotLabel", "UnlockPrompt" }) do
		local x = pad:FindFirstChild(name)
		if x then
			x:Destroy()
		end
	end
end

-- Đĩa slot KHÔNG hiển thị (theo góp ý: đĩa tròn tô màu không đẹp). Đĩa vẫn là điểm đứng của NPC và giữ
-- ProximityPrompt + bảng chữ (SlotLabel) để mở khoá; trạng thái lưu ở attribute SlotState.
local function hidePad(pad)
	pad.Transparency = 1
	pad.CastShadow = false
	local inner = pad:FindFirstChild("Inner")
	if inner then
		inner.Transparency = 1
		inner.CastShadow = false
		local icon = inner:FindFirstChild("Icon")
		if icon then
			icon.Enabled = false
		end
	end
end
NPCService.HidePad = hidePad

local function styleSlot(pad, mode, ringColor)
	hidePad(pad)
	pad:SetAttribute("Locked", mode ~= "occupied" and mode ~= "empty")
	pad:SetAttribute("SlotState", mode)
	local plot = pad.Parent and pad.Parent.Parent
	if plot then PlotBuilder.StyleSlot(plot, pad:GetAttribute("SlotIndex"), mode, ringColor) end
end

local function infoFor(record, tier)
	local n = BallerLook.OddsOneIn(record, tier)
	local odds = n and ("1 in " .. BallerLook.Format(n)) or ("Hoop " .. tostring(BallerLook.FirstTier(record.rarity)) .. "+")
	return { odds = odds, income = "$" .. BallerLook.Format(BallerLook.IncomePerSecond(record)) .. "/s" }
end

---------------------------------------------------------------------------
-- NPC
---------------------------------------------------------------------------
local function despawn(state, slotIndex)
	local npc = state.npcs[slotIndex]
	if npc then
		npc.active = false
		npc.model:Destroy()
		if npc.villain then
			VillainLanes.Remove(npc.villain)
		end
		if npc.dummy then
			npc.dummy:Destroy()
		end
		state.npcs[slotIndex] = nil
	end
	local pad = getPad(state.plot, slotIndex)
	if pad and slotIndex <= state.data.slotsUnlocked then
		styleSlot(pad, "empty")
		ensureLabel(pad).Text.Text = "EMPTY SLOT\nequip a Baller"
	end
end

local function spawnNPC(state, slotIndex, entry)
	local record = Catalog.ById[entry.id]
	local plot = state.plot
	local pad = getPad(plot, slotIndex)
	local rim = PlotTargets.Rim(plot, slotIndex)
	if not (record and pad and rim) then
		warn("[NPCService] cannot spawn", entry.id, plot.Name, slotIndex)
		return
	end
	despawn(state, slotIndex)
	clearSlotExtras(pad)
	local rarityColor = Rarities.Data[record.rarity].Color
	styleSlot(pad, "occupied", rarityColor)

	local model = BallerRig.Build(BallerLook.Spec(record), rarityColor, infoFor(record, state.data.hoopTier))
	model.Name = "NPC_" .. slotIndex
	model:SetAttribute("CharacterId", record.id)
	model:SetAttribute("Uid", entry.uid)
	model:SetAttribute("SlotIndex", slotIndex)
	local feet = pad.Position + Vector3.new(0, 0.08, 0)
	BallerRig.Place(model, CFrame.lookAt(feet, Vector3.new(rim.Position.X, feet.Y, rim.Position.Z)))
	model.Parent = state.npcFolder

	local npc = { model = model, record = record, uid = entry.uid, active = true }
	state.npcs[slotIndex] = npc

	-- PROTOTYPE Combat: hình nộm đứng đúng chỗ rổ cũ (dưới vành, chạm sàn), mặt nhìn NPC.
	-- plan: thời điểm trúng đòn (cộng tiền / rơi đồ) + độ dài cả lượt (NPC đi tới đánh rồi về) — xem Config/Combat
	local plan
	if Combat.Enabled then
		local s = model:GetAttribute("Scale") or 1
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { PlotTargets.Hoop(plot, slotIndex), state.npcFolder, plot:FindFirstChild("Dummies") }
		local hit = workspace:Raycast(rim.Position, Vector3.new(0, -40, 0), params)
		local at = Vector3.new(rim.Position.X, hit and hit.Position.Y or feet.Y, rim.Position.Z)
		-- trang phuc hinh nom theo theme san (StyleId cua Station_<slot>)
		local station = plot:FindFirstChild("Stations") and plot.Stations:FindFirstChild("Station_" .. slotIndex)
		local style = station and StationStyles.ById[station:GetAttribute("StyleId")]
		local folder = plot:FindFirstChild("Dummies")
		if not folder then
			folder = Instance.new("Folder")
			folder.Name = "Dummies"
			folder.Parent = plot
		end
		local rootCF = CFrame.lookAt(at, Vector3.new(feet.X, at.Y, feet.Z))
		if VillainLanes.Has(slotIndex) then
			-- lane có phản diện (Config/Villains): phản diện thay hình nộm, có máu / cấp / số đã hạ
			npc.villain = VillainLanes.Spawn(state, slotIndex, rootCF, s, folder, style and style.Theme)
		else
			local dummy = TrainingDummy.Build(rootCF, s, style and style.Theme)
			dummy.Name = "Dummy_" .. slotIndex
			dummy:SetAttribute("SlotIndex", slotIndex)
			dummy.Parent = folder
			npc.dummy = dummy
		end
		local flat = Vector3.new(at.X - feet.X, 0, at.Z - feet.Z).Magnitude
		plan = Combat.Plan(record, flat, s)
	end
	local payoutDelay = plan and Combat.LastHit(plan) or PAYOUT_DELAY

	local base = record.income or Rarities.Income[record.rarity]
	task.spawn(function()
		local plotId = plot:GetAttribute("PlotId")
		task.wait(rng:NextNumber(0.4, 1.2))
		while state.active and npc.active do
			local villain = npc.villain
			if villain then
				-- vừa hạ xong: chờ phản diện mới xuất hiện
				while state.active and npc.active and (VillainLanes.IsDead(villain) or os.clock() < VillainLanes.ReadyAt(villain)) do
					task.wait(0.2)
				end
				if not (state.active and npc.active) then
					break
				end
			end
			local resultIndex = rollResult(record)
			local payout = base.value * ShotResults[resultIndex].MoneyMultiplier
			-- sát thương = tiền của đòn (Config/Villains); chia đều cho các nhịp trúng của kiểu đánh
			npcShot:FireAllClients(plotId, slotIndex, resultIndex, payout, villain and payout or nil)
			if villain and payout > 0 and plan then
				local n = #plan.hits
				for _, t in ipairs(plan.hits) do
					task.delay(t, function()
						if state.active and npc.active then
							VillainLanes.Damage(villain, payout / n)
						end
					end)
				end
			end
			local owner = state.owner
			PlayerData.Add(owner, "Shots", 1)
			if payout > 0 then
				local recruit = tryRecruit(state, slotIndex, resultIndex)
				task.delay(payoutDelay, function()
					if state.active and owner.Parent then
						PlayerData.Add(owner, "Cash", payout)
						PlayerData.Add(owner, "Makes", 1)
						if recruit then -- báo lúc bóng vừa vào rổ
							NPCService.NotifyInventory(owner)
							recruited:FireClient(owner, recruit)
						end
					end
				end)
			end
			NPCService.RefreshUnlock(state)
			task.wait(math.max(base.interval * rng:NextNumber(0.9, 1.1), plan and plan.total + Combat.Rest or 0))
		end
	end)
end

---------------------------------------------------------------------------
-- Mở khoá slot (Shots + Cash — không đổi điều kiện)
---------------------------------------------------------------------------
function NPCService.RefreshUnlock(state)
	local nextIndex = state.data.slotsUnlocked + 1
	local pad = getPad(state.plot, nextIndex)
	local req = Slots.Requirements[nextIndex]
	if not (pad and req) then
		return
	end
	local shots = PlayerData.Get(state.owner, "Shots")
	local cash = PlayerData.Get(state.owner, "Cash")
	local shotsOk, cashOk = shots >= req.Shots, cash >= req.Cash
	ensureLabel(pad).Text.Text = ("SLOT %d\n%s %d/%d shots\n%s $%s"):format(
		nextIndex, shotsOk and "✅" or "🏀", math.min(shots, req.Shots), req.Shots,
		cashOk and "✅" or "💰", BallerLook.Format(req.Cash))
	styleSlot(pad, (shotsOk and cashOk) and "ready" or "next")
	local prompt = pad:FindFirstChild("UnlockPrompt")
	if prompt then
		prompt.ObjectText = ("Slot %d"):format(nextIndex)
		prompt.ActionText = (shotsOk and cashOk) and ("Unlock  $" .. BallerLook.Format(req.Cash)) or "Not ready"
	end
end

local function setupSlots(state)
	local total = slotCount(state.plot)
	for i = 1, total do
		local pad = getPad(state.plot, i)
		if i <= state.data.slotsUnlocked then
			if not state.npcs[i] then
				clearSlotExtras(pad)
				styleSlot(pad, "empty")
				ensureLabel(pad).Text.Text = "EMPTY SLOT\nequip a Baller"
			end
		elseif i == state.data.slotsUnlocked + 1 then
			clearSlotExtras(pad)
			styleSlot(pad, "next")
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "UnlockPrompt"
			prompt.HoldDuration = 0.4
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt:SetAttribute("OwnerUserId", state.owner.UserId)
			prompt.Triggered:Connect(function(player)
				NPCService.TryUnlock(state, player, i)
			end)
			prompt.Parent = pad
		else
			clearSlotExtras(pad)
			styleSlot(pad, "locked")
		end
	end
	NPCService.RefreshUnlock(state)
end

local function flash(pad, text)
	local label = ensureLabel(pad).Text
	label.Text = text
	label.TextColor3 = Color3.fromRGB(255, 110, 110)
	task.delay(1.5, function()
		label.TextColor3 = Color3.new(1, 1, 1)
	end)
end

function NPCService.TryUnlock(state, player, slotIndex)
	if player ~= state.owner or not state.active or slotIndex ~= state.data.slotsUnlocked + 1 then
		return
	end
	local req = Slots.Requirements[slotIndex]
	local pad = getPad(state.plot, slotIndex)
	local shots, cash = PlayerData.Get(player, "Shots"), PlayerData.Get(player, "Cash")
	if shots < req.Shots then
		flash(pad, ("NEED %d MORE SHOTS"):format(req.Shots - shots))
		return
	end
	if cash < req.Cash then
		flash(pad, ("NEED $%s MORE"):format(BallerLook.Format(req.Cash - cash)))
		return
	end
	PlayerData.Add(player, "Cash", -req.Cash)
	state.data.slotsUnlocked = slotIndex
	setupSlots(state) -- slot mới mở = slot trống, người chơi tự equip
	NPCService.NotifyInventory(player)
end

-- Mở slot kế tiếp từ nút UNLOCK SLOT trong bảng Ballers (cùng điều kiện với đĩa slot ngoài sân)
local function unlockNext(player)
	local state = statesByPlayer[player]
	if not (state and state.active) then
		return { ok = false, reason = "no_plot" }
	end
	local nextIndex = state.data.slotsUnlocked + 1
	local req = Slots.Requirements[nextIndex]
	if not (req and getPad(state.plot, nextIndex)) then
		return { ok = false, reason = "max_slots" }
	end
	if PlayerData.Get(player, "Shots") < req.Shots then
		return { ok = false, reason = "need_shots" }
	end
	if PlayerData.Get(player, "Cash") < req.Cash then
		return { ok = false, reason = "not_enough_cash" }
	end
	NPCService.TryUnlock(state, player, nextIndex)
	if state.data.slotsUnlocked == nextIndex then
		return { ok = true }
	end
	return { ok = false, reason = "server_error" }
end

---------------------------------------------------------------------------
-- Inventory / equip
---------------------------------------------------------------------------
local function slotOf(d, uid)
	for slot, u in pairs(d.equipped) do
		if u == uid then
			return tonumber(slot)
		end
	end
	return nil
end

function NPCService.NotifyInventory(player)
	if inventoryChanged and player.Parent then
		inventoryChanged:FireClient(player)
	end
end

local function getInventory(player)
	local d = PlayerData.GetData(player)
	if not d then
		return nil
	end
	local list = {}
	for _, e in ipairs(d.inventory) do
		local r = Catalog.ById[e.id]
		if r then
			list[#list + 1] = { uid = e.uid, id = e.id, name = r.name, rarity = r.rarity, group = r.group, slot = slotOf(d, e.uid),
				income = BallerLook.IncomePerSecond(r) }
		end
	end
	local equippedCount = 0
	for _ in pairs(d.equipped) do
		equippedCount = equippedCount + 1
	end
	return { items = list, slotsUnlocked = d.slotsUnlocked, equippedCount = equippedCount }
end

local function equip(player, uid, slot)
	local state = statesByPlayer[player]
	local d = PlayerData.GetData(player)
	if not (state and d and type(uid) == "string") then
		return { ok = false, reason = "no_plot" }
	end
	local entry = PlayerData.FindBaller(player, uid)
	if not entry then
		return { ok = false, reason = "not_owned" }
	end
	if slotOf(d, uid) then
		return { ok = false, reason = "already_equipped" }
	end
	if slot ~= nil then
		slot = tonumber(slot)
		if not slot or slot < 1 or slot > d.slotsUnlocked or slot ~= math.floor(slot) or d.equipped[tostring(slot)] then
			return { ok = false, reason = "bad_slot" }
		end
	else
		for i = 1, d.slotsUnlocked do
			if not d.equipped[tostring(i)] then
				slot = i
				break
			end
		end
		if not slot then
			return { ok = false, reason = "no_empty_slot" }
		end
	end
	d.equipped[tostring(slot)] = uid
	spawnNPC(state, slot, entry)
	NPCService.NotifyInventory(player)
	return { ok = true, slot = slot }
end

local function unequip(player, uid)
	local state = statesByPlayer[player]
	local d = PlayerData.GetData(player)
	if not (state and d and type(uid) == "string") then
		return { ok = false, reason = "no_plot" }
	end
	local slot = slotOf(d, uid)
	if not slot then
		return { ok = false, reason = "not_equipped" }
	end
	d.equipped[tostring(slot)] = nil
	despawn(state, slot)
	NPCService.NotifyInventory(player)
	return { ok = true, slot = slot }
end

---------------------------------------------------------------------------
-- Vòng đời plot
---------------------------------------------------------------------------
function NPCService.SetupPlot(player, plot)
	NPCService.ClearPlot(player, plot)
	local d = PlayerData.WaitForData(player)
	if not d or not player.Parent then
		return
	end
	-- Người chơi mới: tặng Baller khởi đầu, equip ở slot 1
	if d.isNew and #d.inventory == 0 then
		local entry = PlayerData.AddBaller(player, Slots.StarterBallerId)
		if entry then
			d.equipped["1"] = entry.uid
		end
		d.isNew = false
	end
	local npcFolder = Instance.new("Folder")
	npcFolder.Name = "NPCs"
	npcFolder.Parent = plot
	local state = { owner = player, plot = plot, data = d, npcFolder = npcFolder, npcs = {}, active = true }
	states[plot] = state
	statesByPlayer[player] = state
	plot:SetAttribute("Ball", plot:GetAttribute("Ball") or "Classic")
	-- dọn equip trỏ tới Baller không còn / slot chưa mở
	for slot, uid in pairs(d.equipped) do
		local n = tonumber(slot)
		if not n or n > d.slotsUnlocked or not PlayerData.FindBaller(player, uid) then
			d.equipped[slot] = nil
		end
	end
	for slot, uid in pairs(d.equipped) do
		spawnNPC(state, tonumber(slot), PlayerData.FindBaller(player, uid))
	end
	setupSlots(state)
end

function NPCService.ClearPlot(player, plot)
	local state = states[plot]
	if state then
		state.active = false
		for _, npc in pairs(state.npcs) do
			npc.active = false
			VillainLanes.Remove(npc.villain)
		end
		states[plot] = nil
		statesByPlayer[state.owner] = nil
	end
	for _, name in ipairs({ "NPCs", "Dummies" }) do
		local old = plot:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
	local slots = plot:FindFirstChild("Slots")
	if slots then
		for _, pad in ipairs(slots:GetChildren()) do
			clearSlotExtras(pad)
			styleSlot(pad, "locked")
		end
	end
end

function NPCService.Init()
	-- ẩn đĩa slot ở mọi plot ngay từ đầu (kể cả plot chưa có chủ)
	local plotsRoot = workspace:FindFirstChild("PlayerPlots")
	for _, plot in ipairs(plotsRoot and plotsRoot:GetChildren() or {}) do
		local slots = plot:FindFirstChild("Slots")
		for _, pad in ipairs(slots and slots:GetChildren() or {}) do
			hidePad(pad)
		end
	end
	-- Template R15 cho các Baller đã chuyển sang pipeline mới (có `look`); yield một chút lúc khởi động
	BallerR15.Prewarm(Catalog.List)
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	local function remote(class, name)
		local r = remotes:FindFirstChild(name)
		if not r then
			r = Instance.new(class)
			r.Name = name
			r.Parent = remotes
		end
		return r
	end
	npcShot = remote("RemoteEvent", "NPCShot")
	VillainLanes.Init(remotes)
	inventoryChanged = remote("RemoteEvent", "InventoryChanged")
	recruited = remote("RemoteEvent", "Recruited")
	remote("RemoteFunction", "GetInventory").OnServerInvoke = getInventory
	remote("RemoteFunction", "EquipBaller").OnServerInvoke = equip
	remote("RemoteFunction", "UnequipBaller").OnServerInvoke = unequip
	remote("RemoteFunction", "UnlockSlot").OnServerInvoke = unlockNext

	-- Chỉ trong Studio: đưa nhanh một nhóm Baller lên sân của mình để xem diễn (tools/DevAnimeCourt.lua).
	-- Phiên đó KHÔNG lưu dữ liệu (canSave = false) để không ghi Baller thử vào save.
	if game:GetService("RunService"):IsStudio() then
		local ServerStorage = game:GetService("ServerStorage")
		local dev = ServerStorage:FindFirstChild("DevEquipBallers") or Instance.new("BindableFunction")
		dev.Name = "DevEquipBallers"
		dev.OnInvoke = function(player, ids)
			local state = statesByPlayer[player]
			local d = PlayerData.GetData(player)
			if not (state and d) then
				return "no plot"
			end
			d.canSave = false
			d.slotsUnlocked = math.max(d.slotsUnlocked, #ids)
			d.equipped = {}
			for i, id in ipairs(ids) do
				local e = PlayerData.AddBaller(player, id)
				d.equipped[tostring(i)] = e and e.uid or nil
			end
			NPCService.SetupPlot(player, state.plot)
			return "ok (session not saved)"
		end
		dev.Parent = ServerStorage
	end
end

return NPCService
