# Miniboss, Rank and the Kiosk: the economy from code (2026-12-19)

Read-only. Paths are relative to /home/claude/rsq_ubqseries unless they start with BD22/ (= /home/claude/rsq_brutaldoom_reloaded/src/zscript/).
"MB/" = Miniboss/zscript/rsqmb/. Defaults are from Miniboss/CVARINFO.txt unless said otherwise. 35 tics = 1 s.

## 0. The ten findings that matter most

1. **Kiosk rarity odds never climb the way they were designed (bug).** BD22 `rsld/kiosk.zs:82-93` KioskRarity expects the *ladder*
   colour (its comment: 60/30/10 at the first colour, 5/25/70 at Red, tier 10). Miniboss passes `t = bossTier + 1`
   (MB/kiosk.zs:373) where `bossTier` is the 0..4 *type bucket* from `Tier()` (MB/bossfight.zs:823-830, stored at :1352). So t is
   only 1..5 and `k = (t-2)/9` never passes 0.33. Real odds (Common/Uncommon/Rare): world tier 1-4 **60/30/10**; 5-7 **54/29/17**;
   8-10 (Red) **48/29/23**; 11+ **42/28/30**. The designed Red odds (5/25/70) are never reached. Fix: pass the world tier (or the
   Boss's ladder colour) to `roll.gun` / `roll.kiosk`, not `b.tier + 1`.
2. **At the Rank ceiling a Boss win does not raise the tier, and a loss rarely lowers it.** With Rank Ceiling on (default),
   `RankStepTier` (MB/rank.zs:203-218) clamps the win's +6 Rank to the ceiling, so the "ENEMIES TIER UP!" step does nothing for anyone
   already at the map's top. Kills alone give 16 Rank a map (rank.zs:99) while the ceiling rises only 56/(n-2) points a map (2 a map
   on a 30-map set). **Any competent player sits on the ceiling from map 1 or 2 onward, so the world tier is set by the map number, not
   by play.** A loss is -3 Rank, which crosses a colour edge only if Rank was within 3 points of it.
3. **Map 1's ceiling is Blue, not Green.** `CEIL_START = 3` (rank.zs:232) and the ladder counts 1 Common, 2 Green, 3 Blue.
   `RankCeil = 3*8 - 1.01 = 22.99` -> TierOfRank = 3 (Blue). README, CVARINFO comment and the brief all say "Green".
4. **Gold is not the constraint; purchase slots are.** A Boss pays 5 gold a bit x (its 20-bit fountain + 25% of
   `round(SpawnHealth x 3 / 10)` share bits) x Rank's multiplier (1 + Rank/100). That is ~170 gold for a 200-HP Boss type but
   ~800 for a 1,888-HP Yellow Baron and **~3,300-6,000 for a Black EX Boss** on Red maps. A Big Boss pays 900 (fountain) plus
   0.375 x its EX spawn health (2,700-32,767) -> **~2,000-13,000 gold** x Rank multiplier, for a kiosk where you may buy **one**
   900-gold Epic. Only one purchase a kiosk (one kiosk a map), so gold piles up with nothing to spend it on but REPAIR.
