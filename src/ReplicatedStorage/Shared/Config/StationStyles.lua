-- Visual skins only: these do not change unlock prices, luck or recruitment tiers.
local rgb = Color3.fromRGB
local M = Enum.Material
local rows = {
	{ "Street Starter", "Street", "45474C", "F07A1E", "F3E6C8", "4A4E57", M.Asphalt }, -- san 01 da duyet
	{ "Backyard Timber", "Timber", "A4532E", "F08A2A", "F6E7C8", "4B4642", M.WoodPlanks }, -- san 02
	{ "Urban Concrete", "Concrete", "6F7279", "F19035", "EEE8D8", "6E737B", M.Concrete }, -- san 03
	{ "Park Green", "Park", "1F7A6E", "2F6E3A", "F3E8C8", "2E7D3A", M.SmoothPlastic }, -- san 04
	{ "Varsity Classic", "Varsity", "33333B", "B3242F", "F3E3BF", "8E1E25", M.SmoothPlastic }, -- san 05
	{ "Pro Blue", "Pro", "2155C9", "F59A23", "F7F7F2", "1C3F9E", M.SmoothPlastic }, -- san 06
	{ "Hardwood Elite", "Hardwood", "D9982E", "EAB431", "F8F4EA", "22252B", M.WoodPlanks }, -- san 07
	{ "Industrial Steel", "Steel", "2C2E33", "F6B41C", "F4F4F2", "7A7F87", M.Asphalt },
	{ "Royal Gold", "Royal", "2B2D6E", "F2B526", "F6E9C8", "23235C", M.SmoothPlastic },
	{ "Retro Arcade", "Arcade", "8B34C4", "35DCE6", "F7F4FA", "5A1F8C", M.SmoothPlastic },
	{ "Cyber Neon", "Cyber", "2B2D33", "33E8EF", "EA44D0", "3A3D45", M.SmoothPlastic },
	{ "Ice Crystal", "Ice", "3A85D2", "7FE3FF", "F2F8FC", "5FB3E8", M.Ice },
	{ "Lava Forge", "Lava", "3A3537", "FF8C14", "F2EEE8", "2F2B2E", M.Slate },
	{ "Toxic Reactor", "Toxic", "2A3340", "B6F23A", "DDECC9", "3A4250", M.SmoothPlastic },
	{ "Storm Thunder", "Storm", "2B35A8", "7FE3FF", "F4F6FA", "2457D6", M.SmoothPlastic },
	{ "Sakura Court", "Sakura", "F2D4B4", "D9718A", "FBEBD3", "A9564C", M.SmoothPlastic },
	{ "Desert Temple", "Desert", "D6A673", "2FA89B", "F7E4BD", "B98A57", M.Sandstone },
	{ "Jungle Ruins", "Jungle", "245A30", "3FD98A", "F1E2B6", "9A927F", M.SmoothPlastic },
	{ "Galaxy Orbit", "Galaxy", "2F1B78", "45E6E6", "E9DAFF", "2E2547", M.SmoothPlastic },
	{ "Divine Champion", "Divine", "E8CFB5", "EDB43A", "F7F0E4", "D9C9A8", M.Marble },
	-- san anime (docs/reference/anime_stations/themes.md); tam them id 21+ de thu, sau se thay 20 san bong ro
	{ "Namek Plains", "Namek", "2E9E8A", "E6AE6E", "F6E7C8", "9C6239", M.Grass }, -- 21 = Dragon Ball
	{ "Leaf Forest", "LeafForest", "6CC13F", "D9914A", "F6E7C8", "7A4320", M.Grass }, -- 22 = Naruto
	{ "Pirate Deck", "PirateDeck", "B9703E", "D58E4C", "F6E7C8", "7C411E", M.WoodPlanks }, -- 23 = One Piece
	{ "Wisteria Night", "WisteriaNight", "2F3D36", "A064DC", "F6E7C8", "5A2B2A", M.Grass }, -- 24 = Demon Slayer
}
local Styles = { List = {}, ById = {}, Default = 1 }
for id, r in ipairs(rows) do
	local style = { Id=id, Name=r[1], Theme=r[2], Floor=Color3.fromHex(r[3]), Accent=Color3.fromHex(r[4]),
		Paint=Color3.fromHex(r[5]), Support=Color3.fromHex(r[6]), Material=r[7] }
	Styles.List[id], Styles.ById[id] = style, style
end
return Styles
