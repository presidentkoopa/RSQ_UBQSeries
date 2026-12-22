<p align="center"><img src="../design/readme_art/mods/melee_title.gif" alt="RSQ Melee"></p>

# RSQ Melee

Fighting with your body in VR Doom. A hand that holds a fist punches when you swing it: jab, hook and uppercut. A gun in the main hand shoves, the off hand's grip takes a monster in a Headlock that you can punch, or throw by letting go of the grip mid-swing, and a fist swung through a monster's shot knocks it away. A hand lifts doors and a palm flips switches. It has no keys of its own: every move is a swing, a grip or a held trigger.

<a name="how-to-play"></a>
## How to play

"Main hand" is the weapon hand; "off hand" is the other. "Fire" is that hand's trigger (the main hand's fire, the off hand's off-hand fire). A "fist" is a hand that holds Doom's Fist, Brutal Doom's fists, BD22 VR's free off fist, Melee's boxing gloves, or nothing at all. Speeds are the hand's real metres a second against your body, so walking and stairs are not a swing. "Units" are map units.

| Do this | What happens | Needs |
|---|---|---|
| Play with BD22 VR Reloaded 3.0.5.4 or later | Melee's hands are your fists: Brutal Doom's fists leave your inventory and Melee Hands take their place in the main hand, in weapon slot 1. The off hand keeps BD22 VR's free off fist, which is also its hand on your guns. A legendary fist from that pack's LegenDoom mode works on Melee Hands, on Melee's off-hand glove and on the free off fist, on every punch | BD22 VR Reloaded 3.0.5.4 or later |
| Hold a fist in a hand (either hand) | That hand is read for punches, the swat, the Hadouken and the barrel target. A hand with any other weapon is not | Real Melee: On (default) for Brutal Doom's fists and BD22 VR's free off fist |
| Start a swing with a fist: the hand slower than 1.2 m/s, then 0.15 m of travel in at most 14 tics, averaging 2.0 m/s or more | The swing is a punch from that tic. A swing going forward or up plays a whoosh, hit or miss | Min Speed (default 2.0 m/s) |
| Carry that swing into a monster, the fist within 9 cm plus 4 units of its body, driving toward it | It is punched: 10 damage at 2 m/s rising to 20 at 7 m/s, blood, a spark sized by the speed, a buzz in that hand, and a knock the way the fist went (2 to 8 units a tic for a 100-mass monster, less for a heavier one). That hand punches again after 6 tics | Punch Damage (default 10); Full Speed (default 7); Rehit Wait (default 6); Extra Reach (default 4) |
| Punch straight at the monster | A jab: the three jab sounds in turn | |
| Punch across the monster (more than 0.6 of the swing sideways, and more sideways than toward it) | A hook: the same damage and knock, with the right hand's or the left hand's hook sound | |
| Punch upward into a monster (the swing, or its last tic, rising more than half its length: 30 degrees) | An uppercut: the same damage, and it is lifted (5 to 9 units a tic by speed, times 100 over its mass, a boss 0.3 of that), pushed 2 to 5 back, and held in its pain frames while in the air. No launch goes higher than 3 m | Uppercut Rise (default 0.5); Lift Cap (default 3 m) |
| Punch a monster while it is in its attack frames | A counter: a red spark, and with Impact Style: Arcade a red burst and the word COUNTER! (RSQ VisualRewards draws the word). The damage is the same | Impact Words: On (default) |
| Punch at 5.4 m/s or faster, or kill with a punch | A bigger burst and shards, a monster still alive is held 4 or 5 tics before the knock throws it, and a word over it: POW!, BAM!, WHAM!, SMASH!, or FATALITY! on a kill (words need RSQ VisualRewards, one every 14 tics at most) | Impact Style: Arcade (default); Hit Stop: On (default); Impact Words: On (default) |
| Punch while you hold the Berserk pack | The punch does 5 times its damage | |
| Punch a wall line that has a switch or a door on it (no monster in the fist's way) | The line is worked as a Use press would work it, with a buzz in that hand | Melee Opens Switches: On (default) |
| Carry a barrel with RSQ Distance Grab | A landing ring shows where that hand points: red, at the feet of the monster the barrel will hit (the living monster nearest the hand's aim, within 9 degrees of its edge, in your sight, within 1536 units), with BOOM! held over it; amber where the aim meets the floor, a wall or a ceiling (or the floor under the aim's end, 1536 units out). The ring pulses and turns | Barrel Launch, Barrel Throw, Landing Ring, Target Word: On (default); Barrel Aim Cone (default 9); RSQ Distance Grab; RSQ VisualRewards for the word |
| Pull that hand's trigger while it carries the barrel | The barrel leaves the hand and flies to the ring, tumbling, about 28 units a tic across the floor on a low arc: onto a monster it is steered every tic and lands on it, onto the floor, a wall or a ceiling it comes down on the ring. It goes off on the first monster, wall, floor or ceiling it meets, or after its flight and a second more; the blast and the kills are yours. The press is taken: the gun or fist in that hand does not fire. A short buzz in that hand. RSQ Glow In The Dark flares the target's sector | Barrel Throw: On (default) |
| Let go of a carried barrel (the grip or the palm), however the arm is moving | It is set down, not thrown, and Distance Grab's Barrel Lock On stands down. Anything else you carry is still thrown by swinging | Barrel Throw: On (default); RSQ Distance Grab |
| Bring a hand that carries nothing within 76 units of a standing barrel's middle | The ring (and BOOM! over a monster) shows where you are looking: the same target, chosen from your eyes along your view. It stays a quarter second after the hand leaves | Any Blow Launches Barrels, Landing Ring: On (default) |
| Hit a standing barrel with any blow: a jab, a hook or an uppercut, the gun butt shove, the butt strike, the pistol whip, or RSQ Whip's wide swing or ground crack; the fist's or gun's path passing within 44 units of the barrel's middle, moving toward it, with no wall between | No damage: the barrel flies to what you are looking at (the ring), as a thrown one flies, with that blow's sound. One barrel a blow; that hand launches again after 8 tics. A hand carrying something strikes nothing | Any Blow Launches Barrels: On (default); Barrel Blow Reach (default 44); RSQ Whip for its two moves |
| Uppercut a barrel | No damage: the barrel flies, tumbling, at 28 units a tic to the monster that hand has painted (next row). With none painted it flies the way the fist was going across the floor, or away from you if the swing was nearly straight up. It goes off on the first monster, wall, floor or ceiling, or after 3 seconds. The blast is yours | Barrel Launch: On (default) with Any Blow Launches Barrels: Off |
| Hold that hand's trigger and point at a monster, then uppercut, shove, whip or throw a barrel | While a fist (or the gun in the main hand, or a hand RSQ Distance Grab says is carrying something) has its fire held, the monster nearest that hand's aim line is painted: within 25 degrees of the line and 1536 units of the hand, in your sight. Nothing is drawn or felt. It stays painted until you let go of the trigger, it dies, or the hand, held still (under 1.2 m/s), points at another. A barrel that hand launches flies to it. The trigger is not taken: a gun in that hand still fires | Barrel Launch: On (default) with Barrel Throw or Any Blow Launches Barrels: Off |
| Swing a fist through a monster's shot | At 1.5 m/s or more, any direction, a missile the fist meets is knocked aside, keeps its speed, and is yours: it hurts monsters, not you. A slap sound, a spark, a buzz. A body the same swing meets is still punched | Hadouken: On (default) |
| Swing a fist at 1.5 m/s or more across the line of a monster's bullet, between it and you | The shot is cancelled: it hits nobody | Hadouken: On (default); Swat Bullets: On (default) |
| With a gun in the main hand, drive that hand 0.15 m at an average of 3.0 m/s or more, any way but back toward you or downward | A gun butt shove: every monster within 60 units along the swing (12 units wide, a clear line from the hand) is pushed away from you (lighter further), and put in its pain frames (not a boss). Doom's zombieman, shotgun guy and imp are thrown further back and up, and some others lifted. No damage. A swing sound, a buzz, monsters within 200 units are alerted. The next shove is taken after 12 tics | Gun Butt Shove: On (default); Shove Speed (default 3.0 m/s) |
| Land that shove on at least one monster | RSQ SlowMo is asked for 1000 ms of slow motion at 35% speed | Shove Slow Mo: On (default); Slow Mo Length (default 1000 ms); RSQ SlowMo |
| Hit a monster with a shotgun while that slow motion lasts | The hit bleeds twice. A kill is the monster's extreme death in a burst of blood mist, "F.E.A.R. Effect" shows low in the view for 1.5 seconds, and RSQ Score is sent the award | Blood Mist: On (default); RSQ SlowMo; RSQ Score for the award |
| Shove the gun at a switch or a door line with no monster in reach | The line is worked as a Use press, with a buzz | Gun Butt Shove: On (default); Melee Opens Switches: On (default) |
| Swing the gun as for a shove (3.0 m/s or more on average, 12 tics after the last shove or launch) with a barrel within 72 units of the gun hand and within 60 degrees of the swing | The barrel is launched as an uppercut launches it: to the monster the gun hand's trigger has painted, or with none painted along the swing | Barrel Launch: On (default) with Any Blow Launches Barrels: Off; Shove Speed (default 3.0 m/s) |
| Carry a barrel with RSQ Distance Grab and throw it (the series' one throw: the hand at 2.2 m/s or more, or at 1 m/s or more toward the monster that hand's trigger has painted) | Distance Grab hands the throw to Melee and the barrel flies the way and as fast as the arm threw it (3 times the hand's speed less its weight, at most 30 m/s, your own movement added), falling at 0.35 of Doom's gravity; to a painted monster it is given an arc that comes down on it at that speed. Same tumble, blast and slow motion; no hit sound and no dust. A barrel set down is not launched. While Distance Grab's Barrel Lock-On holds a lock, only a painted throw is Melee's: with nothing painted the barrel goes to the lock by Distance Grab's own throw | Barrel Launch: On (default) with Barrel Throw: Off; RSQ Distance Grab |
| Land BD22 VR Reloaded's pistol whip or butt strike on a barrel | The barrel takes no blow and is launched as an uppercut launches it: to the monster that hand's trigger has painted, or with none painted the way the gun was moving. The whip's sound for a whip, the shove's for a butt strike | Barrel Launch: On (default) with Any Blow Launches Barrels: Off; Pistol Whip: On (default); Butt Strike: On (default); BD22 VR Reloaded 2.0.4u or later |
| Launch a barrel any of these ways | RSQ SlowMo slows the world until the barrel goes off, 3 seconds at most | Barrel Slow Mo: On (default); RSQ SlowMo |
| Put a hand (empty, a fist or holding a gun) within 7 units (about 20 cm) of the front of an ordinary door, then press that hand's grip, press Use, or turn the palm out against it, and raise the hand | You hold the door. It follows your hand up, eased; 22 cm of lift or less brings any door to its commit point. The door's own opening sound plays faster the faster you lift, and the hand ticks faster past half open | Lift Doors: On (default); Grip Takes Door, Use Takes Door, Palm Takes Door: On (default); Door Reach (default 0.22 m) |
| Let go of the door (grip and Use released, palm turned back) with it 40% open or more | The door finishes opening by its own action, waits and closes as it always did. A tick in the hand | Door Commit Point (default 0.40) |
| Let go of the door below 40% open | The door drops shut | |
| Throw the hand upward (1.2 m/s over 3 tics) as you let go | The door finishes opening from 15% open | |
| Take hold of a locked door without its key | Nothing lifts, and the game shows its own locked message | |
| Lay a palm turned out on the front of a switch, the hand carrying nothing | The switch is used once, exactly as a Use press would. The palm must leave it before it can be used again | Palm Flips Switches: On (default) |
| Press the off hand's grip (key code 443, or 436) with the off palm within 0.30 m of a living monster's body | The Headlock: the monster is frozen and carried at the off hand, its face at the hand's height, turned to you, for 3 seconds or until you let go of the grip. Bosses and anything heavier than mass 400 are not taken. A buzz in the off hand | Headlock: On (default); Reach (default 0.30 m); Heaviest (default 400); Hold Time (default 3 s); Off Grip Keys (default "443 436") |
| Let go of the off grip slowly while holding a monster (the hand under 1.5 m/s at the let-go, or not moving away from you) | It is let go where it is | |
| Hold a monster in the off hand | The off hand does not punch, swat or return missiles until it lets go | |
| Punch the held monster with the main hand, three times | The first blow does its own damage, the second 1.5 times, the third 2.5 times. The third lets it go and, after 4 tics, sends it flying away from you (26 units a tic for a 100-mass monster), alive or dead: each monster it meets takes 10 to 150 damage by its speed, is shoved along and staggered 24 tics | Headlock Combo: On (default) |
| Land any blow of your own on the monster you hold | It shows its pain frame for 6 tics with its pain sound, and bleeds extra: 0.3 of the blow on the first, 0.6 on the second, the whole blow again from the third | Extra Blood: On (default) |
| While holding a monster, swing the off hand and let go of the off grip mid-swing (the hand 1.5 m/s or more away from you at the let-go, the series' release reading). Holding the grip never throws, however fast the hand moves | At the let-go it is thrown by the series' one throw (3 times the hand's speed less its counted weight, at most 30 m/s, along the arm bent a little toward where the off hand points, your own movement added), counted as 30% of its weight, in its pain frames. A monster you can see within 12 degrees of the throw turns its heading. Without RSQ Distance Grab, whatever it hits at 3 m/s or more (a wall or a body) takes the impact and so does it | Throw Weight (default 30%) |
| With both hands on a long gun of BD22 VR Reloaded (Rifle, Shot_Gun, SSG, AssaultShotgun, MP40, BrutalSMG, Machinegun, MG42), drive the stock forward at 2.4 m/s or more | The butt strike: monsters the stock meets, or within 90 units ahead of it, are shoved as the gun butt shove shoves them (no damage), with the same slow motion once a swing. A switch or door it meets is worked | Butt Strike: On (default); Butt Strike Speed (default 2.4 m/s); Butt Forward Share (default 0.5); BD22 VR Reloaded 2.0.4u or later |
| Swing BD22 VR Reloaded's pistol or revolver, in either hand, so the muzzle moves at 5.0 m/s or more with a quarter of that downward | The pistol whip: Brutal Doom's own punch lands on each monster the gun meets (a second one at twice that speed), with the whip sound. Into a wall it makes Brutal Doom's axe impact | Pistol Whip: On (default); Whip Speed (default 5.0 m/s); Whip Down Share (default 0.25); BD22 VR Reloaded 2.0.4u or later |
| Turn on Boxing Gloves in the menu | The two boxing gloves are given and put on both hands at once (the main hand first, then the off hand). Your guns stay in your inventory. A map start or respawn with it on puts them in your inventory only (the glove asks for weapon slot 1) | Boxing Gloves: On (default Off) |
| Turn on Slappers Only | At once the boxing gloves go on both hands and every weapon but the gloves, Doom's Fist, Brutal Doom's fists and BD22 VR's hands is put away. Weapon pickups vanish and a weapon given later is put away within 8 tics. Turned off, the weapons come back with the ammo you have now | Slappers Only: On (default Off) |
| With the boxing gloves in the main hand (and nothing but a glove in the off hand), hold both hands at your face for 4 tics: within 0.35 m of your head across, from 0.25 m below to 0.15 m above your eyes | The Guard: a blow from within 55 degrees of where you face does no damage and pushes you back a step, with a flash, a tick and a buzz in both hands. A blow of 35 or more breaks it: full damage, and no Guard for 14 tics | Guard: On (default); Boxing Gloves or Slappers Only: On |
| With Slappers Only or Boxing Gloves on and something else up (Doom's bare fist), hold both hands in that guard box for 4 tics | The gloves go on both hands, then the Guard counts from there | Slappers Only or Boxing Gloves: On |
| Swing a fist at 2.0 m/s or more through a monster's missile | The Hadouken, in place of the swat: it flies back at its shooter 1.15 times as fast and hits for 1.5 times its damage | Return to Shooter: On (default) |
| Swing a fist at 2.0 m/s or more across the line of a monster's bullet, between it and you | The shot is cancelled and a round flies from your hand at the shooter for 1.5 times the shot's damage | Return to Shooter: On (default); Swat Bullets: On (default) |
| Land a punch | Heavy Hands: the monster is frozen 2 tics (4 for a punch at 4.5 m/s or more) with chicks and stars over its head, and knocked 1.25 times as far | Heavy Hands: On (default) |
| Throw hooks with alternating hands, each landing within 0.6 s of the last | Dempsey: each fist can hit again after 4 tics, not the usual 6 (Punch Rehit), so a run of hooks lands faster | Dempsey: On (default) |
| Punch a monster so it meets a wall within 12 tics at 3 units a tic or more | Wall Splat: 10 to 20 damage by its speed, it bounces off, is frozen 5 tics and reels 15 | Wall Splat: On (default) |
| With a fist in both hands (Melee's gloves, Doom's Fist, Brutal Doom's fists, or an empty hand), swing both hands down together to 0.60 m or more below your eyes (each 2.0 m/s or more downward, the slower one 3.0 m/s or more, within 120 ms of each other) | Ground Pound: every monster within 2.5 m takes 30 damage, is thrown out and up and staggered 15 tics (with Pound Bounce on, it pops up off the floor, hardest at your feet; never a boss or anything of mass 1000 or more). A thud, a rainbow ring along the floor, a shake, a buzz in both hands; with Pound Effects on Full also a flash, glowing floor cracks that cool to dark, flying rocks, a dust wall and sparks | Ground Pound: On (default Off) |
| The same swing made while you are in the air: after a Grapple kick, off a ledge, in a jump | Ground Pound in the air: the slow motion running ends, you stop and go straight down fast, and the pound lands when you do at twice the reach and twice the damage, with a second thud, a white burst, two shock rings on the floor and a longer, harder quake and buzz | Ground Pound: On |
| With nothing but fists in your hands (Melee's gloves, Doom's Fist, Brutal Doom's fists, or an empty hand), thrust both fists forward together (each 2.0 m/s or more, within 200 ms of each other, hands 0.15 m apart sideways, no lower than 0.60 m below your eyes) | Clear Out: every monster within 2.5 m and 45 degrees of where you face, in sight, takes 15 damage, is shoved back hard (lighter further) and staggered 10 tics | Clear Out: On (default Off) |
| Hold a monster in the Headlock | Human Shield: it is turned to face away from you and stays held as long as you grip, a minute at most | Human Shield: On (default) |
| Jab forward with BD22 VR's fists (the hand 0.25 m ahead of you, 0.15 m of travel, 2.5 m/s or more, 0.7 of it forward) | Brutal Doom's own punch flies from the hand and deals that swing's damage. Melee's punch still gives the kind of punch, the knock and the lift, with no damage of its own | VR Punch: On (default Off); BD22 VR Reloaded 2.0.4u or later |
| Uppercut with that hand's fire or alt fire held | A Star Punch, spending a banked star: a longer, stronger buzz and the star sound (the harder hit is Gun Bonsai VR's). A star is banked on a counter, on the first punch landed and every second one after, three at most | Not available now: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25) |
| Punch a monster your uppercut launched while it is still in the air, within 70 tics | Juggle: it is lifted again | Not available now: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25) |
| Hold a fist nearly still (under 1.5 m/s) where a monster's missile arrives | Catch: the missile is held at the hand. Swing the hand at 2.0 m/s or more to throw it where the hand goes (onto a monster within 12 degrees of that line). Held too long it goes off in your hand | Not available now: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25) |
| With the Guard up, drive both hands forward at 1.0 m/s or more just before a blow lands | Parry: no damage, the attacker is knocked back and staggered | Not available now: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25) |
| Throw both hands apart | Release: what the Guard has taken goes out as damage to the monsters round you and throws them back. With no charge, a Taunt: monsters in range that see you turn on you and your next punch does double | Not available now: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25) |
| While holding a monster, swing the off hand down hard (0.7 or more of the swing downward) | Slam: it is let go, put on the floor and hurt by its weight and the hand's speed; monsters round it stagger | Not available now: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25) |
| Uppercut the monster you hold | Headlock Uppercut: the punch hits harder, the monster is let go and launched higher | Not available now: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25) |
| Swing a fist | Nothing with Brutal Doom's fists or BD22 VR's free off fist: Brutal Doom punches as it ships | Real Melee: Off (default On) |
| Swing a fist through a monster's shot | It is not knocked away. With Hadouken on, a fist at 2.0 m/s or more still sends it back | Hadouken: Off (default On) |
| Shove with a gun | No shove. With BD22 VR Reloaded loaded the hand is still read while Shove Slow Mo is on | Gun Butt Shove: Off (default On) |
| Press the off grip at a monster | Nothing from this mod | Headlock: Off (default On) |
| Take hold of a door | Nothing from this mod: Use opens it as Doom does | Lift Doors: Off (default On) |
| Land a punch | The hit spark alone: no bursts, shards, hit stop or words | Impact Style: Classic (default Arcade) |

## Keys

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

## Options

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Melee

| Option | Default | What it does |
|---|---|---|
|  |  |  |
| **Hands** | | |
| Real Melee | On | Hook, jab, uppercut a monster. Headlock or Meatshield, punch a barrel, lift a door, hit a switch. |
| Boxing Gloves | Off | Thupreme. |
| Slappers Only | Off | 00 Agent difficulty. No big head mode.... yet... |
| Test and Debug | (page) | Tuning numbers, rarer switches and the debug log. |
| Reset All | (button) | Puts every RSQ Melee setting back to its default. Asks first. |

<details><summary>RSQ Melee: Test And Debug (64 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Hadouken | On | Punch back bullets and fireballs, though one is a little faster than the other. |
| Barrel Launch | On | A head-targeting icon appears near a barrel, showing you where it will land once you hit it. |
| Barrel Throw | On | A head-targeting icon appears with a barrel-in-hand, showing you where it will land once you hit it. |
| Any Blow Launches Barrels | On | Any punch, shove, butt strike or whip near a barrel sends it at what you look at. |
| Lift Doors | On | Grab a door and lift it open by hand. |
| Gun Butt Shove | On | Two-handed weapon? Jam the stock into a monster to knock it away. |
| Headlock | On | Off hand grip next to a monster to grab it, and then punch it three times to send it flying. |
| Human Shield | On | Your headlocked monster turns away from you as a shield while you grip. |
| Guard | On | Boxing gloves up at your face: blocks incoming forward damage. |
| Heavy Hands | On | Punches freeze monsters for a beat and knock them further. |
| Ground Pound | On | Slam both fists down: a shockwave hits everything within 2.5 m. |
| Clear Out | On | Thrust both palms forward to shove back everything in front of you. |
| **Hands** | | |
| VR Punch | On | A forward jab with BD22's fists lands BD22 VR's own punch (BD22 VR Reloaded only). |
| Melee Opens Switches | On | Your punches, the gun butt shove, the pistol whip, the butt strike and the VR punch work a switch or door they hit. |
| Swat Bullets | On | A monster's bullet met by your fist: the swat knocks it away, the Hadouken sends it back. |
| Barrel Slow Mo | On | RSQ SlowMo slows the world until a launched barrel goes off, 3 seconds at most. |
| Landing Ring | On | A glowing ring shows where a barrel will land: red on a monster, amber on the floor. |
| Target Word | On | BOOM! over the monster a barrel will hit (needs RSQ VisualRewards). |
| Barrel Blow Reach | 44 (16 to 96) | How far from a barrel a blow may pass and still launch it, in map units. |
| Barrel Aim Cone | 9 (2 to 20) | How far off your aim a monster may be and still be the barrel's target, in degrees. |
| Hit Spark Size | 1 (0.25 to 3) | Size of the hit and guard sparks (1 is about a monster's head). |
| Impact Words | On | Words such as POW and SMASH appear over a hard blow. |
| Hit Stop | On | A hard blow holds the monster for a few tics before the knock throws it. |
| Start With Guard | Off | With Gun Bonsai VR loaded, Guard works at level 1 before it is learned. |
| **Punch** | | |
| Impact Style | Arcade | Classic shows the hit spark alone; Arcade adds bursts, shards, hit stop and words. |
| Return to Shooter | On | A punch knocks a monster's missile back at its shooter. |
| Wall Splat | On | Punch a monster who is close to a wall for extra damage and stun. |
| Pound Effects | Full | Classic is the thud, rainbow wave and dust; Full adds glowing floor cracks, flying rocks, a dust wall and sparks. |
| Pound Bounce | On | Monsters the Ground Pound hits bounce up off the floor (not bosses or the heaviest). |
| Punch Damage | 10 (2 to 40) | Damage of a punch at full speed is double this. |
| Min Speed | 2 (0.5 to 5) | The slowest swing that counts as a punch. |
| Full Speed | 7 (3 to 12) | The swing speed that gives a punch its full power. |
| Rehit Wait | 6 (1 to 20) | Tics before the same hand may punch again. |
| Uppercut Rise | 0.5 (0.1 to 0.95) | How much of a swing must go upward to count as an uppercut. |
| Lift Cap | 3 (0 to 10) | No launch sends a monster higher than this (0 is no cap). |
| Extra Reach | 4 (0 to 16) | Extra punch reach past the glove, in map units. |
| **Gun Butt Shove** | | |
| Butt Strike | On | Both hands on a long gun, drive the stock forward to strike (BD22 VR Reloaded only). |
| Pistol Whip | On | Swing a pistol or revolver into something to hit it, either hand (BD22 VR Reloaded only). |
| Shove Slow Mo | On | A landed butt shove always slows time for a moment. |
| Blood Mist | On | A shotgun kill in the shove's slow motion bursts the monster into blood mist. |
| Shove Speed | 3.6 (1 to 8) | The speed a shove must average to hit. |
| Slow Mo Length | 300 (100 to 2000) | How long the shove's slow motion lasts. |
| Club Swing Strength | 3 (0.2 to 3) | Scales the swing both the pistol whip and the butt strike need. |
| Butt Strike Speed | 2.4 (1 to 6) | The speed at the stock a butt strike needs. |
| Butt Forward Share | 0.5 (0 to 1) | How much of the stock's speed must point forward. |
| Whip Speed | 2 (2 to 10) | The speed at the muzzle a pistol whip needs. |
| Whip Down Share | 0.25 (0 to 0.9) | How much of the muzzle's speed must point down for a whip. |
| **Headlock** | | |
| Headlock Combo | On | Three blows on the monster you hold build up; the third sends it flying. |
| Extra Blood | On | A held monster that is punched bleeds more with each blow. |
| Reach | 0.3 (0.1 to 0.6) | How far from your palm a monster's body may be to grab it. |
| Heaviest | 400 (50 to 1000) | The heaviest monster you can hold (imp 100, demon 400, baron 1000). |
| Hold Time | 3 (1 to 10) | How long a monster stays held before it breaks free. |
| Throw Weight | 30 (10 to 100) | A thrown monster counts as this share of its weight. |
| Off Grip Keys | "443 436" | The off grip's key codes, as Distance Grab and the Tactical Rig read them. |
| **Doors and Switches** | | |
| Grip Takes Door | On | A hand's grip takes hold of a door. |
| Use Takes Door | On | Pressing Use takes hold of a door. |
| Palm Takes Door | On | A palm turned out against a door takes hold of it. |
| Palm Flips Switches | On | A palm laid on a switch flips it. |
| Door Commit Point | 0.4 (0.1 to 0.9) | Let go of a door past this much open and it finishes opening. |
| Door Lift Gain | 2.5 (1 to 5) | Door travel per unit of hand travel. |
| Door Reach | 0.22 (0.08 to 0.6) | Hand lift that brings any door to its commit point. |
| Main Grip Keys | "446" | The main grip's key codes, as Distance Grab reads them. |
| **Debug** | | |
| Debug Log | Off | Prints each melee decision to the console. |
| Reset All | (button) | Puts every RSQ Melee setting back to its default. |

</details>
<!-- /GEN:options -->

## Works with

| Mod | What changes |
|---|---|
| RSQ Gun Bonsai VR | **Not available now**: RSQ Gun Bonsai VR no longer unlocks moves (2026-11-25), so the learned-only moves (Star Punch, Juggle, Catch, Parry, Release, Taunt, Slam, Headlock Uppercut) cannot be had, and every other move plays from its Melee row alone. As written before: its upgrade service gives the levels and numbers for Melee's moves. The Uppercut on a boxing glove must be learned (any other fist always uppercuts). Guard, Ground Pound, Clear Out and Human Shield then need both their upgrade and their Melee row; Hadouken, Heavy Hands and Wall Splat need both on a boxing glove, and any other fist plays the row alone. The Guard, Wall Splat, Ground Pound, Clear Out and Human Shield rows are greyed on the menu until learned (Start With Guard gives Guard at level 1 first). The numbers in the table above are the ones used without it. Its other glove and player upgrades act through Melee: Launcher, Meteor, Dempsey, Rage, Swat Back, Bullet Time Fists (on RSQ SlowMo's slowed rounds), Reflect Guard, Knockdown, Heavier Headlock, Chokehold, Throw Into, Pistol Whip, Rifle Butt. A boxing glove's blows are credited to that glove |
| RSQ Distance Grab | It is asked which mod takes an off grip press: the Headlock takes it only when a holdable monster is nearer the palm than anything Distance Grab would grab, and not when that hand is already Distance Grab's. A monster thrown from the Headlock flies through Distance Grab's throw. Its thud is used for the catch. With its Barrel Lock-On holding a lock, an uppercut sends the barrel to the locked monster unless that hand's trigger has painted one (the painted monster comes first), and Barrel Lock-On turns the uppercut's barrel kick on. A barrel it carries and throws is launched by Melee (it asks `barrel.throw`); Melee asks it whether a hand is carrying (`hold.full`), so that hand can paint |
| RSQ Distance Grab (doors) | A hand Distance Grab carries with does not take a door. Distance Grab asks RSQML_DoorService (`door.touching`, `door.holding`): a hand on a door face does not walk-up grab, and its grip press is the door's. Distance Grab's palm angle (Palm Roll, Palm Tolerance) is the door's and the switch's palm too; without it, 90 and 30 degrees |
| RSQ SlowMo | Asked for the slow motion after a landed shove or butt strike (`rsm_pulse`) and for a launched barrel (`start.barrel`, `stop`). The F.E.A.R. window stays open only while SlowMo says it is slowing. The Ground Pound's and Clear Out's rings, the Ground Pound's cracks, rocks and dust wall, and the Headlock combo's flying monster read the world's speed from it |
| RSQ Score | Told which move touched a monster (the Headlock's "grab.hold" every 2 seconds, "shove", "hadouken", "wall", "pound" and the others) and sent the "F.E.A.R. Effect" award. Score can ask RSQML_Service which punch a blow was |
| RSQ VisualRewards | Draws the impact words (POW!, COUNTER!, FATALITY!) over a monster. Without it there are no words |
| RSQ Tactical Rig | An off grip press with the off hand in a rig holster region is never the Headlock's, and a hand in a holster region never starts a door hold or flips a switch. The Rig asks RSQML_DoorService whether a hand holds a door, and its keyring lifts a locked door through the door's own events (rsqml_doorgrab, rsqml_doorlift, rsqml_doorrel) |
| RSQ ShieldSaw | With the ShieldSaw in the off hand, an off grip press is the saw's (its hold-and-release throw), never the Headlock's |
| RSQ Grapple | No gun butt shove, and no two-hand move from Melee's own reader, while you climb, swing or reel on the rope, and for 9 tics after |
| RSQ Wheel | No gun butt shove, and no two-hand move from Melee's own reader, while the Wheel is open, and for 9 tics after |
| RSQ Miniboss | A miniboss with its "Can't Be Headlocked" on is refused by the Headlock as a boss is |
| BD22 VR Reloaded 2.0.4u or later (found by its class RSVR_MeleeYield, with Brutal Doom) | Melee does that pack's butt strike, pistol whip and VR punch (it asks `owns` and stands its own down), measured on its gun models, and Melee's own gun butt shove leaves those guns alone. On the first map with both loaded that pack's swing settings are copied into Melee's once. Melee's bare-hand look uses its FBX hand and its Hand Skin Tone |
| BD22 VR Reloaded 3.0.5.4 or later (it asks `fists`) | Melee Hands replace Brutal Doom's fists, and its LegenDoom mode carries the fists' legendary on Melee's gloves and reads their punches |
| BD22 VR Reloaded before 2.0.4u (no RSVR_MeleeYield) | Melee's gun butt shove stands down and that pack keeps its own strike. Melee only watches for its strike to ask for the slow motion |
| Brutal Doom | Its fists and anything made from them punch with Melee's reader (while Real Melee is on). Its barrels are launched like Doom's. The blood mist is Brutal Doom's own mist in the monster's blood colour. The shove's swing sound is Brutal Doom's |
| SuperPunchOut | Its boxing gloves (SPO_Glove) count as gloves here |
| Any mod, by name | `RSQML_Service` answers: `loaded`, `owns`, `fists`, the last punch (`punch.kind`, `punch.power`, `punch.speed` and the rest), `guard`, `guarded`, `headlock.claim`, `headlock.holding`, `headlock.by`, `headlock.shield`, `returned.by`, `launch.age`, `barrel.kicked`, `barrel.throw`, `fear`, `autopunch`, `dizzy`, and the menu's `menu.locked`. `RSQML_GCopyService` answers `reader`, `pair.reader` and `pair.ago` |

## Limits

- Out of VR no hand is read: nothing here happens.
- There are no keys and no weapon slot commands. The buttons read are fire and off-hand fire (held, to paint a barrel's target; the press is not taken), fire and alt fire of a hand (the Star Punch squeeze), the off grip by its raw key code, and for doors each hand's grip by its raw key code and Use. The grip is taken from the game only while that hand is on a door face; Use is never taken (Use at a door is still the game's own Use). Jump, crouch and the sticks are not read.
- There is no backhand, no kick, no open hand and no shove with an empty hand: only a gun in the main hand shoves.
- Jab and hook differ in sound and name only. The damage and the knock are the same.
- The gun butt shove and the butt strike do no damage.
- A gun in the off hand does nothing here, except BD22 VR Reloaded's pistol or revolver, which whips. It cannot paint: a barrel it whips flies the way the gun was moving.
- The gun butt shove does not happen with Doom's Fist, Brutal Doom's fists, BD22 VR's hands or any weapon flagged as melee in the main hand, and never lands while BD22 VR Reloaded is loaded with Brutal Doom.
- A fist on the far side of a wall from the monster does not land, and a hand pulled back out of a body is not a punch.
- A turn of more than 15 degrees in one tic (a snap turn) drops that tic of a punch; 8 degrees clears the shove's swing.
- The swat and the Hadouken take only a monster's own damaging missiles within 256 units of you.
- A barrel's target is painted only while the trigger is held: let go before the uppercut, the shove or the whip lands, or before the throw leaves the hand, and the barrel flies the way it was hit or thrown. The ring and a light buzz are the only cues; there is no sound.
- The Guard works only with the boxing gloves in the main hand and with Boxing Gloves or Slappers Only on. It does not stop a hazard with no attacker (slime, a crusher).
- Ground Pound and Clear Out take any fist: Brutal Doom's fists count while Real Melee is on; a saber, the ShieldSaw or a gun in either hand stops them.
- No Ground Pound around a grenade: never while either hand holds, draws or puts away a grenade (RSQ Grenade's, Brutal Doom's), during Brutal Doom's Toss Grenade, nor for 20 tics after a grenade was drawn from RSQ Tactical Rig's pouch, thrown or quick-thrown (the quick throw counts from its key press). A grenade throw's swing is never a pound.
- The Headlock does not take a boss, a player, or a monster heavier than Heaviest. A wall at your hand with no room for the monster ends the hold.
- The Headlock's grip, its throw, the gun butt shove and the two-hand moves are read only for the player at this machine.
- Without RSQ SlowMo the shove slows nothing and the F.E.A.R. window closes after 4 tics. It is never open longer than 5 seconds.
- With Slappers Only turned off, weapon pickups it removed from the current map do not come back.
- Only ordinary doors can be lifted: a door action with tag 0, taken from its front side, not one that is already moving (a door a Use press started in the last few tics is taken over). One held door per player.
- A hand carrying something for Distance Grab, holding a monster in the Headlock, or in a Tactical Rig holster never starts a door hold and never flips a switch. Any other hand does: empty, a fist or holding a gun.

## Credits

The full list, with every file and its source, is in **CREDITS.txt**.

- **presidentkoopa:** SuperPunchOut (the glove weapons, the Arcade punch reader, Star Punch's banking), BD22 VR
  Reloaded's butt strike (ported twice: the shove read at the hand, and since 2026-11-13 the butt strike, the pistol
  whip and the VR punch line for line, `zscript/rsqml/club.zs`), RSQ Distance Grab's Headlock and throw, RS Gestures' swing reader, and the sounds
  from his RS Combat FX and RS Ballistics. The FBX hand is Brutal Doom VR's free hand.
- **Ermac** (iAmErmac): the hand model (Rusted Legacy / Doom Force Unleashed, MIT; licence in
  `credits/Ermac_RustedLegacy_LICENSE.txt`) and the boxing glove mesh and fit (PunchOutVR / Virtual Punch Out).
- **The punch sounds** (the jab, hooks, uppercut, pistol whip, butt shove and the swing's whoosh, 2026-11-16): the
  owner's punch1-punch11, from **Streets of Rage 2** (Sega, 1992; owner 2026-11-17).
- **DerrickDavison** (Punch Out Doom): the star sound and the punch sound the Hadouken and the guard still use, through
  Virtual Punch Out. Punch-Out!! is Nintendo's.
- **Sergeant Mark IV** (Brutal Doom): the punch, kick and knock numbers, parsed, not shipped; its mist and sounds are
  played by name when it is loaded.
- **shezzor:** the community sprite sheet the hit sparks, dust and dizzy chicks are cut from (non-commercial).
- **kiddolink:** "VFX Hit Impact", the impact bursts (a paid pack, bought for this series).
- **Rebecca "ToxicFrog" Kelly:** Gun Bonsai (MIT), which RSQ Gun Bonsai VR extends.
- **id Software:** stock Doom's sounds played by name (the revenant's slap, the chat tick, the swing, the punch).
- **QuestZDoom** (Emawind and Team Beef): the engine and its VR hand API.

---
Written from the code at commit 50f608e63, 2026-11-27; the swat, the barrel target, the shove's barrel launch, the thrown barrel and the whipped barrel from the code as changed later that day.
