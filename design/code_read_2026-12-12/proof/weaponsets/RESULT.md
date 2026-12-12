# Weapon sets (GNRC Reloaded, WoS Reloaded): OLD vs NEW on the rig

QuestZDoom 17.3 rig (weaponsets/rigws/rig.py), plain doom2.wad, no Brutal Doom, skill 3, god + notarget. These are rig runs, not headset tests.
OLD = /home/claude/proof/old/WS_GNRC.pk3 and WS_WoS.pk3. NEW = /home/claude/proof/new/WS_GNRC.pk3 and WS_WoS.pk3.
Each run also loads a TEST-ONLY probe: the set's own suite probe (tools/suite/probe: AMMO/STATE lines and the robot off hand that does the
hand reload) plus my PRF_H handler (probe/src/prf_*.zs). The probe only reads fields that are the same in both builds.
WoS ran as "Pistol + Shotgun". `rsq_dual_start=0` was set from tic 0 (WS_PRESET), as in GNRC's suite. With the default (on), the class's
off-hand Riot Gun refuses the hand reload ("rsr ... reload refused"), so the reload falls back to the stock one, which never calls MagBack.
Logs: runs/<set>_<ver>.log. Totals are magazine + reserve, read just before the reload key and after the robot reload ends.

| bug | scenario | OLD | NEW | verdict |
|---|---|---|---|---|
| GNRC hand reload destroys rounds (gun.zs MagBack): Minigun | belt 100/150, reserve 130/150 (cap - 20), robot hand reload (magazine dropped and reseated, 2 DROP lines each build) | 230 -> **150** (belt 150 + reserve 0): 80 rounds lost | 230 -> **230** (150 + 80) | PROVEN |
| same, Assault Rifle | mag 20/31, reserve 145/150, robot hand reload | 165 -> **151** (31 + 120): 14 lost | 165 -> **165** (31 + 134) | PROVEN |
| WoS hand reload destroys rounds (wos/gun.zs MagBack): Rotary Cannon | belt 100/120, reserve 280/300, robot hand reload | 380 -> **300** (120 + 180): 80 lost | 380 -> **380** (120 + 260) | PROVEN |
| same, MP40 | mag 20/32, reserve 195/200, robot hand reload | 215 -> **200** (32 + 168): 15 lost | 215 -> **215** (32 + 183) | PROVEN |
| WoS Rotary Cannon spins by itself (heavy.zs SpinUpdate) | off hand held still on the barrels (pose found by a sweep: 55 cm ahead of the gun hand, gun level), no swipe. Walk forward 70 tics | **77** PreSpin tics, 4 spin-ups | **0**, 0 | PROVEN |
| | walk back 70 tics | **47** tics, 2 spin-ups | **0** | PROVEN |
| | 4 snap turns (45 degrees each) | **68** tics, 2 spin-ups | 0 in the first NEW pk3, but that 0 came from the swipe regression; the re-check below gives **68**, 2 spin-ups | NOT FIXED in the second NEW pk3; **FIXED** in the third (0, see the second re-check) |
| | strafe 50 + 50 tics | 0 | 0 | NOT EXERCISED: the player moved only 8.8 units (blocked), so it shows nothing either way |
| | reload pressed 30 tics into a walk (Reloading = Stock), belt 60/120 | **blocked**: PreSpin from the tic of the press (t3470), belt still 60 | reloads at once (StockReload t3472), belt 60 -> 120 | PROVEN |
| WoS Rotary Cannon: a real swipe still spins it | off hand moved onto / across the barrels in 1 tic (11.5, 10.3, 5.7 map units a tic; the threshold is 2.5) | swipe across: **37** PreSpin tics; two-step swipe: **35**; down onto barrels: 34 (wos run) / 0 (wos2 run) | **0, 0, 0**: PreSpin for 0 tics, then SpinDown in the same tic (start, spin and stop sounds all at QZSND 3692) | **REGRESSION** (see below) |
| (control) off trigger held on the barrels (grab) | qz_ltrigger 1 for 40 tics | 48 PreSpin tics | 58 | works in both |
| WoS Motorsaw stamps across a map change (melee.zs) | rev at MAP01 t765, burst over at t800, exit to MAP02 (probe ChangeLevel, no intermission), alt fire at MAP02 t31 | `Revving()` true for **all 114** MAP02 tics with no trigger; the alt fire **refused** (RevRefused, the cough) | Revving 0; the alt fire **revs** (RevVR t31 -> t66, 35 tics) | PROVEN |
| | fresh saw revved at MAP02 t523, exit to MAP03 mid-burst (t536) | `Revving()` true for **201/201** MAP03 tics (the chain runs with no trigger) | **0** | PROVEN |
| GNRC off-hand Assault Rifle mode flips (rifle.zs AltHold) | dual rifles (RSQ_Off_RSQGW_ARifle in the off hand), `+oh_altatk` (off-hand alt fire) held 35 tics | **35** mode switches (one every tic, t2670-t2704; 35 "RSQGW rifle" click lines) | **1** | PROVEN |
| (control) main-hand rifle alt held 35 tics | `+altattack` | 1 | 1 | same in both |

