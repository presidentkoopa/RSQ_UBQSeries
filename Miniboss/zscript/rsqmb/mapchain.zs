// ============================================================================
// RSQ_Miniboss -- THE WAD'S OWN MAP ORDER, for Rank's ceiling (rank.zs MapStep). Owner 2026-12-07 08:43: "why do we have max
// rank on a map? what if our mapset is X maps and not Y maps. Or can the mod scan the wad or pk3 or whatever and adjust on
// the fly?" The ceiling stays (owner 11-25: the top colour on the last or second-to-last map); what changes is how the
// mod knows where a map stands in its set. Before, it guessed from the name: MAPxx was always map xx of 30, ExMy map y of
// 8 an episode. A 7-map set never got past the ceiling's first quarter; a 32-map set with its own order was misplaced.
//
// NOW IT READS THE ORDER THE GAME WILL PLAY (once a session; MAPINFO cannot change after startup):
//   THE MAPS        every LevelInfo the game has (LevelInfo.GetLevelInfoCount / GetLevelInfo) whose map really exists
//                   (LevelInfo.MapExists), with its NextMap (an empty one: the map of the next level number, as a plain
//                   MAPxx set) and its NextSecretMap. A NextMap that is no map (an "enDSeQ" ending, a missing map) ends a
//                   chain.
//   ONE FILE A SET  a chain stops where the next map comes from another file (Wads.GetLumpContainer of the map's lump):
//                   a 7-map PWAD with no MAPINFO of its own runs on into the IWAD's MAP08 when played through, but the set
//                   the player loaded is its 7 maps, so its ceiling tops out on its own map 6.
//   SECRET MAPS     a map reached only by some map's NextSecretMap (never by a NextMap) stands where that map stands:
//                   Doom II's MAP31 and MAP32 sit at MAP15 (as the old name rule had it).
//   CHAINS          from each non-secret map no other map leads to, NextMap by NextMap (stopping at a loop or at a map
//                   already placed): its index in the chain, of the chain's length. Each chain climbs on its own (a
//                   Compendium of many sets: each set as its own megawad, as before, now by its links not its letters).
//   EPISODES        chains that begin at ExM1 in the same file are one game, in episode order (the old rule: the game climbs
//                   over all its episodes), with each episode's real length.
//   A LOOP          a set whose last map leads back to its first has no map nothing leads to: it starts at the map the
//                   game lists first and ends where it comes round (2026-12-19).
//   NOT ON A CHAIN  (a map no LevelInfo knows, a map with no next that nothing leads to): rank.zs MapStep falls back to
//                   the old name rules.
// The store is a Service (the one kind of script object the engine keeps for the whole session in every scope, as
// RSQMB_CvKeep); its class name contains no service name anything in the load order asks for.
// Rig: l5_chain (doom2.wad, a 5-map custom set with a secret map, a 2-episode ExMy set).
// ============================================================================

class RSQMB_MapOrder : Service
{
	private bool built;
	private Array<String> nm;       // map names, upper case
	private Array<int> ix, ct;      // index in its set (from 0) and the set's length; -1: on no chain
	private Array<int> fl;          // the file each map comes from
	private Array<int> st;          // its set: the chain it is on (a game's episodes share one; a secret map: its way in); -1 none
	private String lastName;
	private int lastI, lastN;

	static clearscope RSQMB_MapOrder Get() { return RSQMB_MapOrder(Service.Find("RSQMB_MapOrder")); }

	// (index from 0, count) of a map in the order the game plays it; -1, 0 when no chain places it
	clearscope int, int Where(String mapname)
	{
		String u = mapname.MakeUpper();
		if (built && u == lastName) return lastI, lastN;
		if (!built) Build();
		int k = nm.Find(u);
		int i = -1, n = 0;
		if (k < nm.Size() && ix[k] >= 0) { i = ix[k]; n = ct[k]; }
		lastName = u; lastI = i; lastN = n;
		return i, n;
	}

