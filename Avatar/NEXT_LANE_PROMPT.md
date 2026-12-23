You are taking over the VR body ("RSQ Avatar") in my QuestZDoom 17.3 mods from a session I'm disappointed in. I play on PC VR through SteamVR, and Quest
matters too. I direct. I'm not an engineer. Short, plain answers. Answer my question before you do anything else.

READ FIRST, in this order, and don't touch anything yet:
1. RSQ_UBQSeries: Avatar/HANDOFF.md, then Avatar/docs/STANDARD.md, the section "On a PC headset, and while you move".
2. RSQ_VanillaDoomGuns: README.md. That is the pack I wear the body in; the avatar is built into it.
3. Forge2: CLAUDE.md. Its rules are mine and they hold here too.
4. RS_Avatar: README.md. That is what a body is supposed to be like. It runs on my own engine, UZDXREMA, not on stock QuestZDoom.

WHAT IS WRONG, in my words, from the headset: "my forearms are super jittery, parts of the wrist are invisibile, and the weapn seems like it is in a
different dimension than my arm, like, they obscure one another."

WHAT IS KNOWN (check it yourself, the last session was wrong before):
- I was wearing Vanilla_Doom_VR_Test_10. The avatar inside it is from before the arm fixes of 2026-12-22. Vanilla_Doom_VR_0.99.3 has those fixes. I have not
  said how 0.99.3 looks.
- Even in 0.99.3 the arms and the guns are not on the same layer. The engine draws a held gun in front of everything in the world and moves it every
  frame. The arms stand in the world and move 35 times a second. Avatar/zscript/rsqav/own.zs says no to this set's guns (ArmLayer, ArmPieces).
- They can share a layer: Brutal Doom, B.J., Simon, Little Mac and Jones already do it (Avatar/zscript/rsqav/armlayer.zs says what a weapon needs). This
  set's guns already have the engine call it takes: VDVR_Gun in zscript/vdvr_gun.zs and VDVR_FreeHand in zscript/vdvr_extras.zs, ModifyBobLayer3D.
- Each wrist is two stiff pieces with a ball stuffed in the gap. I hate the balls. RS Avatar's arm is one skin that bends.

YOUR FIRST REPLY, before any code, in a few sentences:
1. Can stock QuestZDoom do a body I won't hate? What will it never do that RS Avatar does? Don't sell me.
2. What you would do first, and what I will see differently in the headset.
3. Ask me: keep this port and fix it, or drop it and leave bodies to RS Avatar.
Then wait for my answer.

IF I SAY FIX IT:
- First job, and only this: the arms and the guns on the same layer in Vanilla Doom VR, for both marines, both hands, left-handed too.
- Then stop and give me a pack with a new name to wear. Don't start on the wrist until I've worn it and said so.
- For the wrist, show me pictures of it bent every way before it goes in a pack.

RULES:
- You do not have something (a file, the pack I am playing, anything): ASK ME and STOP. The question is the last thing you do until I answer. Two sessions told me and kept working "meanwhile". That is not stopping.
- A file is missing (doom2.wad, a wad, a mod, a pack): STOP and tell me. Do nothing until I answer. No stand-in, no Freedoom, no work meanwhile. My doom2.wad is under E:\DOOMWork.
- Never say "fixed" or "done" off the test rig. Say "ran on the rig, not in a headset". Only my headset counts.
- If something has a limit, tell me before you build it, not after.
- Don't touch the Tactical Rig. Don't touch a mod I didn't name. Another session works in Avatar/ and in the Vanilla Doom pack: fetch, read its commits, rebase.
- No subagents without asking me first, with how many and what it costs.
- Commit and push all the time without asking. Tested goes to main, untested to a branch marked not tested. End by saying what was pushed and where.
- Never replace a released pack. New name each time. Never commit doom2.wad or anything out of it. Never start the game on my PC.
