-- Basketball park hub. Rebuild touches only SocialHub and legacy hub trees.
-- PlayerPlots, shooting-station templates and authored station styles are preserved.
local Hub = { VERSION = 3 }
local W = game:GetService("Workspace")
local V,CF,RGB = Vector3.new,CFrame.new,Color3.fromRGB
local M = Enum.Material
local C={navy=RGB(27,43,62),blue=RGB(51,136,187),cyan=RGB(95,210,219),orange=RGB(246,151,55),
 cream=RGB(242,231,207),pave=RGB(202,207,199),darkPave=RGB(135,151,151),white=RGB(250,247,230),
 green=RGB(103,173,78),leaf=RGB(61,132,70),leafLight=RGB(132,186,84),wood=RGB(137,91,53),metal=RGB(49,65,72)}
local function group(parent,name,class)
 local o=Instance.new(class or "Model");o.Name=name;o.Parent=parent;return o
end
local function part(parent,name,size,cf,color,material,solid)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or M.SmoothPlastic;p.Anchored=true
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.CanCollide=solid~=false;p.CanTouch=false;p.Parent=parent;return p
end
local function cylinder(parent,name,x,z,y,h,d,color,material)
 local p=part(parent,name,V(h,d,d),CF(x,y,z)*CFrame.Angles(0,0,math.pi/2),color,material)
 p.Shape=Enum.PartType.Cylinder;return p
