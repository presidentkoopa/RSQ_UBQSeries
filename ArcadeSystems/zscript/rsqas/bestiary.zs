// RSQ_ArcadeSystems -- THE BESTIARY (owner 2026-12-23 00:36: "we had talked about some kind of posted besitary where you could keep tradk of what
// you've fought and how many times you've killed one or it's killed you"). It looks as his picture THE CARD BINDER does: an open binder on the west
// wall of the break room, a card for each monster over rays in its tier's colours. The words are his (01:05): "change KILLS to KILLED and change
// KILLED YOU to KILLED BY remove the word MET. entirely ... i'm not a fan of worst enemy i'd rather it say Big Bad".
//
//   RSQAS_Bestiary     counts, on every map: for each kind of monster in each tier, how many he has SEEN, how many he killed, how often it killed him
//   RSQAS_BestiaryToy  the binder: touch the right or the left edge and the page turns; touch a card and it comes forward
//
// The art is tools/arcade/bestiary_art.py's; the sizes below are its sizes.
//
// ---- ONE LINE OF THE RECORD. fam 0..17 is one of Doom's own (Vanilla(), and the name RQBN<fam>.png); 18 is anything else, by its class.
class RSQAS_BestRec play
{
	int fam, tier;              // tier 1 Common .. 13 White; 1 for a monster that has none
	bool ladder;                // it was one of RSQ Monsters' own bodies (RS_GreenImp), not the loaded mod's painted over
	String kind;                // its class, for fam 18
	String place;               // the map he first met it on
	int seen, kills, died;
}

// ---- THE COUNT. A static handler: it is in no savegame, so loading one neither takes a kill back nor counts it twice, and it goes on from map to
// map. It is kept in rsqas_beast0..7 (CVARINFO.txt), nosave cvars beside the ranking, no string over 960 letters.
// NET GAMES: what is looked at is the same on every machine (every player in turn, nothing written to the game, no random number); only the record,
// which no play code ever asks, is this machine's player's own.
class RSQAS_Bestiary : StaticEventHandler
{
	const FAMS = 18;
	const CARDS = 8;            // the cvars
	const LONGEST = 960;
	const MOST = 320;           // kinds kept; past that the one he has met least goes
	const SIGHT = 2400.0;
	Array<RSQAS_BestRec> recs;
	bool got, dirty;
	int openAt;                 // the page he left it open on

	Array<Actor> pool; Array<int> met;      // the living monsters not yet met by everyone, and which players have met each (a bit a player)
	int turn, lastTic;
	// THE HITS ON A MONSTER ALREADY MET (code read 2026-12-23, owner: fix it). Meet() looked for the monster in `pool` one by
	// one on every hit, and a monster met by everyone is no longer in it, so each later hit walked the whole list (thousands on
	// a big map) to find nothing. The last 32 monsters found NOT to be in the pool are remembered and answered at once. Nothing
	// that is remembered can come back into the pool but by the re-walk after a load, which empties this too.
	Actor notIn[32]; int notAt;
	Actor hitV, hitS, hitI; int hitTic;     // the last blow that killed: on whom, whose, with what
	Actor paid; int paidTic;
	Service roster; bool asked;
	Array<String> knownC; Array<int> knownF;

	static RSQAS_Bestiary Get() { return RSQAS_Bestiary(StaticEventHandler.Find("RSQAS_Bestiary")); }

	static String Vanilla(int i)
	{
		static const String WHO[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Spectre", "LostSoul", "Cacodemon", "PainElemental",
			"HellKnight", "BaronOfHell", "Revenant", "Fatso", "Arachnotron", "Archvile", "Cyberdemon", "SpiderMastermind", "WolfensteinSS" };
		return i >= 0 && i < FAMS ? WHO[i] : "";
	}

