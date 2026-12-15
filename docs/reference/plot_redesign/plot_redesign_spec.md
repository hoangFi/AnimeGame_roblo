# Thiết kế lại plot người chơi — đánh giá của GPT + spec bộ mesh Blender

Ngày 2026-11-29. Nguồn: ChatGPT, cuộc trò chuyện "Redesign Roblox Plot".

Ảnh gửi GPT:
- `docs/screenshots/v3_plot.jpg`
- `docs/reference/npc_benchmark/P3_lineup_gameplay.jpg`
- `docs/reference/map_reference_v2.png`

Phần dưới là tóm tắt và dữ liệu chính, không chép nguyên văn.

**Concept GPT vẽ:**

![](gpt_plot_concept_v1.png)

## 1. Đánh giá plot hiện tại

**Điểm tổng phần môi trường: 4.5/10.** Bố cục gameplay bên dưới được 7/10, nên **giữ bố cục, làm lại toàn bộ asset hình ảnh**.

| # | Vấn đề | Mức |
|---|---|---|
| 1 | **Ngôn ngữ hình khối không thống nhất:** vách đá ô cờ kiểu Minecraft + cỏ có đinh Roblox + nhà bán-thực + sân phẳng mỏng + rào mảnh thật + nhân vật blocky, không cùng một game | nghiêm trọng |
| 2 | **Sân chiếm hết bố cục:** một mảng xám lớn, nhà chỉ như phông nền. Cần 3 vùng: cổng vào, sân, khu nhà ở | nghiêm trọng |
| 3 | **Nhà thiếu cá tính:** mái mỏng, hiên yếu, tường texture thật. Nên là nhà **nghèo nhưng dễ thương**: mái dày, khung cửa sổ to, cột hiên vuông, ván gỗ lệch, một cửa sổ đóng ván | nghiêm trọng |
| 4 | **Bảng màu lệch:** xám chiếm quá nhiều diện tích; cỏ và vách tranh nhau | cao |
| 5 | **Khó đọc từ camera gameplay:** rổ che NPC; đĩa slot, vạch vàng, bảng chữ, nametag tranh sự chú ý với nhân vật | cao |
| 6 | **Mọi thứ quá mảnh** (rào, chân ghế, cột rổ, mép mái, cột hiên): ở khoảng cách gameplay mất silhouette. Phong cách mẫu cố tình làm dày | cao |
| 7 | **Khoảng trống, thiếu kể chuyện:** đồ đặt rời rạc. Cần 6–8 cụm đạo cụ có chủ đích (cổng + chậu hoa, ghế + đèn + bụi cây, hiên + bậc + thùng gỗ…) | trung bình |
| 8 | **Ánh sáng/vật liệu chưa hoàn thiện:** phẳng, texture tường và nhựa đường kiểu thật gây nhiễu. Thay bằng màu phẳng + bevel | trung bình |

## 2. Spec bộ mesh Blender

**Phong cách:** khối thấp poly vát cạnh, mờ (không bóng), như đồ chơi, **không** viền đen, **không** texture ảnh thật. Một texture bảng màu dùng chung **256×256** (64 ô màu) cho mọi asset môi trường.

**Bảng màu chính:**

| Nhóm | Màu |
|---|---|
| Sân | nền #626F90 · mép #505D7C · vùng key #E69A54 · vạch #FFF1DB |
| Nhà | xanh #79A9BE · bạc hà #91B9A0 · be #DCC29D · trắng #EEE2D0 · mái #414F70 · viền #FFF0D8 · gỗ #AA7040 · gỗ tối #795034 |
| Cây cỏ / đất | cỏ #91CA43 / #79B638 · lá sáng #A5D84C · lá tối #639D32 · đất #B77B45 / #8F6040 · đá #9395A6 · lát đường #B8ACA2 |
| Điểm nhấn | kim loại #333D50 · bóng #F99A26 · vành rổ #DA5042 · kính đèn #FFD575 · hoa #F487B0 #F9D84C #FFF5E7 #A68ACF |

**Kích thước và ngân sách chính** (stud; tam giác tối đa):

| Món | Kích thước | Tris |
|---|---|---|
| Nhà (1 mesh, 4 biến thể màu) | 40 × 28 × 24 | 2,400 |
| Hiên / bậc / ống khói / hộp hoa cửa sổ | 30×8×11 · 9×4×2 · 3×3×7 · 6×2×2.5 | 480 / 100 / 120 / 160 |
| Sân + vạch + mép | 88 × 64 | ~470 |
| Rổ: cột có đệm + bảng + vành + lưới | cao 12, bảng 7×4.5 | ~640 (module riêng để đổi theo tầng rổ) |
| Giá bóng / ghế | 6×2.5×3.5 · 9×3.5×4 | 540 / 240 |
| Rào 12 stud (1 mesh, cột vuông + 2 thanh ngang) | 12 × 0.7 × 3 | 120 |
| Cổng vòm + bảng tên trống + bóng đèn | 16 × 3 × 12 | ~720 |
| Đèn cột | 2 × 2 × 9 | 200 |
| Cây to / nhỏ (4–6 khối lá vát tròn) | 12×12×18 · 8×8×12 | 480 / 300 |
| Bụi to / nhỏ, chậu hoa, cụm hoa, đá | — | 120 / 80 / 300 / 90 / 120 |

