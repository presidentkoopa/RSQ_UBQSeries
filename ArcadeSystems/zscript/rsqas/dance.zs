// RSQ_ArcadeSystems -- TWO WHO DANCE AT THE JUKEBOX (owner 2026-12-23 14:27, of the ideas for the guests: "i love all your ideas, maybe not 4 right now", after "more detail, more
// cute, more life").
//
// ON THE BEAT: a script cannot hear a song, so our own are measured beforehand (tools/arcade/beats.py writes beats.zs: how fast, where a bar begins, how lively each bar is), and
// RSQAS_Hears knows by the clock on the wall how far into it the music is, for it plays on while a menu holds the game still. Another's song (a music mod's station) is not in the
// table: then they sway, evenly.
// WHAT THEY DO: a move lasts two bars. Which one goes by what he is (seven sorts) and by how lively the song is just there. They look at the jukebox for two bars and at one another
// for two; at the song's fullest only at one another. His feet go by the walk's own pictures, a step to each half beat, his arms by those he strikes with.
// WHO: the crowd at the jukebox (cast.zs, lounge.zs), all but the one who leans on it; where it has not two of them, people who have no place tonight.
// WHERE: on either side of the way to the jukebox, which stays free. When it is off, shut, or its record sticks, they stop and look at it.

// WHERE THE SONG IS. A static handler: it is in no savegame, and the music it times is not either
class RSQAS_Hears : StaticEventHandler
{
	String song; voidptr stream; int began, radioAt;
	static RSQAS_Hears Get() { return RSQAS_Hears(StaticEventHandler.Find("RSQAS_Hears")); }
	void Listen()
	{
		let ra = RSQAS_Radio(EventHandler.Find("RSQAS_Radio"));
		int at = ra ? ra.songAt : 0;                                // (the same song can be begun again)
		if (musplaying.handle == stream && at == radioAt && musplaying.name == song) return;
		song = musplaying.name; stream = musplaying.handle; radioAt = at; began = MSTime();
	}
	override void WorldLoaded(WorldEvent e) { Listen(); }
	override void WorldTick() { if (level.MapName.Left(5) ~== "RSQAR") Listen(); }
	double Secs() { return max(0, int(MSTime()) - began) / 1000.0; }
	bool Silent() { return song == "" || stream == null; }
}
// (this one is made as a map begins to load, just after its music has begun; the static one is only told when all of the map is there, seconds later)
class RSQAS_HearsNow : EventHandler { override void OnRegister() { let s = RSQAS_Hears.Get(); if (s) s.Listen(); } }

class RSQAS_Dancer play
{
	RSQAS_BarFolk f; bool own; int sort1;
	Vector2 home; Vector2 full; State feet[4], arms1[2];
	int half, move1, armNow; double since, faces;                   // the half beat his feet are at; the move, and the beat it began at
	double dx, up, tilt, turn, tall;                                // where the move has him: aside, up, over (degrees), round, and drawn out (plus) or squashed
	double ox, oup, otilt, oturn, otall;                            // and where the last one left him
}

class RSQAS_DanceToy : RSQAS_Toy
{
	enum EMove { MV_SWAY, MV_STEP, MV_BOUNCE, MV_TWIST, MV_TURN, MV_HOP, MV_ARMS, MV_STOMP, MV_ROLL, MV_GLIDE, MV_SHAKE }
	enum ESort { SO_MAN, SO_IMP, SO_BONES, SO_FLOATS, SO_BIG, SO_DOG, SO_FLAME, SORTS }
	const JUKEX = 1536.0; const JUKEY = 96.0;                       // (lounge.zs T_JUKE)
	const LATE1 = 0.05;                                             // what the ear gets is a little behind what is played
	RSQAS_Dancer who[2]; int ids[2]; bool begun;
	RSQAS_LoungeToy lounge; RSQAS_Radio radio;
	double goes, sways; int still;                                  // goes: 0 they stand, 1 they dance

