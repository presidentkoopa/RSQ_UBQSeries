<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_title.gif" alt="Lippeth's Weapons of Saturn, rebuilt in ZScript for VR"></p>

<p align="center"><b>Weapons of Saturn, rebuilt for VR. Hits harder than vanilla, no Brutal gore, and every gun is real in your hands.</b></p>

<a name="contents"></a>
<p align="center"><img src="../../design/readme_art/cards/wos_armoury.png" alt="Every weapon in the set, by slot"></p>

<p align="center"><a href="#install"><b>Install</b></a> &middot; <a href="#the-guns"><b>The guns</b></a> &middot; <a href="#reloading"><b>Reloading</b></a> &middot; <a href="#in-vr"><b>In VR</b></a> &middot; <a href="#options">Options</a> &middot; <a href="#keys">Keys</a> &middot; <a href="#with-the-rsq-series">With the RSQ series</a> &middot; <a href="#status">Status</a> &middot; <a href="#credits">Credits</a></p>

| | |
|---|---|
| **Download** | [WoS_Reloaded_1.0.1.pk3](../../pk3/WoS_Reloaded_1.0.1.pk3) (37 MB) |
| **Plays on** | QuestZDoom 17.3, on Doom II, Doom or Freedoom. No engine changes, no ACS. |
| **Needs** | Nothing else. The [RSQ UBQ Series](../../README.md) mods are optional; the ones it knows are picked up by name ([below](#with-the-rsq-series)). |
| **What it is** | Lippeth's Weapons of Saturn, rebuilt in ZScript for VR on QuestZDoom. |

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

- **Pick your start.** Pistol + Shotgun, Pistol + 1911, or Shotgun + MP40, one in each hand from the first second.
- **What you see is what fires.** The shot leaves the muzzle in your hand, not the middle of your face.
- **Reload like you mean it.** Mags by hand, the Riot Gun's tube shell by shell, the Coach Gun broken open, a fresh belt for the Rotary Cannon.
- **Thirteen weapons of Saturn.** Knuckles and Chain Saw, Beretta, 1911, MP40, Riot Gun, Coach Gun, Maschine Rifle, Rotary Cannon, Saturn V, Nova Rifle, Titan, and the Frag.
- **The sweet spot.** Between vanilla Doom and Brutal Doom: more punch, more to do, none of the gore.

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="install"></a><img src="../../design/readme_art/heads/wos_reloaded/install.gif" alt="Install" height="44">

```
doom2.wad  ->  your maps and monster mods  ->  WoS_Reloaded_1.0.1.pk3  ->  HUDs, effects, RSQ series pk3s
```

- **Load only one weapon mod.** Not with Brutal Doom, not with GNRC Reloaded.
- **Pick a start** on a new game (the player class): **Pistol + Shotgun**, **Pistol + 1911** or **Shotgun + MP40**
  (`MAPINFO.rsq`, `zscript/wos/players.zs`). You start with both guns, one in each hand.
- **Another mod's player class works too.** Doom's guns in its start kit become this set's (Pistol -> Beretta, Fist ->
  Knuckles). You get the Knuckles and a Beretta in each hand (`zscript/wos/handler.zs`).
- **Every gun comes loaded** the first time you pick it up (`zscript/wos/gun.zs` AttachToOwner).

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="the-guns"></a><img src="../../design/readme_art/heads/wos_reloaded/the-guns.gif" alt="The guns" height="44">

Numbers from the code: `zscript/wos/*.zs` for fire, `og_actors.gen.zs` for magazine sizes. "10 + 1" means ten in the
magazine and one in the chamber.

| Slot | Gun | Fire | Alt fire | Holds |
|---|---|---|---|---|
| 1 | **Knuckles** | free: you punch with your arms. With VR Punching off, or out of VR, the trigger punches | free | - |
| 1 | **Chain Saw** | runs the chain; in VR the bar cuts whatever it touches | **rev burst**: one second of revved chain at double cut damage, then two seconds' rest | - |
| 2 | **Beretta** | fires while held (Pistol Semi Auto: one per pull) | - | 10 + 1 |
| 2 | **1911** | .45, three times the Beretta's damage a round | - | 7 + 1 |
| 2 | **MP40** | full auto only, about 525 rounds a minute (open bolt: a tap is one shot) | - | 32 |
| 3 | **Riot Gun** | 7 pellets, pump after every shot | **slug**: all seven pellets' damage in one round | 9 shells |
| 3 | **Coach Gun** | one barrel | both barrels; **a point-blank kill blows the monster apart** | 2 shells |
| 4 | **Maschine Rifle** | full auto | **underbarrel grenade launcher**, loaded by hand | 30 + 1 |
| 4 | **Rotary Cannon** | spins up, then fires in bursts | spins up, then fires plasma bolts | 120-round belt |
| 5 | **Saturn V** | a rocket with a spray of tracers | **hold** to lock on up to three targets, **let go** to fire the salvo | 12 rockets |
| 6 | **Nova Rifle** | plasma bolts, live 3x scope | **hold to charge, let go**: the Nova Ball (5 cells) | 60 cells |
| 7 | **Titan** | a Nova (5 cells) | **hold to charge, let go**: the Hyper Nova (40 cells) | 160 cells |
| 0 | **Frag** | the set's own hand grenade ([below](#the-grenade)) | - | 8 (16 with a backpack) |

- **The Chaingun's spots** (and the Chaingunner's drop) give the Rotary Cannon or the Maschine Rifle, half the time each
  (`heavy.zs` RSQWS_ChaingunSpot).
