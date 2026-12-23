# The furthest he could be taken (2026-12-23)

Owner, 12:36: "i want us to rbainstorm what's the furthest we coudl taker this guy?" 12:40: "we are designing the best VR
co-op buddy we can with a greeat ai who knows a tgon of subsystems and looks great when they move around. REAL QUAKE 3
Shit!" 13:11: "anything and everything you can think of to make this guy the real fuckin deal i wanna hear it".

Nothing in here is an instruction. Each idea says what it stands on: the engine teardown (RSQ_EngineSurvey
`QZD_17.3/surveys/NN`, read, not touched), the series' own code (`notes/SERIES.md`), or the partner AI that was read
(`notes/PARTNER_AI_SOURCES.md`). "NEW" means nothing was read for it yet.

## The one fact that frames all of it

**QuestZDoom has no netplay** (survey 22, the owner's own words there: "qzd has no netplay"). A second human can never
stand beside you in this engine. He is not a stand-in for co-op: he is the only co-op this game can have. So the bar is
not "a good bot", it is "the friend you would have brought".

## 1. A partner you trust (mostly built; the rest is small)

- He shows you what he is about to do. A laser on his gun in his own colour (LaserSight draws beams: SERIES.md). You
  stop wondering who he is aiming at.
- He reads your pointing. Your beam's line is the order (LaserSight's `laser.line`).
- He never costs you anything: Left 4 Dead's four trust rules for its bots are no friendly fire, humans first, no
  fire grenades, and moved only when nobody is looking. He keeps the first and the last already; the other two are free.
- He calls things. Barks with no microphone: "behind you", "reloading", "I'm down", "last one". A dozen lines, pitched
  per outfit (survey 18: `A_StartSound` takes a pitch). Game AI Pro 2 has a chapter on exactly this, "Combat Dialogue
  in FEAR: The Illusion of Communication" (its title was seen; the chapter is NOT READ).
- He hands you things. A magazine, a medkit, a grenade, held out when you are low, taken from his hand with yours
  (Distance Grab already pulls things out of the air). Ellie does this in The Last of Us; her rules for it are in a
  chapter I could not open (PARTNER_AI_SOURCES.md).
- You revive each other (built: DOWN). Add: he drags himself toward you while down, and holds a hand up.

## 2. A fighter with his own style (Quake 3's model)

Quake 3's bots are one brain and a small file of numbers each. The numbers that matter, from the source
(`code/game/chars.h`): attack skill, reaction time, aim accuracy and aim skill per weapon, view factor and view max
change (how fast and how smoothly the head turns), croucher, jumper, walker, aggression, self preservation,
vengefulness, camper, alertness, fire throttle, and a weight for every weapon and item. How they are used is in
PARTNER_AI_SOURCES.md with file and line.

- **Personalities are that file.** "The Rookie" (slow reaction, fires in long bursts, hangs back), "The Veteran"
  (short reaction, strafes, picks the right gun), "The Maniac" (aggression 1, self preservation 0, melee first),
  "The Guardian" (stays inside 3 m of you, takes the monster nearest you). Same code, eight numbers. You said later;
  the point is that nothing built today has to change to allow it.
- **He moves in a fight.** Today he stands and shoots. Quake 3's attack move: hold an ideal distance, strafe, change
  direction on a timer, sometimes back off, jump or crouch by character (`ai_dmq3.c` 2631-2760). His captured sidestep
  and backing-off clips are exactly what this needs.
- **He reacts like a person.** Quake 3 will not aim at an enemy until it has been in sight for the character's
  reaction time (`ai_dmq3.c` 3304, 3584). He snaps today.