	// ---- WHAT IS IT. RSQ Monsters is asked by name (its RSQMN_RosterService; stats.zs TierOf does the same)
	Service Ask()
	{
		if (!asked)
		{
			asked = true;
			let it = ServiceIterator.Find("RSQMN_RosterService");
			Service v;
			while (v = it.Next()) if (v.GetClassName() == 'RSQMN_RosterService') { roster = v; break; }
		}
		return roster;
	}
	static int Own(String cn) { for (int i = 0; i < FAMS; i++) if (Vanilla(i) ~== cn) return i; return FAMS; }
	// one of Doom's own, or what a mod puts in its place
	static int Stands(class<Actor> c)
	{
		int f = Own(c.GetClassName());
		if (f < FAMS) return f;
		class<Actor> r = Actor.GetReplacee(c);
		return r && r != c ? Own(r.GetClassName()) : FAMS;
	}
	int FamilyOf(class<Actor> c)
	{
		String cn = c.GetClassName();
		for (int i = 0; i < knownC.Size(); i++) if (knownC[i] == cn) return knownF[i];
		int f = FAMS;
		class<Actor> body = c;
		if (Ask() && roster.GetInt("class.tier", cn) > 0)               // a tiered body: its family's Common one is a child of Doom's own
		{
			class<Actor> plain = roster.GetString("set.class", cn, 3, 1.0);
			if (plain) body = plain;
		}
		f = Stands(body);
		for (class<Actor> p = (class<Actor>)(body.GetParentClass()); f == FAMS && p; p = (class<Actor>)(p.GetParentClass()))
		{
			f = Stands(p);
			if (f == FAMS) continue;
			// a mod's own monster made out of one of Doom's: with a name of its own it is its own kind
			let mine = GetDefaultByType(body); let his = GetDefaultByType(p);
			if (mine.GetTag("") != his.GetTag("")) { f = FAMS; break; }
		}
		knownC.Push(cn); knownF.Push(f);
		return f;
	}
	// a monster that counts: a kill on the map's own tally, or a Lost Soul; no friend, no clone or helper with no kill value
	static bool Foe(Actor a)
	{
		if (!a || !a.bIsMonster || a.bFriendly || a.player) return false;
		if (a.bCountKill || a is "LostSoul") return true;
		class<Actor> c = a.GetClass();
		class<Actor> r = Actor.GetReplacee(c);
		return r && r != c && Own(r.GetClassName()) == 6;
	}

	RSQAS_BestRec Of(Actor a)
	{
		Fetch();
		class<Actor> c = a.GetClass();
		int f = FamilyOf(c);
		int t = Ask() ? clamp(roster.GetInt("tier", "", 0, 0, a), 1, 13) : 1;
		String cn = c.GetClassName();
		RSQAS_BestRec r;
		for (int i = 0; i < recs.Size() && !r; i++) if (recs[i].fam == f && recs[i].tier == t && (f < FAMS || recs[i].kind ~== cn)) r = recs[i];
		if (!r)
		{
			if (recs.Size() >= MOST) Forget();
			r = new("RSQAS_BestRec");
			r.fam = f; r.tier = t; r.kind = f < FAMS ? "" : cn;
			r.place = Plain(level.MapName);
			recs.Push(r);
		}
		r.ladder = Ask() && f < FAMS && roster.GetInt("class.tier", cn) > 0;
		dirty = true;
		return r;
	}
	static String Plain(String s)                       // a map's name as the record can hold it
	{
		s = s.MakeUpper();
		String o = "";
		for (int i = 0; i < int(s.Length()) && int(o.Length()) < 8; i++)
		{
			int c = s.ByteAt(i);
			if ((c >= 48 && c <= 57) || (c >= 65 && c <= 90) || c == 95) o = o .. s.Mid(i, 1);
		}
		return o == "" ? "?" : o;
	}
	void Forget()                                       // the one met least
	{
		int low = -1, least = 0;
		for (int i = 0; i < recs.Size(); i++)
		{
			int w = recs[i].seen + recs[i].kills * 2 + recs[i].died * 20;
			if (low < 0 || w < least) { low = i; least = w; }
		}
		if (low >= 0) recs.Delete(low);
	}

