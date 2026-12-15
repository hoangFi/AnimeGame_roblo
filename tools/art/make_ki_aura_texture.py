"""Texture hao quang Ki (kieu DBZ): chum lua trang nhieu mui nhon chia len, doi xung ngang, nen trong suot.
Cach lam theo tutorial "styled Dbz aura effect vfx" (texture ve tay + ParticleEmitter VelocityParallel).
Mui nhon huong LEN (dinh anh). Mau that do ParticleEmitter.Color quyet dinh (anh trang).
Xuat: assets/vfx/ki_aura_spikes.png + chep vao content/hustle/vfx/ cua moi ban Roblox Studio (rbxasset://hustle/vfx/...).
Chay: python tools/art/make_ki_aura_texture.py"""
import os
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageChops

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/vfx'
N = 512
SS = 2  # ve lon gap doi roi thu nho cho mep muot

# (x goc lech tam, rong goc, x dinh lech tam, y dinh, do cong) - chi nua phai, tu dong lat sang trai
SPIKES = [
    (0, 92, 0, 14, 0),
    (40, 70, 62, 118, 22),
    (80, 66, 118, 44, 30),
    (112, 52, 176, 170, 40),
    (132, 44, 214, 96, 46),
    (146, 34, 236, 262, 34),
]
BASE_Y = 380
# Luoi lua don (thon dai): 1 luoi giua cao + 2 cap luoi phu thap -> moi hat la 1 "canh" rieng cua bup sen
STREAK = [
    (0, 120, 0, 6, 0),
    (44, 70, 70, 150, 18),
    (78, 50, 112, 250, 22),
]
STREAK_BASE_Y = 400


def bez(p0, p1, p2, t):
    return tuple((1 - t) ** 2 * a + 2 * (1 - t) * t * b + t * t * c for a, b, c in zip(p0, p1, p2))


def spike_poly(bx, w, tx, ty, bend, sign, base_y=BASE_Y):
    c = N / 2
    base_l, base_r = (c + sign * bx - w / 2, base_y), (c + sign * bx + w / 2, base_y)
    tip = (c + sign * tx, ty)
    mid_y = (base_y + ty) / 2
    ctrl_l = (c + sign * (bx + tx) / 2 - w * 0.18 + sign * bend, mid_y)
    ctrl_r = (c + sign * (bx + tx) / 2 + w * 0.18 + sign * bend, mid_y)
    left = [bez(base_l, ctrl_l, tip, i / 24) for i in range(25)]
    right = [bez(tip, ctrl_r, base_r, i / 24) for i in range(25)]
    return [(x * SS, y * SS) for x, y in left + right]


def shape_mask(spikes, base_y, half_w):
    m = Image.new('L', (N * SS, N * SS), 0)
    d = ImageDraw.Draw(m)
    for bx, w, tx, ty, bend in spikes:
        for sign in ((1,) if bx == 0 and tx == 0 else (1, -1)):
            d.polygon(spike_poly(bx, w, tx, ty, bend, sign, base_y), fill=255)
    # than lua: elip day om cac goc mui nhon
    d.ellipse([(N / 2 - half_w) * SS, (base_y - 70) * SS, (N / 2 + half_w) * SS, (base_y + 80) * SS], fill=255)
    return m.resize((N, N), Image.LANCZOS)


def teardrop(cx, cy, r, tip_y, lean=0.0, angle=0.0, steps=48):
    """Giot lua: bau tron ban kinh r tam (cx, cy), vuot nhon toi tip_y; lean = do lech ngang cua dinh (cong dan),
    angle = xoay quanh tam bau (radian, duong = nghieng phai)."""
    import math
    pts = []
    for i in range(steps + 1):  # nua tren: tu mep trai qua dinh sang mep phai
        t = i / steps
        side = -1 if t < 0.5 else 1
        u = 1 - abs(t - 0.5) * 2  # 0 o mep, 1 o dinh
        y = cy - (cy - tip_y) * u
        w = r * (1 - u) ** 1.5
        pts.append((cx + side * w + lean * u * u, y))
    for i in range(1, steps):  # nua duoi: bau tron
        q = math.pi * i / steps
        pts.append((cx + r * math.cos(q), cy + r * math.sin(q)))
    if angle:
        ca, sa = math.cos(angle), math.sin(angle)
        pts = [(cx + (x - cx) * ca - (y - cy) * sa, cy + (x - cx) * sa + (y - cy) * ca) for x, y in pts]
    return [(x * SS, y * SS) for x, y in pts]


def flame_mask():
    """Ngon lua: bau tron o day, vuot nhon cong len dinh + 2 luoi phu nho nghieng ra hai ben."""
    m = Image.new('L', (N * SS, N * SS), 0)
    d = ImageDraw.Draw(m)
    d.polygon(teardrop(262, 370, 118, 16, lean=30), fill=255)
    d.polygon(teardrop(200, 372, 52, 175, lean=-14, angle=-0.3), fill=255)
    return m.resize((N, N), Image.LANCZOS)


