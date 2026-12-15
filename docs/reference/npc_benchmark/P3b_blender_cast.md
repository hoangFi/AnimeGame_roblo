# P3b — 6 nhân vật benchmark dựng trong Blender (asset cuối cùng)

Bạn yêu cầu (2026-11-28):
- Mặt mỗi NPC phải khác nhau.
- Dựng NPC trong Blender trước: làm **6 benchmark** trước, dùng làm **asset cuối cùng**, chứ không chỉ là ảnh duyệt.

**Trong game (Studio Play, Plot_1, ánh sáng game, đang chạy Idle):**
![](cast/game_cast_sheet.jpg)

**Render trong Blender (`assets/ballers/cast.blend`):**
![](cast/lineup_34.png)

**Mặt riêng từng nhân vật** (cột: mặc định / Determined khi ném / Hype khi Perfect):
![](cast/faces_cast.jpg)

## Cách làm

| Bước | Công cụ | Ra |
|---|---|---|
| Mặt + quần áo (2D) | `tools/art/cast_textures.py` (dùng chung bộ vẽ `make_textures.py`) | mỗi nhân vật 3 biểu cảm riêng; Shirt/Pants classic 585×559 |
| Hình khối 3D | `tools/art/build_cast.py` | 15 khúc thân blocky khớp đúng rig R15 (số đo lấy bằng `tools/DevDumpR15.lua`), đầu cổ điển có UV chiếu mặt trước, phụ kiện gộp vào khúc tương ứng |
| Texture | `build_cast.py` | `body_atlas.png` 1024²: áo (thân+tay) + quần (chân, tách vùng riêng) + bảng màu phụ kiện; `head_<biểu cảm>.png` 512² |
| Lắp ráp / render / xuất | `tools/art/blender_cast.py` (Blender 5, chạy nền) | `assets/ballers/cast.blend` (mỗi nhân vật 1 collection, mở ra chỉnh tay được), `assets/ballers/<key>/<key>.fbx`, ảnh preview |
| Vào Roblox | `BallerR15` + `Config/BallerAssets` | ẩn 15 khúc R15, hàn mesh Blender của từng khúc vào. Khung xương và animation P2 giữ nguyên. Đổi biểu cảm = đổi texture đầu |

Chạy lại toàn bộ sau khi chỉnh:

```powershell
python tools/art/build_cast.py; D:\blender.exe -b --python tools/art/blender_cast.py
```

## Từng nhân vật

| Nhân vật | Silhouette / phụ kiện (mesh) | Trang phục (texture) | Mặt | Tam giác |
|---|---|---|---|---|
| Street Rookie (Common) | tóc mesh nâu: mũ tóc + chỏm dựng + mái lệch | áo "STREET 7" / "ROOKIE", băng cổ tay đen, quần đỏ sọc trắng | cười nhếch mép tự tin | 4.6k |
| Old Man Buck (Common) | vòng tóc bạc, ria, kính thể thao + quai | áo mù tạt 46 "BUCK", tất cao sọc nâu | lông mày bạc, nếp nhăn, má hồng | 8.3k |
| Dunky Duck (Rare) | **đầu vịt** (to hơn đầu người), mỏ 2 lớp, chỏm lông, kính râm, băng đô + 2 đuôi | áo "QUACKS 59", giày cam | lông mày "ngầu" phía trên kính | 7.8k |
| Air King (Legendary) | **cánh 3 lớp** trắng → bạc hà → xanh ngọc, tóc fade, khuyên tai | áo "SKY 34" / "AIR KING", băng cổ tay teal, tất sọc | mắt lim dim, một bên lông mày nhướn | 9.6k |
| Void Walker (Secret) | **mũ trùm vòm** có khoảng hở mặt, **áo choàng rách** sau lưng, vai áo, khoá cổ | áo choàng tay dài có vết nứt tím, ủng | không có mặt người: chỉ có 2 mắt tím phát sáng | 5.7k |
| Solarius (Divine) | **vương miện tia vàng + hồng ngọc**, **hào quang lớn** 16 tia + 4 sao, tóc trắng + 2 bím tết | tunic trắng ngà, mặt trời trên ngực, vạt áo viền vàng, sandal vàng | mắt vàng phát sáng, dấu mặt trời trên trán | 10.7k |

Rarity đọc được bằng silhouette:
- Common: người thường.
- Rare: thay hẳn đầu.
- Legendary: cánh.
- Secret: mũ trùm + áo choàng, không có mặt.
- Divine: hào quang + vương miện.

## Còn hạn chế / việc tiếp theo

- **Chỉ xem được trong Studio** (file cục bộ ở `content/hustle/ballers/`). Để chạy ở game thật cần upload:
  - 15 mesh + 4 ảnh cho mỗi nhân vật (Import 3D / Asset Manager)
  - dán ID vào `CastIds` trong `BallerAssets.lua`
  - Chưa upload thì Rookie và Buck quay về bản P3, 4 nhân vật còn lại về thân R15 in áo tạm.
- **Chưa có hiệu ứng (FX)**:
  - hào quang, mắt phát sáng, vết nứt mới chỉ là màu texture, chưa có Neon hay particle
  - vòng sàn, aura flipbook, beam: thuộc P5 FX
- **Hình khối dựng bằng script trong Blender** (khối quét mượt, ellipsoid, chóp cong), chưa phải điêu khắc tay. File `cast.blend` mở ra chỉnh tay được, nhưng **chạy lại `blender_cast.py` sẽ ghi đè file này**. Nếu muốn chỉnh tay lâu dài, nên lưu sang tên khác.
- **Số tam giác:** 4.6k–10.7k mỗi nhân vật. Với 80 NPC trên map, có thể tới khoảng 800k tam giác. Cần đo FPS và làm LOD ở P6 (ví dụ bản giản lược cho plot ở xa).
- **Chân khi chạy animation:** mỗi khúc là khối cứng như avatar blocky classic. Khi khuỵu gối có thể hở hoặc lấn ở khớp, giống avatar Roblox cổ điển.
