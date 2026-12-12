# Score/ code-read review

This was a code read only. Most severe first. I checked the brief's proven patterns. Pattern 1 (maptime stamps): the tracker's `NewMap` (tracker.zs:256) and `RS_PhysicalNotes.NewMap` (physical.zs:345) clear every map tic on the token that travels with the player. The static crit handler clears itself in `WorldUnloaded`. The Rig's `rig.drawtic` that Score reads sits on a per-level handler. Patterns 2, 3 and 6 do not apply here: no hand speed, no weapon-tied tickers, no actor respawning. The only playsim hand read is the wrist, finding 4.

---

## 1. Crits can keep any monster stunned without end, bosses included (gameplay)

crit.zs:161-165 (Land), 244-255 (InitStun), 266-286 (DoEffect):

```
bool wasStunned = info && info.isStunned;
if (info && !wasStunned) { toPain = info.InitStun(); ...
...
isStunned = true; stunTime = 50; owner.tics = -1; owner.bNOPAIN = true;
...
if (stunTime) { owner.tics = -1; stunTime--; return; }
if (isStunned) EndStun();
```

- **What goes wrong:** Every player shot rolls the crit chance: 15% at the start, up to 40% with Crit Boost (critboost.zs:50). Each pellet, round and hitscan rolls on its own. Each crit freezes the monster for 50 tics (`tics = -1`). In mk-crits the stun was rare because a crit only fired in a 10-tic attack window. That window was removed ("Random only"), and nothing replaced it: no cooldown after a stun ends and no exception for bosses. The next crit on the tic after `EndStun` starts a new stun.
- **Scenario:** The player holds a BD minigun or chaingun, or fires a shotgun (7 pellets at 15% is about 68% a blast), at a Cyberdemon, Spider Mastermind or RSQ Miniboss boss. It sits in its Pain frame almost the whole fight and never attacks. It also takes x2 from every blow while stunned (`rs_score_crit_factor_r`).
- **Confidence:** high that this happens. Medium that it is unwanted: the README documents the 50-tic stun per crit, but not that it chains.
- **Minimal fix:** In `RS_ScoreCritController`, keep a `stunReadyTic` and set it to `level.maptime + N` (e.g. 105) in `EndStun`. `Land` still applies the damage, FX and sound, but skips `InitStun` while `level.maptime < stunReadyTic`. Optionally skip the stun on `bBoss` monsters, or on monsters at 1000 spawn health or more.

## 2. Hit-box sensor de-duplication walks the whole thinker list for every BD head hitbox spawned (performance)

head.zs:688-695:

```
if (!checked)
{
    checked = true;
    let it = ThinkerIterator.Create("RS_ScoreHeadSensor");
    RS_ScoreHeadSensor o;
    while (o = RS_ScoreHeadSensor(it.Next())) if (o != self && o.master == m && o.checked) { Destroy(); return; }
}
```

