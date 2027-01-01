<p align="center"><img src="../design/readme_art/mods/avatar_title.gif" alt="RSQ Avatar"></p>

# RSQ Avatar

**Look down. You have a body.** Arms, hands and legs that move the way yours do, on one of two marines: the Doom Slayer or classic Doomguy.
Your guns hang on it, your fists hit with it, a shield with a saw in its rim sits on its arm, and it bleeds when you do.

**It is you**

- **Your arms go where your arms go,** shoulder to hand, with elbows that bend the right way.
- **Your legs are yours.** They bend when you crouch and step when you walk.
- **Your empty hands are hands.** They point, pinch, make a fist, and lie flat on a wall instead of going through it.
- **It lives.** It breathes, flinches from where you were hit, gives at the knees when you land and leans as you strafe.
- **You see the damage.** Blood and cuts come up as your health drops, and you can wipe them off.
- **Look in a mirror and there you are.** Any plain wall can be one.

**It fights**

- **Punch with your own fists.** Hit the head for more. Catch a monster winding up and it is three times the damage.
- **Monster Grab:** hold one with your off hand and punch it. The third punch sends it flying.
- **Slam both fists down** and everything near you leaves the floor.
- **Kick with your own leg:** standing, flying, or sliding. Your guns keep firing.
- **The ShieldSaw** blocks fireballs, bullets and claws and sends the shots back. Throw it, and it cuts through up to five monsters and comes home.
- **Distance Grab.** Point your palm at a thing across the room, flick your wrist, and it flies to your hand.

**It carries your things**

- **Six holsters:** both hips, both sides of the chest, over each shoulder, with your real guns hanging in them.
- **Your keys, a grenade, spare ammo,** and a pocket of cigarettes. With [RSQ SlowMo](../SlowMo/README.md), smoking one slows time down.

**It has manners, or none**

- **Give a monster the finger.** It takes it personally.
- **Thumbs up, a nod or a shake of the head,** and your [Companion](../Companion/README.md) knows what you mean.
- **Cup a hand to your ear** and hear what is near. **Hand over your brow,** and far monsters are marked.

**Dress it**

- **36 looks for each marine,** from Doom 64 to Santa to Solid Gold. Six of them move.
- **What happens to you shows on your arms:** berserk veins, fire creeping up from a burning gun, gold when nothing can hurt you.

**[Download RSQ_Avatar.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Avatar.pk3)**. The body, the fists, the shield and the holsters, in one file. It needs no other mod.

**[Download RSQ_Avatar_Skins.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Avatar_Skins.pk3)**. The 29 painted outfits. Load it with the Avatar.

**Do not load it beside** RSQ_TacticalRig, RSQ_Melee, RSQ_ShieldSaw, RSQ_DistanceGrab, or a weapon set that already has the Avatar inside. A second copy stops the game at the start.

Plays on QuestZDoom 17.3, in a headset. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/avatar/contents.gif" alt="Contents" height="44">

**For players**

