# Hustle for a Better Life — Game Design Document

**Version:** 0.1 | **Platform:** Roblox | **Genre:** Collection Simulator / Idle Tycoon / RNG

## 1. Tổng quan dự án

Mục tiêu: Fast Development – High Replayability – Low Asset Cost. Không lặp lại vấn đề sản xuất đồ họa của The Ranch Simulator.

- Tên tạm thời: Hustle for a Better Life.
- Đối tượng: Casual players; PC, Mobile, Tablet.
- Server: đề xuất 8 người.
- Đồ họa: Classic Roblox, stylized, đơn giản, modular.
- Tham khảo: Throw Food for Animals, Grow a Garden.
- Game fantasy: bắt đầu với căn nhà nghèo, quả bóng bình thường và rổ cũ; ném bóng để thu thập cầu thủ, tạo thu nhập tự động, nâng cấp tài sản và đổi đời.

## 2. Core Gameplay Loop

```mermaid
flowchart LR
 A[Ném bóng tại nhà] --> B[Roll nhân vật]
 B --> C[Deploy NPC]
 C --> D[Kiếm tiền]
 D --> E[Nâng cấp nhà, bóng, coach]
 E --> A
```

Gameplay phụ: sưu tập skin, tham quan nhà hàng xóm, solo minigame và leaderboard.

## 3. World & Map Design

Một map khu dân cư nhỏ, 8 plot giống nhau bao quanh Social Hub. Mỗi người được cấp một plot cố định.

| Player Plot | Social Hub |
|---|---|
| Nhà và sân bóng cá nhân | Spawn tập trung |
| Ném bóng săn nhân vật | Basketball Shop |
| Slot NPC và coach | Coach Shop |
| Nâng cấp nhà và đội hình | Solo Shootout |
| Thu nhập tự động | Leaderboard, giao lưu, khoe skin |

Không cần biome hoặc khu vực khám phá mới trong MVP. Nhà các tier phải dùng chung footprint.

## 4. Player Shooting System

Người chơi tương tác với sân nhà, thanh timing xuất hiện; bấm đúng thời điểm để xác định chất lượng cú ném. Hỗ trợ PC và mobile.

| Kết quả | Vào rổ | Character Luck |
|---|---|---:|
| Miss | Không | 0 |
| Bad | Có | x0.5 |
| Good | Có | x1 |
| Great | Có | x1.8 |
| Perfect | Có | x3 |

Mỗi cú ném thành công roll một nhân vật. Timing tốt tăng cơ hội nhận nhân vật hiếm. Các hệ số chỉ là thông số thử nghiệm.

| Upgrade | Tác dụng |
|---|---|
| Basketball | Tăng luck cơ bản |
| Shooting Power | Mở khoảng cách ném xa hơn và pool nhân vật mới |
| Shooting Skill | Hỗ trợ vùng timing |
| Shooting Speed | Giảm thời gian giữa hai cú ném |

Ưu tiên cảm giác ném: animation, quỹ đạo, âm thanh lọt lưới, Perfect feedback, combo. Có thể sử dụng cùng sân cho nhiều khoảng cách.

## 5. Character Collection & RNG

### Rarity pool minh họa

| Rarity | Base probability |
|---|---:|
| Common | 50% |
| Uncommon | 28% |
| Rare | 15% |
| Epic | 5% |
| Legendary | 1.6% |
| Mythic | 0.38% |
| Secret | 0.019% |
| Divine | 0.001% |

Tổng 100%. Chưa áp dụng luck và khoảng cách; thuật toán điều chỉnh trọng số và chuẩn hóa xác suất cần được chốt khi balancing.

### Nhóm nhân vật

- Street Ballers: người bình thường, cầu thủ đường phố, nhân vật hài hước.
- Basketball Stars: lấy cảm hứng từ phong cách chơi của danh thủ.
- Anime Ballers: 10 bộ anime × 6 nhân vật, tên nhại mức "Goko"; lúc ra mắt chỉ lấy phần đầu mỗi bộ, phần sau để update (quyết định 2026-12-04, xem docs/specs/Anime_Roster_Proposal.md).
- Supernatural Ballers: Mythic, Secret, Divine với aura và hiệu ứng.

