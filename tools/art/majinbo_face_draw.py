"""Mat Majin Bo ve bang hinh hoc (owner 12-11, anh tham khao game khac: mat gian du).
Kieu: long may day nhiu lai, mat tron den voi mong do, ranh nhan giua tran, ma nhan tu mui xuong khoe mieng,
mieng nghien rang trang (khe doc), khoe mieng trễ xuong. Nen = mau da hong cua dau (lien mau voi 2 ben dau).
Ve o 2048 roi thu ve 1024. Ra: assets/exports/Anime_R6/MajinBo/textures/Face_Texture.png (ban GPT cu: Face_Texture_v1gpt.png)
Chay: python -I tools/art/majinbo_face_draw.py   (sau do anime_r6_bake.py MajinBo + build)"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/exports/Anime_R6/MajinBo/textures/Face_Texture.png'
N = 2048
SKIN = (250, 133, 185)
SKIN_SH = (222, 104, 158)  # bong/nep da
INK = (36, 14, 26)
RED, RED_D = (226, 30, 40), (120, 8, 16)
TEETH, TEETH_SH = (252, 250, 246), (214, 208, 206)
GUM = (120, 24, 48)
LW = 12


def P(pts):
    return [(x * N, y * N) for x, y in pts]


def bez(p0, p1, p2, n=18):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in (i / n for i in range(n + 1))]


def line(d, pts, w=LW, col=INK):
    d.line(P(pts), fill=col, width=w, joint='curve')


def main():
    im = Image.new('RGB', (N, N), SKIN)
    d = ImageDraw.Draw(im)
    for s in (-1, 1):
        X = lambda x: .5 + s * x  # noqa: E731
        # go may (khoi da sam phia tren mat) + long may day nhiu xuong giua
        ridge = [(X(.05), .39), (X(.17), .335), (X(.33), .33), (X(.37), .37), (X(.3), .4), (X(.14), .43), (X(.06), .44)]
        d.polygon(P(ridge), fill=SKIN_SH)
        brow = [(X(.04), .41), (X(.16), .35), (X(.34), .335), (X(.36), .36), (X(.2), .385), (X(.07), .44)]
        d.polygon(P(brow), fill=INK)
        # mat: tron den, mong do phat sang, nhin gian (mi tren cheo xuong giua)
        eye = [(X(.07), .455), (X(.16), .41), (X(.3), .4), (X(.33), .43), (X(.28), .475), (X(.17), .49), (X(.09), .485)]
        mask = Image.new('L', (N, N)); ImageDraw.Draw(mask).polygon(P(eye), fill=255)
        lay = Image.new('RGB', (N, N), (20, 10, 16)); ld = ImageDraw.Draw(lay)
        ix, iy, r = X(.185), .447, .03
        ld.ellipse(P([(ix - r * 1.5, iy - r * 1.5), (ix + r * 1.5, iy + r * 1.5)]), fill=(90, 6, 14))  # quang do
        ld.ellipse(P([(ix - r, iy - r), (ix + r, iy + r)]), fill=RED)
        ld.ellipse(P([(ix - r * .45, iy - r * .45), (ix + r * .45, iy + r * .45)]), fill=RED_D)
        ld.ellipse(P([(ix + s * r * .3 - .007, iy - r * .5 - .007), (ix + s * r * .3 + .007, iy - r * .5 + .007)]), fill=(255, 220, 220))
        im.paste(lay, (0, 0), mask)
        line(d, eye + eye[:1])
        line(d, [(X(.07), .455), (X(.16), .405), (X(.31), .395)], w=int(LW * 1.8))  # mi tren dam
        # nep duoi mat
        line(d, bez((X(.11), .515), (X(.19), .53), (X(.27), .505)), w=7, col=SKIN_SH)
        line(d, bez((X(.13), .535), (X(.2), .55), (X(.26), .53)), w=6, col=SKIN_SH)
        # ranh nhan giua tran (2 vach cong tu dau long may)
        line(d, bez((X(.035), .395), (X(.055), .35), (X(.045), .3)), w=8)
        # mui: 2 lo mui + canh mui
        line(d, bez((X(.035), .6), (X(.06), .615), (X(.075), .6)), w=9)
        line(d, bez((X(.06), .56), (X(.085), .585), (X(.08), .61)), w=7, col=SKIN_SH)
        # ma nhan tu canh mui xuong khoe mieng
        line(d, bez((X(.1), .6), (X(.17), .66), (X(.2), .73)), w=9)
        line(d, bez((X(.21), .77), (X(.22), .8), (X(.19), .84)), w=7, col=SKIN_SH)
    # mieng nghien rang: hinh chu nhat bo cong, khoe trễ xuong
    mouth = (bez((.3, .725), (.5, .7), (.7, .725)) + [(.69, .76)] + bez((.69, .76), (.5, .805), (.31, .76))[1:])
    d.polygon(P(mouth), fill=TEETH)
    d.polygon(P([(.3, .725), (.7, .725), (.69, .735), (.31, .735)]), fill=TEETH_SH)
    # khe rang doc + duong can giua
    for i in range(1, 8):
        x = .3 + .4 * i / 8
        line(d, [(x, .705 + abs(x - .5) * .08), (x + (x - .5) * .04, .79 - abs(x - .5) * .12)], w=6)
    line(d, bez((.31, .745), (.5, .76), (.69, .745)), w=7)
    line(d, mouth + mouth[:1], w=LW + 2)
    for s in (-1, 1):  # khoe mieng keo xuong, nghien chat
        line(d, [(.5 + s * .2, .727), (.5 + s * .23, .775)], w=LW)
    # cam: 1 nep cong duoi mieng
    line(d, bez((.42, .86), (.5, .875), (.58, .86)), w=7, col=SKIN_SH)
    im.resize((1024, 1024), Image.LANCZOS).save(OUT)
    print('MAJINBO_FACE_OK', OUT)


if __name__ == '__main__':
    main()
