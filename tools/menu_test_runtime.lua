-- Minimal native GUI model used only for offline layout checks.
math.atan2=math.atan2 or math.atan
local function signal()
 local s={listeners={}}
 function s:Connect(fn)table.insert(self.listeners,fn);return {Disconnect=function()end}end
 function s:Fire(...)for _,fn in ipairs(self.listeners)do fn(...)end end
 return s
end
Signal=signal
Enum=setmetatable({},{__index=function(t,k)local v=setmetatable({},{__index=function(_,name)return k..'.'..name end});rawset(t,k,v);return v end})
Color3={fromRGB=function(r,g,b)return {R=r/255,G=g/255,B=b/255}end,new=function(r,g,b)return {R=r,G=g,B=b}end}
function Color3.fromHex(h)h=h:gsub('#','');return Color3.fromRGB(tonumber(h:sub(1,2),16),tonumber(h:sub(3,4),16),tonumber(h:sub(5,6),16))end
UDim={new=function(s,o)return {Scale=s,Offset=o}end}
UDim2={new=function(xs,xo,ys,yo)return {X=UDim.new(xs,xo),Y=UDim.new(ys,yo)}end}
function UDim2.fromOffset(x,y)return UDim2.new(0,x,0,y)end
function UDim2.fromScale(x,y)return UDim2.new(x,0,y,0)end
Vector2={new=function(x,y)return {X=x,Y=y}end};Vector3={new=function(x,y,z)return {X=x,Y=y,Z=z}end}
local methods={}
function methods:GetChildren()return self._children end
function methods:GetDescendants()local out={};local function visit(o)for _,c in ipairs(o._children)do out[#out+1]=c;visit(c)end end;visit(self);return out end
function methods:FindFirstChild(name)for _,c in ipairs(self._children)do if c.Name==name then return c end end end
function methods:WaitForChild(name)local child=self:FindFirstChild(name);assert(child,name);return child end
function methods:GetPropertyChangedSignal(name)self._signals[name]=self._signals[name]or signal();return self._signals[name]end
function methods:Destroy()for i=#self._children,1,-1 do self._children[i]:Destroy()end;self.Parent=nil;self.Destroyed=true end
function methods:IsA(kind)return self.ClassName==kind end
function methods:SetAttribute(k,v)self._attributes[k]=v end
function methods:GetAttribute(k)return self._attributes[k]end
function methods:FireClient(...)self._last={...}end
local mt={}
function mt.__index(t,k)
 if methods[k]then return methods[k]end
 if k=='Parent'then return rawget(t,'_parent')end
 if k=='Activated' or k=='FocusLost' or k=='OnClientEvent' or k=='PlayerAdded' or k=='PlayerRemoving' or k=='CharacterAppearanceLoaded'then
  local s=signal();rawset(t,k,s);return s
 end
 return methods.FindFirstChild(t,k)
end
function mt.__newindex(t,k,v)
 if k=='Parent'then
  local old=rawget(t,'_parent');if old then for i,c in ipairs(old._children)do if c==t then table.remove(old._children,i);break end end end
  rawset(t,'_parent',v);if v then table.insert(v._children,t)end
 else rawset(t,k,v)end
end
Instance={new=function(kind)return setmetatable({ClassName=kind,Name=kind,_children={},_signals={},_attributes={}},mt)end}
local function folder(name,parent)local f=Instance.new('Folder');f.Name=name;f.Parent=parent;return f end
Services={}
game={GetService=function(_,name)if not Services[name]then Services[name]=folder(name)end;return Services[name]end}
function Node(path)
 local parent
 for name in path:gmatch('[^/]+')do
  local nextNode=parent and parent:FindFirstChild(name)or Services[name]
  if not nextNode then nextNode=folder(name,parent);if not parent then Services[name]=nextNode end end
  parent=nextNode
 end
 parent._path=path;return parent
end
warn=function()end
task={defer=function(fn)fn()end,wait=function()end}
return true




