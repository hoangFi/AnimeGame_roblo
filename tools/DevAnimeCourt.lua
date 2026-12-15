-- Studio, dang Play, chay o Command Bar phia SERVER: dua 6 nhan vat Dragon Ball len san cua nguoi choi dau tien.
-- Phien nay khong luu du lieu (NPCService dat canSave = false). Dung lai Play la het.
local p = game:GetService("Players"):GetPlayers()[1]
print("[AnimeCourt]", game:GetService("ServerStorage").DevEquipBallers:Invoke(p, { "105", "104", "102", "101", "103", "106" }))
