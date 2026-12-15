"""Lam sach Face_Texture.png cua NPC anime 119-160: anh mat cat tu ban phac con dinh toc/vien/co ao o mep -> quan sang
2 ben dau R6 trong xau. Giu vung mat-mui-mieng (elip mem), ngoai elip = mau da phang (trung vi vung ma/mui).
Ban goc giu o textures/Face_Texture_raw.png (chay lai lay tu ban goc, khong chong lop).

python tools/art/anime42_faceclean.py [Key ...]   (mac dinh: 42 nhan vat tru SKIP)
Tuy chinh tung nhan vat: TUNE[key] = dict(cy, rx, ry, feather)
"""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from anime42_hair import chars  # noqa: E402

SKIP = {'SmilingStatue', 'Igrys', 'Inoske'}  # mat da / mu kin / mat na heo: giu nguyen
BASE = dict(cx=.5, cy=.6, rx=.42, ry=.3, top=.22, feather=.07, hair=0, blob=31)
TUNE = {
    'Hyugo': dict(rx=.47), 'Midorimo': dict(rx=.47),  # kinh tran ngang mat
    'MumenBiker': dict(rx=.9, cy=.55, top=.32),  # kinh bao ho vong quanh dau
    'Gojou': dict(rx=.9, cy=.55, top=.3),  # bit mat vong quanh dau
}


def skin_of(a):
    """Mau da = mau pho bien nhat (luong tu 8) trong cac diem trong giong da; khong co thi lay trung vi vung ma."""
    q = (a.reshape(-1, 3) // 8).astype(np.int32)
    r, g, b = q[:, 0] * 8, q[:, 1] * 8, q[:, 2] * 8
    ok = (r > 150) & (r >= g) & (g >= b) & (r - b > 15)
    if ok.mean() > .1:
        keys = q[ok][:, 0] * 65536 + q[ok][:, 1] * 256 + q[ok][:, 2]
        v, c = np.unique(keys, return_counts=True)
        top = v[c.argmax()]
        return np.array([(top >> 16) * 8 + 4, ((top >> 8) & 255) * 8 + 4, (top & 255) * 8 + 4], np.float32)
    h, w, _ = a.shape
    pts = []
    for fx, fy in ((.25, .72), (.75, .72), (.5, .66), (.35, .85), (.65, .85)):
        x, y = int(fx * w), int(fy * h)
        pts.append(a[y - 12:y + 12, x - 12:x + 12].reshape(-1, 3))
    p = np.concatenate(pts)
    lum = p.mean(1)
    p = p[lum > np.percentile(lum, 40)]  # bo net ve toi
    return np.median(p, 0)


def clean(key):
    tex = ROOT / f'assets/exports/Anime_R6/{key}/textures'
    raw = tex / 'Face_Texture_raw.png'
    if not raw.exists():
        Image.open(tex / 'Face_Texture.png').save(raw)
    a = np.asarray(Image.open(raw).convert('RGB')).astype(np.float32)
    h, w, _ = a.shape
    t = dict(BASE, **TUNE.get(key, {}))
    yy, xx = np.mgrid[0:h, 0:w]
    ry = np.where(yy / h < t['cy'], t['top'], t['ry'])  # nua tren elip thap hon (toc ve tren tran)
    d = np.sqrt(((xx / w - t['cx']) / t['rx']) ** 2 + ((yy / h - t['cy']) / ry) ** 2)
    m = np.clip((1 + t['feather'] / min(t['rx'], t['ry']) - d) / (t['feather'] / min(t['rx'], t['ry'])), 0, 1)[..., None]
    skin = skin_of(a)
    # mang toc ve tren mat (mai lon): mau gan hair_color, mang day (mo->dong bo net may/vien mong) -> to da
    hc = np.array(chars()[key]['hair_color']) * 255
    if not t['hair']:
        out = a * m + skin * (1 - m)
        Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(tex / 'Face_Texture.png')
        return key, tuple(int(c) for c in skin)
    near = (np.linalg.norm(a - hc, axis=2) < t['hair']) & (np.linalg.norm(a - skin, axis=2) > 40)
    mk = Image.fromarray((near * 255).astype(np.uint8))
    mk = mk.filter(ImageFilter.MinFilter(t['blob'])).filter(ImageFilter.MaxFilter(t['blob'] + 10)).filter(ImageFilter.GaussianBlur(6))
    hm = (np.asarray(mk).astype(np.float32) / 255)[..., None]
    m = m * (1 - hm)
    out = a * m + skin * (1 - m)
    Image.fromarray(out.clip(0, 255).astype(np.uint8)).save(tex / 'Face_Texture.png')
    return key, tuple(int(c) for c in skin)


if __name__ == '__main__':
    keys = sys.argv[1:] or [k for k in chars() if k not in SKIP]
    for k in keys:
        print('FACE', *clean(k), flush=True)
