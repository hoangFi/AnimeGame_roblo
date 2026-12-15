-- Dung khi dang Play (tab Client), sau khi da co vai Baller (DevShoot) va mo them slot (DevUnlockSlot).
-- Goi dung cac remote ma giao dien dung, kiem tra ca truong hop server phai tu choi.
local RS = game:GetService("ReplicatedStorage")
local remotes = RS.Remotes
local getInv, equip, unequip = remotes.GetInventory, remotes.EquipBaller, remotes.UnequipBaller

local pass, fail = 0, 0
local function check(cond, msg)
	if cond then
		pass = pass + 1
	else
		fail = fail + 1
		warn("[INV FAIL] " .. msg)
	end
end
local function onCourt()
	local n = 0
	for _, p in ipairs(workspace.PlayerPlots:GetChildren()) do
		if p:GetAttribute("OwnerUserId") == game.Players.LocalPlayer.UserId and p:FindFirstChild("NPCs") then
			n = #p.NPCs:GetChildren()
		end
	end
	return n
end

local inv = getInv:InvokeServer()
print(("[Inv] start: %d ballers, slots %d, on court %d (models %d)"):format(#inv.items, inv.slotsUnlocked, inv.equippedCount, onCourt()))
check(inv.equippedCount == onCourt(), "equipped count should match NPC models")

-- 1) uid gia -> tu choi
local r = equip:InvokeServer("fake-uid")
check(r and not r.ok and r.reason == "not_owned", "fake uid should be not_owned, got " .. tostring(r and r.reason))
-- 2) equip lai Baller dang tren san -> tu choi
local onCourtItem, benchItem
for _, it in ipairs(inv.items) do
	if it.slot and not onCourtItem then
		onCourtItem = it
	elseif not it.slot and not benchItem then
		benchItem = it
	end
end
if onCourtItem then
	r = equip:InvokeServer(onCourtItem.uid)
	check(r and not r.ok and r.reason == "already_equipped", "re-equip should be refused")
end
-- 3) slot chua mo -> tu choi
if benchItem then
	r = equip:InvokeServer(benchItem.uid, 10)
	check(r and not r.ok and r.reason == "bad_slot", "locked slot 10 should be bad_slot, got " .. tostring(r and r.reason))
end
-- 4) equip vao slot trong (neu con)
if benchItem then
	r = equip:InvokeServer(benchItem.uid)
	if inv.equippedCount < inv.slotsUnlocked then
		check(r and r.ok, "equip into empty slot should work, got " .. tostring(r and r.reason))
		print("[Inv] equipped " .. benchItem.name .. " -> slot " .. tostring(r and r.slot))
	else
		check(r and not r.ok and r.reason == "no_empty_slot", "full court should be no_empty_slot")
	end
end
task.wait(0.5)
inv = getInv:InvokeServer()
check(inv.equippedCount == onCourt(), "after equip: count " .. inv.equippedCount .. " vs models " .. onCourt())
-- 5) unequip roi equip lai Baller khoi dau
if onCourtItem then
	r = unequip:InvokeServer(onCourtItem.uid)
	check(r and r.ok, "unequip should work")
	task.wait(0.3)
	check(getInv:InvokeServer().equippedCount == onCourt(), "after unequip count matches models")
	r = equip:InvokeServer(onCourtItem.uid)
	check(r and r.ok, "re-equip after unequip should work, got " .. tostring(r and r.reason))
end
task.wait(0.5)
inv = getInv:InvokeServer()
print(("[Inv] end: %d ballers, slots %d, on court %d (models %d)"):format(#inv.items, inv.slotsUnlocked, inv.equippedCount, onCourt()))
print(("[Inv] TESTS: %d passed, %d failed"):format(pass, fail))
