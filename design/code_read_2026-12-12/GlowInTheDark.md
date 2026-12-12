# GlowInTheDark: code-read review

Scope: `GlowInTheDark/zscript/rsqgd/` (handler, react, things, service, liquid, profiles, menu) and our glue in
`ddz.zs`. Skipped: `rsmenu.zs` and `lookup.zs` (template copies), the generated `liquids.zs`, `DarkDoomZ/` and
`original/`. Code reading only; nothing was run.

---

## 1. Switches that open a door somewhere else are painted as doors, not lit amber (medium, visible)

`zscript/rsqgd/things.zs:99-100` (ScanThings)
```
else if (sp == 10 || sp == 11 || sp == 12 || sp == 14 || sp == 105 || sp == 106 || sp == 202 || sp == 249) kind = doors ? TH_DOOR : 0;
else if (ln.activation & (SPAC_Use | SPAC_UseThrough | SPAC_Impact | SPAC_Push)) kind = TH_SWITCH;
```
Doom's own remote-door switches translate to these door specials with a tag. For example, S1/SR "door open/raise"
(103, 63, 61 ...) become `Door_Open(tag, ...)` / `Door_Raise(tag, ...)`. The door test comes first, so such a switch
gets `TH_DOOR`. `PaintLine` then gives it the faint cool door edge (0x182638) on the mid tier, because a switch wall is
one-sided (line 69). It does not get the amber switch colour. With "Ordinary Doors Too" off it gets nothing at all.
Scenario: the player looks for the switch that opens a door in a dark room (the README promises "any wall you use or
shoot that does something ... lit amber"). The most common Doom switch, the one that opens a door elsewhere, is barely
visible. The door it opens is not lit either, because the door sector's own lines carry no special. The same test also
paints walk-over door triggers (W1 Door_Open with a tag, SPAC_Cross) as "doors" in the middle of rooms.

Fix: treat a door special as the door's face only when it acts on its own sector, that is `ln.args[0] == 0` (the
manual DR/D1 door). With a tag, fall through to the activation test, so a used or shot one becomes `TH_SWITCH` and a
walk-over one gets nothing. Locked (13 / 202 with a lock / 83 / 85) can stay as it is, since a locked switch lit in its
key's colour is useful.

## 2. Living Liquids rewrite every liquid sector on the map every 3 tics, outside the per-tic budget (medium, perf)

`zscript/rsqgd/handler.zs:636`
```
if (cOn && cLiquids && cLiving && now % 3 == 0) for (int k = 0; k < liquids.Size(); k++) WriteSector(liquids[k]);
```
Living Liquids is on by default. Every liquid sector in the map is computed (two `ComputePlane` calls, each with a sin
and colour maths) and written every third tic, wherever the player is. Breathing changes colour and height every time,
so `SetGlowColor` and `SetGlowHeight` run every time too. A nukage or lava-heavy megawad map has hundreds to over a
thousand liquid sectors, and with Guess Liquids by Name or TERRAIN more planes count. That is a spike of several hundred
sector writes on one tic out of every three, and `cBudget` ("Rooms per Tic") does not cap it. The rest of the handler
is careful to use `nearSet` and a budget. This path skips both, and it is the one that runs constantly with the default
settings.

Fix: write the near liquids (`liquids` ∩ `nearSet`, or a per-liquid distance check against `NEAR_R`) every 3 tics, and
the far ones on a rolling cursor of a few per tic. Or spread the list over the 3 tics (`k % 3 == now % 3`) so the
work is level and not bursty.

## 3. One flickering sector among the 16 sampled sets the map dirty every second, so the whole map is swept again and again (low-medium, perf)

`zscript/rsqgd/handler.zs:700-701` (Second), with `583-588` (LightSample) and `645-655` (the dirty sweep)
```
int ls = LightSample();
if (ls != lightSig) { lightSig = ls; if (B("rsqgd_darkboost", true)) dirty = true; }
```
LightSample hashes the light level of 16 fixed sectors. Sector Light Effects defaults to Keep, so Doom's
flicker/strobe/glow thinkers keep running. If any of the 16 sampled sectors blinks (likely on many maps), the sample
changes almost every second. `dirty` is then set, and `WorldTick` sweeps the whole map at `cBudget` (128) sectors a tic
until the cursor wraps. That is one full-map `ComputePlane` pass every second, for good, meant only for "the map's
lighting changed (boss darkness, a light switch)". It is cheap per sector, but it is constant work on large maps, and
it has the same root cause as finding 2 (work proportional to the whole map).

Fix: build the sample from sectors with no light thinker (skip those with a `Lighting` thinker at map start). Or
compare against DarkDoomZ's own change count: set a flag in `RSQGD_DDZ_Handler.ChangeLighting` when `changed`, and
mark dirty only on that.

## 4. On a hub map you come back to, the map's "original" glow is read back from what this mod last wrote (low)

`zscript/rsqgd/handler.zs:205-207, 226-229`
```
override void WorldLoaded(WorldEvent e)
{
	if (e.IsSaveGame) return;
	...
	origCol0.Push(int(s.GetGlowColor(Sector.floor)));
```
`ddz.zs:32` guards `e.IsReopen` for exactly this case: a revisited hub map's sectors still hold this mod's changes.
The glow handler does not. On a reopen it reads the plane glow it wrote last visit (the profile colour, possibly
mid-tint or mid-flare) as the map's own. Wherever `ComputePlane` falls back to `orig` (GITD switched off, Floors and
Ceilings off, a plane with no look colour), the old visit's colour stays on the walls and switching the mod off no
longer brings the map's own glow back. Only hub episodes (Hexen-style mapsets) are affected.

Fix: on `e.IsReopen` with `origCol0.Size() == Level.Sectors.Size()`, keep the stored `origCol*/origH*`. Reset only the
`last*` tables, re-roll the seed as ChooseSeed says, and set `dirty`.

---

Checked and fine:
- The `level.maptime` stamps (`tintUntil`, `lfEnd`, `darkUntil`, `flareUntil`, `randomizeAt`, `shuffleAt`) all sit in
  the per-level handler. `RSQGD_Session` (static) holds no tic stamps.
- The darkness hand-back: `Darken` / `RestoreDarkDoomZ` / `DropDark` / `LoadSquareDropDark`, including a quit or a
  load mid-fight.
- The item list: given items are dropped the next second; `ItemKindOf` is cached per class.
- The wave buckets.
- The service's event entry points: they check `ready`.
- The DarkDoomZ UiTick, now event-on-change plus once a second.

Patterns (2), (3), (5) and (6) do not apply. Pattern (4): no per-tic iterators. `BuildNear` walks every sector once a
second while animating, and `Array.Find` is native, so it is acceptable.
