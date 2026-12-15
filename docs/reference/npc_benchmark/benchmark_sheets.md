# P0 — Spec sheet 6 nhân vật benchmark

Hướng chung (áp cho cả 6):

- **Thân R15 blocky chuẩn Roblox**: đầu Roblox cổ điển bo tròn, thân 2×2×1, tay chân khối đơn giản, bàn tay/bàn chân đơn giản. Không đổi tỷ lệ thân. Body variant chỉ bằng scale.
- **Bản sắc** gồm: mặt decal vẽ tay (nét sạch, có highlight mắt), quần áo texture (đường viền, đường may, số in), phụ kiện mesh bevel mềm.
- **Cấm**:
  - tóc khối vuông chồng nhau
  - đầu hộp chữ nhật
  - hộp trong suốt làm aura
  - đổi màu neon thay cho rarity
  - logo/thương hiệu thật (NBA, Jordan, Nike…)
- **Khoảng cách đọc**: ở camera gameplay (~25–40 stud), silhouette phải cho biết bậc hiếm *trước khi* đọc nametag.

Ký hiệu FX:
- **G** = gameplay trên plot
- **S** = showcase (Inventory/hub)
- **R** = recruitment reveal

---

## 001 · Street Rookie — Common · anim SetShot
- **Đọc ở xa**: "thằng nhóc sân đường phố", bình thường, dễ mến.
- **Thân**: Normal.
- **Mặt**: Determined-lite (cười nửa miệng, lông mày tự tin).
- **Tóc**: `Hair_ShortCrop01` (tóc ngắn nâu sẫm có mái lệch, mesh 1 khối, ~600 tri).
- **Đồ**: jersey trắng viền đỏ #7, quần short đỏ sọc trắng, giày đen đế trắng (texture Shirt/Pants).
- **Phụ kiện**: không, hoặc băng cổ tay đỏ (texture, không mesh).
- **FX**: G không · S không · R vệt sáng trắng ngắn.
- **Asset cần**: 1 hair mesh, 1 Shirt, 1 Pants, 1 face decal.

## 037 · Old Man Buck — Common · anim SetShot
- **Đọc ở xa**: "ông chú hàng xóm vẫn còn ném được".
- **Thân**: Normal, có thể Bulky nhẹ (Width scale 1.1).
- **Mặt**: nếp nhăn khoé mắt, cười hiền, lông mày bạc rậm.
- **Tóc**: `Hair_BaldRing01` (hói đỉnh, viền tóc bạc 2 bên, ~500 tri).
- **Đồ**: áo tank mù tạt #46 viền nâu, quần short nâu, **tất trắng kéo cao**, giày cũ.
- **Phụ kiện**:
  - `Face_SportGoggles01`: kính thể thao có quai (FaceFront, ~400 tri)
  - `Face_Mustache01`: ria bạc dày (FaceFront, ~200 tri)
- **FX**: G không · S không · R vệt sáng trắng.
- **Asset cần**: 1 hair, 2 face acc, 1 Shirt, 1 Pants, 1 face decal.

## 059 · Dunky Duck — Rare · anim Crossover
- **Đọc ở xa**: "con vịt chơi bóng ngầu". Đầu vịt là silhouette chính.
- **Thân**: Normal, da vàng.
- **Đầu**: `Head_Duck01`. Đầu vịt blocky bo tròn, mỏ cam to, mắt decal. Đây là đầu thay thế, không phải mũ (~1500 tri).
- **Đồ**: jersey trắng viền đỏ #59, short đỏ, giày cam.
- **Phụ kiện**:
  - `Face_Shades01`: kính râm đen (~300 tri)
  - `Head_Headband01`: băng đô đỏ (~250 tri)
- **FX**: G trail trắng mỏng ở bóng khi ném · S + vài lông vũ rơi (flipbook 2×2) · R lông vũ bung + vòng sàn.
- **Asset cần**: 1 head mesh, 2 acc, 1 Shirt, 1 Pants.