1. [What you need](#what-you-need)
2. [The body](#the-body)
3. [Your hands](#your-hands)
4. [What your body does by itself](#what-your-body-does-by-itself)
5. [With fists and a saw](#with-fists-and-a-saw)
6. [The ShieldSaw](#the-shieldsaw)
7. [The quick kick](#the-quick-kick)
8. [Holsters](#holsters)
9. [36 outfits](#36-outfits)
10. [What happens on your arms](#what-happens-on-your-arms)
11. [With other mods](#with-other-mods)
12. [Options](#options)

**The deep dive**

13. [How it works](#how-it-works)
14. [Every move exactly](#every-move-exactly)
15. [Speed](#speed)
16. [Tested and not tested](#tested-and-not-tested)
17. [Known gaps](#known-gaps)
18. [For modders](#for-modders)
19. [The finger poses, the FBX hand's poses](#the-finger-poses-the-fbx-hands-poses)
20. [Building](#building)
21. [Testing on the rig](#testing-on-the-rig)
22. [Files](#files)
23. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="what-you-need"></a><img src="../design/readme_art/heads/avatar/what-you-need.gif" alt="What you need" height="44">

- **QuestZDoom 17.3** and a headset with two controllers. On a flat screen there is nothing to see it with.
- **RSQ_Avatar.pk3.** On its own it works with Doom's guns.
- **RSQ_Avatar_Skins.pk3** for the painted outfits. Without it your own colors and the six moving looks still work.
- **[RSQ Controls](../Controls/README.md)** sets the buttons for you: the kick, the shield and Reset Avatar.

**Without RSQ Controls, bind these yourself** under Options > Customize Controls:

| Key | What it does | Set by RSQ Controls |
|---|---|---|
| Quick Kick | Your own leg | Yes: right stick down |
| ShieldSaw | Draws the shield, puts it away, calls it back | Yes |
| Reset Avatar | Puts your whole body right: turn, height, arms | Yes |
| The Finger | The rude sign, without having to make it | No: bind it. A stick clicked twice is Brutal Doom's own |
| Wall Mirror | The wall in front of you is a mirror | No: bind it, or use the menu |

**The first minute.** Stand up straight, look ahead, and the holsters fit themselves to your height. If the body sits wrong, bring both hands to your chest, or press Reset Avatar.

**Your main hand's grip.** As QuestZDoom comes, it uses the main hand's grip as a shift key and tells no mod about it. So the main hand holsters and draws with **Use (A)**, and the signs and finger poses that need a grip are the off hand's.
Want them on both hands? Turn off Secondary Button Mappings in the VR options. That also changes your other buttons.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="the-body"></a><img src="../design/readme_art/heads/avatar/the-body.gif" alt="The body" height="44">

- **A torso, arms from your shoulders to your hands, gauntlets, legs and boots.** In mirrors, a head too.
- **Your arms go where your arms go.** Shoulder to hand is solved from where your controllers really are, with elbows that bend the right way, and it learns how long your arms are. Your elbows go round your chest plate, not through it.
- **Your legs are yours.** They bend when you really crouch and step when you walk.
- **Two marines,** switched while you play: the **Doom Slayer** in Praetor armor, or classic **Doomguy** in black gloves.
- **Damage you can see.** Blood, cuts and scratches come up on your skin as your health drops and go as it rises. No two sides match.
- **Armor you can see.** The green plates turn blue with blue armor.
- **Shine.** Sweat, leather, metal and wet blood catch the light as you move.
- **Low health:** your torso and arms breathe red.
- **A real mirror on any plain wall.** Face the wall, pick Wall Mirror, and look at yourself.
- **It stays out of your view.** Look level and only your arms are drawn. Look down and the rest is there.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="your-hands"></a><img src="../design/readme_art/heads/avatar/your-hands.gif" alt="Your hands" height="44">

An empty hand is a hand, not a picture of one.

| Do this with an empty hand | What happens |
|---|---|
| Nothing | It is open, at ease |
| Grip | It points |
| Trigger | Thumb and finger pinch |
| Grip and trigger | A fist |
| Reach for a wall, a door, a crate, or your own chest | It stops there and lies flat, palm down. It does not go through |
| Hold it over a full holster | The fingers spread, ready to draw |
| Grip with your palm to your own face | **The finger.** You say something rude, everyone near hears it, and the monster in front of you takes it personally: faster and angrier from then on. It can be a button too |
| Hold a fist out, thumb up, and keep it still | **Thumbs up.** Your Companion takes it as a yes |
| Point, then pull the trigger | **Finger gun.** Bang. What you aimed at looks round. It hurts nobody |

Holding a gun in the other hand? Keep the two about half a meter apart. Closer than that, a grip steadies the gun.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="what-your-body-does-by-itself"></a><img src="../design/readme_art/heads/avatar/what-your-body-does-by-itself.gif" alt="What your body does by itself">

No buttons. Each has its own switch.

| | |
|---|---|
| **It lives** | It breathes, harder after a run or when you are badly hurt. It flinches from where you were hit, bends its knees when you land and leans as you strafe |
| **Listen** | Cup an empty hand to your ear and hear the five nearest monsters, one after another, each from where it is |
| **Look far** | Put a flat hand over your brow and far monsters in sight get a mark. It does not zoom |
| **Hold the wound** | At low health, a hand on your chest quiets the red pulse. It does not heal |
| **Wipe off blood** | Rub your arm or chest and the blood comes off, until you are hurt again |
| **Shoulder tuck** | Pull a gun in to your shoulder and your elbow tucks in under it |
| **Nod and shake** | Look at your Companion: nod and he comes, shake your head and he stays |

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="with-fists-and-a-saw"></a><img src="../design/readme_art/heads/avatar/with-fists-and-a-saw.gif" alt="With fists and a saw" height="44">

**[RSQ Melee](../Melee/README.md), [RSQ ShieldSaw](../ShieldSaw/README.md) and [RSQ Distance Grab](../DistanceGrab/README.md) are built in.** You punch with the marine's own hands, and he wears the shield on his own arm.

| Do this | What happens |
|---|---|
| Swing a fist into a monster | 10 damage, up to 20 the faster you swing. Berserk: five times that |
| Hit the head | 1.8 times the damage |
| Hit a monster that is winding up to attack | Three times the damage, and it freezes for a moment. A boss takes the damage but does not freeze |
| Punch upward | An uppercut: it leaves the ground |
| Grip a monster with your off hand | **Monster Grab.** You hold it in front of you for 3 seconds. Nothing much heavier than a Pinky |
| Punch the one you hold, three times | Each punch is harder, and the third sends it flying into the others |
| Let go of the grip in the middle of a swing | You throw it. Let go with a slow hand and it just drops |
| Slam both fists down | **Ground Pound:** a shockwave round you |
| Thrust both hands forward | **Clear Out:** everything in front of you is shoved back |
| Shove with the gun in your main hand | It pushes monsters away. No damage |
| Punch a monster into a wall | It hits the wall too, for more damage |
| Punch a switch or a door | It works, but never the exit. You can also grab a door and lift it |

Monster Grab is called **Headlock** in the RSQ Melee menu. Every number and the rest of the moves: [the Melee page](../Melee/README.md#how-to-play). Left out here: the boxing gloves, and the stock and pistol blows of BD22 VR's guns.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="the-shieldsaw"></a><img src="../design/readme_art/heads/avatar/the-shieldsaw.gif" alt="The ShieldSaw" height="44">

You have it from the start of the game, put away. The ShieldSaw key puts it in your off hand. The key again puts it away, and what you held before is back.

| Do this | What happens |
|---|---|
| Hold it between you and a shot | Nothing gets through, and the shot flies back |
| Move it into the blow as it lands | A perfect block: the shot goes back faster, a claw's owner is thrown back |
| Shove it into a monster | A bash: 10 to 40 damage, and the monster is thrown back |
| Hold the off hand's trigger | The saw runs. Hold it against a monster and it grinds |
| Keep the trigger held and point at monsters | Each gets a ring, five at the most |
| Swing and let go of the trigger | It flies to each ringed monster in turn, then home. Small ones it cuts in two |
| Hold your hand out as it comes back | You catch it |
| Flick your gun down with the shield up | The gun reloads, if it is one that can |

Every number: [the ShieldSaw page](../ShieldSaw/README.md#how-to-play).

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="the-quick-kick"></a><img src="../design/readme_art/heads/avatar/the-quick-kick.gif" alt="The quick kick" height="44">

Brutal Doom's kick, with **your own leg**. Right stick down with RSQ Controls, or bind Quick Kick. Your guns stay up and keep firing.

| Kick | Damage | With berserk |
|---|---|---|
| Standing: a straight boot. You stand still for it | 14 | 62 |
| In the air: a flying kick that carries you forward | 55 | 95 |
| Ducked: a slide that hits all the way | 4 or 5 a tic | |

It knocks light monsters off their feet, makes noise, and does not hit friends. It stands down when Brutal Doom is loaded, because that has its own.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="holsters"></a><img src="../design/readme_art/heads/avatar/holsters.gif" alt="Holsters" height="44">

The whole of [RSQ Tactical Rig](../TacticalRig/README.md), hung on this body.

- **Six holsters:** both hips, both sides of the chest, over each shoulder. **Off hand:** grip to put a gun away, grip to draw it. **Main hand:** the same with Use (A), or with its grip if you [set that up](#what-you-need).
- **Real holsters on your legs, chest and back,** with your guns hanging in them, instead of rings in the air.
- **No body wanted?** Load it all the same and set Body to Off: you have the Marine's hands and forearms on everything, and the fists, the grabbing, the shield and the holsters stay.
- **Sabers and tools on the armor.** The sabers hang on your front hips, and the whip, the flare gun and the flashlight on your body, in place of rings in the air. Menu: Sabers And Tools On The Body.
- **Holstered guns in high or low detail.** High is the very gun you hold. Low is the pick for a Quest.
- **A gun stays where you put it.** Put it in any empty holster and that one is its own from then on.
- **Swap at once.** Bring a gun to another gun's holster and that one comes to your hand.
- **Your guns stay on you** from one map to the next, and through a save.
- **Ammo light** on a full holster: green, yellow or red. The number of rounds too, if you turn on Ammo Count.
- **Places for the rest:** the grenade pouch, the ammo pouch, sabers, the whip, flares. Each needs the mod it belongs to.
- **The keyring:** the keys you carry hang on your belt. Turn on Keys Open Doors to take them in your hand and touch a locked door.
- **Cigarettes:** a pocket on your chest and a Zippo. Smoke one, and as you flick it away you are hard to kill and never reload for 15 seconds. With [RSQ SlowMo](../SlowMo/README.md) loaded, time slows down as well.
- **Fits you:** it measures your height, works seated, and you can grip a holster and carry it where you want it. Four saved layouts.
- **In the wrong place?** Bring both hands to your chest.

How each of these works, press by press: [the Tactical Rig page](../TacticalRig/README.md#how-to-play).

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="36-outfits"></a><img src="../design/readme_art/heads/avatar/36-outfits.gif" alt="36 outfits" height="44">

One row in the menu, changed while you play. They go on **everything**: arms, empty hands, legs, and the body in the mirror, and the hand on your gun and your shield in a weapon set made for them. Your blood and damage show on them too.

- **Your own:** the marine as he is. That is number one of the 36.
- **Doom's own:** Indigo, Brown and Red (co-op players 2 to 4), 1993, Doom 64, Nightmare, Invulnerable, UAC Security, Radiation Suit, Baron, Cacodemon.
- **Old friends:** Colonial, Arctic, Castle Guard, Night Hunter, Trooper, Plumber.
- **Just silly:** Hazard Tape, Hi-Vis, **Santa**, Bones, Harlequin, Colour Bars, Neon, Cow, Solid Gold, Plastic Army Man, Handheld, Hologram.
- **Six that move:** On Fire, Lightning, Acid, Berserk, Glitch, Living Gold.

The 29 painted ones are in **RSQ_Avatar_Skins.pk3**. Without that file they show your own colors. The six that move are in the Avatar itself.

The painted ones are what Rip Van Tear wears in [RSQ Companion](../Companion/README.md), so you can match him.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="what-happens-on-your-arms"></a><img src="../design/readme_art/heads/avatar/what-happens-on-your-arms.gif" alt="What happens on your arms">

Things that happen to you show on you.

- **Berserk:** glowing veins that beat with your heart, strongest just after you take it.
- **Level up** ([Gun Bonsai VR](../GunBonsaiOffhandVR/README.md)): a white flash runs down the arm whose gun leveled.
- **Near death:** under a quarter of your health your arms glitch. Lower still, they tear.
- **Fire, lightning, acid** (Gun Bonsai VR): an element on your gun creeps up the arm that holds it, further the longer you hold it.
- **Invulnerable:** you turn to gold, and flicker when it is about to run out.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="with-other-mods"></a><img src="../design/readme_art/heads/avatar/with-other-mods.gif" alt="With other mods" height="44">

| Mod | What the two do together |
|---|---|
| **[RSQ Controls](../Controls/README.md)** | The buttons: the kick, the shield, Reset Avatar |
| **[RSQ Companion](../Companion/README.md)** | Nod, shake your head, thumbs up. Rip wears the same bodies and the same outfits |
| **[RSQ Gun Bonsai VR](../GunBonsaiOffhandVR/README.md)** | Level-ups and elements show on your arms |
| **[RSQ SlowMo](../SlowMo/README.md)** | A cigarette slows time. The holsters ride up when you are down |
| **BD22 VR Reloaded** | The marine's hands on every gun, his arms on them, with [RSQ_Avatar_BD22.pk3](bd22/README.md) after both |
| **Vanilla Doom Guns 0.99.4, Weapons of Saturn 2.15.11** | The marine's hands on every gun. Load the set first, then RSQ Avatar |
| **RSQ Tactical Rig, RSQ Melee, RSQ ShieldSaw, RSQ Distance Grab** | **Never together.** All four are already in here |
| **Little Mac, Simon Belmont, Jones, B.J.** | Their own packs wear this same body and holsters. [docs/STANDARD.md](docs/STANDARD.md) |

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

**Fists and shield have pages of their own** beside it: RSQ Melee (Real Melee, Headlock, Wall Splat, Ground Pound, Clear Out, Gun Butt Shove, Lift Doors, Punch Switches) and RSQ ShieldSaw (Start in Hand, Shield Size).

**On a Quest,** if it stutters: Holstered Guns to Low Poly first, then Shine off.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>


# The deep dive

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="how-it-works"></a><img src="../design/readme_art/heads/avatar/how-it-works.gif" alt="How it works" height="44">

**Fifteen stiff pieces.** The body is cut at the joints of the armor: head, collar and torso, then an upper arm, forearm and hand for each arm, and a thigh, shin and foot for each leg. Each is a plain model placed 35 times a second, and the engine glides it in between. Stock QuestZDoom does not bend a model on its bones while it runs, so nothing here asks it to.

**Your arms are worked out, not played back.** The engine gives the true place of your head and both controllers. From the shoulder to the hand there is one way for an arm of your length to bend, and that is the arm you see (`handler.zs`, `math.zs`). It learns your reach as you play, up to 8 percent longer than the marine's own.

**The body is not the head.** Look round and the holsters stay by your hips. Turn with the stick and they turn with you, exactly. The torso follows your head, and holds still while you look down or have a hand in a holster (`zscript/rsqtr/body.zs`).

**Looking down,** the body stands 12 cm further back, because your eyes would otherwise be inside its chest. So you see chest, belt and boots.

**The wall mirror is the engine's own mirror,** the kind a map maker can place, put on the wall you face. It has depth in a headset and shows you, your guns and the room. One at a time, because the room is drawn twice (`wallmirror.zs`).

**The skin** is changed by picture, not by drawing on it, so it costs nothing in between. The left arm is always one step less hurt than the right, so the two never match (`skins.zs`).

**Nothing is linked.** It asks for the other mods by name, and any of them may be missing.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="every-move-exactly"></a><img src="../design/readme_art/heads/avatar/every-move-exactly.gif" alt="Every move exactly" height="44">

Distances are in map units unless they say otherwise. 35 tics are a second.

| Move | The rule | File |
|---|---|---|
| Point, pinch, fist | Grip alone, trigger alone, both. With an empty hand only | `gestures.zs` |
| Hands stop at walls | The hand turns flat 2 cm away. Push it 45 cm through and it goes back to your controller | `gestures.zs` |
| Listen | An open empty hand at your ear for 10 tics. The five nearest living monsters within 1800, nearest first, through walls too | `gestures.zs` |
| Look far | A hand over your brow for 7 tics. The ten nearest in sight from 400 to 6000 away, within 50 degrees of where you look | `gestures.zs` |
| Nod, shake | Four swings of the head, at least 7 degrees up and down or 9 to the sides, no more than half a second apart. He must be in sight, within 700 | `gestures.zs` |
| Wipe off blood | 60 cm of rubbing takes one step of blood off that arm or your chest | `gestures.zs` |
| Breath | About 14 a minute at rest, over 30 when you are spent | `gestures.zs` |
| The finger | The nearest living enemy in sight within 12 degrees and 2048. From then on he attacks fast and far more often. Once a second at most | `signs.zs` |
| Thumbs up | Held still for 14 tics. Your Companion comes, if you are looking at him within 700 | `signs.zs` |
| Finger gun | Point for 6 tics, then the trigger. The nearest enemy within 7 degrees and 1200 looks round | `signs.zs` |
| Straight kick | 14 damage, 62 with berserk, reach 72. You stand still for about a third of a second | `kick.zs` |
| Flying kick | 55 damage, 95 with berserk, reach 72, and it carries you forward | `kick.zs` |
| Slide | 4 or 5 damage a tic, reach 90, for up to 14 tics | `kick.zs` |
| Knocked off their feet | By weight: an imp flies, a heavy one hardly moves. Bosses do not | `kick.zs` |
| Blood on you | Changes under 75, 50 and 25 percent of your health | `skins.zs` |
| Near death | Under a quarter of your health your arms glitch, under an eighth they tear | `looks.zs` |
| Low health | Under 35 health the body breathes red. You can set the number | `handler.zs` |
| Blue armor | Blue armor on, 150 armor or more, or any armor that saves half | `own.zs` |
| An element on your arm | Shows on the forearm at once, thicker after 3 seconds, on the upper arm after 7, thick there after half a minute | `looks.zs` |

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
  wear blue armor), no skeleton, no animation data. The low-health pulse adds three draws while it shows.
- **The script** is two arm solves, two leg solves and the cull: on the test machine 70 to 110 microseconds a tic
  (the debug line prints it). It runs 35 times a second, not once a frame.

Measured on the test rig, hands held in front at chest height:

| Looking | Pieces drawn in your view, of 15 |
|---|---|
| Level | 3 |
| 25 degrees down | 7 |
| 50 degrees down | 13 (all but the head and collar, which only mirrors show) |

- **The outfits are in a file of their own,** so a weapon pack does not grow with them, and only the one you wear is loaded.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="tested-and-not-tested"></a><img src="../design/readme_art/heads/avatar/tested-and-not-tested.gif" alt="Tested and not tested">

**On the test rig,** which is the real QuestZDoom 17.3 with its head and hands moved by a script: one long run acts out the kicks, the hand signs, the looks on your arms, the fists, the shield, the holsters, a change of map, a save and a load, and all 36 outfits. All of its 68 checks passed (`tools/fullprobe`).

**In a headset:** the arms and hands have been worn, in an earlier version. No headset run of this whole version is on record.

**Not tested:** left-handed play, playing with others, and how fast it runs on a Quest, above all with Holstered Guns on High Poly.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="known-gaps"></a><img src="../design/readme_art/heads/avatar/known-gaps.gif" alt="Known gaps" height="44">

- **Weapon sets that draw their own hands** and do not know this body show two pairs. Turn Hands off in Test and Debug.
- **The hands on the guns** keep their own colors under an outfit in RSQ_Avatar_BD22.pk3 and in a Vanilla Doom VR older than the next one. The separate RSQ_ShieldSaw.pk3 keeps its own glove.
- **In a mirror,** a hand holding a gun can show its own colors and not the outfit's.
- **A level-up look needs Gun Bonsai VR,** and that has no frost: its shock is the lightning.
- **Net games:** only you have a body, on your own machine, and it is off unless Net Games is on. The kick is single player.
- **No bones.** The body is fifteen stiff pieces that meet at the joints of the armor. The engine does not bend a model while it runs the way this would need.

- **The main hand's grip** reaches no mod while Secondary Button Mappings is on, so that hand cannot point, make a fist or give a sign. [What you need](#what-you-need) says what to do.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="for-modders"></a><img src="../design/readme_art/heads/avatar/for-modders.gif" alt="For modders" height="44">

**Put a skin on the player from your own mod,** as loot, a prize or an unlock: your pictures in your pack and one setting. Nothing of this mod is changed.
[SKINS_FROM_ANOTHER_MOD.md](SKINS_FROM_ANOTHER_MOD.md).

**Put this body's hands on your weapon set:** [docs/FOR_WEAPON_SETS.md](docs/FOR_WEAPON_SETS.md).

**Give your own character this body and these holsters:** [docs/STANDARD.md](docs/STANDARD.md).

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

The shapes come across as they are. What does not come across by itself is where the fingertips land on a particular
gun: this suit's finger bones are about half as long again as the FBX hand's (index: 4.5 and 3.9 cm against 2.9 and
1.9), so with the same turns they reach further round a grip. RS_Avatar meets the same thing with one number a body
(`VRHANDFIT`, how long the fingers are drawn); that number is not built here yet.

### What a gun asks of the hand that holds it

**The hand is drawn with the gun.** The engine draws a held weapon model over everything in the world, and the body's
pieces are in the world, so a hand that is a piece of the body can never show a finger in front of a gun. A weapon set
therefore draws this body's hand as one more model of each gun: `models/rsqav/held_hand.md3`, the same gauntlet and the
same poses, in centimeters, at Forge2's seat on the controller. The body then keeps its own hand piece for mirrors and
brings the forearm to the held hand's wrist. Proven first on Simon Belmont in RSQ_Castlevania; here on the rig with a
test gun. [docs/FOR_WEAPON_SETS.md](docs/FOR_WEAPON_SETS.md) is the whole of it.

A weapon set says it in a lump named `RSQAVHND`, one line a hand:

    <weapon class>  main|off  <x> <y> <z>        the gun draws the hand (held_hand.md3, or a set's own); x y z is that hand's wrist
    <weapon class>  main|off  pose <name>        only for something with no held model: the body's own hand piece, in that pose

The second kind gives the wrist in centimeters in the controller's own frame (x along the aim, y left, z up), for a
right hand. While you hold that class, or one built on it, the Avatar does not draw its own hand there and runs the
forearm to that wrist. `main` is the gun hand, `off` the other. Vanilla Doom VR and RSQ_Avatar_BD22.pk3 use it.

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="building"></a><img src="../design/readme_art/heads/avatar/building.gif" alt="Building" height="44">

    python3 tools/build_all.py Avatar

writes `pk3/RSQ_Avatar.pk3`: this folder, with `Melee/`, `ShieldSaw/` and `DistanceGrab/` put in (`tools/for_sets.py`). The folder holds everything the pack ships,
its copy of the holster code included (`zscript/rsqtr/`); nothing is taken from `TacticalRig/` at build time.

The models, `MODELDEF.txt` and `zscript/rsqav/consts.zs` are generated:

    python3 Avatar/tools/fbx_poses.py <Forge2 checkout> Avatar    # only to remake tools/handposes.txt
    python3 Avatar/tools/bake.py <RS_Avatar checkout> Avatar
    python3 Avatar/tools/cull_check.py

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="testing-on-the-rig"></a><img src="../design/readme_art/heads/avatar/testing-on-the-rig.gif" alt="Testing on the rig" height="44">

    python3 Avatar/tools/rigtest/mkroom.py $WORK          # a stand-in IWAD and the mirror room, made from nothing
    RSQ_OUT=$WORK/out python3 tools/build_all.py Avatar
    RIG=<built tools/rig/bin> WORK=$WORK RSQ_OUT=$WORK/out Avatar/tools/rigtest/shot.sh A \
        "0 1.6 0 0 0 0" "0.25 1.3 -0.3 30 0 0" "-0.25 1.3 -0.3 30 0 0" "rsqav_debug 1; wait 140; quit"

`rsqav_bench 1..15` hangs one piece alone in front of you at `rsqav_bench_a/_p/_r`: how the angle rules in
`zscript/rsqav/math.zs` were checked (`docs/rig_bench.png`).

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="files"></a><img src="../design/readme_art/heads/avatar/files.gif" alt="Files" height="44">

| Where | What |
|---|---|
| `zscript/rsqav/` | The body: `handler.zs` places it, `math.zs` works out the limbs, `gestures.zs`, `signs.zs`, `kick.zs`, `looks.zs`, `skins.zs`, `wallmirror.zs` |
| `zscript/rsqtr/` | The holsters, from RSQ Tactical Rig: `rig.zs`, `body.zs`, `keyring.zs`, `cig.zs` |
| `models/rsqav/`, `models/rsqavdg/` | The Doom Slayer and Doomguy |
| `models/rsqav/fit/` | The outfits' pictures. They ship in RSQ_Avatar_Skins.pk3 (`tools/fits_pack.py`) |
| `../Melee/`, `../ShieldSaw/`, `../DistanceGrab/` | The fists, the shield and the pull from across the room, put in as the pack is made |
| `bd22/` | The add-on for BD22 VR Reloaded |
| `HANDOFF.md`, `docs/` | Where things stand, and the long reads |

<p align="center"><img src="../design/readme_art/mods/avatar_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/avatar/credits.gif" alt="Credits" height="44">

Everything and everyone: [CREDITS.txt](CREDITS.txt).

- **id Software:** the Doom Slayer and Doomguy. **pechenko** and **lillwasa:** the two player models, out of the owner's RS_Avatar.
- **Ermac** (iAmErmac): the idea of wearing your holsters, from his Virtual Tactical Vest, and the ShieldSaw's way into Doom VR.
- **Brutal Doom 22** (Sergeant Mark IV): the kick, the finger, and their sounds.
- **RSQ Companion:** the 30 outfits. **RSQ FX Lab: Guns:** the looks on your arms.
- **Emawind and Team Beef:** QuestZDoom.
- **presidentkoopa:** the body's direction, every idea on this page, and the headset.
