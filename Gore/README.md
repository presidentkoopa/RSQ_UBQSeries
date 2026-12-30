<p align="center"><img src="../design/readme_art/mods/gore_title.gif" alt="RSQ Optimization"></p>

# RSQ Optimization

Brutal Doom, just as brutal, for far less work. The blood, limbs, sparks, smoke and fire still look like Brutal Doom's, but they are drawn in a much cheaper way, so big fights stay smooth.

There is nothing to press. In a 100-monster fight on the test rig, the gore alone ran at 71 to 75 frames a second where Brutal Doom's own ran at 46 to 56.

**[Download RSQ_Optimization.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Optimization.pk3)**. It is for Brutal Doom 22, with or without XMVE. Without Brutal Doom it has little to do.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/gore/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [How to play](#how-to-play)
3. [Keys](#keys)
4. [Options](#options)
5. [RSQ FX](#rsq-fx)
6. [Monster Rounds](#monster-rounds)
7. [Works with](#works-with)
8. [Limits](#limits)
9. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/gore/overview.gif" alt="Overview" height="44">

Brutal Doom 22 and XMVE, just as brutal, at a fraction of the cost. RSQ Optimization takes Brutal Doom's throwaway effects over by name as they spawn, without editing either mod, and replays
them from Brutal Doom's own frames, sounds and decals. The gore: blood sprays, mist and jets are replayed by light
visual effects instead of actors; the blood that stays is kept but never ticks; meat and limbs fly as Brutal Doom's do,
then rest, the oldest recycled past a cap; a death's whole spray is replayed in one call; and XMVE's head and leg hit
targets become one sensor each in RSQ Score. The rest of Brutal Doom's effects (RSQ FX, below): bullet impacts, the
flares, sparks and flames of map decorations (made only in sight), and a fight's flame trails, sparks, smoke and
debris. Monster bullets fly cheaply until Brutal Doom's own bullet takes each hit (Monster Rounds, below), and monster
hitscans become rounds you can dodge. In a 100-monster fight on the test rig the gore alone ran at 71-75 fps where Brutal Doom's own ran at
46-56. Every part is on by default and has its own switch.

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/gore/how-to-play.gif" alt="How to play" height="44">

| Do this | What happens | Needs |
|---|---|---|
| Shoot a Brutal Doom or XMVE monster | Brutal Doom's hit blood plays: its sound, its spray, its mist and arterial jets, drawn from Brutal Doom's own frames by visual effects that are not actors. A drop that lands leaves Brutal Doom's floor spot where and when it would have; one that hits a wall paints Brutal Doom's decal | Brutal Doom 22; Gore Takeover: On (default) |
| Stand by a hit | Brutal Doom's blood splashes on your view | Screen Blood: On (default) |
| Kill one | Its death plays as Brutal Doom's or XMVE's does, its whole spray replayed in one call. Its meat and limbs fly and land as Brutal Doom's, still shootable and kickable, then rest; past the cap the oldest go | Gore: All (default); Some keeps every second piece, None none |
| Let blood land on the floor or ceiling | Brutal Doom's spots, pools and ceiling spots stay, never ticking, still carried by lifts. A spot inside or near one of its colour grows it instead of adding another. Past the cap the oldest floor spot is painted onto the floor where it lies, in Brutal Doom's own picture, size and colour, and stays as paint: no actor, one flat sheet for a whole stretch of floor | Blood That Stays: All (default); Merge Spots: On (default); Paint Old Blood: On (default) |
| Let blood land on the floor, with Paint As It Lands on | Once a spot has shown and its pool has stopped growing it is painted where it lies and Brutal Doom's model is hidden, so every floor spot wears the same look as RSQ Droplets' blood (Wet Blood, Neon Blood, Living Pools, Fresh and Dried, set on RSQ Droplets' page; its defaults without it). The hidden spot still merges, grows (and is painted again, larger) and smears boots | Paint As It Lands: On (default) |
| Watch BD's blood while it lands and grows, on slopes, 3D floors and ceilings | BD's own spot, pool and footprint models wear RSQ Droplets' wet, neon and ripple look too, so they match the painted blood (they never dry: only painted blood keeps its age) | RSQ Droplets' Wet Blood, Neon Blood |
| Stand under a ceiling spot | Blood drips from it as Brutal Doom's does, and a drip that lands leaves its spot | Ceiling Drips: On (default) |
| Walk through blood | Bloody boots, as Brutal Doom gives them: to the player the spot saw first | Smear Everyone: Off (default); On gives them to every player who walks through |
| Shoot an XMVE monster's head or legs | RSQ Score judges the hit with one head sensor and one leg sensor on the monster instead of XMVE's helper actors | RSQ Score; XMVE Hit Sensors: On (default) |
| Shoot a wall, floor or ceiling | Brutal Doom's bullet impact plays: its sound, its sparks, smoke and flares on its tics, and its bullet hole where Brutal Doom's would land, for as long. On water, nukage, slime, blood, lava, grass and sand its splashes play. Drawn by visual effects that are not actors; see [RSQ FX](#rsq-fx) | Brutal Doom 22; Bullet Impacts: On (default) |
| Walk the map | The flares, sparks, smoke and torch flames of its decorations are Brutal Doom's own wherever a player could see them; out of sight they are not made at all | Decorations: On (default) |
| Fight with fire, rockets and plasma | Brutal Doom's flame trails, sparks, smoke, explosion debris and fireball trails that fly clear of what spawned them play on Brutal Doom's tics from its own frames, flown as the engine flies them, by visual effects that are not actors; flares that sit on a rocket or an explosion stay Brutal Doom's own. Nothing is culled by sight | Fire And Smoke: On (default) |
| Get shot at by Brutal Doom's or XMVE's monsters | Their bullets look and hit as Brutal Doom's: far from you they fly on one trace a tic, and Brutal Doom's own bullet takes over before each hit and near you; see [Monster Rounds](#monster-rounds) | Monster Rounds: On (default) |
| Get shot at with nothing in hand that could stop a bullet (no ShieldSaw out, no free fist, nothing held) | Near you too the bullets fly as rounds, and Brutal Doom's own bullet takes over the tic before it would touch you: every hit is still Brutal Doom's. Draw the shield, free a fist or pick something up and every bullet near you is Brutal Doom's own again from the next tic | Rounds Near You: On (default) |
| Get shot at by a monster with a hitscan (BD's vanilla-variant monsters, other mods) | The shot flies as a visible round; step off its line before it arrives and it misses. Where it lands, its shooter fires the same hitscan, so its damage, puff and blood are the engine's | Hitscans Become Rounds: On (default) |
| Fight lost souls | Their flame trails play from Brutal Doom's own frames, on its tics, as visual effects that are not actors. A trail that sits inside the soul's own sprite can be drawn a little differently (the owner accepted it); one fired with a speed stays Brutal Doom's own | Lost Soul Trails: On (default) |
| Shoot a big monster in the head (a knight, a baron, an arch-vile, a revenant, a mancubus, a Cyberdemon) | Brutal Doom's head hitbox takes the shot and its head-shot damage plays exactly as before; while the monster stands still its hitbox rests, and it follows again the tic after the monster moves or turns | Park Head Boxes: On (default) |
| Turn Gore Takeover off | Brutal Doom's own gore runs exactly as before | Gore Takeover: Off |

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/gore/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/gore/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Optimization

| Option | Default | What it does |
|---|---|---|
| Gore Takeover | On | Takes Brutal Doom's blood and gore over with the same look at a fraction of the cost; Off is Brutal Doom's own gore. |
| Gore | All | A death's meat and limbs: All every piece, Some every second one, None none. |
| Spray And Mist | All | Blood sprays, mist and jets on your screen only: All is Brutal Doom's look, Some half, None a puff and one drop a hit. |
| Blood That Stays | All | Floor blood left where drops land: All keeps every spot, Some fewer, None lets each fade after a few seconds. |
| Paint Old Blood | On | When the floor can hold no more blood spots, the oldest is painted onto the floor and stays; Off removes it. |
| Paint As It Lands | On | Each floor spot is painted onto the floor as soon as it has landed, with RSQ Droplets' wet, neon and drying look. Off: only when the floor is full. |
| Ceiling Drips | On | Blood drips from ceiling splats. |
| Screen Blood | On | Blood splashes on your view when you stand by a hit. |
| Bullet Impacts | On | Bullet hits on walls, floors and ceilings play Brutal Doom's sparks, smoke and bullet holes at a fraction of the cost; Off is Brutal Doom's own. |
| Decorations | On | The flares, sparks, smoke and torch flames of the map's decorations exist only where a player could see them; Off is Brutal Doom's own. |
| Fire And Smoke | On | The flame trails, sparks, smoke and debris of a fight that fly clear of what spawns them play as light visual effects with the same look, never culled; Off is Brutal Doom's own. |
| Monster Rounds | On | Monster bullets fly on one trace a tic and Brutal Doom's own bullet takes over just before each hit, so every hit is Brutal Doom's; Off is Brutal Doom's own the whole way. |
| Hitscans Become Rounds | On | A monster's hitscan flies as a visible round you can step away from, as in NoMoreHitscans; Off fires it instantly, as the engine does. |
| Rounds Near You | On | Near you a monster bullet stays a light round unless you could block, swat or catch it (the ShieldSaw out, a free fist, a held thing); every hit is still Brutal Doom's. Off: Brutal Doom's own bullet within Hand Back Distance. |
| Lost Soul Trails | On | Lost souls' flame trails play as light visual effects with Brutal Doom's frames; the look can differ a little where a trail sits inside the soul. Off is Brutal Doom's own. |
| Park Tokens | On | Brutal Doom's hidden counters on every monster and corpse stop ticking; they work exactly as before. Off is Brutal Doom's own. |
| Park Still Things | On | Grass, trees, wrecks, torches, lanterns and pickups that only stand there stop ticking until hit, moved or picked up; torches and lanterns still flicker. Brutal Doom's, and the scenery of the other games it knows. Off is the game's own. |
| Park Unseen Emitters | On | Lamps, burning tires, barrels and pickups that keep spawning flares rest where no player could see them, and wake in sight. Off is Brutal Doom's own. |
| Sleep Through Rests | On | Resting gibs, casings, blood and dust sleep until their frame runs out, then go on as before. Brutal Doom's, and the other games it knows. Off is the game's own. |
| Park Head Boxes | On | Head hitboxes (Brutal Doom's, Venturous' and DN3DooM's) rest while their monster stands still and follow it again the moment it moves; head shots count exactly as before. Off is the game's own. |
| Skip Unseen Effects | On | Smoke, sparks, rain and splashes that no player could see are not made, and what makes them rests until you are near or it is in sight. For the games not built on Brutal Doom. Off is the game's own. |
| Light Gun Smoke | On | Wardusted's gun smoke is drawn with a few light sprites instead of hundreds of objects; it looks a little simpler up close. Off is the game's own. |
| Light Blood And Sparks | On | Blood splashes, acid drops, small trails and, in Aliens Eradication, the smallest bits of meat you can see are drawn with light sprites: same pictures, timing and colour. In Golden Souls, Castlevania, Aliens Eradication and others not built on Brutal Doom. Off is the game's own. |
| Rest Idle Monsters | On | A monster that has not noticed anyone, is far away and out of every player's sight looks for you about four times a second instead of every tick. Near, in sight, hit or awake it is the game's own. For the games not built on Brutal Doom. |
| Skip Unheard Signals | On | In Aliens Eradication every alien sets off a hidden blast each few steps to call marines and turrets. Where nothing could hear it, it is left out. Off is the game's own. |
| Sleep Carried Things | On | Everything you and the monsters carry ticks, though most of it does nothing by itself; that stops. Weapons, keys, powers and armor work exactly as before. For the games not built on Brutal Doom. Off is the game's own. |
| Light Fire Sky | On | Doom 64: Unseen Evil works out its burning sky cell by cell, on every map, seen or not. This shows the same fire from ready-made frames where the sky burns, and stops it everywhere else. Off is the game's own. |
| Test and Debug | (page) | Blood level, particle budgets, the frame-time guard, residue budgets and the debug log. |
| Reset All | (button) | Puts every RSQ Optimization setting back to its default. |

<details><summary>RSQ Optimization: Test And Debug (22 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Blood** | | |
| Blood Level | Normal | Brutal Doom's blood level a hit plays: Normal is its level 2 (today's look); Lots, Extreme and Comical add its extras. |
| **Particles** | | |
| Share All | 50 (5 to 100) | Most live particles at Spray And Mist All on PC, as a share of the engine's particle pool. |
| Share Some | 25 (5 to 100) | The same at Some. |
| Share None | 5 (0 to 50) | The same at None. |
| Frame Guard PC | Off | Thins sprays and mist when frames run slow. |
| **Budgets** | | |
| Flying All | 192 (0 to 512) | Flying meat and limbs at once, PC All. |
| Flying Some | 96 (0 to 512) | Flying meat and limbs at once, PC Some. |
| Floor All | 512 (0 to 2048) | Floor spots and pools kept, PC All. |
| Floor Some | 192 (0 to 2048) | Floor spots and pools kept, PC Some. |
| Floor Fade | 10 (1 to 60) | At None, a floor spot fades after this many seconds. |
| Ceiling All | 128 (0 to 512) | Ceiling spots kept, PC All. |
| Ceiling Some | 48 (0 to 512) | Ceiling spots kept, PC Some. |
| Merge Spots | On | A new floor spot inside or near one of its color grows that spot instead of adding another. |
| Painted Floors | 12 (2 to 16) | How many 512-unit stretches of floor can hold painted blood at once; the oldest is used again. |
| Smear Everyone | Off | Bloody boots for every player who walks through a spot, not only the one it saw first. |
| Meat All | 160 (0 to 512) | Landed meat and limbs kept, PC All. |
| Meat Some | 64 (0 to 512) | Landed meat and limbs kept, PC Some. |
| **Bullet Impacts** | | |
| Bullet Holes Kept | 512 (0 to 4096) | Bullet holes kept at once; past it the oldest goes (Brutal Doom keeps each for about a minute, with no cap). |
| **Decorations** | | |
| Decoration Distance | 4096 (0 to 16384) | Farther than this from every player a decoration's flares, sparks and flames are not made (0: no limit). |
| **Monster Rounds** | | |
| Hand Back Distance | 448 (0 to 2048) | Within this distance of a player who could block, swat or catch it (of every player, with Rounds Near You off) a monster bullet is Brutal Doom's own, so the shield, fists and Distance Grab can catch it. |
| Hitscan Round Speed | 80 (20 to 200) | How fast a monster's hitscan flies once it is a round (units a tic). |
| **Debug** | | |
| Debug Log | Off | A console line every 10 seconds: takeovers by class, particles, Brutal Doom spawns avoided. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="rsq-fx"></a><img src="../design/readme_art/heads/gore/rsq-fx.gif" alt="RSQ FX" height="44">

RSQ FX is the part of RSQ Optimization that takes over Brutal Doom's NON-gore visual spam the same way: by name as it spawns,
replayed from Brutal Doom's own states and frames, without editing Brutal Doom. Three families are mapped
([generated/fx_takeover_table.txt](generated/fx_takeover_table.txt), one row per class, with what stays an actor and
why): bullet impacts, map decorations (torches, candles, lamps, barrels) and fire, smoke, explosions and trails.

**Phase 1, bullet impacts (built).** Every surface a bullet hits, Brutal Doom's puff spawns a RicoChet that spawns
10-14 actors and, on a floor, an ACS script. RSQ FX replays it in the tic it spawns:

- its frames, smoke, flares and the liquid, grass and sand debris are visual effects that are not actors, on Brutal
  Doom's tics, with Brutal Doom's odds, sizes, mirrors and fades;
- its bullet holes are computed once from Brutal Doom's own numbers and appear where and when Brutal Doom's would,
  as one still model actor each that never ticks, gone after Brutal Doom's 2000 tics (cap: Bullet Holes Kept);
- the floor-type script becomes one texture test against Brutal Doom's own list;
- what must stay an actor stays Brutal Doom's own, spawned by Brutal Doom's own call: the ricochet sparks and the
  splash waves (both are 3D models) and under water the bubbles.

On the test rig (64 shots at walls, floor and ceiling) the bullet holes landed at the same places on the same tics as
Brutal Doom's, every one; the look check ([generated/fx_track_report.txt](generated/fx_track_report.txt)) shows no
difference between Brutal Doom's simulated actors and the replayed effects. Numbers: [docs/BUILD_AND_TOOLS.md](docs/BUILD_AND_TOOLS.md).

**Phase 2, map decorations (built).** Brutal Doom's decorations stay its own actors (they are solid, shootable and
lit), but what they spawn for show is taken over by name and made only where a player could see it: the lamp posts'
flares, the burning tires' and barrels' flares, sparks, smoke and fires, the candles' flames, a pickup's flare (made
again and again, now only in sight), and the torches' flames, cores and balls (alive forever, now only while in sight,
kept 1 second after). In sight they are Brutal Doom's own actors, so they look exactly as before: the rig showed that
a replayed effect inside a lamp's, a torch's or a tire's own sprite is drawn partly hidden by it. Sight is every
player's eye: nearer than Decoration Distance and either close or with a clear line. Only what a decoration itself
spawns is culled: the same flare or smoke spawned by a rocket or in a fight is never culled.

On the test rig, idle with no fight (doom2 with Brutal Doom 22 VR, spawns per second and thinking actors at peak):
MAP01 70 -> 0 and 43 -> 35; MAP15 167 -> 11 and 394 -> 230; MAP20 56 -> 4 and 254 -> 150.

**Phase 3, fire, smoke, explosions and trails (built).** In a fight nothing is culled by sight. What flies clear of
its spawner is taken over by name and plays as visual effects that are not actors: the flamethrower's sparks and debris,
flame trails, the fatso's and the hell knight's fireball trails, rocket and explosion smoke, explosion sparks and air
bursts, burning debris. Each one:

- flies as the engine flies Brutal Doom's actor, tic by tic: its steps against the wall it meets (a thin fast spark
  passes a wall untouched, as Brutal Doom's does), its bounces off walls, floors and ceilings with Brutal Doom's bounce
  factors, its stop on the floor;
- shows Brutal Doom's own sprite frames by name, on Brutal Doom's tics, with its scales, mirrors, fades and brightness,
  never thinned by distance or by the blood budget (with no room left in the budget it is Brutal Doom's own actor);
- a burning piece that loops until a random way out lives as long as Brutal Doom's dice would let it (the odds of its
  A_Jump each pass), not to a cap.

What stays Brutal Doom's own: anything that damages, gives, runs a script, is solid or shootable, is a 3D model (the
ricochet sparks) or a hitscan puff, Monster Rounds' bullets, and every effect that stays where its spawner stands (a
rocket's flare, an explosion's flare): the test rig showed a replayed effect inside a rocket or an explosion drawn
hidden by it. Each class taken over was proven on the test rig first: spawned five ways (still, flying, rising, into the
floor, into a wall) as Brutal Doom's actor and as ours, every tic compared (position, frame, mirror, scale, alpha, style,
brightness); a class with any difference stays Brutal Doom's. The list and the evidence:
[tools/fx_combat_proof.txt](tools/fx_combat_proof.txt).

On the test rig: of 385 candidate classes the generator can replay, 179 passed every case and are taken over (the
rest stay Brutal Doom's: 290 were tested, the 95 that stay where their spawner stands were not). In a 30 second fight
with the flamethrower and rockets (doom2 MAP01 arena, Brutal Doom 22 VR) the classes taken over had made 157 actors a
second, at most 215 alive at once: now none, about 120 visual effects a second instead (spawns 837 -> 688 a second,
peak actors 1281 -> 1051; fights vary run to run). The 64-shot impact range still leaves every bullet hole where Brutal
Doom's lands, and idle MAP15 still spawns 9 a second. What is still not the same: a visual effect is drawn without the
engine's alpha test, so the soft edge of a filtered frame shows a few pixels Brutal Doom's actor cuts.

**Lost Soul Trails (2026-12-12, its own switch).** The lost soul's flame trails (SoulTrails, SoulTrailsNormal and
their mirrored kinds) stay where they spawn, inside the soul's own sprite, so the generator leaves them to Brutal Doom
(the table says so). The owner accepted a slight look change for them: each still trail plays as one visual effect with
Brutal Doom's frames, scale, mirror, alpha and brightness on its tics (zscript/rsqgo/souls.zs); one fired with a speed
stays Brutal Doom's own, and so does every one while anything is slowed.

**Next.** What is left to Brutal Doom stays so unless the rig can prove a replay identical.

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="monster-rounds"></a><img src="../design/readme_art/heads/gore/monster-rounds.gif" alt="Monster Rounds" height="44">

Brutal Doom's and XMVE's monsters already fire real bullets: projectiles of BD's Tracer family (50 to 100 units a
tic). The engine moves each one in steps smaller than its 2-unit radius, 32 to 64 collision checks a tic, in script.
A round flies the same line with one wall trace and one blockmap look a tic, and gives the shot back to Brutal Doom's
own bullet the tic before anything could stop it: the real bullet is spawned where the round is, with its speed,
shooter and pointers, and the engine flies it the last stretch. What it hits, its damage, blood, puff and decal are
Brutal Doom's.

- Near a player who could stop a bullet (Hand Back Distance, 448 units) it is Brutal Doom's own, so the shield, the
  fists and Distance Grab see it as before: the ShieldSaw in a hand (or mounted, with Block While Holstered), a free
  fist, a glove, Brutal Doom's or BD22 VR's free fist, Melee's Guard up, a saber, or anything held in a Distance Grab
  hand. Near a player who could not, the round flies on and Brutal Doom's bullet takes over the tic before it would
  touch them (Rounds Near You; Off: Brutal Doom's own within Hand Back Distance always). In a net game every player
  counts as ready. In slow motion every bullet is Brutal Doom's own (RSQ SlowMo slows them itself).
- A round handed back within 3 tics costs more than it saves (it is one spawn more), so in a close fight, where most
  are, only every 8th bullet is taken until the fight moves away.
- Taken: MonsterTracer, ZombieManTracer, ShotgunguyTracer, MonsterMinigunTracer (and their SlaughterFest kinds),
  MarineTracer, MarineStrongTracer, MarineShotgunTracer, XMVE's QuadTracer and QuadSingeTracer. Left as Brutal Doom's:
  the kinds that spawn trails or play sounds in flight (MastermindTracer, ZombieSniperProjectile) or change flags in
  flight (MonsterRiot).
- **Hitscans Become Rounds:** the monster hitscans left (BD's vanilla-variant monsters, other mods'
  A_CustomBulletAttack) fly as rounds at Hitscan Round Speed (80), the way NoMoreHitscans does it. Where a round would
  hit, its shooter fires the same hitscan again, so puffs, decals, blood and damage are the engine's, and the shield
  and the fists see an ordinary hitscan. Step off its line before it arrives and it misses. Melee and players' shots are
  never converted.

On the test rig (4 BD minigun bullets a tic across the arena): a bullet in flight costs 0.003 ms a tic instead of
0.017 ms, and the stream 1.9 ms instead of 7.7 ms over 280 tics.

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/gore/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| Brutal Doom 22 (brutal22test6) | Its gore classes, its effects (RSQ FX) and its monsters' bullets (Monster Rounds) are taken over by name as they spawn (`RSQGO_Manager.CheckReplacement`); none of its files are edited. Without it nothing of this part runs |
| XMVE Monster Expansion | Its gore and death classes, and its QuadTracer and QuadSingeTracer bullets, are taken over the same way |
| Brutal Wolfenstein II v0.2 (ZioMcCall) | Built on an older Brutal Doom: it reuses Brutal Doom 22's class names, many with older recipes. Its pk3 is only read, never edited. `tools/gen_parent_bw.py` reads its DECORATE and makes its own sets, used while it is loaded (known by BW3DDoomImp, a class only it defines): phase 1 bloods (138 cards, `zscript/rsqgo/cards_bw.zs`, `graphics/rsqgw`), meat, limbs and casings (391 classes, `chunk_cards_bw.zs`, its purple blood liquid included), floor and ceiling blood, drips and boot smears (90 cards, `residue_cards_bw.zs`, purple blood included) and death groups and wall blood (55 recipes, 14 wall cards, `death_cards_bw.zs`), from its own takeover table (`generated/takeover_table_bw.txt`). The residue and death sets are built in place of Brutal Doom's. The names it shares with Brutal Doom 22 and defines the same way stay on Brutal Doom's cards; of the 210 it defines differently (`tools/parent_skip.py`, `generated/parent_skip_bw.txt`) its own sets cover 134. The rest stay its own: 35 smoke, fire, torch and spark classes (rare on its maps: none in the busiest classes of BW3E1M1 in a woken-monster fight), and classes that run its ACS or give inventory. Rig, rig01: the scripted fight 388 actors at peak alone, 114 with RSQ Optimization (thinkers 0.45 ms a tic mid fight alone, 0.14 with it); eight of its soldiers blown up by barrels 630 alone, 195 with it; BW3E1M1 with every monster woken 319 alone, 192 with it |
| ZBloody Hell 1.915 (a Blood conversion: 0a-0d) | Not built on Brutal Doom, so nothing is replayed: its effects that come to rest in a long frame sleep there instead of ticking (`zscript/rsqgo/prests.zs`, behind Sleep Through Rests). Its own actor stays where it landed, in its own state, and its next state is entered on the very tic its frame runs out: BloodTrail's floor puddles (50-tic fades, about 750 tics), FlyingBlood's splats (225-tic fades, about 2,250 tics), gibs, casings and debris; 21 classes, read from its own DECORATE by `tools/gen_parent_blood.py` (`generated/parent_rests_zbh.txt`), known by ZBlood_GibGenerator, a class only it defines. A lift, door or 3D floor that moves under a sleeper wakes it first, so its blood moves (or stays) as before. The engine's invisible Hexen BloodPool that each puddle leaves (a -1 frame forever: neither mod has its BDPL sprite) is not kept at all (owner 2026-12-21). Rig, rig01, three runs each: 40 of its cultists shot and killed in a 4096-unit room: after the fight 1.3 to 1.8 ms a tic alone, 0.37 to 0.40 ms with it (6,100 to 7,000 of its actors asleep, no BloodPools); its own map E1B2 with all 67 monsters killed: after the fight 3.4 to 4.4 ms alone, 0.7 to 1.0 ms with it (10,000 actors stay alone, 8,200 with it, 7,500 to 7,800 asleep). During the fight about the same (1.4 to 2.5 ms, the rig shared). Traced one by one (thousands of puddles, splats, gibs and casings), every long frame ended on the very tic its own tics say, as alone. Not changed: its flying blood (see Limits) |
| Bloom (BloomFINALVERSION) | The same, its own list (42 classes, `generated/parent_rests_bloom.txt`; known by BlooMClass). Bloom already fades its blood on its own (its BloodTrail's A_Jump(92, 2) skips the long fade), so little stays to sleep: about 140 gibs and casings after the same fight; the tic about the same (0.17 to 0.21 ms after, 0.9 to 1.1 during). Its cost is its flying blood (16,000 to 22,000 spawns in that fight: HeadBlood, BloodTrail, RainBlood), which nothing here changes |
| Games not built on Brutal Doom (2026-12-22): Castlevania: Simon's Destiny, Venturous 1.7.2, Wardust's Rogue Rebel (Wardusted), Golden Souls 1.4, Golden Souls 2 1.4, Aliens Eradication 2.0 (with its mapset, VR add-on and Aliens2014), Ashes 2063 Enriched 2.23, Ashes Afterglow 1.16, Ashes Hard Reset 1.05, LegenDoom 3.0; and since the second batch MeatGrinder V2C, Paranoid, DN3DooM 1.08c, Duke Nukem 3D v6, Shadow Warrior, Doom 64 Retribution 1.5, Doom 64: Unseen Evil 1.0.3, Brutal Doom 64 2.666, Hocus Doom, Pirate Doom 2, Combined Arms 2.3 and Gaiden 2.1, DOOM Infinite (demo 0978_6), Doomablo 0.9.1a, DoomRL Arsenal 1.1.5, Final Doomer 3.4, GMOTA 1.8.4, TTech 1.2, MetaDoom 7.1, ProDoomer 3.1, Blade of Agony 3.1.4 | Nothing of theirs is replayed or edited. What stands still stops ticking until something touches it (Park Still Things: scenery, wrecks, trees, pickups; Sleep Through Rests: resting gibs, casings, blood), and torches, lanterns and plants whose loop only changes frame are shown their frames in groups, on the same tics. Venturous also: its head hitboxes rest while their monster stands still (Park Head Boxes), and its wind streaks fly on one trace (Fire And Smoke). Which classes: read from each game's own files by `tools/gen_parent_rests.py` (`generated/parent_rests_<game>.txt` says why for each). Left awake: monsters, items, anything with a TID or a master, and anything a map script looks for by name (Ashes' Geiger counter finds its radiation markers that way). Short effects no player could see are not made and their makers rest (Skip Unseen Effects); Wardusted's gun smoke is drawn with a few light sprites (Light Gun Smoke). What rides on a pickup or a torch to draw it (Final Doomer, Combined Arms, GMOTA, MetaDoom) rests while that stands still. MetaDoom's gibs draw their blood trail with light sprites (Light Blood And Sparks). DN3DooM's gibs, blood, items and head boxes rest too, and it costs about half. Doom 64: Unseen Evil works out its burning sky in script on every map, and in QuestZDoom's VR mode that sky stays black; here it is drawn by a small shader, burns, and the game's logic costs a tenth (Light Fire Sky). What you and the monsters carry does not tick (Sleep Carried Things; not yet in Venturous and LegenDoom). Load it with every one of them: where a game has little logic to save (DOOM Infinite, Doomablo, Doom 64 Retribution) it costs next to nothing. Blade of Agony needs its engine patch for QuestZDoom (BoA-EnginePatch_Quest.pk3). Numbers and how it was checked: [docs/BUILD_AND_TOOLS.md](docs/BUILD_AND_TOOLS.md) |
| Brutal Doom 21 and 21 Lite | They share hundreds of Brutal Doom 22's class names but few of the things behind them: what differs is left to them (`tools/gen_parent_bd.py`, `generated/parent_skip_b21.txt`), so they look like themselves. Little is gained there |
| RSQ SlowMo | While anything is slowed, monster bullets stay Brutal Doom's own and monster hitscans are left to SlowMo's own dodgeable rounds |
| RSQ ShieldSaw, Melee, Distance Grab | Near a player who has the shield out, a free fist or something held, every monster bullet is Brutal Doom's own, spawned in time for them to block, swat or grab it (read by name: none of them is changed); converted hitscans are fired again as ordinary hitscans, which they see as before |
| RSQ Score | Its head bloods and head sensors are never touched. The Brutal Doom head hitboxes Score leaves to Brutal Doom rest while their monster stands still (Park Head Boxes) and still take every shot, so their head-shot damage, typed "head", reaches Score's combo ledger as before. XMVE's head and leg helpers become Score's sensors (Score's XMVE Hit Sensors row) |

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/gore/limits.gif" alt="Limits" height="44">

- Load it after Brutal Doom 22 and XMVE (or after the other game it is used with).
- ZBloody Hell and Bloom: only their resting effects sleep. Their flying blood (Blood_, FlyingBlood, BloodTrail,
  RainBlood, HeadBlood) stays their own actors. Measured on the rig (2026-12-21) before building anything: their
  flying blood ticks at about 0.2 to 0.35 microseconds a thing a tic as the engine's own actors; the same drop flown
  as a light visual effect costs 0.25 to 0.45 (its gravity has to be ticked in script; the engine's visual effects
  have none), so replaying it would make the fight slower, not faster. Left as it is until a way is found that is
  cheaper and looks the same.
- The games not built on Brutal Doom: a sleeping thing touched by something that moves before it in the same tic can
  start its reaction one tic (1/35 s) sooner or later than alone. Animated candles whose light changes with the frame,
  hazards, sound makers and anything that acts in its loop stay awake. Only the versions named above are read; another
  version works, but a class it adds stays awake.
- RSQ FX: Brutal Doom's ricochet sparks are 3D models, which only an actor can draw, so they stay Brutal Doom's own
  (1 to 6 a hit). Its random picks use the same odds as Brutal Doom's in a different order, as the gore's blood does.
- 13 of Brutal Doom's hit-blood classes stay Brutal Doom's own: the metal and bone "bloods", the player's bloods and the
  md3 water spots.
- Brutal Doom's own Blood Level option never reaches the blood on this setup, so RSQ Optimization has its own (Test and Debug,
  default Normal: Brutal Doom's level 2).
- Painted floor blood: the newest spots (512 on PC, 160 on Quest) are Brutal Doom's own models; an older one is the
  same picture drawn in blocks of one to three map units, turned to the nearest of eight ways. The paint lies on up
  to 12 stretches of floor, 512 units a side (Painted Floors); past that the oldest stretch is used again. The last
  2,048 painted spots come back after a load. No paint on a slope or a 3D floor, at Blood That Stays: None, or for
  ceiling spots. Rebuilt from Brutal Doom's skins by `tools/paint_gen.py`.
- Spray And Mist, Screen Blood, Ceiling Drips and the particle shares are your screen only; everything else is the same
  for every player.
- Quest tuning and the frame-time guard (phase 6) are not finished: Platform: Quest picks smaller budgets and the guard
  is on there.
- How it was built, the phases and the tools: [docs/BUILD_AND_TOOLS.md](docs/BUILD_AND_TOOLS.md); the full design:
  [design/GORE_SYSTEM_DESIGN.md](../design/GORE_SYSTEM_DESIGN.md).

<p align="center"><img src="../design/readme_art/mods/gore_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/gore/credits.gif" alt="Credits" height="44">

- **Sergeant Mark IV** (Brutal Doom 22, brutal22test6): the gore itself. Every frame RSQ Optimization ships is cut from Brutal
  Doom's own, and it plays Brutal Doom's sounds, decals and translations; the hit blood, spots, chunks and deaths are
  read from Brutal Doom's DECORATE.
- **XV117** (XMVE Monster Expansion): its gore, deaths and head and leg helpers, read from its DECORATE.
- **presidentkoopa:** the series, the design and its choices (Blood Level Normal, the budgets, Gore on once the
  side-by-side check passed).
- **Agent_Ash and jekyllgrim** (NoMoreHitscans, MIT): turning a monster's hitscan into a projectile with
  WorldHitscanPreFired, flown on a trace. Monster Rounds is written fresh on that idea, not copied.
- **QuestZDoom** (Emawind and Team Beef): the engine.

Written from the code at main 592424b3a, 2026-12-03 (gore phases 1 to 5, RSQ FX phases 1 to 3 and Monster Rounds built).
