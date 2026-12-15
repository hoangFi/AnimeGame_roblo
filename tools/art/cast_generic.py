"""
Dung NPC tu dong tu Catalog (src/ReplicatedStorage/Shared/Config/Catalog.lua) bang cung he thong voi 6 nhan vat mau:
  - quan ao: ao dau + quan short theo mau Catalog (j ao, t vien, n so, s quan, sh giay, wb bang co tay, a phu kien ao)
  - mat: 3 bieu cam (default theo f trong Catalog / Determined / Hype), moi NPC khac nhau (seed theo id)
  - toc: 6 kieu da duyet (hair_locks.STYLES) theo h trong Catalog, mau hc
  - phu kien dau / than: Cap, Beanie, Headband, Hood, Chain, Towel, Armband, Beard, VarsityJacket
Goi tu build_cast.py (CAST duoc bo sung cac key "b<id>"). Chay rieng: python tools/art/cast_generic.py -> in danh sach.
"""
import math
import os
import random
import re
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_textures as T  # noqa: E402
from PIL import ImageDraw  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CATALOG = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "Config", "Catalog.lua")

# h trong Catalog -> kieu toc da duyet (hair_locks.STYLES); None = troc / khong toc
HAIR_MAP = {"Buzz": "buzz_cut", "Flat": "caesar", "Spiky": "taper_crop", "Afro": "afro", "Braids": "cornrows",
            "Mohawk": "mohawk", "Bun": "bun"}
# Ten doi (mat truoc ao): doi tu dat, KHONG dung ten doi NBA / WNBA that. Ten that (mat sau ao) theo tung NPC.
TEAMS = ["VIPERS", "COBRAS", "FALCONS", "TIGERS", "DRAGONS", "TITANS", "SPARTANS", "KNIGHTS", "PIRATES", "BOLTS",
         "FLAMES", "RHINOS", "STALLIONS", "GATORS", "OWLS", "BEARS", "BULLDOGS", "MUSTANGS", "JAGUARS", "RAVENS",
         "COUGARS", "ORCAS", "YETIS", "PANTHERS", "EAGLES", "LIONS", "SHARKS", "BISONS", "SCORPIONS", "MAMBAS"]
BACK_NAMES = {
    "002": "BILLY", "003": "SAM", "004": "JOE", "005": "MILES", "006": "FRED", "007": "STEVE", "008": "JAYDEN",
    "009": "WILL", "010": "DARIUS", "011": "LEO", "012": "WALLACE", "013": "RICKY", "014": "MARCUS", "015": "ROLAND",
    "016": "NOAH", "017": "JALEN", "018": "ANDRE", "019": "TYLER", "020": "CHRIS", "021": "BRUNO", "022": "EVAN",
    "023": "THEO", "024": "MALIK", "025": "SKYLER", "026": "LUCAS", "027": "ROCKY", "028": "VICTOR", "029": "JAMAL",
    "030": "WESLEY", "031": "MAX", "032": "FELIX", "033": "DANTE", "035": "GRANT", "036": "SILAS", "038": "DAN",
    "039": "OLIVER", "040": "JIM", "041": "FRANK", "042": "BEN", "043": "PETE", "044": "TOM", "045": "BETTY",
    "046": "GORDON", "047": "CARL", "048": "OSCAR", "049": "MORGAN", "050": "BLAZE", "065": "HARU", "066": "KENZO",
    "067": "RENJI", "068": "SORA", "069": "AKITO", "070": "KAIRO", "071": "ZERO", "072": "YUKI", "073": "HIRO",
    "074": "REI", "075": "RAIZEN", "076": "RAIKO", "092": "NOVA", "095": "FROST", "096": "STORM", "097": "INFERNO",
    "098": "GRAVITY",
}


# NPC co tuy chinh rieng (ten doi, ong quan, tat) - ap vao ban ghi Catalog khi doc
REC_OVERRIDES = {"051": {"team": "WADDLERS", "back": "WADDLE", "short_len": 0.2, "sock_h": 0.0, "word": "#F07818"},
                 "053": {"team": "RUMBLE", "back": "ROCKO", "short_len": 0.3, "sock_h": 0.24, "sock_stripe": "#B3242F"}}


def team_for(rec):
    """ten doi theo id (xoay vong danh sach, 2 NPC lien ke khong trung doi); rec["team"] de dat rieng."""
    if rec.get("team"):
        return rec["team"]
    return TEAMS[(int(rec["id"]) * 7) % len(TEAMS)]


GROUP_WORD = {"S": "STREET", "B": "HOOPS", "E": "WORK", "G": "HERO", "N": "LEGEND", "X": "CYBER"}


def parse_catalog():
    """-> list dict: id, name, group, rarity, body, head, v (dict), has_look."""
    s = open(CATALOG, encoding="utf-8").read()
    out = []
    for m in re.finditer(r'\{ id = "(\d+)", name = "([^"]+)", group = (\w+), rarity = "(\w+)", anim = "\w+", body = "(\w+)"'
                         r'(?:, head = "(\w+)")?[^\n]*\n\s*v = \{([^\n]*)\}', s):
        vid, name, group, rarity, body, head, vs = m.groups()
        v = {}
        for k, val in re.findall(r'(\w+) = ("[^"]*"|\{[^}]*\}|true|false|-?\d+)', vs):
            if val.startswith('"'):
                v[k] = val[1:-1]
            elif val.startswith("{"):
                v[k] = re.findall(r'"([^"]*)"', val)
            elif val in ("true", "false"):
                v[k] = val == "true"
            else:
                v[k] = int(val)
        tail = s[m.end():m.end() + 400]
        nxt = tail.find("{ id =")
        out.append(dict({"id": vid, "name": name, "group": group, "rarity": rarity, "body": body, "head": head or "Human", "v": v,
                         "has_look": "look =" in (tail[:nxt] if nxt >= 0 else tail)}, **REC_OVERRIDES.get(vid, {})))
    return out


def key_for(rec):
    return "b" + rec["id"]


def cast_entry(rec):
    """-> dict cho build_cast.CAST (key b<id>)."""
    v = rec["v"]
    n = int(rec["id"])
    e = {"id": rec["id"], "name": rec["name"], "skin": v["k"], "gen": rec}
    hair = HAIR_MAP.get(v.get("h"))
    anime = rec["group"] in ("G", "N", "X")
    hc = v.get("hc", "#1B1B1B")
    if anime and v.get("h") in ("Spiky", "Crystal"):  # toc anime dung gai (mau tu "blue hair for blue individuals", CC-BY)
        e["hair_mesh"] = {"json": "assets/hair_refs/_fit/anime_spiky.json", "color": hc, "uv_rect": (0.0, 0.0, 1.0, 1.0)}
        hair = None
    elif v.get("h") == "SideSwept":  # toc re ngoi: Roblox-Bacon-Hair (CC-BY) doi mau, le/chan lat ben
        e["hair_mesh"] = {"json": "assets/hair_refs/_fit/%s.json" % ("rookie_bacon" if n % 2 else "bacon_mirror"),
                          "tex": "assets/hair_refs/_fit/bacon_raw_tex.png", "tint": hc, "uv_rect": (0.75, 0.5, 1.0, 1.0)}
        hair = None
    if hair:
        e["hair"] = hair
        e["hair_color"] = hc
    e["head"] = "round" if hair == "cornrows" or (n % 2 == 0 and "hair_mesh" not in e) else "square"
    if rec["head"] in ANIMALS:
        e.pop("hair", None)
        e.pop("hair_mesh", None)
        e["head"] = "round" if rec["head"] in ROUND_HEAD_ANIMALS else "square"
        e["animal"] = rec["head"]
        if rec["head"] == "Gorilla":
            e["skin"] = "#34363B"  # long khi dot (GPT V3)
    return e


# ---------------------------------------------------------------------------
# Quan ao
# ---------------------------------------------------------------------------
def _limb_band(img, region, y0, y1, color):
    d = ImageDraw.Draw(img)
    for face in ("F", "B", "L", "R"):
        x, y, w, h = region[face]
        d.rectangle([x, y + y0 * h, x + w - 1, y + y1 * h], fill=color)


def clothing_generic(rec):
    v = rec["v"]
    acc = v.get("a") or []
    ac = T.hexc(v.get("ac", v["t"]))
    back = rec.get("back") or BACK_NAMES.get(rec["id"], rec["name"].upper().split()[-1])[:10]
    shirt = T.jersey_shirt("_tmp_shirt.png", v["j"], v["t"], v["n"], back, wrist=v.get("wb"), wrist_side="R",
                           front_word=team_for(rec), word_color=rec.get("word"))
    pants = T.shorts_pants("_tmp_pants.png", v["s"], v["t"], skin_socks=(v.get("so", "#FFFFFF") if rec.get("sock_h", 0.12) > 0 else None), sock_height=rec.get("sock_h", 0.12),
                           short_len=rec.get("short_len", 0.5), sock_stripe=rec.get("sock_stripe"),
                           shoe=v["sh"], sole="#FFFFFF" if v["sh"].upper() not in ("#FFFFFF", "#FAFAFA", "#ECEFF1") else "#BDBDBD")
    shirt = shirt.convert("RGBA")
    if "VarsityJacket" in acc:  # ao khoac: tay dai mau ac, co tay vien t
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _limb_band(shirt, region, 0.0, 0.78, ac)
            _limb_band(shirt, region, 0.72, 0.8, T.hexc(v["t"]))
            d = ImageDraw.Draw(shirt)
            x, y, w, h = region["U"]
            d.rectangle([x, y, x + w - 1, y + h - 1], fill=ac)
    if "Armband" in acc:
        _limb_band(shirt, T.LEFT_LIMB, 0.14, 0.24, ac)
    return outfit_generic(rec, shirt, pants.convert("RGBA"))


# ---------------------------------------------------------------------------
# Mat (3 bieu cam, moi NPC 1 bo so rieng)
# ---------------------------------------------------------------------------
def _dark(hexs, k=0.55):
    c = T.hexc(hexs)
    return (int(c[0] * k), int(c[1] * k), int(c[2] * k), 255)


def _lum(hexs):
    c = T.hexc(hexs)
    return (0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]) / 255


def faces_generic(save, skin_rgba, rec):
    if rec.get("head") == "Gorilla":
        return faces_gorilla(save, rec)
    v = rec["v"]
    rnd = random.Random(int(rec["id"]) * 7919)
    cfg = ANIMAL_FACE.get(rec.get("head", "Human"), {})
    _save = save

    def save(c, name):  # ve them chi tiet dau thu (mui, rau...) truoc khi luu
        if cfg.get("post"):
            cfg["post"](c, my, skin_rgba, v)
        _save(c, name)

    def OM(c, x, y, w, h, **kw):
        if not cfg.get("no_mouth"):
            T.open_mouth(c, x, y + cfg.get("mouth_dy", 0), w * cfg.get("mouth_w", 1), h * (0.7 if cfg.get("mouth_w", 1) < 0.6 else 1), **kw)

    def AMo(c, x, y, w, d, **kw):
        if not cfg.get("no_mouth"):
            T.arc_mouth(c, x, y + cfg.get("mouth_dy", 0), w * cfg.get("mouth_w", 1), d, **kw)
    f = v.get("f", "Smile")
    sp = rnd.uniform(108, 126) / 2  # nua khoang cach 2 mat
    ey = rnd.uniform(228, 244)
    ew, eh = rnd.uniform(36, 46), rnd.uniform(48, 62)
    bw = rnd.uniform(11, 17)
    hc = v.get("hc", "#1B1B1B")
    bcol = T.hexc(hc) if _lum(hc) < 0.35 else _dark(hc, 0.6)
    my = rnd.uniform(308, 322)
    mw = rnd.uniform(64, 96)
    L, R = 256 - sp, 256 + sp
    freckles = _lum(v["k"]) > 0.6 and rnd.random() < 0.35
    acc = v.get("a") or []
    eyecol = T.hexc(v["eye"]) if v.get("eye") else None

    def extras(c):
        if cfg.get("pre"):
            cfg["pre"](c, L, R, ey, my, v)
        if freckles:
            for cx in (L - 6, R + 6):
                for i in range(5):
                    c.ellipse(cx - 22 + i * 10, my - 30 + (i % 2) * 8, cx - 18 + i * 10, my - 26 + (i % 2) * 8, (150, 90, 60, 170))
        if "Beard" in acc:
            bc = T.hexc(v.get("ac", hc))
            pts = [(150, 286), (176, 360), (214, 410), (256, 424), (298, 410), (336, 360), (362, 286), (340, 300), (318, 352),
                   (290, 376), (256, 382), (222, 376), (194, 352), (172, 300)]
            c.poly(pts, bc[:3] + (235,))
            c.poly([(206, my - 16), (306, my - 16), (300, my - 4), (212, my - 4)], bc[:3] + (235,))  # ria

    def eyes(c, kind, dy=0):
        for cx, side in ((L, -1), (R, 1)):
            if kind == "open":
                T.eye(c, cx, ey + dy, w=ew, h=eh)
            elif kind == "narrow":
                T.eye(c, cx, ey + dy, w=ew, h=eh * 0.62)
            elif kind == "lid":  # lim dim (Cool / Smug)
                T.eye(c, cx, ey + dy, w=ew, h=eh * 0.8)
                c.poly([(cx - ew / 2 - 4, ey + dy - eh / 2 - 6), (cx + ew / 2 + 4, ey + dy - eh / 2 - 6), (cx + ew / 2 + 4, ey + dy - 2),
                        (cx - ew / 2 - 4, ey + dy - 2)], skin_rgba)
                c.line([(cx - ew / 2, ey + dy - 2), (cx + ew / 2, ey + dy - 2)], T.INK, 7)
            elif kind == "happy":
                T.closed_eye(c, cx, ey + dy + 4, w=ew + 6)
            if eyecol and kind != "happy":
                c.ellipse(cx - ew * 0.22, ey + dy - ew * 0.1, cx + ew * 0.22, ey + dy + ew * 0.34, eyecol)

    def brows(c, mode):
        y = ey - eh / 2 - 22
        for cx, side in ((L, -1), (R, 1)):
            x0, x1 = (cx - 34, cx + 32) if side < 0 else (cx - 32, cx + 34)
            if mode == "calm":
                T.brow(c, x0, y, x1, y, width=bw, color=bcol, bend=6)
            elif mode == "angry":  # chum vao giua
                inner, outer = (x1, x0) if side < 0 else (x0, x1)
                T.brow(c, outer, y - 8, inner, y + 12, width=bw + 2, color=bcol)
            elif mode == "up":
                T.brow(c, x0, y - 8, x1, y - 8, width=bw, color=bcol, bend=10)
            elif mode == "smug":
                if side < 0:
                    T.brow(c, x0, y + 2, x1, y + 4, width=bw, color=bcol, bend=2)
                else:
                    T.brow(c, x0, y - 6, x1, y - 16, width=bw, color=bcol, bend=12)

    # --- default theo Catalog f ---
    c = T.face_canvas()
    extras(c)
    if f == "Grin":
        eyes(c, "open")
        brows(c, "up")
        OM(c, 256, my - 8, mw + 24, 34)
    elif f == "Determined":
        eyes(c, "narrow")
        brows(c, "angry")
        AMo(c, 256, my, mw * 0.7, 2)
    elif f == "Smug":
        eyes(c, "lid")
        brows(c, "smug")
        AMo(c, 266, my, mw * 0.85, 12, tilt=-16)
    elif f == "Fierce":
        eyes(c, "narrow")
        brows(c, "angry")
        OM(c, 256, my - 6, mw * 0.8, 22)
    elif f == "Cool":
        eyes(c, "lid")
        brows(c, "calm")
        AMo(c, 262, my, mw * 0.7, 6, tilt=-8)
    else:  # Smile / khac
        eyes(c, "open")
        brows(c, "calm")
        AMo(c, 256, my, mw, 16, tilt=rnd.uniform(-10, 10))
    save(c, "default")
    # --- Determined ---
    c = T.face_canvas()
    extras(c)
    eyes(c, "narrow", 4)
    brows(c, "angry")
    AMo(c, 256, my + 2, mw * 0.65, 1)
    save(c, "Determined")
    # --- Hype ---
    c = T.face_canvas()
    extras(c)
    eyes(c, "happy")
    brows(c, "up")
    OM(c, 256, my - 14, mw + 30, 60)
    if _lum(v["k"]) > 0.45:
        T.blush(c, L - 36, my - 24)
        T.blush(c, R + 36, my - 24)
    save(c, "Hype")


