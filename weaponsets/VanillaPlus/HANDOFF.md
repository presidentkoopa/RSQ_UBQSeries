# Vanilla+ (QZD): where it stands

## VanillaPlus_0.8: the series' Dual button (2026-12-16)
- Grip + A in the series' layout is +user3, Brutal Doom's Dual button (design/controls/CONTROLS.md). This set answered only
  its own Dual Wield key row, which that layout does not bind, so Dual did nothing (owner: "they have a broken keybind for
  it"). +user3 gives StartDualWield now (src/zscript/rsvp/handler.zs WorldTick), as GNRC_Reloaded and WoS_Reloaded do.
  Rig, doom2.wad, class Vanilla+: the old pk3 no off-hand switch on two presses, the new one a switch on each.
- Two sounds BD22 VR's code plays were defined nowhere: Melee/SwingStrong (the whip / butt whoosh) and weapons/shell (the
  pump gun's dropped shell landing). Both are in SNDINFO.rsqfx now with rsfx/rsb/casing_shell (RS Ballistics); the same
  lines are in WoS_Reloaded's SNDINFO.rsqfx, which this set's build takes (tools/lib/systems.py SND_TAKE).
- pk3/VanillaPlus_0.8.pk3: handler.zs and SNDINFO.rsqfx replaced, the nine shell sounds added, in place (name unchanged).
- Open: the set has no kick, so stick down (+zoom) does nothing here; GrenadeLauncher/Casing (rsr_m203.zs) is defined nowhere.

## VanillaPlus_0.8: the options' tooltip panel (2026-12-15)
- Every page (front, Gun Swaps, Dual Wield, Test and Debug) shows the series' tooltip panel for the highlighted row: the
  set's accent and README icon, the line to the row, the default. RSVPB_SeriesMenu (still dropping the rows that need RSQ
  SlowMo when it is absent) is now built on RSVPB_TipMenu, stamped from tools/rsmenu/rsmenu_template.zs by gen_rsmenu.sh
  (src/zscript/rsvp/rsmenu.zs; RSVPB_SeriesMenu is WoS_Reloaded's, renamed by systems.py; the tips are found by page and label, so hidden rows leave them in line).
- Every row has a "// tip:" line (plain, American spelling); the build writes language.rstips and graphics/rstip from them
  (tools/rsmenu/rstips.py, LOOK['VanillaPlus']) and stops on a row without one.
- pk3/VanillaPlus_0.8.pk3: MENUDEF, ZSCRIPT.zs, seriesmenu.zs replaced and rsmenu.zs, language.rstips, graphics/rstip/RSQ_Options.png
  added in place (version unchanged). Rig: loads with no new script error, alone and with 20 series pk3s; menu frames checked.
- The Vanilla line under Unlock Fire Rates ("Every new trigger pull fires at once...") is its tip now: as text it ran
  under the panel. The four grenade sliders lost their "(m)" / "(tics)" (build.py already had them so; the tips say the unit).

## 0.1 (2026-12-08 02:40, owner's second headset list done in code). Rig only; the owner checks in the headset.
- **Two sets on New Game** (owner's roster, 02:13). Vanilla: fist, chainsaw, black pistol (RS's Pistolet mesh, its own
  slide animation), shotgun, SSG, chaingun, rocket launcher, plasma, BFG: Doom's guns exactly (zscript/rsvp/vanilla.zs).
  Vanilla+: 18 guns on one base, RSVP_Gun (zscript/rsvp/gun.zs), numbers in tools/lib/plus.py. The owner's 02:13 list was
  NOT a cut (02:45: "why the fuck is the revolver and the m16 and tec9 and rpg gone"): never remove a gun he didn't name.
- **Fire rates.** Vanilla+: a pull made while the gun cycles is kept and fires when it is ready (gun.zs pullQueued); every
  single-shot gun 5 tics or less (rig 03:30: pistol, Bolter, Cola, M16 10 of 10 pulls at ~6 a second; rail / SSG / BFG Rifle
  limited by magazine / barrels / charge only); a kept pull fires at Ready too (pump guns after the pump), dropped after
  15 tics. A reload always ends full (Cap). Unlock Fire Rates covers both hands. Vanilla: menu "Unlock Fire Rates" (rsvp_vanilla_unlock, off):
  a new pull jumps to the gun's QuickFire state, gap per gun (players.zs QuickPull; rig: pistol 3 -> 10, shotgun 2 -> 10).
- **Aim.** BD22 VR's muzzle.zs turned every shot 3.85 deg left / 3.36 up (BD22's hand ports tilt their guns); RS meshes
  are untilted, so this pack's guns keep the controller's forward (systems.py muzzle.zs Bore patch; rig: missiles 4.3 deg
  left before, 0.0 after). The rig's controller points ~26 deg down: projectile hit/miss in plusrun means nothing.