	// ---- THE KEEPING: "<family A-R, Z another><tier A-M, a-m a ladder body><seen>.<kills>.<killed him>.<map>[.<class>]", commas between
	void Fetch()
	{
		if (got) return;
		got = true;
		for (int n = 0; n < CARDS; n++)
		{
			let cv = CVar.FindCVar(String.Format("rsqas_beast%d", n));
			if (!cv) continue;
			Array<String> e;
			cv.GetString().Split(e, ",");
			for (int i = 0; i < e.Size(); i++)
			{
				if (e[i].Length() < 5) continue;
				int f = e[i].ByteAt(0) - 65, t = e[i].ByteAt(1) - 64;
				bool lad = t > 32;
				if (lad) t -= 32;
				if (f == 25) f = FAMS;
				Array<String> g;
				e[i].Mid(2).Split(g, ".");
				if (f < 0 || f > FAMS || t < 1 || t > 13 || g.Size() != (f == FAMS ? 5 : 4)) continue;
				let r = new("RSQAS_BestRec");
				r.fam = f; r.tier = t; r.ladder = lad;
				r.seen = max(1, g[0].ToInt(10)); r.kills = max(0, g[1].ToInt(10)); r.died = max(0, g[2].ToInt(10));
				r.place = g[3]; r.kind = f == FAMS ? g[4] : "";
				recs.Push(r);
			}
		}
	}
	void Keep()
	{
		if (!got || !dirty) return;
		dirty = false;
		Array<String> card;
		for (int again = 0; again < 40; again++)
		{
			card.Clear();
			String s = "";
			for (int i = 0; i < recs.Size(); i++)
			{
				let r = recs[i];
				String e = String.Format("%c%c%d.%d.%d.%s", r.fam < FAMS ? 65 + r.fam : 90, (r.ladder ? 96 : 64) + r.tier, r.seen, r.kills, r.died, r.place);
				if (r.fam == FAMS) e = e .. "." .. r.kind;
				if (int(s.Length() + e.Length()) + 1 > LONGEST) { card.Push(s); s = ""; }
				s = s .. (s == "" ? "" : ",") .. e;
			}
			card.Push(s);
			if (card.Size() <= CARDS) break;
			for (int i = 0; i < 8; i++) Forget();
		}
		for (int n = 0; n < CARDS; n++)
		{
			let cv = CVar.FindCVar(String.Format("rsqas_beast%d", n));
			if (cv) cv.SetString(n < card.Size() ? card[n] : "");
		}
	}
	// ---- THE RIBBONS, a bit each, strongest first (RQBR<bit>.png). His names (01:13): 'never beath = "Untouchable", punching bag = "Glass Joe" = Rival
	// can stay, Never Beaten = "Stomping On", maybe a few more, and we assume there can be more than one'. worst: the most any of them has killed him;
	// third: the third highest count of kills.
	//   0 BIG BAD      nothing has killed him more, and that 3 times or more
	//   1 UNTOUCHABLE  it has killed him twice or more, he has never killed it
	//   2 GLASS JOE    of the three he has killed most, 50 or more, and it him under 3 in 100 of that
	//   3 RIVAL        5 or more each way, and within a quarter of each other
	//   4 STOMPING ON  he has killed 25 or more, and it never him
	const RIBBONS = 5;
	static int Wears(RSQAS_BestRec r, int worst, int third)
	{
		int k = r.kills, d = r.died, w = 0;
		if (d >= 3 && d >= worst) w |= 1;
		if (d >= 2 && k == 0) w |= 2;
		if (k >= 50 && k >= third && d * 100 < k * 3) w |= 4;
		if (k >= 5 && d >= 5 && abs(k - d) * 4 <= max(k, d)) w |= 8;
		if (k >= 25 && d == 0) w |= 16;
		return w;
	}

	// ---- MEETING ONE: he has it in sight before him, or one has hurt the other. Each monster is met once.
	void Meet(int pn, Actor a, int at = -1)
	{
		if (pn < 0) return;
		if (at < 0)
		{
			if (a) { for (int k = 0; k < 32; k++) if (notIn[k] == a) return; }        // met before: no walk (notIn, above)
			for (int i = 0; i < pool.Size() && at < 0; i++) if (pool[i] == a) at = i;
			if (at < 0) { if (a) { notIn[notAt] = a; notAt = (notAt + 1) & 31; } return; }
		}
		if (met[at] & (1 << pn)) return;
		met[at] = met[at] | (1 << pn);
		if (pn == consoleplayer) { let r = Of(a); r.seen++; }
		for (int p = 0; p < MAXPLAYERS; p++) if (playeringame[p] && !(met[at] & (1 << p))) return;
		Drop(at);
	}
	void Drop(int i)
	{
		int e = pool.Size() - 1;
		if (i != e) { pool[i] = pool[e]; met[i] = met[e]; }
		pool.Delete(e); met.Delete(e);
	}
	override void WorldThingSpawned(WorldEvent e)
	{
		if (e.Thing && e.Thing.bIsMonster && e.Thing.health > 0 && Foe(e.Thing)) { pool.Push(e.Thing); met.Push(0); }
	}
	override void WorldTick()
	{
		int t = level.maptime;
		if (t > 1 && t != lastTic && t != lastTic + 1)      // a savegame, or a hub's map come back to: whoever is still asleep is yet to be met
		{
			pool.Clear(); met.Clear();
			for (int k = 0; k < 32; k++) notIn[k] = null;
			let it = ThinkerIterator.Create("Actor");
			Actor a;
			while (a = Actor(it.Next())) if (a.bIsMonster && a.health > 0 && !a.target && Foe(a)) { pool.Push(a); met.Push(0); }
		}
		lastTic = t;
		if (dirty && t % (35 * 12) == 0) Keep();
		// a few of them a tic
		int looks = 0;
		for (int n = min(24, pool.Size()); n > 0 && looks < 4 && pool.Size() > 0; n--)
		{
			if (--turn < 0 || turn >= pool.Size()) turn = pool.Size() - 1;
			let a = pool[turn];
			if (!a || a.health <= 0 || a.bFriendly) { Drop(turn); continue; }
			if (a.bDormant || a.bInvisible) continue;
			int left = pool.Size();
			for (int p = 0; p < MAXPLAYERS && pool.Size() == left; p++)
			{
				if (!playeringame[p] || (met[turn] & (1 << p))) continue;
				let mo = players[p].mo;
				if (!mo || mo.health <= 0 || mo.Distance2D(a) > SIGHT || abs(Actor.DeltaAngle(mo.angle, mo.AngleTo(a))) > 50) continue;
				looks++;
				if (mo.CheckSight(a)) Meet(p, a, turn);
			}
		}
	}
	override void WorldUnloaded(WorldEvent e) { Keep(); }

