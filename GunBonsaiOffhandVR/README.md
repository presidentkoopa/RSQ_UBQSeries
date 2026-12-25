<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_title.gif" alt="RSQ Gun Bonsai VR"></p>

# RSQ Gun Bonsai VR

Your guns get better the more you use them. In Gun Bonsai each gun earns XP for the damage it does, and every level gives you a choice of upgrades.

This makes it work with a gun in each hand. Each has its own level, its own bar and its own upgrades, and only the gun that did the damage gets paid.

**[Download RSQ_GunBonsaiVR.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_GunBonsaiVR.pk3)**. [Gun Bonsai](https://github.com/ToxicFrog/doom-mods) 0.10.6 is **already inside**. Do not load a Gun Bonsai pk3 beside it: the game stops.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [Limits](#limits)
7. [Fixes to Gun Bonsai](#fixes-to-gun-bonsai)
8. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/overview.gif" alt="Overview" height="44">

An addon for Gun Bonsai (ToxicFrog's mod, where each weapon earns XP, levels up and picks upgrades). It makes Gun Bonsai work with a weapon in each hand: each hand's weapon has its own level, its own XP gauge on the HUD, and is paid XP only for the damage it did. It also draws Gun Bonsai's status screen and level-up choices as its own screens, adds an ammo and health row, and shows LegenDoom weapon powers in the same style. It has no upgrades of its own: every upgrade offered is Gun Bonsai's.

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/how-to-play.gif" alt="How to play" height="44">

"Main hand" and "off hand" are the engine's two weapon hands. "The info key" is whatever you have bound to Gun Bonsai's own command `bonsai-show-info`; that key comes from Gun Bonsai, this pk3 adds no key of its own to the Controls menu. On the two screens "menu up / down / left / right", "menu select" and "menu back" are the engine's menu keys, whatever your controller or keyboard sends for them; the code reads no controller button, grip, trigger or hand move directly.

| Do this | What happens | Needs |
|---|---|---|
| Hold a weapon in a hand | A gauge for that hand is drawn at the top of the view, the main hand's on the right, the off hand's on the left: the weapon's name, its level and XP, its XP bar, your player level and player XP bar. An empty hand has no gauge. The gauge's frame and bars cycle through colours all the time and the bars and text pulse in brightness | Dual HUD: On (default); Main HUD Colour Cycle and Off HUD Colour Cycle: On (default); GBOVR Menus and HUD: On (default) for the pulse |
| Hurt a monster with a weapon | That weapon gets XP: the damage times Gun Bonsai's damage-to-XP setting, times (log10 of the monster's starting health, minus 1) when that health is over 100. Damage past zero health pays nothing. Hurting yourself, a friendly monster or a thing that is no monster pays nothing | |
| Play with RSQ Companion's marine beside you (His Guns Level on, His Kills Are Yours on) | Each gun of his has a record of its own here, beside your two hands': what he hits pays his gun, not yours, by the same rule and at the same prices. A level of his waits for you ("The marine's Shotgun"): the info key opens his cards after your own hands'. His bare hands (fists, boots, gun butt, blade, whip) have a record too, and it takes Cleave, Sweep, Shield, Swiftness and Dark Harvest, which reach from him, guard him and heal him. Beam, which Gun Bonsai's author switched off, is there for his guns only and goes from his gun. He is not offered what works on your own body or ammo. His levels pay you no player XP unless Levels Count For You is on. His own status screen: Use on him twice; RESPEC is the row under a gun's upgrades | RSQ Companion |
| Fire a bullet weapon from one hand | Every hit of that shot pays the weapon in the hand that fired it, even while the other hand fires in the same tic | |
| Fire a rocket or another projectile | The shot is tied to a weapon as it appears: the hand nearer to it (up to 3 points), the hand pointing its way (up to 2), the hand whose weapon is in its fire frames (2.5), the hand whose trigger is down (0.5); the higher total wins. Its blast and anything it spawns pay the same weapon | |
| Hit with a weapon that deals the blow itself, such as a saber cut | That weapon is paid, whichever hand holds it, and even if it is in neither hand | |
| Burn or poison a monster with Gun Bonsai's elemental upgrades from two weapons | Each tick of it pays both weapons, split by how much each one put on | |
| Switch the weapon in a hand | That hand's gauge follows. The upgrades of the weapon that left stop and the new weapon's start. A weapon held for the first time gets a new record at level 0 | |
| Take a hit | Your player upgrades and the upgrades on both hands' weapons all get to change the damage | |
| Fill a weapon's XP bar | A level waits for that weapon: Gun Bonsai's level-up flash and sound (when its settings have them) and its "level up ready" message. Nothing is chosen yet. If Gun Bonsai's "choices per gun level" is 0 or 1 the upgrade is chosen for you at once | |
| Press the info key while a weapon's level waits | That weapon's level-up screen opens: the weapon's name as the title and up to four cards, each one upgrade Gun Bonsai offers, with its description and NEW or the level it would go to. The main hand's weapon is served first, then the off hand's | GBOVR Menus and HUD: On (default) |
| On a level-up screen, menu left or up, menu right or down | The highlight moves to the card before or after, wrapping round. Page up and page down move it four cards | |
| On a level-up screen, menu select | The highlighted card is taken: the weapon gains the level and that upgrade, the next level costs more, and you gain 1 player XP. The screen closes | |
| On a level-up screen, press 1, 2, 3 or 4 on a keyboard | The card with that number on the page shown is taken | |
| On a level-up screen, menu back | The level is put off, free: the screen closes, nothing is lost, and the level waits ("level up ready") until the info key opens it again | |
| Gain enough player XP (Gun Bonsai's "gun levels per player level") | A player level waits: a longer flash, the sound and a message. With Gun Bonsai's "choices per player level" at 0 or 1 the upgrade is chosen for you | |
| Press the info key while a player level waits and no weapon level does | The player level-up screen opens, titled LEVEL and the number, with cards from Gun Bonsai's player upgrades. It is worked the same way | GBOVR Menus and HUD: On (default) |
| Clear a map: its kills and secrets (Map Clear Bonus's goals) | STAGE CLEAR: the gun that earned the most XP on the map (else the main hand's) is paid up to its next level, and that level waits as any other. Once a map, never again on a revisit. Your "win" sound, and a gold chip low in the view | RSQ Visual Rewards for the chip (else a line on screen) |
| Respec (GBOVR's menu: main-hand gun, off-hand gun, player) | After a Yes: the upgrades come off and the levels come back to choose again (the info key). A gun's respec makes no player level: the player XP its levels already paid is taken from the next ones. LegenDoom effects already given are not given again | |
| Max Health (a player upgrade, 5 levels) | +10 max health a level; BD22's medikits and stimpacks heal up to it | |
| Leave Expanded Gun Bonsai on (GBOVR's page; on by default) | Everything in the rows below marked Expanded Gun Bonsai: player XP without a gun, Boss-win gun levels (a Big Boss: both guns and 2 player levels), the flatter level cost (4000 + 2000 for each level a gun has, in place of 4000 x the level), Map Clear without its secrets goal, the kiosk's helmet, Overcharge, and the series' player upgrades. Off (the default), none of it happens, and no other RSQ mod behaves differently | Expanded Gun Bonsai: On (default) |
| Adrenal (a player upgrade, 5 levels) | Every kill adds 6 a level to RSQ SlowMo's adrenaline meter, and the wrist burst costs 5 less a level (never under 10). Offered only with SlowMo's adrenaline on | RSQ SlowMo; Expanded Gun Bonsai |
| Battery (a player upgrade, 5 levels) | The flashlight's battery gains 1% a level every 5 s, the light on or off | RSQ Flash and Flare; Expanded Gun Bonsai |
| Armorer (a player upgrade, 5 levels) | The guns in your hands mend 2 condition a level every 20 s. Offered only with Weapon Condition on | RSQ Gun Cards; Expanded Gun Bonsai |
| Steady Eye (a player upgrade, 5 levels) | +4 in 100 crit chance a level, and +4 to the most Crit Boost raises it to (60% at level 5) | RSQ Score; Expanded Gun Bonsai |
| Regular Customer (a player upgrade, 3 levels; it was Prospector) | The Boss kiosk treats you better. Level 1: one more gun on offer. 2: LUCKY takes 300 gold in place of a Score life. 3: a second purchase at twice the price | RSQ Miniboss and RSQ Score; Expanded Gun Bonsai |
| Hard Hitter (a player upgrade, 5 levels; it was Heavy Hands, the name of an RSQ Melee move) | Your Melee damage (punches, kicks, RSQ Melee's blows) +25% a level | RSQ Melee; Expanded Gun Bonsai |
| Hang Time (a player upgrade, 5 levels) | Each grapple kick's slow motion lasts 0.2 s longer a level | RSQ Grapple and RSQ SlowMo; Expanded Gun Bonsai |
| Grenade Belt (a player upgrade, 5 levels) | +2 grenades carried a level, and a grenade for every Boss you beat | RSQ Grenade; Expanded Gun Bonsai |
| Long Arm (a player upgrade, 5 levels) | RSQ Distance Grab's reach +15% a level | RSQ Distance Grab; Expanded Gun Bonsai |
| Ammo Belt (a player upgrade, 5 levels; no longer offered, one already taken keeps working) | Every reserve ammo cap +20% a level (a backpack's caps too). Magazines stay the same. Switched off, the caps go back and ammo over them is lost | Expanded Gun Bonsai |
| Kick, quick grenade, throw or grapple a monster | Its XP goes to you, not a gun, and is priced like one more gun's levels: the first player XP costs 4000, each one after 2000 more. Before, a quick grenade's and a kick's XP went nowhere | Expanded Gun Bonsai; Player XP Without a Gun: On (default) |
| On STATUS, switch an upgrade off or tune it down | OVERCHARGE: those levels go to the gun's other upgrades that are on and at full level, +1 each a banked level, up to Overcharge (3). Each shows its level and a cyan +N; the panel says +N OVERCHARGE. The player's upgrades work the same way. Rapid Fire, Homing Shots and the few-level upgrades stop at their own top | Expanded Gun Bonsai; Overcharge: 3 (default; 0 off) |
| Win a Boss fight with RSQ Miniboss | A Boss: +1 level on the gun that earned the most XP this map, shown as +1 LEVEL and the gun's name. A Big Boss: +1 level on the gun in each hand, and +2 player levels to choose, on the BIG BOSS DEFEATED! banner | RSQ Miniboss; Expanded Gun Bonsai |
| Take the helmet at a Boss kiosk | +1 player level to choose, free; that kiosk sells no legendary. LEVEL UP! and +1 PLAYER LEVEL on the big screen, CHOOSE IT: THE INFO KEY low | RSQ Miniboss; Expanded Gun Bonsai |
| Pick Quit Game, then Yes | The arcade pack's denied sound, whole, both times (the engine's quit noise is replaced) | |
| Homing Shots with Brutal Doom or XMVE | A homing shot passes over the dying bodies (BD's falling corpses) and goes for a live monster | |
| Bandoliers | Not offered when Brutal Doom 22 is loaded (it breaks BD's ammo counters) | Brutal Doom 22 |
| Press the info key with no level waiting | The STATUS screen opens. Left: PLAYER STATUS with your level, XP and your upgrades. Middle: a card for each hand's weapon with its picture, name, LV and XP. Right: each weapon's WEAPON STATUS, the list of its upgrades. Bottom: DESCRIPTION. The cursor starts on the main hand's weapon the first time and, with a weapon in each hand, on the other hand's weapon each time after | GBOVR Menus and HUD: On (default); a weapon in at least one hand |
| On the STATUS screen, menu up or down | The cursor walks every row and wraps: the main hand's weapon, its upgrades, the off hand's weapon, its upgrades, then your player upgrades. DESCRIPTION shows the upgrade's text and numbers, or the weapon's name and class | |
| On the STATUS screen with the cursor on a weapon, menu right or menu select | The cursor jumps to that weapon's first upgrade. Menu left jumps to your first player upgrade. With no upgrades there, nothing | |
| On the STATUS screen with the cursor on an upgrade, menu select | That upgrade is switched off, or back on. An upgrade that is off is grey and marked [OFF] | |
| On the STATUS screen with the cursor on an upgrade, menu left or right | The level that upgrade works at goes down or up by one, never under 1 and never over its top level. Shown as level/top. Nothing if the upgrade is off | |
| On the STATUS screen, press the info key again on a keyboard (a letter or digit key) | The cursor jumps to the other hand's weapon. With one weapon, the screen closes | |
| Look at the bottom of the view | Each hand's ammo on that hand's side (the reserve, and the magazine too when the weapon has two ammo pools), Doom's face in the middle, health to its left and armour to its right | GBOVR Menus and HUD: On (default); Ammo and Health Row: On (default) |
| Pick up a LegenDoom weapon power | A card shows for about 3 seconds (105 tics) under the gauges: the power's name flashing between two looks every 10 tics, its rarity and the gun it is on, LegenDoom's description and icon. LegenDoom's own pickup screen is taken off while the card is up. The card then folds, in 14 tics, into the row under that gun's gauge | LegenDoom; LegenDoom Card: On (default) |
| Hold a gun that carries a LegenDoom power | A row under that hand's gauge: the power's icon and name in its rarity colour. While the power's timed buff runs, a line under the name drains, and Murderous shows X3. The STATUS screen shows the same power as LEGENDARY POWER under that weapon's upgrades | LegenDoom; LegenDoom Gauge Row: On (default) |
| Kill with something no weapon owns: an object thrown with RSQ Distance Grab or the blast it set off, or a thrown gun that has no record | The XP goes to a player pool. Every time the pool reaches the XP per Level (2000) you gain 1 player XP | RSQ Distance Grab, or RSQ Tactical Rig for the thrown gun |
| Throw a gun you have held at a monster (RSQ Tactical Rig) | The hit pays that gun's own record | RSQ Tactical Rig |
| Hurt a monster with the Force (RSQ Saber) | The Force hand's record is paid; without a Force hand, the main saber's. The Force hand is never picked by the hand guess above | RSQ Saber |
| Hold Brutal Doom 22 VR's axe in either hand, or both | Both hands' axes are one record: one level, one XP, one set of upgrades. It is kept when every axe is thrown | BD22 VR Reloaded |
| Score points while Gun Bonsai's score-to-XP factor is above 0 | The rise in score becomes XP, shared among the kills of the last 2 seconds by each victim's starting health; each share goes to the weapon that made that kill, a throw's share to the player pool | Gun Bonsai's score-to-XP factor above 0 (Gun Bonsai's own option) |
| Type `bonsai-hands` in the console | Prints each hand's weapon, level, XP and upgrade count, and how often the mod knew or guessed which weapon to pay. It has no key and no menu row | |
| Hold weapons with Dual HUD off | One gauge at Gun Bonsai's own HUD position, for the main hand's weapon; for the other hand's when the main hand is empty | Dual HUD: Off (default On); Single HUD Follows: Main Hand (default) |
| The same, with Single HUD Follows changed | The one gauge shows the off hand's weapon, or the weapon of the hand that last earned XP | Dual HUD: Off (default On); Single HUD Follows: Off Hand or Last XP (default Main Hand) |
| Press the info key with GBOVR Menus and HUD off | Gun Bonsai's own list menus open in place of this mod's screens. Its status menu shows one hand's weapon, says Mainhand or Offhand and "press again for other hand"; each press of the info key from play steps to the other hand. No ammo and health row is drawn and the bars do not pulse | GBOVR Menus and HUD: Off (default On) |
| Hold a weapon with that hand's Colour Cycle off | That hand's gauge keeps Gun Bonsai's own colours, and cycles only while a level waits | Main HUD Colour Cycle or Off HUD Colour Cycle: Off (default On) |
| Fill a weapon's or the player's XP bar (a level waits) | That hand's gauge cycles its colours twice as fast until the level is taken, Colour Cycle on or off | |
| Pick up a LegenDoom power with LegenDoom Card off | LegenDoom's own pickup screen shows; no card | LegenDoom Card: Off (default On) |
| Hold a LegenDoom gun with LegenDoom Gauge Row off | No row under the gauge | LegenDoom Gauge Row: Off (default On) |
| Play left-handed | The two gauges swap sides (the main hand's on the left) and so do the ammo counters | QuestZDoom's own left-handed control scheme |

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Gun Bonsai VR

| Option | Default | What it does |
|---|---|---|
| **Levels** | | |
| XP per Level | 4000 (100 to 10000) | XP every gun needs for its first level, fists and pistol too. Each level after costs more. |
| Gun Levels per Player Level | 3 (1 to 20) | Gun levels you earn before a player level comes. |
| Map Clear Bonus | On | Clear a map's kills and secrets and the gun that carried you gets a free level. Goals are on More Settings. |
| Starting Player Levels | 0 (0 to 10) | Player levels waiting at the start of a new game, chosen one at a time with the info key. |
| **Expanded Gun Bonsai** | | |
| Expanded Gun Bonsai | On | Gun Bonsai VR's own extras: player upgrades that improve other RSQ mods, player levels from kicks and quick grenades, levels for a won fight, the kiosk's helmet and Overcharge. Off: plain Gun Bonsai with two hands. |
| Player XP Without a Gun | On | Kicks, quick grenades, throws and the grapple earn player XP, priced like one more gun's levels. Needs Expanded Gun Bonsai. |
| Scale Costs to the Map Set | On | Level costs follow the maps you loaded: RSQ Miniboss counts the monsters and minibosses of the whole run against Doom II's. A short run's levels cost less and a long run's more, so every run ends on about the same gun levels. Off: sized for Doom II. Needs RSQ Miniboss. |
| Risen Monster XP % | 25 (0 to 100) | The share of its XP a monster pays after it was raised from the dead (an Arch-vile's raise, an Abyss monster's second life). 100: a raised body pays in full again. |
| Level Cost Step | 2000 (0 to 6000) | A gun's level costs XP per Level plus this much for each level it already has, in place of XP per Level times the level. 0: the steeper climb. |
| Overcharge | 3 (0 to 5) | Switch an upgrade off or tune it down on STATUS and the gun's other upgrades gain that many levels, up to this. 0 is off. Needs Expanded Gun Bonsai. |
| **Respec** | | |
| Respec Main-Hand Gun | (button) | Takes the main-hand gun's upgrades off and gives its levels back to choose again. Asks first. |
| Respec Off-Hand Gun | (button) | Takes the off-hand gun's upgrades off and gives its levels back to choose again. Asks first. |
| Respec Player | (button) | Takes every player upgrade off and gives the player levels back to choose again. Asks first. |
| No Respec on a Route | On | The three Respec buttons do nothing on an arcade route. There, the gun kiosk in the break room swaps one upgrade at a time for gold. Needs RSQ Arcade Systems. |
| **HUD** | | |
| Ammo and Health Row | On | Ammo for each hand, Doom's face, health and armor along the bottom. |
| Row Size | 1.5 (0.5 to 2) | How big the ammo and health row is. |
| Dual HUD | On | An XP gauge for each hand's gun. Off: one gauge. |
| More Settings | (page) | HUD position and color tuning. |
| Reset All | (button) | Puts every RSQ Gun Bonsai VR setting back to its default. Asks first. |

<details><summary>RSQ Gun Bonsai VR: More Settings (22 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Map Clear Bonus** | | |
| Clear: Kills | 90 (0 to 100) | Kills needed for a map clear, as a percent of the map's monsters. 0: not needed. |
| Clear: Secrets | 100 (0 to 100) | Secrets needed for a map clear, as a percent of the map's secrets. 0: not needed. |
| Clear: Items | 0 (0 to 100) | Items needed for a map clear, as a percent of the map's items. 0: not needed. |
| **Basics** | | |
| GBOVR Menus and HUD | On | The new status screens, bottom row and breathing XP bars; off uses Gun Bonsai's own. |
| Single HUD Follows | Main Hand | With Dual HUD off, which hand the single HUD follows: main, off, or the last to earn XP. |
| Main HUD Color Cycle | On | The main hand's HUD cycles its colors. |
| Off HUD Color Cycle | On | The off hand's HUD cycles its colors. |
| **LegenDoom** | | |
| LegenDoom Card | On | LegenDoom's pickup card in this HUD's style; off brings LegenDoom's own back. |
| LegenDoom Gauge Row | On | LegenDoom's gauge row in this HUD's style; off brings LegenDoom's own back. |
| HUD Inset | 0.04 (0 to 0.25) | How far the HUD sits in from the edge of the view. |
| **HUD Position** | | |
| Main HUD Across | 0.99 (0 to 1) | Where the main hand's HUD sits across the view (Dual HUD only). |
| Main HUD Down | 0.02 (0 to 1) | Where the main hand's HUD sits down the view (Dual HUD only). |
| Main HUD Mirror | Both | Mirrors the main hand's HUD horizontally, vertically or both. |
| Off HUD Across | 0.01 (0 to 1) | Where the off hand's HUD sits across the view (Dual HUD only). |
| Off HUD Down | 0.02 (0 to 1) | Where the off hand's HUD sits down the view (Dual HUD only). |
| Off HUD Mirror | Vertical | Mirrors the off hand's HUD horizontally, vertically or both. |
| **HUD Color Cycle** | | |
| Main Cycle Speed | 1 (0 to 3) | How fast the main HUD's colors cycle (also the level-up cycle). |
| Main Cycle Spread | 1 (0 to 3) | How widely the main HUD's colors spread across it. |
| Main Cycle Intensity | 1 (0 to 2) | How strong the main HUD's color cycle is. |
| Off Cycle Speed | 1 (0 to 3) | How fast the off HUD's colors cycle (also the level-up cycle). |
| Off Cycle Spread | 1 (0 to 3) | How widely the off HUD's colors spread across it. |
| Off Cycle Intensity | 1 (0 to 2) | How strong the off HUD's color cycle is. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| Gun Bonsai (ToxicFrog) | **Inside this pk3 since 2026-12-22** (Gun Bonsai 0.10.6, whole, with its licence as `COPYING.GunBonsai.md`): do NOT load a Gun Bonsai pk3 beside it. Twenty of its files are replaced by this pk3's copies at the same paths (the event handler, the HUD, the per-player stats, the weapon record and its type guess, the debug commands, the status menu, the burn base class, Juggler and Rapid Fire; and, for bug fixes, its utilities, the upgrade bag, HE Shots, Explosive Death, Submunitions, Lightning, ECM, Decoy Flares, Aggressive Defence and the leech upgrades). Its three menus `GunBonsaiStatusDisplay`, `GunBonsaiWeaponLevelUpMenu` and `GunBonsaiPlayerLevelUpMenu` are pointed at this mod's screens. A link to this mod's options is added at the foot of Gun Bonsai's own options page. Gun Bonsai's own upgrades, costs and settings are unchanged apart from the fixes below; Juggler and Rapid Fire work on the off hand's weapon too |
| This mod's service `RSQ_MeleeUpgradeService` | Answers, to any mod that asks by name: `loaded` 0 always; `present` 1; `level`, `plevel`, `unlocked`, `punlocked` 0 always; `weapon.level` and `weapon.xp` (a weapon's level, and its XP in thousandths of the next level; -1 with no record); `claim` (an actor whose master is a weapon is paid to that weapon); `credit.push` and `credit.pop` (damage by the player's own body between the two is paid to that weapon); `stagger` (a monster held in its pain frames, at most 350 tics); `freeze` (frozen at most 700 tics; a boss slowed instead; with a number over 1 the next hit of 20 or more does that many times its damage); `knockdown` (down for a count of at most 10, not a boss); `whip.mark` (that player's next hit on the monster within 70 tics is multiplied); `is.melee` (whether Gun Bonsai counts a weapon class the player has used as melee); `kr.luckyfx`; text `kr.lucky`; number `force.start` (0) and `upgrade.num` (0). `ram` and `head.mps` are not answered |
| This mod's service `RSQGB_Service` | Answers for a weapon, or for a player and a hand: `loaded` 1, `level`, `xp`, `xp.next`, `xp.permille`, `count` (how many upgrades), `hand` (0 main, 1 off, -1 neither), `player.level`; text `upgrades` (each as Name:level:max:Class:on:Colour, joined by a bar) and `name`. -1 or empty text when the weapon has no record |
| This mod's service `RSQ_HudService` | Answers `gauges.top` and `gauges.bottom`: where the hand gauges begin and end, in thousandths of the screen's height; -1 while no gauge is drawn |
| This mod's service `RSQTHP_MarkerGBVR` | Answers `stunned` 1 for a monster this mod is holding staggered or down |
| RSQ Saber, RSQ Melee, RSQ Whip, RSQ ShieldSaw | Their melee weapons (the sabers, the gloves, the whip, the ShieldSaw) are declared MELEE to Gun Bonsai (this pk3's BONSAIRC, each only when its mod is loaded), so they level at Gun Bonsai's melee price |
| RSQ Melee | Its gloves' helper actors are paid to the glove (`claim`). Its staggers are done by this mod (`stagger`). It asks `is.melee`. It asks `loaded`, gets 0, and so plays every move from its own menu rows; none of its rows is locked. The STATUS screen uses its glove icons for a glove or bare fist with no picture |
| RSQ Saber | Force damage is paid as in How to play (found by the names `UBQS_Force`, `UBQS_ForceHand`, `UBQS_Saber`). It asks `loaded`, gets 0, and plays as without this mod |
| RSQ ShieldSaw | Its bash, grind and rev block are paid to the ShieldSaw (`credit.push`, `credit.pop`) and its returned bullet too (`claim`). It asks nothing else |
| RSQ Whip | Its damage is paid to the whip (`credit.push`, `credit.pop`). The STATUS screen has a picture for the whip |
| RSQ Grenade | Thrown grenades, bomblets and type blasts are paid to the grenade weapon (`claim`). It asks nothing else: every grenade type is owned and its own freeze and stagger are used |
| RSQ Distance Grab | A thrown object's hit within 105 tics of leaving the hand, and the blast of anything a throw set off, pay the player pool and no weapon (`RSQDG_ThrowService`: `throw.by`, `throw.blast`, `throw.age`) |
| RSQ Tactical Rig | A thrown gun (a weapon nobody owns) pays its own record, or the player pool when it has none. Its Gun Toss, Boomerang Gun, Smoker and Chain Smoker read 0 |
| RSQ Grapple | This mod asks `RSQGR_Service` for `hook.dealing` to send the hook's damage to the player pool. The Grapple does not answer that request, so its kick is paid by the ordinary rules above |
| RSQ Score | Asks `RSQ_HudService` to put its line between or under the gauges. This mod reads its score, progress, lives and rewards every frame and draws none of them. A `rs_score_hide` saved by an older build of this mod is put back once |
| RSQ VisualRewards | Hears Gun Bonsai's `bonsai-level-up` (this mod's copies send it) for its LEVEL UP words; asks `RSQGB_Service` for a hand's level and the weapon's name; asks `RSQTHP_MarkerGBVR`. Its Kill Rewards ask `plevel` and `level` and get 0. The LegenDoom card's title uses its QVW letters; without them, Doom's small font |
| RSQ Wheel | Reads a weapon's level, XP and upgrade list from `RSQGB_Service`; its watch card reads `weapon.level` and `weapon.xp`. The STATUS screen uses its whip and fist icons when a weapon has no picture |
| RSQ Gun Cards | Reads a weapon's level, XP and upgrade list from `RSQGB_Service` |
| RSQ Miniboss | Reads a hand's `level`, `xp` and `xp.next` from `RSQGB_Service`. A monster carrying its `RSQMB_Ward` counts as a boss for `freeze` and `knockdown` |
| RSQ Glow In The Dark | Reads `level`, `xp.permille` and `name` from `RSQGB_Service` for its level-up wave |
| RSQ SlowMo, RSQ LaserSight | They ask `loaded`, get 0, and play as without this mod. This mod's own calls to SlowMo (`RSQSM_Service` `active`, `adrenaline.add`, the `rsm_pulse` event) are in code nothing calls |
| LegenDoom, LegenDoom Lite | The card and the row (How to play). Powers are found as items named `LD<Slot>Effect_<Power>`; names, descriptions and icons are LegenDoom's. LegenDoom's pickup messages (ids 12300 to 12303) are removed while the card shows. The two LegenDoom rows on the menu are greyed without it |
| BD22 VR Reloaded | A shot fired as one of its rounds (`RSQ_PlayerRound`) is tied to the hand that pulled the trigger in that tic, and the round's hit pays that gun. Its axe is one record in both hands. Its LegenDoom mode names each gun's slot (`RSLDP_Service` `ld_prefix`). Its `rsq_hud_nohp` setting removes the health and armour numbers from the bottom row; the face stays |
| Brutal Doom | While the ammo and health row is drawn, its `bd_sbartype` is set to 5 so its own HUD draws nothing; the old value is put back when the row or GBOVR Menus and HUD is turned off. Its fist sprite is used as the bare fist's picture |

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/limits.gif" alt="Limits" height="44">

- This mod adds no upgrade. No file in the pk3 defines an upgrade class: every choice on a level-up screen is Gun Bonsai's own.
- No other mod's menu row is locked or unlocked by this mod. Its service answers `loaded` 0 and every upgrade level 0, whatever was learned in an older save.
- The pk3 INCLUDES Gun Bonsai 0.10.6 (since 2026-12-22; its files stand in this folder; `zscript.txt` is Gun Bonsai's, `zscript.zz-rsq` ours). Load it alone: a Gun Bonsai pk3 loaded as well defines every class twice and the game stops. A new Gun Bonsai release is taken in by replacing its files in this folder and building again (the ones we changed, in `ca.ancilla.bonsai/`, by hand).
- No controller button, grip, trigger, stick or hand move is read. Everything goes through the info key and the engine's menu keys.
- The number keys take only cards 1 to 4 of the page shown.
- With no weapon in either hand the STATUS screen shows both weapon cards empty; the player panel works as usual.
- Pressing the info key again while the STATUS screen is open only works from a keyboard key that is one letter or digit. Both weapons are on the screen anyway; use menu up and down.
- The gauges, the ammo and health row and the LegenDoom card and row are not drawn over any menu, on the automap, or with the HUD off (screen size above 11).
- Row Size sizes the ammo and health row only. The XP gauges follow Gun Bonsai's own HUD size.
- The position sliders move a gauge only with Dual HUD on; with it off the one gauge is placed by Gun Bonsai's own HUD settings.
- When a shot cannot be tied to a weapon and both hands hold one, the weapon is guessed. `bonsai-hands` counts how often.
- Up to 96 shots and blasts are remembered at once, each for at most a minute; when more are alive the oldest is forgotten and its hits are guessed.
- A new map or a loaded game forgets every shot in flight: its hits are guessed.
- Removing this pk3 while the ammo and health row is on leaves Brutal Doom's `bd_sbartype` at 5.
- LegenDoom's own buff list at the top of the view is not changed.

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="fixes-to-gun-bonsai"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/fixes-to-gun-bonsai.gif" alt="Fixes to Gun Bonsai" height="44">

- **Brutal Doom 22's head hitboxes.** BD22 hangs an invisible monster on each monster's head. Gun Bonsai took it for a
  monster: a head shot paid XP for the hitbox's damage, scaled as a 9999-hp monster, every upgrade fired on it (HE Shots
  exploded at the head, elements burned an invisible thing), and the damage the hitbox passes on to the monster was
  nobody's: a head-shot kill never counted. Now a hitbox hit only notes the gun, and the monster's damage that follows
  is credited to that gun (rig, a BD22 Baron hit in the head for 40: it lost 80; the gun was paid 119 XP for the
  hitbox before, 166 for the Baron's 80 now).
- **One monster, one kill.** A BD22 or XMVE monster's dying body (crawling, burning, slumped, a last stand) dies a
  second time; Explosive Death, Submunitions, the leeches and Revivification ran again on it (rig: a DyingImp set off
  Explosive Death before, nothing now). Its damage still pays XP.
- **HE Shots, Explosive Death and Submunitions** use the explosion as a PainType, not a DamageType (Gun Bonsai's own
  later fix for Brutal Doom).
- **Leveling an upgrade you tuned down** on the STATUS screen raises its cap (Gun Bonsai 0.10.7's fix); before, the level
  was lost.
- **Lightning** no longer aborts when a shocked monster is removed, nor when Revivification's upgrade is gone mid-revive.
- **Decoy Flares** pull the seekers inside its range (the range test was backwards).
- **Ammo Leech** no longer aborts when a replacement mod turns its drop into nothing. **Aggressive Defence** shoots
  down only hostile monsters' shots (it took BD22's flying blood and gibs and allies' shots too).
- **ECM, Decoy Flares and Aggressive Defence** search the blockmap around you, not every actor in the level each tic or
  hit; Cleave, Sweep, the elements' spread and the lightning arcs skip BD22's head hitboxes.

<p align="center"><img src="../design/readme_art/mods/gunbonsaioffhandvr_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/gunbonsaioffhandvr/credits.gif" alt="Credits" height="44">

The licence of Gun Bonsai, and of the files here that derive from it, is in **COPYING.md**.

- **Rebecca "ToxicFrog" Kelly:** Gun Bonsai (MIT). The twenty shadowed files are derived from Gun Bonsai 0.10.6 (the newer ones made with his zspp preprocessor, ported as `tools/zspp.py`), two with his own later fixes backported (0.10.7's upgrade cap, the HE upgrades' PainType);
  its licence is in COPYING.md. Gun Bonsai's HUD art (Sungraphica, CC-BY-4.0, with Craneo), item and effect sprites
  (Willibab), Freedoom sprites and sounds (GameSupplyGuy) stay in Gun Bonsai's pk3 and are drawn from there.
- **presidentkoopa:** this pack and its screens (from his mockups). The HUD Colour Cycle's tuning is from his earlier fork.
- **RSQ Melee's** bursts (kiddolink's "VFX Hit Impact", bought for this series) and sparks are played by name, not
  shipped here.
- **id Software / GZDoom:** a stock sound played by name (the ice break).
- **presidentkoopa:** the six arcade menu sounds (`sounds/rsqgb_*.ogg`, SNDINFO.rsq). select (three pitches): moving and
  tuning; win: picking a level-up's upgrade; confirm: turning an upgrade on or off; countdown: a level-up screen opens;
  denied: refusing a level, and No to the difficulty's "are you sure?"; insertcoin: each pick on the way into a game
  (main menu, game mode, episode, difficulty, Yes to the "are you sure?").
- **QuestZDoom** (Emawind and Team Beef): the engine and its two-hand weapon API.

Written from the code at commit 7bd62b727, 2026-11-27.
