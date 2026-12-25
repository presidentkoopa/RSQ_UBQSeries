// RSQ Companion: WHAT HE DOES WITH HIMSELF IN THE LOUNGE. Run on the rig: notes/TO_TEST.md.
//
// THE OWNER, 2026-12-24 17:58: "he will need some character, idle behavior, activity in the lounge after a period of time."
// In RSQ Arcade Systems' Break Room, when you have been there LG_AFTER, he wanders off and finds himself something to do, one thing after another:
//   THE JUKEBOX    he dances before it: the Twist, both arms going round, and, seldom, the chicken dance
//   THE BAR        he stands at a stool with a glass and drinks it (the glass is the bar's own, by name)
//   THE POOL TABLE, THE AIR HOCKEY   both hands on the edge, he watches the table
//   THE FLOOR      jumping jacks, squats, loosening up, boxing at nobody
//   A COUCH        he sits down on it a while, a foot on his knee
//   THE BATHROOM   he flexes at the mirror
//   A PET          he goes down on one knee to it and strokes it
//   THE LAVA LAMP  he stands and looks into it
//   YOU            he comes over: a wave, or his hand up for a high five
// WHO HE IS (people.zs) decides what he likes: LIKES below. Never the same thing twice running.
// USE ON HIM, or the order to come: he drops it and comes along. Told to stay he still wanders; he has been told to stay in the ROOM.
//
// RSQ ARCADE SYSTEMS IS NOT CHANGED. Its things are found by their class names; what it has not got, he does not do.
// THE WAY THERE. He has no pathfinding, and the room has walls: so the floor of it is felt out once, square by square, as he could walk it
// (RSQCO_Floor, FL_ASK squares a tic), and he goes by that. Only in the Break Room.
// THE FILM: Carnegie Mellon 13_09, 42_01, 13_29, 22_18, 15_05, 18_15, 79_08, 77_08 (tools/mocap/clips.txt, sheet_lounge_moves.png), and his flex and wave.
// Switch: Lounges About (rsqco_lounge). EVERY NUMBER AND EVERY LIKING HERE IS THIS LANE'S.

// ---- the floor of a room, as he can walk it
class RSQCO_Floor play
{
	const FL_CELL = 24.0;
	const FL_N = 160;               // squares a side: 1920 units each way from where he began
	const FL_ASK = 120;
	Array<int> ok;                  // 0 not asked, 1 he fits there, 2 not
	Array<double> fz;
	Array<int> todo; int head;      // the squares still to go on from
	Vector2 mid;
	bool done;
	int feelAt;                     // not felt before this tic (FloorPlan)
	Array<int> wayBack;             // a search's own: the square before, -1 none

	static RSQCO_Floor Begin(Actor a)
	{
		let f = new("RSQCO_Floor");
		f.mid = a.pos.xy;
		f.feelAt = level.maptime + 35;
		f.ok.Resize(FL_N * FL_N); f.fz.Resize(FL_N * FL_N);
		for (int i = 0; i < f.ok.Size(); i++) { f.ok[i] = 0; f.fz[i] = 0; }
		int c = (FL_N / 2) * FL_N + FL_N / 2;
		f.ok[c] = 1; f.fz[c] = a.floorz;
		f.todo.Push(c);
		return f;
	}
	Vector2 At(int c) { return mid + (double(c % FL_N) - FL_N / 2, double(c / FL_N) - FL_N / 2) * FL_CELL; }
	int Cell(Vector2 p)
	{
		int x = int(floor((p.x - mid.x) / FL_CELL + 0.5)) + FL_N / 2, y = int(floor((p.y - mid.y) / FL_CELL + 0.5)) + FL_N / 2;
		return (x < 1 || y < 1 || x >= FL_N - 1 || y >= FL_N - 1) ? -1 : y * FL_N + x;
	}
	int Nbr(int c, int k) { return k == 0 ? c + 1 : k == 1 ? c - 1 : k == 2 ? c + FL_N : c - FL_N; }

