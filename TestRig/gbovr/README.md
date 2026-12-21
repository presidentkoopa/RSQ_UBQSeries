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
- `menuwalk`: `rsqgb_menusound_debug 1; netevent mw_go` -- opens the main menu and presses select through the new-game
  path (Down x3 on the difficulty, to a "mustconfirm" one), logging each menu and each sound. 2026-12-19, the owner's
  order + Brutal_Difficulties: SkillMenu is an OptionMenu; main/main/main/main(difficulty)/main(Yes); Back on the ask:
  denied. Before the fix nothing sounded from the difficulty on.
- `hrprobe`: `netevent hr_reg` (is Bandoliers registered), `hr_homing` / `hr_solo` (a level-5 homing rocket past a
  DyingImp; prints what it locks onto), `hr_reviv` (an Imp killed at health+1 with Revivification armed). 2026-12-19:
  not registered; DyingImp CANTSEEK by its first tic, the rocket went to a live MinigunGuy (pushed build: the DyingImp,
  10 tics); the Imp raised as a friendly minion. (10000 damage gibs it: nothing to raise.)
- `lsprobe`: `netevent ls_test` -- legendaries split by hand: the kiosk service sells three Rifle offers (main, off,
  main), then drops and a faked old save. 2026-12-19 with BD22 VR Reloaded 3.0.6.2 + RSQ Miniboss: main AntiTree, off
  Wrangler, the third replaced the main only; a drop with both full: 2 (lying); off emptied: the drop went there; the
  old save got the main record on the off copy too.
- `ngprobe` (no-gun XP), `khprobe` (kiosk helmet and win levels; needs RSQ_Miniboss, RSQ_Score, RSQ_TacticalRig),
  `ocprobe` (Overcharge), `scprobe` (Adrenal / Battery / Armorer; needs RSQ_SlowMo, RSQ_FnF, RSQ_GunCards), `qwalk` (Quit
  Game + Yes, with QZ_SNDLOG=1). Results 2026-12-19: see CHANGELOG.md.
- `x2probe`: Expanded Gun Bonsai off / on and the second card batch (needs RSQ_Score, Grapple, DistanceGrab, Grenade,
  SlowMo, Melee). 2026-12-19: see CHANGELOG.md.
- **The rig keeps settings**: a cvar set in a run's script is saved to `/tmp/r/config` and holds in the next run. Set
  every cvar a test depends on in its own script (`rsq_gb_mapclear 1` before a map clear test).

Load orders checked 2026-12-18 (compile clean, probes as above): doom2 + brutal22test6 + Gun Bonsai + RSQ_Monsters
(ColorfulHell) + GBOVR + Visual Rewards; doom2 + RSQ_BabelTiers_Common (Project Babel) + Gun Bonsai + GBOVR + Visual
Rewards (map clear paid the pistol, 0 -> 4000/4000).

**The owner's full order (2026-12-18 22:33)**, XMVE from the BD22 Reloaded repo's pk3/: doom2 + brutal22test6 +
02_BD22_VoxelPack + 1.2_BD22_VR-Reloaded_3.0.6.1 + 04 XMVE 1.3.1-BD22 + 06 XMVE Doom2 + 07 XMVE NoDropGuns + Gun Bonsai +
RSQ_Monsters + GBOVR + Visual Rewards: compile clean (XMVE's own "Unknown class ...Fatality" warnings only); hitbox 80 /
166 XP; double kill on XMVE's DyingHelmetZombieman 0 then 1; map clear 0 -> 4000/4000. The voxel pack is still
needed: VR Reloaded 3.0.6.1's MODELDEF.rsqvox names 202 models/bdvox/*.kvx and ships none (without 02 the engine stops
at its line 568, LSKLA.kvx). XMVE audit: 13 monster-flagged -COUNTKILL classes; 11 are dying bodies by name; the 2
others (EvilMarine 120 hp, HS the Overlord's Hades Sphere 35 hp) are real enemies and keep their kills; none is 1000+ hp.
`dkprobe` takes the body class in its Put(...) line (DyingImp for BD22, DyingHelmetZombieman for XMVE). `hbprobe` takes
the nearest head hitbox's master (XMVE's random spawners put other monsters in the Baron's place).
- `gprobe`: `netevent g_stat` (health, stamina, max health, player level / XP / XP owed) and `netevent g_heal` (90 hp,
  two BD22 Medikit2). 2026-12-19, the owner's order with his D: BD22 VR Reloaded 3.0.6.1 and no voxel pack: Max Health 3
  -> max 130, medikits to 130 (100 without); respec of a level-3 Rifle with `bonsai_upgrade_choices_per_gun_level 1`
  (autochoose) re-chose 3 levels and the player stayed level 1, owed 0; `rsq_gb_start_levels 3` -> 9 player XP waiting.
