"""
Hoa tiet "o vuong nho" (stud) theo spec GPT (docs/reference/plot_redesign/stud_texture_gpt.md):
  - 1 mau chuan cho ca game: luoi 4x4, o vuong = 40.6% khoang cach, bo goc 15% canh o
  - DO BONG THEO HUONG: o NOI = tren-trai sang / duoi-phai toi / giua sang;
                        o LOM = tren-trai toi / duoi-phai sang / giua toi; xen ke kieu caro
  - gia tri xam: nen 200, noi giua 222 / sang 242 / toi 172, lom giua 158 / toi 130 / sang 218
  - xuat SAN MAU cho tung vat lieu: mau = goc * (1 + do_tuong_phan * (xam/200 - 1))  -> khong lam toi mau goc
Ra (assets/plotkit/):
  stud_master.png              xam 256 (Blender bake / MaterialVariant can tint)
  mat_<Ten>.png                anh mau san cho MaterialVariant (Part/MeshPart Color = trang)
  studs.png, ground_checker.png  ban cu giu ten (studs = master, ground_checker = co)
Chay: python tools/art/make_stud_textures.py
"""

import json
import os

from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "plotkit")
os.makedirs(OUT, exist_ok=True)
SS = 4
BG = 200
RAISED = {"center": 222, "tl": 242, "br": 172}
INSET = {"center": 158, "tl": 130, "br": 218}

# ten, mau 1, mau 2 (caro, None = 1 tong), anh px, luoi, tuong phan, StudsPerTile
MATERIALS = [
    ("Grass", "85D83A", "71BF31", 512, 6, 1.0, 12),
    ("Dirt", "96643D", "805533", 512, 6, 1.0, 12),
    ("Court", "586A88", None, 256, 4, 0.65, 8),
    ("CourtKey", "E6A34E", None, 256, 4, 0.65, 8),
    ("Sidewalk", "B9BEC7", None, 256, 4, 0.65, 6),
    ("WallBlue", "79A9BE", None, 256, 4, 0.85, 6),
    ("Roof", "394B70", None, 256, 4, 0.75, 6),
    ("Wood", "BC9059", None, 256, 4, 0.85, 4),
    ("Foliage", "75C72D", None, 256, 4, 1.0, 6),
]


def gray_tile(px, grid, checker_cells=0):
    """Anh xam (L) px x px; checker_cells>0: tra ve them mat na o caro lon (moi o caro = checker_cells o nho)."""
    W = px * SS
    im = Image.new("L", (W, W), BG)
    d = ImageDraw.Draw(im)
    pitch = W / grid
    sq = pitch * 0.40625
    r = sq * 0.15
    e = max(1.5 * SS * px / 256, SS)  # be rong canh do bong (~1.5-2 px o 256)
    for j in range(grid):
        for i in range(grid):
            cx, cy = (i + 0.5) * pitch, (j + 0.5) * pitch
            x0, y0, x1, y1 = cx - sq / 2, cy - sq / 2, cx + sq / 2, cy + sq / 2
            s = RAISED if (i + j) % 2 == 0 else INSET
            d.rounded_rectangle([x0, y0, x1, y1], radius=r, fill=s["br"])  # canh duoi-phai
            d.rounded_rectangle([x0, y0, x1 - e, y1 - e], radius=r, fill=s["tl"])  # canh tren-trai
            d.rounded_rectangle([x0 + e, y0 + e, x1 - e, y1 - e], radius=max(r - e, 1), fill=s["center"])
    im = im.resize((px, px), Image.LANCZOS)
    mask = None
    if checker_cells:
        mask = Image.new("L", (px, px), 0)
        md = ImageDraw.Draw(mask)
        cell = px / grid * checker_cells
        n = int(round(px / cell))
        for j in range(n):
            for i in range(n):
                if (i + j) % 2 == 1:
                    md.rectangle([i * cell, j * cell, (i + 1) * cell - 1, (j + 1) * cell - 1], fill=255)
    return im, mask


def colorize(gray, hex1, contrast, hex2=None, mask=None):
    c1 = tuple(int(hex1[k:k + 2], 16) for k in (0, 2, 4))
    c2 = tuple(int(hex2[k:k + 2], 16) for k in (0, 2, 4)) if hex2 else c1
    W, H = gray.size
    out = Image.new("RGB", (W, H))
    gp, op = gray.load(), out.load()
    mp = mask.load() if mask else None
    for y in range(H):
        for x in range(W):
            f = 1 + contrast * (gp[x, y] / BG - 1)
            base = c2 if (mp and mp[x, y] > 127) else c1
            op[x, y] = tuple(max(0, min(255, int(round(v * f)))) for v in base)
    return out


if __name__ == "__main__":
    master, _ = gray_tile(256, 4)
    master.save(os.path.join(OUT, "stud_master.png"))
    master.save(os.path.join(OUT, "studs.png"))
    meta = {}
    for name, h1, h2, px, grid, contrast, spt in MATERIALS:
        g, mask = gray_tile(px, grid, 3 if h2 else 0)
        img = colorize(g, h1, contrast, h2, mask)
        img.save(os.path.join(OUT, "mat_%s.png" % name))
        meta[name] = {"color": h1, "color2": h2, "px": px, "grid": grid, "contrast": contrast, "studsPerTile": spt}
        if name == "Grass":
            img.save(os.path.join(OUT, "ground_checker.png"))
        if name in ("Grass", "WallBlue", "Roof"):  # ban giam tuong phan cho bang thu D
            colorize(g, h1, contrast * 0.6, h2, mask).save(os.path.join(OUT, "mat_%s_low.png" % name))
    with open(os.path.join(OUT, "materials.json"), "w") as f:
        json.dump(meta, f, indent=1)
    print("wrote stud_master.png + %d materials" % len(MATERIALS))
