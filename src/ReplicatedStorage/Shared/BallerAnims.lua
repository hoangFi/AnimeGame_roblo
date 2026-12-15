--[[
	BallerAnims — bộ animation R15 cho Baller (P2 của pipeline D).

	Mỗi clip là một chuỗi keyframe "tư thế cấp cao" (cùng tham số với BallerR15.Pose: armR, elbowR, crouch, jump...).
	Builder đổi mỗi tư thế thành Transform của 15 khớp và tạo **KeyframeSequence chuẩn Roblox** (có marker), nên:
	  - trong Studio: đăng ký tạm bằng KeyframeSequenceProvider:RegisterKeyframeSequence (ID tạm, chỉ chạy trong Studio)
	  - để phát hành: tools/DevExportAnimations.lua lưu các KeyframeSequence vào ServerStorage/AnimSaves
	    -> mở bằng Animation Editor, chỉnh tay nếu muốn, Publish -> dán ID vào BallerAnims.PublishedIds
	Khi game chạy thật mà chưa có ID publish, ShotVisualizer tự quay về tư thế procedural cũ.

	Marker trong mỗi clip (để code gameplay đồng bộ bóng):
	  Push "R>L" (bóng rời tay phải, tay trái sẽ bắt) · Catch "L" · Release (bóng rời tay khi ném)
	Thời điểm marker cũng có trong bảng clip (dribbles / gather / release) để không phụ thuộc thứ tự event.
]]

local RunService = game:GetService("RunService")

local BallerAnims = {}

-- Điền ID sau khi publish bằng Animation Editor (vd. Idle = 1234567890). Trống = dùng bản tạo trong Studio.
BallerAnims.PublishedIds = {}

---------------------------------------------------------------------------
-- Tư thế
---------------------------------------------------------------------------
local function merge(a, b)
	local o = {}
	for k, v in pairs(a) do
		o[k] = v
	end
	for k, v in pairs(b or {}) do
		o[k] = v
	end
	return o
end

local SWAP = {
	armL = "armR", armR = "armL", elbowL = "elbowR", elbowR = "elbowL", wristL = "wristR", wristR = "wristL",
	armSpreadL = "armSpreadR", armSpreadR = "armSpreadL", armInL = "armInR", armInR = "armInL",
}
local NEGATE = { lean = true, waist = true, headYaw = true, turn = true, split = true }

local function mirror(p)
	local o = {}
	for k, v in pairs(p) do
		if SWAP[k] then
			o[SWAP[k]] = v
		elseif NEGATE[k] then
			o[k] = -v
		else
			o[k] = v
		end
	end
	return o
end

local P = {}
P.REST = { armL = 0.05, armR = 0.05, elbowL = 0.15, elbowR = 0.15 }
P.READY = { armL = 0.45, armR = 0.45, elbowL = 0.9, elbowR = 0.9, crouch = 0.25, head = 0.05 }
-- nhồi bóng tay phải: tay lên (bắt bóng) / tay xuống (đẩy bóng); tay trái che bóng
P.DR_UP = { crouch = 0.3, armR = 0.75, elbowR = 0.75, wristR = 0.2, armL = 0.55, elbowL = 1.1, armSpreadL = 0.2, lean = 0.05, waist = -0.12, head = 0.08 }
P.DR_DOWN = { crouch = 0.36, armR = 0.4, elbowR = 0.2, wristR = 0.55, armL = 0.55, elbowL = 1.1, armSpreadL = 0.2, lean = 0.07, waist = -0.15, head = 0.1 }
-- đảo bóng trước mặt: hai tay thấp, khép vào giữa
P.CROSS = { crouch = 0.45, armR = 0.35, elbowR = 0.25, armInR = 0.3, armL = 0.35, elbowL = 0.25, armInL = 0.3, head = 0.1 }
-- qua háng: chân trái bước lên, khuỵu sâu, người đổ về trước
P.BETWEEN = { crouch = 0.55, split = 0.35, armR = 0.2, elbowR = 0.15, armL = 0.2, elbowL = 0.15, waistPitch = 0.12, head = 0.15 }
-- gom bóng: tay phải (tay ném) cao hơn, tay trái đỡ bên hông bóng
P.GATHER = { armL = 1.05, armR = 1.55, elbowL = 1.2, elbowR = 1.6, armInR = 0.4, armInL = 0.5, crouch = 0.6, lean = 0.08, head = -0.05, wristR = 0.3 }

