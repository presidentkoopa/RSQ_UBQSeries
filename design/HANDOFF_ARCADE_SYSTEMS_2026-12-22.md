# Handoff: RSQ Arcade Systems (2026-12-22, 17:30)

For the next lane. This is the whole mod as it stands: what he asked for, what was built, how it works inside, what he threw out, how to test it,
and what is left. The blow-by-blow history is `HANDOFF_ARCADE_SYSTEMS_2026-12-21.md` (its top half runs oldest to newest).

**Contents:** 1 Where it is · 2 His rulings · 3 A route, start to finish · 4 The break room, piece by piece · 5 The screens · 6 How it is stored ·
7 Art and maps: what makes what · 8 Words · 9 With other mods · 10 Art that failed · 11 Traps · 12 The rig · 13 What is proven and what is not ·
14 What is left · 15 The two days · 16 First message for the new lane

## 00. THE STATE ON 2026-12-23, 14:00. It wins over everything below

Seven pieces were built side by side and merged: poker (`poker.zs`), rooms and window (`lounge.zs`, `window.zs`; `tools/arcade/room_lounge.py`, `highway.py`), gold machines
(`gunkiosk.zs`, `gadgetmachine.zs`, `tierswitch.zs`), dressing (`smoke.zs`, `fan.zs`, `order.zs`, `chatter.zs`, `dark.zs`), games (`bowling.zs`, `skiball.zs`), save slots and
posters (`slots.zs`, `poster.zs`, `routemap.zs`), the hallway fight (`ambush.zs`). **All load together** with Score, Gun Bonsai VR, Miniboss, Monsters, Gadgets, Avatar, Glow In
The Dark. None has been run in a map: map launches need his yes. Pool has been run, shot for shot.

