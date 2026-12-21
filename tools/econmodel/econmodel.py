#!/usr/bin/env python3
"""econmodel.py: what a whole run of a map pack pays, from the code's own formulas and the pack's real monsters.

For each pack's biggest set (Ultra-Violence, 90% kills, the map's Rank ceiling as the World Tier, every miniboss won):
Score lives, the share of Rank that comes from fights, where in a map the last miniboss comes, gun levels and gold.
"old" is the rule as of 2026-12-19, "new" the rule as of 2026-12-21 (design/ECONOMY.md 12). "by run" is the
level cost rule built 2026-12-21 (mapscan.zs Rescale), "levels" the one before it (by the health a map).
Usage: python3 -I econmodel.py doom2.wad pack...
"""
import sys, os, math, statistics as st
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "packscan"))
import packscan as ps
ED = [3004, 9, 65, 3001, 3002, 58, 3006, 3005, 71, 69, 3003, 66, 67, 68, 64, 16, 7, 84]
HP = dict(zip(ED, [44.5, 49.6, 101.6, 93.1, 239.6, 200, 100, 427, 423, 679, 1216, 304, 779, 709, 802, 5303, 4652, 50]))  # mapscan.zs H_XMVE
KILLS = 0.9
FILL = 18.5            # kills a full meter takes at x1 (bossfight.zs: 12 to 25)
PURCHASE = {0: 150, 1: 250, 2: 500}

def load(path):
    defs, maps = ps.Defs(), []
    b = open(path, "rb").read()
    if b[:4] in (b"IWAD", b"PWAD"): ps.scan_wad_bytes(b, defs, maps, "x")
    else: ps.scan_zip(ps.zipfile.ZipFile(path), defs, maps, "x")
    by = {m["name"]: m for m in maps}
    ch = max(ps.chains(list(by.values()), defs), key=len)
    return ch, [[e for e in by[n]["things"] if e in HP] for n in ch]

def hpmul(t): return 1 + 1.5 * (t - 1) / 9.0
def mapxp(th, t):
    x = 0
    for e in th:
        h = HP[e] * hpmul(t)
        x += h * (math.log10(h) - 1 if h > 100 else 1)
    return x * KILLS
def fightxp(t): return 22000 + (42800 - 22000) * max(0, t - 3) / 7.0   # design/econ/score.md, Blue to Red
def levels(xp):    # one gun: 4000 + 2000 (N-1)
    n = 0; c = 4000.0
    while xp >= c: xp -= c; n += 1; c += 2000
    return n + xp / c

def run(path, base=None):
    names, maps = load(path)
    n = len(maps); cnt = [len(m) for m in maps]; hp = [sum(HP[e] for e in m) for m in maps]
    every, fights = ps.rule(cnt)
    tot = sum(hp[:n - 2]) or 1; tiers = []
    for i in range(n):
        p = 1.0 if (i >= n - 2 or n < 3) else sum(hp[:i]) / tot
        tiers.append(min(10, max(3, 3 + int(7 * p + 0.5))))
    if n < 3: tiers = [10] * n
    F = sum(fights); big = F / 4.0
    pace = 0.2 * (max(1.0, 7.0 / (n - 2)) if n >= 3 else 1)
    r = dict(name=os.path.basename(path), n=n, mon=sum(cnt), F=F, every=every, maxf=max(fights))
    # lives: the bar pays 1 a map; a crate each win (old) or a map's first win and each Big Boss (new)
    r["lives_old"] = [1 + f for f in fights]; r["lives_new"] = [2] * n
    # Rank a clean map: kills 16 x 1.5 (chains), calm 4, each fight 6 + 4 clean, each life 6
    play = (16 * 1.5 * KILLS + 4) * pace
    r["rank_old"] = [(play + 6 * pace + (10 + 6) * f * pace, 16 * f * pace) for f in fights]
    r["rank_new"] = [(play + 6 * pace + 16 * pace, 16 * pace) for f in fights]
    # gun XP
    X = sum(mapxp(m, t) for m, t in zip(maps, tiers)); FX = sum(f * fightxp(t) for f, t in zip(fights, tiers))
    r["X"], r["FX"], r["hp"] = X, FX, sum(hp)
    r["scale"] = min(10, max(0.25, (sum(hp) / n) / (base["hp"] / base["n"]))) if base else 1.0
    r["tiers"], r["fights"], r["cnt"] = tiers, fights, cnt
    # gold: a fountain 5 x (40 + 8 (tier - 1)) x Rank's multiplier, against a purchase (rarity odds at that tier)
    g = p_ = 0
    for f, t in zip(fights, tiers):
        m = 1 + (t * 8 - 4) / 100.0
        g += f * 5 * (40 + 8 * (t - 1)) * m
        k = (t + 1 - 2) / 9.0
        w = (60 - 55 * k, 30 - 5 * k, 10 + 60 * k); s = sum(w)
        p_ += f * sum(PURCHASE[q] * w[q] / s for q in range(3))
    r["gold"], r["price"] = g, p_
    return r

GUNS = 5
def total_levels(r, c):    # five guns share the XP; every win gives one more
    return GUNS * levels((r["X"] + r["FX"]) / c / GUNS) + r["F"] + 2 * r["F"] / 4.0

def cost_run(r, b):
    """a gun level's cost scale that gives every run the same levels as Doom II's: by the run's length, not the map's size
    (map XP follows the set's health, fight XP the number of fights; w: map XP's part of Doom II's XP)"""
    if r["n"] < 3: return r["scale"]
    w = 0.67   # b["X"] / (b["X"] + b["FX"]); mapscan.zs RUN_MAPXP
    return min(10, max(0.25, w * r["hp"] / b["hp"] + (1 - w) * r["F"] / b["F"]))

if __name__ == "__main__":
    b = run(sys.argv[1]); R = [b] + [run(p, b) for p in sys.argv[2:]]
    R.sort(key=lambda r: r["n"])
    print("per map: lives, the fights' share of Rank on the busiest map, where its last miniboss comes; gun levels a run against Doom II's")
    print("%-32s %4s %4s | %-14s | %-12s | %-14s | %6s %6s | %s" % ("pack (biggest set)", "maps", "MBs", "lives old new", "Rank old new", "last MB old new", "levels", "by run", "gold / kiosk price"))
    Lb = total_levels(b, 1.0)
    for r in R:
        i = r["fights"].index(max(r["fights"])); f = r["fights"][i]; o, w = r["rank_old"][i], r["rank_new"][i]
        left = 1 - 0.158 / f
        for j in range(f - 1, 0, -1): left *= math.exp(-1.0 / (j + 1))
        print("%-32s %4d %4d | %4.1f %4.1f     | %3.0f%% %3.0f%%    | %3.0f%% %3.0f%%       | %5.0f%% %5.0f%% | %.2f" % (r["name"][:32], r["n"], r["F"], st.mean(r["lives_old"]), 2.0,
            100 * o[1] / o[0], 100 * w[1] / w[0], 16, 100 * (1 - left), 100 * total_levels(r, r["scale"]) / Lb, 100 * total_levels(r, cost_run(r, b)) / Lb, r["gold"] / r["price"]))
