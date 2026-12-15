-- Dùng khi đang Play (tab Client): đổi quả bóng NPC trong plot của bạn sang loại tiếp theo (chỉ hiển thị phía client).
local Basketballs = require(game.ReplicatedStorage.Shared.Config.Basketballs)
local me = game:GetService("Players").LocalPlayer
for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
	if p:GetAttribute("OwnerUserId") == me.UserId then
		local cur = Basketballs.ById[p:GetAttribute("Ball") or "Classic"]
		local nextBall = Basketballs.List[(cur and cur.Order or 0) % #Basketballs.List + 1]
		p:SetAttribute("Ball", nextBall.Id)
		print("[DevBall] " .. p.Name .. " -> " .. nextBall.Id)
	end
end
