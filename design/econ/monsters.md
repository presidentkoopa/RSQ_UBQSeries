# MONSTERS AND TIERS: what the code does, with numbers (2026-12-19)

Read-only research. Paths are relative to `/home/claude/rsq_ubqseries` unless named otherwise. "Kit" = the in-place
tier kit (`RS_BDKit`) that Brutal Doom 22, XMVE, Project Babel and plain Doom monsters wear; "CH" = Colorful Hell's
own classes (one class per color). 35 tics = 1 s. All per-kill/per-map figures are computed from the code's formulas
(script: `/tmp/econ_mon/calc.py`); nothing here was run in the engine.

---------------------------------------------------------------------------------------------------------------------
## 0. Short version

* The world tier (`rsq_mon_worldtier`) is **hard-capped at Red (10)** for map monsters
  (`Monsters/zscript/monsters/RS_BDTier.zs:749` WORLD_TOP, `RS_Retier.zs:1093`). Abyss, Black and White only appear
  through RSQ Miniboss fights (thralls = world+1, Boss = world+2, `Miniboss/zscript/rsqmb/fight.zs:455-462`), Big
  Boss EX steps, or debug.
* Rank's per-map ceiling (`Miniboss/zscript/rsqmb/rank.zs:232-316`) starts at **CEIL_START = 3 = Blue** (not Green;
  the code comment at rank.zs:237 says "3, Green", which is wrong on the strength ladder) and reaches Red on the
  second-to-last map. For Doom 2 by map name (n = 30): MAP01-02 Blue, MAP03-06 Purple, MAP07-10 Cyan, MAP11-14
  Brown, ... Red by MAP29.
