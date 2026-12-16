# Review: Environmental_UA_AmbientDecorations (load slot 3.7)

Mod folder: `/home/claude/mods/Environmental_UA_AmbientDecorations` (read only, nothing executed).
Files: `idleambiance_decoration_events.zs` (137 lines), `zscript.zs`, `mapinfo.txt`, `cvarinfo.txt`, `menudef.txt`,
`sndinfo.txt`, `sounds/` (14 files, 3,351,571 bytes).
Engine: QZD 17.3 (`/home/claude/qzdgz/wadsrc/static/zscript`, `version "4.14.2"`). C++ lines below were read from
`github.com/emawind84/gzdoom` at tag `qzd17.3` (same tag the surveys cite).
Survey refs: `/home/claude/survey/QZD_17.3/surveys/` 15_EVENTS, 18_SOUND_MUSIC, 22_NETPLAY_SYNC, 23_SAVEGAMES, 25_QUEST_COST.

---

## 1. What the mod does (from the code)

One per-map `EventHandler` (`idleambiance_decoration_EventHandler`, registered in `mapinfo.txt:3`) overrides
`WorldThingSpawned`. **For every actor that spawns** (map things on the first tic, and every later spawn: blood,
casings, puffs, missiles, flares), it rebuilds a 38-row table by calling `LoadArrays()` (38 calls to `addItemSounds`,
`:31-96`), then walks the table comparing each row's class name with `e.thing.GetSpecies()` (`:105-107`). On a
match it reads the user cvar `uniamb_iVol` and starts a looping sound on the actor itself, slot 20, flags
`CHANF_LISTENERZ | CHANF_LOOPING`, attenuation `ATTN_NORM` (default), volume `row × cvar` (`:116-118`). The table
covers tech lamps and columns (`buzz`), the tech pillar (`portal_beam_loop1`), burning barrel and the six torches
(`fire_small_loop2`), hell columns, evil eye, heart column, candles and floating skulls (drones, heartbeat), and 18
hanging/impaled corpses (`citadel_ambient_scream_loop1`). Nothing ever stops a loop: it ends only when the actor is
destroyed.

---

## 2. Findings, worst first

### Bugs

#### B1. HIGH: under Brutal Doom 22 + its voxel pack the mod matches nothing, so it plays no sound and still pays full cost
- `idleambiance_decoration_events.zs:107`: `ItemSounds[i].cname == e.thing.GetSpecies()`.
- `AActor::GetSpecies()` (`src/playsim/p_mobj.cpp:7641-7661`) returns the explicit `Species` if one is set, else, for a
  non-monster, **the actor's own class name** (the hierarchy walk at `:7650-7659` is only for `ISMONSTER` classes).
  The class that spawns is the replacement, not the vanilla name.
- The owner's load order (`/home/claude/repo/README.md:513-528`) puts `Brutal22Testv6` at 1.00 and `BD22_VoxelPack`
  at 1.1. RSQ Optimization's generated class table (`/home/claude/repo/Gore/generated/fx_takeover_table.txt`,
  "replaces" column) shows every one of the 38 names in this mod is replaced by a class with a different name:

| Mod expects (vanilla) | What BD22 / voxel pack spawns | BD parent |
|---|---|---|
| Column | Column1, then ColumnVOX (voxel pack) | Column / Column1 |
| TechLamp / TechLamp2 | TechLamp1 / TechLamp21, then TechLamp2VOX | TechLamp / TechLamp1 |
| TechPillar | TechPillar1 | TechPillar |
| BurningBarrel | BurningBarrel1 | none |
| EvilEye | EvilCandleVOX | none |
| HeartColumn | BDHeartColumn | none |
| SkullColumn | BDSkullColumn and SkullColumnVOX (the later file wins: SkullColumnVOX) | none |
| Short/Tall Red/Green Column | BDShortRedColumn, BDShortGreenColumn, BDTallRedColumn, BDTallGreenColumn | none |
| HeadCandles | NewHeadCandles | HeadCandles |
| RedTorch, BlueTorch, GreenTorch | TallTorch_Red, TallTorch_Blue, TallTorch_Green | RedTorch / TallTorch_Red |
| ShortRedTorch, ShortBlueTorch, ShortGreenTorch | ShortTorch_Red, ShortTorch_Blue, ShortTorch_Green | ShortBlueTorch / ShortTorch_Blue |
| FloatingSkull | NewFloatingSkull | FloatingSkull |
| BloodyTwitch, NonsolidTwitch | DeadBloodyTwitch, DeadNonsolidTwitch | BloodyTwitch / DeadBloodyTwitch |
| BrainStem | BrainStem2 | none |
| DeadStick, LiveStick | DeadDeadStick, DeadLiveStick | DeadStick / LiveStick |
| HangNoGuts, HangBNoBrain, HangTNoBrain, HangTLookingDown, HangTLookingUp, HangTSkull | DeadHangNoGuts, DeadHangBNoBrain, DeadHangTNoBrain, DeadHangTLookingDown, DeadHangTLookingUp, DeadHangTSkull | DeadHangNoGuts |
| Meat2 / NonsolidMeat2, Meat3 / NonsolidMeat3, Meat4 / NonsolidMeat4 | HangingBody / NSHangingBody, HangingDeadGuyNoLeg / NSHangingDeadGuyNoLeg, HangingPairOfLegs / NSHangingPairOfLegs | Meat2, Meat3, DeadBloodyTwitchB |
| HeadOnAStick | ImpaledHead | HeadOnAStick |

  BD22 itself is not on this machine, so I could not check whether any of these classes sets an explicit `Species`
  property that would happen to equal the vanilla name. Nothing in the table suggests it, and a decoration has no
  reason to set one. BD's map-specific decorations (`BDECTorch`, `BDECbigfire` and the like, spawned by
  `D2MapXXDecorationSpawn`) replace nothing, so no name-based table can catch them.
