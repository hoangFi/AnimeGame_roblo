# Cách làm hoạ tiết "ô vuông nhỏ" (stud) — hỏi GPT, 2026-11-29

Nguồn: ChatGPT, cuộc trò chuyện "Roblox Stud Texture Guide". Phần dưới là tóm tắt.

Ảnh đã gửi GPT:
- ảnh cận bạn gửi và 2 ảnh game tham khảo (`refs/`)
- tile hiện tại của mình (`assets/plotkit/_preview/stud_tiles.png`)
- render plot phase 1

GPT nói rõ: **không xác nhận được chính xác cách các game đó làm** chỉ từ ảnh chụp. Các con số dưới đây là đề xuất, chưa đo trên máy thật.

## 1. Các game đó (nhiều khả năng) làm thế nào

Họ dùng **texture lặp lại dùng chung, chiều sâu được "vẽ giả" vào ảnh**, không làm stud bằng hình khối. Ô vuông đều tăm tắp trên mặt lớn, hướng sáng giống nhau trên mọi bề mặt, đồ nhỏ cũng cùng hoạ tiết.

| Cách | Hợp không | Ghi chú |
|---|---|---|
| **MaterialVariant** (vật liệu tuỳ chỉnh trong MaterialService, ColorMap = tile) | **Tốt nhất, GPT khuyên dùng** | Gán được cho cả Part và MeshParts dựng từ Blender. Roblox tự lặp theo `StudsPerTile` |
| **Texture** trên Part (`StudsPerTileU/V`) | Tốt | Nền, sàn, tường dạng khối. Mỗi mặt 1 Texture |
| `MeshPart.TextureID` (UV) | Được | Chỉ dùng cho món cần đặt chi tiết chính xác: số áo, bảng hiệu, cửa sổ đóng ván |
| SurfaceAppearance | Tuỳ trường hợp | Nhân vật, asset đặc biệt |
| Bề mặt Studs cũ của Roblox | Không hợp | Hoạ tiết khác |
| **Bake riêng texture cho từng mesh** (cách mình đang làm) | **Không nên** | Tốn bộ nhớ, độ nét thấp (sân 1024px chỉ khoảng 8.5 px/stud), khoá hoạ tiết vào từng mesh |
| Làm stud bằng hình khối | Không cần | |

**Quy trình GPT đề xuất:**
1. **Blender chỉ lo hình khối.** Mỗi món tách theo nhóm vật liệu: tường / mái / gỗ / viền / cửa sổ…
2. Import vào Studio, gán **MaterialVariant** cho từng nhóm.
3. Texture UV riêng chỉ dành cho nhân vật và món "hero".

**Lưu ý của GPT:** phải **thử MaterialVariant trên MeshPart có bevel, mái nghiêng, khi xoay/scale** trước khi làm cả bộ. Cách Roblox chiếu vật liệu không giống box projection của Blender.

## 2. Spec tile chuẩn (một mẫu dùng chung cho cả game)

| Thông số | Giá trị |
|---|---|
| Kích thước xuất / vẽ | 256×256 (vẽ ở 1024 rồi thu nhỏ) |
| Lưới | 4×4 = 16 ô nhỏ, khoảng cách tâm 64px |
| Cạnh ô | 26px, khoảng **40%** khoảng cách |
| Bo góc | khoảng **15%** cạnh ô (4px) |
| Viền đổ bóng | 1.5–2px, mềm 0.5–0.8px (chỉ khử răng cưa, **không blur rộng**) |
| Bố trí | ô nổi / ô lõm xen kẽ kiểu caro |
| Nhiễu, normal map | không (để trống lúc đầu) |

**Đổ bóng theo hướng** (điểm mấu chốt): **không** vẽ 2 loại ô cùng một viền tối, vì trông như "nút in lên mặt phẳng".

| | Trên-trái | Dưới-phải | Giữa |
|---|---|---|---|
| **Ô nổi** | sáng (242) | tối (172) | 222 |
| **Ô lõm** | tối (130) | sáng (218) | 158 |
| **Nền** | — | — | 200 |

Ô nổi sáng hơn nền khoảng 11%, ô lõm tối hơn khoảng 21%. Cỏ có thể tăng tương phản, nhựa đường thì giảm.

**Mật độ trong Roblox** (chỉ dùng 3 mức):

| Mức | StudsPerTile | Khoảng cách ô | Áp cho |
|---|---|---|---|
| Lớn | **8** | 2 stud | cỏ, vách đất, sân |
| Vừa | **6** | 1.5 stud | vỉa hè, tường nhà, mái, tán cây |
| Nhỏ | **4** | 1 stud | sạp hàng, đồ nhỏ |

