<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_title.gif" alt="Led's Generic Weapon Mod, rebuilt in ZScript for VR"></p>

<p align="center"><b>Doom's arsenal, in your hands. Every mag dropped, every shell pumped, every barrel snapped shut by you.</b></p>

<a name="contents"></a>
<p align="center"><img src="../../design/readme_art/cards/gnrc_armoury.png" alt="Every weapon in the set, by slot"></p>

<p align="center"><a href="#install"><b>Install</b></a> &middot; <a href="#the-guns"><b>The guns</b></a> &middot; <a href="#reloading"><b>Reloading</b></a> &middot; <a href="#in-vr"><b>In VR</b></a> &middot; <a href="#options">Options</a> &middot; <a href="#keys">Keys</a> &middot; <a href="#with-the-rsq-series">With the RSQ series</a> &middot; <a href="#status">Status</a> &middot; <a href="#credits">Credits</a></p>

| | |
|---|---|
| **Download** | [GNRC_Reloaded_0.9.3.pk3](../../pk3/GNRC_Reloaded_0.9.3.pk3) (33 MB) |
| **Plays on** | QuestZDoom 17.3, on Doom II, Doom or Freedoom. No engine changes, no ACS. |
| **Needs** | Nothing else. The [RSQ UBQ Series](../../README.md) mods are optional; the ones it knows are picked up by name ([below](#with-the-rsq-series)). |
| **What it is** | Led's Generic Weapon Mod, rebuilt in ZScript for VR on QuestZDoom. |

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

- **Two guns, two hands.** You start with a Beretta in each fist, and the Dual Wield key puts a second copy of your gun in the off hand.
- **Every reload is yours.** Drop the mag, slap a new one in, rack it. Feed the Riot Shotgun shell by shell, then pump. Break the Double-Barrel open and snap it shut.
- **Pick your fight.** The Assault Rifle flips between full auto and burst. The Plasma Rifle charges a rail that punches 250 to 350. Bolt a launcher under the rifle and lob grenades with your off hand.
- **Felt, not shaken.** No screen kick, no recoil sway. Explosions land in your hands instead.
- **Vanilla+ to the bone.** Doom's slots, shells, rockets, cells and BFG. It plays with Doom's monsters or any monster mod you throw at it.

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="install"></a><img src="../../design/readme_art/heads/gnrc_reloaded/install.gif" alt="Install" height="44">

```
doom2.wad  ->  your monster mod (optional)  ->  GNRC_Reloaded_0.9.3.pk3  ->  HUDs, effects, RSQ series pk3s
```

- **Load only one weapon mod.** Not with Brutal Doom, not with WoS Reloaded.
- **Any player class works.** GNRC's own class starts with the Beretta, the Brass Knuckle and 50 rounds of 9 mm
  (`zscript/gnrc/ammo.zs`). With another mod's class, Doom's guns in its kit become GNRC's, Doom's bullets become 9 mm,
  and you get the same kit (`zscript/gnrc/handler.zs`).
- **You start with two pistols,** one in each hand (Start With Two Pistols, on).
- **Every gun comes loaded** the first time you pick it up.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="the-guns"></a><img src="../../design/readme_art/heads/gnrc_reloaded/the-guns.gif" alt="The guns" height="44">

Numbers from the code (`zscript/gnrc/*.zs`, magazines in `ammo.zs`). "10 + 1" means ten in the magazine and one in the
chamber. These are Led's numbers; **Vanilla Damage** switches to Doom's ([Options](#options)).

| Slot | Gun | Fire | Alt fire | Holds |
|---|---|---|---|---|
| 1 | **Brass Knuckle** | free: your punches (the set's or RSQ Melee's) | free | - |
| 1 | **Chainsaw** | runs the chain; in VR the bar cuts whatever it touches | - | - |
| 2 | **Beretta** | one shot, about 6 a second held | 3-round burst | 10 + 1 |
| 2 | **Assault Rifle** | full auto, or a 3-round burst per pull | switches the mode (a low click: auto; a high click: burst) | 30 + 1 |
| 3 | **Riot Shotgun** | 7 pellets, one shot per pull, then pump | **slug**: all seven pellets' damage in one round | 8 shells |
| 3 | **Double-Barrel** | one barrel per pull | both barrels | 2 shells |
| 4 | **Minigun** | spins up, 2 rounds every 4 tics | - | 150-round belt |
| 5 | **Rocket Launcher** | Doom's rocket hit, faster flight | - | 5 rockets |
| 6 | **Plasma Rifle** | bolts | a charged rail (20 cells, 250-350 damage) from the barrel | 60 cells |
| 7 | **BFG 9000** | a 23-tic charge, then Doom's BFG ball (40 cells) | - | no magazine: fires from your cells |
| 0 | **Frag** | the set's own hand grenade ([below](#the-grenade)) | - | 8 (16 with a backpack) |

- **The Assault Rifle** replaces nothing. It turns up now and then in place of a clip, and more often in place of a
  box of bullets (`gnrc_actors.gen.zs`).
- **Rifle Launcher** (off): on, the rifle wears its underbarrel launcher. Put the off hand on the handguard and pull
  the **off trigger**: it launches a grenade for one rocket, one a second.
- **One shot per pull** on both shotguns: a held trigger never fires again or breaks the double barrel open.
- **An empty gun** starts its reload on a trigger pull if you have rounds. Otherwise it clicks.
- **No recoil and no screen kick.** **Explosions are felt in your hands**, never as a shaking view (`handler.zs`
  RSQGW_Blast).
- The guns wear BD22 VR Reloaded's meshes and hands (`zscript/rsq/alias.zs`).

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="reloading"></a><img src="../../design/readme_art/heads/gnrc_reloaded/reloading.gif" alt="Reloading" height="44">

**By hand, in VR** (VR Reloading, on). BD22 VR Reloaded's own reload (`zscript/rsr/`):

| How | Guns |
|---|---|
| **Magazine:** drop it, take a new one with the off hand, push it home; rack it if you ran dry | Beretta, Assault Rifle, Rocket Launcher, Plasma Rifle (a cell) |
| **Ammo box:** a new belt box over the off hand | Minigun |
| **Pump:** shells into the tube one at a time (or through the side port), then pump | Riot Shotgun |
| **Break-open:** open it, shells in, snap it shut | Double-Barrel |
| **No reload** | BFG 9000, Chainsaw, Brass Knuckle |

- **The off trigger takes hold of ammo** (Grab Ammo With). **A new magazine comes from anywhere near the gun**, or low
  by the belt, or only from RSQ Tactical Rig's pouch (Magazine From).
- **A dropped magazine's rounds go back to your reserve.** The count shows 0, or 1 with a round chambered.
- **The Reload Gesture** (Point Down, Shoot): point the gun down, past 60 degrees below where you look, and pull its
  trigger. That gun reloads instead of firing. It works with one gun or two. The angle is measured against your view,
  so a gun pointed down while you look down at it is still "on screen" (Point Down Angle, Test and Debug, lowers it).
  The old wrist flick is the other choice.
- **The Reload button** reloads each hand that holds a gun, in one press, whatever the pose.
- **A shot fired down at your feet never hits you.**
- **Out of VR, or with VR Reloading off,** each gun runs GNRC's own reload on the reload button.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="in-vr"></a><img src="../../design/readme_art/heads/gnrc_reloaded/in-vr.gif" alt="In VR" height="44">

- **Two hands on a gun** (off hand near it) steadies it. With Two-Hand Shotguns on, it tightens the pellets too.
- **Punches:** jab, hook and uppercut with either free fist. An uppercut kicks a barrel away. **Pistol whip** with
  the Beretta.
- **Lift a door** with your palm on it: with RSQ Melee loaded (the door lift is Melee's).
- **Quick Kick** on its key, any time a gun is up, even mid-reload.
- **Dual wield:** the **Dual Wield** key, or BD22's Dual button (+user3), puts the held gun's second copy in the off
  hand, or gives the hand back. Pistol and Assault Rifle are on; Plasma Rifle, Riot Shotgun and Double-Barrel can be
  switched on (Dual Wield page). Switch the main hand to another weapon and the second pistol is put away by itself.

<a name="the-grenade"></a>**The grenade** is the set's own (`zscript/gnrcb/`, the Frag only): pull the pin with the
other hand or your teeth, cook it, throw it with your arm. You start with 3 and carry up to 8 (16 with a backpack).
Maps get a few extra grenades scattered beside their items. Shoot a thrown grenade and it goes off. Its blast is RSQ
Grenade's: flames, embers, shrapnel, smoke columns and a flare. With RSQ_Grenade.pk3 loaded, this one stands down
for it.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="options"></a><img src="../../design/readme_art/heads/gnrc_reloaded/options.gif" alt="Options" height="44">

**Options > GNRC Reloaded VR** (`MENUDEF.rsq`; defaults from `CVARINFO.rsq` and `CVARINFO.gnrcbgn`). BD22 VR
Reloaded's page layout: short rows, On / Off.

| Section | Row | Default | What it does |
|---|---|---|---|
| | VR Hands | On | your hands on the controllers |
| | Hand Skin Tone | As Drawn | 17 tones |
| | HUD Ammo | Both | magazine and reserve, or reserve only |
| | Remove HUD Ammo / Remove HUD Health | Off | for players who read them elsewhere |
| Reloading | VR Reloading | On | by hand; Off uses each gun's own reload |
| | Reload Gesture | Point Down, Shoot | or Flick Down |
| | Grab Ammo With | Trigger | or Grip, or the Use key |
| | Magazine From | Anywhere | or Low, or Rig Pouch |
| | Shells Per Insert | 1 | 1 to 4 |
| | SSG Two Shells | On | both barrels empty: one insert loads two |
| | Shotgun Side Port | On | the Riot Shotgun also loads through its ejection port |
| | Dual Reload Gesture | On | with a gun in each hand, the gesture reloads that gun |
| Combat | True Bullets | On | rounds you can see fly; Off is GNRC's hitscan |
| | Ballistics | Low | Stock (GNRC's own look and sound), Low or Max |
| | VR Punching | On | fists land hits |
| | Instant Switch | On | no lower and raise on a switch |
| Weapons | Pistol Semi Auto | Off | one shot per pull |
| | Shotgun Slug | On | the Riot Shotgun's alt fire |
| | Rifle Launcher | Off | the rifle's underbarrel launcher |
| | Vanilla Damage | Off | Doom's damage and rates (table below) |
| | Pump Spread | Stock | or Enhanced (tighter, same pellets) |
| Bullets | Two-Hand Shotguns | Off | steadying tightens pellets |
| | Two-Hand Grip | (QuestZDoom's) | the engine's own switch |
| Grenades | VR Throwing, Quick Grenade, Pin With Teeth, Shoot Grenades | On | |
| | Slow Motion Only, Slow Motion Boost | Off | shown only with RSQ SlowMo loaded |
| Casings | Casing Models | On | 3D casings |

Sub-pages: **Dual Wield** (Start With Two Pistols, and which guns pair up), **Voxels** (weapon and ammo pickups as
voxels, both on) and **Test and Debug** (Reload Assist, Point Down Angle, True Bullet Speed, Two-Hand Spread, the
grenade's reach sliders, Casing Size, and two debug switches).

**Vanilla Damage** (`rsqgw_vanilla_damage`): each gun deals Doom's own damage, and fires at Doom's rate where that is
how Doom balances it. Bullet, pellet and bolt damage is rolled the way Doom rolls it (x 1-3, plasma x 1-8).

| Gun | Led's (off) | Vanilla Damage (on) |
|---|---|---|
| Pistol | 7 a bullet, a shot every 6 tics | 5 a bullet, every 14 tics (the burst stays, at 5) |
| Assault Rifle | 7 a round, every 4 tics | 5 a round, every 4 tics |
| Riot Shotgun | 7 pellets of 6; slug 42 | 7 pellets of 5; slug 35 |
| Double-Barrel | one barrel 9 pellets of 6, both 20 of 6 | one barrel 10 of 5, both 20 of 5 |
| Minigun | 2 rounds of 5 every 4 tics | 1 round of 5 every 4 tics |
| Rocket Launcher | flies at 45, every 8 tics | flies at 20, every 20 tics (same hit) |
| Plasma Rifle | 8 a bolt, every 4 tics | 5 a bolt, every 3 tics; the rail keeps Led's numbers |
| Chainsaw | about 144 a second | about 96 a second |
| BFG 9000 | Doom's BFG ball | unchanged |

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="keys"></a><img src="../../design/readme_art/heads/gnrc_reloaded/keys.gif" alt="Keys" height="44">

**Options > Customize Controls** (`KEYCONF.rsq`, `KEYCONF.gnrcbgn`):

- **GNRC Reloaded VR:** Quick Kick, Dual Wield.
- **Grenade:** Quick Grenade (throws one without drawing it).
- BD22's Dual button (+user3) works as the Dual Wield key.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="with-the-rsq-series"></a><img src="../../design/readme_art/heads/gnrc_reloaded/with-the-rsq-series.gif" alt="With the RSQ series" height="44">

All optional. Each is found by name at run time; without it nothing happens and nothing breaks.

| Mod | What changes |
|---|---|
| RSQ Melee | lifts doors by hand (the set has no door lift of its own); its punches replace the set's (the Brass Knuckle is a Fist, so Melee punches with it) |
| RSQ Grenade | its grenade replaces the set's Frag |
| RSQ Distance Grab | it pulls the set's ammo boxes |
| RSQ Tactical Rig | holstered guns on your body; its pouch can be the only magazine source |
| RSQ Gun Cards | the rifle's fire mode and the set's grenades on the watch card; Weapon Condition widens the spread |
| RSQ Wheel | knows the set's guns and reads their magazines |
| RSQ Score | the set's guns score by class (the Double-Barrel plays as the SSG, the BFG as Doom's) |
| RSQ Visual Rewards | damage numbers name the set's guns |
| RSQ Laser Sight | a beam from each gun's muzzle |
| RSQ SlowMo | the grenade's slow-motion rows |
| RSQ Gun Bonsai VR | its HUD replaces the set's ammo and health row |

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="status"></a><img src="../../design/readme_art/heads/gnrc_reloaded/status.gif" alt="Status" height="44">

Version 0.9.3, built 2026-12-05. `tools/suite.py` and `tools/suite09.py` passed on the QuestZDoom 17.3 Linux rig
(`HANDOFF.md`). **Rig only: not headset-confirmed.** Sounds were checked in the engine's sound log, not heard. Open
items are in [`../NEXT.md`](../NEXT.md).

Build it yourself: `python3 tools/gen_gnrc.py`, `python3 tools/build.py`, `python3 tools/compile_check.py out/tree`,
`python3 tools/suite.py`, then `python3 tools/build.py --pk3`. The build refuses a pk3 without a passing suite.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/gnrc_reloaded_divider.png" alt=""></p>

<a name="credits"></a><img src="../../design/readme_art/heads/gnrc_reloaded/credits.gif" alt="Credits" height="44">

- **Led's Generic Weapon Mod** (LedIris) and everyone in [`CREDITS_GNRC.txt`](CREDITS_GNRC.txt), Weapons of Saturn's
  resources among them.
- **BD22 VR Reloaded** (presidentkoopa): the VR systems, the gun meshes, the hands, the reloads.
- **Pickups:** the GNRC voxel pack.
- **ijon's Dakka:** code in the bullet effects ([`LICENSE_Dakka_WTFPL.txt`](LICENSE_Dakka_WTFPL.txt)).
- Coded by agentic Claude, directed by presidentkoopa.

<p align="right"><a href="#contents">contents &uarr;</a></p>
