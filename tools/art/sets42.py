"""Ghep sheet review theo bo: moi nhan vat 1 hang (sheet 5 goc thu nho 60%) + nhan ten. out: docs/npc/anime42/<Set>.jpg"""
import sys
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path('D:/HustleForABetterLife')
SETS = {
    'DemonSlayer': 'Inoske Zenitzu Nezko Tanjro Ruy Giyuo',
    'JJK': 'Nobra Megumo Yuje Todu Sukuno Gojou',
    'Bleach': 'Rukya Renjo Ichigu Byakuo Kenpachy Aizo',
    'MHA': 'Urarako Kirishma Dekko Todoroku Bakugon AllMighty',
    'OPM': 'MumenBiker Jenos Sonik Tatsumako Boroz Saitamo',
    'Kuroko': 'Hyugo Kiseo Kagama Kuroka Midorimo Aomino',
    'SoloLeveling': 'Jinwu Jinho Haein Igrys JinwuShadow SmilingStatue',
}
sys.path.insert(0, str(ROOT / 'tools/art'))
from anime42_hair import chars  # noqa: E402
C = chars()
OUT = ROOT / 'docs/npc/anime42'
OUT.mkdir(parents=True, exist_ok=True)
font = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 26)
K = .6
for name, keys in SETS.items():
    if sys.argv[1:] and name not in sys.argv[1:]:
        continue
    rows = []
    for k in keys.split():
        p = ROOT / f'assets/exports/Anime_R6/{k}/review/{k}_sheet.png'
        im = Image.open(p).convert('RGB') if p.exists() else Image.new('RGB', (1800, 400), (60, 60, 60))
        im = im.resize((int(im.width * K), int(im.height * K)), Image.LANCZOS)
        d = ImageDraw.Draw(im)
        label = f"{C[k]['id']}  {C[k].get('name', k)}"
        d.rectangle((0, 0, d.textlength(label, font=font) + 16, 36), fill=(20, 20, 28))
        d.text((8, 4), label, font=font, fill=(255, 230, 120))
        rows.append(im)
    W = max(r.width for r in rows)
    sheet = Image.new('RGB', (W, sum(r.height for r in rows)), (30, 30, 36))
    y = 0
    for r in rows:
        sheet.paste(r, (0, y)); y += r.height
    sheet.save(OUT / f'{name}.jpg', quality=88)
    print('SET', name, OUT / f'{name}.jpg')
