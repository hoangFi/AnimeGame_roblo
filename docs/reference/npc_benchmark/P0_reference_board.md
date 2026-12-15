# P0 — Reference board cho 6 nhân vật benchmark

Spec chi tiết từng nhân vật nằm trong [benchmark_sheets.md](benchmark_sheets.md). Board này dùng để **chốt hướng nhìn** trước khi làm asset thật.

## 1. Concept GPT — 2 hướng

### A · "Sculpted" (bản đầu GPT vẽ)
![Concept A](concept_A_sculpted.png)

### B · "Blocky in-engine" (yêu cầu bám sát R15 blocky)
![Concept B](concept_B_blocky.png)

**Nhận xét (thẳng):**

- Cả 2 bản đều cho thấy **thang rarity bằng silhouette**, đúng mục tiêu:
  - Common là người thường.
  - Rare thay hẳn đầu (vịt).
  - Legendary có cánh và vòng gió.
  - Secret có mũ trùm, áo choàng rách và khói.
  - Divine có vương miện, hào quang và vòng mặt trời.
  - Che tên đi vẫn đoán được bậc.
- **A** trông "đắt" hơn, nhưng mặt là **đầu điêu khắc 3D** (mũi, má, cằm) và tay gần như có ngón.
  - Muốn làm như vậy, mỗi nhân vật cần 1 head mesh riêng, tức là quay về pipeline C (đắt).
  - Cũng sẽ lệch với đầu Roblox người chơi đang dùng.
- **B** đúng tỷ lệ R15 Block: tay khối, bàn tay khối, thân 2×2×1.
  - GPT vẫn vẽ mặt có mũi dù đã yêu cầu decal phẳng.
  - Khi làm thật, **mặt sẽ là decal 2D phẳng** giữ đúng *biểu cảm* như B (mắt to có highlight, lông mày rõ, miệng cười lệch). Ta không làm khối mũi.
- Những thứ **không lấy** từ concept:
  - Không phủ glow sáng toàn thân (Solarius). Glow chỉ dùng ở viền và hào quang.
  - Không dùng tia sét chiếm hết thân Void Walker. Thay bằng vài đường nứt emissive mảnh.
  - Cả hai thứ trên sẽ rối khi có 80 NPC trên map.
- **Đề xuất: lấy B làm target**, mặt chuyển thành decal 2D.

## 2. Rig R15 Block chuẩn đặt cạnh rig cũ, trên plot thật

Ảnh chụp trong Studio, Plot_1, ánh sáng game. Từ trái sang:
1. **R15 Buck** (chỉ có màu thân)
2. **OLD Buck**
3. **R15 Rookie** (chỉ có màu thân)
4. **OLD Rookie**

Cận cảnh:
![Rig compare close-up](rig_compare_closeup.jpg)

Khoảng cách gameplay (~30 stud):
![Rig compare gameplay](rig_compare_gameplay.jpg)

**Số đo** (script `tools/DevRigCompare.lua`):

| Rig | Số part | Chiều cao |
|---|---|---|
| OLD Street Rookie | 27 | 5.75 |
| OLD Old Man Buck | 28 | 5.41 |
| R15 (mỗi con) | 16 | 5.46 |

**Rút ra:**

- R15 trần (chưa áo, tóc, mặt) trông "trống", nhưng **ra chất Roblox ngay**: đầu bo tròn, vai liền khối, không hở khớp.
  - Rig cũ có áo, số áo và tóc nên nhìn "đủ" hơn, nhưng đầu hộp và tóc khối làm lộ chất demo.
  - Bản sắc của R15 phải đến từ Shirt/Pants, tóc mesh và decal mặt (P1/P3).
- Ở khoảng cách gameplay, **số áo và nét mặt gần như không đọc được**. Thứ đọc được là:
  - silhouette (tóc to, đầu vịt, cánh, hào quang)
  - mảng màu lớn
  - FX dưới chân
- → Ưu tiên ngân sách cho silhouette và mảng màu. Chi tiết nhỏ chỉ cần đẹp ở showcase/reveal.
- R15 thấp hơn rig cũ khoảng 0.3 stud. Vị trí tay cầm bóng sẽ lấy từ `RightGripAttachment` ở P1–P2, không dùng số cứng.
- Mỗi NPC có 16 part (rig cũ 27–28), trước khi thêm 3–6 accessory. Hiệu năng không tệ hơn.

> **Đã chốt (2026-11-28): hướng B.** P1 đã làm, xem [P1_base_rig.md](P1_base_rig.md).

## 3. Cần bạn chốt trước khi sang P1

1. **Hướng nhìn**: B (khuyến nghị, mặt decal 2D) hay A (đầu điêu khắc riêng, đắt hơn nhiều)?
2. **Chủ sở hữu asset**: tài khoản cá nhân hay group. Animation phải thuộc chủ experience; đổi chủ sau thì phải upload lại.
3. **Rig gốc**: R15 Block từ Rig Generator (khuyến nghị, đúng ảnh trên) hay body "Blocky" mẫu trong Avatar Resources (có đầu animatable/FACS, nặng hơn)?
4. **Nguồn mảnh hero** (đầu vịt, cánh, mũ trùm, vương miện, hào quang), chọn một:
   - tự/thuê model
   - Creator Store có license
   - để mình làm placeholder bằng Blender script trước, thay sau
