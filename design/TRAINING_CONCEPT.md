# THE TUTORIAL, once THE TRAINING ROOM (concept, 2026-12-12, revised; renamed 2026-12-14)

**Owner's decisions (12-12, 13:34):** the name is **Training Room**. It lives in **RSQ Controls**. It may use the
**entire series**. Brutal Doom's monsters when Brutal Doom is loaded (Doom's own otherwise), coloured by RSQ Monsters.
The main menu redesign: another time.

**Tone (owner, 13:45): Doom Arcade, not boot camp.** No drill sergeant, no insults. The voice is an arcade cabinet's:
GET READY!, SHOOT!, NICE!, PERFECT!, COMBO!, BOOTH CLEAR!, TRY AGAIN!, INSERT COIN. Monsters from the roster host the
booths as arcade mascots: they show the move, cheer and dance on a pass, never mock.

## The problem

The series teaches by reference. The READMEs' How to play tables hold **1,296 rows across 22 mods**; the F1 page
shows them as tabs. A new player gets the RSQoopaControls prompt, one toast five seconds into the first map
("HOW TO PLAY: OPTIONS > RADIANT SILVERGUN OPTIONS"), and then a body full of holsters, gestures, gloves, sabers,
a shield, a grapple, a wheel, a score, tiers, a boss meter, gold and lives, all at once, in a Brutal Doom fight.

Most of what makes the series special is invisible until someone tells you: that you can punch, grab a barrel,
reload by hand, check your watch, cross your wrists for slow motion. A reference page can't fix that; nobody reads
1,296 rows in a headset.


## The answer: a dedicated room (owner, 12-12)

Teaching inside the player's own maps can't work: we never know the map, so we never know whether a barrel, a ledge,
a dark room or a monster of the right colour will ever turn up. A room we build ourselves always has what each
lesson needs. So: **one training map, an arcade hall, built for teaching**, offered on first load and always one
press away on F1. (The in-play coach of the first draft is parked: maybe later, for reminders only.)

The room teaches with the series' own voice instead of text:

| Tool | What it says | How (it already exists) |
|---|---|---|
| **Glow In The Dark** | "Go here next." "You did it." | `RSQGD_Service` event.flare lights the next booth's sector amber; event.wave rolls a wave out from the booth when it's passed |
| **Visual Rewards** | "This is the thing." "Do this to it." "Yes!" | `RSQVR_Service` "worldword" signs over a station (GRAB ME, PUNCH IT), "word.hold" over a monster (TARGET!), "beam" for a monster's arrival, "pop" and LEVEL UP!-style words for a success |
| **RSQ Monsters' colours** | "Colour means danger." | each drill's monsters are a chosen colour; a Colour Gallery shows the ladder behind glass, each with its power demonstrated |
| **RS Score** | "That was good." | every drill scores; the hall keeps a high score per booth and a total, an arcade grade at the end |
| **Tactical Rig's ghost hand and mirror** | "Like this." | the ghost hand does the move once on your body (15 moves); the mirror shows your rig |

Text is the last resort: three to five words on a sign, never a paragraph.

## Rules

1. **One booth, one move.** The booth gives you exactly what the move needs and nothing else.
2. **Show, then do.** Enter: the ghost hand (or a demonstration dummy) does it once. Then it's yours.
3. **Detect, don't ask.** The booth knows when you've done it (the signals below); its door flares open.
4. **Never stuck.** Every booth has a SKIP plate; the whole hall is god mode; a booth whose mod isn't loaded is dark
   and its door already open.
5. **Every mod still loads alone.** The room reads every other mod by name; only RSQ Controls is needed to enter.
6. **Short.** The core path is 10 minutes. The specials wing and the gallery are side rooms, as long as you like.
7. **Replayable.** It's an arcade: per-booth high scores, a total, a grade. The owner's videos start here.

## Who owns it

