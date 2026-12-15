--[[
	ServerMain: khởi động các service theo thứ tự (GDD mục 15).
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = script.Parent:WaitForChild("Services")

-- Kiểm tra catalog + bảng rổ trước khi chạy (spec mục 10: từ chối cấu hình sai)
local Recruitment = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Recruitment"))
local configOk, configErrors = Recruitment.Validate()
if not configOk then
	for _, e in ipairs(configErrors) do
		warn("[Config] " .. e)
	end
	error("[ServerMain] Catalog/Hoops config invalid: " .. #configErrors .. " error(s)")
end
local PlayerData = require(Services:WaitForChild("PlayerData"))
local PlotService = require(Services:WaitForChild("PlotService"))
local NPCService = require(Services:WaitForChild("NPCService"))
local ShowcaseService = require(Services:WaitForChild("ShowcaseService"))
local PlotBuilder = require(ReplicatedStorage.Shared:WaitForChild("PlotBuilder"))

PlotBuilder.EnsureAll()
PlayerData.Init()
NPCService.Init()
PlotService.OnClaimed(NPCService.SetupPlot)
PlotService.OnReleased(NPCService.ClearPlot)
PlotService.Init()
ShowcaseService.Init()

print("[ServerMain] Services ready")
