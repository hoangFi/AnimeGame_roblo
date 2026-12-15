-- Do hinh hoc rig R15 mac dinh (dung cho Blender): kich thuoc + vi tri tung part so voi HumanoidRootPart, va cac attachment.
-- Chay o Edit mode (Run Script). In ra Output, moi dong ngan gon de chep lai.
local Players = game:GetService("Players")
local ok, m = pcall(function()
	return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15)
end)
if not ok then
	warn("[DumpR15] " .. tostring(m))
	return
end
local hrp = m.HumanoidRootPart
local function f(v)
	return string.format("%.3f,%.3f,%.3f", v.X, v.Y, v.Z)
end
local ORDER = { "HumanoidRootPart", "LowerTorso", "UpperTorso", "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm",
	"RightLowerArm", "RightHand", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }
local hum = m:FindFirstChildOfClass("Humanoid")
print("[DumpR15] hip " .. string.format("%.3f", hum.HipHeight))
for _, n in ipairs(ORDER) do
	local p = m[n]
	local rel = hrp.CFrame:ToObjectSpace(p.CFrame)
	local rx, ry, rz = rel:ToEulerAnglesXYZ()
	print(("[DumpR15] P %s size=%s pos=%s rot=%.2f,%.2f,%.2f"):format(n, f(p.Size), f(rel.Position), math.deg(rx), math.deg(ry), math.deg(rz)))
end
for _, n in ipairs({ "Head", "UpperTorso", "LowerTorso" }) do
	local list = {}
	for _, a in ipairs(m[n]:GetChildren()) do
		if a:IsA("Attachment") and not a.Name:find("Rig") then
			list[#list + 1] = a.Name:gsub("Attachment", "") .. "=" .. f(a.Position)
		end
	end
	print("[DumpR15] A " .. n .. " " .. table.concat(list, " "))
end
m:Destroy()
