# Kế hoạch tích hợp — Baller Collection & Hoop Progression

Đối chiếu [Baller_Collection_and_Hoop_Progression.md](Baller_Collection_and_Hoop_Progression.md) với code hiện có trong `src/` và `tools/` (ngày 28/11/2026).

## 1. Hiện trạng (đã kiểm tra trong code, không suy đoán)

| Hệ thống | Hiện có | Ghi chú |
|---|---|---|
| Plot, nhà, sân, 10 slot | Có (`tools/MapBuilder.lua`) | Rổ là một model cố định do MapBuilder dựng; `Hoop/Rim` là điểm đích |
| Cấp plot cho người chơi | Có (`PlotService`) | |
| NPC tự ném kiếm Cash | Có (`NPCService` + `ShotVisualizer`) | Server quyết định kết quả; client chỉ diễn |
| Mở slot bằng Shots + Cash | Có (`Config/Slots.lua`) | "Shots" = tổng cú ném của **NPC** trong plot |
| Gán NPC vào slot mới mở | **Có, nhưng xung đột spec** | Mở slot xong là tự tạo NPC ngẫu nhiên (`Characters.Random`) |
| Người chơi tự ném (timing bar) | **Không có** | Chưa từng làm; lượt trước đã tạm bỏ theo yêu cầu |
| Inventory / equip | **Không có** | NPC chỉ tồn tại trên slot |
| Lưu dữ liệu (DataStore) | **Không có** | `PlayerData` chỉ là leaderstats theo phiên |
| Catalog nhân vật | 13 nhân vật (`Config/Characters.lua`) | ID dạng slug (`street_rookie`); có Golden King (không có trong spec) |
| Rig nhân vật | Người khối có khớp (`BallerRig`) | Chỉ có đầu người; chưa có đầu động vật / đồ vật / robot |
| Bóng | 8 skin (`Config/Basketballs.lua`) | Có trường `Luck` nhưng chưa dùng |
| UI | Chỉ có leaderstats mặc định | Bộ UI mẫu mới là ảnh |

## 2. Xung đột với spec và cách xử lý đề xuất

| # | Xung đột | Đề xuất |
|---|---|---|
| C1 | Lượt trước đã **bỏ** phần người chơi tự ném; spec xác nhận người chơi tự ném là **kênh tuyển quân duy nhất** | Theo spec, vì spec mới hơn. Xây timing bar mới (chưa có cái cũ để dùng lại) |
| C2 | Mở slot hiện **tự tạo NPC ngẫu nhiên**; spec: mở slot tách khỏi tuyển quân, NPC đến từ inventory | Mở slot chỉ cho ra slot trống; người chơi equip từ inventory. **Giữ nguyên** điều kiện Shots + Cash |
| C3 | Spec giả định đã có lưu dữ liệu và migration; thực tế chưa có | Tạo schema v1 mới (không có dữ liệu cũ nên không phải migrate). Trường `schemaVersion` để migrate sau |
| C4 | ID hiện là slug; spec dùng ID số ổn định 001–100 | Catalog mới dùng `Id = "001"`…`"100"`. Chưa có save nên không phải chuyển đổi |
| C5 | Golden King có trong config hiện tại nhưng **không có** trong 100 nhân vật | Bỏ khỏi roster theo spec (catalog phải giữ đúng như bảng). Có thể thêm lại sau bằng ID mới nếu muốn |
| C6 | `BallerRig` cho người hiếm to hơn (×1.00–1.10); spec: rarity **không** phụ thuộc kích thước, dùng preset Normal/Slim/Bulky/Short | Bỏ hệ số theo rarity, thêm `body` preset theo từng nhân vật |
| C7 | Vệt quỹ đạo đang mang màu kết quả; spec: kết quả thể hiện qua impact/popup, vệt bay thể hiện loại bóng | Đổi vệt quỹ đạo sang trắng nhạt trung tính; màu kết quả chỉ ở popup và chớp vành rổ |
| C8 | Có 1 rổ cố định; spec: 12 tầng rổ là model thật trên plot, giữ nguyên điểm đích | Tách rổ ra `HoopBuilder` (module dùng chung). Mọi tầng giữ đúng vị trí `Rim` (cao 10 stud, cách trụ 4.35) |
| C9 | Hai bộ đếm "shots" khác nghĩa | Giữ `NPCShots` cho mở slot (không đổi), thêm `PersonalMakes` (cú ném **trúng** của người chơi, cộng dồn) cho nâng rổ |
| C10 | 87/100 nhân vật cần kiểu đầu / trang phục chưa có trong rig | Catalog lưu đủ 100 bản ghi. Ngoại hình dựng dần: làm mẫu đại diện cho từng nhóm trước (spec bước 6) |

## 3. Quyết định còn mở (đang dùng giá trị tạm, sửa được trong config)

