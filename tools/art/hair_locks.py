"""
Toc "lon xep lop" (layered tapered hair locks) cho Baller - thay kieu "mu chup + gai" cu.
Theo tu van GPT (docs/reference/npc_hair_ui/gpt_hair_ui_spec.md):
  - hair cap mong om sat dau (sieu-elip theo dau R15 bo goc 1.2 stud), duong chan toc khong deu
  - moi lon = mesh quet doc duong cong Bezier bac 3: tiet dien elip det, thuon r(t)=(1-t)^0.85*(0.85+0.55 sin(pi t)),
    xoan nhe; chan lon chim vao cap, doan dau di gan tiep tuyen da dau roi moi nhac len (moc ra, khong "dan len")
  - lon xep theo truong huong (flow) cua kieu toc, chong len nhau 20-35% be rong
  - phap tuyen min (tinh theo tiet dien elip), UV: U quanh tiet dien, V tu chan -> ngon
  - texture: 1 o gradient (chan toi -> than -> dai highlight -> ngon) trong dai palette cua head texture
Toa do Roblox, he HumanoidRootPart: Y len, -Z mat truoc, +X ben PHAI nhan vat, don vi stud.
Khong phu thuoc bpy (chay bang python thuong, xuat qua build_cast).
"""

import math
import random

HEAD_C = (0.0, 1.6, 0.0)
HEAD_R = 0.6  # nua canh dau bo goc 1.2
HEAD_E = 0.42  # so mu sieu-elip (~ dau bo goc rc 0.17)


# ---------------------------------------------------------------------------
# Vector
# ---------------------------------------------------------------------------
def add(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1], a[2] - b[2])


def mul(a, s):
    return (a[0] * s, a[1] * s, a[2] * s)


def dot(a, b):
    return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]


def cross(a, b):
    return (a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0])


def norm(a):
    l = math.sqrt(dot(a, a)) or 1.0
    return (a[0] / l, a[1] / l, a[2] / l)


def lerp(a, b, t):
    return a + (b - a) * t


def S(w, e):
    return math.copysign(abs(w) ** e, w)


# ---------------------------------------------------------------------------
# Be mat dau (sieu-elip): theta 0 = truoc (-Z), +pi/2 = ben phai (+X); phi 0 = dinh dau, pi = cam
# ---------------------------------------------------------------------------
HEAD_RC = 0.17  # ban kinh bo goc cua dau (build_cast.head_mesh rc)


HEAD_RC_TOP = HEAD_RC  # bo goc phan dinh / phan ham (doi bang set_head)
HEAD_RC_BOT = HEAD_RC


def _sdf(p, r=HEAD_R, rc=None):
    """Dau = TRU bo goc (mat cat ngang TRON, nhu build_cast.head_mesh), KHONG phai hop.
       (Ban cu tinh nhu hop -> o 4 goc cheo toc cach tam 0.78 trong khi dau chi 0.6: 'vuong vuong nho ra'.)"""
    if rc is None:
        rc = HEAD_RC_TOP if p[1] > 0 else HEAD_RC_BOT
    q0 = math.sqrt(p[0] * p[0] + p[2] * p[2]) - (r - rc)
    q1 = abs(p[1]) - (r - rc)
    return math.hypot(max(q0, 0.0), max(q1, 0.0)) + min(max(q0, q1), 0.0) - rc


def surface(theta, phi, off=0.0, c=HEAD_C):
    """-> (diem, phap tuyen) tren be mat dau bo goc (dung khoi Head cua cast), phong ra them off stud.
       theta 0 = truoc (-Z), +pi/2 = ben phai (+X); phi 0 = dinh dau, pi = cam."""
    d = (math.sin(phi) * math.sin(theta), math.cos(phi), -math.sin(phi) * math.cos(theta))
    lo, hi = 0.0, 1.5
    for _ in range(40):
        mid = (lo + hi) / 2
        if _sdf(mul(d, mid)) > 0:
            hi = mid
        else:
            lo = mid
    p = mul(d, (lo + hi) / 2)
    h = 1e-4
    n = norm(tuple(_sdf(add(p, tuple(h if j == i else 0 for j in range(3)))) - _sdf(sub(p, tuple(h if j == i else 0 for j in range(3))))
                   for i in range(3)))
    return add(add(c, p), mul(n, off)), n


# ---------------------------------------------------------------------------
# Mesh tich luy (tuong thich build_cast.Mesh: p, n, uv, f)
# ---------------------------------------------------------------------------
class HairMesh:
    def __init__(self):
        self.p, self.n, self.uv, self.f = [], [], [], []

    def vert(self, p, n, uv):
        self.p.append(p)
        self.n.append(n)
        self.uv.append(uv)
        return len(self.p) - 1

    def tri(self, a, b, c):
        # dam bao CCW nhin tu ngoai (theo phap tuyen dinh trung binh)
        pa, pb, pc = self.p[a], self.p[b], self.p[c]
        fn = cross(sub(pb, pa), sub(pc, pa))
        nv = add(add(self.n[a], self.n[b]), self.n[c])
        if dot(fn, nv) < 0:
            b, c = c, b
        self.f.append((a, b, c))


# ---------------------------------------------------------------------------
# Hair cap
# ---------------------------------------------------------------------------
def hairline(theta, front=1.18, side=1.5, back=1.78, part_dip=None):
    """goc phi cua duong chan toc theo theta (truoc cao, thai duong thap, sau gay thap nhat)."""
    c = math.cos(theta)
    s = abs(math.sin(theta))
    base = front * max(c, 0) ** 1.2 + back * max(-c, 0) ** 1.2
    w = max(c, 0) ** 1.2 + max(-c, 0) ** 1.2
    v = (base + side * s ** 3) / (w + s ** 3)
    return v


def hair_cap(m, uvf, thick=0.04, seg=24, rings=7, **hl):
    grid = []
    for j in range(rings + 1):
        row = []
        for i in range(seg + 1):
            th = i / seg * 2 * math.pi
            ph_max = hairline(th, **hl)
            ph = ph_max * (j / rings) ** 0.9
            # mep duoi cap mong lai (0.6x) de chan toc khong thanh bac
            t = thick * (1 - 0.4 * (j / rings) ** 3)
            p, n = surface(th, max(ph, 1e-3), t)
            row.append(m.vert(p, n, uvf(0.0, 0.08 + 0.04 * j / rings)))  # chan toc: toi (nhu AO)
        grid.append(row)
    for j in range(rings):
        for i in range(seg):
            a, b, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            m.tri(a, b, c)
            m.tri(a, c, d)


# ---------------------------------------------------------------------------
# Mot lon toc
# ---------------------------------------------------------------------------
def bezier(p0, p1, p2, p3, t):
    s = 1 - t
    return add(add(mul(p0, s ** 3), mul(p1, 3 * s * s * t)), add(mul(p2, 3 * s * t * t), mul(p3, t ** 3)))


def taper(t):
    return (1 - t) ** 0.85 * (0.85 + 0.55 * math.sin(math.pi * t))


def lock(m, uvf, root, tip, width=0.17, thick=0.5, lift=0.12, sink=0.03, hug=0.045, rise=0.0, curl=0.0,
         twist=0.3, rings=6, sides=6, bulge=0.0):
    """root/tip = (theta, phi) tren dau. Duong cong:
         P0 chim duoi cap, P1 om sat be mat (hug) theo huong chay, P2 nhac dan, P3 ngon (lift tren be mat).
       rise: day ngon them theo truc Y (toc dung); curl: day ngon theo phap tuyen tai ngon (vuot cong ra ngoai).
       thick: ty le day/rong cua tiet dien. bulge: phong lung lon (lon chinh co khoi)."""
    (t0, f0), (t3, f3) = root, tip
    p0, n0 = surface(t0, f0, -sink)
    p1, _ = surface(lerp(t0, t3, 0.35), lerp(f0, f3, 0.35), hug + bulge)
    p2, n2 = surface(lerp(t0, t3, 0.72), lerp(f0, f3, 0.72), hug + lift * 0.55 + bulge * 0.6)
    p3, n3 = surface(t3, f3, lift)
    p3 = add(add(p3, (0, rise, 0)), mul(n3, curl))
    p2 = add(p2, (0, rise * 0.45, 0))
    pts, frames = [], []
    for i in range(rings + 1):
        t = i / rings
        c = bezier(p0, p1, p2, p3, t)
        d = norm(sub(bezier(p0, p1, p2, p3, min(t + 1e-3, 1)), bezier(p0, p1, p2, p3, max(t - 1e-3, 0))))
        # "len" cua tiet dien = phap tuyen dau tai diem gan nhat (noi suy chan -> ngon)
        up = norm(add(mul(n0, 1 - t), mul(n2 if t < 0.8 else n3, t)))
        up = norm(sub(up, mul(d, dot(up, d))))
        side = norm(cross(d, up))
        pts.append(c)
        frames.append((d, up, side))
    base = len(m.p)
    for i in range(rings + 1):
        t = i / rings
        c = pts[i]
        d, up, side = frames[i]
        w = width * taper(t)
        h = w * thick
        tw = twist * t
        if i == rings:  # ngon: 1 diem
            for k in range(sides + 1):
                m.vert(c, d, uvf(k / sides, 1.0))
            continue
        for k in range(sides + 1):
            u = k / sides
            ang = math.pi / 2 + 2 * math.pi * u + tw  # u=0: mat ngoai (huong up)
            ca, sa = math.cos(ang), math.sin(ang)
            # tiet dien giot nuoc: mat ngoai day hon mat trong (song giua)
            hh = h * (1.15 if sa > 0 else 0.75)
            off = add(mul(side, ca * w), mul(up, sa * hh))
            nrm = norm(add(mul(side, ca / max(w, 1e-4)), mul(up, sa / max(hh, 1e-4))))
            m.vert(add(c, off), nrm, uvf(u, t))
    for i in range(rings):
        for k in range(sides):
            a = base + i * (sides + 1) + k
            b = a + 1
            cc = a + sides + 1
            dd = cc + 1
            m.tri(a, b, dd)
            m.tri(a, dd, cc)
    return m


