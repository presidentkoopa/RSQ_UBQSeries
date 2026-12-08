# Vanilla+ 0.1

RS VR Weapons' Vanilla and Vanilla+ sets, rebuilt for **QuestZDoom 17.3**. Stock engine, no engine changes, no ACS.

**It stands alone.** Load it on Doom II (or Doom, or Freedoom) with your own maps and monster mods. The RSQ UBQ Series
mods are optional; the ones it knows find it by name.

```
doom2.wad  ->  your maps and monster mods  ->  VanillaPlus_0.1.pk3  ->  HUDs, effects, RSQ series pk3s
```

- **Load only one weapon mod.** Not with Brutal Doom, WoS Reloaded or GNRC Reloaded.
- **Pick a set on New Game** (the player class):
  - **Vanilla**: Doom's nine weapons, exactly. Doom's damage, timing, sounds, ammo and pickups; no reloading. Every
    shot lands on the same tic as Doom's own gun (checked on the rig against Doom's classes).
  - **Vanilla+**: RS VR Weapons' Vanilla+ set: 35 guns, magazines, reloads, a second fire mode on every gun.
- **Doom's pickups hand out the set you play.** A shotgun on the floor is Doom's shotgun for Vanilla; for Vanilla+ it
  is the next gun on that pickup's list you do not have yet (the floor shows which).

## The Vanilla+ guns

From RS VR Weapons (its Weapon Sheets and gun classes). "Holds" is the magazine; "reserve" fires straight from your ammo.

| Slot | Gun | Fire | Second button | Holds |
|---|---|---|---|---|
| 1 | Chainsaw, Heavy Chainsaw, Longbar Chainsaw | cuts | rev burst: a second at double damage, then a rest | - |
| 2 | Pistol (M4A3), Black Handgun | one per pull | double tap | 15 |
| 2 | Blue Handgun | one per pull | three-round burst | 15 |
| 3 | Steelgun, Shotgun | 7 pellets, Doom's spread | slug | 8, shell by shell |
| 3 | Super Shotgun | both barrels | one barrel | 2, break-open |
| 3 | Quad Super | 20 pellets | slug | 4, shell by shell |
| 3 | Assault Shotgun | 7 pellets, automatic | slug | 14 |
| 4 | Moonlight, Sunset | .357, one per pull | fan the hammer | 6 |
| 4 | Cola Revolver | .357, one per pull | fan the hammer | 12 |
| 5 | Rifle, M16 | single | picks single / three-round burst / auto | 20 |
| 6 | SMG, Tec9 | automatic | shred: twice the rate | 35, 32 |
| 7 | Chaingun, Rotary Gun | automatic, barrels spin up | keep the barrels spinning | reserve |
| 7 | Machine Gun | automatic | underbarrel grenade (your grenades, else a rocket) | reserve |
| 8 | Rocket Launcher, RPG | rockets | homing rocket | 7, 6 |
| 8 | Rotary Launcher | rocket | three-rocket salvo | reserve |
| 9 | Plasma Rifle, Blue Plasma Rifle | plasma | overcharge: five at once | 50 |
| 9 | Plasma Carbine | plasma | three-shot burst | 50 |
| 9 | Railgun | rail, 10 cells | double rail | 50 |
| 9 | Bolter | bolt | three-bolt burst | 10 |
| 0 | BFG 9000, BFG 10000, BFG Rifle | the BFG, 40 cells | Doom's beta BFG stream | 160 |
| 0 | Flame Cannon, Flamethrower | flame / napalm | five-shot napalm spread | 100 |
| 0 | Unmaker | a laser bolt every tic | three bolts | 100 |

## Reloading, dual wield, grenades

- **Reload** on the reload button, or **point the gun down and pull its trigger** (the Reload Gesture, BD22 VR's),
  in either hand.
- **Dual wield** as in BD22 VR: owning a gun is owning both hands' versions; the **Dual Wield** key (Controls) puts
  the held gun's other version in your off hand, or empties it. Per-gun on/off under Options > Vanilla+ > Dual Wield.
- **A frag grenade** in your off hand (the weapon sets' grenade: pin with your other hand or your teeth, throw by
  swinging), and the Quick Grenade key. With RSQ Grenade loaded, it stands down for RSQ Grenade's.

## Options

Options > Vanilla+: VR Hands, Hand Skin Tone, HUD Ammo; Reload Gesture; True Bullets, Ballistics, VR Punching, Butt
Strike, Instant Switch, Rocket Lock-On; Two-Hand Shotguns, Two-Hand Grip; the grenade's rows; Casing Models; Dual
Wield; Test and Debug. The layout is BD22 VR Reloaded's.

## With the RSQ series

Built on BD22 VR's systems (the same off hand, dual wield and services the series looks for), so the series mods
find it as they find BD22 VR. Known by name in: **Wheel** (magazine guns), **Score** (gun classes, SSG / BFG roles),
**Visual Rewards** (hit colours), **Distance Grab** (Vanilla+'s weapon pickups pull as weapons), **Gun Cards** (the
rifles' fire mode). Checked loaded with every series mod at once on the rig: no errors.

## Not yet (see HANDOFF.md)

- **Hands on the guns.** BD22 VR's hands are fitted to BD22's meshes; RS VR Weapons' meshes are not fitted to them
  yet, so the gun hand is not drawn on Vanilla+'s guns (your free off hand is). VR Hands off changes nothing for them.
- **Reloading by hand (VR magazine reload).** Each gun needs its own reload geometry; until then Reload and the
  gesture give the gun's own reload.
- **Nothing here has been checked in a headset.** Everything is rig-only (QuestZDoom 17.3 on a desktop).

## Credits

- Guns, meshes and their numbers: **RS VR Weapons** (presidentkoopa), its Vanilla and Vanilla+ sets and their sources.
- Hands and poses: **Ermac**, Rusted Legacy / Force Unleashed (MIT, models/rsq/LICENSE_RustedLegacy_MIT.txt).
- VR systems: **BD22 VR Reloaded** (presidentkoopa), through **WoS Reloaded**'s standalone build.
- Sounds: RS VR Weapons, RS Combat FX, RS Ballistics, Doom II.
- Doom's weapons: id Software, via QuestZDoom 17.3 (Emawind84).