local function rise(j, fade)
	return { armL = 1.8, armR = 2.4, elbowL = 1.0, elbowR = 1.0, armInR = 0.25, armInL = 0.35, crouch = 0.05, jump = j * 0.6,
		tuck = j * 0.08, head = -0.15, back = fade and 0.12 or 0, slide = fade and 0.3 or 0 }
end
local function top(j, fade)
	return { armL = 2.1, armR = 2.85, elbowL = 0.8, elbowR = 0.1, armInR = 0.1, armInL = 0.25, jump = j, tuck = j * 0.18, lean = 0.05,
		wristR = -0.7, head = -0.2, back = fade and 0.28 or 0, slide = fade and 0.9 or 0 }
end
local function follow(j, fade)
	return { armL = 1.2, armR = 2.7, elbowL = 0.7, elbowR = 0.35, armSpreadL = 0.15, jump = j, tuck = j * 0.2, crouch = j > 0 and 0 or 0.2,
		wristR = -1.0, head = -0.1, back = fade and 0.18 or 0, slide = fade and 1.1 or 0 }
end
local function land(fade)
	return { armL = 0.9, armR = 2.2, elbowL = 0.6, elbowR = 0.4, crouch = 0.4, wristR = -0.9, slide = fade and 1.2 or 0 }
end

BallerAnims.Poses = P
BallerAnims.Mirror = mirror

---------------------------------------------------------------------------
-- Clip
--   keys = { {time, pose, easing?} }     easing: "inout" (mặc định) | "out" | "in" | "linear"
--   dribbles = { {push, catch, from, to, fwd, huss?} }  from/to: 1 = tay phải, -1 = tay trái; fwd = điểm nảy trước chân (stud)
--   gather = { t0, t1 }   bóng chuyển từ tay đang giữ lên tay phải để ném
--   release = t           bóng rời tay
---------------------------------------------------------------------------
local R, L = 1, -1
local mDR_UP, mDR_DOWN, mBETWEEN = mirror(P.DR_UP), mirror(P.DR_DOWN), mirror(P.BETWEEN)

local CLIPS = {}

CLIPS.Idle = {
	loop = true, priority = Enum.AnimationPriority.Idle,
	keys = {
		{ 0, { armL = 0.06, armR = 0.06, elbowL = 0.18, elbowR = 0.18, armSpreadL = 0.04, armSpreadR = 0.04 } },
		{ 1.5, { crouch = 0.05, armL = 0.1, armR = 0.1, elbowL = 0.25, elbowR = 0.25, armSpreadL = 0.06, armSpreadR = 0.06, head = 0.04, waist = 0.03 } },
		{ 3.0, { armL = 0.06, armR = 0.06, elbowL = 0.18, elbowR = 0.18, armSpreadL = 0.04, armSpreadR = 0.04 } },
	},
}

-- Khỉ đột (Big Monke): đứng chờ kiểu chống nắm tay xuống đất (knuckle-walk). Mesh dựng ở tư thế đứng,
-- dáng này do clip tạo ra: cả thân chúi ~40°, tay đưa ra trước chống đất, gối co, ngẩng đầu nhìn trước.
-- Số mô phỏng trước trong Blender (tools/art/pose_preview.py); dấu góc theo quy ước Pose (waistPitch + = chúi trước).
local GORILLA = { crouch = 0.45, waistPitch = 0.7, armL = 0.91, armR = 0.91, elbowL = 0.1, elbowR = 0.1,
	armSpreadL = 0.14, armSpreadR = 0.14, head = -0.8 }
CLIPS.IdleGorilla = {
	loop = true, priority = Enum.AnimationPriority.Idle,
	keys = {
		{ 0, GORILLA },
		{ 1.6, merge(GORILLA, { crouch = 0.48, waistPitch = 0.74, head = -0.84, armL = 0.94, armR = 0.94 }) },
		{ 3.2, GORILLA },
	},
}

CLIPS.SetShot = {
	keys = {
		{ 0, P.READY }, { 0.15, P.DR_DOWN, "linear" }, { 0.3, P.DR_UP }, { 0.52, P.GATHER },
		{ 0.68, rise(0.35) }, { 0.78, top(0.35), "out" }, { 0.98, follow(0) }, { 1.25, follow(0) }, { 1.6, P.REST },
	},
	dribbles = { { 0.13, 0.3, R, R, 0.7 } },
	gather = { 0.3, 0.52 },
	release = 0.78,
}

