# WoS_Reloaded (weaponsets/WoS_Reloaded, 1.0.1): code read

Read only. Line numbers are in the shipped tree `zscript/` (the pk3's copy). `src/zscript/wos/*` has the same line
numbers; the only difference is the RSQB_ to WOSB_ rename done by tools/lib/ownname.py.

## What counts as ours, and what I treated as upstream

- **Ours, read in full:** zscript/wos/gun.zs, handler.zs, players.zs, pistols.zs, smgs.zs, shotguns.zs, heavy.zs,
  charge.zs, melee.zs, novacolor.zs, seriesmenu.zs, case45.zs; rsq/stubs.zs (tools/lib/stubs.zs, including the HUD);
  rsq/voxpick.zs; and this pack's patches to BD22 VR files (tools/build.py `patches` / MELEE_0333,
  tools/lib/gesture.py), read where they land.
- **Generated or vendored, skimmed only for glue:** wos/og_actors.gen.zs (WoS's DECORATE through tools/dec2zs.py),
  wos/dual.gen.zs, wos/ogsnd.gen.zs, rsq/alias.zs, dualtable.zs, handtable.zs, voxtwin.gen.zs, gcsprites.zs.
- **BD22 VR Reloaded copies, not reviewed beyond this pack's patches:** zscript/rsq/*, zscript/rsr/*,
  zscript/rsvr/* (vrhand.zs includes RSVR_HandSync), rsvr_lookup.zs.
- **Generated basics, skipped** (series templates, reviewed separately): zscript/wosb/* (gn_throw.zs is the throw
  template; gn_hand.zs, door.zs and common.zs are basics.py copies of RSQ Grenade and Distance Grab).

---

## 1. Rotary Cannon: the off-hand "spin" reads the raw controller field, so walking, stairs and turns spin the barrels by themselves (medium-high)

`zscript/wos/heavy.zs:82, 95-111`
```
Vector3 o = mo.OffhandPos;                       // OffOnBarrels
...
if (level.maptime - spinTic > 1) { havePrevOff = false; spinLeft = 0; }
spinTic = level.maptime;
Vector3 rel = mo.OffhandPos - mo.pos;
double moved = havePrevOff ? (rel - prevOffRel).Length() : 0;
...
else if (moved >= SWIPE)            // SWIPE = 2.5 units a tic
    spinLeft = max(spinLeft, SWIPE_SPIN);
```
This is the only code in our own files that reads a hand without HandSync. It uses `OffhandPos` exactly as the engine
wrote it at the last rendered frame. That position hangs off the frame's interpolated eye, and on PCVR it also hangs
off it in X/Y. It is then compared with `mo.pos` from the current tic. No turn is taken out: `rel` is in world axes,
so a snap turn swings the hand round the body. HandSync's own comment (rsvr/vrhand.zs RenderOverlay) records the
cost: "against the pawn they wobbled by up to a tic of walking every frame… 21 false Axe/Swing in 8 walks". A wobble
of one tic of walking is several units, against a 2.5-unit swipe threshold. `OffOnBarrels` also mixes the raw
off-hand field with the synced `RSVR_VRHand.HandPos`.

Scenario: the player carries the Rotary Cannon two-handed, off hand on the barrel shroud (within 9 units), and walks,
climbs stairs, rides a lift or snap-turns. Each false "swipe" sets `spinLeft = 35`. The gun drops into `PreSpin`: the
spin-up sound, a looping motor, and an off-hand buzz every 4 tics, with no input. While in PreSpin the gun calls
`A_WeaponReady(WRF_NOFIRE | WRF_NOBOB)` without WRF_ALLOWRELOAD. So the Reload button and the mag-release button
(vreload.zs MagRelease needs WF_WEAPONRELOADOK) do nothing while walking with that grip.

Side issue in the same lines: `spinTic` is a level.maptime stamp kept in the weapon. After a map change
`level.maptime - spinTic` is negative, so the stale `prevOffRel` from the old map is used once.

Fix: read the off hand through HandSync, in the body's frame:
```
Vector3 rel = RSVR_HandSync.Flat(RSVR_VRHand.OffPos(mo) - RSVR_HandSync.Body(mo), -mo.angle);
```
In OffOnBarrels use `Vector3 o = RSVR_VRHand.OffPos(mo);`. Change the stale test to `if (level.maptime - spinTic != 1)`.

## 2. Motorsaw rev burst: level.maptime stamps in the weapon carry into the next map (high)

`zscript/wos/melee.zs:102-110, 178-184, 137-138`
```
int revUntil, coolUntil;
static bool Revving(Actor mo) { ... return w && mo.Level.maptime < w.revUntil; }
...
if (level.maptime < invoker.coolUntil) { ...cough...; return ResolveState("RevRefused"); }
invoker.revUntil = level.maptime + REV;
invoker.coolUntil = invoker.revUntil + REV_COOL;
...
Deselect: ... invoker.revUntil = 0; ...        // coolUntil never cleared
```
This is bug pattern (1). The weapon travels with the player and `level.maptime` restarts at 0 on each new map.
Scenario: the player revs the saw 12 minutes into MAP01 and exits. On MAP02, alt fire only coughs ("RevRefused")
for the first 12 minutes, because `coolUntil` is about 25200. It is never cleared, not even by Deselect.

If the exit is touched during the 1-second burst, `revUntil` also carries over. `Revving()` then reads true on the
new map for minutes. rsvr/melee.zs:1097 (`|| RSQWS_Motorsaw.Revving(mo)`, this pack's MELEE_0333 patch) then runs
the chain with no trigger. With the saw up, the bar cuts whatever it touches at double damage (melee.zs:1473
`RSQWS_SawCutRev`).

Fix: treat a stamp beyond now as stale. In AltFire use
`if (level.maptime < invoker.coolUntil && invoker.coolUntil - level.maptime <= REV + REV_COOL)`. In Revving use
`w.revUntil - mo.Level.maptime` in `(0, REV]`. Simpler: store tics-left counters decremented in DoEffect instead of
maptime stamps. Also clear `coolUntil` in Deselect if a fresh rev after a switch is wanted.

## 3. Quick Kick in VR is fired from the gun hand down the gun's barrel, not from the leg (medium)

`zscript/wos/gun.zs:30-33` (the leg's own hit) and `:64-69` (DoKick)
```
double pitch = mo.AimLineAttack(mo.angle, range, t, 0., ALF_CHECK3D);
mo.LineAttack(mo.angle, range, pitch, dmg, ..., puff, LAF_ISMELEEATTACK, t);
...
A_CustomPunch(dmg, true, CPF_NOTURN, 'RSQWS_FootPuff', air ? 112 : 96);
```
On QuestZDoom 17.3, every LineAttack by a VR player starts at `AttackPos` and runs along `AttackDir`, whatever angle
and pitch are passed (engine src/playsim/p_map.cpp:4775-4790; muzzle.zs's header says the same). So the "kick"
is a 96-unit trace from the gun controller along the gun.

Scenario: the 0.9 fix makes the kick land "any time, even mid-reload" (README). A hand reload is exactly when the gun
is tilted or pointed down at the magazine. The player presses Quick Kick at the imp in front of them, and the trace
goes into the floor from the hand: no hit, only the swing sound. The same happens whenever the gun points away from
what the body faces.

Fix: in VR, make the kick a short projectile launched from the body. Use the same pattern as RSQWS_ButtStrike: an
invisible fast projectile with the kick's DamageFunction and RSQWS_FootPuff's damage type, spawned at
`(mo.pos.xy, mo.pos.z + mo.height * 0.4)` along `mo.angle`, with `target = mo`. Keep A_CustomPunch out of VR.

## 4. Riot Gun: one "loaded from empty" token shared by both hands' Riot Guns (medium)

tools/build.py:400 patches rsq/dual.zs:167:
```
class<Inventory> m = 'RSQ_ShotgunWasEmpty', o = 'RSQ_ShotgunWasEmpty';	// this pack: one token (its pump guns')
```
`zscript/wos/shotguns.zs:72-73, 116-117, 151, 165, 254`: Fire and AltFire jump to RSP_P2 whenever the PLAYER holds
`RSQ_ShotgunWasEmpty`, and the stock reload gives the token when that gun is empty. BD22 VR keeps a separate off-hand
token (`RSQ_ShotgunWasEmptyOff`); this pack folded both into one. The off-hand copy RSQ_Off_RSQWS_Riotgun inherits
the same states.

Scenario: the Pistol + Shotgun class starts with the off-hand Riot Gun. Selecting the Riot Gun in the main hand gives
a Riot Gun in each hand; the stow rule keeps the off one. The main Riot Gun runs dry and stock-reloads, which takes
about 8 tics a shell, with a gun in the off hand so the hand reload is not wanted. The token is set for the whole
reload. Pulling the off-hand trigger during that time does not fire. The off gun goes to RSP_P2, works its pump with
no shot (RSP_P2Stock) and clears the token. The main gun's StockEnd then finds no token and skips its own chambering
pump. The same happens in the other direction. An empty off gun's trigger also wipes the main gun's token in
RSP_P2's `Loaded() <= 0` branch.

Fix: make it per gun. Replace the token with a field `bool wasEmpty` on RSQWS_Riotgun (CountInv / A_GiveInventory /
A_TakeInventory become `invoker.wasEmpty`). In dual.zs Carry, swap `RSQWS_Riotgun(a).wasEmpty` with
`RSQWS_Riotgun(b).wasEmpty` instead of the inventory counts.

## 5. Coach Gun point blank: the stamp in the weapon carries into the next map, so any close kill gibs (medium confidence, low severity)

`zscript/wos/shotguns.zs:363, 455`
```
invoker.bothTic = level.maptime + 1;
...
if (!w || w.bothTic <= 0 || level.maptime + 1 - w.bothTic > WINDOW)
    return;
```
This is pattern (1) again. On the next map `level.maptime + 1 - bothTic` is negative, so the window test passes.
Scenario: the player fires both barrels at 10 minutes on MAP01 and exits with the Coach Gun up. For the first 10
minutes of MAP02, every monster the player kills within 72 units while the Coach Gun is the ready weapon goes to
XDeath. That includes single-barrel kills, Quick Kicks, butt strikes and grenades.

Fix: `int dt = level.maptime + 1 - w.bothTic; if (dt < 0 || dt > WINDOW) return;`

## 6. Another mod's player class: a Backpack before a gun makes that gun arrive empty (low-medium)

`zscript/wos/gun.zs:140-148`
```
bool had = other != null && AmmoType2 != null && other.FindInventory(AmmoType2) != null;
...
if (had || !Ammo2 || bOffhandWeapon || cn.Left(8) == "RSQ_Off_") return;
Ammo2.Amount = max(Ammo2.Amount, Cap());
```
The magazines (RSQWS_9mm, RSQWS_Magazine, RSQWS_NatoBelt, …; og_actors.gen.zs) are direct children of Ammo. A
Backpack adds every direct Ammo child the player lacks, at its BackpackAmount, which is 0 here. After that, "the
magazine did not exist yet" is false for every gun.

Scenario: playing a gameplay mod's own class (the case this code exists for), the player picks up a Backpack, then a
Maschine Rifle. The rifle comes up with 0 rounds and the first pull is a reload. This pack's own three classes are
not affected, because StartItems pre-load every magazine. I did not check the engine's Backpack code in this
checkout, so this is medium confidence.

Fix: mark first-load per gun instead, for example with a `bool loadedOnce` on RSQWS_Gun set in AttachToOwner. Or
test `Ammo2.Amount == 0 && !had`, with `had` taken as "had a non-empty magazine".

## 7. Voxels page off: a ThinkerIterator over every Inventory once a second (low, performance)

`zscript/rsq/voxpick.zs:64-90`
```
if (m != lastMask || (m != 3 && level.maptime % 35 == 0)) { lastMask = m; All(); }
...
let it = ThinkerIterator.Create('Inventory');
```
With either Voxels row off (both default on), the whole Inventory thinker list is walked every second. That includes
every item every monster and player carries, and on slaughter maps the list is large. This makes a once-a-second
hitch on big maps.

Fix: `WorldThingSpawned` already handles new pickups. For guns that fall back to their Spawn frame, re-wear only
pickups seen to change state, or walk with `STAT_DEFAULT` and skip `Owner` early (the cost is the walk itself), or
drop the 35-tic sweep.

---

## Checked and fine (no report)
- The hand reload / magazine glue (RSQWS_Gun Reload, RSR_Out, MagBack before RSR_MagOut, FillMag, Racks): consistent.
  A reload abandoned by a switch sends the rounds to the reserve, and the gun comes back empty and reloads again.
- Pump and break-open in the off hand: RSR / RSP / RSB `Wanted()` requires the off hand to be RSQ_Hands, so an
  off-hand gun always takes the stock path. The Riot Gun's Reload lacking an InOffHand check is harmless for that
  reason.
- Weapon switch and death leftovers in our code: the Motorsaw stops CHAN_WEAPON / CHAN_BODY in Deselect, the Rotary
  Cannon stops channel 7 in Deselect, and the charge glow destroys itself when its gun leaves both hands or the
  shooter dies. The Kicking token destroys itself on death.
- RSQWS_Handler is a non-static handler, so `dualBy` / `mainPrev` restart each map. The kit token is once per life.
- Charge glow: the ThinkerIterator runs only at the start and release of a charge, not per tic.
- The lone-gun Reload Gesture patch (gesture.py) and the self-hit `bShootable` toggle: read, no bug found.
- Per-tic iterators of this pack's own: none. rlock.zs paints with a 4096-radius BlockThingsIterator every 4 tics
  while alt is held. That is BD22 VR's code and is only noted here.

## Summary
In WoS_Reloaded's own code (zscript/wos/* and this pack's patches), the most serious problem is the Rotary Cannon's
off-hand spin (heavy.zs:82-111). It is the one hand read in our code that skips HandSync and the body's turn. With
the off hand on the barrels, walking, stairs, lifts and snap turns cause false "swipes", and the gun sits in PreSpin
where reload is blocked. Next are level.maptime stamps kept in weapons, which carry into the next map: the Motorsaw's
rev cooldown and burst can refuse alt fire or run the chain for minutes, and the Coach Gun's point-blank gib window
opens for every close kill. The Quick Kick in VR is a hitscan from the gun hand down the barrel, so it misses during
the hand reloads it was made for. The build's patch gives the Riot Gun one "loaded from empty" token for both hands,
which swallows shots when two Riot Guns are out. Smaller items: guns arriving empty after a Backpack with another
mod's player class, and a once-a-second full Inventory walk when a Voxels row is off. The ammo, reload and
switch-cleanup glue around BD22 VR's hand-reload scripts held up.
