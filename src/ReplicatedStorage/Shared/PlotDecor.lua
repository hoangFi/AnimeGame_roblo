-- Personal plot landscape and two authored service kiosks.
-- This module never edits Stations, Slots, Hoops or shooting targets.
local Decor={Version=1}
local V,CF,A=Vector3.new,CFrame.new,CFrame.Angles
local RGB,M=Color3.fromRGB,Enum.Material
local C={Cream=RGB(240,222,186),Stone=RGB(201,187,158),Dark=RGB(39,48,54),
 Orange=RGB(244,130,27),Wood=RGB(168,107,51),WoodLight=RGB(195,134,64),
 Green=RGB(37,78,53),Leaf=RGB(83,146,64),Lime=RGB(128,181,75),
 DeepLeaf=RGB(43,112,63),Gold=RGB(240,192,90),White=RGB(251,242,215)}
local function model(parent,name)
 local o=Instance.new('Model');o.Name=name;o.Parent=parent;return o
end
local function part(parent,name,size,cf,color,mat,collide)
 local o=Instance.new('Part');o.Name,o.Size,o.CFrame=name,size,cf
 o.Anchored,o.Color,o.Material=true,color,mat or M.SmoothPlastic
 o.TopSurface,o.BottomSurface=Enum.SurfaceType.Smooth,Enum.SurfaceType.Smooth
 o.CanTouch=false
 if collide==false then o.CanCollide=false;o.CanQuery=false end
 o.Parent=parent;return o
end
local function label(o,text,color,face)
 local g=Instance.new('SurfaceGui');g.Face=face or Enum.NormalId.Front
 g.SizingMode,g.PixelsPerStud=Enum.SurfaceGuiSizingMode.PixelsPerStud,40
 local t=Instance.new('TextLabel');t.Name='Text';t.Text=text;t.Font=Enum.Font.FredokaOne
 t.Size,t.BackgroundTransparency,t.TextScaled=UDim2.fromScale(1,1),1,true
 t.TextColor3=color or C.White;t.Parent=g;g.Parent=o
end
local function marker(parent,name,cf)
 local o=part(parent,name,V(.2,.2,.2),cf,C.White,nil,false);o.Transparency=1;return o
end
local function rod(parent,name,a,b,width,color,mat)
 local direction=(b-a).Unit
 local up=math.abs(direction:Dot(Vector3.yAxis))>.95 and Vector3.zAxis or Vector3.yAxis
 local o=part(parent,name,V((b-a).Magnitude,width,width),CFrame.lookAt((a+b)/2,b,up)*A(0,math.pi/2,0),color,mat,false)
 o.Shape=Enum.PartType.Cylinder;return o
end
local function ball(parent,name,cf,size,color)
 local o=part(parent,name,size,cf,color,nil,false);o.Shape=Enum.PartType.Ball;return o
end
local function circle(parent,name,cf,r,color,width)
 for i=1,20 do
  local a,b=(i-1)*math.pi/10,i*math.pi/10
  rod(parent,name,(cf*CF(math.cos(a)*r,math.sin(a)*r,0)).Position,(cf*CF(math.cos(b)*r,math.sin(b)*r,0)).Position,width or .07,color)
 end
end

local function foliage(parent,cf,size,seed,color)
 local tones={color or C.Leaf,C.Lime,C.DeepLeaf}
 for i=1,5 do
  local angle=i*2.4+seed
  local offset=V(math.sin(angle)*size*.23,(i%3)*size*.14,math.cos(angle)*size*.2)
  ball(parent,'LeafCluster',cf*CF(offset)*A(.12*i,.35*i,.13*i),V(size*.8,size*.56,size*.7),tones[(i-1)%3+1])
 end