- **Magazine out, trigger pulled** (owner: "slide locks back. cannot grab ammo"): RSR_Wait fires the chambered round in place
  (gun.zs RSVP_ChamberShot), the reload stays on, an emptied gun locks its slide and is racked after the magazine (rig: every
  magazine gun incl. M16 / Tec9 / RPG, phase stays 2, robot finishes, gun fires).
- **VR hand reload** on every gun but the saw and the BFGs (BD22 VR's systems, rows from RS_VR_Weapons' Model Cards,
  tools/lib/rsrrows.py): magazines, pumps (RSP, spent shell out the side port), SSG (RSB), the machine gun's underbarrel (RSM
  gun 3). Off hand: parts from pre-mirrored meshes. Bolter: floorplate, latch hinge and the two side tabs cut out of the body (rsrrows.SPLIT).
- **Railgun** BD22 VR's live scope, alt 1x / 3x. **Flamer / Unmaker** generated flipbooks, additive, glow, lights, loop sounds.
- **Rig** (tools/test): fix2.py (this list: chamber / rate / aim), fixcheck.py, reload.py, missaim.py, plusrun.py,
  series.py, dualtest.py, pick.py, boot.py. All passed 2026-12-08.

- **Pickups** (owner 02:14, menu Vanilla+ > Pickups): 3D pickups (RSVP_FloorGun, one per pickup, one frame a gun:
  build.py floor_block / RSVP_FloorLook) within a range of your eyes (user cvars rsvp_pickup3d / _range / _size), the
  range's last quarter crossfades to the flat sprite, past it no model is drawn. Vanilla+ Gun Swaps: a % slider each
  (plus.SWAPS, server cvars), rolled once per pickup (RollSwap: on its first think or first touch), the swap gun handed out
  first. Clear Dropped Guns (rsvp_dropped_clear, off by default): monster-dropped pickups fade and go, leaving Doom's ammo pickup. Rig: swaps hand out
  the swap gun; the 3D look itself is the owner's headset call.

## Found (keep)
- The engine mirrors the off controller's frame: a part drawn there must be pre-mirrored to read right.
- A layer's move is (-L / xscale, U / zscale, -F / yscale) model units (rsq/hands.zs ModifyBobLayer3D).
- Firing out of a wait state aborts BD22 VR's reload (its WorldTick sees no tick for 2 tics): fire from inside the wait.
- BD22 VR's systems carry BD22-only corrections (the bore turn): check each against RS's untilted meshes.
- A pickup can be touched the tic it spawns, before PostBeginPlay: roll per-pickup choices lazily.
- User cvars cannot be read directly in play code: CVar.GetCVar(name, player).
- A pull inside a weapon's cycle is lost unless kept: track let-go / pulled again per tic (DoEffect).

## Next (in order)
1. The owner's headset pass on this build (3D pickup size / range, swaps).
2. Hands on RS_VR_Weapons' meshes; Tactical Rig fits, LaserSight rows; sound pruning; credits / licences before release.

Build: `python3 tools/build.py --pk3` (RSVP_RSW RS_VR_Weapons, RSVP_BD BD22 VR Reloaded, RSVP_WOS WoS_Reloaded, RSVP_RSB RS
Ballistics checkouts). Tests: tools/test/*.py with WS_IWAD=<doom2.wad>, WS_PLAYERCLASS="Vanilla+".
