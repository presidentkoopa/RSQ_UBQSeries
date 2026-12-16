# Review: Environmental_UA_CosmoAmbienceScript_edited (load slot 3.8)

Mod folder: `/home/claude/mods/Environmental_UA_CosmoAmbienceScript_edited` (read only; its ACS was never run).
Engine: QuestZDoom 17.3 (ZScript 4.14.2). Every API in the new code was grepped in `/home/claude/qzdgz/wadsrc/static/zscript`.
The new code was also compiled and run on the owner's 17.3 rig binary (`tools/rig/bin/qzdoom`; the version guard passed:
"engine 4.14.3, ZScript 4.14.2"), using a stub IWAD and a one-room test map.

## 1. What the mod does (from the code)

`LOADACS` loads the ACS library `Ambience` (`ACS/Ambience.o`, 520 bytes). Its one script is `890 ENTER CLIENTSIDE`
(`Source/Ambience.acs:6`), so it runs once for each player on every map. It sets the player's TID to 12000
(`:11`) and waits 10-30 s (`:12`). Then it loops forever: it picks `random(1,14)` (`:15`). Picks 1-10 play
`darker/amb1..amb0` with `LocalAmbientSound` (an unpositioned `ATTN_NONE` sound with no source actor, heard only
on the machine whose view is the activator) at a random volume of 16-48/127. Pick 4 plays its sound four times,
1 s apart (`:20-31`). Some picks add a hold of 3, 4 or 10 s, and picks 11-14 play nothing. Every pass ends with a
wait of 10-60 s (`:42`). `SNDINFO.txt` turns each `darker/ambN` into a `$random` list of four lumps. It also
defines four "generator" sounds that nothing plays. `o2SNDINFO.txt` is an older SNDINFO that the engine never reads.

## 2. Findings, worst first

### 2a. Bugs

**B1. High: 18 of the 40 sound lumps in SNDINFO do not exist. amb4-amb7 are silent and amb3 is half silent.**
Only 39% of the loop's passes make a sound, and 20 of the 32 different beds shipped are never heard (3.0 MB of dead data).
- `SNDINFO.txt:29-77` assumes the lump names follow the group ("NSDARK" + group + index: amb1 = NSDARK11-14 ...
  amb7 = NSDARK71-74). The files are numbered in order instead: folder "Ambience 0" holds NSDARK01-04,
  "Ambience 1" holds 05-08, and so on up to "Ambience 7" with 29-32. Only "Ambience 8" (81-84) and "Ambience 9"
  (91-94) happen to fit the pattern.
- I checked this in the engine with a test pk3 that held only this mod's `SNDINFO.txt` and `Sounds/` (as data, with
  no LOADACS or ACS) and a probe that called `Wads.CheckNumForName(lump, Wads.ns_sounds)`. NSDARK33, 34 and
  41-74 are **MISSING**. amb1 gets 11-14 (files from folders 2 and 3), amb2 gets 21-24 (folder 5), and amb3 gets
  31-32 (folder 7) plus two lumps that are missing.
- A SNDINFO name with no lump "plays nothing" (`18_SOUND_MUSIC` §3), so picks 4, 5, 6 and 7 still spend their
  holds and waits in silence.
- The result: per pass, P(audible) = (picks 1, 2, 8, 9, 10 + half of 3) / 14 = 5.5/14 = 39%. A pass averages
  36.4 s (10-60 s, plus a mean hold of 1.43 s), so **you hear one bed about every 93 s**. With every group
  present the author's design gives one about every 51 s.
- Never heard: NSDARK05-10, 15-20 and 25-30 (the 40 s MP3 is one of them), plus NSGENE01-04.
- Folder names with spaces and upper case are **not** a problem: the probe found `sounds/ambience 2/nsdark11.wav`
  (the engine lowercases full paths and accepts spaces). The only problem is the numbering.