5. **Boss fights do not get shorter as the player gets stronger.** A Boss life = 20 s of the player's own measured DPS (MB/bigfix.zs
   BossLifeHP; Big Boss 60 s), measured *after* Miniboss's +10%/colour, the legendary colour bonus, crits and legendary effects.
   Every power gain (the +90% at Red, an Epic's +54%) is cancelled inside Boss fights by construction; it only matters on the map
   and where the floor (the Boss's own spawn health) is higher than 20 s of DPS (big EX types).
6. **The player-level rewards are off by default.** Boss win +1, Big Boss +2 and the kiosk helmet all need RSQ Gun Bonsai VR's
   Expanded Gun Bonsai, and `rsq_gb_expanded = 0` (GunBonsaiOffhandVR/cvarinfo.txt:100). At defaults a win gives no player level and
   the helmet never shows.
7. **Ignore Spawn Restrictions defaults ON** (CVARINFO.txt:19), so Too Early (60 s), Low Health (<40), Near Exit, Too Busy (>3 after
   you) and No Room never hold a Boss. Only Map Limit (1 a map), Cooldown (90 s from the last one's bind), the 20 s relax, the
   director's hold (<= 6 s) and "No Monsters" remain. README contradicts itself (README.md:96 "default Off", :162 "On"), and the code
   comment at bossfight.zs:755 says "off".
8. **One Boss a map, one Big Boss every four maps, deterministically.** The meter (1,000) fills in ~15-25 kills with Score + Gun
   Bonsai VR loaded; after the map's Boss nothing fills it on that map (bossfight.zs:216). So a 30-map WAD has ~30 Boss fights and
   ~7 Big Bosses, regardless of map size (very small maps may not fill it; the remainder carries to the next map).
9. **LUCKY is a strange trade.** It spends a Score life (worth >= 10,000 Score points and +6 Rank when earned) to move one offer up a
   rarity, and the price follows the rarity (kiosk.zs:1831): Uncommon 250 -> Rare 500. You pay a life *and* twice the gold. Boss
   kiosks cap it at Rare (kiosk.zs:261, :1802).
10. **Docs are stale about gold.** design/KIOSK.md's "balance aim" (a cycle ~250-280 gold, Epic ~3.5 Boss cycles) was measured when
    every kill dropped gold. Since 2026-11-22/25 only Bosses, Big Bosses and LegenDoom-legendary champions drop gold
    (VisualRewards killrewards.zs:223-233), and the Boss's own share now scales with its type's spawn health.

---

## 1. The Boss meter (MB/bossfight.zs)

Meter: 0-1000 on the player (`RSQMB_Meter.fill`), rides saves and map changes. x Meter Speed (`rsqmb_bf_speed` 1, clamp 0-8,
bossfight.zs:218). Fill is refused (bossfight.zs:208-217) while: the meter is already full; a fight is landing or on (`BfBusy`); Bosses
are off; the director's relax runs (20 s after any Boss or Big Boss fight ends, rank.zs:425-429, `rsqmb_dir_relax` 20); the map is
RSQCLASS (the tutorial); or this map's Boss has already come (`MapBossDone`, cap 1).

| Source | Points | Code |
|---|---|---|
| A kill (counting monster, not a fight's own) with RSQ Score as a source | 4 | bossfight.zs:292 |
| A kill without Score as a source | 10 + SpawnHealth/50, at most 30 (imp 11.2, zombie 10.4, 1000-HP baron 30) | :292 |
| Kill chain (kills within 105 tics = 3 s) | +6 per step past the first, at most +30 (5th kill on) | :102, :288, :293 |
| RSQ Score style (the kill's total minus its base, every bonus row) | style x 0.25 (`rsqmb_bf_style`), at most 120 a kill | :337-353 |
| Gun Bonsai XP on the **main hand's** gun | XP gained x 0.2 (`rsqmb_bf_xp`), sampled every 8 tics, at most 40 a sample | :356-358, :403-415 |
| Moving (>= 96 units, 3 m, in 2 s) | 2 per 2 s (60 a minute) | :360-365 |

"Meter Fills From" (`rsqmb_bf_from` 2 Both): kills, chains and movement always count; Score style and GB XP each only when its mod
answers; one chosen but absent falls back to the other (FillSources :257-270).

What a kill is worth in practice (Both, default): Gun Bonsai XP is damage dealt x `bonsai_damage_to_xp_factor` (1.0) x
(log10(spawnHP) - 1) for monsters over 100 HP (/tmp/gb106/ca.ancilla.bonsai/PerPlayerStats.zsc:295-309). That damage is *after*
Miniboss's colour multiplier, so XP and meter fill grow with the tier. Examples (meter points, before chains):

| Kill | Kill | Style (guess 40-120 style pts) | GB XP x0.2 | Total |
|---|---|---|---|---|
| Common imp (60 HP) at Common | 4 | 10-30 | 12 | ~26-46 |
| Red imp (200 HP) at Red (x1.9 dmg -> overkill clipped, XP = 200 x 1.3) | 4 | 10-30 | 52 | ~66-86 |
| Yellow baron (1,888 HP) | 4 | 10-30 | 1,888 x 2.28 x 0.2 = 860, cut by the 40-a-sample cap over the kill's samples | ~100-250 |

A chain adds 6-30. So with Score and Gun Bonsai VR the meter fills in **roughly 12-25 kills** (2-4 minutes at a normal VR pace of
6-10 kills a minute). Without either mod: ~15-25 points a kill -> 45-65 kills; movement alone takes ~17 minutes. (Style values per
kill are Score's: see the Score agent's report for real numbers; Score's style is a set of x-base multipliers, bonuses.zs.)
Note: XP from the off-hand gun never fills the meter (GbStep reads `ReadyWeapon`), so a dual-wielder fills it more slowly.

**Once full**: it comes by itself after `rsqmb_bf_auto` 60 s (each tic counts twice while the director's intensity < 0.15,
rank.zs:578-584), or at once from the Start Fight card (Use while the gold card shows; the card skips every guardrail but No
Monsters / No Room, bossfight.zs:733-738). The director holds an auto fight up to 6 s while intensity >= 0.7 ("Boss: Get Ready",
rank.zs:563-573). Never a card call.

**Guardrails** (Guard, bossfight.zs:762-782): No Monsters; Too Early (`rsqmb_bf_first` 60 s); Map Limit (`rsqmb_bf_cap1` 1); Cooldown
(90 s since the last fight's bind/end); Low Health (<40); Near Exit (768 units); Too Busy (>3 awake monsters after you within 1536).
With Ignore Spawn Restrictions ON (the default), only No Monsters, Map Limit and Cooldown hold it.

**Fights per map**: exactly 1 Boss (cap) once the meter fills; the meter's leftover carries to the next map only if it did not fill.
After the fight the meter is set to 0 (bossfight.zs:1376). The Big Boss is never held by Map Limit, only by Cooldown (90 s), so the
map on which the 4th Boss fight happens also gets the Big Boss ~90 s later (60 s auto after the bar fills, or at once by the card,
but not before the 90 s cooldown).

---

## 2. The fight

### Who comes (bossfight.zs:823-900, fight.zs:440-480, arrival2.zs:168-173)
- **Colours: world tier only.** Boss at world + 2, thralls at world + 1 (fight.zs:461-462), cap White (13). At Boss colour >= 12
  (Black; so world tier >= 10, Red) the Boss is swapped for RSQ Monsters' EX form (fight.zs:476): Black/White EX bosses with
  2,700-32,767 spawn HP (e.g. RS_BlackImpEX 8,600; RS_BlackHKEX 11,000; RS_BlackFatsoEX 18,000; RS_WhiteCybieEX 32,767).
- **Type bucket** `Tier()` = (min(13, world+2) - 1) / 3: world 1 -> 0; 2-4 -> 1; 5-7 -> 2; 8-10 -> 3; 11+ -> 4. It picks how strong a
  type off the map's roster, sets the thrall count and (wrongly, see 0.1) the kiosk odds. With Rank on the type pick is
  re-centred by Rank: centre 0.3 + 0.65 x Rank/100, +-0.5 spread (bossfight.zs:850-855). With RSQ Monsters the "mix" picks up to 3
  families (variety.zs).
- **Thralls** (Around You, default): 3 + round(3 x bucket/4) -> 3, 4, 5, 5, 6 for buckets 0-4 (arrival2.zs:172). Classic arrival:
  random 3-5 (+1 floor at bucket 3+). Each thrall: health x (3 + 1 x Rank/100) (Boss Thrall Health Double; Normal halves it, never
  under x1) (bigfix.zs:178-187), made legendary with LegenDoom (`rsqmb_legend_thralls`), a Boosted Legendary Champion. Thralls drop
  no gun, no gold, no health bits (armour only) and never fill the meter. They do still give Rank kill shares.
- **The Boss**: 1.25x size, x1.25 speed, MISSILEEVENMORE (bossfight.zs:1155, :1672-1675); invulnerable 1.5 s on landing.

### Its health and lives
- Lives: `rsqmb_lives` 3 + 1 each for a DarkRed / Undying thrall power (at most +2) (handler.zs:248, :340-345). Up to 5.
- Each life = max(the players' DPS x 20 s, the Boss's health at bind) (bigfix.zs:157-187 BossLifeHP / BossBind; refilled each
  life, boss.zs:315). DPS = damage dealt over the last 180 s of *fighting* time (2-s gaps), one victim's worth a tic, with the Boss's
  own ward (thrall cut, CRITICAL!, toughness) divided back out (bigfix.zs:41-125). Under 10 s measured: the Boss's own health.
- Damage taken: x (1 - 0.8 x living thralls / thralls it came with) -> 20% with all up, 100% with none (fight.zs:6-10, items.zs:54);
  / toughness (+0.5 per inherited power other than the token colours, Black, life powers; max x2); x2 in CRITICAL! (Big Boss x3);
  x1.5 when a Charger is stunned. Inherited powers capped at 5 (`rsqmb_inherit_cap`) and lost when the thrall that gave them dies.
- A life lost: 5 s invulnerable (Big Boss 2 s), 6 ammo bits ("burst.ammo"), the Boss +15% speed a life, 2 of its dead thralls back
  (`rsqmb_thrall_wave_n`).
- WEAK! wind-up every 20 s at Rank 0 to 10 s at Rank 100, x(1 - 0.15 x (life-1)), min 0.3 N; two 40-HP points (Big Boss 3 x 60) in
  3 s; break both: CRITICAL! 3 s at x2 (Big Boss 4 s at x3). Missed: the attack, 15 x (1 + 0.06 x (world-1)) x (1 + 0.25 x (life-1))
  a hit (Big Boss x1.5): 15 at Common, 23 at Red, 35 at Red on the 3rd life.
- Finisher (melee on a staggered thrall or a Boss in CRITICAL!): +25 health, +15 armour, 250 Score (a Boss x2) and a 1-2 s slow.
- Big Boss: alone, each life max(DPS x 60 s, spawn health / 2); 3 lives; guard while its summons live (<= 20 s); each weak point
  broken drops 10 health + 10 armour bits, a full CRITICAL! 40 + 25.

Rough fight length: 3 lives x 20 s of focused damage + thrall time (Boss at 20%-100%) + 3 x 5 s invulnerable -> **~1.5-3 minutes**
for a Boss; Big Boss ~3 x 60 s + guards -> **~3-5 minutes**. Where the Boss's own spawn health is higher than 20 s of DPS (EX
types on Red maps) the floor wins and the fight runs longer (an 8,600-HP Black Imp EX per life at a measured 150 DPS: ~57 s a life).

### What a win pays (handler.zs:479-509 BossDied, tierup.zs:67-140 TierUpOnKill)
| Reward | Amount | Notes |
|---|---|---|
| Score | Score's "Boss" row: **3 x the kill's base** (Score handler.zs:912), not the 1,500 Miniboss sends (that is only used with no recorded kill) | README says "1500": wrong |
| Score life crate | +1 Score life (Score lifecrate.zs:180), which also reports "rank.life" earned: **+6 Rank** | on the death spot |
| Kiosk | see 5 | in place of BD22 VR's own legendary drop |
| Gold | the Boss's bits: see 4 | |
| Big Boss bar | +25% (bigboss.zs:42) | a Big Boss win adds nothing |
| World tier | +1 colour via Rank +6 (RANK_BOSS_UP, rank.zs:234), clamped to the map's ceiling | no-op at the ceiling (0.2) |
| Rank | +6 for the win, +4 if unhurt during the fight (RANK_CLEAN) | +6 more from the crate |
| Player levels | +1 (Big Boss +2) to every player via GBOVR's "player.levels.add" (tierup.zs:189-210) | only with Expanded on (default OFF) |
| Fight Kill Rewards, finishers, the ammo bursts | VisualRewards / this mod | health, armour, ammo during the fight |

Total Rank from a clean Boss win: 6 + 4 + 6 (crate) = **+16**, all clamped by the ceiling.

### What a loss costs (tierup.zs:240-335)
A loss = a Score life spent while the fight is on (a failed DOWN or a non-monster killing blow), or leaving the map mid-fight. Cost:
the Score life itself, Score's "rank.life" lost **-3 Rank**, the Boss loss **-3 Rank** (RANK_BOSS_DOWN), usually DOWN's -1.5 first ->
about **-6 to -7.5 Rank**; no kiosk, no gold (the Boss is removed, not killed), no crate, no player level. The world tier drops a colour
only if Rank falls under its colour's edge minus 1. The Big Boss bar still gets +25%, and the lost fight still used the map's one
Boss (bfCount was counted at the bind, bossfight.zs:1371): design/DOWN_LIVES_MINIBOSS_TIERS.md's "the meter can fill again" is stale.
Dying with no Score life: reload, nothing counted (a free retry).

---

## 3. Rank (MB/rank.zs)

Rank 0-100 (server cvar `rsqmb_rank`), 8 points a colour (TierOfRank = 1 + floor(Rank/8)); the world tier follows once Rank is 1 point
past a colour edge (RANK_HYS), never during a fight (rank.zs:497-512).

| Up | Amount | Code |
|---|---|---|
| A kill | 16 / level.total_monsters, x(1 + min(chain-1, 6)/6) (x2 at a 7-kill chain): **16-32 a full clear** | :385-394 (RANK_KILL 0.05 and RANK_CHAIN 0.03 are dead constants) |
| 10 s in combat unhurt (a monster after you within 1536) | +0.3, at most **4 a map** | :476-489 |
| Boss won | +6 (not scaled by Rank Speed) | :234, :370-381 |
| Boss won unhurt | +4 | :68, :420-424 |
| Score life earned (milestone or Boss crate) | +6 (`rsqmb_rank_life_won`) | :337-342 |
| REVIVE / first REVENGE of a DOWN | +1.5 / +2 | :75-76, :352-363 |

| Down | Amount | Code |
|---|---|---|
| Heavy damage: 50% of max health within 3 s | -0.5, at most once per 10 s | :69-72, :400-419 |
| DOWN | -1.5 | :73, :465 |
| Death (counts only without a reload) | -3 | :74 |
| Score life lost (not LUCKY's) | -3 (`rsqmb_rank_life_lost`) | :337-342 |
| Boss lost | -3 | :235 |

Rank Speed (1) scales only kills, calm, damage, DOWN, comebacks, death (RankAdd :343-349); Boss steps and Score lives are flat.

**The ceiling** (on by default): CeilTier(map i of n) = 3 + round(7 x i/(n-2)), clamped 3..10 (rank.zs:301-306); Rank from play is
held at or under CeilTier x 8 - 1.01 and at or over max(0, (CeilTier - 9) x 8) (the floor is 0 or 8: effectively no floor); a new map
lifts Rank to the floor once. The map index comes from the WAD's own NextMap chain (mapchain.zs), else name rules. Sets of 1-2 maps:
no ceiling.

| 30-map set (MAP01-30) | Ceiling | Max Rank | Player dmg (power.zs) | Gold/Score x (Score RankMult) |
|---|---|---|---|---|
| maps 1-2 | Blue (3) | 22.99 | x1.2 | x1.22 |
| 3-6 | Purple (4) | 30.99 | x1.3 | x1.30 |
| 7-10 | Cyan (5) | 38.99 | x1.4 | x1.38 |
| 11-14 | Brown (6) | 46.99 | x1.5 | x1.46 |
| 15-18 | Yellow (7) | 54.99 | x1.6 | x1.54 |
| 19-22 | FireBlu (8) | 62.99 | x1.7 | x1.62 |
| 23-26 | Gray (9) | 70.99 | x1.8 | x1.70 |
| 27-30 | Red (10) | 78.99 | x1.9 | x1.78 |

A 9-map episode: Blue, Purple, Cyan, Brown, Yellow, FireBlu, Gray, Red, Red.

**How fast a good player climbs**: a cleared map is 16-32 (kills) + 4 (calm) + 16 (clean Boss win with its crate) + 6 per Score life
earned = **~35-55 points a map** against a ceiling that rises 2 points a map (30-map set) or 8 (9-map set). A good player hits the
ceiling partway through map 1 and stays pinned; only a run of losses pulls him under. The ceiling, not play, sets the world tier.
Note the positive loop: Rank multiplies Score points (Score handler.zs:776-802, x1 to x2) -> faster Score lives -> +6 Rank each.

---

## 4. Gold (where Miniboss feeds it)

Sources (VisualRewards pk3/zscript/rsqvr/killrewards.zs; cvars pk3/CVARINFO.txt:104-111), only Special Kills (`rsqvr_gold_from` 0):

- Bits a kill: num = round(SpawnHealth x mult / 10) (Standard), mult = 3 for a Boss/Big Boss (`rsqgb_kr_boss`), every bit drops for a
  boss (killrewards.zs:288-300, :460). Each bit is gold with 25% chance (`rsqvr_gold_share`), 5 gold each (`rsqvr_gold_value`).
  Over 100 actors the bits carry "worth", so the total is kept (:489-560).
- Fountain on top (:1144-1153): Boss 20 bits, Big Boss 180, LegenDoom-legendary champion 6. Thralls: 0 gold.
- Banked by Score with x(1 + (rs_score_rank_top-1) x Rank/100) = x(1 + Rank/100) per pickup, and +10% per Prospector perk
  level (Score gold.zs:52-58). Gold bits vanish after 20 s (`rsqvr_gold_life`); never lost on death.
- Economy off (`rsq_ld_economy` 0 in BD22 VR): no gold and no kiosk.

**Gold per kill, before the Rank multiplier** (SpawnHealth = the type's own, not its Boss-life health):

| Killed | Formula | Gold |
|---|---|---|
| Boss | 5 x (20 + 0.25 x round(0.3 x HP)) | HP 186 (Red zombie) 170; 200 (Red imp) 175; 720 (Yellow caco) 370; 1,888 (Yellow baron) 805; 8,600 (Black Imp EX) 3,325; 18,000 (Black Fatso EX) 6,850 |
| Big Boss | 5 x (180 + 0.25 x round(0.3 x HP)) | 2,700 (Black Arch EX) 1,915; 8,600 4,125; 12,500 5,590; 32,767 13,190 |
| Legendary champion | 5 x (6 + 0.125 x HP/10) (50% bit chance) | 200 HP ~42; 1,000 HP ~92 |

Bosses below Red maps are standard Colorful Hell colours (a few hundred HP at most for small families, up to ~2,000 for barons), so
**a Boss pays ~150-800 gold x 1.2-1.7**; on Red maps the Boss is Black EX and pays **~3,000-7,000 x 1.78**. Big Bosses pay
**~2,000-13,000 x Rank multiplier**. Legendary champions (LegenDoom picks a few a map) add tens of gold each.

**How many Bosses to afford each rarity** (one purchase a kiosk anyway):

| Rarity | Price | Early maps (Boss ~200-300 gold after x1.2-1.3) | Mid maps (~400-900) | Red maps (EX Boss 5,000+) |
|---|---|---|---|---|
| Common | 150 | 1 | 1 | 1 |
| Uncommon | 250 | 1 | 1 | 1 |
| Rare | 500 | 2-3 | 1 | 1 |
| Epic | 900 | only at a Big Boss kiosk, whose own gold is >= 900 x Rank mult + its share | same | same |

Sinks: kiosk purchases (<= 1 a Boss kiosk, max 500 because Boss offers stop at Rare; <= 1 a Big Boss kiosk at 900) and REPAIR
(1 gold a missing condition point, min 10). Over a 4-map cycle mid-WAD: income ~1,500-3,500 (Bosses) + 2,000-6,000 (Big Boss) +
champions; the most you can spend is 4 x 500 + 900 = 2,900 plus repairs. **Gold accumulates.** The helmet (a free player level) also
uses the kiosk's purchase and costs 0.

---

## 5. The kiosk (MB/kiosk.zs; BD22/rsld/kiosk.zs)

- Drops on a Boss or Big Boss win beside the life crate, in place of BD22 VR's own legendary drop ("kiosk.take"). Needs BD22 VR's
  kiosk service "ready" (LD mode on and `rsq_ld_economy` on), RSQ Score's bank, and `rsqmb_kiosk` on (tierup.zs:165-187). Otherwise the
  Boss drops its legendary as before (BD22's TierRarity at the 0..4 tier +1: 50/30/15/5 weighted up by 0.5 x r x (tier-1)).
- Opens when you stand still 2 s within 3 m; shut while a fight lands or runs. Safe zone 3 m (nothing hurts you) outside fights.
  Folds away 0.75 m past the range; with "Kiosk Leaves After A Purchase" (on) it goes 2 s after the purchase (kiosk.zs:1749), so
  REPAIR must come **before** the purchase (README says REPAIR is "not limited").
- **Offers**: Boss kiosk 3 (`rsqmb_kiosk_choices` 3, BOSS_OFFERS :193), Big Boss 5 (BIG_OFFERS :194), each on a different gun the
  buyer carries (GunsRoll :528-585, BD22 "roll.gun"); a Boss kiosk with fewer guns shows fewer offers, a Big Boss's repeats a gun with a
  different effect. Plus the helmet (free +1 player level) on a Boss kiosk with Expanded Gun Bonsai on (:140-144, :413-416).
- **Rarity**: Boss: KioskRarity(t) Common..Rare (BD22 kiosk.zs:85-93), t = bucket + 1 (see 0.1 for the real odds); an effect missing at
  that rarity on the slot falls to the nearest rarity below, then above, never past Rare (:151-157). Big Boss: every offer Epic
  ("roll.gun.epic").
- **Prices** (kiosk.zs:354-363): Common 150, Uncommon 250, Rare 500, Epic 900 (cvars 0-2000/3000/5000/8000).
- **One purchase a kiosk** (gun or helmet): the others grey out, "ONE WEAPON PER KIOSK" (:1697-1705). A gun you no longer carry is
  refused before gold is taken. With BD22 VR 3.0.6.2 (split by hand) a purchase replaces that hand's legendary on that gun.
- **LUCKY** (:1788-1848): alt fire on an offer (or LUCKY then trigger), once a kiosk, not after a purchase; spends 1 Score life
  ("life.spend", no Rank lost, not counted as a lost fight: tierup.zs:258-264); raises the offer one rarity (BD22 "raise": the same
  effect if it rolls at the new rarity, else a new one) and **its price follows** (:1831). A Boss kiosk stops at Rare (LuckyTop 2);
  a Big Boss's offers are already Epic (no LUCKY).
- **REPAIR** (:342-352, :1850-1873): with RSQ Gun Cards' Weapon Condition on and a gun worn: every carried gun back to 100 for
  ceil(missing points x 1) gold, at least 10.
- **Economy switch**: BD22 VR's `rsq_ld_economy` off -> "ready" 0 -> no kiosk, and VisualRewards drops no gold at all
  (killrewards.zs:284-287, :1146).

Expected best offer of a Boss kiosk (3 offers, independent) with the real odds: P(at least one Rare) = 27% (world 1-4), 42% (5-7),
55% (8-10). The designed Red odds would have given 97%.

---

## 6. The Big Boss (MB/bigboss.zs, bigfix.zs)

- Bar +25% (EX_STEP 250) per Boss fight, won **or lost** (bigboss.zs:52-68, tierup.zs:328). Full: due; called like a Boss (card) or by
  itself 60 s later; never held by the map limit; ahead of a full Boss meter. The bar empties at the bind. A Big Boss won or lost adds
  nothing. So: **one Big Boss per 4 Boss fights** (~every 4 maps).
- The monster: an EX class at Black/White from RSQ Monsters (names ending in EX with class.tier >= 12) or an RSQBIGBS lump entry,
  same family as the map's roster first; without RSQ Monsters the map's strongest type.
- Fight: alone; each life max(DPS x 60 s, spawn HP / 2), 3 lives, 2 s act change; 3 weak points of 60 HP; CRITICAL! x3 for 4 s; guard
  while its summons (2, +1 a life, max 6 alive) live, at most 20 s; weak points and CRITICAL! drop health/armour bits.
- Win: as a Boss win (tier step, Score life crate, Score row, +2 player levels with Expanded) plus a kiosk of **five Epic offers, one
  purchase, no LUCKY**, and the Big Boss gold (180-bit fountain = 900 gold, plus the share).

---

## 7. Player power as Miniboss applies and reports it (MB/power.zs)

- `RSQMB_Power.ModifyDamage` on every hit a player deals: x(1 + 0.10 x (world tier - 1)), the tier clamped to 10 -> **x1.9 at Red**
  (Abyss/Black/White give no more). `rsqmb_power_step` 0-0.5 (menu 0-0.3).
- Comeback: x1.5 for 10 s after a REVENGE or a REVIVE (RSQ SlowMo's DOWN), multiplied on top. The countdown runs in tics (survives map
  change correctly since 2026-12-12).
- Reported through RSQMB_Service "power" (total x1000), "power.colour", "power.comeback" (service.zs:127-134) for Score's DMG readout.
  Miniboss does **not** include BD22 VR's legendary colour bonus (BD22/rsld/ld_scale.zs: +3%/colour x rarity factor 1/1.25/1.5/2 ->
  +27/34/40/54% at Red); the two multiply (x1.9 x 1.54 = x2.93 with an Epic at Red).
- Miniboss power for the monsters: colour (world + 2 / + 1), thrall health x3-x4 by Rank, the Boss's DPS-sized lives, x1.25 speed, up
  to +2 lives and x2 toughness from thrall powers, Black's x1.5 damage (max x2 outMult), wind-ups 20 s -> 10 s by Rank, big attack
  +6%/tier, +25%/life.

---

## 8. How Miniboss connects to the other systems

| Resource | Miniboss feeds | Miniboss drains |
|---|---|---|
| Score points | Boss row (3x the kill's base), finishers 250 (Boss 500), VR finisher 100 | - |
| Score lives | life crate per win (+1) | a lost fight (the life spent); LUCKY (1) |
| Rank | +6/+4 win, +6 per life earned (Score), kills, calm | -3 loss, -3 life lost, -1.5 DOWN, heavy damage |
| World tier | written from Rank (also by RSQ Monsters' slider) | - |
| Gold | Boss / Big Boss bits & fountains (VisualRewards), x Rank via Score | kiosk prices, REPAIR |
| Legendaries | kiosk (1 a kiosk) instead of BD22's own drop | - |
| Player levels (GBOVR) | +1 / +2 a win, the helmet (Expanded only) | - |
| Health / armour / ammo | finishers +25/+15 (x2 Boss), Big Boss weak-point bits, 6 ammo bits a Boss life, Fight Kill Rewards | the big attacks, chargers |
| Weapon condition | REPAIR at the kiosk | - |
| Gun Bonsai XP | (thralls and the Boss give XP as any monster; the Boss's DPS-sized life means a lot of damage -> a lot of XP) | - |
| Meter | Score style, GB XP, kills, movement | reset by the fight |

Note on XP: the Boss's health per life is ~20 s of the player's DPS, and Gun Bonsai pays XP per damage x log10(spawnHP)-1. A Boss fight
is therefore a large, fixed-length XP fountain (~60+ s of full DPS on one target, plus thralls with x3-4 health) independent of tier.

---

## 9. Broken, unbalanced or contradictory

| # | What | Where | Severity |
|---|---|---|---|
| 1 | Kiosk rarity odds read the 0..4 bucket + 1, not the ladder colour: Red reaches 48/29/23, not 5/25/70 | MB/kiosk.zs:373, MB/bossfight.zs:823-830 vs BD22/rsld/kiosk.zs:82-93 | bug |
| 2 | Boss win's tier step is a no-op at the ceiling (where good players always are); "ENEMIES TIER UP!" rarely shows | rank.zs:203-218 | design hole |
| 3 | Map 1's ceiling is Blue (3), docs say Green | rank.zs:232; README Tiers / Rank rows; CVARINFO comment | doc/code mismatch |
| 4 | Ignore Spawn Restrictions: CVARINFO true, README "More" table "default Off", code comment "off" | CVARINFO.txt:19; README.md:96 vs :162; bossfight.zs:755 | contradiction; Low Health / Too Early never hold a fight at defaults |
| 5 | Player-level rewards and the helmet need Expanded Gun Bonsai, off by default | GunBonsaiOffhandVR/cvarinfo.txt:100 | the advertised win reward is absent at defaults |
| 6 | Boss gold scales with the Boss type's spawn health (share bits x3 boss mult): 170 to 6,850 gold a Boss; EX Bosses on Red maps flood the bank | VR killrewards.zs:288-300 | unbalanced |
| 7 | Big Boss gold (>= 900 fountain plus 0.375 x 2,700-32,767) always pays its own Epic several times; only one purchase allowed | VR CVARINFO:110, kiosk.zs:1697 | unbalanced: gold surplus |
| 8 | Boss/Big Boss life sized from the player's DPS cancels every damage upgrade inside fights | bigfix.zs:157-187 | design consequence; makes power gains feel absent in fights |
| 9 | LUCKY raises the price with the rarity: a Score life plus double the gold | kiosk.zs:1831 | questionable value |
| 10 | Kiosk leaves 2 s after a purchase: REPAIR only before buying; README says REPAIR is "not limited" | kiosk.zs:1749; README Limits | doc mismatch |
| 11 | README "Score's Miniboss Called row (1500)": Score pays 3x the kill's base instead | Score handler.zs:912 | doc mismatch |
| 12 | design/KIOSK.md balance (250-280 gold a cycle, Epic ~3.5 Boss cycles) predates Special-Kills-only gold | design/KIOSK.md:68-93 | stale doc |
| 13 | DOWN_LIVES doc: after a loss "the meter can fill again": the lost fight used the map's one Boss | bossfight.zs:1371; design/DOWN_LIVES_MINIBOSS_TIERS.md:59 | stale doc |
| 14 | Meter's GB XP fill reads only the main hand's gun | bossfight.zs:403-415 | dual-wield fills slower |
| 15 | Miniboss lets the world tier climb to 13 (TierUpNow, Rank off or ceiling off) but RSQ Monsters (WORLD_TOP 10), player power and the legendary bonus all clamp at 10 | tierup.zs:128; Monsters RS_BDTier.zs:749; power.zs ColourMult | inconsistent; only with the ceiling off |
| 16 | Big Boss pool keyed on `level.levelnum + 1` (the same bug fixed elsewhere on 12-12: 0 on custom-named maps) | bigboss.zs:144-145 | minor (pool rebuilt rarely) |
| 17 | RANK_KILL and RANK_CHAIN constants unused since the per-map share | rank.zs:56-58 | dead code |
| 18 | Rank multiplies Score -> more Score lives -> +6 Rank each: a positive loop that pins players to the ceiling | Score handler.zs:776-802; rank.zs:337 | balance note |

---

## 10. Changes rooted in the code (suggestions, not made)

1. **Fix the kiosk tier**: pass the world tier (or the Boss's ladder colour, world + 2 clamped to 10) to "roll.gun"/"roll.kiosk"
   (kiosk.zs:373 and GunsRoll's `rt`), so odds climb 60/30/10 -> 5/25/70 by Red as BD22's comment intends. Keep `b.tier` for the type pick.
2. **Make Boss gold flat or tier-based, not spawn-HP-based**: e.g. Gold From for a Boss = fountain only (skip the share for
   gkind 2/4), and set the fountain by world tier: Boss 40 + 8 x (world-1) bits (200-560 gold), Big Boss 180 bits (900) + 20 x
   (world-1). Then gold income is ~300-600 a map, which meets 150-900 prices at the intended pace.
3. **Or keep the gold and add sinks**: allow a second purchase per kiosk at 2x price, sell LUCKY for gold (e.g. 300) instead of a
   Score life, or let a Big Boss kiosk sell two Epics.
4. **Make the Boss win's tier step real**: let a Boss win raise the ceiling for the rest of the map by one colour (or lift Rank past the
   ceiling by RANK_BOSS_UP), so beating a Boss is what tiers the world up, as the README promises; or drop the "ENEMIES TIER UP!" claim.
5. **Lower kill Rank to fit the ceiling's pace**: RANK_MAP_KILLS 16 vs a ceiling rising 2 points a map (30 maps) means Rank is decided
   by the map index. Either scale RANK_MAP_KILLS by 56/(n-2) so a perfect map reaches its ceiling just at the end, or drop Rank-from-play
   inside the window and say so.
6. **Let player power show in Boss fights**: size Boss lives from a *reference* DPS for the tier (e.g. the measured DPS divided by
   the player's own multiplier `RSQMB_Power.Mult()` and the legendary colour bonus), so upgrades shorten fights; or cap the floor of an EX
   Boss's life (EX spawn x 0.5, as the Big Boss already does).
7. **Turn the player-level rewards on or say they are off**: either default `rsq_gb_expanded` 1 or remove "+1 player level" from the
   F1 guide and README "Win" rows.
8. **LUCKY keeps the old price** (do not re-price after the raise), so the Score life is the whole cost.
9. **Docs**: Blue ceiling on map 1; Ignore Spawn Restrictions default On; the Boss row is 3x base; REPAIR before buying; KIOSK.md's
   balance table replaced with Special-Kills-only numbers.
