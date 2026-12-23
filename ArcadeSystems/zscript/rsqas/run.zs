// RSQ_ArcadeSystems -- THE RUN, kept in one place.
//
// A run is a route of 15 maps in five rows (1, 2, 3, 4 and 5 maps): after each map the player picks the left or the
// right map of the next row. Row r, column c is maps[r * (r + 1) / 2 + c]; left keeps the column, right is column + 1.
//
// THE CARD. The whole run is one string in rsqas_card (a nosave cvar: it lives in the engine's ini, never in a save,
// so a run survives closing the game; the handoff's memory card is this string):
//     "1|<seed>|<row>|<col>|<state>|<map>,<map>,... (15)"
// state  0: in the room, choosing the map of <row> (the last map played was column <col> of the row before)
//        1: playing the map at <row>, <col>
//        2: that map was left by an exit; the room has not counted it yet
//        3: the route is finished
//     and after its totals "|<continues held>,<bought>,<found>,<open>,<on it>,<place on it>,<map>/<map>...,<woke>,<ambush>" (2026-12-23): the continues, THE HIDDEN PATH, and AMBUSHED! (ambush.zs)
//
// NOTHING ELSE READS OR WRITES THE CVAR. Every other part of the mod goes through Load and Save, so that the store can
// change (a server cvar or a net event for netplay: reading a nosave cvar in play code desyncs a net game,
// rsq_enginesurvey 22_NETPLAY_SYNC) without touching the rest.
class RSQAS_Run
{
	const CARD = "rsqas_card";
	const CARDVER = 1;
	const ROWS = 5;
	const COUNT = 15;
	enum EState { CHOOSING = 0, PLAYING = 1, CLEARED = 2, FINISHED = 3 };

	bool valid;
	int seed, row, col, state;
	Array<String> maps;
	// THE ROUTE'S TOTALS (the tally and the ranking, tally.zs): what the maps won so far add up to, and the map being
	// played as it stood when it was last left (it is added to the totals only when the room finds it won, because a
	// death's restart leaves the map the same way an exit does).
	int tKills, tTics, tCont, tScore;     // enemies killed, tics played, continues used, the score at the last map's end
	int pKills, pTics, pScore;            // the map just left
	int path[5];                          // the column taken in each row so far, -1 not yet (the route's tree)
	int pAll;                             // how many there were to kill in the map just left
	int rTics[5], rKills[5], rAll[5];     // each map won: its time, its kills, of how many (rTics -1: not known)
	// CONTINUES (owner 2026-12-23 06:56: "We start with one life, and i suppose 1 continue"): how many he holds, and how many he has bought on this route (stone.zs)
	const STARTWITH = 1; const MOSTHELD = 9;
	int held, bought;
	bool woke;                            // he has just used one, and wakes before the stone in the break room (stone.zs)
	int amb;                              // a random hallway (ambush.zs): 0 not yet on this route, 1 he is in it, 2 it is behind him
	// THE HIDDEN PATH (secret.zs): what he found on the map just left (1 every secret, 2 its secret exit); is the wall down; is he on one of its maps, or was
	// just now; which of them is next; and the maps
	int found, hNext;
	bool open, hOn;
	Array<String> hMaps;
	clearscope bool OnPath() const { return hOn && hNext >= 0 && hNext < hMaps.Size(); }
	// the path is over, or was never taken
	void EndPath() { found = 0; hNext = 0; open = false; hOn = false; hMaps.Clear(); }

	// was this place on the way taken?
	clearscope bool Took(int r, int c) const { return r >= 0 && r < ROWS && path[r] == c; }

	static clearscope int Index(int r, int c) { return r * (r + 1) / 2 + c; }

