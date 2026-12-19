# RSQ Score and RSQ Visual Rewards: the economy, from the code (2026-12-19)

Read-only research. Every number below is from code unless marked **(model)**. Paths are relative to
`/home/claude/rsq_ubqseries/` unless they start with `/`. "SH" = a monster's spawn health (`GetSpawnHealth()`, which
includes RSQ Monsters' tier factor because RS_BDTier writes `StartHealth`, `Monsters/zscript/monsters/RS_BDTier.zs:170-172`).

Models use Doom 2's real UV THINGS (parsed from `doom2.wad`), Brutal Doom 22's monster health (`actors/Enemies/*.dec` in
`1.00_brutal22test6.pk3`: zombie 40, shotgunner 40, chaingunner 80, imp 80, demon/spectre 200, lost soul 100, caco 400, PE 400,
knight 500, baron 1200, revenant 250, mancubus 600, arachnotron 750, arch-vile 700, cyber 5000, mastermind 4000), and the tier
health curve x1 at Common to x2.5 at Red (`RS_BDTier.zs:144-153`, `HP_TOP = 2.5`, linear). XMVE / Colorful Hell replacements,
Champions health and LegenDoom's x3 raise everything further, so the Doom 2 figures are a floor. Scripts: `/tmp/sc_work/*.py`.

---------------------------------------------------------------------------------------------------------------------------

## 1. Points

### 1.1 Base
- A kill pays its victim's SH in points (`Score/zscript/rsscore/event.zs:83-84`). Tiered monsters pay their tiered SH: a Red
  imp is 80 x 2.5 = 200 points.
- What counts: `+COUNTKILL`, Lost Souls, or a replacement of a counted monster; Champions' Indigo clones and BD helpers never
  (`handler.zs:101-119`).
- Monsters not on the map at load (thralls, waves, arch-vile raises, called-in fights) pay `rs_score_farmpercent` = **100%**
  (`CVARINFO.txt:51`, `handler.zs:458-462`), so they pay in full but are **not** in the census that sizes the reward bar.
- Monster-on-monster and suicide kills pay every player base + Infighter (+0.2) / Darwin (+2.0) (`handler.zs:540-583`).

### 1.2 Bonus rows and the cap (`handler.zs:587-680`)
1. Each bonus answers a multiple of base; superseded rows are zeroed (Swan Song over Redline, etc.).
2. Family caps `rs_score_cap_<family>` are all **0 = off** (`CVARINFO.txt:62-66`).
3. Total cap `rs_score_cap_kill` = **300 → all bonuses of one kill together scale down to at most +3.0 x base**
   (`handler.zs:656-661`). So a kill pays at most **4 x base** before Rank.
4. **Rank** is applied after the cap, on every payment (`handler.zs:776-800`): `1 + (rs_score_rank_top - 1) x Rank/100`,
   `rank_top` = 2.0 → x1.00 at Rank 0 to **x2.00 at Rank 100**. Max on one kill = 4 x 2 = **8 x base**.
5. External "award" rows (Boss, Revenge, Deflect) are paid outside the cap but still get Rank.

Main rows (all from `bonuses.zs`, `rows*.zs`, `boost.zs`, `rows_roster.zs`; README table matches code where I checked):

