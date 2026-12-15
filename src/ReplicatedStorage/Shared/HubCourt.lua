-- Park-court architecture: thin surfaces, tubular steel and open-frame seating.
-- Pure native parts; no uploads, downloaded meshes, or new gameplay required.
local Court={VERSION=2}
local V,CF,RGB=Vector3.new,CFrame.new,Color3.fromRGB
local M=Enum.Material
local C={steel=RGB(58,69,68),sage=RGB(104,135,125),key=RGB(172,117,87),
 runoff=RGB(68,83,79),line=RGB(232,224,201),wood=RGB(151,117,79),concrete=RGB(170,176,163),
 orange=RGB(204,107,48),glass=RGB(191,215,210),lamp=RGB(239,228,195)}
local function model(parent,name)
 local o=Instance.new('Model');o.Name=name;o.Parent=parent;return o
end
local function part(parent,name,size,cf,color,material,solid,alpha)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.CFrame=cf;p.Color=color
 p.Material=material or M.SmoothPlastic;p.Anchored=true;p.CanCollide=solid~=false
 p.CanTouch=false;p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth
 p.Transparency=alpha or 0;p.Parent=parent;return p
end
local function tube(parent,name,a,b,diameter,color,solid)
 local p=part(parent,name,V((b-a).Magnitude,diameter,diameter),
  CFrame.lookAt((a+b)/2,b)*CFrame.Angles(0,math.pi/2,0),color,M.Metal,solid)
 p.Shape=Enum.PartType.Cylinder;return p
end
local function stripe(parent,name,a,b,width,color)
 return part(parent,name,V(width,.025,(b-a).Magnitude),CFrame.lookAt((a+b)/2,b),color,nil,false)
end
local function arc(parent,name,x,y,z,r,a,b,color,width,dashed)
 local n=math.ceil(math.abs(b-a)*r/1.5)
 for i=1,n do if not dashed or i%4<2 then
  local u=a+(b-a)*(i-1)/n;local v=a+(b-a)*i/n
  stripe(parent,name,V(x+r*math.cos(u),y,z+r*math.sin(u)),V(x+r*math.cos(v),y,z+r*math.sin(v)),width or .22,color)
 end end
end
local function text(parent,name,words,size,cf,color,face)
 local p=part(parent,name,size,cf,C.steel,nil,false)
 local g=Instance.new('SurfaceGui');g.Name='SurfaceGui';g.Face=face or Enum.NormalId.Front
 g.SizingMode=Enum.SurfaceGuiSizingMode.PixelsPerStud;g.PixelsPerStud=42;g.Parent=p
 local t=Instance.new('TextLabel');t.Name='Text';t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1)
 t.Text=words;t.TextColor3=color;t.Font=Enum.Font.SourceSansBold;t.TextScaled=true;t.Parent=g
 return p
