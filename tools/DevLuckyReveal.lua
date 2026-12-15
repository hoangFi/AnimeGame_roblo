-- Preview hub v6 reveal + lucky drop rain (Shared/LuckyFX) without recruiting.
-- Use while Playing (Client tab): Run Script this file. Plays Rare -> Divine one after another.
local ID = "034" -- portrait source (Catalog id); 034 = Air King (R15 template). Ids without a template show the initial.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local Catalog = require(RS.Shared.Config.Catalog)
local LuckyFX = require(RS.Shared.LuckyFX)
local Look = require(RS.Shared.BallerLook)
local Rig = require(RS.Shared.BallerR15)
local me = Players.LocalPlayer
local gui = me.PlayerGui:FindFirstChild("RecruitUI") or me.PlayerGui
local rec = Catalog.ById[ID] or Catalog.List[1]

local function portrait(vp)
	local model = Rig.Build(Look.Spec(rec))
	local head = model and model:FindFirstChild("Head")
	if not head then
		return
	end
	for _, o in ipairs(model:GetDescendants()) do
		if o:IsA("BasePart") then
			o.Anchored = true
		elseif o:IsA("LuaSourceContainer") or o:IsA("BillboardGui") or o:IsA("ParticleEmitter") then
			o:Destroy()
		end
	end
	local root = model:FindFirstChild("HumanoidRootPart") or head
	local target = head.Position
	local cam = Instance.new("Camera")
	cam.FieldOfView = 26
	cam.CFrame = CFrame.lookAt(target + root.CFrame.LookVector * head.Size.Y * 5.2, target)
	cam.Parent = vp
	vp.CurrentCamera = cam
	model.Parent = vp
end

for i, r in ipairs({ "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine" }) do
	LuckyFX.Reveal(gui, { id = rec.id, name = rec.name, rarity = r, odds = 250 * 10 ^ i }, { portrait = portrait })
	LuckyFX.Rain(gui, r)
	print("[DevLuckyReveal] " .. r)
	task.wait(4)
end
print("[DevLuckyReveal] done")