- **What goes wrong:** A class-filtered `ThinkerIterator` still visits every thinker in every stat list and tests each one's class. Brutal Doom keeps thousands of gore, blood and casing thinkers alive in a fight. The comment says BD spawns the hitbox again whenever the monster re-enters certain states. So each Baron, Hell Knight, Arch-vile, Revenant, Mancubus and Cyberdemon pays for a full walk on its first tic, and again every time BD respawns its hitbox.
- **Scenario:** A slaughter map under BD, with dozens of Barons and Knights going in and out of pain/see. There are repeated full-list walks while the most gore is alive: a hitch at map start (every sensor's first tic is tic 1), then stutter during fights.
- **Confidence:** medium. The walk is certain; how often BD respawns the hitbox was not checked, because BD's source is not in the repo.
- **Minimal fix:** `RS_ScoreHead` already keeps every sensor in `sensors` (head.zs:278). Loop over that instead:

  ```
  let h = RS_ScoreHead.Get();
  if (h) for (int i = 0; i < h.sensors.Size(); i++) { let o = RS_ScoreHeadSensor(h.sensors[i]); if (o && o != self && o.master == m && o.checked) { Destroy(); return; } }
  ```

## 3. Every spawned "monster" gets two crit items, BD's effect helpers included, even with crits off (performance)

crit.zs:421-432:

```
let t = e.Thing;
if (!t || !Active()) return;
if (t.bISMONSTER)
{
    t.GiveInventory("RS_ScoreCritController", 1);
    t.GiveInventory("RS_ScoreCritBrain", 1);
```

- **What goes wrong:** Several actors that Brutal Doom spawns during gore and deaths carry ISMONSTER. handler.zs:87-99 names them: BootSmearerRed, Dying_Headshot, DyingSergeant, PoorPinkyLostHisArm. Each one gets two inventory actors. Each give is a spawn that runs `WorldThingSpawned` in every loaded mod's handlers, and each item is a thinker for the rest of its owner's life. `rs_score_crit_enabled` is not checked here, so all of this happens with crits turned off too.
- **Scenario:** A big BD fight with crits off. Every death still costs two extra spawns per ISMONSTER helper, plus the event fan-out across the whole series.
- **Confidence:** medium. The cost is real; how big it is depends on how many helpers BD spawns.
- **Minimal fix:** Add `rs_score_crit_enabled` to the guard. Give the items only to real targets: `t.bShootable && (t.bCountKill || RS_ScoreHandler.IsScorable(t))`. Or give them lazily on the first player blow, in Brain's place, from `WorldThingDamaged`.

## 4. The wrist score reads the raw OffhandPos in the playsim, so it lags behind the hand (VR)

wrist.zs:83-84 (inside `WorldTick` -> `Show`):

```
if (!pmo.OverrideAttackPosDir || !players[pn].PlayInVR || pmo.AttackPos == pmo.OffhandPos) { Hide(pn); return; }
hand = pmo.OffhandPos;
```

- **What goes wrong:** The engine writes `OffhandPos` only when a frame renders, anchored to that frame's interpolated eye. The series' HandSync template corrects for this, and DistanceGrab, ShieldSaw, Melee, GunCards and Grapple include it. Score places the digits from the stale, eye-relative value every tic.
- **Scenario:** With "Score on the wrist" on, the player smooth-turns, walks, rides a lift or goes down stairs. The digits trail or jump off the watch wrist by the body's movement per tic, then snap back when he stops.
- **Confidence:** high (the brief's engine fact). The option is off by default.
- **Minimal fix:** Generate a `RSSC_HandSync` from tools/handsync and take the off-hand position from it instead of `pmo.OffhandPos`.

## 5. Air pays while standing on another actor (gameplay, minor)

tracker.zs:354:

```
bool grounded = (mo.pos.z <= mo.floorz) || mo.waterlevel > 0;
```

- **What goes wrong:** A player standing on a solid actor has `pos.z > floorz`, so he is never "grounded". `airFloorZ` stays at the sector floor below, and `airHeight` becomes the height of what he is standing on.
- **Scenario:** The player stands on a map's bridge thing, a tall solid decoration, or a big monster's head (a Cyberdemon's top is 110). Every kill from there pays "Air" (0.005 per unit over 64). One placed high enough also counts as a big moment (Air 0.5 or more: a slow-motion pulse on every kill).
- **Confidence:** medium.
- **Minimal fix:** `bool grounded = mo.pos.z <= mo.floorz || mo.bOnMobj || mo.waterlevel > 0;`

## 6. XMVE hit sensors are kept for every corpse, and each declaration searches all of them (performance, minor)

hitsensor.zs:94-99, 126-133, 275:

```
else for (int i = mons.Size() - 1; i >= 0; i--) if (mons[i] == m) { idx = i; break; }
...
if (mons[i] && (heads[i] || legs[i])) continue;
...
if (!mon && !inPain) { Destroy(); return; }
```

- **What goes wrong:** A sensor destroys itself only when its monster's pointer is gone, and a corpse keeps the pointer alive. So every monster that ever declared keeps two sensor actors (thinkers) and its `mons` entry for the rest of the map. `SensorOf` searches the whole list on every declaration, at about 20 a second in a fight.
- **Scenario:** XMVE on a slaughter map. The cost grows with the corpse count, not the live monster count.
- **Confidence:** medium.
- **Minimal fix:** In the sensor's `Tick`: `if ((!mon || mon.health <= 0) && !inPain) { Destroy(); return; }`. Then the 35-tic sweep drops the entry. If a monster is raised, `SensorOf` simply makes new sensors.

---

## Summary

Score's map-tic bookkeeping is solid. The tracker and physical notes clear every map tic in `NewMap`, the static crit handler clears itself on unload, and gold-keep, lives and buddha survive map changes and loads as intended. Pattern 1 did not show up anywhere in this mod. The biggest gameplay problem is the ported crit stun (finding 1). Since the attack-window trigger was removed, any automatic weapon or shotgun can keep a boss or Cyberdemon stunned almost all the time, and there is no cooldown after a stun or exception for bosses. On performance, the lag most likely comes from the BD head-hitbox de-duplication, which walks the whole thinker list (finding 2), and from crit items being given to every ISMONSTER spawn, BD's gore helpers included, even with crits off (finding 3). Each has a small, local fix. Lesser items: the wrist digits read the raw renderer-written `OffhandPos` without HandSync (finding 4), Air pays while standing on an actor (finding 5), and XMVE sensors are kept for corpses (finding 6).
