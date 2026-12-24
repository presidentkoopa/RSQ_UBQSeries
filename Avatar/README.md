<p align="center"><img src="../design/readme_art/mods/avatar_title.gif" alt="RSQ Avatar"></p>

# RSQ Avatar

<p align="center"><b>Look down. You have a body. It has arms, hands, legs, holsters, 36 outfits, and a middle finger.</b></p>

<a name="contents"></a>
<p align="center"><img src="docs/avatar_outfits_hero.jpg" alt="Nine of the outfits on the two marines, drawn from the mod's own models" width="1000"></p>

<p align="center"><a href="#the-body"><b>The body</b></a> &middot; <a href="#36-outfits"><b>36 outfits</b></a> &middot; <a href="#your-hands"><b>Your hands</b></a> &middot; <a href="#the-quick-kick"><b>The quick kick</b></a> &middot; <a href="#what-your-body-does-by-itself">What your body does</a> &middot; <a href="#what-happens-on-your-arms">On your arms</a> &middot; <a href="#holsters">Holsters</a> &middot; <a href="#with-fists-and-a-saw">With fists and a saw</a> &middot; <a href="#with-other-mods">Other mods</a> &middot; <a href="#options">Options</a> &middot; <a href="#for-modders">For modders</a> &middot; <a href="#tested-and-not-tested">Tested</a> &middot; <a href="#credits">Credits</a></p>

| | |
|---|---|
| **Download** | [RSQ_Avatar.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Avatar.pk3), and [RSQ_Avatar_Skins.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Avatar_Skins.pk3) for the outfits |
| **Plays on** | Stock QuestZDoom 17.3, on a Quest or in PC VR. Script and lumps only: no engine changes |
| **Needs** | Nothing else |
| **Load it instead of** | RSQ_TacticalRig.pk3, never beside it: the whole Rig is built in |
| **What it is** | You, in the game: a body worked out from your headset and two controllers |

**The outfits are a second file.** Load [RSQ_Avatar_Skins.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Avatar_Skins.pk3) with it for the 29 painted ones (48 MB). The six that move work without it.

**New on 2026-12-24:** the outfits, the hands, the kick, what your body does by itself, what happens on your arms, and real holsters on the body. All of it passed the test rig. The arms and hands have been worn in a headset; the new things have not been yet.

Every picture on this page is drawn from the mod's own models and skins, not from inside a headset.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="the-body"></a><img src="../design/readme_art/heads/avatar/the-body.gif" alt="The body" height="44">

- **A torso, arms from your shoulders to your hands, gauntlets, legs and boots.** In mirrors, a head too.
- **Your arms go where your arms go.** Shoulder to hand is solved from where your controllers really are, with elbows that bend the right way, and it learns how long your arms are.
- **Your legs are yours.** They bend when you really crouch and step when you walk.
- **Two marines,** switched while you play: the **Doom Slayer** in Praetor armour, or classic **Doomguy** in black gloves.
- **Damage you can see.** Blood, cuts and scratches come up on your skin as your health drops and go as it rises. No two sides match.
- **Armor you can see.** The green plates turn blue with blue armour.
- **Shine.** Sweat, leather, metal and wet blood catch the light as you move.
- **Low health:** your torso and arms breathe red.
- **A real mirror on any plain wall.** Face the wall, pick Wall Mirror, and look at yourself.
- **It stays out of your view.** Look level and only your arms are drawn. Look down and the rest is there.

<p align="center"><img src="docs/two_marines.jpg" alt="The two marines, front and back" width="760"></p>

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="36-outfits"></a><img src="../design/readme_art/heads/avatar/36-outfits.gif" alt="36 outfits" height="44">

One row in the menu, changed while you play. They go on **everything**: arms, empty hands, legs, and the body in the mirror, and the hand on your gun and your shield in a weapon set made for them. Your blood and damage show on them too.

- **Doom's own:** Indigo, Brown and Red (co-op players 2 to 4), 1993, Doom 64, Nightmare, Invulnerable, UAC Security, Radiation Suit, Baron, Cacodemon.
- **Old friends:** Colonial, Arctic, Castle Guard, Night Hunter, Trooper, Plumber.
- **Just silly:** Hazard Tape, Hi-Vis, **Santa**, Bones, Harlequin, Colour Bars, Neon, Cow, Solid Gold, Plastic Army Man, Handheld, Hologram.
- **Six that move:** On Fire, Lightning, Acid, Berserk, Glitch, Living Gold.

