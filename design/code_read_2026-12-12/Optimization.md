# RSQ Optimization (Gore/) code review

Scope: `Gore/` ships as `RSQ_Optimization.pk3` (`Gore/build.sh`). Code read only.

**What is ours and what is generated (about 70k lines in all):**
- Generated, so skipped except where our glue calls them: `cards.zs` (8.7k), `chunk_cards.zs` (41.8k), `death_cards.zs` (3.4k), `fx_cards.zs` (5.9k), `residue_cards.zs` (1.6k), and `rsmenu.zs` (the shared template). Each of these files has a GENERATED header. `generated/*.txt` holds the generators' review tables, and `tools/` holds the Python generators.
- Hand-written, about 8k lines, all reviewed: `manager.zs`, `rounds.zs`, `fx.zs`, `fx_decor.zs`, `fx_exact.zs`, `emit.zs`, `chunks.zs`, `deaths.zs`, `residue.zs`, `actors.zs`, and the runtime halves of `data.zs` and `residue_data.zs`.
- I spot-checked the generator's choices against `generated/fx_cards_summary.txt` and `fx_takeover_table.txt`. Anything that damages, gives items, runs ACS, is SOLID or SHOOTABLE, or is a model stays Brutal Doom's own. I found nothing gameplay-relevant being culled. Only children that are purely for show get culled by sight.
- I ruled out these brief patterns. (1) The maptime stamps live in a per-level `EventHandler` or Thinker, not a StaticEventHandler, so they don't carry across maps. (3) Rounds and emitters tick themselves. (4) No large-radius iterators run every tic; RdBlocked's BlockThingsIterator covers only one tic of flight.

---

## 1. Converted monster hitscans are re-fired with LAF_ABSPOSITION, so ShieldSaw's hitscan guard and Melee's fist swat test the wrong ray and miss them (HIGH)

`Gore/zscript/rsqgo/rounds.zs:165`
```
target.LineAttack(hsAngle, hsDist, hsPitch, hsDmg, hsType, hsPuff, (hsFlags & ~LAF_OVERRIDEZ) | LAF_ABSPOSITION, null,
    hsFrom.z, hsFrom.x, hsFrom.y);
```
The README and the comment at `rounds.zs:35` both promise that "the shield and the fists see an ordinary hitscan". They don't. When the round arrives, the refire's WorldHitscanPreFired event carries LAF_ABSPOSITION. With that flag, AttackZ, AttackOffsetForward and AttackOffsetSide are absolute map coordinates. The weapon sets already read them that way: `weaponsets/*/zscript/rsq/playerrounds.zs:246` uses `at = (e.AttackOffsetForward, e.AttackOffsetSide, e.AttackZ)`. The consumers below ignore the flag:
- `ShieldSaw/zscript/ssq/state.zs:1232-1233`
  `double mz = ((e.AttackLineFlags & LAF_OVERRIDEZ) ? 0.0 : (shooter.height * 0.5 - shooter.Floorclip + 8.0)) + e.AttackZ;`
  `Vector3 A = shooter.pos + (0, 0, mz);`
- `Melee/zscript/rsqml/gloves.zs:1009-1010`: the same formula.

Both build the muzzle as the shooter's *current* position plus its eye height **plus the absolute z**. On a floor at z=0, the ray sits about 36 units above the real shot. On a floor at z=512, it sits more than 512 units too high. Also, any distance the shooter has walked since firing moves the ray sideways.

**What the player sees:** a vanilla-variant zombieman fires at you while you hold the ShieldSaw plate up (or swat with a fist). The round flies at you and reaches your box, and the refire goes off. ShieldSaw's `StopsHitscan` tests a ray that never crosses the plate, so the bullet hits you through the shield. The swat and the Hadouken never trigger. This happens on every monster hitscan while "Hitscans Become Rounds" is On, which is the default.

**Fix (pick one):**
- In each consumer, honour the flag: `if (e.AttackLineFlags & LAF_ABSPOSITION) A = (e.AttackOffsetForward, e.AttackOffsetSide, e.AttackZ);`. That is two places: ShieldSaw `state.zs:1232` and Melee `gloves.zs:1009`.
- Or, in Gore, refire without ABSPOSITION when the shooter hasn't moved. Use the original `hsZ / hsFwd / hsSide / hsFlags`, which the round already stores.

