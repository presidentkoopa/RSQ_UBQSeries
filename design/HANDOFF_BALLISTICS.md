# Ballistics lane: handoff (written 2026-12-19 by the first ballistics lane)

For the next lane working on bullets for presidentkoopa's RSQ UBQSeries ("Doom Arcade VR") on QuestZDoom 17.3.
Read this, then `Ballistics/README.md`, then `WHO_OWNS_WHAT.md` (the new Shots section). The lighting lane's own
handoff to this lane is the file the owner calls `BALLISTICS_LANE_HANDOFF.md`; it is not in the repo. Ask him for it.

## 1. Where things stand

| Thing | State |
|---|---|
| `RSQ_Ballistics.pk3` (folder `Ballistics/`) | Built and pushed 2026-12-19. Rig only. **Not seen in a headset.** |
| (`RSQ_Ballistics_Holes.pk3`) | MERGED into RSQ_Ballistics.pk3, 2026-12-24 (his 15:00). Ballistics loads before the lighting: the last one to load owns the wall (gldefs.cpp ParseMaterial) |
| BD22 VR Reloaded 3.0.6.3 (its own repo) | The fix for wall impacts that never fired with True Bullets on. Pushed. Rig only |
| GNRC Reloaded, WoS Reloaded | Not touched. Their `zscript/rsq/ballistics.zs` is PORTED from BD22 VR by their build (`tools/lib/zs_port.py`): they get the fix at their next rebuild from BD22 VR 3.0.6.3, through their own rig suite |
| The owner's decisions | Home: RSQ Ballistics, in the series. Stand-down: the weapon set gives way when RSQ Ballistics is loaded. PCVR only for now. Monster behavior: he would rather not, but is open to it by tier ("the imp is still an imp"). Dynamic lights: allowed in moderation; embrace the lighting lane |

## 2. What RSQ Ballistics does (all on by default)

1. **Bullet holes that stay**: `marks.zs` keeps each hit as three bytes in the canvas `RSQBLIMP` (256 x 264);
   `shaders/rsqbl/marks.fp` draws pits, metal scars and soot into the surface's own pixels. One mark for each 8-unit
   cube; more hits in a cube grow the hole.
2. **Hanging dust**: `dust.zs`, one textured engine particle a hit, capped (3 a tic, 90 alive, one per 64-unit square
   per 12 tics).
3. **Near misses**: `flight.zs` follows every damaging projectile and tests the line it flew each tic against each
   head. Crack under 26 units, whiz under 64, a tick in both hands (`player.bonuscount`).
4. **Body throw**: `throw.zs`, on the killing blow, along the line from the shooter's pawn.
5. **Ricochets** and 6. **shots through thin cover**: `bounce.zs`, a second weaker shot fired for the player by an
   `RSQBL_Shooter`.
`core.zs` is the one place that knows a shot landed. Read its header first: it says how a hitscan, a True Bullets
round and one of our own second shots each show up in the event, which is where the old bug came from.

### Added 2026-12-19 04:11 (owner: "i authorize all seven of these")