- The patch fix, if you keep the ACS, is text only and needs no recompile. Replace `SNDINFO.txt:29-77` with:
  ```
  DAR01 NSDARK01
  DAR02 NSDARK02
  DAR03 NSDARK03
  DAR04 NSDARK04
  DAR11 NSDARK05
  DAR12 NSDARK06
  DAR13 NSDARK07
  DAR14 NSDARK08
  DAR21 NSDARK09
  DAR22 NSDARK10
  DAR23 NSDARK11
  DAR24 NSDARK12
  DAR31 NSDARK13
  DAR32 NSDARK14
  DAR33 NSDARK15
  DAR34 NSDARK16
  DAR41 NSDARK17
  DAR42 NSDARK18
  DAR43 NSDARK19
  DAR44 NSDARK20
  DAR51 NSDARK21
  DAR52 NSDARK22
  DAR53 NSDARK23
  DAR54 NSDARK24
  DAR61 NSDARK25
  DAR62 NSDARK26
  DAR63 NSDARK27
  DAR64 NSDARK28
  DAR71 NSDARK29
  DAR72 NSDARK30
  DAR73 NSDARK31
  DAR74 NSDARK32
  DAR81 NSDARK01
  DAR82 NSDARK02
  DAR83 NSDARK03
  DAR84 NSDARK04
  DAR91 NSDARK05
  DAR92 NSDARK06
  DAR93 NSDARK07
  DAR94 NSDARK08
  ```
  amb8 and amb9 then point at the same lumps as amb0 and amb1, so the folders "Ambience 8" and "Ambience 9" can be deleted (see B3).

**B2. Med: `Thing_ChangeTid(0,12000)` (`Source/Ambience.acs:11`) overwrites every player's TID on every map, for nothing.**
- The script never uses TID 12000.
- In co-op every player ends up with the same TID.
- Any map or mod that gives players their own TIDs (the usual `Thing_ChangeTID(0, 1000 + PlayerNumber())` in an
  ENTER script) breaks whenever this ENTER script runs after that one.
- I could not grep BD22 or XMVE (they are not on this machine). In the RSQ repo only `Grapple/jp_original/scripts/hook.acs`
  touches player TIDs, and RSQ_Grapple.pk3 ships no ACS.
- Fix: the rewrite (§3) has no TID. To patch instead, delete line 11 and recompile (see "Does the .o match" below).

**B3. Med: "Ambience 8" and "Ambience 9" are byte-identical copies of "Ambience 0" and "Ambience 1" (md5, 8 files, 151 KB).**
- 81 = 01, 82 = 03, 83 = 02, 84 = 04, 91 = 05, 92 = 06, 93 = 07, 94 = 08.
- As shipped, amb0 and amb8 are the same pool, so NSDARK01-04 make up 2/5.5 = **36% of everything you hear**.

**B4. Low: dead or no-op lines.**
- The `$limit` lines (`SNDINFO.txt:79-93`) do nothing: unpositioned sounds are never limited
  (`18_SOUND_MUSIC` §4.3, §5.4).
- `Darker/generator1-4` (`SNDINFO.txt:8-16`, `:79-82`, `:95-98`) are defined and never played by this mod,
  its siblings or the RSQ repo (grep for `darker/` and `NSGENE` finds only this mod). That is 121 KB of stereo OGG, and NSGENE01 is two identical channels.
- `o2SNDINFO.txt` has the short name `O2SNDINF` (the probe printed it), so the engine never reads it
  (`29_LUMPS` §2.1). It is the older copy, written 18 minutes before `SNDINFO.txt`. Delete it.

