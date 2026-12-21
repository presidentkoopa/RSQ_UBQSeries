# LegenDoom in BD22 VR Reloaded, and the weapons (economy research, 2026-12-19)

Read-only study of `/home/claude/rsq_brutaldoom_reloaded` (src/zscript/rsld = LD mode, src/zscript/rsq = dual wield,
src/actors/Weapons = BD22 VR's gun overrides), BD22 test6's `actors/Weapons` + `actors/MISC/Ammo.dec`, LegenDoom 3.0's pk3
(LANGUAGE.effectdesc, decorate/CommonSpecialEffects.dec), and the series' RSQ Miniboss kiosk (`rsq_ubqseries/Miniboss`).
Paths below: `rsld/` = `src/zscript/rsld/`, `MB/` = `rsq_ubqseries/Miniboss/`. Nothing was edited.

## 0. The short version

- **There is exactly one source of legendary weapons in the full series load order: buying one at the Boss kiosk with gold.**
  The Boss's own legendary drop is replaced by the kiosk (`MB/zscript/rsqmb/kiosk.zs:418` "kiosk.take";
  `rsld/pickup.zs:62-69` suppresses it), legendary champions outside a fight drop nothing (`rsld_champion_drops` = false,
  `src/CVARINFO.rsld:14`), and every other LegenDoom weapon drop is destroyed (`rsld/pickup.zs:52-58`, Boss fights only).
  With one Boss a map (`rsqmb_bf_cap1` = 1, `MB/CVARINFO.txt:16`) and **one purchase a kiosk**, the ceiling is
  **one legendary a map**, and only if the bank holds 150 / 250 / 500 gold. Epic is only sold at a Big Boss kiosk (900 gold).
- **Rarity never changes an effect's numbers.** Every one of LegenDoom's 182 roll entries sits at exactly one rarity
  (`rsld/tables.zs` Rolls: no effect appears at two rarities). Rarity picks the *pool* you roll from, the kiosk price,
  and the colour-scaling factor (Common 1.0 / Uncommon 1.25 / Rare 1.5 / Epic 2.0). So LUCKY (spend a Score life, +1
  rarity) **always swaps the effect for a random one of the next rarity** (`rsld/kiosk.zs:167` Raise: `keeps` can never
  be true) and raises the price to the new rarity's (`MB/zscript/rsqmb/kiosk.zs` LUCKY handler: `price[i] = PriceOf(rarity[i])`).
- **Colour bonus:** `+3% x (World Tier - 1) x rarity factor` on every hit of a legendary gun (`rsld/ld_scale.zs:59-83`),
  capped at Red: Common +27%, Uncommon +34%, Rare +40%, Epic +54%. It multiplies with RSQ Miniboss's +10% a colour for
  every gun (x1.9 at Red, `MB/zscript/rsqmb/power.zs:39`): **x2.41 (Common) to x2.93 (Epic) at Red**, against a median
  monster HP of x2.67 at Red (design/BD_XMVE_TIERING.md smoothed table; the monsters agent has the code numbers).
- **Bugs / contradictions found** (section 7): the Boss kiosk's rarity odds never climb past a third of their intended
  curve (tier scale mismatch); BD22 VR's seven own effects never reach the kiosk any more (the gun-kiosk path skips
  `NewFx.Maybe`); the Machinegun shares the MG42's legendary record although the kiosk sells it as its own gun; "every
  gun can be dual-wielded" is false (14 guns have an off-hand copy); Boss health scales to the player's measured DPS, so a
  legendary's damage is partly cancelled in the fights that pay for it.

## 1. What a legendary is in the LD mode

- **LegenDoom's nine slots, BD22's 30-odd guns.** LegenDoom keys a legendary to one of nine weapons (Fists, Chainsaw,
  Pistol, Shotgun, SuperShotgun, Chaingun, RocketLauncher, PlasmaRifle, BFG9000: `rsld/data.zs:13`). The LD mode maps every
  BD22 / BD22 VR gun to the slot that shares its job (`rsld/data.zs:22-50` Family): Fi = fists/RSQ gloves, Axe, Dragonslayer;
  Cs = Chainsaw, Flamethrower, Flame Cannon; Pi = Pistol, SMG, MP40, Silvergun; Sg = Shotgun, Assault Shotgun, Shotvolver;
  SS = SSG; Cg = Minigun, Rifle, MG42/Machinegun, Sniper; RL = RL, GL, Incendiary, Devastator; PR = Plasma, Railgun;
  BFG = BFG 9000, BFG 10k, Nuke, Unmaker, Hellish Missile Launcher. The slot decides which effects can roll.
- **One record per gun AND hand** (`rsld/pickup.zs:382-470` RSLD_GunBind, split 2026-12-19). The main hand's record is
  keyed by the base gun (its Purist/Dual copies share it, `rsld/data.zs:83-110` VariantList); the off hand's by
  `RSQ_Off_<Gun>`. A **drop** fills the main hand's record, then the off hand's if he carries the off-hand copy, then is
  refused ("one legendary per weapon", `Target`, pickup.zs ~455). A **kiosk sale** goes to the hand that pulled the trigger
  and **replaces** that hand's record (the "third" legendary). So a dual-wieldable gun holds at most two legendaries.
  The off hand's power needs `rsld_offhand_legendary` (true, `src/CVARINFO.rsld`).
- **Firing.** Each hand fires with its own gun's record (RSLD_Handler.FxFor); LegenDoom's slot tokens only mirror the gun
  in hand for its HUD/info screens (`rsld/handler.zs` SyncLegends, every tic).
- **Roll rule** (`rsld/pickup.zs:285-307`): `CanRoll(e, gun) = Carried(e) && Fits(e, gun)`. Carried = the LD mode has an
  `RSLD_Fx_<e>` class and the effect is not stripped (`IsDropped`: **Favoured, DualWield, Quartermaster/QuarterMaster**,
  pickup.zs:257-266; Slug also when `rsld_slug_primary` is off). Fits: **Energetic only on the BFG 9000**; on the **RailGun
  none of the 26 projectile effects** (Blastwave, Cursed, Explosive, Heavy, ShortRange, TripleThreat, TwinShot, Accelerator,
  Bouncy, Cluster, Concentrating, Hyper, Illuminating, Irradiated, Mysterious, Penetrating, Proximity, Redirecting, Seeker,
  Sluggish, Spamtastic, Spreadfire, Suppression, Tricky, Vacuum, Waveform). Every roller asks it (drops, kiosk, migrations).
- **Heavy guns off.** Devastator, Hellish Missile Launcher and Flame Cannon are never handed out with `rsq_extra_heavy`
  false (default, `src/CVARINFO.rsld`; `zscript/nosniper/nosniper.zs:54-63`), so their legendaries cannot drop either
  (`rsld/data.zs:146-153` PickDropGun).

## 2. Rarity and the colour bonus

**Rarity tiers** (`rsld/data.zs:154-156`): Common (green), Uncommon (blue), Rare (purple), Epic (orange). Pool sizes per
slot (entries in `rsld/tables.zs` Rolls, before the roll rule):

| Slot | Common | Uncommon | Rare | Epic |
|---|---|---|---|---|
| Fists | 28 | 21 | 22 | 25 |
| Chainsaw | 28 | 17 | 21 | 24 |
| Pistol | 30 | 25 | 30 | 31 |
| Shotgun | 34 | 24 | 26 | 29 |
| Super Shotgun | 34 | 25 | 26 | 29 |
| Chaingun | 31 | 26 | 29 | 29 |
| Rocket Launcher | 35 | 34 | 32 | 31 |
| Plasma Rifle | 34 | 33 | 33 | 27 |
| BFG 9000 | 38 | 36 | 29 | 29 |

182 distinct effects: 45 Common, 44 Uncommon, 50 Rare, 43 Epic (two spellings are duplicates: QuarterMaster/Quartermaster,
GyroJet/Gyrojet). 3 stripped. **What rarity does:** it selects the pool (an Epic is "an effect LegenDoom made Epic", e.g.
Murderous x3 damage on a kill streak, DemonSlayer x4 vs legendaries, Cursed x4), sets the price, and sets the colour factor.
It does **not** scale the effect's own numbers ("Effect numbers ... are never scaled on their own", `rsld/ld_scale.zs:9-11`).

**The colour bonus** (`rsld/ld_scale.zs`): `bonus = rsld_scale_step (0.03, menu max 0.10) x (World Tier - 1, Tier capped
at Red = 10) x factor`, one multiplier on the hit's final damage after the effect's own ModifyDamage
(`rsld/handler.zs:862-890` Outgoing; fractions carried to the next hit, `scaleCarry`). Hits of 1 or less untouched (Annoying).
No bonus with RSQ Monsters absent or its ladder off. Score's DMG readout shows it (`Score/zscript/rsscore/dmghud.zs:12,76`,
via `RSLDP_Service "ld_scale"`). It stacks multiplicatively with RSQ Miniboss's colour power (+10% a colour, any gun,
`MB/zscript/rsqmb/power.zs:34-40`):

