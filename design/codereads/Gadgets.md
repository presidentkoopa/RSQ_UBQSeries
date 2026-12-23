# Gadgets: code read

Read at commit `04868d69c82d6f001b3a167bac147ccb7dfdf164` (branch `main`), 2026-12-23. Read only: nothing was built, run or changed. Files without a folder are in `Gadgets/zscript/rsqga/`. Engine lines are QuestZDoom 17.3 (emawind84/gzdoom at 9afc750).

Every cost below is **my estimate from reading the code, not a timing**. Where I could not tell, section 9 says so.

## The short version, for the owner

**What it is.** Eleven tools you hold, throw and put down: a sentry gun with four heads, a decoy, a shield, a teleporter and its red emergency remote, spring mines, a ball of razor mites, and a beacon that calls one marine. About 3,300 lines of its own script, plus the series' shared throw, menu and light code.

**What it costs today.**

- **Carried and not used: next to nothing.** Three small jobs run every tic whether you own a gadget or not (section 5, rows 1 to 4).
- **Each thing standing in the map: small.** The marine is the dearest, then a sentry with no target, then the decoy's sweep every two seconds.
- **The real weight is in what is drawn and loaded, not in the script.** Fifteen of its pictures are 2048 by 2048. Each is 16 MB on the video card and is unpacked the first time you see it, which can be mid-fight. The marine's rifle alone is 31,878 triangles in 14 pieces, and the pack carries two identical copies of it (7 MB each).

**The way to make it fast, with the same gadgets:**

1. **Shrink and preload the pictures.** A mite the size of your thumb wears the same 2048 picture as the sentry.
2. **One rifle file, and a lighter rifle.** Both marines point at one file; the rifle drops from 14 pieces to a few.
3. **Nothing runs while you own nothing.** The handler stops walking your pockets for a Beacon twice a tic; the two gate keepers stop when nothing of yours stands.
4. **The marine looks around less often when nobody is awake.**
5. **The sentry stops moving its head and yoke every tic once it stands, and its shells stop running a script each.**
6. **The decoy's sweep is spread over a few tics** so it is never one lump.
7. **One throw reader for the whole series.** Gadgets brought the eighth copy of the same hand sums; all eight run every tic.

**Your calls** (none of these is done; each will come to you as a card before I touch it):

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Shrink the gadget pictures (2048 to 1024 for the big ones, 512 for the small)? | Up to 15 times less to unpack at first sight; about 200 MB less on the video card | Up close in the hand a gadget is a little less sharp | Yes for the small ones; show you the sentry both ways first |
| 2 | Load the pictures of what you carry when a map starts? | No stutter the first time you pull one out | Map start a moment longer | Yes |
| 3 | A lighter rifle for the marine (re-made by the same tool, same look)? | About 30,000 fewer triangles and 10 fewer pieces drawn per eye whenever he is in view | Should be nothing at arm's length; the tool has to prove it | Yes |
| 4 | The marine looks for monsters every 8 tics, not 4, while he has no target? | Half of his dearest job | His first shot at a monster that just woke comes about a tenth of a second later | Yes |
| 5 | Sentry shells as sparks, not little models? | No script per shell (about 10 alive per firing sentry) | Brass specks instead of shaped shells | Your eye decides |
| 6 | One throw reader shared by all eight mods that throw? | Seven of eight copies of the same sums, every tic, for good | Nothing; each mod still works alone | Yes, as its own job: it touches eight mods |
| 7 | Close the hole where a shot of yours not fired by your own trigger stops at your own sentry or shield? | The rule "yours go through" holds always | Nothing else | Yes |

## 1. What it does for the player

