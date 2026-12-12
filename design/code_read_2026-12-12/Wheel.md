# Wheel review (code read only)

Scope: Wheel/zscript/wheel/*.zs except generated copies (lookup.zs, rsmenu.zs). Checked against the six known bug patterns. The
teardown paths (WorldUnloaded, PlayerDied, OnUnregister), the freeze and unfreeze logic (bulletTime, SuppressVRInput, holdStill),
the timer stamps (wr_Rig and wr_BB are level EventHandlers; wr_StatLedger uses totaltime and is saved with the pawn), and the
iterators (WR_BonsaiCache, Lithium) are all sound. Pattern 1 does not occur: no StaticEventHandler or inventory item keeps a
maptime stamp that is compared with `<`. Patterns 5 and 6 do not apply.

---

## 1. Kill and hit stats go to the wrong gun: melee weapons get nothing, and a gun in the other hand gets their kills — medium-high

`wr_stattracker.zs:381`, `:414`, `:448-465`

```
bool fired = (down1 > 0 && down1 <= use1 * 2) || (down2 > 0 && down2 <= use2 * 2);
...
if (level.totaltime - max(tA, tB) > ATTRIB_WINDOW) return null;
if (tA == tB) return null;
return (tA > tB) ? a : b;
```

A weapon only counts as having "fired" when its ammo goes down. Every kill, hit and headshot is then given to whichever hand fired
most recently within 70 tics (`attributedWeapon`).
- **Melee and no-ammo weapons:** fists, Saber, Whip, ShieldSaw, chainsaw and BD melee never fire by this test, so `lastFireTic`
  stays 0. Their KILLS and HITS rows (data sheet, wrist card) stay at 0.
- **Misattribution:** with a pistol in the off hand, the player shoots once, then kills something with the main-hand saber
  within 2 s. The pistol gets the kill and the hit.
- **Dual-wield:** both triggers held with two guns that fire at the same rate (akimbo pistols) give `tA == tB` every shot. That
  returns null, so nobody gets credit for anything.

**Fix:**
- When `tA == tB`, credit the hand whose `cmd.buttons` bit is down, or credit both.
- For damage with no ammo-based fire (`e.Inflictor == pawn`, or a puff or missile whose target is the pawn, with no recent fire),
  credit the hand whose fire button is down (`BT_ATTACK` vs `BT_OFFHANDATTACK`) instead of the other hand's last shot.
- Alternatively, have `trackFire` also stamp `lastFireTic` when the hand's attack button goes down on a weapon with no ammo.

## 2. Wrist card, Point-at-a-Gun sheet and its trace use raw AttackPos/OffhandPos (no HandSync) — medium

`wr_q_watch.zs:36-44`, `:161`; `zscript.zs:8792` (layoutInspect); `zscript.zs:8806-8813` (laserTarget via aimRay/handPos)

```
Vector3 eye = (pmo.pos.xy, wr_Rig.eyeZ(pmo));
Vector3 hp = wr_Rig.handPos(pmo, h);          // pmo.AttackPos / OffhandPos, raw
Vector3 to = wr_Rig.trueDelta(hp - eye);
double d = to.Length();
if (d < 5 || d > 17) return false;
```

The brief says these fields are only written when a frame renders, anchored to the interpolated eye. This mod has no HandSync
copy. The eye here is this tic's pawn position, but the hand is the last frame's. On any tic with no frame between, walking puts
the hand about 4.75 units off against the body, which is about 1/3 of the 5-17 unit pose window.
- **Wrist card:** the player walks with a wrist raised and the pose test fails on some tics. One failed tic zeroes `mDwell`
  (`wr_q_watch.zs:69-70`), so the card hides, re-dwells 8 tics, shows again with a haptic tick, and repeats. It blinks and buzzes
  while walking.
- **Floor-gun sheet** (`layoutInspect`) and **ring beam:** both hang off the same stale hand, so they trail the hand by a step
  while moving.

RSQ Gun Cards' copy of the watch card already goes through `RSQGC_HandSync.Fix` (GunCards/zscript/rsqgc/gestcopy.zs:145). Wrist
Card is off by default (gen 25), which lowers the impact.

**Fix:** generate a HandSync copy for Wheel (prefix `RSQWR`), and use `Fix(pmo, raw, h) - Body(pmo)` in `watching()`, `place()`,
`layoutInspect` and `laserTarget`. `handPos` is static and shared, so wrapping it there covers every caller.

## 3. Every tic the ring is hovered, `distanceToHit` re-scans all billboards 12 times for a number it already had — low-medium (perf)

`zscript.zs:9293-9294`, `:9338-9352`

```
[rayHit, uv] = wr_BB.AimBillboard(aimO, aimD, POINTER_RANGE);
...
reach = distanceToHit(aimO, aimD, rayHit);   // 12-step bisection, each step a full AimBillboard pass over mList
```

`wr_BB.AimBillboardT` already returns the hit distance `t`. The bisection makes 12 more linear passes over every billboard (map
lookups, `groupScale`, `resolve`) on every tic a card is lit. That is roughly as many passes as all the other per-tic ray queries
put together (main ray, off-hand ray, `handOnRing` x2, the idle beam), and it sits on the path the owner calls laggy.

**Fix:** `[rayHit, uv, reach] = wr_BB.AimBillboardT(aimO, aimD, POINTER_RANGE);` and delete `distanceToHit`.

## 4. The billboard layer re-places every part of every record every tic — low-medium (perf), medium confidence on size

`wr_q_shim.zs:1062-1080` (WorldTick, then `place()` on every record), with `zscript.zs` `layout()` (7440-7880) writing
Move/Resize/Orient/Roll on every card part every tic.

`place()` does `A_SetRenderStyle`, a translation set and a `SetOrigin` (sector relink) for every part actor of every record,
35 times a second. Nothing checks whether the record changed. `layout()` sets `cDirty` on everything each tic whether the values
changed or not. With about 10 cards, the sheet and the web, that is several hundred actor relinks and style writes per tic while
the ring is open.

**Fix:**
- In `MoveBillboard`, `ResizeBillboard`, `OrientBillboard` and `RollBillboard`, set `cDirty` only when the value really changes.
- In `place()`, skip a fixed-facing record when it is not dirty, its group's `ver` and scale are unchanged, and its alpha and
  colour are unchanged since the last place.
- Camera-facing records still update every tic.

## 5. "Hold Still While Open: Off" cannot let the player walk — low (option does half of what it says), high confidence

`wr_q_shim.zs:1242-1250`; `zscript.zs:1303-1304`, `:1400`

```
wr_VR.SuppressVRInput(true);   // always: sets CF_TOTALLYFROZEN
holdStill(pmo, true);          // only this half reads wr_hold_still
```

`SuppressVRInput` always sets `CF_TOTALLYFROZEN`. QZD's `CheckFrozen` (player.zs:1110-1126) then zeroes
forward/side/up movement and strips every button except Use. So with Hold Still off, the stick still cannot walk; only the turn
hand-back (`holdTurn`) stops. The README row says the option covers walking and turning.

**Fix:** either:
- set `CF_TOTALLYFROZEN` only when `wr_hold_still` is on, and rely on InputProcess swallowing the fire keys plus the existing
  per-key eating; or
- reword the option and README to "turning only".

## 6. A refused pick overwrites the double-tap memory — low

`zscript.zs:10889-10897` then `:10924-10929`

```
if (had && (!want || !(had is want))) { mPrevWeap[h] = had; mLastPickHand = h; }
...
if (noAmmo(weap)) { dryClick(weap); ... return; }   // the hand keeps `had`
```

`mPrevWeap` is written before the no-ammo refusal (and before the `weap == null` return). Example: the player takes a shotgun
(previous gun is the pistol), then tries an empty rocket launcher (dry click, keeps the shotgun). A double tap now "restores" the
shotgun, which is already in the hand, so nothing happens and the pistol is lost from the memory.

**Fix:** move the `mPrevWeap` / `mLastPickHand` write to after the `noAmmo` and null checks, just before the equip.

## 7. Point-at-a-Gun traces 512 units from both hands every tic, but only a target within 48 units is ever used — low (perf)

`zscript.zs:7978-7997`, `:8811`

```
pmo.LineTrace(atan2(dir.y, dir.x), 512, ..., TRF_ABSPOSITION | TRF_ALLACTORS, ...)
...
if (tgt != null && pmo.Distance3D(tgt) > clamp(cv("wr_inspect_reach", 1.7), 0.3, 20.0) * 28.3) tgt = null;
```

This runs every tic the ring is closed, which is all of normal play. It does up to two `TRF_ALLACTORS` traces over 512 units, and
any hit past the reach (about 48 units) is thrown away.

**Fix:** pass `reach + pmo.radius` as the trace distance, computed once per tic.

## 8. Per-session memory resets on every map change — low

`zscript.zs:233` (`class wr_Rig : EventHandler`, a level handler; MAPINFO.txt:14)

`mUseCls`/`mUseAt` (WH4 last-used order; in Always Group the slot card's face is the last-held gun) and `mPrevWeap`
(double tap) live in a level handler. After each map change:
- slot cards show the slot's first gun again instead of the one last used;
- a double tap does nothing until a new pick.

`mLastPicked[10]` is written (`:11056`, `:11092`) but never read.

**Fix:** move these few fields to a small StaticEventHandler, or store them on `wr_StatLedger`, which travels with the pawn and is
saved. Drop `mLastPicked`.

---

Not reported (checked and fine): `wr_BB` and `wr_VRState` clear on WorldUnloaded. OnUnregister releases the VR flags on load or
quit. PlayerDied and WorldUnloaded close hard and unfreeze (`bulletTime` answers to `mFroze`). The idle fold resets on every
hovered tic. `WR_BonsaiCache` uses its own statnum, so its iterator is cheap. `tickPhysical` (a world-space hand-speed gesture,
pattern 2) is never called.