CLIPS.JumpShot = {
	keys = {
		{ 0, P.READY }, { 0.15, P.DR_DOWN, "linear" }, { 0.3, P.DR_UP }, { 0.45, P.DR_DOWN, "linear" }, { 0.6, P.DR_UP },
		{ 0.82, P.GATHER }, { 1.0, rise(1.0) }, { 1.12, top(1.0), "out" }, { 1.35, follow(0.35) }, { 1.5, land() },
		{ 1.75, follow(0) }, { 2.1, P.REST },
	},
	dribbles = { { 0.13, 0.3, R, R, 0.7 }, { 0.43, 0.6, R, R, 0.7 } },
	gather = { 0.6, 0.82 },
	release = 1.12,
}

CLIPS.Crossover = {
	keys = {
		{ 0, P.READY }, { 0.15, P.DR_DOWN, "linear" }, { 0.3, P.DR_UP }, { 0.42, P.CROSS }, { 0.58, mDR_UP },
		{ 0.8, P.GATHER }, { 0.98, rise(1.1) }, { 1.1, top(1.1), "out" }, { 1.35, follow(0.4) }, { 1.5, land() },
		{ 1.9, P.REST },
	},
	dribbles = { { 0.13, 0.3, R, R, 0.7 }, { 0.38, 0.58, R, L, 0.9, true } },
	gather = { 0.58, 0.8 },
	release = 1.1,
}

CLIPS.BetweenLegs = {
	keys = {
		{ 0, P.READY }, { 0.15, P.DR_DOWN, "linear" }, { 0.3, P.DR_UP }, { 0.45, P.BETWEEN }, { 0.62, mDR_UP },
		{ 0.78, mBETWEEN }, { 0.95, P.DR_UP }, { 1.15, P.GATHER }, { 1.33, rise(1.2) }, { 1.45, top(1.2), "out" },
		{ 1.7, follow(0.4) }, { 1.85, land() }, { 2.25, P.REST },
	},
	dribbles = { { 0.13, 0.3, R, R, 0.7 }, { 0.4, 0.6, R, L, 0.1, true }, { 0.74, 0.93, L, R, 0.1, true } },
	gather = { 0.93, 1.15 },
	release = 1.45,
}

CLIPS.Fadeaway = {
	keys = {
		{ 0, P.READY }, { 0.15, P.DR_DOWN, "linear" }, { 0.3, P.DR_UP }, { 0.42, P.CROSS }, { 0.58, mDR_UP },
		{ 0.8, P.GATHER }, { 0.98, rise(1.3, true) }, { 1.12, top(1.3, true), "out" }, { 1.38, follow(0.45, true) },
		{ 1.55, land(true) }, { 2.0, P.REST },
	},
	dribbles = { { 0.13, 0.3, R, R, 0.7 }, { 0.38, 0.58, R, L, 0.9, true } },
	gather = { 0.58, 0.8 },
	release = 1.12,
}

CLIPS.Signature = {
	keys = {
		{ 0, P.READY }, { 0.15, P.DR_DOWN, "linear" }, { 0.3, P.DR_UP }, { 0.45, P.BETWEEN }, { 0.6, mDR_UP },
		{ 0.72, P.CROSS }, { 0.86, P.DR_UP }, { 1.0, P.BETWEEN }, { 1.15, mDR_UP }, { 1.38, P.GATHER },
		{ 1.55, rise(1.6, true) }, { 1.7, top(1.6, true), "out" }, { 1.95, follow(0.6, true) }, { 2.15, land(true) },
		{ 2.6, P.REST },
	},
	dribbles = {
		{ 0.13, 0.3, R, R, 0.7 }, { 0.4, 0.6, R, L, 0.1, true }, { 0.7, 0.86, L, R, 0.9, true }, { 0.96, 1.15, R, L, 0.1, true },
	},
	gather = { 1.15, 1.38 },
	release = 1.7,
}

CLIPS.Quick = {
	keys = { { 0, P.READY }, { 0.22, P.GATHER }, { 0.36, rise(0.6) }, { 0.48, top(0.6), "out" }, { 0.7, follow(0) }, { 1.0, P.REST } },
	dribbles = {},
	gather = { 0, 0.22 },
	release = 0.48,
}

