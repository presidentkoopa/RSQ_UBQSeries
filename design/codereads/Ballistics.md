# Ballistics: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Ballistics/zscript/rsqbl/`.

## The short version, for the owner

**What it costs today.** Under 0.3% of the game's logic time, and it all comes with shots. Its own notes measured it: **about 0.016 ms a shot, 0.15 ms for a nine-pellet blast** (`Ballistics/README.md:115`; script only, on the test machine). It was built late, on the lessons of the others: bullet holes are data in a picture, dust and sparks are engine particles, everything has a limit.

**What is left to take out is small and easy:**

1. **Sentences nobody reads.** Nearly every step of a hit writes a line for the debug log, and builds the text even when the log is off: 15 places.
2. **The Quest half.** Every limit asks by name whether this is a Quest, several times a hit. You said "fuck quest. pcvr all the way".
3. **Names taken apart for each missile.** What a missile is called is searched for some twenty words each time one is fired. Once for each kind is enough.
4. **Settings that load back.** 19 of its 20 settings are of the kind a saved game puts back over your menu choice.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Take out the Quest checks and Frame Guard? | A few setting reads a hit | Nothing on PC: Frame Guard on Auto is off there | Yes |
| 2 | Change the settings so a loaded save does not undo them? | Your menu choices stay | Your values go back to their defaults once | Yes |
| 3 | The electric arc on shot machines drawn without tint? | No gray voxels when you shoot computers | Same white, cyan and violet, from pictures | Yes |

## 1. What it does for the player

The room takes the shot. Holes stay on the wall for the whole map, dust hangs, chunks of the very wall you hit fly off and lie there. Glancing shots skip away with a whine, heavy ones go through thin walls, lamps pop and leave the room darker. Bullets that miss you crack past your ear. A hard hit staggers a monster, and a kill shot throws the body.

## 2. Features

`Ballistics/README.md:11-30` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Bullet holes, scars and soot that stay | marks.zs | Bullet Holes on | |
| 2 | Hanging dust | dust.zs:42-76 | on | |
| 3 | What flies off, by what was hit: chunks, splinters, sparks, steam | burst.zs, room.zs:28-104, room.zs:413-457 | Rubble on; Wall Impacts on; Effects Amount High | "this is an arcade game" |
| 4 | Ricochets, and shots through cover | bounce.zs | on; on, 40 units | |
| 5 | Near misses, incoming fire | flight.zs:66-99, flight.zs:113-134, room.zs:487-505 | on, on | |
| 6 | Monsters' bullets fly | rounds.zs | on | |
| 7 | Flashes, arcs, lamps shot out | room.zs:245-268, room.zs:319-362, lamps.zs | on, on | |
| 8 | Flinch, body throw, a beat of slow motion | react.zs, throw.zs | on; 1; on | |

"i authorize all seven of these" is on top of room.zs. Gun smoke was here and went: "the smoke thing isn't working out, without volumetrics it isn't worth it" (room.zs:364-365).