**B5. Low (co-op only): after a co-op respawn the beds stop until the next map (by reading the code).**
The ENTER script's activator stays the dead body. `LocalAmbientSound` plays only when the activator passes
`CheckLocalView` (it must be the console player's pawn or camera; `22_NETPLAY_SYNC`, the `actor.zs:730` row), and a corpse
fails that. The rewrite has no activator.

**B6. Low: loudness is uneven.**
- The live files measure -14.7 to -27.8 LUFS integrated, a 13 LU spread (ffmpeg loudnorm, measure only).
- On top of that the script's random volume of 16-48/127 adds -18 to -8.4 dB. Together that is about **23 dB** between the quietest and the loudest event.
  The quiet ones disappear under BD22 gunfire.
- True peak is over 0 dBTP on NSDARK10 (+0.42), NSDARK11 (+0.47) and NSDARK02 (+0.02), so those clip.
- Fix: the conversion in O1 normalises every bed to -20 LUFS / -1.5 dBTP (two-pass linear loudnorm).
  Measured after conversion: 31 of 32 beds sit between -19.6 and -21.1 LUFS. NSDARK07 sits at -25.1 because its peaks hold the gain down. Every peak is now at or below -0.75 dBTP.

### 2b. Optimizations

**O1. High (size): convert WAV and MP3 to OGG, mono, 22.05 kHz. Measured: 7.34 MB becomes 0.79 MB (-89%), with all 32 beds kept.**
The per-file audit (ffprobe):

| Folder | Files | Format | Note |
|---|---|---|---|
| Ambience 0, 1, 8, 9 | NSDARK01-08, 81-84, 91-94 | OGG 44.1k mono, 3-7 s, 10-24 KB | 8 and 9 duplicate 0 and 1 |
| Ambience 2 | 09 OGG; 10-12 WAV 22.05k mono | 1.1-4.6 s, 50-155 KB per WAV | |
| Ambience 3, 4 | 13-20 WAV 22.05k mono | 1.9-3.3 s, 83-148 KB | |
| Ambience 5 | 21 and 24 WAV 22.05k mono; **22 and 23 WAV 44.1k STEREO, 8.2 s, 1.45 MB each** | | the two largest files |
| Ambience 6 | 25-26 WAV 11.025k mono (6.5 s, 12.2 s); **27 MP3 44.1k mono 39.8 s, 638 KB**; 28 WAV 22.05k | | 27 is the only MP3 |
| Ambience 7 | **29 WAV 44.1k mono 549 KB**; 30-32 WAV 22.05k | | |
| Generators | NSGENE01-04 OGG 44.1k stereo, 1-2.4 s | | never played |

- WAV and MP3 total 6.92 MB. As OGG q3 they are 0.85 MB.
- Through the full pipeline (32 beds, 01-32, loudnorm, mono, 22.05 kHz, OGG q3) they total **785,154 bytes**.
- Nothing above 11 kHz is lost: the 44.1 kHz files measure -91 dB (silence) above 11.025 kHz. NSDARK22 and NSDARK29 measure -56 and -70 dB there.
- **Mono or stereo:** the beds play unpositioned (`ATTN_NONE`, no source), so stereo would be valid on PCVR. On Quest every decoded
  sound effect is mixed down to mono anyway (`18_SOUND_MUSIC` §1 fact 6, §7.4). NSDARK22 and 23 have real but narrow width (side
  channel 10-14 dB under mid), so going mono loses little on PCVR and nothing on Quest. Keeping those two in stereo would cost +57 KB.
- The script I ran (it reads the original folder and writes `nsdark01..32.ogg`):
  ```bash
  #!/bin/bash
  # conv.sh <mod>/Sounds <out dir>: 32 beds, two-pass linear loudnorm to -20 LUFS / -1.5 dBTP, mono 22.05 kHz OGG q3
  S="$1"; O="$2"
  for n in $(seq -w 1 32); do
    f=$(ls "$S"/Ambience\ */NSDARK$n.* | head -1)
    j=$(ffmpeg -nostdin -hide_banner -i "$f" -af loudnorm=I=-20:TP=-1.5:LRA=20:print_format=json -f null - 2>&1 | sed -n '/^{/,/^}/p')
    g() { echo "$j" | grep "\"$1\"" | grep -oE '[-0-9.]+' | head -1; }
    ffmpeg -nostdin -v error -y -i "$f" -af "loudnorm=I=-20:TP=-1.5:LRA=20:linear=true:measured_I=$(g input_i):measured_TP=$(g input_tp):measured_LRA=$(g input_lra):measured_thresh=$(g input_thresh):offset=$(g target_offset),aresample=22050" \
      -ac 1 -ar 22050 -c:a libvorbis -q:a 3 "$O/nsdark$n.ogg"
  done
  ```

**O2. Med: the first play of each bed in each map is a decode hitch on the game thread.**
- None of these sounds is precached, so each one is decoded the first time it plays, and again in every map: unmarked sounds are unloaded at
  each level start (`18_SOUND_MUSIC` §13, §14, rated "M-L hitch").
- Measured here with ffmpeg on a desktop Xeon, as a guide only: a 3-8 s bed takes 4-8 ms to decode, and NSDARK27 (the 40 s bed) takes **30 ms** as OGG and 76 ms as MP3. Quest is slower than this machine.
- Fixes, pick one:
  - (a) GameInfo `PrecacheSounds` with all 32 beds (shown in §3, tested to parse and run). There is no hitch during play. The cost is the decode
    inside each map load and up to 7.9 MB of decoded PCM held per map.
  - (b) The new handler's `Arm()` calls `S_GetLength` on the *next* bed (it "loads the sound to measure it", `18_SOUND_MUSIC`
    §2.3). The first decode then falls on the map's first tic, and each later one right after a bed starts.
