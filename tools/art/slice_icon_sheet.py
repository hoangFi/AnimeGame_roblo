"""Tach sheet icon GPT (nen magenta #FF00FF, hoac nen den cho texture hieu ung) thanh tung PNG trong suot.
Tach theo khe trong: tim cac dai hang co noi dung, trong moi dai tim cac dai cot -> moi o = 1 icon, cat sat + le.
python tools/art/slice_icon_sheet.py <sheet.png> <out_dir> name1 name2 ... [--black] [--grid=3x2]
  --black : nen den, alpha = do sang (dung cho ParticleEmitter / glow, ve trang tren den)."""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

MAG = np.array([255, 0, 255], dtype=np.float32)


def bands(flags, min_gap, min_len):
    out, start, gap = [], None, 0
    for i, f in enumerate(flags):
        if f:
            if start is None:
                start = i
            gap = 0
        elif start is not None:
            gap += 1
            if gap >= min_gap:
                out.append((start, i - gap + 1)); start, gap = None, 0
    if start is not None:
        out.append((start, len(flags) - gap))
    return [b for b in out if b[1] - b[0] >= min_len]


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    black = '--black' in sys.argv
    sheet, out_dir, names = Path(args[0]), Path(args[1]), args[2:]
    a = np.asarray(Image.open(sheet).convert('RGB')).astype(np.float32)
    H, W = a.shape[:2]
    if black:
        alpha = np.clip((a.max(axis=2) - 8) / 247, 0, 1)
        rgb = np.where(alpha[..., None] > 0, np.clip(a / np.maximum(alpha[..., None] * 255, 1) * 255, 0, 255), 255)
        content = alpha > .06
    else:
        d = np.abs(a - MAG).max(axis=2)  # 0 = dung magenta
        alpha = np.clip((d - 40) / 90, 0, 1)
        # bo vien hong: mau that = (quan sat - (1-a)*magenta) / a
        am = np.maximum(alpha[..., None], 1e-3)
        rgb = np.clip((a - (1 - alpha[..., None]) * MAG) / am, 0, 255)
        content = alpha > .5
    mg = max(6, W // 120)
    grid = next((x.split('=')[1] for x in sys.argv if x.startswith('--grid=')), None)
    rows = [] if grid else bands(content.sum(axis=1) > 2, mg, H // 30)
    cells = []
    for r0, r1 in rows:
        cols = bands(content[r0:r1].sum(axis=0) > 2, mg, W // 30)
        for c0, c1 in cols:
            sub = content[r0:r1, c0:c1]
            ys = np.nonzero(sub.any(axis=1))[0]
            cells.append((c0, r0 + ys[0], c1, r0 + ys[-1] + 1))
    if grid:  # cac icon dinh nhau -> chia luoi deu roi cat sat tung o
        gc, gr = map(int, grid.split('x'))
        for j in range(gr):
            for i in range(gc):
                X0, Y0, X1, Y1 = W * i // gc, H * j // gr, W * (i + 1) // gc, H * (j + 1) // gr
                sub = content[Y0:Y1, X0:X1]
                ys, xs = np.nonzero(sub.any(axis=1))[0], np.nonzero(sub.any(axis=0))[0]
                if len(ys):
                    cells.append((X0 + xs[0], Y0 + ys[0], X0 + xs[-1] + 1, Y0 + ys[-1] + 1))
    out_dir.mkdir(parents=True, exist_ok=True)
    rgba = np.dstack([rgb, alpha * 255]).astype(np.uint8)
    print('SHEET', sheet.name, 'cells', len(cells), 'names', len(names))
    for i, (x0, y0, x1, y1) in enumerate(cells):
        pad = 6
        x0, y0, x1, y1 = max(0, x0 - pad), max(0, y0 - pad), min(W, x1 + pad), min(H, y1 + pad)
        name = names[i] if i < len(names) else f'extra_{i}'
        im = Image.fromarray(rgba[y0:y1, x0:x1], 'RGBA')
        im.save(out_dir / f'{name}.png')
        print(' ', name, im.size)


main()
