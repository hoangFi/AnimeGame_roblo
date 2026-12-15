# Làm theo GPT: tile stud chuẩn + bảng thử 4 ô trong Studio (2026-11-29)

## 1. Tile mới theo spec GPT

`tools/art/make_stud_textures.py` (viết lại):
- **Lưới:** 4×4, ô = 40.6% khoảng cách, bo góc 15%.
- **Đổ bóng theo hướng:**
  - ô **nổi**: trên-trái sáng 242, dưới-phải tối 172, giữa 222
  - ô **lõm**: trên-trái tối 130, dưới-phải sáng 218, giữa 158
  - nền 200, nổi/lõm xen kẽ kiểu caro
- **Xuất sẵn ảnh có màu** cho từng vật liệu theo công thức `màu × (1 + tương_phản × (xám/200 − 1))`, để **không làm tối màu gốc** (lỗi "nhân màu tối đi khoảng 22%" GPT chỉ ra).

![](material_test/materials_sheet.png)

*Grass · Dirt · Court · CourtKey · Sidewalk · WallBlue · Roof · Wood · Foliage (`assets/plotkit/mat_*.png`, thông số ở `materials.json`)*

| Vật liệu | Màu | Ảnh | StudsPerTile | Tương phản |
|---|---|---|---|---|
| Grass (caro 6 stud) | #85D83A / #71BF31 | 512 | 12 | 100% |
| Dirt (caro) | #96643D / #805533 | 512 | 12 | 100% |
| Court / CourtKey | #586A88 / #E6A34E | 256 | 8 | 65% |
| Sidewalk | #B9BEC7 | 256 | 6 | 65% |
| WallBlue | #79A9BE | 256 | 6 | 85% |
| Roof | #394B70 | 256 | 6 | 75% |
| Wood | #BC9059 | 256 | 4 | 85% |
| Foliage | #75C72D | 256 | 6 | 100% |

**Bộ kit Blender cũng đã đổi theo:**
- bảng màu đậm hơn
- bake bằng công thức không làm tối
- mật độ và tương phản riêng từng món: nhà 6 stud / 85%, sân 8 stud / 65%, cây 6 stud / 100%, **rổ không có hoạ tiết**

![](material_test/kit_bake_gptspec.png)

## 2. Bảng thử 4 ô trong Studio (`tools/DevMaterialTest.lua`)

Mỗi ô có: nền 24×24, khối tường, mái nghiêng (WedgePart), khối vát cạnh từ Blender.

| A — mesh bake (cách hiện tại) · B — MaterialVariant | C — Texture trên Part · D — MaterialVariant giảm 40% |
|---|---|
| ![](material_test/panels_A_B.jpg) | ![](material_test/panels_C_D.jpg) |

**Kết quả (đã chạy thật trong Studio):**

| Ô | Kết quả |
|---|---|
| **A bake** | Chạy với file cục bộ. Hoạ tiết đúng nhưng **mềm, hơi nhoè**, vì 1 ảnh phải trải lên cả món (sân chỉ khoảng 8.5 px/stud) |
| **B, D MaterialVariant** | **Không thử được với file cục bộ.** Studio báo "Local asset is not supported in client" / "Temp read failed". **MaterialVariant bắt buộc ColorMap là ảnh đã upload (rbxassetid)**, nên bề mặt hiện xám trơn |
| **C Texture trên Part** | **Đẹp nhất trong các ô thử được:** cỏ caro + ô nổi/lõm sắc nét giống hệt ảnh tham khảo; tường và mái nghiêng cũng nét. Chỉ dùng cho Part, không áp được cho mesh |
| MeshPart từ mesh Blender cục bộ | `AssetService:CreateMeshPartAsync("rbxasset://…")` **tạo được MeshPart thật** (khối vát cạnh ở ô B/D). Gán MaterialVariant cho MeshPart sẽ thử được ngay khi có ảnh upload |

## 2b. Chạy lại với ảnh đã upload (9 ID, `Config/StudMaterials.lua`)

| A bake · B MaterialVariant | C Texture · D MaterialVariant trên mesh xoay/phóng to + cả căn nhà |
|---|---|
| ![](material_test/v2_panels_A_B.jpg) | ![](material_test/v2_panels_C_D.jpg) |

- **B, MaterialVariant với ảnh upload: chạy tốt.**
  - Nền cỏ caro và ô nổi/lõm nét như ô C.
  - Khối tường nét hơn hẳn bản bake.
  - **MeshPart bevel từ Blender** được phủ ô đều trên cả mặt và cạnh vát.
- **D, MeshPart bị xoay 15–35° và phóng to 1.5 lần:** ô vuông bám theo từng mặt của vật và giữ kích thước theo stud (không bị kéo giãn). **Cả căn nhà Blender** cũng có ô vuông đều trên mái nghiêng, tường và ống khói.
- **Giới hạn:** **1 MeshPart chỉ mang 1 MaterialVariant.** Nhà phải tách thành nhiều mesh theo vật liệu (tường / mái / gỗ / viền / cửa sổ…), đúng như GPT nói.
- Đã cài vĩnh viễn thư viện **9 MaterialVariant `Stud_*`** vào MaterialService (`tools/DevMaterialLibrary.lua`) và đã lưu place.

## 3. Kết luận + bước tiếp

**Chốt quy trình (sau khi thử với ảnh upload):**
1. **Mọi bề mặt môi trường dùng MaterialVariant `Stud_*`,** cho cả Part lẫn MeshPart từ Blender. Đây là cách nét nhất và dùng chung được.
   - Texture trên Part cũng đẹp như nhau, nhưng MaterialVariant gọn hơn: không cần 6 Texture mỗi khối.
2. **Blender chỉ lo hình khối:** mỗi món tách thành mesh theo nhóm vật liệu, không bake hoạ tiết nữa. Bake/UV chỉ dành cho chi tiết riêng (số áo, bảng hiệu, cửa sổ đóng ván).
3. **Việc tiếp theo:**
   1. Sửa `plotkit_blender.py` để xuất mỗi món thành nhiều mesh theo vật liệu.
   2. Trong Studio, dựng MeshPart từ các mesh này và gán `Stud_*`.
   - Xem trước bằng mesh cục bộ thì chạy được ngay.
   - Bản chính cần **Import 3D** (tức là upload mesh lên tài khoản của bạn) để có MeshId dùng trong game thật.
