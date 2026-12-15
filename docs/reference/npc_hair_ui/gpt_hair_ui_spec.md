# Tóc NPC + giao diện: tư vấn GPT (2026-11-29)

**Bối cảnh:** chủ game thấy cutscene đã ổn, còn 2 điểm yếu:
1. **Tóc NPC** tự làm nhìn như "mũ bảo hiểm gắn thêm mấy cái gai", trong khi tóc Roblox trên avatar trông bình thường và đẹp.
2. **Nút UI** còn thô.

Ảnh tham khảo nằm trong `refs/`:
- `ours_rookie_front.png`, `ours_rookie_back.png`: NPC hiện tại của mình
- `ref_anime_npcs_*.webp`: NPC của các game anime RNG
- `ours_hud_now.jpg`: HUD hiện tại

Đã hỏi 2 cuộc trò chuyện ChatGPT riêng. Dưới đây là phần tóm tắt dùng được ngay.

---

## A. Tóc NPC

### Chẩn đoán (đúng với tóc `hair_cap` trong `tools/art/build_cast.py`)
- Khối nền bán cầu chiếm quá nhiều diện tích, nên nhìn như mũ bảo hiểm.
- Lọn tóc quá nhỏ so với khối nền, trông như vật thể **dán lên bề mặt** chứ không phải **mọc ra** từ chân tóc.
- Sau đầu trơn, không có lớp.
- Không có hướng chung của mái tóc (vuốt sang bên, vuốt ngược, xõa trán).
- **Phải đổi cách sinh hình**, không phải chỉ tăng polygon hay texture.

### Catalog hay tự làm
| | Catalog / UGC (`HumanoidDescription.HairAccessory` = asset ID) | Tự làm trong Blender (rigid accessory) |
|---|---|---|
| Chất lượng ngay | cao | phụ thuộc generator |
| Tốc độ | rất nhanh | chậm lúc đầu, nhanh khi đã có thư viện |
| Đồng bộ art style | khó | tốt |
| Đổi màu | hạn chế | tuỳ ý (`MeshPart.Color`) |
| Bản quyền | trang bị bằng ID: được. **Tải mesh về rồi upload lại: không được** | thấp (thiết kế gốc) |

GPT khuyên: **dùng catalog để thử nhanh, bản chính thì tự xây thư viện tóc riêng**. Pipeline của mình đã hỗ trợ `look.hair` bằng ID, nên cách catalog thử được ngay.

### Công thức "layered tapered hair locks" (thay cho cầu + gai)
- **Hair cap mỏng, bám sát đầu:**
  - dày 0.025–0.055 stud, nhô 0.06–0.10 ở đỉnh
  - 20–24 segment × 5–7 ring, khoảng 150–300 tam giác
  - đường chân tóc không đều (trán cao, thái dương thấp, sau gáy kéo xuống)
  - phần cap lộ ra dưới 25% diện tích tóc nhìn thấy
- **Lọn tóc = mesh quét dọc đường cong Bézier bậc 3** (P0 chân tóc chìm trong cap, P1 hướng mọc gần tiếp tuyến với da đầu, P2 hướng uốn, P3 ngọn):
  - tiết diện elip hoặc giọt nước có sống giữa (không dùng hình nón)
  - xoắn 10–35°
  - độ thuôn `r(t) = r0·(1−t)^0.85·(0.85 + 0.55·sin(πt))`: hơi phình sau chân rồi thuôn mạnh

  | | Lọn chính | Lọn phụ |
  |---|---|---|
  | Dài | 0.45–0.95 stud | 0.18–0.45 |
  | Nửa rộng | 0.10–0.23 | 0.06–0.12 |
  | Dày / rộng | 0.45–0.65 | 0.40–0.60 |
  | Ring × đỉnh | 6–8 × 6–8 | 4–5 × 5–6 |
  | Chìm vào cap | 0.03–0.08 | 0.02–0.04 |

