from pathlib import Path
root=Path(__file__).resolve().parents[1]
p=root/'src/ReplicatedStorage/Shared/PlotBuilder.lua'
s=p.read_text(encoding='utf-8')
s=s.replace('local Builder = { Version = 4 } -- 4: skin Street moi (san 01) -> dung lai plot cu','local Builder = { Version = 5 } -- 5: authored kiosks, planted garden and full fence')
s=s.replace('local ShootingStation = require(script.Parent:WaitForChild("ShootingStation"))','local ShootingStation = require(script.Parent:WaitForChild("ShootingStation"))\nlocal PlotDecor = require(script.Parent:WaitForChild("PlotDecor"))')
start=s.index('local function kiosk(');end=s.index('\nfunction Builder.StyleSlot',start)
s=s[:start]+s[end:]
s=s.replace('ShootingStation.SetState(station,mode,ringColor)','ShootingStation.SetState(station,mode,rarityColor)')
start=s.index('\tlocal garden=folder(plot,"Garden")');end=s.index('\tfor side=1,2 do',start)
s=s[:start]+s[end:]
start=s.index('\tlocal coach=kiosk(');end=s.index('\tplot:SetAttribute("PlotLayoutVersion"',start)
s=s[:start]+'\tPlotDecor.Apply(plot,origin)\n\tmarker(plot,"OwnerSpawn",L(0,1,-66)*CFrame.Angles(0,math.pi,0))\n'+s[end:]
start=s.index('\nfunction Builder.EnsureAll()')
s=s[:start]+'''
-- Refresh only decor in an existing plot; all lane models and target instances survive.
function Builder.RefreshDecor(plot)
	local ground=assert(plot:FindFirstChild("Ground"),"Plot requires Ground")
	local origin=ground.CFrame*CFrame.new(0,-ground.Position.Y,0)
	PlotDecor.Apply(plot,origin)
	plot:SetAttribute("PlotLayoutVersion",Builder.Version)
end
''' +s[start:]
old='if plot:GetAttribute("PlotId") and plot:GetAttribute("PlotLayoutVersion")~=Builder.Version then Builder.Build(plot) end'
new='''if plot:GetAttribute("PlotId") and plot:GetAttribute("PlotLayoutVersion")~=Builder.Version then
			local stations=plot:FindFirstChild("Stations")
			if stations and #stations:GetChildren()==10 and plot:FindFirstChild("Slots") then
				Builder.RefreshDecor(plot)
			else Builder.Build(plot) end
		end'''
assert old in s
s=s.replace(old,new)
p.write_text(s,encoding='utf-8',newline='\n')
# Real ball displays follow authored shelf anchors, with compatibility for old shops.
p=root/'src/ServerScriptService/Services/ShowcaseService.lua'
s=p.read_text(encoding='utf-8')
old='ball.CFrame = cf * CFrame.new(x, 4.5, z)'
new='local anchors = shop:FindFirstChild("DisplayAnchors")\n\t\t\t\tlocal anchor = anchors and anchors:FindFirstChild("Display_"..i)\n\t\t\t\tball.CFrame = anchor and anchor.CFrame or cf * CFrame.new(x, 4.5, z)'
assert old in s;s=s.replace(old,new)
p.write_text(s,encoding='utf-8',newline='\n')
# Offline construction adapter provides the additional source module.
p=root/'tools/plot_test_runtime.lua';s=p.read_text(encoding='utf-8')
s=s.replace("'BallFactory','ShootingStation'","'BallFactory','ShootingStation','PlotDecor'")
p.write_text(s,encoding='utf-8',newline='\n')
