# Bộ kit plot tách theo vật liệu + MaterialVariant `Stud_*` (2026-11-29)

Làm tiếp kết luận ở [material_test.md](material_test.md):
- Blender chỉ lo hình khối, mỗi món tách thành nhiều mesh theo vật liệu.
- Roblox gán MaterialVariant `Stud_*` dùng chung.

## 1. Kết quả (chạy thật trong Studio, Plot_1, Edit mode)

| Toàn cảnh | Góc chơi |
|---|---|
| ![](material_split/studio_overview.jpg) | ![](material_split/studio_gameplay.jpg) |
| **Cận nhà** | **Cận rổ** |
| ![](material_split/studio_house.jpg) | ![](material_split/studio_hoop.jpg) |

- 23 MeshPart được tạo từ mesh cục bộ, **0 lỗi**.
- Ô stud **sắc nét đều** trên mái nghiêng, tường siding, sàn hiên gỗ, tán lá và mặt sân, đúng kích thước stud trên mọi mặt.
- Viền trắng, cửa sổ, hoa và rổ dùng bảng màu trơn (TextureID = `palette.png`) hiển thị đúng.
- Nền plot dùng `Stud_Grass` (caro 2 tông), lối đi dùng `Stud_Sidewalk`.

Bản render Blender mô phỏng MaterialVariant, để so sánh với Studio:

| | |
|---|---|
| ![](material_split/blender_gameplay.png) | ![](material_split/blender_house.png) |

## 2. Cách tách

`tools/art/plotkit_blender.py` gom các tam giác của từng món theo màu, rồi xếp mỗi màu vào một nhóm:

| MaterialVariant | Màu trong kit (tint = màu / màu gốc) |
|---|---|
| `Stud_WallBlue` | 79A9BE (gốc), 6A97AB (ván ốp tối) |
| `Stud_Roof` | 394B70 (gốc), 36425E (hàng ngói, nẹp nóc) |
| `Stud_Wood` | BC9059 (gốc), 795034 (thân cây, cửa), 8C6A4E, B77B45 |
| `Stud_Sidewalk` | B9BEC7 (gốc), 9395A6 (móng đá), **B9634F (gạch ống khói = Sidewalk nhuộm đỏ)** |
| `Stud_Court` | 586A88 (gốc), 505F7B (mép sân) |
| `Stud_CourtKey` | E6A34E |
| `Stud_Foliage` | 75C72D (bỏ kiểu lá sáng/tối theo mặt, vì ánh sáng Roblox đã tự đổ bóng) |
| **Plain** (palette.png) | viền FFF0D8, kính, kim loại, hoa, vạch sân, rèm cửa… **Cả cái rổ** (theo GPT, rổ không hoạ tiết) |

- **1 nhóm (variant + tint) = 1 MeshPart.**
  - `Part.Color = tint` nhân với ảnh, nên chỉ làm tối được. Vì vậy màu gốc của variant phải là tông sáng nhất.
- **Số mesh mỗi món:**

  | Món | Số mesh |
  |---|---|
  | Nhà | 13 |
  | Sân | 5 |
  | Rổ | 1 |
  | Cây | 2 |
  | TestCube | 1 |

  Mỗi plot khoảng 24 MeshPart; tổng số tam giác không đổi (khoảng 7.6k).
- **File ra:**
  - `assets/plotkit/<Món>__<Variant>__<tint>.mesh` và `<Món>__Plain.mesh`. Đỉnh tính từ tâm hộp bao của nhóm.
  - `assets/plotkit/<Món>.fbx`: các object cùng tên, đặt đúng vị trí trong món. Nhóm stud **không gắn ảnh**, để Import 3D không gán TextureID đè lên MaterialVariant.
  - `src/ReplicatedStorage/Shared/Config/PlotKitManifest.lua` (tự sinh): mỗi nhóm có tên, variant, tint, `center` (vị trí trong món), `size`, số tam giác.
- **Bake texture riêng từng món đã bỏ.**
  - File `<Món>.mesh` và `<Món>_tex.png` cũ vẫn để lại, cho ô A của `DevMaterialTest`.

## 3. Công cụ Studio

