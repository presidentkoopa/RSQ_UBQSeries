// RSQTHP_CvKeep -- settings read by name, each cvar object looked up once and kept (tools/cvkeep/cvkeep_template.zs, one copy
// per mod under its own prefix, written by tools/cvkeep/gen_cvkeep.sh). Every mod still loads and plays alone.
//
// WHY (performance, 2026-12-03, the Linux rig with the series' full load order; ZScript interpreted, as on the Quest):
// CVar.FindCVar / CVar.GetCVar by name cost 0.3-0.9 us each, and the series made about 1,600 of them a tic in a fight
// (TestRig/proftool/README.md, "Per-tic hooks"). The object a name answers is the same object every time: FindCVar answers
// the engine's one cvar of that name for the whole session (made from CVARINFO at startup, freed only at shutdown);
// GetCVar(n, player) answers a server cvar the same way, and a user cvar as that player's own userinfo copy, which a
// changed setting writes in place and which lasts while the player is in the game (carried over on a respawn, which
// brings a new pawn). So each object is looked up once and kept, and its VALUE is still read at every ask, as before:
// the same value at the same moment. A name with no cvar is never kept (it is asked by name again every time), and neither
// is a STRING cvar: a cvar made at the console (`set` with a new name) is always a string cvar and the only kind `unset` can
// delete, so a kept object can never be deleted under us; the mods' own string settings are simply asked by name as before.
//
// USE: RSQTHP_CvKeep.Find(n) where CVar.FindCVar(n) was; RSQTHP_CvKeep.Get(n, p) where CVar.GetCVar(n, p) was. Any scope.
//   Get with no player, or a player with no pawn: CVar.GetCVar(n, p) as before, nothing kept. A player's kept objects are
//   dropped when his pawn is not the one they were looked up with (a respawn, a new game, a load, a player who left).
//
// EVENT HANDLERS TOO: RSQTHP_CvKeep.Handler(c) where EventHandler.Find(c) was (0.46 us a Find with the series loaded; ~350 a tic
// in a fight). Within one tic the answer cannot change (handlers are registered when a level starts and only go with it;
// a level starts or is loaded between tics), so the answer is kept for the tic it was found in. A level change destroys
// the old level's handlers, and a destroyed object reads back as null, so even a load landing on the same tic number finds
// afresh. A not-found answer is asked again every time.
//
// THE SHORT WAY (structure lane, 2026-12-21; measured on the rig with the full load order: an ask 0.64 us -> 0.40, and
// 1.56 -> 0.40 where the reader took its name as a String, which was turned into a Name at every ask). Each name has its own
// number in the engine; the last kept object for a name sits in the slot that number points at, checked by name before
// anything else, for a server setting and for this machine's own player. Two names on one slot, or another player: the long
// way below, as before. What is kept, and when it is dropped, has not changed. A reader function should take its name as a
// `Name`, not a `String`: a name written in the code is then made once, when the game loads.
//
// THE STORE IS A SERVICE (the one kind of script object the engine keeps for the whole session in every scope, as
// RSQTHP_Lookup's store); its class name contains no service name anything in the load order asks for.
class RSQTHP_CvKeep : Service
{
	private Map<Name, int> gIdx;          // Find: name -> slot in gCv
	private Array<CVar> gCv;
	private Map<Name, int> uIdx;          // Get: name -> column; a player's object at column * MAXPLAYERS + player
	private Array<CVar> uCv;
	private Actor uMo[MAXPLAYERS];        // the pawn each player's kept objects were looked up with
	private Map<Name, int> hIdx;          // Handler: class name -> slot
	private Array<StaticEventHandler> hObj;
	private Array<int> hTic;              // the tic each was found in

	const SLOTS = 512;
	private Name fgName[SLOTS], fuName[SLOTS];   // the short way: the name in each slot ...
	private CVar fgCv[SLOTS], fuCv[SLOTS];       // ... and its kept object (server settings; one player's settings)
	private Actor fuMo;                          // that player's pawn

	static clearscope StaticEventHandler Handler(class<StaticEventHandler> c)
	{
		let k = RSQTHP_CvKeep(Service.Find("RSQTHP_CvKeep"));
		if (!k || !c) return EventHandler.Find(c);
		Name n = c.GetClassName();
		bool ok; int i;
		[i, ok] = k.hIdx.CheckValue(n);
		if (ok && k.hObj[i] && k.hTic[i] == level.maptime) return k.hObj[i];
		let h = EventHandler.Find(c);
		if (!ok) { i = k.hObj.Size(); k.hIdx.Insert(n, i); k.hObj.Push(h); k.hTic.Push(level.maptime); }
		else { k.hObj[i] = h; k.hTic[i] = level.maptime; }
		return h;
	}

	static clearscope CVar Find(Name n)
	{
		let k = RSQTHP_CvKeep(Service.Find("RSQTHP_CvKeep"));
		if (!k) return CVar.FindCVar(n);
		int h = int(n) & (SLOTS - 1);
		if (k.fgName[h] == n && k.fgCv[h]) return k.fgCv[h];
		bool ok; int i;
		[i, ok] = k.gIdx.CheckValue(n);
		if (ok) { k.fgName[h] = n; k.fgCv[h] = k.gCv[i]; return k.gCv[i]; }
		let c = CVar.FindCVar(n);
		if (c && c.GetRealType() != CVar.CVAR_String) { k.gIdx.Insert(n, k.gCv.Size()); k.gCv.Push(c); k.fgName[h] = n; k.fgCv[h] = c; }
		return c;
	}

	static clearscope CVar Get(Name n, PlayerInfo p = null)
	{
		if (!p || !p.mo) return CVar.GetCVar(n, p);
		let k = RSQTHP_CvKeep(Service.Find("RSQTHP_CvKeep"));
		if (!k) return CVar.GetCVar(n, p);
		int h = int(n) & (SLOTS - 1);
		if (k.fuMo == p.mo && k.fuName[h] == n && k.fuCv[h]) return k.fuCv[h];
		int pn = p.mo.PlayerNumber();
		if (pn < 0 || pn >= MAXPLAYERS || players[pn].mo != p.mo) return CVar.GetCVar(n, p);
		if (k.uMo[pn] != p.mo)
		{
			for (int s = pn; s < k.uCv.Size(); s += MAXPLAYERS) k.uCv[s] = null;
			k.uMo[pn] = p.mo;
		}
		bool ok; int col;
		[col, ok] = k.uIdx.CheckValue(n);
		bool mine = pn == consoleplayer;      // the short way is this machine's player's; the answers are the same either way
		if (mine && k.fuMo != p.mo) { k.fuMo = p.mo; for (int s = 0; s < SLOTS; s++) k.fuCv[s] = null; }
		if (ok && k.uCv[col * MAXPLAYERS + pn])
		{
			if (mine) { k.fuName[h] = n; k.fuCv[h] = k.uCv[col * MAXPLAYERS + pn]; }
			return k.uCv[col * MAXPLAYERS + pn];
		}
		let c = CVar.GetCVar(n, p);
		if (!c || c.GetRealType() == CVar.CVAR_String) return c;
		if (!ok)
		{
			col = k.uCv.Size() / MAXPLAYERS;
			k.uIdx.Insert(n, col);
			for (int s = 0; s < MAXPLAYERS; s++) k.uCv.Push(null);
		}
		k.uCv[col * MAXPLAYERS + pn] = c;
		if (mine) { k.fuName[h] = n; k.fuCv[h] = c; }
		return c;
	}
}