Tools you carry like guns in slot 0 (or on the Wheel's ITEMS ring). Hold the trigger and a ghost of the tool stands where your hand points; let go and it is there. Mines, the decoy and the ball can be swung and thrown instead. Use on a thing takes it back. Monsters and maps leave them; the bar's register and the crane in RSQ Arcade Systems sell them.

## 2. Features

`Gadgets/README.md:5-33` has every row for the player.

| # | What | Where | Settings (default) |
|---|---|---|---|
| 1 | Each tool is a weapon and its own pickup | weapon.zs:16-113 | none |
| 2 | Ghost where the hand points, green or red | hand.zs:350-381, out.zs:105-119 | none |
| 3 | Throw by the hand's own motion | hand.zs:396-425, throw.zs (stamped) | none |
| 4 | Sentry: case opens, tripod, tracks, 250 health | sentry.zs:12-306 | none |
| 5 | Four heads: gun, missile, flame, shock; swapped by touch | sentry.zs:148-263, hand.zs:227-247, hand.zs:327-347 | none |
| 6 | Decoy: monsters within 1200 that see it go for it, 60 s | decoy.zs:4-120 | none |
| 7 | Shield: a curved wall for 35 s, theirs stop, yours pass | shield.zs:6-140 | none |
| 8 | Teleporter pad and the trigger that brings you to it | pad.zs:3-56 | none |
| 9 | Emergency teleporter: the killing hit sends you away with 25 health | weapon.zs:174-194, hand.zs:141-161 | none |
| 10 | Spring mine | mine.zs:3-38 | none |
| 11 | Swarmers: eight mites for six seconds, the ball comes back | swarm.zs:4-135 | none |
| 12 | Beacon: one marine, hand signs, heals from your kit, levels over 12 maps | companion.zs:18-1172 | Who Comes (the other one), His Kills Are Yours (on), Kills to Recharge (15), Hand Signs (on) |
| 13 | Your shots pass your own sentry, shield and marine | hand.zs:39-63, hand.zs:428-432 | none |
| 14 | Drops from monsters and beside map items | drops.zs:3-48 | Gadgets in Levels (on), Drop Chance (1.0), Start With One of Each (off) |
| 15 | Lights follow Glow In The Dark's Fake Lights switch | fakelight.zs (stamped) | (Glow In The Dark's) |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by |
|---|---|---|---|---|
| `rsqga_drops` | nosave bool | true | Gadgets in Levels | drops.zs:6 |
| `rsqga_drop_chance` | nosave float | 1.0 | Drop Chance (0 to 25) | drops.zs:7 |
| `rsqga_start` | nosave bool | false | Start With One of Each | hand.zs:115 |
| `rsqga_comp_body` | server int | 0 | Who Comes | companion.zs:55 |
| `rsqga_comp_credit` | server bool | true | His Kills Are Yours | companion.zs:179 |
| `rsqga_comp_kills` | server int | 15 | Kills to Recharge (1 to 50) | companion.zs:40 |
| `rsqga_comp_hands` | user bool | true | Hand Signs | companion.zs:1122 |

All seven are read. None is dead.

## 4. What others rely on

| Who | What they use | Where |
|---|---|---|
| Any mod | `RSQGA_Service`: "list", "name", "give", "count" | drops.zs:55-94 |
| RSQ Arcade Systems, the bar's register | "list" and "give"; prices by class name | ArcadeSystems/zscript/rsqas/bar.zs:1158-1204 |
| RSQ Arcade Systems, the crane | six class names, by name | ArcadeSystems/zscript/rsqas/claw.zs:101 |
| RSQ Arcade Systems, the bestiary | a kill by the sentry or the marine counts as yours because the player is the source of the hit | sentry.zs:166, companion.zs:760 |
| RSQ Wheel, ITEMS ring | any weapon whose class starts `RSQGA_`, and the service's "count" | Wheel/zscript/wheel/wr_q_items.zs:40, :107 |
| Gadgets asks RSQ VisualRewards | toasts "SAVED", "THE PAD IS BLOCKED" | hand.zs:30-37 |
| Gadgets asks RSQ Avatar | `rsqav_body`, to bring the marine you are not | companion.zs:59 |
| Gadgets asks RSQ Distance Grab | its grip keys, heard and not eaten | companion.zs:1103 |
| Gadgets reads the break room's map name | `RSQAR...`: the marine does not shoot there | companion.zs:363 |

Names a save or another mod holds: the twelve tool classes, the seven count classes, every `RSQGA_...Out`, `RSQGA_Companion`, `RSQGA_CompanionDG`, the four handlers, `RSQGA_Service`, and the events `rsqga_at`, `rsqga_v`, `rsqga_set`, `rsqga_throw`, `rsqga_act`, `rsqga_back`, `rsqga_head`, `rsqgacomp_grip`, `rsqgacomp_hold`, `rsqgacomp_touch`, `rsqgacomp_go`.

