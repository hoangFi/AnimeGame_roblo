"""Mesh phu cho phan dien Dragon Ball (lane 01, 2026-12-11), goi tu anime_r6_build.py khi CFG['gear']['module'] == 'villain_db_gear'.
 - horns   (Ginyo):   2 sung den cong tu dinh dau
 - crest   (Sello):   mu tim tren dinh + vanh xanh quanh tran (chu V o giua) + 2 vay nhon chia len hai ben, cham den
 - antenna (MajinBo): 1 rau hong tu dinh dau cong ra sau, dau tron
Toa do R6 Blender: truoc = -Y, dau x/y +-0.6, z 1.9..3.1, +X = ben TRAI nhan vat. Tat ca gan xuong Head.
"""
import math
from mathutils import Vector
from jinwu_shadow_gear import Builder


def bez(ps, t):
    a, b, c, d = ps
    u = 1 - t
    return a * u ** 3 + b * 3 * u * u * t + c * 3 * u * t * t + d * t ** 3


def tube(ctrl, r0, r1, nr=12, ns=16, cap=True):
    """Ong cong theo 1 doan bezier 4 diem, ban kinh r0 -> r1, bit 2 dau."""
    ps = [Vector(p) for p in ctrl]
    pts = [bez(ps, i / ns) for i in range(ns + 1)]
    verts, faces = [], []
    # khung truot lien tuc (parallel transport): truoc day doi truc tham chieu giua chung -> vong xoay dot ngot, ong bi gay (MajinBo 12-11)
    t0 = (pts[1] - pts[0]).normalized()
    a = (Vector((0, 0, 1)) if abs(t0.z) < .9 else Vector((1, 0, 0))).cross(t0).normalized()
    prev_t = t0
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, ns)] - pts[max(i - 1, 0)]).normalized()
        a = (a - t * a.dot(t)).normalized()  # chieu a len mat phang vuong goc t moi
        prev_t = t
        b = t.cross(a)
        r = r0 + (r1 - r0) * (i / ns)
        for j in range(nr):
            ang = math.tau * j / nr
            verts.append(tuple(p + (a * math.cos(ang) + b * math.sin(ang)) * r))
    for i in range(ns):
        for j in range(nr):
            faces.append((i * nr + j, i * nr + (j + 1) % nr, (i + 1) * nr + (j + 1) % nr, (i + 1) * nr + j))
    if cap:
        c0 = len(verts); verts.append(tuple(pts[0]))
        c1 = len(verts); verts.append(tuple(pts[-1] + (pts[-1] - pts[-2]).normalized() * r1 * .6))
        for j in range(nr):
            faces.append((c0, (j + 1) % nr, j))
            faces.append((c1, ns * nr + j, ns * nr + (j + 1) % nr))
    return verts, faces


