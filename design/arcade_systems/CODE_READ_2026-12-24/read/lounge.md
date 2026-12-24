# LOUNGE: lounge.zs, pets.zs, dance.zs, beats.zs, stuck.zs, window.zs, ambience.zs, radio.zs, fan.zs, dark.zs, deep.zs, and the map generators
1. No CRASH and no HIGH: every index, division, null after Destroy and loop in these files was followed and is guarded; no animal and no guest has a dead end.
2. Seven MEDIUM bugs: our song's clock is wrong in the radio (known, plus three more causes) and is thrown off by touching OG MAP MUSIC; loops saved in the room come back stuck to his head; a new route's first room is dusk or night, never dawn; the radio's volume is lost on a loaded map; the two dancers stand frozen as seen from every bar stool; the road's haze goes when Glow In The Dark changes the darkness.
3. Six LOW bugs: focus loss puts the dancers off the beat; music off or a playlist is not noticed; cars appear at 2,000 units; the window's light reaches twice as far as written; the lost soul can cut a wall's corner; an Arachnotron can end up in a booth.
4. The traffic is sound: replayed offline, 420,000 tics an hour of day, no overlap and no jam. But 10 of its 24 cars are always too far away to be drawn.
5. Biggest savings: furniture pictures (282 MB uncompressed) and car skins (58 MB), 342,642 triangles of furniture, a 19,140-triangle patch of light on the floor, and about 4,500 script calls a tic for halls, radio and cars he is not looking at.

**Read in full:** lounge, pets, dance, beats, stuck, window, ambience, radio, fan, dark, toys, cast, handler, cheer, halls (.zs); Glow In The Dark's deep, ddz, service, mayhem; tools/arcade room_lounge.py, mkroom.py, highway.py, beats.py.
**In part:** bar.zs 1-420 and its spills; smoke.zs (long lines cut); GITD handler.zs (all but about 80 lines) and react.zs 45-200; order.zs to Paper(); handboard.zs (RSQAS_Grips); bowling.zs (RSQAS_RollToy); fallmap.zs (RSQAS_Page); stats.zs (RSQAS_Look); run.zs Load(); hockey, gadgetmachine, arena: their loops only.
**Not run:** the engine was never started. Offline scripts: /home/claude/audit/tmp_lounge (traffic.cpp, soul.cpp, wad.py, md3.py, spot.py). Teardown used: 12, 13, 18, 23, 25.

---
## BUGS

### LOUNGE-1: The radio's meters, the halls' light and the jukebox crowd run on a clock that is not the song's
- Severity: MEDIUM
- Kind: bug (the known one, with three more causes and the fix)
- Where: radio.zs:257-259 (Volume, Beat), 268, 280 (Wave), 120, 142, 307-310 (songAt); used by halls.zs:76, lounge.zs:275, ambience.zs:128
- What happens, four separate causes:
  - The loop. The song goes back to 12.47 s from 58.55 s; `(q / 3) % n` goes back to 0. The song's round is 46.08 s, the script's 58.54 s. At 60 s the song is at 13.9, the meters at 1.5; at 105 s 12.8 against 46.5.
  - A menu. The game's time stops, the music does not (the rooms' MAPINFO has no `pausemusicinmenus`). Every menu adds its length to the error.
  - The load. `songAt = 0` is the map's first tic, but the song starts before the map is built.
  - A saved game. maptime and songAt come from the save; the song does not (it goes on, or starts at 0).