- **NO GENERATED AUDIO, EVER** (owner 2026-12-24 16:21: "no generated audio in the fucking mod you didiot i've said this"). Every sound file of ours is a cut of a real recording: `tools/arcade/real_sounds.py`. Never write a tone, a noise or an echo.
- **2026-12-24 14:30, THE BATHROOMS: BUILT, compiled, not run.** OTEX and the Forge (his 14:07: "toss it", "otex and the fortge", of a first pair with tiles of my own painting; it is gone). Rooms, stalls, counters, the two mirrors (line special 182): `tools/arcade/room_bath.py`, `TEXTURES.bath`. Furniture: `forge/bath.py` (runs here, 5 minutes for all; Forge2's own tap, lamp, lever, hinge, towels). Script `bath.zs`; sounds `real_sounds.py`. Colors (his 14:26: "a little more color", "tasteful neaon", "recolor those terxtures"): `bath_paint.py` recolors the OTEX, `forge/bath.py neon` lays the tubes. After `forge/bath.py into` run `bath_paint.py` again: it colors the doors and the seats. **NEW ROOMS USE OTEX, NEW PROPS THE FORGE.** The room's map is made with `python3 tools/arcade/mkroom.py /home/claude/otex/x` when it names new OTEX. The violet hall's outer edge is x -144: nothing may touch it. **THE KEYBOARD HE POINTS AT:** `keyroom.zs`; with a headset the title's PASSWORD goes there (a cell of the room's own map), without one to the old page.
  **SKINS ARE NOT OURS** (his 13:26: "if the avatar has a button to change skins it isn't your fuckin concern"). **PICTURES: say which are drawings and which are the game, every time** (his 13:21: "what else have you lied to me about").
- **2026-12-24 13:20. HIS RULE, 13:12: "i don't know what you're loading the engine for if it fukin compiles it's good let fucking go". NO MORE ENGINE RUNS BY ITSELF: a clean load, then push. He looks.**
- **2026-12-24 13:20, THE HALLS TURN: BUILT.** `hallframes.py` (models, MODELDEF.halls), `mkroom.py tube()`, `halls.zs`. The walk stands on a floor that is not drawn (Sector_Set3DFloor, alpha 0, sector tag 30 as a second id); its edge is `blockeverything`. Hidden hall and violet hall have the wider walk. THE KEYBOARD: `pass.zs RSQAS_KeyMenu` (title's PASSWORD and NAME); no hand pointer exists in this engine's menus.
  THE TICKET: his 13:07 floating claw buttons, paddles and puck were his pack of 12-23 12:11; fixed since 35d393905 (12-24 08:22), measured again.
- **2026-12-24 11:30, PASSWORDS (his 09:59 to 10:43): BUILT, run on the rig.** `pass.zs`: 18 letters = name, score / 10, seed, maps' mark, maps beaten, color. The friend begins at map 1 of the same seed (his 10:14). `RSQAS_PassToy` the board in the room, `RSQAS_Rival` the one to beat (`rsqas_rival`), `RSQAS_NameMenu` the three letters, `RSQAS_PassShot` the picture.
  THE CLIPBOARD CANNOT BE HAD on 17.3: no script may write to it. The `screenshot` command may only be run by an engine `SafeCommand` row, from a real press, after its yes/no box. `ONLY=1 onerun/run.sh` tries all of this in two minutes.
  Staff roll: a line of STAFFROLL.txt that begins with `=` has a row to itself.
- **2026-12-24 10:10, ALL OF IT RUN IN ONE LAUNCH: 90 passed, 0 failed.** `tools/arcade/onerun/run.sh <out>` (needs his yes; about 12 minutes; doom2.wad; made up hands): title, board check, menus, every machine and game, six windows, a board of five, a fall and a continue, the hallway fight, the turquoise hall, tally, ranking, staff roll, GAME OVER, a save on a map and one in the room. It replaces every "NOT RUN IN A MAP" and "NOT RUN AT THE TITLE" below for 12-24. Not proven by it: how a thing feels, sound, a Quest's speed, the PC's hand path.
  Found and fixed by it: hockey out of reach behind its own table (and pool), the kiosk, the tally standing behind him in VR (`RSQAS_Handler.TurnHim`: only a teleport turns a headset), THANKS FOR PLAYING! off its place, the board check's red and blue, the window's sky washed out (the rails' light, `window.zs`).
  Next pass, his 09:30: THE SKI BALL ROOM'S WALLS. With him now: passwords with name and score, harsher continues; after that the operator switchboard (end of LOUNGE_IDEAS).
- **2026-12-24 08:35, THE BOARD CHECK: BUILT, loads clean, NOT RUN AT THE TITLE.** `boardcheck.zs`, run by `mainmenu.zs` Ticker between the dots and the splash; it replaced the CHECK SUM page. To see it without the game: `tools/arcade/boardcheck_view.py out.gif -1 <wads>` (reads colors and names of textures out of boardcheck.zs; keep the two in step). How long it takes with hundreds of big UDMF maps is not known.
- **2026-12-24 08:33 to 08:37, THE WINDOW and THANKS FOR PLAYING!: BUILT, loads clean, NOT RUN IN A MAP.** `window.zs`: twelve looks by `run.board % 4`. WEATHER IS NEVER MADE HERE ("do not generate weather get it from RSQ Environment"): `Environment/zscript/rsenv/weather.zs Scene()` gives it, asked by service. The city, its fires, the bowl for Environment's skies and the hall's words: `tools/arcade/boards.py`. To see a look without the game: `EMPTY=1 [ROW=0..4] room.py view out.png "(1490,235,62,8,4,100)" <0..11>`.
- **2026-12-24 08:25 "longer routes first": BUILT, in the pack with Miniboss, loads clean, NOT RUN IN A MAP.** A route is a chain of boards (`run.zs`: `board`, `tint`, `top`, state NEXT; top comment there). `handler.zs` BeginBuild draws a board from one long line of all maps; Take/Swallow/Finish; Paint sets the monsters' color (Miniboss service `rank.step`, `rank.hold`). `halls.zs` Turn() lights the south hall turquoise (art: `hallart.py` palette A, RQXHA*). Password 11 letters. ROWS stays 5. The sums (draw, card, password, colors) were tried outside the game: `tools/arcade/route_sim.py`. With under 40 maps loaded, the second board shares some maps with the first. NEXT, his pick: the car stage or the tunnel.
- **2026-12-24 08:17, built and in the pack, loads clean, not run in a map:** props seated (BARROOM.md top), the tombstone heavenly, the question ball calls for him, a beat of nothing in the halls' dark before the Special Stage chance. Next, decided in outline: longer routes (a chain of boards; a soft turquoise hallway ends a run), the car stage, the tunnel stage: end of LOUNGE_IDEAS.
- **2026-12-24 07:24, HIS PLAN IS BUILT** (top of `BARROOM.md`), and the serious fixes are IN `main` and in the pack (ALL_FIXES_JOINED.diff is history now). Also: the tombstone breathes (stone.zs Breathe), QUIT on the title, the episode and skill lists in the title's look (mainmenu.zs RSQAS_ListPage, MENUDEF ForceList). Built, map proved (`room.py check`), scripts load clean. **No map and no menu was run: he has not seen it in the game.** Next: route length (LOUNGE_IDEAS, 07:24), tickets redeemed at the bar (his idea, 07:02), monster tiers by how far along the route.
- **2026-12-24 06:00, (older) PAUSED: "lets pause here once you report".** State:
  - **The fixes for the serious bugs are all written, joined and load-checked together (exit 0), NOT INSTALLED**: they wait for his report on playing the room. One file: `design/arcade_systems/CODE_READ_2026-12-24/fixes/ALL_FIXES_JOINED.diff` (`git apply` on 83f9e04f8; ArcadeSystems and GunBonsaiOffhandVR have not changed since). Reports: `fix_fix*.md` beside it. None has been run in a map.
  - Of the README's 17: 1 to 14 and 17 are in. **15** (Corruption Cards) is a separate diff for his own pack, not compiled. **16** (hockey paddle) needs his word. ARENA-X4 and the claw's legendaries need his word too.
  - Nothing of it is in `main`'s code or in `pk3/`. The packs he has are the ones of 2026-12-23.
  - **Renders to his PC: DROPPED by him at 05:59** (the sweep had taken in 2,000 raw test frames). 250 files are in `E:\DOOMWork\RSQRenders`. Send no more.
  - **The item world** (going inside your gun): `design/arcade_systems/ITEM_WORLD_DESIGN.md`. Design only.
  - Still held, his order of 02:35, after the room is discussed: the same code read for the rest of the series (not weapon sets, not Tactical Rig), a README from scratch for each mod as it is read, the voxel car Special Stage on paper ("tell them to enjoy themselves").
  - Waiting on him: his report on playing the room (`map RSQAR00`); drinks in the hallway fight or after it; could he reach the hockey paddle; the claw's legendaries (three questions in `fixes/fix_fixgold.md`).
- **The code read is done: `design/arcade_systems/CODE_READ_2026-12-24/README.md`.** To be discussed with him. After that talk (02:35): the same read for the rest of the series, a README from scratch for each mod, and the voxel car stage on paper.
- **2026-12-24 02:18: "make notes but build nothing until my report on existing work".** The hallway events are named **Special Stage**; he brings an arcade font for it. Notes: end of LOUNGE_IDEAS_2026-12-23.md.
- **15:31: "we are done developing this room for now."** Nothing more is built in the break room, bar, lounge or bowling room until he says so. His ideas for later: end of `design/arcade_systems/LOUNGE_IDEAS_2026-12-23.md`.
- Added 14:27 to 15:45: `pets.zs`, `cheer.zs`, `dance.zs`, `beats.zs`, `stuck.zs`, `clutter.zs`, the walls (`tools/arcade/forge/lanewall.py`, `shaders/rsqas/lanewall.fp`). To see a room without a game: `WAD=<doom2.wad> tools/arcade/roomview/room.py view`.
- He wants pictures of what was built, not only packs. Quick way in for him: console, `map RSQAR00`.
- Known and left: `radio.zs` Volume() repeats the whole room song, but the song loops from 12.47 s, so the radio's meters and the halls' light drift off the music after the first pass.
- Neon with faces on it was thrown out ("there is an obvious ai quality to that stuff"): plain shapes only.
- Packs that go together: ArcadeSystems, Miniboss, Gadgets, GunBonsaiVR, GlowInTheDark (its source is `lab/fx_lab/experimental/gitd_experimental/`).
- `toys.zs` MORE lists every toy; `RSQAS_OrderToy` must come after the machines it looks up. `shut`, `taken` and `Mark()` are in `RSQAS_Toy`: never declare them again in a toy.
- Every number of the rooms: end of `design/arcade_systems/BARROOM.md`. Pictures: `design/arcade_systems/renders/lounge_built_2026-12-23/`.
- Look at first in the engine: speed at the window, haze, how dark the walls are, loudness of talk and fans, throw strength (`Holds()` in bowling.zs 1.6, skiball.zs 1.7).
- **His to say, not decided:** the name of the options row now called "Random Hallways" (he did not pick it) and how often; what is past the road, where the neon goes, how high up;
  whether free Respec and the starting gadgets stay off on a route, and the wording; prices; the poker cards' ranks. Which of Forge2's 36 pieces he wants (`f2_a.jpg`, `f2_b.jpg`, `f2_neon.jpg` in the renders).
- Not done: the patched Corruption Cards in the hallway fight. Do NOT just add RSQAMB to its early return: everybody there would be invulnerable (CODE_READ ARENA-3 has the right way).
- He wants to be asked before anything is named, worded or added.

---

## 0. Since this was written (2026-12-22, 23:50). It wins over what is below

**His orders of 22:53 to 23:33, and what was done.** He then forbade all launching and testing (23:33), and cleared compiling only (23:43): everything marked NOT RUN compiles without errors on QuestZDoom 17.3, alone and with the UAC rifle, and has not been played.

| What | Where | State |
|---|---|---|
| RADIO and ARCADE ROUTE off the title, STAFF ROLL on it | `mainmenu.zs`, `rollmenu.zs` | ran on the rig |
| The menu opened over a game could not be left: B and the menu button close it, the boot page never comes over a game | `mainmenu.zs` | ran on the rig |
| The raised stand is gone, the floor is flat | `mkroom.py`, `memcard.zs` | ran on the rig |
| His marine picture, breathing | `tools/arcade/title_marine.py`, `graphics/rsqas/title/` | the still ran; the breathing NOT RUN |
| DOOM ARCADE, version under it, TOTAL MAPS, CREDITS 01, RS DOOM SERIES 20XX, the sky faded out above his hips | `mainmenu.zs` | NOT RUN |
| Map packs' maps first; the games' own only fill in; boss maps last; `MapList` sorted by name (old seeds give other routes) | `handler.zs` IsStock, Rank, Draw | NOT RUN |
| Punching bag, crane, air hockey, gun bench, drinks machine, cabinet, couch | `toys.zs`, `tools/arcade/props.py` | NOT RUN |
| Password | `pass.zs` | NOT RUN |

- The bench asks a gun's own pack about attachments through `ForgeBenchService` (`places`, `on`, `next`: top of `RSQAS_BenchToy`). The UAC rifle pack he sent was given
  one; Forge 2's kit (`forge2/kit/items.zs`) still needs the same few lines so that every set it makes has it.
- **The weapon sets are off limits** (23:50: "don't fuick with the weapon sets they're all going in the trash"). No finishes, no attachments, no bench work for them.
- He plays it himself and does not want to be told what is untested over and over. Say it once.

---


## 0b. THE BREAK ROOM, BAR AND ARENA (2026-12-23, 00:00 to 02:30). It wins over everything about furniture below

His words: forge it from photographs, DOOM ARCADE neon, years of dirt; a bar, chairs, a register; LUCKY CLAW; a bestiary; bets on two monsters; real air hockey with two
monsters at it; neon glassware; plants, couches, tables, lamps; a big half-octagon arena off the bar with a crowd up into the dark; pool with a cue the monsters hold;
people who come back (three imps in shifts, the drunk). The shared layout, his words beside the numbers: `design/arcade_systems/BARROOM.md`.

**All three mods load clean on QuestZDoom 17.3** (2026-12-23 02:46: scripts compile, alone and beside RSQ Score and RSQ Monsters). **None of it has been run in a map.**

| What | Script (`ArcadeSystems/zscript/rsqas/`) | Models, art, sounds (`tools/arcade/`) |
|---|---|---|
| Air hockey | `hockey.zs` | `forge/airhockey.py`, `forge/neon.py` (the livery) |
| LUCKY CLAW | `claw.zs` | `forge/crane.py` |
| The bar, drinks, bartender, shop | `bar.zs` | `forge/bar.py`, `forge/bar_print.py`, `bar_art.py` |
| Lounge, jukebox, table game | `lounge.zs` (the list at its top moves things) | `forge/lounge.py`, `forge/lounge_print.py` |
| Pool | `pool.zs` | `forge/lounge.py` pool, poolkit; `lounge_print.py` kit |
| The arena, bets, screens, camera souls | `arena.zs` | `room_arena.py`, `arena_art.py`, `rectmap.py` P() |
| Who is here tonight | `cast.zs` | |
| Bestiary | `bestiary.zs` | `bestiary_art.py` |
| Sounds, ambience | `ambience.zs`, `SNDINFO.room` | `real_sounds.py` |

- **Forging:** shapes and bakes run in his Blender through the bridge (`forge/pc.py`: put it at `scripts\hk_forge.py`, the rest in `work\forge\f2_hk`), then here: `print`, `age`
  (`grime.py`), `into`, `glow.py` (light maps, `GLDEFS.neon`), `modeldef.py`. Stills: `roomshot.py`, `shots.py`, `show.py`. His pictures go to `Desktop\break_room_renders`.
- **The shaders** (`shaders/rsqas/`): `neon.fp` (tubes hum and stutter, veins climb, light spills), `drink.fp`, `well.fp` (the table with no bottom), `tablegame.fp`.
- `tools/arcade/props.py` still makes the drinks machine, the old cabinet, the gun bench and the pads out of boxes. He hates boxes; he will build arcade cabinets later.
- **Words:** the board says RETURNING CHAMP and CHALLENGER (his, 02:29); everything a player reads is in WORDS.txt.
- **RSQ Gadgets** (`Gadgets/`, new): eleven tools and the Beacon's marine with his UAC rifle. **RSQ Wheel**: an items ring (`wr_items`).

## 0c. THE HIDDEN PATH, CONTINUES, THE HAPPY CARD (2026-12-23, 06:48 to 07:40). Built and load-checked, NOT RUN IN A MAP
His words are in `zscript/rsqas/secret.zs`'s head. What is there:
- **The question ball** left of where he starts, when the last map was left with every secret found or by its secret exit (line special 244; a script's own secret exit is not seen). Slapped: FOUND ALL SECRETS!
  or SECRET EXIT FOUND!, and the whole wall between the two halls sinks with its three boards (sector tag 11). Behind it the rainbow hall (tag 10), his dead lying into it. No bodies in the room itself.
- **The path:** three maps out of every secret map loaded (`RSQAS_Handler.SecretMaps`), by the route's seed, different packs first; a hidden map's own secret exit adds one. It is a detour: the route waits.
  Falling there costs nothing and ends it. Secret maps no longer come up on ordinary routes. A finished route's last map gives no ball.
- **Continues:** one to begin with; the CONTINUE screen shows them as small stones, and the title's CREDITS counts them (07:33); none left: straight to GAME OVER. Going on takes him to the break room, before his stone, with the same two maps on offer and two of Score's life boxes to pick up.
- **The tombstone** (`stone.zs`, (-130, -128)): 1000 gold, doubling each time on a route. RULE (07:11, "you inveting things isn't an option"): nothing in it is drawn for it: Graveyard's straight stone in voxels (`stone_vox.py`; he turned the flat, leaning one down) and its gold, Visual Rewards' arrival beam,
  the life box's light, the two Avatar marines posed (`pose_avatar.py Avatar <out> low dg`). The question ball is the loaded game's own megasphere under a shader. RULE (07:27, "who asked you to add your own tcouhes?"): build what he asked for; an extra is asked first.
- **The demo** (`mainmenu.zs`): the title left alone for 30 seconds shows the ranking for 10, then the staff roll, then the menu again. Any press ends it and does nothing else.
- **The title** (`title.zs`, 09:02): its song is put back within a tic whatever a music mod starts. The menu waits 4 tics before it comes back by itself: put up at once, it stood over every new game begun from the title and paused it (and Corruption Cards never dealt).
- **Many mapsets at once** (`names.zs`, `tools/arcade/own_names.py`, 2026-12-24 16:01): ask `RSQAS_Names.Counts(map)`, never `MapExists` alone, when you list maps. His own two packs (RSQ_Map_Names, 600 MB, on his PC only) lack Lexicon, RAMP2023 and Dragon Sector: over 400 MB, the bridge cannot carry them. `RSQAS_Guests` keeps the music mods quiet in our rooms.
- **Corruption Cards for release:** `tools/arcade/corruption_cards_patch.sh`. Its `ccards_disable` cannot be used from outside: a server setting lands some tics late, and the map after the room then dealt no cards.
- **Corruption Cards** (his own patched pack, not in this repo): `CCards_Game.WorldLoaded` returns, right after `global = CCards_Global.Get()`, on a map whose name begins RSQAR. Never ship a CCARDS lump of ours: any second one turns off its Daily mode and the unlocked daily decks.
- **The staff roll waits for the release** (09:25: "i don't want to add crerators and make a new stafgf rol  until relase"). The film of it with breathing monsters: `tools/arcade/cutup/rollfilm.py`.
- **Nobody stands in the green and red tunnels** (09:25). The dead lie in the purple and the rainbow one only.
- **HIS HANDS STAY ON WHAT THEY HOLD** (RAN on the rig 12-23 12:00 with his Vanilla 0.99.6 Body Test 2: paddle, claw stick, cue with both hands; the knob is taken, its turning not proved; the glass, the coasters and a headset not): `toys.zs` `RSQAS_ToyHands.Hold(hand, pose, at, there)` asks RSQ Avatar's `RSQ_HandHold` service every tic and stands a marker where
  the controller would be. On the paddle, the claw's stick, both hands of the cue, the ball in hand, the radio's knobs, a glass; the palm open by the claw's buttons and the coasters. Only where an avatar
  answers (Avatar's branch `avatar-armlayer-vanilla-not-tested`, his Vanilla Body Test 2; not the packs on main). `RSQAS_HandsFull` puts that hand's gun away: not drawn, frozen, does not fire.
- **THE GUN HAND'S GRIP IS NEVER TOLD TO A SCRIPT** with QuestZDoom's default (`vr_secondary_button_mappings` on: it is a shift key). So on a thing it could take, the TRIGGER takes hold and does not fire
  (`handboard.zs` RSQAS_Grips). `Ready()` only ever says yes, for two tics: a no wiped another machine's yes.
- **NEVER A SOLID STENCIL.** A sprite in STYLE_Stencil (or TranslucentStencil at alpha 1) leaves the engine's flat fill on: every solid sprite and model drawn after it is white (betting board, map board, radio, 12-23).
  Use TranslucentStencil at 0.99. RSQ Monsters (RS_Solid.zs) and Visual Rewards fixed 12-23; Grenade and Miniboss too.
- **Pool shots are tested with `tools/arcade/handtest/pool.sh`:** a toy put first in the room's list sets the hands every tic (the rig draws this room about four times a second, too few to judge a stroke). `Strike()` is his stick in three dimensions; `Launch()` the monsters'.
- **A layer's state needs a CustomInventory** (`RSQAS_HandsFull`): as a plain Inventory it stopped the game.
- The test: `tools/arcade/handtest/` (go.sh; the rig draws this room slowly, so a hand is some tics old: stand still before reading one).
- **THE ENGINE'S HAND ANGLES ARE NOT AN ACTOR'S** (hw_openxrdevice.cpp 590): the way a hand points is `AttackAngle + 90`, and `AttackPitch` is plus UP. Every machine here read them raw until 12-23 10:04: palms and
  fingertips a hand's length to the right, a one-handed cue pointing sideways. Fixed in toys, memcard, handboard, radio. The palm is now 1.5 units ahead of the controller, not 4.
- **The memory card's face** always grins.
- `run.zs`: an eighth part on the card. Old cards still load.
- Pictures without the game: `tools/arcade/roomview/view.py`.
- Talked about, not built: attachments as the crane's best prize (when his new weapon sets are there), healthkits and armor in it, a grenade seller among the bar's regulars, a video poker machine (his, 12-23 09:28: "oh man for later: a video poker machine!").
- **What he wants of the hands** (09:28): as in Vanilla Doom VR, "when we rack the pistol, our hand rides the slide": the drawn hand stays ON the paddle, the stick, the cue, the knob while it is held.

## 1. Where it is

| | |
|---|---|
| Source | `ArcadeSystems/` on **`main`** |
| Pack | `pk3/RSQ_ArcadeSystems.pk3` (15 MB), same as the source on 2026-12-22 17:08 |
| Player's readme and pictures | `ArcadeSystems/README.md`, `ArcadeSystems/renders/` |
| Art and map makers | `tools/arcade/` |
| Tests | `TestRig/arcade/` (driver mods), `TestRig/arcade/tools/` (scripts), the rig itself `tools/rig/HANDBOOK_test_rig.md` |
| Notes | `design/ARCADE_LOOK.md` (the look), `design/BREAK_ROOM_TO_3.0.md` (a plan, not approved), `design/SPRITE_CUTUP.md` (another session's sprite animator) |

- Runs on **stock QuestZDoom 17.3** (ZScript 4.14). **No engine work in this lane.** What a mod can and cannot do is in the repo
  `presidentkoopa/RSQ_EngineSurvey`; look there before guessing.
- Needs no other mod. Works beside the rest of the series.
- The old branches `arcade-systems` and `arcade-staff-roll` were merged and deleted. Work from `main`.
- **He plays it** (2026-12-22 22:38). Never tell him it is untested in a headset. "Works" below means what was checked on the rig.

## 2. His rulings

### The look
- **The neon hallway is the theme. Settled** (12:56: "it's fucking upsetting you can't just settle on a theme. that was the whole point of this lane").
  New things are made of what the hallways are made of: OTEX steel with neon painted in, honeycomb floor, posts and beams with a tube down each,
  cut-corner rings, real depth into dark, Doom's own figures, one slow swell of light. One color to a place: green, red, violet.
- **The holograms are the bar for quality** ("FUCK YES THIS IS WHAT I AM TALKIN ABOUT! YEAH!").
- **The purple hallway stays exactly as it is** (13:12: "KEEP IT").
- **No casino.** No number walls, gold slabs, reward showers, rainbow letters, confetti, spinning or bouncing letters ("this is not a casino game").
- Nothing flashes. No camera shake. The camera is never moved for him. No torches.
- Never copy one screen from another game ("you saw one screen from Mystara ... and stole it").
- Fire is never drawn by script. It is RSQ Score's PSX flames ("where are you getting that godawful art?").

### Words
- **Almost none.** On the radio only the stations' names (13:24, 13:25). No titles over things, no hint lines, no slogans, no jargon.
- A word a player reads needs his own message or pick behind it. Section 8.
- QUEST is off everything a player reads. The title says RADIANT SILVERGUN, VER 2.83. American spelling. "Miniboss" and "Big Boss".

### The game
- The route is opt-in. A mapset played straight must be untouched.
- Do not change gold, XP, Rank or monster behavior.
- Two motion controllers, for every feature. A way without a headset too.
- **What hangs in the room must do something for him in the game.** The guns-in-the-hallway idea failed that ("WHAT DOES THAT DO FOR ME IN GAME").
- Miniboss's own Big Boss arrival card stays. Ours was tried and is off. No store in the break room for now. No rank-fire mechanic.
- Never remove something he has seen without his word for it.
- The title always shows our Avatar, whatever is loaded.

### Working with him
- Few plain words. No invented names for things ("what the hell uis a hall? what is a window!?"). Say "the purple hallway behind you", not a code name.
- Do the thing, show it running, say what is untested. Do not hand him lists of choices. Do not stop and wait when he is angry.
- **When he sends a picture as the answer, build that picture.** The radio's first look was mine; he said "NO THE FUCK IT IS NOT" and sent his render 32.
  Built to it, it stayed. Other renders are first drafts: a direction, not a spec, and their words are not his.
- One job at a time, finished. Not a patch a minute.
- "if it is proven in rig it is ernough for m, i've got 30 projects going and i can't test them all". He is not the tester.
- **Never start subagents or background workers without asking first**: how many, what each does, the rough cost, and wait for a yes.
- Commit and push always, without asking. Finished and rig-tested goes to `main`; unfinished goes to a branch and says so.
- Never write to `__CurrentRotationDONOTDELETE`. `E:\DOOMWork` is read-only. Deliver files in the chat.
- Stay out of the public repo: anything from his Radiant Silvergun Treasure disc, the Smash TV voices, the Shining Force song, his private RS_Avatar repo.

## 3. A route, start to finish

1. **Start:** ARCADE ROUTE on the title, or New Game > Arcade Route. Episode `RSQAR00`, which is the break room.
2. **The route is built** in the room (`handler.zs` `BeginBuild`, `BuildStep`): every loaded map is listed (`MapList`; not ours, not `RSQCLASS`,
   not `TITLEMAP`), 60 are drawn by the seed, 3 are read a tic from their own lumps, 15 are kept and **sorted by total monster health**. They sit in a
   triangle of rows 1, 2, 3, 4, 5. After each map he takes the left (same column) or the right (column + 1), so right is always harder.
   A short list is used round and round. The same seed and the same maps in the same load order give the same route.
3. **He picks** by walking into a hallway's dark (y 560), or by slapping a map on the route map. `Go()` writes the card and changes level.
4. **On the map** `Enter()` checks that the card names this very map. Only then are `NextMap` and `NextSecretMap` pointed at the room. Every kind of
   exit leads there (measured). Teleport_NewMap goes where the map says; such maps are rare.
5. **The room is 13 maps**, `RSQAR00` to `RSQAR12`, one per cluster number. He goes to the copy in the leaving map's own cluster, because crossing clusters
   shows Doom's story text.
6. **He falls:** CONTINUE. Fire and the map restarts, a continue is counted. At zero, GAME OVER, the run is thrown away, the title.
7. **He wins five:** totals, ranking, staff roll, title.

Pistol Start (option): on, every map starts with a pistol and full health. Off, he keeps what he carries. New Route (option) or `netevent rsqas_new`
throws the route away.

## 4. The break room, piece by piece

The room is x -448 to 448, y -256 to 256. He starts at (0, -128) on a stand 48 high, looking north into the pit. North is +y. All pieces are actors placed
by script; nothing is a line special and nothing can hurt him.

### Holograms (`hologram.zs`, built by `roomart.zs`)
Both maps on offer stand in the pit (floor -40) as glowing wireframes: left green, right orange; the first stage has one, large, gold. Monsters are yellow
lights, items blue-white, "?" on secrets, keys on stalks, START and EXIT. `RSQAS_MapData` reads THINGS, LINEDEFS, SIDEDEFS, VERTEXES and SECTORS, or
UDMF text, without loading the map. Lines are snapped to a grid that widens until the count fits (300 walls a map, 460 for the single one); each wall is one
additive WALLSPRITE. Settled pieces are taken off the tick list (`Rest`).

### Boards (`roomart.zs`, `handler.zs`)
Beside each hallway: a tape with the map's name and author, its plan in lines, MONSTERS / ITEMS / SECRETS. The map's own monsters stand in the hallway's mouth.
Monsters and items are counted by Doom's own editor numbers, so a mod's brand new monsters are not in the count. **Still in the old look.**

### Hallways (`halls.zs`, `hallart.py`, `mkroom.py`)
Green (sector tag 5), red (tag 6), purple (tag 9, south wall, behind the stand). Bays of 96 units. The neon is painted into the textures, so they glow without
any other mod. `halls.zs` hangs a frame of light on the mouth and seven ribs and runs a slow swell down each hall. With our own song playing, the swell follows
the song (`Beat()` in `radio.zs`). It runs last (`SetOrder(30000)`) so its color wins over Glow In The Dark's. **Do not change the halls' `lightlevel` in
play:** Glow In The Dark samples it and rebuilds its look.

### The purple hallway (`fallen.zs`)
Everything he killed on the last map lies in it, in the picture and tier color each died in, up to 180 bodies over 640 units. Coming from a map he is turned to
face it. `Take()` runs as a map is left; `Lay()` puts them down; `Again()` after a loaded save.

### Radio (`radio.zs`, `radio_art.py`), right wall, x 444, y -16
- **Stations** are the loaded files that bring **two or more songs and no maps**, plus OG MAP MUSIC. Found by walking every lump 5,000 a tic, grouped by
  `Wads.GetLumpContainer`. A song is anything in `music/`, a known music ending, or `D_*`, `SONGnnn`, `SOCH_*`. Files named `RSQ_` are skipped.
- A file whose name holds SYNTHDOOM, YAMAHA or SOUNDSCAPE gets that place, name and monster from his picture (COSMIC HORROR for the last). OG MAP MUSIC is
  fourth. Everything else is shown by its file name, cut at 36 letters. Four cards, then six, then they scroll with the knob. No limit.
- Touch a station: a random song of it, at once. Again: another. Right knob: grip and turn, 32 degrees a station. Left knob: volume.
  Without a headset: look from within 100 units and press USE.
- On a route map `Sing()` asks for the picked song every tic for the first 175 tics (5 seconds), because music mods start their own. After that it lets go, so a
  mod that changes songs later wins. The room does the same for its own song until he touches the radio, so **our song is always first**.
- The first map plays the song he picked; later maps draw another from the same station.
- **The wave and meter follow our own song only.** A script cannot hear music. `zscript/rsqas/RSQASRM.txt` is our song's loudness, one digit per 3 tics, measured
  beforehand by `radio_art.py`. Change the song and that must be made again. For other mods the wave is only a moving wave.
- Limits: two files with the same name share a pick; a music mod that also holds a map is not a station.

### Route map (`handboard.zs`, `routemap.zs`), left wall, x -444, y -16
- Near: the map leans out to the hand. Touched: it stands alone in the pit as the big hologram for 20 seconds. **Slapped** (over 1.5 units a tic into the board),
  one of the two on offer: he goes.
- Won maps show time and kills. Doom's face climbs the board, as hurt as he is. A pink line is his fastest finished route.
- **Gripped and pulled:** a map still ahead comes off and another of about its strength takes its place, as often as he likes.
- **Punched** (over 2.1) anywhere but on a map: it breaks into forty pieces and a new route comes in; the current one is gone.
- He picked these five out of seven drawings. He turned down "the worst monster on each map" and "a face where he died".

### Memory card (`memcard.zs`), on the stand at (64, -92)
Slapped (over 1.25 units a tic) it spins, says ouch, and saves in a **new** numbered slot: `MEMORY CARD 01  STAGE 2/5  SEED 001221`. A slow hand only pushes it.
The save is asked for on the tic of the slap and done from an interface event. Without a headset: walk into it. Its sounds are Doom's own standing in; he said he
would find some (`SNDINFO.txt`: `rsqas/cardslap`, `rsqas/cardouch`, `rsqas/cardsaved`).

### Music
`music/RSQASRM.ogg`: Machine Center, Phantasy Star IV, looped inside the file (LOOP_START, LOOP_END). `music/RSQASMNU.ogg`: Long Distance, for the title and the
staff roll. Both supplied by him.

## 5. The screens

| Screen | File | What it does | Look |
|---|---|---|---|
| Title | `mainmenu.zs`, `title.zs` | Replaces the main menu over our own `TITLEMAP`. Rows: GAME START, ARCADE ROUTE, TRAINING ROOM (only with RSQ Controls), MEMORY CARD (the load screen), RADIO (dim, does nothing), RANKING, OPTION. Laid out on 800 x 900, because the menu panel in the headset is taller than wide. A boot page shows once a session | he settled it |
| Stage card | `stagecard.zs` | Two tapes, STAGE n, the map's name and author, counts. 4 seconds, in the world ahead of him | old |
| CONTINUE | `continue.zs`, `fallmap.zs` | 9 to 0, one a second, in a ring of fire closing in. The map he fell on tilted up at him with the way he walked, what got him in red, the route tree. White as the ring comes through (he liked that) | old, but he said yes to it |
| GAME OVER | `gameover.zs`, `stats.zs` | GAME OVER rises to the top, three panels: his counts, the monster that killed him in its tier's picture and shader, his score with three letters for the ranking | old |
| Totals, ranking | `tally.zs` | Counts up, then the best five | old |
| Staff roll | `staffroll.zs`, `STAFFROLL.txt` | 113 names, monsters march in, are shot, and rise at the end. About two minutes, any button ends it | his "visual style" |

**The counter** (`stats.zs`) keeps 22 counts over a whole route, every try included. Six always show; `Pick()` adds the five furthest over what is usual for the
time played. **He picked and wrote the names himself. No other name goes on screen without him.**

GAME OVER details worth knowing: the use button restarts a map for a fallen player, so it is held off while GAME OVER stands; fire was made to continue. A run
that ended early goes on the ranking as 3/5.

## 6. How it is stored

All are `nosave` cvars: kept in the config, not in savegames. Each has **one** file that reads and writes it.

| Cvar | Owner | Format |
|---|---|---|
| `rsqas_card` | `run.zs` | `1\|seed\|row\|col\|state\|15 maps,\|kills,tics,continues,score,lastKills,lastTics,lastScore,way,lastAll,tics:kills:all/...` State: 0 choosing, 1 playing, 2 left by an exit, 3 finished |
| `rsqas_rank` | `run.zs` | `NAME,score,seed,goal;` five of them. Goal is minus for a run that ended early |
| `rsqas_best` | `run.zs` | `columns\|tics at each map's end` |
| `rsqas_stats` | `stats.zs` | 22 numbers, commas |
| `rsqas_fallen` | `fallen.zs` | `picture:sx:sy:flip:alpha:count,` |
| `rsqas_radio` | `radio.zs` | `file\|song\|1 while not yet heard on a map`. `*` is the maps' own music |
| `rsqas_radiovol` | `radio.zs` | 0 to 1 |
| `rsqas_name` | `gameover.zs` | his last three letters |
| `rsqas_seed`, `rsqas_pistolstart` | options | server cvars |

**Saves.** On a loaded save this engine calls `WorldLoaded` on **static** handlers only. `RSQAS_Loaded` (end of `handler.zs`) then puts the saved run back on the
card and re-lays every piece: room, card, hallways, fallen, radio. **Anything new in the room must be added there** or it is gone after a load.

**A death and an exit both go through `WorldUnloaded`.** It marks the map as left (state 2). If the map loads again, `Enter()` puts it back to playing. Only the room
counts it as won.

## 7. Art and maps: what makes what

| Run | Makes |
|---|---|
| `mkroom.py [OTEX]` | `maps/RSQAR00-12.wad`. **Never edit the maps by hand.** Room geometry, the pit, the three hallways, sector tags. `MKNORTH=1` puts the purple hallway in the north wall for the rig's camera |
| `hallart.py [OTEX]` | `graphics/rsqas/hall/`, `TEXTURES.halls`: the neon painted into OTEX. `neon()`, `lum()` and the palettes are what new neon things should reuse |
| `radio_art.py [OTEX]` | `graphics/rsqas/radio/`, the song's loudness table |
| `gen_art.py` | Letters (`RQC?nnn` chunky, `RQT*` thin), hologram pieces (`RQH*`), shards, continue art, copies of the flames (`RQPF*`) |
| `gameover_art.py`, `memcard.py`, `staffroll.py` | GAME OVER's panels, the card's model and skin, the staff roll's monsters |
| `mktitle.py`, `pose_avatar.py` | The title map; the marine, posed once from `Avatar/`'s pieces into `models/rsqas/marine.md3` and `marinelow.md3` |
| `rectmap.py`, `mapkit.py` | Map builders used by the two above |
| `modelshot.py` | A lit picture of any MD3, without the game |
| `words.py` | The word lock |

OTEX 1.1 is not in the repo whole. He attached it in the first session; the tools look in `/home/claude/otex` or take its folder as the argument. Ask him for it again.
Changed OTEX textures must carry new names (its terms).

**Helpers to reuse:** `RSQAS_Page` in `fallmap.zs` (a flat page in the world: `Flat`, `Text`, `Stroke`, `Sheet`), `RSQAS_CardGlyph` (one picture standing in the
world), `RSQAS_Grips` (either grip button, taken from other mods only while a hand is on something of ours), `RSQAS_Look.Of(state, tier)` (a monster's picture in
its tier color), `RSQAS_Plan` (a map as thin lines on a page), `Feel()` in `radio.zs` (the shortest example of reading both hands).

**Hands:** main hand `mo.AttackPos / AttackAngle / AttackPitch`, off hand `mo.OffhandPos / ...`, valid when `mo.OverrideAttackPosDir` is set. Speeds are measured against
his feet so walking is not a punch.

## 8. Words

`build.sh` runs `tools/arcade/words.py` first and **will not build** if any string that looks like words is not in `design/arcade_systems/WORDS.txt`. A line there is the
word, a tab, and his message quoted. **Do not add a word without one.** Many older words are marked there as Claude's, not his; he has never been asked about most of
them. The staff roll is checked too: each name must stand in the credits file its line gives.

The check reads other mods' credits, so it needs the whole repo checked out.

## 9. With other mods

| Mod | What happens |
|---|---|
| Glow In The Dark, Environment | Light the room; weather over the title |
| Score | Its running total is the score (`RS_ScoreService`). Without it the score is kills |
| Monsters, tier packs | The purple hallway and GAME OVER use their tier pictures and shaders |
| Miniboss | Nothing needed. This lane once changed Miniboss's source for map counts and for our own Big Boss card; neither is used now and those changes were left out of `main` |
| Controls | Adds TRAINING ROOM to the title. Its first-launch question comes up over the room on a fresh config |
| Distance Grab | Grip keys are read from its settings when it is loaded |
| Music mods | Radio stations |
| Avatar | The title carries its own copy of older Avatar pieces. `main` has since fixed the Avatar's arms and added a second marine; **the title was not updated** |

`design/ARCADE_BRAIN.md`: Visual Rewards owns scenes and music. The radio keeps out of its way after a map's first five seconds.

## 10. Art that failed

He rejected all of the following. None of it is in the mod. **Do not bring any of it back.**

| When | What | What he said |
|---|---|---|
| 12-21 | Title backdrop, violet to orange | "uninspired synthwave shit" |
| 12-21 | Our Big Boss card in place of Miniboss's | "i liked our older one better" |
| 12-22 | First ring of fire, flames drawn by script | "that ring looks like shit" |
| 12-22 | Memory card's first fanfare | "looks like a casino game" |
| 12-22 | TOUCH TO SEE, SLAP TO GO | "what kind of jargon slop" |
| 12-22 | Four stat walls: bars, a heap of bodies, a gun bench, a stage | "this is not a casino game, look at all this worthless slop" |
| 12-22 | Group portrait of the killed | "stole it for your bullshit end of level screen" |
| 12-22 | The radio's first look | "NO THE FUCK IT IS NOT" |
| 12-22 | A neon picture of a cracked helmet, for GAME OVER | "pure slop. toss it" |

What the ones he kept have in common: real things standing in the room, lit and moving, made of the hallway's parts. What failed was flat pictures I invented.

**The Doom marine.** At 16:48 he pointed out that I had been avoiding drawing him, and that this was why the end-of-level art had no hero. True, and I had not told
him. I will not draw id's marine in any style, and I turned down a neon version of the Doom cover (16:50). Showing the Avatar model already in the mod is fine: that is
the title. If art of him comes up again, say this in the first answer.

The last thing offered: he sends a picture he likes and we put it in the game. He has not answered that.

## 11. Traps

**ZScript**
- Names ignore case: a member `loud` and a method `Loud` clash; a local `eye` hides a const `EYE`.
- Cannot be names here: `out`, `map`, `in`, `until`, `dot`, `long`, `each`, `play`, and `Name` as a method.
- `Func(...).z` does not compile. Put the vector in a variable.
- `String.Length()` is unsigned. A `Map` declared inside a loop keeps its contents between passes.
- `Wads.GetContainerName` takes the container's number, not the lump's.

**Drawing**
- Canvas textures stay black in VR. Nothing here uses them.
- RenderStyle Stencil makes sprites drawn after it stencils too. Not used.
- A half see-through picture on a Translucent actor is cut hard at half. Fades are strips of thin sheets.
- An actor on `TNT1` is dropped before drawing: pieces use a real sprite and set `picnum`.
- Heights are drawn 1.2 times taller than widths (`level.pixelstretch`). Round things need their height divided by it.
- Big flat sprites sort by one corner. A line model must stand about 3 units before a sprite it is drawn over.
- A turning piece must have its middle on the turning axis (grAb), or it sinks into its neighbor between tics.

**Music**
- `S_ChangeMusic("*")` is the map's own song. The same song asked again goes on playing, so it can be asked every tic. `SetMusicVolume` is forgotten at a level change.
- When two packs use the same song name only the last loaded can be reached.

**Repo**
- Large: `git clone --depth 1` was about 3 minutes and 7 GB. Never run `git ls-tree -l` on a partial clone; it fetches every file one by one.
- Other sessions push to `main` all day. Fetch and merge before pushing. Never force.
- In the last build of all mods, Environment's pack differed from its source by two sky files, and Texture Lights' source no longer runs alone. Both were already so
  and are other lanes' business: leave those packs alone.

## 12. The rig

`TestRig/arcade/tools/README.md` lists the scripts. They have fixed paths to one cloud machine; put things there again or change them.

- Needs his `doom2.wad` (he attached it) and `tools/rig/bin`.
- The base command, from `shots.sh`: `./qz -iwad doom2.wad -file <absolute paths> -nosound +logfile x.log <extra>` with `EGL_PLATFORM=surfaceless
  LIBGL_ALWAYS_SOFTWARE=1 QZ_RES=900 QZ_DUMP_EVERY=6 QZ_DUMP_DIR=...`
- **Straight into the break room at stage 2:**
  `+set rsqas_card "1|1221|1|0|0|MAP02,MAP03,MAP15,MAP29,MAP27,MAP05,MAP04,MAP08,MAP01,MAP10,MAP11,MAP12,MAP13,MAP14,MAP16|0,0,0,0,0,0,0,0" +map RSQAR05`
- The title: start with no `+map`.
- A cvar on the command line cannot start with `-` or hold a `;`.
- The driver (`TestRig/arcade/driver`): `rsqast_picks LRLRL` walks a whole route, `rsqast_die`, `rsqast_at x,y,angle` puts him somewhere (m for minus),
  `rsqast_card` and `rsqast_swing` slap the card, `rsqast_tile*` works the route map. `TestRig/arcade/fall` walks and dies.
- **The camera only looks north.** Picture other walls by moving the piece in a copy of the mod.
- **No sound.** Music is proven by printing `musplaying.name`.
- It has two made-up hands that act every tic. Turn them off in the copy when a test moves a hand itself, or both fight.
- Do not build the pack while a rig run is loading it: the run starts without the mod and looks like a bug.
- What is on the HUD is not in its pictures.

**Before every push:** a whole route of five picks to the staff roll; MAP01 to MAP06 straight with nothing changed; a save in the room loaded in a fresh config; no
"Script error" or "VM execution" in the log.

**Build:** `sh ArcadeSystems/build.sh`, move the pack into `pk3/`. Or `python3 tools/build_all.py ArcadeSystems`.

## 13. What is proven and what is not

**On the rig:** whole routes with and without other mods; every kind of exit; straight mapsets untouched; death, count, GAME OVER, title; the ranking; the staff
roll; saves and loads in the room; the route map's touch, slap, rip and punch with made-up hands; 17 slaps of the card giving 17 saves; the purple hallway with 64
bodies in 28 looks; the radio's touch, both knobs, next maps, a music mod that starts its own songs, seven stand-in mods at once; the room together with 11 other
series packs, no errors.

**Not proven, by anyone:**
- Sizes, reach, how thin lines look, the frame rate on a Quest: he plays it, but his findings are not written down here. A two-map room is about 2,000 pieces. If it is slow, the plans on the boards go first
  (the holograms show the same maps), but that is his call.
- How hard a real arm must swing. `FAST` and `PUNCH` in `memcard.zs` and `handboard.zs` are guesses.
- **The real SynthDoom, Yamaha and Cosmic Horror files.** Only stand-ins with matching names were used.
- Any sound at all.
- Where CONTINUE stands for a real head after death (the engine drops the eye to 6 units).
- A save made in the middle of a route map. RELOADS and LIQUID TENSION EXPERIMENT in the counter. The no-headset ways to use things.
- Net games: the room and the hallways are there, but the radio, route map, memory card, counter, the bodies in the purple hallway and CONTINUE switch
  themselves off.
- Saves from an older break room do not load, because the map changed.

## 14. What is left

None of this is ordered. Do not start any of it on your own; ask which, in one short question.

1. **The old-looking screens in the neon hallway look:** GAME OVER, totals, ranking, stage card, the two boards by the hallways. The biggest gap in the mod.
2. **RADIO on the title** does nothing. The radio now exists, so it could open it.
3. **Passwords** (11:10: "if i gave you my password you could load my run or my seed or my loadout?"). Worked out in `HANDOFF_ARCADE_LOOK_2026-12-22.md` Part 3. Sort
   `MapList` by name first, or two players with another load order get different routes.
4. **A weapon bench** (09:09: "a fun interface in the break room where you could better examine your weapons?"). `RSQGB_Service` gives any gun's level, XP and upgrades.
5. (Monsters that breathe in the two hallways ahead: out, 12-23 09:25, nobody stands there.)
6. The title's marine from the newest Avatar.
7. Sounds for the memory card and the route map.
8. The words marked as Claude's in `WORDS.txt`, and the staff roll's twenty work labels.
9. Later, on his own engine: the break room as an online lobby, `design/BREAK_ROOM_TO_3.0.md`. After step 1 of that plan he said "none of it for now".

`HANDOFF_ARCADE_LOOK_2026-12-22.md` Parts 1 and 2 are **out of date**: that art was made and rejected.

## 15. The two days

| When | What |
|---|---|
| 12-21, day | Research, probes, his design answers. INSERT COIN rejected as a name |
| 12-21, 16:00 to 21:00 | Route, first room, room in OTEX, title with the Avatar, boot page, stage card, first CONTINUE |
| 12-21, 21:00 to 23:00 | Big Boss card tried and taken off; boards with map counts; totals and ranking |
| 12-22, 00:00 to 01:30 | **Holograms**, CONTINUE rebuilt, ring of fire, route map |
| 12-22, 02:00 to 04:00 | Memory card, then slap to save |
| 12-22, 07:00 to 08:40 | Route map on the wall, the word lock, rip and punch |
| 12-22, 09:00 to 10:45 | **Neon hallways**, menu song, counter, GAME OVER in three panels, staff roll |
| 12-22, 11:00 to 13:00 | End-of-level art: everything rejected. Theme settled. Purple hallway |
| 12-22, 13:13 to 13:35 | **Radio** |
| 12-22, 13:37 to 14:12 | Readme, pictures, onto `main`, pack in `pk3/` |
| 12-22, 16:48 to 16:55 | The marine question, the helmet picture, tossed |

## 16. First message for the new lane

> Read design/HANDOFF_ARCADE_SYSTEMS_2026-12-22.md in presidentkoopa/RSQ_UBQSeries, all of it, and take over RSQ Arcade Systems from main. The look is the
> neon hallway. Few words on screen, few words to me. Tell me in one line what you'll do first, then do it.