Không sao chép diện mạo, tên, trang phục đặc trưng hoặc chỉ đảo tên danh thủ để né quyền sở hữu trí tuệ. Nhóm Anime là ngoại lệ do chủ dự án chọn (tên nhại, không dùng logo/biểu tượng chính thức). Dùng chung rig, animation, hệ thống chỉ số; thay tóc, outfit, phụ kiện và aura.

### Character Stats

Character ID, Rarity, Accuracy, Shot Speed, Shot Value, Level, Mutation, Skin, Special Effect.

### Character Reveal

Common/Uncommon reveal nhanh; Legendary trở lên có hiệu ứng nổi bật và thông báo server. Ví dụ Golden King (Legendary): Accuracy 92%, Shot Value $250, Shot Interval 2.5s (minh họa).

## 6. NPC Basketball System

NPC được deploy vào slot sân nhà, tự ném bóng tạo Cash. Không sử dụng timing bar và không tự roll nhân vật.

| Kết quả | Common | Rare | Legendary | Secret | Money multiplier |
|---|---:|---:|---:|---:|---:|
| Miss | 35% | 20% | 8% | 1% | x0 |
| Bad | 30% | 25% | 12% | 4% | x0.5 |
| Good | 20% | 30% | 25% | 10% | x1 |
| Great | 10% | 15% | 30% | 25% | x1.5 |
| Perfect | 5% | 10% | 25% | 60% | x2.5 |

Công thức thu nhập kỳ vọng mỗi giây:

```text
IncomePerSecond = BaseShotValue * sum(Probability[i] * MoneyMultiplier[i])
                  / ShotInterval * LevelMultiplier * MutationMultiplier * CoachIncomeMultiplier
```

Xác suất tính theo số thập phân; coach có thể tác động vào xác suất hoặc tốc độ thay vì trực tiếp tăng tiền. Thu nhập toàn đội là tổng thu nhập các NPC. Tất cả thông số trên chỉ để thử nghiệm.

## 7. Inventory, Skin & Mutation

Một nhân vật có hai chức năng độc lập: Deploy NPC kiếm tiền và Equip Skin thay đổi ngoại hình người chơi. Có thể sử dụng đồng thời.

Collection Index lưu vĩnh viễn những nhân vật đã khám phá, kể cả khi bán NPC. Skin không ảnh hưởng điểm minigame; skin hiếm có thể thêm animation, aura, hiệu ứng ném riêng.

Duplicate: giữ trong inventory, deploy nhiều bản giống nhau hoặc bán lấy Cash. Merge/nâng sao để update sau.

| Mutation | Income multiplier (thử nghiệm) |
|---|---:|
| Normal | x1 |
| Golden | x2 |
| Diamond | x4 |
| Galaxy | x8 |

Mutation roll ngẫu nhiên cùng nhân vật; tái sử dụng model, thay material, màu và hiệu ứng.

## 8. House Progression

Tầm nhìn 20 level, 6 nhóm kiến trúc; không cần 20 model riêng.

| Tier | Level | NPC slots (đề xuất) | Ngoại hình |
|---|---|---|---|
| Broke Life | 1–3 | 1–3 | Nhà gỗ nhỏ, sân đất, rổ cũ |
| Working Life | 4–6 | 4–6 | Nhà cơ bản, sân bê tông, hàng rào |
| Comfortable Life | 7–9 | 7–9 | Nhà hiện đại, sân có đèn |
| Rich Life | 10–12 | 10–12 | Biệt thự, sân chuyên nghiệp |
| Millionaire Life | 13–16 | 13–16 | Dinh thự, khu huấn luyện |
| Billionaire Life | 17–20 | 17–20 | Dinh thự xa hoa, sân cao cấp |

