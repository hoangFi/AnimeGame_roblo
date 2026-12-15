--[[
	Catalog Ballers (spec: docs/specs/Baller_Collection_and_Hoop_Progression.md, mục 3; nhóm Anime:
	docs/specs/Anime_Roster_Proposal.md). Bản ghi được thiết kế cố định (không sinh ngẫu nhiên).
	ID ổn định "001".."MAX_ID" — KHÔNG đổi số khi đã phát hành; ID bỏ đi ghi vào RETIRED và không bao giờ dùng lại.

	Trường:
	  id, name, group, rarity
	  anim   : họ động tác (12 họ, spec mục 4): SetShot JumpShot GrannyShot QuickRelease PowerShot Crossover
	           BetweenLegs StepBack Fadeaway Wobble Spin SupernaturalCombo
	  body   : Normal | Slim | Bulky | Short   (rarity KHÔNG phụ thuộc kích thước)
	  head   : Human (mặc định) | tên đầu đặc biệt (động vật / đồ vật / robot...) — dựng dần ở giai đoạn 5
	  v      : ngoại hình — j áo, t viền, n số áo, s quần, sh giày, k da, h kiểu tóc, hc màu tóc, f mặt,
	           a phụ kiện, sl ống tay, wb băng cổ tay, so tất, prop đồ cầm tay, eye mắt phát sáng
	  fx     : hiệu ứng (chỉ Epic trở lên)
	  income : (tuỳ chọn) ghi đè thu nhập mặc định theo rarity { value, interval }
	Màu viết dạng hex "#RRGGBB" để gọn; Catalog.Color(hex) đổi sang Color3.
]]

local GROUPS = {
	"Street Ballers", "Basketball Stars", "Everyday Ballers", "Animal Ballers",
	"Anime Ballers", "Goofy Ballers", "Fantasy & Sci-fi", "Supernatural Ballers",
}

local ANIM_FAMILIES = {
	SetShot = true, JumpShot = true, GrannyShot = true, QuickRelease = true, PowerShot = true, Crossover = true,
	BetweenLegs = true, StepBack = true, Fadeaway = true, Wobble = true, Spin = true, SupernaturalCombo = true,
}

local BODY_PRESETS = { Normal = true, Slim = true, Bulky = true, Short = true }

-- ID cao nhất đang dùng; ID đã bỏ (065–076: nhóm anime nguyên bản cũ, thay bằng 101–160 ngày 2026-12-04)
local MAX_ID = 160
local RETIRED = {}
for i = 65, 76 do
	RETIRED[string.format("%03d", i)] = true
end

local S, B, E, A, G, F, X, N = GROUPS[1], GROUPS[2], GROUPS[3], GROUPS[4], GROUPS[5], GROUPS[6], GROUPS[7], GROUPS[8]

