--[[
	BallerLook: cầu nối giữa bản ghi Catalog và BallerRig + các số hiển thị trên bảng tên.

	BallerLook.Spec(record)          -> bảng ngoại hình cho BallerRig.Build
	BallerLook.IncomePerSecond(record) -> $/giây kỳ vọng (theo bảng ném của rarity)
	BallerLook.OddsOneIn(record, tier) -> N trong "1 in N" ở tầng rổ đó (luck ×1), hoặc nil nếu chưa mở
	BallerLook.FirstTier(rarity)     -> tầng rổ đầu tiên mở rarity này
	BallerLook.Format(n)             -> 1.2K / 3.4M / 5.6B
	BallerLook.StyleFor(record)      -> kiểu ném ShotVisualizer dùng cho họ động tác của nhân vật
]]

local Config = script.Parent:WaitForChild("Config")
local Catalog = require(Config:WaitForChild("Catalog"))
local Rarities = require(Config:WaitForChild("Rarities"))
local ShotResults = require(Config:WaitForChild("ShotResults"))
local Hoops = require(Config:WaitForChild("Hoops"))

local BallerLook = {}

local function hex(h, fallback)
	if type(h) == "string" then
		return Color3.fromHex(h)
	end
	return fallback
end

function BallerLook.Spec(record)
	local v = record.v or {}
	return {
		Id = record.id,
		Name = record.name,
		Rarity = record.rarity,
		Body = record.body or "Normal",
		Head = record.head or "Human",
		Number = v.n or 0,
		Jersey = hex(v.j, Color3.new(1, 1, 1)),
		Trim = hex(v.t, Color3.new(0.2, 0.2, 0.2)),
		Shorts = hex(v.s, Color3.new(0.2, 0.2, 0.2)),
		Shoes = hex(v.sh, Color3.new(0.15, 0.15, 0.15)),
		Skin = hex(v.k, Color3.fromRGB(234, 184, 146)),
		Hair = hex(v.hc, Color3.fromRGB(40, 30, 20)),
		Hair2 = hex(v.hair2),
		HairStyle = v.h, -- nil = không tóc (đầu đặc biệt)
		Face = v.f or "Smile",
		Accessories = v.a or {},
		AccessoryColor = hex(v.ac),
		Sleeve = hex(v.sl),
		Wristband = hex(v.wb),
		Socks = hex(v.so),
		EyeGlow = hex(v.eye),
		Prop = v.prop,
		Fx = record.fx and {
			Type = record.fx.type,
			Color = hex(record.fx.color, Color3.new(1, 1, 1)),
			FootRing = hex(record.fx.ring),
		} or nil,
	}
end

local function income(record)
	local base = record.income or Rarities.Income[record.rarity]
	return base.value, base.interval
end

function BallerLook.IncomePerSecond(record)
	local value, interval = income(record)
	local tbl = record.shotTable or Rarities.Data[record.rarity].ShotTable
	local expected = 0
	for i, p in ipairs(tbl) do
		expected = expected + p * ShotResults[i].MoneyMultiplier
	end
	return value * expected / interval
end

function BallerLook.FirstTier(rarity)
	local idx = table.find(Rarities.Order, rarity)
	for _, hoop in ipairs(Hoops.List) do
		if (hoop.weights[idx] or 0) > 0 then
			return hoop.tier
		end
	end
	return nil
end

function BallerLook.OddsOneIn(record, tier)
	local hoop = Hoops.ByTier[tier]
	local idx = table.find(Rarities.Order, record.rarity)
	if not hoop or not idx then
		return nil
	end
	local w = hoop.weights[idx] or 0
	if w <= 0 then
		return nil
	end
	local pool = #Catalog.ByRarity[record.rarity]
	return 100 / (w / pool)
end

function BallerLook.Format(n)
	local units = { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
	for _, u in ipairs(units) do
		if n >= u[1] then
			local x = n / u[1]
			return (x >= 100 and string.format("%d", math.floor(x + 0.5)) or string.format("%.1f", x)):gsub("%.0$", "") .. u[2]
		end
	end
	if n >= 10 then
		return tostring(math.floor(n + 0.5))
	end
	return (string.format("%.1f", n):gsub("%.0$", ""))
end

-- 12 họ động tác (spec) → kiểu diễn đang có trong ShotVisualizer
local STYLE = {
	SetShot = "SetShot", JumpShot = "JumpShot", GrannyShot = "SetShot", QuickRelease = "Quick",
	PowerShot = "JumpShot", Crossover = "Crossover", BetweenLegs = "BetweenLegs", StepBack = "Crossover",
	Fadeaway = "Fadeaway", Wobble = "SetShot", Spin = "Crossover", SupernaturalCombo = "Signature",
}

function BallerLook.StyleFor(record)
	if record.look and record.look.shot then
		return record.look.shot -- clip riêng của nhân vật dựng trong Blender (BallerAssets.CastLook)
	end
	return STYLE[record.anim] or "JumpShot"
end

return BallerLook