	// THE SET A MAP BELONGS TO, and the set's maps in the order the game plays them (mapscan.zs reads and sizes one set
	// at a time, 2026-12-19 07:40). -1: on no chain.
	clearscope int SetOf(String mapname)
	{
		if (!built) Build();
		int k = nm.Find(mapname.MakeUpper());
		return k < nm.Size() ? st[k] : -1;
	}
	clearscope void SetMaps(int set, out Array<String> names)
	{
		if (!built) Build();
		names.Clear();
		if (set < 0) return;
		int most = 0;
		for (int k = 0; k < nm.Size(); k++) if (st[k] == set) most = max(most, ix[k]);
		for (int i = 0; i <= most; i++)
			for (int k = 0; k < nm.Size(); k++) if (st[k] == set && ix[k] == i) names.Push(nm[k]);
	}

	// THE CEILING BY THE MAPS' SIZE (owner 2026-12-19 06:38; mapscan.zs RSQMB_MapScan): how far through its set a map
	// stands, counted in MONSTER HEALTH in place of maps: the health of the set's maps before this one, over the health of
	// its maps before the second-to-last (where the ceiling must be at its top). 0 on the first map, 1 from the
	// second-to-last on, as the count by maps gives; between, a 500-monster map moves it further than a 20-monster one.
	// The health is the scan's forecast (a map played: what was really on it; a map it could not read: the set's average).
	// -1 when the map is on no chain or nothing is known.
	clearscope double HealthShare(String mapname, RSQMB_MapScan sc)
	{
		String u = mapname.MakeUpper();
		if (!built) Build();
		if (!sc) return -1;
		int k0 = nm.Find(u);
		if (k0 >= nm.Size() || ix[k0] < 0 || ct[k0] < 3 || st[k0] < 0) return -1;
		int i = ix[k0], n = ct[k0];
		if (i >= n - 2) return 1.0;
		Array<double> fc, fh;
		sc.Forecast(fc, fh);
		double before = 0, total = 0;
		for (int s = 0; s < sc.nm.Size() && s < fh.Size(); s++)
		{
			int k = nm.Find(sc.nm[s]);
			if (k >= nm.Size() || st[k] != st[k0] || fh[s] < 0) continue;
			if (ix[k] < n - 2) total += fh[s];
			if (ix[k] < i) before += fh[s];
		}
		return total > 0 ? clamp(before / total, 0.0, 1.0) : -1;
	}

	// the file a map's lump comes from (the one the engine loads: the last of that name), -1 when none is found
	static clearscope int FileOf(String m)
	{
		int l = Wads.CheckNumForFullName("maps/" .. m .. ".wad");
		if (l < 0) l = Wads.CheckNumForName(m, Wads.ns_global);
		return l >= 0 ? Wads.GetLumpContainer(l) : -1;
	}

	// ExM1 -> E (1..9); 0 for any other name
	static clearscope int EpisodeStart(String m)
	{
		if (m.Length() != 4 || m.Left(1) != "E" || m.Mid(2, 2) != "M1") return 0;
		int e = m.ByteAt(1) - 48;
		return (e >= 1 && e <= 9) ? e : 0;
	}

