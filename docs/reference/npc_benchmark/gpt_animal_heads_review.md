# GPT đánh giá 13 NPC đầu thú (2026-12-02)

Ảnh gửi: `animal_batch_front.png`, `gorilla_v1_head.png`. Chủ game: "khỉ đột phải nhìn ra con khỉ đột, không phải lai người".

## Chẩn đoán chung
Công thức hiện tại "đầu người + tai/mõm thú + texture = động vật" làm ra **người cosplay động vật**. Vấn đề nằm ở silhouette, không phải texture.
Đề xuất: giữ thân R15, nhưng **đầu động vật dùng mesh riêng theo archetype**, các khối hòa liền (không dán):
- A Rounded (gấu trúc, hamster, thỏ) · B Mammal muzzle (mèo, chó, cáo, kangaroo) · C Bird (vịt, cánh cụt)
- D Long snout / aquatic (cá sấu, rồng, cá mập) · E Primate (khỉ đột)
Chung: rộng đầu 1.15–1.45, bevel 0.08–0.16, 500–1200 tris/đầu, lông là mảng màu phẳng, mắt/miệng 2D, hình khối giải phẫu 3D.
Bài test: render đầu toàn xám, tắt texture, nhìn 3/4 vẫn nhận ra loài.

## Khỉ đột (3/10) — dựng lại
Lỗi: đầu trụ đều; gờ mày mỏng như lưỡi trai; mõm elip như mặt nạ; hàm yếu; mắt kiểu người.
Khối (kích thước đầy đủ X,Y,Z — tâm theo toạ độ Roblox, tâm đầu (0,1.6,0), -Z trước):

| Bộ phận | Size | Tâm |
|---|---|---|
| Hộp sọ | 1.28, 1.24, 1.16 | 0, 1.64, 0.04 |
| Vòm đỉnh | 0.82, 0.40, 0.92 | 0, 2.10, 0.09 |
| Hàm dưới | 1.20, 0.50, 0.94 | 0, 1.26, -0.15 |
| Vùng mặt không lông | 0.98, 0.88, 0.22 | 0, 1.60, -0.49 |
| Gờ mày (mỗi bên) | 0.49, 0.15, 0.23 | ±0.25, 1.86, -0.51 |
| Mõm (thang bo cạnh) | 0.86, 0.44, 0.42 | 0, 1.36, -0.49 |
| Mũi | 0.38, 0.21, 0.18 | 0, 1.56, -0.71 |
| Tai | 0.17, 0.24, 0.16 | ±0.62, 1.64, 0.04 |

Màu: lông #292B30, lông sáng #383A40, da mặt #55565D, da mũi #42434A, chi tiết tối #202126, mắt hổ phách #A77C42.
Mặt: mắt ngang hẹp 0.17×0.09, cách 0.46, nằm sâu dưới gờ mày; 2 lỗ mũi rộng 0.11×0.065; miệng rộng 0.58–0.68.

## 12 con còn lại
- Vịt 7/10: mỏ rộng dày hơn, bỏ chân mày người, bo má.
- Mèo 5/10: như người đeo tai mèo → mõm ngắn, mũi tam giác, 2 bầu ria, má rộng.
- Chó 6.5/10: mõm nhô thêm 0.25–0.35, sống mõm liền mặt, mũi đen to hơn.
- Hamster 6/10: má như miếng dán → nửa dưới sọ rộng 15–20%, má nhập silhouette.
- Gấu trúc 8/10: giữ; mõm nhô rất nhẹ, tách mảng đen quanh mắt khỏi con mắt.
- Cánh cụt 7.5/10: mỏ nhô hơn, hình tam giác bo cạnh.
- Thỏ 6/10: như người đội tai thỏ → má tròn, mõm chữ W, răng cửa, trán nhỏ lại, tai dày hơn.
- Cáo 5/10: đầu dạng nêm, mõm dài thuôn nhô 0.3–0.4, má bè, mảng trắng theo mõm.
- Kangaroo 4.5/10: đầu thuôn dài, mõm dài chúc xuống, tai hướng ra hai bên.
- Cá sấu 4/10: thay mesh: mõm rộng dẹt nhô 0.45–0.65, mắt cao trên gờ, răng dọc hàm.
- Cá mập 4/10: đầu nêm bo tròn, mũi nhô trước, hàm dưới trắng, miệng rộng, 3 khe mang mỗi bên.
- Rồng 5/10: mõm bò sát, gờ mắt, 2 sừng lớn hướng ra sau, gai dọc gáy.

