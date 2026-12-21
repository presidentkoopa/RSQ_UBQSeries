# Handoff: the series economy (built 2026-12-19, brought up to date 2026-12-21)

> **Update, 2026-12-21 12:45. Two things changed; they win over anything older below.**
> - **Deliver to `C:\Users\Command\Desktop\RSQTEST`.** `Desktop\TEST` is retired: its three packs (Miniboss, Score, Gun Bonsai VR) are in RSQTEST,
>   and the owner wants one copy of each file, not two. Replace a pack there; never add a second folder.
> - **Work from the branch `structure-lane`, not `main`.** It is `main` with this economy work plus faster scripts in nearly every mod. A pack built from
>   `main` would put the slower scripts back into RSQTEST. Push to `structure-lane` until the owner has it merged into `main`. Settings there
>   are read by their bare names: `design/ENGINE_COST_RULEBOOK.md` says how to write them.

> **Update, 2026-12-21 07:15. This is the one current set of notes.** The owner had two sets on his Desktop and did not
> know which was right. The 04:55 set (`RSQ_Economy`) was written before anything was built; the 17:13 set (`RSQ Economy
> Handoff 2026-12-19`) matched the repo. Both are replaced by the Desktop folder `RSQ Economy Notes 2026-12-21`, which is
> a copy of this file and the files it names. The repo is the master: change it there first, then hand him a new copy.
>
> - **Checked against the code 12-21:** all 34 settings listed in section 2 have the defaults it gives.
> - **His rotation folder has the economy builds:** its RSQ Miniboss and BD22 VR Reloaded 3.0.6.16 are byte for byte the
>   repo's; Score, Gun Bonsai VR, VisualRewards, SlowMo, Saber and Monsters match by size.
> - **Baseline boot 12-21,** his files, his order, Ultra-Violence, Doom II: MAP01 loads with no error outside the known
>   list. The scan reads 3,733 monsters, one miniboss every 124, 35 in the set, scale x1.00: the same as section 3.
> - Nothing here has been played in the headset that we know of.
> - **Deliver to `C:\Users\Command\Desktop\RSQTEST`** (owner 12-21; it was `Desktop\TEST` until 12:45), not the Desktop itself. The rotation folder is
>   connected read-only and must stay intact ("BE VERY CAREFUL IN MY CURRENTROTATION FOLDER I NEED IT INTACT").
>
> **Update, 2026-12-21, later the same morning: resized for more than one miniboss a map** (`design/ECONOMY.md` section 12;
> CHANGELOG). Owner 07:44, asked for a headset report: "why are you asking me that? isn't there data in there to do
> something? this is a math thing, not an emotional one". **Work balance out from the code and the maps; do not wait for a
> report.** Built: minibosses spread over the map, one fight's worth of Rank a map, one miniboss life crate a map
> (`rsqmb_win_crates` 1), a fight's points kept off the 1UP bar (`rs_score_fight_fills` off), the map's count taken once.
> Then, owner 08:41 ("I like the sound of that. make those changes, deliver, and I will get you a response"): **gun level
> costs by the whole run** (section 12) and the first level's stale price. Delivered to Desktop\TEST (now in Desktop\RSQTEST), all three together:
> RSQ_Miniboss.pk3, RSQ_Score.pk3, RSQ_GunBonsaiVR.pk3. **He is testing and will answer.** Not read on the rig: ExMy packs
> (needs his doom.wad). **Next:** the "Boss" wording, banner words shown to him first; the unmeasured
> upgrade damage; per-gun cards, one gun first.

