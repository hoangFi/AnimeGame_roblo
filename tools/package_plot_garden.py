"""Validate and package the decor-only plot revision and comparison gallery."""
import hashlib
import json
import math
import shutil
import sys
import zipfile
import xml.etree.ElementTree as ET
from pathlib import Path
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/exports/PlotGardenV5'
expected={
 'src/ReplicatedStorage/Shared/ShootingStation.lua':'7E600C0EC85ADCA291B8D6DCD9A03157DCBF41980FE9BB2E586F0513E6E7DD71',
 'src/ReplicatedStorage/Shared/Config/StationStyles.lua':'B0F6FAD53E304D7844EFD0E6A831F1E7F37A7E7B408B466D1E460B05CFF35A56',
}
for path,digest in expected.items():
 assert hashlib.sha256((ROOT/path).read_bytes()).hexdigest().upper()==digest,'An authored station source changed'
for name in ('BasketballShop','CoachShop'):
 doc=ET.parse(OUT/(name+'.rbxmx'))
 ids=[i.get('referent') for i in doc.findall('.//Item')]
 assert len(ids)==len(set(ids))
 assert all(r.text in set(ids)|{'null'} for r in doc.findall('.//Ref'))
 for f in doc.findall('.//CoordinateFrame/*'):
  assert math.isfinite(float(f.text))
 for f in doc.findall('.//Vector3/*'):
  assert math.isfinite(float(f.text))
images=['BallUpgrade_Concept.png','Coach_Concept.png','Built_BallUpgrade.png','Built_Coach.png','Plot_Overview.png','Plot_Entrance.png','Plot_Garden.png']
for name in images:
 with Image.open(OUT/name) as image: image.verify()
