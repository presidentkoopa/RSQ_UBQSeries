# TestRig/gbovr: GBOVR on the rig (TEST ONLY, never ships)

The rig is `tools/rig/bin` (QuestZDoom 17.3, Linux). GBOVR needs Gun Bonsai 0.10.6 loaded: `build_gunbonsai.sh` builds it
from ToxicFrog's tag. Game data: doom2.wad and brutal22test6.pk3 (the owner's E:\DOOMWork).

    cp -r tools/rig/bin /tmp/r && cp tools/rig/PINS /tmp/r/
    sh TestRig/gbovr/build_gunbonsai.sh
    # compile check
    /tmp/r/qz -norun -iwad doom2.wad -file brutal22test6.pk3 /tmp/GunBonsai-0.10.6.pk3 pk3/RSQ_GunBonsaiVR.pk3 pk3/RSQ_VisualRewards.pk3
    # a run: -nosound -warp 1 -skill 3 +logfile <log> "+<console script>" with QZ_RES=200 EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1

Probes (zip each folder into a pk3, load it last):
- `dkprobe`: `netevent dk_test` -- the player kills a BD22 DyingImp body, then a Zombieman, and counts Explosive Death's
  blasts (give the gun the upgrade first: `netevent "bonsai-debug,w-up,::ExplosiveDeath" 1`). 2026-12-18: 0 then 1
  (before the fix: 1 then 2).
- `hbprobe`: `netevent hb_test` -- a BD22 Baron (spawn ALLOW_REPLACE, left to its own Spawn state: its head hitbox comes
  in Stand); its Baron_NobleHeadshot is hit for 40; prints the Baron's loss; `netevent bonsai-debug,info` shows the XP.
  2026-12-18: the Baron lost 80; 166 XP (before the fix: 119, paid for the hitbox).
- Map Clear Bonus: `sv_cheats 1; rsq_gb_mc_kills 100; rsq_gb_mc_secrets 0; wait 140; kill monsters; wait 210;
  netevent bonsai-debug,info` -- the rifle 0 -> 4000/4000. With `rsq_gb_mc_secrets 100`: nothing.
- `mcprobe`: `netevent mc_stat` -- the map's kill / secret / item counts, the Map Clear handler's state, the MVP gun.
- **The rig keeps settings**: a cvar set in a run's script is saved to `/tmp/r/config` and holds in the next run. Set
  every cvar a test depends on in its own script (`rsq_gb_mapclear 1` before a map clear test).

Load orders checked 2026-12-18 (compile clean, probes as above): doom2 + brutal22test6 + Gun Bonsai + RSQ_Monsters
(ColorfulHell) + GBOVR + Visual Rewards; doom2 + RSQ_BabelTiers_Common (Project Babel) + Gun Bonsai + GBOVR + Visual
Rewards (map clear paid the pistol, 0 -> 4000/4000). The BD/XMVE tier packs carry art only; XMVE's own pk3s are not in
the repo, so XMVE's dying bodies are covered by name and not run.
