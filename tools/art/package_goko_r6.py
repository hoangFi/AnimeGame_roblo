"""Package the real prototype, source textures, prompt provenance and checks."""
from pathlib import Path
import json,zipfile
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/Goko_R6_v1'
report=json.loads((OUT/'Validation.json').read_text());manifest=json.loads((OUT/'Manifest.json').read_text())
assert all(k in report for k in ('blend','fbx','gltf'))
readme='''GOKO R6 — BẢN MODEL THỬ V1

Mở Goko_R6.blend để xem model, texture và rig trong Blender.
Goko_ThreeQuarter / Front / Back / Side.png là ảnh render từ mesh thật.

File dùng thử:
- Goko_R6_Rigged.fbx: model có rig, texture nhúng trong FBX.
- Goko_R6.gltf + Goko_R6.bin + các PNG cùng thư mục: bản glTF đầy đủ.
- textures/: texture thân và mặt được tạo bằng imagegen theo concept Goko V2.
- Texture_Prompts.json: nguyên văn prompt và phương thức tạo texture.
- Manifest.json, Validation.json: thông số và kết quả kiểm tra.

Thân dùng đúng file Reference_R6_Rigged.fbx bạn cung cấp: 545 đỉnh, 1.066 tam
giác, vị trí đỉnh, topology, trọng số và nhóm xương được giữ nguyên. Chỉ UV
và material thay đổi. Tóc là mesh riêng, có trọng số Head.
Trang phục, cơ tay, huy hiệu H và giày navy đều là chi tiết trên texture.
Không thêm tay/cơ nổi, bàn tay rời, giày mesh hay nếp áo nổi.

Kiểm tra đã qua:
- File Blender vẫn giữ fingerprint hình học/skin gốc.
- Nhập lại FBX và glTF, so vị trí đỉnh với R6 gốc, UV/texture/weights đầy đủ.
- Thử sáu xương Torso, Head, Left/Right Arm, Left/Right Leg.
- Tóc đi theo đầu; động tác tay/chân không kéo tóc.

Roblox:
- Dùng 3D Importer để nhập Goko_R6_Rigged.fbx như NPC skinned mesh.
- Rig giữ tên xương từ FBX nguồn; không khẳng định tự nhận Humanoid/R6 avatar.
  Có thể cần ánh xạ xương hoặc AnimationController khi nối với code game.
- Texture dùng UV tùy chỉnh, không phải mẫu áo/quần Classic Shirt/Pants.
- Chưa import hoặc kiểm tra trong Roblox Studio do lỗi đăng nhập.
- Chưa có animation ném bóng, ability hay VFX trong bản thử này.
'''
(OUT/'README_VI.txt').write_text(readme,encoding='utf-8')
archive=OUT.parent/'Goko_R6_v1_Model.zip'
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
 for f in OUT.rglob('*'):
  if f.is_file() and not f.name.endswith('.blend1'):z.write(f,f.relative_to(OUT.parent))
assert zipfile.ZipFile(archive).testzip() is None
print('GOKO_PACKAGE_READY',archive,archive.stat().st_size,'triangles',manifest['bodyTriangles']+manifest['hairTriangles'])
