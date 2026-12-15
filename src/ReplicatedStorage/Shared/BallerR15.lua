--[[
	BallerR15 — thân R15 blocky chuẩn Roblox cho Baller (pipeline D, giai đoạn P1).

	Server:
	  BallerR15.Prewarm(records)        tạo sẵn template cho các bản ghi có `look` (gọi lúc khởi động, có yield)
	  BallerR15.Build(spec) -> Model?   clone template (không yield); nil nếu chưa có template -> dùng rig cũ
	Server + client (BallerRig chuyển lời gọi sang đây khi model có attribute RigType = "R15"):
	  BallerR15.Place(model, baseCFrame) · Pose(model, pose) · Hand(model, side, pose) · BothHands(model, pose)

	Tư thế: cùng tham số với rig cũ (armL/armR, elbowL/elbowR, crouch, jump, lean, armSpreadL/R),
	áp lên Motor6D.Transform. Vị trí tay tính bằng FK từ C0/C1, không phụ thuộc engine đã cập nhật hay chưa.

	Placeholder P1 (sẽ thay ở P3):
	  - áo / quần vẽ bằng SurfaceGui trên các mặt khối (sau này là Shirt/Pants 585x559)
	  - tóc là item miễn phí do Roblox tạo (HairAccessory id), mặt là mặt mặc định
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local BallerAssets = require(script.Parent:WaitForChild("Config"):WaitForChild("BallerAssets"))

local BallerR15 = {}

local WHITE = Color3.new(1, 1, 1)
local TEMPLATE_FOLDER = "BallerR15Templates"

---------------------------------------------------------------------------
-- Template (server)
---------------------------------------------------------------------------
local templates = {}

-- Template nằm trong ReplicatedStorage để client cũng dựng được Baller (cutscene tuyển quân)
local function templateFolder()
	local RS = game:GetService("ReplicatedStorage")
	local f = RS:FindFirstChild(TEMPLATE_FOLDER)
	if not f then
		f = Instance.new("Folder")
		f.Name = TEMPLATE_FOLDER
		f.Parent = RS
	end
	return f
end

local function describe(record)
	local d = Instance.new("HumanoidDescription")
	local look = record.look or {}
	if look.hair then
		d.HairAccessory = tostring(look.hair)
	end
	if look.hat then
		d.HatAccessory = tostring(look.hat)
	end
	if look.face then
		d.Face = look.face
	end
	return d
end

local function createModel(desc)
	local ok, m = pcall(function()
		return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R15)
	end)
	if not ok then
		ok, m = pcall(function()
			return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
		end)
	end
	return ok and m or nil, (not ok) and m or nil
end

-- Khớp R15 có thể là Motor6D (rig cũ) hoặc AnimationConstraint (bản nâng cấp khớp avatar của Roblox).
-- Cả hai: Part1 = Part0 * C0 * Transform * C1:Inverse(). Với AnimationConstraint, C0/C1 = CFrame của Attachment0/1.
local function isJoint(d)
	return d:IsA("Motor6D") or d:IsA("AnimationConstraint")
end

local function frames(joint)
	if joint:IsA("Motor6D") then
		return joint.C0, joint.C1
	end
	return joint.Attachment0.CFrame, joint.Attachment1.CFrame
end
BallerR15.Frames = frames

-- chiều dài chân (khớp hông -> khớp cổ chân) tính từ C0/C1, dùng cho crouch
local function legLength(m)
	local hip = m.LeftUpperLeg:FindFirstChild("LeftHip")
	local knee = m.LeftLowerLeg:FindFirstChild("LeftKnee")
	local ankle = m.LeftFoot:FindFirstChild("LeftAnkle")
	if not (hip and knee and ankle) then
		return 2
	end
	local h0, h1 = frames(hip)
	local k0, k1 = frames(knee)
	local a0 = frames(ankle)
	local hipJ = h0
	local upper = hipJ * h1:Inverse()
	local kneeJ = upper * k0
	local lower = kneeJ * k1:Inverse()
	local ankleJ = lower * a0
	return (hipJ.Position - ankleJ.Position).Magnitude
end

local function prepare(m, record)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Animator") or d:IsA("BodyColors") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
			d.Massless = true
			d.Anchored = false
		end
	end
	local hum = m:FindFirstChildOfClass("Humanoid")
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.NameDisplayDistance = 0
	hum.BreakJointsOnDeath = false
	hum.RequiresNeck = false
	pcall(function()
		hum.EvaluateStateMachine = false -- NPC đứng yên, không cần state machine (tiết kiệm CPU với 80 NPC)
	end)
	-- Khớp: AnimationConstraint phải ở chế độ kinematic (cứng như Motor6D) vì chỉ HumanoidRootPart được anchor.
	-- Nếu model chưa có khớp nào thì dựng từ RigAttachment. Phụ kiện thiếu mối hàn thì hàn theo attachment cùng tên.
	local motors = 0
	for _, d in ipairs(m:GetDescendants()) do
		if isJoint(d) then
			motors = motors + 1
			if d:IsA("AnimationConstraint") then
				d.IsKinematic = true
			end
		end
	end
	if motors == 0 then
		pcall(function()
			hum:BuildRigFromAttachments()
		end)
	end
	local look = record.look or {}
	-- Nhân vật dựng trong Blender: ẩn 15 khúc R15, hàn mesh của từng khúc vào (khung xương + animation giữ nguyên)
	local castKey = look.cast
	local castOk = castKey and BallerAssets.Resolve("cast_" .. castKey .. "_Head") ~= nil
	if castOk then
		local bodyTex = BallerAssets.Resolve("cast_" .. castKey .. "_body") or ""
		local headTex = BallerAssets.Resolve("cast_" .. castKey .. "_head_default") or ""
		for _, partName in ipairs(BallerAssets.CastParts) do
			local p = m:FindFirstChild(partName)
			local meshId = BallerAssets.Resolve("cast_" .. castKey .. "_" .. partName)
			if p and meshId then
				p.Transparency = 1
				for _, c in ipairs(p:GetChildren()) do
					if c:IsA("Decal") or c:IsA("FaceControls") or c:IsA("SurfaceAppearance") then
						c:Destroy()
					end
				end
				local sk = Instance.new("Part")
				sk.Name = "Skin_" .. partName
				sk.Size = p.Size
				sk.CanCollide, sk.CanTouch, sk.CanQuery, sk.Massless = false, false, false, true
				sk.CFrame = p.CFrame
				local sm = Instance.new("SpecialMesh")
				sm.MeshType = Enum.MeshType.FileMesh
				sm.MeshId = meshId
				sm.TextureId = partName == "Head" and headTex or bodyTex
				sm.Parent = sk
				local w = Instance.new("Weld")
				w.Part0 = p
				w.Part1 = sk
				w.Parent = sk
				sk.Parent = m
			end
		end
		-- khúc dựng sẵn ngoài 15 khúc (Hair, Tail...; texture riêng): gắn cùng tâm với khúc thân tương ứng
		for _, ex in ipairs(BallerAssets.CastExtras) do
			local exMesh = BallerAssets.Resolve("cast_" .. castKey .. "_" .. ex.name)
			local host = m:FindFirstChild(ex.attach)
			if exMesh and host then
				local hp = Instance.new("Part")
				hp.Name = "Skin_" .. ex.name
				hp.Size = host.Size
				hp.CanCollide, hp.CanTouch, hp.CanQuery, hp.Massless = false, false, false, true
				hp.CFrame = host.CFrame
				local sm = Instance.new("SpecialMesh")
				sm.MeshType = Enum.MeshType.FileMesh
				sm.MeshId = exMesh
				sm.TextureId = BallerAssets.Resolve("cast_" .. castKey .. "_" .. string.lower(ex.name)) or ""
				sm.Parent = hp
				local w = Instance.new("Weld")
				w.Part0 = host
				w.Part1 = hp
				w.Parent = hp
				hp.Parent = m
			end
		end
		for _, e in ipairs({ "default", "Determined", "Hype" }) do
			m:SetAttribute("FaceTex_" .. e, BallerAssets.Resolve("cast_" .. castKey .. "_head_" .. e))
		end
		-- bỏ phụ kiện Roblox (tóc...) nếu có
		for _, c in ipairs(m:GetChildren()) do
			if c:IsA("Accessory") or c:IsA("Shirt") or c:IsA("Pants") then
				c:Destroy()
			end
		end
		m:SetAttribute("Cast", castKey)
		if look.idle then
			m:SetAttribute("IdleClip", look.idle) -- clip đứng chờ riêng (BallerAnims), vd. khỉ đột chống tay
		end
	end
	-- Phụ kiện mesh tự làm (BallerAssets): tâm mesh = tâm đầu, nên attachment của Handle = attachment cùng tên trên đầu
	local head = m:FindFirstChild("Head")
	local headScale = head and head.Size.X / 1.2 or 1
	for _, a in ipairs(castOk and {} or look.acc or {}) do
		local meshId = BallerAssets.Resolve(a.mesh)
		local bodyAtt = head and head:FindFirstChild(a.attach or "FaceFrontAttachment")
		if meshId and bodyAtt then
			local acc = Instance.new("Accessory")
			acc.Name = "Acc_" .. a.mesh
			local h = Instance.new("Part")
			h.Name = "Handle"
			h.Size = Vector3.new(1, 1, 1)
			h.CanCollide, h.CanTouch, h.CanQuery, h.Massless = false, false, false, true
			h.Color = a.color and Color3.fromHex(a.color) or Color3.new(1, 1, 1)
			h.Transparency = a.transparency or 0
			h.Reflectance = a.reflectance or 0
			h.Material = Enum.Material.SmoothPlastic
			h.CastShadow = (a.transparency or 0) < 0.3
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.FileMesh
			sm.MeshId = meshId
			sm.TextureId = a.tex and BallerAssets.Resolve(a.tex) or ""
			sm.Scale = Vector3.new(1, 1, 1) * headScale * (a.scale or 1)
			sm.Parent = h
			local att = Instance.new("Attachment")
			att.Name = bodyAtt.Name
			att.CFrame = bodyAtt.CFrame -- Handle trùng tâm đầu
			att.Parent = h
			h.Parent = acc
			acc.Parent = m
		elseif a.mesh then
			warn("[BallerR15] accessory " .. tostring(a.mesh) .. " skipped (no asset id / not in Studio)")
		end
	end
	for _, acc in ipairs(m:GetChildren()) do
		local handle = acc:IsA("Accessory") and acc:FindFirstChild("Handle")
		local joined = handle and (handle:FindFirstChildWhichIsA("JointInstance") or handle:FindFirstChildWhichIsA("RigidConstraint")
			or handle:FindFirstChildWhichIsA("WeldConstraint"))
		if handle and not joined then
			for _, att in ipairs(handle:GetChildren()) do
				if att:IsA("Attachment") then
					local body
					for _, p in ipairs(m:GetChildren()) do
						if p:IsA("BasePart") and p:FindFirstChild(att.Name) then
							body = p:FindFirstChild(att.Name)
							break
						end
					end
					if body then
						local w = Instance.new("Weld")
						w.Name = "AccessoryWeld"
						w.Part0 = handle
						w.Part1 = body.Parent
						w.C0 = att.CFrame
						w.C1 = body.CFrame
						w.Parent = handle
						break
					end
				end
			end
		end
	end
	motors = 0
	for _, d in ipairs(m:GetDescendants()) do
		if isJoint(d) then
			motors = motors + 1
		end
	end
	m:SetAttribute("Motors", motors)

	-- Đầu mặc định hiện nay là dynamic head (mặt nướng sẵn trong texture + FaceControls).
	-- Pipeline của ta dùng decal 2D: bỏ texture/FaceControls, gắn decal mặt lấy từ asset Face (Roblox, miễn phí).
	-- Decal trên MeshPart bám theo UV của mesh; đầu mặc định (dynamic head) có UV dạng atlas nên decal bị méo.
	-- Thay bằng đầu Roblox cổ điển (SpecialMesh Head) hàn vào Head: decal chiếu thẳng mặt trước như avatar classic.
	local faceHost
	local function clearHeadFace()
		for _, c in ipairs(head:GetChildren()) do
			if c:IsA("FaceControls") or c:IsA("Decal") then
				c:Destroy()
			end
		end
		pcall(function()
			head.TextureID = ""
		end)
		if not faceHost then
			faceHost = Instance.new("Part")
			faceHost.Name = "FaceHead"
			faceHost.Size = head.Size
			faceHost.CanCollide, faceHost.CanTouch, faceHost.CanQuery, faceHost.Massless = false, false, false, true
			faceHost.Material = Enum.Material.SmoothPlastic
			faceHost.CFrame = head.CFrame
			local sm = Instance.new("SpecialMesh")
			sm.MeshType = Enum.MeshType.Head
			sm.Scale = Vector3.new(1, 1, 1) * (look.headScale or 1.0)
			sm.Parent = faceHost
			local w = Instance.new("Weld")
			w.Part0 = head
			w.Part1 = faceHost
			w.Parent = faceHost
			faceHost.Parent = m
			head.Transparency = 1
		end
		return faceHost
	end
	local faceDone = false
	if head and look.faces and not castOk then
		local def = BallerAssets.Resolve(look.faces.default)
		if def then
			local host = clearHeadFace()
			local decal = Instance.new("Decal")
			decal.Name = "face"
			decal.Face = Enum.NormalId.Front
			decal.Texture = def
			decal.Parent = host
			for k, v in pairs(look.faces) do
				m:SetAttribute("FaceTex_" .. k, BallerAssets.Resolve(v))
			end
			faceDone = true
		end
	end
	-- quần áo classic (Shirt/Pants trên R15 cần Humanoid — đã có)
	local clothed = castOk == true
	for _, kind in ipairs(castOk and {} or { "Shirt", "Pants" }) do
		local key = look[string.lower(kind)]
		local tex = key and BallerAssets.Resolve(key)
		if tex then
			local c = Instance.new(kind)
			c.Name = kind
			c[kind .. "Template"] = tex
			c.Parent = m
			clothed = true
		end
	end
	m:SetAttribute("Clothed", clothed)
	local faceId = look.face
	if head and faceId and not faceDone and not castOk then
		local decal
		local ok, asset = pcall(function()
			return game:GetService("InsertService"):LoadAsset(faceId)
		end)
		if ok and asset then
			decal = asset:FindFirstChildWhichIsA("Decal", true)
			if decal then
				decal = decal:Clone()
			end
			asset:Destroy()
		end
		if decal then
			local host = clearHeadFace()
			decal.Name = "face"
			decal.Face = Enum.NormalId.Front
			decal.Parent = host
		else
			warn("[BallerR15] face " .. tostring(faceId) .. " could not be loaded: " .. tostring(asset))
		end
	end
	local hrp = m.HumanoidRootPart
	hrp.Anchored = true
	hrp.Transparency = 1
	m.PrimaryPart = hrp
	m:SetAttribute("RigType", "R15")
	m:SetAttribute("HipOffset", hum.HipHeight + hrp.Size.Y / 2)
	m:SetAttribute("LegLen", legLength(m))
	m.Name = record.name
end

-- Dùng cho tool (Edit mode): đo chiều dài chân và bật kinematic cho rig R15 bất kỳ
function BallerR15.PrepareTestRig(m)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("AnimationConstraint") then
			d.IsKinematic = true
		end
	end
	m:SetAttribute("LegLen", legLength(m))
	m:SetAttribute("RigType", "R15")
	return m
end

function BallerR15.Prewarm(records)
	if not RunService:IsServer() then
		return
	end
	local folder = templateFolder()
	local made, failed = 0, 0
	for _, record in ipairs(records) do
		if record.look and not templates[record.id] then
			local m, err = createModel(describe(record))
			if m then
				prepare(m, record)
				m:SetAttribute("RecordId", record.id)
				m.Parent = folder
				templates[record.id] = m
				made = made + 1
				print(("[BallerR15] %s motors=%d legLen=%.2f hip=%.2f"):format(record.id, m:GetAttribute("Motors"),
					m:GetAttribute("LegLen"), m:GetAttribute("HipOffset")))
			else
				failed = failed + 1
				warn("[BallerR15] template failed for " .. record.id .. ": " .. tostring(err))
			end
		end
	end
	print(("[BallerR15] templates ready: %d (failed %d)"):format(made, failed))
end

-- Đổi biểu cảm: decal theo FaceTex_<tên>, không có thì về mặt mặc định
function BallerR15.SetFace(model, faceName)
	local skin = model:FindFirstChild("Skin_Head")
	if skin then
		local tex = model:GetAttribute("FaceTex_" .. tostring(faceName)) or model:GetAttribute("FaceTex_default")
		local sm = skin:FindFirstChildOfClass("SpecialMesh")
		if sm and tex then
			sm.TextureId = tex
		end
		return
	end
	local head = model:FindFirstChild("FaceHead") or model:FindFirstChild("Head")
	local decal = head and head:FindFirstChild("face")
	local tex = model:GetAttribute("FaceTex_" .. tostring(faceName)) or model:GetAttribute("FaceTex_default")
	if decal and tex then
		decal.Texture = tex
	end
end

function BallerR15.Has(id)
	return templates[id] ~= nil
end

---------------------------------------------------------------------------
-- "In" áo bằng SurfaceGui (placeholder cho Shirt/Pants)
---------------------------------------------------------------------------
local function gui(part, face)
	local g = Instance.new("SurfaceGui")
	g.Name = "Paint_" .. face.Name
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 1
	g.MaxDistance = 140
	g.Parent = part
	return g
end

local function rect(g, x, y, w, h, color, rot)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	f.Rotation = rot or 0
	f.Parent = g
	return f
end

local function number(g, n, y, h, color, stroke)
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, y)
	t.Size = UDim2.fromScale(0.7, h)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.Text = tostring(n)
	t.TextColor3 = color
	t.TextStrokeColor3 = stroke
	t.TextStrokeTransparency = 0.2
	t.Parent = g
	return t