| Script (Run Script, Edit mode) | Việc |
|---|---|
| `tools/DevMaterialLibrary.lua` | Tạo hoặc cập nhật 9 `Stud_*` trong MaterialService (đã chạy và đã lưu) |
| `tools/InstallScripts.lua` | Cài `src/`, gồm cả `PlotKitManifest` (đã chạy và đã lưu) |
| `tools/DevPlotKitPreview.lua` | Dựng kit lên Plot_1 theo manifest. **Chạy lần 2 để khôi phục** |
| `tools/DevPlotKitCam.lua` | Đổi giữa 4 góc camera; chạy lần thứ 5 để trả camera |

Nguồn mesh của `DevPlotKitPreview`:
1. **`ServerStorage.PlotKit.<Món>`** nếu có, tức Model từ Import 3D, gồm các MeshPart có tên như trong manifest. Đây là bản dùng thật.
2. Nếu không có thì dùng **mesh cục bộ** `rbxasset://hustle/plotkit/<tên>.mesh` qua `AssetService:CreateMeshPartAsync`.
   - Chỉ chạy được trong Studio trên máy này.
   - Cần chép `assets/plotkit/*__*.mesh` và `palette.png` vào thư mục `content/hustle/plotkit` của Studio.

## 4. Hướng dẫn Import 3D (để có mesh dùng thật trong game)

Mesh cục bộ chỉ chạy trong Studio. Muốn chạy trong game thật, phải upload mesh lên tài khoản bằng Import 3D. **Bạn tự bấm upload.**

**Bước 1. Import từng file FBX trong `assets/plotkit/`** (House_Starter, Court, Hoop_T1, Tree_Large):
1. Mở **Home → Import 3D**, hoặc **File → Import 3D**.
2. Chọn file `.fbx`.
3. Trong cửa sổ xem trước, chỉnh:
   - **Import Only As Model**: bật
   - **Upload To Roblox**: bật
   - **Anchored**: bật
   - **Set Pivot to Origin / Insert in Workspace**: để mặc định
   - Kiểm tra kích thước. Ví dụ `House_Starter__Plain` phải khoảng **40.8 × 22.7 × 34.6 stud**. Nếu bị nhân 100 lần hoặc 0.01 lần, chỉnh **Scale Unit** thành **Stud** rồi import lại.
4. Bấm **Import**. Roblox tạo một Model chứa các MeshPart **cùng tên object**, ví dụ `House_Starter__Roof__FFFFFF`.

**Bước 2. Sắp xếp:**
1. Trong ServerStorage tạo Folder **`PlotKit`**.
2. Kéo từng Model vào đó và đặt tên đúng món: `House_Starter`, `Court`, `Hoop_T1`, `Tree_Large`.
3. Không cần chỉnh vị trí, vì script đặt lại theo `center` trong manifest.

**Bước 3. Kiểm tra:**
1. Chạy `tools/DevPlotKitPreview.lua`.
2. Output phải báo `MeshPart: 23 tu Import 3D (ServerStorage.PlotKit), 0 tu mesh cuc bo`.
3. Kiểm tra mesh `__Plain`: TextureID phải là ảnh bảng màu đã upload. Importer thường tự làm việc này, vì `palette.png` được nhúng trong FBX.
4. Ctrl+S.

**Sau đó:** MapBuilder (gameplay thật) clone kit từ `ServerStorage.PlotKit` cho cả 6 plot, gán `Stud_*` theo manifest. Đây là bước tiếp theo, chưa làm.

## 5. Còn lại

- **Import 3D 4 file FBX:** bạn làm (cần upload). Sau đó MapBuilder dùng kit cho mọi plot.
- **Các vạch ô gạch rất nhỏ ở viền sân** (C9BBAE) hiện đang nằm trong nhóm Plain. Ổn, không cần sửa.
- **Phase 2 kit:**
  - rào, cổng vòm có bảng tên, ghế, giá bóng, đèn, bụi cây, lối đi
  - nhà nhiều màu: chỉ cần **đổi tint** của nhóm WallBlue, không cần mesh mới
- **Áp stud cho vách đá và hub** (MapBuilder): dùng `Stud_Dirt` và `Stud_Grass` cho Part.
