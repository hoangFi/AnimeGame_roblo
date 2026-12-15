--[[
	UIKit — bộ giao diện dùng chung theo mockup docs/ui/hud_gpt_concept_v1.png và spec
	docs/reference/npc_hair_ui/gpt_hair_ui_spec.md mục B (nút simulator: bóng cứng, viền đậm, gradient dọc,
	viền trong sáng, gloss, icon, chữ FredokaOne viền, badge; hiệu ứng tween UIScale, không đổi Size).

	UIKit.Icon(name) -> image id (rbxassetid sau khi upload, hoặc rbxasset://hustle/ui/<name>.png trong Studio) | nil
	UIKit.Button(parent, opts) -> { Button, Visual, Label, Icon, SetBadge(n) }
	UIKit.Pill(parent, opts) -> Frame (khung bo tròn nền tối mờ, có chữ)
	UIKit.Label(parent, text, opts) -> TextLabel (FredokaOne + viền)
	UIKit.Press(button, visual) -> gắn hiệu ứng hover / nhấn / thả
	UIKit.Bump(visual, scale)   -> nảy 1 lần
]]

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UIKit = {}

-- Bảng màu nút (trên / dưới / bóng / sáng) — spec mục B
UIKit.Colors = {
	Green = { top = Color3.fromHex("A4F45B"), bottom = Color3.fromHex("32B52D"), shadow = Color3.fromHex("176322"), hi = Color3.fromHex("D2FF9C") },
	Blue = { top = Color3.fromHex("62DCFF"), bottom = Color3.fromHex("1972DF"), shadow = Color3.fromHex("153F87"), hi = Color3.fromHex("ABEBFF") },
	Orange = { top = Color3.fromHex("FFD05B"), bottom = Color3.fromHex("FF7919"), shadow = Color3.fromHex("A63D10"), hi = Color3.fromHex("FFF0A1") },
	Purple = { top = Color3.fromHex("DA9BFF"), bottom = Color3.fromHex("8436DC"), shadow = Color3.fromHex("49208B"), hi = Color3.fromHex("F0CCFF") },
	Red = { top = Color3.fromHex("FF8585"), bottom = Color3.fromHex("E8323D"), shadow = Color3.fromHex("8D1928"), hi = Color3.fromHex("FFBFC1") },
	Gold = { top = Color3.fromHex("FFF18A"), bottom = Color3.fromHex("EAA41A"), shadow = Color3.fromHex("926018"), hi = Color3.fromHex("FFF9C8") },
	Pink = { top = Color3.fromHex("FF9CDB"), bottom = Color3.fromHex("E4389F"), shadow = Color3.fromHex("8A1E63"), hi = Color3.fromHex("FFD3F0") },
	Cyan = { top = Color3.fromHex("7BF2FF"), bottom = Color3.fromHex("14A9D8"), shadow = Color3.fromHex("0F5E85"), hi = Color3.fromHex("C2FBFF") },
	Gray = { top = Color3.fromHex("EEF2F8"), bottom = Color3.fromHex("B7C2D3"), shadow = Color3.fromHex("6F7B90"), hi = Color3.fromHex("FFFFFF") },
}
UIKit.Outline = Color3.fromHex("172033")
UIKit.Font = Enum.Font.FredokaOne

-- Icon do ChatGPT vẽ (docs/ui/icons/), upload xong điền id vào IconIds
local IconIds = {}
function UIKit.Icon(name)
	if IconIds[name] then
		return "rbxassetid://" .. IconIds[name]
	end
	if RunService:IsStudio() then
		return "rbxasset://hustle/ui/" .. name .. ".png"
	end
	return nil
end

local function corner(obj, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = r or UDim.new(0, 16)
	c.Parent = obj
	return c
end
UIKit.Corner = corner

local function outline(obj, thickness, color)
	local s = Instance.new("UIStroke")
	s.Thickness = thickness or 3.5
	s.Color = color or UIKit.Outline
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = obj
	return s
end
UIKit.Outline_ = outline

function UIKit.Label(parent, text, opts)
	opts = opts or {}
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = UIKit.Font
	t.TextScaled = true
	t.Text = text or ""
	t.TextColor3 = opts.color or Color3.new(1, 1, 1)
	t.Size = opts.size or UDim2.fromScale(1, 1)
	t.Position = opts.pos or UDim2.new()
	t.AnchorPoint = opts.anchor or Vector2.new()
	t.TextXAlignment = opts.align or Enum.TextXAlignment.Center
	t.ZIndex = opts.z or 3
	local st = Instance.new("UIStroke")
	st.Thickness = opts.stroke or 2.5
	st.Color = opts.strokeColor or UIKit.Outline
	st.LineJoinMode = Enum.LineJoinMode.Round
	st.Parent = t
	if opts.gradient then
		local g = Instance.new("UIGradient")
		g.Color = ColorSequence.new(opts.gradient[1], opts.gradient[2])
		g.Rotation = 90
		g.Parent = t
	end
	t.Parent = parent
	return t
end

-- Mặt nút: bóng cứng lệch xuống, mặt gradient, viền đậm, viền trong sáng, gloss nửa trên
local function face(parent, pal, radius, z)
	local shadow = Instance.new("Frame")
	shadow.Name = "Shadow"
	shadow.Size = UDim2.fromScale(1, 1)
	shadow.Position = UDim2.fromOffset(0, 5)
	shadow.BackgroundColor3 = pal.shadow
	shadow.ZIndex = z
	shadow.Parent = parent
	corner(shadow, radius)
	outline(shadow, 3.5)
	local f = Instance.new("Frame")
	f.Name = "Face"
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.ZIndex = z + 1
	f.Parent = parent
	corner(f, radius)
	outline(f, 3.5)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(pal.top, pal.bottom)
	g.Rotation = 90
	g.Parent = f
	local inner = Instance.new("Frame")
	inner.Name = "Inner"
	inner.BackgroundTransparency = 1
	inner.Size = UDim2.new(1, -6, 1, -6)
	inner.Position = UDim2.fromOffset(3, 3)
	inner.ZIndex = z + 2
	inner.Parent = f
	corner(inner, radius)
	local is = outline(inner, 1.8, pal.hi)
	is.Transparency = 0.35
	local gloss = Instance.new("Frame")
	gloss.Name = "Gloss"
	gloss.BackgroundColor3 = Color3.new(1, 1, 1)
	gloss.BackgroundTransparency = 0.78
	gloss.Size = UDim2.new(1, -10, 0.38, 0)
	gloss.Position = UDim2.fromOffset(5, 4)
	gloss.ZIndex = z + 2
	gloss.Parent = f
	corner(gloss, radius)
	return f
end
UIKit.Face = face

function UIKit.Press(button, visual)
	local scale = visual:FindFirstChild("PressScale") or Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = visual
	local function to(s, t, style)
		TweenService:Create(scale, TweenInfo.new(t, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = s }):Play()
	end
	button.MouseEnter:Connect(function()
		to(1.06, 0.12)
	end)
	button.MouseLeave:Connect(function()
		to(1, 0.12)
	end)
	button.MouseButton1Down:Connect(function()
		to(0.92, 0.065)
	end)
	button.MouseButton1Up:Connect(function()
		to(1, 0.18, Enum.EasingStyle.Back)
	end)
	return scale
end

-- Co giãn theo màn hình cho từng phần HUD (không gắn UIScale vào ScreenGui: sẽ làm lệch vị trí / overlay toàn màn hình)
local scaled = {}
local function screenScale()
	local cam = workspace.CurrentCamera
	local v = cam and cam.ViewportSize or Vector2.new(1600, 900)
	return math.clamp(math.min(v.X / 1600, v.Y / 900), 0.62, 1.15)
end
UIKit.ScreenScale = screenScale

function UIKit.AutoScale(obj)
	local s = Instance.new("UIScale")
	s.Name = "ScreenScale"
	s.Scale = screenScale()
	s.Parent = obj
	table.insert(scaled, s)
	if #scaled == 1 then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			local k = screenScale()
			for _, x in ipairs(scaled) do
				x.Scale = k
			end
		end)
	end
	return s
end

function UIKit.Bump(visual, s)
	local scale = visual:FindFirstChild("PressScale") or Instance.new("UIScale")
	scale.Name = "PressScale"
	scale.Parent = visual
	local up = TweenService:Create(scale, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = s or 1.1 })
	up:Play()
	up.Completed:Once(function()
		TweenService:Create(scale, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	end)
end

-- Nút simulator vuông: icon + chữ dưới + badge góc phải trên
-- opts: color ("Blue"...), size (px), text, icon (tên icon), pos, anchor, radius
function UIKit.Button(parent, opts)
	local pal = UIKit.Colors[opts.color or "Blue"]
	local size = opts.size or 96
	local b = Instance.new("TextButton")
	b.Name = opts.name or "Button"
	b.Text = ""
	b.AutoButtonColor = false
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromOffset(size, size)
	b.Position = opts.pos or UDim2.new()
	b.AnchorPoint = opts.anchor or Vector2.new()
	b.Parent = parent
	local visual = Instance.new("Frame")
	visual.Name = "Visual"
	visual.BackgroundTransparency = 1
	visual.Size = UDim2.fromScale(1, 1)
	visual.Parent = b
	local f = face(visual, pal, opts.radius or UDim.new(0, 18), 2)
	local icon
	local id = opts.icon and UIKit.Icon(opts.icon)
	if id then
		icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Image = id
		icon.ScaleType = Enum.ScaleType.Fit
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.fromScale(0.5, opts.text and 0.4 or 0.5)
		icon.Size = UDim2.fromScale(opts.text and 0.62 or 0.8, opts.text and 0.62 or 0.8)
		icon.ZIndex = 6
		icon.Parent = f
	end
	local label
	if opts.text then
		label = UIKit.Label(f, opts.text, {
			size = id and UDim2.fromScale(0.9, 0.28) or UDim2.fromScale(0.86, 0.5),
			pos = UDim2.fromScale(0.5, id and 0.84 or 0.5),
			anchor = Vector2.new(0.5, 0.5),
			stroke = 2.5,
			z = 7,
		})
	end
	local badge
	local function setBadge(n)
		if not n or n == 0 then
			if badge then
				badge.Visible = false
			end
			return
		end
		if not badge then
			badge = Instance.new("Frame")
			badge.Name = "Badge"
			badge.AnchorPoint = Vector2.new(0.5, 0.5)
			badge.Position = UDim2.new(1, -6, 0, 6)
			badge.Size = UDim2.fromOffset(30, 30)
			badge.BackgroundColor3 = UIKit.Colors.Red.bottom
			badge.ZIndex = 9
			badge.Parent = visual
			corner(badge, UDim.new(1, 0))
			outline(badge, 3)
			UIKit.Label(badge, "", { size = UDim2.fromScale(0.72, 0.72), pos = UDim2.fromScale(0.5, 0.5),
				anchor = Vector2.new(0.5, 0.5), stroke = 1.5, z = 10 }).Name = "Count"
		end
		badge.Visible = true
		badge.Count.Text = n > 99 and "99+" or tostring(n)
	end
	UIKit.Press(b, visual)
	return { Button = b, Visual = visual, Face = f, Label = label, Icon = icon, SetBadge = setBadge }
end

-- Khung bo tròn nền tối mờ có chữ (vd. "on court 3/5 slots", "Rusty Hoop · Makes 12")
function UIKit.Pill(parent, opts)
	local p = Instance.new("Frame")
	p.Name = opts.name or "Pill"
	p.BackgroundColor3 = opts.bg or UIKit.Outline
	p.BackgroundTransparency = opts.bgTransparency or 0.25
	p.Size = opts.size
	p.Position = opts.pos or UDim2.new()
	p.AnchorPoint = opts.anchor or Vector2.new()
	p.Parent = parent
	corner(p, UDim.new(1, 0))
	local s = outline(p, 2, Color3.new(1, 1, 1))
	s.Transparency = 0.75
	local t = UIKit.Label(p, opts.text or "", { size = UDim2.new(1, -16, 0.78, 0), pos = UDim2.fromScale(0.5, 0.5),
		anchor = Vector2.new(0.5, 0.5), color = opts.color, stroke = opts.stroke or 2 })
	t.Name = "Text"
	return p
end

return UIKit
