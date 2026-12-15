-- Xem thu KiVFX tren model "Goko" trong Workspace, hoac tren avatar cua ban (R6 hoac R15). Dat vao StarterPlayerScripts (LocalScript) roi Play.
--   1: bat/tat hao quang (mac dinh Ki = trang, trang thai thuong)   2: bung suc theo preset dang chon
--   3: nem bong khi bay toi truoc 25 stud     4: doi preset Ki -> Gold (toc vang + set) -> Crimson -> Violet
--   5: bat/tat camera xem thu (dung truoc mat Goko)
local RS = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local KiVFX = require(RS:WaitForChild("Shared"):WaitForChild("KiVFX"))

local order = { "Ki", "Gold", "Crimson", "Violet" }
local current = 1
local aura
local busy = false

-- Uu tien model ten "Goko" trong Workspace (Goko_R6_Rigged.fbx import bang Import 3D, dat ten Goko);
-- khong co thi dung avatar cua ban. Model can co phan goc (HumanoidRootPart hoac PrimaryPart).
local function character()
	local goko = workspace:FindFirstChild("Goko", true)
	if goko and goko:IsA("Model") and (goko:FindFirstChild("HumanoidRootPart") or goko.PrimaryPart) then
		return goko, goko:FindFirstChild("HumanoidRootPart") or goko.PrimaryPart
	end
	local c = Players.LocalPlayer.Character
	return c, c and c:FindFirstChild("HumanoidRootPart")
end

local function toggle()
	local c = character()
	if not c then return end
	if aura and not aura.dead then
		aura:Destroy()
		aura = nil
	else
		aura = KiVFX.Aura(c, order[current], 0.35)
	end
end

local function shot()
	if busy then return end
	local c, root = character()
	if not root then return end
	busy = true
	local p = order[current]
	local ball = Instance.new("Part")
	ball.Name, ball.Shape = "KiDemoBall", Enum.PartType.Ball
	ball.Size, ball.Color = Vector3.one * 1.5, Color3.fromRGB(255, 125, 20)
	ball.Anchored, ball.CanCollide, ball.CanTouch, ball.CanQuery = true, false, false, false
	local hand = root.CFrame * CFrame.new(0, 1.5, -2)
	ball.CFrame = hand
	ball.Parent = workspace
	KiVFX.PowerUp(c, p, { Hold = 1.2 })
	local stop = KiVFX.ChargeBall(ball, p)
	task.wait(0.9)
	local shell = stop()
	local trailStop = KiVFX.BallTrail(ball, p, shell)
	local a, b = hand.Position, (root.CFrame * CFrame.new(0, 8, -25)).Position
	local t0 = os.clock()
	while os.clock() - t0 < 0.9 do
		local u = (os.clock() - t0) / 0.9
		ball.CFrame = CFrame.new(a:Lerp(b, u) + Vector3.new(0, math.sin(u * math.pi) * 6, 0))
		RunService.Heartbeat:Wait()
	end
	trailStop()
	KiVFX.Impact(b, p, 1.3)
	ball:Destroy()
	task.wait(0.4)
	busy = false
end

UIS.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == Enum.KeyCode.One then
		toggle()
	elseif input.KeyCode == Enum.KeyCode.Two then
		local c = character()
		if c then aura = KiVFX.PowerUp(c, order[current], { Hold = 2.5 }) end
	elseif input.KeyCode == Enum.KeyCode.Three then
		task.spawn(shot)
	elseif input.KeyCode == Enum.KeyCode.Five then
		local cam = workspace.CurrentCamera
		local _, root = character()
		if cam.CameraType == Enum.CameraType.Scriptable or not root then
			cam.CameraType = Enum.CameraType.Custom
		else
			cam.CameraType = Enum.CameraType.Scriptable
			local eye = root.CFrame * CFrame.new(2.5, 2, -10) -- truoc mat (mat nhin -Z), lech trai 1 chut
			cam.CFrame = CFrame.lookAt(eye.Position, (root.CFrame * CFrame.new(0, 1.8, 0)).Position)
		end
	elseif input.KeyCode == Enum.KeyCode.Four then
		current = current % #order + 1
		if aura and not aura.dead then aura:SetPreset(order[current]) end
		print("[KiVFX] preset:", order[current])
	end
end)
print("[KiVFX] 1 hao quang | 2 bung suc | 3 nem bong khi | 4 doi preset | 5 camera")
