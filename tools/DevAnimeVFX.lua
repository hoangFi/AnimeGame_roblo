-- Studio, dang Play (tab Client, Command Bar), SAU DevAnimeCourt.lua: lan luot soi VFX khi cua tung nhan vat Dragon Ball
-- tren san cua ban. Camera dung truoc mat tung NPC, bung suc (PowerUp) theo preset cua no, roi chuyen sang NPC tiep.
-- Chay lai bao nhieu lan cung duoc. Doi ONLY = "105" (Goko) de chi xem 1 nhan vat; HOLD = so giay moi nhan vat.
-- Cu nem rieng (Goko dich chuyen tuc thoi, Frezza sieu nang luc) chi xuat hien khi NPC tu nem tren san -> cu xem san.
local ONLY, HOLD = nil, 3
local RS = game:GetService("ReplicatedStorage")
local KiVFX = require(RS.Shared.KiVFX)
local Catalog = require(RS.Shared.Config.Catalog)
local me = game:GetService("Players").LocalPlayer

-- preset hien trong game (Catalog fx / BallerAssets.CastLook.ki); Frezza: mau tim cua cu nem sieu nang luc
local EXTRA = { ["106"] = "Violet" }
local ORDER = { "105", "104", "103", "106", "102", "101" }

local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
if not (plot and plot:FindFirstChild("NPCs")) then
	warn("[AnimeVFX] khong thay san cua ban - chay DevAnimeCourt.lua (Command Bar phia Server) truoc")
	return
end
local byId = {}
for _, npc in ipairs(plot.NPCs:GetChildren()) do
	local id = npc:GetAttribute("CharacterId")
	if id then byId[id] = npc end
end

local cam = workspace.CurrentCamera
local oldType = cam.CameraType
cam.CameraType = Enum.CameraType.Scriptable
for _, id in ipairs(ORDER) do
	local npc, rec = byId[id], Catalog.ById[id]
	if npc and (ONLY == nil or ONLY == id) then
		local preset = KiVFX.PresetFor(rec) or EXTRA[id]
		local root = npc:FindFirstChild("HumanoidRootPart") or npc.PrimaryPart
		if not preset then
			print(("[AnimeVFX] %s: chua co VFX khi trong game (chi nem thuong)"):format(rec and rec.name or id))
		elseif root then
			print(("[AnimeVFX] %s -> preset %s"):format(rec.name, preset))
			local eye = root.CFrame * CFrame.new(2.5, 2.5, 11) -- NPC tren san: -Z la sau lung (Studio 2026-12-04)
			cam.CFrame = CFrame.lookAt(eye.Position, (root.CFrame * CFrame.new(0, 1.8, 0)).Position)
			-- Idle = 0 + Destroy: khong de lai hao quang thu 2 chong len hao quang thuong truc cua ShotVisualizer
			local aura = KiVFX.PowerUp(npc, preset, { Hold = HOLD - 0.5, Idle = 0 })
			task.wait(HOLD)
			if aura then aura:Destroy() end
		end
	end
end
cam.CameraType = oldType
print("[AnimeVFX] xong")