-- ăn mừng khi Perfect (lớp ưu tiên cao hơn clip ném)
CLIPS.Celebrate = {
	priority = Enum.AnimationPriority.Action2,
	keys = {
		{ 0, P.REST },
		{ 0.2, { armR = 2.9, elbowR = 0.3, armSpreadR = 0.2, armL = 0.3, elbowL = 1.6, jump = 0.4, tuck = 0.2, head = -0.15 }, "out" },
		{ 0.42, { armR = 2.3, elbowR = 1.7, armL = 0.3, elbowL = 1.6, crouch = 0.2, head = 0.05 } },
		{ 0.6, { armR = 2.9, elbowR = 0.3, armSpreadR = 0.2, armL = 0.3, elbowL = 1.6, jump = 0.25, head = -0.15 }, "out" },
		{ 0.95, P.REST },
	},
}

---------------------------------------------------------------------------
-- Dragon Ball (cast dựng trong Blender): dáng gốc = AnimeStances (owner đã duyệt), tham số cũ cộng thêm lên dáng đó.
-- Mỗi nhân vật một bộ clip riêng vì dáng gốc khác nhau. Góc raw {x, y, z} cho CFrame.Angles, khung khúc cha:
--   vai: x + = đưa tay ra trước/lên; z + = tay PHẢI dang ra ngoài / tay TRÁI khép vào (z - = tay trái dang ra)
--   khuỷu x + = gập cẳng tay về trước · cổ x + = ngẩng lên, y + = quay sang trái nhân vật, z = nghiêng đầu
---------------------------------------------------------------------------
local AnimeStances = require(script.Parent:WaitForChild("AnimeStances"))
local ARM = {
	L = { "LeftShoulder", "LeftElbow", "LeftWrist" },
	R = { "RightShoulder", "RightElbow", "RightWrist" },
}
local LEG = { "LeftHip", "LeftKnee", "LeftAnkle", "RightHip", "RightKnee", "RightAnkle" }

-- dáng gốc của key, bỏ bớt khớp (sides: "L"/"R"/"Legs") rồi ghép khớp mới
local function stance(key, drop, add)
	local o = {}
	for j, v in pairs(AnimeStances[key] or {}) do
		o[j] = v
	end
	for _, side in ipairs(drop or {}) do
		for _, j in ipairs(side == "Legs" and LEG or ARM[side]) do
			o[j] = nil
		end
	end
	for j, v in pairs(add or {}) do
		o[j] = v
	end
	return o
end

-- tư thế = dáng raw + tham số, chân luôn chạm sàn
local function S(raw, params)
	return merge(params or {}, { raw = raw, ground = true })
end

local PIKOLO_ARMS = {}
for _, j in ipairs({ "LeftShoulder", "LeftElbow", "LeftWrist", "RightShoulder", "RightElbow", "RightWrist" }) do
	PIKOLO_ARMS[j] = AnimeStances.pikolo[j]
end

-- Đứng thủ, nhún chân nhẹ (võ sĩ)
local function idleBounce(key)
	local base = stance(key)
	return {
		loop = true, priority = Enum.AnimationPriority.Idle,
		keys = {
			{ 0, S(base) },
			{ 0.45, S(base, { crouch = 0.07, head = -0.02 }) },
			{ 0.9, S(base) },
		},
	}
end

-- Ném một tay: bóng ở tay phải, đưa lên vai (cổ tay ngửa), hất lên rồi búng cổ tay; tay trái giữ thế thủ
local function flickShot(key, slow)
	local k = slow or 1
	local base = stance(key)
	local noR = stance(key, { "R" })
	return {
		keys = {
			{ 0, S(base) },
			{ 0.3 * k, S(noR, { crouch = 0.2, armR = 1.25, elbowR = 2.0, wristR = 0.75, armInR = 0.25 }) },
			{ 0.44 * k, S(noR, { crouch = 0.05, jump = 0.1, armR = 2.4, elbowR = 0.75, wristR = 0.35, armInR = 0.12 }), "in" },
			{ 0.52 * k, S(noR, { jump = 0.16, armR = 2.75, elbowR = 0.12, wristR = -0.8, armInR = 0.05 }), "out" },
			{ 0.85 * k, S(noR, { crouch = 0.08, armR = 2.6, elbowR = 0.2, wristR = -1.15 }) },
			{ 1.0 * k + 0.25, S(noR, { armR = 2.4, elbowR = 0.35, wristR = -1.0 }) },
			{ 1.0 * k + 0.7, S(base) },
		},
		dribbles = {},
		release = 0.52 * k,
	}
end

for _, c in ipairs({ { "kurilo", "Kurilo" }, { "gohen", "Gohen" }, { "theprince", "Prince" } }) do
	CLIPS["Idle" .. c[2]] = idleBounce(c[1])
	CLIPS["Shot" .. c[2]] = flickShot(c[1])