end
local function planter(parent,cf,accent)
 part(parent,'PlanterFoot',V(3.8,.45,3.4),cf*CF(0,.35,0),C.Cream,M.Concrete)
 part(parent,'PlanterBody',V(3.4,1.7,3),cf*CF(0,1.25,0),C.Wood,M.WoodPlanks)
 part(parent,'PlanterBand',V(3.6,.3,3.2),cf*CF(0,1.5,0),accent)
 part(parent,'PlanterLip',V(3.9,.35,3.45),cf*CF(0,2.1,0),C.Cream)
 foliage(parent,cf*CF(0,2.5,0),3.5,.5)
end
local function tiles(parent,cf,width,depth)
 part(parent,'Floor',V(width,.35,depth),cf*CF(0,.35,0),C.Cream,M.Concrete)
 for x=-width/2+3,width/2-1,3 do
  part(parent,'TileJoint',V(.045,.015,depth-.3),cf*CF(x,.532,0),C.Stone,nil,false)
 end
 for z=-depth/2+3,depth/2-1,3 do
  part(parent,'TileJoint',V(width-.3,.015,.045),cf*CF(0,.532,z),C.Stone,nil,false)
 end
end
local function posts(parent,cf,wood,accent,tall)
 tall=tall or 0
 for _,x in ipairs({-11.2,11.2})do for _,z in ipairs({.8,6.2})do
  part(parent,'Post',V(.8,8.3+tall,.8),cf*CF(x,4.7+tall/2,z),wood,wood==C.Wood and M.Wood or M.SmoothPlastic)
  part(parent,'PostShoe',V(1.15,1.4,1.15),cf*CF(x,1.2,z),accent)
  part(parent,'PostCollar',V(1.1,.5,1.1),cf*CF(x,7.5+tall,z),C.Cream)
  part(parent,'Brace',V(.45,2.8,.5),cf*CF(x+(x<0 and 1 or -1),8.2+tall,z)*A(0,0,x<0 and -.7 or .7),wood,M.Wood)
 end end
end
local function faceReferenceLayout(shop,cf)
 -- Shop fronts face local -Z. Mirror the layout so the concept's left/right
 -- arrangement is preserved when viewed from the entrance, without mirrored text.
 local function reflect(v)return V(-v.X,v.Y,v.Z)end
 for _,o in ipairs(shop:GetDescendants())do if o:IsA('BasePart') then
  local localCF=cf:ToObjectSpace(o.CFrame)
  o.CFrame=cf*CFrame.fromMatrix(reflect(localCF.Position),-reflect(localCF.RightVector),reflect(localCF.UpVector),reflect(-localCF.LookVector))
 end end
end

