-- Native Roblox UI, rendered from a server snapshot. All actions are callbacks.
local Icons=require(script.Parent.MenuIcons)
local Config=require(script.Parent.Config.MenuConfig)
local Rarities=require(script.Parent.Config.Rarities)
local View={}
local C={bg=Color3.fromRGB(16,22,35),panel=Color3.fromRGB(23,31,47),card=Color3.fromRGB(32,43,62),line=Color3.fromRGB(53,67,86),text=Color3.fromRGB(244,242,231),muted=Color3.fromRGB(155,174,193),gold=Color3.fromRGB(255,192,78),ink=Color3.fromRGB(36,29,20),green=Color3.fromRGB(126,223,178)}
View.Colors=C
local function make(kind,parent,props)
 local o=Instance.new(kind);for k,v in pairs(props or {})do o[k]=v end;o.Parent=parent;return o
end
local function box(parent,x,y,w,h,color,r)
 local o=make('Frame',parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=color or C.card,BorderSizePixel=0})
 make('UICorner',o,{CornerRadius=UDim.new(0,r or 12)});return o
end
local function label(parent,text,x,y,w,h,size,color,bold)
 return make('TextLabel',parent,{BackgroundTransparency=1,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=tostring(text or ''),TextColor3=color or C.text,Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,TextSize=size or 14,TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd,TextWrapped=false})
end
local function button(parent,text,x,y,w,h,callback,enabled,secondary)
 local b=make('TextButton',parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),Text=text,Font=Enum.Font.GothamBold,TextSize=13,BorderSizePixel=0,AutoButtonColor=enabled~=false,BackgroundColor3=enabled==false and C.line or secondary and C.card or C.gold,TextColor3=enabled==false and C.muted or secondary and C.text or C.ink})
 make('UICorner',b,{CornerRadius=UDim.new(0,9)});if enabled~=false and callback then b.Activated:Connect(callback)end;return b
end
local function rarity(r)return Rarities.Data[r] and Rarities.Data[r].Color or C.muted end
local function number(n)
 n=tonumber(n)or 0
 if n>=1e9 then return string.format('%.1fB',n/1e9)elseif n>=1e6 then return string.format('%.1fM',n/1e6)elseif n>=1e3 then return string.format('%.1fK',n/1e3)end
 return string.format('%.0f',n)
end
View.Number=number
local function scroller(parent,x,y,w,h)
 return make('ScrollingFrame',parent,{Name='ContentScroll',Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundTransparency=1,BorderSizePixel=0,ScrollBarThickness=3,ScrollBarImageColor3=C.muted,CanvasSize=UDim2.fromOffset(0,0),ScrollingDirection=Enum.ScrollingDirection.Y})
end
local function field(parent,placeholder,value,x,y,w,h)
 local t=make('TextBox',parent,{Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),BackgroundColor3=C.bg,BorderSizePixel=0,Font=Enum.Font.Gotham,TextSize=14,TextColor3=C.text,PlaceholderColor3=C.muted,PlaceholderText=placeholder,Text=value or '',ClearTextOnFocus=false,TextXAlignment=Enum.TextXAlignment.Left})
 make('UICorner',t,{CornerRadius=UDim.new(0,9)});make('UIPadding',t,{PaddingLeft=UDim.new(0,12),PaddingRight=UDim.new(0,12)});return t