end

local function paintJersey(m, spec)
	local torso = m.UpperTorso
	local trim, jersey = spec.Trim, spec.Jersey
	torso.Color = jersey
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = gui(torso, face)
		-- cổ chữ V + viền nách hai bên + viền gấu
		rect(g, 0.43, 0.08, 0.05, 0.22, trim, -35)
		rect(g, 0.57, 0.08, 0.05, 0.22, trim, 35)
		rect(g, 0.02, 0.28, 0.04, 0.56, trim)
		rect(g, 0.98, 0.28, 0.04, 0.56, trim)
		rect(g, 0.5, 0.96, 1, 0.06, trim)
		if (spec.Number or 0) > 0 then
			number(g, spec.Number, face == Enum.NormalId.Front and 0.55 or 0.5, face == Enum.NormalId.Front and 0.5 or 0.62, trim, WHITE)
		end
	end
end

local function paintShorts(m, spec)
	local shorts, trim = spec.Shorts, spec.Trim
	m.LowerTorso.Color = shorts
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		rect(gui(m.LowerTorso, face), 0.5, 0.1, 1, 0.2, trim) -- cạp quần
	end
	-- Thân R15 mặc định là mesh skinned: mesh của UpperLeg phủ cả ống chân, LowerLeg/Foot nằm khuất bên trong.
	-- Nên chân để màu da, quần short "in" lên 4 mặt hộp của UpperLeg (khớp với nửa trên ống chân khi đứng).
	for _, side in ipairs({ "Left", "Right" }) do
		local leg = m[side .. "UpperLeg"]
		leg.Color = spec.Skin
		local outer = side == "Left" and Enum.NormalId.Left or Enum.NormalId.Right
		for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }) do
			local g = gui(leg, face)
			rect(g, 0.5, 0.42, 1, 0.84, shorts)
			rect(g, 0.5, 0.86, 1, 0.06, trim) -- viền gấu quần
			if face == outer then
				rect(g, 0.5, 0.42, 0.16, 0.84, trim) -- sọc dọc mặt ngoài
			end
		end
	end
