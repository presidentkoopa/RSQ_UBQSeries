<p align="center"><img src="../design/readme_art/mods/controls_title.gif" alt="RSQ Controls"></p>

# RSQ Controls

The series' buttons and its How To Play. RSQ_Controls.pk3 is the pk3 that sets the buttons: it offers
**RSQoopaControls**, the owner's controller layout, once when it first loads, and any time from Radiant Silvergun
Options, where the same row switches back to **your own controls** (saved the moment you switched away from them).
It also carries the series' one How To Play page, "HOW TO RIP AND TEAR": core moves only, five tabs (CONTROLS,
BODY, HANDS, ARCADE, TRAINING), and the **Training Room**, an arcade hall of booths that shows each move and then makes
it yours, with a high score on every booth.

<a name="how-to-play"></a>
## How to play

| Do this | What happens | Needs |
|---|---|---|
| Start QuestZDoom with RSQ_Controls.pk3 loaded for the first time | About a second after the title is up, a screen asks whether to set every button to RSQoopaControls and turn natural crouch on. Yes saves your own buttons, then writes every bind, double-press bind and setting of the layout; No changes nothing. Back counts as No. The screen says you can switch back to your own controls in Options > Radiant Silvergun Options | No menu open at that moment (it waits until none is) |
| Start QuestZDoom again | Nothing: the screen asked once and does not come back until the layout itself changes | |
| Answer that screen (or have it answered before) | A second screen asks once, PLAY THE TRAINING? (10 minutes). Yes starts the Training Room; No (or Back) changes nothing: it is always on How To Play's TRAINING tab | No menu open |
| Open Options > Radiant Silvergun Options > How To Play, or press F1 | The How To Play page opens on its CONTROLS tab: two panels, LEFT CONTROLLER and RIGHT CONTROLLER, each button's press, double press and right grip + press, a dash where nothing is bound | |
| Push left or right on the page | The next tab: CONTROLS (your controllers), BODY (the places on your body and what each holds), HANDS (the moves your hands make, a few words each, by mod), ARCADE (score, lives, the Boss, gold, colours, gun levels), TRAINING. A row shows only when its mod is loaded | |
| Open How To Play with the left-handed control scheme | The LEFT CONTROLLER panel shows the main hand's buttons with X and Y where A and B were, and the modifier column reads LEFT GRIP + PRESS, as QuestZDoom swaps the hands | Control scheme: left-handed |
| Press Controls while it says My Own (Options > Radiant Silvergun Options, right under How To Play), then Yes | Your own binds of every key the layout uses (press and double press) and your crouch setting are saved, then every button is set to RSQoopaControls and natural crouch is turned on. No other key changes. The row now says RSQoopaControls | |
| Press Controls while it says RSQoopaControls, then Yes | You switch back to your own controls: every saved bind, double bind and setting is written back exactly as it was (a key that was empty is emptied). The row says My Own. Switch both ways as often as you like: your own set is saved only when you leave it, never over it with RSQoopaControls | Your own controls saved once (else a notice says nothing is saved yet) |
| Pick SHOW ME under a body move on How To Play | Every menu closes and RSQ Tactical Rig's ghost hand does that move once on your body | RSQ Tactical Rig, on, in a game, in VR |
| Start a new game | About 5 seconds into the first map, one line: "HOW TO PLAY: OPTIONS > RADIANT SILVERGUN OPTIONS", once that game | |
| Open How To Play and press Left on the CONTROLS tab | The TRAINING tab: one row, PLAY THE TRAINING. Select asks yes / no; Yes starts the Training Room (the map RSQTRAIN) | |
| Type `map RSQTRAIN` in the console | The Training Room starts: a hall of booths, each teaching one move. You are in god mode for the whole map (only there: leaving it takes god mode off again unless you had it on) | |
| Walk through the entrance | The door ahead opens. The next booth's floor pulses amber; the scoreboard over the entrance door shows your score and the booths passed | Glow In The Dark for the amber; Visual Rewards for the scoreboard |
| Walk into a booth | Its host (a monster on a podium: Brutal Doom's when it is loaded, Doom's otherwise) calls GET READY! and shows the move off; then the booth is yours. The host never moves, attacks or takes a hit, and shots pass through it | |
| CALIBRATE: holster or draw a gun, or Measure Height | The mirror stood up with every place on your body lit as you came in; the first holster or draw passes the booth | RSQ Tactical Rig (else the booth is dark and its door open) |
| SHOOTING GALLERY: shoot the zombies on the stages, reload | Common-colour zombies arrive on beams, two at a time, TARGET! over each. Your gun is left with a few rounds as the booth starts, so you reload early. 6 kills and one reload pass it | A gun that reloads (Brutal Doom's, a weapon set's; BD22 VR Reloaded's hand reload counts) |
| GUN RACK: holster a gun, then draw one | Two guns lie on the rack to take; the ghost hand shows the holster as you come in. One holster and one draw pass it | RSQ Tactical Rig |
| THE WHEEL: pick each gun on the wall from the Wheel | Four of the game's guns hang on the wall with their names over them (you are given any you lack); each one picked from the ring turns its name green. All four pass it | RSQ Wheel |
| Pass a booth | Its door opens, a green wave rolls out of it, the sign over the door says PASSED with the booth's score and time (1000, less 10 a second after the first 20, at least 300), Score pays the same, and the host cheers and dances | Score, Glow In The Dark and Visual Rewards each for their part |
| Stand on a booth's SKIP plate (the grey square in its corner) for a second | The booth is skipped: its door opens, its sign says SKIPPED, no score | |
| Start the Training Room without a booth's mod | That booth stands dark, its host see-through, its door open from the start: the hall plays from end to end with RSQ Controls alone | |
| THE HEAVY BAG: punch the three imps, then swat a fireball | Common imps held in place, PUNCH IT over each; each kind of blow is named as it lands (JAB!, HOOK!, UPPERCUT!). With all three landed a turret lobs slow fireballs: SWAT IT! Three kinds and one swat (or a Guard's reflect) pass it | RSQ Melee |
| BARREL ALLEY: pull the far barrel, throw a barrel at the dummy | Two barrels on the shelf (GRAB ME), one far off (PULL ME), a target dummy down the alley. A barrel pulled to your hand, and the dummy taken down by a barrel's blast within 10 s of a throw, pass it. Barrels and the dummy come back | RSQ Distance Grab (RSQ Melee's barrel launch counts too) |
| THE TRENCH: pin a grenade, throw it over the wall | Three zombies in a pen behind a chest-high wall; you are given the grenade and six. A kill by a grenade passes it; a kill any other way comes back (USE A GRENADE!) | RSQ Grenade, or Brutal Doom's own grenade |
| CHECK YOUR WATCH: look at your wrist | The booth goes dim, LOOK AT YOUR WRIST; the ghost hand shows it. Your watch card comes up and the check held a quarter second passes it | RSQ Gun Cards |
| THE COLOUR RUN: clear three waves | Three monsters a wave, on beams: Common, then Green, then Blue (RSQ Monsters' colours and powers), each colour named over the arena. The door behind closes while it runs; the third wave cleared passes it. Your guns get rounds as it starts | Nothing (the colours need RSQ Monsters) |
| INSERT COIN: fill the meter, call the Boss, beat it | The Boss meter fills on the wall, then a coin turns over its plate: step on it (with RSQ Boss loaded, its own call works too: the inside of the off wrist to your eyes and Use). A small Boss lands on a beam, Red with RSQ Monsters. Down: YOU WIN!, every booth's light waves, the grade (S, A, B, C) goes up, the exit opens | Nothing |
| Walk onto the exit's floor | The first map (MAP01, else E1M1), with a new game's inventory and health | Booth 10 passed or skipped |
| Beat a booth's best | NEW BEST! on its sign; each booth's best and the best total are kept (`rsqct_train_best`, in the engine's ini) and shown on the signs and the board | |
| Take the side doors in the hall's middle (past THE WHEEL) | East: the SPECIALS WING, seven cabinets (Saber, ShieldSaw, Grapple, Whip, the dark room, SlowMo, Laser), each lit only when its mod is loaded, with a target dummy, the ghost hand's move where there is one, a fireball or rocket turret in the ShieldSaw and SlowMo cabinets, and the dark room's lights going out. West: the COLOUR GALLERY, the ladder Common to White behind glass, a statue at each colour with its name and one line. The hall's walls are the ARCADE WALL: six screens, one line each | Each cabinet its mod; the gallery's colours RSQ Monsters |

## Keys

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

It sets other mods' keys instead: the layout is `design/controls/rsq_standard_controls.ini` (the file keeps that
name), explained line by line in `design/controls/CONTROLS.md`, and drawn in the front README's Keys section and on
the CONTROLS tab.

## Options

<!-- GEN:options -->
This mod has no options page.
<!-- /GEN:options -->

Its two rows sit first in Options > Radiant Silvergun Options, put there by the How To Play row itself:

| Option | Default | What it does |
|---|---|---|
| How To Play | (page) | Opens the How To Play page (the same as F1). |
| Controls | RSQoopaControls / My Own (shows which is on) | Asks "Switch to ...? Do you really want to do this?"; Yes switches: to RSQoopaControls (your own set saved first, every button set, natural crouch on) or back to My Own (your saved binds and setting written back). |

## Works with

| Mod | What changes |
|---|---|
| Every series mod | Its core moves are rows on HANDS or ARCADE (design/controls/F1_CORE.md), shown when the mod is loaded (a class of its own is there). Everything else stays in its README and options page |
| RSQ Score | The page uses Score's fonts and colours when Score is loaded, the engine's own otherwise |
| RSQ Tactical Rig | SHOW ME and SHOW ON MY BODY rows, asked of its `RSQTR_RigService` by name ("ghost.demo", "mirror.show") |
| RSQ VisualRewards | The new-game line is its toast (`RSQVR_Service` "toast"); without it, a plain print |
| The whole series, in the Training Room | Each booth reads the mod it teaches by name: Tactical Rig (`RSQTR_RigService` "mirror.show", "ghost.demo", "rig.drawtic", "rig.holster"; its holster events), RSQ Wheel (its "wr_grab" pick), Visual Rewards (signs and hosts' words, "word.hold", "word", "pop", "beam"), Glow In The Dark ("event.flare", "event.wave"), RSQ Score ("award", label Training), RSQ Monsters ("retier", "tier", "set", "set.class": the colours), RSQ Melee ("punch.kind", "returned.by"), RSQ Distance Grab (its news to any "...GrabEventService": the pull, the throw), RSQ Grenade (its classes, by name), RSQ Gun Cards (`RSQGC_GCopyService` "inspect.any"), RSQ Boss (`RSQMB_GCopyService` "pulse"). Without one, that part is left out |
| Brutal Doom | The Training Room's hosts and targets are Brutal Doom's monsters (found by class name) |
| RSQ SlowMo, RSQ Grapple, RSQ Wheel, RSQ ShieldSaw, RSQ Tactical Rig, RSQ Glow In The Dark | RSQoopaControls binds their keys (`rsqsm_toggle`, `rsqsm_dodge`, `+rsqgr_hook`, `+wr_wheel`, `ssq_draw`, `rsqtr_recenter`, `netevent rsqgd_randomize`) |
| Brutal Doom, BD22 VR Reloaded, Gun Bonsai | RSQoopaControls binds their keys too (`+user1`, `+zoom`, `+reload`, `+user3`, `brutaltaunt`; `netevent bonsai-show-info`) |
| A series pk3 built before 2026-11-27 | It still carries its own older How To Play. When that one opens, it hands over to this one, the newest |

This mod answers one service, `RSQCT_HowToService` ("howto.version", "howto.menu"), for that hand-over.

## Limits

- Not run in a headset yet. On the QuestZDoom 17.3 test rig (2026-11-27, controller presses only): the first-launch
  Yes, then Controls to My Own, to RSQoopaControls, to My Own again, alone and with Brutal Doom 22 + BD22 VR Reloaded;
  every bind and double bind came back exactly, and My Own survived a restart.
- The first-launch screen asks once per layout. Back counts as No. To set the layout later, use the Options row.
- My Own is what the layout's keys and its one setting were when you last switched to RSQoopaControls, kept in the
  engine's ini (`rsqct_own_controls`), not in a savegame. Keys the layout does not use are never touched either way.
- A set that is exactly RSQoopaControls is never saved as your own: change one of its keys by hand and switch again,
  and that changed set is saved.
- A bind a mod's own KEYCONF made for a key RSQoopaControls also uses is replaced; any key RSQoopaControls does not
  name is left as it was.
- The HANDS and ARCADE rows are written by hand in `design/controls/F1_CORE.md` (six words at most each) and generated
  into the page by `tools/howtoplay/gen_howtoplay.py`. HANDS lists every loaded mod's moves, not only what you hold.
- How To Play exists only with RSQ_Controls.pk3 loaded: the other series mods no longer carry it.
- The Training Room (2026-12-12, phases 1 and 2): the map is generated (`tools/training/gen_training_map.py` writes
  `maps/RSQTRAIN.wad`), its props are voxels drawn in code (`tools/training/gen_training_props.py`: the target dummy, the
  coin). The specials wing's cabinets and the colour gallery have nothing to pass; a gallery statue shows its colour, not
  its power.
- The reload the gallery counts is the gun's magazine going up in the same tic its reserve goes down: a hand reload or the
  set's own reload alike (BD22 VR Reloaded's hand reload has no event of its own a handler can see).

## Credits

The layout is presidentkoopa's (2026-11-27). The page grew out of RSQ Score's Glossary; the body figure is the Doom
marine sprite PLAYA1. The engine is QuestZDoom (Emawind and Team Beef).

The Training Room's walls and floors: a few textures and flats of **OTEX 1.1 by Ola Björling (ukiro)**
(doom.ukiro.com; free for use in free levels; their names kept: `textures/otex`, `flats/otex`), with Doom's own read from
the IWAD by name. Its voxel props (the target dummy, the coin) are the series' own.

---
Written with the code, 2026-11-27; the Training Room and F1's core cut 2026-12-12 (run on the test rig; not in a headset).
