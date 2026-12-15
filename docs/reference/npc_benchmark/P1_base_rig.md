# P1 — Thân R15 + lắp ráp theo config (Street Rookie)

Quyết định đầu vào:
- Hướng nhìn: **B** (blocky, mặt decal 2D). Bạn chốt ngày 2026-11-28.
- Rig gốc: R15 blocky chuẩn. Mình đang dùng theo khuyến nghị, chưa có xác nhận của bạn.

## Đã làm

- `src/ReplicatedStorage/Shared/BallerR15.lua` (mới)
  - **Server**: `Prewarm` tạo template R15 cho mỗi bản ghi Catalog có `look`, bằng `Players:CreateHumanoidModelFromDescriptionAsync`.
    - Lưu vào `ServerStorage/BallerR15Templates`.
    - `Build` chỉ clone template, không yield.
    - Bản ghi không có `look` thì vẫn dùng rig Part cũ.
  - **Tư thế**: cùng tham số với rig cũ (armL/armR, elbow, crouch, jump, lean, armSpread), áp lên `Transform` của khớp.
  - **Vị trí tay**: tính FK từ C0/C1 nên không phụ thuộc engine đã cập nhật khung hình hay chưa. Bóng lấy vị trí theo `RightGripAttachment`.
- `BallerRig.lua` thành **facade**:
  - `Build / Place / Pose / Hand / BothHands / SetFace` tự chuyển sang R15 khi model có `RigType = "R15"`.
  - ShotVisualizer và NPCService **không phải sửa** logic ném.
- `NPCService.Init` gọi `BallerR15.Prewarm(Catalog.List)`.
- `Catalog` bản ghi 001 thêm `look = { hair = 376548738, face = 7074786 }`.
- Không đụng: RNG, income, hoop, slot, DataStore. Test offline 406/0.

## Ảnh trong game (Plot_1, ánh sáng game, Studio Q1)

| Chính diện (đang dribble) | 3/4 | Khoảng cách gameplay |
|---|---|---|
| ![](P1_rookie_front_dribble.jpg) | ![](P1_rookie_three_quarter.jpg) | ![](P1_rookie_gameplay.jpg) |

## Phát hiện kỹ thuật (quan trọng cho P2–P6)

1. **Khớp R15 mới là `AnimationConstraint`, không phải Motor6D.** Đây là bản nâng cấp khớp avatar của Roblox.
   - Code hỗ trợ cả hai loại.
   - `IsKinematic = true` để khớp cứng như Motor6D. Chỉ HumanoidRootPart được anchor.
   - Cả hai loại đều nhận Animation, nên P2 dùng Animator bình thường.
2. **Thân mặc định là mesh skinned**: mesh của UpperLeg phủ cả ống chân; LowerLeg và Foot nằm khuất bên trong.
   - Không tách được quần, da, giày bằng màu từng part.
   - Tạm thời in quần short/giày bằng SurfaceGui lên hộp của part. Khi gập gối sẽ lệch nhẹ.
   - **Cách đúng là texture Shirt/Pants 585×559 (P3), cần bạn upload.**
3. **Đầu mặc định là dynamic head** (mặt nướng sẵn trong texture). Mình bỏ texture/FaceControls và gắn decal mặt 2D.
   - Mặt tạm "Check It" là item miễn phí của Roblox.
   - P3 sẽ thay bằng bộ decal mặt vẽ riêng (Determined / Hype / Smug…), và `SetFace` sẽ đổi decal.
4. **Asset miễn phí của Roblox đã kiểm** (tên, giá 0, creator Roblox) bằng `tools/DevCatalogSearch.lua` và `tools/DevAssetInfo.lua`:
   - **Tóc**:
     - 376548738 Brown Charmer Hair
     - 62234425 Brown Hair
     - 63690008 Pal Hair
     - 376524487 Blonde Spiked Hair
     - 376526888 Straight Blonde Hair
     - 451221329 True Blue Hair
     - 1103003368 Orange Beanie with Black Hair
     - 2956239660 Belle Of Belfast Long Red Hair
     - 7193454569 / 7193455510 Braided Hair Black / Red
     - 9244148336 / 9244150641 Braided Hair Blonde / Cool Brown
   - **Mặt**:
     - 144075659 Smile
     - 7699174 Silly Fun
     - 7074786 Check It
     - 7074764 Chill
     - 7075469 :-/
     - 209994875 Smiling Girl
     - 616380929 The Winning Smile
     - 7317765 Slickfang
     - 8329679 Stitchface
     - 7074893 Drool
   - Đây chỉ là placeholder. Bản cuối sẽ là mesh/decal riêng của game.
5. **Hiệu năng.** Mỗi NPC R15 có:
   - 16 part + 1 accessory
   - khoảng 22 SurfaceGui tạm cho áo và quần (sẽ về 0 khi có Shirt/Pants)
   - Humanoid với `EvaluateStateMachine = false`, không Animator
   - Chưa đo FPS 80 NPC; việc này làm ở P6.
6. **Thời gian khởi động.** Mỗi template mất một lần gọi API (khoảng 0.3–1 s). Khi đủ 100 nhân vật nên **lưu template vào place** bằng tool, không tạo lúc chạy.

## Còn thiếu so với concept B

- Mặt vẫn là mặt có sẵn của Roblox, chưa mang phong cách riêng của game.
- Quần áo in bằng SurfaceGui nên mép cứng. Cần Pants/Shirt texture thật.
- Tóc là item Roblox có sẵn, nên màu và kiểu không khớp spec.