- Also trim NSDARK27 to 10-12 s. It is 22% of all the decoded audio (1.75 MB at 22.05 kHz) and is the one bed whose decode is clearly visible.

**O3. Low: decoded RAM.** Every played sound is held as decoded PCM (`18_SOUND_MUSIC` §14).
- The worst case for the live set (22 lumps, if all play in one map) is 7.5 MB on Quest and 9.0 MB on PCVR.
- After O1, all 32 beds come to 7.9 MB, so you get 14 more unique beds for the same RAM.

**O4. CPU: no real gain either way, and no gain claimed.**
- The ACS version is one suspended script per player that wakes every 10-60 s, and a 520-byte library loaded per map
  (`29_LUMPS` §8).
- The rewrite costs one `UiTick` VM call per tic (`15_EVENTS` §5.16 and its cost table: "S").
- The rewrite wins on behaviour, options and audio, not on frame time.

### Does the compiled `Ambience.o` match `Source/Ambience.acs`? Yes, byte for byte.
- I built ACC from `github.com/ZDoom/acc` (commit `bdb9bc4`) with gcc and compiled `Source/Ambience.acs` against its `zcommon.acs`. The output is
  520 bytes and `cmp` reports it **identical** to `ACS/Ambience.o`.
- The `.o` dates from 2020-04-05 and the `.acs` from 2022-05-02, so the "_edited" changes to the source were comments only.
- A hand read of the object agrees: the format is ACSe, SPTR has script 890 type ENTER, SFLG 0x0002 (CLIENTSIDE, which GZDoom ignores), and STRL holds
  `darker/amb1`..`darker/amb0`.
- To check again or rebuild: `git clone https://github.com/ZDoom/acc && cd acc && gcc -O1 -w -o acc *.c &&
  ./acc -i . path/to/Ambience.acs out.o && cmp out.o path/to/ACS/Ambience.o`.

## 3. Rewrite: better than patching