- An `is` test would not fix this either: half the replacements have no vanilla parent (BurningBarrel1, BDHeartColumn,
  EvilCandleVOX, BDSkullColumn, BrainStem2, ...).
- **Fix:** match by what the engine actually spawns for each vanilla name, using `Actor.GetReplacement`
  (`actors/actor.zs:695`, static, clearscope). It follows the whole chain: DECORATE `replaces` recursively and the
  event-handler `CheckReplacement` (`src/gamedata/info.cpp:599-650`). So `Column` resolves to `ColumnVOX`. Look the
  result up once in a `Map<Name,int>`; code in §3 (rewrite) and B1-patch below. `Actor.GetReplacee`
  (`actor.zs:696`, recursive at `info.cpp:657-702`) works the other way round, if a per-actor lookup is preferred.

#### B2. LOW-MED: `GetSpecies()` writes `Species` into every spawned actor, which changes RSQ boss names and grows saves
- `p_mobj.cpp:7660`: `return Species = thistype->TypeName; // Speeds up future calls.`. The mod calls it on every
  spawn (`:107`), so every actor in the game leaves spawn with `Species` filled in. For monsters this is the
  top-most monster ancestor.
- RSQ reads the raw field. `CleanNameOf(a.GetClass(), a.Species, ...)` in
  `/home/claude/repo/VisualRewards/pk3/zscript/rsqvr/bossname.zs:66,79` and
  `/home/claude/repo/Miniboss/zscript/rsqmb/bossbar.zs:92` uses `species != 'None'` to name a Boss whose class tree
  has no vanilla name (Colorful Hell, XMVE). With this mod loaded, that branch fires for every such monster, so a
  boss card or bar can read the base class's word name instead of the class's own. The engine also caches it
  lazily (radius damage, infighting checks), so the result already depends on timing. This mod makes it happen
  always, from spawn.
- Saves: `Species` is serialized default-compared (`p_mobj.cpp:347` with `#define A(a,b) ((a), (b), def->b)` at
  `:213`), so every actor gains a `"species":"ClassName"` key. That is tens of bytes per actor before deflate. A BD
  level with thousands of parked gore actors adds tens of KB of JSON.
- **Fix:** never call `GetSpecies()` for matching; use `GetClassName()` (both fixes below do).

#### B3. LOW: volume above 1 is clamped, so the "0 to 3 (Caution)" slider does less than it says
- Rows at 1.5 (`:40-42`) and the `uniamb_iVol` slider up to 3.0 (`menudef.txt:15`). Caller volume × `$volume` is
  clamped to 1 (`s_sound.cpp:438`, 18_SOUND_MUSIC §1 fact 3). Only the quiet rows gain anything: torches 0.05 become
  0.15 at most.
- **Fix:** slider 0..1, volumes as written in the table, and `min(1.0, v)` at the call.

#### B4. LOW: the "only playing first one" comment (`:37`) is the engine's default `$limit`, not a script bug
- Each SNDINFO sound gets `NearLimit` 2 within 256 units by default (18_SOUND_MUSIC §1 fact 2, §4.3;
  `s_sound.cpp:504-507`). A row of torches all on `fire_small_loop2` plays two. The rest become silent looping
  placeholders that are retried on every sound update (see O2). Setup-time thinning in the rewrite replaces this.

#### B5. LOW: null CVar dereference
- `:116-118`: `CVar.FindCVar('uniamb_iVol')` is used without a null check. That is a VM abort if the CVARINFO line is
  missing or renamed. Fix: `let cv = CVar.FindCVar('uniamb_iVol'); double m = cv ? cv.GetFloat() : 1.0;`

### Optimization

#### O1. HIGH: about 1,800 interpreted instructions and 39 VM frames for every actor spawned in the game
- `:99-122`: `WorldThingSpawned` has a body, so the dispatcher builds a `WorldEvent` and makes a VM call for every
  spawn (`src/events.cpp:680-689`; 15_EVENTS §7: "M in heavy fights"; 25_QUEST_COST §4.8). Inside:
  - `LoadArrays()` on every call (`:104`): 1 + 38 script calls, each allocating a VM frame
    (`vmexec.h:2314-2331`, 25_QUEST_COST §1 fact 6), each doing 4 struct-array stores. The `name`/`sound` arguments
    are folded to constants at compile time (`codegen.cpp:1536-1557` FxSoundCast, `:1249-` FxNameCast), so this is
    pure interpreter work. There is no string handling: `name == name` is an integer compare. String compares are
    not the cost here.
  - Up to 38 loop iterations, each making a native `GetSpecies()` call (`:107`); a non-decoration always runs all 38.
  - Estimate from reading the code, not measured: about 1,200 instructions for the table rebuild plus about 600 for
    the scan, so about 1,800 instructions, 39 VM frames and 38 native calls per spawn.
