-- P2: xuat cac clip BallerAnims thanh KeyframeSequence de mo bang Animation Editor (Edit mode, Run Script).
-- Lan 1: tao rig "BallerAnimRig" (R15 blocky) o workspace + luu ServerStorage/RBX_ANIMSAVES/BallerAnimRig/Baller_<Clip>.
--        Mo Avatar > Animation Editor, chon BallerAnimRig, Load -> Baller_SetShot..., chinh, Publish to Roblox -> lay ID.
--        Dan ID vao BallerAnims.PublishedIds (vd. SetShot = 123...) roi chay pack_scripts + InstallScripts.
-- Lan 2: xoa rig khoi workspace (giu lai AnimSaves). Nho Ctrl+S sau khi xong.
local Players = game:GetService("Players")
local SS = game:GetService("ServerStorage")
local RS = game:GetService("ReplicatedStorage")
local BallerR15 = require(RS.Shared.BallerR15)
local BallerAnims = require(RS.Shared.BallerAnims)

local RIG_NAME = "BallerAnimRig"
local existing = workspace:FindFirstChild(RIG_NAME)
if existing then
	existing:Destroy()
	print("[ExportAnims] rig removed from workspace (AnimSaves kept)")
	return
end

local desc = Instance.new("HumanoidDescription")
local ok, rig = pcall(function()
	return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
end)
if not ok then
	ok, rig = pcall(function()
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
end
if not ok then
	warn("[ExportAnims] cannot create rig: " .. tostring(rig))
	return
end
rig.Name = RIG_NAME
BallerR15.PrepareTestRig(rig)
rig.HumanoidRootPart.Anchored = true
rig:PivotTo(CFrame.new(0, 5, -40))
rig.Parent = workspace

local saves = SS:FindFirstChild("RBX_ANIMSAVES") or Instance.new("Folder")
saves.Name = "RBX_ANIMSAVES"
saves.Parent = SS
local folder = saves:FindFirstChild(RIG_NAME) or Instance.new("Folder")
folder.Name = RIG_NAME
folder.Parent = saves

local n = 0
for name in pairs(BallerAnims.Clips) do
	local kfs = BallerAnims.BuildSequence(name, function(pose)
		return BallerR15.Transforms(rig, pose)
	end)
	local old = folder:FindFirstChild(kfs.Name)
	if old then
		old:Destroy()
	end
	kfs.Parent = folder
	n = n + 1
end
print(("[ExportAnims] %d clips saved to ServerStorage.RBX_ANIMSAVES.%s; rig at (0,5,-40)"):format(n, RIG_NAME))
