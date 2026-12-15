-- Pure progression rules shared by server snapshots/tests. No client authority.
local Config=require(script.Parent.Config.MenuConfig)
local Rules={}
local function map(t)return type(t)=='table' and t or {}end
function Rules.Ensure(d)
 d.menu=map(d.menu);local m=d.menu
 m.balls=map(m.balls);m.balls.Classic=true
 m.discovered=map(m.discovered);m.claimed=map(m.claimed);m.redeemed=map(m.redeemed)
 m.activeBall=type(m.activeBall)=='string' and m.activeBall or 'Classic'
 if not m.balls[m.activeBall]then m.activeBall='Classic'end
 m.activeSkin=type(m.activeSkin)=='string' and m.activeSkin or ''
 for _,e in ipairs(d.inventory or {})do if type(e.id)=='string'then m.discovered[e.id]=true end end
 return m
end
function Rules.Owns(d,id)
 for _,e in ipairs(d.inventory or {})do if e.id==id then return true end end
 return false
end
function Rules.Progress(d)
 local m=Rules.Ensure(d);local count=0
 for _,v in pairs(m.discovered)do if v==true then count=count+1 end end
 return {discovered=count,makes=d.makes or 0,slots=d.slotsUnlocked or 1,shots=d.npcShots or 0}
end
function Rules.PurchaseBall(d,ball)
 local m=Rules.Ensure(d)
 if not ball or type(ball.Price)~='number' or ball.Price<0 then return nil,'invalid_item'end
 if m.balls[ball.Id]then return nil,'already_owned'end
 if (d.cash or 0)<ball.Price then return nil,'not_enough_cash'end
 m.balls[ball.Id]=true;m.activeBall=ball.Id
 return -ball.Price
end
function Rules.EquipBall(d,id)
 local m=Rules.Ensure(d)
 if not m.balls[id]then return nil,'not_owned'end
 m.activeBall=id;return 0
end
function Rules.Claim(d,id)
 local m=Rules.Ensure(d);local definition
 for _,a in ipairs(Config.Achievements)do if a.id==id then definition=a;break end end
 if not definition then return nil,'invalid_item'end
 if m.claimed[id]then return nil,'already_claimed'end
 if Rules.Progress(d)[definition.stat]<definition.goal then return nil,'not_ready'end
 m.claimed[id]=true;return definition.reward
end
function Rules.Redeem(d,raw)
 if type(raw)~='string' or #raw>40 then return nil,'invalid_code'end
 local code=raw:match('^%s*(.-)%s*$'):upper();local definition=Config.Codes[code]
 if not definition then return nil,'invalid_code'end
 local m=Rules.Ensure(d)
 if m.redeemed[code]then return nil,'already_redeemed'end
 m.redeemed[code]=true;return definition.cash
end
return Rules
