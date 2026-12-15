-- Test tuyen quan (chay o che do Edit: Window > Script > Run Script). Can cai InstallScripts truoc.
-- Kiem tra: Validate, tong ti le = 100, luck khong mo rarity co trong so 0, phan bo roll khop bang.
local RS = game:GetService("ReplicatedStorage")
local Recruitment = require(RS.Shared.Recruitment)
local Hoops = require(RS.Shared.Config.Hoops)
local Rarities = require(RS.Shared.Config.Rarities)
local Catalog = require(RS.Shared.Config.Catalog)

local pass, fail = 0, 0
local function check(cond, msg)
	if cond then
		pass = pass + 1
	else
		fail = fail + 1
		warn("[TEST FAIL] " .. msg)
	end
end

-- 1) Validate
local ok, errs = Recruitment.Validate()
check(ok, "Validate: " .. table.concat(errs, "; "))
check(#Catalog.List == 148, "catalog size " .. #Catalog.List)

-- 2) Moi tang, moi muc luck: tong = 100, rarity trong so 0 van = 0
for _, hoop in ipairs(Hoops.List) do
	for _, luck in ipairs({ 0.75, 1, 1.5, 2, 100 }) do
		local w = Recruitment.EffectiveWeights(hoop.tier, luck)
		local sum = 0
		for i, r in ipairs(Rarities.Order) do
			sum = sum + w[r]
			if hoop.weights[i] == 0 then
				check(w[r] == 0, ("tier %d luck %s: %s should be 0, got %f"):format(hoop.tier, luck, r, w[r]))
			end
		end
		check(math.abs(sum - 100) < 1e-6, ("tier %d luck %s sum %f"):format(hoop.tier, luck, sum))
	end
end

-- 3) Tang 1: luck nao cung chi ra Common
local rng = Random.new(12345)
for _ = 1, 5000 do
	local b = Recruitment.Roll(rng, 1, 100)
	if b.rarity ~= "Common" then
		check(false, "tier 1 rolled " .. b.rarity)
		break
	end
end
pass = pass + 1

-- 4) Phan bo thuc te so voi bang (luck 1), 200k roll moi tang
local N = 200000
for _, tier in ipairs({ 3, 6, 8, 12 }) do
	local counts = {}
	for _, r in ipairs(Rarities.Order) do
		counts[r] = 0
	end
	for _ = 1, N do
		local r = Recruitment.RollRarity(rng, tier, 1)
		counts[r] = counts[r] + 1
	end
	local line = {}
	for i, r in ipairs(Rarities.Order) do
		local expected = Hoops.ByTier[tier].weights[i]
		local observed = counts[r] / N * 100
		-- sai lech cho phep: 4 do lech chuan + 0.02
		local sd = math.sqrt(expected / 100 * (1 - expected / 100) / N) * 100
		check(math.abs(observed - expected) <= 4 * sd + 0.02,
			("tier %d %s expected %.3f observed %.3f"):format(tier, r, expected, observed))
		if expected > 0 then
			line[#line + 1] = ("%s %.2f/%.2f"):format(r:sub(1, 3), observed, expected)
		end
	end
	print(("[Recruit] tier %d (obs/exp %%): %s"):format(tier, table.concat(line, "  ")))
end

-- 5) Luck theo bac: Common giam, rarity cao tang; luck 1 = bang goc; ty le moi/goc tang dan theo bac
local w1 = Recruitment.EffectiveWeights(6, 1)
local w2 = Recruitment.EffectiveWeights(6, 2)
check(w2.Common < w1.Common and w2.Legendary > w1.Legendary, "luck 2 should shift odds upward")
for _, hoop in ipairs(Hoops.List) do
	local base = Recruitment.EffectiveWeights(hoop.tier, 1)
	for i, r in ipairs(Rarities.Order) do
		check(math.abs(base[r] - hoop.weights[i]) < 1e-9, ("tier %d luck 1 %s differs from table"):format(hoop.tier, r))
	end
	local hi = Recruitment.EffectiveWeights(hoop.tier, 2)
	local prev
	for i, r in ipairs(Rarities.Order) do
		if hoop.weights[i] > 0 then
			local ratio = hi[r] / hoop.weights[i]
			if prev then
				check(ratio > prev, ("tier %d: luck ratio not increasing at %s"):format(hoop.tier, r))
			end
			prev = ratio
		end
	end
end
if Hoops.LuckExponentPerRank == 0.5 then
	local divine = Recruitment.EffectiveWeights(12, 2).Divine
	check(math.floor(100 / divine + 0.5) == 2697, "tier 12 Perfect Divine should be ~2697 rolls, got " .. (100 / divine))
end
print(("[Recruit] tier 6 Common %.2f%% -> %.2f%% with Perfect luck 2, Legendary %.2f%% -> %.2f%%")
	:format(w1.Common, w2.Common, w1.Legendary, w2.Legendary))

print(("[Recruit] TESTS: %d passed, %d failed"):format(pass, fail))