- **His own slow motion.** He already runs at full speed inside yours (SERIES.md). He could start one for both of you
  when he dives from a rocket (SlowMo's service takes "start").
- **Finishers and tandems.** You uppercut it into the air, he shoots it while it is up. You hook to a monster and kick
  it, he is the one who catches it. You hold one in a headlock, he puts the gun to it. He throws, you shoot the
  grenade out of the air. Each is two of your mods' events arriving within a second of each other, and RSQ Score
  can give the pair a row.
- **Melee of his own**: a rifle butt when a monster is on him; a stomp on a downed imp.

## 3. His own kit (your 12:41 and 13:15)

- **An inventory**: real items he holds, so every series mod can see them. Ammo he picks up from what you leave. Guns
  you hand him. Grenades. One gadget. A health kit he will use on you.
- **Guns that level**: Gun Bonsai VR levels a gun by the damage it does; his gun earns the same way and takes the same
  upgrades. You outfit him at the break room's gun bench.
- **Forge2 guns**: PARKED on a message that was never sent (`FORGE2_BRIEF.md`). Doom's own guns first.
- **Gear you can see**: the outfit is his skin; gear is models hung on him. `A_ChangeModel` swaps a piece's model at
  run time as well as its skin (survey 12), so a helmet, a backpack, a pauldron or a cape can be real geometry.
- **Outfits as unlocks**: Solid Gold for finishing a route, Nightmare for a no-down run, Santa in December.

## 4. Someone who is there between fights

- **The break room** (ARCADE_GAMES.md): he takes the other paddle, racks the balls, leans on the jukebox, bets against
  you, drinks. This is where he stops being a turret.
- **Idle life**: he checks his gun, kicks a corpse, looks at a view, warms his hands at a torch, sits when you stop
  for long. NEW: the CMU set has not been searched for sitting clips yet.
- **He remembers the map**: "we've been here", he waits at a door you have not opened, he walks to the secret you
  missed and looks at the wall.
- **Trust**: a number you never see, raised by reviving him, fist bumps, handing him ammo; lowered by leaving him down.
  High trust: he takes more initiative and better shots. Low: he stays close and careful. It changes play, not a bar.
- **Photos**: a pose order. He stands where you point and holds a pose from a list; you take the screenshot.
- **Greetings**: he waves when you load in, salutes at an exit, slumps at your death.

## 5. Things only this engine and VR give you

- **A screen on your wrist that is his eyes.** A camera texture can be a model's skin (survey 12, 16). His helmet cam,
  on your forearm, when he is out of sight.
- **Haptics from him.** Quest haptics have a back door through `A_QuakeEx` (survey 00, 1.6a): a pulse when he goes
  down, a tap when he calls a target.
- **Hands, both ways.** Both of your hands and your head are tracked (survey 00, 1.1). A high five, a fist bump, a
  hand on his shoulder to hold him back, a shove to send him forward, a point, a thumbs up he returns.
- **You throw him a gun.** Distance Grab throws things; he catches what is thrown at his chest.
- **He rides.** A lift you call, a platform, later a vehicle seat (survey 02): he takes the gunner's.
- **A squad.** A second and a third marine, each a different character file and outfit. One handler, one more actor
  each. The cost is 18 actors a marine (survey 25 has the Quest budget; PC VR on your 3080 Ti is not the limit).
- **A director.** Left 4 Dead's other half: something that watches how the fight is going and decides when he is
  brilliant and when he gets in trouble, so a map has a shape. Late, but it is what makes a partner feel written.
- **He plays without you.** In the break room he and a monster play pool while you are at the bar. In a map, told to
  stay, he holds a door against what comes.

## What I would do first, and why

1. **Fight movement and reaction time** (2, first three points). It is the biggest visible change for the least code,
   and everything it needs is already captured and read.
2. **His laser and pointing by yours** (1). Trust comes from knowing what he will do.
3. **Inventory on Doom's guns** (3). You asked twice.
4. **Barks** (1). Needs sound made or sourced, and the rig is deaf, so it needs your ears.
5. **One break room game: air hockey** (4). Needs the Arcade Systems lane; see ARCADE_GAMES.md for exactly what.