# ---------------------------------------------------------------------------
# Phu kien (toa do dau: tam dau = 0, -Z = mat truoc; build_cast cong HEAD_C)
# ---------------------------------------------------------------------------
def dome(MM, cy, R, h, n=2.6, seg=40, rings=10, Rz=None):
    """Chom mu (mo o day) quanh truc y, day o y = cy, cao h, mat cat sieu-elip mu n."""
    Rz = Rz or R
    sm = MM.Mesh()
    grid = []
    for j in range(rings + 1):
        t = j / rings
        r = (1 - t ** n) ** (1 / n)
        row = [sm.add((math.sin(i / seg * 2 * math.pi) * R * r, cy + h * t, -math.cos(i / seg * 2 * math.pi) * Rz * r))
               for i in range(seg)]
        grid.append(row)
    for j in range(rings):
        for i in range(seg):
            sm.quad(grid[j][i], grid[j][(i + 1) % seg], grid[j + 1][(i + 1) % seg], grid[j + 1][i])
    sm.orient_outward(lambda p: (0.0, cy, 0.0))
    return sm


def head_acc_generic(rec, B, MM):
    """-> list (simple_mesh, hex, double) toa do dau (chua cong HEAD_C)."""
    v = rec["v"]
    acc = v.get("a") or []
    ac = v.get("ac", v["t"])
    out = []
    if "Cap" in acc:
        out.append((dome(MM, 0.27, 0.665, 0.42), ac, False))
        brim = B.shell(lambda u, w: (math.sin(-1.15 + 2.3 * u) * (0.66 + 0.34 * w), 0.27 - 0.05 * w,
                                     -math.cos(-1.15 + 2.3 * u) * (0.66 + 0.34 * w)), 16, 2)
        out.append((brim, ac, True))
    if "Beanie" in acc:
        out.append((dome(MM, 0.24, 0.66, 0.5, n=2.3), ac, False))
        out.append((B.torus((0, 0.27, 0), 0.665, 0.06, seg=48, ring=8), ac, False))
    if "Headband" in acc:
        R = 0.62 if v.get("h") != "Afro" else 0.63
        out.append((B.torus((0, 0.33, 0), R, 0.045, seg=48, ring=8), ac, False))
    if "Hood" in acc:
        def hood(u, w):
            a = u * 2 * math.pi
            if w < 0.32:
                ph = w / 0.32 * math.pi / 2
                rr = 0.74 * math.sin(ph)
                y = 0.42 + 0.4 * math.cos(ph)
            else:
                t = (w - 0.32) / 0.68
                rr = 0.74 + 0.16 * t ** 1.3
                y = 0.42 - 1.0 * t
            return (math.sin(a) * rr, y, -math.cos(a) * rr)
        sm = MM.Mesh()
        nu, nv = 40, 12
        grid = [[sm.add(hood(i / nu, j / nv)) for j in range(nv + 1)] for i in range(nu + 1)]
        for i in range(nu):
            a = (i + 0.5) / nu * 2 * math.pi
            for j in range(nv):
                w = (j + 0.5) / nv
                if math.cos(a) > 0.6 and 0.22 < w:
                    continue  # ho mat
                sm.quad(grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1])
        out.append((sm, ac, True))
    return out + head_acc_more(rec, B, MM) + head_animal(rec, B, MM)


def torso_acc_generic(rec, B, MM):
    """-> list (simple_mesh, hex, double, part) toa do HRP."""
    v = rec["v"]
    acc = v.get("a") or []
    ac = v.get("ac", "#CFD8DC")
    out = []
    if "Chain" in acc:
        pts = []
        for i in range(15):  # nua sau: vong qua vai sau gay
            a = math.pi * (0.5 + i / 14)
            pts.append((0.34 * math.sin(a), 1.03, -0.22 * math.cos(a)))
        for i in range(17):  # nua truoc: chu U tren nguc
            t = i / 16
            x = -0.34 + 0.68 * t
            y = 1.03 - 0.42 * math.sin(math.pi * t) ** 0.8
            z = -0.53 if y < 1.0 else -0.4
            pts.append((x, y, z))
        for p in pts:
            out.append((B.ellipsoid(p, (0.035, 0.035, 0.035), seg=6, rings=4), ac, False, "UpperTorso"))
        out.append((B.ellipsoid((0, 0.56, -0.55), (0.075, 0.09, 0.03), seg=10, rings=6), ac, False, "UpperTorso"))
    if "Towel" in acc:
        tc = v.get("ac", "#FAFAFA")
        out.append((B.ellipsoid((-0.55, 1.03, 0.0), (0.26, 0.05, 0.5), seg=12, rings=6), tc, False, "UpperTorso"))
        out.append((B.ellipsoid((-0.55, 0.7, -0.53), (0.2, 0.34, 0.03), seg=12, rings=6), tc, False, "UpperTorso"))
        out.append((B.ellipsoid((-0.55, 0.7, 0.53), (0.2, 0.34, 0.03), seg=12, rings=6), tc, False, "UpperTorso"))
    return out + torso_acc_more(rec, B, MM) + torso_animal(rec, B, MM)


# ===========================================================================
# DOT 2 (2026-12-02): trang phuc + phu kien cho nhom Basketball Stars (B) va Everyday (E)
# ===========================================================================
def _fill(img, rect, color, y0=0.0, y1=1.0, x0=0.0, x1=1.0):
    d = ImageDraw.Draw(img)
    x, y, w, h = rect
    d.rectangle([x + x0 * w, y + y0 * h, x + x1 * w - 1, y + y1 * h - 1], fill=color)


def _limbs(img, region, color, y0=0.0, y1=1.0, top=True):
    for face in ("F", "B", "L", "R"):
        _fill(img, region[face], color, y0, y1)
    if top:
        _fill(img, region["U"], color)


def _torso(img, color, faces=("F", "B", "L", "R", "U"), y0=0.0, y1=1.0):
    for face in faces:
        _fill(img, T.TORSO[face], color, y0, y1)


def _shirt_base(img, col, trim, sleeves):
    """ao thuong (khong phai ao dau): than kin mau col, tay ao dai sleeves (0..0.85), co ao trim."""
    _torso(img, col)
    for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
        _limbs(img, region, col, 0.0, sleeves)
    d = ImageDraw.Draw(img)
    x, y, w, h = T.TORSO["F"]
    d.polygon([(x + 36, y), (x + 64, y + 24), (x + 92, y), (x + 80, y), (x + 64, y + 14), (x + 48, y)], fill=trim)


def _buttons(img, color, n=5):
    d = ImageDraw.Draw(img)
    x, y, w, h = T.TORSO["F"]
    d.line([(x + 64, y + 22), (x + 64, y + h)], fill=T.shade(color, 0.8), width=2)
    for i in range(n):
        cy = y + 30 + i * (h - 36) / max(n - 1, 1)
        d.ellipse([x + 61, cy - 3, x + 67, cy + 3], fill=color)


def _long_pants(img, col, stripe=None):
    for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
        for face in ("F", "B", "L", "R"):
            x, y, w, h = region[face]
            _fill(img, region[face], col, 0.0, 1.0 - 26 / h)
            if stripe:
                _fill(img, region[face], stripe, 0.0, 1.0 - 26 / h, 0.42, 0.58)
        _fill(img, region["U"], col)


def outfit_generic(rec, shirt, pants):
    """ve trang phuc / phu kien dang texture len shirt + pants (585x559 RGBA) theo outfit / a / sl."""
    v = rec["v"]
    acc = v.get("a") or []
    j, t, s = T.hexc(v["j"]), T.hexc(v["t"]), T.hexc(v["s"])
    ac = T.hexc(v.get("ac", v["t"]))
    outfit = v.get("outfit")
    d = ImageDraw.Draw(shirt)
    if outfit in ("Shirt", "Hawaiian"):
        shirt.paste((0, 0, 0, 0), (0, 0) + shirt.size)
        _shirt_base(shirt, j, t, 0.32)
        _buttons(shirt, T.shade(j, 0.7))
        if outfit == "Hawaiian":
            rnd = random.Random(int(rec["id"]))
            for face in ("F", "B", "L", "R"):
                x, y, w, h = T.TORSO[face]
                for _ in range(10):
                    cx, cy = x + rnd.uniform(8, w - 8), y + rnd.uniform(10, h - 8)
                    for k in range(5):
                        a = k / 5 * 2 * math.pi
                        d.ellipse([cx + 6 * math.cos(a) - 4, cy + 6 * math.sin(a) - 4, cx + 6 * math.cos(a) + 4, cy + 6 * math.sin(a) + 4], fill=t)
                    d.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(255, 235, 120, 255))
        _long_pants(pants, s)
    if outfit == "Uniform":
        shirt.paste((0, 0, 0, 0), (0, 0) + shirt.size)
        _shirt_base(shirt, j, t, 0.85)
        _buttons(shirt, T.shade(j, 0.7))
        x, y, w, h = T.TORSO["F"]
        d.rectangle([x + 14, y + 34, x + 44, y + 58], outline=T.shade(j, 0.7), width=2)  # tui ao
        d.rectangle([x + 84, y + 34, x + 114, y + 58], outline=T.shade(j, 0.7), width=2)
        d.polygon([(x + 96, y + 20), (x + 104, y + 14), (x + 112, y + 20), (x + 108, y + 32), (x + 100, y + 32)], fill=(230, 190, 60, 255))  # phu hieu
        _long_pants(pants, s, None)
    if outfit == "Cardigan":
        shirt.paste((0, 0, 0, 0), (0, 0) + shirt.size)
        _shirt_base(shirt, t, t, 0.85)
        _torso(shirt, j, ("B", "L", "R", "U"))
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _limbs(shirt, region, j, 0.0, 0.85)
        x, y, w, h = T.TORSO["F"]
        d.rectangle([x, y, x + 40, y + h], fill=j)
        d.rectangle([x + 88, y, x + w - 1, y + h], fill=j)
        for i in range(5):
            d.ellipse([x + 32, y + 20 + i * 22, x + 38, y + 26 + i * 22], fill=T.shade(j, 0.6))
        _long_pants(pants, s)
    if outfit == "Training":
        shirt.paste((0, 0, 0, 0), (0, 0) + shirt.size)
        _shirt_base(shirt, j, t, 0.85)
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            for face in ("L", "R"):
                _fill(shirt, region[face], t, 0.0, 0.85, 0.4, 0.6)
        x, y, w, h = T.TORSO["F"]
        d.rectangle([x + 62, y + 10, x + 66, y + h], fill=t)  # khoa keo
        _long_pants(pants, s, t)
    if outfit in ("Armor", "TechArmor"):
        shirt.paste((0, 0, 0, 0), (0, 0) + shirt.size)
        _shirt_base(shirt, j, t, 0.85)
        for face in ("F", "B", "L", "R"):
            x, y, w, h = T.TORSO[face]
            for k in range(1, 4):
                d.line([(x, y + k * h / 4), (x + w, y + k * h / 4)], fill=t, width=3)
            d.line([(x + w / 2, y), (x + w / 2, y + h)], fill=t, width=3)
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            for face in ("F", "B", "L", "R"):
                _fill(shirt, region[face], t, 0.3, 0.36)
        _long_pants(pants, s)
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _fill(pants, region["F"], t, 0.4, 0.55, 0.15, 0.85)
    if "ShoulderJacket" in acc:
        _torso(shirt, ac, ("B", "L", "R", "U"))
        x, y, w, h = T.TORSO["F"]
        d.rectangle([x, y, x + 34, y + h], fill=ac)
        d.rectangle([x + 94, y, x + w - 1, y + h], fill=ac)
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _limbs(shirt, region, ac, 0.0, 0.85)
    if "RobotArm" in acc:
        mc = (144, 164, 174, 255)
        _limbs(shirt, T.RIGHT_LIMB, mc, 0.0, 1.0)
        _fill(shirt, T.RIGHT_LIMB["D"], mc)
        for yy in (0.33, 0.5, 0.84):
            for face in ("F", "B", "L", "R"):
                _fill(shirt, T.RIGHT_LIMB[face], (55, 71, 79, 255), yy, yy + 0.04)
        for face in ("F", "L"):
            _fill(shirt, T.RIGHT_LIMB[face], T.hexc(v.get("eye", "#00E5FF")), 0.6, 0.64, 0.3, 0.7)
    if "Tie" in acc:
        x, y, w, h = T.TORSO["F"]
        d.polygon([(x + 58, y + 18), (x + 70, y + 18), (x + 66, y + 26), (x + 72, y + 92), (x + 64, y + 104), (x + 56, y + 92),
                   (x + 62, y + 26)], fill=ac)
    if "Overalls" in acc:
        oc = T.hexc("#3F6FB5")
        _long_pants(pants, oc)
        x, y, w, h = T.TORSO["F"]
        d.rectangle([x + 24, y + 40, x + 104, y + h], fill=oc)
        d.rectangle([x + 26, y, x + 38, y + 44], fill=oc)
        d.rectangle([x + 90, y, x + 102, y + 44], fill=oc)
        for bx in (x + 32, x + 96):
            d.ellipse([bx - 4, y + 40, bx + 4, y + 48], fill=(230, 200, 80, 255))
        x, y, w, h = T.TORSO["B"]
        d.polygon([(x + 30, y), (x + 42, y), (x + 70, y + 60), (x + 58, y + 60)], fill=oc)
        d.polygon([(x + 86, y), (x + 98, y), (x + 70, y + 60), (x + 58, y + 60)], fill=oc)
        _fill(pants, T.TORSO["F"], oc, 0.0, 1.0, 0.18, 0.82)
    if "Apron" in acc:
        x, y, w, h = T.TORSO["F"]
        d.rectangle([x + 22, y + 20, x + 106, y + h], fill=(250, 250, 250, 255))
        d.rectangle([x + 40, y, x + 46, y + 22], fill=(250, 250, 250, 255))
        d.rectangle([x + 82, y, x + 88, y + 22], fill=(250, 250, 250, 255))
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _fill(pants, region["F"], (250, 250, 250, 255), 0.0, 0.55)
        _fill(pants, T.TORSO["F"], (250, 250, 250, 255), 0.0, 1.0, 0.17, 0.83)
    if "SafetyVest" in acc:
        _torso(shirt, ac, ("F", "B", "L", "R"), 0.0, 0.8)
        for face in ("F", "B", "L", "R"):
            _fill(shirt, T.TORSO[face], (225, 225, 225, 255), 0.42, 0.5)
            _fill(shirt, T.TORSO[face], (225, 225, 225, 255), 0.62, 0.7)
    if "LabCoat" in acc:
        wc = (248, 248, 248, 255)
        _torso(shirt, wc, ("B", "L", "R", "U"))
        x, y, w, h = T.TORSO["F"]
        d.rectangle([x, y, x + 46, y + h], fill=wc)
        d.rectangle([x + 82, y, x + w - 1, y + h], fill=wc)
        d.polygon([(x + 46, y), (x + 60, y + 40), (x + 46, y + 40)], fill=(220, 220, 220, 255))
        d.polygon([(x + 82, y), (x + 68, y + 40), (x + 82, y + 40)], fill=(220, 220, 220, 255))
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _limbs(shirt, region, wc, 0.0, 0.85)
            for face in ("F", "B", "L", "R"):
                _fill(pants, region[face], wc, 0.0, 0.45)
        _torso(pants, wc, ("B", "L", "R"))
    if "FireCoat" in acc:
        fc = ac
        _torso(shirt, fc)
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _limbs(shirt, region, fc, 0.0, 0.85)
            for face in ("F", "B", "L", "R"):
                _fill(shirt, region[face], (240, 220, 60, 255), 0.6, 0.66)
        for face in ("F", "B", "L", "R"):
            _fill(shirt, T.TORSO[face], (240, 220, 60, 255), 0.5, 0.58)
        _long_pants(pants, fc)
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            for face in ("F", "B", "L", "R"):
                _fill(pants, region[face], (240, 220, 60, 255), 0.55, 0.61)
    if "Gloves" in acc:
        gc = T.hexc(v.get("ac", "#F9A825")) if v.get("ac") else T.hexc("#F9A825")
        for region in (T.RIGHT_LIMB, T.LEFT_LIMB):
            _limbs(shirt, region, gc, 0.84, 1.0, top=False)
            _fill(shirt, region["D"], gc)
    if v.get("sl"):
        _limbs(shirt, T.LEFT_LIMB, T.hexc(v["sl"]), 0.0, 0.84, top=False)
    return shirt, pants