function Decor.BallShop(parent,cf)
 local shop=model(parent,'BasketballShop');tiles(shop,cf,27,17)
 posts(shop,cf,C.Cream,C.Orange,1.5)
 part(shop,'BackWall',V(23,7.5,.5),cf*CF(0,4.5,6.6),C.Cream)
 for _,x in ipairs({-9.4,9.4})do part(shop,'BackInset',V(2.7,5.5,.12),cf*CF(x,4.8,6.27),C.Dark)end
 -- Counter and three orange front panels.
 part(shop,'Counter',V(23,3.5,3.6),cf*CF(0,2.3,-2.9),C.Dark)
 for _,x in ipairs({-7.5,0,7.5})do
  part(shop,'FrontPanelFrame',V(6.7,2.2,.12),cf*CF(x,2.2,-4.78),C.Wood)
  part(shop,'OrangePanel',V(6.4,1.95,.15),cf*CF(x,2.2,-4.88),C.Orange)
 end
 part(shop,'CounterTrim',V(24,.3,4.1),cf*CF(0,4.1,-2.9),C.Orange)
 part(shop,'CounterTop',V(24.5,.25,4.3),cf*CF(0,4.37,-2.9),C.Dark)
 -- Two fully visible shelves and eight anchors consumed by ShowcaseService.
 local anchors=Instance.new('Folder');anchors.Name='DisplayAnchors';anchors.Parent=shop
 for row=1,2 do
  local y,z=row==1 and 4.1 or 5.9,row==1 and .2 or 3.2
  part(shop,'BallShelf',V(19,.3,2.5),cf*CF(0,y,z),C.WoodLight,M.WoodPlanks)
  for _,x in ipairs({-8.5,8.5})do part(shop,'ShelfLeg',V(.4,y-1,.4),cf*CF(x,(y+1)/2,z),C.Wood,M.Wood)end
  for col=1,4 do
   local x=(col-2.5)*4.6
   part(shop,'BallPedestal',V(1.9,.25,1.9),cf*CF(x,y+.27,z),C.Dark)
   marker(anchors,'Display_'..((row-1)*4+col),cf*CF(x,y+1.1,z))
  end
 end
 -- Compact back-half canopy; fascia sits above the display sightline.
 part(shop,'Roof',V(26.5,.5,8.4),cf*CF(0,11.1,3),C.Dark)
 part(shop,'RoofOrangeTrim',V(26.8,.28,8.65),cf*CF(0,11.45,3),C.Orange)
 part(shop,'HeaderFrame',V(26.6,2.7,.55),cf*CF(0,11.35,-1.35),C.Orange)
 part(shop,'HeaderInset',V(25.7,2,.2),cf*CF(0,11.35,-1.7),C.Dark)
 local sign=part(shop,'Sign',V(19,1.65,.12),cf*CF(2,11.35,-1.87),C.Dark)
 label(sign,'BALL UPGRADE',C.White)
 -- Raised basketball emblem, made from a disc and seam rods.
 local badge=cf*CF(-10.3,11.5,-2.15)
 local disc=part(shop,'BasketballBadge',V(.35,4.2,4.2),badge*A(0,math.pi/2,0),C.Orange)
 disc.Shape=Enum.PartType.Cylinder
 circle(shop,'BadgeSeam',badge*CF(0,0,-.24),1.65,C.Dark,.09)
 rod(shop,'BadgeSeam',(badge*CF(-1.65,0,-.25)).Position,(badge*CF(1.65,0,-.25)).Position,.09,C.Dark)
 rod(shop,'BadgeSeam',(badge*CF(0,-1.65,-.25)).Position,(badge*CF(0,1.65,-.25)).Position,.09,C.Dark)
 for _,x in ipairs({-8,8})do part(shop,'CeilingLamp',V(2,.15,1.3),cf*CF(x,10.76,.5),C.White,M.Neon,false)end
 -- Pump and tray on the right end of the worktop.
 local pump=part(shop,'PumpTube',V(1.4,.65,.65),cf*CF(10.2,5.1,-2.8)*A(0,0,math.pi/2),C.Orange);pump.Shape=Enum.PartType.Cylinder
 part(shop,'PumpFoot',V(1.4,.18,1),cf*CF(10.2,4.58,-2.8),C.Dark)
 part(shop,'PumpHandle',V(1.7,.2,.3),cf*CF(10.2,6,-2.8),C.Dark)
 part(shop,'ToolTray',V(2.3,.35,1.2),cf*CF(7.8,4.67,-2.8),C.Dark)
 part(shop,'ToolHandle',V(.3,.3,1.5),cf*CF(7.6,4.95,-2.8)*A(.3,0,0),C.Orange)
 planter(shop,cf*CF(-12,.1,-1),C.Orange)
 part(shop,'OrangeThreshold',V(20,.035,3.2),cf*CF(0,.55,-6.2),C.Orange,nil,false)
 local pad=part(shop,'InteractionPad',V(4,.2,2.4),cf*CF(0,.68,-6.2),C.Dark,nil,false)
 part(shop,'PadTrim',V(3.6,.04,2),pad.CFrame*CF(0,.13,0),C.Orange,M.Neon,false)
 marker(shop,'InteractZone',cf*CF(0,1,-6.2))
 faceReferenceLayout(shop,cf)
 shop.PrimaryPart=shop.Floor;return shop
end

