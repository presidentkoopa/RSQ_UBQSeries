# The Companion — handoff for the build lane

> **Moved here 2026-12-23 07:40** from RSQ_EngineSurvey `QZD_17.3/apply/`, where this lane had wrongly put it. The owner: "GET IT THE FUCK OUT OF THERE AND WHERE IT NEEDS TO GO". Links to the survey's own notes now go to that repo.

**For:** a build lane (Opus) starting cold, with repo access and the series' Linux rig.
**Subject:** a proof of concept of a second marine for stock QuestZDoom 17.3: a companion that stays with
the player on any map.
**Status:** researched and designed. **Nothing is built, compiled or run.** No mod folder exists yet.
**Evidence:** [`11_COMPANION.md`](https://github.com/presidentkoopa/RSQ_EngineSurvey/blob/main/QZD_17.3/apply/11_COMPANION.md), in RSQ_EngineSurvey `QZD_17.3/apply/`. Every engine fact below is cited there;
this file does not repeat the citations. Section numbers like "11 §2.3" point into it.
**Written:** 2026-12-23, from `RSQ_EngineSurvey` `78f04fb` and `RSQ_UBQSeries` `e885f121d`.

**Since then (2026-12-23 04:10).** The owner kept the lane that wrote this. The working state is now
`RSQ_UBQSeries`, branch `companion-not-tested`, `Companion/HANDOFF.md`. Stage 0 ran on the rig and corrected three
things below: flags alone do not stop a walker using a teleport line (guard with `WorldLinePreActivated`); a locked
door is run with the player's pawn as activator; monsters ignore a friendly until it hurts them. `11_COMPANION.md`
§7a has the answers.

Code is the truth and this file is a pointer. Check a claim in the repo before you lean on it. Once the
mod has a folder, its own `HANDOFF.md` (one file, 150 lines at most, overwritten each session) replaces
this one as the place a lane reads first.

---

## 0. What he asked for

The owner (GitHub `presidentkoopa`), 2026-12-23, in his words:

- "i think we just found the combination to give us some seriously good companion-ai in zdoom"
- "QZD for now, this is a technical challenge and a potential art project when you think about it. Faux
  local Co-Op with a fellow 3d Space Marine. A chance to have some real fun here."
- "target pcvr i9 9900kf 3080ti"
- "a PoC companion, someone i expect to be reliable across any map"

So: stock QuestZDoom 17.3 (ZScript and lumps, no engine change), played on PC through SteamVR. The 3D body
is where this is going. **Reliable on any map is what the proof of concept has to prove.**

### What "reliable" means here (the acceptance test)

Four promises, each one checkable. 11 §3.1 has the reasoning.

1. **Never lost.** After any separation the companion is beside the player again within a few seconds.
2. **Never in the way.** It cannot block the player, and it does not stand in a VR player's face.
3. **Never changes the map's outcome.** It never presses what works only once, never exits the level, and
   is not a kill, an item or a secret.
4. **Never ends the session.** No script abort and no hang, on any map, with any other mod loaded.

A map where it has to teleport to catch up still passes. A map where it is left behind, plugs a door,
trips a trap or drops him to the console does not.

---

## 1. Your first reply to him, before any code

He directs and he is not an engineer. Short, plain answers. Answer his question before doing anything else.

1. Say in three or four sentences what the first pack will do in the headset and what it will not do yet.
2. **Ask for the files you are missing, then stop.** You need his `doom2.wad` and `doom.wad` (the map sets
   in `RSQ_UBQSeries/WADs/` need one or the other). His rule, written after a session broke it: a missing
   file means stop and tell him, with no stand-in. Freedoom does not count.
3. Ask where it lives. Proposed: folder `Companion/` in `RSQ_UBQSeries`, pack `RSQ_Companion.pk3`, class and
   cvar prefix `RSQCO_` / `rsqco_` (unused at `e885f121d`, by search). The series has a no-new-mods rule
   (`WHO_OWNS_WHAT.md`): a new pack needs his word, and a new row in that file.
4. Ask the one design question that is his: **can the companion die?** Proposed for the first packs: it
   goes down, kneels, and gets up after a few seconds.

Then wait.

## 2. House rules that bind this work

- **His word beats every document**, this one included.
- **No subagents or parallel workers without asking him first**, with a count and a cost.
- **Branches:** the series skill says never create one; this repo's `CLAUDE.md` says untested work is
  pushed to a branch. They disagree. Ask him once which holds for this mod, then follow it.
- **Commit and push as you go.** Nothing may exist only on a cloud machine.
- **Verify on the rig** before calling anything done: `RSQ_UBQSeries/tools/rig` (the real 17.3 engine built
  for Linux, headless; `sh tools/rig/setup.sh`, and `tools/rig_here/run1.sh` shows one run that fails on any
  script error). It proves compile, boot and logged behaviour. It cannot tell you how anything feels.
- **Nothing is done until he has worn it.** Build the smallest thing he can wear, give it to him as a pack
  with a new name (`RSQ_Companion_Test_1.pk3`), and stop until he has said what he saw.
- **Stay out of other lanes' folders.** `Avatar/` is being worked on now. Do not edit it, `TacticalRig/`, or
  any weapon set. Do not edit VUOS or the pathfinding library's repository.
- **Universal:** no hard dependency on any other mod; one mod asks another by name through a `Service`.
- **Play code never reads `consoleplayer`.** Follow the first player in the game.
- Build with `python tools/build_all.py Companion` after adding a row for the folder to `MODS` in
  `tools/build_all.py` and the matching block in `build_all.sh` (the two are kept in step).

---

## 3. The shape

The obvious build is "nav mesh library plus `A_Chase`". It fails the brief: meshes are made offline, one
map at a time, and the library has no doors, lifts or teleporters (11 §1.2). Reliability has to come from
things every map already has.

| Piece | Job | Needs from the map |
|---|---|---|
| **Trail** | the player's own path, as crumbs, with what he did on the way | nothing |
| **Lines** | sorts every line's special into a family: door, lift, teleport, exit, script, other | the lines |
| **Mover** | walks the companion at a target with the player's own movement rules | nothing |
| **Ladder** | notices no progress and tries the next thing; the last rung is a catch-up teleport | nothing |
| **Graph** (stage 2) | a route across sectors, for when it moves on its own | sectors and lines |
| **Brain** | picks the mode: follow, wait, fight, lead | nothing |
| **Body** | a sprite marine now; RSQ Avatar later. Reads the brain's intent, never the other way | nothing |

The brain publishes **intent** as plain fields on the actor: position, body yaw, head yaw and pitch, an aim
point, a gesture (idle, aim, point, wave). The sprite body uses three of them. Keep that seam clean: it is
how the 3D body goes on later without touching the brain (11 §5).

---

## 4. Stage 0: seven short tests, before design hardens

11 §7 lists what the research could not settle. Do N1, N3, N4, N5, N6, N7 and N9 first; each is a few
lines of script on the rig and several of them decide flags and call shapes below. Write the answers into
the mod's `HANDOFF.md`.

## 5. Stage 1: follow. This is the first pack he wears

**The actor.** A plain `Actor`, not the `Monster` bundle (11 §2.2: the bundle is believed to carry flags
that let it trip lines by walking). Set flags one by one. Starting set: `+SOLID +SHOOTABLE +FRIENDLY
+DROPOFF +NOBLOCKMONST +SLIDESONWALLS +CANPASS +INTERPOLATEANGLES`. No `COUNTKILL`, no `ACTIVATEMCROSS`,
no `CANPUSHWALLS`, no `CANUSEWALLS`. Whether it needs `ISMONSTER` is test N6.

- Copy the player's box at spawn: `A_SetSize(pmo.radius, pmo.height)`, and his `MaxStepHeight`. Other mods
  change the player; never hard-code 16 and 56.
- `CanCollideWith` answers no for any player pawn, so he walks through it and it through him.
- `DamageMobj` ignores a hit whose source is a player.
- The body: the IWAD's own player sprite with a translation for a co-op colour. No new art.

**The mover.** Set its velocity toward the target each tic and let the engine move it. That gives
substeps, wall sliding and ledge drops for free, the same rules the player moves by (11 §2.2). Cap its
speed a little above the fastest the player has moved in the last few seconds, so it keeps up under any
mod's player speed. Turn its angle toward travel at a capped rate.

**The trail.** Each tic, look at the player:

- moved 24 units from the last crumb: drop a walk crumb;
- moved more than 64 units in one tic: that was a teleport; drop a jump crumb at where he landed;
- `WorldLineActivated` fired with him as `Thing`: attach the line's index and side to the next crumb;
- came within 32 units of an older crumb: cut the loop out.

Store crumbs as parallel arrays of numbers (a dynamic array cannot hold vectors), capped at a few hundred,
`transient`. An empty trail after a load is fine: the ladder covers it.

**Following.**

- In sight, close and on his level: steer straight to a standing spot about 72 units behind and to one
  side of him. Back off if he comes within 48. Do not stop in a doorway.
- Otherwise walk the crumbs in order. At a jump crumb, teleport itself there with the fog. At a crumb with
  a line, if the way is shut and the line is a **repeatable door or lift**, run that special (below).

**Using a line.** One function decides, and it is the only place a special is ever run:

- family door or lift, and repeatable: allowed. Use `Level.ExecuteSpecial` with the real `Line`; it does
  not clear the line or flip its switch. For a lock, test the **player's** `CheckKeys` first (test N7
  settles whose pawn is the activator).
