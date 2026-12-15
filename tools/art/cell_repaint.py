"""To lai mau xanh + rai dom ngau nhien cho texture lay tu model Cell (owner 2026-12-11: 'son lai mau de khong giong y chang,
to lai mau xanh roi them dom, random hon'). Dung cho:
  assets/exports/Anime_R6/Sello/model/Sello_CellParts.png   (mao + vom + ma, tu cell_model_prep.py)
  assets/exports/Anime_R6/Sello/textures/Body_Texture.png   (than, tu cell_body_atlas.py)
Moi file: lan dau sao ban goc -> <ten>_src.png, cac lan sau luon to tu ban _src (chay lai khong chong lop).
Vung xanh (ke ca dom cu) -> phang 1 mau BASE; dom moi = da giac meo ngau nhien mau SPOT vien INK, cat theo vung xanh.
Chay: python -I tools/art/cell_repaint.py [seed]   |   mat: python -I tools/art/cell_repaint.py face
"""
import math, random, shutil, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
S = ROOT / 'assets/exports/Anime_R6/Sello'
JOBS = [(S / 'model/Sello_CellParts.png', (10, 40), .6), (S / 'textures/Body_Texture.png', (10, 28), .24)]  # (file, ban kinh dom px, ti le phu dom)
BASE, SPOT, INK = (158, 204, 92), (84, 142, 56), (38, 66, 30)


def green_mask(rgb):
    hsv = np.asarray(Image.fromarray(rgb).convert('HSV')).astype(int)
    h, s, v = hsv[..., 0], hsv[..., 1], hsv[..., 2]
    m = (h >= 38) & (h <= 95) & (s >= 60) & (v >= 40)
    im = Image.fromarray((m * 255).astype(np.uint8))
    im = im.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.MinFilter(3))  # lap lo vien dom cu (khu rang cua)
    return np.asarray(im) > 127


def blob(cx, cy, r, rnd):
    n = rnd.randint(6, 10); a0 = rnd.random() * math.tau
    sx, sy = 1 + rnd.uniform(-.25, .35), 1 + rnd.uniform(-.25, .2)
    rot = rnd.random() * math.tau
    pts = []
    for i in range(n):
        a = a0 + math.tau * i / n + rnd.uniform(-.25, .25)
        rr = r * rnd.uniform(.7, 1.1)
        x, y = math.cos(a) * rr * sx, math.sin(a) * rr * sy
        pts.append((cx + x * math.cos(rot) - y * math.sin(rot), cy + x * math.sin(rot) + y * math.cos(rot)))
    return pts


def repaint(path, rad, density, seed):
    src = path.with_name(path.stem + '_src.png')
    if not src.exists():
        shutil.copy2(path, src)
    im = Image.open(src)
    alpha = im.getchannel('A') if im.mode == 'RGBA' else None
    rgb = np.asarray(im.convert('RGB')).copy()
    m = green_mask(rgb)
    # giu sang toi lon cua ban goc (loc trung vi xoa dom cu / net manh) -> mau phang BASE nhan he so sang
    lum = np.asarray(Image.fromarray(rgb).convert('L')).astype(float)
    med = max(float(np.median(lum[m])), 1)
    lum[~m | (lum < med * .84)] = med  # xoa dom cu (diem toi trong vung xanh) + ngoai vung -> chi con khoi sang lon
    lum = np.asarray(Image.fromarray(lum.astype(np.uint8)).filter(ImageFilter.GaussianBlur(rad[0] * .6))).astype(float)
    k = np.clip(lum / med, .8, 1.15)[..., None]
    rgb[m] = np.clip(np.array(BASE, float) * k, 0, 255).astype(np.uint8)[m]
    H, W = m.shape
    ys, xs = np.nonzero(m)
    rnd = random.Random(seed)
    layer = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(layer)
    want = int(m.sum() * density / (math.pi * ((rad[0] + rad[1]) / 2) ** 2))
    placed = []
    for _ in range(want * 30):
        if len(placed) >= want:
            break
        i = rnd.randrange(len(xs)); cx, cy = int(xs[i]), int(ys[i])
        r = rnd.uniform(*rad) * (rnd.random() ** .6)  # nhieu dom nho, it dom to
        r = max(r, rad[0] * .45)
        if any((cx - px) ** 2 + (cy - py) ** 2 < ((r + pr) * 1.15) ** 2 for px, py, pr in placed):
            continue
        y0, y1, x0, x1 = max(cy - int(r), 0), min(cy + int(r) + 1, H), max(cx - int(r), 0), min(cx + int(r) + 1, W)
        if m[y0:y1, x0:x1].mean() < .6:  # dom nam tron trong vung xanh (khong tran qua vien den / seam)
            continue
        d.polygon(blob(cx, cy, r, rnd), fill=SPOT + (255,), outline=INK + (255,), width=max(2, int(r / 7)))
        placed.append((cx, cy, r))
    lay = np.asarray(layer)
    sel = (lay[..., 3] > 0) & m
    sh = np.clip(np.array(lay[..., :3], float) * (.55 + .45 * k), 0, 255).astype(np.uint8)  # dom cung theo sang toi
    rgb[sel] = sh[sel]
    out = Image.fromarray(rgb)
    if alpha is not None:
        out.putalpha(alpha)
    out.save(path)
    print('REPAINT', path.name, 'green px', int(m.sum()), 'spots', len(placed))


