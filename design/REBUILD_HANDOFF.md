# Handoff: the rebuild lane

Written by the structure lane, 2026-12-21, for the agent that rebuilds the RSQ mods. A prompt to paste into a new session is at the end.

## 1. The job in one paragraph

Rebuild the RSQ mods one at a time, from their code read reports and the engine survey, so that they run as fast as QuestZDoom 17.3 allows in VR and start
sooner, with **every feature, every setting's name and the look unchanged**. The owner, 2026-12-21: "long term the plan is to re-write each one of these mods
according to our findings here and our engine survey". The reading is done. You build. One mod, whole, tested and played by him, before the next.

**What it is for: Maps of Chaos in the headset at a steady 72 frames a second (13.9 ms a frame), 60 at the very least.**

## 2. Before you start

- Repos `presidentkoopa/RSQ_UBQSeries` and `presidentkoopa/RSQ_BrutalDoom_Reloaded`. **Work on the branch `structure-lane` in both**, not `main`: it is `main` plus
  faster scripts in nearly every mod. Before each mod, fetch and merge `main`: other lanes push to it all day.
- Read, in this order:
  1. `design/ENGINE_COST_RULEBOOK.md`: what costs what here, measured.
  2. `design/STRUCTURE_LANE_HANDOFF_2026-12-21.md`, section 0: where the builds stand and what went wrong in the headset.
  3. `WHO_OWNS_WHAT.md`: which mod does which job. No mod may need another.
  4. `design/codereads/<Mod>.md` for the mod in hand: **the blueprint.** Its section 2 is the promise to keep, section 3 the settings, section 4 what other mods
     rely on, section 8 the steps in order of gain, section 9 what is not known.
  5. The surveys it names, in `presidentkoopa/RSQ_EngineSurvey`, `QZD_17.3/surveys`. Where the engine's source and the survey differ, the source wins.
- The reports were read at commit `ce4990fd7`. The code has moved since: line numbers may be off by a little, and a fault may be fixed. Check before you act.
- The weapon sets are another lane's (`design/codereads/NEXT.md`). Leave them.

## 3. Where the time goes, and what that means for the order

His PC, a fight at headset size, the game's own settings: about **17 ms a frame**. The two "fast settings" that brought it to 11 **freeze the menus in VR** and
are off for good. QuestZDoom is not changed (his hard line). So the mods are the only thing left to work on, and three facts decide what is worth doing:

1. **Processor time and graphics time add up here.** With `gl_pipeline_depth` 0 the processor waits for the graphics card every frame. Anything saved on either
   side comes off the frame.
2. **Script time is paid on every frame, not only on the frames with a game step.** With `r_ticstability` on, a frame without a step waits as long as the last step
   took (`d_net.cpp:1845-1860`). In a fight the step was 2.9 ms, 2.5 of it scripts, over all mods. That is about the most all script work together can give back.
3. **Most of the processor's time is drawing** (88% with the fast settings on): models and voxels 23%, sprites 19%, the HUD's flat pictures 9%. A rebuild that only
   makes scripts shorter misses this. **Count what your mod draws**: surfaces of its models (each drawn once an eye), objects alive, HUD pieces.

The lighting is about 4 of the 11 ms measured with a frozen fight, on the graphics card. It is the largest single thing any one mod costs.

## 4. The order

**A. First, once, across the series: small, safe, seen by nobody** (each report marks these; no mod has to be rebuilt for them)

| Step | Report | What it gives |
|---|---|---|
| Code and settings with no user taken out: the Rig's throw tracker, `Ghost.Avail` every tic, the ShieldSaw's body mount, Grapple's air spike, FX Lab's heat and gold, Beacons, the Quest halves | each, sections 7 and 8 | a little time every tic, less to load |
| Saber: four of six picture sets are never shown (6,720 of 10,312 sprite files) | QuestSaber | shorter start; sprite frames back (the engine has room for 65,535 in the whole load order) |
| Tier art: one line a picture where there are two (19,080 lines) | MonsterRecolour, step 1 | shorter start |
| Settings a saved game puts back over his menu choice (`server` kind) made `nosave` | Distance Grab, Ballistics, Droplets, FX Lab Guns, Monsters' looks, Texture Lights, Environment's voices | his choices stay; cheaper to read. **His values go back to their defaults once: do all of them in one build, and tell him** |
| READMEs whose defaults are wrong | section 7 of about sixteen reports | players told the truth |

