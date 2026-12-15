-- LUOT 4 (gop y chu du an 2026-12-08 toi): toc Todo (buoi cao) + Hae-In (bob vang mai ngang) vao PLACE NHAP, moi mau 1 o, dau dat dung tam o.
-- Chay: Window > Script > Run Script trong place nhap (Baseplate) - KHONG chay trong place game.
-- Sau do: xoa Baseplate/SpawnLocation (script tu xoa), File > Export as .obj -> assets/hair_refs/toolbox/anime42/pack4/pack4.obj (thu muc rieng: export ghi de texture trung ten)
-- O thu i (1-based): tam dau = (-120 + (i-1)*6, 10, -30), khong quay. Tach bang tools/art/toolbox_pack_extract.py.
-- Mau Toolbox la noi dung khong tin cay: moi Script/LocalScript/ModuleScript bi xoa truoc khi dat vao workspace.
local PICKS = {
	{ "Todu", 109252071657882 },    -- "Aoi Todo" by Jimminy678, s0, 14 MeshParts (toc buoi cao)
	{ "Todu2", 92086576639582 },    -- "Melon_Sensei (Aoi Todo)" by coldesor, s0
	{ "Haein", 5250704673 },        -- "Blonde Short Anime Hair" by irlcs, s0
}
local BODY = { Head = true, Torso = true, ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
	HumanoidRootPart = true, UpperTorso = true, LowerTorso = true, LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
	RightUpperArm = true, RightLowerArm = true, RightHand = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
	RightUpperLeg = true, RightLowerLeg = true, RightFoot = true }
-- vi tri attachment chuan tren dau R6 (Head part 2x1x1)
local HEAD_ATT = { HairAttachment = CFrame.new(0, 0.6, 0), HatAttachment = CFrame.new(0, 0.6, 0),
	FaceFrontAttachment = CFrame.new(0, 0, -0.6), FaceCenterAttachment = CFrame.new(0, 0, 0) }

for _, n in ipairs({ "Baseplate", "SpawnLocation", "Cands", "Picks" }) do
	local o = workspace:FindFirstChild(n)
	if o then
		o:Destroy()
	end
end
local root = Instance.new("Folder")
root.Name = "Picks"
root.Parent = workspace

local function slot(i)
	return Vector3.new(-120 + (i - 1) * 6, 10, -30)
end

local function place(i, key, id)
	local ok, objs = pcall(function()
		return game:GetObjects("rbxassetid://" .. id)
	end)
	if not ok or not objs or not objs[1] then
		warn("[PICK] load failed " .. key .. " " .. tostring(objs))
		return
	end
	local m = Instance.new("Model")
	m.Name = ("%02d_%s"):format(i, key)
	local scripts = 0
	for _, o in ipairs(objs) do
		for _, d in ipairs(o:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then
				scripts += 1
				d:Destroy()
			end
		end
		if o:IsA("LuaSourceContainer") then
			scripts += 1
			o:Destroy()
		else
			o.Parent = m
		end
	end
	m.Parent = root
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Sound") or d:IsA("BillboardGui") then
			d:Destroy()
		end
	end
	local at = CFrame.new(slot(i))
	local head
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and (d.Name == "Head" or d.Name:match("_Head%d*$")) and not d:FindFirstAncestorWhichIsA("Accoutrement") then
			head = d
			break
		end
	end
	local how
	if head then
		-- ca nhan vat: dua dau ve kich co R6 chuan (Head.Size.Y = 1 voi R6, 1.2 voi dau MeshPart R15) roi dat tam dau vao o
		local target = head:IsA("MeshPart") and 1.2 or 1
		if math.abs(head.Size.Y - target) > 0.02 then
			pcall(function()
				m:ScaleTo(m:GetScale() * target / head.Size.Y)
			end)
		end
		m:PivotTo(at * head.CFrame:Inverse() * m:GetPivot())
		-- phu kien trong mau co the luu lech cho (chua gan): gan lai Handle theo attachment cua chinh dau mau
		for _, acc in ipairs(m:GetDescendants()) do
			local handle = acc:IsA("Accoutrement") and acc:FindFirstChild("Handle")
			if handle then
				for _, a in ipairs(handle:GetChildren()) do
					local ha = a:IsA("Attachment") and head:FindFirstChild(a.Name)
					local std = a:IsA("Attachment") and HEAD_ATT[a.Name]
					if ha or std then
						local cf = ha and (head.CFrame * ha.CFrame * a.CFrame:Inverse()) or (at * std * a.CFrame:Inverse())
						local delta = cf * handle.CFrame:Inverse()
						for _, d in ipairs(acc:GetDescendants()) do
							if d:IsA("BasePart") then
								d.CFrame = delta * d.CFrame
							end
						end
						break
					end
				end
			end
		end
		how = "char"
	else
		-- chi phu kien: gan Handle vao dau R6 tuong tuong o 'at' theo attachment (hoac AttachmentPoint kieu cu)
		local acc = m:FindFirstChildWhichIsA("Accoutrement", true)
		local handle = acc and acc:FindFirstChild("Handle")
		if handle then
			local cf
			for _, a in ipairs(handle:GetChildren()) do
				if a:IsA("Attachment") and HEAD_ATT[a.Name] then
					cf = at * HEAD_ATT[a.Name] * a.CFrame:Inverse()
					break
				end
			end
			cf = cf or at * CFrame.new(0, 0.5, 0) * acc.AttachmentPoint:Inverse()
			local delta = cf * handle.CFrame:Inverse()
			for _, d in ipairs(m:GetDescendants()) do
				if d:IsA("BasePart") then
					d.CFrame = delta * d.CFrame
				end
			end
			how = "acc"
		else
			local cf, size = m:GetBoundingBox()
			m:PivotTo(m:GetPivot() + (slot(i) + Vector3.new(0, 0.35, 0) - cf.Position))
			how = "bbox"
		end
	end
	-- liet ke part de chan doan (Hae-In luot 2 mat toc)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			local p = d.Position - slot(i)
			print(("PART|%s|%s|%s|%.2f,%.2f,%.2f|at %.2f,%.2f,%.2f|%s"):format(key, d.Name, d.ClassName, d.Size.X, d.Size.Y, d.Size.Z, p.X, p.Y, p.Z, d.Parent.Name))
		end
	end
	-- toc gan lam con cua part than (vd Head/Hair) -> tach ra truoc khi xoa than; "Face"/"Mask" = mat/mat na cua mau -> bo
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and not BODY[d.Name] and d.Parent:IsA("BasePart") and BODY[d.Parent.Name] then
			d.Parent = m
		end
	end
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") and (BODY[d.Name] or d.Name == "Face" or d.Name == "Mask") and not d:FindFirstAncestorWhichIsA("Accoutrement") then
			d:Destroy()
		end
	end
	-- bo phan xa dau (kiem, ao 3D...) cho khoi lan sang o ben
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			local p = d.Position - slot(i)
			if p.Y < -2.6 or math.abs(p.X) > 2.9 or math.abs(p.Z) > 2.9 then
				d:Destroy()
			end
		end
	end
	local _, size = m:GetBoundingBox()
	print(("PICK|%02d|%s|%d|%s|scripts=%d|size=%.2f,%.2f,%.2f"):format(i, key, id, how, scripts, size.X, size.Y, size.Z))
end

for i, p in ipairs(PICKS) do
	place(i, p[1], p[2])
end
local cam = workspace.CurrentCamera
cam.CFrame = CFrame.lookAt(Vector3.new(-3, 12, -110), Vector3.new(-3, 10, -30))
print("[PICK] done " .. #PICKS)
