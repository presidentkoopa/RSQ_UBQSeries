# RSQ Avatar for BD22 VR Reloaded

**`pk3/RSQ_Avatar_BD22.pk3`: an add-on. BD22 VR Reloaded's guns, in the Avatar's own hands.**
Take the add-on out and BD22 VR Reloaded is exactly as it was.

| Before: BD22's hands, the body's arms somewhere else | After: the body's hands on the gun, the arms run to them |
|---|---|
| ![before](rig_before.png) | ![after](rig_after.png) |

Both pictures are the test rig (QuestZDoom 17.3 on Linux), not a headset.

## Load order

1. `doom2.wad`, Brutal Doom (`brutal22test6.pk3`)
2. BD22 VR Reloaded **3.0.6.17 or newer** (2026-12-22: it passes the arms on; an older one will not start with this)
3. `RSQ_Avatar.pk3` (instead of `RSQ_TacticalRig.pk3`, never with it)
4. `RSQ_Avatar_BD22.pk3`

It will not start without both BD22 VR Reloaded and RSQ Avatar before it.

## What it does

BD22 VR Reloaded draws its hands as models: 36 of them, 138 frames, each frame the hand in one pose, where one gun
wants it. All of them use one fit and one skin. The add-on carries:

- **the Avatar's hand in every one of those frames**, under the same model names, so BD22 draws it without knowing;
- **the suit's skin** under BD22's hand skin's name (and under each of its 17 skin tones: a gauntlet has no skin tone,
  so that option does nothing while the add-on is loaded);
- **a list of where the wrist is** in each frame (`RSQAVBDH`), and a small script that reads which hand layers BD22 has
  up each tic and tells the Avatar. The body then hides its own hand and runs the forearm to the hand BD22 is drawing:
  the gun hand, the free hand, the hand holding a magazine, and the other hand when it comes to the gun.

## How the hands were made

Nothing was posed by hand and nothing of BD22's is copied.

1. `tools/bd22_solve.py` reads every frame of BD22's hand models back as data: where the palm is and how far each of
   the fifteen finger joints is turned. It can, because every frame is the same 1,937 points as Forge2's boned copy of
   that hand. All 138 frames solve; the worst point of the worst frame is 3.3 mm off. (`frames.json`)
2. `tools/bake.py` bends the Avatar's own finger bones by those turns and puts the hand where BD22's was.
3. `tools/bd22_pack.py` reads BD22's MODELDEF to learn which sprite frame means which hand frame, checks that every
   hand BD22 draws is covered, and zips the add-on.

BD22 draws its hand about a third bigger than life, and sizes its guns for that. The suit's hand stays its own size,
because it has to meet the suit's forearm. Its fingers are long, so it still closes round BD22's handles; the palm is
shorter than BD22's. Each grip is closed onto the handle the same way the Avatar fits any gun's grip.

## What was checked, and what was not

| Check | Result |
|---|---|
| All 36 models, 138 frames solved | yes, worst 3.3 mm |
| Every hand BD22's MODELDEF draws (127 sprite frames) is in the add-on | yes, the packer stops if not |
| Loads with Brutal Doom + BD22 VR Reloaded 3.0.6.16 + RSQ Avatar, no script errors | yes, rig |
| Rifle in the right hand, free left hand: one hand each, forearm meets it | yes, rig (picture above) |
| Every BD22 weapon that would come up on the rig, 27 classes, drawn one after another: the add-on finds the gun hand and the other hand for each, no script error | yes, rig (the Avatar's own debug print) |
| Twelve of them looked at: the suit's hand on the grip, the forearm to it | yes, rig (picture below) |
| The other hand brought to the rifle with grip held: BD22 moves its left hand onto the gun, the suit's left hand is there instead and the left arm follows it | yes, rig (picture below) |
| Left-handed play (`vr_control_scheme 10`): the rifle in the left hand, the free hand on the right, both arms meet them | yes, rig (picture below) |
| Two pistols: a suit hand on each, both arms meet them | yes, rig (picture below) |
| Pistol fired: no script errors | yes, rig |
| RSQ Avatar without the add-on, with and without a test gun: as before | yes, rig |

![twelve guns](rig_twelve_guns.png)

Left: BD22's own two hands on the rifle. Right: the same moment with the add-on.

![two hands](rig_two_hands.png)

Left-handed play, two pistols, and the wrist seen from behind (closed now):

![left-handed, two pistols, the closed wrist](rig_left_dual_wrist.png)

**Not checked yet:**
- A headset.
- The hand holding a magazine or a shell. Those 25 frames are solved and in the add-on, and in a reload BD22 keeps
  that hand on its own controller, so the arm follows it the same way as the free hand. But I could not make the rig
  take a magazine, so it has not been seen.
- Devastator, HellishMissileLauncher, IncendiaryLauncher and FlameCannon: they would not come up on the rig with
  `give` and `use`. Their hands are solved and in the add-on like the rest.

Known:
- Since 2026-12-22 the forearm and upper arm are drawn with the hands, every frame (Locked Arms): no trailing, no cuff over the sleeve. With a gun in each
  hand they are world pieces as before: the off-hand gun is Brutal Doom's own.
- A recoil kick or a punch turns BD22's hand layer for a few frames. The arm does not follow that; it goes to where
  the hand rests.
- The wrist's end is closed with a plain lid in the cuff's colour. It used to show the dark inside of the hand.
- The suit's blue armour look and low-health pulse colour the body, not these hands: BD22 picks the hands' skin. For
  the same reason BD22's Hand Skin Tone option does nothing: a gauntlet has no skin.

The poses are BD22's own. The ones the owner called bad on some guns are the same poses here, in a different hand.
