-- Thu canh tuyen quan dien anh (RecruitCutscene) voi mot Baller bat ky, khong can nem.
-- Dung khi dang Play (tab Client): Run Script file nay. Sua ID ben duoi (034 Air King, 099 Void, 100 Solarius = R15).
local ID = "001"
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Catalog = require(RS.Shared.Config.Catalog)
local me = Players.LocalPlayer
local cutscene = require(me.PlayerScripts:WaitForChild("RecruitCutscene"))
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
local rec = Catalog.ById[ID]
local t0 = os.clock()
local ok = cutscene.Play({ id = rec.id, name = rec.name, rarity = rec.rarity, group = rec.group, odds = 1234, rarityOdds = 40 }, plot, {
	onReveal = function()
		print("[DevRecruitCutscene] reveal at " .. string.format("%.2f", os.clock() - t0) .. "s")
	end,
	isDone = function()
		return os.clock() - t0 > 11
	end,
})
print("[DevRecruitCutscene] " .. rec.name .. " (" .. rec.rarity .. ") ok=" .. tostring(ok))
