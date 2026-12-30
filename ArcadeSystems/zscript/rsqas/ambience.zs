// RSQ_ArcadeSystems -- WHAT THE BREAK ROOM SOUNDS LIKE (owner 2026-12-23 01:07: "source some low hum air hockeyt sounds, we need to think ambience for our break
// room."; 00:30: "they've been in a dirty pocket dimension arcade for untold time"). The sounds are tools/arcade/real_sounds.py's, their names SNDINFO.room's.
//
//   THE BEDS      ten places for a loop, and only those he is near enough to hear are playing: the room's own air (everywhere), a tube's buzz at each hall's mouth,
//                 cabinets nobody can find behind the south wall, the compressor of the drinks machine; and in the bar two fridges under the back cupboard, the big
//                 star's buzz over the shelves, and the crowd, through the window, along the pane beside him and louder the nearer he goes.
//   ODD THINGS    one every 8 to 40 seconds, from where it belongs: a drip in the pit, a knock in a wall, a tube catching, LUCKY CLAW's tune to nobody, and,
//                 a long way behind the red hall, something.
//   HIS FEET      on the carpet, and only there.
// ALL OF IT LIES UNDER THE RADIO (radio.zs): the louder the song is just then, the lower the beds; in its quiet places the room comes up again.
//
// Channels: the beds' loops at one time are 7 at the very most, in the break room or in the bar (the reaches below), and 1 more actor for the odd things. The hockey's hum
// and the arena's own crowd are their toys'.
// Nothing here is in a savegame (the actors are +NOSAVEGAME, the sounds CHANF_TRANSIENT): a loaded room lays it afresh through RSQAS_Toys.Again().
// Setting: rsqas_ambience.
class RSQAS_AmbSpot : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOSAVEGAME RenderStyle "None"; }
	States { Spawn: TNT1 A -1; Stop; }
}

class RSQAS_AmbienceToy : RSQAS_Toy
{
	const BEDS = 10; const WINDOW = 9;
	const BARX0 = 448.0; const BARX1 = 1136.0; const BARY0 = 36.0; const BARY1 = 248.0;
	const UNDER = 0.68;         // how much of a bed a loud song takes away
	const MOUTH_Y = 272.0; const DARK_Y = 560.0;     // (handler.zs LANE_Y, LANE_GO: walking into the dark leaves the room behind)
	Array<Actor> bed;
	bool live[10];              // which of them are playing
	Actor odd;
	bool lit;
	double duck, sent;          // how much of the beds is let through now, and what they were last told
	int oddAt, tuneAt, oddWas;
	Vector2 stood; double walked;
	TextureID carpet;

	// where each stands: the mouths of the green, the red and the purple hall; behind the south wall; the drinks machine; the bar's two fridges, its star, its window
	// (lanes/BARROOM.md). How loud with no music at all, how fast it is played (no two of a kind sing one note), and from how far it is worth a channel: a little
	// past where its $rolloff ends (SNDINFO.room), so it begins and ends unheard. 0: always
	static double PlaceX(int i) { static const double T[] = { 0.0, -304.0, 304.0, 0.0, -290.0, 188.0, 544.0, 696.0, 620.0, 0.0 }; return T[i]; }
	static double PlaceY(int i) { static const double T[] = { 0.0, 256.0, 256.0, -256.0, -350.0, -242.0, 238.0, 238.0, 240.0, 28.0 }; return T[i]; }
	static double PlaceZ(int i) { static const double T[] = { 60.0, 140.0, 140.0, 140.0, 50.0, 24.0, 16.0, 16.0, 100.0, 70.0 }; return T[i]; }
	static double Level1(int i) { static const double T[] = { 0.34, 0.42, 0.42, 0.42, 0.62, 0.50, 0.40, 0.40, 0.36, 0.55 }; return T[i]; }
	static double Speed(int i) { static const double T[] = { 1.0, 1.0, 0.967, 1.031, 1.0, 1.0, 0.94, 1.043, 1.055, 0.93 }; return T[i]; }
	static double Reach(int i) { static const double T[] = { 0.0, 300.0, 300.0, 300.0, 820.0, 320.0, 320.0, 320.0, 300.0, 360.0 }; return T[i]; }
	static String BedSound(int i) { return i == 0 ? "rsqas/room_tone" : i < 4 || i == 8 ? "rsqas/neon_buzz" : i == 4 ? "rsqas/arcade_far" : i == WINDOW ? "rsqas/crowd_glass" : "rsqas/fridge_hum"; }
	static bool Wanted() { return rsqas_ambience; }