- **Số lọn:** 6–10 chính, 5–12 phụ, 0–3 điểm nhấn (tổng khoảng 15–22). Không cần dựng từng sợi.
- **Trường hướng tóc (flow field)**, không random tự do:
  - các lọn cạnh nhau cùng hướng và chồng lên nhau 20–35% bề rộng
  - lọn chính che phần lớn cap
  - ngọn tóc không cùng độ cao
  - biến thiên: dài ±15%, rộng ±10%, hướng ±8–12°
  - **sau đầu có 3–5 lọn lớn**
- **Shading:** smooth (thân vẫn blocky, chính sự tương phản này tạo chất "catalog"). Không subdivision, không flat, không outline. Roughness 0.65–0.8.
- **Texture xám 256 px dùng chung cho cả thư viện:**
  - U chạy vòng quanh tiết diện, V chạy từ chân đến ngọn
  - độ sáng: chân 45–65%, thân 80–90%, highlight 95–100%, ngọn 75–90%
  - màu do `MeshPart.Color` nhân vào
- **Ngân sách tam giác:** tóc Common khoảng 400–800, Legendary+ khoảng 800–1,600 (giới hạn accessory của Roblox là 4,000). 80 NPC × khoảng 1,000 = khoảng 80k tam giác.
- **Khớp đầu:**
  - đo `Head.Size` và `HairAttachment` thật của rig
  - kích thước tóc gợi ý (đầu rộng 2 stud): buzz 2.04×0.55×1.04 … anime spikes 2.5×1.55×1.55
  - export FBX với `FBX_SCALE_UNITS`, kiểm tra bằng khối 1×1×1
- **Nghiệm thu:**
  - nhìn thẳng thấy bất đối xứng
  - nhìn sau thấy rõ các lớp
  - tắt texture vẫn ra hình tóc
  - còn khoảng 100 px trên màn hình vẫn nhận ra kiểu tóc

### Hệ thống 100 NPC dùng chung thân
- **20 kiểu tóc:**
  - A, streetwear: H01 Buzz, H02 Crew, H03 Side Swept (thay cho Street Rookie), H04 Messy Crop, H05 High-top Fade, H06 Afro, H07 Cornrows, H08 Twists
  - B, phong cách: H09 Slick Back, H10 Quiff, H11 Curtains, H12 Top Knot, H13 Mullet, H14 Two-tone
  - C, anime gốc: H15 Frost Wolf, H16 Thunder Spike, H17 Shadow Fang, H18 Flame Crown, H19 Solar Burst, H20 Celestial
  - Afro, cornrows và twists cần generator riêng.
- **18 màu tóc** chia 3 nhóm:
  - tự nhiên: 211D20, 363037, 493024, 75482C, AD7742, D4B36B, B65429, 807065
  - cá tính: CED4DF, EEE8D8, B62C43, 315ACB, 8052C1, 59BCA4
  - signature: FFC34D, A1DFFF, 533D96, F5F5FF
- **Phụ kiện:**
  - **mesh:** băng đô (3), mũ lưỡi trai (2), beanie, kính thể thao (2), kính râm (2), khuyên tai, dây chuyền (3), hood, khăn cổ, halo/vương miện
  - **vẽ lên texture thay vì mesh:** băng cổ tay, ống tay, băng gối, găng, giày
- **Trang phục:**
  - 12 template Shirt/Pants (585×559) sinh bằng Pillow theo lớp: nền vải, panel, viền, cổ, logo, số, shading, hoạ tiết
  - mỗi Baller có bộ nhận diện **cố định**
- **Tăng dần theo độ hiếm:**
  - Common: tóc tự nhiên, ≤ 1 phụ kiện, không aura
  - … tới Legendary: silhouette tóc riêng, aura vừa
  - Mythic: tóc nguyên tố
  - Divine: silhouette độc nhất, halo
  - **Không phóng to thân** để giữ animation dùng chung.
