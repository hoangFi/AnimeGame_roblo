-- Sau khi Import 3D cac FBX Dragon Ball (bo tick Upload, tick Anchored):
--   Goko: assets/exports/Goko_R6_v8/   con lai: assets/exports/Anime_R6/<Key>/
-- Chay lai bao nhieu lan cung duoc: dat ten hien thi, scale theo chieu cao THAN (khong tinh toc/duoi),
-- tao dang dac trung tung nhan vat (xoay Bone, luu dang goc vao attribute RestCFrame), xep hang, dat camera.
local ORDER = { "Goko", "Kurilo", "Gohen", "Pikolo", "The Prince", "Frezza" }
-- hang thu 2 (z = -20): One Piece 113-118
local ORDER_OP = { "Usop", "Namy", "Sanjy", "Zorro", "Lufy", "Mihoke" }
-- 2 ben hang 1 (x = -17 / +17, z = -14): Solo Leveling 158 Igrys + ban Red Knight; kiem dai keo le ra sau (+z) nen khong dat chung hang
local ORDER_SL = { "Igrys", "IgrysRed", "JinwuShadow" }
-- vi tri hang 3 {x, z}: Jinwu Shadow dung truoc Igrys ben trai
local SL_POS = { { -17, -14 }, { 17, -14 }, { -17, -24 } }
local DISPLAY = { ThePrince = "The Prince" }
local RETIRED = { "Vezeta" } -- ten cu, xoa khi da co ban moi
-- chieu cao than (stud). Than R6 = 5.1 don vi Blender.
local HEIGHT = { Goko = 5.1, ["The Prince"] = 4.95, Pikolo = 5.7, Gohen = 4.2, Kurilo = 4.1, Frezza = 3.8,
	Usop = 5.0, Namy = 4.9, Sanjy = 5.2, Zorro = 5.2, Lufy = 4.8, Mihoke = 5.4 }

-- Dang: danh sach {truc, do} xoay lan luot quanh truc CUA NHAN VAT:
--   R = sang phai nhan vat (+ : tay/chan dua ra truoc; dau ngang len)
--   F = huong mat (+ : chi day ve phia trai nhan vat -> tay trai dang ngang, tay phai thi dung so am)
--   U = huong len (+ : quay ve phia trai nhan vat)
local POSE = { -- theo anh tham chieu owner gui 2026-12-04
	JinwuShadow = { -- tay phai gio ra truoc nam kiem xanh tua len vai (khop voi anh duyet: anime42_hair JinwuShadow pose, tools/art/r6_pose.py)
		["Right Arm"] = { { "R", 70 }, { "U", 15 } },
	},
	Goko = { -- thu the "lai day": tay trai gap gio canh mat ngoac tay, tay phai nam dam thu thap ben hong, nguoi xoay nghieng
		["Left Arm"] = { { "R", 125 }, { "U", -25 } },
		["Right Arm"] = { { "R", -10 }, { "F", -14 } },
		["Left Leg"] = { { "R", 12 }, { "F", 14 } },
		["Right Leg"] = { { "R", -10 }, { "F", -14 } },
		Head = { { "R", -5 } },
		Torso = { { "U", -15 } },
	},
	Kurilo = { -- thu the: tay phai gio cao tren dau, tay trai dua ra truoc ngang nguc, chan dang rong ha thap
		["Right Arm"] = { { "R", 168 }, { "F", -18 } },
		["Left Arm"] = { { "R", 55 }, { "F", 25 } },
		["Left Leg"] = { { "F", 20 } },
		["Right Leg"] = { { "F", -20 } },
		Head = { { "R", -8 } },
		Torso = { { "U", 12 } },
	},
	Gohen = { -- thu the tan: tay phai dua ra truoc chech ngoai, tay trai che ngang nguc, chan dang rat rong
		["Right Arm"] = { { "R", 60 }, { "F", -25 } },
		["Left Arm"] = { { "R", 75 }, { "U", -35 } },
		["Left Leg"] = { { "R", 10 }, { "F", 25 } },
		["Right Leg"] = { { "R", -10 }, { "F", -25 } },
		Head = { { "R", -6 } },
		Torso = { { "U", -10 } },
	},
	Pikolo = { -- khoanh tay, dung dang chan
		["Right Arm"] = { { "R", 80 }, { "U", 52 } },
		["Left Arm"] = { { "R", 72 }, { "U", -52 } },
		["Left Leg"] = { { "F", 10 } },
		["Right Leg"] = { { "F", -10 } },
		Head = { { "R", -5 } },
	},
	["The Prince"] = { -- Final Flash: hai tay dua thang ra truoc chum lai, chan dang rong (chua co anh tham chieu)
		["Right Arm"] = { { "R", 90 }, { "U", 16 } },
		["Left Arm"] = { { "R", 90 }, { "U", -16 } },
		["Left Leg"] = { { "R", 14 }, { "F", 12 } },
		["Right Leg"] = { { "R", -18 }, { "F", -12 } },
	},
	Frezza = { -- dang hai tay xoe xuong hai ben long ban tay ngua, chan bat cheo nhe, cui dau nhin xuong
		["Right Arm"] = { { "R", 10 }, { "F", -30 } },
		["Left Arm"] = { { "R", 10 }, { "F", 30 } },
		["Left Leg"] = { { "F", -8 } },
		["Right Leg"] = { { "F", 4 } },
		Head = { { "R", -5 } },
	},
}
-- Torso (xoay ca nguoi) lam SAU CUNG de tay/chan xoay theo than
local BONE_ORDER = { "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg", "Torso" }
local AXIS = { R = "right", U = "up", F = "fwd" }
local ARM_PIVOT_DROP = 0.5 -- khop vai R6 nam duoi mep tren canh tay 0.5 don vi

