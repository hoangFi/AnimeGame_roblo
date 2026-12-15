-- Live server-local boards. No fabricated/global standings or new data store.
local Players=game:GetService("Players")
local Workspace=game:GetService("Workspace")
local HubService={}
local running=false
local function formatNumber(value)
 if value>=1e9 then return string.format("%.1fB",value/1e9)end
 if value>=1e6 then return string.format("%.1fM",value/1e6)end
 if value>=1e3 then return string.format("%.1fK",value/1e3)end
 return tostring(math.floor(value))
end
function HubService.Update()
 local hub=Workspace:FindFirstChild("SocialHub");if not hub then return end
 for _,name in ipairs({"CashLeaderboard","MakesLeaderboard"})do
  local board=hub:FindFirstChild(name)
  if board then
   local entries={};local stat=board:GetAttribute("Stat")
   for _,player in ipairs(Players:GetPlayers())do
    local ls=player:FindFirstChild("leaderstats");local value=ls and ls:FindFirstChild(stat)
    if value then entries[#entries+1]={id=player.UserId,name=player.DisplayName,value=value.Value}end
   end
   table.sort(entries,function(a,b)if a.value==b.value then return a.id<b.id end;return a.value>b.value end)
   local rows=board:FindFirstChild("Rows")
   for i=1,5 do
    local panel=rows and rows:FindFirstChild("Row_"..i);local gui=panel and panel:FindFirstChildOfClass("SurfaceGui")
    local text=gui and gui:FindFirstChild("Text")
    if text then
     local e=entries[i]
     text.Text=e and string.format("%02d  %s   %s",i,e.name,formatNumber(e.value)) or string.format("%02d   --",i)
    end
   end
  end
 end
end
function HubService.Init()
 if running then return end;running=true
 HubService.Update()
 task.spawn(function()while running do task.wait(5);HubService.Update()end end)
end
return HubService