def _ring(MM, y, r0, r1, a0=0.0, a1=2 * math.pi, drop=0.0, seg=48, rfn=None):
    """vanh mu / vanh phang: hinh vanh khuyen o do cao y, tu ban kinh r0 ra r1 (rfn(a) thay r1 neu co)."""
    sm = MM.Mesh()
    grid = []
    for i in range(seg + 1):
        a = a0 + (a1 - a0) * i / seg
        R1 = rfn(a) if rfn else r1
        grid.append([sm.add((math.sin(a) * rr, y - drop * k, -math.cos(a) * rr)) for k, rr in ((0, r0), (1, R1))])
    for i in range(seg):
        sm.quad(grid[i][0], grid[i + 1][0], grid[i + 1][1], grid[i][1])
    return sm


def _cyl(MM, y0, y1, R0, R1=None, seg=48):
    R1 = R1 or R0
    sm = MM.Mesh()
    grid = [[sm.add((math.sin(i / seg * 2 * math.pi) * R, y, -math.cos(i / seg * 2 * math.pi) * R)) for i in range(seg)]
            for y, R in ((y0, R0), (y1, R1))]
    for i in range(seg):
        sm.quad(grid[0][i], grid[0][(i + 1) % seg], grid[1][(i + 1) % seg], grid[1][i])
    sm.orient_outward(lambda p: (0.0, p[1], 0.0))
    return sm


def head_acc_more(rec, B, MM):
    v = rec["v"]
    acc = v.get("a") or []
    ac = v.get("ac", v["t"])
    out = []
    ey, ex = 0.05, 0.15  # mat: y tam dau +0.05, cach giua 0.15
    if "SportGlasses" in acc:
        out.append((B.torus((0, ey + 0.02, 0), 0.612, 0.018, seg=48, ring=6), "#212121", False))
        lens = B.shell(lambda u, w: (math.sin(-0.75 + 1.5 * u) * 0.628, ey - 0.05 + 0.13 * w, -math.cos(-0.75 + 1.5 * u) * 0.628), 16, 2)
        out.append((lens, ac, True))
    if "Shades" in acc:
        for sx in (-1, 1):
            out.append((B.ellipsoid((sx * ex, ey, -0.615), (0.11, 0.07, 0.02), seg=12, rings=6), "#151515", False))
        out.append((B.ellipsoid((0, ey + 0.03, -0.62), (0.05, 0.012, 0.012), seg=6, rings=3), "#151515", False))
        out.append((B.torus((0, ey + 0.03, 0), 0.607, 0.012, seg=48, ring=5, arc=(0.6, 2 * math.pi - 0.6)), "#151515", False))
    if "Glasses" in acc:
        gc = v.get("ac", "#5D4037")
        for sx in (-1, 1):
            out.append((B.torus((sx * ex, ey, -0.618), 0.075, 0.012, axis="xy", seg=24, ring=5), gc, False))
        out.append((B.ellipsoid((0, ey + 0.02, -0.62), (0.05, 0.01, 0.01), seg=6, rings=3), gc, False))
        out.append((B.torus((0, ey + 0.02, 0), 0.607, 0.01, seg=48, ring=5, arc=(0.45, 2 * math.pi - 0.45)), gc, False))
    if "StrawHat" in acc:
        hc_ = "#E6C878"
        out.append((dome(MM, 0.28, 0.63, 0.34, n=3.0), hc_, False))
        out.append((_ring(MM, 0.3, 0.6, 1.02, drop=0.06), hc_, True))
        out.append((B.torus((0, 0.33, 0), 0.632, 0.035, seg=48, ring=6), "#8D3B2B", False))
    if "ChefHat" in acc:
        out.append((_cyl(MM, 0.27, 0.52, 0.625, 0.66), "#FAFAFA", True))
        out.append((B.ellipsoid((0, 0.66, 0), (0.74, 0.24, 0.74), seg=32, rings=10), "#FAFAFA", False))
        for k in range(6):
            a = k / 6 * 2 * math.pi
            out.append((B.ellipsoid((math.sin(a) * 0.38, 0.72, -math.cos(a) * 0.38), (0.26, 0.2, 0.26), seg=14, rings=8), "#FAFAFA", False))
    if "HardHat" in acc:
        out.append((dome(MM, 0.27, 0.67, 0.46, n=2.4), ac, False))
        out.append((_ring(MM, 0.27, 0.64, 0.82, drop=0.03, rfn=lambda a: 0.76 + 0.1 * max(math.cos(a), 0)), ac, True))
        out.append((B.ellipsoid((0, 0.7, 0), (0.07, 0.05, 0.55), seg=10, rings=6), ac, False))
    if "PoliceCap" in acc:
        pc = v.get("ac", "#1A237E")
        out.append((_cyl(MM, 0.26, 0.46, 0.628, 0.66), pc, True))
        out.append((B.ellipsoid((0, 0.48, 0.03), (0.76, 0.09, 0.76), seg=32, rings=8), pc, False))
        out.append((_ring(MM, 0.28, 0.62, 0.9, a0=-1.1, a1=1.1, drop=0.06, seg=16), "#151515", True))
        out.append((B.ellipsoid((0, 0.38, -0.665), (0.06, 0.07, 0.02), seg=10, rings=6), "#E6B43C", False))
    if "FireHelmet" in acc:
        out.append((dome(MM, 0.27, 0.68, 0.5, n=2.4), ac, False))
        out.append((_ring(MM, 0.28, 0.64, 0.8, drop=0.08, rfn=lambda a: 0.78 + 0.3 * max(-math.cos(a), 0)), ac, True))
        out.append((B.ellipsoid((0, 0.55, -0.69), (0.14, 0.17, 0.03), seg=12, rings=6), "#E6B43C", False))
        out.append((B.ellipsoid((0, 0.74, 0), (0.06, 0.06, 0.6), seg=10, rings=6), ac, False))
    if "Crown" in acc:
        out.append((_cyl(MM, 0.34, 0.5, 0.64), "#E6B43C", True))
        for k in range(8):
            a = k / 8 * 2 * math.pi
            base = (math.sin(a) * 0.64, 0.5, -math.cos(a) * 0.64)
            out.append((B.cone(base, (base[0] * 1.02, 0.7, base[2] * 1.02), 0.07, seg=6), "#E6B43C", False))
    return out


def torso_acc_more(rec, B, MM):
    v = rec["v"]
    acc = v.get("a") or []
    out = []
    if "Stethoscope" in acc:
        for i in range(15):
            a = math.pi * (0.5 + i / 14)
            out.append((B.ellipsoid((0.3 * math.sin(a), 1.03, -0.2 * math.cos(a)), (0.03, 0.03, 0.03), seg=6, rings=4), "#37474F", False, "UpperTorso"))
        for sx in (-1, 1):
            for i in range(8):
                t = i / 7
                out.append((B.ellipsoid((sx * (0.3 - 0.1 * t), 1.0 - 0.5 * t, -0.53), (0.03, 0.03, 0.03), seg=6, rings=4), "#37474F", False, "UpperTorso"))
        out.append((B.ellipsoid((-0.2, 0.46, -0.55), (0.07, 0.07, 0.025), seg=10, rings=6), "#B0BEC5", False, "UpperTorso"))
    return out


# ===========================================================================
# DOT 4 (2026-12-02): NPC DAU THU (nhom Animal 051-064). Cach dung giong Dunky Duck: khoi dau mau long +
# bo phan 3D tung loai (tai, mom, mo, vay, sung) + mat ve (mang mat, mat na, rau, mui) + ao dau nhu NPC khac.
# ===========================================================================
ANIMALS = {"Duck", "Cat", "Dog", "Hamster", "Panda", "Penguin", "Bunny", "Fox", "Kangaroo", "Croc", "Shark", "Gorilla", "Dragon", "Rhino"}
ROUND_HEAD_ANIMALS = {"Cat", "Hamster", "Panda", "Penguin", "Bunny"}
BACK_NAMES.update({"051": "WADDLE", "052": "MITTENS", "054": "NIBBLES", "055": "BAO", "056": "PETE",
                   "057": "HOPS", "058": "FLASH", "060": "JOEY", "061": "SNAPPY", "062": "FINN", "063": "BRUTUS",
                   "064": "DRAKO"})


def _mix(h1, h2, k):
    a, b = T.hexc(h1), T.hexc(h2)
    return "#%02X%02X%02X" % tuple(int(a[i] * (1 - k) + b[i] * k) for i in range(3))


def _shade(h, k):
    a = T.hexc(h)
    return "#%02X%02X%02X" % tuple(max(0, min(255, int(a[i] * k))) for i in range(3))


def _cv(y):  # do cao trong dau (tam = 0) -> toa do y tren canvas mat 512
    return 28 + (0.6 - y) / 1.2 * 456


PINK = (240, 140, 160, 255)


def _whiskers(c, my):
    for sx in (-1, 1):
        for k in (-1, 0, 1):
            c.line([(256 + sx * 64, my - 24 + k * 10), (256 + sx * 150, my - 34 + k * 22)], (40, 30, 30, 200), 4)


def _nose(c, my, col=PINK, w=30, h=20):
    c.poly([(256 - w / 2, my - 38), (256 + w / 2, my - 38), (256, my - 38 + h)], col)


def _teeth(c, my, n=2):
    for k in range(n):
        x = 256 - n * 9 + k * 18
        c.rect(x, my - 2, 16, 20, (255, 255, 255, 255))
        c.line([(x, my - 2), (x, my + 18), (x + 16, my + 18), (x + 16, my - 2)], (60, 50, 50, 255), 2)


ANIMAL_FACE = {
    "Duck": {"no_mouth": True},
    "Cat": {"mouth_w": 0.45, "mouth_dy": 6, "post": lambda c, my, skin, v: (_nose(c, my), _whiskers(c, my))},
    "Dog": {"mouth_dy": 74, "mouth_w": 0.7},
    "Hamster": {"mouth_w": 0.4, "post": lambda c, my, skin, v: (_nose(c, my, w=24, h=16), _teeth(c, my + 18))},
    "Panda": {"pre": lambda c, L, R, ey, my, v: [c.ellipse(x - 46, ey - 46, x + 46, ey + 60, (25, 25, 28, 255)) for x in (L, R)],
              "mouth_w": 0.55, "post": lambda c, my, skin, v: c.ellipse(232, my - 46, 280, my - 20, (25, 25, 28, 255))},
    "Penguin": {"no_mouth": True,
                "pre": lambda c, L, R, ey, my, v: (c.ellipse(L - 80, ey - 80, L + 70, ey + 150, (250, 250, 250, 255)),
                                                    c.ellipse(R - 70, ey - 80, R + 80, ey + 150, (250, 250, 250, 255)))},
    "Bunny": {"mouth_w": 0.4, "post": lambda c, my, skin, v: (_nose(c, my, w=26, h=18), _teeth(c, my + 18), _whiskers(c, my))},
    "Fox": {"mouth_dy": 60, "mouth_w": 0.6,
            "pre": lambda c, L, R, ey, my, v: c.poly([(110, 290), (200, 300), (256, 380), (312, 300), (402, 290), (380, 440),
                                                     (256, 470), (132, 440)], (250, 250, 250, 255))},
    "Kangaroo": {"mouth_dy": 70, "mouth_w": 0.6},
    "Croc": {"no_mouth": True},
    "Shark": {"mouth_w": 1.25, "mouth_dy": 18,
              "pre": lambda c, L, R, ey, my, v: c.poly([(60, 300), (452, 300), (440, 470), (72, 470)], (236, 240, 242, 255)),
              "post": lambda c, my, skin, v: [c.line([(x, 240), (x - 8, 300)], (60, 70, 80, 220), 5) for x in (88, 104, 408, 424)]},
    "Gorilla": {"mouth_dy": 70, "mouth_w": 0.7,
                "pre": lambda c, L, R, ey, my, v: c.ellipse(120, 160, 392, 470, (120, 120, 124, 255))},
    "Dragon": {"no_mouth": True},
}


def _flat(sm, axis, k, center):
    """ep det 1 mesh don gian (MM.Mesh) theo truc axis (0/1/2) quanh center."""
    sm.v = [tuple(center[i] + (p[i] - center[i]) * (k if i == axis else 1) for i in range(3)) for p in sm.v]
    return sm