- **Mỗi plot khoảng 18k tam giác**, 8 plot khoảng 143k.
- Rào là phần tốn nhất (khoảng 5.4k mỗi plot): nếu cần tối ưu thì giản lược rào trước.
- **Rủi ro hiệu năng lớn nhất là 80 NPC động**, không phải nhà cửa.

**Quy tắc dựng:**
- **Bevel:**
  - góc nhà 0.3–0.5
  - mép mái 0.2–0.4
  - cột hiên 0.12–0.18
  - rào 0.08–0.15
  - khối lá cây 0.5–1.0 (1–2 segment)
- **Mái:** dày 0.8–1.2, chìa ra 1.5–2. Khung cửa sổ dày 0.4–0.6.
- **Cửa sổ:** đặc, không kính trong, không nội thất.
- **Cây:** cụm khối lập phương vát tròn, không phải hình cầu.
- **Gốc toạ độ:** mỗi asset đặt ở đáy-giữa, đã apply transform, cùng hướng trước.
- **Vật liệu trong Roblox:**
  - va chạm bằng hộp tàng hình đơn giản
  - asset trang trí: CanCollide / CanTouch / CanQuery = false
  - dùng chung MeshId/TextureID để Roblox tự instancing
  - không đặt PointLight cho mọi đèn
- **Nền:** nền cỏ của plot vẫn để là Part Roblox, không cần mesh.

**Ánh sáng đề xuất** (bắt đầu từ đây rồi chỉnh):
- **Lighting:**
  - LightingStyle Realistic, PrioritizeLightingQuality false
  - ClockTime 14, Brightness 2.2, ExposureCompensation 0.05
  - ShadowSoftness 0.4
  - Ambient (110,108,122), OutdoorAmbient (150,155,170)
  - EnvironmentDiffuse 0.6, EnvironmentSpecular 0.15
- **ColorCorrection:** contrast 0.07, saturation 0.08, tint (255,247,235).
- **Bloom:** intensity 0.12, size 24, threshold 1.8.
- **Atmosphere:** density 0.12, haze 0.3.

## 3. Bố cục plot

Hệ toạ độ theo tâm plot, **−Z quay về hub**.

| Thành phần | X | Z |
|---|---|---|
| Nhà / hiên / bậc | 0 | +48 / +30 / +24 |
| Sân 88×64 (lát viền 96×72) | 0 | −23 |
| Cột rổ / vành rổ (cao 10) | 0 | +10 / +4 |
| Cổng vòm / lối vào | 0 | −72 / −67 |
| Điểm spawn / điểm ném của người chơi | 0 | −63 / −45 |

**10 chỗ NPC đứng** (vòng cung quanh rổ, cách nhau 11–12 stud, **không có dấu trên sân**):

| Slot | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| (X, Z) | −34,−2 | −31,−13 | −25,−23 | −16,−30 | −5.5,−33 | 5.5,−33 | 16,−30 | 25,−23 | 31,−13 | 34,−2 |

**Trang trí:**
- cây to ở (±43, +45)
- ghế ở (+50.75, −19 / −37)
- giá bóng ở (−50.75, −22)
- đèn ở (±51, −56) và (±51, +18)
- chậu hoa ở cổng (±15, −67) và ở nhà (±30, +23)
- thùng gỗ ở (+25, +44), thùng tròn ở (−25, +44)
- 6 bụi cây

Giữ lối đi 5–6 stud ở hai bên sân. Cổng để mở, không chặn đường.

GPT còn khuyên báo trạng thái mở khoá slot qua **UI quản lý đội** thay vì vật trên sàn. Mình đã ẩn đĩa slot nhưng vẫn giữ bảng chữ và nút E nổi tại chỗ; nếu muốn bỏ hẳn thì chuyển vào UI.

## 4. Thứ tự sản xuất (GPT đề xuất, mình đồng ý)

1. **Định phong cách:** bảng màu 256 + **1 nhà hoàn chỉnh + sân + rổ cơ bản + 1 cây**, đặt vào Studio, chỉnh ánh sáng → duyệt.
2. **Bộ kit:** rào + cổng, ghế + giá bóng + đèn, cây/bụi, chậu hoa + lát nền.
3. **Ghép gameplay:** đặt 10 vị trí NPC mới, thử animation ném, quỹ đạo bóng, camera.
4. **Tối ưu:** đo 1 plot đầy đủ → nhân 8 plot → thử 80 NPC → biến thể màu nhà → đo trên mobile.

Lưu ý: GPT nói rõ các con số là đề xuất, chưa đo trên máy thật.
