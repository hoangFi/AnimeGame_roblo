--[[
	MenuView v5: HUD + bảng menu kiểu "premium simulator" (docs/ui/style_v5.md).
	Concept chủ game duyệt 2026-12-04: docs/ui/hud_gpt_concept_v4.png, menu_ballers_v5.png, menu_shop_v5.png.
	Chỉ vẽ tính năng ĐÃ CÓ (nâng rổ / quà / boost / gamepass để sau).
	Bản trước: archive/MenuView_cartoon_v3.lua.

	View.Render(parent, w, h, state, actions) -> { root, cash, rate, panel?, preview?, portraits = {{viewport, id}} }
	  state: tab, data (MenuService.Snapshot), cash, search, code, busy, selected, pick, sort, error, newBallers
	  actions: open(tab) close() search(q) select(e) pick(id) sort() action(kind, id) code(text) refresh()
	HUD.client điền mặt nhân vật 3D vào các ViewportFrame trong portraits.
	HUD v6 (2026-12-07, docs/ui/hub_v6, owner duyệt): nút Hub/Home/Shop trên giữa, Codes + bánh răng góc phải,
	cột ô ảnh bên trái, nút BALLERS (túi) cạnh khung ON COURT. Ảnh: rbxasset://hustle/ui/v6/<tên>.png (install_ui_v6.py).
	  actions thêm: travel("Hub" | "Home")
]]
local Icons = require(script.Parent.MenuIcons)
local UIKit = require(script.Parent.UIKit)
local Rarities = require(script.Parent.Config.Rarities)
local View = {}

local INK = UIKit.Outline
local C = {
	bg = Color3.fromHex("F3F6FB"), card = Color3.new(1, 1, 1), text = INK, muted = Color3.fromHex("5D6E8C"),
	gold = Color3.fromHex("FFD23F"), green = Color3.fromHex("8CFF4A"), white = Color3.new(1, 1, 1),
	sel = Color3.fromHex("CDEBFF"), locked = Color3.fromHex("DCE2EB"), panel = Color3.new(1, 1, 1),
}
View.Colors = C
local PAL = UIKit.Colors
local CENTER = Enum.TextXAlignment.Center

local RANK = {}
for i, r in ipairs(Rarities.Order) do
	RANK[r] = i
end

-- Tab: id (khớp MenuService/HUD.client), tiêu đề bảng, icon, chữ nút HUD, màu
local TABS = {
	{ id = "Inventory", title = "Ballers!", icon = "jersey", hud = "BALLERS", color = "Blue" },
	{ id = "Index", title = "Index!", icon = "index", hud = "INDEX", color = "Purple" },
	{ id = "Skins", title = "Skins!", icon = "skin", hud = "SKINS", color = "Pink" },
	{ id = "Shop", title = "Shop!", icon = "basket", hud = "SHOP", color = "Red", hudIcon = "shop" },
	{ id = "Achievements", title = "Goals!", icon = "trophy", hud = "GOALS", color = "Gold" },
	{ id = "Codes", title = "Codes!", icon = "code", hud = "CODES", color = "Cyan" },
	{ id = "Profile", title = "Profile!", icon = "profile", color = "Green" },
}
local TAB = {}
for _, t in ipairs(TABS) do
	TAB[t.id] = t
end
local STAT_ICON = { makes = "ball", discovered = "people", slots = "jersey" }
local SORTS = { rarity = "RARITY", income = "INCOME", name = "NAME" }

---------------------------------------------------------------------------
-- Khối dựng cơ bản
---------------------------------------------------------------------------
local function make(kind, parent, props)
	local o = Instance.new(kind)
	for k, v in pairs(props or {}) do
		o[k] = v
	end
	o.Parent = parent
	return o
end
local function round(o, r)
	make("UICorner", o, { CornerRadius = r == "full" and UDim.new(1, 0) or UDim.new(0, r or 14) })
	return o
end
local function stroke(o, t, color, transparency)
	return make("UIStroke", o, { Thickness = t or 3, Color = color or INK, Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Round })
end
local function box(parent, x, y, w, h, color, r, outline)
	local o = make("Frame", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundColor3 = color or C.card, BorderSizePixel = 0 })
	round(o, r or 14)
	if outline ~= false then
		stroke(o, type(outline) == "number" and outline or 3)
	end
	return o
end
local function gradient(o, a, b, rot)
	return make("UIGradient", o, { Color = ColorSequence.new(a, b), Rotation = rot or 90 })
end
local function label(parent, text, x, y, w, h, size, color, bold)
	return make("TextLabel", parent, { BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		Text = tostring(text or ""), TextColor3 = color or C.text, Font = bold and UIKit.Font or Enum.Font.GothamMedium,
		TextSize = size or 14, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd })
end
-- chữ trắng viền đậm kiểu game
local function title(parent, text, x, y, w, h, size, color, thick)
	local t = label(parent, text, x, y, w, h, size, color or C.white, true)
	make("UIStroke", t, { Thickness = thick or 2.5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round })
	return t
end
local function centered(t)
	t.TextXAlignment = CENTER
	return t
end
local function img(parent, name, x, y, w, h)
	local id = UIKit.Icon(name)
	if not id then
		return nil
	end
	return make("ImageLabel", parent, { Name = "Img_" .. name, BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h or w) })
end
-- icon ảnh (docs/ui/icons) — chưa upload thì vẽ icon vector thay thế
local FALLBACK = { jersey = "inventory", basket = "shop", quests = "index", people = "profile", star = "trophy", crown = "trophy",
	gift = "shop", lock = "close", search = "index", sort = "index", grid = "inventory", trash = "close", hoop = "ball" }
local function icon(parent, name, size, x, y, color)
	local o = img(parent, name, x, y, size)
	if o then
		return o
	end
	return Icons.Draw(parent, FALLBACK[name] or name, size, color or INK, x, y)
end
-- ảnh hub v6; chưa có ảnh thì dùng icon cũ
local function v6(parent, name, x, y, w, h, fallback)
	local id = UIKit.Icon("v6/" .. name)
	if id then
		return make("ImageLabel", parent, { Name = "V6_" .. name, BackgroundTransparency = 1, Image = id, ScaleType = Enum.ScaleType.Fit,
			Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h or w) })
	end
	return icon(parent, fallback or name, math.min(w, h or w), x, y)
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