end
local function hoop(parent,z,angle)
 local m=model(parent,'Hoop');local f=CF(0,.6,z)*CFrame.Angles(0,angle,0)
 local function at(x,y,zz)return f*V(x,y,zz)end
 -- Anchored footing, bolted base plate, slim post and triangulated cantilever.
 part(m,'Footing',V(3.4,.14,3.4),f*CF(0,.08,0),C.concrete,M.Concrete)
 part(m,'BasePlate',V(2,.12,2),f*CF(0,.2,0),C.steel,M.Metal)
 for _,x in ipairs({-.72,.72})do for _,q in ipairs({-.72,.72})do
  local bolt=part(m,'AnchorBolt',V(.16,.15,.16),f*CF(x,.32,q),C.line,M.Metal,false);bolt.Shape=Enum.PartType.Ball
 end end
 tube(m,'Pole',at(0,.24,0),at(0,11.7,0),.52,C.steel,true)
 tube(m,'Cantilever',at(0,11.45,0),at(0,11.45,-4.25),.32,C.steel,true)
 tube(m,'Brace',at(0,7.9,0),at(0,11.45,-3.95),.22,C.steel,true)
 -- Thin protective sleeve instead of a large rectangular orange pillar.
 tube(m,'PoleSleeve',at(0,.35,0),at(0,4.1,0),.76,C.runoff,true)
 local board=f*CF(0,11.55,-4.35)
 part(m,'AcrylicBackboard',V(7.2,4.25,.13),board,C.glass,M.Glass,true,.42)
 for _,s in ipairs({-1,1})do
  tube(m,'BoardFrame',at(s*3.65,9.38,-4.35),at(s*3.65,13.72,-4.35),.12,C.steel,false)
  tube(m,'BoardFrame',at(-3.65,11.55+s*2.17,-4.35),at(3.65,11.55+s*2.17,-4.35),.12,C.steel,false)
  part(m,'TargetMark',V(.12,1.65,.035),f*CF(s*1.25,11.0,-4.44),C.line,nil,false)
  part(m,'TargetMark',V(2.6,.12,.035),f*CF(0,11.0+s*.82,-4.44),C.line,nil,false)
 end
 part(m,'RimBracket',V(.55,.42,.55),f*CF(0,10.2,-4.56),C.orange,M.Metal)
 local center=V(0,10.3,-5.75)
 local target=part(m,'Rim',V(.1,.1,.1),f*CFrame.new(center),C.orange,nil,false,1)
 local net=Instance.new('Folder');net.Name='Net';net.Parent=m
 for i=0,31 do
  local a=i*math.pi*2/32;local b=(i+1)*math.pi*2/32
  tube(m,'RimTube',f*(center+V(math.cos(a)*1.23,0,math.sin(a)*1.23)),f*(center+V(math.cos(b)*1.23,0,math.sin(b)*1.23)),.14,C.orange,false)
 end
 for i=0,11 do
  local a=i*math.pi/6;local b=a+.36
  for _,flip in ipairs({-1,1})do
   tube(net,'NetCord',f*(center+V(math.cos(a)*1.18,-.04,math.sin(a)*1.18)),f*(center+V(math.cos(a+flip*.28)*.92,-.85,math.sin(a+flip*.28)*.92)),.035,C.line,false)
   tube(net,'NetCord',f*(center+V(math.cos(a+flip*.28)*.92,-.85,math.sin(a+flip*.28)*.92)),f*(center+V(math.cos(b)*.7,-1.65,math.sin(b)*.7)),.035,C.line,false)
  end
 end
 return target
end
local function backstop(parent,center,z)
 local p=model(parent,'BackstopPanel');local w,h=37,11.5;local left=center-w/2
 for _,x in ipairs({left,center+w/2})do tube(p,'FencePost',V(x,.6,z),V(x,12.7,z),.23,C.steel,true)end
 for _,y in ipairs({.8,12.3})do tube(p,'FenceRail',V(left,y,z),V(left+w,y,z),.14,C.steel,false)end
 local function wire(x1,y1,x2,y2)
  local o=tube(p,'FenceWire',V(left+x1,.8+y1,z),V(left+x2,.8+y2,z),.035,C.steel,false)
  o.Transparency=.3;o.CastShadow=false
 end
 for t=-h,w,2.5 do
  local lo=math.max(0,-t);local hi=math.min(h,w-t)
  if hi>lo then wire(t+lo,lo,t+hi,hi)end
 end
 for t=0,w+h,2.5 do
  local lo=math.max(0,t-w);local hi=math.min(h,t)
  if hi>lo then wire(t-lo,lo,t-hi,hi)end
 end
end
local function seating(hub,side,zc)
 local m=model(hub,'Bleachers');local length=24
 for row=0,2 do
  local x=side*(51+row*2.7);local y=1.4+row*1.05
  -- Individual narrow timber slats; open space and braces underneath.
  for j=0,3 do part(m,'SeatSlat',V(.45,.18,length),CF(x+(j-1.5)*.48,y,zc),C.wood,M.WoodPlanks)end
  for _,zz in ipairs({zc-10,zc,zc+10})do
   tube(m,'SeatLeg',V(x,.55,zz),V(x,y-.14,zz),.17,C.steel,true)
   tube(m,'SeatCrossbar',V(x-side*1,.9,zz),V(x+side*1,y-.16,zz),.15,C.steel,false)
  end
 end
 for _,zz in ipairs({zc-10,zc+10})do
  tube(m,'DiagonalBrace',V(side*50,.7,zz),V(side*57,3.3,zz),.16,C.steel,false)
  tube(m,'BackRailPost',V(side*59,.6,zz),V(side*59,5.5,zz),.18,C.steel,true)
 end
 for i=0,2 do part(m,'BackSlat',V(.17,.38,length),CF(side*59,4.3+i*.5,zc),C.wood,M.WoodPlanks)end
