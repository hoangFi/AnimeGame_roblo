# Nhật ký art direction (GPT review)

Mỗi vòng: gửi ảnh chụp trong Studio cho ChatGPT (vai art director Roblox), nhận điểm + góp ý, sửa, rồi gửi lại.

## Điểm số

| Hạng mục | Vòng 1 | Vòng 2 |
|---|---|---|
| Plot | 5.5 | 7.0 |
| NPC | 4.0 | 6.5 |
| Cú ném & hiệu ứng | 5.0 | 6.5 |
| Map | 5.5 | 6.0 |
| **Trung bình** | **5.0** | **6.5** |

Vòng 3 đã sửa xong nhưng chưa gửi chấm lại.

## Vòng 1: góp ý chính

- **Slot trông như đồ debug.** Đổi thành vòng mỏng theo trạng thái; chỉ hiện điều kiện khi đến gần.
- **Sân quá sáng.** Đổi sang màu asphalt; thêm đạo cụ ở mép sân, không đặt giữa các NPC.
- **Nhà chưa ra chất "Broke Life".** Phóng to 15–20%, thêm ván gỗ, cửa sổ đóng ván, thùng carton, bóng đèn hiên.
- **NPC giống dummy.** Làm rig có khuỷu/gối, giày to, tóc nhiều khối, mặt nhiều biểu cảm. Rarity phân biệt bằng dáng người và phụ kiện, không dựa vào hào quang.
- **Chu kỳ ném.** Nhồi bóng → đảo bóng → gom → bật nhảy → giữ tay → về tư thế; kiểu ném theo rarity; âm thanh lệch pitch; LOD theo khoảng cách.
- **Đường cong cả quỹ đạo trông như debug.** Đổi sang vệt ngắn bám theo bóng (đã làm: vệt quỹ đạo mọc dần theo bóng).
- **Line 8 quả bóng.** Bảng màu, chất liệu, đường may, hạt, vệt bay → `Config/Basketballs.lua`. Ảnh tham khảo: [ball_lineup_v1.png](../ui/ball_lineup_v1.png).
- **Roster 12 nhân vật** theo 4 nhóm trong GDD → `Config/Characters.lua`.

## Vòng 2: 5 vấn đề còn lại (xếp theo ảnh hưởng)

1. **Nhân vật hiếm chưa đủ "hiếm"**, dáng người giống Common. *Đã làm một phần:* mắt phát sáng cho Raizen, Inferno, Void Walker, Solarius. *Còn lại:* dáng người riêng cho rarity cao, phụ kiện bay lơ lửng hoặc chuyển động, bóng riêng cho nhân vật.
2. **Sân vẫn sáng.** *Đã sửa:* asphalt #41464D, vạch kem, khu dưới rổ màu đất nung, vòng slot mỏng hơn, lòng slot cùng màu sân.
3. **Khoảnh khắc ghi điểm chưa đủ mạnh.** *Đã sửa:* vành rổ loé màu kết quả, hiệu ứng ghi điểm theo màu hào quang của nhân vật hiếm.
4. **Tư thế còn cứng, bóng che mặt.** *Đã sửa:* ném một tay bên phải, tay trái đỡ, khuỵu gối sâu, người xoay nhẹ, giữ cổ tay sau khi ném.
5. **Môi trường chưa ra chất khu phố.** *Đã sửa:* giảm tương phản vách caro. *Còn lại:* thêm chi tiết khu phố (biển báo, graffiti nhẹ, xe, hộp thư...).

## Ảnh theo từng vòng

- Trước khi sửa: `screenshots/v2_*.jpg`
- Sau vòng 1: `screenshots/v3_*.jpg` (plot, hàng nhân vật, nhồi bóng, ném, vệt quỹ đạo)
- Sau vòng 2: `screenshots/v4_*.jpg` (góc nhìn người chơi, nhồi bóng, ném một tay)