def billow_mask():
    """Cuon lua tron (phan duoi hao quang): khoi tron phong + 3 dinh bau tron ngan (khong gai)."""
    m = Image.new('L', (N * SS, N * SS), 0)
    d = ImageDraw.Draw(m)
    for x, y, r in ((256, 340, 118), (165, 320, 80), (350, 322, 76), (210, 270, 78), (305, 272, 74)):
        d.ellipse([(x - r) * SS, (y - r) * SS, (x + r) * SS, (y + r) * SS], fill=255)
    d.polygon(teardrop(256, 260, 92, 80, lean=12), fill=255)
    d.polygon(teardrop(185, 285, 66, 170, lean=-10, angle=-0.25), fill=255)
    d.polygon(teardrop(330, 288, 62, 180, lean=10, angle=0.25), fill=255)
    return m.resize((N, N), Image.LANCZOS)


def aura_body_mask():
    """Ca khoi hao quang (lop chinh, theo tutorial Threasto: 1 anh hao quang bao tron nguoi, phat day + song ngan).
    Duong bao: day tron, phinh rong o 1/3 duoi (hong), thu nhon len dinh. Mep = nhieu luoi lua liem len/ra ngoai,
    giua gan nhu trong suot de van thay nhan vat."""
    import math, random
    rnd = random.Random(7)
    bottom, top, wmax = 486, 16, 200

    def half(s):
        s = min(max(s, 0.0), 1.0)
        return wmax * (math.sin(math.pi * s ** 0.62) ** 0.75) * (1 - s) ** 0.25

    def y_of(s):
        return bottom - (bottom - top) * s

    env = Image.new('L', (N * SS, N * SS), 0)
    de = ImageDraw.Draw(env)
    left = [(N / 2 - half(i / 160), y_of(i / 160)) for i in range(161)]
    right = [(N / 2 + half(i / 160), y_of(i / 160)) for i in range(161)]
    de.polygon([(x * SS, y * SS) for x, y in left + right[::-1]], fill=255)
    tongues = Image.new('L', (N * SS, N * SS), 0)
    dt = ImageDraw.Draw(tongues)
    # 2 hang luoi lua doc duong bao (hang ngoai to, hang trong nho hon) -> mep chi gom luoi lua chong nhau
    for row, (inset, lmin, lmax, rmin, rmax, step) in enumerate(((0.0, 95, 190, 24, 40, 0.05), (0.22, 60, 130, 16, 28, 0.06))):
        for side in (-1, 1):
            s = 0.02 + row * 0.03
            while s < 0.97:
                hw = half(s) * (1 - inset)
                x0, y0 = N / 2 + side * hw, y_of(s)
                x1, y1 = N / 2 + side * half(s + 0.02) * (1 - inset), y_of(s + 0.02)
                tx, ty = x1 - x0, y1 - y0
                ln = math.hypot(tx, ty) or 1
                tx, ty = tx / ln, ty / ln
                # o day bat ngang ra ngoai nhieu (cuon tron), len cao dung dan va chum vao dinh
                out = 0.9 * (1 - s) ** 2 + 0.05
                vx, vy = tx + side * out, ty - 0.35
                vl = math.hypot(vx, vy)
                vx, vy = vx / vl, vy / vl
                length = rnd.uniform(lmin, lmax) * (0.55 + 0.6 * math.sin(math.pi * min(1, 0.15 + s * 1.1)))
                r = rnd.uniform(rmin, rmax) * (1.2 - 0.55 * s)
                ang = math.atan2(vx, -vy)
                dt.polygon(teardrop(x0 - side * r * 0.4, y0, r, y0 - length, lean=side * rnd.uniform(6, 22), angle=ang), fill=255)
                s += step * rnd.uniform(0.75, 1.25)
    # vai luoi mong ben trong (vet lua di len), rat mo
    inner_t = Image.new('L', (N * SS, N * SS), 0)
    di = ImageDraw.Draw(inner_t)
    for _ in range(12):
        s = rnd.uniform(0.12, 0.75)
        x = N / 2 + rnd.uniform(-0.7, 0.7) * half(s)
        y = y_of(s)
        di.polygon(teardrop(x, y, rnd.uniform(7, 12), y - rnd.uniform(70, 150), lean=rnd.uniform(-8, 8)), fill=255)
    tongues = tongues.resize((N, N), Image.LANCZOS)
    # long: mo dan mem tu mep vao giua (khong mep cung)
    interior = env.resize((N, N), Image.LANCZOS).filter(ImageFilter.GaussianBlur(28)).point(lambda v: int(v * 0.06))
    inner_t = inner_t.resize((N, N), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2)).point(lambda v: int(v * 0.3))
    return ImageChops.lighter(tongues, ImageChops.lighter(interior, inner_t))