end
local function floodlight(parent,x,z,side)
 local m=model(parent,'CourtLighting');local base=V(x,.55,z)
 tube(m,'Mast',base,base+V(0,20,0),.35,C.steel,true)
 tube(m,'Outreach',base+V(0,19.9,0),base+V(-side*2,19.9,0),.2,C.steel,false)
 for _,dz in ipairs({-.95,.95})do
  local f=CF(x-side*2,20,z+dz)*CFrame.Angles(0,side*math.pi/2,math.rad(25))
  part(m,'Luminaire',V(1.7,.45,1.5),f,C.steel,M.Metal,false)
  local lens=part(m,'LightLens',V(1.45,.04,1.25),f*CF(0,-.25,0),C.lamp,M.Neon,false)
  local light=Instance.new('SurfaceLight');light.Name='CourtLight';light.Face=Enum.NormalId.Bottom
  light.Range=45;light.Angle=105;light.Brightness=1.4;light.Color=C.lamp;light.Parent=lens
 end
end
function Court.Build(hub)
 local p=model(hub,'ShootoutCourt');p:SetAttribute('CourtVersion',Court.VERSION)
 local z=30;local y=.65
 part(p,'CourtFoundation',V(100,.1,144),CF(0,.46,z),C.concrete,M.Concrete)
 part(p,'Runoff',V(97,.07,140),CF(0,.55,z),C.runoff,M.Asphalt)
 part(p,'Floor',V(88,.055,128),CF(0,.615,z),C.sage,M.Asphalt)
 for _,s in ipairs({-1,1})do
  part(p,'Key',V(23,.025,24),CF(0,y,z+s*50),C.key,M.Asphalt)
  stripe(p,'Baseline',V(-42,y+.03,z+s*61),V(42,y+.03,z+s*61),.22,C.line)
  stripe(p,'Sideline',V(s*42,y+.03,z-61),V(s*42,y+.03,z+61),.22,C.line)
  for _,x in ipairs({-11.5,11.5})do
   stripe(p,'KeyLine',V(x,y+.04,z+s*61),V(x,y+.04,z+s*38),.22,C.line)
   for j=0,2 do stripe(p,'LaneTick',V(x,y+.04,z+s*(44+j*5)),V(x+(x<0 and -.8 or .8),y+.04,z+s*(44+j*5)),.16,C.line)end
  end
  stripe(p,'FreeThrowLine',V(-11.5,y+.04,z+s*38),V(11.5,y+.04,z+s*38),.22,C.line)
  arc(p,'FreeThrowArc',0,y+.04,z+s*38,11.5,s<0 and 0 or math.pi,s<0 and math.pi or math.pi*2,C.line)
  arc(p,'FreeThrowDashed',0,y+.04,z+s*38,11.5,s<0 and math.pi or 0,s<0 and math.pi*2 or math.pi,C.line,.18,true)
  arc(p,'ThreePointArc',0,y+.04,z+s*56,31,s<0 and 0 or math.pi,s<0 and math.pi or math.pi*2,C.line)
  for _,x in ipairs({-31,31})do stripe(p,'CornerLine',V(x,y+.04,z+s*56),V(x,y+.04,z+s*61),.22,C.line)end
  hoop(p,z+s*67,s<0 and math.pi or 0)
  for _,x in ipairs({-27.5,27.5})do backstop(p,x,z+s*74)end
  for _,offset in ipairs({-24,24})do seating(hub,s,z+offset)end
  for _,dz in ipairs({-52,52})do floodlight(p,s*68,z+dz,s)end
 end
 stripe(p,'HalfCourtLine',V(-42,y+.04,z),V(42,y+.04,z),.22,C.line)
 arc(p,'CenterCircle',0,y+.04,z,10,0,math.pi*2,C.line)
 local logo=text(p,'CenterMark','HP',V(9,.02,7),CF(0,y+.045,z),C.line,Enum.NormalId.Top)
 logo.Transparency=1
 for _,s in ipairs({-1,1})do
  local mark=text(p,'BaselineWordmark','HUSTLE PARK',V(35,.02,3),CF(0,y+.04,z+s*65),C.line,Enum.NormalId.Top);mark.Transparency=1
 end
 local panel=text(hub,'CourtSign','HUSTLE PARK  /  COMMUNITY COURT',V(30,1.8,.15),CF(-27,2,z-73.9),C.line)
 tube(hub,'SignPost',V(-41,.55,z-73.8),V(-41,2.9,z-73.8),.12,C.steel,false)
 tube(hub,'SignPost',V(-13,.55,z-73.8),V(-13,2.9,z-73.8),.12,C.steel,false)
 return p
end
return Court
