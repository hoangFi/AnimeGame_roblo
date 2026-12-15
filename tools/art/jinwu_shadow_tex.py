"""Jinwu Shadow (159) v2 (2026-12-08): the owner sent a reference image of Jinwoo (realistic 3D model): long open dark coat with hood,
white T-shirt, black pants, gray sneakers, bare hands. Body texture taken from Jinwu (155), which already has a dark hoodie + white T-shirt:
blue jeans -> black pants, bandaged hands -> bare skin, white T-shirt brightened. The long 3D coat is built separately (jinwu_shadow_gear.py).
python tools/art/jinwu_shadow_tex.py"""
import shutil
from pathlib import Path
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / 'assets/exports/Anime_R6/Jinwu/textures/Body_Texture.png'
DST = ROOT / 'assets/exports/Anime_R6/JinwuShadow/textures/Body_Texture.png'
bak = DST.with_name('Body_Texture_v1_suit.png')
if not bak.exists():
    shutil.copy(DST, bak)
a = np.asarray(Image.open(SRC).convert('RGB'), dtype=np.float32) / 255
H, W = a.shape[:2]
r, g, b = a[..., 0], a[..., 1], a[..., 2]
L = a.max(-1)
yy, xx = np.mgrid[0:H, 0:W] / np.array([H, W])[:, None, None]
out = a.copy()
blue = (b > r + .08) & (b >= g)                                    # jeans -> black pants, keeping the folds
out[blue] = (np.array([.05, .05, .06]) + (L[blue, None] - .35) * np.array([.22, .22, .25])).clip(.02, 1)
cream = (r > .62) & (r - b < .2) & (L > .62)
tee = cream & (yy < .37) & (xx < .5) & (np.abs(xx - .25) < .07)   # T-shirt front -> whiter
out[tee] = np.clip(a[tee] * np.array([1.06, 1.08, 1.12]), 0, 1)
skin = np.array([.96, .8, .68])
for x0, x1 in ((8, 249), (268, 503)):                              # bandaged hands -> clean bare skin (flat fill, slight vertical shading)
    ys = slice(int(.842 * H), int(.992 * H)); xs = slice(x0, x1)
    t = np.linspace(0, 1, ys.stop - ys.start)[:, None, None]
    out[ys, xs] = skin * (.97 - .12 * t)
    out[ys.start:ys.start + 3, xs] = skin * .7                      # cuff edge
Image.fromarray((out.clip(0, 1) * 255 + .5).astype(np.uint8)).save(DST)
print('JINWU_SHADOW_TEX', DST)