local function clipboard(parent,cf,scale)
 part(parent,'ClipboardBorder',V(2.2,2.8,.18)*scale,cf,C.Wood)
 local paper=part(parent,'ClipboardPaper',V(1.9,2.45,.08)*scale,cf*CF(0,0,-.14*scale),C.Cream)
 part(parent,'ClipboardClip',V(.8,.38,.16)*scale,cf*CF(0,1.34*scale,-.22*scale),RGB(135,139,135),M.Metal)
 label(paper,'X  O',C.Green)
end
local function coachFigure(parent,cf)
 local npc=model(parent,'CoachFigure')
 for _,x in ipairs({-.45,.45})do
  part(npc,'Shoe',V(.78,.55,1.5),cf*CF(x,.75,-.35),C.White)
  part(npc,'Leg',V(.8,1.9,.85),cf*CF(x,1.85,0),C.Green)
  part(npc,'PantStripe',V(.1,1.8,.88),cf*CF(x+(x<0 and -.3 or .3),1.85,0),C.Cream)
 end
 part(npc,'Jacket',V(2,2.1,1.05),cf*CF(0,3.7,0),C.Green)
 part(npc,'Zip',V(.07,1.8,.04),cf*CF(0,3.7,-.55),C.Cream)
 for _,x in ipairs({-1.2,1.2})do
  part(npc,'Arm',V(.72,1.65,.85),cf*CF(x,3.65,-.02)*A(0,0,x<0 and -.17 or .17),C.Green)
  part(npc,'SleeveStripe',V(.12,1.5,.86),cf*CF(x,3.65,-.04)*A(0,0,x<0 and -.17 or .17),C.Cream)
  part(npc,'Hand',V(.68,.6,.72),cf*CF(x+(x<0 and -.13 or .13),2.65,-.1),RGB(230,174,119))
 end
 part(npc,'Head',V(1.5,1.4,1.4),cf*CF(0,5.45,0),RGB(230,174,119))
 part(npc,'Hair',V(1.55,.45,1.43),cf*CF(0,6.05,0),RGB(69,46,29))
 part(npc,'Cap',V(1.6,.5,1.5),cf*CF(0,6.2,0),C.Green)
 part(npc,'CapVisor',V(1.65,.13,.8),cf*CF(0,6.02,-.9),C.Green)
 for _,x in ipairs({-.3,.3})do part(npc,'Eye',V(.12,.2,.045),cf*CF(x,5.5,-.73),C.Dark,nil,false)end
 part(npc,'Smile',V(.38,.07,.045),cf*CF(0,5.16,-.73),C.Dark,nil,false)
 rod(npc,'WhistleCord',(cf*CF(-.5,4.6,-.58)).Position,(cf*CF(0,3.5,-.61)).Position,.035,C.White)
 rod(npc,'WhistleCord',(cf*CF(.5,4.6,-.58)).Position,(cf*CF(0,3.5,-.61)).Position,.035,C.White)
 part(npc,'Whistle',V(.3,.48,.16),cf*CF(0,3.45,-.7),RGB(168,174,173),M.Metal)
 return npc
end

