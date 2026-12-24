// RSQ_ArcadeSystems -- WHO IS HERE TONIGHT (owner 2026-12-23 01:52: "we will need a way to randomize the crowd, the fights the bartender the pool players, the air
// hockey players. maybe out of a set combination or something. liek the abrtender is always one of three imps becasue they rotate shifts, there's always one same
// monster at the bar with a drinking problem, different crowd by the jukebox... again, have fun dude").
//
// Thirty-two PEOPLE, not kinds: each a monster of one color and build, with his own habit, drink, favorite place and side to bet on. They remember a little of him, and
// he may come to know them. An evening is one of a dozen NIGHTS: who comes together, and where they are. Who is left fills the empty places.
// Nobody in here has a name that is shown; an id is for the other toys and the log.
//
// THE OTHER TOYS ASK (all of it play scope, any time after the map has begun; it is made on the first question):
//   RSQAS_Cast.Who(place, n)      the nth person at a place, null when there is none. HOCKEY and POOL have 0 and 1 for certain, RING has 0 (red) and 1 (blue),
//                                 KEEPER has 0 (behind the bar) and 1 (the next shift), and DRUNK has 0.
//   RSQAS_Cast.Count(place)
//   RSQAS_Cast.Next(place, id)    at HOCKEY or POOL: that person goes, and the one who takes his place is the answer (the other game's last loser, if he is free)
//   RSQAS_Cast.NextFight()        another pair for the RING; Who(RING, 0 and 1) after it. Ask again until the pair suits
//   RSQAS_Cast.Result(id, what)   what became of him: EWhat. Kept from visit to visit
//   RSQAS_Cast.Mood(id)           -1 he has something against the player, 1 he knows and likes him, 0
//   RSQAS_Cast.Fan(n, out tier)   the nth face in the stands: its class, and its tier
//   RSQAS_Cast.Evening()          which evening it is: ENight
// A person: id, kind (a class name that has pictures in this game), tier 1 Common .. 13 White, wide and high (his build, 1 as the monster is), habit (EHabit),
// drink 0..12 (which glass), side 0 red 1 blue, and tonight: hat, bandage, brag.
//
// It is an ordinary event handler, so a saved room has its own people saved in it. What they remember is in the cvar rsqas_cast, beside the ranking.
class RSQAS_Person play
{
	int id, tier, habit, drink, side, likes;
	String kind;
	double wide, high;
	bool hat, bandage, brag;                    // tonight
	int place;                                  // EPlace, -1 not here
	const SIGNS = 10;                           // (RSQAS_Cast.MEMS)
	int mem[SIGNS];                             // by EWhat, 0..61
}

class RSQAS_Cast : EventHandler
{
	enum EPlace { BAR, BOOTH, COUCH, TABLEGAME, POOL, HOCKEY, WINDOW, JUKE, POOLWALL, COUCH2, GUARD, RING, KEEPER, DRUNK, PLACES }
	// the first nine are bar.zs's RSQAS_BarFolk EOdd, number for number
	enum EHabit { H_STARE, H_SLEEP, H_HICCUP, H_SPIN, H_FEED, H_CAR, H_SLIDE, H_BOWL, H_NONE, H_DRUNK, H_BRAG, H_GUITAR }
	enum EWhat { SEEN, HOCKEY_WON, HOCKEY_LOST, POOL_WON, POOL_LOST, FIGHT_WON, FIGHT_LOST, HIT_HIM, STOLE, THREW, MEMS }          // WON: he did, the monster
	enum ENight { AFTER_WORK, MANCUBI, CACOS, DANCERS, BARON, ALONE, BIRTHDAY, RIVALS, EMPTY, DOGS, OLD_ONES, SOUL_LEAGUE, NIGHTS }
	const PEOPLE = 32;
	const THE_DRUNK = 3;                        // 0 1 2 are the three imps behind the bar
	const CARD = "rsqas_cast"; const CARDVER = 1;

	Array<RSQAS_Person> folk;
	const MOST = 4;
	int sits[PLACES * MOST], many[PLACES];      // ids, by place, and how many there are
	bool made, shift;                           // shift: the next one comes on during this visit
	int night, visits, wasNight, wasUp, wasDown, lostGame;     // who won and lost in the ring last, and who lost a game last

