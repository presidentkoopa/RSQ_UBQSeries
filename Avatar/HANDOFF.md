# HANDOFF: the avatars, 2026-12-22 14:44

## READ FIRST, any session on main (written 2026-12-22 23:50 by the session that has the Avatar lane now)
**The Avatar and Vanilla Doom VR's arms and hands are being worked on a branch, not here:** `avatar-armlayer-vanilla-not-tested`, in this repo and in
RSQ_VanillaDoomGuns. The handoff that is current is `Avatar/HANDOFF.md` ON THAT BRANCH; the one below is from before it.
- Do not change `Avatar/zscript/rsqav/own.zs`, `handler.zs` or `armlayer.zs` on main: the branch has them changed (the arms on the guns' layer, Doomguy's
  own hands, the arm to the hand on the gun). Anything else in `Avatar/` is yours to leave as it is; the branch touches no model.
- Forge 2's kit (`gun.zs`, `extras.zs`, `hand.zs`) is changed on that branch in RSQ_VanillaDoomGuns' copy only. A Vanilla Doom VR pack built from
  Forge2 without those changes loses all of it. `avatar/arms_pack.py` there patches a built pack.
- The owner cannot be asked to carry messages between sessions. What another session needs to know goes here, in the repo.

**The owner is disappointed in this session's work, and said to say so.** His words: "what the fuck are you doing over therte? you shoved brown spheres
into avatars you half assedly ported, and now you're updatting tactical rig?"

## THIS PORT IS SUSPECT, and it may have wasted a ton of the owner's time and money
His ruling, 15:07: "note in the handoff that your port is suspect and you may have wasted a ton of time and money". Read this before building anything on it.

- **It is not really a port of RS Avatar.** RS Avatar is a body with a skeleton, and his own engine (UZDXREMA, about 7,700 lines) solves and bends it every
  frame. None of that runs on stock QuestZDoom 17.3. This session cut the bodies into stiff pieces, moved them from a script 35 times a second, and called
  it the Avatar. RS Avatar does not have these faults; they come from doing it this way.
- **What follows from it:** jittering forearms, wrists with holes in them (then balls in the holes), arms behind the hand, and guns drawn over the arms.
- **He was never told plainly, before the work, that it could not match RS Avatar.** The limits were known here and were worked around one at a time instead.
- **He wears it in Vanilla Doom VR** (`Vanilla_Doom_VR_Test_10.pk3`, the body is built into that pack). The arms were never joined to that set's guns, so there
  they are world pieces: the whole of his 15:03 list. Only Brutal Doom (with its add-on), B.J., Simon, Little Mac and Jones have arms drawn with the gun.
- **"Fixed" here has meant fixed on the test rig**, and his headset is the only thing that counts.
- **Put right at 17:10, after looking inside the pack:** `Vanilla_Doom_VR_Test_10.pk3` carries the avatar from BEFORE that day's arm fixes (no `carry.zs`, no
  `armlayer.zs` at all). So his 15:03 words are about the old arms; the new ones he has not judged. `Vanilla_Doom_VR_0.99.3.pk3` (15:04) has them. **It still has the
  arms in the world and the guns in front of them:** `own.zs` ArmLayer and ArmPieces both say no to that set's guns. The guns have the engine call it takes
  (`VDVR_Gun`, `VDVR_FreeHand`: ModifyBobLayer3D), so it can be joined. Not done.
- The next session's prompt: `Avatar/NEXT_LANE_PROMPT.md`.
- Before anyone puts more into it: ask him whether he wants this port kept at all, or the bodies left to RS Avatar on his own engine.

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
He then said what he had: the body built into Vanilla Doom VR (`Vanilla_Doom_VR_Test_10.pk3`), whose guns were never joined to the arms.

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