| World tier | Colour | Player x (Miniboss power) | +LD Common | +LD Uncommon | +LD Rare | +LD Epic | Total x, no legendary / Common / Epic | Monster HP x (doc median) |
|---|---|---|---|---|---|---|---|---|
| 1 | Common | 1.0 | +0% | +0.0% | +0.0% | +0% | 1.00 / 1.00 / 1.00 | 1 |
| 2 | Green | 1.1 | +3% | +3.8% | +4.5% | +6% | 1.10 / 1.13 / 1.17 | 1.2 |
| 3 | Blue | 1.2 | +6% | +7.5% | +9.0% | +12% | 1.20 / 1.27 / 1.34 | 1.4 |
| 4 | Purple | 1.3 | +9% | +11.2% | +13.5% | +18% | 1.30 / 1.42 / 1.53 | 1.67 |
| 5 | Cyan | 1.4 | +12% | +15.0% | +18.0% | +24% | 1.40 / 1.57 / 1.74 | 1.71 |
| 6 | Brown | 1.5 | +15% | +18.8% | +22.5% | +30% | 1.50 / 1.72 / 1.95 | 2.0 |
| 7 | Yellow | 1.6 | +18% | +22.5% | +27.0% | +36% | 1.60 / 1.89 / 2.18 | 2.06 |
| 8 | FireBlu | 1.7 | +21% | +26.2% | +31.5% | +42% | 1.70 / 2.06 / 2.41 | 2.06 |
| 9 | Gray | 1.8 | +24% | +30.0% | +36.0% | +48% | 1.80 / 2.23 / 2.66 | 2.22 |
| 10 | Red | 1.9 | +27% | +33.8% | +40.5% | +54% | 1.90 / 2.41 / 2.93 | 2.67 |

Reading it: with no legendary the player falls behind median monster HP from Purple on (1.3 vs 1.67) and ends at 71% of it at
Red (1.9 / 2.67); a Common legendary closes most of that (2.41, 90%), an Epic overshoots slightly (2.93, 110%). Above Red
(Abyss x3.8, Black x15, White x25 HP) neither bonus grows: both are capped at tier 10. The legendary colour bonus is
**small next to the effects themselves** (Murderous x3, Cursed x4, Lucky x15 on a 23% roll, CQC x3...), so the real value
of a legendary is the effect roll, not the rarity factor.

## 3. Upgrading (LegenDoom's own level/meter)

Upgrading is a **Common** effect (all 9 slots). Code: `rsld/ld_g8_fx.zs:48-104`, `rsld/ld_g8_rules.zs:300-330`,
`rsld/l2_legend.zs:45-70`; caps from LegenDoom `decorate/CommonSpecialEffects.dec:2204-2212`.
- **Meter**: 2500 points a level, **5 levels** (LDWeaponUpgradeMeter / Level MaxAmount). Points come ONLY from ammo
  pickups taken while that ammo is already full (a full pickup is otherwise left on the floor): clip 38 per 10 rounds,
  clip box 188 per 50, shell 105 per 4, shell box 525 per 20, rocket 72, rocket box 360 per 5, cell 200 per 20, cell pack
  1000 per 100, backpack 415 (`rsld/numbers_g8.zs:15-31`). BD22-only ammo (gas, grenades, Mauser, sniper...) is converted
  to its LegenDoom kind (`OnlyKind`, ld_g8_rules.zs:291-300). Every carried gun with Upgrading takes the points, not just
  the one in hand. 12,500 points for level 5 = ~24 full-reserve shell boxes or ~12.5 cell packs.
- **Per level**: damage x(1 + step x level): bullets (Pi/Sg/SS/Cg slots) +20% a level (5->6), **x2.0 at level 5**;
  rockets, plasma, BFG and fists/saw +10% a level, x1.5 at 5. Levels 3-4: 32/256 (12.5%) chance a shot is free; level 5:
  64/256 (25%). LegenDoom's faster fire at levels 2 and 4 is not carried (`ld_g8_fx.zs:52`).
- It is the only "grows with play" mechanic on a legendary, and it is a Common: the strongest late-game Common by far,
  but it competes with RSQ VisualRewards' ammo kill-rewards and Score for the same "ammo already full" pickups.

## 4. Where legendaries come from

### 4.1 Drops (code path)
LegenDoom spawns `LD<Slot>PickupLegendary` when a legendary monster dies; `RSLD_Converter` (`rsld/pickup.zs:8-100`)
replaces it with an `RSLD_LegendaryPickup` that looks like a random gun of that slot (`PickDropGun`) and gives that gun if
not carried. With `BossfightOnly()` true (`rsld/handler.zs:1001-1009`: `rsld_bossfight_only` true, Legendary Economy on,
Champions loaded, RSQ Miniboss Boss fights on) the converter keeps a drop only when the nearest legendary death within
105 tics and 256 units was:
1. **the Boss (miniboss) of a Boss fight** (`wasboss`), and no kiosk took its place; or
2. **a boosted legendary dormant Champion outside a fight** (LegenDoom legendary + champion token), and only with
   `rsld_champion_drops` on (default **off**, `src/CVARINFO.rsld:14`).
Everything else is destroyed (thralls, map weapons, start items: pickup.zs:52-58). Death records: `rsld/handler.zs:960-985`.

**Rarity of a kept drop** (`rsld_tier_rarity` on): `RSLD_Reroll.TierRarity` (`rsld/pickup.zs:317-330`). Champion:
85/12/2/1 (C/U/R/E), or by the DOWN bar step 75/20/3/2 and 65/35/6/4. Boss: base 50/30/15/5, each tier above the first
multiplying rarity r's weight by 1 + 0.5 r. The "tier" here is RSQ Miniboss's fight tier + 1, **not the world tier**:
`MB/zscript/rsqmb/bossfight.zs:823-831` makes it 0..4 from the miniboss's colour (world + 2, in steps of three), Big
Boss = 4 (`bossfight.zs:1356`). Then BD22 VR's own effects get a 25% swap chance (`rsld_new_chance`, `new_fx.zs:69-87`;
called in `pickup.zs:132`).

### 4.2 The Boss kiosk (the real source)
A Boss win (`MB/zscript/rsqmb/tierup.zs:179-181`) drops a kiosk **in place of the Boss's legendary**, when the kiosk is on
(`rsqmb_kiosk` true), RSQ Score's bank exists and some gun he carries rolls an offer (`MB/.../kiosk.zs:369-420`).
- **Offers**: `rsqmb_kiosk_choices` (3) different guns **he already carries** (`GunsRoll`, kiosk.zs ~520: "free" guns
  without a legendary first), one effect each from BD22 VR's `roll.gun` (`rsld/kiosk.zs:138-165` RollGun): rarity by
  `KioskRarity` (Common..Rare only, `rsld/kiosk.zs:85-93`). Big Boss: five offers, all Epic (`roll.gun.epic`).
  Plus a free **helmet** offer (a player level instead of a legendary, `rsqmb_kiosk_helmet`, MB CVARINFO:95).
- **Prices** (`MB/.../kiosk.zs:354-363`, `MB/CVARINFO.txt:97-100`): Common 150, Uncommon 250, Rare 500, Epic 900 gold
  (RS_ScoreService "gold.spend"). **One weapon a kiosk** (the rest shut), and with `rsqmb_kiosk_once` the kiosk leaves.
- **LUCKY**: alt fire on an offer, one Score life (`life.spend`), once a kiosk: +1 rarity, capped at Rare on a Boss kiosk,
  no LUCKY on a Big Boss's. The effect is re-rolled (no effect exists at two rarities) and the price becomes the new
  rarity's: LUCKY on a Common = 1 life + 100 more gold for a random Uncommon; on an Uncommon = 1 life + 250 more for a Rare.
- **REPAIR** (Weapon Condition) shares the same counter and bank: `rsqmb_kiosk_repair_per` 1 gold a missing condition point
  over every gun carried, at least 10.

**Rarity odds by Boss tier** (the drop and the kiosk), and what the kiosk comment says it should be:

| Miniboss "tier" (RSQ MB 0-4) +1 | World tiers that give it | Drop odds C / U / R / E (TierRarity, boss) | Kiosk odds C / U / R (KioskRarity, as called) | Kiosk odds the comment promises at that world tier |
|---|---|---|---|---|
| 1 | 1 (MB at Blue) | 50.0 / 30.0 / 15.0 / 5.0 | 60.0 / 30.0 / 10.0 | 60 / 30 / 10 (world 1) |
| 2 | 2-4 | 36.4 / 32.7 / 21.8 / 9.1 | 60.0 / 30.0 / 10.0 | 48 / 29 / 23 (world 4) |
| 3 | 5-7 | 28.6 / 34.3 / 25.7 / 11.4 | 53.9 / 29.4 / 16.7 | 29 / 27 / 43 (world 7) |
| 4 | 8-10 (Red cap) | 23.5 / 35.3 / 28.2 / 12.9 | 47.8 / 28.9 / 23.3 | 11 / 26 / 63 (world 10) |
| 5 | 11+ (EX maps), or any Big Boss | 20.0 / 36.0 / 30.0 / 14.0 | 41.7 / 28.3 / 30.0 | 5 / 25 / 70 (world 11) |

### 4.3 How many per map
- Boss fights: at most **1 a map** (`rsqmb_bf_cap1` 1; Map Start Wait 60 s). Big Boss: its bar fills +25% a Boss fight, won
  or lost (MB README:73), so about **one Big Boss every four maps**, never held by the map limit.
- So: **<= 1 kiosk a map, <= 1 legendary bought a map**, plus a 5-Epic kiosk about every 4 maps (one bought at 900).
  Free legendaries: **zero** by default. A legendary only appears without gold when the kiosk cannot drop (kiosk off, no
  bank, no gun of his rolls an offer): then the Boss's own drop at the tier odds above.
- A 25-map WAD (one Boss win each, every purchase affordable) yields at most ~25 legendaries; a gun holds one per hand,
  and the kiosk only sells to guns without one first, so it fills the guns he carries and then starts replacing.

## 5. Every effect

The full table (184 rows: effect, rarity, slots, status, LegenDoom's description, the numbers the LD mode reads, BD22 VR's
change) is in **Appendix A** at the end, generated from `rsld/tables.zs` Rolls, `rsld/numbers_*.zs` + `l2_numbers.zs`
(each row cites LegenDoom's file:line) and `rsld/EFFECTS_STATUS.md`. Status counts (EFFECTS_STATUS.md:25): WORKS 129,
FIXED 30, RETOOLED 18, STRIPPED 3. Effects with no number rows run LegenDoom's own items unchanged (e.g. Murderous'
3x boost, Crippling's 50% debuff, Divine's invulnerability).