	static clearscope RSQAS_Run Load()
	{
		let r = new("RSQAS_Run");
		for (int i = 0; i < ROWS; i++) { r.path[i] = -1; r.rTics[i] = -1; }
		r.held = STARTWITH;
		let cv = CVar.FindCVar(CARD);
		if (!cv) return r;
		Array<String> f;
		cv.GetString().Split(f, "|");
		if (f.Size() < 6 || f.Size() > 8 || f[0].ToInt(10) != CARDVER) return r;
		if (f.Size() == 8)
		{
			Array<String> h;
			f[7].Split(h, ",");
			if (h.Size() >= 7)
			{
				r.held = clamp(h[0].ToInt(10), 0, MOSTHELD); r.bought = h[1].ToInt(10); r.found = h[2].ToInt(10); r.open = h[3].ToInt(10) != 0; r.hOn = h[4].ToInt(10) != 0; r.hNext = h[5].ToInt(10);
				if (h[6] != "") h[6].Split(r.hMaps, "/");
				r.woke = h.Size() > 7 && h[7].ToInt(10) != 0;
				if (h.Size() > 8) r.amb = clamp(h[8].ToInt(10), 0, 2);
			}
		}
		if (f.Size() >= 7)
		{
			Array<String> t;
			f[6].Split(t, ",");
			if (t.Size() >= 7)
			{
				r.tKills = t[0].ToInt(10); r.tTics = t[1].ToInt(10); r.tCont = t[2].ToInt(10); r.tScore = t[3].ToInt(10);
				r.pKills = t[4].ToInt(10); r.pTics = t[5].ToInt(10); r.pScore = t[6].ToInt(10);
				if (t.Size() >= 8) for (int i = 0; i < t[7].Length() && i < ROWS; i++) r.path[i] = t[7].ByteAt(i) - 48;
				if (t.Size() >= 10)
				{
					r.pAll = t[8].ToInt(10);
					Array<String> w;
					t[9].Split(w, "/");
					for (int i = 0; i < w.Size() && i < ROWS; i++)
					{
						Array<String> g;
						w[i].Split(g, ":");
						if (g.Size() == 3) { r.rTics[i] = g[0].ToInt(10); r.rKills[i] = g[1].ToInt(10); r.rAll[i] = g[2].ToInt(10); }
					}
				}
			}
		}
		r.seed = f[1].ToInt(10); r.row = f[2].ToInt(10); r.col = f[3].ToInt(10); r.state = f[4].ToInt(10);
		f[5].Split(r.maps, ",");
		r.valid = r.maps.Size() == COUNT && r.row >= 0 && r.row < ROWS && r.col >= 0 && r.col <= r.row
			&& r.state >= CHOOSING && r.state <= FINISHED;
		return r;
	}

	void Save()
	{
		let cv = CVar.FindCVar(CARD);
		if (!cv) return;
		String m = "";
		for (int i = 0; i < maps.Size(); i++) m = m .. (i ? "," : "") .. maps[i];
		String way = "";
		for (int i = 0; i < ROWS && path[i] >= 0; i++) way = way .. path[i];
		String won = "";
		for (int i = 0; i < ROWS && path[i] >= 0; i++) won = won .. (i ? "/" : "") .. String.Format("%d:%d:%d", rTics[i], rKills[i], rAll[i]);
		String hid = "";
		for (int i = 0; i < hMaps.Size(); i++) hid = hid .. (i ? "/" : "") .. hMaps[i];
		cv.SetString(String.Format("%d|%d|%d|%d|%d|%s|%d,%d,%d,%d,%d,%d,%d,%s,%d,%s", CARDVER, seed, row, col, state, m,
			tKills, tTics, tCont, tScore, pKills, pTics, pScore, way, pAll, won) .. String.Format("|%d,%d,%d,%d,%d,%d,%s,%d,%d", held, bought, found, open, hOn, hNext, hid, woke, amb));
	}

	static void Clear()
	{
		let cv = CVar.FindCVar(CARD);
		if (cv) cv.SetString("");
	}

