# NPC Character Pipeline — Nghiên cứu & đề xuất hướng hình ảnh

Ngày: 2026-11-28 · Trạng thái: **đề xuất, chưa sửa code** (BallerRig / NPCService / ShotVisualizer chưa bị đụng tới)

> Lưu ý nguồn: brief nói có ảnh đính kèm nhưng tin nhắn không có ảnh. Phần nhận xét dựa trên các screenshot trước đó (lineup DevLineup, v2_slot_unlocked, ảnh 2 game RNG anime bạn gửi, avatar của bạn đứng cạnh NPC).

---

## 1. Kết quả nghiên cứu & nguồn

### 1.1 Video YouTube — **không xem được nội dung**
Mình không truy cập được nội dung thực của cả 3 video. Trang tải về chỉ có tiêu đề, không có mô tả, chapter hay transcript. **Mình không giả vờ đã xem.** Chỉ biết tiêu đề:

| Link | Tiêu đề (từ trang) |
|---|---|
| youtube.com/watch?v=6YlWYGVo7KI | "How to 3D Model Roblox Characters (Blender Tutorial)" |
| youtube.com/watch?v=VdvVgb0bj5M | "How to Create your own 3D avatar in Blender and Rig / Animate it in Roblox Studio." |
| youtube.com/watch?v=kpALOtLhX-Q | "How To Render Roblox Characters In Blender! \| Step By Step Tutorial" |

Tiêu đề cho thấy luồng chung là: model nhân vật Roblox trong Blender → rig/animate trong Studio. Video 3 là về **render ảnh** (thumbnail/ảnh quảng cáo), không phải về in-game. Nếu bạn muốn mình dùng chi tiết từ video, cần bạn tóm tắt hoặc gửi timestamp/ảnh chụp các bước.

### 1.2 Tài liệu Roblox chính thức (đã đọc, HTTP 200)

**Rig Generator** (`studio/rig-builder`)
- Tab Avatar/Home → Character → chèn rig R6 (6 mesh) hoặc **R15 (15 mesh)**, hoặc rig avatar của chính tài khoản bạn kèm phụ kiện.
- Clothing và layered accessory chỉ chạy trên R15.

**R15 body spec** (`avatar/character-bodies/specifications`)
- 15 mesh: Head, UpperTorso, LowerTorso, Left/Right UpperArm, LowerArm, Hand, Left/Right UpperLeg, LowerLeg, Foot.
- Cây xương: Root → HumanoidRootNode → LowerTorso → UpperTorso → Head/Arms; LowerTorso → Legs.
- Ngân sách tam giác:
  - Head 4000
  - Torso 1750
  - Mỗi tay/chân 1248
  - Tổng 10.742
- Texture tối đa 2048².
- Tối đa 4 bone influence/vertex.
- Có các attachment chuẩn: Hat, Hair, FaceFront/Center, Neck, BodyFront/Back, Waist*, Shoulder/Collar, **RightGrip/LeftGrip**, Foot.

**Rig a humanoid model** (`art/modeling/rig-a-humanoid-model`)
- Blender: dùng template `Rig_and_Attachments_Templates.zip`.
- Gán 15 mesh vào 1 armature, mỗi mesh 100% vào vertex group của bone tương ứng.
- Bone Root/HumanoidRootNode không được có influence.
- Export FBX.

**Avatar Setup** (`avatar-setup`)
- Tự động làm các việc sau từ một Model MeshPart:
  - rig R15
  - skin
  - FACS facial rig
  - cage
  - chia 15 phần
  - attachment
- Preset **"Development Avatar"** được ghi rõ là dành cho NPC/starter character. Preset này ít ràng buộc hơn Marketplace và có thể tắt giảm tam giác.

**Resources / Project files** (`avatar/resources`, `art/modeling/project-files`)
- Mannequin: **ClassicMannequin.fbx**, Rthro, Rthro Slender. Đây là mesh tham chiếu kích thước, không import thẳng.
- Template:
  - Rig_and_Attachments
  - Clothing_Cage
  - Body_Cage
  - Combined (dạng .blend/.ma/.fbx)