**B. The gray voxels: one question, fourteen mods.** A sprite drawn with a stencil or shaded style seems to leave its flat fill on for voxels drawn after it, and turns
them gray. **Likely, not seen by the readers.** Settle it before touching any of them: one fight with Monsters' Hit Flash off and one with VisualRewards' bar flash off,
in his headset or in a picture from the rig. If it holds, one shared way of drawing a flash or a ring in its own colors is made once and used by Miniboss, Melee, Distance
Grab, Monsters, VisualRewards, ShieldSaw, Saber, LaserSight, Grenade, Ballistics, FlashFlare, Wheel, FX Lab Hits and Score's wrist card.

**C. The lighting's cheap half**: steps 1 and 5 of `TextureLights_GlowInTheDark.md` (one "what is on" word; paint on change). Provable to the last pixel with the tools in
section 6. Count milliseconds, not texture reads: the structure lane cut a quarter of the reads and no gain showed.

**D. Then whole mods, one at a time**

| # | Mod | Why here |
|---|---|---|
| 1 | **Tactical Rig** | the dearest scripts of all, and nearly as dear standing still as in a fight. The pilot: what you learn here is the pattern for the rest |
| 2 | **Miniboss** | a walk over every object 17 times a second; a dozen jobs that run with no fight on |
| 3 | **Melee and Distance Grab together** | both read the same hands every tic, many times over. One hands record serves both, *stamped* into each, never required |
| 4 | **Score, then Monsters and VisualRewards** | two items on every monster, each called every tic; the bits a death throws |
| 5 | **Texture Lights + Glow In The Dark**, the real rebuild (steps 2 and 3) | the largest and the riskiest: the look he loves. Not before the method is proven on others |
| 6 | **SlowMo** | things out of sight sit out: slow motion may then cost less than full speed |
| 7 | **Gun Cards, LaserSight** | start-up: 9,584 and 7,416 voxel files |
| 8 | Gun Bonsai VR, Optimization, Wheel, ShieldSaw, Grenade, Whip, FlashFlare | by their reports |
| - | Droplets, Ballistics, Environment, Controls, PlayLog, Graveyard, Grapple | in good shape: only their small steps |

Expect little from any one mod in the frame rate: a perfect Tactical Rig returns about 3.4% of play time. **Tell him so before you begin, and do not promise frames.** If after the
first two whole mods nothing shows in his headset, stop and ask him whether to go on, or to turn to what is drawn.

## 5. What only the owner can decide

The reports hold 74 "your calls", each with advice. Do not ask them one by one. **Ask what the next piece of work needs, a few at a time, with the advice first.**

Decided already (2026-12-21):
- Cheaper smoke and sparks where the picture and fade match: "anything cheaper is good" (Tactical Rig, B).
- The flare holster's new place for older settings, only if theirs is still the old default (Tactical Rig, E).
- Online play is not in scope until 3.0 on REMA. Section 10 of each report keeps what was found.

Ask before part A, together:
1. May everything that cannot be reached or switched on be deleted (it stays in the history)? The lists: Tactical Rig 7.3 to 7.5, ShieldSaw 1, Grapple 3, Whip 3, Melee 1 and 2, Texture Lights 1, 3, 4
   and 5, Miniboss 3, Optimization 2, Ballistics 1, Quest Saber 1. *Advice: yes; ask separately about Slappers Only's gloves and Door Numbers.*
2. May the settings named above go back to their defaults once, all in the same build? *Advice: yes.*

Known and open: Gun Bonsai's XP bar flash fades at the wrong speed (`RSQGB_BarLife.Tint`: two arguments hide two constants); fixing it changes what is seen. And he said on 12-21 that he
hates a room heating up in a fight: ask whether Explosions (`rsqne_blast`) should be off by default. E1M2's walls losing their glow was reported the same day and never found.

## 6. How to rebuild one mod

1. **Read** its report whole, then its code. Write down which steps you will do and which you leave, and what could go wrong. Ask him the calls this mod needs.
2. **Take the safe steps first**, each its own commit, each tested. Then the real change.
3. **Keep old and new side by side.** Load the old mod's answer beside the new one and compare every tic of a scripted fight; print every difference. Nothing else has proven a
   rebuild here. `tools/costrig/bagcheck.py` and `slcheck/` are two small examples. For pictures: `run1..5.py` and `twin.sh DIFF=1` (shaders), `sltour` and `tourcmp.py` (37 places of a map,
   old packs against new).
