# Handoff: RSQ Arcade Systems, to a new lane (2026-12-22, 17:10)

Read this first. The full history, with his words and every trap, is `design/HANDOFF_ARCADE_SYSTEMS_2026-12-21.md`; its top half is newest-last. `HANDOFF_ARCADE_LOOK_2026-12-22.md` (Parts 1 and 2) is
out of date: that art was tried and rejected.

## Where it is

- Everything is on **`main`**: `ArcadeSystems/` (source, README, `renders/`), `pk3/RSQ_ArcadeSystems.pk3`, `tools/arcade/` (art and map makers),
  `TestRig/arcade/` (tests). The old `arcade-systems` branch was merged and is deleted. Work from `main`.
- It needs no other mod. It runs on stock QuestZDoom 17.3. No engine work.
- **Nothing here has been in a headset.** Everything below is rig-run only.

## What works

| Thing | File (`ArcadeSystems/zscript/rsqas/`) |
|---|---|
| The route: five maps from what is loaded, easier left, harder right | `run.zs`, `handler.zs` |
| Break room: holograms, boards, counts | `hologram.zs`, `roomart.zs` |
| Green, red and purple neon hallways | `halls.zs`; made by `tools/arcade/hallart.py`, `mkroom.py` |
| The purple hallway behind you: everything you killed on the last map | `fallen.zs` |
| Radio, right wall | `radio.zs`; art `tools/arcade/radio_art.py` |
| Route map, left wall: touch, slap, rip off, punch to break | `handboard.zs`, `routemap.zs` |
| Memory card: slap to save | `memcard.zs` |
| Stage card, CONTINUE in the ring of fire, GAME OVER, counter | `stagecard.zs`, `continue.zs`, `fallmap.zs`, `gameover.zs`, `stats.zs` |
| Totals, ranking, staff roll | `tally.zs`, `staffroll.zs`, `STAFFROLL.txt` |
| Title screen | `mainmenu.zs`, `title.zs`; `tools/arcade/mktitle.py`, `pose_avatar.py` |

## What he has ruled. These hold

- **The look is the neon hallway.** 12:56: "you can't just settle on a theme. that was the whole point of this lane". Anything new is made of the
  hallways' own parts: OTEX steel, neon tubes, honeycomb floor, dark depth. See `design/ARCADE_LOOK.md`.
- **The purple hallway stays as it is.** 13:12: "KEEP IT".
- **Almost no words.** On the radio only the stations' names. No titles, no hint lines, no slogans, no made-up names for things. A word a player
  reads needs his message behind it: `tools/arcade/words.py` stops the build otherwise, and `design/arcade_systems/WORDS.txt` holds the words.
- **Talk to him the same way:** few plain words, no invented names, no explaining. Show the thing running.
- **No casino look:** no number walls, no gold slabs, no bursts of color, no rewards raining down.
- **When he sends a picture and says yes, build that picture.** The radio's first try was my own design and he threw it out; the one built to his
  picture 32 stayed. (Other renders are first drafts and a direction, not a spec.)
- **What hangs in the room must do something for him in the game.** The weapon idea for the purple hallway failed that test.
- Never remove something he has seen without his word. No torches. The word QUEST is off everything a player reads. VER 2.83. Miniboss's own Big
  Boss card stays. No camera shake, nothing flashes. Do not touch gold, XP, Rank or monster behavior. Two motion controllers for everything.
- Never start subagents without asking first. Commit and push always, without asking. Rig-proven is enough for `main`.
- He has 30 projects and does not want to be the tester.

## Art: what went wrong

GAME OVER, the tally, the ranking, the stage card and CONTINUE are older than the neon look and do not match it. I tried new end-of-level
art many times today and **he rejected all of it**: the heap, the bench, the stage, the group portrait, and last a neon cracked helmet ("pure slop.
toss it"). None of it is in the mod. Do not bring it back.

- What worked: real 3D things in the room, lit and moving (hallways, holograms, radio), and the title's one big marine.
- What failed: flat pictures I made up.
- He pointed out at 16:48 that I was avoiding the Doom marine in drawn art. That is true: I will not draw id's marine, or redraw the Doom cover in
  neon, which he asked for at 16:50. Showing the Avatar model that is already in the mod is fine. Say this at the start if art of him comes up; I
  did not, and it cost him hours.
- My last offer to him: he sends a picture he likes, we put it in the game. He has not answered.

## Open. None of it is ordered; ask which, one question

1. GAME OVER, tally, ranking, stage card and CONTINUE in the neon hallway look.
2. RADIO on the title screen does nothing yet.
3. A weapon bench in the break room (his idea, 09:09: "better examine your weapons").
4. Passwords, as old arcade games had them (his idea: two players with the same mods share a route by password; `design/HANDOFF_ARCADE_LOOK_2026-12-22.md` Part 3, measurements in `..._LOOK_B_...` section 6).
5. Sounds for the memory card and the route map. He said he would find the card's.
6. Net play: the radio, route map, memory card and CONTINUE do nothing in a net game.

## Not proven

- A headset: sizes, reach, how hard a slap must be, the frame rate on a Quest (a two-map room is about 2,000 pieces).
- The radio with the real SynthDoom, Yamaha and Cosmic Horror files, and how any of it sounds. The rig has no sound and those mods were not here.
- The radio's wave and the hallways' pulse follow our own song only. A script cannot hear other music.
- The title's marine is a copy of the Avatar's older pieces. The Avatar changed on `main` today (it now has two marines); the title was not updated.
- A game saved in an older version of the break room does not load.

## Building and testing

- Build: `sh ArcadeSystems/build.sh`, then move the pk3 into `pk3/`. Or `python3 tools/build_all.py ArcadeSystems`. The word check needs the whole
  repo checked out (it reads the other mods' credits).
- The repo is large: `git clone --depth 1` took about three minutes and 7 GB. Never run `git ls-tree -l` on a partial clone.
- The room is generated. Change `tools/arcade/mkroom.py`, not `maps/`.
- The rig on Linux is `tools/rig` (`HANDBOOK_test_rig.md`). This lane's tests: `TestRig/arcade/tools/README.md`. Before a push: a whole route, MAP01 to MAP06 straight with nothing changed, a save and a load.
- ZScript names ignore case, so a member and a method can clash. Words that cannot be names here: `out`, `map`, `in`, `until`, `dot`, `long`,
  `each`, `play`. `func(...).z` does not compile: put the vector in a variable first.
- After a loaded save only static handlers get `WorldLoaded`. `RSQAS_Loaded` in `handler.zs` hangs everything again; add new things there.

## First message for the new lane

> Read design/HANDOFF_ARCADE_SYSTEMS_2026-12-22.md in presidentkoopa/RSQ_UBQSeries and take over RSQ Arcade Systems from main. The look is the
> neon hallway. Few words on screen, few words to me. Tell me in one line what you'll do first, then do it.