| Family | Rows (x base) |
|---|---|
| Efficiency | Spree +0.025 per kill in the run, max +0.25 (window 24 tics per 100 SH, 72-360 tics, `bonuses.zs:24-60`); Untouchable +0.025 a stack, max +0.5 at 20 stacks, starts after 10% of map kills (20-100) or 10% of map HP (2000-10000) unhurt (`bonuses.zs:69-100`, `handler.zs:247-248`); Infighter +0.2; Keep the Change +0.3/+0.5; Hand Cannon +0.25/+0.3 |
| Style | Switcharoo +0.15/+0.075; Air up to +2.0; Curveball +0.2; Darwin +2.0; Telefrag +1.0; Skeet +0.25; Off-hand +0.2; Two Guns +0.25; Combo Chain +0.2 (2 tools) to +1.2 (6 tools) x1.25 if fast; Variety up to +0.6; Multi-Kill up to +0.75 (+1.0 grenade, +1.2 railgun); Hold Streak up to +0.6; Direct Hit +0.2; Colour Chain up to +0.75; Fresh Paint +0.25; Thrown family +0.2-0.5; Stretched Second (slow-mo) = 50% of the kill's other bonuses again (`rs_score_slowstyle`, `physical.zs:715-730`) |
| Daring | Headshot +0.25 (+0.4 Sniper/revolver); Point-Blank +0.1; Redline up to +0.5; Swan Song +3.0; No-Look +0.3; Blind-fire +0.4; Sights Up/Glass +0.2/+0.4/+0.6; Coach Gun +0.25; Danger Close +0.5; Quick Draw +0.35 ... |
| Melee | ~70 rows, mostly +0.2 to +0.5 (Brawler +0.5, Giant Slayer +0.5/+1.0, Fatality +0.5, Combo up to +0.4, Weapon Master up to +0.5) |
| Counterplay | Justice Shot +0.4, Read It +0.5, Riposte +0.4, Perfect Riposte +0.7, Return to Sender +0.4-0.6, Rally up to +0.6 ... |
| Named combos | 48 combos in `combos.zs:30-83`, each **+0.4 to +1.0** (e.g. Trap Shooter 0.5, Return Fire 1.0, Dragon Fist 0.9); they replace the Combo Chain row for the tools they name |
| Champions | each colour +0.25; Bronze/Silver +0.5; Gold +0.75; Titan/Undying +0.5; Champion Streak up to +0.5; Rainbow +0.5/+1.0/+2.0 once |
| LegenDoom | Legendary +1.5 (risen); Legendary Champion +0.5 instead (its SH already holds the x3, `boost.zs:20-31`, so this is consistent); Strike While It Rises +0.5 |
| Tier roster (`rows_roster.zs:159-183`) | Green .10, Blue .15, Purple .25, Cyan .20, Brown .35, Yellow .25, FireBlu .30, Gray .35, Red .40, Abyss .30, Black Boss .75, White Boss 1.0, EX +0.5; Rarity 0.1 per doubling past 1-in-10, max 1.0; Full Spectrum +2.0 once; Tier Slayer +0.5 |
| Awards | Boss: **3 x the Boss's base** on the Boss row (1500 if no kill comes); Revenge 1 x base (100 fallback) |

### 1.3 Typical points per kill (model)
Per kill = SH x (1 + bonuses + tier row) x Rank mult. Plain play (Spree + an occasional Headshot / Point-Blank) is about
+0.2 to +0.5. Rank sits near `8 x (colour - 1)` (8 points a colour).

| World tier (Rank) | Imp SH | Imp kill, +0.2 style | Imp kill, +0.5 style | Baron SH | Baron kill, +0.5 |
|---|---|---|---|---|---|
| Green 2 (Rank ~12) | 97 | 97 x 1.3 x 1.12 = **141** | 174 | 1400 | 2510 |
| Purple 4 (Rank ~28) | 120 | 120 x 1.45 x 1.28 = **223** | 269 | 1800 | 4030 |
| Gray 9 (Rank ~68) | 187 | 187 x 1.55 x 1.68 = **487** | 581 | 2800 | 8700 |
| Red 10 (Rank ~76) | 200 | 200 x 1.6 x 1.76 = **563** | 669 | 3000 | 10030 |

A Red imp pays **4x** a Green imp for the same act: x2.06 tiered health, x1.23 the tier row, x1.57 Rank.

### 1.4 Points per map (model, 90% of UV monsters killed, ceiling tier on that map)
See 2.4's table: MAP01 ~4k, MAP05 ~30k, MAP15 ~85k, MAP27 ~290k (style +0.2-0.5).

---------------------------------------------------------------------------------------------------------------------------

## 2. The reward bar and Score lives

### 2.1 The bar's size (`handler.zs:231-249`)
```
avg       = census points / census monsters          (census = map load + again after the first tic)
pts       = avg x (rs_score_monsterscalar 50 / 100) x clamp(monsters, 140, 800)
threshold = max(10000, pts rounded to the nearest 10000)        (rs_score_interval 10000)
            or rs_score_life_points if it is not 0 ("Points per Life": 10k ... 100k fixed, menu)
```
- With 140-800 monsters: **threshold ≈ half the map's own census points.** So base pay alone fills it about twice.
- Under 140 monsters: threshold = avg x 70, so a small map of big monsters asks for far more than it holds
  (Doom 2 MAP07: 19 monsters, 19,800 points at Purple, threshold **70,000**).