- Body mẫu: **Blocky** (.fbx, đầu animatable, có cage), HipToBeSquare (blocky PBR), Lola, Fish Person, Goblin…
- Template đầu: Round, Square, Muzzle, Anime, Stylized…
- Add-on Blender: Studio Plugin (upload từ Blender), Validation Tool, Calisthenics Tool (test skin).

**Rigid accessories** (`avatar/rigid-accessories` + specifications/export)
- 1 mesh, **≤ 4k tam giác**, kín (watertight), 1 material, UV trong 0–1, texture ≤ 2048².
- Kích thước tối đa theo loại, ví dụ Classic: Hat 3×4×3, Hair 3×5×3.5, Back 10×7×4.5 stud.
- Attachment theo tên: HatAttachment, HairAttachment, FaceFrontAttachment, NeckAttachment, BodyBackAttachment, WaistBackAttachment…
- Accessory Fitting Tool tự tạo Accessory + attachment.

**Export requirements** (`art/modeling/export-requirements`)
- Blender FBX:
  - Path Mode Copy + Embed Textures
  - Apply Scalings = **FBX Unit Scale**
  - tắt Add Leaf Bones
  - tắt Bake Animation
  - apply modifier trước khi export
- Ảnh minh hoạ ghi scale .01. Con số này lấy từ caption ảnh, cần kiểm lại khi làm thật.
- Mỗi mesh ≤ 20k tam giác.
- PBR qua SurfaceAppearance: albedo, normal (OpenGL), roughness, metalness, emissive mask.
- Trang texture có 2 con số mâu thuẫn (4096 vs 1024), cần kiểm khi làm thật.

**VFX** (`effects/particle-emitters`, `beams`, `trails`)
- ParticleEmitter flipbook:
  - `FlipbookLayout` = None / Grid2x2 / Grid4x4 / Grid8x8 / Custom
  - `FlipbookFramerate` tối đa 30 fps
  - `FlipbookStartRandom`
  - Ví dụ chính thức: ảnh 1024² chia 8×8.
- Client **tự tắt flipbook khi thiếu bộ nhớ** (điện thoại cũ).
- Giới hạn: Rate tối đa 400/s (mobile 100/s), Lifetime ≤ 20 s.
- Tốn chi phí: overdraw và hạt to.
- Các thuộc tính khác: `LightEmission` 0 = blend thường, 1 = additive. `Squash`, `Orientation` (VelocityParallel… dùng cho tia/streak), `ZOffset`.
- Beam: 2 attachment, CurveSize0/1 (bezier), Width0/1, TextureMode, FaceCamera.
- Trail: tương tự, có Lifetime.
- Docs khuyên test ở Editor Quality Level thấp nhất và cao nhất.

**HumanoidDescription / Players** (`reference/...`)
- `Players:CreateHumanoidModelFromDescriptionAsync(desc, RigType.R15)` tạo Model từ mô tả:
  - scale: Height/Width/Depth/Head/BodyType/Proportion
  - Shirt/Pants/GraphicTShirt
  - Face, body part IDs, màu từng phần
  - accessory theo slot
  - animation mặc định
- Bản không-Async đã deprecated.

**Animation** (`animation/using`)
- Humanoid → Animator → `LoadAnimation` → `Play`.
- Rig không Humanoid → **AnimationController + Animator**.
- *Kiến thức chung, docs trang này không ghi:* animation asset phải thuộc **chủ sở hữu experience** (tài khoản hoặc group) thì mới chạy trong game published. Đây là rủi ro lớn khi sau này chuyển game sang group.

### 1.3 Cách các dev Roblox thường làm NPC sưu tầm
*Đây là kiến thức chung, chưa xác minh từng game cụ thể trong phiên này.*