	// some more of it, asked with his own body
	void Feel(Actor a)
	{
		int asked = 0;
		while (asked < FL_ASK && head < todo.Size())
		{
			int c = todo[head++];
			int x = c % FL_N, y = c / FL_N;
			if (x < 1 || y < 1 || x >= FL_N - 1 || y >= FL_N - 1) continue;
			for (int k = 0; k < 4; k++)
			{
				int n = Nbr(c, k);
				if (ok[n] != 0) continue;
				asked++;
				Vector2 p = At(n);
				ok[n] = 2;
				Sector s = level.PointInSector(p);
				if (s == null) continue;
				double z = s.floorplane.ZatPoint(p);
				if (abs(z - fz[c]) > a.MaxStepHeight || s.ceilingplane.ZatPoint(p) - z < a.height || !level.IsPointInLevel((p, z + 1.0)) || !a.CheckPosition(p)) continue;
				ok[n] = 1; fz[n] = z;
				todo.Push(n);
			}
		}
		if (head >= todo.Size()) done = true;
	}

	// he did not get through: which squares of that way have something on them now
	void Again(Actor a, Array<int> way) { for (int i = 0; i < way.Size() && i < 200; i++) if (!a.CheckPosition(At(way[i]))) ok[way[i]] = 2; }
	bool Fits(Vector2 p) { int c = Cell(p); return c >= 0 && ok[c] == 1; }
	// all the way from a to b on squares he fits in
	bool Straight(Vector2 a, Vector2 b)
	{
		Vector2 d = b - a;
		int n = int(d.Length() / 10.0) + 1;
		for (int i = 1; i <= n && i < 200; i++) if (!Fits(a + d * (double(i) / n))) return false;
		return true;
	}
	// the squares from a to b, in order. False: no way
	bool Way(Vector2 a, Vector2 b, Array<int> steps)
	{
		steps.Clear();
		int from = Cell(a), to = Cell(b);
		if (from < 0 || to < 0 || ok[to] != 1) return false;
		wayBack.Resize(FL_N * FL_N);
		for (int i = 0; i < wayBack.Size(); i++) wayBack[i] = -1;
		Array<int> q;
		q.Push(to); wayBack[to] = to;                              // (from there to him, so the way back is the way there)
		for (int h = 0; h < q.Size(); h++)
		{
			int c = q[h];
			if (c == from) break;
			for (int k = 0; k < 4; k++)
			{
				int n = Nbr(c, k);
				if (n < 0 || n >= ok.Size() || wayBack[n] >= 0 || (ok[n] != 1 && n != from)) continue;
				wayBack[n] = c;
				q.Push(n);
			}
		}
		if (wayBack[from] < 0) return false;
		int c = from;
		for (int i = 0; i < 2000 && c != to; i++) { c = wayBack[c]; steps.Push(c); }
		return true;
	}
}