def ground_mask():
    """Vong lua duoi chan (nam phang tren dat): cac tia nhon toa ra tu vong trong, giua trong suot."""
    import math, random
    rnd = random.Random(3)
    m = Image.new('L', (N * SS, N * SS), 0)
    d = ImageDraw.Draw(m)
    c = N / 2
    for i in range(46):
        a = i / 46 * math.tau + rnd.uniform(-0.05, 0.05)
        r0, r1, w = rnd.uniform(70, 95), rnd.uniform(170, 248), rnd.uniform(0.05, 0.11)
        pts = [(c + math.cos(a - w) * r0, c + math.sin(a - w) * r0), (c + math.cos(a) * r1, c + math.sin(a) * r1),
               (c + math.cos(a + w) * r0, c + math.sin(a + w) * r0)]
        d.polygon([(x * SS, y * SS) for x, y in pts], fill=255)
    d.ellipse([(c - 100) * SS, (c - 100) * SS, (c + 100) * SS, (c + 100) * SS], outline=255, width=14 * SS)
    return m.resize((N, N), Image.LANCZOS)


def swirl_mask():
    """Vet xoay (cung luoi liem thon 2 dau) - xoay nhanh quanh nguoi."""
    import math
    m = Image.new('L', (N * SS, N * SS), 0)
    d = ImageDraw.Draw(m)
    c = N / 2
    for r, a0, a1, wmax in ((190, 200, 360, 34), (140, 30, 170, 24)):
        steps = 60
        outer, inner = [], []
        for i in range(steps + 1):
            t = i / steps
            a = math.radians(a0 + (a1 - a0) * t)
            w = wmax * math.sin(math.pi * t) ** 0.8
            outer.append((c + math.cos(a) * (r + w / 2), c + math.sin(a) * (r + w / 2)))
            inner.append((c + math.cos(a) * (r - w / 2), c + math.sin(a) * (r - w / 2)))
        d.polygon([(x * SS, y * SS) for x, y in outer + inner[::-1]], fill=255)
    return m.resize((N, N), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, spikes, base_y, half_w in [('ki_aura_spikes', SPIKES, BASE_Y, 150), ('ki_streak', STREAK, STREAK_BASE_Y, 100)]:
        build(name, shape_mask(spikes, base_y, half_w))
    build('ki_aura_body', aura_body_mask(), fade_from=600, glow_k=0.2, pad_x=0.07)
    build('ki_ground', ground_mask(), fade_from=600)
    build('ki_swirl', swirl_mask(), fade_from=600)


def build(name, core, fade_from=300, glow_k=0.55, pad_x=0.0):
    # lop loi: mep hoi mem; lop vien: no ra + nhoe, mo hon (quang sang)
    core_soft = core.filter(ImageFilter.GaussianBlur(2.5))
    glow = core.filter(ImageFilter.MaxFilter(15)).filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v * glow_k))
    alpha = ImageChops.lighter(core_soft, glow)
    # mo dan phan day (than lua) de hat chong len nhau khong thanh khoi tron
    fade = Image.new('L', (N, N), 255)
    fd = ImageDraw.Draw(fade)
    for y in range(N):
        t = min(1.0, max(0.0, (y - fade_from) / max(40, 470 - fade_from)))
        fd.line([(0, y), (N, y)], fill=int(255 * (1 - t * t * (3 - 2 * t)) ** 1.2))
    alpha = ImageChops.multiply(alpha, fade)
    if pad_x:
        # chua le 2 ben: hat xoay +-15 do khong lo mep vuong cua anh
        w = int(N * (1 - 2 * pad_x))
        side = Image.new('L', (N, N), 255)
        sd = ImageDraw.Draw(side)
        edge = int(N * 0.16)
        for x in range(edge):  # mo dan ve 2 mep (lua cham mep anh se bi cat thang)
            t = x / edge
            v = int(255 * t * t * (3 - 2 * t))
            sd.line([(x, 0), (x, N)], fill=v)
            sd.line([(N - 1 - x, 0), (N - 1 - x, N)], fill=v)
        alpha = ImageChops.multiply(alpha, side)
        narrow = alpha.resize((w, N), Image.LANCZOS)
        alpha = Image.new('L', (N, N), 0)
        alpha.paste(narrow, ((N - w) // 2, 0))
    img = Image.new('RGBA', (N, N), (255, 255, 255, 0))
    img.putalpha(alpha)
    path = OUT / (name + '.png')
    img.save(path)
    # anh xem truoc tren nen toi
    prev = Image.new('RGBA', (N, N), (28, 40, 70, 255))
    prev.alpha_composite(img)
    prev.save(OUT / (name + '_preview.png'))
    versions = Path(os.environ['LOCALAPPDATA']) / 'Roblox' / 'Versions'
    for v in versions.glob('version-*'):
        if (v / 'RobloxStudioBeta.exe').exists():
            dst = v / 'content' / 'hustle' / 'vfx'
            dst.mkdir(parents=True, exist_ok=True)
            (dst / path.name).write_bytes(path.read_bytes())
            print('COPIED', dst)
    print('KI_AURA_TEXTURE_OK', path)


if __name__ == '__main__':
    main()
