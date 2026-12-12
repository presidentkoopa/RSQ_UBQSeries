# Miniboss code read

What I read: handler.zs, bossfight.zs (the meter, the guards, the arrival, the wrist card), boss.zs, items.zs, power.zs, fight.zs, tierup.zs (the loss and LossTick), telegraph.zs (the wind-up, the pins, the big attacks), traits.zs (Charger, Shielded, End), finisher.zs, vrfinish.zs, camp.zs, arrival2.zs, bigfix.zs, bigboss.zs (ExKeep), bigkit.zs, bigacts.zs (the pentagram), rank.zs (the director), thralldrops.zs, kiosk.zs (Watch, Interact, Lucky, input) and parts of fx.zs, bk_vengeful.zs and bk_terror.zs.
Skipped as the brief says: handsync.zs, gestcopy.zs, cvkeep.zs, lookup.zs, rsmenu.zs, original/ and the champions/ vendored code.

---

## 1. The REVENGE / REVIVE damage comeback carries into the next map for minutes (pattern 1). HIGH

`zscript/rsqmb/power.zs:21, 43, 57, 78`
```
int comebackUntil;     // level.maptime the comeback lasts until (0 none)
...
if (comebackUntil > level.maptime) m *= clamp(RSQMB_Handler.CF('rsqmb_comeback_mult', 1.5), 1.0, 4.0);
...
return pw ? max(0, pw.comebackUntil - level.maptime) : 0;
...
pw.comebackUntil = level.maptime + int(secs * TICRATE);
```
`RSQMB_Power` is an Inventory on the player, so it travels to the next map. `comebackUntil` is a `level.maptime` stamp and nothing resets it on a map change (it appears only in the four lines above).
- **Scenario:** the player gets a REVENGE or REVIVE 20 minutes into MAP01 (maptime about 42,000), then exits. On MAP02, maptime starts near 0, so `comebackUntil > level.maptime` stays true for about 20 minutes. Every hit the player deals is x1.5 (and the Boss's "life by time", bigfix.zs, is sized from that inflated damage). Score's DMG readout (`ComebackLeft`) shows a comeback countdown of more than 1,000 seconds.
- **Fix:** make it a countdown, not a stamp: decrement `comebackLeft` in the token's `DoEffect()`. Or, as a minimal fix, in `Mult()` and `ComebackLeft()` ignore any value where `comebackUntil - level.maptime > 60 * TICRATE` (more than the largest `rsqmb_comeback_secs`), and zero it there.

## 2. The meter's per-map reset is keyed on `level.levelnum`, which is 0 for every custom-named map (pattern 1). MEDIUM

`zscript/rsqmb/bossfight.zs:309-313` (the same key is used in bigfix.zs:70 and bigboss.zs:144)
```
if (m.mapStamp != level.levelnum + 1)
{
    m.mapStamp = level.levelnum + 1;
    m.readyAt = now; m.called = false; m.force = false; m.exReadyAt = now; ... m.lastKill = -1000;
```
GZDoom only derives `levelnum` from MAPxx or ExMy names. Maps with other names (and no `levelnum` in MAPINFO) all have levelnum 0, so this "new map" check never fires between two such maps.
- **Scenario:** in a WAD with custom map names, the meter fills 20 minutes into map A (`readyAt` about 42,000) and the player exits without calling it. On map B, `readyAt` is still 42,000:
  - `DirWaited(m.readyAt)` is negative, so the fight does not come by itself for about 20 minutes plus the 60 s wait.
  - The heartbeat phase is off.
  - A held `called` or `force` carries over.

  The same collision makes `RSQMB_Dps` treat the first blow on the new map as part of the last map's burst.
- **Fix:** do the reset from the per-map handler. In `RSQMB_Handler.WorldLoaded`, when it is neither a savegame load nor a reopen, set a handler flag. In BfTick, reset each meter once while that flag is set. Alternatively, stamp with `level.MapName` plus a visit counter kept in the handler.

## 3. HoldTiers walks every actor on the map every 4 tics for the whole fight (pattern 4, performance). MEDIUM

`zscript/rsqmb/fight.zs:157-170`
```
if (level.maptime % HOLD_EVERY != 0 || ...) return;
...
let it = ThinkerIterator.Create(rtJob, Thinker.STAT_DEFAULT);
if (!it.Next()) return;
```
`RS_RetierJob` (Monsters/zscript/monsters/RS_Retier.zs:979, 1010) is created with `new()` and never moved to another stat list, so it sits in STAT_DEFAULT with every actor. A class-filtered ThinkerIterator still walks the whole STAT_DEFAULT list doing IsKindOf checks. In the usual case, where no job exists, it walks all of it before returning.
- **Scenario:** a Brutal Doom map with thousands of actors (monsters, gibs, blood, casings). For the whole fight and landing, every 4th tic carries a full actor-list walk. This is the kind of periodic hitch the owner reports. The "(performance, 2026-11-27)" guard only skips the walk when no fight is on.
- **Fix:** drop the iterator. Calling `HoldTier(s, a)` directly costs one or two service calls per fight monster (at most about 9), which is far cheaper than walking the list. Or ask RSQ Monsters by name whether any job is pending.

## 4. The Boss's "life by time" is sized from damage summed over every monster a blow hits, so splash weapons make Bosses sponges. MEDIUM

`zscript/rsqmb/bigfix.zs:69-77` (DpsNote), used by `BossLifeHP` / `BigLifeHP` at the bind and at every lost life (boss.zs:311-312)
```
int dt = DPS_FIRST;
if (d.mapStamp == stamp && d.lastHit > 0 && now >= d.lastHit && now - d.lastHit < DPS_GAP) dt = now - d.lastHit;
...
d.bDmg[k - 1] += dealt; d.bAct[k - 1] += dt;
```
A rocket, BFG tracer spray or shotgun blast that hits N monsters on the same tic adds N blows of damage but only one blow's time (the other N-1 blows get `dt = 0`). The "damage per second" is therefore total damage across the crowd divided by time, which can be several times what the player can do to one target. The Boss's life is then that number x 20 s (x 60 s for a Big Boss), and it gets 3 lives.
- **Scenario:** the player clears a room of imps with rockets or a BFG, fills the meter and calls the Boss. Each life now takes about N x 20 s of single-target fire, a long sponge fight. This is the opposite of the "about 20 s a life" in the README.
- **Fix:** count at most one blow per tic per player, either the largest `dealt` that tic or the sum on a single victim. For example, keep `lastTicDealt` and on a repeat tic use `max(lastTicDealt, dealt)` instead of adding.

## 5. The Start Fight card stays stuck on the wrist when Bosses is switched off while it is showing (pattern 3). LOW-MEDIUM

`zscript/rsqmb/bossfight.zs:304-305, 341`
```
let m = MeterOf(p, on);
if (!m) continue;
...
if (!on) continue;
...
if (pn == consoleplayer) WristCard(p, m);
```
WristCard is the only code that fades the card and calls `WcRemove` (the weapon layers) or hides `wcCard` (the world quad). With `rsqmb_enabled` 0 it is never reached again.
- **Scenario:** the player looks at the pulse card (it is up, or lingering for 2 s), opens the menu, sets RSQ Boss > Bosses Off and closes the menu. The card's voxel layers stay drawn on the off-hand wrist, or the world quad floats at the hand, until Bosses is switched back on.
- **Fix:** before the `if (!on) continue;`, when `!on` and this is the consoleplayer, call `WcRemove(p.player)`, set `wcAlpha = 0`, and set `wcCard.bInvisible = true` if `wcCard` exists.

## 6. The wrist card's "Always On" face test and the kiosk's hand rays use raw AttackPos/OffhandPos against the body this tic (frame-anchored hands). LOW

`zscript/rsqmb/bossfight.zs:432, 439` (InnerDot / GazeOff, used for `faces` / `wcUp` at line 643) and `kiosk.zs:1283` (HandPos for Interact)
```
Vector3 to = (pmo.pos.xy, pmo.player.viewz) - ((hand == 1) ? pmo.OffhandPos : pmo.AttackPos);
```
The pulse check itself goes through the gestcopy and HandSync template, but these two readers compare the last frame's hand with this tic's eye. While moving or riding a lift, the eye-to-wrist vector (about 20 units) is off by a tic of travel.
- **Scenario:** with Gun Cards' Watch Card set to Always On, the card flickers or misses while the player walks or rides a lift. The same applies to Gun Cards' `fightcard.up` (`wcUp`). The kiosk is only opened standing still, so it is mostly affected while smooth turning in front of it.
- **Fix:** read the hands through `RSQMB_HandSync.Fix(pmo, pos, hand)` and use `RSQMB_HandSync.Body(pmo)` as the eye, as gestcopy.zs:249 does.

---

## Checked and fine (no finding)
- **Area damage:** the telegraph's shots (`RSQMB_BigShot.SpecialMissileHit` passes every non-player), the ring (`RSQMB_Wave`, players only), the puddle (players only), the Charger hit (`p` only) and the pentagram and weak points (a player's blows only) all respect friend and foe.
- **Fight cleanup:** RSQMB_Tele.End and RSQMB_Trait.End unpin everything and clear weak points and fodder when the Boss dies. They are thinkers that tick themselves, so a weapon switch or the player's death leaves nothing hanging.
- **Finishers:** they are keyed on damage type and inflictor, not hand speed (no pattern 2 here).
- **ExKeep:** the Big Boss bar kept through a death is stored in a StaticEventHandler by map name and expires after KEEP_TICS, so a load does not undo it.
- **Score lives:** the LossTick life-spent check skips the kiosk's LUCKY through `kioskLifeTic`.
- **Map actors:** none are destroyed and respawned. Only fight-spawned monsters are destroyed (ArrivalFailed, BeamOut). vrfinish.zs Restore spawns a new body for a monster BD22 already killed, which does not re-trigger the original's map special.

## Summary
I read the Miniboss core (meter, arrival, fight, telegraph, traits, finishers, kiosk, rank and director, damage tokens) against the six proven bug patterns. Six findings, most severe first:
1. **High:** `RSQMB_Power.comebackUntil` is a `level.maptime` stamp on travelling inventory, so a late-map REVENGE or REVIVE gives x1.5 damage (and a huge comeback readout) for minutes on the next map.
2. **Medium:** the meter's per-map reset is keyed on `level.levelnum`, which is 0 for every custom-named map, so `readyAt` and the call flags carry over and the auto-arrival can be delayed by the previous map's length.
3. **Medium (performance):** HoldTiers runs a class-filtered ThinkerIterator over STAT_DEFAULT every 4 tics for the whole fight, a full actor-list walk on Brutal Doom maps.
4. **Medium:** the "Boss life by time" DPS counts splash damage on many monsters with one blow's time, so rockets or a BFG inflate Boss health many times over.
5. **Low-medium:** the Start Fight card's layers or quad stay stuck on the wrist if Bosses is switched off while it shows.
6. **Low:** the Always On card face test and the kiosk rays read raw frame-anchored hand positions without HandSync.

Each fix is local, a few lines. Nothing here needs netplay.