## 034 · Air King — Legendary · anim Fadeaway
- **Đọc ở xa**: "ngôi sao bay lơ lửng". Silhouette có **cánh nhỏ** sau lưng.
- **Thân**: Slim (Width 0.9, Height 1.03), da nâu sẫm.
- **Mặt**: Smug, một bên lông mày nhướn.
- **Tóc**: `Hair_FadeLineup01` (tóc fade sát có đường kẻ, ~400 tri).
- **Đồ**: jersey trắng viền teal #34, short trắng sọc teal, giày cao cổ trắng-teal.
- **Phụ kiện**:
  - `Back_WingsSmall01`: cánh nhỏ cách điệu, khối lông vũ to bản, trắng-teal (BodyBack, ~1500 tri). Cánh khép khi đứng, xoè khi nhảy ném.
  - `Wrist_Band01` (texture).
- **FX**:
  - G: vòng gió teal dưới chân (mesh ring mỏng quay chậm) + 1 emitter gió flipbook Rate ≤ 6
  - S: + tia lấp lánh
  - R: luồng gió xoáy + cánh xoè + vòng xung kích
- **Asset cần**: 1 hair, 1 back acc, 1 Shirt, 1 Pants, 1 face, FX gió (flipbook 4×4), ring mesh.

## 099 · Void Walker — Secret · anim SupernaturalCombo
- **Đọc ở xa**: "thứ gì đó không thuộc thế giới này". Khác biệt hẳn với hàng thường.
- **Thân**: Slim. Da tím xám sẫm, texture "vết nứt void" phát sáng tím mờ (SurfaceAppearance emissive mask).
- **Mặt**: không có mặt người. Bóng tối dưới mũ trùm, chỉ có **2 mắt tím phát sáng**.
- **Phụ kiện**:
  - `Head_VoidHood01`: mũ trùm vải dày, mép rách cách điệu (~1500 tri)
  - `Back_VoidCape01`: khăn choàng ngắn rách mép (~1200 tri)
- **Đồ**: bộ đồ tối không jersey, viền tím mảnh như đường nứt.
- **FX**:
  - G: khói tối flipbook dưới chân (Rate ≤ 5, LightEmission 0) + Highlight viền tím mờ
  - S: + mảnh vụn bay ngược lên
  - R: màn hình tối + vết nứt beam + mắt loé
- **Asset cần**: 2 acc mesh, texture thân + emissive, face decal (mắt), FX khói (8×8), Highlight preset.

## 100 · Solarius — Divine · anim SupernaturalCombo
- **Đọc ở xa**: "thần mặt trời". Bậc cao nhất, sang trọng, không loè loẹt.
- **Thân**: Normal, da sáng ấm.
- **Mặt**: điềm tĩnh, mắt vàng phát sáng nhẹ.
- **Tóc**: `Hair_LongBraids01`, tóc tết trắng dài qua vai (~1800 tri).
- **Đồ**: áo choàng/tunic trắng ngà viền vàng hoa văn, không phải jersey. Quần trắng, giày vàng (PBR kim loại ở viền).
- **Phụ kiện**:
  - `Head_SunCrown01`: vương miện tia mặt trời vàng (~1200 tri)
  - `Back_SunHalo01`: vòng hào quang lớn sau lưng, xoay chậm (BodyBack, ~800 tri)
- **FX**:
  - G: vòng mặt trời dưới chân (mesh) + 1 emitter flare vàng Rate ≤ 4 + hào quang xoay
  - S: + tia sáng beam toả từ hào quang
  - R: cột sáng từ trời + vòng xung kích + flare
- **Asset cần**: 1 hair, 2 acc, Shirt/Pants hoặc texture thân, face decal, FX flare (4×4), ring mesh, beam texture.

---

## Tổng asset cho benchmark

| Loại | Số lượng | Ghi chú |
|---|---|---|
| Hair mesh | 5 | ShortCrop, BaldRing, FadeLineup, LongBraids (+ Duck/Void không cần) |
| Head thay thế | 1 | Duck |
| Accessory mesh | 9 | GogglesSport, Mustache, Shades, Headband, WingsSmall, VoidHood, VoidCape, SunCrown, SunHalo |
| Shirt/Pants | ~10 | 585×559 classic template |
| Face decal | 6 | |
| FX texture | 4 | gió 4×4, khói 8×8, flare 4×4, lông vũ 2×2 |
| FX mesh | 2 | ring mỏng, vòng mặt trời |
| Animation | 4 họ | SetShot, Crossover, Fadeaway, SupernaturalCombo (+ Idle, Dribble dùng chung) |
