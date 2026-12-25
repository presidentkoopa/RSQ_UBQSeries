<p align="center"><img src="../design/readme_art/mods/whip_title.gif" alt="RSQ Whip"></p>

# RSQ Whip

A holy chain whip with a morning star on the end. Hold the trigger and the chain runs out; it hangs and swings like a real one. Snap it and the tip cracks, hitting whatever is there. Bring the crack down on the floor and the shockwave throws monsters into the air.

Circle your wrist and the chain becomes a shield that knocks shots aside, or sends them back if you spin it fast. Raise your other hand and crack it on something overhead, and you swing from it.

**[Download RSQ_Whip.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Whip.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/whip/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [Limits](#limits)
7. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/whip/overview.gif" alt="Overview" height="44">

A holy chain whip you hold as a weapon in slot 1: a glowing chain with a morning star at its end, on a handle with lit jewels and a wrist strap. It is RSQ Castlevania's whip at its top level, look and numbers. The chain is simulated link by link. Hold the trigger to let it out and it is the weapon itself: crack it and whatever the tip is at takes the blow; spin it and it knocks monster shots out of the air. Since 2026-12-24 it does everything that whip does: it catches on lights over your head so you can swing, it burns, and it breaks whatever can be broken.

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/whip/how-to-play.gif" alt="How to play" height="44">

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
| Crack or lash anything else that can be broken (a barrel, a lamp a mod made breakable) | It takes the same damage a monster would; the shockwave does 30 to it | |
| Raise your other hand to your eyes or higher | Up to four lights or hanging things over your head, in reach of the chain, glint with a gold ring | Catch Overhead and Swing: On (default). A lamp, torch, candelabra, column, burning barrel or anything that hangs from the ceiling, its catch point higher than your eyes |
| Crack the whip on one that glints, holding the trigger | It catches: the tip stays on it, the ring turns white, one kick in the hand | The other hand still up as the crack lands (Only With the Other Hand Raised: On, default) |
| Step off a ledge while it is caught | You swing under it. Pull your whip hand toward you and you come closer by as much. The view narrows a little | Narrow the View While Swinging: 0.6 (default) |
| Let go of the trigger while it is caught | You leave with the speed you have. If the thing can be broken it breaks now; if not it holds every time | |
| Walk away from it, or let a wall come between | After about a meter of stretch, or three tics behind a wall, the whip lets go by itself | |
| Hold the whip high over your head, still, for half a second | Light gathers on it and the hand hums, then one clear pulse: it is ready | Flame Whip: On (default). The hand 0.2 m or more over your eyes |
| Then bring it down hard | The whip burns for ten seconds: every blow is half as hard again, the chain is red and on fire | At least 0.3 m down at 2.5 m/s or more |
| Let the moving chain run into a monster without a crack | The chain cuts it: 64 to 256 damage by how fast that part of the chain was going, a clank, sparks. The same monster is cut again no sooner than a third of a second later. A crack on a monster the chain just cut only adds the difference | The chain at about 11 m/s or more |
| Circle your wrist with the chain out | The chain stiffens and goes round with the handle. After half a turn the shield is up: you hear a swish | Twirl It as a Shield: On (default) |
| Spin the shield slowly while a monster's shot flies into the chain's sweep | The shot is knocked aside, out from your hand at six tenths of its speed. It is yours now: it cannot hurt you and can hurt monsters | The shot passing within about 40 cm of where the chain was in the last half second |
| Spin the shield fast (about 2 turns a second) while a shot flies in | The shot is sent back at the monster that fired it, at its own speed | |
| Touch a monster with the spun chain | It is cut for about a third of the usual damage | |
| Move the chain fast | Your hand hums, more as the wave runs out to the tip. The air swishes once a swing | Hum and Kick in the Hand above 0, controller haptics on |
| Catch a barrel with a crack or a lash | The nearest one is handed to RSQ Melee, which sends it flying at whatever you are looking at. Without Melee it takes the blow, and blows up | RSQ Melee with its Barrel Launch and Any Blow Launches Barrels: On (default) |
| Hold the whip still with the trigger let go | After about a third of a second coiled and still, the whip stops working itself out until your hand moves again. You see no difference | |
| Snap turn, stick turn | No crack and no shield for a few tics | |
| Turn Real Whip off | The trigger does nothing. Three moves are read from your hand instead: the Wide Swing (a wide level arc: every monster within 3.9 m in the 120 degrees in front of the swing takes 112 and is pushed back), the Forward Lash (a hard push forward, then a stop: the chain flies out along your hand's line up to 3.5 m and everything on its outer part takes 256), and the Ground Crack (a hard downward flick: the chain flies to the floor and its shockwave throws monsters up, no damage). A Wide Swing or a shockwave that catches a monster asks RSQ SlowMo for slow motion | Real Whip: Off (default On) |
| Hold the whip hand's alt fire for half a second, then let go | The same Flame Whip, wherever the hand is. Let go early: nothing | Hold Alt Fire, Let Go: On (default). With the whip in the off hand and the main hand bare, the main hand's alt fire does it too |
| Switch to another weapon | The thong is gone within 2 tics. A Ground Crack still in the air makes no impact | |
| Die | The thong is gone | |
| Set Whip In to Off Hand | The whip lives in the off hand | Whip In: Off Hand (default Main Hand) |
| Turn Hand on the Handle off | No hand is drawn on the handle; the whip draws its own handle | Hand on the Handle: Off (default On) |
| Type `rsqwp_reset` in the console | The settings it lists go back to their defaults | |

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/whip/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/whip/options.gif" alt="Options" height="44">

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
| **Swing From Lights** | | |
| Catch Overhead and Swing | On | Raise your other hand: lights and hanging things over your head glint. Crack one and the whip catches. Hold the trigger to swing, let go to drop. |
| Only With the Other Hand Raised | On | Off: every crack on a light over your head catches, other hand raised or not. |
| Narrow the View While Swinging | 0.6 (0 to 1) | How far the view narrows while you swing. 0 is not at all. |
| **Flame Whip** | | |
| Flame Whip | On | Hold the whip high over your head, still for half a second, then bring it down hard. It burns for ten seconds and hits half again as hard. |
| Hold Alt Fire, Let Go | On | Or hold the whip hand's alt fire half a second and let go. No gesture needed. |
| Dazzling Light | On | Flares, rings, pillars of light and a seal under your feet when it lights. |
| Overhead Is Measured From Your Eyes | On | On: overhead is measured from your eyes, standing or seated. Off: from the floor. |
| How Far Over Your Eyes | 0.2 (0 to 0.6) | How far over your eyes to hold the whip, in meters. |
| If Not: How High Over the Floor | 1.8 (1.2 to 2.2) | Used when it is not measured from your eyes: how high over the floor, in meters. |
| How Hard It Must Come Down | 2.5 (1.5 to 5) | How fast you must bring it down, in meters a second. Lower is easier. |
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

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/whip/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| RSQ SlowMo | The Whip asks it by name for slow motion at the speed you set there: half a second after a Wide Swing that hit a monster, one second after a Ground Crack that caught one. Without it nothing is asked |
| RSQ Tactical Rig | While the Rig draws the coiled whip at its whip holster, the Whip's own hip coil is hidden. The coil the Rig draws is the Whip's model. A whip drawn into a hand is laid out again from that hand's handle |
| RSQ Gun Bonsai VR | The Wide Swing's damage is credited to the whip weapon. None of its upgrades is read (it unlocks nothing) |
| RSQ Score | The Wide Swing's damage type is the Whip's own, Whip: Score gives a kill by it its Lashed row, and two or more kills by one swing its Wide Swing row. For each monster a Ground Crack's shockwave catches the Whip sends Score the touch `ground.crack` (`RS_ScoreService`, by name), which Score's Ground Crack row and its combos read. A monster is also noted as whipped before a Wide Swing hurts it and when a shockwave catches it, and the Whip answers that by name. Without it nothing is sent |
| RSQ VisualRewards | The Whip still answers its marker question, always with no: nothing is wrapped or tied any more |
| RSQ Wheel, RSQ Distance Grab, RSQ Grapple, RSQ Laser Sight, RSQ Miniboss, MK Crits | Nothing is read from them. The whip is flagged as a melee weapon |
| Any mod that asks | The Whip answers by name (RSQWP_Service): for a monster, whipped (tics since the whip hit it or a shockwave caught it). For a player, how often each move has happened on this level (count.out, count.crack, count.hit, count.perfect, count.ground, count.touch, count.shield, count.aside, count.back, count.catch, count.swing, count.letgo, count.flame) and how things stand (is.held, is.out, is.shield, is.glint, is.caught, is.ready, is.burning, swinging, swings, released). The older names are still answered: airborne and flailing are 0, and landed, rope speed, crack weight, wrapped, yanked and returned are -1 |

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/whip/limits.gif" alt="Limits" height="44">

- The Whip has no keys. It reads two buttons, the whip hand's trigger (Real Whip) and its alt fire (Flame Whip). KEYCONF only puts the whip in slot 1 and defines the `rsqwp_reset` console command.
- With Whip off nobody is given the whip and a whip in the hand does nothing.
- The whip's numbers are RSQ Castlevania's for its top level (speeds, reach, damage, push, radius) and are fixed in the code. Speed a Crack Needs scales the crack's speeds; nothing else changes them.
- The whip strikes everything that can be shot, except players, friends, RSQ Visual Rewards' bits, RSQ Gore's pieces and what you set out with RSQ Gadgets.
- The whip catches with Real Whip on only. A swing falls slowly, as a real rope of that length would, while you are lower than the ledge you left; it cannot lift you higher than a jump would.
- In RSQ Castlevania the Flame Whip costs 15 hearts. Here it is free, because there are no hearts; with a game that has them (Castlevania: Simon's Destiny) it costs 15.
- Its sounds are stock Doom II's fire sounds: the ones in RSQ Castlevania belong to the game it stands on and are not in either mod.
- Without a headset the hand follows your view and cannot be raised: no swinging and no Flame Whip gesture. Alt fire still lights it.
- The lines below about moves are for Real Whip off.
- A move comes at most once every 8 tics, never while a Ground Crack's thong is still in the air, and not in the 8 tics after the whip comes into the hand.
- Any downward move of the whip hand at 1.6 m/s or more that stops dead reads as a Ground Crack, a dropped arm included.
- A Wide Swing must be level: its up and down part may be no more than 0.6 of its level part. Its 120 degrees are centred on the middle of the swing, not on where you face.
- The shockwave does no damage, reaches only monsters you can see, and skips friendly monsters. A Wide Swing skips friendly monsters too.
- A Wide Swing does not push a monster of mass 1000 or more, or one that cannot be pushed.
- Slow motion is asked for only when a move reached at least one monster.
- The whip never targets a player or a friendly monster.

<p align="center"><img src="../design/readme_art/mods/whip_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/whip/credits.gif" alt="Credits" height="44">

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
- **RSQ Castlevania** (presidentkoopa): the whip in the hand since 2026-12-23: its handle, chain, morning star and wrist loop, and the real whip's code. Since 2026-12-24 also the swing from lights (its grapple), the Flame Whip and its light (code, five pictures, one shader). The chain's two hit sounds are from the Castlevania game it is built on (CREDITS.txt).
- **Generated for this pack:** the plaited thong and wrapped handle skins (now only on the coil at the hip), the coil and the old drawn handle
  (`tools/gen_whip.py`, `tools/gen_whipcoil.py`, `tools/gen_whiphand.py`), on RSQ Grapple's rope tube.
- **QuestZDoom** (Emawind and Team Beef): the engine and its VR hand API.

Written from the code as changed on 2026-12-24. That code ran on the test rig with a scripted hand; nobody has worn it.
