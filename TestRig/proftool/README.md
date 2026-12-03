# proftool: per-hook script timing (TEST ONLY, never ships) — and the performance handoff (2026-11-27)

## For the local agent: what to do next

The owner asked for the series to make better use of the limited QuestZDoom engine ("anything from performance
optimizations to dynamic lights"). A cloud session did the CPU (ZScript) side on the Linux QZD 17.3 rig; the parts that
need the owner's real hardware are yours.

**Scope (owner):** RSQ mods (this repo) and BD22 VR Reloaded (RSQ_BD_VR_Reloaded) are ours to change; RSQ_Monsters is
ours. brutal22test6, XMVE and the other third-party mods are not (measure them for context only). The coloured
RSQ_BDXMTiers pk3s are not our concern. **Ping the owner before CUTTING anything** (removing a feature, lowering a look);
optimizations that keep behaviour identical are fine, but prove them identical (below).

**The owner's setup:** engine `E:\DOOMWork\qzdoom-17-3-Windows-64bit\qzdoom.exe` (QuestZDoom 17.3, PC VR / SteamVR);
load order `D:\SteamLibrary\steamapps\Common\DooM VR\__CurrentRotationDONOTDELETE` (numbered third-party pk3s first,
then the RSQ_*.pk3 alphabetically; the RSQ pk3s there are this repo's `pk3/` builds as of 2026-11-27). The Windows
headless rig is `TestRig/README.md` + `tools/qzd_hidden_run.ps1` (`-Pose` fakes the headset and controllers).

### Done (measured on the Linux rig, full load order, a fight: god, idkfa, 20 summoned monsters, holster draws, firing)

| What | Before | After | How |
|---|---|---|---|
| Tactical Rig WorldTick | 4.3 ms/tic | 1.9 ms/tic | ClutterPass re-runs HandActs only when ClutterSig changes (+ every 35 tics); verified 0 mismatches against the full answers every tic |
| Distance Grab RSQDG_Hold spawn hook | 0.72 ms/tic | gone from the top 40 | missile list pruned once a tic, not once a missile spawn |
| SlowMo, Grenade (2), Wheel stats, Melee Slappers spawn hooks | 0.07-0.18 each | gone from the top 40 | settings read once a tic; CeilWatch's name test cached per class; class tested before settings |

Script time in the fight: about 13.4 -> 11.1 ms/tic (the rig renders in software on 2 cores: absolute numbers are
inflated, the ranking is what counts). Commits: "Tactical Rig: the clutter pass ..." and "Performance: spawn hooks ...".

### Still open, ranked (fight, after the fixes above)

| ms/tic | Hook | Notes |
|---|---|---|
| 2.1 | RSQTR_Rig.WorldTick | what is left: DrawMarkers' per-place drawing (~1 ms), the hand loop (~0.45). Settings are read by name per place per tic (Flag/Num/Opt): cache them once a tic |
| 0.78 | RSQTR_MirrorBody.WorldTick | the mirror's body copy: check whether it does its work while no mirror is open / in view |
| 0.60 | RSQDG_LockOn.WorldTick | Distance Grab has six per-tic handlers (LockOn, Near, Aim, Laser, Grab, Door: ~1.6 ms together): look for shared work (each finds the hands / targets again) |
| 0.42 | RSQLS_Sight.WorldTick | Laser Sight |
| 0.31 | RSQFF_Shown.WorldTick | FnF; also RSQFF_Handler 0.21 |
| 0.29 | RSQ_Counters.WorldTick | BD22 VR Reloaded (ours) |
| 0.25 | RSQGC_GunCard.WorldTick | Gun Cards |
| 0.23 | SSQ_Handler.WorldTick | ShieldSaw |
| 0.22 | RSQTHP_DnDriver.Tick | VisualRewards' HP bars |
| 0.20 | RSQ_PlayerRound.Tick | BD22 VR Reloaded's rounds (per actor) |
| 0.19 | RSQG_Handler.WorldTick | Accessibility's gestures |
| 0.20 | item.WorldThingSpawned | third party (UA Ambient Decorations): not ours |

General pattern across the series (counted in the source): ~685 CVar lookups by name, ~273 ServiceIterator.Find by
name, 58 ThinkerIterators, 90 per-tic WorldTicks. Caching a CVar / Service pointer once per tic or per level is the
cheap, identical-behaviour fix wherever one sits in a per-tic or per-place loop.

### Yours (needs the real hardware)

1. **Confirm in the headset / on PC** that the fights feel the same and frame time dropped (the engine's `stat fps`,
   `stat events` if present, and the timing below on the Windows rig).
2. **GPU and dynamic lights** (not measurable on the Linux rig): 37 `A_AttachLight` sites. Measure a fight with lights on
   and off (`gl_lights 0/1`) on Quest and PC. Candidates: a cap on live FX lights (e.g. 4, newest wins), lights that are
   not re-attached every glow step (Grenade's flipbook `flip.zs`), GLDEFS-bound lights over script-attached ones.
3. **Draw calls:** Gun Cards' and Miniboss's wrist cards are many PSprite tiles each; the Rig's mirror draws a second
   copy of every stored model.
4. **Load time** of the full load order on Quest (BD22 VR Reloaded's LZMA-packed models).
5. Continue the CPU list above, one item at a time, each proven identical.

## Windows rig, 2026-11-27 (local session)

The fight above (god, give all, 20 summons, firing; `-Pose`, the owner's whole rotation, profiled over tics 125-1050) on
the owner's PC, QZD 17.3 rig build:

- **Script time 5.79 -> 4.85 ms/tic** (two runs after: 4.85, 4.86); worst single call 4.1 -> 2.5 ms (the Rig). Rig
  1.30 -> 0.96, Laser Sight 0.29 -> 0.21, Distance Grab LockOn 0.27 -> 0.15, the other DG handlers roughly halved.
- **What did it:** service lookups. `ServiceIterator.Find(n)` scans the engine's whole service map, lower-casing every
  name (engine/service.zs), ~0.01 ms each; the series made **76 a tic**, 48 of them at eight sites (the top one: the Rig
  asking for RSQTR_NadeService, which nothing in a Doom load order provides, 11.8 a tic). The map is filled once at
  startup and never changes (vmnatives.cpp InitServices), each service is one object, so `tools/lookup` keeps the matches
  per name: `<P>_Lookup.Find("X")` replaces `ServiceIterator.Find("X")` with the same matches in the same order. Proven:
  142,936 comparisons against the engine's own iterator through the fight (every name the series asks, partial names,
  an absent one), 0 mismatches. Done in TacticalRig, DistanceGrab, FlashFlare, LaserSight, ShieldSaw, Melee, GunCards
  (not in the generated a11y / gestcopy / rsmenu copies). Grenade's NetworkProcess leaves at once on a name without
  `rsqgn_` (every branch needs it).
- **CVar lookups are not worth caching:** `CVar.GetCVar` 0.0004 ms, `FindCVar` 0.0002 ms (2,500 to the millisecond).
- **Dynamic lights** (`gl_lights 1` vs `0`, uninstrumented, both eyes): 12.0-12.6 vs 10.5-10.6 ms a frame, ~1.7 ms.
  With the lookup fix and lights on: 11.4 ms.
- **Retired leads:** MirrorBody is 0.17 steady (the 0.6-0.8 was its table loading in the first seconds); the Rig's
  clutter pass misses its cache ~1 tic in 10 (96 of 925), not every shot.
- **Not changed, and why:** wr_Rig.NetworkProcess re-mirrors `wr_wheel_mode` onto `wr_suppress_native_wheel` on EVERY
  event (~10 a tic); an early-out would delay that mirror, so it stays. Thirteen mods each send their own `*_hs`
  hand-sync event every other tic (6.5 events a tic, 0.27 ms of NetworkProcess in all): one shared sender is a design
  change, for the owner.
- **Second pass (same day):** the lookup cache in every RSQ mod (not Gun Bonsai VR or Graveyard, overlays on third-party
  code) and in the generated a11y / gestcopy copies and their templates: **76 -> 2.3 lookups a tic** (what is left: BD22
  VR Reloaded grenade.zs:61, another repo, 1 a tic). FnF answers a zone's four numbers from one working-out for the Rig's
  back-to-back asks, and the Rig answers "torch.y.last" / ".z.last" from its last "torch.x"; Distance Grab works its
  "hand busy" / "two-handing" answers out once a tic per key, checks the cheap flags before the mass table, and its
  Steady Hands asks go through the cache; Laser Sight caches a gun's bore muzzle per class and resumes its arc's path walk;
  ShieldSaw and Gun Cards drop repeated lookups and by-name class casts. Each was checked with a comparator (the old
  answer worked out beside the new every call) through a fight with weapon switches, two-handing and grip presses:
  FnF 10,669 asks, Distance Grab, Laser Sight and Gun Cards silent, 0 mismatches.
- **Third pass:** ONE hand-sync sender for the series (tools/handsync: the first of the listed copies that is loaded and
  new enough sends "RSQ_hs", every copy takes it; 11 events every other tic -> 1). Probe through a busy fight: all 11
  copies hold the same offsets every tic, as before; the only stale tics were render stalls (no frame drawn for 4
  tics), seen in both builds. Wheel: wr_suppress_native_wheel written only when it differs (still checked on every event).
- **Result, both passes, back to back:** original 5.78 / 6.16 ms/tic -> **4.38 / 3.74**. Frame time with lights on
  12.0-12.6 -> 10.4 ms.

## Spawn hooks, 2026-12-03 (cloud session, Linux rig)

Every actor spawned runs every loaded handler's WorldThingSpawned, and most spawns run every CheckReplacement first. The
wave fight (spawn/census_zscript.txt: 100 monsters on TestRig/maps/rig01.wad, a scripted gunner and rockets; BD22 +
voxels + BD22 VR Reloaded + every series pk3 but the BDXMTiers and Gun Bonsai VR) makes 1,100-1,400 spawns a second.

**How it was measured** (spawn/; run_fight.sh, cmp_runs.sh and build_cmpset.sh carry the cloud box's paths): `bracket_zscript.txt` (load it first, as its own pk3) times the WHOLE chain with nothing
instrumented: a static handler ordered first stamps MSTimeF(), an ordinary handler ordered last reads it, so every hook in
between and the engine's dispatch are counted. `instrument_ret.py` times each hook per way out (`RSQRET <count> <us>
<Class.Hook:line>`), so a hook's cheap early return and its real work are told apart. The rig's engine has no JIT (the
interpreter, as on the Quest). Chain per spawn: BD22 alone 0.8 us; + BD22 VR Reloaded 6.3 us; + the series 36.8 us.

**Why no shared router:** the engine calls every handler whose override is not empty, for every spawn
(src/events.cpp, isEmpty), and ZScript cannot register or unregister a handler at run time; a mod that must also work
alone keeps its own override, so a router could not take the dispatch away, only the work inside the hooks, which each
hook can drop by itself. Dispatch measured on its own (spawn/bench_gen.py, 40 extra handlers): about 0.1 us a handler a
spawn with the caches warm.

**What was changed (behaviour-identical):** the class test before the setting read by name, or the answer kept per
class name, in the hooks that cost the most while doing nothing:

| Hook | Was (us/call) | Now | How |
|---|---|---|---|
| RSQGO_Manager.CheckReplacement (Gore) | 2.73 on a class no table takes (87% of calls) | 0.74 | "none of the four tables takes it" kept per class name (the tables are fixed) |
| UBQS_Bridge.CheckReplacement (Saber) | 1.60 | 0.46 | which names IsTheirs knows, per class name; ubqs_on read only for those |
| RSQML_Slappers.CheckReplacement (Melee) | 1.46 | 0.53 | IsGun (the class) before rsqml_slappers (by name) |
| RSQGN_BarrelSwap.CheckReplacement (Grenade) | 1.14 | 0.17 | the two barrel names before rsqgn_barrel_on |
| RSQGN_BDLaunchers.WorldThingSpawned (Grenade) | 1.13 | 0.33 | the sixteen names before rsqgn_bd_launchers |
| UBQS_Memory.WorldThingSpawned (Saber) | 0.79 (IsClaw per missile ~2 us) | 0.35 | IsClaw per class while the missile has its class's spawn state and speed |
| RSQGC_CndHandler.WorldThingSpawned (Gun Cards) | 0.47 | 0.12 / 0.80 player missile | a player's missile before rsqgc_cnd |
| RS_ScoreHead.CheckReplacement (Score) | 0.67 | 0.59 | the row per class name instead of 16 compares |
| RSQSM_Clock.WorldThingSpawned (SlowMo) | 1.3 us more with a grenade trigger on | - | the grenade class before WatchBlast's two settings |

**Proof:** spawn/cmp_inject.py puts the OLD code's decision beside the new code in the built pk3s (spawn/cmp_probe_zscript.txt
counts). Two fights, defaults and every setting involved flipped twice mid-fight, with barrels, BD's sword, chainsaws,
grenades and launcher shots summoned: 907,263 comparisons, 0 mismatches (the old code acted on 53,169 of them: takeovers,
pushes, watches).

**Result** (four fights each, bracket): the chain 1.21 -> 0.98 ms/tic (WorldThingSpawned 0.78 -> 0.70, CheckReplacement
0.43 -> 0.28); per spawn 36.8 -> 29.5 us; the series' share 0.94 -> 0.71 ms/tic.

**Left as it is (real work, or not ours here):** CeilWatch fitting an explosion (5.9 us, 25% of spawns), SlowMo's Consider
while slow motion runs (1.5-1.8 us every spawn), Monsters' BDTier Carry (1.1-1.3), Distance Grab's missile list prune and
Grenade's missile list (2-3 us per missile). BD22 VR Reloaded (another repo): RSQ_NoSniper.CheckReplacement 1.8-2.3 us
(rsq_extra_weapons by name and the `gone` loop for every class), RSQ_Ballistics.WorldThingSpawned 1.0-1.2 (FxLevel()
before the missile test), RSQ_Roster.CheckReplacement 1.0-1.3 (rsq_mg_replaces_mg42 by name before the name test): the
same two fixes would take ~4 us a spawn. Merging a mod's several spawn handlers into one would save the dispatch (~0.1-0.25
us each, 42 series hooks) but changes the order handlers run in: the owner's call.

## Per-tic hooks, 2026-12-03 (cloud session, Linux rig)

The census wave fight (spawn/census_zscript.txt, 100 monsters, gunner and rockets, every series pk3 but the BDXMTiers and
Gun Bonsai VR, BD22 VR Reloaded) and an idle map (doom2 MAP15, standing still), every hook timed (instrument.py), tools in
`tick/` (their paths are the cloud box's: work dir /home/claude/work_tick, rig copy with a fresh ini per run).

**What it found.** A setting read by name (CVar.FindCVar / GetCVar) costs 0.3-0.9 us on the interpreted engine with the
full load order (tick/bench_zscript.txt; 2,000 calls of each; a kept object's GetFloat 0.07 us), and the series made
**1,618 of them a tic** in the fight (tick/cvcount.py + cvcount_probe: every call site counted): RSQTR_Body.Upm 242 a tic,
Grenade's CeilFit.Mode 154, the kill-reward bits 478 (every bit, every tic), the rig's Flag/Num 236, its Settings 56 a tic
each building the name with String.Format (0.25 ms a tic alone, paid by FnF's first TorchAt: that was RSQFF_Shown's 0.3).
EventHandler.Find: 355 a tic (tick/itcount.py), 0.46 us each.

**What changed (behaviour-identical):**
- tools/cvkeep (new generator, like tools/lookup): `<P>_CvKeep.Find(n)` / `.Get(n, p)` answer the object FindCVar /
  GetCVar would, looked up once and kept, its value read at every ask; never a missing name or a string cvar (the only kind
  `unset` can delete); a player's objects dropped when his pawn changes. `.Handler(c)` answers EventHandler.Find(c), kept
  for the tic. Routed through it: every hand-written CVar lookup and EventHandler.Find in Tactical Rig, Distance Grab, FnF,
  Grapple, Grenade, Gun Cards, Laser Sight, Melee, ShieldSaw, SlowMo, VisualRewards (generated copies untouched).
- Tactical Rig: instance code reads settings through CvC (the console player's objects kept per pawn); the places' setting
  names built once; RegionLive worked out once a place inside the rig's own tic (RegionLiveNow).
- VisualRewards: each kill-reward bit keeps its two settings' objects (life, Bits Fly to Me).
- Lookups by name in the fight: 1,618 -> 118 a tic (what is left: Miniboss 24, SlowMo's Cv with no player 16, Wheel 9,
  Gun Cards' generated gestcopy 12, small ones).

**Proof:** tick/tick_cmp.py puts the old answer beside every kept one (a fresh lookup by name: the same object and value;
the rig's places and BodyScale against the old code; every RegionLive hit against RegionLiveNow; every kept handler against
EventHandler.Find), counted by chk_probe (any scope). tick/cmp_runs.sh: the fight with 16 settings flipped twice
(rig places, reach, eye height, rings, kill-reward life and reach, ceiling fit, beam, cards, vr_vunits_per_meter,
vr_control_scheme, wakes, Distance Grab off/on, Show Flare), and the idle map with the same flips, a save, a map change and
a load: **3,352,696 comparisons, 0 mismatches** (round 1 without Handler/RegionLive: 2,845,336, 0 mismatches).

**Result** (instrumented, two runs each at the same machine load, ms/tic): fight script total 10.24 -> 9.19, the series'
own hooks 7.65 -> 6.67; idle 5.31 -> 4.50 (series 4.21 -> 3.43). Rig 0.97 -> 0.71 (idle 0.94 -> 0.66), FnF Shown 0.33 ->
0.08, kill-reward bits 0.83 -> 0.56, CeilWatch 0.44 -> 0.36, FnF Handler 0.14 -> 0.10, ShieldSaw 0.10 -> 0.07, Melee Club
(idle) 0.11 -> 0.05. SlowMo's Clock varies with how long slow motion runs in each fight (1.3-1.4 either way).

**Left (real work, or the owner's call):** SlowMo's Process while slow motion runs (0.9-1.3 ms a tic in this fight: every
slowed actor every tic), the rig's DrawMarkers (0.3: every place drawn every tic) and the ghost's Show Me mask (0.08 a tic
for a menu that reads it), Laser Sight's per-hand trace (0.25), Gun Cards' card draw (0.25), CeilWatch fitting every
mod's explosions (0.36), the damage numbers (0.31); Miniboss's settings by name (24 a tic) and RSQMB_Handler (0.18), not
touched (another lane).

## The tool

`instrument.py in.pk3 out.pk3` wraps every `override void <Hook>(...)` (WorldTick, WorldThingSpawned, WorldThingDied,
WorldThingDamaged, NetworkProcess, PlayerEntered, and actor `Tick`) in every ZScript class with `MSTimeF()` timing:
the original becomes `RSQPROF_<Hook>_<Class>` and a wrapper override calls it. It reports to `RSQProf`, a static
handler (probe_zscript.txt + probe_MAPINFO.txt, zip them as `00_RSQProf.pk3`), which prints a ranked table every 350
tics: `RSQPROF <rank> <ms total> <ms/tic> <calls> <Class.Hook>`. **Load the probe FIRST** (before every instrumented
pk3: a class must exist before the code that names it compiles). Python: `python3 -I instrument.py ...`.

- Instrument every pk3 of the load order except brutal22test6 and the voxel pack; keep the originals.
- `netevent rsqprof_reset` clears the counts (do it after setup, so only the scene is measured). The `rsqprof_dump`
  event does NOT print (a static handler's NetworkProcess is not called): run past a multiple of 350 tics.
- A nested Super call in an instrumented parent counts twice (the child's time includes the parent's).
- To time inside a function, wrap statements by hand in a copy: `{ double t = MSTimeF(); X; RSQProf.Add("Name", MSTimeF() - t); }`.
- To prove a cache identical: in a copy, recompute the full answer every tic, compare with the cached one, log mismatches
  (how the Rig's ClutterPass was proven: 0 mismatches through draws, off-hand draws, holsters, pickups, an unassign).
- Linux rig trap: the intermission needs the grip key (`qz_rgrip 1; wait 3; qz_rgrip 0`); a run with the head posed
  looking down at the body renders much slower.