## 3. Nền caro lớn

- Ô caro **6×6 stud**, mỗi ô 3×3 ô nhỏ (cách 2 stud). Tile lặp **12×12 stud**, ảnh 512².
- Tông 2 đạt **85–90%** độ sáng tông 1, biên caro sắc, không có rãnh.
- **Gộp caro + ô nhỏ vào 1 ảnh** (vẽ tách lớp nhưng xuất chung).
- Dùng caro đậm cho cỏ, đất, lối đi hub. **Sân bóng thì 1 tông hoặc caro rất nhẹ** để nhân vật nổi bật.

**Màu gợi ý:**

| Bề mặt | Màu |
|---|---|
| Cỏ | #85D83A / #71BF31 |
| Đất vách | #96643D / #805533 |
| Sân | #586A88 / #505F7B |
| Vùng key | #E6A34E / #D59442 |
| Vỉa hè | #B9BEC7 / #A4AAB5 |
| Gỗ | #BC9059 / #A97D47 |

## 4. Bản hiện tại sai ở đâu (GPT chấm phần bề mặt khoảng 6/10)

1. **Ô nổi và ô lõm có viền giống nhau,** nên trông như nút in. Cần đổ bóng theo hướng như bảng trên.
2. **Màu xỉn, ngả bụi/pastel** so với mẫu: cỏ đang khoảng #89BD57, nên là #85D83A; sân #7181A1 nên là #586A88; mái và lá cũng cần đậm hơn.
3. **Mật độ không thống nhất** giữa các tile. Cần một lưới chuẩn chung.
4. **Mọi thứ đều nhiều hoạ tiết như nhau,** mất thứ bậc. Nên giảm tương phản trên sân khoảng 25–35% so với cỏ và vách.
5. **Bake làm giảm độ nét** (8.5 px/stud trên sân). Tile 256px lặp 8 stud cho khoảng 26 px mỗi ô.
6. **Phép nhân màu làm tối:** nền xám 200 nhân màu thì tối đi khoảng 22%, và phép nhân không tạo được màu sáng hơn màu gốc. Nên xuất sẵn texture đã có màu (sáng/tối có dấu), hoặc bù sáng khi tint.
7. **Cây:** khối lá bo tròn tranh nhau với hoạ tiết. Nên dùng khối chunky sắc hơn, ít bevel lớn.
8. **Blender:** dùng View Transform Standard, không bake ánh sáng vào texture. Phần này mình đã làm đúng.

## 5. Ánh sáng gợi ý (kiểu simulator, khác lần trước)

- **Lighting:**
  - LightingStyle **Soft**
  - Brightness 2, ClockTime 13.5
  - Ambient (140,140,140), OutdoorAmbient (170,170,170)
  - ShadowSoftness 0.25
  - EnvironmentDiffuseScale 0.3, EnvironmentSpecularScale 0.15
  - Exposure 0
- **ColorCorrection:** contrast 0.05, saturation 0.10. **Bloom:** 0.15 / 24 / 1.8.
- **Tránh:** depth of field, haze dày, bloom mạnh.

## 6. Mình thấy gì / đề xuất làm tiếp

**Đồng ý với GPT** về đổ bóng theo hướng, màu đậm hơn, mật độ chuẩn và giảm tương phản trên sân. Đây đúng là chỗ yếu khi so với ảnh bạn gửi.

**Chuyển sang MaterialVariant** là thay đổi quy trình lớn, có lợi rõ: nét hơn, nhẹ hơn, dùng chung. Đổi lại cần 3 điều:
- Tách mỗi món Blender thành nhiều mesh theo vật liệu.
- **Import MeshPart vào Studio.** Thao tác này tạo asset trên tài khoản Roblox, tức là upload.
- **Thử cách Roblox chiếu vật liệu lên mesh nghiêng/bevel** trước khi làm cả bộ.

**Thứ tự an toàn:**
1. Viết lại bộ tạo tile theo spec. Cả hai hướng (bake hay MaterialVariant) đều cần bước này.
2. Bake lại để xem nhanh.
3. Dựng một **bảng thử 4 ô** trong Studio (bake hiện tại / MaterialVariant / Texture / giảm tương phản) trên một khối bevel của Blender, rồi so ở khoảng cách camera thật.
4. Chọn một quy trình rồi mới làm tiếp phase 2.
