"""
Offline test cho thuật toán tuyển quân (bản Python bám sát src/ReplicatedStorage/Shared/Recruitment.lua).
Đọc bảng tỉ lệ thật từ Config/Hoops.lua và catalog từ Config/Catalog.lua.
Lưu ý: đây là bản viết lại của thuật toán, KHÔNG chạy code Lua. Test Lua thật: tools/DevTestRecruitment.lua trong Studio.

Chạy: python tools/test_recruitment.py
"""

import math
import os
import random
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CFG = os.path.join(ROOT, "src", "ReplicatedStorage", "Shared", "Config")
ORDER = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine"]

hoops_src = open(os.path.join(CFG, "Hoops.lua"), encoding="utf-8").read()
HOOPS = [
    (int(t), [float(x) for x in w.split(",")])
    for t, w in re.findall(r"tier = (\d+),.*?weights = \{ ([\d., ]+) \}", hoops_src, re.S)
]
EXPONENT = float(re.search(r"LUCK_EXPONENT_PER_RANK = ([\d.]+)", hoops_src).group(1))
catalog_src = open(os.path.join(CFG, "Catalog.lua"), encoding="utf-8").read()
CATALOG = re.findall(r'\{ id = "(\d{3})", name = "([^"]+)", group = \w, rarity = "(\w+)"', catalog_src)
BY_RARITY = {r: [c for c in CATALOG if c[2] == r] for r in ORDER}


def effective_weights(tier, luck=1.0):
    weights = HOOPS[tier - 1][1]
    # bậc i: Common 0 .. Divine 7; nhân luck ^ (i * EXPONENT) cho rarity đã mở (khớp Recruitment.lua)
    raw = [w * luck ** (i * EXPONENT) if (w > 0 and i > 0) else w for i, w in enumerate(weights)]
    total = sum(raw)
    return [w / total * 100 for w in raw]


def roll_rarity(rng, tier, luck=1.0):
    w = effective_weights(tier, luck)
    r = rng.random() * 100
    acc, last = 0.0, None
    for i, x in enumerate(w):
        if x > 0:
            acc += x
            last = ORDER[i]
            if r < acc:
                return ORDER[i]
    return last


passed = failed = 0


def check(cond, msg):
    global passed, failed
    if cond:
        passed += 1
    else:
        failed += 1
        print("FAIL:", msg)


check(len(HOOPS) == 12, f"hoops parsed {len(HOOPS)}")
check(len(CATALOG) == 148, f"catalog parsed {len(CATALOG)}")
ids = [int(c[0]) for c in CATALOG]
check(len(set(ids)) == len(ids), "duplicate ids")
check(len({c[1] for c in CATALOG}) == len(CATALOG), "duplicate names")
check(set(ids) == set(range(1, 161)) - set(range(65, 77)), "ids must be 001..160 minus retired 065..076")
for tier, w in HOOPS:
    check(abs(sum(w) - 100) < 1e-9, f"tier {tier} sum {sum(w)}")
    for i, x in enumerate(w):
        if x > 0:
            check(len(BY_RARITY[ORDER[i]]) > 0, f"tier {tier} rolls {ORDER[i]} but catalog has none")
    for luck in (0.75, 1, 1.5, 2, 100):
        ew = effective_weights(tier, luck)
        check(abs(sum(ew) - 100) < 1e-9, f"tier {tier} luck {luck} sum {sum(ew)}")
        for i, x in enumerate(w):
            if x == 0:
                check(ew[i] == 0, f"tier {tier} luck {luck} unlocked zero-weight {ORDER[i]}")

rng = random.Random(12345)
check(all(roll_rarity(rng, 1, 100) == "Common" for _ in range(5000)), "tier 1 must always be Common")

N = 200_000
for tier in (3, 6, 8, 12):
    counts = {r: 0 for r in ORDER}
    for _ in range(N):
        counts[roll_rarity(rng, tier)] += 1
    parts = []
    for i, r in enumerate(ORDER):
        exp = HOOPS[tier - 1][1][i]
        obs = counts[r] / N * 100
        sd = math.sqrt(exp / 100 * (1 - exp / 100) / N) * 100
        check(abs(obs - exp) <= 4 * sd + 0.02, f"tier {tier} {r} exp {exp} obs {obs:.3f}")
        if exp > 0:
            parts.append(f"{r[:3]} {obs:.2f}/{exp:g}")
    print(f"tier {tier:>2} (obs/exp %): " + "  ".join(parts))

print(f"luck exponent per rank: {EXPONENT}")
w1, w2 = effective_weights(6, 1), effective_weights(6, 2)
print(f"tier 6 with Perfect luck x2: Common {w1[0]:.2f}% -> {w2[0]:.2f}%, Legendary {w1[4]:.2f}% -> {w2[4]:.2f}%")
check(w2[0] < w1[0] and w2[4] > w1[4], "luck should shift odds upward")
# Theo bậc: với luck > 1, tỉ lệ (mới / gốc) phải tăng dần theo bậc rarity; luck < 1 thì ngược lại
for tier, w in HOOPS:
    for luck in (0.75, 1.5, 2):
        ew = effective_weights(tier, luck)
        ratios = [ew[i] / w[i] for i in range(8) if w[i] > 0]
        inc = all(b > a for a, b in zip(ratios, ratios[1:]))
        dec = all(b < a for a, b in zip(ratios, ratios[1:]))
        check(inc if luck > 1 else dec, f"tier {tier} luck {luck} ratios not monotonic by rank: {ratios}")
# Good (luck 1) phải trả về đúng bảng gốc
for tier, w in HOOPS:
    ew = effective_weights(tier, 1)
    check(all(abs(a - b) < 1e-9 for a, b in zip(ew, w)), f"tier {tier} luck 1 must equal base table")
# Mốc đã chốt khi chọn "theo bậc nhẹ"
if EXPONENT == 0.5:
    check(round(100 / effective_weights(12, 2)[7]) == 2697, "tier 12 Perfect Divine ~2,697 rolls")
    check(abs(effective_weights(6, 2)[4] - 2.246) < 0.01, "tier 6 Perfect Legendary ~2.25%")
# Kỳ vọng số lượt roll cho Divine ở tầng 12 (spec: ~10,000)
print(f"tier 12 Divine expected rolls: Bad {100 / effective_weights(12, 0.75)[7]:,.0f} | Good {100 / effective_weights(12, 1)[7]:,.0f} | Great {100 / effective_weights(12, 1.5)[7]:,.0f} | Perfect {100 / effective_weights(12, 2)[7]:,.0f}")

print(f"\nTESTS: {passed} passed, {failed} failed")
sys.exit(1 if failed else 0)
