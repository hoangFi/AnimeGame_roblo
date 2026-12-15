-- Dung khi dang Play (tab Client): dung hang nhan vat tu Catalog o Social Hub (chi phia client) va dat camera.
-- Chay lai de doi sang trang tiep theo; het trang thi xoa hang va tra camera.
-- Moi trang 12 nhan vat; chi dung nhan vat dau nguoi (dau dong vat / do vat lam o giai doan 5).
local RS = game:GetService("ReplicatedStorage")
local BallerRig = require(RS.Shared.BallerRig)
local BallerLook = require(RS.Shared.BallerLook)
local Catalog = require(RS.Shared.Config.Catalog)
local Rarities = require(RS.Shared.Config.Rarities)
local cam = workspace.CurrentCamera

local PER_PAGE = 6
local humans = {}
for _, r in ipairs(Catalog.List) do
	if r.head == "Human" then
		humans[#humans + 1] = r
	end
end
-- sap theo rarity cao -> thap de trang dau la hang hiem
local rank = {}
for i, name in ipairs(Rarities.Order) do
	rank[name] = i
end
table.sort(humans, function(a, b)
	if rank[a.rarity] ~= rank[b.rarity] then
		return rank[a.rarity] > rank[b.rarity]
	end
	return a.id < b.id
end)
local pages = math.ceil(#humans / PER_PAGE)

local old = workspace:FindFirstChild("DevLineup")
local page = (old and old:GetAttribute("PerPage") == PER_PAGE and old:GetAttribute("Page") or 0) + 1
if old then
	old:Destroy()
end
if page > pages then
	cam.CameraType = Enum.CameraType.Custom
	print("[DevLineup] removed")
	return
end

local folder = Instance.new("Folder")
folder.Name = "DevLineup"
folder:SetAttribute("Page", page)
folder:SetAttribute("PerPage", PER_PAGE)
folder.Parent = workspace
local spacing, cx, z = 6.2, 0, 0 -- dung tren san Shootout (nen xanh) cho giong trong game
local first = (page - 1) * PER_PAGE + 1
local last = math.min(page * PER_PAGE, #humans)
local n = last - first + 1
for i = first, last do
	local r = humans[i]
	local m = BallerRig.Build(BallerLook.Spec(r), Rarities.Data[r.rarity].Color,
		{ odds = "1 in " .. BallerLook.Format(BallerLook.OddsOneIn(r, 12) or 0), income = "$" .. BallerLook.Format(BallerLook.IncomePerSecond(r)) .. "/s" })
	local k = i - first
	local pos = Vector3.new(cx + (k - (n - 1) / 2) * spacing, 0.4, z)
	m.Parent = folder
	BallerRig.Place(m, CFrame.lookAt(pos, pos + Vector3.new(0, 0, -1)))
	m.Head.NameTag.MaxDistance = 200
end
cam.CameraType = Enum.CameraType.Scriptable
cam.FieldOfView = 62
cam.CFrame = CFrame.lookAt(Vector3.new(cx, 6, z - 19), Vector3.new(cx, 3.2, z + 6))
print(("[DevLineup] page %d/%d (%d characters, humans total %d)"):format(page, pages, n, #humans))
