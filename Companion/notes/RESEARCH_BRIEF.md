# The Companion — research brief: pitfalls and pro tips for FPS companions

> **Moved here 2026-12-23 07:40** from RSQ_EngineSurvey `QZD_17.3/apply/`, where this lane had wrongly put it. The owner: "GET IT THE FUCK OUT OF THERE AND WHERE IT NEEDS TO GO". Links to the survey's own notes now go to that repo.

**For:** a research lane starting cold, with web search. No engine and no build are needed.
**Asked for by:** the owner, 2026-12-23 04:05: "do you need to do a research pass on FPS AI Companion Pitfalls
and Protips?" and "write a comprehensive handoff on what you think you will need".
**Short answer to his question:** yes, one bounded pass. The build lane knows the engine. What it lacks is
what thirty years of shipped companions already learned the hard way, and what other Doom modders already
tried. Those answers change decisions that are about to be made.
**Write the result to:** `QZD_17.3/apply/12_COMPANION_PRIOR_ART.md` in this repo, in the shape given in §6.

Read first, in this order: this file; [`11_COMPANION.md`](https://github.com/presidentkoopa/RSQ_EngineSurvey/blob/main/QZD_17.3/apply/11_COMPANION.md) §0, §3 and §7a (what is being
built and what the engine allows); `RSQ_UBQSeries` branch `companion-not-tested`, `Companion/HANDOFF.md` (where
the build is today). Do not re-derive anything those already settle.

---

## 1. What is being built, in six lines

- A second marine for stock **QuestZDoom 17.3** (a GZDoom 4.14 fork for VR), played on **PC VR**. Script and
  data only: no engine change is possible.
- The owner's words: "Faux local Co-Op with a fellow 3d Space Marine", "someone i expect to be reliable across
  any map", "a technical challenge and a potential art project".
- It runs on **any Doom map** with no per-map data: thousands of community maps nobody on the project has seen.
- It is one companion, single player. There is no netplay on this engine.
- The player is **in a headset**, standing in the world at true scale with tracked hands. The companion will
  later wear a full 3D body solved limb by limb (RSQ Avatar).
- The mod loads beside heavy gameplay mods (Brutal Doom 22 and the owner's own arcade series: scoring,
  monster tiers, slow motion, a near-death state called DOWN).

## 2. What is already decided. Research should test these, not replace them blindly

| Decision | Why it was made |
|---|---|
| It follows **the player's own trail** of positions; a graph of the map's lines comes second; a baked nav mesh is optional | No per-map data exists, and script cannot read the map's convex pieces |
| When every other way fails it **teleports to the player**, behind him first, with the classic fog | "Reliable on any map" cannot depend on path finding being complete |
| The player and his shots **pass through it**. It never blocks a doorway | A VR player cannot shove an NPC aside |
| It **never presses what works once**, never exits the level, never runs a map script. It uses only doors and lifts that repeat, and teleporters | It must not change the outcome of a map it does not understand |
| It stops about 2.3 m from him and backs away inside about 1.2 m | A guess at comfortable distance in a headset (34 map units are a metre) |
| It will not die. It goes **DOWN** and gets up when what downed it is dealt with, or when the player reaches it and presses Use in time (owner, 2026-12-23) | No escort-mission fail state |
| Monsters on this engine **ignore a friendly actor until it hurts them** (measured) | Engine behaviour, not a choice. Whether to keep it is open |

## 3. Hard limits of the engine. Filter every recommendation through these

A finding that needs something on this list is still worth a line, marked "needs an engine", but it is not
an answer.

- One thread, 35 logic tics a second. One companion's brain is cheap; crowds are not the subject.
- Script can read sectors, lines and their specials, do line-of-sight tests, ray traces and movement tests.
  It cannot read a nav mesh from the map, and cannot add geometry.
- The companion is an ordinary actor: an upright box that cannot be rotated, moved by velocity with the
  player's own collision rules.
- No 2D drawing can be pinned to the world in the headset. Anything the companion "says" visually has to be
  the companion itself, an actor in the world, or sound.