The holes are saved with the map: up to 16,384.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqbl_on` | server bool | true | RSQ Ballistics | core.zs:133 (+2), throw.zs:48, rounds.zs:54, 1 more files | - |
| `rsqbl_holes` | server bool | true | Bullet Holes | marks.zs:88, core.zs:204, bounce.zs:98, 1 more files | - |
| `rsqbl_dust` | server bool | true | Hanging Dust | core.zs:205, room.zs:409 (+1), bounce.zs:99, 1 more files | - |
| `rsqbl_nearmiss` | server bool | true | Near Misses | flight.zs:79 (+1) | - |
| `rsqbl_throw` | server float | 1.0 | Body Throw (0 to 2) | throw.zs:54 (+1) | - |
| `rsqbl_ricochet` | server bool | true | Ricochets | bounce.zs:46 | - |
| `rsqbl_flash` | server bool | true | Sparks and Flashes | room.zs:247 (+2), burst.zs:191 | - |
| `rsqbl_lamps` | server bool | true | Shoot Out Lamps | room.zs:353, lamps.zs:69 | - |
| `rsqbl_chips` | server bool | true | Rubble | room.zs:402 (+1) | - |
| `rsqbl_flinch` | server bool | true | Monsters Flinch | core.zs:175, react.zs:51 (+1) | - |
| `rsqbl_incoming` | server bool | true | Incoming Fire | room.zs:489 | - |
| `rsqbl_slowmo` | server bool | true | Slow Motion Beat | react.zs:98 | - |
| `rsqbl_rounds` | server bool | true | Monster Bullets Fly | rounds.zs:54 | - |
| `rsqbl_impacts` | server bool | true | Wall Impacts | core.zs:225, service.zs:15, bounce.zs:64 | - |
| `rsqbl_amount` | server float | 1.5 | Effects Amount | room.zs:171 | - |
| `rsqbl_cover` | server bool | true | Shoot Through Cover | bounce.zs:78 | - |
| `rsqbl_cover_max` | server int | 40 | Cover Thickness (8 to 64) | bounce.zs:82 | - |
| `rsqbl_monsters` | server bool | true | Monster Holes | core.zs:167, flight.zs:141 | - |
| `rsqbl_guard` | nosave int | 0 | Frame Guard | room.zs:206 | - |
| `rsqbl_debug` | server bool | false | Debug Log | marks.zs:157, core.zs:118 (+1) | - |

## 4. What others rely on

- **`RSQBL_Service`** (service.zs:11-28): `loaded`, `owns.impacts`, `marks`. `owns.impacts` tells a weapon set to leave the wall alone.
- **Texture Lights' shader** draws the holes with the series' lighting loaded. This mod paints its marks into the right half of the lighting's picture `RSTLRML` (marks.zs:137-141). The two must agree on every bit of that layout; the copy is in `TextureLights/tools/field/field.glsl:1011-1024`.
- **Texture Lights' air** finds `RSQBL_Handler` by name (`TextureLights/zscript/rstl/air.zs:112`).

**What it asks of others:** Texture Lights (a flash of light, a lamp put out), SlowMo (a beat), Optimization (does it turn monster shots into rounds already), and it follows `RSQ_PlayerRound`, `RSQBW_Round` and `RSQGO_Round` by name.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every shot by anyone, on landing | One trace to find the surface, a second one if it stopped in a monster | core.zs:131-184 | Needed: the engine's message names no surface |
| Every hit on a wall | Hole, dust, chunks, burst, sound, flash, lamp | core.zs:188-239 | All limited a tic |
| Every such step | A debug line built and thrown away | 15 calls to `Say(String.Format(...))` with no test before them | Ask first |
| Every glancing or heavy player shot | A second shot, up to 3 and 4 a tic | bounce.zs:44-106 | Fine |
| Every new thing in the game | Is it a missile with an owner; if so its name searched for about 20 words | flight.zs:40-57, core.zs:81-89, flight.zs:32-38 | By kind, once |
| Every tic, missiles in flight | Each followed, up to 160 | flight.zs:101-183 | Fine |
| Every tic, chunks in the air | Each moved; parked for good when it lands | room.zs:70-97 | The right pattern |
| Every tic, always | The clock, and three settings asked by name | room.zs:197-210 | Only for Frame Guard and Quest |
| Every tic, screen side | New holes painted, a dot each, up to 600 | marks.zs:130-170 | Fine |
| Once a second without Texture Lights | All services searched for it | room.zs:157-166 | Once a map |

**What was measured** (its own notes, `Ballistics/README.md:115`): 300 shots in one tic, 6.7 ms with the mod and 1.8 ms without. What the graphics card pays was not measured.

## 6. Against the engine

**Does it right**

- A bullet hole is three bytes in one picture that every wall's shader reads. No decals, no objects, and it stays.
- A chunk's flight is worked out with one trace at the start and no collisions after (room.zs:58-68). Landed, it is parked and never runs again (room.zs:96).
- A spray of sparks is one picture (room.zs:270-294).
- Nothing is made that nobody can see, near misses aside.

**Fights the engine**

- The arc is drawn `AddShaded` (room.zs:111), a kind that turns voxels gray after it (`TextureLights/zscript/rstl/frames.zs:26-32`). It can come every 8 tics while you shoot at machines, and again from a shorting one (burst.zs:189-197).

## 7. Faults found

1. **19 settings are the `server` kind**: a loaded save undoes your choices. The rest of the series left that kind on 2026-12-07 (`Whip/CVARINFO.txt:4-7`).
2. **The README says the mod does not yet take over wall impacts** ("It answers 0 today"). It does: Wall Impacts ships on and the service answers 1 (service.zs:15).
3. **The holes pack must never be loaded with the lighting** (`Ballistics/README.md:58-65`), and nothing stops a player who does. The main mod knows whether the lighting is there (marks.zs:137) and could say so once.

## 8. How to rebuild it

Keep it. The steps, best first:

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Ask whether the log is on before building its line** | 15 texts, several a hit | Counted | None |
| 2 | **Quest and Frame Guard out** (your call 1) | Three name lookups a tic and several a hit | Counted | None on PC |
| 3 | **What a missile is, kept by class**: melee, burning, a round | About 20 searches in a lower-cased name for each missile | Counted | None |
| 4 | **Settings to the kind that stays** (your call 2) | Choices hold | Counted | Once back to defaults |
| 5 | **Arc without tint** (your call 3) | No gray voxels | Follows from the lighting's finding | Same colors |
| 6 | **One hit message for the series** | Melee, ShieldSaw, Saber and this mod each work out where a shot landed | Expected; a job for the series, not for this mod alone | None |

**Risks**

- `preDmg`, `preType` and `prePuff` are kept from the message before the shot to the one after (core.zs:121-129). A ricochet fires a shot inside a shot, so they are saved and put back. Keep that.
- The marks' layout is shared with Texture Lights. Change both or neither.

**Start-up weight**

| | |
|---|---|
| Script lines | 3,112, of which 819 are the shared menu |
| Classes | 23 |
| Sounds | 152 (3.91 MB) |
| Models, pictures | 67 (0.1 MB), 90 (0.41 MB) |
| Material lines, holes pack only | 528 |
| Settings | 20 |

**What a rebuild must not lose:** a chunk wears the wall it came off; one hole grows, never piles up; a boss is not thrown or staggered; Brutal Doom's own shotgun deaths keep their flight; monsters' rounds hurt exactly as their shot did; your own second shot cannot hit you.

## 9. Not known, and the one test

- The README says it was never seen in a headset (line 7) and what the holes cost the graphics card. **The one test:** empty a rifle into one wall at arm's length and read the frame time, with Bullet Holes on, then off.

## 10. Parked for 3.0 on REMA (online play)

Not for now. It was written for it: what decides the game uses shared dice (`rsqblplay`), what is only seen uses its own (`rsqblfx`). When the settings change kind (step 4), the host's choice must still reach every machine; the kind the other mods use does that.