- **Thứ tự làm:**
  1. generator một lọn tóc
  2. cap + flow field, ra Street Rookie V2 (tóc vuốt bên #493024, 5 lọn mái + 4 lọn đỉnh + 2–3 lọn mỗi bên + 3–4 lọn sau gáy, khoảng 750–1,000 tam giác)
  3. thêm 3 kiểu (Side Swept, Messy Crop, Anime Spike)
  4. texture chung
  5. mở rộng lên 20 kiểu
  6. thư viện mặt / trang phục / phụ kiện
  7. BallerFactory
  8. stress test 80 NPC

---

## B. Giao diện (HUD + nút)

### Chẩn đoán
Nút BALLERS, SHOOT và thanh timing là 3 thứ code riêng lẻ, chưa thành một bộ:
- viền mỏng, màu phẳng, không có gradient hay highlight
- không có icon
- thanh timing trông như công cụ debug
- không phân cấp thao tác chính / phụ
- thiếu micro-animation

### Bố cục (tham chiếu PC 1920×1080 · mobile ngang 844×390)
| Thành phần | PC | Mobile | Vị trí |
|---|---|---|---|
| Tiền + thu nhập/giây | 268×94 | 174×60 | trái trên `(0,16,0,12)` |
| Menu trái: Ballers, Shop, Index, Upgrades, Rebirth, Daily | 88×88, 2 cột, khe 12 | 54×54, 1 cột, khe 9 | trái giữa |
| SHOOT | 144×144 | 84×84 | phải dưới, trên nút Jump khi ở mobile |
| Thanh timing | 44×300 | 28×156 | `fromScale(0.60, 0.46)` |
| Cấp rổ | 260×42 | 170×28 | giữa trên |
| Thông báo (toast) | 340×68 | 230×44 | giữa trên |
| Settings / Close | 48 | vùng bấm ≥ 44 | |

- **Kích thước nút:** dùng Offset + `UIScale` = clamp(min(W/1600, H/900), 0.62, 1.15). Vị trí dùng Scale.
- **Safe area:** `ScreenInsets = CoreUISafeInsets`.
- Thanh 8 Baller ở mép dưới (như mockup cũ) **không đưa vào HUD**, để trong Inventory.

### Công thức nút simulator (88×88)
- **Các lớp, từ dưới lên:**
  - bóng cứng lệch xuống 5 px
  - viền ngoài 3–4 px `#172033`
  - bo góc 16
  - gradient dọc 90°
  - viền trong 1.5–2 px màu sáng
  - gloss (PNG) phủ 35–40% chiều cao, độ mờ 18–25%
  - icon 62×62 đặt lệch lên 6 px
  - chữ FredokaOne 20–22, `UIStroke` 2.5–3
  - badge 24–26 lồi ra ở góc trên phải
- **Bảng màu** (trên / dưới / bóng / highlight):

  | Màu | Dùng cho | Trên | Dưới | Bóng | Highlight |
  |---|---|---|---|---|---|
  | Xanh lá | tiền, mua, nâng cấp | A4F45B | 32B52D | 176322 | D2FF9C |
  | Xanh dương | Ballers, Index | 62DCFF | 1972DF | 153F87 | ABEBFF |
  | Cam | Shop, Shoot | FFD05B | FF7919 | A63D10 | FFF0A1 |
  | Tím | Rebirth | DA9BFF | 8436DC | 49208B | F0CCFF |
  | Đỏ | Close, Sell | FF8585 | E8323D | 8D1928 | FFBFC1 |
  | Vàng | thưởng, Legendary | FFF18A | EAA41A | 926018 | FFF9C8 |

- **Cấu trúc:** `Button` gồm `Visual` (có `UIScale`) chứa Shadow, Face (Gradient + InnerBorder + Gloss), Icon, Label và Badge.
  - Animation tween `Visual.UIScale`, không tween Size của nút (hitbox giữ nguyên).
  - Khoảng 70% dựng bằng UI có sẵn (UIGradient/UIStroke/UICorner), 30% là PNG (gloss, icon, glow, ribbon).
  - 9-slice: ảnh 256, `SliceCenter (48,48,208,208)`, `SliceScale` 0.5.

### Thanh timing + SHOOT
- **Kích thước thanh:** vỏ 44×300, viền 4, track lõm 26×282, con trượt 56×12 viền 3, bo góc 20.
- **Hiển thị:** thanh chỉ hiện khi đang chuẩn bị ném. Chữ kết quả hiện 0.6–0.9 giây kèm co giãn nhẹ (squash-and-stretch), có lấp lánh nếu Perfect.
- **SHOOT có 3 trạng thái:** sẵn sàng / đang canh / đang hồi.

### Hiệu ứng
- **Nút:**

  | Trạng thái | Scale | Thời gian | Easing |
  |---|---|---|---|
  | Hover | 1.06 | 0.12 | Quad Out |
  | Nhấn | 0.92 | 0.065 | |
  | Thả | 1.0 | 0.18 | Back Out |
  | Nhắc chú ý | 1↔1.06 | 0.65 | Sine |

- **Tiền:**
  - nảy 1→1.10→1, số chạy trong 0.25–0.4 giây
  - chữ "+$" bay lên 36–48 px rồi mờ dần trong 0.6 giây
  - **gom cập nhật 0.25–0.5 giây** vì có nhiều NPC cùng kiếm tiền
- **Panel:**
  - mở: 0.85→1, 0.24 giây, Back Out
  - đóng: →0.9, 0.15 giây, Quad In
  - nền tối 45% + blur 10
- **Có thể mua:** viền nhấp nháy nhẹ hoặc sparkle mỗi 2–3 giây. Không để mọi nút pulse cùng lúc.

### Inventory / Shop
- **Panel:**
  - PC 880–1100 × 640–780, header 72, viền 4, bo góc 22, padding 20
  - lưới 5 cột (mobile 3–4), khe 12–16, thẻ tỉ lệ 0.78–0.85
  - dùng `ScrollingFrame` + `UIGridLayout`, tính CellSize theo bề rộng
- **Màu rarity** (sáng / chính / tối):

  | Rarity | Sáng | Chính | Tối |
  |---|---|---|---|
  | Common | DCE2E8 | 8795A5 | 637080 |
  | Uncommon | C1F69B | 42B942 | 258137 |
  | Rare | 95E2FF | 2884F0 | 1D53AD |
  | Epic | D8A8FF | 9637DD | 6222A5 |
  | Legendary | FFF4A5 | F4AD20 | B8760A |
  | Mythic | FFB0CA | E42E68 | 941846 |
  | Divine | E6FAFF | 6DADFF | 5A72D1 |
  | Secret | 423F62 | 171527 | AC8FFF |

  Legendary+ có glow PNG phía sau thẻ, sparkle, và vệt sáng quét qua mỗi 4 giây.
- **Ảnh nhân vật trên thẻ:**
  - Inventory / Index dùng **PNG render sẵn** (Blender ortho, góc 3/4, từ đầu tới thắt lưng, 256²)
  - màn chi tiết / reveal dùng ViewportFrame

### Icon (256², outline 8–12 px #20202A, sáng từ trên-trái, nhìn 3/4, vẽ 512–1024 rồi thu nhỏ bằng Lanczos)
- **Icon:**
  - cash, ballers (áo số 23), shop, index (sách), upgrade, rebirth, shoot (quả bóng), daily (hộp quà)
  - hoop, house, coach, luck, accuracy, income, lock, settings, close, check, trash, star
- **Hiệu ứng / UI:**
  - fx_sparkle, fx_glow, fx_shine, fx_starburst
  - ui_gloss, ui_panel_9slice, ui_rarity_ribbon

### Tổ chức code
`ReplicatedStorage/UI/` gồm:
- `Theme`, `AssetIds`, `Responsive`, `Motion`
- `Components/`: SimulatorButton, IconButton, CurrencyCounter, Badge, ProgressBar, PanelShell, CloseButton, BallerCard, RarityRibbon, TimingMeter, Toast
- `Screens/`: HUD, Inventory, Shop, Index, Upgrades, Rebirth, GachaReveal

**Ưu tiên:** SimulatorButton, rồi TimingMeter, rồi BallerCard.

---

## C. Tóc layer thật: đặc điểm đã tra (2026-12-01) và V6

Chủ game phân biệt 3 kiểu tóc (đừng lẫn):
1. **Tóc rủ kiểu bacon:** vài lọn lớn rủ xuống, ôm sát đầu, đỉnh tròn thấp (gần như mũ trùm).
2. **Tóc dựng:** đỉnh phồng, có sống / mũi nhọn.
3. **Tóc layer phồng:** nhiều tầng chồng lên nhau.

Đặc điểm tóc layer thật (từ các bài về cắt tóc layer: forteseries, thezoereport, John Frieda, behindthechair):
- Các lớp **xếp thành tầng chồng lên nhau như ngói**, tầng trên đè lên chân tầng dưới (nếu không khéo thì thành "bậc thang").
- Đuôi tóc **tách thành từng cụm, cắt không đều** (point cut), nên nhìn như các cụm tròn, không phải sợi mảnh.
- **Độ phồng đến từ việc các tầng đỡ nhau**, đuôi hơi bật ra ngoài.
- Hai bên và sau gáy gọn hơn đỉnh.

V6 (`hair_locks.rookie_v6`): 4 tầng cụm (16 / 14 / 11 / 8 cụm), mỗi tầng bắt đầu ở một vị trí khác nhau trên đầu, tầng càng cao càng dày và phồng, so le nửa bước, độ dài ±14%, đuôi bật ra. Khoảng 3,300 tam giác.

---

## D. GPT chẩn đoán 6 kiểu tóc ngắn tự dựng (2026-12-01)

Vấn đề: dựng "vật thể bọc đầu" thay vì dựng "kiểu tóc" -> hàng 2-5 gần như cùng một silhouette, chỉ khác độ cao/độ phồng.

5 khác biệt lớn nhất so với tóc Roblox thật:
1. Thiếu silhouette đặc trưng (tóc thật có mảng lớn, hướng mọc rõ, viền không đều).
2. Hai bên nhô ra thành gờ như vành mũ (nhất là buzz cut / Caesar).
3. Chân tóc là vách đứng rồi dừng đột ngột; tóc ngắn phải mỏng dần về sát da đầu.
4. Texture thiếu thông tin tóc (dải sáng tối chạy theo hướng mọc); màu quá đồng nhất, như cao su/đất sét.
5. Các kiểu chưa có cấu trúc riêng (afro cần cụm xoăn, cornrows cần từng hàng, caesar cần mái ngắn, high-top cần đối lập đỉnh cao / hai bên sát).

Hướng làm theo từng kiểu:
- Buzz cut: ưu tiên VẼ TRỰC TIẾP lên texture đầu; nếu dùng mesh thì chỉ vỏ cực mỏng (0-300 tam giác).
- Caesar: texture nền sát đầu + 5-7 mảng mái ngắn hướng trước (500-800 tam giác).
- Taper crop: texture fade hai bên + vòm tròn phía trên + 7-10 cụm (600-1000).
- High-top fade: texture hai bên + khối cao 0.25-0.35 stud, bo cạnh (500-900).
- Afro: vòm tròn + 20-30 cụm xoăn lớn, không displacement ngẫu nhiên kiểu đá (900-1500).
- Cornrows: texture da đầu + 6-8 dải tết riêng chạy trán -> gáy, có khe giữa các hàng (800-1400).

Số liệu GPT đề xuất (thử nghiệm): offset ngang / cao hơn đỉnh (stud): buzz 0-0.015 / 0-0.025; caesar 0.015-0.035 / 0.10-0.15; taper 0.01-0.045 / 0.15-0.22; high-top 0-0.04 / 0.25-0.35; afro 0.07-0.12 / 0.22-0.32; cornrows 0.01-0.025 / 0.05-0.09.
Mép chân tóc: offset giảm theo smoothstep, vùng chuyển 0.08-0.15 stud, offset ở mép 0.002-0.005 (không dựng mặt đứng).
Texture 256x256: grain 1-2 px (5-10%), vân lớn rộng 4-12 px theo hướng mọc, highlight sáng hơn nền 20-40%; palette đen ngả nâu (211B19 / 382E29 / 514239 / 78604D) hoặc nâu (392319 / 654128 / 93603A / C18E58).
Kiến trúc: Hair Base (sát đầu) + Hair Mass (khối/vòm) + Hair Detail (mảng nhỏ/lọn), join thành 1 mesh khi export.

Tóc catalog làm benchmark (GPT đưa 2 ID, CHƯA kiểm chứng): Black Buzz Cut 12396214415; Black Shaved Head Buzzcut 92350055893943.
Không tự tải mesh người khác về chỉnh sửa khi chưa có quyền.

---

## E. GPT lần 3 (2026-12-01): vì sao buzz/Caesar vẫn "vuông vuông nhô ra"

Ảnh gửi: v2/buzz_caesar_before_after.png + refs/ref_bacon.png. Gốc rễ: **hình học tóc phụ thuộc hình học đầu hộp**, offset nhỏ mấy vẫn giữ dáng hộp.

Nguyên nhân theo mức ảnh hưởng: đầu quá vuông (bo 0.17) RẤT CAO; silhouette tóc bám đầu RẤT CAO; tương phản tóc/da tạo viền mũ CAO; normal/shading (highlight ngang mặt phẳng) TB; độ dày mép THẤP (0.003-0.013 đã đủ).

1. **Đầu tròn hơn** (thử trước trên 1 NPC): giữ 1.2; corner radius 0.28-0.35 (gợi ý 0.30); nếu được thì bo đỉnh 0.35-0.40, bo hàm 0.20-0.25.
2. **Buzz cut: bỏ mesh**, vẽ thẳng lên texture đầu: nền #3D332C, grain 8-15%, chuyển tiếp trán 0.015-0.025 stud, fade hai bên/gáy 0.10-0.18 stud.
3. **Caesar: vòm siêu-elip độc lập**, không dùng SDF đầu + offset: n 2.2-2.6 (2.4), a(X) 0.60-0.63, b(Y) 0.38-0.43, c(Z) 0.61-0.64, tâm vòm Y 1.90, đỉnh tóc Y 2.28-2.33, 6 mảng mái nổi 0.025-0.05 và cong theo vòm. Kiểm tra giao với góc đầu; không phóng to tóc để bù.
4. **Màu**: shadow #29221E, base #3D332C, highlight #57473C, fade #806652; fade phải blend với màu da thực tế của NPC.
5. **Normal**: Shade Smooth, không hard normal trên vòm, không Weighted Normal máy móc.
6. Thứ tự: buzz texture -> đầu bo 0.30 -> so cùng camera/ánh sáng -> Caesar superellipsoid n=2.4 -> 6 mảng mái cong -> kiểm tra trong Studio. Tạm dừng 4 kiểu còn lại đến khi đầu + buzz ổn.

**Kết quả thực tế (cùng ngày):** nguyên nhân gốc GPT không thấy được vì mô tả sai. Đầu là **trụ bo góc** (mặt cắt ngang tròn, `build_cast.head_mesh`), còn `hair_locks._sdf` lại tính như hộp, nên ở 4 góc chéo tóc cách tâm 0.78 trong khi đầu chỉ 0.6. Đã sửa `_sdf` thành trụ bo góc, có `set_head(rc_top, rc_bot)` và `head_mesh(rc_top=, rc_bot=)`. Buzz V4 dán sát 0.005 + texture `paint_short`. Caesar V4 có vòm riêng (`_bowl_r`: XZ tròn, Y n=2.4, tâm 1.90) + 6 mũi mái nổi trên vòm. Thử đầu bo tròn hơn bằng `build_hair_styles.py --round` (đỉnh 0.38, hàm 0.22) -> `assets/hair_refs/_styles_round/`. So sánh: `v2/buzz_caesar_v4_compare.png`.

---

## F. GPT lần 4 (2026-12-01): cách dựng 5 kiểu còn lại (đã nói đúng: đầu là trụ bo góc)

Ảnh gửi: v2/buzz_v4_dark.png (đã duyệt) + v2/remaining_styles_v4.png. Buzz đã duyệt = **lớp nền** cho các kiểu khác, không phải hình khối chính. Mỗi kiểu một generator riêng.

Đánh giá hiện trạng: Caesar = buzz có chân tóc nhấp nhô, thiếu mảng mái; Taper = úp bát, hai bên dày, thiếu fade; High-top = đỉnh loe như mũ đầu bếp (phải lên theo chiều cao); Afro = silhouette tạm ổn nhưng như đất sét bóp méo; Cornrows = khối có khía rãnh, chưa có từng hàng tết.

Toạ độ: tâm y 1.6, đỉnh đầu y 2.2, R 0.6, mặt trước -Z (stud).
- **Caesar** (Scalp + Directional Strips): nền buzz 0.005; đỉnh khối y 2.30-2.33; bán kính ngoài tối đa 0.63; 6-8 strip rộng 0.12-0.17, nổi 0.035-0.06, chạy từ đỉnh về -Z cong xuống trán, đầu lọn tù, kết thúc y 1.88-1.94. Không cần vòm dày riêng.
- **Taper crop** (Scalp + Layered Clumps): nền buzz + fade; đỉnh y 2.36-2.42; R ngoài tối đa 0.65; 9-12 cụm rộng 0.15-0.23, nổi 0.05-0.10, xếp chồng không đều; hai bên về sát da quanh y 1.98-2.08; fade thái dương/gáy 0.15-0.22.
- **High-top fade** (Scalp + Ring Profile): nền texture fade cao hai bên; vòng ngang: y 1.98 sát đầu, y 2.15 R 0.58-0.60, y 2.40 R 0.55-0.58, y 2.52 R 0.48-0.53; bo mép đỉnh 0.06-0.09; 12-18 cụm texture xoăn. Bán kính KHÔNG được tăng dần về đỉnh.
- **Afro** (Dome + Rounded Clusters): ellipsoid tâm y 2.05, R xz 0.68-0.73, R y 0.40-0.45, đỉnh ~2.50; 25-40 cụm cầu r 0.09-0.14, nhô 0.025-0.06; chân tóc y 1.80-1.90. Không dùng noise displacement.
- **Cornrows** (Scalp + Braided Strips): nền buzz rất ngắn / da đầu, không vòm; 6-8 dải trán -> gáy, rộng 0.10-0.14, cao 0.045-0.075, khe 0.025-0.04 (thấy da giữa hàng); bắt đầu y ~1.94 trước, kết thúc ~1.48 sau; mỗi dải 8-12 nhịp chữ V.
- Nối khối vào nền: gốc cụm cắm vào nền 0.003-0.008, giảm độ nổi dần trong 0.06-0.12 cuối, không vách đứng quanh chân tóc.
- Màu: scalp #241D1A, base #382C25, mid #504035, highlight #6A5342 (khối hơi sáng hơn nền). Caesar/Taper vân dọc theo lọn; Afro/High-top xoăn nhỏ; Cornrows chữ V. Không dùng chung noise.
- Thứ tự GPT đề xuất: Cornrows -> High-top -> Caesar -> Taper -> Afro.

**Đính chính Caesar (chủ game + ảnh thật, 2026-12-01):** mô tả Caesar của GPT ở mục F (6-8 lọn mái chải về trước) là kiểu French crop, KHÔNG đúng với Caesar của cầu thủ da màu / NBA. Caesar thật: tóc rất ngắn đều như buzz nhưng dày hơn chút, thường có vân sóng 360 quanh xoáy; chân tóc trước là đường **line-up** kẻ thẳng ngang trán, sắc, góc thái dương gần vuông, mai tóc kẻ xuống; hai bên và gáy fade về da. Đã làm lại thành `caesar` V5 trong hair_locks.py (`_caesar_line`, `paint_caesar`, màu #221B18). Ảnh: v2/caesar_v5.png.

**Cornrows V2 (2026-12-01, đã duyệt, đi với đầu TRÒN):** 13 hàng tết riêng theo đường x = c trên bản đồ nhìn từ trên (`cornrows`, `paint_braid` trong hair_locks.py): rộng ~0.11, cao 0.04, giữa hàng thấy da, vân chữ V, hai đầu hạ sát da. Ảnh: v2/cornrows_v2.png. Chưa có đuôi tết ở gáy.

**High-top fade V2 (2026-12-02, đã duyệt, cả 2 kiểu đầu):** khối riêng thành thẳng đứng BẰNG mép đầu (chủ game không muốn thu vào), đỉnh phẳng y 2.50, mặt trước cao hơn 0.025, bo góc 0.11, gợn xoăn chỉ ra ngoài, texture `paint_coils`. Dưới khối là lớp fade sát da (`paint_highfade`): sát khối liền màu, xuống dưới về da. Đầu tròn: chân khối ở hai bên/gáy hạ xuống y_full để không chìa vành. Ảnh: v2/hightop_v2.png.

**Afro V2 (2026-12-02, đã duyệt, cả 2 kiểu đầu):** elip tâm y 1.92, bán kính (0.76, 0.62, 0.75) hợp mượt (smooth-max k 55) với ~110 búi cầu r 0.08-0.12 nhô 0.02-0.04 → viền bông súp lơ. Chân tóc (1.88, 1.62, 1.36); hai bên cong ôm vào đầu dài (L 0.38), trước trán ngắn (0.16) → không thành cây nấm. Texture `paint_coils`, #2A211C. Ảnh: v2/afro_v2.png.

**Taper crop V2 (2026-12-02, đã duyệt, cả 2 kiểu đầu):** đỉnh xoăn: elip tâm y 2.08 (0.615, 0.30, 0.63), lõi thụt 0.045 + ~85 búi xoăn TO r 0.085-0.12 nhô 0.03-0.045, khe sắc (k 120); 6 lọn mái trên mặt tròn trước trán; hai bên ôm sát; taper chỉ ở viền dưới (`paint_taper`), #241C18. Ảnh: v2/taper_v2.png.

=> Đủ 6 kiểu tóc ngắn đã duyệt: buzz cut, Caesar, cornrows (đầu tròn), high-top fade, afro, taper crop.

## G. HUD theo ảnh mẫu GPT (2026-12-02)
Ảnh mẫu: `docs/ui/hud_gpt_concept_v1.png` (chỉ các phần game đang có). Icon do GPT vẽ (nền magenta, đã tách nền): `docs/ui/icons/` cash, ball, ballers, hoop, star, close (256², bảng gốc `_sheet_gpt.png`). Trong Studio đọc từ `content/hustle/ui/`; upload xong điền id vào `UIKit` IconIds.
Code: `ReplicatedStorage/Shared/UIKit.lua` (màu nút, Face, Button, Pill, Label, Press/Bump, AutoScale), `HUD.client.lua` (ô tiền + "+$X/s" + "+$" bay lên), `InventoryUI` (nút BALLERS + badge + "on court x/y slots"), `ShootingController` (thanh timing có nhãn vùng, con trượt có tia, TAP TO SHOOT!, tên rổ, nút SHOOT quả bóng, PERFECT! + "1 in N").
