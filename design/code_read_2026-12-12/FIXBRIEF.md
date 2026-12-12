# Fixer brief
Repo: /home/claude/rsq_ubqseries (branch bugfix/code-read). You fix ONE mod's confirmed findings from /home/claude/review/<Mod>.md.
Rules:
- Edit only files inside your mod folder. Never edit generated template copies (throw.zs/throwcore.zs, handsync.zs, cvkeep.zs, lookup.zs, rsmenu.zs, gestcopy, GENERATED files); if a fix belongs in a template, say so in your report instead.
- Do NOT run git (no add/commit/stash/checkout) — the lead commits. Do NOT launch the engine or test rig.
- First re-verify each finding by reading the code; skip any you find wrong and say why. Fix minimal and in the code's existing style (its long explanatory comments: add a short dated comment "2026-12-12 code read:" saying what was wrong and why the fix).
- Keep behaviour the owner chose (README / owner quotes in comments) unless it IS the bug. Don't add menu rows unless the brief for your mod asks.
- ZScript compiles strictly: declare variables before use, match scopes (play/ui/clearscope), no `out` Vector3 params, no functions returning several Vector3s (QZD 17.3 VM faults noted in the code).
- If the mod has a CHANGELOG/README section listing fixes, don't touch it; the lead writes the changelog.
Finish with: per finding — fixed / skipped (why); files changed; anything the owner should test in the headset.
