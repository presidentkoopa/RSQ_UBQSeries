# ATTIC: removed docs (history, NOT instructions)

These files were taken out of the tree because the code had moved past them. Do not follow them.
Read one only to learn history: `git show 64147a36e4:<path>` (the commit just before the removal; it is in this branch's history)


## 2026-12-07, uncited rig evidence and the wheel's work queue (from eb3f21e976)

Read with `git show eb3f21e976:<path>` (a folder: `git ls-tree -r --name-only eb3f21e976 <folder>`, then each file).

- `Wheel/WHEEL_WORK_QUEUE.md` (63 lines, last changed 2026-10-30): items 1 and 3 are done in code, and the owner dropped item 2 (the star chart and hex redesign): "wheel is fine as it is" (owner 2026-12-07). Code comments in Wheel still cite its item numbers
- `Graveyard/tools/rigtest/evidence_1106/` (4 files, last changed 2026-11-07): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Grenade/docs/rig_2026-11-03/` (32 files, last changed 2026-11-04): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `GunBonsaiOffhandVR/docs/rig_2026-11-16_bugfix/` (2 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Miniboss/docs/rig_2026-11-16_fix_mbgcgd/` (3 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Miniboss/docs/rig_2026-11-16_words_toasts/` (5 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Miniboss/docs/startfight_2026-11-15/` (3 files, last changed 2026-11-15): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Miniboss/docs/tethers_2026-11-15/` (11 files, last changed 2026-11-15): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Miniboss/docs/tierup_2026-11-15/` (3 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Monsters/docs/rig_2026-11-16_bugfix/` (7 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Monsters/docs/rig_2026-11-16_flash/` (5 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `QuestSaber/docs/hilthand/rig_1103/` (3 files, last changed 2026-11-04): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `SlowMo/docs/rig_2026-11-16_revive_chip/` (3 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `SlowMo/docs/rig_2026-11-16_slowfx/` (11 files, last changed 2026-11-16): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `TacticalRig/docs/rig_2026-11-23_chest/` (1 file, last changed 2026-11-23): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Whip/tools/rigtest/evidence_1103_holster/` (4 files, last changed 2026-11-04): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)
- `Whip/tools/rigtest/evidence_1113/` (14 files, last changed 2026-11-13): dated rig evidence; nothing in the repo cites the folder or any file in it (owner 2026-12-07: attic the uncited dated rig-evidence folders)

## 2026-12-07, mod folders and GBOVR_TREES.md (from b73d810dc4)

Read with `git show b73d810dc4:<path>`.

- `GBOVR_TREES.md` (1686 lines, last changed 2026-11-22): the draft progression design (the L0 audit and the trees), started 2026-11-02 from GBOVR_SWARM_HANDOFF.md; the trees are built, and code comments still cite its section numbers (owner 2026-12-07: GBOVR_TREES.md to the attic)
- `DistanceGrab/docs/FINDINGS_2026-11-27.md` (187 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: built 2026-11-27 (flight.zs:599 AMMO FULL)
  - F2: fixed 15c7e4ae42: a carrying hand skips the Rig's "rig.busy" (reach.zs BusyWhyNow)
  - F3: done 2026-12-07 lane B: Catch Window default 12 tics; a saved 4 moves to 12 once (aim.zs Migrate generation 4)
  - F4: fixed 15c7e4ae42: the release event carries the hand, the commit tick goes to it (door.zs Release)
  - F5: done 2026-12-07 lane B: Distance Grab off stops Use / palm / grip doors and palm switches too (door.zs WorldTick)
  - F6, F7, F8, F10: built 2026-11-27: the Grab Keys are gone (KEYCONF removed)
  - F9: not real now: RSQ Accessibility (its Reach button) is removed
  - F11: fixed 15c7e4ae42: saber / fist comments and the dead "saber.lit" loop (reach.zs, grab.zs, CVARINFO)
  - F12: fixed 15c7e4ae42: MAPINFO's role list follows the handler list; tell.zs note
  - F13: fixed 15c7e4ae42: Distance Grab out of WHO_OWNS_WHAT's upgrade-levels row
  - F14: fixed 15c7e4ae42: OFF_WAIT / offWait deleted
  - F15: done 2026-12-07 lane B: Grip Takes Door reads the grip key only (door.zs)
  - F16: settled by rig 15c7e4ae42: a level handler gets no WorldLoaded on a save load (door.zs is right; the five IsSaveGame tests never run)
- `DistanceGrab/docs/HANDOFF_2026-10-26.md` (306 lines, last changed 2026-10-28): a dated lane handoff; the code has moved past it (owner 2026-12-07: sweep the mod folders' stale docs)
- `FlashFlare/docs/FINDINGS_2026-11-27.md` (141 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: fixed 15c7e4ae42: the strike reads the fastest window of all (handler.zs Peak's 3rd/4th values)
  - F2: needs the owner: the throw still uses the "ahead" window (shared with Grenade); proposal: use it only when at least half the fastest
  - F3: needs the owner: a too-slow let-go is silent; proposal: a short low buzz
  - F4: fixed 15c7e4ae42: the flashlight's take waits for the two-hand steadying (torch.zs Keep, takeWant)
  - F5: done 2026-12-07 (lane FXA): from FnF's side, no SlowMo edit: a thrown flare asks RSQSM_Service "scale" and slows its flight and burn (burn.zs Slow); rig: at x0.25 it moved 15 units and burnt 2.5 tics per 10 tics (60 and 10 at full speed)
  - F6: built 2026-11-27 (handler.zs:245 RSQFF_Held.prevOff; torch.zs the same)
  - F7: done 2026-12-07 (lane FXA): Shoot Out Flares and Bones Drop Battery Bits on the front page (still Off)
  - F8: needs the owner: the single flare pickup is never placed; proposal: scatter singles beside the boxes
  - F9: fixed in part 15c7e4ae42: Debug Log prints each key code going down; a "press your grip" row is for the owner
  - F10: fixed 15c7e4ae42: UiTick lets the grip go while a menu is open
  - F11: fixed 15c7e4ae42: the clip reads its own player's offsets (torch.zs Clip)
  - S1, S3, S4, S6: fixed 15c7e4ae42 (2.2 m/s, one buzz, the Show Hand tip, "could" for the Rig events); S2: not real (the old name can no longer be read; comment fixed); S5: not real (the shared fling template); S7: needs the owner (one name for the mod)
- `GlowInTheDark/docs/FINDINGS_2026-11-27.md` (110 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: fixed 2026-11-27 by the coordinator (build_all.sh:119 packs CVARINFO.ddz / MENUDEF.ddz / KEYCONF.txt)
  - F2: not real on a save load (rig: no WorldLoaded for a level handler); fixed 15c7e4ae42 for a hub map you come back to (ddz.zs keeps its base)
  - F3: needs the owner: a darkness change still writes every sector from its map-start light; proposal: Darken the Map off by default, or track the map's own light changes
  - F4: not real now: the README was rewritten from the code
  - F5, F6, F7, F8, F9: fixed 15c7e4ae42 (Shuffle tip, service note, profile note, "key" comments, keysMask gone)
- `Grapple/docs/FINDINGS_2026-11-27.md` (148 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: built 2026-11-27 (the air spike back; the pull-to-you deleted)
  - F2: fixed 15c7e4ae42: the tip and CVARINFO say the marked monster after a kick and double jump
  - F3: already fixed: no "Old Pull" heading in MENUDEF.txt
  - F4: fixed by 3e74e7d5ca (fling, then the snap at the lip; core.zs:1063 "no 45-tic give-up")
  - F5: Score built 11-27; Melee fixed 15c7e4ae42 (shove.zs and the gesture template ask g2.mode / g2.air); VisualRewards' "hooked" ask is dead (see VisualRewards F17)
  - F6: fixed 15c7e4ae42: the kick-off's double jump spends the plain one
  - F7: already fixed: the three settings deleted (CVARINFO.txt:8)
  - F8: done 2026-12-07 (lane FXA): one event bite.monster; Heavy / ClassIs / Pullable / Baron / MinibossAs deleted (util.zs); Miniboss's No Yank row, rsqmb_boss_noyank and its "yank" answer deleted
  - F9: done 2026-12-07 (lane FXA): rsqgr_apex_hover and the apex hover code (apexWatch, apexDJ, APEX_TICS) removed
  - F10: fixed 15c7e4ae42: design/KEYBINDS_PLAN.md says one key and no rope
  - S1: fixed 15c7e4ae42 (the apex comment, the aim line); S2: not real (README from code); S3: fixed 15c7e4ae42 (WHO_OWNS_WHAT); S4: fixed 15c7e4ae42
- `Graveyard/docs/FINDINGS_2026-11-27.md` (102 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: already fixed: photoSafe and every RSQA read are gone (gy_Stone.zs)
  - F2: needs the owner: a Remove button still clears every machine's store in a net game; proposal: only the presser's machine clears its store
  - F3: done 2026-12-07 lane B: at most gy_total_cap (nosave, 2000) stones across all maps, oldest first (gy_Storage.trimThisMap)
  - F4: not real now: the README was rewritten from the code
  - F5, F6, F7, F8: fixed 15c7e4ae42 (the bridge note, the plan's button name, the Bones Bridge tip, 6%)
- `Grenade/docs/FINDINGS_2026-11-27.md` (185 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: needs the owner: alt fire with the pin in still changes the type on a squeeze; proposal: cycle on a short tap only
  - F2: needs the owner: the throw's "ahead" window (shared feel); proposal as FnF F2
  - F3: built 2026-11-27 (hand.zs:245 KeepKind)
  - F4: intended (owner 11-27)
  - F5: needs a headset look: the mega's fit and "outdoors" test; proposal: sky over a ring of points for the big ones
  - F6: built 2026-11-27 (the mushroom scales with Mega Explosion Size)
  - F7: done 2026-12-07 (lane FXA): Only in Slow Motion, Faster in Slow Motion, Slow Motion Speed, Skeet Slow Motion and Neon Room Colour under "With other mods" on Test and Debug, each tip naming the mod; Explosion Colour's tip names Glow In The Dark and RSQ Monsters
  - F8: done 2026-12-07 (lane FXA): Again Beyond row and rsqgn_face_far out; a let-go squeeze alone re-arms the teeth
  - F9: not real for the upgrades (Gun Bonsai VR unlocks nothing); the quick throw's own flight numbers are BD22's on purpose; owner if the Flight rows should apply
  - F10: done 2026-12-07 (lane FXA): +user1 read only with BD22 VR Reloaded loaded (hand.zs QuickTick); rig: plain Doom +user1 throws none (3 grenades kept), with BD22 VR it throws one
  - F11: not real now: the README was rewritten from the code
  - F12, F13, F15, F16, F18, F19: fixed 15c7e4ae42 (barrel reach notes and WHO_OWNS_WHAT, throw numbers, BD stand-down notes, menu names, two comments, five explosions and the sound sources)
  - F14: not real (the fling template is shared on purpose); trigPrev deleted 15c7e4ae42
  - F17: already fixed: every row has a tip; the header and the Throw Strength tip fixed 15c7e4ae42
  - F20: not real now: the README and KEYCONF both say behind BD22's five (not rig-checked)
- `GunBonsaiOffhandVR/docs/FINDINGS_2026-11-27.md` (226 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: fixed 15c7e4ae42: Fanfare / StartLevelUp / RejectLevelUp stand down for a gun no longer held (WeaponInfo.zsc)
  - F2: done 2026-12-07 (lane FXA): the cycle runs at twice the speed while a level waits (HUD.zsc LEVELUP_CYCLE); not rig-shown
  - F3: fixed 15c7e4ae42 in Grapple: the kick's DamageMobj answers "hook.dealing" 1 (core.zs KickDamage, service.zs)
  - F4: done 2026-12-07 (lane FXA): the STATUS screen stays with no gun, both cards empty (menus.zs Ticker); not rig-shown
  - F5: fixed 15c7e4ae42: the row is "Row Size" (menudef.rsq, README)
  - F6: done 2026-12-07 (lane FXA): Whip (Long Thong), LaserSight (Target Lock / Headshot Reaction, menu.locked always 0), ShieldSaw and Grenade (SSQ_Upg / RSQGN_Upg ask nothing: "loaded", "level", "upgrade.num", "head.mps", "ram"; the shut branches behind them are still in the code) drop their reads; Saber, Melee, Tactical Rig, SlowMo were lane B's folders: not done there
  - F7: done 2026-12-07 (lane FXA): 591 strings, 13 sounds, SNDINFO, the two Berserk PNGs and RSQ_Rammed deleted (the knock-down count is silent now)
  - F8: done 2026-12-07 (lane FXA): BONSAIRC types the sabers, gloves, whip and ShieldSaw MELEE, each under ifdef; rig: "[BONSAIRC] Forcing type 0x02" for all four
  - F9, F10: not real now: the README was rewritten from the code
  - F11: fixed 15c7e4ae42: ReadScore removed (data.zs)
  - F12: not real: BD22 VR's RSLDP_Service answers both GetStringUI and GetStringData (rsld/handler.zs:1770-1771)
  - F13, F14, F15 (header), F16, F17: fixed 15c7e4ae42; F15's unused strings go with F7
  - F18: fixed 15c7e4ae42: service.zs says no mod asks "player.level"; Miniboss's comment marked gone
  - F19: fixed 15c7e4ae42: WHO_OWNS_WHAT rows rewritten
  - F20: done 2026-12-07 (lane FXA): credits trimmed (SuperPunchOut sounds, coldcite's gauge art, the item pickup sound out)
- `GunCards/docs/FINDINGS_2026-11-27.md` (334 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F4, F5: built 2026-11-27 (card.zs:177 WorldHitscanPreFired; the bare off hand's card; Gun Cards' own reader)
  - F2: fixed 15c7e4ae42: the Weapon Condition tip follows the curve
  - F3: fixed 15c7e4ae42 in the tip (the watch card takes the check with Watch Card on); drawing both is for the owner
  - F6: fixed 15c7e4ae42: the world card holds 10 rows
  - F7: needs the owner: Draw in World + Watch Card Always never shows the small card; proposal: the face test in the world too
  - F8: needs a headset look: does a held gun cover the world card? then fix the tip or the note
  - F9: fixed 15c7e4ae42: Reset All skips *OtherOption rows (tools/rsmenu template; Gun Cards' copy regenerated)
  - F10: fixed in part: one sender for the whole series since 11-27 (handsync.zs RSQ_hs); a once-a-tic cap is for the owner
  - F11: not real now: the README was rewritten from the code
  - F12, F13, F14, F16: fixed 15c7e4ae42
  - F15: needs the owner: which card pieces are still voxels (the comments disagree); CREDITS.txt is the owner's text
  - F17: fixed 15c7e4ae42: Nth deleted; the template parts stay shared
  - Built-section note (RailGun RESERVE in cells): fixed 15c7e4ae42: PerRound 10 for the RailGun
- `LaserSight/docs/FINDINGS_2026-11-27.md` (140 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: built 2026-11-27 in the Wheel (its beam 0.4 wide)
  - F2: needs the owner: an unmeasured gun has a dot and no beam; proposal: a straight beam from the controller
  - F3, F4: fixed 15c7e4ae42 in the tips (a lobbed gun's arc; the dot only on melee); beams for melee hands are for the owner
  - F5: fixed 15c7e4ae42: the triggers are noted every tic (NoteTriggers)
  - F6: needs the owner: the Gun Bonsai gate can never switch on; proposal: plain rows
  - F7: done 2026-12-07 (lane FXA): halo code, halo_gen.zs, gen_halo.py, MODELDEF RSQLS_ArcHalo, rslshalo.png and the PC VR comments deleted
  - F8: done 2026-12-07 (lane FXA): "laser.active", "laser.dot", "head.on", "menu.gated" and the LaserColorService / LaserMuzzleService hooks deleted
  - F9: needs the owner: M8F's laser stays held off with both hands off; proposal: hold it only while this mod draws
  - F10: not real now: the README uses the menu's names
  - F11, F12, F13, F14: fixed 15c7e4ae42 (tips, comments; the PC VR look notes go with F7)
- `Melee/docs/FINDINGS_2026-11-27.md` (192 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F7: built 2026-11-27 (the tap is gone; the barrel launch waits for the shove's speed)
  - F2: done 2026-12-07 lane B: Boxing Gloves turned on in the menu gives and raises the gloves at once (slappers.zs)
  - F3: done 2026-12-07 lane B: Ground Pound and Clear Out take any fist (twohand.zs FistIn / FistLevel); Guard stays the gloves'
  - F4, F11: not real now: Gun Bonsai VR unlocks nothing (no upgrade reads it, no row greys)
  - F5: fixed 15c7e4ae42: a BD monster goes to its Pain.Kick on a shove
  - F6: fixed 15c7e4ae42: the hand reader also runs for Barrel Launch
  - F8: done 2026-12-07 lane B: Shove Speed default 3.0 (Melee has no settings-generation cvar, so a saved 3.6 stays)
  - F9: done 2026-12-07 lane B: the punch and the gun butt shove read Melee Opens Switches (core.zs UseLineAlong)
  - F10: done 2026-12-07 lane B: the Hand Model row removed (the setting and the looks stay)
  - F12: needs the owner: the gloves' slot 1 (rig test first)
  - F13: not real now: the tap is gone and Accessibility removed
  - F14, F15, F16, F17: fixed 15c7e4ae42 (hit-stop 4 or 5 tics; no-damage shove words and constants; rsqml_gloves gone; CVARINFO uses the menu's names)
- `Miniboss/docs/FINDINGS_2026-11-27.md` (236 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F2, F3, F4: built 2026-11-27
  - F5: fixed by ef481d4be8 (RSQMBLinkIf shows only a link that opens something, menurows.zs:67)
  - F6: done 2026-12-07 (lane FXA): the six rows and their cvars out; bigacts.zs keeps the unreached code on its built-in numbers
  - F7: done 2026-12-07 (lane FXA): tools/gen_ldlite.py nocompat drops the DRLA / Guncaster / HD states, jumps and compat files (HD's ZScript bits too); rig: "Unknown class name" lines 81 -> 0 on a Miniboss load
  - F8: done 2026-12-07 (lane FXA): Grapple asks "invulnerable" only; SlowMo's Boss window reader (IsMinibossPulse, MinibossWindow and its two uses, clock.zs) removed: a minimal edit in lane B's SlowMo
  - F9: already fixed: no RSQA read left in Miniboss
  - F10: fixed 15c7e4ae42: README credits name Mikk- and Yholl's team
  - F11: not real now: the README was rewritten from the code
  - F12, F13, F14, F15, F17, F18, F19: fixed 15c7e4ae42
  - F16: fixed in the template (no stand-down text); its unused parts stay shared
- `Monsters/docs/ASSEMBLY_AUDIT_2026-11-16.md` (139 lines, last changed 2026-11-16): a dated audit; what it left open (the menu, Monster Diagnostics) is built (owner 2026-12-07: sweep the mod folders' stale docs)
- `Monsters/docs/FINDINGS_2026-11-27.md` (103 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F2, F3: answered and built 2026-11-27
  - F4: answered: keep
  - F5, S4: not real now: the drop settings are gone from CVARINFO and MENUDEF
  - F6: built 2026-11-27 (RS_MonEvents and the Bad Itch gone; the Void Orb hooked up, RS_Mastermind.zs:2208)
  - F7: done 2026-12-07 lane B: README Limits line
  - S1: built 2026-11-27 (Tags, RS_Zombieman.zs:244 and the two others); S2: regenerated (RSQ_MonsterMenu.zs matches the template); S3: fixed (comments); S5: intended (README line 271)
- `PlayLog/docs/FINDINGS_2026-11-27.md` (74 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: already fixed: WRIST asks RSQGC_GCopyService (log.zs:17)
  - F2: mostly not real now: one hand-sync sender for the whole series since 11-27; PlayLog alone still sends (owner if that matters)
  - F3: not real: a level handler gets no WorldLoaded on a save load (rig); README line removed 15c7e4ae42
  - F4: fixed 15c7e4ae42: the empty Test and Debug page is gone; moving the page under Radiant Silvergun Options is for the owner
  - F5: already fixed (log.zs:28, header 2.2)
  - F6: fixed 15c7e4ae42: a kill with the pawn as inflictor names both hands
- `QuestSaber/docs/FINDINGS_2026-11-27.md` (215 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F2, F4, crash report: built 2026-11-27 (zscript.txt:798 TakeAltPress; :490 NOHANDSWITCH)
  - F3: fixed 15c7e4ae42: a saber not in its hand ignores the off trigger (GrippedInput)
  - F5: fixed 15c7e4ae42: Your Aim's help picks the training remote
  - F6: not real now: the wrist twist no longer lights a blade
  - F7: done 2026-12-07 lane B: Flick, doused, the ubqs_ignite / ubqs_blade2 events and the dousing branches deleted
  - F8: done 2026-12-07 lane B: without the Rig a hand's grip at its own hip saber draws it (ubqs_hip.zs)
  - F9: done 2026-12-07 lane B: Sabers / Dual Sabers / The Force off take their items away (UBQS_Bridge.TakeAway)
  - F10: needs the owner (rows that need another mod)
  - F11: fixed 15c7e4ae42: WHO_OWNS_WHAT row for the Force
  - F12: fixed 15c7e4ae42: the header and README Limits say a net game's other blades do nothing here
  - F13: not real now: the README was rewritten from the code
  - F14: fixed in part 15c7e4ae42; the rest done 2026-12-07 lane B (header, KEYCONF, throw / block / spin-plane / Dual key comments, CVARINFO row notes)
  - F15: done 2026-12-07 lane B: merged, Lob, GlowDots and the ubqs_doppler / ubqs_dual reads deleted; the world saber is kept on purpose
  - F16: fixed 15c7e4ae42: header lines and Debug View's five values; Lock On Targets 1-5 against 8 is for the owner
- `Score/BONUS_IDEAS.md` (77 lines, last changed 2026-11-03): a backlog that calls itself superseded by ideas/NAMING_SHEET.csv (owner 2026-12-07: sweep the mod folders' stale docs)
- `Score/docs/FINDINGS_2026-11-27.md` (245 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F2, F3, F4, F5, F7: built 2026-11-27 (the file's own Built section)
  - F6: fixed 15c7e4ae42: "clash" and "headlock.combo" are tags (tools.zs IsTag); rig: Clash Break pays, chain punch>gun
  - F8: fixed 15c7e4ae42: a click on the scroll bar pages, a click on the top or bottom row scrolls (glossary.zs MouseEvent)
  - F9: needs the owner: Bouncer and Riot Control are still each a row and a combo (rows.zs:209/:1193, combos.zs:73/:122); proposal: rename the two combos
  - F10: fixed 15c7e4ae42: Skill Gold (off in code since 11-25) taken out with its five settings and fight fields
  - F11: fixed 15c7e4ae42: RS_PhysicalNotes.NewMap from ScoreReset; rig: keg/shot tics 0 on MAP02 (were the last map's)
  - F12: not real now: the README was rewritten from the code; the Status table / Under the hood stay dropped
  - F13: fixed 15c7e4ae42: WHO_OWNS_WHAT rows for head shots, crits, lives and revival, the life crate, gold, the Glossary
  - F14: fixed 15c7e4ae42: MAPINFO's "three handlers" and bonus.zs's "no list" notes; bonuses.zs's "thirteen" is true (13 classes)
  - F15: fixed 15c7e4ae42: Reward Tint / Revival Tint / Roster Tiers names in comments, "gold amounts" out of the tip
  - F16: fixed 15c7e4ae42: design/HOWTOPLAY_HANDOFF.md names rs_score_glosstest
  - F17: done 2026-12-07 (lane FXA): Switcharoo's slot path (handler.zs Switcharoo, tracker.zs lastFired / RecordFire / LatestFiredSlot, Coach Gun's slot fallback) and RS_Roster.SetOf deleted; the a11y template stays as shared
  - F18: Quick Draw comment fixed 15c7e4ae42; done 2026-12-07 (lane FXA): hud.zs (10 is no move, the default 13 sits 3 under) and crit.zs:9 (a projectile or round rolls when it spawns, a plain hitscan when it lands)
  - New (probe scene 10, zip.kick): fixed 15c7e4ae42: scene 10 is now the clash-tag check
- `Score/ideas/A_melee_saber_saw_whip.md` (623 lines, last changed 2026-11-03): an ideas lane's proposals ("nothing here is built"); what was kept is in ideas/NAMING_SHEET.csv and in the code (owner 2026-12-07: sweep the mod folders' stale docs)
- `Score/ideas/B_grenade_grapple_grab_laser_gestures.md` (376 lines, last changed 2026-11-03): an ideas lane's proposals ("nothing here is built"); what was kept is in ideas/NAMING_SHEET.csv and in the code (owner 2026-12-07: sweep the mod folders' stale docs)
- `Score/ideas/C_champions_legendoom_miniboss_slowmo_rig.md` (297 lines, last changed 2026-11-03): an ideas lane's proposals ("nothing here is built"); what was kept is in ideas/NAMING_SHEET.csv and in the code (owner 2026-12-07: sweep the mod folders' stale docs)
- `Score/ideas/D_bd22_weapons.md` (201 lines, last changed 2026-11-03): an ideas lane's proposals ("nothing here is built"); what was kept is in ideas/NAMING_SHEET.csv and in the code (owner 2026-12-07: sweep the mod folders' stale docs)
- `ShieldSaw/docs/FINDINGS_2026-11-27.md` (108 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: fixed by the 11-27 rework (state.zs:12: one key; in flight the key calls it home; off fire revs)
  - F2, F4, F5: fixed by the 11-27 rework (MigrateLocks, Lock On With and the two console commands are gone, state.zs:328, KEYCONF)
  - F3: not real now: the draw is a key, not Use
  - F6: not real (README from code); pose.zs's 1.5 comment fixed 15c7e4ae42
  - F7: not real
  - F8: not real now: Gun Bonsai VR unlocks nothing, so no row greys
  - Small ones: gone with the rework, or fixed 15c7e4ae42 (pose.zs, disc.zs, CVARINFO)
- `SlowMo/docs/FINDINGS_2026-11-27.md` (140 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1: built 2026-11-27 (clock.zs:1866 Aim(false, heldWho))
  - F2: fixed 15c7e4ae42: a refused dive buzzes and says oof
  - F3: fixed 15c7e4ae42: Score's and Gun Bonsai VR's pulses are tested first; rig: 600 ms 35% with a saber is "score" (was saber.forcespeed)
  - F4: fixed 15c7e4ae42: wosb_gn_ / gnrcb_gn_ marks read; rig: "grenade.quick" (was othermod)
  - F5, F8: needs the owner (cues for every pulse; Bar Size under Miniboss)
  - F6: done 2026-12-07 lane B: without RSQ Score the DOWN count goes back to 0 at each new map (down.zs)
  - F7: done 2026-12-07 lane B: switches for the Saber's Force Speed (rsqsm_trig_forcespeed) and Score's new-life slow motion (rsqsm_trig_life), default on
  - F9: fixed 15c7e4ae42: the key is "Slow Motion" (the plan's); How To Play regenerated
  - F10, F11: not real now: the README follows the code
  - Small ones: fixed in part 15c7e4ae42 (cause words, Crisis Dive in the log, the Adrenaline tip); the header numbers and leftovers are left listed
- `TacticalRig/docs/FINDINGS_2026-11-27.md` (140 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F2, F3, F6: built 2026-11-27 (no FreeTick left in rig.zs)
  - F4: done 2026-12-07 lane B: Reset All resets the profile in use too (Standing A, with the standing places); the saved profiles are kept
  - F5: fixed 15c7e4ae42: Quick Swap tip and notes
  - F7, F8: not real now: Boomerang Gun never acts (Gun Bonsai VR's "plevel" answers 0)
  - F9, F10: not real (README from code)
  - F11: done 2026-12-07 lane B: the gun list (known) and lastLock deleted
  - Small ones: fixed in part 15c7e4ae42 (cigarette and torso on by default, Messages tip)
- `TacticalRig/docs/HANDOFF_2026-10-26.md` (383 lines, last changed 2026-10-31): a dated lane handoff; the code has moved past it (owner 2026-12-07: sweep the mod folders' stale docs)
- `VisualRewards/docs/FINDINGS_2026-11-27.md` (227 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F2, F3, F4, F5, F6, F8, F10: built 2026-11-27 (killrewards.zs:452 skips the gold roll)
  - F7: already fixed: no RSQA read left
  - F9: not real (README from code); default Any Gun is for the owner
  - F11, F12, F13, F14, F15, F16: fixed 15c7e4ae42 (THREAT!, 1.4 m, Thralls Drop Extra Health on, five banners, RSQ Melee's hold, rsqthp_reset)
  - F17: done 2026-12-07 (lane FXA): the DOWN skull, RSQTHP_DnService "crit", "kr.loaded", "kr.on", "helper" and the Grapple "hooked" / "yanked" / "stunned" ask removed
  - F18: not real now: the README follows the code
- `VisualRewards/ideas/A_damage_numbers_arcade.md` (398 lines, last changed 2026-11-04): an ideas lane's proposals ("nothing here is built"); the damage numbers are built since (owner 2026-12-07: sweep the mod folders' stale docs)
- `VisualRewards/ideas/B_damage_numbers_presentation.md` (325 lines, last changed 2026-11-04): an ideas lane's proposals ("nothing here is built"); the damage numbers are built since (owner 2026-12-07: sweep the mod folders' stale docs)
- `VisualRewards/ideas/mock1_pop.png` (image, last changed 2026-11-04): a mockup for B_damage_numbers_presentation.md; nothing else uses it (owner 2026-12-07: sweep the mod folders' stale docs)
- `VisualRewards/ideas/mock2_ramp_specials.png` (image, last changed 2026-11-04): a mockup for B_damage_numbers_presentation.md; nothing else uses it (owner 2026-12-07: sweep the mod folders' stale docs)
- `VisualRewards/ideas/mock3_running_total.png` (image, last changed 2026-11-04): a mockup for B_damage_numbers_presentation.md; nothing else uses it (owner 2026-12-07: sweep the mod folders' stale docs)
- `VisualRewards/ideas/mock4_fonts_quality.png` (image, last changed 2026-11-04): a mockup for B_damage_numbers_presentation.md; nothing else uses it (owner 2026-12-07: sweep the mod folders' stale docs)
- `Wheel/docs/FINDINGS_2026-11-27.md` (224 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F4: intended (owner 11-27)
  - F2, F3, F5, F6, F12, N1, N2: built 2026-11-27
  - F7: done 2026-12-07 (lane FXA): both rows, their cvars and the low-ammo flag code removed
  - F8: fixed 15c7e4ae42: the row is "Condition and Fire Mode"
  - F9: needs a headset look: Hold Still Off still cannot move?
  - F10: done 2026-12-07 (lane FXA): Weapon Wheel Off also stops the floor sheet (tickInspect) and the wrist card (wr_q_watch.zs); not rig-shown
  - F11, F13, F14, F16: fixed 15c7e4ae42 (font notes and OptionString, the ModelSwapper commands, StateOf's switch, sharedAmmoRow)
  - F15: pull and throw gone with N2; the wrist card's own pose is for the owner
  - F17, F18, F19: not real (README from code)
  - Small ones: left listed (comments)
- `Whip/docs/FINDINGS_2026-11-27.md` (228 lines, last changed 2026-11-27): a dated code read (findings put to the owner, his answers, what was built that day); a finding it still calls open is to be re-read in the code, not taken from here (owner 2026-12-07: sweep the mod folders' stale docs)
  Verdicts, re-checked against the code 2026-12-07:
  - F1, F8: built 2026-11-27 (the tone-down: two moves, lash.zs)
  - F2 to F7, F9 to F18, F20, F21: not real now: the code they read was deleted in the 11-27 tone-down
  - F19: already fixed: CVARINFO.txt:1 says server unless marked user

## 2026-12-07, root docs (from 123a60b53e)

Read with `git show 123a60b53e:<path>`.

- `BUGFIX_REVIEW_2026-11-16.md` (422 lines, last changed 2026-11-23): a bug snapshot; the code has moved past it (owner 2026-12-07: remove stale docs)
- `BUGS_1.0.md` (57 lines, last changed 2026-11-16): a bug snapshot; the code has moved past it (owner 2026-12-07: remove stale docs)
- `BUGS_1.0_STATUS.md` (73 lines, last changed 2026-11-16): a bug snapshot; the code has moved past it (owner 2026-12-07: remove stale docs)
- `GBOVR_SWARM_HANDOFF.md` (273 lines, last changed 2026-11-16): a lane handoff; the code has moved past it (owner 2026-12-07: remove stale docs)
- `MENU_PASS_BRIEF.md` (60 lines, last changed 2026-11-16): a one-off brief, superseded by design/MENU_STANDARD.md; the code has moved past it (owner 2026-12-07: remove stale docs)
- `NEXT_PLAN_2026-11-03.md` (170 lines, last changed 2026-11-16): a dated plan; the code has moved past it (owner 2026-12-07: remove stale docs)
- `PICKS_2026-10-31.md` (58 lines, last changed 2026-11-16): a dated plan; the code has moved past it (owner 2026-12-07: remove stale docs)
- `SCORE_SWARM_HANDOFF.md` (96 lines, last changed 2026-11-16): a lane handoff; the code has moved past it (owner 2026-12-07: remove stale docs)

## 2026-12-07 (from 64147a36e4)

- `BUGS_0.99a.md` (157 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 10 agent-steering lines
- `BUGS_0.99a_STATUS.md` (67 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 6 agent-steering lines
- `DistanceGrab/docs/PORT_SCOPE.md` (209 lines): 23 days old; 360 code commits since it changed; 12/19 referenced files gone; 5 agent-steering lines
- `Graveyard/tools/rigtest/evidence_1111/log_GA2.txt` (70 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 29/31 referenced files gone
- `Grenade/docs/ENEMY_GRENADES_SCOPE.md` (183 lines): 23 days old; 360 code commits since it changed; 4/6 referenced files gone; 5 agent-steering lines
- `GunCards/docs/modelcard/20261115_full_move_framecount_and_logs.txt` (55 lines): snapshot-type name; 22 days old; 356 code commits since it changed; 1 referenced files gone
- `GunCards/docs/modelcard/20261115_modelcard_framecount_and_logs.txt` (48 lines): snapshot-type name; 22 days old; 357 code commits since it changed; 1 referenced files gone
- `LOCAL_AGENT_HANDOFF.md` (229 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 3 referenced files gone; 19 agent-steering lines
- `LaserSight/docs/HANDOFF_2026-10-26.md` (170 lines): dated filename (a snapshot); snapshot-type name; 23 days old; 360 code commits since it changed; 6 agent-steering lines
- `Melee/docs/OFFHAND_SWING_AUDIT_2026-11-03.md` (210 lines): dated filename (a snapshot); 23 days old; 360 code commits since it changed; 10/17 referenced files gone; 14 agent-steering lines
- `Miniboss/docs/HANDOFF_2026-10-27.md` (25 lines): dated filename (a snapshot); snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `Miniboss/docs/HANDOFF_2026-11-09_REWORK.md` (62 lines): dated filename (a snapshot); snapshot-type name; 23 days old; 360 code commits since it changed; 2 referenced files gone
- `QuestSaber/docs/HANDOFF_polish.md` (229 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 7 agent-steering lines
- `SlowMo/docs/HANDOFF_2026-10-26.md` (211 lines): dated filename (a snapshot); snapshot-type name; 23 days old; 360 code commits since it changed
- `TacticalRig/tools/rigtest/axeswitch/evidence/axs1_log.txt` (298 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 5 agent-steering lines
- `TacticalRig/tools/rigtest/axeswitch/evidence/axs2_log.txt` (405 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 5 agent-steering lines
- `design/CORRUPTION_CARDS_STUDY.md` (199 lines): 23 days old; 360 code commits since it changed; 1/3 referenced files gone; 6 agent-steering lines
- `design/HANDOFF_ARCADE_DESIGNER.md` (109 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 11 agent-steering lines
- `design/HANDOFF_SESSION_2026-11-09_evening.md` (40 lines): dated filename (a snapshot); snapshot-type name; 23 days old; 360 code commits since it changed
- `design/HANDOFF_SESSION_2026-11-13_bdtier.md` (158 lines): dated filename (a snapshot); snapshot-type name; 23 days old; 360 code commits since it changed; 2 referenced files gone; 15 agent-steering lines
- `design/HANDOFF_SESSION_2026-11-23.md` (168 lines): dated filename (a snapshot); snapshot-type name; 203 code commits since it changed; 4/5 referenced files gone; 13 agent-steering lines
- `design/HANDOFF_SESSION_2026-11-25.md` (34 lines): dated filename (a snapshot); snapshot-type name; 131 code commits since it changed
- `design/RSMONSTERS_SCORE_GBOVR_STUDY.md` (218 lines): 23 days old; 360 code commits since it changed; 5/10 referenced files gone; 6 agent-steering lines
- `design/UNIFY_STUDY.md` (225 lines): 23 days old; 360 code commits since it changed; 9/25 referenced files gone; 9 agent-steering lines
- `design/rigtest_2026-11-10/RESULTS_P4.md` (38 lines): 23 days old; 360 code commits since it changed; 3/10 referenced files gone; 5 agent-steering lines
- `design/rigtest_2026-11-10/evidence/BINDWHIP_leash_log.txt` (933 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 933 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/FIX_A_log.txt` (1133 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 1133 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/FIX_B_log.txt` (1856 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 58/60 referenced files gone; 1856 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/FIX_C_log.txt` (1172 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 1172 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/FIX_D_log.txt` (1156 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 1156 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/FIX_E_log.txt` (1165 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 1165 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/L1_log.txt` (1117 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone; 1117 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/L2_log.txt` (118 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `design/rigtest_2026-11-10/evidence/L2b_log.txt` (134 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `design/rigtest_2026-11-10/evidence/L4b_log.txt` (27 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `design/rigtest_2026-11-10/evidence/L5_log.txt` (106 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `design/rigtest_2026-11-10/evidence/L6_log.txt` (29 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `design/rigtest_2026-11-10/evidence/L9_log.txt` (1235 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 1235 lines (append-only log?); 7 agent-steering lines
- `design/rigtest_2026-11-10/evidence/MB_TIER_loadcheck.txt` (1088 lines): 23 days old; 360 code commits since it changed; 56/58 referenced files gone; 1088 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P1_A_log.txt` (972 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 56/58 referenced files gone; 972 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P1_B_log.txt` (3183 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 56/58 referenced files gone; 3183 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P1_C_log.txt` (1014 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 56/58 referenced files gone; 1014 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P1_D_log.txt` (1109 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 56/58 referenced files gone; 1109 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P1_E_log.txt` (1047 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 1047 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P1_F_log.txt` (1159 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 1159 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P2A_log.txt` (749 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 22/22 referenced files gone
- `design/rigtest_2026-11-10/evidence/P2B_log.txt` (676 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 22/22 referenced files gone
- `design/rigtest_2026-11-10/evidence/P2C_log.txt` (673 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 22/22 referenced files gone
- `design/rigtest_2026-11-10/evidence/P2D_log.txt` (674 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 22/22 referenced files gone
- `design/rigtest_2026-11-10/evidence/P2E_log.txt` (672 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 22/22 referenced files gone
- `design/rigtest_2026-11-10/evidence/P2F_log.txt` (652 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 22/22 referenced files gone
- `design/rigtest_2026-11-10/evidence/P2G_log.txt` (628 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 22/22 referenced files gone
- `design/rigtest_2026-11-10/evidence/P3A_log.txt` (2187 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 58/60 referenced files gone; 2187 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P3B_log.txt` (1768 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 58/60 referenced files gone; 1768 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P3C_log.txt` (1739 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 58/60 referenced files gone; 1739 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P3D_log.txt` (1379 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 61/63 referenced files gone; 1379 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P4_A_log.txt` (1335 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 58/60 referenced files gone; 1335 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P4_B_log.txt` (1221 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 58/60 referenced files gone; 1221 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P4_N2_after_fix_log.txt` (2168 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 2168 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/P4_N2_before_fix_log.txt` (2104 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 57/59 referenced files gone; 2104 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/PERKS_leash_bowl_heavy_log.txt` (830 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 830 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/PERKS_leash_light_log.txt` (860 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 860 lines (append-only log?)
- `design/rigtest_2026-11-10/evidence/R1_B_log.txt` (282 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `design/rigtest_2026-11-10/evidence/R1_HUD11A_log.txt` (116 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 1 referenced files gone
- `design/rigtest_2026-11-10/evidence/RUMBLE_SM_log.txt` (1111 lines): snapshot-type name; 23 days old; 360 code commits since it changed; 56/58 referenced files gone; 1111 lines (append-only log?)
