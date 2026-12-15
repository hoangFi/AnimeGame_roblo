-- Run in Edit mode after BuildPlotV2.lua or on the server during Play.
local Targets = require(game.ReplicatedStorage.Shared.PlotTargets)
local count = 0
for _, plot in ipairs(workspace.PlayerPlots:GetChildren()) do
	if plot:GetAttribute("PlotId") then
		assert(plot:GetAttribute("PlotLayoutVersion") == require(game.ReplicatedStorage.Shared.PlotBuilder).Version, "old layout: " .. plot.Name)
		assert(#plot.Slots:GetChildren() == 10 and #plot.Stations:GetChildren() == 10)
		local seen = {}
		for i=1,10 do
			local pad = plot.Slots:FindFirstChild("Slot_"..i)
			local rim = Targets.Rim(plot,i)
			assert(pad and rim and not seen[rim], "missing or shared rim " .. i)
			seen[rim] = true
			local a = plot.Ground.CFrame:PointToObjectSpace(pad.Position)
			local b = plot.Ground.CFrame:PointToObjectSpace(rim.Position)
			assert(a.X*b.X > 0 and math.abs(b.X) > math.abs(a.X), "shot crosses walkway")
			assert(math.abs(a.Z-b.Z)<.01, "lane alignment")
		end
		assert(plot.Shops.CoachShop and plot.Shops.BasketballShop.BallShowcase)
		assert(#plot.Shops.BasketballShop.BallShowcase:GetChildren()==8)
		assert(plot.ThrowSpots.Spot_1 and plot.OwnerSpawn and plot.OwnerSign)
		assert(not plot:FindFirstChild("House"), "house remains")
		count += 1
	end
end
assert(count==8)
assert(not workspace.SocialHub:FindFirstChild("CoachShop"))
assert(not workspace.SocialHub:FindFirstChild("BasketballShop"))
print("[PlotV2 PASS] 8 plots, 80 unique hoops, 16 private counters, 64 ball displays")