- Script cannot tilt or shake the VR camera, and cannot read fingers or the analogue trigger value.
- A script error ends the session. Simple and bounded beats clever.
- No speech synthesis, no network calls, no language model at run time. Barks are recorded sounds.

---

## 4. The questions

Each has the decision it feeds. Priority A changes the next two weeks of building. B changes the stage after.
C is worth an hour, not a day.

### 4.1 What Doom modders have already done (priority A)

The most valuable hour of the whole pass. Prior art inside this very engine family can be read, and some of
it can be legally learned from line by line.

1. **The engine's own `ScriptedMarine`.** It is in the stock pack of this fork (confirmed: `qzdoom.pk3`,
   `zscript/actors/doom/scriptedmarine.zs`, with eleven weapon variants, and MBF's helper dog in `shared/dog.zs`). How do
   `A_MarineChase`, `A_MarineLook`, `A_M_Refire` and the fire functions decide things? What do modders say
   is wrong with it as an ally (accuracy, friendly fire, getting stuck)? *Feeds: whether Stage 3 fighting
   builds on its attack functions or only borrows numbers.*
2. **MBF's friendly monsters** (Lee Killough's helper dogs, 1998) and how ZDoom carried them forward: how a
   friend follows, how far it strays, how it avoids hazards and drop-offs, what "help friends" did, and what
   players complained about. *Feeds: follow distances and when to break off a fight.*
3. **Brutal Doom's allied marines.** The owner's players run Brutal Doom 22, so this is the companion they
   will compare against. How do they follow, what does Use do to them, do they teleport to catch up, how do
   they die, and what are the standing complaints (blocking, friendly fire, lost marines)? Same for Project
   Brutality's allies if different. *Feeds: nearly everything; it is the baseline expectation.*
4. **Pure-script bots and companions for GZDoom/Zandronum.** At least: TDBots (TDRR), ZCajun and the stock
   Cajun bot, Zandronum's bots, any "companion", "ally", "squad" or "follower" mod on the ZDoom forums,
   ModDB and GitHub from 2018 on. For each: how does it find its way with no nav mesh (learned nodes, a trail
   of the player, sector tricks), how does it handle **doors, lifts, teleporters and locked doors**, how does
   it notice it is stuck, and what does it do then? *Feeds: Stage 2 (the line graph) directly. If someone has
   a working answer for lifts, that is a week saved.*
5. **Nav meshes on GZDoom in practice.** Who has shipped with `zdoom-pathfinding` (disasteroftheuniverse) or
   anything like it, on what kind of maps, and what broke? Is there any tool that builds a mesh for a
   Doom-format (not UDMF) map, or in batch? *Feeds: whether the optional mesh tier is ever worth doing.*
6. **How the Cajun bot and classic Doom bots decided "can I get there"** (reachability tests, door use,
   lift use). The source is public. A summary with file names is enough. *Feeds: Stage 2 passability rules.*

### 4.2 The pitfalls everyone names (priority A)

For each, find how at least two shipped games solved or dodged it, with the concrete rule or number where
one is published, not the general idea.

1. **Blocking.** Doorways, corridors, ladders, the player's line of fire. Half-Life 2's citizens are the
   textbook case; what did Valve change, and what did later games do instead? *We let the player walk
   through it. Is that read as cheap, and what do games that allow it do to hide it?*
2. **Getting lost and catching up.** Who teleports, when, and how do they hide it (out of sight, behind the
   camera, a door closing)? Left 4 Dead's survivor bots, BioShock Infinite's Elizabeth, The Last of Us'
   Ellie, Fable 2's dog. What distances and timers? *Feeds: our rung 5 numbers, and whether the fog is a
   feature or an embarrassment.*
3. **The escort problem.** Companion death as a fail state, babysitting, healing chores. Daikatana is the
   cautionary tale; what exactly went wrong? *Feeds: DOWN.*