**Why it is better:**
- Nothing touches the playsim. There is no TID change and no ACS library (so the generic library name `AMBIENCE` cannot collide with another mod's `acs/ambience.o`; `29_LUMPS` §8).
- It uses a client-side RNG (`CRandom`/`CFRandom`, `14_ZSCRIPT_LANGUAGE`) and reads CVars only in ui code, so it is multiplayer-safe by construction.
- Nothing is saved: a `StaticEventHandler` is never written to a save (`23_SAVEGAMES` §6.1), and the sounds carry `CHANF_TRANSIENT`.
- Every wait now ends in a bed, and all 32 unique beds are used.
- It adds On/Off, Volume, Shortest Wait, Longest Wait and a "With Universal Ambience" choice under Radiant Silvergun Options.

**What I tested on the rig:**
- Clean compile: no errors or warnings from this pk3.
- A 60 s run with waits of 1-2 s under `QZ_SNDLOG=1` played 43 beds with volumes of 0.13-0.36. The "Ambience 4" knock played 4 times, 35 tics apart.
- With a stub `IA_Sound` class loaded: `rsenv_cosmo_ua 1` gave volumes of 0.08-0.19, and `2` played no sound.
- `openmenu RSQ_RSOptions` / `RSENV_Options` opened without VM errors.
- The test run caught one bug (the knocks replayed the *next* bed), which is fixed in the code below.

**Architecture:**
- One `StaticEventHandler`. All its work is in `UiTick`, clocked by `Level.maptime`, which stops while paused, restarts each map, and is never slowed by RSQ SlowMo (`SlowMo/zscript/rsqsm/clock.zs:82`).
- One table of 32 sound names.
- Five `nosave` CVars, as the series does (`Gore/CVARINFO`, `VisualRewards/pk3/CVARINFO.txt`).

The pk3 layout I built and ran is in `/tmp/rsenv_pk3` (the zipped copy is `/tmp/rstest/RSEnv_CosmoAmbience.pk3`, 777 KB):
```
zscript.zs  CVARINFO.txt  MAPINFO.txt  MENUDEF.txt  SNDINFO.txt
zscript/rsenv/cosmo.zs  zscript/rsenv/rsmenu.zs (generated)  sounds/rsenv_cosmo/nsdark01..32.ogg
```

`zscript.zs`
```
version "4.14"
#include "zscript/rsenv/rsmenu.zs"   // GENERATED: add  gen RSENV <path>/zscript/rsenv/rsmenu.zs  to tools/rsmenu/gen_rsmenu.sh
#include "zscript/rsenv/cosmo.zs"
```

`zscript/rsenv/cosmo.zs` (54 lines)
```
// RSEnv Cosmo Ambience: Cosmo's dark ambience beds, one every so often, for this machine's player only.
// Replaces ACS/Ambience.o + LOADACS. All of it runs in UiTick: no thinker, no playsim RNG, no TID change,
// nothing in the savegame (a StaticEventHandler is never saved). Options: Radiant Silvergun Options > Cosmo Ambience.
class RSEnv_CosmoAmbience : StaticEventHandler
{
	const BEDS = 32;                      // rsenv/cosmo/01..32 = Cosmo's folders "Ambience 0".."Ambience 7", 4 each
	ui int nextAt, lastT, pick, knockBed, knocks, knockAt;
	ui double knockVol;
	ui CVar cOn, cVol, cMin, cMax, cUA;
	ui bool uaLoaded;

	override void UiTick()
	{
		if (gamestate != GS_LEVEL) return;
		if (!cOn)
		{
			cOn = CVar.FindCVar('rsenv_cosmo_on');    cVol = CVar.FindCVar('rsenv_cosmo_volume');
			cMin = CVar.FindCVar('rsenv_cosmo_min');  cMax = CVar.FindCVar('rsenv_cosmo_max');
			cUA = CVar.FindCVar('rsenv_cosmo_ua');
			uaLoaded = (class<Actor>)(String.Format("%s", "IA_Sound")) != null;   // UniversalAmbience's sector-loop actor
		}
		int t = Level.maptime;                // stops while paused, restarts each map
		if (t < lastT || t > lastT + 35) { nextAt = 0; knocks = 0; }   // new map, or a save was loaded
		lastT = t;
		double vol = cVol.GetFloat();
		int ua = uaLoaded ? cUA.GetInt() : 0;
		if (!cOn.GetBool() || vol <= 0 || ua == 2) { nextAt = 0; knocks = 0; return; }
		if (ua == 1) vol *= 0.5;
		if (knocks > 0 && t >= knockAt) { PlayBed(knockBed, knockVol); knocks--; knockAt = t + 35; }
		if (nextAt == 0) { Arm(t); return; }
		if (t < nextAt || knocks > 0) return;
		knockVol = vol * CFRandom[RSEnvCosmo](16, 48) / 127.0;   // Cosmo's random(16,48) volume, times the slider
		PlayBed(pick, knockVol);
		knockBed = pick;
		knocks = (pick / 4 == 4) ? 3 : 0;    // "Ambience 4" knocks four times, a second apart, as Cosmo's amb4 did
		knockAt = t + 35;
		Arm(t + knocks * 35);
	}

	// Choose the next bed and when it plays, and decode it now (S_GetLength loads it), not on the tic it starts.
	ui void Arm(int t)
	{
		int lo = max(1, cMin.GetInt());
		int hi = max(lo, cMax.GetInt());
		nextAt = t + CRandom[RSEnvCosmo](lo * TICRATE, hi * TICRATE);
		pick = CRandom[RSEnvCosmo](0, BEDS - 1);
		S_GetLength(String.Format("rsenv/cosmo/%02d", pick + 1));
	}

	ui void PlayBed(int i, double vol)
	{
		S_StartSound(String.Format("rsenv/cosmo/%02d", i + 1), CHAN_AUTO, CHANF_TRANSIENT, vol, ATTN_NONE);
	}
}
```
Notes on this code:
- `Play` is a reserved word (the `play` scope), so the method is named `PlayBed`. `127.` does not parse, so it is written `127.0`.
- `ui` fields in a play class are allowed (`14_ZSCRIPT_LANGUAGE` §8.3).
- `S_StartSound` and `S_GetLength` are static on `Object` (`doombase.zs:135`, `:140`).
- `CHANF_TRANSIENT` is at `engine/base.zs:35`, `TICRATE` at `engine/base.zs:761`, `gamestate` at `engine/base.zs:205`, and `Level` at `doombase.zs:24`.
- The runtime class lookup through `String.Format` is the series' pattern for optional classes (`Score/zscript/rsscore/crit.zs:421`).

`CVARINFO.txt`
```
// RSEnv Cosmo Ambience. nosave like the rest of the series (a save load never reverts them); read in ui code only.
nosave bool  rsenv_cosmo_on     = true;   // beds on/off
nosave float rsenv_cosmo_volume = 1.0;    // times Cosmo's own random 16..48 / 127 (1.0 = as loud as the ACS version)
nosave int   rsenv_cosmo_min    = 20;     // shortest wait between beds, seconds
nosave int   rsenv_cosmo_max    = 70;     // longest wait, seconds
nosave int   rsenv_cosmo_ua     = 1;      // with Universal Ambience loaded: 0 play over it, 1 half volume, 2 off
```

`MAPINFO.txt`. The `PrecacheSounds` line is option O2(a). Drop it to keep RAM low and rely on `Arm()`.
```
GameInfo
{
	AddEventHandlers = "RSEnv_CosmoAmbience"
	PrecacheSounds = "rsenv/cosmo/01", "rsenv/cosmo/02", "rsenv/cosmo/03", "rsenv/cosmo/04", "rsenv/cosmo/05", "rsenv/cosmo/06", "rsenv/cosmo/07", "rsenv/cosmo/08", "rsenv/cosmo/09", "rsenv/cosmo/10", "rsenv/cosmo/11", "rsenv/cosmo/12", "rsenv/cosmo/13", "rsenv/cosmo/14", "rsenv/cosmo/15", "rsenv/cosmo/16", "rsenv/cosmo/17", "rsenv/cosmo/18", "rsenv/cosmo/19", "rsenv/cosmo/20", "rsenv/cosmo/21", "rsenv/cosmo/22", "rsenv/cosmo/23", "rsenv/cosmo/24", "rsenv/cosmo/25", "rsenv/cosmo/26", "rsenv/cosmo/27", "rsenv/cosmo/28", "rsenv/cosmo/29", "rsenv/cosmo/30", "rsenv/cosmo/31", "rsenv/cosmo/32"
}
```

`SNDINFO.txt`. Full paths, so no 8-character short name (`NSDARKxx`) can collide with another mod's lump.
```
// RSEnv Cosmo Ambience: 32 beds = Cosmo's folders "Ambience 0".."Ambience 7" in order (8 and 9 were byte copies of 0 and 1).
// Full paths, so no 8-character lump name can collide with another mod. Unpositioned sounds ignore $limit.
rsenv/cosmo/01	"sounds/rsenv_cosmo/nsdark01.ogg"
rsenv/cosmo/02	"sounds/rsenv_cosmo/nsdark02.ogg"
rsenv/cosmo/03	"sounds/rsenv_cosmo/nsdark03.ogg"
rsenv/cosmo/04	"sounds/rsenv_cosmo/nsdark04.ogg"
rsenv/cosmo/05	"sounds/rsenv_cosmo/nsdark05.ogg"
rsenv/cosmo/06	"sounds/rsenv_cosmo/nsdark06.ogg"
rsenv/cosmo/07	"sounds/rsenv_cosmo/nsdark07.ogg"
rsenv/cosmo/08	"sounds/rsenv_cosmo/nsdark08.ogg"
rsenv/cosmo/09	"sounds/rsenv_cosmo/nsdark09.ogg"
rsenv/cosmo/10	"sounds/rsenv_cosmo/nsdark10.ogg"
rsenv/cosmo/11	"sounds/rsenv_cosmo/nsdark11.ogg"
rsenv/cosmo/12	"sounds/rsenv_cosmo/nsdark12.ogg"
rsenv/cosmo/13	"sounds/rsenv_cosmo/nsdark13.ogg"
rsenv/cosmo/14	"sounds/rsenv_cosmo/nsdark14.ogg"
rsenv/cosmo/15	"sounds/rsenv_cosmo/nsdark15.ogg"
rsenv/cosmo/16	"sounds/rsenv_cosmo/nsdark16.ogg"
rsenv/cosmo/17	"sounds/rsenv_cosmo/nsdark17.ogg"
rsenv/cosmo/18	"sounds/rsenv_cosmo/nsdark18.ogg"
rsenv/cosmo/19	"sounds/rsenv_cosmo/nsdark19.ogg"
rsenv/cosmo/20	"sounds/rsenv_cosmo/nsdark20.ogg"
rsenv/cosmo/21	"sounds/rsenv_cosmo/nsdark21.ogg"
rsenv/cosmo/22	"sounds/rsenv_cosmo/nsdark22.ogg"
rsenv/cosmo/23	"sounds/rsenv_cosmo/nsdark23.ogg"
rsenv/cosmo/24	"sounds/rsenv_cosmo/nsdark24.ogg"
rsenv/cosmo/25	"sounds/rsenv_cosmo/nsdark25.ogg"
rsenv/cosmo/26	"sounds/rsenv_cosmo/nsdark26.ogg"
rsenv/cosmo/27	"sounds/rsenv_cosmo/nsdark27.ogg"
rsenv/cosmo/28	"sounds/rsenv_cosmo/nsdark28.ogg"
rsenv/cosmo/29	"sounds/rsenv_cosmo/nsdark29.ogg"
rsenv/cosmo/30	"sounds/rsenv_cosmo/nsdark30.ogg"
rsenv/cosmo/31	"sounds/rsenv_cosmo/nsdark31.ogg"
rsenv/cosmo/32	"sounds/rsenv_cosmo/nsdark32.ogg"
```

`MENUDEF.txt`
- The series' parent block comes from `tools/rsmenu/parent_block.txt` with `@P@`=RSENV.
- This pk3 loads **before** the RSQ pk3s (slot 3.8), so it must carry the parent block itself. A bare `AddOptionMenu "RSQ_RSOptions"` would be a fatal error, because the menu would not exist yet (`19_HUD_UI`, `menudef.cpp:1273-1277`).
- The page is not in `RSENV_RSMenu.Rank`'s list, so it goes last in the Game group.
- `menutool.py tips` can build `language.rstips` from the `// tip:` lines. Without that file the rows simply show no tip panel.
```
// ---- Radiant Silvergun Options (tools/rsmenu) ----------------------------------------------------
OptionMenu "RSQ_RSOptions" protected
{
	Class "RSENV_RSMenu"
	Title "RADIANT SILVERGUN OPTIONS"
}

AddOptionMenu "OptionsMenu"
{
	RSENVRSLink "Radiant Silvergun Options", "RSQ_RSOptions"
}

AddOptionMenu "RSQ_RSOptions"
{
	Submenu "Cosmo Ambience", "RSENV_Options"
	RSENVResetSeries "Reset All RSQ Mods to Default", "Are you sure? Every RSQ mod goes back to its default settings."
}
// ----------------------------------------------------------------------------------------------------

OptionValue "RSENV_UA"
{
	0, "Play Over It"
	1, "Half Volume"
	2, "Off"
}

OptionMenu "RSENV_Options"
{
	Class "RSENV_TipMenu"
	Title "COSMO AMBIENCE"
	// tip: Dark ambience beds now and then, heard by you only, on every map.
	Option "Cosmo Ambience", "rsenv_cosmo_on", "OnOff"
	// tip: How loud the beds are; 1 is as loud as Cosmo's script.
	Slider "Volume", "rsenv_cosmo_volume", 0.0, 2.0, 0.1, 1
	// tip: The shortest wait between two beds, in seconds.
	Slider "Shortest Wait", "rsenv_cosmo_min", 5, 120, 5, 0
	// tip: The longest wait between two beds, in seconds.
	Slider "Longest Wait", "rsenv_cosmo_max", 10, 240, 5, 0
	// tip: What the beds do when Universal Ambience is loaded too: play over its room loops, at half volume, or not at all.
	Option "With Universal Ambience", "rsenv_cosmo_ua", "RSENV_UA"
}
```
`zscript/rsenv/rsmenu.zs` is the generated copy: `sed 's/@P@/RSENV/g' tools/rsmenu/rsmenu_template.zs`. Add the line
`gen RSENV <path>/zscript/rsenv/rsmenu.zs` to `tools/rsmenu/gen_rsmenu.sh`.

Drop from the old mod: `LOADACS`, `ACS/`, `Source/`, `o2SNDINFO.txt`, `Sounds/Generators`, `Sounds/Ambience 8`, `Sounds/Ambience 9`.

## 4. Overlap and conflict

**With UniversalAmbience (slot 3.9).**
UA's `WorldLoaded` (`idleambiance_events.zs:315-361`) spawns one `IA_Sound` for each sector whose floor or ceiling
flat is in its table and whose area is at least `uniamb_pAreaMin`. Each one plays a looping, positional bed.
Cosmo's beds are unpositioned, so **they stack on every one of those loops, everywhere**. The stacking is worst where UA already plays a dark bed:
- `underground_hall_loop1` on about 40 generic floors and ceilings: FLAT1, FLAT1_x, FLAT3-5, FLAT0_x, FLAT5_x, MFLR8_x, CEIL1_1,
  CEIL3_x, CEIL5_x (`:233-277`). That is most Doom 2 rooms, so a Cosmo bed almost always lands on a UA hall loop.
- `ambience5` on marble (DEM1_5, DEM1_6, FLOOR7_2, `:195-197`).
- `ambience6` on BLOOD1-3, SFLR6_x, SFLR7_x, SKIN2 (`:115-117`, `:144-148`).
- `laundry_machine1_amb_(hell)` on FLOOR6_1, FLOOR1_6, REDWALL, FLAT5_3 (`:152-161`).

With AmbientDecorations (slot 3.7), Cosmo also stacks on `drone2lp`, `drone4lp`, `heartbeat1` and
`citadel_ambient_scream_loop1` on the columns, EvilEye, Headcandles, FloatingSkull and BloodyTwitch
(`idleambiance_decoration_events.zs:47-55`, `:65`, `:68`).

The rewrite's `rsenv_cosmo_ua` (default 1, half volume; 2 turns it off) handles this. UA's presence is found by its `IA_Sound` class, once per session. No cross-mod md5 duplicates involve Cosmo, and no Cosmo file matches another mod's file in duration within 1 ms. The 7 UA/AmbientDecorations twins (buzz, outsidewind, scifi-rumble,
windgust_strong, windmill_wind_loop1, wind_med2, portal_beam_loop1) belong to those reviews.

