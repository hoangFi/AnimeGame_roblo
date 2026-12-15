-- P2: Dung khi dang Play (tab Client). Moi lan chay phat clip tiep theo cua BallerAnims tren NPC_1 (R15) trong plot cua ban.
-- Chi de xem dong tac (khong co bong). Chay DevCameraBench.lua truoc de dat camera.
local RS = game:GetService("ReplicatedStorage")
local BallerAnims = require(RS.Shared.BallerAnims)
local BallerR15 = require(RS.Shared.BallerR15)
local me = game:GetService("Players").LocalPlayer
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if me and p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
plot = plot or workspace.PlayerPlots.Plot_1
local npc = plot.NPCs:FindFirstChild("NPC_1")
if not (npc and npc:GetAttribute("RigType") == "R15") then
	warn("[DevClips] NPC_1 is not an R15 Baller")
	return
end
local ORDER = { "SetShot", "JumpShot", "Crossover", "BetweenLegs", "Fadeaway", "Signature", "Quick", "Celebrate" }
local i = (npc:GetAttribute("DevClip") or 0) % #ORDER + 1
npc:SetAttribute("DevClip", i)
local name = ORDER[i]
local anim = BallerAnims.Animation(name, function(pose)
	return BallerR15.Transforms(npc, pose)
end)
local hum = npc:FindFirstChildOfClass("Humanoid")
local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
local track = animator:LoadAnimation(anim)
track.Priority = Enum.AnimationPriority.Action3
track:Play(0.1, 1, 1)
print(("[DevClips] %s (%.2fs)"):format(name, BallerAnims.Clips[name].keys[#BallerAnims.Clips[name].keys][1]))