Mỗi level có thể mở slot, nâng sân, thêm trang trí, coach hoặc khoảng cách ném. Mỗi vài level mới đổi kiến trúc lớn. MVP: 10 level và 3 model nhà; level 10 dùng biến thể modular nếu cần.

## 9. Basketball Shop

8 bóng đề xuất: Classic, Street, Ice, Flame, Golden, Toxic, Galaxy, Divine.

Mỗi bóng có Luck, Power, giá và yêu cầu mở khóa. Dùng một mesh chung, thay texture, material, particle. Bóng tốt giúp săn nhân vật hiếm hơn.

## 10. Coach System

Mỗi plot có một coach được trang bị; mua bằng Cash, yêu cầu level nhà tương ứng. Dùng chung rig Roblox.

| Coach | Tác dụng |
|---|---|
| Rookie Coach | Giảm Miss |
| Street Coach | Tăng Accuracy |
| Speed Coach | Giảm thời gian giữa các cú ném |
| Professional Coach | Tăng Great |
| Elite Coach | Tăng Perfect |
| Legendary Coach | Kết hợp nhiều buff |
| Divine Coach | Buff toàn đội cao cấp |

MVP chọn 5 coach trong danh sách; thông số cụ thể chưa chốt.

## 11. Central Minigame — Basketball Shootout

Solo minigame ở trung tâm; tái sử dụng shooting system tại nhà.

- Mỗi lượt 30 giây; ném liên tục bằng timing bar.
- Ném trúng liên tiếp tăng combo; Miss mất combo.
- Mọi người có điều kiện ném giống nhau; skin và trang bị không tạo lợi thế điểm số.
- Kết thúc cập nhật điểm, kỷ lục cá nhân, leaderboard; có thể thưởng Cash.
- Không PvP vật lý, chuyền bóng, cướp bóng hoặc AI đối thủ.

| Result | Points (thử nghiệm) |
|---|---:|
| Miss | 0 |
| Bad | 25 |
| Good | 50 |
| Great | 100 |
| Perfect | 200 |

## 12. Multiplayer & Social Features

| Tính năng | Giai đoạn |
|---|---|
| Tham quan nhà | Release |
| Equip Skin | Release |
| Collection Index | Release |
| Rare Character Announcement | Release |
| Xem người khác chơi minigame | Release |
| Server Leaderboard | Release |
| Global Leaderboard | Release hoặc Update 1 |
| Thách đấu điểm số 1v1 | Update sau |
| Trading | Update sau |
| Gifting | Update sau |

Tương tác đến từ so sánh tài sản, khoe nhân vật, skin và cạnh tranh điểm số.

## 13. Economy & Currency

Chỉ một loại tiền chính: Cash.

- Sources: NPC shooting, bán nhân vật, minigame rewards.
- Sinks: house upgrades, basketball purchases/upgrades, character upgrades, coach purchases.
- Chưa thêm Gem, Energy, Ticket hoặc Training Point.

Giá mua, tốc độ progression, phần thưởng minigame, offline income (nếu có) và công thức nâng cấp cần balancing riêng.

## 14. UI/UX Design

| UI | Mục đích | Ưu tiên |
|---|---|---|
| Main HUD | Cash, Income/s, shortcut | P0 |
| Shooting UI | Timing, feedback | P0 |
| Character Reveal | Nhân vật nhận được | P0 |
| Inventory | Quản lý NPC | P0 |
| Deploy UI | Đặt NPC vào slot | P0 |
| House Upgrade | Nâng cấp nhà | P0 |
| Basketball Shop | Mua và trang bị bóng | P0 |
| Collection Index | Sưu tập | P1 |
| Skin Selection | Trang bị ngoại hình | P1 |
| Coach Shop | Mua coach | P1 |
| Minigame UI | Time, Score, Combo | P1 |
| Leaderboard | Xếp hạng | P1 |
| Settings | Âm thanh, hiệu ứng | P1 |

