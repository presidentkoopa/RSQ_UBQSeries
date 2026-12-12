# Perf proof: play-scope world-tic time, OLD (main) vs NEW (bugfix/code-read)

Rig only, not a headset test. Software-rendered QuestZDoom 17.3 rig, so these are SCRIPT/think times, not fps.
Load: doom2.wad + Brutal Doom (1.00_brutal22test6.pk3, first) + every RSQ_*.pk3 from proof/old or proof/new except
RSQ_GunBonsaiVR (alphabetical, the same for both builds) + a TEST-ONLY probe (never ship). The weapon set pk3s
(WS_GNRC / WS_WoS) are not loaded: they are not series mods and they are not part of these fixes.

**What is measured.** The probe (probe_src/zscript.txt) stamps MSTimeF() in a WorldTick handler with Order -2e9 (the
first handler), in one with Order +2e9 (the last handler), and in a Thinker at statnum 127 (the last thinker to tick).
"World tic" = first WorldTick handler -> last thinker: every handler's WorldTick, Level.Tick, and every thinker (monsters,
gore, every mod's actors and thinkers, the spawn callbacks they trigger). "Handlers" = the WorldTick handler list alone.
P_PlayerThink (before WorldTick) and UI/render are not included. The engine source here has no `stat think`, so the
probe is the only measure.

Three OLD/NEW pairs of the same script (r2, r3, r4). r3/r4 add 120 monsters before the tier change, `notarget` for the
saw crowd and `kill monsters` on MAP02. r4 also logs every tic over 9 ms with its phase split.
The 2-core box is shared with other agents. Only engine launches are serialized, so the same segment varies by
about +-15% between runs. Per-segment numbers are trustworthy only where all three pairs agree.

## Result table

| bug | scenario | OLD number | NEW number | verdict |
|---|---|---|---|---|
| Work every tic (pattern 3), overall | 1. Big fight: 80 BD monsters in a ring, god, +attack 20 s turning | world tic mean 6.42 ms (6.14/6.18/6.94), max 12-13 ms; **handlers mean 0.513 ms** (0.497/0.499/0.542) | world tic mean 5.55 ms (5.81/4.84/6.00), max 7-11 ms; **handlers mean 0.314 ms** (0.282/0.269/0.392) | **PROVEN** (handlers -39%, lower in all 3 pairs; world tic -14%) |
| Same, held slow motion | 3. rsm_on (Adrenaline off) 1200 tics, walking, +attack, 3 waves of 20 summoned in range | mean 7.77 ms; **handlers mean 0.517** (0.528/0.519/0.505) | mean 7.01 ms; **handlers mean 0.326** (0.301/0.301/0.377) | **PROVEN** (handlers -37% in all 3 pairs; world tic -10%) |
| Monsters: World Tier change hitch (JobFor walked STAT_DEFAULT twice per monster) | 2. rsq_mon_worldtier 1->3, then 3->1, mid-fight; r3/r4 with 112-118 BD kit monsters, ~1800 actors | 2a max 7.3/12.9/12.0 ms, handler max 0.53/3.37/0.47 ms. The change tic is not a standout: per-tic log of the first 24 tics, and r4's over-9 ms log shows that tic split into thinkers, not handlers | 2a max 6.0/7.0/14.9 ms, handler max 0.40/0.76/0.69 | **NOT REPRODUCED** at this scale. OLD's extra walk costs under ~1 ms here. The reported freeze needs ~300 monsters x ~5000 actors. NEW is no worse on average (-15% mean) |
| SlowMo: Gather turns quadratic in long slows | 3. as above. Gather runs on maptime%17==0 tics | %17 tics cost +1.41 ms (r3) / +1.31 ms (r4) more than other tics | +1.36 ms (r3) / +1.32 ms (r4) | **NOT REPRODUCED**: the Gather tic costs the same in both. The late-listed-actor case did not grow quadratic in 1200 tics with ~600-800 slowed actors |
| ShieldSaw: rev search every tic | 4. Saw drawn in the off hand (checked: offhand=SSQ_ShieldSaw), qz_ltrigger 1 for 700 tics (checked: BT_OFFHANDATTACK=1), 30-40 monsters in front (notarget in r3/r4) | rev mean 4.75 ms (4.50/4.41/5.35) vs drawn-idle 5.58: revving costs OLD nothing measurable | rev mean 4.63 ms (4.89/4.04/4.97) | **NOT REPRODUCED** (no rev cost in OLD to remove). See "Looked wrong" for NEW's rev max |
| Glow In The Dark liquids (rolling far share) + Graveyard lights (nearest 12) | 5. MAP02 (nukage), monsters killed (r3/r4), 350 tics, then 60 gy_Stone spawned around the player, 700 tics standing, walking, turning | 5a mean 3.67 ms, 5b mean 3.98 ms; no maptime%3 spike in OLD (%3 tics = other tics within 0.05 ms) | 5a mean 3.95 ms (+8%), 5b mean 4.23 ms (+6%); handlers 0.294->0.322 and 0.298->0.323 | **NOT REPRODUCED**, and NEW reads slightly slower: **possible small REGRESSION, inside the noise** (see below) |