function Decor.CoachShop(parent,cf)
 local shop=model(parent,'CoachShop');tiles(shop,cf,27,17)
 posts(shop,cf,C.Wood,C.Green,1.5)
 part(shop,'CanvasRoof',V(27,.4,9.5),cf*CF(0,11.7,3)*A(-.13,0,0),C.Cream)
 part(shop,'RoofRidge',V(27.4,.2,.4),cf*CF(0,12.45,7.7),C.White)
 part(shop,'HeaderFrame',V(26.4,2.5,.5),cf*CF(0,11.2,-1.65),C.Green)
 local sign=part(shop,'Sign',V(17,1.75,.12),cf*CF(2,11.2,-1.97),C.Green);label(sign,'COACH',C.White)
 for _,x in ipairs({-7.6,10.6})do for _,y in ipairs({-.25,.25})do
  part(shop,'HeaderStripe',V(1.4,.12,.1),cf*CF(x,11.2+y,-2),C.Cream)
 end end
 clipboard(shop,cf*CF(-9.8,11.75,-2.1),1.2)
 -- Left reception desk: separated wood slats and a deep green top.
 part(shop,'DeskBase',V(9,.5,3.8),cf*CF(-5.4,.85,-2.4),C.Green)
 for i=1,4 do part(shop,'DeskSlat',V(9,.54,3.5),cf*CF(-5.4,1.3+i*.58,-2.4),i%2==0 and C.Wood or C.WoodLight,M.WoodPlanks)end
 part(shop,'DeskTop',V(9.6,.35,4),cf*CF(-5.4,3.95,-2.4),C.Green)
 clipboard(shop,cf*CF(-6,4.2,-2.7)*A(math.pi/2,0,0),.55)
 local bottle=part(shop,'WaterBottle',V(1.2,.65,.65),cf*CF(-2.5,4.7,-2.2)*A(0,0,math.pi/2),C.Green);bottle.Shape=Enum.PartType.Cylinder
 part(shop,'BottleCap',V(.5,.2,.5),cf*CF(-2.5,5.35,-2.2),C.Cream)
 -- Bench and sports bag.
 part(shop,'BenchSeat',V(7.3,.4,2),cf*CF(-6.2,2.2,4.3),C.WoodLight,M.Wood)
 part(shop,'BenchCushion',V(6.8,.28,1.8),cf*CF(-6.2,2.5,4.3),C.Green)
 part(shop,'BenchBack',V(7.3,1.6,.25),cf*CF(-6.2,3.25,5.2),C.Wood,M.Wood)
 part(shop,'BenchBackCushion',V(6.8,1.25,.12),cf*CF(-6.2,3.3,5.03),C.Green)
 for _,x in ipairs({-9.1,-3.3})do part(shop,'BenchLeg',V(.4,1.6,1.7),cf*CF(x,1.4,4.3),C.Wood)end
 part(shop,'Towel',V(1.5,1.6,.12),cf*CF(-5.5,3.3,4.9),C.Cream)
 part(shop,'SportsBag',V(3.1,1.7,1.6),cf*CF(-8,1.4,-5.8),C.Green)
 for _,x in ipairs({-8.8,-7.2})do part(shop,'BagStrap',V(.2,1.8,1.7),cf*CF(x,1.4,-5.8),C.Cream)end
 part(shop,'BagHandle',V(1.6,.15,.2),cf*CF(-8,2.45,-5.8),C.Cream)
 coachFigure(shop,cf*CF(3,.15,-1.4))
 -- Tactics board with an actual half-court drawing and X/O annotations.
 part(shop,'TacticsFrame',V(9.4,5.8,.4),cf*CF(4.5,5.4,5.7)*A(.05,0,0),C.Wood,M.Wood)
 part(shop,'TacticsBoard',V(8.9,5.3,.12),cf*CF(4.5,5.4,5.43),C.Green)
 for _,x in ipairs({.8,8.2})do rod(shop,'TacticsBoundary',(cf*CF(x,3.3,5.3)).Position,(cf*CF(x,7.5,5.3)).Position,.05,C.Cream)end
 for _,y in ipairs({3.3,7.5})do rod(shop,'TacticsBoundary',(cf*CF(.8,y,5.3)).Position,(cf*CF(8.2,y,5.3)).Position,.05,C.Cream)end
 for _,x in ipairs({3.2,5.8})do rod(shop,'CourtDiagram',(cf*CF(x,7.5,5.3)).Position,(cf*CF(x,5.6,5.3)).Position,.05,C.Cream)end
 rod(shop,'CourtDiagram',(cf*CF(3.2,5.6,5.3)).Position,(cf*CF(5.8,5.6,5.3)).Position,.05,C.Cream)
 for i=0,11 do
  local a,b=i*math.pi/12,(i+1)*math.pi/12
  rod(shop,'CourtArc',(cf*CF(4.5+2.4*math.cos(a),7.4-2.7*math.sin(a),5.3)).Position,(cf*CF(4.5+2.4*math.cos(b),7.4-2.7*math.sin(b),5.3)).Position,.05,C.Cream)
 end
 for i,xy in ipairs({{2,4.8},{6.8,4.3},{3.8,3.9}})do
  local q=part(shop,'TacticsMark',V(.5,.5,.025),cf*CF(xy[1],xy[2],5.24),C.Green)
  label(q,i%2==0 and 'O' or 'X',C.Cream)
 end
 for _,x in ipairs({1,8})do part(shop,'EaselLeg',V(.35,3.2,.4),cf*CF(x,1.9,5.7)*A(.05,0,0),C.Wood,M.Wood)end
 planter(shop,cf*CF(-12,.1,5),C.Green);planter(shop,cf*CF(12,.1,5),C.Green)
 marker(shop,'InteractZone',cf*CF(3,1,-5.7))
 faceReferenceLayout(shop,cf)
 shop.PrimaryPart=shop.Floor;return shop
