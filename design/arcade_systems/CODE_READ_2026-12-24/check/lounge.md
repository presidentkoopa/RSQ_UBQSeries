# CHECK OF LANE LOUNGE (report checked: /home/claude/audit/read/lounge.md)
Every finding was followed again from the code and the engine source. Offline tests: /home/claude/audit/tmp_check_lounge (soul.cpp and soulfix.cpp, along.py, traffic.cpp and short_*.cpp, bays.py). The engine was not started.

**Result:** 21 findings: 19 CONFIRMED, 2 PARTLY, 0 WRONG. No CRASH, no HIGH, and I found none either. Six of the proposed fixes must be changed before they go in: 1, 4, 5, 7, 17, 19. One should not go in at all: 8. New: 1 LOW.

| Finding | Verdict | Severity | Why |
|---|---|---|---|
| 1 meters, halls, crowd on a wrong clock | CONFIRMED, fix completed | MEDIUM | the ogg's own tags loop 12.467 to 58.550 s; the script loops 0 to 58.54 |
| 2 OG MAP MUSIC throws the beat off | CONFIRMED | MEDIUM | the engine returns early, the song never restarts, `began` does. With no music mod loaded, EVERY touch of the jukebox does it |
| 3 loops saved, hum follows his head | CONFIRMED | MEDIUM | no guard between the save and CalcPosVel; ValidatePosVel lets a null actor through |
| 4 a new route's first room is dusk or night | CONFIRMED, fix changed | MEDIUM | the toys are laid at tic 6, the route needs a third of its maps in tics |
| 5 radio volume lost on a loaded map | CONFIRMED, fix changed | MEDIUM | Again() leaves at `if (!page)`; the reader's fix mutes a net game |
| 6 dancers frozen from the stools | CONFIRMED | MEDIUM | stools 832 to 1,012 away, limit 680, the line of sight is open |
| 7 darkness change takes the highway's haze | CONFIRMED, fix changed | MEDIUM | ddz writes light and fog for all sectors; the check must be every tic, not every 35 |
| 8 off the beat after focus loss | CONFIRMED on a desktop; FIX REJECTED | LOW | the fix would itself shift the beat at every hitch and save. In VR: needs a run |
| 9 music off or playlist not noticed | CONFIRMED | LOW | `ours` is never compared with what plays |
| 10 cars pop at 2,000 | CONFIRMED | LOW | cull 2000; exp(-d x 2000 / 64000) = 27, 18, 14 percent |
| 11 daylight reaches 1,280 | CONFIRMED | LOW | GetRadius() returns the argument times 2 |
| 12 lost soul through the wall | CONFIRMED, and more often than written | LOW | also while it keeps him company (Along) |
| 13 Arachnotron in a booth | CONFIRMED | LOW | line 304 does not ask Fits(), Send() does not either |
| 14 pictures 282 MB and 58 MB | CONFIRMED | MEDIUM on Quest | summed again; gl_precache is on by default |
| 15 342,642 triangles | CONFIRMED | MEDIUM on Quest | counted again: 53,590 / 35,464 / 149,046 / 104,542 |
| 16 floor light 10,506 to 19,140 triangles | CONFIRMED | LOW | read from the five md3 files |
| 17 the road's 24 cars | PARTLY | LOW | the numbers are right; no car is "never drawn" (10 of 24 at any moment); the fix as written makes dawn and night too busy |
| 18 oscilloscope every tic | CONFIRMED | LOW | no distance test before Wave() |
| 19 halls' light 290 times a tic | PARTLY | LOW | the cost is right; the cut-off at x 452 would freeze a hall he can see |
| 20 67 blocks tick for nothing | CONFIRMED by reading | LOW | counted 67; ChangeStatNum(STAT_INFO) is safe here |
| 21 small per-tic work | CONFIRMED | LOW | small |

---
## Details and diffs

