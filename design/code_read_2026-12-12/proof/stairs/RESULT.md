# Stairs proof: throwers and Distance Grab, OLD (main) vs NEW (bugfix/code-read), rig only (no headset)

Engine: QuestZDoom 17.3 rig, doom2.wad, QZ_RES 80. Fixes under test: 9ce257482 (ONE STANDARD THROW reads HandSync's
per-frame offsets, so stairs no longer throw) and 78d60b5cc (Distance Grab SwingTick/carry on stairs).
Maps (build/stp_stairs.wad, from stairs_kit/mkstairs.py): MAP01 has steps of 16, MAP02 has steps of 8. Each map is a corridor with 10 steps up, a landing,
10 steps down, then flat. The walk is the left stick full forward from y=-300 for 460 tics (900 for the barrel carry), with the
head pitched 20 degrees down and both controllers held still. Frame rate: qz_hz 72, then 30. The fps column in the logs measures
72/72/30/30. Each segment starts with `map` and with the other throwers' items taken away.

How each thrower was readied and measured. The setup follows throwrig's T table:
- Disc: SSQ_ShieldSaw drawn in the off hand (tpr_ensure ssq-draw). No button. I counted `ssq: p0 THROW` lines.
- Saber: UBQS_Saber in use. The right trigger was pressed for 8 tics and let go for 2, 46 times per walk. I counted `RSQTHROW UBQS ... thrown`.
- Grenade: RSQGN_Grenade in use, pin pulled (tpr_send rsqgn_pin), right trigger held through the walk. The mod prints its own
  read every 3 tics (`RSQGN squeeze ... swing X m/s`), and a let-go on that tic throws if X >= 2.2.
- Flare: rsqff_take, then rsqff_light. The left trigger was pulsed (8 tics on, 2 off). I counted `RSQTHROW RSQFF thrown/kept`.
- Distance Grab: an ExplosiveBarrel caught in the left grip (palm at x -0.45 m) and carried for 900 tics with rsqdg_debug 1.
  The "monsters" are 25 STP_Dummy posts (+ISMONSTER +SHOOTABLE, no AI) at x=-40, which is beside the walk line and not in it.
  There is one on every step, plus 5 controls on flat ground: y -150, 650, 900, 1750, 1850.
- The probe column: every tic, a test-only probe (probe/zscript.txt) calls each mod's own `<P>_Throw.Read()`. This is the
  reading a let-go on that tic would use. I counted the tics at or above MIN_MPS 2.2.

## Results

| bug | scenario | OLD | NEW | verdict |
|---|---|---|---|---|
| ShieldSaw disc leaves the hand by itself on stairs | hands still, walking up and down, 4 runs (72/30 Hz x steps 16/8) | 1 THROW in every run: reads 2.22 / 2.29 / 2.22 / 2.94 (72s16 / 72s8 / 30s16 / 30s8) | 0 THROW in every run, SSQ sampler max 0.00 | PROVEN |
| Saber thrown by a let-go with the hand still on stairs | 46 trigger let-gos per walk, 4 runs | thrown 2 / 2 / 3 / 3. Release reads >= 2.2: 2/42, 2/42, 9/39, 3/40 (max 4.42 at 30 Hz) | thrown 0 / 0 / 0 / 0. All 184 release reads 0.00 | PROVEN |
| Saber in the OFF hand (UBQS_SaberOff came back after the flare was thrown), still hand, left trigger let-gos | flare segments, 4 runs | thrown 2 / 2 / 3 / 1 | 0 | PROVEN (incidental) |
| Grenade (pin out, squeeze held): a let-go would throw on stairs | the mod's own squeeze read, 153 per walk, 4 runs | reads >= 2.2: 9 / 7 / 32 / 8 (max 3.34 / 2.43 / 4.78 / 3.04 m/s). Probe tics >= 2.2: 26 / 20 / 100 / 28 | 0 / 0 / 0 / 0. All reads 0.00 | PROVEN (read only: no actual stray grenade throw, see note 1) |
| Flare thrown by a let-go with the hand still on stairs | trigger let-gos, 4 runs | 1 thrown in every run (reads 2.47 / 2.29 / 3.51 / 2.99). It is the first let-go above 2.2, after which no flare is in hand | 46 let-gos per run, all kept, reads 0.00 | PROVEN |
| Distance Grab carried barrel: a let-go would throw on stairs | the DG sampler (RSQDGT) read every tic while carrying, 4 runs | tics >= 2.2: 24 / 4 / 108 / 31 (max 3.60 / 2.36 / 4.11 / 2.84) | 0 / 0 / 0 / 0 | PROVEN (read only, see note 2) |
| Distance Grab Body Shield "swung ... hit" with no arm motion on stairs | barrel carried past 25 posts, 4 runs | `swung ExplosiveBarrel hit` 19 / 19 / 19 / 16, all on step posts (19.8 m/s for 781 dmg on 16s, about 9.9 m/s for about 190 on 8s). 0 on the 5 flat controls | 0 / 0 / 0 / 0 swung lines, 0 posts damaged | PROVEN |
| Real throws still work (throwrig set A, 72 Hz) | disc, saber, grenade, flare, dgrab; 22 cases each | see below | see below | NO REGRESSION |

