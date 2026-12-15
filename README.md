# Hustle for a Better Life

Game Roblox thể loại **Idle / Collection Simulator phong cách anime**: sưu tập nhân vật lấy cảm hứng từ anime, cho họ ra sân đánh phản diện để kiếm tiền, mở thêm lane và leo lên các bộ anime tiếp theo.

> Tên và khung ban đầu là game bóng rổ ("Ballers"). Dự án đã chuyển hướng: không còn lấy bóng rổ làm trung tâm. Tài liệu thiết kế gốc [docs/GDD.md](docs/GDD.md) vẫn là bản cũ; các quyết định mới nằm trong `docs/specs/`.

## Ý tưởng chính

```mermaid
flowchart LR
 A[NPC đánh phản diện trên lane] --> B[Kiếm tiền + Kills]
 B --> C[Tuyển nhân vật mới]
 C --> D[Đưa ra sân / mở lane tiếp theo]
 D --> A
```

- **Idle**: người chơi không phải thao tác thủ công. Bản ném bóng bằng tay đã bị bỏ (2026-12-04), code cũ cất ở `archive/manual_shooting`.
- **Lane phản diện** (2026-12-11): mỗi plot có 10 lane, mỗi lane cố định một bộ anime (Dragon Ball, Naruto, One Piece, Demon Slayer, Jujutsu Kaisen, Bleach, My Hero Academia, One Punch Man, Kuroko, Solo Leveling). NPC đánh phản diện của bộ đó, phản diện không đánh trả. Mỗi bộ có 5 phản diện cấp 1→5, lên cấp sau 25/20/15/10/5 lần hạ. Spec: [docs/specs/Villain_Lanes_Spec.md](docs/specs/Villain_Lanes_Spec.md).
- **Tuyển nhân vật**: mỗi đòn trúng của NPC có 20% ra một nhân vật mới, cả plot phải cách lần tuyển trước ít nhất 18 giây. Độ hiếm theo tầng "rổ" (hoop) và độ mạnh của đòn. Số liệu: `src/ReplicatedStorage/Shared/Config/Recruit.lua`, mô phỏng bằng `tools/econ_sim.py`.
- **Roster anime**: catalog 148 nhân vật, trong đó 60 nhân vật anime (ID 101–160) thuộc 10 bộ. Nhân vật là bản **lấy cảm hứng, tên parody**, không dùng tên hay biểu tượng chính thức. Xem [docs/specs/Anime_Roster_Proposal.md](docs/specs/Anime_Roster_Proposal.md).
- **Hiệu ứng, không phải mesh**: khói, bóng, hào quang ki làm bằng particle (`KiVFX`, `RhinoVFX`, `LuckyFX`), không dựng mesh cục.
- **Hub** (Hustle Park): quảng trường, sân giao lưu, bảng xếp hạng, 8 plot quanh hub.
- **UI** kiểu simulator cao cấp: spec [docs/ui/style_v5.md](docs/ui/style_v5.md), hub kiểu roll-simulator ở `docs/ui/hub_v6`.

## Trạng thái

| Phần | Trạng thái |
|---|---|
| Plot, hub, menu, HUD | Có bản chạy trong Studio |
| NPC R15 + roster anime | 5 bộ đầu đã dựng R6/R15; các bộ sau còn là concept hoặc placeholder |
| Lane phản diện | Code `VillainLanes` + `Config/Villains.lua` có sẵn, model phản diện đang dựng dần |
| Lưu dữ liệu, nâng tầng rổ, rebirth | Chưa làm hoàn chỉnh |
| Âm thanh, asset upload lên Roblox | Đang dùng âm mặc định và bản local trong Studio; chưa upload |

Số liệu cân bằng đều là **bản thử nghiệm**.

## Cách mở và chơi thử

1. Mở `place/HustleForABetterLife.rbxl` trong Roblox Studio (file place đã có map và script).
2. Bấm **Play (F5)**. Bạn được cấp một plot với nhân vật khởi đầu ở slot 1.
3. Đứng vào slot chờ mở và giữ **E** để mở khoá khi đủ điều kiện.
4. Dùng nút **BALLERS** (kho nhân vật) để đưa nhân vật ra sân hoặc gỡ về.

Các place trung gian (hub, plot, asset anime) giữ local, không đưa lên git vì nặng.

## Cấu trúc thư mục

