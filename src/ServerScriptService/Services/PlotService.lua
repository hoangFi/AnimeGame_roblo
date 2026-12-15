--[[
	PlotService: mỗi người chơi được cấp 1 plot cố định khi vào server, trả lại khi thoát.
	Đưa nhân vật về plot (OwnerSpawn) mỗi lần hồi sinh và ghi tên lên biển ở cổng.
	Remote Travel (RE "Home" | "Hub"): nút Hub / Home trên HUD v6 dịch chuyển về plot hoặc quảng trường hub.
]]

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlotService = {}

local plotsFolder
local ownerOf = {} -- player -> plot
local claimedCallbacks, releasedCallbacks = {}, {}

local function setSign(plot, text)
	local sign = plot:FindFirstChild("OwnerSign")
	local gui = sign and sign:FindFirstChildOfClass("SurfaceGui")
	local label = gui and gui:FindFirstChildOfClass("TextLabel")
	if label then
		label.Text = text
	end
end

local function sortedPlots()
	local list = {}
	for _, p in ipairs(plotsFolder:GetChildren()) do
		if p:GetAttribute("PlotId") then
			list[#list + 1] = p
		end
	end
	table.sort(list, function(a, b)
		return a:GetAttribute("PlotId") < b:GetAttribute("PlotId")
	end)
	return list
end

local function sendHome(player, character)
	local plot = ownerOf[player]
	local spawnPart = plot and plot:FindFirstChild("OwnerSpawn")
	if not (spawnPart and character) then
		return
	end
	character:WaitForChild("HumanoidRootPart", 5)
	task.wait() -- chờ Roblox đặt nhân vật xong rồi mới dịch chuyển
	character:PivotTo(spawnPart.CFrame + Vector3.new(0, 3, 0))
end

-- điểm đến hub: trước chữ WELCOME trên sàn quảng trường (HubBuilder), nhìn vào quảng trường
local function sendHub(character)
	local hub = Workspace:FindFirstChild("SocialHub")
	local mark = hub and hub:FindFirstChild("WelcomeFloorText")
	if not (mark and character and character:FindFirstChild("HumanoidRootPart")) then
		return
	end
	local pos = mark.Position + Vector3.new(0, 3.5, 6)
	character:PivotTo(CFrame.lookAt(pos, pos + Vector3.new(0, 0, 1)))
end

local lastTravel = {}
local function onTravel(player, where)
	local now = os.clock()
	if (lastTravel[player] or 0) > now - 1.5 then
		return
	end
	lastTravel[player] = now
	local character = player.Character
	if where == "Home" then
		task.spawn(sendHome, player, character)
	elseif where == "Hub" then
		sendHub(character)
	end
end

function PlotService.GetPlot(player)
	return ownerOf[player]
end

function PlotService.OnClaimed(fn)
	claimedCallbacks[#claimedCallbacks + 1] = fn
end

function PlotService.OnReleased(fn)
	releasedCallbacks[#releasedCallbacks + 1] = fn
end

function PlotService.Claim(player)
	for _, plot in ipairs(sortedPlots()) do
		if plot:GetAttribute("OwnerUserId") == 0 then
			plot:SetAttribute("OwnerUserId", player.UserId)
			plot:SetAttribute("OwnerName", player.DisplayName)
			ownerOf[player] = plot
			setSign(plot, player.DisplayName .. "'s Plot")
			for _, fn in ipairs(claimedCallbacks) do
				task.spawn(fn, player, plot)
			end
			return plot
		end
	end
	warn("[PlotService] Hết plot trống cho", player.Name)
	return nil
end

function PlotService.Release(player)
	local plot = ownerOf[player]
	if not plot then
		return
	end
	for _, fn in ipairs(releasedCallbacks) do
		fn(player, plot)
	end
	ownerOf[player] = nil
	plot:SetAttribute("OwnerUserId", 0)
	plot:SetAttribute("OwnerName", nil)
	setSign(plot, "EMPTY PLOT")
end

function PlotService.Init()
	plotsFolder = Workspace:WaitForChild("PlayerPlots")
	for _, plot in ipairs(sortedPlots()) do
		plot:SetAttribute("OwnerUserId", 0)
		setSign(plot, "EMPTY PLOT")
	end

	local function onPlayer(player)
		PlotService.Claim(player)
		player.CharacterAdded:Connect(function(character)
			sendHome(player, character)
		end)
		if player.Character then
			task.spawn(sendHome, player, player.Character)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in ipairs(Players:GetPlayers()) do
		onPlayer(p)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastTravel[player] = nil
		PlotService.Release(player)
	end)

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if not remotes then
		remotes = Instance.new("Folder")
		remotes.Name = "Remotes"
		remotes.Parent = ReplicatedStorage
	end
	local travel = remotes:FindFirstChild("Travel") or Instance.new("RemoteEvent")
	travel.Name = "Travel"
	travel.Parent = remotes
	travel.OnServerEvent:Connect(onTravel)
end

return PlotService