extend class RSQCO_Marine
{
	enum ELounge { LG_NONE, LG_WALK, LG_DO, LG_REST }
	enum ELgWhat { LGW_JUKE, LGW_BAR, LGW_POOL, LGW_HOCKEY, LGW_FLOOR, LGW_COUCH, LGW_MIRROR, LGW_PET, LGW_LAVA, LGW_YOU, LGW_COUNT }
	const LG_AFTER = 1050;          // thirty seconds in the room before he goes off by himself
	const LG_PACE = 3.4;            // he strolls

	int lgStep;                     // square by square until this tic
	int lgNow, lgWhat, lgLast, lgNext, lgTic, lgRun, lgEnd, lgAt, lgStuck, lgKeep, lgFilms;
	Array<int> lgWay;
	Vector2 lgTo;                   // where he stands for it
	Vector3 lgSee;                  // what he looks at there
	Actor lgGlass;
	double lgSeatYaw; Vector3 lgSeat, lgFront;
	int nLounge, nLgNoWay;
	transient CVar cvLounge;

	private bool LgOn() { if (cvLounge == null) cvLounge = CVar.FindCVar("rsqco_lounge"); return cvLounge == null || cvLounge.GetBool(); }
	bool Lounging() { return lgNow == LG_DO || lgNow == LG_REST || lgNow == LG_WALK; }

	// how much he cares for each thing, by who he is
	private double LgLikes(int w)
	{
		//                              juke bar pool hockey floor couch mirror pet lava you
		static const int HIM[] =      { 10,  10, 8,   6,     8,    9,    4,     6,  4,   7 };
		static const int ROOKIE[] =   { 8,   4,  8,   10,    5,    6,    8,     12, 9,   12 };
		static const int VETERAN[] =  { 3,   16, 10,  3,     4,    14,   1,     8,  4,   4 };
		static const int MANIAC[] =   { 16,  12, 4,   6,     18,   1,    12,    2,  1,   6 };
		static const int GUARDIAN[] = { 4,   6,  8,   3,     8,    8,    2,     10, 2,   16 };
		return person == PE_ROOKIE ? ROOKIE[w] : person == PE_VETERAN ? VETERAN[w] : person == PE_MANIAC ? MANIAC[w] : person == PE_GUARDIAN ? GUARDIAN[w] : HIM[w];
	}

	// one of that kind of thing, any one
	private Actor LgFind(String cls, double farthest = 100000.0)
	{
		class<Actor> cc = cls;
		if (cc == null) return null;
		let it = ThinkerIterator.Create(cc);
		Actor a, got = null;
		int n = 0;
		while ((a = Actor(it.Next())) != null && n < 256)
		{
			if (Distance2D(a) > farthest) continue;
			n++;
			if (random[RSQCO_Idle](1, n) == 1) got = a;
		}
		return got;
	}

	// a square to stand on, lo to hi from there, with nobody on it. side: only on that side of it (degrees), 999 any
	private bool LgStand(RSQCO_Floor f, Vector2 c, double lo, double hi, double side = 999.0)
	{
		int cx = f.Cell(c);
		if (cx < 0) return false;
		Array<int> all;
		int r = int(hi / RSQCO_Floor.FL_CELL) + 1;
		for (int y = -r; y <= r; y++) for (int x = -r; x <= r; x++)
		{
			int n = cx + y * RSQCO_Floor.FL_N + x;
			if (n < 0 || n >= f.ok.Size() || f.ok[n] != 1) continue;
			Vector2 d = f.At(n) - c;
			double far = d.Length();
			if (far < lo || far > hi) continue;
			if (side < 900.0 && abs(DeltaAngle(side, atan2(d.y, d.x))) > 50.0) continue;
			all.Push(n);
		}
		for (int k = 0; k < 5 && all.Size() > 0; k++)
		{
			int i = random[RSQCO_Idle](0, all.Size() - 1);
			Vector2 p = f.At(all[i]);
			if (RestFree((p, f.fz[all[i]]), 24.0)) { lgTo = p; return true; }
			all.Delete(i);
		}
		return false;
	}

	// is there such a thing to do now, and where. Sets lgTo and lgSee
	private bool LgPlace(RSQCO_Floor f, int w)
	{
		Actor a = null;
		switch (w)
		{
		case LGW_JUKE:   a = LgFind("RSQAS_PropJukebox"); return a != null && LgStand(f, a.pos.xy, 44.0, 120.0) && LgLook(a, 40.0);
		case LGW_BAR:    a = LgFind("RSQAS_PropStool"); return a != null && LgStand(f, a.pos.xy, 0.0, 34.0) && LgLook(a, 34.0) && LgBar(a);
		case LGW_POOL:   a = LgFind("RSQAS_PropPool"); return a != null && LgEdge(f, a);
		case LGW_HOCKEY: a = LgFind("RSQAS_PropHockey"); return a != null && LgEdge(f, a);
		case LGW_LAVA:   a = LgFind("RSQAS_PropLava"); return a != null && LgStand(f, a.pos.xy, 28.0, 60.0) && LgLook(a, 40.0);
		case LGW_MIRROR: a = LgFind("RSQAS_BathBasin"); return a != null && LgStand(f, a.pos.xy, 20.0, 48.0) && LgLook(a, 40.0);
		case LGW_PET:    a = LgFind("RSQAS_PetBody"); return a != null && LgStand(f, a.pos.xy, 22.0, 44.0) && LgLook(a, 6.0);
		case LGW_COUCH:  return mate == 0 && LgCouch(f);
		case LGW_YOU:    if (!LgStand(f, leader.pos.xy, 56.0, 84.0)) return false; lgSee = leader.pos + (0, 0, leader.height * 0.9); return true;
		case LGW_FLOOR:
			// a bare piece of floor, two squares of it round him
			for (int k = 0; k < 12; k++)
			{
				int c = f.todo[random[RSQCO_Idle](0, f.todo.Size() - 1)];
				Vector2 p = f.At(c);
				if ((p - pos.xy).Length() > 700.0 || abs(f.fz[c] - leader.floorz) > 4.0) continue;      // (not down in the pit the map stands in)
				bool bare = true;
				for (int i = 0; i < 8 && bare; i++) bare = f.Fits(p + (cos(i * 45.0), sin(i * 45.0)) * 44.0);
				if (!bare || !RestFree((p, f.fz[c]), 48.0)) continue;
				lgTo = p; lgSee = leader.pos + (0, 0, 38.0);
				return true;
			}
			return false;
		}
		return false;
	}
	private bool LgLook(Actor a, double up) { lgSee = (a.pos.xy, FloorAt(a.pos.xy) + up); return true; }
	// at the bar he faces over the stool, to the counter
	private bool LgBar(Actor stool)
	{
		Actor b = LgFind("RSQAS_PropBar");
		Vector2 d = stool.pos.xy - lgTo;
		if (b != null)
		{
			// the counter runs along its own side: straight across to it, not to its middle
			Vector2 u = (cos(b.angle), sin(b.angle)), v = (-u.y, u.x), r = b.pos.xy - lgTo;
			double a1 = r dot u, a2 = r dot v;
			d = abs(a1) < abs(a2) ? u * a1 : v * a2;
			if (d.Length() < 8.0) d = r;
		}
		if (d.Length() < 1.0) return false;
		d = d.Unit() * 60.0;
		lgSee = (lgTo + d, pos.z + 42.0);
		return true;
	}
	// up against a table: the nearest square to it
	private bool LgEdge(RSQCO_Floor f, Actor a)
	{
		double start = random[RSQCO_Idle](0, 7) * 45.0;
		for (int i = 0; i < 8; i++)
		{
			Vector2 u = (cos(start + i * 45.0), sin(start + i * 45.0));
			for (double r = 12.0; r < 90.0; r += 6.0)
			{
				Vector2 p = a.pos.xy + u * r;
				if (!f.Fits(p)) continue;
				if (!RestFree((p, FloorAt(p)), 24.0)) break;
				lgTo = p;
				return LgLook(a, 26.0);
			}
		}
		return false;
	}
	// a free seat on one of the couches, and the floor before it (couch.zs has the seats' measures)
	private bool LgCouch(RSQCO_Floor f)
	{
		Actor c = LgFind("RSQAS_PropCouch2");
		if (c == null || body == null || !body.captured) return false;
		double t = c.angle;
		Vector2 along = (cos(t), sin(t)), front = (-sin(t), cos(t));
		for (int s = 0; s < 3; s++)
		{
			Vector2 seat = c.pos.xy + along * (s == 0 ? 18.0 : s == 1 ? -18.0 : 0.0) + front * 2.0;
			if (!RestFree((seat, c.pos.z), 15.0)) continue;
			// the nearest floor to it, before it or to its side (straight before most of them stands a low table: launch next3)
			int cx = f.Cell(seat), got = -1;
			double near = 70.0;
			for (int i = -3; i <= 3 && cx >= 0; i++) for (int j = -3; j <= 3; j++)
			{
				int n = cx + i * RSQCO_Floor.FL_N + j;
				if (n < 0 || n >= f.ok.Size() || f.ok[n] != 1) continue;
				Vector2 q = f.At(n) - seat;
				double far = q.Length() - (q dot front) * 0.4;
				if ((q dot front) < -4.0 || far > near) continue;
				near = far; got = n;
			}
			if (got >= 0)
			{
				Vector2 p = f.At(got);
				lgTo = p; lgSeat = (seat, c.pos.z); lgFront = (front, 0); lgSeatYaw = t + 90.0;
				lgSee = (p + front * 200.0, c.pos.z + 34.0);
				return true;
			}
		}
		return false;
	}

	private void LgPick(RSQCO_Floor f)
	{
		int asked = 0;
		for (int n = 0; n < 4; n++)
		{
			double sum = 0;
			for (int w = 0; w < LGW_COUNT; w++) if ((asked & (1 << w)) == 0 && w != lgLast) sum += LgLikes(w);
			double r = frandom[RSQCO_Idle](0.0, sum);
			int got = -1;
			for (int w = 0; w < LGW_COUNT; w++)
			{
				if ((asked & (1 << w)) != 0 || w == lgLast) continue;
				got = w;
				r -= LgLikes(w);
				if (r <= 0) break;
			}
			if (got < 0) break;
			asked |= 1 << got;
			if (LgGo(f, got)) return;
		}
		lgNow = LG_REST; lgEnd = level.maptime + 105;
	}

	// off to that one, if there is one and a way to it
	bool LgGo(RSQCO_Floor f, int w)
	{
		static const String WHAT[] = { "the jukebox", "the bar", "the pool table", "the air hockey", "a bare piece of floor", "a couch", "the mirror", "a pet", "the lava lamp", "you" };
		if (!LgPlace(f, w)) return false;
		if (!f.Way(pos.xy, lgTo, lgWay)) { nLgNoWay++; return false; }
		lgWhat = w; lgLast = w;
		lgNow = LG_WALK; lgTic = level.maptime; lgAt = 0; lgStuck = 0; lgFilms = 0;
		nLounge++;
		Say(String.Format("LOUNGE off to %s, %d squares", WHAT[w], lgWay.Size()));
		return true;
	}

	private void LgGlassGone() { if (lgGlass != null) lgGlass.Destroy(); lgGlass = null; }

	void LgOver(String why)
	{
		SeatUp(why);                                            // (seats.zs)
		if (lgNow == LG_NONE) return;
		lgNow = LG_NONE;
		lgNext = level.maptime + LG_AFTER;
		LgGlassGone();
		if (body != null) { body.shotOn = false; if (!OnRest()) body.RestOver(); }
		if (staying) { post = pos; sent = false; }
		bool was = staying;
		if (!OnRest()) { Settle(); staying = was; }
		Say("LOUNGE over: " .. why);
	}

	// one thing begun at the place he has come to
	private void LgBegin()
	{
		lgNow = LG_DO; lgTic = level.maptime; lgKeep = lgTic;
		lgEnd = lgTic + random[RSQCO_Idle](900, 1900);
		body.RestOver();
		switch (lgWhat)
		{
		case LGW_JUKE: body.restClip = random[RSQCO_Idle](0, 1) == 0 ? "twist" : "groove"; break;
		case LGW_POOL: case LGW_HOCKEY:
			if (SeatInstead(lgWhat == LGW_POOL ? "pool" : "hockey")) return;      // (seats.zs: he plays)
			body.restClip = "lean";
			break;
		case LGW_BAR:
			{
				class<Actor> gc = String.Format("RSQAS_PropGlass%d", random[RSQCO_Idle](0, 12));
				if (gc != null) lgGlass = Spawn(gc, pos + (0, 0, 30.0), NO_REPLACE);
			}
			break;
		case LGW_COUCH:
			RestOn(lgSeat, lgFront, RS_SEATUP);
			rsTo = (lgTo, FloorAt(lgTo));
			rsClip = "standup"; rsT0 = 22.0; rsT1 = 60.0; rsYaw = lgSeatYaw; rsAsleep = false;
			SetOrigin(rsTo, false);
			body.DoMove("sitdown", lgSeatYaw, 1.1);
			rsNow = RS_DOWN;
			break;
		case LGW_YOU: lgEnd = lgTic + 175; break;
		case LGW_LAVA: lgEnd = lgTic + 700; break;
		}
	}

	// what he does there, one film after another
	private void LgFilm(double face)
	{
		if (body.shotOn) return;
		int since = level.maptime - lgKeep;
		switch (lgWhat)
		{
		case LGW_JUKE:
			if (since < 420) return;
			if (random[RSQCO_Idle](0, 5) == 0) { body.DoMove("chicken", face, 1.0); }
			else body.restClip = body.restClip == "twist" ? "groove" : "twist";
			break;
		case LGW_BAR:
			if (since < 330 + 60 * (lgFilms & 1) && lgFilms > 0) return;
			if (level.maptime - lgTic < 50) return;
			if (lgFilms == 3 && lgGlass != null) lgGlass.frame = 1;                  // (empty: bar.zs PropDrink's frame B)
			body.DoMove("drink", face, 1.0);
			break;
		case LGW_FLOOR:
			{
				static const String EX[] = { "loosen", "jacks", "squats", "spar" };
				int k = lgFilms == 0 ? 0 : (person == PE_MANIAC && random[RSQCO_Idle](0, 1) == 0) ? 3 : random[RSQCO_Idle](1, 3);
				if (since < 30 && lgFilms > 0) return;
				body.DoMove(EX[k], face, 1.0);
			}
			break;
		case LGW_MIRROR:
			if (since < 90 && lgFilms > 0) return;
			body.DoMove((lgFilms & 1) == 0 ? "flex" : "loosen", face, 1.0);
			break;
		case LGW_PET:
			if (since < 60 && lgFilms > 0) return;
			body.DoMove("pat", face, 1.0);
			break;
		case LGW_LAVA:
			if (since < 260) return;
			body.DoMove(lgFilms == 0 ? "watch" : "yawn", face, 1.0);
			break;
		case LGW_YOU:
			if (lgFilms > 0) return;
			if (mate == 0 && random[RSQCO_Idle](0, 1) == 0 && FiveBegin("he has come over")) { lgFilms++; return; }
			body.DoMove("wave", face, 1.0);
			break;
		default: return;
		}
		lgKeep = level.maptime; lgFilms++;
	}

	// the glass in his right hand
	private void LgGlassAt()
	{
		if (lgGlass == null) return;
		Actor h = body.part[RSQCO_Body.P_HAND_R];
		if (h == null) return;
		Vector3 p = h.pos + (cos(body.chestYaw) * 1.5, sin(body.chestYaw) * 1.5, -2.0);
		lgGlass.SetOrigin(p, true);
		lgGlass.angle = body.chestYaw;
		// (tipped toward his mouth as it comes near it)
		double up = clamp((h.pos.z - pos.z - 32.0) / 10.0, 0.0, 1.0);
		lgGlass.pitch = -50.0 * up;
	}

	// once a tic (marine.zs Think). True while he is about it
	bool LoungeTick()
	{
		int now = level.maptime;
		if (!InRoom() || !LgOn() || leader == null || hand == null || duelOn || against) { LgOver("not now"); return false; }
		let f = hand.FloorPlan(self);
		if (!f.done) LgOver("the floor is felt out again");      // (a loaded game: the plan is not in the save, and his way was squares of the old one)
		if (lgNow == LG_NONE)
		{
			if (lgNext == 0) lgNext = now + LG_AFTER + mate * 260;
			if (now < lgNext || !f.done || foe != null || now < hurtTic + 105 || !OnFloor() || body == null || !body.captured || body.shotOn || ackTics > 0 || fvOn) return false;
			LgPick(f);
			if (lgNow == LG_NONE) return false;
		}
		if (foe != null || now < hurtTic + 5 || body == null || heDown) { LgOver("something is up"); return false; }
		wantGesture = 0;
		vel.xy = (0, 0);
		double pace = 0;
		if (lgNow == LG_WALK)
		{
			// the farthest square ahead he can walk straight to
			Vector2 d = lgTo - pos.xy;
			if (now >= lgStep && (((now + born) & 3) == 0 || lgAt >= lgWay.Size()))
				for (int i = min(lgWay.Size() - 1, lgAt + 14); i > lgAt; i--) if (f.Straight(pos.xy, f.At(lgWay[i]))) { lgAt = i; break; }
			bool last = lgAt >= lgWay.Size() - 1;
			if (!last) { d = f.At(lgWay[lgAt]) - pos.xy; if (d.Length() < 14.0) lgAt++; }
			double far = d.Length();
			if ((pos.xy - lastPos.xy).Length() < 0.5) lgStuck++; else lgStuck = max(0, lgStuck - 1);
			if (last && (far < 5.0 || (far < 30.0 && lgStuck > 12))) LgBegin();      // (somebody has stepped there since: near enough)
			else if (lgStuck == 14 && lgWay.Size() > 0)
			{
				// caught on a corner of something: back to the nearest square of his way, and on from square to square a while
				int k = max(0, lgAt - 15); double near = 100000.0;
				for (int i = max(0, lgAt - 15); i <= min(lgAt, lgWay.Size() - 1); i++) { double q = (f.At(lgWay[i]) - pos.xy).Length(); if (q < near) { near = q; k = i; } }
				lgAt = k; lgStep = now + 105; lgStuck++;
			}
			else if (lgStuck > 90 || now - lgTic > 1400) { f.Again(self, lgWay); Say("LOUNGE no way there after all"); nLgNoWay++; lgNow = LG_REST; lgEnd = now + 70; }
			else { pace = last ? min(LG_PACE, far * 0.25 + 0.6) : LG_PACE; vel.xy = d / max(far, 0.1) * pace; wantYaw = atan2(d.y, d.x); wantGesture = 1; }
			if (lgNow == LG_WALK) { wantLook = pos + (cos(wantYaw) * 200.0, sin(wantYaw) * 200.0, 36.0); if (now % 260 < 70 && Distance2D(leader) < 300.0) wantLook = leader.pos + (0, 0, leader.height * 0.9); }
		}
		else if (lgNow == LG_DO)
		{
			if (lgWhat == LGW_COUCH)
			{
				// (couch.zs has him while he sits; he is back here on his feet)
				if (!OnRest()) { lgNow = LG_REST; lgEnd = now + 90; }
			}
			else
			{
				if (lgWhat == LGW_YOU) lgSee = leader.pos + (0, 0, leader.height * 0.9);
				Vector2 d = lgSee.xy - pos.xy;
				if (d.Length() > 1.0) wantYaw = atan2(d.y, d.x);
				wantLook = lgSee;
				if (now % 330 < 60 && Distance2D(leader) < 220.0) wantLook = leader.pos + (0, 0, leader.height * 0.9);
				if (abs(DeltaAngle(angle, wantYaw)) < 20.0) LgFilm(wantYaw);
				LgGlassAt();
				if (fvOn) FiveTick();
				if (now > lgEnd && !body.shotOn) { LgGlassGone(); body.RestOver(); lgNow = LG_REST; lgEnd = now + random[RSQCO_Idle](70, 260); }
			}
		}
		else if (now > lgEnd) LgPick(f);                          // (between two things he stands a moment)
		angle += clamp(DeltaAngle(angle, wantYaw), -10.0, 10.0);
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (pace > 0.5 && !walkingNow) SetStateLabel("See");
		else if (pace <= 0.5 && walkingNow) SetStateLabel("Spawn");
		holding = false; stalls = 0; bump = 0;
		markTic = now; markDist = 1000000.0; markPos = pos; markAt = at;
		return true;
	}

	// (couch.zs RestTick) sat down in the lounge, he has sat long enough
	bool LgSatEnough() { return lgNow == LG_DO && lgWhat == LGW_COUCH && level.maptime > lgEnd + 700; }
}