if __name__ == '__main__' and 'face' not in sys.argv:
    seed = int(sys.argv[1]) if len(sys.argv) > 1 else 11
    for i, (p, rad, dens) in enumerate(JOBS):
        repaint(p, rad, dens, seed + i)


EYE_TOP, FACE_SX, FACE_SY = .405, 1.18, 1.12  # mep tren mat (ti le anh) dat sat vanh mao; phong to ngang / doc


def face_fix(eye_top=EYE_TOP, sx=FACE_SX, sy=FACE_SY, out_name='Face_Texture.png'):
    """Mat Sello (GPT, textures/Face_Texture_v3raw.png): owner 12-11 'mat phai sat vanh mao, keo mat / cho mat to len'.
    Vanh mao (Sello_CellParts) chu V: giua z 2.47, x+-.25 z 2.51, x+-.4 z 2.6; mat truoc dau R6: y anh ~ (3.124 - z) / 1.25
    -> vanh o y ~ .42-.52. Phong to mat (sx, sy) quanh tam ngang, dich cho mep tren mat (raw y RAW_EYE) nam o eye_top;
    phan tren cung (bi mu che) lap mau theo cot: vang neu ben duoi la ma vang, con lai tim mat na. Day duoi bi cat bot."""
    t = S / 'textures'
    raw = Image.open(t / 'Face_Texture_v3raw.png').convert('RGB')
    a = np.asarray(raw)
    H, W = a.shape[:2]
    v = a.max(axis=2)
    band = int(np.median([next((y for y in range(H // 2) if v[y, x] >= 70), 0) for x in range(W // 4, 3 * W // 4)]))
    RAW_EYE = (band + 8) / H  # mep tren mat ngay duoi dai toi
    big = raw.resize((int(W * sx), int(H * sy)), Image.LANCZOS)
    ox = (W - big.width) // 2
    oy = int(eye_top * H - RAW_EYE * big.height)
    out = Image.new('RGB', (W, H))
    out.paste(big, (ox, oy))
    o = np.asarray(out).copy()
    hsv = np.asarray(raw.convert('HSV')).reshape(-1, 3).astype(int); flat = a.reshape(-1, 3)
    purple = np.median(flat[(hsv[:, 0] > 185) & (hsv[:, 0] < 215) & (hsv[:, 1] > 120) & (hsv[:, 2] > 90)], axis=0)  # mau mat na tim
    top = max(int(eye_top * H) - 2, 0)
    for x in range(W):
        below = o[min(top + 10, H - 1), x].astype(int)
        gold = below[0] > 180 and below[1] > 150 and below[2] < 120
        col = o[:top + 1, x].max(axis=1)
        dark = col < 70
        o[:top + 1, x][dark] = below if gold else purple
    Image.fromarray(o).save(t / out_name); print('FACE_FIX', out_name, 'band', band, 'shift', oy, 'size', big.size)


if __name__ == '__main__' and 'face' in sys.argv:
    face_fix()
