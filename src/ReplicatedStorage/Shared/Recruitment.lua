--[[
	Recruitment: hàm thuần (không phụ thuộc game state) để tính tỉ lệ và roll Baller.
	Dùng chung cho server (roll thật) và client (hiển thị tỉ lệ). Truyền Random vào để kiểm thử được.

	Recruitment.EffectiveWeights(tier, luck) -> { [rarity] = % }  (đã chuẩn hoá về 100)
	  Công thức đã chốt ("theo bậc nhẹ"): rarity bậc i (Common = 0 .. Divine = 7) có trọng số ĐÃ MỞ
	  (gốc > 0) được nhân luck ^ (i × Hoops.LuckExponentPerRank), rồi chuẩn hoá.
	  Common giữ nguyên. Rarity có trọng số gốc = 0 luôn = 0 dù luck bao nhiêu.
	Recruitment.RollRarity(rng, tier, luck) -> rarity
	Recruitment.PickBaller(rng, rarity) -> bản ghi catalog (chọn đều trong rarity — mặc định prototype)
	Recruitment.Roll(rng, tier, luck) -> bản ghi catalog
	Recruitment.Validate() -> ok, { lỗi... }   kiểm tra catalog + bảng rổ khi khởi động
]]

local Config = script.Parent:WaitForChild("Config")
local Catalog = require(Config:WaitForChild("Catalog"))
local Hoops = require(Config:WaitForChild("Hoops"))
local Rarities = require(Config:WaitForChild("Rarities"))

local ORDER = Rarities.Order
local Recruitment = {}

function Recruitment.EffectiveWeights(tier, luck)
	local hoop = Hoops.ByTier[tier]
	assert(hoop, "invalid hoop tier " .. tostring(tier))
	luck = luck or 1
	local exponent = Hoops.LuckExponentPerRank or 0
	local raw, total = {}, 0
	for i, rarity in ipairs(ORDER) do
		local w = hoop.weights[i] or 0
		if w > 0 and i > 1 then
			w = w * luck ^ ((i - 1) * exponent)
		end
		raw[rarity] = w
		total = total + w
	end
	local out = {}
	for _, rarity in ipairs(ORDER) do
		out[rarity] = total > 0 and raw[rarity] / total * 100 or 0
	end
	return out
end

function Recruitment.RollRarity(rng, tier, luck)
	local weights = Recruitment.EffectiveWeights(tier, luck)
	local r = rng:NextNumber() * 100
	local acc, last = 0, nil
	for _, rarity in ipairs(ORDER) do
		local w = weights[rarity]
		if w > 0 then
			acc = acc + w
			last = rarity
			if r < acc then
				return rarity
			end
		end
	end
	return last -- sai số dấu phẩy động: trả về rarity cuối cùng có trọng số > 0
end

function Recruitment.PickBaller(rng, rarity)
	local pool = Catalog.ByRarity[rarity]
	assert(pool and #pool > 0, "no ballers for rarity " .. tostring(rarity))
	return pool[rng:NextInteger(1, #pool)]
end

function Recruitment.Roll(rng, tier, luck)
	local rarity = Recruitment.RollRarity(rng, tier, luck)
	return Recruitment.PickBaller(rng, rarity), rarity
end

function Recruitment.Validate()
	local errors = {}
	local function err(msg)
		errors[#errors + 1] = msg
	end
	local validRarity = {}
	for _, r in ipairs(ORDER) do
		validRarity[r] = true
	end
	local validGroup = {}
	for _, g in ipairs(Catalog.Groups) do
		validGroup[g] = true
	end

	-- Catalog: ID duy nhất, đủ 001..MaxId (trừ ID đã bỏ), trường hợp lệ
	local seenId, seenName = {}, {}
	for _, b in ipairs(Catalog.List) do
		if seenId[b.id] then
			err("duplicate id " .. b.id)
		end
		if seenName[b.name] then
			err("duplicate name " .. b.name)
		end
		seenId[b.id], seenName[b.name] = true, true
		if not validRarity[b.rarity] then
			err(b.id .. " invalid rarity " .. tostring(b.rarity))
		end
		if not validGroup[b.group] then
			err(b.id .. " invalid group " .. tostring(b.group))
		end
		if not Catalog.AnimFamilies[b.anim] then
			err(b.id .. " invalid anim " .. tostring(b.anim))
		end
		if not Catalog.BodyPresets[b.body] then
			err(b.id .. " invalid body " .. tostring(b.body))
		end
		local lowTier = b.rarity == "Common" or b.rarity == "Uncommon" or b.rarity == "Rare"
		if lowTier and b.fx then
			err(b.id .. " has persistent FX but is " .. b.rarity .. " (spec: Common..Rare no aura)")
		end
	end
	for i = 1, Catalog.MaxId do
		local id = string.format("%03d", i)
		if Catalog.Retired[id] then
			if seenId[id] then
				err("retired id reused " .. id)
			end
		elseif not seenId[id] then
			err("missing id " .. id)
		end
	end
	for id in pairs(seenId) do
		if tonumber(id) > Catalog.MaxId then
			err("id above MaxId " .. id)
		end
	end

	local exp = Hoops.LuckExponentPerRank
	if type(exp) ~= "number" or exp < 0 then
		err("LuckExponentPerRank must be a number >= 0")
	end

	-- Bảng rổ: tổng 100, tuần tự, mọi rarity có trọng số đều có ít nhất 1 Baller
	for t, hoop in ipairs(Hoops.List) do
		if hoop.tier ~= t then
			err("hoop index " .. t .. " has tier " .. tostring(hoop.tier))
		end
		local sum = 0
		local top
		for i, w in ipairs(hoop.weights) do
			sum = sum + w
			if w < 0 then
				err("hoop " .. t .. " negative weight")
			end
			if w > 0 then
				top = ORDER[i]
				local pool = Catalog.ByRarity[ORDER[i]]
				if not pool or #pool == 0 then
					err("hoop " .. t .. " can roll " .. ORDER[i] .. " but catalog has none")
				end
			end
		end
		if #hoop.weights ~= #ORDER then
			err("hoop " .. t .. " has " .. #hoop.weights .. " weights, expected " .. #ORDER)
		end
		if math.abs(sum - 100) > 1e-6 then
			err(("hoop %d weights sum %.4f"):format(t, sum))
		end
		if top ~= hoop.maxRarity then
			err(("hoop %d maxRarity %s but highest weighted is %s"):format(t, hoop.maxRarity, tostring(top)))
		end
		if t > 1 and (hoop.cost < Hoops.List[t - 1].cost or hoop.shotsRequired < Hoops.List[t - 1].shotsRequired) then
			err("hoop " .. t .. " cost/shots not increasing")
		end
	end
	return #errors == 0, errors
end

return Recruitment