- It never grows during a map: crossings = `after/threshold - before/threshold` (`handler.zs:1034`). It is resized only on a
  new map (the fill carried as a fraction, `tracker.zs:325-331`) or a Points per Life change.
- Tier climbs mid-map, raised and called-in monsters, and the Boss award all add points that the census never counted.

### 2.2 What a crossing gives (`handler.zs:1029-1060`)
- `rs_score_rewardtypes` 3 = **a life every time** (`CVARINFO.txt:33`). No cap on lives (only 10 pips drawn, `awards.zs:107`).
- Each life earned also tells RSQ Miniboss `rank.life 1` → **Rank +6** (`Miniboss/CVARINFO.txt:127`); a lost life Rank -3.
- +1UP cue: banner, world word, 2.5 s of world slow motion (`handler.zs:1101-1138`).

### 2.3 Holding and spending lives
| Source / sink | Code |
|---|---|
| New game: 1 life (`rs_score_start_lives`) | `handler.zs:274-284` |
| Bar crossing: +1 | `handler.zs:1053` |
| Gold life crate (RSQ Miniboss drops it on a Boss win): +1 | `lifecrate.zs:180` |
| Another mod's "givelife" award | `awards.zs:127` |
| A lethal hit while holding one: -1, held at 1 HP then full health, 384-damage blast (256 units), invulnerable 175 tics, both magazines filled, crit reset, Rank -3 | `handler.zs:1380-1440`, `LIFE_INVUL_TICS` `handler.zs:1144` |
| Die anyway (telefrag, forced): -1 | `handler.zs:1434` |
| Kiosk LUCKY: -1 (no Rank change, no crit reset) | `gold.zs:67-75` |
| New map: kept | see 6.1 (default contradiction) |

### 2.4 Lives a map: now vs proposed (model)
`lives = 0.9 x map points x (1 + style + tier row) x Rank mult / threshold`

| Map | Mons | Tier | Rank | Census pts | Threshold now | Lives now (+0.2 / +0.5 style) | Proposed threshold | Lives proposed | Lives at fixed 10k |
|---|---|---|---|---|---|---|---|---|---|
| MAP01 | 27 | 3 Blue | 20 | 2,347 | 10,000 | 0.34 / 0.42 | 5,000 | 0.68 / 0.84 | 0.4 |
| MAP02 | 90 | 3 | 20 | 6,080 | 10,000 | 0.89 / 1.08 | 10,000 | 0.89 / 1.08 | 1.1 |
| MAP05 | 124 | 4 | 28 | 16,110 | 10,000 | **2.7 / 3.3** | 35,000 | 0.77 / 0.93 | 3.2 |
| MAP07 | 19 | 4 | 28 | 19,800 | **70,000** | 0.47 / 0.57 | 40,000 | 0.83 / 1.00 | 4.0 |
| MAP08 | 144 | 5 | 36 | 81,667 | 40,000 | 3.5 / 4.3 | 180,000 | 0.78 / 0.94 | 17 |
| MAP15 | 177 | 6 | 44 | 37,602 | 20,000 | 3.8 / 4.5 | 95,000 | 0.80 / 0.95 | 9 |
| MAP20 | 80 | 8 | 60 | 50,137 | 40,000 | 2.7 / 3.3 | 135,000 | 0.80 / 0.96 | 13 |
| MAP24 | 167 | 9 | 68 | 64,120 | 30,000 | **5.0 / 6.0** | 190,000 | 0.79 / 0.94 | 18 |
| MAP27 | 170 | 10 Red | 76 | 101,525 | 50,000 | **5.2 / 6.1** | 320,000 | 0.80 / 0.95 | 31 |