	// ---- WHO DID IT. His own hand, his shot or its puff, his sentry, a friend whose master he is: that player's number, else -1
	static int Whose(Actor a)
	{
		for (int g = 0; g < 8 && a; g++)
		{
			if (a.player) return a.PlayerNumber();
			if (a.bIsMonster)
			{
				if (!a.bFriendly) return -1;
				if (a.FriendPlayer > 0) return a.FriendPlayer - 1;
				a = a.master;
			}
			else if (!a.bMissile && a.master) a = a.master;
			else a = a.target ? a.target : a.master;
		}
		return -1;
	}
	// the monster behind a blow: itself, or whoever fired it
	static Actor Beast(Actor a)
	{
		for (int g = 0; g < 8 && a; g++)
		{
			if (a.player) return null;
			if (a.bIsMonster) return Foe(a) ? a : null;
			a = a.target ? a.target : a.master;
		}
		return null;
	}
	// (the engine calls this just before the death, with the health already taken off: Score/zscript/rsscore/melee.zs)
	override void WorldThingDamaged(WorldEvent e)
	{
		let v = e.Thing;
		if (!v) return;
		if (v.health <= 0) { hitV = v; hitS = e.DamageSource; hitI = e.Inflictor; hitTic = level.maptime; }
		if (v.player) { let b = Beast(e.DamageSource ? e.DamageSource : e.Inflictor); if (b) Meet(v.PlayerNumber(), b); }
		else if (v.bIsMonster && e.DamageSource && Foe(v)) Meet(Whose(e.DamageSource), v);
	}
	override void WorldThingDied(WorldEvent e)
	{
		let v = e.Thing;
		if (!v) return;
		bool knew = hitV == v && hitTic == level.maptime;
		Actor src = knew ? (hitS ? hitS : hitI) : v.target;
		if (v.player)
		{
			if (v.player.mo != v) return;                   // a voodoo doll
			let b = Beast(src ? src : e.Inflictor);
			if (!b) return;
			Meet(v.PlayerNumber(), b);
			if (v.PlayerNumber() != consoleplayer) return;
			let r = Of(b);
			r.died++; r.seen = max(1, r.seen);
			Keep();
			return;
		}
		if (!Foe(v)) return;
		if (v.Alternative && v.Alternative == paid && paidTic == level.maptime) return;       // a changed shape's death: its own body was counted
		int pn = Whose(src);
		if (pn < 0) return;
		paid = v; paidTic = level.maptime;
		Meet(pn, v);
		if (pn != consoleplayer) return;
		let r = Of(v);
		r.kills++; r.seen = max(1, r.seen);
	}

	// ---- ITS PICTURE: the first frame of its See, or of its Spawn, that shows something. look: the tier it is painted in, 0 as it is
	static State Shows(State s, int look)
	{
		for (int i = 0; i < 16 && s; i++)
		{
			TextureID x; bool fl;
			[x, fl] = RSQAS_Look.Of(s, look);
			int w = 0, h = 0;
			if (x.IsValid()) [w, h] = TexMan.GetSize(x);
			if (s.Tics != 0 && w > 4) return s;
			s = s.NextState;
		}
		return null;
	}
	static State Pose(class<Actor> c, int look)
	{
		if (!c) return null;
		let d = GetDefaultByType(c);
		State s = Shows(d.FindState("See"), look);
		return s ? s : Shows(d.FindState("Spawn"), look);
	}
	// the class to draw it from, and how it is painted
	State, int Stance(RSQAS_BestRec r)
	{
		State s;
		class<Actor> c;
		if (r.fam == FAMS) { c = r.kind; s = Pose(c, r.tier); return s, r.tier; }
		if (r.ladder && Ask()) { c = roster.GetString("set.class", Vanilla(r.fam), 3, double(r.tier)); s = Pose(c, 0); if (s) return s, 0; }
		c = Vanilla(r.fam);
		if (!c) return s, 0;
		s = Pose(Actor.GetReplacement(c), r.tier);
		if (!s) s = Pose(c, r.tier);
		return s, r.tier;
	}
	// a mod's own monster's name: what it calls itself, else its class, taken apart at the capitals
	static String Called(String cn)
	{
		class<Actor> c = cn;
		String s = "";
		if (c) { let d = GetDefaultByType(c); s = d.GetTag(""); }
		bool apart = s == "";
		if (apart) s = cn;
		String o = "";
		int was = 32;
		for (int i = 0; i < int(s.Length()) && int(o.Length()) < 20; i++)
		{
			int k = s.ByteAt(i);
			if (k == 28) { i++; continue; }                 // a colour code
			bool cap = k >= 65 && k <= 90, small = k >= 97 && k <= 122, num = k >= 48 && k <= 57;
			if (!cap && !small && !num) k = 32;
			if (k == 32) { if (was != 32) o = o .. " "; }
			else { if (apart && cap && was >= 97) o = o .. " "; o = o .. s.Mid(i, 1); }
			was = k;
		}
		return o.MakeUpper();
	}
}