def head_animal(rec, B, MM):
    """bo phan 3D cua dau thu, toa do dau (tam = 0, -Z truoc). -> list (mesh, hex, double)."""
    v = rec["v"]
    a = rec["head"]
    if a in BLOCK_HEADS:  # da co dau khoi rieng (block_head) -> khong dan bo phan len dau nguoi
        return []
    k = v["k"]
    light, dark = _mix(k, "#FFFFFF", 0.55), _shade(k, 0.7)
    E, C = B.ellipsoid, B.cone
    out = []
    if a == "Duck":
        out += [(E((0, -0.06, -0.78), (0.36, 0.11, 0.3)), "#FF9800", False), (E((0, -0.17, -0.72), (0.3, 0.07, 0.24)), "#F57C00", False)]
        for dx, h, lean in ((-0.1, 0.32, -0.3), (0.0, 0.42, 0.0), (0.11, 0.3, 0.3)):
            out.append((C((dx, 0.66, 0.05), (dx + lean * 0.3, 0.66 + h, 0.12), 0.1, bend=(lean * 0.1, -0.05, 0.12)), k, False))
    if a in ("Cat", "Fox"):
        for sx in (-1, 1):
            base, tip = (sx * 0.33, 0.5, 0.02), (sx * 0.5, 1.0 if a == "Fox" else 0.92, 0.06)
            out.append((_flat(C(base, tip, 0.21, seg=12), 2, 0.45, base), k, False))
            inner = (sx * 0.34, 0.55, -0.06)
            out.append((_flat(C(inner, (sx * 0.47, 0.86, -0.04), 0.12, seg=10), 2, 0.35, inner), "#F8A5B8" if a == "Cat" else "#FAFAFA", False))
            if a == "Fox":
                out.append((_flat(C((sx * 0.46, 0.86, 0.06), (sx * 0.5, 1.0, 0.06), 0.07, seg=10), 2, 0.5, (sx * 0.46, 0.86, 0.06)), "#212121", False))
    if a == "Fox":
        out.append((E((0, -0.18, -0.66), (0.22, 0.15, 0.28)), "#FAFAFA", False))
        out.append((E((0, -0.11, -0.93), (0.07, 0.05, 0.05)), "#212121", False))
    if a == "Dog":
        for sx in (-1, 1):
            out.append((E((sx * 0.66, 0.1, 0.0), (0.12, 0.36, 0.26), rot=B.rot_axis((0, 0, 1), sx * 0.25)), dark, False))
        out.append((E((0, -0.15, -0.62), (0.3, 0.2, 0.24)), light, False))
        out.append((E((0, -0.06, -0.85), (0.1, 0.07, 0.06)), "#212121", False))
    if a == "Hamster":
        for sx in (-1, 1):
            out.append((E((sx * 0.42, 0.6, 0.04), (0.15, 0.15, 0.07)), k, False))
            out.append((E((sx * 0.42, 0.6, -0.02), (0.09, 0.09, 0.03)), "#F8A5B8", False))
            out.append((E((sx * 0.36, -0.24, -0.5), (0.24, 0.2, 0.17)), light, False))
    if a == "Panda":
        for sx in (-1, 1):
            out.append((E((sx * 0.44, 0.6, 0.04), (0.18, 0.18, 0.1)), "#19191C", False))
    if a == "Penguin":
        out.append((C((0, -0.02, -0.57), (0, -0.1, -0.88), 0.13, seg=10), "#FF9800", False))
    if a == "Bunny":
        for sx in (-1, 1):
            rot = B.rot_axis((0, 0, 1), -sx * 0.15)
            out.append((E((sx * 0.2, 1.0, 0.05), (0.12, 0.45, 0.07), rot=rot), k, False))
            out.append((E((sx * 0.2, 1.0, -0.02), (0.06, 0.36, 0.04), rot=rot), "#F8A5B8", False))
    if a == "Kangaroo":
        for sx in (-1, 1):
            out.append((E((sx * 0.3, 0.86, 0.05), (0.12, 0.32, 0.07), rot=B.rot_axis((0, 0, 1), -sx * 0.3)), k, False))
        out.append((E((0, -0.13, -0.66), (0.28, 0.2, 0.28)), light, False))
        out.append((E((0, -0.05, -0.92), (0.09, 0.06, 0.05)), "#212121", False))
    if a == "Croc":
        out.append((E((0, -0.2, -0.88), (0.4, 0.16, 0.56)), k, False))
        for sx in (-1, 1):
            out.append((E((sx * 0.25, 0.56, -0.32), (0.14, 0.12, 0.14)), k, False))
            out.append((E((sx * 0.25, 0.6, -0.44), (0.07, 0.07, 0.03)), "#FFF59D", False))
            out.append((E((sx * 0.12, -0.06, -1.3), (0.04, 0.03, 0.03)), "#212121", False))
            for i in range(6):
                z = -0.5 - i * 0.14
                x = sx * 0.37 * math.sqrt(max(0.0, 1 - ((z + 0.88) / 0.56) ** 2)) * 0.98
                out.append((C((x, -0.27, z), (x, -0.38, z), 0.035, seg=6), "#FAFAFA", False))
    if a == "Shark":
        base = (0, 0.5, 0.1)
        out.append((_flat(C(base, (0, 1.08, 0.5), 0.26, seg=12, bend=(0, -0.05, 0.12)), 0, 0.3, base), dark, False))
    if a == "Dragon":
        for sx in (-1, 1):
            out.append((C((sx * 0.3, 0.55, 0.1), (sx * 0.46, 1.02, 0.5), 0.11, seg=10, bend=(0, 0.08, 0.15)), "#FFD700", False))
            out.append((E((sx * 0.11, -0.06, -1.04), (0.04, 0.03, 0.03)), "#1B1B1B", False))
        out.append((E((0, -0.16, -0.72), (0.32, 0.2, 0.34)), k, False))
        for i, z in enumerate((-0.25, 0.05, 0.35)):
            out.append((C((0, 0.58 - 0.02 * i, z), (0, 0.82 - 0.04 * i, z + 0.12), 0.08, seg=8), "#FFD700", False))
    return out


def _mm_box_rot(MM, c, sz, deg, piv=None):
    """khoi hop xoay quanh truc Z (deg > 0: phan duoi lech sang +X) quanh piv (mac dinh tam khoi)."""
    sm = _mm_box(MM, c, sz)
    piv = piv or c
    t = math.radians(deg)
    sm.v = [(piv[0] + (x - piv[0]) * math.cos(t) - (y - piv[1]) * math.sin(t),
             piv[1] + (x - piv[0]) * math.sin(t) + (y - piv[1]) * math.cos(t), z) for x, y, z in sm.v]
    return sm


def _mm_prism(MM, pts, z0, z1, sx=1, rot=None):
    """lang tru loi: da giac loi pts [(x, y)] (mat truoc) keo day tu z0 toi z1. sx = -1 lat trai/phai.
       rot = (do, (px, py)): xoay quanh truc Z (do > 0 = phan duoi lech sang +X theo sx)."""
    sm = MM.Mesh()
    P = [(sx * x, y) for x, y in pts]
    if rot:
        t = math.radians(sx * rot[0])
        px, py = sx * rot[1][0], rot[1][1]
        P = [(px + (x - px) * math.cos(t) - (y - py) * math.sin(t), py + (x - px) * math.sin(t) + (y - py) * math.cos(t))
             for x, y in P]
    f = [sm.add((x, y, z0)) for x, y in P]
    bk = [sm.add((x, y, z1)) for x, y in P]
    n = len(P)
    for i in range(1, n - 1):
        sm.tri(f[0], f[i], f[i + 1])
        sm.tri(bk[0], bk[i + 1], bk[i])
    for i in range(n):
        sm.quad(f[i], f[(i + 1) % n], bk[(i + 1) % n], bk[i])
    cx, cy = sum(p[0] for p in P) / n, sum(p[1] for p in P) / n
    sm.orient_outward(lambda q: (cx, cy, (z0 + z1) / 2))
    sm.flat = True
    return sm


def _mm_box(MM, c, sz):
    sm = MM.Mesh()
    lo = [c[i] - sz[i] / 2 for i in range(3)]
    hi = [c[i] + sz[i] / 2 for i in range(3)]
    v = [sm.add((x, y, z)) for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])]
    for q in ((0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)):
        sm.quad(*[v[k] for k in q])
    sm.orient_outward(lambda p: tuple(c))
    sm.flat = True
    return sm


def torso_animal(rec, B, MM):
    """phu kien than cua thu - khoi hop (cung phong cach dau khoi)."""
    v = rec["v"]
    acc = v.get("a") or []
    ac = v.get("ac", v["t"])
    out = []
    if "Tail" in acc:  # duoi cao: 3 khoi chech len sau, chop trang
        for k, (y, z, w) in enumerate(((-0.85, 0.65, 0.42), (-0.7, 1.0, 0.5), (-0.5, 1.32, 0.42))):
            out.append((_mm_box(MM, (0, y, z), (w, w, 0.4)), ac, False, "LowerTorso"))
        out.append((_mm_box(MM, (0, -0.32, 1.55), (0.3, 0.3, 0.26)), "#FAFAFA", False, "LowerTorso"))
    if "Pouch" in acc:
        out.append((_mm_box(MM, (0, -0.6, -0.53), (0.86, 0.5, 0.1)), ac, False, "LowerTorso"))
        out.append((_mm_box(MM, (0, -0.37, -0.585), (0.86, 0.06, 0.04)), _shade(ac, 0.75), False, "LowerTorso"))
    if rec.get("head") == "Rhino":  # vai / tay to xep lop nhu giap (anh mau)
        k = v["k"]
        for sx, side in ((1, "Right"), (-1, "Left")):
            # GPT (so anh mau): vai thap hon dau, doc 18 do ra ngoai + lop giap tren om bap tay; tay dang 13 do, co khe
            # ho voi than, cang tay to hon bap tay ~18%, nam tay xuong toi giua dui
            out.append((_mm_box_rot(MM, (sx * 1.43, 0.78, 0.0), (1.02, 0.76, 1.15), sx * 18), k, False, side + "UpperArm"))
            out.append((_mm_box_rot(MM, (sx * 1.38, 1.1, 0.0), (0.86, 0.3, 1.02), sx * 18, (sx * 1.43, 0.78, 0.0)),
                        _shade(k, 1.06), False, side + "UpperArm"))
            out.append((_mm_box_rot(MM, (sx * 1.65, 0.16, 0.0), (0.85, 0.85, 0.95), sx * 13), _shade(k, 0.95), False,
                        side + "UpperArm"))
            out.append((_mm_box_rot(MM, (sx * 1.84, -0.66, -0.08), (1.0, 0.8, 1.05), sx * 4), k, False, side + "LowerArm"))
            out.append((_mm_box(MM, (sx * 1.88, -1.35, -0.12), (0.8, 0.58, 0.85)), _shade(k, 0.92), False, side + "Hand"))
            out.append((_mm_box(MM, (sx * 0.55, -3.01, -0.17), (0.92, 0.36, 1.2)), v.get("sh", "#FAFAFA"), False, side + "Foot"))
        out.append((_mm_box(MM, (0, 0.98, 0.18), (1.7, 0.4, 0.9)), k, False, "UpperTorso"))  # co thang / gay day noi 2 vai
    if rec.get("head") == "Duck":  # GPT + chu game: canh LIEN khoi (vai-bap tay-co tay chong khit), dau canh 3 lop long
        k = v["k"]                    # bac thang, ban tay dua ra truoc; quan short la KHOI rieng; chan vit be
        sh_col, tr_col = v.get("s", k), v.get("t", "#FF9800")
        for sx, side in ((1, "Right"), (-1, "Left")):
            # canh (theo anh mau): tam to buong doc than tu vai toi hong, LONG o MEP NGOAI xep 3 tang chong nhu ngoi
            # (moi tang cheo xuong + ra ngoai), duoi cung la "ban tay" nho cup vao trong, hoi dua ra truoc canh hong
            piv = (sx * 1.0, 0.9, 0.0)
            wing = lambda c, sz, rot, col, part: out.append(  # noqa: E731
                (_mm_box_rot(MM, c, sz, rot, piv), col, False, part))
            # CANH = 1 KHOI: hinh dang canh nhin tu truoc (cot tay + 3 thuy long rang cua o mep ngoai) keo day cung 1 do
            # day (z -0.45..0.45) -> chung mat truoc / sau, lien 1 khoi nhu anh mau. Chia theo khuc R15 tai y = 0 (khong lo).
            z0, z1 = -0.47, 0.45
            rot = (4, (1.0, 0.95))
            parts_ = [  # (da giac loi, khuc)
                ([(0.98, 0.0), (1.92, 0.0), (1.92, 1.02), (0.98, 1.02)], "UpperArm"),        # cot tay tren
                ([(1.7, 1.02), (1.92, 1.02), (2.26, 0.6), (2.2, 0.22), (1.92, 0.36)], "UpperArm"),  # thuy 1 (to nhat)
                ([(0.98, -0.8), (1.92, -0.8), (1.92, 0.0), (0.98, 0.0)], "LowerArm"),        # cot tay duoi
                ([(1.92, 0.36), (2.2, 0.1), (2.16, -0.2), (1.92, -0.06)], "LowerArm"),         # thuy 2
                ([(1.92, -0.06), (2.12, -0.3), (2.06, -0.58), (1.92, -0.48)], "LowerArm"),     # thuy 3
            ]
            for poly, part in parts_:
                out.append((_mm_prism(MM, poly, z0, z1, sx, rot), k, False, side + part))
            out.append((_mm_box_rot(MM, (sx * 1.55, -1.06, -0.06), (0.86, 0.52, 0.94), sx * 4, (sx * 1.0, 0.95, 0)),
                        _shade(k, 0.97), False, side + "Hand"))                                   # nam tay
            # ong quan short (khoi rieng, to hon chan) + vien cam o gau; gan vao dui de cu dong theo chan
            out.append((_mm_box(MM, (sx * 0.52, -1.08, 0.0), (0.95, 0.65, 1.12)), sh_col, False, side + "UpperLeg"))  # ong quan
            out.append((_mm_box(MM, (sx * 0.52, -1.38, 0.0), (0.99, 0.09, 1.16)), tr_col, False, side + "UpperLeg"))  # vien gau
            out.append((_mm_box(MM, (sx * 0.52, -3.03, -0.3), (1.12, 0.32, 1.55)), "#F07818", False, side + "Foot"))  # chan vit be
            out.append((_mm_box(MM, (sx * 0.52, -2.82, 0.0), (0.86, 0.12, 0.86)), "#F07818", False, side + "Foot"))
    if "Scarf" in acc:
        out.append((_mm_box(MM, (0, 1.0, 0), (1.5, 0.22, 1.12)), ac, False, "UpperTorso"))
        out.append((_mm_box(MM, (0.3, 0.68, -0.56), (0.24, 0.5, 0.06)), ac, False, "UpperTorso"))
    return out


def _sup_in(p, c, r, n):
    return sum(abs((p[i] - c[i]) / r[i]) ** n for i in range(3)) < 1.0


def _ray_sup(d, c, r, n, smax=1.3, steps=52):
    """khoang cach xa nhat tu tam dau (0,0,0) theo huong d toi mat khoi sieu-elip (0 neu khong cat)."""
    last = -1.0
    for i in range(steps + 1):
        s = smax * i / steps
        if _sup_in((d[0] * s, d[1] * s, d[2] * s), c, r, n):
            last = s
    if last < 0:
        return 0.0
    a, b = last, last + smax / steps
    for _ in range(16):
        m = (a + b) / 2
        if _sup_in((d[0] * m, d[1] * m, d[2] * m), c, r, n):
            a = m
        else:
            b = m
    return a


# khoi dau khi dot (toa do dau: tam = 0; GPT cho kich thuoc DAY DU -> o day la BAN KINH)
GORILLA_PARTS = [
    ((0, 0.04, 0.04), (0.64, 0.62, 0.58), 3.0),     # hop so
    ((0, 0.50, 0.09), (0.41, 0.20, 0.46), 2.2),     # vom dinh
    ((0, -0.34, -0.15), (0.60, 0.25, 0.47), 3.0),   # ham duoi
    ((0, 0.0, -0.49), (0.49, 0.44, 0.11), 2.6),     # mang mat
    ((0.25, 0.26, -0.51), (0.245, 0.075, 0.115), 2.4),  # go may
    ((-0.25, 0.26, -0.51), (0.245, 0.075, 0.115), 2.4),
    ((0, -0.24, -0.49), (0.43, 0.22, 0.21), 3.0),   # mom
    ((0, -0.04, -0.71), (0.19, 0.105, 0.09), 2.2),  # mui
    ((0.62, 0.04, 0.04), (0.085, 0.12, 0.08), 2.0),  # tai
    ((-0.62, 0.04, 0.04), (0.085, 0.12, 0.08), 2.0),
]
CUSTOM_HEADS = {"Gorilla": GORILLA_PARTS}