Typography đậm, màu rõ, icon đơn giản, nút lớn phù hợp mobile. Dùng ViewportFrame cho thumbnail nhân vật thay vì render ảnh thủ công.

## 15. Technical Architecture

```text
ReplicatedStorage
├── Shared
│   ├── Config
│   │   ├── Characters
│   │   ├── Rarities
│   │   ├── Basketballs
│   │   ├── Coaches
│   │   ├── HouseLevels
│   │   └── Mutations
│   ├── Types
│   └── Utils
├── Assets
└── Remotes
ServerScriptService
├── Services
│   ├── PlayerDataService
│   ├── PlotService
│   ├── ShootingService
│   ├── CharacterService
│   ├── InventoryService
│   ├── EconomyService
│   ├── NPCService
│   ├── UpgradeService
│   ├── CoachService
│   ├── SkinService
│   └── MinigameService
└── ServerMain
StarterPlayer
└── StarterPlayerScripts
    ├── Controllers
    │   ├── ShootingController
    │   ├── CharacterController
    │   ├── PlotController
    │   ├── MinigameController
    │   └── UIController
    └── ClientMain
ServerStorage
├── CharacterModels
├── HouseModels
└── BasketballModels
Workspace
├── Map
├── PlayerPlots
└── SocialHub
```

- Server quyết định RNG, tiền thưởng, inventory, quyền sở hữu và kiểm tra phiên ném/cooldown. Không tin trực tiếp kết quả Perfect hoặc Cash từ client.
- Client phụ trách input, timing UI, animation, hiệu ứng. Server xác thực timestamp và trạng thái hợp lệ; timing vẫn cần kiểm thử latency và chống gian lận.
- NPC: server xác định kết quả và thu nhập; client hiển thị quỹ đạo tương ứng, không cần mô phỏng vật lý thật cho mọi bóng.
- Kiểm thử tải dài hạn với 8 người × 20 NPC = 160 NPC.
- Nội dung mở rộng qua config thay vì hardcode.

## 16. Asset Production Plan

| Asset | MVP | Tái sử dụng |
|---|---:|---|
| Map | 1 | Không thêm biome |
| Player Plot | 1 | Clone cho mọi người |
| House Models | 3 | Modular, mở rộng thành 6 nhóm |
| Basketball Hoop | 2–3 | Đổi màu/material |
| Basketball Mesh | 1 | Nhiều texture |
| Character Base Rig | 1 | Dùng chung mọi nhân vật |
| Characters | 20–30 | Outfit, tóc, phụ kiện |
| Coaches | 3–5 | Chung character rig |
| Shooting Animation | 1–2 | Chung NPC và player |
| Mutation Effects | 3 | Chung mọi nhân vật |
| Minigame Court | 1 | Nhân bản |

Không model từng nhân vật từ đầu trong Blender. Test animation trên R6/R15 blocky trước khi chọn rig. Ưu tiên asset đồng nhất, đơn giản, có quyền sử dụng phù hợp.

## 17. Development Roadmap

### Phase 1 — Foundation
- [ ] Khởi tạo project, services và config.
- [ ] Graybox map, spawn, 8 plot.
- [ ] Player data và plot ownership.
- [ ] Cash cơ bản.

### Phase 2 — Core Shooting
- [ ] Tương tác với sân bóng.
- [ ] Timing bar PC/mobile.
- [ ] 5 kết quả Miss đến Perfect.
- [ ] Animation và quỹ đạo bóng.
- [ ] Âm thanh, feedback, cooldown.
- [ ] Server validation.

### Phase 3 — Character RNG
- [ ] Character config, rarity pool.
- [ ] Luck system.
- [ ] Roll và reveal.
- [ ] Inventory và duplicate.
- [ ] 5 nhân vật thử nghiệm.

### Phase 4 — Idle Tycoon
- [ ] NPC deployment.
- [ ] NPC shooting probability.
- [ ] Passive income.
- [ ] Bán và nâng cấp NPC.
- [ ] House upgrade và slots.
- [ ] Basketball Shop.

