-- Studio, dang Play (tab Client, Command Bar): sau DevAnimeCourt.lua. Dung mot hang ban sao TINH cua 6 NPC Dragon Ball
-- tren san (truoc mat NPC_1), moi con dat o mot keyframe cua clip de soi tu the (khong co hao quang / bong).
-- Sua KIND / KEY roi chay lai: KIND = "celebrate" | "shot" | "idle"; KEY = so thu tu keyframe trong clip.
local KIND, KEY = "celebrate", 3
local RS = game:GetService("ReplicatedStorage")
local BA = require(RS.Shared.BallerAnims)
local BR = require(RS.Shared.BallerR15)
local Cat = require(RS.Shared.Config.Catalog)
local me = game:GetService("Players").LocalPlayer
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
local old = workspace:FindFirstChild("DevAnimeKeyRow")
if old then
	old:Destroy()
end
local folder = Instance.new("Folder")
folder.Name = "DevAnimeKeyRow"
folder.Parent = workspace
local base0 = plot.NPCs.NPC_1:GetAttribute("BaseCF")
local origin = base0 * CFrame.new(0, 0, -16) * CFrame.Angles(0, math.pi, 0) -- hang quay mat ve phia NPC_1
for i = 1, 6 do
	local npc = plot.NPCs:FindFirstChild("NPC_" .. i)
	local rec = npc and Cat.ById[npc:GetAttribute("CharacterId")]
	if rec and rec.look then
		local clipName = rec.look[KIND]
		local clip = BA.Clips[clipName]
		local key = clip.keys[math.min(KEY, #clip.keys)]
		local m = npc:Clone()
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("Animator") or d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d.Name:match("^Ki") then
				d:Destroy()
			end
		end
		m.Name = "Key_" .. rec.name
		m.Parent = folder
		BR.Place(m, origin * CFrame.new((i - 3.5) * 3.6, 0, 0))
		BR.Pose(m, key[2])
		print(("[KeyRow] %s %s key %d t=%.2f"):format(rec.name, clipName, math.min(KEY, #clip.keys), key[1]))
	end
end
local cam = workspace.CurrentCamera
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 55
cam.CFrame = CFrame.lookAt((origin * CFrame.new(-2, 4.5, -15)).Position, (origin * CFrame.new(0, 2.6, 0)).Position)