def custom_head(parts, B, face_uv_fn, fur_uv, center, seg=64, rings=44, k=40.0):
    """-> build_cast.Mesh: khoi dau liền (smooth union cac khoi) quanh center."""
    def rad(d):
        vals = [_ray_sup(d, c, r, n) for c, r, n in parts]
        mx = max(vals)
        return mx + math.log(sum(math.exp(k * (v - mx)) for v in vals)) / k - math.log(1.5) / k
    P = []
    for j in range(rings + 1):
        ph = j / rings * math.pi
        row = []
        for i in range(seg):
            th = i / seg * 2 * math.pi
            d = (math.sin(ph) * math.sin(th), math.cos(ph), -math.sin(ph) * math.cos(th))
            rr = rad(d) if 0 < j < rings else rad(d) if j == 0 else rad(d)
            row.append((center[0] + d[0] * rr, center[1] + d[1] * rr, center[2] + d[2] * rr))
        P.append(row)

    def nrm(j, i):
        jm, jp = max(j - 1, 0), min(j + 1, rings)
        g = B.cross(B.sub(P[j][(i + 1) % seg], P[j][(i - 1) % seg]), B.sub(P[jp][i], P[jm][i]))
        if B.dot(g, B.sub(P[j][i], center)) < 0:
            g = (-g[0], -g[1], -g[2])
        if B.dot(g, g) < 1e-12:
            g = B.sub(P[j][i], center)
        return B.norm(g)
    N = [[nrm(j, i) for i in range(seg)] for j in range(rings + 1)]
    m = B.Mesh()
    for j in range(rings):
        for i in range(seg):
            ids = [(j, i), (j, (i + 1) % seg), (j + 1, (i + 1) % seg), (j + 1, i)]
            fn = B.norm(tuple(sum(N[a][b][q] for a, b in ids) for q in range(3)))
            front = fn[2] < -0.3
            vs = [m.vert(P[a][b], N[a][b], face_uv_fn(P[a][b]) if front else fur_uv) for a, b in ids]
            pa, pb, pc = P[ids[0][0]][ids[0][1]], P[ids[1][0]][ids[1][1]], P[ids[2][0]][ids[2][1]]
            if B.dot(B.cross(B.sub(pb, pa), B.sub(pc, pa)), fn) < 0:
                m.tri(vs[0], vs[2], vs[1])
                m.tri(vs[0], vs[3], vs[2])
            else:
                m.tri(vs[0], vs[1], vs[2])
                m.tri(vs[0], vs[2], vs[3])
    return m


def faces_gorilla(save, rec):
    """mat khi dot: mang da mat, mat hep ho phach nam sau duoi go may, mui 2 lo to, mieng rong."""
    skin_face, nose, dark, iris = (150, 153, 157, 255), (88, 90, 95, 255), (36, 38, 41, 255), (167, 124, 66, 255)
    ex, ey = 87, _cv(0.13)

    def base(c):
        c.ellipse(56, _cv(0.36), 456, _cv(-0.47), skin_face)
        c.ellipse(256 - 74, _cv(0.03), 256 + 74, _cv(-0.13), nose)
        for sx in (-1, 1):
            c.ellipse(256 + sx * 32 - 22, _cv(-0.05) - 13, 256 + sx * 32 + 22, _cv(-0.05) + 13, dark)

    def eyes(c, h=34, glare=False):
        for sx in (-1, 1):
            cx = 256 + sx * ex
            c.ellipse(cx - 33, ey - h / 2, cx + 33, ey + h / 2, dark)
            c.ellipse(cx - 11, ey - 11, cx + 11, ey + 11, iris)
            c.ellipse(cx - 4, ey - 4, cx + 4, ey + 4, dark)
            c.ellipse(cx - 9, ey - 9, cx - 3, ey - 3, (255, 255, 255, 230))
            if glare:  # nep cau mat
                c.line([(cx - 36 * sx, ey - h / 2 - 14), (cx + 30 * sx, ey - h / 2 - 4)], dark, 6)

    my = _cv(-0.32)
    c = T.face_canvas()
    base(c)
    eyes(c, 30, glare=True)
    c.line([(256 - 118, my - 4), (256 - 60, my + 6), (256 + 60, my + 6), (256 + 118, my - 4)], dark, 8)
    save(c, "default")
    c = T.face_canvas()
    base(c)
    eyes(c, 22, glare=True)
    c.line([(256 - 110, my + 2), (256 + 110, my + 2)], dark, 8)
    save(c, "Determined")
    c = T.face_canvas()
    base(c)
    eyes(c, 34)
    c.ellipse(256 - 120, my - 30, 256 + 120, my + 46, dark)
    c.rect(256 - 92, my - 26, 184, 16, (240, 236, 226, 255))
    save(c, "Hype")


# ===========================================================================
# KHI DOT V3 (GPT 2026-12-02, lan 2): CA THAN la khi dot (mascot Roblox), van giu khung R15:
# moi khuc R15 thay bang 1 khoi lien (smooth union) dung ty le khi dot: nguc / vai rat to, gu, tay dai ~1.7 lan chan,
# chan ngan chac, dau nho ha thap nho ra truoc ngang vai, de tran nguc (mang nguc xam sang), quan dui + bang co tay mau doi.
# ===========================================================================
GORILLA_COL = {"fur": "#34363B", "fur2": "#494C52", "face": "#96999D", "chest": "#B5B6B3", "palm": "#777B80", "dark": "#242629"}
GORILLA_HEAD_OFF = (0.0, -0.32, -0.42)  # dau ha thap + nho ra truoc (so voi tam dau R15)
GORILLA_PARTS = [  # dau V3 (toa do dau, ban kinh)
    ((0, 0.03, 0.08), (0.575, 0.575, 0.60), 3.0),    # hop so (tran doc ra sau: lui 0.08)
    ((0, 0.52, 0.18), (0.36, 0.22, 0.42), 2.2),     # dinh so nho cao, lech sau
    ((0, -0.36, -0.16), (0.45, 0.15, 0.44), 2.8),   # ham duoi rong 0.9 cao 0.3
    ((0, -0.02, -0.46), (0.435, 0.425, 0.11), 2.6),  # mang mat
    ((0.22, 0.24, -0.52), (0.20, 0.085, 0.12), 2.4),  # go may (2 khoi rieng)
    ((-0.22, 0.24, -0.52), (0.20, 0.085, 0.12), 2.4),
    ((0, -0.24, -0.56), (0.39, 0.20, 0.21), 3.0),   # mom nho them (~0.25 khoi mat)
    ((0, -0.04, -0.74), (0.17, 0.09, 0.075), 2.2),  # mui
    ((0.58, 0.04, 0.06), (0.085, 0.11, 0.07), 2.0),  # tai
    ((-0.58, 0.04, 0.06), (0.085, 0.11, 0.07), 2.0),
]
CUSTOM_HEADS["Gorilla"] = GORILLA_PARTS


def blob_mesh(B, parts, center, uv_fn, seg=48, rings=32, k=36.0, xform=None):
    """khoi lien quanh center (smooth union cac khoi sieu-elip, toa do tuong doi center). uv_fn(p, n) -> uv.
       xform(p) / xform(n, True): bien doi sau (vd. nghieng gu)."""
    def rad(d):
        vals = [_ray_sup(d, c, r, n, smax=2.2, steps=70) for c, r, n in parts]
        mx = max(vals)
        return mx + math.log(sum(math.exp(k * (v - mx)) for v in vals)) / k - math.log(1.5) / k
    P = []
    for j in range(rings + 1):
        ph = j / rings * math.pi
        P.append([])
        for i in range(seg):
            th = i / seg * 2 * math.pi
            d = (math.sin(ph) * math.sin(th), math.cos(ph), -math.sin(ph) * math.cos(th))
            rr = rad(d)
            P[-1].append((center[0] + d[0] * rr, center[1] + d[1] * rr, center[2] + d[2] * rr))

    def nrm(j, i):
        jm, jp = max(j - 1, 0), min(j + 1, rings)
        g = B.cross(B.sub(P[j][(i + 1) % seg], P[j][(i - 1) % seg]), B.sub(P[jp][i], P[jm][i]))
        if B.dot(g, B.sub(P[j][i], center)) < 0:
            g = (-g[0], -g[1], -g[2])
        if B.dot(g, g) < 1e-12:
            g = B.sub(P[j][i], center)
        return B.norm(g)
    N = [[nrm(j, i) for i in range(seg)] for j in range(rings + 1)]
    if xform:
        P = [[xform(p) for p in row] for row in P]
        N = [[xform(n, True) for n in row] for row in N]
    m = B.Mesh()
    for j in range(rings):
        for i in range(seg):
            ids = [(j, i), (j, (i + 1) % seg), (j + 1, (i + 1) % seg), (j + 1, i)]
            fn = B.norm(tuple(sum(N[a][b][q] for a, b in ids) for q in range(3)))
            mid = tuple(sum(P[a][b][q] for a, b in ids) / 4 for q in range(3))
            uv = uv_fn(mid, fn)
            vs = [m.vert(P[a][b], N[a][b], uv(P[a][b]) if callable(uv) else uv) for a, b in ids]
            pa, pb, pc = P[ids[0][0]][ids[0][1]], P[ids[1][0]][ids[1][1]], P[ids[2][0]][ids[2][1]]
            if B.dot(B.cross(B.sub(pb, pa), B.sub(pc, pa)), fn) < 0:
                m.tri(vs[0], vs[2], vs[1])
                m.tri(vs[0], vs[3], vs[2])
            else:
                m.tri(vs[0], vs[1], vs[2])
                m.tri(vs[0], vs[2], vs[3])
    return m


def blob_patch(B, parts, center, uv, ex, ey, ecy, k=36.0, xform=None, off=0.012, rings=10, seg=56):
    """lop mong (mep elip tron) ap len mat truoc cua khoi lien: elip ban kinh ex, ey, tam y = ecy (toa do khoi)."""
    def rad(d):
        vals = [_ray_sup(d, c, r, n, smax=2.2, steps=70) for c, r, n in parts]
        mx = max(vals)
        return mx + math.log(sum(math.exp(k * (v - mx)) for v in vals)) / k - math.log(1.5) / k

    def pt(rho, al):
        x, y = ex * rho * math.cos(al), ecy + ey * rho * math.sin(al)
        d = B.norm((x, y, -1.2))
        rr = rad(d)
        return (d[0] * rr, d[1] * rr, d[2] * rr)
    G = [[pt(j / rings, i / seg * 2 * math.pi) for i in range(seg)] for j in range(rings + 1)]
    m = B.Mesh()
    V = []
    for j in range(rings + 1):
        row = []
        for i in range(seg):
            jm, jp = max(j - 1, 0), min(j + 1, rings)
            g = B.cross(B.sub(G[jp][i], G[jm][i]), B.sub(G[j][(i + 1) % seg], G[j][(i - 1) % seg])) if j > 0 else (0, 0, -1)
            if B.dot(g, g) < 1e-12 or g[2] > 0:
                g = (-g[0], -g[1], -g[2]) if B.dot(g, g) > 1e-12 else (0, 0, -1)
            n = B.norm(g)
            p = tuple(center[q] + G[j][i][q] + n[q] * off for q in range(3))
            if xform:
                p, n = xform(p), xform(n, True)
            row.append(m.vert(p, n, uv))
        V.append(row)
    for j in range(rings):
        for i in range(seg):
            a_, b_, c_, d_ = V[j][i], V[j][(i + 1) % seg], V[j + 1][(i + 1) % seg], V[j + 1][i]
            pa, pb, pc = m.p[a_], m.p[b_], m.p[c_]
            if B.dot(B.cross(B.sub(pb, pa), B.sub(pc, pa)), m.n[a_]) < 0:
                m.tri(a_, c_, b_)
                m.tri(a_, d_, c_)
            else:
                m.tri(a_, b_, c_)
                m.tri(a_, c_, d_)
    return m


def custom_head(parts, B, face_uv_fn, fur_uv, center, seg=64, rings=44, k=40.0):  # noqa: F811 (thay ban dau)
    return blob_mesh(B, parts, center, lambda p, n: (face_uv_fn if n[2] < -0.3 else fur_uv), seg=seg, rings=rings, k=k)


def gorilla_body(B, uvc, rec):
    """-> {ten khuc R15: Mesh} (toa do HRP). uvc(hex) -> uv o mau trong atlas than."""
    v = rec["v"]
    C = GORILLA_COL
    shorts, trim = v.get("s", "#212121"), v.get("t", "#FFD54F")
    out = {}
    tilt = -math.radians(15)
    piv = (0.0, -0.55, 0.0)
    ca, sa = math.cos(tilt), math.sin(tilt)

    def hunch(p, is_n=False):  # nghieng than tren ve truoc quanh hong
        if is_n:
            return B.norm((p[0], p[1] * ca - p[2] * sa, p[1] * sa + p[2] * ca))
        y, z = p[1] - piv[1], p[2] - piv[2]
        return (p[0], piv[1] + y * ca - z * sa, piv[2] + y * sa + z * ca)

    tparts = [
        ((0, 0.0, 0.0), (1.30, 0.80, 0.78), 3.4),       # nguc + vai
        ((0, 0.55, 0.32), (0.95, 0.48, 0.52), 2.4),     # buou lung / co vai
        ((0, -0.55, 0.05), (0.92, 0.45, 0.62), 3.0),    # bung
    ]
    out["UpperTorso"] = blob_mesh(B, tparts, (0, 0.25, 0.0), lambda p, n: uvc(C["fur"]), seg=56, rings=36, xform=hunch)
    out["UpperTorso"].extend(blob_patch(B, tparts, (0, 0.25, 0.0), uvc(C["chest"]), 1.5, 1.05, 0.05, xform=hunch))  # mang nguc
    out["LowerTorso"] = blob_mesh(B, [((0, 0, 0), (0.86, 0.42, 0.64), 3.2)], (0, -0.82, 0.08),
                                  lambda p, n: uvc(trim) if p[1] > -0.5 else uvc(shorts), seg=40, rings=24)
    for side, sx in (("Right", 1), ("Left", -1)):
        out[side + "UpperArm"] = blob_mesh(B, [((0, 0, 0), (0.5, 0.68, 0.53), 2.8),
                                                ((-sx * 0.12, 0.35, 0.0), (0.42, 0.38, 0.5), 2.4)],
                                           (sx * 1.55, 0.35, 0.0), lambda p, n: uvc(C["fur"]), seg=30, rings=18)
        out[side + "LowerArm"] = blob_mesh(B, [((0, 0, 0), (0.54, 0.76, 0.56), 2.8)], (sx * 1.6, -0.6, -0.02),
                                           lambda p, n: uvc(trim) if p[1] < -1.12 else uvc(C["fur"]), seg=30, rings=18)
        out[side + "Hand"] = blob_mesh(B, [((0, 0, 0), (0.48, 0.34, 0.52), 2.6)], (sx * 1.6, -1.72, -0.05),
                                       lambda p, n: uvc(C["palm"]) if (n[1] < -0.3 or n[2] < -0.5) else uvc(C["fur"]),
                                       seg=28, rings=16)
        out[side + "UpperLeg"] = blob_mesh(B, [((0, 0, 0), (0.47, 0.5, 0.48), 2.8)], (sx * 0.55, -1.45, 0.05),
                                           lambda p, n: uvc(shorts), seg=28, rings=16)
        out[side + "LowerLeg"] = blob_mesh(B, [((0, 0, 0), (0.37, 0.47, 0.39), 2.6)], (sx * 0.55, -2.28, 0.02),
                                           lambda p, n: uvc(C["fur"]), seg=28, rings=16)
        out[side + "Foot"] = blob_mesh(B, [((0, 0, 0), (0.42, 0.22, 0.56), 2.6)], (sx * 0.55, -2.96, -0.12),
                                       lambda p, n: uvc(C["palm"]) if (n[1] < -0.3 or n[2] < -0.6) else uvc(C["fur"]),
                                       seg=28, rings=16)
    return out


