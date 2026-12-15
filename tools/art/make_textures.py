"""
Ve texture 2D cho benchmark P3 (pipeline D): mat decal + Shirt/Pants classic 585x559.

Chay:  python tools/art/make_textures.py
Ra:    assets/textures/*.png  (upload bang Asset Manager -> lay ID -> dien vao Catalog look)

Layout template (585x559) dung theo template classic cua Roblox; da kiem bang template_test.png trong Studio.
"""

import math
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "textures")
os.makedirs(OUT, exist_ok=True)

W, H = 585, 559
SS = 4  # supersampling

# (x, y, w, h) tren canvas 585x559
TORSO = {
    "U": (231, 8, 128, 64),
    "R": (165, 74, 64, 128),
    "F": (231, 74, 128, 128),
    "L": (361, 74, 64, 128),
    "B": (427, 74, 128, 128),
    "D": (231, 204, 128, 64),
}
RIGHT_LIMB = {"U": (217, 289, 64, 64), "L": (19, 355, 64, 128), "B": (85, 355, 64, 128), "R": (151, 355, 64, 128),
              "F": (217, 355, 64, 128), "D": (217, 485, 64, 64)}
LEFT_LIMB = {"U": (308, 289, 64, 64), "F": (308, 355, 64, 128), "L": (374, 355, 64, 128), "B": (440, 355, 64, 128),
             "R": (506, 355, 64, 128), "D": (308, 485, 64, 64)}


def font(size, bold=True):
    for name in (["arialbd.ttf", "Arial Bold.ttf"] if bold else ["arial.ttf"]):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            pass
    return ImageFont.load_default()


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def shade(c, k):
    return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + (c[3] if len(c) > 3 else 255,)


class Canvas:
    """Ve o do phan giai SS lan roi thu nho de khu rang cua."""

    def __init__(self, w=W, h=H):
        self.w, self.h = w, h
        self.img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)

    def S(self, *v):
        return [x * SS for x in v]

    def rect(self, x, y, w, h, color):
        self.d.rectangle(self.S(x, y, x + w - 1 / SS, y + h - 1 / SS), fill=color)

    def poly(self, pts, color):
        self.d.polygon([(px * SS, py * SS) for px, py in pts], fill=color)

    def line(self, pts, color, width):
        self.d.line([(px * SS, py * SS) for px, py in pts], fill=color, width=int(width * SS), joint="curve")

    def ellipse(self, x0, y0, x1, y1, color, outline=None, width=0):
        self.d.ellipse(self.S(x0, y0, x1, y1), fill=color, outline=outline, width=int(width * SS))

    def text(self, cx, cy, s, size, color, stroke=None, stroke_w=0):
        f = font(int(size * SS))
        self.d.text((cx * SS, cy * SS), s, font=f, fill=color, anchor="mm",
                    stroke_width=int(stroke_w * SS), stroke_fill=stroke)

    def save(self, name):
        out = self.img.resize((self.w, self.h), Image.LANCZOS)
        p = os.path.join(OUT, name)
        out.save(p)
        print("wrote", p)
        return out


def gradient_rect(c, x, y, w, h, top, bottom):
    for i in range(h):
        k = i / max(h - 1, 1)
        col = tuple(int(top[j] + (bottom[j] - top[j]) * k) for j in range(3)) + (255,)
        c.rect(x, y + i, w, 1, col)


def stitch(c, x0, y, x1, color, step=6):
    x = x0
    while x < x1:
        c.rect(x, y, min(3, x1 - x), 1, color)
        x += step


# ---------------------------------------------------------------------------
# Template kiem tra layout (moi mat mot mau + nhan)
# ---------------------------------------------------------------------------
def template_test():
    c = Canvas()
    palette = {"U": "#E53935", "F": "#43A047", "B": "#1E88E5", "L": "#FDD835", "R": "#8E24AA", "D": "#FB8C00"}
    for prefix, region in (("T", TORSO), ("RL", RIGHT_LIMB), ("LL", LEFT_LIMB)):
        for face, (x, y, w, h) in region.items():
            c.rect(x, y, w, h, hexc(palette[face]))
            c.text(x + w / 2, y + h / 2, prefix + "-" + face, 14 if w > 64 else 11, (255, 255, 255, 255), (0, 0, 0, 255), 1.5)
            c.rect(x, y, w, 3, (0, 0, 0, 255))  # vach den = canh tren cua mat
    c.save("template_test.png")


# ---------------------------------------------------------------------------
# Ao dau (tank top) + quan short
# ---------------------------------------------------------------------------
def _lum(c):
    return (0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]) / 255


def _word_color(base, trim):
    """mau chu ten tren ao: uu tien mau vien neu du tuong phan voi nen, khong thi trang / den."""
    if abs(_lum(trim) - _lum(base)) >= 0.32:
        return trim
    return (255, 255, 255, 255) if _lum(base) < 0.55 else (28, 24, 26, 255)