* Kit health climbs **linearly to x2.5 at Red** (Cacodemon x2.08). Damage x1.83 at Red. Everything a kill pays that
  is keyed to spawn health (Score base, Visual Rewards bits, Gun Bonsai XP, Score's life threshold) rises with it.
* **Everything that pays per kill pays ~2.5-3.5x more at Red than at Common** (Score 3.5x with the Red row, XP ~3x,
  bits 2.5x). Rank per kill does not change. Gold is unaffected except through legendary-champion health.
* Biggest economy findings (detail in section 9): Visual Rewards' health bits hand out ~16% of every monster's spawn
  health back as player health (a Red Baron ~480 HP of health bits expected); Gun Bonsai XP x 0.2 fills the Boss
  meter so fast that one Common Baron is half a meter; Gray and FireBlu are effectively harder than Red;
  Purple/FireBlu double projectile damage, so Purple (tier 4) hits harder than Yellow (tier 7).

---------------------------------------------------------------------------------------------------------------------
## 1. How a monster's tier is set

| Path | Rule | Code |
|---|---|---|
| Spawn (kit) | `rung = entry + (WorldTier - 1)`; entry is ALWAYS 1 (Common) for every BD22/XMVE/Babel/Doom monster ("owner's order") | RS_BDTier.zs:1203-1216 |
| World tier | `clamp(rsq_mon_worldtier, 1, 10)`; 1 when Tiers is off. Saved in savegames (server cvar) | RS_BDTier.zs:749-751, RS_Retier.zs:1083-1094 |
| Who writes it | Rank (Miniboss): every 8 Rank points is a color (0-7 Common ... 72-79 Red); Boss won +1 color, lost -1 (inside the map's window). The menu slider too | rank.zs:5-12, 59 |
| Mid-map change | Every 8 tics the handler sees the change and every kit and CH monster flashes (5-25 tics) and steps by the same number of colors. Health share kept (or full, per "On Tier Change") | RS_BDTier.zs:1369-1418 |
| Summons | A monster whose master is a kit monster, or a Lost Soul born within 128 units of a kit Pain Elemental, takes the higher of its own color and its summoner's | RS_BDTier.zs:362-380 |
| Rising bodies | A death stage (no COUNTKILL) or the same family respawned on the spot (16 units, last 3 tics: BD's Death.Taunt) takes the body's rung, not the world tier's; a death stage never calls help | RS_BDTier.zs:1047-1061, 1212-1213 |
| Boss fights | Thralls at world+1, the Boss at world+2, no cap but White (13); at Black/White the Boss takes the EX roll. Fight monsters (`RS_FightHold`) never follow world changes, never call help | fight.zs:455-480; RS_BDTier.zs:340-345 |
| EX steps | Kit only: a rung past 13. Each step x1.10 health, x1.05 damage; it is a White that also Rages (as Red) and Phases (as Abyss) | RS_BDTier.zs:89-93, 160-166 |
| CH spawns | Family cap (default 1 = Common for all 17 families, `Monsters/CVARINFO.txt` rs_roster_* = 1), natural roll + (world-1), capped at White; switched-off extra colors stepped past; never stepped INTO Black/White unless asked | RS_Roster.zs:376-410; RS_Retier.zs:771-790 |
| CH ladder health | A CH body placed by a tier change or a world tier > 1 gets the family's running maximum (`Envelope`) so no step up loses health; Black/White keep CH's own boss health | RS_Retier.zs:1066-1078; RS_BDTierData.zs:159-183 |
| Tiers Off | Kits stand down to entry (vanilla numbers and look), world counts as 1 everywhere (CH spawns, Miniboss), Boss won/lost does not move it. On again: each kit goes back to its old rung + every step made while off. Monsters spawned while off get no kit until the next map | RS_BDTier.zs:1374-1392 |

---------------------------------------------------------------------------------------------------------------------
## 2. The kit's numbers (BD22 / XMVE / Babel / Doom)

### 2.1 Health (code, not the design doc)

`HPCurve` (RS_BDTier.zs:144-153): `v = 1 + (top - 1) * (t - 1) / 9` for t <= 10, `top = min(2.5, HP(fam,10))`;
past Red, `v *= HP(fam,t) / HP(fam,10)` from the generated table (RS_BDTierData.zs:5-30). Health above spawn health
(a LegenDoom x3, Universal Entropy) is kept in proportion. Every family's top is 2.5 except Cacodemon 2.08, Lost Soul
2.4, Arachnotron 2.0.

| Color | # | HP x (std family) | Caco | Damage x (all) | Notes |
|---|---|---|---|---|---|
| Common | 1 | 1.00 | 1.00 | 1.00 | no kit, as shipped |
| Green | 2 | 1.17 | 1.12 | 1.11 | |
| Blue | 3 | 1.33 | 1.24 | 1.32 | |
| Purple | 4 | 1.50 | 1.36 | 1.36 | |
| Cyan | 5 | 1.67 | 1.48 | 1.47 | |
| Brown | 6 | 1.83 | 1.60 | 1.51 | |
| Yellow | 7 | 2.00 | 1.72 | 1.56 | |
| FireBlu | 8 | 2.17 | 1.84 | 1.61 | |
| Gray | 9 | 2.33 | 1.96 | 1.65 | |
| Red | 10 | 2.50 | 2.08 | 1.83 | world tier max |
| Abyss | 11 | 2.62-3.56 (Zombie 2.69, Imp 3.07, HK 3.56) | 2.75 | 2.35 | fight/debug only |
| Black | 12 | 3.28-4.44 (Imp 3.84, Baron 4.15, HK 4.44) | 3.44 | 2.70 | takes x0.6 |
| White | 13 | 3.94-5.34 | 4.12 | 3.06 | takes x0.6 |

Speed (`Spd`, never below x1.0, RS_BDTierData.zs:33-55; RS_BDTier.zs:196-206): x1.0 to ~x1.5 at Red by family (Zombie
1.32, Imp 1.25, Demon 1.5, Baron 1.5, Revenant 1.43, Mancubus 1.0, Arachnotron 1.42, Arch-vile 1.26, Cyberdemon 1.2);
Gray is forced to x0.8; Red's rage x1.4 on top. Pain chance x `Pain(fam,t)` (Red: Zombie 0.29, Imp 0.53, Baron 0.23,
Mancubus 0.36), 0 for Gray, Black/White, and a raged Red.

### 2.2 Each color's power (RS_BDTier.zs)

| Color | Power, numbers | Code |
|---|---|---|
| Green | Shots leave a 3 s acid patch (48 u + your radius); its hits leave one under the target (1/s per monster). 5 poison damage a second to a player standing in it | 1036-1046, 663-716 |
| Blue | Shots +20% speed; zap where they land: 8 damage within 48 u, in sight | 1047-1051, 736-747 |
| Purple | One extra shot per attack (per tic), 6 degrees off | 1052-1055 |
| Cyan | Ice shots: a hit = 1 s at half speed. Hops sideways (40% each 20 tics) when your aim is within 6 degrees and 1536 u. Takes ice x0.2, fire and melee x1.5 | 1056, 1308-1315 (hit), 383-397, 241 |
| Brown | Every 105 tics: each ally within 512 u heals 5% of full health (max once per 105 tics per ally, 12-12 fix), nearest ally gets a 2 s shield that halves damage | 398-437, 517-534 |
| Yellow | Shots leave a 2 s flame patch; hits ignite: 2 fire damage every 10 tics for 70 tics (14 total). Takes fire x0.5, ice x1.2 | 1058, 556-580, 242 |
| FireBlu | Every missile gets a blue twin 4 degrees off. Takes fire x0.25. Death blast 64 damage, 128 u radius | 1059, 1300-1306, 243 |
| Gray | x0.8 speed, never flinches, takes x0.5 from explosions and x0.65 from everything else | 202, 244 |
| Red | At half health or on pain: rage (x1.4 speed, no pain, MissileChanceMult 0.125 = "attacks far more often"). Takes ice x1.4. Death: 3-5 bolts, 3 damage each | 92, 320-330, 245-247, 1307 |
| Abyss | Each hit: 1 s see-through, half of hits during it do nothing (50% roll). Blinks beside/behind you every 6-10 s. Dies once and **rises 3 s later** (A_RaiseSelf) | 93, 248-253, 1309-1315, 1364-1367 |
| Black | Takes x0.6, never flinches; at 50% health calls 2 copies of its class at the world tier; death: 8 bolts + burst | 245, 333-346, 472-496 |
| White | As Black, plus blinks every 8-12 s and calls 2 more at 25% | same |
| EX (kit) | White + Rage + Phase, +10% health, +5% damage per step | 89-93, 160-166 |

### 2.3 Effective toughness and danger (not monotone)

Effective HP vs a generic gun = HP x / damage taken:
Common 1.00, Blue 1.33, Purple 1.50, Cyan 1.67 (ice 8.3, fire/melee 1.11), Brown 1.83 (+5% heals/3 s, shield),
Yellow 2.00 (fire 4.0), FireBlu 2.17 (fire 8.7), **Gray 3.59 (explosions 4.67)**, Red 2.50 (ice 1.79),
Abyss ~2.7-3.6 x up to 2 (phase) x 2 (rises once) = up to ~10-14x, Black 5.5-7.4, White 6.6-8.9.

Outgoing damage per projectile attack: Purple 1.36 x 2 shots = ~2.7x; FireBlu 1.61 x 2 (every missile twinned) =
~3.2x; Yellow 1.56 + 14 burn; Red 1.83 and a far higher attack rate once raged. Twin/extra-shot only applies to
missiles (`Shot()` is called from WorldThingSpawned for bMISSILE with damage).

---------------------------------------------------------------------------------------------------------------------
## 3. Rosters

### 3.1 BD22 + XMVE (the default Monster Set, `rsq_monster_set = 1`, "BD22 XMVE / Babel")

Set 1 = **no RSQ replacement at all** (RS_Roster.zs:336-341): whatever monster mod is loaded spawns. 193 classes are
in the kit table (RS_BDTierData.zs:94-140); 24 are exempt (Icon, Keen, Titan, EvilMarine ...); 3 health-bar bosses get
the health curve only (CyberdemonBoss, GreatCyberdemon, SuperMastermind). Anything else is resolved by parent class or
by what it replaces (RS_BDTier.zs:793-826).

XMVE's Doom 2 spawners (06_XMVE_MonsterExpansion_Doom2.pk3; odds parsed in `design/tiering/data/spawn_doom2_06.json`)
give these expected spawn healths per Doom slot (BD22 base in parentheses):

| Doom slot | BD22 base | XMVE mix (main extras) | Expected spawn HP |
|---|---|---|---|
| Zombieman | 40 | Rifle 71%, LabGal 9%, Chainsaw 4%, Plasma/Minigun 2% each (54-80) | 44.5 |
| Shotgun guy | 40 | SG 69%, RiotShield 9%, SSG 7%, ASG 5%, Pyro/Rocket 2% (54-126) | 49.6 |
| Chaingunner | 80 | CG 54%, Major 14%, RifleCommando 7%, SpecOps 6+5+5%, HellTrooper 3% (100-220) | 101.6 |
| Imp | 80 | Imp 63%, Imp3 12.5%, SuperImp 10%, three Dark Imps 4-5% each (100-126) | 93.1 |
| Demon | 200 | Bull 75%, VoidSpectre 13%, BloodDemon 12%, **an Arch-vile 0.6%** | 239.6 |
| Spectre | 200 | | 200 |
| Cacodemon | 400 | Caco 85%, ImpureElemental 8%, Overlord 5%, AracnorbQueen 2% (1000) | 427 |
| Lost Soul | 100 | | 100 |
| Pain Elemental | 400 | PE 81%, SufferingElemental 19% (525) | 423 |
| Hell Knight | 500 | HK 69%, **Baron 18%**, CyberKnight 8%, others (1250-1500) | 679 |
| Baron | 1200 | Baron 80%, CyberBaron 8%, Bruiser 6%, Pyro 3%, Terminator 2% | 1216 |
| Revenant | 250 | Rev 80%, Draugr 18% (550), Incarnate 3% | 304 |
| Mancubus | 600 | Mancubus 69%, Daedabus 17% (850), **Volcabus 6% (2500)** | 779 |
| Arachnotron | 750 | Arachnotron 80%, CGSpider 20% (550) | 709 |
| Arch-vile | 700 | Arch-vile 80%, Diabloist 20% (1200) | 802 |
| Cyberdemon | 5000 | Annihilator 28% (7000), Cyber 25%, SuperDemon 25%, Thamuz 22% (3800) | 5303 |
| Mastermind | 4000 | SpiderMastermindX 62% (5000), Mastermind 31%, AracnorbQueenBOSS 7% | 4652 |

Every one of these enters at Common and gets the same family curve (big XMVE variants like Thamuz 3800 or
SuperOverlord 10000 are not placed higher any more). 07_XMVE_MonstersNoDropGuns replaces 10 XMVE soldiers so they drop
ammo, not guns.

### 3.2 Project Babel (RSQ_BabelTiers_*.pk3) -- confirmed: same kit as BD22/XMVE

Source: `MonsterRecolour/babel/README.md`, `tools/build_babel_art.py`, `Monsters/zscript/rsqlt/handler.zs:236-238`,
Babel itself at /tmp/mon/babel. The Babel tier packs are **art only**: painted frames at the same `rsrecolour/<color>/`
paths as the BDXM packs plus Babel's own death-frame table; `RSQ_BabelTiers_Common.pk3` is Babel 2.0 unchanged. Load
one tier-pack set or the other. The mechanics come from RS_BDTier: every Babel monster is `class BabelX : ... Replaces
<DoomClass>` (e.g. `BabelImp : SyncEnabledMonster Replaces DoomImp`), so `Resolve` finds no table row, follows
`GetReplacee` to the Doom class and gives the kit with entry Common (RS_BDTier.zs:812-822). So the owner is right:
Babel tiers work exactly like BD22/XMVE (same HP curve, damage, powers). Differences:
* Babel health is vanilla (Zombieman 20, Imp 60, HK 500, Baron 1000, Cyber 4000), so every health-keyed reward is
  lower than BD22's (BD Zombieman 40, Imp 80, Baron 1200, Cyber 5000).
* `BabelNazi` replaces WolfensteinSS, which has no FamilyId (only a table row), so it gets **no kit** (minor: MAP31/32).
* Babel does not reset health (its `baseHealth = health` in BeginPlay is read-only), so the kit's StartHealth holds.

### 3.3 Colorful Hell (Monster Set 3)

17 families x 13 colors, each color its own class (RS_Retier.zs:36-357). Spawns roll the CH dial capped per family
(default cap 1: **100% Common**), then + (world - 1). Health is the class's own (e.g. Imp: Common 60, Blue 83, Purple
105, Cyan 125, Brown 215, Yellow 145, FireBlu 125, Gray 265, Red 200, Abyss 300; Baron 1000 ... Red 2000-2100, Abyss
3333), lifted to the family envelope when placed by a world tier or a change (Imp envelope: 60, 70, 83, 105, 125,
215, 226, 237, 265, 278, 300). Black/White are boss classes with boss health, a cliff above Abyss:

| Family | Abyss | Black | White | EX form |
|---|---|---|---|---|
| Zombieman | 200 | 2500 | 2800 | - |
| Imp | 300 | 3800 | 6666 | BlackImpEX 8600 |
| Demon | 600 | 4500 | 8000 | - |
| Cacodemon | 1100 | 5000 | 5000 | BlackCacoEX 10000 |
| Hell Knight | 1850 | 5555 | 5000 | BlackHKEX 11000 |
| Baron | 3333 | 8907 | 13069 | - |
| Revenant | 1000 | 4500 | 8866 | BlackRevenantEX 7500 |
| Mancubus | 2150 | 9001 | 15000 | BlackFatsoEX 18000 |
| Arch-vile | 2500 | 7750 | 13000 | BlackArchEX 2700 (+Void 4166), WhiteArchEX 20800 |
| Cyberdemon | 12000 | 14500 | 21000 | BlackCybieEX 24000, WhiteCybieEX 32767 |

(health from each class's Default block, grep of Monsters/zscript/monsters/*/.) Extra Colors (Cyan, Brown, Abyss,
FireBlu, Gray) switched off are stepped past. Black/White Boss switches turn them into Red/Black. EX Bosses
`rs_ch_exboss` (1 Rare 24/256, 2 Half, 3 Always, 4 Never). **Boss From defaults to ColorfulHell even in the BD22 set**
(`rsq_mon_bf_boss = 1`), so every Boss and (by default) its thralls are CH classes with CH health, not kit monsters.
CH monsters drop none of CH's own items; the two hardest Masterminds leave a Void Orb.

---------------------------------------------------------------------------------------------------------------------
## 4. Champions and LegenDoom legendaries (as the series runs them)

**Champions** live inside RSQ_Miniboss.pk3 (`Miniboss/zscript/champions/`, Mikk's mk_champions). Series defaults
(`Miniboss/CVARINFO.txt:246-290`): `champion_OverrideChance = 0` (no plain rolled champions), `champion_legendoom = 1`,
`champion_dormant = 1`. Result (handler.txt:486-548): **every monster gets a dormant champion color, which only wakes
if LegenDoom makes that monster legendary.** So champions = legendaries. Miniboss arrivals force Override 256 (every
fight monster a champion, CVARINFO.txt:85). Colors: 14 at weight 10 (Dark Red, Red, Yellow, Orange, Dark Green, Green,
Cyan, Blue, Indigo, Violet, Pink, Black, Grey, White), Bronze 3, Silver 2, Gold 1; mutation 25/256 (Titan weight 2...).
Health: Red x2, Bronze x2 (+takes x0.5), Silver x1.25, Gold x5; Black x2 damage dealt and taken (champs/*.txt).
On death a champion throws a **bundle** (baseclass.txt:258-296; bundles/games/doom.txt): drops = clamp(StartHealth x
0.05, 4, 25), x2 if gibbed, x2 mutated, x2 BOSS, x DamageMultiply, x (2 - DamageFactor); bundle tier by StartHealth:
<150 health/armor bonuses + clips, 150+ stimpacks, 300+ medikits/boxes, 500+ cells/rockets, 1000+ berserk/green armor,
2000+ soulsphere/blue armor.

**LegenDoom 3.0** (owner's load order loads it, so Miniboss's built-in LegenDoom Lite stands down,
ldlite.zs:33-37). LEGENDWRD.acs `LDWorldInit` spawns a 4x4x4 grid of 64 choosers each map (radius 16384 cube), so a
monster near the map's middle is rolled about 8 times. Each roll (decorate/MonsterGen.dec): A_Jump(players x 10 on
UV, x8 Hard, x6 Normal + LD_legendarychance(0) x 5) then pass 16/256. Per roll on UV = 10/256 x 16/256 = 0.24%;
**~1.9% of monsters on UV** (1.6% Hard, 1.2% Normal). Doom 2 MAP01 ~0.5 legendaries, MAP08 ~2.8, MAP10 ~5.
A legendary has x3 health (LD_legendaryhealth 300), x2 damage; at half health it refills and transforms (so 4.5x
health in all). Bosses (BOSS flag) x2/x1.5.

What killing a legendary champion gives:
* **Gold** (it is a "special kill", killrewards.zs:223-287): 25% of its bits become gold (5 gold each) + the Champion
  Gold Fountain 6 bits (30 gold). In dormant mode its StartHealth holds the legendary health, so its bits are x3+:
  legendary Imp at Blue ~ 321 HP -> 16 bits -> ~4 gold bits + 6 = ~50 gold; legendary Baron at Cyan ~6000 HP -> ~300
  bits -> ~75 + 6 = ~400 gold. Gold per map from legendaries is therefore lumpy and dominated by whichever big
  monster happens to roll legendary.
* **No legendary weapon** by default: `rsld_bossfight_only = true`, `rsld_champion_drops = false`
  (rsq_brutaldoom_reloaded/src/CVARINFO.rsld:14-15, zscript/rsld/pickup.zs:34-60). Only the Boss drops one.
* Score rows (boost.zs: Legendary Champion etc.), x4.5-ish health worth of Gun Bonsai XP, a champion bundle.

---------------------------------------------------------------------------------------------------------------------
## 5. What a kill pays, by system

| System | Formula | Code |
|---|---|---|
| RSQ Score base | spawn health (StartHealth) at death; a monster not in the map-start census pays `rs_score_farmpercent` = **100%** | Score/zscript/rsscore/event.zs:83-84; handler.zs:445-466 |
| Score tier row | x base, ranked by CH **rarity**, not strength: Green .10, Blue .15, Cyan .20, Purple .25, Yellow .25, FireBlu .30, Abyss .30, Brown .35, Gray .35, Red .40, Black .75, White 1.0, EX +.5. Kit monsters answer "tier" too, so at world tier N every kill on the map pays row N | rows_roster.zs:157-191; RS_ScoreReadout.zs:71 |
| Score life threshold | `max(10000, round(avgHP x 0.5 x clamp(N,140,800), to 10000))` from the map-start census; `rs_score_life_points` 0 | handler.zs:231-245 |
| Gun Bonsai XP | damage dealt (overkill removed: `damage += health` when health < 0) x 1.0; if spawn health > 100, x (log10(spawnHP) - 1). GBOVR adds: Buddha/held monsters pay at most spawn health a hit. Level n costs 4000 x n | /tmp/gb106/ca.ancilla.bonsai/PerPlayerStats.zsc:295-310; GunBonsaiOffhandVR/ca.ancilla.bonsai/PerPlayerStats.zsc:1409-1438; WeaponInfo.zsc:220-222; cvarinfo.txt:85 |
| Visual Rewards bits | bits = round(spawnHP / 10) (x3 for a Boss), each drops 50% (Boss: always). Of those: gold 25% (special kills only), steel 15% (Weapon Condition on), rest health/armor/ammo 15/20/65. Health bit 25 HP (ALWAYSPICKUP), armor bit 10 (33% save, max 250), ammo bit 5 rounds, steel +1 condition, gold 5. Bits vanish after 7 s (gold 20 s); 2 m magnet | VisualRewards/pk3/zscript/rsqvr/killrewards.zs:111-120, 280-317, 440-480, 938-990; pk3/CVARINFO.txt:73-118 |
| Expected per HP | health 0.159 HP, armor 0.085, ammo 0.138 rounds, steel 0.0075 bits **per point of spawn health** | derived |
| Miniboss meter (1000 = a Boss) | kill: 4 flat with Score loaded (else min(30, 10 + spawnHP/50)), + chain min(30, 6 x (chain-1)) for kills within 3 s; + Score style x 0.25 (<=120 a kill); + Gun Bonsai XP on the **main-hand** gun x 0.2 (<=40 per 8 tics); + 2 per 2 s moved. Stops after this map's Boss | Miniboss/zscript/rsqmb/bossfight.zs:208-222, 280-293, 330-345, 409-419; CVARINFO.txt:24-26 |
| Rank | a map's kills share 16 points (`16 / level.total_monsters` a kill, up to x2 in a chain); color-independent | rank.zs:59-60, 109-110 |

### 5.1 Per-kill table (BD22 base health, kit curve, default settings)

Score = base, then "+row" the tier row; XP = Gun Bonsai XP for the whole kill; bits/health/armor/ammo/steel are
expected values (non-special kill, so no gold); meter = Boss-meter points with Score loaded, before style and the
40-per-8-tics cap; "eff HP" is what you must chew through (Black takes x0.6).

| Monster | Color | Spawn HP | eff HP | dmg x | Score base | +row | GB XP | E bits | E health | E armor | E ammo rds | meter |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Zombieman | Common | 40 | 40 | 1.00 | 40 | +0 | 40 | 2.0 | 6 | 3 | 6 | 12 |
| Zombieman | Blue | 53 | 53 | 1.32 | 53 | +8 | 53 | 2.6 | 8 | 5 | 7 | 15 |
| Zombieman | Yellow | 80 | 80 | 1.56 | 80 | +20 | 80 | 4.0 | 13 | 7 | 11 | 20 |
| Zombieman | Red | 100 | 100 | 1.83 | 100 | +40 | 100 | 5.0 | 16 | 8 | 14 | 24 |
| Zombieman | Black | 134 | 223 | 2.70 | 134 | +100 | 151 | 6.7 | 21 | 11 | 19 | 34 |
| Imp | Common | 80 | 80 | 1.00 | 80 | +0 | 80 | 4.0 | 13 | 7 | 11 | 20 |
| Imp | Blue | 107 | 107 | 1.32 | 107 | +16 | 110 | 5.3 | 17 | 9 | 15 | 26 |
| Imp | Yellow | 160 | 160 | 1.56 | 160 | +40 | 193 | 8.0 | 26 | 14 | 22 | 43 |
| Imp | Red | 200 | 200 | 1.83 | 200 | +80 | 260 | 10.0 | 32 | 17 | 28 | 56 |
| Imp | Black | 307 | 512 | 2.70 | 307 | +230 | 457 | 15.3 | 49 | 26 | 42 | 95 |
| Pinky | Common | 200 | 200 | 1.00 | 200 | +0 | 260 | 10.0 | 32 | 17 | 28 | 56 |
| Pinky | Blue | 267 | 267 | 1.32 | 267 | +40 | 381 | 13.3 | 43 | 23 | 37 | 80 |
| Pinky | Yellow | 400 | 400 | 1.56 | 400 | +100 | 641 | 20.0 | 64 | 34 | 55 | 132 |
| Pinky | Red | 500 | 500 | 1.83 | 500 | +200 | 849 | 25.0 | 80 | 42 | 69 | 174 |
| Pinky | Black | 656 | 1093 | 2.70 | 656 | +492 | 1192 | 32.8 | 105 | 56 | 91 | 242 |
| Cacodemon | Common | 400 | 400 | 1.00 | 400 | +0 | 641 | 20.0 | 64 | 34 | 55 | 132 |
| Cacodemon | Blue | 496 | 496 | 1.32 | 496 | +74 | 841 | 24.8 | 79 | 42 | 69 | 172 |
| Cacodemon | Yellow | 688 | 688 | 1.56 | 688 | +172 | 1264 | 34.4 | 110 | 58 | 95 | 257 |
| Cacodemon | Red | 832 | 832 | 1.83 | 832 | +333 | 1598 | 41.6 | 133 | 71 | 115 | 324 |
| Cacodemon | Black | 1376 | 2293 | 2.70 | 1376 | +1032 | 2943 | 68.8 | 219 | 117 | 190 | 593 |
| Hell Knight | Common | 500 | 500 | 1.00 | 500 | +0 | 849 | 25.0 | 80 | 42 | 69 | 174 |
| Hell Knight | Blue | 667 | 667 | 1.32 | 667 | +100 | 1217 | 33.4 | 106 | 57 | 92 | 247 |
| Hell Knight | Yellow | 1000 | 1000 | 1.56 | 1000 | +250 | 2000 | 50.0 | 159 | 85 | 138 | 404 |
| Hell Knight | Red | 1250 | 1250 | 1.83 | 1250 | +500 | 2621 | 62.5 | 199 | 106 | 173 | 528 |
| Hell Knight | Black | 2221 | 3702 | 2.70 | 2221 | +1666 | 5212 | 111.0 | 354 | 189 | 307 | 1046 |
| Baron | Common | 1200 | 1200 | 1.00 | 1200 | +0 | 2495 | 60.0 | 191 | 102 | 166 | 503 |
| Baron | Blue | 1600 | 1600 | 1.32 | 1600 | +240 | 3527 | 80.0 | 255 | 136 | 221 | 709 |
| Baron | Yellow | 2400 | 2400 | 1.56 | 2400 | +600 | 5713 | 120.0 | 382 | 204 | 332 | 1147 |
| Baron | Red | 3000 | 3000 | 1.83 | 3000 | +1200 | 7431 | 150.0 | 478 | 255 | 414 | 1490 |
| Baron | Black | 4984 | 8307 | 2.70 | 4984 | +3738 | 13445 | 249.2 | 794 | 424 | 688 | 2693 |
| Revenant | Common | 250 | 250 | 1.00 | 250 | +0 | 349 | 12.5 | 40 | 21 | 35 | 74 |
| Revenant | Blue | 333 | 333 | 1.32 | 333 | +50 | 507 | 16.6 | 53 | 28 | 46 | 105 |
| Revenant | Yellow | 500 | 500 | 1.56 | 500 | +125 | 849 | 25.0 | 80 | 42 | 69 | 174 |
| Revenant | Red | 625 | 625 | 1.83 | 625 | +250 | 1122 | 31.2 | 100 | 53 | 86 | 228 |
| Revenant | Black | 941 | 1568 | 2.70 | 941 | +706 | 1857 | 47.0 | 150 | 80 | 130 | 375 |
| Mancubus | Common | 600 | 600 | 1.00 | 600 | +0 | 1067 | 30.0 | 96 | 51 | 83 | 217 |
| Mancubus | Blue | 800 | 800 | 1.32 | 800 | +120 | 1522 | 40.0 | 127 | 68 | 110 | 308 |
| Mancubus | Yellow | 1200 | 1200 | 1.56 | 1200 | +300 | 2495 | 60.0 | 191 | 102 | 166 | 503 |
| Mancubus | Red | 1500 | 1500 | 1.83 | 1500 | +600 | 3264 | 75.0 | 239 | 128 | 207 | 657 |
| Mancubus | Black | 2517 | 4195 | 2.70 | 2517 | +1888 | 6043 | 125.8 | 401 | 214 | 348 | 1213 |
| Arch-vile | Common | 700 | 700 | 1.00 | 700 | +0 | 1292 | 35.0 | 112 | 60 | 97 | 262 |
| Arch-vile | Blue | 933 | 933 | 1.32 | 933 | +140 | 1838 | 46.6 | 149 | 79 | 129 | 372 |
| Arch-vile | Yellow | 1400 | 1400 | 1.56 | 1400 | +350 | 3005 | 70.0 | 223 | 119 | 193 | 605 |
| Arch-vile | Red | 1750 | 1750 | 1.83 | 1750 | +700 | 3925 | 87.5 | 279 | 149 | 242 | 789 |
| Arch-vile | Black | 2296 | 3827 | 2.70 | 2296 | +1722 | 5421 | 114.8 | 366 | 195 | 317 | 1088 |
| Cyberdemon | Common | 5000 | 5000 | 1.00 | 5000 | +0 | 13495 | 250 | 797 | 425 | 691 | 2703 |
| Cyberdemon | Blue | 6667 | 6667 | 1.32 | 6667 | +1000 | 18827 | 333 | 1063 | 567 | 921 | 3769 |
| Cyberdemon | Yellow | 10000 | 10000 | 1.56 | 10000 | +2500 | 30000 | 500 | 1594 | 850 | 1381 | 6004 |
| Cyberdemon | Red | 12500 | 12500 | 1.83 | 12500 | +5000 | 38711 | 625 | 1992 | 1062 | 1727 | 7746 |
| Cyberdemon | Black | 18750 | 31250 | 2.70 | 18750 | +14062 | 61369 | 938 | 2988 | 1594 | 2590 | 12278 |

(Meter values above 1000 just mean "fills it"; the meter is capped at 1000 and stops after the map's one Boss. Without
RSQ Score the kill part is min(30, 10 + HP/50) instead of 4.) Rank per kill is 16 / map monsters, any color. Gold 0.

Growth Common -> Red, per kill: Score base x2.5 (x3.5 with the Red row), XP x2.5-3.25 (Imp 3.25, Baron 2.98, Cyber
2.87), bits/health/armor/ammo x2.5, Rank x1. With a Babel set every figure scales with Babel's (lower, vanilla) base.

---------------------------------------------------------------------------------------------------------------------
## 6. Maps: counts, composition, totals

Doom 2 UV counts parsed from doom2.wad THINGS (skill-4 flag, single player; `/tmp/econ_mon/things.py`):

| Map | Monsters | Make-up (UV) | Vanilla HP |
|---|---|---|---|
| MAP01 | 27 | 17 Imp, 10 Zombie | 1,220 |
| MAP02 | 90 | 50 SG, 22 Zombie, 16 Imp, 2 Demon | 3,200 |
| MAP03 | 78 | 22 Imp, 20 SG, 15 Zombie, 9 CG, 8 Demon, 4 Spectre | 4,650 |
| MAP04 | 55 | 20 Imp, 15 SG, 10 CG, 6 Zombie, 3 Spectre, 1 Demon | 3,070 |
| MAP05 | 124 | 54 Imp, 25 SG, 16 Zombie, 11 CG, 7 Spectre, 6 LSoul, 3 Caco, 1 HK, 1 Demon | 8,580 |
| MAP06 | 114 | 44 Imp, 30 SG, 11 Spectre, 11 CG, 7 Demon, 4 Rev, 2 LSoul, 2 HK, 2 Zombie, 1 Mastermind | 12,450 |
| MAP07 | 19 | 12 Arachnotron, 7 Mancubus | 10,200 |
| MAP08 | 144 | 55 Imp, 43 Demon, 20 Baron, 11 Caco, 5 SG, 4 PE, 3 Spectre, 2 LSoul, 1 Cyber | 40,550 |
| MAP09 | 238 | 103 Imp, 38 SG, 33 LSoul, 17 CG, 10 PE, 9 Demon, 8 Zombie, 6 Caco, 5 Manc, 5 Spectre, 4 HK | 25,470 |
| MAP10 | 279 | 95 Imp, 71 Zombie, 31 Demon, 31 SG, 18 LSoul, 10 Spectre, 7 Arach, 7 PE, 4 Rev, 4 CG, 1 Cyber | 27,780 |

MAP01-10: 1,168 monsters; MAP11-29 run 56-208 a map (median ~110). Imps are ~35-45% of most maps, zombies and
shotgunners another ~30%: **most kills are 40-100 HP monsters**, so a per-kill reward keyed to health is dominated by
the occasional Baron/Cyber. (Miniboss's rank.zs notes the owner's target sets: Maps of Chaos median 220 a map, The Way
id Did 115-123.)

Per-map totals with BD22+XMVE expected health (section 3.1), at Common, at the map's Rank ceiling (the most likely
world tier), and at Red. "E" = expected values from bits; meter = 4/kill + 0.2 x XP (before style, time, caps);
lives from base alone = base / threshold.

| Map | Tier | Total HP | Score base+row | Threshold | GB XP | E health | E armor | E ammo rds | E steel |
|---|---|---|---|---|---|---|---|---|---|
| MAP01 | Common | 2,028 | 2,028 | 10,000 | 2,028 | 323 | 172 | 280 | 15 |
| MAP01 | Blue (ceil) | 2,704 | 3,109 | 10,000 | 2,902 | 431 | 230 | 373 | 20 |
| MAP02 | Blue (ceil) | 7,237 | 8,323 | 10,000 | 7,746 | 1,153 | 615 | 1,000 | 54 |
| MAP03 | Purple (ceil) | 11,008 | 13,760 | 10,000 | 13,875 | 1,754 | 936 | 1,521 | 83 |
| MAP04 | Purple (ceil) | 7,093 | 8,866 | 10,000 | 8,406 | 1,130 | 603 | 980 | 53 |
| MAP05 | Purple (ceil) | 18,246 | 22,807 | 10,000 | 23,352 | 2,908 | 1,551 | 2,520 | 137 |
| MAP06 | Purple (ceil) | 27,135 | 33,919 | 20,000 | 47,475 | 4,325 | 2,306 | 3,748 | 204 |
| MAP07 | Cyan (ceil) | 21,385 | 25,662 | **80,000** | 43,930 | 3,408 | 1,818 | 2,954 | 160 |
| MAP08 | Cyan (ceil) | 86,593 | 103,911 | 40,000 | 177,276 | 13,801 | 7,360 | 11,961 | 649 |
| MAP09 | Cyan (ceil) | 55,077 | 66,092 | 30,000 | 83,965 | 8,778 | 4,682 | 7,608 | 413 |
| MAP10 | Cyan (ceil) | 64,857 | 77,828 | 30,000 | 107,696 | 10,337 | 5,513 | 8,958 | 486 |
| MAP08 | Red (ref) | 129,225 | 180,914 | 60,000 | 287,146 | 20,595 | 10,984 | 17,849 | 969 |
| MAP10 | Red (ref) | 96,398 | 134,957 | 50,000 | 175,069 | 15,363 | 8,194 | 13,315 | 723 |

Gun Bonsai scale: total XP to reach gun level L is 4000 x L(L+1)/2 (L1 4,000; L3 24,000; L5 60,000; L10 220,000), and
XP splits across every gun used. MAP01 at its ceiling is ~0.7 of one gun level; MAP08 at Cyan is ~177k XP (roughly L9
on one gun, or L5-6 on each of two-three).
Boss meter: every map from MAP02 on produces several thousand meter points from XP alone (MAP01 ~690), so the meter
is never the limit; the one-Boss-a-map cap and the 60 s auto timer are.
Legendaries: ~1.9% of monsters on UV -> MAP01-10 about 22 legendary champions in total, i.e. 22 gold-dropping kills
plus 10 Bosses over 10 maps.

---------------------------------------------------------------------------------------------------------------------
## 7. How the monster systems feed and drain the others

* **Tier -> every health-keyed income.** Score base, Score threshold, bits (health/armor/ammo/steel), XP and (without
  Score) the meter's kill term all scale with spawn health; Rank does not; gold only through special kills.
* **Score lives:** both the pay and the life threshold scale with the census' average health, so higher tiers give
  lives only ~1.4x faster at Red (through the 0.40 row), not 3x. But the threshold uses `clamp(N, 140, 800)`, so a
  map with fewer than 140 monsters pays only N/140 of a life from base (MAP01 0.31, MAP07 0.32 at ceiling); dense
  maps pay more (MAP08 2.6). A mid-map tier rise raises every remaining kill's pay but not the threshold (census only at
  map start, handler.zs:51-53, 140-172).
* **Sustain:** bits return ~16% of monster spawn health as health and ~8.5% as armor; at higher tiers enemies have
  more health so they return more. Tier raises both danger and sustain together.
* **Weapon Condition:** steel ~0.0075 bits per monster HP (MAP08 at Cyan ~650 steel bits = +650 condition per gun held
  at pickup).
* **Gun Bonsai / player levels:** XP ~ health x log factor, so tier accelerates leveling ~3x at Red. Abyss rises and
  Arch-vile raises pay full XP again.
* **Boss meter:** fed overwhelmingly by main-hand XP x 0.2; one Common Baron ~50% of the meter, one Common Cyber fills
  it 2.7 times.
* **Rank:** 16 a map from kills regardless of tier (one color at Rank Speed 1); losses from damage taken grow with
  tier because monster damage does (x1.83 at Red, more for Purple/FireBlu volleys).
* **Gold:** monsters give none except Bosses, Big Bosses and legendary champions (special kills); gold from a
  legendary scales with its (x3+) health, so the same legendary roll on a Baron is worth ~8x one on an imp.

---------------------------------------------------------------------------------------------------------------------
## 8. Typical player-facing toughness vs the player's power (for the power-curve section)

Effective enemy HP vs player damage bonus (+10% a color, x1.9 at Red per CONTEXT, verify with the Score/LegenDoom
agents): time-to-kill vs Common = Blue 1.33/1.2 = 1.11, Purple 1.50/1.3 = 1.15, Cyan 1.67/1.4 = 1.19, Brown 1.83/1.5
= 1.22, Yellow 2.0/1.6 = 1.25, FireBlu 2.17/1.7 = 1.28, **Gray 3.59/1.8 = 2.0**, Red 2.5/1.9 = 1.32.
Incoming damage per hit: x1.32 at Blue to x1.83 at Red, but Purple and FireBlu double projectile counts (~2.7x and
~3.2x per volley). Gray is the time-to-kill spike, Purple/FireBlu the damage spikes, Red the attack-rate spike.

---------------------------------------------------------------------------------------------------------------------
## 9. Broken, unbalanced or contradictory

1. **Visual Rewards health is very generous and scales with tier.** 25 HP per health bit (SoM's code value,
   killrewards.zs:944), 1 bit per 10 spawn HP at 50%: ~0.16 health per point of monster health. A Common BD Baron
   leaves ~190 HP of health bits, a Red one ~480, a Common Cyberdemon ~800. Map totals (MAP08 at Cyan: ~13.8k health,
   ~7.4k armor expected) dwarf any other health source. Bits vanishing (7 s) and the 2 m magnet are the only limit.
2. **Gun Bonsai XP drives the Boss meter**: `rsqmb_bf_xp = 0.2` x XP makes a single Common Baron half a meter; the meter
   is not a real pacing gate from MAP02 on. XP from the off hand does not count (main hand only, bossfight.zs:409-419),
   so dual-wield play fills it slower.
3. **Gray is tougher than Red** (3.59x effective vs 2.5x; 4.67x vs explosions) and **FireBlu x0.25 fire** makes fire
   weapons (flamethrower, LegenDoom fire effects) 8.7x worse against it. Cyan's x0.2 ice likewise. Not monotone.
4. **Purple (4) and FireBlu (8) double projectiles**, so Purple out-damages Cyan/Brown/Yellow and FireBlu out-damages
   Gray and maybe Red per volley.
5. **Score tier rows rank by CH rarity, not strength** (rows_roster.zs:22-27, 157-169): Cyan .20 < Purple .25; Brown
   .35 > Yellow .25 / FireBlu .30; Abyss .30 < Red .40. With the world tier every kill on a map is the same color, so
   "rarity" means nothing; climbing Brown -> Yellow cuts each kill's row from .35 to .25.
6. **Abyss rise = paid twice.** A kit Abyss monster (and every EX) rises once (RS_BDTier.zs:1309-1315); Score's census
   already removed it, and `rs_score_farmpercent = 100`, so the second kill pays full Score, full XP and a second bit
   burst. Same for every Arch-vile raise (handler.zs:445-466: the anti-farm rule is off at 100). Arch-vile corpse
   farming pays everything in full.
7. **Score threshold's 140-monster floor** makes small maps (MAP01 27, MAP07 19) nearly lifeless from base points
   (MAP07 threshold 80,000 vs 25,662 points at its ceiling).
8. **Champion bundles grow with the tier kit**: bundle drops x DamageMultiply (kit x1.83 at Red, legendary x2) and the
   bundle's tier by StartHealth (tier kit + legendary x3 pushes imps into medikit/rocket tiers and Barons into
   soulsphere/blue armor). Two systems multiply the same reward.
9. **Legendary gold scales with monster health** (special-kill gold = 25% of health-based bits + 6), so gold income per
   map is a lottery on which monster rolled legendary: ~50 gold for an imp, ~400 for a Baron at Cyan. A 900-gold Epic
   needs either the Big Boss fountain (180 bits = 900) or a few big legendaries.
10. **Docs vs code:**
    * Monsters/README.md "How to play" says Extra Colours default Off, EX Bosses default Rare (24 in 256), Thralls From
      default As Boss. CVARINFO: `rsq_mon_ch_extras = 1` (On), `rs_ch_* = 2` (on), `rs_ch_exboss = 2` (Half),
      `rsq_mon_bf_thralls = 1` (ColorfulHell). The README's own Options table agrees with CVARINFO; the How-to-play rows
      are stale.
    * design/BD_XMVE_TIERING.md sections 3 and 5 (entry colors by strength, health x9.3 for a Red Zombieman, world tier
      to White) and design/tiering/data/bd_xmve_ladders.md tables are superseded: code enters everything at Common,
      caps health at x2.5 at Red, caps the world at Red. RS_BDTierData.zs still says "The numbers are the PROPOSAL".
    * rank.zs:237 calls CEIL_START 3 "Green"; on the strength ladder 3 is Blue. CONTEXT.md's "Green on map 1" is also
      off by one.
    * rows_roster.zs:169 says Black/White are "about one spawn in eight hundred": true only for an uncapped CH dial; with
      the default caps and world tier <= Red they never spawn naturally.
11. **Minor code gaps:** BabelNazi gets no kit (replacee WolfensteinSS has a table row but no FamilyId, RS_BDTier.zs:
    812-822); BD's EvilMarine (WolfensteinSS) is exempt from tiers yet Score counts it as a kill; the kit's "ex" answers
    -1 to Score, so kit EX steps never pay the EX row (RS_ScoreReadout.zs:72).
12. **Kit Black/White call-ins** spawn 2 (White 4) full COUNTKILL copies at world tier that pay full rewards. Today
    Black/White kits only exist in Boss fights (which block calls) or via debug, so this is latent, not live.

---------------------------------------------------------------------------------------------------------------------
## 10. Changes worth considering (from the numbers above)

* Make bits scale with **Common** health, not tiered health (read StartHealth / hpF from the kit), or cut the health bit
  to 10; keep the tier's reward in Score's row and XP where it belongs. Today each tier step is also a sustain step.
* Cut `rsqmb_bf_xp` to ~0.03-0.05 (a Common Baron ~ 8-12% of a meter), or count XP from both hands, or make the meter
  key on kills x chain only.
* Re-key Score's tier rows by strength (Green .05 ... Red .45, Abyss .5, Black .75, White 1.0) so climbing always pays
  more; or drop them for kit monsters (the world tier already raises base by 2.5x).
* Smooth Gray (x0.8 instead of x0.65 non-explosive) and FireBlu's fire resistance (x0.5), or move Gray above Red in
  the order; make Purple's extra shot a 50% roll.
* Abyss rise and Arch-vile raises: pay `farmpercent` < 100 (e.g. 25) for a monster that already paid; or mark risen
  kit monsters so Score/VisualRewards/GBOVR pay a share.
* Score threshold: use the census N without the 140 floor (or a lower floor like 60) so small maps can pay lives.
* Legendary gold: pay a flat gold fountain by legendary (e.g. 20 bits = 100 gold) instead of a share of health-scaled
  bits, so gold per map is predictable against the kiosk's 150/250/500/900 prices.
