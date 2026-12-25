<p align="center"><img src="../design/readme_art/mods/slowmo_title.gif" alt="RSQ SlowMo"></p>

# RSQ SlowMo

Slow the world down while your hands stay quick. See the bullets coming, step out of their way, and take your shots. Dive in any direction and the whole room slows around you.

When a hit would kill you, you go **DOWN** instead of dying. Kill the monster marked as your target before time runs out and you get back up.

**[Download RSQ_SlowMo.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_SlowMo.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/slowmo/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [Works with](#works-with)
6. [For other mods](#for-other-mods)
7. [Limits](#limits)
8. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/slowmo/overview.gif" alt="Overview" height="44">

The world slows down while you, your hands and your guns stay at full speed. Cross your wrists in front of your face (or press its key) and it stays on until you cross them again. **Crisis Dive** throws you into a leap with the world at a tenth of its speed, and you hang in the air one and a half times as long to shoot (right grip + left stick click in RSQoopaControls). Light a **time smoke** from RSQ Tactical Rig's chest pocket and you get 15 seconds at a quarter speed that only your death or going DOWN can end. While it is slowed, monsters' bullets become rounds you can see and step out of. The game also slows on its own at big moments, other mods ask for it by name, and Be Quick or Be Dead (Last Stand in the menu, DOWN in the code) turns a monster's killing hit into 1 HP and a few seconds to kill a marked target and get up.

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/slowmo/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens | Needs |
|---|---|---|
| Cross your hands in front of your face: main hand at least 3 cm over on the off hand's side, hands within 16 cm of each other, 12 to 60 cm ahead of your eyes, between 40 cm below and 15 cm above eye level. Hold it for 12 tics (a third of a second) | Slow motion turns on and stays on. Do it again and it turns off. A sound plays and both hands rumble. The hands must come apart before the next cross counts, and 20 tics must pass | Wrist Cross: On (default) |
| Press the Slow Motion key (no key is bound until you bind one) | The same on and off as the wrist cross | Slow Motion Key trigger: On (default) |
| Start slow motion with less than 25 adrenaline | Nothing starts. A short low buzz in the main hand and the "oof" sound | Adrenaline: On (default), To Start 25 |
| Keep slow motion held on | The adrenaline meter drains. A full meter lasts 10 seconds. At zero slow motion ends, with the same lift sound and rumble in both hands as ending it yourself | Adrenaline: On (default) |
| Kill a monster, let an enemy round pass your head, or take damage | The meter gains 12, 4, or half the damage taken. Nothing is gained while slow motion is held on or a dive is in the air. A chime plays when it reaches full | Adrenaline: On (default) |
| Start a new game | The meter starts empty. It carries over from level to level | Adrenaline: On, Keep Adrenaline: On (defaults) |
| Press Crisis Dive while standing on the ground (no key is bound until you bind one) | You jump and are thrown the way the movement stick points, or the way you face with the stick centred. The world drops to a tenth of its speed until you land, die, 6 seconds pass, or the meter empties. Your own flight is slowed too, less than the world: to about a third of your speed at the default Hang, then divided by Crisis Dive Air Time (to about a fifth at its default 1.5). The arc keeps about the same shape and height: at 1.5 you stay in the air one and a half times as long as at 1 and land just as far. On flat ground with the defaults that is about 3 seconds in the air instead of 2, landing about 340 map units away | Crisis Dive trigger: On (default); 25 adrenaline with Adrenaline on; Crisis Dive Air Time 1.5 (default) |
| Press Crisis Dive in the air, ducked below three quarters of standing height, in deep water, or on a map that forbids jumping | Nothing, and no sound or rumble says why | |
| Press the key or cross your wrists while something else has slowed the world | Your held slow motion takes over, and the other slow motion's remaining time is dropped | |
| Walk, jump or fall while the world is slowed | Your own walking, jumping and falling slow as much as the world | Slow Me Too: On (default), Slow Me Too Strength 1 |
| Aim, fire and reload while the world is slowed | Full speed. Players and everything they carry are never slowed | |
| Stand within 3000 map units of anything while the world is slowed | It moves, animates and falls at the world's speed, and its sounds drop in pitch. Things farther away run at full speed | Range 3000, Sound Follows 1 (defaults) |
| Fire a rocket, plasma or any shot that flies | It flies at the world's speed and leaves a pale wake | Slow My Shots: On, Missile Wakes: On (defaults) |
| Fire a hitscan gun while the world is slowed | The shot lands at once and leaves a fading trail from muzzle to hit | Shot Trails: On (default) |
| Be shot at by a monster's hitscan while the world is slowed | The shot becomes a round you can see, flying at 14 map units a tic at the set world speed. Step out of its path and it misses. If it hits, it does the shot's damage | Dodgeable Bullets: On (default) |
| Lean your head 6 cm or more to one side, stick centred, as a slowed round or enemy bullet reaches you | A round passing on the side you leaned away from misses you | Lean Out of Bullets: On (default) |
| Let a round pass within 64 map units of your head | A whiz, or a crack inside 22 units, a short rumble in both hands, and 4 adrenaline | |
| Lose 75% of your max health in one tic to a legendary, a champion, a Boss or its thrall, a boss monster or a big demon; or to anything when the hit is an Arch-Vile's fire, throws you upward, comes from more than 60 degrees off your view, or takes your last armour | The world slows for 3 seconds. Never on a hit that kills you or while you are DOWN | Heavy Hit Slowdown: On (default) |
| Be within 2 metres of a barrel going off, kill 2 or more monsters with one barrel's blast, or set one barrel off with another | The world slows for 3 seconds (Blast Time) | Barrel Near You, Barrel Multi Kill, Chain Reaction: On (defaults) |
| Wait after the game slowed time by itself | The next automatic slow motion is refused for 25 seconds after the last one ended. Heavy Hit Slowdown does not wait and does not start the wait | Auto Cooldown 25 (default) |
| Look left of the score bar | A blue bar shows the adrenaline meter, with a white tick at the amount needed to start. Under it, while the game has slowed time by itself, a green bar counts down the real time left, with a word naming the cause | Stored Bar: On, Countdown Bar: On (defaults) |
| Take a killing hit from a monster | You go DOWN: held at 1 HP, the world at a twentieth of its speed, a DEATH IN clock of 9 real seconds (6 on the second DOWN, 3 from the third; without RSQ Score the count starts again each map). A heavy hit sound, ringing, and both hands rumble. The monster that downed you becomes the TARGET if it is within 1024 units, or in sight within 2048; otherwise a copy of it appears in view. The target is lit, 15% larger and has half again its health | Last Stand: On (default) |
| Take a killing hit from a fall, a crusher, your own shot, or something no monster set off | No DOWN. You die as usual | |
| Move and shoot while DOWN | You move at a third of your speed. Your own shots fly at full speed. Hits cannot kill you; only the clock can | |
| Look for the TARGET while DOWN | A crosshair sits on it when it is in sight within 38 degrees of your view. Within 75 degrees a trail of six chevrons at eye level leads to it. Farther round, a turn marker on a ring round your gaze points the way to turn (straight behind: at the bottom, pointing down). The world turns grey with a red tint | Grey World: On (default) |
| Hurt the TARGET, or one of up to ten other monsters in sight that carry a small white crosshair, while DOWN | The clock gains time: a whole small monster's or Lost Soul's health is worth 0.25 s, a bigger one's 0.5 s. The clock never goes above where the Clock row sets it (9 s), and still drains at a quarter speed at best | |
| Kill the TARGET while DOWN | You get up: health at 100%, 66% or 33% of max by how many times you have gone DOWN, both held guns' magazines filled, and by the third of the clock you were in (top, middle, bottom): invulnerable 5, 3 or 1 s, slow motion 3, 1.5 or 5 s, and armour raised to 100, 66 or 33 | |
| Let RSQ Companion's marine reach you while DOWN | DEATH IN stands still while he is on you and the bar fills at twice the speed it drains. Full, you get up, as if you had killed the TARGET in the third of the clock you were in when he reached you | He Revives You (RSQ Companion): On |
| Let DEATH IN reach zero | You take the killing blow | |
| Cross your wrists with Wrist Cross Bursts on | A 4 second slow motion that ends by itself, paid up front: 40% of a full meter (5 less for each level of RSQ Gun Bonsai VR's Adrenal card, never under 10) | Wrist Cross Bursts: On (default) |
| Hold slow motion on with Adrenaline off | It is free, and lets go by itself after 6 real seconds. Press again to end it sooner | Adrenaline: Off (default On), Slow Motion Length 6 |
| Reload a gun by hand | The world slows for 1.2 seconds. A reload that starts within 3 seconds of pressing a reload button gets none | Reload: On (default Off) |
| Let a monster's rocket or fireball come within 14 tics of hitting you, inside 400 units | The world slows for 0.7 seconds | Close Call: On (default Off) |
| Throw a hand grenade (Brutal Doom's or RSQ Grenade's), or fire BD22 VR's over-under 40 mm | When it goes off the world slows for 3 seconds | Grenade Blast, Over Under Blast: On (default Off) |
| Go DOWN with Lower View on | Your view and body ease down to 40% of standing height | Lower View: On (default Off) |
| Slow the world with Colour Drain on | Colours fade as the world slows, up to 35% at full depth | Colour Drain: On (default Off) |
| Type `netevent rsm_state` in the console | Prints the clock: on or off, the speed, how many things are slowed, the meter | |

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/slowmo/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
Options > Customize Controls > RSQ SlowMo

| Key | Default bind | Command |
|---|---|---|
| Slow Motion | none | `rsqsm_toggle` |
| Crisis Dive | none | `rsqsm_dodge` |
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/slowmo/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ SlowMo

| Option | Default | What it does |
|---|---|---|
|  |  |  |
| World Speed | 0.2 (0.05 to 0.95) | How slow the world goes. 0.25 is quarter speed. |
| **Slow Motion** | | |
| Adrenaline | On | Held slow motion burns a meter you refill with kills, near misses and hits taken. |
| Slow Me Too | On | Your walking and jumping slow with the world. Head and hands never do. |
| Wrist Cross | On | Cross your wrists in front of your face to start or stop slow motion. |
| Haptics | On | Rumble for slow motion. |
| BE QUICK OR BE DEAD |  |  |
| Last Stand | On | A killing hit leaves you DOWN at 1 HP. Kill your marked targets to get up. |
| Test and Debug | (page) | Every trigger, Be Quick or Be Dead, raw numbers and the debug log. |
| Reset All | (button) | Puts every RSQ SlowMo setting back to its default. Asks first. |

<details><summary>RSQ SlowMo: Test And Debug (118 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Slow Motion Key | (key) | The key that starts and ends your slow motion. |
| Crisis Dive Key | (key) | The key for the Crisis Dive: a leap with the world slowed. |
| Crisis Dive Air Time | 1.5 (1 to 3) | How many times longer the dive stays in the air than at 1. It lands just as far. |
| Dodgeable Bullets | On | Enemy bullets become slow rounds you can see and dodge. |
| Countdown Bar | On | A bar that counts down the real time left in a slow motion. |
| Heavy Hit Slowdown | On | A heavy hit (from a big demon, a Boss, a champion) slows the world for a moment. |
| **Slow Motion** | | |
| Slow Motion Length | 6 (1 to 30) | With Adrenaline off, your held slow motion lets go after this many real seconds. |
| Lean Out of Bullets | On | Leaning out of a slowed round's path makes it miss. |
| Slow My Shots | On | Anything you fire that flies (rockets, plasma) slows too. |
| Smooth Walkers | On | Nearby walkers move a little every tic instead of in steps. |
| Keep Adrenaline | On | The adrenaline meter carries over to the next level. |
| Yield to Other Mods | On | Stand down when another slow motion mod (Bullet Time X, RS_SlowMo) is loaded. |
| Ease In | 0.15 (0 to 1) | Seconds to slow down over. |
| Ease Out | 0.4 (0 to 2) | Seconds to come back to full speed over. |
| Range | 3000 (1000 to 8000) | Map units around a player that slow. |
| Out Of Sight: Things Step | On | While time is slow, things no player can see take their steps a few tics apart instead of gliding. Nothing to see; less work. Off: as before. |
| Sound Follows | 1 (0 to 1) | How far slowed things' sounds drop in pitch. |
| Round Speed | 14 (4 to 40) | A dodgeable round's speed at the set world speed, map units per tic. |
| Slow Me Too Strength | 1 (0 to 1) | How much of the world's slowing you take with Slow Me Too: 1 as slow as the world, 0 none. |
| Auto Cooldown | 25 (0 to 60) | Seconds after an automatic slow motion before the next automatic one may start. |
| **Look** | | |
| Color Drain | On | Colors drain while time is slowed. |
| Color Drain Amount | 0.35 (0.05 to 1) | How much color goes at full depth. |
| Shot Trails | On | Your shots leave a fading trail. |
| Missile Wakes | On | Slowed missiles leave a wake. |
| Wakes Only In View | On | Wakes only for missiles in front of you. Turn toward one and its trail starts fresh. |
| Stored Bar | On | The adrenaline meter's bar: fills as you earn, drains as you spend. |
| Bar Animation | On | The countdown bar's sweeping band, breathing edge and refill glint. |
| Bar Color | Teal | The countdown bar's color. |
| Bar Size | 1.5 (0.5 to 2.5) | The countdown bar's thickness. |
| **Crisis Dive** | | |
| World Speed | 0.1 (0.05 to 0.95) | The world's speed through a Crisis Dive. |
| Leap | 16 (0 to 40) | The leap's push the way the stick points (0 is the jump alone). |
| Dive Lift | 3 (0 to 12) | Upward speed added to the jump, for a higher, longer arc. |
| Dive Burst | 8 (0 to 30) | Extra speed at the start that bleeds off quickly. |
| Hang | 0.5 (0 to 1) | How much of the world's slowing your dive takes. |
| **Your Triggers** | | |
| Slow Motion Key | On | Your bound Slow Motion key starts slow motion. |
| Crisis Dive | On | Your bound Crisis Dive key starts a dive. |
| Wrist Cross Bursts | On | The wrist cross starts a 4 second burst instead of toggling. |
| Burst | On | The wrist cross's 4 second burst can start. |
| Wheel | On | Opening RSQ Wheel slows the world. |
| Gun Butt Shove | On | RSQ Melee's gun butt shove slows the world. |
| Cigarette | On | RSQ Tactical Rig's cigarette slows the world. |
| Saber Parry | On | RSQ Saber's perfect parry slows the world. |
| Force Speed | On | RSQ Saber's Force Speed slows the world. |
| ShieldSaw Block | On | RSQ ShieldSaw's perfect block slows the world. |
| Quick Grenade | On | A Quick Grenade throw slows the world so you can shoot it in the air. |
| Training Remote | On | Each training remote bolt you deflect, and the remote knocked down, slows the world. |
| Wrist Gap | 0.16 (0.08 to 0.3) | How close the wrists must come for the wrist cross, meters. |
| Wrist Hold | 12 (4 to 35) | Tics to hold the wrist cross. |
| **Automatic Triggers** | | |
| Boss | On | A Boss's slow window, and a Boss landing. |
| Close Call | Off | A rocket or fireball about to hit you up close slows the world for a moment. |
| Reload | On | A reload by hand buys a moment of slow motion. A reload from the Reload button does not. |
| Reload When | Always | Reload slow motion always, or only at low health. |
| Reload Length | Whole Reload | How long a reload's slow motion lasts. |
| Reload Hands | Main Hand | Whose reload counts: either hand, one hand, or both at once. |
| Grenade Blast | On | A grenade's blast slows the world. |
| Over Under Blast | On | The over-under 40 mm's blast slows the world. |
| Locked Barrel | On | A locked barrel throw or uppercut landing on its monster slows the world. |
| Barrel Multi Kill | On | One barrel's blast killing 2 or more monsters slows the world. |
| Chain Reaction | On | A barrel's blast setting off another barrel slows the world. |
| Barrel Near You | On | Any barrel going off within 2 m of you slows the world. |
| Grapple Slam | On | The grapple's air spike landing slows the world. |
| Score | On | RSQ Score's big moments and hit stop slow the world. |
| Score New Life | On | An RSQ Score life spent or earned slows the world. |
| Gun Bonsai VR | On | Gun Bonsai VR's Adrenaline, Showdown and Time Dilation upgrades slow the world. |
| Other Mods | On | Any other mod's slow motion request. |
| Reload Time | 1200 (300 to 3000) | A reload's slow motion with Fixed Time, in milliseconds. |
| Close Call Time | 700 (300 to 2000) | How long a Close Call's slow motion holds, in milliseconds. |
| Blast Time | 3000 (300 to 3000) | How long a blast's slow motion holds, in milliseconds. |
| Low Health At | 25 (5 to 75) | The health line for Reload When set to Low Health. |
| **Heavy Hits** | | |
| Heavy Hit Size | 75 (10 to 100) | What one tic's damage must add up to, in percent of your max health. |
| Arch-Vile Blast | On | An Arch-Vile's flame attack counts as a heavy hit. |
| Blasted Off Your Feet | On | A hit that throws you up counts as a heavy hit. |
| Hit From Behind | On | A hit from behind you counts as a heavy hit. |
| Armor Broken | On | A hit that takes your last armor counts as a heavy hit. |
| Cooldown | No Limit | How often Heavy Hit Slowdown may fire. |
| **Last Stand** | | |
| Music | On | The red alert music loop while you are DOWN. |
| Sounds | On | A heavy hit and ringing as you go down, a heartbeat, a relief when you get up. |
| Reverb When Down | On | The room's echo on every sound is held off until you are DOWN. |
| Clock | 9 (2 to 30) | The real seconds the DEATH IN clock starts at. |
| Slowest Clock Drain | 0.25 (0 to 1) | Bought time pours in, but the clock still drains at least this fast. |
| Time Small | 0.25 (0 to 10) | Seconds a whole humanoid, Imp or Pinky's worth of damage buys. |
| Time Lost Soul | 0.25 (0 to 10) | Seconds a whole Lost Soul buys. |
| Time Big | 0.5 (0 to 20) | Seconds a whole bigger monster buys. |
| Time Biggest | 0.5 (0 to 30) | Seconds a whole Cyberdemon or Spider Mastermind buys. |
| Invulnerable Top | 5 (0 to 30) | Seconds invulnerable after getting up from the clock's top step. |
| Invulnerable Middle | 3 (0 to 30) | Seconds invulnerable after getting up from the clock's middle step. |
| Invulnerable Bottom | 1 (0 to 30) | Seconds invulnerable after getting up from the clock's bottom step. |
| Slow After Top | 3 (0 to 30) | Seconds of slow motion after getting up from the clock's top step. |
| Slow After Middle | 1.5 (0 to 30) | Seconds of slow motion after getting up from the clock's middle step. |
| Slow After Bottom | 5 (0 to 30) | Seconds of slow motion after getting up from the clock's bottom step. |
| Armor Top | 100 (0 to 100) | Armor percent you get up with from the top step when nothing is banked. |
| Armor Middle | 66 (0 to 100) | Armor percent you get up with from the middle step when nothing is banked. |
| Armor Bottom | 33 (0 to 100) | Armor percent you get up with from the bottom step when nothing is banked. |
| Bank Armor Cap | 250 (0 to 500) | The bank pays armor up to this. |
| Turn Marker | Chevrons | The marker style pointing to a target off your view. |
| Red Map | On | The map turns deep blood red while you are DOWN. |
| Lower View | Off | Your view drops while you are DOWN. |
| Panel Size | 1 (0.5 to 1.8) | The size of the DEATH IN panel and its edge arrows. |
| Target Lines | Icon | Each target line shows the target's icon or its name. |
| Clock Entrance | Sink | How the DEATH IN panel comes on screen. |
| Entrance Size | 1.6 (1 to 3) | The panel's size as it enters, times its resting size. |
| Slow Fall | On | You go down in slow motion, the view easing down. |
| Gray World | On | The world goes gray (your view only) while you are DOWN. |
| Fade | 1 (0 to 3) | How long the gray takes to come in and to go. |
| Fog Tint Strength | 0.6 (0 to 1) | How deep the fog color lies over the gray. |
| Fog Color | Bone White | The fog's color while you are DOWN. |
| Room in Color | Small Rooms | Your targets' room stays in color. |
| DarkDoomZ | Black | DarkDoomZ's darkness while you are DOWN. |
| **Lean and Walkers** | | |
| Lean Needed | 0.06 (0.02 to 0.3) | How far the head must lean off its baseline, meters. |
| Lean Baseline | 2 (0.5 to 6) | The lean baseline follows the head over this long. |
| Smooth Range | 1024 (256 to 4096) | Smooth Walkers' range in map units. |
| Smooth Walkers | 12 (1 to 32) | Smooth Walkers moves the nearest this many walkers. |
| **Adrenaline** | | |
| To Start | 25 (0 to 100) | Adrenaline needed to start slow motion. |
| Shove Cost | 10 (0 to 50) | Adrenaline a gun butt shove's slow motion takes. With less in the meter the shove still lands, with no slow motion. A kill gives 12. 0: free. |
| Full Meter | 10 (3 to 30) | A full meter lasts this many seconds. |
| Per Kill | 12 (0 to 50) | Adrenaline earned per kill. |
| Per Near Miss | 4 (0 to 20) | Adrenaline earned per near miss. |
| Debug Log | Off | Logs every trigger to the console: its name, the tic and what happened. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/slowmo/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| RSQ Wheel | Opening the Wheel can hold slow motion on (Wheel row), and closing it ends it. It needs and spends adrenaline like the key. With Adrenaline off, Slow Motion Length does not apply to it |
| RSQ Melee | Its gun butt shove is never refused for time (Gun Butt Shove row). Its launched barrel asks for a 3 second slow and ends it by name. Its hit sparks slow with the world; its dizzy stars do not |
| RSQ Tactical Rig | The cigarette's slow motion is kept to its own end: only your death or going DOWN ends it, and what is left carries into the next level. If the Rig asks, you walk and your shots fly at full speed while it lasts. Other slow motion started during a smoke is added after it. Getting up from DOWN in the top third tells the Rig, through the DOWN join |
| RSQ Saber | A perfect parry, Force Speed and the training remote each slow the world and are never refused for time (Saber Parry, Force Speed, Training Remote rows) |
| RSQ ShieldSaw | A perfect block slows the world and is never refused for time (ShieldSaw Block row). Its bash burst slows with the world |
| RSQ Grenade | A Quick Grenade throw and the Skeet Window slow the world (Quick Grenade row). Its grenade's blast counts for Grenade Blast. Its blasts slow with the world. Its barrel runs at full speed while whole and slows once it dies. Getting up from DOWN in the top third tells Grenade, through the DOWN join |
| RSQ Score | Its big moment and hit stop are automatic triggers (Score row). A life spent or earned asks for a slow motion (Score New Life row). DOWN reads its lives: a life spent sets the DOWN count back to 0. Killing the TARGET sends the Revenge award. The DOWN panel takes Score's monster names and its font. The bars sit beside Score's bar. A claw dodged by leaning is reported to Score |
| RSQ Gun Bonsai VR | **Not available now** (RSQ Gun Bonsai VR no longer unlocks these, 2026-11-25; the meter, depth and drain are this mod's own rows). As written before: Longer makes the burst 5, 6 or 8 s and the meter last 25% longer a level. Deeper slows the world further (x0.8, 0.6, 0.4). Cheaper spends the meter 20% slower a level. Lean Out of Bullets works only once Lean Dodge is learned, and its menu row is greyed until then; at level 2 a lean also dodges a claw. Matrix raises Colour Drain to 85% while its row is on. Its Adrenaline, Showdown and Time Dilation pulses are automatic triggers (Gun Bonsai VR row). It can add to the meter |
| RSQ Miniboss | Its landing asks for a slow with no cooldown (Boss row). Its Boss and thralls count for Heavy Hit Slowdown, and during a Bossfight every heavy hit fires. In a fight the DOWN target is a living thrall, else the Boss, and it is not boosted. It asks for edge arrows. With it loaded the bars take its Meter Size, not Bar Size |
| RSQ Distance Grab | A locked barrel that lands on its monster and goes off slows the world (Locked Barrel row) |
| RSQ Grapple | Asks for its kick chain's slow motion, more time on a running one, the Grapple Slam slow (Grapple Slam row), and your own movement at full speed for a moment. Its spike fire slows with the world |
| RSQ VisualRewards | Shows the REVIVE banner and the MAGS REFILLED line, plays the DOWN music, holds the TARGET and "+N SEC" words over monsters, and banks kill bits as armour for getting up, up to 250, in place of the 100, 66 or 33 (Kill Rewards). Its glyphs draw the cause word under the countdown bar. Its level up pulse counts as Other Mods |
| RSQ Glow In The Dark | Turns the map red while you are DOWN (Red Map row). Fog Colour: Complementary takes the opposite of its glow colour in each room |
| DarkDoomZ | While you are DOWN its mode is set to DarkDoom Black (or Classic) and put back after. Single player only |
| RSQ Environment | Its Room Echo is held off while you stand and let through while you are DOWN (Reverb When Down row) |
| LegenDoom | The DOWN target is made a legendary. A legendary's hit counts for Heavy Hit Slowdown |
| Champions | The DOWN target is a champion made by Champions itself; the monster that downed you is swapped for a champion copy. A champion playing dead at 1 HP counts as killed. A champion's hit counts for Heavy Hit Slowdown |
| Brutal Doom, BD22 VR Reloaded | Its bullets, fired as fast small projectiles, are slowed to the round speed and can be leaned out of. Its reload states, hand grenade, over-under grenade and barrel are known by name. DOWN's heartbeat uses its heartbeat sounds when the Sounds row is off |
| Bullet Time X, RS_SlowMo | SlowMo stands down and does nothing while either is loaded, unless Yield to Other Mods is off |
| Any other mod | A plain `rsm_pulse` it does not recognise is an automatic trigger under the Other Mods row |

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="for-other-mods"></a><img src="../design/readme_art/heads/slowmo/for-other-mods.gif" alt="For other mods" height="44">

Everything is asked by name. Nothing links.

**Network events** (`netevent <name> <args>`):

| Event | What it does |
|---|---|
| `rsm_toggle` | Slow motion on or off. First argument 1 is the wrist cross; any other (2 is this mod's key, or none) is the key |
| `rsm_on` | Hold slow motion on (the Wheel's row and rules) |
| `rsm_off` | Let held slow motion go. Never refused |
| `rsm_pulse <ms> <speed %>` | Slow for that long at that speed. Longer wins, slower wins. 30 ms to 30 s, 5% to 100%. Refused while slow motion is held on |
| `rsqsm_start:<who> <ms> <speed %> <flags>` | The named door: 0 ms is 4 s, 0% is World Speed, flags 1 is automatic. Under the Other Mods row |
| `rsqsm_burst` | The wrist cross's 4 second burst |
| `rsqsm_dodge` | The Crisis Dive |
| `rsm_state` | Prints the clock |
| `rsqml_fear`, `rsqtr_cigslowmo`, `rsqgn_skeetslowmo`, `rsqgn_quickslowmo`, `ubqs_remoteslowmo` | Sent on the same tic as an `rsm_pulse`, each names that pulse as Melee's shove, the Rig's cigarette (third argument: move at full speed), Grenade's Skeet Window, its Quick Grenade, or the Saber's training remote |

**The service `RSQSM_Service`, `GetInt`:**

| Request | Answer |
|---|---|
| `slowmo.active`, `active` | 1 while the world is slowed or easing, else 0 |
| `scale` | The world's speed in thousandths (1000 is full speed) |
| `running` | 1 while something still asks for slow motion, 0 once it only eases back |
| `trigger.auto` | 1 an automatic trigger slowed the world, 0 a deliberate one, -1 nothing |
| `trigger.score` | 1 while the running pulse is Score's own, 0 another's, -1 nothing |
| `adrenaline`, `adrenaline.add` | The meter, 0 to 100; the second adds intArg first |
| `countdown` | Real tics until full speed, -1 when nothing is slowed |
| `start`, `start.auto` | Slow motion by name (stringArg), intArg ms, doubleArg speed: 1 let in, 0 refused. The second is automatic |
| `start.bossfight` | Miniboss's landing: automatic, the Boss row, no shared cooldown |
| `start.barrel` | An automatic slow named BARREL (3 s by default), no shared cooldown |
| `start.reward` | stringArg `life.used` (5 s) or `life.up` (2.5 s): Score's life slow motion |
| `stop` | Ends the running pulse if its name is stringArg |
| `g2.slow`, `g2.addtime`, `g2.slam`, `g2.fullspeed` | Grapple's: a slow of intArg tics, more time on the running one, the Grapple Slam slow, the player's own movement at full speed |
| `arrow.add`, `arrow.clear` | A HUD edge arrow pointing at objectArg (key stringArg, colour intArg, size doubleArg), and taking it off. At most 32 |
| `down`, `down.hold` | 1 while player intArg is DOWN |
| `down.any` | 1 while any player is DOWN |
| `down.left` | Real tics left on DEATH IN, -1 when not DOWN |
| `down.redmap` | 1 while the player at this screen is DOWN with Red Map on |
| `down.count`, `down.uphealth` | The DOWN count, and the health he would get up with in thousandths of max |
| `down.owed`, `down.killed` | Kills owed and made in this DOWN, -1 when not DOWN |
| `down.mark` | 1 while objectArg is a living DOWN target |
| `down.target` | 0 when objectArg is not a DOWN target, else 1 to 3: the third of the clock its player is in (3 is the top) |
| `down.bank` | Banks doubleArg of stringArg `health` or `armor` for player intArg: 1 banked |

`GetIntUI` answers `countdown`, `countdown.bottom` (the screen row under the bars), `menu.locked` with `LeanDodge`, and the `down` requests. `GetObject` always answers null. `GetString` and `GetDouble` answer nothing.

**Joining DOWN:** every service whose class name contains `RSQDownJoin` is told, through its `GetInt`: `down.start`, `down.target`, `down.time`, `down.revenge`, `down.up`, `down.revive` (top third only) and `down.fail`.

A mod's own effect that keeps its own clock asks `scale` each tic and slows itself.

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/slowmo/limits.gif" alt="Limits" height="44">

- Neither key has a default bind. Until you bind one, the wrist cross is the only way to start slow motion yourself.
- No trigger, grip, Use or jump button is read. The code reads the reload buttons (to tell a button reload from a hand reload) and the movement stick (the dive's direction, and to tell a lean from walking).
- While slow motion is held on, every pulse and the burst are refused: nothing stacks on a held slow motion.
- There is one clock and one adrenaline meter for the whole game, shared by all players.
- A level never starts slowed.
- At most 4000 things are slowed at once, and only those within Range of a player.
- Melee attacks, hitscans with a reach of 128 units or less, and players' shots never become rounds.
- The series' own hand-held things (classes named RSQ, UBQS, SSQ) are never slowed, except the listed blasts, sparks and fires left in the level.
- A reload's slow motion lasts 10 seconds at most.
- Close Call watches only missiles slower than 40 units a tic that no player fired.
- The Crisis Dive lasts 6 seconds at most. At Crisis Dive Air Time 3 a dive with the other defaults lands just inside that on flat ground (5.9 seconds); more Dive Lift or Hang ends it in the air.
- With Adrenaline on the meter drains by real time through a dive, so a longer Air Time spends more of it: on flat ground with the defaults about 20 at Air Time 1, 30 at 1.5 and 60 at 3. A dive started with less ends in the air when the meter empties.
- While another slow motion mod is loaded and Yield to Other Mods is on, nothing here runs, DOWN included.
- DOWN does not start while something else already holds you at 1 HP with the engine's buddha flag.
- Without RSQ Score the DOWN count goes back to 0 at each new map; with it, only a Score life spent sets it back.
- The DOWN panel, crosshairs, grey world and arrows are drawn only for the player at this screen. The DarkDoomZ change is single player only.
- The bars and the DOWN panel are not drawn over a menu or the automap.

<p align="center"><img src="../design/readme_art/mods/slowmo_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/slowmo/credits.gif" alt="Credits" height="44">

The full list, with every file and licence, is in **CREDITS.txt**.

- **presidentkoopa:** the design (his RS_SlowMo's events, settings and standing down for another slow-motion mod), the
  round's tracer mesh and the near-miss whiz and crack recordings from his RS_Ballistics.
- **coldcite** (Top HP Bars 1.04): the countdown bar's style.
- **Jimmy** (RSQ Score's combo font, carried from ijon's Dakka) and **Zedas** (JFO, in Blackmore1014's "JDUI Brutal Doom
  Ultimate Edition"): DOWN's panel lettering.
- **id Software:** the stock Doom sounds the clock plays, from the IWAD (not shipped).
- **Generated for this pack:** DOWN's sounds (synthesized, no samples), the round's placeholder sprite, the crosshair
  icons, turn markers and trail chevrons.
- **Xortts' Bullet Time X:** nothing taken; SlowMo only recognises it so the two never compound.
- **QuestZDoom** (Emawind and Team Beef): the engine and its hand-pose API.

Written from the code at commit 1a846b85c, 2026-11-27.