- Nhân vật là **Model dựng sẵn** (R15 hoặc rig custom có Motor6D), lưu trong ReplicatedStorage/ServerStorage, `Clone()` lúc chạy. Không dựng bằng code từ Part.
- Thân thường là R15 chuẩn (blocky hoặc mesh body). Bản sắc nhân vật đến từ 3 nguồn:
  - accessory MeshPart model trong Blender (tóc, mũ, giáp, cánh, vũ khí)
  - texture quần áo (classic Shirt/Pants 585×559, hoặc texture vẽ thẳng lên MeshPart)
  - **decal mặt vẽ tay**
- Animation làm bằng Animation Editor hoặc Moon Animator trên rig R15. Code chỉ gọi `Play()` và nghe marker.
- VFX dùng bộ texture flipbook tự vẽ hoặc mua, kết hợp:
  - mesh effect (vòng, khiên, sóng xung kích quay bằng TweenService/CFrame)
  - Beam cho tia sáng/ruy băng năng lượng
  - Trail cho tay/chân
  - Highlight làm viền (outline) cho hàng hiếm/lúc reveal
- Game RNG kiểu anime (2 ảnh bạn gửi) phân hạng chủ yếu bằng **silhouette + aura nhiều lớp + vòng dưới chân + đổi chất liệu**. Đổi màu chỉ là phần phụ.

---

## 2. Vì sao NPC hiện tại trông như demo

Tự phê bình, không bào chữa:

1. **Mọi thứ là Block Part.**
   - Đầu là hộp 1.3 stud, trong khi đầu Roblox cổ điển là mesh bo tròn.
   - Tóc là các khối chồng lên nhau.
   - Kính, ria, cà vạt, áo khoác là tấm mỏng dán lên.
   - Đây đúng anti-pattern trong brief: "primitive-cube hair, rectangular heads".
2. **Tỷ lệ không phải R15.** Mình tự đặt THIGH/SHIN/UPPER/FORE và độ rộng chi, nên:
   - hở khớp, các đoạn tách rời
   - không giống Roblox mà giống búp bê khối
   - Avatar thật của bạn đứng cạnh NPC là thấy lệch ngay.
3. **Mặt vẽ bằng Frame trong SurfaceGui.** Nhìn như sticker UI: nét dày, không có highlight hay bóng, không có phong cách vẽ tay.
4. **Không có texture/chất liệu.**
   - Toàn SmoothPlastic màu phẳng.
   - Áo đấu chỉ có màu + số; không có đường may, viền, logo đội, nếp vải.
5. **Rarity = màu + emitter mặc định + hộp ForceField.**
   - Particle dùng texture built-in (`sparkles_main`, `fire_main`) nên nhìn quen và rẻ.
   - "AuraShell" ForceField chính là "transparent box as aura" mà brief cấm.
   - Ở Q1 particle gần như mất.
6. **Không có Humanoid/Motor6D/Animator.**
   - Mọi động tác là toán CFrame viết tay (crouch/armL/elbowR…), nên cứng và thiếu follow-through/overshoot.
   - Không dùng được Animation Editor.
   - Không gắn được accessory chuẩn.
   - Không tái dùng được animation hay skin của người chơi.
7. **Ngoại hình được "tác giả hoá" bằng chuỗi hex trong Catalog.**
   - Không ai (kể cả artist) chỉnh trực quan được.
   - 100 nhân vật × vài tham số màu = 100 biến thể na ná nhau. Đổi màu không tạo silhouette mới.
8. **Chưa từng benchmark đúng cách.** Lineup chụp ở sân Shootout với camera gần, chưa chụp trong plot thật ở khoảng cách camera gameplay, cạnh avatar người chơi.

Cái **giữ lại được**: phần gameplay không phụ thuộc hình ảnh. Đó là:
- RNG/recruitment, income, hoop, slot
- DataStore (inventory chỉ lưu `id`)
- ShotArc / thời gian ném

Đổi pipeline hình ảnh **không cần migrate dữ liệu**.

---

## 3. So sánh 4 pipeline

Thang 1–5 (5 = tốt nhất). Chi phí: 5 = rẻ.

