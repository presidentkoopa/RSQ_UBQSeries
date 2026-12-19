# Handoff: the series economy (2026-12-19, 04:55)

## Update, 2026-12-19 06:00 (the next session)

The owner answered ECONOMY.md section 8 and everything he picked is built, compiled in his load order and pushed:
ECONOMY.md section 10 says what and where; CHANGELOG.md has the numbers. The owner's later answers (05:50) are in too: Score's map count is
fixed in default play (bug 7.21), the kiosk card has three levels, and a Big Boss levels both hands' guns and gives 2
player levels. The map set scanner is built too (06:10; ECONOMY.md
9, `Miniboss/zscript/rsqmb/mapscan.zs`). Open with the owner: the headset check of all of it. The owner's words: there
is a MINIBOSS and a BIG BOSS (never "regular Boss"). The rig for this session was `tools/rig/bin` copied to a scratch folder,
doom2.wad from `E:\DOOMWork`, the base files from the rotation folder (read-only), `-skill 4`; the owner asked for no
per-change rig runs: one compile-and-boot of the final pk3s.

**06:40:** the economy is default game balance now, not behind Expanded Gun Bonsai (which is on by default and gates
only Gun Bonsai VR's own extras). The second batch is built: ECONOMY.md section 11. Planned, not built: per-gun cards
(GBOVR_GAMEPLAY.md section 9). The owner does not use the word "Expanded"; say what the row does.

**07:10:** three more, by the owner's "all thre, at your discresion": a raised monster pays a quarter of its Score and
gun XP (kill bits untouched), LUCKY's card says it re-rolls the effect, and the Rank ceiling follows the scanned size of
the maps (ECONOMY.md section 11's last rows). Still unanswered by the owner: whether "no change to minibosses" meant
keep the built 1 gun level for a miniboss win or go back to +1 player level. Nothing is headset-tested.

**07:20:** Minibosses by the Map Pack is built and on (ECONOMY.md section 11): one miniboss every N monsters, N from
the pack. The owner will test it "for a few days". The pack scale's limits are 0.25 to 10 now.

**07:30:** the owner answered: a miniboss win keeps 1 gun level; Gun Bonsai's gun levels now shorten miniboss and Big
Boss fights (Gun Levels Shorten Fights); Weapon Condition's worn-gun-hits-harder is his design, not a bug. He uploaded
doom.wad, TNT.WAD and PLUTONIA.WAD to this session (not in the repo); all three and a 9-map pack went through the scan.
Open: the headset test; the scan cannot read UDMF or custom monsters ahead; a legendary's effect itself still does not
shorten a fight; per-gun cards are planned (GBOVR_GAMEPLAY.md 9).

**07:55:** the owner showed his map library and had the highlighted packs read from the files:
`design/PACKS_SCANNED_2026-12-19.md` (the table, what it showed, what was built) and `tools/packscan/packscan.py` (the
reader: `python3 -I tools/packscan/packscan.py file...`). His words: "why do you need to test anything when you can just
open the wad and read the map and data": read the files first; the rig is for checking the game's own reader against
them. The scan now reads UDMF, sizes one set at a time, and learns the real counts as maps are played. `__Levels` is
connected read-only this session; three files are over the bridge's 400 MB. On the rig a scripted, unforced DamageMobj from the
player took no health off a probe-spawned monster (before this change too): use DMG_FORCED, which skips ModifyDamage.

## Where things stand (as of 04:55)

- **The economy study is done and nothing has been changed because of it.** `design/ECONOMY.md` is the summary the
  owner asked for. The six agent reports it draws on are in `design/econ/` (monsters, miniboss, score, legendoom, kit,
  flamethrower), each with file:line references. Its section 8 lists the decisions that are the owner's.
- **The owner's standing answers from this session:**
  - A player level is worth **one kiosk visit** (picked 12-19).
  - The bugs in ECONOMY.md section 7 are **listed, not fixed**, until the owner reviews.
  - Nothing changes a mod's behavior unless the player opts in to **Expanded Gun Bonsai** (`rsq_gb_expanded`, off by default).
  - American spelling in everything a player sees.
  - Files go to the owner's **Desktop**, never into `D:\...\__CurrentRotationDONOTDELETE` (read-only to us; files the
    app downloads have landed there with _1/_2 suffixes; the owner cleans those up).
- **The batch-1/batch-2 series cards** (Adrenal, Battery, Armorer, Steady Eye, Prospector, Heavy Hands, Hang Time, Long
  Arm, Grenade Belt, Ammo Belt) are built and pushed in GBOVR, but the owner rejected their values as trivial. ECONOMY.md
  5.1 proposes new values. They stay behind Expanded Gun Bonsai until the owner picks.

## Shipped this session (pushed, on the owner's Desktop)

- **BD22 VR Reloaded 3.0.6.4** (presidentkoopa/RSQ_BrutalDoom_Reloaded): off-hand copies for the Machinegun, MG42,
  Sniper, Rocket Launcher and Grenade Launcher (generator `tools/dual_more/gen_off_more.py`, output
  `src/DECORATE.rsqxdual` / `MODELDEF.rsqxdual`, table rows 14-18 in `zscript/rsq/dualtable.zs`, menu rows with tooltips
  in `MENUDEF.rsqdual`); flamethrower pickup gives 100 Gas (canister 100, reserve 0); Incendiary Launcher behind
  `rsq_extra_heavy` again.
- **BD22 VR Reloaded 3.0.6.5**: RSQ LaserSight's off-hand rods for those five (regenerated `MODELDEF.rsqls`,
  `RSQLSOFF.rsq`).
- **RSQ LaserSight** (RSQ_UBQSeries): beam rows for the five copies (`LaserSight/tools/add_offcopies.py`), pk3 rebuilt.
- Not done: the off-hand **Minigun and Flamethrower** have never had a LaserSight beam; the same two commands fix it
  (`add_offcopies.py Minigun Flamethrower2`, then `gen_offrods.py --bd22vr <repo>`, rebuild both). The off-hand
  Machinegun's grenade launcher only fires off VR.
- Rig-tested only. Nothing here has been checked in the headset.

## Rig

- QuestZDoom 17.3 headless at `/tmp/r` (`./qz`), the owner's load order in `/tmp/base.txt`. Compile check every pk3 in
  that order before sending.
- Dual-wield probe: `/tmp/dp/pk` (zscript), `/tmp/dp/run.sh` (gives each new gun, puts its copy in the off hand, fires
  with `+oh_attack`, reloads, prints both magazines and the off-hand rod layer).
- Flamethrower probe: `/tmp/econ/ftprobe`, `/tmp/econ/ftrun.sh`.
- These live in the session's temp folder and will not survive a new session; the probes' logic is described in the
  commit messages and here.

## Rules (from the repos' CLAUDE.md and the owner)

- Never start subagents without asking the owner first: how many, what each does, roughly how much usage. Wait for a yes.
- Commit as `git -c user.name="Claude" -c user.email="noreply@anthropic.com"`; push to main with `-c push.negotiate=true`.
  Pull first: another session pushed BD22 VR 3.0.6.3 while this one worked, so check the version before bumping.
- In BD22 VR Reloaded, `*.pk3` is gitignored: `git add -f` the release and REMA pk3s.
- E:\DOOMWork and the rotation folder are read-only.
- Talk to the owner as findings arrive; don't sit on a report.