4. **Kill stealing and difficulty.** A companion that fights well makes the game easy and takes the fun; one
   that fights badly is a prop. How do games tune it: damage as a fraction of the player's, finishing only
   what the player has hit, taking the enemies he is not looking at, never landing the last hit on a boss?
   *Feeds: Stage 3 target choice. Note the owner's series scores kills and combos: a stolen kill costs the
   player points.*
5. **Friendly fire both ways**, explosives especially. Conventions and what players accept.
6. **Enemy attention.** Many games make enemies ignore the companion entirely (Elizabeth) or mostly. On our
   engine that is the default. Is that the right call for a co-op feel, or should it draw some fire?
7. **Triggering things.** Companions that set off traps, alarms, scripted events or cutscenes early.
8. **Bark fatigue.** How few lines are enough, what cooldowns and priorities stop repetition, what a
   companion should stay silent about. *Feeds: a later voice pass; a short list of bark categories with
   cooldowns is the deliverable.*
9. **Looking stupid.** Players forgive a cheat they do not see and never forgive running into a wall. Which
   visible failures hurt most, and which cheap behaviours buy the most perceived intelligence (looking at
   what the player looks at, glancing back, reacting to being aimed at, small idles)?

### 4.3 Following and standing (priority A)

1. **Where to stand.** The Last of Us generated follow positions around the player and tested each; Elizabeth
   stays ahead and in view. What are the published rules: ahead or behind, which side, how far, how they
   avoid the fire line, what they do in corridors and at doors?
2. **Trail following done well.** "Breadcrumb" followers are old; what are the known refinements (corner
   cutting that does not walk off ledges, look-ahead, loop removal, speed matching, rubber-banding)?
3. **Stuck detection.** The heuristics that work in practice and their false alarms.
4. **Doors and lifts as "smart objects".** How do mainstream nav systems model a lift or a door (off-mesh
   links, wait states, who presses the button)? We need the state machine, not the mesh.

### 4.4 Down, revive, and getting back up (priority B)

The owner wants the series' DOWN state: it goes down, and gets up "by looking for its target, or if we get to
it and press use before time is up".