**The damage-relevant ones, in numbers** (ratios against LegenDoom's base of 5 per bullet, applied as a multiplier to the
BD22 gun's own damage, "R" in ldl_patch/docs/MERGE_SCOPE.md):

| Effect | Rarity | Slots | Multiplier and condition |
|---|---|---|---|
| Raging | C | all | x3 while Berserk is active (5 -> 15) |
| Pristine | C | all | x2 at 100+ health (5 -> 10) |
| Exorcist / Extinguishing | C | all | x3 vs former humans / vs imps and archviles |
| Upgrading | C | all | up to x2.0 (bullets) / x1.5 (others) at level 5, 12,500 full-ammo pickup points |
| Annoying | C | all | 1 damage, no ammo, flinch |
| Antiair | U | all | x3 vs Lost Soul, Cacodemon, Pain Elemental |
| Berserker | U | all | x1 at 100 hp up to x3 (5 -> 15) as health drops (steps from 100 and 90) |
| Rampaging / Serious / ProStrat | U | all / 7 / all | x2 under their condition (5 -> 10) |
| Focusing | U | Cg PR | x1 -> x2 (5..10) and spread 5.6 -> 0.1 over 100 tics of fire |
| Hunting | U | most | pistol: 15 vs 5 (x3) at 23-tic cycle, more knockback |
| Blessed / Heroic | R / E | all | x3 vs Hell nobles / vs Cyberdemon and Mastermind |
| CQC | R | Pi Sg SS Cg | x3 damage, spread x3 (5.6 -> 16.8) |
| Lucky | R | all | 58/256 (22.7%) chance of a 75 (x15) shot |
| Patient | R | 7 slots | builds +0.1x a second (a step every 35 tics) to x6 after 50 s, spent on the next shot |
| Entrenched | R | Cg PR | x2 damage and 50% resist while firing and rooted |
| Explosive | R | all | +15 dmg / 64 radius blast per hit (4 per rocket/BFG) |
| Vampiric | R | Fi Cs | heals 50% of damage (10% while berserk) |
| Machine | E | Pi | x2 (5 -> 10) and 2-tic shots (17.5/s) |
| Cursed | E | 7 slots | x4 (projectiles x4, rocket blast x4); a miss costs 5 health |
| DemonSlayer | E | all | x4 vs legendary monsters (every Boss and its thralls are legendary) |
| Murderous | E | all | x3 for a short, extendable time after a kill |
| Overkill | E | RL | 200 + 1280/640 blast, 5 rockets a shot, 92-tic cooldown |
| TwinShot / TripleThreat | E | all | 2 / 3 projectiles per shot (melee hit lands twice) |

**BD22 VR's own seven effects** (`rsld/new_fx.zs:24-33`, NEW_EFFECTS.md; they replace a LegenDoom roll 25% of the time on
drops when one fits the slot and rarity):

| Effect | Rarity | Slots | Numbers |
|---|---|---|---|
| Juggling | U | Pi Sg SS Cg PR | lift 0.35 x dmg x 100/mass (3-9 a pull, mass < 1000, no bosses/flyers); x1.5 damage while airborne (`new_juggle.zs:10-14`) |
| Conducting | R | Pi Cg PR | first hit chains 3 jumps within 320 at 60 / 45 / 30% (min 4); once a hand per 6 tics (`new_conduct.zs:10,40-41`) |
| Exposing | R | Pi Cg | weak spot: a pellet within max(8, 45% radius) = x3 total (CRIT_MULT 2.0 extra); 4 spots max (`new_expose.zs:11-12`) |
| Harvesting | R | Cs Sg SS RL | a kill stores a shard (3 a hand), next hit launches each for 15 |
| Deflecting | E | Pi Sg SS | swat enemy projectiles: x2 damage, 1.25x speed; a swing: x3, 1.6x |
| Dilating | E | Cg RL PR BFG | a kill opens a 192-radius, 3 s bubble: monsters 1/3 speed, their shots 1/4 |
| Flipping | E | Pi Sg | shoot a tossed coin: bounces to the nearest enemy x2 (x4 through two coins) |

## 6. The weapon roster

Slots from BD22 KEYCONF (`setslot 1..0`) plus BD22 VR's `src/KEYCONF.rsq` (Machinegun on 4, RSQ_Hands/axe off-hand on 1).
Numbers from the Fire state of each gun (BD22 VR's `src/actors/Weapons/*.dec` where it overrides BD22, else BD22 test6),
for the default class (`IsNOTTacticalClass`: Tactical-only extra pellets and skipped frames are left out), every pellet
hitting, no reload time. **DPS = damage per cycle x 35 / cycle tics**: a static read of the state tables, good to about
+-25%; reloads, spin-up, semi-auto trigger speed and monster damage factors are not in it. Ammo: `actors/MISC/Ammo.dec`
(cap / backpack cap / BackpackAmount), BD22 VR's own caps and magazines (`zscript/rsq/counters.zs:9-21`: 9 guns with real
magazines on top of the reserve).