| Tiêu chí | A. Part procedural (hiện tại) | B. R15 base + mesh/clothing/accessory | C. Mannequin → Blender full body | D. Hybrid (R15 native + module Blender + lắp bằng config) |
|---|---|---|---|---|
| Chất lượng hình | 1–2 (trần thấp) | 4 | 5 nếu artist giỏi | 4–5 |
| Đúng "chất Roblox" | 1 | 5 | 3 (dễ trôi khỏi blocky) | 5 |
| Tương thích animation ném | 2 (toán tay) | 5 (Animator, animation R15 dùng chung) | 3–4 (mỗi body phải skin chuẩn) | 5 |
| Làm ~100 nhân vật | 4 (chỉ nhập số) | 3 | 1 (100 body = 100 lần model + skin) | 4 (đa số chỉ ráp module) |
| Hiệu năng 80 NPC | 4 | 3 (Humanoid, cần tối ưu) | 3 | 4 (Humanoid tắt state machine + LOD FX) |
| Tái sử dụng | 2 | 4 | 2 | 5 (module dùng chéo, kể cả skin người chơi) |
| Chi phí sản xuất/bảo trì | 4 lúc đầu, rồi tắc | 3 | 1 | 3 lúc đầu, rẻ dần |

---

## 4. Khuyến nghị: **Pipeline D (Hybrid)**, xương sống là B

- **Thân** dùng R15 blocky native, nguồn là Rig Generator R15 Block hoặc reference body "Blocky".
  - Có đầu Roblox nhận ra ngay, tay chân đơn giản.
  - Chạy được mọi animation R15.
  - Body variant (Slim/Bulky/Short) lấy bằng scale, không model lại.
- **Bản sắc** nằm ở 4 thứ:
  - decal mặt vẽ tay
  - quần áo texture (classic Shirt/Pants theo bộ palette đội)
  - accessory MeshPart từ Blender (tóc, mũ, kính, cánh, vương miện, áo choàng)
  - với Secret/Divine: đầu custom hoặc SurfaceAppearance đặc biệt
- **Chỉ dùng Blender cho phần đắt giá:** tóc, mũ, phụ kiện silhouette, đầu thú (Dunky Duck), mesh VFX (vòng, hào quang, cánh năng lượng). Không model lại 100 thân.
- **Lắp ráp bằng config:** Catalog trỏ tới *key* trong thư viện asset, không chứa hình học. Một module `BallerAssembler` clone rig gốc và gắn module theo key.
- **Animation** làm bằng Animation Editor trên rig R15:
  - Idle, Dribble, Crossover, BetweenLegs, SetShot, JumpShot, Fadeaway, Celebrate…
  - Có **marker "Release"** để đồng bộ với ShotArc.
  - Ball gắn vào `RightGripAttachment`.

Lý do chọn D thay vì B thuần:
- B thuần (chỉ dùng hair/hat có sẵn) sẽ ra 100 nhân vật trông như avatar người chơi bình thường. Hàng hiếm không có silhouette riêng, trái yêu cầu "rarity phải đổi silhouette".
- C quá đắt cho 100 nhân vật, và dễ mất chất blocky.

---

## 5. Đề xuất base dùng chung + thư viện module

```
ReplicatedStorage/BallerAssets/
  Rigs/        BlockyR15            (1 rig gốc: Humanoid + Animator + 15 MeshPart + Motor6D)
  Heads/       Classic, Duck, Robot, Skull, VoidMask, ...   (đầu thay thế cho 31 nhân vật non-human)
  Faces/       Decal key -> asset id  (Smile, Grin, Determined, Smug, Sleepy, OldMan, Fierce...)
  Clothing/    Shirt/Pants template theo "cut" (Jersey, Hoodie, Tracksuit, Coat...) × palette
  Hair/        Accessory (HairAttachment)
  Hats/        Accessory (HatAttachment)
  FaceAcc/     kính, ria, khẩu trang (FaceFrontAttachment)
  Body/        cánh, áo choàng, dây chuyền, đai (BodyBack/Neck/Waist)
  FX/          preset ParticleEmitter (flipbook), Beam, Trail, mesh effect, Highlight
  Animations/  Animation objects (asset id) theo họ anim (12 họ hiện có)
```