RSQ Controls: it owns How To Play and already reads every mod by name. The map (`RSQTRAIN`, UDMF, built by a
generator script in tools/ like the rig's test maps) ships in RSQ_Controls.pk3; no new pk3. Ways in: the first-load
question ("PLAY THE TRAINING? 10 MINUTES"), a TRAINING row and button on F1, and the console (`map RSQTRAIN`).

## The hall

A lit corridor of arcade cabinets (booths), each with a door to the next. The next booth always glows amber; a
passed one waves green and keeps its score on a sign over its door.

**Core path**

1. **CALIBRATE**: stand in the circle. Measure Height. The mirror stands up with your holsters lit (Show On My Body).
   Recenter. Passed when a holster has been touched.
2. **SHOOTING GALLERY**: Common-colour zombies pop up behind a rail (beam arrivals, TARGET! over each). The gun runs
   dry on purpose: a RELOAD sign and the ghost hand. Passed: 6 kills and one hand reload.
3. **GUN RACK**: two guns on a rack, two lit shoulder holsters in the mirror. Take one, holster it, take the other,
   draw the first. Passed: a holster and a draw.
4. **THE WHEEL**: four guns hang on the wall, each with its name in the world. Pick each from the wheel.
5. **THE HEAVY BAG**: Common imps held in place (PUNCH IT over each): jab, hook, uppercut (Score names each blow).
   Then a turret fires slow fireballs: GUARD! then SWAT IT. Passed: 3 kinds of punch and one swat.
6. **BARREL ALLEY**: barrels on a shelf (GRAB ME), a target dummy down the alley. Carry, throw, boom. Then one barrel
   across the room: pull it to your hand. Passed: a throw kill and a pull.
7. **THE TRENCH**: a grenade crate and a wall with monsters behind it. Pin (ring or teeth), cook, throw over.
   Passed: a grenade kill.
8. **CHECK YOUR WATCH**: the room goes dim; a sign: LOOK AT YOUR WRIST. Your gun's card answers.
9. **THE COLOUR RUN**: three waves through one arena: Common, then Green (acid patches under your feet), then Blue
   (its zap). Each wave's colour named in the world as it arrives. Passed: survive the three.
10. **INSERT COIN**: the Boss meter fills on the wall; CALL THE BOSS on the kiosk; a small Boss arrives on its beam.
    Win: the hall's lights all wave, your grade goes up on the board, the exit opens to MAP01.

**Side rooms**

- **SPECIALS WING** (each cabinet lit only if its mod is loaded): Saber and the Force (push dummies off a ledge),
  ShieldSaw (block a fireball turret, bash, throw and catch the disc), Grapple (a gap you can't jump), Whip (a far
  dummy), the dark room (flashlight and flares: the lights go out), slow motion (cross your wrists in front of a
  rocket), the laser.
- **THE COLOUR GALLERY**: the whole ladder behind glass, Common to Abyss, Black and White at the end. Each cell shows
  its colour's power once when you look at it (Green's acid, Blue's zap, Brown's healing, Yellow's fire, Gray's stone,
  Red's rage, Abyss's phasing) with its name and one line in the world. Nothing to pass: it's a museum.
- **THE ARCADE WALL**: framed screens for the systems: score and combos, lives and the life crate, gold and the
  kiosk, gun levels, DOWN and getting up, crits. One line each; the Glossary is a button.

## How a booth knows you did it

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


Plus the room's own: a booth's dummies and targets are the room's actors, so their deaths, damage types and the
flags the room sets are known exactly.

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
each one means in one sentence, with the Glossary one press deeper. And the training hall: booths passed, high scores, PLAY THE TRAINING.

**What leaves F1:** every edge case, every "NEEDS", every default, every timing. It all stays in the READMEs (the
manual for people who want it) and in each mod's own options page. F1 shows what to DO, never how it works.

**Words:** a lesson's line comes from its row in the lesson list (above), written for the headset: a verb first,
six words at most, no option names. "GRIP A HOLSTER: GUN GOES IN". Not "Hold a gun in the main hand inside an empty
holster and squeeze its grip, or press Use".

**One list, two readers:** each move is written once, for the hall's signs and for F1.


## Building it, in order

1. **The generator and the core path's empty hall**: booths 1-4, doors, signs, the amber flare and green wave. Rig-proven
   with a scripted run that walks the hall and passes each booth.
2. **Booths 5-10**: the drills, the scores, the Boss.
3. **The side rooms**: the specials wing, the colour gallery, the arcade wall.
4. **F1 rebuilt** (four screens), with the TRAINING button and the hall's high scores.
Each step proven on the rig: one batched run that plays the room with the ghost hand and real moves and checks every
booth passes, and that every booth opens when its mod isn't loaded.

