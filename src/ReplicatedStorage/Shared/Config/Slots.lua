--[[
	Điều kiện mở khoá slot NPC trong plot (THỬ NGHIỆM, chưa balancing).

	Shots: tổng số cú ném của các NPC trong plot (tính cả trượt) phải đạt mức này.
	Cash:  tiền trả khi mở khoá.
	Slot 1 mở sẵn. Người chơi mới được tặng 1 Baller khởi đầu (equip sẵn ở slot 1).
	Mở slot chỉ cho ra slot TRỐNG — Baller đến từ inventory (tuyển bằng cú ném của người chơi).
]]

return {
	StarterBallerId = "001", -- Street Rookie
	Requirements = {
		{ Shots = 0, Cash = 0 },
		{ Shots = 10, Cash = 40 },
		{ Shots = 30, Cash = 150 },
		{ Shots = 70, Cash = 500 },
		{ Shots = 140, Cash = 1500 },
		{ Shots = 250, Cash = 4000 },
		{ Shots = 400, Cash = 10000 },
		{ Shots = 650, Cash = 25000 },
		{ Shots = 1000, Cash = 60000 },
		{ Shots = 1500, Cash = 150000 },
	},
}