**Schema Catalog đề xuất.** Thêm trường `look`; giữ `v` cũ để fallback trong lúc chuyển.

```lua
look = {
  body = "Normal",               -- scale preset: Normal / Slim / Bulky / Short
  skin = "#E8B48A",
  head = "Classic",              -- hoặc "Duck"
  face = "Determined",
  hair = { "Hair_Flat01", "#2B1B10" },
  outfit = { cut = "Jersey", palette = "RedWhite", number = 7 },
  acc = { "Head_Headband01", "Face_Shades01" },
  fx = "Legendary_Wind",         -- preset FX theo tier, không phải hex
}
```

**Thang rarity:** silhouette, trang phục và FX đều tăng, không chỉ màu.

| Rarity | Silhouette | Trang phục | FX gameplay |
|---|---|---|---|
| Common | thân chuẩn, tóc thường | jersey cơ bản / đồ thường | không |
| Uncommon | + 1 phụ kiện nhỏ | jersey có viền, logo | không |
| Rare | 1 phụ kiện nổi (headband, kính, mũ ngược) | theme rõ (Dunky Duck: đầu vịt) | trail nhẹ khi ném |
| Epic | 2 phụ kiện, tóc đặc trưng | costume bán phần (áo khoác, găng) | vòng sàn mờ khi ném |
| Legendary | **mảnh silhouette lớn** (cánh nhỏ, áo choàng, tóc to) | không cần jersey | aura flipbook 1 lớp + vòng sàn |
| Mythic | silhouette + chất liệu đặc biệt (SurfaceAppearance emissive) | trang phục chủ đề | aura 2 lớp + ruy băng beam |
| Secret | thân "lệch chuẩn" (void, glitch, mặt nạ, mắt phát sáng) | texture tối/nhiễu | khói tối flipbook + méo/viền Highlight |
| Divine | bộ đầy đủ: vương miện/hào quang mesh, vòng xoay, áo dài | vàng/trắng, PBR kim loại | tia sáng beam + vòng mặt trời + flare |

**Ngân sách FX, tách 3 ngữ cảnh:**

| Ngữ cảnh | Giới hạn mỗi nhân vật | Ghi chú |
|---|---|---|
| Gameplay (plot, tới 80 NPC) | ≤ 2 emitter, tổng Rate ≤ 15/s, chỉ Legendary+; flipbook ≤ 512² | LOD: plot của mình full, plot người khác giảm một nửa, > 80 stud tắt emitter, chỉ giữ mesh ring |
| Showcase (Inventory, hub) | ≤ 5 emitter + 1 beam + Highlight | chỉ 1–8 nhân vật cùng lúc |
| Recruitment reveal | không giới hạn gắt, ~2–3 s, 1 nhân vật | flipbook 1024² 8×8, sóng xung kích mesh, beam tia sáng, rung camera |

---

## 6. Workflow Blender ↔ Studio

1. **Tham chiếu:**
   - Tải Rig_and_Attachments_Templates + ClassicMannequin.fbx + body "Blocky" từ trang Avatar Resources.
   - Mở trong Blender: `D:\blender.exe`, máy đang có bản 5.x. Docs được test trên 3.0 nên cần thử FBX export trên 5.x.
2. **Model accessory** quanh mannequin:
   - Một mesh, mục tiêu cho NPC là **300–1500 tam giác** (giới hạn 4k).
   - Bevel mềm, khối chắc, kiểu blocky. Không chồng khối vuông.
   - 1 material, UV 0–1, texture 256–512 (hero 1024).
3. **Export FBX:**
   - Path Mode Copy + Embed Textures
   - Apply Scalings = FBX Unit Scale
   - không Leaf Bones, không Bake Animation
   - apply modifier
   - Đặt tên `Hair_Flat01`, `Head_Duck01`…
4. **Studio:**
   - 3D Importer, Rig Scale = **Default (Classic)**.
   - Accessory Fitting Tool → Accessory + attachment đúng tên.
   - Lưu vào `BallerAssets/...`, nên để dạng **Package** để cập nhật đồng loạt.
