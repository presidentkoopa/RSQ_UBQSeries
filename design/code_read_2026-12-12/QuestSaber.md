# QuestSaber (RSQ Saber) code read

Read: `QuestSaber/zscript.txt` (all gameplay classes) and `zscript/ubqs_hip.zs`. Skipped as the brief says: ubqs_throw / handsync / lookup / rsmenu and the docs/ probes. Most severe first.

---

## 1. Level-time stamps on carried items survive a map change, so the Force, lock-on and Grip stop working for minutes on the next map. HIGH

`UBQS_Force` (Inventory) and `UBQS_SaberBase` (Weapon) travel with the player. Their `level.maptime` stamps keep the old map's large values, but `level.maptime` starts again at 0. Nothing resets them: no `Travelled()` override exists anywhere in the file, and the only `WorldLoaded` reset is in `UBQS_FrameKeeper`.

- `zscript.txt:4944-4945` (Push) and `:5080-5081` (Pull):
  ```
  if (level.maptime < pushReady) { owner.A_StartSound(UBQS_Font.Off(), CHAN_AUTO, 0, 0.25); return; }
  pushReady = level.maptime + int(1.5 * 35);
  ```
- `zscript.txt:4919` (Grip scan): `... && level.maptime - lastScan >= 3)`. This is negative on the new map, so FindGrip never runs.
- `zscript.txt:833` (lock-on paint): `if (locks.Size() >= most || level.maptime - lastPaintTic < 3) return;`
- `zscript.txt:2921` / `:3086`: `Guarding()` is `level.maptime <= guardUntil`. If you exit while crossing the blades, the cross guard stays on (it blocks blasts and everything else through either blade, Cross Guard return bolts included) without the blades being crossed.
- `zscript.txt:2066`: `ripe = ... level.maptime <= primedUntil`. Riposte Edge stays primed until the first cut lands.
- `zscript.txt:3077`: `inLock && level.maptime - lastTouch > 4` is never true. Only the `!Lit()` path ends a lock.

**Scenario:** you play a map for 12 minutes and use Push or Pull near the end. On the next map every Push, Pull (thrust or alt) and hold-still Grip gives only the "off" click for about 12 minutes. Holding fire paints no lock marks for as long as you had been on the last map, so marked throws are gone too. A hub return does the same.

**Fix:** add an override to both classes:
```
override void Travelled() { pushReady = 0; lastScan = 0; ... super.Travelled(); }
```
In it, zero `pushReady` and `lastScan` (Force) and `lastPaintTic`, `guardUntil`, `primedUntil`, `lastTouch`, `lastBlockTic`, `keepMarksUntil` and `impaleUntil` (saber), and set `inLock = false`. Another way: store the stamps against `level.totaltime`.

## 2. The Grip outline scans 1024 units around you every 3 tics, all the time, in the default setup. MEDIUM (performance)

`zscript.txt:4838` calls `AimTick(bits != 0 && !gripped)`. `bits` is non-zero whenever the off hand holds the second saber, the Force hand or a fist, which is always with the defaults (Dual Sabers On).

`:5181`: `if ((level.maptime % 3) == 0) aimedAt = FindGrip();`

`:5209-5213`: `range = 1024 ... BlockThingsIterator.CreateFromPos(hp.x, hp.y, hp.z - range, range * 2.0, range, false);`. That is a 2048 x 2048 blockmap walk with an `acos` per thing, about 12 times a second, even when no button is held.

On top of this, `Paint()` (`:841`) walks a 3072-unit box every 3 tics while fire is held, and `GazeTarget` (`:2487`) and `PushGaze` (`:5044`) walk 3072 units when used.

**Scenario:** on a big or slaughter map, frame time rises steadily just from holding the sabers. This matches the owner's "laggy" reports.

**Fix:** centre the box on the aim line, for example `hp + aim * range * 0.5` with radius `range * 0.5`. That cuts the area to a quarter, since the cone is only 12 degrees. Also scan every 6 to 8 tics, or only while the alt button is held (armed). Apply the same box shift to Paint, which uses a 14-degree cone along the hand.

## 3. A smooth turn counts as blade travel whenever the head turns relative to the hands. MEDIUM-LOW

`zscript.txt:7114` (FrameKeeper):
```
if (abs(d0 - dA) < TOL && abs(d1 - dA) < TOL && abs(dA) > 0.0001) { turn[i] = dA; yaw[i] += dA; }
```
A turn of the tracking space is only recognised when both controller yaws changed by the pawn's angle change, within 1.5 degrees. During a smooth turn the pawn's angle is the space turn plus the head turn. If you also glance more than 1.5 degrees a tic (about 52 degrees a second), or the saber hand's yaw moves, the tic gets `turn = 0`. That tic's turn then goes into `dTip` (`:1334-1344`) and into the h0 history. The cut integrator (`:1352-1353`, `eff = max(speed, 0.6 * cutPath)`, a steady-state gain of 2.4) turns about 3.4 units a tic of turn-swept tip into a cut.

**Scenario:** you smooth-turn while looking around with the saber held out. Monsters next to you are cut, and the hum and trail react, though the arm did not swing. This is the "a turn is not a swing" rule the code means to keep.