- Scale: the RSQ test rig measured BD22 spawns at 837/s in a 30-second flamethrower and rocket fight, and 688/s with
  RSQ Optimization on (`/home/claude/repo/Gore/README.md:170-176`). That is about 20 spawns per tic, so about 36k
  interpreted instructions and about 800 VM frames per tic, spent only to find nothing (B1). On Quest there is no
  JIT (25_QUEST_COST §1 fact 6). With `r_ticstability` on, tic time is paid on every frame (25 §3.3). Rough
  estimate: 0.2 to 0.4 ms per tic in a BD fight; idle maps are near zero once RSQ FX is on (MAP15 idle 167 spawns/s
  down to 11/s, Gore README).
- **Fix:** no per-spawn hook at all. Find decorations once per map with one `ThinkerIterator` pass, as in the
  rewrite (§3); with an empty `WorldThingSpawned` body the dispatcher skips the call (15_EVENTS §1 fact 6).
  Minimum patch if the structure stays: build the table once, then reject on cheap flags before anything else (B1
  patch below). The cost then falls to one VM call plus about 10 instructions per spawn.

#### O2. MED (once matching works): unbounded loops, one per decoration map-wide, so sources and eviction retries scale with the map
- One loop per matched decoration, started at map start, never stopped by distance. The engine gives a 3D sound a
  real OpenAL source **whatever its distance**: `StartSound3D` has no range test (`oalsound.cpp:1379-1397`), and
  `s_sound.cpp:586-606` only evicts on `$limit` or when no source is free. Sources are `snd_channels` = 128 by
  default (`oalsound.cpp:55-58`; 18_SOUND_MUSIC §7.5).