# ===========================================================================
# KHI DOT V4 (2026-12-02): DANG CHONG TAY (knuckle-walk) dung san vao hinh o tu the nghi + tay chan LIEN MACH.
#   Dang khi dot that: vai cao hon hong, lung doc tu vai xuong hong, 2 tay thang cheo xuong truoc, chong NAM TAY xuong
#   dat truoc chan; chan hoi khuyu; dau thap nho truoc ngang vai, gan nhu khong co.
#   Moi doan tay / chan = 1 thanh thuon co bap (2 dau tu, cung ban kinh o khop, goi len nhau) -> khong con "cuc chong".
# ===========================================================================
GORILLA_HEAD_OFF = (0.0, -0.22, -0.88)


def _vadd(a, b):
    return (a[0] + b[0], a[1] + b[1], a[2] + b[2])


def limb_mesh(B, pts, radii, uv_fn, seg=22, rings=26, flat=1.0, bulge=0.0, ext=0.6):
    """thanh thuon noi cac diem pts (polyline) voi ban kinh radii tai moi diem; 2 dau bo tron (tu).
       flat: ep det theo truc ngang thu 2 (<1 = det), bulge: phinh co bap o giua moi doan. ext: keo dai 2 dau (x ban kinh)."""
    a0, a1 = pts[0], pts[-1]
    d0, d1 = B.norm(B.sub(pts[1], pts[0])), B.norm(B.sub(pts[-1], pts[-2]))
    P = [B.sub(a0, tuple(d0[q] * radii[0] * ext for q in range(3)))] + list(pts) + \
        [_vadd(a1, tuple(d1[q] * radii[-1] * ext for q in range(3)))]
    R = [radii[0]] + list(radii) + [radii[-1]]
    L = [0.0]
    for i in range(1, len(P)):
        L.append(L[-1] + math.sqrt(B.dot(B.sub(P[i], P[i - 1]), B.sub(P[i], P[i - 1]))))
    tot = L[-1]

    def at(s):  # s in [0, tot] -> (diem, huong, ban kinh)
        for i in range(1, len(P)):
            if s <= L[i] or i == len(P) - 1:
                f = 0.0 if L[i] == L[i - 1] else (s - L[i - 1]) / (L[i] - L[i - 1])
                f = min(max(f, 0.0), 1.0)
                c = tuple(P[i - 1][q] + (P[i][q] - P[i - 1][q]) * f for q in range(3))
                r = R[i - 1] + (R[i] - R[i - 1]) * f
                if 1 <= i - 1 < len(P) - 2 or (i - 1 == 0 and False):
                    r *= 1 + bulge * math.sin(math.pi * f)
                return c, B.norm(B.sub(P[i], P[i - 1])), r
        return P[-1], d1, R[-1]
    m = B.Mesh()
    rows = []
    ref = (0, 0, -1) if abs(d0[2]) < 0.9 else (1, 0, 0)
    for j in range(rings + 1):
        u = j / rings
        s = tot * u
        c, d, r = at(s)
        cap = math.sin(math.pi * u) ** 0.32  # 2 dau tu (bo tron) thay vi nhon
        r *= cap
        e1 = B.norm(B.cross(d, ref))
        e2 = B.cross(e1, d)
        row = []
        for i in range(seg):
            a = i / seg * 2 * math.pi
            off = tuple(e1[q] * math.cos(a) * r + e2[q] * math.sin(a) * r * flat for q in range(3))
            p = _vadd(c, off)
            n = B.norm(tuple(e1[q] * math.cos(a) * flat + e2[q] * math.sin(a) for q in range(3)))
            if j == 0:
                n = tuple(-x for x in d)
            elif j == rings:
                n = d
            row.append((p, n))
        rows.append(row)
    for j in range(rings):  # mau theo TUNG O (dinh rieng) -> khong lem uv qua o mau khac trong atlas
        for i in range(seg):
            q4 = [rows[j][i], rows[j][(i + 1) % seg], rows[j + 1][(i + 1) % seg], rows[j + 1][i]]
            mid = tuple(sum(pp[0][k] for pp in q4) / 4 for k in range(3))
            nm = B.norm(tuple(sum(pp[1][k] for pp in q4) for k in range(3)))
            uv = uv_fn(mid, nm)
            a_, b_, c_, d_ = [m.vert(pp[0], pp[1], uv) for pp in q4]
            pa, pb, pc = m.p[a_], m.p[b_], m.p[c_]
            nn = rows[j][i][1]
            if B.dot(B.cross(B.sub(pb, pa), B.sub(pc, pa)), nn) < 0:
                m.tri(a_, c_, b_)
                m.tri(a_, d_, c_)
            else:
                m.tri(a_, b_, c_)
                m.tri(a_, c_, d_)
    return m


def gorilla_body(B, uvc, rec):  # noqa: F811 (thay ban V3)
    v = rec["v"]
    C = GORILLA_COL
    shorts, trim = v.get("s", "#212121"), v.get("t", "#FFD54F")
    out = {}
    tilt = -math.radians(30)
    piv = (0.0, -0.7, 0.1)
    ca, sa = math.cos(tilt), math.sin(tilt)

    def hunch(p, is_n=False):
        if is_n:
            return B.norm((p[0], p[1] * ca - p[2] * sa, p[1] * sa + p[2] * ca))
        y, z = p[1] - piv[1], p[2] - piv[2]
        return (p[0], piv[1] + y * ca - z * sa, piv[2] + y * sa + z * ca)
    tparts = [
        ((0, 0.0, 0.0), (1.30, 0.80, 0.78), 3.2),       # nguc + vai
        ((0, 0.55, 0.30), (0.95, 0.50, 0.55), 2.4),     # buou vai / lung
        ((0, -0.6, 0.08), (0.90, 0.50, 0.62), 2.8),     # bung -> hong (lien voi LowerTorso)
    ]
    out["UpperTorso"] = blob_mesh(B, tparts, (0, 0.25, 0.0), lambda p, n: uvc(C["fur"]), seg=56, rings=36, xform=hunch)
    out["UpperTorso"].extend(blob_patch(B, tparts, (0, 0.25, 0.0), uvc(C["chest"]), 1.5, 1.05, 0.05, xform=hunch))
    out["LowerTorso"] = blob_mesh(B, [((0, 0, 0), (0.88, 0.45, 0.66), 3.0)], (0, -0.85, 0.12),
                                  lambda p, n: uvc(trim) if p[1] > -0.52 else uvc(shorts), seg=40, rings=24)
    fur = lambda p, n: uvc(C["fur"])  # noqa: E731
    for side, sx in (("Right", 1), ("Left", -1)):
        sh = hunch((sx * 1.28, 0.85, 0.0))           # vai (theo than da nghieng)
        el = (sx * 1.55, -0.85, sh[2] - 0.12)        # khuyu
        wr = (sx * 1.62, -2.55, sh[2] - 0.22)        # co tay
        kn = (sx * 1.62, -2.98, sh[2] - 0.24)        # nam tay cham dat
        out[side + "UpperArm"] = limb_mesh(B, [sh, el], [0.5, 0.44], fur, bulge=0.12, flat=0.95)
        out[side + "LowerArm"] = limb_mesh(B, [el, wr], [0.44, 0.4], lambda p, n: uvc(trim) if -2.42 < p[1] < -2.2 else uvc(C["fur"]),
                                           bulge=0.14, flat=0.95)
        out[side + "Hand"] = limb_mesh(B, [(wr[0], wr[1] + 0.05, wr[2]), kn], [0.42, 0.4],
                                       lambda p, n: uvc(C["palm"]) if (n[1] < -0.2 or n[2] < -0.55) else uvc(C["fur"]),
                                       ext=0.8, flat=1.05, seg=18, rings=14)
        hip = (sx * 0.52, -1.05, 0.2)
        knee = (sx * 0.6, -2.05, -0.12)
        ank = (sx * 0.6, -2.85, 0.12)
        out[side + "UpperLeg"] = limb_mesh(B, [hip, knee], [0.46, 0.38], lambda p, n: uvc(shorts) if p[1] > -1.6 else uvc(C["fur"]),
                                           bulge=0.08)
        out[side + "LowerLeg"] = limb_mesh(B, [knee, ank], [0.38, 0.32], fur, bulge=0.06)
        out[side + "Foot"] = limb_mesh(B, [(sx * 0.6, -3.0, 0.18), (sx * 0.6, -3.0, -0.55)], [0.19, 0.23],
                                       lambda p, n: uvc(C["palm"]) if (n[1] < -0.2 or n[2] < -0.6) else uvc(C["fur"]),
                                       flat=1.4, ext=0.7, seg=18, rings=14)
    return out


# ===========================================================================
# KHI DOT V5 "KHOI HOP CO NUM" (2026-12-02, theo 2 anh khi dot Roblox chu game gui): ghep tu cac KHOI HOP vuong
# phu van num (stud) kieu Roblox classic: dau vuong + choc dinh cao, mat sang, mom khoi nho ra, mat o vuong,
# tai khoi 2 ben, nguc sang, 2 tay cot hop chong xuong dat (nam tay sang), chan ngan.
# ===========================================================================
GB_COL = {"fur": "#33363E", "tan": "#A89A8C", "eye": "#CFEFFF", "dark": "#1E1F24"}


STUD_STYLE = os.environ.get("STUD_STYLE", "flat")  # chu game chon TRON (2026-12-02); classic | crisp | flat


def stud_painter(hexs):
    if STUD_STYLE == "crisp":
        return stud_painter_crisp(hexs)
    if STUD_STYLE == "flat":
        def flat(img, rect, *_):
            x, y, w, h = rect
            ImageDraw.Draw(img).rectangle([x, y, x + w - 1, y + h - 1], fill=T.hexc(hexs)[:3] + ((255,) if img.mode == "RGBA" else ()))
        return flat
    return stud_painter_classic(hexs)


def stud_painter_crisp(hexs, pad=8, ss=8):
    """num Roblox ro net: ve o do phan giai cao roi thu nho dung vung uv (rect tru pad):
       ranh nhe giua cac o (vien sang tren-trai, toi duoi-phai), bong do num, vanh sang tren, mat num hoi sang."""
    from PIL import Image as _I
    base = T.hexc(hexs)[:3]

    def col(k, a=255):
        return tuple(max(0, min(255, int(v * k))) for v in base) + (a,)

    def paint(img, rect, *_):
        x, y, w, h = rect
        ImageDraw.Draw(img).rectangle([x, y, x + w - 1, y + h - 1], fill=base + ((255,) if img.mode == "RGBA" else ()))
        iw, ih = w - 2 * pad, h - 2 * pad
        S = iw * ss
        t = _I.new("RGBA", (S, S), col(1.0))
        d = ImageDraw.Draw(t)
        e = S * 0.04  # ranh giua cac o
        d.rectangle([0, 0, S, e], fill=col(1.12))
        d.rectangle([0, 0, e, S], fill=col(1.12))
        d.rectangle([0, S - e, S, S], fill=col(0.82))
        d.rectangle([S - e, 0, S, S], fill=col(0.82))
        c, r = S / 2, S * 0.3
        o = S * 0.055
        d.ellipse([c - r + o, c - r + o, c + r + o * 1.6, c + r + o * 1.6], fill=col(0.68))   # bong do
        d.ellipse([c - r - o * 0.4, c - r - o * 0.4, c + r - o * 0.4, c + r - o * 0.4], fill=col(1.32))  # vanh sang
        d.ellipse([c - r * 0.88, c - r * 0.88, c + r * 0.88, c + r * 0.88], fill=col(1.07))  # mat num
        t = t.resize((iw, ih), _I.LANCZOS)
        if img.mode != "RGBA":
            t = t.convert("RGB")
        img.paste(t, (x + pad, y + pad))
    return paint


def stud_painter_classic(hexs):
    """o palette co 1 num stud o giua (van cua khoi Roblox classic)."""
    def paint(img, rect, *_):
        x, y, w, h = rect
        d = ImageDraw.Draw(img)
        c = T.hexc(hexs)
        d.rectangle([x, y, x + w - 1, y + h - 1], fill=c[:3] + ((255,) if img.mode == "RGBA" else ()))
        pad = 8
        cx, cy = x + w / 2, y + h / 2
        r = (w - 2 * pad) * 0.3

        def col(k):
            return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + ((255,) if img.mode == "RGBA" else ())
        d.ellipse([cx - r + 1.5, cy - r + 1.5, cx + r + 1.5, cy + r + 1.5], fill=col(0.72))
        d.ellipse([cx - r - 1, cy - r - 1, cx + r - 1, cy + r - 1], fill=col(1.25))
        d.ellipse([cx - r * 0.86, cy - r * 0.86, cx + r * 0.86, cy + r * 0.86], fill=col(1.03))
        # mep o toi nhe (thay ranh giua cac num)
        d.rectangle([x, y + h - 2, x + w - 1, y + h - 1], fill=col(0.86))
    return paint


def stud_box(B, m, lo, hi, uvf, g=0.2, xform=None, faces="UDFBLR"):
    """hop truc (lo, hi) chia luoi o ~g stud, moi o = 1 num (uvf(u, v) 0..1). xform(p) / xform(n, True)."""
    defs = {  # (truc phap tuyen, dau, 2 truc mat)
        "R": (0, 1, 2, 1), "L": (0, -1, 2, 1), "U": (1, 1, 0, 2), "D": (1, -1, 0, 2), "B": (2, 1, 0, 1), "F": (2, -1, 0, 1)}
    for f in faces:
        ax, sg, a1, a2 = defs[f]
        n1 = max(1, round((hi[a1] - lo[a1]) / g))
        n2 = max(1, round((hi[a2] - lo[a2]) / g))
        nrm = [0.0, 0.0, 0.0]
        nrm[ax] = float(sg)
        nrm = tuple(nrm)
        nw = xform(nrm, True) if xform else nrm
        for i in range(n1):
            for j in range(n2):
                q = []
                for di, dj in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    p = [0.0, 0.0, 0.0]
                    p[ax] = hi[ax] if sg > 0 else lo[ax]
                    p[a1] = lo[a1] + (hi[a1] - lo[a1]) * (i + di) / n1
                    p[a2] = lo[a2] + (hi[a2] - lo[a2]) * (j + dj) / n2
                    p = tuple(p)
                    q.append((xform(p) if xform else p, (di, dj)))
                ids = [m.vert(p, nw, uvf(uv[0], uv[1])) for p, uv in q]
                pa, pb, pc = q[0][0], q[1][0], q[2][0]
                if B.dot(B.cross(B.sub(pb, pa), B.sub(pc, pa)), nw) < 0:
                    m.tri(ids[0], ids[2], ids[1])
                    m.tri(ids[0], ids[3], ids[2])
                else:
                    m.tri(ids[0], ids[1], ids[2])
                    m.tri(ids[0], ids[2], ids[3])
    return m


