-- Dùng khi đang Play (tab Client): đưa nhân vật tới slot chờ mở và "giữ E" bằng code
-- (ProximityPrompt:InputHoldBegin/End — đi đúng đường Triggered lên server như khi người chơi bấm thật).
local Players = game:GetService("Players")
local me = Players.LocalPlayer
local plot
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		plot = p
	end
end
local prompt, pad
for _, s in ipairs(plot.Slots:GetChildren()) do
	if s:FindFirstChild("UnlockPrompt") then
		pad, prompt = s, s.UnlockPrompt
	end
end
if not prompt then
	warn("[DevUnlock] no slot left to unlock")
	return
end
me.Character:PivotTo(CFrame.new(pad.Position + Vector3.new(0, 3, 4)))
task.wait(0.5)
local ls = me.leaderstats
print(("[DevUnlock] %s | Cash %.1f | Shots %d | %s"):format(pad.Name, ls.Cash.Value, ls.Shots.Value, prompt.ActionText))
prompt:InputHoldBegin()
task.wait(prompt.HoldDuration + 0.2)
prompt:InputHoldEnd()
task.wait(1)
print(("[DevUnlock] after unlock: Cash %.1f | NPCs %d"):format(ls.Cash.Value, #plot.NPCs:GetChildren()))