Plus the Boss's life crate (+1 a won Boss) and the Boss award (3 x Boss base, about a third of a bar mid-game).
**Today, from MAP05 on, a full map pays 3-6 Score lives by the bar alone**, and every one is Rank +6 (so lives also pin Rank
to the map's ceiling). Early maps (1-4) and small maps pay well under one. Fixed Points per Life is far worse: 10-30 lives a
late map, because pay grows about x6 from Green to Red (x2.5 health, x1.4 tier row, x1.8 Rank) while the target does not.

### 2.5 SUGGESTION 1: size the 1UP from what the map will actually pay
The bar is cheap for one reason: the threshold is half the **census base**, while pay is base **x (1 + bonuses + tier row) x
Rank**. Put those multipliers into the target and pick the number of lives a map should give:

```
expected  = census points x (1 + 0.4 + TierRow(world tier)) x RankMult()     (both already known at map start)
threshold = max(5000, round_to_5000(expected / rs_score_lives_per_map))      rs_score_lives_per_map default 1.0
```
- Drop the 140-monster clamp (it is what makes MAP07 70,000): the census total already says how big the map is.
- 0.4 is the "average style" constant; a stylish player beats it (about 1 life at +0.5), a plain one gets ~0.8.
- Floor 5000 so a 27-monster MAP01 can still almost pay one (0.7-0.85).
- Result (table above): **about 0.8-1.0 life a full map at every tier**, plus 1 a won Boss = ~2 a map, minus LUCKY. That
  is a reward a player notices, and the Rank +6 per life no longer turns into +24-36 Rank a map.
- Lives per Map as the menu knob (0.5 / 1 / 1.5 / 2) replaces Round To / Size; keep "Points per Life: fixed" only as a test
  option, or scale it by `(1 + tierRow) x RankMult` too.
- If the owner prefers fewer lives late, make the bar step up per life earned this map (x1.25 each): 1st life at 100% of the
  target, 2nd at 125% more, etc.
Where: `Score/zscript/rsscore/handler.zs:231-249` (ComputeThreshold) plus a TierRow lookup (rows_roster.zs already has the
values) and `RankMult()` (handler.zs:776).

---------------------------------------------------------------------------------------------------------------------------

## 3. Gold

### 3.1 Sources (Visual Rewards' Kill Rewards, `VisualRewards/pk3/zscript/rsqvr/killrewards.zs`)
- **Gold From** `rsqvr_gold_from` 0 = Special Kills Only (`CVARINFO.txt`): `GoldKind` (`killrewards.zs:223-236`):
  4 a Big Boss, 2 a Boss (RSQ Miniboss's own Boss, `wasboss`), 1 a legendary Champion (LegenDoom legendary + active Champion).
  Everything else 0: plain Champions, plain legendaries, Cyberdemons/Masterminds, thralls, clones. Legendary Economy off
  (`rsq_ld_economy`) = no gold at all.
- A gold-eligible death: each of its rolled bits is gold at **Gold Share 25%** (`Burst`, `killrewards.zs:441-485`), then the
  fountain on top (`FountainCount`, `:1144-1154`): Boss **20 bits**, Big Boss **180 bits**, legendary Champion **6 bits**.
- **Gold per Bit 5** (`:1103`). A bit is banked on pickup through Score `gold.add` (`:1171-1180`).
- Bits rolled = `round(SH x mult / 10)` (`:299`), mult = **3** for a Boss (`rsqgb_kr_boss`, `:288`). A Boss drops every bit; a
  non-boss rolls 50% a bit. Gold bits last 20 s (others 7 s); rig: 70-80% of plain-kill bits reached the player (design/KIOSK.md).
- Score's bank (`Score/zscript/rsscore/gold.zs:46-58`): each deposit x **RankMult** (x1 to x2), rounded **per deposit**, then
  x(1 + 0.1 x Prospector level) (Expanded Gun Bonsai only). Kept through death (`gold.zs:85-130`) and across maps.

**Per Boss (model; 1 Boss a map, `rsqmb_bf_cap1` = 1):** gold = (0.25 x round(3 x SH / 10) + 20) bits x round(5 x RankMult).
The Boss's type leans up the map's roster with Rank (Miniboss `bossfight.zs:848-854`, centre 0.3 → 0.95 of the roster).

| Stage | Boss SH (type x tier) | Gold bits | Gold per bit | Gold |
|---|---|---|---|---|
| Early (Rank ~4, Blue) | demon 200 x 1.33 = 266 | 20 + 20 | 5 | **~200** (rig kq_econ3 measured the Boss's part at 145) |
| Mid (Rank ~44, Brown) | mancubus 600 x 1.83 = 1100 | 82 + 20 | 7 | **~710** |
| Late (Rank ~76, Red) | baron 1200 x 2.5 = 3000 | 225 + 20 | 9 | **~2200** |
| Big Boss (any) | — | 180 fountain + share | 5-10 | **900-1800+** |
| Legendary Champion | e.g. Bronze Titan imp SH 1740 (boost.zs:29) | 0.25 x 0.5 x 174 ≈ 22 + 6 | 5-9 | **~140-250** |

### 3.2 Sinks
Kiosk (RSQ Miniboss): Common 150, Uncommon 250, Rare 500, Epic 900 (`Miniboss/CVARINFO.txt:97-100`), **one purchase a
kiosk** (`rsqmb_kiosk_once`), REPAIR 1 gold a missing condition point, min 10 (needs Weapon Condition, off by default). LUCKY
costs a Score life, not gold. Nothing else spends gold.

### 3.3 Gold findings
- The prices were tuned on 2026-11-16 when **every** kill dropped gold (rig: ~0.9 gold bits a plain kill, half of a
  "cycle"; design/KIOSK.md:70-92). Since 2026-11-25 only special kills drop gold, so early Bosses give ~200 gold (a Common),
  and the "Uncommon a Boss, Rare in two" aim is not met early.
- Late, gold scales with Boss SH x3, the tier factor (x2.5) and Rank (x1.76, rounded up per bit), about **x10 from early to
  late**, while prices are fixed and only one item can be bought per kiosk: from mid-game an Epic every Boss and the bank piles
  up with no sink. Fix one of: (a) price x (1 + 0.1 x (colour - 1)) like the player's power; (b) the Boss's share bits from the
  untiered class health, not SH; (c) drop Rank's multiplier on gold (Rank already raises the Boss's type and tier).
- Per-deposit rounding: at Rank 10, 5 x 1.1 = 5.5 rounds to 6 (+20%, not +10%) (`gold.zs:49`).

---------------------------------------------------------------------------------------------------------------------------

## 4. Crit

| Item | Value | Code |
|---|---|---|
| Start | `rs_score_crit_random_chance` 0.15 + `rs_score_crit_tier_step` 0.01 x (world tier - 1): 15% Common, 24% Red, 27% White | `tracker.zs:71-77`, `CVARINFO.txt:186-189` |
| Crit Boost: chain | +0.01 for each kill in a Spree chain after the first | `CVARINFO.txt:207`, `bonuses.zs:57` |
| Crit Boost: head shots | +0.02 for each head shot in a row, the first included (a volley = one shot; body/leg hit ends it) | `CVARINFO.txt:208`, `critboost.zs:118-131` |
| Cap | 0.40 (Steady Eye's +1%/level counts toward it) | `CVARINFO.txt:209`, `tracker.zs:79-84`, `critboost.zs:60-77` |
| Resets | 50% of max health taken in 3 s; DOWN; death; a lost life. Not LUCKY | `critboost.zs:133-163` |
| A crit | damage x2 (`rs_score_crit_factor`), stun 50 tics in which every other blow x2 (`_factor_r`); then 70 tics (2 s) unstunnable; +BOSS monsters flinch 10 tics then 140 tics cooldown; a Miniboss Boss is never stunned (damage x2 still) | `crit.zs:208`, `crit.zs:235-260` |
| No roll | melee hitscans (punch, saw, kick) | README |
| Carries | the raised chance is kept to the next map | README, `tracker.zs NewMap` |

Notes: the cap is fixed while the start rises with tier, so Crit Boost's headroom shrinks from 25 points (Common) to 16 (Red)
and 13 (White). To reach the cap from 15%: 25 chained kills or 13 head shots in a row. The README's crit line does not mention
the 70-tic stun cooldown or the boss rules (code is newer).

**The DMG readout** (`dmghud.zs:50-70`): RSQ Miniboss `power` (permille: +10% a colour above Common, `rsqmb_power_step`
0.10 → x1.9 at Red; x1.5 more for 10 s after REVENGE/REVIVE, `rsqmb_comeback_*`) x (1 + the main-hand gun's legendary colour
bonus `ld_scale`: `0.03 x (tier-1) x rarity factor 1/1.25/1.5/2.0`, capped at Red: Common +27%, Epic +54%,
`rsq_brutaldoom_reloaded/src/zscript/rsld/ld_scale.zs:1-12`). Max shown at Red: 1.9 x 1.54 = **x2.93** (x4.39 in a
comeback). It reads `ReadyWeapon` only, so an off-hand legendary (per hand since 3.0.6.2) is never shown. Crit is shown as a
separate %, not folded in.

Damage multipliers do **not** change points or XP per kill (both are the monster's health); they only shorten kills, which
raises Spree / Untouchable rates and the Boss's per-life health (see 5.3).

---------------------------------------------------------------------------------------------------------------------------

## 5. Visual Rewards' kill rewards (bits)

`killrewards.zs:262-350`, defaults in `VisualRewards/pk3/CVARINFO.txt`:
- Bits rolled = `round(SH / 10)` (Standard; Few /20, Many /5), x3 for a Boss. Each drops at **50%** (a Boss: all).
- Each dropped bit: gold (25%, special kills only), else steel (15%, only with Gun Cards' Weapon Condition on; off by
  default, `GunCards/CVARINFO.txt:64`), else the mix **15 health / 20 armour / 65 ammo**; an ammo bit is "for other guns" 20%
  of the time (`OTHER_SHARE`, `:571`).
- Worth: health bit **25 HP**, armour bit **10** (max 250), ammo bit **5 rounds of each hand's gun's ammo type**, other-ammo
  bit 5 of every unheld gun's type, gold 5, steel +1 condition to each gun in hand. Over 100 bit actors a bit carries several
  (same total, `BurstCapped`).
- Battery bits: only when RSQ FnF asks (Legion of Bones deaths), +15% flashlight (`batterybit.zs`).
- Boss fights: a kill within 256 units or 2 s of your last throws +2 health and +2 armour bits on top (`rsqvr_fkr_*`).
- Bits vanish after 7 s (gold 20 s), fly to you within 2 m; a DOWN player's nearby kills bank into his plate.

**Expected per kill** (non-boss, all dropped bits collected): health **0.19 x SH HP**, armour **0.10 x SH**, ammo bits
**0.026 x SH** (x5 rounds per hand) + 0.0065 x SH other-ammo bits. Imp at Common: 15 HP, 8 armour, 2 ammo bits; a Red imp
(200): 37 HP, 20 armour, 5 ammo bits. All of it scales linearly with SH, so the tier curve (x2.5) raises sustain as much as
it raises monster toughness. A Boss at SH 3000: 900 bits → ~100 health, ~130 armour, ~420 ammo bits plus 245 gold bits.

---------------------------------------------------------------------------------------------------------------------------

## 6. Gun Bonsai VR XP (for Suggestion 2)

### 6.1 How XP is earned (code)
- **XP = damage dealt** (`bonsai_damage_to_xp_factor` 1.0, Gun Bonsai 0.10.6 `/tmp/gb106/CVARINFO:56`), overkill removed,
  times **log10(SH) - 1** when SH > 100 (`PerPlayerStats.zsc:1409-1432`). Imp at Red (200): x1.30; caco at Red (1000): x2.0;
  baron at Red (3000): x2.48. A kill therefore pays about `SH x max(1, log10 SH - 1)` XP, to the gun(s) that dealt it.
- Damage beyond SH: LegenDoom's x3 health and Boss thralls' x3-x4 health (`Miniboss/CVARINFO.txt:132`) live in `health`, so they
  pay 3-4x the XP of their SH (Score pays SH only). A BUDDHA Boss blow is capped at SH per blow (`:1420-1425`).
- **Score does not feed XP by default**: `bonsai_score_to_xp_factor` = 0.0 (`/tmp/gb106/CVARINFO:57`) and the patch's
  `RSQ_XPSource()` hard-returns 0 (`PerPlayerStats.zsc:296-297`). Score's `Actor.score` mirror (`handler.zs:835`) is read by
  nothing in the default setup.
- Gun level n costs **4000 x n** (`WeaponInfo.zsc:204-222`, `rsq_gb_level_cost` 4000, `cvarinfo.txt:85`): 4k, 8k, 12k ...;
  level L needs 2000 x L x (L+1) in all (L5 = 60k, L10 = 220k on one gun).
- A player level = **3 gun levels** across all guns (`rsq_gb_player_levels` 3, `PerPlayerStats.zsc:1322-1336`); the no-gun
  pool turns every 4000 XP into 1 player XP (`:1002-1010`, Expanded only for kicks/no-gun hits).
- Map Clear: 90% kills **and 100% secrets** gives the map's best gun one free level (`rsq/zscript/mapclear.zs`) — the secrets
  goal makes it rare.
- Boss win +1 player level, Big Boss +2, kiosk helmet +1 (`Miniboss/CVARINFO.txt:93-95`) — **only with Expanded Gun Bonsai on**
  (`growth.zs:66`), and `rsq_gb_expanded` defaults to **0**. So by default a Boss win gives no player level.
- Boss XP: a Boss life = 20 s of the players' measured DPS (`bigfix.zs:143-158`), 3 lives, so Boss XP ≈ 60 s x DPS x
  (log10 SH - 1): it grows with the **player's** damage (tier power, legendaries, crits), unlike map XP.

### 6.2 XP a map pays (model: 90% kills; Boss = DPS 100 x power, Boss SH 600 x tier, 3 thralls at x3 health)
| Map | Tier | Map XP | Boss fight XP |
|---|---|---|---|
| MAP01 | 3 | 2,158 | ~22,000 |
| MAP02 | 3 | 5,720 | ~22,000 |
| MAP05 | 4 | 18,079 | ~24,800 |
| MAP10 | 5 | 90,024 | ~27,700 |
| MAP15 | 6 | 54,343 | ~30,700 |
| MAP20 | 8 | 101,897 | ~36,700 |
| MAP29 | 10 | 133,797 | ~42,800 |

Early, the Boss fight is 90% of the XP; late, the map is 75%. Campaign MAP01-29: ~2.0M XP (3.0M with Bosses).

### 6.3 Levels a campaign gives (model; XP split 50/30/20 over three guns)
| Cost per gun level n | 1st gun level | 1st player level | Player levels at MAP05 / 10 / 20 / 29 (no Boss XP) | with Boss XP | late player levels a map |
|---|---|---|---|---|---|
| **now: 4000 x n** | MAP03 | MAP04 | 1 / 7 / 12 / 16 | 4 / 9 / 15 / 20 | **0.44** (0.56) |
| 2000 x n (the 12-07 value) | MAP02 | MAP03 | 3 / 10 / 17 / 24 | 6 / 13 / 22 / 29 | 0.78 |
| **4000 + 2000 x (n-1)** | MAP03 | MAP04 | 2 / 9 / 16 / 23 | 5 / 12 / 21 / 28 | 0.78 (MAP20-29); ~0.8 overall |
| 4000 + 1000 x (n-1) | MAP03 | MAP03 | 2 / 12 / 22 / 32 | 6 / 17 / 29 / 39 | 1.1 |
| 2000 + 1000 x (n-1) | MAP02 | MAP03 | 3 / 14 / 24 / 33 | 8 / 18 / 31 / 41 | 1.0-1.1 |

Gun levels per map today (no Boss XP), MAP01-29: `0 0 2 2 1 2 2 7 3 2 2 2 1 1 1 3 0 3 1 1 2 0 2 1 1 1 3 3 1` — several
maps give a single gun level and two give none; with 4000 + 2000(n-1): `0 0 2 2 2 3 4 9 3 4 2 2 2 1 2 3 2 3 1 3 2 0 3 2 1 1 4 4 2`.

### 6.4 SUGGESTION 2: Gun Bonsai XP
1. **Keep the first gun level at 4000 (the owner's 12-16 ask) but flatten the climb:** cost(n) = 4000 + 2000 x (n - 1)
   (i.e. 2000 x (n + 1)). Add `rsq_gb_level_step` (default 2000) and change `GetXPForLevel` (`WeaponInfo.zsc:220-222`) to
   `RSQ_LevelCost() + step x (level - 1)`. Effect: ~0.8 player levels a map late (was 0.44), 23-28 by MAP29 (was 16-20),
   a gun level roughly every 1-2 maps on the main gun late (was every 3-5). Cumulative cost to gun level 10: 130k (was 220k).
   Why linear growth hurts: map XP grows ~x3 Green→Red (x2.5 health, bigger log bonus) but a gun's 10th level costs 10x its
   first, so the late game rewards **less** often than the early game.
2. **Keep 3 gun levels a player level.** Note that because cost grows per gun, spreading XP over more guns earns more total
   levels (and player levels) than one gun: consistent with Score's variety rows; say so in How To Play.
3. **Decide the Boss reward on purpose.** With Expanded off (default) a Boss win gives no player level, yet Boss XP is the
   main early source. Either give the Boss win's +1 player level without Expanded (`growth.zs:66`), or leave it and rely on the
   fight's XP. With Expanded on plus the new curve, expect ~1.8 player levels a map (0.8 from XP + 1 from the win); if that is
   too fast, make the Boss win a free gun level (as Map Clear does) instead of a player level.
4. **Optional link to style:** `bonsai_score_to_xp_factor` 0.25 with `bonsai_damage_to_xp_factor` 0.75 would make Score's style
   rows worth XP (a Red map's ~300k points → 75k XP, comparable to its damage XP). Needs `RSQ_XPSource` un-stubbed only if the
   split-along-the-chain mode is wanted; the plain score path works with the factor alone (`PerPlayerStats.zsc:1718-1777`).
5. Map Clear: drop the 100% secrets goal to 50% or 0 (kills 90% only) so it fires on most maps; it is the only per-map
   guaranteed level.

---------------------------------------------------------------------------------------------------------------------------

## 7. How these systems feed each other
- Kill → **points** (SH x style x tier row x Rank) → bar → **Score life** → Rank +6 → higher world tier → monsters with more
  SH, higher tier rows, higher Rank multiplier → more points a kill. **A positive loop** with no brake except the map's Rank
  ceiling; at today's 3-6 lives a map the ceiling is what stops it.
- Score life → spent on a lethal hit (full heal, blast, mags), or on LUCKY (+1 rarity at the kiosk) → better legendary →
  faster kills. Lives lost → Rank -3, crit reset.
- Kill → **bits** (health/armour/ammo ∝ SH) → sustain scales with tier automatically.
- Boss → gold (∝ Boss SH x tier x Rank) + life crate + Boss award (3 x base) + kiosk → legendary (∝ tier through `ld_scale`).
- Damage → **XP** (∝ SH x log bonus; Boss ∝ player DPS) → gun levels → player levels. Score and XP are not linked by default.
- Chains / head shots → **crit chance** (cap 40%) → faster kills (no extra points or XP per kill).

## 8. Broken, unbalanced or contradictory
1. **New Map Keeps default**: `Score/CVARINFO.txt:43` sets `rs_score_startmode = 3` (Everything: bar fill carries as a
   fraction), while its own comment, the README and `handler.zs:306` say the default is 2 (Plus Rewards: bar starts empty).
2. **Bar too generous from MAP05 on** (3-6 lives a map), too stingy on maps under ~100 monsters, and MAP07-type maps (few
   big monsters) set a target 3.5x what the map holds — the 140-monster clamp (`handler.zs:239`). README's "on most maps a Score
   life every 10000 points" is only true at low tiers.
3. **Fixed Points per Life** menu values (10k-100k, `MENUDEF.txt:53-62`) give 10-30 lives on a late map.
4. **Tier rows are not monotonic in the ladder** (`rows_roster.zs:159-168`): Cyan (5th) 0.20 < Purple (4th) 0.25; Yellow
   (7th) 0.25 < Brown (6th) 0.35; Abyss (11th) 0.30 < Red (10th) 0.40. The values follow the pre-11-11 rarity ranks
   (`rows_roster.zs:63-82`), not the strength ladder. Suggest 0.05 a colour: Green .10 ... Abyss .55, Black .75, White 1.0.
5. **Gold**: prices tuned when every kill dropped gold; now early Bosses pay ~200 (a Common) and late Bosses ~2000 (an Epic
   with plenty left, one purchase a kiosk). Per-deposit Rank rounding inflates small deposits (+20% at Rank 10).
6. **Boss player levels need Expanded Gun Bonsai** (off by default): `rsqmb_win_plevels` / `_bigwin_` / kiosk helmet do nothing
   out of the box (`growth.zs:66`). Same for Steady Eye and Prospector in Score.
7. **Score → XP bridge is dead by default** (`bonsai_score_to_xp_factor` 0; `RSQ_XPSource` returns 0 before reading its cvar),
   while comments in Score (`handler.zs:812-835`) describe Gun Bonsai paying XP for the score rise as if active.
8. **Crit Boost headroom shrinks with tier** (start +1% a colour, cap fixed 40%): at White only 13 points to gain.
9. **DMG readout ignores the off hand**: it reads `ReadyWeapon`'s `ld_scale`; legendaries are per hand since 3.0.6.2.
10. README crit text omits the 70-tic stun cooldown and the boss stun rules (`crit.zs:235-260`).
11. Map Clear's 100% secrets goal makes the only guaranteed per-map gun level rare.
12. Comment drift: `killrewards.zs:34` says an imp has 60 hp (BD22's is 80).
