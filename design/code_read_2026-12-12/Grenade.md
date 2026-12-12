# Grenade/ code read (grenade, barrels, explosion visuals)

Most severe first. I did not review the generated copies (throw.zs, cvkeep.zs, lookup.zs, rsmenu.zs, gcsprites.zs, barrel_data.zs, flip_data.zs). I checked each of the six proven patterns. Patterns 1 (maptime stamps), 2 (hand speed) and 6 (respawned map actors) did not show up here: the barrels are swapped through CheckReplacement, so TID, special and args are kept.

---

## 1. PERF: Ceiling Fit runs a full set of engine lookups every tic for up to 512 other-mod actors and every live effect of our own

`explosions.zs:265-281, 375-386` (RSQGN_CeilWatch). On by default ("Ceiling Fit: All Mods"):
```
static const String KEY[] = { "explo", "boom", "blast", "nuke", "mushroom", "fireball", "flame", "flare", "smoke", "burst", "kaboom" };
...
if (!a.IsFrozen() && !Same(i)) { Fit(i); Keep(i); }
```
`Same()` holds only while the actor's x, y, z, scale, sprite and frame all stay the same. Smoke rises, flames and flares animate, and particles fly, so nearly every watched actor misses the key every tic and runs the full `RSQGN_CeilFit.Fit` (`explosions.zs:196-206`). That is `PointInSector`, `GetTexture`, `GetSpriteTexture`, `GetScaledSize`, `GetScaledOffset` and `GetZAt`, followed by 10 array writes in `Keep()`. All of that happens before the cheap "already under the ceiling" exit. The word list matches decoration that spawns all the time. RSQ Gore alone has `RSQGO_K_HitpuffSmoke`, `RSQGO_K_CasingSmoke` (one per shot, `Gore/zscript/rsqgo/chunk_cards.zs:41157`), `*Flare*`, `*FlameTrails*` and `*Explosion*` cards, and Brutal Doom adds its own smoke and flares. In a firefight the 512-slot list fills with small smoke puffs that can never reach a ceiling.

Our own effects do the same thing with no key at all. Each one calls `Fit` every tic:
- `RSQGN_BarrelLayer.Apply` (`barrel.zs:500-506`, up to the 600-effect cap)
- `RSQGN_BarrelEmber` (`barrel.zs:562-564`)
- `RSQGN_Flip.Show`
- every `RSQGN_FxBase` and blast.zs actor (`kinds.zs:512`, `blast.zs:22/127/188/278`)

- **Scenario:** with Gore or BD loaded, a long shotgun/chaingun fight plus a barrel chain means roughly 500 to 1,100 full ceiling fits a tic. The owner reports explosion lag, and this is the likely steady cost behind it.
- **Confidence:** high that the work happens; medium on how big it is.
- **Minimal fix:**
  1. At the top of `Fit`, exit early using the actor's own cached `a.ceilingz` (free, and kept current by SetOrigin and movement). Cache each (sprite, frame)'s top offset in a Map, then test `p.z + top * sy < a.ceilingz - MARGIN` before any engine call. Use `PointInSector`/`GetZAt` only when that test fails or the sector has 3D floors (`Plain()` already knows which sectors do).
  2. In CeilWatch, skip actors whose art is small, e.g. `GetDefaultByType(cls)` scale times sprite height under 48 units, cached per class in `looksBy`. Also drop "smoke"/"flare"/"flame" from the default word list, or put them behind a separate row.

## 2. PERF: the Smoke grenade walks a 3072x3072-unit blockmap box every tic for 12 seconds

