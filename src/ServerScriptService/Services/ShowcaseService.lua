--[[
	ShowcaseService: 8-ball displays inside each private plot Ball Upgrade counter
	(để xem trước line bóng; shop thật làm sau).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Basketballs = require(Shared:WaitForChild("Config"):WaitForChild("Basketballs"))
local BallFactory = require(Shared:WaitForChild("BallFactory"))

local ShowcaseService = {}

local TIER_COLOR = {
	Common = Color3.fromRGB(170, 170, 170), Rare = Color3.fromRGB(70, 150, 255), Epic = Color3.fromRGB(180, 90, 255),
	Legendary = Color3.fromRGB(255, 200, 40), Mythic = Color3.fromRGB(255, 70, 90), Divine = Color3.fromRGB(255, 240, 200),
}

local function label(parent, text, color, offsetY)
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(120, 40)
	bb.StudsOffset = Vector3.new(0, offsetY, 0)
	bb.MaxDistance = 60
	bb.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.TextStrokeTransparency = 0
	t.Text = text
	t.Parent = bb
	bb.Parent = parent
end

function ShowcaseService.Init()
	local plots = Workspace:WaitForChild("PlayerPlots")
	for _, plot in ipairs(plots:GetChildren()) do
		local shops = plot:FindFirstChild("Shops")
		local shop = shops and shops:FindFirstChild("BasketballShop")
		if shop then
			local old = shop:FindFirstChild("BallShowcase")
			if old then old:Destroy() end
			local display = Instance.new("Folder")
			display.Name, display.Parent = "BallShowcase", shop
			local cf = shop.Floor.CFrame
			for i, cfg in ipairs(Basketballs.List) do
				local x = ((i - 1) % 4 - 1.5) * 4.5
				local z = math.floor((i - 1) / 4) * 3 - 1
				local ball = BallFactory.Create(cfg.Id, { idle = false, size = 1.4 })
				local anchors = shop:FindFirstChild("DisplayAnchors")
				local anchor = anchors and anchors:FindFirstChild("Display_"..i)
				ball.CFrame = anchor and anchor.CFrame or cf * CFrame.new(x, 4.5, z)
				ball.Parent = display
				label(ball, cfg.Name, TIER_COLOR[cfg.Tier] or Color3.new(1,1,1), 1.1)
				ball:FindFirstChildOfClass("BillboardGui").MaxDistance = 22
			end
		end
	end
end

return ShowcaseService
