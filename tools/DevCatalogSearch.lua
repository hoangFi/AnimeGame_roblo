-- Tra item mien phi do Roblox tao (tim placeholder toc / mat cho NPC). Chay bang Run Script (Edit) hoac trong Play.
-- In ra Output: id | ten | gia. Chi in ASCII.
local AES = game:GetService("AvatarEditorService")

local function ascii(s)
	return (tostring(s):gsub("[^\32-\126]", "?"))
end

local function search(label, assetTypes, keyword)
	local p = CatalogSearchParams.new()
	p.AssetTypes = assetTypes
	p.SearchKeyword = keyword or ""
	p.CreatorName = "Roblox"
	p.IncludeOffSale = false
	p.MinPrice = 0
	p.MaxPrice = 0
	p.Limit = 30
	local ok, pages = pcall(function()
		return AES:SearchCatalog(p)
	end)
	if not ok then
		warn("[Catalog] " .. label .. " failed: " .. ascii(pages))
		return
	end
	local items = pages:GetCurrentPage()
	local out = {}
	for _, it in ipairs(items) do
		out[#out + 1] = ("%s:%s"):format(tostring(it.Id), ascii(it.Name))
	end
	print("[Catalog] " .. label .. " (" .. #items .. "): " .. table.concat(out, " ; "))
end

search("HAIR", { Enum.AvatarAssetType.HairAccessory }, "hair")
search("FACE", { Enum.AvatarAssetType.Face }, "")