end

local function paintLegsAndShoes(m, spec)
	for _, side in ipairs({ "Left", "Right" }) do
		m[side .. "LowerLeg"].Color = spec.Skin
		m[side .. "Foot"].Color = spec.Skin
		local faces = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }
		if spec.Socks then -- tất cao: phủ 70% dưới của cẳng chân
			for _, face in ipairs(faces) do
				rect(gui(m[side .. "LowerLeg"], face), 0.5, 0.65, 1, 0.7, spec.Socks)
			end
		end
		for _, face in ipairs(faces) do -- giày: in lên hộp bàn chân, đế trắng
			local g = gui(m[side .. "Foot"], face)
			rect(g, 0.5, 0.4, 1, 0.8, spec.Shoes)
			rect(g, 0.5, 0.9, 1, 0.2, WHITE)
		end
	end
end

function BallerR15.Build(spec)
	local t = templates[spec.Id]
	if not t then
		-- client, hoặc module được require lại ở môi trường khác (vd. tool Run Script): tìm template đã lưu
		local f = game:GetService("ReplicatedStorage"):FindFirstChild(TEMPLATE_FOLDER)
		for _, c in ipairs(f and f:GetChildren() or {}) do
			if c:GetAttribute("RecordId") == spec.Id then
				t = c
				templates[spec.Id] = c
				break
			end
		end
	end
	if not t then
		return nil
	end
	local m = t:Clone()
	local skin = spec.Skin
	for _, n in ipairs({ "Head", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand" }) do
		m[n].Color = skin
	end
	if m:FindFirstChild("FaceHead") then
		m.FaceHead.Color = skin
	end
	if spec.Sleeve then
		m.LeftUpperArm.Color = spec.Sleeve
		m.RightUpperArm.Color = spec.Sleeve
	end
	if m:GetAttribute("Clothed") then
		-- áo/quần là texture Shirt/Pants: thân để màu da, phần trong suốt của texture lộ da
		for _, n in ipairs({ "UpperTorso", "LowerTorso", "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot" }) do
			m[n].Color = skin
		end
	else
		paintJersey(m, spec)
		paintShorts(m, spec)
		paintLegsAndShoes(m, spec)
	end
	m:SetAttribute("Scale", 1)
	m:SetAttribute("TW", 1)
	m:SetAttribute("LW", 1)
	m:SetAttribute("Face", spec.Face or "Smile")
	m:SetAttribute("Skin", skin)
	return m
end

---------------------------------------------------------------------------
-- Tư thế (Motor6D.Transform) + FK
---------------------------------------------------------------------------
local JOINTS = {
	Root = "LowerTorso", Waist = "UpperTorso", Neck = "Head",
	LeftShoulder = "LeftUpperArm", LeftElbow = "LeftLowerArm", LeftWrist = "LeftHand",
	RightShoulder = "RightUpperArm", RightElbow = "RightLowerArm", RightWrist = "RightHand",
	LeftHip = "LeftUpperLeg", LeftKnee = "LeftLowerLeg", LeftAnkle = "LeftFoot",
	RightHip = "RightUpperLeg", RightKnee = "RightLowerLeg", RightAnkle = "RightFoot",
}
local cache = setmetatable({}, { __mode = "k" })

local function joints(model)
	local j = cache[model]
	if j then
		return j
	end
	j = {}
	for name, partName in pairs(JOINTS) do
		local p = model:FindFirstChild(partName)
		local motor = p and p:FindFirstChild(name)
		if not (motor and isJoint(motor)) then
			return nil
		end
		local c0, c1 = frames(motor)
		j[name] = { obj = motor, C0 = c0, C1 = c1, R = c0.Rotation }
	end
	j.hrp = model:FindFirstChild("HumanoidRootPart")
	j.gripL = model.LeftHand:FindFirstChild("LeftGripAttachment")
	j.gripR = model.RightHand:FindFirstChild("RightGripAttachment")
	cache[model] = j
	return j
end

-- M: biến đổi mong muốn trong hệ trục của part cha, quanh điểm khớp -> Transform trong hệ C0
local function toTransform(joint, M)
	local r = joint.R
	return r:Inverse() * M * r
end

local ID = CFrame.identity
local AnimeStances = require(script.Parent:WaitForChild("AnimeStances"))

-- Độ cao thấp nhất của hai bàn chân (hệ HumanoidRootPart) khi các khớp nhận M cho trước (nil = tư thế nghỉ)
local LEGS = {
	{ "LeftHip", "LeftKnee", "LeftAnkle", "LeftFoot" },
	{ "RightHip", "RightKnee", "RightAnkle", "RightFoot" },
}
local function feetMinY(model, j, Ms)
	local function step(name)
		local mj = j[name]
		return mj.C0 * (Ms and toTransform(mj, Ms[name]) or ID) * mj.C1:Inverse()
	end
	local root = step("Root")
	local y = math.huge
	for _, leg in ipairs(LEGS) do
		local cf = root * step(leg[1]) * step(leg[2]) * step(leg[3])
		local foot = model:FindFirstChild(leg[4])
		local h = foot and foot.Size / 2 or Vector3.new(0.5, 0.15, 0.5)
		for _, sx in ipairs({ -1, 1 }) do
			for _, sy in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					y = math.min(y, (cf * Vector3.new(sx * h.X, sy * h.Y, sz * h.Z)).Y)
				end
			end
		end
	end
	return y
end
local restFeet = setmetatable({}, { __mode = "k" })

-- Tham số tư thế (rad / stud). Giữ nguyên ý nghĩa của rig cũ, thêm vài tham số cho animation:
--   crouch, jump, lean (nghiêng ngang), back (ngả ra sau), slide (lùi gốc, stud), turn (xoay gốc)
--   armL/armR (đưa tay ra trước/lên), armSpreadL/R (dang ngang), armInL/armInR (khép tay qua trước người)
--   elbowL/R, wristL/R (gập cổ tay, âm = búng cổ tay khi ném), waist (xoay hông), waistPitch, head, headYaw
--   tuck (co chân khi đang nhảy), split (chân trước/sau: + = chân trái lên trước)
local function solve(model, pose)
	pose = pose or {}
	local legLen = model:GetAttribute("LegLen") or 2
	local crouch = math.clamp(pose.crouch or 0, 0, 0.9)
	local c = math.min(crouch, legLen * 0.6)
	local a = math.rad(8) * crouch
	local lean = pose.lean or 0
	local back = pose.back or 0
	local theta = math.acos(math.clamp((legLen - c) / legLen, -1, 1))
	local tuck = pose.tuck or 0
	local split = pose.split or 0
	local function hip(sign)
		local extra = tuck + sign * split
		return CFrame.Angles(0, 0, lean) * CFrame.Angles(a - back + theta + extra, 0, 0)
	end
	local function knee(sign)
		local extra = tuck + math.max(sign * split, 0)
		return CFrame.Angles(-2 * theta - 1.6 * extra, 0, 0)
	end
	local function ankle(sign)
		local extra = tuck * 0.6 + math.max(sign * split, 0) * 0.6
		return CFrame.Angles(theta + extra, 0, 0)
	end
	local out = {
		Root = CFrame.new(0, (pose.jump or 0) - c, pose.slide or 0) * CFrame.Angles(0, pose.turn or 0, 0)
			* CFrame.Angles(-a + back, 0, -lean),
		Waist = CFrame.Angles(pose.waistPitch or 0, pose.waist or 0, 0),
		Neck = CFrame.Angles(pose.head or 0, pose.headYaw or 0, 0),
		LeftShoulder = CFrame.Angles(pose.armL or 0, -(pose.armInL or 0), pose.armSpreadL or 0),
		RightShoulder = CFrame.Angles(pose.armR or 0, pose.armInR or 0, -(pose.armSpreadR or 0)),
		LeftElbow = CFrame.Angles(pose.elbowL or 0, 0, 0),
		RightElbow = CFrame.Angles(pose.elbowR or 0, 0, 0),
		LeftWrist = CFrame.Angles(pose.wristL or 0, 0, 0),
		RightWrist = CFrame.Angles(pose.wristR or 0, 0, 0),
		LeftHip = hip(1),
		RightHip = hip(-1),
		LeftKnee = knee(1),
		RightKnee = knee(-1),
		LeftAnkle = ankle(1),
		RightAnkle = ankle(-1),
	}
	-- raw: dáng gốc dựng trong Blender (AnimeStances[key] hoặc bảng { Joint = {x, y, z} }), các tham số trên cộng thêm
	-- trong khung của khúc đã xoay theo dáng gốc
	local raw = pose.raw
	if type(raw) == "string" then
		raw = AnimeStances[raw]
	end
	if raw then
		for name, v in pairs(raw) do
			local M = out[name]
			if M then
				out[name] = CFrame.new(M.Position) * CFrame.Angles(v[1], v[2], v[3]) * M.Rotation
			end
		end
	end
	-- ground: hạ / nâng gốc để bàn chân thấp nhất chạm sàn như lúc đứng thẳng (dáng tấn, gối khuỵu...),
	-- thay cho độ hạ của crouch; jump vẫn cộng thêm
	if pose.ground then
		local j = joints(model)
		if j then
			local r = out.Root
			out.Root = CFrame.new(r.X, 0, r.Z) * r.Rotation
			local rest = restFeet[model]
			if not rest then
				rest = feetMinY(model, j, nil)
				restFeet[model] = rest
			end
			out.Root = CFrame.new(0, rest - feetMinY(model, j, out) + (pose.jump or 0), 0) * out.Root
		end
	end
	return out
end

-- Transform của từng khớp cho một tư thế (dùng để dựng KeyframeSequence)
function BallerR15.Transforms(model, pose)
	local j = joints(model)
	if not j then
		return nil
	end
	local out = {}
	for name, M in pairs(solve(model, pose)) do
		out[name] = toTransform(j[name], M)
	end
	return out
end

-- CFrame thế giới hiện tại của bàn tay (đọc từ engine, dùng khi animation đang chạy)
function BallerR15.LiveHand(model, side)
	local hand = model:FindFirstChild(side < 0 and "LeftHand" or "RightHand")
	return hand and hand.CFrame
end

function BallerR15.Pose(model, pose)
	local j = joints(model)
	if not j then
		return
	end
	for name, M in pairs(solve(model, pose)) do
		j[name].obj.Transform = toTransform(j[name], M)
	end
end

function BallerR15.Place(model, baseCFrame)
	model:SetAttribute("BaseCF", baseCFrame)
	model:PivotTo(baseCFrame * CFrame.new(0, model:GetAttribute("HipOffset") or 3, 0))
end

-- CFrame thế giới của một part theo tư thế (không đọc vị trí từ engine)
local function fk(model, pose, chain)
	local j = joints(model)
	if not (j and j.hrp) then
		return nil
	end
	local base = model:GetAttribute("BaseCF")
	local cf = base and base * CFrame.new(0, model:GetAttribute("HipOffset") or 3, 0) or j.hrp.CFrame
	local Ms = solve(model, pose)
	for _, name in ipairs(chain) do
		local motor = j[name]
		cf = cf * motor.C0 * toTransform(motor, Ms[name]) * motor.C1:Inverse()
	end
	return cf, j
end

local ARM = {
	[-1] = { "Root", "Waist", "LeftShoulder", "LeftElbow", "LeftWrist" },
	[1] = { "Root", "Waist", "RightShoulder", "RightElbow", "RightWrist" },
}

function BallerR15.Hand(model, side, pose)
	local s = side < 0 and -1 or 1
	local handCF, j = fk(model, pose, ARM[s])
	if not handCF then
		return nil
	end
	local grip = s < 0 and j.gripL or j.gripR
	return (handCF * (grip and grip.CFrame or CFrame.new(0, -0.15, 0))).Position
end

function BallerR15.BothHands(model, pose)
	local l, r = BallerR15.Hand(model, -1, pose), BallerR15.Hand(model, 1, pose)
	local base = model:GetAttribute("BaseCF")
	return (l + r) / 2 + base.LookVector * 0.5
end

-- Avatar R15 của người chơi (client): đo chân + độ cao hông để Pose / Hand dùng được.
-- KHÔNG đổi gì về vật lý; tư thế ghi đè Animator bằng cách gọi Pose sau bước animation (PreSimulation).
-- Trả về false nếu không phải R15 đủ 15 khớp (vd. avatar R6).
function BallerR15.PrepareAvatar(char)
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and hum.RigType == Enum.HumanoidRigType.R15 and char:FindFirstChild("LeftFoot")) then
		return false
	end
	if not char:GetAttribute("LegLen") then
		char:SetAttribute("LegLen", legLength(char))
	end
	char:SetAttribute("HipOffset", hum.HipHeight + hrp.Size.Y / 2)
	return joints(char) ~= nil
end

return BallerR15
