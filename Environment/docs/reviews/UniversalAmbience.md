# Review: Environmental_UA_UniversalAmbience (plus its siblings AmbientDecorations and CosmoAmbienceScript)

Mod: `/home/claude/mods/Environmental_UA_UniversalAmbience` (`idleambiance_events.zs` 408 lines, `decorate.txt`,
`cvarinfo.txt`, `menudef.txt`, `mapinfo.txt`, `sndinfo.txt`, 26 sound files, 13.2 MB).
Engine checked against `/home/claude/qzdgz/wadsrc/static/zscript` (4.14.2) and the survey at
`/home/claude/survey/QZD_17.3/surveys`. The numbers marked "measured" come from a Python re-run of the mod's own
algorithm (the table parsed out of the `.zs`) over every map in the owner's `/home/claude/repo/WADs`: 166 maps,
46,655 sectors. Scripts are in `/tmp/ua_tools/`, outside the mod folder. Nothing in the mod was executed.

---

## 1. What the mod does (from the code)

At `WorldLoaded` a per-map `EventHandler` (`mapinfo.txt:3`) walks every sector once. For each sector it checks
a 129-row table (`idleambiance_events.zs:89-279`) of floor or ceiling flat names (liquids, sky `F_SKY1-4`,
hell, tech, caves, "generic" floors and ceilings). The first row that matches wins, if the floor-to-ceiling
height at the centre is above 64 (128 for sky). It does not look at light level or `skyflatnum`. If a broken
"polygon area" (`:291-312`) passes a CVar minimum, it spawns one `IA_Sound` actor at the sector's
`centerspot` and floor height (`:347-348`). It then starts one looping sound on that actor (`:355`, `CHAN_AUTO`,
`ATTN_NORM`, stock rolloff 200..1200).

After that nothing runs again: there is no `WorldTick`, and the loops play for the rest of the map. A
`WorldThingSpawned` override for "item sounds" (`:365-384`) is still compiled, but its table is commented out
(`:73-78`).

---

## 2. Findings, worst first

### Optimisation findings

**O1. One full, ticking actor and one looping OpenAL source per matched sector, with no cap. High.**
`idleambiance_events.zs:348`, `decorate.txt:1-8`.

- **Measured on the owner's WADs:** 11,890 emitters over 166 maps. Median 59 per map, 90th percentile 120,
  maximum 462 (TUD_NoEndInSight E4M6). 14 maps have more than 128.
- **The owner's own rig agrees.** `Monsters/docs/plus_ex/rig_logs.txt:474` shows `IA_Sound:18` as the most
  common actor class at t0, ahead of every monster spawner.
- **Actor cost.** `IA_Sound` has no `NOINTERACTION`, `NOBLOCKMAP` or `NOSECTOR`. So each emitter is a full
  idle actor: it ticks, sits in the blockmap and the sector thing lists, and is visited by the two extra
  all-actor walks (13_ACTORS §17; 25_QUEST_COST §4.1).
- **It also feeds every default-list `ThinkerIterator` in the modpack** (one class test per thinker in stat
  lists 32-127, whatever class is asked for: 25_QUEST_COST §4.1). Examples: RSQ SlowMo `Gather`
  (`SlowMo/zscript/rsqsm/clock.zs:1685`), `RS_BDTier`, `Controls/classes.zs`, `Grenade/hand.zs`.
- **Every emitter starts a loop at map load. Measured:**
  - a median of 52 loops pass the stock `$limit` (2 copies within 256 units); maximum 344;
  - median 6 are blocked, maximum 123;
  - up to 63 loops sit within 1200 units of one point.
- **Channels.** The Quest build uses 128 sources by default (18_SOUND_MUSIC §7.5), and nothing in §7.5 frees a
  source because a loop is out of earshot. So on a median map about 40% of the channel budget is held by
  ambient beds for the whole map. In 10 of 166 maps the beds alone exceed 128.
- **Retries.** Blocked or evicted loops "never give up": each is retried every tic, and each retry runs a
  `$limit` scan over the whole channel list (18 §4.3, §7.5, §14).
- **Eviction.** A new world sound only takes a source from a lower-priority or farther sound (18 §7.5). Once
  the beds fill the sources, a monster sound that is farther away than the farthest bed does not play.
- **A longer channel list makes every other sound call slower.** That includes every `A_StartSound` limit and
  slot scan (18 §14), and SlowMo's `Repitch`, which calls `IsActorPlayingSound` for every slowed actor
  (`clock.zs:1975-1981`, where the comment notes that each call walks the whole list).
- **Fix:** pool K voices (default 6) and move them to the nearest candidate points. The rewrite in §3 does
  this. If the mod is only patched, apply P1 + P2 below and add `$limit` lines.
- **Gain:** 59/462 actors down to 6; 52/344 held sources down to 6; up to 123 per-tic loop retries down to 0.

**O2. `WorldThingSpawned` override that does nothing. Med (scales with BD22 spawn rate).** `:365-384`.
`iCounter` is always 0, but the body is not empty, so the engine makes one VM call per spawned actor for the
whole game (handlers with an empty body are skipped: 25_QUEST_COST §4.8). SlowMo's own note puts a Brutal Doom
fight at about 40 spawns a tic (`SlowMo/zscript/rsqsm/clock.zs:1716-1717`). The sibling's override is far
worse: see §4.
**Fix:** delete the override (lines 363-384) and the `ItemSounds` array (`:12-20`, `:37-44`).

**O3. Map-load cost: 129 `GetName` string builds per sector, plus a synchronous decode on the game thread in
every map. Med (one-off per map).**
- **The scan.** `:334-337` calls `texture.GetName(...)` inside the 129-row inner loop and compares a `name` to
  a new `string` each time. Worst map: 2,081 sectors × up to 129 rows is about 268k interpreted iterations and
  268k temporary strings at load. Script is interpreted on Quest (25 §1 fact 6); this was not timed.
  `polygonArea` also allocates a dynamic array per match (`:293`).
- **The decode.** None of the 18 sounds used is precached. Each is loaded the first time `A_StartSound` plays
  it, which is a file read plus decode on the game thread, in every map: "Unmarked sounds are unloaded at
  every level start" (18 §13, §14). That is up to 11.3 MB of WAV/OGG read and decoded at every map load.
- **Fix:** read the floor and ceiling name once per sector and look it up in a `Map<String,int>` (P2 below);
  list the sounds in GAMEINFO `PrecacheSounds` so they load once per session (§3).

**O4. Audio files: 13.2 MB, of which 1.92 MB is never used and 1.41 MB is shipped twice. High for pk3 size and
load, Med for RAM.** The table is in §5.
- **Re-encoding:** the 18 used files total 11,298,613 bytes. Test encodes (ffmpeg libvorbis, in `/tmp/ua_enc`)
  give:
  - mono, ≤22.05 kHz, q3: 769,235 bytes (−93%);
  - mono, native rate, q4: 977,025 bytes (−91%).