- teleport: never run it. Read where it goes, or use the jump crumb, and move the companion itself.
- exit, new map, end game, any ACS family, anything that works once: never. Wait for him.

**The ladder.** "No progress" means the distance to the target has not dropped by about 8 units in a
second. Then, in order: steer and slide; use the blocking line if allowed; (stage 2: search again); go
back to the trail; **catch up**.

**Catch up** cannot fail. Probe a ring of spots around the player with `CheckPosition`, starting directly
behind him, 80 units out, then wider. Take the first that is free, within a step of his floor, and in
sight of him. Teleport there with the fog and its sound. If no spot is free, try again next second. Take
this rung at once when he is more than about 1024 units ahead out of sight for three seconds, when he
jumped and the companion could not follow the jump, or when the companion is somewhere it cannot stand.
Actors past 2000 units are not drawn by default, so "too far" must be well inside that.

**Exactly one, on every map.** The map handler's `WorldLoaded` runs on a new map and on a hub return but
**not on a game load** (11 §2.8). So: keep a pointer on the handler; in `WorldTick`, if it is null or
destroyed, look for an existing companion, and only then spawn one near the player. That one rule covers a
new map, a hub return, a load, and a map script that removed it. Anything built from the map is
`transient` and built when found null.

**Settings.** One menu page under the series' Radiant Silvergun Options (`tools/rsmenu` stamps the shared
pieces): Companion on or off, and a Test and Debug sub-page. A bind for "wait here / come with me" can
wait for stage 3.