// ---- A CARD ON THE WALL: its pieces, each at its place in the card's own pixels (208 by 376, from the top left), so that the whole can be moved
// and made larger
class RSQAS_BestCard play
{
	const PXW = 0.1008065;      // a pixel of it, across (150 / 744 / 2) and
	const PXH = 0.0840336;      // up (80 / 476 / 2) in map units
	RSQAS_BestRec rec;
	double cx, cz, ct, big;     // its middle on the page, how far out, how large
	Array<Actor> pc; Array<double> ax, ay, at, sx, sy;
	int beast;                  // which piece is the monster
	State cur; int look, rest;

	static RSQAS_BestCard Make(double x, double z, double t)
	{
		let c = new("RSQAS_BestCard");
		c.cx = x; c.cz = z; c.ct = t; c.big = 1; c.beast = -1;
		return c;
	}
	// a picture, its top left at a pixel
	Actor Add(TextureID x, double left, double top, double w, double h, double t, bool flip = false)
	{
		if (!x.IsValid()) return null;
		let g = Actor.Spawn("RSQAS_CardGlyph", (0, 0, 0), NO_REPLACE);
		if (!g) return null;
		g.picnum = x; g.bXFlip = flip;
		Vector2 o = TexMan.GetScaledOffset(x), z = TexMan.GetScaledSize(x);
		pc.Push(g); sx.Push(w); sy.Push(h); at.Push(t);
		ax.Push(left + (flip ? z.x - o.x : o.x) * w); ay.Push(top + o.y * h);
		return g;
	}
	Actor Art(String nm, double left, double top, double t) { return Add(TexMan.CheckForTexture("graphics/rsqas/bestiary/" .. nm .. ".png", TexMan.Type_Any), left, top, 1, 1, t); }
	void Letters(String s, String font, double left, double top, double k, double t)
	{
		for (int i = 0; i < int(s.Length()); i++)
		{
			int ch = s.ByteAt(i);
			if (ch > 32) Add(TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", font, ch), TexMan.Type_Any), left + i * 16 * k, top, k, k, t);
		}
	}
	// a line ending at `right`, made smaller when it is wider than `most`
	void Ends(String s, String font, double right, double top, double most, double t)
	{
		int n = s.Length();
		double k = min(1.0, most / (16.0 * max(1, n)));
		Letters(s, font, right - 16 * k * n, top + 8 - 8 * k, k, t);
	}
	void Draw(RSQAS_Bestiary b, RSQAS_BestRec r, int wears, bool every)      // every: all its ribbons, one over another; else the strongest
	{
		rec = r;
		bool known = r.seen > 0;
		int edge = !known ? 4 : r.kills >= 200 ? 3 : r.kills >= 50 ? 2 : r.kills >= 10 ? 1 : 0;       // gold, silver, bronze, plain
		Art(String.Format("RQBC%02d%d", r.tier - 1, edge), 0, 0, 0);
		[cur, look] = b.Stance(r);
		if (!known) look = 0;
		if (cur)
		{
			TextureID x; bool fl;
			[x, fl] = RSQAS_Look.Of(cur, look);
			Vector2 z = TexMan.GetScaledSize(x);
			double k = min(min(184 / max(1.0, z.x), 212 / max(1.0, z.y * 1.2)), 4.0);        // (Doom's pixels are taller than wide)
			let g = Add(x, 104 - z.x * k * 0.5, 254 - z.y * k * 1.2, k, k * 1.2, 0.35, fl);
			if (g)
			{
				beast = pc.Size() - 1;
				rest = clamp(cur.Tics, 4, 20);
				if (!known) { g.A_SetRenderStyle(0.99, STYLE_TranslucentStencil); g.SetShade(Color(255, 0, 0, 0)); }
			}
		}
		if (!known) return;
		if (r.fam < RSQAS_Bestiary.FAMS) Art(String.Format("RQBN%02d", r.fam), 0, 274, 0.6);
		else
		{
			String nm = RSQAS_Bestiary.Called(r.kind);
			int n = nm.Length();
			double k = min(1.0, 192.0 / (16.0 * max(1, n)));
			Letters(nm, "W", 104 - 8 * k * n, 290 - 8 * k, k, 0.6);
		}
		Ends(String.Format("%d", r.kills), "Y", 198, 318, 100, 0.6);
		Ends(String.Format("%d", r.died), "R", 198, 344, 46, 0.6);
		int n = 0;
		for (int i = 0; i < RSQAS_Bestiary.RIBBONS; i++) if (wears & (1 << i)) n++;
		if (!every) n = min(n, 1);
		for (int i = 0, j = 0; i < RSQAS_Bestiary.RIBBONS && j < n; i++)
			if (wears & (1 << i)) { Art(String.Format("RQBR%d", i), -20, -12 - 44 * (n - 1 - j), 0.9 + 0.1 * (n - 1 - j)); j++; }
	}
	// what more there is to say, under the card when it is held out
	void More()
	{
		Art("RQBPLATE", -48, 384, 0.1);
		Art(String.Format("RQBT%02d", rec.tier - 1), 0, 398, 0.6);
		Ends(String.Format("%d", rec.seen), "Y", 240, 422, 180, 0.6);
		Ends(rec.place, "Y", 240, 446, 128, 0.6);        // where he first saw it: a folded map on the plate stands for the words
	}
	void Place(RSQAS_Page page, bool glide)
	{
		for (int i = 0; i < pc.Size(); i++)
		{
			if (!pc[i]) continue;
			pc[i].angle = page.facing;
			pc[i].scale = (sx[i] * PXW * big, sy[i] * PXH * big);
			pc[i].SetOrigin(page.At(cx + (ax[i] - 104) * PXW * big, cz - (ay[i] - 188) * PXH * big, ct + at[i] * big), glide);
		}
	}
	void Walk()                                         // held out, it moves its feet
	{
		if (beast < 0 || !cur || !pc[beast] || --rest > 0) return;
		State s = RSQAS_Bestiary.Shows(cur.NextState, look);
		if (!s || s == cur) { rest = 35; return; }
		cur = s;
		TextureID x; bool fl;
		[x, fl] = RSQAS_Look.Of(cur, look);
		pc[beast].picnum = x; pc[beast].bXFlip = fl;
		rest = cur.Tics < 0 ? 35 : clamp(cur.Tics, 4, 20);
	}
	void Hide(bool h) { for (int i = 0; i < pc.Size(); i++) if (pc[i]) pc[i].bInvisible = h; }
	void Wipe() { for (int i = 0; i < pc.Size(); i++) if (pc[i]) pc[i].Destroy(); pc.Clear(); }
}

// ---- THE BINDER. 150 wide and 80 high, its middle 52 up, on the west wall behind the hockey table (it hung at y 44, where the route's posters are now, 2026-12-23). Only the open page is there: about ten pieces a card. The cards he has
// met come first, weakest kind to toughest, each kind by its tiers; after them the ones he has not, dark.
class RSQAS_BestiaryToy : RSQAS_Toy
{
	const WALLX = -446.0; const MIDY = -150.0; const TOPZ = 92.0; const HALFW = 75.0;
	const PIXW = 0.2016129; const PIXH = 0.1680672;       // a pixel of the binder: 150 / 744, 80 / 476
	const FULL = 12;
	const NEARBY = 5.0;
	const OUTX = 0.0; const OUTZ = 58.0; const OUTT = 16.0; const OUTBIG = 1.7;      // where a card held out stands, and how large
	Array<RSQAS_BestRec> slot;
	Array<RSQAS_BestCard> card;
	RSQAS_BestCard foot, held;
	int most, third;            // for the ribbons: the most any has killed him, and the third highest count of kills
	int spread, dealt, from, heldAt, cool, going;       // going: 1 coming out, -1 going back, 0 still
	double way;                 // 0 on the page .. 1 held out
	bool on[2];