end

-- Goko: đứng yên trong thế thủ (chỉ thở rất nhẹ). Cú ném = Dịch chuyển tức thời (ShotVisualizer "InstantTransmission"):
--   GokoIT    hai ngón tay đặt lên trán ~1 giây (bóng ở tay trái) -> biến mất
--   GokoDunk  hiện ra cạnh rổ trong tư thế bay, code xoay người 1 vòng, úp rổ ở 0.62s, bám vành
do
	local base = stance("goko")
	CLIPS.IdleGoko = {
		loop = true, priority = Enum.AnimationPriority.Idle,
		keys = { { 0, S(base) }, { 1.8, S(base, { crouch = 0.015, head = 0.015 }) }, { 3.6, S(base) } },
	}
	local fingers = function(tilt)
		return S(stance("goko", { "R" }, {
			RightShoulder = { 1.7, 0, -0.5 }, RightElbow = { 2.2, 0, 0 }, RightWrist = { 0.2, 0, 0 },
			Neck = { -0.12 - tilt, 0.1, 0 },
		}))
	end
	CLIPS.GokoIT = {
		keys = { { 0, S(base) }, { 0.3, fingers(0), "out" }, { 1.3, fingers(0.06) } },
	}
	local fly = { armR = 2.9, elbowR = 0.3, wristR = 0.2, armL = -0.5, elbowL = 0.6, armSpreadL = -0.3, tuck = 0.45, split = 0.35, head = 0.1 }
	local cock = merge(fly, { armR = 3.05, elbowR = 1.0, wristR = 0.6, tuck = 0.55 })
	local slam = merge(fly, { armR = 1.6, elbowR = 0.15, wristR = -0.7, tuck = 0.3, head = -0.05 })
	local hang = merge(fly, { armR = 2.5, elbowR = 0.35, wristR = -0.2, armL = 0.2, tuck = 0.2, split = 0.15, head = 0 })
	CLIPS.GokoDunk = {
		keys = { { 0, fly }, { 0.45, cock }, { 0.62, slam, "out" }, { 0.9, hang }, { 2.2, hang } },
	}
end

-- Goko: đấm tay phải lên trời + bật nhảy, hai lần
do
	local base = stance("goko")
	local pump = function(j, bent)
		return S(stance("goko", { "R" }, {
			RightShoulder = { bent and 2.4 or 2.95, 0, 0.18 },
			RightElbow = { bent and 1.7 or 0.25, 0, 0 },
		}), { jump = j, tuck = j * 0.4, head = 0.12 })
	end
	CLIPS.CelebrateGoko = {
		priority = Enum.AnimationPriority.Action2,
		keys = {
			{ 0, S(base) }, { 0.18, pump(0.45), "out" }, { 0.4, pump(0, true) }, { 0.58, pump(0.3), "out" },
			{ 0.85, pump(0) }, { 1.25, S(base) },
		},
	}
end

-- Kurilo: nhảy hai tay giơ chữ V, hai lần
do
	local base = stance("kurilo")
	local v = function(j, a)
		return S(stance("kurilo", { "L", "R", "Legs" }, {
			RightShoulder = { a, 0, 0.4 }, LeftShoulder = { a, 0, -0.4 },
			RightElbow = { 0.2, 0, 0 }, LeftElbow = { 0.2, 0, 0 },
		}), { jump = j, tuck = j * 0.5, head = 0.15 })
	end
	CLIPS.CelebrateKurilo = {
		priority = Enum.AnimationPriority.Action2,
		keys = {
			{ 0, S(base) }, { 0.2, v(0.55, 2.9), "out" }, { 0.42, v(0, 2.4) }, { 0.62, v(0.4, 2.9), "out" },
			{ 0.9, v(0, 2.6) }, { 1.35, S(base) },
		},
	}
end

-- Gohen: gồng hai tay khoe cơ (cánh tay ngang vai, cẳng tay dựng đứng), khuỵu thấp
do
	local base = stance("gohen")
	local flex = function(tight)
		local e = tight and 2.15 or 1.85
		return S(stance("gohen", { "L", "R" }, {
			RightShoulder = { 1.57, 0, 1.45 }, LeftShoulder = { 1.57, 0, -1.45 },
			RightElbow = { e, 0, 0 }, LeftElbow = { e, 0, 0 },
		}), { crouch = tight and 0.3 or 0.2, head = 0.05 })
	end
	CLIPS.CelebrateGohen = {
		priority = Enum.AnimationPriority.Action2,
		keys = { { 0, S(base) }, { 0.25, flex(false), "out" }, { 0.5, flex(true) }, { 0.8, flex(false) }, { 1.0, flex(true) }, { 1.45, S(base) } },
	}