**Every loop is capped and every pointer from the map is null-tested.** One null access drops him to the
console; there is no loop guard in the VM (11 §2.9).

## 6. Stage 2: the graph, so it can move on its own

Built on first use, `transient`, as arrays of ints. 11 §3.2 and §3.3 are the design; the points that are
easy to get wrong:

- A node is a two-sided line. Two nodes join when their lines bound the same sector.
- Ask whether a crossing is passable **at search time**, from the planes as they stand: opening at least
  the companion's height, step within `MaxStepHeight`, no blocking flag. An open door is then just open.
- A shut door or a lowered lift is passable-with-an-action only when the Lines table knows a repeatable
  line that works that sector (by tag, or the line's own back sector when the tag is 0).
- The graph does not know how to cross a room. The mover and the ladder do. A crossing that makes no
  progress is struck off for a while and the search runs again. Let it learn from failing.
- Cap the search (a fixed number of expansions, spread over tics if need be). Mark visits with a
  generation number instead of clearing arrays.
- 3D floors, polyobjects, line portals and steep slopes are out of the graph for now. On those maps it
  falls back to the trail and the catch-up, which is the point of having them.

A baked ZNav mesh can replace the graph inside its groups later. It needs the fixes in 11 §4 first, and
nothing may depend on a mesh being there.

## 7. Stage 3: fight, a little

Enough that it is a partner and not a tail. Look for enemies with `LookForEnemies` or its own sight scan;
fire only with a clear line that `HitFriend` does not object to; start the shot where its gun is. Hitscan
only at first: no rockets beside a VR player. Tests N5 and N6 decide whether monsters come for it. When
it has health that matters, its lasting state goes on an inventory item the player carries, because only
the pawn and its inventory travel between maps (11 §2.7).

## 8. Stage 4: lead

With VUOS loaded, the companion can walk ahead to the next goal and wait. VUOS gives positions with no
order; the graph gives the order (the goal it can reach now comes first). Do not compile against VUOS: a
small bridge pack built against it answers a `Service`, and the companion asks by name. In a headset VUOS's
on-screen markers cannot sit on the world (11 §2.10), so the companion is the waypoint.

## 9. Stage 5: the 3D body

Not this lane unless he says so. 11 §5 lists what the Avatar needs. The intent fields from §3 are the
contract.

---

## 10. Measuring, which is most of the job

**Log lines** to the console in the series' PlayLog style (it prints `RSQLOG ...`; print `RSQCO ...`),
behind a debug setting:

- `RSQCO MAP <lump> lines N twosided N door N lift N tele N exit N build <ms>`
- `RSQCO RUNG <n> <why> tic <t>` each time the ladder moves down
- `RSQCO END <lump> secs N rung2 N rung3 N rung4 N rung5 N maxgap <units>` when the map unloads

**The number that matters is rung 5 per minute, per map.** Report it honestly; zero is the goal and the
design survives when it is not zero.

**Maps to hand:** the IWADs he supplies, and `WADs/` in the series repo: five sets, 166 maps by its README
(The Way id Did for both games, No End In Sight, Maps of Chaos OVERKILL). `tools/mapview` draws any of
them from above. `TestRig/maps/rig01.wad` to `rig08.wad` are small arenas with known geometry.

**Two sweeps on the rig.** Both are suggestions; improve on them.

- *Wide and fast (stage 2).* Load each map, build the graph, search from the player start to every exit
  line and every key, print what was reachable and what blocked it. No walking, a few tics a map. A map
  whose exit is "unreachable" is showing you a link family you have not handled.
- *Deep (stage 1 on).* A test-only pack, never shipped, that walks the **player's pawn** around for a
  couple of minutes: a wandering walk by velocity that uses the doors it bumps into. The companion has to
  keep up with a real trail on real geometry. Find out first whether the rig can run faster than real
  time; if not, sample the maps.

The rig runs the Quest's code path. Stage 1 to 4 read no hands, so the PC difference does not touch them.
His own Windows rig (`TestRig/`) and his headset are his to run.

## 11. Traps, each from the research

- A successful `Line.Activate` on a non-repeating line **clears its special**. That is why the companion
  uses `Level.ExecuteSpecial`, and only on repeatable doors and lifts.
- A special called by its name gets no line. A door with tag 0 needs the real line.
- The map handler gets no `WorldLoaded` on a load. Do not rebuild anything there.
- Everything reachable from a saved object is written into every save, one value per array element, and
  the engine autosaves on entering each map. Big things are `transient`.
- `Console.Printf` is written to a log file on a stock install. Keep debug lines behind the setting.
- Other series mods scan for monsters to tier, recolour and score them. The companion must not turn up in
  those scans (test N6), and must not be counted as a kill.
- The collision box is a square that does not turn. Two actors in a doorway is where things stick.

## 12. What to hand back

Each session: the pack if there is one, with a new name; what the rig showed, as numbers; what was not
checked; and the mod's `HANDOFF.md` overwritten with the current state. Say plainly what he will see
differently in the headset. If something here turned out wrong, say so and fix this file's claim in
`11_COMPANION.md` too.
