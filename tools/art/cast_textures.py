"""
Mat rieng + quan ao cho 6 Baller benchmark (dung lai bo ve trong make_textures.py).

Moi nhan vat:
  faces: ham ve 3 bieu cam (default / Determined / Hype) len canvas 512x512 nen trong suot
  shirt / pants: anh 585x559 theo layout classic (ghep len nen mau da trong atlas than)
Duoc goi boi build_cast.py; chay rieng de xem truoc: python tools/art/cast_textures.py
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_textures as T  # noqa: E402
from PIL import Image, ImageDraw  # noqa: E402

INK, WHITE = T.INK, T.WHITE
OUT = os.path.join(T.ROOT, "assets", "ballers", "_preview")
os.makedirs(OUT, exist_ok=True)


def glow_ellipse(c, cx, cy, rx, ry, color, layers=6, spread=2.4):
    """Mat phat sang: nhieu lop ellipse mo dan (to hon mat that)."""
    layer = Image.new("RGBA", c.img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    for i in range(layers, 0, -1):
        k = 1 + (spread - 1) * i / layers
        a = int(60 * (1 - i / (layers + 1)))
        d.ellipse([(cx - rx * k) * T.SS, (cy - ry * k) * T.SS, (cx + rx * k) * T.SS, (cy + ry * k) * T.SS], fill=color[:3] + (a,))
    c.img.alpha_composite(layer)


def almond(c, cx, cy, w, h, color, tilt=0.0):
    pts = []
    for i in range(33):
        t = i / 32 * 2 * math.pi
        x = math.cos(t) * w / 2
        y = math.sin(t) * h / 2 * (1 - 0.35 * math.cos(t) ** 2)
        y += x * tilt
        pts.append((cx + x, cy + y))
    c.poly(pts, color)


def half_lid_eye(c, cx, cy, w=42, h=50, lid=0.42):
    T.eye(c, cx, cy, w=w, h=h)
    # mi mat tren che 40%: ve mang da (mau trong suot -> dung mau da)
    c.ellipse(cx - w / 2 - 3, cy - h / 2 - 6, cx + w / 2 + 3, cy - h / 2 + h * lid, None, None, 0)


def lid_line(c, cx, cy, w, ang=0.0, width=8):
    c.line([(cx - w / 2, cy - ang * w / 2), (cx + w / 2, cy + ang * w / 2)], INK, width)


# ---------------------------------------------------------------------------
# Mat
# ---------------------------------------------------------------------------
def faces_rookie(save):
    c = T.face_canvas()
    T.eye(c, 196, 236)
    T.eye(c, 316, 236)
    T.brow(c, 160, 186, 226, 178, bend=6)
    T.brow(c, 286, 172, 352, 180, bend=8)
    T.arc_mouth(c, 262, 316, 90, 16, tilt=-14)
    save(c, "default")
    c = T.face_canvas()
    T.eye(c, 196, 240, h=54)
    T.eye(c, 316, 240, h=54)
    T.brow(c, 158, 178, 228, 200, width=15)
    T.brow(c, 284, 200, 354, 178, width=15)
    T.arc_mouth(c, 256, 320, 64, 3)
    save(c, "Determined")
    c = T.face_canvas()
    T.closed_eye(c, 196, 240)
    T.closed_eye(c, 316, 240)
    T.brow(c, 160, 180, 226, 170, bend=10)
    T.brow(c, 286, 170, 352, 180, bend=10)
    T.open_mouth(c, 256, 300, 120, 62)
    T.blush(c, 160, 290)
    T.blush(c, 352, 290)
    save(c, "Hype")


def faces_buck(save):
    gray = (205, 205, 205, 255)
    c = T.face_canvas()
    T.eye(c, 200, 236, w=34, h=44)
    T.eye(c, 312, 236, w=34, h=44)
    T.wrinkles(c, 200, 236, -1)
    T.wrinkles(c, 312, 236, 1)
    T.brow(c, 156, 196, 232, 188, width=20, color=gray, bend=10)
    T.brow(c, 280, 188, 356, 196, width=20, color=gray, bend=10)
    T.arc_mouth(c, 256, 352, 84, 18, width=9)
    T.blush(c, 158, 296)
    T.blush(c, 354, 296)
    save(c, "default")
    c = T.face_canvas()
    T.eye(c, 200, 240, w=34, h=26)
    T.eye(c, 312, 240, w=34, h=26)
    T.wrinkles(c, 200, 240, -1)
    T.wrinkles(c, 312, 240, 1)
    T.brow(c, 154, 192, 232, 210, width=20, color=gray)
    T.brow(c, 280, 210, 358, 192, width=20, color=gray)
    T.arc_mouth(c, 256, 354, 56, 2, width=9)
    save(c, "Determined")
    c = T.face_canvas()
    T.closed_eye(c, 200, 240, w=40)
    T.closed_eye(c, 312, 240, w=40)
    T.wrinkles(c, 200, 240, -1)
    T.wrinkles(c, 312, 240, 1)
    T.brow(c, 156, 186, 232, 176, width=20, color=gray, bend=12)
    T.brow(c, 280, 176, 356, 186, width=20, color=gray, bend=12)
    T.open_mouth(c, 256, 340, 104, 56)
    T.blush(c, 158, 296)
    T.blush(c, 354, 296)
    save(c, "Hype")


def faces_duck(save):
    # dau vit: kinh ram che mat (mesh) -> bieu cam nam o long may + ma; mieng la mo (mesh)
    c = T.face_canvas()
    T.eye(c, 190, 210, w=36, h=48)
    T.eye(c, 322, 210, w=36, h=48)
    T.brow(c, 150, 150, 222, 140, width=16, bend=6)
    T.brow(c, 290, 132, 362, 146, width=16, bend=10)  # nhuong 1 ben: "ngau"
    save(c, "default")
    c = T.face_canvas()
    T.eye(c, 190, 214, w=36, h=36)
    T.eye(c, 322, 214, w=36, h=36)
    T.brow(c, 148, 136, 224, 160, width=18)
    T.brow(c, 288, 160, 364, 136, width=18)
    save(c, "Determined")
    c = T.face_canvas()
    T.closed_eye(c, 190, 214, w=44)
    T.closed_eye(c, 322, 214, w=44)
    T.brow(c, 150, 136, 222, 124, width=16, bend=12)
    T.brow(c, 290, 124, 362, 136, width=16, bend=12)
    T.blush(c, 150, 270)
    T.blush(c, 362, 270)
    save(c, "Hype")


def faces_airking(save, skin):
    dark = (14, 10, 10, 255)
    c = T.face_canvas()
    # mat lim dim tu tin, 1 ben long may nhuong cao, cuoi nhech ve 1 ben
    T.eye(c, 198, 240, w=42, h=50)
    T.eye(c, 314, 240, w=42, h=50)
    c.poly([(170, 200), (226, 200), (226, 232), (170, 226)], skin)  # mi tren che nua mat trai
    c.poly([(286, 204), (342, 200), (342, 226), (286, 232)], skin)
    lid_line(c, 198, 222, 54, -0.05)
    lid_line(c, 314, 222, 54, 0.05)
    T.brow(c, 162, 190, 230, 192, width=15, color=dark, bend=2)
    T.brow(c, 282, 176, 350, 166, width=15, color=dark, bend=14)
    T.arc_mouth(c, 276, 318, 76, 12, tilt=-18)
    c.line([(310, 312), (318, 304)], INK, 7)  # khoe mieng
    save(c, "default")
    c = T.face_canvas()
    T.eye(c, 198, 242, w=42, h=40)
    T.eye(c, 314, 242, w=42, h=40)
    lid_line(c, 198, 226, 54, 0.12, 9)
    lid_line(c, 314, 226, 54, -0.12, 9)
    T.brow(c, 160, 182, 230, 204, width=17, color=dark)
    T.brow(c, 282, 204, 352, 182, width=17, color=dark)
    T.arc_mouth(c, 260, 320, 58, -4)
    save(c, "Determined")
    c = T.face_canvas()
    T.closed_eye(c, 198, 240, w=48)
    T.closed_eye(c, 314, 240, w=48)
    T.brow(c, 162, 178, 230, 170, width=15, color=dark, bend=10)
    T.brow(c, 282, 170, 350, 178, width=15, color=dark, bend=10)
    T.open_mouth(c, 260, 298, 118, 58)
    save(c, "Hype")


def faces_void(save):
    purple = (200, 140, 255, 255)
    # khong co mat nguoi: chi 2 mat tim phat sang tren nen toi (nen = mau da toi)
    c = T.face_canvas()
    glow_ellipse(c, 200, 236, 30, 14, purple)
    glow_ellipse(c, 312, 236, 30, 14, purple)
    almond(c, 200, 236, 64, 26, (235, 215, 255, 255), tilt=0.12)
    almond(c, 312, 236, 64, 26, (235, 215, 255, 255), tilt=-0.12)
    save(c, "default")
    c = T.face_canvas()
    glow_ellipse(c, 200, 240, 30, 10, purple)
    glow_ellipse(c, 312, 240, 30, 10, purple)
    almond(c, 200, 240, 66, 14, (245, 230, 255, 255), tilt=0.3)
    almond(c, 312, 240, 66, 14, (245, 230, 255, 255), tilt=-0.3)
    save(c, "Determined")
    c = T.face_canvas()
    glow_ellipse(c, 200, 232, 40, 26, purple, spread=2.8)
    glow_ellipse(c, 312, 232, 40, 26, purple, spread=2.8)
    almond(c, 200, 232, 70, 40, (255, 245, 255, 255))
    almond(c, 312, 232, 70, 40, (255, 245, 255, 255))
    save(c, "Hype")


def faces_solarius(save):
    gold = (255, 205, 80, 255)
    glow = (255, 225, 120, 255)

    def gold_eye(cx, cy, h=46):
        glow_ellipse(c, cx, cy, 20, h / 2, glow, layers=5, spread=1.9)
        c.ellipse(cx - 21, cy - h / 2, cx + 21, cy + h / 2, gold)
        c.ellipse(cx - 9, cy - h / 2 + 6, cx + 3, cy - h / 2 + 18, (255, 255, 240, 255))

    c = T.face_canvas()
    gold_eye(200, 240)
    gold_eye(312, 240)
    T.brow(c, 166, 196, 230, 192, width=10, color=(235, 225, 200, 255), bend=8)
    T.brow(c, 282, 192, 346, 196, width=10, color=(235, 225, 200, 255), bend=8)
    T.arc_mouth(c, 256, 318, 60, 10, width=8)
    c.ellipse(246, 150, 266, 170, gold)  # dau mat troi tren tran
    save(c, "default")
    c = T.face_canvas()
    gold_eye(200, 244, h=28)
    gold_eye(312, 244, h=28)
    T.brow(c, 164, 196, 232, 212, width=11, color=(235, 225, 200, 255))
    T.brow(c, 280, 212, 348, 196, width=11, color=(235, 225, 200, 255))
    T.arc_mouth(c, 256, 320, 46, 1, width=8)
    c.ellipse(246, 150, 266, 170, gold)
    save(c, "Determined")
    c = T.face_canvas()
    T.closed_eye(c, 200, 244, w=44)
    T.closed_eye(c, 312, 244, w=44)
    glow_ellipse(c, 256, 160, 14, 14, glow, layers=5, spread=2.2)
    c.ellipse(244, 148, 268, 172, gold)
    T.brow(c, 166, 192, 230, 186, width=10, color=(235, 225, 200, 255), bend=10)
    T.brow(c, 282, 186, 346, 192, width=10, color=(235, 225, 200, 255), bend=10)
    T.open_mouth(c, 256, 300, 96, 46)
    save(c, "Hype")


# ---------------------------------------------------------------------------
# Quan ao rieng cho Void Walker va Solarius (khong phai ao dau)
# ---------------------------------------------------------------------------
def robe_void():
    """Ao choang tay dai toi mau + vet nut tim; quan toi + ung."""
    base, crack = T.hexc("#231937"), T.hexc("#9650FF")
    shirt = T.Canvas()
    regions = [T.TORSO, T.RIGHT_LIMB, T.LEFT_LIMB]
    for reg in regions:
        for face in ("U", "F", "B", "L", "R", "D"):
            x, y, w, h = reg[face]
            if reg is not T.TORSO and face == "D":
                continue
            T.gradient_rect(shirt, x, y, w, h if reg is T.TORSO else int(h * 0.82), T.shade(base, 1.15), T.shade(base, 0.85))
    # vet nut phat sang (ziczac)
    def zig(c, x0, y0, segs, step, color):
        pts = [(x0, y0)]
        for i in range(segs):
            pts.append((pts[-1][0] + (6 if i % 2 else -6) + (i % 3) * 2, pts[-1][1] + step))
        c.line(pts, color, 2.5)
    for reg, faces in ((T.TORSO, ("F", "B")), (T.RIGHT_LIMB, ("F", "R")), (T.LEFT_LIMB, ("F", "L"))):
        for face in faces:
            x, y, w, h = reg[face]
            zig(shirt, x + w * 0.35, y + 6, 6, h / 8, crack)
            zig(shirt, x + w * 0.7, y + h * 0.35, 4, h / 9, crack)
    x, y, w, h = T.TORSO["F"]
    shirt.rect(x, y + h - 22, w, 8, T.hexc("#120C1C"))  # dai lung
    shirt.rect(x + w / 2 - 8, y + h - 24, 16, 12, T.hexc("#6E5A8C"))
    pants = T.Canvas()
    for reg in (T.RIGHT_LIMB, T.LEFT_LIMB):
        for face in ("F", "B", "L", "R"):
            x, y, w, h = reg[face]
            T.gradient_rect(pants, x, y, w, h, T.shade(base, 1.0), T.shade(base, 0.7))
            pants.rect(x, y + h - 34, w, 34, T.hexc("#140F1E"))  # ung
            pants.rect(x, y + h - 36, w, 3, crack)
        x, y, w, h = reg["D"]
        pants.rect(x, y, w, h, T.hexc("#140F1E"))
    return shirt, pants


def robe_solarius():
    """Ao tunic trang nga vien vang, bieu tuong mat troi; tay de tran + vong tay vang; quan trang + sandal vang."""
    ivory, gold = T.hexc("#FAF6EB"), T.hexc("#E6B43C")
    shirt = T.Canvas()
    for face in ("U", "F", "B", "L", "R"):
        x, y, w, h = T.TORSO[face]
        T.gradient_rect(shirt, x, y, w, h, T.shade(ivory, 1.0), T.shade(ivory, 0.9))
    x, y, w, h = T.TORSO["F"]
    shirt.poly([(x + 40, y), (x + 88, y), (x + 64, y + 30)], gold)
    shirt.poly([(x + 48, y), (x + 80, y), (x + 64, y + 20)], (0, 0, 0, 0))
    shirt.rect(x, y + h - 26, w, 10, gold)  # dai vang
    for i in range(12):  # mat troi tren nguc
        a = i / 12 * 2 * math.pi
        shirt.line([(x + 64 + math.cos(a) * 12, y + 62 + math.sin(a) * 12), (x + 64 + math.cos(a) * 24, y + 62 + math.sin(a) * 24)], gold, 3)
    shirt.ellipse(x + 54, y + 52, x + 74, y + 72, gold)
    for face in ("F", "B", "L", "R"):
        x, y, w, h = T.TORSO[face]
        shirt.rect(x, y, w, 6, gold)
        T.stitch(shirt, x + 2, y + h - 12, x + w - 2, T.shade(gold, 0.8), step=8)
    for reg in (T.RIGHT_LIMB, T.LEFT_LIMB):  # vong tay vang
        for face in ("F", "B", "L", "R"):
            x, y, w, h = reg[face]
            shirt.rect(x, y + 22, w, 10, gold)
            shirt.rect(x, y + h - 34, w, 8, gold)
    pants = T.Canvas()
    for face in ("F", "B", "L", "R"):
        x, y, w, h = T.TORSO[face]
        T.gradient_rect(pants, x, y + int(h * 0.7), w, h - int(h * 0.7), ivory, T.shade(ivory, 0.92))
    for reg in (T.RIGHT_LIMB, T.LEFT_LIMB):
        for face in ("F", "B", "L", "R"):
            x, y, w, h = reg[face]
            T.gradient_rect(pants, x, y, w, int(h * 0.78), T.shade(ivory, 0.98), T.shade(ivory, 0.86))
            pants.rect(x, y + int(h * 0.78) - 8, w, 8, gold)
            pants.rect(x, y + h - 22, w, 22, gold)  # sandal vang
            pants.rect(x + 8, y + h - 34, 6, 14, gold)
            pants.rect(x + w - 14, y + h - 34, 6, 14, gold)
        x, y, w, h = reg["D"]
        pants.rect(x, y, w, h, T.shade(gold, 0.8))
    return shirt, pants


def canvas_image(c, size=(T.W, T.H)):
    return c.img.resize(size, Image.LANCZOS)


# ---------------------------------------------------------------------------
# Bang du lieu nhan vat (mau, quan ao, mat)
# ---------------------------------------------------------------------------
def clothing(key):
    """Tra ve (shirt_img, pants_img) 585x559 RGBA."""
    if key == "rookie":
        return (T.jersey_shirt("_tmp_shirt.png", "#F5F5F5", "#DC3737", 7, "ROOKIE", wrist="#1E1E1E", wrist_side="R", front_word="STREET"),
                T.shorts_pants("_tmp_pants.png", "#DC3737", "#F5F5F5", skin_socks="#F5F5F5", sock_height=0.08))
    if key == "buck":
        return (T.jersey_shirt("_tmp_shirt.png", "#E6C878", "#784B28", 46, "BUCK"),
                T.shorts_pants("_tmp_pants.png", "#784B28", "#E6C878", skin_socks="#FAFAFA", sock_height=0.42, sock_stripe="#784B28",
                               shoe="#8A8A8A", sole="#E8E8E8"))
    if key == "duck":
        return (T.jersey_shirt("_tmp_shirt.png", "#FAFAFA", "#D32F2F", 59, "DUNKY", front_word="QUACKS"),
                T.shorts_pants("_tmp_pants.png", "#D32F2F", "#FAFAFA", shoe="#FF9800", sole="#FFFFFF", lace="#FFFFFF"))
    if key == "airking":
        # ao DO vien den (chu game 2026-12-02); giu so 34 + chu rieng, KHONG dung so / logo cua cau thu hay doi that
        return (T.jersey_shirt("_tmp_shirt.png", "#D0202A", "#151515", 34, "AIR KING", wrist="#151515", wrist_side="R", front_word="SKY"),
                T.shorts_pants("_tmp_pants.png", "#D0202A", "#151515", skin_socks="#FFFFFF", sock_height=0.16, sock_stripe="#D0202A",
                               shoe="#151515", sole="#FFFFFF"))
    if key == "void":
        s, p = robe_void()
        return canvas_image(s), canvas_image(p)
    if key == "solarius":
        s, p = robe_solarius()
        return canvas_image(s), canvas_image(p)
    raise KeyError(key)


FACES = {
    "rookie": lambda save, skin: faces_rookie(save),
    "buck": lambda save, skin: faces_buck(save),
    "duck": lambda save, skin: faces_duck(save),
    "airking": faces_airking,
    "void": lambda save, skin: faces_void(save),
    "solarius": lambda save, skin: faces_solarius(save),
}


def draw_faces(key, skin_rgba):
    """-> {expr: Image 512x512 RGBA nen trong suot}"""
    out = {}

    def save(c, name):
        out[name] = c.img.resize((512, 512), Image.LANCZOS)

    FACES[key](save, skin_rgba)
    return out


if __name__ == "__main__":
    skins = {"rookie": "#EAB892", "buck": "#D6A076", "duck": "#FAFAFA", "airking": "#6E442A", "void": "#140F1E", "solarius": "#F5E6C8"}
    sheet = Image.new("RGBA", (3 * 200, 6 * 200), (0, 0, 0, 255))
    for row, (k, sk) in enumerate(skins.items()):
        faces = draw_faces(k, T.hexc(sk))
        for col, e in enumerate(("default", "Determined", "Hype")):
            bg = Image.new("RGBA", (512, 512), T.hexc(sk))
            bg.alpha_composite(faces[e])
            sheet.alpha_composite(bg.resize((200, 200), Image.LANCZOS), (col * 200, row * 200))
    p = os.path.join(OUT, "faces_cast.jpg")
    sheet.convert("RGB").save(p, quality=92)
    print("wrote", p)
