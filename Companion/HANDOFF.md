# HANDOFF: RSQ Companion, 2026-12-23 17:25. ONE PAGE. 18 features were merged, run on the rig and are on main. NOT WORN, NOT HEARD

## What this is. His words: "Indidpently operating VR co op Doom companion". "no one has ever done this befor.e"
A second marine who goes through Doom with him in VR, in RSQ Avatar's body, on stock QuestZDoom 17.3 (script only).

## Where he is
- One pack: `pk3/RSQ_Companion.pk3`. Folder `Companion/`, prefix `RSQCO_` / `rsqco_`, on `main`, in the series' build and menu.
- **NOT WORN.** Everything below was seen on the rig in pictures or logs only. The rig has no sound: nothing was heard.

## What he does today
- Follows the player's own trail on any map; opens doors, rides lifts, takes teleporters; appears beside him only out of sight.
- Takes orders: Use on him, three hand signs, four items on RSQ Wheel's ring (stay, come, go there, hold fire).
- Fights with Doom II's shotgun: his target first, never through him, leaves him his kills. Goes DOWN instead of dying; up when
  what downed him dies or on Use. Grabs ledges, jumps where the trail jumped, dive-rolls from a monster's missile.
- Moves on motion capture (Carnegie Mellon): ready stance, walk, run, sideways, backing off, roll, rising. His legs go the way
  he travels, his chest faces what he faces. His feet hold where they are put when he stands and turns.
- Has weight: a run-up and braking, lean, a knee bend before a jump and on landing, a flinch when hit, footsteps.
- Looks about in glances, at the player one time in three; keeps facing where a monster went for five seconds.
- **Wears outfits** (12:36, redone at 12:53 "it looks like a blanket tint"): 30, each his own armour painted again part by
  part with markings laid on his body. Options > RSQ Companion > Outfit. Pictures of all 30 on both bodies, one rig run
  each: `renders/outfits_doomguy.png`, `renders/outfits_marine.png`. Made by `tools/outfits.py` and `tools/skinmap.py`.
- **Since the check of 16:34** (all on `main`, run on the rig, `notes/TO_TEST.md` has every result): he sidesteps and keeps his
  distance in a fight, takes a moment to notice, shows a laser, takes THAT ONE, crawls to you when down, strikes with the gun
  butt, his fist and his boot, cuts with RSQ Saber's blade, cracks RSQ Whip's chain, throws RSQ Grenade's grenades with a
  filmed throw, turns shots with RSQ ShieldSaw's shield, hooks after you, asks RSQ SlowMo for slow motion when he dives from
  a rocket, shoots what you launch or kick and leaves your headlock alone, waves, waits, and throws you ammo and stimpacks.
  **MONSTERS CAN TARGET HIM NOW** (they never could: his actor was flagged invisible). Pictures: `renders/check/`.
- **Knows the series** (12:39): which of its 30 mods are loaded; answers other mods by name (`RSQCO_Service`); dives and
  runs clear of a live RSQ Grenade grenade of the player's. `zscript/rsqco/series.zs`.

## What is unproven or known bad
- **His feet at a run.** At a Doom marine's walk (8 units a tic) his feet now keep up with the ground. At a run of 16 they
  cover about half of it, and nothing in any engine read does better. His legs go up to 3 times their filmed pace: that may
  read as a scurry. JUDGE IT IN THE VIDEO (`renders/companion_reel.mp4`, 25 s, from the rig).
- **Sideways and backward** are walking-pace clips: at speed they slide the most. A filmed sideways RUN is not in yet.
- The three sounds are unheard (the rig has none). His glances cannot be seen in stills. The dive roll may read as a tangle.
- **In Arcade Systems' break room he may shoot the arena's two fighters.** NOT CHECKED: the rig would not go to the room by
  console. `notes/ARCADE_GAMES.md` has the one-line fix; it is not made.
- **With RSQ Optimization and Brutal Doom** monster bullets become cheap rounds; whether those can still hit him is NOT READ.
- Outfits were seen standing, from the front, on the rig. Not seen from behind, not seen moving, not worn.

## Earlier today, in short (the detail is in git and `notes/`)
- 12:36 batch: 30 outfits painted part by part; the series (30 mods known, `RSQCO_Service`, clear of RSQ Grenade's grenade:
  checked with its real pack); plans for the break room's games and for how far he can go; partner AI sources read.