	static Vector2 Place(int s) { return s ? (1470, 128) : (1470, 65); }
	static int SortOf(String k)
	{
		if (k ~== "DoomImp") return SO_IMP;
		if (k ~== "Revenant") return SO_BONES;
		if (k ~== "Cacodemon" || k ~== "PainElemental" || k ~== "LostSoul") return SO_FLOATS;
		if (k ~== "HellKnight" || k ~== "BaronOfHell" || k ~== "Fatso" || k ~== "Arachnotron") return SO_BIG;
		if (k ~== "Demon") return SO_DOG;
		return k ~== "Archvile" ? SO_FLAME : SO_MAN;
	}
	// a sort's moves: four for a quiet bar, four for most, four for the fullest; each for two bars, by turns
	static int Moves1(int sort1, int part, int n)
	{
		static const int M[] = {
			0, 1, 0, 9,   1, 3, 6, 4,   6, 5, 4, 10,                // the men: step, twist, a turn
			0, 3, 1, 3,   3, 5, 6, 1,   5, 4, 6, 5,                 // imps hop
			0, 9, 0, 1,   9, 6, 4, 10,  6, 4, 10, 5,                // bones glide, and shake
			0, 0, 2, 0,   2, 8, 0, 4,   8, 2, 8, 4,                 // what floats rolls right over
			0, 2, 0, 1,   7, 1, 7, 6,   7, 6, 4, 7,                 // the big ones stamp
			0, 2, 2, 3,   5, 3, 2, 4,   5, 4, 5, 3,                 // dogs jump, and chase their tails
			0, 9, 10, 0,  9, 6, 4, 9,   6, 10, 4, 6 };
		return M[clamp(sort1, 0, SORTS - 1) * 12 + clamp(part, 0, 2) * 4 + (n & 3)];
	}

	override void Lay()
	{
		lounge = null; radio = null; goes = 0; still = 0; who[0] = null; who[1] = null;
		if (!RSQAS_RollToy.Floor0(1470, 65) || !RSQAS_RollToy.Floor0(1470, 128)) return;
		for (int i = 0; i < room.toys.Size() && !lounge; i++) lounge = RSQAS_LoungeToy(room.toys[i]);
		if (!lounge) return;
		if (!begun) { ids[0] = -1; ids[1] = -1; }
		int from = RSQAS_LoungeToy.JUKE0 + 1;
		for (int s = 0; s < 2; s++)
		{
			let d = new("RSQAS_Dancer");
			let c = lounge.pal[from + s];
			if (c) { d.f = c; c.led = true; d.own = false; }
			else
			{
				if (!begun) ids[s] = Somebody();
				let p = RSQAS_Cast.Him(ids[s]);
				Vector2 pl = Place(s);
				if (p) d.f = RSQAS_BarFolk.Person(p, (pl.x, pl.y, 0), 0, RSQAS_BarFolk.ODD_NONE);
				d.own = true;
			}
			if (!d.f || !d.f.pup || !d.f.pup.mo) continue;
			let q = RSQAS_Cast.Him(d.f.id);
			d.sort1 = SortOf(q ? q.kind : "");
			d.home = Place(s); d.full = d.f.pup.mo.scale; d.half = -99; d.move1 = -1; d.armNow = 0;
			d.f.at = (d.home.x, d.home.y, 0); d.faces = Toward1(d.home, (JUKEX, JUKEY)); d.f.look = d.f.want = d.faces; d.f.nap = false; d.f.habit = RSQAS_BarFolk.ODD_NONE;
			// the pictures he walks with, and those with his arms up
			State w = d.f.pup.Of("See"); int n = 0;
			for (int i = 0; i < 16 && w && n < 4; i++) { if (w.Tics != 0 && RSQAS_Bend.Seen(w) && (n == 0 || d.feet[n - 1].Frame != w.Frame)) d.feet[n++] = w; w = w.NextState; }
			for (int i = max(1, n); i < 4; i++) d.feet[i] = n > 0 ? d.feet[i % n] : null;
			d.arms1[0] = RSQAS_Bend.Hands(d.f.pup, 0); d.arms1[1] = RSQAS_Bend.Hands(d.f.pup, 1);
			who[s] = d;
		}
		begun = true;
	}
	// one who has nowhere to be; not the widest: the way between the two stays free
	int Somebody()
	{
		let c = RSQAS_Cast.Tonight();
		if (!c) return -1;
		int id = -1;
		for (int k = 0; k < 12; k++) { id = c.Pick(RSQAS_Cast.JUKE, -1); if (id < 0 || (c.folk[id].kind != "Fatso" && c.folk[id].kind != "Arachnotron")) break; }
		if (id >= 0) c.folk[id].place = RSQAS_Cast.PLACES;          // busy: nobody else asks for him
		return id;
	}
	override void Wipe() { for (int s = 0; s < 2; s++) if (who[s] && who[s].own && who[s].f) who[s].f.Wipe(); who[0] = null; who[1] = null; Super.Wipe(); }
	static double Toward1(Vector2 a, Vector2 b) { return atan2(b.y - a.y, b.x - a.x); }

