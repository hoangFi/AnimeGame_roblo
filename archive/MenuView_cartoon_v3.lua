--[[
	MenuView: HUD + bảng menu, vẽ lại từ snapshot của server mỗi lần draw (mọi thao tác là callback).
	Phong cách hoạt hình theo concept chủ game duyệt 2026-12-04 (docs/ui/hud_gpt_concept_v3.png):
	  - tiền ở góc dưới trái: icon xấp tiền + số trắng viền đậm, "+$x/s" xanh lá, KHÔNG có nền
	  - 6 nút vuông bóng bẩy: trái SHOP · BALLERS · INDEX, phải GOALS · CODES · SKINS (giữa màn hình để trống)
	  - ô "on court x/y slots" giữa đáy màn hình
	  - bảng menu: khung sáng viền đậm, dải tiêu đề màu theo tab, hàng tab (gồm Profile), thẻ trắng viền đậm
	Bản tối/phẳng cũ: archive/MenuView_dark_v1.lua.

	View.Render(parent, w, h, state, actions) -> { root, cash, rate, panel?, preview? }
	  state: tab, data (MenuService.Snapshot), cash, search, code, busy, selected, error, newBallers
]]
local Icons = require(script.Parent.MenuIcons)
local UIKit = require(script.Parent.UIKit)
local Config = require(script.Parent.Config.MenuConfig)
local Rarities = require(script.Parent.Config.Rarities)
local View = {}

local INK = UIKit.Outline
local C = {
	bg = Color3.fromHex("EEF5FF"), panel = Color3.fromHex("FFFFFF"), card = Color3.fromHex("FFFFFF"),
	line = Color3.fromHex("D5E1F2"), text = INK, muted = Color3.fromHex("5D6E8C"), gold = Color3.fromHex("FFC83D"),
	ink = INK, green = Color3.fromHex("5BE35B"), white = Color3.new(1, 1, 1),
}
View.Colors = C

local PAL = UIKit.Colors -- Red Blue Green Orange Purple Gold Pink Cyan Gray

-- Nút HUD: tab, chữ, màu, icon (file docs/ui/icons/<icon>.png)
local LEFT = {
	{ tab = "Shop", text = "SHOP", color = "Red", icon = "shop" },
	{ tab = "Inventory", text = "BALLERS", color = "Blue", icon = "ball" },
	{ tab = "Index", text = "INDEX", color = "Purple", icon = "index" },
}
local RIGHT = {
	{ tab = "Achievements", text = "GOALS", color = "Gold", icon = "trophy" },
	{ tab = "Codes", text = "CODES", color = "Cyan", icon = "code" },
	{ tab = "Skins", text = "SKINS", color = "Pink", icon = "skin" },
}
local TAB_STYLE = {}
for _, b in ipairs(LEFT) do
	TAB_STYLE[b.tab] = b
end
for _, b in ipairs(RIGHT) do
	TAB_STYLE[b.tab] = b
end
TAB_STYLE.Profile = { tab = "Profile", text = "PROFILE", color = "Green", icon = "profile" }

local function make(kind, parent, props)
	local o = Instance.new(kind)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function round(o, r)
	make("UICorner", o, { CornerRadius = UDim.new(0, r or 14) })
	return o
end
local function stroke(o, t, color)
	return make("UIStroke", o, { Thickness = t or 3, Color = color or INK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		LineJoinMode = Enum.LineJoinMode.Round })
end
-- thẻ trắng viền đậm
local function box(parent, x, y, w, h, color, r, outline)
	local o = make("Frame", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or C.card, BorderSizePixel = 0 })
	round(o, r or 14)
	if outline ~= false then
		stroke(o, type(outline) == "number" and outline or 3)
	end
	return o
