# SlowMo — code-read review

Scope: SlowMo/zscript/rsqsm/{clock,down,downlook,plate,body,round,smooth,reverb,arrows,countdown}.zs. Skipped: cvkeep.zs, lookup.zs, rsmenu.zs (generated templates).

## Main focus: time scaling stuck on after death, map change, menu or save load

I found nothing that leaves the world, a slowed actor or the player stuck slowed after any of the four:
- **Map change.** `RSQSM_Clock.WorldUnloaded` (clock.zs:306-325) puts back every listed actor with `Drop` and the player's own gravity and speed with `MeRestore`. `WorldLoaded` (clock.zs:263-271) resets `on`, `scale`, `target`, the pulse, `autoReady`, the smoke and dive stamps and the arrays. `RSQSM_Down.WorldUnloaded` lets go of BUDDHA, the crouch heights, the grey sectors and DarkDoomZ.
- **Save load.** Every value that changes an actor (`act`, `fac`, `baseGrav`, `baseSpeed`, `meK`, `meGrav`, `scale`, `pulseUntil`) is saved, and so is the actor it changed. Only caches are transient. The leftover maptime stamps all live in the per-level clock, never in a StaticEventHandler or an inventory item, so pattern 1 does not apply.
- **Death.** The smoke ends on death (`SmokeKeep`), the dive ends on death (clock.zs:1087), the reload tracking ends on death (clock.zs:1993), and a DOWN that fails calls `End` and lets go of BUDDHA. A held toggle does carry on through the death camera: with Adrenaline on it lasts until the meter runs dry, with it off for up to Slow Motion Length. But in single player a death reloads the level or a save, so nothing carries over.
- **Menu.** Changing a setting mid-slow is picked up the next tic (Slow Me Too off leads to `MeRestore`, Smooth off leads to `Release`). One exception: turning `rsm_yield` on mid-slow while a rival mod is loaded makes `WorldTick` return before `Process`, so the listed actors stay slowed. That needs a rival mod loaded and is not worth fixing.

## Findings

### 1. Gather turns into an O(n²) search every 17 tics once one actor is out of order (performance), medium
clock.zs:1554-1560
```
while (j < n && !act[j]) j++;
if (j < n && act[j] == a) { j++; continue; }
int k = act.Find(a);
if (k < act.Size()) { if (k >= j && k < n) j = k + 1; continue; }
```
This walk assumes that `act` is in the same order as the thinkers. Any actor that is listed late is appended at the end of `act` but sits early in thinker order. That happens when:
- something comes into the 3000-unit range during a slow (the player moves, a monster closet teleports in), or
- an actor leaves range and comes back, or
- a DIES_SLOW barrel is listed on death (clock.zs:1850), or
- a dropped or thrown item loses its Owner.

At the next Gather the iterator meets that actor, `Find` returns an index near the end, and `j` jumps to `k+1`, which is about `n`. Every listed actor after it in thinker order then fails the one-compare test and pays a full `act.Find`. With 2000–4000 listed actors that is millions of compares on one tic, twice a second, for as long as the slow lasts (a smoke is 15 s, a DOWN 9 s). This is likely part of the lag the owner reports during long slows on Brutal Doom gore maps.

Fix: never jump far ahead. Look at a small window first, e.g. `for (w = j; w < min(n, j + 8); w++) if (act[w] == a) { j = w + 1; found; }`. If that misses, do the full `Find` and `continue` without moving `j`. Stale entries just ahead of `j` are still skipped, and one out-of-order actor costs only one Find.

### 2. A save made mid-DOWN brings back the plate's crosshair and chevron quads, which then never go away, medium
down.zs:293-301
```
// a save keeps the plate's quads but not the transient plate that drove them: clear them, the plate rebuilds
if (e.IsSaveGame)
{
    let it = ThinkerIterator.Create("RSQSM_PQuad");
```
On a load, `WorldLoaded(IsSaveGame)` runs before the saved level is read in. body.zs:74-77 measured this, and down.zs:362 even says no WorldLoaded arrives. Either way this iterator never sees the saved `RSQSM_PQuad`s.

