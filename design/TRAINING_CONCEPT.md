# INSERT COIN: teaching Doom Arcade VR (concept, 2026-12-12)

## The problem

The series teaches by reference. The READMEs' How to play tables hold **1,296 rows across 22 mods**; the F1 page
shows them as tabs. A new player gets the RSQoopaControls prompt, one toast five seconds into the first map
("HOW TO PLAY: OPTIONS > RADIANT SILVERGUN OPTIONS"), and then a body full of holsters, gestures, gloves, sabers,
a shield, a grapple, a wheel, a score, tiers, a boss meter, gold and lives, all at once, in a Brutal Doom fight.

Most of what makes the series special is invisible until someone tells you: that you can punch, grab a barrel,
reload by hand, check your watch, cross your wrists for slow motion. A reference page can't fix that; nobody reads
1,296 rows in a headset.

## The answer, in two parts

**COACH**: on by default, on any map. It teaches one move at the moment it becomes useful, shows it on your body
with the ghost hand, notices when you've done it, and never teaches it again.

**COIN-OP**: an optional training map, a short arcade hall of booths, one move per booth, for players who want to
learn everything before the first real map (and for the owner's videos).

Both read the same lesson list, and both remember what you've learned. Play the training map, and the coach stays
quiet about everything you did there.

## Rules for both

1. **Teach a move when it's useful, not before.** The first barrel within reach gets "GRIP TO GRAB", not a lecture
   at the title screen.
2. **One thing at a time.** Never two tips at once. Never during a fight (a monster is targeting you, or you were hit
   in the last 3 s). At most one tip every 45 s; the rest wait in a queue.
3. **Show it, then let them do it.** The tip is a world word near the hand (Visual Rewards' world words) plus the
   Tactical Rig ghost hand doing the move once on your own body (it already plays 15 of them: holster, draw,
   offdraw, nade, cig, mouth, recenter, saber, offsaber, whip, flare, keyring, watch, pulse, shield).
4. **Detect, don't ask.** A lesson is learned when the player does the move, read from the mods' own signals (the
   lists below). No "press A to continue".
5. **Never again.** Learned lessons are saved in one user cvar, across games and maps. "Forget What I've Learned"
   on the options page starts over.
6. **Always skippable, never blocking.** Coach Off is one row. No lesson ever stops play.
7. **Every mod still loads alone.** The trainer reads the others by name; a lesson exists only if its mod is loaded.
8. **The arcade's voice.** Score's font and colours, three to five words, loud. "GRIP TO GRAB". "SLAM IT IN". "NICE!".

## Who owns it

RSQ Controls: it already owns How To Play and already reads every mod's README rows into the F1 page
(tools/howtoplay/gen_howtoplay.py). The training map ships in RSQ_Controls.pk3, so it works with only Controls
loaded (its booths for mods that aren't loaded are walled off).

## The lesson list (one source for both parts)

Each lesson is one row: an id, the mod it needs, its tier, the trigger that makes it useful (for the coach), the
words, the ghost demo (if any), and the signal that means "done". The generator already parses every README's How
to play table; the lessons become a short table beside it (`design/training/LESSONS.md`, generated into the pk3),
so a mod's lesson changes with its README.

**Tier 0: you can't play without it** (taught first; the coach can show these on the first map):

| Lesson | Mod | Useful when | Done when |
|---|---|---|---|
| Rig height | Tactical Rig | first map start | Measure Height pressed, or a holster used |
| Reload by hand | BD22 VR / weapon set | first magazine runs dry | a hand reload completes |
| Holster and draw | Tactical Rig | a second gun is picked up | a gun holstered and drawn (ghost: holster, draw) |
| The wheel | Wheel | a third gun is picked up | a pick from the wheel |
| Punch | Melee | a monster within reach and no ammo, or 5 minutes in | a punch lands |
| Grab, carry, throw | Distance Grab | a barrel within reach | a barrel carried, then thrown |

**Tier 1: the arcade** (first time each becomes possible):

| Lesson | Mod | Useful when | Done when |
|---|---|---|---|
| Grenade: pin, cook, throw | Grenade | first grenade picked up | a grenade thrown (ghost: nade) |
| Watch check | Gun Cards | the first gun levels up, or 10 minutes in | the watch card shown (ghost: watch) |
| Guard and swat | Melee | first fireball comes at you | a block or a swat |
| Score and combos | Score | first multi-kill | the combo word seen (shown, done) |
| DOWN and getting up | SlowMo | first time going DOWN | getting up (taught while DOWN, the one exception to "not in a fight") |
| The Boss meter | Miniboss | meter full for the first time | a fight called, or the meter's word seen |
| Gold and the kiosk | Score / Miniboss | first gold picked up | the kiosk opened |
| Gun levels | Gun Bonsai VR | first level-up | the level-up chosen |

**Tier 2: the specials** (only if loaded, when first equipped or in reach):

Saber and the Force (Push, Pull, Grip), ShieldSaw (block, bash, throw, catch), Grapple (hook and fling: first gap
or ledge wider than a jump), Whip, Flash and Flare (first dark room: sector light under a threshold), SlowMo (the
wrist cross), Laser Sight, Headlock, the cigarette, the keyring.

**Tier 3: the systems** (explained once, never drilled): monster tiers and colours, Score lives and the life crate,
crits, weapon condition, Graveyard stones, Glow In The Dark.

## Where "done" comes from

Nothing new has to go into every mod. Most moves already announce themselves:

- **RS Score** is told about almost every move by name, because it scores them: kill kinds ("Clubbed", "Thrown", a
  punch, a headshot, a throw), its touches ("grab.hold", "grab.swing", "gun.toss", "ground.crack", "lean",
  "boomerang.gun"), its combos. The trainer listens to the same calls.
- **Mods' own services and events**: Distance Grab's `RSQDG_Events` ("hold.hit"), Melee's `RSQML_Service` (the last
  punch, the guard), Tactical Rig's `RSQTR_RigService` (holster, draw, the ghost), SlowMo's DOWN joins, Visual
  Rewards' words, Gun Bonsai's "bonsai-level-up".
- **What's left** (a hand reload, a watch check, a grapple hook) is one small "taught" event per mod, sent where it
  already prints its debug line.

If a lesson has no signal, it counts as learned once it has been shown.

## COACH in play

- **The tip**: a world word over the off hand ("GRIP TO GRAB"), held 4 s, a soft arcade chime. If the ghost hand can
  play that move, it plays it once. A second line under it for the button, read from the player's own binds (the F1
  page already does this).
- **The confirmation**: the moment it's done: "NICE!" (Visual Rewards' word), a small score pop if Score is loaded.
- **The budget**: one tip per 45 s, none in a fight, Tier 0 first, at most 3 a map after the first map. A lesson
  ignored three times is parked (re-offered after 3 maps).
