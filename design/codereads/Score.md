# Score: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Score/zscript/rsscore/`.

## The short version, for the owner

**What it costs today.** 0.6% of the game's logic time in its own code. But part of its cost is not on that bill: it hands every monster two invisible items, and the engine calls into each of them every tic for as long as the monster exists, dead or alive.

**The way to make it fast without changing anything you see:**

1. **No items on monsters.** Decide a critical hit on your side, at the moment you hit. Only a monster that is stunned needs anything on it, for 50 tics.
2. **Ask one question about a hit, not six.** Five separate parts of this mod each listen to every hit and work out for themselves who, what and where. The Saber and the ShieldSaw are also asked by name for each monster you hit each tic.
3. **The bonus list by kind.** About 200 bonuses are asked at each kill, "is this yours?". Most can be ruled out by one glance at the kill: shot, melee, throw, monster.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Decide crits on your side, not on the monster? | Two objects a monster and about 280 calls a tic (your list of 11-27, rows 33 to 37) | A crit's doubling comes before a monster's own protection, not after. For most monsters the same number | Yes |
| 2 | The revival fire is 2,032 small pictures. Pack them into a few large ones? | Faster start; perhaps no stutter at your first revival | Nothing | Yes |
| 3 | Wrist Score uses the kind of see-through drawing that turned your voxels gray. Change it when it is next touched? | No gray models with it on | Nothing. It is off by default | Yes |

**Faults worth knowing** (section 7): none that breaks play.

## 1. What it does for the player

Every kill pays points, and how you did it pays more: a headshot, a kill in the air, a punch while the monster attacks, five different tools in one chain. Names and numbers roll under the score. Fill the bar and you earn a life; lose one and you rise in a ring of fire. Your shots can be critical and stun what they hit, and good play raises the chance.

It is also the series' purse: gold for the Boss kiosk is kept here.

## 2. Features

`Score/README.md:15-260` has a row for every bonus.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Points for a kill, bar, lives | handler.zs:423-546, handler.zs:1289-1320 | Lives per Map 1; Starting Lives 1; Reward 3 | "has to be forward facing 'this much to get a life'"; "score to 10000" |
| 2 | About 200 bonuses in six families | bonuses.zs, rows.zs, melee.zs, physical.zs, combos.zs, boost.zs, rows_roster.zs | Kill Bonus Cap 300; a switch for each tier row | "New rows for new moves"; "Remove, keep Chain Gang" |
| 3 | Combo chains across tools | combo.zs:101-390 | none | "Variety, coverage, but not confusion" |
| 4 | Critical hits: double damage, a 50 tic stun, a sound and a flash | crit.zs:100-345 | on; 0.15; x2; x2 while stunned | "Random only" |
| 5 | Crit Boost | critboost.zs | on; cap 0.4 | "Crit chance joins the arcade loop" |
| 6 | Head shots, also on Brutal Doom's monsters | head.zs:184-427 | on; Heads on Demons on | "there is no headshot pk3, it needs to be part of RS Score"; "stop headshot pay on body kill" |
| 7 | XMVE hit sensors | hitsensor.zs | on | "the XMVE helper takeover lives in RSQ Score" |
| 8 | A life spent: blast, invulnerable, ammo filled, revival fire | revive.zs, dakkafire.zs | Dakka's look | "i have always loved it but it was a performance killer"; "we need our mags refilled and a message down there saying so in the same style" |
| 9 | Big moment slow motion, hit stop | handler.zs:812-831 | on, on; 6 s apart | |
| 10 | Score line, bar, faces, bonus rows, DMG and CRIT | hud.zs:103-620, dmghud.zs:58-184 | Size 150; Letters 0 | "can we optimize that effect? it slows down my game"; "each different colors ... some life to them in our sotn style"; "just DMG: and CRIT:, ... we have bars at the top, just do number readout" |
| 11 | Wrist Score | wrist.zs:36-126 | off | "Panel replaces Score" |
| 12 | Gold bank | gold.zs | none | "Kept, never lost" |
| 13 | Life crate | lifecrate.zs | none | From Miniboss |
| 14 | Glossary | glossary.zs | none | your mockup |

