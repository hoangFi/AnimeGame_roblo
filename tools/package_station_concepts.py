from pathlib import Path
import hashlib
import html
import json
import shutil
import zipfile
from PIL import Image

ROOT=Path(__file__).resolve().parents[1]
OUT=ROOT/'assets/exports/ShootingStations_20'
manifest=json.loads((OUT/'manifest.json').read_text(encoding='utf-8'))
hashes=set()
cards=[]
for design in manifest['designs']:
    dest=OUT/design['file']
    shutil.copy2(design['source'],dest)
    with Image.open(dest) as im:
        im.verify()
    digest=hashlib.sha256(dest.read_bytes()).hexdigest()
    assert digest not in hashes,'Duplicate image'
    hashes.add(digest)
    design['sha256']=digest
    cards.append('<button class="card" data-group="'+('basic' if int(design['id'])<=8 else 'special')+'" onclick="show(this)"><img loading="lazy" src="'+design['file']+'" alt="'+html.escape(design['name_vi'])+'"><span><b>'+design['id']+'</b> '+html.escape(design['name_vi'])+'</span></button>')
assert len(hashes)==20
(OUT/'manifest.json').write_text(json.dumps(manifest,ensure_ascii=False,indent=2),encoding='utf-8')
page='''<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>20 mẫu ô ném bóng</title>
<style>*{box-sizing:border-box}body{margin:0;background:#111827;color:#f7fafc;font-family:system-ui,sans-serif}header{max-width:1480px;margin:auto;padding:36px 24px 18px}h1{font-size:30px;margin:0 0 10px}p{color:#c4cbd7;line-height:1.6;margin:8px 0}nav{display:flex;gap:10px;margin-top:20px}nav button{background:#253248;border:1px solid #40516c;color:white;padding:10px 18px;border-radius:10px;cursor:pointer}nav button.active{background:#f59e0b;color:#141b28;border-color:#f59e0b}.grid{max-width:1480px;padding:12px 24px 40px;margin:auto;display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:18px}.card{padding:0;background:#223047;border:1px solid #3a4961;border-radius:14px;overflow:hidden;cursor:zoom-in;color:white;text-align:left;transition:transform .15s}.card:hover{transform:translateY(-4px);border-color:#f59e0b}.card img{display:block;width:100%;aspect-ratio:4/3;object-fit:contain;background:#dae5f6}.card span{display:block;padding:13px}.card b{display:inline-block;color:#fbbf24;margin-right:8px}dialog{padding:0;border:1px solid #657187;border-radius:16px;background:#152033;color:white;width:min(1200px,95vw);max-height:96vh}dialog::backdrop{background:#000d}dialog img{display:block;width:100%;max-height:83vh;object-fit:contain;background:#dce6f7}.bar{display:flex;justify-content:space-between;align-items:center;padding:12px 18px}.bar button{padding:8px 14px;background:#f59e0b;border:0;border-radius:7px;cursor:pointer}@media(max-width:1000px){.grid{grid-template-columns:repeat(3,minmax(0,1fr))}}@media(max-width:650px){.grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;padding:10px}header{padding:24px 12px}h1{font-size:24px}.card span{font-size:13px;padding:9px}}</style>
<header><h1>20 mẫu ô ném bóng</h1><p>Mỗi mẫu gồm sân riêng, rổ và bệ đứng NPC. Bấm ảnh để phóng lớn; chọn theo số 01–20.</p><p>Ảnh concept tạo bằng imagegen để chọn thiết kế; chưa phải mô hình hoặc ảnh chụp Roblox Studio.</p><nav><button class="active" onclick="filter('all',this)">Tất cả 20 mẫu</button><button onclick="filter('basic',this)">01–08 · Sân cơ bản</button><button onclick="filter('special',this)">09–20 · Chủ đề đặc biệt</button></nav></header><main class="grid">'''+''.join(cards)+'''</main><dialog id="viewer"><img id="large"><div class="bar"><strong id="caption"></strong><button onclick="viewer.close()">Đóng ×</button></div></dialog><script>const viewer=document.getElementById('viewer');function show(el){document.getElementById('large').src=el.querySelector('img').src;document.getElementById('caption').textContent=el.querySelector('span').textContent;viewer.showModal()}function filter(group,el){document.querySelectorAll('.card').forEach(c=>c.hidden=group!=='all'&&c.dataset.group!==group);document.querySelectorAll('nav button').forEach(b=>b.classList.remove('active'));el.classList.add('active')}viewer.addEventListener('click',e=>{if(e.target===viewer)viewer.close()})</script></html>'''
(OUT/'Xem_20_mau.html').write_text(page,encoding='utf-8')
(OUT/'README_VI.txt').write_text('20 MẪU Ô NÉM BÓNG\nMở Xem_20_mau.html để xem tất cả, bấm ảnh để phóng lớn.\nPNG 01–20 là ảnh concept gốc do imagegen tạo, chưa phải mesh hoặc ảnh chụp game.\nmanifest.json lưu tên mẫu, prompt đầy đủ và mã kiểm tra ảnh.\n',encoding='utf-8')
archive=OUT.parent/'ShootingStations_20_Concepts.zip'
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
    for file in OUT.iterdir():
        if file.is_file():z.write(file,Path(OUT.name)/file.name)
with zipfile.ZipFile(archive) as z:assert z.testzip() is None
print('Verified 20 unique PNGs and ZIP:',archive)
