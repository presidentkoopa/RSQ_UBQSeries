# Vanilla+ (QZD): where it stands

## 0.1 (2026-12-08 02:40, owner's second headset list done in code). Rig only; the owner checks in the headset.
- **Two sets on New Game** (owner's roster, 02:13). Vanilla: fist, chainsaw, black pistol (RS's Pistolet mesh, its own
  slide animation), shotgun, SSG, chaingun, rocket launcher, plasma, BFG: Doom's guns exactly (zscript/rsvp/vanilla.zs).
  Vanilla+: 14 guns on one base, RSVP_Gun (zscript/rsvp/gun.zs), numbers in tools/lib/plus.py: Longbar chainsaw, black /
  blue pistol, shotgun, SSG, Quad Super, chaingun, machine gun, plasma / blue plasma, Bolter, railgun, BFG 10K, BFG Rifle,
  flamer, Unmaker. Its rocket pickup hands out Vanilla's launcher (plus.PLUS_SLOTS_EXTRA). Cut: Cola, M16, Tec9, RPG (their
  rows and the RPG drum code stay in rsrrows / build, unused).
- **Fire rates.** Vanilla+: a pull made while the gun cycles is kept and fires when it is ready (gun.zs pullQueued); pistol
  cycle 4 tics, Bolter 5 (rig: 10 of 10 pulls at ~6 a second). Vanilla: menu "Unlock Fire Rates" (rsvp_vanilla_unlock, off):
  a new pull jumps to the gun's QuickFire state, gap per gun (players.zs QuickPull; rig: pistol 3 -> 10, shotgun 2 -> 10).
- **Aim.** BD22 VR's muzzle.zs turned every shot 3.85 deg left / 3.36 up (BD22's hand ports tilt their guns); RS meshes
  are untilted, so this pack's guns keep the controller's forward (systems.py muzzle.zs Bore patch; rig: missiles 4.3 deg
  left before, 0.0 after). The rig's controller points ~26 deg down: projectile hit/miss in plusrun means nothing.
- **Magazine out, trigger pulled** (owner: "slide locks back. cannot grab ammo"): RSR_Wait fires the chambered round in place
  (gun.zs RSVP_ChamberShot), the reload stays on, an emptied gun locks its slide and is racked after the magazine (rig: every
  magazine gun, phase stays 2, robot finishes, gun fires).
- **VR hand reload** on every gun but the saw and the BFGs (BD22 VR's systems, rows from RS_VR_Weapons' Model Cards,
  tools/lib/rsrrows.py): magazines, pumps (RSP, spent shell out the side port), SSG (RSB), the machine gun's underbarrel (RSM
  gun 3). Off hand: parts from pre-mirrored meshes. Bolter: floorplate and latch hinge cut out of the body (rsrrows.SPLIT z -10).
- **Railgun** BD22 VR's live scope, alt 1x / 3x. **Flamer / Unmaker** generated flipbooks, additive, glow, lights, loop sounds.
- **Rig** (tools/test): fix2.py (this list: chamber / rate / aim), fixcheck.py, reload.py, missaim.py, plusrun.py,
  series.py, dualtest.py, pick.py, boot.py. All passed 2026-12-08.

## Found (keep)
- The engine mirrors the off controller's frame: a part drawn there must be pre-mirrored to read right.
- A layer's move is (-L / xscale, U / zscale, -F / yscale) model units (rsq/hands.zs ModifyBobLayer3D).
- Firing out of a wait state aborts BD22 VR's reload (its WorldTick sees no tick for 2 tics): fire from inside the wait.
- BD22 VR's systems carry BD22-only corrections (the bore turn): check each against RS's untilted meshes.
- A pull inside a weapon's cycle is lost unless kept: track let-go / pulled again per tic (DoEffect).

## Next (in order)
1. Owner asked (02:14): Vanilla+ swap options as % sliders (chaingun -> machine gun, plasma -> railgun / Bolter, BFG ->
   Unmaker / BFG 10K / BFG Rifle, chainsaw -> flamer, SSG -> Quad Super); 3D world pickups (RS meshes scaled down, spinning,
   full 3D in a radius around the player, flat sprite beyond, dropped duplicates fade out).
2. The owner's headset pass on this build.
3. Hands on RS_VR_Weapons' meshes; Tactical Rig fits, LaserSight rows; sound pruning; credits / licences before release.

Build: `python3 tools/build.py --pk3` (RSVP_RSW RS_VR_Weapons, RSVP_BD BD22 VR Reloaded, RSVP_WOS WoS_Reloaded, RSVP_RSB RS
Ballistics checkouts). Tests: tools/test/*.py with WS_IWAD=<doom2.wad>, WS_PLAYERCLASS="Vanilla+".
