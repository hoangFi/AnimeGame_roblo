local V3={} V3.__index=function(t,k)
  if k=="Magnitude" then return math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z) end
  if k=="Unit" then local m=math.sqrt(t.X*t.X+t.Y*t.Y+t.Z*t.Z); if m==0 then m=1 end return Vector3.new(t.X/m,t.Y/m,t.Z/m) end
  return V3[k] end
Vector3={new=function(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0},V3) end}
V3.__add=function(a,b) return Vector3.new(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
V3.__sub=function(a,b) return Vector3.new(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
V3.__mul=function(a,b) if type(a)=="number" then a,b=b,a end if type(b)=="number" then return Vector3.new(a.X*b,a.Y*b,a.Z*b) end return Vector3.new(a.X*b.X,a.Y*b.Y,a.Z*b.Z) end
V3.__div=function(a,b) return Vector3.new(a.X/b,a.Y/b,a.Z/b) end
function V3.Lerp(a,b,t) return a+(b-a)*t end
function V3.Cross(a,b) return Vector3.new(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X) end
function V3.Dot(a,b) return a.X*b.X+a.Y*b.Y+a.Z*b.Z end
Vector3.one=Vector3.new(1,1,1) Vector3.yAxis=Vector3.new(0,1,0) Vector3.xAxis=Vector3.new(1,0,0) Vector3.zAxis=Vector3.new(0,0,1)
local CFm={} CFm.__index=CFm
CFrame={new=function(x,y,z) if type(x)=="table" then return setmetatable({Position=x},CFm) end return setmetatable({Position=Vector3.new(x,y,z)},CFm) end}
CFm.__mul=function(a,b) if getmetatable(b)==V3 then return a.Position+b end return CFrame.new(a.Position+b.Position) end
CFm.__add=function(a,b) return CFrame.new(a.Position+b) end
CFrame.lookAt=function(a,b) assert(getmetatable(a)==V3 and getmetatable(b)==V3,"lookAt args") return CFrame.new(a) end
CFrame.Angles=function() return CFrame.new(0,0,0) end
Color3={new=function(r,g,b) return {r,g,b} end, fromRGB=function(r,g,b) return {r,g,b} end, fromHex=function(h) return {h} end}
local function seq(name) return {new=function(...) local a={...} assert(#a>0,name) return {name,a} end} end
ColorSequence=seq("CS") ColorSequenceKeypoint=seq("CSK") NumberSequence=seq("NS") NumberSequenceKeypoint=seq("NSK") NumberRange=seq("NR")
Vector2={new=function(x,y) return {x,y} end}
TweenInfo={new=function(...) return {...} end}
Enum=setmetatable({},{__index=function(t,k) local e=setmetatable({},{__index=function(_,v) return k.."."..v end}) rawset(t,k,e) return e end})
Random={new=function() return {NextNumber=function(_,a,b) return a+(b-a)*math.random() end} end}
math.clamp=function(x,a,b) return math.max(a,math.min(b,x)) end
local Inst={} 
local function event() local e={fns={}} function e:Connect(f) table.insert(self.fns,f) return {Disconnect=function() end} end return e end
local function isPart(c) return c=="Part" or c=="MeshPart" end
local VALID={Part={Name=1,Size=1,CFrame=1,Color=1,Material=1,Anchored=1,CanCollide=1,CanTouch=1,CanQuery=1,CastShadow=1,Parent=1,Transparency=1,Massless=1,Shape=1},
 ParticleEmitter={Name=1,Texture=1,LightInfluence=1,Rotation=1,Shape=1,ShapeStyle=1,ShapeInOut=1,Lifetime=1,Speed=1,Acceleration=1,Drag=1,Size=1,Squash=1,Transparency=1,LightEmission=1,RotSpeed=1,ZOffset=1,Rate=1,Color=1,SpreadAngle=1,EmissionDirection=1,Enabled=1,Parent=1,Orientation=1,Brightness=1},
 PointLight={Range=1,Shadows=1,Color=1,Brightness=1,Enabled=1,Parent=1},
 WeldConstraint={Part0=1,Part1=1,Parent=1}, Attachment={Name=1,Position=1,Parent=1},
 Trail={Attachment0=1,Attachment1=1,Color=1,LightEmission=1,Lifetime=1,FaceCamera=1,WidthScale=1,Transparency=1,Parent=1,Enabled=1},
 Folder={Name=1,Parent=1,CurrentCamera=1}, Model={Name=1,Parent=1}, MeshPart={Name=1,Parent=1,Color=1,Size=1,CFrame=1}, SpecialMesh={MeshType=1,Scale=1,Parent=1}}
local count={}
local function new(class)
  count[class]=(count[class] or 0)+1
  local o={ClassName=class,Name=class,children={},AncestryChanged=event()}
  local props={}
  local mt={}
  mt.__index=function(t,k)
    if props[k]~=nil then return props[k] end
    if k=="Position" and props.CFrame then return props.CFrame.Position end
    return Inst[k]
  end
  mt.__newindex=function(t,k,v)
    assert(VALID[class] and VALID[class][k], "bad prop "..class.."."..tostring(k))
    if k=="Parent" then
      if props.Parent then for i,c in ipairs(props.Parent.children) do if c==t then table.remove(props.Parent.children,i) break end end end
      if v then table.insert(v.children,t) end
    end
    props[k]=v
  end
  return setmetatable(o,mt)
end
function Inst:FindFirstChild(n) for _,c in ipairs(self.children) do if c.Name==n then return c end end end
function Inst:IsA(c) if c=="BasePart" then return isPart(self.ClassName) end return self.ClassName==c end
function Inst:GetDescendants() local out={} local function r(o) for _,c in ipairs(o.children) do table.insert(out,c) r(c) end end r(self) return out end
function Inst:GetChildren() return self.children end
function Inst:Destroy() self.Parent=nil end
function Inst:Emit(n) assert(self.ClassName=="ParticleEmitter") end
function Inst:GetBoundingBox() return CFrame.new(0,3,0), Vector3.new(4,6,2) end
Instance={new=new}
workspace=new("Folder") workspace.CurrentCamera={CFrame=CFrame.new(0,5,-20)}
local hb=event()
local services={TweenService={Create=function(_,o,i,p) for k,v in pairs(p) do o[k]=v end return {Play=function() end} end},
 RunService={Heartbeat=hb,IsClient=function() return true end,IsStudio=function() return true end}, Debris={AddItem=function() end}}
QUALITY=10 REDUCED=false
services.GuiService=setmetatable({},{__index=function(_,k) if k=="ReducedMotionEnabled" then return REDUCED end end})
UserSettings=function() return {GetService=function() return {SavedQualityLevel={Value=QUALITY}} end} end
table.clear=function(t) for k in pairs(t) do t[k]=nil end end
game={GetService=function(_,n) return services[n] end}
local delayed={}
task={delay=function(t,f,...) table.insert(delayed,{f,{...}}) end, wait=function() end, spawn=function(f,...) f(...) end}
os.clock=os.clock
-- load module
local KiVFX=dofile(arg and arg[1] or "KiVFX.lua")
local model=new("Model") model.Parent=workspace
local function part(name,y) local p=new("Part") p.Name=name p.Size=Vector3.new(2,2,1) p.CFrame=CFrame.new(0,y,0) p.Parent=model return p end
part("HumanoidRootPart",3) part("Torso",3) part("Head",4.5)
local hair=new("MeshPart") hair.Name="Goko_Hair" hair.Color={0,0,0} hair.Parent=model
local a=KiVFX.Aura(model,"Ki",0.3) assert(a and a.main and a.ring and a.swirl)
a:SetPreset("Gold") a:SetIntensity(1)
for i=1,5 do for _,f in ipairs(hb.fns) do f() end end
assert(#a.bolts>0,"no bolts")
local a2=KiVFX.PowerUp(model,"Gold",{Hold=1}) assert(a2==a,"aura reuse")
assert(hair.Color[1]==255,"hair gold")
for _,d in ipairs(delayed) do d[1](table.unpack(d[2])) end delayed={}
local ball=new("Part") ball.Name="Ball" ball.Size=Vector3.new(1.5,1.5,1.5) ball.CFrame=CFrame.new(0,4,-2) ball.Parent=workspace
local stop=KiVFX.ChargeBall(ball,"Gold") local shell=stop() assert(shell)
local ts=KiVFX.BallTrail(ball,"Gold",shell) ts()
local ts2=KiVFX.BallTrail(ball,"Violet") ts2()
assert(KiVFX.Impact(Vector3.new(0,10,-20),"Crimson",1.4))
assert(KiVFX.PresetFor({fx={type="Ki",preset="Gold"}})=="Gold" and KiVFX.PresetFor({fx={type="Sparkle"}})==nil and KiVFX.PresetFor(nil)==nil)
a:SetPreset("Ki") for _,f in ipairs(hb.fns) do f() end
for _,b in ipairs(a.bolts) do assert(b.Transparency==1,"bolt visible") end
assert(#a.bolts==12,"pool size "..#a.bolts)
local tier=KiVFX.Settings() assert(tier.rate==1)
QUALITY=2 REDUCED=true os.clock=function() return 1e9 end
for _,f in ipairs(hb.fns) do f() end
local t2,rm=KiVFX.Settings() assert(t2.rate==0.4 and rm==true,"low tier")
a:SetPreset("Gold") a:SetIntensity(1) for _,f in ipairs(hb.fns) do f() end
for _,b in ipairs(a.bolts) do assert(b.Transparency==1,"bolts off in reduced motion") end
KiVFX.PowerUp(model,"Gold",{Hold=1}) assert(KiVFX.Impact(Vector3.new(0,10,-20),"Ki",1))
a:Destroy() assert(a.dead)
local s="" for k,v in pairs(count) do s=s..k.."="..v.." " end print("KIVFX_OK",s)