def _bx(c, s):
    """(tam, kich thuoc day du) -> (lo, hi)."""
    return (tuple(c[i] - s[i] / 2 for i in range(3)), tuple(c[i] + s[i] / 2 for i in range(3)))


def gorilla_block_head(B, hp, hc):
    """dau khi dot khoi hop (toa do HRP, tam hc). hp: Palette dau."""
    cells = {k: hp.reserve(stud_painter(v), ncells=1) for k, v in (("fur", GB_COL["fur"]), ("tan", GB_COL["tan"]))}
    amber, dark, white = hp.uv("#E0A43A"), hp.uv(GB_COL["dark"]), hp.uv("#F2EEE4")
    m = B.Mesh()

    K = 1.15  # dau khi dot (GPT: nho tuong doi so voi than)

    def box(c, s, uvf, faces="UDFBLR"):
        lo, hi = _bx(tuple(hc[i] + c[i] * K for i in range(3)), tuple(x * K for x in s))
        stud_box(B, m, lo, hi, uvf if callable(uvf) else (lambda u, v, uv=uvf: uv), faces=faces)
    box((0, -0.04, 0.02), (1.22, 1.0, 1.12), cells["fur"])          # khoi dau
    box((0, 0.6, 0.12), (0.98, 0.36, 0.86), cells["fur"])           # choc dinh (cao, lui sau)
    box((0, 0.25, -0.58), (1.18, 0.2, 0.26), cells["fur"])          # go may day, ha thap
    for sx in (-1, 1):
        box((sx * 0.13, 0.15, -0.64), (0.24, 0.14, 0.2), cells["fur"])  # dau may cup vao giua (chu V cau co)
    box((0, -0.2, -0.55), (0.96, 0.7, 0.04), cells["tan"], "F")     # mang mat sang
    for sx in (-1, 1):
        box((sx * 0.7, 0.04, 0.12), (0.18, 0.36, 0.34), cells["fur"])  # tai
        box((sx * 0.27, 0.06, -0.585), (0.26, 0.13, 0.03), amber, "F")  # mat hep ho phach
        box((sx * 0.25, 0.05, -0.605), (0.08, 0.1, 0.02), dark, "F")     # con nguoi nho
    box((0, -0.18, -0.74), (0.62, 0.36, 0.34), cells["tan"])        # mom
    for sx in (-1, 1):
        box((sx * 0.11, -0.07, -0.915), (0.13, 0.09, 0.02), dark, "F")  # lo mui to
    box((0, -0.29, -0.915), (0.5, 0.15, 0.02), dark, "F")           # mieng gam
    box((0, -0.235, -0.93), (0.42, 0.035, 0.02), white, "F")        # ham rang tren
    for sx in (-1, 1):
        box((sx * 0.17, -0.27, -0.935), (0.06, 0.09, 0.02), white, "F")  # rang nanh
    box((0, -0.46, -0.58), (0.86, 0.24, 0.32), cells["tan"])        # ham duoi
    return m


def gorilla_body(B, bp, rec):  # noqa: F811 (ban khoi hop; bp = Palette than)
    v = rec["v"]
    shorts, trim = v.get("s", "#212121"), v.get("t", "#FFD54F")
    fur = bp.reserve(stud_painter(GB_COL["fur"]), ncells=1)
    tan = bp.reserve(stud_painter(GB_COL["tan"]), ncells=1)
    sh_c = bp.reserve(stud_painter(shorts), ncells=1)
    tr_c = bp.reserve(stud_painter(trim), ncells=1)
    tilt = -math.radians(18)
    piv = (0.0, -0.75, 0.1)
    ca, sa = math.cos(tilt), math.sin(tilt)

    def hunch(p, is_n=False):
        if is_n:
            return B.norm((p[0], p[1] * ca - p[2] * sa, p[1] * sa + p[2] * ca))
        y, z = p[1] - piv[1], p[2] - piv[2]
        return (p[0], piv[1] + y * ca - z * sa, piv[2] + y * sa + z * ca)
    out = {k: B.Mesh() for k in ("UpperTorso", "LowerTorso")}
    stud_box(B, out["UpperTorso"], *_bx((0, 0.2, 0.05), (2.1, 1.7, 1.3)), fur, xform=hunch)          # than + vai
    stud_box(B, out["UpperTorso"], *_bx((0, 1.1, 0.25), (1.6, 0.3, 0.9)), fur, xform=hunch)          # buou vai
    stud_box(B, out["UpperTorso"], *_bx((0, 0.1, -0.62), (1.3, 1.2, 0.04)), tan, xform=hunch, faces="F")  # nguc sang
    stud_box(B, out["LowerTorso"], *_bx((0, -1.05, 0.15), (1.8, 0.8, 1.3)), sh_c)                     # quan
    stud_box(B, out["LowerTorso"], *_bx((0, -0.68, 0.15), (1.84, 0.1, 1.34)), tr_c, faces="FBLR")    # cap quan mau doi
    for side, sx in (("Right", 1), ("Left", -1)):
        for k in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"):
            out[side + k] = B.Mesh()
        x = sx * 1.42
        stud_box(B, out[side + "UpperArm"], *_bx((x, 0.35, -0.2), (0.86, 1.3, 0.86)), fur)
        stud_box(B, out[side + "LowerArm"], *_bx((x + sx * 0.04, -1.35, -0.34), (0.92, 2.1, 0.92)), fur)
        stud_box(B, out[side + "LowerArm"], *_bx((x + sx * 0.04, -2.2, -0.34), (0.96, 0.16, 0.96)), tr_c, faces="FBLR")  # bang co tay
        stud_box(B, out[side + "Hand"], *_bx((x + sx * 0.04, -2.84, -0.4), (0.98, 0.7, 1.0)), tan)      # nam tay chong dat
        stud_box(B, out[side + "UpperLeg"], *_bx((sx * 0.48, -1.75, 0.3), (0.8, 0.7, 0.86)), fur)
        stud_box(B, out[side + "LowerLeg"], *_bx((sx * 0.48, -2.55, 0.3), (0.76, 0.9, 0.8)), fur)
        stud_box(B, out[side + "Foot"], *_bx((sx * 0.5, -3.08, 0.05), (0.72, 0.22, 1.0)), tan)
    return out


# ===========================================================================
# KHI DOT V6 (GPT 2026-12-02 lan 3): khung dung o tu the DUNG (gan R15 trung tinh) voi ty le + co bap khi dot;
# dang chong tay (than chui 30-35 do, nam tay cham dat, goi co) do animation "IdleGorilla" tao ra, khi nem thi
# dung day bang animation nem chung. Tay ~1.5 lan chan nho vai treo + than chui, khong keo dai qua muc.
# ===========================================================================
GORILLA_HEAD_OFF = (0.0, -0.12, -0.32)
GORILLA_JOINTS = {  # khop R15 (toa do HRP, uoc luong tu PART_CENTER) - dung cho mo phong dang chong tay
    "waist": (0.0, -0.6, 0.0), "neck": (0.0, 1.0, 0.0), "shoulder": (1.5, 0.8, 0.0), "elbow": (1.55, -0.3, 0.0),
    "wrist": (1.6, -1.9, 0.0), "hip": (0.55, -1.0, 0.1), "knee": (0.55, -2.0, 0.1), "ankle": (0.55, -2.85, 0.1)}
GORILLA_IDLE = {"crouch": 0.45, "tilt": 40, "arm": 52, "elbow": 6, "spread": 8, "head": -46}


def gorilla_body(B, bp, rec):  # noqa: F811 (ban V6)
    v = rec["v"]
    shorts, trim = v.get("s", "#212121"), v.get("t", "#FFD54F")
    fur = bp.reserve(stud_painter(GB_COL["fur"]), ncells=1)
    tan = bp.reserve(stud_painter(GB_COL["tan"]), ncells=1)
    sh_c = bp.reserve(stud_painter(shorts), ncells=1)
    tr_c = bp.reserve(stud_painter(trim), ncells=1)
    out = {k: B.Mesh() for k in ("UpperTorso", "LowerTorso")}

    def bx(part, c, s, cell, faces="UDFBLR"):
        stud_box(B, out[part], *_bx(c, s), cell, faces=faces)
    # than tren: nguc/vai rat to, buou gay (co thang), nguc 2 mang sang
    bx("UpperTorso", (0, 0.15, 0.05), (2.6, 1.6, 1.5), fur)
    bx("UpperTorso", (0, 1.02, 0.22), (1.4, 0.42, 0.9), fur)            # co thang / buou gay
    for sx in (-1, 1):
        bx("UpperTorso", (sx * 0.43, 0.42, -0.78), (0.8, 0.56, 0.12), tan)  # 2 mang nguc
    bx("UpperTorso", (0, -0.3, -0.73), (1.2, 0.5, 0.06), tan, "F")      # bung
    # than duoi: quan + cap mau doi + mong
    bx("LowerTorso", (0, -1.0, 0.1), (1.75, 0.85, 1.3), sh_c)
    bx("LowerTorso", (0, -0.62, 0.1), (1.79, 0.1, 1.34), tr_c, "FBLR")
    bx("LowerTorso", (0, -1.0, 0.8), (1.1, 0.4, 0.14), sh_c)             # mong
    for side, sx in (("Right", 1), ("Left", -1)):
        for k in ("UpperArm", "LowerArm", "Hand", "UpperLeg", "LowerLeg", "Foot"):
            out[side + k] = B.Mesh()
        x = sx * 1.6
        bx(side + "UpperArm", (x, 0.25, 0.0), (0.98, 1.3, 0.98), fur)
        bx(side + "UpperArm", (x + sx * 0.02, 0.82, 0.0), (1.12, 0.5, 1.12), fur)   # vai (deltoid)
        bx(side + "UpperArm", (x, 0.15, -0.5), (0.5, 0.55, 0.12), fur)             # bap tay truoc
        bx(side + "LowerArm", (x + sx * 0.04, -1.0, -0.02), (1.06, 1.45, 1.06), fur)
        bx(side + "LowerArm", (x + sx * 0.04, -1.35, -0.02), (1.22, 0.62, 1.2), fur)  # cang tay phinh (to hon bap tay)
        bx(side + "LowerArm", (x + sx * 0.04, -1.68, -0.02), (1.12, 0.12, 1.12), tr_c, "FBLR")  # bang co tay
        bx(side + "Hand", (x + sx * 0.04, -2.05, -0.06), (1.0, 0.56, 1.04), tan)       # nam tay
        bx(side + "Hand", (x + sx * 0.04, -2.36, -0.18), (1.0, 0.12, 0.6), tan)        # mat khop ngon (cham dat)
        bx(side + "UpperLeg", (sx * 0.55, -1.55, 0.12), (0.96, 0.95, 1.0), sh_c)
        bx(side + "LowerLeg", (sx * 0.55, -2.45, 0.12), (0.86, 0.85, 0.9), fur)
        bx(side + "Foot", (sx * 0.55, -3.0, -0.05), (0.9, 0.38, 1.2), tan)
    return out


def _rot_tilt(p, piv, deg):
    """xoay quanh truc X qua piv; deg > 0 = chui ve truoc (phan tren di ve -Z)."""
    t = math.radians(deg)
    y, z = p[1] - piv[1], p[2] - piv[2]
    return (p[0], piv[1] + y * math.cos(t) + z * math.sin(t), piv[2] - y * math.sin(t) + z * math.cos(t))


def _rot_z(p, piv, deg):
    t = math.radians(deg)
    x, y = p[0] - piv[0], p[1] - piv[1]
    return (piv[0] + x * math.cos(t) - y * math.sin(t), piv[1] + x * math.sin(t) + y * math.cos(t), p[2])


def gorilla_pose_point(part, p, pose=None, is_n=False):
    """mo phong dang chong tay (de xem truoc trong Blender, khong dung trong game)."""
    P = pose or GORILLA_IDLE
    J = GORILLA_JOINTS
    o = (0.0, 0.0, 0.0)
    if is_n:  # phap tuyen: xoay quanh goc toa do
        q = _pose_chain(part, p, P, J, normal=True)
        return q
    return _pose_chain(part, p, P, J)


def _pose_chain(part, p, P, J, normal=False):
    side = 1 if part.startswith("Right") else -1
    piv = (lambda q: (0.0, 0.0, 0.0)) if normal else (lambda q: q)
    c = P["crouch"]
    L = 2.0
    th = math.degrees(math.acos(max(-1.0, min(1.0, (L - c) / L))))
    sx = lambda j: (J[j][0] * side, J[j][1], J[j][2])  # noqa: E731
    if part.endswith(("UpperLeg", "LowerLeg", "Foot")):
        hip, knee, ank = sx("hip"), sx("knee"), sx("ankle")
        k2 = _rot_tilt(knee, hip, -th)
        if part.endswith("Foot"):  # ban chan giu phang, di theo co chan
            a2 = _rot_tilt(_rot_tilt(ank, hip, -th), k2, 2 * th)
            return p if normal else (p[0], p[1] + a2[1] - ank[1] - c, p[2] + a2[2] - ank[2])
        q = _rot_tilt(p, piv(hip), -th)
        if part.endswith("LowerLeg"):
            q = _rot_tilt(q, piv(k2), 2 * th)
        return q if normal else (q[0], q[1] - c, q[2])
    q = p
    if part.endswith(("UpperArm", "LowerArm", "Hand")):
        if part.endswith(("LowerArm", "Hand")):
            q = _rot_tilt(q, piv(sx("elbow")), -P["elbow"])
        q = _rot_tilt(q, piv(sx("shoulder")), -P["arm"])
        q = _rot_z(q, piv(sx("shoulder")), side * P["spread"])
    if part == "Head":
        q = _rot_tilt(q, piv(J["neck"]), P["head"])
    if part != "LowerTorso":
        q = _rot_tilt(q, piv(J["waist"]), P["tilt"])
    if normal:
        return q
    return (q[0], q[1] - c, q[2])


# ===========================================================================
# DAU KHOI CHO 12 CON THU (2026-12-02, cung phong cach khi dot V6: khoi hop tron, khong dan len dau nguoi).
# Moi loai = danh sach khoi (tam, kich thuoc day du, mau) quanh tam dau (0,0,0), -Z truoc. Mat cung la khoi.
# Mau: F long (Catalog k), L sang, D toi, va mau rieng (hex).
# ===========================================================================
def _eye(x, y, z, w=0.16, h=0.2, iris="#1E1F24", glint=True, slit=None):
    out = [((x, y, z - 0.015), (w, h, 0.03), iris)]
    if slit:
        out.append(((x, y, z - 0.032), (w * 0.28, h * 0.9, 0.02), slit))
    if glint:
        out.append(((x - w * 0.22, y + h * 0.22, z - 0.035), (w * 0.3, w * 0.3, 0.02), "#FFFFFF"))
    return out


def _ear_stack(sx, x, y, z, w, n=3, step=0.15, col="F", lean=0.0):
    """tai nhon bang cac khoi chong nhau nho dan (kieu Roblox)."""
    return [((sx * (x + lean * i), y + i * step, z), (w * (1 - i / (n + 0.5)), step + 0.02, 0.2), col) for i in range(n)]