No script error or VM abort in any run, OLD or NEW.

## Re-run

```sh
cd /home/claude/proof/weaponsets/runs
# each launch takes the rig lock; env defaults are in run.py (WS_IWAD, WS_RUNS=./runs, QZ_RES=80, WS_RIGBIN=/tmp/rigbin_weaponsets, QZ_SNDLOG=1)
for v in new old; do
  flock -x /home/claude/rig.lock python3 ../run.py gnrc $v    # GNRC: Minigun + Rifle hand reloads, main / off-hand rifle alt
  flock -x /home/claude/rig.lock python3 ../run.py wos  $v    # WoS: Rotary Cannon + MP40 hand reloads, spin while walking / snap / reload, swipe
  flock -x /home/claude/rig.lock python3 ../run.py wos2 $v    # WoS: swipe variants + grab, Motorsaw MAP01->02 and MAP02->03
done
python3 ../analyze.py gnrc_old gnrc_new wos_old wos_new wos2_old wos2_new
```
Probe pk3s: probe/probe_GNRC.pk3, probe/probe_WoS.pk3 (wos), probe/probe_WoS2.pk3 (wos2: adds `prf_exit:<map>`). Rebuild from
probe/build_* (each is a copy of the set's tools/suite/probe with zs/prf.zs added and PRF_H added to MAPINFO). The motorsaw part of the
`wos` script uses `changemap` and stalls in the intermission, so its saw section shows nothing; use `wos2` for the saw.

## What looked wrong in NEW: a REGRESSION

**WoS Rotary Cannon: a swipe no longer spins the barrels in NEW.** heavy.zs SpinUpdate now resets when
`level.maptime - spinTic != 1` (it was `> 1`). But SpinUpdate runs **twice in the tic the spin starts**. RSQWS_SpinReady calls it and returns
PreSpin, and entering PreSpin runs RSQWS_PreSpinTic in that same tic, which calls SpinUpdate again. On that second call the difference is 0.
`!= 1` then sets `spinLeft = 0` and `havePrevOff = false`, so the swipe is not counted again. spinLeft-- leaves -1, and the gun goes straight
to SpinDown. Rig evidence: wos_new.log t3692 plays weapons/chaingun/start, chaingun/spin (ch 7) and chaingun/stop in one tic, with `PRF t3692
STATE RSQWS_Minigun SpinDown`. In wos2_new, all three swipes give 0 PreSpin tics, where OLD gives 37 and 35. The grab (off trigger) still
works, because its branch sets spinLeft again on the second call. A fix that keeps the map-change guard: reset only when the difference
is not 0 or 1, i.e. `int d = level.maptime - spinTic; if (d < 0 || d > 1) { ... }`. I did not edit anything.

Other notes:
- The strafe case could not be shown: on MAP01 a wall blocked the strafe in both builds. Walking forward and back and snap turns do show the fix.
- In both builds, the 40 cm upward move of the off hand used for the swipe set off the WoS basics' off-hand uppercut (WOSB punch). This is
  harmless and the same in both builds.
- The suites (tools/suite.py: 12 engine launches per set; suite09.py: 1 per set, but it packs `out/tree` and writes `out/` inside the repo)
  were not run. They did not fit the launch budget: this area used 7 launches, 1 of them a first try whose `changemap` intermission
  and stick bindings had to be fixed. Their checks overlap what ran here: hand reloads, rifle alt and dual rifles ran on NEW without errors.
- Rig quirk to know: the rig's ini binds Axis3Plus to `+altattack`, and qz_rstick also sends joystick-axis keys, so a snap turn also
  pressed alt fire. run.py unbinds Axis1-8 before the test.

## Re-check after the swipe fix (NEW WS_WoS.pk3 repacked 13:08, heavy.zs:98 `d < 0 || d > 1`), one launch: runs/wos3_new.log

`python3 ../run.py wos3 new` runs wos2's swipes and grab, wos's still-hand walk, back, snap and walk-reload, then the saw. It uses the same pose, F 55 U 0.
There was no script error and the run reached MARK_END.

| check | OLD (wos / wos2 runs) | NEW, re-check | verdict |
|---|---|---|---|
| swipe across the barrels (30 cm sideways, back in one tic) | 37 PreSpin tics | **37** (spin-up at t463) | swipe works again |
| two-step swipe (2 x 10 cm a tic) | 35 | **35** (spin-up at t537) | swipe works again |
| swipe down onto the barrels (40 cm in one tic) | 0 (wos2), 34 (wos) | 0 | same as OLD's wos2 run |
| reach to the barrels at the end of the sweep | 14 | 14 | same |
| held off trigger on the barrels (control) | 48 | **48** | works |
| off hand held still on the barrels, walk forward 70 tics | 77, 4 spin-ups | **0** | FIXED |
| walk back 70 tics | 47, 2 spin-ups | **0** | FIXED |
| **4 snap turns** | 68, 2 spin-ups | **68, 2 spin-ups** (t896, t982) | **NOT FIXED** |
| reload pressed 30 tics into a walk, belt 60 | blocked, belt stays 60 | StockReload at t1103, belt 60 -> 120 | FIXED |
| Motorsaw MAP01 -> MAP02, alt fire at t31 | refused; running with no trigger for 114/114 tics | revs (RevVR t31-t66); 0 tics running with no trigger | FIXED |
| Motorsaw exit mid-burst MAP02 -> MAP03 | running with no trigger for 201/201 tics | 0 | FIXED |

**Snap turns still spin the Rotary Cannon in NEW.** The first NEW pk3 hid this: its same-tic reset killed every spin-up after 0 tics.
On each snap tic the fix's own reading, `RSVR_HandSync.Flat(RSVR_VRHand.OffPos(mo) - RSVR_HandSync.Body(mo), -mo.angle)`, jumps 23.1 map
units. My probe computes exactly that and logs it as `syncmv` in the PRFT lines: t895, t938, t981 and t1024 each read 23.11 or 23.14. The
swipe threshold is 2.5. This looks like the hand from HandSync and `mo.angle` not changing on the same tic. The turns right (t896, t982)
spun the gun up for 34 tics each. The turns left came while it was still in SpinDown, where SpinUpdate does not run, so they did not
count. In play, a single snap turn with the off hand on the barrels spins the barrels and blocks reloading for about 1 s. Walking and
backing are fixed: their body-frame move reads 0.00 on every tic, while the raw reading the release used reaches 8.0.
The rig's stick-axis binds stayed off (Axis1-8 unbound, `btn 0` on the snap tics), so alt fire did not cause this.

## Second re-check (NEW WS_WoS.pk3 repacked with the snap guard: heavy.zs spinYaw / spinSnapTic, 2 tics after a yaw jump of 10 degrees or more), one launch: runs/wos3_new_tag2.log

`python3 ../run.py wos3 new tag2` used the same scenario. The first re-check's log is kept as runs/wos3_new_first.log.
There was no script error and the run reached MARK_END.

| check | OLD | NEW, 1st re-check | NEW, 2nd re-check | verdict |
|---|---|---|---|---|
| swipe across the barrels | 37 | 37 | **37** | unchanged |
| two-step swipe | 35 | 35 | **35** | unchanged |
| swipe down onto the barrels | 0 (wos2) | 0 | 0 | unchanged |
| held off trigger (control) | 48 | 48 | **48** | unchanged |
| still hand, walk forward | 77 | 0 | **0** | FIXED |
| still hand, walk back | 47 | 0 | **0** | FIXED |
| **still hand, 4 snap turns** | 68, 2 spin-ups | 68, 2 spin-ups | **0, 0** | **FIXED** |
| reload pressed during a walk, belt 60 | blocked (stays 60) | 60 -> 120 | **60 -> 120** | FIXED |
| Motorsaw MAP01 -> MAP02, alt fire at t31 | refused; 114/114 tics running with no trigger | revs (35 tics); 0 | **revs** (REVVING t31, revUntil 66); 0 at arrival | FIXED |
| Motorsaw exit mid-burst MAP02 -> MAP03 | 201/201 tics with no trigger | 0 | **0** | FIXED |

The body-frame hand reading still jumps about 23 units on each snap tic (`syncmv` at t895, t938, t981, t1024). The gun no longer reads
it: `spin 0` on every tic of the phase, and the state stays Ready.
