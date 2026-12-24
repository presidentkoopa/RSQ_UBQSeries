# fixambush: the hallway fight. Report, 2026-12-24

Copy: /home/claude/L/fixambush, two commits on its detached HEAD over main 83f9e04f8. One file changed: ArcadeSystems/zscript/rsqas/ambush.zs. arena.zs, handler.zs and Gadgets are untouched. No map was run.

## ARENA-1, ARENA-X1, ARENA-X5: FIXED (commit 20fe34987)
- **Where:** ambush.zs 279-294 (new `Behind()`), 308-309 (Doors), 575-576 (Stir), 596 (Finish), 661-664 (WorldTick; the old once-only lines for slab 6 are gone).
- **What:** the checker's fix as written. Both slabs behind him are judged every tic: open for any living player past the slab's middle on the wrong side, shut when all are well past it (44 for slab 7, 20 for slab 6, the old distances), left alone in between. A slab is given Floor_Stop (275) before it is asked to open, Finish() opens slab 7, and Stir() leaves a monster in the hall while slab 7 is open. No new saved field, no player moved.
- **One line more than the checker's diff:** line 664, `else if (act == WON) doorWant[7] = 1;`. Without it a save made after the waves had run out with him still in the hall stays locked, because Finish() ran before the save. It can be dropped without harm to the rest.
- **Tried offline:** /home/claude/audit/tmp_fixambush/slab.py (`python3 slab.py`, ends "ALL AS EXPECTED"). It is ambush.zs's slab code line for line, with the engine's floor mover that never crushes, today's rule and the cure side by side.

| Way in | Today | With the fix |
|---|---|---|
| Red remote to his start (y -1428) in a wave | shut in the hall | back in, slab shut behind him |
| Pad left in the hall, trigger in the chamber | shut out | back in |
| Step back at once, run back after 6 tics, jump back after 30 | shut out, all three | back in, all three |
| Coop: one dies and respawns in the hall; both die | shut out | all in, slab shut again |
| The closet: back over slab 6 as it rises at tic 84 | sealed in the box, the fight never begins | out, and on into the chamber |
| Pad left in the closet, used in the fight | sealed in the box | out by both slabs |
| Sentry on slab 7 as it shuts, then the remote | never opens | opens (without the Floor_Stop line it does not) |
| Sentry on a gate's slab at a wave's end (X5) | that gate never opens again | opens |
| Leaning on the shut slab from the chamber, 600 tics | - | he gets to y -684, the slab does not move (the reader's first rule let him out) |
| Save already locked, in a wave | locked | freed |
| Save already locked, after the waves ran out | locked | freed, by line 664 only |
| He walks in and never turns | - | the same slabs tic for tic until the fight is won (4,496 tics compared); after it slab 7 opens too |

- **Not tried:** the game itself. The model is one line along the hall, so walking round a sentry, and monsters that follow him into the hall, were not tried. The shortest run is the checker's: `map RSQAMB`, a pad in the hall, walk in, pull the trigger.
- **Other fixers' files:** none.

## ARENA-X4: NOT FIXED
The same change does not cover it. The checker's cure is a line of its own that moves the player out of the gate by itself, and only while a wave still stands. Whether the game may move him is his to say.

## ROUTE-X7: FIXED (commit f5150312e)
- **Where:** ambush.zs 627-634, Onward().
- **What I chose:** if the map he chose is not loaded, he goes back to the break room (`RoomFor(level.cluster)`, which is RSQAR00, the hallway's own `next`) instead. The card is written as after any win there: still playing that map, the hallway behind him, its kills and time added once. Nothing is erased. If even the room were missing, no level change is made at all.
- **Why the room:** it is the state ROUTE-1 asks for. He stands somewhere safe, both halls offer the missing map again, and New Route is in the options.
- **Must go in with it:** fixroute's ROUTE-6 (commit c5a41f5cf in /home/claude/L/fixroute, handler.zs Go). With it a hall whose map is missing takes nobody and the run waits. Without it, main's Go (handler.zs:652-658) drops the whole route the moment he walks into a hall there.
- **Left in fixroute's file, not touched:** handler.zs:504 sets the hallway's own NextMap to the same missing map. RSQAMB has no exit line, so only a console command or another mod's exit would use it.
- **Tried offline:** /home/claude/audit/tmp_fixambush/onward.py. Pack loaded: on to the map, as before. Pack missing: today the console and the session gone, with the fix the room and the card whole. Not tried in the game.
- **To know:** the room then shows him a resumed run, the same state as after quitting inside a map (ROUTE-X2 is about that state). With Pistol Start on, the later walk from the room takes what he carries, as any resume does.

## ARENA-2, ARENA-3: NOT FIXED here: the pack is not in the repo. The diff is written
- **Where the pack is:** the handoff and the changelog both say "not in this repo", and git tracks no file of it. The copy read is /home/claude/built/RSQ_CorruptionCards-v6.3b-RSQOpt.pk3 (sha256 90724762...), the one with the break room patch. The pack of the same name in his rotation folder (/mnt/user-data/uploads/__CurrentRotationDONOTDELETE/, only read) is the older one with no patch at all.
- **The diff:** /home/claude/audit/fix_fixambush_corruptioncards.diff, with file names and line numbers of that copy. It is the checker's cure: one `CCards_Functions.RSQPlace()` (functions.zscript:149), used at main.zscript:780 and 1006, actors/tools.zscript:548 and thinkers.zscript:29, all four together. The two wrong cures are not in it.
- **Tried:** `patch -p1 --binary` on a fresh unpacking applies it and gives /home/claude/audit/tmp_fixambush/cc_fixed byte for byte. **Not compiled and not played:** check.sh loads no Corruption Cards, and I started no engine.
- **What changes for him:** his cards do nothing in the hallway fight. In the break room he can be hurt and can hurt again, as without the pack.
- **Not applied, by the brief:** the reader's stopgap inside the repo (take the item off both fighters, arena.zs after line 946). It would cure the ring only, not the hallway.

## check.sh fixambush ArcadeSystems
- Built RSQ_ArcadeSystems.pk3 (5,135 files) from my copy; it holds the final ambush.zs.
- **load exit 0**, no script error, no name clash, no warning from ambush.zs.
- words.py names four lines as not his words, in MENUDEF.txt:46 and language.rstips:10, 13, 16. I did not touch those files. My one new console line is not among them.