local List = {
	-- ===== Street Ballers (18) =====
	{ id = "001", name = "Street Rookie", group = S, rarity = "Common", anim = "SetShot", body = "Normal",
		v = { j = "#F5F5F5", t = "#DC3737", n = 7, s = "#DC3737", sh = "#282828", k = "#EAB892", h = "Flat", hc = "#462D1E", f = "Smile" },
		-- P1 benchmark: thân R15 blocky; tóc tạm "Brown Charmer Hair", mặt tạm "Check It" (item miễn phí của Roblox, id đã kiểm trong Studio)
		look = {
			cast = "rookie", -- nhân vật dựng trong Blender (assets/ballers/rookie); các trường dưới là fallback
			hair = 376548738, face = 7074786, -- fallback khi chưa có asset riêng
			shirt = "shirt_rookie", pants = "pants_rookie",
			faces = { default = "face_rookie_default", Determined = "face_rookie_determined", Hype = "face_rookie_hype" },
		} },
	{ id = "002", name = "Backyard Billy", group = S, rarity = "Common", anim = "SetShot", body = "Normal",
		v = { j = "#4CAF50", t = "#2E7D32", n = 2, s = "#8D7B68", sh = "#5D4037", k = "#F0C8A0", h = "Buzz", hc = "#C69C6D", f = "Smile" } },
	{ id = "003", name = "Skinny Sam", group = S, rarity = "Common", anim = "JumpShot", body = "Slim",
		v = { j = "#90CAF9", t = "#FFFFFF", n = 11, s = "#455A64", sh = "#FFFFFF", k = "#D9A57A", h = "Spiky", hc = "#2B1B12", f = "Grin" } },
	{ id = "004", name = "Big Joe", group = S, rarity = "Common", anim = "SetShot", body = "Bulky",
		v = { j = "#9E9E9E", t = "#616161", n = 44, s = "#424242", sh = "#212121", k = "#8D5524", h = "Buzz", hc = "#1B1B1B", f = "Smile" } },
	{ id = "005", name = "Hoodie Kid", group = S, rarity = "Common", anim = "JumpShot", body = "Short",
		v = { j = "#757575", t = "#BDBDBD", n = 5, s = "#37474F", sh = "#ECEFF1", k = "#C68C64", h = "Buzz", hc = "#2B1B12", f = "Determined", a = { "Hood" }, ac = "#757575" } },
	{ id = "006", name = "Flip Flop Fred", group = S, rarity = "Common", anim = "SetShot", body = "Normal",
		v = { j = "#FF9800", t = "#FFE0B2", n = 6, s = "#0288D1", sh = "#FFEB3B", k = "#F3C9A5", h = "Flat", hc = "#E0B050", f = "Grin", shoe = "Sandals" } },
	{ id = "007", name = "Sweaty Steve", group = S, rarity = "Common", anim = "SetShot", body = "Normal",
		v = { j = "#FDD835", t = "#F57F17", n = 17, s = "#5D4037", sh = "#FFFFFF", k = "#E8B48A", h = "Buzz", hc = "#7B4B2A", f = "Grin", a = { "Towel" } } },
	{ id = "008", name = "Little Buckets", group = S, rarity = "Common", anim = "SetShot", body = "Short",
		v = { j = "#E53935", t = "#FFFFFF", n = 0, s = "#E53935", sh = "#212121", k = "#A0663F", h = "Buzz", hc = "#1B1B1B", f = "Smile", a = { "Cap" }, ac = "#1E88E5", baggy = true } },
	{ id = "009", name = "Weekend Will", group = S, rarity = "Common", anim = "JumpShot", body = "Normal",
		v = { j = "#7E57C2", t = "#D1C4E9", n = 9, s = "#311B92", sh = "#FFFFFF", k = "#EAB892", h = "Flat", hc = "#3E2723", f = "Smile", wb = "#FFFFFF" } },
	{ id = "010", name = "Corner Kid", group = S, rarity = "Uncommon", anim = "Crossover", body = "Normal",
		v = { j = "#3CBE6E", t = "#FAFAFA", n = 3, s = "#1E6E3C", sh = "#FAFAFA", k = "#6E442A", h = "Afro", hc = "#191919", f = "Grin", a = { "Headband" }, ac = "#FAFAFA", wb = "#FAFAFA" } },
	{ id = "011", name = "Street Skater", group = S, rarity = "Uncommon", anim = "StepBack", body = "Slim",
		v = { j = "#26A69A", t = "#004D40", n = 21, s = "#5D4037", sh = "#212121", k = "#F1C27D", h = "Flat", hc = "#8D6E63", f = "Smug", a = { "Beanie" }, ac = "#D84315" } },
	{ id = "012", name = "Park Veteran", group = S, rarity = "Uncommon", anim = "Fadeaway", body = "Normal",
		v = { j = "#2E7D32", t = "#A5D6A7", n = 33, s = "#1B5E20", sh = "#3E2723", k = "#8D5524", h = "Buzz", hc = "#424242", f = "Determined", a = { "Beard" }, ac = "#424242" } },
	{ id = "013", name = "Quick Ricky", group = S, rarity = "Uncommon", anim = "Crossover", body = "Short",
		v = { j = "#FFFFFF", t = "#E53935", n = 1, s = "#E53935", sh = "#E53935", k = "#E0AC69", h = "Mohawk", hc = "#E53935", f = "Grin" } },
	{ id = "014", name = "Street Captain", group = S, rarity = "Uncommon", anim = "JumpShot", body = "Normal",
		v = { j = "#212121", t = "#FF6F00", n = 14, s = "#212121", sh = "#FF6F00", k = "#A0663F", h = "Braids", hc = "#1B1B1B", f = "Determined", a = { "Armband" }, ac = "#FF6F00" } },
	{ id = "015", name = "Concrete King", group = S, rarity = "Rare", anim = "PowerShot", body = "Bulky",
		v = { j = "#9E9E9E", t = "#ECEFF1", n = 15, s = "#616161", sh = "#ECEFF1", k = "#C68C64", h = "Flat", hc = "#212121", f = "Smug", a = { "Chain" }, ac = "#CFD8DC" } },
	{ id = "016", name = "Midnight Hooper", group = S, rarity = "Rare", anim = "StepBack", body = "Slim",
		v = { j = "#1A1A2E", t = "#7B2CBF", n = 12, s = "#1A1A2E", sh = "#7B2CBF", k = "#8D5524", h = "Buzz", hc = "#0D0D0D", f = "Cool", a = { "Hood" }, ac = "#2D1B4E" } },
	{ id = "017", name = "Alley Ace", group = S, rarity = "Rare", anim = "BetweenLegs", body = "Normal",
		v = { j = "#00BFA5", t = "#FFFFFF", n = 17, s = "#00695C", sh = "#FFFFFF", k = "#6E442A", h = "Braids", hc = "#1B1B1B", f = "Smug", wb = "#00BFA5" } },
	{ id = "018", name = "Neighborhood Legend", group = S, rarity = "Epic", anim = "Crossover", body = "Normal",
		v = { j = "#B71C1C", t = "#FFD54F", n = 1, s = "#212121", sh = "#FFD54F", k = "#8D5524", h = "Flat", hc = "#1B1B1B", f = "Smug", a = { "VarsityJacket", "Chain" }, ac = "#B71C1C" },
		fx = { type = "Sparkle", color = "#FFD54F", ring = "#FFD54F" } },

	-- ===== Basketball Stars (18) =====
	{ id = "019", name = "Bench Rookie", group = B, rarity = "Common", anim = "SetShot", body = "Normal",
		v = { j = "#1E88E5", t = "#CFD8DC", n = 19, s = "#1565C0", sh = "#CFD8DC", k = "#F1C27D", h = "Buzz", hc = "#4E342E", f = "Smile" } },
	{ id = "020", name = "Hustle Guard", group = B, rarity = "Common", anim = "QuickRelease", body = "Slim",
		v = { j = "#FDD835", t = "#212121", n = 20, s = "#212121", sh = "#FDD835", k = "#A0663F", h = "Buzz", hc = "#1B1B1B", f = "Determined" } },
	{ id = "021", name = "Big Rebound", group = B, rarity = "Uncommon", anim = "PowerShot", body = "Bulky",
		v = { j = "#283C82", t = "#FFAA28", n = 54, s = "#192350", sh = "#FFAA28", k = "#563622", h = "Buzz", hc = "#141414", f = "Cool", wb = "#FFAA28" } },
	{ id = "022", name = "Fast Break", group = B, rarity = "Uncommon", anim = "QuickRelease", body = "Slim",
		v = { j = "#1DE9B6", t = "#004D40", n = 22, s = "#004D40", sh = "#FFFFFF", k = "#C68C64", h = "Flat", hc = "#1B1B1B", f = "Grin", a = { "Headband" }, ac = "#212121" } },
	{ id = "023", name = "Three Point Theo", group = B, rarity = "Uncommon", anim = "JumpShot", body = "Normal",
		v = { j = "#FFFFFF", t = "#7B1FA2", n = 3, s = "#7B1FA2", sh = "#FFFFFF", k = "#EAB892", h = "Flat", hc = "#5D4037", f = "Determined", a = { "SportGlasses" }, ac = "#7B1FA2" } },
	{ id = "024", name = "The Sixth Man", group = B, rarity = "Uncommon", anim = "JumpShot", body = "Normal",
		v = { j = "#D32F2F", t = "#9E9E9E", n = 6, s = "#616161", sh = "#D32F2F", k = "#A0663F", h = "Braids", hc = "#1B1B1B", f = "Smug", sl = "#9E9E9E" } },
	{ id = "025", name = "Sky Hopper", group = B, rarity = "Rare", anim = "JumpShot", body = "Slim",
		v = { j = "#326EEB", t = "#FFD73C", n = 38, s = "#1E46BE", sh = "#FFD73C", k = "#965F3C", h = "Mohawk", hc = "#1E1914", f = "Grin", sl = "#FAFAFA" } },
	{ id = "026", name = "Longshot", group = B, rarity = "Rare", anim = "JumpShot", body = "Slim",
		v = { j = "#1565C0", t = "#CFD8DC", n = 26, s = "#0D47A1", sh = "#CFD8DC", k = "#F1C27D", h = "Flat", hc = "#3E2723", f = "Determined", tall = true } },
	{ id = "027", name = "Wild Rebound", group = B, rarity = "Rare", anim = "PowerShot", body = "Bulky",
		v = { j = "#FF6D00", t = "#7B1FA2", n = 27, s = "#7B1FA2", sh = "#FF6D00", k = "#8D5524", h = "Spiky", hc = "#E040FB", hair2 = "#00E5FF", f = "Fierce" } },
	{ id = "028", name = "The Architect", group = B, rarity = "Rare", anim = "JumpShot", body = "Bulky",
		v = { j = "#FFFFFF", t = "#00ACC1", n = 28, s = "#00ACC1", sh = "#FFFFFF", k = "#563622", h = "Buzz", hc = "#141414", f = "Determined", wb = "#00ACC1" } },
	{ id = "029", name = "Ankle Breaker", group = B, rarity = "Rare", anim = "Crossover", body = "Slim",
		v = { j = "#212121", t = "#2979FF", n = 29, s = "#212121", sh = "#2979FF", k = "#6E442A", h = "Braids", hc = "#1B1B1B", f = "Smug", wb = "#2979FF" } },
	{ id = "030", name = "Professor Handles", group = B, rarity = "Epic", anim = "BetweenLegs", body = "Normal",
		v = { j = "#6E32AA", t = "#3CE6D2", n = 62, s = "#3C1964", sh = "#3CE6D2", k = "#A0693C", h = "Braids", hc = "#191414", f = "Smug", a = { "SportGlasses" }, ac = "#3CE6D2", sl = "#3C1964" },
		fx = { type = "HandStreaks", color = "#3CE6D2", ring = "#AA5AFF" } },
	{ id = "031", name = "The Titan", group = B, rarity = "Epic", anim = "PowerShot", body = "Bulky",
		v = { j = "#1E3A8A", t = "#CD7F32", n = 31, s = "#1E3A8A", sh = "#CD7F32", k = "#8D5524", h = "Buzz", hc = "#141414", f = "Fierce", wb = "#CD7F32" },
		fx = { type = "Sparkle", color = "#CD7F32", ring = "#CD7F32" } },
	{ id = "032", name = "The Magician", group = B, rarity = "Epic", anim = "Spin", body = "Slim",
		v = { j = "#FFFFFF", t = "#FF6D00", n = 32, s = "#FF6D00", sh = "#FFFFFF", k = "#E0AC69", h = "Spiky", hc = "#3E2723", f = "Grin", wb = "#FF6D00" },
		fx = { type = "Sparkle", color = "#FFAB40", ring = "#FF6D00" } },
	{ id = "033", name = "Midnight Ace", group = B, rarity = "Epic", anim = "Fadeaway", body = "Normal",
		v = { j = "#111111", t = "#D50000", n = 33, s = "#111111", sh = "#D50000", k = "#6E442A", h = "Flat", hc = "#0D0D0D", f = "Determined" },
		fx = { type = "Sparks", color = "#FF1744", ring = "#D50000" } },
	{ id = "034", name = "Air King", group = B, rarity = "Legendary", anim = "Fadeaway", body = "Slim",
		v = { j = "#D0202A", t = "#151515", n = 34, s = "#D0202A", sh = "#151515", k = "#6E442A", h = "Buzz", hc = "#141414", f = "Smug" }, -- áo đỏ viền đen, bỏ cánh (2026-12-02)
		fx = { type = "Sparkle", color = "#FF5252", ring = "#D0202A" }, -- đỏ theo áo (2026-12-02)
		look = { cast = "airking" }, -- P4/P5 benchmark: dựng trong Blender
	},
	{ id = "035", name = "The Commander", group = B, rarity = "Legendary", anim = "PowerShot", body = "Bulky",
		v = { j = "#1A237E", t = "#CD7F32", n = 35, s = "#1A237E", sh = "#CD7F32", k = "#8D5524", h = "Flat", hc = "#141414", f = "Fierce", a = { "Armband" }, ac = "#CD7F32" },
		fx = { type = "Sparkle", color = "#FFB74D", ring = "#CD7F32" } },
	{ id = "036", name = "The Sniper", group = B, rarity = "Mythic", anim = "QuickRelease", body = "Slim",
		v = { j = "#FFFFFF", t = "#80D8FF", n = 36, s = "#E1F5FE", sh = "#80D8FF", k = "#F1C27D", h = "Flat", hc = "#ECEFF1", f = "Cool", a = { "SportGlasses" }, ac = "#80D8FF", eye = "#80D8FF" },
		fx = { type = "Target", color = "#80D8FF", ring = "#40C4FF" } },

	-- ===== Everyday Ballers (14) =====
	{ id = "037", name = "Old Man Buck", group = E, rarity = "Common", anim = "SetShot", body = "Normal",
		v = { j = "#E6C878", t = "#784B28", n = 46, s = "#784B28", sh = "#784B28", so = "#FAFAFA", k = "#D6A076", h = "Buzz", hc = "#BEBEBE", f = "Grin", a = { "SportGlasses", "Mustache" }, ac = "#C87828" },
		-- P3 benchmark: thân R15 + áo/quần/mặt/phụ kiện tự làm (BallerAssets)
		look = {
			cast = "buck",
			face = 616380929, -- fallback "The Winning Smile"
			shirt = "shirt_buck", pants = "pants_buck",
			faces = { default = "face_buck_default", Determined = "face_buck_determined", Hype = "face_buck_hype" },
			acc = {
				{ mesh = "buck_hairring", color = "#D2D2D2", attach = "HairAttachment" },
				{ mesh = "buck_mustache", color = "#C8C8C8", attach = "FaceFrontAttachment" },
				{ mesh = "buck_goggles", color = "#2A2A2E", attach = "FaceFrontAttachment" },
				{ mesh = "buck_lens", color = "#8FD3FF", transparency = 0.45, reflectance = 0.2, attach = "FaceFrontAttachment" },
			},
		} },
	{ id = "038", name = "Delivery Dan", group = E, rarity = "Common", anim = "JumpShot", body = "Normal",
		v = { j = "#785537", t = "#FFC83C", n = 12, s = "#BEAA78", sh = "#5A4632", k = "#C68C64", h = "Buzz", hc = "#2D1E14", f = "Smile", a = { "Cap" }, ac = "#FFC83C", prop = "Box" } },
	{ id = "039", name = "Office Oliver", group = E, rarity = "Common", anim = "Wobble", body = "Normal",
		v = { j = "#FAFAFA", t = "#1565C0", n = 0, s = "#37474F", sh = "#212121", k = "#F3C9A5", h = "Flat", hc = "#5D4037", f = "Smile", a = { "Tie" }, ac = "#1565C0", outfit = "Shirt" } },
	{ id = "040", name = "Janitor Jim", group = E, rarity = "Common", anim = "SetShot", body = "Bulky",
		v = { j = "#607D8B", t = "#455A64", n = 0, s = "#455A64", sh = "#212121", k = "#D9A57A", h = "Buzz", hc = "#757575", f = "Smile", a = { "Gloves" }, ac = "#FFEB3B", outfit = "Uniform" } },
	{ id = "041", name = "Farmer Frank", group = E, rarity = "Common", anim = "GrannyShot", body = "Bulky",
		v = { j = "#EF5350", t = "#1565C0", n = 0, s = "#1565C0", sh = "#5D4037", k = "#E8B48A", h = "Buzz", hc = "#A1887F", f = "Grin", a = { "StrawHat", "Overalls" }, ac = "#E6C878" } },
	{ id = "042", name = "Sleepy Student", group = E, rarity = "Common", anim = "Wobble", body = "Slim",
		v = { j = "#FAFAFA", t = "#283593", n = 0, s = "#283593", sh = "#212121", k = "#F1C27D", h = "Spiky", hc = "#212121", f = "Sleepy", a = { "Tie" }, ac = "#C62828", outfit = "Shirt" } },
	{ id = "043", name = "Pizza Pete", group = E, rarity = "Common", anim = "JumpShot", body = "Normal",
		v = { j = "#D32F2F", t = "#FFFFFF", n = 0, s = "#212121", sh = "#212121", k = "#E0AC69", h = "Flat", hc = "#3E2723", f = "Grin", a = { "Cap" }, ac = "#D32F2F", prop = "PizzaBox" } },
	{ id = "044", name = "Tourist Tom", group = E, rarity = "Common", anim = "Wobble", body = "Bulky",
		v = { j = "#00BCD4", t = "#FFEB3B", n = 0, s = "#FFF59D", sh = "#8D6E63", k = "#F8D0B0", h = "Buzz", hc = "#C69C6D", f = "Grin", a = { "Shades" }, outfit = "Hawaiian", shoe = "Sandals" } },
	{ id = "045", name = "Grandma Buckets", group = E, rarity = "Uncommon", anim = "GrannyShot", body = "Short",
		v = { j = "#CE93D8", t = "#F3E5F5", n = 0, s = "#7B1FA2", sh = "#5D4037", k = "#F3C9A5", h = "Bun", hc = "#E0E0E0", f = "Smile", a = { "Glasses" }, ac = "#424242", outfit = "Cardigan" } },
	{ id = "046", name = "Chef Gordon", group = E, rarity = "Uncommon", anim = "QuickRelease", body = "Normal",
		v = { j = "#FAFAFA", t = "#212121", n = 0, s = "#212121", sh = "#212121", k = "#F1C27D", h = "Buzz", hc = "#FFD54F", f = "Fierce", a = { "ChefHat", "Apron" }, ac = "#FAFAFA" } },
	{ id = "047", name = "Construction Carl", group = E, rarity = "Uncommon", anim = "PowerShot", body = "Bulky",
		v = { j = "#FF6F00", t = "#FFEB3B", n = 0, s = "#1565C0", sh = "#5D4037", k = "#C68C64", h = "Buzz", hc = "#3E2723", f = "Grin", a = { "HardHat", "SafetyVest" }, ac = "#FFD600" } },
	{ id = "048", name = "Officer Oscar", group = E, rarity = "Uncommon", anim = "JumpShot", body = "Normal",
		v = { j = "#1A237E", t = "#FFD54F", n = 0, s = "#1A237E", sh = "#212121", k = "#8D5524", h = "Buzz", hc = "#141414", f = "Determined", a = { "PoliceCap" }, ac = "#1A237E", outfit = "Uniform" } },
	{ id = "049", name = "Doctor Dunk", group = E, rarity = "Rare", anim = "SetShot", body = "Normal",
		v = { j = "#B2EBF2", t = "#FFFFFF", n = 0, s = "#00838F", sh = "#FFFFFF", k = "#E0AC69", h = "Flat", hc = "#4E342E", f = "Determined", a = { "LabCoat", "Stethoscope" }, ac = "#FAFAFA" } },
	{ id = "050", name = "Firefighter Blaze", group = E, rarity = "Rare", anim = "PowerShot", body = "Bulky",
		v = { j = "#212121", t = "#FFD600", n = 0, s = "#212121", sh = "#212121", k = "#A0663F", h = "Buzz", hc = "#1B1B1B", f = "Fierce", a = { "FireHelmet", "FireCoat" }, ac = "#D32F2F" } },

	-- ===== Animal Ballers (14) =====
	{ id = "051", name = "Waddle", group = A, rarity = "Common", anim = "SetShot", body = "Short", head = "Duck",
		v = { j = "#FFEB3B", t = "#FF9800", n = 1, s = "#FFEB3B", sh = "#FF9800", k = "#FFEB3B", f = "Smile" } },
	{ id = "052", name = "Bucket Cat", group = A, rarity = "Common", anim = "JumpShot", body = "Normal", head = "Cat",
		v = { j = "#1E88E5", t = "#FFFFFF", n = 9, s = "#1E88E5", sh = "#FFFFFF", k = "#FF9800", f = "Smug" } },
	-- 2026-12-02: thay Doggy Dribbler bằng tê giác (chủ game duyệt, dựng theo ảnh mẫu GPT: rhino_gpt_concept.png)
	{ id = "053", name = "Rumble Rhino", group = A, rarity = "Common", anim = "SetShot", body = "Bulky", head = "Rhino",
		v = { j = "#B3242F", t = "#FAFAFA", n = 34, s = "#B3242F", sh = "#FAFAFA", k = "#8A8D91", f = "Fierce" } },
	{ id = "054", name = "Chubby Hamster", group = A, rarity = "Common", anim = "GrannyShot", body = "Short", head = "Hamster",
		v = { j = "#FFF176", t = "#F57F17", n = 4, s = "#F57F17", sh = "#FFFFFF", k = "#FFCC80", f = "Smile" } },
	{ id = "055", name = "Panda Hooper", group = A, rarity = "Uncommon", anim = "SetShot", body = "Bulky", head = "Panda",
		v = { j = "#43A047", t = "#FFFFFF", n = 55, s = "#43A047", sh = "#212121", k = "#FAFAFA", f = "Smile" } },
	{ id = "056", name = "Penguin Pete", group = A, rarity = "Uncommon", anim = "Wobble", body = "Short", head = "Penguin",
		v = { j = "#FAFAFA", t = "#1E88E5", n = 56, s = "#212121", sh = "#FF9800", k = "#212121", f = "Smile", a = { "Scarf" }, ac = "#1E88E5" } },
	{ id = "057", name = "Bunny Bounce", group = A, rarity = "Uncommon", anim = "JumpShot", body = "Slim", head = "Bunny",
		v = { j = "#F48FB1", t = "#FFFFFF", n = 57, s = "#F48FB1", sh = "#FFFFFF", k = "#FAFAFA", f = "Grin" } },
	{ id = "058", name = "Fox Flash", group = A, rarity = "Uncommon", anim = "Crossover", body = "Slim", head = "Fox",
		v = { j = "#212121", t = "#FF6D00", n = 58, s = "#212121", sh = "#FF6D00", k = "#FF6D00", f = "Smug", a = { "Tail" }, ac = "#FF6D00" } },
	{ id = "059", name = "Dunky Duck", group = A, rarity = "Rare", anim = "Crossover", body = "Normal", head = "Duck",
		v = { j = "#FAFAFA", t = "#D32F2F", n = 59, s = "#D32F2F", sh = "#FF9800", k = "#FFEB3B", f = "Cool", a = { "Shades", "Headband" }, ac = "#D32F2F" },
		look = { cast = "duck" }, -- P4/P5 benchmark: dựng trong Blender
	},
	{ id = "060", name = "Kangaroo Kicks", group = A, rarity = "Rare", anim = "JumpShot", body = "Normal", head = "Kangaroo",
		v = { j = "#FFB300", t = "#2E7D32", n = 60, s = "#2E7D32", sh = "#FFB300", k = "#BF8040", f = "Grin", a = { "Pouch" }, ac = "#A0703A" } },
	{ id = "061", name = "Croc Handles", group = A, rarity = "Rare", anim = "BetweenLegs", body = "Bulky", head = "Croc",
		v = { j = "#6D4C41", t = "#C5E1A5", n = 61, s = "#6D4C41", sh = "#C5E1A5", k = "#558B2F", f = "Grin" } },
	{ id = "062", name = "Shark Shooter", group = A, rarity = "Epic", anim = "Spin", body = "Bulky", head = "Shark",
		v = { j = "#1A237E", t = "#4FC3F7", n = 62, s = "#1A237E", sh = "#4FC3F7", k = "#78909C", f = "Grin" },
		fx = { type = "Bubbles", color = "#B3E5FC", ring = "#4FC3F7" } },
	{ id = "063", name = "Big Monke", group = A, rarity = "Legendary", anim = "PowerShot", body = "Bulky", head = "Gorilla",
		v = { j = "#212121", t = "#FFD54F", n = 63, s = "#212121", sh = "#FFD54F", k = "#424242", f = "Fierce", wb = "#FFD54F" },
		fx = { type = "Sparkle", color = "#FFD54F", ring = "#FFC107" } },
	{ id = "064", name = "Emperor Dragon", group = A, rarity = "Secret", anim = "SupernaturalCombo", body = "Bulky", head = "Dragon",
		v = { j = "#00695C", t = "#FFD700", n = 64, s = "#004D40", sh = "#FFD700", k = "#2E7D32", f = "Fierce", eye = "#FFD700" },
		fx = { type = "Orbit", color = "#FFD700", ring = "#00BFA5" } },

	-- ===== Anime Ballers (60) — 10 bộ × 6, lúc ra mắt chỉ lấy phần đầu mỗi bộ; phần sau để update
	-- (docs/specs/Anime_Roster_Proposal.md). Tên nhại mức "Goko". ID 065–076 (nhóm anime nguyên bản cũ) đã bỏ, KHÔNG dùng lại. =====
	-- Dragon Ball: Dragon Ball Z (Saiyan + Namek)
	{ id = "101", name = "Kurilo", group = G, rarity = "Common", anim = "SetShot", body = "Short",
		v = { j = "#F57C00", t = "#1565C0", n = 1, s = "#F57C00", sh = "#1565C0", k = "#FAD7B9", f = "Smile" } },
	{ id = "102", name = "Gohen", group = G, rarity = "Uncommon", anim = "JumpShot", body = "Short",
		v = { j = "#6A1B9A", t = "#D32F2F", n = 2, s = "#6A1B9A", sh = "#D32F2F", k = "#FAD7B9", h = "Spiky", hc = "#141414", f = "Determined" } },
	-- Pikolo: đứng khoanh tay "farm aura" rất lâu nhưng cú nào cũng Perfect. Thu nhập/giây giữ như Rare thường:
	-- Rare kỳ vọng x0.9 / 2.8s; Perfect x2.5 -> 2.8 * 2.5 / 0.9 ≈ 7.8s một cú.
	{ id = "103", name = "Pikolo", group = G, rarity = "Rare", anim = "PowerShot", body = "Slim",
		shotTable = { 0, 0, 0, 0, 1 }, income = { value = 18, interval = 7.8 },
		v = { j = "#5E35B1", t = "#E53935", n = 3, s = "#5E35B1", sh = "#6D4C41", k = "#6BBF59", f = "Fierce", a = { "Beanie", "Scarf" }, ac = "#FAFAFA" } }, -- hào quang "farm aura" của bản dựng Blender: BallerAssets.CastLook.pikolo.ki (không phải fx)
	{ id = "104", name = "The Prince", group = G, rarity = "Epic", anim = "Fadeaway", body = "Normal",
		v = { j = "#1A237E", t = "#FAFAFA", n = 4, s = "#1A237E", sh = "#FAFAFA", k = "#FAD7B9", h = "Spiky", hc = "#141414", f = "Smug" },
		fx = { type = "Ki", color = "#E3F2FD", ring = "#90CAF9", preset = "Ki" } },
	-- Goko: Dịch chuyển tức thời tới rổ úp bóng rồi về (~4s/cú) -> giãn nhịp, giữ thu nhập/giây Legendary (220/2.6s)
	{ id = "105", name = "Goko", group = G, rarity = "Legendary", anim = "SupernaturalCombo", body = "Normal",
		income = { value = 389, interval = 4.6 },
		v = { j = "#F57C00", t = "#1565C0", n = 5, s = "#F57C00", sh = "#1565C0", k = "#FAD7B9", h = "Spiky", hc = "#141414", f = "Determined", wb = "#1565C0" },
		fx = { type = "Ki", color = "#FFFFFF", ring = "#C8DEFF", preset = "Ki" } },
	-- Frezza: điều khiển bóng bằng siêu năng lực, bóng trôi chậm vào rổ (~4s/cú) -> giãn nhịp, giữ thu nhập/giây Mythic (600/2.5s)
	{ id = "106", name = "Frezza", group = G, rarity = "Mythic", anim = "SupernaturalCombo", body = "Short",
		income = { value = 1080, interval = 4.5 },
		v = { j = "#F5F5F5", t = "#7B1FA2", n = 6, s = "#F5F5F5", sh = "#F5F5F5", k = "#F0F0F5", f = "Smug", eye = "#D50000" },
		fx = { type = "Ki", color = "#E1BEE7", ring = "#AA00FF", preset = "Violet" } },
	-- Naruto: Naruto phần 1
	{ id = "107", name = "Sakra", group = G, rarity = "Common", anim = "SetShot", body = "Slim",
		v = { j = "#D32F2F", t = "#FAFAFA", n = 7, s = "#424242", sh = "#1565C0", k = "#FAD7B9", h = "SideSwept", hc = "#F48FB1", f = "Determined", a = { "Headband" }, ac = "#1565C0" } },
	{ id = "108", name = "Rok Lee", group = G, rarity = "Uncommon", anim = "QuickRelease", body = "Slim",
		v = { j = "#2E7D32", t = "#FF6F00", n = 8, s = "#2E7D32", sh = "#FF6F00", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Hype", wb = "#FAFAFA" } },
	{ id = "109", name = "Naruo", group = G, rarity = "Rare", anim = "Crossover", body = "Normal",
		v = { j = "#FF6F00", t = "#212121", n = 9, s = "#FF6F00", sh = "#1565C0", k = "#FAD7B9", h = "Spiky", hc = "#FFD600", f = "Grin", a = { "Headband" }, ac = "#1565C0" } },
	{ id = "110", name = "Sasko", group = G, rarity = "Epic", anim = "Fadeaway", body = "Slim",
		v = { j = "#1565C0", t = "#FAFAFA", n = 10, s = "#FAFAFA", sh = "#212121", k = "#FAD7B9", h = "Spiky", hc = "#141414", f = "Cool", eye = "#D50000" },
		fx = { type = "Sparks", color = "#82B1FF", ring = "#2962FF" } },
	{ id = "111", name = "Kakashe", group = G, rarity = "Legendary", anim = "QuickRelease", body = "Normal",
		v = { j = "#33691E", t = "#263238", n = 11, s = "#263238", sh = "#1565C0", k = "#FAD7B9", h = "Spiky", hc = "#E0E0E0", f = "Cool", a = { "Headband" }, ac = "#1565C0", eye = "#D50000" },
		fx = { type = "Sparks", color = "#B3E5FC", ring = "#2979FF" } },
	{ id = "112", name = "Gara", group = G, rarity = "Mythic", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#8D3B2B", t = "#BCAAA4", n = 12, s = "#5D4037", sh = "#5D4037", k = "#FAD7B9", h = "Flat", hc = "#C62828", f = "Cool" },
		fx = { type = "FloatingRocks", color = "#D7B377", ring = "#A1887F" } },
	-- One Piece: East Blue
	{ id = "113", name = "Usop", group = G, rarity = "Common", anim = "SetShot", body = "Normal",
		v = { j = "#8D6E63", t = "#FFEB3B", n = 13, s = "#6D4C41", sh = "#4E342E", k = "#A0663F", h = "Afro", hc = "#141414", f = "Grin" } },
	{ id = "114", name = "Namy", group = G, rarity = "Uncommon", anim = "JumpShot", body = "Slim",
		v = { j = "#FAFAFA", t = "#1565C0", n = 14, s = "#1565C0", sh = "#F57C00", k = "#FAD7B9", h = "SideSwept", hc = "#FF8F00", f = "Smile" } },
	{ id = "115", name = "Sanjy", group = G, rarity = "Rare", anim = "StepBack", body = "Slim",
		v = { j = "#212121", t = "#FAFAFA", n = 15, s = "#212121", sh = "#212121", k = "#FAD7B9", h = "SideSwept", hc = "#FFD54F", f = "Cool", a = { "Tie" }, ac = "#1565C0" } },
	{ id = "116", name = "Zorro", group = G, rarity = "Epic", anim = "PowerShot", body = "Normal",
		v = { j = "#FAFAFA", t = "#2E7D32", n = 16, s = "#212121", sh = "#212121", k = "#FAD7B9", h = "Buzz", hc = "#43A047", f = "Fierce", a = { "Armband" }, ac = "#212121" },
		fx = { type = "Sparks", color = "#69F0AE", ring = "#2E7D32" } },
	{ id = "117", name = "Lufy", group = G, rarity = "Legendary", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#D32F2F", t = "#FFD600", n = 17, s = "#1565C0", sh = "#FFE0B2", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Grin", a = { "StrawHat" } },
		fx = { type = "Sparkle", color = "#FFCDD2", ring = "#D32F2F" } },
	{ id = "118", name = "Mihoke", group = G, rarity = "Mythic", anim = "Fadeaway", body = "Normal",
		v = { j = "#212121", t = "#C62828", n = 18, s = "#212121", sh = "#212121", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Cool", a = { "ShoulderJacket" }, ac = "#212121", eye = "#FFD600" },
		fx = { type = "Afterimage", color = "#B2DFDB", ring = "#004D40" } },
	-- Demon Slayer: mùa 1 (đến núi Natagumo)
	{ id = "119", name = "Inoske", group = G, rarity = "Common", anim = "PowerShot", body = "Normal",
		v = { j = "#5D4037", t = "#1565C0", n = 19, s = "#1565C0", sh = "#FAFAFA", k = "#FAD7B9", h = "Mohawk", hc = "#3E2723", f = "Fierce" } },
	{ id = "120", name = "Zenitzu", group = G, rarity = "Uncommon", anim = "QuickRelease", body = "Normal",
		v = { j = "#FBC02D", t = "#FAFAFA", n = 20, s = "#212121", sh = "#FAFAFA", k = "#FAD7B9", h = "Spiky", hc = "#FFD600", f = "Sleepy" } },
	{ id = "121", name = "Nezko", group = G, rarity = "Rare", anim = "JumpShot", body = "Short",
		v = { j = "#F48FB1", t = "#6D4C41", n = 21, s = "#F48FB1", sh = "#4E342E", k = "#FAD7B9", h = "SideSwept", hc = "#141414", f = "Cool", eye = "#F06292" } },
	{ id = "122", name = "Tanjro", group = G, rarity = "Epic", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#212121", t = "#2E7D32", n = 22, s = "#212121", sh = "#FAFAFA", k = "#FAD7B9", h = "Spiky", hc = "#8D2A1E", f = "Determined" },
		fx = { type = "Bubbles", color = "#81D4FA", ring = "#0288D1" } },
	{ id = "123", name = "Ruy", group = G, rarity = "Legendary", anim = "SupernaturalCombo", body = "Slim",
		v = { j = "#FAFAFA", t = "#C62828", n = 23, s = "#FAFAFA", sh = "#FAFAFA", k = "#F5EEF0", h = "Flat", hc = "#FAFAFA", f = "Cool", eye = "#D50000" },
		fx = { type = "Sparks", color = "#FF5252", ring = "#B71C1C" } },
	{ id = "124", name = "Giyuo", group = G, rarity = "Mythic", anim = "Fadeaway", body = "Normal",
		v = { j = "#263238", t = "#B71C1C", n = 24, s = "#263238", sh = "#FAFAFA", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Cool", a = { "ShoulderJacket" }, ac = "#B71C1C" },
		fx = { type = "Bubbles", color = "#4FC3F7", ring = "#01579B" } },
	-- Jujutsu Kaisen: mùa 1
	{ id = "125", name = "Nobra", group = G, rarity = "Common", anim = "SetShot", body = "Slim",
		v = { j = "#1A237E", t = "#FFD600", n = 25, s = "#1A237E", sh = "#4E342E", k = "#FAD7B9", h = "Flat", hc = "#E65100", f = "Smug" } },
	{ id = "126", name = "Megumo", group = G, rarity = "Uncommon", anim = "Crossover", body = "Slim",
		v = { j = "#1A237E", t = "#FFD600", n = 26, s = "#1A237E", sh = "#212121", k = "#FAD7B9", h = "Spiky", hc = "#141414", f = "Cool" } },
	{ id = "127", name = "Yuje", group = G, rarity = "Rare", anim = "PowerShot", body = "Normal",
		v = { j = "#1A237E", t = "#D32F2F", n = 27, s = "#1A237E", sh = "#FAFAFA", k = "#FAD7B9", h = "Spiky", hc = "#F48FB1", f = "Determined" } },
	{ id = "128", name = "Todu", group = G, rarity = "Epic", anim = "PowerShot", body = "Bulky",
		v = { j = "#FAFAFA", t = "#212121", n = 28, s = "#212121", sh = "#212121", k = "#C68C64", h = "Bun", hc = "#141414", f = "Grin" },
		fx = { type = "HandStreaks", color = "#FFFFFF", ring = "#9E9E9E" } },
	{ id = "129", name = "Sukuno", group = G, rarity = "Legendary", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#1A237E", t = "#D32F2F", n = 29, s = "#1A237E", sh = "#FAFAFA", k = "#FAD7B9", h = "Spiky", hc = "#F48FB1", f = "Fierce", eye = "#D50000" },
		fx = { type = "Embers", color = "#FF1744", ring = "#B71C1C" } },
	{ id = "130", name = "Gojou", group = G, rarity = "Mythic", anim = "SupernaturalCombo", body = "Slim",
		v = { j = "#1A237E", t = "#FFD600", n = 30, s = "#1A237E", sh = "#212121", k = "#FAD7B9", h = "Spiky", hc = "#FAFAFA", f = "Smug", a = { "Shades" } },
		fx = { type = "Orbit", color = "#82B1FF", ring = "#7C4DFF" } },
	-- Bleach: Soul Society
	{ id = "131", name = "Rukya", group = G, rarity = "Common", anim = "SetShot", body = "Short",
		v = { j = "#212121", t = "#FAFAFA", n = 31, s = "#212121", sh = "#FAFAFA", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Determined" } },
	{ id = "132", name = "Renjo", group = G, rarity = "Uncommon", anim = "Crossover", body = "Normal",
		v = { j = "#212121", t = "#FAFAFA", n = 32, s = "#212121", sh = "#FAFAFA", k = "#FAD7B9", h = "Mohawk", hc = "#D32F2F", f = "Fierce", a = { "Headband" }, ac = "#FAFAFA" } },
	{ id = "133", name = "Ichigu", group = G, rarity = "Rare", anim = "PowerShot", body = "Normal",
		v = { j = "#212121", t = "#FAFAFA", n = 33, s = "#212121", sh = "#FAFAFA", k = "#FAD7B9", h = "Spiky", hc = "#FF8F00", f = "Determined" } },
	{ id = "134", name = "Byakuo", group = G, rarity = "Epic", anim = "Fadeaway", body = "Slim",
		v = { j = "#212121", t = "#FAFAFA", n = 34, s = "#212121", sh = "#FAFAFA", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Cool", a = { "Scarf" }, ac = "#F5F5F5" },
		fx = { type = "Petals", color = "#F8BBD0", ring = "#EC407A" } },
	{ id = "135", name = "Kenpachy", group = G, rarity = "Legendary", anim = "PowerShot", body = "Bulky",
		v = { j = "#212121", t = "#FAFAFA", n = 35, s = "#212121", sh = "#FAFAFA", k = "#FAD7B9", h = "Spiky", hc = "#141414", f = "Fierce", a = { "ShoulderJacket" }, ac = "#FAFAFA" },
		fx = { type = "Sparks", color = "#FFD54F", ring = "#FFAB00" } },
	{ id = "136", name = "Aizo", group = G, rarity = "Mythic", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#FAFAFA", t = "#4A148C", n = 36, s = "#FAFAFA", sh = "#FAFAFA", k = "#FAD7B9", h = "SideSwept", hc = "#5D4037", f = "Smug", a = { "Glasses" } },
		fx = { type = "Ki", color = "#E1BEE7", ring = "#7C4DFF", preset = "Violet" } },
	-- My Hero Academia: mùa 1–2 (đến Đại hội thể thao)
	{ id = "137", name = "Urarako", group = G, rarity = "Common", anim = "GrannyShot", body = "Short",
		v = { j = "#F8BBD0", t = "#212121", n = 37, s = "#212121", sh = "#F48FB1", k = "#FAD7B9", h = "Flat", hc = "#6D4C41", f = "Smile" } },
	{ id = "138", name = "Kirishma", group = G, rarity = "Uncommon", anim = "PowerShot", body = "Normal",
		v = { j = "#212121", t = "#D32F2F", n = 38, s = "#424242", sh = "#D32F2F", k = "#FAD7B9", h = "Spiky", hc = "#D32F2F", f = "Grin" } },
	{ id = "139", name = "Dekko", group = G, rarity = "Rare", anim = "Crossover", body = "Normal",
		v = { j = "#2E7D32", t = "#FAFAFA", n = 39, s = "#2E7D32", sh = "#D32F2F", k = "#FAD7B9", h = "Afro", hc = "#1B5E20", f = "Determined" } },
	{ id = "140", name = "Todoroku", group = G, rarity = "Epic", anim = "Fadeaway", body = "Normal",
		v = { j = "#1A237E", t = "#FAFAFA", n = 40, s = "#1A237E", sh = "#212121", k = "#FAD7B9", h = "SideSwept", hc = "#FAFAFA", f = "Cool" },
		fx = { type = "Mist", color = "#B3E5FC", ring = "#FF5722" } },
	{ id = "141", name = "Bakugon", group = G, rarity = "Legendary", anim = "PowerShot", body = "Normal",
		v = { j = "#212121", t = "#FF6F00", n = 41, s = "#212121", sh = "#FF6F00", k = "#FAD7B9", h = "Spiky", hc = "#FFE082", f = "Fierce", a = { "Gloves" }, ac = "#FF6F00" },
		fx = { type = "Embers", color = "#FF9100", ring = "#FF3D00" } },
	{ id = "142", name = "All Mighty", group = G, rarity = "Mythic", anim = "PowerShot", body = "Bulky",
		v = { j = "#1565C0", t = "#D32F2F", n = 42, s = "#D32F2F", sh = "#FFD600", k = "#FAD7B9", h = "Spiky", hc = "#FFD600", f = "Grin" },
		fx = { type = "Sparkle", color = "#FFF59D", ring = "#FFD600" } },
	-- One Punch Man: mùa 1
	{ id = "143", name = "Mumen Biker", group = G, rarity = "Common", anim = "GrannyShot", body = "Normal",
		v = { j = "#4CAF50", t = "#FAFAFA", n = 43, s = "#4CAF50", sh = "#212121", k = "#FAD7B9", f = "Smile", a = { "HardHat" }, ac = "#FAFAFA" } },
	{ id = "144", name = "Jenos", group = G, rarity = "Uncommon", anim = "QuickRelease", body = "Normal",
		v = { j = "#212121", t = "#FF6F00", n = 44, s = "#212121", sh = "#212121", k = "#FAD7B9", h = "Spiky", hc = "#FFD600", f = "Cool", a = { "RobotArm" }, ac = "#212121", eye = "#FFAB00" } },
	{ id = "145", name = "Sonik", group = G, rarity = "Rare", anim = "QuickRelease", body = "Slim",
		v = { j = "#311B92", t = "#212121", n = 45, s = "#311B92", sh = "#212121", k = "#FAD7B9", h = "SideSwept", hc = "#141414", f = "Smug", a = { "Scarf" }, ac = "#B71C1C" } },
	{ id = "146", name = "Tatsumako", group = G, rarity = "Epic", anim = "SupernaturalCombo", body = "Short",
		v = { j = "#212121", t = "#2E7D32", n = 46, s = "#212121", sh = "#212121", k = "#FAD7B9", h = "Afro", hc = "#43A047", f = "Smug", eye = "#69F0AE" },
		fx = { type = "Orbit", color = "#69F0AE", ring = "#00C853" } },
	{ id = "147", name = "Boroz", group = G, rarity = "Legendary", anim = "SupernaturalCombo", body = "Bulky",
		v = { j = "#FFD600", t = "#212121", n = 47, s = "#212121", sh = "#FFD600", k = "#5C8BD6", h = "Mohawk", hc = "#1A237E", f = "Fierce", eye = "#FFD600", outfit = "Armor" },
		fx = { type = "Sparks", color = "#FF5252", ring = "#2979FF" } },
	{ id = "148", name = "Saitamo", group = G, rarity = "Mythic", anim = "PowerShot", body = "Normal",
		v = { j = "#FFD600", t = "#D32F2F", n = 48, s = "#FFD600", sh = "#D32F2F", k = "#FAD7B9", f = "Sleepy", a = { "Gloves" }, ac = "#D32F2F" },
		fx = { type = "Sparkle", color = "#FFFFFF", ring = "#FFD600" } },
	-- Kuroko no Basket: mùa 1
	{ id = "149", name = "Hyugo", group = G, rarity = "Common", anim = "JumpShot", body = "Normal",
		v = { j = "#FAFAFA", t = "#212121", n = 49, s = "#FAFAFA", sh = "#212121", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Determined", a = { "Glasses" } } },
	{ id = "150", name = "Kiseo", group = G, rarity = "Uncommon", anim = "Crossover", body = "Normal",
		v = { j = "#1565C0", t = "#FAFAFA", n = 50, s = "#1565C0", sh = "#FAFAFA", k = "#FAD7B9", h = "SideSwept", hc = "#FFD600", f = "Grin" } },
	{ id = "151", name = "Kagama", group = G, rarity = "Rare", anim = "PowerShot", body = "Normal",
		v = { j = "#FAFAFA", t = "#D32F2F", n = 51, s = "#FAFAFA", sh = "#D32F2F", k = "#FAD7B9", h = "Spiky", hc = "#D32F2F", hair2 = "#141414", f = "Fierce" } },
	{ id = "152", name = "Kuroka", group = G, rarity = "Epic", anim = "QuickRelease", body = "Slim",
		v = { j = "#FAFAFA", t = "#212121", n = 52, s = "#FAFAFA", sh = "#212121", k = "#FAD7B9", h = "Flat", hc = "#81D4FA", f = "Sleepy" },
		fx = { type = "Afterimage", color = "#B3E5FC", ring = "#4FC3F7" } },
	{ id = "153", name = "Midorimo", group = G, rarity = "Legendary", anim = "SetShot", body = "Normal",
		v = { j = "#FF6F00", t = "#212121", n = 53, s = "#FF6F00", sh = "#212121", k = "#FAD7B9", h = "SideSwept", hc = "#2E7D32", f = "Cool", a = { "Glasses" } },
		fx = { type = "Target", color = "#69F0AE", ring = "#2E7D32" } },
	{ id = "154", name = "Aomino", group = G, rarity = "Mythic", anim = "StepBack", body = "Normal",
		v = { j = "#212121", t = "#9E9E9E", n = 54, s = "#212121", sh = "#1A237E", k = "#8D5524", h = "Buzz", hc = "#1A237E", f = "Smug" },
		fx = { type = "Sparks", color = "#448AFF", ring = "#1A237E" } },
	-- Solo Leveling: mùa 1
	{ id = "155", name = "Jinwu", group = G, rarity = "Common", anim = "GrannyShot", body = "Normal",
		v = { j = "#607D8B", t = "#212121", n = 55, s = "#37474F", sh = "#212121", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Sleepy" } },
	{ id = "156", name = "Jinho", group = G, rarity = "Uncommon", anim = "SetShot", body = "Normal",
		v = { j = "#FAFAFA", t = "#FFD600", n = 56, s = "#FAFAFA", sh = "#6D4C41", k = "#FAD7B9", h = "Flat", hc = "#A1887F", f = "Smile" } },
	{ id = "157", name = "Haein", group = G, rarity = "Rare", anim = "Fadeaway", body = "Slim",
		v = { j = "#CFD8DC", t = "#FFD600", n = 57, s = "#CFD8DC", sh = "#9E9E9E", k = "#FAD7B9", h = "SideSwept", hc = "#FFF59D", f = "Determined" } },
	{ id = "158", name = "Igrys", group = G, rarity = "Epic", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#212121", t = "#D32F2F", n = 58, s = "#212121", sh = "#212121", k = "#424242", h = "Mohawk", hc = "#D32F2F", f = "Fierce", eye = "#D50000", outfit = "Armor" },
		fx = { type = "Smoke", color = "#7C4DFF", ring = "#311B92" } },
	{ id = "159", name = "Jinwu Shadow", group = G, rarity = "Legendary", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#212121", t = "#7C4DFF", n = 59, s = "#212121", sh = "#212121", k = "#FAD7B9", h = "Flat", hc = "#141414", f = "Cool", eye = "#448AFF" },
		fx = { type = "Smoke", color = "#7C4DFF", ring = "#4527A0" } },
	{ id = "160", name = "Smiling Statue", group = G, rarity = "Mythic", anim = "SupernaturalCombo", body = "Bulky",
		v = { j = "#9E9E9E", t = "#757575", n = 60, s = "#9E9E9E", sh = "#757575", k = "#BDBDBD", f = "Grin", eye = "#D50000" },
		fx = { type = "FloatingRocks", color = "#FF5252", ring = "#9E9E9E" } },

	-- ===== Goofy Ballers (10) =====
	{ id = "077", name = "Mr. Box", group = F, rarity = "Common", anim = "Wobble", body = "Normal", head = "Box",
		v = { j = "#FAFAFA", t = "#C49A64", n = 77, s = "#795548", sh = "#212121", k = "#E0AC69", f = "Smile" } },
	{ id = "078", name = "Traffic Cone", group = F, rarity = "Common", anim = "Spin", body = "Normal", head = "Cone",
		v = { j = "#FF6D00", t = "#FAFAFA", n = 78, s = "#212121", sh = "#FF6D00", k = "#F1C27D", f = "Grin" } },
	{ id = "079", name = "Toasty", group = F, rarity = "Common", anim = "SetShot", body = "Normal", head = "Toast",
		v = { j = "#FFE082", t = "#8D6E63", n = 79, s = "#8D6E63", sh = "#FAFAFA", k = "#F1C27D", f = "Smile" } },
	{ id = "080", name = "Sock Man", group = F, rarity = "Common", anim = "Wobble", body = "Slim", head = "Sock",
		v = { j = "#FAFAFA", t = "#E53935", n = 80, s = "#FAFAFA", sh = "#E53935", k = "#FAFAFA", f = "Grin", outfit = "SockCostume" } },
	{ id = "081", name = "Walking Trash Can", group = F, rarity = "Uncommon", anim = "GrannyShot", body = "Bulky", head = "TrashCan",
		v = { j = "#78909C", t = "#455A64", n = 81, s = "#455A64", sh = "#212121", k = "#78909C", f = "Grin", outfit = "TrashCanBody" } },
	{ id = "082", name = "Chicken Nugget", group = F, rarity = "Uncommon", anim = "JumpShot", body = "Short", head = "Nugget",
		v = { j = "#FFFFFF", t = "#FFB300", n = 82, s = "#FFB300", sh = "#FFFFFF", k = "#F1C27D", f = "Grin" } },
	{ id = "083", name = "Mr. Basketball", group = F, rarity = "Uncommon", anim = "StepBack", body = "Normal", head = "Basketball",
		v = { j = "#212121", t = "#FF6D00", n = 83, s = "#212121", sh = "#FF6D00", k = "#E0AC69", f = "Smug" } },
	{ id = "084", name = "Toilet Tony", group = F, rarity = "Rare", anim = "Spin", body = "Normal", head = "Toilet",
		v = { j = "#FAFAFA", t = "#90CAF9", n = 84, s = "#90CAF9", sh = "#FAFAFA", k = "#F1C27D", f = "Grin", outfit = "ToiletCostume" } },
	{ id = "085", name = "Banana Baller", group = F, rarity = "Epic", anim = "Spin", body = "Slim", head = "Banana",
		v = { j = "#FFEB3B", t = "#795548", n = 85, s = "#FFEB3B", sh = "#795548", k = "#FFEB3B", f = "Grin", outfit = "BananaCostume" },
		fx = { type = "Sparkle", color = "#FFF59D", ring = "#FFEB3B" } },
	{ id = "086", name = "Alien Tourist", group = F, rarity = "Legendary", anim = "SupernaturalCombo", body = "Slim", head = "Alien",
		v = { j = "#00BCD4", t = "#FFEB3B", n = 86, s = "#FFF59D", sh = "#8D6E63", k = "#76FF03", f = "Smile", a = { "Shades" }, outfit = "Hawaiian", eye = "#212121" },
		fx = { type = "Orbit", color = "#B2FF59", ring = "#76FF03" } },

	-- ===== Fantasy & Sci-fi (8) =====
	{ id = "087", name = "Scrap Bot", group = X, rarity = "Common", anim = "Wobble", body = "Bulky", head = "Robot",
		v = { j = "#8D6E63", t = "#FF7043", n = 87, s = "#6D4C41", sh = "#424242", k = "#9E9E9E", f = "Robot" } },
	{ id = "088", name = "Skeleton Steve", group = X, rarity = "Uncommon", anim = "Wobble", body = "Slim", head = "Skull",
		v = { j = "#212121", t = "#FAFAFA", n = 88, s = "#212121", sh = "#FAFAFA", k = "#F5F5F5", f = "Skull" } },
	{ id = "089", name = "Bucket Knight", group = X, rarity = "Rare", anim = "PowerShot", body = "Bulky", head = "KnightHelmet",
		v = { j = "#B0BEC5", t = "#1565C0", n = 89, s = "#78909C", sh = "#78909C", k = "#B0BEC5", f = "Visor", outfit = "Armor" } },
	{ id = "090", name = "Shadow Ninja", group = X, rarity = "Epic", anim = "Crossover", body = "Slim", head = "NinjaMask",
		v = { j = "#212121", t = "#D50000", n = 90, s = "#212121", sh = "#212121", k = "#E0AC69", f = "Determined", a = { "Scarf" }, ac = "#D50000" },
		fx = { type = "Smoke", color = "#616161", ring = "#D50000" } },
	{ id = "091", name = "Astro Hooper", group = X, rarity = "Epic", anim = "JumpShot", body = "Bulky", head = "SpaceHelmet",
		v = { j = "#FAFAFA", t = "#FF6D00", n = 91, s = "#FAFAFA", sh = "#BDBDBD", k = "#F1C27D", f = "Smile", visor = "#40C4FF", outfit = "Spacesuit" },
		fx = { type = "Orbit", color = "#80D8FF", ring = "#40C4FF" } },
	{ id = "092", name = "Cyber Dunker", group = X, rarity = "Legendary", anim = "PowerShot", body = "Normal", head = "Human",
		v = { j = "#263238", t = "#00E5FF", n = 92, s = "#263238", sh = "#00E5FF", k = "#C68C64", h = "Flat", hc = "#00E5FF", f = "Cool", a = { "RobotArm" }, ac = "#00B8D4", eye = "#00E5FF", outfit = "TechArmor" },
		fx = { type = "Sparks", color = "#18FFFF", ring = "#00E5FF" } },
	{ id = "093", name = "Ronin", group = X, rarity = "Mythic", anim = "SupernaturalCombo", body = "Normal", head = "SamuraiMask",
		v = { j = "#B71C1C", t = "#212121", n = 93, s = "#212121", sh = "#212121", k = "#E0AC69", f = "Fierce", outfit = "SamuraiArmor", eye = "#FF5252" },
		fx = { type = "Petals", color = "#FF8A80", ring = "#D50000" } },
	{ id = "094", name = "Chrono Machine", group = X, rarity = "Secret", anim = "SupernaturalCombo", body = "Bulky", head = "Clock",
		v = { j = "#5D4037", t = "#FFD54F", n = 94, s = "#3E2723", sh = "#FFD54F", k = "#BCAAA4", f = "Clock" },
		fx = { type = "Gears", color = "#FFD54F", ring = "#FFC107" } },

	-- ===== Supernatural Ballers (6) =====
	{ id = "095", name = "Frost Spirit", group = N, rarity = "Epic", anim = "SupernaturalCombo", body = "Slim",
		v = { j = "#E1F5FE", t = "#4FC3F7", n = 95, s = "#B3E5FC", sh = "#4FC3F7", k = "#B3E5FC", h = "Crystal", hc = "#E1F5FE", f = "Cool", eye = "#E1F5FE" },
		fx = { type = "Mist", color = "#E1F5FE", ring = "#4FC3F7" } },
	{ id = "096", name = "Storm Bringer", group = N, rarity = "Legendary", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#37474F", t = "#B0BEC5", n = 96, s = "#263238", sh = "#B0BEC5", k = "#90A4AE", h = "Spiky", hc = "#FAFAFA", f = "Fierce", eye = "#B3E5FC" },
		fx = { type = "Sparks", color = "#B3E5FC", ring = "#78909C" } },
	{ id = "097", name = "Inferno", group = N, rarity = "Mythic", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#781E19", t = "#FF8C1E", n = 66, s = "#3C1414", sh = "#FF8C1E", k = "#96969B", h = "Mohawk", hc = "#FF7814", f = "Fierce", a = { "Chain" }, ac = "#FF8C1E", eye = "#FFAA28" },
		fx = { type = "Embers", color = "#FF781E", ring = "#FF5A14" } },
	{ id = "098", name = "Gravity King", group = N, rarity = "Mythic", anim = "SupernaturalCombo", body = "Bulky",
		v = { j = "#311B92", t = "#212121", n = 98, s = "#212121", sh = "#7C4DFF", k = "#5E35B1", h = "Buzz", hc = "#141414", f = "Smug", a = { "Crown" }, eye = "#B388FF", outfit = "Armor" },
		fx = { type = "FloatingRocks", color = "#7C4DFF", ring = "#651FFF" } },
	{ id = "099", name = "Void Walker", group = N, rarity = "Secret", anim = "SupernaturalCombo", body = "Slim",
		v = { j = "#140F1E", t = "#9650FF", n = 0, s = "#140F1E", sh = "#9650FF", k = "#463264", h = "Spiky", hc = "#0A0A0F", f = "Cool", a = { "Hood" }, ac = "#231937", eye = "#C88CFF" },
		fx = { type = "Orbit", color = "#AA64FF", ring = "#783CDC" },
		look = { cast = "void" }, -- P4/P5 benchmark: dựng trong Blender
	},
	{ id = "100", name = "Solarius", group = N, rarity = "Divine", anim = "SupernaturalCombo", body = "Normal",
		v = { j = "#FAF6EB", t = "#E6B43C", n = 99, s = "#FAF6EB", sh = "#E6B43C", k = "#F5E6C8", h = "Braids", hc = "#FFFFFA", f = "Cool", a = { "Crown" }, wb = "#E6B43C", eye = "#FFD75A" },
		fx = { type = "Halo", color = "#FFE18C", ring = "#FFD764" },
		look = { cast = "solarius" }, -- P4/P5 benchmark: dựng trong Blender
	},
}

local Catalog = {
	Groups = GROUPS,
	AnimFamilies = ANIM_FAMILIES,
	BodyPresets = BODY_PRESETS,
	MaxId = MAX_ID,
	Retired = RETIRED,
	List = List,
	ById = {},
	ByRarity = {},
}

-- NPC đã dựng tự động trong Blender (BallerAssets.CastKeyById) mà chưa khai báo look thì trỏ tới bản dựng đó,
-- chỉ khi asset dùng được (đã upload có id, hoặc đang chạy trong Studio); không thì giữ nhân vật dựng bằng Part như cũ
local BallerAssets = require(script.Parent.BallerAssets)

for _, b in ipairs(List) do
	local ck = BallerAssets.CastKeyById[b.id]
	if not b.look and ck and BallerAssets.Resolve("cast_" .. ck .. "_Head") then
		b.look = { cast = ck }
		for k, v in pairs(BallerAssets.CastLook[ck] or {}) do
			b.look[k] = v
		end
	end
	Catalog.ById[b.id] = b
	b.head = b.head or "Human"
	Catalog.ByRarity[b.rarity] = Catalog.ByRarity[b.rarity] or {}
	table.insert(Catalog.ByRarity[b.rarity], b)
end

function Catalog.Color(hex)
	return Color3.fromHex(hex)
end

return Catalog