	override void Lay() { lit = false; bed.Clear(); odd = null; }         // (the next Step lights it, if he wants it)
	override void Wipe() { Hush(); Super.Wipe(); }

	void Start(int i)
	{
		if (!bed[i]) return;
		live[i] = true;
		bed[i].A_StartSound(BedSound(i), CHAN_BODY, CHANF_LOOP | CHANF_TRANSIENT, max(0.004, Level1(i) * duck), i ? ATTN_NORM : ATTN_NONE, Speed(i));      // (at 0 it would not start at all)
	}
	void Begin()
	{
		Hush();
		duck = 0.02; sent = duck;                                         // it comes up out of nothing
		for (int i = 0; i < BEDS; i++)
		{
			bed.Push(Actor.Spawn("RSQAS_AmbSpot", (PlaceX(i), PlaceY(i), PlaceZ(i)), NO_REPLACE));
			live[i] = false;                                              // (Near, in this same tic, starts what he can hear)
		}
		odd = Actor.Spawn("RSQAS_AmbSpot", (0, 0, 60), NO_REPLACE);
		oddAt = level.maptime + Random[rsqasamb](8, 20) * 35; tuneAt = level.maptime + 35 * 45; oddWas = -1;
		carpet = TexMan.CheckForTexture("RQXCPT", TexMan.Type_Flat);
		walked = 0; lit = true;
	}
	static bool InBar(Vector2 p) { return p.x >= BARX0 && p.x <= BARX1 && p.y >= BARY0 && p.y <= BARY1; }
	void Near(PlayerPawn mo)                                              // each bed on when he comes within its reach, off when he is well out of it
	{
		for (int i = 0; i < bed.Size(); i++)
		{
			if (!bed[i]) continue;
			if (!RSQAS_Toys.SIDE_ROOMS && i >= 6) continue;                  // the bar's fridges and star and the crowd behind its glass: not in the clean room
			double far = Reach(i), d = (mo.pos.xy - bed[i].pos.xy).Length();
			bool hears = far <= 0 || d < (live[i] ? far + 40 : far);
			if (i == WINDOW) hears = InBar(mo.pos.xy) || (mo.pos.x > BARX1 && mo.pos.y < 430);          // (and from the lounge, which is open to the bar)
			if (hears && !live[i]) Start(i);
			else if (!hears && live[i]) { live[i] = false; bed[i].A_StopSound(CHAN_BODY); }
		}
	}
	void Hush()
	{
		for (int i = 0; i < bed.Size(); i++) if (bed[i]) { bed[i].A_StopSound(CHAN_BODY); bed[i].Destroy(); }
		bed.Clear();
		if (odd) odd.Destroy();
		odd = null; lit = false;
	}

	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		if (!mo) return;
		if (level.maptime % 8 == 0 || !lit)
		{
			if (!Wanted()) { if (lit) Hush(); return; }
			if (!lit) Begin();
			// the crowd is all along the pane: it is heard from the piece of it nearest to him
			if (bed.Size() > WINDOW && bed[WINDOW]) bed[WINDOW].SetOrigin((clamp(mo.pos.x, BARX0 + 12, BARX1 - 12), PlaceY(WINDOW), PlaceZ(WINDOW)), true);
			Near(mo);
		}
		// under the radio, and left behind as he walks into a hall's dark
		double to = 1.0 - UNDER * Song();
		if (mo.pos.y > MOUTH_Y && mo.pos.x < BARX0) to *= clamp(1.0 - (mo.pos.y - MOUTH_Y) / (DARK_Y - MOUTH_Y), 0.1, 1.0);
		duck += clamp(to - duck, -0.03, 0.012);
		if (abs(duck - sent) > 0.01)
		{
			sent = duck;
			for (int i = 0; i < bed.Size(); i++) if (bed[i] && live[i]) bed[i].A_SoundVolume(CHAN_BODY, max(0.004, Level1(i) * duck));
		}
		// one that something stopped (the sound system started anew) goes on again
		if (level.maptime % 70 == 0) for (int i = 0; i < bed.Size(); i++) if (bed[i] && live[i] && !bed[i].IsActorPlayingSound(CHAN_BODY)) Start(i);
		if (level.maptime >= oddAt) Odd1(mo);
		Tread(mo);
	}

	// how much music there is in the room just now, 0..1
	double Song()
	{
		let r = RSQAS_Radio(EventHandler.Find("RSQAS_Radio"));
		if (!r || musplaying.name == "") return 0;
		let c = CVar.FindCVar("snd_musicvolume");
		double v = clamp(r.vol, 0.0, 1.0) * (c ? clamp(c.GetFloat(), 0.0, 1.0) : 1.0);
		if (v < 0.01) return 0;
		double b = r.Beat(0);                                             // our own song's loudness; another station's cannot be known
		return min(1.0, sqrt(v) * (b < 0 ? 0.85 : 0.5 + 0.5 * b));
	}

	static Actor Where(String what) { class<Actor> c = what; if (!c) return null; let it = ThinkerIterator.Create(c); return Actor(it.Next()); }
	void Odd1(PlayerPawn mo)
	{
		oddAt = level.maptime + Random[rsqasamb](8, 40) * 35;
		if (!odd) return;
		int roll = Random[rsqasamb](0, 99), k = roll < 38 ? 0 : roll < 60 ? 1 : roll < 78 ? 2 : roll < 89 ? 3 : 4;
		if (k == oddWas) k = (k + 1) % 3;
		Vector3 at; String s; double v;
		if (k == 3)                                                       // the tune: not over his own game, and not twice in a minute
		{
			let c = Where("RSQAS_PropCrane");
			if (c) at = c.pos + (0, 0, 70); else at = (-424, 150, 70);
			if (level.maptime < tuneAt || (mo.pos.xy - at.xy).Length() < 110) k = 0;
			else { tuneAt = level.maptime + 35 * 75; s = "rsqas/claw_attract"; v = 0.8; }
		}
		static const double DX[] = { -176.0, 176.0, -100.0, 120.0 };   static const double DY[] = { -10.0, 60.0, 214.0, -16.0 };         // the pit's edges
		static const double TX[] = { -304.0, 304.0, 0.0, 620.0 };      static const double TY[] = { 256.0, 256.0, -256.0, 240.0 };       // the tubes: three mouths, the bar's star
		static const double PX[] = { -446.0, 446.0, -250.0, 0.0 };     static const double PY[] = { -120.0, -210.0, -254.0, 254.0 };     // pipes in the walls
		int n = Random[rsqasamb](0, 3);
		if (k == 0) { at = (DX[n], DY[n], -30); s = "rsqas/drip"; v = 0.5; }
		else if (k == 1) { at = (TX[n], TY[n], 150); s = "rsqas/neon_flicker"; v = 0.6; }
		else if (k == 2) { at = (PX[n], PY[n], 195); s = "rsqas/pipe_knock"; v = 0.55; }
		else if (k == 4) { at = (304, 900, 60); s = "rsqas/distant_roar"; v = 0.6; }
		oddWas = k;
		odd.SetOrigin(at, false);
		odd.A_StartSound(s, CHAN_BODY, CHANF_TRANSIENT, v * (0.5 + 0.5 * duck), ATTN_NORM, frandom[rsqasamb](0.94, 1.05));
	}

	// ---- the carpet: by its own picture on the floor under him (mkroom.py), so it goes where the carpet goes; without that picture, by its places
	bool Carpeted(PlayerPawn mo)
	{
		if (carpet.IsValid()) return mo.floorpic == carpet;
		double x = mo.pos.x, y = mo.pos.y;
		if (abs(x) <= 96 && y >= -256 && y <= -110) return true;
		if (abs(x) <= 296 && y >= -112 && y <= 236) return !(abs(x) < 192 && y > -32 && y < 232);
		return InBar(mo.pos.xy) || (x >= 312 && x <= 448 && y >= 40 && y <= 150);         // the bar, and the strip to its mouth
	}
	void Tread(PlayerPawn mo)
	{
		Vector2 d = mo.pos.xy - stood;
		stood = mo.pos.xy;
		double v = d.Length();
		if (v < 0.6 || v > 48 || mo.pos.z > mo.floorz + 1 || !Carpeted(mo)) return;
		walked += v;
		if (walked < 26 + v * 7) return;                                  // the faster, the longer the stride
		walked = 0;
		mo.A_StartSound("rsqas/step_carpet", CHAN_AUTO, CHANF_TRANSIENT, clamp(0.2 + v * 0.04, 0.2, 0.6), ATTN_NORM, frandom[rsqasamb](0.93, 1.07));
	}
}
