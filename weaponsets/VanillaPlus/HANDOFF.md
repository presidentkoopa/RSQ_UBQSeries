# Vanilla+ (QZD): where it stands

## 0.1 (2026-12-08). Rig only, nothing headset-confirmed.
- **Two sets on New Game.** Vanilla (RSVP_PlayerVanilla): Doom's nine guns as Doom's own classes with RS_VR_Weapons'
  meshes (zscript/rsvp/vanilla.zs). Vanilla+ (RSVP_PlayerPlus): RS_VR_Weapons' Vanilla+ roster cut by the owner to
  **20 guns** (2026-12-08: one chainsaw; Plasma Carbine, Heavy Chainsaw, ChainsawPlus, M4A3, Steelgun, Assault Shotgun,
  Moonlight, Sunset, Rifle, SMG, Rotary Gun, LauncherPlus, Rotary Launcher, BFGPlus, Flamethrower gone), one base
  RSVP_Gun (zscript/rsvp/gun.zs), each gun only its numbers (tools/lib/plus.py -> plusguns.gen.zs). Start: Black Handgun.
- **VR hand reload on every Vanilla+ gun but the saw** (the owner: "all of these fucking things reload"). BD22 VR's three
  systems, each gun's rows made from RS_VR_Weapons' own Model Cards (WMCARD.*) through QZD's HUD chain by
  tools/lib/rsrrows.py and appended after BD22's rows in its tables (build.py wire()):
  - magazines (rsr/vreload.zs, RSR_Guns rows 20-34): Black / Blue Handgun, M16, Tec9 (then slide / handle / bolt when
    run dry), Chaingun (a box: Force Unleashed's ammo box, RS's chaingun had none), Machine Gun, RPG (drum, side; BD22
    row 9's wider capture), Plasma, Blue Plasma, Railgun, Bolter, BFG 10000, BFG Rifle (the card's cell mesh, also drawn
    in the gun now), Flame Cannon, Unmaker (skull, down from the top).
  - pump (rsr/rsr_pump.zs, RSP_Guns rows 3-4): Shotgun (port under the receiver, nose first), Quad Super (the card's
    load gate behind the grip, up): shells one at a time; the pump by hand after each shot (trigger: the gun's own).
  - break / swing-out (rsr/rsr_break.zs, RSB_Guns rows 12-13): Super Shotgun (barrels, two shells, SSG Two Shells),
    Cola Revolver (crane swings out left, all twelve as one piece); flicked shut. No world casings.
  The gun side is RSVP_Gun's states (Reload -> RSVP_ReloadEntry; RSR_*, RSP_*, RSB_*; Pump waits for the trigger to be
  let go, since rsr_pump.zs takes a held trigger as "pump it for me"). Off-hand copies keep the timed reload.
  Menu: Options > Vanilla+ > Reloading has BD22 VR's rows (VR Reloading, Grab Ammo With, Magazine From, Shells Per
  Insert, SSG Two Shells); Test and Debug has Reload Assist, Show Capture Zones, Print Reload Steps.
- **BD22 VR's systems** from WoS Reloaded's pack tree (tools/lib/systems.py), **series ties** (Wheel, Score, Visual
  Rewards, Distance Grab), **dual table**, **muzzles**: as before (git log).
- **Rig** (tools/test): boot.py clean. reload.py: the robot off hand (WoS's suite probe, tools/test/robot) reloads every
  gun from empty to full -- magazine out, new one in, seated, handle pulled where it ran dry; shells one at a time to 8;
  SSG and Cola open, loaded, flicked shut. pump.py: the hand pumps both pump guns after a shot.

## Found (keep)
- The engine mirrors the off controller's frame (rsvr/vrhand.zs OffDir). A part whose way in runs across the gun (the
  RPG's drum) needs the off hand turned to line up (the robot found pitch -60 yaw -47); BD22 gave its launcher the same.
- A layer's move is (-L / xscale, U / zscale, -F / yscale) model units (rsq/hands.zs ModifyBobLayer3D): every hook in
  rsrrows.py is that of an F L U cm move. The part meshes are cut at the gun's own seat (md3cut.py), so they need no hook
  at the gun, and the hand's hook is TopInHand - Well.
- QZD's Weapon.TryPickup refuses a gun whose Ready frame has no sprite lump: build.py gives every frame a clear sprite.
- RS_VR_Weapons' Scale = QZD Scale x 0.34; its Offset is moved into the mesh (md3shift.py).
- The last netevent before quit is lost: wait a few tics before quit.

## Next (in order)
1. **The owner's headset check of the hand reload**: where each magazine / shell / skull sits in the off hand (rsrrows.py
   PALM, SHOW, HOLD; per gun TopInHand), the chaingun box's place and size, the Shotgun's port. Change rsrrows.py, never
   the generated tables.
2. **Hands on RS_VR_Weapons' meshes.** handtable / dualhands answer none for RSVP_ guns (systems.py PATCH).
3. Tactical Rig holster fits (RSQTRFIT), LaserSight rows, Gun Cards' off-hand card.
4. Prune sounds (RS_VR_Weapons' sounds/ is copied whole), check every gun's sound; credits / licences before release.

Build: `python3 tools/build.py --pk3` (RSVP_RSW = RS_VR_Weapons checkout, RSVP_BD = BD22 VR Reloaded checkout,
RSVP_WOS = WoS_Reloaded folder). Tests: tools/test/*.py with WS_IWAD=<doom2.wad>, WS_PLAYERCLASS="Vanilla+".
