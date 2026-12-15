--[[
	BallerAssets — bảng asset 2D/3D tự làm cho Baller (pipeline D). Catalog `look` chỉ trỏ tới KEY ở đây.

	Mỗi asset:
	  id    = asset ID trên Roblox sau khi upload (Asset Manager / 3D Importer). Có id -> dùng ở mọi nơi.
	  local = đường dẫn xem trước trong Studio (file chép vào thư mục content của Studio:
	          <Roblox\Versions\...>\content\hustle\). Chỉ chạy trong Studio, KHÔNG chạy ở game thật.
	Nguồn file: assets/textures (tools/art/make_textures.py), assets/meshes (tools/art/make_meshes.py).
	Chưa có id và không ở Studio -> Resolve trả nil -> nhân vật dùng placeholder (P1).
]]

local RunService = game:GetService("RunService")

local A = {
	-- mặt (decal 512x512)
	face_rookie_default = { local_ = "rbxasset://hustle/face_rookie_default.png" },
	face_rookie_determined = { local_ = "rbxasset://hustle/face_rookie_determined.png" },
	face_rookie_hype = { local_ = "rbxasset://hustle/face_rookie_hype.png" },
	face_buck_default = { local_ = "rbxasset://hustle/face_buck_default.png" },
	face_buck_determined = { local_ = "rbxasset://hustle/face_buck_determined.png" },
	face_buck_hype = { local_ = "rbxasset://hustle/face_buck_hype.png" },
	-- quần áo classic 585x559
	template_test = { local_ = "rbxasset://hustle/template_test.png" }, -- chỉ để kiểm layout
	shirt_rookie = { local_ = "rbxasset://hustle/shirt_rookie.png" },
	pants_rookie = { local_ = "rbxasset://hustle/pants_rookie.png" },
	shirt_buck = { local_ = "rbxasset://hustle/shirt_buck.png" },
	pants_buck = { local_ = "rbxasset://hustle/pants_buck.png" },
	-- mesh phụ kiện (tâm mesh = tâm đầu, -Z = mặt trước; làm cho đầu bán kính 0.6)
	buck_mustache = { local_ = "rbxasset://hustle/buck_mustache.mesh" },
	buck_goggles = { local_ = "rbxasset://hustle/buck_goggles.mesh" },
	buck_lens = { local_ = "rbxasset://hustle/buck_lens.mesh" },
	buck_hairring = { local_ = "rbxasset://hustle/buck_hairring.mesh" },
}

-- Nhân vật dựng trong Blender (tools/art/build_cast.py): 15 mesh khúc thân + atlas thân + 3 texture đầu.
-- Upload xong thì điền vào CastIds[key][tên] (tên = tên khúc R15, "body", "head_default", "head_Determined", "head_Hype",
-- và với NPC có tóc riêng: "Hair" (mesh), "hair" (texture)).
local CAST_KEYS = { "rookie", "buck", "duck", "airking", "void", "solarius" }
-- NPC dựng tự động từ Catalog (tools/art/cast_generic.py): key "b<id>".
-- Đợt 1 = Street Ballers 002–018; đợt 2 = Basketball Stars + Everyday 019–050; đợt 3 = Anime + Legend (anime 065–076 đã bỏ 2026-12-04); đợt 4 = đầu thú 051–064 (2026-12-02).
local GEN_IDS = {
	"002", "003", "004", "005", "006", "007", "008", "009", "010", "011", "012", "013", "014", "015", "016", "017",
	"018", "019", "020", "021", "022", "023", "024", "025", "026", "027", "028", "029", "030", "031", "032", "033",
	"035", "036", "038", "039", "040", "041", "042", "043", "044", "045", "046", "047", "048", "049", "050", "051",
	"052", "053", "054", "055", "056", "057", "058", "060", "061", "062", "063", "064", "092", "095", "096", "097", "098",
}
local CastKeyById = {}
for _, id in ipairs(GEN_IDS) do
	table.insert(CAST_KEYS, "b" .. id)
	CastKeyById[id] = "b" .. id
