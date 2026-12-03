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
// THE STORE IS A SERVICE (the one kind of script object the engine keeps for the whole session in every scope, as
// RSQTHP_Lookup's store); its class name contains no service name anything in the load order asks for.
class RSQTHP_CvKeep : Service
{
	private Map<Name, int> gIdx;          // Find: name -> slot in gCv
	private Array<CVar> gCv;
	private Map<Name, int> uIdx;          // Get: name -> column; a player's object at column * MAXPLAYERS + player
	private Array<CVar> uCv;
	private Actor uMo[MAXPLAYERS];        // the pawn each player's kept objects were looked up with

	static clearscope CVar Find(Name n)
	{
		let k = RSQTHP_CvKeep(Service.Find("RSQTHP_CvKeep"));
		if (!k) return CVar.FindCVar(n);
		bool ok; int i;
		[i, ok] = k.gIdx.CheckValue(n);
		if (ok) return k.gCv[i];
		let c = CVar.FindCVar(n);
		if (c && c.GetRealType() != CVar.CVAR_String) { k.gIdx.Insert(n, k.gCv.Size()); k.gCv.Push(c); }
		return c;
	}

	static clearscope CVar Get(Name n, PlayerInfo p = null)
	{
		if (!p || !p.mo) return CVar.GetCVar(n, p);
		let k = RSQTHP_CvKeep(Service.Find("RSQTHP_CvKeep"));
		if (!k) return CVar.GetCVar(n, p);
		int pn = p.mo.PlayerNumber();
		if (pn < 0 || pn >= MAXPLAYERS || players[pn].mo != p.mo) return CVar.GetCVar(n, p);
		if (k.uMo[pn] != p.mo)
		{
			for (int s = pn; s < k.uCv.Size(); s += MAXPLAYERS) k.uCv[s] = null;
			k.uMo[pn] = p.mo;
		}
		bool ok; int col;
		[col, ok] = k.uIdx.CheckValue(n);
		if (ok && k.uCv[col * MAXPLAYERS + pn]) return k.uCv[col * MAXPLAYERS + pn];
		let c = CVar.GetCVar(n, p);
		if (!c || c.GetRealType() == CVar.CVAR_String) return c;
		if (!ok)
		{
			col = k.uCv.Size() / MAXPLAYERS;
			k.uIdx.Insert(n, col);
			for (int s = 0; s < MAXPLAYERS; s++) k.uCv.Push(null);
		}
		k.uCv[col * MAXPLAYERS + pn] = c;
		return c;
	}
}
