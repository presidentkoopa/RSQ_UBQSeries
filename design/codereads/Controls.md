# Controls: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Controls/zscript/rsqct/`; engine files (`src/...`) are QuestZDoom 17.3.

## The short version, for the owner

**What it costs today.** In an ordinary game, next to nothing: under 0.3% of the game's logic time. This mod is a menu page, a button layout and a tutorial map. The tutorial is 2,748 lines of script, and it is polite: on every other map each of its doors answers "not my map" and leaves.

**What can still go:** those doors themselves. The tutorial listens on every map to every new thing, every hit, every event and every screen tic, only to say no.

1. **Let the tutorial exist only on its own map.** The engine can add a mod's handler for one map alone. Then the rest of the game never meets it.
2. **One small keeper** puts back the two Boss settings if a game was quit inside the tutorial. That part must stay on every map.

**Your calls:** none. Nothing here changes what you see.

## 1. What it does for the player

It puts your buttons on the controllers, with one row to go back to your own. It carries the one How To Play page for the whole series. And it has the tutorial: twenty rooms, each with a colored teacher, each door opened by making that room's move.

## 2. Features

`Controls/README.md:15-31` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | The layout, put on and taken off | howto.zs:1455-1900 | none in the menu; `RSQoopaControls.cfg` | |
| 2 | The first screens: controls, then the tutorial | howto.zs:1909-1988, trainask.zs | once each | "can't read shit when you ask about controls" |
| 3 | How To Play, five tabs, with the body figure and SHOW ME | howto.zs:1-1340, howto_data.zs | F1 or the menu | "use the god damn Doom marine" |
| 4 | One line at the first map | howto.zs:1990-2023 | once a game | "THINK OF SOMETHING" |
| 5 | The tutorial: rooms, teachers, locks | classes.zs, `Controls/maps/RSQCLASS.wad` | none | "give our colored monsters some instructive capacity" |
| 6 | A jump from any head height | lowjump.zs | always | "why can i not jump in your map that requires me to jump" |

## 3. Every setting

None has a menu row. They are the mod's own memory.

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqct_layout_asked` | user int | 0 | none | trainask.zs:35 (+1), howto.zs:1921 | - |
| `rsqct_own_controls` | nosave string | "" | none | howto.zs:1504 | - |
| `rsqct_on_ours` | nosave int | -1 | none | howto.zs:1510 | - |
| `rsqct_training_debug` | server noarchive bool | false | none | classes.zs:293 | - |
| `rsqct_train_asked` | user int | 0 | none | trainask.zs:13 | - |
| `rsqct_offer_gen` | user int | 0 | none | trainask.zs:29 | - |
| `rsqct_thrall_was` | nosave int | -1 | none | classes.zs:311 (+2) | - |
| `rsqct_lives_was` | nosave int | -1 | none | classes.zs:318 (+2) | - |

## 4. What others rely on

- **`RSQCT_HowToService`** (howto.zs:31-41): `howto.version` and `howto.menu`. Older builds of the series' mods carry an old How To Play page; they ask this and hand over.
- Gun Bonsai VR knows the tutorial by the name `RSQCT_`.

**What it asks of others:** nearly everybody, in the tutorial only. The list is on top of classes.zs (lines 34-49): Visual Rewards, Glow In The Dark, Monsters, Tactical Rig, Melee, SlowMo, Gun Cards, Miniboss, Score. Each missing answer only takes that touch away. **So a rebuild of any of those mods must keep the requests named there.**

It borrows settings of other mods inside the tutorial (Miniboss's lives and thrall health, World Tier, two Melee and Distance Grab rows) and puts them back on leaving (classes.zs:330-351).

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, every map | Is anyone jumping while low | lowjump.zs:14-38 | Fine: leaves at once |
| Every tic, every map | The tutorial: not my map | classes.zs:624-626 | Not there at all |
| Every new thing, every map | The tutorial: not my map, twice; and the map's name compared for each replaced thing | classes.zs:1830-1833, classes.zs:1851-1860 | Not there at all |
| Every hit, event, screen tic, every map | Not my map | classes.zs:1597-1599, classes.zs:2592-2594, classes.zs:1305-1307 | Not there at all |
| Each map's start | Two settings looked up by name | classes.zs:311-324 | The small keeper |
| Screen tics until both first questions are answered | Settings looked up by name | trainask.zs:24-54, howto.zs:1927-1940 | Fine: ends by itself |
| In the tutorial | Twenty teachers held, one room run | classes.zs:645-684 | Fine for a tutorial |

**What was measured:** nothing for this mod was found written down.

## 6. Against the engine

**Does it right**

- The layout is read from one file and written through the menu, the only place where the engine lets keys be bound.
- The player's own keys are saved the moment he leaves them, outside any savegame.
- The jump repair does what the engine's own jump would have done, only where the engine refused (lowjump.zs:1-11).

**What the engine offers and this does not use yet**

- A map may name its own handlers: `EventHandlers` in the map's block (`src/gamedata/g_mapinfo.cpp:1341`). The tutorial's handler is named for the whole game instead (`Controls/MAPINFO.txt:6`).

No tinted sprites here: this mod plays no part in the gray voxels, apart from what the other mods show in its rooms.

## 7. Faults found

None that costs time or that a player would meet. Two notes:

1. `rsqct_training_debug` is looked up by name each time it is asked (classes.zs:293), many times a tic in the tutorial. It could be read as it stands.
2. The structure lane did not touch this mod and never loaded it in a test (`design/STRUCTURE_LANE_HANDOFF_2026-12-21.md:36`).

## 8. How to rebuild it

Leave the page and the layout. Two steps:

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **`RSQCT_Classes` named in the map `RSQCLASS`, not for the whole game**; the two settings' keeper split off | Seven hooks gone from every ordinary map | Counted | None |
| 2 | **The debug setting read directly** | Tutorial only | Counted | None |

**Risks**

- On leaving, the tutorial restores a dozen things (classes.zs:330-351). They must still run when its handler goes with the map.
- Quit inside the Boss room, and the borrowed settings are in the config: the keeper must be there on the next map (classes.zs:310-324).
- A savegame made in the tutorial holds the handler by its class name. Keep the name.

**Start-up weight**

| | |
|---|---|
| Script lines | 6,140 |
| Classes | 30 |
| Pictures | 655 (4.6 MB), 620 of them the tutorial's walls and signs |
| Music | one song, 5.75 MB |
| Map | `RSQCLASS.wad`, 0.6 MB |
| Settings | 8, none in a menu |

**What a rebuild must not lose:** "My Own" gives back every key exactly; the first screen comes once for each layout; a room whose mod is missing is open; nobody can get stuck or die in the tutorial for good; the way out ends the game and goes to the title.

## 9. Not known, and the one test

- **The one test** after step 1: start the tutorial, quit inside the Boss room, load an ordinary map, and look at Miniboss's Lives in the menu.

## 10. Parked for 3.0 on REMA (online play)

Not for now. The tutorial is made for one player.
