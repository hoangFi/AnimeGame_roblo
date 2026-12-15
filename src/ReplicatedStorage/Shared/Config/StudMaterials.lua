--[[
	StudMaterials — thư viện vật liệu "ô vuông nhỏ" (stud) dùng chung cho môi trường (spec GPT,
	docs/reference/plot_redesign/stud_texture_gpt.md). Ảnh nguồn: assets/plotkit/mat_<Tên>.png
	(tools/art/make_stud_textures.py). ID = ảnh đã upload bằng Asset Manager (tài khoản phirbkid2, 2026-11-29).

	Dùng:
	  - MaterialVariant "Stud_<Tên>" trong MaterialService (tools/DevMaterialLibrary.lua tạo / cập nhật),
	    gán part.Material = Plastic, part.MaterialVariant = "Stud_<Tên>", part.Color = trắng (ảnh đã có màu).
	  - Hoặc Texture trên Part: Texture = "rbxassetid://<id>", StudsPerTileU/V = studsPerTile, Color3 = trắng.
]]

return {
	Grass = { id = 81571878276170, studsPerTile = 12 }, -- caro 2 tông 6 stud + ô nhỏ
	Dirt = { id = 119502630054463, studsPerTile = 12 },
	Court = { id = 107175624659170, studsPerTile = 8 },
	CourtKey = { id = 135888794495237, studsPerTile = 8 },
	Sidewalk = { id = 79812466111993, studsPerTile = 6 },
	WallBlue = { id = 101444592295459, studsPerTile = 6 },
	Roof = { id = 78761138718613, studsPerTile = 6 },
	Wood = { id = 128622919666244, studsPerTile = 4 },
	Foliage = { id = 93976639833528, studsPerTile = 6 },
}
