# The economy rig

Headless QuestZDoom 17.3 in the owner's load order, used for the series economy (2026-12-19). Built on
`tools/rig/bin` (the engine) and `tools/rig/PINS`.

## Set up

1. Stage the owner's files read-only into the session (ask him first if a path is unclear):
   - `D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE` -> `/mnt/user-data/uploads/__CurrentRotationDONOTDELETE/`
   - `E:\DOOMWork\doom2.wad` -> `/mnt/user-data/uploads/DOOMWork/doom2.wad`
2. Build the series pk3s you want in the repo's `pk3/`, and BD22 VR Reloaded's release in its `pk3/`.
3. `bash tools/rig/economy/setup.sh` (env: `RIG`, `ROT`, `IWAD`, `UBQ`, `BD22`; defaults in the script). It writes
   `$RIG/base.txt` from `loadorder.txt` (the owner's order by file name), copies the engine, and zips the probes.

## Run

`$RIG/run.sh <name> <secs> "<console script>" [extra pk3...]`

- `MAP=9` (or `MAP="1 1"` for ExMy), `SKILL=4`, `IWAD=...` for another game file.
- `SWAP="RSQ_Miniboss.pk3=/path/new.pk3 ..."` replaces load-order entries by file name.
- Prints the map reached and only errors not in `baseline_bad.txt` (155 known BD22 "Unknown class" lines).
- The log is `$RIG/logs/<name>.log`.

Console-script notes: netevents run the tic after the console line; `map <name>` starts a new game (bank and Rank
reset); set `rsqmb_rank` only after about 70 tics; server cvar writes apply next tic.

## Probes (`probes/`)

- **fin**: `fin_show`, `fin_shop`, `fin_win`, `fin_legend`, `fin_fight`, `fin_adr`, `fin_count`, `fin_rank`,
  `fin_clear`, `fin_bank`, `fin_ceil` (Rank ceiling by maps and by size, MAP01-30), `fin_imp <op> <kind>` (spawn /
  kill / raise / read a marked monster: Score and gun XP), `fin_boss <op> <tag>` (the map's minibosses, meter,
  current fight; op 1 kills it), `fin_gb <op> <n>` (Gun Bonsai upgrades on the main gun, "damage.earned").
- **fm**: farms (Rank REVIVE/REVENGE, the Saber remote).
- **kq**: the kiosk's offers, thousands of rolls a tier.
- **run**: `run_go <tics a kill>` plays the whole map out by the player's hand (kills, calls and kills every miniboss,
  takes the crates) and prints where each fight came, Rank, lives and points. Start it with `i_timescale 6`,
  `rsqmb_bf_first 0`, `rsqmb_bf_cooldown 0`, `rsqmb_dir_relax 0`; MAP19 at 40 tics a kill takes about 5 minutes.

Scripted `DamageMobj` from the player without `DMG_FORCED` took no health off a probe-spawned monster on this load order;
use `DMG_FORCED` (it skips ModifyDamage) or real weapons when the upgrades must apply.

## Reading map packs without the game

`python3 -I tools/packscan/packscan.py [--json out.json] file...` reads wad / pk3 / zip directly: maps, format, monsters
placed for Ultra-Violence, the pack's own monsters, the sets the game plays through, and the miniboss rule's result.
Read the files first; boot the rig to check the game's reader against them.
