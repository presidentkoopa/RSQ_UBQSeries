# ShieldSaw code read

Scope: guard/bash/block, the disc's flight, return, catch and embed, pose sync, turnkeep, the state machine, offflick and props. Skipped as the brief says: throw.zs, handsync.zs, cvkeep.zs, lookup.zs, rsmenu.zs. I left out the stairs throw because the shared throw core is already being fixed.
Most severe first.

---

## 1. Holding off-trigger to rev runs a 1200-unit blockmap search every tic (performance)
`zscript/ssq/state.zs:896-911` (LocksTick) -> `zscript/ssq/disc.zs:261` (FindTargets)

```zs
if (mLocks[i].Size() < want && Level.maptime - mLastPaint[i] >= SVI('ssq_paint_every', 3))
{
    Array<Actor> fresh;
    SSQ_Disc.FindTargets(mo, mMainFrom[i], mMainAim[i], fresh);
    for (...) { ... mLocks[i].Push(t); ... mLastPaint[i] = Level.maptime; break; }
}
```
```zs
let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z - range, range * 2.0, range, false);   // range = 1200
```
`mLastPaint` only gets stamped when a new target is added. When the search finds nothing new, the `>= 3` gate stays open, and FindTargets runs on every tic. "Nothing new" covers an empty cone, every visible monster already ringed, or a target out of sight. FindTargets walks a 2400x2400 blockmap box (about 19x19 blocks), which includes Brutal Doom corpses and gibs. It runs `acos` on each candidate and `CheckSight` on each one inside the cone.

The off trigger both revs the saw and paints rings (README rows 4 and 6). So whenever the player holds the trigger to rev and grind a monster at the plate, this search runs every tic for the whole hold, usually with nothing new to find. That is the exact grind scenario, in a crowded BD map, and it is the likely cause of "laggy features".
- **Confidence:** high. **Pattern:** (4).
- **Fix:** move `mLastPaint[i] = Level.maptime;` out of the loop so every search stamps it, which restores "one search per 3 tics". Better still, also cap the radius or reuse the candidate list between searches.

---

## 2. Turned shots go the way the player walks, snap-turns or rides a stair, not off the plate
`zscript/ssq/guard.zs:503-512` (PlateTravel), used as the swing at `guard.zs:820` (BatBack), `:861` (Deflect) and `:622` (bullet return). The effect is in DeflectDir at `guard.zs:781-791`.

```zs
return pose.pos[1] - pose.pos[0];   // absolute: includes the body's own travel
...
Vector3 dir = DeflectDir(mo, sh.pos, sh.vel, n, shooter, -PlateTravel());
...
if (sl > 0.3) { double k = min(2.0, sl / max(vl, 8.0) * SSQ_Handler.SV('ssq_deflect_swing', 3.0));
                d = d.Unit() + swing / sl * k; }
```
PlateTravel is deliberately absolute, which is correct for the sweep's geometry. But DeflectDir also uses it as "the way the shield was moving", the default "Mirror Swing" turn. That value includes the pawn's own walking, run and strafe, the 15-unit jump of a snap turn, and a stair step or lift.

Example: the player strafes at walking speed (about 8 u/tic) and holds the shield up against an imp fireball (10 u/tic). Then sl/vl*3 = 2.4, which clamps to 2. The turned ball goes out at roughly 2:1 toward the strafe direction, not off the face. While running, almost every blocked shot flies along the run. A block on the tic of a snap turn sends the shot sideways. A block while walking down stairs sends it into the floor. README: "pushed the way the shield was moving".
- **Confidence:** medium-high. **Pattern:** (2).
- **Fix:** pass the body-relative arm motion as the swing, not PlateTravel. For example `swing = pose.Vel()` (already in the body frame, units per tic), or `PlateTravel() - (body[0] - body[1])`. Keep the absolute PlateTravel for the sweep's Crosses walk only.

---

## 3. The pose's "body frame" turns with the head, so a head turn reads as an arm swing (false bash / perfect block)
`zscript/ssq/state.zs:1282` and `zscript/ssq/pose.zs:74-99`

