from pathlib import Path
root=Path(__file__).resolve().parents[1]
p=root/'src/ReplicatedStorage/Shared/PlotBuilder.lua'
s=p.read_text(encoding='utf-8')
s=s.replace('local Builder = { Version = 2 }','local Builder = { Version = 3 }\nlocal ShootingStation = require(script.Parent:WaitForChild("ShootingStation"))')
start=s.index('local function hoop(');end=s.index('\nlocal function kiosk',start)
s=s[:start]+s[end:]
start=s.index('\tlocal open=mode==');end=s.index('\nend\n\nfunction Builder.Build',start)
s=s[:start]+'\tShootingStation.SetState(station,mode,ringColor)'+s[end:]
s=s.replace('function Builder.Build(plot)','function Builder.Build(plot,options)\n\toptions=options or {}\n\tlocal savedStyles={}\n\tlocal previous=plot:FindFirstChild("Slots")\n\tfor _,pad in ipairs(previous and previous:GetChildren() or {})do savedStyles[pad:GetAttribute("SlotIndex")]=pad:GetAttribute("StationStyleId") end')
start=s.index('\t\t\tlocal st=model(stations,');end=s.index('\n\t\t\tBuilder.StyleSlot(plot,index,"locked")',start)
s=s[:start]+'''			local styleId=(options.Styles and options.Styles[index]) or savedStyles[index] or plot:GetAttribute("StationStyleId") or 1
			local frame=CFrame.lookAt(P(s*32,0,z),P(s*55,0,z))
			local st,h=ShootingStation.Build(stations,styleId,frame,index)
			h.Name=index==1 and "Hoop" or "Hoop_"..index
			h.Parent=index==1 and plot or hoops
			local pad=marker(slots,"Slot_"..index,L(s*15.8,.68,z))
			pad:SetAttribute("SlotIndex",index);pad:SetAttribute("Locked",true)
			pad:SetAttribute("StationStyleId",styleId)
			local ref=Instance.new("ObjectValue");ref.Name="Hoop";ref.Value=h;ref.Parent=pad''' +s[end:]
position=s.index('\nfunction Builder.EnsureAll()')
s=s[:position]+'''
-- Cosmetic reskin: preserves the existing hoop/Rim/Net objects and slot marker.
function Builder.SetStationStyle(plot,index,styleId)
	assert(ShootingStation.Styles.ById[tonumber(styleId)],"Unknown station style")
	local slots=assert(plot:FindFirstChild("Slots"),"Plot has no slots")
	local pad=assert(slots:FindFirstChild("Slot_"..tostring(index)),"Unknown slot")
	local old=assert(plot.Stations:FindFirstChild("Station_"..index))
	local frame=old.Floor.CFrame*CFrame.new(0,-.42,0)
	local hoop=pad.Hoop.Value
	old.Name="ReplacingStation"
	local replacement=ShootingStation.Build(plot.Stations,tonumber(styleId),frame,index,hoop)
	old:Destroy()
	pad:SetAttribute("StationStyleId",tonumber(styleId))
	ShootingStation.SetState(replacement,pad:GetAttribute("SlotState") or "locked")
	return replacement
end
''' +s[position:]
s=s.replace('V(20,2,.3),cf*CF(0,6.3,3.4)','V(20,1.8,.3),cf*CF(0,7.1,-1.35)')
p.write_text(s,encoding='utf-8',newline='\n')
# Offline adapter explicitly provides the same required modules as Roblox.
p=root/'tools/plot_test_runtime.lua';s=p.read_text(encoding='utf-8')
s=s.replace("{'PlotBuilder','PlotTargets','BallFactory'}","{'PlotBuilder','PlotTargets','BallFactory','ShootingStation'}")
s=s.replace("local m=Instance.new('ModuleScript');m.Name='Basketballs';m.Parent=config", "for _,name in ipairs({'Basketballs','StationStyles'})do local m=Instance.new('ModuleScript');m.Name=name;m.Parent=config end")
p.write_text(s,encoding='utf-8',newline='\n')
p=root/'tools/DevTestPlotV2.lua';s=p.read_text(encoding='utf-8').replace('PlotLayoutVersion") == 2','PlotLayoutVersion") == 3');p.write_text(s,encoding='utf-8',newline='\n')
