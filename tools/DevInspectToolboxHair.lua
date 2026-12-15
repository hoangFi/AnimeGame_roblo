-- Liet ke model vua chen tu Toolbox, xoa moi Script/LocalScript/ModuleScript ben trong (khong chay code la), in kich thuoc mesh
for _, m in ipairs(workspace:GetChildren()) do
	if m.Name ~= "Baseplate" and m.Name ~= "Camera" and m.Name ~= "Terrain" and not m:IsA("SpawnLocation") then
		local counts, removed = {}, 0
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("LuaSourceContainer") then
				removed += 1
				d:Destroy()
			else
				counts[d.ClassName] = (counts[d.ClassName] or 0) + 1
			end
		end
		local s = {}
		for k, v in pairs(counts) do table.insert(s, k .. "=" .. v) end
		print("[HAIR]", m:GetFullName(), m.ClassName, "removedScripts=" .. removed, table.concat(s, " "))
		for _, d in ipairs(m:GetDescendants()) do
			if d:IsA("MeshPart") then
				print("   MeshPart", d.Name, d.MeshId, d.TextureID, tostring(d.Size), tostring(d.Color))
			elseif d:IsA("SpecialMesh") then
				print("   SpecialMesh", d.Parent.Name, d.MeshId, d.TextureId, tostring(d.Scale))
			end
		end
	end
end
