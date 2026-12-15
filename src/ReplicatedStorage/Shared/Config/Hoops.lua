--[[
	12 tầng rổ (spec mục 5 + 6). TẤT CẢ số liệu là đề xuất để thử, chưa phải economy cuối.

	cost          : Cash trả mỗi lần nâng lên tầng này (tuần tự)
	shotsRequired : số cú ném TRÚNG của chính người chơi, cộng dồn, không bị trừ
	weights       : % theo thứ tự Rarities.Order (Common .. Divine), tổng = 100
	maxRarity     : rarity cao nhất mở ở tầng này (để hiển thị; tính từ weights khi kiểm tra)
	look          : khoá ngoại hình cho HoopBuilder (giai đoạn 4). Mọi tầng giữ nguyên vị trí vành rổ.
]]

local Hoops = {
	{ tier = 1, name = "Rusty Hoop", look = "Rusty", maxRarity = "Common", cost = 0, shotsRequired = 0,
		weights = { 100, 0, 0, 0, 0, 0, 0, 0 } },
	{ tier = 2, name = "Backyard Hoop", look = "Backyard", maxRarity = "Uncommon", cost = 250, shotsRequired = 10,
		weights = { 80, 20, 0, 0, 0, 0, 0, 0 } },
	{ tier = 3, name = "Street Hoop", look = "Street", maxRarity = "Rare", cost = 2500, shotsRequired = 30,
		weights = { 55, 35, 10, 0, 0, 0, 0, 0 } },
	{ tier = 4, name = "Park Pro Hoop", look = "ParkPro", maxRarity = "Epic", cost = 15000, shotsRequired = 75,
		weights = { 40, 38, 20, 2, 0, 0, 0, 0 } },
	{ tier = 5, name = "Pro League Hoop", look = "ProLeague", maxRarity = "Epic", cost = 80000, shotsRequired = 150,
		weights = { 25, 40, 29, 6, 0, 0, 0, 0 } },
	{ tier = 6, name = "Champion Hoop", look = "Champion", maxRarity = "Legendary", cost = 500000, shotsRequired = 300,
		weights = { 15, 35, 35, 14, 1, 0, 0, 0 } },
	{ tier = 7, name = "Cyber Hoop", look = "Cyber", maxRarity = "Legendary", cost = 3000000, shotsRequired = 500,
		weights = { 10, 25, 40, 22, 3, 0, 0, 0 } },
	{ tier = 8, name = "Infernal Hoop", look = "Infernal", maxRarity = "Mythic", cost = 20000000, shotsRequired = 800,
		weights = { 5, 20, 42, 27.8, 5, 0.2, 0, 0 } },
	{ tier = 9, name = "Crystal Hoop", look = "Crystal", maxRarity = "Mythic", cost = 150000000, shotsRequired = 1200,
		weights = { 3, 15, 40, 33, 8, 1, 0, 0 } },
	{ tier = 10, name = "Galaxy Hoop", look = "Galaxy", maxRarity = "Secret", cost = 1000000000, shotsRequired = 2000,
		weights = { 2, 10, 33, 40, 13, 1.95, 0.05, 0 } },
	{ tier = 11, name = "Singularity Hoop", look = "Singularity", maxRarity = "Secret", cost = 10000000000, shotsRequired = 3500,
		weights = { 1, 7, 27, 42, 19, 3.8, 0.2, 0 } },
	{ tier = 12, name = "Divine Hoop", look = "Divine", maxRarity = "Divine", cost = 100000000000, shotsRequired = 5000,
		weights = { 1, 4, 20, 45, 24, 5.49, 0.5, 0.01 } },
}

-- Hệ số luck theo chất lượng cú ném của người chơi (spec mục 7, đề xuất). Miss = không roll.
local SHOT_LUCK = { Miss = nil, Bad = 0.75, Good = 1, Great = 1.5, Perfect = 2 }

-- Luck nhân THEO BẬC rarity (đã chốt: "theo bậc nhẹ"):
--   trọng số rarity bậc i (Common = 0, Uncommon = 1, ..., Divine = 7) × luck ^ (i × LUCK_EXPONENT_PER_RANK)
--   0.5 = nhẹ (Perfect: Divine nhanh ~3.7 lần so với Good) · 1.0 = mạnh (~12 lần) · 0 = tắt luck
-- Common luôn giữ nguyên; rarity có trọng số 0 luôn = 0.
local LUCK_EXPONENT_PER_RANK = 0.5

return {
	List = Hoops,
	ByTier = Hoops, -- tier = chỉ số mảng
	MaxTier = #Hoops,
	ShotLuck = SHOT_LUCK,
	LuckExponentPerRank = LUCK_EXPONENT_PER_RANK,
}