## 5. What runs when

**Always, even with no gadget anywhere:**

| # | What | How often | What it does | Size |
|---|---|---|---|---|
| 1 | `RSQGA_Handler.WorldTick` hand.zs:123 | every tic | eight player slots; both hands of yours checked for a tool | tiny |
| 2 | `RSQGA_CompanionHandler.WorldTick` companion.zs:1064 | every tic | walks your whole pocket list for a Beacon, twice (`Of` at :1068, `Him` at :1120) | small, and for nothing when you own no Beacon |
| 3 | `RSQGA_ThrowSampler.WorldTick` throw.zs:545 | every tic | reads both hands and does the throw sums: the series' eighth copy of the same sums on the same hands | small each, eight times over |
| 4 | Three `NetworkProcess` hooks hand.zs:164, companion.zs:1159, throw.zs:485 | every event of every mod | each cuts or compares the event's name | tiny each |
| 5 | `RSQGA_Drops.WorldThingDied` drops.zs:19, companion.zs:1078 | every monster death | a roll; the Beacon's charge (another pocket walk per player) | tiny |

**Once you have used one:**

| # | What | How often | What it does | Size |
|---|---|---|---|---|
| 6 | Two gate keepers hand.zs:428 | every tic, for the rest of the map, even when nothing of yours stands any more (hand.zs:50-51 makes them, nothing removes them) | each finds the handler and walks the list of your standing things | tiny |
| 7 | Each tool in your pockets | every tic | the engine's own item tick; the red remote checks your health (weapon.zs:182) | tiny |
| 8 | The tool in your hand, trigger held | every tic | one or two traces and one room check for the ghost (hand.zs:350) | small, only while aiming |

**Per thing standing in the map:**

| # | What | How often | What it does | Size |
|---|---|---|---|---|
| 9 | Marine `Tick` companion.zs:348 | every tic | a walking step with full engine movement, a door check, aim, and three body parts moved to their places | the dearest thing in the mod |
| 10 | Marine `Think` companion.zs:366 | every 4 tics | a sight line to you; **a search of everything within 950** for the three best targets and up to three sight lines (`Pick` :572, every think while he has no target); one to three traces for his place by you | medium |
| 11 | Sentry `Work` sentry.zs:89 | every tic | moves the yoke and the head to their place and looks up a picture name for the head, even standing still (sentry.zs:80-86) | small |
| 12 | Sentry search sentry.zs:102-109 | every 8 tics while it has no target | walks **everything within 1500 (1800 for missiles)**, corpses and items too, with a sight line to each nearer monster | medium in a full arena |
| 13 | Gun head firing sentry.zs:148 | every 4 tics | a trace, the gate opened and shut round it (two walks of the list), a tracer actor, a shell actor that runs its own script for 38 tics, blood or a puff, a sound | small per shot; about 10 shells alive per firing sentry |
| 14 | Flame head sentry.zs:184 | every 2 tics | a trace, a flame actor (about 8 alive), and every 6 tics a search within 250 | small |
| 15 | Decoy `Lure` decoy.zs:63 | every 70 tics | walks everything within 1200 and draws a sight line from each awake monster that is after you | **one lump every two seconds** |
| 16 | Shield shield.zs:19 | every tic | wall look; seven posts stand with no tick of their own (good) | tiny |
| 17 | Mine mine.zs:31 | every 8 tics | a search within 84 | tiny |
| 18 | Swarm ball and eight mites swarm.zs:50, :104 | every tic for about 7 s | each mite steers itself; the ball searches within 700 every 12 tics | small, short |
| 19 | Pad pad.zs:17 | every 9 tics | is there room on it | tiny |

**What is drawn:**

| What | Triangles | Pieces drawn (per eye) | Pictures |
|---|---|---|---|
| Marine, Slayer body | legs 6,485 + torso 6,067 + head 1,556 + arms 6,565 + **rifle 31,878** | about 19, of which the rifle is 14 | 1024 body, **2048 rifle** |
| Marine, Doomguy body | 1,102 + 849 + 169 + 5,889 + **rifle 31,878** | about 18 | 1024 by 768 body, 2048 rifle |
| Sentry, standing | base 10,032 + yoke 2,160 + head 9,106 (gun) | about 10 | 2048 sentry, 2048 case |
| Pad | 12,796 | 3 | 2048 |
| Mine (up to 8 out) | 9,262 each | 4 each | 2048 |
| Swarm ball; each of 8 mites | 10,776; 420 | 3; 1 | 2048; **2048 for a mite** |
| Ghost of the sentry while aiming | 19,506 | 1 | tiny |

