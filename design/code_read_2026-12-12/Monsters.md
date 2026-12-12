# RSQ Monsters: code review

Scope: `Monsters/zscript/monsters/` (about 94.6k lines). I only read the code. Nothing was run or edited.

## What I treated as vendored or generated (not reviewed line by line)
- **Colourful Hell 1.04 port (converted DECORATE):** `zombieman/ shotgunner/ chaingunner/ imp/ demon/ spectre/ cacodemon/ lostsoul/ painelemental/ hellknight/ baron/ revenant/ fatso/ spider/ archvile/ cyberdemon/ mastermind/`, both `RS_<Family>.zs` and `RS_<Family>FX.zs` (about 75k lines). Every class cites its CH line. I grepped them for iterators, per-tic `A_RadiusGive` and maptime stamps and found nothing per-tic or long-lived that our glue causes. `RS_Zom.TierIcon` / `RS_Zom.CV` (our glue) is cheap and cached.
- **Colourful Hell Plus R3.0.1 port:** `plus/*.zs`, made by `tools/plus_ex/` and then edited by hand. I glanced at `RS_PlusEX.zs` (Icon, timer) and found nothing.
- **Generated:** `RS_BDTierData.zs` (gen_zs.py), `rsqmn_lookup.zs`, `rsqmn_cvkeep.zs` (templates).
- `tools/` (Python and rig probes): not game code.

## What I reviewed
`RS_BDTier.zs`, `RS_Retier.zs` (the job, swap, handler and FightHold parts), `RS_Roster.zs`, `RS_Carry.zs`, `RS_BDArt.zs`, `RS_ScoreReadout.zs`, `RS_Act.zs`, `chshared/RS_CHShared.zs`, `chshared/RS_TravelBeam.zs`, `chshared/RS_EXAnnounce.zs`, and MAPINFO/CVARINFO.

---

## 1. Yellow-tier burn on the player outlives the map. It burns for as long as the last map ran (HIGH)
`RS_BDTier.zs:502-516`, `631-637`
```
class RS_BDBurn : Inventory
	override void DoEffect()
		if (!o || o.health <= 0 || level.maptime >= endTic) { Destroy(); return; }
		if ((level.maptime % 10) == 0) o.DamageMobj(null, null, 2, 'Fire', DMG_THRUSTLESS);
...
	static void Ignite(Actor v)
		if (b) b.endTic = level.maptime + 70;
```
This is proven pattern (1). `Ignite` runs on the player when a Yellow kit monster hits you (`WorldThingDamaged`, t==7) and when you stand in a flame patch (`RS_BDPatch.Tick`). `RS_BDBurn` is a plain Inventory, not a Powerup, so `G_PlayerFinishLevel` does not strip it and it travels with the player.

**Scenario:** a Yellow imp sets you alight in the last 2 s before you press the exit after a 15-minute map (endTic about 31,570). On the next map `level.maptime` starts at 0, so `maptime >= endTic` stays false for about 15 minutes. You take 2 fire damage every 10 tics (about 7 HP/s) and the orange particles never stop, so you die on the new map unless you keep picking up health.

**Fix:** keep a countdown instead of a stamp (`int left;` set to 70 in Ignite, `if (--left <= 0) Destroy();`). Or, as a guard, `if (endTic - level.maptime > 70) Destroy();`. (`RS_BDShield` uses the same stamp but only ever sits on monsters, so it is safe.)

## 2. World Tier changes hitch: `RS_Retier.JobFor` walks every actor, twice per monster (MEDIUM-HIGH, performance)
`RS_Retier.zs:932-940`
```
static RS_RetierJob JobFor(Actor mo)
	ThinkerIterator it = ThinkerIterator.Create("RS_RetierJob", Thinker.STAT_DEFAULT);
	while (j = RS_RetierJob(it.Next())) if (j.mo == mo) return j;
```
`STAT_DEFAULT` is the list every Actor lives in. `RS_RetierJob` never changes its statnum, so this filter walks every actor on the map: monsters, corpses, Brutal Doom gore, pickups.

