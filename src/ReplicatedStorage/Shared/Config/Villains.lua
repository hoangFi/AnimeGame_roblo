--[[
	Lane phản diện (docs/specs/Villain_Lanes_Spec.md, owner chốt 2026-12-11). Số liệu NHÁP, chưa cân bằng.

	Lane N = slot N của plot = bộ anime N. NPC ở slot đánh phản diện của lane đó; phản diện không đánh lại.
	Mỗi lane có 5 cấp phản diện (lính -> boss); hạ đủ Kills[tier] con thì lên cấp tiếp.
	Hạ đủ boss cấp 5 = lane "qua" (75 lần hạ); sau đó lane ở lại boss để farm.

	Máu = BaseHP × AnimeMult^(lane-1) × TierMult[tier]   (đơn vị = tiền: mỗi đòn NPC gây sát thương = tiền của đòn đó)
	Tiền thưởng khi hạ = máu × KillCashRate (cộng thêm vào tiền mỗi đòn như cũ).

	model: tên Model trong ServerStorage/VillainModels (import 3D, BỎ tick Upload). Không có model -> dùng hình nộm (TrainingDummy).
	height: chiều cao muốn có (stud, nhân Scale của NPC). Boss to hơn.
	Lane chưa có trong Lanes -> giữ hình nộm cũ (chưa có phản diện).
]]

local Villains = {}

Villains.Kills = { 25, 20, 15, 10, 5 } -- phải hạ bao nhiêu con ở mỗi cấp để lên cấp tiếp
Villains.TierMult = { 1, 2.5, 6, 15, 40 }
Villains.BaseHP = 15 -- lane 01 cấp 1: Street Rookie (Common) hạ trong ~4-6 đòn
Villains.AnimeMult = 6 -- lane sau máu gấp bao nhiêu lần lane trước
Villains.KillCashRate = 0.5
Villains.RespawnTime = 1.8 -- giây từ lúc hạ tới khi con mới xuất hiện (NPC chờ)
Villains.TierNames = { "Lv 1", "Lv 2", "Lv 3", "Lv 4", "BOSS" }

Villains.Lanes = {
	[1] = {
		anime = "Dragon Ball",
		villains = {
			{ key = "Saibo", name = "Saibo", model = "Saibo", height = 5.0 },
			{ key = "AlienSoldier", name = "Alien Soldier", model = "Alien Soldier", height = 5.2 },
			{ key = "Ginyo", name = "Ginyo", model = "Ginyo", height = 5.6 },
			{ key = "Sello", name = "Sello", model = "Sello", height = 6.2 },
			{ key = "MajinBo", name = "Majin Bo", model = "Majin Bo", height = 6.4, boss = true },
		},
	},
}

function Villains.Lane(lane)
	return Villains.Lanes[lane]
end

function Villains.MaxHP(lane, tier)
	return math.floor(Villains.BaseHP * Villains.AnimeMult ^ (lane - 1) * (Villains.TierMult[tier] or 1) + 0.5)
end

function Villains.TotalKills()
	local n = 0
	for _, k in ipairs(Villains.Kills) do
		n = n + k
	end
	return n
end

-- Kiểm tra cấu hình (gọi lúc khởi động server)
function Villains.Validate()
	local errors = {}
	if #Villains.Kills ~= 5 or #Villains.TierMult ~= 5 then
		table.insert(errors, "Villains: Kills/TierMult phai co 5 cap")
	end
	for lane, cfg in pairs(Villains.Lanes) do
		if #cfg.villains ~= 5 then
			table.insert(errors, ("Villains lane %d: can 5 phan dien, co %d"):format(lane, #cfg.villains))
		end
	end
	return #errors == 0, errors
end

return Villains
