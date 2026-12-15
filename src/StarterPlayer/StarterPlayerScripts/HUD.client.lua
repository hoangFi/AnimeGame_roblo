-- Unified HUD + all collection menus (MenuView v5, docs/ui/style_v5.md).
-- Older: archive/HUD_cartoon_v3.client.lua, archive/HUD_dark_v1.client.lua.
local Players=game:GetService('Players')
local RS=game:GetService('ReplicatedStorage')
local Input=game:GetService('UserInputService')
local player=Players.LocalPlayer
local shared=RS:WaitForChild('Shared')
local View=require(shared:WaitForChild('MenuView'))
local Catalog=require(shared.Config.Catalog)
local Look=require(shared.BallerLook)
local Rig=require(shared.BallerR15)
local remotes=RS:WaitForChild('Remotes')
local playerGui=player:WaitForChild('PlayerGui')
for _,name in ipairs({'HUD','InventoryUI','BallersButtonUI','GameHUD'})do local old=playerGui:FindFirstChild(name);if old then old:Destroy()end end
local gui=Instance.new('ScreenGui');gui.Name='GameHUD';gui.ResetOnSpawn=false;gui.DisplayOrder=20;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets;gui.Parent=playerGui
local host=Instance.new('Frame');host.Name='SafeArea';host.Size=UDim2.fromScale(1,1);host.BackgroundTransparency=1;host.Parent=gui
local state={cash=0,search='',code='',busy=false,newBallers=0,sort='rarity'};local rendered;local draw;local refresh;local connections={}
local actions={};local previewConnections={};local pending=false;local refreshing=false
local messages={not_enough_cash='You need more cash for this ball.',not_owned='Recruit this Baller first.',already_redeemed='You have already used that code.',invalid_code='That code is not valid.',not_ready='This milestone is still in progress.',already_claimed='Reward already claimed.',no_empty_slot='Your court is full. Bench a Baller first.',r15_required='Anime skins need an R15 player avatar.',no_character='Respawn, then try again.',model_unavailable='This character model is not loaded yet.',too_fast='Please wait a moment, then try again.',no_plot='Your plot is still loading.',loading='Your data is still loading.',server_error='The server could not complete this action.',need_shots='Your team needs more shots first.',max_slots='All court slots are unlocked.',already_equipped='That Baller is already on the court.'}
local toastId=0
local function toast(message,good)
 toastId=toastId+1;local token=toastId
 local old=gui:FindFirstChild('Feedback');if old then old:Destroy()end
 local t=Instance.new('TextLabel');t.Name='Feedback';t.AnchorPoint=Vector2.new(.5,0);t.Position=UDim2.new(.5,0,0,10);t.Size=UDim2.new(1,-32,0,48);t.BackgroundColor3=Color3.new(1,1,1);t.TextColor3=good and Color3.fromHex('2FAF4A') or Color3.fromHex('E8323D');t.Text=message;t.TextSize=20;t.Font=Enum.Font.FredokaOne;t.TextWrapped=true;t.BorderSizePixel=0;t.ZIndex=50;t.Parent=gui
 local limit=Instance.new('UISizeConstraint');limit.MaxSize=Vector2.new(560,64);limit.Parent=t
 local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(0,14);corner.Parent=t
 local edge=Instance.new('UIStroke');edge.Thickness=3.5;edge.Color=Color3.fromHex('172033');edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;edge.Parent=t
 task.delay(4,function()if token==toastId then t:Destroy()end end)