Callers:
- `RS_BDTierHandler.WorldTick` (`RS_BDTier.zs:1321`) calls it for every kit monster, then `RequestKit` (`RS_Retier.zs:996`) calls it again.
- The ColorfulHell follow (`RS_BDTier.zs:1344`) goes through `Request`, which calls it twice (`:954`, `:971`).
- RSQ Score's `"tier.next"` calls it on every kill (`RS_ScoreReadout.zs:74`, Score `rows_roster.zs:299`).

**Scenario:** you win or lose an RSQ Miniboss fight, so the World Tier moves by one. On a BD map with 300 monsters and about 5,000 actors, that is about 300 × 2 × 5,000 = 3M VM iterations in one tic, plus about 2 `RS_FightHold.Bound` string-to-class lookups per monster. It shows as a visible freeze at exactly the moment the game rewards the player, and the same happens when the Monster Tier slider moves.

**Fix:** give jobs their own list (`ChangeStatNum(Thinker.STAT_USER + n)` in a job constructor/PostBeginPlay, and iterate that statnum here and in `RS_RetierHandler.WorldLoaded:1402`). Or keep the job pointer on the monster (a field on `RS_BDKit` / `RS_CHRung`) and clear it in `OnDestroy`. Also pass the job you already found from WorldTick into `RequestKit` instead of looking it up again.

## 3. Brown tier heals stack, and every Brown pulses on the same tic (MEDIUM, gameplay and performance)
`RS_BDTier.zs:313-314`, `390-416`
```
else if (t == 6) { if ((age % 105) == 0) SupportPulse(); }
...
let it = BlockThingsIterator.Create(o, 512);
...
	m.health = min(full, m.health + max(1, full / 20));
```
The README describes this as one Brown monster's aura. But at Monster Tier Brown, every kit monster is Brown. A monster with N kit allies within 512 units gets N × 5% of its full health every 3 s, and each pulse also hands out a half-damage shield, so shields are nearly always up. On top of that, kits are given in `WorldThingSpawned`, so every map-placed monster starts with the same `age` and all pulses fire on the same tic: hundreds of 512-radius `BlockThingsIterator` scans every 105 tics (pattern 4, as a spike every 3 s).

**Scenario:** at Brown you chip a Baron inside a pack of 12 imps. Every 3 s it gets 55% of its health back and a shield, so it looks unkillable without burst damage, and the frame hitches every 3 s.

**Fix:**
- Let each target take at most one heal per 105 tics. Stamp a tic on the target, for example a field on its kit or an `RS_BDShield`-like token, and skip it if it was healed recently.
- Start `age` at `random(0, 104)` when the kit is given (`RS_BDTier.zs:1129ff`). This spreads Brown's pulses, Cyan's `%20` hops and the `%35` gem checks across tics.

## 4. `RS_BDPatch.Put` walks every thinker on every Green impact (LOW-MEDIUM, performance)
`RS_BDTier.zs:557`
```
ThinkerIterator it = ThinkerIterator.Create("RS_BDPatch");
```
No statnum is given, so this walks all thinker lists. It runs for every Green kit missile that lands (`RS_BDShotMark.DoEffect`) and every Green hit (`WorldThingDamaged`, at most once a second per monster). Yellow uses it too (kind 7).

**Scenario:** at Green or Yellow tier, a room of imps and mancubi firing means dozens of full-level walks a second on BD maps with thousands of actors. That is steady frame-time load during fights.

**Fix:** keep the live patches in an `Array<RS_BDPatch>` on `RS_BDTierHandler` (push in Put, remove on Destroy). Or move patches to their own statnum and iterate only that.

## 5. A swapped ColorfulHell body loses its spawn point, so Nightmare respawns go to the map origin (LOW)
`RS_Retier.zs:1105-1124`
```
Actor a = Actor.Spawn(nc, mo.pos, NO_REPLACE);
...
a.special = mo.special; a.args[0] = ...; if (mo.tid != 0) a.ChangeTid(mo.tid);
```
TID, special and args are copied (pattern 6 is handled). `SpawnPoint`, `SpawnAngle` and `SpawnFlags` are not. A body made by `Actor.Spawn` has `SpawnPoint` (0,0,0), and the engine's Nightmare / `-respawn` path respawns a monster at its `SpawnPoint`.

