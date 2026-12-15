--[[
	RecruitController (client): báo Baller mới do NPC trên sân của mình tuyển được (sự kiện Recruited).
	Thay cho ShootingController (đã bỏ ném bóng thủ công 2026-12-04, code cũ ở archive/manual_shooting).

	- Thấp hơn Config/Recruit.CutsceneMinRarity: thẻ nhỏ trượt vào góc phải trên ("NEW BALLER!", tên, rarity,
	  "1 in N") + chữ "+1 BALLER" nổi trên đầu NPC vừa tuyển. Không chặn người chơi.
	- Từ CutsceneMinRarity trở lên (mặc định Legendary): cảnh tuyển quân điện ảnh RecruitCutscene + chữ kết
	  (nhãn may mắn, "1 in N", tên hiện dần). Lỗi → reveal hub v6.
	- Hub v6 (2026-12-07, Shared/LuckyFX): Rare+ dưới ngưỡng cảnh → khung lục giác + "1 in N" giữa trên màn hình và
	  mưa lucky drop; Legendary+ → mưa lucky drop lúc Baller quay mặt lại trong cảnh.
	Các báo được xếp hàng, diễn lần lượt.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = Shared:WaitForChild("Config")
local Rarities = require(Config:WaitForChild("Rarities"))
local Recruit = require(Config:WaitForChild("Recruit"))
local UIKit = require(Shared:WaitForChild("UIKit"))
local LuckyFX = require(Shared:WaitForChild("LuckyFX"))
local Catalog = require(Config:WaitForChild("Catalog"))
local BallerLook = require(Shared:WaitForChild("BallerLook"))
local BallerR15 = require(Shared:WaitForChild("BallerR15"))
local RecruitCutscene = require(script.Parent:WaitForChild("RecruitCutscene"))
local recruitedEvent = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Recruited")

local player = Players.LocalPlayer
local plotsFolder = Workspace:WaitForChild("PlayerPlots")

local gui = Instance.new("ScreenGui")
gui.Name = "RecruitUI" -- RecruitCutscene giữ UI này hiện trong lúc chiếu
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 5
gui.Parent = player:WaitForChild("PlayerGui")

local RARITY_RANK = {}
for i, r in ipairs(Rarities.Order) do
	RARITY_RANK[r] = i
end
local CUTSCENE_RANK = RARITY_RANK[Recruit.CutsceneMinRarity] or 5
local REVEAL_RANK = RARITY_RANK.Rare -- từ Rare trở lên mới hiện khung reveal + mưa drop (Common/Uncommon quá dày)

local function tween(obj, t, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local function commas(n)
	local s = tostring(math.floor(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	return (out:gsub("^,", ""))
end

local function oddsLabel(n)
	for _, l in ipairs(Recruit.OddsLabels) do
		if n >= l.min then
			return l.text
		end
	end
	return nil
end

local function label(parent, text, size, pos, color, anchor)
	return UIKit.Label(parent, text, { size = size, pos = pos, color = color, anchor = anchor or Vector2.new(0.5, 0.5), stroke = 2.5, z = 22 })
end

local function myPlot()
	for _, p in ipairs(plotsFolder:GetChildren()) do
		if p:GetAttribute("OwnerUserId") == player.UserId then
			return p
		end
	end
end

-- tên che bằng "_" rồi mở dần từng chữ theo thứ tự ngẫu nhiên
local function typewriter(lbl, name, duration)
	local chars, hidden, shown = {}, {}, {}
	for i = 1, #name do
		local c = name:sub(i, i)
		chars[i] = c
		if c:match("%w") then
			hidden[#hidden + 1] = i
		end
	end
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

-- chờ người chơi bấm (hoặc tự đóng sau `auto` giây)
local function waitTap(root, hintPos, auto)
	local hintLbl = label(root, "tap to continue", UDim2.fromOffset(280, 26), hintPos, Color3.fromRGB(230, 230, 240))
	local done = false
	root.MouseButton1Click:Connect(function()
		done = true
	end)
	local untilT = os.clock() + auto
	while not done and os.clock() < untilT do
		hintLbl.TextTransparency = 0.35 + 0.35 * math.sin(os.clock() * 6)
		task.wait()
	end
end

-- (Thẻ NEW BALLER góc phải đã bỏ theo concept v3: Common..Epic chỉ còn "+1 BALLER" trên đầu NPC
--  + số đỏ trên nút BALLERS ở HUD.)

-- "+1 BALLER" nổi lên trên đầu NPC vừa tuyển
local function floatOverNPC(recruit)
	local plot = myPlot()
	local npc = plot and plot:FindFirstChild("NPCs") and plot.NPCs:FindFirstChild("NPC_" .. tostring(recruit.slot))
	local head = npc and (npc:FindFirstChild("Head") or npc.PrimaryPart)
	if not head then
		return
	end
	local color = Rarities.Data[recruit.rarity] and Rarities.Data[recruit.rarity].Color or Color3.new(1, 1, 1)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(170, 40)
	bb.StudsOffset = Vector3.new(0, 2.6, 0)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.MaxDistance = 90
	bb.Adornee = head
	local t = UIKit.Label(bb, "+1 BALLER", { color = color, stroke = 3 })
	bb.Parent = gui
	tween(bb, 1.6, { StudsOffset = Vector3.new(0, 5, 0) })
	task.delay(0.9, function()
		tween(t, 0.7, { TextTransparency = 1 })
	end)
	task.delay(1.7, function()
		bb:Destroy()
	end)
end

---------------------------------------------------------------------------
-- Legendary+: cảnh tuyển quân điện ảnh
---------------------------------------------------------------------------
-- chữ ở 1/3 dưới màn hình cho cảnh cuối của RecruitCutscene (Baller quay lại nhìn máy quay)
local function playCaption(recruit, onDone)
	local rank = RARITY_RANK[recruit.rarity] or 1
	local color = Rarities.Data[recruit.rarity].Color
	local root = Instance.new("TextButton")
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
			label(root, tag, UDim2.fromOffset(520, 40), UDim2.new(CX, 0, y, 0), color)
		end
		local odds = label(root, "1 in " .. commas(recruit.odds), UDim2.fromOffset(160, 26), UDim2.new(CX, 0, y + 0.065, 0))
		tween(odds, 0.25, { Size = UDim2.fromOffset(340, 54) }, Enum.EasingStyle.Back)
	end
	local nameLbl = label(root, "", UDim2.fromOffset(560, 66), UDim2.new(CX, 0, y + 0.15, 0))
	typewriter(nameLbl, string.upper(recruit.name), 0.6 + 0.1 * rank)
	local rar = label(root, string.upper(recruit.rarity) .. "  ·  " .. (recruit.group or ""), UDim2.fromOffset(200, 20),
		UDim2.new(CX, 0, y + 0.225, 0), color)
	tween(rar, 0.25, { Size = UDim2.fromOffset(460, 36) }, Enum.EasingStyle.Back)
	local flash = Instance.new("Frame") -- chớp sáng màu rarity
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 0.25
	flash.Parent = root
	tween(flash, 0.6, { BackgroundTransparency = 1 })
	task.wait(1.2)
	waitTap(root, UDim2.new(CX, 0, 0.84, 0), 3)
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

-- mặt nhân vật cho khung reveal: dựng model như ô Ballers (HUD.client) rồi nhìn thẳng vào đầu
local function portrait(recruit)
	return function(vp)
		local record = Catalog.ById[recruit.id]
		local model = record and BallerR15.Build(BallerLook.Spec(record))
		local head = model and model:FindFirstChild("Head")
		if not head then
			return -- LuckyFX hiện chữ cái đầu tên thay mặt
		end
		for _, o in ipairs(model:GetDescendants()) do
			if o:IsA("BasePart") then
				o.Anchored = true
				o.CanCollide = false
			elseif o:IsA("LuaSourceContainer") or o:IsA("BillboardGui") or o:IsA("ParticleEmitter") or o:IsA("Trail")
				or o:IsA("Beam") or o:IsA("Sound") then
				o:Destroy()
			end
		end
		local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart or head
		local look, size = root.CFrame.LookVector, head.Size
		local target = head.Position + Vector3.new(0, size.Y * 0.1, 0)
		local cam = Instance.new("Camera")
		cam.FieldOfView = 26
		cam.CFrame = CFrame.lookAt(target + look * math.max(size.X, size.Y) * 5.2 + Vector3.new(0, size.Y * 0.2, 0), target)
		cam.Parent = vp
		vp.CurrentCamera = cam
		model.Parent = vp
	end
end

-- reveal hub v6 + mưa drop; chờ hết khung rồi mới cho báo tiếp theo
local function luckyReveal(recruit)
	LuckyFX.Reveal(gui, recruit, { portrait = portrait(recruit), hold = 3.2 })
	LuckyFX.Rain(gui, recruit.rarity)
	task.wait(3.7)
end

local function playCutscene(recruit)
	local done, revealed = false, false
	local ok, err = pcall(RecruitCutscene.Play, recruit, myPlot(), {
		onReveal = function()
			revealed = true
			LuckyFX.Rain(gui, recruit.rarity)
			task.spawn(playCaption, recruit, function()
				done = true
			end)
		end,
		isDone = function()
			return done
		end,
	})
	if not ok then
		warn("[Recruit] cutscene: " .. tostring(err))
	end
	if not revealed then
		luckyReveal(recruit)
	end
end

---------------------------------------------------------------------------
-- Hàng đợi
---------------------------------------------------------------------------
local queue, running = {}, false

local function pump()
	if running then
		return
	end
	running = true
	while #queue > 0 do
		local recruit = table.remove(queue, 1)
		script:SetAttribute("LastRecruit", recruit.name .. " (" .. recruit.rarity .. ")") -- cho công cụ thử đọc
		if (RARITY_RANK[recruit.rarity] or 1) >= CUTSCENE_RANK then
			playCutscene(recruit)
		else
			floatOverNPC(recruit)
			if (RARITY_RANK[recruit.rarity] or 1) >= REVEAL_RANK then
				luckyReveal(recruit)
			else
				task.wait(0.6)
			end
		end
	end
	running = false
end

recruitedEvent.OnClientEvent:Connect(function(recruit)
	if type(recruit) ~= "table" or not recruit.name or not recruit.rarity then
		return
	end
	table.insert(queue, recruit)
	task.spawn(pump)
end)