**Fix:** decide the turn from the controllers alone, so a head turn cannot veto it: if `abs(d0 - d1) < TOL && abs(d0) > 0.0001`, then `turn = d0`. Or take the turn from the player's own turn input this tic.

## 4. Force Lightning's loop sound and beams, and the grip-aim outline, hang when Force DoEffect stops early. MEDIUM-LOW (Gun Bonsai VR only for lightning)

- `zscript.txt:5510`: `if (!lightTarget) return;`. If the target is destroyed rather than killed (an A_Remove, a mod that deletes the corpse, a Champions move), the pointer goes null with no cleanup. The looping `ubqs/lightning` on channel 23 keeps playing and the beam actors stay frozen in the air.
- `zscript.txt:4787` (death) and `:4794-4808` (The Force switched off, or Force Sensitive not learned) return before `LightningTick` and before `AimTick(false)`. The lightning loop plays on, and `aimGlow`, a translucent copy of a monster's sprite, stays where it was.

**Scenario:** you die during a lightning pour. The crackle keeps looping over the death screen, and a ghost outline stays in the world.

**Fix:** at `:5510`, if `lightTarget` is null and `lightBeams.Size() > 0`, stop channel 23 and call `KillBeams()`. In the early-return paths at `:4787` and `:4794-4808`, also end the lightning (`lightTarget = null; owner.A_StopSound(23); KillBeams();`) and call `AimTick(false)`. Also call `KillBeams()` and `StopSound(23)` in `DetachFromOwner`.

## 5. The block, deflect and muzzle stop ignore friendliness, so they turn allies' shots back on the allies. LOW-MEDIUM

- `zscript.txt:6595` (`WorldHitscanPreFired`): only `sh.player` is skipped. A friendly monster's bullet that crosses your blade is stopped, and `BlockFx` (`:2719-2725`) fires a 20-damage `UBQS_Bolt` with `target = owner` back at it.
- `zscript.txt:2285` (`Deflect`) and `:4510` (`SpinDeflect`): any missile not fired by you is turned. An ally's rocket that crosses the blade is made yours and sent at your gaze target or back at its shooter (Return to Sender). `PushMissiles` (`:5011`) does the same.

**Scenario:** with allied monsters in play (a friendly marine behind you firing past you at an imp), your blade eats the ally's shot and the return bolt hits the ally.

**Fix:** skip a shooter or missile whose `target` is `bFriendly` (and is not the player) in all four places, the same filter the cut uses (`CutCandidate`, `:2037`).

## 6. The Force Pull 3+ yank deletes the wrong drops. LOW (Gun Bonsai VR)

`zscript.txt:7389-7396`: the first `bDropped` inventory spawned within 128 units of any dead yanked monster in the 3 seconds after its death is destroyed, whatever its class:
```
if (!mo || mo.health > 0 || mo.Distance2D(inv) > 128) continue;
yanked.Delete(k); yankedDead.Delete(k);
inv.Destroy();
```

**Scenario:** you yank a zombie's clip. It dies next to a shotgunner that dies a moment later, and the shotgunner's shotgun vanishes, or a monster's DropItem key does. The yanked monster's own drop of another class is then left.

**Fix:** record the class Yank took (`best.Name`) next to the monster, and destroy only an `inv` of that class (or its replacement).

## 7. Burn traces allocate every tic, and the Push scans every actor. LOW (performance)

- `zscript.txt:2891-2894`: `burnQuiet` is set only on a hit, so while the blade is not touching a wall each blade (main, off and each back blade) does `new("UBQS_Tracer")` plus a full Trace every tic. The thrown saber (`:4453`) does two a tic.
- `zscript.txt:5007`: `PushMissiles` walks `ThinkerIterator.Create("Actor", STAT_DEFAULT)`, every actor on the map, on each push. `UBQS_Memory.missiles` already holds exactly the missiles in flight.

**Fix:** keep one `UBQS_Tracer` as a member per saber and per thrown saber, and walk `UBQS_Memory.Get().missiles` in `PushMissiles`.

---

Checked and fine: the cut's speed removes walking, stairs and lifts (`bodyStep` from viewz) and snap or detected turns. Cuts, Push, Pull, Shockwave, LandSlam, ClashWave, GuardPush, SpinCut and Lightning all skip friendlies and players outside deathmatch. A thrown saber is cleaned up on death, a weapon switch and a map change. The saber's DoEffect runs in any state, so hums, locks and lights end when it leaves the hand. Grip is released on death and on switching the Force off. Nothing destroys and respawns map actors.

**Summary:** the worst bug is pattern (1). `UBQS_Force.pushReady` and `lastScan`, and the saber's `lastPaintTic`, `guardUntil` and other stamps, are `level.maptime` values on carried inventory with no `Travelled()` reset. After a map change Push and Pull only click, Grip never scans and lock-on never paints, for as long as you had been on the previous map. The cross guard and Riposte can also stay on. The main performance cost is the always-on Grip outline scan, a 2048-unit blockmap box every 3 tics whenever the off hand holds the second saber or Force hand (the default), plus the 3072-unit Paint box. Lesser items: turn detection that fails when the head moves during a smooth turn, so the turn feeds false cuts through the cut integrator; Force Lightning's loop and beams, and the aim outline, left hanging on death or a destroyed target; blocks and deflects that send allies' shots back at them; the yank deleting other drops; and a per-tic tracer allocation in Burn.
