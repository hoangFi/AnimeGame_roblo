--[[
	ShotPoses — tư thế dắt bóng / ném dùng chung (cùng tham số BallerR15 / BallerRig):
	crouch, jump, split, tuck, back, turn, waist, waistPitch, head, headYaw,
	armL/R, elbowL/R, wristL/R, armSpreadL/R, armInL/R.

	Jump shot đúng kỹ thuật (BEEF: Balance · Eyes · Elbow · Follow-through):
	  DIP      hạ bóng về ngang hông bằng hai tay, khuỵu gối lấy lực, mắt nhìn rổ
	  SET      set point trên trán, khuỷu tay ném ngay dưới bóng (~90°), cổ tay ngửa, tay trái đỡ cạnh bóng
	  RELEASE  gần đỉnh cú nhảy: tay ném duỗi thẳng, cổ tay búng xuống; tay đỡ rời bóng, không đẩy
	  FOLLOW   giữ "gooseneck" (cổ tay gập) tới khi bóng vào rổ
	  LAND     chạm đất đúng chỗ bật, tay ném vẫn giơ
	Dùng ở: RecruitCutscene (Baller trong cảnh tuyển quân), ShotVisualizer (avatar người chơi khi ném).
]]

local ShotPoses = {}

local R, L = 1, -1
ShotPoses.R, ShotPoses.L = R, L

ShotPoses.READY = { crouch = 0.35, armR = 0.55, elbowR = 0.7, armSpreadR = 0.12, armL = 0.5, elbowL = 1.1, armSpreadL = 0.15,
	back = -0.1, head = -0.05 }
ShotPoses.DIP = { crouch = 0.62, back = -0.12, armR = 0.85, elbowR = 1.35, armInR = 0.3, wristR = 0.2, armL = 0.8, elbowL = 1.25,
	armInL = 0.45, head = -0.12 }
ShotPoses.SET = { crouch = 0.15, jump = 0.45, tuck = 0.05, armR = 2.35, elbowR = 1.7, wristR = 0.55, armInR = 0.12, armL = 2.0,
	elbowL = 1.35, armSpreadL = 0.22, armInL = 0.25, head = -0.22 }
ShotPoses.RELEASE = { jump = 1.15, tuck = 0.12, armR = 2.75, elbowR = 0.12, wristR = -0.95, armL = 2.15, elbowL = 1.0,
	armSpreadL = 0.3, head = -0.25 }
ShotPoses.FOLLOW = { jump = 0.25, armR = 2.7, elbowR = 0.15, wristR = -1.25, armL = 1.9, elbowL = 0.9, armSpreadL = 0.3, head = -0.2 }
ShotPoses.LAND = { crouch = 0.38, armR = 2.55, elbowR = 0.2, wristR = -1.2, armL = 1.0, elbowL = 0.8, armSpreadL = 0.25, head = -0.12 }

-- nhồi bóng tay phải tại chỗ; push 0..1 = tay đang ấn bóng xuống
function ShotPoses.Pound(push)
	return { crouch = 0.38, back = -0.12, head = -0.05, armL = 0.55, elbowL = 1.1, armSpreadL = 0.2,
		armR = 0.6 - 0.3 * push, elbowR = 0.75 - 0.5 * push, wristR = 0.55 * push, armSpreadR = 0.14 }
end

-- đứng thấp, chân lệch (stance > 0: chân trái trước) để đảo bóng qua háng; fromSide = tay đang đẩy bóng
function ShotPoses.Between(stance, fromSide)
	local p = { crouch = 0.58, split = 0.42 * stance, back = -0.2, head = -0.08, armSpreadL = 0.18, armSpreadR = 0.18 }
	if fromSide == R then
		p.armR, p.elbowR, p.wristR = 0.32, 0.18, 0.4
		p.armL, p.elbowL = 0.35, 0.35
	else
		p.armL, p.elbowL, p.wristL = 0.32, 0.18, 0.4
		p.armR, p.elbowR = 0.35, 0.35
	end
	return p
end

ShotPoses.CROSS = { crouch = 0.48, armL = 0.38, elbowL = 0.3, armInL = 0.35, armR = 0.4, elbowR = 0.35, armInR = 0.2, back = -0.15,
	head = -0.08 }

function ShotPoses.Lerp(p0, p1, t)
	local out = {}
	for k, v in pairs(p1) do
		out[k] = (p0[k] or 0) + (v - (p0[k] or 0)) * t
	end
	for k, v in pairs(p0) do
		if out[k] == nil then
			out[k] = v * (1 - t)
		end
	end
	return out
end

function ShotPoses.With(p, extra)
	local o = table.clone(p)
	for k, v in pairs(extra) do
		o[k] = v
	end
	return o
end

return ShotPoses