- Proof: `loud.ByteAt((q / 3) % n)`, `int q = level.maptime - songAt - late`. RSQASRM.txt is 683 digits of 3 tics = 58.54 s; beats.zs has From 12.4667, Till 58.5500. Engine: p_tick.cpp:69 (menu pauses sound effects only), p_setup.cpp:451-475 (music first, then handlers), p_saveg.cpp:578-592.
- Fix: dance.zs already has the right clock (RSQAS_Hears.Secs, by the wall clock). Use it in the radio:
  ```
  double At1(int late) { let e = RSQAS_Hears.Get(); if (!e || e.Silent()) return -1;
      int n = RSQAS_Beats.Find(e.song); if (n < 0 || !(e.song ~== "music/RSQASRM.ogg")) return -1;
      double t = e.Secs() - late / 35.0, a = RSQAS_Beats.From(n), z = RSQAS_Beats.Till(n);
      return t >= z ? a + (t - a) % (z - a) : t; }
  double Volume(int late) { double t = At1(late); int k = int(t * 35 / 3); return t < 0 || k >= int(loud.Length()) ? 0 : (loud.ByteAt(k) - 48) / 9.0; }
  ```
  Beat(late) then takes Volume(late), late+3, late+6, late+9; Wave takes Volume(int(abs(m)) / 12 * 3) and Volume(i % 5). In Wave get the song's place once a tic, not 131 times. songAt is then needed for nothing. S-M
- Sure: PROVEN

### LOUNGE-2: Touching OG MAP MUSIC while our song plays puts the dancers and the meters off the beat for good
- Severity: MEDIUM
- Kind: bug
- Where: radio.zs:119-120; dance.zs:20-22
- What happens: he enters the room (our song plays, no station picked), touches OG MAP MUSIC, or turns a knob or the jukebox to it. The song goes on without a break, but both clocks are set to 0: the dancers' beat and bar are now anywhere, until another song starts.
- Proof: Pick() calls `S_ChangeMusic("*", 0, true, true); ... songAt = level.maptime;`. The engine turns "*" into the level's own song and returns at once when that is already playing with the same looping; `force` only gets past a playlist (music.cpp:680-725; s_doomsound.cpp:118-131). Listen() then sees `at == radioAt` fail and sets `began = MSTime()`. Its comment, "the same song can be begun again", is not so here.
- Fix: in Listen() drop the radioAt test: a new song has a new name or a new stream. S
- Sure: PROVEN

