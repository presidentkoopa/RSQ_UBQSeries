# Combat proofs: OLD (main release pk3s) vs NEW (bugfix/code-read pk3s), on the rig

These are rig results, not headset results. The engine is QuestZDoom 17.3 Linux, run through weaponsets/rigws/rig.py.
The load order is doom2, then brutal22test6 (Brutal Doom, loaded first), then a flat arena map (build/arena.wad, made by
tools/throwrig/mkarena.py), then the RSQ pk3s, then two test-only probes: tools/throwrig/probe and my own probe/.
God mode is on in every run.

| bug | scenario | OLD | NEW | verdict |
|---|---|---|---|---|
| ShieldSaw hitscan guard misses Optimization's re-fired hitscans (LAF_ABSPOSITION) | Shield raised in the off hand, plate centre 28 u in front at the shot line. VanillaZombieMan x2 and VanillaShotgunguy (A_PosAttack/A_SPosAttack) stand 128 u ahead. 30 s. Optimization loaded with Hitscans Become Rounds at its default (on). | **0 eaten** of 82 re-fired shots. 43 of those were aimed at the player. | **10 eaten** of 30 re-fired shots. 10 of the 17 aimed at the player were eaten (59 %). Every eaten shot was returned at the shooters (99 damage in 10 hits), which killed two of them, so NEW saw fewer shots. | PROVEN |
| (control) same, Optimization NOT loaded | Same as above. | 21 eaten of 60 (17 of 28 aimed = 61 %) | 15 eaten of 42 (15 of 21 aimed = 71 %) | Both builds eat, as expected |
| Melee swat misses the re-fired hitscans | Right hand holds Melee_Attacks (a fist) on the shot line 20 u ahead. It is still when a shot is first fired and sways ±12 cm a tic (8.2 m/s) for 16 tics after. The same three shooters stand at 320 u. 30 s. | **0 swats** of 54 re-fires (3 swats of originals, by overlap) | **9 swats** of 58 re-fires (4 of originals) | PROVEN |
| ShieldSaw ring search ran every tic while the off trigger was held | Shield drawn, 300 dummy monsters behind the player (none in the cone). 10 s idle, then 10 s with qz_ltrigger 1 (rev). The probe reads ShieldSaw's gate (mLocks < want, maptime − mLastPaint ≥ ssq_paint_every) after its WorldTick, and times all regular WorldTicks. | **350 searches in 350 tics** (every tic). 0.275 ms/tic revving vs 0.110 idle. | **116 searches in 350 tics** (every 3rd tic, each one stamped). 0.166 ms/tic revving vs 0.128 idle. Search tics cost 0.252 ms, others 0.123 ms. | PROVEN |
| ShieldSaw grind/bash hurts allies | Friendly ZombieMan and a hostile one, frozen, both on the plate. Rev for 4 s, then 3 shoves. | Friendly took **42** (7 grind hits, killed). Hostile took 42. | Friendly took **0**. Hostile took 42 (7 hits). | PROVEN |
| Distance Grab throw hurts allies | A barrel was grabbed with the off grip and thrown by the throwrig swing (5.5 m/s peak, straight). A frozen friendly ZombieMan stood 70 u ahead. Then the same throw at a hostile one. rsqdg_throw_explode 0, so only the impact counts. | Friendly took **182** in 1 hit ("thrown ExplosiveBarrel hit RifleZombie ... for 135"). Hostile took 182. | Friendly took **0**. The barrel passed and landed at 3.2 m. Hostile took 183. | PROVEN |
| Score crit stun-lock on a boss | rs_score_crit_random_chance 1.0 (a crit on every hit). A Cyberdemon (TheCyberdemon, +BOSS) is pinned 512 u ahead and its health kept up. 10 s (350 tics) of BD MiniGun with +attack held. The probe counts tics with RS_ScoreCritController.isStunned. | Stunned **341 of 350 tics (97.4 %)**. 116 crits. | Stunned **48 of 350 tics (13.7 %)**. 3 stuns of "10 tics", 98 crits logged "none (cooldown after its last stun)". | PROVEN |