```zs
mPose[i].Push(bodyNow + SSQ_Hand.UnpackPos(e.Args[0]), bodyNow, mo.angle, yaw, pitch, roll, grip != 0, Level.maptime);
```
```zs
Vector3 Rel(int k) { Vector3 d = pos[k] - bod[k]; double c = cos(byaw[k]), s = sin(byaw[k]); return (d.x*c + d.y*s, d.y*c - d.x*s, d.z); }
```
`byaw` is `mo.angle`, and in QZD that is the headset's yaw. The mod's own BodyKeep and turnkeep comments are built on that: "a head turn does not" turn the body. Vel, VelAt and ThrowVel cancel the pawn's yaw change out of the hand offset. That is correct for a snap or smooth turn, which really moves the hand. It is wrong for a plain head turn, where the hand does not move but its de-rotated offset sweeps round at the head's angular rate.

Numbers: a hand held 0.5 m (17 u) from the head axis and a 3 deg/tic glance give 17 x 0.052 x 35 = about 31 u/s of fake motion. That is over `ssq_perfect_speed` 25. A 6 deg/tic look gives about 62 u/s, over `ssq_bash_speed` 45 even before `pushPath` adds sustain (guard.zs:1068-1069). The fake velocity is tangential. With the shield held at an angle in front-left, a quick look left gives it a big component along the face normal.

What goes wrong:
- (a) A monster against the plate gets bashed when the player only looks away.
- (b) Blocks during a head turn come out "perfect": higher ring, hit-stop, 1.6x return, and slow motion when that is enabled.
- (c) ShoveAtBody (state.zs:646) holds a throw for its bash.
- (d) A real push made while turning the head can be cancelled out.

The same field also causes a one-tic mismatch on a snap turn. The pawn angle changes on tic T, but the controllers (and so the hand offset) follow a tic later, per turnkeep's own measurement. That gives one tic of an apparent 15-unit jump and back, which is the false-bash case the pose.zs comment says it fixed.
- **Confidence:** medium. The engine semantics are established in the mod's own comments; I have not seen it on a headset.
- **Fix:** push the body keeper's yaw instead: `BodyYaw(mo)` (synced `mBodyYaw`, which only turns with snap/smooth turns; it falls back to `mo.angle` off VR). BodyKeep runs and sends `ssq-body` before SendPose in the same WorldTick (state.zs:467-468), so the yaw arrives in order with the pose.

---

## 4. Disc, grind, bash and the throw's bash wait all hit friendly monsters; rings and Wedge skip them
- `zscript/ssq/disc.zs:534-537` (SpecialMissileHit)
- `zscript/ssq/guard.zs:1110-1111` (HeldTick grind/bash)
- `zscript/ssq/state.zs:661-662` (ShoveAtBody)

```zs
if (!t || t == mo || !t.bShootable || t.health <= 0) continue;
if (t.player && !deathmatch) continue;          // no bFriendly test
```
FindTargets (disc.zs:269), GazeTarget, Wedge (guard.zs:973), NearestFoe and Hunt all skip `bFriendly`. SpecialMissileHit, HeldTick and ShoveAtBody do not. Elsewhere in the series, RSQ Saber "does not cut ... friendly monsters" and the Whip skips them.

What goes wrong with an ally present (BD's summoned marines, MBF-style friends, Miniboss's "Legendary Allies"):
- A free throw (FindLocks with no rings), or any throw whose path crosses an ally, bisects it or embeds in it. The disc then grinds the ally for 21 tics.
- Revving the shield next to an ally grinds it.
- A shove bashes it and flings it into a wall (Wall Slam).
- Similarly, WorldHitscanPreFired (state.zs:1213-1214) only skips player shooters, so an allied marine's bullets that cross the plate are eaten and returned at the ally (deflect aim 0 / Spartan) or mirrored.
- **Confidence:** medium (needs an ally in play). **Pattern:** (5).
- **Fix:** add `if (victim.bFriendly && !deathmatch) return 1;` in SpecialMissileHit, and `if (t.bFriendly && !deathmatch) continue;` in HeldTick and ShoveAtBody. In WorldHitscanPreFired, also skip `shooter.bFriendly`.

---

## 5. The disc's bisect is DMG_FORCED and kills INVULNERABLE monsters
`zscript/ssq/disc.zs:580-589`