end
local CAST_PARTS = {
	"Head", "UpperTorso", "LowerTorso", "LeftUpperArm", "LeftLowerArm", "LeftHand", "RightUpperArm", "RightLowerArm", "RightHand",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "RightUpperLeg", "RightLowerLeg", "RightFoot",
}
-- Dragon Ball (tools/art/anime_cast_export.py, từ bản R6 đã duyệt): key riêng theo tên nhân vật
local ANIME_CASTS = { ["101"] = "kurilo", ["102"] = "gohen", ["103"] = "pikolo", ["104"] = "theprince", ["105"] = "goko", ["106"] = "frezza" }
for id, k in pairs(ANIME_CASTS) do
	table.insert(CAST_KEYS, k)
	CastKeyById[id] = k
end
local HAIR_MESH_KEYS = { rookie = true } -- NPC có khúc Hair riêng (tools/art/build_cast.py: CAST[key].hair_mesh)
for _, k in ipairs({ "b095", "b096", "goko", "gohen", "pikolo", "theprince", "frezza" }) do
	HAIR_MESH_KEYS[k] = true
end
-- khúc dựng sẵn ngoài 15 khúc R15: tên -> khúc thân để hàn (tâm mesh = tâm khúc đó); texture = tên viết thường
local CAST_EXTRAS = { { name = "Hair", attach = "Head" }, { name = "Tail", attach = "LowerTorso" } }
local TAIL_KEYS = { frezza = true }
local CastIds = {}
for _, k in ipairs(CAST_KEYS) do
	CastIds[k] = CastIds[k] or {}
	local base = "rbxasset://hustle/ballers/" .. k .. "/"
	for _, part in ipairs(CAST_PARTS) do
		A["cast_" .. k .. "_" .. part] = { id = CastIds[k][part], local_ = base .. part .. ".mesh" }
	end
	A["cast_" .. k .. "_body"] = { id = CastIds[k].body, local_ = base .. "body_atlas.png" }
	-- món tóc dựng sẵn là khúc riêng (vd. Rookie: Roblox-Bacon-Hair chính thức, CC-BY) — chỉ NPC nào có thì mới khai báo
	if HAIR_MESH_KEYS[k] then
		A["cast_" .. k .. "_Hair"] = { id = CastIds[k].Hair, local_ = base .. "Hair.mesh" }
		A["cast_" .. k .. "_hair"] = { id = CastIds[k].hair, local_ = base .. "hair.png" }
	end
	for _, e in ipairs({ "default", "Determined", "Hype" }) do
		A["cast_" .. k .. "_head_" .. e] = { id = CastIds[k]["head_" .. e], local_ = base .. "head_" .. e .. ".png" }
	end
end

-- clip riêng của một số NPC (tên clip trong BallerAnims): idle = đứng chờ, shot = cú ném, celebrate = ăn mừng (chỉ khi Perfect)
-- stoic = không đổi biểu cảm khi ném / ăn mừng; ki = hào quang KiVFX riêng của bản dựng (khác fx của Catalog, không bị luật rarity chặn)
local CastLook = {
	b063 = { idle = "IdleGorilla" },
	goko = { idle = "IdleGoko", shot = "InstantTransmission", celebrate = "CelebrateGoko" },
	kurilo = { idle = "IdleKurilo", shot = "ShotKurilo", celebrate = "CelebrateKurilo" },
	gohen = { idle = "IdleGohen", shot = "ShotGohen", celebrate = "CelebrateGohen" },
	theprince = { idle = "IdlePrince", shot = "ShotPrince", celebrate = "CelebratePrince" },
	pikolo = { idle = "IdlePikolo", shot = "ShotPikolo", celebrate = "CelebratePikolo", stoic = true, ki = "Namek" },
	frezza = { idle = "IdleFrezza", shot = "Telekinesis", celebrate = "CelebrateFrezza" },
}

local BallerAssets = { List = A, CastParts = CAST_PARTS, CastExtras = CAST_EXTRAS, CastKeyById = CastKeyById, CastLook = CastLook }

function BallerAssets.Resolve(key)
	local a = key and A[key]
	if not a then
		return nil
	end
	if a.id then
		return "rbxassetid://" .. tostring(a.id)
	end
	if a.local_ and RunService:IsStudio() then
		return a.local_
	end
	return nil
end

return BallerAssets
