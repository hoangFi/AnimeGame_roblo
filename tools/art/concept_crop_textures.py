"""Cat texture R6 (Body_Texture.png 6 o + Face_Texture.png) thang tu ban phac da duyet (3 goc FRONT / 3-4 / BACK, 1536x1024).
Dung khi GPT het luot: lay tung khoi R6 (than, tay, chan, mat) tu goc FRONT va BACK theo ti le R6 chuan:
  rong than + 2 tay = 4u, than 2u x 2u, tay/chan 1u x 2u, dau ~1.2u.
python tools/art/concept_crop_textures.py <Key> <concept.png> [--debug]
-> assets/exports/Anime_R6/<Key>/textures/Body_Texture.png, Face_Texture.png (+ work/crop_debug.png)"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
OUT_ROOT = ROOT / 'assets/exports/Anime_R6'


def view_mask(a, x0, x1):
    """mask khac nen cho cot [x0, x1); nen = trung vi 6 cot sat 2 mep moi hang."""
    v = a[:, x0:x1].astype(np.int16)
    bg = np.median(np.concatenate([v[:, 3:9], v[:, -9:-3]], axis=1), axis=1)[:, None, :]
    return np.abs(v - bg).max(axis=2) > 30


def runs(flags):
    out, start = [], None
    for i, f in enumerate(flags):
        if f and start is None:
            start = i
        if not f and start is not None:
            out.append((start, i)); start = None
    if start is not None:
        out.append((start, len(flags)))
    return out


def body_box(a, x0, x1):
    m = view_mask(a, x0, x1)
    rows = m.sum(axis=1) > 3
    rr = runs(rows)
    rr = [r for r in rr if r[1] - r[0] > 4]
    # tu duoi len: run thap (<70px) o day = nhan FRONT/BACK -> bo; run tiep theo = nguoi
    while rr and rr[-1][1] - rr[-1][0] < 70:
        rr.pop()
    top, bot = rr[-1]
    xs0 = np.full(m.shape[0], -1); xs1 = np.full(m.shape[0], -1)
    for y in range(top, bot):
        c = np.nonzero(m[y])[0]
        if len(c):
            xs0[y], xs1[y] = c[0], c[-1]
    w = (xs1 - xs0).astype(float)
    span = bot - top
    leg_w = np.median(w[bot - int(.22 * span):bot - int(.06 * span)])
    # day tay (y_ab): tu duoi len, hang dau tien rong > 1.45 x chan
    y = bot - int(.06 * span)
    while y > top and w[y] < 1.45 * leg_w:
        y -= 1
    y_ab = y + 1
    u = float(np.median(w[y_ab - int(.5 * leg_w):y_ab - 2])) / 4
    # vai (y_sh): tu giua tay di len, hang dau tien hep < 3.2u
    y = y_ab - int(.8 * u)
    while y > top and w[y] >= 3.2 * u:
        y -= 1
    y_sh = y + 1
    cx = float(np.median((xs0 + xs1)[y_sh + int(.3 * u):y_ab - 2])) / 2
    # hong (y_hip): duong khe toi giua 2 chan, tinh tu duoi len (cho phep ho <= 8 hang)
    lum = a[:, x0:x1].astype(np.float32).mean(axis=2)
    c = int(round(cx))
    dark = (lum[:, c - 5:c + 6] < 70).any(axis=1)
    y, gap, y_hip = bot - int(.05 * span), 0, None
    while y > y_ab:
        gap = 0 if dark[y] else gap + 1
        if gap > 8:
            y_hip = y + gap; break
        y -= 1
    if y_hip is None or not (y_ab <= y_hip < bot - .5 * u):
        y_hip = int(y_ab + .35 * (bot - y_ab))
    return dict(top=top, bot=bot, y_ab=y_ab, y_hip=y_hip, y_sh=y_sh, u=u, cx=cx + x0, leg_w=leg_w)


def crop(img, box, size, inset=3):
    l, t, r, b = box
    return img.crop((int(round(l + inset)), int(round(t + inset)), int(round(r - inset)), int(round(b - inset)))).resize(size, Image.LANCZOS)


def main():
    key, concept = sys.argv[1], Path(sys.argv[2])
    img = Image.open(concept).convert('RGB')
    a = np.asarray(img)
    W = img.width
    f = body_box(a, 0, W // 3)
    bk = dict(f)  # goc BACK: cung ti le/do cao voi FRONT (ao choang/long vu lam lech do tim), chi lay tam x tu 2 chan
    mb = view_mask(a, 2 * W // 3, W)
    cs = []
    for y in range(int(f['y_hip'] + .2 * (f['bot'] - f['y_hip'])), int(f['bot'] - .15 * (f['bot'] - f['y_hip']))):
        c = np.nonzero(mb[y])[0]
        if len(c):
            cs.append((c[0] + c[-1]) / 2)
    bk['cx'] = float(np.median(cs)) + 2 * W // 3
    out = OUT_ROOT / key / 'textures'; out.mkdir(parents=True, exist_ok=True)
    body = Image.new('RGB', (1024, 1024))
    for b, slot in ((f, 0), (bk, 512)):
        u, cx = b['u'], b['cx']
        body.paste(crop(img, (cx - u, b['y_sh'], cx + u, b['y_hip']), (512, 512)), (slot, 0))
    # tay: FRONT = tay ben trai anh (tay phai nhan vat); BACK = tay ben phai anh
    u, cx = f['u'], f['cx']
    body.paste(crop(img, (cx - 2 * u, f['y_sh'], cx - u, f['y_ab']), (256, 512)), (0, 512))
    ub, cxb = bk['u'], bk['cx']
    body.paste(crop(img, (cxb + ub, bk['y_sh'], cxb + 2 * ub, bk['y_ab']), (256, 512)), (256, 512))
    body.paste(crop(img, (cx - u, f['y_hip'], cx, f['bot']), (256, 512)), (512, 512))
    body.paste(crop(img, (cxb, bk['y_hip'], cxb + ub, bk['bot']), (256, 512)), (768, 512))
    body.save(out / 'Body_Texture.png')
    # mat: o dau R6 phia tren vai, rong 1.2u, cao 1.2u
    hw = .6 * u
    fb = (cx - hw, f['y_sh'] - 1.28 * u, cx + hw, f['y_sh'] - .08 * u)
    face = crop(img, fb, (1024, 1024), inset=0)
    # goc tron cua dau ve tren nen xam -> to bang mau da (trung vi vung ma)
    fa = np.asarray(face).astype(np.int16)
    bgc = np.median(np.concatenate([a[int(fb[1]):int(fb[3]), 3:9], a[int(fb[1]):int(fb[3]), W // 3 - 9:W // 3 - 3]], axis=1).reshape(-1, 3), axis=0)
    skin = np.median(np.concatenate([fa[640:760, 150:300].reshape(-1, 3), fa[640:760, 724:874].reshape(-1, 3)]), axis=0)
    isbg = np.abs(fa - bgc).max(axis=2) < 22
    fa[isbg] = skin
    face = Image.fromarray(fa.astype(np.uint8))
    face.save(out / 'Face_Texture.png')
    if '--debug' in sys.argv:
        d = img.copy(); dr = ImageDraw.Draw(d)
        for b in (f, bk):
            u, cx = b['u'], b['cx']
            for bx in ((cx - u, b['y_sh'], cx + u, b['y_hip']), (cx - 2 * u, b['y_sh'], cx - u, b['y_ab']), (cx + u, b['y_sh'], cx + 2 * u, b['y_ab']),
                       (cx - u, b['y_hip'], cx, b['bot']), (cx, b['y_hip'], cx + u, b['bot'])):
                dr.rectangle(bx, outline=(255, 0, 255), width=2)
        dr.rectangle(fb, outline=(0, 200, 255), width=2)
        (OUT_ROOT / key / 'work').mkdir(parents=True, exist_ok=True)
        d.save(OUT_ROOT / key / 'work' / 'crop_debug.png')
    print('CROP_OK', key, {k: round(v, 1) for k, v in f.items()}, 'u_back', round(bk['u'], 1))


main()