- With 31 series packs loaded he starts and knows all 30; him fighting with all of them loaded is NOT SEEN (RSQ Controls
  held the rig's clock).

## What is next
0. HIS FIVE DECISIONS at the foot of the results in `notes/TO_TEST.md` (the whip's 256, rule 3 and tandems, who strikes
   first, where his stimpacks come from, the downward cut). Then what the check could not do: his ears, the headset.
1. `notes/WORK_ORDER.md`: left are B3 personalities (held: his "much later"), E1 to E5, D3, D4, A6, A7, C4. A1 to A5 and A8 (his guns from Forge2's `RSQCOGUN`, firing by the gun's numbers, the hand reload, his
   kit) are on `main`, checked on the rig. Next: B (he moves and reacts in a fight, personalities), C (laser, pointing, handing
   you things), F (he uses the series' own toys: grapple, shield and saw, grenades), then D and E.
2. The Forge2 lane answered (its `docs/COMPANION_GUNS.md`); the pack with his guns is `Vanilla_Doom_VR_0.99.10.pk3` in his
   Desktop's WEAPONTEST (418 MB, never in a repo). The rig has a small copy of only his pieces (`rigdata/pk3/vdvr_co_test.pk3`).
3. Still open from before: he has not looked at the video or worn him; a filmed sideways run; turning with a real step.

## Rules. His words; they bind
- **THE WORK ORDER** (13:55: "get us the best buddy we can have"): `notes/WORK_ORDER.md`, top to bottom. A reminder every ten
  minutes continues it (his word); set the next each time; if he says stop, set none.
- **CODE ONLY. CHECKS WHEN HE SAYS** (14:18: "code only, checks when i say so, keep me informed what you code"; "keep a log of
  what you want to test"). No rig run of any kind without his word. He gave it once, at 16:34 ("Begin. ... Prove it all. As
  few launches as possible"), and again at 17:07 ("lauch. prove our boi"); both checks are done: ask again before the next. `notes/TO_TEST.md` is that check's
  results. Tell him in plain words what was coded, every time.
- **NEVER INVENT ART** (14:30: "never invent art, use from the series, or any other of my repos"; 14:28: "the entire UBQS at our
  disposal ... and you invented icon"). Pictures, models and sounds come from the series or another of his repos, credited.
  Look there first, every time. What this lane had already made itself is listed at the foot of `notes/TO_TEST.md`.
- **A NEW BRANCH FOR EACH FEATURE** (14:19: "USE A NEW FUCKING BRANCH FOR EACH FUCKING FEATURE YOU CODE"). Off `main`, pushed, the
  commit marked NOT TESTED. `main` and `pk3/RSQ_Companion.pk3` are the state checked at 17:10. This is his word and it beats
  the skill's "never create a branch".
- **He does not do small steps** (10:48: "i have too many [propects to do incremental shit wiht you"): do not ask after each step.
- **A message for another lane means you wait.** Stop the work that depends on its answer, ask him whether it was sent, and do
  not build on that ground until the reply is in front of you. (Broken twice on 12-23: 09:09 "why the fcuk did you give me a
  research handoff and do a shitload of work withgout the results".) Never tell a lane to wait on an answer nobody is making.
- **Look it up or measure it before building it** (08:37: "WHY ARE YOU FUCKING GUESSING"). Say where each number came from.
  Measure with several runs. Never start anything that cannot open what it needs (09:56).
- **Nothing of this project goes in RSQ_EngineSurvey** (07:38). Its notes 11 to 14 there are this lane's, from before: do not touch.
- Commit and push before a reply ends; say what was pushed and where. No subagents or big jobs without asking, with a count and a cost.
- A missing file: stop and tell him. Testing on the rig is open (06:42); a run over a minute goes in the background.
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, `Gadgets/`, `ArcadeSystems/`, any other series mod, any weapon set, VUOS, the pathfinding library, or Forge2.
- **This file stays one page** (10:02: "I AM OVERWHELMED AT THE AMOUT OF AND SIMOTANELOUS LACK OF DOCUMENTATION"). Short plain answers.

## `notes/`: he never has to open it, and nothing in it is an instruction
`FURTHEST.md`, `SERIES.md`, `ARCADE_GAMES.md`, `PARTNER_AI_SOURCES.md` (today's four), `BUILD_LOG.md` (everything built and checked
before today, with the rig), `MOVEMENT_REPORT.md`, `MOVEMENT_SOURCES.md`, `WEAPONS_PLAN.md`,
the briefs (`MOVEMENT_`, `FORGE2_`, `ANIMATION_`, `RESEARCH_`, `BUILD_`), the rig skill's text.