	static double CardX(int i) { static const int PX[] = { 32, 146, 260, 390, 504, 618 }; return -HALFW + (PX[i % 6] + 52) * PIXW; }
	static double CardZ(int i) { return TOPZ - ((i / 6 ? 242 : 26) + 94) * PIXH; }

	override void Lay()
	{
		Write((WALLX, MIDY, 0), 0);
		Hang("RQBFRAME", -HALFW, TOPZ, 0, 744, 476);
		Hang("RQBHEAD", -HALFW - 28 * PIXW, TOPZ + 78 * PIXH, 0, 800, 72);
		Hang("RQBFOOT", -HALFW - 28 * PIXW, 12 - 6 * PIXH, 0, 800, 38);
		Hang("RQBTABL", -HALFW - 32 * PIXW, TOPZ - 194 * PIXH, 0, 32, 88);
		Hang("RQBTABR", HALFW, TOPZ - 194 * PIXH, 0, 32, 88);
		card.Clear(); slot.Clear(); foot = held = null; going = 0; way = 0; cool = 0; on[0] = on[1] = true;
		let b = RSQAS_Bestiary.Get();
		if (!b) return;
		b.Fetch(); b.Keep();
		Collect(b);
		Open(b.openAt, 0);
	}
	void Hang(String nm, double x, double z, double t, double w, double h) { let g = page.Flat("graphics/rsqas/bestiary/" .. nm .. ".png", x, z, t, w * PIXW, h * PIXH); if (g) all.Push(g); }

