<p align="center"><img src="../design/readme_art/mods/miniboss_title.gif" alt="RSQ Miniboss"></p>

# RSQ Miniboss

Boss fights you earn. Kills, kill chains and moving through the map fill a meter. When it is full, turn the inside of your wrist to your eyes and press Use to call the Boss in, or wait and it comes anyway.

It lands with its thralls around you. Kill them first, then hit its weak points while it winds up. After four Boss fights, a **Big Boss** is next.

**[Download RSQ_Miniboss.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Miniboss.pk3)**. It needs no other mod.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/miniboss/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [The short version](#the-short-version)
3. [How to play](#how-to-play)
4. [Keys](#keys)
5. [Options](#options)
6. [Works with](#works-with)
7. [Limits](#limits)
8. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="overview"></a><img src="../design/readme_art/heads/miniboss/overview.gif" alt="Overview" height="44">

A Boss fight you earn and call in. Killing, chaining kills and moving through the map fill the Boss meter; when it is full you turn the inside of your off-hand wrist to your eyes and press Use on the Start Fight card (or wait), and a Boss lands with its thralls around you. Beat it for a world tier step, a Score life crate and a kiosk of legendary weapons; four Boss fights fill the Big Boss bar, and a Big Boss comes alone. The menu calls the mod **RSQ Boss**. LegenDoom Lite and Mikk-'s Champions are built in.

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="guide"></a><a name="the-short-version"></a><img src="../design/readme_art/heads/miniboss/the-short-version.gif" alt="The short version" height="44">

What the F1 page (RSQ Controls' How To Play, the BOSS tab's GUIDE) says first, in plain words. The rows under
[How to play](#how-to-play) have every number.

| Topic | What it is | More |
|---|---|---|
| Tiers | Every monster stands on a ladder of 13 colours, Common up to the Boss colours Black and White. The higher the colour, the tougher everything is: more health, harder hits, bigger Bosses, more thralls. | **Rank:** 0 to 100; every 8 points is the next colour.<br>**Up:** kills, kill chains, fighting unhurt, beating a Boss, getting up from DOWN (it gives back what DOWN cost; a Revenge adds 2 more).<br>**Down:** heavy hits, going DOWN, losing a Score life or a Boss fight.<br>**Each map:** a top colour, Common on the first map up to Red on the second-to-last, whatever the WAD's length. |
| Your damage | Your damage climbs with the colour too, so you keep pace with the monsters. DMG: over the face shows your gun's total, like X1.90; CRIT: under it, your crit chance. | **Colour:** +10% for each colour above Common, x1.9 at Red.<br>**Legendary:** a legendary gun adds more as the colour climbs, most for Epic.<br>**Comeback:** x1.5 for 10 s after a Revenge or a Revive.<br>**Crit:** CRIT: under DMG:, from 15% (+1% a colour above Common: 24% at Red) up to 40% as you chain kills and land head shots; a heavy hit, going DOWN or a lost Score life drops it back. |
| Minibosses | Earn the fight, then call it in. Kill, chain kills and keep moving to fill the Boss meter beside the Score bar; full, it turns gold and beats. | **Call it:** turn the inside of your off-hand wrist to your eyes and press Use on START FIGHT?, or it comes by itself after 60 s.<br>**It lands:** with its thralls around you; their crosshairs mark the spots at your sides and back.<br>**Thralls:** kill them first; while they live the Boss takes only part of your damage.<br>**WEAK!:** when it winds up, break both points for CRITICAL!: a stagger and double damage.<br>**Win:** the tier goes up, a Score life crate, a kiosk, and +1 player level with Gun Bonsai VR's Expanded Gun Bonsai.<br>**Lose:** spend a Score life or leave the map: BOSS WINS!, the tier goes down. |
| Big Bosses | Every Boss fight, won or lost, fills a quarter of the Big Boss bar. Full, the wrist card reads BIG BOSS! and it is called the same way. | **Alone:** it shows its card first: its three weak points and health.<br>**CRITICAL!:** break its weak points for triple damage for 4 s.<br>**GUARD:** kill its summons to bring the guard down.<br>**Win:** a kiosk of five Epic legendaries and +2 player levels with Gun Bonsai VR's Expanded Gun Bonsai. |
| Gold | What the kiosk takes. Only Bosses, Big Bosses and legendary Champions spill gold bits when they die. | **Pick it up:** walk over the bits.<br>**Kept:** in RSQ Score, and with your save. |
| The kiosk | Every Boss you beat leaves one where it fell. Stand still beside it for 2 s and it opens. | **Offers:** three different guns you carry, each with its own legendary (with Gun Bonsai VR's Expanded Gun Bonsai, also a helmet: a free player level instead).<br>**Buy:** point a hand at an offer to read its card, pull that trigger. Common 150, Uncommon 250, Rare 500, Epic 900.<br>**One gun:** one buy a kiosk. It upgrades a gun you carry and never gives you one.<br>**Odds:** a Boss kiosk's rarities climb with the World Tier, from Common 60 / Uncommon 30 / Rare 10 at the first color to 5 / 25 / 70 at Red.<br>**LUCKY:** alt fire on an offer spends a Score life for one rarity up, once. It rolls a new effect of that rarity: the one shown is replaced.<br>**Regular Customer** (a Gun Bonsai VR card, Expanded Gun Bonsai): one more offer, then LUCKY for 300 gold, then a second purchase at twice the price.<br>**REPAIR:** with Gun Cards, your guns back to full condition for gold. |

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="how-to-play"></a><img src="../design/readme_art/heads/miniboss/how-to-play.gif" alt="How to play" height="44">

"Boss" is the miniboss of a fight; "thralls" are the monsters that land with it. "Watch check" is the back of a wrist turned to your eyes; "pulse check" is the inside of the off-hand wrist turned to your eyes. Distances: 32 map units are 1 m.

### The meter

| Do this | What happens | Needs |
|---|---|---|
| Kill monsters, kill again within 3 s, and keep moving | The Boss meter (right of RSQ Score's bar) fills: a kill 10 + its health / 50 (at most 30), +6 a step of a chain (at most +30), 2 points every 2 s you moved 3 m; 1000 is full | Bosses: On (default); Meter Speed (default 1) |
| The same with RSQ Score or Gun Bonsai VR loaded | A kill counts 4 while Score fills it; each kill's Score style points add x0.25 (at most 120), Gun Bonsai XP on the main hand's gun x0.2 | Meter Fills From: Both (default); RSQ Score / RSQ Gun Bonsai VR |
| Fill the meter | It turns gold and beats; RSQ Glow In The Dark's map glow beats red while it waits. A fight's own monsters never fill it, and nothing fills it during a fight, the 20 s after one, or after this map's Boss | |
| Leave a full meter alone | The Boss comes by itself 60 s after the meter filled; while little is happening to you (the director's intensity under 0.15) each tic counts twice. It comes when the rules allow; until then one line under the meter says why: No Boss: Too Early, Map Limit, Cooldown, Low Health, Near Exit, Too Busy, No Room, or Boss: Get Ready | Arrives By Itself (default 60 s); Director: On (default) |
| Check your pulse: the inside of the off-hand wrist under 60 degrees off facing your eyes, the wrist within 50 degrees of where your head points (kept to 75 and 65) | The Start Fight card shows on the inside of that wrist: grey; gold (START FIGHT?) when the meter is full, nothing is called and Call It In is on; BIG BOSS! when a Big Boss is due. It stays 2 s after (or Gun Cards' Stays After when longer). Not while the off hand steadies the gun | Wrist Card: On (default) |
| Press Use while the gold card shows | The fight is called in, with a chime, past every wait (time, map limit, cooldown, health, exit, busy, the director); only No Monsters and No Room still stop it. This is the only call: the watch check and Use call nothing | Call It In and Wrist Card: On (default) |

### The fight

| Do this | What happens | Needs |
|---|---|---|
| Watch your sides and back when the fight comes | 3 s of slow motion and dark. Each thrall's spot is marked by its crosshair 0.75 s before it lands, at your sides and behind, 400 to 700 units out, 0.5 to 1 s apart; each fights the moment it lands. The Boss lands in front last, 1.25x size, and cannot be hurt for 1.5 s | Arrival: Around You (default); slow motion RSQ SlowMo, dark RSQ Glow In The Dark |
| Kill the thralls | While thralls live the Boss takes 20% of each blow (every thrall up) to 100% (none left), and its ring of fire burns. Each thrall's death takes away the Champion power it gave the Boss | Thralls (default 3, up to 3 more by world tier) |
| Shoot the Boss | It has 3 lives (X3 on its bar). Each life lasts about 20 s of your own recent damage (never under its own health). A life lost: it refills, cannot be hurt for 5 s (GUARD on its bar), throws 6 ammo bits at its feet, and steps up: its bar's colour one up, 15% faster, and up to 2 of its dead thralls come back (it drops no gun, as every thrall) | Lives (default 3); Boss Life by Time: On (default); Boss Steps Up: On (default); the ammo bits: RSQ VisualRewards with Kill Rewards on |
| Shoot the WEAK! points while the Boss winds up | Every 20 s (Rank 0) to 10 s (Rank 100) it roars, the room goes red and 2 WEAK! points (40 health each) with gold crosshairs show on its front for 3 s. Break both: CRITICAL!, it staggers 3 s taking x2 damage, and its thralls stagger as long | Telegraphed Attack: On (default) |
| Miss, and dodge what comes | The attack fires: a fan of big shots aimed at you, a fire ring along the floor with two gaps (step into a gap or jump it), or a slow ball aimed where you stood. 15 damage a hit at the lowest tier, more each tier and life | Telegraphed Attack: On (default) |
| Hit a staggered thrall or the Boss in CRITICAL! with melee (punch, kick, headlock, saber, ShieldSaw, whip, BD22's axe, chainsaw or sword) | Finisher: +25 health, +15 armour, 250 Score points (the Boss: twice), a 1 s slow (Boss 2 s); the thrall dies. A thrall staggers 2 s, once, when a blow takes it under 25% of its most health | Melee Finishers: On (default) |
| Stand within 4 m of one spot for 8 s in a fight | The nearest living thrall is sent straight at you, roaring, and shoots less while it closes | Camping Pressure: On (default) |
| Hurt a SUMMONER! while it casts (green rings on the floor, 1.5 s) | Every 10% of its life's health you deal takes one ring away; what is left lands as 2 to 3 lower monsters (at most 6 alive), every 15 s | Boss Traits and Summoner: On (default) |
| Sidestep a CHARGER! after its two stamps and the line on the floor | It rushes the line, hits the wall or skids, and is stunned 2 s taking x1.5 damage. Caught: 20 damage, knocked back, and the next charge comes sooner | Boss Traits and Charger: On (default) |
| Wait out a SHIELDED! Boss's shell | Every 12 s: SHIELD! and its aura flares for 1 s, then a shell closes all round it for 3 s and every blow from any side is BLOCKED. Then OPEN!: it takes damage as ever until the next. Nothing to break. A life lost drops the shell; CRITICAL! opens it | Boss Traits and Shielded: On (default) |
| Kill both halves of a SPLITTER! | SPLITTING! warns near the end of each life but the last; it becomes two at 0.7 size dealing x0.75, the life's health split between them; the life ends when both are down | Boss Traits and Splitter: On (default) |
| Kill the Boss | BOSS DEFEATED! (with RSQ Gun Bonsai VR's Expanded Gun Bonsai on: +1 level on your top gun of the map; a Big Boss: +1 level on the gun in each hand and +2 PLAYER LEVELS; for every player); the world tier goes up one; Score's Boss row (3 x the Boss's own kill points); RSQ Score's life crate where it died (one a map, Life Crates a Map; a Big Boss always); the Big Boss bar +25%; the Boss kiosk beside it. The thralls left go free | Tier change: RSQ Monsters; crate: RSQ Score; kiosk: see below |
| Walk over the life crate | +1 Score life (RSQ Score's own crate) | RSQ Score |
| Spend a Score life during the fight, or leave the map with it on | The fight is lost: the Boss and thralls leave on beams (no drops, no kill), BOSS WINS!, the world tier goes down one. The Big Boss bar still gets +25% | Tier change: RSQ Monsters |

### The kiosk

| Do this | What happens | Needs |
|---|---|---|
| Stand still for 2 s within 3 m of the kiosk | It opens and turns to face you: up to three legendary offers, each a different gun you carry (any of Brutal Doom's 30 weapon types, BD22 VR's Silvergun and Machine Gun included) with its own effect, priced in Score gold. Shut while a fight lands or runs | Boss Kiosk: On (default); BD22 VR Reloaded with LegenDoom, RSQ Score |
| Point a hand at an offer (or put your hand in it) | Its card shows (the gun, rarity, effect, what you have on that gun) and a dotted beam runs to it. That hand's trigger then belongs to the kiosk: the gun does not fire | Boss Kiosk: On (default) |
| Point at the helmet on a Boss kiosk and pull the trigger | A free player level (RSQ Gun Bonsai VR's info key chooses it): LEVEL UP! and +1 PLAYER LEVEL on the big screen, CHOOSE IT: THE INFO KEY low in the view. It is the kiosk's one purchase: the guns grey out, and the kiosk leaves. It shows RSQ Tactical Rig's helmet turning on the counter (Doom's armor helmet without Tactical Rig). Not on a Big Boss's kiosk | Kiosk Player Level Offer: On (default); RSQ Gun Bonsai VR with Expanded Gun Bonsai on |
| Pull that hand's trigger | Bought if your gold covers it (Common 150, Uncommon 250, Rare 500, Epic 900): BD22 VR puts the legendary on that gun of yours (the kiosk never gives a weapon: a gun you no longer carry is refused, no gold taken). One weapon a kiosk: once one is bought the other offers grey out, and a trigger on one is refused with a buzz and ONE WEAPON PER KIOSK | Kiosk prices (defaults as shown) |
| Press that hand's alt fire on an offer, or trigger LUCKY then trigger an offer | LUCKY: one Score life spent (no Rank lost), the offer one rarity up. Once a kiosk, and not after a weapon is bought there. A Boss kiosk's offers stop at Rare: its card offers LUCKY only under Rare (elsewhere under Epic) | a Score life |
| Point at REPAIR and pull the trigger | Every gun you carry back to full condition, 1 gold a missing point (at least 10). Repair before you buy: the kiosk leaves 2 s after a purchase | RSQ Gun Cards' Weapon Condition |
| Walk 0.75 m past the kiosk's range | It folds away. It stays where it is until the map ends | |

### Big Boss

| Do this | What happens | Needs |
|---|---|---|
| Fill the Big Boss bar (+25% a Boss fight, won or lost) | A Big Boss is due: it is called like a Boss (Use on the card, which reads BIG BOSS!) or comes by itself; never held by the map limit | Big Boss: On (default) |
| Fight a Big Boss | Its arrival card shows its weak points and HP; it lands alone, each life worth about 60 s of your damage. 3 weak points (60 health); each one broken throws 10 health and 10 armour bits, a CRITICAL! 40 and 25; CRITICAL! is x3 for 4 s | Big Boss: On (default); RSQ Monsters for an EX Big Boss |
| Kill a Big Boss's summons while it shows GUARD | After its window it takes no damage while its own summons live (lines of light join them to it), 20 s at most | Big Boss Guard: On (default) |
| Beat a Big Boss | As a Boss win, and its kiosk has five Epic offers (five different guns of yours where you have them), no LUCKY | |

### Rank

| Do this | What happens | Needs |
|---|---|---|
| Get a REVENGE or a REVIVE | Your damage x1.5 for 10 s; DAMAGE UP. Getting up gives back the 1.5 Rank that going DOWN cost, and no more | RSQ SlowMo's DOWN |
| Deal any damage | Your damage is +10% for each world tier colour above Common (x1.9 at Red) | Your Damage a Colour (default 0.1); RSQ Monsters |
| Kill, fight on unhurt; or take heavy damage, go DOWN, lose a Score life, die | Rank (0 to 100) moves (a lost Score life: Rank Down per Life, 3, once); every 8 points is the next world tier colour, as high as play takes it (with Rank Ceiling on, the default: inside a window the map sets, Green on the first map up to Red on the second-to-last, counted in the WAD's own map order, eight colours deep; Off: no map limit; what you set yourself stays). A perfect clear of a map is about two colours at Rank Speed 1; heavy damage costs half a point at most once every 10 s. RANK nn under the meter flashes as it moves (+ / -) and reads MAX at the map's top (a toast says so once a map); a new colour from play shows RANK UP! or RANK DOWN in front of you and as a toast (RSQ VisualRewards) | Rank Difficulty: On, Rank Ceiling: On (default); RSQ Monsters |

### Your maps

The series sizes itself to whatever maps you load. There is no list of supported packs.

- **When a map starts**, the scan opens the maps of the run you are on (the maps the game plays through from this one:
  a megawad's 32, a game's episodes together, its secret maps, a pack that loops back to its first map) and counts
  the monsters placed on each for your skill. It reads all three map formats (Doom, Hexen, UDMF), in a WAD or a pk3.
- **A second into each map** it counts what is really there: Brutal Doom's and XMVE's monsters, a spawn multiplier, a
  pack's own monsters. It keeps that count, and corrects its forecast of the maps ahead with it. A pack made mostly of
  its own monsters starts blind and learns from the maps you play.
- **From those counts:** how many minibosses each map holds (about 30 for the run; a big map more, up to 5, spread
  over the map), how fast the meter fills, how high the Rank ceiling is on each map, and (with RSQ Gun Bonsai VR) what a
  gun level costs (sized by the whole run, so a 9-map pack and a 32-map one end on about the same gun levels).
- **A single map, or a map reached from a hub** (RAMP, a Compendium's lobby), stands alone: it gets one miniboss for
  about every 124 monsters, Doom II's pace.
- **Print Map Set Scan** (Options, Map Set) shows what it read: each map's monsters and health, the forecast, the scale
  and the minibosses a map. If a pack feels wrong, that printout says why.
- **Off** (Map Set Scan: Off): one miniboss a map (Per Map Cap), the ceiling by map count, and Doom II's costs.

### More

| Do this | What happens | Needs |
|---|---|---|
| Hit a melee strike on a knocked-down or dazed monster outside a Boss fight | VR Finisher: it is gibbed, BD22's two fatality bonus items drop, 100 Score points, a 1 s slow. Not over 1000 spawn health, not a boss | VR Finisher: On (default); BD22 (knocked down) or Gun Bonsai VR (dazed) |
| Do a BD22 fatality, stealth kill or execution | No scene: the monster's body is gibbed where it stood and the finisher is paid | No BD22 Fatalities: On (default); Brutal Doom 22 |
| Bring a legendary monster (3x health) under half its health | It transforms: full health again, a stat boost and x2 damage; killed, it drops loot by its health | LegenDoom Lite (stands down while LegenDoom is loaded) |
| Kill a Champion | Champions' colour powers and its item bundle (by default only the legendaries LegenDoom Lite picks, here and there: dormant until they transform, then boosted; Champion Chance Never Spawn. Difficulty Based makes 28% of monsters Champions on Normal to all of them on Black Metal) | Champions (built in) |
| Call a fight with Arrival: Classic | Every thrall lands in front, then the Boss; all are held and cannot be hurt until a 5 s count ends | Arrival: Classic (default Around You) |
| Press Use on the Start Fight card | Nothing: the card stays grey and the fight only comes by itself | Call It In: Off (default On) |
| Call a fight that would wait | It comes anyway (only the map limit and cooldown still hold it); with no room, the spot is taken anywhere it fits | Ignore Spawn Restrictions: On (default) |
| Call a fight with Graves Rise on | Now and then (30 fights in 100, rolled as it lands, with no sign which), RSQ Graveyards' tombstones raise Legion of Bones undead as it lands (one a stone, or one per thrall a stone; the map or a radius). The other fights wake no grave | Graves Rise: On (default Off); Graves Rise Chance (default 30); Legion of Bones and RSQ Graveyards |
| Play with Rank Difficulty off | The world tier stays where RSQ Monsters' page sets it; Boss wins and losses still step it | Rank Difficulty: Off (default On) |

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="keys"></a><img src="../design/readme_art/heads/miniboss/keys.gif" alt="Keys" height="44">

<!-- GEN:keys -->
This mod has no keys.
<!-- /GEN:keys -->

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/miniboss/options.gif" alt="Options" height="44">

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Boss

| Option | Default | What it does |
|---|---|---|
| Call It In | On | Use on the gold Start Fight card to call the Boss. Off: it comes by itself. |
| Boss Effects | Full | Full draws every effect. Light draws fewer, for speed. |
| **Fight** | | |
| Rank Difficulty | On | Play well and Rank rises, struggle and it falls. Rank sets the difficulty. |
| Boss Music | On | The Boss track takes over the music during a Boss fight. Off: the level's music keeps playing. |
| LegenDoom Lite |  | Legendary monsters without LegenDoom. Stands down when LegenDoom is loaded. |
| Test and Debug | (page) | Meter, arrival, fight, rank, Big Boss, kiosk and Champions numbers, and the logs. |
| Reset All | (button) | Puts every RSQ Boss setting back to its default. Asks first. |

<details><summary>RSQ Boss: Test And Debug (222 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Basics** | | |
| Bosses | On | Boss fights: the meter fills and a Boss with its thralls arrives. |
| Wrist Card | On | A card inside the off-hand wrist, gold when the fight can be called; Use on it calls the fight in (with Call It In on). |
| Thralls | 3 (1 to 8) | Thralls that come with each Boss. |
| Thrall Waves | On | A Boss that loses a life calls its thralls back for another wave. |
| Thralls Back Each Life | 2 (1 to 8) | Thralls that come back each time the Boss loses a life. |
| Lives | 3 (1 to 9) | A Boss's lives in all (3: it dies on the third). |
| Arrival | Around You | Around You lands the thralls at your sides and behind; Classic lands all in front after a charge. |
| Rank Ceiling | On | On: each map sets how high Rank can go, Blue on the first map up to Red on the second-to-last (the WAD's own map order); play moves Rank in the eight colors under. Off: no map limit. What you set yourself stays. |
| Ceiling Follows Map Size | On | The ceiling climbs by how many monsters the maps behind you held, not by how many maps: a huge map lifts it more than a tiny one. It is still at its lowest on the first map and at Red by the second-to-last. Needs Map Set Scan. Off: one step a map. |
| Your Damage a Color | 0.1 (0 to 0.3) | Your damage goes up this much for each color the monsters are above Common. |
| Power Past Red | On | In a fight whose miniboss stands above Red (Abyss, Black, White), your damage a color and your legendary's color bonus count on to its color. Off: both stop at Red. |
| Comeback Damage | 1.5 (1 to 3) | A REVENGE or a REVIVE multiplies your damage by this for a few seconds. |
| Comeback Seconds | 10 (0 to 30) | How long the comeback damage lasts, in seconds (0: none). |
| Telegraphed Attack | On | Every so often a Boss winds up a big attack with weak points; break them all in time for CRITICAL!. |
| Melee Finishers | On | A melee strike on a staggered thrall or a Boss in CRITICAL! finishes it for health, armor and Score. |
| Boss Traits | On | Each Boss (not a Big Boss) comes with one trait, named under its bar. |
| Summoner | On | It casts and green rings mark where its fodder lands; hurt it during the cast and fewer land. |
| Charger | On | Two stamps and a line on the floor, then it rushes along the line; sidestep it and it is stunned. |
| Shielded | On | A shell blocks hits from the front; hit it from behind or break the points on the shell's rim. |
| Splitter | On | Each life it loses, it splits into two smaller halves; both must die. |
| Big Boss | On | A bar that fills a quarter for every Boss you beat; full, a Big Boss comes. |
| Boss Kiosk | On | A Boss won drops a kiosk of legendary weapons to buy with gold. |
| **Boss Meter** | | |
| Meter Speed | 1 (0.25 to 4) | Multiplies everything that fills the Boss meter. |
| Meter Follows Map Size | On | The meter fills slower on a map with many monsters and faster on a small one, so the first miniboss comes about as far into its share of the map as on an average Doom II map. On a map with more than one, each later miniboss waits for its own part of the monsters left, so they spread over the map. Off: the same fill on every map. |
| Meter Fills From | Both | What fills the meter besides kills, chains and time: Score style, Gun Bonsai XP, or both. |
| Score Style Fill | 0.25 (0 to 2) | Meter points for each Score style point. |
| Gun Bonsai XP Fill | 0.2 (0 to 2) | Meter points for each Gun Bonsai XP point. |
| Show Meter | On | The Boss meter on the HUD. |
| Meter Size | 1.5 (0.5 to 2.5) | The Boss meter's size. |
| Effects | On | The original art: thrall links and markers, the fire ring and the bursts. |
| **When It Comes** | | |
| Arrives By Itself | 60 (0 to 300) | Seconds after the meter fills that the Boss comes by itself (0: only when called). |
| Map Start Wait | 60 (0 to 300) | Never in a map's first this many seconds. |
| Cooldown | 90 (0 to 600) | Seconds after one Boss began before the next may come. |
| Minibosses by the Map Pack | On | A map holds one miniboss for every so many monsters, worked out from the map pack you loaded: a short pack or a pack of huge maps gets more than one a map, so every pack brings about the same number of fights on the way to Red. Needs Map Set Scan. Off: Per Map Cap on every map. |
| Minibosses a Map Pack | 30 (10 to 60) | The minibosses a whole map pack is aimed at. Its monsters divided by this is how many monsters stand between two minibosses. |
| Fewest Monsters a Miniboss | 60 (20 to 200) | Never fewer monsters than this between two minibosses, however short the pack. |
| Most Monsters a Miniboss | 250 (100 to 1000) | Never more monsters than this between two minibosses, however big the pack. |
| Most Minibosses a Map | 5 (1 to 10) | The most minibosses on one map with Minibosses by the Map Pack on. |
| Life Crates a Map | 1 (0 to 10) | How many of a map's miniboss wins leave a life crate (+1 Score life), however many minibosses it holds. 0: every win. A Big Boss always leaves one. |
| Per Map Cap | 1 (1 to 10) | The minibosses on every map with Minibosses by the Map Pack off. |
| Wait Under Health | 40 (0 to 100) | The Boss waits while your health is under this. |
| Wait Over Monsters | 3 (0 to 20) | The Boss waits while more awake monsters than this are after you. |
| Ignore Spawn Restrictions | On | A due Boss comes regardless of the map start, low health, the exit, busy fights and room. |
| Nearest Arrival | 384 (128 to 2048) | The arrival spot is at least this far from you (map units). |
| Farthest Arrival | 1024 (256 to 4096) | The arrival spot is at most this far from you (map units). |
| Exit Distance | 768 (0 to 2048) | The Boss waits while you are within this of an exit line. |
| **Landing** | | |
| Landing Slow Motion | 3 (0 to 5) | Seconds of slow motion for a Classic landing (0: none). |
| Landing At Slowest | On | The landing's slow motion runs at the slowest speed, not Slow Depth. |
| Landing In The Dark | On | The world dims (DarkDoom Lite) through the landing. |
| Slow Depth | -1 (0 to 90) | World speed of the landing's slow motion when Landing At Slowest is off. |
| **Arrival Around You** | | |
| Stage Turn | 3 (0 to 5) | Seconds of the stage turn (the landing's slow motion and dark). |
| Thrall Ring Nearest | 400 (128 to 1536) | The thralls' ring round you, nearest (map units). |
| Thrall Ring Farthest | 700 (192 to 2048) | The thralls' ring round you, farthest (map units). |
| Clear in Front | 60 (0 to 150) | No thrall lands within this many degrees either side of where you face. |
| Thrall Gap Least | 0.5 (0.1 to 3) | Seconds between one thrall's landing and the next, at least. |
| Thrall Gap Most | 1 (0.1 to 3) | Seconds between one thrall's landing and the next, at most. |
| Spot Mark | 0.75 (0.25 to 2) | Seconds a thrall's landing spot is marked before it lands. |
| Landing Invulnerable | 1.5 (0 to 5) | Seconds the Boss stays invulnerable and still once it has landed. |
| **Fight** | | |
| Camping Pressure | On | Staying put too long in a fight sends the nearest thrall straight at you. |
| Camping After | 8 (2 to 60) | Seconds within the radius that count as camping. |
| Camping Radius | 128 (32 to 1024) | How far you may move and still be camping (map units). |
| Graves Rise | Off | With Legion of Bones and RSQ Graveyards, a Boss calling in wakes the tombstones. |
| Graves Rise Chance | 30 (0 to 100) | How often a fight raises the dead from the graves near it. |
| Graves Rise Mode | Single Map | One risen per stone or the thrall count per stone, over the map or within the radius. |
| Graves Radius | 1024 | Graves Rise's radius (map units). |
| Legendary Thralls | On | With LegenDoom, every thrall is made legendary. |
| Inherit Powers | On | The Boss inherits its thralls' powers. |
| Power Cap | 5 (0 to 12) | The most distinct powers a Boss inherits. |
| Invulnerable | 5 (0 to 15) | Seconds a Boss is invulnerable after it loses a life. |
| Score Awards | On | Boss fights send their awards to RSQ Score. |
| Boss Life by Time | On | A Boss's life lasts about Boss Life seconds of your own damage. |
| Boss Life | 20 (5 to 120) | Seconds of your own damage each Boss life is worth. |
| Fights Respect Your Upgrades | On | A miniboss's and a Big Boss's life is sized from your damage with what you earned taken out: your guns' legendary color bonus, your power past Red and your crit chance above its start. So those make the fight shorter. Off: every bonus makes it that much tougher. |
| Gun Levels Shorten Fights | On | What Gun Bonsai's upgrades add to your damage is taken out of that measure too, so a leveled gun kills a miniboss or a Big Boss faster. Measured over about your last minute of fire. Off: the fight grows with your gun levels. Needs RSQ Gun Bonsai VR. |
| Boss Thrall Health | Double | Double: thralls as tough as set below. Normal: half that. |
| Thrall Health | 3 (0.5 to 5) | Thralls' health multiplier at Rank 0. |
| Top Thrall Health | 4 (0.5 to 8) | Thralls' health multiplier at Rank 100. |
| Boss Steps Up | On | A Boss steps up each life: a color up, faster, fresh thralls. |
| Each Life Faster By | 0.15 (0 to 1) | The share of speed a Boss gains each life. |
| Fresh Thralls Each Life | 0 (0 to 6) | Fresh thralls a Boss brings each life. |
| **Rank and Director** | | |
| Show Rank | On | "RANK nn" in its color under the Boss meter; it flashes as Rank moves and reads MAX at the map's top. |
| Rank Speed | 1 (0 to 4) | How fast play moves Rank (1: about a color for a perfect clear of a map). |
| Slow Rank | On | On: a clean full map gains about one color of Rank, so you reach the map's ceiling near its end, and a rough map ends short of it. Every gain and loss is scaled the same. Off: about five colors a map, so Rank sits on the ceiling from the first minutes. |
| Rank | -1 (-1 to 100) | The Rank itself (-1: starts from the Monster Tier). |
| Starting Rank | 0 (0 to 100) | The Rank a new game starts at. |
| Rank Up per Life | 6 (0 to 24) | Rank gained for a Score life earned. |
| Rank Down per Life | 3 (0 to 24) | Rank lost for a Score life lost. |
| Director | On | The director holds a called fight while it is hot, brings it sooner when you coast, and gives a relax after. |
| Director Hold | 6 (0 to 30) | The most seconds the director holds a fight. |
| Relax After | 20 (0 to 120) | Seconds of relax after a fight: no meter fill, monsters fire less from range. |
| **Big Attack** | | |
| Red Room | On | The room glows red, with a red light on the Boss, while it winds up. |
| Boss Big Attack | By Kind | Which big attack a Boss uses: by its kind, or one for all. |
| Break Staggers Thralls | On | CRITICAL! staggers the Boss's living thralls too, so they can be finished. |
| Windup Low Rank | 20 (3 to 60) | Seconds between wind-ups at the lowest Rank. |
| Windup Top Rank | 10 (3 to 60) | Seconds between wind-ups at the top Rank. |
| Windup Length | 3 (1 to 8) | Seconds to break every weak point. |
| Each Act Sooner | 0.15 (0 to 0.5) | Each later life winds up this much sooner. |
| Each Act Harder | 0.25 (0 to 2) | Each later life's attack is this much harder. |
| Big Attack Damage | 15 (1 to 100) | One hit of a big attack at the lowest tier. |
| Damage per Tier | 0.06 (0 to 0.5) | The big attack's extra damage for each tier up. |
| Big Boss Attack | 1.5 (0.5 to 5) | A Big Boss's big attack multiplier. |
| Weak Point Health | 40 (10 to 2000) | A Boss's weak point's health. |
| Big Boss Point Health | 60 (10 to 2000) | A Big Boss's weak point's health. |
| Break Length | 3 (0.5 to 10) | Seconds a Boss staggers in CRITICAL!. |
| Break Damage | 2 (1 to 10) | The damage multiplier a Boss takes in CRITICAL!. |
| Big Boss Break | 4 (0.5 to 10) | Seconds a Big Boss staggers in CRITICAL!. |
| Big Boss Break | 3 (1 to 10) | The damage multiplier a Big Boss takes in CRITICAL!. |
| Point Drop Health | 10 (0 to 100) | Health dropped for each weak point broken in a fight with no thralls. |
| Point Drop Armor | 10 (0 to 100) | Armor dropped for each weak point broken in a fight with no thralls. |
| Break Drop Health | 40 (0 to 200) | Health dropped for a full CRITICAL! in a fight with no thralls. |
| Break Drop Armor | 25 (0 to 200) | Armor dropped for a full CRITICAL! in a fight with no thralls. |
| **Boss Traits** | | |
| Summon Every | 15 (3 to 60) | Seconds between a Summoner's casts. |
| Summon Cast | 1.5 (1 to 5) | Seconds the rings show before the fodder lands. |
| Summon Least | 2 (1 to 8) | Fodder a cast, at least. |
| Summon Most | 3 (1 to 8) | Fodder a cast, at most. |
| Fodder Cap | 6 (0 to 24) | The most of a Summoner's fodder alive at once. |
| Cast Cut | 10 (1 to 50) | Percent of its life's health dealt during a cast that takes one ring away. |
| Charge Every | 10 (3 to 60) | Seconds between a Charger's charges. |
| Charge Windup | 1.2 (1 to 4) | Seconds of the charge's wind-up. |
| Charge Speed | 26 (8 to 64) | The rush's speed (map units a tic). |
| Charge Damage | 20 (0 to 100) | A charge hit's damage at the lowest tier. |
| Charge Knockback | 20 (0 to 60) | How far a charge hit knocks you back. |
| Charge Stun | 2 (0.5 to 10) | Seconds a Charger is stunned after a miss. |
| Stun Damage | 1.5 (1 to 5) | The damage a stunned Charger takes (x). |
| Charge Sooner | 0.5 (0.1 to 1) | After a hit, the next charge's wait (x). |
| Shell Every | 12 (4 to 60) | Seconds between a Shielded Boss's shells. |
| Shell Lasts | 3 (1 to 10) | Seconds the shell stays closed. Nothing hurts it then. |
| Split Size | 0.7 (0.3 to 1) | Each split's size (x). |
| Split Damage | 0.75 (0.1 to 1) | A half's damage (x). |
| Split Warning | 15 (1 to 60) | SPLITTING! shows when this percent of its life is left (or a second of your damage). |
| **Finishers** | | |
| Fists and Kicks | On | Punches, kicks and the headlock combo can finish. |
| Saber | On | The saber can finish. |
| ShieldSaw | On | The ShieldSaw (the grind, the disc) can finish. |
| Whip | On | The whip can finish. |
| BD22 Blades | On | BD22's axe, chainsaw and sword can finish. |
| Finished Thrall Dies | On | A finished thrall dies. |
| VR Finisher | On | A melee strike on any staggered monster finishes it, anywhere. |
| No BD22 Fatalities | On | BD22's fatality, stealth kill and execution scenes never start (the body is gibbed instead). |
| Finisher Most Health | 1000 (100 to 10000) | Monsters over this spawn health are not finished. |
| VR Finisher Score | 100 (0 to 2000) | Score points for each VR finisher. |
| Finisher Slow | 1 (0 to 5) | Seconds of slow motion for every finisher (0: none). |
| Boss Finisher Slow | 2 (0 to 5) | Seconds of slow motion for a Boss finished in CRITICAL!. |
| Finisher Health | 25 (0 to 200) | Health a finisher gives (a Boss's twice). |
| Finisher Armor | 15 (0 to 200) | Armor a finisher gives (a Boss's twice). |
| Finisher Score | 250 (0 to 5000) | Score points a finisher gives (a Boss's twice). |
| Blade Reach | 2.5 (0.5 to 10) | A blade blow counts within this many meters past the target's edge. |
| Stagger Under | 25 (0 to 90) | A thrall staggers once when a blow takes it under this percent of its health (0: never). |
| Stagger Length | 2 (0 to 10) | Seconds a thrall's stagger lasts. |
| **Big Boss** | | |
| Big Boss Life | 60 (30 to 180) | Seconds of your own recent damage each Big Boss life is worth. |
| Big Boss Act Change | 2 (0 to 10) | Seconds a Big Boss is invulnerable after it loses a life. |
| Damage Measured Over | 180 (30 to 900) | Your damage per second is measured over this many seconds of fighting. |
| Judge After | 10 (1 to 120) | Under this many seconds measured, a life is the monster's spawn health. |
| Big Boss Summons | On | A Big Boss summons its own as it winds up. |
| Summon Count | 2 (0 to 12) | How many it summons (one more each later life). |
| Most Summons Alive | 6 (0 to 24) | Never more than this many of its summons alive. |
| Big Boss Guard | On | After EXPOSED! a Big Boss raises a guard shield while its summons attack. |
| Guard Most | 20 (3 to 120) | The guard drops after this many seconds at the latest. |
| Black Knight Bodies | On | The Black Knight's lives are his bodies; each Big Boss life its own phase. |
| Big Boss Arrival Card | On | The Big Boss arrival card before it drops in. |
| Arrival Card | 3.3 (1 to 8) | How long the arrival card shows. |
| Fill Big Boss Bar | (button) | Fills the Big Boss bar a quarter, as a Boss won (test). |
| Empty Big Boss Bar | (button) | Empties the Big Boss bar (test). |
| **Map Set** | | |
| Map Set Scan | On | Reads the maps of the set you are playing (Doom, Hexen and UDMF formats) and counts their monsters before you play them, sizes the set against Doom II (about 117 monsters a map), and corrects itself from the maps you have played. RSQ Gun Bonsai VR uses the result to size its level costs to the whole run. Off: everything is sized for Doom II. |
| Print Map Set Scan | (button) | Prints the scan to the console: each map's monsters and health, Doom II's, and the scale. |
| **Levels for a Win** | | |
| Boss Win | 1 (0 to 3) | Free gun levels a won Boss fight gives, on the gun that earned the most XP this map. Needs RSQ Gun Bonsai VR with Expanded Gun Bonsai on. |
| Big Boss Win | 2 (0 to 5) | Player levels a won Big Boss fight gives, to choose with the info key. Needs RSQ Gun Bonsai VR with Expanded Gun Bonsai on. |
| Big Boss Win: Both Guns | 1 (0 to 3) | Free gun levels a won Big Boss fight gives to the gun in each hand. Needs RSQ Gun Bonsai VR with Expanded Gun Bonsai on. |
| Kiosk Player Level Offer | On | A Boss kiosk also offers the helmet: take it for a free player level instead of a legendary. Needs RSQ Gun Bonsai VR with Expanded Gun Bonsai on. |
| **Boss Kiosk** | | |
| Kiosk Range | 3 (1 to 6) | Meters from the kiosk that it opens within. |
| Kiosk Wait | 2 (0.5 to 5) | Seconds you stand still before it opens. |
| Kiosk Safe Zone | On | Nothing hurts you near a kiosk. Off during a Boss fight. |
| Kiosk Safe Zone Reach | 3 (1 to 8) | How far from the kiosk the safe zone reaches, in meters. |
| Kiosk Leaves After A Purchase | On | The kiosk leaves once you buy a weapon from it. |
| Kiosk Choices | 3 (1 to 3) | How many different guns a kiosk offers, each with its own legendary effect (a Big Boss's five at 3). |
| Common Price | 150 (0 to 2000) | The gold a Common offer costs. |
| Uncommon Price | 250 (0 to 3000) | The gold an Uncommon offer costs. |
| Rare Price | 500 (0 to 5000) | The gold a Rare offer costs. |
| Epic Price | 900 (0 to 8000) | The gold an Epic offer costs. |
| Lucky Price | 300 (0 to 2000) | The gold LUCKY takes in place of a Score life once RSQ Gun Bonsai VR's Regular Customer card is at level 2. |
| Price by Gun | On | An offer costs less on a weak gun (x0.6: Pistol, Axe, Sniper, Grenade Launcher) and more on a strong one (x1.5: Silvergun, Assault Shotgun, Super Shotgun, MG42, Rocket Launcher, Plasma, BFG 9000 and the like). Off: one price a rarity. |
| Repair Gold per Point | 1 (0 to 10) | Repair: gold for each missing condition point over every gun you carry. |
| Repair Minimum | 10 (0 to 200) | Repair: the least a repair costs. |
| **Counts as Boss** | | |
| Boss Kill Rewards | On | Kill Rewards treat it as a boss: the boss fountain, and it always drops. |
| Legendary Boss Health | On | Made legendary, it gets the higher of LegenDoom's boss and normal legendary health. |
| No Headlock | On | The melee headlock refuses it. |
| No Morph | Off | It can't be morphed. |
| Mapwide Roar | Off | Its sight and death sounds at full volume across the map. |
| **Champions** | | |
| Champion Chance | 0 (-1 to 256) | The chance a monster is a Champion (read at each spawn; the type weights take effect on the next map). |
| Mutation Chance | 25 (0 to 256) | The chance a Champion gets a mutation. |
| Item Bundles | On | Champions drop item bundles. |
| Health Bonus Style | Food | Champions' health bonuses as Doom's or as food items. |
| Champion Colors | On | Champions are colored by their kind. |
| Champion Particles | On | Champions give off particles. |
| Champion Aura | On | A glowing ring in its color under each boosted legendary Champion, and a burst when it uses its power. |
| Flat Creep Sprites | On | Champions' creep is drawn as flat sprites. |
| Champion Icons | On | An icon over each Champion. |
| Icon Size | 0.2 (0 to 1) | The Champion icon's size. |
| Icon Alpha | 0.75 (0 to 1) | The Champion icon's opacity. |
| New Ice Color | On | A new ice color (experimental). |
| Friendly Champions | Off | Friendly monsters can be Champions (experimental). |
| Projectile Glow | Off | Champions' projectiles glow in their color (experimental). |
| Projectile Creep | Off | Champions' projectiles spawn creep (experimental). |
| Force Champion Type | off | Forces every Champion to one type (debug). |
| LegenDoom Champions | On | Champions work with LegenDoom's legendaries. |
| Boosted Legendaries | On | Transformed legendary Champions get boosted abilities. |
| Dormant Legendaries | On | Legendary monsters become Champions after transforming. |
| Colorblind Icons | Off | Colorblind icons for Colorful Hell beside the Champion icons. |
| **Champion Weights** | | |
| Reset Weights | (button) | Puts every Champion weight back to its default. |
| Dark Red | 10 (0 to 10) | Dark Red: respawns if its corpse is not disposed of. |
| Red | 10 (0 to 10) | Red: spawns with double health. |
| Orange | 10 (0 to 10) | Orange: explodes on death. |
| Yellow | 10 (0 to 10) | Yellow: moves twice as fast. |
| Dark Green | 10 (0 to 10) | Dark Green: leaves a trail of damaging creep. |
| Green | 10 (0 to 10) | Green: teleports around the map. |
| Cyan | 10 (0 to 10) | Cyan: pushes you around with gusts of wind. |
| Blue | 10 (0 to 10) | Blue: splits into projectiles on death. |
| Indigo | 10 (0 to 10) | Indigo: spawns two clones on death. |
| Violet | 10 (0 to 10) | Violet: fires extra projectiles at random. |
| Pink | 10 (0 to 10) | Pink: resurrects enemies at the cost of its own life. |
| Black | 10 (0 to 10) | Black: deals double damage. |
| Gray | 10 (0 to 10) | Gray: dodges your attacks. |
| White | 10 (0 to 10) | White: leaves a trail of slowing creep. |
| Bronze | 3 (0 to 10) | Bronze: slower, stronger and less hurt by pain. |
| Silver | 2 (0 to 10) | Silver: pulls you in with a magnetic field. |
| Gold | 1 (0 to 10) | Gold: a Midas touch on nearby enemies. |
| **Mutation Weights** | | |
| Titan | 2 (0 to 10) | Titan: massively boosted stats. |
| Undying | 1 (0 to 10) | Undying: never dies. |
| Ghost | 6 (0 to 10) | Ghost: phases in and out of reality. |
| Airborne | 8 (0 to 10) | Airborne: floats at will. |
| Hybrid | 7 (0 to 10) | Hybrid: has a second Champion effect. |
| **Performance** | | |
| Pentagram Every Other Tic | On | LegenDoom Lite's pentagram is drawn every other tic, each mote held two; off: every tic. |
| Kiosk Line Rebuild | On | The kiosk rebuilds only the counter line that changed; off: all its words. |
| Skip Hidden Afterimages | On | LegenDoom Lite's afterimages that Boss Effects Light hides are not made at all; off: made, then hidden. |
| Afterimage Alternator Field | On | LegenDoom Lite's afterimage alternator is kept on the monster; off: an item given and taken. |
| Pooled Trail Beads | On | The thrall trails' beads are pooled VisualThinkers; off: actors moved every tic. |
| Midas Skips Gold | On | The Gold Champion's touch skips monsters already gold; off: given to them too. |
| Creep Stays Put | On | A Champion's flat creep is not moved while it lies on the floor; off: moved every tic. |
| **Logs** | | |
| Kiosk Log | Off | Console lines for the kiosk: drops, purchases, refusals and the gold earned. |
| Debug Log | Off | Console lines for every rule as it fires. |

</details>

<details><summary>RSQ Boss: Legendoom Lite (27 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Legendary Enemy Options** | | |
| Legendary Health % | 300 (100 to 10000) | How much health a legendary monster has, as a share of its own. 300 is three times. |
| Legendary Damage x | 2 (1 to 10) | How many times harder a legendary monster hits. |
| Legendary Boss Health % | 200 (100 to 10000) | How much health a legendary boss has, as a share of its own (cyberdemons and the like). |
| Legendary Boss Damage x | 1.5 (1 to 10) | How many times harder a legendary boss hits. |
| Legendary Extra Chance | No Extra Chance | Extra legendaries on top of the usual few, up to THIS IS YOUR FAULT. |
| DIE.exe | 404 Mode not found | Every monster is legendary. Every single one. |
| Legendary Monsters | Enabled | All Fun Disabled: no monster ever turns legendary. |
| Legendary Bosses | totally gotta have em | Bosses can turn legendary, never do, or always do. |
| Legendary Constraints | Sensible enemies only | Sensible enemies only: just things that count as kills can turn legendary. No legendary trees. |
| Legendary Map Markers | Off | Marks each legendary monster on the automap. |
| Legendary Allies Allowed | Off | An ally can turn legendary and stay on your side. Off: a legendary ally turns on you. |
| Legendary Debug Mode | Off | Prints each monster that turns legendary to the console. |
| **\cqover time every X seconds.** | | |
| Legendaries Over Time | Off | Makes another legendary every few seconds while you play. |
| LoT Interval | 60 | Seconds between new legendaries when Legendaries Over Time is on. |
| **\cqare dropped from Legendary enemies.** | | |
| Item Drop Type | Standard item drops | Whether legendary monsters drop their loot when they die. |
| **\cqof health for a tier directly** | | |
| Tier 1 Health % | 100 | A legendary whose own health reaches this drops tier 1 loot (the highest tier it reaches). |
| Tier 2 Health % | 250 | A legendary whose own health reaches this drops tier 2 loot (the highest tier it reaches). |
| Tier 3 Health % | 500 | A legendary whose own health reaches this drops tier 3 loot (the highest tier it reaches). |
| Tier 4 Health % | 750 | A legendary whose own health reaches this drops tier 4 loot (the highest tier it reaches). |
| Tier 5 Health % | 1000 | A legendary whose own health reaches this drops tier 5 loot (the highest tier it reaches). |
| **\cqflagged enemies, like cyberdemons.** | | |
| Boss Tier 1 Health % | 1500 | A legendary boss whose own health reaches this drops boss tier 1 loot. |
| Boss Tier 2 Health % | 3500 | A legendary boss whose own health reaches this drops boss tier 2 loot. |
| Boss Tier 3 Health % | 7000 | A legendary boss whose own health reaches this drops boss tier 3 loot. |
| Boss Tier 4 Health % | 12500 | A legendary boss whose own health reaches this drops boss tier 4 loot. |
| Boss Tier 5 Health % | 25000 | A legendary boss whose own health reaches this drops boss tier 5 loot. |
| Yholl Mod Options |  | The options of Yholl's other mods that are loaded: DRLA, Final Doomer. |
| Other Mod Options |  | The options of other mods LegenDoom Lite works with that are loaded: Colorful Hell, Shades of Doom. |

</details>

<details><summary>Other Yholl-made Mod menus (2 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| DRLA Options |  | DoomRL Arsenal's own options. |
| Final Doomer Options |  | Final Doomer's own options. |

</details>

<details><summary>All other compatible Mod menus (2 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| Colorful Hell |  | Colorful Hell's own options. |
| Shades of Doom |  | Shades of Doom's own options. |

</details>
<!-- /GEN:options -->

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="works-with"></a><img src="../design/readme_art/heads/miniboss/works-with.gif" alt="Works with" height="44">

| Mod | What changes |
|---|---|
| RSQ Score | Its style points and kill serial fill the meter; the meter sits right of its bar; Boss wins send its "Miniboss Called" row, finishers its "Finisher" row; a Score life spent in a fight loses it; its life crate drops on a win; its gold pays the kiosk and its lives pay LUCKY. Score sends "rank.life" and asks "rank" and "meter.bottom" |
| RSQ Gun Bonsai VR | Its XP on the main hand's gun fills the meter (asked: "level", "xp", "xp.next"). Its daze (RSQ_Dazed) counts as staggered for the VR Finisher |
| RSQ SlowMo | The landing's slow motion ("start.bossfight"), edge arrows on landing thralls ("arrow.add", "arrow.clear"), finisher slow ("g2.slow"). Its DOWN gives the comeback (RSQMB_RSQDownJoin "down.revenge", "down.up") and moves Rank. The Boss bar steps aside while you are DOWN. It asks "meter.x", "meter.w", "meter.h", "meter.bottom", "miniboss", "thrall", "bossfight", "colour" and "fight.target" |
| RSQ VisualRewards | Arrival beams, words over monsters (WEAK!, CRITICAL!, BOSS DEFEATED!, trait words), pops, toasts, the BOSS INCOMING / WIN / LOSS banners, the Boss music scene, and 6 ammo bits each time a Boss loses a life ("burst.ammo"). It asks "bossfor rewards", "wasboss", "bigboss", "bossfight", "tier", "miniboss", "thrall", "boss", "bigname", "meter.*" |
| RSQ Glow In The Dark | The map glow beats red while the meter waits, goes dark for the landing, grey while thralls stand, red in a wind-up, a wave at the Boss's death. It asks "miniboss", "boss", "colour" |
| RSQ Monsters | The world tier (rsq_mon_worldtier) sets fight colours and is stepped by wins, losses and Rank; Boss and thrall types from its ColorfulHell roster; EX monsters are the Big Bosses (each with its own kit, its act given as RSQMB_ActPhase); tier changes are held back during a fight |
| RSQ Gun Cards | Its wrist reader answers the pulse check ("pulse"); its Stays After and Watch Card: Always are read for the card (Always shows it whenever its face is turned to you and you look its way); REPAIR uses its Weapon Condition ("cnd.on", "cnd.worn", "cnd.fix"). It asks "fightcard.up" |
| BD22 VR Reloaded | The kiosk's offers and purchases (RSLD_KioskService); the Boss's own legendary drop is taken by the kiosk ("kiosk.take"). Its fatality, execution and stealth-kill tokens are taken (No BD22 Fatalities); its knock-down counts as staggered |
| LegenDoom | Thralls and the Boss are made legendary (Legendary Thralls); the Boss gets the higher of LegenDoom's boss and normal legendary health; LegenDoom Lite stands down |
| RSQ Tactical Rig | Asks "callin" (its watch-check gun move leaves Use alone while it is 1; always 0 now: the watch check calls no fight) and "wasboss" |
| RSQ Melee, RSQ Grapple | Melee asks "bossfor" "headlock": a Boss refuses the headlock (No Headlock). Grapple asks "invulnerable": an invulnerable Boss is not kicked or air-spiked. Their melee damage types count for finishers |
| RSQ ShieldSaw | Asks "bossfor" "ldhealth" (a Boss's legendary health). Its grind and disc count for finishers |
| RSQ Saber, RSQ Whip | Their damage types count for finishers |
| RSQ Graveyards with Legion of Bones | Graves Rise ("bones.graves"), at a fight whose Graves Rise Chance roll wins; its stones beat with the waiting meter ("stones.pulse") |
| Services this mod answers | RSQMB_Service: miniboss, thrall, wasboss, lives, invulnerable, shield, living, legendary, colour, bossfight, tier, bigboss, ex, ex.ready, rank, rank.tier, rank.step (RSQ Arcade Systems' knife switch: one color up or down), director, director.relax, bossfights, fightcard.up, meter, meter.ready, bossfor (rewards, headlock, ldhealth), rank.life, power, power.colour, power.comeback (a player's damage multiplier now in thousandths, its colour part, the comeback's tics left; RSQ Score's DMG readout reads them); ui: meter.bottom, meter.x, meter.w, meter.h; objects: boss, thrall, fight.target; strings: powers, bigname; always 0: enraged, greed, window, segments, shielded, callin. RSQMB_GCopyService: reader, inspect, inspect.tics, inspect.any, pulse, pose.why |

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="limits"></a><img src="../design/readme_art/heads/miniboss/limits.gif" alt="Limits" height="44">

- There is no key of its own: every call is Use on the Start Fight card (with Call It In on), or the timer. The watch check and Use call nothing.
- Use is not taken from the engine: the press that calls a fight also does whatever Use does where you stand.
- With the meter full, any Use press while the gold card shows, or within 2 s of a pulse check (the card lingers), calls the fight, even one meant for a door.
- The card needs VR hand poses; out of VR a fight only comes by itself.
- A map holds one miniboss for about every 124 monsters on Doom II (Minibosses by the Map Pack: the number follows the pack you loaded, see Your maps); after its last the meter fills no more on that map and the Big Boss bar shows in its place.
- The kiosk needs BD22 VR Reloaded's kiosk service (it needs LegenDoom) and RSQ Score; without them a won Boss drops its legendary as before. Offers are only for guns you carry, a different gun each (fewer offers when you carry fewer; a Big Boss's kiosk repeats a gun with another effect instead); with none, there is no kiosk. One legendary a gun: the kiosk's guns are yours without a legendary where you have them; when every gun of yours has one, its offers say THIS GUN HAS A LEGENDARY ALREADY and are refused before any gold is taken. One weapon a kiosk (REPAIR is not limited).
- The scan cannot name a pack's own monsters before you play its maps (the game gives mods no list of which number is which monster); it learns them a second into each map.
- Nothing in a fight changes colour or body: RSQ Monsters' tier changes are turned back while it is on, and Rank waits to write the world tier until it ends.
- A thrall drops no gun.
- The Boss never gets the engine's BOSS flag; it counts as a boss only for the rows under Counts as Boss.
- A Big Boss comes alone; without RSQ Monsters it is the map's strongest monster type.
- Without RSQ VisualRewards there are no beams (Doom's teleport fog instead), the big words are printed on screen, and a Boss's lost life throws no ammo bits.

<p align="center"><img src="../design/readme_art/mods/miniboss_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/miniboss/credits.gif" alt="Credits" height="44">

The full list is in **CREDITS.txt**.

- **Tartlman** (*Minibosses!* v0.1.1, 2019): the mod this rebuilds (a miniboss with extra lives and thralls tied to it
  by trails) and its effects in the IWAD's own sprites. Kept unmodified in original/. The thrall markers, chains and ring
  of fire are rebuilt to match its effect actors' settings and states and its controller's placement exactly (owner
  2026-11-17); the rest of its code is not copied.
- **presidentkoopa:** the set piece's design, the miniboss fight (the meter, the call-in, the arrival, the drops) and the
  reworked fight (the staggered arrival, the HUD bars, the words).
- **Joshua Hard** (*Dynamic Enemy Reinforcements* v3, MIT): the idea of landing reinforcements on the map's own
  monster start spots (none of its code).
- **coldcite** (*Top HP Bars*): the bar art, via RSQ VisualRewards.
- **Mikk-** (*mk_champions*, 2021-03-09): the Champions, built in (with its own art credits: game-icons.net, Yuyu3, Edmund McMillen / Nicalis, Freedoom's authors, Amuscaria, Dazz); the list in CREDITS.txt.
- **Yholl** (*LegenDoom Lite*), with Kyle873, Marrub, Edward850 and TerminusEst13: LegenDoom Lite, built in; the list in CREDITS.ldlite.
- **id Software:** the sprites, sounds and small-font X, read from the IWAD (not shipped).
- **QuestZDoom** (Emawind and Team Beef): the engine and its VR hand API.

Written from the code at commit a283738bb, 2026-11-27; updated the same day for the owner's answers (F1 to F4, one weapon a kiosk, the ammo burst when a Boss loses a life), and for the owner's rising made rare (Graves Rise Chance, 30).
