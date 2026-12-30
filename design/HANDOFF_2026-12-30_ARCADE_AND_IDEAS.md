# Handoff, 30 December 2026: the Arcade, the downloads and the ideas

The lane "Faster dynamic lights for every mod" closes here, at the owner's word.

## Start none of these without the owner's word
The ideas: `IDEAS_2026-12-30.md` lists them all. The color tile game was tabled, then he added the playspace (platform grid, islands, grapple points, special bits, templates, a floor that
changes by what happens); that is in `arcade_systems/COLOR_TILE_GAME.md`. His own words and decisions stand apart from Claude's proposals in every note.

## Done
- **Engine** (RS_Engine main, up to 7a62d0ff): signs and holograms drawn in groups, copies of furniture in one call, many map packs that each have a MAP01, camera screens by turns.
  Notes: `docs/MAP_PACKS_AND_BREAK_ROOM.md` there. The old branch `claude/zdoom-lights` is an earlier form of the same; nothing in it is missing.
- **Arcade:** the page to choose a map pack, the parts bench, four lockers, the bathroom mirrors lower. The download is the FULL room; the source here builds the small one
  (`SIDE_ROOMS = 0` in `toys.zs`). Do not pack the Arcade with `build_all.py` and put it over the download: the rooms would be gone.
  The full one: `python tools/arcade/full_room/build.py <the last full pk3> <new pk3>`; it makes today's download again, file for file.
- **Downloads, 30 December:** everything the front page offers is packed from its newest source. Merged into main the same night: Avatar's steps-aside, Ballistics' Dakka look, Squad
  Tactics' floors, Companion's hands test.
- **`Desktop\RSQTEST`:** 29 pk3s, one of each, no monster color packs. Load one wheel, and no Distance Grab beside Avatar (it is inside).

## Never seen in a game by anybody
The parts bench, the lockers, the mirrors, the map pack page, several packs with a MAP01, the engine's new drawing, Avatar's gear and elbows, Ballistics' gold trails in a headset. All of it
loads without script errors on RS_Engine; the merged mods on QuestZDoom 17.3 too, but the Arcade was not tried there.

## Known and left
- Companion's F1 page: "Tried to replace menu 'ReadthisMenu' with a menu of different type" (`Companion/MENUDEF.txt` line 36), on both engines, with RSQ Controls loaded. It was there before.
- `RS_ENGINESAW` stays a branch: its throw needs RS_Engine, and Avatar has ShieldSaw inside for 17.3.
- `tools/arcade/words.py` still stops on about a dozen older words (Random Hallways, KNOCK, FOR, MORE, RIP, some menu tips). They wait for the owner.
- Map packs that change the same monsters, sprites or sounds still get in each other's way.
- The midnight Avatar with smaller pictures lies in the owner's rotation folder only; the download has the big ones.

## On this PC
`D:/DOOMWORK/RSQ_UBQSeries-main` stands on the local branch `arcade-saved-1229`, whose history has no root in common with main: **never merge it.** Its `pk3` folder shows as changed because it
holds the newest downloads. Work from a fresh checkout of main. On Windows, pack Avatar from a checkout with `core.autocrlf=false`, or `shield_in.py` stops.
