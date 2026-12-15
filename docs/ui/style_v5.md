# UI style v5 — "premium simulator" (2026-12-04)

Chủ game gửi ảnh tham khảo UI của các game simulator top Roblox. Ta lấy **quy tắc phong cách chung của thể loại**,
không chép icon, hoa văn, logo hay bố cục y hệt của game nào. Mọi art tự vẽ (GPT) theo chủ đề bóng rổ.

## HUD
- Nút = icon minh hoạ to, bóng bẩy, viền đen dày. Có 2 kiểu:
  - ô vuông màu, icon "lòi" ra khỏi mép ô, nhãn chữ trắng viền đen ở dưới (Shop, Ballers...);
  - icon trơn không ô (túi, cuộn giấy nhiệm vụ, vương miện VIP, cỏ may mắn kèm "+0%").
- Badge đỏ tròn (số / "!"), đồng hồ nhỏ dưới icon quà.
- Tiền: icon + số trắng viền đen, không có hộp nền (đã chốt từ v3).
- Concept: `hud_gpt_concept_v4.png`.

## Bảng menu
- Khung: chữ nhật bo góc trắng, viền navy đậm khoảng 5 px, đổ bóng mềm.
- Nền trong: xám rất nhạt, hoa văn lặp mờ (quả bóng rổ nhỏ + ngôi sao).
- Tiêu đề NẰM NGOÀI khung, góc trái trên: icon minh hoạ to đè lên góc khung + chữ trắng to viền đen có dấu "!" ("Ballers!", "Shop!").
- Nút đóng: ô vuông đỏ-hồng, X trắng, viền đen, đè lên mép phải trên.
- Thanh tab dọc bên trái: viên thuốc trắng viền đen tách rời, icon tab xếp dọc. Tab chưa mở thì xám + ổ khoá. Có badge đỏ.
- Thanh trên: viên thuốc chứa icon sắp xếp / lưới / thùng rác, ô tìm kiếm viên thuốc.
- Ô vật phẩm: chân dung trên vệt màu loang theo độ hiếm, sao nhỏ ở góc trái (bậc), "x2" ở góc phải, ruy băng "ON COURT".
- Tooltip khi rê chuột: thẻ trắng viền đen, tên, độ hiếm, chỉ số, nút.
- Shop: các thẻ có nền gradient rực + lấp lánh. Hình vật phẩm to bên trái; tiêu đề trắng viền đen; mô tả vàng hoặc trắng.
  Nút giá xanh lá to (icon Robux + số). Tiêu đề mục kiểu "★ Favorites ★". Thẻ pass xếp lưới 2–3 cột, mỗi thẻ một màu.

## Chữ
- FredokaOne (tiêu đề, số, nút), viền đen dày (UIStroke 2.5–4).
- Màu bậc độ hiếm: xám / xanh lá / xanh dương / tím / vàng / đỏ.