5. **Đầu custom / thân đặc biệt:** Avatar Setup với preset **Development Avatar**, tắt Reduce triangle count.
6. **Texture 2D** (mặt, quần áo, flipbook) upload qua Asset Manager và chờ moderation.
7. **Kiểm tra:** Blender Validation Tool. Trong Studio, chạy Check Body/Animations của Avatar Setup với animation ném.

Có thể tự động hoá bằng script Blender headless (`blender -b -P export.py`): export hàng loạt đúng setting, đếm tam giác, kiểm UV/scale.

---

## 7. Việc mình làm trực tiếp được

- Viết `BallerAssembler` lắp nhân vật từ rig R15 + key trong config.
  - Có fallback về rig cũ cho nhân vật chưa chuyển, nên game không vỡ giữa chừng.
- Lớp tương thích giữ API cũ (`Hand`, `BothHands`, `BouncePoint`, `SetFace`), để ShotVisualizer và gameplay không phải viết lại một lúc.
- Chuyển ShotVisualizer sang AnimationTrack + marker "Release"; ShotArc giữ nguyên.
- Trong Studio, tạo animation thử bằng KeyframeSequence (`KeyframeSequenceProvider:RegisterKeyframeSequence`) để test. **ID tạm này chỉ chạy trong Studio.**
- Chèn rig R15 Block bằng Rig Generator qua điều khiển Studio, lưu thành template.
- Thư viện FX:
  - preset theo tier
  - LOD theo khoảng cách/plot
  - bộ đếm ngân sách
  - vòng sàn, ring mesh, beam ruy băng, Highlight outline
- Tạo texture 2D:
  - flipbook (khói, lửa, tia, sao) sinh bằng Python
  - template mặt và quần áo 585×559
  - nhờ GPT vẽ concept/reference board rồi mình chuyển thành template
- Script Blender headless: export, kiểm tam giác, kiểm scale.
- Có thể dựng accessory đơn giản bằng Blender Python, nhưng đó lại là "procedural". Với mảnh hero (đầu vịt, cánh Air King, vương miện Solarius) nên do người model tay hoặc dùng asset có license.
- Script benchmark trong map: đặt 6 nhân vật vào plot thật, camera gameplay, ánh sáng game, chụp ảnh, đo FPS/instance/memory ở Q1 và Q10, stress test 80 NPC.

## 8. Việc cần bạn

1. **Duyệt reference/art direction.** Mình chuẩn bị board cho 6 nhân vật (GPT concept + ảnh blocky R15 thật). Bạn chọn hướng trước khi làm asset.
2. **Chốt chủ sở hữu asset:** tài khoản cá nhân hay group. Phải quyết **trước khi upload animation**, vì animation phải thuộc chủ experience. Chuyển sang group sau thì phải upload lại.
3. **Upload asset** (mesh, decal, Shirt/Pants, animation) bằng tài khoản đó, rồi đưa mình asset ID.
   - Mình không đăng nhập hay upload thay bạn được.
   - Moderation có thể mất vài phút đến vài giờ.
4. **Publish place** + bật "Enable Studio Access to API Services". Việc này cũng mở khoá test DataStore còn tồn đọng.
5. **Nguồn mảnh hero** (đầu vịt, cánh, vương miện, mũ trùm Void). Chọn một:
   - bạn hoặc artist tự model
   - thuê
   - dùng asset Creator Store có license rõ ràng (bạn tự kiểm license)
   - để mình làm bản Blender script thô làm placeholder
6. **Đánh giá benchmark cuối cùng.** Chỉ khi bạn duyệt 6 nhân vật mới chuyển 94 nhân vật còn lại.

## 9. Kế hoạch theo phase cho 6 nhân vật benchmark

