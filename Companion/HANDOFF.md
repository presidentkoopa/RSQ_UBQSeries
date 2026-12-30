# HANDOFF: RSQ Companion (Rip Van Tear), 2026-12-30. ONE PAGE

A second marine who goes through Doom with the player: VR first, flat screen too. QuestZDoom 17.3 and RS Engine, script only.
What he can do: `README.md`. What was tested and what is owed: `notes/CHECKLIST.md`. Older handoffs: git log of this file.

## Where he is
- **`main` is the whole of him. No other branch**: the owner wants one.
- `pk3/RSQ_Companion.pk3` on `main` is the newest Rip, file for file its source.
- **The release `companion-2026-12-29-2` has an OLDER file: without the guns of the two weapon sets.** The owner was asked whether to replace it and has not answered. If yes: put main's pk3 in that release,
  no new release; notes in plain words, and no line there about what has not been played (they had it taken off).

## Next, in this order
1. **His options menu, in the owner's words.** They have an editing page for every name, tooltip, choice and default, and will say "done". The link is in the lane's memory and in the chat, not here. No edits yet on
   12-30. Then: `MENUDEF.txt`; the tips in `language.rstips` are made from it (`python3 tools/rsmenu/menutool.py tips Companion`, then `check Companion`); defaults are in `CVARINFO.txt`; an option that is cut
   keeps its cvar until nothing reads it; names that also stand in `README.md` and `zscript/rsqco/help.zs` change with it (RSQ Controls' F1 page: `tools/f1_rows.py`).
2. The README does not yet say that he has the guns of Weapons of Saturn and Vanilla Doom Guns, and it still says that Vanilla gives him its guns. Same page in the pk3.
3. The open rows of `notes/CHECKLIST.md`.

## New since 12-29, and how far it is proven
| What | Where | Proven |
|---|---|---|
| Boom Brothers: he uses the gun you use until you take the order again | `loadout.zs` | Hidden games on both engines. Not: a saved game, 1 v 1 and Against Me with it on, no rounds left |
| Go Where I Point, Sic 'em!, Frag Out!: pick, point, pull the trigger; the owner's names for the orders | `aim.zs` (the weapon wheel lane's) | By that lane, hidden |
| The guns of Vanilla Doom Guns and Weapons of Saturn, as text | `RSQCOSET.txt`, `MODELDEF.sets`, `setguns.zs`, all made by `tools/take_sets.py`; read in `guns.zs` Load | Saturn: one hidden game on 17.3, all 11 seen in his hands (`tools/testsets`). Not: Vanilla in a game, Saturn on RS Engine, a headset, a Quest |
| Squad Tactics' floors | `lessons.zs`, `series.zs` (merged 12-30 by another lane) | See `Controls/HANDOFF.md` |

Known faults: three marines falling back, the third finds no cover; a team fight with one on your side can drag on; three against you alone is too hard.
Saturn's guns are one piece in his hands: no magazine comes out. No attachments from either set.

## How it hangs together
- `Think()` in `marine.zs` is the place to start. One file a feature, each an `extend class RSQCO_Marine`; the head of each file says what it does and why.
- The level: `tacengine.zs` asks the engine's TacMap by the service name `TacMapService`; where there is none `tacmind.zs` does it. `tacsquad.zs` is what they do with it. **Not checked against the engine's newer,
  extended TacMap** (`D:\DOOMWORK\RS_Engine_PLAY`).
- Guns: a pack's own table `RSQCOGUN` first, then `RSQCOSET.txt`, then Doom's own (`RSQCOSTD.txt`), then what script can read of a gun (`sharpguns.zs` GxMake). After a set changes: run `take_sets.py` again.
- Packing: the list of files is in `build.sh`, `/build_all.sh` and `/tools/build_all.py`. A new file at the root goes into all three.
- Other lanes call him by service (`series.zs`). Hideous Destructor's guns are a separate source, `CompanionHD/`, not in the download.

## Traps
- Names ignore case over all files of a class. A function holds at most 256 numbers and names (`body.zs` Pose is near it). No `out Vector3`. No member access on a call's result.
- `private` members are reached only inside the class. 17.3 writes its check log beside the engine under the bare name, not `log-<name>.txt`.
- Python's `zipfile.writestr(info, ...)` changes the entry it is given: compare packs from a fresh open.

## Rules, the owner's
- **No game start without their word for it**, hidden or not. A script check (`qzdoom.exe -norun`, hidden desktop) needs none. At most four games on the PC. One start does the whole list.
- No extra files to load, and no rebuild of a weapon set, for his sake.
- One Rip for them to play: `D:\DOOMWORK\lanes\companion_check\owner\Rip.pk3`. Short plain answers; no lane words, no grand names for features.
- Never invent art or words for him. Art only from the series or stock Doom, credited. It is **Monster Grab**, not Headlock (Melee's own menu still says Headlock).
- Do not touch other mods or lanes' folders. Commit and push before a reply ends.
- The owner's answers that bind the code: the whip "Cut to 64"; what he launches or kicks "Let him finish it"; his blade only while yours is out; stimpacks "From nowhere, 2 a map"; attachments "Every one you carry";
  his levels count for the player "Off by default".
- Him talking waits for sounds from the owner.

## For other bot builders
`notes/HANDOFF_BOT_DESIGNER.md`.