1. Second-wind designs where a downed character gets up by scoring a kill (Borderlands' Fight For Your Life)
   and what tuning made them fair.
2. Revive-by-teammate designs (Gears of War, Republic Commando, Left 4 Dead, Call of Duty Zombies):
   timers, what the reviver must do, what the downed one can still do, what happens when the timer runs out
   if the companion must not die for good.
3. What a downed AI partner should do so that reviving it is a choice and not a chore.

### 4.5 Leading the way (priority B)

Stage 4 has it walk ahead to the next goal (a key, the exit) and wait.

1. Guides that worked: Fable 2's dog, Doom 3's sentry bot with its light, Dead Space's locator, BioShock
   Infinite's Elizabeth, Dishonored's heart, any companion that leads without a HUD arrow. Pacing rules: how
   far ahead, when to stop and look back, what to do when the player wanders off or ignores it.
2. **Light as the guide.** The owner once tried "an autonomous pool of light on the floor in a room of
   darkness which moved on its own towards the exit and healed you if you were in it". Games that guide or
   shelter with light (Alan Wake, Doom 3's sentry, Journey, others): what made it readable, and what made it
   annoying?
3. Pointing and gesturing that players read correctly, in VR especially.

### 4.6 A companion you share a room with: VR (priority B)

1. **Distance.** Published proxemics for virtual characters in VR: at what distance does a character become
   uncomfortable, does approach from behind differ, does height matter? Give numbers in metres.
2. **Gaze.** Eye contact rules that read as alive and not as staring: how long, how often, what to look at
   instead.
3. **Hands.** What players try to do to a VR companion (wave, hand things over, high-five, punch, aim at it)
   and the cheapest responses that reward it. Lone Echo, Half-Life: Alyx, Arizona Sunshine 2's dog, Asgard's
   Wrath and any talk or postmortem on VR characters.
4. **Appearing and vanishing.** A catch-up teleport in a headset: where it must not happen (inside arm's
   reach, in front of the face) and how VR games mask it.
5. Passing through the player. We allow it. Is there research or practice on how that feels in VR, and on
   fading or nudging instead?

### 4.7 Talks and postmortems worth reading whole (priority A, short list)

Start here; each is known to exist. Summarise the rules, do not quote at length.

- John Abercrombie, "Bringing BioShock Infinite's Elizabeth to Life: An AI Development Postmortem" (GDC 2014).
- Max Dyckhoff, "Ellie: Buddy AI in The Last of Us" (GDC 2014 / Game AI Pro 2).
- Valve on Alyx and on squad citizens in Half-Life 2 (commentary nodes, developer talks).
- Left 4 Dead AI talks (Mike Booth): survivor bots and catching up.
- The Game AI Pro books (free online) chapters on followers, companions and stuck handling.
- Anything first-hand from the Doom community on the mods in §4.1.

### 4.8 Not needed

Machine-learned bots, large squad tactics, cover systems for crowds, planners (GOAP, HTN) beyond a paragraph,
dialogue systems, anything that needs a language model or a network at run time, engine programming.

---

## 5. How to work

- Prefer first-hand sources: the developer's talk, the mod's own code or forum thread, a postmortem. A wiki or
  a listicle is a lead, not a source.
- Where code is public (the engine, TDBots, Brutal Doom's scripts), read the code and cite file and function.
  Check each mod's licence and say what it permits; "may we copy this?" is the owner's question to answer.
- Give numbers wherever a source gives them (distances, timers, damage fractions), with the game's own units
  turned into metres and seconds.
- Mark every claim: **read in a first-hand source**, **reported second-hand**, or **my inference**.
- Do not start subagents or parallel workers without asking the owner first, with a count and a cost.
- A day is too long. If the whole of §4 does not fit, do every priority A question properly and list the
  rest as not done.

## 6. What to hand back: `12_COMPANION_PRIOR_ART.md`

1. **The ten changes this research makes to the design**, ranked, each one sentence, each naming the section
   of [`11_COMPANION.md`](https://github.com/presidentkoopa/RSQ_EngineSurvey/blob/main/QZD_17.3/apply/11_COMPANION.md) or the stage of [`notes/BUILD_BRIEF.md`](BUILD_BRIEF.md) it
   changes. This is the part the owner reads.
2. **Decisions in §2 that the research confirms, and any it says are wrong**, with the evidence.
3. One section per question in §4: what was found, what to copy, what to avoid, what is contested, sources as
   links. Short.
4. **Numbers table:** every distance, timer and fraction found, with its source, beside the value the build
   uses today (from `Companion/HANDOFF.md` and the constants at the top of `Companion/zscript/rsqco/marine.zs`).
5. **Not found / not done.**

Commit and push it to `main` of this repo, add a row to `apply/00_INDEX.md`, and say what was pushed.

---

## 7. What the build lane needs that is not research (for the owner)

| Need | Why | When |
|---|---|---|
| Type `vm_jit` in the PC console and say what it prints | Whether script is compiled on his build; sets how careful the search code must be | any time |
| Wear `RSQ_Companion_Test_1.pk3` when it arrives and say what he sees | Nothing is done until he has worn it. The rig cannot tell how close is too close, or whether walking through it feels wrong | after Stage 1's sweep |
| Which mods he will load with it for that first wear | So the rig can load the same ones first | before Test 1 |
| A word on whether monsters should come for it | Engine default: they ignore it until it hurts them | before Stage 3 |
| A word on kills: do its kills score for him, for nobody, or not happen (it only wounds)? | His series scores kills; the research in §4.2 item 4 will give options | before Stage 3 |
| His say on changing RSQ SlowMo's DOWN to cover a companion | DOWN is SlowMo's; the companion must not fork it | before Stage 3 |
| Voice: none, stock Doom sounds, or recorded lines | Decides whether barks exist at all | before Stage 4 |
| Which marine it is in the Avatar (Slayer, Doomguy, another) and its colour | The body | Stage 5 |
