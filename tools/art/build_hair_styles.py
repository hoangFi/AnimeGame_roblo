"""
Dung cac kieu toc ngan (hair_locks.STYLES) tren dau Street Rookie, render 4 goc moi kieu, gop bang.
Chay:  python tools/art/build_hair_styles.py [ten kieu ...]
Ra:    assets/hair_refs/_styles/<kieu>/ (nhan vat day du) va <kieu>_front|34|side|back.png, _styles_sheet.png
"""
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_cast as B  # noqa: E402
import hair_locks as HL  # noqa: E402
from PIL import Image  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "hair_refs", "_styles")
SKIN = B.CAST["rookie"]["skin"]
B.CAST["rookie"] = {k: v for k, v in B.CAST["rookie"].items() if k != "hair_mesh"}  # xem tung kieu tren dau Rookie tron (bo toc bacon)
args = sys.argv[1:]
ROUND = "--round" in args
if ROUND:  # thu dau bo tron hon (GPT: dinh 0.35-0.40, ham 0.20-0.25)
    B.HEAD_RC_TOP, B.HEAD_RC_BOT = 0.38, 0.22
    HL.set_head(0.38, 0.22)
    OUT = os.path.join(ROOT, "assets", "hair_refs", "_styles_round")
names = [a for a in args if not a.startswith("--")] or list(HL.STYLES.keys())
for name in names:
    B.HAIR_V2 = {"rookie": HL.style_entry(name, SKIN)}
    B.OUT = os.path.join(OUT, name)
    B.build("rookie")
    folder = os.path.join(OUT, name, "rookie")
    r = subprocess.run([r"D:\blender.exe", "-b", "--python", os.path.join(ROOT, "tools", "art", "blender_hair_preview.py"), "--",
                        name, OUT, folder], capture_output=True, text=True)
    print(name, "OK" if "hair_preview] done" in r.stdout else "LOI\n" + r.stdout[-600:] + r.stderr[-400:])

# bang gop: moi kieu 1 hang x 4 goc
W = 300
sheet = Image.new("RGB", (W * 4, W * len(names)), (255, 255, 255))
for r, name in enumerate(names):
    for c, v in enumerate(("front", "34", "side", "back")):
        f = os.path.join(OUT, "%s_hair_%s.png" % (name, v))
        if os.path.exists(f):
            sheet.paste(Image.open(f).convert("RGB").resize((W, W), Image.LANCZOS), (c * W, r * W))
sheet.save(os.path.join(OUT, "_styles_sheet.png"))
print("sheet", sheet.size)
