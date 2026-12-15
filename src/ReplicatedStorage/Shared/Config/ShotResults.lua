--[[
	5 kết quả ném (GDD mục 4 + 6). Index 1..5 dùng chung cho server và client.
	MoneyMultiplier: hệ số tiền khi NPC ném (thử nghiệm).
	ArcHeight: độ cao đỉnh đường cong so với điểm cao hơn trong 2 đầu (stud).
]]

local ShotResults = {
	{ Name = "Miss", Label = "MISS", Made = false, MoneyMultiplier = 0, ArcHeight = 5.5, Color = Color3.fromRGB(255, 70, 70) },
	{ Name = "Bad", Label = "BAD", Made = true, MoneyMultiplier = 0.5, ArcHeight = 6, Color = Color3.fromRGB(255, 150, 60) },
	{ Name = "Good", Label = "GOOD", Made = true, MoneyMultiplier = 1, ArcHeight = 7, Color = Color3.fromRGB(110, 230, 110) },
	{ Name = "Great", Label = "GREAT!", Made = true, MoneyMultiplier = 1.5, ArcHeight = 8, Color = Color3.fromRGB(80, 180, 255) },
	{ Name = "Perfect", Label = "PERFECT!", Made = true, MoneyMultiplier = 2.5, ArcHeight = 9.5, Color = Color3.fromRGB(255, 215, 60) },
}

return ShotResults
