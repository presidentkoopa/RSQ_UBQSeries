> **Branch `RS_ENGINESAW`, 2026-12-28: the ShieldSaw for RS_Engine.** It needs RS_Engine `uzdoom5` from `11fa6ea7` on (network revision 106) and stops at the start on QuestZDoom 17.3. `main` has the one for 17.3, unchanged.
> **New:** every shield, saw and disc model and their picture, forged in RS Forge2 with the same look; throws read by the engine (`VRThrow`, Quake VR's method); five faults mended. Built: `pk3/RS_ENGINESAW.pk3`. Load it instead of RSQ_ShieldSaw.pk3, never beside it or a pack with the avatar in it.
>
> | Was | Is now | Where (`[RS_ENGINE]`) |
> |---|---|---|
> | A ringed monster could be left out when another was hit on the way | Each is hit once | `disc.zs` Next |
> | A friend's shot across the plate was taken over | It stays his | `guard.zs` Friends |
> | The main gun's alt fire worked the saw | Only the off hand's own trigger does | `state.zs` OffTrigger |
> | The disc flew at 1.0 whatever the shield's size | As big as the shield | `state.zs` Throw |
> | After 12 seconds out it was gone | It comes home | `disc.zs` Tick |
>
> **Faster** (2026-12-28): the disc flies 1.3 times the series' throw (`disc.zs` FASTER); Disc Top Speed 44, Return Speed 29.
>
> **No sound?** The engine needs `soft_oal.dll` and `sndfile.dll` beside `qzdoom.exe`; its own build does not put them there. Both are in the QuestZDoom 17.3 folder.
>
> `tools/forge` makes the models (`F2=<RS_Forge2>`; `shield/weapon.py` shapes, `look.py` paint, `togame.py` into the game), `tools/enginetest` plays it all with pretend hands. **Never in a real headset yet.** About 40,000 triangles in the hand: too heavy for a Quest alone.

<p align="center"><img src="../design/readme_art/mods/shieldsaw_title.gif" alt="RSQ ShieldSaw"></p>

# RSQ ShieldSaw

> **2026-12-24: RSQ ShieldSaw has been merged into [RSQ Avatar](../Avatar/README.md).** The Avatar, with RSQ ShieldSaw and RSQ Melee in it, is being merged into RS Forge 2 next, so the weapon sets it makes come with all three inside.
> With such a set, do not load RSQ_ShieldSaw.pk3 beside it: it is already in there, and the game stops at the second one. RSQ_Avatar.pk3 has it in it too. Without the Avatar, this file still works on its own as before.

A round shield with a saw in its rim, held in your off hand. In the hand it blocks shots, bullets and claws and sends them back, bashes what you shove it into, and grinds what you hold it against while the saw runs. Thrown, it flies to the monsters you ringed, one after another, and comes home.

<a name="how-to-play"></a>
## How to play

"Off hand" is the hand that does not hold your gun; "main hand" is the one that does. "Primary fire" is a hand's trigger; "secondary fire" is its alt fire. "The ShieldSaw key" is the one key under Keys below. "Away" is not in a hand and not on your body.

| Do this | What happens | Needs |
|---|---|---|
| Press the ShieldSaw key with the shield away (no key is bound until you bind one) | The shield comes into the off hand with a sound and a buzz. Whatever that hand held steps aside | |
| Press the ShieldSaw key with the shield in the off hand | The shield goes away, and the off hand gets the weapon it held before the shield (with none: RSQ Saber's off blade or BD22 VR Reloaded's empty hand, when you carry one) | |
| Press the ShieldSaw key while the disc is out | The disc turns for home at once | |
| Hold off primary fire with the shield in the off hand, and point the shield at monsters | The saw revs, and a ring goes on the monster nearest the off hand's line, one every 3 tics, up to 5, each with a tick in the off hand. Within 25 degrees, 1200 units and in sight | Max Locks above 0 (default 5) |
| Let go of off primary fire | The rings stay for 5 seconds | Rings Kept (default 175 tics) |
| Hold off primary fire with the shield in hand | The saw revs: full speed after 21 tics, the blades come out and the sound rises, and the shield is held ready to throw. Let go with the hand slow and it winds down twice as fast, the shield still in the hand | |
| Hold the fully revved shield on a monster | Grind: 6 damage to each body on the plate, each at most once every 4 tics, with blood, sparks and a buzz | Grind Damage above 0 (default 6) |
| Hold off primary fire, swing the off arm and let go of the trigger mid-swing (1.5 m/s or more), with rings on | Throw. The disc leaves halfway between the swing and the first ringed monster, turns in at up to 9 degrees a tic, visits each ringed monster in the order you ringed them, then comes home | |
| Hold off primary fire, swing and let go the same way with nothing ringed | Throw along the swing (bent a little toward where the hand points). The disc takes up to 5 monsters within 12 degrees of its line; with none it flies on for 2 seconds, bouncing off up to 3 walls, then comes home | |
| Swing harder before you let go | The disc leaves faster: 3 times the hand's speed over the last 4 tics before the let-go, less a little for its weight (at most 30 m/s, never under 12 units a tic), your own movement added. It hits harder too: nothing extra at 1.5 m/s, up to 60% more damage at 4.4 m/s or over | Rev Throw Bonus (default 0.6) |
| Move, raise or swing the shield with off primary fire held, or without holding it at all | No throw: only letting go of the trigger mid-swing throws | |
| Let go of off primary fire with the hand slow (under 1.5 m/s), lifting, dropping or pulling the arm back (a throw goes away from you: overhand, underhand or sidearm), in the first 10 tics after the shield comes into the hand, with the hand in an RSQ Tactical Rig holster, or while a menu is open | No throw: the saw stops revving and the shield stays in the hand | |
| Swing the shield face first into a monster in reach | A bash, not a throw, trigger held or not. Letting go of the trigger in that shove or in the 10 tics after a bash lands throws nothing | Shield Bash: On (default) |
| Hit a monster with the thrown disc | 70 health or less: cut in two, the disc flies on. Up to 600: the disc sticks in it for 21 tics and grinds. More, or a boss: a glancing hit at 40% and the disc bounces away | Hit Tiers: On (default) |
| Hold the off hand within 24 units of the returning disc | Caught: the shield is back in the off hand with a strong buzz. Otherwise it goes away | Catch on Return: On (default) |
| Hold the shield so its face is between you and an attack | The hit does no damage: a spark where it crossed the face, a thud and a buzz in the hand | Shield Blocks: On (default) |
| Block a fireball or other projectile, or hold the shield in its path | It is turned and flies back off the face like off a mirror, pushed the way the shield was moving. It now hurts monsters, not you | Blocked Shots: Returned (default); Turned Shots Go: Mirror Swing (default); Turn Shots Early: On (default) |
| Hold the shield across a monster's line of fire as it shoots a bullet | The shot is cancelled before it is traced, and a bullet of the same damage goes back off the plate | Muzzle Block: On (default); Return Bullets: On (default) |
| Block a monster's claw or bite | The attacker is put in pain and shoved back | Blocked Melee: Stun Shove (default) |
| Move the shield into the attack as it lands (about 0.75 m/s toward it) | Perfect block: a higher ring, a double knock in the hand and a white bloom. A missile goes back 1.6 times faster and a bullet is stopped dead; a melee attacker is always staggered and shoved twice as far | Perfect Block: On (default) |
| Shove the shield face first into a monster (about 1.3 m/s, or a steady lean) | Bash: 10 to 40 damage by how hard, the body is thrown back and lifted (less the heavier it is), a burst and a long buzz. The next bash waits 10 tics | Shield Bash: On (default) |
| Bash a monster into a wall | Wall slam: 5 to 40 more damage by how hard it struck, it is put in pain, frozen 8 tics and bounces off | Wall Slam: On (default) |
| With the shield in the off hand, flick the main hand's gun down 45 degrees within 4 tics, ending 40 degrees below level | The gun goes to its Reload state | A main hand gun that has a Reload state |
| Switch hands, or pick up something that goes to the off hand, with the shield in it | The shield is put straight back in the off hand | Off Hand Switch: Keep Shield (default) |
| Die | A shield in the hand goes away | |
| Rest RSQ Saber's lit blade across the front of the shield (two or more points of the blade over the face, within 15 cm of it) | The block is 1.3 times as wide while the blade rests there | RSQ Saber; Saber Over Shield: On (default) |
| Press a key bound to Next or Previous Offhand Weapon | Away: the shield is drawn when the cycle lands on it. In hand: it goes away and the next off hand weapon comes up | Offhand Weapon Cycle: On (default Off) |
| Start a map | The shield is in your off hand three tics after you spawn | Start in Hand: On (default Off) |
| Start a map | You are not given a shield | Start With Shield: Off (default On) |
| Switch hands, or pick up a weapon that goes to the off hand | The shield goes away and the new weapon keeps the hand | Off Hand Switch: Allow Switch (default Keep Shield) |
| Bash a monster, or block it perfectly | It stops dead for 4 tics | Hit Stop: On (default Off) |

## Keys

<!-- GEN:keys -->
Options > Customize Controls > RSQ ShieldSaw

| Key | Default bind | Command |
|---|---|---|
| ShieldSaw: draw / put back / recall | none | `ssq_draw` |
<!-- /GEN:keys -->

## Options

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ ShieldSaw

| Option | Default | What it does |
|---|---|---|
| **Shield** | | |
| Start in Hand | Off | Spawn with the shield already in your off hand. |
| Shield Size | 1.5 (1 to 1.5) | Increase the size / area of the shield. Bigger shield, bigger block. |
| Test and Debug | (page) | Every number, plus finer block, bash and throw choices and the debug views. |
| Reset All | (button) | Puts every RSQ ShieldSaw setting back to its default. Asks first. |

<details><summary>RSQ ShieldSaw: Test And Debug (87 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Start With Shield | On | Enable the ShieldSaw. Equip and put away with Pad X. |
| Perfect Block | On | A well-timed block will stagger a melee attacker, or send back a fireball faster. |
| Blocked Shots | Returned | Returned: fireballs bounce back at monsters. Canceled: they just stop. |
| Debug Log | Off | Prints trigger let-gos, pose and decisions to the console. |
| Show Block Area | Off | Draws the blocking plate as particles every tic. |
| **Shield** | | |
| Draw and Put Back | (key) | The key that draws, puts back or recalls the shield. To throw: hold the off trigger, let go mid-swing. |
| Offhand Weapon Cycle | On | Next and Previous Offhand Weapon reach the shield too. |
| **Block** | | |
| Shield Blocks | On | The shield in your hand blocks shots and attacks. |
| Double Block Size | Off | The blocking plate is twice as wide; the shield you see is unchanged. |
| Turned Shots Go | Mirror Swing | Where a turned shot goes: the shooter, where you look, mirrored off the face, or mirrored and steered by your swing. |
| Turn Shots Early | On | Turns shots that cross the plate before they reach you, not only ones that would hit. |
| Muzzle Block | On | Stops bullets at the muzzle when their line crosses the plate. |
| Return Bullets | On | A stopped bullet goes back out, aimed as Turned Shots Go says. |
| Perfect Block Slow Motion | Off | A perfect block slows the world for a moment. |
| Saber Over Shield | On | A blade resting across the shield in front of your face braces it, widening the block. |
| Blocked Melee | Stun Shove | What a blocked melee attack does to the attacker. |
| **Bash** | | |
| Shield Bash | On | Shoving the shield into a monster bashes it. |
| Wall Slam | On | A bashed monster that hits a wall is slammed and stunned. |
| Bash Needs Sight | On | The bash and the grind cannot reach through a wall or a door. |
| Hit Stop | Off | A bash freezes the moment for a few tics. |
| **Throw** | | |
| Return to Hand | On | The thrown disc comes back into your hand. |
| Max Locks | 5 (0 to 5) | How many targets one throw visits. |
| Hit Tiers | On | Weak monsters are cut in two, middling ones get the disc embedded, big ones a glance. |
| BD22 Monsters | On | Hit tiers fit Brutal Doom 22's tougher monsters. |
| **Hands and Body** | | |
| Off Hand Switch | Keep Shield | Whether switching hands may take the off hand and stow the shield. |
| Turn With the Rig | On | The shield hangs on the Tactical Rig's body, so shield and holsters turn together. |
| **Look and Sound** | | |
| Block Feedback | On | Block feedback and haptics. |
| Positional Sound | On | Shield contacts are heard where they happen, not at your feet. |
| Others See Shield | Netgame Only | Who sees the shield drawn in your hand. |
| Spin Direction | Normal | Flips the way the ring spins if it rolls the wrong way. |
| **Damage** | | |
| Throw Damage | 1 (0.2 to 5) | Damage scale of the thrown disc. |
| Bash Damage | 1 (0.1 to 8) | Damage scale of the bash. |
| Grind Damage | 6 (0 to 40) | Damage per hit while the blades are revved and something is in them. |
| Wall Slam Damage | 1 (0 to 4) | Damage scale of a wall slam. |
| Bullet Return Damage | 1 (0 to 3) | A returned bullet's damage, as a multiple of the one you blocked. |
| **Shield Fit** | | |
| Disc Forward | -15.4 (-40 to 10) | The blocking plate's place forward of the controller. |
| Disc Side | 8.4 (-25 to 25) | The blocking plate's place to the side of the controller. |
| Disc Up | -5 (-25 to 25) | The blocking plate's place up from the controller. |
| Block Radius | 28.5 (10 to 60) | The blocking plate's radius in cm. |
| Block Depth | 4 (2 to 60) | How far either side of the face still counts as the shield, in cm. |
| **Throw and Disc** | | |
| Disc Wind Up | 0.05 (0 to 0.2) | How fast a flying disc winds up while it has a target. |
| Disc Top Speed | 34 (10 to 60) | The top speed a flying disc winds up to. |
| Return Speed | 22 (8 to 60) | The disc's speed on its way home. |
| Return Patience | 105 (35 to 350) | Tics of returning before the disc ignores walls and flies straight home. |
| Catch Radius | 24 (4 to 64) | Your hand within this of the returning disc catches it. |
| Breadcrumb Gap | 4 (1 to 20) | Tics between breadcrumbs the disc drops on its way out. |
| Bisect Limit | 70 (0 to 400) | Monsters with this much health or less are cut in two. |
| Embed Limit | 600 (0 to 4000) | Monsters with this much health or less get the disc embedded. |
| Glance Damage | 0.4 (0 to 2) | Damage scale of a glancing hit on a big monster. |
| Embed Damage | 3 (0 to 20) | Damage per tic while the disc is embedded. |
| Embed Time | 21 (0 to 140) | Tics the disc stays embedded. |
| Rev Time | 21 (1 to 70) | Tics for the blades to rev from still to full speed. |
| Grind Gap | 4 (1 to 20) | Tics between grind hits on the same body. |
| Rev Throw Bonus | 0.6 (0 to 2) | Extra damage of a throw at 4.4 m/s; none at 1.5 m/s. |
| Revved Blade Reach | 2.5 (0 to 15) | How far the revved blades reach past the rim. |
| Wall Bounces | 3 (0 to 6) | Walls a thrown disc bounces off on its way to its targets (0: the first wall sends it home). |
| **Lock-On** | | |
| Lock Cone | 16 (2 to 60) | Half-angle from the off hand's aim in which targets lock on. |
| Lock Range | 1200 (128 to 4000) | How far away a target can lock on. |
| Lock Keep Angle | 60 (10 to 120) | A lock is kept out to this angle, wider than the cone it was gained in. |
| Out of Sight Grace | 105 (0 to 350) | Tics a lock may stay out of the cone or out of sight before it drops. |
| Lock Gap | 3 (1 to 20) | Tics between targets locking on as you sweep. |
| Rings Kept | 175 (0 to 525) | Tics your rings stay after you let go of off hand fire. |
| Ring Size | 1 (0.25 to 3) | The size of the ring over a locked target. |
| **Block and Bash** | | |
| Deflect Assist | 14 (0 to 45) | Degrees of help putting a turned shot onto an enemy (0 none). |
| Swing Steers Shots | 3 (0 to 6) | How much the shield's own swing steers a turned shot. |
| Guard Margin | 0 (0 to 60) | Cm added to the plate's rim for early turns and the bullet stop. |
| Early Turn Lookahead | 1 (1 to 6) | Tics of a shot's path tested ahead against the plate. |
| Turned Shot Speed | 1 (0.25 to 3) | Speed a turned shot leaves at, as a multiple of its own. |
| Melee Shove | 12 (0 to 40) | How far a blocked melee attacker is shoved. |
| Perfect Block Speed | 25 (10 to 150) | How fast the shield must move into an attack for a perfect block. |
| Bash Speed | 70 (10 to 400) | How fast the arm must push along the face for a bash. |
| Bash Reach | 1.2 (1 to 2) | The bash opens the plate and its depth by this much, for the shove only. |
| Leaned Bash | 0.6 (0 to 1) | How much of a sustained push counts as a bash (0 fast shoves only). |
| Bash Knockback | 1.35 (0 to 3) | How far a bashed body goes. |
| Bash Lift | 2.5 (0 to 8) | The small lift under a bash so the body leaves the floor. |
| Wall Slam Bump | 3 (0 to 10) | Speed into the wall below which a stop is a bump, not a slam. |
| Wall Slam Stun | 8 (0 to 20) | Tics a slammed body is frozen. |
| Hit Stop Tics | 4 (1 to 10) | How many tics a hit stop lasts. |
| Brace Block Size | 1.3 (1 to 2) | The block's size while braced, as a multiple. |
| Brace Gap | 15 (0 to 40) | How far in front of the face the blade may rest and still brace, in cm. |
| **In the Hand** | | |
| Held X | 0 (-20 to 20) | The held shield's offset on X. |
| Held Y | 0 (-20 to 20) | The held shield's offset on Y. |
| Held Z | 0 (-20 to 20) | The held shield's offset on Z. |
| Held Yaw | 0 (-90 to 90) | The held shield's yaw. |
| Held Pitch | 0 (-90 to 90) | The held shield's pitch. |
| Held Roll | 0 (-90 to 90) | The held shield's roll. |
| Reset All | (button) | Puts every RSQ ShieldSaw setting back to its default. |

</details>
<!-- /GEN:options -->

## Works with

| Mod | What changes |
|---|---|
| RSQ Tactical Rig | The shield takes no holster: the ShieldSaw key draws it and puts it away. A gun drawn into the off hand from a holster sends the shield away. Letting go of off primary fire with the hand in a Rig holster never throws |
| RSQ Gun Bonsai VR | Bash, grind, disc and returned shot damage is credited to the ShieldSaw. Nothing else is asked of it (since 2026-11-25 it unlocks nothing; the upgrade reads went 2026-12-07), so no row is greyed |
| RSQ SlowMo | With Perfect Block Slow Motion on (default off), a perfect block asks SlowMo for half a second of slow motion |
| RSQ Score | The bash, the wall slam and the upgrade moves are reported to Score as they land, and Score can ask the ShieldSaw what was blocked, perfectly blocked, turned back, ringed or ground |
| RSQ Saber | A lit saber in the main hand resting across the shield widens the block (Saber Over Shield). When the shield leaves the off hand and displaced nothing, the off hand saber is handed the hand back |
| RSQ Wheel | The Wheel shows no shield card: the shield is never picked or assigned a holster from it. A weapon picked from the Wheel into the off hand while the shield is in it sends the shield away and keeps the picked weapon |
| BD22 VR Reloaded | Its empty hand (RSQ_Hands) is what the off hand gets back when the shield leaves it and it held nothing else before, and is not remembered as "the weapon before". The flick reload obeys its Flick switch (rsq_flick). Its hand layers on the main gun are still placed while the shield is in the off hand |
| Brutal Doom | A shield bash or a blocked melee never starts a stealth kill: the monster's stealth marks are lifted for that one hit and given back if it lives |
| LegenDoom, LegenDoom Lite | A legendary monster that has not transformed yet counts its coming second life when the disc picks cut, stick or glance |
| RSQ Miniboss | A miniboss made legendary with its best health setting is counted with the boss health share |

## Limits

- The shield is an off hand weapon only. It cannot be moved to the main hand.
- The shield does not live anywhere: away, it is not on your body and is not drawn. It takes no RSQ Tactical Rig holster; the ShieldSaw key draws it and puts it away.
- Off VR no hand is read: the shield in the hand does not block, nothing is ringed and it is never thrown. The ShieldSaw key still works.
- Buttons read: off primary fire (the rev, the rings and, let go mid-swing, the throw). Main primary fire is the main gun's alone. Use, the secondary fires and both grips are not read: the off grip near the main gun is the engine's two-hand brace, and does nothing of the shield's.
- The throw is off primary fire: hold it, let go mid-swing. With the trigger held, or never held, no motion throws the shield. A let-go is read from the hand's last 4 tics and throws at 1.5 m/s or more; slower, the saw only stops revving.
- Off primary fire does not call the disc home. Only the ShieldSaw key does.
- The shield blocks nothing while it is thrown, and nothing while it is away.
- Your own shots are never blocked. Outside deathmatch the disc, the bash and the grind do not hurt other players, and rings do not go on players or friendly monsters.
- A boss is never cut in two and the disc never sticks in one.
- The bash and the grind do not reach a monster you have no line of sight to (Bash Needs Sight).
- A disc on its way home for more than 3 seconds flies straight to you through walls. A disc out for 12 seconds is ended wherever it is, and the shield is away.
- A new map starts with the shield away, even if it was in your hand at the exit (unless Start in Hand is on).
- There is one key, the ShieldSaw key. The throw is the off trigger's let-go; there is no key for the rings.

## Credits

The full list is in **CREDITS.txt**.

- **id Software:** the shield saw itself, from Doom: The Dark Ages (2025): its design, and the mesh Ermac ripped from
  the game.
- **Ermac (iAmErmac), Rusted Legacy** (https://github.com/iAmErmac/rusted-legacy): brought the shield saw to Doom VR
  first, and this mod started from his version. His two shield models, the hand model and the sounds come from it.
  His Rusted Legacy code is MIT (`models/hand/LICENSE_RustedLegacy_MIT.txt`); that licence does not make id Software's
  ripped mesh MIT. Which of the two shield meshes is which, and where the hand and sounds came from before Rusted
  Legacy, is not recorded.
- **RS Combat FX and RS Ballistics** (presidentkoopa's effect libraries): the saw voice and block sparks, and the Shield
  Dash and Charge effects and sounds.
- **QuestZDoom** (Emawind, Team Beef): the engine and its off-hand weapon and hand-pose support.
- **presidentkoopa:** this standalone version, its design, its headset testing and the direction of every change; the
  bash-hit burst.

---
Written from the code at commit 1a846b85c, 2026-11-27; How to play, Works with and Limits brought up to the controls change of 2026-11-27 (owner).