def ellipsoid(c, r, nu=16, nv=8, top_only=False):
    verts, faces = [], []
    rows = list(range(0, (nv // 2 if top_only else nv) + 1))
    for i in rows:
        th = math.pi * i / nv  # 0 = dinh
        for j in range(nu):
            ph = math.tau * j / nu
            verts.append((c[0] + r[0] * math.sin(th) * math.cos(ph), c[1] + r[1] * math.sin(th) * math.sin(ph), c[2] + r[2] * math.cos(th)))
    n = len(rows)
    for i in range(n - 1):
        for j in range(nu):
            faces.append((i * nu + j, i * nu + (j + 1) % nu, (i + 1) * nu + (j + 1) % nu, (i + 1) * nu + j))
    return verts, faces


def prism(poly, d0, d1, axis):
    """Lang tru: da giac poly (danh sach Vector) day theo axis tu d0 -> d1."""
    n = len(poly)
    verts = [tuple(p + axis * d0) for p in poly] + [tuple(p + axis * d1) for p in poly]
    faces = [tuple(range(n))[::-1], tuple(range(n, 2 * n))]
    for i in range(n):
        faces.append((i, (i + 1) % n, n + (i + 1) % n, n + i))
    return verts, faces


def horns(B, spec):
    for s in (1, -1):
        ctrl = [(s * .3, .02, 2.98), (s * .78, .0, 3.12), (s * .88, -.02, 3.55), (s * .6, -.06, 3.78)]
        v, f = tube(ctrl, spec.get('r0', .21), .03, nr=12, ns=16)
        B.add(v, f, 'horn', 'Head')


def crest(B, spec):
    v, f = ellipsoid((0, .02, 2.98), (.5, .5, .2), top_only=True)
    B.add(v, f, 'cap', 'Head')
    # vanh xanh: 4 mat phang quanh dau (truoc co chu V xuong giua tran)
    t = .07
    front = [Vector((x, -.6, z)) for x, z in ((-.64, 2.78), (-.2, 2.78), (0, 2.6), (.2, 2.78), (.64, 2.78), (.64, 3.0), (-.64, 3.0))]
    v, f = prism(front, 0, -t, Vector((0, 1, 0)))
    B.add(v, f, 'crest', 'Head', bevel=.015)
    back = [Vector((x, .6, z)) for x, z in ((-.64, 2.78), (.64, 2.78), (.64, 3.0), (-.64, 3.0))]
    v, f = prism(back, 0, t, Vector((0, 1, 0)))
    B.add(v, f, 'crest', 'Head', bevel=.015)
    for s in (1, -1):
        side = [Vector((s * .6, y, z)) for y, z in ((-.64, 2.78), (.64, 2.78), (.64, 3.0), (-.64, 3.0))]
        v, f = prism(side, 0, s * t, Vector((1, 0, 0)))
        B.add(v, f, 'crest', 'Head', bevel=.015)
        # vay nhon: tam ngang nghieng len ra ngoai, chan doc theo canh tren hai ben dau
        fin = [Vector((s * .5, -.6, 2.9)), Vector((s * .62, -.6, 3.02)), Vector((s * .98, -.16, 3.55)),
               Vector((s * .62, .42, 3.02)), Vector((s * .5, .42, 2.9))]
        v, f = prism(fin, -.06, .06, Vector((s * -.55, 0, .83)).normalized())
        B.add(v, f, 'crest', 'Head', bevel=.02)
        for (y, z, r) in ((-.22, 3.22, .065), (-.05, 3.12, .05), (.14, 3.06, .04), (-.16, 3.36, .04)):
            x = s * (.6 + (z - 2.95) * .66)
            sv, sf = ellipsoid((x - s * .045, y - .03, z), (r * .5, r, r), nu=10, nv=6)
            B.add(sv, sf, 'spot', 'Head')


def blade_pts(s, z0=2.3):
    """Duong vien luoi mao Sello v2 (y, z) - chan om hai ben dau, vuot cao nhon len tren hoi ra sau."""
    return [(-.5, z0), (-.62, 2.75), (-.52, 3.25), (-.32, 3.75), (-.12, 4.2), (.02, 4.5),
            (.2, 4.1), (.42, 3.55), (.6, 3.0), (.62, z0)]


def blade_x(s, z, out=0.0, y=0.0):
    # nghieng ra ngoai theo chieu cao + canh truoc loe ra -> nhin thang van thay ban rong cua luoi
    return s * (.61 + max(z - 2.9, 0) * .3 + max(-y, 0) * .38 + out)


def cellcrest(B, spec):
    """Sello v2 (2026-12-11, owner: 'nhin ki, ko ngau'): mu toi + 2 luoi mao xanh cao vut om 2 ben mat, cham den day,
    gan tran chu V xanh. Thay cho crest v1."""
    v, f = ellipsoid((0, .03, 3.0), (.57, .57, .26), top_only=True)
    B.add(v, f, 'cap', 'Head')
    th = .09
    for s in (1, -1):
        pts = blade_pts(s)
        n = len(pts)
        verts = [(blade_x(s, z, 0, y), y, z) for y, z in pts] + [(blade_x(s, z, th, y), y, z) for y, z in pts]
        faces = [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
        B.add(verts, faces, 'crest', 'Head', bevel=.025)
        # vien den mong o canh truoc-trong cua luoi (cho net, doc ro hinh)
        rim = [(-.5, 2.3), (-.62, 2.75), (-.52, 3.25), (-.32, 3.75), (-.12, 4.2), (.02, 4.5),
               (-.05, 4.25), (-.25, 3.75), (-.44, 3.25), (-.53, 2.75), (-.43, 2.3)]
        m = len(rim)
        rv = [(blade_x(s, z, th + .012, y), y, z) for y, z in rim] + [(blade_x(s, z, th + .03, y), y, z) for y, z in rim]
        rf = [tuple(range(m)), tuple(range(m, 2 * m))[::-1]] + [(i, m + i, m + (i + 1) % m, (i + 1) % m) for i in range(m)]
        B.add(rv, rf, 'rim', 'Head')
        # cham den mat ngoai
        for (y, z, r) in ((-.3, 2.6, .07), (.1, 2.75, .06), (.4, 2.6, .05), (-.25, 3.1, .055), (.15, 3.25, .07), (.38, 3.05, .045),
                          (-.18, 3.55, .05), (.1, 3.7, .045), (-.05, 4.0, .04), (.25, 3.5, .04), (-.42, 2.95, .04), (.0, 3.0, .04)):
            x = blade_x(s, z, th + .01, y)
            sv, sf = ellipsoid((x, y, z), (r * .35, r, r * 1.15), nu=10, nv=6)
            B.add(sv, sf, 'spot', 'Head')
    # gan tran: tam xanh chu V tren tran noi 2 luoi
    front = [Vector((x, -.6, z)) for x, z in ((-.6, 2.86), (-.14, 2.86), (0, 2.66), (.14, 2.86), (.6, 2.86), (.6, 3.08), (0, 3.16), (-.6, 3.08))]
    v, f = prism(front, 0, -.07, Vector((0, 1, 0)))
    B.add(v, f, 'crest', 'Head', bevel=.015)


def wings(B, spec):
    """Canh den dai nhu ao choang sau lung (gan than tren, R15 -> UpperTorso)."""
    for s in (1, -1):
        out = [(.12, 1.85), (.9, 1.95), (1.22, .6), (1.18, -.6), (.95, -1.45), (.62, -.75), (.4, -1.1), (.18, .2)]
        n = len(out)
        yv = lambda z: .53 + (1.9 - z) * .1  # noqa: E731 - xoe ra sau o phan duoi
        verts = [(s * x, yv(z), z) for x, z in out] + [(s * x, yv(z) + .05, z) for x, z in out]
        faces = [tuple(range(n)), tuple(range(n, 2 * n))[::-1]] + [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
        B.add(verts, faces, 'wing', 'Torso', bevel=.012)
        # gan canh (mau tim than) cho canh co chieu sau
        for (x0, z0, x1, z1) in ((.3, 1.8, .9, -.9), (.6, 1.85, 1.1, -.2)):
            rib = [(s * x0, yv(z0) + .052, z0), (s * x1, yv(z1) + .052, z1), (s * (x1 + .04), yv(z1) + .07, z1), (s * (x0 + .04), yv(z0) + .07, z0)]
            B.add(rib + [(p[0], p[1] - .015, p[2]) for p in rib], [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)], 'rib', 'Torso')


def antenna(B, spec):
    ctrl = [(0, .05, 3.05), (0, .12, 3.62), (0, .62, 3.82), (0, .72, 3.48)]
    v, f = tube(ctrl, .14, .075, nr=12, ns=18, cap=False)
    B.add(v, f, 'antenna', 'Head')
    v, f = ellipsoid((0, .74, 3.42), (.15, .15, .15), nu=14, nv=8)
    B.add(v, f, 'tip', 'Head')


PARTS = {'horns': (horns, ['horn'], {'horn': (.07, .06, .08)}),
         'crest': (crest, ['cap', 'crest', 'spot'], {'cap': (.36, .12, .36), 'crest': (.52, .74, .28), 'spot': (.05, .06, .04)}),
         'cellcrest': (cellcrest, ['cap', 'crest', 'rim', 'spot'], {'cap': (.06, .05, .08), 'crest': (.5, .78, .2), 'rim': (.04, .04, .05), 'spot': (.04, .05, .03)}),
         'wings': (wings, ['wing', 'rib'], {'wing': (.035, .03, .05), 'rib': (.12, .07, .16)}),
         'antenna': (antenna, ['antenna', 'tip'], {'antenna': (.95, .58, .74), 'tip': (.99, .78, .86)})}


def build_gear(rig, spec, key, mat_fn):
    out = {}
    for part, (fn, mats, cols) in PARTS.items():
        if part not in spec:
            continue
        B = Builder(mats)
        fn(B, spec[part] if isinstance(spec[part], dict) else {})
        out[part.capitalize()] = B.finish(key + '_' + part.capitalize(), rig, mat_fn, dict(cols, **spec.get('colors', {})),
                                          smooth=tuple(m for m in mats if m not in ('crest', 'rim', 'wing', 'rib')))
    return out