4. **Go through the report's feature list** with the new build, number by number, and write beside each how it was checked, or that it was not.
5. **Test on the rig, in one batch:** the full load order; the mod alone; the mod with each neighbor its report's section 4 names; five maps' fights; a new map; a death; a save and a load; a save
   made with the old pack.
6. **Time it on his PC**: old and new in turn, **three launches each**, SteamVR closed, the PC free. One build's launches differ by up to 2 ms: a single launch proves nothing.
7. **Give it to him to play.** Nothing is done until he has worn the headset with it. Ask him to open every menu.
8. Only then: README, tooltips, `CHANGELOG.md`, the report's own list of what was done, and the next mod.

**Tools.** `tools/costrig/` is the test rig's scripts (`cyc.sh` full order, `alone.sh`, `check.txt` + `slcheck`, `fight.txt`, `samp.c` with `vsamp.py`, `step.py`, `whofinds.py`, `ab.py` for "who costs what").
They expect a rig folder with the Linux engine: `tools/rig/economy/README.md` and `tools/rig/HANDBOOK_test_rig.md` say how to make one. `tools/costrig/pc/` runs on his PC through the bridge: `sl_batch.py` queues
launches, `sl_final.py` delivers, `sl_stop.py` stops your own batch.

**Patterns that already work here**: a mod's settings by bare name, other mods' through its keeper (`tools/barecv.py`, `tools/cvkeep/`); helpers that take a `Name`, never a `String` (`tools/namearg.py`);
HUD places worked out once a tic; what the player carries remembered (`bag.zs`: two copies, Brutal Doom VR's and Distance Grab's, kept alike by hand); resting things put to sleep (Optimization); marks and drops as data, not
objects (Droplets, the best built mod for speed).

## 7. What went wrong before, so that it need not again

- **The structure lane's best gain broke the game in the headset.** It was measured on the PC, never worn, and recommended. The menus froze. *A number from the PC is not a test of VR.*
- **It reported a cost from single launches and had to take it back.**
- **It counted texture reads and announced savings; the frame did not follow.** Count milliseconds.
- **The economy lane and the structure lane built the same three packs on the same day** and the owner had two of each file. One folder, one copy: section 8.
- **A converter turned menu labels into names** and could have changed their capitals. Look at every line a tool changes.

## 8. Rules

- **QuestZDoom is not changed**: "we cannot change QZD. hard line." Findings for the engine go into the REMA list (structure lane handoff, section 6).
- **Nothing is ever written into `__CurrentRotationDONOTDELETE`.** Deliver to `Desktop\RSQTEST`, **one copy of each file**, replacing the one there. Keep the pack you replace in
  `work\structlane\before_<mod>`, so that he can go back.
- No mod requires another. Shared code is stamped into each.
- Settings keep their names. Services, tokens, class names other mods look for, and network events keep theirs (section 4 of each report).
- **A change he could see is shown to him first, before and after, and ships as an option with today's look as the default.** No darkness that takes light from the player in a boss fight. His skies
  are only recolored.
- Generated files are never edited by hand (`.fp` shaders, tables): change the tool and run it. `GlowInTheDark/` is not that mod's source: `lab/fx_lab/experimental/gitd_experimental/` is.
- Never load `RSQ_Controls.pk3` on a test rig. Tests are silent, hidden and in batches, and not while he plays.
- Commit and push when he asks. No helper agents without asking him first: how many, for what, roughly how much usage.
- He is not a programmer. Plain words, what it means for his game first, one question at a time, at the end. American spelling in everything a player reads.

## 9. The prompt to paste

> You are the rebuild lane for my RSQ mods (QuestZDoom 17.3, PC VR). In `presidentkoopa/RSQ_UBQSeries`, check out the branch `structure-lane` and read `design/REBUILD_HANDOFF.md` whole, then what its section 2
> lists. The code reads are done; you build. Start with part A of section 4 (the small, safe steps across the series). Before you change anything, ask me the two questions in section 5, and tell me in
> plain words what you will do first and what I will notice. After part A, stop and let me play it in the headset. Then the gray voxel test, then Tactical Rig, whole, before any other mod. Every feature,
> setting and the look stay as they are. No engine changes. Deliver to `Desktop\RSQTEST`, one copy of each file. Never write into my rotation folder. Commit and push only when I ask. No helper agents
> without asking me.