| Quyết định | Giá trị tạm | Lý do |
|---|---|---|
| Chế độ tuyển quân | **Direct**: mỗi cú ném trúng của người chơi được 1 lượt roll | Spec gợi ý làm cách này trước cho prototype |
| Hệ số luck theo chất lượng cú ném | Bad 0.75, Good 1, Great 1.5, Perfect 2 | Lấy từ spec; Miss không roll; Bad chỉ tính khi bóng vào |
| Công thức luck | **Đã chốt: theo bậc nhẹ.** Rarity bậc i (Common 0 … Divine 7) đã mở được nhân luck^(i × 0.5), rồi chuẩn hoá. Common giữ nguyên | Người dùng chọn ngày 28/11. Số mũ nằm ở `Hoops.LuckExponentPerRank` (0 = tắt, 1 = mạnh). Rarity có trọng số 0 luôn = 0 |
| Chọn nhân vật trong một rarity | Đều nhau | Mặc định của prototype |
| Trùng nhân vật | Giữ thành bản sao riêng trong inventory | Không mất phần thưởng; bán / ghép chưa quyết |
| Giới hạn inventory | Chưa giới hạn trong prototype | Tránh mất phần thưởng khi chưa thiết kế xong |
| Pity, auto-sell | Không có | Chưa quyết |
| NPC khởi đầu | Tặng 1 Street Rookie (001), equip sẵn ở slot 1 | Để vòng lặp kiếm tiền chạy ngay từ đầu |
| Rổ cũ | Có thể chọn lại rổ tầng thấp đã mở | Spec cho phép; tầng cao nhất đã mở là mặc định |
| Thu nhập theo nhân vật | Mặc định theo rarity, ghi đè được từng nhân vật | Spec: "income parameters TBD" |

## 4. Các giai đoạn

| Giai đoạn | Nội dung | Trạng thái |
|---|---|---|
| **1. Dữ liệu** | Catalog 100 nhân vật + 12 tầng rổ + bảng tỉ lệ; hàm RNG tuyển quân thuần (kiểm thử được); kiểm tra cấu hình khi khởi động | **Xong** |
| **2. Người chơi tự ném** | ShootingService (server xác thực phiên ném, cửa sổ thời gian, cooldown) + timing bar PC/mobile + tuyển quân Direct + đếm Makes; Baller vào inventory tạm theo phiên | **Xong** (inventory chưa lưu, chưa equip — giai đoạn 3) |
| **3. Inventory / equip** | Inventory + equip vào slot đã mở; slot mới mở thành slot trống (C2); lưu dữ liệu schema v1 | **Code xong**, chạy được; equip chưa test hết (xem dưới); DataStore chưa test được vì place chưa publish |
| 4. Nâng rổ | HoopBuilder 12 model; bảng nâng cấp (tầng hiện tại / tiếp theo, chi phí, tỉ lệ); đổi model trên plot | Chưa |
| 5. Reveal + Index | Hiệu ứng reveal theo rarity; Index 8 nhóm, bóng đen cho nhân vật chưa có; ngoại hình mẫu cho từng nhóm | Chưa |
| 6. Kiểm thử | Lưu / vào lại, request lặp, inventory đầy, tỉ lệ, 8 plot × 10 NPC | Chưa |

## 5. Kết quả kiểm tra

### Đã chạy

| Kiểm tra | Kết quả |
|---|---|
| Đếm roster trong spec | 100 ID duy nhất, 100 tên duy nhất; rarity 30/24/18/12/8/4/3/1; nhóm 18/18/14/14/12/10/8/6; 12 hàng tỉ lệ đều cộng đủ 100 |
| `Catalog.lua` so với spec (Python đọc cả 2 file) | 100/100 khớp tên, rarity, nhóm. Common–Rare không có FX; mọi Epic+ có FX; dùng đủ 12 họ động tác |
| `tools/test_recruitment.py` (bản Python của thuật toán, đọc bảng thật từ `Hoops.lua`) | Lần đầu 356/0; sau khi chốt luck theo bậc: **406 đạt / 0 lỗi**: tổng = 100 ở mọi tầng × mọi luck; luck không mở được rarity có trọng số 0; tầng 1 luôn ra Common; 200k roll ở tầng 3/6/8/12 khớp bảng trong ±4 độ lệch chuẩn |

### Chưa chạy

- `tools/DevTestRecruitment.lua`: cùng bộ test nhưng chạy code Lua thật trong Studio. Lần này máy đang bị một phiên khác điều khiển nên chưa chạy được.
- `InstallScripts.lua` mới chưa được cài vào place. Game trong `place/` vẫn chạy bản cũ. `ServerMain` mới sẽ **dừng server** nếu `Recruitment.Validate()` báo lỗi, nên phải chạy test Lua trước khi lưu place.

### Phát hiện về luck và quyết định đã chốt

Công thức nhân đều của spec gần như không tác dụng với rarity cao: Perfect ở tầng 6 chỉ đưa Legendary từ 1.00% lên 1.08%. Đã đổi sang **theo bậc nhẹ** (số mũ 0.5 cho mỗi bậc):

| | Bad (×0.75) | Good (×1) | Great (×1.5) | Perfect (×2) |
|---|---|---|---|---|
| Tầng 6 — Legendary | — | 1.00% | — | 2.25% |
| Tầng 12 — số roll kỳ vọng để ra Divine | 17,813 | 10,000 | 4,583 | 2,697 |