- **RAM:** effects are held fully decoded (18 §14).
  - Quest (forced mono, 18 §7.4): 8.33 MB now, 5.92 MB with the 22.05 kHz cap.
  - PCVR (stereo kept): 13.44 MB now, 5.92 MB as mono 22.05 kHz.
- **Unused:**
  - `radioactiveAlt.ogg`, `radioactiveAlt2.ogg`, `radioactiveAlt4.ogg` are commented out in `sndinfo.txt:9-12`;
  - `lab_loop1.wav`, `extract_loop1_(portal).wav`, `outsidewind.ogg`, `scifi-rumble.ogg` and
    `cave_outdoor1.wav` are defined but never referenced by code.
  - Together that is 1,919,592 bytes.
- **Stereo on positional loops:** 10 of the 18 used files are stereo but played as positional loops. On Quest
  they are mixed to mono at load anyway (18 §7.4), so stereo only costs size and decode time there. On PCVR
  they stay stereo. Whether a stereo source is positioned on the PC OpenAL is not traced in the survey (the
  engine only tests `AL_SOFT_source_spatialize`, 18 §7.6); converting to mono removes the question.
- **Loop seams:** if a loop clicks after the OGG conversion, add `LOOP_START`/`LOOP_END` comment tags. The
  loader reads them from OGG files only (18 §3).

**O5. Every copy of a loop starts at sample 0 in the same tic. Low (sound quality, no CPU).** `:355`.
There are up to 63 audible loops, mostly the same few files (`underground_hall_loop1` alone is 5,137 of the
11,890). Copies started in phase comb-filter against each other as you move.
**Fix:** pass a deterministic `startTime`, hashed from the sector or candidate index, so no RNG is consumed.
P2 and §3 do this.

### Bug findings

**B1. `polygonArea` ignores which side of the line the sector is on. High (gating is wrong about a quarter of
the time).** `:291-312`.
The trapezoid sum adds every line as V1→V2. For two-sided lines where the sector is the back side, the sign
should flip.
- **Measured:** 9,994 of 27,989 matched sectors (36%) compute an area ≤ 0 and are always silent.
- **Measured:** 7,409 keep/drop decisions (26.5%) differ from the true area at the same threshold.
- The "Minimum flat area" slider therefore acts close to random.
- **Fix:** P2's `SecArea`, which uses `l.frontsector == s`. Area is in map units² (one 64×64 block = 4096).

**B2. A quarter of the emitters are placed outside their own sector. Med.** `:330-331`, `:347`.
`centerspot` is used as the position. Measured, assuming `centerspot` is the bounding-box centre: 2,853 of
11,890 (24%) fall outside their sector (rings, L-shapes, stairs around a pillar). That emitter then
- sounds from the wrong room;
- reads its "height" check at a point that is not in the sector;
- is silenced if the point lands in a `SECF_SILENT` sector (18 §5.1 step 1).

The engine C++ is not in this workspace, so the bounding-box assumption is not proven from source.
**Fix:** `Level.PointInSector(c) != s` → nudge in from the longest wall (`Inside()` in §3).

**B3. Hub re-entry stacks a second full set of emitters. Med (hub maps only).** `:315`.
A per-map handler gets `WorldLoaded` again on hub re-entry with `e.IsReopen` (15_EVENTS §5.1). The first set of
`IA_Sound` actors and their channels comes back from the snapshot (23_SAVEGAMES §7.1; the snapshot holds
`sounds`, 23 §2 table). Each revisit therefore adds N more actors and N more loops.
**Fix:** `if (e.IsReopen) return;` at the top.
- **Save load is fine.** A per-map handler gets no `WorldLoaded` after a load (15 §5.1, 23 §5). The actors and
  their loops are restored from the save and restarted two tics later (23 §6, 18 §13).

**B4. A per-machine `user` CVar decides what is spawned. High in netplay, none in single player.**
`cvarinfo.txt:3`, `:341-343`.
`CVar.FindCVar` on a `user` cvar returns this machine's value (22_NETPLAY_SYNC, table at line 428). So
`uniamb_pAreaMin` can spawn a different number of actors on each machine. The thinker lists then differ, and
every RSQ `ThinkerIterator` sees a different world. Volume (`uniamb_fVol`, `:353`) only changes audio and is
harmless.
**Fix:** `server int uniamb_pAreaMin = 4;` and `nosave float uniamb_fVol = 1.0;`. Better, drop the area CVar
(the rewrite has none).

**B5. Volumes above 1 are clamped, so the slider does nothing at its top end. Low.**
`:103-113` set lava to 2.0 and coal to 2.5, and `menudef.txt:15` allows ×3. The product is clamped to 1
(18 §1 fact 3, `s_sound.cpp:438`). Lava is already at maximum at slider 0.5, coal at 0.4.

**B6. Five dead table rows. Low.** First match wins, so later rows with the same flat and plane never fire:
`FLAT5_3`/F (hell, then hall), `FLAT5_1`/F and `FLAT5_2`/F (twice each), `TLITE6_6`/C, `RROCK03`/C.

**B7. `break` in the wrong place in `WorldThingSpawned`. Low (dead code today).** `:381`.
The `break` sits outside the `if`, so only row 0 would ever be tested. It goes away with O2.

**B8. Sky is matched by name only. Low.** `:166-169`.
A map whose sky flat is not named `F_SKY1-4` gets no wind. Use `GetTexture(Sector.ceiling) == skyflatnum`
(`doombase.zs:13`), as GlowInTheDark's `ddz.zs:86` already does.

### Minimal patch set, if the owner keeps the mod

**P1. `decorate.txt`** (same flags as the stock `AmbientSound`, `actors/shared/soundsequence.zs:65-68`, plus
`NOINTERACTION`):
```
Actor IA_Sound
{
	+NOINTERACTION
	+NOBLOCKMAP
	+NOSECTOR
	+NOTONAUTOMAP
	+DONTSPLASH
	+NOGRAVITY
	RenderStyle None
	States
	{
	Spawn:
		TNT1 A -1
		Stop
	}
}
```

**P2. `idleambiance_events.zs`:**
- replace `polygonArea` and `WorldLoaded` (`:290-362`) with the code below;
- delete `WorldThingSpawned` (`:363-384`);
- set `version "4.10"` or later in `zscript.zs` if `Map` is used.

