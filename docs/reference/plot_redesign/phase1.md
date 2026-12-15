# Plot redesign — Phase 1: nhà, sân, rổ, cây (dựng bằng Blender)

**Concept GPT (trái) vs bộ kit Blender (phải),** cùng bố cục, 6 nhân vật benchmark đứng ở 10 chỗ mới:

![](phase1/concept_vs_kit.jpg)

| Toàn cảnh 3/4 | Nhà cận | Rổ cận |
|---|---|---|
| ![](phase1/plot_34.png) | ![](phase1/house_close.png) | ![](phase1/hoop_close.png) |

## Đã làm

- `tools/art/plotkit_blender.py`: Blender 5 chạy nền. Dựng bằng khối có **Bevel thật** (chamfer theo spec), màu lấy từ **bảng màu 256×256 dùng chung** (`assets/plotkit/palette.png`, 8×8 ô). Cùng một lần chạy, script xuất:
  - `<Món>.fbx`: 1 mesh, 1 vật liệu = palette. Dùng để Import 3D / upload.
  - `<Món>.mesh`: Roblox mesh v2, để xem trước trong Studio bằng file cục bộ.
  - `plotkit.blend`: file để mở chỉnh tay.
  - ảnh render trong `_preview/`.
- **4 món phase 1:**

| Món | Chi tiết | Tris (GPT đề xuất) |
|---|---|---|
| `House_Starter` | móng đá, tường gỗ xanh có ván ốp ngang, nẹp góc kem, mái dày có 4 hàng ngói + nẹp nóc, tường hồi, ống khói gạch; **cửa sổ trái sáng đèn, cửa sổ phải đóng ván chéo** (nhà "nghèo nhưng dễ thương", nâng cấp được về sau); hiên gỗ có ván sàn, 4 cột vuông, lan can, mái hiên, bậc đá; hộp hoa, chậu cây | 4.3k (≈3.4k nhà + hiên) |
| `Court` | viền lát gạch, mép xanh đậm, mặt sân #626F90, vùng key cam, vạch kem: biên, key, nửa vòng ném phạt, cung 3 điểm, nửa vòng giữa | 1.3k (~0.5k) |
| `Hoop_T1` | đế, cột có **đệm dày**, tay vươn + giằng, bảng viền đỏ + ô đỏ, vành đỏ, **lưới đan chéo** | 1.2k (~0.6k) |
| `Tree_Large` | thân có rễ loe + 2 cành, tán 5 khối vát tròn; mặt trên sáng, mặt dưới tối (tự tô theo hướng mặt) | 0.85k (0.48k) |

- Bố cục theo spec GPT (toạ độ quanh tâm plot, −Z hướng hub): nhà (0,48), sân (0,−23), rổ (0,10) với vành (0,10,4), cây (±43,45), 10 chỗ đứng NPC theo vòng cung.
- `tools/DevPlotKitPreview.lua`: đặt bộ kit lên **Plot_1 trong Studio**. Chạy lần 2 là khôi phục nguyên trạng. Tool sẽ:
  - tạm ẩn plot cũ
  - dời vành rổ gameplay và 10 slot NPC tới chỗ mới (NPC ném đúng rổ mới)
  - đổi nền cỏ
  - áp thông số ánh sáng GPT (ColorCorrection, Bloom, Atmosphere…)

## Hoạ tiết ô vuông nổi (stud) — theo góp ý ngày 2026-11-29

Ảnh tham khảo của bạn (các game simulator) phủ hoạ tiết **ô vuông có rãnh viền** lên mọi bề mặt, và cỏ thì **caro 2 tông**. Đã làm như sau:

- `tools/art/make_stud_textures.py` (bản 2, sau khi bạn chỉ ra chi tiết **ô vuông nhỏ xen kẽ đậm/nhạt**):
  - `studs.png`: nền phẳng + ô vuông nhỏ bo góc tách rời (1 ô / 2 stud). **Ô nhạt "nổi"** (viền sáng phía trên) xen kẽ **ô đậm "lõm"** kiểu caro.
  - `ground_checker.png`: caro lớn 2 tông, mỗi ô caro có 3×3 ô nhỏ, cũng xen kẽ đậm/nhạt.
- **Trong Blender:**
  1. Tile stud được chiếu theo toạ độ thế giới (box projection) rồi nhân với màu từ bảng màu.
  2. Script **bake** ra `<Món>_tex.png` riêng cho từng món: nhà và sân 1024², rổ và cây 512².
  3. Mesh và FBX chuyển sang dùng UV bake.

  Kết quả: mỗi món vẫn là **1 mesh + 1 ảnh**, upload thẳng lên Roblox được, không cần MaterialVariant hay ghép nhiều part.
- **Trong Studio:** nền plot dùng `Texture` caro (12 stud/tile, `Color3` xanh cỏ), lối đi dùng `Texture` stud. Tool xem trước đã cập nhật theo.
- **Còn lại:** vách đá, hub và lối đi chung của map vẫn là bản cũ. Muốn đồng bộ toàn map thì cần áp cùng hoạ tiết lên MapBuilder (việc riêng, làm sau).

| Nhà cận (có stud) | Rổ cận |
|---|---|
| ![](phase1/house_close.png) | ![](phase1/hoop_close.png) |

## Chưa làm / lưu ý

- **Chưa chạy trong Studio.** Studio đang tắt và bạn đang dùng máy, nên mình không giành màn hình. File đã chép sẵn vào `content/hustle/plotkit/`. Khi rảnh máy, mình chạy giúp, hoặc bạn tự chạy:
  1. Mở place, bấm Play.
  2. Chuyển sang tab **Server**, rồi Window → Script → Run Script → `tools/DevPlotKitPreview.lua`.
  3. (Tuỳ chọn) chạy thêm `tools/DevBenchLineup.lua` để có 6 nhân vật.
- **Số tam giác cao hơn đề xuất của GPT** (nhà 4.3k so với 3.4k; sân 1.3k vì vạch kẻ làm bằng nhiều đoạn; rổ 1.2k vì lưới). Sẽ tối ưu ở phase 4 khi đo trên mobile:
  - giảm bevel ở mặt khuất
  - gộp vạch kẻ
  - lưới ít sợi hơn
- **Theo mình, sân đang quá rộng và trống so với concept:** sân 88×64, nhân vật cao khoảng 5.5 trông rất nhỏ. Concept của GPT vẽ sân nhỏ hơn hẳn. Đề xuất cho phase 2:
  - thu sân còn khoảng **64×48**
  - kéo vòng NPC vào bán kính khoảng **24**
  - phần trống còn lại để làm lối đi, ghế, đèn, cây và rào, như concept
- Phase 2 (chưa làm): rào + cổng vòm có bảng tên, ghế, giá bóng, đèn, bụi cây/chậu hoa, lát đường; rồi 3 biến thể màu nhà.
