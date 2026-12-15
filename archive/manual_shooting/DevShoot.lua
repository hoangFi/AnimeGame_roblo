-- Dung khi dang Play (tab Client): dua nhan vat vao vong nem cua plot minh, roi tu "tha" dung luc
-- thanh timing o vung Perfect / mot vung khac, de kiem tra server cham dung.
-- Sua TARGETS ben duoi de thu cac vung khac. In ket qua ra Output.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local ShotTiming = require(RS.Shared.ShotTiming)
local Shooting = require(RS.Shared.Config.Shooting)

local TARGETS = { 0.86, 0.80, 0.73, 0.62, 0.40 } -- giua moi vung: Perfect, Great, Good, Bad, Miss

local me = Players.LocalPlayer
local controller = me.PlayerScripts:WaitForChild("ShootingController")
local release = controller:WaitForChild("DevRelease")
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
local spot = plot.ThrowSpots["Spot_" .. Shooting.SpotIndex]
local rim = plot.Hoop.Rim.Position
local pos = spot.Position + Vector3.new(0, 3, 0)
me.Character:PivotTo(CFrame.lookAt(pos, Vector3.new(rim.X, pos.Y, rim.Z)))

for i, target in ipairs(TARGETS) do
	-- cho phien moi
	local t0 = os.clock()
	while not controller:GetAttribute("SessionStart") and os.clock() - t0 < 15 do
		task.wait()
	end
	local start = controller:GetAttribute("SessionStart")
	if not start then
		warn("[DevShoot] no session")
		break
	end
	-- cho thanh di LEN qua vi tri muc tieu (nua dau chu ky), sau MinHold
	while true do
		local e = workspace:GetServerTimeNow() - start
		local phase = (e % Shooting.Period) / Shooting.Period
		if e > Shooting.MinHold and phase < 0.5 and math.abs(ShotTiming.Position(e) - target) < 0.012 then
			break
		end
		task.wait()
	end
	release:Invoke()
	task.wait(0.3)
	print(("[DevShoot] %d: aimed %.2f (%s) -> server: %s %s"):format(i, target, ShotTiming.Grade(target),
		tostring(controller:GetAttribute("LastResult")), tostring(controller:GetAttribute("LastRecruit"))))
	-- cho het cutscene (server khoa toi da ~9.5s, the reveal tu dong sau 2.5s nua)
	local t1 = os.clock()
	while controller:GetAttribute("InCutscene") and os.clock() - t1 < 20 do
		task.wait(0.1)
	end
end
local ls = me.leaderstats
print(("[DevShoot] done | Makes %d | Ballers %d"):format(ls.Makes.Value, ls.Ballers.Value))
