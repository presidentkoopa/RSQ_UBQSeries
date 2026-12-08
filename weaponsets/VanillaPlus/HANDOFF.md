# Vanilla+ (QZD): where it stands

## 0.1 (2026-12-08, owner's headset list done in code). Rig only; the owner checks in the headset.
- **Two sets on New Game.** Vanilla: Doom's nine guns exactly (zscript/rsvp/vanilla.zs). Vanilla+: 18 guns on one base,
  RSVP_Gun (zscript/rsvp/gun.zs), numbers in tools/lib/plus.py. Pairs (plus.OFFLOOK, the owner: "blue pistol is offhand
  version of pistol"): the Black Handgun's and the Plasma Rifle's off-hand copies are drawn as RS_VR_Weapons' Blue ones.
- **VR hand reload** on every gun but the saw and the BFGs (the owner: no BFG battery), BD22 VR's systems, rows from
  RS_VR_Weapons' Model Cards (tools/lib/rsrrows.py, appended after BD22's rows): magazines (RSR rows 20-30), pumps (RSP 3-4,
  the side gate both ways; spent RSVP_SpentShell out of it), SSG / Cola (RSB 12-13), the Machine Gun's underbarrel (RSM gun 3,
  rsr_m203.zs). Off hand: its parts are drawn from pre-mirrored meshes (the engine mirrors that controller: the AMMO box text
  read backwards) and the checks use the reflected axis (systems.py vreload HandAxis patch).
- **The guns' own look** (build.py plus_guns): one-frame re-origined meshes (md3cut.py); the action part's run-back frames
  (B full, D half: SlideCycle) and the slide lock (vreload's lock, opened to Vanilla+'s handle rows); the RPG's drum turned a
  chamber a shot (frames A, F-K; rocket7, its empty chamber, never drawn); the Bolter's magazine floor cut out of its body
  (rsrrows.SPLIT). A chambered round fires with the magazine out (<gun>NoMag token; the next reload drops nothing).
- **Railgun**: BD22 VR's live scope on its own glass (rsq/scope.zs row 3, the glass UV-mapped 0..1 here); alt = 1x dot / 3x.
- **Flame Cannon / Unmaker**: RS Ballistics' flipbook generator rendered to sprites (tools/fxsprites.py), drawn additive with
  glow halos and lights (zscript/rsvp/projectiles.zs); start / loop / stop sounds while the trigger is held (LoopSounds).
- **Sounds**: Shotgun fires RS's M37 shot (Doom's had the pump in it) and racks on its own pump; SSG fires RS's own.
- **Fist**: no model of its own; BD22 VR's hands draw it (it was drawn twice).
- **Rig** (tools/test): fixcheck.py (one pass of the owner's list), reload.py (every gun from empty by the robot hand),
  pump.py, plusrun.py, series.py, dualtest.py, boot.py.

## Found (keep)
- The engine mirrors the off controller's frame: a part drawn there must be pre-mirrored to read right.
- A layer's move is (-L / xscale, U / zscale, -F / yscale) model units (rsq/hands.zs ModifyBobLayer3D).
- rsr_pump.zs takes the trigger held while it waits for the hand as "pump it for me": the gun waits for the trigger to be
  let go first (RSVP_PumpHold).
- A card's later block (the Machine Gun's launcher 'gl') repeats keys like muzzle: take the gun's first.
- ZScript: `until` is reserved; a member and a const differing only in case clash.

## Next (in order)
1. The owner's headset pass: hand positions of the parts (rsrrows.py PALM, SHOW, HOLD), the scope picture's orientation, the
   flame and Unmaker look, the chaingun box, the RPG drum's wrist.
2. Hands on RS_VR_Weapons' meshes (handtable / dualhands answer none for RSVP_ guns).
3. Tactical Rig fits, LaserSight rows, Gun Cards' off-hand card; sound pruning; credits / licences before release.

Build: `python3 tools/build.py --pk3` (RSVP_RSW RS_VR_Weapons, RSVP_BD BD22 VR Reloaded, RSVP_WOS WoS_Reloaded, RSVP_RSB RS
Ballistics checkouts). Tests: tools/test/*.py with WS_IWAD=<doom2.wad>, WS_PLAYERCLASS="Vanilla+".