def _spec_block_head(kind, k):
    E = []
    F0 = -0.6  # mat truoc khoi dau chuan
    if kind == "Duck":  # theo anh mau GPT (duck_gpt_concept.png): mo to 2 lop HA ra thay mieng do, ma phung nho ra, chom long
        E += [((0, 0.02, 0.0), (1.2, 1.12, 1.12), "F"),
              ((0, -0.04, -0.76), (0.96, 0.24, 0.44), "#FF8F1F"),           # mo tren
              ((0, -0.21, -0.7), (0.74, 0.12, 0.3), "#C62F3A"),             # mieng ha (do)
              ((0, -0.34, -0.72), (0.8, 0.16, 0.34), "#F07818"),            # mo duoi
              ((0, -0.24, -0.86), (0.42, 0.05, 0.02), "#FF6F8A")]           # luoi
        E += [((-0.12, 0.66, 0.05), (0.16, 0.22, 0.16), "F"), ((0.04, 0.72, 0.02), (0.16, 0.32, 0.16), "F"),
              ((0.16, 0.86, 0.0), (0.12, 0.2, 0.12), "F")]                  # chom long
        for sx in (-1, 1):
            E += [((sx * 0.5, -0.14, -0.6), (0.24, 0.24, 0.16), "#F3D57E")]  # ma phung (nho ra truoc)
            E += _eye(sx * 0.27, 0.24, -0.56, w=0.18, h=0.26)
    elif kind == "Cat":
        E += [((0, -0.05, 0), (1.2, 1.1, 1.1), "F")]
        for sx in (-1, 1):
            E += _ear_stack(sx, 0.36, 0.58, 0.0, 0.36)
            E += [((sx * 0.36, 0.66, -0.115), (0.16, 0.16, 0.02), "#F29BB0")]
            E += _eye(sx * 0.26, 0.08, -0.55, w=0.18, h=0.2, iris="#8BC34A", glint=False, slit="#1E1F24")
            E += [((sx * 0.48, -0.22 + d, -0.63), (0.34, 0.025, 0.02), "#2A2526") for d in (-0.05, 0.04)]
        E += [((0, -0.26, -0.6), (0.56, 0.3, 0.12), "L"), ((0, -0.13, -0.67), (0.14, 0.09, 0.04), "#F29BB0"),
              ((0, -0.3, -0.665), (0.18, 0.03, 0.02), "#2A2526")]
    elif kind == "Dog":
        E += [((0, 0, 0), (1.15, 1.1, 1.1), "F"), ((0, -0.22, -0.75), (0.62, 0.42, 0.45), "L"),
              ((0, -0.05, -0.99), (0.26, 0.16, 0.1), "#1E1F24"), ((0, -0.38, -0.98), (0.22, 0.04, 0.02), "#2A2526"),
              ((0.08, -0.47, -0.92), (0.16, 0.14, 0.06), "#F06A86")]
        for sx in (-1, 1):
            E += [((sx * 0.68, 0.02, 0.05), (0.22, 0.62, 0.42), "D")]
            E += _eye(sx * 0.24, 0.16, -0.55)
    elif kind == "Hamster":
        E += [((0, -0.05, 0), (1.3, 1.1, 1.15), "F"), ((0, -0.22, -0.6), (0.44, 0.26, 0.06), "L"),
              ((0, -0.13, -0.64), (0.11, 0.07, 0.03), "#F29BB0"), ((0, -0.34, -0.64), (0.14, 0.12, 0.03), "#FFFFFF")]
        for sx in (-1, 1):
            E += [((sx * 0.52, -0.26, -0.42), (0.36, 0.34, 0.32), "L"), ((sx * 0.38, 0.58, 0.05), (0.28, 0.24, 0.12), "F"),
                  ((sx * 0.38, 0.58, -0.015), (0.15, 0.13, 0.02), "#F29BB0")]
            E += _eye(sx * 0.27, 0.1, -0.575, w=0.15, h=0.17)
    elif kind == "Panda":
        E += [((0, -0.05, 0), (1.2, 1.1, 1.1), "#F5F5F5"), ((0, -0.28, -0.6), (0.52, 0.3, 0.14), "#E4E4E4"),
              ((0, -0.15, -0.69), (0.2, 0.11, 0.04), "#1E1F24"), ((0, -0.33, -0.675), (0.16, 0.03, 0.02), "#2A2526")]
        for sx in (-1, 1):
            E += [((sx * 0.42, 0.58, 0.05), (0.32, 0.3, 0.2), "#1E1F24"), ((sx * 0.27, 0.06, -0.565), (0.34, 0.32, 0.03), "#1E1F24")]
            E += _eye(sx * 0.27, 0.08, -0.585, w=0.12, h=0.13, iris="#FFFFFF", glint=False)
            E += [((sx * 0.27, 0.07, -0.605), (0.06, 0.08, 0.02), "#1E1F24")]
    elif kind == "Penguin":
        E += [((0, 0, 0), (1.2, 1.15, 1.15), "F")]
        for sx in (-1, 1):
            E += [((sx * 0.22, 0.02, -0.585), (0.42, 0.62, 0.03), "#FAFAFA")]
            E += _eye(sx * 0.22, 0.1, -0.6, w=0.14, h=0.17)
        E += [((0, -0.32, -0.585), (0.82, 0.3, 0.03), "#FAFAFA"),
              ((0, -0.1, -0.71), (0.32, 0.18, 0.26), "#FF9800"), ((0, -0.12, -0.9), (0.18, 0.12, 0.16), "#F57C00")]
    elif kind == "Bunny":
        E += [((0, -0.05, 0), (1.15, 1.1, 1.1), "F"), ((0, -0.24, -0.6), (0.46, 0.26, 0.1), "L"),
              ((0, -0.14, -0.66), (0.13, 0.08, 0.03), "#F29BB0"), ((0, -0.36, -0.66), (0.16, 0.13, 0.03), "#FFFFFF")]
        for sx in (-1, 1):
            E += [((sx * 0.22, 0.98, 0.05), (0.24, 0.8, 0.14), "F"), ((sx * 0.22, 0.98, -0.025), (0.12, 0.64, 0.02), "#F29BB0"),
                  ((sx * 0.36, -0.16, -0.565), (0.14, 0.07, 0.02), "#F7B6C6")]
            E += _eye(sx * 0.24, 0.12, -0.55)
    elif kind == "Fox":
        E += [((0, 0, 0.05), (1.2, 1.05, 1.05), "F"), ((0, -0.18, -0.72), (0.5, 0.28, 0.56), "F"),
              ((0, -0.35, -0.7), (0.52, 0.14, 0.52), "#FAFAFA"), ((0, -0.1, -1.0), (0.16, 0.12, 0.08), "#1E1F24")]
        for sx in (-1, 1):
            E += _ear_stack(sx, 0.34, 0.56, 0.05, 0.4, n=4, step=0.15, lean=0.02)
            E += [((sx * 0.4, 1.12, 0.05), (0.12, 0.12, 0.2), "#1E1F24"), ((sx * 0.35, 0.66, -0.06), (0.18, 0.2, 0.02), "#FAFAFA"),
                  ((sx * 0.5, -0.24, -0.46), (0.3, 0.32, 0.14), "#FAFAFA")]
            E += _eye(sx * 0.25, 0.1, -0.5, w=0.2, h=0.12, iris="#E0A43A", glint=False, slit="#1E1F24")
            E += [((sx * 0.25, 0.2, -0.53), (0.24, 0.05, 0.04), "D")]
    elif kind == "Kangaroo":
        E += [((0, 0.05, 0.05), (1.05, 1.05, 1.1), "F"), ((0, -0.13, -0.76), (0.56, 0.42, 0.62), "F"),
              ((0, -0.32, -0.74), (0.5, 0.16, 0.56), "L"), ((0, -0.02, -1.07), (0.22, 0.13, 0.06), "#1E1F24"),
              ((0, -0.3, -1.03), (0.2, 0.03, 0.02), "#2A2526")]
        for sx in (-1, 1):
            E += [((sx * 0.34, 0.72, 0.1), (0.26, 0.32, 0.14), "F"), ((sx * 0.46, 1.0, 0.1), (0.22, 0.32, 0.12), "F"),
                  ((sx * 0.42, 0.86, 0.035), (0.12, 0.4, 0.02), "L")]
            E += _eye(sx * 0.24, 0.2, -0.5)
    elif kind == "Croc":
        E += [((0, -0.05, 0.15), (1.15, 0.85, 1.0), "F"), ((0, -0.24, -0.72), (0.86, 0.3, 0.98), "F"),
              ((0, -0.44, -0.7), (0.8, 0.12, 0.92), "L")]
        for sx in (-1, 1):
            E += [((sx * 0.26, 0.45, -0.18), (0.3, 0.22, 0.28), "F")]
            E += _eye(sx * 0.26, 0.47, -0.32, w=0.2, h=0.13, iris="#E8D04A", glint=False, slit="#1E1F24")
            E += [((sx * 0.11, -0.08, -1.2), (0.09, 0.03, 0.07), "#1E1F24")]
            E += [((sx * 0.41, -0.41, -0.35 - i * 0.15), (0.04, 0.09, 0.06), "#FAFAFA") for i in range(6)]
            E += [((sx * 0.36, -0.36, -1.18), (0.05, 0.1, 0.05), "#FAFAFA")]
    elif kind == "Shark":
        E += [((0, 0, 0), (1.2, 1.15, 1.2), "F"), ((0, 0.02, -0.74), (0.9, 0.5, 0.4), "F"), ((0, 0.06, -1.04), (0.56, 0.34, 0.26), "F"),
              ((0, -0.36, -0.58), (1.1, 0.45, 0.06), "#ECEFF1"), ((0, -0.34, -0.62), (0.82, 0.14, 0.03), "#2A2526"),
              ((0, 0.72, 0.18), (0.12, 0.26, 0.52), "D"), ((0, 0.96, 0.3), (0.12, 0.26, 0.34), "D"), ((0, 1.16, 0.42), (0.12, 0.2, 0.18), "D")]
        E += [((x, -0.29, -0.65), (0.07, 0.06, 0.02), "#FFFFFF") for x in (-0.33, -0.2, -0.07, 0.07, 0.2, 0.33)]
        for sx in (-1, 1):
            E += _eye(sx * 0.44, 0.14, -0.6, w=0.14, h=0.14)
            E += [((sx * 0.61, 0.0, z), (0.03, 0.34, 0.05), "#37474F") for z in (0.05, 0.2, 0.35)]
    elif kind == "Dragon":
        gold = "#FFD54F"
        E += [((0, 0, 0), (1.15, 1.05, 1.1), "F"), ((0, -0.2, -0.75), (0.76, 0.44, 0.6), "F"),
              ((0, -0.4, -0.72), (0.66, 0.12, 0.56), "L"), ((0, -0.32, -1.06), (0.5, 0.04, 0.02), "#2A2526")]
        for sx in (-1, 1):
            E += [((sx * 0.14, -0.04, -1.06), (0.1, 0.06, 0.02), "#1E1F24"),
                  ((sx * 0.27, 0.3, -0.52), (0.38, 0.12, 0.25), "D"),
                  ((sx * 0.32, 0.6, 0.25), (0.16, 0.16, 0.42), gold), ((sx * 0.38, 0.72, 0.56), (0.13, 0.13, 0.32), gold),
                  ((sx * 0.42, 0.82, 0.78), (0.09, 0.09, 0.2), gold),
                  ((sx * 0.22, -0.3, -1.05), (0.05, 0.08, 0.03), "#FFFFFF")]
            E += _eye(sx * 0.27, 0.15, -0.55, w=0.22, h=0.12, iris=gold, glint=False, slit="#1E1F24")
        E += [((0, y, z), (0.1, 0.18, 0.14), gold) for y, z in ((0.6, -0.12), (0.6, 0.18), (0.54, 0.44))]
    elif kind == "Rhino":  # theo anh mau GPT: mom to cao toi duoi mat, mat ngay tren mom duoi go may day, sung moc tu dau mom
        ivory, dk = "#E9E2CF", "#2A2526"
        E += [((0, 0.05, 0.02), (1.17, 1.07, 1.12), "F"), ((0, -0.2, -0.84), (1.0, 0.64, 0.64), "F"),
              ((0, -0.5, -0.82), (0.92, 0.1, 0.58), "D"),
              ((0, 0.2, -0.93), (0.22, 0.16, 0.44), ivory), ((0, 0.36, -0.89), (0.19, 0.18, 0.32), ivory),
              ((0, 0.53, -0.84), (0.15, 0.18, 0.22), ivory), ((0, 0.68, -0.79), (0.1, 0.14, 0.13), ivory),
              ((0, 0.79, -0.75), (0.06, 0.1, 0.07), ivory),                                # sung lon: det, nhon dan, nga ra sau
              ((0, 0.66, -0.42), (0.2, 0.22, 0.2), ivory), ((0, 0.83, -0.4), (0.1, 0.12, 0.1), ivory),     # sung nho
              ((0, -0.38, -1.165), (0.7, 0.04, 0.02), dk)]
        for sx in (-1, 1):
            E += [((sx * 0.42, 0.68, 0.1), (0.26, 0.38, 0.2), "F"), ((sx * 0.45, 0.95, 0.1), (0.16, 0.2, 0.14), "F"),
                  ((sx * 0.42, 0.7, -0.005), (0.13, 0.26, 0.02), "L"),
                  ((sx * 0.33, 0.34, -0.62), (0.36, 0.13, 0.2), "D"), ((sx * 0.13, 0.27, -0.64), (0.18, 0.12, 0.2), "D"),  # go may cau
                  ((sx * 0.25, 0.0, -1.165), (0.13, 0.09, 0.02), dk),                       # lo mui o mep tren mom
                  ((sx * 0.18, -0.34, -1.17), (0.1, 0.07, 0.02), "#FFFFFF")]                 # 2 rang
            E += [((sx * 0.31, 0.19, -0.555), (0.17, 0.11, 0.03), "#E8E8E8")]
            E += _eye(sx * 0.27, 0.185, -0.57, w=0.08, h=0.09, glint=False)            # mat trang, con nguoi lech vao trong (gian)
    return E


BLOCK_HEADS = {"Duck", "Cat", "Dog", "Hamster", "Panda", "Penguin", "Bunny", "Fox", "Kangaroo", "Croc", "Shark", "Dragon", "Rhino"}


def block_head(B, hp, hc, rec):
    """dau khoi cua loai rec["head"] (toa do HRP, tam hc). hp: Palette dau (du cho cho nhieu mau)."""
    k = rec["v"]["k"]
    cols = {"F": k, "L": _mix(k, "#FFFFFF", 0.55), "D": _shade(k, 0.68)}
    K, lift = {"Rhino": (1.18, 0.1), "Duck": (1.3, 0.1)}.get(rec["head"], (1.0, 0.0))  # dau to hon cho loai than to
    m = B.Mesh()
    for c, s, col in _spec_block_head(rec["head"], k):
        hexs = cols.get(col, col)
        lo, hi = _bx((hc[0] + c[0] * K, hc[1] + lift + c[1] * K, hc[2] + c[2] * K), tuple(x * K for x in s))
        stud_box(B, m, lo, hi, (lambda u, v, uv=hp.uv(hexs): uv), g=10.0)
    return m


if __name__ == "__main__":
    for r in parse_catalog():
        if r["head"] == "Human":
            print(key_for(r), r["name"], r["v"].get("h"), r["v"].get("f"), r["v"].get("a"), "look" if r["has_look"] else "")