<p align="center"><img src="docs/avatar_outfits_slayer.jpg" alt="All 36 outfits on the Doom Slayer" width="900"></p>
<p align="center"><img src="docs/avatar_outfits_doomguy.jpg" alt="All 36 outfits on Doomguy" width="900"></p>
<p align="center"><img src="docs/avatar_santa.jpg" alt="Santa, on both marines" width="380"></p>

The first 29 after your own are the ones Rip Van Tear wears in [RSQ Companion](../Companion/README.md), so you can match him.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="your-hands"></a><img src="../design/readme_art/heads/avatar/your-hands.gif" alt="Your hands" height="44">

An empty hand is a hand, not a picture of one.

<p align="center"><img src="docs/avatar_hand_poses.jpg" alt="The hand's poses: open, at ease, fist, point, pinch, the finger, thumbs up" width="1000"></p>

| Do this with an empty hand | What happens |
|---|---|
| Grip | It points |
| Trigger | Thumb and finger pinch |
| Grip and trigger | A fist |
| Reach for a wall, a door, a crate, or your own chest | It stops there and lies flat, palm down. It does not go through |
| Hold it over a full holster | The fingers spread, ready to draw |
| Grip with your palm to your own face | **The finger.** You say something rude, everyone near hears it, and the monster in front of you takes it personally: faster and angrier from then on. One button does it too |
| Hold a fist out, thumb up | **Thumbs up.** Your Companion takes it as a yes |
| Point, then pull the trigger | **Finger gun.** Bang. What you aimed at looks round. It hurts nobody |

Holding a gun in the other hand? Keep the two about half a metre apart. Closer than that, a grip steadies the gun.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="the-quick-kick"></a><img src="../design/readme_art/heads/avatar/the-quick-kick.gif" alt="The quick kick" height="44">

Brutal Doom's kick, with **your own leg**. Right stick down in RSQ Controls. Your guns stay up and keep firing.

| Kick | Damage | With berserk |
|---|---|---|
| Standing: a straight boot. You stand still for it | 14 | 62 |
| In the air: a flying kick that carries you forward | 55 | 95 |
| Ducked: a slide that hits all the way | 4 or 5 a tic | |

It knocks light monsters off their feet, makes noise, and does not hit friends. It stands down when Brutal Doom is loaded, because that has its own.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="what-your-body-does-by-itself"></a><img src="../design/readme_art/heads/avatar/what-your-body-does-by-itself.gif" alt="What your body does by itself">

No buttons. Each has its own switch.

| | |
|---|---|
| **It lives** | It breathes, flinches from where you were hit, bends its knees when you land and leans as you strafe |
| **Listen** | Cup an empty hand to your ear and hear what is near, from where it is |
| **Look far** | Put a flat hand over your brow and far monsters in sight get a mark |
| **Hold the wound** | At low health, a hand on your chest quiets the red pulse. It does not heal |
| **Wipe off blood** | Rub your arm or chest and the blood comes off, until you are hurt again |
| **Shoulder tuck** | Pull a gun in to your shoulder and your elbow tucks in under it |
| **Nod and shake** | Look at your Companion: nod and he comes, shake your head and he stays |

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="what-happens-on-your-arms"></a><img src="../design/readme_art/heads/avatar/what-happens-on-your-arms.gif" alt="What happens on your arms">

Things that happen to you show on you.

<p align="center"><img src="docs/avatar_arm_looks.jpg" alt="The arm in each look: berserk, level up, near death, fire, lightning, acid, invulnerable" width="1000"></p>

- **Berserk:** glowing veins that beat with your heart, strongest just after you take it.
- **Level up** ([Gun Bonsai VR](../GunBonsaiOffhandVR/README.md)): a white flash runs down the arm whose gun levelled.
- **Near death:** under a quarter of your health your arms glitch. Lower still, they tear.
- **Fire, lightning, acid** (Gun Bonsai VR): an element on your gun creeps up the arm that holds it, further the longer you hold it.
- **Invulnerable:** you turn to gold, and flicker when it is about to run out.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="holsters"></a><img src="../design/readme_art/heads/avatar/holsters.gif" alt="Holsters" height="44">

The whole of [RSQ Tactical Rig](../TacticalRig/README.md), hung on this body.

- **Six holsters:** both hips, both sides of the chest, over each shoulder. Grip to put a gun away, grip to draw it. Each hand on its own.
- **Real holsters on your legs, chest and back,** with your guns hanging in them, instead of rings in the air.
- **Holstered guns in high or low detail.** High is the very gun you hold. Low is the pick for a Quest.
- **A gun stays where you put it.** Put it in any empty holster and that one is its own from then on.
- **Your guns stay on you** from one map to the next, and through a save.
- **Ammo light and count** on a full holster: green, yellow or red.
- **Places for the rest:** the grenade pouch, the ammo pouch, sabers, the whip, flares.
- **The keyring:** the keys you carry hang on your belt. Take them and touch a locked door.
- **Cigarettes:** a pocket on your chest, a Zippo, and slow time when you flick it away.
- **Fits you:** it measures your height, works seated, and you can grip a holster and carry it where you want it. Four saved layouts.
- **In the wrong place?** Bring both hands to your chest.