- **Options**: Coach On/Off (on), Tips Per Map (3), Forget What I've Learned, and a YOUR PROGRESS tab on the F1 page:
  each lesson learned / not yet, with SHOW ME.

## COIN-OP, the training map

A short UDMF map, `RSQTRAIN`, in RSQ_Controls.pk3. Two ways in: a TRAINING row on the How To Play page, and one
question the first time Controls loads ("PLAY THE TRAINING? 10 MINUTES"). God mode on; nothing here counts toward a
real game's score, lives or gold.

An arcade hall: a corridor of cabinets, each a booth with one lesson. The ghost hand shows the move; a target or
dummy lets you do it; the booth's door opens when it's done (and a SKIP plate beside every door). Every booth shows
its lesson's words on the wall in Score's font.

1. **CALIBRATE**: stand in the circle. Measure Height; the mirror stands up and lights your holsters. Recenter.
2. **WALK THE LINE**: move, snap or smooth turn, natural crouch under a beam.
3. **SHOOTING GALLERY**: shoot pop-up targets; the gun runs dry; reload by hand (the ghost shows the magazine).
4. **GUN RACK**: two guns on a rack: take one, holster it, take the other, draw the first back.
5. **THE WHEEL**: four guns hang on the wall; pick each from the wheel.
6. **THE HEAVY BAG**: sandbag dummies: punch, hook, uppercut. A slow fireball turret: guard and swat.
7. **BARREL ALLEY**: grab a barrel, carry it, throw it at a target; pull one from across the room.
8. **THE TRENCH**: a grenade crate: pull the pin, cook, throw over a wall.
9. **CHECK YOUR WATCH**: the wall says LOOK AT YOUR WRIST until you do.
10. **SPECIALS WING** (a side hall; each cabinet lit only if its mod is loaded): saber and Force on dummies, ShieldSaw
    against a fireball turret and a disc target, Grapple across a gap, Whip at a far dummy, the dark room with a
    flashlight and flares, the slow-motion cross, the laser.
