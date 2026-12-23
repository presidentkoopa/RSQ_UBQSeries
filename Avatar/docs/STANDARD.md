# The standard: one body, five packs

Written 2026-12-22. The owner: "we need a standard". Rig-run only; no headset yet.

Doom Slayer (this folder), Little Mac (SuperPunchOut), Simon Belmont (RSQ_Castlevania), Jones (RSQ_Jones), B.J. Blazkowicz
(RSQ_BrutalWolfenstein_Reloaded). **This folder is the one source.** The other four carry copies under names of their own, so
each pack still stands alone. The copies are written by a tool and are never edited by hand.

## What is the same in all five

- The body: torso, arms, hands, legs, the solve, the view cull, the armour and low-health signals.
- The holsters: six gun holsters, ammo pouch, keyring, cigarettes, mirror, recenter, profiles, moving them by hand.
- One options page, **Your Body**, with **Test and Debug** under it. Same rows, same order.
- Arms that reach your hands: never shorter than a person's for your eye height, and past full reach they stretch (up to 1.3)
  before letting go. As modelled, B.J.'s were 9 cm short of a person's, Simon's and Jones's 3.
- Closed hands, and a wrist inside every sleeve, so a bent hand never leaves a gap.
- Weapons on the body are light copies made for hanging: about 1,800 triangles and one 512 skin each, never drawn bigger
  than they are in the hand.

## What each pack decides for itself

`tools/bodies/<name>.json` (names, folders, defaults) and the pack's own small file `own.zs` next to the copies:

| Question in `own.zs` | Slayer | Little Mac | Simon | Jones | B.J. |
|---|---|---|---|---|---|
| Which skin a piece wears | green, blue with blue armour | his gloves follow the game's five looks | one | one | one |
| Legs | always | not in Seated Play | always | always | always |
| What an empty hand holds | looked up | looked up | his bare hands | looked up | fists; the free hand |
| Off-hand copies | the set's own service | none | `RSQ_Off_<it>` is `<it>` | none | the set's own service |
| Can the other hand draw? | yes | yes | yes | no, it works the guns | yes |
| Ammo from the belt pouch | with BD22 VR | no | no | no | yes |

| Shipped setting | Slayer | Little Mac | Simon | Jones | B.J. |
|---|---|---|---|---|---|
| Holsters | on | **off** | on | on | on |
| Cigarettes | on | off | off | on | on |
| Keyring | on | off | on | on | on |
| Low Health Pulse | on | off | on | on | on |

With Holsters and Cigarettes both off, nothing of the holsters runs except the body's heading.

## The tools, in the order they run

    python3 Avatar/tools/port.py --all            write the copies (Avatar/tools/port.py --check --all: which are out of date)
    <the pack's own baker>                        only when the body's model or its poses change
    python3 Avatar/tools/wrist.py <body>          close the hands, put the wrist in the sleeve, thin a heavy hand (after a baker)
    python3 Avatar/tools/relief.py <body> <npz>   the shading from the model's own relief pictures, worked into the skin (after a baker)
    python3 Avatar/tools/armlayer.py <body>       the arm as layers of the weapons (after wrist.py)
    python3 Avatar/tools/hang.py <body>           the hanging copies of the pack's weapons (after a weapon's model changes)

The packs' checkouts sit beside this one. `wrist.py --check --all` says what is left to do. `hang.py` reads the pack's own list
of weapons: `vr/avatar/hang.json`, `body/hang.json`, `tools/avatar/hang.json` (B.J.'s is written by `hang_list.py` from his
MODELDEF). They need numpy, Pillow, scipy, meshoptimizer and xatlas.

## Changing the body or the holsters

1. Change it here. 2. `port.py --all`. 3. Load each pack in the game. 4. Push all five.

A line in this folder that must keep its name in the copies (another mod's name) carries `/*keep*/` in front of it.

## Beside another RSQ mod

- **RSQ Wheel** and the other mods find a pack's holsters as they find RSQ Tactical Rig's: the service names contain the same
  words and the events are the same.
- **Beside RSQ Tactical Rig the body stays and the Rig's torso goes.** Each copy has a service with `RSQ_BodyWorn` in its name (end of
  `handler.zs`); the Rig asks it and takes its torso and helmet off while a body is worn (`TacticalRig/zscript/rsqtr/body.zs` `Other`).