- **One shot per pull** on the Riot Gun and the Coach Gun: a held trigger never fires again (`gun.zs` semiHeld).
- **An empty gun** starts its reload on a trigger pull if you have rounds. Otherwise it clicks.
- **No recoil and no screen kick.** WoS's view kick moved your head in VR, so it is gone.
- The guns wear BD22 VR Reloaded's meshes and hands (`zscript/rsq/alias.zs`); the 1911 is the BrutalWolf 1911.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="reloading"></a><img src="../../design/readme_art/heads/wos_reloaded/reloading.gif" alt="Reloading" height="44">

**By hand, in VR** (VR Reloading, on). BD22 VR Reloaded's own reload, the same moves for each kind of gun
(`zscript/rsr/`):

| How | Guns |
|---|---|
| **Magazine:** drop it, take a new one with the off hand, push it home; rack it if you ran dry | Beretta, 1911, MP40, Maschine Rifle, Saturn V, Nova Rifle, Titan |
| **Ammo box:** a new belt box over the off hand | Rotary Cannon |
| **Pump:** shells into the tube one at a time (or through the side port), then pump | Riot Gun |
| **Break-open:** open it, shells in, snap it shut | Coach Gun |
| **Underbarrel:** off trigger unlatches, slide the tube open, a round in, pull it shut | Maschine Rifle's launcher |

- **The off trigger takes hold of ammo** (Grab Ammo With). **A new magazine comes from anywhere near the gun**, or low
  by the belt, or only from RSQ Tactical Rig's pouch (Magazine From).
- **A dropped magazine's rounds go back to your reserve.** The count shows 0, or 1 with a round chambered.
- **The Reload Gesture** (Point Down, Shoot): point the gun down, past 60 degrees below where you look, and pull its
  trigger. That gun reloads instead of firing. It works with one gun or two. The angle is measured against your view,
  so a gun pointed down while you look down at it is still "on screen" (Point Down Angle, Test and Debug, lowers it).
  The old wrist flick is the other choice.
- **The Reload button** reloads each hand that holds a gun, in one press, whatever the pose.
- **A shot fired down at your feet never hits you.**
- **Out of VR, or with VR Reloading off,** each gun runs its own WoS reload on the reload button.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="in-vr"></a><img src="../../design/readme_art/heads/wos_reloaded/in-vr.gif" alt="In VR" height="44">

- **Two hands on a gun** (off hand near it) steadies it. With Two-Hand Shotguns on, it tightens the pellets too.
- **Charged shots** (Nova Ball, Hyper Nova): hold alt fire. A glow grows at the muzzle, a buzz rises, the hand rumbles
  harder. A beep and one hard pulse say it is full. Let go to fire. Let go early and nothing is fired or spent. The
  shot needs its full cells; with fewer, the gun reloads or clicks.
- **Butt strike:** both hands on a long gun (Maschine Rifle, MP40, Riot Gun, Coach Gun), drive the stock forward. It
  hits with a kick's damage, then rests a moment.
- **Rotary Cannon, spun by hand:** put the off hand on the barrels and hold its trigger, or swipe past them. The
  barrels turn, and the next trigger pull fires at once with no spin-up.
