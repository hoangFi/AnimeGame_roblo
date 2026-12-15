-- Kiem tra nhanh asset id (ten, loai, gia, nguoi tao) truoc khi dung lam placeholder. In ASCII.
local MPS = game:GetService("MarketplaceService")
local IDS = { 144075659, 7699174, 7074893, 7074786, 20418518, 209994875, 7074764, 8329679, 7075469, 26424652, 7317765, 10770436, 616380929 }
local function ascii(s)
	return (tostring(s):gsub("[^\32-\126]", "?"))
end
for _, id in ipairs(IDS) do
	local ok, info = pcall(function()
		return MPS:GetProductInfo(id, Enum.InfoType.Asset)
	end)
	if ok and info then
		print(("[AssetInfo] %d | %s | type %s | price %s | free %s | creator %s"):format(id, ascii(info.Name), tostring(info.AssetTypeId),
			tostring(info.PriceInRobux), tostring(info.IsPublicDomain), ascii(info.Creator and info.Creator.Name)))
	else
		print("[AssetInfo] " .. id .. " failed " .. ascii(info))
	end
end
