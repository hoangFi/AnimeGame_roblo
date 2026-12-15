# P2 — Animation R15 cho Baller

![Frames](P2_animation_frames.jpg)

*Ảnh chụp trong Play (Studio, Q1). "Gather (old pose)" là trước khi chỉnh. Bản hiện tại đưa bóng về giữa ngực, hai tay khép vào.*

## Kiến trúc

- `src/ReplicatedStorage/Shared/BallerAnims.lua`: **dữ liệu animation**.
  - Mỗi clip là một chuỗi keyframe gồm tư thế cấp cao (armR, elbowR, crouch, jump, back, slide, split, wrist…), easing (Cubic/Linear) và marker.
  - Builder đổi mỗi tư thế thành Transform của 15 khớp, rồi tạo **KeyframeSequence chuẩn Roblox**. Đây đúng là định dạng Animation Editor lưu.
  - 9 clip:
    - Idle (loop)
    - SetShot, JumpShot, Crossover, BetweenLegs, Fadeaway, Signature, Quick
    - Celebrate (khi Perfect)
  - Marker: `Push "R>L"`, `Catch "L"`, `Release`.
- `BallerR15.lua`: bộ giải tư thế có thêm `back`, `slide`, `turn`, `armIn`, `wrist`, `waist`, `head`, `tuck`, `split`. Thêm hàm `Transforms`, `LiveHand`, `PrepareTestRig`.
- `ShotVisualizer.client.lua`:
  - NPC R15 chạy **Idle**, lệch pha giữa các NPC.
  - Khi ném, phát clip theo họ động tác. **Bóng bám vị trí bàn tay thật** đọc từ engine mỗi frame:
    - nảy xuống sàn giữa Push và Catch
    - chuyển sang tay phải trong khoảng gather
    - rời tay đúng thời điểm Release, sau đó ShotArc cũ lo phần bay
  - Perfect thì phát thêm Celebrate.
  - Không có animation (game chạy thật mà chưa publish ID) thì **tự dùng lại đường procedural cũ**.
- Không đụng tới: kết quả ném (server), tiền, thời gian payout, RNG, hoop, slot.

## Trạng thái ID animation

- Trong Studio, clip được đăng ký tạm qua `KeyframeSequenceProvider:RegisterKeyframeSequence`. **ID tạm chỉ chạy trong Studio.**
- Bản publish thật cần bạn làm:
  1. Run Script `tools/DevExportAnimations.lua` (Edit mode). Tool tạo rig `BallerAnimRig` ở (0,5,-40). 9 clip đã nằm sẵn trong `ServerStorage/RBX_ANIMSAVES/BallerAnimRig`.
  2. Avatar → **Animation Editor**, chọn `BallerAnimRig`, ⋯ → Load → `Baller_SetShot`. Chỉnh tay nếu muốn (thêm overshoot, thời gian).
  3. ⋯ → **Publish to Roblox**, bằng **đúng tài khoản/group sở hữu game**. Copy ID.
  4. Dán vào `BallerAnims.PublishedIds` (ví dụ `SetShot = 1234567890`), rồi chạy `python tools/pack_scripts.py` và InstallScripts.
  5. Chạy lại `DevExportAnimations.lua` để gỡ rig khỏi workspace, rồi Ctrl+S.
- **Lưu ý khi chỉnh thời gian trong Animation Editor:** nếu dời thời điểm của Push/Catch/Release, phải sửa số tương ứng trong `BallerAnims.Clips` (dribbles / gather / release), vì code bóng đọc thời gian từ đó.

## Đã kiểm

- Play: NPC_1 (Street Rookie, SetShot) ném liên tục, không có lỗi trong Output.
  - Idle chạy.
  - Bóng nảy chạm sàn rồi về tay, gom lên ngực, rời tay ở đỉnh.
- `tools/DevPlayClips.lua` phát lần lượt SetShot, JumpShot (bật nhảy), Crossover, BetweenLegs (chân trước/sau), Fadeaway (nhảy + lùi người). Không có lỗi.
- Test offline 406/0.

## Chưa kiểm / giới hạn

- Chưa mở thử KeyframeSequence trong Animation Editor (dữ liệu là KeyframeSequence chuẩn, nhưng chưa thao tác bằng tay).
- Chưa kiểm Signature, Quick, Celebrate bằng mắt. Lỗi Lua thì không có.
- Động tác vẫn là pose do mình đặt bằng số, chưa có overshoot, secondary motion hay ease theo kiểu animator.
  - Đây là bản nền đúng định dạng để animator chỉnh.
  - Muốn đẹp kiểu NBA 2K cần người làm animation, hoặc chỉnh tay trong Animation Editor.
- Mỗi NPC chỉ có 1 Animator phía client. Chưa đo chi phí với 80 NPC (P6).
