# RSQ Gadgets: the rebuild, proposed

**2026-12-24: A LATER REBUILD IS BUILT AND RUN ON THE RIG. `Gadgets/HANDOFF.md` is the state; this page is history.**

2026-12-23. **A proposal. Nothing here is built, and nothing here is approved.** It was written from a read of the code at commit `04868d69c` (`design/codereads/Gadgets.md`) and from `design/GADGETS_IDEAS.md`. Nothing in `Gadgets/` was changed.

His words: "consider a complete and total rebuild not just for performance, but for pure badassery."

## State (kept current)

**He picked "Hands-on, then attacks" (2026-12-23 03:16 EST).** This session now writes in `Gadgets/`. The session that built it should pull before touching `Gadgets/zscript/rsqga/`.

| Piece | His word | State |
|---|---|---|
| Placing | "Point to place, swing to throw" | WRITTEN, NOT BUILT, NOT RUN: the sentry, the four heads, the shield and the pad can be thrown like the mine. The two remotes are never put down, so there is nothing of them to throw |
| Teleporter | "Throw and jump, and two pads" | WRITTEN, NOT BUILT, NOT RUN: two pads; a short pull (under 9 tics, my number) jumps to the newest, also in the air; a long pull or a swing puts the second out; two at rest are a door for players, monsters and missiles |
| Sentry heat | "2 in 3 go for the sentry" | WRITTEN, NOT BUILT, NOT RUN |
| Heads in the fist | "there is a fun idea in here somewhere i don't want to say no to this but i don't like that sopecific thing" | NOT WRITTEN. Parked. Offered four other takes on a card (man the sentry, shoulder turret, stick it anywhere, give it to the marine); his answer: "nothign for now". Do not bring it up again unasked |
| Speed: the code read's steps 1 to 4 and faults 2, 3, 6, 7, 8 | inside his pick | WRITTEN, NOT BUILT, NOT RUN |
| Pictures | "Small things small, sentry both ways" | The mite, mine, ball, pad and remote pictures are 512 now (`Gadgets/tools/small.py`; the full-size ones are kept in `Gadgets/tools/skins_full/`). THE SENTRY BOTH WAYS IS OWED: two packs for him to compare (`small.py --sentry 1024` for the light one) when he allows packs to be built |
| Load early | "Yes" | WRITTEN, NOT BUILT, NOT RUN: `rsqga_load_early`, on, menu row "Load Gadgets Early" |
| The marine's rifle | "No" | Left as it is. (The two rifle files are still one file twice: not touched) |
| The marine looks half as often with no target | "Yes" | WRITTEN, NOT BUILT, NOT RUN |
| Shells | "they stay, but set a max so they keep spawning out the first one spawned in as more come and make sure they rerst or sleep or whatever so they don't add up" | WRITTEN, NOT BUILT, NOT RUN: they lie where they land, asleep; 24 at most (my number), oldest out |
| Friendly fire | "enable friendly fire, problem solved."; how far: "Sentry and marine only" | WRITTEN, NOT BUILT, NOT RUN: a player's own shot hits and hurts his sentry and his marine; the shield's wall still lets his shots by (the gate is the posts' alone) |
| What the sentry and the marine fire | "we have one home for TrueBullet and it lives in ballistics, it covers every shot fired by the player or their turret or companion or gadet or whaterver."; "the weapon sets are going in the trash, rebuilding them. do evertythign else" | WRITTEN, NOT BUILT, NOT RUN: Gadgets' own round and its switch are GONE. The gun head and the marine ask RSQ Ballistics (`RSQGA_Handler.TrueBullet` -> its service "truebullet"); told no, they hit at once as the mod was built. The switch is RSQ Ballistics' "True Bullets: Off / Simple / True" (`Ballistics/zscript/rsqbl/truebullets.zs`) |
| One throw reader for the series | "Yes" | WRITTEN, NOT BUILT, NOT RUN: `tools/core/throw_template.zs` (THE ONE READER), stamped into Grenade, Gadgets, Flash and Flare, ShieldSaw, Saber, Distance Grab and Melee. The weapon sets' copies are untouched and stay on `tools/core/throw_template_old.zs`; so do BD22 VR Reloaded's and BrutalWolf Reloaded's in their own repos |
| Gadgets working on each other | all four picked: "Shock runs across water,Flame sets things off bigger,Gadgets go through the pad door,Mites carry the shock" | WRITTEN, NOT BUILT, NOT RUN |
| Kill feedback | "The sentry shows its kills,consider getting the sentry a branch in GunBonsai, long term, not now" | The number over the sentry: WRITTEN, NOT BUILT, NOT RUN (RSQ VisualRewards' held word, asked by name). Words over monsters: not picked, not written. A GUN BONSAI BRANCH FOR THE SENTRY: his long-term idea, NOT NOW, do not start |
| Attack events | "does the start fight card from the code you read ring a bell? no? big surprise." | NOT WRITTEN. THE ATTACK IS RSQ MINIBOSS'S BOSSFIGHT, called in from its Start Fight card (`Miniboss/zscript/rsqmb/bossfight.zs`): the meter fills, the card turns gold, he sets up, he calls it. No second system with its own alarm and timer is to be built. What Gadgets adds to that fight is for his card |

Nothing below has been tried in the headset. Where I say a thing would feel a certain way, that is a guess until you have held it.

## What is good and stays

- Every gadget is a weapon, so either hand, the Wheel and the holsters hold it like a gun.
- The sentry's case that falls open and stands up. The four heads you swap by touch.
- The marine who stays with you and reads your hands: a fist up, an arm out, a hand on his shoulder.
- Your shots pass through your own things.
- The kills are yours: score, gold and the bestiary all see them.
- All eleven gadgets, their names, and what a save holds.

## What holds it back today

1. **You place things like on a flat screen.** Hold the trigger, a ghost appears seven meters away, let go. Your hands do nothing but point. Only the mine, the decoy and the ball can be thrown.
2. **A gadget in your hand does nothing.** A flame head in your fist is a thing to put down, not a thing to use.
3. **The gadgets do not know about each other.** A shock head next to a pool, a mine next to a flame, a decoy next to a pad: nothing happens between them.
4. **The sentry does not take the heat off you.** Two times in three, a monster it shoots turns on you, not on it.
5. **There is no moment made for them.** Nothing in a map asks you to set up a defense. (Your attack idea answers this.)
6. **The art is far heavier than it needs to be.** See the code read.

## The big idea

**Everything leaves your hand the way a real thing would. Everything does something while it is still in your hand. And things work on each other.**

Three rules, the same for every gadget, so there is one thing to learn:

| Your hand does | What happens |
|---|---|
| Swing and let go | It is thrown. It lands, and it sets itself up where it lands. All of them, the sentry's case too |
| Hold it low and let go with a still hand | It is set down right there, facing the way you face |
| Trigger | It is **used in the hand** (table below) |

The ghost stays as a switch, "Careful Placing", for anyone who wants it and for flat screens.

## Gadget by gadget

| Gadget | Today | Rebuilt |
|---|---|---|
| **Sentry gun** | Ghost, let go, it opens. It tracks on its own | Throw the case into the room; it opens where it stops. **Grab the gun by the back and aim it yourself:** it fires where your hand points, faster than on its own. Punch it and it spins up at once. A thin red line shows what it is looking at. Monsters go for it more than for you |
| **Gun head, in the hand** | A thing to put on a tripod | **A hand minigun.** Trigger fires it from your fist until it overheats. Push it onto a tripod to make a sentry of it |
| **Flame head, in the hand** | same | **A hand flamethrower**, short and hot |
| **Shock head, in the hand** | same | **A lightning gun**: one jump to three monsters, then a wait |
| **Missile head, in the hand** | same | **Three homing missiles from your fist**, then a long wait |
| **Spring mine** | Lies on the floor | **Sticks where it hits**: floor, wall or ceiling. Shoot your own mine to set it off early |
| **Shield** | One emitter, one curved wall | The same wall. **Two emitters within reach of each other join up**: a straight fence between them that burns what walks through |
| **Holo decoy** | Stands and taunts | The same, and **trigger while it is out swaps you with it**: you are where it was, it is where you were |
| **Teleporter** | Set the pad down, trigger brings you back | **Throw the pad like a disc. Trigger while it flies and you are there, in the air.** Land on a monster and it is a kill with a word over it. **Two pads make a door:** what steps on one comes out of the other, monsters and rockets too |
| **Emergency teleporter** | Saves you once | Stays as it is |
| **Swarmers** | Throw, they hunt, the ball comes back | **Point with the hand that threw it and the swarm goes where you point.** Catch the ball out of the air and it is ready at once; miss it and it takes ten seconds |
| **Beacon and the marine** | Fist up, arm out, shoulder | The same signs. **Hand him a gadget and point: he puts it there.** Throw him a medikit and he takes it out of the air. When you are down he stands over you |

**Things working on each other** (a short list on purpose; each one is a line of script, not a system):

| This | With this | Gives |
|---|---|---|
| Shock head | Water or slime under the monster | The arc runs across the whole pool |
| Flame | A mine, a barrel | It cooks off bigger |
| Mine | A pad door | Throw a mine in one pad, it comes out of the other |
| Decoy | Anything | Monsters walk to it in a bunch: the place to aim mines, flame and the swarm |
| Swarm | Shock head | Mites that pass the sentry's arc carry it to what they bite |
| Sentry | Shield | It fires through your wall (already so) |

**What you see and hear.** A word over the monster for each gadget's kill, the way KICK and BOOM show today, asked of RSQ VisualRewards: SHREDDED, ZAPPED, TORCHED, TRAPPED, TELEFRAG. A sentry that has killed for you carries a mark on its case for every 25, and keeps them when you pick it up.

## Your attack idea, and how I would build it

Your words: "contextual events? spawn in an attack with a few seconds to set up your defenses?"

**The trick that makes it fit any map: the attack borrows the map's own monsters.** Monsters still asleep in far rooms are brought in through the glowing spots. No monster is added, the map's kill count stays true, and the rooms ahead are a little emptier for it. Monsters a map has plans for (a boss, one with a tag or a job, one that is switched off) are never taken.

| Part | How |
|---|---|
| **When** | After you take a key or throw a switch, in a room big enough, with nothing awake near you. Never in a fight already going. Once or twice a map at most |
| **The warning** | The room's lights drop, an alarm, a count of 10 to 20 seconds on your wrist. The spots where they will come out glow on the floor |
| **The set-up** | A case drops (the sentry's own case model, which already opens) with two or three gadgets for this fight |
| **The fight** | Two or three waves through the glowing spots, sized to what the map had left |
| **The pay** | Gold, and the gadgets you did not use are yours |
| **Kinds** | HOLD THE DOOR (one way in), PROTECT (the marine is down, or the case must finish opening), AMBUSH (they do not know; you get the time), BIG BAD (the bestiary's worst enemy of yours, announced), LAST STAND (you are low and the exit is in sight) |
| **Switch** | On, with its own row in the menu to turn it off, and a row for how often |

It lives inside RSQ Gadgets. It is not a new mod, and it needs no other mod: gold, the bestiary and the bar's people are asked by name and simply left out when they are not there.

## Speed, built in

1. **One lookout for everything of yours.** Today every sentry, mine, decoy, swarm and the marine each search the map around them on their own. Rebuilt, one lookout makes one short list of the awake monsters near you and your things every few tics, and every gadget picks from that list. Ten things out costs about what one does.
2. **Nothing runs while nothing is out.**
3. **Art to a budget:** small things wear small pictures, the rifle is one light piece, and what you carry is loaded when the map starts.
4. **Effects without a script each:** shells, flame puffs and sparks.
5. Everything in `design/codereads/Gadgets.md`, section 8.

## Three ways to go

| | What you get | What it means for your game |
|---|---|---|
| **A. Tighten** | The code read's seven steps and its faults fixed | Plays as today. Lighter, no stutter at first sight |
| **B. Hands-on** | A, plus the new handling for all eleven, the pairings, the words and marks | The same eleven gadgets, but you throw, grab, aim and fire them yourself |
| **C. The whole thing** | B, plus the attack events, then new gadgets from the ideas list (first picks there: Boombox, Bear Trap, Last Call) | Gadgets become a reason to play a map differently |

My advice: **B, then the attack events.** A alone leaves the best part on the table, and the events are what give every gadget a job.

## What I need from you before any code

Each of these comes to you as a card, one at a time, with the count behind it. Nothing is written until you have picked.

1. Which way: A, B or C.
2. Throw everything, with the ghost kept as a switch: yes or no.
3. Heads as hand weapons: yes or no, and how strong next to your real guns (new numbers, so they are yours to set).
4. The pad: disc you can jump to in flight, the two-pad door, both, or neither.
5. The sentry pulls monsters off you more than today: yes or no.
6. Attack events: how often, and what they pay. I will not set a gold number myself.
7. The pictures: smaller, and how small for the ones you hold close.
8. New sounds (an alarm) and new marks on the case: these would be new art. You choose them or point me at ones you already have.

## What I cannot know from here

- How any of this feels in the hand. Nothing above has been in a headset.
- Whether grabbing the sentry's gun reads well with your real hands on it.
- Whether a thrown case that opens where it lands is fun or fiddly on stairs and ledges.
- How strong a head in the fist can be before it beats your guns.

## For the next session (the build, in short)

- Every class, setting and event name in `Gadgets/` stays. A class a save may hold keeps a stub under its name.
- `RSQGA_Out` gains the throw for every tool (today `Throws()` is true for three: weapon.zs:130, :153, :249).
- "Used in the hand" goes through the handler as today's `rsqga_act` does (hand.zs:177); nothing fires from weapon states.
- The lookout is one thinker per player holding the list; `RSQGA_Out.Nearest` (out.zs:77) reads the list. It is stamped into Gadgets only.
- Two pads: `RSQGA_Teleporter` goes from one to two (`Most`, weapon.zs:33); the door is a check every few tics on each pad.
- The events are a handler of their own in the same pack. Borrowed monsters: asleep, no tag, no special, not a boss, not dormant.
- Art is re-made by `tools/gadgets.py` and `tools/companion_bake.py`, never by hand.
- Nothing in `Avatar/` or `TacticalRig/` is touched. The decoy as a live copy of your own body would need RSQ Avatar and is left for that session.