	// ---- THE PEOPLE
	static void About(int i, out String kind, out int tier, out int habit, out int likes)
	{
		static const String K[] = {
			"DoomImp", "DoomImp", "DoomImp",                                          // 0 1 2 the bartenders: the quick one, the fat one, the tall one
			"ShotgunGuy",                                                             // 3 the drunk
			"ZombieMan", "ZombieMan", "ZombieMan", "ShotgunGuy",                      // 4 5 6 7
			"ChaingunGuy", "ChaingunGuy", "DoomImp", "DoomImp",                       // 8 9 10 11
			"Demon", "Demon", "Demon",                                                // 12 13 14
			"Cacodemon", "Cacodemon", "Cacodemon", "PainElemental", "LostSoul",       // 15 16 17 18 19
			"HellKnight", "HellKnight", "BaronOfHell", "BaronOfHell",                 // 20 21 22 23
			"Revenant", "Revenant", "Revenant", "Fatso", "Fatso", "Fatso",            // 24 25 26 27 28 29
			"Archvile", "Arachnotron" };                                              // 30 31
		static const int T[] = { 2, 7, 5, 6,   1, 3, 9, 2,   8, 4, 4, 10,   2, 4, 8,   3, 11, 7, 5, 4,   5, 9, 10, 6,   3, 9, 4, 7, 2, 6,   13, 5 };
		// (EHabit, and EPlace, by number)
		static const int H[] = { 8, 8, 8, 9,   5, 2, 1, 6,   10, 4, 0, 3,   1, 6, 0,
			8, 0, 2, 8, 7,   8, 1, 0, 1,   11, 1, 3, 2, 1, 8,   0, 8 };
		static const int L[] = { 12, 12, 12, 13,   0, 0, 2, 4,   5, 0, 4, 7,   2, 0, 6,
			7, 6, 7, 1, 0,   4, 3, 1, 1,   7, 9, 7, 1, 1, 2,   1, 6 };
		i = clamp(i, 0, PEOPLE - 1);
		kind = K[i]; tier = T[i]; habit = H[i]; likes = L[i];
	}
	static double Wide(int i)
	{
		static const double W[] = { 0.90, 1.26, 0.92, 1.10,   1.0, 0.94, 0.96, 1.05,   1.0, 1.08, 0.96, 1.0,   1.0, 0.92, 1.06,   1.0, 1.06, 0.88, 0.92, 1.0,   1.0, 0.95, 1.04, 0.96,   1.0, 0.94, 1.04, 1.0, 0.92, 1.08,   1.0, 0.80 };
		return W[clamp(i, 0, PEOPLE - 1)];
	}
	static double High(int i)
	{
		static const double T[] = { 0.90, 0.94, 1.16, 1.0,    1.0, 1.05, 0.94, 0.96,   1.02, 0.98, 1.04, 1.0,   1.0, 0.94, 1.0,    1.0, 1.0, 0.92, 0.92, 1.0,   1.03, 0.95, 1.05, 0.95,   1.05, 0.93, 1.0, 1.0, 0.95, 0.96,   1.0, 0.80 };
		return T[clamp(i, 0, PEOPLE - 1)];
	}
	// THE NIGHTS: how likely (in tens), and who sits where. A letter is a place (Letter), the numbers after it are people
	static int Weight(int n) { static const int W[] = { 14, 9, 9, 10, 8, 6, 7, 10, 5, 9, 8, 8 }; return W[clamp(n, 0, NIGHTS - 1)]; }
	static String Table(int n)
	{
		static const String WHOSE[] = {
			"b4,7;p5,8;j9;t6,11",               // zombies after work, all over the place
			"s27,28;d29;b13",                   // the mancubus table
			"j15,16,17;s18;w14",                // caco night: they float by the jukebox
			"j24,26,25,11",                     // the revenant dance crew
			"s22;g10,11;p20,7",                 // a baron, and his two guards, who would rather not
			"s30;c6;d25",                       // an archvile by himself. The others keep well away
			"j10,4,12,9;b5,13;s17",             // somebody's birthday: 10 has the paper hat
			"p8,20;h11,9;j7",                   // two who play each other at everything, all night
			"d6",                               // an empty Tuesday
			"c12;b13;w14;j7,5",                 // the dogs are in
			"s23;d25;t6,21;c12",                // the old ones
			"b19;p24,26;h8,7;w16" };            // the lost soul bowling league
		return WHOSE[clamp(n, 0, NIGHTS - 1)];
	}
	static int Letter(int ch)
	{
		String all1 = "bsctphwjldg";
		return all1.IndexOf(String.Format("%c", ch));
	}
	// may he be there at all? (a stool holds only so much; a game wants hands)
	static bool Fits(int i, int place)
	{
		String k; int t, h, l; About(i, k, t, h, l);
		bool floats = k == "Cacodemon" || k == "PainElemental" || k == "LostSoul", huge = k == "Fatso" || k == "Arachnotron", big = huge || k == "BaronOfHell" || k == "Archvile";
		switch (place)
		{
		case BAR: return !big && (!floats || k == "LostSoul");
		case BOOTH: case COUCH2: return k != "Arachnotron" && k != "LostSoul";
		case COUCH: return k != "Arachnotron" && !floats;
		case POOL: case HOCKEY: case TABLEGAME: return !floats && !huge && k != "Demon";
		case RING: return k != "Archvile" && k != "LostSoul" && k != "PainElemental" && t <= 11;
		case GUARD: case POOLWALL: return !huge && !floats;
		}
		return k != "LostSoul";
	}
	// what this game has pictures of (Doom 1 has not all of them)
	static String Drawn(String k)
	{
		if (RSQAS_Game.Which()) return k;                       // (another game's own sits in for him: games.zs)
		for (int again = 0; again < 3; again++)
		{
			class<Actor> c = k;
			if (c)
			{
				class<Actor> r = Actor.GetReplacement(c);
				for (int n = 0; n < 2; n++)
				{
					State s = GetDefaultByType(n ? c : r).SpawnState;
					for (int q = 0; q < 4 && s; q++)
					{
						TextureID x = RSQAS_Pic.Of(s, 0);
						int w = 0, h = 0;
						if (x.IsValid()) [w, h] = TexMan.GetSize(x);
						if (w > 4) return k;
						s = s.NextState;
					}
				}
			}
			k = k == "ChaingunGuy" ? "ShotgunGuy" : k == "HellKnight" || k == "Fatso" || k == "Archvile" ? "BaronOfHell" : k == "PainElemental" ? "Cacodemon" : k == "Arachnotron" ? "Demon" : "DoomImp";
		}
		return "DoomImp";
	}