- **Punches:** jab, hook and uppercut with either free fist. An uppercut flips a barrel. **Pistol whip** with a pistol.
- **Lift a door** with your palm on it: with RSQ Melee loaded (the door lift is Melee's).
- **Quick Kick** on its key, any time a gun is up, even mid-reload. Ground kick, or air kick when you jump.
- **Dual wield:** the **Dual Wield** key, or BD22's Dual button (+user3), puts the held gun's second copy in the off
  hand, or gives the hand back. Beretta, 1911, MP40 and Maschine Rifle are on; Nova Rifle, Riot Gun and Coach Gun can
  be switched on (Dual Wield page). When the main hand switches away, the second copy is put away by itself.

<a name="the-grenade"></a>**The grenade** is the set's own (`zscript/wosb/`, the Frag only): pull the pin with the
other hand or your teeth, cook it, throw it with your arm. You start with 3 and carry up to 8 (16 with a backpack). Maps get a few extra
grenades scattered beside their items. Shoot a thrown grenade and it goes off. Its blast is RSQ Grenade's: flames,
embers, shrapnel, smoke columns and a flare. With RSQ_Grenade.pk3 loaded, this one stands down for it.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="options"></a><img src="../../design/readme_art/heads/wos_reloaded/options.gif" alt="Options" height="44">

**Options > Weapons of Saturn VR** (`MENUDEF.rsq`; defaults from `CVARINFO.rsq` and `CVARINFO.wosbgn`). BD22 VR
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
| | Shotgun Side Port | On | the Riot Gun also loads through its ejection port |
| | Dual Reload Gesture | On | with a gun in each hand, the gesture reloads that gun |
| Combat | True Bullets | On | rounds you can see fly; Off is WoS's hitscan |
| | Ballistics | Low | Stock (WoS's own look and sound), Low or Max |
| | VR Punching | On | fists land hits |
| | Instant Switch | On | no lower and raise on a switch |
| Weapons | Pistol Semi Auto | Off | one shot per pull |
| | Shotgun Slug | On | the Riot Gun's alt fire |
| | Rocket Lock-On | On | the Saturn V's alt fire |
| | Rifle Grenade Ammo | Grenades | RSQ Grenade's grenades when that mod is loaded, else rockets |
| | Nova Rifle Scope | 3x | or a Dot |
| | Butt Strike | On | |
| | Pump Spread | Stock | or Enhanced (tighter, same pellets) |
| Bullets | Two-Hand Shotguns | Off | steadying tightens pellets |
| | Two-Hand Grip | (QuestZDoom's) | the engine's own switch |
| Grenades | VR Throwing, Quick Grenade, Pin With Teeth, Shoot Grenades | On | |
| | Slow Motion Only, Slow Motion Boost | Off | shown only with RSQ SlowMo loaded |
| Casings | Casing Models | On | 3D casings |

Sub-pages: **Dual Wield** (Start With Both Guns, and which guns pair up), **Voxels** (weapon and ammo pickups as voxels,
both on) and **Test and Debug** (Reload Assist, Point Down Angle, True Bullet Speed, Two-Hand Spread, the grenade's
reach sliders, Casing Size, and two debug switches).

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="keys"></a><img src="../../design/readme_art/heads/wos_reloaded/keys.gif" alt="Keys" height="44">

**Options > Customize Controls** (`KEYCONF.rsq`, `KEYCONF.wosbgn`):

- **Weapons of Saturn VR:** Quick Kick, Dual Wield.
- **Grenade:** Quick Grenade (throws one without drawing it).
- BD22's Dual button (+user3) works as the Dual Wield key.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="with-the-rsq-series"></a><img src="../../design/readme_art/heads/wos_reloaded/with-the-rsq-series.gif" alt="With the RSQ series" height="44">

All optional. Each is found by name at run time; without it nothing happens and nothing breaks.

| Mod | What changes |
|---|---|
| RSQ Melee | lifts doors by hand (the set has no door lift of its own); its punches replace the set's (the Knuckles are a Fist, so Melee punches with them) |
| RSQ Grenade | its grenade replaces the set's Frag, and can feed the Maschine Rifle's launcher |
| RSQ Distance Grab | it pulls the set's ammo pickups |
| RSQ Tactical Rig | holstered guns on your body; its pouch can be the only magazine source |
| RSQ Gun Cards | the wrist card reads the set's guns and grenades; Weapon Condition widens the spread |
| RSQ Wheel | knows the set's guns and reads their magazines |
| RSQ Score | the set's guns score by class (the Coach Gun plays as the SSG, the Titan as the BFG) |
| RSQ Visual Rewards | damage numbers name the set's guns |
| RSQ Laser Sight | a beam from each gun's muzzle |
| RSQ SlowMo | the grenade's slow-motion rows |
| RSQ Gun Bonsai VR | its HUD replaces the set's ammo and health row |

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="status"></a><img src="../../design/readme_art/heads/wos_reloaded/status.gif" alt="Status" height="44">

Version 1.0.1, built 2026-12-05. `tools/suite.py` and `tools/suite09.py` passed on the QuestZDoom 17.3 Linux rig
(`HANDOFF.md`). **Rig only: not headset-confirmed.** Open items are in [`../NEXT.md`](../NEXT.md).

Build it yourself: `python3 tools/build.py`, `python3 tools/compile_check.py out/tree`, `python3 tools/suite.py`,
then `python3 tools/build.py --pk3`. The build refuses a pk3 without a passing suite.

<p align="right"><a href="#contents">contents &uarr;</a></p>

<p align="center"><img src="../../design/readme_art/mods/wos_reloaded_divider.png" alt=""></p>

<a name="credits"></a><img src="../../design/readme_art/heads/wos_reloaded/credits.gif" alt="Credits" height="44">

- **Weapons of Saturn** by Lippeth, and everyone in [`CREDITS.txt`](CREDITS.txt).
- **BD22 VR Reloaded** (presidentkoopa): the VR systems, the gun meshes, the hands, the reloads.
- **The 1911:** RS ModelSwapper's BrutalWolf card. **Pickups:** Voxels of Saturn and the BD22 voxel pack.
- **Sounds:** Brutal Wolfenstein's (ZioMcCall; Walther P38, Colt 1911, MP40, StG 44) and Led's Generic Weapon Mod's
  (shotguns, minigun, rocket launcher, plasma rifle, BFG, chainsaw).
- **ijon's Dakka:** code in the bullet effects ([`LICENSE_Dakka_WTFPL.txt`](LICENSE_Dakka_WTFPL.txt)).
- Coded by agentic Claude, directed by presidentkoopa.

<p align="right"><a href="#contents">contents &uarr;</a></p>