11. **SYSTEMS HALL**: a walk past framed screens, read once: tiers and colours, Score and combos (the Glossary), lives,
    gold and the kiosk, the Boss meter, DOWN and getting up, gun levels.
12. **INSERT COIN**: a short arena: two waves of Brutal Doom (or Doom) monsters, a score target, then the Boss meter
    filled for you and a small Boss called. Win: "YOU'RE READY", the training cabinet lights up green on the F1 page,
    and the exit takes you to MAP01.

## F1, rebuilt: a cheat sheet, not a manual

**What's wrong with it now** (owner, 12-12: "inadequate, confusing, overwhelming, says too much"): it pastes the
READMEs' How to play tables into a menu. That makes ~24 tabs, one per mod (how the code is split, not how a player
thinks), and rows written as specs: "NEEDS: GRIP HOLSTERS: ON (DEFAULT) FOR THE GRIP ... THE HAND MUST HAVE BEEN
INSIDE 3 TICS (PRESS DELAY)", edge cases ("press Use with only the off hand in a place") listed beside the basics.
The CONTROLS tab is a 3-column grid of every button, double press and modifier, with labels like "GITD RANDOMIZE
LOOK". Everything is there; nothing is findable, and none of it is readable in a headset.

**The new F1: three screens, nothing else.**

1. **IN YOUR HANDS** (where F1 opens): what you're holding right now, and its three to five moves. A shotgun in the
   main hand and a ShieldSaw in the off hand: the shotgun's reload, the shield's block, bash and throw. One line per
   move, six words at most, the button drawn as its controller picture. SHOW ME on each line plays the ghost hand.
2. **YOUR BODY**: one picture of a body with its places lit: mouth, shoulders, chest, wrists, belt, hips. Point at a
   place: what lives there and the one thing you do with it ("SHOULDER: HOLSTER A GUN. GRIP TO TAKE IT").
   Replaces the BODY tab and most of the Tactical Rig, Grenade, Flash and Flare and Gun Cards tabs.
3. **YOUR CONTROLLERS**: a drawing of the two controllers with each button labelled once (its press). Hold the
   grip in the menu to flip the labels to grip + press. Double presses are one small line under the picture.
   No grid.

Plus **THE ARCADE** (a fourth page, one line each): your score, lives, gold, the Boss meter, gun levels, tiers, what
each one means in one sentence, with the Glossary one press deeper. And YOUR PROGRESS from the coach, as ticks.

**What leaves F1:** every edge case, every "NEEDS", every default, every timing. It all stays in the READMEs (the
manual for people who want it) and in each mod's own options page. F1 shows what to DO, never how it works.

**Words:** a lesson's line comes from its row in the lesson list (above), written for the headset: a verb first,
six words at most, no option names. "GRIP A HOLSTER: GUN GOES IN". Not "Hold a gun in the main hand inside an empty
holster and squeeze its grip, or press Use".

**One list, three readers:** the lesson list feeds the coach, the training map and F1. A move is written once.

## Building it, in order

1. **The lesson list and done-signals** for Tier 0 and 1 (about 15 lessons): the small "taught" events where a mod
   lacks a signal, and a rig test proving each lesson's done-signal fires (one batched run).
2. **COACH** with those 15: the queue, the budget, the world word, the ghost demo, the saved cvar, the options rows.
   This is the biggest gain for the least work: every player gets it, on any map, with no new art.
3. **COIN-OP** booths 1-9 and the arena, built with the test-map generator already in tools (UDMF, Doom 2 textures),
   then the specials wing and systems hall.
4. **YOUR PROGRESS** tab on the F1 page.

Each step proven on the rig before the next: a scripted run that plays the lessons and checks each one is learned.

## For the owner to decide

- Coach first, or the map first? (Recommended: the coach. Everyone gets it without choosing to.)
- Ask about the training map on first load, or only offer it on the How To Play page?
- Voice lines? (Score's announcer style, if there's a voice to use; otherwise words and chimes only.)
- The arena's monsters: Brutal Doom when loaded, plain Doom otherwise?
- Which of your own moves do you most want every player to learn first? The Tier 0 list above is a guess.