local function keyOf(m)
	for _, d in ipairs(m:GetDescendants()) do
		local k = d:IsA("BasePart") and d.Name:match("^(%w+)_Body$")
		if k then return k, d end
	end
end

local function bonesOf(m)
	local t = {}
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Bone") then
			t[d.Name] = t[d.Name] or {}
			table.insert(t[d.Name], d)
		end
	end
	return t
end

local function restore(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("Bone") and d:GetAttribute("RestCFrame") then
			d.CFrame = d:GetAttribute("RestCFrame")
			d:SetAttribute("RestCFrame", nil)
		end
	end
end

local function pose(m, name, unit)
	local spec = POSE[name]
	local bones = bonesOf(m)
	for _, list in pairs(bones) do
		for _, b in ipairs(list) do b:SetAttribute("RestCFrame", b.CFrame) end
	end
	if not spec then return end
	local function pos(n) return bones[n] and bones[n][1].WorldPosition end
	local right = (pos("Right Arm") - pos("Left Arm")).Unit
	local up = (pos("Head") - pos("Torso")).Unit
	local frame = { right = right, up = up, fwd = up:Cross(right) }
	local lift = { 0, 0 }
	for _, boneName in ipairs(BONE_ORDER) do
		local steps = spec[boneName]
		for bi, b in ipairs(steps and bones[boneName] or {}) do
			local p = b.WorldPosition
			if boneName:find("Arm") then p -= up * ARM_PIVOT_DROP * unit end
			local rot = CFrame.new()
			for _, s in ipairs(steps) do
				rot = CFrame.fromAxisAngle(frame[AXIS[s[1]]], math.rad(s[2])) * rot
			end
			if bi == 1 and boneName:find("Leg") then -- ban chan nhac len bao nhieu (chan dang rong)
				local foot = -up * 2 * unit
				lift[boneName:find("Left") and 1 or 2] = (rot:VectorToWorldSpace(foot) - foot):Dot(up)
			end
			b.WorldCFrame = CFrame.new(p) * rot * CFrame.new(-p) * b.WorldCFrame
		end
	end
	m:SetAttribute("PoseDrop", math.max(0, math.min(lift[1], lift[2])))
end

for _, old in ipairs(RETIRED) do
	local m = workspace:FindFirstChild(old)
	if m then m:Destroy() print("[Arrange] removed old", old) end
end
for _, c in ipairs(workspace:GetChildren()) do
	if c:IsA("Model") and c ~= workspace.CurrentCamera then
		local k, body = keyOf(c)
		if k then
			local name = DISPLAY[k] or k
			local _, sz = c:GetBoundingBox()
			if sz.Y > 50 then -- vua import (100x): xoa ban cu cung ten
				for _, old in ipairs(workspace:GetChildren()) do
					if old ~= c and old:IsA("Model") and old.Name == name then old:Destroy() end
				end
			end
			c.Name = name
			-- nhan vat dung mo hinh nguyen bo (Igrys v3, <Key>_Model): than R6 ben trong chi giu de nhan dien/rig, an di
			local full = c:FindFirstChild(k .. "_Model", true)
			if full and full:IsA("BasePart") then body.Transparency = 1 end
			restore(c)
			c:ScaleTo(c:GetScale() * (HEIGHT[name] or 5.1) / body.Size.Y)
			pose(c, name, body.Size.Y / 5.1)
			print("[Arrange]", name, "body", body.Size.Y)
		end
	end
end
for row, list in ipairs({ ORDER, ORDER_OP, ORDER_SL }) do
	for i, k in ipairs(list) do
		local m = workspace:FindFirstChild(k)
		if m then
			local _, body = keyOf(m)
			local cf = body.CFrame
			local drop = m:GetAttribute("PoseDrop") or 0 -- chan dang rong -> ha nguoi xuong cho ban chan cham san
			local z = row == 1 and -12 or row == 2 and -20 or SL_POS[i][2]
			local x = row == 3 and SL_POS[i][1] or (i - 3.5) * 4.6
			m:PivotTo(m:GetPivot() + (Vector3.new(x, body.Size.Y / 2 + 0.5 - drop, z) - cf.Position))
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then d.Anchored = true end
			end
		end
	end
end
-- san + camera nhin ca hang (chi de chup review)
if not workspace:FindFirstChild("ReviewFloor") then
	local f = Instance.new("Part")
	f.Name, f.Anchored, f.Size = "ReviewFloor", true, Vector3.new(40, 1, 30)
	f.Position, f.Color = Vector3.new(0, 0, -16), Color3.fromRGB(120, 125, 130)
	f.Parent = workspace
end
local cam = workspace.CurrentCamera
local CAM = CFrame.lookAt(Vector3.new(-3, 4.6, -24.5), Vector3.new(0, 3, -12))
cam.CFrame = CAM
cam.Focus = CFrame.new(0, 3.2, -12)
task.defer(function() cam.CFrame = CAM end)
