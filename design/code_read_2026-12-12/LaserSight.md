# LaserSight: code-read review

Scope: LaserSight/zscript/rsqls: sight.zs, beam.zs, hand.zs, learn.zs, head.zs, colors.zs, bdbore.zs, menu_rows.zs, and the `RSQLS_BeamLayer` item in muzzles.zs.

Skipped as shared templates or generated data: cvkeep.zs, lookup.zs, rsmenu.zs, the tables in muzzles.zs, sets.zs and rsqbw.zs, and tools/.

I read the code only. Nothing was run. For the gun pack's re-fire in finding 2, I checked weaponsets/*/zscript/rsq/muzzle.zs.

---

## 1. The hands are read raw from AttackPos/OffhandPos, with no HandSync. The beam pokes through walls you walk toward, and the dot shivers while you strafe. Confidence: medium

`LaserSight/zscript/rsqls/hand.zs:39`
```
static Vector3 Grip(PlayerPawn pmo, int h) { return (h == 0) ? pmo.AttackPos : pmo.OffhandPos; }
```
`bdbore.zs:107` reads the same: `Vector3 hp = (h == 0) ? mo.AttackPos : mo.OffhandPos;`.

`sight.zs:658-683, 765-779` trace the dot and the beam length (`hitCm`) from a muzzle built on that point, in WorldTick.

This mod is not in the HandSync list (tools/handsync). Its zscript.txt has no handsync.zs, although DistanceGrab, Melee, ShieldSaw, Grapple, GunCards and TacticalRig all use it.

What happens:
- AttackPos is the last rendered frame's hand. It hangs off that frame's interpolated eye, and the pawn has not yet taken this tic's step.
- The beam, though, is drawn by the renderer every frame on the hand as it is *now*.
- So the trace origin sits about one tic of body travel behind the drawn gun: 4.75 units walking, up to about 16 running. When frames are slower than tics, the stale field stays a whole step behind, and the owner's "laggy" loads are exactly that case.

**Scenario A:** run at a wall with the gun pointed at it. `hitCm` is measured from a point up to about 16 units (around 45 cm) behind the drawn muzzle, so `RSQLS_Beams.Length` picks a rod that long too. The beam is a HUD model drawn over the world (sight.zs:18-20), so it shows through the wall.

**Scenario B:** strafe while pointing at a wall. The trace line is shifted sideways by the lag, so the dot slides and jitters by up to a step against where the drawn beam ends.

The By-the-Gun readout and the arc's start also use `Grip`.

**Fix:**
- Generate a `RSQLS_HandSync` copy (tools/handsync/gen_handsync.sh) and pass every play-side hand read through `RSQLS_HandSync.Fix(pmo, raw, ctrl)`. That covers `RSQLS_Hand.Grip` and `RSQLS_BDBore.LineFrom`'s `hp`.
- For the beam length only, also take off the body's travel this tic along the beam: `hitCm -= max(0, pmo.vel dot dir) * 100 / Upm()`.

## 2. Spread Ring: every BD/weapon-set shot is counted twice, the second copy including the 3.85/3.36 degree bore, so the ring is about 4 degrees wide on perfectly accurate guns. Confidence: medium

`learn.zs:135-151`
```
override bool WorldHitscanPreFired(WorldEvent e)
{ ... if ((e.AttackLineFlags & LAF_ISMELEEATTACK) || !Triggered(off ? 1 : 0)) return false;
  double dA = abs(Actor.DeltaAngle(pmo.angle, e.AttackAngle));
  double dP = abs(e.AttackPitch - pmo.pitch);
```
The weapon packs' `RSQ_Muzzle.WorldHitscanPreFired` (weaponsets/*/zscript/rsq/muzzle.zs:496-525) cancels each main-hand shot. It then fires it again with `LineAttack(sa + da, ..., sp + dp, ..., flags | LAF_ABSPOSITION)`, where `da`/`dp` is the bore offset of about 3.85 degrees in yaw and 3.36 degrees in pitch.

That re-fire passes through every handler's WorldHitscanPreFired again. `RSQLS_Learn` is a static handler, and those run before the level's handlers, so it records both the original shot and the bored re-fire, and the re-fire passes the trigger test too.

Half the samples therefore carry the bore offset, and the 95th percentile can never be below it.

**Scenario:** turn Spread Ring on and fire a BD pistol three times. A ring of about 4 by 3.4 degrees appears (roughly 70 cm across at 10 m), well above the 0.75 degree minimum, on a gun with almost no spread.