The total, lives, crit chance and gold live in an item you carry (saved, kept between maps). A new game clears them; the gold bank survives a death through a session handler.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rs_score_monstermin` | nosave int | 1 | Fewest Monsters (0 to 500) | hud.zs:98, handler.zs:276 | - |
| `rs_score_monstermax` | nosave int | 800 | Most Monsters (100 to 2000) | handler.zs:277 | - |
| `rs_score_monsterscalar` | nosave int | 50 | Target Size (10 to 200) | handler.zs:278 | - |
| `rs_score_interval` | nosave int | 10000 | Round To (1000 to 20000) | hud.zs:94, handler.zs:279 | - |
| `rs_score_lives_per_map` | nosave float | 1.0 | Lives per Map (0 to 3.0) | handler.zs:297 | - |
| `rs_score_life_points` | nosave int | 0 | Points per Life | handler.zs:242 (+1) | - |
| `rs_score_rewardtypes` | nosave int | 3 | Reward | hud.zs:310 (+1), handler.zs:1102 (+1) | - |
| `rs_score_startmode` | nosave int | 3 | New Map Keeps | hud.zs:90, handler.zs:367 | - |
| `rs_score_farmpercent` | nosave int | 100 | Raised Monster Pay (0 to 100) | handler.zs:521 | - |
| `rs_score_risenpercent` | nosave int | 25 | Risen Monster Pay (0 to 100) | handler.zs:529 | - |
| `rs_score_start_lives` | nosave int | 1 | Starting Lives (0 to 9) | handler.zs:342 | - |
| `rs_score_rank_top` | nosave float | 2.0 | Top Rank Multiplier (1 to 5) | handler.zs:849 | - |
| `rs_score_regenpercent` | nosave int | 40 | Ammo Refill (0 to 400) | handler.zs:1373 | - |
| `rs_score_cap_efficiency` | nosave int | 0 | Efficiency Cap (0 to 300) | handler.zs:706 | - |
| `rs_score_cap_style` | nosave int | 0 | Style Cap (0 to 300) | handler.zs:707 | - |
| `rs_score_cap_daring` | nosave int | 0 | Daring Cap (0 to 300) | handler.zs:708 | - |
| `rs_score_cap_melee` | nosave int | 0 | Melee Cap (0 to 300) | handler.zs:709 | - |
| `rs_score_cap_counter` | nosave int | 0 | Counterplay Cap (0 to 300) | handler.zs:710 | - |
| `rs_score_cap_kill` | nosave int | 300 | Kill Bonus Cap (0 to 1000) | handler.zs:638 (+1) | - |
| `rs_score_slowmo` | nosave bool | true | Slow Motion | handler.zs:816 | - |
| `rs_score_slowmo_cooldown` | nosave int | 6 | Cooldown (1 to 30) | handler.zs:820 | - |
| `rs_score_slowstyle` | nosave int | 50 | Style Share (0 to 200) | physical.zs:726 | - |
| `rs_score_hitstop` | nosave bool | true | Hit Stop | handler.zs:803 | - |
| `rs_score_debug` | nosave noarchive bool | false | Debug Log | bonus.zs:413, wrist.zs:49, handler.zs:1686, 1 more files | Graveyard |
| `rs_score_hide` | user bool | false | Show Score | hud.zs:121, wrist.zs:76 | GunBonsaiOffhandVR |
| `rs_score_norewards` | user bool | false | Reward Bar | hud.zs:309 | - |
| `rs_score_flash` | user bool | true | Bar Flash | hud.zs:133 | - |
| `rs_score_screenflash` | user bool | true | Screen Flash | handler.zs:1647 | - |
| `rs_score_rewardflash` | user bool | false | Reward Tint | handler.zs:1655 | - |
| `rs_score_revivefire` | user bool | true | Revival Fire | handler.zs:1663 | - |
| `rs_score_revivelook` | user int | 0 | Revival Fire Look | dakkafire.zs:64 | - |
| `rs_score_reviveflash` | user bool | false | Revival Tint | handler.zs:1671 | - |
| `rs_score_alive` | user bool | true | Living Label | hud.zs:258 | - |
| `rs_score_letters` | user int | 0 | Letters | hud.zs:262 | - |
| `rs_score_bonustime` | user int | 35 | Bonus Time (0 to 196) | hud.zs:126 (+1), handler.zs:1334 | - |
| `rs_score_scale` | user int | 150 | Size (50 to 200) | hud.zs:170 | - |
| `rs_score_x` | user int | 50 | Across (0 to 100) | hud.zs:77 (+1) | - |
| `rs_score_y` | user int | 13 | Down (0 to 100) | hud.zs:81 (+1) | - |
| `rs_score_cfgver` | user int | 0 | none | hud.zs:74 | - |
| `rs_score_wrist` | user bool | false | Wrist Score | wrist.zs:75 | - |
| `rs_score_dmg` | user bool | true | Damage Readout | dmghud.zs:82 | - |
| `rs_score_dmg_crit` | user bool | true | Crit Readout | dmghud.zs:132 | - |
| `rs_score_rr_green` | nosave bool | true | Green Tier | rows_roster.zs:164 | - |
| `rs_score_rr_blue` | nosave bool | true | Blue Tier | rows_roster.zs:165 | - |
| `rs_score_rr_cyan` | nosave bool | true | Cyan Tier | rows_roster.zs:166 | - |
| `rs_score_rr_purple` | nosave bool | true | Purple Tier | rows_roster.zs:167 | - |
| `rs_score_rr_yellow` | nosave bool | true | Yellow Tier | rows_roster.zs:168 | - |
| `rs_score_rr_fireblu` | nosave bool | true | FireBlu Tier | rows_roster.zs:169 | - |
| `rs_score_rr_abyss` | nosave bool | true | Abyss Tier | rows_roster.zs:170 | - |
| `rs_score_rr_brown` | nosave bool | true | Brown Tier | rows_roster.zs:171 | - |
| `rs_score_rr_gray` | nosave bool | true | Gray Tier | rows_roster.zs:172 | - |
| `rs_score_rr_red` | nosave bool | true | Red Tier | rows_roster.zs:173 | - |
| `rs_score_rr_black` | nosave bool | true | Black Boss | rows_roster.zs:178 | - |
| `rs_score_rr_white` | nosave bool | true | White Boss | rows_roster.zs:186 | - |
| `rs_score_rr_ex` | nosave bool | true | EX Boss | rows_roster.zs:196 | - |
| `rs_score_rr_rarity` | nosave bool | true | Rarity | rows_roster.zs:216 | - |
| `rs_score_rr_spectrum` | nosave bool | true | Full Spectrum | rows_roster.zs:235 | - |
| `rs_score_rr_chain` | nosave bool | true | Color Chain | rows_roster.zs:267 | - |
| `rs_score_rr_keepchange` | nosave bool | true | Keep the Change | rows_roster.zs:298 | - |
| `rs_score_rr_freshpaint` | nosave bool | true | Fresh Paint | rows_roster.zs:317 | - |
| `rs_score_rr_upset` | nosave bool | true | Upset | rows_roster.zs:335 | - |
| `rs_score_rr_tierslayer` | nosave bool | true | Tier Slayer | rows_roster.zs:352 | - |
| `rs_score_hs_bonus` | nosave bool | true | Head Shots | head.zs:141 | - |
| `rs_score_hs_headless` | nosave bool | true | Heads on Demons | head.zs:142 | - |
| `rs_score_hs_unknown` | nosave int | 80 | Unknown Head (50 to 98) | head.zs:143 | - |
| `rs_score_hs_log` | nosave noarchive bool | false | Head Shot Log | head.zs:144 | - |
| `rs_score_hs_sensors` | nosave bool | true | XMVE Hit Sensors | hitsensor.zs:44 | - |
| `rs_score_gold_log` | nosave bool | false | Gold Log | gold.zs:29 | - |
| `rs_score_crit_enabled` | nosave bool | true | Critical Hits | dmghud.zs:132, crit.zs:129 (+4), critboost.zs:48 | - |
| `rs_score_crit_random_chance` | nosave float | 0.15 | Crit Chance (0.01 to 1.00) | tracker.zs:74 | - |
| `rs_score_crit_tier_step` | nosave float | 0.01 | Crit per Color (0.0 to 0.05) | tracker.zs:76 | - |
| `rs_score_crit_colour` | nosave int | 4 | Crit Color | crit.zs:519 | - |
| `rs_score_crit_factor` | nosave float | 2.0 | Damage Multiplier (1 to 10) | crit.zs:208 | - |
| `rs_score_crit_factor_r` | nosave float | 2.0 | Stunned Multiplier (1 to 10) | crit.zs:261 | - |
| `rs_score_crit_sound` | nosave int | 1 | Crit Sound | crit.zs:200 | - |
| `rs_score_crit_vol` | nosave float | 1.0 | Crit Volume (0.0 to 1.0) | crit.zs:204 | - |
| `rs_score_crit_effect` | nosave int | 3 | Crit Effect | crit.zs:187 | - |
| `rs_score_crit_boost` | nosave bool | true | Crit Boost | critboost.zs:48 | - |
| `rs_score_crit_boost_chain` | nosave float | 0.01 | Chain Kill Boost (0.0 to 0.10) | critboost.zs:102 | - |
| `rs_score_crit_boost_head` | nosave float | 0.02 | Head Shot Boost (0.0 to 0.10) | critboost.zs:129 | - |
| `rs_score_crit_boost_cap` | nosave float | 0.40 | Boost Cap (0.01 to 1.00) | tracker.zs:85, critboost.zs:50 | Controls |
| `rs_score_crit_boost_heavy` | nosave int | 50 | Heavy Hit (0 to 100) | critboost.zs:135 | - |
| `rs_score_crit_boost_heavy_secs` | nosave int | 3 | Heavy Hit Window (1 to 10) | critboost.zs:138 | - |
| `rs_score_crit_boost_toast` | nosave bool | true | Boost Messages | critboost.zs:74 (+1) | - |
| `rs_score_bonusfont` | user int | 0 | none | hud.zs:470 | - |
| `rs_score_glosstest` | user noarchive int | 0 | none | glossary.zs:145 | Controls |

## 4. What others rely on

**`RS_ScoreService`** (awards.zs): `award`, `touch`, `tool`, `combo` (a mod names its own move: the most used door), `givelife`, `lives`, `life.spend`, `revivefire`, `rewards`, `progress`, `score`, `gold`, `gold.add`, `gold.earned`, `gold.map`, `gold.spend`, `census.add`, `census.take`, `crit.chance` and its six relatives, `crit.head.run`, `headshot`, `head.at`, `kill.base`, `kill.big`, `kill.serial`, `kill.style`, `monster.name`, `newgame`, and for screens `hud.bar.bottom`, `hud.bar.w`, `hud.cx`, `hud.dmg.top`.

Asked by nearly every mod in the series and both weapon sets. `gold.*` is Miniboss's kiosk; `census.*` keeps the bar fair when Miniboss or Monsters swap a monster; `monster.name` serves SlowMo's DOWN plate.

**Names and order that others count on:** `RS_ScoreTracker` in the player's inventory; the sound names `rsscore/...`; that the head check runs first (order -100, head.zs:148) and pays last (order 1000).

**What it asks of others:** Miniboss (`power`, `meter.bottom`), SlowMo, VisualRewards, Gun Bonsai VR, Saber, ShieldSaw, Grenade, Melee, Grapple, Whip, Monsters, Graveyard. Missing ones are skipped.

**It stands down** its crits when mk-crits or RandomCrits is loaded.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, for **every monster alive or dead** | The engine calls each item it holds: two from here | crit.zs:295-315; the call is made by the engine for every item | Only for a stunned monster |
| Every hit on a monster | 1: roll and judge the crit (crit.zs:123-145). 2: head or not (head.zs:378-427). 3: which tool, which facts, by text (combo.zs:122-146). 4: launches and swings (melee.zs:984-1020). 5: marks (handler.zs:581-592) | as given | One reading of the hit, handed to all |
| Every hit, once a monster a tic | Six questions by name to Saber and ShieldSaw | combo.zs:294-319 | They could tell when it happens |
| Every kill | About 200 bonuses asked; then each paid one against all others | handler.zs:658-692 | By kind |
| Every spawn of anything | Four listeners: crits, head, shots, panels | crit.zs:449-485, head.zs:272-280, melee.zs:951-976, rows_panels.zs:90-104 | One |
| Every new class at a spawn | Two replacement lists | head.zs:184-199, hitsensor.zs:75-87 | One |
| Every tic | Each enemy shot near you followed; its nearest pass to you kept | rows_panels.zs:121-144 | Needed for the dodge bonuses |
| Every tic | Bar share, rows, cues, regeneration, life watch | handler.zs:1289-1320 | Fine |
| Every tic | Aim and buttons of the last tics written to a ring; the jump measured | physical.zs:357-366, tracker.zs:349-365 | Needed |
| Every frame | Score line, bar, faces, rows; each row's shadow and its number made as text | hud.zs:103-153, hud.zs:513-552 | Once a tic, as the DMG readout already is |
| Map start, tic 1 and one second in | All monsters counted | handler.zs:118-190 | Fine |

**What was measured** (earlier lanes)

- The head check on each new class: 0.67 to 0.59 µs (`TestRig/proftool/README.md:134`).
- Your list of 11-27, not built: two spawns a monster, about 280 calls a tic (`TestRig/proftool/DECISIONS_2026-11-27.md:56-60`). Rows 34 to 37 belong to it. Row 35 (no items on helpers) has since been done (crit.zs:456-462).

## 6. Against the engine

**Does it right.** The original revival fire kept some 2,500 puffs alive; here it is 16 wall sprites and one pass of damage every other tic. Its own notes give those numbers (dakkafire.zs:7-23). The head check learned Brutal Doom's sizes once. Text widths of the damage readout are kept.

**Does by hand what the engine does.** Nothing of weight.

**Fights the engine.**

- **An item with a job every tic, on every monster.** The engine walks each actor's items each tic and calls into script for each one, and does not know that this one has nothing to do.
- **Text as the language of facts.** A tool is a word, a tag is a word in a comma list, and each is cut up and compared at each hit. Numbers would do, with the words made only for the screen.
- **`AddShaded`** in Wrist Score (wrist.zs:109-121): see your call 3 and `TextureLights/zscript/rstl/frames.zs:26-32`.

## 7. Faults found

1. **The README says Hit Stop is off by default** (`Score/README.md:257`). It ships on (`Score/CVARINFO.txt:91`).
2. **Wrist Score's drawing style** may turn voxels gray while it is on. It follows from the lighting's finding; not seen.
3. **Gold kept at a death is keyed on this machine's player.** Known since 11-27; only matters online.
4. **`rs_score_cfgver`** and two more have no menu row. Right as it is.

## 8. How to rebuild it

**The shape.** One listener. It turns a hit into one *blow* (who, whom, tool number, facts as bits, head or not, crit or not) and a kill into one *kill*. The ledger, crits, heads and rows are plain objects that are handed these. Services stay as they are and fill in facts.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Crits judged on your side**, a small item only on a stunned monster (your call 1) | Two objects a monster; about 280 calls a tic | Your list's numbers | The order of doubling and protection |
| 2 | **One blow record** for all five listeners | Four of five readings of each hit; a shotgun blast is many hits in one tic | Expected | Same |
| 3 | **Tools and tags as numbers** | Text cut and compared several times a hit | Expected | Same. The service still takes words |
| 4 | **Saber and ShieldSaw tell**, not asked | Six questions by name for each monster hit each tic | Expected | Same |
| 5 | **Bonuses sorted by kind of kill** | Most of about 200 calls a kill, and the pairing after | Expected; a kill is rare beside a hit | Same. "Supersedes" and caps keep their order |
| 6 | **Rows' text and width once a tic** | Text made twice for each row each frame | Expected | Same |
| 7 | **One spawn listener, one replacement list** | Three calls a spawn, one a new class | Expected | Same |
| 8 | **Fire pictures packed** (your call 2) | 2,032 files | Expected | Same |

**Risks**

- The rows are many and their rules are fine-grained. Run old and new side by side on recorded fights and compare every award (the debug log prints them).
- The late payment of the head bonus (order 1000) keeps other mods from hearing one blow twice. Keep it.
- `RS_ScoreTracker` is in every save.

**Start-up weight**

| | |
|---|---|
| Script lines | 16,853 |
| Classes | 355; about 200 are one bonus each |
| Pictures | 2,519 (12.65 MB); 2,032 of them the revival fire |
| Models, sounds | 3 (0.02 MB), 35 (0.58 MB) |
| Handlers | 15 with the shared one |
| Settings | 86; 66 are the free kind |

**What a rebuild must not lose:** one body pays once; a raised monster pays its share; pellets of one blast are one shot to the head-shot run; a stun never chains; a Boss is not stunned; lives and total kept over maps; the glossary's words match the rules.

## 9. Not known, and the one test

- How much the two items cost in milliseconds. The call count is an estimate from your list.
- Whether the first revival stutters.

**The one test:** the wave fight on the rig with Critical Hits on, then off. The difference in the whole tic, not in this mod's own time, is what step 1 can win.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Scores, lives and gold are kept for each player already. The gold bank at a death must use the player's own number, and the crit roll is on a shared die, which is right.