	clearscope void Build()
	{
		built = true;
		nm.Clear(); ix.Clear(); ct.Clear(); fl.Clear(); st.Clear();
		Array<String> nxs, scs;
		Array<int> file;
		int count = LevelInfo.GetLevelInfoCount();
		for (int i = 0; i < count; i++)
		{
			let li = LevelInfo.GetLevelInfo(i);
			if (!li) continue;
			String m = li.MapName.MakeUpper();
			if (m == "" || nm.Find(m) < nm.Size() || !LevelInfo.MapExists(m)) continue;
			String x = li.NextMap.MakeUpper();
			if (x == "" && li.levelnum > 0)
			{
				let ln = LevelInfo.FindLevelByNum(li.levelnum + 1);
				if (ln) x = ln.MapName.MakeUpper();
			}
			nm.Push(m); nxs.Push(x); scs.Push(li.NextSecretMap.MakeUpper()); file.Push(FileOf(m)); fl.Push(FileOf(m));
			ix.Push(-1); ct.Push(0); st.Push(-1);
		}
		int n = nm.Size();
		Array<int> nk, sk;
		for (int k = 0; k < n; k++)
		{
			int a = nm.Find(nxs[k]), b = nm.Find(scs[k]);
			nk.Push(a < n && a != k ? a : -1);
			sk.Push(b < n && b != k ? b : -1);
		}
		// secret: some map's NextSecretMap and no map's NextMap
		Array<int> secret, isNext;   // (ints: 0 / 1)
		for (int k = 0; k < n; k++) { secret.Push(0); isNext.Push(0); }
		for (int k = 0; k < n; k++) if (nk[k] >= 0) isNext[nk[k]] = 1;
		for (int k = 0; k < n; k++) if (sk[k] >= 0 && !isNext[sk[k]]) secret[sk[k]] = 1;
		// the main links: to a non-secret map of the same file
		Array<int> mn;
		Array<int> hasPred;
		for (int k = 0; k < n; k++) { mn.Push(-1); hasPred.Push(0); }
		for (int k = 0; k < n; k++)
		{
			if (secret[k]) continue;
			int t = nk[k];
			if (t >= 0 && !secret[t] && file[t] == file[k] && file[k] >= 0) { mn[k] = t; hasPred[t] = 1; }
		}
		// the chains, each from a map nothing leads to
		Array<int> chainStart, chainLen, chainOf, posIn;
		for (int k = 0; k < n; k++) { chainOf.Push(-1); posIn.Push(-1); }
		for (int k = 0; k < n; k++)
		{
			if (secret[k] || hasPred[k] || chainOf[k] >= 0) continue;
			int c = chainStart.Size();
			int len = 0;
			for (int cur = k; cur >= 0 && chainOf[cur] < 0 && len < 1000; cur = mn[cur]) { chainOf[cur] = c; posIn[cur] = len++; }
			chainStart.Push(k); chainLen.Push(len);
		}
		// A SET THAT LOOPS (2026-12-19 07:50, the owner's Augur Zenith: its last map's next is MAP01, so every map is led
		// to and none began a chain: all 22 were "on no chain"): a map still unplaced starts a chain where the game lists
		// it first, and the walk stops when it comes round
		for (int k = 0; k < n; k++)
		{
			if (secret[k] || chainOf[k] >= 0 || mn[k] < 0) continue;
			int c = chainStart.Size();
			int len = 0;
			for (int cur = k; cur >= 0 && chainOf[cur] < 0 && len < 1000; cur = mn[cur]) { chainOf[cur] = c; posIn[cur] = len++; }
			chainStart.Push(k); chainLen.Push(len);
		}
		// episodes: chains that start at ExM1 in one file are one game, in episode order
		Array<int> chainOff, chainTot;
		for (int c = 0; c < chainStart.Size(); c++) { chainOff.Push(0); chainTot.Push(chainLen[c]); }
		for (int c = 0; c < chainStart.Size(); c++)
		{
			int e = EpisodeStart(nm[chainStart[c]]);
			if (!e) continue;
			int off = 0, tot = 0;
			for (int d = 0; d < chainStart.Size(); d++)
			{
				int e2 = EpisodeStart(nm[chainStart[d]]);
				if (!e2 || file[chainStart[d]] != file[chainStart[c]]) continue;
				tot += chainLen[d];
				if (e2 < e) off += chainLen[d];
			}
			chainOff[c] = off; chainTot[c] = tot;
		}
		for (int k = 0; k < n; k++)
		{
			int c = chainOf[k];
			if (c < 0) continue;
			ix[k] = chainOff[c] + posIn[k];
			ct[k] = chainTot[c];
			// its set: the chain; a game's episodes (chains from ExM1 in one file) are one set
			st[k] = EpisodeStart(nm[chainStart[c]]) ? 100000 + file[chainStart[c]] : c;
		}
		// secret maps stand where the map that leads to them stands (a secret map's own secret map too: a few passes)
		for (int pass = 0; pass < 4; pass++)
		{
			for (int k = 0; k < n; k++)
			{
				int s = sk[k];
				if (s < 0 || !secret[s] || ix[s] >= 0 || ix[k] < 0) continue;
				ix[s] = ix[k]; ct[s] = ct[k]; st[s] = st[k];
			}
		}
	}
}