### LOUNGE-1: CONFIRMED, MEDIUM
- The ogg holds LOOP_START=549780, LOOP_END=2582054 at 44,100: 12.467 and 58.550 s. RSQASRM.txt is 683 digits = 58.54 s. At 60 s the song is at 13.92 and the meters at 1.46; at 105 s 12.83 against 46.46.
- Looked for and not found: `pausemusicinmenus` in MAPINFO; any correction of songAt after a menu or a load.
- The reader's text leaves two holes. Beat() must still give a negative number when our song does not play (halls.zs, lounge.zs and ambience.zs all branch on it), and his Volume() gives 0. And At1() finds the handler and the song by name on each of some 1,300 calls a tic. This does it once a tic. radio.zs:
```
-	double Volume(int q) { int n = loud.Length(); return q < 0 || n < 9 ? 0 : (loud.ByteAt((q / 3) % n) - 48) / 9.0; }
+	// where our own song is, in seconds, by the clock on the wall (dance.zs); under 0: it does not play. Asked once a tic
+	transient double songT; transient int songTic;
+	double Playing1()
+	{
+		if (songTic == level.maptime + 1) return songT;
+		songTic = level.maptime + 1; songT = -1;
+		let e = RSQAS_Hears.Get();
+		if (e && !e.Silent() && e.song ~== "music/RSQASRM.ogg") songT = e.Secs();
+		return songT;
+	}
+	double Volume(int late)                     // `late` tics ago
+	{
+		double t = Playing1() - late / 35.0;
+		int n = RSQAS_Beats.Find("music/RSQASRM.ogg");
+		if (t < 0 || n < 0) return 0;
+		double a = RSQAS_Beats.From(n), z = RSQAS_Beats.Till(n);
+		if (t >= z && z - a > 1) t = a + (t - a) % (z - a);
+		int k = int(t * 35 / 3);
+		return k < int(loud.Length()) ? (loud.ByteAt(k) - 48) / 9.0 : 0;
+	}
-	double Beat(int late) { if (!page || !ours) return -1; int q = level.maptime - songAt - late; return (Volume(q) + Volume(q - 3) * 2 + Volume(q - 6) * 2 + Volume(q - 9)) / 6; }
+	double Beat(int late) { if (!page || Playing1() < 0) return -1; return (Volume(late) + Volume(late + 3) * 2 + Volume(late + 6) * 2 + Volume(late + 9)) / 6; }
 in Wave():
-		int t = level.maptime - songAt; double y0;
+		int t = level.maptime - songAt; double y0; bool our1 = Playing1() >= 0;
-			if (ours) a = 0.08 + 0.92 * Volume(t - int(abs(m)) / 12 * 3);
+			if (our1) a = 0.08 + 0.92 * Volume(int(abs(m)) / 12 * 3);
-			double v = ours ? Volume(t - (i % 5)) : ...
+			double v = our1 ? Volume(i % 5) : ...
```
- Needs LOUNGE-2 with it, or Pick() still resets the clock it now leans on. Old saves are fine (the new fields are transient). It also settles LOUNGE-9 for the meters, the halls and the crowd.

### LOUNGE-2: CONFIRMED, MEDIUM
- radio.zs:119-120 to music.cpp S_ChangeMusic: "*" becomes the level's song; same name, same looping, same order: `return true` with nothing restarted. `force` is only looked at for a playlist. So the comment at dance.zs:20 is false: nothing in Pick() can begin the same song again.
- Likelier than written: with no music mod loaded the only station is OG MAP MUSIC, and jukebox -> Turn(1) -> Pick(0) runs on every touch.
- It also happens after a load made in the same room: songAt comes from the save, radioAt does not, the song goes on, `began` is reset. The same fix covers it.
```
dance.zs
-	String song; voidptr stream; int began, radioAt;
+	String song; voidptr stream; int began;
-		let ra = RSQAS_Radio(EventHandler.Find("RSQAS_Radio"));
-		int at = ra ? ra.songAt : 0;                                // (the same song can be begun again)
-		if (musplaying.handle == stream && at == radioAt && musplaying.name == song) return;
-		song = musplaying.name; stream = musplaying.handle; radioAt = at; began = MSTime();
+		if (musplaying.handle == stream && musplaying.name == song) return;      // (asked for again, a song that plays goes on: S_ChangeMusic)
+		song = musplaying.name; stream = musplaying.handle; began = MSTime();
```

