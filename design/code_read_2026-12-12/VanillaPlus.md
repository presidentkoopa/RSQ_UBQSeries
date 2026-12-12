# Vanilla+ 0.1: code review

Scope: the pack's own ZScript, `weaponsets/VanillaPlus/src/zscript/rsvp/*.zs` (gun, vanilla, players, pickups, projectiles,
handler), plus the build's generated `rsvp/plusguns.gen.zs`, `dual.gen.zs` and `compat.gen.zs`, read from `VanillaPlus_0.1.pk3`.
Not reviewed: BD22 VR's copied systems (`zscript/rsq`, `rsr`, `rsvr`) and the shared grenade basics (`zscript/rsvpb`). I read
them only where the pack calls into them (melee.zs `RSVP_Gun.Revving`, vreload.zs NoMag).
Line numbers are for `src/zscript/rsvp/`.

---

## 1. Rev-burst timestamps carry over to the next map: the Longbar Chainsaw stays "revving" (double damage, cuts with no trigger) and rev-burst stays locked (HIGH)

gun.zs:320-326, 356-360, 446, 641
```
if (level.maptime < w.revRest) { A_StartSound("weapons/sawidle", CHAN_AUTO); return ResolveState("Ready"); }
w.revUntil = level.maptime + 35;
w.revRest  = level.maptime + 35 + 70;
...
static bool Revving(Actor mo) { ... return w && w.shotSaw && level.maptime < w.revUntil; }
...
if (m == 'revburst' || level.maptime < w.revUntil) d *= 2;
```
`revUntil` and `revRest` are absolute `level.maptime` values stored on the weapon. The weapon is inventory, so it goes to the
next map with the player. `level.maptime` then starts again from 0. This is bug pattern (1).

Scenario: the player uses the saw's rev burst 10 minutes into MAP01 (maptime about 21000), then exits. On MAP02, for about
10 minutes:
- `Revving()` returns true. rsvr/melee.zs:1097 (`if ((buttons & BT_ATTACK) || RSVP_Gun.Revving(mo))`) runs the VR saw
  chain the whole time the saw is held, with no trigger pulled. Walking the bar into a monster cuts it. melee.zs:1473 also
  picks `RSVP_SawCutRev`, which does double damage.
- Every primary saw hit does double damage (line 446).
- The alt button only plays the idle sound, because `maptime < revRest`.

Fix: store tic counts and count them down in `DoEffect` (`revLeft`, `restLeft`). If the stamps are kept, clamp them on
use, for example `if (revRest - level.maptime > 105) revRest = revUntil = 0;`.

## 2. Unlock Fire Rates stops working on every map after the first, for as long as the last map lasted (HIGH)

players.zs:36, 71, 82
```
int quickLast[2];	// the tic of each hand's last quick shot
...
if (gap <= 0 || level.maptime - quickLast[hand] < gap || ...) return;
...
quickLast[hand] = level.maptime;
```
`quickLast` is a maptime stamp stored on the PlayerPawn, and the pawn travels between maps. On the new map,
`level.maptime - quickLast` is negative, which is always `< gap`, so `QuickPull` refuses every pull. The Vanilla guns
silently go back to Doom's own fire rates until the new map's maptime passes the old stamp. Scenario: Unlock Fire Rates on,
the last pistol shot 12 minutes into MAP01. On MAP02 every pull fires at Doom's rate for the first 12 minutes.

Fix: also accept a negative difference (`int dt = level.maptime - quickLast[hand]; if (dt >= 0 && dt < gap) return;`), or
reset `quickLast` in `Travelled()` / `PostBeginPlay`.

## 3. Flame Cannon and napalm fire burn the player and take the kill credit away from him (MEDIUM-HIGH)

projectiles.zs:104, 178, 238
```
A_Explode(6, 40, XF_NOTMISSILE, false, 40, damagetype: 'Fire');      // RSVP_FlameShot Death
A_Explode(3, 40, XF_NOTMISSILE, false, 40, damagetype: 'Fire');      // RSVP_FlameBurn, every 7 tics for ~90 tics
A_Explode(8, 48, XF_NOTMISSILE, false, 48, damagetype: 'Fire');      // RSVP_NapalmShot Death
```
`XF_NOTMISSILE` makes the explosion's source the flame or burn actor itself (RADF_SOURCEISSPOT), not its `target`.
`XF_HURTSOURCE` is not passed, so only that actor is spared. That means:
- **The shooter is hurt.** A flame dies up to 40 units from the player (or 48 for napalm). That happens when flaming a monster in
  melee range, a wall in front of you, or the floor at your feet. Each such flame does up to 6 damage to the player. The
  stream fires every 2 tics (Flamer `FireTics 2`), so this adds up fast. The floor fire (`RSVP_FlameBurn`, spawned for 1 in 3 flames and
  for every napalm round) hurts the player for 3 every 7 tics while he stands in it.
- **No kill credit.** The damage source is the flame or burn actor. A floor-fire burn has no `target` at all, because it
  is made with plain `Spawn`. The player's kill count, RSQ Score, Visual Rewards and similar never see the player as the
  killer. A monster hurt by it may also turn on the burn actor instead of the player.