	// THE RUN TO BEAT (the route map's pink line, handboard.zs): the fastest finished route's way through the tree and its
	// time at each map's end, "<columns>|<tics>,<tics>,..." . Only a route whose every map's time is known counts.
	const BESTVAR = "rsqas_best";
	static bool Best(out Array<int> cols, out Array<int> tics)
	{
		cols.Clear(); tics.Clear();
		let cv = CVar.FindCVar(BESTVAR);
		if (!cv) return false;
		Array<String> f, t;
		cv.GetString().Split(f, "|");
		if (f.Size() != 2 || f[0].Length() != ROWS) return false;
		f[1].Split(t, ",");
		if (t.Size() != ROWS) return false;
		for (int i = 0; i < ROWS; i++) { cols.Push(clamp(f[0].ByteAt(i) - 48, 0, i)); tics.Push(t[i].ToInt(10)); }
		return true;
	}
	void KeepBest()
	{
		int sum = 0;
		String way = "", at = "";
		for (int i = 0; i < ROWS; i++)
		{
			if (path[i] < 0 || rTics[i] < 0) return;
			sum += rTics[i]; way = way .. path[i]; at = at .. (i ? "," : "") .. sum;
		}
		Array<int> c, t;
		if (Best(c, t) && t[ROWS - 1] <= sum) return;
		let cv = CVar.FindCVar(BESTVAR);
		if (cv) cv.SetString(way .. "|" .. at);
		Console.Printf("RSQAS the run to beat is now %d s", sum / 35);
	}

	// THE RANKING (tally.zs, the title's RANKING row): the best five routes, kept in the config beside the card.
	// "NAME,score,seed,goal;..." best first.
	const RANKVAR = "rsqas_rank";
	const RANK_ROWS = 5;
	static clearscope void Ranking(out Array<String> names, out Array<int> scores, out Array<int> seeds, out Array<int> goals)
	{
		names.Clear(); scores.Clear(); seeds.Clear(); goals.Clear();
		let cv = CVar.FindCVar(RANKVAR);
		if (!cv) return;
		Array<String> rows;
		cv.GetString().Split(rows, ";");
		for (int i = 0; i < rows.Size() && names.Size() < RANK_ROWS; i++)
		{
			Array<String> f;
			rows[i].Split(f, ",");
			if (f.Size() != 4) continue;
			names.Push(f[0]); scores.Push(f[1].ToInt(10)); seeds.Push(f[2].ToInt(10)); goals.Push(f[3].ToInt(10));
		}
	}
	// a line's ROUTE: the goal a finished route ended at, or how far one that ended in GAME OVER came (kept as a minus)
	static clearscope String Reached(int goal, int seed) { return goal < 0 ? String.Format("%d/%d %06d", -goal, ROWS, seed) : String.Format("G%d %06d", goal, seed); }
	// Puts a finished route on the table. Answers its place, 0 the best, or -1 if it did not make the table.
	static int Rank(String name, int score, int seed, int goal)
	{
		Array<String> n; Array<int> sc, sd, g;
		Ranking(n, sc, sd, g);
		int at = 0;
		while (at < sc.Size() && sc[at] >= score) at++;
		if (at >= RANK_ROWS) return -1;
		n.Insert(at, name); sc.Insert(at, score); sd.Insert(at, seed); g.Insert(at, goal);
		String s = "";
		for (int i = 0; i < n.Size() && i < RANK_ROWS; i++) s = s .. (i ? ";" : "") .. String.Format("%s,%d,%d,%d", n[i], sc[i], sd[i], g[i]);
		let cv = CVar.FindCVar(RANKVAR);
		if (cv) cv.SetString(s);
		return at;
	}

	// the map being played, or just played
	clearscope String Current() const { return !valid ? "" : OnPath() ? hMaps[hNext] : maps[Index(row, col)]; }
	// the two maps the room offers for <row> when the last map was column <prev> of the row before
	clearscope String Offer(int prev, bool right) const
	{
		if (!valid) return "";
		if (row == 0) return maps[0];
		return maps[Index(row, prev + (right ? 1 : 0))];
	}
}
