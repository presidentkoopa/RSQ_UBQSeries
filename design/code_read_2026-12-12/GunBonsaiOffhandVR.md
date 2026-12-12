# GunBonsaiOffhandVR review (code read only)

Scope: our files only. That means rsq/zscript/core.zs, service.zs and hudservice.zs, rsq/ui/*, and the ten shadowed ca.ancilla.bonsai/* files that carry the VR patch. Skipped: rsq/zscript/rsmenu.zs (generated) and upstream Gun Bonsai.
Pattern 1 (maptime stamps) does not appear here. The stats object stamps with `gametic`, which keeps counting up across map changes. RSQ_Dazed's `level.maptime` stamps are on monsters, which never leave their map. No per-tic Block/ThinkerIterator. The only area damage (RSQ_Dazed burn) is dead code: nothing calls `Ignite`.

---

## 1. A monster killed while frozen stays standing and solid, and its corpse keeps the ice colour for good (medium)

`rsq/zscript/core.zs:513-519`, `:610-617`
```
frozenUntil = max(frozenUntil, level.maptime + tics);
owner.freezetics = max(owner.freezetics, tics);
if (!tinted) { oldTranslation = owner.Translation; owner.A_SetTranslation('Ice'); tinted = true; }
...
override void DoEffect()
{
    Super.DoEffect();
    let mo = owner;
    if (!mo || mo.health <= 0) return;          // <- before the thaw
    int now = level.maptime;
    if (tinted && now >= frozenUntil) Thaw();
```
Scenario: RSQ Grenade's Freeze grenade asks `"freeze"` for 105-175 tics (Grenade kinds.zs:220). The player then kills a frozen imp with a hit under SHATTER_HIT (20), such as a pistol or chaingun bullet. The shatter branch does not run, so nothing calls `Thaw()`. `freezetics` is still set, so the death frames do not advance until it runs out. The body stands in its pain pose and stays solid until A_NoBlocking finally runs, which can be up to 5 s. With the "freeze" cap the hold can be up to 20 s. Once it thaws, `DoEffect` returns on `health <= 0` before the `Thaw()` line, so the corpse keeps the Ice translation for the rest of the map. Grenade's own fallback (RSQGN_Daze.DoEffect, kinds.zs:297-298) clears both on death. This copy does not.
Minimal fix: add `override void OwnerDied() { Thaw(); staggerUntil = downUntil = 0; }` to RSQ_Dazed. The engine calls OwnerDied from Die(), even while the monster is frozen. Optionally also call `if (tinted) Thaw();` before the `health <= 0` return.

## 2. A gun's damage upgrades still boost Distance Grab throws (ModifyDamage skips the throw rule) (medium)

`ca.ancilla.bonsai/PerPlayerStats.zsc:1517-1526`
```
double tmpdamage = upgrades.ModifyDamageDealt(owner, inflictor, source, damage, damageType);
...
let prov = IsSuiteHook() ? null : ResolveCredit(inflictor);
let info = prov ? prov.Dominant() : null;
if (info)
  tmpdamage = info.upgrades.ModifyDamageDealt(owner, inflictor, source, tmpdamage, damageType);
```
OnDamageDealt (`:1388`) and OnKill (`:1448`) both send `IsSuiteThrow(shot)` and the record-less loose gun to the pool first. The README says a throw is "no gun's", with "no weapon's upgrades" firing on it. ModifyDamage does not check for throws. Scenario: the player throws a barrel with Distance Grab and it hits or blows up among imps. `ResolveCredit(barrel)` finds no record or parent, then guesses with `ScoreHandFor`. Whatever gun is in the guessed hand applies its ModifyDamageDealt upgrades to the throw and to every monster the blast hits. The same throw pays XP to no gun. `ResolveCredit` can also register a provenance record for the barrel as a side effect.
Minimal fix: `let prov = (IsSuiteHook() || IsSuiteThrow(inflictor) || (IsLooseWeapon(inflictor) && !GetInfoFor(Weapon(inflictor)))) ? null : ResolveCredit(inflictor);`

## 3. Damage to a voodoo doll re-initialises the whole stats object on every hit (medium-low)

`ca.ancilla.bonsai/EventHandler.zsc:97-110`, `:326-328`; `PerPlayerStats.zsc:1534-1559`
```
if (stats && stats.proxy && stats.proxy.owner == stats.owner && stats.owner == pawn)
  return stats;
...
InitPlayer(pawn.PlayerNumber());
```
```
if (PlayerPawn(evt.thing)) {
  TFLV_PerPlayerStats.GetStatsFor(PlayerPawn(evt.thing)).OnDamageReceived(...
```
A voodoo doll is a PlayerPawn with the same PlayerNumber, but `stats.owner` is the real pawn, so the check fails. `InitPlayer` then runs `Initialize(proxy)` on every damage event the doll takes. Each run does the following:
- sets `weaponinfo_dirty`. The next tic then scans the whole inventory, and both hands' upgrades are deactivated and reactivated.
- calls the player bag's `OnActivate` again.
- resets `prevScore = -1`, which drops that tic's score XP.
- calls `provenance.Clear()`, which our patch added. Every rocket and grenade in flight loses its record, and its hits are then guessed.

It also runs both hands' `OnDamageReceived` upgrades for damage the player never took. Scenario: a PWAD map with a doll on a damaging floor or crusher (Boom-style scripting). For as long as the doll is being hurt, attribution is wiped over and over and upgrades flap on and off. The base of this is stock Gun Bonsai. The provenance wipe and the two-hand fan-out are ours.
Minimal fix: in `WorldThingDamaged` and in `EventHandler.GetStatsFor`, treat `pawn.player && pawn.player.mo != pawn` as "not this player". Return early, or return `playerstats[n]` without calling InitPlayer.

## 4. The XP gauge text is drawn one glyph at a time, with cvar lookups, every rendered frame (perf, medium-low)

`ca.ancilla.bonsai/HUD.zsc:276-286`, `:363-394`, `:421-422`, `:447-480`
```
for (int ci = 0, pos = 0; ci < n; ci++) {
  int ch; [ch, pos] = text.GetNextCodePoint(pos);
  string one = string.Format("%c", ch);
  uint c = lf.Tint(colour, frac, phase + 55.0 * ci, kick, flare, t, ready, cyc);
  screen.DrawText(thefont, ... one, ...);
  lx += thefont.StringWidth(one);
```
Each gauge's four lines (LV, p-XP, weapon name, LV/XP) come to roughly 45-60 glyphs. With GBOVR Menus and HUD on, each glyph costs one `String.Format` allocation, one `sin()`, one StringWidth and one DrawText. Two gauges make that about 100+ draw calls and string allocations per rendered frame. Each frame also does about 25 `CVar.GetCVar` lookups: `GetShinyColour` reads three cvars, and `CycleOn` and `CycleOr` are called several times per gauge. The LegenDoom row adds, per hand per frame, `RarityOf` (up to 4 `Wads.CheckNumForFullName`), `Loc` and string splits (legendoom.zs:460-468, 165-170). This is the always-on HUD, so the cost lands on every frame of play.
Minimal fix: read the cycle cvars once per DrawHUD into fields. Draw a line in one `DrawText` and keep the per-letter wave only for the short weapon name, or step its colour in 3-4 chunks. Cache `cRar` and the title per power (`have` only changes when a power is picked up).

## 5. Per-spawn and per-monster-hitscan provenance scans (perf, low)

`ca.ancilla.bonsai/EventHandler.zsc:368-369`, `:377`, `:385-392`, `:419-431`
```
let info = CarrierInfo(e.thing);      // every non-player hitscan whose target is a player
...
} else if (PlayerPawn(thing.target) || thing.master || thing.tracer) {
   ... if (!owner && thing.master) owner = PlayerPawn(thing.master.target);
```
Every zombie or chaingunner bullet aimed at the player has `thing.target` = the player. It runs `GetStatsFor` (StaticEventHandler.Find) and a 96-entry `FindProvenance` twice, once at PreFired and once at Fired. Every actor spawned with a master or tracer whose target is the player also pays for a lookup. That includes Brutal Doom's gibs, blood and helpers whose master is a monster hunting the player, and the player's casings and smoke. Each lookup is up to three 96-entry scans, three InfoForOwnedWeapon calls and a class-name compare. None of those actors ever gets a record. In a Brutal Doom firefight that means hundreds of wasted scans per tic.
Minimal fix: in CarrierInfo, return null unless `thing.bMISSILE` or `thing.GetClassName() == 'RSQ_PlayerRound'`, or keep a cheap bool `provenance.Size() > 0`. In WorldThingSpawned, skip `bIsMonster`, `bNOINTERACTION` and `bNOBLOCKMAP` effect actors before the lookups.

## 6. Throwing a gun during an auto-chosen level-up aborts the VM (low)

`ca.ancilla.bonsai/WeaponInfo.zsc:319-333`
```
void FinishLevelUp(TFLV_Upgrade_BaseUpgrade upgrade) {
  XP -= maxXP;
  ++level;
  TFLV_PerPlayerStats.GetStatsFor(wpn.owner).AddPlayerXP(1);
  ...
  wpn.owner.A_Log(...
```
The 12-07 fix guarded Fanfare, StartLevelUp and RejectLevelUp against `!wpn || !wpn.owner`, but missed FinishLevelUp. With Gun Bonsai's "choices per gun level" at 0 or 1, Fanfare gives the giver at once and the giver picks on a later tic. Scenario: the player throws that gun with Tactical Rig (the Weapon loses its owner) between the bar filling and the pick. `GetStatsFor(null)` returns null and `.AddPlayerXP` aborts the game. The one-axe record can do the same thing, because `wpn` is re-pointed at a thrown axe. With a menu choice the game is paused, so that path is much harder to hit.
Minimal fix: use `stats` (the record's own field) for AddPlayerXP and guard the logs with `if (wpn && wpn.owner)`.

## 7. `gametic` stamps saved in the stats object are wrong after loading a save in a new session (low)

`PerPlayerStats.zsc:673`, `:1637`, `:1667`; `Dot.zsc:41`, `:50`
```
if (info.dotCreditTic > 0 && (gametic - info.dotCreditTic) <= DOT_CREDIT_GRACE) return true;
if (gametic - scoreKillTic[i] > 70) { ...delete }
```
These stamps live in the saved stats object, but `gametic` restarts with the program. Load a save made late in a long session into a fresh launch and the differences go negative. Any info stamped by a DoT before the save then counts as "referenced" forever, so PruneStaleInfo never drops it (a leak, and orphan records). Kills queued in the last 2 s before the save never expire and take a share of the next score rise. The effect is small. The ring itself is cleared on load (Initialize), so attribution is not affected.
Minimal fix: use `level.totaltime`, which is saved and keeps counting across maps, or treat a negative difference as expired.

---

Not reported, checked and fine: hand speed (none read); objects ticked only from a weapon function (none); the hitscan and claim brackets are reset every tic; the one-axe activate/deactivate pairing in CreateInfoForHand and RebuildWeaponInfo; `IsSuiteThrow` against Distance Grab's answers (-1 for unknowns, `age >= 0` guard); the status and level-up menus' hand and index plumbing (the game is paused while they are open).

## Summary
GunBonsaiOffhandVR's own attribution layer is careful. There are no maptime-across-maps stamps, no per-tic iterators and no area damage outside the IsFoe rules. Seven findings, most severe first:
1. RSQ_Dazed's freeze (used by RSQ Grenade's Freeze grenade) never thaws a monster that dies frozen from a hit under 20. The corpse stands solid for the rest of the freeze and keeps the ice colour permanently. Fix: thaw in `OwnerDied`.
2. `ModifyDamage` misses the throw/pool rule, so a guessed hand's gun upgrades boost Distance Grab throws and their blasts.
3. Damage to a voodoo doll re-runs `Initialize` on every hit. That wipes provenance and flaps both hands' upgrades.
4. The always-on XP gauge draws its text one glyph at a time, with format allocations and repeated cvar lookups every frame. The LegenDoom row adds per-frame lump lookups. This is the likeliest cause of HUD-side lag.
5. Wasted provenance scans on every monster hitscan aimed at the player and on every spawned gib or effect. Low cost, but it adds up in Brutal Doom.
6. `FinishLevelUp` can still abort the VM when the gun is thrown during an auto-chosen level-up.
7. Saved `gametic` stamps go wrong after loading a save in a new session.