```text
HustleForABetterLife/
├── src/                      ← code game, theo chuẩn Rojo
│   ├── ReplicatedStorage/Shared/
│   │   ├── Config/           ← Catalog, Rarities, Hoops, Recruit, Slots, Villains, Combat, Menu...
│   │   ├── BallerR15 / BallerLook / BallerAnims   ← dựng và hoạt hoạ nhân vật R15
│   │   ├── KiVFX / RhinoVFX / LuckyFX             ← hiệu ứng
│   │   ├── PlotBuilder / HubBuilder / PlotDecor   ← dựng plot và hub
│   │   └── MenuView / UIKit / MenuIcons           ← giao diện
│   ├── ServerScriptService/Services/
│   │   ├── PlayerData, PlotService, HubService, MenuService
│   │   ├── NPCService        ← vòng lặp NPC, tuyển quân, mở slot
│   │   └── VillainLanes      ← phản diện, máu, cấp, tiền thưởng
│   └── StarterPlayer/StarterPlayerScripts/       ← client
├── tools/                    ← công cụ dựng/đóng gói (Lua cho Studio, Python/Blender cho asset)
│   ├── pack_scripts.py       ← đóng gói src/ thành InstallScripts.lua
│   ├── art/                  ← pipeline dựng nhân vật, tóc, mặt, UI bằng Blender + GPT
│   ├── econ_sim.py           ← mô phỏng kinh tế
│   └── Dev*.lua              ← công cụ thử khi đang Play
├── docs/                     ← GDD cũ, specs, UI, ảnh reference, ảnh chụp
├── place/                    ← file place Roblox
├── assets/                   ← mesh, texture, export (không đưa lên git, xem bên dưới)
├── archive/                  ← code đã bỏ (ném bóng thủ công, HUD cũ)
└── work/                     ← thử nghiệm, prototype combat
```

## Làm việc với code

1. Sửa file trong `src/`.
2. Chạy `python tools/pack_scripts.py` để sinh lại `tools/InstallScripts.lua`.
3. Studio: **Window → Script → Run Script** → chọn `tools/InstallScripts.lua` → **Ctrl+S**.

Đừng sửa script trực tiếp trong Studio vì lần cài sau sẽ ghi đè. Muốn đồng bộ liên tục thì dùng Rojo (`src/` đã đúng chuẩn). Studio đọc file Run Script theo Latin-1 nên các file `tools/Dev*.lua` chỉ in tiếng Anh; `pack_scripts.py` tự mã hoá nên code trong `src/` vẫn hiển thị đúng tiếng Việt.

Kiểm tra catalog và tỉ lệ ngoài Studio: `python tools/test_recruitment.py`.

## Pipeline nhân vật

Nhân vật dựng theo hướng R15/R6 + mặt decal phẳng + tóc/phụ kiện mesh, làm trong Blender rồi import vào Studio:

- Thiết kế concept và mặt bằng ChatGPT, dựng và xuất FBX bằng script trong `tools/art/`.
- Tóc lấy từ model Toolbox/Creator Store (đặt lại vị trí cho khớp), không tráo tóc nhân vật khác.
- Khi import bằng **Import 3D**, bỏ tick *Upload to Roblox* cho bản thử local.
- Xem trước bằng ảnh render và được chủ game đồng ý trước khi import vào Studio.

## Về asset và git

Repo này chỉ chứa code, tài liệu, công cụ và các place chính. Thư mục `assets/` (hơn 2 GB: export, mesh gốc, tham chiếu tóc) và `work/` không được đưa lên git, vì quá nặng và có một số mô hình tham chiếu chưa rõ giấy phép (bản mesh do chủ game cung cấp). Hãy kiểm tra giấy phép trước khi upload bất kỳ asset nào lên Roblox.

## Tài liệu

| File | Nội dung |
|---|---|
| [docs/specs/Villain_Lanes_Spec.md](docs/specs/Villain_Lanes_Spec.md) | Lane phản diện, cấp, máu, mở lane |
| [docs/specs/Anime_Roster_Proposal.md](docs/specs/Anime_Roster_Proposal.md) | Roster anime và quy trình dựng R6 |
| [docs/specs/Baller_Collection_and_Hoop_Progression.md](docs/specs/Baller_Collection_and_Hoop_Progression.md) | Sưu tập và tiến trình tầng rổ |
| [docs/specs/KiVFX_Spec.md](docs/specs/KiVFX_Spec.md) | Hào quang ki |
| [docs/specs/NPC_Pipeline_Research.md](docs/specs/NPC_Pipeline_Research.md) | Nghiên cứu pipeline NPC |
| [docs/ui/style_v5.md](docs/ui/style_v5.md) | Phong cách UI |
| [docs/GDD.md](docs/GDD.md) | GDD gốc (bản bóng rổ, đã cũ một phần) |