| Slot | Gun (class) | LD slot | Damage a shot | Cycle (tics) | ~DPS | Ammo used (reserve cap / backpack cap, BackpackAmount) | Magazine | Off-hand copy |
|---|---|---|---|---|---|---|---|---|
| 1 | Fists / RSQ gloves (Melee_Attacks) | Fi | RSQ Melee's (BD22 punches) | - | - | none | - | gloves both hands |
| 1 | Axe (BrutalAxe) | Fi | AxeAttack 20-25 | ~25 | ~30 | RSVR_Axes (thrown) | - | yes (one pickup gives both) |
| 1 | Dragonslayer (DSweap) | Fi | 9 DSAttack/DSAttack2 swipes | ~5+ | high (melee) | none | - | no |
| 1 | Chainsaw (Chain_Saw) | Cs | A_Saw 1 x3 a tic + punches of 7 | 1-4 | ~100 | none | - | no |
| 2 | Pistol (BrutalPistol) | Pi | 14 | ~11 | ~45 | Clip1 100/200, +100 | 16 | yes |
| 2 | SMG (BrutalSMG) | Pi | 12 | 3 | ~140 | Clip1 | 41 | yes |
| 2 | MP40 | Pi | 18 | 4 | ~157 | Mauser9mm 160/320, +64 | 32 | yes |
| 2 | Silvergun / "Revolver" (BrutalRevolver) | Pi | 100 | 7 (semi-auto, 5/s) | <=500 | Clip1, **3 a shot** | 6 | yes |
| 3 | Shotgun (Shot_Gun) | Sg | 9 pellets x13 = 117 (150 slug alt) | ~34 | ~120 | AmmoShell 50/100, +8 | 9 | yes |
| 3 | Assault Shotgun | Sg | 9 x11 = 99 (150 slug alt) | ~6 | ~575 | AmmoShell | 20 | yes |
| 3 | Shotvolver (Revolver) | Sg | 9 x22 = 198 (200 slug alt) | ~24 | ~290 | AmmoShell | 6 | yes |
| 3 | Super Shotgun (SSG) | SS | 40 point-blank + 18 x13 = 274 | ~26 | ~370 | AmmoShell | 2 | yes |
| 4 | Rifle (start gun) | Cg | 20 | 4 | ~175 | Clip2 200/400, +30 | 31 | yes |
| 4 | Minigun (MiniGun) | Cg | 20 | 3 a shot sustained | ~233 | RSQ_MinigunAmmo 400/800, +50 (own pool) | 200 | yes |
| 4 | MG42 | Cg | 24 x2 | ~3 | ~560 | Clip2 | 100 | no |
| 4 | Machinegun | Cg (MG42's record) | 20 x2 | ~6 | ~233 | Clip2; alt AmmoRocket | 100 | no |
| 4 | Sniper | Cg | 50 (+ rail when zoomed) | ~48 | ~36 | SniperAmmo 50/100, +20 | 11 | no |
| 5 | Rocket Launcher | RL | 150 hit + 100/150 blast | ~11 | ~800 (blast) | AmmoRocket 50/100, +6 | 6 | no |
| 5 | Grenade Launcher | RL | 150 + GrenadeExplosion 100/300 | 8 + break-open reload | low | AmmoRocket | 1 | no |
| 5 | Incendiary Launcher | RL | 200 fire + burn | ~4 | high | AmmoRocket (3.0.5.4, was M202) | 6 | no |
| 5 | Devastator (heavy, off) | RL | 2 x DEvastatorMissile 20 + blast | ~9 | - | DevastatorAmmo 99 | 50 | no |
| 6 | Plasma Rifle (Plasma_Gun) | PR | 40 | 4 | ~350 | AmmoCell 300/600, +20 | 50 | yes |
| 6 | Railgun | PR | 400 rail, pierces | ~43 | ~325 | AmmoCell, 10 a shot | 5 | yes |
| 7 | BFG 9000 | BFG | 1500 hit + 200/400 + 50 rays | ~43 + charge | ~1400+ | AmmoCell, 50 a shot | - | no |
| 7 | BFG 10k | BFG | 300 + blast | ~34 | ~310+ | AmmoCell, 5 | - | no |
| 7 | Nuke Launcher | BFG | NuclearRocket | - | (one shot) | Nuke 1 (carry 2) | 1 | no |
| 8 | Unmaker | BFG | lasers 50 + 20/100 blast, several a cycle | ~8 | very high | SoulAmmo 999, 2 a shot | 200 | no |
| 8 | Hellish Missile Launcher (heavy, off) | BFG | 50 + 20/120 seekers | ~7 | ~350 | MiniHellRocketAmmo 50/100 | 6 | no |
| 9 | Flamethrower (Flamethrower2) | Cs | 12 flames x5 + 16/128 bursts | ~13 | ~300 | Gas 999, +60 | 100 | yes |
| 9 | Flame Cannon (heavy, off) | Cs | 100 + 60/150 | ~10 | ~560 | Gas | - | BD22 DualFlameCannon only |
| 0 | Hand Grenades | - (not legendary) | - | - | - | GrenadeAmmo 5/5, +3 | - | - |

Notes on the roster:
- **Purist copies** (PuristX: `-WEAPON.NOAUTOAIM`, used by BD22's Purist class) and BD22's own Dual classes (DualPistols,
  DualSMG, DualMP40, DualRifles, DUalPlasmaRifles, DualFlameCannon) share the gun's legendary record (VariantList).
- **Off-hand copies** (`zscript/rsq/dualtable.zs`, COUNT 14): Pistol, Shotvolver, SMG, MP40, Rifle, Plasma, Shotgun, SSG,
  Assault Shotgun, Railgun, Silvergun, Axe, Minigun, Flamethrower (`RSQ_Off_*`, DECORATE.rsqdual / rsqdualfl / rsqdualmg).
  Obtained by **picking up a second one of the gun** (BD22's rule; `zscript/rsq/dual.zs:1-10`), the pistol's from the start
  (`rsq_dual_start`), the axe from one pickup. Each copy has its own magazine; the reserve is shared, so dual wield doubles
  DPS and halves ammo life. Each can be turned off (`rsq_dual_*`, `src/CVARINFO.rsqdual`).
- **The Silvergun** (BrutalRevolver, "Moonlight", `src/actors/Weapons/BrutalRevolver.dec:1-37`): 100 a shot, 6 chambers,
  semi-auto, 3 Clip1 a chamber; "Moonlight Replaces Pistol" (`rsq_moonlight_pistol`, off) makes it the pistol everywhere.
  It is in the Pistol slot family and is what a Pistol legendary gives when that option is on (pickup.zs:130).
- **Extra weapons** (`rsq_extra_weapons` true: MP40, MG42, Incendiary given by cheats; `rsq_extra_heavy` false: Devastator,
  Hellish, Flame Cannon never handed out). The Minigun has its own 400-round pool (Minigun.dec:603); Clip2 is back at
  BD22's 200/400.
- **Raw power spread is ~10x inside a slot** (Pistol ~45 DPS vs Silvergun ~500; Sniper ~36 vs MG42 ~560), far more than any
  rarity factor (x1.27 to x1.54 at Red). A Common on an MG42 or Assault Shotgun out-damages an Epic on a Pistol. The kiosk
  prices by rarity only, not by gun.

## 7. Broken, unbalanced or contradictory

1. **Boss kiosk rarity odds never reach their curve (bug).** `rsld/kiosk.zs:85-93` KioskRarity is written for a tier that
   runs to Red ("60/30/10 at the first colour to 5/25/70 at Red (tier 10)": `k = (tier - 2) / 9`), but RSQ Miniboss passes
   its fight tier + 1 (`MB/.../kiosk.zs:373` `t = bossTier + 1`), which is 1..4 on normal maps (`bossfight.zs:823-831`) and 5
   only for a Big Boss or world 11+. At Red the kiosk rolls **48/29/23** instead of ~11/26/63; it can never pass 42/28/30.
   Fix: pass the world tier (RSQ Monsters' `rsq_mon_worldtier`) to KioskRarity, or rescale to `(tier - 1) / 3`.
2. **BD22 VR's own effects never reach the kiosk.** NEW_EFFECTS.md and the cvar text say they roll on "legendary drops and
   kiosk offers", but the gun-kiosk path (`RollGun`, `rsld/kiosk.zs:138-165`, `PickNew`) never calls `RSLD_NewFx.Maybe`;
   only the old slot-only `Roll` (`kiosk.zs:117`) does, and RSQ Miniboss uses `roll.gun` whenever `guns.v` answers. Since
   the kiosk is the only source (section 4), **Juggling, Conducting, Exposing, Harvesting, Deflecting, Dilating and Flipping
   are effectively unobtainable** in the series' default setup.
3. **Machinegun = MG42's record.** VariantList puts `Machinegun` in the MG42's row (`rsld/data.zs:95`), so BaseGun
   (Machinegun) = MG42: both guns share one legendary record, while the kiosk lists "5|Machinegun" as its own type
   (`rsld/kiosk.zs:~533`). A Machinegun offer writes the MG42's record (and is refused / replaces if the MG42 has one).
4. **"Every gun can be dual-wielded" is not what the code does.** 14 guns have an off-hand copy (dualtable.zs COUNT 14);
   MG42, Machinegun, Sniper, all slot 5/7/8 launchers, the Chainsaw, Flame Cannon, Dragonslayer have none. For those guns
   the per-hand split gives nothing (one record).
5. **Legendary damage partly cancels itself in Boss fights.** A Boss's life = the players' measured DPS x `rsqmb_boss_ttk`
   (20 s; `MB/zscript/rsqmb/bigfix.zs:140-160`), a Big Boss's x 60 s (`rsqmb_big_ttk`), the DPS measured from the player's
   own hits (legendary bonus and effects included). Bosses are the fights that pay gold, and every Boss is a LegenDoom
   legendary, so DemonSlayer's x4 is mostly absorbed by the next Boss's health. Net: a legendary speeds up normal play,
   barely speeds up the paying fights.
6. **No free legendaries.** LegenDoom's own reward loop (legendary monsters drop legendary weapons) is fully cut
   (bossfight-only + champion drops off + kiosk takes the Boss drop). Legendary monsters outside fights now pay only gold
   (VisualRewards' champion gold). If the economy agent finds gold short of 150 a Boss, a player can finish a map with
   zero legendaries for many maps. A Boss fountain alone (20 bits x 5 = 100 gold, per the brief) does not buy a Common.
7. **Rarity is a pool, not a power level.** Price climbs 6x (150 -> 900) while the guaranteed difference is the colour factor
   (x1.27 vs x1.54 at Red, nothing at tier 1). Many Commons out-perform Epics (Upgrading to x2.0; Raging x3), and many
   Epics are situational (Heroic vs two boss types; Thematic; Convincing does no damage). LUCKY re-rolls the effect, so a
   player can pay a life + gold to lose a good effect.
8. **Price ignores the gun.** ~10x DPS spread inside a slot (section 6) vs one rarity price. A Common MG42 or Assault
   Shotgun is worth far more than an Epic Pistol.
9. **Stale / odd docs.** MB/kiosk.zs header still says offers use "TierRarity, the Boss's own drop's roll" (they use
   KioskRarity, Common..Rare). EFFECTS_STATUS lists 180 effects; tables.zs has 182 names (two duplicate
   spellings). Effects that only share with other players (Armorer, Medic, Shaman, Comrade) still roll; they work only
   with friendly BD22 marines.
10. **Melee slot in the kiosk.** `Roll` leaves melee out ("melee is not sold") but the gun list `RSLD_KioskGuns.Types` starts
   with Melee_Attacks / RSQ gloves, Axe, Dragonslayer, so the gun path can sell fist legendaries (which RSQ Melee's gloves
   then carry). Probably intended since 3.0.5.4; contradicts the older comment.

## 8. How this connects to the other systems

| Resource | Into legendaries | Out of legendaries |
|---|---|---|
| Gold (RSQ Score bank) | the only way to get one: 150 / 250 / 500 / 900 a purchase; REPAIR shares the bank | - |
| Score lives | LUCKY: 1 life for +1 rarity (effect re-rolled), once a kiosk | Desperate/Hopeful/Ghostly etc. keep you alive (fewer lives lost) |
| Rank / world tier | sets the colour bonus (+3% x factor a colour) and, through the Boss's colour, the kiosk/drop tier | faster kills -> more Rank (Score/Miniboss own that math) |
| Ammo | Upgrading eats full-reserve pickups (meter); Efficient/Endless/Illegal/Impossible/Hoarder save or make ammo | Cursed, Overkill (5 rockets), Spamtastic cost more |
| Health / armor | Vampiric, Bloodthirsty, Collector, Hopeful, Augmented, Determined, Entrenched | Cursed misses (5 hp) |
| Gun Bonsai XP | none directly; a legendary raises damage, so XP (from damage/kills) comes faster | - |
| Weapon Condition | REPAIR at the same kiosk competes for gold | - |
| Boss fights | every Boss is legendary (DemonSlayer x4) but its life scales to your DPS | Boss win -> kiosk |

**Rough reward a map** (from this mod's side): at most one kiosk (3 offers on guns you carry, Common..Rare) plus a free
helmet (player level) offer; one purchase. About every fourth map a Big Boss kiosk with five Epics at 900. No legendary
drops otherwise.

**Against a 900-gold Epic:** an Epic adds +54% damage to one gun at Red (+0 at tier 1) plus its effect, on one hand of
one gun; the helmet offer on the same counter gives a player level for 0 gold (the GBOVR agent has what a level is worth).
At Red a Rifle (~175 DPS) with an Epic gains ~95 DPS from the colour bonus alone; the same gold spent on three Commons
(450) would add +27% to three guns.

## 9. Reasonable changes (from the code above)

1. **Fix KioskRarity's tier** (item 7.1): pass the world tier, so "odds climb with colour" happens. One-line change in
   `MB/.../kiosk.zs` (send `WorldTierNow()` instead of `bossTier + 1` for `roll.gun`) or in `rsld/kiosk.zs:87`.
2. **Call `RSLD_NewFx.Maybe` in RollGun** (respecting `Fits` for the gun) so BD22 VR's seven effects can be bought.
3. **Give the Machinegun its own VariantList row** (or drop it from the kiosk types).
4. **Price by gun class as well as rarity**, e.g. Common 150 x a gun factor from the DPS column (pistol-class 0.6, MG42 /
   ASG / RL / Plasma 1.5), or keep the price and roll the effect pool by gun power.
5. **Let LUCKY keep the effect when it can** (it never can today): either make LUCKY "+1 rarity factor, same effect" (the
   colour factor is the only rarity number) or say plainly on the card that it re-rolls.
6. **One small free source**: turn `rsld_champion_drops` on at the 85/12/2/1 odds, or let a Big Boss win always drop one
   Common on a carried gun, so a gold-poor run still sees LegenDoom.
7. **Exclude the legendary bonus from the Boss TTK measurement** (or measure base damage), so buying a legendary pays off
   in the fights that fund it.
8. **Raise the colour cap past Red** for legendaries only (Abyss/Black/White HP is x3.8 / x15 / x25 by the tiering doc):
   at 3% a colour the bonus stops at tier 10 while EX maps keep climbing.

---

## Appendix A. Every effect (generated from code)

Slots: Fi Fists family, Cs Chainsaw family, Pi Pistol family, Sg Shotgun family, SS Super Shotgun, Cg Chaingun family, RL
Rocket family, PR Plasma family, BFG BFG family. "Numbers" are the rows the LD mode's effect classes read (`rsld/numbers_*.zs`,
`l2_numbers.zs`, each generated from a LegenDoom file:line); empty = the effect runs LegenDoom's own items. "BD22 VR change"
= EFFECTS_STATUS.md's Action column (what was retooled or fixed). Stripped: Favoured, DualWield, Quartermaster (+ the Fists'
QuarterMaster spelling). On the RailGun none of the projectile effects listed in section 1 roll.

| Effect | Rarity | Slots | Status | What it does (LegenDoom text) | Numbers in the LD mode (numbers_*.zs key=value) | BD22 VR change |
|---|---|---|---|---|---|---|
| Agitating | Common | Fi Cs Sg SS Cg RL PR BFG | WORKS | AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA |  |  |
| Annoying | Common | all 9 | WORKS | Flinches enemies and doesn't use ammo, but only does 1 damage | dmg=1 |  |
| AntiTree | Common | all 9 | WORKS | Counts all trees in the level and increases weapon damage accordingly |  |  |
| Armorer | Common | all 9 | WORKS | You share armors with other players [PASSIVE] |  |  |
| Battlerage | Common | Fi | WORKS | Killing enemies gives you an extendible attack speed boost |  |  |
| Blastwave | Common | all 9 | RETOOLED | Does additional damage at close range | pi_dmg=15, sg_dmg=105, ss_dmg=240, cg_dmg=15, radius=96, speed=30, tics=1, rl_dmg=160, rl_rad=128, pr_dmg=40, pr_rad=96, bfg_dmg=800, bfg_rad=192, fi_dmg=20, fi_bdmg=200, cs_dmg=20 | l2_g2x.zs / l2_flame.zs: LegenDoom's 160/128 (RL), 40/96 (PR), 800/192 (BFG) blast ahead of the muzzle; knife / saw 20/96 where a punch / cut lands; flame guns every 2 tics. Never rolls on the Rail... |
| Choked | Common | Sg SS | FIXED | Shotguns have fixed spread instead of random shots | sg_h0=0, sg_v0=0, sg_h1=3.0, sg_v1=0, sg_h2=-3.0, sg_v2=0, sg_h3=1.5, sg_v3=1.5, sg_h4=-1.5, sg_v4=1.5, sg_h5=1.5, sg_v5=-1.5, sg_h6=-1.5, sg_v6=-1.5, ss_h0=2.0, ss_v0=0, ss_h1=-2.0, ss_v1=0, ss_h2=0, ss_v2=2.0, ss_h3=0, ss_v3=-2.0, ss_h4=2.0, ss_v4=2.0, ss... | Find fixed; their sequences added to ld_g2_spread.zs (g2_spread.py): Choked uses its sg\ |
| ColdBlooded | Common | Fi | WORKS | Damage starts off at Berserk levels, Berserk reduces it | dmg=20, dmg_bers=2 | handler.zs IsStrike counts blade hits as strikes (one condition). |
| Determined | Common | all 9 | WORKS | While not attacking, makes you 50% tougher |  |  |
| Energizing | Common | BFG | RETOOLED | After impact, creates an anomaly that gives health bonuses to nearby players | dmg=20, decel=0.9, pulses=20, radius=256, period=16 | RSLD_G4Fx.OnMissile: on the other BFG-slot guns where their projectile lands, once a pull (Stasis on every projectile); a projectile gone the tic it bursts keeps its spot / angle / first hit. |
| Exorcist | Common | all 9 | WORKS | Attacks do triple damage to Former Humans FORMER HUMAN I FORMER HUMAN SERGEANT I FORMER HUMAN COMMANDO | mult=3.0 |  |
| Extinguishing | Common | all 9 | WORKS | Attacks do triple damage to Imps and Arch-viles IMP I ARCH-VILE | mult=3.0 |  |
| Gravitic | Common | all 9 | WORKS | Damaged enemies move slower and cannot fly |  |  |
| Hoarder | Common | Pi Sg SS Cg RL PR BFG | FIXED | Pickup extra ammo of this weapon's type from sources of that type [PASSIVE]   [STACKS] | clip_add=10 | a gun in either hand carrying Hoarder itself (HoarderHeld). |
| Kinetic | Common | RL BFG | FIXED | Projectiles do not explode, instead do all impact damage | rk_add=128 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Nova | Common | BFG | RETOOLED | Unleashes a cascade of energy from the blast itself | astep=15, pitch=50, pstep=10 | RSLD_G4Fx.OnMissile: on the other BFG-slot guns where their projectile lands, once a pull (Stasis on every projectile); a projectile gone the tic it bursts keeps its spot / angle / first hit. |
| Penetrating | Common | RL PR BFG | FIXED | Projectiles rip through enemies, have lowered damage | rk_dmg=20, pl_dmg=5, bfg_dmg=100 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Pristine | Common | all 9 | WORKS | While at 100+ health, does double damage | base=5, dmg=10, hp=100 |  |
| Quartermaster | Common | Cs Pi Sg SS Cg RL PR BFG | STRIPPED | You share ammo pickups with other players [PASSIVE] |  | owner 12-07: out of the roll pool like DualWield (RSLD_Reroll.IsDropped); the effect class stays, so a legendary already carried keeps it |
| QuarterMaster | Common | Fi | STRIPPED | You share ammo pickups with other players [PASSIVE] |  | owner 12-07: out of the roll pool like DualWield (RSLD_Reroll.IsDropped); the effect class stays, so a legendary already carried keeps it |
| Quickdraw | Common | Cs Pi Sg SS Cg RL PR BFG | WORKS | Weapon switches instantly, has no prefire time |  |  |
| Raging | Common | all 9 | WORKS | Damage is tripled while berserk is active | base=5, dmg=15 |  |
| RazorEdge | Common | Fi Cs | WORKS | Doesn't move the player when attacking enemies |  | handler.zs IsStrike counts blade hits as strikes (one condition). |
| Recursive | Common | Pi Sg SS Cg RL PR BFG | WORKS | Fires more shots from their originally fired position for a short time | delay=70, delay2=70 |  |
| Regenerating | Common | all 9 | WORKS | Slowly generates health bonuses when not fired | every=35 |  |
| Renegade | Common | Sg SS | WORKS | Fires 50% more pellets | sg_n=11, ss_n=30, scream=32 | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| Replicating | Common | Pi Sg SS Cg RL PR BFG | WORKS | Slowly generates ammo type when not fired | every=35, amount=1 |  |
| Restoring | Common | all 9 | WORKS | Start maps or respawn with 200 health [PASSIVE] |  |  |
| Resupplying | Common | all 9 | WORKS | Start maps or respawn with max ammo [PASSIVE] |  |  |
| Scanner | Common | all 9 | WORKS | Computer maps give tracking map [PASSIVE] |  |  |
| Scrambling | Common | all 9 | WORKS | Seeker missiles can't lock onto you [PASSIVE] |  |  |
| Slug | Common | Sg SS | FIXED | Fire accurate single shots with strong knockback | sg_spread=1.6, sg_k=7, lo=5, hi=15, ss_k=10, ss_alo=1.6, ss_ahi=3.2 | sequences added; they fire one slug as the pump does. |
| Spiritual | Common | all 9 | WORKS | Health and Armor bonuses give +1 more [PASSIVE]   [STACKS] | base=1 |  |
| Spreadfire | Common | RL PR BFG | FIXED | Fires spreads of three smaller projectiles in patterns | angle=5, div=3, expl=42, scale=0.33 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Stasis | Common | BFG | RETOOLED | Does no damage, stuns enemies forever, bosses for a short time |  | RSLD_G4Fx.OnMissile: on the other BFG-slot guns where their projectile lands, once a pull (Stasis on every projectile); a projectile gone the tic it bursts keeps its spot / angle / first hit. |
| Stealth | Common | Cs Pi Sg SS Cg RL PR BFG | WORKS | Attacks do not alert enemies at long range | alert=64, vol=0.1 |  |
| Survivor | Common | all 9 | WORKS | Healing items heal for an extra +100% of normal [PASSIVE]   [STACKS] | base=1 |  |
| Sustained | Common | all 9 | WORKS | Powerup items have +50% of original length [PASSIVE]   [STACKS] | halves=2 |  |
| Trailblazing | Common | all 9 | RETOOLED | Fires faster the lower your health is | pre=4, hp1=75, hp2=50, hp3=25, end=15, end_rf=5 | the faster cycle becomes the strike's damage (Rapid x2, Trailblazing by health 75/50/25) on punches, cuts and blades. |
| Tricky | Common | RL PR BFG | FIXED | Projectiles bounce off surfaces | count=4, factor=1.0, wall=1.0 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Unknown | Common | Pi Sg SS Cg RL PR BFG | WORKS | Has unlimited ammo while invisibility is active |  |  |
| Upgrading | Common | all 9 | FIXED | Picking up ammo when maxed will upgrade your gun's stats at certain thresholds | clip_pts=38, clipbox_pts=188, shell_pts=105, shellbox_pts=525, rocket_pts=72, rocketbox_pts=360, cell_pts=200, cellpack_pts=1000, backpack_pts=415, clip_amt=10, clipbox_amt=50, shell_amt=4, shellbox_amt=20, rocket_amt=1, rocketbox_amt=5, cell_amt=20, cellpa... | level = the firing gun's own (RSLD_L2.UpLevel); every carried Upgrading gun takes meter points (RSLD_L2.FeedRecords, LEGNDLIB.acs:217). |
| Vanguard | Common | all 9 | WORKS | Start maps or respawn with 200 blue armor [PASSIVE] |  |  |
| Violent | Common | all 9 | WORKS | Enemies gib, damaging and scaring nearby enemies | dmg=64, radius=128, fear=256 |  |
| Wrangler | Common | all 9 | WORKS | Attacks do triple damage to Demons DEMON I SPECTRE | mult=3.0 |  |
| ActionHero | Uncommon | all 9 | WORKS | Ammo pickups give 1 stacking second of infinite ammo [PASSIVE]   [STACKS] |  |  |
| Antiair | Uncommon | all 9 | WORKS | Attacks do triple damage to aerial monsters LOST SOUL I CACODEMON I PAIN ELEMENTAL | mult=3.0 |  |
| Arcing | Uncommon | RL | FIXED | Fires grenades that bounce off surfaces | gravity=0.15, factor=0.4, wall=0.8, count=5, life=139 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Berserker | Uncommon | all 9 | WORKS | Does more damage the lower your health is | base=5, top=15, hp1=100, hp2=90 |  |
| Bloody | Uncommon | Cs | WORKS | Every 5 enemies killed with this increases damage for the level | div=5, every=5 |  |
| Bouncy | Uncommon | RL PR BFG | FIXED | Projectiles start bouncing on impact | count=4, factor=0.7, wall=0.75 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Burst | Uncommon | Fi Pi Sg SS RL BFG | WORKS | Fires three rapid attacks | pi_gap=1, pi_frames=1, sg_frames=1, shots=3 | handler.zs IsStrike counts blade hits as strikes (one condition). |
| Chargeup | Uncommon | Fi Pi Sg SS Cg RL PR BFG | WORKS | Can store multiple attacks and unleash them at once | fi_wind=4, fi_step=17, fi_max=20, pi_max=10, pi_step=14, pi_wind=4 | handler.zs IsStrike counts blade hits as strikes (one condition). |
| Cluster | Uncommon | RL PR BFG | FIXED | Projectiles explode into smaller projectiles | first=30, second=90, vel=20, rk_dmg=10, rk_expl=64, pl_dmg=2, bfg_dmg=40, bfg_rays=20, bfg_raydmg=7, bfg_fov=360, scale=0.35 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Comrade | Uncommon | all 9 | WORKS | Increases in damage the more players are in the game |  |  |
| Efficient | Uncommon | SS BFG | WORKS | Uses only half ammo per attack | take=1, use=2 |  |
| Energetic | Uncommon | BFG | WORKS | Emits twice as many BFG rays | rays=80 | rolls on the BFG 9000 only (the roll rule, RSLD_Reroll.Fits): never on BFG 10k / Nuke / Unmaker / Hellish (owner 12-07). |
| Flak | Uncommon | Pi Cg | WORKS | Aerial enemies are surrounded by explosions on hit | lo=16, hi=32, radius=128, z=32, gaplo=1, gaphi=4 | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| Focusing | Uncommon | Cg PR | WORKS | Increases in damage and accuracy the longer you shoot | max=100, t1=20, t2=40, t3=60, t4=80, s0=5.6, s1=4.5, s2=3.4, s3=2.3, s4=1.2, s5=0.1, d0=5, d1=6, d2=7, d3=8, d4=9, d5=10 |  |
| GroupTherapy | Uncommon | RL | WORKS | Does no splash damage, but if it kills, nearby enemies explode | add=128, radius=512, hit=20, expl=128 | Kinetic / GroupTherapy move the projectile's own blast (BlastOf) onto the hit. |
| Hardened | Uncommon | all 9 | WORKS | Green armors count as Blue armors [PASSIVE] |  |  |
| Heavy | Uncommon | Fi Pi Sg SS Cg RL PR BFG | RETOOLED | Greatly increased knockback | kick=4000 | l2_g2x.zs: knockback 4000 on our projectiles (LDHeavyRocket / PlasmaBall / BFGBall) and VR punches (LDHeavyFistsPuff). Never rolls on the RailGun (rails, no projectile to ride; the roll rule, RSLD_... |
| Hunting | Uncommon | Fi Pi Sg SS Cg RL PR BFG | WORKS | Slower firerate, but higher damage and knockback | pi_cyc=23, pi_rf=5, pi_dmg=15, kick=160 |  |
| Hyper | Uncommon | RL PR BFG | FIXED | Projectiles accelerate constantly | scale=1.05 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Igniting | Uncommon | all 9 | WORKS | Enemies periodically generate an AOE fire after being hit |  |  |
| Illuminating | Uncommon | RL PR BFG | FIXED | Projectiles light up levels greatly, glow while idle | rk_r=1.0, rk_g=0.7, rk_b=0.0, rk_size=96, rk_size2=144, rk_chance=0.2, pl_r=0.0, pl_g=0.1, pl_b=1.0, pl_size=192, bfg_r=0.0, bfg_g=1.0, bfg_b=0.0, bfg_size=800, idleRocket_r=0.9, idleRocket_g=0.9, idleRocket_b=0.6, idleRocket_size=120, idleRocket_size2=180,... | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Incinerating | Uncommon | all 9 | WORKS | Killed enemies burn up after a short time, destroying corpse |  |  |
| Infiltrator | Uncommon | all 9 | WORKS | Killing enemies gives you a short extendable invisibility |  |  |
| Lunging | Uncommon | Fi | WORKS | Launches you fist extended in the direction you are looking | dmg=4, range=96 | handler.zs IsStrike counts blade hits as strikes (one condition). |
| Medic | Uncommon | all 9 | WORKS | You share health items with other players [PASSIVE] |  |  |
| Mysterious | Uncommon | RL PR BFG | FIXED | It is a mystery | period=13, dist=32 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Optional | Uncommon | Pi Sg SS Cg RL PR BFG | WORKS | Can fire weaker shots without ammo | sg_dmg=2, rk_dmg=8, pl_dmg=2, bfg_dmg=40, rk_expl=51, rk_rad=51, bfg_rays=20, bfg_raydmg=7 |  |
| Painful | Uncommon | all 9 | WORKS | Attacks always flinch enemies |  |  |
| ProStrat | Uncommon | all 9 | WORKS | While strafing, does 2x damage | base=5, dmg=10 |  |
| Proximity | Uncommon | RL PR BFG | FIXED | Fires stationary projectiles that float towards nearby enemies | drift_pl=5, drift_bf=1, speed=40, decel=0.9, drift=2, reach=256, look=4, brake=0.5, pull=-0.5 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Rampaging | Uncommon | all 9 | WORKS | While holding forwards, does 2x damage | base=5, dmg=10 |  |
| Recycling | Uncommon | Pi Sg SS Cg RL PR BFG | WORKS | Gives small amounts of all other ammo types when fired | max=100, pi_ClipC=34, pi_ShellC=5, pi_RocketC=2, pi_CellC=13, sg_Clip=2, sg_ClipC=34, sg_ShellC=34, sg_RocketC=12, sg_CellC=88, ss_Clip=4, ss_ClipC=68, ss_ShellC=68, ss_RocketC=24, ss_Cell=1, ss_CellC=76, cg_ClipC=34, cg_ShellC=5, cg_RocketC=2, cg_CellC=13,... |  |
| Redirecting | Uncommon | RL PR BFG | FIXED | Shots bounce off surfaces towards enemies once | count=2, turn=90, chance=256 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Scattering | Uncommon | BFG | RETOOLED | Fires BFG rays directly for less ammo | cost=20 | RSLD_G4Fx.OnMissile: on the other BFG-slot guns where their projectile lands, once a pull (Stasis on every projectile); a projectile gone the tic it bursts keeps its spot / angle / first hit. |
| Scrounger | Uncommon | all 9 | WORKS | Pickup 20% more ammo from ammo items [PASSIVE]   [STACKS] | clip_base=10, clip_add=2, shell_base=4, shell_add=1, rocket_base=1, rocket_add=1 |  |
| Sensing | Uncommon | all 9 | WORKS | Displays nearby enemies, barrels and items on the map | every=35, radius=1024 |  |
| Serious | Uncommon | Pi Sg SS Cg RL PR BFG | WORKS | While holding backwards, does 2x damage | base=5, dmg=10 |  |
| Shielding | Uncommon | Cg PR | WORKS | While attacking, deploys an energy shield in front of you | ahead=32 |  |
| Shockwave | Uncommon | BFG | RETOOLED | Explodes instead of emitting BFG rays | dmg=600, rad=256 | RSLD_G4Fx.OnMissile: on the other BFG-slot guns where their projectile lands, once a pull (Stasis on every projectile); a projectile gone the tic it bursts keeps its spot / angle / first hit. |
| Sluggish | Uncommon | RL PR BFG | FIXED | Projectiles deaccelerate constantly, rip through enemies | scale=0.98, vfull=8.0, vmin=0.05, stop=1 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Thieving | Uncommon | Fi Cs | WORKS | Gain small amounts of random ammo when hitting enemies | chance=192, skipclip=96, skipshell=64, skiprocket=128 |  |
| Transmogrifier | Uncommon | Pi Sg SS Cg RL PR BFG | WORKS | Uses other ammo types when it runs out of main ammo type | pi_Clip=1, pi_Shell=1, pi_Cell=1, pi_RocketAmmo=1, sg_Shell=1, sg_Clip=7, sg_Cell=1, sg_RocketAmmo=1, ss_Shell=2, ss_Clip=20, ss_Cell=3, ss_RocketAmmo=1, cg_Clip=1, cg_Shell=1, cg_Cell=1, cg_RocketAmmo=1, rl_RocketAmmo=1, rl_Clip=10, rl_Shell=2, rl_Cell=4, ... |  |
| Unlikely | Uncommon | Pi Sg SS Cg RL PR BFG | WORKS | Shots have a 33% chance of not consuming ammo | chance=84 |  |
| WarmUp | Uncommon | all 9 | WORKS | Killing five enemies on the level gives you berserk | kills=4 |  |
| Accelerator | Rare | RL PR BFG | FIXED | Fires instant hitting attacks | expl=128, rl_pre=8 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Advanced | Rare | Pi | WORKS | Fires rapidly, does more damage, but needs reloading | dmg_lo=18, dmg_hi=21, spread=2.2, cyc=4, loop=1 |  |
| Beam | Rare | PR BFG | WORKS | Fires a constant, high damage energy beam | pr_dmg=5, pr_rnd=8, pr_fdmg=5, pr_cell=1, pr_min=2, pr_lead=0, bf_dmg=5, bf_rnd=8, bf_fdmg=15, bf_cell=1, bf_min=2, bf_lead=25, len=77, fwd=15 |  |
| Blaster | Rare | Fi | WORKS | Holding fire will cause you to fire plasma balls slowly | lead1=4, lead2=6, lead3=6, loop=19, loop_rf=5, dmg=30, speed=35, dmg_bers=90, speed_bers=30 | handler.zs IsStrike counts blade hits as strikes (one condition). |
| Blazing | Rare | RL PR BFG | WORKS | Fires a constant, short range, flamethrower | rl_lead=1, pr_lead=1, bf_lead=10, spread=2.0, bf_side=5, bf_cell=1, rl_fuel=1, rl_first=10, rl_refill=25 |  |
| Blessed | Rare | all 9 | WORKS | Attacks do triple damage to Hell Nobles HELL KNIGHT I BARON OF HELL | mult=3.0 |  |
| Chronostrike | Rare | all 9 | WORKS | Start maps or respawn with 10 seconds of timefreeze [PASSIVE]   [STACKS] |  |  |
| Concentrating | Rare | RL PR BFG | FIXED | Projectiles increase in damage the longer they fly | max=1000, base=100 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| CQC | Rare | Pi Sg SS Cg | WORKS | Triple damage, but with greatly decreased accuracy | base=5, dmg=15, spreadbase=5.6, spread=16.8 |  |
| Decaying | Rare | all 9 | WORKS | Extreme damage randomization | hi=30, rocket_hi=320 |  |
| Desperate | Rare | all 9 | WORKS | When attacking below 26% health, gives moments of invincibility | hp=26 |  |
| Doubletap | Rare | Sg SS | WORKS | Attack twice before reloading, costs only 1 shot |  |  |
| DualWield | Rare | Pi | STRIPPED | Twin pistols with increased stats |  | unchanged (RSLD_Reroll.IsDropped); BD22 Dual Pistols gate kept |
| Entrenched | Rare | Cg PR | WORKS | While firing, makes you immobile and gives you 50% resist and 2x damage | cg_dmg=10, resist=0.5 |  |
| Explosive | Rare | all 9 | RETOOLED | Shots explode for small radius damage | dmg=15, radius=64, full=64, rk_puffs=4, rk_off=32 | l2_g2x.zs: LegenDoom's 15/64 blasts where a projectile bursts (4 at 32 for rocket / BFG), where a punch / cut / flame lands. Never rolls on the RailGun (rails, no projectile to ride; the roll rule,... |
| Extended | Rare | Fi Cs | RETOOLED | Has longer range | fi_range=256, cs_range=256 | l2_flame.zs: Lacerating ramps on what you keep burning; Extended flames x2 speed (LegenDoom x3.94 capped); Imaginary flames start at what you point at (512). |
| Ghostly | Rare | all 9 | WORKS | Invisibility gives 90% damage resistance and AOE immunity [PASSIVE] |  |  |
| HighExplosive | Rare | RL | FIXED | Explosions are twice as big | rad=256 | IsBlast claims GrenadeExplosion at its own 100/300; an inside blast (Devastator / Incendiary) gets the damage part only. |
| Hopeful | Rare | all 9 | WORKS | Killing an enemy while below 33% health restores you to 33% |  |  |
| Illegal | Rare | Pi Sg SS Cg RL PR BFG | WORKS | Can attack without ammo, but makes enemies angry |  |  |
| Improbable | Rare | Pi Sg SS Cg RL PR BFG | WORKS | Shots have a 66% chance of not consuming ammo | chance=169 |  |
| Intimidating | Rare | all 9 | WORKS | Invulnerability also gives you damage and fright effects [PASSIVE] |  |  |
| Killstreaker | Rare | all 9 | WORKS | Killing enemies gives you a short, extendable speed boost |  |  |
| Lucky | Rare | all 9 | WORKS | Has a chance of firing a max damage 5x strength attack | chance=58, base=5, dmg=75 |  |
| Marksman | Rare | all 9 | WORKS | Always does maximum damage | dmg=15, normal=5, rocket=160 |  |
| Nuclear | Rare | Pi Sg SS Cg RL PR BFG | WORKS | Does less damage, has infinite ammo | sg_dmg=3, rk_dmg=12, rk_expl=77, rk_rad=77, pl_dmg=3, bfg_dmg=60, bfg_rays=30, bfg_raydmg=10 | Kinetic / GroupTherapy move the projectile's own blast (BlastOf) onto the hit. |
| Patient | Rare | Pi Sg SS Cg RL PR BFG | WORKS | Builds up damage multipliers slowly, consumed upon firing | div=10, every=35, max=50 |  |
| Perfect | Rare | Pi Cg | FIXED | Shots do max double damage, 100% accuracy, misses jam the gun | dmg=30, spread=0, jam_s=1, hitguard=6 | reads the hand's own gun's legendary (RSLD_L2.Eff). |
| PointBlank | Rare | Pi Cg | WORKS | Decreased accuracy, but any shots that hit don't consume ammo | pi_spread=5.6, cg_spread=16.8, take=1 | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| Rapid | Rare | all 9 | RETOOLED | Fires twice as fast | pi_cyc=12, pi_rf=5 | the faster cycle becomes the strike's damage (Rapid x2, Trailblazing by health 75/50/25) on punches, cuts and blades. |
| Resourceful | Rare | all 9 | WORKS | Health and Armor Bonuses also give their alternate bonus type [PASSIVE] |  |  |
| Sadistic | Rare | all 9 | WORKS | Each shot that hits an enemy without killing gives you a health bonus |  |  |
| Scavenging | Rare | Fi Cs | WORKS | Attacks give you armor from enemies | steal=0.5, stealberserk=0.1 |  |
| Scrapper | Rare | all 9 | WORKS | Attacks do triple damage to cybernetic enemies ARACHNOTRON I REVENANT I MANCUBUS | mult=3.0 |  |
| Seeker | Rare | RL PR BFG | FIXED | Shots home in on enemies | turn=5, look=20 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Shaman | Rare | all 9 | WORKS | Powerups affect all players [PASSIVE] |  |  |
| ShapedCharge | Rare | RL | FIXED | Explosions won't harm owner | flags=0 | IsBlast claims GrenadeExplosion at its own 100/300; an inside blast (Devastator / Incendiary) gets the damage part only. |
| Sniper | Rare | Pi Sg SS Cg | WORKS | 100% accurate | spread=0 | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| Spamtastic | Rare | RL PR BFG | FIXED | Projectiles rapidly fire smaller projectiles randomly | skip=230, div=3, expl=42, bfg_div=3, scale=0.33 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| SteadyShot | Rare | Pi | WORKS | While crouching, do triple damage and have perfect accuracy | base=5, dmg=15, spread=0, viewheight=30 |  |
| Suppression | Rare | PR | WORKS | Fires inaccurate miniplasma, but only uses 1 ammo per 5 shots | spread=15.0, vspread=5.0, div=5, scale=0.2 | never rolls on the RailGun (the roll rule; rails reworked later). |
| Suspenseful | Rare | Pi Sg SS Cg | WORKS | Each missed shot gives you a damage boost for your next shot | base=5, max=20 | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| TORGUE | Rare | RL | WORKS | Amplified explosion, causes enemies to explode on death | expl=256, rad=256, give=300, chain=128 | Kinetic / GroupTherapy move the projectile's own blast (BlastOf) onto the hit. |
| Vacuum | Rare | RL PR BFG | FIXED | Projectiles pull in enemies as they travel | force=-160, range=1024 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Vampiric | Rare | Fi Cs | WORKS | Attacks drain life from enemies | steal=0.5, stealberserk=0.1 |  |
| Vidmaster | Rare | RL | FIXED | Explosions do full damage over their entire radius | full=128 | IsBlast claims GrenadeExplosion at its own 100/300; an inside blast (Devastator / Incendiary) gets the damage part only. |
| Waveform | Rare | PR | WORKS | Fires a double wave of plasma back and forth | xspeed=1.0, xdist=3.0, index=32 | never rolls on the RailGun (the roll rule; rails reworked later). |
| Whittling | Rare | all 9 | WORKS | Each attack applies a stacking damage resistance debuff to your targets |  |  |
| Wildfire | Rare | all 9 | WORKS | Start maps or respawn FUCKING INVINCIBLE [PASSIVE]   [STACKS] |  |  |
| WindUp | Rare | Cg PR | WORKS | Starts slowly, winds up to 1 tic firing speed | max=70, t1=20, t2=50, c0=3, c1=2, c2=1 |  |
| Annihilating | Epic | BFG | RETOOLED | Dangerous explosion on impact, rays also explode | expl=256, rad=256, rayexpl=64, rayrad=64 | RSLD_G4Fx.OnMissile: on the other BFG-slot guns where their projectile lands, once a pull (Stasis on every projectile); a projectile gone the tic it bursts keeps its spot / angle / first hit. |
| Artifact | Epic | all 9 | WORKS | Gain a random powerup on kill every 30 seconds |  |  |
| Augmented | Epic | all 9 | WORKS | Armor bonuses give damage resist, health gives 1.5x damage [PASSIVE] | givers=1 |  |
| Bloodthirsty | Epic | all 9 | WORKS | Killing enemies gives you multiple health bonuses |  |  |
| Champion | Epic | all 9 | WORKS | Berserks give an additional five extra powerups [PASSIVE]   [STACKS] | givers=2 |  |
| Collector | Epic | all 9 | WORKS | Gain a health bonus from picking up ammo [PASSIVE]   [STACKS] |  |  |
| Convincing | Epic | all 9 | WORKS | Does no damage, but can mindcontrol enemies you hit | rocket_r=160, bfg_r=256, tokens=30 | none (a rocket's blast actor still hurts: noted) |
| Crippling | Epic | all 9 | WORKS | Attacks give the enemy a 50% damage debuff |  |  |
| Cursed | Epic | Pi Sg SS Cg RL PR BFG | RETOOLED | Does 4x damage, but any missed shot hurts you | dmg=20, self=5, cooldown=2, hitguard=2, proj_mult=4, rk_expl_mult=4 | l2_g2x.zs: projectiles x4 (rockets x4 blast); a projectile that hits no monster costs 5 health (2-tic guard). Never rolls on the RailGun (rails, no projectile to ride; the roll rule, RSLD_Reroll.Fi... |
| DemonSlayer | Epic | all 9 | WORKS | Does quad damage to Legendary enemies | mult=4.0 |  |
| Divine | Epic | all 9 | WORKS | Killing an enemy gives you momentary stackable invulnerability |  |  |
| Endless | Epic | all 9 | WORKS | Killing an enemy gives you a burst of stackable infinite ammo |  |  |
| Facekicking | Epic | Fi | FIXED | Kicks enemies, can do jump kicks in midair | kick=20, kick_bers=200, kick_range=120, jump=40, jump_bers=400, jump_range=100, cooldown=40, ahead=32 | on a blade LegenDoom's kick ratio (kick / 11) instead. |
| Favoured | Epic | all 9 | STRIPPED | Does more damage the less weapons you have | base=50, per=5, normal=5, weapons=9 | unchanged (RSLD_Reroll.IsDropped) |
| Freezing | Epic | all 9 | WORKS | Impacts cause constant low AOE damage to enemies and slows them |  |  |
| Gauss | Epic | Pi Sg SS Cg | WORKS | Shots pierce through enemies | duration=1, sparsity=2.0, drift=0.0 | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| Goldeneye | Epic | RL | WORKS | Direct hits cause constant explosions around enemies | tmin=18, tmax=30, dmin=16, dmax=32, rad=128, imin=3, imax=6 | Kinetic / GroupTherapy move the projectile's own blast (BlastOf) onto the hit. |
| GyroJet | Epic | Cg | WORKS | Fires mini-missiles |  | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| Gyrojet | Epic | Pi Sg SS | WORKS | Fires mini-missiles |  | Assault Shotgun / Revolver now get their own volley spread (ld_g2_spread.zs). |
| Heroic | Epic | all 9 | WORKS | Attacks do triple damage to bosses CYBERDEMON I SPIDER MASTERMIND | mult=3.0 |  |
| Imaginary | Epic | Cs | RETOOLED | Uses the power of your mind | range=512 | l2_flame.zs: Lacerating ramps on what you keep burning; Extended flames x2 speed (LegenDoom x3.94 capped); Imaginary flames start at what you point at (512). |
| Impossible | Epic | Pi Sg SS Cg RL PR BFG | WORKS | Shots have a 50% chance of generating ammo instead of using ammo | chance=128, gen=1 |  |
| Irradiated | Epic | RL PR BFG | FIXED | Fires radiation pulses that do AOE damage constantly | dmg=20, rad=256, period=35, pl_dmg=5, bfg_dmg=100 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Lacerating | Epic | Cs | RETOOLED | Does more damage the longer you saw enemies | add=4, div=4, max=40, timer=10 | l2_flame.zs: Lacerating ramps on what you keep burning; Extended flames x2 speed (LegenDoom x3.94 capped); Imaginary flames start at what you point at (512). |
| Machine | Epic | Pi | WORKS | Fires extremely rapidly and does double damage | base=5, dmg=10, shottics=2, normaltics=4, normalend=15 |  |
| Murderous | Epic | all 9 | WORKS | Killing enemies gives you a short, extendable 3x damage boost |  |  |
| NanoCircuit | Epic | all 9 | WORKS | Attacks have a chance of giving a health and armor bonus | chance=174 |  |
| NorthernStar | Epic | Fi | WORKS | Rapid punching that stuns and delays damage | thrust=20000, trad=20, tfull=20, stun=60, dmg=35 | handler.zs IsStrike counts blade hits as strikes (one condition). |
| OnePunch | Epic | Fi | WORKS | Attack has a huge cooldown, unleashes a line of destruction | charge=4, dmg=10000, range=96, cooldown=-60, p_speed=80, p_dmg=50, p_scale=0.6, p_rad=32, p_dist=200, p_grow=0.04, p_dscale=1.5, p_ddist=256, p_high=96 | handler.zs IsStrike counts blade hits as strikes (one condition). |
| Overflowing | Epic | all 9 | WORKS | Gains a bonus effect for each ammo type maxed | bul_aoe=5, bul_aoerad=15, rk_aoe=20, rk_aoerad=160, pl_aoe=5, pl_aoerad=40, bfg_aoe=100, bfg_aoerad=800, rk_cell=30, pl_cell=8, bfg_cell=150, bul_cell=1.5, sg_n=7, sg_extra=4, ss_n=20, ss_extra=10 |  |
| Overkill | Epic | RL | FIXED | Fires giga-missiles that use 5x the ammo | dmg=200, expl=1280, rad=640, ammo=5, cooldown=92 | Kind: Devastator / Hellish minis are rockets, BFG 10k ball and Unmaker lasers are plasma; each projectile its own blast (BlastOf). Radius changes cannot reach a blast inside the projectile (Devasta... |
| Persistent | Epic | all 9 | WORKS | Does a stacking DoT to enemies when hit | bleeds=8, every=35, dmg=5 |  |
| Plasmatic | Epic | Pi Sg SS Cg RL | FIXED | Fires powerful plasma projectiles | rk_min=6, rk_max=13 | RSLD_G3.Kind skips glass breakers; the Devastator's 4 minis become LegenDoom plasma rockets (their own 7/120 blast). Pistol / shotgun / rifle / minigun / MG42 / SMG / MP40 / revolvers / sniper / RL... |
| Prototype | Epic | BFG | WORKS | Sprays huge amounts of plasma projectiles | lead=15, cell=1, spread=2, side=2 |  |
| Raycaster | Epic | RL | WORKS | Rockets emit BFG rays | rays=20, expl=64, rad=128 | Kinetic / GroupTherapy move the projectile's own blast (BlastOf) onto the hit. |
| ShortRange | Epic | Pi Sg SS Cg RL PR BFG | RETOOLED | Fires multiple attacks that disappear very quickly | r1=200, r2=150, r3=100, proj_n=3, reaction=5 | l2_g2x.zs: three projectiles on one line bursting at LegenDoom's reach (ReactionTime 5 x its speed). Never rolls on the RailGun (rails, no projectile to ride; the roll rule, RSLD_Reroll.Fits; rails... |
| SixShooter | Epic | Pi | WORKS | Does 10x damage, slower fire rate | dmg_lo=50, dmg_hi=150, spread=0 |  |
| Soulstorm | Epic | all 9 | WORKS | Soulspheres and Megaspheres are enhanced [PASSIVE] | givers=2 |  |
| Thematic | Epic | all 9 | WORKS | Does more damage the more Thematic weapons you have |  |  |
| TripleThreat | Epic | all 9 | RETOOLED | Fires a spread of three shots | offset=15, proj_offset=15, fi_range=64, cs_range=65, cs_jitter=2.8125 | l2_g2x.zs: two more projectiles at +-15; a punch / cut also hits at +-15 deg at LegenDoom reach 64 / 65; flame guns throw flames at +-15. Never rolls on the RailGun (rails, no projectile to ride; t... |
| TwinShot | Epic | all 9 | RETOOLED | Fires two shots for the price of one | sg_n=14, proj_spread=1 | l2_g2x.zs: a second projectile at +-1 deg; a punch / cut / blade / flame hit lands twice (x2). Never rolls on the RailGun (rails, no projectile to ride; the roll rule, RSLD_Reroll.Fits; rails rewor... |
| Unfathomable | Epic | Pi Sg SS Cg RL PR BFG | WORKS | Fires all your ammo in one shot |  |  |
| Unstoppable | Epic | all 9 | WORKS | Killing enemies gives you a short, extendable 50% damage resistance |  |  |