| Phase | Nội dung | Ai | Cổng duyệt |
|---|---|---|---|
| P0 Quyết định | chủ sở hữu asset; board reference 6 nhân vật; rig gốc (R15 Block vs body "Blocky") | bạn + mình | bạn chọn board |
| P1 Base | rig BlockyR15 + BallerAssembler + schema `look` + lớp tương thích; Street Rookie bằng asset placeholder | mình | Street Rookie đứng đúng chỗ, ném được |
| P2 Animation | Idle/Dribble/Crossover/SetShot/JumpShot/Fadeaway + marker Release + bóng ở RightGrip; nối vào ShotVisualizer | mình (test bằng ID tạm) → bạn upload | thời gian ném & grading giữ nguyên (DevShoot 5/5) |
| P3 Common | **Street Rookie** (jersey #7 trắng/đỏ, tóc Flat mesh, mặt Determined); **Old Man Buck** (Bulky, tóc bạc mesh, kính thể thao + ria mesh, áo mù tạt #46, tất trắng) | mình + texture | so cạnh avatar người chơi |
| P4 Rare/Legendary | **Dunky Duck** (đầu vịt mesh, kính râm, headband đỏ, trail nhẹ); **Air King** (Slim, trắng/teal #34, cánh nhỏ Back accessory, giày nổi, aura gió flipbook + vòng sàn) | mảnh hero cần người model / asset | silhouette đọc được ở khoảng cách gameplay |
| P5 Secret/Divine | **Void Walker** (mũ trùm mesh, thân texture void, mắt tím phát sáng, khói tối flipbook, Highlight viền); **Solarius** (vương miện + hào quang mesh, tóc tết trắng, đồ trắng-vàng PBR, tia beam + vòng mặt trời) | như trên | khác biệt rõ với Legendary mà không cần màu |
| P6 Test trong map | 6 nhân vật trong plot thật, camera gameplay, ánh sáng game; ảnh Q1/Q10; stress 80 NPC; GPT judge + bạn duyệt | mình + bạn | **duyệt → mới làm 94 còn lại** |

## 10. Rủi ro tương thích & hiệu năng

- **Humanoid × 80.**
  - Dùng HumanoidRootPart anchored, `Humanoid.EvaluateStateMachine = false`, tắt `DisplayDistanceType`, không physics.
  - Nếu vẫn nặng: AnimationController + bake quần áo vào texture MeshPart. Classic Shirt/Pants cần Humanoid mới hiện.
  - Phải đo ở P6.
- **Không dùng layered clothing** cho NPC (WrapLayer tốn chi phí). Chỉ dùng rigid accessory + classic clothing.
- **Animation ownership:** asset phải thuộc chủ experience. ID tạm từ KeyframeSequenceProvider chỉ chạy trong Studio.
- **Moderation** làm chậm vòng lặp; có thể bị từ chối nếu ảnh giống thương hiệu thật (logo NBA/Jordan). Tránh logo thật.
- **Flipbook** bị tắt tự động trên máy yếu. Mỗi preset phải đẹp được cả khi chỉ còn mesh ring + beam.
- Rate mobile ≤ 100/s. Studio đang mô phỏng Q1 nên phải test cả Q10.
- **Đồng bộ bóng:** tay trong animation khác toạ độ toán cũ. ShotArc phải đọc vị trí RightGrip lúc marker Release, nếu không bóng bị "nhảy".
- **Scale body:** NPC anchored nên dùng `Model:ScaleTo()`. Humanoid auto-scaling không áp được khi không có physics/avatar.
- **Skin người chơi:** accessory dùng attachment chuẩn thì mặc lên player được. Nhưng:
  - avatar Rthro/dynamic head dễ lệch với accessory size Classic
  - đầu thay thế (Duck) xung đột với dynamic head (FACS)
  - Nếu có tính năng này cần preset riêng.
- **Chuyển đổi dần:** giữ trường `v` + rig cũ làm fallback đến khi đủ 100. NPCService chỉ đổi chỗ gọi `Build`.
- **Không đụng tới:** xác suất, income, hoop, slot, DataStore.
- **Số instance replicate:** rig R15 + 3–6 accessory ≈ 40–60 instance/NPC, tương đương hiện tại. MeshPart dùng chung asset được cache.
- **BillboardGui nametag × 80:** giữ MaxDistance 55, chỉ hiện Odds/Income ở plot của mình.