`kinds.zs:380, 405-411`:
```
const REACH = 1536.0;
...
let it = BlockThingsIterator.Create(self, REACH);
while (it.Next()) { ... if (Blinds(t)) ... }
```
Since 2026-11-27 (rig item #24) this runs on every world tic, not every 17. The cloud lasts `(8 + 4*lv) * TICRATE` = 420 tics. The box takes in every blockmap thing within 1,536 units: monsters, corpses, BD gibs and pickups. Each one costs a script-side loop iteration, and `Blinds()` does vector math for each monster.

- **Scenario:** throwing two smoke grenades in a big open BD arena with corpses around means two full-arena blockmap sweeps a tic for 12 s, which is a visible hitch. Pattern 4.
- **Confidence:** high.
- **Minimal fix:** sweep the 1,536 box only on the puffs' pass (every 17 tics) and keep the monsters it finds that have a target in an `Array<Actor>`. On the other tics, loop only that array and call `Blinds()`/`LoseTarget()`, which keeps the "blind every tic" behaviour. Alternatively, do the per-tic sweep at `cloud + 64` radius for the "inside" test and leave the long line-cross test on the 17-tic pass.

## 3. A monster killed while Charmed never counts as a kill, so the map's kill % can no longer reach 100%

`kinds.zs:469-491`:
```
wasFriendly = owner.bFriendly;
owner.bFriendly = true;
...
override void Undo() { ... owner.bFriendly = wasFriendly; ... }
```
The engine's `CountsAsKill()` is `COUNTKILL && !FRIENDLY`. `AActor::CopyFriendliness` in `ext/qe/src/playsim/p_mobj.cpp:813/828` takes `total_monsters` off and puts it back around a friendliness change for exactly this reason. Setting `bFriendly` directly leaves `total_monsters` unchanged. When the charmed monster dies (killed by your grenade, your gun, or the monsters it is fighting), `Die()` sees FRIENDLY and does not add to `killed_monsters`. `Undo()` only runs afterwards, from `DoEffect`.

- **Scenario:** charm a group of imps, then shoot them or let them die in the fight. The intermission shows 9x% kills forever, and the "all monsters killed" goal is lost (Doom Arcade).
- **Confidence:** medium-high. The engine rule is confirmed by CopyFriendliness; I did not run it.
- **Minimal fix:** do what CopyFriendliness does. In `Turn` (when `!wasFriendly && owner.bCountKill && owner.health > 0`) run `level.total_monsters--`, and in `Undo` run `level.total_monsters++` (and `level.killed_monsters++` if `owner.health <= 0`). Or, in an `AbsorbDamage`/`ModifyDamage(passive)` override, put `bFriendly` back to `wasFriendly` before a lethal hit lands.

## 4. Standing down for BD22 VR: switching weapons while a grenade cooks stops the fuse logic, and the grenade goes off in your hand the next time you select it

`hand.zs:393, 286-292, 317-323, 420-425`:
```
override void WorldTick() { MenuRefresh(); if (!Live()) return; ...
static bool Held() { ... HandOf(players[n]) >= 0 ... }
static int HandOf(PlayerInfo p) { ... if (p.ReadyWeapon is "RSQGN_Grenade" && (p.PendingWeapon == WP_NOCHANGE || ...)) return 0; return -1; }
```
`Live() = Active() || Held()`. When this pack stands down (BD22 VR Reloaded loaded with Replace BD Grenade off, or Grenades: Off) and the player picks another weapon, `HandOf` returns -1 on the tic the switch starts. `Held()` is then false, `Live()` is false, and WorldTick returns before the per-player loop that would `DropLive` the lit grenade. `armed` and `spoon` stay true and `cookTic` stays old. The next time the grenade comes up, `cooked >= fuse` and it calls `Boom(...,"cooked too long")` at once.

- **Scenario:** BD22 VR with Replace BD Grenade off. The README says a carried grenade "still works". The player cooks it and then switches to a gun, which per README should drop it at their feet. Nothing drops. Minutes later they pick slot 9 and blow themselves up.
- **Confidence:** medium. It depends on the configuration, and this is the case the 11-09 "a grenade in a hand always works" fix was written for.
- **Minimal fix:** count a pending cook as live, e.g. in `Held()`: `|| (h && (h.armed[n] || h.quickAt[n] > 0))`. Or make the per-player drop/reset loop run before the `!Live()` return.

## 5. PERF: every missile in the game is tracked and copied every tic, and the thrown-grenade walks are still full thinker walks

`hand.zs:212-220, 397-411, 549-551`:
```
if (!a || !a.bMissile || a is "RSQGN_Thrown" || a is "RSQGN_Bomblet") return;
... missiles.Push(a); missLX.Push(...)
...
for (int i = 0; i < missiles.Size(); i++) if (missiles[i]) { missLX[i] = ...; missLY[i] = ...; missLZ[i] = ...; }
PruneMissiles();
...
if (AnyThrown()) it = ThinkerIterator.Create("RSQGN_Thrown");   // per hitscan pellet
```
The comment at :201 says the list is "kept only while a thrown grenade exists to be shot", but `WorldThingSpawned` pushes every missile whether or not one exists. The copy and prune loops then run every tic for all of them. BD and RSQ Gore fire many short-lived missiles (blood, casings, and `RSQGO_Missile('CasingSmoke', ...)` per shot). In addition, while any grenade is out (3+ s), WorldTick (:400) and every hitscan pellet (:550) walk the whole thinker list with `ThinkerIterator`, even though `thrownLive` already holds the exact set. A super shotgun gives 20 walks in one tic.

- **Scenario:** a sustained BD fight with a grenade in the air costs a constant per-tic loop plus dozens of full thinker walks a tic while the grenade flies. Pattern 4 (smaller scale).
- **Confidence:** medium.
- **Minimal fix:**
  - In `WorldThingSpawned`, skip the push when `!AnyThrown()`. ShotByMissile only needs missiles that exist while a grenade is out; its swept test already falls back on the spawn position.
  - Run the copy and prune loops only when `AnyThrown()`.
  - In WorldTick and ShotTest, loop `thrownLive` instead of creating a ThinkerIterator. Order does not matter: QZD has no netplay, and ShotTest sends the first hit only.

## 6. Quick Grenade can take the last grenade while the pin of the one in hand is already out, so the hand throw is free

`hand.zs:693, 701, 726-729, 634, 837`:
```
if (quickAt[n] > 0 || level.maptime < quickFree[n] || armed[n]) return;   // checked at the press only
...
void QuickThrow(...) { if (pmo.CountInv("RSQGN_Ammo") <= 0) return; pmo.A_ThrowGrenade(...)
```
`armed` is checked at the key press, but the grenade leaves 17 tics later and that check is not repeated. If the player pulls the ring during those 17 tics (`rsqgn_pin` only needs ammo > 0 at that moment), the quick throw takes the last grenade. The armed grenade in the hand is then thrown by `Throw()`, which spawns it even with 0 ammo (`TakeInventory` on 0 is a no-op).

- **Scenario:** with 1 grenade left, press Quick Grenade and pull the pin at once. Two grenades go out for one.
- **Confidence:** medium (narrow).
- **Minimal fix:** in `QuickThrow`, `if (armed[n]) { quickAt[n] = 0; return; }`. Or in `Throw`, refuse when `CountInv("RSQGN_Ammo") <= 0` and the grenade was not cooked from an already-paid state.

## 7. Ceiling Fit moves other mods' projectiles (gameplay), not just their art

`explosions.zs:250-258, 361-373`:
```
if (!a || a.player || a.bIsMonster || a is "Inventory" || a.bFlatSprite || a.bWallSprite) return false;
...
if (z < a.pos.z) a.SetZ(z);
```
`Looks()` does not exclude `bMissile`. A moving projectile whose class name contains fireball, flame or blast (BD and monster-pack fireballs, flamethrower shots, other series mods' "Blast" projectiles) and whose tall sprite would reach the ceiling is pushed down with `SetZ` every tic. That changes where it flies and what it hits, against the file's own rule that "NOTHING HERE TOUCHES GAMEPLAY".

- **Scenario:** a flame or fireball projectile fired along a low corridor drops toward the floor and hits a monster or step it should have flown over.
- **Confidence:** low-medium. It depends on which packs' class names match.
- **Minimal fix:** in `Looks()` / `WorldThingSpawned`, also skip `bMissile` and anything without `bNoInteraction`/`bNoBlockmap` (only fit pure decoration). Or scale such actors and never call SetZ on them.

---

## Summary

I read every non-generated script in Grenade/ (hand, thrown, kinds, barrel, explosions, blast hooks, bdlaunch, flip, pops, scatter, weapon, upg) and checked callers and callees for each finding. The most important results are performance problems in the explosion visuals and the Smoke grenade:
- The all-mods Ceiling Fit, plus our own effects' per-tic fit, runs about six engine lookups per actor every tic for up to roughly 1,100 actors. Smoke, flare and flame decoration from Gore and BD fills the list. This is the most likely cause of the reported explosion lag.
- The Smoke grenade walks a 3072-unit blockmap box every tic for 12 s.
- The grenade handler tracks and copies every missile every tic and still runs full ThinkerIterator walks per hitscan pellet while a grenade flies.

The gameplay bugs:
- Charm turns monsters friendly without adjusting `total_monsters`, so kills made while they are charmed are never counted and the map's kill % stops short of 100%.
- When the pack stands down for BD22 VR, switching weapons mid-cook skips the drop-at-feet logic, and the grenade explodes in your hand when you next select it.
- Quick Grenade racing a pin pull gives a free grenade.
- Ceiling Fit can move other mods' projectiles.

The six proven patterns did not otherwise appear: no maptime stamps carried across maps, the barrel swap keeps map-thing data through CheckReplacement, and the throw-speed path is in the generated throw.zs, which I did not review.