All segments, all three pairs (world-tic ms; mean, then max; handler mean averaged over the 3 pairs):

| segment | OLD mean r2/r3/r4 | NEW mean r2/r3/r4 | OLD avg | NEW avg | change | OLD max r2/r3/r4 | NEW max r2/r3/r4 | OLD hnd | NEW hnd |
|---|---|---|---|---|---|---|---|---|---|
| 0_idle_map01 | 3.65/3.79/4.14 | 3.01/2.94/3.80 | 3.86 | 3.25 | -16% | 6.7/7.5/6.8 | 5.2/5.4/6.6 | 0.329 | 0.261 |
| 1_fight | 6.14/6.18/6.94 | 5.81/4.84/6.00 | 6.42 | 5.55 | -14% | 13.0/12.1/12.0 | 10.3/7.3/11.2 | 0.513 | 0.314 |
| 2a_tier_1to3 | 4.57/5.76/5.82 | 3.70/4.42/5.67 | 5.38 | 4.59 | -15% | 7.3/12.9/12.0 | 6.0/7.0/14.9 | 0.348 | 0.266 |
| 2b_tier_3to1 | 4.76/5.33/5.38 | 3.64/3.93/5.81 | 5.16 | 4.46 | -14% | 10.7/10.1/9.3 | 6.7/8.6/7.4 | 0.353 | 0.280 |
| 2c_no_change_control | 4.42/4.98/5.18 | 3.78/4.08/5.16 | 4.86 | 4.34 | -11% | 6.4/8.5/8.7 | 7.5/7.4/6.9 | 0.342 | 0.282 |
| 3_slowmo | 7.73/7.87/7.72 | 6.69/6.61/7.73 | 7.77 | 7.01 | -10% | 15.1/12.5/12.6 | 15.6/26.6/12.2 | 0.517 | 0.326 |
| 4a_saw_drawn_idle | 5.64/5.55/5.54 | 4.94/4.26/5.65 | 5.58 | 4.95 | -11% | 10.8/11.2/12.4 | 7.3/8.7/10.6 | 0.315 | 0.295 |
| 4b_saw_rev | 4.50/4.41/5.35 | 4.89/4.04/4.97 | 4.75 | 4.63 | -3% | 10.4/7.1/10.0 | 14.2/13.1/8.4 | 0.291 | 0.295 |
| 5a_map02_gitd | 3.62/3.27/4.11 | 3.88/3.81/4.15 | 3.67 | 3.95 | +8% | 7.1/6.4/8.3 | 9.5/9.5/6.0 | 0.294 | 0.322 |
| 5b_map02_gitd_stones | 4.13/3.58/4.23 | 4.92/3.44/4.32 | 3.98 | 4.23 | +6% | 13.9/10.4/7.0 | 13.0/7.0/8.9 | 0.298 | 0.323 |

r4's over-9 ms tics (PERFSPIKE lines): almost every slow tic, in both builds, is spent in the thinkers in statnums
32-99, before STAT_DEFAULT (6-10 ms there; actors in STAT_DEFAULT 1-2 ms; handlers 0.3-0.7 ms). None of them lines up
with a mod's cadence (mod 35/17/9/8/4/3 spread evenly). OLD r4 had 30 such tics in the fight, NEW r4 had 2. In slow
motion the counts were 160 vs 136.