`room.zs`: flashes and sparks (`Flash`, `Sparks`), stray shots on lamps (`LampAt`), gun smoke (`SmokeTick`, `Smoke`),
rubble (`Chips`, the actor `RSQBL_DebrisChunk`, models from the owner's RS_Ballistics repo via `tools/gen_debris.py`), incoming
fire (`Incoming`). `react.zs`: the flinch (`FlinchNote` in WorldThingDamaged, `HitSide` in WorldHitscanFired, applied in
`FlinchTick` at the end of the tic) and the slow motion ask (`KillNote`). All of it hangs off `Struck()` in core.zs.
Rig results and what was not run: Ballistics/README.md "What the rig showed". Test pack: TestRig/ballistics/bltest2.
Open: the flinch's look on Brutal Doom monsters; chunks are not lit by the lighting's torch (asked of that lane);
a `switch` on a material name gave the default for a wall that looks like wood (STARTAN2 is unnamed in SURFACES).

### Squares at a bullet's hit in slow motion (owner, headset, 2026-12-19 05:13): NOT ours, not solved

On the rig, a hitscan at the computer panel while RSQ SlowMo's slow motion runs draws big flat peach squares at the hit
that cool to red. Nine launches: the squares are there with RSQ SlowMo ALONE (no RSQ Ballistics pack loaded), with
`rsqbl_on 0`, and with each of our features off in turn; they are NOT there with RSQ Ballistics alone or with neither.
With `rsqsm_wakes 0` they stay, and the only actor spawned at the hit is the engine's BulletPuff. So it is something RSQ
SlowMo draws at a hit, not its missile trails; which part is not found. Whether these squares are what the owner saw
(his picture shows black specks on a wall) is NOT known. Done on our side anyway: the chunk and the round are named
`RSQBL_DebrisChunk` and `RSQBL_BulletRound` (SlowMo picks a slowed missile's trail by its class name), and the grit
has a sprite (QuestZDoom draws a particle with no texture as a flat square). TestRig: `bt2 13` lists what spawns.

### 2026-12-19 06:50: what RSQ Optimization taught, and what is still unread there

Code read 06:56 (manager.zs, emit.zs, chunks.zs, upkeep.zs, paint.zs, fx.zs, rounds.zs heads and the cosmetic gate).
TAKEN: parking (statnum 26; ALWAYS ClearInterpolation when parking, or the piece twitches forever: the engine never
clears a parked actor's) and a ring with no timer; a chunk's flight worked out from ONE trace instead of engine missile
physics (room.zs Launch / Tick, no Super.Tick); the cosmetic gate (room.zs Seen: nothing within 16 units of this
machine's eye, half past 512, a quarter past 1536); THE TWO TIERS: anything that is an actor is decided from game state
and random[rsqblplay] only, pictures use random[rsqblfx] and may differ per machine, and a picture never decides an
actor (After() is called from Struck, outside the gate); its Hitscans Become Rounds owns monster hitscans.
TAKEN 07:05 TOO: the budget as a share of r_maxparticles and the frame guard (room.zs BudgetTick, Count, Seen), its
Platform switch (rsqgo_platform, read by name), and paint: the oldest chunk is painted where it lay (marks.zs AddRubble,
a fourth look: kind 3 with green bit 5). Rig: 186 rubble marks seen as specks on the floor with the Holes pack. NOT
TAKEN: wake lists (nothing of ours rests on a timer). The Quest half and the guard were NOT run (no Quest, no slow frames). Statnums 28-30 are taken by Miniboss and VisualRewards; 25 is its holders.
`out` is a reserved word: build.sh now refuses to build with one used as a name.

### 2026-12-19 16:08: the lobby map (owner: "yes, go on that")

TestRig/ballistics/make_lobby.py. Every surface shot on the rig (bt2 14 <yaw> <pitch>) and logged with its material:
marble, wood, brick, pipe, screen, tech, dirt, tile, wall lamps, ceiling lamp, desk, ceiling, floor all read right.
FOUND: in QuestZDoom a PLAYER actor's LineAttack is turned by the VR hand (bt2 16: the angle and pitch given come out
relative to the body and the hand). Fire test shots from a helper (RSQBL_Shooter, target the player, the player
unshootable for the call), as bounce.zs Again() does. Fixed: the shot-out lamp textures read as concrete
(SURFACES.rsqbl now names RBLO* metal); chunk landing sounds are two a tic at most (up to five a tic in the fight).
TIMING (bt2 15, the gap between tics, the rig's software renderer on two cloud cores, capped at 35 a second): plain Doom 2,
15 seconds of chaingun into the crowd: 28.5 ms a tic with RSQ Ballistics off, 28.7 at High, 28.5 at Lobby Fight. One
611 ms hitch at High and one 361 ms at Lobby Fight, not seen again in three reruns (worst 60-80 ms, the off run's 53).
On the owner's own set (BD22, BD22 VR 3.0.6.5, XMVE, a BDXM tier, SlowMo, Optimization, the lighting) the rig is too slow
to judge: with RSQ Ballistics OFF it had 46 tics over 60 ms and hitches of 1.9 seconds. Frame rate is the headset's to say.

, and what nobody has seen

Rig numbers are in `Ballistics/README.md` ("What the rig showed"). Pictures: `design/ballistics/`. Probes and the
console scripts of the runs: `TestRig/ballistics/` (its README lists the traps).

**Weak or unproven, in the order I would look at them in the headset:**

- **Frame rate.** The mark shader does eight small reads per pixel on every Doom 2 wall and flat, in two eyes. Never
  measured on a real card. If it costs too much, the first cut is the 900-unit distance test, then four reads.
- **Dust is faint** against a wall of its own color. Alpha and size are four numbers in `Dust()`.
- **Body throw on Brutal Doom.** A rifle kill flew 170 units. A pistol kill was shoved 52. Shotgun kills ran from 19
  to 373 units between runs, because Brutal Doom picks its own shotgun death and some of them fly. A monster with a
  `Death.<type>` state of its own is only shoved along the floor at half strength. Head-shot deaths that swap the
  monster for another actor are never thrown: the kill never reaches `WorldThingDamaged` as a death.
- **A close shotgun blast is one big hole.** Brutal Doom's nine pellets land inside one 8-unit cube at 96 units.
- **Saves and netplay**: not tested. Marks are play data and are repainted after a load (the last 16,384). The mark
  cell map and the dust rest map are `transient`.
- **Shots through cover is on by default** (the owner's rule for new features). It lets a pistol through a 12-unit
  door. Whether that is wanted is a headset question.

## 4. What is NOT done

- **Holes beside the lighting: both halves are written, never run together.** The lighting lane answered the same
  night: its world shader reads our marks from the right half of its canvas `RSTLRML` (512 x 256), and `marks.zs` now
  paints a mark at `(256 + u, v)` when the class `RSTL_Handler` exists and that canvas is there (else into `RSQBLIMP`
  as before). Proved against a stand-in (`TestRig/ballistics/bpstub`). The lighting lane's code is NOT in the repo
  (uncommitted since `250f5ae1d`); the pack it sends the owner is `RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3`, Texture
  Lights folded in. First job: run the two real packs together. Ballistics must load before the lighting.
- **The lighting lane also built** our other three asks: the sprite shader line for `RSBDA0` (in its pack), lamp
  shooting by a flying round, and `RSTL_Service` requests `"light"` (`"x y z tics"`, color, reach), `"lamp.shot"`
  (`"x y z"`) and `"smoke"` (`"x y z"`, color, amount). Nothing of ours calls them yet. It also has smoke clouds of
  its own now: whether our dust and its clouds are too much together is the owner's call.
- **Holes on a map's or a texture pack's own textures.** `tools/gen_holes.py` lists Doom 2's IWAD only. The lighting
  lane's `build_world.py` is the pattern for the rest.
- **The stand-down has nothing to stand down for yet.** `RSQBL_Service` `"owns.impacts"` answers 0. The weapon sets'
  impact pack (`ballistics.zs` Impact and Spall, `hit.zs`, `rounds.zs`, the `rsb/impact` sounds, the chip models)
  has not moved into RSQ Ballistics. When it has, answer 1 and BD22 VR 3.0.6.3 stands its own down by itself.
- **The other things True Bullets silences** (read from the code, not run): RSQ Texture Lights' lamp shooting
  (`show.zs` WorldHitscanFired wants `e.Thing.player`) and RSQ SlowMo's ember trails (`round.zs`, the same test).
  With True Bullets on, `e.Thing` is the flying round. The clean fix is a "a player's shot landed" answer on
  `RSQBL_Service` that those mods read; `core.zs` `Landed()` is where it would be raised.
- **Lit smoke.** Proved on the rig: an actor, a VisualThinker and a particle all take the lighting field's flashlight
  and flare when their sprite carries `shaders/rstl/field_thing.fp`, and the last two need `SPF_ALLOWSHADERS`. The dust
  already sets that flag. Its sprite (`RSBDA0`) has no shader line: section 5.
- **No icon and no accent** for the mod's tooltip panel (`tools/rsmenu/rstips.py` `LOOK`), no title art, and no row in
  the series README's table.
- **Glass and props that break**, slow motion that shows the bullets, monsters that react to fire: not started.
- BD22 VR code read findings B3.9 and B3.10 (`design/bd22_read/PART_3.md`) are still open. B3.11 is fixed for the
  impact sound and light; the flying round and its sparks are still uncapped per pellet.

## 5. Asks for the lighting lane

1. A 256 x 256 picture half for the mark data and the reader in the world shader, through
   `tools/field/build_field.py`. The reader is everything below `RB_Mark` in `shaders/rsqbl/marks.fp`: it needs the
   pixel's map place and the sampler. The lighting already has a canvas marker, so the two marker rows can go.
2. The field's sprite shader line for `RSBDA0` (and any later smoke sprite), made by the lighting's own build so the
   texture bindings never drift, and a rule for when the lighting packs are not loaded.
3. Lamp shooting with True Bullets on (above).
4. `AddGlow` as a service, for sparks and ricochets.
I read the lighting code from branch `field-experimental` at `250f5ae1d` (2026-12-18 20:26). Its 512-wide pictures
with free right halves were not in that commit.

## 6. Traps this lane met (take them, they cost launches)

- **The hitscan event lies in three ways on QuestZDoom 17.3.** `e.Damage` is 0 in `WorldHitscanFired` (take it in
  `WorldHitscanPreFired`). For a True Bullets round, `e.AttackAngle` and `e.AttackPitch` read 0 and `DamagePosition`
  is BEHIND `AttackPos`. The round's own `angle` and `pitch` are the shot's line.
- **Brutal Doom's monsters are not one actor.** A fresh one swaps itself for a variant within a few tics; a dying
  one may swap again. Never keep a pointer across tics; find it by place.
- **Brutal Doom already does some of this.** It has its own bullet-hole decals (they sit on top of ours), its own
  death per damage type, and its own shotgun throw. Measure with our feature off before tuning it on.
- **A wall can only run one material shader**, and GLDEFS cannot be switched at run time: load order decides.
- The rig's saved config carries settings from run to run. Set every setting a test depends on in the test.
- GNRC Reloaded's and WoS Reloaded's `zscript/rsq/` are build output. Edit BD22 VR and rebuild them.
- BD22 VR's repo ignores `*.pk3`: a new pack in its `pk3/` needs `git add -f`. I pushed a commit that removed the old
  pack without the new one and had to push a second.

## 7. Working with the owner (learned the hard way on 2026-12-19)

- **If you do not have what you need, tell him and ask. Nothing else in that message.** This lane was started without
  the handoff attached. I said so twice inside long reports, took "continue at your discretion" as leave to go on, and
  did a research pass without his rules. He was furious, and right. When something required is missing, the whole
  reply is that one thing.
- He is not technical and says so. Plain words. No names of your own for things: "bullet holes that stay", not a
  label you made up. Pictures. Always what you tested and what you did not.
- Once he has said go, go. He does not want the cost asked about again and again.
- New features default on. American spelling in what a player reads. Short menu rows, On / Off
  (`design/MENU_STANDARD.md`). No subagents without asking (`RSQ_EngineSurvey/CLAUDE.md`).
- Commit and push only when he asks. He works on `main`.

## 8. A sensible next step

Put it in his headset before building anything on top. He needs to load `RSQ_Ballistics.pk3` after BD22 VR Reloaded
3.0.6.3, and the holes without the lighting packs. Then, by what he says: tune dust
and throw, and get the lighting lane's reader in so the holes and the lighting show together. The move of the impact
pack out of the weapon sets is the larger job after that.
