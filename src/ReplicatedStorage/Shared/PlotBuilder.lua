-- Ten independent lanes, open central walk, two personal service counters.
-- All coordinates are relative to Ground; front entrance is local -Z.
local Builder = { Version = 5 } -- 5: authored kiosks, planted garden and full fence
local ShootingStation = require(script.Parent:WaitForChild("ShootingStation"))
local PlotDecor = require(script.Parent:WaitForChild("PlotDecor"))
local V, CF = Vector3.new, CFrame.new
local RGB = Color3.fromRGB
local C = { Court = RGB(56,64,79), Locked = RGB(77,83,95), White = RGB(246,238,216),
	Orange = RGB(247,143,47), Pale = RGB(220,205,180), Metal = RGB(46,55,68),
	Green = RGB(81,153,67), Blue = RGB(76,159,207), Gray = RGB(143,151,162) }

local function model(parent, name)
	local m = Instance.new("Model"); m.Name = name; m.Parent = parent; return m
end
local function folder(parent, name)
	local f = Instance.new("Folder"); f.Name = name; f.Parent = parent; return f
end
local function part(parent, name, size, cf, color, material)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame = name, size, cf
	p.Anchored, p.TopSurface, p.BottomSurface = true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Color, p.Material = color or C.White, material or Enum.Material.SmoothPlastic
	p.Parent = parent; return p
end
local function marker(parent, name, cf)
	local p = part(parent, name, V(1, .1, 1), cf)
	p.Transparency, p.CanCollide, p.CanTouch, p.CanQuery = 1, false, false, false
	return p
end
local function label(p, text, face, color)
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = face or Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 35
	local t = Instance.new("TextLabel")
	t.Name, t.Size, t.BackgroundTransparency = "Text", UDim2.fromScale(1,1), 1
	t.Text, t.Font, t.TextScaled = text, Enum.Font.FredokaOne, true
	t.TextColor3 = color or C.White
	t.Parent = gui; gui.Parent = p; return t
end
local function line(parent, a, b, width, color)
	local p = part(parent, "CourtLine", V(width,.025,(b-a).Magnitude), CFrame.lookAt((a+b)/2,b), color)
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	return p
end


function Builder.StyleSlot(plot, index, mode, rarityColor)
	local stations=plot:FindFirstChild("Stations")
	local station=stations and stations:FindFirstChild("Station_"..index)
	if not station then return end
	ShootingStation.SetState(station,mode,rarityColor)
end

function Builder.Build(plot,options)
	options=options or {}
	local savedStyles={}
	local previous=plot:FindFirstChild("Slots")
	for _,pad in ipairs(previous and previous:GetChildren() or {})do savedStyles[pad:GetAttribute("SlotIndex")]=pad:GetAttribute("StationStyleId") end
	local ground=assert(plot:FindFirstChild("Ground"),"Plot requires Ground")
	assert(ground.Size.X>=115 and ground.Size.Z>=145,"Plot requires at least 115 x 145 studs")
	for _,child in ipairs(plot:GetChildren()) do if child~=ground then child:Destroy() end end
	local origin=ground.CFrame*CF(0,-ground.Position.Y,0)
	local function L(x,y,z) return origin*CF(x,y,z) end
	local function P(x,y,z) return L(x,y,z).Position end
	local stations=folder(plot,"Stations")
	local hoops=folder(plot,"Hoops")
	local slots=folder(plot,"Slots")
	for side=1,2 do
		local s=side==1 and -1 or 1
		for row=1,5 do
			local index=(side-1)*5+row
			local z=-37+(row-1)*22
			local styleId=(options.Styles and options.Styles[index]) or savedStyles[index] or plot:GetAttribute("StationStyleId") or 1
			local frame=CFrame.lookAt(P(s*32,0,z),P(s*55,0,z))
			local st,h=ShootingStation.Build(stations,styleId,frame,index)
			h.Name=index==1 and "Hoop" or "Hoop_"..index
			h.Parent=index==1 and plot or hoops
			local pad=marker(slots,"Slot_"..index,L(s*15.8,.68,z))
			pad:SetAttribute("SlotIndex",index);pad:SetAttribute("Locked",true)
			pad:SetAttribute("StationStyleId",styleId)
			local ref=Instance.new("ObjectValue");ref.Name="Hoop";ref.Value=h;ref.Parent=pad
			Builder.StyleSlot(plot,index,"locked")
		end
	end
	local spots=folder(plot,"ThrowSpots")
	-- Player recruitment uses lane 1's hoop, with a separate stance from the NPC.
	for i=1,4 do
		local spot=marker(spots,"Spot_"..i,L(-30+(i-1)*2,.53,-31))
		spot:SetAttribute("DistanceIndex",i);spot:SetAttribute("Label","RECRUIT BALLERS")
		spot:SetAttribute("DistanceFromRim",(spot.Position-plot.Hoop.Rim.Position).Magnitude)
	end
	PlotDecor.Apply(plot,origin)
	marker(plot,"OwnerSpawn",L(0,1,-66)*CFrame.Angles(0,math.pi,0))
	plot:SetAttribute("PlotLayoutVersion",Builder.Version)
	return plot
end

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

-- Refresh only decor in an existing plot; all lane models and target instances survive.
function Builder.RefreshDecor(plot)
	local ground=assert(plot:FindFirstChild("Ground"),"Plot requires Ground")
	local origin=ground.CFrame*CFrame.new(0,-ground.Position.Y,0)
	PlotDecor.Apply(plot,origin)
	plot:SetAttribute("PlotLayoutVersion",Builder.Version)
end

function Builder.EnsureAll()
	local plots=workspace:WaitForChild("PlayerPlots")
	for _,plot in ipairs(plots:GetChildren()) do
		if plot:GetAttribute("PlotId") and plot:GetAttribute("PlotLayoutVersion")~=Builder.Version then
			local stations=plot:FindFirstChild("Stations")
			if stations and #stations:GetChildren()==10 and plot:FindFirstChild("Slots") then
				Builder.RefreshDecor(plot)
			else Builder.Build(plot) end
		end
	end
	local hub=workspace:FindFirstChild("SocialHub")
	if hub then
		for _,name in ipairs({"BasketballShop","CoachShop","BallShowcase"}) do
			local old=hub:FindFirstChild(name);if old then old:Destroy() end
		end
	end
end
return Builder