end
local function line(parent,name,a,b,w,color,material)
 return part(parent,name,V(w,w,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,material,false)
end
local function arc(parent,name,x,y,z,r,start,finish,color,width)
 local n=math.max(8,math.ceil(math.abs(finish-start)*r/2.4))
 for i=1,n do
  local a=start+(finish-start)*(i-1)/n;local b=start+(finish-start)*i/n
  line(parent,name,V(x+math.cos(a)*r,y,z+math.sin(a)*r),V(x+math.cos(b)*r,y,z+math.sin(b)*r),width or .24,color)
 end
end
local function label(panel,text,color,face)
 local gui=group(panel,"SurfaceGui","SurfaceGui");gui.Face=face or Enum.NormalId.Front
 gui.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;gui.PixelsPerStud=36
 local t=group(gui,"Text","TextLabel");t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1
 t.Text=text;t.TextColor3=color or C.white;t.Font=Enum.Font.FredokaOne;t.TextScaled=true
 return t
end
local function sign(parent,name,text,x,y,z,w,h,color,face)
 local p=part(parent,name,V(w,h,.3),CF(x,y,z),C.navy,nil,false)
 label(p,text,color,face);return p
end
local function planter(parent,x,z,w,d)
 local p=group(parent,"Planter")
 part(p,"StoneEdge",V(w,1.25,d),CF(x,.9,z),C.cream,M.Concrete)
 part(p,"Soil",V(w-1, .15,d-1),CF(x,1.57,z),C.wood,M.Ground)
 for i=-1,1 do
  local leaf=part(p,"Shrub",V(w/3+1,3.4,d*.9),CF(x+i*w*.27,2.6,z),i==0 and C.leafLight or C.leaf,M.Grass,false)
  leaf.Shape=Enum.PartType.Ball
 end
 for i=1,5 do
  local xx=x+(i-3)*w/6;local zz=z+d*.32
  local fl=part(p,"Flower",V(.65,.55,.65),CF(xx,2,zz),i%2==0 and C.orange or C.white,nil,false);fl.Shape=Enum.PartType.Ball
 end
 return p
end
local treeIndex=0
local function treeLibrary()
 return game:GetService("ServerStorage"):FindFirstChild("HubTreeLibrary") or W:FindFirstChild("HubTreeLibrary")
end
local function tree(parent,x,z,scale,seed,groundY)
 local library=treeLibrary()
 local variants={"TreeGrand","TreeGrandWide","TreeGrandLean","TreeGrandTall","TreeGrandTwin","TreeGrandAutumn"}
 treeIndex=treeIndex+1
 local template=library and library:FindFirstChild(variants[(treeIndex-1)%#variants+1])
 if template then
  local p=group(parent,"CatmaxxingTree");p:SetAttribute("SourceProject","Catmaxxing");p:SetAttribute("Variant",template.Name)
  local target=CF(x,groundY or 1.6,z)*CFrame.Angles(0,seed,0)
  for _,source in ipairs(template:GetChildren())do if source:IsA("BasePart")then
   local copy=source:Clone();local localCF=source.CFrame
   copy.Size=source.Size*scale
   copy.CFrame=target*CFrame.fromMatrix(localCF.Position*scale,localCF.RightVector,localCF.UpVector,-localCF.LookVector)
   copy.Anchored=true;copy.CanCollide=false;copy.CanTouch=false;copy.Parent=p
  end end
  return
 end
 local p=group(parent,"ParkTree");scale=scale or 1
 cylinder(p,"TreeTrunk",x,z,5*scale,10*scale,1.65*scale,C.wood,M.Wood)
 for i=1,4 do
  local a=i*2.4+seed;local y=(10+(i%2)*2)*scale
  line(p,"Branch",V(x,6*scale,z),V(x+math.cos(a)*3*scale,y,z+math.sin(a)*3*scale),.65*scale,C.wood,M.Wood)
  local leaf=part(p,"LeafCrown",V(8,7,8)*scale,CF(x+math.cos(a)*2.4*scale,y+2*scale,z+math.sin(a)*2.4*scale),i%2==0 and C.leaf or C.leafLight,M.Grass,false)
  leaf.Shape=Enum.PartType.Ball
 end
end
local function bench(parent,x,z,angle)
 local p=group(parent,"ParkBench");local cf=CF(x,0,z)*CFrame.Angles(0,angle,0)
 for _,s in ipairs({-1,1})do part(p,"Leg",V(.6,2.6,3),cf*CF(s*3.7,1.7,0),C.metal,M.Metal)end
 for i=0,3 do part(p,"SeatSlat",V(9,.3,.57),cf*CF(0,3,-.9+i*.65),C.wood,M.WoodPlanks)end
 for i=0,2 do part(p,"BackSlat",V(9,.65,.3),cf*CF(0,4+i*.8,1.15),C.wood,M.WoodPlanks)end
end
local function lamp(parent,x,z)
 local p=group(parent,"ParkLamp");cylinder(p,"Base",x,z,.65,.65,2,C.navy,M.Metal)
 cylinder(p,"Pole",x,z,7.2,13, .38,C.metal,M.Metal)
 part(p,"Lantern",V(1.8,2.1,1.8),CF(x,14,z),C.cream,M.Neon,false)
 part(p,"LampCap",V(2.4,.4,2.4),CF(x,15.2,z),C.navy,M.Metal,false)
end
local function court(hub)
 return require(game.ReplicatedStorage.Shared.HubCourt).Build(hub)
end
local function monument(hub)
 local p=group(hub,"BasketballMonument")
 cylinder(p,"CircularPaving",0,-140,.44,.07,65,C.darkPave,M.Concrete)
 cylinder(p,"CircularInset",0,-140,.49,.06,57,C.cream,M.Concrete)
 for i=1,3 do cylinder(p,"Podium",0,-140,.4+i*.4,.6,22-i*3,C.navy,M.Concrete)end
 cylinder(p,"OrangeTrim",0,-140,2,.28,14,C.orange)
 part(p,"Plinth",V(8,6,8),CF(0,4.8,-140),C.cream,M.Concrete)
 local ball=part(p,"Basketball",V(16,16,16),CF(0,16,-140),C.orange);ball.Shape=Enum.PartType.Ball
 for axis=1,3 do
  for i=1,32 do
   local function point(j)
    local a=math.pi*2*j/32;local u,v=math.cos(a)*8.05,math.sin(a)*8.05
    return axis==1 and V(u,16+v,-140) or axis==2 and V(0,16+u,-140+v) or V(u,16,-140+v)
   end
   line(p,"BallSeam",point(i-1),point(i),.16,C.navy)
  end
 end
 sign(p,"Plaque","MAKE EVERY SHOT COUNT",0,5,-144.2,7.3,2,C.navy).Color=C.cream
 arc(p,"PlazaRing",0,.64,-140,30,0,math.pi*2,C.orange,.5)
 arc(p,"PlazaRing",0,.64,-140,33,0,math.pi*2,C.cream,.3)
end
local function board(hub,name,title,stat,x,z,color)
 local p=group(hub,name);p:SetAttribute("Stat",stat)
 part(p,"Base",V(38,1,10),CF(x,.9,z),C.cream,M.Concrete)
 for _,s in ipairs({-1,1})do part(p,"Post",V(1,18,1),CF(x+s*16,9,z),C.navy,M.Metal)end
 part(p,"Frame",V(38,21,1.4),CF(x,15,z),C.navy)
 sign(p,"Title",title,x,23,z-.9,35,3.2,color)
 sign(p,"Subtitle","THIS SERVER",x,20.3,z-.9,30,1.4,C.cream)
 local rows=group(p,"Rows","Folder")
 for i=1,5 do
  local panel=sign(rows,"Row_"..i,string.format("%02d   --",i),x,18.1-i*2.5,z-.9,33,2.1,C.white)
  panel.Color=i%2==0 and RGB(36,58,78) or RGB(43,68,87)
 end
end

function Hub.Rebuild()
 treeIndex=0
 local imported=W:FindFirstChild("HubTreeLibrary")
 if imported then
  local storage=game:GetService("ServerStorage")
  if not storage:FindFirstChild("HubTreeLibrary")then imported.Parent=storage end
 end
 local previous=W:FindFirstChild("SocialHub");if previous then previous:Destroy()end
 local hub=group(W,"SocialHub","Folder");hub:SetAttribute("HubVersion",Hub.VERSION)
 hub:SetAttribute("UsesCatmaxxingTrees",treeLibrary()~=nil)
 local map=W:FindFirstChild("Map");local oldTrees=map and map:FindFirstChild("Trees")
 if oldTrees then for _,t in ipairs(oldTrees:GetChildren())do
  local trunk=t:FindFirstChild("Trunk")
  if trunk and math.abs(trunk.Position.X)<160 then t:Destroy()end
 end end
 part(hub,"PlazaFloor",V(236,.4,592),CF(0,.2,0),C.pave,M.Concrete)
 local paths=group(hub,"Paths","Folder")
 for _,s in ipairs({-1,1})do
  part(paths,"Promenade",V(15,.12,584),CF(s*106,.47,0),C.cream,M.Concrete)
  part(paths,"PromenadeBorder",V(.5,.15,584),CF(s*97,.49,0),C.navy,M.Concrete)
  for i,z in ipairs({-204,-68,68,204})do
   part(paths,"PlotLink",V(62,.4,18),CF(s*137,.2,z),C.cream,M.Concrete)
   local marker=part(paths,"PlotMarker",V(12,.05,12),CF(s*133,.46,z),C.navy,nil,false)
   label(marker,"PLOT "..(s<0 and i or i+4),C.white,Enum.NormalId.Top)
  end
 end
 -- Deliberate paving rhythm, kept clear of paths rather than random clutter.
 for z=-280,280,28 do
  for _,s in ipairs({-1,1})do part(paths,"PavingJoint",V(80,.02,.12),CF(s*52,.415,z),C.darkPave,nil,false)end
 end
 court(hub);monument(hub)
 local entrance=group(hub,"WelcomeGate")
 for _,s in ipairs({-1,1})do
  part(entrance,"Footing",V(8,1,8),CF(s*35,1,-235),C.cream,M.Concrete)
  part(entrance,"Pillar",V(3.5,20,3.5),CF(s*35,10.8,-235),C.navy)
  part(entrance,"Accent",V(.24,15,.24),CF(s*33.1,11,-237),C.cyan,M.Neon,false)
 end
 part(entrance,"Header",V(75,6,4),CF(0,23,-235),C.navy)
 sign(entrance,"Welcome","HUSTLE PARK",0,23,-237.2,65,4.6,C.orange)
 sign(entrance,"WelcomeBack","HUSTLE PARK",0,23,-232.8,65,4.6,C.orange,Enum.NormalId.Back)
 local spawn=group(hub,"HubSpawn","SpawnLocation");spawn.Anchored=true;spawn.Size=V(18,.2,18)
 spawn.CFrame=CF(0,.55,-209);spawn.Transparency=1;spawn.CanCollide=false;spawn.Neutral=true;spawn.Duration=0
 cylinder(hub,"SpawnMedallion",0,-209,.48,.12,23,C.navy)
 arc(hub,"SpawnHalo",0,.57,-209,12.5,0,math.pi*2,C.cyan,.3)
 local t=part(hub,"WelcomeFloorText",V(35,.03,7),CF(0,.48,-183),C.pave,nil,false);t.Transparency=1
 label(t,"YOUR HUSTLE STARTS HERE",C.navy,Enum.NormalId.Top)
 board(hub,"CashLeaderboard","TOP HUSTLERS","Cash",-29,174,C.orange)
 board(hub,"MakesLeaderboard","TOP SHOOTERS","Makes",29,174,C.cyan)
 sign(hub,"NorthHeader","HUSTLE  /  SHOOT  /  COLLECT",0,9,237,58,4,C.orange)
 for _,s in ipairs({-1,1})do
  part(hub,"HeaderPost",V(.6,10,.6),CF(s*30,5,237),C.navy,M.Metal)
 end
 local gardens=group(hub,"Gardens","Folder")
 -- Break up the large gray slab with planted lawns, without narrowing the
 -- continuous 15-stud promenades or any of the eight plot approaches.
 for _,s in ipairs({-1,1})do
  part(gardens,"CourtLawn",V(22,.12,108),CF(s*82,.48,30),C.green,M.Grass)
  for _,z in ipairs({-13,34,77})do tree(gardens,s*83,z,1.05,z*.13,.55)end
  part(gardens,"NorthLawn",V(49,.12,76),CF(s*64,.48,248),C.green,M.Grass)
  part(gardens,"GardenCurb",V(50,.28,1),CF(s*64,.56,209.5),C.cream,M.Concrete)
  planter(gardens,s*34,130,34,18)
  bench(hub,s*46,-132,s<0 and math.pi/2 or -math.pi/2)
  bench(hub,s*46,-152,s<0 and math.pi/2 or -math.pi/2)
 end
 local lounge=group(hub,"GardenPergola")
 part(lounge,"Deck",V(58,.16,27),CF(0,.5,267),C.wood,M.WoodPlanks)
 for _,x in ipairs({-27,27})do for _,z in ipairs({255,279})do
  part(lounge,"Post",V(.8,12,.8),CF(x,6.6,z),C.wood,M.Wood)
 end end
 for _,z in ipairs({254,280})do part(lounge,"Beam",V(61,1,1),CF(0,13,z),C.navy)end
 for x=-28,28,4 do part(lounge,"RoofSlat",V(1.1,.55,30),CF(x,13.7,267),C.wood,M.WoodPlanks)end
 for _,x in ipairs({-17,17})do bench(lounge,x,273,0)end
 for _,s in ipairs({-1,1})do
  for _,z in ipairs({-266,-136,143,265})do
   planter(gardens,s*74,z,27,13);tree(gardens,s*75,z, z==-136 and .95 or 1.15,z*.01)
  end
  for _,z in ipairs({-102,117,222})do bench(hub,s*73,z,s<0 and math.pi/2 or -math.pi/2)end
  for _,z in ipairs({-258,-176,-96,8,108,224,278})do lamp(hub,s*94,z)end
  for _,z in ipairs({-281,282})do planter(gardens,s*32,z,32,8)end
 end
 hub:SetAttribute("Description","Basketball social plaza; Coach and Ball Upgrade remain inside player plots")
 return hub
end
function Hub.Ensure()
 local hub=W:FindFirstChild("SocialHub")
 if not hub or hub:GetAttribute("HubVersion")~=Hub.VERSION or (treeLibrary() and not hub:GetAttribute("UsesCatmaxxingTrees")) then return Hub.Rebuild()end
 return hub
end
return Hub