	// every card there is: those he has met, in order; then every kind and tier that this game has and he has not met
	void Collect(RSQAS_Bestiary b)
	{
		slot.Clear();
		int n = 0;
		bool have[234];                                 // 18 kinds, 13 tiers
		for (int i = 0; i < 234; i++) have[i] = false;
		for (int i = 0; i < b.recs.Size(); i++)
		{
			let r = b.recs[i];
			State s; int lk; [s, lk] = b.Stance(r);
			if (!s) continue;                           // of a mod that is not loaded now: kept, not shown
			int k = r.fam * 16 + r.tier, w = slot.Size();
			while (w > 0 && slot[w - 1].fam * 16 + slot[w - 1].tier > k) w--;
			slot.Insert(w, r);
			if (r.fam < RSQAS_Bestiary.FAMS) have[r.fam * 13 + r.tier - 1] = true;
		}
		n = slot.Size();
		int tiers = b.Ask() ? 13 : 1;
		for (int t = 1; t <= tiers; t++)
			for (int f = 0; f < RSQAS_Bestiary.FAMS - 1; f++)       // (the SS has a card once he has met one)
			{
				if (have[f * 13 + t - 1]) continue;
				let r = new("RSQAS_BestRec");
				r.fam = f; r.tier = t;
				State s; int lk; [s, lk] = b.Stance(r);
				if (s) slot.Push(r);
			}
		if (foot) foot.Wipe();
		foot = RSQAS_BestCard.Make(0, 12 - 26 * PIXH, 0.6);
		String s = String.Format("%d OF %d", n, slot.Size());
		foot.Letters(s, "W", 104 - int(s.Length()) * 24, 188 - 24, 3, 0);
		foot.Place(page, false);
	}
	int Spreads() { return max(1, (slot.Size() + FULL - 1) / FULL); }
	void Open(int n, int side)                          // side: the edge the cards are dealt from, 1 the right, -1 the left
	{
		Clean();
		spread = (n % Spreads() + Spreads()) % Spreads();
		let b = RSQAS_Bestiary.Get();
		if (b) b.openAt = spread;
		for (int i = 0; i < FULL; i++) card.Push(null);
		dealt = 0; from = side;
		Rank();
	}
	void Rank()                                         // (each time a page opens: the counts can go on in this very room)
	{
		int one = 0, two = 0;
		most = third = 0;
		for (int i = 0; i < slot.Size(); i++)
		{
			int k = slot[i].kills;
			most = max(most, slot[i].died);
			if (k > one) { third = two; two = one; one = k; }
			else if (k > two) { third = two; two = k; }
			else if (k > third) third = k;
		}
	}
	void Clean()
	{
		for (int i = 0; i < card.Size(); i++) if (card[i]) card[i].Wipe();
		card.Clear();
		if (held) held.Wipe();
		held = null; going = 0; way = 0;
	}
	void Deal(RSQAS_Bestiary b)                         // a column a tic
	{
		int col = from > 0 ? 5 - dealt : dealt;
		dealt++;
		for (int row = 0; row < 2; row++)
		{
			int i = row * 6 + col, k = spread * FULL + i;
			if (k >= slot.Size()) continue;
			let c = RSQAS_BestCard.Make(CardX(i), CardZ(i), 0.5 + (i % 2) * 0.15);        // (two ribbons side by side overlap: never in one plane)
			c.Draw(b, slot[k], RSQAS_Bestiary.Wears(slot[k], most, third), false);
			c.Place(page, false);
			card[i] = c;
		}
	}

