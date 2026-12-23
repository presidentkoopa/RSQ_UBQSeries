# He and the break room (2026-12-23)

Owner, 12:36: "look at ArcadeSystems.pk3 it has many minigames and our boi will need to learn how to play them".

READ, not touched: `ArcadeSystems/README.md`, and the head comment and method list of `zscript/rsqas/hockey.zs`,
`pool.zs`, `bar.zs`, `lounge.zs`, `claw.zs`, `arena.zs`, `toys.zs`. Nothing in here is an instruction, and nothing was
built on it: every game below needs one thing from the Arcade Systems lane first.

## How the room's games work, in one paragraph

Every game is a "toy" (`RSQAS_Toy`). The room reads your two hands once a tic (`toys.zs` `RSQAS_ToyHands`: palm, grip,
press, how the hand is moving) and hands them to each toy. The other players are the evening's cast (`cast.zs`): 2D
monsters, each with a hand and a temper. **The brain of every seat already exists and belongs to the game**: air hockey's
`Think(seat, ...)`, pool's `Choose(seat)`. A monster in a seat is only a picture put where the brain says (`Dress`).

So he does not need to learn the games. He needs to **sit in a seat**: the game's own brain plays, and his body is what
it moves. That is one small thing for the Arcade Systems lane to offer, the same for every game:

> For a seat: where its player stands, which way he faces, and where each of his hands is this tic. And a way to say
> "seat N is taken by this actor", so the game does not draw its own monster there.

His side of it is his body going where it is told and his hands reaching a point. He can already stand at a spot and
face a way. Putting a hand on a point is the piece to build (his arms are solved from the shoulder to a wrist target
every tic already; today the target comes from the motion capture or the gun).

## Game by game

| Game | How it is played (from its file) | How he plays it | Needs |
|---|---|---|---|
| **Air hockey** | Two monsters play until you take a paddle; first to seven; the brain plays by what it saw a few tics ago, covers its line, shoots off the rails (`hockey.zs` head) | He takes the other end when you take one. His hand rides the mallet. He celebrates a goal and sulks at one | The seat. Easiest: one hand, he stands still |
| **Pool** | Eight ball, bar rules. A shot is a line, a point on the cue ball and a power; the monster walks round the table, stands behind the shot, bends, strokes, shoots (`pool.zs` head) | He takes the cue from the rack when you rack up. Both his hands on the stick, the bridge hand on the cloth. He chalks while you shoot | The seat, with two hands and a walk round the table. Hardest: a bent stance he has no clip for |
| **Lucky Claw (crane)** | A hand on the stick moves the claw; red button one grab for 300 gold; cyan bets a life (`claw.zs` head) | He watches over your shoulder, points at a prize, groans at a miss. He does not spend your gold | Nothing to play; a "what is happening" answer for the reactions |
| **Punching bag** | A random monster; punch or shoot; last hit and best hit shown (`toys.zs`) | He takes a turn when you step back; his number goes up beside yours | The bag to accept a hit that is not a player's |
| **Place Your Bets (arena)** | Two real monsters fight behind the bar's window; bets on two coasters with the bartender; nobody dies (`arena.zs` head). It answers `Live()` and `Won()` | He picks a side, the opposite of yours, and reacts to the bell and the result. A side bet with you | Nothing: `Live()` and `Won()` are already there to ask |
| **The bar** | Thirteen glasses, one a monster tier; take one, tip it at the mouth; regulars with odd habits (`bar.zs` head) | He takes a stool, the bartender slides him one, he drinks with you: glass to his visor. He clinks yours if you hold it out | A stool as a seat; a glass he may take |
| **Jukebox / radio** | Touch it for the next station; the crowd bobs in time (`lounge.zs`, `radio.zs`) | He bobs, he leans on it, he hits it when it skips | The beat, which the lounge already keeps for its own people |
| **Couches, the table game** | People sit, sleep, jerk at the sticks (`lounge.zs`) | He sits when you have stood still a while | A couch as a seat |
| **Gun bench** | Shows any gun you carry, its level and attachments (`toys.zs` `RSQAS_BenchToy`) | Where you outfit him: his guns on the bench beside yours | His inventory first (SERIES.md) |
| **Route map, memory card, drinks machine, cabinet** | Yours to touch | He stands by. At the route map he looks at the map you touch | Nothing |

## Two things to settle before he walks into that room

1. **UNPROVEN: does he shoot the arena?** Its two fighters are real monsters that hate each other. His rule is to leave
   alone any monster with no target, but those two have targets. The bar's window may or may not stop his sight and his
   pellets. I could not get the rig into the room by console in this batch, so this is NOT CHECKED. Until it is, he
   should be told to hold fire in the room. The clean fix is one line on his side: no fighting on a map whose name is
   one of the room's (`RSQAR00` to `RSQAR09`, `ArcadeSystems/MAPINFO.txt`).
2. **The room is not saved and not in a net game** (`toys.zs` head: "Nothing here is in a savegame: Lay() puts it all up
   again"). He is saved. So his seat must be something he takes again after a load, not something he remembers.

## The message for the Arcade Systems lane (NOT SENT; yours to send or not)

> The companion (`Companion/`) wants to sit in your games' seats and let your brains play. Could each toy that has
> seats answer, by a service, for seat N: where its player stands, his facing, and where each hand is this tic; and take
> "seat N is this actor's" so you do not draw your own monster there? Air hockey first. He answers
> `RSQCO_Service` "at", "here", "down" if you want to know where he is. Nothing of yours was edited.

If you send it, I wait for the answer before building his side of any game. If you would rather I wrote the seat into
Arcade Systems myself, say so: it is that lane's file and I have not touched it.
