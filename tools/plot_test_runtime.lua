-- Minimal mathematical/Instance adapter for offline construction tests.
-- Does not simulate Roblox networking, animation, physics, UI rendering or engine events.
local function vec(x,y,z)
 return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,__type='Vector3'}, VM)
end
VM={__add=function(a,b)return vec(a.X+b.X,a.Y+b.Y,a.Z+b.Z)end,
 __sub=function(a,b)return vec(a.X-b.X,a.Y-b.Y,a.Z-b.Z)end,
 __unm=function(a)return vec(-a.X,-a.Y,-a.Z)end,
 __mul=function(a,b)if type(a)=='number'then a,b=b,a end;return vec(a.X*b,a.Y*b,a.Z*b)end,
 __div=function(a,b)return vec(a.X/b,a.Y/b,a.Z/b)end}
VM.__index=function(a,k)
 if k=='Magnitude'then return math.sqrt(a.X*a.X+a.Y*a.Y+a.Z*a.Z)end
 if k=='Unit'then return a/a.Magnitude end
 if k=='Dot'then return function(a,b)return a.X*b.X+a.Y*b.Y+a.Z*b.Z end end
 if k=='Cross'then return function(a,b)return vec(a.Y*b.Z-a.Z*b.Y,a.Z*b.X-a.X*b.Z,a.X*b.Y-a.Y*b.X)end end
 if k=='Lerp'then return function(a,b,t)return a+(b-a)*t end end
end
Vector3={new=vec};Vector3.zero=vec();Vector3.one=vec(1,1,1)
Vector3.xAxis=vec(1,0,0);Vector3.yAxis=vec(0,1,0);Vector3.zAxis=vec(0,0,1)
local function frame(p,r)return setmetatable({p=p or vec(),r=r or {1,0,0,0,1,0,0,0,1},__type='CFrame'},FM)end
local function rotate(f,v)local r=f.r;return vec(r[1]*v.X+r[2]*v.Y+r[3]*v.Z,r[4]*v.X+r[5]*v.Y+r[6]*v.Z,r[7]*v.X+r[8]*v.Y+r[9]*v.Z)end
FM={__mul=function(a,b)
 if b.__type=='Vector3' then return a.p+rotate(a,b)end
 local r={};for i=0,2 do for j=1,3 do local t=0;for k=1,3 do t=t+a.r[i*3+k]*b.r[(k-1)*3+j]end;r[i*3+j]=t end end
 return frame(a.p+rotate(a,b.p),r)
end}
FM.__index=function(a,k)
 if k=='Position'then return a.p end
 if k=='RightVector'then return vec(a.r[1],a.r[4],a.r[7])end
 if k=='UpVector'then return vec(a.r[2],a.r[5],a.r[8])end
 if k=='LookVector'then return vec(-a.r[3],-a.r[6],-a.r[9])end
 if k=='Inverse'then return function(a)local r=a.r;local inv=frame(vec(),{r[1],r[4],r[7],r[2],r[5],r[8],r[3],r[6],r[9]});inv.p=rotate(inv,-a.p);return inv end end
 if k=='ToObjectSpace'then return function(a,b)return a:Inverse()*b end end
 if k=='PointToObjectSpace'then return function(a,b)return a:Inverse()*b end end
end
CFrame={new=function(x,y,z)return frame(type(x)=='table' and x or vec(x,y,z))end}
function CFrame.fromMatrix(p,x,y,z)z=z or x:Cross(y);return frame(p,{x.X,y.X,z.X,x.Y,y.Y,z.Y,x.Z,y.Z,z.Z})end
function CFrame.lookAt(a,b,up)
 local z=(a-b).Unit;up=up or vec(0,1,0)
 if math.abs(up:Dot(z))>.999 then up=vec(0,0,1)end
 local x=up:Cross(z).Unit;local y=z:Cross(x);return CFrame.fromMatrix(a,x,y,z)
end
function CFrame.Angles(x,y,z)
 local c,s=math.cos,math.sin
 return frame(vec(),{1,0,0,0,c(x),-s(x),0,s(x),c(x)})*frame(vec(),{c(y),0,s(y),0,1,0,-s(y),0,c(y)})*frame(vec(),{c(z),-s(z),0,s(z),c(z),0,0,0,1})