How each of these works, press by press: [the Tactical Rig page](../TacticalRig/README.md#how-to-play).

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="with-fists-and-a-saw"></a><img src="../design/readme_art/heads/avatar/with-fists-and-a-saw.gif" alt="With fists and a saw" height="44">

**All of this is in RSQ_Avatar.pk3:** the body, [RSQ Melee](../Melee/README.md) and [RSQ ShieldSaw](../ShieldSaw/README.md), as one. One file, plus one with the outfits.

- **Your fists are his fists.** Punch with the marine's own hands. The head takes 1.8 times the damage. Catch a monster winding up and it is three times, and he freezes.
- **The Headlock:** grab one with your off hand and punch it. The third one sends him flying.
- **Ground Pound**, and doors and switches you punch. Never the exit.
- **The ShieldSaw in his own hand, on his own arm.** It stops fireballs, bullets and claws. Hold the left trigger to ring targets, let go in the swing to throw it. It cuts each one and comes back to your hand.
- **Reload with the saw up:** flick the gun down.
- **Put the saw away** and what you held before is back in that hand.

Load it **without** RSQ_Melee.pk3 and RSQ_ShieldSaw.pk3, and without RSQ_Avatar.pk3 when your weapon set has the Avatar in it: a second copy stops the game at the start.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="with-other-mods"></a><img src="../design/readme_art/heads/avatar/with-other-mods.gif" alt="With other mods" height="44">

| Mod | What the two do together |
|---|---|
| **Vanilla Doom VR** | The marine's hands on every gun, his arms on them |
| **BD22 VR Reloaded** | The same, with [RSQ_Avatar_BD22.pk3](bd22/README.md) after both |
| **RSQ Companion** | Nod, shake your head, thumbs up. Rip wears the same bodies and the same outfits |
| **RSQ Gun Bonsai VR** | Level-ups and elements show on your arms |
| **RSQ Controls** | The kick on the right stick, the finger on a stick clicked twice |
| **RSQ TacticalRig** | **Never together.** It is already in here |
| **Little Mac, Simon Belmont, Jones, B.J.** | Their own packs wear this same body and holsters. [docs/STANDARD.md](docs/STANDARD.md) |

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/avatar/options.gif" alt="Options" height="44">

Options > Radiant Silvergun Options > RSQ Avatar. The features on this page are on when you start, and every row has a tip.

| Front page | Default | What it does |
|---|---|---|
| Body | On | Wear the body |
| Marine | Doom Slayer | The Doom Slayer or Doomguy |
| Outfit | Your Own | One of the 36 |
| Show Damage | On | Blood and wear as your health drops |
| Hand Signs | On | [The finger, thumbs up, finger gun](#your-hands) |
| Quick Kick | On | [The kick](#the-quick-kick) |
| Holsters | On | Guns hang on you |
| Holsters On The Body | On | Real holsters, not rings in the air |
| Holstered Guns | High Poly | Low Poly is the pick for a Quest |
| Cigarettes | On | The pocket on your chest |
| Seated | Off | You play sitting down |
| Measure Height | | Fits the holsters to you |
| Move Holsters by Hand | Off | Grip one, carry it, let go |
| Wall Mirror | | Makes the wall in front of you a mirror |
| Test and Debug | | Everything else |
| Reset All | | Everything back to its default. Asks first |

**Test and Debug** has a switch for each hand pose, each gesture, each look on your arms, Shine, Armor Color, Living Body, Ammo Pouch and Keyring; then holster places and sizes, saved layouts, the fit of the body, the cigarette's numbers and speed.

# For modders

**Put a skin on the player from your own mod,** as loot, a prize or an unlock: your pictures in your pack and one setting. Nothing of this mod is changed.
[SKINS_FROM_ANOTHER_MOD.md](SKINS_FROM_ANOTHER_MOD.md).

**Put this body's hands on your weapon set:** [docs/FOR_WEAPON_SETS.md](docs/FOR_WEAPON_SETS.md).

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="the-finger-poses-the-fbx-hands-poses"></a><img src="../design/readme_art/heads/avatar/the-finger-poses-the-fbx-hands-poses.gif" alt="The finger poses, the FBX hand's poses">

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
forearm to that wrist. `main` is the gun hand, `off` the other. Vanilla Doom VR and RSQ_Avatar_BD22.pk3 use it.

![What a gun asks of the hand](docs/rig_gunhand.png)

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="speed"></a><img src="../design/readme_art/heads/avatar/speed.gif" alt="Speed" height="44">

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

- **The outfits are in a file of their own,** so a weapon pack does not grow with them, and only the one you wear is loaded.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="tested-and-not-tested"></a><img src="../design/readme_art/heads/avatar/tested-and-not-tested.gif" alt="Tested and not tested">

**The test rig** is the real QuestZDoom 17.3 built for Linux, with the head and hands driven by a script. It cannot say how anything feels.

| | |
|---|---|
| **Worn in a headset** | The arms and hands, in Vanilla Doom VR (2026-12-23) |
| **Run on the rig, 2026-12-24** | One scripted run through 68 checks, all passing: outfits on both marines with their 2,842 picture names, every hand sign, all three kicks, every arm look, holstering with both hands, the menu, punches, the Headlock, the saw blocking, ringing, thrown and caught, reloads with the saw up, a change of map, a save and a load |
| **Not tested** | How the new features feel. Speed on a Quest. Long play. Twenty of the series' mods were loaded and played together for half a minute, and the BD22 add-on, both clean |

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="known-gaps"></a><img src="../design/readme_art/heads/avatar/known-gaps.gif" alt="Known gaps" height="44">

- **Weapon sets that draw their own hands** and do not know this body show two pairs. Turn Hands off in Test and Debug.
- **The hands on the guns** keep their own colours under an outfit in RSQ_Avatar_BD22.pk3 and in a Vanilla Doom VR older than the next one. The separate RSQ_ShieldSaw.pk3 keeps its own glove.
- **In a mirror,** a hand holding a gun can show its own colours and not the outfit's.
- **A level-up look needs Gun Bonsai VR,** and that has no frost: its shock is the lightning.
- **Net games:** only you have a body, on your own machine, and it is off unless Net Games is on. The kick is single player.
- **No bones.** The body is fifteen stiff pieces that meet at the joints of the armour. The engine does not bend a model while it runs the way this would need.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="building"></a><img src="../design/readme_art/heads/avatar/building.gif" alt="Building" height="44">

    python3 tools/build_all.py Avatar        # or Avatar/build.sh

writes `pk3/RSQ_Avatar.pk3`: this folder, with `Melee/` and `ShieldSaw/` put in (`tools/for_sets.py`). Since 2026-12-21 the folder holds everything the pack ships,
its copy of the holster code included (`zscript/rsqtr/`); nothing is taken from `TacticalRig/` at build time.

The models, `MODELDEF.txt` and `zscript/rsqav/consts.zs` are generated:

    python3 Avatar/tools/fbx_poses.py <Forge2 checkout> Avatar    # only to remake tools/handposes.txt
    python3 Avatar/tools/bake.py <RS_Avatar checkout> Avatar
    python3 Avatar/tools/cull_check.py

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="testing-on-the-rig"></a><img src="../design/readme_art/heads/avatar/testing-on-the-rig.gif" alt="Testing on the rig" height="44">

    python3 Avatar/tools/rigtest/mkroom.py $WORK          # a stand-in IWAD and the mirror room, made from nothing
    RSQ_OUT=$WORK/out python3 tools/build_all.py Avatar
    RIG=<built tools/rig/bin> WORK=$WORK RSQ_OUT=$WORK/out Avatar/tools/rigtest/shot.sh A \
        "0 1.6 0 0 0 0" "0.25 1.3 -0.3 30 0 0" "-0.25 1.3 -0.3 30 0 0" "rsqav_debug 1; wait 140; quit"

`rsqav_bench 1..15` hangs one piece alone in front of you at `rsqav_bench_a/_p/_r`: how the angle rules in
`zscript/rsqav/math.zs` were checked (`docs/rig_bench.png`).

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/avatar/credits.gif" alt="Credits" height="44">

Everything and everyone: [CREDITS.txt](CREDITS.txt).

- **id Software:** the Doom Slayer and Doomguy. **pechenko** and **lillwasa:** the two player models, out of the owner's RS_Avatar.
- **Ermac** (iAmErmac): the idea of wearing your holsters, from his Virtual Tactical Vest, and the ShieldSaw's way into Doom VR.
- **Brutal Doom 22** (Sergeant Mark IV): the kick, the finger, and their sounds.
- **RSQ Companion:** the 30 outfits. **RSQ FX Lab: Guns:** the looks on your arms.
- **Emawind and Team Beef:** QuestZDoom.
- **presidentkoopa:** the body's direction, every idea on this page, and the headset.