For the next lane on the RSQ UBQ Series ("Doom Arcade VR", QuestZDoom 17.3) economy. Written 13:05 on 2026-12-19,
after a session that ran 04:55-08:10. Everything below is committed and pushed to `presidentkoopa/rsq_ubqseries` main
(last economy commit `9fae2fc0b`, plus this handoff's commit). Nothing has been played in the headset yet: the owner is
testing it "for a few days".

## 1. Where it stands

The economy the owner signed off in `design/ECONOMY.md` section 8 is built and on by default. On top of it, the same
day: a map pack scanner sizes the game to whatever maps are loaded, minibosses come by the pack (one every N monsters,
not one a map), fights shrink with the player's real power, and Rank moves slower and follows map size. The owner's
ruling at 06:30 makes all of this **default play**, not an opt-in: "this monster and economy shit is game balance".

## 2. What was built, by mod

Settings are console names; every one has a menu row with a tooltip and a README row.

### RSQ Miniboss (`Miniboss/`)

| What | Setting (default) | Where |
|---|---|---|
| **Minibosses by the Map Pack:** a map holds its monsters / N minibosses, 1 to 5. N = the set's monsters / 30, kept 60 to 250. A set of 1-2 maps (single map, hub map) uses Doom II's pace, one every 124. Off: Per Map Cap | `rsqmb_bf_dynamic` (on), `rsqmb_bf_pack_fights` (30), `rsqmb_bf_space_min` (60), `rsqmb_bf_space_max` (250), `rsqmb_bf_dyn_cap` (5), `rsqmb_bf_cap1` (1, used when off) | `mapscan.zs FightEvery/MapFights`, `bossfight.zs MapCap` |
| "This map holds N minibosses." printed a second in when N > 1 | - | `mapscan.zs RSQMB_MapScanRun` |
| **Meter Follows Map Size:** fill x 117 x the map's minibosses / its monsters, x0.1 to x2 | `rsqmb_bf_mapsize` (on) | `bossfight.zs Fill` |
| **Map Set Scan:** reads the current map's SET (its chain of next maps, a game's episodes together, its secret maps; a loop counts), Doom / Hexen / UDMF formats, 18 stock monsters valued by the loaded set's health table (BD22+XMVE / BD22 / Doom). Learns as you play: real counts kept by map, maps ahead forecast from them. Writes `rsqmb_set_scale` (x0.25 to x10) | `rsqmb_scan` (on), `rsqmb_scan_debug` (off) | `mapscan.zs`, `mapchain.zs SetOf/SetMaps` |
| **Fights Respect Your Upgrades:** a miniboss's and Big Boss's life is divided by the player's earned power: legendary color mean x power past Red x crit over base x Gun Bonsai's upgrade multiplier | `rsqmb_boss_ttk_fair` (on), `rsqmb_power_pastred` (on), `rsqmb_boss_ttk_gb` (on) | `power.zs Earned`, `bigfix.zs` |
| **Rank:** Slow Rank (every move x0.2, x max(1, 7/(n-2)) with the ceiling on); REVENGE pays 0; Ceiling Follows Map Size (ceiling by the share of the set's monster health behind you) | `rsqmb_rank_slow` (on), `rsqmb_rank_ceil_size` (on), `rsqmb_rank_ceiling` (on) | `rank.zs`, `mapchain.zs HealthShare` |
| **Wins:** miniboss = 1 gun level on the map's top gun (owner confirmed 07:12 "Keep 1 gun level"); Big Boss = 2 player levels + 1 gun level on each hand's gun | `rsqmb_win_plevels` (1, gun levels), `rsqmb_bigwin_plevels` (2), `rsqmb_bigwin_guns` (1) | `tierup.zs` |
| **Kiosk:** drop rolls at World Tier + 1 (bug 7.1); Price by Gun (x0.6 Pistol/Axe/Sniper/Grenade Launcher, x1.5 Revolver/AssaultShotgun/SSG/MG42/Rocket/Incendiary/Plasma/BFG/Unmaker/HellishMissile/FlameCannon, rounded to 10); the "Regular Customer" card (Gun Bonsai VR, 3 levels): 1 = one more offer, 2 = LUCKY can cost 300 gold instead of a life, 3 = a second purchase at double price; LUCKY's card says it re-rolls ("1 LIFE: +1 RARITY, NEW EFFECT") | `rsqmb_kiosk_gunprice` (on), `rsqmb_kiosk_lucky_gold` (300) | `kiosk.zs` |

### RSQ Score (`Score/`)

| What | Setting (default) |
|---|---|
| 1UP bar sized to about **1 life a map**: expected points x (1.4 + the tier row) x Rank, rounded to 5,000, min 5,000 | `rs_score_lives_per_map` (1) |
| Third census at tic 35 so BD22/XMVE monsters count (bug 7.21: MAP08 counted 5 monsters, 800 points, before) | - |
| Fewest Monsters 140 -> 1 (saved 140 migrated, cfgver 6) | `rs_score_monstermin` (1) |
| Gold fractions carried, never rounded a deposit; crit cap via `CritCap()`; Steady Eye step 0.04 | - |
| Tier rows 0.05 a color (Green .10 ... Red .50, Abyss .55) | - |
| **Risen Monster Pay:** a body that already paid gives 25% when raised and killed again; a late arrival still pays Raised Monster Pay (100) the first time | `rs_score_risenpercent` (25) |

### RSQ Gun Bonsai VR (`GunBonsaiOffhandVR/`)

| What | Setting (default) |
|---|---|
| The switch: on by default, renamed so saved "off" does not stick ("Expanded Gun Bonsai"; **the owner does not use that word**, describe what the row does) | `rsq_gb_expanded1` (1) |
| Level N costs (4000 + 2000 x (N-1)) x the set scale (by the whole run since 12-21) | `rsq_gb_level_step` (2000), `rsq_gb_set_scale` (on) |
| Cards: Adrenal 6 a level; Regular Customer (3 levels, above); Hard Hitter 0.25 a level; Grenade Belt +2 a level and a gift on a Boss win; Ammo Belt no longer offered | `rsq/zscript/series.zs` |
| Wins give gun levels through the service: "gun.levels.add", "gun.levels.hands", "boss.won" | `rsq/zscript/service.zs` |
| **Risen Monster XP:** a raised monster pays 25% of its XP (marked `RSQGB_Risen` on WorldThingRevived) | `rsq_gb_risen_xp` (25) |
| **"damage.earned"** service: what the upgrades multiply damage by (shot after/before upgrades x upgrades' own damage over shots), over about the last minute of fire, 1 to 6 | `PerPlayerStats.zsc RSQ_EarnedMult` |

### Others

| Mod | What | Setting (default) |
|---|---|---|
| RSQ VisualRewards | Tier-sized gold fountains: miniboss 40 + 8 x (tier-1) bits, Big Boss 180 + 20 x (tier-1) (about 200-560 gold a miniboss) | `rsqvr_gold_tiered` (on), `rsqvr_gold_boss_base` (40), `rsqvr_gold_boss_step` (8), `rsqvr_gold_bigboss` (180), `rsqvr_gold_big_step` (20) |
| RSQ SlowMo | Shove costs adrenaline (no slow motion if short); wrist burst -5 a level of Adrenal (min 10) | `rsqsm_shove_adr` (10) |
| RSQ Saber | Remote pays Score and heals only the first 2 rounds a map | `ubqs_remote_paid` (2) |
| RSQ Monsters | FireBlu takes fire x0.5 (was 0.25); Gray only halves explosions (was x0.65 of everything) | - |
| BD22 VR Reloaded (other repo) | Kiosk re-roll keeps BD22 VR's own effects (7.2); MG42 no longer answers to "Machinegun" (7.3), with a save migration. Shipped in 3.0.6.6; **the owner's current build is 3.0.6.16** from another lane, which contains it | `src/zscript/rsld/kiosk.zs`, `data.zs`, `pickup.zs` |

## 2b. The scanner in plain words (as explained to the owner, 16:49-16:52)

**It is a living system, not a list of supported packs.** The owner had thought the series was "cleared for certain
mappacks only"; the packs read today were checks of the reader, not a whitelist. Any pack he loads is read the same way.

- **When a map starts,** it finds the run of maps the game will play from there (a megawad's 32, an Ultimate Doom
  game's episodes together, its secret maps, a pack that loops back to its first map), opens those maps and counts the
  monsters placed for his skill: Doom, Hexen and UDMF formats, in a WAD or a pk3.
- **A second into each map,** it counts what is really there (Brutal Doom's and XMVE's monsters, the spawn adjuster, a
  pack's own monsters), keeps that count, and corrects its forecast of the maps ahead. A pack made mostly of its own
  monsters (Ashes) starts rough and gets accurate as he plays.
- **From those counts it sets:** how many minibosses each map holds (about 30 a run, up to 5 on a big map), how fast
  the meter fills, how high the Rank ceiling goes on each map, and what a gun level costs.
- **A single map, or a map reached from a hub** (RAMP, a Compendium's lobby), stands alone at Doom II's pace: one
  miniboss for about every 124 monsters.
- **What it cannot do:** name a pack's own monsters before he reaches them (the engine gives mods no list of which
  number is which monster). Learning a second into each map covers it.
- **Print Map Set Scan** (Miniboss menu, Map Set) shows what it read; that printout is what to ask him for when a pack
  feels wrong.

**Gold, indirectly** (owner: "this has a hand in gold too?"). The scanner sets no gold amount and no price. But gold's
default source is the miniboss fountain (plus the Big Boss's and legendary Champions'; ordinary kills pay none), so:

- **How many fountains:** the scanner sets the miniboss count, about 30 a run whatever its length. A 9-map pack pays
  about Doom II's total gold, not a third of it.
- **How big each is:** a fountain grows with monster color, about 200 gold at the first color up to 560 at Red; the
  scanner sets how fast that color can climb (the Rank ceiling), so fountains grow at the run's own pace.
- **Kiosk prices do not follow the pack:** by rarity, x0.6 on cheap guns and x1.5 on strong ones. With fights held
  near 30 a run, gold and prices stay in step.
- **Runs rich:** a long run at the 250-monster spacing limit (TUD D30, about 67 minibosses) pays about twice Doom II's
  fountains and kiosks. The dial is Most Monsters a Miniboss.

**Documented for players** in RSQ Miniboss's README, "Your maps" (under How to play), and for developers in
`design/ECONOMY.md` section 9, `mapscan.zs`'s header and `design/PACKS_SCANNED_2026-12-19.md`.

## 2c. The progression, in one place (as summarized to the owner, 16:13)

- **Monster color climbs to Red over the run's length:** the Rank ceiling rises with the monster health behind you,
  not the map count (Doom II: Cyan from MAP10, Yellow MAP17, Red MAP28). Rank moves 5x slower; REVENGE pays nothing.
- **Power comes in fights:** about 30 minibosses a run. A miniboss win: 1 gun level on the map's top gun, a kiosk and a
  gold fountain. A Big Boss win: 2 player levels and 1 level on each hand's gun.
- **Fights don't grow with you:** a miniboss's health is not raised by legendary color, power past Red, crit or Gun
  Bonsai upgrades, so a stronger player kills it faster (five Weapon Damage levels halve a 20 s fight).
- **Gun levels cost what the maps pay:** 4,000, 6,000, 8,000 ... x the run's monster health against Doom II's. A
  raised monster pays a quarter of its XP and Score the second time.
- **Gold has a purpose:** it comes from fights, and the kiosk spends it (prices by gun; the Regular Customer card:
  an extra offer, LUCKY for 300 gold, a second purchase at double price). At Red a Rare shows among the offers 98% of
  the time (was 55%).
- **Lives:** the 1UP bar is sized to about one life a map and counts Brutal Doom's and XMVE's monsters (it was 10,000
  on every map).
- **Owner, 16:13:** "Progression and gold has been handled for now. We still need to design per gun paths."

## 3. Numbers measured on the rig (owner's load order, Ultra-Violence)

- Kiosk at Red: a Rare among 3 offers 54.7% before -> 97.9% after. BD22 VR's own effects 0% -> 10-24%.
- Level cost L1/L5/L10: 4,000 / 12,000 / 22,000 on Doom II (old 4,000 / 20,000 / 40,000).
- MAP08 1UP bar 80,000 (expected points about 55,000).
- Raised Imp: Score 75 then 15; gun XP 60, 15, 15.
- Five levels of Weapon Damage: "damage.earned" x2.00; a 20 s miniboss life lasts 10.0 s.
- Slow Rank: MAP01, 27 kills, Rank 20.00 -> 27.19.
- Two minibosses on MAP09: both came, each dropped its kiosk, a third was refused.
- Scanner, against the files (`design/PACKS_SCANNED_2026-12-19.md`, 67 packs, 2,440 maps): Doom II one every 124, 35
  in the set; Alienated (UDMF) matches the file map for map; Compendium MM101 its own 32 maps (one every 183, 38);
  Augur Zenith (a loop) 22 maps, 32; Ultimate Doom 37; TNT 36; Plutonia 38.
- Rank ceiling on Doom II by size: Cyan from MAP10 (by maps MAP07), Yellow MAP17 (MAP15), Red MAP28 (MAP27).

## 4. Open: what the next lane should pick up

**The three below were the likely complaints on 12-19.** Item 1 was worked out and fixed on 12-21 (update above):

1. **Too generous on big maps?** Each extra miniboss on a map also gives its life crate, cigarette, gun level, helmet
   offer and Rank gain. The 1UP bar is sized to about one life a map before life crates, so a five-miniboss map can pay
   about six lives. Five long sets sit at the 250 ceiling and get 46-67 minibosses (TUD D30 67, 2022 A Doom Odyssey
   55, Ultimate Doom 2 49, Alien Vendetta 48, No End In Sight 46). Dials: Most Monsters a Miniboss, Minibosses a Map Pack.
2. **Huge single maps** (UAC VPRB Redux 1,054 monsters): 5 minibosses and level costs at x10.
3. **The Ashes games** start blind (55% their own monsters); the forecast fixes itself as maps are played.

Known gaps, not fixed:

- **A legendary's effect itself** does not shorten fights (only its color bonus); its size cannot be read from outside
  LegenDoom.
- **"damage.earned" from upgrades that deal their own damage** (poison, fire, lightning, blasts) was not measured: the
  rig's scripted blows did not land on its test monster (an unforced `DamageMobj` from the player took no health, before
  this change too). Use DMG_FORCED in probes, which skips ModifyDamage, or fire real weapons.
- **A Brutal Doom death that leaves a separate body** whose raise spawns a fresh monster pays as a new monster (Risen
  Monster Pay does not catch it).
- **Files over 400 MB** could not be copied to be read: `RAMP2023.pk3`, `Lexicon_MapSet_SuperMix_MAINFILE_beta-build-133.pk3`,
  `dragon-sector-remake-v1.2.pk3`. The scanner falls back to learning as you play on them.
- **Two packs did not load on the rig** for reasons outside the economy: Technicolor Antichrist Box (DECORATE error in
  BD22 VR Reloaded's `decorate.rsqdual`: "Weapon.AmmoGive1 is an unknown actor property") and RAMP 2022 (its own
  `animdefs.cc4`). Ask the owner whether they load for him.
- **Hang Time** card is still weak (kept as a minor card).
- **Player-visible "Boss"** (about 140 menu and tooltip lines on 12-21, 93 of them RSQ Miniboss's, plus banners such as
  BOSS DEFEATED!; the owner asked for "Boss" on screen on 2026-11-16, before the 12-19 terms, so show him the banner
  words first; Monsters' Black / White / EX Boss are tier names): some text still says "Boss" where the owner's terms are **miniboss** and **Big Boss**
  (e.g. Regular Customer's description: "The Boss kiosk treats you better"). Sweep the menus, tooltips and card text.
- **Melee and Grenade** README corrections are committed; their pk3s were not rebuilt (no code changed).
- **Series READMEs** (owner 16:49: "I need to make readmes for the series at some point"): RSQ Miniboss's README still
  says "colour" in 11 places (American spelling in everything a player sees); sweep the series' READMEs with the "Boss"
  terms above.
- `rs_score_lives_per_map`'s CVARINFO comment still says "with Expanded Gun Bonsai"; the sizing is default play now.

Planned, not built (owner: "we will come back to it"):

- **Per-gun cards** (`design/GBOVR_GAMEPLAY.md` section 9): 3-5 alt-fire cards per gun, leveled and toggled, parallel
  to LegenDoom because RSQ is modular with several weapon sets; LegenDoom's effects as the idea pool ("the shotvolver
  gets homing lasers").

Settled by the owner, do not reopen:

- Kill bits stay sized by monster color (Brutal Doom's Black Metal and Realism difficulties need them).
- Weapon Condition's worn gun hitting harder is his design ("im tired of traditional weapon condition").
- Minibosses are not the sole arbiter of tier up or down ("minibosses aren't the easiest fights, by design").
- One miniboss system with the multi-per-map options he already had; he asked for the dynamic count himself.

## 5. How the owner works (from this session)

- **Ask him, plainly and separately, when a decision is his.** Put the question last, on its own; don't bury it. Use
  the multiple-choice question tool with a recommendation and numbers.
- **Ask where a file is. Never fire folder-permission prompts on guesses.** He was angry when three were sent looking for
  doom2.wad ("why did you not ask me").
- **Read files before running things.** "why do you need to test anything when you can just open the wad and read the
  map and data": read the data first; use the rig to check the game's own reader against it.
- **Measure what matters once.** Not a before/after run for every change ("this is a math problem"), but not nothing
  either ("why is nothing measured?").
- **Terms:** miniboss and Big Boss. Never "regular Boss". Don't say "Expanded"; say what the row does.
- **American spelling** in everything a player sees. **Two motion controllers** for every design.
- **No subagents** without asking first (how many, what each does, roughly how much usage), and a clear yes.
- He plays in VR and wants a "complete" system to test for days, not a list of half-steps.

## 6. Environment

**Repos:** `presidentkoopa/rsq_ubqseries` (series mods; `pk3/RSQ_*.pk3` committed) and
`presidentkoopa/rsq_brutaldoom_reloaded` (BD22 VR Reloaded; `*.pk3` gitignored, `git add -f` the release and REMA).
Other lanes push to both all day (Ballistics, LaserSight, voxel pickups): `git fetch` and `git merge --ff-only
origin/structure-lane` before committing, and before any version bump. If a built pk3 conflicts, take theirs, merge, rebuild.

**Commit and push:** `git -c user.name="Claude" -c user.email="noreply@anthropic.com" commit ...`, then
`git -c push.negotiate=true push origin HEAD:structure-lane` (series repo; see the 12:45 update at the top).

**Build:** `RSQ_BD22=/path/to/rsq_brutaldoom_reloaded python3 tools/build_all.py Miniboss Score ...` -> `pk3/RSQ_*.pk3`.
Tooltips: `python3 tools/rsmenu/menutool.py tips <ModFolder>` after editing `// tip:` lines in MENUDEF.

**The rig** (`tools/rig/economy/README.md`): stage the rotation folder and doom2.wad read-only, run
`tools/rig/economy/setup.sh`, then `run.sh <name> <secs> "<console script>" [extra pk3...]`. It prints only errors not
in the baseline (155 known BD22 "Unknown class" lines). Probes `fin`, `fm`, `kq` hold the events used today.

**The owner's computer** (through the desktop app's bridge; ask for access, read-only unless delivering):

| Path | What | Access |
|---|---|---|
| `C:\Users\Command\Desktop\RSQTEST` | **Deliver pk3s here** (owner 12-21), never to the rotation folder | writable |
| `D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE` | his load order | read-only, never write |
| `E:\DOOMWork\doom2.wad` | the IWAD | read-only |
| `D:\SteamLibrary\steamapps\Common\DooM VR\__Levels` | his map library (`_MegaWADs_`, `_Mapsets_`, `_SingleMaps_`, `DoomerBoardProjects`) | read-only |
| `D:\SteamLibrary\steamapps\Common\DooM VR\__Games` | Ashes, Brutal Wolfenstein and other games | read-only |

He uploaded doom.wad, TNT.WAD and PLUTONIA.WAD to the session (not in any repo). The bridge copies files up to 400 MB.
On 12-21 his rotation folder holds three BD22 VR Reloaded builds side by side (3.0.6.6, 3.0.6.6_1 and 3.0.6.16, the
current one); told to him, his to clean up. His Brutal Difficulties file is named `1.1-Brutal_Difficulties.pk3` now.

**Every delivered pk3 compiled and booted in his load order before it went to his computer.** Keep doing that.

## 7. Files

| File | What |
|---|---|
| `design/ECONOMY.md` | The economy from code: every resource, the curves, the bug list (section 7), the decisions (8), the scanner (9), what was built (10-11) |
| `design/HANDOFF_ECONOMY_2026-12-19.md` | The day's log, timestamped, with the owner's words |
| `design/PACKS_SCANNED_2026-12-19.md` | His 67 map packs read from the files: format, size, sets, what the rule gives |
| `design/GBOVR_GAMEPLAY.md` | Gun Bonsai VR's cards; section 9 is the planned per-gun cards |
| `design/econ/*.md` | The six agent reports the economy was built from |
| `CHANGELOG.md` | Every change with its rig numbers, newest first |
| `tools/packscan/packscan.py` | Reads any wad / pk3 / zip outside the game: maps, format, monsters, sets, the miniboss rule |
| `tools/rig/economy/` | The rig: setup, run script, load order, error baseline, probes |
| `Miniboss/README.md`, "Your maps" | The scanner for players, in plain words |