end
function View.Render(parent,w,h,state,actions)
 local root=make('Frame',parent,{Name='MenuRoot',Size=UDim2.fromScale(1,1),BackgroundTransparency=1})
 local mobile=w<700;local dockH=mobile and 66 or 0
 local wallet=box(root,18,mobile and 10 or h-100,238,76,C.panel)
 if mobile then wallet.Position=UDim2.fromOffset(math.floor((w-238)/2),10)end
 Icons.Draw(wallet,'cash',32,C.gold,12,10)
 label(wallet,'BALANCE',54,9,160,15,10,C.muted,true)
 local cash=label(wallet,'$'..number(state.cash),54,26,172,28,25,C.text,true)
 local rate=label(wallet,'+$'..number(state.data and state.data.income)..' / sec',54,55,172,15,11,C.green)
 local dock=box(root,mobile and 8 or 18,mobile and h-70 or math.max(90,math.floor((h-400)/2)),mobile and w-16 or 68,mobile and 60 or 394,C.panel)
 for i,tab in ipairs(Config.Tabs)do
  local bw=mobile and (w-24)/7 or 60;local x=mobile and 4+(i-1)*bw or 4;local y=mobile and 4 or 4+(i-1)*55
  local b=button(dock,'',x,y,bw-2,50,function()actions.open(tab.id)end,true,true)
  b.BackgroundColor3=state.tab==tab.id and C.line or C.panel
  Icons.Draw(b,tab.icon,23,state.tab==tab.id and C.gold or C.text,(bw-25)/2,3)
  local t=label(b,tab.id=='Achievements' and 'Goals' or tab.label,0,31,bw-2,14,mobile and 8 or 9,state.tab==tab.id and C.gold or C.muted,true);t.TextXAlignment=Enum.TextXAlignment.Center
  if tab.id=='Achievements' and state.data and state.data.readyAchievements>0 then box(b,bw-16,2,7,7,C.gold,4)end
 end
 if not state.tab then return {root=root,cash=cash,rate=rate}end
 local dim=make('TextButton',root,{Name='Dismiss',Text='',AutoButtonColor=false,Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.4,BorderSizePixel=0});dim.Activated:Connect(actions.close)
 -- Keep the dock above the dismiss layer and content on top of both.
 dock.Parent=nil;dock.Parent=root
 local pw=math.min(1010,w-(mobile and 20 or 122));local ph=math.min(674,h-(mobile and 174 or 58))
 local px=mobile and math.floor((w-pw)/2)or 102+math.floor((w-112-pw)/2);local py=mobile and 94 or math.floor((h-ph)/2)
 local panel=box(root,px,py,pw,ph,C.bg,16);panel.Name='MainPanel'
 box(panel,0,0,pw,4,C.gold,2)
 local tab;for _,t in ipairs(Config.Tabs)do if t.id==state.tab then tab=t end end
 Icons.Draw(panel,tab.icon,26,C.gold,18,20)
 label(panel,tab.label,56,14,pw-112,30,23,C.text,true)
 label(panel,tab.subtitle,20,51,pw-40,20,12,C.muted)
 button(panel,'X',pw-48,18,30,30,actions.close,true,true)
 local info={root=root,cash=cash,rate=rate,panel=panel}
 if not state.data then
  label(panel,state.error or 'Loading your collection...',20,100,pw-40,60,16,C.muted)
  button(panel,'Retry',20,180,120,38,actions.refresh,true);return info
 end
 local data=state.data;local cy=88
 if state.tab=='Inventory' or state.tab=='Index' or state.tab=='Skins'then
  local input=field(panel,'Search name or rarity...',state.search,20,83,pw-120,36)
  local function search()actions.search(input.Text)end
  input.FocusLost:Connect(function(enter)if enter then search()end end)
  button(panel,'Find',pw-92,83,72,36,search,true,true);cy=132
 end
 local scroll=scroller(panel,16,cy,pw-32,ph-cy-16);local sw=pw-36;local y=0
 local function note(text)
  label(scroll,text,4,y,sw-8,40,13,C.muted);y=y+48
 end
 local function action(text,id,kind,enabled,x,by,width,parentNode)
  button(parentNode or scroll,state.busy and 'Please wait...' or text,x,by,width,36,function()actions.action(kind,id)end,enabled~=false and not state.busy)
 end
 local function matches(e)
  local q=(state.search or ''):lower();return q=='' or (e.name..' '..(e.rarity or '')..' '..(e.group or '')):lower():find(q,1,true)~=nil
 end
 if state.tab=='Profile'then
  local hero=box(scroll,4,0,sw-8,126,C.panel)
  make('ImageLabel',hero,{Position=UDim2.fromOffset(14,18),Size=UDim2.fromOffset(78,78),BackgroundColor3=C.card,BorderSizePixel=0,Image='rbxthumb://type=AvatarHeadShot&id='..data.profile.userId..'&w=420&h=420'})
  label(hero,data.profile.name,106,22,sw-128,28,21,C.text,true);label(hero,'@'..data.profile.username,106,54,sw-128,20,13,C.muted)
  label(hero,'PLAYER ID  '..data.profile.userId,106,84,sw-128,16,10,C.muted);y=140
  local stats={{'Baskets made',number(data.makes)},{'Team shots',number(data.shots)},{'Collection',data.discovered..' / '..data.totalCatalog},{'Court lineup',data.equippedCount..' / '..data.slotsUnlocked},{'Team income','$'..number(data.income)..' / sec'},{'Equipped ball',data.activeBall},{'Anime skin',data.activeSkin~='' and (function()for _,s in ipairs(data.skins)do if s.id==data.activeSkin then return s.name end end;return data.activeSkin end)()or 'Original avatar'}}
  for _,s in ipairs(stats)do local row=box(scroll,4,y,sw-8,54,C.panel);label(row,s[1],14,0,sw/2-20,54,13,C.muted);local v=label(row,s[2],sw/2,0,sw/2-22,54,15,C.text,true);v.TextXAlignment=Enum.TextXAlignment.Right;y=y+62 end
 elseif state.tab=='Codes'then
  local hero=box(scroll,4,0,sw-8,252,C.panel)
  Icons.Draw(hero,'code',52,C.gold,20,18);label(hero,'A boost for your team',20,84,sw-48,26,19,C.text,true)
  label(hero,'Enter a code to claim its reward once.',20,116,sw-48,24,12,C.muted)
  local input=field(hero,'ENTER CODE',state.code,20,155,sw-48,38)
  local function redeem()actions.code(input.Text)end
  input.FocusLost:Connect(function(enter)if enter then redeem()end end)
  button(hero,state.busy and 'Checking...' or 'Redeem code',20,204,sw-48,36,redeem,not state.busy)
  y=266;note('Codes are not case sensitive.')
 elseif state.tab=='Achievements'then
  note(data.readyAchievements..' rewards ready to claim')
  for _,e in ipairs(data.achievements)do
   local row=box(scroll,4,y,sw-8,150,C.panel)
   label(row,e.name,14,10,sw-40,24,16,C.text,true);label(row,e.description,14,38,sw-40,22,12,C.muted)
   local bar=box(row,14,70,sw-40,6,C.line,3);box(bar,0,0,math.max(1,(sw-40)*math.min(1,e.value/e.goal)),6,C.green,3)
   label(row,number(e.value)..' / '..number(e.goal)..'   •   $'..number(e.reward),14,91,sw-155,36,12,C.muted)
   action(e.claimed and 'Claimed' or e.value>=e.goal and 'Claim' or 'In progress',e.id,'ClaimAchievement',not e.claimed and e.value>=e.goal,sw-136,96,108,row);y=y+162
  end
 else
  local list=state.tab=='Shop' and data.balls or state.tab=='Inventory' and data.items or state.tab=='Index' and data.index or data.skins
  if state.tab=='Shop'then note('Ball styles & trails • purchased with earned cash')
  elseif state.tab=='Inventory'then note(data.equippedCount..' / '..data.slotsUnlocked..' on court   •   '..#list..' Ballers owned')
  elseif state.tab=='Index'then note(data.discovered..' / '..data.totalCatalog..' discovered')
  else note('Owned anime Ballers can dress your R15 avatar.')end
  local columns=math.max(1,math.floor(sw/240));local gap=12;local cw=math.floor((sw-8-(columns-1)*gap)/columns);local n=0
  for _,e in ipairs(list)do if matches(e)then
   local x=4+(n%columns)*(cw+gap);local rowY=y+math.floor(n/columns)*202
   local card=box(scroll,x,rowY,cw,190,C.panel)
   box(card,0,0,cw,3,rarity(e.rarity),2)
   label(card,e.rarity or 'Baller',14,12,cw-28,16,10,rarity(e.rarity),true)
   local discovered=state.tab~='Index' or e.discovered
   label(card,discovered and e.name or 'Undiscovered',14,34,cw-28,25,18,C.text,true)
   if state.tab=='Shop'then
    Icons.Draw(card,'ball',40,e.color or C.gold,14,70)
    label(card,e.equipped and 'IN USE' or e.owned and 'OWNED' or '$'..number(e.price),68,74,cw-82,30,15,e.owned and C.green or C.text,true)
    action(e.equipped and 'Equipped' or e.owned and 'Equip ball' or 'Buy & equip',e.id,e.owned and 'EquipBall' or 'BuyBall',not e.equipped,14,137,cw-28,card)
   elseif state.tab=='Index'then
    label(card,e.discovered and ('Owned copies  '..e.count)or 'Recruit this Baller to discover it.',14,73,cw-28,40,12,C.muted)
    button(card,e.discovered and 'Inspect Baller' or 'Not discovered',14,137,cw-28,36,function()actions.select(e)end,e.discovered,true)
   elseif state.tab=='Inventory'then
    label(card,'$'..number(e.income)..' / sec',14,73,cw-28,22,14,C.green,true)
    label(card,e.slot and 'On court • slot '..e.slot or 'Ready for your lineup',14,100,cw-28,19,11,C.muted)
    local half=(cw-34)/2
    button(card,'Inspect',14,137,half,36,function()actions.select(e)end,true,true)
    action(e.slot and 'Bench' or 'To court',e.uid,e.slot and 'UnequipBaller' or 'EquipBaller',e.slot or data.equippedCount<data.slotsUnlocked,20+half,137,half,card)
   else
    label(card,e.equipped and 'YOU ARE WEARING THIS' or e.owned and 'OWNED' or 'Recruit to unlock',14,75,cw-28,22,11,e.owned and C.green or C.muted,true)
    label(card,e.available and 'Player appearance • R15' or 'Model not loaded yet',14,103,cw-28,18,11,C.muted)
    button(card,'Preview & '..(e.equipped and 'remove' or 'wear'),14,137,cw-28,36,function()actions.select(e)end,e.available,true)
   end
   n=n+1
  end end
  if n==0 then note((state.search or '')~='' and 'No matching Ballers. Try another search.' or 'Your collection starts with your first recruit.')end
  y=y+math.ceil(n/columns)*202
 end
 scroll.CanvasSize=UDim2.fromOffset(0,y+8)
 if state.selected then
  local e=state.selected
  local shade=make('TextButton',panel,{Name='PreviewDismiss',Text='',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(0,0,0),BackgroundTransparency=.2,BorderSizePixel=0});shade.Activated:Connect(function()actions.select(nil)end)
  local dw=math.min(pw-24,430);local dh=math.min(ph-24,554);local detail=box(panel,(pw-dw)/2,(ph-dh)/2,dw,dh,C.panel)
  label(detail,e.name,18,14,dw-72,28,21,C.text,true);label(detail,e.rarity,18,43,dw-36,20,12,rarity(e.rarity),true)
  button(detail,'X',dw-45,16,28,28,function()actions.select(nil)end,true,true)
  local vp=make('ViewportFrame',detail,{Name='CharacterPreview',Position=UDim2.fromOffset(12,72),Size=UDim2.fromOffset(dw-24,dh-172),BackgroundColor3=C.bg,BorderSizePixel=0,Ambient=Color3.fromRGB(190,195,210),LightColor=Color3.fromRGB(255,237,216),LightDirection=Vector3.new(-1,-1,-1)})
  info.preview={viewport=vp,id=e.id}
  label(detail,'Drag to rotate • scroll to zoom',18,dh-92,dw-36,18,11,C.muted)
  if state.tab=='Skins'then
   action(e.equipped and 'Return to original avatar' or e.owned and 'Wear this skin' or 'Recruit this Baller first',e.id,e.equipped and 'UnequipSkin' or 'EquipSkin',e.owned and e.available,18,dh-58,dw-36,detail)
  else button(detail,'Back to collection',18,dh-58,dw-36,36,function()actions.select(nil)end,true,true)end
 end
 return info
end
return View
