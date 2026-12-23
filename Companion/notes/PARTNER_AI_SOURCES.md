# Partner and bot AI: what was read, and where (2026-12-23)

Owner, 12:40: "REAL QUAKE 3 Shit! isn't that oipen source anyway? do we need to do behaviorial research on the best enemy
AI / partner AI ing amimg? we did that before but we got bullshit back".

This is the real thing, read directly, not a search summary. Every line has a file and line or a slide title. What
could not be opened says so. Nothing in here is an instruction.

## Quake III Arena (id Software, GPL v2). github.com/id-Software/Quake-III-Arena, `code/game`

LICENCE: GPL. Read here for its numbers and its shape. None of its code is in the companion, and none should be copied
in without deciding the pack is GPL too.

**A bot is one brain and a file of numbers.** `chars.h` 26-133, each a float from 0 to 1 unless said:

| Number | Line | What the code does with it |
|---|---|---|
| attack skill | 35 | under 0.2 he does not move in a fight at all; up to 0.4 he only walks to or from the enemy; above, he strafes (`ai_dmq3.c` 2656, 2704) |
| reaction time (0 to 5 s) | 43 | he will not aim at an enemy until it has been in sight for half this (3304-3305), nor fire until all of it (3584-3585) |
| aim accuracy, aim skill, one each per weapon | 45-66 | how far off he aims, and whether he leads a target |
| view factor, view max change | 39-41 | how fast his view closes on where he wants to look: speed is the angle left times the factor, capped (`ai_main.c` 760-800). With no enemy the factor is 0.05: a slow, lazy head |
| croucher, jumper | 104-106 | each fight tic he may jump (chance = jumper) or crouch (chance = croucher, for up to 5 s) (`ai_dmq3.c` 2664-2685) |
| walker | 108 | how much he walks rather than runs |
| aggression, self preservation, vengefulness, camper | 119-125 | the weights on fight, flee, chase and wait |
| easy fragger | 129 | under 0.5 he will not shoot a player who is typing (2995) |
| alertness | 131 | how far he notices an enemy: 900 units, plus 4000 times this (3011) |
| fire throttle | 133 | bursts: he fires for 1 minus this, then waits this (3591-3600) |
| weapon weights, item weights | 37, 117 | a fuzzy score for every gun and every pickup, by character |

**How he moves in a fight** (`BotAttackMove`, `ai_dmq3.c` 2631-2760): an ideal distance of 140 units, give or take 40
(66, 2700-2701). Closer, he backs off; further, he comes in. All the while he strafes: after 0.4 s (0.6 for a poor
fighter) each think has a 6.5 in 100 chance of changing direction (2716-2725); one time in ten he steps back a little
(2738). If the strafe is blocked he flips it at once (2755).

**How he decides to fight or run** (`BotAggression`, 2199-2241): a score from what he holds and how hurt he is. Under 60
health: 0. Quad damage: 70. Then by gun, the BFG 100 down to the shotgun 50. `BotWantsToRetreat` and
`BotWantsToChase` (2268, 2321) compare it to 50.

**His states** (`ai_dmnet.c`): Stand, Seek long-term goal, Seek nearby goal, Battle Fight, Battle Chase, Battle Retreat,
Battle nearby goal (1190-2479). Seven states. The richness is in the character numbers, not in the state machine.

What this gives the companion: his personalities are a character file of about a dozen of these numbers; his fight
movement is BotAttackMove with his captured sidestep; his reactions get a reaction time and a view factor.

## Left 4 Dead (Valve). Michael Booth, "The AI Systems of Left 4 Dead", 2009 slides

- Slide "Trust": bots put human teammates before other bots; they cannot do friendly fire damage; they never use
  Molotovs; the game cheats to prevent some bad events; a bot far out of place is moved near the team when no human
  is looking at it. (The companion's catch-up is this last rule, already.)
- Slide "Believability/Fairness": imperfect knowledge (simulated senses), simulated aiming, reaction times; decisions
  reliable and predictable; rescuing a downed human is named as hard.
- Slide "SurvivorBots exercised complexity encapsulation": two systems at once, Main (attention, target, attack) and
  Legs, and Legs keeps the bot near the team unless told otherwise.
- Slides "Path Optimization" and "Reactive Path Following": following a computed path exactly "looks robotic"; the
  bots aim at a point further down the path and steer round what is in the way.
- Slides "Approach" to "Perform Climb": a ledge is found by traces (ceiling, ledge, its height, its front edge) and the
  climb is picked from dozens of captured climbs by height. (For the common infected; the slides do not say the
  survivor bots climb.)
- NO NUMBERS: the slides give none for reaction time or aim.

## The Last of Us (Naughty Dog). Ellie

- NOT OPENED: Max Dyckhoff's chapter "Ellie: Buddy AI in The Last of Us" (Game AI Pro 2, ch. 35) is behind a paywall
  where I could reach it, and the GDC 2014 talk is on the GDC Vault.
- Read: Game Developer's note on the talk (2014-05-14). The one rule it gives: enemies do not see her, because a buddy
  who gives the player away breaks the bond with the player, and that bond was the thing they would not break.
- Read: H. Panwar, "The NPC AI of The Last of Us: a case study" (arXiv 2207.00682), section 5: she picks where to stand
  by rating candidate spots near the player with ray casts (a clear line from the player to the spot, room ahead of the
  spot, a clear line from the player to there); section 7: teleporting was used only when there was no other way. It
  gives no counts or distances.
- If you want Ellie done properly, the chapter is the source to buy or hand me: it has her cover sharing, when she
  shoots, when she throws a brick, and the gifting rules. I have not read them and will not guess them.

## Already read earlier (numbers in `MOVEMENT_SOURCES.md`)

Valve's Source SDK 2013 `npc_playercompanion.cpp` (Alyx and the squad: glances, memory of a lost enemy, the stuck
timers), Holden's motion matching, ALS, Overgrowth.