- **RSQ Tactical Rig loaded too:** the pack's holsters stand down and the rig's are worn. Tried on the rig with Simon and B.J.
- **RSQ Avatar loaded beside one of these packs:** two bodies. Do not.

## A second body in one pack (2026-12-22)

RSQ Avatar has both marines (the owner: "rsq avatar has two bodies now like it always did?"). The other packs have one each and stay so.

- `zscript/rsqav/which.zs` (`RSQAV_B`) is where the code asks for whatever differs: measurements, cull spheres, sprites, pictures. The handler keeps the number
  (`body`, the setting `rsqav_body`) and hands it over. Body 0 is the pack's own: `RSQAV_C` and `own.zs`, unchanged.
- A second body has its own `consts_<name>.zs`, `models/rsqav<xx>`, `MODELDEF.rsqav<xx>` and sprite names, and a config with `layers` and its own `parts` (`tools/bodies/doomguy.json`).
- `tools/port.py` leaves it out of the other packs: what is marked `// body 1` goes, the number is always 0, there is no menu row. Checked by writing all four in memory
  (no trace of it in the code). **The four packs have not been written again yet**: the owner said that is for later. `port.py --check --all` will call them out of date until then.
- `RSQAVHND` has two more kinds of line, `mainglove` and `offglove`: where the set's own glove ends, for a body that wears it. An older avatar skips them.

## Not done

- Held guns are not shown in a map's mirror for the four packs (the Slayer has the table for Brutal Doom's guns only).
- With a gun in each hand in Brutal Doom the Slayer's arms are world pieces, as before 2026-12-22: the off-hand gun is Brutal Doom's own and cannot hand
  a layer on. Everything else there is layers: the body's own pieces carry them (`armlayer.zs` `ByPieces`, `own.zs` `ArmPieces`), and BD22 VR Reloaded
  3.0.6.17's off hand passes the engine's question to the add-on (`bd22/pk3/zscript/rsqav_bd22/arms.zs`).
- In low health the red pulse does not show on an arm that is a layer (it still does on the torso).

## The skins

Doom lights a body with one flat brightness. The archives of Simon, Little Mac and B.J. carry the creases, contact shadows and
relief as pictures of their own, which nothing here read. `tools/relief.py` works them into the skins once, so they cost nothing
in the game. The Slayer and Jones came without such pictures and are as they were.

## Damage you can see

As your health drops the body and the arms change to pictures with blood, cuts and dirt, and back as it rises (Your Body, **Show Damage**).
`tools/wounds.py <body>` paints two pictures beside the clean skin, `_d1` and `_d2`, after `relief.py`; "wounds" in the body's config gives the style:
blood, armor (soot and bright scratches too) or bruise (Little Mac). It paints by where a spot lies on the body, so nothing breaks at a seam of the
picture, and it stops short of the wrist, because the hands are pictures of their own. `zscript/rsqav/skins.zs` swaps them by model slot
(`A_ChangeModel`), only when the level changes. The arm's two layers sit in slot 6 of the weapon that carries them, past any slot a gun uses; `own.zs`
says where the pictures are, what health means (Little Mac's is his corner's), and which class's models a weapon wears now (`ModelDef`: B.J.'s
Gun Look). The left arm is always one step behind the right, because both are one model and would otherwise match.


## A hand that bends (B.J. first, a trial)

Until 2026-12-22 every pose of a held hand was a frozen copy of the whole hand, so fingers jumped from one to the next. `tools/fingers.py` writes one hand
with bones in it instead, every pose a clip of a few numbers, after Forge 2's one hand (`forge2/onehand.py`), and the engine moves the fingers between
them at the headset's own rate. B.J.'s 132 poses: 176 KB where the frozen ones took 2.4 MB, within 0.02 cm of them.

- "Stock QuestZDoom never bends an IQM" (this repo, until now) was wrong: the headless test rig dropped the bones. Preload Forge 2's
  `forge2/robot/nestedmap.c` on the rig, or boned hands stand in their rest pose there.
- An animation belongs to an actor, not to a layer, so each hand is an actor of its own that its layer is drawn for. The other hand's is carried by the
  main controller and put at its own each frame (`armlayer.zs` `PlaceOther`), so it does not blink out when a gun is steadied. Its wrist source answers 3.