def jersey_shirt(name, base, trim, number, back_name, wrist=None, wrist_side="R", front_word=None, word_color=None):
    c = Canvas()
    b = hexc(base)
    t = hexc(trim)
    hem = 0.8  # ao dai 80% chieu cao than; 20% duoi trong suot de lo cap quan
    # mat truoc / sau / hai ben: nen co do bong doc nhe
    for face in ("F", "B", "L", "R"):
        x, y, w, h = TORSO[face]
        hh = int(h * hem)
        gradient_rect(c, x, y, w, hh, shade(b, 1.02), shade(b, 0.9))
        c.rect(x, y + hh - 6, w, 6, t)  # vien gau
        stitch(c, x + 2, y + hh - 9, x + w - 2, shade(b, 0.75))
    # truoc: co V + vien nach
    x, y, w, h = TORSO["F"]
    c.poly([(x + 42, y), (x + 86, y), (x + 64, y + 22)], t)  # co V nong (de chu / so len cao)
    c.poly([(x + 49, y), (x + 79, y), (x + 64, y + 14)], (0, 0, 0, 0))
    c.rect(x, y, 8, 44, t)  # vien nach (1 doan cua vong nach: truoc -> vai -> sau -> hong)
    c.rect(x + w - 8, y, 8, 44, t)
    word = hexc(word_color) if word_color else _word_color(b, t)  # chu ten: KHONG vien, mau tuong phan voi nen ao
    if front_word:
        c.text(x + 64, y + 34, front_word, 15 if len(front_word) <= 8 else 13, word)
    c.text(x + 64, y + 64, str(number), 44, t, shade(b, 0.6) if base.upper() != "#FFFFFF" else (40, 40, 40, 255), 1)
    # sau: co tron + ten + so lon
    x, y, w, h = TORSO["B"]
    c.ellipse(x + 40, y - 14, x + 88, y + 14, t)
    c.ellipse(x + 46, y - 14, x + 82, y + 8, (0, 0, 0, 0))
    c.rect(x, y, 8, 44, t)
    c.rect(x + w - 8, y, 8, 44, t)
    c.text(x + 64, y + 27, back_name, 16 if len(back_name) <= 7 else 14 if len(back_name) <= 9 else 12, word)
    c.text(x + 64, y + 68, str(number), 46, t, (255, 255, 255, 255), 1)
    # hai ben: soc vien doc
    for face in ("L", "R"):
        x, y, w, h = TORSO[face]
        c.rect(x + 26, y + 52, 12, int(h * hem) - 58, t)
        # vong nach: lo da hinh chu U, vien t day 8 noi voi vien nach mat truoc / sau
        c.rect(x, y, w, 40, t)
        c.ellipse(x, y + 22, x + w, y + 52, t)
        c.rect(x + 8, y, w - 16, 32, (0, 0, 0, 0))
        c.ellipse(x + 8, y + 16, x + w - 8, y + 44, (0, 0, 0, 0))
    # vai (mat tren): hai dai vai
    x, y, w, h = TORSO["U"]
    c.rect(x, y, 34, h, b)
    c.rect(x + w - 34, y, 34, h, b)
    c.rect(x + 30, y, 4, h, t)
    c.rect(x + w - 34, y, 4, h, t)
    c.rect(x, y, 8, h, t)  # vien nach chay qua vai (nhin tu tren van thay)
    c.rect(x + w - 8, y, 8, h, t)
    # bang co tay
    if wrist:
        region = RIGHT_LIMB if wrist_side == "R" else LEFT_LIMB
        for face in ("F", "B", "L", "R"):
            x, y, w, h = region[face]
            c.rect(x, y + h - 34, w, 16, hexc(wrist))
            c.rect(x, y + h - 30, w, 2, shade(hexc(wrist), 1.6))
    return c.save(name)