	// ---- THE QUESTIONS
	static RSQAS_Cast Tonight()
	{
		let c = RSQAS_Cast(EventHandler.Find("RSQAS_Cast"));
		if (c && !c.made) c.Make();
		return c;
	}
	static RSQAS_Person Who(int place, int n)
	{
		let c = Tonight();
		if (!c || place < 0 || place >= PLACES || n < 0 || n >= c.many[place]) return null;
		return c.folk[c.sits[place * MOST + n]];
	}
	static RSQAS_Person Him(int id) { let c = Tonight(); return c && id >= 0 && id < c.folk.Size() ? c.folk[id] : null; }
	static int Count(int place) { let c = Tonight(); return c && place >= 0 && place < PLACES ? c.many[place] : 0; }
	static int Evening() { let c = Tonight(); return c ? c.night : int(EMPTY); }
	static int Mood(int id)
	{
		let p = Him(id);
		if (!p) return 0;
		int bad = p.mem[HIT_HIM] * 2 + p.mem[STOLE] + p.mem[THREW] * 2;
		if (bad > 3 + p.mem[SEEN] / 3) return -1;           // (time heals it)
		return p.mem[SEEN] >= 5 && bad < 2 ? 1 : 0;
	}
	static void Result(int id, int what)
	{
		let c = Tonight(); let p = Him(id);
		if (!p || what < 0 || what >= MEMS) return;
		p.mem[what] = min(61, p.mem[what] + 1);
		if (what == HOCKEY_LOST || what == POOL_LOST) c.lostGame = id;
		if (what == FIGHT_WON) c.wasUp = id;
		if (what == FIGHT_LOST) c.wasDown = id;
		c.Keep();
	}
	static RSQAS_Person Next(int place, int id)
	{
		let c = Tonight();
		if (!c || (place != POOL && place != HOCKEY)) return null;
		int slot = 0;
		for (int n = 0; n < c.many[place]; n++) if (c.sits[place * MOST + n] == id) slot = n;
		int got = -1;
		// the one who lost at the other game, if he is not still at it
		if (c.lostGame >= 0 && c.lostGame != id && c.folk[c.lostGame].place < 0 && Fits(c.lostGame, place)) got = c.lostGame;
		if (got < 0) got = c.Pick(place, id);
		if (got < 0) return Him(id);                        // (nobody else: he stays)
		c.folk[c.sits[place * MOST + slot]].place = -1;
		c.sits[place * MOST + slot] = got; c.folk[got].place = place;
		return c.folk[got];
	}
	static void NextFight()
	{
		let c = Tonight();
		if (!c) return;
		for (int i = 0; i < c.many[RING]; i++) c.folk[c.sits[RING * MOST + i]].place = -1;
		int one = c.Pick(RING, -1);
		if (one < 0) one = 14;
		int two = -1;
		for (int n = 0; n < 40 && (two < 0 || c.folk[two].kind == c.folk[one].kind); n++) two = c.Pick(RING, one);
		if (two < 0 || two == one) two = one == 11 ? 12 : 11;
		if (c.folk[one].side == 1 && c.folk[two].side == 0) { int t = one; one = two; two = t; }         // each in his own corner, if they can agree on it
		c.sits[RING * MOST] = one; c.sits[RING * MOST + 1] = two; c.many[RING] = 2;
		c.folk[one].place = c.folk[two].place = RING;
	}
	static String Fan(int n, out int tier)
	{
		static const String K[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Cacodemon", "HellKnight", "BaronOfHell", "Revenant", "Fatso", "Arachnotron", "LostSoul", "PainElemental" };
		// who comes to the fights on such a night: every second face of the night's own, the rest anybody
		static const int A[] = { 0, 9, 5, 8, 7, 3, 3, 6, 1, 4, 8, 11 };
		static const int B[] = { 1, 7, 12, 8, 3, 0, 2, 2, 0, 4, 6, 8 };
		let c = Tonight();
		int e = c ? clamp(c.night, 0, NIGHTS - 1) : int(EMPTY);
		tier = n < 13 ? n + 1 : Random[rsqascast](1, 13);
		if (n < 13) return Drawn(K[n]);                                                               // (one of each at least)
		if (n % 2) return Drawn(K[Random[rsqascast](0, 12)]);
		return Drawn(K[n % 4 ? A[e] : B[e]]);
	}

	// ---- MAKING THE EVENING
	// somebody who is not here yet, and would go there: rather one who likes it
	int Pick(int place, int but)
	{
		Array<int> may;
		for (int i = THE_DRUNK + 1; i < PEOPLE; i++)
		{
			if (i == but || folk[i].place >= 0 || !Fits(i, place)) continue;
			int lots = folk[i].likes == place ? 4 : 1;
			if (place == RING && (i == wasUp || i == wasDown)) lots = 3;        // (last time's come back for more)
			for (int k = 0; k < lots; k++) may.Push(i);
		}
		return may.Size() ? may[Random[rsqascast](0, may.Size() - 1)] : -1;
	}
	bool Send(int id, int place)
	{
		static const int ROOM[] = { 2, 2, 2, 2, 2, 2, 1, 4, 1, 1, 2, 2, 2, 1 };             // how many a place holds (EPlace; the drunk has a stool besides)
		if (id < 0 || id >= PEOPLE || folk[id].place >= 0 || many[place] >= ROOM[place]) return false;
		folk[id].place = place; sits[place * MOST + many[place]] = id; many[place]++;
		return true;
	}
	void Fill(int place, int upTo) { while (many[place] < upTo) { int i = Pick(place, -1); if (i < 0 || !Send(i, place)) return; } }
	void Make()
	{
		made = true;
		folk.Clear();
		for (int p = 0; p < PLACES; p++) many[p] = 0;
		for (int i = 0; i < PEOPLE; i++)
		{
			let p = new("RSQAS_Person");
			String k; int t, h, l; About(i, k, t, h, l);
			p.id = i; p.kind = Drawn(k); p.tier = t; p.habit = h; p.likes = l; p.wide = Wide(i); p.high = High(i);
			p.drink = (i * 5 + 2) % 13; p.side = (i * 7 / 3) % 2; p.place = -1;
			folk.Push(p);
		}
		night = -1; visits = 0; wasNight = wasUp = wasDown = lostGame = -1;
		Recall();
		visits++;
		// which evening. Late in a route the big ones are about; after a hard map the quiet ones
		let run = RSQAS_Run.Load();
		int row = run.valid ? run.row + (run.board > 0 ? 3 : 0) : 0;
		let fc = CVar.FindCVar("rsqas_fallen");
		String fell = fc ? fc.GetString() : "";              // (the pictures of whoever he killed on the last map: fallen.zs)
		fell = fell.MakeLower();
		bool bigOnes = fell.IndexOf("cybr") >= 0 || fell.IndexOf("spid") >= 0 || fell.IndexOf("vile") >= 0;
		int w[NIGHTS], sum = 0;
		for (int n = 0; n < NIGHTS; n++)
		{
			w[n] = n == wasNight ? 0 : Weight(n);
			if (n == wasNight) continue;
			if (row >= 3 && (n == MANCUBI || n == BARON || n == RIVALS || n == CACOS)) w[n] += 5;
			if (row < 1 && n == ALONE) w[n] = 2;
			if (bigOnes && (n == ALONE || n == OLD_ONES)) w[n] += 9;            // (word gets round)
			sum += w[n];
		}
		int roll = Random[rsqascast](0, max(0, sum - 1));
		night = 0;
		while (night < NIGHTS - 1 && roll >= w[night]) { roll -= w[night]; night++; }

		// THE BARTENDER: the three by turns. Now and then the next one comes on while he is here
		int up = visits % 3;
		Send(up, KEEPER); Send((up + 1) % 3, KEEPER);
		shift = Random[rsqascast](0, 3) == 0;
		Send(THE_DRUNK, DRUNK);
		// the night's own
		Array<String> part; Table(night).Split(part, ";");
		for (int i = 0; i < part.Size(); i++)
		{
			if (part[i].Length() < 2) continue;
			int p = Letter(part[i].ByteAt(0));
			if (p < 0) continue;
			Array<String> id; part[i].Mid(1).Split(id, ",");
			for (int j = 0; j < id.Size(); j++) Send(id[j].ToInt(10), p);
		}
		if (night == BIRTHDAY) folk[10].hat = true;
		// WHO FOUGHT LAST TIME: the one who won tells everybody, the one who lost has a bandage on. Wherever they are; and if they are nowhere, then at the bar
		if (wasUp > THE_DRUNK && wasUp < PEOPLE) { folk[wasUp].brag = true; if (night != EMPTY && night != ALONE) Send(wasUp, Fits(wasUp, BAR) && many[BAR] < 2 ? int(BAR) : Fits(wasUp, JUKE) ? int(JUKE) : int(BOOTH)); }
		if (wasDown > THE_DRUNK && wasDown < PEOPLE) { folk[wasDown].bandage = true; if (night != EMPTY && night != ALONE) Send(wasDown, Fits(wasDown, BAR) && many[BAR] < 2 ? int(BAR) : int(BOOTH)); }
		// the games always have their two; then whoever else has nothing better to do. How full it is
		Fill(POOL, 2); Fill(HOCKEY, 2);
		int full = night == EMPTY ? 0 : night == ALONE ? 1 : Random[rsqascast](1, 3);
		if (full > 0)
		{
			if (night != ALONE) { Fill(BAR, min(2, full)); Fill(BOOTH, full > 1 ? Random[rsqascast](1, 2) : 0); }
			Fill(COUCH, Random[rsqascast](1, full > 1 ? 2 : 1));
			if (Random[rsqascast](0, 1)) Fill(TABLEGAME, 2);
			if (Random[rsqascast](0, 2)) Fill(COUCH2, 1);
			if (Random[rsqascast](0, 2)) Fill(POOLWALL, 1);
			if (Random[rsqascast](0, 2)) Fill(WINDOW, 1);
			if (many[JUKE] || Random[rsqascast](0, 2)) Fill(JUKE, full);
		}
		if (many[TABLEGAME] == 1) { folk[sits[TABLEGAME * MOST]].place = -1; many[TABLEGAME] = 0; }         // (it takes two)
		NextFight();
		for (int i = 0; i < PEOPLE; i++) if (folk[i].place >= 0 && folk[i].place != RING) folk[i].mem[SEEN] = min(61, folk[i].mem[SEEN] + 1);
		Keep();
		Console.Printf("RSQAS cast: visit %d, night %d, bartender %d, change of shift %d", visits, night, up, shift);
	}

	// ---- WHAT THEY REMEMBER: "1|<visits>|<night>|<won in the ring>|<lost there>|<ten signs a person>", a sign 0..61
	static int Sign(int c) { return c >= 97 ? c - 61 : c >= 65 ? c - 55 : c - 48; }
	void Recall()
	{
		let cv = CVar.FindCVar(CARD);
		if (!cv) return;
		Array<String> f; cv.GetString().Split(f, "|");
		if (f.Size() != 6 || f[0].ToInt(10) != CARDVER) return;
		visits = max(0, f[1].ToInt(10)); wasNight = f[2].ToInt(10); wasUp = f[3].ToInt(10); wasDown = f[4].ToInt(10);
		if (f[5].Length() != PEOPLE * MEMS) return;
		for (int i = 0; i < PEOPLE; i++) for (int m = 0; m < MEMS; m++) folk[i].mem[m] = clamp(Sign(f[5].ByteAt(i * MEMS + m)), 0, 61);
	}
	void Keep()
	{
		let cv = CVar.FindCVar(CARD);
		if (!cv || multiplayer) return;
		String s = "";
		for (int i = 0; i < PEOPLE; i++) for (int m = 0; m < MEMS; m++) { int n = folk[i].mem[m]; s.AppendFormat("%c", n < 10 ? 48 + n : n < 36 ? 55 + n : 61 + n); }
		cv.SetString(String.Format("%d|%d|%d|%d|%d|%s", CARDVER, visits, night, wasUp, wasDown, s));
	}
}