end
local function preview(info)
 local viewport=info.viewport;local record=Catalog.ById[info.id]
 local model=record and Rig.Build(Look.Spec(record))
 if not model then
  local text=Instance.new('TextLabel');text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text='3D model not loaded yet';text.TextColor3=View.Colors.muted;text.Font=Enum.Font.Gotham;text.TextSize=14;text.Parent=viewport;return
 end
 for _,o in ipairs(model:GetDescendants())do
  if o:IsA('BasePart')then o.Anchored=true;o.CanCollide=false
  elseif o:IsA('LuaSourceContainer')or o:IsA('BillboardGui')or o:IsA('ParticleEmitter')or o:IsA('Trail')or o:IsA('Beam')then o:Destroy()end
 end
 local world=Instance.new('WorldModel');world.Parent=viewport;model.Parent=world
 local cf,size=model:GetBoundingBox();local target=cf.Position+Vector3.new(0,size.Y*.04,0)
 local camera=Instance.new('Camera');camera.FieldOfView=35;camera.Parent=viewport;viewport.CurrentCamera=camera
 local angle=.35;local zoom=1;local dragging=false;local lastX
 local function aim()
  local aspect=math.max(.25,viewport.AbsoluteSize.X/math.max(1,viewport.AbsoluteSize.Y))
  local distance=math.max(size.Y,size.X/aspect)*2.7*zoom
  camera.CFrame=CFrame.lookAt(target+Vector3.new(math.sin(angle)*distance,size.Y*.08,-math.cos(angle)*distance),target)
 end
 aim();previewConnections[#previewConnections+1]=viewport:GetPropertyChangedSignal('AbsoluteSize'):Connect(aim)
 previewConnections[#previewConnections+1]=viewport.InputBegan:Connect(function(input)
  if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=true;lastX=input.Position.X end
 end)
 previewConnections[#previewConnections+1]=Input.InputChanged:Connect(function(input)
  if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch)then angle=angle+(input.Position.X-lastX)*.014;lastX=input.Position.X;aim()end
 end)
 previewConnections[#previewConnections+1]=Input.InputEnded:Connect(function(input)if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then dragging=false end end)
 previewConnections[#previewConnections+1]=viewport.InputChanged:Connect(function(input)if input.UserInputType==Enum.UserInputType.MouseWheel then zoom=math.clamp(zoom-input.Position.Z*.08,.7,1.7);aim()end end)
end
-- Mặt nhân vật trong các ô: dựng model 1 lần cho mỗi id rồi clone vào ViewportFrame
local portraitCache={}
local function portraitTemplate(id)
 local c=portraitCache[id];if c~=nil then return c or nil end
 local record=Catalog.ById[id]
 local ok,model=pcall(function()return record and Rig.Build(Look.Spec(record))end)
 local head=ok and model and model:FindFirstChild('Head')
 if not head then portraitCache[id]=false;return nil end
 for _,o in ipairs(model:GetDescendants())do
  if o:IsA('BasePart')then o.Anchored=true;o.CanCollide=false
  elseif o:IsA('LuaSourceContainer')or o:IsA('BillboardGui')or o:IsA('ParticleEmitter')or o:IsA('Trail')or o:IsA('Beam')or o:IsA('Sound')then o:Destroy()end
 end
 local root=model:FindFirstChild('HumanoidRootPart')or model.PrimaryPart or head
 local look=root.CFrame.LookVector;local size=head.Size
 local target=head.Position+Vector3.new(0,size.Y*.12,0)
 local dist=math.max(size.X,size.Y)*5
 c={model=model,cam=CFrame.lookAt(target+look*dist+Vector3.new(0,size.Y*.2,0),target)}
 portraitCache[id]=c;return c
end
local function fillPortraits(list)
 task.spawn(function()
  for _,p in ipairs(list or {})do
   if p.viewport.Parent then
    local c=portraitTemplate(p.id)
    if c and p.viewport.Parent then pcall(function()
     local m=c.model:Clone();m.Parent=p.viewport
     local cam=Instance.new('Camera');cam.FieldOfView=26;cam.CFrame=c.cam;cam.Parent=p.viewport;p.viewport.CurrentCamera=cam
    end)elseif not c and p.viewport.Parent then
     -- nhân vật chưa có model 3D: hiện chữ cái đầu tên thay cho ô trống
     local record=Catalog.ById[p.id];local name=record and (record.name or record.displayName) or '?'
     local t=Instance.new('TextLabel');t.Name='Initial';t.BackgroundTransparency=1;t.Size=UDim2.fromScale(1,1);t.Text=string.upper(string.sub(name,1,1));t.Font=Enum.Font.FredokaOne;t.TextScaled=true;t.TextColor3=Color3.new(1,1,1);t.Parent=p.viewport
     local pad=Instance.new('UIPadding');pad.PaddingTop=UDim.new(.18,0);pad.PaddingBottom=UDim.new(.18,0);pad.Parent=t
     local s=Instance.new('UIStroke');s.Thickness=3;s.Color=Color3.fromHex('172033');s.Parent=t
    end
   end
  end
 end)
end
local function updateSelected()
 if not state.selected or not state.data then return end
 local list=state.tab=='Skins' and state.data.skins or state.tab=='Inventory' and state.data.items or state.data.index
 for _,e in ipairs(list)do if (state.selected.uid and e.uid==state.selected.uid)or(not state.selected.uid and e.id==state.selected.id)then state.selected=e;return end end
 state.selected=nil
end
draw=function()
 for _,c in ipairs(previewConnections)do c:Disconnect()end;previewConnections={}
 -- giữ vị trí cuộn khi vẽ lại cùng một tab (refresh mỗi lần có Baller mới)
 local keep;local lastTab=rendered and rendered.tab
 local oldScroll=rendered and rendered.panel and rendered.panel:FindFirstChild('ContentScroll')
 if oldScroll and lastTab==state.tab then keep=oldScroll.CanvasPosition end
 if rendered then rendered.root:Destroy()end
 local size=host.AbsoluteSize;if size.X<1 or size.Y<1 then return end
 rendered=View.Render(host,size.X,size.Y,state,actions);rendered.tab=state.tab
 local newScroll=keep and rendered.panel and rendered.panel:FindFirstChild('ContentScroll')
 if newScroll then newScroll.CanvasPosition=keep end
 fillPortraits(rendered.portraits)
 if rendered.preview then preview(rendered.preview)end
end
local function wallet()
 if rendered then rendered.cash.Text='$'..View.Number(state.cash);rendered.rate.Text='+$'..View.Number(state.data and state.data.income)..'/s' end
end
refresh=function()
 pending=true;if refreshing then return end;refreshing=true
 task.spawn(function()
  repeat
   pending=false;task.wait(.22)
   local ok,data=pcall(function()return remotes:WaitForChild('GetMenuData'):InvokeServer()end)
   if ok and data then state.data=data;state.error=nil;updateSelected();state.cash=data.cash;draw()
   elseif not state.data then state.error='Could not load your collection.';draw()end
  until not pending
  refreshing=false
 end)
end
function actions.open(tab)state.tab=state.tab==tab and nil or tab;state.pick=nil;if tab=='Inventory' then state.newBallers=0 end;state.search='';state.selected=nil;player:SetAttribute('MenuOpen',state.tab~=nil);draw();if state.tab then refresh()end end
function actions.travel(where)actions.close();remotes:WaitForChild('Travel'):FireServer(where)end
function actions.close()state.tab=nil;state.selected=nil;player:SetAttribute('MenuOpen',false);draw()end
function actions.search(q)state.search=q:sub(1,60);draw()end
function actions.select(e)state.selected=e;draw()end
function actions.pick(id)state.pick=state.pick~=id and id or nil;draw()end
local sortOrder={rarity='income',income='name',name='rarity'}
function actions.sort()state.sort=sortOrder[state.sort or 'rarity']or 'rarity';draw()end
function actions.refresh()refresh()end
function actions.action(kind,id)
 if state.busy then return end;state.busy=true;draw()
 task.spawn(function()
  local ok,result=pcall(function()
   if kind=='EquipBaller' or kind=='UnequipBaller'then return remotes:WaitForChild(kind):InvokeServer(id)end
   if kind=='UnlockSlot'then return remotes:WaitForChild('UnlockSlot'):InvokeServer()end
   return remotes:WaitForChild('MenuAction'):InvokeServer(kind,id)
  end)
  state.busy=false
  if ok and result and result.ok then
   local quiet={EquipBaller=true,UnequipBaller=true,EquipBall=true}
   if result.reward and result.reward>0 then toast('Claimed $'..View.Number(result.reward)..'!',true)
   elseif kind=='UnlockSlot' then toast('New court slot unlocked!',true)
   elseif not quiet[kind] then toast('Updated successfully.',true)end
   if kind=='RedeemCode'then state.code=''end
  else toast(messages[result and result.reason]or 'Could not complete this action. Please try again.',false)end
  draw();refresh()
 end)
end
function actions.code(value)state.code=value:sub(1,40);actions.action('RedeemCode',state.code)end
host:GetPropertyChangedSignal('AbsoluteSize'):Connect(draw)
Input.InputBegan:Connect(function(input,processed)if not processed and input.KeyCode==Enum.KeyCode.Escape and state.tab then actions.close()end end)
-- Baller mới do NPC tuyển: số đỏ trên nút BALLERS (xoá khi mở Ballers)
task.spawn(function()remotes:WaitForChild('Recruited').OnClientEvent:Connect(function()if state.tab~='Inventory' then state.newBallers=state.newBallers+1 end end)end)
for _,name in ipairs({'InventoryChanged','MenuChanged'})do task.spawn(function()remotes:WaitForChild(name).OnClientEvent:Connect(refresh)end)end
local function stat(stat)
 if stat.Name=='Cash'then state.cash=stat.Value;wallet();stat:GetPropertyChangedSignal('Value'):Connect(function()state.cash=stat.Value;wallet()end)
 elseif stat.Name=='Makes' or stat.Name=='Shots'then stat:GetPropertyChangedSignal('Value'):Connect(function()
  if state.data then state.data[stat.Name=='Makes' and 'makes' or 'shots']=stat.Value end
  -- Only refresh visible progress pages, rather than rebuilding code inputs every shot.
  if state.tab=='Achievements' or state.tab=='Profile'then refresh()end
 end)end
end
task.spawn(function()local stats=player:WaitForChild('leaderstats');for _,s in ipairs(stats:GetChildren())do stat(s)end;stats.ChildAdded:Connect(stat)end)
player:SetAttribute('MenuOpen',false);draw();refresh()
