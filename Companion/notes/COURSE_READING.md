# The course that introduces Rip: a reading (2026-12-26)

**The owner, 05:15:** "We need a training course that introduces this dude, and if it's a 'long' course, who fuckin cares? He is meant to be a 'long-term' buddy, so it is worth the investment. The capstone to it was this 'massive' arena ... By the time we get to the arena, we should know his ins and outs, and the squad."
READ from `main` and `feature/arena-floors`. NOTHING RUN, NOTHING BUILT, and he has not agreed to the idea below. A research pass on it was started the same morning.

## What the course does today: it explains him backwards
| Where | What it says of him |
|---|---|
| YOUR COMPANION, where you first meet him | "He obeys your empty hands". He stands on a stage |
| His wing, in order | ORDERS, HIS GUNS, TEAMWORK, **SQUAD TACTICS (the arena)**, HIS TOYS, YOUR BACKUP, VERSUS, WHO HE IS |
- The arena meant as the last room is the fourth of eight.
- That he can be your enemy comes seventh, in a room where nobody gets hurt. Who he is comes last.
- Every step is a button on a board. It teaches the controls, and he is the thing the controls work.

## What the course never shows
- **He turns on you** (`hunt.zs`): from the trust he starts with, it takes about seven times left lying. Most players will never see it.
- **He remembers** the places where you went DOWN and where he did (`rival.zs`).
- **He learns you**: how far off you fight, which way you step, what hurts you (`learn.zs`). All of it is used FOR you. In a duel how near he comes is switched back to plain (`LrNear`), and only his saber learns a swing you repeat.

## The first meeting: NOT a raised fist
**The owner, 09:36:** "'put your hands up' is not the first player reaction in Doom". Claude's first idea here was that he hunts you and stops when you put a fist up. Wrong: in Doom you shoot. The research report of the same morning was handed that idea, kept it, and had to paint a fist on the floor so that anyone would do it.

**So let them shoot (Claude's, not agreed).** You meet a man with a gun and you fight. Both ends of that fight are in the code (`duel.zs`, read, not run for this):
- You win: he does not die. He goes DOWN on a knee, your shots do nothing more to him, and Use gets him up.
- He wins: you go DOWN, and he comes and gets you up (with RSQ SlowMo and He Revives You; without them you are left on 1 health and it is over).
Whoever wins, somebody gives the other a hand. That is what he is for the rest of the game, and nobody had to be told.
- The fist comes later, when there is a reason to want him to stop.
- The long hunt comes later too, when you know him.
- Then his ways, met in fights and not on boards; then the squad; the arena last, and there he uses what he learned about you.
**What makes you help a man you just shot (the owner, 10:05, pointed at Visual Rewards and the Gadgets' shield).** Claude's reading of it, not agreed:
HE HELPS YOU FIRST. He is on his knee. An arrival beam comes down (`beams.zs`) and something worse steps out. From the floor he throws a shield up in front of YOU. Their shots stop at it and yours go through, so you do what Doom taught you: go on shooting. Blue to red is how long you have. Punch it and it flies at them.
Visual Rewards does the telling, with no board: his bar over him as you shoot him (it has one for him, "bar"), the beam, REVIVE! as he gets up.

**The same shield is cover for a man who can not use cover** (`Gadgets/zscript/rsqga/shield.zs`, read):
- It stops monsters and their shots, and lets yours and any friend's through. 35 seconds or 700 damage. Wide enough for two side by side. No ducking, and no map has to be built for it.
- IT NEVER STOPS RIP. He is FRIENDLY in the engine also in a 1 v 1 and a hunt, so his shots come through your own shield. True to who he is, or a fault: the owner's call.

IN THE WAY, from the code:
1. He can not set one. `friend.set` (`drops.zs`) takes his mine and his decoy only, and there where he stands, not in front of you.
2. DOWN, he does nothing but crawl, unless you are DOWN too.
3. His gadgets are off until Every Toy is on, and he uses only a kind you carry.
4. ON THE MOVING FLOOR the wall stays at the height it was raised at: its posts and its picture never move (`ShieldPost.Tick` is empty). A platform that rises leaves it behind.
5. A rocket that bursts on it still reaches you (Gadgets' own README).
6. In the hall nobody is hurt today, so all of this needs real damage there.

## The research report, 12-26
READ only; nothing watched or played. It found nothing it would stand on for eleven of his references: Dawn of War, Syndicate, System Shock 2, Rainbow Six, Opposing Force, Left 4 Dead 2, UT99, Smash TV, Borderlands 2, Zero Hour, Wild Gunman. Those are still open.
