"""One-time migration of MapBuilder to the shared ten-lane plot constructor."""
from pathlib import Path
root = Path(__file__).resolve().parents[1]
path = root / 'tools/MapBuilder.lua'
text = path.read_text(encoding='utf-8')
start = text.index('local function buildPlot(id, side, zCenter)')
end = text.index('\nlocal id = 0\n', start)
text = text[:start] + '''local function buildPlot(id, side, zCenter)
	local xCenter = side * (C.PLAZA_W / 2 + C.WALK_W + C.PLOT_D / 2)
	local origin = CFrame.lookAt(Vector3.new(xCenter, 0, zCenter), Vector3.new(xCenter - side, 0, zCenter))
	local plot = model(PlotsF, "Plot_" .. id)
	plot:SetAttribute("PlotId", id)
	plot:SetAttribute("Side", side < 0 and "Left" or "Right")
	plot:SetAttribute("OwnerUserId", 0)
	local ground = studPart(plot, "Ground", Vector3.new(C.PLOT_W, 0.2, C.PLOT_D), origin * CFrame.new(0, 0.1, 0), COL.yard)
	plot.PrimaryPart = ground
	local builder = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("PlotBuilder"))
	return builder.Build(plot)
end
''' + text[end:]
text = text.replace('booth("BasketballShop", "BASKETBALLS", Vector3.new(-40, 0.4, edgeZ), Vector3.new(0, 0, -1), COL.red, COL.white)\n', '')
text = text.replace('booth("CoachShop", "COACHES", Vector3.new(40, 0.4, edgeZ), Vector3.new(0, 0, -1), COL.blue, COL.white)\n', '')
text = text.replace('Graybox Map Builder v0.2', 'Map Builder v0.3 - ten private shooting lanes per plot')
text = text.replace('đĩa xếp hình vòng cung quanh rổ', 'each pad references its own hoop')
text = text.replace('nhà sát vách, mặt quay vào giữa', '10 lanes, Coach and Ball Upgrade inside each plot')
path.write_text(text, encoding='utf-8', newline='\n')
# Remove the obsolete hub showcase implementation, retain its reusable label helper.
path = root / 'src/ServerScriptService/Services/ShowcaseService.lua'
text = path.read_text(encoding='utf-8')
start = text.index('local function legacyInit()')
end = text.index('function ShowcaseService.Init()', start)
text = text[:start] + text[end:]
text = text.replace('kệ trưng bày 8 quả bóng trước quầy BASKETBALLS ở Social Hub', '8-ball displays inside each private plot Ball Upgrade counter')
path.write_text(text, encoding='utf-8', newline='\n')