def shorts_pants(name, shorts, trim, skin_socks=None, sock_height=0.12, sock_stripe=None, shoe="#282828", sole="#F2F2F2",
                 lace="#F2F2F2", short_len=0.5):
    c = Canvas()
    s = hexc(shorts)
    t = hexc(trim)
    # than: cap quan o 25% duoi (phan con lai do ao che)
    for face in ("F", "B", "L", "R"):
        x, y, w, h = TORSO[face]
        top = int(h * 0.72)
        gradient_rect(c, x, y + top, w, h - top, shade(s, 1.0), shade(s, 0.88))
        c.rect(x, y + top, w, 8, t)
        stitch(c, x + 2, y + top + 11, x + w - 2, shade(s, 0.7))
    x, y, w, h = TORSO["F"]
    c.rect(x + 62, y + int(h * 0.72) + 10, 4, 22, shade(s, 0.7))  # duong may giua
    xd, yd, wd, hd = TORSO["D"]
    c.rect(xd, yd, wd, hd, s)
    for region, outer in ((RIGHT_LIMB, "R"), (LEFT_LIMB, "L")):
        for face in ("F", "B", "L", "R"):
            x, y, w, h = region[face]
            short_h = int(h * short_len)
            gradient_rect(c, x, y, w, short_h, shade(s, 0.98), shade(s, 0.86))
            c.rect(x, y + short_h - 7, w, 7, t)  # vien gau quan
            if face == outer:
                c.rect(x + w / 2 - 6, y, 12, short_h - 7, t)  # soc doc ben ngoai
            # tat
            sock_h = int(h * sock_height)
            shoe_h = 26
            if skin_socks:
                sy = y + h - shoe_h - sock_h
                c.rect(x, sy, w, sock_h, hexc(skin_socks))
                if sock_stripe:
                    c.rect(x, sy + 5, w, 4, hexc(sock_stripe))
                    c.rect(x, sy + 12, w, 4, hexc(sock_stripe))
            # giay
            sy = y + h - shoe_h
            c.rect(x, sy, w, shoe_h, hexc(shoe))
            c.rect(x, y + h - 8, w, 8, hexc(sole))
            if face == "F":
                for i in range(3):
                    c.rect(x + 18, sy + 4 + i * 5, 28, 2, hexc(lace))
            if face == outer:
                c.poly([(x + 10, sy + 14), (x + 30, sy + 6), (x + 50, sy + 14), (x + 30, sy + 12)], hexc(sole))  # vet trang tri
        x, y, w, h = region["D"]
        c.rect(x, y, w, h, hexc(sole))
    return c.save(name)


# ---------------------------------------------------------------------------
# Mat (decal 512x512, nen trong suot)
# ---------------------------------------------------------------------------
INK = (28, 24, 26, 255)
WHITE = (255, 255, 255, 255)


def face_canvas():
    return Canvas(512, 512)


def eye(c, cx, cy, w=40, h=62, look=(0, 0)):
    c.ellipse(cx - w / 2, cy - h / 2, cx + w / 2, cy + h / 2, INK)
    hx, hy = cx - w * 0.18 + look[0], cy - h * 0.22 + look[1]
    c.ellipse(hx - w * 0.2, hy - w * 0.2, hx + w * 0.2, hy + w * 0.2, WHITE)
    c.ellipse(cx + w * 0.12 - 4, cy + h * 0.18 - 4, cx + w * 0.12 + 4, cy + h * 0.18 + 4, WHITE)


def closed_eye(c, cx, cy, w=46, happy=True):
    if happy:
        pts = [(cx - w / 2 + i * w / 16, cy - math.sin(i / 16 * math.pi) * 16) for i in range(17)]
    else:
        pts = [(cx - w / 2, cy), (cx + w / 2, cy)]
    c.line(pts, INK, 9)


def brow(c, x0, y0, x1, y1, width=13, color=INK, bend=0):
    mx, my = (x0 + x1) / 2, (y0 + y1) / 2 - bend
    pts = []
    for i in range(13):
        k = i / 12
        px = (1 - k) ** 2 * x0 + 2 * (1 - k) * k * mx + k * k * x1
        py = (1 - k) ** 2 * y0 + 2 * (1 - k) * k * my + k * k * y1
        pts.append((px, py))
    c.line(pts, color, width)


def arc_mouth(c, cx, cy, w, depth, width=10, tilt=0):
    pts = []
    for i in range(21):
        k = i / 20
        x = cx - w / 2 + k * w
        y = cy + math.sin(k * math.pi) * depth + (k - 0.5) * tilt
        pts.append((x, y))
    c.line(pts, INK, width)


def open_mouth(c, cx, cy, w, h, teeth=True):
    pts = [(cx - w / 2, cy)] + [(cx - w / 2 + k / 20 * w, cy + math.sin(k / 20 * math.pi) * h) for k in range(21)] + [(cx + w / 2, cy)]
    c.poly(pts, INK)
    if teeth:
        c.poly([(cx - w / 2 + 10, cy + 2), (cx + w / 2 - 10, cy + 2), (cx + w / 2 - 18, cy + 14), (cx - w / 2 + 18, cy + 14)], WHITE)
    tongue = [(cx - w * 0.22 + k / 12 * w * 0.44, cy + h * 0.78 - math.sin(k / 12 * math.pi) * h * 0.28) for k in range(13)]
    c.poly(tongue + [(cx + w * 0.2, cy + h * 0.9), (cx - w * 0.2, cy + h * 0.9)], (226, 88, 96, 255))