end

-- The Prince: đứng thẳng khoanh tay, quay mặt đi (kiểu "hừ")
do
	local base = stance("theprince")
	local cross = function(yaw)
		return S(stance("theprince", { "L", "R", "Legs" }, PIKOLO_ARMS), { headYaw = yaw, head = 0.12 })
	end
	CLIPS.CelebratePrince = {
		priority = Enum.AnimationPriority.Action2,
		keys = { { 0, S(base) }, { 0.3, cross(0.2) }, { 0.55, cross(0.65), "out" }, { 1.35, cross(0.6) }, { 1.75, S(base) } },
	}
end

-- Pikolo: đứng khoanh tay farm aura; thở rất nhẹ
do
	local base = stance("pikolo")
	CLIPS.IdlePikolo = {
		loop = true, priority = Enum.AnimationPriority.Idle,
		keys = { { 0, S(base) }, { 1.8, S(base, { crouch = 0.025, head = 0.02 }) }, { 3.6, S(base) } },
	}
	CLIPS.ShotPikolo = flickShot("pikolo")
	-- ăn mừng: vẫn khoanh tay, mặt không đổi, chỉ hơi hếch cằm
	CLIPS.CelebratePikolo = {
		priority = Enum.AnimationPriority.Action2,
		keys = { { 0, S(base) }, { 0.35, S(base, { head = 0.14 }) }, { 1.2, S(base, { head = 0.12 }) }, { 1.6, S(base) } },
	}
end

-- Frezza: đứng thong thả; ném bằng siêu năng lực (tay phải chỉ về rổ, bóng tự trôi); ăn mừng = dang tay nhún vai
do
	local base = stance("frezza")
	local noR = stance("frezza", { "R" })
	CLIPS.IdleFrezza = {
		loop = true, priority = Enum.AnimationPriority.Idle,
		keys = { { 0, S(base) }, { 1.6, S(base, { crouch = 0.03, head = 0.03 }) }, { 3.2, S(base) } },
	}
	local point = function(lift)
		return S(noR, { armR = 1.55 + lift, elbowR = 0.12, wristR = -0.25, armInR = 0.15, head = 0.04 + lift * 0.3 })
	end
	-- thời gian bay của bóng do ShotVisualizer điều khiển (TELE_TIME); tay giữ hướng rổ tới hết
	CLIPS.Telekinesis = {
		keys = {
			{ 0, S(base) }, { 0.4, point(0), "out" }, { 0.55, point(0.05) }, { 1.6, point(0.2) }, { 2.7, point(0.3) },
			{ 3.2, point(0.25) }, { 3.7, S(base) },
		},
		dribbles = {},
		release = 0.55,
	}
	local shrug = function(up)
		return S(stance("frezza", { "L", "R" }, {
			RightShoulder = { 0.1, -0.7, 0.45 + up }, LeftShoulder = { 0.1, 0.7, -0.45 - up },
			RightElbow = { 1.45, 0, 0 }, LeftElbow = { 1.45, 0, 0 },
		}), { head = 0.08, jump = up * 0.25 })
	end
	local tilt = function(p)
		p.raw.Neck = { 0.1, 0.15, 0.2 }
		return p
	end
	CLIPS.CelebrateFrezza = {
		priority = Enum.AnimationPriority.Action2,
		keys = { { 0, S(base) }, { 0.3, shrug(0), "out" }, { 0.5, tilt(shrug(0.18)) }, { 1.2, tilt(shrug(0.12)) }, { 1.6, S(base) } },
	}
end

