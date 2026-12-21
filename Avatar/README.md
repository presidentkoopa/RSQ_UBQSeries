# RSQ Avatar

A whole body in VR for stock QuestZDoom 17.3: a torso, arms that run from your shoulders to your hands, Forge2's gloved hands,
legs that bend when you crouch and step when you walk, and in mirrors a head. It is solved every tic from the headset
and the two controllers. ZScript and lumps only; no engine changes.

**RSQ_Avatar.pk3 is the new Tactical Rig.** It has RSQ Tactical Rig built in: the holsters, keyring, cigarette,
mirror and recenter are all there, worn on this body. Load it **instead of** RSQ_TacticalRig.pk3, never beside it
(the two define the same classes and the game will not start). RSQ_TacticalRig.pk3 is still built and still works
alone, exactly as before.

![The body on the test rig](docs/rig_body.png)

## The hands are Forge2's hand

One hand everywhere. The Avatar does not wear the body's own gauntlet hands: it wears the FBX hand that every Forge2
weapon set is held in (the same skeleton, the same mesh, the same black fingerless glove), posed and painted by
Forge2's own code and seated on the controller where Forge2 seats it. So a grip Forge2 solves fits these hands with
nothing converted. The hand is real size, in centimetres, so it looks small coming out of the suit's forearm armour.

![The hands on the test rig](docs/rig_hands.png)

### A gun that brings its own hand

A weapon set that draws a hand on its gun says so in a lump named `RSQAVHND`, one line a hand:

    <weapon class>  main|off  <x> <y> <z>

`x y z` is where that hand's wrist is, in centimetres in the controller's own frame (x along the aim, y left, z up),
given for a right hand. While you hold that class, or one built on it, in that hand, the Avatar does not draw its own
hand there and runs the forearm to that wrist: the set's hand, drawn on the gun every frame, is the one hand you see.
`main` is the gun hand, `off` the other. No set ships this lump yet; Forge2 has the numbers and needs to write it.

![A gun that declares its own hand](docs/rig_gunhand.png)

## What you get from each half

| From the Avatar | From Tactical Rig |
|---|---|
| Torso, arms, hands, legs, boots; a head and collar in mirrors | Six holsters, saber spots, the grenade spot, the keyring, the cigarette and its pocket |
| Arms solved to your real hand positions, elbows that bend the right way | The body's heading: it turns with the stick, not with your head, and recenters with both hands to the chest |
| Legs that follow a real crouch and walk under you | The mirror, the held gun shown in map mirrors, the sprite marine kept out of them |
| Parts you cannot see are not drawn | The honest head pitch the torso's fade and the cull both read |
| | The rig torso's two signals, now on this body: blue plates with blue armour, red breathing at low health (the rig's own threshold) |

While the Avatar's torso is worn, the rig's own torso and helmet stand down. Turn **Torso** off in RSQ Avatar and
the rig's torso and helmet come back, with the Avatar's arms and legs still on if you want them.

## Options

Options > Radiant Silvergun Options > RSQ Avatar.

| Row | Default | What it does |
|---|---|---|
| Body | On | Wear the body. Off: nothing of it is drawn. |
| Torso | On | The torso and, in mirrors, the head. Off: Tactical Rig's own torso comes back. |
| Arms | On | Upper arms and forearms, from your shoulders to your wrists. |
| Hands | On | Gloved hands on your controllers, the same hands Forge2 weapon sets use. Turn off with a set that brings other hands. |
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
- **About 32,600 triangles in all.** The body is about 17,800 on one 1024 texture (a second, the blue skin, only once
  you wear blue armour). **The two hands are 7,423 each**, Forge2's game hand as it is, on their own 1024 picture, and
  hands are always in view: they are now the dearest part. Forge2 makes that mesh to a triangle count it is given, so
  a lighter hand for the Quest is one number there. No skeleton, no animation data. The low-health pulse adds three
  draws while it shows.
- **The script** is two arm solves, two leg solves and the cull: on the test machine 70 to 110 microseconds a tic
  (the debug line prints it). It runs 35 times a second, not once a frame.

Measured on the test rig, hands held in front at chest height:

| Looking | Pieces drawn in your view, of 15 |
|---|---|
| Level | 3 |
| 25 degrees down | 7 |
| 50 degrees down | 13 (all but the head and collar, which only mirrors show) |

## What is proven, and where

Pictures other than `rig_body.png` and `rig_hands.png` were taken before the hands became Forge2's and show the earlier gauntlet hands.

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
| Forge2's hand: each finger pose, both hands, on the arms in four poses | pass (`docs/rig_hands.png`) |
| A gun that declares its own hand (`RSQAVHND`), and a gun built on it: the Avatar's hand stands down, the forearm stays on the wrist, the other hand is untouched | pass (`docs/rig_gunhand.png`) |
| Blue armour turns the plates blue; health 20 breathes red over the torso and forearms | pass (`docs/rig_signals.png`) |

What the rig cannot tell you: how it feels, whether the hands sit right on your real controllers (the Palm sliders
are a first guess), frame rate on a Quest (the rig draws in software), and how the walk cycle reads at real speed.

## Known gaps

- **Weapon sets that draw their own hands** show two pairs until the set ships an `RSQAVHND` lump (above), or you
  turn Hands off. None of the series' sets ships one yet.
- **Holsters stay where the rig hangs them.** Standing, they sit on this body's hips, chest and shoulders. In a real
  crouch the body ducks with your head and the holsters keep the rig's own height rule.
- **The mouth cigarette in mirrors** is placed for the rig's helmet, a little lower than this head's mouth.
- **Net games**: only the player at this machine gets a body, and it is off in a net game unless Net Games is on.
- **No bones.** The first build bent skinned IQM limbs by keyframe. On the rig the renderer never applies an IQM's
  bones (Mesa reports the bone buffer mapped twice), so every piece here is a rigid MD3 and a limb is two of them.
  Elbows and knees are joints between armour plates, which suits this suit.

## Building

    python3 tools/build_all.py Avatar        # or Avatar/build.sh

writes `pk3/RSQ_Avatar.pk3`: this folder laid over TacticalRig exactly as that mod ships. Lumps both have are merged
at build time (`merge()` in tools/build_all.py), so neither folder holds a copy of the other's text.

The models, `MODELDEF.txt` and `zscript/rsqav/consts.zs` are generated, the hands first:

    $F2PY Avatar/tools/bake_hands.py <Forge2 checkout> Avatar     # Blender's Python, from Forge2's setup.sh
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

`CREDITS.txt`. The body is id Software's Doom Slayer, from the owner's RS_Avatar; the hands are Forge2's.
