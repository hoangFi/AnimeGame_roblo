"""Mat Sello ve bang hinh hoc (owner 12-11: mat GPT bi 'dong trong 1 khung vuong', nhin bi trung tam).
Ve lai theo kieu mat na Cell: vang phu 2 ben suot chieu cao, mat na tim om cong quanh mat va thu hep xuong cam,
mat trang chay thang xuong mep duoi (khong cam nhon), mat hong sac ngay duoi vanh mao (vanh o y anh ~.42-.52, xem cell_repaint.face_fix).
Ve o 2048 roi thu ve 1024 (khu rang cua). Ra: assets/exports/Anime_R6/Sello/textures/Face_Texture.png
Chay: python -I tools/art/sello_face_draw.py   (sau do anime_r6_bake.py Sello + build)"""
from pathlib import Path
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/exports/Anime_R6/Sello/textures/Face_Texture.png'
N = 2048
GOLD, GOLD_SH = (246, 200, 62), (214, 162, 40)
PURPLE, PURPLE_SH = (124, 38, 168), (98, 26, 138)
SKIN, SKIN_SH = (226, 224, 244), (196, 194, 222)
INK, GREY = (22, 16, 30), (128, 126, 140)
PINK, PINK_D = (236, 92, 182), (150, 30, 110)
LW = 12  # net muc (o 2048)


DY = .075  # dich chi tiet xuong (vanh mao che toi y ~.47 o vi tri mat); cam (y~1) gan nhu giu nguyen


def Y(y):
    return y + DY * min(max((1.0 - y) / .6, 0), 1)


def P(pts):
    return [(x * N, Y(y) * N) for x, y in pts]


def mirror(pts):
    """nua trai (x < .5, theo thu tu tu tren xuong) -> da giac doi xung day du"""
    return pts + [(1 - x, y) for x, y in reversed(pts)]


def bez(p0, p1, p2, n=16):
    return [((1 - t) ** 2 * p0[0] + 2 * (1 - t) * t * p1[0] + t * t * p2[0],
             (1 - t) ** 2 * p0[1] + 2 * (1 - t) * t * p1[1] + t * t * p2[1]) for t in (i / n for i in range(n + 1))]


def shape(d, pts, fill, ink=True, w=LW):
    d.polygon(P(pts), fill=fill)
    if ink:
        d.line(P(pts + pts[:1]), fill=INK, width=w, joint='curve')


def main():
    im = Image.new('RGB', (N, N), GOLD)
    d = ImageDraw.Draw(im)
    # bong vang mep ngoai (khoi ma vang tron len 2 ben dau)
    for s in (0, 1):
        x0 = 0 if s == 0 else .93
        d.rectangle(P([(x0, 0), (x0 + .07, 1)]), fill=GOLD_SH)
    # mat na tim: rong o tam mat, cong vao va thu nhon xuong cam
    # owner 12-11: dau Roblox khong co cam nhon -> mat na / mat trang chay thang xuong het mep duoi anh, khong khep chu V
    left = [(.1, -.3), (.09, .3), (.1, .46)] + bez((.1, .46), (.12, .75), (.17, 1.05))[1:]
    shape(d, mirror(left), PURPLE)
    # mat trang: mep tren theo day 2 mat, khia chu V o song mui, 2 ben cong vao, nhon o cam
    top = [(.2, .5), (.3, .505), (.44, .515), (.5, .545)]
    side = bez((.2, .5), (.21, .75), (.25, 1.05))[1:]
    plate = [top[0]] + side + [(1 - x, y) for x, y in reversed(side)] + [(.8, .5), (.7, .505), (.56, .515), (.5, .545), (.44, .515), (.3, .505)]
    shape(d, plate, SKIN)
    # bong mat trang 2 ben (nhe)
    for s in (1, -1):
        sh = [(.5 + s * .25, .52), (.5 + s * .29, .515), (.5 + s * .26, .75), (.5 + s * .23, 1.05), (.5 + s * .2, 1.05), (.5 + s * .21, .75)]
        d.polygon(P(sh), fill=SKIN_SH)
    d.line(P(plate + plate[:1]), fill=INK, width=LW, joint='curve')
    # mat: hep, sac, goc ngoai cao, goc trong thap (cau may xuong song mui); mong mat cat theo khuon mat (mask)
    for s in (-1, 1):
        X = lambda x: .5 + s * x  # noqa: E731
        eye = [(X(.065), .48), (X(.15), .432), (X(.33), .405), (X(.345), .412), (X(.3), .46), (X(.18), .49), (X(.08), .497)]
        mask = Image.new('L', (N, N)); ImageDraw.Draw(mask).polygon(P(eye), fill=255)
        lay = Image.new('RGB', (N, N), (250, 250, 255)); ld = ImageDraw.Draw(lay)
        ix, iy, r = X(.16), .452, .036
        ld.ellipse(P([(ix - r, iy - r), (ix + r, iy + r)]), fill=PINK)
        ld.ellipse(P([(ix - r * .5, iy - r * .5), (ix + r * .5, iy + r * .5)]), fill=PINK_D)
        hx = ix - s * r * .3
        ld.ellipse(P([(hx - .009, iy - r * .55 - .009), (hx + .009, iy - r * .55 + .009)]), fill=(255, 255, 255))
        im.paste(lay, (0, 0), mask)
        d.line(P(eye + eye[:1]), fill=INK, width=LW, joint='curve')
        d.line(P([(X(.05), .487), (X(.15), .425), (X(.35), .398)]), fill=INK, width=int(LW * 1.9), joint='curve')  # mi tren dam
    # song mui: tam giac xam nhon + net
    nose = [(.5, .58), (.535, .675), (.5, .69), (.478, .67)]
    d.polygon(P(nose), fill=GREY)
    d.line(P([(.5, .565), (.478, .67), (.5, .69), (.535, .675)]), fill=INK, width=LW - 2, joint='curve')
    # mieng: nhech mep tu tin
    d.line(P(bez((.4, .745), (.5, .775), (.6, .742))), fill=INK, width=LW, joint='curve')
    for s in (-1, 1):
        d.line(P([(.5 + s * .1, .745), (.5 + s * .115, .73)]), fill=INK, width=LW - 2)
    d.polygon(P([(.46, .81), (.54, .81), (.525, .825), (.475, .825)]), fill=GREY)  # bong moi duoi
    # nep ma (2 vach ngan duoi mat, cam giac khoi)
    for s in (-1, 1):
        d.line(P([(.5 + s * .07, .53), (.5 + s * .1, .55)]), fill=INK, width=6)
    im.resize((1024, 1024), Image.LANCZOS).save(OUT)
    print('SELLO_FACE_OK', OUT)


if __name__ == '__main__':
    main()
