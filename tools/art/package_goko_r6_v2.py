"""Assemble an inspection contact sheet and a real rendered 360 video, then package."""
import json,zipfile,shutil,subprocess
from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
ROOT=Path(__file__).resolve().parents[2];OUT=ROOT/'assets/exports/Goko_R6_v2'
assert len(list((OUT/'turntable_frames').glob('frame_*.png')))==48
ffmpeg=shutil.which('ffmpeg');assert ffmpeg,'ffmpeg missing'
subprocess.run([ffmpeg,'-y','-hide_banner','-loglevel','error','-framerate','8','-i',str(OUT/'turntable_frames/frame_%03d.png'),'-vf','fps=24','-c:v','libx264','-crf','18','-pix_fmt','yuv420p','-movflags','+faststart',str(OUT/'Goko_Turntable_360.mp4')],check=True)
labels=['Trước','Nghiêng trước trái','Bên trái','Nghiêng sau trái','Sau','Nghiêng sau phải','Bên phải','Nghiêng trước phải','Từ trên xuống','Từ dưới lên (ẩn sàn)','Cận tóc thái dương','Mặt trên áo (ẩn đầu, tay)']
files=sorted(OUT.glob('Review_*.png'));assert len(files)==12
font=ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf',25);small=ImageFont.truetype('C:/Windows/Fonts/arial.ttf',21)
sheet=Image.new('RGB',(2080,1880),'#e8edf4');d=ImageDraw.Draw(sheet)
d.text((24,16),'GOKO R6 V2 / 12 GÓC KIỂM TRA MODEL THẬT',font=font,fill='#263345')
d.text((24,49),'Áo cam nối qua vai • Tóc ngắn hai thái dương • Giữ nguyên thân và rig R6 gốc',font=small,fill='#4e5c6f')
for i,(f,label) in enumerate(zip(files,labels)):
 x=i%4*520;y=92+i//4*596
 im=Image.open(f).convert('RGB');im.thumbnail((500,550),Image.Resampling.LANCZOS)
 sheet.paste(im,(x+(520-im.width)//2,y+(550-im.height)//2))
 d.text((x+12,y+557),f'{i+1:02d}. {label}',font=small,fill='#263345')
sheet.save(OUT/'Goko_12Angles_Review.png')
shutil.copy2(ROOT/'assets/exports/Goko_R6_v1/Texture_Prompts.json',OUT/'Texture_Prompts.json')
report=json.loads((OUT/'Validation.json').read_text());assert all(k in report for k in ('blend','fbx','gltf'))
(OUT/'README_VI.txt').write_text('''GOKO R6 V2 — KIỂM TRA NHIỀU GÓC

Xem Goko_12Angles_Review.png để so 12 góc, hoặc Goko_Turntable_360.mp4 để
xoay quanh nhân vật. 12 ảnh Review_*.png là ảnh render model thật riêng từng góc.
Góc 10 ẩn sàn để nhìn mặt dưới; góc 12 ẩn đầu, tay và tóc để kiểm tra UV vai.

SO VỚI BẢN MẪU TRONG GAME BẠN GỬI
- Áo mẫu có áo xanh bên trong và áo cam nối qua vai. V1 bị gán toàn bộ mặt
  trên torso màu xanh. V2 có texture và UV riêng cho mặt trên và mép bo của vai.
- Tóc mẫu có các mảng ngắn ôm hai bên đầu. V2 thêm 3 lọn ngắn mỗi thái dương,
  giữ phần tóc lớn đã được duyệt. Tóc chính vẫn có khối dày hơn mẫu trong game.
- Màu da bên đầu được lấy từ mép texture mặt để giảm lệch màu ở đường nối.

FILE MODEL
- Goko_R6.blend: scene Blender, texture đã pack, camera mở ở góc nghiêng.
- Goko_R6_Rigged.fbx: mesh có xương; Goko_R6.gltf/.bin và các PNG là bản khác.
- textures/: atlas thân, mặt, texture vai. Texture tạo bằng imagegen, prompt
  gốc trong Texture_Prompts.json và Shoulder_Texture_Prompt.json.

ĐÃ KIỂM TRA
Thân gốc 545 đỉnh/1.066 tam giác, topology và trọng số giữ nguyên. Nhập lại
Blender/FBX/glTF để kiểm tra vị trí đỉnh, texture/UV và sáu xương R6. Tóc đi
theo Head, không bị tay/chân kéo. Kiểm tra các mặt vai hướng lên dùng đúng
material áo cam/cổ xanh. Validation.json chứa kết quả cụ thể.

Chưa thử trong Roblox Studio. Rig giữ tên xương từ FBX nguồn, có thể cần ánh
xạ khi dùng với Humanoid hoặc dùng AnimationController cho NPC. Đây là UV
tùy chỉnh, không phải template Classic Shirt/Pants. Chưa có ability hay VFX.
''',encoding='utf-8')
archive=OUT.parent/'Goko_R6_v2_Multiview.zip'
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
 for f in OUT.rglob('*'):
  if f.is_file() and not f.name.endswith('.blend1') and 'turntable_frames' not in f.parts:z.write(f,f.relative_to(OUT.parent))
assert zipfile.ZipFile(archive).testzip() is None
print('GOKO_V2_REVIEW_PACKAGED',archive,archive.stat().st_size)