---

## 2. A round is not +MISSILE, so RSQ Monsters' tier shot rules skip it and land on Brutal Doom's bullet at the hand-back instead (MEDIUM)

`Gore/zscript/rsqgo/rounds.zs:60-77` (Default: no `+MISSILE`) and `rounds.zs:132` (`Actor.Spawn(bd, pos, NO_REPLACE)` at the hand-back).

`Monsters/zscript/monsters/RS_BDTier.zs:1091-1101` applies `Shot()` only to `a.bMISSILE` things. Anything else that isn't a monster goes to `Carry()`, which tints it as a "piece". The tier rules run at `RS_BDTier.zs:1150-1170`:
```
else if (t == 3) { mk.kind = 3; m.vel *= 1.2; }          // Blue: +20% speed
else if (t == 4) { ... Twin(m, ±6, 'None'); }           // Purple: twin 6 degrees off
else if (t == 8) Twin(m, 4, 'rs_bdtier_blue');           // FireBlu
```
Because of this:
- **Blue-tier monsters' bullets fly at Brutal Doom's base speed for most of their flight.** They get +20% only for the last 448 units, after the hand-back.
- **Purple and FireBlu twins are born at the hand-back point**, 448 units from you or at a far wall, not at the muzzle. Cyan and Gray translations only show up close.
- `Carry()` tints the round as if it were a body piece. When the round is destroyed, `WorldThingDestroyed` (`RS_BDTier.zs:1080`) pushes a "removed body" record. Gibs spawned within 64 units in the next 3 tics can then pick up the shooter's colour.

Third-party mods that rotate every monster missile on spawn are also affected: `RS_TravelBeam.zs:251` names Universal Entropy. They now jitter the bullet 448 units from you instead of at the muzzle.

**Scenario:** fight a Blue chaingunner across a big room. Its bullets are slower and easier to dodge than with Monster Rounds Off.

**Fix:**
- Have BDTier treat `RSQGO_Round` (looked up by name) as a shot.
- `HandBack` must copy the `RS_BDShotMark` item and the Translation to BD's bullet, so `Shot()` returns early on it (it already checks `FindInventory("RS_BDShotMark")`).
- BDTier's `Twin()` must spawn the round's `bd` class, not `m.GetClass()`. A spawned `RSQGO_Round` with no `rdPending` becomes a hitscan round with `hsDist` 0 and vanishes.
- Simpler alternative: leave a bullet as BD's own (RdTake returns 2) when its shooter carries an active `RS_BDKit` whose tier edits shots.

---

## 3. "Gore Takeover: Off" silently turns off every other optimization (MEDIUM, a performance trap)

- `Gore/zscript/rsqgo/manager.zs:184`: `if (!e.Replacee || !IsOn() || !Ready()) return;` This is the only path for RSQ FX (impacts, decorations, fire and smoke) and for Monster Rounds.
- `Gore/zscript/rsqgo/rounds.zs:402`: `if (!t || t.player || !IsOn()) return false;` (Hitscans Become Rounds).

The menu (`MENUDEF.txt:30-52`) and the README present Bullet Impacts, Decorations, Fire And Smoke, Monster Rounds and Hitscans Become Rounds as independent rows, each still showing On. The Gore Takeover tooltip says only "Off is Brutal Doom's own gore".

**Scenario:** a player who prefers BD's own gore turns Gore Takeover Off. They lose the bullet-impact, decoration and monster-bullet savings too, which the README measures at 7.7 ms down to 1.9 ms for a minigun stream alone. The rows still read On, so they can't tell. "Hitscans Become Rounds: On" also stops doing anything.

**Fix:** gate only the gore tables (phase 1 to 4 lookups) on `rsqgo_on`. Let `RdTake`, `FxAllows` and `WorldHitscanPreFired` depend on their own switches; they already have them. Or grey out the rows / say so in the tooltip.

---

## 4. SweepParked walks every parked actor every tic on any map with a stopped or perpetual mover (LOW-MEDIUM, performance)

