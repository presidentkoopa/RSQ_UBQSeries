# Vanilla+ (QZD): where it stands

## 0.1 (2026-12-07). Rig only, nothing headset-confirmed.
- **Two sets on New Game.** Vanilla (RSVP_PlayerVanilla): Doom's nine guns as Doom's own classes with RS_VR_Weapons'
  meshes (zscript/rsvp/vanilla.zs). Vanilla+ (RSVP_PlayerPlus): RS_VR_Weapons' Vanilla+ roster, 35 guns on one base,
  RSVP_Gun (zscript/rsvp/gun.zs), each gun only its numbers (tools/lib/plus.py -> plusguns.gen.zs).
- **Pickups** (pickups.zs, RS_VR_Weapons WM_PairPickup ported): Doom's weapon pickups give the toucher's set; Vanilla+
  lists per pickup (plus.py PLUS_PICKUPS), the Vanilla+ floor look (TEXTURES.vp_pickups).
- **BD22 VR's systems** from WoS Reloaded's pack tree (tools/lib/systems.py): off hand (RSQ_Hands), dual wield, Reload
  Gesture, True Bullets, Ballistics, muzzle, punches, contact saw, butt strike, instant switch, casings, the weapon sets'
  basics (frag grenade, door lift) renamed RSVPB_. Muzzles are each RS mesh's own (Model Card muzzle through QZD's HUD
  chain, BD22's gunplace). Dual table generated for 32 Vanilla+ guns + Vanilla's 7.
- **Series ties** (RSQ_UBQSeries, same commit): Wheel setGun (RSVP_), Score GunClassOf / missiles / Role, Visual
  Rewards SetGunType / SetGunName, Distance Grab Rule RSVP_PairPickup; their pk3s rebuilt. Gun Cards / Wheel read the
  rifles' fire mode through RSVP_GunModeService.
- **Vanilla keeps no BD22 alias** (systems.py DONOR: fist only): an alias hands a Doom gun to BD22's reload and fire tables.
- **Rig results** (tools/test): loads clean alone and with every series mod at once (RSQ Controls left out: its
  first-run layout prompt holds the console; GunBonsaiVR needs Gun Bonsai). Vanilla: every gun's shot tic and return
  to Ready equal Doom's own (timing.py). Vanilla+ (plusrun.py, a Cacodemon 128 ahead): every gun fires, spends,
  reloads from empty and hits, alt modes as listed in README; dual: the off copy fires on the off trigger and hits;
  quick grenade explodes on target.

## Found (keep)
- QZD's Weapon.TryPickup refuses a gun whose Ready frame has no sprite lump: build.py gives every frame a clear sprite.
- RS_VR_Weapons' Scale = QZD Scale x 0.34; its re-centred meshes' Offset does not follow vr_weaponScale (1.02) on QZD:
  build.py moves the offset into the mesh (md3shift.py). Vertex- and pixel-identical to the base set's shotgun.md3.
- A Doom-class weapon given from the console must be in a slot AND have its Ready sprite (both silent failures).
- Rig targets: MAP01's start is a raised step; a monster spawned ahead falls below the gun line. Use a Cacodemon.
- The last netevent before quit is lost: wait a few tics before quit.

## Next (in order)
1. **Hands on RS_VR_Weapons' meshes.** handtable / dualhands answer none for RSVP_ guns (systems.py PATCH). Each mesh
   needs seating in a BD22 FBX hand pose (WoS tools/seat_1911.py method: landmarks -> gunplace.fit) and the owner's look.
2. **VR hand reload rows** per magazine gun (rsr_guns.bd.zs rows from each WMCARD: magcenter, mag axis, well), and the
   RVGN C frame (mag hidden) is already drawn; pump / break rows for the shotguns and the SSG.
3. Tactical Rig holster fits (RSQTRFIT, WoS tools/make_rsqtrfit.py), LaserSight sets rows, Gun Cards' off-hand card.
4. Prune sounds (RS_VR_Weapons' sounds/ is copied whole: other sets' sounds ride along) and check every gun's sound.
5. Credits / licences: each RS_VR_Weapons mesh's origin before a public release.

Build: `python3 tools/build.py --pk3` (RSVP_RSW = RS_VR_Weapons checkout, RSVP_BD = BD22 VR Reloaded checkout,
RSVP_WOS = WoS_Reloaded folder). Tests: tools/test/*.py with WS_IWAD=<doom2.wad>, WS_PLAYERCLASS="Vanilla+".