Scenario: Black and White World is off (with it on, the quads are hidden while grey, so the saved ones are invisible). The player saves (or quicksaves) while DOWN, or within 20 tics of killing the target, then loads. The crosshair and the six trail chevrons stay frozen in mid-air for the rest of that map. A new plate draws new ones beside them. Each further save and load adds more.

Fix: move the cleanup to the first `WorldTick` after a load, as `ddzLoadSeen` already does (down.zs:368). While `plate` is still null, destroy every `RSQSM_PQuad`.

### 3. The wrist cross compares hand positions from the last rendered frame with this tic's head, so it fails while moving or on lifts, low-medium
clock.zs:2432-2444
```
Vector3 head = (pmo.pos.xy, p.viewz);
Vector3 a = pmo.AttackPos, b = pmo.OffhandPos;
...
double ahead = (d.xy dot fwd) / 34.0;
double up = d.z * 1.2 / 34.0;
... && ahead > 0.12 && ahead < 0.6 && up > -0.40 && up < 0.15;
```
`AttackPos` and `OffhandPos` are written only when a frame renders, anchored to that frame's interpolated eye. `pos` and `viewz` are this tic's. The "together" and "across" tests compare the two hands with each other and are fine. But "ahead" and "up" compare the hands with the head, so they are off by up to a tic of the player's own travel: running forward reads the hands as behind the face, and a lift or stairs shifts "up".

Scenario: the player crosses his wrists while strafing or running forward, or while riding a lift, and nothing happens, or it registers only once he stops. Standing still works.

Fix: use the HandSync template's corrected hand positions, or take the head from the same frame as the hands.

### 4. Reaching a level exit while DOWN carries 1 HP into the next map with the DOWN silently dropped, low
down.zs:321-328
```
override void WorldUnloaded(WorldEvent e)
{
    for (int n = 0; n < MAXPLAYERS; n++)
    {
        Hold(n, false);
        CrouchRestore(n, "the map ends");
        downOn[n] = false;
```
Scenario: the player goes DOWN near the exit (or a script ends the level), crawls into the exit and finishes the map while DOWN. The DOWN ends with neither revive nor fail: no `End`, no `Tell("down.fail")` or `"down.up"`, no ring stop. The player starts the next map at the 1 HP the hold kept him at. The DOWN count `w.downs` keeps the increment, so with Score loaded the next DOWN starts on a shorter clock.

Fix: before clearing `downOn`, treat an exit while DOWN as a revive at the current tier (or at least set health to the 33% floor), and call `End(n, ...)` so the joiners and the music are told.

### 5. BonusStep runs a 2048-unit blockmap search with a sight check on every foe, every 6 tics, while DOWN (performance), low
down.zs:151-157
```
let it = BlockThingsIterator.Create(pmo, BONUS_REACH);
while (it.Next())
{ ... if (d > BONUS_REACH || !pmo.CheckSight(a, SF_IGNOREVISIBILITY)) continue;
```
It runs as long as there are fewer than 10 bonus monsters, which is always the case in a small fight. On a crowded Brutal Doom map that is one CheckSight per living foe within 2048 units every 6 tics, on top of the slow motion's own per-tic work. DOWN lasts at most 9 s, so this is minor.

Fix: when the pool comes up short, run the search less often (every 17–35 tics), and stop it once nothing new has been found twice in a row.

## Summary
Nothing in SlowMo leaves time stuck slowed after death, a map change, a menu change or a save load. Everything an actor's scaling depends on is saved along with the actor. Map changes put every slowed actor and the player back exactly. The smoke, the dive and the reload slow all end on death. The leftover maptime stamps live only in the per-level clock, so none can block a feature on the next map or after a load. The most significant finding is a performance problem (1): the clock's Gather pass turns into an O(n²) `Find` storm every 17 tics as soon as one actor is listed out of thinker order, which happens routinely during long slows (smoke, DOWN) on gore-heavy maps. Next is (2): the save-load cleanup of DOWN's world quads runs before the save is read, so with Black and White World off the crosshair and chevron quads are left floating after loading a mid-DOWN save. Smaller items: the wrist cross reads frame-anchored hand positions against the tic's head (3), so it fails while moving. A DOWN carried through a level exit leaves the player at 1 HP with no outcome (4). DOWN's bonus-monster search is somewhat costly (5).