end
local function label(parent, text, x, y, w, h, size, color, bold)
	return make("TextLabel", parent, { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		Text = tostring(text or ""), TextColor3 = color or C.text, Font = bold and UIKit.Font or Enum.Font.GothamMedium,
		TextSize = size or 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
end
-- chữ trắng viền đậm kiểu game
local function title(parent, text, x, y, w, h, size, color, thick)
	local t = label(parent, text, x, y, w, h, size, color or C.white, true)
	make("UIStroke", t, { Thickness = thick or 2.5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round })
	return t
end
local function icon(parent, name, size, x, y, fallbackColor)
	local id = UIKit.Icon(name)
	if id then
		return make("ImageLabel", parent, { Name = "Icon_" .. name, BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit,
			Size = UDim2.fromOffset(size, size), Position = UDim2.fromOffset(x or 0, y or 0) })
	end
	local vector = { ball = "ball", code = "code", trophy = "trophy", index = "index", shop = "shop", skin = "skin", profile = "profile", cash = "cash" }
	return Icons.Draw(parent, vector[name] or "ball", size, fallbackColor or INK, x, y)
end
-- nút bóng bẩy có chữ: secondary = xanh dương, disabled = xám
local function button(parent, text, x, y, w, h, callback, enabled, secondary, color)
	local pal = PAL[enabled == false and "Gray" or color or (secondary and "Blue" or "Green")]
	local b = make("TextButton", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h - 5), Text = "",
		AutoButtonColor = false, BackgroundTransparency = 1 })
	local visual = make("Frame", b, { Name = "Visual", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local f = UIKit.Face(visual, pal, UDim.new(0, math.min(12, h / 2)), 2)
	local t = title(f, text, 6, 0, w - 12, h - 5, math.min(16, h * 0.42), enabled == false and C.white or C.white, 2)
	t.TextXAlignment = Enum.TextXAlignment.Center
	t.ZIndex = 6
	if enabled ~= false and callback then
		UIKit.Press(b, visual)
		b.Activated:Connect(callback)
	end
	return b
end
local function rarity(r)
	return Rarities.Data[r] and Rarities.Data[r].Color or C.muted
end
local function number(n)
	n = tonumber(n) or 0
	if n >= 1e9 then
		return string.format("%.1fB", n / 1e9)
	elseif n >= 1e6 then
		return string.format("%.1fM", n / 1e6)
	elseif n >= 1e3 then
		return string.format("%.1fK", n / 1e3)
	end
	return string.format("%.0f", n)
end
View.Number = number
local function scroller(parent, x, y, w, h)
	return make("ScrollingFrame", parent, { Name = "ContentScroll", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 6, ScrollBarImageColor3 = C.muted,
		CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y })
end
local function field(parent, placeholder, value, x, y, w, h)
	local t = make("TextBox", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.white,
		BorderSizePixel = 0, Font = UIKit.Font, TextSize = 16, TextColor3 = C.text, PlaceholderColor3 = C.muted,
		PlaceholderText = placeholder, Text = value or "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left })
	round(t, 12)
	stroke(t, 3)
	make("UIPadding", t, { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })
	return t
end

---------------------------------------------------------------------------
-- HUD (luôn hiện)
---------------------------------------------------------------------------
local function hudButton(root, spec, size, x, y, badge, onClick)
	local b = UIKit.Button(root, { name = "Hud_" .. spec.text, color = spec.color, size = size, text = spec.text, icon = spec.icon,
		pos = UDim2.fromOffset(x, y), radius = UDim.new(0, math.floor(size * 0.2)) })
	if not b.Icon then -- chưa có ảnh icon: vẽ icon vector
		icon(b.Face, spec.icon, math.floor(size * 0.5), math.floor(size * 0.25), math.floor(size * 0.1), C.white).ZIndex = 6
	end
	if badge then
		b.SetBadge(badge)
	end
	b.Button.Activated:Connect(onClick)
	return b
end

local function renderHud(root, w, h, state, actions, k)
	-- tiền: icon + số, không nền
	local ws = math.floor(64 * k)
	local wallet = make("Frame", root, { Name = "Wallet", BackgroundTransparency = 1, Size = UDim2.fromOffset(math.floor(300 * k), ws),
		Position = UDim2.fromOffset(math.floor(14 * k), h - ws - math.floor(14 * k)) })
	icon(wallet, "cash", ws, 0, 0, C.green)
	local cash = title(wallet, "$" .. number(state.cash), ws + math.floor(6 * k), 0, math.floor(230 * k), math.floor(40 * k), math.floor(38 * k), C.white, 3.5 * k)
	local rate = title(wallet, "+$" .. number(state.data and state.data.income) .. "/s", ws + math.floor(10 * k), math.floor(38 * k),
		math.floor(200 * k), math.floor(24 * k), math.floor(22 * k), Color3.fromHex("8CFF4A"), 2.5 * k)
	-- 2 cột nút
	local size = math.floor(78 * k)
	local gap = math.floor(16 * k)
	local colH = 3 * size + 2 * gap
	local top = math.floor((h - colH) / 2)
	local margin = math.floor(16 * k)
	local function badgeFor(spec)
		if spec.tab == "Inventory" then
			return state.newBallers or 0
		elseif spec.tab == "Achievements" and state.data and (state.data.readyAchievements or 0) > 0 then
			return state.data.readyAchievements
		end
		return 0
	end
	for i, spec in ipairs(LEFT) do
		hudButton(root, spec, size, margin, top + (i - 1) * (size + gap), badgeFor(spec), function()
			actions.open(spec.tab)
		end)
	end
	for i, spec in ipairs(RIGHT) do
		hudButton(root, spec, size, w - margin - size, top + (i - 1) * (size + gap), badgeFor(spec), function()
			actions.open(spec.tab)
		end)
	end
	-- on court x/y slots
	if state.data then
		local pill = UIKit.Pill(root, { name = "CourtPill", size = UDim2.fromOffset(math.floor(210 * k), math.floor(34 * k)),
			pos = UDim2.new(0.5, 0, 1, -math.floor(12 * k)), anchor = Vector2.new(0.5, 1),
			text = ("on court %d/%d slots"):format(state.data.equippedCount or 0, state.data.slotsUnlocked or 1) })
		pill.Text.Font = UIKit.Font
	end
	return cash, rate
end

---------------------------------------------------------------------------
-- Bảng menu
---------------------------------------------------------------------------
function View.Render(parent, w, h, state, actions)
	local root = make("Frame", parent, { Name = "MenuRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local k = math.clamp(math.min(w / 1280, h / 720), 0.6, 1.2)
	local cash, rate = renderHud(root, w, h, state, actions, k)
	if not state.tab then
		return { root = root, cash = cash, rate = rate }
	end
	local dim = make("TextButton", root, { Name = "Dismiss", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0 })
	dim.Activated:Connect(actions.close)

	local style = TAB_STYLE[state.tab] or TAB_STYLE.Shop
	local pal = PAL[style.color]
	local pw = math.min(1000, w - 24)
	local ph = math.min(660, h - 24)
	local px, py = math.floor((w - pw) / 2), math.floor((h - ph) / 2)
	local panel = box(root, px, py, pw, ph, C.bg, 22, 5)
	panel.Name = "MainPanel"
	panel.ClipsDescendants = false
	-- dải tiêu đề màu theo tab
	local head = make("Frame", panel, { Name = "Header", Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = C.white, BorderSizePixel = 0 })
	round(head, 20)
	make("UIGradient", head, { Color = ColorSequence.new(pal.top, pal.bottom), Rotation = 90 })
	make("Frame", head, { Name = "Square", Position = UDim2.new(0, 0, 1, -20), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = pal.bottom, BorderSizePixel = 0 })
	make("Frame", panel, { Name = "HeadLine", Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = INK, BorderSizePixel = 0 })
	icon(head, style.icon, 50, 14, 8, C.white)
	local tab
	for _, t in ipairs(Config.Tabs) do
		if t.id == state.tab then
			tab = t
		end
	end
	title(head, string.upper(tab and tab.label or state.tab), 74, 6, pw - 200, 36, 30, C.white, 3)
	title(head, tab and tab.subtitle or "", 76, 40, pw - 200, 20, 14, C.white, 1.5)
	-- nút đóng đỏ chồng lên góc
	local close = UIKit.Button(panel, { name = "Close", color = "Red", size = 50, icon = "close", pos = UDim2.new(1, -34, 0, -16) })
	if not close.Icon then
		title(close.Face, "X", 0, 0, 50, 50, 28).TextXAlignment = Enum.TextXAlignment.Center
	end
	close.Button.Activated:Connect(actions.close)
	-- hàng tab (kể cả Profile)
	local tabs = { "Shop", "Inventory", "Index", "Achievements", "Codes", "Skins", "Profile" }
	local chipW = math.floor((pw - 28 - (#tabs - 1) * 6) / #tabs)
	for i, id in ipairs(tabs) do
		local s = TAB_STYLE[id]
		local active = id == state.tab
		local b = button(panel, s.text, 14 + (i - 1) * (chipW + 6), 78, chipW, 38, function()
			actions.open(id)
		end, true, not active, active and s.color or "Gray")
		b.Name = "Tab_" .. id
	end
	local info = { root = root, cash = cash, rate = rate, panel = panel }
	if not state.data then
		label(panel, state.error or "Loading your collection...", 20, 140, pw - 40, 60, 18, C.muted, true)
		button(panel, "Retry", 20, 200, 140, 44, actions.refresh, true)
		return info
	end
	local data = state.data
	local cy = 130
	if state.tab == "Inventory" or state.tab == "Index" or state.tab == "Skins" then
		local input = field(panel, "Search name or rarity...", state.search, 18, cy, pw - 140, 40)
		local function search()
			actions.search(input.Text)
		end
		input.FocusLost:Connect(function(enter)
			if enter then
				search()
			end
		end)
		button(panel, "FIND", pw - 112, cy, 94, 45, search, true, true)
		cy = cy + 54
	end
	local scroll = scroller(panel, 14, cy, pw - 28, ph - cy - 14)
	local sw = pw - 40
	local y = 4
	local function note(text)
		title(scroll, text, 6, y, sw - 8, 26, 18, C.white, 2)
		y = y + 36
	end
	local function action(text, id, kind, enabled, x, by, width, parentNode, color)
		button(parentNode or scroll, state.busy and "Please wait..." or text, x, by, width, 42, function()
			actions.action(kind, id)
		end, enabled ~= false and not state.busy, false, color)
	end
	local function matches(e)
		local q = (state.search or ""):lower()
		return q == "" or (e.name .. " " .. (e.rarity or "") .. " " .. (e.group or "")):lower():find(q, 1, true) ~= nil
	end
	local function cardTop(card, cw, r)
		local strip = make("Frame", card, { Size = UDim2.new(1, 0, 0, 12), BackgroundColor3 = rarity(r), BorderSizePixel = 0 })
		round(strip, 12)
		make("Frame", card, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = rarity(r), BorderSizePixel = 0 })
	end
	local function rarityTag(card, r, x, yy, cw)
		title(card, string.upper(r or "Baller"), x, yy, cw, 18, 14, rarity(r), 2)
	end

	if state.tab == "Profile" then
		local hero = box(scroll, 4, 0, sw - 8, 130, C.card, 18)
		local head = make("ImageLabel", hero, { Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(96, 96), BackgroundColor3 = Color3.fromHex("CFE3FF"),
			BorderSizePixel = 0, Image = "rbxthumb://type=AvatarHeadShot&id=" .. data.profile.userId .. "&w=420&h=420" })
		round(head, 48)
		stroke(head, 3)
		label(hero, data.profile.name, 128, 22, sw - 150, 34, 28, C.text, true)
		label(hero, "@" .. data.profile.username, 128, 60, sw - 150, 22, 15, C.muted)
		label(hero, "PLAYER ID  " .. data.profile.userId, 128, 88, sw - 150, 18, 12, C.muted)
		y = 146
		local skinName = "Original avatar"
		if data.activeSkin ~= "" then
			skinName = data.activeSkin
			for _, s in ipairs(data.skins) do
				if s.id == data.activeSkin then
					skinName = s.name
				end
			end
		end
		local stats = {
			{ "Baskets made", number(data.makes) }, { "Team shots", number(data.shots) },
			{ "Collection", data.discovered .. " / " .. data.totalCatalog }, { "Court lineup", data.equippedCount .. " / " .. data.slotsUnlocked },
			{ "Team income", "$" .. number(data.income) .. " / sec" }, { "Equipped ball", data.activeBall }, { "Anime skin", skinName },
		}
		for _, s in ipairs(stats) do
			local row = box(scroll, 4, y, sw - 8, 52, C.card, 14)
			label(row, s[1], 16, 0, sw / 2 - 20, 52, 16, C.muted, true)
			local v = label(row, s[2], sw / 2, 0, sw / 2 - 26, 52, 18, C.text, true)
			v.TextXAlignment = Enum.TextXAlignment.Right
			y = y + 60
		end
	elseif state.tab == "Codes" then
		local hero = box(scroll, 4, 0, sw - 8, 272, C.card, 18)
		icon(hero, "code", 84, 18, 14, C.gold)
		label(hero, "A boost for your team", 116, 30, sw - 150, 34, 26, C.text, true)
		label(hero, "Enter a code to claim its reward once.", 116, 66, sw - 150, 22, 15, C.muted)
		local input = field(hero, "ENTER CODE", state.code, 20, 120, sw - 48, 48)
		local function redeem()
			actions.code(input.Text)
		end
		input.FocusLost:Connect(function(enter)
			if enter then
				redeem()
			end
		end)
		button(hero, state.busy and "Checking..." or "REDEEM", 20, 184, sw - 48, 56, redeem, not state.busy, false, "Gold")
		y = 288
		note("Codes are not case sensitive.")
	elseif state.tab == "Achievements" then
		note(data.readyAchievements .. " rewards ready to claim")
		for _, e in ipairs(data.achievements) do
			local ready = not e.claimed and e.value >= e.goal
			local row = box(scroll, 4, y, sw - 8, 118, C.card, 16)
			icon(row, "trophy", 64, 14, 16, C.gold)
			label(row, e.name, 92, 12, sw - 280, 28, 20, C.text, true)
			label(row, e.description, 92, 40, sw - 280, 20, 14, C.muted)
			local barW = sw - 290
			local bar = box(row, 92, 70, barW, 22, Color3.fromHex("DCE6F5"), 11, 3)
			local fill = box(bar, 0, 0, math.max(22, barW * math.min(1, e.value / e.goal)), 22, C.white, 11, false)
			make("UIGradient", fill, { Color = ColorSequence.new(PAL.Green.top, PAL.Green.bottom), Rotation = 90 })
			local prog = title(bar, number(e.value) .. " / " .. number(e.goal), 0, 0, barW, 22, 14, C.white, 2)
			prog.TextXAlignment = Enum.TextXAlignment.Center
			prog.ZIndex = 3
			title(row, "$" .. number(e.reward), sw - 182, 14, 160, 30, 22, Color3.fromHex("8CFF4A"), 2.5).TextXAlignment = Enum.TextXAlignment.Right
			action(e.claimed and "CLAIMED" or ready and "CLAIM" or "IN PROGRESS", e.id, "ClaimAchievement", ready, sw - 186, 60, 164, row, ready and "Gold" or nil)
			y = y + 128
		end
	else
		local list = state.tab == "Shop" and data.balls or state.tab == "Inventory" and data.items or state.tab == "Index" and data.index or data.skins
		if state.tab == "Shop" then
			note("Ball styles & trails  ·  bought with cash")
		elseif state.tab == "Inventory" then
			note(data.equippedCount .. " / " .. data.slotsUnlocked .. " on court   ·   " .. #list .. " Ballers owned")
		elseif state.tab == "Index" then
			note(data.discovered .. " / " .. data.totalCatalog .. " discovered")
		else
			note("Owned anime Ballers can dress your R15 avatar.")
		end
		local columns = math.max(1, math.floor(sw / 230))
		local gap = 12
		local cw = math.floor((sw - 8 - (columns - 1) * gap) / columns)
		local n = 0
		for _, e in ipairs(list) do
			if matches(e) then
				local x = 4 + (n % columns) * (cw + gap)
				local rowY = y + math.floor(n / columns) * 214
				local card = box(scroll, x, rowY, cw, 202, C.card, 16)
				cardTop(card, cw, e.rarity)
				rarityTag(card, e.rarity, 14, 20, cw - 28)
				local discovered = state.tab ~= "Index" or e.discovered
				label(card, discovered and e.name or "???", 14, 40, cw - 28, 30, 22, C.text, true)
				if state.tab == "Shop" then
					local ball = make("Frame", card, { Position = UDim2.fromOffset(14, 78), Size = UDim2.fromOffset(48, 48),
						BackgroundColor3 = e.color or C.gold, BorderSizePixel = 0 })
					round(ball, 24)
					stroke(ball, 3)
					label(card, e.equipped and "IN USE" or e.owned and "OWNED" or "$" .. number(e.price), 74, 86, cw - 88, 32, 22,
						e.owned and Color3.fromHex("2FAF4A") or C.text, true)
					action(e.equipped and "EQUIPPED" or e.owned and "EQUIP" or "BUY", e.id, e.owned and "EquipBall" or "BuyBall", not e.equipped,
						14, 148, cw - 28, card, not e.owned and "Gold" or nil)
				elseif state.tab == "Index" then
					label(card, e.discovered and ("Owned copies: " .. e.count) or "Recruit this Baller to discover it.", 14, 82, cw - 28, 40, 14, C.muted)
					button(card, e.discovered and "INSPECT" or "LOCKED", 14, 148, cw - 28, 42, function()
						actions.select(e)
					end, e.discovered, true)
				elseif state.tab == "Inventory" then
					title(card, "$" .. number(e.income) .. "/s", 14, 80, cw - 28, 28, 22, Color3.fromHex("8CFF4A"), 2.5)
					label(card, e.slot and ("On court  ·  slot " .. e.slot) or "On the bench", 14, 112, cw - 28, 20, 14, C.muted, true)
					local half = math.floor((cw - 34) / 2)
					button(card, "INSPECT", 14, 148, half, 42, function()
						actions.select(e)
					end, true, true)
					action(e.slot and "BENCH" or "TO COURT", e.uid, e.slot and "UnequipBaller" or "EquipBaller",
						e.slot or data.equippedCount < data.slotsUnlocked, 20 + half, 148, half, card, e.slot and "Orange" or nil)
				else
					label(card, e.equipped and "WEARING" or e.owned and "OWNED" or "Recruit to unlock", 14, 82, cw - 28, 24, 16,
						e.owned and Color3.fromHex("2FAF4A") or C.muted, true)
					label(card, e.available and "Player appearance · R15" or "Model not loaded yet", 14, 110, cw - 28, 20, 13, C.muted)
					button(card, e.equipped and "PREVIEW / REMOVE" or "PREVIEW / WEAR", 14, 148, cw - 28, 42, function()
						actions.select(e)
					end, e.available, true, "Pink")
				end
				n = n + 1
			end
		end
		if n == 0 then
			note((state.search or "") ~= "" and "No matching Ballers. Try another search." or "Your collection starts with your first recruit.")
		end
		y = y + math.ceil(n / columns) * 214
	end
	scroll.CanvasSize = UDim2.fromOffset(0, y + 12)

	-- cửa sổ xem nhân vật 3D
	if state.selected then
		local e = state.selected
		local shade = make("TextButton", panel, { Name = "PreviewDismiss", Text = "", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0),
			BackgroundTransparency = 0.35, BorderSizePixel = 0, ZIndex = 20 })
		round(shade, 22)
		shade.Activated:Connect(function()
			actions.select(nil)
		end)
		local dw, dh = math.min(pw - 24, 440), math.min(ph - 24, 570)
		local detail = box(panel, (pw - dw) / 2, (ph - dh) / 2, dw, dh, C.card, 20, 4)
		detail.ZIndex = 21
		local top = make("Frame", detail, { Size = UDim2.new(1, 0, 0, 8), BackgroundColor3 = rarity(e.rarity), BorderSizePixel = 0, ZIndex = 22 })
		round(top, 8)
		label(detail, e.name, 18, 18, dw - 80, 34, 28, C.text, true).ZIndex = 22
		title(detail, string.upper(e.rarity or ""), 18, 54, dw - 36, 20, 16, rarity(e.rarity), 2).ZIndex = 22
		local x = button(detail, "X", dw - 56, 14, 42, 47, function()
			actions.select(nil)
		end, true, false, "Red")
		x.ZIndex = 23
		local vp = make("ViewportFrame", detail, { Name = "CharacterPreview", Position = UDim2.fromOffset(14, 84), Size = UDim2.fromOffset(dw - 28, dh - 190),
			BackgroundColor3 = Color3.fromHex("CFE3FF"), BorderSizePixel = 0, Ambient = Color3.fromRGB(190, 195, 210),
			LightColor = Color3.fromRGB(255, 237, 216), LightDirection = Vector3.new(-1, -1, -1), ZIndex = 22 })
		round(vp, 14)
		info.preview = { viewport = vp, id = e.id }
		label(detail, "Drag to rotate  ·  scroll to zoom", 18, dh - 100, dw - 36, 20, 13, C.muted).ZIndex = 22
		if state.tab == "Skins" then
			action(e.equipped and "BACK TO MY AVATAR" or e.owned and "WEAR THIS SKIN" or "RECRUIT FIRST", e.id, e.equipped and "UnequipSkin" or "EquipSkin",
				e.owned and e.available, 18, dh - 66, dw - 36, detail, "Pink")
		else
			button(detail, "BACK", 18, dh - 66, dw - 36, 50, function()
				actions.select(nil)
			end, true, true)
		end
		for _, d in ipairs(detail:GetDescendants()) do
			if d:IsA("GuiObject") and d.ZIndex < 22 then
				d.ZIndex = 22 + d.ZIndex
			end
		end
	end
	return info
end
return View