---------------------------------------------------------------------------
-- PROTOTYPE Combat (Config/Combat): đánh hình nộm. Thời điểm trúng đòn khai báo ở Combat.Attacks (phải khớp key ở đây).
--   waist + = vai phải xoay ra trước · head - = ngẩng lên · split + = chân trái bước lên
---------------------------------------------------------------------------
do
	local GUARD = { crouch = 0.22, split = 0.28, waist = -0.25, armL = 1.25, elbowL = 2.0, armInL = 0.35,
		armR = 1.05, elbowR = 2.15, armInR = 0.45, head = 0.05 }
	local WIND = merge(GUARD, { waist = -0.45, armR = 0.85, elbowR = 2.3, crouch = 0.28 })
	local CROSS = merge(GUARD, { waist = 0.42, armR = 1.6, elbowR = 0.05, armInR = 0.18, lean = 0.06, crouch = 0.2,
		split = 0.36, armL = 1.15, elbowL = 2.1 })
	local JAB = merge(GUARD, { waist = -0.38, armL = 1.6, elbowL = 0.05, armInL = 0.12, split = 0.34 })
	local DIP = merge(GUARD, { crouch = 0.42, waist = -0.3, armR = 0.55, elbowR = 1.9, armInR = 0.2, head = 0.1 })
	local UPPER = merge(GUARD, { crouch = 0, jump = 0.55, tuck = 0.15, waist = 0.35, armR = 2.7, elbowR = 0.5,
		armInR = 0.15, armL = 0.9, elbowL = 1.8, head = -0.25 })
	local UPPER_LAND = merge(UPPER, { jump = 0, tuck = 0, crouch = 0.15, head = -0.1 })

	CLIPS.Punch = {
		keys = {
			{ 0, P.REST }, { 0.16, GUARD }, { 0.26, WIND }, { 0.36, CROSS, "out" }, { 0.6, CROSS },
			{ 0.9, GUARD }, { 1.25, P.REST },
		},
	}
	CLIPS.Combo = {
		keys = {
			{ 0, P.REST }, { 0.16, GUARD }, { 0.28, JAB, "out" }, { 0.4, GUARD }, { 0.56, CROSS, "out" },
			{ 0.74, DIP }, { 1.0, UPPER, "out" }, { 1.3, UPPER_LAND }, { 1.6, GUARD }, { 1.95, P.REST },
		},
	}
	-- gom khí: hai bàn tay khum bên hông phải, người xoay phải · đẩy: hai tay thẳng ra trước
	local CHARGE = { crouch = 0.35, split = 0.35, waist = -0.6, armR = 0.35, elbowR = 1.7, armInR = 0.1,
		armL = 0.55, elbowL = 1.9, armInL = 0.75, head = 0.05 }
	local CHARGE2 = merge(CHARGE, { crouch = 0.4, waist = -0.65 })
	local THRUST = { crouch = 0.3, split = 0.4, waist = 0, lean = 0.04, armR = 1.55, elbowR = 0.1, armInR = 0.3,
		armL = 1.55, elbowL = 0.1, armInL = 0.3, wristR = -0.9, wristL = -0.9 }
	-- chạy tới / chạy về hình nộm (lặp): chân sải trước sau, tay đánh ngược chân, người đổ về trước
	local STRIDE = { split = 0.6, armL = -0.55, armR = 0.95, elbowL = 1.1, elbowR = 1.5, waistPitch = 0.28, crouch = 0.12,
		jump = 0.12, head = -0.15, waist = 0.08 }
	CLIPS.Run = {
		loop = true, priority = Enum.AnimationPriority.Movement,
		keys = { { 0, STRIDE }, { 0.17, mirror(STRIDE) }, { 0.34, STRIDE } },
	}
	-- lướt (anime dash): người đổ rạp về trước, hai tay quét ra sau
	local DASH = { waistPitch = 0.55, crouch = 0.35, split = 0.45, armL = -0.9, armR = -0.9, armSpreadL = 0.15,
		armSpreadR = 0.15, elbowL = 0.25, elbowR = 0.25, head = -0.4 }
	CLIPS.Dash = {
		loop = true, priority = Enum.AnimationPriority.Movement,
		keys = { { 0, DASH }, { 0.3, merge(DASH, { crouch = 0.38 }) }, { 0.6, DASH } },
	}
	CLIPS.KiBlast = {
		keys = {
			{ 0, P.REST }, { 0.3, CHARGE }, { 0.7, CHARGE2 }, { 1.0, CHARGE }, { 1.12, THRUST, "out" }, { 1.7, THRUST },
			{ 2.1, P.REST },
		},
	}
end

BallerAnims.Clips = CLIPS

