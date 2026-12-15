--[[
	Người chơi tự ném (GDD mục 4, spec Baller Collection mục 7). Số liệu thử nghiệm.

	Thanh timing chạy lên xuống (sóng tam giác) từ 0 (đáy) đến 1 (đỉnh), hết 1 vòng trong Period giây.
	Kết quả tính theo khoảng cách từ vị trí thanh tới Target:
	  <= Perfect → Perfect, <= Great → Great, <= Good → Good, <= Bad → Bad, còn lại → Miss
	Miss: không vào rổ, không tuyển quân. Bad/Good/Great/Perfect: vào rổ, được 1 lượt roll (luck theo Hoops.ShotLuck).
]]

return {
	Period = 1.6,          -- giây cho 1 vòng lên + xuống
	Target = 0.86,         -- vị trí "Perfect" trên thanh (0 đáy, 1 đỉnh)
	Zones = {              -- nửa bề rộng mỗi vùng quanh Target
		Perfect = 0.035,
		Great = 0.09,
		Good = 0.17,
		Bad = 0.3,
	},
	Cooldown = 0.9,        -- giây khoá sau một lần thả bị từ chối (hết hạn, ra khỏi vòng...)
	-- Nhịp ném (tham khảo Throw Food For Animals: mỗi lượt có cutscene, nên mỗi lần roll có giá trị).
	-- Server khoá ném lại trong Lock[kết quả] + RarityExtraLock[rarity] giây kể từ lúc thả;
	-- client diễn cutscene (camera theo bóng → cảnh tuyển quân) đúng trong khoảng này.
	-- Nâng cấp / gamepass "Quick Scout" sau này giảm các số này (giữ tối thiểu ~3 giây cho cú vào).
	-- Avatar dắt bóng trước khi ném (ShotVisualizer: nhồi bóng, qua háng x2, dip, bật nhảy) rồi bóng mới rời tay
	ComboTime = 1.42,
	-- Vào rổ: combo 1.4s + bóng bay ~1.2s + ~8.6s cảnh tuyển quân (RecruitCutscene) → khoảng 12s
	Lock = { Miss = 4.0, Bad = 12, Good = 12, Great = 12, Perfect = 12 },
	RarityExtraLock = { Rare = 0.5, Epic = 1, Legendary = 2, Mythic = 3, Secret = 3.5, Divine = 4 },
	-- Cảnh tuyển quân hiện "1 in N" = tỉ lệ ra đúng Baller đó; nhãn phía trên chọn theo tỉ lệ ra
	-- RARITY đó ở cú ném vừa rồi (1 in R, R >= min → nhãn), để rổ tầng 1 (100% Common) không cú nào cũng "LUCKY"
	OddsLabels = {
		{ min = 10000, text = "GODLY LUCK!!!" },
		{ min = 1000, text = "LEGENDARY LUCK!!" },
		{ min = 100, text = "INSANE LUCK!" },
		{ min = 20, text = "SUPER LUCKY!" },
		{ min = 4, text = "LUCKY!" },
	},
	MinHold = 0.15,        -- thả sớm hơn mức này sau khi bắt đầu = không hợp lệ
	MaxSession = 120,      -- phiên ném hết hạn sau n giây; client tự xin phiên mới trước đó (RenewAfter)
	RenewAfter = 100,      -- client bỏ phiên cũ và xin phiên mới sau n giây đứng chờ
	SpotRadius = 6,        -- phải đứng trong bán kính này quanh điểm ném
	SpotIndex = 1,         -- dùng ThrowSpots/Spot_1 (khoảng cách / Shooting Power làm sau)
	MaxLagCompensation = 0.6, -- giây tối đa chấp nhận lùi thời điểm thả theo độ trễ mạng
}
