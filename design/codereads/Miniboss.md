# Miniboss (RSQ Boss): code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Miniboss/zscript/rsqmb/`; `champions/` is Mikk's Champions, built in; `original/` does not ship.

## The short version, for the owner

**What it costs today.** 1.1% of the game's logic time on average, but it comes in lumps. A Boss fight was measured at 4.25 ms of script a tic for the whole game (Linux rig, 2026-11-27, already down from 5.30). Outside a fight the mod should cost almost nothing, and it does not yet.

**The way to make it fast without changing the look:**

1. **The champion ring looks through every object in the map 17 times a second**, all map long, to find champions that just woke up. A champion can say so itself, once.
2. **Every monster gets its own watcher for the first 3 seconds of a map**, asking each tic "are you legendary yet?". The answer is known for the whole map at one moment. One pass does it.
3. **Outside a fight, about a dozen jobs still run every tic**, and look the same meter up in your 221-item inventory several times. Keep the meter in hand; run most jobs only while a fight is on or landing.
4. **Champions still asks by name.** Every monster shot is checked against up to seven name tokens on the shooter. One number kept on the champion answers all of them.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Redraw the fight's effect sprites (weak points, crosshairs, landing marks, thrall beads) as pictures in their own colors? | It may cure gray voxel barrels and ammo during Boss fights: these sprites use the drawing mode that caused it before | The beads would keep a set of fixed colors in place of a random one each fight | Yes. Look for gray voxels in your next fight first |
| 2 | Drop the full "every kind of Champion" set-up you never use? | Champions' own random roll is off by default; only legendaries become champions | Nothing at your settings. Champion Chance in Test and Debug would go | Keep it: it costs nothing once steps 1, 2 and 4 are done |
| 3 | Remove leftovers: the classic arrival, the old wrist quad, the greed clean-up for saves before 11-17 | Less code to keep right | Classic arrival is still a menu choice; the other two you never see | Remove the last two. Keep Classic only if you use it |

**Faults worth knowing** (section 7): the menu still says to break the Shielded Boss's shell from behind, but since 12-15 there is nothing to break; and effect sprites in fights break the "no stencil sprites" rule.

## 1. What it does for the player

You earn a Boss fight and call it in. Kills, kill chains and moving through the map fill a meter beside Score. When it is full it turns gold and beats. You turn the inside of your off-hand wrist to your eyes, press Use on the card, and the Boss comes: slow motion and dark, its helpers ("thralls") landing round you, then the Boss itself, bigger than life.

The Boss has three lives and one trick of its own. Its thralls take most of the damage for it until they die. It winds up big attacks with weak points; break them and it staggers and takes double damage. Win, and the monsters go up a color, a Score life drops, and a shop of legendary guns stands where it fell. Every fight fills a quarter of a second bar; when that is full a Big Boss comes, alone.

Under it all runs Rank, 0 to 100: play well and the monsters climb the color ladder, and so does your damage. A map scanner reads the maps you loaded and sizes the whole thing to them. LegenDoom Lite (legendary monsters) and Mikk's Champions (colored monsters with powers) are built in.

## 2. Features

The README (`Miniboss/README.md`) has every number for the player. This list is what a rebuild must have. "After" says what happens on death, load or a new map.