end

local function fence(parent,a,b)
 local delta=b-a;local length=delta.Magnitude
 local pieces=math.ceil(length/13)
 local cf=CFrame.lookAt((a+b)/2,b)
 part(parent,'FencePlinth',V(.9,.8,length),cf*CF(0,.7,0),C.Stone,M.Concrete)
 for _,y in ipairs({1.3,3.6})do part(parent,'FenceRail',V(.25,.18,length),cf*CF(0,y,0),C.Dark,M.Metal)end
 for d=-length/2+.7,length/2-.6,1.35 do part(parent,'FencePicket',V(.14,2.4,.14),cf*CF(0,2.4,d),C.Dark,M.Metal)end
 for i=0,pieces do
  local pos=a:Lerp(b,i/pieces)
  part(parent,'FencePier',V(1.15,3.9,1.15),CF(pos+V(0,2.1,0)),C.Cream,M.Concrete)
  part(parent,'PierBase',V(1.4,.35,1.4),CF(pos+V(0,.55,0)),C.Stone)
  part(parent,'PierCap',V(1.4,.25,1.4),CF(pos+V(0,4.15,0)),C.Dark)
 end
end
local function gardenBed(parent,cf,width,depth,seed)
 local soil=part(parent,'BedSoil',V(width,.14,depth),cf*CF(0,.3,0),RGB(83,104,51),M.Grass,false)
 soil.Shape=Enum.PartType.Ball
 for i=1,7 do
  local a=i*math.pi*2/7+seed
  ball(parent,'BorderStone',cf*CF(math.cos(a)*width*.45,.48,math.sin(a)*depth*.45)*A(.2,a,.15),V(.9,.55,.7),C.Stone)
 end
 for i=1,3 do foliage(parent,cf*CF((i-2)*width*.22,.75,math.sin(i+seed)*depth*.15),1.7+(i%2)*.55,seed+i)end
 for i=1,5 do
  local x,z=math.sin(i*2.3+seed)*width*.35,math.cos(i*2.3)*depth*.3
  part(parent,'FlowerStem',V(.07,.65,.07),cf*CF(x,.75,z),C.Leaf,nil,false)
  ball(parent,'Flower',cf*CF(x,1.1,z),V(.42,.25,.42),i%2==0 and C.White or C.Gold)
 end
end
local function tree(parent,cf,height,seed)
 local trunkTop=(cf*CF(0,height*.68,0)).Position
 rod(parent,'TreeTrunk',(cf*CF(0,.4,0)).Position,trunkTop,.65,C.Wood,M.Wood)
 for i=1,3 do
  local angle=i*2.3+seed
  local top=(cf*CF(math.cos(angle)*height*.16,height*(.62+i*.07),math.sin(angle)*height*.12)).Position
  rod(parent,'TreeBranch',(cf*CF(0,height*.4,0)).Position,top,.25,C.Wood,M.Wood)
 end
 foliage(parent,cf*CF(0,height*.72,0),height*.55,seed)