	// what is at this place on the wall: 0..11 a card, 12 the left edge, 13 the right, 14 the card held out, -1 nothing; and the nearest point of it
	int, Vector3 Under(double x, double z)
	{
		int best = -1; double near = 7.0, bx = 0, bz = 0;
		for (int i = 0; i < 15; i++)
		{
			double x0, x1, z0, z1;
			if (held && i != 14) continue;
			if (i == 14)
			{
				if (!held) continue;
				x0 = -HALFW; x1 = HALFW; z0 = 12; z1 = TOPZ;       // anywhere on the binder puts it back
			}
			else if (i >= 12) { x0 = i == 12 ? -HALFW - 6.5 : HALFW - 6; x1 = x0 + 12.5; z0 = 12; z1 = TOPZ; }
			else
			{
				if (!card[i]) continue;
				x0 = CardX(i) - 10.5; x1 = x0 + 21; z0 = CardZ(i) - 15.8; z1 = z0 + 31.6;
				if (i < 6) z0 -= 2.3;                                   // (the upper row is a reach: its foot counts)
			}
			double px = clamp(x, x0, x1), pz = clamp(z, z0, z1), d = sqrt((px - x) * (px - x) + (pz - z) * (pz - z));
			if (d < near) { near = d; best = i; bx = px; bz = pz; }
		}
		return best, page.At(bx, bz, held ? OUTT * way : 1);
	}
	// where this hand (without a headset: his look) points on the wall
	bool, double, double Points(RSQAS_ToyHands h, int i)
	{
		Vector3 e = h.vr ? h.palm[i] : (h.mo.pos.xy, h.mo.player.viewz);
		if (h.way[i].x > -0.2) return false, 0.0, 0.0;
		double far = (WALLX - e.x) / h.way[i].x;
		if (far < 0 || far > 72) return false, 0.0, 0.0;
		return true, e.y + h.way[i].y * far - MIDY, e.z + h.way[i].z * far;
	}
	void Act(RSQAS_Bestiary b, int id)
	{
		if (cool > 0) return;
		cool = 8;
		if (id == 14) { if (going == 0) { going = -1; Say("rsqas/boardtouch"); } return; }
		if (id >= 12)
		{
			if (Spreads() < 2) return;
			Say("rsqas/boarddeal");
			Open(spread + (id == 13 ? 1 : -1), id == 13 ? 1 : -1);
			return;
		}
		if (!card[id] || card[id].rec.seen < 1) return;
		Say("rsqas/boardtouch");
		held = RSQAS_BestCard.Make(CardX(id), CardZ(id), 0.8);
		held.Draw(b, card[id].rec, RSQAS_Bestiary.Wears(card[id].rec, most, third), true);
		held.More();
		held.Place(page, false);
		card[id].Hide(true);
		heldAt = id; going = 1; way = 0;
	}
	override void Step(RSQAS_ToyHands h)
	{
		let b = RSQAS_Bestiary.Get();
		if (!b || !page) return;
		if (dealt < 6 && card.Size() == FULL) { Deal(b); return; }
		if (cool > 0) cool--;
		if (held)
		{
			if (going)
			{
				way = clamp(way + going * 0.125, 0.0, 1.0);
				double s = way * way * (3 - 2 * way);
				held.cx = CardX(heldAt) + (OUTX - CardX(heldAt)) * s; held.cz = CardZ(heldAt) + (OUTZ - CardZ(heldAt)) * s;
				held.ct = 0.8 + (OUTT - 0.8) * s; held.big = 1 + (OUTBIG - 1) * s;
				held.Place(page, true);
				if (way >= 1) going = 0;
				else if (way <= 0) { held.Wipe(); held = null; going = 0; if (card[heldAt]) card[heldAt].Hide(false); }
			}
			else held.Walk();
		}
		if (h.mo.pos.x > WALLX + 110 || abs(h.mo.pos.y - MIDY) > 130) { on[0] = on[1] = false; return; }
		for (int i = 0; i < 2; i++)
		{
			if (!h.good[i]) continue;
			int id; Vector3 at;
			bool now = false;
			if (h.vr)
			{
				[id, at] = Under(h.palm[i].y - MIDY, h.palm[i].z);
				// (one held out has come out past the hand that touched it: that hand is on it until it is well away, and does not put it back)
				now = id >= 0 && (held ? h.palm[i].x - WALLX < OUTT + 6 : h.Off(i, at) < NEARBY);
			}
			// (its own note of which hand is on what, not Touched()'s: every one of its numbers may be another toy's)
			bool fresh = now && !on[i];
			on[i] = now;
			if (fresh) { Act(b, id); return; }
			if (now) continue;
			// from where he stands: point at it and take hold (without a headset: look at it, use)
			bool to; double x, z;
			[to, x, z] = Points(h, i);
			if (!to) continue;
			[id, at] = Under(x, z);
			if (id < 0) continue;
			h.Want(i);
			if (h.press[i]) { Act(b, id); return; }
		}
	}
	override void Wipe() { Clean(); if (foot) foot.Wipe(); foot = null; Super.Wipe(); }
}
