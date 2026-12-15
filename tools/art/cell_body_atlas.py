"""Ghep anh chup cua tools/art/cell_model_prep.py (work/cell/{torso,arm,leg}_{front,back}.png) thanh Body_Texture 6 o
(tren: than truoc | than sau, 512x512 moi o; duoi: tay truoc | tay sau | chan truoc | chan sau, 256x512) cho Sello.
Ban cu giu lai Body_Texture_v2.png (lan dau). Chay: python -I tools/art/cell_body_atlas.py"""
import shutil
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
D = ROOT / 'assets/exports/Anime_R6/Sello'
W = D / 'work/cell'
out = Image.new('RGB', (1024, 1024))
for i, (n, size) in enumerate((('torso_front', (512, 512)), ('torso_back', (512, 512)))):
    out.paste(Image.open(W / (n + '.png')).convert('RGB').resize(size, Image.LANCZOS), (i * 512, 0))
for i, n in enumerate(('arm_front', 'arm_back', 'leg_front', 'leg_back')):
    out.paste(Image.open(W / (n + '.png')).convert('RGB').resize((256, 512), Image.LANCZOS), (i * 256, 512))
tex = D / 'textures'
if not (tex / 'Body_Texture_v2.png').exists():
    shutil.copy2(tex / 'Body_Texture.png', tex / 'Body_Texture_v2.png')
out.save(tex / 'Body_Texture.png'); print('CELL_ATLAS_OK', tex / 'Body_Texture.png')