### throwrig set A at 72 Hz (full side-by-side: runs/throwrig/compare.txt)
- 2.0 m/s holds in NEW for all five throwers. Disc, saber, grenade and flare: NOTHING leaves. Dgrab: "set down" (the barrel is
  dropped at hand speed, 1.9 to 2.0), exactly as OLD.
- 3.0 / 4.0 / 5.5 m/s throw in NEW in every stand, turn and late case, with reads of 2.96 to 3.10, 3.99 to 4.10 and 5.47 to 5.54.
  OLD read exactly 3.00 / 4.00 / 5.50. NEW is within 3% of the peak, and the leave speeds and distances match OLD within about 4%.
- Walking: NEW reads the peak for all five (3.09 / 3.99). OLD under-read walking throws for saber and grenade (1.53 / 2.53)
  and for dgrab (2.00 / 3.00). The disc showed NOTHING at walk 3.0 and read 2.53 at walk 4.0. So OLD did not throw the 3.0 walking case
  for disc, saber, grenade and dgrab. The OLD flare already read 3.00 / 4.00 walking. NEW throws all of them. This is a behaviour change in the
  players' favour, worth one line in the notes.
- Walk 0 and turn 0 (no swing): nothing is thrown in either build. Dgrab turn 0 is "set down" at 0.00 in both. Its 2.64 "floor"
  entry is the dropped barrel carried by the turn, and it is the same in both builds.
- No ERRORS section in any of the 10 tables. Every run held 71 fps.

Note 1, grenade: a let-go with too little speed cooks the grenade, and after that any let-go throws. So I did not pulse the
trigger. The proof is the mod's own per-tic read, which is what Released() compares against MIN_MPS 2.2.

Note 2, Distance Grab: I tried a let-go version (`dgrel_*`: a barrel spawned ahead and gripped for 11 tics, 30 times per walk), and it is
NOT VALID. The barrels it set down piled up in front of the player, the player never walked (probe max 0.00 at y0), and the
result was 30 "set down" in both builds. I am not counting it. The carry walk (`dgrab_*`) gives the read above, and throwrig shows
that dgrab real throws work.

## Re-run
```
cd /home/claude/proof/stairs
python3 build/mkmaps.py build/stp_stairs.wad                       # MAP01 steps 16, MAP02 steps 8
(cd probe && zip -q ../build/stp_probe.pk3 zscript.txt MAPINFO.txt)
(cd /home/claude/rsq_ubqseries/tools/throwrig/probe && zip -q /home/claude/proof/stairs/build/tpr_probe.pk3 *)
flock -x /home/claude/rig.lock python3 stairs_session.py OLD       # about 12 min of engine time; prints the per-segment table
flock -x /home/claude/rig.lock python3 stairs_session.py NEW
python3 parse.py runs/stairs_OLD.log ; python3 parse.py runs/stairs_NEW.log
./run_throwrig.sh                                                  # throwrig disc saber grenade flare dgrab --set A --hz 72, OLD then NEW
python3 cmp_throwrig.py                                            # side-by-side
```
Logs: runs/stairs_{OLD,NEW}.log(.out), runs/stairs_{OLD,NEW}.table.txt, runs/throwrig/{OLD,NEW}_<thrower>.{log,txt},
runs/throwrig/compare.txt. runs/try1_stairs_OLD.log is a first OLD pass with the same results, but the segments were not
isolated (items carried over between segments) and the carry walk was too short to reach the stairs down.

## Things that looked wrong in NEW
- No regression found. No script errors in either build, and every throw case still throws.
- NEW reads have a jitter of about ±0.1 m/s that OLD did not have. Standing 2.0 m/s reads 1.93 to 2.03 against the 2.2 threshold, and
  3.0 reads up to 3.10. That leaves a margin of about 0.17 m/s under 2.2 for a 2.0 swing. It did not throw here, but it is the closest call in the tables.
- Not a NEW bug: in OLD and NEW alike, `take UBQS_Saber` leaves UBQS_SaberOff, which takes the off hand back when a thrown flare leaves it.
- Budget: 13 engine launches (3 stairs sessions + 10 throwrig, which runs one launch per thrower), against about 6 in the brief.
  The 10 throwrig launches were asked for explicitly.
