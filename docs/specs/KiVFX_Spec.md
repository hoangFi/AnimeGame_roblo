# KiVFX: đặc tả hiệu ứng khí (cú ném của NPC anime)

Viết theo quy trình của skill game-vfx (akillness/jeo-skills). Skill không được cài; chỉ áp dụng phương pháp.
Code: `src/ReplicatedStorage/Shared/KiVFX.lua`. Gắn vào game: `ShotVisualizer.client.lua`. Xem thử: `tools/DevKiVFX.client.lua`. Test: `python tools/test_kivfx.py`.

## 1. Effect packet
| Mục | Nội dung |
|---|---|
| Sự kiện | NPC có `fx = { type = "Ki", preset = ... }` trong Catalog ném bóng (`npcShot`) |
| Người chơi cần hiểu | "nhân vật này mạnh/đặc biệt", bóng đang mang năng lượng, cú ném vào thì nổ ở rổ |
| Engine | Roblox, client-only, ParticleEmitter + Part Neon + Trail + PointLight, texture `rbxasset://textures/particles/*` (không upload) |
| Camera | góc nhìn thứ 3 trên plot, khoảng cách 20–120 stud |
| FPS mục tiêu | 60 trên máy yếu nhất hỗ trợ (mobile) |
| Âm thanh / rung | dùng âm thanh sẵn của ShotVisualizer (Release, Swish); chưa rung camera |
| Fallback | Graphics quality thấp → tier Low; Reduced Motion → bỏ tia điện, bỏ đá văng, 1 vòng sóng, lóe sáng nhẹ |

## 2. Vòng đời (phase) và lớp chính
| Phase | Thời điểm | Lớp chính (visual weight) | Lớp phụ |
|---|---|---|---|
| Idle | luôn luôn (≤120 stud, trong ngân sách) | không có lớp chính: lửa khí mờ (độ trong 0.55) để vẫn đọc rõ dáng nhân vật | quầng sáng sau lưng, hạt lấp lánh |
| Charging | đầu cú ném → nhả bóng | quả cầu khí quanh bóng | hào quang lên 100%, vòng sóng dưới chân, bụi, tia điện (Gold), tóc vàng |
| Flight | nhả bóng → chạm rổ | vệt khí theo bóng | tia lửa nhỏ quanh bóng |
| Impact | lúc bóng vào rổ (Made, không phải Bad) — cùng lúc với âm Swish | quả cầu sáng nổ | tia toả, vòng ForceField, hạt, lóe sáng |
| Dissipate | sau Impact 0.4–1.6 s; hào quang về Idle sau Hold 1.1 s | — | — |

## 3. Ngân sách (giả thuyết ban đầu, phải đo bằng MicroProfiler)
| Hạng mục | High | Mid | Low |
|---|---|---|---|
| Hệ số tốc độ phát hạt | 1.0 | 0.75 | 0.4 |
| Hạt / hào quang khi Idle (0.3) | ~30 | ~23 | ~12 |
| Hạt / hào quang khi bung sức (1.0) | ~105 | ~80 | ~42 |
| Số hào quang hiện cùng lúc (gần camera nhất) | 10 | 7 | 4 |
| Tia điện | 12 đoạn pool/hào quang | 12 | tắt |
| Đá văng khi bung sức | 10 | 6 | 0 |
| Hiệu ứng tức thời cùng lúc | 8 | 8 | 8 |

Đỉnh lý thuyết (High): 10 × 30 (idle) + 1 × 105 (bung sức) + ~40 (bóng + nổ) ≈ 450 hạt.
Tia điện dùng pool cố định, không tạo Part mới mỗi khung hình.

## 4. Nghiệm thu (chưa làm — cần Studio)
- [ ] MicroProfiler trên thiết bị yếu: thời gian khung hình khi 10 NPC Ki đứng gần + 1 NPC ném.
- [ ] Hướng phát hạt Cylinder trên `KiAuraVolume` đúng trục đứng; `Squash` âm cho ngọn lửa dài.
- [ ] Hào quang Idle không che mặt/áo nhân vật ở 30 stud.
- [ ] Impact trùng nhịp âm Swish.
- [ ] Dọn sạch: NPC bị xoá giữa cú ném, đổi plot, lặp ném liên tục → không còn Part `KiFX`/`KiBurst` thừa.
- [ ] Bật Reduced Motion và Graphics 1–3 → thấy fallback.