`Gore/zscript/rsqgo/manager.zs:39-48`
```
let mi = ThinkerIterator.Create('SectorEffect', Thinker.STAT_SECTOREFFECT);
bool movers = mi.Next() != null;
if (!movers && !moversWere) return;
...
let it = ThinkerIterator.Create('Actor', STAT_PARKED_ACTOR);
while (a = Actor(it.Next())) a.ClearInterpolation();
```
"Any SectorEffect exists" is not the same as "something is moving". A perpetual lift (`Plat_PerpetualRaise`), or a lift or crusher stopped in stasis, stays a SectorEffect thinker for the whole map. On such maps the sweep runs every tic over everything in statnum 26: up to 512 floor spots, 128 ceiling spots, 160 meat, 160 casings, 512 bullet marks and the probes. That is about 1,500 VM calls a tic, for the few pieces that actually stand on the mover. This is cheap on PC but measurable on Quest's interpreter, and it is spent every tic for the whole level.

**Fix:** sweep only actors that need it. Either:
- record each mover's sector (`SectorEffect.GetSector()`) and only clear parked actors in those sectors' thing lists, when that sector's floor or ceiling height changed since the last tic; or
- skip actors without `bMoveWithSector` / `bNoGravity`, which is the only case the comment describes.

---

## 5. A round sees only the projectile-cross lines that had a special when the level loaded (LOW)

`Gore/zscript/rsqgo/rounds.zs:375-383`: `RdBuildCross` runs once per level (`rdCrossBuilt`). It never sees a line that gets a special later through ACS `SetLineSpecial` or `SetLineActivation`.

**Scenario:** a map script arms a projectile-cross line partway through the level. A monster bullet flying as a round crosses it without triggering it. BD's own bullet would have triggered it. This is rare, because projectile-cross lines are rare.

**Fix:** handing back early is always safe, so also hand back when the flight crosses any line whose `activation` has `SPAC_PCross` or `SPAC_AnyCross`, checked live. Or rebuild the list every 35 tics.

---

## Checked and fine (not findings)
- **Decoration culling** (`fx_decor.zs`) culls only children that are purely for show, and only when their spawner is a listed decoration (`FxFromDecor`). The same class spawned in a fight is never culled. Decorations themselves, items, solid or shootable things and lights stay BD's.
- **Chunks** (`chunks.zs`): parked limbs still take damage. They un-park on `DamageMobj` and `Grind`, and lifts still carry them. The ring's counters stay balanced through `OnDestroy`.
- **Monster Rounds:**
  - Rounds hand back on walls, the sky, portals, any SOLID or SHOOTABLE box, and 448 units from any player. SlowMo slowing hands everything back.
  - The Speed fix in BeginPlay is right for P_SpawnMissile.
  - Hitscan conversion skips players, melee, damage 0, NOINTERACT and absolute-position attacks. That means the weapon sets' own player rounds and ShieldSaw's ricochet are never converted.
- **Death recipes and residue:** the playsim queue is saved per level. Screen blood is given at the drop's point, not at the console player's position.

## Summary
RSQ Optimization's hand-written runtime is about 8k of the roughly 70k lines; the rest is generated cards and tools. It is careful about what it takes over: nothing that damages, gives items, runs scripts or blocks is culled, and decoration culling only skips purely visual children nobody could see. The real problems are at the edges where Monster Rounds meets the other mods.
- **Most serious:** converted monster hitscans are re-fired with LAF_ABSPOSITION. ShieldSaw's hitscan guard and Melee's fist swat read that event as a relative offset, so they test a ray that is off by the absolute z (and by however far the shooter has walked). Shield blocks and swats of these bullets fail, by default.
- Rounds are not +MISSILE, so RSQ Monsters' tier shot rules (Blue speed, Purple and FireBlu twins, tints) apply only at the hand-back, 448 units out.
- The Gore Takeover switch quietly disables every other optimization, while their rows still show On.
- On maps with any permanent lift or crusher, the parked-actor interpolation sweep walks about 1,500 actors every tic.
- The projectile-cross line list is built once per level, so lines armed later by a script are missed.
