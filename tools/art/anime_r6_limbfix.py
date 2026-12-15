"""Ve lai panel tay/chan trong Body_Texture.png khi GPT ve sai (ban tay co ngon, moi ong chan ve 2 cang chan + ngon chan).
Chay: python tools/art/anime_r6_limbfix.py <Key>   roi chay lai anime_r6_bake.py <Key>.
Ban goc GPT duoc giu o textures/Body_Texture_gpt.png (chi chep lan dau). Bo cuc: nua duoi = 4 panel (tay truoc, tay sau, chan truoc, chan sau).
"""
import sys
import shutil
from pathlib import Path
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
from anime_r6_chars import out_dir  # noqa: E402

# so do theo phan tram chieu cao panel (0 = mep tren panel)
SPECS = {
    'Sakra': dict(
        arm=dict(skin=(252, 180, 133), band=(.445, .63), band_col=(224, 112, 116), band_line=(150, 60, 70)),
        leg=dict(keep_top=.375, skin=(250, 178, 131), wrap=(.56, .955), wrap_col=(34, 42, 78), wrap_line=(78, 92, 140),
                 sole_col=(28, 30, 46)),
    ),
}


def shade_edges(d, x0, y0, x1, y1, col, k=.9, w=10):
    """2 mep doc toi hon 1 chut cho co khoi (tay/chan la hop vuong)."""
    dark = tuple(int(c * k) for c in col)
    d.rectangle((x0, y0, x0 + w - 1, y1), fill=dark)
    d.rectangle((x1 - w + 1, y0, x1, y1), fill=dark)


def fix(key):
    tex = out_dir(key) / 'textures'
    src = tex / 'Body_Texture.png'
    gpt = tex / 'Body_Texture_gpt.png'
    if not gpt.exists():
        shutil.copy(src, gpt)
    im = Image.open(gpt).convert('RGB')
    W, H = im.size
    h2, q, ph = H // 2, W // 4, H - H // 2
    d = ImageDraw.Draw(im)
    sp = SPECS[key]
    top = 6  # giu duong vien tren cung cua panel
    a = sp.get('arm')
    if a:
        for i in (0, 1):
            x0, x1 = i * q, (i + 1) * q - 1
            d.rectangle((x0, h2 + top, x1, H - 1), fill=a['skin'])
            shade_edges(d, x0, h2 + top, x1, H - 1, a['skin'])
            b0, b1 = h2 + int(a['band'][0] * ph), h2 + int(a['band'][1] * ph)
            d.rectangle((x0, b0, x1, b1), fill=a['band_col'])
            shade_edges(d, x0, b0, x1, b1, a['band_col'])
            for y in (b0, b1 - 3):
                d.rectangle((x0, y, x1, y + 3), fill=a['band_line'])
    lg = sp.get('leg')
    if lg:
        for i in (2, 3):
            x0, x1 = i * q, (i + 1) * q - 1 if i < 3 else W - 1
            ys = h2 + int(lg['keep_top'] * ph)
            d.rectangle((x0, ys, x1, H - 1), fill=lg['skin'])
            shade_edges(d, x0, ys, x1, H - 1, lg['skin'])
            w0, w1 = h2 + int(lg['wrap'][0] * ph), h2 + int(lg['wrap'][1] * ph)
            d.rectangle((x0, w0, x1, w1), fill=lg['wrap_col'])
            step = 56
            for k in range(-q, (w1 - w0) + q, step):  # bang quan cheo chu X
                d.line((x0, w0 + k, x1, w0 + k + q // 2), fill=lg['wrap_line'], width=5)
                d.line((x0, w0 + k + q // 2, x1, w0 + k), fill=lg['wrap_line'], width=5)
            d.rectangle((x0, w0, x1, w0 + 4), fill=lg['wrap_line'])
            d.rectangle((x0, w1 + 1, x1, H - 1), fill=lg['sole_col'])
        # duong bang cheo co the tran len vung da/quan -> ve lai vung da giua quan va bang
        for i in (2, 3):
            x0, x1 = i * q, (i + 1) * q - 1 if i < 3 else W - 1
            ys, w0 = h2 + int(lg['keep_top'] * ph), h2 + int(lg['wrap'][0] * ph)
            d.rectangle((x0, ys, x1, w0 - 1), fill=lg['skin'])
            shade_edges(d, x0, ys, x1, w0 - 1, lg['skin'])
        # cat duong bang cheo ra ngoai vung bang
        orig = Image.open(gpt).convert('RGB')
        for i in (2, 3):
            x0, x1 = i * q, (i + 1) * q - 1 if i < 3 else W - 1
            im.paste(orig.crop((x0, h2, x1 + 1, h2 + int(lg['keep_top'] * ph))), (x0, h2))
    im.save(src)
    print('LIMBFIX', key, src)


if __name__ == '__main__':
    fix(sys.argv[1])
