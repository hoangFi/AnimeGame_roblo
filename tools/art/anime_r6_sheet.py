"""Ghep anh xem truoc (4 goc + dau) cua 1 nhan vat anime R6 thanh 1 anh. python tools/art/anime_r6_sheet.py <Key> <out.png>"""
import sys
from PIL import Image
sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
from anime_r6_chars import out_dir
key, out = sys.argv[1], sys.argv[2]
r = out_dir(key) / 'review'
n = ['Review_01_Front.png', 'Review_02_FrontLeft.png', 'Review_03_Left.png', 'Review_05_Back.png']
ims = [Image.open(r / x).convert('RGB').resize((350, 400)) for x in n] + [Image.open(r / 'Review_06_Head.png').convert('RGB').resize((400, 400))]
o = Image.new('RGB', (1800, 400), 'white'); x = 0
for im in ims:
    o.paste(im, (x, 0)); x += im.size[0]
o.save(out)