| # | What you see, hear or feel | What starts it | Settings (default) | After; your words |
|---|---|---|---|---|
| 1 | The Boss meter beside Score, red then gold | Kills, chains within 3 s, 3 m moved every 2 s, Score style, Gun Bonsai XP (bossfight.zs:300-398) | Bosses on; Meter Speed 1; Meter Fills From both | Kept on you between maps; "just give the meter some life when it fills"; "smaller than the score" |
| 2 | It fills slower on a crowded map | Map start (bossfight.zs:238) | Meter Follows Map Size on | "address 3" (12-19) |
| 3 | The room glow beats while it waits | A full meter (bossfight.zs:392-397) | none | Glow In The Dark does it |
| 4 | The Start Fight card inside the off-hand wrist: gray, gold, or BIG BOSS! | A pulse check: the inside of the wrist turned to your eyes (bossfight.zs:667-719) | Wrist Card on; Call It In on | "Look at it, it shows"; "It stays 2 s after"; "ONLY use on Start Fight" |
| 5 | The fight comes by itself after 60 s, and says why it waits | (bossfight.zs:405-420, bossfight.zs:782-800) | Arrives By Itself 60; Ignore Spawn Restrictions on; Map Start Wait 60; Cooldown 90 | "below it we can say No Miniboss: Low Health / No Room" |
| 6 | The arrival: slow, dark, crosshairs mark each thrall's spot, beams, then the Boss in front at 1.25 size | The call (arrival2.zs, bossfight.zs) | Arrival Around You; Stage Turn 3 s; ring 400 to 700; Clear in Front 60 | "around 3 s, slow motion kept"; "we go to darkdoomz blackest setting and our slowest slomo so the player can find the miniboss" |
| 7 | Classic arrival: all in front, held five seconds | Setting | Arrival Classic | "the time extended to maybe 5 seconds" |
| 8 | Boss music | A fight (handler.zs:503) | Boss Music on | Level music comes back |
| 9 | The Boss bar: name, color, lives, GUARD, thralls | A fight (bossbar.zs:375-556) | none | "a hud boss health bar where Be Quick or Be Dead is"; "raise the bar some"; the guard's gray drains (12-15) |
| 10 | Thralls cut the Boss's damage: 20% of each blow with all alive (boss.zs:233-237) | A fight | Thralls 3; Thrall Health 3 to 4 | |
| 11 | A thrall's death takes away the power it gave (boss.zs:338-364) | | Inherit Powers on; Power Cap 5 | "at most five different powers"; "LOSE" |
| 12 | Lives: it refills, cannot be hurt for 5 s, throws ammo, steps up, up to 2 thralls come back | A life lost (boss.zs:309-332) | Lives 3; Invulnerable 5; Thrall Waves on, 2 back | "Ammo burst when the Boss steps up"; "EVERYBODY TELEPORTS IN, THERE'S A BEAT AND THEN THEY BOOST" |
| 13 | Its life is sized by time: about 20 s of your own damage | (bigfix.zs) | Boss Life by Time on, 20 s; two rows that take your upgrades out of the sum, both on | "make miniboss fights tougher"; "Yes, build it" |
| 14 | One trait: Summoner, Charger, Shielded, Splitter, with its aura | A normal Boss fight (traits.zs) | Boss Traits on, each on | "'Summoner!' is enough, who needs the explanation" |
| 15 | Telegraphed attack: a roar, red room, WEAK! points; break them all for CRITICAL! | Every 20 s at Rank 0, 10 s at 100 (telegraph.zs:133-141) | Telegraphed Attack on | "20 s at low rank, down to 10 s at high rank"; "i don't know if i hit them, there's no feedback" |
| 16 | Big shots, a fire ring with gaps, or a slow ball if you miss | (telegraph.zs) | same | |
| 17 | Melee finishers on a staggered thrall or Boss | A melee hit (finisher.zs:115-184) | Melee Finishers on, one row a weapon | No word over it: "i didn't ask for FINISHER!" |
| 18 | Camp for 8 s and a thrall is sent at you | (camp.zs:25-85) | Camping Pressure on; 8 s; 128 units | |
| 19 | The Boss shrinks to fit a low ceiling | (boss.zs:765-794) | none | "the boss is too big for the ceiling in many maps" |
| 20 | Nothing in a fight changes color or body | (fight.zs:155-223) | none | "they keep their colour and their body from landing to death" |
| 21 | Win: tier up, life crate, Score row, Big Boss bar +25%, kiosk | The Boss dies, whoever struck last (handler.zs:479-509) | Boss Kiosk on | "win or lose it moves the big boss bar onto the screen and increases it by 25%" |
| 22 | Lose: they leave on beams, BOSS WINS!, tier down | A Score life spent, or leaving the map (tierup.zs:285-330) | none | |
| 23 | Thralls drop no gun | Their death (thralldrops.zs) | none | "thralls should drop no weapons" |
| 24 | The Big Boss: arrival card, three weak points, x3 damage, GUARD while its summons live, its own acts by kind | Bar full (bigboss.zs, bigacts.zs, `bk/`) | Big Boss on; life 60 s | "both, same rules. on a timer or we call"; "Big Boss BREAK! is x3 damage for 4 s" |
| 25 | The Big Boss bar survives a death's reload | (bigboss.zs:285-309) | none | |
| 26 | The kiosk: three offers, prices in gold, LUCKY, REPAIR, a helmet for a player level | 2 s still within 3 m (kiosk.zs:1371-1444) | prices 150, 250, 500, 900 | "it goes away after 1 purchase"; "one weapon purchase per kiosk"; "Three levels only" |
| 27 | Its trigger takes your gun's trigger while you point at an offer | (kiosk.zs:1968-2000) | none | "Calling a Bossfight must never also move the gun" |
| 28 | Rank and its line under the meter; RANK UP | Kills, unhurt combat, heavy hits, DOWN, deaths (rank.zs:415-553) | Rank Difficulty on; Rank Ceiling on | "how do we rank up? i don't see it a lot in game"; "slow it"; "they can't be the sole arbiter" |
| 29 | The director brings a fight sooner when it is quiet, holds it when it is hot | (rank.zs:558-600) | Director on | |
| 30 | Your damage climbs with the color; x1.5 for 10 s after a REVENGE or REVIVE | (power.zs:130-168) | 0.1 a color; Comeback 1.5, 10 s | "do both right now" |
| 31 | The map scan: how many minibosses, how fast the meter, how high Rank | Session start and one second into each map (mapscan.zs:377-418) | Map Set Scan on; Minibosses by the Map Pack on, 30 | "where is our pk3/wad scanner" |
| 32 | VR finisher: melee a downed or dazed monster and it is gibbed | (vrfinish.zs:95-143) | VR Finisher on | |
| 33 | No Brutal Doom fatality scenes | (vrfinish.zs:60-80) | No BD22 Fatalities on | |
| 34 | Legendary monsters: 3x health, change at half, drop loot, a glow, after-images and a drawn star | Map start (ldlite.zs) | LegenDoom Lite on; stands down when LegenDoom is loaded | "the legendoom lighting effect ... a hit on my pc" |
| 35 | Champions: 18 colors, each with a power, icon, particles, trail or creep | A legendary that wakes | LegenDoom Champions, Dormant, Boosted on; Champion Chance 0 | "champions everywhere from the start, they should be dormant boosted" |
| 36 | Champion Aura: a turning ring in its color, a burst when it attacks | A woken legendary champion near you (champaura.zs) | Champion Aura on | Your approved look of 12-14 |
| 37 | Graves rise at a fight | (fight.zs) | off; 30% | Needs RSQ Graveyards |
| 38 | Boss Effects Light | Setting (handler.zs:60) | Full | "i like the sprites and the lights but maybe i dont need so many of them" |

Kept in a save: the fight, its thralls, the meters, Rank. A fight cut by a load goes on. The meter is emptied when you leave the Tutorial map (handler.zs:157-166).

## 3. Every setting