### LOUNGE-3: CONFIRMED, MEDIUM
- Path: AllActiveChannels leaves out only FORGETTABLE, UI and TRANSIENT; Serialize(DObject*) writes no key for an OF_Transient actor (+NOSAVEGAME) and reads it as null; RestartChannel -> CalcPosVel gives the listener's place; ValidatePosVel passes. Looked for a StopAll in RSQAS_Loaded or in any toy's Wipe: none. Wipe stops by the new actor, not by null.
- After a load every one of the five starts its own loop again: hockey Lay() sets humVol and slideVol to 0, the arena sets loud = -1, bowling asks IsActorPlayingSound, a pet is new, the vending coil's spin is 0. So the flag loses nothing. A save made before the fix still hums once, until he leaves the room.
```
pets.zs:77            CHANF_LOOPING                  ->  CHANF_LOOPING | CHANF_TRANSIENT
arena.zs:404          CHANF_LOOPING                  ->  CHANF_LOOPING | CHANF_TRANSIENT
bowling.zs:365        CHANF_LOOPING                  ->  CHANF_LOOPING | CHANF_TRANSIENT
gadgetmachine.zs:136  CHANF_LOOPING                  ->  CHANF_LOOPING | CHANF_TRANSIENT
hockey.zs:295, 302    CHANF_LOOPING | CHANF_NOSTOP   ->  CHANF_LOOPING | CHANF_NOSTOP | CHANF_TRANSIENT
```

### LOUNGE-4: CONFIRMED, MEDIUM
- Toys lie at maptime 6, BuildStep reads 3 maps a tic. Doom II alone gives 30 maps, 10 tics: always dusk. After a finished route `run` stays the old one, valid, row 4, while BeginBuild runs: night.
- The reader's `return 0` is wrong for a route built from a password, which may begin at map 4: handler.pass has the row and is only dropped when the build is done.
```
window.zs:79
-	int Now() { let h = room ? room.roomH : null; let r = h ? h.run : null; return ...
+	int Now() { let h = room ? room.roomH : null; if (h && h.building) return h.pass ? clamp(h.pass.row, 0, HOURS - 1) : 0; let r = h ? h.run : null; return ...
```

### LOUNGE-5: CONFIRMED, MEDIUM
- I_SetMusicVolume does not touch Level.MusicVolume; the save writes 1.0 and the load sets it; WorldLoaded is skipped for handlers out of a save; RSQAS_Loaded does call Again(), which leaves at once without a page.
- The reader's fix breaks a net game: radio.zs:289 returns before `vol` is read, so there vol is 0, and OnRoute() can be true: a loaded map would go silent. It needs the multiplayer test.
```
radio.zs, Again()
+		let c = RSQAS_Continue(EventHandler.Find("RSQAS_Continue"));
+		if (!multiplayer && vol < 1 && (inRoom || (c && c.OnRoute()))) SetMusicVolume(vol);       // the engine has just set the save's own, which is always full
 		if (!page) return;
 		...
-		if (vol < 1) SetMusicVolume(vol);
```
- RSQAS_Loaded calls h.Enter(true) before ra.Again(), so OnRoute() is already right.
- The loud moment at each map's start is real (p_setup.cpp:432, then the song, then seconds of loading). RSQAS_HearsNow.OnRegister() does run between them, but the handlers' own run is not loaded yet, so OnRoute() cannot be asked there; the card can. Optional:
```
dance.zs, RSQAS_HearsNow.OnRegister(), after the Listen
+		if (multiplayer) return;
+		bool mine1 = level.MapName.Left(5) ~== "RSQAR";
+		if (!mine1) { let r = RSQAS_Run.Load(); mine1 = r.valid && (r.state == RSQAS_Run.PLAYING || r.state == RSQAS_Run.CLEARED) && (r.Current() ~== level.MapName || RSQAS_Ambush.Here()); }
+		let v = CVar.FindCVar("rsqas_radiovol");
+		if (mine1 && v && v.GetFloat() < 1) SetMusicVolume(clamp(v.GetFloat(), 0.0, 1.0));
```