Fifteen pictures are 2048 by 2048 (`beacon`, `case`, `companion_rifle`, `disc`, `mine`, `mite`, `pad`, `remote`, `sentry`, `sentry_flame`, `sentry_missile`, `sentry_shock`, `shield`, `swarmer`; 3 to 5.6 MB each as files, 16 MB each unpacked). The pack is 83 MB.

**Lights.** Four places make a light (decoy.zs:33, out.zs:136, pad.zs:12, shield.zs:35). With Glow In The Dark's Fake Lights off these are real dynamic lights: the pad's for as long as it lies there, the shield's for 35 seconds, the decoy's while it is lit, one per explosion.

## 6. Against the engine

| Fact | Where | What it means here |
|---|---|---|
| A tic runs the players first (their triggers fire here), then every mod's `WorldTick`, then every thinker in list order 32 to 127 | src/p_tick.cpp:168, :171, :173; src/playsim/dthinker.cpp:147 | The gate (hand.zs:39) is sound for your own trigger: your things can be shot only between list 70 and list 126, where monsters live |
| A thinker may sit in any list up to 127 | src/playsim/dthinker.cpp:805 | List 126 for the closing keeper is allowed |
| The engine tells mods about every hitscan before it is traced, and again after | src/playsim/p_map.cpp:4718, :5106 | The way to close fault 1: the gate can ask who is shooting |
| A trace that asks a script what to skip exists (`LineTracer`) | wadsrc/static/zscript/doombase.zs:307 | The sentry's and the marine's own shots can skip your things without switching every one of them off and on round each shot (sentry.zs:139-141, companion.zs:735-737) |
| Pictures and models are sent to the video card at map start only when Precache is on in the engine's settings, and only for things standing in the map then | src/rendering/hwrenderer/hw_precache.cpp:151-177, :269 | A gadget that drops mid-fight, or one you pull out for the first time, loads its 2048 picture at that moment |
| A model is one draw per piece per eye | (how models are drawn) | The rifle's 14 pieces cost more than its triangles do |
| A thing in a list below 32 never ticks | src/playsim/dthinker.cpp:147 | Known already; not used here |

## 7. Faults found

