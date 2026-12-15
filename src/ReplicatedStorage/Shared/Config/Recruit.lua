--[[
	NPC tự tuyển quân (chủ game chốt 2026-12-04: bỏ ném bóng thủ công, phương án "chung cả sân").

	Mỗi cú NPC ném VÀO RỔ (Bad trở lên) có Chance để ra 1 Baller mới, nhưng cả sân (plot) phải cách
	lần tuyển trước ít nhất PlotCooldown giây → ít NPC vẫn thấy rõ ~20%, đủ 10 slot cũng không ngập unit.
	Rarity roll theo tầng rổ (Config/Hoops) + luck theo chất lượng cú ném của NPC (Hoops.ShotLuck:
	Great ×1.5, Perfect ×2) → NPC xịn ném đẹp hơn thì tuyển được con hiếm hơn.
	Số liệu thử nghiệm.
]]

return {
	Chance = 0.2,          -- xác suất mỗi cú NPC ném vào rổ ra 1 Baller
	PlotCooldown = 18,     -- giây tối thiểu giữa 2 lần tuyển của cùng một sân
	CutsceneMinRarity = "Legendary", -- từ rarity này trở lên: chiếu cảnh tuyển quân lớn; thấp hơn: thẻ nhỏ góc màn hình
	-- Nhãn "may mắn" theo tỉ lệ ra RARITY đó ở lần roll (1 in R, R >= min)
	OddsLabels = {
		{ min = 10000, text = "GODLY LUCK!!!" },
		{ min = 1000, text = "LEGENDARY LUCK!!" },
		{ min = 100, text = "INSANE LUCK!" },
		{ min = 20, text = "SUPER LUCKY!" },
		{ min = 4, text = "LUCKY!" },
	},
}