### LOUNGE-6: CONFIRMED, MEDIUM
- Stools at (525..705, 140), jukebox (1536, 96): 832 to 1,012. The lines to both dancers cross x 1136 at y 91 to 133; the opening is y 36 to 248. The lounge's own crowd has no limit, and the lounge leaves these two alone (`led`), so nobody moves them. They are also not turned to him, for f.Step() picks the picture.
```
dance.zs:125
-	... .Length() > 680 || ...
+	... .Length() > 1120 || ...
```

### LOUNGE-7: CONFIRMED, MEDIUM
- ddz.zs ChangeLighting (lab copy and shipped pack) writes Lightlevel and SetFogDensity for every sector when a setting changed; the map's 128 is its base. Colored haze, density 0, no level fog: hw_lighting.cpp case 5, 255 - light. Lite: 128 - 96 = 32, density 223.
- One more cause, with the lab copy: Night Indoors on (rsqgd_nightin over 0; its default and the looks I read are 0) and RSQ Environment's day moving. Then all rooms are rewritten each time the daylight steps, with no act of his.
- That is why every 35 tics is wrong: the haze would go and come back again and again. Every tic costs one comparison. The network event runs before WorldTick in the same tic, so it is never seen. ddz's result is never exactly 112, 130, 150, 230 or 240 at the usual settings (128, 80, 32, 0).
```
window.zs
+	int one;                                            // one sector out there: did somebody else write the light?
+	void Air(int h)
+	{
+		one = -1;
 		for (int pass = 0; pass < 3; pass++)
 		{   ... the loop of Set(), as it is; and inside, before `let s`:
+				if (pass == 0 && one < 0) one = n;
 		}
+	}
 	void Set(int h)
 	{
 		hour = h;
-		(that loop)
+		Air(h);
 in Step(), after the Sees test:
+		if (one >= 0 && level.Sectors[one].lightlevel != Bright(hour)) Air(hour);
```
- The dark.zs half (the shipped pack takes the halls' end fog away) is true but LOW: Own()'s special colors stay and are black at the ends. Same way, only for what Own() did:
```
dark.zs
+	transient Sector mark1; transient int lit1;
-		if (done || level.maptime < 1) return;
+		if (level.maptime < 1 || (done && (!mark1 || mark1.lightlevel == lit1))) return;
-			else Own(level.Sectors[i], how, far);
+			else { Own(level.Sectors[i], how, far); if (far > 0) { mark1 = level.Sectors[i]; lit1 = mark1.lightlevel; } }
```

### LOUNGE-8: CONFIRMED on a desktop, LOW; do not use the proposed fix
- True: S_SetSoundPaused pauses the music and sets pauseext, TryRunTics returns, MSTime runs on.
- The fix (add any lead of over 400 ms of the wall clock over gametic) does harm. A single player game makes at most BACKUPTICS/2-1 tics after a stall and drops the rest, so gametic falls behind for good at every long stall, while the music, on its own thread, plays on. Loading a map, writing a save or a shader hitch would each push the beat off. Today they do not.
- If it is wanted at all: only a lead of over 2,000 ms, with the reference set anew in WorldLoaded. First see whether SteamVR's dashboard takes the focus. Shortest run: in the lounge open the dashboard for ten seconds, close it, watch the dancers.

### LOUNGE-9: CONFIRMED, LOW
- S_StopMusic(true) empties the name and the stream; only RSQAS_Hears looks. LOUNGE-1's diff settles the meters, the halls and the crowd. For the volume at 0: in RSQAS_Hears.Silent() `let c = CVar.FindCVar("snd_musicvolume"); return song == "" || stream == null || (c && c.GetFloat() <= 0);`.

### LOUNGE-10: CONFIRMED, LOW
- exp2(-1.4427 d dist / 64000) is exp(-d dist / 64000). Of the two fixes take the thicker haze: a car faded by alpha needs a see-through render style and shows its own far side. But 96 to 110 changes a look the owner has approved: his to say.

### LOUNGE-11: CONFIRMED, LOW
- args[3] = 300 ends the light 600 from (1715, 250), at about x 1,115. On the round couches it falls from 0.79 to 0.56, so 1.4 to 1.5 times the color is right. gl_lights is off by default.

### LOUNGE-12: CONFIRMED, LOW, and more common than written
- Going home: 105 of 20,000 places again, and 88 of 20,000 in flight from a blow. NEW: while it keeps him company. When he stands near the lounge's west wall, its circle round him (36 to 50) passes x 1136, Fly() sends it to the door, and it goes through the wall: at (1158, 350) 49 tics inside the wall in 30 s, at (1160, 270) 24 tics (along.py).
- The reader's fix, run: 0 of 20,000 both ways, and 0 tics in Along at all four places I tried. In Fly():
```
pets.zs:217
-	if ((p.x < DOORX) != (to.x < DOORX)) { leg = (DOORX + (to.x < DOORX ? -22 : 22), DOORY, CRUISE); last = false; }
+	if ((p.x < DOORX) != (to.x < DOORX))
+	{
+		leg = (DOORX + (to.x < DOORX ? -22 : 22), DOORY, CRUISE); last = false;
+		if (to.x < DOORX && p.y > 240 && p.x < 1180) leg = (1180, 200, CRUISE);        // out of the lounge's corner first
+	}
```

### LOUNGE-13: CONFIRMED, LOW
- RING takes tier 5; arena.zs:1299 writes FIGHT_LOST for either man. Fix as proposed. JUKE takes an Arachnotron, and dance.zs already avoids it for its own two when it draws them itself.

### LOUNGE-14: CONFIRMED, MEDIUM on Quest
- 13 kinds by MODELDEF.lounge give 237 MB, the kerb's and the table game's two sets bring it to 281; cars 55.5 MiB = 58.2 MB; all model pictures 760.6 MiB. hw_precache.cpp marks every skin of every state of a class in the map; gl_precache is true by default. `up=2` in highway.py pack() repeats each dot, so `up=1` loses nothing.

### LOUNGE-15, 16: CONFIRMED
- 46 things, 342,642 triangles, the split by room as written. Floor light: 11,628 / 15,480 / 18,060 / 10,506 / 19,140. Both are triangle counts, not measured frame time.

### LOUNGE-17: PARTLY, LOW
- Replayed: 23.5 cars, 13.1 in range, 566 comparisons. Every car comes into range in its turn; "10 can never be drawn" should read "10 at any moment".
- The fix misses Busy(): 12, 24, 16, 24, 7 are for 6,800 units. On 4,200 with MOST 15 and Busy as it is: dawn 10.5 cars in range in place of 6.6, afternoon 13.2 in place of 8.7, night 6.2 in place of 3.8. More triangles, not fewer. With Busy 7, 15, 10, 15, 4: 6.2 / 13.2 / 8.8 / 13.2 / 3.5, as now; comparisons 219 in place of 566; no overlap. So:
```
window.zs
-	const ROADA = -3150.0; const LENGTH0 = 6800.0;
+	const ROADA = -1850.0; const LENGTH0 = 4200.0;
-	const LANES = 6; const HOURS = 5; const MOST = 24; ...
+	const LANES = 6; const HOURS = 5; const MOST = 15; ...
-	static int Busy(int h) { static const int T[] = { 12, 24, 16, 24, 7 }; ...
+	static int Busy(int h) { static const int T[] = { 7, 15, 10, 15, 4 }; ...
```
- Only with the thicker haze: the south end is then at 1,890 from him, nearer than the cull.

### LOUNGE-18: CONFIRMED, LOW
- The test must come after `let mo` and allow for no player: `if (mo && mo.pos.x < 452 && (mo.pos.xy - (X, Y)).Length() < 900) Wave();`. The panel faces west at x 444, so nobody east of 452 sees it.

### LOUNGE-19: PARTLY, LOW
- 176 + 57 + 57 = 290 sectors, bays 0 to 7, four halls: 32 values, `w[32]` cannot be overrun (all bays counted from the map).
- The cut-off is wrong. Through the bar's mouth (x 450, y 40 to 150) the red hall's mouth (x 208 to 400, y 258) is in sight from the bar's west end as far as x 705. At 452 its light would stand still before his eyes. Use 720. The first Light() from Lay() must still run without a player:
```
halls.zs
-	override void WorldTick() { if (on) Light(); }
+	override void WorldTick() { if (!on) return; let mo = players[consoleplayer].mo; if (!multiplayer && mo && mo.pos.x > 720) return; Light(); }
```

### LOUNGE-20: CONFIRMED by reading, LOW
- 8 couches x 3 + 2 booths x 3 + 1 game x 2 + 35 = 67. ChangeStatNum links it straight into the list, which clears "just spawned"; PostBeginPlay is then not called, and this class has nothing there. Lists under 32 are not ticked (dthinker.cpp:147) but are destroyed with the map. No file looks for a RSQAS_ToyBlock by iterator. Pinky's and the mancubus's blocks are not made by Block() and keep working as they are.

### LOUNGE-21: CONFIRMED, LOW
- As written; little to gain.

---
## New findings

### LOUNGE-X1: After a load the mancubus's chair is silent for as long as he had been near it before
- Severity: LOW
- Kind: bug
- Where: stuck.zs:57 (Lay), 63 (Creak)
- What happens: he spends ten minutes in the lounge, saves, loads. The mancubus shifts, strains and is pulled, and the chair does not creak until another ten minutes have gone by.
- Proof: Lay() sets `clock1 = 0` but not `creakAt`, which is saved with the toy (a plain field; RSQAS_Toys.toys is saved, and Again() calls Lay() on the same object). Creak() asks `clock1 > creakAt`. Looked for another place that sets creakAt: there is none. Thud() has its own creak and is still heard.
- Fix: stuck.zs:57 `clock1 = 0;` -> `clock1 = 0; creakAt = 0;`. S
- Sure: PROVEN. The same pattern was looked for in the other toys of this lane (idleAt, dreamAt, glanceAt, playAt, skipAt, rustleAt, oddAt): each is set again or counts by a clock that is saved too.

## Read again for crashes and lost progress: nothing
- Indexes: the 46-long tables, SPT / STX / STA for all 13 guests, the 13 car kinds, Moves1 with a negative bar, CORNER, bays, sits / many in cast.zs: all in range. Station 0 always exists, so `was[0]` holds.
- Divisions: every vector division has a max() or a length test before it.
- Loops: Rows(), Enter(), Frame(), the peanut's search, NextFight(): all bounded.
- Solid things: the mancubus's block is laid solid by a load even if the player stands on the spot; the engine lets a player who overlaps a solid thing move away from it (p_map.cpp:1458-1479), so he is not stuck.
- Net games: the toys and the radio stay out; the halls' light and dark.zs only change how things look.
