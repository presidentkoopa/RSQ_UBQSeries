# Weapon sets: handoff and what is next (2026-12-05 09:30)

Current builds, all rig only, nothing headset-confirmed:
- **WoS_Reloaded 1.0.1**: weaponsets/WoS_Reloaded/WoS_Reloaded_1.0.1.pk3
- **GNRC_Reloaded 0.9.3**: weaponsets/GNRC_Reloaded/GNRC_Reloaded_0.9.3.pk3
- **BD22 VR Reloaded 3.0.4.3** (3.0.4.2 was 2.0.6f, renamed by the owner; 3.0.4.3 put True Bullets back as before any optimisation): RSQ_BD_VR_Reloaded repo, pk3/03_BD22_VR-Reloaded_3.0.4.3.pk3

Direct downloads (a "raw" link starts the file; a tree/blob link is a web page, and saving one gives an HTML file with a
.pk3 name, which is what the owner hit at 08:19):
- https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/weaponsets/WoS_Reloaded/WoS_Reloaded_1.0.1.pk3
- https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/weaponsets/GNRC_Reloaded/GNRC_Reloaded_0.9.3.pk3
- https://github.com/presidentkoopa/RSQ_BD_VR_Reloaded/raw/main/pk3/03_BD22_VR-Reloaded_3.0.4.3.pk3

Each set's HANDOFF.md has the full entry per version (what changed, the rig results, the pk3's sha256).

## Done today (owner's words in each set's HANDOFF.md)
- 0.9.1: True Bullets dots pinned to BD22 VR 2.0.6c (2.0.6d's VisualThinkers drew as stray projectiles); RS Ballistics'
  tail off (a second echo); every WoS gun on BrutalWolf / GNRC recordings; WoS "Start With Both Guns".
- WoS 1.0 / GNRC 0.9.2: WoS Rotary Cannon gunshot, Coach Gun shell and flick close, rifle underbarrel reload sounds (were a
  motor whir, Doom 2's SSG lumps, or missing); BD22's Dual button (+user3) in both sets.
- WoS 1.0.1 / GNRC 0.9.3: recoil out of both sets entirely (owner: "I do NOT want IT ANYWHERE" -- in the weapon sets); each
  set's own grenade (the basics renamed WOSB_ / GNRCB_ by tools/lib/ownname.py, frag only, with the frag's own blast.zs
  detonation); menu rows that need an RSQ mod show only when it is loaded (*_SeriesMenu: the slow-motion rows); the Reload
  Gesture for a lone main gun and for an off-hand gun with no main gun (tools/lib/gesture.py); a True Bullets round pointed
  down no longer hits its shooter; a dropped magazine's rounds go back to the reserve (gun.zs MagBack); GNRC minigun
  gunshot, Double SG shell and close, underbarrel sounds.
- BD22 VR 3.0.4.2: the gesture's gate is spawned and attached (GiveInventory never gave it, so the gesture never stopped a
  shot), and the self-hit fix. Rig before/after on 2.0.6e vs 3.0.4.2 is in its CHANGELOG.
- Series: Gun Cards finds the sets' new grenade names; the integration agent's ties (Wheel, Gun Cards, Visual Rewards,
  Distance Grab, Score rows) are in 8cd79b312; pk3/ is current for every mod with a source folder.

## Open
1. **Offered, the owner has not answered**: (a) every README link to the sets (front page and folder pages) as the direct
   download links above; (b) a copy of both set pk3s in the series repo's pk3/ folder.
2. **BD22 VR: the off-hand Rifle lets one round out** on the tic its gesture reloads (no damage). The sets' off-hand copies
   do not. Rig script: /home/claude/work/bd22t/run.py (brutal22test6 from E:\DOOMWork, the voxel pack from BD22's pk3/).
3. **BD22 VR: a lone gun's gesture** (the sets have it, tools/lib/gesture.py role 3); asked the owner, no answer yet.
4. **Off hand in the headset**: the owner says the off-hand gesture failed with a gun in each hand; the rig shows it works.
   Lead: the gesture is measured against the view (60 degrees below where you look), so looking down at the off gun while
   pointing it down never counts. "Point Down Angle" (Test and Debug) lowers it. Needs the owner's next headset test.
5. **The rig's off-hand lower**: an off-hand gun never plays its lower on the rig, so every off-hand swap waits 96 frames
   for RSQ Switch ("left to the engine") and the hand readout lags. Both sets, older logs too. Not seen in a headset.
6. From the 0.9 list, still open: GNRC's one-pistol rule; the basics' pin to today's Grenade / Distance Grab (the rename
   pass and blast.zs now ride on top of the pin); the untested rows (SSG Two Shells, Shotgun Side Port, the Dot scope, Gun
   Cards' off-hand card drawn); the door-lift check (known-flaky, not gating); WoS open sounds (dry click is BrutalWolf's
   now; Enhanced fire sounds; the 1911's recoil-follow rows are gone with recoil).

## Only the owner
- A headset pass on WoS 1.0.1 / GNRC 0.9.3 / BD22 3.0.4.2: point-down reload with one gun, two guns and the off gun alone;
  no self-hit pointing down; the dropped magazine's count; the grenade's blast; the three sound fixes; the Dual button.

## Working facts
- One batch per set: /home/claude/work/final.sh <WoS_Reloaded|GNRC_Reloaded> = build, compile_check, suite.py,
  suite09.py, build --pk3 (the build refuses the pk3 without a passing suite.json). Run both sets side by side (WS_RIGBIN /
  WS_RUNS apart). Rig: weaponsets/rigws/rig.py, WS_IWAD=<doom2.wad>. Build inputs: `python3 tools/inputs_from_pack.py <dir>`.
- The sets build from BD22 VR's working copy (RSQWS_BD / RSQGW_BD22VR); tools/lib/zs_port.py skips a set patch whose change
  BD22 already carries (3.0.4.2 took the gate and self-hit fixes), and pins rsq/shotfx.zs to 2.0.6c (PIN_REV).
- Owner, on testing: batch the checks, one suite at the end; never one thing at a time.
- Owner: stay inside the weapon sets unless he says otherwise ("why are you searching non-weapon sets").
- The sets are never loaded with Brutal Doom or with each other.
- Suite timing notes: an off-hand switch can take 96 frames on the rig, so suite09 waits 160-250 tics around off-hand
  steps and reads RSQ Switch's log, not the hand readout; a full gun does not reload (probe_empty first).
