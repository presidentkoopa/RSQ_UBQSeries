TEST ONLY (never ships): the Training Room on the QuestZDoom 17.3 rig (2026-12-12, phase 1).
  python3 build.py        RSQ_Controls.pk3 from this checkout into /home/claude/proof/training/pk3 (never into pk3/), and the probe
  python3 run.py alone    Doom 2 + RSQ_Controls.pk3 only: every booth dark with its door open; the player walks the hall end to end
  python3 run.py full     Brutal Doom + BD22_VoxelPack + BD22VR + every RSQ pk3 (proof/new, Gun Bonsai VR left out: it needs Gun
                          Bonsai itself) + this Controls + the probe: a scripted player passes all four booths
Wrap each run in  flock -x /home/claude/rig.lock . rsqct_training_debug 1 prints the room's "RSQCT TRAIN" lines.
probe/: TRNP_Bot -- the weapon-set proofs' off-hand magazine robot (BD22 VR's RSR), an aim bot steering qzt_rhand along the
hand's ray (QuestZDoom: yaw AttackAngle + 90, pitch AttackPitch up, as RSQ Wheel reads it), and a Wheel bot that points the
hand at the ring's cards and takes a lit one with the Wheel's own "wr_grab" event. rsqct_layout_asked is preset so the
first-launch RSQoopaControls question does not open (a menu pauses the game).
Phase 2 (2026-12-12): python3 run.py alone p2   Controls only: the first-load question (rsqct_train_asked 0 -> 1), the
  hall, the side rooms, booths 9 and 10 SKIPPED on their plates (10 after its coin), the exit to MAP01.
python3 run.py full p2      phase 1's script, then the side rooms and booths 5-10 (zs/moves.zs: scripted swings for the
  punches and throws, the pull's flick, the watch sweep, the swat; the aim bot and the magazine robot for the fights).
python3 run.py full p2only  the same with booths 1-4 SKIPPED on their plates (shorter).
2026-12-14 (the Tutorial rework, code only): every booth and the entrance now ask before they start; the scripts answer
  with the console's "netevent rsqct_answer N" (1 YES, 2 NO, 3 REPEAT, 4 SKIP) after each booth's warp (Y in run.py).
  Booth 9 (MONSTER TIERS) needs RSQ Monsters now: dark in "alone". rsq_mon_bdtier_debug 1 in "full" prints RSQ Monsters'
  "BDTIER: world tier N" lines as the booth ranks up.