| # | Fault | Where | How bad |
|---|---|---|---|
| 1 | **"Your shots go through" has a hole.** The gate goes by the time in the tic, not by who shoots. A shot of yours fired while the monsters think (anything not on your own trigger that tic: another mod's turret or drone of yours, a delayed or chained shot, a friendly monster other than this marine) stops at your own sentry and shield posts. The marine and the sentry open the gate for their own shots; nothing else does | hand.zs:39-63 | Small today. Which of your guns do this, I do not know (section 9) |
| 2 | A damaged sentry is made whole for free: put a head on the bare floor while you carry a sentry, and the carried sentry's remembered health is thrown away | hand.zs:214, :218 | Small |
| 3 | That same move loses a head when your pockets are full of it: the old gun head is offered back and the answer is not read | hand.zs:214 | Small |
| 4 | Two sentries taken back at different health remember one number between them: the last one taken wins, the other comes back whole | hand.zs:82, weapon.zs:20 | Small |
| 5 | A decoy that is out when you leave a map comes back with its full 60 seconds | weapon.zs:77-82 | Small |
| 6 | A dead sentry's tripod still blocks monsters for the ten seconds it lies there | sentry.zs:300-304 | Small |
| 7 | The gate keepers are never removed | hand.zs:50-51 | Speed only |
| 8 | The marine asks "is this the break room" by cutting up the map's name, twice a tic | companion.zs:363, :678, :691 | Speed only |
| 9 | The sentry shoots monsters that are still asleep; the marine by design does not ("so he never gives you away") | out.zs:73, companion.zs:581 | A choice, not a slip: yours to make the same or leave |
| 10 | The two rifle files are the same file, byte for byte | models/rsqga/companion_slayer_rifle.md3, companion_doomguy_rifle.md3 | 7 MB of pack, and a second copy in memory when both bodies have been seen |
| 11 | The stamped throw code's list of throwers has no `RSQGA` in it, and one line asks for a setting by name where Grenade's copy uses the keeper | throw.zs:506, :415 | Harmless; belongs to the shared template |

## 8. How to rebuild it

Same gadgets, same feel, no number changed unless a row in "Your calls" says so.

**Step 1. Nothing runs while you own nothing.**
- The Beacon tells the handler when it enters and leaves your pockets; the handler keeps that pointer. `Of` and `Him` stop walking the pocket list (companion.zs:1051-1052, :1068, :1085, :1120).
- The gate keepers go when the list of your standing things is empty and come back with the next one (hand.zs:43-61).
- The three event hooks test the name once, as a name, not by cutting text.

**Step 2. The sentry.**
- Once it stands, the yoke and head are turned, not moved: no `SetOrigin` after `READY` (sentry.zs:72-87). The head's picture names are looked up once.
- Its own shot uses a trace that skips your things; the gate is not opened and shut round every shot.
- The search (sentry.zs:102-109) stays every 8 tics. Whether it shoots sleeping monsters is yours to say (section 7, row 9).
- Shells: your call 5.

**Step 3. The marine.**
- "Is this the break room" is asked once when he arrives.
- `Pick` runs every 8 tics while he has no target (your call 4); with a target it stays as it is.
- One rifle file for both bodies; a lighter rifle (your call 3). Both come from `tools/companion_bake.py`, never by hand.

**Step 4. The decoy.** `Lure` looks at a slice of its circle each tic over 8 tics. Same monsters, same answers, no lump.

**Step 5. Pictures.** Your calls 1 and 2. Smaller pictures come from `tools/gadgets.py`. Loading at map start: only for what you carry, so nothing is loaded for gadgets you do not have.

**Step 6. The gate's hole (your call 7).** The handler hears each hitscan before it is traced and opens the gate when the shooter is you or a friend, shuts it after. The two keepers stay for everything that is not a hitscan.

**Step 7. One throw reader for the series (your call 6).** Its own job: `tools/core/throw_template.zs` and the eight stamped copies. The first copy loaded does the sums; the others are told. Each mod still plays alone.

**What stays:** every class name, every setting, every event name, `RSQGA_Service` and its four asks, all art as it looks.

## 9. Not known, and the one test

1. **How long the first sight of a 2048 picture holds the frame on your PC, and whether Precache is on in your settings.** One run would tell: a new map, one gadget given, look at it, read the frame time.
2. **Which of your guns fire a hitscan that is not on your own trigger** (fault 1). A read of BD22 VR Reloaded's weapons would tell.
3. **Every size in section 5** is from reading. I have not timed one of them.
4. **Whether a smaller rifle and smaller pictures still look right in your hand.** Only your eye in the headset can say.

## 10. Parked for 3.0 on REMA (online play)

- The ghost is a real thing in the map on one machine only (hand.zs:250, :371).
- The grips are kept in the handler for this machine's player only (companion.zs:1045, :1164).
- The hands are read on the console player's machine and sent as events, the series' way (hand.zs:9-10).

## By the way: RSQ Arcade Systems on a played map

Read only to know what it is (14,640 lines; the break room, the route of five maps, the bar, pool, air hockey, the crane, the arena, the radio, the bestiary, the memory card, the tally and the staff roll). Almost all of it runs only in the break room. Three things run during a fight:

| What | Where | How often |
|---|---|---|
| The bestiary: every monster is listed when it spawns; up to 24 are looked over and up to 4 sight lines drawn each tic until each has been "met" | ArcadeSystems/zscript/rsqas/bestiary.zs:242-275 | every tic, on every map, route or not |
| The route's stats: your steps, turns, jumps, hits given and taken | ArcadeSystems/zscript/rsqas/stats.zs:197-330 | every tic and every hit, on route maps only |
| The continue screen's trail of where you walked | ArcadeSystems/zscript/rsqas/continue.zs:186-203 | every 4 tics, on route maps only |

It has had no code read of its own. Say the word and it gets one in this same form.
