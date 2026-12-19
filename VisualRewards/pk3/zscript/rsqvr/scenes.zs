// =====================================================================================================================
// SCENES (2026-11-09; the start of the arcade brain, design/ARCADE_BRAIN.md). Other mods report a scene starting and
// ending by name; VisualRewards decides what the player hears. For now a scene carries music only.
//
//   RSQVR_Service GetInt("scene.push", key, priority, owner, null, music)   key: the scene ("bossfight"); music: a
//                                                                          SNDINFO name ('rsqvr/music/boss1'); owner: 0
//                                                                          everyone, or a player's number + 1 (only that
//                                                                          player hears it: "down" + n); 1 taken, 0 not
//   RSQVR_Service GetInt("scene.pop",  key)                               1 removed, 0 it wasn't there
//
// Scenes stack: the highest priority (the latest among equals) is heard. How its track is heard is Scene Music Mode
// (rsqvr_scene_mode, owner 2026-12-18 18:46: "i want our DOWN and bossfight music to NOT restart the Synthdoom music I
// was listening to before"):
//   0 Over My Music (default): the music that is playing (a music mod's song: SynthDoom's) is turned to silent and
//     keeps playing underneath, and the scene's track plays over it as a looping sound. When no scene is left the
//     track stops and the music fades back in, the same song, where it has got to. Nothing is restarted, because
//     nothing was stopped: QuestZDoom cannot pause or seek music from a mod, so this is the only way to keep a song.
//   1 In Place of My Music: the 2026-12-15 way. The scene's track is played AS the music (S_ChangeMusic), and the
//     music that was playing is put back from its start when no scene is left.
// A Bossfight's track under DOWN starts again when you get up; if the miniboss dies while you are DOWN, getting up
// brings back the level music.
// =====================================================================================================================
class RSQVR_Scene play
{
	String key;
	int prio;
	String music;    // a SNDINFO name, "" none
	int owner;       // -1 everyone, else the one player who hears it
}

class RSQVR_Scenes : EventHandler
{
	Array<RSQVR_Scene> stack;
	// THE TRACK IS THE MUSIC (owner 2026-12-15 16:06: "absolutely never once have heard this miniboss or down music. not
	// once." / "my music file needs to be overwritten by the miniboss music. if we are going to cut out my music
	// completely we better play something"). Until then a scene's track was a looping SOUND on the player (channels 32765
	// down) with the level music turned to silent under it: the level music did go silent, and the sound was never
	// heard. Now the scene's track is played AS the music (S_ChangeMusic), and when no scene is left the music that was
	// playing before is put back (from its start: QuestZDoom cannot seek music from a mod). A scene under the top one
	// starts again from its beginning when the top one goes.
	//   nowFile: the music file this handler has playing, "" none; backName / backOrder: what to put back.
	//   Twice a second while a scene's track is up it is checked: a music mod that changed the track is overridden.
	const HOLD_TICS = 17;
	transient String nowFile;
	transient String backName;
	transient int backOrder;
	transient double fade;        // 0..1, the track coming in
	transient int holdAt;
	const CH_TOP = 32765;         // the sound channels, from here down: Over My Music plays on CH_TOP; the rest are only
	const CH_MAX = 6;             // stopped once, for a save made with an old build's track on them

	// OVER MY MUSIC (mode 0). The track starts at its full loudness at once and the music fades out under it (an old
	// build started it at 0.001 and raised it: never heard, 2026-11-09 to 12-15, maybe culled as too quiet to play).
	//   sndName: the SNDINFO name playing on CH_TOP, "" none; sndEar: the pawn it plays on; musVol: the music volume
	//   this handler last set (1 = left alone).
	transient String sndName;
	transient Actor sndEar;
	transient double musVol;
	transient bool musInit;
	transient int lastMode;       // the mode last tic (-1 not yet): a change in the menu undoes the other mode first
	transient int checkAt;        // a debug check of the sound, a tic after it starts

	// a scene's SNDINFO name to the music file it plays (S_ChangeMusic takes a lump or a full path); another name is
	// taken as a music lump's own name
	static String FileOf(String music)
	{
		if (music ~== "rsqvr/music/boss1") return "sounds/rsqvr/RVQMUS1.ogg";
		if (music ~== "rsqvr/music/down") return "sounds/rsqvr/RVQMUS2.ogg";
		return music;
	}

