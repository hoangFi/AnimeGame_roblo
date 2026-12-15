# P3 — Street Rookie & Old Man Buck (Common) với asset riêng

| Rookie | Buck |
|---|---|
| ![](P3_rookie_front.jpg) | ![](P3_buck_front.jpg) |
| ![](P3_rookie_three_quarter.jpg) | ![](P3_buck_three_quarter.jpg) |
| ![](P3_rookie_head.jpg) | ![](P3_buck_head.jpg) |

Khoảng cách gameplay (NPC_1 Rookie đang ném; Bench Rookie/Buck đứng Idle; bên phải là rig kiểm layout template):
![](P3_lineup_gameplay.jpg)

Bộ mặt (default / Determined / Hype) cho Rookie và Buck:
![](P3_faces_sheet.jpg)

## Đã làm

- **Texture 2D** (`tools/art/make_textures.py` → `assets/textures/`):
  - **Mặt decal 512×512**, mỗi nhân vật 3 biểu cảm. Mắt có highlight, lông mày rõ.
    - Buck có lông mày bạc, nếp nhăn khoé mắt, má hồng.
  - **Shirt/Pants classic 585×559**:
    - **Rookie:** áo tank số 7 với chữ "STREET" phía trước và "ROOKIE" phía sau, viền đỏ, băng cổ tay đen tay phải. Quần short đỏ sọc trắng, tất trắng thấp, giày đen đế trắng.
    - **Buck:** áo mù tạt số 46 với chữ "BUCK" phía sau. Quần nâu, tất trắng cao có 2 sọc nâu, giày xám.
  - Layout template **đã kiểm trong Studio** bằng `template_test.png` (rig có nhãn từng mặt).
- **Mesh phụ kiện của Buck** (`tools/art/make_meshes.py` → `assets/meshes/`, dạng .obj, .fbx và .mesh):
  - kính thể thao ôm đầu có quai (2256 tam giác) + mắt kính trong (1024)
  - ria bạc uốn theo mặt (984)
  - vòng tóc bạc quanh gáy, có búi ở hai bên tai (1708)

  Tất cả dưới ngưỡng 4k tam giác của rigid accessory. File FBX xuất bằng Blender: `tools/art/blender_buck_preview.py`.
- **Code:**
  - `Config/BallerAssets.lua`: bảng asset dùng chung. Catalog chỉ trỏ tới key. Có `id` thì dùng ID upload; trong Studio thì dùng file cục bộ (`rbxasset://hustle/...`).
  - `BallerR15`:
    - Shirt/Pants: khi đã có quần áo thì bỏ phần SurfaceGui tạm.
    - Bộ mặt `look.faces`. `SetFace` đổi decal: lúc ném là Determined, Perfect là Hype.
    - Phụ kiện mesh `look.acc` gắn theo attachment chuẩn (HairAttachment / FaceFrontAttachment).
  - **Đầu cổ điển cho mặt decal:** đầu mặc định của R15 là dynamic head có UV kiểu atlas, decal bị méo. Vì vậy ẩn mesh đó và hàn một `SpecialMesh` kiểu Head (đầu Roblox cổ điển), decal chiếu thẳng vào mặt trước.
  - Template tìm được trong `ServerStorage` cả khi module bị require lại (tool Run Script).
- **Tool:**
  - `tools/DevBenchLineup.lua` (Play, tab Server): đặt các Baller benchmark lên Plot_1, kèm rig kiểm template.
  - `tools/DevCameraModel.lua`: camera cận từng model, 3 góc.
  - `tools/DevCameraLineup.lua`: camera nhìn cả hàng.
  - `tools/DevAssetInfo.lua`, `tools/DevCatalogSearch.lua`: tra asset của Roblox.
- Không đụng tới: RNG, income, hoop, slot, DataStore. Test offline 406/0.

## Xem trước trong Studio vs game thật

File cục bộ chỉ chạy trong **Studio trên máy này**. Chúng được chép vào `%LOCALAPPDATA%\Roblox\Versions\<phiên bản>\content\hustle\`.

- **Khi Roblox cập nhật Studio**, thư mục phiên bản đổi, nên cần chép lại:

```powershell
$v = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Directory | Where-Object { Test-Path "$($_.FullName)\RobloxStudioBeta.exe" } | Sort-Object LastWriteTime -Descending | Select-Object -First 1; New-Item -ItemType Directory -Force "$($v.FullName)\content\hustle" | Out-Null; Copy-Item D:\HustleForABetterLife\assets\textures\*.png, D:\HustleForABetterLife\assets\meshes\*.mesh "$($v.FullName)\content\hustle\"
```

- **Game thật / người chơi khác**: cần upload rồi điền `id` (xem hướng dẫn bên dưới). Chưa có id thì:
  - Rookie quay về mặt "Check It" và áo in bằng SurfaceGui (bản P1)
  - Buck dùng mặt "The Winning Smile" và áo in tạm, không có phụ kiện mesh

## Hướng dẫn upload (bạn làm, bằng tài khoản/group sở hữu game)

1. Studio → **Asset Manager** (Window → Asset Manager) → **Bulk Import**:
   - chọn 10 file PNG trong `assets/textures/` (trừ `template_test.png` và `_faces_preview.jpg`)
   - Upload ảnh **không mất phí**. Ảnh sẽ qua kiểm duyệt.
2. Chuột phải từng ảnh → **Copy ID** → dán vào `BallerAssets.lua`, ví dụ `shirt_rookie = { id = 1234567890, local_ = ... }`.
   - Shirt/Pants dùng được ID ảnh trực tiếp trong `ShirtTemplate`/`PantsTemplate`. Không cần đăng bán thành item quần áo (việc đó tốn 80 Robux).
3. **Mesh**: Studio → **Import 3D** → chọn từng file `assets/meshes/buck_*.fbx` (hoặc .obj) → Import.
   - Kiểm hướng: mặt trước phải là −Z.
   - Mở MeshPart vừa tạo → copy số trong `MeshId` → dán `id` cho `buck_mustache / buck_goggles / buck_lens / buck_hairring`.
4. `python tools/pack_scripts.py` → Run Script `tools/InstallScripts.lua` → Ctrl+S.

## Còn hạn chế

- Tóc Rookie vẫn là item miễn phí "Brown Charmer Hair", chưa phải mesh riêng của game. Nhưng nó hợp với nhân vật.
- Mesh của Buck do mình dựng bằng script: các khối quét mượt, có độ thon, không phải khối vuông chồng nhau. Đây là placeholder có chủ đích.
  - Muốn chất lượng như concept B (ria cong bông, kính có chi tiết, tóc xù tự nhiên) thì nên model tay trong Blender.
  - Đã có .fbx/.obj làm khung để chỉnh tiếp.
- Mặt chiếm khoảng 50% mặt trước của đầu, hơi nhỏ so với concept. Muốn to hơn thì chỉnh tỉ lệ trong `make_textures.py`.
- Chưa đo hiệu năng với 80 NPC (P6).
