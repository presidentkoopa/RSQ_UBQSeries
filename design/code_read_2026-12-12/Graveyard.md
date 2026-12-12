# Graveyard: code-read review

Scope: `Graveyard/zscript/` (RSQ Edition changes in m8f's gy_*.zs, and all of `rsqgy/bones.zs`). Skipped: `rsqgy/rsmenu.zs`
(the template copy) and the generated `bones_table.zs` (only its use was checked). Code reading only; nothing was run.

---

## 1. Graves Rise: risers are planned in a ring round each stone with no wall or void check, so undead can spawn outside the map (medium)

`zscript/rsqgy/bones.zs:640-644` (RaiseGraves)
```
double ring = perStone > 1 ? max(40.0, perStone * 48.0 / 6.2832) : 0.0;
double ang = j * 360.0 / perStone + i * 37;
Vector3 at = st[i].pos + (cos(ang) * ring, sin(ang) * ring, 0);
at.z = st[i].pos.z;
Push(null, target, at, ang, k, now + i * 4 + j * GRAVE_STAGGER, true);
```
`bones.zs:253-255` (RiseNear, the first test at that spot)
```
let r = Actor.Spawn(rc, at, ALLOW_REPLACE);
if (!r) return null;
bool ok = r.TestMobjLocation();
```
Scenario: a player dies with his back to a wall, so his stone stands about 16-20 units from it. Miniboss runs Graves Rise
in a "Thralls Per Stone" mode (perStone 2..32, ring 40 to 244 units). A ring point lands behind the wall. RiseNear
tests that point first. P_CheckPosition only checks lines that cross the riser's bounding box. A point 20 or more units
past a one-sided wall touches no line, and the sector the BSP gives it usually has a floor and ceiling that fit. So
`TestMobjLocation()` passes and the undead spawns in the void. It cannot reach the player and hitscan cannot reach it,
so the map's kills cannot reach 100% and the fight's leftovers wait out of reach. The ring retries (lines 256-270) trace
from `at`, the bad point, so they do not check that the spot can be seen from the stone either. The comment says "in
clear sight of the planned spot", but the planned spot itself is never checked against the stone.

Fix: in RaiseGraves, trace from the stone towards `ang` (`st[i].LineTrace(ang, ring + 20, ..., TRF_THRUACTORS)`). If
it hits something, pull `ring` in to the hit distance minus about 24 (or use the stone's own spot). As a backstop,
reject any spot where `!Level.IsPointInLevel(at)` in RiseNear, both before the first test and for each ring spot.

Note: RaiseGraves has no cap (the owner's choice, 11-07). Whole Map with Thralls Per Stone can queue 100 stones x 32 =
3200 risers. Each one spawns an actor and makes up to 24 LineTraces and TestMobjLocation calls, with up to 8 tries. If
lag is reported during Graves Rise, look here first. That mode is not the default.

## 2. Every lit stone re-attaches its dynamic light every tic, and a clustered graveyard is up to 100 (gold: 200) moving lights (medium, perf)

`zscript/gy_Stone.zs:302, 305-314, 317-331` (updateLight)
```
int radius = int(_cfgRadius * (_kind == 2 ? GOLD_RADIUS : 1.0) * _lightFade * flicker() * (1.0 + grow));
Color lc = lightColor();
...
if (_hasLight && radius == _lastRadius && lc == _lastColor) { return; }
...
A_AttachLight('gy_grave_light', ... lc, radius, ...);
if (_kind == 2) A_AttachLight('gy_gold_core', ...);
```
With the defaults (Candle Flicker on and Living Stones on), both values change almost every tic. The flicker moves the
radius by about ±6 units on two sines. The Living colour is `livingRgb()`, `ms * 0.18` degrees, about 6 degrees a tic
(lines 408, 423). So the "skip if nothing moved" test at line 314 almost never skips. Each stone within 640 units of
the player re-attaches its light every tic: a light definition update, and with the radius changing, a relink through
the sectors it touches. Deaths cluster at the hard spots of a map, and the cap is 100 stones a map, so one room can
hold dozens. Each is a dynamic light drawn twice in VR, and a gold stone adds a second light (line 330). On PCVR this
is a likely source of "laggy near the graves".

Fix (any of these):
- Light only the N nearest stones (for example 8). Choose them once a second in one handler pass, not in each stone's
  Tick.
- Step the flicker and living colour: re-attach only every 2-4 tics, or only when the radius moves by 2 or more units
  or a colour channel moves by 8 or more.
- Drop the gold stone's second light and raise the first light's intensity instead.

## 3. The whole store (up to 2000 records) is parsed, trimmed and rewritten at every player death and every Score life spent (low-medium, perf)

`zscript/gy_Storage.zs:26-34` (`of()`: three `Dictionary.FromString` calls on the whole cvars), `162-178`
(`registerDeath`: `getNewIndex()` walks the dictionary, `trimThisMap()` walks all n records with a String.Format and
lookups, then `write()` serialises all three). It is called from `gy_EventHandler.zs:133` (worldThingDied) and `:306`
(`gy_RSQService` "stone.life").

With `gy_total_cap` at 2000 and obituaries of about 120-150 bytes, `gy_obituaries` alone is about 300 KB of JSON. Each
death reads it, builds a dictionary, writes it back and re-archives three large cvars. The player dying matters less.
RSQ Score's "stone.life" is called in the middle of combat, the moment an extra life catches a killing blow, so a
multi-frame hitch then shows as judder in the headset at the worst moment. The map start parses it twice
(`gy_EventHandler.zs:46-47`). The README lists this under Limits, so the behaviour is known, but its cost grows with
the cap the owner set on 12-07.

Fix: keep the parsed store in a StaticEventHandler (one parse a session). Append the new record and write only the
changed cvar strings. Or lower `gy_total_cap` (for example to 500) until that is done.

## 4. Remove Map Gravestones renumbers the remaining stones in hash order, so the caps then drop arbitrary stones, not the oldest (low)

`zscript/gy_Storage.zs:197-207` (clearThisMap, m8f's code kept)
```
let i = DictionaryIterator.Create(_hashes);
while (i.Next())
{
  if (i.Value() != checksum)
  {
    String s = String.Format("%d", index);
```
The RSQ caps (`trimThisMap`, lines 104-111) treat a lower index as older ("indices are given in order and kept in
order"). DictionaryIterator walks the underlying TMap in hash order, not by index. After one Remove Map Gravestones,
every other map's records are renumbered in an arbitrary order. From then on, the per-map cap (100) and the total cap
(2000) remove random stones on every map, not the oldest. A player's oldest graves can outlive his newest, and a fresh
gold stone may be the one cut.

Fix: rebuild by walking `for (i = 0; i < getNewIndex(); i++)` over the string keys "0".."n-1", as `trimThisMap` already
does.

---

Checked and fine: the map-start keep/resend logic (`_isFired` is transient, `_spawnedKeys` is cleared each fire); the
spawn events spread over tics (`sendPending`); `gy_BonesHandler`'s `level.maptime` stamps (a per-level EventHandler, so
nothing carries across a map); the bridge's corpse queue (revive, re-death, hold cap, bridge switched off); LobTick's
re-putting on the wait frame; the Rise Chance migration; the replacer cache (transient; AllActorClasses is walked once
per replacee). Pattern (6): the destroyed corpse is dead, so ThingCount and death specials do not depend on it.
Patterns (2), (3) and (5): nothing applies. Pattern (4): ThinkerIterators run only on events (map start, heartbeat,
Graves Rise, removal), never every tic.