def blush(c, cx, cy):
    layer = Image.new("RGBA", c.img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.ellipse([(cx - 30) * SS, (cy - 12) * SS, (cx + 30) * SS, (cy + 12) * SS], fill=(240, 120, 120, 70))
    c.img.alpha_composite(layer)


def wrinkles(c, cx, cy, side):
    for i in range(2):
        c.line([(cx + side * 34, cy - 8 + i * 14), (cx + side * 50, cy - 14 + i * 16)], (120, 80, 60, 200), 4)


def faces_rookie():
    # mac dinh: tu tin, nhech mep
    c = face_canvas()
    eye(c, 196, 236)
    eye(c, 316, 236)
    brow(c, 160, 186, 226, 178, bend=6)
    brow(c, 286, 172, 352, 180, bend=8)
    arc_mouth(c, 262, 316, 90, 16, tilt=-14)
    c.save("face_rookie_default.png")
    # determined: may chau, mieng mim
    c = face_canvas()
    eye(c, 196, 240, h=54)
    eye(c, 316, 240, h=54)
    brow(c, 158, 178, 228, 200, width=15)
    brow(c, 284, 200, 354, 178, width=15)
    arc_mouth(c, 256, 320, 64, 3)
    c.save("face_rookie_determined.png")
    # hype: cuoi lon, mat cong
    c = face_canvas()
    closed_eye(c, 196, 240)
    closed_eye(c, 316, 240)
    brow(c, 160, 180, 226, 170, bend=10)
    brow(c, 286, 170, 352, 180, bend=10)
    open_mouth(c, 256, 300, 120, 62)
    blush(c, 160, 290)
    blush(c, 352, 290)
    c.save("face_rookie_hype.png")


def faces_buck():
    gray = (205, 205, 205, 255)
    # mac dinh: cuoi hien (ria la mesh rieng nen mieng dat thap)
    c = face_canvas()
    eye(c, 200, 236, w=34, h=44)
    eye(c, 312, 236, w=34, h=44)
    wrinkles(c, 200, 236, -1)
    wrinkles(c, 312, 236, 1)
    brow(c, 156, 196, 232, 188, width=20, color=gray, bend=10)
    brow(c, 280, 188, 356, 196, width=20, color=gray, bend=10)
    arc_mouth(c, 256, 338, 84, 18, width=9)
    blush(c, 158, 296)
    blush(c, 354, 296)
    c.save("face_buck_default.png")
    # determined: nheo mat
    c = face_canvas()
    eye(c, 200, 240, w=34, h=26)
    eye(c, 312, 240, w=34, h=26)
    wrinkles(c, 200, 240, -1)
    wrinkles(c, 312, 240, 1)
    brow(c, 154, 192, 232, 210, width=20, color=gray)
    brow(c, 280, 210, 358, 192, width=20, color=gray)
    arc_mouth(c, 256, 340, 56, 2, width=9)
    c.save("face_buck_determined.png")
    # hype: cuoi ha ha
    c = face_canvas()
    closed_eye(c, 200, 240, w=40)
    closed_eye(c, 312, 240, w=40)
    wrinkles(c, 200, 240, -1)
    wrinkles(c, 312, 240, 1)
    brow(c, 156, 186, 232, 176, width=20, color=gray, bend=12)
    brow(c, 280, 176, 356, 186, width=20, color=gray, bend=12)
    open_mouth(c, 256, 326, 104, 56)
    blush(c, 158, 296)
    blush(c, 354, 296)
    c.save("face_buck_hype.png")


def preview_sheet():
    names = ["face_rookie_default", "face_rookie_determined", "face_rookie_hype", "face_buck_default", "face_buck_determined",
             "face_buck_hype"]
    sheet = Image.new("RGBA", (6 * 200, 200), (226, 186, 150, 255))
    for i, n in enumerate(names):
        im = Image.open(os.path.join(OUT, n + ".png")).resize((200, 200), Image.LANCZOS)
        sheet.alpha_composite(im, (i * 200, 0))
    sheet.convert("RGB").save(os.path.join(OUT, "_faces_preview.jpg"), quality=92)


if __name__ == "__main__":
    template_test()
    jersey_shirt("shirt_rookie.png", "#F5F5F5", "#DC3737", 7, "ROOKIE", wrist="#1E1E1E", wrist_side="R", front_word="STREET")
    shorts_pants("pants_rookie.png", "#DC3737", "#F5F5F5", skin_socks="#F5F5F5", sock_height=0.08)
    jersey_shirt("shirt_buck.png", "#E6C878", "#784B28", 46, "BUCK")
    shorts_pants("pants_buck.png", "#784B28", "#E6C878", skin_socks="#FAFAFA", sock_height=0.42, sock_stripe="#784B28",
                 shoe="#8A8A8A", sole="#E8E8E8")
    faces_rookie()
    faces_buck()
    preview_sheet()
