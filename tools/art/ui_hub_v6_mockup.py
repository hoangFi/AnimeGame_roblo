"""Ghep mockup HUD v6 (kieu simulator roll) tu cac asset GPT da tach trong docs/ui/hub_v6/ -> docs/ui/hub_v6/mockup_*.png
Chi de owner xem bo cuc + cam giac; ban that dung GuiObject trong Studio.
python tools/art/ui_hub_v6_mockup.py"""
import math, random
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageEnhance

R = Path(__file__).resolve().parents[2]
D = R / 'docs/ui/hub_v6'
FONT = 'C:/Windows/Fonts/segoeuib.ttf'
W, H = 1920, 1080
NAVY = (18, 24, 58)


def ico(sub, name, h):
    im = Image.open(D / sub / f'{name}.png').convert('RGBA')
    return im.resize((max(1, round(im.width * h / im.height)), h), Image.LANCZOS)


def font(s):
    return ImageFont.truetype(FONT, s)


def text(dr, xy, s, size, fill=(255, 255, 255), stroke=6, anchor='mm', sc=NAVY):
    dr.text(xy, s, font=font(size), fill=fill, stroke_width=stroke, stroke_fill=sc, anchor=anchor)


def robux(dr, x, y, r, col=(255, 255, 255)):
    pts = [(x + r * math.cos(math.radians(30 + 60 * k)), y + r * math.sin(math.radians(30 + 60 * k))) for k in range(6)]
    dr.polygon(pts, outline=NAVY, fill=col, width=4)
    dr.regular_polygon((x, y, r * .45), 6, rotation=30, fill=NAVY)


def paste(base, im, cx, cy, rot=0):
    if rot:
        im = im.rotate(rot, Image.BICUBIC, expand=True)
    base.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def tint(im, rgb, k=1.0):
    r, g, b, a = im.split()
    col = Image.new('RGBA', im.size, rgb + (0,))
    col.putalpha(a.point(lambda v: int(v * k)))
    return col


