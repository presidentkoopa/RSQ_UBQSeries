# Play Log: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `PlayLog/zscript/rsqpl/`.

## The short version, for the owner

**What it costs today.** Switched off (as shipped), almost nothing: one look at its switch each tic, each drawn frame and each hit. Switched on, it writes text to the console a few times a second, and that is all it is for.

**There is nothing here to speed up that you would ever feel.** One small change makes "off" cost truly nothing.

**What it is good for now.** It is the only thing in the series that measures **your** headset. It writes how many frames were drawn each second, the longest wait, and every wait of 50 ms or more with the map time. Every test in the other reports that says "in your headset" can be answered with it: turn on Record Play Log, press Start Log File, play, and send the file.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Should each stutter line also say what was going on: how many monsters, things and shots, and which map second? | A stutter in your headset can be traced to a mod | Longer lines in the file. Nothing in the game | Yes, before the big rebuilds start |

## 1. What it does for the player

It writes down real play so the series can be tuned from it: maps, swings, kills, hits taken, deaths, moves you did not ask for, buttons, frames. It changes nothing in the game.

## 2. Features

`PlayLog/README.md:12-27` has every row for the player.

| # | Line | Where | Your words |
|---|---|---|---|
| 1 | `MAP`, `END` | log.zs:82-98 | |
| 2 | `SWING` | log.zs:109-137 | |
| 3 | `PUSH`: moved without the stick | log.zs:146-168, log.zs:235-277 | "something in this series is causing me to occasionally move backwards" |
| 4 | `MOVE`: once a second | log.zs:170-221 | "does it not record my movement and input presses?" |
| 5 | `WRIST` | log.zs:279-298 | |
| 6 | `KILL`, `DIED`, `HURT` | log.zs:300-338 | |
| 7 | `FPS`, `HITCH` | log.zs:340-356 | |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqpl_on` | user bool | false | Record Play Log | log.zs:74 | - |

## 4. What others rely on

Nobody asks this mod anything. It asks Gun Cards for the wrist checks (log.zs:285-296). The words after `RSQLOG` are what a reader of the file looks for, so keep them.

It also holds one copy of the shared hand fix. If none of the seven mods before it on the list is loaded, this copy is the one that sends the hands' places (handsync.zs:54, handsync.zs:94-104).

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, off | The switch, through a keeper | log.zs:100-102, log.zs:74 | Free after step 1 |
| Every drawn frame, off | The same | log.zs:340-342 | Free after step 1 |
| Every hit and death of anything, off | The same, before asking whether it was you | log.zs:302, log.zs:332 | Free after step 1 |
| Every tic, on | Your move and both hands | log.zs:103-137 | Fine |
| On, as a push begins | Every monster within 1,024 looked at, once | log.zs:247-277 | Fine: rare |
| On, off hand near your face | The wrist checks, with a line at most every 7 tics unless something changed | log.zs:279-298 | Fine |
| Always | The shared hand fix | handsync.zs:64-69, handsync.zs:72-92 | Shared by the series |

**What was measured:** nothing for this mod was found written down.

## 6. Against the engine

- **Right:** the file is the engine's own `logfile`; the frame clock is the real one, read as each frame is drawn (log.zs:343).
- **Not used yet:** a `nosave` setting can be read straight, at no cost. This one is `user`, which cannot (`design/ENGINE_COST_RULEBOOK.md`).
- In VR the engine may draw once for each eye, so the `FPS` count can be double. The longest wait is still right (log.zs:19-20).

No tinted sprites. This mod cannot cause the gray voxels.

## 7. Faults found

Reported, not fixed. All small.

1. **The README gives two places for its page.** The options table says it is under Radiant Silvergun Options (`PlayLog/README.md:38`). The menu file puts it in the main Options menu (`PlayLog/MENUDEF.txt:1-4`), and the Limits section agrees with that (`PlayLog/README.md:66`).
2. **A note in the code says a throw is read from 1.5 m/s** (log.zs:10). The check uses 2.2 (log.zs:39).

## 8. How to rebuild it

Leave it as it is, with two small steps:

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **The switch becomes `nosave` and is read straight** | Off costs nothing | Counted | None. Your choice goes back to Off once, on the first start |
| 2 | **`HITCH` and `FPS` say more:** monsters, things, shots, map second | Stutters can be traced | Expected | Your call 1 |

**Risks**

- Counting the things on a map each second costs time itself. Count only as the line is written, and only while recording.
- While it records, it is part of what it measures. Compare two recordings with each other, never one with a game that was not recorded.

**Start-up weight**

| | |
|---|---|
| Script lines | 1,593; the recorder is 357, the rest is shared |
| Classes | 16 |
| Pictures | 1 (the page's own) |
| Settings | 1 |

**What a rebuild must not lose:** it never changes the game; nothing is written while it is off; the `RSQLOG` words.

## 9. Not known, and the one test

- The recorder's notes say "Code only, not run in the headset" (log.zs:33).
- **The one test:** record two minutes of a normal fight in your headset and look at the `FPS` and `HITCH` lines. That is also the "before" picture for the whole rebuild.

## 10. Parked for 3.0 on REMA (online play)

Not for now. It logs only your own player, on your own machine.