```
	static double SecArea(Sector s)
	{
		double a = 0;
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			if (l.frontsector == l.backsector) continue;
			double t = (l.v1.p.y + l.v2.p.y) * 0.5 * (l.v2.p.x - l.v1.p.x);
			a += (l.frontsector == s) ? t : -t;
		}
		return a / 4096.0;   // in 64x64 blocks, which is what the menu slider means
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsReopen) return;                      // hub return: emitters and loops come back from the snapshot
		LoadArrays();
		let cvA = CVar.FindCVar('uniamb_pAreaMin');  // make it "server" in CVARINFO
		let cvV = CVar.FindCVar('uniamb_fVol');
		double areaMin = cvA ? cvA.GetInt() : 4;
		double vmul = cvV ? cvV.GetFloat() : 1.0;
		for (int i = 0; i < Level.Sectors.Size(); i++)
		{
			Sector s = Level.Sectors[i];
			Name fl = TexMan.GetName(s.GetTexture(Sector.floor));     // once per sector, not once per row
			Name cl = TexMan.GetName(s.GetTexture(Sector.ceiling));
			double fz = s.floorplane.ZatPoint(s.centerspot);
			double h = s.ceilingplane.ZatPoint(s.centerspot) - fz;
			for (int ii = 0; ii < fCounter; ii++)
			{
				if (FlatSounds[ii].fname != (FlatSounds[ii].type == 1 ? cl : fl) || h <= FlatSounds[ii].height) continue;
				if (SecArea(s) > areaMin)
				{
					let ptr = Actor.Spawn("IA_Sound", (s.centerspot, fz));
					if (ptr)
					{
						double len = S_GetLength(FlatSounds[ii].sname);
						double ph = i * 0.618034; ph -= floor(ph);     // de-phase identical loops, no RNG
						ptr.A_StartSound(FlatSounds[ii].sname, CHAN_AUTO, FlatSounds[ii].flags,
							FlatSounds[ii].volume * vmul, ATTN_NORM, 0, ph * len);
					}
				}
				break;
			}
		}
	}
```

The patch fixes B1, B3, B4, O1 (actor cost only), O2 and O5. It does not fix the channel count (O1) or B2.
Only the rewrite fixes those.

---

## 3. Recommended: one handler for all three mods (rewrite)

### Where the three mods do the same work twice

**AmbientDecorations (`idleambiance_decoration_events.zs`)**
- It overrides `WorldThingSpawned`, and at `:104` it calls `LoadArrays()` **on every spawned actor**. That
  rewrites 40 rows, including 40 `sound` assignments from strings (each a name lookup), then makes up to 40
  `GetSpecies()` compares and one `FindCVar`.
- At about 40 spawns a tic in a BD22 fight, that is roughly 1,600 row writes and 1,600 compares per tic, for
  casings and blood.
- UA's empty override (O2) adds a second VM call per spawn.

**Sounds and files**
- Both SNDINFOs define `buzz`, `outsidewind`, `scifi-rumble`, `windgust_strong`, `windmill_wind_loop1`,
  `wind_med2` and `portal_beam_loop1` (`UA sndinfo.txt:4-17`, `AD sndinfo.txt:2-9`).
- Both ship byte-identical files at the same `sounds/` paths (md5, §5): 1.41 MB twice.
- Both play `buzz` and `portal_beam_loop1` (UA on light and tech flats, AD on `TechLamp`/`Column`/`TechPillar`).
  The same sound name means they share the stock `$limit` of 2 within 256 units. A lamp under a buzzing
  ceiling is silently blocked by UA's emitters, and stays in the channel list as a retried placeholder.

**Menus and CVars**
- Two option menus, two `user` CVars read in play scope (`uniamb_fVol`, `uniamb_iVol`), two event handlers.
- AD also plays on slot 20 (`CHAN_AMBIENCE = 20`). The survey says keep to 0-7 (18 "Not settled" 7).

**CosmoAmbienceScript (`Source/Ambience.acs`)**
- An `ENTER` script per player plays a random `LocalAmbientSound` every 10-60 s. It is cheap, but:
  - it sets every player's TID to 12000 (`:11`), which overwrites any TID a map's own script gave the player;
  - its `SNDINFO.txt:29-77` maps `DAR41..DAR74` to `NSDARK41..74`, and those lumps do not exist (the files are
    `NSDARK13..32`). So random groups 4-7 are mostly silent. That is for the Cosmo reviewer; it does not change
    the merge.
- 7 of its OGGs are byte-identical internal duplicates (§5).

**Not shared but adjacent**
- Universal Rain and Snow plays its own unpositioned wind loop (`weather.zs:545`). With UA's sky rows, sky areas
  get two winds.

**Conclusion: yes, make them one handler.** Sector beds, decoration loops and random stingers are the same job:
pick the few ambient sounds worth hearing near the players, and play them on a small fixed pool.

### Merged architecture

**One `EventHandler`, no per-spawn hook, K pooled voices.**
1. **`WorldLoaded`** (skipped on `IsReopen`):
   - build the table from one string spec into two `Map<String,int>` (floor, ceiling) and one `Map<Name,int>`
     (decoration class);
   - scan sectors once: two `GetName` calls per sector; the right area; points placed inside the sector, plus
     a 768-unit grid for big sectors, so a large outdoor sky sector is heard where you stand;
   - merge same-sound points into 384-unit cells (measured: median 44 points per map, p90 81, max 262).
2. **First `WorldTick`:** one `ThinkerIterator` pass over map things. It runs after `PostBeginPlay`, so spawners
   have already produced their decorations. BD22/XMVE replacements are mapped back with `Actor.GetReplacee`.
   This replaces AD's per-spawn hook.
3. **Every 8 tics:**
   - find the K nearest live points to any player (deterministic: player positions are synced, and there is
     no `consoleplayer`);
   - fade voices out and in over about 16 tics, retarget free voices with `SetOrigin`, and start loops with a
     hashed `startTime`.
   - Cost: at most 262 points × players distance tests every 8 tics, plus K fade steps per tic.
4. **Cosmo's stingers** run on a tic timer with a named RNG. They are played with `CHANF_LOCAL` on each
   player's pawn, so each machine hears only its own view's sound and no `consoleplayer` read is needed.
5. **CVars:**
   - the voice count is a `server` CVar, because it decides how many actors are spawned;
   - the volumes are `nosave` (local, sound only).
6. **Savegames:** voices and point arrays are saved fields; loops are restored by the engine (23 §6). The
   lookup tables are `transient` and rebuilt on demand.
7. **Precache:** all sounds are listed in GAMEINFO `PrecacheSounds`, so they decode once per session, not per
   map (18 §13).

**Budget:**

