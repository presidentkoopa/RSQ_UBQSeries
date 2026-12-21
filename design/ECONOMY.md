# The RSQ UBQ Series economy, read from code (2026-12-19)

Owner, 2026-12-19: "put it together, yourself, in one document: every resource's sources and sinks; roughly what a map
could reward; the power curve against the tier curve; where a player level sits against a 900-gold Epic; reasonable
changes rooted in thorough digestion of code."

The six reports in `design/econ/` hold every number with its file and line: `monsters.md`, `miniboss.md`, `score.md`,
`legendoom.md`, `kit.md`, `flamethrower.md`. The Gun Bonsai side is from `design/GBOVR_GAMEPLAY.md` and the GBOVR code.
Per-map numbers are models (Doom 2 UV monster placements read from doom2.wad, BD22 health, the code's formulas), not
playtests. **Nothing in this document has been changed in any mod.** It is for the owner to decide.

Load order assumed: doom2 -> LegenDoom 3.0 -> brutal22test6 -> BD22 VR Reloaded -> XMVE -> the series (RSQ Monsters
with Miniboss, Score, Visual Rewards, Gun Bonsai 0.10.6 + Gun Bonsai VR, the kit mods). Default settings unless named.

> **Status, 2026-12-19 06:00.** The owner answered section 8 (every recommended pick, all four bug groups) and it is
> built: see section 10 for what changed and where, and CHANGELOG.md. Sections 1 to 7 are kept as the study that led
> there. Two corrections to them, found while building (code wins):
> - **Section 3's "Lives from the bar now" column is the Doom 2 model, not the owner's load order.** With Brutal Doom 22
>   and XMVE, Score's count of the map at its start misses nearly every monster (bug 7.21, fixed the same day), so the bar WAS
>   10000 on every map and a full map paid its points / 10000: about 17 lives on MAP08, about 30 on a late Red map.
> - **Two rows are a color low:** `rank.zs CeilTierOf` puts MAP07 at Cyan and MAP15 at Yellow on a 30-map set.

---

## 1. The short version

1. **The scarce thing is the kiosk visit, not gold.** One Boss a map (`rsqmb_bf_cap1` 1, Ignore Spawn Restrictions on
   by default), one purchase a kiosk, so at most **one legendary a map**. Boss kiosks stop at Rare. Epics only from the
   Big Boss, one every 4 Boss fights (about every 4 maps).
2. **Gold piles up.** A Boss pays ~200 gold early, ~700 mid, ~2,200 on late maps (3,000-7,000 for a Black EX Boss on Red
   maps). A Big Boss pays 1,900-13,000. Prices are 150/250/500/900, one purchase a kiosk, and REPAIR is the only other
   sink. So "a player level against a 900-gold Epic" is the wrong comparison: **gold is nearly free; the purchase is what
   costs.** A player level should be priced as a kiosk purchase (owner's pick: "One kiosk visit").
3. **Score lives are too generous mid and late, too stingy early and on small maps:** 3-6 lives a full map from MAP05 on,
   under one on MAP01-04, and MAP07 asks 80,000 points while paying ~25,700.
4. **Gun Bonsai slows down as the game speeds up:** a gun's level N costs 4000 x N while map XP only grows ~x3 from Green
   to Red, so late maps give ~0.44 player levels.
5. **Player power keeps pace with the tiers below Red, and nothing grows past Red.** You get +10% damage a color (x1.9 at
   Red) and a legendary's color bonus (+27% Common to +54% Epic at Red). Map monsters stop at Red (x2.5 health, x1.83
   damage). Abyss/Black/White exist only in Boss fights.
6. **Boss fights ignore your upgrades:** each Boss life is sized from your measured damage per second (after every bonus),
   so nothing you buy makes a Boss fight shorter.
7. **Expanded Gun Bonsai is off by default** (`rsq_gb_expanded` 0, owner's order). With it off, no Boss win gives a player
   level, the kiosk has no helmet and no series card is offered. Every reward change for player levels below only
   matters to a player who opts in.
8. **Real bugs** found: section 7.

---

## 2. Every resource: where it comes from, where it goes

| Resource | Sources | Sinks | Scarce? |
|---|---|---|---|
| **Health** | Kill bits: Visual Rewards rolls round(spawn health / 10) bits per kill, 50% drop, 15% of them health at 25 each, so ~16-19% of each monster's tiered health comes back as healing (a Red Baron ~480). Map pickups. REVIVE (100/66/33%). Training remote +25 a round. | Monster damage (x0.25 under a cigarette). | **No.** Scales with tier, so higher tiers also heal more. |
| **Armor** | Armor bits (20% of rolls, 10 each, up to 250). DOWN's bank on revive. | Damage. | No. |
| **Ammo** | Ammo bits (65% of rolls, 5 rounds each, for each hand's gun), map pickups, REVIVE fills both magazines, cigarette = no ammo for 15 s, Ammo Belt card. | Guns. The whole melee kit uses none. | No. |
| **Gold** | Only Boss, Big Boss and legendary-Champion kills (`rsqvr_gold_from` 0): 25% of their bits are gold at 5 each, plus a fountain (Boss 20 bits, Big Boss 180, Champion 6), x(1 + Rank/100) when banked, +10%/level Prospector. | Kiosk purchase (one a kiosk, max 500 at a Boss kiosk, 900 at a Big Boss kiosk), REPAIR (1 gold a point, Weapon Condition, off by default). | **No.** Accumulates from mid game. |
| **Kiosk purchase** | One a Boss win (one Boss a map) and one a Big Boss win (every 4th fight). | A legendary, or the helmet (+1 player level, Expanded only). | **Yes: the real currency.** |
| **Legendary** | Kiosk only, by default: Boss kills drop a kiosk instead of a legendary, `rsld_champion_drops` is off, other LegenDoom drops are destroyed. | Replaced by the next one on that hand's gun (split by hand since 3.0.6.2). | **Yes**, one a map at most. |
| **Score points** | Every kill (spawn health, incl. tier) x bonus rows (cap +3x) x Rank (x1 to x2). Style rows. Training remote's awards. | The 1UP bar. | Convert to lives. |
| **Score lives** | The 1UP bar, the Boss's life crate (+1 a won Boss). | A failed DOWN, a lost Boss fight, LUCKY at the kiosk. | Too plentiful mid/late. |
| **Rank** (0-100) | Kills (16 a map shared out), chains, Boss wins +6 (+4 unhurt), Score lives +6 each, REVIVE +1.5, REVENGE +2.0. | DOWN -1.5, death -3, lost Boss fight -6, heavy hits -0.5. Capped by a per-map ceiling (starts Blue, rises ~2 a map on a 30-map set). | Pinned to the ceiling by map 1-2 for a decent player. |
| **Gun XP** (Gun Bonsai) | Damage dealt x (log10(spawn health) - 1) above 100 health, overkill removed; the gun that dealt it. | Gun levels: level N costs 4000 x N. | Grows slower than costs. |
| **Player XP** | 1 per gun level; with Expanded, the no-gun pool (kicks, grapple, throws, quick grenades, unclaimed hits) at a flat 4000 a point; Boss win +1 level, Big Boss +2, helmet +1. | Player levels: 3 player XP each. | ~0.44 a late map. |
| **Adrenaline** | +12 a kill, +4 a near miss, +0.5 a HP lost (Adrenal card more). Nothing while spending. | Held slow motion (10 s a full meter), the wrist burst 40, Crisis Dive ~30. Free slow motion from shoves, grapple kicks, Whip, parries and barrels makes the meter matter little. | No. |
| **Grenades** | Start 3, up to 10 scattered a map, +1 on a top-third REVIVE. | Throws. Cap 8 (16 with a backpack). | Mild. |
| **Cigarettes** | Start 3, +1 a Boss kill, +1 on a top-third REVIVE. | 15 s at 25% world speed, x1.5 damage dealt, x0.25 taken, no ammo. | The strongest single item in the kit. |
| **Weapon condition** | Steel bits, kiosk REPAIR, Armorer card. | -3 a big hit (over 20). | Off by default; inverted (section 7). |

---

## 3. What a map pays (models, 90% kills, the map's Rank-ceiling tier)

| Map | Tier | Monsters | Score points | Lives from the bar now | Map XP | Boss fight XP | Expected healing from bits |
|---|---|---|---|---|---|---|---|
| MAP01 | Blue | 27 | ~2,300 | 0.3-0.4 | 2,158 | ~22,000 | ~430 |
| MAP05 | Purple | 124 | ~16,000 | **2.7-3.3** | 18,079 | ~24,800 | ~2,900 |
| MAP07 | Cyan | 19 | ~19,800 | 0.5 (bar 70-80k) | ~44,000 | ~25,000 | ~3,400 |
| MAP08 | Cyan | 144 | ~82,000 | 3.5-4.3 | ~177,000 | ~27,000 | ~13,800 |
| MAP15 | Yellow (the model below used Brown) | 177 | ~38,000 | 3.8-4.5 | 54,343 | ~30,700 | - |
| MAP27 | Red | 170 | ~100,000 | **5.2-6.1** | ~134,000 (MAP29) | ~42,800 | - |

Plus, every map: **one Boss** (one kiosk purchase, a Score life crate, +6 Rank, ~200-2,200 gold, a cigarette) and,
every fourth Boss fight, **a Big Boss** (one Epic purchase from five offers, 1,900-13,000 gold). About 2 legendary
Champions a map (~1.9% of monsters on UV) at tens of gold each. Map Clear's free gun level needs 90% kills **and
100% secrets**, so it rarely fires.

Gun levels a map today (MAP01-29, no Boss XP): `0 0 2 2 1 2 2 7 3 2 2 2 1 1 1 3 0 3 1 1 2 0 2 1 1 1 3 3 1`.
Player levels by MAP29: 16-20.

---

## 4. The power curve against the tier curve

Monster numbers are code (`RS_BDTier.zs` HPCurve and the generated tables). The design doc `BD_XMVE_TIERING.md` is out
of date: its "x15 / x25 at Black / White" is not what the code does for the kit.

| World tier | Monster HP x | Monster damage x | Player x (Miniboss +10%/color) | With a Common / Epic legendary on that gun | Time to kill vs Common, no legendary |
|---|---|---|---|---|---|
| 1 Common | 1.00 | 1.00 | 1.0 | 1.00 / 1.00 | 1.00 |
| 3 Blue | 1.33 | 1.32 | 1.2 | 1.27 / 1.34 | 1.11 |
| 4 Purple | 1.50 | 1.36 (x2 shots) | 1.3 | 1.42 / 1.53 | 1.15 |
| 6 Brown | 1.83 | 1.51 | 1.5 | 1.72 / 1.95 | 1.22 |
| 7 Yellow | 2.00 | 1.56 | 1.6 | 1.89 / 2.18 | 1.25 |
| 8 FireBlu | 2.17 | 1.61 (x2 missiles) | 1.7 | 2.06 / 2.41 | 1.28 |
| 9 Gray | 2.33, **3.59 effective** (takes x0.65) | 1.65 | 1.8 | 2.23 / 2.66 | **2.0** |
| 10 Red | 2.50 | 1.83, rage | 1.9 | 2.41 / 2.93 | 1.32 |
| Abyss (fights) | 2.6-3.6, rises once, phases | 2.35 | 1.9 (capped) | 2.41 / 2.93 | - |
| Black (fights) | 3.3-4.4, takes x0.6 | 2.70 | 1.9 | same | - |
| White (fights) | 3.9-5.3, takes x0.6 | 3.06 | 1.9 | same | - |

Colorful Hell's own Black/White monsters (the Boss's default source) have far more spawn health (Abyss Imp 300, Black
Imp 3,800), which is why a Red-map Boss is a Black EX with 2,700-32,767 health.

Reading it:
- **Up to Red the player keeps pace.** Time to kill drifts from x1.0 to x1.3, except **Gray, which doubles it**, and
  Purple / FireBlu, which double incoming projectiles. The tiers are not in order of difficulty: Gray is harder than Red.
- **Legendaries are where the real power is.** The color bonus is small next to the effects (Murderous x3, Cursed x4,
  CQC x3), and the gun matters more than either: guns in one slot differ ~10x in damage per second (Pistol ~45, Silvergun
  ~500; Sniper ~36, MG42 ~560). A Common on an MG42 beats an Epic on a Pistol, but the kiosk prices by rarity only.
- **Past Red, nothing on the player's side grows** (both bonuses cap at tier 10), while Boss-fight monsters do.
- **Boss fights cancel the player's power by design** (each life = max(your DPS x 20 s, its health); Big Boss DPS x 60 s).
  Upgrades pay off between Boss fights only.

---

## 5. Where a player level sits against a 900-gold Epic

- A Boss win pays more gold than any Boss-kiosk item costs from mid game on. Gold buys nothing else that matters. So the
  Epic's 900 is not its price; **its price is the Big Boss's one purchase**, which comes every ~4 maps.
- The kiosk helmet already puts a player level in the same slot as a legendary: take the helmet and that kiosk sells no
  gun. So **one player level = one kiosk purchase** is the rule the code already implies, and the owner picked it.
- On that rule, a player level competes with a Rare legendary on one gun at Red: about +40% damage on that gun **plus**
  an effect that is often x2-x4 in its niche. Any player upgrade card has to be worth that much at one level to be a real
  choice. The batch-1/batch-2 cards were nowhere near it (Steady Eye's +1% crit a level against a 40% crit cap).
- A card works on every gun, every map, for the rest of the run, so it can be smaller per number than a legendary on one
  gun. Rough target: **one card level is about +10-15% of the player's power in that card's domain**, or opens something a
  legendary cannot (a second kiosk purchase, a bigger crit cap).
- Supply side: today ~0.44 player levels a late map (16-20 by MAP29). With Suggestion 6.2's curve ~0.8 a map, and with
  Expanded on add +1 a Boss win and +2 a Big Boss, i.e. **~1.8 levels a map against one kiosk purchase a map**. If cards
  are sized to a kiosk purchase each, that is too many; either Boss wins give a free gun level instead of a player level,
  or cards are sized a bit under a purchase. The owner decides which.

### 5.1 The current cards against that target (proposals, for the owner)

| Card | Now (per level, 5 levels) | Worth a kiosk purchase? | Proposal |
|---|---|---|---|
| Steady Eye | +1% base crit | No: 5% total under a 40% cap | +4% base crit **and** +4 to the cap a level (cap 60% at level 5). Crit is x2, so ~+4-8% damage a level, every gun. |
| Prospector | +10% gold | No: gold is worthless | **Replace** with a kiosk card: level 1 +1 offer, level 3 LUCKY costs gold (300) instead of a Score life, level 5 a second purchase at a kiosk for double price. This turns gold into something. |
| Heavy Hands | +10% melee | Weak | +25% melee a level (punch, kick, ground pound, shove). |
| Adrenal | +4 adrenaline a kill | Weak: free slow motion is everywhere | +6 a kill and the wrist burst costs 5 less a level. |
| Hang Time | +7 tics of kick slow | Weak | Keep as a minor card, or fold into Long Arm as one "Reach" card. |
| Long Arm | +15% grab reach | Utility | Keep; fine as the utility card it is. |
| Grenade Belt | +1 grenade cap | Weak | +2 a level and +1 grenade on each Boss win. |
| Ammo Belt | +20% reserve | Weak: ammo is not scarce (65% of kill bits are ammo) | Fold into Grenade Belt as one "Bandolier" card, or drop. |
| Armorer | +4 condition | Tied to Weapon Condition (off, and inverted: section 7) | Park until Weapon Condition is fixed. |
| Battery | Flash and Flare charge | Utility | Keep as a minor card. |
| Overcharge | Banks an off upgrade's levels into the gun's maxed ones (cap 3) | Fine | Keep. |

---

## 6. Reasonable changes (rooted in the reports; none made)

### 6.1 Score lives (score.md 2.5)
Size the 1UP from what the map pays:
`threshold = max(5000, round_to_5000(census points x (1.4 + TierRow) x RankMult / rs_score_lives_per_map))`, default 1
life a map, and drop the 140-monster floor. Gives ~0.8-1.0 life a full map at every tier, plus the Boss's crate.
Where: `Score/zscript/rsscore/handler.zs:231-249`, `RankMult()` handler.zs:776.

### 6.2 Gun Bonsai XP (score.md 6.4)
Cost of gun level N = 4000 + 2000 x (N - 1) (first level stays 4000, the owner's 12-16 ask). New cvar
`rsq_gb_level_step` 2000, read in `GetXPForLevel` (`WeaponInfo.zsc:220-222`). ~0.8 player levels a late map, 23-28 by
MAP29. Map Clear: drop the 100%-secrets goal (kills 90% only).

### 6.3 Gold
Pick one:
- **Give gold sinks** (fits "one kiosk visit" best): the kiosk card in 5.1; or the helmet costs gold that scales with the
  tier (e.g. 300 + 100 a color) instead of nothing; or a second purchase at a kiosk for 2x.
- **Or cut gold to the prices**: Boss gold = fountain only, sized by world tier (40 + 8 x (tier - 1) bits = 200-560 gold),
  Big Boss 900 + 100 a tier. Then 150-900 prices bite.

### 6.4 The kiosk
- Fix the rarity tier (bug 7.1).
- Price by gun as well as rarity (gun factor from the DPS table: pistol-class 0.6, MG42 / Assault Shotgun / Rocket
  Launcher / Plasma 1.5).
- LUCKY keeps the old price, or keeps the effect and raises only the color factor; say on the card that it re-rolls.

### 6.5 Rank and tier-ups
Rank is set by the map number, not by play. Either scale kill Rank to the ceiling's pace (`RANK_MAP_KILLS` x 56/(n-2)) or
let a Boss win raise the ceiling one color for the rest of the map, so "ENEMIES TIER UP!" means something.

### 6.6 Boss fights
Size Boss lives from a reference DPS for the tier (measured DPS divided by the player's own multipliers), so upgrades and
legendaries shorten fights.

### 6.7 Past Red
Let the legendary color bonus (and/or Miniboss's +10% a color) keep growing in Abyss/Black/White fights.

### 6.8 Tier order
Smooth Gray (x0.65 taken -> x0.8) and FireBlu (fire x0.25 -> x0.5); rank Score's tier rows by strength (Cyan 0.20 below
Purple 0.25, Yellow 0.25 below Brown 0.35 today).

### 6.9 Healing and farming
Key kill bits to Common health, not tiered health. Lower `rs_score_farmpercent` for risen monsters (Abyss/EX rise and
Arch-vile raises pay full twice).

### 6.10 Kit
Cap the training remote's rounds or stop it paying Score. Make getting up from DOWN pay back no more Rank than DOWN cost.
Give the shove's free slow motion a cooldown or an adrenaline cost.

---

## 7. Bugs and contradictions found (code)

**Fixed 2026-12-19** (owner: all four groups): 1, 2, 3 (kiosk); 4, 5 (farms); 12 (the value is the owner's own setting
since 12-14: only the stale text was wrong), 13, 14, 15 (Score); 7's ceiling text, 8, 9, 11, 17, 18, 19 (docs); 10 and
16 with the card work (Boss wins give gun levels; the card is Hard Hitter). **Struck:** 20 is not a bug (the owner
dropped Favoured 11-06, DualWield 11-24 and Quartermaster 12-07, and put Energetic on the BFG 9000 only).
21 (found while building) is fixed too. **Struck too:** 6 (owner 2026-12-19 07:10: "condition is designed that way because
im tired of traditional weapon condition": a worn gun hitting harder is the design). **Open:** 7's design half (6.5).

1. **Kiosk rarity odds never climb.** Miniboss passes its 0-4 bucket + 1 to BD22 VR's `KioskRarity`, which expects the
   world tier (`MB/kiosk.zs:373`, `rsld/kiosk.zs:85-93`). At Red a 3-offer kiosk shows a Rare 55% of the time, not ~97%.
2. **BD22 VR's own seven effects can't be bought** (Juggling, Conducting, Exposing, Harvesting, Deflecting, Dilating,
   Flipping): the kiosk's `RollGun` path never calls `RSLD_NewFx.Maybe`.
3. **The Machinegun shares the MG42's legendary record** (`rsld/data.zs:95`) but is offered as its own gun.
4. **Saber training remote farm**: unlimited rounds from the options menu, rising awards paid into Score: ~29,000 points
   (~3 lives) and +250 HP in ten rounds (`QuestSaber zscript.txt:6189-6201`).
5. **Getting up from DOWN gains Rank**: -1.5 down, +1.5 up, +2.0 revenge (`rank.zs:73-76, 354-364`).
6. **A worn gun hits harder** with Weapon Condition's defaults (x1.8-1.9 at 0 condition, faster fire, `cnd.zs:135-180`),
   so repair makes it weaker. Weapon Condition is off by default.
7. **Rank pins to the ceiling by map 1-2**; Boss wins can't step the tier there. Map 1's ceiling is Blue, not Green
   (`CEIL_START` 3).
8. **Ignore Spawn Restrictions defaults on**; the README contradicts itself.
9. **The README's Boss row (1500 points) is wrong**: it's 3x the kill's base.
10. **Expanded-only rewards are advertised** in the F1 guide and README "Win" rows (player levels) while off by default.
11. **Dead Gun Bonsai VR upgrades still listed** in SlowMo, Melee and Grenade READMEs (`loaded` is hard-coded 0 in GBOVR
    core.zs:286).
12. **Score's `rs_score_startmode`** defaults to 3 in CVARINFO; the comment, README and handler.zs say 2.
13. **Gold rounding per deposit**: Rank 10 gives +20% instead of +10%.
14. **The DMG readout** only reads the main hand; legendaries are per hand since 3.0.6.2.
15. **Small maps barely pay lives** (140-monster floor).
16. **Two features named "Heavy Hands"** (a Melee move and a card).
17. **Score's "Misdirection" row** says the Whip returns shots; it doesn't.
18. **Monsters README defaults are stale** (Extra Colours, EX Bosses, Thralls From).
19. **`BD_XMVE_TIERING.md` is out of date** on health at Black/White and entry colors.
20. ~~Three LegenDoom effects never roll~~ (Favoured, DualWield, Quartermaster); Energetic only on the BFG. By the
    owner's orders (`rsld/pickup.zs:256-266`): not a bug.
21. **Score's map census misses Brutal Doom 22's and XMVE's monsters** (found 2026-12-19 on the rig, the owner's load
    order). `handler.zs` counts at map load and after the first tic; their spawners take longer. Doom II MAP08: 144
    monsters and 54,645 spawn health on the map by tic 18, counted as 5 monsters and 800 points. The reward bar is then
    its least size (Round To, 10000) on every map, and Untouchable starts at its least sizes too (20 kills / 2000
    health). **Fixed 2026-12-19 in default play** (owner: "Yes, fix default play"): Score counts a third time one second in (144
    monsters, 55,986 points; MAP08's bar 30,000 at the first color, 80,000 with Expanded Gun Bonsai's sizing).

Fixed already from this work: the flamethrower's empty main-hand pickup (BD22 VR Reloaded 3.0.6.4: a pickup gives a full
100 canister, 0 reserve).

---

## 8. What the owner decides (all answered 2026-12-19: section 10)

1. Card sizing: one kiosk purchase each, or a bit under (section 5).
2. Gold: add sinks, or cut income (6.3).
3. Score lives target per map (6.1): 1 a map, or another number.
4. Gun Bonsai curve (6.2).
5. Whether Boss wins give a player level or a gun level when Expanded is on.
6. Which bugs in section 7 to fix first.

---

## 9. The map set scanner (BUILT 2026-12-19; owner 05:59: "where is our pk3/wad scanner so we can adjust this dynamically depending on maps and monsters detected according to an extrapolated baseline and assumed monster set")

`Miniboss/zscript/rsqmb/mapscan.zs` (its header has the rules). In short:

- **Detected:** every map of the loaded set, its THINGS read as bytes (`Wads.ReadLump` keeps them on QuestZDoom 17.3:
  the counts match doom2.wad counted outside the game, map for map), the 18 stock monsters on the skill being played.
- **Assumed monster set:** each type's health is its replacement's own, or, for a spawner, the table of the set that is
  loaded (Brutal Doom 22 + XMVE's expected mix; Brutal Doom 22; Doom).
- **Baseline:** Doom II MAP01-32, Ultra-Violence, 3,733 monsters, valued with the same health table.
- **Scale** (by the whole run since 2026-12-21, section 12; this is how it was built): the set's health a map / Doom II's, 0.25 to 10 (0.5 to 4 until 06:57), in `rsqmb_set_scale` for any mod to read by name.
- **Extrapolated:** a second into each map the real monster health is counted and the ratio to the scan kept ("live /
  scanned"), for the report's forecasts of maps not played yet.
- **What adjusts today (end of 2026-12-19):** how many minibosses each map holds (`bossfight.zs MapCap`, about 30 a
  run, 1 to 5 a map), how fast the meter fills (`Fill`, per miniboss), how high the Rank ceiling sits on each map
  (`mapchain.zs HealthShare`, by the share of the run's monster health behind you), and RSQ Gun Bonsai VR's level costs
  (`rsq_gb_set_scale`). The 1UP bar sizes from the live map (Score's census), not from the scan.
- **It is a living system, not a list of supported packs** (owner 16:49: "I had thought we were cleared for certain
  mappacks only"): any pack loaded is read the same way at its first map and corrected from each map played. The packs
  in `PACKS_SCANNED_2026-12-19.md` were checks of the reader, not a whitelist.
- **Gold, indirectly** (owner 16:52: "this has a hand in gold too?"): the scan sets no gold amount and no price. Gold's
  default source is the miniboss fountain (plus the Big Boss's and legendary Champions'); ordinary kills pay none. So
  (1) **how many fountains** a run pays follows the miniboss count the scan sets, about 30 whatever the run's length,
  so a 9-map pack pays about Doom II's gold, not a third of it; (2) **each fountain's size** follows monster color
  (40 + 8 bits a color above the first: about 200 gold at the first color, 560 at Red), and the color's climb is
  capped by the Rank ceiling the scan sets. **Kiosk prices do not follow the pack** (by rarity x Price by Gun only):
  with fights held near 30 a run, gold and prices stay in step. **Runs rich:** a long run at the 250-monster spacing
  limit (TUD D30, about 67 minibosses) pays about twice Doom II's fountains and kiosks; the dial is Most Monsters a
  Miniboss.
- **Measured** (rig, the owner's load order, Ultra-Violence):

| Set | Maps read | Monsters a map | Health a map | Scale | Live / scanned | Level cost 1 / 5 / 10 |
|---|---|---|---|---|---|---|
| Doom II | 32 | 117 | 22,335 | x1.00 | MAP08 x1.00 (52,702 / 52,483) | 4,000 / 12,000 / 22,000 |
| Maps of Chaos OVERKILL (MAPxx) | 32 | 229 | 48,636 | x2.18 | MAP01 x1.13 (26,042 / 23,001) | 8,710 / 26,131 / 47,907 |
| The Way id Did, Doom II | 33 | 127 | 25,423 | x1.14 | MAP01 x0.99 (1,760 / 1,785) | 4,553 / 13,659 / 25,041 |

- **2026-12-19 07:40-07:50, from the owner's own library** (`design/PACKS_SCANNED_2026-12-19.md`: 72 files, 2,440 maps
  read outside the game with `tools/packscan/packscan.py`): UDMF maps are read; the scan sizes ONE SET at a time (the
  current map's chain, a game's episodes together, its secret maps; `mapchain.zs SetOf / SetMaps`), not the file; a set
  that loops is a set; a map on no chain is a set of one and takes Doom II's pace (one miniboss every 124); the maps
  played are kept (`liveNm / liveCnt / liveHp`) and the maps ahead forecast from them (`Forecast`), which covers a
  pack's own monsters; the live / scanned ratio waits for 300 scanned monsters.
- **Not done:** a set's own monster numbers cannot be named ahead of play (the engine gives scripts no number -> class
  table): learned as you play instead. Files over 400 MB could not be copied to be read (RAMP2023, Lexicon, Dragon Sector). (Both candidates named here earlier are settled: the Rank ceiling follows map size since 06:51; the kiosk's prices stay off the scale, above.)

## 10. What was built (2026-12-19; owner's answers to section 8)

| Decision | Answer | Where |
|---|---|---|
| Card size | Full purchase, 5.1 as written | `GunBonsaiOffhandVR/rsq/zscript/series.zs`; Score `tracker.zs` (Steady Eye: +4% and +4 cap); SlowMo `clock.zs` (Adrenal's burst); Miniboss `kiosk.zs` (the kiosk card) |
| Boss wins | A Boss: 1 gun level (the map's top gun). A Big Boss: 1 level on each hand's gun and 2 player levels (owner 05:50: "BigBoss, level both guns 1x each and the player 2x once, no change to minibosses") | GBOVR `growth.zs GiveGunLevels` / `GiveHandLevels`, services "gun.levels.add" / "gun.levels.hands"; Miniboss `tierup.zs`, `rsqmb_bigwin_guns` |
| Gold | Cut income and add a sink | VisualRewards `killrewards.zs TierSized` (Boss 40 + 8 a color bits, Big Boss 180 + 20); Miniboss `kiosk.zs KioskCard` (Regular Customer, three levels: +1 offer, LUCKY for 300 G, second purchase x2; owner 05:50: "Three levels only") |
| Score lives | 1 a map | Score `handler.zs ComputeThreshold`, `rs_score_lives_per_map`, the count one second in |
| Gun XP curve | 4000 + 2000 x (N-1) | GBOVR `WeaponInfo.zsc RSQ_CostOf`, `rsq_gb_level_step`; the no-gun pool priced the same (`PerPlayerStats.zsc AddPoolXP`, kit.md 14.6); Map Clear's secrets goal not asked |
| Bugs | All four groups | section 7's status line |

As built at 05:51 all of it but the bug fixes needed Gun Bonsai VR's switch. Since 06:30 (section 11) the 1UP bar, the
gold and the level costs do not ask it; the cards, the kiosk helmet and the levels a win gives still do
(`rsq_gb_expanded1`, on by default). Player levels a map with it on, on the Doom 2 model: 0.8 from
XP, 0.33 from the Boss's gun level, and a Big Boss every fourth map (2 player levels and 2 gun levels: 0.67 a map):
about 1.8, against 1.25 kiosk purchases.

Measured once on the rig after building (the owner's load order): level cost 4,000 / 12,000 / 22,000 at levels 1 / 5 /
10; Boss fountain 40 bits at the first color, 112 at Red (Big Boss 180, 360); a 2-level Boss win put 10,000 XP on the
gun (4,000 + 6,000); MAP08's bar 80,000 from 55,986 points (30,000 without Expanded); the kiosk card as CHANGELOG.md says.

## 11. The second batch (2026-12-19 06:22-06:30; owner: "address: 1, 2, 3 ... 5 address this ... 7 adrenaline cost on shove, sure. 8 you are free to price the guns")

**The economy is the default now** (owner: "this monster and economy shit is game balance"): section 10's bar, gold and
level costs no longer ask Gun Bonsai VR's switch, and that switch (Expanded Gun Bonsai, renamed `rsq_gb_expanded1`) is
on by default and gates only Gun Bonsai VR's own extras.

| Section 6 item | Built as | Where | Read on the rig |
|---|---|---|---|
| 6.6 Fights and upgrades | The earned part of your damage is taken out of the measure a life is sized from | Miniboss `bigfix.zs`, `power.zs Earned` | Red, an Epic in hand: a 20 s life lasts 10.5 s against a Black miniboss |
| 6.7 Past Red | In a fight above Red, +10% a color and the legendary's color bonus count on to the miniboss's color | Miniboss `power.zs ReadFight / PastRed` | x1.24 more against Black (x2.35 in all) |
| Meter | Fill x 117 x the map's minibosses / its monsters, x0.1 to x2 (one miniboss a map and x0.25 to x2 until 06:57) | Miniboss `bossfight.zs Fill` | MAP01 x2.00, MAP08 x0.79 |
| 6.8 Tier order | Gray halves explosions only; FireBlu takes half from fire; Score's rows 0.05 a color | Monsters `RS_BDTier.zs`; Score `rows_roster.zs` | not fought |
| 6.10 Shove | 10 adrenaline for its slow motion | SlowMo `clock.zs` | empty meter: no slow motion; 30: it starts |
| 6.4 Kiosk prices | x0.6 / x1 / x1.5 by the gun's damage a second | Miniboss `kiosk.zs GunFactor` | Sniper Common 90, Pistol Rare 300, Rifle Common 150 |

| 6.5 Rank | Slow Rank: every move of Rank from play x0.2 (owner 06:35: "slow it") | Miniboss `rank.zs RankPace` | MAP01's 27 monsters killed one at a time: Rank 20.00 to 27.19 (one color) |

| 6.9 Raised monsters (owner 06:38: "all thre, at your discresion") | A body that already paid gives 25% of its Score base and 25% of its gun XP when raised and killed again; kill bits untouched | Score `handler.zs` (`rs_score_risenpercent`); Gun Bonsai VR `growth.zs WorldThingRevived`, `PerPlayerStats.zsc GetXPForDamage` (`rsq_gb_risen_xp`) | one Imp killed, raised, killed: Score 75 then 15; XP 60, 15, 15 |
| 6.4 LUCKY | The card says it re-rolls: "1 LIFE: +1 RARITY, NEW EFFECT" | Miniboss `kiosk.zs` | text only |
| 6.5 Rank ceiling | Ceiling Follows Map Size: the map's place in its set counted in scanned monster health (maps before it / maps before the second-to-last) | Miniboss `mapchain.zs HealthShare`, `rank.zs CeilTier` (`rsqmb_rank_ceil_size`) | Doom II, BD22 + XMVE: Cyan from MAP10 (by maps MAP07), Yellow MAP17 (MAP15), Red MAP28 (MAP27) |

| Minibosses a map (owner 06:53-06:57: "it needs to be dynamic") | One every N monsters; N = the pack's monsters / 30, kept 60 to 250; a map holds 1 to 5. The meter fills for each in turn (x0.1 to x2) | Miniboss `mapscan.zs FightEvery / MapFights / PackFights`, `bossfight.zs MapCap` (`rsqmb_bf_dynamic`, `_pack_fights`, `_space_min`, `_space_max`, `_dyn_cap`) | Doom II: N 130, 2 on MAP09/10/19, 35 in the pack; Maps of Chaos Overkill: N 250, 35; The Way id Did It: 37 |

| 6.6, gun levels (owner 07:12: "Yes, build it") | What Gun Bonsai VR's upgrades multiply the player's damage by (the shot after / before its upgrades, and the upgrades' own damage over the shots'), over about his last minute of fire, is taken out of the measure too | Gun Bonsai VR `PerPlayerStats.zsc RSQ_EarnedMult`, service "damage.earned"; Miniboss `power.zs Earned` (`rsqmb_boss_ttk_gb`) | 5 levels of Weapon Damage: x1.75 after 90 shots (30 from before it); a 20 s life lasts 11.4 s. The upgrades' own damage (poison, fire, lightning, blasts): not measured |

**More packs through the scan (07:15, the owner's doom.wad, TNT.WAD, PLUTONIA.WAD):** Ultimate Doom 36 maps, N 116, 37
minibosses; TNT N 167, 36; Plutonia N 106, 38; a 9-map pack (TWiD episode 4) N 60, 22 (1 2 1 4 2 2 2 5 3). ExMy names
read. **Rig, two minibosses on MAP09:** both came, each dropped its kiosk, a third was refused.

**Why the pack and not a flat count:** the Rank ceiling takes monster color to Red over the pack's own length, and
everything the player gains from a miniboss (kiosk purchase, gun level, fountain of 200 to 560 gold, life crate,
cigarette) comes a fight. Aiming every pack at about 30 fights keeps the two in step. **Kiosk prices are not scaled:**
gold's default source is the fountain, which comes with the fight. **Not sized:** a pack past 250 monsters a fight
(32 maps of 600) gets more than 30 fights (64), each with its kiosk. (Rank from wins and life crates multiplied with the fights on a map
until 12-21: section 12.)

**6.9's gap:** a Brutal Doom death that removes the monster and leaves a separate body (a few of those bodies' raise
states spawn a fresh monster) is a new monster to both mods and pays as a late arrival (Raised Monster Pay, 100).

**Not built, by the owner:** 6.9's kill bits (they stay: Brutal Doom's Black Metal and Realism difficulties need them); a
miniboss win is not what decides the tier (it is 1.2 Rank of a clean map's 8 to 12).
**Still cancelled inside a fight:** a legendary's effect itself (Gun Bonsai's gun upgrades count since 07:12, below). **Not fought on the rig:**
any of it; the figures are the built code's own numbers read out in the owner's load order.

---

## 12. Resized for more than one miniboss a map (2026-12-21; owner 07:44: "isn't there data in there to do something? this is a math thing, not an emotional one")

Lives, Rank and the meter were sized on 12-19 for one miniboss a map; the count then became one to five and they were not
resized. Worked out over Doom II and 22 of the owner's packs (`tools/econmodel/econmodel.py`: the code's formulas on each
map's real monsters), then played out on the rig (probe `run`: kills a whole map by the player's hand, calls and kills
every miniboss), in the owner's load order, Ultra-Violence.

| What was wrong | Now | Rig, before -> after |
|---|---|---|
| **All of a map's minibosses came in its first sixth.** The meter filled for each at the first one's rate, so the end of a big map had none | Each later one takes (monsters left) / (minibosses left + 1) kills (`bossfight.zs MapPace`) | MAP19 made to hold 5: at 3, 7, 10, 12, 14% of the kills -> 3, 13, 28, 43, 56%. MAP19 as it is (2): 5, 10% -> 5, 31% |
| **A fight's own monsters earned the map more fights.** They stay in `level.total_monsters` (208 -> 228 over five fights), which the count was read from | The count a second in (`mapscan.zs MapMonsters`) | - |
| **Fights decided the tier.** On a five-miniboss map the wins and their lives were 72% of a clean map's Rank (34% on a one-miniboss map), against the owner's "they can't be the sole arbiter" | A map's minibosses share one fight's worth of Rank, won or lost (`rank.zs FightShare`) | 34% on every map (model) |
| **A life crate every win:** 2 lives a map on Doom II, up to 6 on a big one | Life Crates a Map, `rsqmb_win_crates` 1 (0: every win); a Big Boss always leaves one (`tierup.zs`) | five wins: 5 crates -> 1 |
| **A fight filled the 1UP bar**, which is sized from the map's own monsters: MAP01's bar is 5,000 and one run's fight paid about 17,000 | A fight's points go on the total only (`handler.zs OfFight`); Boss Fight Points Fill the Bar, `rs_score_fight_fills` off | MAP01: lives 1 -> 6 before, 1 -> 2 after (the crate) |

The probe kills in one unbroken chain, so its bar pays about 2 lives on MAP19 where the sizing expects 1 of a plain player.
The kills between two minibosses follow the player's style the same way (a full meter is 12 to 25 kills at x1).

**Gold needs nothing:** a fountain pays 1.7 to 2.4 times its own kiosk's average price on every pack.

**Gun levels by the run's length (BUILT 2026-12-21; owner 08:41: "I like the sound of that. make those changes").** Scale
Costs to the Map Set sized a level by the set's health A MAP, so every pack gave the same levels a map; but monsters
reach Red over the RUN, whatever its length. A 6 to 9-map pack reached Red with 49 to 67% of Doom II's gun levels, a 67-map
one with 160%. The scale (`mapscan.zs Rescale`, still `rsqmb_set_scale`, 0.25 to 10) is now
**0.67 x (the set's health / Doom II's) + 0.33 x (the set's minibosses / 35)**: map XP follows the health, fight XP the
fights, two thirds and one third of Doom II's gun XP. Every run gives 86 to 128% of Doom II's levels ("by run" below;
"levels" is the old rule). Minibosses off: the health alone. A set of one or two maps: its health a map, as before.
The cost of it: more levels a map on a short pack (dbp33, 6 maps: about 28 a map against 14; Doom II 5.4; five guns together).

Fixed with it: a gun's level under way kept the price of the moment it was first held, before the scan had written the
set's scale, so a new game's first level cost the last set's price (`WeaponInfo.zsc AddXP` prices it as it stands now).

Read on the rig, in the game against the model: dbp_57 x0.88 / 0.84 (was 3.06), dbp25 x0.33 / 0.33 (0.83), Hellcore
x0.81 / 0.82 (2.21), Akeldama x2.82 / 2.86 (3.64), dbp33 x0.99 / 1.00 (6.27), Doom II x1.00, UAC VPRB Redux (single) x10.00.
Not read: ExMy packs (no doom.wad in this session).

```
per map: lives, the fights' share of Rank on the busiest map, where its last miniboss comes; gun levels a run against Doom II's
pack (biggest set)               maps  MBs | lives old new  | Rank old new | last MB old new | levels by run | gold / kiosk price
UACVPRBRedux.wad                    1    5 |  6.0  2.0     |  72%  34%    |  16%  73%       |    15%    15% | 2.35
dbp33.zip                           6   23 |  4.8  2.0     |  72%  34%    |  16%  73%       |    49%    98% | 2.05
FracturedWorlds_9maps.wad           7   26 |  4.7  2.0     |  72%  34%    |  16%  73%       |    56%   101% | 1.88
TUD_DoubleImpact.wad                9   30 |  4.3  2.0     |  72%  34%    |  16%  73%       |    67%    96% | 1.88
TUD_TheWay_id_DoIt_Episode4.wad     9   22 |  3.4  2.0     |  72%  34%    |  16%  73%       |    62%    96% | 2.02
dbp_57.zip                          9   28 |  4.1  2.0     |  72%  34%    |  16%  73%       |    60%    96% | 1.78
SIGIL_9Maps.wad                     9   14 |  2.6  2.0     |  60%  34%    |  16%  59%       |    53%    86% | 1.87
dbp25_dbd.zip                      12   13 |  2.1  2.0     |  50%  34%    |  16%  44%       |    57%    86% | 1.87
Hellcore2.0_12maps.wad             12   28 |  3.3  2.0     |  72%  34%    |  16%  73%       |    69%   100% | 1.83
DBP_61_v1.zip                      14   29 |  3.1  2.0     |  72%  34%    |  16%  73%       |    69%    98% | 1.84
dbp50.zip                          16   29 |  2.8  2.0     |  72%  34%    |  16%  73%       |    75%   100% | 1.94
AugurZenith_21Maps.wad             22   32 |  2.5  2.0     |  60%  34%    |  16%  59%       |    84%   101% | 1.90
UltimateDoom2_-dv3.2.wad           23   49 |  3.1  2.0     |  72%  34%    |  16%  73%       |    96%   115% | 1.87
Back_to_Saturn_Ch_One_e1a.wad      27   35 |  2.3  2.0     |  60%  34%    |  16%  59%       |    90%   102% | 1.89
doom2.wad                          32   35 |  2.1  2.0     |  50%  34%    |  16%  44%       |   100%   100% | 1.83
Akeldama.wad                       32   44 |  2.4  2.0     |  60%  34%    |  16%  59%       |   103%   112% | 1.84
AlienVendetta.WAD                  32   48 |  2.5  2.0     |  72%  34%    |  16%  73%       |   107%   117% | 1.79
MapsOfChaos_OVERKILL.wad           32   35 |  2.1  2.0     |  50%  34%    |  16%  44%       |    94%   101% | 1.85
TheWay_id_DoIt_DOOM2.wad           33   37 |  2.1  2.0     |  60%  34%    |  16%  59%       |   101%   101% | 1.80
TUD_Deathless.wad                  36   38 |  2.1  2.0     |  50%  34%    |  16%  44%       |   117%   105% | 1.84
TUD_NoEndInSight_.wad              37   46 |  2.2  2.0     |  60%  34%    |  16%  59%       |   110%   111% | 1.73
TUD_2022ADoomOdyssey.wad           50   55 |  2.1  2.0     |  60%  34%    |  16%  59%       |   130%   119% | 1.83
TUD_D30.Full.wad                   67   67 |  2.0  2.0     |  34%  34%    |  16%  16%       |   160%   128% | 1.85
```
Fights' share of Rank and the last miniboss's place are for each pack's busiest map; the last miniboss's place is the
formula at 18.5 kills a meter. Levels: five guns sharing the XP, plus a level a win.
