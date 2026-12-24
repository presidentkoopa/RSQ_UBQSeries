# FIXER'S BRIEF (owner, 2026-12-24 05:32: "i like it" to: write the fixes for the serious bugs in a separate copy; they wait there until his report, then go in together)
Read /home/claude/L/BRIEF.md (the lanes' rules, engine traps, how to commit and check) and /home/claude/audit/BRIEF.md (where the engine source and teardown are). Then your findings in /home/claude/audit/read/<lane>.md and, above all, /home/claude/audit/check/<lane>.md: **the checker's corrected fix wins over the reader's**. The checkers warn where a first fix was wrong: heed every such warning.

## Rules
- Your copy: /home/claude/L/<your lane> (a full detached worktree of main). Write nowhere else in any repo. NO push, NO branch, no pk3 committed. Never touch /home/claude/presidentkoopa/rsq_ubqseries (read it freely), Forge2, weaponsets/, TacticalRig, BD22, or his rotation folder.
- FIX ONLY THE FINDINGS YOU ARE GIVEN. The smallest change that cures each. No refactor, no tidy-up, no new feature, no new option, no new word a player reads (if a fix seems to need a new word or a changed rule of the game, do NOT invent it: leave that finding unfixed and say what he must decide).
- Each fix carries a short comment with its finding number, e.g. `// ROUTE-7 (code read 2026-12-24): ...`, in the file's own plain style.
- Saves and cards made before the fix must still load and mean the same. Left-handed, no headset, partner packs absent, net play: do not break them.
- NO MAP IS EVER RUN: never call qz, the rig or any runner yourself. `/home/claude/L/check.sh <your lane> <Mods you changed>` builds and loads the scripts (load exit 0, no script error, no name clash). Where the logic can be tried offline (lifted to C++ or python in /home/claude/audit/tmp_<your lane>/), try it, the bug before and the cure after.
- Do not regenerate maps or art. No agents of your own.
- One commit per finding (or per group fixed by one change), message starting with the finding numbers. `git add` only the files you changed.

## Your report (your final message, and the same text in /home/claude/audit/fix_<your lane>.md)
For each finding: FIXED / NOT FIXED / NEEDS HIS WORD; files and lines; what you changed in one or two sentences; how you tried it and what you could not try; anything in another fixer's files that must change with it. Then the check.sh result. Nothing else.

Other fixers work beside you in the same files' other regions: keep every change small and local so the commits join cleanly.
