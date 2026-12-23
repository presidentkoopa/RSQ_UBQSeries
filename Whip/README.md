<p align="center"><img src="../design/readme_art/mods/whip_title.gif" alt="RSQ Whip"></p>

# RSQ Whip

A holy chain whip you hold as a weapon in slot 1: a glowing chain with a morning star at its end, on a handle with lit jewels and a wrist strap. It is RSQ Castlevania's whip at its top level, look and numbers. The chain is simulated link by link. Hold the trigger to let it out and it is the weapon itself: crack it and whatever the tip is at takes the blow; spin it and it knocks monster shots out of the air.

<a name="how-to-play"></a>
## How to play

| Do this | What happens | Needs |
|---|---|---|
| Start a map | Within a second you are given the whip in slot 1. You are not switched to it | Whip: On, Whip in Slot 1: On (defaults) |
| Press a key bound to slot 1, or step to the whip with next or previous weapon | The whip comes up in the Whip In hand, coiled at the handle with a short tail hanging | Whip In: Main Hand (default) |
| Get the whip into the hand Whip In does not name | Within a second it is moved to the Whip In hand | |
| Own the whip and hold it in neither hand | It hangs coiled at the main hand's hip | Show Whip: On (default) |
| Hold the whip | The chain rests coiled at the handle with a short tail hanging. The strap under the handle swings as you move | Real Whip: On (default) |
| Hold the whip hand's trigger | The whole chain runs out of the coil, 2.7 m long. Let go and it gathers back | |
| Swing or snap the whip with the chain out | The chain follows your hand. When its tip goes fast enough it cracks: you hear the crack, see a flash and sparks where the tip is, and feel a kick in the hand. Every monster within half a meter of the tip takes up to 256 damage, more the faster the tip went, is pushed along the tip's way and flinches | The tip at about 40 m/s or more (Speed a Crack Needs: 1) |
| Crack it at top speed (about 77 m/s at the tip) | A perfect crack: half again the damage (384), a bigger flash, and the world holds still for about half a second while you keep moving | Perfect Crack Holds the World: On (default). RSQ SlowMo, if loaded, does the slow motion instead |
| Bring the tip down onto the floor at a crack's speed | The crack lands on the floor and sends out the shockwave: monsters in your sight within up to 3 m are thrown into the air and outward and flinch. The harder the crack, the wider the ring. The shockwave itself does no damage | |
| Snap the tip against a wall | It cracks on the wall, there | |
| Let the moving chain run into a monster without a crack | The chain cuts it: 64 to 256 damage by how fast that part of the chain was going, a clank, sparks. The same monster is cut again no sooner than a third of a second later. A crack on a monster the chain just cut only adds the difference | The chain at about 11 m/s or more |
| Circle your wrist with the chain out | The chain stiffens and goes round with the handle. After half a turn the shield is up: you hear a swish | Twirl It as a Shield: On (default) |
| Spin the shield slowly while a monster's shot flies into the chain's sweep | The shot is knocked aside, out from your hand at six tenths of its speed. It is yours now: it cannot hurt you and can hurt monsters | The shot passing within about 40 cm of where the chain was in the last half second |
| Spin the shield fast (about 2 turns a second) while a shot flies in | The shot is sent back at the monster that fired it, at its own speed | |
| Touch a monster with the spun chain | It is cut for about a third of the usual damage | |
| Move the chain fast | Your hand hums, more as the wave runs out to the tip. The air swishes once a swing | Hum and Kick in the Hand above 0, controller haptics on |
| Catch a barrel with a crack or a lash | The nearest one is handed to RSQ Melee, which sends it flying at whatever you are looking at. Without Melee the whip leaves barrels alone | RSQ Melee with its Barrel Launch and Any Blow Launches Barrels: On (default) |
| Hold the whip still with the trigger let go | After about a third of a second coiled and still, the whip stops working itself out until your hand moves again. You see no difference | |
| Snap turn, stick turn | No crack and no shield for a few tics | |
| Turn Real Whip off | The trigger does nothing. Three moves are read from your hand instead: the Wide Swing (a wide level arc: every monster within 3.9 m in the 120 degrees in front of the swing takes 112 and is pushed back), the Forward Lash (a hard push forward, then a stop: the chain flies out along your hand's line up to 3.5 m and everything on its outer part takes 256), and the Ground Crack (a hard downward flick: the chain flies to the floor and its shockwave throws monsters up, no damage). A Wide Swing or a shockwave that catches a monster asks RSQ SlowMo for slow motion | Real Whip: Off (default On) |
| Pull alt fire | Nothing | |
| Switch to another weapon | The thong is gone within 2 tics. A Ground Crack still in the air makes no impact | |
| Die | The thong is gone | |
| Set Whip In to Off Hand | The whip lives in the off hand | Whip In: Off Hand (default Main Hand) |
| Turn Hand on the Handle off | No hand is drawn on the handle; the whip draws its own handle | Hand on the Handle: Off (default On) |
| Type `rsqwp_reset` in the console | The settings it lists go back to their defaults | |

## Keys

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

## Options

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Whip

| Option | Default | What it does |
|---|---|---|
| **Whip** | | |
| Whip In | Main Hand | Which hand holds the whip. |
| Real Whip | On | Hold the trigger to let the chain out, then swing. The faster the tip goes, the harder the crack. Off: the old swing and flick moves. |
| Speed a Crack Needs | 1 (0.5 to 1.5) | How fast the tip must go to crack. Lower is easier. |
| Twirl It as a Shield | On | Circle your wrist to spin the chain. Spun slowly it knocks monster shots aside. Spun fast it sends them back. |
| Perfect Crack Holds the World | On | A crack at top speed hits half again as hard and holds the world for a moment. |
| Hum and Kick in the Hand | 1 (0 to 3) | How strong the hum and the kick are in your whip hand. 0 turns them off. |
| Test and Debug | (page) | The hand on the handle, how the whip moves, and the debug log. |
| Reset All | (button) | Puts every RSQ Whip setting back to its default. Asks first. |

<details><summary>RSQ Whip: Test And Debug (10 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Whip | On | The chain whip. Turns the whole mod on or off. |
| Whip in Slot 1 | On | Spawn with the whip in weapon slot 1. |
| Show Whip | On | The whip hangs coiled at your hip when you're not holding it. |
| **Whip** | | |
| Hand on the Handle | On | Draws a hand gripping the whip's handle. |
| **Thong** | | |
| Thickness | 1 (0.2 to 2) | The chain's thickness. |
| Stiffness | 1 (0.25 to 4) | How stiff the thong bends. |
| Damping | 1 (0 to 4) | How quickly the thong's bending settles. |
| Air Drag | 1 (0 to 4) | Air drag on the thong. |
| Hand Smoothing | 0.8 (0 to 2) | How many tics the handle trails the hand on a steady motion (0 raw). |
| Debug Log | Off | Logs cracks and moves, every tic, or the cost to the console. |

</details>
<!-- /GEN:options -->

## Works with

| Mod | What changes |
|---|---|
| RSQ SlowMo | The Whip asks it by name for slow motion at the speed you set there: half a second after a Wide Swing that hit a monster, one second after a Ground Crack that caught one. Without it nothing is asked |
| RSQ Tactical Rig | While the Rig draws the coiled whip at its whip holster, the Whip's own hip coil is hidden. The coil the Rig draws is the Whip's model. A whip drawn into a hand is laid out again from that hand's handle |
| RSQ Gun Bonsai VR | The Wide Swing's damage is credited to the whip weapon. None of its upgrades is read (it unlocks nothing) |
| RSQ Score | The Wide Swing's damage type is the Whip's own, Whip: Score gives a kill by it its Lashed row, and two or more kills by one swing its Wide Swing row. For each monster a Ground Crack's shockwave catches the Whip sends Score the touch `ground.crack` (`RS_ScoreService`, by name), which Score's Ground Crack row and its combos read. A monster is also noted as whipped before a Wide Swing hurts it and when a shockwave catches it, and the Whip answers that by name. Without it nothing is sent |
| RSQ VisualRewards | The Whip still answers its marker question, always with no: nothing is wrapped or tied any more |
| RSQ Wheel, RSQ Distance Grab, RSQ Grapple, RSQ Laser Sight, RSQ Miniboss, MK Crits | Nothing is read from them. The whip is flagged as a melee weapon |
| Any mod that asks | The Whip answers by name (RSQWP_Service): for a monster, whipped (tics since a Wide Swing hit it or a shockwave caught it). The older names are still answered: swinging, airborne and swings are 0, flailing is 0, and released, landed, rope speed, crack weight, wrapped, yanked and returned are -1 |

## Limits

- The Whip has no keys. It reads one button, the whip hand's trigger (Real Whip). KEYCONF only puts the whip in slot 1 and defines the `rsqwp_reset` console command.
- With Whip off nobody is given the whip and a whip in the hand does nothing.
- The whip's numbers are RSQ Castlevania's for its top level (speeds, reach, damage, push, radius) and are fixed in the code. Speed a Crack Needs scales the crack's speeds; nothing else changes them.
- The whip strikes monsters. Its shield also stops shots. It leaves other things alone, barrels aside (RSQ Melee's).
- The lines below about moves are for Real Whip off.
- A move comes at most once every 8 tics, never while a Ground Crack's thong is still in the air, and not in the 8 tics after the whip comes into the hand.
- Any downward move of the whip hand at 1.6 m/s or more that stops dead reads as a Ground Crack, a dropped arm included.
- A Wide Swing must be level: its up and down part may be no more than 0.6 of its level part. Its 120 degrees are centred on the middle of the swing, not on where you face.
- The shockwave does no damage, reaches only monsters you can see, and skips friendly monsters. A Wide Swing skips friendly monsters too.
- A Wide Swing does not push a monster of mass 1000 or more, or one that cannot be pushed.
- Slow motion is asked for only when a move reached at least one monster.
- The whip never targets a player or a friendly monster.

## Credits

The full list is in **CREDITS.txt**.

- **presidentkoopa:** the project, the series, and Brutal Doom VR Reloaded's FBX hand (Hand on the Handle, its rifle-magazine
  hold, the same mesh as RSQ Saber's Force hand). That FBX's original author and licence are not recorded.
- **Moses C. Nah and MIT Newman Lab:** "Whip Project - Targeting with a Whip" (BSD 3-Clause): the thong's numbers. Its
  code is not included.
- **runevision (Rune Skovbo Johansen):** the first version followed his devlog on Eye of the Temple's whip. Verlet rope
  references: dylnli/rope (after Sebastian Lague) and chrischristakis/RopePhysics.
- **RSQ Grapple:** the rope (swing, reel, pump, climb, let go, the slide), forked.
- **Pixabay** (Pixabay Content License): the light and heavy cracks and the three swishes. Their authors were not
  recorded. The hit is stock Doom's punch (**id Software**).
- **RSQ Castlevania** (presidentkoopa): the whip in the hand since 2026-12-23: its handle, chain, morning star and wrist loop, and the real whip's code. The chain's two hit sounds are from the Castlevania game it is built on (CREDITS.txt).
- **Generated for this pack:** the plaited thong and wrapped handle skins (now only on the coil at the hip), the coil and the old drawn handle
  (`tools/gen_whip.py`, `tools/gen_whipcoil.py`, `tools/gen_whiphand.py`), on RSQ Grapple's rope tube.
- **QuestZDoom** (Emawind and Team Beef): the engine and its VR hand API.

---
Written from the code as changed on 2026-11-27 (the owner's two moves, over commit e2b60912e; the touch sent to RSQ Score was added later the same day, over commit 8eaad88ea). That code is not compiled and not run yet.