Ném Good luôn cho đúng bảng tỉ lệ gốc trong spec. Test sau khi đổi: `tools/test_recruitment.py` đạt **406 / 0 lỗi**, gồm các kiểm tra mới: luck 1 trả về đúng bảng gốc; tỉ lệ (mới / gốc) tăng dần theo bậc khi luck > 1 và giảm dần khi luck < 1; đúng các mốc ở bảng trên.

### Giai đoạn 1 + 2 trong Studio (28/11)

| Kiểm tra | Kết quả |
|---|---|
| `tools/DevTestRecruitment.lua` (code Lua thật) | **429 đạt / 0 lỗi**; tỉ lệ 200k roll khớp bảng; luck theo bậc đúng mốc (tầng 6 Perfect: Legendary 1% → 2.25%) |
| Server khởi động với `Recruitment.Validate()` | Qua, không lỗi cấu hình |
| `tools/DevShoot.lua`: thả ở giữa từng vùng (Perfect/Great/Good/Bad/Miss) | **5/5 khớp** ở 2 lần chạy; Miss không tuyển; mỗi cú trúng +1 Makes, +1 Baller (Common ở rổ tầng 1, nhiều nhóm khác nhau) |
| Đứng chờ 80 giây rồi ném | Đúng (đã sửa lỗi: phiên ném cũ hết hạn sau 10 giây làm mất lượt — nay phiên 120 giây, client tự gia hạn sau 100 giây; client báo lý do khi bị từ chối) |
| Lần nhắm 0.70 ra Bad | Không phải lỗi: công cụ test cho sai lệch ±0.012 nên có thể thả ở 0.688, mép vùng Good là 0.69 |

Chưa kiểm tra: bấm chuột / chạm thật trên thiết bị (phím giả lập không vào được cửa sổ game của Studio; test dùng `DevRelease` đi cùng đường `release()` của client), độ trễ mạng thật, 8 người chơi cùng lúc.

### Giai đoạn 3 + aura / bảng tên (28/11)

Đã làm:
- NPC dựng từ Catalog (`BallerLook.Spec` → `BallerRig` v4). Dáng người Normal/Slim/Bulky/Short; **bỏ hệ số to theo rarity** (C6). Thêm kiểu tóc, mũ, áo khoác, tạp dề, kính, râu… cho nhân vật hình người.
- Aura nhiều lớp bằng texture có sẵn của Roblox (`rbxasset://textures/particles/...`): Epic+ lấp lánh + vòng chân; Legendary+ thêm vỏ năng lượng (vật liệu ForceField) + quầng sáng sau lưng; Mythic+ thêm vòng xoáy dưới chân + sóng nổ ở rổ khi ghi điểm; lớp chủ đề theo `fx.type` (lửa, tia lửa, khói, hào quang...).
- Bảng tên: mutation (để trống) · tên · rarity · **1 in X** (tỉ lệ thật ở tầng rổ hiện tại của chủ plot, luck ×1; chưa mở thì "Hoop N+") · **$/s** kỳ vọng.
- Inventory: người chơi mới được Street Rookie (001) ở slot 1; mở slot ra slot TRỐNG (C2); nút **BALLERS** → bảng thẻ, chạm để equip / gỡ. Server kiểm tra sở hữu, slot đã mở, slot trống, không equip trùng.
- Lưu DataStore schema v1 (`HustlePlayer_v1`): tải khi vào, lưu khi rời + mỗi 120 giây + khi server tắt; tải lỗi thì chạy theo phiên và **không lưu** (không ghi đè dữ liệu thật).
- `Config/Characters.lua` cũ đã bỏ; installer tự xoá khỏi place.

Đã kiểm tra trong Studio:
- Server khởi động không lỗi; DataStore báo "unavailable" đúng như dự đoán (place chưa publish) → chạy theo phiên, không lưu.
- Người chơi mới có nút BALLERS = 1 (Street Rookie).
- 6 nhân vật hiếm (Air King → Solarius) dựng đúng từ Catalog: phụ kiện, mắt sáng, vòng chân, vỏ ForceField; bảng tên đủ 4 dòng (vd Solarius · DIVINE · 1 in 10K · $7.4K/s).

Chưa kiểm tra:
- `tools/DevInventoryTest.lua` (equip / gỡ / các trường hợp phải từ chối) — đang chạy thì Roblox Player chiếm màn hình nên dừng lại.
- Lưu / tải DataStore thật: cần publish place và bật *Game Settings → Security → Enable Studio Access to API Services*.
- Studio đang giả lập chất lượng đồ hoạ thấp nhất (Q1, tự động) nên hạt bị cắt bớt; ở chất lượng cao hạt dày hơn. Ngay ở Q1 nhân vật hiếm vẫn nhận ra nhờ phụ kiện, vòng chân và vỏ ForceField.
- 31 nhân vật đầu đặc biệt (động vật / đồ vật / robot) tạm hiện thành người với màu áo của mình — dựng đầu riêng ở giai đoạn 5.