Melee, the shot's start point (probe "PRB HS" lines, runs/A_*.log): each re-fire's true start is the shooter's muzzle,
for example `start(40.0 128.0 36.0)`, which matches `muzzle-now(40.0 128.0 36.0)`. The release's offset reading of the
same event, `oldread(40.0 128.0 72.0)`, is `dz 36.0` units high, which is the floor-to-muzzle height counted twice.
NEW's fix reads the absolute start, which is the muzzle.

## How it was measured
- The PRB HS line comes from a StaticEventHandler at order −1000000. It runs before every other handler, Melee's static
  one included. Each monster hitscan is printed as ORIG (the first shot) or REFIRE (Optimization's LAF_ABSPOSITION
  re-fire), with "aimed" (the ray passes through the player's cylinder).
- parse.py credits the next `ssq: p0 ATE a hitscan` (ssq_debug 1) or `RSQML bullet swat` (rsqml_debug 1) to that shot.
  It skips the shield's own return shots (SSQ_Ricochet).
- The PRB SUM "refires" totals include those return shots. The parse.py numbers above exclude them.
- Hands are placed in closed loop through the throw probe's qzt_lhand / qzt_rhand cvars. The off hand is placed on
  ShieldSaw's own PlateCentre; steps are capped at 3 cm every 3 tics, so no move reads as a flick.
- Logs: runs/A_old.log, runs/A_new.log (S2, S1, S3, S4A, S5) and runs/C_old.log, runs/C_new.log (S6 DG throw, S7 control).
- runs/A_old_try1.log is a discarded first try. A fast placement move flick-threw the shield in S1, so S1, S3 and S4 had
  no shield in hand. Its S2 and S5 numbers match the valid run: 0 swats of 65 re-fires, and 97.4 % stunned.

## Re-run
```sh
cd /home/claude/proof/combat
# probe pk3s (already built in build/): tools/throwrig/probe zipped as build/tpr_probe.pk3, probe/ zipped as build/prbc_probe.pk3,
# python3 /home/claude/rsq_ubqseries/tools/throwrig/mkarena.py build/arena.wad
flock -o -x /home/claude/rig.lock python3 run.py A_old old A
flock -o -x /home/claude/rig.lock python3 run.py A_new new A
flock -o -x /home/claude/rig.lock python3 run.py C_old old C
flock -o -x /home/claude/rig.lock python3 run.py C_new new C
python3 parse.py runs/A_old.log runs/A_new.log runs/C_old.log runs/C_new.log
grep -a "PRB SUM" runs/A_new.log     # S3 search counts / timing, S4 and S5 totals, per phase
```
Env (set in run.py): WS_IWAD=doom2.wad, WS_RUNS=runs/, QZ_RES=80, WS_RIGBIN=/tmp/rigbin_combat,
WS_PRESET=qz_hz=60,rs_score_crit_random_chance=1.0.
Run A loads RSQ_Optimization, ShieldSaw, Melee, Score. Run C loads ShieldSaw, DistanceGrab, Score. Melee is left out of
C because with Melee loaded, Distance Grab hands a thrown barrel to Melee.

## Looked wrong in NEW (check these)
1. **(FIXED since, see Follow-up) A shove at a living ally now throws the ShieldSaw.** In NEW S4A, the friendly is still alive on the plate because
   it is no longer ground. The first shove (the plate thrust 30 cm in 2 tics) logged
   `ssq: swing p0 speed 5.28 m/s ... forward 1` and `ssq: p0 THROW`, and the disc flew; it was caught on return. OLD
   logged no swing or throw on the same shoves, but there the ally had already died in the grind, so the cases are not
   identical. Likely cause: a bash that lands starts bashCool, which suppresses the flick throw. NEW's bash now skips
   allies, so a shove into an ally is not a bash, and a fast enough arm move reads as a throw. This was not isolated
   with its own run. A run with only an ally on the plate and no grind, shoved in OLD and NEW, would settle it.
2. **The boss stun lasts longer than "10 tics".** In S5 NEW, 3 stuns logged "stun 10 tics" but isStunned was true for
   48 tics (about 16 each). The 140-tic cooldown held, so this is no stun-lock. Each boss flinch still runs about 60 %
   longer than the constant says.
3. No script errors in any of the four runs (problems: 0; the only matches were a BD loading-screen "TIP" line).

## Follow-up (coordinator, after the shove-at-ally fix; NEW = rebuilt RSQ_ShieldSaw.pk3 with ShoveAtBody returning 2 for allies)
Run D: BD + arena + ShieldSaw + Score + probes. The plate is held FACE-FIRST: its outward normal points ahead. Earlier
runs held it backwards, which is fine for blocking and grinding but not for a bash. Each shove thrusts the plate 30 cm
forward over 2 tics, which ShieldSaw reads as 5.15-5.28 m/s face-first. The shield is redrawn before each shove.
Targets are frozen and pinned. Logs: runs/D_old.log, runs/D_new.log.

| check | scenario | OLD | NEW | verdict |
|---|---|---|---|---|
| (a) shove at a living ally | friendly ZombieMan on the plate, no grind, 3 shoves | 0 throws; the 1st shove **bashed the ally for 54** (killed it); shoves 2-3 did nothing | **0 throws, 0 bashes, ally 0 damage**; each shove logs "the swing is a shove at an ally: no throw, no bash" | FIX PROVEN, no regression |
| (b) shove at a hostile | hostile ZombieMan on the plate, 3 shoves | 1st shove bashed it for 54 (killed it); 0 throws | 1st shove **bashed it for 54** (killed it), **no throw**. Shoves 2-3 had nobody in reach and threw (as in c). | bash intact |
| (c) flick with nobody in reach | 3 shoves, nobody near | 0 throws (OLD logs no swing at all for this motion) | **3 throws of 3** (read 5.28 / 5.15 / 3.43 m/s) | NEW throws |
| boss stun length | S5 again, crit chance 1.0, MiniGun into a pinned Cyberdemon | stunned 341/350 tics (97.4 %) | stunned 48/350 tics (13.7 %): 3 stuns of 16 tics each | (see below) |

Is the boss stun's ~16 tics the Pain state? No, it is the stun timer. While stunned the frame is held (tics -1, CYBR G)
and Pain's own 9 tics never run. stunTime goes 10, 9, 8, 8, 7, 6, 6, ... 0, 0: it skips one decrement in every 3 tics,
so DoEffect runs on only 2 tics in 3. A "10-tic" stun therefore lasts 16 tics, and Pain's remaining frames run after it
(tics 4 on the first free tic). OLD shows the same 2/3 rate: 50, 49, 48, 48, 47 ... in runs/D_try1/D_old.log. So this
is not new with the fix. The cause is not pinned: the Cyberdemon's own Tick may be skipping its inventory's DoEffect on
some tics. The cooldown works as written, so there is no stun-lock. Boss flinches (and the normal 50-tic stun, about
75 tics in practice) last about 1.5x the constant.

Discarded tries: runs/D_try1 had the plate backwards, so no bash or throw could register (OLD only; its stun timeline is
used above). runs/D_try2 had a probe compile error and both engines exited at startup.

Re-run: `flock -o -x /home/claude/rig.lock python3 run.py D_old old D; flock -o -x /home/claude/rig.lock python3 run.py D_new new D`
then `grep -a "^MARK\|THROW\|ssq: swing\|ssq: p0 the swing\|PRB DMG\|PRB SUM\|PRB STUN" runs/D_new.log`.