def pill(base, box, top, bot, r=22):
    x0, y0, x1, y1 = box
    g = Image.new('RGBA', (x1 - x0, y1 - y0))
    for y in range(g.height):
        t = y / max(1, g.height - 1)
        c = tuple(int(top[i] * (1 - t) + bot[i] * t) for i in range(3)) + (255,)
        ImageDraw.Draw(g).line([(0, y), (g.width, y)], fill=c)
    m = Image.new('L', g.size, 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, g.width - 1, g.height - 1], r, fill=255)
    sh = Image.new('RGBA', (g.width + 8, g.height + 8), (0, 0, 0, 0))
    ImageDraw.Draw(sh).rounded_rectangle([4, 8, g.width + 3, g.height + 7], r, fill=(0, 0, 0, 110))
    base.alpha_composite(sh, (x0 - 4, y0 - 4))
    base.paste(g, (x0, y0), m)
    ImageDraw.Draw(base).rounded_rectangle(box, r, outline=NAVY, width=5)
    ImageDraw.Draw(base).rounded_rectangle([x0 + 8, y0 + 6, x1 - 8, y0 + (y1 - y0) // 2 - 2], r // 2, fill=(255, 255, 255, 45))


def background():
    bg = Image.open(R / 'docs/ui/preview/bg_clean.jpg').convert('RGB').resize((W, H), Image.LANCZOS)
    return bg.filter(ImageFilter.GaussianBlur(1.2)).convert('RGBA')


def hud(base, cash='$200.41K'):
    dr = ImageDraw.Draw(base)
    # thanh tren: Hub / Home / Shop
    for i, (lab, name, top, bot) in enumerate([('Hub', 'hub', (255, 214, 64), (240, 150, 20)),
                                               ('Home', 'home', (120, 210, 255), (60, 140, 230)),
                                               ('Shop', 'shop', (110, 230, 110), (30, 160, 60))]):
        x0 = 600 + i * 250
        pill(base, (x0, 26, x0 + 230, 106), top, bot)
        paste(base, ico('icons', name, 78), x0 + 48, 64)
        text(dr, (x0 + 145, 64), lab, 44)
    ImageDraw.Draw(base).ellipse([1078, 14, 1112, 48], fill=(235, 40, 50), outline=(255, 255, 255), width=3)
    text(dr, (1095, 31), '!', 24, stroke=0)
    pill(base, (1700, 30, 1830, 84), (60, 64, 80), (34, 36, 48), r=27)
    paste(base, ico('icons', 'daily', 40), 1730, 57); text(dr, (1785, 57), 'Daily', 26, stroke=3)
    ImageDraw.Draw(base).ellipse([1845, 30, 1899, 84], fill=(40, 42, 54), outline=NAVY, width=4)
    paste(base, ico('icons', 'settings', 38), 1872, 57)
    # cot trai
    for i, (lab, name) in enumerate([('Shop', 'tile_shop'), ('Rebirth', 'tile_rebirth'), ('Index', 'tile_index')]):
        cy = 360 + i * 150
        paste(base, ico('icons', name, 140), 80, cy)
        text(dr, (80, cy + 52), lab, 30, stroke=5)
    ImageDraw.Draw(base).ellipse([118, 415, 150, 447], fill=(235, 40, 50), outline=(255, 255, 255), width=3)
    text(dr, (134, 431), '!', 20, stroke=0)
    # thanh duoi
    paste(base, ico('icons', 'backpack', 120), 790, 960); text(dr, (790, 1040), 'BACKPACK', 30, stroke=5)
    glow = ico('fx', 'glow', 260); paste(base, tint(glow, (190, 110, 255), .8), 960, 930)
    paste(base, ico('icons', 'roll', 175), 960, 925); text(dr, (960, 1040), 'ROLL', 40, stroke=6)
    paste(base, ico('icons', 'upgrades', 120), 1130, 960); text(dr, (1130, 1040), 'UPGRADES', 30, stroke=5)
    ImageDraw.Draw(base).ellipse([1168, 880, 1208, 920], fill=(235, 40, 50), outline=(255, 255, 255), width=3)
    text(dr, (1188, 900), '11', 20, stroke=0)
    # tien
    text(dr, (30, 935), cash, 92, fill=(110, 255, 70), stroke=9, anchor='lm')
    text(dr, (30, 1020), 'Friend Boost +0%', 40, stroke=6, anchor='lm')
    # quang cao ben phai (nen sunburst trang)
    for cy, name, lab, price, rot in [(380, 'pass_luck', 'Luck', '79', 8), (640, 'jackpot_spin', 'Jackpot Roll', '19', -6)]:
        sb = ico('fx', 'sunburst', 270); paste(base, tint(sb, (255, 255, 255), .55), 1790, cy)
        paste(base, ico('shop', name, 150), 1790, cy - 10, rot)
        text(dr, (1790, cy + 55), lab, 36, stroke=6)
        robux(dr, 1762, cy + 100, 17, (120, 255, 80)); text(dr, (1784, cy + 98), price, 38, fill=(120, 255, 80), stroke=6, anchor='lm')
        text(dr, (1840, cy - 70), 'OP!', 40, fill=(255, 60, 60), stroke=6)
    # bo dem buff duoi phai
    paste(base, ico('drops', 'snowflake', 90), 1740, 960); text(dr, (1740, 1030), '3m 14s', 30, stroke=5)
    paste(base, ico('drops', 'mult_green', 90), 1850, 960); text(dr, (1850, 1030), 'x8.5', 30, stroke=5)


def reveal(base, portrait, odds='1 in 1.25M', name='Mythic Lufy', frame='hex_gold', col=(255, 200, 60)):
    dr = ImageDraw.Draw(base)
    cx, cy = 960, 345
    rays = ico('fx', 'rays', 520); paste(base, tint(rays, col, .9), cx, cy)
    paste(base, tint(ico('fx', 'glow', 420), col, .8), cx, cy)
    # 2 vet sang ngang 2 ben
    for s in (-1, 1):
        g = ico('fx', 'glow', 60).resize((380, 40)); paste(base, tint(g, (255, 255, 255), .9), cx + s * 330, cy - 20)
    hexf = ico('frames', frame, 270)
    p = portrait.resize((230, 230), Image.LANCZOS)
    m = Image.new('L', p.size, 0)
    ImageDraw.Draw(m).regular_polygon((115, 115, 112), 6, rotation=0, fill=255)
    holder = Image.new('RGBA', p.size, (0, 0, 0, 0)); holder.paste(p, (0, 0), m)
    paste(base, holder, cx, cy)
    paste(base, hexf, cx, cy)
    text(dr, (cx - 10, cy - 158), odds, 60, fill=(255, 70, 70), stroke=8)
    text(dr, (cx, cy + 165), name, 56, stroke=8)
    paste(base, ico('drops', 'mult_green', 150), cx - 290, cy + 10)
    text(dr, (cx - 290, cy + 10), 'X2', 62, stroke=8)
    for (x, y, s) in [(cx + 160, cy - 110, 60), (cx - 170, cy - 90, 45), (cx + 190, cy + 90, 40)]:
        paste(base, ico('fx', 'sparkle', s), x, y)


def rain(base, kinds, n=26, seed=3):
    rnd = random.Random(seed)
    for i in range(n):
        k = rnd.choice(kinds)
        x, y = rnd.randint(160, 1700), rnd.randint(150, 860)
        if 760 < x < 1160 and y < 470:
            continue
        s = rnd.randint(46, 88)
        im = ico('drops', k, s)
        trail = im.copy().filter(ImageFilter.GaussianBlur(3)); trail.putalpha(trail.getchannel('A').point(lambda v: v // 7))
        for j in range(1, 4):
            paste(base, trail, x, y - j * s * .35)
        paste(base, im, x, y, rnd.randint(-30, 30))


def portrait_of(key):
    p = R / f'assets/exports/Anime_R6/{key}/review/Review_06_Head.png'
    im = Image.open(p).convert('RGBA')
    w, h = im.size; s = min(w, h)
    return im.crop(((w - s) // 2, (h - s) // 2, (w + s) // 2, (h + s) // 2))


def shop_panel(base):
    dr = ImageDraw.Draw(base)
    x0, y0, x1, y1 = 470, 120, 1450, 920
    sh = Image.new('RGBA', base.size, (0, 0, 0, 0)); ImageDraw.Draw(sh).rounded_rectangle([x0 + 6, y0 + 14, x1 + 6, y1 + 14], 26, fill=(0, 0, 0, 120))
    base.alpha_composite(sh.filter(ImageFilter.GaussianBlur(8)))
    dr.rounded_rectangle([x0, y0, x1, y1], 26, fill=(52, 54, 60), outline=(14, 14, 20), width=6)
    # thanh tieu de cau vong
    hb = Image.new('RGBA', (x1 - x0 - 12, 88))
    for x in range(hb.width):
        hue = (x / hb.width) % 1
        import colorsys
        r, g, b = colorsys.hsv_to_rgb(hue, .75, 1)
        ImageDraw.Draw(hb).line([(x, 0), (x, 88)], fill=(int(r * 255), int(g * 255), int(b * 255), 255))
    m = Image.new('L', hb.size, 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, hb.width - 1, 120], 20, fill=255)
    base.paste(hb, (x0 + 6, y0 + 6), m)
    dr.rectangle([x0 + 6, y0 + 90, x1 - 6, y0 + 98], fill=(30, 30, 36))
    paste(base, ico('icons', 'shop', 78), x0 + 62, y0 + 50)
    text(dr, (x0 + 120, y0 + 50), 'Shop', 58, anchor='lm')
    dr.rounded_rectangle([x1 - 100, y0 + 6, x1 - 6, y0 + 92], 14, fill=(235, 50, 60), outline=(14, 14, 20), width=4)
    text(dr, (x1 - 53, y0 + 49), 'X', 56)
    text(dr, ((x0 + x1) // 2, y0 + 140), 'Jackpot Rolls', 36, stroke=4)
    text(dr, ((x0 + x1) // 2, y0 + 182), '1,000x Luck on next roll!', 28, fill=(140, 255, 90), stroke=4)
    for i, (lab, price) in enumerate([('1 Roll', '19'), ('5 Rolls', '99'), ('10 Rolls', '179')]):
        cx0 = x0 + 40 + i * 305; cy0 = y0 + 215
        dr.rounded_rectangle([cx0, cy0, cx0 + 285, cy0 + 300], 18, fill=(26, 30, 52), outline=(90, 140, 255), width=5)
        paste(base, ico('shop', 'jackpot_spin', 150), cx0 + 142, cy0 + 100)
        text(dr, (cx0 + 250, cy0 + 30), 'OP!', 34, fill=(255, 60, 60), stroke=5)
        text(dr, (cx0 + 142, cy0 + 195), lab, 40, fill=(170, 210, 255), stroke=5)
        dr.rounded_rectangle([cx0 + 30, cy0 + 228, cx0 + 255, cy0 + 285], 14, fill=(60, 200, 60), outline=(14, 60, 14), width=4)
        robux(dr, cx0 + 108, cy0 + 257, 15); text(dr, (cx0 + 128, cy0 + 256), price, 36, stroke=4, sc=(14, 60, 14), anchor='lm')
    text(dr, ((x0 + x1) // 2, y0 + 568), "Gamepasses", 36, stroke=4)
    for i, (name, lab, desc, price, oc) in enumerate([('pass_double_roll', 'Double Roll', 'Roll two at once!', '319', (120, 220, 255)),
                                                      ('pass_vip', 'VIP', '1.5x Cash, 1.5x Luck', '99', (255, 170, 40)),
                                                      ('pass_luck', 'Luck', '1.5x Luck', '79', (80, 220, 90))]):
        cx0 = x0 + 40 + i * 305; cy0 = y0 + 640
        dr.rounded_rectangle([cx0, cy0, cx0 + 285, cy0 + 130], 18, fill=(22, 22, 28), outline=oc, width=5)
        paste(base, ico("shop", name, 110), cx0 + 68, cy0 + 65)
        text(dr, (cx0 + 200, cy0 + 45), lab, 30, fill=oc, stroke=4)
        text(dr, (cx0 + 200, cy0 + 85), desc, 17, stroke=3)


def main():
    lufy = portrait_of('Lufy')
    a = background(); rain(a, ['clover', 'clover', 'clover', 'star', 'coin']); reveal(a, lufy); hud(a)
    a.convert('RGB').save(D / 'mockup_hud_lucky_drop.jpg', quality=90)
    b = background(); rain(b, ['snowflake'], n=18, seed=9); hud(b)
    reveal(b, portrait_of('Zorro'), odds='1 in 15K', name='Legendary Zorro', frame='hex_purple', col=(190, 120, 255))
    b.convert('RGB').save(D / 'mockup_hud_weather.jpg', quality=90)
    c = background(); hud(c)
    dim = Image.new('RGBA', c.size, (0, 0, 0, 110)); c.alpha_composite(dim)
    c = c.filter(ImageFilter.GaussianBlur(4)); shop_panel(c)
    c.convert('RGB').save(D / 'mockup_shop.jpg', quality=90)
    # bang tong hop tat ca asset
    files = sorted((D / 'icons').glob('*.png')) + sorted((D / 'drops').glob('*.png')) + sorted((D / 'frames').glob('*.png')) + sorted((D / 'shop').glob('*.png'))
    cols, cell = 10, 180
    rows = math.ceil(len(files) / cols) + 1
    sheet = Image.new('RGBA', (cols * cell, rows * cell + 20), (46, 48, 58, 255))
    dr = ImageDraw.Draw(sheet)
    for i, f in enumerate(files):
        im = Image.open(f).convert('RGBA'); im.thumbnail((cell - 30, cell - 50))
        x, y = (i % cols) * cell, (i // cols) * cell
        sheet.alpha_composite(im, (x + (cell - im.width) // 2, y + 8 + (cell - 50 - im.height) // 2))
        dr.text((x + cell // 2, y + cell - 22), f.stem, font=font(16), fill=(230, 230, 240), anchor='mm')
    y = (rows - 1) * cell
    for i, f in enumerate(sorted((D / 'fx').glob('*.png'))):
        im = Image.open(f).convert('RGBA'); im.thumbnail((cell - 30, cell - 50))
        bgc = Image.new('RGBA', (cell - 10, cell - 10), (0, 0, 0, 255)); sheet.alpha_composite(bgc, (i * cell + 5, y + 5))
        sheet.alpha_composite(im, (i * cell + (cell - im.width) // 2, y + 8 + (cell - 50 - im.height) // 2))
        dr.text((i * cell + cell // 2, y + cell - 22), 'fx/' + f.stem, font=font(16), fill=(230, 230, 240), anchor='mm')
    sheet.convert('RGB').save(D / 'assets_overview.jpg', quality=90)
    print('MOCKUP_OK', len(files) + 6, 'assets')


main()
