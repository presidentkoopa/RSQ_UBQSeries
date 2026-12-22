# RSQ Avatar

A whole body in VR for stock QuestZDoom 17.3: a torso, arms that run from your shoulders to your hands, the suit's own gauntlet hands,
legs that bend when you crouch and step when you walk, and in mirrors a head. It is solved every tic from the headset
and the two controllers. ZScript and lumps only; no engine changes.

**RSQ_Avatar.pk3 is the body and what hangs on it.** It carries its own copy of RSQ Tactical Rig's holsters,
keyring, cigarette, mirror and recenter, under the same setting, class and event names, worn on this body. Load it
**instead of** RSQ_TacticalRig.pk3, never beside it (the two define the same classes and the game will not start).
RSQ_TacticalRig.pk3 is a separate mod, still built from its own folder, and nothing here changes it.

![RSQ Avatar: the body from five sides](docs/render_body.png)

![Looking down at your own arms and hands, in the engine](docs/render_first_person.png)

![The suit's own gauntlet in its five standing poses](docs/render_hands.png)

The first and third pictures are drawn from the pack's own mesh and skin; the second is QuestZDoom 17.3 itself on the
series' test rig. Nobody has worn this in a headset yet.

![The body on the test rig](docs/rig_body.png)

## Two marines

**Marine** in the menu picks who you are, and it changes while you play:

- **Doom Slayer**: Praetor armour, his own gauntlets. As before.
- **Doomguy**: lillwasa's classic marine, bare upper arms, in black fingerless gloves (Forge2's glove: his model's own hands are eighty triangles each).

Both have blue armour, wounds as your health drops, Shine, holsters and the mirror. He is made by `tools/build_doomguy.sh` from RS_Avatar's
`lillwasa_doomguy`. With RSQ_Avatar_BD22.pk3 the hands on Brutal Doom's guns are still the Slayer's on either of them.

![The two marines, front and back: Doomguy, the Slayer](docs/two_marines.jpg)

## The same body in four other packs

Little Mac, Simon Belmont, Jones and B.J. wear this body and these holsters under names of their own. This folder is the one
source; `tools/port.py` writes the copies. [docs/STANDARD.md](docs/STANDARD.md).

## Its own hands, the FBX hand's poses

As in RS_Avatar: no mesh surgery. The body keeps its own gauntlet hands, and the FBX hand is only the pose data. A
pose is fifteen turns, one for each finger joint, in the form Forge2 writes for every grip it solves and RS_Avatar's
`VRHANDPOSE.rsq` holds for every BD22 gun:

    rot <pose> R <finger> <joint 1-3> <x> <y> <z> <w>

`tools/handposes.txt` holds the five standing poses, and a gun's own grips come in as the `.vrhandpose` file Forge2
wrote for it, dropped into `poses/` as it is. `tools/bake.py` bends this body's own finger bones by all of them. Stock
QuestZDoom cannot bend a bone while it runs, so each pose is written ahead of time as one frame of the hand model.
What a weapon set hands over, and what is not solved yet: [docs/FOR_WEAPON_SETS.md](docs/FOR_WEAPON_SETS.md).

![The body's own hand in the FBX hand's poses](docs/rig_hand_poses.png)

The shapes come across as they are. What does not come across by itself is where the fingertips land on a particular
gun: this suit's finger bones are about half as long again as the FBX hand's (index: 4.5 and 3.9 cm against 2.9 and
1.9), so with the same turns they reach further round a grip. RS_Avatar meets the same thing with one number a body
(`VRHANDFIT`, how long the fingers are drawn); that number is not built here yet.

### What a gun asks of the hand that holds it

**The hand is drawn with the gun.** The engine draws a held weapon model over everything in the world, and the body's
pieces are in the world, so a hand that is a piece of the body can never show a finger in front of a gun. A weapon set
therefore draws this body's hand as one more model of each gun: `models/rsqav/held_hand.md3`, the same gauntlet and the
same poses, in centimetres, at Forge2's seat on the controller. The body then keeps its own hand piece for mirrors and
brings the forearm to the held hand's wrist. Proven first on Simon Belmont in RSQ_Castlevania; here on the rig with a
test gun. [docs/FOR_WEAPON_SETS.md](docs/FOR_WEAPON_SETS.md) is the whole of it.

A weapon set says it in a lump named `RSQAVHND`, one line a hand:

    <weapon class>  main|off  <x> <y> <z>        the gun draws the hand (held_hand.md3, or a set's own); x y z is that hand's wrist
    <weapon class>  main|off  pose <name>        only for something with no held model: the body's own hand piece, in that pose

The second kind gives the wrist in centimetres in the controller's own frame (x along the aim, y left, z up), for a
right hand. While you hold that class, or one built on it, the Avatar does not draw its own hand there and runs the
forearm to that wrist. `main` is the gun hand, `off` the other. No set ships this lump yet.

![What a gun asks of the hand](docs/rig_gunhand.png)

## What you get from each half

| From the Avatar | From Tactical Rig |
|---|---|
| Torso, arms, hands, legs, boots; a head and collar in mirrors | Six holsters, saber spots, the grenade spot, the keyring, the cigarette and its pocket |
| Arms solved to your real hand positions, elbows that bend the right way | The body's heading: it turns with the stick, not with your head, and recenters with both hands to the chest |
| Legs that follow a real crouch and walk under you | The mirror, the held gun shown in map mirrors, the sprite marine kept out of them |
| Parts you cannot see are not drawn | The honest head pitch the torso's fade and the cull both read |
| | The two body signals: blue plates with blue armour, red breathing at low health (Low Health Glow, `rsqtr_vest_low`) |

The Tactical Rig's own torso and helmet are not in this pack (2026-12-21): this body is the only one. Its nine
settings (`rsqtr_vest`, `rsqtr_vest_u`, `rsqtr_vest_style`, `rsqtr_helmet` and the rest) went with it; a value left in
a settings file is ignored. Gun throwing's tracker, retired on 2026-12-14, is gone too. The mod's mirror shows this body.

## Options

Options > Radiant Silvergun Options > RSQ Avatar.

| Row | Default | What it does |
|---|---|---|
| Body | On | Wear the body. Off: nothing of it is drawn. |
| Marine | Doom Slayer | Which marine you are: the Doom Slayer in Praetor armour, or classic Doomguy in black gloves. |
| Torso | On | The torso and, in mirrors, the head. Off: Tactical Rig's own torso comes back. |
| Arms | On | Upper arms and forearms, from your shoulders to your wrists. |
| Hands | On | The body's own gloved hands on your controllers. Turn off with a weapon set that brings its own hands. |
| Legs | On | Legs and boots. They bend when you crouch and step when you walk. |
| Armor Color | On | The suit's green plates turn blue while you wear blue armour. |
| Low Health Pulse | On | Your torso and forearms breathe red when your health is low. |
| Per Pixel Light | Off | Lights shade the body pixel by pixel. Off is faster, and the pick for a Quest. |

Test and Debug holds the fit (eye height, where the torso hangs, how far it fades), the hand's place on the
controller, arm lead, and under Speed: Hide Unseen Parts and View Angle.

## Speed

Built for a Quest first.

- **Parts you cannot see are not drawn.** Each tic every piece is tested against a cone round where your head
  points (your headset's field of view, View Angle, plus 8 degrees). Looking level, the torso and both legs are
  out of view, about two thirds of the triangles; they come in as you look down. A hidden piece is still drawn
  in mirrors. `tools/cull_check.py` checks that the test never hides a vertex that is in view.
- **Cheap light by default.** A dynamic light tints each piece whole, as it tints a sprite, so the shader runs no
  per-pixel light loop over arms that fill your view. Per Pixel Light turns the engine's own model lighting on.
- **About 20,000 triangles in all**, one 1024 texture shared by every piece (a second, the blue skin, only once you
  wear blue armour), no skeleton, no animation data. The low-health pulse adds three draws while it shows.
- **The script** is two arm solves, two leg solves and the cull: on the test machine 70 to 110 microseconds a tic
  (the debug line prints it). It runs 35 times a second, not once a frame.

Measured on the test rig, hands held in front at chest height:

| Looking | Pieces drawn in your view, of 15 |
|---|---|
| Level | 3 |
| 25 degrees down | 7 |
| 50 degrees down | 13 (all but the head and collar, which only mirrors show) |

## What is proven, and where

Everything below was run on the series' test rig (`tools/rig`: the real QuestZDoom 17.3 Android code path built for
Linux, head and hands posed from the console), in a room with a map mirror. **Nothing has been tried in a headset yet.**

| Checked on the rig | Result |
|---|---|
| Loads with Tactical Rig built in, no script errors, no VM aborts | pass |
| Body in first person and whole in a map mirror | pass (`docs/rig_body.png`) |
| Aim, arms wide, hands overhead, real crouch, hand to hip, chest and shoulder | pass (`docs/rig_poses.png`, `docs/rig_reach.png`) |
| The rig's torso stands down; comes back with Torso off; the cigarette pocket sits on the new chest | pass (`docs/rig_with_tactical_rig.png`) |
| Head turned 25 degrees: the body keeps the rig's heading | pass |
| Save, load and map restart leave exactly 15 pieces | pass |
| The cull: level gaze draws 3 pieces and the mirror still shows all; a frame with the cull on is pixel-identical to one with it off | pass (`docs/rig_cull.png`) |
| The hand's angles from the controller's, against a weapon model the engine draws there | pass (`docs/rig_controller_rule.png`) |
| The body's own hand bent by the FBX hand's pose data: five standing poses and a grip Forge2 solved, both hands | pass (`docs/rig_hand_poses.png`) |
| `RSQAVHND`: a gun that draws its own hand (ours stands down, the forearm stays on the wrist) and a gun that asks for a pose | pass (`docs/rig_gunhand.png`) |
| Blue armour turns the plates blue; health 20 breathes red over the torso and forearms | pass (`docs/rig_signals.png`) |

What the rig cannot tell you: how it feels, whether the hands sit right on your real controllers (the Palm sliders
are a first guess), frame rate on a Quest (the rig draws in software), and how the walk cycle reads at real speed.

## Known gaps

- **Weapon sets that draw their own hands** show two pairs until the set ships an `RSQAVHND` lump, or you turn
  Hands off. None of the series' sets ships one yet.
- **Fingertips on a particular gun**: the poses are the FBX hand's, and this suit's fingers are longer (above).
- **Holsters are measured from this body** (2026-12-21): every place on the rig hangs from the point where the
  body's eyes are when it looks level, worked out once a tic with the body itself, so a holster stays on the hip, chest
  or shoulder drawn through a nod, a lean and a crouch. Standing level that is the same point as before, so a place a
  player moved has not moved. Seated, or with the body off, places hang from the head as they did. Rig run only; not
  yet judged in a headset.
- **Net games**: only the player at this machine gets a body, and it is off in a net game unless Net Games is on.
- **No bones.** The first build bent skinned IQM limbs by keyframe. On the rig the renderer never applies an IQM's
  bones (Mesa reports the bone buffer mapped twice), so every piece here is a rigid MD3 and a limb is two of them.
  Elbows and knees are joints between armour plates, which suits this suit.

## Building

    python3 tools/build_all.py Avatar        # or Avatar/build.sh

writes `pk3/RSQ_Avatar.pk3` from this folder alone. Since 2026-12-21 the folder holds everything the pack ships,
its copy of the holster code included (`zscript/rsqtr/`); nothing is taken from `TacticalRig/` at build time.

The models, `MODELDEF.txt` and `zscript/rsqav/consts.zs` are generated:

    python3 Avatar/tools/fbx_poses.py <Forge2 checkout> Avatar    # only to remake tools/handposes.txt
    python3 Avatar/tools/bake.py <RS_Avatar checkout> Avatar
    python3 Avatar/tools/cull_check.py

## Testing on the rig

    python3 Avatar/tools/rigtest/mkroom.py $WORK          # a stand-in IWAD and the mirror room, made from nothing
    RSQ_OUT=$WORK/out python3 tools/build_all.py Avatar
    RIG=<built tools/rig/bin> WORK=$WORK RSQ_OUT=$WORK/out Avatar/tools/rigtest/shot.sh A \
        "0 1.6 0 0 0 0" "0.25 1.3 -0.3 30 0 0" "-0.25 1.3 -0.3 30 0 0" "rsqav_debug 1; wait 140; quit"

`rsqav_bench 1..15` hangs one piece alone in front of you at `rsqav_bench_a/_p/_r`: how the angle rules in
`zscript/rsqav/math.zs` were checked (`docs/rig_bench.png`).

## Credits

`CREDITS.txt`. The body is id Software's Doom Slayer, from the owner's RS_Avatar; the finger poses are the FBX hand's, through Forge2.
