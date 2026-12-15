"""Ghep 4 o (2x2) chup tu canvas ChatGPT thanh 1 anh: python stitch_tiles.py out.png W H t0 t1 t2 t3"""
import sys
from PIL import Image
out, W, H = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
tiles = [Image.open(p).convert('RGB').resize((W // 2, H // 2), Image.LANCZOS) for p in sys.argv[4:8]]
o = Image.new('RGB', (W, H))
for i, t in enumerate(tiles):
    o.paste(t, ((i % 2) * W // 2, (i // 2) * H // 2))
o.save(out); print('saved', out, o.size)
