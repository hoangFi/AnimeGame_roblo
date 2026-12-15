--[[
	Rarity config. Tất cả con số là THỬ NGHIỆM (GDD mục 5 + 6), chưa phải balancing cuối.

	ShotTable: xác suất NPC ném ra Miss / Bad / Good / Great / Perfect (tổng = 1).
	Common / Rare / Legendary / Secret lấy từ GDD; các rarity còn lại nội suy.
]]

local Rarities = {}

Rarities.Order = { "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }

-- Thu nhập mặc định của NPC theo rarity (thử nghiệm; catalog có thể ghi đè bằng trường income).
-- Không gắn với tỉ lệ tuyển quân (spec mục 9: không trộn odds với cân bằng thu nhập).
Rarities.Income = {
	Common = { value = 5, interval = 3.2 },
	Uncommon = { value = 9, interval = 3.0 },
	Rare = { value = 18, interval = 2.8 },
	Epic = { value = 40, interval = 2.7 },
	Legendary = { value = 220, interval = 2.6 },
	Mythic = { value = 600, interval = 2.5 },
	Secret = { value = 2000, interval = 2.4 },
	Divine = { value = 8000, interval = 2.3 },
}

Rarities.Data = {
	Common = {
		Color = Color3.fromRGB(190, 190, 190),
		ShotTable = { 0.35, 0.30, 0.20, 0.10, 0.05 },
	},
	Uncommon = {
		Color = Color3.fromRGB(90, 220, 110),
		ShotTable = { 0.28, 0.28, 0.24, 0.12, 0.08 },
	},
	Rare = {
		Color = Color3.fromRGB(70, 150, 255),
		ShotTable = { 0.20, 0.25, 0.30, 0.15, 0.10 },
	},
	Epic = {
		Color = Color3.fromRGB(180, 90, 255),
		ShotTable = { 0.14, 0.18, 0.28, 0.22, 0.18 },
	},
	Legendary = {
		Color = Color3.fromRGB(255, 200, 40),
		ShotTable = { 0.08, 0.12, 0.25, 0.30, 0.25 },
	},
	Mythic = {
		Color = Color3.fromRGB(255, 70, 90),
		ShotTable = { 0.04, 0.08, 0.18, 0.30, 0.40 },
	},
	Secret = {
		Color = Color3.fromRGB(30, 30, 30),
		ShotTable = { 0.01, 0.04, 0.10, 0.25, 0.60 },
	},
	Divine = {
		Color = Color3.fromRGB(255, 150, 230),
		ShotTable = { 0.00, 0.02, 0.08, 0.20, 0.70 },
	},
}

return Rarities