	static RSQVR_Scenes Get() { return RSQVR_Scenes(RSQTHP_CvKeep.Handler("RSQVR_Scenes")); }

	static double CF(Name n, double def) { let c = RSQTHP_CvKeep.Get(n, players[consoleplayer]); return c ? c.GetFloat() : def; }
	static double Step() { return 1.0 / max(1.0, CF('rsqvr_scene_fade', 2.0) * TICRATE); }

	static int Mode()
	{
		let c = RSQTHP_CvKeep.Get('rsqvr_scene_mode', players[consoleplayer]);
		return c ? clamp(c.GetInt(), 0, 1) : 0;
	}

	static bool MusicOn()
	{
		let c = RSQTHP_CvKeep.Get('rsqvr_scene_music', players[consoleplayer]);
		return !c || c.GetBool();
	}

	int Push(String key, int prio, Name music, int owner = -1)
	{
		if (key == "") return 0;
		for (int i = 0; i < stack.Size(); i++) if (stack[i].key ~== key) { stack.Delete(i); break; }
		let s = new("RSQVR_Scene");
		String m = music;
		if (music == 'None') m = "";
		s.key = key; s.prio = prio; s.music = m; s.owner = owner;
		int at = stack.Size();
		while (at > 0 && stack[at - 1].prio > prio) at--;
		stack.Insert(at, s);
		return 1;
	}

	int Pop(String key)
	{
		for (int i = 0; i < stack.Size(); i++)
			if (stack[i].key ~== key) { stack.Delete(i); return 1; }
		return 0;
	}

	bool Mine(RSQVR_Scene s) { return s.music != "" && (s.owner < 0 || s.owner == consoleplayer); }

	// the track this machine's player hears: the top scene that is everyone's or his (worked out here, per machine: the
	// stack is the same everywhere, only what each player hears differs)
	String TopMusic()
	{
		for (int i = stack.Size() - 1; i >= 0; i--) if (Mine(stack[i])) return stack[i].music;
		return "";
	}

	bool OnStack(String music)
	{
		for (int i = 0; i < stack.Size(); i++) if (Mine(stack[i]) && stack[i].music == music) return true;
		return false;
	}

	Actor Ear() { return players[consoleplayer].mo; }

	// the old looping sounds, if a save carried any
	void StopAll()
	{
		let ear = Ear();
		if (ear) for (int c = CH_TOP; c > CH_TOP - CH_MAX; c--) ear.A_StopSound(c);
	}

	// leaving the map: a scene never carries into the next one (owner 11-10: a Bossfight's track must not play on). The
	// next map starts its own music; if it names the one that was playing before the scene, the engine would keep ours,
	// so the old one is put back here first
	override void WorldUnloaded(WorldEvent e)
	{
		if (e.IsSaveGame) return;
		stack.Clear();
		if (nowFile != "") Back();
		OverOff();
		SetMusVol(1.0);
	}

	override void WorldLoaded(WorldEvent e)
	{
		StopAll();
		sndName = ""; sndEar = null; musInit = false; lastMode = -1;
		if (!e.IsSaveGame) { stack.Clear(); if (nowFile != "") Back(); else SetMusicVolume(1.0); }
	}

	// the music volume, set only when it changes (owner 11-10: another mod's own music fade is left alone otherwise)
	void SetMusVol(double v, bool force = false)
	{
		if (!force && musInit && abs(v - musVol) < 0.0005) return;
		musVol = v; musInit = true;
		SetMusicVolume(v);
	}

	// Over My Music: stop the track (the music fades back in from WorldTick)
	void OverOff()
	{
		if (sndName == "") return;
		Dbg(String.Format("scene sound out: %s; the music fades back in where it has got to (%s)", sndName, musplaying.name));
		if (sndEar) sndEar.A_StopSound(CH_TOP);
		let ear = Ear();
		if (ear && ear != sndEar) ear.A_StopSound(CH_TOP);
		sndName = ""; sndEar = null;
	}

	void OverOn(String heard, double vol)
	{
		let ear = Ear();
		if (!ear) return;
		if (sndEar && sndEar != ear) sndEar.A_StopSound(CH_TOP);
		ear.A_StartSound(heard, CH_TOP, CHANF_LOOP | CHANF_NOSTOP, vol, ATTN_NONE);
		if (sndName != heard)
			Dbg(String.Format("scene sound in: %s (%.1f s long%s) at %.2f over %s, which keeps playing silent", heard,
				S_GetLength(heard), S_GetLength(heard) <= 0 ? ": NOT LOADED" : "", vol, musplaying.name));
		sndName = heard; sndEar = ear;
		checkAt = level.maptime + 2;
	}