| | Now (UA + AD + Cosmo) | Merged |
|---|---|---|
| Actors per map | median 59, max 462 | 6 × players |
| Ambient sources held | median 52, max 344 | ≤ 6 × players |
| Per-spawn VM work | 2 calls, plus AD's 40-row rebuild | 0 |
| Per-tic work | evicted-loop retries | 6 fade steps; one candidate pass every 8 tics |
| Audio size | 23.9 MB across the three folders (13.2 + 3.35 + 7.34) | ≤2.2 MB as mono q3 OGG (UA's used files 0.77 MB; every AD and Cosmo file 1.41 MB before removing duplicates) |

**The code below has not been compiled** (there is no engine binary in this workspace). Every engine API it
uses was grepped in `wadsrc/static/zscript`:
- `Map` (`engine/maps.zs`; survey 14 §6.3);
- `String.Split`, `ToInt`, `ToDouble` (`engine/base.zs:938-940`);
- `Level.PointInSector` (`doombase.zs:514`), `skyflatnum` (`doombase.zs:13`), `SecPlane.ZatPoint`
  (`mapdata.zs:271`);
- `Line.v1/v2/frontsector/backsector` (`mapdata.zs:211`, `:221`), `Vertex.p` (`mapdata.zs:75`);
- `Actor.GetReplacee` (`actor.zs:696`); `class.GetClassName()` (as used at `scriptutil/scriptutil.zs:64`);
- `A_StartSound` with `startTime` (`actor.zs:1199`), `A_SoundVolume` (`actor.zs:1201`), `S_GetLength`
  (`doombase.zs:140`);
- `CHAN_7`, `CHANF_LOOPING`, `CHANF_LISTENERZ`, `CHANF_LOCAL` (`engine/base.zs`).

The owner's mods already use the same patterns: `transient Map<Name,int>` (`Gore/zscript/rsqgo/souls.zs:140`)
and static const string tables (`GlowInTheDark/.../liquids.zs`).

**`zscript.zs`**
```
version "4.14"
#include "zscript/rsenv_ambience.zs"
```

**`zscript/rsenv_ambience.zs`**
```
// RSEnv Ambience: Universal Ambience (sector beds) + Ambient Decorations (decoration loops) +
// Cosmo Ambience (random dark stingers) as one per-map handler and a pool of K voices.

class RSEnv_AmbVoice : Actor
{
	int cand;          // candidate it plays, -1 = free
	double vol, want;  // current and target gain

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOSECTOR
		+NOTONAUTOMAP
		+DONTSPLASH
		+NOGRAVITY
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

class RSEnv_AmbienceHandler : EventHandler
{
	const SLOT = CHAN_7;
	const PICK_EVERY = 8;
	const HEAR_R = 1200.0;       // the stock $rolloff max (wadsrc/static/sndinfo.txt:51)
	const CELL = 384.0;          // same-sound points closer than this are one point
	const MIN_AREA = 8192.0;     // two 64x64 blocks, in map units squared
	const FADE = 0.06;           // gain per tic

	// saved with the level
	Array<double> cx, cy, cz;
	Array<int> crow, ckind;      // ckind: 0 sector bed, 1 decoration
	Array<Actor> cthing;
	Array<RSEnv_AmbVoice> voices;
	int nextShot;
	bool thingsDone;

	// rebuilt when needed (not saved)
	transient Array<String> rSnd;
	transient Array<double> rVol;
	transient Array<int> rMinH;
	transient Map<String, int> floorRow, ceilRow;
	transient Map<Name, int> decoRow;
	transient Map<int, int> cell;
	transient int skyRow;
	transient double gain;

	// sound | volume | F floor, C ceiling, T thing class | min height | names.  Row order = priority (UA's).
	static void Spec(out Array<String> dst)
	{
		static const String R[] =
		{
			"rsenv/amb/water|0.2|F|64|FWATER1 FWATER2 FWATER3 FWATER4 SWATER1 SWATER2 SWATER3 SWATER4",
			"rsenv/amb/nukage|1.0|F|64|NUKAGE1 NUKAGE2 NUKAGE3 NUKAGE4",
			"rsenv/amb/lava|1.0|F|64|LAVA1 LAVA2 LAVA3 LAVA4",
			"rsenv/amb/coal|1.0|F|64|SLIME09 SLIME10 SLIME11 SLIME12 RROCK01 RROCK02",
			"rsenv/amb/flesh|1.0|F|64|BLOOD1 BLOOD2 BLOOD3 SFLR6_1 SFLR6_4 SFLR7_1 SFLR7_4 SKIN2",
			"rsenv/amb/slime|0.3|F|64|SLIME01 SLIME02 SLIME03 SLIME04 SLIME05 SLIME06 SLIME07 SLIME08",
			"rsenv/amb/grass|0.3|F|64|GRASS1 GRASS2",
			"rsenv/amb/terminal|0.3|C|64|CONS1_1 CONS1_5 CONS1_7",
			"rsenv/amb/terminal|0.3|F|64|CONS1_1 CONS1_5 CONS1_7",
			"rsenv/amb/hell|0.2|F|64|FLOOR6_1 FLOOR1_6 REDWALL REDWALL1 FLAT5_3",
			"rsenv/amb/hell|0.2|C|64|FLOOR6_1 FLOOR1_6 REDWALL REDWALL1 FLAT5_3",
			"rsenv/amb/wind|0.2|C|128|F_SKY1 F_SKY3",
			"rsenv/amb/windmed|0.1|C|128|F_SKY2",
			"rsenv/amb/windmill|0.1|C|128|F_SKY4",
			"rsenv/amb/field|0.5|F|64|FLAT14 FLOOR1_1",
			"rsenv/amb/field|0.5|C|64|CEIL4_1 CEIL4_2 CEIL4_3",
			"rsenv/amb/beam|0.5|C|64|FLAT22",
			"rsenv/amb/marble|1.0|F|64|DEM1_5 DEM1_6 FLOOR7_2",
			"rsenv/amb/buzz|1.0|F|64|CEIL1_2 CEIL1_3 CEIL3_4",
			"rsenv/amb/buzz|1.0|C|64|FLAT17 FLAT2 TLITE6_1 TLITE6_4 TLITE6_5 TLITE6_6 CEIL1_2 CEIL1_3 CEIL3_4 GRNLITE1 FLOOR1_7 CEIL3_6",
			"rsenv/amb/drip|0.3|C|64|GRNROCK RROCK03 RROCK13 RROCK04 ROCK4 ROCK5 FLAT5_7 FLAT5_8",
			"rsenv/amb/hall|0.1|C|64|CEIL1_1 CEIL3_1 CEIL3_2 CEIL3_3 CEIL3_5 CEIL5_1 CEIL5_2",
			"rsenv/amb/hall|0.1|F|64|FLAT1 FLAT1_1 FLAT1_2 FLAT1_3 FLAT3 FLAT4 FLAT5 FLAT8 FLAT0_1 FLAT0_2 FLAT0_3 FLAT0_5 FLAT0_6 FLAT0_7 FLAT5_4 MFLR8_1 MFLR8_2 FLAT4_8 FLAT5_1 FLAT5_2 FLAT5_7 FLAT5_8 GRNROCK MFLR8_3 MFLR8_4",
			// Ambient Decorations (vanilla class names; BD22/XMVE replacements are mapped back with GetReplacee)
			"rsenv/amb/buzz|1.0|T|0|Column TechLamp TechLamp2",
			"rsenv/amb/beam|0.7|T|0|TechPillar",
			"rsenv/amb/firesmall|0.2|T|0|BurningBarrel",
			"rsenv/amb/drone4|1.0|T|0|EvilEye",
			"rsenv/amb/heart|1.0|T|0|HeartColumn",
			"rsenv/amb/drone2|1.0|T|0|SkullColumn ShortRedColumn ShortGreenColumn TallRedColumn TallGreenColumn HeadCandles",
			"rsenv/amb/firesmall|0.05|T|0|RedTorch BlueTorch GreenTorch ShortRedTorch ShortBlueTorch ShortGreenTorch",
			"rsenv/amb/drone2|0.05|T|0|FloatingSkull",
			"rsenv/amb/scream|0.1|T|0|BloodyTwitch NonsolidTwitch BrainStem DeadStick LiveStick HangBNoBrain HangTNoBrain HangNoGuts HangTLookingDown HangTLookingUp HangTSkull Meat2 NonsolidMeat2 Meat3 NonsolidMeat3 Meat4 NonsolidMeat4 HeadOnAStick"
		};
		for (int i = 0; i < R.Size(); i++) dst.Push(R[i]);
	}

	void BuildTable()
	{
		rSnd.Clear(); rVol.Clear(); rMinH.Clear();
		floorRow.Clear(); ceilRow.Clear(); decoRow.Clear();
		skyRow = -1;
		Array<String> spec;
		Array<String> f;
		Array<String> names;
		Spec(spec);
		for (int r = 0; r < spec.Size(); r++)
		{
			f.Clear(); names.Clear();
			spec[r].Split(f, "|");
			rSnd.Push(f[0]);
			rVol.Push(f[1].ToDouble());
			rMinH.Push(f[3].ToInt());
			f[4].Split(names, " ", TOK_SKIPEMPTY);
			for (int n = 0; n < names.Size(); n++)
			{
				if (f[2] == "F") { if (!floorRow.CheckKey(names[n])) floorRow.Insert(names[n], r); }
				else if (f[2] == "C")
				{
					if (!ceilRow.CheckKey(names[n])) ceilRow.Insert(names[n], r);
					if (names[n] == "F_SKY1") skyRow = r;
				}
				else decoRow.Insert(names[n], r);
			}
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsReopen) return;   // hub return: points, voices and loops come back from the snapshot (23 §7.1)
		BuildTable();
		cell.Clear();
		ScanSectors();
		SpawnVoices();
		nextShot = Level.maptime + Random[RSEnvAmb](350, 1050);
	}

	// ---- sectors -------------------------------------------------------------------------------
	void ScanSectors()
	{
		for (int i = 0; i < Level.Sectors.Size(); i++)
		{
			Sector s = Level.Sectors[i];
			double fz = s.floorplane.ZatPoint(s.centerspot);
			double h = s.ceilingplane.ZatPoint(s.centerspot) - fz;
			int row = 0x7FFF;
			String fl = TexMan.GetName(s.GetTexture(Sector.floor));
			String cl = TexMan.GetName(s.GetTexture(Sector.ceiling));
			if (floorRow.CheckKey(fl)) { int r = floorRow.Get(fl); if (h > rMinH[r]) row = r; }
			if (ceilRow.CheckKey(cl)) { int r = ceilRow.Get(cl); if (h > rMinH[r] && r < row) row = r; }
			else if (skyRow >= 0 && s.GetTexture(Sector.ceiling) == skyflatnum && h > rMinH[skyRow] && skyRow < row) row = skyRow;
			if (row == 0x7FFF) continue;

			double x0, y0, x1, y1;
			if (AreaBox(s, x0, y0, x1, y1) < MIN_AREA) continue;
			Vector2 c = s.centerspot;
			if (Level.PointInSector(c) != s) c = Inside(s);
			AddPoint(c.x, c.y, fz, row, 0, null);
			// big sectors (outdoor sky, lakes): extra points so the bed is heard where you stand
			for (double gx = x0 + 512; gx < x1 - 256; gx += 768)
			{
				for (double gy = y0 + 512; gy < y1 - 256; gy += 768)
				{
					if (Level.PointInSector((gx, gy)) == s) AddPoint(gx, gy, s.floorplane.ZatPoint((gx, gy)), row, 0, null);
				}
			}
		}
	}

	// signed area with each line oriented by the side this sector is on (fixes UA's polygonArea), and the bbox
	static double AreaBox(Sector s, out double x0, out double y0, out double x1, out double y1)
	{
		double a = 0;
		x0 = 1e9; y0 = 1e9; x1 = -1e9; y1 = -1e9;
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			Vector2 p1 = l.v1.p;
			Vector2 p2 = l.v2.p;
			x0 = min(x0, min(p1.x, p2.x)); x1 = max(x1, max(p1.x, p2.x));
			y0 = min(y0, min(p1.y, p2.y)); y1 = max(y1, max(p1.y, p2.y));
			if (l.frontsector == l.backsector) continue;
			double t = (p1.y + p2.y) * 0.5 * (p2.x - p1.x);
			a += (l.frontsector == s) ? t : -t;
		}
		return a;
	}

	// a point just inside the sector, off the middle of its longest wall
	static Vector2 Inside(Sector s)
	{
		Vector2 best = s.centerspot;
		double bl = -1;
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			Vector2 d = l.v2.p - l.v1.p;
			double len = d.Length();
			if (len < 1 || len <= bl) continue;
			Vector2 n = (d.y, -d.x) / len;            // right of v1->v2 = the front side
			if (l.frontsector != s) n = -n;
			Vector2 p = (l.v1.p + l.v2.p) * 0.5 + n * 16;
			if (Level.PointInSector(p) == s) { best = p; bl = len; }
		}
		return best;
	}

	void AddPoint(double x, double y, double z, int row, int kind, Actor thing)
	{
		int gx = int((x + 32768) / CELL) & 255;
		int gy = int((y + 32768) / CELL) & 255;
		int key = (row * 256 + gx) * 256 + gy;
		if (cell.CheckKey(key))
		{
			int k = cell.Get(key);
			if (ckind[k] == kind) { cx[k] = (cx[k] + x) * 0.5; cy[k] = (cy[k] + y) * 0.5; return; }
		}
		cell.Insert(key, cx.Size());
		cx.Push(x); cy.Push(y); cz.Push(z); crow.Push(row); ckind.Push(kind); cthing.Push(thing);
	}

	// ---- decorations: one pass on the first tic, after map things' PostBeginPlay ----------------
	void ScanThings()
	{
		thingsDone = true;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.bISMONSTER || a.player || a is "RSEnv_AmbVoice") continue;
			Name n = Actor.GetReplacee(a.GetClass()).GetClassName();
			if (!decoRow.CheckKey(n)) continue;
			AddPoint(a.pos.x, a.pos.y, a.pos.z, decoRow.Get(n), 1, a);
		}
	}

	// ---- voices --------------------------------------------------------------------------------
	void SpawnVoices()
	{
		int np = 0;
		for (int p = 0; p < MAXPLAYERS; p++) if (playeringame[p]) np++;
		let cv = CVar.FindCVar('rsenv_amb_voices');    // server cvar: the same number on every machine
		int k = clamp(cv ? cv.GetInt() : 6, 0, 16) * max(np, 1);
		for (int i = 0; i < k; i++)
		{
			let v = RSEnv_AmbVoice(Actor.Spawn("RSEnv_AmbVoice", (0, 0, 0)));
			if (v) { v.cand = -1; voices.Push(v); }
		}
	}

	double Gain(int c) { return clamp(rVol[crow[c]] * gain, 0.0, 1.0); }

	void Reassign()
	{
		int k = voices.Size();
		if (k == 0 || cx.Size() == 0) return;
		if (rSnd.Size() == 0) BuildTable();             // after a save load (transient tables)
		let g = CVar.FindCVar('rsenv_amb_vol');          // nosave: this machine's volume, audio only
		gain = g ? g.GetFloat() : 1.0;

		// the k nearest live points to any player, nearest first
		Array<int> pick;
		Array<double> pd;
		double r2 = HEAR_R * HEAR_R;
		for (int i = 0; i < cx.Size(); i++)
		{
			if (ckind[i] == 1 && !cthing[i]) continue;   // its decoration is gone
			double best = r2;
			for (int p = 0; p < MAXPLAYERS; p++)
			{
				if (!playeringame[p] || !players[p].mo) continue;
				Vector2 d = (cx[i], cy[i]) - players[p].mo.pos.xy;
				best = min(best, d dot d);
			}
			if (best >= r2) continue;
			int at = pd.Size();
			while (at > 0 && pd[at - 1] > best) at--;
			if (at >= k) continue;
			pick.Insert(at, i);
			pd.Insert(at, best);
			if (pick.Size() > k) { pick.Pop(); pd.Pop(); }
		}

		// voices whose point fell out fade away; the rest follow the volume setting
		for (int v = 0; v < k; v++)
		{
			let vo = voices[v];
			if (!vo || vo.cand < 0) continue;
			vo.want = pick.Find(vo.cand) == pick.Size() ? 0.0 : Gain(vo.cand);
		}

		// free voices go to picked points that have none
		for (int j = 0; j < pick.Size(); j++)
		{
			int c = pick[j];
			bool held = false;
			for (int v = 0; v < k && !held; v++) held = voices[v] && voices[v].cand == c;
			if (held) continue;
			for (int v = 0; v < k; v++)
			{
				let vo = voices[v];
				if (!vo || vo.cand >= 0) continue;
				Sound s = rSnd[crow[c]];
				double len = S_GetLength(s);
				double ph = c * 0.618034; ph -= floor(ph);    // de-phase copies of one loop, no RNG
				vo.SetOrigin((cx[c], cy[c], cz[c]), false);
				vo.A_StartSound(s, SLOT, CHANF_LOOPING | CHANF_LISTENERZ, 0.001, ATTN_NORM, 0, ph * len);
				vo.cand = c; vo.vol = 0.001; vo.want = Gain(c);
				break;
			}
		}
	}

	void StepFades()
	{
		for (int v = 0; v < voices.Size(); v++)
		{
			let vo = voices[v];
			if (!vo || vo.cand < 0 || vo.vol == vo.want) continue;
			vo.vol = vo.vol < vo.want ? min(vo.want, vo.vol + FADE) : max(vo.want, vo.vol - FADE);
			if (vo.vol <= 0) { vo.A_StopSound(SLOT); vo.cand = -1; continue; }
			vo.A_SoundVolume(SLOT, vo.vol);
		}
	}

	// ---- Cosmo's dark stingers: one timer, each player hears it on its own machine only ----------
	void OneShot()
	{
		// every random draw comes before the local volume test, so all machines draw the same
		nextShot = Level.maptime + Random[RSEnvAmb](350, 2100);
		String snd = String.Format("rsenv/dark/%d", Random[RSEnvAmb](0, 9));
		double v = FRandom[RSEnvAmb](0.13, 0.38);
		let cv = CVar.FindCVar('rsenv_amb_dark');          // nosave, audio only
		v *= cv ? cv.GetFloat() : 1.0;
		if (v <= 0) return;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (playeringame[p] && players[p].mo) players[p].mo.A_StartSound(snd, CHAN_AUTO, CHANF_LOCAL, v, ATTN_NONE);
		}
	}

	override void WorldTick()
	{
		if (!thingsDone) { if (rSnd.Size() == 0) BuildTable(); ScanThings(); }
		if (Level.maptime % PICK_EVERY == 0) Reassign();
		StepFades();
		if (nextShot > 0 && Level.maptime >= nextShot) OneShot();
	}
}
```

**`CVARINFO`**
```
server int rsenv_amb_voices = 6;   // pooled ambient voices per player (decides actor count: must be server)
nosave float rsenv_amb_vol = 1.0;  // bed volume, this machine only
nosave float rsenv_amb_dark = 1.0; // stinger volume, this machine only
```

**`MAPINFO`**

`PrecacheSounds` in GAMEINFO (gi.cpp:394, 18 §2.6) keeps these loaded across maps, so they decode once:
```
GameInfo
{
	AddEventHandlers = "RSEnv_AmbienceHandler"
	PrecacheSounds = "rsenv/amb/water", "rsenv/amb/nukage", "rsenv/amb/lava", "rsenv/amb/coal", "rsenv/amb/flesh",
		"rsenv/amb/slime", "rsenv/amb/grass", "rsenv/amb/terminal", "rsenv/amb/hell", "rsenv/amb/wind",
		"rsenv/amb/windmed", "rsenv/amb/windmill", "rsenv/amb/field", "rsenv/amb/beam", "rsenv/amb/marble",
		"rsenv/amb/buzz", "rsenv/amb/drip", "rsenv/amb/hall", "rsenv/amb/firesmall", "rsenv/amb/drone2",
		"rsenv/amb/drone4", "rsenv/amb/heart", "rsenv/amb/scream"
}
```

**`SNDINFO`** (files re-encoded mono OGG into `sounds/rsenv/`; one entry per sound):
```
rsenv/amb/water   "sounds/rsenv/water.ogg"
rsenv/amb/hall    "sounds/rsenv/hall.ogg"
// ... one line per rsenv/amb/* name above
$random rsenv/dark/0 { rsenv/dk01 rsenv/dk02 rsenv/dk03 rsenv/dk04 }
// ... rsenv/dark/1..9 from Cosmo's groups; drop its missing NSDARK41-74 entries
```

**`MENUDEF`** (the series block from `tools/rsmenu`, then one row):
```
AddOptionMenu "RSQ_RSOptions"
{
	Submenu "RSEnv Ambience", "RSEnv_AmbOptions"
}
OptionMenu "RSEnv_AmbOptions"
{
	Title "RSEnv Ambience"
	Slider "Ambience volume", "rsenv_amb_vol", 0.0, 1.0, 0.05, 2
	Slider "Dark stingers", "rsenv_amb_dark", 0.0, 1.0, 0.05, 2
	Slider "Ambient voices", "rsenv_amb_voices", 0, 16, 1, 0
}
```

What the merge drops on purpose:
- AD's per-spawn matching of decorations spawned mid-map; the first-tic pass covers map decorations.
- Cosmo's TID change.
- UA's area slider; the area is now right, so a fixed two-block minimum is enough.

---

## 4. Overlap and conflict with the RSQ series

**GlowInTheDark** (`/home/claude/repo/GlowInTheDark/zscript/rsqgd`)
- **Double work:** both classify every sector's floor and ceiling flat at `WorldLoaded`.
  - GITD's list: `handler.zs:268-278`, `liquid.zs`, 591 names in `liquids.zs`.
  - UA's list: `:322-337`, against its own liquid names (`FWATER`, `NUKAGE`, `LAVA`, `SLIME`, `BLOOD`, `RROCK`).
- **Possible merge:** GITD already exposes `liquid` per sector through `RSQGD_Service` (`service.zs:38`). Adding a
  `liquid.kind` request (the `RSQGD_Liquid.EKind` value) would let RSEnv take liquid beds from GITD instead of
  keeping a second name list. Optional, small.
- **No fight:** UA never writes light, colour or sector state; DarkDoomZ (`ddz.zs`) only writes light levels.
- **Shared pattern:** GITD's per-player near-set loop (`handler.zs:677-705`) is the same "near any player, no
  `consoleplayer`" pattern the merged handler uses.

**Gore (RSQ Optimization)**
- No sound code touches these mods; Gore's menu reset skips `snd_` cvars (`rsmenu.zs:460`).
- Gore budgets actors and FX. UA's 59-462 idle actors per map count against the same thinker and blockmap totals
  Gore is trying to keep down.

**SlowMo** (`SlowMo/zscript/rsqsm/clock.zs`)
- **Thinker scan:** `Gather` walks a default `ThinkerIterator("Actor")` (`:1685`). Every `IA_Sound` is in that
  walk.
- **Channel list:** `Repitch` runs one `IsActorPlayingSound` per slowed actor every 4th tic, and each call walks
  the whole channel list (`:1964-1981`). UA's 50-460 channels and placeholders lengthen every one of those walks.
- **No audible fight:** slowed `IA_Sound` loops are not retuned unless `Consider` keeps them, which was not traced.
- **Reverb:** SlowMo also switches room reverb (`reverb.zs:75`), which applies to all sounds; no conflict.

**Other RSQ mods**
- `ThinkerIterator.Create(...)` without a stat list (so they visit `IA_Sound` too) appears in `RS_BDTier.zs`,
  `Controls/classes.zs`, `Grenade/hand.zs`, `gn_hand.zs` (both weapon sets), `RS_Retier.zs`, `Miniboss/fx.zs`
  and `Graveyard/gy_Stone.zs`.
- **Channel pressure:** every RSQ loop (ShieldSaw `CHAN_7`, Grapple `CHAN_BODY`, WoS charge hum, chainsaw) is a
  world sound at priority 0 and competes with UA's beds for the 128 sources (18 §7.5).
- **No conflict:** no RSQ mod uses `uniamb_*`, `IA_Sound` or the UA sound names.

**Other environmental mods**
- **Universal Rain and Snow:** plays its own wind and precipitation loops (`weather.zs:544-545`, `ATTN_NONE`,
  `CHANF_TRANSIENT`). With UA's sky rows, sky areas get two winds. Pick one owner for wind; the merged handler
  can drop its sky rows when Rain and Snow is loaded.
- **FancyWorld and the palette swap:** no sound overlap.

---

## 5. Multiplayer safety and savegames

**Multiplayer**
- `CVar.FindCVar('uniamb_pAreaMin')` is a `user` cvar read in play (`:341`). It decides how many actors spawn,
  so it is per-machine state: **desync risk** (B4).
- `uniamb_fVol` (`:353`) only scales audio: harmless.
- No `consoleplayer` use.
- The merged handler uses only synced inputs for anything that spawns or moves actors:
  - player positions, a `server` cvar and named-RNG draws, all done before any local test;
  - local cvars only scale volume;
  - stingers use `CHANF_LOCAL` on each pawn (18 §2.4).

**Savegames**
- **UA:** handler arrays (`ItemSounds[50]`, `FlatSounds[130]`, about 180 structs) are saved in every save
  (small). Each `IA_Sound` actor and its channel is saved: 59-462 actor objects per save. On load the channels
  are restored "as evicted and restarted two tics later" (18 §13; 23 §6), so loops do come back after a load.
- **No duplication on save load:** per-map `WorldLoaded` is skipped then (15 §5.1).
- **Duplication on hub re-entry:** B3.
- **Merged handler:** K voices plus the point arrays (≤262 × 6 numbers) are saved; the tables are `transient`
  and rebuilt on first use after a load.

---

## 6. Audio inventory (ffprobe + md5)

### UniversalAmbience, largest first

| File | Format | Hz | Ch | s | Bytes | Use | Flags |
|---|---|---|---|---|---|---|---|
| lava_loop.wav | WAV s16 | 48000 | 2 | 13.4 | 2,569,672 | used: LAVA floor | oversized WAV; stereo on a positional loop; 48 kHz for a bed |
| boiling_water_(slime).wav | WAV s16 | 44100 | 2 | 8.4 | 1,482,750 | used: SLIME01-08 floor | oversized WAV; stereo positional; 44 kHz |
| burning_coal.wav | WAV s16 | 44100 | 2 | 7.2 | 1,262,800 | used: SLIME09-12, RROCK01-02 floor | oversized WAV; stereo positional; 44 kHz |
| lake_water.wav | WAV s16 | 22050 | 2 | 14.1 | 1,245,372 | used: FWATER/SWATER floor | oversized WAV; stereo positional |
| cave_drip_edit.wav | WAV s16 | 44100 | 1 | 13.3 | 1,168,898 | used: cave ceilings | oversized WAV; 44 kHz |
| windmill_wind_loop1.wav | WAV s16 | 22050 | 1 | 11.0 | 483,464 | used: F_SKY4; identical in AmbientDecorations | oversized WAV |
| radioactiveAlt3.ogg | OGG | 44100 | 2 | 8.4 | 446,302 | used: NUKAGE (as `radioactive`) | stereo positional; 44 kHz |
| radioactiveAlt4.ogg | OGG | 44100 | 2 | 8.4 | 406,403 | **unused** | |
| combine_terminal_loop1.wav | WAV s16 | 22050 | 1 | 8.9 | 394,640 | used: CONS1_* | oversized WAV |
| outdoor.wav | WAV s16 | 22050 | 1 | 8.6 | 378,814 | used: GRASS | oversized WAV |
| extract_loop1_(portal).wav | WAV s16 | 22050 | 2 | 4.1 | 361,360 | **unused** | oversized WAV |
| wind_med2.wav | WAV s16 | 11025 | 1 | 15.3 | 336,848 | used: F_SKY2; identical in AmbientDecorations | oversized WAV |
| radioactiveAlt2.ogg | OGG | 44100 | 2 | 6.2 | 303,539 | **unused** | |
| lab_loop1.wav | WAV s16 | 22050 | 2 | 3.4 | 303,438 | **unused** | oversized WAV |
| radioactiveAlt.ogg | OGG | 44100 | 2 | 6.2 | 291,650 | **unused** | |
| windgust_strong.ogg | OGG | 22050 | 2 | 12.6 | 269,404 | used: F_SKY1/F_SKY3; identical in AmbientDecorations | stereo positional |
| ambience5.wav | WAV s16 | 11025 | 2 | 5.9 | 261,850 | used: marble | stereo positional |
| ambience6.wav | WAV s16 | 11025 | 2 | 5.4 | 238,926 | used: blood/flesh | stereo positional |
| laundry_machine1_amb_(hell).wav | WAV s16 | 22050 | 1 | 5.3 | 235,850 | used: hell | |
| underground_hall_loop1.wav | WAV s16 | 22050 | 2 | 2.5 | 223,368 | used: generic floors/ceilings (5,137 of 11,890 emitters) | stereo positional |
| field_loop1.wav | WAV s16 | 22050 | 1 | 2.9 | 129,214 | used: blue tech | |
| scifi-rumble.ogg | OGG | 44100 | 2 | 2.7 | 124,698 | **unused**; identical in AmbientDecorations | |
| cave_outdoor1.wav | WAV s16 | 11025 | 1 | 4.8 | 107,114 | **unused** | |
| portal_beam_loop1.wav | WAV s16 | 22050 | 1 | 2.3 | 102,364 | used: FLAT22; identical in AmbientDecorations | |
| buzz.ogg | OGG | 44100 | 2 | 1.9 | 68,077 | used: light flats; identical in AmbientDecorations | stereo positional; 44 kHz |
| outsidewind.ogg | OGG | 44100 | 2 | 1.0 | 21,390 | **unused**; identical in AmbientDecorations | |

No MP3 files in this mod. (Cosmo ships one: `Sounds/Ambience 6/NSDARK27.mp3`.)

### Savings

| | Bytes | vs now |
|---|---|---|
| Whole folder now | 13,218,205 | — |
| Used files only (delete the 8 unused) | 11,298,613 | −1.92 MB |
| Used, mono OGG q4, native rate | 977,025 | −92.6% |
| Used, mono OGG q3, ≤22.05 kHz (recommended for beds) | 769,235 | −94.2% |

The biggest single wins (WAV → mono q3 OGG):

| File | Before | After |
|---|---|---|
| lava_loop | 2.57 MB | 86 KB |
| boiling_water | 1.48 MB | 53 KB |
| burning_coal | 1.26 MB | 40 KB |
| lake_water | 1.25 MB | 76 KB |
| cave_drip_edit | 1.17 MB | 67 KB |

### Exact duplicates across all of `/home/claude/mods/*` (md5, 158 audio files scanned)

Between UniversalAmbience and AmbientDecorations, identical file at the same path (1,406,245 bytes shipped twice):

| File | Bytes |
|---|---|
| sounds/buzz.ogg | 68,077 |
| sounds/outsidewind.ogg | 21,390 |
| sounds/portal_beam_loop1.wav | 102,364 |
| sounds/scifi-rumble.ogg | 124,698 |
| sounds/wind_med2.wav | 336,848 |
| sounds/windgust_strong.ogg | 269,404 |
| sounds/windmill_wind_loop1.wav | 483,464 |

Inside CosmoAmbienceScript:

| Identical pair | Bytes |
|---|---|
| NSDARK01.ogg = NSDARK81.ogg | 23,116 |
| NSDARK02 = NSDARK83 | 23,902 |
| NSDARK03 = NSDARK82 | 18,031 |
| NSDARK04 = NSDARK84 | 21,313 |
| NSDARK05 = NSDARK91 | 14,205 |
| NSDARK06 = NSDARK92 | 19,608 |
| NSDARK07 = NSDARK93 | 13,647 |
| NSDARK08 = NSDARK94 | 9,727 |

So Cosmo's random groups 8 and 9 replay groups 0 and 1.

No duplicates with Rain and Snow, FancyWorld or the palette swap. AmbientDecorations' `radioactive.ogg` is not
identical to any of UA's `radioactiveAlt*` files.

---

## 7. Method notes and what was not settled

- **Map numbers** come from `/tmp/ua_tools/simulate.py`, `sim2.py`, `sim3.py` and `sim4.py`, which re-run UA's
  table and its area and height rules over Doom, Hexen and UDMF maps in the owner's WADs. "Started" applies the
  stock `$limit` (2 within 256) in sector order. "Audible" counts started loops within 1200 units of a point.
  `centerspot` is assumed to be the bounding-box centre.
- **Not timed:** the VM cost of the map-load scan, and the decode time of OGG against WAV on Quest. OGG trades
  file size for decode CPU, which is why the sounds go in `PrecacheSounds` (decoded once per session).
- **Inferred from source reading, not traced:** that a started but inaudible loop keeps its OpenAL source.
  18 §7.5 describes eviction only by priority and distance when sources run out.
