local RS=game:GetService('ReplicatedStorage');local Players=game:GetService('Players')
local Shared=RS:WaitForChild('Shared');local Config=Shared:WaitForChild('Config')
local Catalog=require(Config.Catalog);local Balls=require(Config.Basketballs).List;local Menu=require(Config.MenuConfig)
local SlotCfg=require(Config.Slots);local Rules=require(Shared.MenuRules);local Look=require(Shared.BallerLook);local Rig=require(Shared.BallerR15)
local Data=require(script.Parent.PlayerData);local Plots=require(script.Parent.PlotService);local Skin=require(script.Parent.AvatarSkinService)
local Service={};local initialized=false;local requests={};local changed
local function getBall(id)for _,b in ipairs(Balls)do if b.Id==id then return b end end end
local function applyBall(player,d)
 local plot=Plots.GetPlot(player);if plot then plot:SetAttribute('Ball',Rules.Ensure(d).activeBall)end
end
function Service.Snapshot(player)
 local d=Data.GetData(player);if not d or not d.loaded then return nil end
 local m=Rules.Ensure(d);local progress=Rules.Progress(d);local items={};local counts={};local slots={};local equipped=0;local income=0
 for slot,uid in pairs(d.equipped or {})do slots[uid]=tonumber(slot);equipped=equipped+1 end
 for _,e in ipairs(d.inventory or {})do
  local r=Catalog.ById[e.id]
  if r then
   counts[e.id]=(counts[e.id] or 0)+1
   local value=Look.IncomePerSecond(r);if slots[e.uid]then income=income+value end
   items[#items+1]={uid=e.uid,id=e.id,name=r.name,rarity=r.rarity,group=r.group,slot=slots[e.uid],income=value}
  end
 end
 local balls={}
 for _,b in ipairs(Balls)do balls[#balls+1]={id=b.Id,name=b.Name,rarity=b.Tier,price=b.Price,owned=m.balls[b.Id]==true,equipped=m.activeBall==b.Id,color=b.Base,description=b.Vibe}end
 local achievements={};local ready=0
 for _,a in ipairs(Menu.Achievements)do
  local value=progress[a.stat] or 0;local claimed=m.claimed[a.id]==true
  if value>=a.goal and not claimed then ready=ready+1 end
  achievements[#achievements+1]={id=a.id,name=a.name,description=a.description,stat=a.stat,value=value,goal=a.goal,reward=a.reward,claimed=claimed}
 end
 local index={}
 for _,r in ipairs(Catalog.List)do index[#index+1]={id=r.id,name=r.name,rarity=r.rarity,group=r.group,discovered=m.discovered[r.id]==true,count=counts[r.id] or 0}end
 local skins={}
 for _,id in ipairs(Menu.SkinIds)do local r=Catalog.ById[id];if r then
  skins[#skins+1]={id=id,name=r.name,rarity=r.rarity,owned=Rules.Owns(d,id),available=Rig.Has(id),equipped=m.activeSkin==id}
 end end
 local nextIndex=(d.slotsUnlocked or 1)+1;local req=SlotCfg.Requirements[nextIndex]
 local nextSlot=req and {index=nextIndex,shots=req.Shots,cash=req.Cash} or nil -- nút UNLOCK SLOT trong bảng Ballers
 return {nextSlot=nextSlot,items=items,index=index,balls=balls,skins=skins,achievements=achievements,readyAchievements=ready,
  cash=d.cash,makes=d.makes,shots=d.npcShots,slotsUnlocked=d.slotsUnlocked,equippedCount=equipped,income=income,
  discovered=progress.discovered,totalCatalog=#Catalog.List,activeSkin=m.activeSkin,activeBall=m.activeBall,
  profile={name=player.DisplayName,username=player.Name,userId=player.UserId,hoopTier=d.hoopTier}}
end
function Service.Action(player,action,id)
 local d=Data.GetData(player);if not d or not d.loaded then return {ok=false,reason='loading'}end
 if type(action)~='string' or (id~=nil and type(id)~='string')then return {ok=false,reason='invalid_request'}end
 local delta,reason
 if action=='BuyBall'then delta,reason=Rules.PurchaseBall(d,getBall(id))
 elseif action=='EquipBall'then
  if not getBall(id)then return {ok=false,reason='invalid_item'}end
  delta,reason=Rules.EquipBall(d,id)
 elseif action=='ClaimAchievement'then delta,reason=Rules.Claim(d,id)
 elseif action=='RedeemCode'then delta,reason=Rules.Redeem(d,id)
 elseif action=='EquipSkin'then
  local permitted=false;for _,value in ipairs(Menu.SkinIds)do if value==id then permitted=true end end
  if not permitted or not Catalog.ById[id]then return {ok=false,reason='invalid_item'}end
  if not Rules.Owns(d,id)then return {ok=false,reason='not_owned'}end
  local ok,why=Skin.Apply(player,Catalog.ById[id]);if not ok then return {ok=false,reason=why}end
  Rules.Ensure(d).activeSkin=id;delta=0
 elseif action=='UnequipSkin'then Skin.Clear(player);Rules.Ensure(d).activeSkin='';delta=0
 else return {ok=false,reason='invalid_request'}end
 if delta==nil then return {ok=false,reason=reason}end
 if delta~=0 then Data.Add(player,'Cash',delta)end
 if action=='BuyBall' or action=='EquipBall'then applyBall(player,d)end
 if changed then changed:FireClient(player)end
 return {ok=true,reward=math.max(0,delta)}
end
function Service.Init()
 if initialized then return end;initialized=true
 local remotes=RS:FindFirstChild('Remotes')or Instance.new('Folder');remotes.Name='Remotes';remotes.Parent=RS
 local function remote(name,kind)local o=remotes:FindFirstChild(name)or Instance.new(kind);o.Name=name;o.Parent=remotes;return o end
 changed=remote('MenuChanged','RemoteEvent')
 remote('GetMenuData','RemoteFunction').OnServerInvoke=function(player)
  local now=os.clock();local r=requests[player]or{};requests[player]=r
  if now-(r.snapshot or -1)<.15 then return nil end;r.snapshot=now;return Service.Snapshot(player)
 end
 remote('MenuAction','RemoteFunction').OnServerInvoke=function(player,action,id)
  local now=os.clock();local r=requests[player]or{};requests[player]=r
  if r.busy or now-(r.action or -1)<.2 then return {ok=false,reason='too_fast'}end
  r.action=now;r.busy=true
  local ok,reply=pcall(Service.Action,player,action,id);r.busy=false
  if not ok then warn('[MenuService] action failed',action,reply);return {ok=false,reason='server_error'}end
  return reply
 end
 Plots.OnClaimed(function(player,plot)local d=Data.GetData(player);if d then applyBall(player,d)end end)
 local function setup(player)
  local function restore()
   local character=player.Character
   task.defer(function()
    local d=Data.WaitForData(player);if not d then return end;applyBall(player,d)
    local id=Rules.Ensure(d).activeSkin
    if id~='' and Rules.Owns(d,id) and Catalog.ById[id]then
     for _=1,30 do
      if player.Character~=character or Rules.Ensure(d).activeSkin~=id then return end
      if Rig.Has(id)then Skin.Apply(player,Catalog.ById[id]);return end
      task.wait(.5)
     end
    end
   end)
  end
  player.CharacterAppearanceLoaded:Connect(restore)
  if player.Character then restore()end
 end
 Players.PlayerAdded:Connect(setup);Players.PlayerRemoving:Connect(function(p)Skin.Clear(p);requests[p]=nil end)
 for _,p in ipairs(Players:GetPlayers())do setup(p)end
end
return Service
