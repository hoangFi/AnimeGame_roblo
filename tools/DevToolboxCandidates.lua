-- Tim toc / mu cho NPC anime tren Creator Store (mau MIEN PHI), chen vao PLACE NHAP (Baseplate) de chon bang mat.
-- Chay bang Window > Script > Run Script trong place nhap (KHONG chay trong place game).
-- Moi nhan vat 1 hang (2 dong x 6 o), nhan "<so hang>.<so o>" tren dau. Script ben trong mau bi XOA ngay (noi dung khong tin cay),
-- so script dem duoc in ra de uu tien mau 0 script. Output: CAND|key|o|id|ten|nguoi dang|scripts|parts
-- Xem tung hang: command bar  workspace.CurrentCamera.CFrame = workspace.Cands.<Key>:GetAttribute("Cam")
local SET = workspace:GetAttribute("CandSet") or "DemonSlayer"
local PER_TERM = 6
local MAX_PER_CHAR = 12

local SETS = {
	DemonSlayer = {
		{ "Inoske", { "inosuke mask", "inosuke" } },
		{ "Zenitzu", { "zenitsu hair", "zenitsu" } },
		{ "Nezko", { "nezuko hair", "nezuko" } },
		{ "Tanjro", { "tanjiro hair", "tanjiro" } },
		{ "Ruy", { "rui hair", "rui demon slayer" } },
		{ "Giyuo", { "giyu hair", "giyu" } },
	},
	JJK = {
		{ "Nobra", { "nobara hair", "nobara" } },
		{ "Megumo", { "megumi hair", "megumi fushiguro" } },
		{ "Yuje", { "yuji hair", "itadori" } },
		{ "Todu", { "todo hair", "aoi todo" } },
		{ "Sukuno", { "sukuna hair", "sukuna" } },
		{ "Gojou", { "gojo hair", "gojo blindfold" } },
	},
	Bleach = {
		{ "Rukya", { "rukia hair", "rukia" } },
		{ "Renjo", { "renji hair", "renji" } },
		{ "Ichigu", { "ichigo hair", "ichigo" } },
		{ "Byakuo", { "byakuya hair", "byakuya" } },
		{ "Kenpachy", { "kenpachi hair", "kenpachi" } },
		{ "Aizo", { "aizen hair", "aizen" } },
	},
	MHA = {
		{ "Urarako", { "uraraka hair", "uraraka" } },
		{ "Kirishma", { "kirishima hair", "kirishima" } },
		{ "Dekko", { "deku hair", "izuku midoriya" } },
		{ "Todoroku", { "todoroki hair", "todoroki" } },
		{ "Bakugon", { "bakugo hair", "bakugou" } },
		{ "AllMighty", { "all might hair", "all might" } },
	},
	OPM = {
		{ "MumenBiker", { "mumen rider helmet", "mumen rider" } },
		{ "Jenos", { "genos hair", "genos" } },
		{ "Sonik", { "speed o sound sonic", "sonic one punch man hair" } },
		{ "Tatsumako", { "tatsumaki hair", "tatsumaki" } },
		{ "Boroz", { "boros", "boros head" } },
	},
	Kuroko = {
		{ "Hyugo", { "hyuga junpei", "hyuga kuroko" } },
		{ "Kiseo", { "kise hair", "kise ryota" } },
		{ "Kagama", { "kagami hair", "kagami taiga" } },
		{ "Kuroka", { "kuroko hair", "kuroko tetsuya" } },
		{ "Midorimo", { "midorima hair", "midorima" } },
		{ "Aomino", { "aomine hair", "aomine" } },
	},
	SoloLeveling = {
		{ "Jinwu", { "sung jinwoo hair", "sung jinwoo" } },
		{ "Jinho", { "yoo jinho", "jinho hair" } },
		{ "Haein", { "cha hae in", "hae in hair" } },
		{ "Igrys", { "igris helmet", "igris" } },
		{ "SmilingStatue", { "smiling statue", "statue of god solo leveling" } },
	},
}