All are this machine's own. The champion rows are Mikk's names. One number needs care: `rsqmb_champ_was` holds what Champion Chance was before an arrival forced it, so a save made in the middle does not keep it forced (handler.zs:81-88).

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqmb_enabled` | nosave bool | true | Bosses | bossfight.zs:151, mapscan.zs:415 | - |
| `rsqmb_bf_speed` | nosave float | 1.0 | Meter Speed (0.25 to 4) | bossfight.zs:230 | - |
| `rsqmb_bf_callin` | nosave bool | true | Call It In | bossfight.zs:677 (+1) | - |
| `rsqmb_bf_auto` | nosave int | 60 | Arrives By Itself (0 to 300) | bigboss.zs:95, bossfight.zs:253 (+1) | - |
| `rsqmb_bf_first` | nosave int | 60 | Map Start Wait (0 to 300) | bossfight.zs:787 (+1) | - |
| `rsqmb_bf_cooldown` | nosave int | 90 | Cooldown (0 to 600) | bossfight.zs:789 | - |
| `rsqmb_bf_cap1` | nosave int | 1 | Per Map Cap (1 to 10) | bossfight.zs:217 | - |
| `rsqmb_bf_minhp` | nosave int | 40 | Wait Under Health (0 to 100) | bossfight.zs:795 (+1) | - |
| `rsqmb_bf_busy` | nosave int | 3 | Wait Over Monsters (0 to 20) | bossfight.zs:802 (+1) | - |
| `rsqmb_bf_dynamic` | nosave bool | true | Minibosses by the Map Pack | bossfight.zs:212, mapscan.zs:415 | - |
| `rsqmb_bf_pack_fights` | nosave int | 30 | Minibosses a Map Pack (10 to 60) | mapscan.zs:330 | - |
| `rsqmb_bf_space_min` | nosave int | 60 | Fewest Monsters a Miniboss (20 to 200) | mapscan.zs:331 | - |
| `rsqmb_bf_space_max` | nosave int | 250 | Most Monsters a Miniboss (100 to 1000) | mapscan.zs:331 | - |
| `rsqmb_bf_dyn_cap` | nosave int | 5 | Most Minibosses a Map (1 to 10) | mapscan.zs:338 | - |
| `rsqmb_bf_mapsize` | nosave bool | true | Meter Follows Map Size | bossfight.zs:238 | - |
| `rsqmb_bf_ignore` | nosave bool | true | Ignore Spawn Restrictions | bossfight.zs:781 | - |
| `rsqmb_bf_near` | nosave float | 384 | Nearest Arrival (128 to 2048) | bossfight.zs:940 | - |
| `rsqmb_bf_far` | nosave float | 1024 | Farthest Arrival (256 to 4096) | bossfight.zs:940 | - |
| `rsqmb_bf_exit` | nosave float | 768 | Exit Distance (0 to 2048) | bossfight.zs:796 (+1) | - |
| `rsqmb_bf_slow` | nosave float | 3 | Landing Slow Motion (0 to 5) | bossfight.zs:1228 | - |
| `rsqmb_bf_style` | nosave float | 0.25 | Score Style Fill (0 to 2) | bossfight.zs:369 | - |
| `rsqmb_bf_xp` | nosave float | 0.2 | Gun Bonsai XP Fill (0 to 2) | bossfight.zs:433 | - |
| `rsqmb_bf_from` | nosave int | 2 | Meter Fills From | bossfight.zs:280 | - |
| `rsqmb_bf_graves` | nosave bool | false | Graves Rise | bossfight.zs:1280, menurows.zs:53 | - |
| `rsqmb_bf_graves_chance` | nosave int | 30 | Graves Rise Chance (0 to 100) | bossfight.zs:1286 | - |
| `rsqmb_bf_graves_mode` | nosave int | 0 | Graves Rise Mode | bossfight.zs:1294, menurows.zs:53 | - |
| `rsqmb_bf_graves_radius` | nosave float | 1024 | Graves Radius (256 to 4096) | bossfight.zs:1298 | - |
| `rsqmb_bf_hud` | user bool | true | Show Meter | hud.zs:55 | - |
| `rsqmb_bf_hud_size` | user float | 1.5 | Meter Size (0.5 to 2.5) | hud.zs:93 | FlashFlare, SlowMo, VisualRewards |
| `rsqmb_thralls` | nosave int | 3 | Thralls (1 to 8) | bossfight.zs:879 | - |
| `rsqmb_legend_thralls` | nosave bool | true | Legendary Thralls | handler.zs:230, bossfight.zs:1674 | - |
| `rsqmb_inherit` | nosave bool | true | Inherit Powers | handler.zs:295 (+1), bossfight.zs:1608 | - |
| `rsqmb_inherit_cap` | nosave int | 5 | Power Cap (0 to 12) | handler.zs:317 | - |
| `rsqmb_lives` | nosave int | 3 | Lives (1 to 9) | bossbar.zs:496, handler.zs:253, bigcard.zs:62 | Controls |
| `rsqmb_invuln` | nosave float | 5.0 | Invulnerable (0 to 15) | handler.zs:66 | - |
| `rsqmb_slow_depth` | nosave int | -1 | Slow Depth (0 to 90) | handler.zs:67 | - |
| `rsqmb_bf_slowest` | nosave bool | true | Landing At Slowest | bossfight.zs:1233 | - |
| `rsqmb_bf_dark` | nosave bool | true | Landing In The Dark | bossfight.zs:1238 | - |
| `rsqmb_bf_music` | nosave bool | true | Boss Music | bossfight.zs:1497 | - |
| `rsqmb_score` | nosave bool | true | Score Awards | handler.zs:69 | - |
| `rsqmb_tierup` | server bool | true | none | tierup.zs:78 (+3) | - |
| `rsqmb_arrival` | nosave int | 1 | Arrival | arrival2.zs:155 | - |
| `rsqmb_arr_stage` | nosave float | 3.0 | Stage Turn (0 to 5) | arrival2.zs:156 | - |
| `rsqmb_arr_ring_min` | nosave float | 400 | Thrall Ring Nearest (128 to 1536) | arrival2.zs:193 | - |
| `rsqmb_arr_ring_max` | nosave float | 700 | Thrall Ring Farthest (192 to 2048) | arrival2.zs:193 | - |
| `rsqmb_arr_front` | nosave float | 60 | Clear in Front (0 to 150) | arrival2.zs:194 | - |
| `rsqmb_arr_step_min` | nosave float | 0.5 | Thrall Gap Least (0.1 to 3) | arrival2.zs:270 | - |
| `rsqmb_arr_step_max` | nosave float | 1.0 | Thrall Gap Most (0.1 to 3) | arrival2.zs:271 | - |
| `rsqmb_arr_mark` | nosave float | 0.75 | Spot Mark (0.25 to 2) | arrival2.zs:158 | - |
| `rsqmb_arr_bossinv` | nosave float | 1.5 | Landing Invulnerable (0 to 5) | arrival2.zs:157 | - |
| `rsqmb_camp` | nosave bool | true | Camping Pressure | camp.zs:31 | - |
| `rsqmb_camp_secs` | nosave float | 8 | Camping After (2 to 60) | camp.zs:33 (+1) | - |
| `rsqmb_camp_radius` | nosave float | 128 | Camping Radius (32 to 1024) | camp.zs:32 (+1) | - |
| `rsqmb_boss_rewards` | nosave bool | true | Boss Kill Rewards | service.zs:157 | - |
| `rsqmb_boss_ldhealth` | nosave bool | true | Legendary Boss Health | handler.zs:388, bossfight.zs:1614 | - |
| `rsqmb_boss_roar` | nosave bool | false | Mapwide Roar | handler.zs:71 | - |
| `rsqmb_boss_nomorph` | nosave bool | false | No Morph | handler.zs:72 | - |
| `rsqmb_boss_noheadlock` | nosave bool | true | No Headlock | service.zs:158 | - |
| `rsqmb_fx` | user bool | true | Effects | handler.zs:73, fx.zs:111 (+7) | - |
| `rsqmb_bossfx` | nosave int | 1 | Boss Effects | handler.zs:60 | VisualRewards |
| `rsqmb_debug` | nosave noarchive bool | false | Debug Log | bigboss.zs:291, ldlite.zs:302 (+1), power.zs:165, 6 more files | - |
| `rsqmb_ex_force` | server noarchive string | "" | none | bigboss.zs:201 | - |
| `rsqmb_wristcard` | user bool | true | Wrist Card | bossfight.zs:669 | - |
| `rsqmb_champ_was` | nosave int | -2 | none | handler.zs:83 (+1), bossfight.zs:1657 | - |
| `rsqmb_kiosk` | nosave bool | true | Boss Kiosk | tierup.zs:99 (+9), kiosk.zs:127 (+11) | - |
| `rsqmb_kiosk_range` | nosave float | 3.0 | Kiosk Range (1.0 to 6.0) | kiosk.zs:1402 | - |
| `rsqmb_kiosk_wait` | nosave float | 2.0 | Kiosk Wait (0.5 to 5.0) | kiosk.zs:1403 | - |
| `rsqmb_kiosk_safe` | nosave bool | true | Kiosk Safe Zone | kiosk.zs:171 | - |
| `rsqmb_kiosk_safe_m` | nosave float | 3.0 | Kiosk Safe Zone Reach (1.0 to 8.0) | kiosk.zs:174 | - |
| `rsqmb_win_plevels` | nosave int | 1 | Boss Win (0 to 3) | tierup.zs:98 | - |
| `rsqmb_bigwin_guns` | nosave int | 1 | Big Boss Win: Both Guns (0 to 3) | tierup.zs:96 | - |
| `rsqmb_bigwin_plevels` | nosave int | 2 | Big Boss Win (0 to 5) | tierup.zs:95 | - |
| `rsqmb_kiosk_helmet` | nosave bool | true | Kiosk Player Level Offer | kiosk.zs:144 | - |
| `rsqmb_kiosk_once` | nosave bool | true | Kiosk Leaves After A Purchase | kiosk.zs:1806 (+1) | - |
| `rsqmb_kiosk_price_common` | nosave int | 150 | Common Price (0 to 2000) | kiosk.zs:400 | - |
| `rsqmb_kiosk_price_uncommon` | nosave int | 250 | Uncommon Price (0 to 3000) | kiosk.zs:401 | - |
| `rsqmb_kiosk_price_rare` | nosave int | 500 | Rare Price (0 to 5000) | kiosk.zs:402 | - |
| `rsqmb_kiosk_price_epic` | nosave int | 900 | Epic Price (0 to 8000) | kiosk.zs:404 | - |
| `rsqmb_kiosk_gunprice` | nosave bool | true | Price by Gun | kiosk.zs:264 | - |
| `rsqmb_kiosk_lucky_gold` | nosave int | 300 | Lucky Price (0 to 2000) | kiosk.zs:253 | - |
| `rsqmb_kiosk_log` | nosave bool | false | Kiosk Log | kiosk.zs:368 | - |
| `rsqmb_kiosk_repair_per` | nosave float | 1.0 | Repair Gold per Point (0 to 10) | kiosk.zs:392 | - |
| `rsqmb_kiosk_repair_min` | nosave int | 10 | Repair Minimum (0 to 200) | kiosk.zs:392 | - |
| `rsqmb_kiosk_choices` | nosave int | 3 | Kiosk Choices (1 to 3) | kiosk.zs:564 | - |
| `rsqmb_ex` | nosave bool | true | Big Boss | bigboss.zs:45 (+1) | - |
| `rsqmb_big_ttk` | nosave float | 60 | Big Boss Life (30 to 180) | bigfix.zs:124, bigcard.zs:52 | - |
| `rsqmb_big_actinv` | nosave float | 2.0 | Big Boss Act Change (0 to 10) | bigfix.zs:41 | - |
| `rsqmb_big_dpswin` | nosave float | 180 | Damage Measured Over (30 to 900) | bigfix.zs:104 | - |
| `rsqmb_big_dpsmin` | nosave float | 10 | Judge After (1 to 120) | bigfix.zs:115 | - |
| `rsqmb_rank_on` | nosave bool | true | Rank Difficulty | rank.zs:146 | - |
| `rsqmb_scan` | nosave bool | true | Map Set Scan | bossfight.zs:212, rank.zs:333, mapscan.zs:380 (+1) | - |
| `rsqmb_scan_debug` | nosave noarchive bool | false | none | mapscan.zs:417 | - |
| `rsqmb_set_scale` | nosave noarchive float | 1.0 | none | mapscan.zs:386 (+1) | - |
| `rsqmb_rank_ceil_size` | nosave bool | true | Ceiling Follows Map Size | rank.zs:333 | - |
| `rsqmb_rank_slow` | nosave bool | true | Slow Rank | rank.zs:115 | - |
| `rsqmb_rank_ceiling` | nosave bool | true | Rank Ceiling | rankshow.zs:45, handler.zs:118, rank.zs:264 | - |
| `rsqmb_power_step` | nosave float | 0.10 | Your Damage a Color (0 to 0.3) | power.zs:62 (+1) | - |
| `rsqmb_comeback_mult` | nosave float | 1.5 | Comeback Damage (1 to 3) | power.zs:87 (+1) | - |
| `rsqmb_comeback_secs` | nosave float | 10 | Comeback Seconds (0 to 30) | power.zs:153 | - |
| `rsqmb_rank` | server float | -1.0 | Rank (-1 to 100) | rank.zs:148 (+2) | Controls |
| `rsqmb_rank_start` | nosave float | 0.0 | Starting Rank (0 to 100) | rank.zs:663 | - |
| `rsqmb_rank_life_won` | nosave float | 6.0 | Rank Up per Life (0 to 24) | handler.zs:113, rank.zs:372 | - |
| `rsqmb_rank_life_lost` | nosave float | 3.0 | Rank Down per Life (0 to 24) | handler.zs:111, rank.zs:372 | - |
| `rsqmb_boss_ttk_on` | nosave bool | true | Boss Life by Time | bigfix.zs:147 | - |
| `rsqmb_boss_ttk_gb` | nosave bool | true | Gun Levels Shorten Fights | power.zs:116 | - |
| `rsqmb_boss_ttk_fair` | nosave bool | true | Fights Respect Your Upgrades | bigfix.zs:135 (+1) | - |
| `rsqmb_power_pastred` | nosave bool | true | Power Past Red | power.zs:33 | - |
| `rsqmb_boss_ttk` | nosave float | 20.0 | Boss Life (5 to 120) | bigfix.zs:150 | - |
| `rsqmb_thrall_hp` | nosave float | 3.0 | Thrall Health (0.5 to 5) | bigfix.zs:182 | - |
| `rsqmb_thrall_health` | nosave int | 0 | Boss Thrall Health | bigfix.zs:186 | Controls |
| `rsqmb_thrall_hp_top` | nosave float | 4.0 | Top Thrall Health (0.5 to 8) | bigfix.zs:182 | - |
| `rsqmb_thrall_waves` | nosave bool | true | Thrall Waves | waves.zs:71 | - |
| `rsqmb_thrall_wave_n` | nosave int | 2 | Thralls Back Each Life (1 to 8) | waves.zs:123 | - |
| `rsqmb_boss_actup` | nosave bool | true | Boss Steps Up | bigacts.zs:231 | - |
| `rsqmb_boss_act_speed` | nosave float | 0.15 | Each Life Faster By (0 to 1) | bigacts.zs:235 | - |
| `rsqmb_boss_act_thralls` | nosave int | 1 | none | **nothing** | - |
| `rsqmb_boss_act_extra` | nosave int | 0 | Fresh Thralls Each Life (0 to 6) | bigacts.zs:249 | - |
| `rsqmb_rank_speed` | nosave float | 1.0 | Rank Speed (0 to 4) | rank.zs:380 | - |
| `rsqmb_rank_hud` | user bool | true | Show Rank | hud.zs:180 | - |
| `rsqmb_dir` | nosave bool | true | Director | rank.zs:147 | - |
| `rsqmb_dir_hold` | nosave int | 6 | Director Hold (0 to 30) | rank.zs:604 | - |
| `rsqmb_dir_relax` | nosave int | 20 | Relax After (0 to 120) | rank.zs:469 (+1) | - |
| `rsqmb_tell` | nosave bool | true | Telegraphed Attack | telegraph.zs:537 (+2) | - |
| `rsqmb_tell_slow` | nosave float | 20.0 | Windup Low Rank (3 to 60) | telegraph.zs:135 | - |
| `rsqmb_tell_fast` | nosave float | 10.0 | Windup Top Rank (3 to 60) | telegraph.zs:136 | - |
| `rsqmb_tell_windup` | nosave float | 3.0 | Windup Length (1 to 8) | telegraph.zs:243 | - |
| `rsqmb_tell_act_sooner` | nosave float | 0.15 | Each Act Sooner (0 to 0.5) | telegraph.zs:139 | - |
| `rsqmb_tell_act_harder` | nosave float | 0.25 | Each Act Harder (0 to 2) | telegraph.zs:148 | - |
| `rsqmb_tell_dmg` | nosave float | 15.0 | Big Attack Damage (1 to 100) | telegraph.zs:146 | - |
| `rsqmb_tell_dmg_tier` | nosave float | 0.06 | Damage per Tier (0 to 0.5) | telegraph.zs:147, traits.zs:705 | - |
| `rsqmb_tell_dmg_big` | nosave float | 1.5 | Big Boss Attack (0.5 to 5) | telegraph.zs:149 | - |
| `rsqmb_tell_attack` | nosave int | 0 | Boss Big Attack | telegraph.zs:181 | - |
| `rsqmb_tell_red` | nosave bool | true | Red Room | telegraph.zs:249 (+2) | - |
| `rsqmb_wp_hp` | nosave int | 40 | Weak Point Health (10 to 2000) | telegraph.zs:293 | - |
| `rsqmb_wp_hp_big` | nosave int | 60 | Big Boss Point Health (10 to 2000) | telegraph.zs:293 | - |
| `rsqmb_break_secs` | nosave float | 3.0 | Break Length (0.5 to 10) | telegraph.zs:471 | - |
| `rsqmb_break_mult` | nosave float | 2.0 | Break Damage (1 to 10) | telegraph.zs:472 | - |
| `rsqmb_break_secs_big` | nosave float | 4.0 | Big Boss Break (0.5 to 10) | telegraph.zs:471 | - |
| `rsqmb_break_mult_big` | nosave float | 3.0 | Big Boss Break (1 to 10) | telegraph.zs:472 | - |
| `rsqmb_break_thralls` | nosave bool | true | Break Staggers Thralls | telegraph.zs:483 | - |
| `rsqmb_wp_drop_health` | nosave int | 10 | Point Drop Health (0 to 100) | telegraph.zs:453 | - |
| `rsqmb_wp_drop_armor` | nosave int | 10 | Point Drop Armor (0 to 100) | telegraph.zs:453 | - |
| `rsqmb_break_drop_health` | nosave int | 40 | Break Drop Health (0 to 200) | telegraph.zs:481 | - |
| `rsqmb_break_drop_armor` | nosave int | 25 | Break Drop Armor (0 to 200) | telegraph.zs:481 | - |
| `rsqmb_traits` | nosave bool | true | Boss Traits | traits.zs:75 | - |
| `rsqmb_trait_summoner` | nosave bool | true | Summoner | traits.zs:80 | - |
| `rsqmb_trait_charger` | nosave bool | true | Charger | traits.zs:81 | - |
| `rsqmb_trait_shielded` | nosave bool | true | Shielded | traits.zs:82 | - |
| `rsqmb_trait_splitter` | nosave bool | true | Splitter | traits.zs:83 | - |
| `rsqmb_trait_sum_secs` | nosave float | 15.0 | Summon Every (3 to 60) | traits.zs:340 | - |
| `rsqmb_trait_sum_cast` | nosave float | 1.5 | Summon Cast (1 to 5) | traits.zs:415 | - |
| `rsqmb_trait_sum_min` | nosave int | 2 | Summon Least (1 to 8) | traits.zs:387 | - |
| `rsqmb_trait_sum_max` | nosave int | 3 | Summon Most (1 to 8) | traits.zs:387 | - |
| `rsqmb_trait_sum_cap` | nosave int | 6 | Fodder Cap (0 to 24) | traits.zs:388 | - |
| `rsqmb_trait_sum_cut` | nosave float | 10.0 | Cast Cut (1 to 50) | traits.zs:428 | - |
| `rsqmb_trait_chg_secs` | nosave float | 10.0 | Charge Every (3 to 60) | traits.zs:511 | - |
| `rsqmb_trait_chg_wind` | nosave float | 1.2 | Charge Windup (1 to 4) | traits.zs:512 | - |
| `rsqmb_trait_chg_speed` | nosave float | 26.0 | Charge Speed (8 to 64) | traits.zs:620 | - |
| `rsqmb_trait_chg_dmg` | nosave float | 20.0 | Charge Damage (0 to 100) | traits.zs:705 | - |
| `rsqmb_trait_chg_push` | nosave float | 20.0 | Charge Knockback (0 to 60) | traits.zs:708 | - |
| `rsqmb_trait_chg_stun` | nosave float | 2.0 | Charge Stun (0.5 to 10) | traits.zs:692 | - |
| `rsqmb_trait_chg_stun_mult` | nosave float | 1.5 | Stun Damage (1 to 5) | traits.zs:700 (+1) | - |
| `rsqmb_trait_chg_sooner` | nosave float | 0.5 | Charge Sooner (0.1 to 1) | traits.zs:522 | - |
| `rsqmb_trait_shd_secs` | nosave float | 12.0 | Shell Every (4 to 60) | traits.zs:733 (+1) | - |
| `rsqmb_trait_shd_up` | nosave float | 3.0 | Shell Lasts (1 to 10) | traits.zs:883 | - |
| `rsqmb_trait_shd_arc` | nosave float | 90.0 | none | traits.zs:759 | - |
| `rsqmb_trait_shd_points` | nosave int | 3 | none | traits.zs:758 | - |
| `rsqmb_trait_shd_wp_hp` | nosave int | 20 | none | traits.zs:761 | - |
| `rsqmb_trait_spl_scale` | nosave float | 0.7 | Split Size (0.3 to 1) | traits.zs:1020 | - |
| `rsqmb_trait_spl_dmg` | nosave float | 0.75 | Split Damage (0.1 to 1) | traits.zs:1064 (+1) | - |
| `rsqmb_trait_spl_warn` | nosave float | 15.0 | Split Warning (1 to 60) | traits.zs:964 | - |
| `rsqmb_big_summons` | nosave bool | true | Big Boss Summons | bigacts.zs:103 | - |
| `rsqmb_big_summon_n` | nosave int | 2 | Summon Count (0 to 12) | bigacts.zs:106 | - |
| `rsqmb_big_summon_max` | nosave int | 6 | Most Summons Alive (0 to 24) | bigacts.zs:107 | - |
| `rsqmb_big_guard` | nosave bool | true | Big Boss Guard | bigacts.zs:309 | - |
| `rsqmb_big_guard_secs` | nosave float | 20.0 | Guard Most (3 to 120) | bigacts.zs:313 | - |
| `rsqmb_big_bodies` | nosave bool | true | Black Knight Bodies | bigacts.zs:213, bk_knight.zs:38, bk_terror.zs:64 | - |
| `rsqmb_big_card` | nosave bool | true | Big Boss Arrival Card | bigcard.zs:33 | - |
| `rsqmb_big_card_secs` | nosave float | 3.3 | Arrival Card (1 to 8) | bigcard.zs:34 | - |
| `rsqmb_vrfin` | nosave bool | true | VR Finisher | MAPINFO.txt:3, vrfinish.zs:30 (+5), finisher.zs:160 | - |
| `rsqmb_vrfin_guard` | nosave bool | true | No BD22 Fatalities | vrfinish.zs:51 | - |
| `rsqmb_vrfin_maxhp` | nosave int | 1000 | Finisher Most Health (100 to 10000) | vrfinish.zs:102 | - |
| `rsqmb_vrfin_score` | nosave int | 100 | VR Finisher Score (0 to 2000) | vrfinish.zs:211 | - |
| `rsqmb_fin_slow` | nosave float | 1.0 | Finisher Slow (0 to 5) | vrfinish.zs:232 | - |
| `rsqmb_fin_slow_boss` | nosave float | 2.0 | Boss Finisher Slow (0 to 5) | vrfinish.zs:232 | - |
| `rsqmb_fin` | nosave bool | true | Melee Finishers | finisher.zs:117 | - |
| `rsqmb_fin_fists` | nosave bool | true | Fists and Kicks | finisher.zs:100 | - |
| `rsqmb_fin_saber` | nosave bool | true | Saber | finisher.zs:101 | - |
| `rsqmb_fin_shieldsaw` | nosave bool | true | ShieldSaw | finisher.zs:102 | - |
| `rsqmb_fin_whip` | nosave bool | true | Whip | finisher.zs:103 | - |
| `rsqmb_fin_blades` | nosave bool | true | BD22 Blades | finisher.zs:104 | - |
| `rsqmb_fin_reach` | nosave float | 2.5 | Blade Reach (0.5 to 10) | finisher.zs:68 | - |
| `rsqmb_fin_health` | nosave int | 25 | Finisher Health (0 to 200) | finisher.zs:146 | - |
| `rsqmb_fin_armor` | nosave int | 15 | Finisher Armor (0 to 200) | finisher.zs:146 | - |
| `rsqmb_fin_score` | nosave int | 250 | Finisher Score (0 to 5000) | finisher.zs:146 | - |
| `rsqmb_fin_kill` | nosave bool | true | Finished Thrall Dies | finisher.zs:163 | - |
| `rsqmb_thrall_stagger_hp` | nosave float | 25.0 | Stagger Under (0 to 90) | telegraph.zs:681 | - |
| `rsqmb_thrall_stagger_secs` | nosave float | 2.0 | Stagger Length (0 to 10) | telegraph.zs:682 | - |
| `rsqmb_champ_defs_v` | nosave int | 0 | none | handler.zs:131 | - |
| `rsqmb_rank_defs_v` | nosave int | 0 | none | handler.zs:107 | - |
| `champion_Debug` | nosave int | 0 | none | zscript.txt:177 | - |
| `champion_Colours` | nosave int | 1 | Champion Colors | zscript.txt:86, handler.txt:306 | - |
| `champion_MissileColours` | nosave int | 0 | Projectile Glow | handler.txt:311 | - |
| `champion_BloodColours` | nosave int | 1 | none | handler.txt:312 | - |
| `champion_Particles` | nosave int | 1 | Champion Particles | handler.txt:308 | - |
| `champion_IceColour` | nosave int | 1 | New Ice Color | handler.txt:332 | - |
| `champion_Icons` | nosave int | 1 | Champion Icons | handler.txt:307 | VisualRewards |
| `champion_IconScale` | nosave float | 0.2 | Icon Size (0.0 to 1.0) | handler.txt:329 | VisualRewards |
| `champion_IconAlpha` | nosave float | 0.75 | Icon Alpha (0.0 to 1.0) | handler.txt:330 | - |
| `champion_Bundles` | nosave int | 1 | Item Bundles | handler.txt:309 | - |
| `champion_HealthFoods` | nosave bool | true | Health Bonus Style | doom.txt:33 | - |
| `champion_legendoom` | nosave int | 1 | LegenDoom Champions | zscript.txt:172, handler.zs:133, handler.txt:529 (+1) | Monsters, Score, VisualRewards |
| `champion_dormant` | nosave int | 1 | Dormant Legendaries | handler.zs:133, handler.txt:319 | Monsters, Score, VisualRewards |
| `champion_booster` | nosave int | 1 | Boosted Legendaries | handler.txt:320 | - |
| `champion_CHextra` | nosave int | 0 | Colorblind Icons | MAPINFO.txt:3, handler.txt:44 (+2) | - |
| `champion_FlatSprites` | nosave bool | true | Flat Creep Sprites | champ_darkgreen.txt:95, champ_silver.txt:76 | - |
| `champion_ProjectileCreep` | nosave bool | false | Projectile Creep | handler.txt:314 | - |
| `champion_friendlies` | nosave bool | false | Friendly Champions | handler.txt:313 | - |
| `champion_OverrideChance` | nosave int | 0 | Champion Chance (-1 to 256) | handler.zs:133, bossfight.zs:1466 (+1), handler.txt:488 | - |
| `champion_weight_DarkRed` | nosave int | 10 | Dark Red (0 to 10) | handler.txt:102 (+1) | - |
| `champion_weight_Red` | nosave int | 10 | Red (0 to 10) | handler.txt:103 (+1) | - |
| `champion_weight_Yellow` | nosave int | 10 | Yellow (0 to 10) | handler.txt:105 (+1) | - |
| `champion_weight_Orange` | nosave int | 10 | Orange (0 to 10) | handler.txt:104 (+1) | - |
| `champion_weight_DarkGreen` | nosave int | 10 | Dark Green (0 to 10) | handler.txt:106 (+1) | - |
| `champion_weight_Green` | nosave int | 10 | Green (0 to 10) | handler.txt:107 (+1) | - |
| `champion_weight_Cyan` | nosave int | 10 | Cyan (0 to 10) | handler.txt:108 (+1) | - |
| `champion_weight_Blue` | nosave int | 10 | Blue (0 to 10) | handler.txt:109 (+1) | - |
| `champion_weight_Indigo` | nosave int | 10 | Indigo (0 to 10) | handler.txt:110 (+1) | - |
| `champion_weight_Violet` | nosave int | 10 | Violet (0 to 10) | handler.txt:111 (+1) | - |
| `champion_weight_Pink` | nosave int | 10 | Pink (0 to 10) | handler.txt:112 (+1) | - |
| `champion_weight_Black` | nosave int | 10 | Black (0 to 10) | handler.txt:113 (+1) | - |
| `champion_weight_Grey` | nosave int | 10 | Gray (0 to 10) | handler.txt:114 (+1) | - |
| `champion_weight_White` | nosave int | 10 | White (0 to 10) | handler.txt:115 (+1) | - |
| `champion_weight_Bronze` | nosave int | 3 | Bronze (0 to 10) | handler.txt:116 (+1) | - |
| `champion_weight_Silver` | nosave int | 2 | Silver (0 to 10) | handler.txt:117 (+1) | - |
| `champion_weight_Gold` | nosave int | 1 | Gold (0 to 10) | handler.txt:118 (+1) | - |
| `champion_Mutations` | nosave int | 25 | Mutation Chance (0 to 256) | zscript.txt:107, handler.txt:151 (+2) | - |
| `champion_weight_Titan` | nosave int | 2 | Titan (0 to 10) | handler.txt:123 | - |
| `champion_weight_Undying` | nosave int | 1 | Undying (0 to 10) | handler.txt:124 | - |
| `champion_weight_Ghost` | nosave int | 6 | Ghost (0 to 10) | handler.txt:125 | - |
| `champion_weight_balloon` | nosave int | 8 | Airborne (0 to 10) | handler.txt:126 | - |
| `champion_weight_Hybrid` | nosave int | 7 | Hybrid (0 to 10) | handler.txt:127 | - |
| `champion_debug_forced` | nosave noarchive int | -1 | Force Champion Type | handler.txt:209 (+2) | - |
| `rsqmb_trim_pentagram` | nosave bool | true | Pentagram Every Other Tic | ldlite.zs:283 | - |
| `rsqmb_trim_kiosk` | nosave bool | true | Kiosk Line Rebuild | kiosk.zs:854 | - |
| `rsqmb_trim_ghosts` | nosave bool | true | Skip Hidden Afterimages | ldlite.zs:100 | - |
| `rsqmb_trim_alternator` | nosave bool | true | Afterimage Alternator Field | ldlite.zs:76 | - |
| `rsqmb_trim_beads` | nosave bool | true | Pooled Trail Beads | boss.zs:575 | - |
| `rsqmb_champ_aura` | nosave bool | true | Champion Aura | champaura.zs:43 | - |
| `rsqmb_trim_midas` | nosave bool | true | Midas Skips Gold | champ_gold.txt:78 | - |
| `rsqmb_trim_creep` | nosave bool | true | Creep Stays Put | champ_darkgreen.txt:129 | - |
| `rsqmb_force_boss` | nosave string | "" | none | bossfight.zs:892 | Controls |
| `rsqmb_force_thrall` | nosave string | "" | none | bossfight.zs:892 | Controls |

## 4. What others rely on

**`RSQMB_Service`** (service.zs). Fourteen mods ask it: VisualRewards, Score, ShieldSaw, Melee, Monsters, Gun Cards, SlowMo, Grapple, Tactical Rig, Gun Bonsai VR, Environment, Controls, FlashFlare and Glow In The Dark.

| Requests | For |
|---|---|
| `miniboss`, `thrall`, `boss`, `wasboss`, `bossfight`, `bossfights`, `bigboss`, `living`, `lives`, `segments`, `window`, `shield`, `shielded`, `invulnerable`, `enraged`, `greed`, `legendary`, `fight.target`, `bigname`, `powers` | What a monster is. The last five of the old rules answer 0 for good so readers never break (service.zs:1-30) |
| `colour`, `color`, `tier`, `rank`, `director`, `director.relax`, `power`, `power.colour`, `power.comeback` | Color, tier, Rank, your damage |
| `meter`, `meter.ready`, `callin`, `ex`, `ex.ready`, `fightcard.up` | The meter and the card |
| `meter.bottom`, `meter.x`, `meter.w`, `meter.h` | Where the meter is on screen, so other bars stand clear (hud.zs:146-170) |
| `bossfor` with a system's name | Whether that system counts a miniboss as a boss |
| `rank.life` | Score tells it a life was won or lost |

It also answers to `RSQMB_HudKeep`, `RSQMB_RSQDownJoin` (SlowMo's DOWN; power.zs:190-197) and the shared gesture and hand services. Network event names: `rsqmb_callin`, and the test doors `rsqmb_state`, `rsqmb_fill`, `rsqmb_exfill`, `rsqmb_comeback`, `rsqmb_scan`.

**Tokens other mods look for on a monster:** `RSQMB_Ward`, `RSQMB_Thrall`, `RSQMB_Called`; `LDLegendaryMonsterToken`, `LDLegendaryMonsterTransformed`; `champion_PersistentInfo` and `champion_<Color>Token`. Keep every name.

**What it asks of others**, by name: Score (gold, lives, style, awards), Gun Bonsai VR (XP, levels), Glow In The Dark (tint, dark, wave), SlowMo (slow motion, DOWN), VisualRewards (words, banners, ammo bits), Monsters (tiers), Gun Cards (the pulse check), Graveyards, BD22 VR Reloaded (legendary guns). Missing ones are skipped quietly; without Score there is no kiosk money, without Monsters no tiers.

**Saves.** Ten level handlers, `RSQMB_Boss`, `RSQMB_Tele`, `RSQMB_Trait`, the kiosk and its parts, every token and every champion controller are saved by class name. Keep the names, or empty stand-ins.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, always | About a dozen jobs in a row | handler.zs:173-192 | Four are needed outside a fight: meter, Rank, director, card |
| Every tic, always | The meter is looked up on you: twice for the fill and the call, once for the lost-life check, more for the card and the Big Boss | bossfight.zs:335, bossfight.zs:410, tierup.zs:304, bigboss.zs:298 | Once a pawn: keep it |
| Every tic, always | Score is asked your lives, your kill number; Gun Bonsai every 8 | bossfight.zs:360, tierup.zs:293 | Score could tell: it already sends `rank.life` |
| Every tic, always | The wrist card's pose, two angles, two other-mod settings by name | bossfight.zs:667-692 | The two angles are worked out even when the card cannot show |
| **Every 2 tics, always** | **Every object in the map**, to find champion controllers | champaura.zs:41-62 | When one wakes (`champions/baseclass.txt:329`) |
| **First 3 s of a map** | **A watcher on every counting monster**, asking for a token by name each tic | champions/handler.txt:529-555, champions/delayer.txt:32-72 | One pass, once the legendaries are chosen |
| Every tic, each legendary | Its own item's check; once changed, an after-image a tic | ldlite.zs:170-198 | Reads fine; every other image is already skipped in Light |
| Every tic, each champion | Its controller. Asleep: one token by name | champions/baseclass.txt:310-420 | Woken by the change itself |
| Every tic, each champion near | The ring follows | champaura.zs:109-142 | Fine |
| Every second | Champions reads 20-odd settings | champions/handler.txt:277-333 | On a change |
| Every spawned object | Five of this mod's handlers | handler.zs:538, thralldrops.zs:108, carry.zs:34, champions/handler.txt:58, champions/handler.txt:367 | One. A missile costs up to seven token searches by name on its shooter |
| Every blow | Four handlers: Rank, your damage a second, finishers, champions | handler.zs:429-436, vrfinish.zs:95, champions/handler.txt:704 | One |
| Every frame | Meter or Boss bar; the place is kept per tic, the pictures are found by name each frame | hud.zs:218-275, bossbar.zs:375-380 | Keep the pictures |
| A fight | Boss, thralls, telegraph, trait aura (18 particles every 3 tics), beads, ring | boss.zs:246-304, telegraph.zs:118-124, traits.zs:259-308, fx.zs:381-426 | Real work; pooled already |
| A kiosk | Its whole layout every tic, open or shut | kiosk.zs:1371-1397 | Shut and nobody near: nothing |

**What was measured** (earlier lanes; nothing timed for this report)

- A Boss fight, whole game's scripts: 5.30 to 4.25 ms a tic, worst tic 20.2 to 2.3 ms (`TestRig/proftool/DECISIONS_2026-11-27.md`, Linux rig).
- `RSQMB_Handler`: 0.18 ms a tic in a 100-monster fight; the mod then still read 24 settings a tic by name (`TestRig/proftool/README.md`, 2026-12-03). Most are free reads now.
- The star when a legendary changes: 0.2 to 0.4 ms a tic before it was drawn every other tic.
- Champion Aura came later (12-14) and has never been timed. By the rulebook, one walk over 1,016 objects is 97 µs on that rig; at 17 a second that is about 0.05 ms a tic there, all map long.

## 6. Against the engine

**Does it right.** Effects are pooled flat pictures, not objects (fx.zs:236-323). Its settings are bare reads, free. Other mods are found once. Your list of 2026-11-27 is done here: one after-image maker kept, beads pooled, the star every other tic, the Titan give every 4 tics.

**Does by hand what the engine does.** Champions looks for a change ("am I transformed yet?") that is made by this same mod, in ldlite.zs:183. The Champions settings are read each second where the engine can call on a change (`d_main.cpp:1718`).

**Fights the engine.** Champions keeps its powers as a dozen tokens and asks for them by text: each question turns text into a class and walks an inventory. And stencil-type sprites: in QuestZDoom 17.3 one leaves its flat fill on for models drawn after it, which turned Brutal Doom's voxels gray until the lighting's own were redrawn (`TextureLights/zscript/rstl/frames.zs:26-32`).

## 7. Faults found

1. **Stencil-type sprites in every fight.** The weak points (telegraph.zs:842), their crosshairs (telegraph.zs:965), blobs and puddles (telegraph.zs:1103, telegraph.zs:1133), landing marks (arrival2.zs:62), thrall beads and links (fx.zs:32, fx.zs:61, fx.zs:87, fx.zs:295) and the fake lights (fakelight.zs:128) use the modes the lighting rule forbids. Gray barrels, columns or ammo during a fight would be this. Not seen; it follows from the lighting's finding.
2. **The menu text for Shielded is out of date.** It says "hit it from behind or break the points on the shell's rim" (`Miniboss/language.rstips:79`). Since 12-15 the shell is timed, closes all round and has nothing to break (traits.zs:27-32). The README is right.
3. **`rsqmb_boss_act_thralls` is read by nothing** (`Miniboss/CVARINFO.txt:156`). Known and noted there.
4. **The Shielded and wrist-card poses are worked out with the card switched off**: two angle sums run before the switch is used (bossfight.zs:687).
5. **The Champions aura's header still says every 8 tics**; the code says every 2 (champaura.zs:41). Harmless, but the cost went up four times that day.

## 8. How to rebuild it

**The shape.** One handler with two states. *Quiet*: the meter, Rank and the director, moved by events (a kill, a hurt, a map) and a once-a-second look. *Fight*: one fight object that owns the Boss, the thralls, the telegraph, the trait and the bar, made at the call and gone after the payoff. Champions and Lite share one small record per special monster: legendary, awake, color, powers as bits.

| # | Step | Gain | Measured or expected | Look |
|---|---|---|---|---|
| 1 | **Champions announce themselves.** The controller tells the aura handler when it wakes and when it ends | A walk over every object, 17 times a second, goes | Expected from the rulebook: about 0.05 ms a tic at 1,016 objects on the Linux rig, more on big maps | Same; the ring may start a tic sooner |
| 2 | **One legendary pass.** When Lite has chosen (tic 1, or 5), one loop over the monsters gives each legendary its controller. With LegenDoom itself loaded, the token's own arrival does it | One watcher per monster for 105 tics goes: at 500 monsters, 500 questions by name a tic during the start of a map, when everything else loads too | Expected | Same |
| 3 | **Quiet means quiet.** Skip Fight, Camp, Big, Telegraph, tiers and tokens when no fight is on or landing. Keep the meter object per pawn. Work the wrist pose out only when the card is wanted | Most of the handler's 0.18 ms a tic outside a fight | Expected from the measured total | Same |
| 4 | **Powers as bits** on the monster's record, set where the tokens are given. Keep giving the tokens: other mods read them | Up to seven searches by text for every monster shot, one per sleeping champion a tic | Expected | Same |
| 5 | **One spawn, one damage, one death hook** for the mod | Four of five looks at every spawned object. Dispatch alone was measured at 0.1 µs a handler a spawn, 1,100 to 1,400 spawns a second in a fight | Measured part, small | Same, if the order inside is kept |
| 6 | **Effect pictures in their own colors**, no stencil modes | May cure gray voxels in fights (fault 1) | Not known until seen | Your call 1 |
| 7 | **The kiosk sleeps** while shut and nobody is within reach, and builds a card once | Its layout every tic | Expected | Same |
| 8 | **Pictures kept, not found**, in the meter and the bar; the Boss's name once a fight | A few name searches a frame | Expected; small | Same |
| 9 | Leftovers out (your call 3); the unread setting out | Less to keep | | Same |

**Risks**

- The order of a kill: Rank, the meter, the fight and Champions all hear it, and some read what the last one wrote. Write the order down and keep it.
- Random rolls: Champions and Lite draw from the shared list as monsters appear. Fewer draws change which monsters are chosen on a given map. That is luck, not look.
- `RSQMB_Meter`, the tokens and the controllers are in every save.
- LegenDoom 3.0 itself may be loaded instead of Lite; step 2 must work for both (champions/delayer.txt:69-71 explains the timing).

**Start-up weight**

| | |
|---|---|
| Script lines | 19,575 (13 generated and shared files included), plus 4,538 of Champions' own among them |
| Classes | 138 |
| Pictures | 1,134, 1.43 MB |
| Models | 1, and 2 MODELDEF entries |
| GLDEFS lines | 166 |
| Settings | 253, 238 of them in the menu |

**What a rebuild must not lose:** the numbers in the README; the pay order on a win; the wait lines' words; the rule that a Boss's death is a win whoever struck last; the hold on Champion Chance through a save; the Big Boss bar kept through a death; and every word of yours in section 2.

## 9. Not known, and the one test

- What the champion ring's search and the first-3-seconds watchers cost on your maps.
- Whether fights turn voxels gray (fault 1).
- How often a Boss fight is the slowest moment since the lighting moved to the shader.

**The one test:** on a big map, stand still for ten seconds after it starts, once with Champion Aura on and once off, and read the frame time. Then call a fight beside a few voxel barrels and look at their color.

## 10. Parked for 3.0 on REMA (online play)

Not for now. The `nosave` settings are each machine's own, yet they decide fights. The wrist card sends a network event, which is right, but its pose is worked out for the player at this machine only (bossfight.zs:386). `RSQMB_ExKeep` and the map scan live per machine.