	override void Step(RSQAS_ToyHands h)
	{
		if (!lounge || !h.mo || (h.mo.pos.xy - (JUKEX, JUKEY)).Length() > 680 || (!who[0] && !who[1])) return;
		if (!radio) radio = RSQAS_Radio(EventHandler.Find("RSQAS_Radio"));
		let ear = RSQAS_Hears.Get();
		bool plays = !lounge.jukeShut && lounge.skipT <= 0 && ear && !ear.Silent() && (!radio || radio.vol > 0.02);
		goes = clamp(goes + (plays ? 0.06 : -0.09), 0.0, 1.0);
		still = plays ? 0 : still + 1;
		// how many beats into the song, which bar, and how lively
		int n = ear ? RSQAS_Beats.Find(ear.song) : -1, part = 0;
		double b;
		if (n >= 0)
		{
			double t = max(0.0, ear.Secs() - LATE1), a = RSQAS_Beats.From(n), z = RSQAS_Beats.Till(n);
			if (t >= z && z - a > 1) t = a + (t - a) % (z - a);
			b = (t - RSQAS_Beats.First(n)) * RSQAS_Beats.Rate(n) / 60.0;
			String p = RSQAS_Beats.Parts(n);
			int bar1 = clamp(int(floor(b / 4)), 0, max(0, int(p.Length()) - 1));
			part = p.Length() ? p.ByteAt(bar1) - 48 : 1;
		}
		else { sways += 1 / 35.0; b = sways * 1.4; }                // (somebody else's song: slowly, from one foot to the other)
		for (int s = 0; s < 2; s++) if (who[s] && who[s].f && who[s].f.pup && who[s].f.pup.mo) One(s, who[s], h, b, part, n >= 0);
	}
	void One(int s, RSQAS_Dancer d, RSQAS_ToyHands h, double b, int part, bool known)
	{
		let f = d.f;
		int bar1 = int(floor(b / 4));
		// THE MOVE: another every two bars, begun where the last one left him
		int m = known ? Moves1(d.sort1, part, (bar1 >> 1) + s) : int(MV_SWAY);
		if (part == 2 && known && who[1 - s] && ((bar1 >> 1) & 3) == 3) m = Moves1(who[0] ? who[0].sort1 : d.sort1, 2, 0);         // (and now and then both the same)
		int two = bar1 >> 1;
		double into = b - two * 8;                                  // beats into it, 0 to 8
		if (m != d.move1) { d.move1 = m; d.since = b; d.ox = d.dx; d.oup = d.up; d.otilt = d.tilt; d.oturn = d.turn; d.otall = d.tall; }
		Pose(d, m, into, s ? -1 : 1);
		double gone = abs(b - d.since), mix = gone < 0.5 ? RSQAS_Bend.Ease(gone * 2) : 1.0;
		d.dx = d.ox + (d.dx - d.ox) * mix; d.up = d.oup + (d.up - d.oup) * mix; d.tilt = d.otilt + Actor.DeltaAngle(d.otilt, d.tilt) * mix;
		d.turn = d.oturn + Actor.DeltaAngle(d.oturn, d.turn) * mix; d.tall = d.otall + (d.tall - d.otall) * mix;
		// WHERE HE LOOKS
		let o = who[1 - s];
		double to = Toward1(d.home, (JUKEX, JUKEY));
		if (o && goes > 0.5 && ((part == 2 && known) || (two & 1))) to = Toward1(d.home, o.home);
		d.faces += clamp(Actor.DeltaAngle(d.faces, to), -8.0, 8.0);
		// HIS PICTURE
		f.Struck(h);
		bool hit1 = f.doing == 3 && f.mood > 0;
		if (!hit1)
		{
			if (goes > 0.4)
			{
				int hf = int(floor(b * 2));
				if (d.armNow) { if (d.half != hf * 8 + d.armNow) { d.half = hf * 8 + d.armNow; Holds(f, d.arms1[d.armNow - 1]); } }
				else
				{
					int foot = m == MV_SWAY || m == MV_BOUNCE ? (hf >> 1) & 3 : hf & 3;
					if (d.half != foot - 9) { d.half = foot - 9; Holds(f, d.feet[foot]); }
				}
				f.mood = 20;
			}
			else                                                    // it has stopped. They stand and look at it; after a while one lifts his hands: well?
			{
				if (d.half != -99) { d.half = -99; f.Act(0, 0); }
				if (still > 50 && (still + s * 90) % 210 == 60) { Holds(f, d.arms1[0]); f.mood = 24; }
			}
		}
		else d.half = -98;
		double k = goes, tilt = Actor.DeltaAngle(0, d.tilt), up = d.up;
		if (m == MV_ROLL && abs(tilt) > 40) k = 1;                  // (he does not stop on his head)
		if (goes < 0.4 && still > 50 && (still + s * 40) % 140 < 36) up += 1.2 * abs(sin(((still + s * 40) % 140) * 20.0));      // a foot taps
		f.at = (d.home.x + d.dx * k, d.home.y, 0);
		f.rise = goes < 0.4 ? up - d.up * (1 - k) : up * k;
		f.look = f.want = d.faces + Actor.DeltaAngle(0, d.turn) * k;
		f.Step(h.mo, false);
		RSQAS_Bend.To(f.pup.mo, d.full, tilt * k, 1 - d.tall * k * 0.8, 1 + d.tall * k, d.sort1 == SO_FLOATS);
		if (f.wear)                                                 // his hat goes over with him
		{
			Vector2 e = h.mo.pos.xy - f.at.xy; double l = max(1.0, e.Length()), hi = f.tall * f.wearAt * (1 + d.tall * k), g1 = tilt * k;
			f.wear.bRollSprite = true; f.wear.roll = g1;
			f.wear.SetOrigin(f.pup.mo.pos + (e.x / l * 1.5 + e.y / l * hi * sin(g1), e.y / l * 1.5 - e.x / l * hi * sin(g1), hi * cos(g1)), true);
			f.wear.WorldOffset = f.pup.mo.WorldOffset;
		}
	}
	void Holds(RSQAS_BarFolk f, State st) { if (st && f.pup.Go(st)) { f.pup.left = 100000; f.doing = 2; f.mood = 20; } }

