// RSQ Glow In The Dark -- SMOKE MAYHEM (owner 2026-12-15 01:51-01:55): RSQ Tactical Rig's cigarette asks it by name
// (RSQGD_Service "event.mayhem", doubleArg its length in seconds; "event.mayhem.stop" ends it) on the bass drop's big
// note, 1.25 s after the cigarette lights, until the smoke's slow time ends. Owner: "darkdoomz black plunge, some of the
// flashing patterns, and room-wide color of a deep red ... i just don't want it to be Another Profile I wanted to be
// this 15 second dark violent mayhem". So it is no profile: a window over whatever the player has, taken back exactly.
//
//   THE BLACK PLUNGE  DarkDoomZ's ddz_mode held at DarkDoom Black (12) for the window (react.zs DropDark, the same hold
//                     RSQ Miniboss's landing uses at DarkDoom Lite), the player's own mode put back after: at the end, on
//                     his death, a level change (WorldUnloaded), and over a save / load (LoadSquareDropDark).
//   THE RED           every room washed deep red, throbbing slowly (0.8 a second), the glow high up the walls (ComputePlane).
//   THE PATTERNS      a red wave rolls out from the smoker every MAY_WAVE tics; a kill flares its room bright red and
//                     kicks the whole wash brighter for a moment; a big kill (a gib, or a monster of MAY_BIG health or
//                     more) flares its room white. Room flares only, never the whole view, at most one every
//                     MAY_FLASH_GAP tics (under 3 a second).
// Nothing here runs with Glow In The Dark off (the glow and the darkness are off then: the player's choice), or in netplay
// for the darkness (ddz_mode is the whole game's, as for the landing). Synced play state; the rig calls from play code.

extend class RSQGD_Handler
{
	const MAY_RED = 0x8C0004;      // deep red
	const MAY_HOT = 0xFF1A08;      // a kill's red
	const MAY_WAVE = 105;          // a red wave from the smoker every 3 s
	const MAY_FLASH_GAP = 12;      // tics between room flashes (under 3 a second)
	const MAY_KICK = 14;           // tics a kill's kick on the whole wash lasts
	const MAY_BIG = 300;           // spawn health of a big kill (white flash)

	int mayStart, mayUntil;        // the window (maptime), 0 none
	double mayMix;                 // the red wash, eased in and out
	int mayKickTic, mayFlashTic, mayWaveTic;
	Actor mayWho;                  // the smoker (the waves roll from him)

	clearscope bool MayhemOn() const { return mayUntil > Level.maptime; }

	void StartMayhem(double secs, Actor who)
	{
		mayStart = Level.maptime;
		mayUntil = Level.maptime + int(clamp(secs, 0.5, 60.0) * 35);
		mayWho = who;
		mayWaveTic = Level.maptime - MAY_WAVE + 10;   // the first wave right after the plunge
		BuildNear();
		dirty = true;
		if (I("rsqgd_debug", 0) > 0) Console.Printf("[RSQGD] smoke mayhem t%d until t%d", mayStart, mayUntil);
	}

	void StopMayhem(String why)
	{
		if (mayUntil <= 0) return;
		mayUntil = 0;
		dirty = true;
		if (I("rsqgd_debug", 0) > 0) Console.Printf("[RSQGD] smoke mayhem over t%d (%s)", Level.maptime, why);
	}

	// every tic (WorldTick): the wash in and out, the waves
	void MayhemTick()
	{
		bool on = MayhemOn() && cOn;
		double was = mayMix;
		mayMix = on ? min(0.92, mayMix + 0.12) : max(0.0, mayMix - 0.06);
		if (was > 0 && mayMix == 0) { dirty = true; mayUntil = 0; }
		if (!on) return;
		if (mayWho && mayWho.health > 0 && Level.maptime - mayWaveTic >= MAY_WAVE)
		{
			mayWaveTic = Level.maptime;
			StartWave(mayWho.pos.xy, MAY_HOT, true);
		}
	}

	// a death in the window: the room flares, the wash kicks
	void MayhemKill(Actor a)
	{
		if (!MayhemOn() || !cOn || !a || !a.bISMONSTER) return;
		mayKickTic = Level.maptime;
		if (Level.maptime - mayFlashTic < MAY_FLASH_GAP || !a.CurSector) return;
		mayFlashTic = Level.maptime;
		bool big = a.health < a.GetGibHealth() || a.SpawnHealth() >= MAY_BIG;
		Flare(a.CurSector.Index(), big ? 0xFFFFFF : MAY_HOT, big ? 14 : FLARE_TICS);
	}

	// the plane's color in the window (ComputePlane, after DOWN's red)
	void MayhemPlane(out int c, out double hh, double t)
	{
		double beat = Wave01(2, t * 48 / 60.0);
		double kick = clamp(1.0 - (Level.maptime - mayKickTic) / double(MAY_KICK), 0.0, 1.0);
		int col = Mix(Scale(MAY_RED, 0.5 + 0.7 * beat), MAY_HOT, 0.6 * kick);
		c = Mix(c, col, mayMix);
		hh += mayMix * (56 + 96 * beat + 80 * kick);
	}
}