**Fix:** in `RSQLS_Learn.WorldHitscanPreFired`, ignore re-fires with `if (e.AttackLineFlags & LAF_ABSPOSITION) return false;`. The original shot is still seen, because static handlers run first.

## 3. A learned grenade arc costs up to 140 LineTraces and about 90 actor moves per hand, every tic. Confidence: medium (performance)

`sight.zs:745-760` (arc trace), `1059-1078` (LayArc), `1106-1130` (LayArcBeam)
```
for (int i = 0; i < ARC_TICS; i++) { ... pmo.LineTrace(..., sl, ..., TRF_ABSPOSITION, pos.z, pos.x, pos.y, t) ... }
...
for (int k = 0; k < SEG_N; k++) { ... Put(a, ..., from); a.Angle = ang; a.Pitch = pit; a.Scale = ...
```
What runs for each hand holding a gun whose lob has been learned:
- One LineTrace for every simulated tic of flight, up to 140 when the gun is aimed high.
- 24 `ArcDot` and up to 64 `ArcSeg` actors moved with `SetOrigin` (sector relink). The 64 crossed-quad models are also rendered.

This happens every tic the gun is held, aimed at anything, even when the arc has not moved.

**Scenario:** carry the BD grenade launcher (dual-wield doubles it) and aim upward in a fight. That is a few hundred traces plus about 180 relinks per tic on top of the rest of the series. It is a likely "laggy grenade launcher" report.

**Fix:**
- Simulate in 2-tic steps: double the velocity per step, apply 4g, and halve ARC_TICS. The trace count halves and the visible arc is the same.
- Skip LayArc/LayArcBeam when the muzzle and direction moved less than about 0.5 units or 0.5 degrees since the last tic.
- Cap SEG_N at about 32.

## 4. The static translation caches keep their ids across a save load, so loading another session's save can repaint the beam and dot in the wrong colour or fade. Confidence: low-medium

`beam.zs:56-59, 198-223` (`tKey/tFade/tId`, 32 slots) and `colors.zs:73-118` (`cacheRgb/cacheId`, 24 slots). Both live in StaticEventHandlers and are never cleared.

As I understand the engine (not checked against the qzd source in this repo):
- `Translation.AddTranslation` stores into the level-scripted translation slots.
- Loading a savegame writes the save's tables back over those same indices.
- Tables made since launch keep their indices, but an index the save also used now holds the save's table.

**Scenario:** start a new game, so red ends up at index N. Then load a save from an earlier session in which index N was, say, a cycling hue or another fade. The cache still hands back N for red, so the beam or dot draws in the saved table's colour or fade until that cache slot is evicted, which never happens with steady settings.

**Fix:** clear both caches when a save is loaded (`WorldLoaded` with `e.IsSaveGame`: `tN = tNext = 0`; `cacheN = cacheNext = 0`). This is cheap, because the engine dedupes on the next miss.

## 5. With Cycle Colours on, both tint caches miss on every hue step. Confidence: medium (performance, only with Cycle Colours on)

`beam.zs:41` `const TINTS = 32;`, `colors.zs:23` `const CACHE = 24;`, and `sight.zs:535-541` (36 hues, the two hands half a turn apart).

The two hands walk the same 36 hues 18 steps apart, which makes 36 live keys per cache (more for the beam, whose key also carries the light-dependent alpha step). That is more than the FIFO holds, so every hue change, about 12 a second across both hands, misses in both caches.

Each miss:
- rebuilds a 254- or 256-entry `Translation` in the VM, and
- makes the engine's `StoreTranslation` memcmp it against every stored table, a list that keeps growing.

**Fix:** raise TINTS to 128 and CACHE to 64, or key the cycling hues into a fixed 36-entry table.

---

Checked and found sound:
- `RSQLS_Sight` is a per-level EventHandler, so its maptime stamps (`sparkNext`, `lastFireTic`, transient) cannot carry across maps.
- `RSQLS_Learn`'s static `trigTic` handles a stale stamp from the last map (the `d >= 0` test), and the stamp refreshes on the next press.
- The beam layer, spot, glow, light, arc, ring and readout are all hidden on death, on weapon switch, on steadying and when the mod is turned off, because WorldTick runs every tic whatever the weapon.
- No area damage, no actor respawning, no per-tic blockmap or thinker iterators.
- The M8F hold and give-back logic.
