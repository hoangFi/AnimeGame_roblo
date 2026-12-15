--[[
	8 quả bóng (GDD mục 9). Màu / chất liệu / hiệu ứng theo góp ý art direction (GPT review, docs/ui).
	Một khối cầu dùng chung cho mọi bóng; chỉ đổi màu, chất liệu, đường may, hạt và vệt bay.

	Base / Accent / Seam: màu thân, màu phụ (ánh sáng, vệt bay), màu đường may
	Idle:   hạt quanh bóng khi đứng yên trong tay / trên giá (nil = không có)
	Trail:  { màu đầu, màu cuối } vệt bay theo bóng
	Impact: màu hạt bung ra ở rổ khi vào (nil = không có)
	Luck:   hệ số may mắn (thử nghiệm) — dùng sau khi có shop
	Price:  giá (thử nghiệm)
]]

local rgb = Color3.fromRGB
local M = Enum.Material

local Basketballs = {
	{
		Id = "Classic", Name = "Classic", Tier = "Common", Price = 0, Luck = 1,
		Base = rgb(219, 132, 44), Accent = rgb(255, 183, 95), Seam = rgb(48, 36, 30), Material = M.SmoothPlastic,
		Trail = { rgb(255, 183, 95), rgb(219, 132, 44) },
		Vibe = "The original. Street basketball starts here.",
	},
	{
		Id = "Street", Name = "Street", Tier = "Common", Price = 500, Luck = 1.1,
		Base = rgb(52, 61, 72), Accent = rgb(112, 125, 139), Seam = rgb(216, 217, 213), Material = M.SmoothPlastic,
		Trail = { rgb(230, 230, 230), rgb(112, 125, 139) }, Impact = rgb(200, 200, 200),
		Vibe = "Built for the roughest courts.",
	},
	{
		Id = "Ice", Name = "Ice", Tier = "Rare", Price = 2500, Luck = 1.25,
		Base = rgb(101, 203, 234), Accent = rgb(215, 248, 255), Seam = rgb(238, 253, 254), Material = M.SmoothPlastic,
		Idle = rgb(230, 250, 255), Trail = { rgb(170, 235, 255), rgb(255, 255, 255) }, Impact = rgb(215, 248, 255),
		Vibe = "Cold hands, clean shots.",
	},
	{
		Id = "Flame", Name = "Flame", Tier = "Epic", Price = 10000, Luck = 1.4,
		Base = rgb(232, 94, 35), Accent = rgb(255, 196, 62), Seam = rgb(78, 33, 30), Material = M.SmoothPlastic,
		Idle = rgb(255, 150, 40), Trail = { rgb(255, 196, 62), rgb(220, 50, 30) }, Impact = rgb(255, 140, 40),
		Vibe = "Too hot to guard.",
	},
	{
		Id = "Golden", Name = "Golden", Tier = "Legendary", Price = 50000, Luck = 1.6,
		Base = rgb(216, 163, 46), Accent = rgb(255, 244, 175), Seam = rgb(255, 240, 161), Material = M.Metal,
		Idle = rgb(255, 230, 120), Trail = { rgb(255, 244, 175), rgb(216, 163, 46) }, Impact = rgb(255, 220, 90),
		Vibe = "Every shot feels like payday.",
	},
	{
		Id = "Toxic", Name = "Toxic", Tier = "Epic", Price = 150000, Luck = 1.8,
		Base = rgb(49, 71, 56), Accent = rgb(183, 255, 67), Seam = rgb(183, 255, 67), Material = M.SmoothPlastic,
		Idle = rgb(183, 255, 67), Trail = { rgb(183, 255, 67), rgb(80, 160, 40) }, Impact = rgb(183, 255, 67),
		Vibe = "Unstable energy on the court.",
	},
	{
		Id = "Galaxy", Name = "Galaxy", Tier = "Mythic", Price = 500000, Luck = 2.1,
		Base = rgb(67, 52, 128), Accent = rgb(146, 119, 227), Seam = rgb(135, 201, 255), Material = M.SmoothPlastic,
		Idle = rgb(200, 220, 255), Trail = { rgb(146, 119, 227), rgb(80, 150, 255) }, Impact = rgb(200, 220, 255),
		Vibe = "A shot from another universe.",
	},
	{
		Id = "Divine", Name = "Divine", Tier = "Divine", Price = 2000000, Luck = 2.5,
		Base = rgb(240, 234, 217), Accent = rgb(255, 255, 255), Seam = rgb(230, 180, 60), Material = M.SmoothPlastic,
		Idle = rgb(255, 245, 200), Trail = { rgb(255, 255, 255), rgb(255, 225, 140) }, Impact = rgb(255, 225, 140),
		Halo = true,
		Vibe = "Blessed with the perfect release.",
	},
}

local byId = {}
for i, b in ipairs(Basketballs) do
	b.Order = i
	byId[b.Id] = b
end

return {
	List = Basketballs,
	ById = byId,
	Default = "Classic",
}