end

function Decor.Apply(plot,origin)
 local function L(x,y,z)return origin*CF(x,y,z)end
 local function P(x,y,z)return L(x,y,z).Position end
 local oldSign=plot:FindFirstChild('OwnerSign')
 local oldGui=oldSign and oldSign:FindFirstChildOfClass('SurfaceGui')
 local oldLabel=oldGui and oldGui:FindFirstChildOfClass('TextLabel')
 local signText=oldLabel and oldLabel.Text or 'MY PLOT'
 for _,o in ipairs(plot:GetChildren())do
  if o.Name=='Garden' or o.Name=='Shops' or o.Name=='CentralWalk' or o.Name=='PaverJoint' or o.Name=='GatePost' or o.Name=='GateCap' or o.Name=='OwnerSign' or o.Name=='Entrance' then o:Destroy()end
 end
 local garden=model(plot,'Garden');local shops=model(plot,'Shops');local entrance=model(plot,'Entrance')
 part(plot,'CentralWalk',V(18,.24,144),L(0,.34,0),C.Cream,M.Concrete)
 for z=-68,68,8 do
  for col=-1,1 do
   part(entrance,'WalkJoint',V(.04,.018,7.5),L(col*5.7,.47,z),C.Stone,nil,false)
  end
  part(entrance,'WalkJoint',V(17.6,.018,.04),L(0,.47,z+3.9),C.Stone,nil,false)
 end
 -- A visible, continuous boundary, with an 18-stud open entrance.
 fence(garden,P(-59,0,-74),P(-59,0,74));fence(garden,P(59,0,-74),P(59,0,74))
 fence(garden,P(-59,0,74),P(59,0,74))
 fence(garden,P(-59,0,-74),P(-10,0,-74));fence(garden,P(10,0,-74),P(59,0,-74))
 for _,x in ipairs({-10.4,10.4})do
  part(entrance,'GatePier',V(1.8,5,1.8),L(x,2.7,-74),C.Cream,M.Concrete)
  part(entrance,'GateCap',V(2.2,.3,2.2),L(x,5.3,-74),C.Dark)
  part(entrance,'GateLamp',V(.85,.65,.85),L(x,5.8,-74),C.Gold,M.Neon,false)
 end
 -- Sign remains a direct child: PlotService updates the owner name here.
 local sign=part(plot,'OwnerSign',V(14,2.6,.3),L(-28,2.7,-74.65),C.Dark)
 label(sign,signText,C.White)
 -- Rear planting is staggered in depth, size and color, never a row of cubes.
 for _,bed in ipairs({{-50,68,8,5,1},{-34,70,10,4,2},{-17,67,8,5,3},{17,69,10,4.5,4},{34,67.8,9,5,5},{51,70,8,4,6}})do
  gardenBed(garden,L(bed[1],0,bed[2]),bed[3],bed[4],bed[5])
 end
 for _,t in ipairs({{-52,68.5,10.5,1},{-18,68.2,7.2,3},{33,68,8.4,5},{51,69.6,11.5,6}})do tree(garden,L(t[1],0,t[2]),t[3],t[4])end
 for _,side in ipairs({-1,1})do
  for i,z in ipairs({-26,-4,18,40})do foliage(garden,L(side*57.5,.6,z),1.7,i+side)end
  gardenBed(garden,L(side*50,0,-64),6,9,side+4)
  -- Low garden lights at the entrance corners; no competing towers over hoops.
  part(garden,'GardenLampBase',V(.7,2,.7),L(side*53,1.3,-70),C.Dark)
  part(garden,'GardenLamp',V(.75,.65,.75),L(side*53,2.65,-70),C.Gold,M.Neon,false)
 end
 Decor.CoachShop(shops,L(-31,0,-60))
 Decor.BallShop(shops,L(31,0,-60))
 plot:SetAttribute('PlotDecorVersion',Decor.Version)
 return garden,shops
end
return Decor