- I counted the decorations this table would match per map (UV, single player, parsed from the THINGS lumps of the
  owner's WADs in `/home/claude/repo/WADs`, script `/tmp/adscript/count.py`):

| Map | Matched loops | Same-sound clusters held silent by `$limit` | Most within 1200 u of one spot | After thinning (1 per sound per 256 u) | Most of those within 1024 u |
|---|---|---|---|---|---|
| TheWay_id_DoIt_DOOM2 MAP29 | 94 (86 fire) | about 6 | 26 | 68 | 14 |
| MapsOfChaos_OVERKILL MAP11 (slaughter) | 73 | about 28 | 47 | 34 | 18 |
| MapsOfChaos_OVERKILL MAP29 | 53 | about 7 | 24 | 32 | 11 |
| TUD_NoEndInSight E3M7 | **275** | about 98 | 60 | 130 | 21 |
| TUD_NoEndInSight E4M6 | **272** (151 fire) | about 59 | 37 | 164 | 22 |

- On the big TUD maps, decoration loops alone exceed the 128 sources. Every world sound then competes with them
  (priority 0, the farthest loses: `oalsound.cpp:1386-1397`, `:2142-2158`). Every evicted or `$limit`-blocked loop
  stays in the channel list. **`RestoreEvictedChannels()` runs on every sound update**: `RestartEvictionsAt` is only
  ever set to 0, so `time >= RestartEvictionsAt` always holds (`s_sound.cpp:1279-1283`). Each evicted loop then runs
  `RestartChannel` (`:646-707`): `CheckSoundLimit` walks the channel list (`:826-851`), and `StartSound3D` walks it
  again in `FindLowestChannel`. That is two list walks per evicted loop per update. On E4M6 that is about 150 × 2 ×
  270 node visits, about 80k native steps, on the game thread every frame that ran tics. The 128 live loops are also
  repositioned each update and mixed on the OpenSL thread. Native code, so this is roughly a tenth of a millisecond,
  scaling with the map, not measured.
- Thinning plus a proximity cap fixes all of it: after thinning, the most loops within 1024 units of any point is
  22 on the worst map. A cap of 24 nearest-in-range loops, refreshed twice a second, keeps sources and retries
  bounded and never leaves a silent placeholder (rewrite §3).

#### O3. MED (size): 3.35 MB of audio, of which 1.72 MB is never played, and the rest is about 7x larger than it needs to be

| File | Fmt | Rate | Ch | Dur s | Bytes | Used by this mod | Same md5 in UniversalAmbience | OGG q3 mono |
|---|---|---|---|---|---|---|---|---|
| buzz.ogg | vorbis | 44100 | **2** | 1.88 | 68,077 | yes (lamps, columns) | yes | 16,815 |
| citadel_ambient_scream_loop1.wav | s16 | 22050 | 1 | 17.18 | 757,890 | yes (18 corpses) | no | 86,952 |
| drone2lp.wav | s16 | 11025 | 1 | 10.45 | 230,724 | yes | no | 40,918 |
| drone4lp.wav | s16 | 11025 | 1 | 7.34 | 162,088 | yes | no | 25,468 |
| fire_small_loop2.wav | u8 | 44100 | 1 | 4.13 | 182,358 | yes (barrel, torches) | no | 47,823 |
| heartbeat1.wav | s16 | 44100 | **2** | 0.72 | 127,012 | yes (heart column) | no | 8,579 |
| portal_beam_loop1.wav | s16 | 22050 | 1 | 2.32 | 102,364 | yes (tech pillar) | yes | 13,124 |
| fire_med_loop1.wav | s16 | 44100 | 1 | 4.55 | 401,224 | **no** (defined, never played) | no | 51,780 |
| windmill_wind_loop1.wav | s16 | 22050 | 1 | 10.96 | 483,464 | **no** | yes | 57,139 |
| wind_med2.wav | s16 | 11025 | 1 | 15.26 | 336,848 | **no** | yes | 62,829 |
| windgust_strong.ogg | vorbis | 22050 | 2 | 12.63 | 269,404 | **no** | yes | 62,403 |
| scifi-rumble.ogg | vorbis | 44100 | 2 | 2.73 | 124,698 | **no** | yes | 20,677 |
| radioactive.ogg | vorbis | 44100 | 2 | 1.72 | 84,030 | **no** (SNDINFO line commented out, `sndinfo.txt:5`) | no | 17,855 |
| outsidewind.ogg | vorbis | 44100 | 2 | 1.04 | 21,390 | **no** | yes | 10,660 |

- The 7 files played: 1,630,513 bytes as shipped, **239,679 bytes** as mono OGG q3 (test encodes made with ffmpeg
  in `/tmp/adscript/out`, outside the mod). That is −85%.
- 7 files are never played: 1,721,058 bytes. Delete them and their SNDINFO lines (`sndinfo.txt:3-4,6-8,10`).
- Whole sound folder: 3,351,571 down to 239,679 bytes (−93%). No MP3s.
- **Stereo files played as positional loops:** `buzz.ogg` and `heartbeat1.wav`. On Quest they are downmixed to mono
  at load (`oalsound.cpp:1105-1108`, `:1175-1202`, `__MOBILE__` only), which is wasted decode work. On a non-mobile
  build there is no downmix, and OpenAL does not position multi-channel buffers (18_SOUND_MUSIC §7.4). Ship both mono.
- Duplicates across `/home/claude/mods/*` (md5): 7 files here are byte-identical to UniversalAmbience's
  (1,406,245 bytes): buzz, portal_beam_loop1, windmill_wind_loop1, wind_med2, windgust_strong, scifi-rumble,
  outsidewind. Both SNDINFOs also define the same 7 logical names with the same paths. UniversalAmbience loads later
  (3.9), so its definitions and lumps win, and since they are identical nothing changes audibly. Only buzz and
  portal_beam_loop1 are used here. No duplicates with CosmoAmbienceScript, FancyWorld, Rain_and_Snow, the palette
  mod, or the 2,033 sound files in `/home/claude/repo`. (Cosmo has 8 internal duplicate pairs, `Ambience 0`/`8` and
  `1`/`9`; that is for its reviewer.)
- Loop seams: re-encoding a loop to Vorbis can add a tiny seam at the wrap; listen to `fire` and `buzz` once after
  converting.
- Decoded RAM on Quest (mono PCM): about 1.7 MB for the 7 played sounds; it is the same before and after conversion,
  because sounds are held decoded (18_SOUND_MUSIC §14).

#### O4. LOW: sounds are not precached, so they decode on the first tic of every map
- A sound used only by `A_StartSound` is not precached, and unmarked sounds are unloaded at every level start
  (`s_sound.cpp:155-158`; 18_SOUND_MUSIC §13). Here the first play is on tic 1 of every map, for all 7 sounds: file
  read, decode, mono mix, upload on the game thread (25_QUEST_COST §4.7). It lands in the first tic after the wipe,
  so it is a one-off hitch, not a per-frame cost. Optional fix: GAMEINFO `PrecacheSounds = "rsenv/deco/buzz", ...`
  (`gi.cpp:394`, 18_SOUND_MUSIC §2.6). I did not verify whether a later pk3's GAMEINFO `precachesounds` replaces or
  appends to an earlier list, so check that before relying on it alongside BD's GAMEINFO.

#### O5. LOW: the handler saves a 50-row struct table in every savegame
- `item ItemSounds[50]` and `iCounter` (`:18-19`) are plain fields of a per-map handler, so they are serialized
  with the level. Mark them `transient`, or make the table `static const` as in the rewrite.

### B1 patch (smallest change that makes it work under BD22 and removes most of O1)
`zscript.zs`: `version "4.12"` (needed for `Map.CheckValue`, `engine/maps.zs:14` `version("4.11")`; RSQ
Optimization uses the same `Map<Name,int>` under 4.12, `/home/claude/repo/Gore/zscript.txt:1`).
Replace `:98-123` with:
```
	transient bool rsReady;
	transient Map<Name, int> rsIdx;   // vanilla name, and the class the engine spawns for it -> row

	void RSBuildIndex()
	{
		LoadArrays();
		rsIdx.Clear();
		for (int i = 0; i < iCounter; i++)
		{
			Name n = ItemSounds[i].cname;
			rsIdx.Insert(n, i);
			class<Actor> c = (class<Actor>)(n);
			if (!c) continue;
			class<Actor> rep = Actor.GetReplacement(c);   // BD22 + voxel pack: Column -> Column1 -> ColumnVOX
			if (rep && rep != c) rsIdx.Insert(rep.GetClassName(), i);
		}
		rsReady = true;
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.thing;
		if (!a || a.bMissile || a.bIsMonster || a.player) return;   // most of BD's spawns leave here
		if (!rsReady) RSBuildIndex();
		int i; bool has;
		[i, has] = rsIdx.CheckValue(a.GetClassName());
		if (!has) return;
		let cv = CVar.FindCVar('uniamb_iVol');
		double v = min(1.0, ItemSounds[i].volume * (cv ? cv.GetFloat() : 1.0));
		a.A_StartSound(ItemSounds[i].sname, CHAN_AMBIENCE, ItemSounds[i].flags, v);
	}
```
This still has O2 (unbounded loops, `$limit` placeholders) and still pays one VM call per spawn. The rewrite fixes
both.

---

## 3. Rewrite (recommended): one handler, a static table, no spawn hook, a bounded set of nearby loops

Shape:
- **Find once.** On the first `WorldTick` of a map (and again after a save load or hub return, because all state is
  `transient`), build `Map<Name,int>` from the 38 vanilla names plus `Actor.GetReplacement` of each (38 calls per
  map). Then make one `ThinkerIterator` pass over all actors (every stat list, so RSQ's parked actors in stat 26,
  `Gore/zscript/rsqgo/manager.zs:27`, are found after a load). Keep a decoration only if no kept one with the same
  sound is within 256 units: this is the engine's own `$limit` radius, so no silent placeholders are ever made.
- **No per-spawn cost.** No `WorldThingSpawned` body, so the dispatcher skips it (15_EVENTS §1 fact 6).
- **Bounded sources.** Every 17 tics, stop loops farther than 1200 units from the listener (or on a shootable
  decoration that died: BD's lamps, barrels and bodies are `+SHOOTABLE` per the Gore table), and start in-range loops
  up to `rsenv_deco_max` (24). After thinning the measured worst case is 22 within 1024 units (table in O2), so the
  cap almost never bites. Per scan: about 20 instructions per kept decoration (at most 164 on the worst map), twice a
  second.
- **No saves, no doubles.** Loops are `CHANF_TRANSIENT` (`engine/base.zs:35`, not written to saves,
  `s_sound.cpp:293`), and the lists are `transient`, so a load rebuilds cleanly.
- `$rolloff 128 1024` on every sound, so a loop is silent where it starts and stops: no pop at the edge.

`zscript.txt`
```
version "4.12"
#include "zscript/rsenv_deco.zs"
```
`mapinfo.txt`
```
gameinfo
{
	AddEventHandlers = "RSEnv_DecoAmbience"
}
```
`cvarinfo.txt`
```
nosave float rsenv_deco_vol  = 1.0;   // decoration loop volume, 0..1 (local only: 22_NETPLAY_SYNC, 24_CVARS §3)
nosave int   rsenv_deco_max  = 24;    // most decoration loops at once (the game has 128 sound sources in all)
nosave bool  rsenv_deco_gore = true;  // hanging and impaled bodies too (BD's own bodies already buzz with flies)
```
`sndinfo.txt` (files moved to `sounds/rsenv_deco/`, mono OGG, so they never collide with UniversalAmbience's
`sounds/buzz.ogg`)
```
rsenv/deco/buzz     "sounds/rsenv_deco/buzz.ogg"
rsenv/deco/machine  "sounds/rsenv_deco/portal_beam_loop1.ogg"
rsenv/deco/fire     "sounds/rsenv_deco/fire_small_loop2.ogg"
rsenv/deco/drone4   "sounds/rsenv_deco/drone4lp.ogg"
rsenv/deco/heart    "sounds/rsenv_deco/heartbeat1.ogg"
rsenv/deco/drone2   "sounds/rsenv_deco/drone2lp.ogg"
rsenv/deco/scream   "sounds/rsenv_deco/citadel_ambient_scream_loop1.ogg"
$rolloff rsenv/deco/buzz    128 1024
$rolloff rsenv/deco/machine 128 1024
$rolloff rsenv/deco/fire    128 1024
$rolloff rsenv/deco/drone4  128 1024
$rolloff rsenv/deco/heart   128 1024
$rolloff rsenv/deco/drone2  128 1024
$rolloff rsenv/deco/scream  128 1024
```
`zscript/rsenv_deco.zs`
```
// RSEnv_DecoAmbience: ambient loops on map decorations. Found once per map (no spawn hook), one loop per sound per
// 256 units, and only the ones near the listener play (at most rsenv_deco_max), so sound sources stay bounded.
class RSEnv_DecoAmbience : EventHandler
{
	const SLOT      = 20;       // the original mod's slot; the engine uses 1-5 (18_SOUND_MUSIC §6)
	const ROWS      = 38;
	const GORE_ROW  = 20;       // rows from here on are the corpse family
	const SCAN_TICS = 17;       // about twice a second
	const ON_DIST   = 1024.0;   // start inside this ($rolloff makes it silent there)
	const OFF_DIST  = 1200.0;   // stop outside this (a margin so a loop does not flap at the edge)
	const THIN_DIST = 256.0;    // one loop per sound per 256 units (the engine's default $limit range)

	transient bool rsBuilt;
	transient Map<Name, int> rsRow;   // class name -> table row
	transient Array<Actor> rsA;
	transient Array<int> rsR;         // table row
	transient Array<int> rsK;         // sound kind
	transient Array<bool> rsOn;
	transient Array<bool> rsShot;     // shootable when found: silent once its health is gone
	transient double rsMul;

	static Name RowClass(int i)
	{
		static const Name cls[] = {
			"Column", "TechLamp", "TechLamp2", "TechPillar", "BurningBarrel",
			"EvilEye", "HeartColumn", "SkullColumn", "ShortRedColumn", "ShortGreenColumn",
			"TallRedColumn", "TallGreenColumn", "HeadCandles",
			"RedTorch", "BlueTorch", "GreenTorch", "ShortRedTorch", "ShortBlueTorch", "ShortGreenTorch",
			"FloatingSkull",
			"BloodyTwitch", "NonsolidTwitch", "BrainStem", "DeadStick", "LiveStick", "HangBNoBrain",
			"HangTNoBrain", "HangNoGuts", "HangTLookingDown", "HangTLookingUp", "HangTSkull", "Meat2",
			"NonsolidMeat2", "Meat3", "NonsolidMeat3", "Meat4", "NonsolidMeat4", "HeadOnAStick"
		};
		return cls[i];
	}
	static int RowKind(int i)
	{
		static const int kind[] = {
			0, 0, 0, 1, 2,   3, 4, 5, 5, 5,   5, 5, 5,   2, 2, 2, 2, 2, 2,   5,
			6, 6, 6, 6, 6, 6,   6, 6, 6, 6, 6, 6,   6, 6, 6, 6, 6, 6
		};
		return kind[i];
	}
	static int RowVolPct(int i)   // the original mod's volumes (1.5 was clamped to 1 by the engine anyway)
	{
		static const int pct[] = {
			100, 100, 100, 70, 20,   100, 100, 100, 100, 100,   100, 100, 100,   5, 5, 5, 5, 5, 5,   5,
			10, 10, 10, 10, 10, 10,   10, 10, 10, 10, 10, 10,   10, 10, 10, 10, 10, 10
		};
		return pct[i];
	}
	static sound KindSound(int k)
	{
		static const sound snd[] = {
			"rsenv/deco/buzz", "rsenv/deco/machine", "rsenv/deco/fire", "rsenv/deco/drone4",
			"rsenv/deco/heart", "rsenv/deco/drone2", "rsenv/deco/scream"
		};
		return snd[k];
	}
	static double CvF(Name n, double def) { let c = CVar.FindCVar(n); return c ? c.GetFloat() : def; }
	static int CvI(Name n, int def) { let c = CVar.FindCVar(n); return c ? c.GetInt() : def; }

	double Vol(int r) { return RowVolPct(r) * 0.01 * rsMul; }

	bool Crowded(Actor a, int k)
	{
		for (int j = 0; j < rsA.Size(); j++)
		{
			if (rsK[j] == k && rsA[j].Distance3DSquared(a) < THIN_DIST * THIN_DIST) return true;
		}
		return false;
	}

	// once per map, and once after a save load or hub return (everything here is transient)
	void Build()
	{
		rsBuilt = true;
		rsRow.Clear(); rsA.Clear(); rsR.Clear(); rsK.Clear(); rsOn.Clear(); rsShot.Clear();
		rsMul = clamp(CvF('rsenv_deco_vol', 1.0), 0.0, 1.0);
		int rows = CvI('rsenv_deco_gore', 1) ? ROWS : GORE_ROW;
		for (int i = 0; i < rows; i++)
		{
			Name n = RowClass(i);
			rsRow.Insert(n, i);
			class<Actor> c = (class<Actor>)(n);
			if (!c) continue;
			class<Actor> rep = Actor.GetReplacement(c);   // what the engine spawns: BD22, its voxel pack, any handler
			if (rep && rep != c) rsRow.Insert(rep.GetClassName(), i);
		}
		let it = ThinkerIterator.Create("Actor");      // every stat list, one pass
		Actor a;
		while ((a = Actor(it.Next())))
		{
			if (a.bIsMonster || a.bMissile || a.player) continue;
			int r; bool has;
			[r, has] = rsRow.CheckValue(a.GetClassName());
			if (!has) continue;
			int k = RowKind(r);
			if (Crowded(a, k)) continue;                  // the engine's $limit would silence it anyway
			rsA.Push(a); rsR.Push(r); rsK.Push(k); rsOn.Push(false); rsShot.Push(a.bShootable);
		}
	}

	override void WorldTick()
	{
		if (!rsBuilt) Build();
		if (level.maptime % SCAN_TICS) return;

		// The local listener decides which loops this machine plays. Sound is never game state and nothing here
		// draws a random number, so netgames stay in step (18_SOUND_MUSIC §1 fact 8, §13).
		let cam = players[consoleplayer].camera;
		if (!cam) return;
		double mul = clamp(CvF('rsenv_deco_vol', 1.0), 0.0, 1.0);
		bool volChanged = (mul != rsMul);
		rsMul = mul;
		int cap = CvI('rsenv_deco_max', 24);
		int playing = 0;

		// stop what went out of range or died; keep the volume in step with the menu
		for (int i = 0; i < rsA.Size(); i++)
		{
			let a = rsA[i];
			if (!a || !rsOn[i]) continue;
			bool dead = rsShot[i] && a.health <= 0;
			if (dead || playing >= cap || cam.Distance3DSquared(a) > OFF_DIST * OFF_DIST)
			{
				a.A_StopSound(SLOT);
				rsOn[i] = false;
				if (dead) rsA[i] = null;
				continue;
			}
			if (volChanged) a.A_SoundVolume(SLOT, Vol(rsR[i]));
			playing++;
		}
		// start what came into range, up to the cap
		for (int i = 0; i < rsA.Size() && playing < cap; i++)
		{
			let a = rsA[i];
			if (!a || rsOn[i]) continue;
			if (rsShot[i] && a.health <= 0) { rsA[i] = null; continue; }
			if (cam.Distance3DSquared(a) > ON_DIST * ON_DIST) continue;
			double v = Vol(rsR[i]);
			if (v <= 0) continue;
			// start offset from the position, not from an RNG: neighbours do not pulse together
			double st = ((int(a.pos.x) * 7 + int(a.pos.y) * 13) & 1023) / 256.0;
			a.A_StartSound(KindSound(rsK[i]), SLOT, CHANF_LOOPING | CHANF_LISTENERZ | CHANF_TRANSIENT, v, ATTN_NORM, 0.0, st);
			rsOn[i] = true;
			playing++;
		}
	}
}
```
APIs checked in `/home/claude/qzdgz/wadsrc/static/zscript`: `Actor.GetReplacement` (actor.zs:695),
`ThinkerIterator.Create` (doombase.zs:203), `Distance3DSquared` (actor.zs:752), `A_StartSound` with `startTime`
(actor.zs:1199), `A_StopSound` (:1204), `A_SoundVolume` (:1201), `CHANF_TRANSIENT`/`CHANF_LOOPING`/`CHANF_LISTENERZ`
(engine/base.zs:27,35,40), `CVar.FindCVar` (engine/base.zs:696), `level.maptime` (doombase.zs:426),
`PlayerInfo.camera` (player.zs:3110), `Map.CheckValue` (engine/maps.zs, version 4.11), static const `Name`/`int`/
`sound` arrays (heretic/weaponskullrod.zs:301, strife/strifeitems.zs:750, hexen/korax.zs:257), and the runtime
`(class<Actor>)(name)` cast (`codegen.cpp` FxClassTypeCast::Emit → BuiltinNameToClass).
Not checked: `.Size()` on a static const array (the code avoids it with `ROWS`).

Cost:
- Map start: 38 `GetReplacement` calls and one walk over all actors.
- `Crowded()` is O(kept) per match. On the worst map that is about 275 × 164 checks once at tic 1, a one-off of a
  few hundred thousand instructions.
- Then about 20 instructions per kept decoration twice a second.
- At most 24 sources, and no evicted placeholders.

Menu: `menudef.txt`. Keep it under `OptionsMenu`. Adding it to the shared "Radiant Silvergun Options" is **not**
simple here: this pk3 loads at slot 3.7, before every RSQ pk3, and `AddOptionMenu "RSQ_RSOptions"` on a menu that
does not exist yet is a fatal script error (`src/common/menu/menudef.cpp:1273-1276`: "is not an option menu that
can be extended"). Defining the protected parent block here instead would make this pk3's copy the first, and
therefore the one that stays (`Gore/MENUDEF.txt:5-13`), without the series' `Class` line.
```
AddOptionMenu "OptionsMenu"
{
	Submenu "RS Decoration Ambience", "RSEnv_DecoAmbMenu"
}
OptionMenu "RSEnv_DecoAmbMenu"
{
	Title "Decoration Ambience"
	Slider "Volume", "rsenv_deco_vol", 0.0, 1.0, 0.05, 2
	Slider "Most loops at once", "rsenv_deco_max", 0, 48, 4, 0
	Option "Bodies and impaled corpses", "rsenv_deco_gore", "OnOff"
	StaticText "Bodies: takes effect on the next map", "white"
}
```

---

## 4. Overlap and conflicts

- **Brutal Doom 22 / voxel pack:** see B1. Today the overlap is zero because nothing matches. After the fix, BD's
  corpse decorations already spawn `GoreFliesWSound` (fly buzz) on their own (DeadBloodyTwitch's spawn list in
  `Gore/generated/fx_takeover_table.txt`), so the scream loop doubles up with BD's flies on every hanging body. That
  is why the rewrite puts the gore rows behind `rsenv_deco_gore`. I cannot check BD's torch, barrel and lamp
  classes for ambient sounds of their own without BD22; their spawn lists in the table show only flares, sparks and
  flames.
- **RSQ Optimization (`/home/claude/repo/Gore`):** no fight over the same thing.
  - Its Phase 2 takes over only what decorations **spawn** (flares, flames, cores, sparks), by name, and only in
    sight. The decorations stay BD's actors (`Gore/README.md:136-145`), so the rewrite's table finds them.
  - "Park Still Things" moves BD decorations to a non-ticking stat list (`Gore/zscript/rsqgo/upkeep.zs:109`, `:365`;
    stat 26). A loop on an actor keeps playing and follows it whether or not it ticks. The rewrite iterates every
    stat list, so a rebuild after a load still finds parked decorations.
  - The rewrite's 38 `GetReplacement` calls per map pass through RSQ's `CheckReplacement`
    (`Gore/zscript/rsqgo/manager.zs:304`), which caches non-takeover names in `notOurs`. That is harmless.
  - What RSQ does change is O1's scale: RSQ FX cuts BD's spawns (MAP15 idle 167 to 11/s; fight 837 to 688/s). That
    makes this mod's per-spawn hook cheaper, but it does not remove it.
- **RSQ GlowInTheDark (`/home/claude/repo/GlowInTheDark`):** no overlap; its `WorldThingSpawned`
  (`zscript/rsqgd/things.zs:199`) handles Inventory only. It is the pattern to copy if a spawn hook is ever kept:
  a cheap `is` test first, then a per-class cache.
- **RSQ Grenade:** replaces only `ExplosiveBarrel`/`ExplosiveBarrel1` (`Grenade/zscript/rsqgn/barrel.zs:262-265`),
  not in this mod's table.
- **RSQ loops (Saber, ShieldSaw, Grapple, FlashFlare burn, weaponset melee):** these share the same 128 sources.
  The player's own sounds have priority 80 and always win (18_SOUND_MUSIC §7.5). World loops (monsters, projectiles,
  decorations) are priority 0 and the farthest loses. The 24-loop cap keeps decorations from crowding them.
- **UniversalAmbience (sibling, 3.9):**
  - The same 7 sound files and the same 7 SNDINFO names (O3).
  - Its own loops share sfx with this mod: `buzz` on 16 light flats, `portal_beam_loop1` on 1. They are played at
    sector centres on spawned `IA_Sound` actors, so the default `$limit` of 2 per 256 units counts its loops and
    this mod's together.
  - Both mods' loops draw from the same 128 sources, and neither mod bounds its count.
  - It also has a `WorldThingSpawned` body (`idleambiance_events.zs` near the end): its table is empty (all
    `addItemSounds` commented out), but the body still costs one VM call per spawn.
  - CVar prefixes `uniamb_iVol` (here) and `uniamb_fVol`/`uniamb_pAreaMin` (there) do not clash, but they look like
    one mod.
  - The rewrite's `rsenv/deco/*` names and `sounds/rsenv_deco/` paths remove the name and lump overlap.
- **CosmoAmbienceScript (sibling, 3.8):** no shared files or names. Its `LocalAmbientSound` one-shots are
  unpositioned (priority 80), so with sources full each one evicts the farthest decoration loop, which this mod would
  then retry every update (O2). With the rewrite's cap that cannot happen.
- **FancyWorld, Rain_and_Snow, palette swap:** sector/flat or weather based; no decoration matching, no shared files.

---

## 5. Multiplayer and savegames

- **Netplay, current code:** safe.
  - `CVar.FindCVar` on the `user` cvar returns this machine's own value (22_NETPLAY_SYNC, table near line 428), and
    it only sets a sound volume.
  - Sounds never change the playsim (18_SOUND_MUSIC §1 fact 8).
  - `GetSpecies()`'s write (B2) is the same on every machine, so it does not desync, but it does change what RSQ
    reads.
- **Netplay, rewrite:** it reads `players[consoleplayer].camera` in play code on purpose. Each machine picks the
  loops near its own listener. That is audio only: no RNG call (the start offset is derived from the position, not
  from `random()`, which would advance a playsim RNG on one machine only), and no game state written. CVars are
  `nosave` (local only).
- **Savegames, current code:**
  - Loops are saved with source, volume and position and restored as evicted, then restarted 2 tics later
    (18_SOUND_MUSIC §13).
  - `WorldThingSpawned` does not fire for a loaded level's actors (15_EVENTS §5.2), so a load does not double them.
  - Costs: B2's extra `species` key on every actor; O5's 50-row table per save; and volume changes made in the menu
    do not reach loops already saved.
- **Savegames, rewrite:** nothing saved. Loops are `CHANF_TRANSIENT` and the lists are `transient`; after a load
  or a hub return the first `WorldTick` rebuilds them (a per-map handler gets no `WorldLoaded` on a save load,
  15_EVENTS §5.1 table). No doubling, no stale volume.
