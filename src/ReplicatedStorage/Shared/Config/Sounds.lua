--[[
	Âm thanh cú ném. Hiện dùng âm thanh MẶC ĐỊNH có sẵn trong Roblox (rbxasset://sounds/...)
	nên không cần upload. Khi có âm thanh thật (Creator Store / tự thu), thay Id bằng "rbxassetid://<số>".

	Pitch: tốc độ phát (cao = giọng cao + ngắn hơn). Length: cắt âm sau n giây (nil = phát hết).
]]

return {
	-- Bóng chạm sàn khi nhồi / đảo bóng
	Bounce = { Id = "rbxasset://sounds/action_jump_land.mp3", Volume = 0.55, Pitch = 1.6, Length = 0.25 },
	-- Tiếng "huss" (hơi thở + gió) mỗi lần đảo bóng qua lại
	Huss = { Id = "rbxasset://sounds/action_falling.ogg", Volume = 0.45, Pitch = 2.6, Length = 0.16 },
	-- Bóng rời tay
	Release = { Id = "rbxasset://sounds/action_jump.mp3", Volume = 0.35, Pitch = 1.4, Length = 0.3 },
	-- Lọt lưới (swish)
	Swish = { Id = "rbxasset://sounds/impact_water.mp3", Volume = 0.35, Pitch = 2.4, Length = 0.35 },
	-- Chạm vành
	Rim = { Id = "rbxasset://sounds/action_footsteps_plastic.mp3", Volume = 0.6, Pitch = 0.7, Length = 0.25 },
	-- PROTOTYPE Combat (đánh hình nộm): tiếng đấm trúng · vung hụt · nổ quả cầu khí
	Punch = { Id = "rbxasset://sounds/action_jump_land.mp3", Volume = 0.8, Pitch = 0.75, Length = 0.3 },
	Whoosh = { Id = "rbxasset://sounds/action_falling.ogg", Volume = 0.5, Pitch = 3.2, Length = 0.18 },
	KiBoom = { Id = "rbxasset://sounds/impact_explosion_03.mp3", Volume = 0.35, Pitch = 1.3, Length = 0.8 },
}
