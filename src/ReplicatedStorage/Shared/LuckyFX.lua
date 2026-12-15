--[[
	LuckyFX (client): hiệu ứng UI hub v6 khi tuyển được Baller hiếm (docs/ui/hub_v6, owner duyệt 2026-12-07).
	Art: icon GPT nền magenta đã tách (docs/ui/hub_v6/{drops,frames,fx}) -> rbxasset://hustle/ui/v6/<tên>.png trong Studio
	(chép bằng tools/art/install_ui_v6.py). Game thật cần upload ảnh lên Roblox (owner OK) rồi điền id vào UIKit.

	LuckyFX.Reveal(gui, recruit, opts) -> không chặn; tự tắt sau opts.hold giây (mặc định 3.2)
	  recruit = { name, rarity, odds, ... } (sự kiện Recruited)
	  opts.portrait(viewport) -> dựng mặt nhân vật vào ViewportFrame (tuỳ chọn)
	LuckyFX.Rain(gui, rarity) -> mưa vật phẩm may mắn rơi từ trên xuống theo rarity (không chặn)
	LuckyFX.DropsFor(rarity) -> danh sách tên drop
]]

local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Rarities = require(script.Parent.Config.Rarities)
local UIKit = require(script.Parent.UIKit)

local LuckyFX = {}

local function v6(name)
	return UIKit.Icon("v6/" .. name)
end
LuckyFX.Image = v6

-- khung lục giác + vật phẩm rơi theo rarity (Common/Uncommon không có mưa)
local FRAME = { Common = "hex_silver", Uncommon = "hex_green", Rare = "hex_blue", Epic = "hex_purple",
	Legendary = "hex_gold", Mythic = "hex_red", Secret = "hex_purple", Divine = "hex_gold" }
local DROPS = {
	Rare = { list = { "clover" }, count = 14 },
	Epic = { list = { "gem", "star" }, count = 22 },
	Legendary = { list = { "star", "coin", "clover" }, count = 32 },
	Mythic = { list = { "clover", "coin", "cash" }, count = 42 },
	Secret = { list = { "heart", "rainbow_orb", "gem" }, count = 50 },
	Divine = { list = { "rainbow_orb", "star", "coin", "clover" }, count = 60 },
}
local RANK = {}
for i, r in ipairs(Rarities.Order) do
	RANK[r] = i
end

function LuckyFX.DropsFor(rarity)
	local d = DROPS[rarity]
	return d and d.list or {}
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function image(parent, name, props)
	local id = v6(name)
	if not id then
		return nil
	end
	local o = Instance.new("ImageLabel")
	o.Name = name
	o.BackgroundTransparency = 1
	o.Image = id
	o.ScaleType = Enum.ScaleType.Fit
	o.AnchorPoint = Vector2.new(0.5, 0.5)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function shortOdds(n)
	n = tonumber(n) or 0
	if n >= 1e9 then
		return string.format("%.3gB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.3gM", n / 1e6)
	elseif n >= 1e4 then
		return string.format("%.3gK", n / 1e3)
	end
	return commas(n)
end
LuckyFX.ShortOdds = shortOdds