**With the RSQ series:**
- GlowInTheDark (glows, liquids, DarkDoomZ, room colours) and Gore (RSQ Optimization) play no ambience, ship no ACS,
  define no `darker/` sounds and set no player TIDs (I grepped the repo and the `pk3/` contents), so there is no double work.
- The one point where they meet is the sound-source pool. An unpositioned sound has priority 80 and always takes an OpenAL source. When all 128 are busy in a
  BD22 fight, a Cosmo bed evicts the farthest 3D sound, for example one of Gore's `S_StartSoundAt` (`18_SOUND_MUSIC` §7.5). That is one voice, or at most 3 overlapping during an "Ambience 4" knock, and it is acceptable.
- The new menu joins the shared Radiant Silvergun Options through the standard parent block.

## 5. Multiplayer and savegames

**Original:**
- Multiplayer-safe. ACS `random` uses the synced playsim RNG, and `LocalAmbientSound` plays only for the local view.
- In co-op, B2 (shared TID 12000) and B5 (silence after a respawn) apply.
- Saves: the ACS thinker and the script's wait are saved, the TID persists, and the playing unsourced channel is saved and restarted 2 tics after a load (`18_SOUND_MUSIC` §13).

**Rewrite:**
- Everything is ui-side: `UiTick` runs on the local machine only (`15_EVENTS` §5.16) and uses the client RNG (`CRandom`/`CFRandom`).
  The `nosave` CVars are read only in ui code. No playsim state is written, so nothing can desync.
- Each player hears their own stream, as before.
- Saves: nothing is written. Static handlers are never saved (`23_SAVEGAMES` §6.1), and the sounds use `CHANF_TRANSIENT`.
  When a save is loaded, `maptime` jumps and the handler re-arms its timer.
