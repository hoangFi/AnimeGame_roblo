-- Xoa Baseplate/SpawnLocation (place nhap) de "Export as .obj" chi con mon do tu Toolbox
for _, n in ipairs({ "Baseplate", "SpawnLocation" }) do
	local o = workspace:FindFirstChild(n)
	if o then o:Destroy() end
end
print("[EXPORT] con lai:", #workspace:GetChildren())
