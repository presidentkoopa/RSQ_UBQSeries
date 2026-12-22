# HANDOFF: the avatars, 2026-12-22 14:44

**The owner is disappointed in this session's work, and said to say so.** His words: "what the fuck are you doing over therte? you shoved brown spheres
into avatars you half assedly ported, and now you're updatting tactical rig?"

## What he is disappointed about
1. **The brown spheres.** The bodies were cut into stiff pieces. A bent wrist left a hole between hand and forearm, and this session plugged it with a
   ball on all five bodies (`tools/wrist.py`). He said three times that RS Avatar has this fixed: its arm is one skin that bends. The ball got dressed
   up (orange cloth on the marine, a gauntlet that slides over it) instead of the wrist being fixed. **It is still a ball in a hole, on all five.**
2. **The Tactical Rig was changed without asking.** He calls it a dead mod. Commit a1216cbea3, code and pk3, on main. He has not said to pull it out or
   to keep it. Do not touch that mod unless he asks.
3. The arms shook and came off the hands in his headset, after this session had called them done from a Quest-only rig.

## 15:03, in his headset: "this is all wroing"
"my forearms are super jittery, parts of the wrist are invisibile, and the weapn seems like it is in a different dimension than my arm, like, they
obscure one another."

Reproduced on the rig with the marine and Brutal Doom WITHOUT `RSQ_Avatar_BD22.pk3`. The engine draws a held gun in the front 30% of the picture's depth
(`hw_models.cpp:92`), so it is always in front of anything that stands in the world; and it moves the gun every frame, the world 35 times a second. When no
gun can carry the arms (`own.zs` ArmLayer, ArmPieces) they are world pieces: they lag the hand by 11 to 21 mm, and the gun and its hand cover them
wherever they are. The marine has that with EVERY gun set except BD22 VR Reloaded with the add-on. This session's list of packs left the add-on out.
Not known yet: which body and which pk3s he had loaded. If the add-on was there, or it was another body, the cause is something else.

## He said no
Asked "Do you want me to build that bending wrist for the marine?", he said no. **Do not start it, or anything else here, until he says.**
If he ever asks for it: forearm and wrist as one skin, its bends baked ahead (stock QuestZDoom 17.3 cannot move bones from a mod). Not tried, not proven.

## What is up
| Body | Where | |
|---|---|---|
| Doom Marine | `pk3/RSQ_Avatar.pk3`, `pk3/RSQ_Avatar_BD22.pk3` | arms fixed, ball in orange cloth |
| B.J. | RSQ_BrutalWolfenstein_Reloaded `builds`, RSQBW-test48 | arms fixed, ball still there |
| Simon | RSQ_Castlevania `builds`, CastlevaniaVR_13_1K | the same |
| Little Mac | SuperPunchOut `releases/SuperPunchOutQuest_test5.pk3` | the same |
| Jones | RSQ_Jones `builds`, RSQ_Jones_main_5d275cc | the same |

**None of it has been in a headset.** What was wrong with the arms and how it was measured: `docs/STANDARD.md`, "On a PC headset, and while you move".
The rig that runs in a PC headset's order: `tools/rigtest/pcvr`.

## Checked on the rig, and not
- Checked: marine and B.J. walking and standing, PC and Quest order; the other three with hands moving, PC order only; Simon's load and holster tests;
  B.J.'s hand reloads (19 on by default pass; the 5 off by default pass with their switches on, the Panzerschreck only when run alone, and the pack from
  before this change misses it the same way on a busy machine); the whole series loaded with each body, no script errors.
- Not checked: a headset, a Quest's speed, a netgame, Jones's own weapon check (`jones.check`) on this pack, and two hands on one gun since the last
  changes to the arm's length.

## Later, 14:52: two marines (another session, on his word: "yes for RSQ avatar ... do this now we will do that later")
RSQ Avatar has lillwasa's Doomguy as a second body, picked in the menu (Marine). `docs/STANDARD.md`, "A second body in one pack". There is no ball in his wrist: his glove has a cuff that
runs up inside the sleeve. The Slayer, Tactical Rig and the other four packs were not touched; bringing the four up to date with this code is "later", when he says.
Left open: with RSQ_Avatar_BD22 the hands on Brutal Doom's guns are the Slayer's on Doomguy too.