### LOUNGE-3: Save in the break room, load, and a hum follows his head until he leaves the room
- Severity: MEDIUM
- Kind: bug
- Where: pets.zs:77 (the purr); the same fault, and much likelier, at hockey.zs:295 and 302 (the table's hum), arena.zs:404 (the crowd), gadgetmachine.zs:136, bowling.zs:365 (balls rolling)
- What happens: he saves by hand anywhere within 560 units of the air hockey table. After the load its hum plays at his own ears wherever he walks, beside the new table's own hum. Save and load again: one more. Nothing stops it but a map change. (The purr does it only if he saves while stroking the lost soul.)
- Proof: these loops are started without CHANF_TRANSIENT on +NOSAVEGAME actors. The engine writes every channel that is not transient (s_sound.cpp:285-299), leaves out the actor (serializer.cpp:1274), reads it back as null (serializer.cpp:1344-1347; s_doomsound.cpp:856), restarts it, and gives a sound with no actor the listener's own place (DoomSoundEngine::CalcPosVel: `*pos = listener->SoundPos()`, then `if (actor != nullptr)`). The toys stop sounds by actor, so they never reach it. ambience.zs and fan.zs already pass CHANF_TRANSIENT.
- Fix: add `| CHANF_TRANSIENT` at those five places. The toys start them again after a load by themselves (Lay() makes a new pet, table, puck). S
- Sure: PROVEN in the code. A run to hear it: stand by the hockey table, save, load, walk to the lounge

### LOUNGE-4: The first room of a new route shows dusk (or night), never the dawn it should
- Severity: MEDIUM
- Kind: bug
- Where: window.zs:79 (Now), 84; toys.zs:628
- What happens: New Game, Arcade Route: the window is at dusk. After a finished route it is at night. The hour is set only when the room is laid, so it stays so for the whole visit; a save and load there turns it to dawn.
- Proof: `return r && r.valid ? clamp(r.row, 0, HOURS - 1) : 3;`. The toys are laid at maptime 6. With no run on the card, handler.Enter() calls BeginBuild(), which reads up to 60 maps at 3 a tic, so with more than about 20 maps the run is not valid yet and Now() is 3, dusk. After a finished route `run` is still the old one, valid, row 4: night.
- Fix: in Now(): `if (h && h.building) return 0;` before the rest. S
- Sure: PROVEN

### LOUNGE-5: The radio's volume is forgotten when a save is loaded on a map, and every map starts at full volume
- Severity: MEDIUM
- Kind: bug
- Where: radio.zs:209, 296, 300-306
- What happens: he turns the left knob down to 30 percent and plays on. On a route map he loads a save: the music is at 100 percent until the next map. Also, at each entrance to the room or a route map the song plays at 100 percent while the map loads, then drops.
- Proof: the script's SetMusicVolume sets the sound system only (vmthunks_actors.cpp:105-111), not Level.MusicVolume; the save keeps Level.MusicVolume, 1.0, and the load sets that (p_saveg.cpp:578-592; g_level.cpp:2354). WorldLoaded is not called on this handler after a load (events.cpp:662), and Again() begins `if (!page) return;`, so on a map it does nothing. The engine sets 1.0 at every exit and map start (g_level.cpp:781, p_setup.cpp:432) and starts the song before WorldLoaded.
- Fix: in Again(), before the page test: `if ((inRoom || c.OnRoute()) && vol < 1) SetMusicVolume(vol);` (onMap is false after five seconds, so ask OnRoute() as WorldLoaded does). For the map start: set it in RSQAS_HearsNow.OnRegister() too, which runs just after the song begins. S
- Sure: PROVEN

### LOUNGE-6: From every bar stool the two dancers at the jukebox stand frozen in mid-step
- Severity: MEDIUM
- Kind: bug
- Where: dance.zs:125
- What happens: he sits or stands at the bar and looks east through the open end of the room. The two dancers hang still, one perhaps in the air or leaning over, while the other guests at the same jukebox go on bobbing.
- Proof: `(h.mo.pos.xy - (JUKEX, JUKEY)).Length() > 680` returns before anything is moved. The jukebox is at (1536, 96); the stools are at x 525 to 705, 832 to 1,012 away. The line from (525, 140) to a dancer at (1470, 128) passes x 1136 at y 132, and the opening there is y 36 to 248. lounge.zs has no such limit.
- Fix: 1100 instead of 680, or use the window's own kind of test (seen through the opening). S
- Sure: PROVEN (geometry); a look from a stool settles it

### LOUNGE-7: Any change of Glow In The Dark's darkness while he is in the room takes the haze off the highway
- Severity: MEDIUM
- Kind: bug
- Where: window.zs:88-101 (Set, once); Glow In The Dark ddz.zs:112-165 (the lab copy and the shipped pack)
- What happens: he moves a Darkness setting, switches Glow In The Dark off or on, lights the Avatar's own cigarette with its smoke mayhem on, or loads a save made under another darkness setting. Every sector outside the window gets the map's light (128, darkened) and fog density 0 back. With density 0 and a colored haze the engine takes the thickness from the light instead: at DarkDoom Lite 223 instead of 42 to 62, a wall of flat color near the glass. It stays so until the room is laid again.
- Proof: ChangeLighting() writes `Lightlevel = BaseLightLevel ...` and `SetFogDensity(max(FogDensity, DeepFog(i)))` for all sectors; BaseLightLevels were read as the map loaded, before Set(). Engine: hw_lighting.cpp GetFogDensity, case 5: `clamp(255 - lightlevel, 30, 255)`. Mayhem holds ddz_mode at 12 (react.zs DropDark), which is such a change. Without a change it does not happen: ChangeLighting does nothing then. The shipped GlowInTheDark has no deep.zs, so there the halls' dark ends (dark.zs Own, fog 170) are lost the same way.
- Fix: in window.zs split the sector part of Set() into Air(h), keep one outside sector's index, and in Step() every 35 tics: `if (level.Sectors[one].lightlevel != Bright(hour)) Air(hour);`. The same for dark.zs: every 35 tics, if a tag 5 last bay's light has moved, run the pass again. S
- Sure: PROVEN by reading; a run to see it: in the lounge, change Darkness Mode

### LOUNGE-8: After the game's window has lost the focus the dancers are off the beat for the rest of the song
- Severity: LOW
- Kind: bug
- Where: dance.zs:26 (Secs)
- What happens: PC, alt-tab away and back, or the pause key: the song stops and goes on where it was, the wall clock does not stop.
- Proof: `int(MSTime()) - began`. `i_pauseinbackground` is on by default; losing the focus stops the music and all tics (s_sound.cpp:51, 1819-1846; d_net.cpp:1004, 1916). The pause key stops the music too (d_net.cpp:2504).
- Fix: for the focus: in RSQAS_Hears.WorldTick compare the wall clock with gametic: gametic goes on in a menu (where the music does too) but not while held; when the clock has run more than 400 ms ahead of gametic since the last tic, add the difference to `began`. The pause key needs a ui count of the time `paused` is on. S
- Sure: LIKELY (whether SteamVR's dashboard takes the focus needs a run)

### LOUNGE-9: With the music off, or a playlist on, the room still moves to our song
- Severity: LOW
- Kind: bug
- Where: radio.zs:259 (`ours`), lounge.zs:272-291, dance.zs:26-27, 128
- What happens: music disabled in the options: the halls' light and the meters go on with the song and the jukebox crowd bobs, while the two dancers rightly stand still. With the engine's playlist, or a music mod that starts its own song later than five seconds in, `ours` stays true. With Music Volume at 0 set during the song, the dancers dance to silence.
- Proof: `ours` is set by Pick() and Hang() only and never compared with musplaying. With music disabled the engine closes the stream and empties the name (S_StopMusic), which only RSQAS_Hears looks at. With the volume put to 0 later the stream stays open (i_music.cpp:73-97), so Silent() is false.
- Fix: LOUNGE-1's At1() answers the first two (it asks Hears for the song that really plays). In Hears.Silent() add snd_musicvolume <= 0, and let the crowd's Dance() ask Silent() as the dancers do. (ambience.zs Song() is right as it is.) S
- Sure: PROVEN

### LOUNGE-10: Cars appear and vanish at 2,000 units, where the haze still lets a fifth of them through
- Severity: LOW
- Kind: bug
- Where: window.zs:43 (ROADA, LENGTH0), 51 (Thick)
- What happens: close to the glass, looking far up or down the road, cars and lamp masts pop in and out before the haze has them.
- Proof: `gl_sprite_distance_cull` is 2000 by default and models are culled too (hw_sprites.cpp:763-787). What is left of a car's contrast at 2,000 is exp(-2000 * density / 64000): 27 percent at density 42, 18 at 54, 14 at 62 (hw_renderstate.h:574-577, main.fp:811). From the middle of the lounge the window's edge hides it; within about 40 units of the glass the far lanes are seen that far.
- Fix: haze of about 96 to 110 (5 to 3 percent left at 2,000). Or lower each car's alpha over its last 250 units before 1,950. Together with LOUNGE-17. S
- Sure: PROVEN (numbers); how much it shows needs a look

### LOUNGE-11: The window's daylight reaches 1,280 units, not 640, and shines through walls into the bowling room
- Severity: LOW
- Kind: bug and optimization
- Where: window.zs:123 (`d.args[3] = 640`); the same doubling for every PENDANTS radius in room_lounge.py:21 and each m.light()
- What happens: with dynamic lights on, at dawn the bowling room's west wall, 1,090 units away and behind solid wall, gets 15 percent of the light's color. Every surface of the lounge, the bar room, the bowling room and part of the arena works this light out for each pixel.
- Proof: a light's reach is its argument times 2 (a_dynlight.h:226). It is NOSHADOWMAP. It is handed on through open edges, not by sight (a_dynlight.cpp CollectWithinRadius), so it gets to the bowling room by the bar's door. Strengths by the engine's own formula: tmp_lounge/spot.py. All furniture is +BRIGHT and takes no such light; walls, floors and the animals do. gl_lights is off by default.
- Fix: args[3] = 300 (it then ends 600 from its place, about x 1,100), its color about 1.5 times as strong for the couches to look the same. The lounge has 9 lights at night, dawn and dusk: 7 from the map, the daylight, the passing car's; the lost soul's makes 10. S
- Sure: PROVEN (reach); the new strength needs a look

### LOUNGE-12: The lost soul can fly through the wall between the lounge and the bowling room
- Severity: LOW
- Kind: bug
- Where: pets.zs:217 (Fly)
- What happens: he stands in the lounge's north-west corner with it (x under about 1,150, y over 250) and it goes home: it takes the straight way to the opening and cuts the corner through the wall.
- Proof: `leg = (DOORX -+ 22, DOORY, CRUISE)` from wherever it is. Replayed from 20,000 places: it always arrives (470 tics at most), 105 times through the wall, all from there. From its own perches never.
- Fix: while `p.y > 240` and `p.x < 1180`, first `leg = (1180, 200, CRUISE)`. S
- Sure: PROVEN

### LOUNGE-13: The loser of the last fight is put in a booth even if he does not fit there
- Severity: LOW
- Kind: bug
- Where: cast.zs:304 (and 303)
- What happens: an Arachnotron that lost in the ring sits in a booth on the next visit, through the table.
- Proof: Fits() lets kind Arachnotron into the RING (tier 5) and keeps it out of BOOTH, but line 304 sends whoever does not fit the bar to BOOTH without asking, and Send() does not ask either.
- Fix: `: Fits(wasDown, BOOTH) ? int(BOOTH) : int(JUKE)`. S
- Sure: PROVEN

---
## OPTIMIZATIONS

### LOUNGE-14: The furniture's pictures take 282 MB, the cars' skins 58 MB
- Severity: MEDIUM (on Quest)
- Kind: optimization
- Where: models/rsqas/*.jpg and their _glow and _spill; models/rsqas/road/car_*.png; highway.py:87 (`up=2`)
- What happens: each of the lounge's 12 kinds of furniture has a 2048 x 2048 skin, a 1024 glow and a 512 spill: about 22 MB each. The 30 car skins are 58.2 MB (77.6 with their smaller copies). For the whole pack's model pictures it is 793 MB in 468 files.
- Proof: 4 bytes a dot on the graphics card, not compressed (teardown 25 section 4.3, gl_hwtexture.cpp:83). The level's precache takes the skins of every state of every class in the map (hw_precache.cpp:151-179), so all 30 car skins are loaded whatever drives by. The files are small on disk (couch.jpg 1.3 MB), so the pack's size does not show it.
- Fix: skins at 1024, glow at 512, spill at 256: 282 becomes about 71 MB. Cars: `up=1` (each voxel is painted as 2 x 2 dots now) gives about a third. Rerun the generators. S-M
- Sure: PROVEN (sums from the files); the look at 1024 needs a run

### LOUNGE-15: 342,642 triangles of lounge furniture, all at full detail at any distance
- Severity: MEDIUM (on Quest)
- Kind: optimization
- Where: lounge.zs WHAT; MODELDEF.lounge
- What happens: lounge 149,046 triangles (20 things), bowling room 104,542 (13), break room 53,590 (7), bar room 35,464 (6). By kind: 8 couches at 11,780 = 94,240; 9 chairs at 8,088 = 72,792; plants 60,470; 4 lava lamps 31,024. The table lists only what lounge.zs lays; the lounge adds the cars (LOUNGE-17), the light on the floor (LOUNGE-16) and 4 hanging lamps (3,112). Twice, for two eyes.
- Fix: cut couch and chair to about 3,000 (seen from 60 units and more they are flat cushions): saves about 115,000. Or a second, light mesh as frame B, and Step() sets `frame` by distance (all of them have one frame but the wax). M
- Sure: PROVEN (counts); teardown 25 has no triangle budget measured

### LOUNGE-16: The patch of light on the lounge's floor is a model of 10,506 to 19,140 triangles
- Severity: LOW
- Kind: optimization
- Where: highway.py:216-229 (the loop with N = 30, k2 = 4); models/rsqas/road/light_*.md3
- What happens: a flat picture on the floor costs more than any car. Night 19,140, afternoon 18,060, morning 15,480, dawn 11,628, dusk 10,506, drawn whenever the lounge is.
- Proof: 30 x 30 squares for each of three panes though the floor is flat; near the kerb each is cut in 16 more.
- Fix: join squares of one height into strips along the pane (highway.py mesh() does this for cars), cut finely only where floor_at() changes. Under 2,000. S
- Sure: PROVEN

### LOUNGE-17: The road moves 24 cars, of which 10 can never be drawn, and compares each with all the others every tic
- Severity: LOW
- Kind: optimization
- Where: window.zs:43-45, 180-181, 227-239, 261-280
- What happens (offline replay, 20 runs of 10 minutes an hour of day), morning and dusk: 23.5 cars on the road, 13.1 within 2,000 units of the lounge. Those are 68,000 triangles on average and 125,000 at worst for each eye (a car in range is drawn whole even if the wall beside the window hides it: hw_bsp.cpp RenderThings goes by sector). Dawn 34,000, afternoon 46,000, night 20,000. Drive makes 566 comparisons and about 850 script calls a tic, Place 96 SetOrigin. All of it stops when he cannot see the window, as the file says.
- Fix: road from y -1,850 to 2,350 (LENGTH0 4,200) and MOST 15, with LOUNGE-10's thicker haze: the same traffic to look at, comparisons down by 60 percent, 36 fewer moved actors. Then keep half length and half width in two arrays, filled in Enter(), in place of LongOf and WideOf calls. And cut the fire truck (10,948) and the trucks (9,954), a sixth of the mean between them. S-M
- Sure: PROVEN (counts)

### LOUNGE-18: The radio draws its oscilloscope every tic wherever he is
- Severity: LOW
- Kind: optimization
- Where: radio.zs:262-284, 321, 328-336, 261 (Show)
- What happens: each tic 131 Volume calls, 130 Spot and SetOrigin, and every second tic 44 times a file name put together and looked up; two more look-ups a tic for the knobs. Also while he bowls or sits in the lounge, where the panel (on the break room's east wall, facing west) cannot be seen. In view it is about 180 separate sprites for each eye.
- Proof: WorldTick calls Wave() with no test of distance. SetOrigin takes the actor out of the world and back and walks the map lines round it (p_maputl.cpp:563-571, P_FindFloorCeiling): 18 lines in that part of the map.
- Fix: `if (mo.pos.x < 452 && (mo.pos.xy - (X, Y)).Length() < 900) Wave();` with the rows, needle and knobs in the same test. Look the 11 meter and 24 knob pictures up once, in Hang(). The bars only change height: 65 of twice the width look the same. S
- Sure: PROVEN

### LOUNGE-19: The halls' light works the song out 290 times a tic, also when no hall can be seen
- Severity: LOW
- Kind: optimization
- Where: halls.zs:90-105, 124 (it calls radio.zs Beat)
- What happens: 176 sectors in the green and red halls and 57 in each of the other two. For each: Swell, Beat, four Volume, two Shade, four setters: about 3,500 calls a tic, in every room and during every game. The value depends only on hall and bay: 32 different ones.
- Fix: fill `double w[32]` once a tic, with its two colors, and write them to the sectors; and return at once while `mo.pos.x > 452`. Saves about 3,000 calls a tic, all of them in the bar, lounge and bowling room. S
- Sure: PROVEN (sector count from RSQAR00.wad)

### LOUNGE-20: 67 invisible blocks of the lounge's furniture run a full actor's tic for nothing
- Severity: LOW
- Kind: optimization
- Where: toys.zs:35-39, 267 (Block); lounge.zs:151-154
- What happens: a RSQAS_ToyBlock never moves and never acts, but is no +NOINTERACTION actor (it must be solid), so it goes through the whole actor tic and three walks over all actors. Every toy's blocks are the same.
- Fix: in Block(): `b.ChangeStatNum(Thinker.STAT_INFO);`. A list under 32 is not ticked and stays solid (teardown 13 section 9.4 and 17; dthinker.cpp:147). Lay() and Wipe() keep them in `all`, so nothing has to find them by iterator. S
- Sure: LIKELY; a run settles it (walk into a couch)

### LOUNGE-21: Small per-tic work in the guests
- Severity: LOW
- Kind: optimization
- Where: bar.zs:221-229 and 329 (Painted), lounge.zs:234, 237-268
- What happens: each new picture of a guest builds a file name and looks it up (up to 13 guests here, 5 at the bar; a new picture every 4 to 8 tics each). Step() looks through all 29 toys each tic for the bar. The lounge's 13 guests are worked out in full also while he is at the west end of the break room.
- Fix: keep the painted pictures in a Map<int, int> per tier; keep the bar's toy as Pinky does (pets.zs:733); skip the guests when he is more than 900 away and the opening is not in sight. S
- Sure: PROVEN (small)

---
## Checked and fine
- **Traffic.** traffic.cpp is window.zs line for line: 20 runs of 10 minutes at each hour, no two cars overlap, none stands still. A lane change is set at once, so two cars cannot take one gap. The car's own lane, its picture index (30 skins, BAL1 A-Z and BAL2 A-D) and the glide at the start are right.
- **Lost soul.** Every state has a way on; Fly() arrives from all 56 pairs of perches and 20,000 places, also at its fastest. Called, stroked, shot, his leaving, the pool game taken over, the guest it visits being replaced: all lead home. (Exception: LOUNGE-12.)
- **Pinky.** Its food can go, move, be held, be out of reach or be under him in every state: it sniffs again or goes back. It cannot swing between GO and BACK: food it accepts is at most 23 from the nearest place it may stand, its reach is 42. He in its way: it waits. It turns solid again only when he is clear of it.
- **Cacodemon.** Without a road, with no car, with the watched car gone or another in its place: it chooses again. It is not solid, by design, like all the guests.
- **Spider.** Its nut taken away on the way, the bowl empty, a hand held out and drawn back, flight while it carries: all reach X_HID.
- **Petting and feeding.** Either hand, and none (USE): the same code, no main hand assumed. A hand with a glass, cue, ball, nut or cigarette does not stroke and takes no nut. A nut is freed when tracking is lost. Two things cannot take one press.
- **The man in the chair.** All seven states end by time or by the hand. If he leaves while pulling, the next step lets go. He waits 105 tics for a player in his round, then walks through him; the file says so. The chair is solid only when he is clear of it.
- **People from the cast.** The dancers', the chair's and order.zs's people are marked busy (PLACES) and not asked for again; nobody is in two places. They are not given back before the map ends, and need not be: the cast is made anew each visit. The lounge's two dancers are `led`, and the lounge does not touch them.
- **After a load.** Again() wipes and lays every toy in order, the lounge before the dancers, so both use the new bodies; an autosave made before tic 6 is laid normally. +NOSAVEGAME pointers come back null and every Wipe() allows for it.
- **Sector changes.** Window and halls write only sectors of this map, which goes when he leaves. deep.zs keeps its own table through a DarkDoomZ pass (ddz.zs:164). dark.zs repeats after a load by design. For a hall's first bays "end" at depth 0 is refused by deep.zs and Own() writes plain white, which changes nothing.
- **dark.zs without Glow In The Dark, with the shipped one, with it switched off:** all give the black ceilings; the shipped one answers -1 and Own() does it. (Exception: LOUNGE-7.)
- **Ambience and fans:** the beds are at most what the header says; each is stopped on leaving and restarted if the sound system drops it; all transient.
- **The jukebox's sticking record:** the volume is put back at the end, when a hand comes, when the toy is wiped, and by the engine at a map change.
- **The radio:** the station list is built 5,000 lumps a tic; an empty list, one station, a missing song and the three name slots are guarded.
- **Fan, window, lounge places:** the fans' walls, the dancers', booths' and chairs' places were checked against the map's numbers; nobody stands in a solid thing.