end
local CM={__index={Lerp=function(a,b,t)return Color3.new(a.R+(b.R-a.R)*t,a.G+(b.G-a.G)*t,a.B+(b.B-a.B)*t)end}}
Color3={new=function(r,g,b)return setmetatable({R=r,G=g,B=b,__type='Color3'},CM)end}
function Color3.fromRGB(r,g,b)return Color3.new(r/255,g/255,b/255)end
function Color3.fromHex(s)s=s:gsub('#','');return Color3.fromRGB(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5,6),16))end
Enum=setmetatable({},{__index=function(t,k)local group=setmetatable({},{__index=function(g,n)local e={__type='Enum',group=k,Name=n};rawset(g,n,e);return e end});rawset(t,k,group);return group end})
UDim2={new=function(a,b,c,d)return {__type='UDim2',a=a,b=b,c=c,d=d}end,fromScale=function(a,b)return {__type='UDim2',a=a,b=0,c=b,d=0}end,fromOffset=function(a,b)return {__type='UDim2',a=0,b=a,c=0,d=b}end}
Vector2={new=function(x,y)return {__type='Vector2',X=x,Y=y}end}
NumberSequence={new=function(...)return {__type='Unsupported'}end}
ColorSequence={new=function(...)return {__type='Unsupported'}end}
Random={new=function(seed)
 math.randomseed(seed or 42)
 return {NextNumber=function(_,a,b)a=a or 0;b=b or 1;return a+math.random()*(b-a)end,NextInteger=function(_,a,b)return math.random(a,b)end}
end}
local methods={}
local IM={__index=function(o,k)
 if k=='Position' and o._props.CFrame then return o._props.CFrame.Position end
 if methods[k]then return methods[k]end
 local p=o._props[k];if p~=nil then return p end
 for _,child in ipairs(o._children)do if child.Name==k then return child end end
end,
__newindex=function(o,k,v)
 if k=='CFrame' and o._props.CFrame and v then
  local delta=v*o._props.CFrame:Inverse()
  for _,c in ipairs(o._children)do
   if c.ClassName=='Part' then
    for _,w in ipairs(c._children)do
     if w.ClassName=='WeldConstraint' and w.Part0==o and w.Part1==c then c.CFrame=delta*c.CFrame end
    end
   end
  end
 end
 if k=='Parent'then
  local old=o._props.Parent;if old then for i,c in ipairs(old._children)do if c==o then table.remove(old._children,i);break end end end
  if v then table.insert(v._children,o)end
 end
 o._props[k]=v
end}
Instance={new=function(class)
 local obj=setmetatable({_props={ClassName=class,Name=class},_children={},_attrs={}},IM)
 if class=='Part' or class=='WedgePart' or class=='SpawnLocation' or class=='MeshPart'then
  obj.CFrame=CFrame.new();obj.Size=vec(4,1,2);obj.Color=Color3.fromRGB(163,162,165)
 end
 return obj
end}
function methods:GetChildren()local t={};for i,c in ipairs(self._children)do t[i]=c end;return t end
function methods:GetDescendants()local t={};local function add(o)for _,c in ipairs(o._children)do t[#t+1]=c;add(c)end end;add(self);return t end
function methods:IsA(c)return self.ClassName==c or c=='BasePart' and (self.ClassName=='Part' or self.ClassName=='WedgePart' or self.ClassName=='SpawnLocation' or self.ClassName=='MeshPart')end
function methods:Clone()
 local copy=Instance.new(self.ClassName)
 for k,v in pairs(self._props)do if k~='Parent'then copy[k]=v end end
 for k,v in pairs(self._attrs)do copy:SetAttribute(k,v)end
 for _,c in ipairs(self:GetChildren())do c:Clone().Parent=copy end
 return copy
end
function methods:FindFirstChild(n)for _,c in ipairs(self._children)do if c.Name==n then return c end end end
function methods:WaitForChild(n)return assert(self:FindFirstChild(n),self.Name..' missing '..n)end
function methods:FindFirstChildOfClass(n)for _,c in ipairs(self._children)do if c.ClassName==n then return c end end end
function methods:SetAttribute(k,v)self._attrs[k]=v end
function methods:GetAttribute(k)return self._attrs[k]end
function methods:Destroy()for _,c in ipairs(self:GetChildren())do c:Destroy()end;self.Parent=nil end
function methods:GetPivot()return self.PrimaryPart and self.PrimaryPart.CFrame or CFrame.new()end
function methods:GetService(n)return self:WaitForChild(n)end
game=Instance.new('DataModel');game.Name='game'
for _,name in ipairs({'Workspace','ReplicatedStorage','ServerScriptService','StarterPlayer','Lighting','ServerStorage'})do local s=Instance.new(name);s.Name=name;s.Parent=game end
workspace=game.Workspace
local shared=Instance.new('Folder');shared.Name='Shared';shared.Parent=game.ReplicatedStorage
local config=Instance.new('Folder');config.Name='Config';config.Parent=shared
for _,name in ipairs({'PlotBuilder','PlotTargets','BallFactory','ShootingStation','PlotDecor'})do local m=Instance.new('ModuleScript');m.Name=name;m.Parent=shared end
for _,name in ipairs({'Basketballs','StationStyles'})do local m=Instance.new('ModuleScript');m.Name=name;m.Parent=config end
MODULES={}
require=function(o)return assert(MODULES[o.Name],o.Name..' not loaded')end
warn=print
function loadModule(name,source,parent)
 script=parent or shared:FindFirstChild(name)
 MODULES[name]=assert(load(source,name))()
 return MODULES[name]
end