validation={
 'source_preservation':'Both Claude station source files match their original SHA-256 hashes',
 'offline_lua':'8 plots; 80 unique rims; decor refresh retains all 10 station/pad/rim instance identities in the tested plot',
 'shop_displays':'Eight basketballs follow eight authored display anchors; showcase initialization remains repeatable',
 'landscape':'Full fence with over 300 pickets per plot; 4 staggered trees and mixed elliptical planting beds',
 'native_model_files':'Both RBXMX files have unique referents, internally resolved references and finite placements',
 'renders':'7 verified PNG files, including 2 imagegen references and 5 renders of actual model geometry',
 'roblox_studio':'Not tested in Studio; previous sign-in blocker remains unresolved',
 'shop_scope':'Visual kiosk rebuild and ball showcase; no new purchase or coach-training economy',
}
(OUT/'Validation.json').write_text(json.dumps(validation,ensure_ascii=False,indent=2),encoding='utf-8')
readme='''PLOT GARDEN V5

ĐÃ SỬA
- Thay hàng cây khối vuông bằng 4 cây tán tròn nhiều lớp, bụi thấp/cao xen kẽ,
  luống trồng oval, hoa và đá viền. Độ cao và khoảng lùi thay đổi.
- Hàng rào bao quanh có chân tường, cột kem, nan kim loại và cổng mở 18 studs.
- Ball Upgrade: quầy cam/than, huy hiệu bóng, hai tầng kệ đủ 8 bóng, bơm và khay dụng cụ.
- Coach: mái bạt, bàn gỗ, huấn luyện viên, bảng chiến thuật, ghế, túi và chậu cây.

GIỮ PHẦN Ô NÉM
Hai file ShootingStation.lua và StationStyles.lua khớp nguyên mã kiểm tra trước
khi sửa. RefreshPlotGardens chỉ thay Garden, Shops, Entrance và lối đi/biển chủ plot;
không tạo lại Stations, Slots hoặc Hoops. Đã kiểm tra giữ nguyên instance của cả
10 ô ném, marker slot và target Rim khi refresh decor.

XEM
Mở Xem_Plot_Moi.html để so sánh hai ảnh mẫu với mô hình đã dựng và xem toàn plot.
Ảnh *_Concept.png được tạo bằng imagegen. Built_*.png và Plot_*.png là render
Blender từ chính hình học của mã Lua. PlotGardenV5.blend chỉnh sửa được.

CẬP NHẬT PLACE ĐANG LÀM
1. Sao lưu place bằng Save As.
2. Studio Edit mode > Window > Script > Run Script > tools/InstallScripts.lua.
3. Chạy tools/RefreshPlotGardens.lua.
4. Ctrl+S. Bản ném và các skin đang đặt trong plot được giữ lại.

BẢN PLACE RIÊNG
place/HustleForABetterLife_PlotGardenV5.rbxlx được xuất offline để mở thử khi
Studio đăng nhập lại được. File .rbxl gốc không bị ghi đè.
BasketballShop.rbxmx và CoachShop.rbxmx là hai model Roblox Parts riêng.

KIỂM TRA VÀ GIỚI HẠN
Xem Validation.json. Đã chạy kiểm tra Lua offline, cấu trúc model và render ảnh.
Chưa xác minh mở/chạy trực tiếp trong Roblox Studio hoặc FPS. Các quầy là thay
đổi hình ảnh và trưng bày; không thêm cơ chế mua/nâng cấp/huấn luyện mới.
Concepts.json chứa đầy đủ hai prompt ảnh mẫu và công cụ đã dùng.
'''
(OUT/'README_VI.txt').write_text(readme,encoding='utf-8')
page='''<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Plot mới · Garden V5</title><style>*{box-sizing:border-box}body{margin:0;background:#15221c;color:#f7f0df;font:16px/1.6 system-ui,sans-serif}main{max-width:1500px;margin:auto;padding:30px 24px}h1{font-size:32px;line-height:1.25;margin-bottom:10px}h2{font-size:23px;margin-top:35px}p{color:#d2dacb}section{display:grid;grid-template-columns:1fr 1fr;gap:18px}figure{margin:0;background:#22352a;border:1px solid #466148;border-radius:12px;overflow:hidden}img{display:block;width:100%;height:auto}section img{aspect-ratio:1.35;object-fit:contain;background:#c5d5e5}figcaption{padding:10px 16px;font-weight:600}a{color:#ffd087}footer{padding:24px 0;color:#cad6c6}@media(max-width:760px){section{grid-template-columns:1fr}main{padding:20px 12px}h1{font-size:26px}}</style><main><h1>Plot mới · Garden V5</h1><p>Cây trồng theo cụm, hàng rào đầy đủ, Ball Upgrade và Coach dựng lại theo hai ảnh mẫu. Các mẫu ô ném được giữ nguyên.</p><figure><a href="Plot_Overview.png"><img src="Plot_Overview.png" alt="Toàn cảnh plot mới"></a><figcaption>Toàn cảnh bản dựng · render Blender</figcaption></figure><h2>Ball Upgrade</h2><section><figure><img src="BallUpgrade_Concept.png"><figcaption>Ảnh mẫu · imagegen</figcaption></figure><figure><img src="Built_BallUpgrade.png"><figcaption>Mô hình đã dựng · 8 bóng, kệ hai tầng</figcaption></figure></section><h2>Coach</h2><section><figure><img src="Coach_Concept.png"><figcaption>Ảnh mẫu · imagegen</figcaption></figure><figure><img src="Built_Coach.png"><figcaption>Mô hình đã dựng · bảng chiến thuật, ghế và Coach</figcaption></figure></section><h2>Lối vào và hai quầy</h2><figure><a href="Plot_Entrance.png"><img src="Plot_Entrance.png"></a></figure><h2>Cây và hàng rào cuối plot</h2><figure><a href="Plot_Garden.png"><img src="Plot_Garden.png"></a></figure><footer>Đã kiểm tra offline. Chưa kiểm tra runtime/FPS trong Studio.<br><a href="README_VI.txt">Hướng dẫn cập nhật</a> · <a href="Concepts.json">Hai prompt ảnh mẫu</a> · <a href="Validation.json">Thông tin kiểm tra</a></footer></main></html>'''
(OUT/'Xem_Plot_Moi.html').write_text(page,encoding='utf-8')
archive=OUT.parent/'PlotGardenV5_Preview.zip'
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
 for name in images+['README_VI.txt','Concepts.json','Validation.json','Xem_Plot_Moi.html','PlotGardenV5.blend','BasketballShop.rbxmx','CoachShop.rbxmx']:
  z.write(OUT/name,Path('PlotGardenV5')/name)
 z.write(ROOT/'place/HustleForABetterLife_PlotGardenV5.rbxlx',Path('PlotGardenV5/place/HustleForABetterLife_PlotGardenV5.rbxlx'))
 for path in ['src/ReplicatedStorage/Shared/PlotDecor.lua','src/ReplicatedStorage/Shared/PlotBuilder.lua','src/ServerScriptService/Services/ShowcaseService.lua','tools/InstallScripts.lua','tools/RefreshPlotGardens.lua']:
  z.write(ROOT/path,Path('PlotGardenV5')/path)
with zipfile.ZipFile(archive) as z:assert z.testzip() is None
print('Package verified:',archive)
print(json.dumps(validation,ensure_ascii=False))
