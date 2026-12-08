# Vanilla+ 0.1

RS VR Weapons' Vanilla and Vanilla+ sets, rebuilt for **QuestZDoom 17.3**. Stock engine, no engine changes, no ACS.

**It stands alone.** Load it on Doom II (or Doom, or Freedoom) with your own maps and monster mods. The RSQ UBQ Series
mods are optional; the ones it knows find it by name.

```
doom2.wad  ->  your maps and monster mods  ->  VanillaPlus_0.1.pk3  ->  HUDs, effects, RSQ series pk3s
```

- **Load only one weapon mod.** Not with Brutal Doom, WoS Reloaded or GNRC Reloaded.
- **Pick a set on New Game** (the player class):
  - **Vanilla**: Doom's nine weapons, exactly (the pistol drawn as RS VR Weapons' black pistol). Doom's damage, timing,
    sounds, ammo and pickups; no reloading. Every shot lands on the same tic as Doom's own gun (checked on the rig against
    Doom's classes). Options > Vanilla+ > Unlock Fire Rates: every new trigger pull fires at once.
  - **Vanilla+**: RS VR Weapons' Vanilla+ set: 18 guns, nearly all reloaded by hand in VR, a second fire mode on every
    gun, every pull fires as fast as you pull.
- **Doom's pickups hand out the set you play.** A shotgun on the floor is Doom's shotgun for Vanilla; for Vanilla+ it
  is the next gun on that pickup's list you do not have yet (the floor shows which).

## The Vanilla+ guns

From RS VR Weapons (its Weapon Sheets, gun classes and Model Cards). "Reload by hand" is what your off hand does in VR.

| Slot | Gun | Fire | Second button | Holds | Reload by hand |
|---|---|---|---|---|---|
| 1 | Longbar Chainsaw | cuts | rev burst: a second at double damage, then a rest | - | - |
| 2 | Black Handgun (the Blue Handgun in your off hand) | one per pull | double tap | 15 | magazine, then the slide when it ran dry |
| 3 | Shotgun | 7 pellets, Doom's spread | slug | 8 | shells one at a time into the side port; pump after each shot (spent shells fly out of it) |
| 3 | Super Shotgun | both barrels | one barrel | 2 | barrels fall open, a shell in each, flick it shut |
| 3 | Quad Super | 20 pellets | slug | 4 | shells one at a time up behind the grip; pump after each shot |
| 4 | Cola Revolver | .357, one per pull | fan the hammer | 12 | cylinder swings out, all twelve in at once, flick it shut |
| 5 | M16 | single | picks single / three-round burst / auto | 20 | magazine, then the charging handle when it ran dry |
| 6 | Tec9 | automatic | shred: twice the rate | 32 | magazine, then the bolt when it ran dry |
| 7 | Chaingun | automatic, barrels spin up | keep the barrels spinning | 100 | ammo box under the receiver |
| 7 | Machine Gun | automatic | underbarrel grenade (your grenades, else a rocket) | 50 | its magazine; the underbarrel: steady the gun, off trigger, push the tube open, a round in, pull it shut |
| 8 | RPG | rockets | homing rocket | 6 | the drum (it turns a chamber a shot), in from the right side |
| 9 | Plasma Rifle (the Blue Plasma Rifle in your off hand) | plasma | overcharge: five at once | 50 | cell |
| 9 | Railgun | rail, 10 cells, through BD22 VR's live scope | the scope: 1x with a red dot, or 3x | 50 | magazine |
| 9 | Bolter | bolt | three-bolt burst | 10 | magazine |
| 0 | BFG 10000, BFG Rifle | the BFG, 40 cells | Doom's beta BFG stream | your cells | - |
| 0 | Flame Cannon | a stream of fire, fire where it lands | five-shot napalm spread | 100 | canister |
| 0 | Unmaker | a laser bolt every tic | three bolts | 100 | the skull, in from the top |

## Reloading, dual wield, grenades

- **In VR, every Vanilla+ gun reloads by hand** (BD22 VR's real reload, each gun's numbers from RS VR Weapons' own
  Model Cards). Press reload: the magazine drops out (or the gun opens). Take a new one with the off-hand trigger
  away from the gun (or the off grip, 50 cm or more from it), bring it to the gun and push it home. A gun that ran dry
  then wants its slide / charging handle / bolt pulled back with the off hand. Pump guns: shells one at a time into
  the port, and work the pump with the off hand after each shot (or pull the trigger and the gun pumps itself).
  Break-open guns: put the shells in from behind and flick the gun shut. Slides, handles and bolts run back on every shot and
  lock back when the gun runs dry; with the magazine out, a round still in the chamber fires. Options > Vanilla+ has BD22 VR's reload rows
  (Reloading: VR / Stock, where new magazines come from, what grabs them).
- **Not in VR, Reloading = Stock, or the gun in your off hand:** the gun's own timed reload, on the reload button or
  **pointing the gun down and pulling its trigger** (the Reload Gesture, BD22 VR's).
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
- **The hand reload's look.** Where each magazine, shell and part sits in your off hand is computed from the meshes,
  not yet seen in a headset: it may need moving. The railgun's scope picture may come out turned (its glass is mapped
  here, not by BD22 VR's kit).
- **Nothing here has been checked in a headset.** Everything is rig-only (QuestZDoom 17.3 on a desktop).

## Credits

- Guns, meshes and their numbers: **RS VR Weapons** (presidentkoopa), its Vanilla and Vanilla+ sets and their sources.
- Hands and poses: **Ermac**, Rusted Legacy / Force Unleashed (MIT, models/rsq/LICENSE_RustedLegacy_MIT.txt).
- The chaingun's ammo box: **Ermac**'s Force Unleashed ammo box, as RS VR Weapons uses it (AMMO_MODELS.md).
- Fire, smoke and the Unmaker's glow: **RS Ballistics**' own flipbook generator (tools/gen_flipbooks.py), rendered as
  sprites (tools/fxsprites.py); flamer and shell casing sounds from RS Ballistics.
- VR systems: **BD22 VR Reloaded** (presidentkoopa), through **WoS Reloaded**'s standalone build.
- Sounds: RS VR Weapons, RS Combat FX, RS Ballistics, Doom II.
- Doom's weapons: id Software, via QuestZDoom 17.3 (Emawind84).
