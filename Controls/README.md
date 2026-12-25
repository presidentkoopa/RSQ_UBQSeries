<p align="center"><img src="../design/readme_art/mods/controls_title.gif" alt="RSQ Controls"></p>

# RSQ Controls

One set of buttons for the whole series. It offers its layout the first time you load it, left or right handed, and saves your own buttons first, so you can switch back whenever you like. Press **F1** at any time for How To Play: every button, every move your hands make, and only for the mods you have loaded.

New here? Play the **Tutorial**. You start with your own body, then walk through gates into the rooms you want, in any order. Each room teaches one thing, and each has a SKIP button.

**[Download RSQ_Controls.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Controls.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/controls/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [Limits](#limits)
7. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/controls/overview.gif" alt="Overview" height="44">

The series' buttons and its How To Play. RSQ_Controls.pk3 is the pk3 that sets the buttons: it offers
**RSQoopaControls**, the owner's controller layout, once when it first loads, and any time from Radiant Silvergun
Options, where the same row switches back to **your own controls** (saved the moment you switched away from them).
It also carries the series' one How To Play page, "HOW TO RIP AND TEAR": core moves only, five tabs (CONTROLS,
BODY, HANDS, ARCADE, TUTORIAL), and the **Tutorial**: your own body first, your companion second, then a lobby
with six gates, RIP, GUNS, HANDS, POWERS, GEAR and THE FIGHT. You walk into the wing you want, in any order. Each room is
taught by one of the colored monsters and opened by making its move, and each has a SKIP button.

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/controls/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens | Needs |
|---|---|---|
| Start QuestZDoom with RSQ_Controls.pk3 loaded for the first time | About a second after the title is up, a big screen says RSQOOPACONTROLS ARE ON. The first thing you do on it (a key, a button, moving the pointer) saves your own buttons, then writes every bind, double-press bind and setting of the layout (natural crouch on). OK or Back keeps it; No puts your own buttons back. The screen says where to switch later: Options > Radiant Silvergun Options > Controls. A player whose last set was his own is asked instead (Yes is selected first; Back counts as No) | No menu open at that moment (it waits until none is) |
| Start QuestZDoom again | Nothing: the screen asked once and does not come back until the layout itself changes | |
| Answer that screen (or have it answered before) | A second screen asks once, USE RSQ'S VR HUD? Yes saves your own VR HUD settings, then sets the HUD's size and place in the headset to RSQ Controls'. No (selected first) or Back changes nothing. Not asked if your HUD is already set that way | No menu open |
| Press VR HUD (Options > Radiant Silvergun Options, right under Controls), then Yes | Switches between RSQ Controls' VR HUD and your own: your eight settings are saved when you leave them and put back exactly. The row says which is on. With nothing of your own saved, it goes back to QuestZDoom's defaults | |
| Answer the VR HUD's screen | A third screen asks once, PLAY THE TUTORIAL? Yes starts the Tutorial; No (or Back) changes nothing: it is always on How To Play's TUTORIAL tab and the Tutorial row of Radiant Silvergun Options | No menu open |
| Open Options > Radiant Silvergun Options > How To Play, or press F1 | The How To Play page opens on its CONTROLS tab: two panels, LEFT CONTROLLER and RIGHT CONTROLLER, each button's press, double press and right grip + press, a dash where nothing is bound | |
| Push left or right on the page | The next tab: CONTROLS (your controllers), BODY (the places on your body and what each holds), HANDS (the moves your hands make, a few words each, by mod), ARCADE (score, lives, the Boss, gold, colors, gun levels), TUTORIAL. A row shows only when its mod is loaded | |
| Open How To Play with the left-handed control scheme | The LEFT CONTROLLER panel shows the main hand's buttons with X and Y where A and B were, and the modifier column reads LEFT GRIP + PRESS, as QuestZDoom swaps the hands | Control scheme: left-handed |
| Press Controls while it says My Own (Options > Radiant Silvergun Options, right under How To Play), then Yes | Your own binds of every key the layout uses (press and double press), your crouch setting and your hand are saved, then every button is set to RSQ Controls, right-handed, and natural crouch is turned on. No other key changes. The row now says RSQ Controls (Right Hand) | |
| Press Controls while it says RSQ Controls (Right Hand), then Yes | The same layout, left-handed: the engine's control scheme goes to left-handed, which swaps the hands, so the main hand is the left one, the modifier is the left grip and X / Y are the main hand's buttons. The row says RSQ Controls (Left Hand). How To Play and the Tutorial's boards and wall chart follow the hand that is on | |
| Press Controls while it says RSQ Controls (Left Hand), then Yes | You switch back to your own controls: every saved bind, double bind and setting is written back exactly as it was (a key that was empty is emptied), your hand too. The row says My Own. With nothing of your own saved it goes back to Right Hand. Your own set is saved only when you leave it, never over it with RSQ Controls | Your own controls saved once (else the row steps between the two hands) |
| Pick SHOW ME under a body move on How To Play | Every menu closes and RSQ Avatar's ghost hand does that move once on your body | RSQ Avatar, on, in a game, in VR |
| Start a new game | About 5 seconds into the first map, one line: "HOW TO PLAY: OPTIONS > RADIANT SILVERGUN OPTIONS", once that game | |
| Open How To Play and press Left on the CONTROLS tab | The TUTORIAL tab: one row, PLAY THE TUTORIAL. Select asks yes / no; Yes starts the Tutorial (the map RSQCLASS) | |
| Press Go to Tutorial (Options > Radiant Silvergun Options, the first row, in gold), then Yes | The Tutorial starts (from the title screen or a game: the game you are in is left) | |
| Start the Tutorial | YOUR BODY, YOUR COMPANION, then the lobby. **RIP** (RSQ Companion): ORDERS, HIS GUNS, TEAMWORK, SQUAD TACTICS (its floor is 285 platforms that rise and fall into the walls, crates and doorway each step needs, and it ends in a fight of two waves), HIS TOYS, YOUR BACKUP, VERSUS, WHO HE IS. **GUNS**: HOLSTERS, THE WHEEL, GUNS, TWO HANDS. **HANDS**: THE DOOR, HANDS, HEADLOCK, SHIELDSAW, REACH. **POWERS**: SABER, THE FORCE, THE WHIP, GRAPPLE, SLOW. **GEAR**: GRENADES, FLASHLIGHT AND FLARE, GADGETS. **THE FIGHT**: DOWN, MONSTER TIERS, THE BOSS, SMOKE BREAK. The last door of a wing brings you back to the lobby; THE WAY OUT is behind you there. In each room, a monster of one color says the move over its head and a sign on the wall names the room and what clears it; the way out opens when you make the move. You are in god mode for the whole map. `netevent rsqct_class_open <room>` opens a room from the console | |
| Hold a hand on the small SKIP button on your right as you come in (or Use beside it) | The room's door opens without its lesson | In any room |
| Start the Tutorial without a room's mod | That room is open from the start, its teacher says NOT LOADED | |

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/controls/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

It sets other mods' keys instead: the layout is `design/controls/rsq_standard_controls.ini` (the file keeps that
name), explained line by line in `design/controls/CONTROLS.md`, and drawn in the front README's Keys section and on
the CONTROLS tab.

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/controls/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > Play The Tutorial?