-- nút bóng bẩy có chữ: mặc định xanh lá, enabled=false -> xám
local function button(parent, text, x, y, w, h, callback, enabled, color, size)
	local pal = PAL[enabled == false and "Gray" or color or "Green"]
	local b = make("TextButton", parent, { Name = "Btn_" .. tostring(text), Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h - 5),
		Text = "", AutoButtonColor = false, BackgroundTransparency = 1 })
	local visual = make("Frame", b, { Name = "Visual", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local f = UIKit.Face(visual, pal, UDim.new(0, math.min(14, math.floor(h / 2))), 2)
	local t = centered(title(f, text, 4, 0, w - 8, h - 5, size or math.min(20, math.floor(h * 0.45)), C.white, 2))
	t.ZIndex = 6
	if enabled ~= false and callback then
		UIKit.Press(b, visual)
		b.Activated:Connect(callback)
	end
	return b
end
local function badge(parent, value, x, y, z)
	if not value or value == 0 then
		return
	end
	local b = make("Frame", parent, { Name = "Badge", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(28, 28), BackgroundColor3 = PAL.Red.bottom, ZIndex = z or 12 })
	round(b, "full")
	stroke(b, 3)
	local text = type(value) == "number" and (value > 99 and "99+" or tostring(value)) or tostring(value)
	centered(title(b, text, 0, 0, 28, 28, 16, C.white, 1.5)).ZIndex = (z or 12) + 1
end
local function scroller(parent, x, y, w, h)
	return make("ScrollingFrame", parent, { Name = "ContentScroll", Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 8, ScrollBarImageColor3 = INK,
		ScrollBarImageTransparency = 0.55, CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.Y })
end
local function field(parent, placeholder, value, x, y, w, h, size)
	local t = make("TextBox", parent, { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = C.white,
		BorderSizePixel = 0, Font = UIKit.Font, TextSize = size or 18, TextColor3 = C.text, PlaceholderColor3 = Color3.fromHex("A3AEC2"),
		PlaceholderText = placeholder, Text = value or "", ClearTextOnFocus = false, TextXAlignment = Enum.TextXAlignment.Left })
	round(t, "full")
	stroke(t, 3)
	make("UIPadding", t, { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 14) })
	return t
end
-- đưa cả cây con lên lớp trên (tooltip / cửa sổ nổi)
local function lift(o, z)
	if o:IsA("GuiObject") then
		o.ZIndex = o.ZIndex + z
	end
	for _, d in ipairs(o:GetDescendants()) do
		if d:IsA("GuiObject") then
			d.ZIndex = d.ZIndex + z
		end
	end
end
-- ô mặt nhân vật 3D; HUD.client gắn model vào sau khi Render
local function portrait(info, parent, id, x, y, size)
	local vp = make("ViewportFrame", parent, { Name = "Portrait", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(size, size), Ambient = Color3.fromRGB(205, 205, 215), LightColor = Color3.fromRGB(255, 242, 228),
		LightDirection = Vector3.new(-0.4, -1, -0.9) })
	info.portraits[#info.portraits + 1] = { viewport = vp, id = id }
	return vp
end
local function stars(parent, r, x, y, s)
	for i = 1, math.clamp(RANK[r] or 1, 1, 5) do
		icon(parent, "star", s, x + (i - 1) * math.floor(s * 0.78), y)
	end
end
-- quả bóng vẽ bằng khung tròn (màu theo bóng trong Shop)
local function ballArt(parent, x, y, s, color)
	local glow = img(parent, "glow", x - s * 0.25, y - s * 0.25, s * 1.5)
	if glow then
		glow.ImageColor3 = color
		glow.ImageTransparency = 0.25
	end
	local ball = box(parent, x, y, s, s, color, "full", 3)
	gradient(ball, color:Lerp(C.white, 0.35), color:Lerp(INK, 0.25), 45)
	local seams = Icons.Draw(ball, "ball", s, INK, 0, 0)
	for _, l in ipairs(seams:GetChildren()) do
		l.BackgroundTransparency = 0.35
	end
	local shine = box(ball, s * 0.2, s * 0.12, s * 0.34, s * 0.2, C.white, "full", false)
	shine.BackgroundTransparency = 0.45
	shine.Rotation = -25
	return ball
end

---------------------------------------------------------------------------
-- HUD
---------------------------------------------------------------------------
local function questList(data)
	local list = {}
	for _, a in ipairs(data.achievements or {}) do
		if not a.claimed then
			list[#list + 1] = a
		end
	end
	table.sort(list, function(a, b)
		local ra, rb = a.value >= a.goal, b.value >= b.goal
		if ra ~= rb then
			return ra
		end
		return a.value / a.goal > b.value / b.goal
	end)
	return list
end

local function progressBar(parent, x, y, w, h, value, goal, text, textSize)
	local bar = box(parent, x, y, w, h, Color3.fromHex("2A3550"), "full", 2.5)
	local p = math.clamp((goal > 0 and value / goal or 0), 0, 1)
	if p > 0 then
		local fill = box(bar, 0, 0, math.max(h, math.floor(w * p)), h, C.white, "full", false)
		gradient(fill, PAL.Green.top, PAL.Green.bottom)
	end
	if text then
		local t = centered(title(bar, text, 0, 0, w, h, textSize or math.floor(h * 0.75), C.white, 1.8))
		t.ZIndex = 3
	end
	return bar
end

local function renderQuests(root, w, state, actions, k)
	local list = questList(state.data)
	if #list == 0 then
		return
	end
	local cw = math.floor(300 * k)
	local rowH = math.floor(58 * k)
	local rows = math.min(3, #list)
	local ch = math.floor(48 * k) + rows * rowH + math.floor(8 * k)
	local x = w - cw - math.floor(14 * k)
	local y = math.floor(84 * k) -- dưới nút Codes / bánh răng của HUD v6
	local card = make("TextButton", root, { Name = "Quests", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(cw, ch), BackgroundColor3 = INK, BackgroundTransparency = 0.22 })
	round(card, 18)
	stroke(card, 3)
	card.Activated:Connect(function()
		actions.open("Achievements")
	end)
	icon(card, "quests", math.floor(50 * k), -math.floor(10 * k), -math.floor(14 * k))
	title(card, "QUESTS", math.floor(46 * k), math.floor(6 * k), cw, math.floor(34 * k), math.floor(28 * k), C.gold, 3)
	for i = 1, rows do
		local a = list[i]
		local ry = math.floor(46 * k) + (i - 1) * rowH
		local row = box(card, math.floor(8 * k), ry, cw - math.floor(16 * k), rowH - math.floor(6 * k), Color3.fromHex("26314A"), 12, 2)
		local ready = a.value >= a.goal
		if ready then
			local edge = row:FindFirstChildOfClass("UIStroke")
			edge.Color = C.gold
			edge.Thickness = 2.5
		end
		local s = math.floor(36 * k)
		icon(row, STAT_ICON[a.stat] or "star", s, math.floor(6 * k), math.floor((rowH - 6 * k - s) / 2))
		local tx = s + math.floor(12 * k)
		local tw = cw - math.floor(16 * k) - tx - math.floor(8 * k)
		title(row, a.name, tx, math.floor(4 * k), tw, math.floor(20 * k), math.floor(16 * k), C.white, 1.8)
		if ready then
			local bw = math.floor(78 * k)
			button(row, "CLAIM", tw + tx - bw, math.floor(22 * k), bw, math.floor(30 * k), function()
				actions.action("ClaimAchievement", a.id)
			end, not state.busy, "Green", math.floor(15 * k))
			progressBar(row, tx, math.floor(28 * k), tw - bw - math.floor(8 * k), math.floor(16 * k), a.value, a.goal,
				number(math.min(a.value, a.goal)) .. "/" .. number(a.goal))
		else
			progressBar(row, tx, math.floor(28 * k), tw, math.floor(16 * k), a.value, a.goal,
				number(a.value) .. "/" .. number(a.goal))
		end
	end
end

local function courtEntries(data)
	local list = {}
	for _, e in ipairs(data.items or {}) do
		if e.slot then
			list[#list + 1] = e
		end
	end
	table.sort(list, function(a, b)
		return a.slot < b.slot
	end)
	return list
end

local function renderCourtPill(root, w, h, state, info, k)
	local court = courtEntries(state.data)
	local n = #court
	local cs = math.floor(46 * k)
	local pw = math.max(math.floor(230 * k), n * (cs + math.floor(4 * k)) + math.floor(40 * k))
	local ph = math.floor(42 * k)
	local x = math.floor((w - pw) / 2)
	local y = h - ph - math.floor(12 * k)
	local pill = make("Frame", root, { Name = "CourtPill", BackgroundTransparency = 1, Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(pw, ph) })
	UIKit.Face(pill, PAL.Blue, UDim.new(1, 0), 2)
	centered(title(pill, ("ON COURT %d/%d"):format(state.data.equippedCount or n, state.data.slotsUnlocked or 1), 0, 0, pw, ph - 4,
		math.floor(22 * k), C.white, 2.5)).ZIndex = 6
	local rowW = n * cs + math.max(0, n - 1) * math.floor(4 * k)
	for i, e in ipairs(court) do
		local cx = x + math.floor((pw - rowW) / 2) + (i - 1) * (cs + math.floor(4 * k))
		local ring = box(root, cx, y - cs + math.floor(8 * k), cs, cs, Color3.fromHex("CDEBFF"), "full", 3)
		gradient(ring, C.white, rarity(e.rarity):Lerp(C.white, 0.35))
		local vp = portrait(info, ring, e.id, 0, 0, cs)
		round(vp, "full")
	end
	return x
end

-- ô bên trái kiểu hub v6: ảnh ô màu (đã có nền) + chữ dưới, nảy khi bấm
local LEFT_TILES = {
	{ id = "Shop", img = "tile_shop", text = "Shop" },
	{ id = "Index", img = "tile_index", text = "Index" },
	{ id = "Achievements", img = "tile_quests", text = "Goals" },
	{ id = "Skins", img = "tile_team", text = "Skins" },
}
local function v6Tile(root, spec, size, x, y, value, onClick)
	local b = make("TextButton", root, { Name = "Hud_" .. spec.id, Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(size, size) })
	local visual = make("Frame", b, { Name = "Visual", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	local im = v6(visual, spec.img, 0, 0, size, size, TAB[spec.id] and TAB[spec.id].icon)
	im.ZIndex = 4
	local t = centered(title(visual, spec.text, -6, size - math.floor(size * 0.33), size + 12, math.floor(size * 0.3), math.floor(size * 0.25), C.white, 2.5))
	t.ZIndex = 6
	badge(visual, value, size - 6, 8)
	UIKit.Press(b, visual)
	b.Activated:Connect(onClick)
	return b
end

-- nút viên thuốc trên cùng (Hub / Home / Shop): mặt gradient + icon tràn mép trái + chữ
local function navPill(root, name, img, text, color, x, y, pw, ph, onClick, value)
	local b = make("TextButton", root, { Name = "Nav_" .. name, Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(pw, ph) })
	local visual = make("Frame", b, { Name = "Visual", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	UIKit.Face(visual, PAL[color], UDim.new(0, math.floor(ph * 0.3)), 2)
	local s = math.floor(ph * 1.05)
	v6(visual, img, -math.floor(ph * 0.12), math.floor((ph - s) / 2) - 2, s, s).ZIndex = 8
	local t = centered(title(visual, text, s - math.floor(ph * 0.2), 0, pw - s + math.floor(ph * 0.1), ph - 4, math.floor(ph * 0.52), C.white, 3))
	t.ZIndex = 9
	badge(visual, value, pw - 4, 6)
	UIKit.Press(b, visual)
	b.Activated:Connect(onClick)
	return b
end

local function renderHud(root, w, h, state, actions, k, info, panelOpen)
	-- tiền góc dưới trái: icon tiền v6 + số, không nền
	local ws = math.floor(64 * k)
	local wallet = make("Frame", root, { Name = "Wallet", BackgroundTransparency = 1, Size = UDim2.fromOffset(math.floor(320 * k), ws),
		Position = UDim2.fromOffset(math.floor(14 * k), h - ws - math.floor(14 * k)) })
	v6(wallet, "cash", 0, 0, ws, ws, "cash")
	local cash = title(wallet, "$" .. number(state.cash), ws + math.floor(6 * k), 0, math.floor(250 * k), math.floor(42 * k),
		math.floor(40 * k), C.green, 3.5 * k)
	local rate = title(wallet, "+$" .. number(state.data and state.data.income) .. "/s", ws + math.floor(10 * k), math.floor(40 * k),
		math.floor(200 * k), math.floor(24 * k), math.floor(22 * k), C.white, 2.5 * k)
	-- Hub / Home / Shop trên giữa
	local pw, ph, gap = math.floor(176 * k), math.floor(58 * k), math.floor(14 * k)
	local nx = math.floor((w - (3 * pw + 2 * gap)) / 2)
	local ny = math.floor(12 * k)
	navPill(root, "Hub", "hub", "Hub", "Gold", nx, ny, pw, ph, function()
		actions.travel("Hub")
	end)
	navPill(root, "Home", "home", "Home", "Blue", nx + pw + gap, ny, pw, ph, function()
		actions.travel("Home")
	end)
	navPill(root, "Shop", "shop", "Shop", "Green", nx + 2 * (pw + gap), ny, pw, ph, function()
		actions.open("Shop")
	end)
	-- góc phải trên: Codes + Profile (bánh răng)
	local cs = math.floor(50 * k)
	local gearX = w - cs - math.floor(14 * k)
	local gear = make("TextButton", root, { Name = "Nav_Profile", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(gearX, ny + 4),
		Size = UDim2.fromOffset(cs, cs), BackgroundColor3 = INK, BackgroundTransparency = 0.15 })
	round(gear, "full")
	stroke(gear, 2.5, C.white, 0.6)
	v6(gear, "settings", math.floor(cs * 0.14), math.floor(cs * 0.14), math.floor(cs * 0.72), nil, "profile")
	gear.Activated:Connect(function()
		actions.open("Profile")
	end)
	local codesW = math.floor(128 * k)
	local codes = make("TextButton", root, { Name = "Nav_Codes", Text = "", AutoButtonColor = false,
		Position = UDim2.fromOffset(gearX - codesW - math.floor(10 * k), ny + 4), Size = UDim2.fromOffset(codesW, cs),
		BackgroundColor3 = INK, BackgroundTransparency = 0.15 })
	round(codes, "full")
	stroke(codes, 2.5, C.white, 0.6)
	v6(codes, "codes", math.floor(8 * k), math.floor(cs * 0.12), math.floor(cs * 0.76), nil, "code")
	title(codes, "Codes", math.floor(cs * 0.84), 0, codesW - math.floor(cs * 0.9), cs, math.floor(cs * 0.42), C.white, 2)
	codes.Activated:Connect(function()
		actions.open("Codes")
	end)
	-- cột ô bên trái
	local size = math.floor(96 * k)
	local tgap = math.floor(12 * k)
	local colH = #LEFT_TILES * size + (#LEFT_TILES - 1) * tgap
	local top = math.max(ny + ph + math.floor(20 * k), math.floor((h - colH) / 2) - math.floor(20 * k))
	local margin = math.floor(16 * k)
	for i, spec in ipairs(LEFT_TILES) do
		local value = 0
		if spec.id == "Achievements" and state.data and (state.data.readyAchievements or 0) > 0 then
			value = "!"
		end
		v6Tile(root, spec, size, margin, top + (i - 1) * (size + tgap), value, function()
			actions.open(spec.id)
		end)
	end
	-- dưới giữa: khung ON COURT + nút BALLERS (túi) bên trái nó
	local pillX = math.floor(w / 2)
	if state.data and not panelOpen then
		renderQuests(root, w, state, actions, k)
		pillX = renderCourtPill(root, w, h, state, info, k)
	end
	local bs = math.floor(92 * k)
	local bag = make("TextButton", root, { Name = "Hud_Inventory", Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		Position = UDim2.fromOffset(pillX - bs - math.floor(18 * k), h - bs - math.floor(26 * k)), Size = UDim2.fromOffset(bs, bs) })
	local bagVis = make("Frame", bag, { Name = "Visual", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	v6(bagVis, "backpack", math.floor(bs * 0.08), 0, math.floor(bs * 0.84), math.floor(bs * 0.8), "jersey").ZIndex = 4
	centered(title(bagVis, "BALLERS", -12, bs - math.floor(bs * 0.3), bs + 24, math.floor(bs * 0.3), math.floor(bs * 0.24), C.white, 2.5)).ZIndex = 6
	badge(bagVis, state.newBallers or 0, bs - 8, 10)
	UIKit.Press(bag, bagVis)
	bag.Activated:Connect(function()
		actions.open("Inventory")
	end)
	return cash, rate, margin + size
end

---------------------------------------------------------------------------
-- Ô vật phẩm + tooltip
---------------------------------------------------------------------------
local function cell(parent, info, x, y, s, e, opts)
	local b = make("TextButton", parent, { Name = "Cell_" .. tostring(e.id), Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(s, s), BackgroundColor3 = C.white })
	round(b, 16)
	local edge = stroke(b, opts.picked and 4 or 3, opts.picked and PAL.Blue.bottom or INK)
	local col = rarity(e.rarity)
	if opts.locked then
		b.BackgroundColor3 = C.locked
		centered(title(b, "?", 0, math.floor(s * 0.12), s, math.floor(s * 0.5), math.floor(s * 0.42), C.white, 3))
		icon(b, "lock", math.floor(s * 0.26), math.floor(s * 0.37), math.floor(s * 0.6))
	else
		gradient(b, C.white:Lerp(col, 0.1), C.white:Lerp(col, 0.45))
		if (RANK[e.rarity] or 1) >= 5 then
			local g = img(b, "glow", 0, 0, s)
			if g then
				g.ImageColor3 = col
				g.ImageTransparency = 0.2
			end
		end
		local blob = img(b, "blob", math.floor(s * 0.1), math.floor(s * 0.05), math.floor(s * 0.8))
		if blob then
			blob.ImageColor3 = col
			blob.ImageTransparency = 0.3
		end
		portrait(info, b, e.id, math.floor(s * 0.1), math.floor(s * 0.02), math.floor(s * 0.8))
		stars(b, e.rarity, 5, 5, math.floor(s * 0.15))
	end
	if opts.count and opts.count > 1 then
		local t = title(b, "x" .. opts.count, s - 50, 4, 44, 22, 18, C.white, 2)
		t.TextXAlignment = Enum.TextXAlignment.Right
	end
	if opts.ribbon then
		local r = box(b, math.floor(s * 0.1), s - 48, math.floor(s * 0.8), 20, PAL.Green.bottom, "full", 2.5)
		gradient(r, PAL.Green.top, PAL.Green.bottom)
		centered(title(r, opts.ribbon, 0, 0, math.floor(s * 0.8), 20, 13, C.white, 1.5))
	end
	if opts.sub then
		centered(title(b, opts.sub, 2, s - 26, s - 4, 22, math.min(18, math.floor(s * 0.15)), C.white, 2))
	end
	if opts.onClick then
		b.Activated:Connect(opts.onClick)
	end
	return b, edge
end

-- thẻ nổi cạnh ô được chọn (trong canvas cuộn)
local function tooltip(scroll, cx, cy, s, contentW, lines, buttons)
	local tw = 210
	local th = 16 + #lines * 24 + #buttons * 46 + 6
	local x = cx + s + 8
	if x + tw > contentW then
		x = cx - tw - 8
	end
	x = math.max(0, x)
	local t = box(scroll, x, cy, tw, th, C.white, 16, 3)
	t.Name = "Tooltip"
	local y = 10
	for i, l in ipairs(lines) do
		if i == 1 then
			label(t, l.text, 12, y, tw - 24, 24, 22, l.color or C.text, true)
		else
			centered(title(t, l.text, 10, y, tw - 20, 22, 16, l.color or C.white, 2))
		end
		y = y + 24
	end
	y = y + 4
	for _, bt in ipairs(buttons) do
		button(t, bt.text, 12, y, tw - 24, 44, bt.callback, bt.enabled, bt.color)
		y = y + 46
	end
	lift(t, 20)
	return t, cy + th
end

---------------------------------------------------------------------------
-- Nội dung từng tab
---------------------------------------------------------------------------
local function grouped(items, mode)
	local by, list = {}, {}
	for _, e in ipairs(items or {}) do
		local g = by[e.id]
		if not g then
			g = { id = e.id, name = e.name, rarity = e.rarity, group = e.group, income = e.income, count = 0, court = 0, bench = {}, courtUids = {} }
			by[e.id] = g
			list[#list + 1] = g
		end
		g.count += 1
		if e.slot then
			g.court += 1
			table.insert(g.courtUids, e.uid)
		else
			table.insert(g.bench, e.uid)
		end
	end
	table.sort(list, function(a, b)
		if (a.court > 0) ~= (b.court > 0) then
			return a.court > 0
		end
		if mode == "name" then
			return a.name < b.name
		elseif mode == "income" and a.income ~= b.income then
			return a.income > b.income
		end
		local ra, rb = RANK[a.rarity] or 0, RANK[b.rarity] or 0
		if ra ~= rb then
			return ra > rb
		end
		if a.income ~= b.income then
			return a.income > b.income
		end
		return a.name < b.name
	end)
	return list
end

local function matches(state, e)
	local q = (state.search or ""):lower()
	return q == "" or (e.name .. " " .. (e.rarity or "") .. " " .. (e.group or "")):lower():find(q, 1, true) ~= nil
end

-- lưới ô vuông chung cho Ballers / Index / Skins
local function grid(scroll, sw, y, list, drawCell)
	local target = 124
	local gap = 10
	local cols = math.max(2, math.floor((sw + gap) / (target + gap)))
	local s = math.floor((sw - (cols - 1) * gap) / cols)
	local picked
	for i, e in ipairs(list) do
		local cx = ((i - 1) % cols) * (s + gap)
		local cy = y + math.floor((i - 1) / cols) * (s + gap)
		if drawCell(e, cx, cy, s) then
			picked = { x = cx, y = cy, e = e }
		end
	end
	local bottom = y + math.ceil(#list / cols) * (s + gap)
	return bottom, picked, s
end

local function renderInventory(panel, scroll, sw, state, actions, info, data)
	local list = {}
	for _, g in ipairs(grouped(data.items, state.sort)) do
		if matches(state, g) then
			list[#list + 1] = g
		end
	end
	if #list == 0 then
		centered(title(scroll, (state.search or "") ~= "" and "No matching Ballers." or "Recruit your first Baller!", 0, 20, sw, 30, 22, C.white, 2.5))
		return 60
	end
	local full = (data.equippedCount or 0) >= (data.slotsUnlocked or 1)
	local bottom, picked, s = grid(scroll, sw, 4, list, function(g, x, y, s)
		cell(scroll, info, x, y, s, g, {
			count = g.count, picked = state.pick == g.id,
			ribbon = g.court > 0 and (g.court > 1 and ("ON COURT x" .. g.court) or "ON COURT") or nil,
			sub = "$" .. number(g.income) .. "/s",
			onClick = function()
				actions.pick(g.id)
			end,
		})
		return state.pick == g.id
	end)
	if picked then
		local g = picked.e
		local buttons = {}
		if #g.bench > 0 then
			buttons[#buttons + 1] = { text = full and "COURT FULL" or "EQUIP", enabled = not full and not state.busy, color = "Green",
				callback = function()
					actions.action("EquipBaller", g.bench[1])
				end }
		end
		if g.court > 0 then
			buttons[#buttons + 1] = { text = "BENCH", enabled = not state.busy, color = "Orange", callback = function()
				actions.action("UnequipBaller", g.courtUids[1])
			end }
		end
		buttons[#buttons + 1] = { text = "INSPECT", color = "Blue", callback = function()
			actions.select({ id = g.id, name = g.name, rarity = g.rarity })
		end }
		local _, tb = tooltip(scroll, picked.x, picked.y, s, sw, {
			{ text = g.name }, { text = string.upper(g.rarity or ""), color = rarity(g.rarity) },
			{ text = "$" .. number(g.income) .. "/s  ·  owned x" .. g.count, color = C.green },
		}, buttons)
		bottom = math.max(bottom, tb + 8)
	end
	return bottom
end

local function renderIndex(scroll, sw, state, actions, info, data)
	local list = {}
	for _, e in ipairs(data.index or {}) do
		if matches(state, e) and (e.discovered or (state.search or "") == "") then
			list[#list + 1] = e
		end
	end
	local bottom, picked, s = grid(scroll, sw, 4, list, function(e, x, y, s)
		cell(scroll, info, x, y, s, e, {
			locked = not e.discovered, picked = state.pick == e.id,
			sub = e.discovered and e.name or "???",
			onClick = e.discovered and function()
				actions.pick(e.id)
			end or nil,
		})
		return state.pick == e.id and e.discovered
	end)
	if picked then
		local e = picked.e
		local _, tb = tooltip(scroll, picked.x, picked.y, s, sw, {
			{ text = e.name }, { text = string.upper(e.rarity or ""), color = rarity(e.rarity) },
			{ text = "owned x" .. (e.count or 0), color = C.green },
		}, { { text = "INSPECT", color = "Blue", callback = function()
			actions.select(e)
		end } })
		bottom = math.max(bottom, tb + 8)
	end
	return bottom
end

local function renderSkins(scroll, sw, state, actions, info, data)
	centered(title(scroll, "Owned anime Ballers can dress your R15 avatar!", 0, 2, sw, 26, 18, C.white, 2.2))
	local list = {}
	for _, e in ipairs(data.skins or {}) do
		if matches(state, e) then
			list[#list + 1] = e
		end
	end
	local bottom = grid(scroll, sw, 38, list, function(e, x, y, s)
		cell(scroll, info, x, y, s, e, {
			locked = not e.owned,
			ribbon = e.equipped and "WEARING" or nil,
			sub = e.owned and e.name or "Recruit to unlock",
			onClick = function()
				actions.select(e)
			end,
		})
		return false
	end)
	return bottom
end

local function sectionHeader(scroll, sw, y, text, iconName)
	local t = centered(label(scroll, text, 0, y, sw, 34, 28, C.text, true))
	local half = math.floor(sw / 2)
	local tw = math.floor(#text * 8.5) + 20
	icon(scroll, iconName, 30, half - tw - 34, y + 2)
	icon(scroll, iconName, 30, half + tw + 4, y + 2)
	return t
end

local function renderShop(scroll, sw, state, actions, data)
	local y = 2
	local balls = data.balls or {}
	-- Featured: quả bóng chưa có rẻ nhất
	local featured
	for _, b in ipairs(balls) do
		if not b.owned and (not featured or b.price < featured.price) then
			featured = b
		end
	end
	if featured then
		sectionHeader(scroll, sw, y, "Featured", "star")
		y = y + 42
		local hh = 150
		local hero = box(scroll, 0, y, sw, hh, C.white, 20, 4)
		local col = featured.color or rarity(featured.rarity)
		make("UIGradient", hero, { Rotation = 0, Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, col:Lerp(C.white, 0.15)), ColorSequenceKeypoint.new(0.55, Color3.fromHex("B05CFF")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("FF5FB4")) }) })
		ballArt(hero, 34, 22, 106, col)
		title(hero, featured.name .. " Ball!", 170, 18, sw - 420, 48, 40, C.white, 3.5)
		title(hero, featured.description or "A fresh look for your whole team!", 172, 70, sw - 420, 26, 20, C.gold, 2.5)
		title(hero, string.upper(featured.rarity or ""), 172, 102, 200, 22, 18, C.white, 2)
		local tag = box(hero, sw - 92, -12, 80, 30, PAL.Gold.top, 10, 3)
		tag.Rotation = 8
		centered(title(tag, "NEXT!", 0, 0, 80, 30, 18, C.white, 2))
		button(hero, "$" .. number(featured.price), sw - 220, 52, 196, 62, function()
			actions.action("BuyBall", featured.id)
		end, not state.busy and (state.cash or 0) >= featured.price, "Green", 30)
		y = y + hh + 20
	end
	sectionHeader(scroll, sw, y, "Balls", "ball")
	y = y + 44
	local gap = 12
	local cols = math.max(1, math.floor((sw + gap) / (250 + gap)))
	local cw = math.floor((sw - (cols - 1) * gap) / cols)
	local ch = 150
	for i, b in ipairs(balls) do
		local x = ((i - 1) % cols) * (cw + gap)
		local cy = y + math.floor((i - 1) / cols) * (ch + gap)
		local card = box(scroll, x, cy, cw, ch, C.white, 18, 3)
		local col = b.color or rarity(b.rarity)
		gradient(card, C.white, rarity(b.rarity):Lerp(C.white, 0.6))
		ballArt(card, 16, 20, 78, col)
		label(card, b.name, 108, 14, cw - 116, 30, 24, C.text, true)
		local pill = box(card, 108, 48, 110, 24, rarity(b.rarity), "full", 2.5)
		centered(title(pill, string.upper(b.rarity or ""), 0, 0, 110, 24, 14, C.white, 1.5))
		local text, color, enabled, kind = "$" .. number(b.price), "Gold", (state.cash or 0) >= b.price, "BuyBall"
		if b.equipped then
			text, color, enabled = "EQUIPPED", "Gray", false
		elseif b.owned then
			text, color, enabled, kind = "EQUIP", "Blue", true, "EquipBall"
		end
		button(card, state.busy and "..." or text, 108, 86, cw - 122, 50, function()
			actions.action(kind, b.id)
		end, enabled and not state.busy, color, 22)
	end
	return y + math.ceil(#balls / cols) * (ch + gap)
end

local function renderGoals(scroll, sw, state, actions, data)
	local y = 2
	centered(title(scroll, (data.readyAchievements or 0) .. " rewards ready to claim!", 0, y, sw, 28, 20, C.white, 2.5))
	y = y + 38
	local list = {}
	for _, a in ipairs(data.achievements or {}) do
		list[#list + 1] = a
	end
	table.sort(list, function(a, b)
		local function key(e)
			return e.claimed and 2 or (e.value >= e.goal and 0 or 1)
		end
		if key(a) ~= key(b) then
			return key(a) < key(b)
		end
		return a.goal < b.goal
	end)
	for _, a in ipairs(list) do
		local ready = not a.claimed and a.value >= a.goal
		local row = box(scroll, 0, y, sw, 96, C.white, 18, 3)
		if ready then
			gradient(row, Color3.fromHex("FFF6CC"), Color3.fromHex("FFD96A"))
		elseif a.claimed then
			row.BackgroundColor3 = C.locked
		end
		local sq = box(row, 12, 12, 72, 72, C.white, 16, 3)
		gradient(sq, PAL.Purple.top, PAL.Purple.bottom)
		icon(sq, STAT_ICON[a.stat] or "trophy", 58, 7, 7)
		label(row, a.name, 98, 10, sw - 330, 28, 24, C.text, true)
		label(row, a.description, 98, 38, sw - 330, 20, 15, C.muted)
		progressBar(row, 98, 62, sw - 340, 22, a.value, a.goal, number(math.min(a.value, a.goal)) .. " / " .. number(a.goal), 15)
		local r = title(row, "$" .. number(a.reward), sw - 220, 8, 200, 32, 28, C.green, 2.8)
		r.TextXAlignment = Enum.TextXAlignment.Right
		button(row, a.claimed and "CLAIMED" or ready and "CLAIM!" or "IN PROGRESS", sw - 220, 44, 200, 46, function()
			actions.action("ClaimAchievement", a.id)
		end, ready and not state.busy, ready and "Gold" or "Gray", 20)
		y = y + 106
	end
	return y
end

local function renderCodes(scroll, sw, state, actions)
	local hh = 300
	local hero = box(scroll, 0, 4, sw, hh, C.white, 22, 4)
	make("UIGradient", hero, { Rotation = 20, Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("7BF2FF")), ColorSequenceKeypoint.new(1, Color3.fromHex("2F7BFF")) }) })
	icon(hero, "code", 130, 26, 22)
	title(hero, "Got a code?", 176, 34, sw - 200, 52, 44, C.white, 3.5)
	title(hero, "Enter it below to claim a free reward!", 178, 88, sw - 200, 26, 20, C.gold, 2.5)
	local input = field(hero, "ENTER CODE HERE", state.code, 30, 166, sw - 60, 54, 22)
	local function redeem()
		actions.code(input.Text)
	end
	input.FocusLost:Connect(function(enter)
		if enter then
			redeem()
		end
	end)
	button(hero, state.busy and "CHECKING..." or "REDEEM", 30, 230, sw - 60, 60, redeem, not state.busy, "Gold", 28)
	centered(title(scroll, "Codes are not case sensitive. Follow the game for new codes!", 0, hh + 18, sw, 24, 17, C.white, 2))
	return hh + 50
end

local function renderProfile(scroll, sw, state, data)
	local hero = box(scroll, 0, 4, sw, 140, C.white, 22, 4)
	gradient(hero, PAL.Green.top, PAL.Green.bottom, 20)
	local head = make("ImageLabel", hero, { Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(110, 110),
		BackgroundColor3 = Color3.fromHex("DFF7FF"), Image = "rbxthumb://type=AvatarHeadShot&id=" .. data.profile.userId .. "&w=420&h=420" })
	round(head, "full")
	stroke(head, 4)
	title(hero, data.profile.name, 146, 26, sw - 170, 48, 40, C.white, 3.5)
	title(hero, "@" .. data.profile.username, 148, 78, sw - 170, 26, 20, C.white, 2)
	local skinName = "Original avatar"
	for _, s in ipairs(data.skins or {}) do
		if s.id == data.activeSkin then
			skinName = s.name
		end
	end
	local stats = {
		{ "ball", "Baskets made", number(data.makes) }, { "hoop", "Team shots", number(data.shots) },
		{ "index", "Collection", data.discovered .. " / " .. data.totalCatalog }, { "jersey", "Court lineup", data.equippedCount .. " / " .. data.slotsUnlocked },
		{ "cash", "Team income", "$" .. number(data.income) .. "/s" }, { "basket", "Equipped ball", data.activeBall },
		{ "skin", "Anime skin", skinName }, { "star", "Hoop tier", tostring((data.profile.hoopTier or 1)) },
	}
	local cols = sw >= 560 and 2 or 1
	local cw = math.floor((sw - (cols - 1) * 12) / cols)
	local y0 = 160
	for i, s in ipairs(stats) do
		local x = ((i - 1) % cols) * (cw + 12)
		local y = y0 + math.floor((i - 1) / cols) * 78
		local card = box(scroll, x, y, cw, 68, C.white, 16, 3)
		icon(card, s[1], 50, 10, 9)
		label(card, s[2], 70, 8, cw - 80, 22, 16, C.muted, true)
		label(card, s[3], 70, 30, cw - 80, 30, 26, C.text, true)
	end
	return y0 + math.ceil(#stats / cols) * 78
end

---------------------------------------------------------------------------
-- Bảng menu
---------------------------------------------------------------------------
local function renderBottomBar(panel, x, y, w, h, state, actions, info, data)
	local bar = box(panel, x, y, w, h, C.white, 20, 3)
	bar.Name = "BottomBar"
	if state.tab == "Inventory" then
		icon(bar, "people", 44, 12, math.floor((h - 44) / 2))
		label(bar, ("ON COURT %d/%d"):format(data.equippedCount or 0, data.slotsUnlocked or 1), 62, 0, 170, h, 22, C.text, true)
		local court = courtEntries(data)
		local cs = h - 16
		local fit = math.max(0, math.floor((w - 740) / (cs + 6)))
		local maxShown = #court > fit and math.max(0, fit - 1) or fit -- chừa 1 chỗ cho chip "+N"
		for i = 1, math.min(#court, maxShown) do
			local ring = box(bar, 230 + (i - 1) * (cs + 6), 8, cs, cs, C.white, "full", 3)
			gradient(ring, C.white, rarity(court[i].rarity):Lerp(C.white, 0.3))
			round(portrait(info, ring, court[i].id, 0, 0, cs), "full")
		end
		if #court > maxShown and fit > 0 then
			local more = box(bar, 230 + maxShown * (cs + 6), 8, cs, cs, C.bg, "full", 3)
			centered(label(more, "+" .. (#court - maxShown), 0, 0, cs, cs, 20, C.text, true))
		end
		local nxt = data.nextSlot
		if nxt then
			local ready = (data.shots or 0) >= nxt.shots and (state.cash or 0) >= nxt.cash
			local bw = 250
			local need = ("Slot %d: %s/%s shots"):format(nxt.index, number(math.min(data.shots or 0, nxt.shots)), number(nxt.shots))
			local t = label(bar, need, w - bw - 236, 0, 210, h, 15, C.muted, true)
			t.TextXAlignment = Enum.TextXAlignment.Right
			button(bar, "UNLOCK SLOT " .. nxt.index .. " - $" .. number(nxt.cash), w - bw - 10, 8, bw, h - 12, function()
				actions.action("UnlockSlot")
			end, ready and not state.busy, "Green", 17)
		else
			local t = label(bar, "All court slots unlocked!", w - 300, 0, 286, h, 18, C.muted, true)
			t.TextXAlignment = Enum.TextXAlignment.Right
		end
	else -- Index
		icon(bar, "index", 44, 12, math.floor((h - 44) / 2))
		label(bar, "DISCOVERED", 62, 0, 150, h, 20, C.text, true)
		progressBar(bar, 210, math.floor((h - 26) / 2), w - 230, 26, data.discovered or 0, data.totalCatalog or 1,
			(data.discovered or 0) .. " / " .. (data.totalCatalog or 0), 17)
	end
end

local function renderDetail(panel, pw, ph, state, actions, info)
	local e = state.selected
	local shade = make("TextButton", panel, { Name = "PreviewDismiss", Text = "", Size = UDim2.fromScale(1, 1), BackgroundColor3 = INK,
		BackgroundTransparency = 0.4, AutoButtonColor = false })
	round(shade, 24)
	shade.Activated:Connect(function()
		actions.select(nil)
	end)
	local dw, dh = math.min(pw - 24, 440), math.min(ph - 24, 560)
	local detail = box(panel, math.floor((pw - dw) / 2), math.floor((ph - dh) / 2), dw, dh, C.white, 22, 5)
	local col = rarity(e.rarity)
	gradient(detail, C.white, col:Lerp(C.white, 0.55))
	label(detail, e.name, 20, 16, dw - 90, 36, 30, C.text, true)
	title(detail, string.upper(e.rarity or ""), 20, 52, dw - 40, 22, 18, col, 2.2)
	button(detail, "X", dw - 62, 14, 48, 50, function()
		actions.select(nil)
	end, true, "Red", 24)
	local vp = make("ViewportFrame", detail, { Name = "CharacterPreview", Position = UDim2.fromOffset(16, 84), Size = UDim2.fromOffset(dw - 32, dh - 196),
		BackgroundColor3 = Color3.fromHex("E3F1FF"), Ambient = Color3.fromRGB(190, 195, 210), LightColor = Color3.fromRGB(255, 237, 216),
		LightDirection = Vector3.new(-1, -1, -1) })
	round(vp, 16)
	stroke(vp, 3)
	info.preview = { viewport = vp, id = e.id }
	centered(label(detail, "Drag to rotate  ·  scroll to zoom", 16, dh - 104, dw - 32, 20, 14, C.muted))
	if state.tab == "Skins" then
		button(detail, state.busy and "..." or e.equipped and "BACK TO MY AVATAR" or e.owned and "WEAR THIS SKIN" or "RECRUIT FIRST", 20, dh - 76, dw - 40, 60,
			function()
				actions.action(e.equipped and "UnequipSkin" or "EquipSkin", e.id)
			end, e.owned and e.available and not state.busy, "Pink", 24)
	else
		button(detail, "BACK", 20, dh - 76, dw - 40, 60, function()
			actions.select(nil)
		end, true, "Blue", 24)
	end
	lift(shade, 30)
	lift(detail, 31)
end

local function renderPanel(root, w, h, state, actions, info, leftEdge)
	local dim = make("TextButton", root, { Name = "Dismiss", Text = "", AutoButtonColor = false, Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = INK, BackgroundTransparency = 0.5 })
	dim.Activated:Connect(actions.close)
	local spec = TAB[state.tab] or TAB.Inventory
	-- kích thước: chừa chỗ cho lưới nút HUD bên trái khi màn hình đủ rộng
	local side = w >= 1000 and (leftEdge + 24) or 12
	local pw = math.min(1060, w - 2 * side)
	local ph = math.min(620, h - 110)
	local px = math.floor((w - pw) / 2)
	local py = math.floor((h - ph) / 2) + 34
	local shadow = make("Frame", root, { Name = "PanelShadow", Position = UDim2.fromOffset(px, py + 9), Size = UDim2.fromOffset(pw, ph),
		BackgroundColor3 = INK, BackgroundTransparency = 0.45 })
	round(shadow, 26)
	local panel = make("Frame", root, { Name = "MainPanel", Position = UDim2.fromOffset(px, py), Size = UDim2.fromOffset(pw, ph), BackgroundColor3 = C.bg })
	round(panel, 26)
	stroke(panel, 5)
	local pattern = img(panel, "pattern", 0, 0, pw, ph)
	if pattern then
		pattern.ScaleType = Enum.ScaleType.Tile
		pattern.TileSize = UDim2.fromOffset(150, 150)
		round(pattern, 26)
	end
	-- tiêu đề ngoài khung, góc trái trên
	local ts = 104
	icon(root, spec.icon, ts, px - 30, py - 74)
	title(root, spec.title, px + ts - 22, py - 62, math.min(520, pw - 200), 62, 56, C.white, 4.5)
	-- nút đóng
	local close = UIKit.Button(root, { name = "Close", color = "Red", size = 60, icon = "close", pos = UDim2.fromOffset(px + pw - 42, py - 26) })
	if not close.Icon then
		centered(title(close.Face, "X", 0, 0, 60, 60, 32, C.white, 2.5)).ZIndex = 8
	end
	close.Button.Activated:Connect(actions.close)
	-- thanh tab dọc
	local railW = 76
	local tabH = 62
	local railH = math.min(ph - 36, #TABS * tabH + 16)
	local rail = box(panel, 16, 18, railW, railH, C.white, 38, 4)
	rail.Name = "TabRail"
	local ts2 = math.max(44, math.min(tabH, math.floor((railH - 16) / #TABS)))
	for i, t in ipairs(TABS) do
		local active = t.id == state.tab
		local b = make("TextButton", rail, { Name = "Tab_" .. t.id, Text = "", AutoButtonColor = false, BackgroundColor3 = C.sel,
			BackgroundTransparency = active and 0 or 1, Position = UDim2.fromOffset(8, 8 + (i - 1) * ts2), Size = UDim2.fromOffset(railW - 16, ts2 - 4) })
		round(b, 16)
		if active then
			stroke(b, 3, PAL.Blue.bottom)
		end
		local s = active and ts2 - 4 or ts2 - 14
		icon(b, t.icon, s, math.floor((railW - 16 - s) / 2), math.floor((ts2 - 4 - s) / 2))
		if t.id == "Inventory" then
			badge(b, state.newBallers or 0, railW - 22, 8)
		elseif t.id == "Achievements" and state.data and (state.data.readyAchievements or 0) > 0 then
			badge(b, state.data.readyAchievements, railW - 22, 8)
		end
		b.Activated:Connect(function()
			if not active then
				actions.open(t.id)
			end
		end)
	end
	local cx = 16 + railW + 16
	local cw = pw - cx - 18
	local info2 = { root = root, panel = panel }
	if not state.data then
		centered(title(panel, state.error or "Loading your collection...", cx, 120, cw, 40, 26, C.white, 2.5))
		button(panel, "RETRY", cx + math.floor(cw / 2) - 80, 180, 160, 54, actions.refresh, true, "Blue")
		return info2
	end
	local data = state.data
	-- thanh công cụ trên: sắp xếp + tìm kiếm (các tab dạng lưới)
	local top = 20
	local listTab = state.tab == "Inventory" or state.tab == "Index" or state.tab == "Skins"
	if listTab then
		if state.tab == "Inventory" then
			local sb = make("TextButton", panel, { Name = "Sort", Text = "", AutoButtonColor = false, Position = UDim2.fromOffset(cx, top),
				Size = UDim2.fromOffset(170, 46), BackgroundColor3 = C.white })
			round(sb, "full")
			stroke(sb, 3)
			icon(sb, "sort", 34, 12, 6)
			label(sb, SORTS[state.sort or "rarity"] or "RARITY", 52, 0, 110, 46, 20, C.text, true)
			sb.Activated:Connect(actions.sort)
		end
		local sw = math.min(340, cw - 190)
		local input = field(panel, "Search", state.search, cx + cw - sw, top, sw, 46)
		input:FindFirstChildOfClass("UIPadding").PaddingLeft = UDim.new(0, 48)
		icon(input, "search", 30, -38, 6)
		input.FocusLost:Connect(function()
			if input.Text ~= (state.search or "") then
				actions.search(input.Text)
			end
		end)
		top = top + 58
	end
	local hasBottom = state.tab == "Inventory" or state.tab == "Index"
	local barH = 64
	local scrollH = ph - top - 18 - (hasBottom and (barH + 12) or 0)
	local scroll = scroller(panel, cx, top, cw, scrollH)
	local sw = cw - 14
	local y = 0
	if state.tab == "Inventory" then
		y = renderInventory(panel, scroll, sw, state, actions, info, data)
	elseif state.tab == "Index" then
		y = renderIndex(scroll, sw, state, actions, info, data)
	elseif state.tab == "Skins" then
		y = renderSkins(scroll, sw, state, actions, info, data)
	elseif state.tab == "Shop" then
		y = renderShop(scroll, sw, state, actions, data)
	elseif state.tab == "Achievements" then
		y = renderGoals(scroll, sw, state, actions, data)
	elseif state.tab == "Codes" then
		y = renderCodes(scroll, sw, state, actions)
	else
		y = renderProfile(scroll, sw, state, data)
	end
	scroll.CanvasSize = UDim2.fromOffset(0, y + 16)
	if hasBottom then
		renderBottomBar(panel, cx, ph - 18 - barH, cw, barH, state, actions, info, data)
	end
	if state.selected then
		renderDetail(panel, pw, ph, state, actions, info)
	end
	return info2
end

function View.Render(parent, w, h, state, actions)
	local root = make("Frame", parent, { Name = "MenuRoot", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
	local k = math.clamp(math.min(w / 1280, h / 720), 0.6, 1.2)
	local info = { root = root, portraits = {} }
	local panelOpen = state.tab ~= nil
	-- bảng vẽ trước; lưới nút HUD vẽ sau (nằm trên lớp mờ, vẫn bấm đổi tab được)
	local leftEdge = math.floor(16 * k) + math.floor(96 * k) -- cột ô HUD v6 bên trái
	if panelOpen then
		local p = renderPanel(root, w, h, state, actions, info, leftEdge)
		info.panel = p.panel
	end
	if not panelOpen or w >= 1000 then
		info.cash, info.rate = renderHud(root, w, h, state, actions, k, info, panelOpen)
	else
		-- màn hình hẹp khi mở bảng: vẫn trả về nhãn tiền (ẩn) để HUD.client cập nhật
		info.cash = make("TextLabel", root, { Visible = false })
		info.rate = make("TextLabel", root, { Visible = false })
	end
	return info
end
return View