**Scenario:** ColorfulHell set on Nightmare. Every monster that changed tier (any World Tier follow, any Miniboss retier) comes back at (0,0) when it respawns: inside some random room, or nowhere. Medium confidence on the engine behaviour.

**Fix:** `a.SpawnPoint = mo.SpawnPoint; a.SpawnAngle = mo.SpawnAngle; a.SpawnFlags = mo.SpawnFlags;` next to the args copy.

## 6. A Black or White kit Boss in an RSQ Miniboss fight calls in unbound copies of itself (LOW, low confidence)
`RS_BDTier.zs:339-344`, `451-472`
```
if (Boss() && !helper)
	if (!call50 && o.health * 2 <= full) { call50 = true; CallHelp(); }
```
Every other tier path asks `RS_FightHold.Bound` first. `CallHelp` does not. With Boss From set to the map's own monsters, a Big Boss can pass Red through its act-ups or EX steps. When it does, it spawns two full copies of its class (for example two more Cyberdemons) at the World Tier. RSQ Miniboss does not know about them: they are not thralls, not held, and not part of the fight's end. I could not confirm in Miniboss that a kit Boss actually reaches Black, so treat this as a likely edge case.

**Fix:** `if (Boss() && !helper && !RS_FightHold.Bound(o))`.

---

## Checked and found OK
- **Pattern 1, everything else:** the Monsters handlers are all level `EventHandler`s, and no StaticEventHandler stores maptime. Kits, `nextBlink` and `RS_BDShield` live on monsters, which never travel. `RS_BDIceSlow`, `RS_WVileEXSpeedNerf` and the CH slowdowns are Powerups, which are stripped at map end.
- **Pattern 6:** `Swap` copies tid, special, args, ambush, friendly, dormancy, master and target. Score census, Champions, LegenDoom and UE are carried by `RS_Carry`.
- **Pattern 5:** the FireBlu death blast (`A_Explode` from the dying monster) and the Void Orb hurt monsters as the README says. The acid, zap and flame patches only touch players.
- **Per-tic kit cost** (`RS_BDKit.DoEffect`): integer tests, a cached Pain state, cvars through CvKeep. `RS_BDArt.Tick` skips work when the frame, colour and rotation bucket are unchanged.
- **`RS_TravelBeam`:** the sweep, damage and puff handling match P_RailAttack. The particle density equals the engine rail's.
- **`RS_Roster.CheckReplacement`:** caches per family. Its calls into `RS_Retier.WorldTier()` and `FamilyOfAny`/`TierOfAny` are cached per handler.
- **Minor, not listed as a finding:** `RS_BDTierHandler` gon/died arrays are only pruned inside `NearestBody`. With Tiers off they grow by one entry per monster death or removal for the whole map, and are saved with it.

## Summary
I set aside the Colourful Hell / CH Plus ports (the 17 family folders and `plus/`) and the generated files. Of the RSQ glue I reviewed, the tier kit, retier/swap, roster, carry and art driver are mostly solid; the travel beam has no finding. The worst bug is that a Yellow-tier burn on the player is timed by a `level.maptime` stamp in a plain Inventory item that travels between maps. Being set alight just before exiting burns you on the next map for as long as the previous map lasted (high confidence, one-line fix). The main performance problem is `RS_Retier.JobFor`, which walks every actor (STAT_DEFAULT) and is called twice per monster whenever the World Tier moves, for example after every Miniboss win or loss. That is O(monsters × actors) in one tic, and RSQ Score also calls it on every kill. Next come the Brown-tier support pulse, where heals stack across every monster at Brown and all pulses fire on the same tic, and the full-level thinker walk on every Green or Yellow impact. Two low items are a swapped body losing its spawn point (Nightmare respawn at the origin) and `CallHelp` ignoring `RS_FightHold`.
