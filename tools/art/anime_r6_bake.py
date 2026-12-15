"""Chuan bi texture cho 1 nhan vat anime R6 (giong bake_goko_torso.py nhung dung chung):
 - doc <Key>/textures/Body_Texture.png + Face_Texture.png (GPT ve), dua ve 1024x1024
 - nuong 4 mat torso (tren/duoi/trai/phai) tu mep anh truoc/sau de vai va suon lien mau
 - chep vao <Key>/work/ voi ten file ma build_goko_r6 / v3 dang doc.
python tools/art/anime_r6_bake.py <Key>"""
import sys, shutil
import numpy as np
from PIL import Image
sys.path.insert(0, str(__import__('pathlib').Path(__file__).resolve().parent))
from anime_r6_chars import CHARS, out_dir

key = sys.argv[1]
OUT = out_dir(key)
TEX, WORK = OUT / 'textures', OUT / 'work'
WORK.mkdir(parents=True, exist_ok=True)
body = Image.open(TEX / 'Body_Texture.png').convert('RGB').resize((1024, 1024), Image.LANCZOS)
face = Image.open(TEX / 'Face_Texture.png').convert('RGB').resize((1024, 1024), Image.LANCZOS)
body.save(WORK / 'Goko_Body_Texture.png')
face.save(WORK / 'Goko_Face_Texture.png')
src = np.asarray(body, dtype=np.float64) / 255
h, w = src.shape[:2]


def sample(u, v):
    x = np.clip(u * w - .5, 0, w - 1); y = np.clip((1 - v) * h - .5, 0, h - 1)
    x0 = np.floor(x).astype(int); y0 = np.floor(y).astype(int); x1 = np.minimum(x0 + 1, w - 1); y1 = np.minimum(y0 + 1, h - 1)
    tx = (x - x0)[..., None]; ty = (y - y0)[..., None]
    return (src[y0, x0] * (1 - tx) + src[y0, x1] * tx) * (1 - ty) + (src[y1, x0] * (1 - tx) + src[y1, x1] * tx) * ty


def linear(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def srgb(c): return np.where(c <= .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)
# lay mau lui vao trong 1.5% de tranh vien/ net ve sat mep panel
def front(x, z): return sample(.004 + .492 * (.015 + .97 * x), .504 + .492 * (.015 + .97 * z))
def back(x, z): return sample(.504 + .492 * (1 - (.015 + .97 * x)), .504 + .492 * (.015 + .97 * z))


def bake(name, width, height, kind):
    u, v = np.meshgrid(np.linspace(0, 1, width), np.linspace(1, 0, height))
    if kind in ('top', 'bottom'):
        z = np.ones_like(v) if kind == 'top' else np.zeros_like(v)
        a = front(u, z); b = back(u, z); t = v
    else:
        x = np.zeros_like(v) if kind == 'left' else np.ones_like(v)
        a = front(x, v); b = back(x, v); t = u
    color = srgb(linear(a) * (1 - t[..., None]) + linear(b) * t[..., None])
    Image.fromarray(np.clip(np.round(color * 255), 0, 255).astype(np.uint8)).save(WORK / name)


bake('Goko_TorsoTop_Baked.png', 1024, 512, 'top')
bake('Goko_TorsoBottom_Baked.png', 1024, 512, 'bottom')
bake('Goko_TorsoLeft_Baked.png', 512, 1024, 'left')
bake('Goko_TorsoRight_Baked.png', 512, 1024, 'right')


# mau phang cho mat tren/duoi tay chan: trung vi 1 dai mong sat dau/cuoi moi panel
def band(x0, x1, y0, y1):
    px = src[int((1 - y1) * h):int((1 - y0) * h), int(x0 * w):int(x1 * w)].reshape(-1, 3)
    return [round(float(c), 4) for c in np.median(px, axis=0)]


flat = {
    'arm_top': band(.01, .24, .475, .49), 'hand': band(.01, .24, .012, .03),
    'leg_top': band(.51, .74, .475, .49), 'sole': band(.51, .74, .012, .03),
}
flat.update(CHARS[key].get('flat', {}))  # ghi de mau phang (vd vai Pikolo = da xanh thay vi mieng hong)
import json
(WORK / 'flat_colors.json').write_text(json.dumps(flat, indent=1))
print('ANIME_BAKE_OK', key, flat)