# ---------------------------------------------------------------------------
# Texture o gradient (ve len 1 o cua palette head texture)
# ---------------------------------------------------------------------------
def paint_gradient(img, rect, base_hex, light_hex=None):
    """rect = (x, y, w, h) tren anh PIL. U (ngang) quanh tiet dien, V (doc) chan -> ngon."""
    x0, y0, w, h = rect
    b = tuple(int(base_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    lt = tuple(min(1, c * 1.35 + 0.1) for c in b) if not light_hex else tuple(
        int(light_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    px = img.load()
    for yy in range(h):
        v = yy / (h - 1)
        # doc lon: chan toi -> than -> dai highlight (0.5-0.68) -> ngon hoi sang
        if v < 0.16:
            L = lerp(0.58, 0.86, v / 0.16)
        elif v < 0.46:
            L = 0.86
        elif v < 0.58:
            L = lerp(0.86, 1.1, (v - 0.46) / 0.12)
        elif v < 0.7:
            L = lerp(1.1, 0.9, (v - 0.58) / 0.12)
        else:
            L = lerp(0.9, 0.97, (v - 0.7) / 0.3)
        band = max(0.0, 1 - abs(v - 0.58) / 0.12) * 0.45
        for xx in range(w):
            u = xx / (w - 1)
            C = 0.8 + 0.2 * (0.5 + 0.5 * math.cos(2 * math.pi * u))  # mat ngoai sang, mat trong hoi toi
            streak = 0.93 if abs(((u + 0.12) % 0.25) - 0.125) < 0.012 else 1.0  # 4 vet mo doc lon
            k = L * C * streak * 1.18
            col = [min(1.0, lerp(b[i] * k, lt[i] * min(k, 1.0), band * C)) for i in range(3)]
            px[x0 + xx, y0 + yy] = tuple(int(c * 255 + 0.5) for c in col) + ((255,) if img.mode == "RGBA" else ())


# ---------------------------------------------------------------------------
# Kieu toc
# ---------------------------------------------------------------------------
def rookie_v2(uvf, seed=3):
    """H03 Side Swept (GPT): vuot cheo sang PHAI nhan vat, ngoi ben trai.
       4 lon dinh + 5 lon mai truoc + 3 lon moi ben + 5 lon sau gay (+1 lon mai rui); cao ~0.3 stud tren dinh."""
    rnd = random.Random(seed)
    m = HairMesh()
    hair_cap(m, uvf, thick=0.04, front=1.12, side=1.52, back=1.78)

    def jit(v, a):
        return v + rnd.uniform(-a, a)
    # 5 lon sau gay (ve truoc de cac lon tren de len): to, ngan, chong nhau ~30%, ngon hat nhe ra ngoai
    for i in range(5):
        th0 = math.pi + (-0.9 + i * 0.45)
        lock(m, uvf, root=(jit(th0, 0.04), jit(0.5, 0.04)), tip=(jit(th0 + 0.1, 0.04), jit(1.72, 0.04)),
             width=jit(0.27, 0.02), thick=0.42, lift=jit(0.05, 0.01), hug=0.05, curl=jit(0.04, 0.01),
             twist=jit(0.15, 0.06), rings=5, sides=6, bulge=0.03)
    # 3 lon moi ben: om thai duong, chay ve sau-xuong
    for sgn in (-1, 1):
        for i in range(3):
            th0 = sgn * (1.0 + i * 0.36)
            lock(m, uvf, root=(jit(th0 - sgn * 0.2, 0.04), jit(0.7, 0.05)),
                 tip=(jit(th0 + sgn * 0.25, 0.05), jit(1.48 + 0.05 * i, 0.04)),
                 width=jit(0.2, 0.015), thick=0.42, lift=jit(0.045, 0.01), hug=0.045, curl=0.02,
                 twist=jit(0.15, 0.06), rings=4, sides=5)
    # 4 lon dinh: tu xoay toc (sau-trai dinh dau) toa ra phia truoc-phai, nhac cao tao khoi
    for th, ph in ((-0.95, 0.5), (-0.35, 0.38), (0.25, 0.4), (0.85, 0.5)):
        lock(m, uvf, root=(jit(th - 0.55, 0.05), jit(0.18, 0.04)), tip=(jit(th + 0.35, 0.06), jit(ph + 0.4, 0.05)),
             width=jit(0.27, 0.02), thick=0.55, lift=jit(0.14, 0.02), hug=0.06, bulge=0.08, rise=jit(0.04, 0.02),
             twist=jit(0.3, 0.08), rings=6, sides=6)
    # 5 lon mai truoc: tu ngoi (trai) vuot cheo sang phai, ngon ru xuong tran
    for i in range(5):
        th0 = -0.75 + i * 0.3
        lock(m, uvf, root=(jit(th0, 0.04), jit(0.55, 0.04)), tip=(jit(th0 + 0.62, 0.05), jit(1.2 + 0.03 * (i % 2), 0.03)),
             width=jit(0.22, 0.02), thick=0.5, lift=jit(0.07, 0.015), hug=0.05, curl=jit(0.035, 0.01),
             twist=jit(0.3, 0.1), rings=6, sides=6)
    # diem nhan: 1 lon mai rui lech phai (bat doi xung)
    lock(m, uvf, root=(0.25, 0.62), tip=(0.95, 1.28), width=0.17, thick=0.5, lift=0.06, hug=0.055, curl=0.06,
         twist=0.4, rings=5, sides=5)
    return m


# ===========================================================================
# HAIR V3 - "dai toc bam so" (surface-conforming hair ribbons), theo ky thuat toc UGC Roblox
# (video FrenkyRBLX + tu van GPT lan 2, docs/reference/npc_hair_ui/gpt_hair_ui_spec.md):
#   moi dai = mat cong mong (day 0.012-0.018) rong 0.24-0.36 stud, nam SAT vo dau o mot offset, nen
#   tu uon theo so ca 2 chieu; be rong mo nhanh -> giu -> thu lai; giua dai phong H(1-u^2);
#   ngon venh l(t) = L sin(pi t) + K t^6; 25-35% dai co ngon che doi.
#   Xep 3 lop (nen 0.05 / chinh 0.075 / diem nhan 0.095), chong ngang 40-55%, co duong ngoi + huong vuot chu dao.
#   Texture: van soi chay doc dai + dai highlight 35-50% chieu dai (o atlas rieng trong head texture).
# ===========================================================================
WIDTH_PROFILE = [0.15, 0.55, 0.85, 0.98, 1.0, 0.98, 0.93, 0.8, 0.6, 0.36, 0.0]


def _profile(t):
    x = t * (len(WIDTH_PROFILE) - 1)
    i = min(int(x), len(WIDTH_PROFILE) - 2)
    return lerp(WIDTH_PROFILE[i], WIDTH_PROFILE[i + 1], x - i)


def surface_dir(d, off=0.0, c=HEAD_C):
    """chieu huong d (tu tam dau) len be mat dau, phong ra off."""
    d = norm(d)
    lo, hi = 0.0, 1.5
    for _ in range(36):
        mid = (lo + hi) / 2
        if _sdf(mul(d, mid)) > 0:
            hi = mid
        else:
            lo = mid
    p = mul(d, (lo + hi) / 2)
    h = 1e-4
    n = norm(tuple(_sdf(add(p, tuple(h if j == i else 0 for j in range(3)))) - _sdf(sub(p, tuple(h if j == i else 0 for j in range(3))))
                   for i in range(3)))
    return add(add(c, p), mul(n, off)), n


def phi_for_y(theta, y):
    """phi sao cho diem be mat dau o goc theta co do cao y (Roblox)."""
    lo, hi = 0.0, math.pi
    for _ in range(40):
        mid = (lo + hi) / 2
        if surface(theta, mid)[0][1] > y:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def hairline_y(theta, front=1.9, side=1.66, back=1.49):
    c = math.cos(theta)
    if c >= 0:
        return lerp(side, front, c ** 1.5)
    return lerp(side, back, (-c) ** 1.2)


def hair_base(m, uvf, off=0.035, seg=32, rings=8, **hl):
    """toc nen: vo min om dau toi duong chan toc (truoc cao, mai hai ben, gay thap)."""
    grid = []
    for j in range(rings + 1):
        row = []
        for i in range(seg + 1):
            th = i / seg * 2 * math.pi
            ph = phi_for_y(th, hairline_y(th, **hl)) * (j / rings) ** 0.95
            o = off * (1 - 0.45 * (j / rings) ** 4)
            p, n = surface(th, max(ph, 1e-3), o)
            row.append(m.vert(p, n, uvf(0.5 + 0.4 * math.sin(th * 3), 0.06 + 0.05 * j / rings)))
        grid.append(row)
    for j in range(rings):
        for i in range(seg):
            a, b, c, d = grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]
            m.tri(a, b, c)
            m.tri(a, c, d)


def ribbon(m, uvf, start, end, width=0.3, off=0.075, rows=8, cols=3, H=0.022, L=0.012, K=0.04, twist=0.0,
           fork=0.0, thick=0.014, bend=0.0, backface=True):
    """1 dai toc. start/end = (theta, phi) DO; width stud; bend (do): uon duong chay sang ngang o giua dai.
       fork > 0: ngon che doi (giua dai ngan hon fork*chieu dai -> 2 mui o 2 mep)."""
    t0, p0 = math.radians(start[0]), math.radians(start[1])
    t1, p1 = math.radians(end[0]), math.radians(end[1])
    b = math.radians(bend)

    def center(t):
        th = lerp(t0, t1, t) + b * math.sin(math.pi * t)
        ph = max(lerp(p0, p1, t), 1e-3)
        return surface(th, ph, 0.0)
    front, back = [], []
    for i in range(rows + 1):
        t = i / rows
        rf, rb = [], []
        for k in range(cols + 1):
            u = -1 + 2 * k / cols
            tt = t
            w = width * _profile(t) / 2
            if fork > 0 and t > 0.55:
                g = (t - 0.55) / 0.45
                tt = t - fork * (1 - abs(u)) * g ** 1.5
                w = width / 2 * max(_profile(t), 0.42 * min(1.0, g / 0.45) if t < 0.999 else 0.3)
            c, n = center(tt)
            ca, _ = center(min(tt + 0.02, 1.0))
            cb, _ = center(max(tt - 0.02, 0.0))
            T = norm(sub(ca, cb))
            A = norm(cross(T, n))
            q = add(c, mul(A, u * w))
            sp, sn = surface_dir(sub(q, HEAD_C), 0.0)
            tilt = math.sin(twist * tt) * u * w
            o = off + L * math.sin(math.pi * tt) + K * tt ** 6 + H * (1 - u * u) + tilt
            pf = add(sp, mul(sn, o))
            slope = (K * 6 * tt ** 5 + L * math.pi * math.cos(math.pi * tt))
            nf = norm(sub(sn, mul(T, slope * 0.6)))
            uv = uvf(k / cols, tt)
            rf.append(m.vert(pf, nf, uv))
            if backface:
                rb.append(m.vert(add(pf, mul(sn, -thick)), mul(nf, -1), uv))
        front.append(rf)
        back.append(rb)
    for i in range(rows):
        for k in range(cols):
            for g in ((front, back) if backface else (front,)):
                a, b2, c3, d = g[i][k], g[i][k + 1], g[i + 1][k + 1], g[i + 1][k]
                m.tri(a, b2, c3)
                m.tri(a, c3, d)
    return m


def paint_strands(img, rect, base_hex, seed=5):
    """Atlas van soi: rect (x, y, w, h) voi CHIEU DAI dai toc chay theo truc X (w), be ngang dai theo Y (h).
       Xam (GPT): chan 62%, than 83%, highlight 94% (35-50% chieu dai), ngon 78%, mep 72%; nhan voi mau toc
       (chuan hoa: than = mau toc)."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    b = tuple(int(base_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    lines = []
    for _ in range(16):
        lines.append((rnd.uniform(0.03, 0.97), rnd.uniform(0.004, 0.014), rnd.uniform(0.5, 1.5), rnd.uniform(0, 6.28),
                      rnd.choice((-1, -1, -1, 1)) * rnd.uniform(0.12, 0.3), rnd.uniform(0.018, 0.05)))
    px = img.load()
    for xx in range(w):
        v = xx / (w - 1)  # chan -> ngon
        if v < 0.2:
            g = lerp(0.5, 0.83, v / 0.2)  # chan toc toi han
        elif v < 0.4:
            g = 0.83
        elif v < 0.55:
            g = 0.83 + 0.2 * math.sin(math.pi * (v - 0.4) / 0.15)  # dai sang ro
        else:
            g = lerp(0.83, 0.98, (v - 0.55) / 0.45)  # ngon sang dan
        for yy in range(h):
            u = yy / (h - 1)  # ngang dai
            e = abs(u - 0.5) * 2
            k = g * (1 - 0.13 * e ** 3)  # mep 72%
            for (yl0, amp, fr, ph, op, wd) in lines:
                yl = yl0 + amp * math.sin(v * math.pi * fr + ph)
                dd = abs(u - yl)
                if dd < wd:
                    k *= 1 + op * (1 - dd / wd)
            k /= 0.83  # than = mau toc
            col = tuple(min(255, int(b[i] * k * 255 + 0.5)) for i in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def rookie_v3(uvf, seed=11):
    """Street Rookie - toc ngan nam vuot lech (Side Swept, preset GPT V3): ngoi trai, vuot sang +X va ra truoc."""
    rnd = random.Random(seed)
    m = HairMesh()
    hair_base(m, uvf, off=0.035, seg=24, rings=6, front=1.9, side=1.66, back=1.52)

    def j(v, a):
        return v + rnd.uniform(-a, a)
    # L1 nen: 12 dai phu kin vo, rui tu dinh xuong chan toc theo huong vuot
    for i in range(12):
        th = -150 + i * 30
        end_th = th + (25 if -60 < th < 120 else 10)
        end_ph = math.degrees(phi_for_y(math.radians(end_th), hairline_y(math.radians(end_th)) + 0.04))
        ribbon(m, uvf, (j(th, 4), j(12, 3)), (j(end_th, 4), end_ph), width=j(0.34, 0.02), off=j(0.05, 0.004),
               rows=5, cols=2, H=0.015, L=0.01, K=0.015, bend=j(6, 4), backface=False)
    # L2 hai ben (5 + 5) va sau gay (8): rui xuong, chong nhau
    for sgn in (-1, 1):
        for i in range(5):
            th = sgn * (72 + i * 14)
            ribbon(m, uvf, (j(th - sgn * 6, 3), j(32, 6)), (j(th + sgn * 6, 3), j(90, 3)), width=j(0.27, 0.02),
                   off=j(0.072, 0.006), rows=6, cols=2, H=0.02, L=0.012, K=j(0.035, 0.01), fork=0.1 if i == 2 else 0,
                   bend=j(5, 3) * sgn)
    for i in range(8):
        th = 140 + i * 11.5
        ribbon(m, uvf, (j(th, 3), j(28, 6)), (j(th + 4, 3), j(97, 3)), width=j(0.31, 0.02), off=j(0.07, 0.006),
               rows=6, cols=2, H=0.022, L=0.012, K=j(0.035, 0.008), fork=0.12 if i % 3 == 1 else 0, bend=j(0, 5))
    # L2 mai truoc: 6 dai theo preset GPT (theta dau, theta cuoi, phi dau, phi cuoi, rong, che doi)
    bangs = [(-55, -32, 25, 76, 0.26, 0), (-42, -8, 20, 78, 0.30, 0.12), (-35, 18, 16, 73, 0.33, 0),
             (-26, 36, 14, 72, 0.34, 0), (-12, 52, 18, 80, 0.30, 0.12), (8, 68, 20, 88, 0.25, 0)]
    for ts, te, ps, pe, w, fk in bangs:
        ribbon(m, uvf, (ts, ps), (te, pe), width=w, off=j(0.075, 0.006), rows=8, cols=3, H=0.024, L=0.014,
               K=j(0.045, 0.01), twist=0.25, fork=fk, bend=j(-8, 3))
    # L2 dinh: 8 dai toa tu xoay toc (sau-trai) ve phia truoc-phai
    for i in range(8):
        th = -120 + i * 26
        ribbon(m, uvf, (j(th - 30, 5), j(10, 3)), (j(th + 25, 5), j(52, 4)), width=j(0.32, 0.02), off=j(0.085, 0.006),
               rows=6, cols=2, H=0.026, L=0.016, K=j(0.012, 0.004), twist=0.1, bend=j(8, 4), backface=False)
    # L3 diem nhan: 6 dai hep, cao nhat
    accents = [((-20, 15), (40, 70), 0.17), ((0, 18), (62, 82), 0.15), ((170, 30), (176, 88), 0.16),
               ((122, 30), (128, 86), 0.15)]
    for s0, e0, w in accents:
        ribbon(m, uvf, s0, e0, width=w, off=j(0.098, 0.004), rows=6, cols=2, H=0.02, L=0.016, K=j(0.035, 0.008),
               twist=0.2, fork=0.1)
    return m


# ===========================================================================
# HAIR V4 - "vo toc lien khoi + rang cua to" (kieu tom toc catalog Roblox co dien, tham khao Sketchfab
# "Old Roblox Items", docs/reference/npc_hair_ui): MOT be mat min om so, gom khoi (dinh phong, quiff truoc,
# vai nep gap lon), mep chan toc cat thanh vai chuc RANG TO nhon (mai truoc, mai hai ben, gay) - khong co
# dai/lon roi rac. Van soi ve tren texture (paint_strands), chay doc theo huong vuot (cat ngang luoi).
# ===========================================================================
def _smooth(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)


def _tri(f, skew=0.5):
    f = f - math.floor(f)
    return f / skew if f < skew else (1 - f) / (1 - skew)


def _wrap_pi(a):
    return (a + math.pi) % (2 * math.pi) - math.pi


def _sweep(th, part=-0.61, right=0.42, left=-0.18):
    """do lech theta (rad) theo huong vuot o goc theta_u: trai ngoi vuot nhe sang trai, phai ngoi vuot manh sang phai."""
    side = _smooth((th - part + 0.15) / 0.3)
    s = lerp(left, right, side)
    return s * (1 - _smooth((abs(th) - 2.2) / 0.8))


def shell_hair(m, uvf_tile, seg=96, rings=10, tooth_cols=8, front_y=2.0, side_y=1.7, back_y=1.5, seed=4,
               part=-0.61, sweep_right=0.42, sweep_left=-0.18, puff=0.06, base_off=0.035, tiles=3,
               depth_front=0.34, depth_side=0.18, depth_back=0.27, ridge=None):
    """uvf_tile(u, v): u 0..1 ngang (lap `tiles` lan quanh dau), v 0..1 chan->ngon. Moi o luoi co dinh rieng (UV khong noi)."""
    rnd = random.Random(seed)
    n_teeth = seg // tooth_cols
    tooth_amp = [0.72 + 0.56 * rnd.random() for _ in range(n_teeth + 1)]
    edge_cache = {}

    def phi_base(i):
        if i not in edge_cache:
            th = _wrap_pi(i / seg * 2 * math.pi)
            c = math.cos(th)
            y = lerp(side_y, front_y, max(c, 0) ** 1.5) if c >= 0 else lerp(side_y, back_y, (-c) ** 1.2)
            edge_cache[i] = phi_for_y(th, y)
        return edge_cache[i]

    P = [[None] * (seg + 1) for _ in range(rings + 1)]
    SN = [[None] * (seg + 1) for _ in range(rings + 1)]
    for i in range(seg + 1):
        th_u = _wrap_pi(i / seg * 2 * math.pi)
        c = math.cos(th_u)
        depth = depth_side + (depth_front - depth_side) * max(c, 0) ** 2 + (depth_back - depth_side) * max(-c, 0) ** 2
        tooth = _tri(i / tooth_cols) * tooth_amp[(i // tooth_cols) % n_teeth]
        phi_edge = phi_base(i % seg) + depth * tooth
        for j in range(rings + 1):
            t = j / rings
            phi = max(phi_edge * t ** 0.92, 1e-3)
            th = th_u + _sweep(th_u, part, sweep_right, sweep_left) * t ** 1.25
            quiff = 0.05 * math.exp(-((th_u - 0.1) / 0.5) ** 2) * math.exp(-((phi - 0.55) / 0.3) ** 2)
            fold = 0.02 * math.sin(th_u * 5 + 6 * t) * _smooth(t / 0.25)
            flick = 0.025 * t ** 3 * (0.2 + 0.8 * max(c, 0))
            ridge_h = 0.0
            if ridge:  # song toc dung (quiff) vuot tu xoay toc ra truoc-phai: nhon, cao nhat o dau truoc
                (ta, pa), (tb, pb), rw, rh = ridge
                # tinh trong mat phang nhin tu tren xuong (x = phi sin th, z = -phi cos th): lien tuc o xoay toc
                ax, ay = pa * math.sin(ta), -pa * math.cos(ta)
                bx, by = pb * math.sin(tb), -pb * math.cos(tb)
                qx, qy = phi * math.sin(th_u), -phi * math.cos(th_u)
                vx, vy = bx - ax, by - ay
                sr = max(0.0, min(1.0, ((qx - ax) * vx + (qy - ay) * vy) / (vx * vx + vy * vy)))
                dr = math.hypot(qx - (ax + sr * vx), qy - (ay + sr * vy))
                ridge_h = rh * max(0.0, 1 - dr / rw) ** 1.3 * (0.55 + 0.45 * sr)
            off = base_off + puff * math.exp(-(phi / 0.6) ** 2) + quiff + fold + flick + ridge_h
            p, n = surface(th, phi, off)
            P[j][i] = p
            SN[j][i] = n
    # phap tuyen theo hinh hoc luoi (hien nep gap) pha 30% phap tuyen dau
    N = [[None] * (seg + 1) for _ in range(rings + 1)]
    for j in range(rings + 1):
        for i in range(seg + 1):
            im, ip = max(i - 1, 0), min(i + 1, seg)
            jm, jp = max(j - 1, 0), min(j + 1, rings)
            g = cross(sub(P[j][ip], P[j][im]), sub(P[jp][i], P[jm][i]))
            g = norm(g)
            if dot(g, SN[j][i]) < 0:
                g = mul(g, -1)
            N[j][i] = norm(add(mul(g, 0.7), mul(SN[j][i], 0.3)))
    for j in range(rings):
        for i in range(seg):
            u0 = (i * tiles / seg) % 1.0
            u1 = u0 + tiles / seg
            ids = []
            for (jj, ii, uu) in ((j, i, u0), (j, i + 1, u1), (j + 1, i + 1, u1), (j + 1, i, u0)):
                ids.append(m.vert(P[jj][ii], N[jj][ii], uvf_tile(uu, jj / rings)))
            m.tri(ids[0], ids[1], ids[2])
            m.tri(ids[0], ids[2], ids[3])
    return m


def rookie_v4(uvf, seed=4):
    # Rookie: toc DUNG (quiff) - dinh phong, song nhon vuot ra truoc-phai, mai hai ben ngan
    m = HairMesh()
    shell_hair(m, uvf, seed=seed, puff=0.11, depth_front=0.3, ridge=((-0.55, 0.12), (0.5, 0.8), 0.55, 0.34))
    return m


# ===========================================================================
# HAIR V5 - "dai rong tu ve xoay toc" (hair cards), theo video "How to Make Roblox UGC Hair in Blender" (Aneeqa Younas):
#   nen mong om dau + nhieu DAI PHANG RONG xep kin canh nhau (chong ~35%), moi dai chay tu xoay toc xuong chan toc
#   theo duong cong, dau dai nhon; 3 lop (nen / phu khe / diem nhan) lech do cao de thanh bac ngoi
#   (le xep len nhau nhin ro duong ria dai). Tong ~2-3k tam giac.
# Dai dinh nghia theo goc quanh dau (theta) + goc tu dinh (phi): rong theo GOC nen tu hoi tu ve xoay toc.
# ===========================================================================
def _strip_w(t, tip=0.08):
    return (0.4 + 0.6 * _smooth(t / 0.22)) * (1 - (1 - tip) * _smooth((t - 0.6) / 0.4) ** 1.1)


def strip(m, uvf, th_k, phi0, phi1, wa, off0, Q=0.0, K=0.04, tip=0.08, rows=7, cols=3, backface=False, H=0.016,
          part=-0.61, sweep_right=0.42, sweep_left=-0.18, wavy=0.0, phase=0.0):
    """1 dai: tu (th_k, phi0) toi (th_k + sweep, phi1); rong goc wa (rad) o giua; off0 = do cao so voi vo dau;
       Q phong giua dai (khoi), K nhac ngon, H cong ngang."""
    sw = _sweep(th_k, part, sweep_right, sweep_left)
    P = [[None] * (cols + 1) for _ in range(rows + 1)]
    SN = [[None] * (cols + 1) for _ in range(rows + 1)]
    for i in range(rows + 1):
        t = i / rows
        phi = max(lerp(phi0, phi1, t ** 0.9), 1e-3)
        thc = th_k + sw * t ** 1.25 + wavy * math.sin(t * math.pi * 1.6 + phase) * 0.05
        hw = wa / 2 * _strip_w(t, tip)
        for k in range(cols + 1):
            u = -1 + 2 * k / cols
            off = off0 + H * (1 - u * u) + Q * math.sin(math.pi * t) ** 1.2 + K * t ** 5
            p, n = surface(thc + u * hw, phi, off)
            P[i][k] = p
            SN[i][k] = n
    N = [[None] * (cols + 1) for _ in range(rows + 1)]
    for i in range(rows + 1):
        for k in range(cols + 1):
            km, kp, im, ip = max(k - 1, 0), min(k + 1, cols), max(i - 1, 0), min(i + 1, rows)
            g = norm(cross(sub(P[i][kp], P[i][km]), sub(P[ip][k], P[im][k])))
            if dot(g, SN[i][k]) < 0:
                g = mul(g, -1)
            N[i][k] = norm(add(mul(g, 0.6), mul(SN[i][k], 0.4)))
    V = [[m.vert(P[i][k], N[i][k], uvf(k / cols, i / rows)) for k in range(cols + 1)] for i in range(rows + 1)]
    for i in range(rows):
        for k in range(cols):
            m.tri(V[i][k], V[i][k + 1], V[i + 1][k + 1])
            m.tri(V[i][k], V[i + 1][k + 1], V[i + 1][k])
    if backface:
        for i in range(rows):
            for k in range(cols):
                a, b, c, d = V[i][k], V[i][k + 1], V[i + 1][k + 1], V[i + 1][k]
                m.tri(a, c, b)
                m.tri(a, d, c)
    return m


def rookie_v5(uvf, seed=5):
    """Street Rookie: toc nam ngan, dinh phong, mai vuot sang phai (3 lop dai rong tu xoay toc)."""
    rnd = random.Random(seed)
    m = HairMesh()
    hair_base(m, uvf, off=0.02, seg=24, rings=6, front=1.98, side=1.7, back=1.5)

    def j(v, a):
        return v + rnd.uniform(-a, a)

    def end_phi(th, extra):
        return phi_for_y(_wrap_pi(th), hairline_y(_wrap_pi(th), front=1.98, side=1.7, back=1.5)) + extra

    def front_w(th):  # trong so "mai truoc / dinh" (phong khoi + ngon vuot len)
        return max(0.0, 1 - abs(th - 0.0) / 1.15)
    # L0: nen - 18 dai phu kin (20 do/dai, rong 27 do), cao 0.03
    n0 = 18
    for k in range(n0):
        th = -math.pi + (k + 0.5) / n0 * 2 * math.pi
        fw = front_w(th)
        strip(m, uvf, th, 0.1, end_phi(th, j(0.1 + 0.12 * fw, 0.04)), wa=2 * math.pi / n0 * 1.4, off0=j(0.03, 0.003),
              Q=0.1 * fw, K=0.02 + 0.03 * fw, rows=7, cols=3, wavy=0.4, phase=rnd.random() * 6, backface=False)
    # L1: phu khe - 16 dai lech nua buoc, ngan hon (85%), cao 0.065
    n1 = 16
    for k in range(n1):
        th = -math.pi + (k + 0.0) / n1 * 2 * math.pi
        fw = front_w(th)
        e = end_phi(th, j(0.04 + 0.1 * fw, 0.04))
        strip(m, uvf, th, 0.16, lerp(0.16, e, 0.88), wa=2 * math.pi / n1 * 1.5, off0=j(0.065, 0.004), Q=0.16 * fw,
              K=0.025 + 0.04 * fw, tip=0.12, rows=7, cols=3, wavy=0.5, phase=rnd.random() * 6)
    # L2: diem nhan - 6 dai o mai truoc/dinh, dai vua, cao nhat, ngon nhac len
    for th in (-0.55, -0.15, 0.25, 0.65):
        e = end_phi(th, 0.12)
        strip(m, uvf, th + j(0, 0.05), 0.2, lerp(0.2, e, 0.8), wa=j(0.5, 0.05), off0=j(0.1, 0.004), Q=0.15, K=0.05,
              tip=0.15, rows=7, cols=3, wavy=0.3, phase=rnd.random() * 6)
    return m


# ===========================================================================
# HAIR V6 - "toc layer phong theo TANG" (layered tiers). Dac diem toc layer that (tra cuu: thezoereport,
# John Frieda, forteseries, behindthechair...): toc xep thanh cac TANG chong len nhau nhu ngoi (tang tren de len
# chan tang duoi), duoi toc tach thanh tung CUM tron, cat khong deu (point cut), duoi hoi bat ra ngoai nen nhin phong.
# Moi tang = 1 vong cum (dai rong ngan, dau tron-nhon) bat dau o 1 vi tri phi, tang cao hon thi PHONG hon:
#   tang 0 (sat chan toc, ngan) -> tang 3 (xoay toc, cao nhat); le so le nua buoc de che khe.
# ===========================================================================
def rookie_v6(uvf, seed=6, sweep_right=0.25, sweep_left=-0.1):
    rnd = random.Random(seed)
    m = HairMesh()
    hair_base(m, uvf, off=0.02, seg=24, rings=6, front=1.98, side=1.7, back=1.5)

    def j(v, a):
        return v + rnd.uniform(-a, a)

    def hl(th):
        th = _wrap_pi(th)
        return phi_for_y(th, hairline_y(th, front=1.98, side=1.7, back=1.5))
    # (so cum, root/H, tip/H, offset, bat ra (K), phong giua (Q), rong/goc-buoc, tip)
    tiers = [
        (16, 0.55, 1.00, 0.035, 0.05, 0.03, 1.45, 0.30),
        (14, 0.32, 0.80, 0.07, 0.055, 0.05, 1.5, 0.28),
        (11, 0.12, 0.60, 0.115, 0.06, 0.07, 1.5, 0.28),
        (8, 0.0, 0.42, 0.17, 0.07, 0.09, 1.5, 0.3),
    ]
    for ti, (n, r0, r1, off, K, Q, wr, tip) in enumerate(tiers):
        for k in range(n):
            th = -math.pi + (k + (0.5 if ti % 2 == 0 else 0.0)) / n * 2 * math.pi + j(0, 0.04)
            H = hl(th)
            c = math.cos(_wrap_pi(th))
            front_extra = 0.1 * max(c, 0) if ti == 0 else 0.0  # mai truoc dai hon
            ln = j(1.0, 0.14)  # cat khong deu
            p0 = max(0.04, r0 * H)
            p1 = (r0 + (r1 - r0) * ln) * H + front_extra
            strip(m, uvf, th, p0, p1, wa=2 * math.pi / n * wr, off0=j(off, 0.004), Q=Q, K=K, tip=tip, rows=6, cols=3,
                  H=0.02, wavy=0.5, phase=rnd.random() * 6, sweep_right=sweep_right, sweep_left=sweep_left)
    return m


# ===========================================================================
# KIEU TOC NGAN CAU THU (buzz, caesar, taper crop, high-top fade, afro, cornrows) - vo toc don gian bam so,
# mau/duong chan toc theo tung kieu; "fade" lam bang TEXTURE (toc -> mau da o chan toc) thay cho lop trong suot.
# Tham khao: tom tat kieu toc NBA (Andscape, Black America Web, Bleacher Report, Hibbett; xem gpt_hair_ui_spec.md).
# ===========================================================================
_edge_cache = {}


def edge_fn(front, side, back, tooth=0.0, tooth_cols=8, seg=48, seed=3, temple=0.0, peak=0.0, sideburn=0.0):
    """duong chan toc: theta -> phi (rad). tooth > 0: rang cua o mai truoc (kieu crop)."""
    rnd = random.Random(seed)
    amp = [0.7 + 0.6 * rnd.random() for _ in range(64)]

    def f(th):
        key = (round(th, 4), front, side, back, tooth, temple, peak, sideburn)
        if key not in _edge_cache:
            c = math.cos(th)
            y = lerp(side, front, max(c, 0) ** 1.5) if c >= 0 else lerp(side, back, (-c) ** 1.2)
            thw = abs(_wrap_pi(th))
            # duong chan toc that: thai duong lui len, tran nhon o giua, mai toc truoc tai keo xuong
            y += temple * math.exp(-((thw - 0.75) / 0.35) ** 2) - peak * math.exp(-(thw / 0.3) ** 2)                 - sideburn * math.exp(-((thw - 1.5) / 0.22) ** 2)
            ph = phi_for_y(_wrap_pi(th), y)
            if tooth:
                i = th / (2 * math.pi) * seg
                w = max(c, 0) ** 1.5
                ph += tooth * w * _tri(i / tooth_cols) * amp[int(i // tooth_cols) % 64]
            _edge_cache[key] = ph
        return _edge_cache[key]
    return f


def style_shell(m, uvf, edge, off_fn, seg=48, rings=10, pw=0.9):
    """Vo toc: luoi (theta, phi) tu dinh toi chan toc edge(theta); off_fn(theta, phi, t) = do day so voi vo dau."""
    P = [[None] * (seg + 1) for _ in range(rings + 1)]
    SN = [[None] * (seg + 1) for _ in range(rings + 1)]
    for i in range(seg + 1):
        th = i / seg * 2 * math.pi
        pe = edge(th if i < seg else 0.0)
        for j in range(rings + 1):
            t = j / rings
            phi = max(pe * t ** pw, 1e-3)
            p, n = surface(th, phi, off_fn(th, phi, t))
            P[j][i], SN[j][i] = p, n
    for j in range(rings + 1):
        P[j][seg], SN[j][seg] = P[j][0], SN[j][0]  # khep kin duong noi (theta 2pi = 0)
    N = [[None] * (seg + 1) for _ in range(rings + 1)]
    for j in range(rings + 1):
        for i in range(seg + 1):
            im, ip = (i - 1) % seg, (i + 1) % seg
            jm, jp = max(j - 1, 0), min(j + 1, rings)
            g = norm(cross(sub(P[j][ip], P[j][im]), sub(P[jp][i], P[jm][i])))
            if dot(g, SN[j][i]) < 0:
                g = mul(g, -1)
            N[j][i] = norm(add(mul(g, 0.6), mul(SN[j][i], 0.4)))
    V = [[m.vert(P[j][i], N[j][i], uvf(i / seg, j / rings)) for i in range(seg + 1)] for j in range(rings + 1)]
    for j in range(rings):
        for i in range(seg):
            m.tri(V[j][i], V[j][i + 1], V[j + 1][i + 1])
            m.tri(V[j][i], V[j + 1][i + 1], V[j + 1][i])
    return m


def _grain(rnd, a=0.06):
    return 1 + rnd.uniform(-a, a)


def paint_fade(img, rect, hair_hex, skin_hex, fade_from=0.5, mix=0.72, grain=0.07, seed=1):
    """Texture 'fade': tu dinh (v=0) toc dam -> ve chan toc (v=1) pha dan mau da (r rang cua tay thai)."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    sc = tuple(int(skin_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    skin_dark = tuple(sc[k] * 0.55 + hc[k] * 0.45 for k in range(3))  # chan toc ngan = da hoi toi
    px = img.load()
    for yy in range(h):
        v = yy / (h - 1)
        f = _smooth((v - fade_from) / (1 - fade_from)) * mix
        for xx in range(w):
            gk = _grain(rnd, grain)
            col = tuple(min(255, int((lerp(hc[k], skin_dark[k], f)) * gk * 255 + 0.5)) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def paint_curls(img, rect, hair_hex, seed=2):
    """Afro: nen toc + cac 'cum xoan' sang toi li ti."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    px = img.load()
    spots = [(rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(2.5, 6), rnd.choice((0.72, 1.2))) for _ in range(90)]
    for yy in range(h):
        for xx in range(w):
            k = 0.92
            for (sx, sy, r, m) in spots:
                d = math.hypot(xx - sx, yy - sy)
                if d < r:
                    k = lerp(k, m, 1 - d / r)
            col = tuple(min(255, int(hc[c] * k * 255 + 0.5)) for c in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def _top_xz(th, phi):
    return phi * math.sin(th), -phi * math.cos(th)


def buzz_cut(uvf):
    m = HairMesh()
    style_shell(m, uvf, edge_fn(1.96, 1.76, 1.55), lambda th, phi, t: 0.026 + 0.03 * _smooth((0.75 - phi) / 0.4) + 0.006 * math.sin(th * 7 + phi * 9) * _smooth(phi / 0.25), seg=48, rings=8)
    return m


def caesar(uvf):
    m = HairMesh()
    style_shell(m, uvf, edge_fn(1.86, 1.75, 1.55),
                lambda th, phi, t: 0.026 + 0.026 * _smooth((0.9 - phi) / 0.6) * (1 - 0.4 * _smooth(phi / 0.25) * (1 - math.cos(th) ** 2)), seg=44, rings=8)
    return m


def taper_crop(uvf):
    m = HairMesh()

    def off(th, phi, t):
        front = max(math.cos(th), 0)
        top = 0.075 * _smooth((1.0 - phi) / 0.55)
        fringe = 0.035 * front ** 1.5 * _smooth((phi - 0.6) / 0.35) * (1 - _smooth((phi - 1.1) / 0.3))
        flick = 0.03 * t ** 4 * front
        return 0.022 + top + fringe + flick
    style_shell(m, uvf, edge_fn(1.9, 1.78, 1.6, tooth=0.1, tooth_cols=5, seg=60), off, seg=60, rings=10)
    return m


def high_top_fade(uvf):
    m = HairMesh()
    style_shell(m, uvf, edge_fn(1.98, 1.8, 1.62),
                lambda th, phi, t: 0.022 + 0.30 * _smooth((1.02 - phi) / 0.12) * (1 - 0.08 * _smooth(phi / 0.25) * (1 - math.cos(th))), seg=56, rings=12)
    return m


def afro(uvf):
    m = HairMesh()

    def off(th, phi, t):
        w = _smooth(phi / 0.3)
        bump = 0.05 * w * math.sin(th * 7 + phi * 6) * math.sin(phi * 4 + th * 3) + 0.03 * w * math.sin(th * 13 - phi * 9)
        return 0.07 + (0.24 + bump) * _smooth((1 - t) / 0.75)
    style_shell(m, uvf, edge_fn(1.98, 1.74, 1.38), off, seg=48, rings=12)
    return m


def cornrows(uvf):
    m = HairMesh()

    def off(th, phi, t):
        x, _z = _top_xz(th, phi)
        row = max(0.0, math.cos(2 * math.pi * x / 0.3)) ** 2
        return 0.02 + 0.05 * row * (1 - _smooth((t - 0.75) / 0.25)) * _smooth(phi / 0.15)
    style_shell(m, uvf, edge_fn(1.96, 1.76, 1.5), off, seg=72, rings=14)
    return m


# nhan, ham dung, mau toc, kieu texture
STYLES = {
    "buzz_cut": (buzz_cut, "#2A2323", "fade"),
    "caesar": (caesar, "#3A2A22", "fade"),
    "taper_crop": (taper_crop, "#241E1E", "fade"),
    "high_top_fade": (high_top_fade, "#1E1A1A", "fade"),
    "afro": (afro, "#4A382F", "curls"),
    "cornrows": (cornrows, "#2A2323", "fade"),
}


# ===========================================================================
# V2 CUA CAC KIEU NGAN: dung theo VOM BO TRON (sieu-elip, nua cau/cai bat), khong con bam theo khoi hop cua dau.
#   - buzz cut: SAT dau (cach vo dau ~0.015), mong dan ve chan toc, khong co gai/mep noi.
#   - kieu co the tich: ban kinh = max(vo dau, vom sieu-elip) o phan tren, ep dan vao dau o hai ben/chan toc (nhu cai bat).
# r(d) = ban kinh doc theo huong d tu tam dau; rh(d) = ban kinh vo dau cung huong.
# ===========================================================================
def _rdes(d, a, n):
    return 1.0 / (sum(abs(d[k] / a[k]) ** n for k in range(3)) ** (1.0 / n))


def dome_style(m, uvf, edge, rad_fn, seg=56, rings=12, pw=0.9):
    P = [[None] * (seg + 1) for _ in range(rings + 1)]
    D = [[None] * (seg + 1) for _ in range(rings + 1)]
    for i in range(seg + 1):
        th = i / seg * 2 * math.pi
        pe = edge(th if i < seg else 0.0)
        for j in range(rings + 1):
            t = j / rings
            phi = max(pe * t ** pw, 1e-3)
            d = norm((math.sin(phi) * math.sin(th), math.cos(phi), -math.sin(phi) * math.cos(th)))
            hp_, _ = surface_dir(d, 0.0)
            rh = math.sqrt(sum((hp_[k] - HEAD_C[k]) ** 2 for k in range(3)))
            r = rad_fn(th, phi, t, rh, d)
            P[j][i] = add(HEAD_C, mul(d, r))
            D[j][i] = d
    for j in range(rings + 1):
        P[j][seg], D[j][seg] = P[j][0], D[j][0]
    N = [[None] * (seg + 1) for _ in range(rings + 1)]
    for j in range(rings + 1):
        for i in range(seg + 1):
            im, ip = (i - 1) % seg, (i + 1) % seg
            jm, jp = max(j - 1, 0), min(j + 1, rings)
            g = norm(cross(sub(P[j][ip], P[j][im]), sub(P[jp][i], P[jm][i])))
            if dot(g, D[j][i]) < 0:
                g = mul(g, -1)
            N[j][i] = norm(add(mul(g, 0.75), mul(D[j][i], 0.25)))
    V = [[m.vert(P[j][i], N[j][i], uvf(i / seg, j / rings)) for i in range(seg + 1)] for j in range(rings + 1)]
    for j in range(rings):
        for i in range(seg):
            m.tri(V[j][i], V[j][i + 1], V[j + 1][i + 1])
            m.tri(V[j][i], V[j + 1][i + 1], V[j + 1][i])
    return m


def buzz_cut(uvf):
    """Cao sat: lop toc chi day ~0.015, chan toc khop vao dau (khong co mep)."""
    m = HairMesh()
    dome_style(m, uvf, edge_fn(1.95, 1.76, 1.55, temple=0.07, peak=0.03, sideburn=0.1),
               lambda th, phi, t, rh, d: rh + 0.006 + 0.010 * _smooth((1 - t) / 0.4), seg=64, rings=12)
    return m


def caesar(uvf):
    """Ngan, dinh tron nhe, mai phang ngang tran."""
    m = HairMesh()

    def rad(th, phi, t, rh, d):
        w = _smooth((1.1 - phi) / 0.5)
        dome = _rdes(d, (0.69, 0.72, 0.69), 2.7)
        e = _smooth((1 - t) / 0.4)
        return rh + 0.012 + w * max(0.0, dome - rh - 0.012) * (0.5 + 0.5 * e) + 0.008 * (1 - e)
    dome_style(m, uvf, edge_fn(1.86, 1.75, 1.55, temple=0.03, sideburn=0.1), rad, seg=64, rings=12)
    return m


def taper_crop(uvf):
    """Hai ben / gay sat (taper), dinh vom tron day hon, mai truoc co rang nho."""
    m = HairMesh()

    def rad(th, phi, t, rh, d):
        w = _smooth((1.2 - phi) / 0.55)
        dome = _rdes(d, (0.74, 0.84, 0.76), 2.5)
        front = max(math.cos(th), 0)
        e = _smooth((1 - t) / 0.45)
        fringe = 0.03 * front ** 1.5 * _smooth((phi - 0.6) / 0.35) * (1 - _smooth((phi - 1.15) / 0.3))
        return rh + 0.014 + w * max(0.0, dome - rh - 0.014) * (0.55 + 0.45 * e) + fringe * e + 0.02 * t ** 4 * front
    dome_style(m, uvf, edge_fn(1.9, 1.78, 1.6, tooth=0.1, tooth_cols=5, seg=64, temple=0.05, sideburn=0.12), rad, seg=64, rings=14)
    return m


def high_top_fade(uvf):
    """Dinh hop cao bo goc (flat top), hai ben fade sat dau."""
    m = HairMesh()

    def rad(th, phi, t, rh, d):
        w = _smooth((1.0 - phi) / 0.14)
        dome = _rdes(d, (0.7, 0.92, 0.72), 5.0)
        return rh + 0.014 + w * max(0.0, dome - rh - 0.014)
    dome_style(m, uvf, edge_fn(1.98, 1.8, 1.62, temple=0.04, sideburn=0.1), rad, seg=64, rings=16)
    return m


def afro(uvf):
    """Vom lon tron (nua cau), mep ep dan vao dau."""
    m = HairMesh()

    def rad(th, phi, t, rh, d):
        w = _smooth(phi / 0.3)
        bump = 0.045 * w * math.sin(th * 6 + phi * 5) * math.sin(phi * 3) + 0.02 * w * math.sin(th * 11 - phi * 8)
        dome = _rdes(d, (0.97, 0.98, 0.97), 2.2) + bump
        return rh + 0.03 + max(0.0, dome - rh - 0.03) * _smooth((1 - t) / 0.55)
    dome_style(m, uvf, edge_fn(1.98, 1.74, 1.4, sideburn=0.06), rad, seg=64, rings=14)
    return m


def cornrows(uvf):
    """Bam sat dau, cac ranh noi chay song song truoc-sau."""
    m = HairMesh()

    def rad(th, phi, t, rh, d):
        x, _z = _top_xz(th, phi)
        row = max(0.0, math.cos(2 * math.pi * x / 0.3)) ** 2
        return rh + 0.014 + 0.04 * row * (1 - _smooth((t - 0.75) / 0.25)) * _smooth(phi / 0.15)
    dome_style(m, uvf, edge_fn(1.96, 1.76, 1.5, temple=0.05, sideburn=0.08), rad, seg=80, rings=16)
    return m


STYLES = {
    "buzz_cut": (buzz_cut, "#2A2323", "fade"),
    "caesar": (caesar, "#3A2A22", "fade"),
    "taper_crop": (taper_crop, "#241E1E", "fade"),
    "high_top_fade": (high_top_fade, "#1E1A1A", "fade"),
    "afro": (afro, "#4A382F", "curls"),
    "cornrows": (cornrows, "#2A2323", "fade"),
}


# ===========================================================================
# V3 CUA BUZZ CUT + CAESAR (theo chan doan GPT 2026-12-01, docs/reference/npc_hair_ui/gpt_hair_ui_spec.md muc D):
#   - buzz cut: vo CUC MONG (0.004-0.01), mep chan toc mong dan ve 0.003, thong tin nam o TEXTURE (ria cao: nau den -> da, grain)
#   - caesar: nen sat dau (nhu buzz, hoi day hon o dinh) + 6 MANG mai ngan huong ve truoc (strip), vân soi co huong
#   - palette den ngả nau thay vi den xam: shadow 211B19 / base 382E29 / mid 514239 / highlight 78604D
# ===========================================================================
def paint_stubble(img, rect, hair_hex, skin_hex, seed=4):
    """Ria cao: dinh (v=0) = toc nau den dam, ve chan toc (v=1) pha dan sang mau da qua khoang dai (v 0.25 -> 1.0), grain 1-2 px."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    sc = tuple(int(skin_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    top = tuple(hc[k] * 0.96 + sc[k] * 0.04 for k in range(3))  # dinh: mau toc dam
    edge = tuple(hc[k] * 0.5 + sc[k] * 0.5 for k in range(3))  # chan toc: ria mong, lan da (khong den hoan toan ve mau da)
    px = img.load()
    for yy in range(h):
        v = yy / (h - 1)
        f = _smooth((v - 0.45) / 0.55)
        for xx in range(w):
            g = 1 + rnd.uniform(-0.09, 0.09) * (1 - 0.5 * f)
            col = tuple(min(255, int(lerp(top[k], edge[k], f) * g * 255 + 0.5)) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def buzz_cut(uvf):
    m = HairMesh()
    dome_style(m, uvf, edge_fn(1.93, 1.76, 1.5, temple=0.07, peak=0.025, sideburn=0.1),
               lambda th, phi, t, rh, d: rh + 0.003 + 0.006 * _smooth((1 - t) / 0.5) + 0.004 * _smooth((0.6 - phi) / 0.5),
               seg=64, rings=12)
    return m


def caesar(uvf, uvf2):
    m = HairMesh()

    def rad(th, phi, t, rh, d):
        w = _smooth((1.1 - phi) / 0.55)
        dome = _rdes(d, (0.655, 0.70, 0.655), 3.0)
        e = _smooth((1 - t) / 0.45)
        return rh + 0.004 + 0.012 * e + w * max(0.0, dome - rh - 0.016) * e
    dome_style(m, uvf, edge_fn(1.84, 1.74, 1.5, temple=0.1, sideburn=0.1), rad, seg=64, rings=12)
    rnd = random.Random(21)
    # 6 mang mai ngan huong ve truoc (hoi vuot sang phai), cao hon nen ~0.02
    for i in range(6):
        th = -0.9 + i * 0.36 + rnd.uniform(-0.04, 0.04)
        e = phi_for_y(th, hairline_y(th, front=1.84, side=1.74, back=1.5) + 0.0) + rnd.uniform(-0.05, 0.03)
        strip(m, uvf2, th, 0.5, e, wa=0.5, off0=0.036 + rnd.uniform(0, 0.008), Q=0.012, K=0.03, tip=0.5, rows=5, cols=2,
              H=0.01, sweep_right=0.12, sweep_left=-0.05, wavy=0.2, phase=rnd.random() * 6)
    return m


STYLES = {
    "buzz_cut": (buzz_cut, "#2B221E", "stubble"),
    "caesar": (caesar, "#3A2E28", "caesar"),
    "taper_crop": (taper_crop, "#241E1E", "fade"),
    "high_top_fade": (high_top_fade, "#1E1A1A", "fade"),
    "afro": (afro, "#4A382F", "curls"),
    "cornrows": (cornrows, "#2A2323", "fade"),
}


# ===========================================================================
# V4 CUA BUZZ CUT + CAESAR (2026-12-01, sau khi sua _sdf: dau la TRU bo goc, khong phai hop):
#   - buzz cut: vo DAN SAT da (0.004), coi nhu ve len dau; texture: nen #3D332C grain +-12%,
#     chan toc truoc tran chuyen rat ngan, hai ben / gay fade dai sang mau da.
#   - caesar: VOM rieng (tron theo XZ, sieu-elip n=2.4 theo Y), tam vom y=1.90, dinh ~2.30; ep dan ve da o chan toc;
#     6 mang mai la 6 "mui" noi tren chinh vom o mep truoc (cong theo vom, khong phai mieng roi).
# ===========================================================================
def set_head(rc_top=0.17, rc_bot=0.17):
    """Doi hinh dau ma toc bam theo (phai khop build_cast.HEAD_RC_TOP/BOT)."""
    global HEAD_RC_TOP, HEAD_RC_BOT
    HEAD_RC_TOP, HEAD_RC_BOT = rc_top, rc_bot
    _edge_cache.clear()


def paint_short(img, rect, hair_hex, skin_hex, front_fade=0.05, side_fade=0.24, grain=0.12, top_skin=0.12, seed=4):
    """Toc cao ngan ve len da. u = vong quanh dau (0 = tran), v = dinh (0) -> chan toc (1).
       Chan toc truoc tran: chuyen ngan (front_fade); hai ben/gay: fade dai (side_fade) sang mau da that."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    sc = tuple(int(skin_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    top = tuple(hc[k] * (1 - top_skin) + sc[k] * top_skin for k in range(3))
    edge = tuple(sc[k] * 0.92 + hc[k] * 0.08 for k in range(3))
    px = img.load()
    for xx in range(w):
        u = xx / (w - 1)
        fr = max(math.cos(2 * math.pi * u), 0.0) ** 2
        fl = lerp(side_fade, front_fade, fr)
        for yy in range(h):
            v = yy / (h - 1)
            f = _smooth((v - (1 - fl)) / fl)
            g = 1 + rnd.uniform(-grain, grain) * (1 - 0.6 * f)
            col = tuple(min(255, int(lerp(top[k], edge[k], f) * g * 255 + 0.5)) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def buzz_cut(uvf):
    m = HairMesh()
    dome_style(m, uvf, edge_fn(1.93, 1.76, 1.42, temple=0.07, peak=0.02, sideburn=0.08),
               lambda th, phi, t, rh, d: rh + 0.005 + 0.002 * _smooth((0.7 - phi) / 0.5), seg=96, rings=30)
    return m


def _bowl_r(d, ctr=(0.0, 1.90, 0.0), a=0.62, b=0.40, c=0.63, n=2.4):
    """Ban kinh tu HEAD_C theo huong d toi mat vom: tron theo XZ, sieu-elip (mu n) theo Y quanh tam ctr."""
    o = sub(ctr, HEAD_C)

    def inside(s):
        x, y, z = d[0] * s - o[0], d[1] * s - o[1], d[2] * s - o[2]
        return ((x / a) ** 2 + (z / c) ** 2) ** (n / 2) + abs(y / b) ** n < 1.0
    if not inside(0.0):
        return 0.0
    lo, hi = 0.0, 1.5
    for _ in range(36):
        mid = (lo + hi) / 2
        if inside(mid):
            lo = mid
        else:
            hi = mid
    return lo


def caesar(uvf, uvf2=None):
    m = HairMesh()
    base_edge = edge_fn(1.84, 1.74, 1.43, temple=0.1, sideburn=0.08)

    def lobe(th, t):  # 6 mui mai, hoi cong sang phai khi xuong tran
        return (0.5 + 0.5 * math.cos(2 * math.pi * (th - 0.1 * t) / 0.34)) ** 1.6

    def front(th):
        return max(math.cos(th), 0.0) ** 1.6 * (1 if abs(_wrap_pi(th)) < 1.05 else 0)

    def edge(th):  # mep truoc rang cua theo 6 mui (mui keo xuong tran 0.05 rad)
        return base_edge(th) + 0.05 * front(th) * lobe(th, 1.0)

    def rad(th, phi, t, rh, d):
        e = _smooth((1 - t) / 0.35)  # 0 o chan toc -> 1 vao trong 35% cuoi
        bowl = _bowl_r(d)
        r = rh + 0.004 + 0.008 * e + max(0.0, bowl - rh - 0.012) * e
        fringe = 0.028 * front(th) * lobe(th, t) * _smooth((t - 0.45) / 0.3) * (0.45 + 0.55 * e)
        return r + fringe
    dome_style(m, uvf, edge, rad, seg=96, rings=26)
    return m


STYLES = {
    "buzz_cut": (buzz_cut, "#241D1A", "short"),
    "caesar": (caesar, "#3D332C", "short_caesar"),
    "taper_crop": (taper_crop, "#241E1E", "fade"),
    "high_top_fade": (high_top_fade, "#1E1A1A", "fade"),
    "afro": (afro, "#4A382F", "curls"),
    "cornrows": (cornrows, "#2A2323", "fade"),
}


# ===========================================================================
# CAESAR V5 (2026-12-01, theo anh Caesar that cua cau thu da mau / NBA, KHONG phai "French crop" co lon mai):
#   - dinh: toc ngan DEU nhu buzz nhung day hon chut (0.012), vân SONG tron quanh xoay (360 waves)
#   - chan toc truoc: duong LINE-UP thang ngang tran, sac net, goc thai duong gan VUONG, mai toc ke thang xuong
#   - hai ben + gay: fade nhat dan ve da; gay ke thang ngang
# ===========================================================================
def _caesar_line(th):
    """Do cao y cua duong chan toc Caesar (line-up): thang ngang tran, goc thai duong gan vuong,
       ben ke xuong mai toc, roi ha deu ve gay ke thang."""
    a = abs(_wrap_pi(th))
    if a < 0.70:                       # thang ngang tran
        return 1.90
    if a < 0.80:                       # goc thai duong: tut nhanh (gan vuong)
        return lerp(1.90, 1.76, _smooth((a - 0.70) / 0.10))
    if a < 1.30:                       # duong ke ben: chay ve sau, ha nhe
        return lerp(1.76, 1.72, (a - 0.80) / 0.50)
    if a < 1.42:                       # mai toc: ke xuong
        return lerp(1.72, 1.60, _smooth((a - 1.30) / 0.12))
    if a < 2.50:                       # sau mai -> gay, ha deu
        return lerp(1.60, 1.45, _smooth((a - 1.42) / 1.08))
    return 1.45                        # gay ke thang


def caesar_edge():
    cache = {}

    def f(th):
        k = round(th, 4)
        if k not in cache:
            cache[k] = phi_for_y(_wrap_pi(th), _caesar_line(th))
        return cache[k]
    return f


def paint_caesar(img, rect, hair_hex, skin_hex, waves=7, seed=7):
    """u = vong quanh dau (0 = tran), v = xoay (0) -> chan toc (1).
       Truoc tran (|theta| < 0.8): mep SAC (line-up). Hai ben/gay: fade dai sang da. Dinh: vân song tron."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    sc = tuple(int(skin_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    edge = tuple(sc[k] * 0.9 + hc[k] * 0.1 for k in range(3))
    px = img.load()
    for xx in range(w):
        u = xx / (w - 1)
        a = abs(_wrap_pi(u * 2 * math.pi))
        crisp = 1 - _smooth((a - 0.8) / 0.45)          # 1 = line-up sac, 0 = fade
        fl = lerp(0.36, 0.035, crisp)
        for yy in range(h):
            v = yy / (h - 1)
            f = _smooth((v - (1 - fl)) / fl)
            wave = 0.22 * math.sin(2 * math.pi * waves * v + 0.9 * math.sin(3 * 2 * math.pi * u)) * (1 - _smooth((v - 0.55) / 0.3))
            g = (1 + wave + rnd.uniform(-0.06, 0.06)) * (1 - 0.6 * f)
            col = tuple(min(255, max(0, int(lerp(hc[k], edge[k], f) * (g if f < 1 else 1) * 255 + 0.5))) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def caesar(uvf, uvf2=None):
    m = HairMesh()
    dome_style(m, uvf, caesar_edge(),
               lambda th, phi, t, rh, d: rh + 0.006 + 0.008 * _smooth((1 - t) / 0.3) + 0.004 * _smooth((0.7 - phi) / 0.5),
               seg=128, rings=30)
    return m


STYLES["caesar"] = (caesar, "#221B18", "caesar_v5")


# ===========================================================================
# CORNROWS V2 (2026-12-01, theo anh cornrows that "straight back"):
#   - 13 HANG TET rieng (khong phai 1 khoi khia ranh): moi hang la 1 soi thung noi, mat cat nua elip
#     rong ~0.11 stud, cao ~0.05; chay thang tu chan toc truoc tran qua dinh ve gay.
#   - bo cuc: hang = duong thang x = c trong "ban do nhin tu tren" (top_xz) -> o dinh song song, hai ben chay
#     men theo mai ra sau, phia gay tu chum lai (nhu that).
#   - giua cac hang thay DA DAU: lop nen sat da (0.003) gan nhu mau da.
#   - moi hang: van chu V (texture) + gon nhe theo nhip tet (hinh hoc) cung chu ky.
# ===========================================================================
def paint_braid(img, rect, hair_hex, repeats=12):
    """Texture hang tet (along_x): x = doc hang (v), y = ngang hang (u -1..1). Van chu V lap 'repeats' lan."""
    x0, y0, w, h = rect
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    px = img.load()
    for xx in range(w):
        v = xx / (w - 1)
        for yy in range(h):
            u = 2 * yy / (h - 1) - 1
            ph = (v * repeats + 0.55 * abs(u)) % 1.0
            lobe = math.sin(math.pi * ph) ** 1.3
            shade = (0.55 + 0.75 * lobe) * (1 - 0.5 * abs(u) ** 3)
            col = tuple(min(255, int(hc[k] * shade * 255 + 0.5 + 10 * lobe * (1 - abs(u)))) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def _from_top(x, z):
    """nguoc cua _top_xz: (x, z) -> (theta, phi)."""
    return math.atan2(x, -z), max(math.hypot(x, z), 1e-3)


def cornrows(uvf, uvf2=None, rows=13, pitch=0.21, width=0.155, height=0.04, repeats=12, cols=4):
    m = HairMesh()
    edge = edge_fn(1.93, 1.76, 1.45, temple=0.04)
    # nen: da dau (toc cuc ngan) - thay ro giua cac hang
    dome_style(m, uvf, edge, lambda th, phi, t, rh, d: rh + 0.003, seg=96, rings=24)
    if uvf2 is None:
        return m
    for k in range(rows):
        c = (k - (rows - 1) / 2) * pitch
        # tim doan cua duong x = c nam trong vung toc (lui vao 0.04 rad so voi chan toc)
        N = 240
        zs = [-2.2 + 4.4 * i / N for i in range(N + 1)]
        ins = []
        for z in zs:
            th, ph = _from_top(c, z)
            ins.append(ph <= edge(th) - 0.04)
        best, cur = None, None
        for i, ok in enumerate(ins):
            if ok and cur is None:
                cur = i
            if (not ok or i == N) and cur is not None:
                end = i if ok else i - 1
                if best is None or end - cur > best[1] - best[0]:
                    best = (cur, end)
                cur = None
        if best is None or best[1] - best[0] < 6:
            continue
        zA, zB = zs[best[0]], zs[best[1]]
        n = max(24, int((zB - zA) * 30))
        P = [[None] * (cols + 1) for _ in range(n + 1)]
        SN = [[None] * (cols + 1) for _ in range(n + 1)]
        for i in range(n + 1):
            s = i / n
            z = lerp(zA, zB, s)
            hf = _smooth(min(s / 0.06, (1 - s) / 0.09, 1.0))  # hai dau: ha sat da (khong dung len nhu gai)
            tw = 0.7 + 0.3 * hf
            plait = math.sin(math.pi * ((s * repeats) % 1.0)) ** 2
            for j in range(cols + 1):
                u = -1 + 2 * j / cols
                th, ph = _from_top(c + u * width / 2 * tw, z)
                off = 0.004 + height * (0.15 + 0.85 * hf) * max(0.0, 1 - u * u) ** 0.6 * (0.8 + 0.2 * plait)
                p, nrm = surface(th, ph, off)
                P[i][j], SN[i][j] = p, nrm
        Nn = [[None] * (cols + 1) for _ in range(n + 1)]
        for i in range(n + 1):
            for j in range(cols + 1):
                jm, jp, im, ip = max(j - 1, 0), min(j + 1, cols), max(i - 1, 0), min(i + 1, n)
                g = norm(cross(sub(P[i][jp], P[i][jm]), sub(P[ip][j], P[im][j])))
                if dot(g, SN[i][j]) < 0:
                    g = mul(g, -1)
                Nn[i][j] = norm(add(mul(g, 0.7), mul(SN[i][j], 0.3)))
        V = [[m.vert(P[i][j], Nn[i][j], uvf2(j / cols, i / n)) for j in range(cols + 1)] for i in range(n + 1)]
        for i in range(n):
            for j in range(cols):
                m.tri(V[i][j], V[i][j + 1], V[i + 1][j + 1])
                m.tri(V[i][j], V[i + 1][j + 1], V[i + 1][j])
    return m


STYLES["cornrows"] = (cornrows, "#221B18", "cornrows_v2")


# ===========================================================================
# HIGH-TOP FADE V2 (2026-12-01, theo anh that):
#   - KHOI rieng tren dinh: thanh gan THANG DUNG (hoi thu vao khi len), dinh PHANG (mat truoc hoi cao hon),
#     goc bo 0.08; mat cat ngang TRON khop dau tru; cao ~0.3 tren dinh dau.
#   - mat truoc khoi dung len tu chan toc truoc tran; hai ben / gay khoi bat dau ngang thai duong.
#   - duoi khoi: vo SAT DA 0.004 voi texture fade (sat khoi = toc ngan dam -> chan toc = da).
#   - texture khoi: toc xoan day, lon nhon li ti (paint_coils).
# ===========================================================================
def _head_r_at(y):
    """ban kinh ngang cua dau tru bo goc o do cao y (Roblox)."""
    dy = y - HEAD_C[1]
    rc = HEAD_RC_TOP if dy > 0 else HEAD_RC_BOT
    lim = HEAD_R - rc
    if abs(dy) <= lim:
        return HEAD_R
    q = min(abs(dy) - lim, rc)
    return HEAD_R - rc + math.sqrt(max(rc * rc - q * q, 0.0))


def _tri_out(m, a, b, c, pa, pb, pc, n):
    if dot(cross(sub(pb, pa), sub(pc, pa)), n) >= 0:
        m.tri(a, b, c)
    else:
        m.tri(a, c, b)


def paint_coils(img, rect, hair_hex, seed=11):
    """Toc xoan day (afro/high-top): nen + cac cham xoan li ti sang/toi."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    px = img.load()
    K = [[1.0] * h for _ in range(w)]
    for _ in range(int(w * h / 7)):
        cx, cy, r, s = rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(1.6, 3.4), rnd.choice((0.7, 1.3, 1.5))
        for xx in range(int(cx - r), int(cx + r) + 1):  # lap vong theo x (khong lo duong noi)
            for yy in range(max(0, int(cy - r)), min(h, int(cy + r) + 1)):
                d = math.hypot(xx - cx, yy - cy)
                if d < r:
                    K[xx % w][yy] = lerp(K[xx % w][yy], s, 1 - d / r)
    for xx in range(w):
        for yy in range(h):
            col = tuple(min(255, int(hc[k] * K[xx][yy] * 255 + 0.5)) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def paint_highfade(img, rect, hair_hex, skin_hex, seed=12):
    """Vung fade duoi khoi: v=0 (sat khoi) toc ngan dam -> v=1 (chan toc) da."""
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    sc = tuple(int(skin_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    top = tuple(hc[k] * 0.97 + sc[k] * 0.03 for k in range(3))  # sat khoi: lien mau voi khoi
    edge = tuple(sc[k] * 0.95 + hc[k] * 0.05 for k in range(3))
    px = img.load()
    for xx in range(w):
        for yy in range(h):
            v = yy / (h - 1)
            f = _smooth((v - 0.08) / 0.8)
            g = 1 + rnd.uniform(-0.08, 0.08) * (1 - f)
            col = tuple(min(255, int(lerp(top[k], edge[k], f) * g * 255 + 0.5)) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def high_top_fade(uvf, uvf2=None, seg=96, y_top=2.50, tilt=0.025, taper=0.0, re=0.11,
                  base=(1.95, 2.02, 2.0), fuzz=0.012):
    m = HairMesh()
    yf, ys, yb = base
    # dau tron: phan dinh bo vao tu y_full -> hai ben / gay khoi bat dau thap hon cho lien voi dau (khong vanh mu)
    y_full = HEAD_C[1] + HEAD_R - HEAD_RC_TOP
    ys, yb = min(ys, y_full), min(yb, y_full)

    def y_base(th):
        c = math.cos(th)
        return lerp(ys, yf, max(c, 0) ** 1.5) if c >= 0 else lerp(ys, yb, (-c) ** 1.2)

    # --- 1. vung fade sat da (duoi khoi) ---
    edge = edge_fn(1.93, 1.72, 1.45, temple=0.04)
    rings = 12
    V, Pp = [], []
    for i in range(seg + 1):
        th = i / seg * 2 * math.pi
        pe = edge(th if i < seg else 0.0)
        pb = min(phi_for_y(_wrap_pi(th), y_base(th) + 0.01), pe)  # chui vao trong khoi (khong ho da)
        col_v, col_p = [], []
        for j in range(rings + 1):
            t = j / rings
            p, n = surface(th, lerp(pb, pe, t), 0.004)
            col_v.append(m.vert(p, n, uvf(i / seg, t)))
            col_p.append((p, n))
        V.append(col_v)
        Pp.append(col_p)
    for i in range(seg):
        for j in range(rings):
            a, b, c, d = V[i][j], V[i + 1][j], V[i + 1][j + 1], V[i][j + 1]
            pa, pb_, pc, pd = Pp[i][j][0], Pp[i + 1][j][0], Pp[i + 1][j + 1][0], Pp[i][j + 1][0]
            nn = Pp[i][j][1]
            _tri_out(m, a, b, c, pa, pb_, pc, nn)
            _tri_out(m, a, c, d, pa, pc, pd, nn)
    if uvf2 is None:
        return m
    # --- 2. khoi tren dinh: profile (r, y) tu mat dau -> thanh -> goc bo -> mat phang dinh ---
    V, Pp = [], []
    for i in range(seg + 1):
        th = i / seg * 2 * math.pi
        sx, sz = math.sin(th), -math.cos(th)
        yb_ = y_base(th)
        yt = y_top + tilt * max(math.cos(th), 0.0)
        r_base = HEAD_R + 0.004  # thanh khoi thang bang mep dau (khong thut vao, ke ca dau tron)
        r_top = r_base - taper
        prof = [(_head_r_at(yb_ - 0.03) + 0.002, yb_ - 0.03)]
        wall_top = yt - re
        for k in range(8):
            y = lerp(yb_, wall_top, k / 7)
            prof.append((lerp(r_base, r_top, _smooth((y - yb_) / max(wall_top - yb_, 1e-3))), y))
        for k in range(1, 8):
            a = k / 7 * math.pi / 2
            prof.append((r_top - re + re * math.cos(a), wall_top + re * math.sin(a)))
        for k in range(1, 8):
            prof.append(((r_top - re) * (1 - k / 7), yt))
        # gon lon nhon cua toc xoan (tat dan ve chan khoi de khong lo mep)
        for k in range(2, len(prof)):
            r, y = prof[k]
            g = fuzz * _smooth((y - yb_) / 0.08) * (0.5 + 0.5 * (math.sin(th * 23 + y * 41) * math.sin(th * 17 - y * 29 + r * 13) * 0.7
                                                                 + 0.3 * math.sin(th * 41 + r * 37)))  # chi gon RA ngoai
            if k >= len(prof) - 7:  # mat dinh: gon theo chieu y
                prof[k] = (r, y + g * 0.8)
            else:
                prof[k] = (r + g, y)
        L = [0.0]
        for k in range(1, len(prof)):
            L.append(L[-1] + math.hypot(prof[k][0] - prof[k - 1][0], prof[k][1] - prof[k - 1][1]))
        col_v, col_p = [], []
        for k, (r, y) in enumerate(prof):
            ka, kb = max(k - 1, 0), min(k + 1, len(prof) - 1)
            dr, dy = prof[kb][0] - prof[ka][0], prof[kb][1] - prof[ka][1]
            ln = math.hypot(dr, dy) or 1.0
            nr, ny = dy / ln, -dr / ln
            p = (HEAD_C[0] + r * sx, y, HEAD_C[2] + r * sz)
            n = norm((nr * sx, ny, nr * sz))
            col_v.append(m.vert(p, n, uvf2(L[k] / L[-1], i / seg)))  # x texture = vong quanh (gan dong deu ti le)
            col_p.append((p, n))
        V.append(col_v)
        Pp.append(col_p)
    K = len(V[0])
    for i in range(seg):
        for k in range(K - 1):
            a, b, c, d = V[i][k], V[i + 1][k], V[i + 1][k + 1], V[i][k + 1]
            pa, pb_, pc, pd = Pp[i][k][0], Pp[i + 1][k][0], Pp[i + 1][k + 1][0], Pp[i][k + 1][0]
            nn = Pp[i][min(k + 1, K - 1)][1]
            _tri_out(m, a, b, c, pa, pb_, pc, nn)
            _tri_out(m, a, c, d, pa, pc, pd, nn)
    return m


STYLES["high_top_fade"] = (high_top_fade, "#221B18", "hightop_v2")


# ===========================================================================
# AFRO V2 (2026-12-02, theo anh afro that cua cau thu NBA):
#   - KHOI TRON TO: elip tam y 2.07 (rong 0.76 ngang, cao toi ~2.55), rong hon dau o hai ben, cao han tren dinh
#   - vien GO GHE kieu bong sup lo: hop muot (smooth-max) cua elip + ~70 BUI cau r 0.10-0.15 nho ra 0.025-0.05
#   - o chan toc: khoi cong tron om vao dau (truoc tran ngan, hai ben / gay dai hon), khong co mep dung
#   - texture xoan day (paint_coils) trai theo vong quanh dau
# ===========================================================================
def _ray_ellipsoid(o, d, ctr, rad):
    """khoang cach xa nhat tu o theo d toi mat elip (0 neu khong cat)."""
    ox, oy, oz = ((o[k] - ctr[k]) / rad[k] for k in range(3))
    dx, dy, dz = (d[k] / rad[k] for k in range(3))
    a = dx * dx + dy * dy + dz * dz
    b = 2 * (ox * dx + oy * dy + oz * dz)
    c = ox * ox + oy * oy + oz * oz - 1
    disc = b * b - 4 * a * c
    if disc < 0:
        return 0.0
    return max(0.0, (-b + math.sqrt(disc)) / (2 * a))


def afro(uvf, uvf2=None, ctr=(0.0, 1.92, 0.03), rad=(0.76, 0.62, 0.75), n_tufts=110, k=55.0, seed=13, seg=128, rings=40):
    m = HairMesh()
    rnd = random.Random(seed)
    # bui toc: phan bo deu (Fibonacci) tren phan tren cua elip
    tufts = []
    ga = math.pi * (3 - math.sqrt(5))
    for i in range(n_tufts * 2):
        y = 1 - 2 * (i + 0.5) / (n_tufts * 2)
        if y < -0.45:
            continue
        rr = math.sqrt(1 - y * y)
        d = (rr * math.cos(i * ga), y, rr * math.sin(i * ga))
        re_ = _ray_ellipsoid(ctr, d, ctr, rad)
        r_t = rnd.uniform(0.08, 0.12)
        dist = re_ - r_t + rnd.uniform(0.02, 0.04)
        tufts.append((tuple(ctr[q] + d[q] * dist for q in range(3)), r_t))
    o = HEAD_C

    def cloud(d):
        vals = [_ray_ellipsoid(o, d, ctr, rad)]
        for c, r in tufts:
            vals.append(_ray_ellipsoid(o, d, c, (r, r, r)))
        mx = max(vals)
        return mx + math.log(sum(math.exp(k * (v - mx)) for v in vals)) / k - math.log(1.6) / k

    edge = edge_fn(1.88, 1.62, 1.36, temple=0.05)  # afro phu xuong ngang tai / gay

    def rad_fn(th, phi, t, rh, d):
        fw = max(math.cos(th), 0.0) ** 1.5
        L = lerp(0.38, 0.16, fw)  # doan cong om vao dau: hai ben dai (cong tron, khong thanh vanh nam), truoc tran ngan
        e = _smooth((1 - t) / L) ** 0.7
        fuzz = 0.005 * math.sin(th * 53 + phi * 37) * math.sin(th * 31 - phi * 61) * e
        return rh + 0.006 + max(0.0, cloud(d) - rh - 0.006) * e + fuzz

    uv_c = (lambda a, b: uvf2(b, a)) if uvf2 else uvf  # x texture = vong quanh dau
    dome_style(m, uv_c, edge, rad_fn, seg=seg, rings=rings)
    return m


STYLES["afro"] = (afro, "#2A211C", "afro_v2")


# ===========================================================================
# TAPER CROP V2 (2026-12-02, theo anh "taper + curly top" cua nam da mau / cau thu tre):
#   - dinh: toc XOAN tung lon ro, phong VUA (cao ~0.18 tren dinh dau), nho hon afro nhieu
#   - truoc tran: vai lon xoan ru ra mep tran (khoi lech ve truoc, khong om vao o tran)
#   - hai ben / gay: toc ngan SAT dau (tu om vao vi khoi chi o phan tren)
#   - taper: CHI vien duoi cung (mai toc, gay) nhat ve da; truoc tran mep gon
# ===========================================================================
def paint_taper(img, rect, hair_hex, skin_hex, seed=14):
    """along_x: x = vong quanh dau (0 = tran), y = xoay (0) -> chan toc (1). Toc xoan + taper o vien duoi."""
    paint_coils(img, rect, hair_hex, seed=seed)
    x0, y0, w, h = rect
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    sc = tuple(int(skin_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    edge = tuple(sc[k] * 0.92 + hc[k] * 0.08 for k in range(3))
    px = img.load()
    for xx in range(w):
        a = abs(_wrap_pi(xx / (w - 1) * 2 * math.pi))
        crisp = 1 - _smooth((a - 0.85) / 0.4)
        fl = lerp(0.2, 0.025, crisp)
        for yy in range(h):
            t = yy / (h - 1)
            f = _smooth((t - (1 - fl)) / fl)
            if f <= 0:
                continue
            c0 = px[x0 + xx, y0 + yy]
            col = tuple(min(255, int(lerp(c0[k] / 255, edge[k], f) * 255 + 0.5)) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def taper_crop(uvf, uvf2=None, ctr=(0.0, 2.08, -0.02), rad=(0.615, 0.30, 0.63), n_tufts=85, k=120.0, seed=15, core=0.045,
               seg=128, rings=40):
    m = HairMesh()
    rnd = random.Random(seed)
    tufts = []
    ga = math.pi * (3 - math.sqrt(5))
    for i in range(n_tufts * 2):
        y = 1 - 2 * (i + 0.5) / (n_tufts * 2)
        if y < -0.3:
            continue
        rr = math.sqrt(1 - y * y)
        d = (rr * math.cos(i * ga), y, rr * math.sin(i * ga))
        re_ = _ray_ellipsoid(ctr, d, ctr, rad)
        r_t = rnd.uniform(0.085, 0.12)  # lon xoan TO
        tufts.append((tuple(ctr[q] + d[q] * (re_ - r_t + rnd.uniform(0.03, 0.045)) for q in range(3)), r_t))
    # vai lon xoan ru ra mep tran
    for j in range(6):  # dat tren mat TRON cua dau (dau tru), khong chia ra o goc tran
        a = -0.6 + j * 0.24 + rnd.uniform(-0.04, 0.04)
        r_t = rnd.uniform(0.07, 0.085)
        rr = HEAD_R - 0.03
        tufts.append(((rr * math.sin(a), 1.99 + rnd.uniform(-0.02, 0.02), -rr * math.cos(a)), r_t))
    o = HEAD_C

    rad_core = tuple(r - core for r in rad)  # loi thut vao -> khe giua cac lon SAU

    def cloud(d):
        vals = [_ray_ellipsoid(o, d, ctr, rad_core)]
        for c, r in tufts:
            vals.append(_ray_ellipsoid(o, d, c, (r, r, r)))
        mx = max(vals)
        return mx + math.log(sum(math.exp(k * (v - mx)) for v in vals)) / k - math.log(1.6) / k

    edge = edge_fn(1.92, 1.70, 1.45, temple=0.06)

    def rad_fn(th, phi, t, rh, d):
        fw = max(math.cos(th), 0.0) ** 1.5
        e = _smooth((1 - t) / lerp(0.14, 0.05, fw))
        return rh + 0.008 + max(0.0, cloud(d) - rh - 0.008) * e

    uv_c = (lambda a, b: uvf2(b, a)) if uvf2 else uvf
    dome_style(m, uv_c, edge, rad_fn, seg=seg, rings=rings)
    return m


STYLES["taper_crop"] = (taper_crop, "#241C18", "taper_v2")


# ===========================================================================
# 6 KIEU TOC NGAN DA DUYET (2026-12-02) -> entry cho build_cast.HAIR_V2: (ham dung, mau, painter o 1, painter o 2)
# ===========================================================================
def style_entry(name, skin_hex, color=None, tip=None):
    """name trong STYLES; skin_hex = mau da NPC (fade / da dau pha theo mau da that)."""
    builder, col, kind = STYLES[name]
    col = color or col
    p2 = None
    if kind == "short":
        p1 = lambda img, rect, c: paint_short(img, rect, c, skin_hex, top_skin=0.03, grain=0.1)  # noqa: E731
    elif kind == "caesar_v5":
        p1 = lambda img, rect, c: paint_caesar(img, rect, c, skin_hex)  # noqa: E731
    elif kind == "cornrows_v2":
        p1 = lambda img, rect, c: paint_short(img, rect, c, skin_hex, top_skin=0.8, front_fade=0.06, side_fade=0.2, grain=0.05)  # noqa: E731
        p2 = lambda img, rect, c: paint_braid(img, rect, c)  # noqa: E731
    elif kind == "hightop_v2":
        p1 = lambda img, rect, c: paint_highfade(img, rect, c, skin_hex)  # noqa: E731
        p2 = lambda img, rect, c: paint_coils(img, rect, c)  # noqa: E731
    elif kind == "afro_v2":
        p1 = lambda img, rect, c: paint_highfade(img, rect, c, skin_hex)  # noqa: E731
        p2 = lambda img, rect, c: paint_coils(img, rect, c)  # noqa: E731
    elif kind == "taper_v2":
        p1 = lambda img, rect, c: paint_highfade(img, rect, c, skin_hex)  # noqa: E731
        p2 = lambda img, rect, c: paint_taper(img, rect, c, skin_hex)  # noqa: E731
    elif kind == "anime":
        p1 = lambda img, rect, c: paint_anime(img, rect, c, tip)  # noqa: E731
    elif kind == "mohawk":
        p1 = lambda img, rect, c: paint_mohawk(img, rect, c, skin_hex)  # noqa: E731
    else:
        raise ValueError("kieu toc chua duyet: " + name)
    return (builder, col, p1, p2)


# ===========================================================================
# MOHAWK (2026-12-02, cho NPC Catalog h = "Mohawk"; CHUA duyet): hai ben cao sat (gan mau da), 1 dai mao giua
# tu tran ve dinh sau, cao ~0.15, gai nhe; texture: dai giua toc dam, hai ben da pha it toc.
# ===========================================================================
def paint_mohawk(img, rect, hair_hex, skin_hex, strip=0.17, seed=16):
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    sc = tuple(int(skin_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    shaved = tuple(sc[k] * 0.78 + hc[k] * 0.22 for k in range(3))
    px = img.load()
    for xx in range(w):
        th = xx / (w - 1) * 2 * math.pi
        for yy in range(h):
            t = yy / (h - 1)
            x = abs(math.sin(th)) * t * 1.25
            s = 1 - _smooth((x - strip) / 0.05)
            g = 1 + rnd.uniform(-0.08, 0.08)
            col = tuple(min(255, int(lerp(shaved[k], hc[k], s) * g * 255 + 0.5)) for k in range(3))
            px[x0 + xx, y0 + yy] = col + ((255,) if img.mode == "RGBA" else ())


def mohawk(uvf, uvf2=None, width=0.13, height=0.15):
    m = HairMesh()

    def rad(th, phi, t, rh, d):
        p = add(HEAD_C, mul(d, rh))
        s = 1 - _smooth((abs(p[0]) - width) / 0.05)
        z = p[2]
        H = height * max(0.0, 1 - ((z + 0.05) / 0.72) ** 2) * (0.75 + 0.25 * abs(math.sin(z * 13)))
        return rh + 0.005 + s * H * _smooth((1 - t) / 0.12)
    dome_style(m, uvf, edge_fn(1.93, 1.76, 1.45), rad, seg=96, rings=30)
    return m


STYLES["mohawk"] = (mohawk, "#1B1B1B", "mohawk")


# ===========================================================================
# TOC BUI (ba, Catalog h = "Bun"; CHUA duyet): toc ngan om dau + bui tron sau dinh
# ===========================================================================
def bun(uvf, uvf2=None, k=60.0):
    m = HairMesh()
    c, r = (0.0, 2.17, 0.36), 0.19

    def rad(th, phi, t, rh, d):
        a = rh + 0.012 * _smooth((1 - t) / 0.3) + 0.004
        b = _ray_ellipsoid(HEAD_C, d, c, (r, r, r))
        mx = max(a, b)
        return mx + math.log(math.exp(k * (a - mx)) + math.exp(k * (b - mx))) / k
    dome_style(m, uvf, edge_fn(1.9, 1.7, 1.45, temple=0.04), rad, seg=96, rings=30)
    return m


STYLES["bun"] = (bun, "#BDBDBD", "short")


# ===========================================================================
# TOC ANIME DUNG GAI (2026-12-02, cho nhom Anime / Legend, Catalog h = "Spiky"; CHUA duyet):
#   - 1 khoi lien (luoi theo huong tu tam dau) + cac MANG NHON keo dinh luoi theo huong ngon (vuot ra sau / len),
#     khong phai cac khoi rieng dat len (chu game khong thich "dat may khoi len nhau")
#   - mai: 5 mui nhon ru xuong tran; dinh: 7 mang vuot ra sau-len; sau gay: 6 mang chi xuong; 2 ben: 4 mang
#   - texture: mau toc + soi doc + VONG SANG anime (angel ring) quanh dinh
# ===========================================================================
def paint_anime(img, rect, hair_hex, tip_hex=None, seed=17):
    x0, y0, w, h = rect
    rnd = random.Random(seed)
    hc = tuple(int(hair_hex[i:i + 2], 16) / 255 for i in (1, 3, 5))
    tc = tuple(int(tip_hex[i:i + 2], 16) / 255 for i in (1, 3, 5)) if tip_hex else None
    lines = [rnd.uniform(-0.12, 0.12) for _ in range(w)]
    px = img.load()
    for xx in range(w):
        for yy in range(h):
            t = yy / (h - 1)
            ring = 0.32 * math.exp(-((t - 0.42) / 0.07) ** 2)  # vong sang anime
            k = (0.72 + 0.28 * _smooth(t / 0.3)) * (1 + lines[xx] * 0.5) + ring
            col = [hc[c] * k for c in range(3)]
            if tc:
                f = _smooth((t - 0.75) / 0.25)
                col = [lerp(col[c], tc[c], f) for c in range(3)]
            px[x0 + xx, y0 + yy] = tuple(min(255, int(v * 255 + 0.5)) for v in col) + ((255,) if img.mode == "RGBA" else ())


def _anime_spikes(seed=21):
    """(huong goc, huong ngon, do dai, do rong goc rad). Mui nhon TACH RO (rong nho), chi RA NGOAI, hoi vuot ra sau."""
    rnd = random.Random(seed)
    S = []

    def d_of(th, phi):
        return norm((math.sin(phi) * math.sin(th), math.cos(phi), -math.sin(phi) * math.cos(th)))

    up, back, fwd, down = (0, 1, 0), (0, 0, 1), (0, 0, -1), (0, -1, 0)
    for i in range(6):  # mai: mui nhon chia ra truoc, hoi chuc xuong
        th = -0.75 + i * 0.3 + rnd.uniform(-0.04, 0.04)
        a = d_of(th, 0.92 + rnd.uniform(-0.05, 0.03))
        tip = norm(add(add(mul(a, 0.6), mul(fwd, 0.5)), mul(down, 0.55)))
        S.append((a, tip, rnd.uniform(0.13, 0.18), rnd.uniform(0.24, 0.28)))
    ring = [(0.35, 8, 0.2, 0.26, 0.3), (0.75, 11, 0.17, 0.24, 0.27), (1.15, 10, 0.14, 0.2, 0.26)]
    for phi0, n, l0, l1, wd in ring:  # cac vong mui nhon tren dinh -> sau gay
        for i in range(n):
            th = (i + 0.5 * (phi0 > 0.5)) / n * 2 * math.pi + rnd.uniform(-0.08, 0.08)
            if phi0 > 0.5 and math.cos(th) > 0.55:
                continue  # phia truoc da co mai
            a = d_of(th, phi0 + rnd.uniform(-0.06, 0.06))
            sweep = add(mul(back, 0.45), mul(up, 0.2 if phi0 < 0.5 else -0.25))
            tip = norm(add(mul(a, 0.85), sweep))
            S.append((a, tip, rnd.uniform(l0, l1), wd * rnd.uniform(0.9, 1.1)))
    return S


def anime_spiky(uvf, uvf2=None, seg=160, rings=48, base=0.05, seed=21):
    m = HairMesh()
    spikes = _anime_spikes(seed)
    edge = edge_fn(1.95, 1.76, 1.5, temple=0.03)
    P = [[None] * (seg + 1) for _ in range(rings + 1)]
    D = [[None] * (seg + 1) for _ in range(rings + 1)]
    for i in range(seg + 1):
        th = i / seg * 2 * math.pi
        pe = edge(th if i < seg else 0.0)
        for j in range(rings + 1):
            t = j / rings
            phi = max(pe * t ** 0.9, 1e-3)
            d = norm((math.sin(phi) * math.sin(th), math.cos(phi), -math.sin(phi) * math.cos(th)))
            sp, sn = surface_dir(d, 0.0)
            e = _smooth((1 - t) / 0.18)
            p = add(sp, mul(sn, 0.004 + base * e))
            for a, tip, L, wd in spikes:
                ang = math.acos(max(-1.0, min(1.0, dot(d, a))))
                if ang < wd:
                    wgt = (1 - ang / wd) ** 2.2
                    p = add(p, mul(tip, L * wgt))
            P[j][i], D[j][i] = p, sn
    for j in range(rings + 1):
        P[j][seg], D[j][seg] = P[j][0], D[j][0]
    N = [[None] * (seg + 1) for _ in range(rings + 1)]
    for j in range(rings + 1):
        for i in range(seg + 1):
            im, ip = (i - 1) % seg, (i + 1) % seg
            jm, jp = max(j - 1, 0), min(j + 1, rings)
            g = norm(cross(sub(P[j][ip], P[j][im]), sub(P[jp][i], P[jm][i])))
            if dot(g, D[j][i]) < 0:
                g = mul(g, -1)
            N[j][i] = norm(add(mul(g, 0.8), mul(D[j][i], 0.2)))
    V = [[m.vert(P[j][i], N[j][i], uvf(i / seg, j / rings)) for i in range(seg + 1)] for j in range(rings + 1)]
    for j in range(rings):
        for i in range(seg):
            m.tri(V[j][i], V[j][i + 1], V[j + 1][i + 1])
            m.tri(V[j][i], V[j + 1][i + 1], V[j + 1][i])
    return m


STYLES["anime_spiky"] = (anime_spiky, "#3C8CFF", "anime")
