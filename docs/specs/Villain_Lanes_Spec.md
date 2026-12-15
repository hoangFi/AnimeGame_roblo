# Lane phản diện (thay hình nộm / bóng rổ) — bản nháp

Owner chốt ngày 2026-12-11. Các con số đánh dấu *nháp* chưa cân bằng.

## Ý chính
- Plot có **10 lane** (= 10 slot). **Mỗi lane gắn cố định với 1 bộ anime**, xếp theo thứ tự 01→10 trong [themes.md](../reference/anime_stations/themes.md):
  Dragon Ball, Naruto, One Piece, Demon Slayer, Jujutsu Kaisen, Bleach, My Hero Academia, One Punch Man, Kuroko, Solo Leveling.
- Trên mỗi lane, NPC (Baller) đánh **phản diện của bộ anime đó** thay cho người rơm. Phản diện **không đánh lại**. NPC càng mạnh thì hạ càng nhanh, nên farm càng nhanh.
- Mỗi anime có **5 phản diện, cấp 1→5**, từ lính thường lên tới boss. Mỗi lane **tự lên cấp riêng**.
- Lane mở lần lượt. Mở lane N+1 = mở bộ anime tiếp theo, cần đủ **số phản diện đã hạ + tiền**.

## Lên cấp trong một lane
| Cấp | Phải hạ để lên cấp tiếp |
|---|---|
| 1 (lính) | 25 |
| 2 | 20 |
| 3 | 15 |
| 4 | 10 |
| 5 (boss) | 5 |

Hạ đủ 5 boss là lane đã "qua" (75 lần hạ). Sau đó lane ở lại boss cấp 5 để farm tiền cao nhất. Rebirth, nếu làm, để sau.

## Máu và tiền (*nháp*)
- Máu phản diện = `Base × AnimeMult^(anime-1) × TierMult[tier]`, với TierMult ≈ {1, 2.5, 6, 15, 40}.
  Cấp cao ít lần hạ hơn nhưng máu tăng mạnh, nên mỗi cấp tốn thời gian ngang hoặc lâu hơn cấp trước.
- Mỗi đòn của NPC gây sát thương = sức mạnh NPC (theo độ hiếm và cấp). Thời gian hạ = máu ÷ sát thương mỗi giây.
- Tiền rơi khi hạ tỷ lệ với máu. Có thể cộng thêm tiền nhỏ mỗi đòn để thanh tiền không đứng yên.
- Các kết quả kiểu Bad/Good/Great của ShotResults đổi thành độ mạnh của đòn (sát thương ×).

## Mở lane tiếp theo
- Hiện tại: `Config/Slots.lua` = Shots + Cash.
- Đề xuất: `Kills` thay cho `Shots`. Điều kiện mở lane N+1 = **lane N đã hạ boss ít nhất 1 lần** (qua 75 lần hạ) + tiền theo bảng Cash hiện có.
- Bảng leaderstats: `Shots` → `Kills`, `Makes` bỏ hoặc đổi thành `Bosses`.

## Danh sách phản diện (nháp, 2026-12-11)
Tên parody, chỉ phần đầu mỗi bộ. Không trùng nhân vật đã là NPC chơi được (vd Frezza 106, Ruy 123, Sukuno 129, Aizo 136, Boroz 147).

| Lane | Anime | Cấp 1 (lính) | Cấp 2 | Cấp 3 | Cấp 4 | Cấp 5 (boss) |
|---|---|---|---|---|---|---|
| 01 | Dragon Ball | Saibo (mầm xanh) | Alien Soldier (lính giáp) | Ginyo (đội trưởng sừng tím) | Sello (bọ xanh đốm) | Majin Bo (béo hồng) |
| 02 | Naruto | Rogue Ninja | Sound Ninja | Zabuzo (kiếm lớn, khăn che miệng) | Kisamo (da xanh cá mập) | Orochimara (rắn, da trắng) |
| 03 | One Piece | Marine Grunt | Buggo (chú hề) | Kurro (quản gia, móng mèo) | Arlang (người cá mũi cưa) | Crocodyle (móc vàng, áo lông) |
| 04 | Demon Slayer | Lesser Demon | Hand Demon (nhiều tay) | Drum Demon (trống trên người) | Enmo (quỷ giấc mơ) | Akazo (hình xăm xanh) |
| 05 | Jujutsu Kaisen | Cursed Spirit (cấp 4) | Hanamo (nguyền hồn cây) | Jogu (đầu núi lửa) | Mahitu (mặt khâu vá) | Getou (nhà sư) |
| 06 | Bleach | Hollow | Menos (khổng lồ áo đen) | Grimmjo (tóc xanh) | Ulquioro (cánh đen) | Starrke (Espada số 1) |
| 07 | My Hero Academia | Nomu Grunt | Stayn (sát thủ anh hùng) | Dabbi (da cháy, lửa xanh) | Shigaro (bàn tay trên mặt) | All For None (mặt nạ) |
| 08 | One Punch Man | Crabby (quái cua) | Vaccino Man | Sea King (vua biển sâu) | Garro (thợ săn anh hùng) | Orochy (vua quái vật) |
| 09 | Kuroko | Street Baller | Hanamio (chơi xấu) | Haizako (tóc xám) | Murasako (khổng lồ tím) | Akashe (mắt hai màu) |
| 10 | Solo Leveling | Goblin | Kasako (rắn nọc xanh) | Cerbero (chó 3 đầu) | Barukka (yêu tinh băng) | Ant King (vua kiến) |

Ghi chú:
- Kuroko là bộ thể thao, không có phản diện thật, nên dùng **đối thủ** (đội chơi xấu, Thế hệ kỳ tích).
- Solo Leveling có Igrys là NPC chơi được, nên không đưa Igris vào danh sách. Vua kiến là boss, không có cánh bay rời.
- Cấp 1–2 có thể dùng chung một dáng người và đổi màu/mặt. Quái không có dáng người (Saibo, Cerbero, Sea King, Ant King...) cần mesh riêng, nên làm sau.

## Phản diện mỗi anime
- Tên parody, không biểu tượng chính thức (cùng quy tắc với các NPC).
- 5 con mỗi bộ: cấp 1–2 là lính, có thể dùng chung một dáng và đổi màu/mặt. Cấp 3–4 là phản diện phụ. Cấp 5 là boss, to hơn, có thanh máu.
- Dựng R6 theo pipeline NPC hiện có. Dragon Ball đã có Frezza R6 (assets/exports/Anime_R6/Frezza).
- Ảnh mẫu owner gửi (lính giáp tím hồng, con tím có râu) là kiểu cấp 1–2. **Chỉ dùng làm mẫu phong cách**: vẽ lại qua GPT và dựng mới, không lấy mesh/texture của game khác.

## Giữ / bỏ
- Bỏ người rơm (TrainingDummy). Hình nộm 01 trong Blender (assets/exports/AnimeDummies/Namek) có thể dùng làm mục tiêu hướng dẫn hoặc bỏ.
- Giữ: hiệu ứng trúng đòn, số sát thương, xu văng ra (CombatVisualizer), cách NPC chạy/lướt/bắn khí tới mục tiêu.
- Tuyển Baller: hạ phản diện có cơ hội rơi thẻ tuyển (thay cho "cú ném trúng → 20% tuyển").

## Chưa chốt
- Bảng máu/tiền cụ thể cho 10 anime.
- Hoop tier (nâng rổ) đổi thành gì: vũ khí, võ đường, hay bỏ.
- Danh sách 5 phản diện cụ thể cho từng anime.