	// ---- THE MOVES. b: beats into the move, 0 to 8; side1: the two are each other's mirror
	void Pose(RSQAS_Dancer d, int m, double b, int side1)
	{
		int n = int(floor(b)); double u = b - n, land = cos(u * 360.0), e = RSQAS_Bend.Ease(u / 0.6);
		d.dx = d.up = d.tilt = d.turn = d.tall = 0; d.armNow = 0;
		switch (m)
		{
		case MV_SWAY:                                               // from one foot to the other
			d.dx = 3.5 * sin(b * 90.0); d.tilt = 6 * sin(b * 90.0); d.tall = -0.02 - 0.02 * land;
			break;
		case MV_STEP:                                               // aside, and together; back, and together
			d.dx = (n & 3) == 0 ? -7 + 14 * e : (n & 3) == 1 ? 7.0 : (n & 3) == 2 ? 7 - 14 * e : -7.0;
			d.up = (n & 1) ? 0 : 2.6 * sin(min(1, u / 0.6) * 180); d.tilt = (n & 1) ? 4 * sin(u * 180) * ((n & 2) ? 1 : -1) : 0; d.tall = (n & 1) ? -0.05 * sin(u * 180) : 0;
			break;
		case MV_BOUNCE:                                             // down on the beat
			d.up = 2.5 * (1 - land) * 0.5; d.tall = -0.07 * land; d.tilt = 3 * sin(b * 90.0);
			break;
		case MV_TWIST:
			d.turn = 38 * sin(b * 180.0); d.tilt = 5 * sin(b * 90.0); d.tall = -0.05 - 0.04 * land;
			break;
		case MV_TURN:                                               // right round in four beats, a quarter to each; and back the other way
			d.turn = (n < 4 ? 1 : -1) * 90 * ((n & 3) + e); d.up = 2.8 * sin(min(1, u / 0.6) * 180); d.tall = u > 0.6 ? -0.06 * sin((u - 0.6) * 450) : 0.03;
			if ((n & 3) == 3) d.armNow = 1;
			break;
		case MV_HOP:
			d.up = 8.5 * 4 * u * (1 - u); d.dx = (n & 1 ? 4.5 - 9 * e : -4.5 + 9 * e); d.tall = u < 0.16 ? -0.13 * (1 - u / 0.16) : u > 0.84 ? -0.13 * (u - 0.84) / 0.16 : 0.05; d.armNow = (n & 3) == 3 ? 1 : 0;
			break;
		case MV_ARMS:                                               // both hands, in the air, by turns
			d.armNow = (n & 1) ? 2 : 1; d.tilt = 7 * sin(b * 180.0 + 90); d.up = 1.8 * (1 - land) * 0.5; d.tall = -0.05 * land;
			break;
		case MV_STOMP:                                              // up on one leg, and down with all he has
			d.tilt = ((n >> 1) & 1 ? -1 : 1) * ((n & 1) ? 9 * (1 - RSQAS_Bend.Ease(u / 0.25)) : 9 * RSQAS_Bend.Ease(u));
			d.up = (n & 1) ? 4.5 * (1 - RSQAS_Bend.Ease(u / 0.2)) : 4.5 * RSQAS_Bend.Ease(u); d.tall = (n & 1) ? (u < 0.2 ? 0.04 : -0.14 * exp(-(u - 0.2) * 5) * cos((u - 0.2) * 400)) : 0.04 * u; d.armNow = (n & 1) ? 0 : 1;
			break;
		case MV_ROLL:                                               // two beats' breath, and over he goes
			if (n & 2) { double q = RSQAS_Bend.Ease((b - (n & ~1)) / 2.0); d.tilt = 360 * q * ((n & 4) ? -1 : 1); d.up = 7 * sin(q * 180); }
			else { d.up = -3 * sin((b - (n & ~1)) * 90); d.tall = -0.06 * sin((b - (n & ~1)) * 90); }
			break;
		case MV_GLIDE:                                              // away without lifting a foot, leaning against it
			d.dx = 9 * sin(b * 45.0); d.tilt = -8 * cos(b * 45.0) * min(1, b); d.tall = -0.04; d.turn = 25 * sin(b * 45.0);
			break;
		case MV_SHAKE:                                              // low, and all of him at once
			d.tilt = 5 * sin(u * 720.0); d.tall = -0.10 - 0.03 * land; d.dx = 1.5 * sin(u * 720.0 + 90) + 3 * sin(b * 90.0); d.armNow = (n & 2) ? 1 : 0;
			break;
		}
		d.dx *= side1; if (m != MV_TURN) d.turn *= side1;
		if (m != MV_ROLL) d.tilt *= side1;
	}
}
