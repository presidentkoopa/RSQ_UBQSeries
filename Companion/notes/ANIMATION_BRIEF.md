# Research brief: animation for the companion (2026-12-23 07:25)

> **Moved here 2026-12-23 07:40** from RSQ_EngineSurvey `QZD_17.3/apply/`, where this lane had wrongly put it. The owner: "GET IT THE FUCK OUT OF THERE AND WHERE IT NEEDS TO GO". Links to the survey's own notes now go to that repo.

The owner, 07:17: "more animations? what do you need for that? research?"

For a research lane. The build lane (RSQ_UBQSeries `Companion/`, its `HANDOFF.md`) will use the answer. Do not write
code. Say what is fact with its source, what is a secondary source, and what is your own inference.

> **State, 2026-12-23 08:05: NOT SENT. No research lane has been run on this.** Since it was written the build lane
> settled question A.1 itself (Carnegie Mellon's terms and B. Hahne's conversion: `tools/mocap/bvh/READMEFIRST.txt`) and
> put ten Carnegie Mellon clips in the game. If this is ever sent, skip A.1, and in B ask only for what the build's own
> picks (`tools/mocap/clips.txt`) lack.

## 1. What the build has, so you know what an answer has to fit

- The companion is RSQ Avatar's body: **fifteen rigid pieces** (torso, collar, head; upper arm, forearm, hand and thigh,
  shin, foot, each twice). No skin, no bones in the engine, no blending of drawn frames.
- **Arms and legs are solved every tic** from where a hand or a foot should be (a two-bone solver). So a pose is ten
  numbers or so: where the hips are, how the chest and head turn, where each hand and each foot goes and how it is turned.
- 35 tics a second. The engine glides each piece between tics.
- Today's poses are written by hand: standing, a walk and run cycle made of sines, arms swinging, in the air, a hand
  up, a nod, a shake of the head, the shotgun carried and at the shoulder, the pump, down on one knee, a hand on a ledge.
- He is seen from outside, in VR, from 1 to 10 metres, by a player who can walk round him.
- No engine changes. A move can be a table of numbers in a text lump of any size.

## 2. The plan the answer is for

Take **motion capture** and turn each clip into that table: per tic, the hips' place and turn, the chest's and head's
turn, the two wrists and two ankles (and the turn of each hand and foot). The solver does the elbows and knees. The
build lane writes the converter (BVH in, table out, scaled to his body). What it needs is the right clips and the
right to use them.

## 3. Questions

### A. Sources and the right to ship (most important)
The owner, 07:36: "non commercial personal project". The pack is free, on GitHub, for a free engine. For each: what the licence says in its own words, where it says it, and whether a **converted
table of joint positions inside a mod's pk3** is allowed.
1. CMU Graphics Lab Motion Capture Database. The build lane found on 2026-12-23 that its page allows the data in
   commercially sold products and forbids reselling the data itself, even converted (mocap.cs.cmu.edu; quoted on
   paperswithcode.com/dataset/cmu-motion-capture). Confirm at the source. Is a free mod "reselling"? Which BVH conversion
   is the clean one to start from (the build lane saw Bruce Hahn's named on the CMU resources page)?
2. Mixamo. The build lane found Adobe's forum FAQ: use in any creative project, but no distribution of raw character
   or animation files, and a forum thread where game mods were left unanswered. Is a baked table in a mod inside or
   outside that?
3. Every other library worth knowing, each with its terms: 100STYLE, LAFAN1, Bandai Namco's sets, the Motion Capture
   Society's library, Rokoko's free packs, Truebones, ActorCore, any military or firearms set. Rule out, by name, the
   ones that are research-only or no-derivatives.
4. Is there a set captured **with a long gun in the hands**? A marine who runs like a jogger with empty hands and has a
   shotgun glued on will look wrong.

### B. Which clips
For each move below: the best clip or clips (library, subject and motion number or name), its length, and what is
wrong with it. Moves, in the build's order of want:
1. Run and sprint carrying a long gun; a walk; a crouched walk; walking backward and sideways (strafing) while aiming.
2. Stop and start; a turn on the spot of 90 and 180 degrees.
3. A combat roll; a dive to the ground and getting up; a slide.
4. A vault over something waist high; a climb onto something chest high (he has a ledge grab: straight up 8 a tic).
5. Hit from the front, the left, the right, behind; staggering.
6. Going down on one knee wounded; falling flat; getting up with a hand from someone; getting up alone.
7. A pump shotgun: shouldering it, the pump, a reload of shells one at a time, low ready, port arms.
8. Idles: looking round, shifting weight, checking the gun, a stretch. Hand signals: halt, move up, on me, enemy seen.

### C. How to make it sit on HIS body
1. Retargeting a clip to a body of other proportions when only the wrists, ankles, hips, chest and head are kept:
   what is the standard practice, and what goes wrong (feet sliding, hands missing the gun, floating)?
2. Foot sliding: how do shipped games tie a run cycle's stride to the speed he is really moving at, when the speed
   is set by something else (here: his following, 7 to 30 map units a tic, a marine's run being about 16)?
3. Joining moves: with no blending of frames, what is the cheapest thing that hides the seam (ease the targets from
   one clip's last pose to the next clip's first over a few tics? how many)?
4. A two-handed gun: the usual way to keep both hands on it while the body's clip moves under it.
5. What reads at 5 metres in a headset and what is wasted: which parts of a move players notice (head, chest, hands,
   feet, in what order)?

### D. Hand-written or captured?
Which of the moves in B are normally keyed by hand even in studios, and are not worth capture (hand signals, the pump,
a nod)? Where is the line?

## 4. What to hand back
One file, for RSQ_UBQSeries `Companion/notes/ANIMATION_REPORT.md` (NOT the engine survey): a table of sources with a plain yes, no or "ask" for shipping; a
table of clips per move; the answers to C and D with sources; and a list of what you could not find.