- The baker writes `rig.npz` (his finer hand, its bones and weights) and `clips.npz` (every pose's turns and place) for it. Only B.J.'s does so far.
- Moving Fingers (`rsqbw_fingers`) off gives the frozen hands back. The other bodies wait for a verdict from the headset.

## Skin that catches light

Doom lights a body with one flat brightness, so sweat, leather and plate look like cloth. **Shine** (Your Body, on) adds what moves over them as you
turn your arm: two lamps, a sky and the ground, seen in the surface from each eye, so it needs no lamp in the map. Wet blood shines too.
Off, no shader runs at all: that is the switch for a Quest that stutters.

    python3 Avatar/tools/shine.py <body> [<npz>]      after wounds.py: the picture (<skin>_m.png), the shader's copy, TEXTURES and GLDEFS .<ext>shine

- One picture beside the skin says which way each spot leans, how much it gives back and how polished it is. Simon's, Little Mac's and B.J.'s come from
  the pictures their models came with; the Slayer's and Jones's are worked out from the paint. `"shine"` in `tools/bodies/<body>.json` says what each part is made of.
- A shader belongs to a picture's name, so each skin has a second name, `<skin>_l`, for the same file (nothing is stored twice). `skins.zs` picks the name.
- A held hand with a picture of its own is told by `own.zs` `HandPic`. Jones's hand always shines, as his guns do: they cannot change it. B.J.'s gloves are wool.
- The Slayer's hand on Brutal Doom's guns does not shine yet: that set picks its hands' skin itself.

## The arm layer

A held model follows the controller every frame; an actor moves 35 times a second. So where the weapon's code is ours, the
forearm and upper arm are two layers of the weapon in that hand (`zscript/rsqav/armlayer.zs`), solved again every frame from
where the controller is. On the rig, standing, twisted, left-handed and running, the arm stays on the hand in every frame.
Your Body > Test and Debug > **Locked Arms** switches it off.

**A gun steadied with both hands.** While the other hand's grip button is held near the gun (Two-Hand Grip, on by default), the engine
aims the gun from hand to hand and draws nothing that belongs to the off-hand weapon: that hand and its whole arm were gone. Now the body's own pieces
carry that arm then (`armlayer.zs` `Steady`, `MODELDEF.<ext>steady`, written by `armlayer.py`), and its own bare hand too when no gun has the hand.
A set that draws a hand on the front of its gun says so through its wrist source (mode 2) and the arm goes there: B.J.'s guns and Jones's do.
For the one tic it takes the scripts to hear of it, that hand is still missing.


A weapon joins in three steps: its class is listed under "arm" in `tools/bodies/<body>.json`; its `ModifyBobLayer3D` hands
layers `ArmNow.FIRST` to `LAST` to `ArmNow.Place3D`; `own.zs` `ArmLayer` says yes to it. `tools/armlayer.py <body>` then
writes the two models and a MODELDEF block for each class (a held model belongs to the class that draws it).

**A set that is not ours to list, or has no blocks of its own: the body's pieces carry both arms** (`armlayer.zs` `ByPieces`, `own.zs` `ArmPieces`). The engine asks the
weapon in the OTHER hand where a layer goes that is not the ready gun's, so it takes a set whose off hand hands that question on. BD22 VR Reloaded does
(with `RSQ_Avatar_BD22.pk3`), and since 2026-12-22 Vanilla Doom VR does: its free hand and second pistol ask a guest (`VDVR_LayerGuest`, Forge 2's kit), and the
bridge in that pack (RSQ_VanillaDoomGuns `avatar/bridge`) is the guest. No models and no MODELDEF of the set's are needed for this way. On a PC the other
arm is then worked out from where that controller was a frame ago: on the rig its sleeve parts from the glove by 13 mm in a fast move, 8 on a Quest.
A set that draws the other hand on its gun and cannot say where that wrist is answers 4 from its wrist source: no own hand beside it on a steadied gun.

The maths: for a model with Scale -1 1 1 and Offset 0 -30 -5, `RenderHUDModel` (models.cpp) comes down to controller x mirror x
Ry(r.x) Rx(r.y) Rz(r.z) x move(t) x (y, z, -x), in centimetres. To put a piece at w with axes ax, ay, az (all in the
controller's frame: forward, left, up): the turn's columns are (ay.y, ay.z, -ay.x), (az.y, az.z, -az.x), (-ax.y, -ax.z, ax.x);
r.y = asin(-c3.y), r.x = atan2(c3.x, c3.z), r.z = atan2(c1.y, c2.y); t is each column dotted with (w.y, w.z, -w.x). A weapon
with a turning point C (`ModifyBobPivotLayer3D`: Jones's guns kick about his wrist) is drawn at C + R(v + t - C), for every layer, so
there t is C plus each column dotted with (w.y, w.z, -w.x) - C; `Place3D` asks the weapon for it. The blocks
carry NoInterpolation: the 26 frames are lengths, and the engine would blend one into the next.

## On a PC headset, and while you move (2026-12-22)

His words from the headset: "why are arms jittery, some hands are doiscponnected from arms", "the arms are short so the hands evidently stretch out and
the mesh seperates". Four faults, all of them ours, none visible on the rig until it was made to run the way SteamVR does (`tools/rigtest/pcvr`):

1. **The body came a step late.** WorldTick runs before the player moves in the same tic (p_tick.cpp:168), so everything hung on you there was drawn
   where you had been: 14 cm behind at a walk, more at a run. `rsqtr/carry.zs`: `RSQTR_Carry.Put` places a worn thing, and a thinker that runs right
   after the players moves all of them on by the step you took. **Anything worn that a WorldTick places goes through Put, never SetOrigin.**
2. **The PC's hands were read as the Quest's.** Quest (`hw_openxrdevice.cpp`): AttackPos is measured from where the pawn is this tic, and a steadied gun's
   turn is in the angles. PC (`gl_openvr.cpp`): it is measured from this frame's eye, with last frame's controller, and the angles are the bare
   controller's. `math.zs` `Ctl.Pc()` and `Ctl.Turn()` are the one place that knows; ask them.
3. **The arm let go of the hand** past 1.3 times its length. It never lets go now, and it learns how long your arms are (`rsqav_armfit`, saved).
4. **The drawn arm's length went in 26 steps** and the elbow jumped 2 to 4 cm at each. The arm is solved at its true length; the picture is the
   nearest step and the few millimetres over go into the elbow.

And the marine's wrist: glove and gauntlet are stiff, so a bent wrist showed the plain brown ball between them and it read as a gap. His sleeve reaches
over the joint as it bends (`math.zs` `Cuff`, `own.zs` `SLEEVE_REACH` 1, for him alone: the others' came out past the hand), and the ball and the glove's lid
wear the ribbed cloth of his own suit (`ballcloth`, `lidcloth` in his config).

| Rig, PC order, hands moving, walking | before | now |
|---|---|---|
| hip behind where it is standing | 140 mm | 0 |
| marine's far reach, wrist to hand | 74 mm, worst 162 | 3 mm, worst 12 |
| B.J.: drawn arm starts this far from his shoulder | 97 mm, worst 144 | 8 mm, worst 11 |
| B.J.: shoulder and elbow shake | 83 and 91 mm | 1 and 2.4 mm |
| marine with Brutal Doom's rifle: shoulders shake | 37 and 61 mm | 0.5 and 0.4 mm |

## The Wall Mirror (2026-12-22)

Face a plain wall and pick **Wall Mirror** (Your Body page; or bind the key): that wall is a mirror until you pick it again. It is stock
QuestZDoom's own mirror (`Line_Mirror`, line special 182), which the renderer looks for every frame and a script may set, so it has depth in a
headset and works on any map (`rsqav/wallmirror.zs`: one at a time, kept in a save, the same wall on every machine in a netgame).

The engine draws nothing you *hold* in a mirror, so each held layer gets a stand-in there (`rsqtr/mirrorbody.zs`), only while something reflects.
For that a pack has to list what its hands hold: `RSQTRLAY.<ext>`, written from its MODELDEFs by

    python3 Avatar/tools/held.py <body>      "held" and "heldhand" in the body's config; Jones's build writes his own (weapons/jones/held.py)

`own.zs` `HeldAs` says what a layer is for a mirror (B.J.'s bending hands: their frozen twins). Where the list has the pack's real hand on the
gun, that hand is in the mirror; everywhere else the body's plain closed hand is, its wrist on the arm's end.

**A new body: look at him in it.** What it showed on the first day, none of it visible from inside: two bodies with blank eyes (the iris is a picture of
its own, laid over the white: `picture()` in their bakers), shoulders torn open (a body whose file holds its arms straight out is cut with them down
and forward now: `ARMS_DOWN`, `ARMS_FORE`), and a scrap of collar tied to an arm.

RS_Avatar's mirror was tried beside it on 17.3 and not taken: a camera picture is no mirror to the engine, so it shows the sprite marine and not the
body, flat, and only when playing alone.