Fix: drop `XF_NOTMISSILE` on the flame and napalm deaths (default flags already spare the shooter, and the source becomes
the player). For `RSVP_FlameBurn`, set `b.target = target` when the flame spawns it, and call
`A_Explode(3, 40, 0, ...)` so the source is the player and the player is spared. If the floor fire is meant to hurt the
player, keep it, but still pass the player as the source for credit.

## 4. A kept trigger pull from the previous map fires a shot by itself on the next map (LOW-MEDIUM)

gun.zs:145-149, 274-276, 651
```
pullQueued = true; pullTic = level.maptime;
...
if (invoker.pullQueued && level.maptime - invoker.pullTic > 15) invoker.pullQueued = false;
...
if (!alt && !again && w.pullQueued && level.maptime - w.pullTic <= 15 && w.reloadKind != 'shell')
```
This is the same stale-stamp problem as #1. `DoEffect` queues every fresh pull. A pull that never fires stays queued: a dry
click with no reserve, or a pull while the gun cannot fire. On a new map `maptime - pullTic` is negative, so the queued pull
is never dropped as too old. It fires as soon as the gun is in `Ready` with rounds, for example straight after the first
reload or ammo pickup on the next map, with no trigger pulled.
Fix: also drop the queued pull when `level.maptime < pullTic`. Or simply clear `pullQueued` in `DoEffect` when
`level.maptime - pullTic` is outside 0..15. `loopStopAt` (line 164/167) has the same stamp. The harm there is small: the
next map can cut an unrelated CHAN_7 sound up to one old map's length later.

## 5. Every weapon pickup does string and cvar work every 8 tics and sprite lookups every tic, even far from the player (MEDIUM, performance)

pickups.zs:172-278
```
if (--lookTics <= 0) { lookTics = 8; ChooseLook(); }   // 3x CVar.GetCVar, PlusList: string Replace + Split + FindClass per name, FindInventory per gun
DrawLook();                                             // every tic: RSVP_FloorLook.Of (26-way Name compare), GetSpriteIndex(name),
                                                        // TexMan.CheckForTexture("RVCLA0"), A_SetRenderStyle, SetOrigin
```
Every Doom weapon pickup becomes one of these, including every shotgun or chaingun that a zombie drops. Each one also spawns
an `RSVP_FloorGun` actor. On a slaughter map with hundreds of dropped shotguns and chainguns, that is dozens of `PlusList`
string splits and class lookups each tic. There are also hundreds of per-tic `A_SetRenderStyle` calls and name lookups,
even for pickups thousands of units away that only ever show the flat sprite. This adds load where the owner already
reports lag.

Fix:
- Build the pickup's class list once, after `RollSwap`, and cache it.
- Cache the sprite indices in statics or `PostBeginPlay`.
- In `DrawLook`, return early when `near == 0`, the 3D gun is already hidden and the render style is already set.
- Read the three user cvars once per tic in a static handler instead of in each pickup.
- Spawn the `RSVP_FloorGun` only when the pickup first comes within range.

## 6. The dual-wield copy shares the main gun's "magazine out" token, so the off gun's reload ends the main gun's mag-out state (LOW)

gun.zs:225 (`FillMag`), dual.gen.zs (`RSQ_Off_RSVP_*` inherit `RSVP_Gun.NoMagToken` from the main class)
```
if (noMagToken != 'None' && noMagToken != '' && Owner) Owner.TakeInventory(noMagToken, 999);
```
`RSQ_Off_RSVP_Pistolet` and the other copies keep the main gun's `RSVP_PistoletNoMag`, and so on. Scenario, two pistols:
1. The main pistol is in its VR hand reload with the magazine out, or was put away mid-reload.
2. The off pistol does its timed or gesture reload. Its `FillMag` removes the shared token.

Result: the main gun's mag-out state is gone. The chambered round can no longer be fired from `RSR_Wait`.
vreload.zs:838-846 draws the well as full. After a switch, `Resume` (vreload.zs:1314) no longer restarts the hand reload.
The gun comes up with "a magazine" that holds only its one chambered round. No ammo is lost, but the state is wrong.

Fix: only the main-hand class should touch the token. Use `if (!bOffhandWeapon && Has(noMagToken)) ...` in `FillMag`, or
generate `NoMagToken "None"` for the `RSQ_Off_` copies.

---

Checked and found fine:
- The Vanilla classes are tic-for-tic Doom.
- `RSVP_Handler` replaces only Doom's exact classes, at spawn, so map TIDs and specials are kept.
- Pickup ammo arithmetic and `ShouldStay` match Doom's.
- Loop sounds stop in `DoEffect` when the gun leaves the hand.
- Burst, fan and select-fire counts are right.
- There are no per-tic iterators.

**Summary:** Vanilla+'s own code is generally sound. The serious problems are stale `level.maptime` stamps stored on things
that travel between maps. The saw's rev burst (#1) can leave the Longbar Chainsaw revving, at double damage and cutting
with no trigger held, for as long as the previous map lasted, and it locks out the rev button. The same pattern silently
switches off Unlock Fire Rates on every map after the first (#2) and can fire a queued pull by itself (#4). The flame cannon's
explosions use `XF_NOTMISSILE` (#3), so the player's own flames and floor fire burn him and the kills are not credited to
him. Pickups do more per-tic work than they need on maps with many dropped guns (#5). The off-hand copies share the main
gun's no-magazine token (#6, minor). All fixes are small and local to `src/zscript/rsvp/`.