---------------------------------------------------------------------------
-- Reveal: khung lục giác giữa trên màn hình, tia sáng xoay, "1 in N", tên
---------------------------------------------------------------------------
function LuckyFX.Reveal(gui, recruit, opts)
	opts = opts or {}
	local color = Rarities.Data[recruit.rarity] and Rarities.Data[recruit.rarity].Color or Color3.new(1, 1, 1)
	local rank = RANK[recruit.rarity] or 1
	local root = Instance.new("Frame")
	root.Name = "LuckyReveal"
	root.BackgroundTransparency = 1
	root.AnchorPoint = Vector2.new(0.5, 0)
	root.Position = UDim2.new(0.5, 0, 0, 150) -- dưới hàng nút Hub / Home / Shop
	root.Size = UDim2.fromOffset(420, 360)
	root.ZIndex = 30
	root.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Scale = 0.2
	scale.Parent = root
	local full = UIKit.ScreenScale() -- màn hình nhỏ: thu cả cụm

	local cx, cy = 0.5, 0.48
	local rays = image(root, "rays", { Position = UDim2.fromScale(cx, cy), Size = UDim2.fromOffset(430, 430), ImageColor3 = color,
		ImageTransparency = 0.15, ZIndex = 30 })
	local glow = image(root, "glow", { Position = UDim2.fromScale(cx, cy), Size = UDim2.fromOffset(330, 330), ImageColor3 = color,
		ImageTransparency = 0.25, ZIndex = 31 })
	-- mặt nhân vật trong lòng lục giác
	local vp = Instance.new("ViewportFrame")
	vp.Name = "Portrait"
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromScale(cx, cy)
	vp.Size = UDim2.fromOffset(150, 150)
	vp.BackgroundColor3 = Color3.new(1, 1, 1)
	vp.Ambient = Color3.fromRGB(200, 200, 210)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.ZIndex = 32
	vp.Parent = root
	UIKit.Corner(vp, UDim.new(0.3, 0))
	local bg = Instance.new("UIGradient")
	bg.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.45), color:Lerp(Color3.new(0, 0, 0), 0.25))
	bg.Rotation = 90
	bg.Parent = vp
	task.spawn(function()
		if opts.portrait then
			local ok, err = pcall(opts.portrait, vp)
			if not ok then
				warn("[LuckyFX] portrait: " .. tostring(err))
			end
		end
		-- chưa có model 3D (vd. chưa import template) -> chữ cái đầu tên
		if vp.Parent and #vp:GetChildren() <= 2 then
			UIKit.Label(vp, string.upper(string.sub(recruit.name or "?", 1, 1)), { size = UDim2.fromScale(0.62, 0.62),
				pos = UDim2.fromScale(0.5, 0.5), anchor = Vector2.new(0.5, 0.5), stroke = 4, z = 33 })
		end
	end)
	local rainbow
	local frame = image(root, FRAME[recruit.rarity] or "hex_silver", { Position = UDim2.fromScale(cx, cy), Size = UDim2.fromOffset(250, 250), ZIndex = 33 })
	if frame and (recruit.rarity == "Secret" or recruit.rarity == "Divine") then
		local g = Instance.new("UIGradient") -- viền cầu vồng cho 2 bậc cao nhất
		g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)), ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 80)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(90, 220, 255)), ColorSequenceKeypoint.new(1, Color3.fromRGB(220, 110, 255)) })
		g.Parent = frame
		rainbow = g -- xoay trong vòng RenderStepped bên dưới (ngắt cùng lúc huỷ khung)
	end
	if recruit.odds then
		local odds = UIKit.Label(root, "1 in " .. shortOdds(recruit.odds), { size = UDim2.fromOffset(380, 56), pos = UDim2.fromScale(0.5, 0.05),
			anchor = Vector2.new(0.5, 0.5), color = Color3.fromRGB(255, 70, 70), stroke = 3.5, z = 36 })
		odds.Rotation = -4
	end
	local name = UIKit.Label(root, recruit.rarity .. " " .. recruit.name, { size = UDim2.fromOffset(420, 50), pos = UDim2.fromScale(0.5, 0.93),
		anchor = Vector2.new(0.5, 0.5), stroke = 3.5, z = 36 })
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new(Color3.new(1, 1, 1), color:Lerp(Color3.new(1, 1, 1), 0.35))
	grad.Rotation = 90
	grad.Parent = name
	-- lấp lánh quanh khung
	for i = 1, math.min(2 + rank, 8) do
		local a = math.rad(i * 360 / math.min(2 + rank, 8) + 20)
		local s = image(root, "sparkle", { Position = UDim2.new(cx, math.cos(a) * 150, cy, math.sin(a) * 140), Size = UDim2.fromOffset(28, 28),
			ImageTransparency = 1, ZIndex = 35 })
		if s then
			task.delay(0.15 * i, function()
				tween(s, 0.25, { ImageTransparency = 0, Size = UDim2.fromOffset(42, 42) }, Enum.EasingStyle.Back)
			end)
		end
	end

	tween(scale, 0.45, { Scale = full }, Enum.EasingStyle.Back)
	local spin = RunService.RenderStepped:Connect(function(dt)
		if rays then
			rays.Rotation = (rays.Rotation + dt * 25) % 360
		end
		if glow then
			glow.ImageTransparency = 0.3 + 0.12 * math.sin(os.clock() * 4)
		end
		if rainbow then
			rainbow.Rotation = (rainbow.Rotation + dt * 180) % 360
		end
	end)
	task.delay(opts.hold or 3.2, function()
		tween(scale, 0.3, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In).Completed:Wait()
		spin:Disconnect()
		root:Destroy()
	end)
	return root
end

---------------------------------------------------------------------------
-- Rain: vật phẩm rơi từ mép trên, lắc ngang + xoay, mờ dần ở 3/4 màn hình
---------------------------------------------------------------------------
function LuckyFX.Rain(gui, rarity, count)
	local d = DROPS[rarity]
	if not d then
		return
	end
	local layer = Instance.new("Frame")
	layer.Name = "LuckyRain"
	layer.BackgroundTransparency = 1
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 25
	layer.Parent = gui
	local rng = Random.new()
	local n = count or d.count
	local spread = 1.6 + n / 30 -- giây rải hết số vật phẩm
	for i = 1, n do
		task.delay(rng:NextNumber(0, spread), function()
			if not layer.Parent then
				return
			end
			local name = d.list[rng:NextInteger(1, #d.list)]
			local size = rng:NextInteger(38, 72)
			local x = rng:NextNumber(0.03, 0.97)
			local o = image(layer, name, { Position = UDim2.new(x, 0, 0, -size), Size = UDim2.fromOffset(size, size),
				Rotation = rng:NextNumber(-30, 30), ZIndex = 25 })
			if not o then
				return
			end
			local fall = rng:NextNumber(1.6, 2.6)
			local drift = rng:NextNumber(-0.06, 0.06)
			tween(o, fall, { Position = UDim2.new(x + drift, 0, rng:NextNumber(0.72, 0.95), 0), Rotation = o.Rotation + rng:NextNumber(-160, 160) },
				Enum.EasingStyle.Sine, Enum.EasingDirection.In)
			task.delay(fall * 0.7, function()
				tween(o, fall * 0.3, { ImageTransparency = 1 })
			end)
			task.delay(fall + 0.05, function()
				o:Destroy()
			end)
		end)
	end
	task.delay(spread + 3, function()
		layer:Destroy()
	end)
	return layer
end

return LuckyFX