```zs
if (tiers && !victim.bBoss && !victim.bBuddha && sh <= fodder)
{ ... victim.DamageMobj(self, thrower, gib, 'Saw', DMG_FORCED); ...
```
DMG_FORCED skips invulnerability, NODAMAGE and DamageFactor. The code already excludes buddha for exactly this reason, but not `bInvulnerable` or `bNoDamage`.

Example: RSQ Monsters' EX white soul spawns `RS_SkullWSoulEX1` (Monster, +INVULNERABLE, Health 80, Monsters/zscript/monsters/lostsoul/RS_LostSoulFX.zs:803-816). With BD22 tiers on (fodder 250) or Cleaver, one disc hit gibs these designed-to-be-immortal orbiting skulls. The same applies to any mod's script-invulnerable phase on a small monster.
- **Confidence:** medium (low impact on vanilla tiers).
- **Fix:** add `&& !victim.bInvulnerable && !victim.bNoDamage` to the bisect condition, so the hit falls through to the glance or grind with ordinary damage.

---

## 6. Saber Over Shield reads the raw main-hand position against the synced plate: the brace drops out while moving
`zscript/ssq/state.zs:1485`

```zs
Vector3 hand = mo.AttackPos;                     // raw, anchored to the last frame's eye
...
Vector3 C = SSQ_Guard.PlateCentre(mo, pose, false);   // HandSync-fixed, this tic's body
```
The blade line comes from the unfixed AttackPos. The plate it is tested against comes from the pose, which is `SSQ_HandSync.Fix`ed to this tic's body. When walking or running (up to ~8-16 u/tic), on stairs, or on a tic with no rendered frame, the two are offset by the body's travel. The brace gap is only 15 cm (about 5 u), so the 1.3x block widening flickers or drops whenever the player moves with the saber resting on the shield.
- **Confidence:** medium-low. **Pattern:** the brief's AttackPos engine fact.
- **Fix:** `Vector3 hand = SSQ_HandSync.Fix(mo, mo.AttackPos, 0);`

---

## Checked and found sound
- Stale maptime stamps: SSQ_Handler is a per-level EventHandler, so it resets on map change. In the PERSISTENTPOWER SSQ_Guard, `lastPushTic`, `lastBlockTic`, `lastSweepTic` and `lastPerfectShotTic` are only compared for equality, and `growTic` and `grindWhen` heal themselves. `mSwingFrom` has a cross-level guard.
- Disc never coming home: the age cap calls `Done`; there is a NOCLIP fallback after `ssq_home_patience`; a dead or missing thrower goes home; `mState == FLYING && !mDisc` resets to STOWED. SpecialMissileHit returns 1 for non-shootable solids, so P_BounceActor never explodes it. Hexen bounce has no NotOnSky, so sky walls bounce it.
- Embed: it leaves when the victim dies, becomes unshootable or times out, and moves on to the next lock.
- The rev loop sound is stopped on every path out of the hand (Unstow, YieldToPick, Deselect).
- Per-tic missile list and the sweep are cheap. HeldTick and ShoveAtBody iterators are small radius. Hunt runs every 4 tics; NearestFoe only on a ricochet.
- turnkeep.zs mirrors TacticalRig's keeper. It is transient and re-primed on load or level change. I found no bug in it beyond its known reliance on the one-tic controller lag.

## Summary
ShieldSaw's most expensive problem is a performance bug: while the off trigger is held (which is also how the saw revs and grinds), the ring painter runs a 1200-unit blockmap search with sight checks every tic whenever it finds nothing new, because the 3-tic gate is only stamped when a ring is added. The gameplay bugs:
- Shots turned with the default "Mirror Swing" go along the player's own walking, snap-turn or stair motion, because the swing is the plate's absolute travel.
- The synced pose cancels the head's yaw (`mo.angle`) rather than the body's out of the hand motion, so quick head turns read as arm swings and can produce false bashes and perfect blocks. The fix is to push the already-synced `BodyYaw`.
- The disc, grind, bash and muzzle block do not exclude friendly monsters, even though the rest of the mod does.
- The DMG_FORCED bisect kills INVULNERABLE small monsters.
- Saber Over Shield tests raw AttackPos against the HandSync-corrected plate, so the brace drops out while moving.

Each fix is one to three lines.
