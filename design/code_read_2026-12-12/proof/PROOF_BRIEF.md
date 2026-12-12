# Rig proof brief (shared by every proof agent)

The owner released the RSQ series (branch main) and wants to ship an update built from branch bugfix/code-read.
Your job: PROVE on the real engine that specific bugs exist in the RELEASE and are gone in the FIX, with numbers,
so he can say so in the release notes. A proof is: the same scripted scenario run once with OLD pk3s and once with
NEW pk3s, and a measured number that differs the way the fix claims (and that nothing else broke).

## Materials
- OLD (the release): /home/claude/proof/old/*.pk3 (RSQ_*.pk3 from main; WS_GNRC.pk3 / WS_WoS.pk3 = the shipped weapon
  set pk3s). NEW (the fix): /home/claude/proof/new/*.pk3 (same names). Never rebuild these; never edit the repo.
- Repo (read for code and tools; DO NOT edit/commit): /home/claude/rsq_ubqseries. The fixes are described in BUGS.md
  and in each commit (`git -C /home/claude/rsq_ubqseries log main..bugfix/code-read`). Reviews with file:line in
  design/code_read_2026-12-12/.
- The rig: the real QuestZDoom 17.3 Linux build, driven through
  /home/claude/rsq_ubqseries/weaponsets/rigws/rig.py `run(name, pk3s, script, secs)` (read it, and
  tools/rig/HANDBOOK_test_rig.md, tools/throwrig/ (throwrig.py, probe/zscript.txt: tpr_* network events, a swing
  table), tools/rig/engine/glue/qz_linux_glue.cpp for the console cvars: qz_hmd "x y z pitch yaw roll" (metres,
  degrees), qz_rhand / qz_lhand (same), qz_lstick / qz_rstick "x y", qz_rtrigger / qz_ltrigger, qz_hz (frames a
  second), qz_* buttons). Set env: WS_IWAD=/mnt/user-data/uploads/DOOMWork/doom2.wad, WS_RUNS=<your dir>/runs,
  QZ_RES=80, WS_RIGBIN=<your own copy dir, e.g. /tmp/rigbin_<you>> (so runs don't share a config).
  Brutal Doom when needed: /mnt/user-data/uploads/DOOMWork/1.00_brutal22test6.pk3 (load it FIRST, before RSQ pk3s).
- Worked examples: /home/claude/proof/stairs_kit (mkstairs.py builds UDMF test maps: flat / stairs; run.py walks a
  drawn ShieldSaw up and down and counts THROW debug lines) and /home/claude/proof/batch_session.py (a whole-series
  session script). Each mod has debug cvars that print what it does (grep CVARINFO for *_debug); prefer reading
  those, or write a tiny TEST-ONLY probe pk3 of your own (ZScript EventHandler printing state each tic) in your
  directory — never ship it.

## Rules
- Serialize engine runs: wrap every engine launch in `flock -x /home/claude/rig.lock <cmd>` (two cores only).
- Batch: put several scenarios in ONE launch where they don't interfere (use `map`, `wait`, `echo MARK` lines).
  Budget: about 6 launches per agent all told (old + new + fixes to your own script). If a scenario can't be made to
  show the bug in the OLD build after 2 tries, stop and report that honestly (an unproven bug is still fixed in code).
- Always prove the OLD build shows the bug: a fix shown only on NEW proves nothing.
- Nothing is a headset test: write "rig" not "headset".
- Work in /home/claude/proof/<your area>/. Write /home/claude/proof/<your area>/RESULT.md: one table row per proof
  (bug | scenario | OLD number | NEW number | verdict PROVEN / NOT REPRODUCED / REGRESSION), then the exact
  commands to re-run, then anything that looked wrong in NEW (a regression is the most important thing to report).
  Keep logs in runs/. Final message: the table and a one-paragraph summary.
