"""Mat NPC anime 119-160 ve lai bang GPT (luoi 3x2, nen da phang, khong toc) -> Face_Texture.png.
Mat cu cat tu ban phac dinh toc/vien -> lo ra 2 ben dau; ban GPT moi sach nhu mat One Piece da duyet.
Dau vao: work/faces42/gen_<Set>.png (1536x1024, 6 o theo thu tu SETS). Ban cu giu: Face_Texture_raw.png (cat goc),
Face_Texture_crop.png (ban lam sach elip truoc do).

python tools/art/anime42_faces_gpt.py [--dir work/faces42/v2] <Set> [...]   -> ghi Face_Texture.png + bake lai (anime_r6_bake.py)
Mat duoc co vao giua 60% be ngang (mep dau R6 bo tron -> net sat mep bi cat, vd kinh Hyugo v1), tru WRAP (bit mat vong dau).
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
GEN = ROOT / 'work/faces42'
WRAP = {'Gojou'}
SAFE = (.16, .84)  # vung ngang an toan tren mat truoc dau
SKIN = {'Jenos': (253, 208, 171)}  # GPT to nen da vang -> doi ve da thuong
SETS = {
    'DemonSlayer': 'Zenitzu Nezko Tanjro Ruy Giyuo',
    'JJK': 'Nobra Megumo Yuje Todu Sukuno Gojou',
    'Bleach': 'Rukya Renjo Ichigu Byakuo Kenpachy Aizo',
    'MHA': 'Urarako Kirishma Dekko Todoroku Bakugon AllMighty',
    'OPM': 'MumenBiker Jenos Sonik Tatsumako Boroz Saitamo',
    'Kuroko': 'Hyugo Kiseo Kagama Kuroka Midorimo Aomino',
    'SoloLeveling': 'Jinwu Jinho Haein JinwuShadow',
}


def tiles(img):
    """Cat 6 o: trong moi o danh nghia 512x512, lay hop bao vung khong trang, thu vao 6px de bo vien/khe."""
    a = np.asarray(img.convert('RGB')).astype(np.int16)
    H, W, _ = a.shape
    out = []
    for i in range(6):
        x0, y0 = (i % 3) * W // 3, (i // 3) * H // 2
        c = a[y0:y0 + H // 2, x0:x0 + W // 3]
        m = (c.min(2) < 235)
        cols, rows = np.where(m.mean(0) > .5)[0], np.where(m.mean(1) > .5)[0]
        if len(cols) < 50 or len(rows) < 50:
            out.append(None)
            continue
        box = (x0 + cols[0] + 6, y0 + rows[0] + 6, x0 + cols[-1] - 5, y0 + rows[-1] - 5)
        out.append(img.crop(box))
    return out


def fit(a, skin, key):
    """Co toan bo net ve (khac mau da) vao SAFE theo chieu ngang, giu tam doc; tra ve anh moi + ti le co."""
    if key in WRAP:
        return a, 1.0
    d = np.abs(a.astype(np.int16) - skin.astype(np.int16)).sum(2) > 60
    cols, rows = np.where(d.mean(0) > .002)[0], np.where(d.mean(1) > .002)[0]
    if not len(cols):
        return a, 1.0
    W = a.shape[1]
    x0, x1, y0, y1 = cols[0] / W, (cols[-1] + 1) / W, rows[0] / W, (rows[-1] + 1) / W
    k = min(1.0, (SAFE[1] - SAFE[0]) / (x1 - x0), .8 / (y1 - y0))
    if k >= .999:
        return a, 1.0
    im = Image.fromarray(a).crop((int(x0 * W), int(y0 * W), int(x1 * W), int(y1 * W)))
    w, h = max(1, int(im.width * k)), max(1, int(im.height * k))
    canvas = Image.new('RGB', (W, W), tuple(int(c) for c in skin))
    cy = (y0 + y1) / 2 * W
    canvas.paste(im.resize((w, h), Image.LANCZOS), (int(W / 2 - w / 2), int(cy - h / 2)))
    return np.asarray(canvas).copy(), k


def apply(set_name):
    src = Image.open(GEN / f'gen_{set_name}.png').convert('RGB')
    for key, t in zip(SETS[set_name].split(), tiles(src)):
        if t is None:
            print('MISS', key)
            continue
        tex = ROOT / f'assets/exports/Anime_R6/{key}/textures'
        cur, keep = tex / 'Face_Texture.png', tex / 'Face_Texture_crop.png'
        if not keep.exists():
            Image.open(cur).save(keep)
        t = t.resize((1024, 1024), Image.LANCZOS)
        # mep 8px = mau da trung vi (tranh vet vien GPT lo ra 2 ben dau)
        a = np.asarray(t).copy()
        skin = np.median(np.concatenate([a[20:60, 20:60].reshape(-1, 3), a[20:60, -60:-20].reshape(-1, 3)]), 0)
        if key in SKIN:
            near = np.abs(a.astype(np.int16) - skin.astype(np.int16)).sum(2) < 45
            skin = np.array(SKIN[key], np.float64)
            a[near] = skin
        a[:8], a[-8:], a[:, :8], a[:, -8:] = skin, skin, skin, skin
        a, k = fit(a, skin, key)
        Image.fromarray(a).save(cur)
        subprocess.run([sys.executable, str(ROOT / 'tools/art/anime_r6_bake.py'), key], check=True, capture_output=True)
        print('FACE', key, 'fit %.2f' % k, tuple(int(c) for c in skin))


if __name__ == '__main__':
    args = sys.argv[1:]
    if args[:1] == ['--dir']:
        GEN = ROOT / args[1]
        args = args[2:]
    for s in args or list(SETS):
        apply(s)
