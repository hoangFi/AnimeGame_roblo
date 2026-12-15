"""Mo phong toc do kiem tien cua nguoi choi MOI (tu 1 con Common), co che NPC tu tuyen quan (2026-12-04).
So lieu chep tu Config (Rarities, ShotResults, Hoops, Slots, Recruit) - doi config thi sua o day.
Gia dinh:
  - Moi cu NPC nem vao ro: Recruit.Chance ra 1 Baller, ca san cach nhau toi thieu Recruit.PlotCooldown giay.
    Rarity theo tang ro + luck theo ket qua cu nem (Great x1.5, Perfect x2).
  - Nang ro: tra cost + du Makes (cu NPC nem vao ro, cong don). LUU Y: code nang ro chua co trong game.
  - Mo slot: du Shots cua NPC + Cash. Mua tham: cai re nhat dang mua duoc truoc.
  - Luon xep cac Baller kiem nhieu nhat vao slot. Tien NPC tinh theo ky vong.
Chay: python tools/econ_sim.py [so lan chay] [so gio]
"""
import math
import random
import statistics
import sys

ORDER = ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine"]
INCOME = {"Common": (5, 3.2), "Uncommon": (9, 3.0), "Rare": (18, 2.8), "Epic": (40, 2.7),
          "Legendary": (220, 2.6), "Mythic": (600, 2.5), "Secret": (2000, 2.4), "Divine": (8000, 2.3)}
SHOT_TABLE = {"Common": (.35, .30, .20, .10, .05), "Uncommon": (.28, .28, .24, .12, .08),
              "Rare": (.20, .25, .30, .15, .10), "Epic": (.14, .18, .28, .22, .18),
              "Legendary": (.08, .12, .25, .30, .25), "Mythic": (.04, .08, .18, .30, .40),
              "Secret": (.01, .04, .10, .25, .60), "Divine": (0, .02, .08, .20, .70)}
MULT = (0, 0.5, 1, 1.5, 2.5)
LUCK = (0, 0.75, 1, 1.5, 2)  # Hoops.ShotLuck theo Miss..Perfect
HOOPS = [  # (cost, Makes can, weights %)
    (0, 0, (100, 0, 0, 0, 0, 0, 0, 0)),
    (250, 10, (80, 20, 0, 0, 0, 0, 0, 0)),
    (2500, 30, (55, 35, 10, 0, 0, 0, 0, 0)),
    (15000, 75, (40, 38, 20, 2, 0, 0, 0, 0)),
    (80000, 150, (25, 40, 29, 6, 0, 0, 0, 0)),
    (500000, 300, (15, 35, 35, 14, 1, 0, 0, 0)),
    (3000000, 500, (10, 25, 40, 22, 3, 0, 0, 0)),
    (20000000, 800, (5, 20, 42, 27.8, 5, 0.2, 0, 0)),
    (150000000, 1200, (3, 15, 40, 33, 8, 1, 0, 0)),
    (1000000000, 2000, (2, 10, 33, 40, 13, 1.95, 0.05, 0)),
    (10000000000, 3500, (1, 7, 27, 42, 19, 3.8, 0.2, 0)),
    (100000000000, 5000, (1, 4, 20, 45, 24, 5.49, 0.5, 0.01)),
]
SLOTS = [(0, 0), (10, 40), (30, 150), (70, 500), (140, 1500), (250, 4000), (400, 10000),
         (650, 25000), (1000, 60000), (1500, 150000)]  # (NPC Shots, Cash)
CHANCE, COOLDOWN = 0.2, 18


def per_sec(r):
    v, iv = INCOME[r]
    return v * sum(p * m for p, m in zip(SHOT_TABLE[r], MULT)) / iv


PS = {r: per_sec(r) for r in ORDER}
MADE = {r: (1 - SHOT_TABLE[r][0]) / INCOME[r][1] for r in ORDER}  # cu vao ro / giay


def roll_rarity(rng, tier, luck):
    w = [x * (luck ** (i * 0.5)) if (x > 0 and i > 0) else x for i, x in enumerate(HOOPS[tier][2])]
    return rng.choices(ORDER, weights=w)[0]