---------------------------------------------------------------------------
-- KeyframeSequence
---------------------------------------------------------------------------
local HIERARCHY = {
	-- part = { joint, parent part }
	{ "LowerTorso", "Root", "HumanoidRootPart" },
	{ "UpperTorso", "Waist", "LowerTorso" },
	{ "Head", "Neck", "UpperTorso" },
	{ "LeftUpperArm", "LeftShoulder", "UpperTorso" },
	{ "LeftLowerArm", "LeftElbow", "LeftUpperArm" },
	{ "LeftHand", "LeftWrist", "LeftLowerArm" },
	{ "RightUpperArm", "RightShoulder", "UpperTorso" },
	{ "RightLowerArm", "RightElbow", "RightUpperArm" },
	{ "RightHand", "RightWrist", "RightLowerArm" },
	{ "LeftUpperLeg", "LeftHip", "LowerTorso" },
	{ "LeftLowerLeg", "LeftKnee", "LeftUpperLeg" },
	{ "LeftFoot", "LeftAnkle", "LeftLowerLeg" },
	{ "RightUpperLeg", "RightHip", "LowerTorso" },
	{ "RightLowerLeg", "RightKnee", "RightUpperLeg" },
	{ "RightFoot", "RightAnkle", "RightLowerLeg" },
}

local EASE = {
	inout = { Enum.PoseEasingStyle.Cubic, Enum.PoseEasingDirection.InOut },
	out = { Enum.PoseEasingStyle.Cubic, Enum.PoseEasingDirection.Out },
	["in"] = { Enum.PoseEasingStyle.Cubic, Enum.PoseEasingDirection.In },
	linear = { Enum.PoseEasingStyle.Linear, Enum.PoseEasingDirection.In },
}

local function addMarker(kfs, byTime, t, name, value)
	local kf = byTime[t]
	if not kf then
		kf = Instance.new("Keyframe")
		kf.Time = t
		kf.Parent = kfs
		byTime[t] = kf
	end
	local m = Instance.new("KeyframeMarker")
	m.Name = name
	m.Value = value or ""
	m.Parent = kf
end

-- transformsFor(pose) -> { jointName = CFrame } (BallerR15.Transforms của một model R15 mẫu)
function BallerAnims.BuildSequence(name, transformsFor)
	local clip = CLIPS[name]
	local kfs = Instance.new("KeyframeSequence")
	kfs.Name = "Baller_" .. name
	kfs.Loop = clip.loop == true
	kfs.Priority = clip.priority or Enum.AnimationPriority.Action
	local byTime = {}
	for _, key in ipairs(clip.keys) do
		local t, pose, ease = key[1], key[2], EASE[key[3] or "inout"]
		local tf = transformsFor(pose)
		local kf = Instance.new("Keyframe")
		kf.Time = t
		local poses = {}
		local root = Instance.new("Pose")
		root.Name = "HumanoidRootPart"
		root.Weight = 0
		root.Parent = kf
		poses.HumanoidRootPart = root
		for _, h in ipairs(HIERARCHY) do
			local p = Instance.new("Pose")
			p.Name = h[1]
			p.CFrame = tf[h[2]] or CFrame.identity
			p.EasingStyle = ease[1]
			p.EasingDirection = ease[2]
			p.Weight = 1
			p.Parent = poses[h[3]]
			poses[h[1]] = p
		end
		kf.Parent = kfs
		byTime[t] = kf
	end
	for _, d in ipairs(clip.dribbles or {}) do
		addMarker(kfs, byTime, d[1], "Push", (d[3] > 0 and "R" or "L") .. ">" .. (d[4] > 0 and "R" or "L"))
		addMarker(kfs, byTime, d[2], "Catch", d[4] > 0 and "R" or "L")
	end
	if clip.release then
		addMarker(kfs, byTime, clip.release, "Release")
	end
	return kfs
end

---------------------------------------------------------------------------
-- Nạp animation (client)
---------------------------------------------------------------------------
local animIds = {}
local tried = {}

-- Trả về Animation (hoặc nil nếu không có ID publish và không ở Studio)
function BallerAnims.Animation(name, transformsFor)
	if animIds[name] == nil and not tried[name] then
		tried[name] = true
		local published = BallerAnims.PublishedIds[name]
		if published then
			animIds[name] = "rbxassetid://" .. tostring(published)
		elseif RunService:IsStudio() and transformsFor then
			local ok, id = pcall(function()
				local kfs = BallerAnims.BuildSequence(name, transformsFor)
				return game:GetService("KeyframeSequenceProvider"):RegisterKeyframeSequence(kfs)
			end)
			if ok and id then
				animIds[name] = id
			else
				warn("[BallerAnims] register " .. name .. " failed: " .. tostring(id))
				animIds[name] = false
			end
		else
			animIds[name] = false
		end
	end
	local id = animIds[name]
	if not id then
		return nil
	end
	local a = Instance.new("Animation")
	a.Name = name
	a.AnimationId = id
	return a
end

return BallerAnims