	void Back()
	{
		Dbg(String.Format("scene music out: back to %s", backName));
		nowFile = "";
		if (backName != "") S_ChangeMusic(backName, backOrder, true, true);
		else S_ChangeMusic("*", 0, true, true);
		SetMusicVolume(1.0);
	}

	override void WorldTick()
	{
		int mode = Mode();
		if (mode != lastMode)
		{
			// the other mode's leftovers go first: its track as the music, or its sound and the silent music
			if (lastMode >= 0) Dbg(String.Format("scene music mode %d -> %d", lastMode, mode));
			if (mode == 0 && nowFile != "") Back();
			if (mode == 1) { OverOff(); SetMusVol(1.0, true); }
			lastMode = mode;
		}
		if (mode == 0) { OverTick(); return; }
		double vol = clamp(CF('rsqvr_scene_volume', 1.0), 0.0, 1.0);
		String heard = MusicOn() ? TopMusic() : "";
		String file = heard == "" ? "" : FileOf(heard);
		bool hold = false;
		if (level.maptime >= holdAt || holdAt - level.maptime > HOLD_TICS) { holdAt = level.maptime + HOLD_TICS; hold = true; }
		if (file != nowFile)
		{
			if (file == "") Back();
			else
			{
				// what to put back: the music playing now, unless it is a scene's own (one scene over another)
				if (nowFile == "") { backName = musplaying.name; backOrder = musplaying.baseorder; }
				bool ok = S_ChangeMusic(file, 0, true, true);
				nowFile = file;
				fade = 0.4;
				SetMusicVolume(fade * vol);
				Dbg(String.Format("scene music in: %s (%s), over %s: %s", heard, file, backName, ok ? "playing" : "NOT FOUND"));
			}
		}
		else if (nowFile != "")
		{
			// something else changed the music under a scene: the scene's track again
			if (hold && !(musplaying.name ~== nowFile))
			{
				Dbg(String.Format("scene music: %s was playing, %s again", musplaying.name, nowFile));
				S_ChangeMusic(nowFile, 0, true, true);
			}
			if (fade < 1.0) { fade = min(1.0, fade + Step()); SetMusicVolume(fade * vol); }
			else if (hold) SetMusicVolume(vol);
		}
	}

	// Over My Music, each tic: the heard track plays on CH_TOP at the scene volume and the music sits at silent under it;
	// with no scene the music fades back in. Twice a second the track is started again if something stopped it (CHANF_NOSTOP
	// leaves it alone while it plays) and the music is put back to silent if something turned it up (a music mod).
	void OverTick()
	{
		double vol = clamp(CF('rsqvr_scene_volume', 1.0), 0.0, 1.0);
		String heard = MusicOn() ? TopMusic() : "";
		bool hold = false;
		if (level.maptime >= holdAt || holdAt - level.maptime > HOLD_TICS) { holdAt = level.maptime + HOLD_TICS; hold = true; }
		let ear = Ear();
		if (heard == "")
		{
			OverOff();
			if (musInit && musVol < 1.0) SetMusVol(min(1.0, musVol + Step()));
			return;
		}
		if (heard != sndName || ear != sndEar) OverOn(heard, vol);
		else if (ear)
		{
			if (hold && !ear.IsActorPlayingSound(CH_TOP))
			{
				Dbg(String.Format("scene sound %s had stopped: started again", heard));
				OverOn(heard, vol);
			}
			else ear.A_SoundVolume(CH_TOP, vol);
		}
		if (checkAt && level.maptime >= checkAt)
		{
			checkAt = 0;
			Dbg(String.Format("scene sound %s %s", sndName, ear && ear.IsActorPlayingSound(CH_TOP) ? "is playing" : "IS NOT PLAYING"));
		}
		if (!musInit) SetMusVol(1.0, true);
		if (musVol > 0) SetMusVol(max(0.0, musVol - Step()));
		else if (hold) SetMusVol(0.0, true);
	}

	static void Dbg(String s) { let c = RSQTHP_CvKeep.Find('rsqvr_scene_debug'); if (c && c.GetBool()) Console.Printf("RSQVR %s", s); }
}