def simulate(horizon, rng, dt=1.0):
    t, cash, earned, shots, makes, tier, slots = 0.0, 0.0, 0.0, 0.0, 0.0, 0, 1
    inv = {r: 0 for r in ORDER}
    inv["Common"] = 1
    next_recruit = 0.0
    log = {}

    def team_of():
        team, left = [], slots
        for r in reversed(ORDER):
            k = min(inv[r], left)
            team += [r] * k
            left -= k
        return team

    team = team_of()

    def stats():
        return (sum(PS[r] for r in team), sum(1 / INCOME[r][1] for r in team), sum(MADE[r] for r in team))

    rate, srate, mrate = stats()
    while t < horizon:
        t += dt
        cash += rate * dt
        earned += rate * dt
        shots += srate * dt
        makes += mrate * dt
        changed = False
        if t >= next_recruit and rng.random() < 1 - math.exp(-mrate * CHANCE * dt):
            shooter = rng.choices(team, weights=[MADE[r] for r in team])[0]
            res = rng.choices((1, 2, 3, 4), weights=SHOT_TABLE[shooter][1:])[0]
            r = roll_rarity(rng, tier, LUCK[res])
            inv[r] += 1
            log.setdefault("first " + r, t)
            log["_recruits"] = log.get("_recruits", 0) + 1
            next_recruit = t + COOLDOWN
            changed = True
        while True:  # mua tham: cai re nhat
            opts = []
            if tier + 1 < len(HOOPS) and makes >= HOOPS[tier + 1][1]:
                opts.append((HOOPS[tier + 1][0], "hoop"))
            if slots < len(SLOTS) and shots >= SLOTS[slots][0]:
                opts.append((SLOTS[slots][1], "slot"))
            opts = [o for o in opts if o[0] <= cash]
            if not opts:
                break
            cost, kind = min(opts)
            cash -= cost
            if kind == "hoop":
                tier += 1
                log.setdefault("ro tang %d" % (tier + 1), t)
            else:
                slots += 1
                log.setdefault("slot %d" % slots, t)
                changed = True
        if changed:
            team = team_of()
            rate, srate, mrate = stats()
        for m in (1e3, 1e4, 1e5, 1e6, 1e7):
            if earned >= m:
                log.setdefault("kiem $%s" % fmt(m), t)
    log["_rate"] = rate
    return log


def fmt(x):
    for u, n in (("B", 1e9), ("M", 1e6), ("k", 1e3)):
        if x >= n:
            return ("%g" % (x / n)) + u
    return "%g" % x


def hm(s):
    s = int(s)
    return "%dh%02d" % (s // 3600, s % 3600 // 60) if s >= 3600 else "%dp%02d" % (s // 60, s % 60)


KEYS = ["slot 2", "ro tang 2", "kiem $1k", "slot 4", "ro tang 3", "first Rare", "kiem $10k", "slot 6",
        "ro tang 4", "first Epic", "kiem $100k", "ro tang 5", "slot 8", "slot 10", "kiem $1M", "ro tang 6",
        "first Legendary", "ro tang 7", "kiem $10M", "ro tang 8", "first Mythic"]

if __name__ == "__main__":
    RUNS = int(sys.argv[1]) if len(sys.argv) > 1 else 100
    HOURS = float(sys.argv[2]) if len(sys.argv) > 2 else 12
    print("Thu nhap moi con ($/s):", ", ".join("%s %.1f" % (r, PS[r]) for r in ORDER[:6]))
    rng = random.Random(7)
    logs = [simulate(HOURS * 3600, rng) for _ in range(RUNS)]
    print("\n== Nguoi choi moi, treo may lien tuc, %d lan chay, toi da %gh ==" % (RUNS, HOURS))
    print("%-16s %8s %8s %8s  %s" % ("moc", "nhanh", "trung vi", "cham", "dat duoc"))
    for k in KEYS:
        v = sorted(l[k] for l in logs if k in l)
        if not v:
            print("%-16s %8s %8s %8s  0%%" % (k, "-", "-", "-"))
            continue
        q = lambda p: v[min(len(v) - 1, int(p * len(v)))]
        print("%-16s %8s %8s %8s  %d%%" % (k, hm(q(.1)), hm(statistics.median(v)), hm(q(.9)), 100 * len(v) // RUNS))
    print("thu nhap cuoi (trung vi): $%.0f/s · tong unit tuyen duoc (trung vi): %d" % (
        statistics.median(l["_rate"] for l in logs), statistics.median(l.get("_recruits", 0) for l in logs)))