Thứ tự sửa: khỉ đột → cá sấu → cá mập → kangaroo → cáo → rồng → mèo → hamster → thỏ → chó → vịt → cánh cụt → gấu trúc.

## Lần 2 (khỉ đột V3, chủ game muốn "con khỉ đột thật cả người", tham khảo 1 ảnh khỉ đột mod Minecraft)
GPT: đầu V2 đã tiến bộ nhưng toàn thân vẫn là "người Roblox đeo mặt nạ khỉ đột". Làm Roblox Gorilla Mascot: giải phẫu/tỷ lệ khỉ đột, khối bo cạnh Roblox, vẫn rig R15.
- Size khúc (X×Y×Z): UpperTorso 2.65×1.65×1.65 (ngực to, vai bè, gù); LowerTorso 1.65×0.75×1.20; UpperArm 0.95×1.30×1.05; LowerArm 1.05×1.40×1.10; Hand 0.95×0.65×1.00; UpperLeg 0.80×0.80×0.85; LowerLeg 0.65×0.75×0.70; Foot 0.75×0.40×1.00; Head 1.15×1.15×1.35. Tay ~1.7 lần chân, nắm tay xuống gần mắt cá.
- Dáng gù: UpperTorso nghiêng trước 12–18°, đầu (0, 0.65, -0.65) so với tâm UpperTorso, đỉnh đầu chỉ cao hơn vai 0.4–0.5, gần như không cổ.
- Bỏ áo đấu: để trần ngực (mảng ngực sáng ~1.85×1.20), quần đùi + băng cổ tay màu đội.
- Màu: lông #34363B, lông vai/lưng #494C52, mặt #96999D, ngực #B5B6B3, lòng bàn tay/chân #777B80, chi tiết mặt #242629.
- Đầu: 2 gờ mày riêng 0.40×0.17×0.24, mõm 0.78×0.40×0.42 nhô 0.22–0.28, hàm rộng 0.90 cao 0.30, mũi 0.34×0.18×0.15, mặt sáng #96999D.
Đã làm: cast_generic.gorilla_body (mỗi khúc R15 = 1 khối liền smooth-union, thân trên nghiêng 15°, mảng ngực là lớp mỏng mép elip), đầu V3 hạ thấp 0.32 + nhô trước 0.42. Ảnh: gorilla_v3_body.png.

## Lần 3 (khỉ đột khối hộp có núm, 2026-12-02)
Chủ game gửi 2 ảnh khỉ đột Roblox khối hộp có núm → làm theo phong cách đó. Chủ game: "khỉ đột gù vì cả thân chúi trước + tay chống đất, không phải kéo dài tay; khỉ đột rất cơ bắp".
GPT: UpperTorso chúi 30–35°, vai cao hơn hông ~1, đầu nhô trước ~1; tay 1.4–1.5× chân, cẳng tay to hơn bắp tay; nắm tay chống trước vai 0.35–0.5, rộng 0.75–0.9 mỗi bên; gối co 28–38°; cơ: deltoid, cơ thang/bướu gáy, ngực, bắp tay, cẳng tay phình, mông. **Dựng mesh ở tư thế đứng, dáng chống tay do animation idle** (dựng sẵn dáng chống tay sẽ xoay xấu khi ném).
Đã làm: cast_generic gorilla_body V6 (khối có núm, cơ bắp), clip BallerAnims.IdleGorilla (crouch 0.45, waistPitch 0.7, arm 0.91, head -0.8), gán qua BallerAssets.CastIdle → look.idle → attribute IdleClip. Mô phỏng: tools/art/pose_preview.py. Ảnh: gorilla_v6.png. Chưa thử trong Studio (dấu góc có thể cần đảo).
