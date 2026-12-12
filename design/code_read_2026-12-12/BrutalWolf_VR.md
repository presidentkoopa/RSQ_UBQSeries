# Brutal Wolf VR (RSQBW test27): code review

What `weaponsets/BrutalWolf_VR/` holds: packaging only. It has a README, `RSQBW-TestRoom.wad` and `RSQBW-test27.pk3`.
The source lives in presidentkoopa/RS_BrutalWolf (branch qzd-reload), which is not in this repo. So I reviewed the code that
ships: the pk3's `zscript/rsqbw/*.zs` (about 4,000 lines: gun, weapons, dual, rounds, shotfx, ballistics, doors, drop,
melee, swing, hands, handler, hud, ubq, util, ports, holds) plus CVARINFO, MAPINFO and KEYCONF. There is no DECORATE or ACS of
its own. Line numbers are inside the pk3's `zscript/rsqbw/`.

---

## 1. True Bullets round pointed down hits its own shooter (the 2.0.6f self-hit fix is missing) (HIGH)

rounds.zs:68-79
```
RSQBW_Rounds.SetDelivering(true);
LineAttack(shotAngle, max(rangeLeft, 4.0), shotPitch, dmg, dmgType, puffType,
	laf | LAF_ABSPOSITION | LAF_TARGETISSOURCE, null, pos.z, pos.x, pos.y);
RSQBW_Rounds.SetDelivering(false);
```
The round's flight trace is made as the shooter, so it skips him. The final `LineAttack` is made by the round, though, so the
shooter is fair game. The round starts at the drawn muzzle (`WorldHitscanPreFired`, rounds.zs:127-141). With a gun pointed
down beside the body, that muzzle is inside the player's own 16-unit box, so the delivery hitscan hits the player.
BD22 VR fixed exactly this on 12-05 (2.0.6f, `rsq/playerrounds.zs` Arrive: `src.bShootable = false` around the
`LineAttack`). WoS and GNRC got it as "a True Bullets round pointed down no longer hits its shooter" (NEXT.md). test27 was
built 12-05 07:36 and its rounds.zs does not have it. `sv_rsqbw_true_bullets` defaults to **true** (CVARINFO).

Scenario: the player shoots a dog or crawling soldier at his feet, or pulls the trigger with the gun hanging at his side. He
takes his own bullet's damage and blood, and the shot does not reach the target.
Fix: port BD22's lines. Save `target.bShootable`, set it false for the one `LineAttack`, then restore it.

## 2. Hand-door positions are rebuilt on save load: a door that was open becomes "shut" (MEDIUM-HIGH)

doors.zs:27-50
```
override void WorldLoaded(WorldEvent e)
{
	doors.Clear();
	... d.home = l.v1.p; ...
```
`WorldLoaded` also runs when a savegame is loaded (and when you come back to a hub map). It throws away the saved door
list and takes each door's *current* vertex as its shut position. `Polyobj_OR_Move` leaves a hand-opened door where it was
let go, so open doors at save time are common.

Scenario: the player slides a door open by hand, saves, and loads. Now `Open(d)` is 0 for the open door, so:
- he cannot slide it shut (the clamp is 0..dist from the new "home");
- he can drag it another full `dist` further along its slide, out of its pocket and through the wall.

Fix: `if (e.IsSaveGame || e.IsReopen) return;` at the top of `WorldLoaded`. The handler's array and its Line references
are saved with the level.

## 3. Knife, axe, spear, fists and the free-hand punch read hand speed from the render-time hand position: false strikes while running (MEDIUM)

swing.zs:340-366, melee.zs:214-222, hands.zs:95-109
```
Vector3 d = hand - (mo.pos.x, mo.pos.y, mo.player ? mo.player.viewz : mo.pos.z);   // hand: from AttackPos / OffhandPos
...
double speed = v.Length();  ... if (speed < thr) return false;
```
`AttackPos` and `OffhandPos` are written only when a frame renders, anchored to that frame's interpolated eye. The pack
does not use the HandSync correction. It subtracts the pawn's current-tic position. That leaves an error of
(1 − ticfrac of the last rendered frame) × this tic's step. At 90 Hz against 35 tics, that frame's ticfrac moves around
0.6-1.0 from tic to tic.

