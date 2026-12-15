--[[
	Combat (PROTOTYPE 2026-12-08): NPC đánh hình nộm (training dummy) thay cho ném bóng.
	Chỉ thay "lớp hành động": server vẫn roll 5 kết quả (ShotResults), tiền, Shots/Makes và tuyển Baller y như cũ;
	cú "vào rổ" = cú đánh trúng, tuyển được Baller = hình nộm rơi ra vật phẩm.

	Hình nộm đứng đúng chỗ rổ cũ (dưới vành). NPC vẫn đứng ở slot, mỗi lượt tuỳ kiểu:
	  Ranged  đứng tại chỗ bắn (quả cầu khí bay tới)            — nhân vật dùng khí (Catalog fx.type = "Ki")
	  Dash    lướt tới (0.25s) · đánh combo                       — Epic trở lên
	  Run     chạy tới · đấm                                      — còn lại
	Đánh xong NPC về ngay chỗ cũ (dịch chuyển, không diễn đoạn đi về — owner chốt 2026-12-08).
	Thời gian đi tới tính theo khoảng cách -> mỗi lượt dài hơn (nhịp farm chậm lại), server chờ hết lượt mới đánh tiếp.

	Enabled: chỉ bật trong Studio để thử, game publish vẫn là bóng rổ cho tới khi owner chốt.
]]

local RunService = game:GetService("RunService")

local Combat = {}

Combat.Enabled = RunService:IsStudio()

Combat.RunSpeed = 18 -- stud/s
Combat.DashTime = 0.25 -- s, mỗi chiều
Combat.OrbSpeed = 40 -- stud/s, quả cầu khí
Combat.Standoff = 2.7 -- NPC đứng cách tâm hình nộm bao nhiêu stud khi đánh gần (× Scale)
Combat.Rest = 0.4 -- nghỉ sau khi về chỗ trước lượt sau

-- clip trong BallerAnims; hits = thời điểm trúng tính từ lúc bắt đầu clip; len = độ dài clip
Combat.Attacks = {
	Punch = { clip = "Punch", hits = { 0.36 }, len = 0.95, approach = "Run" },
	Combo = { clip = "Combo", hits = { 0.28, 0.56, 1.0 }, len = 1.65, approach = "Dash" },
	KiBlast = { clip = "KiBlast", launch = 1.12, len = 1.75, approach = "Ranged" },
	-- Goko: Dich chuyen tuc thoi (clip GokoIT, 2 ngon tay len tran) -> bien mat -> hien canh hinh nom -> ban cau khi tam gan
	TeleportKi = { clip = "KiBlast", launch = 1.12, len = 1.75, approach = "Teleport", prep = "GokoIT", prepTime = 1.25,
		gap = 0.16, standoff = 4.2 },
}

local RANK = { Common = 1, Uncommon = 2, Rare = 3, Epic = 4, Legendary = 5, Mythic = 6, Secret = 7, Divine = 8 }

function Combat.AttackFor(record)
	if record and record.look and record.look.shot == "InstantTransmission" then
		return "TeleportKi", Combat.Attacks.TeleportKi
	end
	if record and record.fx and record.fx.type == "Ki" then
		return "KiBlast", Combat.Attacks.KiBlast
	end
	if record and (RANK[record.rarity] or 1) >= RANK.Epic then
		return "Combo", Combat.Attacks.Combo
	end
	return "Punch", Combat.Attacks.Punch
end

-- Kế hoạch 1 lượt (giây tính từ lúc nhận NPCShot). dist = khoảng cách ngang chân NPC -> tâm hình nộm, s = Scale NPC.
--   travel: thời gian đi 1 chiều (0 nếu Ranged) · start: lúc bắt đầu clip đánh · hits: lúc từng đòn trúng
--   back = total: lúc clip đánh xong, NPC về ngay chỗ cũ (server chờ total + Rest)
function Combat.Plan(record, dist, s)
	local name, attack = Combat.AttackFor(record)
	local plan = { name = name, attack = attack, approach = attack.approach, hits = {} }
	if attack.approach == "Ranged" then
		plan.travel, plan.start = 0, 0
		plan.launch = attack.launch
		plan.hits[1] = attack.launch + math.max(0.2, (dist - 1.5) / Combat.OrbSpeed)
		plan.back = math.max(attack.len, plan.hits[1])
		plan.total = plan.back
		return plan
	end
	if attack.approach == "Teleport" then
		plan.travel = attack.gap
		plan.start = attack.prepTime + attack.gap
		plan.launch = plan.start + attack.launch
		plan.hits[1] = plan.launch + math.max(0.12, (attack.standoff * (s or 1) - 1.5) / Combat.OrbSpeed)
		plan.back = math.max(plan.start + attack.len, plan.hits[1])
		plan.total = plan.back
		return plan
	end
	local walk = math.max(0, dist - Combat.Standoff * (s or 1))
	plan.travel = attack.approach == "Dash" and Combat.DashTime or math.max(0.3, walk / Combat.RunSpeed)
	plan.start = plan.travel
	for i, h in ipairs(attack.hits) do
		plan.hits[i] = plan.start + h
	end
	plan.back = plan.start + attack.len
	plan.total = plan.back -- đánh xong về ngay chỗ cũ, không có đoạn đi về (owner chốt 2026-12-08)
	return plan
end

function Combat.LastHit(plan)
	return plan.hits[#plan.hits]
end

return Combat
