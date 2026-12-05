# Weapon sets: what is next (owner's answers, 2026-12-05 04:35)

Both sets are 0.9 on main (rig only, not headset-confirmed). Each set's HANDOFF.md has what 0.9 changed and how to rebuild.
This file is the work list the owner approved after 0.9, in his order of answers. Tick items here as they land.

## Decided by the owner
1. **BD22 VR Reloaded: fix both dead rows there** (repo presidentkoopa/RSQ_BD_VR_Reloaded, its main).
   - Reload Gesture "Point Down, Shoot": `RSQ_HotdGate` (zscript/rsq/flick.zs) is a CustomInventory with no Pickup and no
     Use state; CustomInventory.TryPickup refuses it, so `mo.GiveInventory('RSQ_HotdGate', 1)` gives nothing and
     GateLayer never sets the layers. The sets' fix (tools/build.py, flick.zs patch): spawn it and AttachToOwner.
   - Recoil: `RSQ_Recoil` (zscript/rsq/recoil.zs) is in no MAPINFO; add it to MAPINFO.rsvr's AddEventHandlers.
   - Rig check needs brutal22test6: the owner allowed copying `1.00_brutal22test6.pk3` from E:\DOOMWork (and the voxel
     pack is this repo's pk3/02_BD22_VoxelPack.pk3 in BD22 VR's repo). BD22 VR's own rules and version bump apply.
2. **GNRC: drop the one-pistol rule** (tools/build.py's dual.zs patch of GrantBoth, "Start With Two Pistols off, one pistol
   until a second is picked up"). Off then means: the second pistol is carried, not raised; the Dual key raises it (as WoS).
   Update RSQGW_Handler's header comment and README; suite + suite09 again.
3. **Basics up to date**: tools/lib/basics.py PIN (GNRC b08e49d204, WoS 5d5bab8ad0) -> today's Grenade / DistanceGrab
   (`RSQGW_BASICS_REV=live` / `RSQWS_BASICS_REV=live` to try). A later Grenade (de6ae75ec9: barrels at SlowMo's speed)
   needs classes the basics do not carry: port or stub them, then move the pin to the new revision.
4. **Rig-prove the untested rows** (add to tools/suite09.py, both sets): SSG Two Shells (rsr_ssg_pair), Shotgun Side Port
   (rsr_sideport), the Dot scope (WoS, rsq_scope2_railgun 0), Gun Cards' off-hand card actually drawn (load RSQ_GunCards,
   rsqgc_debug_log), the sound fixes (the rig's QZSND sound log: chainsaw loop stops in Deselect, Rotary Cannon spin
   loop, minig/empty, ricochet, rifle/deselect).
5. **The door-lift check** ("a door lifted by hand", both sets, alone and with Distance Grab): fails the same on the 0.8
   pk3s on this rig; find why (design/rigtest_2026-11-16_gnrc/DOOR_CHECK.txt has the earlier look) and make it gating again.
6. **RSQ Wheel's data sheet** reads both sets' guns (Wheel/zscript/wheel/wr_stats.zs, wr_q_shim.zs about 886-895:
   BUGFIX_REVIEW_2026-11-16.md section D "no reader for the GNRC or WoS weapon sets").
7. **WoS open sounds**: propose, the owner approves each: the dry click (Doom 2's dsswtchn today), Enhanced fire sounds
   (none mapped), the 1911's recoil-follow rows (borrowed from BrutalPistol).

## Only the owner
- A headset pass on both 0.9 pk3s: Point Down, Shoot reload; one shot per pull on the Coach Gun / Riot Gun / both GNRC
  shotguns; the Nova Rifle's Dot scope; Voxels off (the pickups as sprites); Start With Two Pistols; the Quick Kick mid-reload.
- What 1.0 means for each set (0.9 was named so because nothing is headset-confirmed).

## Working facts (2026-12-05)
- Build inputs come back out of the committed pack: `python3 tools/inputs_from_pack.py <dir>`; BD22 VR checkout by
  RSQWS_BD / RSQGW_BD22VR; the rig is weaponsets/rigws/rig.py (WS_IWAD=<doom2.wad>); one batch per set:
  build, compile_check, suite.py, suite09.py, build --pk3. Run the two sets side by side with WS_RIGBIN / WS_RUNS apart.
- Owner, on testing: batch the checks; one suite at the end, not one thing at a time.
- The sets are never loaded with Brutal Doom or with each other (owner 03:16).
- Not load-checked: RSQ_GunBonsaiVR.pk3's HUD tie fix (Gun Bonsai is not on the rig).