### Phase 5 — Collection & Social
- [ ] Collection Index.
- [ ] Equip Skin.
- [ ] Mutation system.
- [ ] Coach system.
- [ ] Rare character announcements.
- [ ] Solo Shootout minigame.
- [ ] Server leaderboard.

### Phase 6 — Art & Content
- [ ] Hoàn thiện map đơn giản.
- [ ] House models và sân bóng.
- [ ] 20–30 nhân vật chính thức.
- [ ] Ball textures và effects.
- [ ] UI polish.
- [ ] Sound effects.

### Phase 7 — Testing & Release
- [ ] Data saving, reconnect test.
- [ ] Mobile performance test.
- [ ] Multiplayer stress test.
- [ ] Economy balancing.
- [ ] Tutorial và onboarding.
- [ ] Game icon, thumbnail, description.
- [ ] Publish và analytics.

## 18. MVP Scope

| Nội dung | MVP | Dài hạn |
|---|---|---|
| House Levels | 10 | 20+ |
| House Models | 3 | 6+ |
| Characters | 20–30 | 100+ |
| Basketballs | 8 | 30+ |
| Coaches | 5 | 15+ |
| Mutations | 3 biến thể ngoài Normal | 5+ |
| Map | 1 | 1 hoặc mở rộng |
| Minigame | 1 | Thêm nếu cần |
| Trading, PvP, Rebirth, Merge | Không | Có thể |

Đây là mục tiêu đề xuất, không phải số lượng bắt buộc; nếu tiến độ chậm, ưu tiên giảm content trước khi mở rộng thời gian làm đồ họa.

## 19. Monetization

Sau khi core gameplay ổn định: VIP cosmetics, inventory slots, skin, hiệu ứng ném, trang trí nhà, tiện ích không làm mất công bằng minigame. Không bán trực tiếp nhân vật mạnh nhất ngay từ đầu. Nếu triển khai lượt roll hoặc luck boost trả bằng Robux, kiểm tra chính sách paid random items hiện hành của Roblox trước khi phát hành.

## 20. Post-release Metrics

| Metric | Mục đích |
|---|---|
| Average Session Time | Độ hấp dẫn gameplay |
| D1 / D7 Retention | Khả năng giữ chân |
| Shots per Session | Mức độ hấp dẫn cơ chế ném |
| First Character Time | Tốc độ nhận thưởng đầu tiên |
| House Level Distribution | Điểm nghẽn progression |
| Minigame Participation | Giá trị khu trung tâm |
| Skin Equip Rate | Giá trị sưu tập |

## 21. Nguyên tắc phát triển

1. Gameplay first, graphics second.
2. Tái sử dụng asset và animation.
3. Nội dung mới mở rộng bằng config.
4. Không thêm tính năng chỉ vì game khác có.
5. Hoàn thành loop trước khi polish.
6. Phát hành sớm, cập nhật dựa trên dữ liệu.
7. Không tự mở rộng scope khi MVP chưa hoàn thành.

**Vertical slice đầu tiên:** baseplate + một chiếc rổ + một quả bóng + nhân vật Roblox mặc định. Hoàn thiện vòng lặp Ném bóng → Nhận nhân vật → Đặt NPC → NPC tự ném → Kiếm tiền → Mở thêm slot. Chỉ đầu tư đồ họa khi vòng lặp này đủ thú vị.

## 22. Các quyết định chưa chốt

Tên chính thức, rig R6/R15, công thức luck, giá và tốc độ progression, tỷ lệ mutation, công thức combo, phần thưởng minigame, giới hạn inventory và offline income. Các con số minh họa trong tài liệu không phải cấu hình production cuối cùng.

> Ghi chú: Tài liệu chuyển kế hoạch đã thảo luận sang Markdown thuần để dễ dùng trong repository hoặc gửi Claude. Các hình minh họa và widget tương tác trong bản chat được thay bằng mô tả, bảng và sơ đồ Mermaid.
