--[[
	ShootingController (client): người chơi tự ném để tuyển Baller.

	- Đứng trong vòng "SHOOT HERE" ở plot của mình → thanh timing hiện ra và chạy (server mở phiên ném).
	- Click chuột / chạm màn hình / Space / nút SHOOT → thả. Server tính kết quả (client không tự quyết).
	- Sau mỗi cú ném: cutscene (camera theo bóng → chữ kết quả). Vào rổ → cảnh tuyển quân: tỉ lệ "1 in N",
	  tên hiện dần từng chữ, rarity; "bấm để tiếp tục" chỉ nhận sau khi server hết khoá (Config/Shooting.Lock).
	  Trong cutscene: ẩn thanh, đứng yên, không ném được.
	Bóng bay + popup ở rổ do ShotVisualizer diễn (sự kiện PlayerShot).
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Shooting = require(Config:WaitForChild("Shooting"))
local ShotResults = require(Config:WaitForChild("ShotResults"))
local Rarities = require(Config:WaitForChild("Rarities"))
local Hoops = require(Config:WaitForChild("Hoops"))
local ShotTiming = require(Shared:WaitForChild("ShotTiming"))
local RecruitCutscene = require(script.Parent:WaitForChild("RecruitCutscene"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local beginShot = remotes:WaitForChild("BeginShot")
local releaseShot = remotes:WaitForChild("ReleaseShot")

local player = Players.LocalPlayer
local plotsFolder = Workspace:WaitForChild("PlayerPlots")

local RESULT_COLOR = {}
for _, r in ipairs(ShotResults) do
	RESULT_COLOR[r.Name] = r.Color
end
local BAND_COLOR = {
	Bad = Color3.fromRGB(255, 150, 60),
	Good = Color3.fromRGB(110, 220, 110),
	Great = Color3.fromRGB(80, 180, 255),
	Perfect = Color3.fromRGB(255, 215, 60),
}

---------------------------------------------------------------------------
-- UI
---------------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "ShootingUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = player:WaitForChild("PlayerGui")

local function corner(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(r or 0.2, 0)
	c.Parent = obj
end

local function stroke(obj, thickness, color)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 3
	s.Color = color or Color3.fromRGB(25, 25, 35)
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end

local function label(parent, text, size, pos, color, anchor)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = text
	t.TextColor3 = color or Color3.new(1, 1, 1)
	t.Size = size
	t.Position = pos
	t.AnchorPoint = anchor or Vector2.new(0, 0)
	local st = Instance.new("UIStroke")
	st.Thickness = 2
	st.Color = Color3.fromRGB(25, 25, 35)
	st.Parent = t
	t.Parent = parent
	return t
end

-- ===== Giao diện theo mockup docs/ui/hud_gpt_concept_v1.png (UIKit) =====
local UIKit = require(Shared:WaitForChild("UIKit"))

-- Thanh timing dọc giữa màn hình: vỏ bo tròn viền đậm, vùng màu theo mockup, con trượt trắng có 2 vạch sáng
local METER_H = 360
local MCOL = {
	Miss = { Color3.fromHex("FF5A4A"), Color3.fromHex("D9262E") },
	Bad = { Color3.fromHex("FFB347"), Color3.fromHex("FF7A1F") },
	Good = { Color3.fromHex("FFE45C"), Color3.fromHex("FFC21F") },
	Great = { Color3.fromHex("7BEA5C"), Color3.fromHex("2FB84A") },
	Perfect = { Color3.fromHex("FFF7B0"), Color3.fromHex("FFD43B") },
}
local meter = Instance.new("Frame")
meter.Name = "Meter"
meter.AnchorPoint = Vector2.new(0.5, 0.5)
meter.Position = UDim2.new(0.5, 110, 0.47, 0)
meter.Size = UDim2.fromOffset(78, METER_H)
meter.BackgroundColor3 = Color3.fromHex("F4F7FF")
meter.Visible = false
meter.Parent = gui
UIKit.Corner(meter, UDim.new(1, 0))
UIKit.Outline_(meter, 4.5)
local track = Instance.new("Frame")
track.Name = "Track"
track.Size = UDim2.new(1, -16, 1, -16)
track.Position = UDim2.fromOffset(8, 8)
track.BackgroundColor3 = MCOL.Miss[2]
track.ClipsDescendants = true
track.Parent = meter
UIKit.Corner(track, UDim.new(1, 0))
UIKit.Outline_(track, 2.5)
local function bandFrame(name, from, to)
	local f = Instance.new("Frame")
	f.Name = name
	f.BorderSizePixel = 0
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.Position = UDim2.new(0, 0, 1 - to, 0)
	f.Size = UDim2.new(1, 0, to - from, 0)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(MCOL[name][1], MCOL[name][2])
	g.Rotation = 90
	g.Parent = f
	f.Parent = track
	return f
end
UIKit.Corner(bandFrame("Miss", 0, 1), UDim.new(1, 0)) -- Roblox không cắt theo góc bo: dải phủ cả thanh phải tự bo
for _, band in ipairs(ShotTiming.Bands()) do
	bandFrame(band.name, band.from, band.to)
end
local gloss = Instance.new("Frame") -- vệt sáng dọc bên trái thanh
gloss.BorderSizePixel = 0
gloss.BackgroundColor3 = Color3.new(1, 1, 1)
gloss.BackgroundTransparency = 0.72
gloss.Size = UDim2.new(0.2, 0, 1, -24)
gloss.Position = UDim2.new(0.14, 0, 0, 12)
gloss.ZIndex = 2
gloss.Parent = track
UIKit.Corner(gloss, UDim.new(1, 0))
-- nhãn vùng (giữa phần nhìn thấy của mỗi vùng)
do
	local T, Z = Shooting.Target, Shooting.Zones
	local marks = {
		{ "PERFECT", T, Color3.fromHex("8A5A00") },
		{ "GREAT", (T - Z.Great + T - Z.Perfect) / 2, Color3.new(1, 1, 1) },
		{ "GOOD", (T - Z.Good + T - Z.Great) / 2, Color3.new(1, 1, 1) },
		{ "MISS", (T - Z.Bad) / 2, Color3.new(1, 1, 1) },
	}
	for _, m in ipairs(marks) do
		local l = UIKit.Label(track, m[1], { size = UDim2.new(m[1] == "PERFECT" and 0.96 or 0.86, 0, 0, m[1] == "PERFECT" and 17 or 17),
			pos = UDim2.new(0.5, 0, 1 - m[2], 0), anchor = Vector2.new(0.5, 0.5), stroke = 2, z = 4,
			color = m[1] == "PERFECT" and Color3.fromHex("FFF9D6") or Color3.new(1, 1, 1),
			strokeColor = m[1] == "PERFECT" and Color3.fromHex("9C6A00") or UIKit.Outline })
	end
end
local slider = Instance.new("Frame")
slider.Name = "Slider"
slider.AnchorPoint = Vector2.new(0.5, 0.5)
slider.Size = UDim2.new(1.22, 0, 0, 16)
slider.Position = UDim2.new(0.5, 0, 1, 0)
slider.BackgroundColor3 = Color3.new(1, 1, 1)
slider.ZIndex = 6
slider.Parent = meter
UIKit.Corner(slider, UDim.new(1, 0))
UIKit.Outline_(slider, 3)
for _, sx in ipairs({ -1, 1 }) do -- 2 vạch sáng chĩa ra 2 bên con trượt
	for k, dy in ipairs({ -9, 0, 9 }) do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Size = UDim2.fromOffset(k == 2 and 14 or 10, 4)
		ray.Position = UDim2.new(sx > 0 and 1 or 0, sx * 14, 0.5, dy)
		ray.Rotation = sx * dy * 2.2
		ray.BackgroundColor3 = Color3.new(1, 1, 1)
		ray.ZIndex = 6
		ray.Parent = slider
		UIKit.Corner(ray, UDim.new(1, 0))
		UIKit.Outline_(ray, 1.5)
	end
end

-- "TAP TO SHOOT!" dưới thanh, tên rổ + số cú trúng trên thanh
local hint = UIKit.Label(gui, "TAP TO SHOOT!", { size = UDim2.fromOffset(360, 52), anchor = Vector2.new(0.5, 0),
	pos = UDim2.new(0.5, 110, 0.47, METER_H / 2 + 14), stroke = 4, z = 5,
	gradient = { Color3.new(1, 1, 1), Color3.fromHex("EAF2FF") } })
hint.Visible = false
local hintPulse = Instance.new("UIScale")
hintPulse.Parent = hint

local info = UIKit.Label(gui, "", { size = UDim2.fromOffset(340, 30), anchor = Vector2.new(0.5, 1),
	pos = UDim2.new(0.5, 110, 0.47, -METER_H / 2 - 12), stroke = 3, z = 5 })
info.Visible = false

-- Nút SHOOT: quả bóng rổ to góc phải dưới, chữ SHOOT trắng viền đậm
local shootBtn = UIKit.Button(gui, { name = "ShootButton", color = "Orange", size = 156, icon = "ball",
	pos = UDim2.new(1, -28, 1, -36), anchor = Vector2.new(1, 1), radius = UDim.new(1, 0) })
if shootBtn.Icon then
	shootBtn.Icon.Size = UDim2.fromScale(1.02, 1.02)
	shootBtn.Face.BackgroundTransparency = 1 -- ảnh quả bóng đã có viền / bóng riêng
	for _, c in ipairs(shootBtn.Face:GetChildren()) do
		if c:IsA("UIStroke") or c.Name == "Inner" or c.Name == "Gloss" then
			c:Destroy()
		end
	end
	shootBtn.Visual.Shadow.Visible = false
end
UIKit.Label(shootBtn.Face, "SHOOT", { size = UDim2.fromScale(0.86, 0.3), pos = UDim2.fromScale(0.5, 0.52),
	anchor = Vector2.new(0.5, 0.5), stroke = 4, z = 8 })
local shootButton = shootBtn.Button
shootButton.Visible = false
for _, o in ipairs({ meter, info, shootButton }) do
	UIKit.AutoScale(o)
end

---------------------------------------------------------------------------
-- Cutscene sau mỗi cú ném (tham khảo Throw Food For Animals): camera theo bóng → kết quả →
-- cảnh tuyển quân (tỉ lệ "1 in N", tên hiện dần từng chữ, rarity). Server khoá ném lại tới
-- reply.lockUntil (Config/Shooting.Lock); "bấm để tiếp tục" chỉ nhận sau mốc đó.
---------------------------------------------------------------------------
local RARITY_RANK = {}
for i, r in ipairs(Rarities.Order) do
	RARITY_RANK[r] = i
end

local lockUntil = 0 -- giờ server: trước mốc này không được ném lại (server khoá, cutscene đang diễn)

local function serverNow()
	return Workspace:GetServerTimeNow()
end

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function oddsLabel(n)
	for _, l in ipairs(Shooting.OddsLabels) do
		if n >= l.min then
			return l.text
		end
	end
	return nil
end

local function tween(obj, t, props, style)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- Chữ kết quả to (PERFECT! / MISS) cạnh thanh như mockup, kèm "1 in N" nếu tuyển được Baller
local resultHolder = Instance.new("Frame")
resultHolder.BackgroundTransparency = 1
resultHolder.AnchorPoint = Vector2.new(0.5, 0.5)
resultHolder.Position = UDim2.new(0.5, 0, 0.24, 0)
resultHolder.Size = UDim2.fromOffset(560, 150)
resultHolder.Visible = false
resultHolder.ZIndex = 10
resultHolder.Parent = gui
local resultScale = Instance.new("UIScale")
resultScale.Parent = resultHolder
local bigResult = UIKit.Label(resultHolder, "", { size = UDim2.new(1, 0, 0, 96), stroke = 5, z = 11 })
bigResult.Rotation = -4
local bigGrad = Instance.new("UIGradient")
bigGrad.Rotation = 90
bigGrad.Parent = bigResult
local oddsPill = UIKit.Pill(resultHolder, { size = UDim2.fromOffset(190, 40), pos = UDim2.new(0.5, 0, 0, 104),
	anchor = Vector2.new(0.5, 0), text = "", stroke = 2.5 })
oddsPill.Rotation = -4

local function showBigResult(result, odds)
	bigResult.Text = result == "Miss" and "MISS" or string.upper(result) .. "!"
	local c = RESULT_COLOR[result] or Color3.new(1, 1, 1)
	bigResult.TextColor3 = Color3.new(1, 1, 1)
	bigGrad.Color = ColorSequence.new(c:Lerp(Color3.new(1, 1, 1), 0.55), c)
	oddsPill.Visible = odds ~= nil
	if odds then
		oddsPill.Text.Text = "1 in " .. commas(odds)
	end
	resultHolder.Visible = true
	for _, d in ipairs(resultHolder:GetDescendants()) do
		if d:IsA("TextLabel") then
			d.TextTransparency = 0
		end
	end
	oddsPill.BackgroundTransparency = 0.25
	resultScale.Scale = 0.4 * UIKit.ScreenScale()
	tween(resultScale, 0.28, { Scale = UIKit.ScreenScale() }, Enum.EasingStyle.Back)
	task.delay(0.8, function() -- tắt trước khi cảnh tuyển quân hiện ra
		for _, d in ipairs(resultHolder:GetDescendants()) do
			if d:IsA("TextLabel") then
				tween(d, 0.25, { TextTransparency = 1 })
			end
		end
		tween(oddsPill, 0.25, { BackgroundTransparency = 1 }).Completed:Wait()
		resultHolder.Visible = false
	end)
end

-- tên che bằng "_" rồi mở dần từng chữ theo thứ tự ngẫu nhiên
local function typewriter(lbl, name, duration)
	local chars = {}
	local hidden = {}
	for i = 1, #name do
		local c = name:sub(i, i)
		chars[i] = c
		if c:match("%w") then
			hidden[#hidden + 1] = i
		end
	end
	local shown = {}
	local function render()
		local t = {}
		for i, c in ipairs(chars) do
			t[i] = (shown[i] or not c:match("%w")) and c or "_"
		end
		lbl.Text = table.concat(t)
	end
	render()
	local rng = Random.new()
	for k = #hidden, 2, -1 do
		local j = rng:NextInteger(1, k)
		hidden[k], hidden[j] = hidden[j], hidden[k]
	end
	local step = duration / math.max(#hidden, 1)
	for _, i in ipairs(hidden) do
		task.wait(step)
		shown[i] = true
		render()
	end
end

local function playReveal(recruit)
	local rank = RARITY_RANK[recruit.rarity] or 1
	local color = Rarities.Data[recruit.rarity].Color
	local root = Instance.new("TextButton") -- bấm bất kỳ đâu để tiếp tục
	root.Name = "RecruitReveal"
	root.AutoButtonColor = false
	root.Text = ""
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundColor3 = Color3.fromRGB(8, 8, 16)
	root.BackgroundTransparency = 1
	root.ZIndex = 20
	root.Parent = gui
	tween(root, 0.3, { BackgroundTransparency = 0.28 })

	-- quả cầu sáng nhịp đập: trắng → đổi sang màu rarity (hồi hộp lâu hơn khi hiếm hơn)
	local orb = Instance.new("Frame")
	orb.AnchorPoint = Vector2.new(0.5, 0.5)
	orb.Position = UDim2.fromScale(0.5, 0.46)
	orb.Size = UDim2.fromOffset(40, 40)
	orb.BackgroundColor3 = Color3.new(1, 1, 1)
	orb.BackgroundTransparency = 0.35
	orb.Parent = root
	corner(orb, 0.5)
	local scouting = label(root, "SCOUTING...", UDim2.new(0, 360, 0, 40), UDim2.new(0.5, 0, 0.62, 0),
		Color3.fromRGB(220, 225, 240), Vector2.new(0.5, 0.5))
	local suspense = 0.5 + 0.25 * rank -- Common 0.75s .. Divine 2.5s
	local beats = math.max(2, math.floor(suspense / 0.32))
	for b = 1, beats do
		if rank >= 3 and b > beats / 2 then
			orb.BackgroundColor3 = color
		end
		tween(orb, 0.16, { Size = UDim2.fromOffset(150, 150) }, Enum.EasingStyle.Back)
		task.wait(0.16)
		tween(orb, 0.16, { Size = UDim2.fromOffset(110, 110) })
		task.wait(suspense / beats - 0.16)
	end
	scouting:Destroy()
	orb.BackgroundColor3 = color
	tween(orb, 0.35, { Size = UDim2.fromOffset(900, 900), BackgroundTransparency = 0.82 })
	if rank >= 5 then -- Legendary+: chớp sáng toàn màn hình
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.1
		flash.Parent = root
		tween(flash, 0.7, { BackgroundTransparency = 1 })
		task.delay(0.75, function()
			flash:Destroy()
		end)
	end

	-- tỉ lệ
	if recruit.odds then
		local tag = oddsLabel(recruit.rarityOdds or 1)
		if tag then
			label(root, tag, UDim2.new(0, 520, 0, 44), UDim2.new(0.5, 0, 0.17, 0), color, Vector2.new(0.5, 0.5))
		end
		local odds = label(root, "1 in " .. commas(recruit.odds), UDim2.new(0, 200, 0, 34),
			UDim2.new(0.5, 0, 0.26, 0), Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
		tween(odds, 0.25, { Size = UDim2.new(0, 420, 0, 70) }, Enum.EasingStyle.Back)
	end

	-- tên hiện dần + rarity + nhóm
	local nameLbl = label(root, "", UDim2.new(0, 640, 0, 64), UDim2.new(0.5, 0, 0.46, 0), Color3.new(1, 1, 1),
		Vector2.new(0.5, 0.5))
	typewriter(nameLbl, string.upper(recruit.name), 0.7 + 0.12 * rank)
	local rar = label(root, string.upper(recruit.rarity), UDim2.new(0, 160, 0, 22), UDim2.new(0.5, 0, 0.56, 0), color,
		Vector2.new(0.5, 0.5))
	tween(rar, 0.25, { Size = UDim2.new(0, 360, 0, 44) }, Enum.EasingStyle.Back)
	label(root, (recruit.group or "") .. "  ·  added to your Ballers", UDim2.new(0, 460, 0, 26),
		UDim2.new(0.5, 0, 0.63, 0), Color3.fromRGB(200, 205, 220), Vector2.new(0.5, 0.5))

	-- chờ hết khoá của server rồi mới cho "bấm để tiếp tục"; tự đóng sau 2.5s nữa
	while serverNow() < lockUntil do
		task.wait(0.05)
	end
	local hintLbl = label(root, "tap to continue", UDim2.new(0, 300, 0, 30), UDim2.new(0.5, 0, 0.86, 0),
		Color3.fromRGB(230, 230, 240), Vector2.new(0.5, 0.5))
	local done = false
	root.MouseButton1Click:Connect(function()
		done = true
	end)
	local untilT = os.clock() + 2.5
	while not done and os.clock() < untilT do
		hintLbl.TextTransparency = 0.35 + 0.35 * math.sin(os.clock() * 6)
		task.wait()
	end
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") then
			tween(d, 0.2, { TextTransparency = 1 })
		elseif d:IsA("Frame") then
			tween(d, 0.2, { BackgroundTransparency = 1 })
		end
	end
	tween(root, 0.25, { BackgroundTransparency = 1 }).Completed:Wait()
	root:Destroy()
end

-- Chữ ở 1/3 dưới màn hình cho cảnh cuối của RecruitCutscene (Baller quay lại nhìn máy quay):
-- nhãn may mắn · "1 in N" · tên hiện dần · rarity + nhóm · "tap to continue" (chỉ sau khi server hết khoá)
local function playCaption(recruit, onDone)
	local rank = RARITY_RANK[recruit.rarity] or 1
	local color = Rarities.Data[recruit.rarity].Color
	local root = Instance.new("TextButton") -- bấm bất kỳ đâu để tiếp tục
	root.Name = "RecruitCaption"
	root.AutoButtonColor = false
	root.Text = ""
	root.BackgroundTransparency = 1
	root.Size = UDim2.fromScale(1, 1)
	root.ZIndex = 20
	root.Parent = gui
	local y, CX = 0.4, 0.68 -- cột chữ bên phải; Baller đứng ở 1/3 trái khung hình
	if recruit.odds then
		local tag = oddsLabel(recruit.rarityOdds or 1)
		if tag then
			label(root, tag, UDim2.new(0, 520, 0, 40), UDim2.new(CX, 0, y, 0), color, Vector2.new(0.5, 0.5))
		end
		local odds = label(root, "1 in " .. commas(recruit.odds), UDim2.new(0, 160, 0, 26), UDim2.new(CX, 0, y + 0.065, 0),
			Color3.new(1, 1, 1), Vector2.new(0.5, 0.5))
		tween(odds, 0.25, { Size = UDim2.new(0, 340, 0, 54) }, Enum.EasingStyle.Back)
	end
	local nameLbl = label(root, "", UDim2.new(0, 560, 0, 66), UDim2.new(CX, 0, y + 0.15, 0), Color3.new(1, 1, 1),
		Vector2.new(0.5, 0.5))
	typewriter(nameLbl, string.upper(recruit.name), 0.6 + 0.1 * rank)
	local rar = label(root, string.upper(recruit.rarity) .. "  ·  " .. (recruit.group or ""), UDim2.new(0, 200, 0, 20),
		UDim2.new(CX, 0, y + 0.225, 0), color, Vector2.new(0.5, 0.5))
	tween(rar, 0.25, { Size = UDim2.new(0, 460, 0, 36) }, Enum.EasingStyle.Back)
	if rank >= 5 then -- Legendary+: chớp sáng màu rarity
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = color
		flash.BackgroundTransparency = 0.25
		flash.Parent = root
		tween(flash, 0.6, { BackgroundTransparency = 1 })
	end
	while serverNow() < lockUntil do
		task.wait(0.05)
	end
	local hintLbl = label(root, "tap to continue", UDim2.new(0, 280, 0, 26), UDim2.new(CX, 0, 0.84, 0),
		Color3.fromRGB(230, 230, 240), Vector2.new(0.5, 0.5))
	hintLbl.ZIndex = 2
	local done = false
	root.MouseButton1Click:Connect(function()
		done = true
	end)
	local untilT = os.clock() + 2.5
	while not done and os.clock() < untilT do
		hintLbl.TextTransparency = 0.35 + 0.35 * math.sin(os.clock() * 6)
		task.wait()
	end
	onDone()
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") then
			tween(d, 0.2, { TextTransparency = 1 })
		end
	end
	task.delay(0.3, function()
		root:Destroy()
	end)
end

-- Camera: (1) ngang người, góc thấp, thấy rõ tay dắt bóng qua háng trong lúc combo (Shooting.ComboTime)
-- (2) cắt ra sau lưng, lướt theo bóng tới gần rổ
local function cutsceneCamera(hrp, rimPos)
	local cam = Workspace.CurrentCamera
	local flat = Vector3.new(rimPos.X - hrp.Position.X, 0, rimPos.Z - hrp.Position.Z)
	local dir = flat.Magnitude > 0.1 and flat.Unit or Vector3.new(0, 0, -1)
	local side = dir:Cross(Vector3.new(0, 1, 0))
	local p = hrp.Position
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = CFrame.lookAt(p + side * 8 + dir * 3.5 + Vector3.new(0, 1.2, 0), p + dir * 0.8 - Vector3.new(0, 0.6, 0))
	-- lùi nhẹ + nâng dần để lúc bật nhảy vẫn thấy trọn người và tay ném
	tween(cam, Shooting.ComboTime + 0.3, { CFrame = CFrame.lookAt(p + side * 8.5 + dir * 2.5 + Vector3.new(0, 2, 0),
		p + dir * 0.8 + Vector3.new(0, 1.2, 0)) }, Enum.EasingStyle.Sine)
	-- cắt sau khi bóng đã rời tay ~0.3s (thấy trọn cú nhả bóng + follow-through), rồi theo bóng tới rổ
	task.delay(Shooting.ComboTime + 0.3, function()
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			return
		end
		cam.CFrame = CFrame.lookAt(p - dir * 13 + side * 6 + Vector3.new(0, 6, 0), p:Lerp(rimPos, 0.55))
		tween(cam, 0.85, { CFrame = CFrame.lookAt(rimPos - dir * 10 + side * 5 + Vector3.new(0, 1, 0), rimPos) },
			Enum.EasingStyle.Sine)
	end)
	return cam
end

---------------------------------------------------------------------------
-- Logic ném
---------------------------------------------------------------------------
local session = nil -- { id, start }
local busy = false
local inCutscene = false

local function myPlot()
	for _, p in ipairs(plotsFolder:GetChildren()) do
		if p:GetAttribute("OwnerUserId") == player.UserId then
			return p
		end
	end
end

local function spotPos()
	local plot = myPlot()
	local spots = plot and plot:FindFirstChild("ThrowSpots")
	local spot = spots and spots:FindFirstChild("Spot_" .. Shooting.SpotIndex)
	return spot and spot.Position
end

local function inZone()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local pos = spotPos()
	if not (hrp and pos) then
		return false
	end
	return Vector3.new(hrp.Position.X - pos.X, 0, hrp.Position.Z - pos.Z).Magnitude <= Shooting.SpotRadius
end

local function setVisible(v)
	meter.Visible = v
	hint.Visible = v
	info.Visible = v
	shootButton.Visible = v
end

local function updateInfo()
	local ls = player:FindFirstChild("leaderstats")
	local makes = ls and ls:FindFirstChild("Makes") and ls.Makes.Value or 0
	local hoop = Hoops.ByTier[1] -- tầng rổ hiển thị; nâng rổ làm ở giai đoạn 4
	info.Text = ("%s  ·  Makes %d"):format(hoop.name, makes)
end

local function runCutscene(reply)
	inCutscene = true
	script:SetAttribute("InCutscene", true)
	setVisible(false)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local plot = myPlot()
	local hoop = plot and plot:FindFirstChild("Hoop")
	local rim = hoop and hoop:FindFirstChild("Rim")
	local oldSpeed = hum and hum.WalkSpeed
	local cam
	local ok, err = pcall(function()
		if hum then
			hum.WalkSpeed = 0 -- đứng yên xem cú ném
		end
		if hrp and rim then
			cam = cutsceneCamera(hrp, rim.Position)
		end
		task.wait(Shooting.ComboTime + 1.25) -- avatar dắt bóng + bóng bay tới rổ (ShotVisualizer)
		showBigResult(reply.result, reply.recruit and reply.recruit.odds)
		if reply.recruit then
			task.wait(0.5)
			-- cảnh tuyển quân điện ảnh (RecruitCutscene); lỗi / thiếu rổ → thẻ reveal cũ
			local done, revealed = false, false
			RecruitCutscene.Play(reply.recruit, plot, {
				onReveal = function()
					revealed = true
					playCaption(reply.recruit, function()
						done = true
					end)
				end,
				isDone = function()
					return done
				end,
			})
			if not revealed then
				playReveal(reply.recruit)
			end
		else
			while serverNow() < lockUntil do
				task.wait(0.05)
			end
		end
	end)
	if not ok then
		warn("[Shooting] cutscene: " .. tostring(err))
	end
	if hum and hum.Parent and oldSpeed then
		hum.WalkSpeed = oldSpeed
	end
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		if hum and hum.Parent then
			cam.CameraSubject = hum
		end
	end
	inCutscene = false
	script:SetAttribute("InCutscene", nil)
end

local function tryBegin()
	if busy or session or inCutscene or serverNow() < lockUntil then
		return
	end
	busy = true
	local ok, s = pcall(function()
		return beginShot:InvokeServer()
	end)
	busy = false
	if ok and type(s) == "table" then
		session = s
		script:SetAttribute("SessionStart", s.start) -- cho công cụ thử đọc
	else
		lockUntil = serverNow() + 0.5 -- bị từ chối (lệch giờ / ra khỏi vòng): thử lại sau
	end
end

local function release()
	if not session or busy or inCutscene then
		return
	end
	local s = session
	session = nil
	script:SetAttribute("SessionStart", nil)
	busy = true
	local t = Workspace:GetServerTimeNow()
	local ok, reply = pcall(function()
		return releaseShot:InvokeServer(s.id, t)
	end)
	busy = false
	if not (ok and type(reply) == "table" and reply.ok) then
		-- bị từ chối (hết hạn, ra khỏi vòng...): ghi lý do, không giữ kết quả cũ
		lockUntil = serverNow() + Shooting.Cooldown
		script:SetAttribute("LastResult", "rejected:" .. tostring(ok and type(reply) == "table" and reply.reason or reply))
		script:SetAttribute("LastRecruit", "")
		return
	end
	lockUntil = reply.lockUntil or (serverNow() + Shooting.Cooldown)
	script:SetAttribute("LastResult", reply.result)
	script:SetAttribute("LastRecruit", reply.recruit and (reply.recruit.name .. " (" .. reply.recruit.rarity .. ")") or "")
	-- hiện vị trí server đã tính trên thanh (thanh ẩn ngay sau đó vì cutscene)
	slider.Position = UDim2.new(0.5, 0, 1 - (reply.position or 0), 0)
	updateInfo()
	task.spawn(runCutscene, reply)
end

shootButton.MouseButton1Click:Connect(release)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not meter.Visible then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
		or input.KeyCode == Enum.KeyCode.Space
		or input.KeyCode == Enum.KeyCode.ButtonR2 then
		release()
	end
end)

RunService.RenderStepped:Connect(function()
	if inCutscene then
		return
	end
	local active = inZone()
	setVisible(active)
	if not active then
		session = nil
		return
	end
	if not session then
		task.spawn(tryBegin)
		updateInfo()
		return
	end
	local elapsed = Workspace:GetServerTimeNow() - session.start
	if elapsed > Shooting.RenewAfter then
		session = nil -- phiên sắp hết hạn: xin phiên mới ở khung hình sau
		script:SetAttribute("SessionStart", nil)
		return
	end
	slider.Position = UDim2.new(0.5, 0, 1 - ShotTiming.Position(elapsed), 0)
	hintPulse.Scale = UIKit.ScreenScale() * (1 + 0.06 * math.sin(os.clock() * 7))
end)

-- Công cụ thử (tools/DevShoot.lua) gọi qua BindableFunction này để "bấm" thả đúng đường như người chơi
local devRelease = Instance.new("BindableFunction")
devRelease.Name = "DevRelease"
devRelease.OnInvoke = function()
	release()
	return true
end
devRelease.Parent = script