## Commands to re-run

```sh
cd /home/claude/proof/perf
# probe (TEST ONLY): probe_src/{MAPINFO.txt,zscript.txt} -> perf_probe3.pk3 (spikes + buckets + per-tic tier log)
(cd probe_src && rm -f ../perf_probe3.pk3 && zip -q ../perf_probe3.pk3 MAPINFO.txt zscript.txt)
flock -x /home/claude/rig.lock python3 run4.py old old4 > runs/old4.summary 2>&1
flock -x /home/claude/rig.lock python3 run4.py new new4 > runs/new4.summary 2>&1
python3 compare.py runs/old4.log runs/new4.log        # side-by-side table + tic buckets
grep -a PERFSPIKE runs/new4.log                       # tics over 9 ms with phase split
```
run.py = r2 (probe v1); run3.py = r3 (probe v2); run4.py = r4 (probe v3, the same scenario as r3). Each script sets
WS_IWAD, WS_RUNS=runs/, QZ_RES=80, WS_RIGBIN=/tmp/rigbin_perf and WS_PRESET=qz_hz=60,rsqsm_adrenaline=0,
rsqct_layout_asked=1129514440. The last one is needed. Without it RSQ Controls opens its first-run menu at tic 35,
the game pauses under it, and every segment reads n=0 (that was run old1). Each launch takes ~12 min of wall clock.
Logs: runs/{old,new}{2,3,4}.log (+ .summary). smoke.log is the probe check with BD only, and old1 is the paused run.
That makes 8 launches in all, 2 over the ~6 budget. The extra pair (r4) was spent on whether NEW's larger maxima were real.

## Looked wrong in NEW (regressions first)

1. **Glow In The Dark / Graveyard on MAP02: NEW +6-8% world-tic mean and +0.03 ms handler mean (5a: 3.67 -> 3.95 ms;
   5b: 3.98 -> 4.23 ms).** NEW was slower in 2 of 3 pairs for 5a (r4 equal) and 2 of 3 for 5b. The extra cost is
   spread over every tic, not tied to the %3 liquid tics or the 35-tic stone ranking. It is inside the run-to-run noise
   (+-15%), so it is **unconfirmed**. It is the only place NEW is not faster, and it should be looked at next with a
   GITD-only and Graveyard-only A/B (rsqgd_enabled 0 / gy_light_enabled 0 halves in one launch).
2. **ShieldSaw rev, max tic: NEW 14.2 / 13.1 / 8.4 ms vs OLD 10.4 / 7.1 / 10.0 ms.** The mean is equal (4.63 vs
   4.75). In r4, where spikes were logged, NEW's rev segment had no tic over 9 ms. This looks like ordinary BD spikes
   (thinkers before STAT_DEFAULT), not the saw. **Unconfirmed.**
3. **Slow motion, max tic: NEW r3 26.6 ms (next 20.6, 18.3) against OLD's 12-15 ms.** It did not repeat in r2 (15.6) or
   r4 (12.2, the same scenario as r3), and NEW's slow-motion mean is lower in every pair. Treat it as a one-off (likely
   GC or host load). **Not a confirmed regression.**
4. No script errors, VM aborts or "Unknown" class lines in any OLD or NEW run (problems: 0).

## What was not proven, and why

- **Tier-change hitch:** OLD did not freeze at 112-118 kit monsters and ~1800 actors. A proof needs Monsters' own
  scale (~300 monsters, ~5000 actors), or RSQ Miniboss's result/Score's "tier.next" path, which this run did not take.
- **Gather quadratic:** the %17 Gather tic cost the same in OLD and NEW. The bad case needs actors listed late in
  thinker order, over a much longer slow on a gore-heavy map.
- **ShieldSaw rev search:** with the crowd in front, OLD's rev did not cost more than holding the saw idle. Either the
  rings filled to WantLocks (which stops the search) or FindTargets is cheap at 30-40 monsters.
- The gains that do show up (handlers -37 to -39% in the fight and in slow motion, world tic -10 to -16% in every
  MAP01 segment) come from the whole "work every tic" set together (VR HP bars, Score sensors, Grenade Ceiling Fit,
  Miniboss HoldTiers, Monsters patches, Saber scans, ...). They cannot be split per mod from these runs.