**State (2026-12-12):** 1 built (phase 1, commit 65089c9e3). 2 and 3 built (phase 2): booths 5-10, the specials wing,
the colour gallery, the arcade wall, per-booth high scores (`rsqct_train_best`), the first-load question, the exit to
MAP01; props as voxels drawn in code, a few OTEX 1.1 textures. 4 done the cheap way (owner 15:32, "core shit only"):
F1 keeps its engine and is cut to five tabs, CONTROLS, BODY, HANDS, ARCADE, TRAINING, the move rows written by hand in
`design/controls/F1_CORE.md` (six words at most). Not done: IN YOUR HANDS reading what you hold right now (HANDS lists
every loaded mod's moves), the controller drawing (CONTROLS keeps its two panels), each gallery cell showing its colour's
power.

**State (2026-12-14, the owner's first desktop play, notes in /notes/tutorial_feedback_2026-12-14.md; code only):**
renamed **Tutorial** (map title, signs, F1 tab, first-load question, a Tutorial row in Radiant Silvergun Options).
Rule 3 ("detect, don't ask") now has one exception the owner asked for: a booth ASKS before it starts (YES / NO /
REPEAT buttons, shootable, punchable, touchable, Use; SKIP and REPEAT by every drill; AGAIN? after a pass); the pass
itself is still detected. Each booth sets the player's kit as it starts (nothing asks for a gun he holds) and takes
its words down when their thing is picked up. The mirror counts down where it will stand and shows hands (Tactical
Rig's mirror.zs); HOLSTERS, THE TRENCH, CHECK YOUR WATCH and THE BOSS show the ghost hand's move in it. Booth names:
THE TACTICAL RIG, SHOOTING GALLERY, HOLSTERS, THE WHEEL, THE HEAVY BAG, BARREL ALLEY, THE TRENCH, CHECK YOUR WATCH,
MONSTER TIERS (the real World Tier moved, explained with the real damage and crit numbers), THE BOSS. Flats and wall
textures align to each room's corner.

## For the owner to decide

- Ask on first load, or only offer it on F1?
- Voice lines? Score's announcer style if there's a voice, otherwise words, chimes and light.
- The order of the core path, and which moves are core vs side room.

## 2026-12-14b: the second playtest's changes (playtest notes 2, 3, 4, 7, 9, 12-16, 20, 21, 25)

Code: `Controls/zscript/rsqct/training.zs` (its top section lists them), `props.zs`, `trainask.zs`, `howto.zs` (from
`tools/howtoplay/howto_template.zs`), `tools/training/gen_training_map.py`, `gen_training_props.py`.

- **Buttons: BEGIN and REPEAT only.** The entrance: WELCOME TO THE RSQ TUTORIAL. READY TO BEGIN? over one BEGIN plate.
  Each booth: BEGIN (middle) and REPEAT (right) while it waits; during the drill one REPEAT on the east wall. No NO, no
  SKIP plate or button, no AGAIN?, no prompt after a pass. One congratulation per pass: the host's pass line (a cheer in
  the same tic is dropped); the sign shows SCORE / time / BEST.
- **The mirror: THE TACTICAL RIG only.** Warning, 3-2-1, then Tactical Rig's held mirror (`mirror.show` with -1) until
  the room's task is done (`mirror.hide`); re-asked only when `mirror.up` says it is down (a load). REPEAT re-shows it
  (a no-op when up). Other booths: the ghost hand alone.
- **THE TACTICAL RIG's task:** main hand holsters, off hand draws, off hand holsters, main hand draws (any order, counted
  per hand from Tactical Rig's events and `rig.drawtic` per hand), shown on the sign, each step turning green. Kit: the
  first guns of slots 2 and 3, one in the main hand.
- **MONSTER TIERS is booth 2** (the stages; was SHOOTING GALLERY): three waves of three, World Tier Common -> Green ->
  Blue, the owner's words with the live numbers (RSQ Boss `power.colour`, RSQ Score `crit.chance.base`). **The SHOOTING
  GALLERY is booth 9** (six targets, one reload). Both count the monsters in their booth: nothing spawns past need.
- **Words:** Tutorial Text Size (`rsqct_train_text`, 2.0) on every word; each block of lines is a board, top line first;
  only the area you are in has its words up (Visual Rewards keeps 24 words / 256 letters at once: the room used to hold
  ~100 at its start, so most never showed). Buttons are named from the live bindings as controller buttons
  (`{+wr_wheel}` -> R GRIP + R STICK CLICK), NOT BOUND! in red with where to bind it.
- **The Wheel's room** is lit 240 and its wall guns are full bright.
- **Options:** "Go to Training Room" is the first row of Radiant Silvergun Options, in gold.
- **RSQoopaControls by default:** on a fresh config the first-launch screen tells instead of asking: the layout is
  written on its first input (a key, a button, a pointer move: only a menu's input may bind), Back keeps it, No puts the
  player's own buttons back. Both first-launch screens are drawn big (`RSQCT_BigAsk`).