local IS = game:GetService("InsertService")
local old = workspace:FindFirstChild("Cands")
if old then
	old:Destroy()
end
local root = Instance.new("Folder")
root.Name = "Cands"
root.Parent = workspace

local function ascii(s)
	return (tostring(s):gsub("[^\32-\126]", "?"))
end

local function label(parent, text, pos)
	local p = Instance.new("Part")
	p.Name = "Label"
	p.Anchored = true
	p.CanCollide = false
	p.Transparency = 1
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Position = pos
	p.Parent = parent
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(90, 28)
	bb.AlwaysOnTop = true
	bb.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.new(0, 0, 0)
	t.BackgroundTransparency = 0.3
	t.TextColor3 = Color3.new(1, 1, 0.4)
	t.TextScaled = true
	t.Font = Enum.Font.GothamBold
	t.Text = text
	t.Parent = bb
end

local function search(term)
	local ok, r = pcall(function()
		return IS:GetFreeModels(term, 0)
	end)
	if not ok or not r[1] then
		warn("[CAND] search failed " .. term)
		return {}
	end
	return r[1].Results
end

for row, entry in ipairs(SETS[SET]) do
	local key, terms = entry[1], entry[2]
	local folder = Instance.new("Folder")
	folder.Name = key
	folder.Parent = root
	local z = (row - 1) * 60
	local seen, n = {}, 0
	for _, term in ipairs(terms) do
		local taken = 0
		for _, a in ipairs(search(term)) do
			if n >= MAX_PER_CHAR or taken >= PER_TERM then
				break
			end
			if not seen[a.AssetId] then
				seen[a.AssetId] = true
				local ok, objs = pcall(function()
					return game:GetObjects("rbxassetid://" .. a.AssetId)
				end)
				if ok and objs and objs[1] then
					local m = Instance.new("Model")
					m.Name = tostring(a.AssetId)
					local scripts, parts = 0, 0
					for _, o in ipairs(objs) do
						for _, d in ipairs(o:GetDescendants()) do
							if d:IsA("LuaSourceContainer") then
								scripts += 1
								d:Destroy()
							end
						end
						if o:IsA("LuaSourceContainer") then
							scripts += 1
							o:Destroy()
						else
							o.Parent = m
						end
					end
					for _, d in ipairs(m:GetDescendants()) do
						if d:IsA("BasePart") then
							parts += 1
							d.Anchored = true
						end
					end
					if parts == 0 or parts > 250 then
						m:Destroy()
					else
						n += 1
						taken += 1
						m:SetAttribute("Scripts", scripts)
						m:SetAttribute("Creator", ascii(a.CreatorName))
						m:SetAttribute("AssetName", ascii(a.Name))
						m.Parent = folder
						local _, size = m:GetBoundingBox()
						local big = math.max(size.X, size.Y, size.Z)
						if big > 0 then
							pcall(function()
								m:ScaleTo(m:GetScale() * 7 / big)
							end)
						end
						local col = (n - 1) % 6
						local line = math.floor((n - 1) / 6)
						local at = Vector3.new(col * 10, 20 - line * 11, z)
						local cf = m:GetBoundingBox()
						m:PivotTo(m:GetPivot() + (at - cf.Position))
						label(folder, ("%d.%d s%d"):format(row, n, scripts), at + Vector3.new(0, 4.6, 0))
						print(("CAND|%s|%d.%d|%d|%s|%s|s%d|p%d"):format(key, row, n, a.AssetId, ascii(a.Name), ascii(a.CreatorName), scripts, parts))
					end
				end
			end
		end
	end
	folder:SetAttribute("Cam", CFrame.lookAt(Vector3.new(25, 15, z - 44), Vector3.new(25, 15, z)))
end
workspace.CurrentCamera.CFrame = root:GetChildren()[1]:GetAttribute("Cam")
print("[CAND] done " .. SET)