| Option | Default | What it does |
|---|---|---|
| **Go to Tutorial.** | | |
| Yes: play the tutorial |  |  |
| No: not now |  |  |
<!-- /GEN:options -->

Its three rows sit first in Options > Radiant Silvergun Options, put there by the How To Play row itself:

| Option | Default | What it does |
|---|---|---|
| How To Play | (page) | Opens the How To Play page (the same as F1). |
| VR HUD | RSQ Controls / My Own (shows which is on) | Sets eight of QuestZDoom's own settings (Options > VR Options > VR HUD/Automap Options): VR HUD Scale 0.50, HUD Item Scale to fullscreen, Alt-HUD Item Scale default, Stereo Effect 1.40, Distance 1.00, Pitch Rotate 10, Fix Pitch off, Fix Roll on. Asks first; your own are saved. Never changed by the Controls row. |
| Arcade Letters | Both | The big arcade letters of the Tutorial and the staff roll. Climbing Light: bands of light go up through them. Spinning: solid letters turn round, one after another. Both |
| Controls | RSQ Controls (Right Hand) / RSQ Controls (Left Hand) / My Own (shows which is on) | Asks "Switch to ...? Do you really want to do this?"; Yes switches: to RSQoopaControls (your own set saved first, every button set, natural crouch on) or back to My Own (your saved binds and setting written back). |

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/controls/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| Every series mod | Its core moves are rows on HANDS or ARCADE (design/controls/F1_CORE.md), shown when the mod is loaded (a class of its own is there). Everything else stays in its README and options page |
| RSQ Score | The page uses Score's fonts and colors when Score is loaded, the engine's own otherwise |
| RSQ Avatar | SHOW ME and SHOW ON MY BODY rows, asked of its `RSQTR_RigService` by name ("ghost.demo", "mirror.show") |
| RSQ VisualRewards | The new-game line is its toast (`RSQVR_Service` "toast"); without it, a plain print |
| The whole series, in the Tutorial | Each room asks its mod by name: Visual Rewards (the teachers' words), Glow In The Dark (the room's glow, flares, waves), RSQ Monsters (the teachers' colors), RSQ Melee (punches; it is inside RSQ Avatar), RSQ SlowMo, RSQ Distance Grab, RSQ Grenade, RSQ Grapple. Without one, that part is left out |
| Brutal Doom | The Tutorial's teachers are Brutal Doom's monsters (found by class name) |
| RSQ SlowMo, RSQ Grapple, RSQ Wheel, RSQ ShieldSaw, RSQ Avatar, RSQ Glow In The Dark | RSQoopaControls binds their keys (`rsqsm_toggle`, `rsqsm_dodge`, `+rsqgr_hook`, `+wr_wheel`, `ssq_draw`, `rsqtr_recenter`, `netevent rsqgd_randomize`) |
| Brutal Doom, BD22 VR Reloaded, Gun Bonsai | RSQoopaControls binds their keys too (`+user1`, `+zoom`, `+reload`, `+user3`, `brutaltaunt`; `netevent bonsai-show-info`) |
| A series pk3 built before 2026-11-27 | It still carries its own older How To Play. When that one opens, it hands over to this one, the newest |

This mod answers one service, `RSQCT_HowToService` ("howto.version", "howto.menu"), for that hand-over.

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/controls/limits.gif" alt="Limits" height="44">

- On the QuestZDoom 17.3 test rig (2026-11-27, controller presses only): the first-launch
  Yes, then Controls to My Own, to RSQoopaControls, to My Own again, alone and with Brutal Doom 22 + BD22 VR Reloaded;
  every bind and double bind came back exactly, and My Own survived a restart.
- The first-launch screen comes once per layout. On a fresh config it applies RSQoopaControls on your first input there
  (the engine binds keys only inside a menu's input), not the moment it opens. Asked (not told), Back counts as No.
- My Own is what the layout's keys and its one setting were when you last switched to RSQoopaControls, kept in the
  engine's ini (`rsqct_own_controls`), not in a savegame. Keys the layout does not use are never touched either way.
- A set that is exactly RSQoopaControls is never saved as your own: change one of its keys by hand and switch again,
  and that changed set is saved.
- A bind a mod's own KEYCONF made for a key RSQoopaControls also uses is replaced; any key RSQoopaControls does not
  name is left as it was.
- The HANDS and ARCADE rows are written by hand in `design/controls/F1_CORE.md` (six words at most each) and generated
  into the page by `tools/howtoplay/gen_howtoplay.py`. HANDS lists every loaded mod's moves, not only what you hold.
- How To Play exists only with RSQ_Controls.pk3 loaded: the other series mods no longer carry it.
- The Tutorial's map is generated: `tools/classroom/gen_classroom.py` writes `maps/RSQCLASS.wad`.

<p align="center"><img src="../design/readme_art/mods/controls_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/controls/credits.gif" alt="Credits" height="44">

The layout is presidentkoopa's (2026-11-27). The page grew out of RSQ Score's Glossary; the body figure is the Doom
marine sprite PLAYA1. The engine is QuestZDoom (Emawind and Team Beef).

The Tutorial's walls and floors: a few textures and flats of **OTEX 1.1 by Ola Björling (ukiro)**
(doom.ukiro.com; free for use in free levels; their names kept: `textures/otex`, `flats/otex`), with Doom's own read from
the IWAD by name.

Written with the code, 2026-11-27; F1's core cut 2026-12-12; the Tutorial (RSQCLASS) 2026-12-14.