Running at about 15 units a tic, the hand then appears to jump up to about 6 units (0.18 m) between tics, which is about
6 m/s. The thresholds are 2.2 m/s for the knife, 2.0 for the spear and 2.5 for the fists and free hand. The jolt guard only
catches a *change* in step of more than 3 units, so steady running passes it. Blades accept any direction (`jab` false)
and need only 15 cm over 6 tics. This is bug pattern (2).

Scenario: holding the knife or axe and running or strafing with the arm still. The blade throws strikes (BW's
KnifeAttack / AxeAttack and swing sounds) with no swing, and hits anything close. The free off hand can throw jabs the same
way while running.

Fix: use the series' HandSync template, which gives tic-consistent hand positions, for the poses fed to `RSQBW_Swing`. At
least, take the body reference at the same interpolated point as the hand.

## 4. A loose maptime stamp mutes sounds and messages on the next map (LOW)

gun.zs:648-649, 800-801, 891/1080
```
if (level.maptime - noAmmoTic < 35 && noAmmoTic > 0) return;      // NoAmmo
if (snd == lastSnd && level.maptime - lastSndTic < 18) return;     // Snd
```
The stamps live on the gun, which travels between maps. On the next map the difference is negative, so it is always
under 35 or 18:
- The "No <ammo> left" click and message are suppressed until the new maptime passes the old one.
- The handling sound the gun last played on the old map is skipped until another sound has played through `Snd`.
- `cycleTic` (the Nebelwerfer's next-rocket sound) fires at a stale time.

This is pattern (1) with small effects. Fix: treat a negative difference as "long ago" (`dt < 0 ||`), or count down per
tic.

## 5. Each shot also fires Brutal Wolfenstein's DecorativeTracer next to the True Bullets round (LOW-MEDIUM, visual)

gun.zs:1185-1189
```
if (w.rTracer)
{
	class<Actor> tr = RSQBW_Util.ClsActor('DecorativeTracer');
	if (tr) A_FireProjectile(tr, frandom(-1, 1), false, 0, -12, 0, frandom(-1, 1));
}
```
`rTracer` defaults to true for every bullet gun (BeginPlay). With True Bullets on (the default), each shot draws the Dakka
round and also BW's tracer projectile. The tracer comes from a different origin (-12 side offset, standard spawn height)
and a random ±1° line, so the player sees a second streak beside the real bullet. BD22 VR removed its extra
DecorativeTracer on the same grounds (lessons file: 2.0.6i, swapped out in CheckReplacement), after the owner reported
phantom bullets off to the side. This was not verified in a headset.

Fix: skip the DecorativeTracer when `RSQBW_Rounds.On()`.

## 6. The inventory swap scan does about 100 name-to-class lookups per player every 5 tics (LOW, performance)

handler.zs:36-61
```
for (int i = 0; i < kFrom.Size(); i++)
{
	class<Inventory> from = RSQBW_Util.ClsInventory(kFrom[i]);
	class<Inventory> to = RSQBW_Util.ClsInventory(kTo[i]);
```
There are 50 entries, and each string becomes a Name and then a class lookup twice, then a `FindInventory`, all game
long. The cost is small but constant. Fix: resolve both arrays to classes once (`OnRegister` or first tick) and keep them
in `Array<class<Inventory> >`.

---

Checked and found fine:
- Weapon switches and puts-away let go of held parts and stop the loop and idle sounds (`DoEffect` `!Mine`, `A_RSQBWPutAway`).
- The dual-wield `Carry` swaps cancel out when both hands hold the same gun.
- `AttackDir` is guarded with `OverrideAttackPosDir` everywhere it is called.
- There are no per-tic ThinkerIterator or BlockThingsIterator calls.
- Ballistics tracers and debris are capped.
- Dropped magazines with rounds return to the reserve, and empty ones fade.

**Summary:** BrutalWolf_VR in this repo is packaging only (README, test-room WAD, test27 pk3). Its code ships inside the
pk3, from the RS_BrutalWolf repo, so I reviewed the pk3's `zscript/rsqbw`. The worst issue is that test27 predates the
True Bullets self-hit fix (#1): with True Bullets on by default, a gun pointed down shoots its own player. BD22, WoS and
GNRC all have that fix now, and it is a three-line port. Hand-slid doors lose their shut position after a save load (#2).
Melee and punch speed come from the render-time hand position without HandSync, so the blades and fists can strike by
themselves while running (#3). Stale maptime stamps mute a few sounds on the next map (#4). Each shot draws a second,
offset BW tracer beside the True Bullets round, the artefact BD22 removed (#5). The class-swap scan is slightly wasteful (#6).
