// RSQ BlastFX -- the handler: finds the blasts and the gore, follows the DOWN, drives the screen grade and the Showcase.
//
// FINDING A BLAST (any mod's; Brutal Doom 22's and our BD22 weapons' first; one blast per place, 96 units / 6 tics):
//   1. a barrel dies (RSBXDATA "barrel", ExplosiveBarrel or what replaces it, or a non-monster whose name says "barrel")
//   2. an explosive missile goes off (RSBXDATA "explosive", Rocket / Grenade or what replaces them, or its name says rocket,
//      grenade, bomb, nuke or explo; gone off when MF_MISSILE clears, p_mobj.cpp:1721, or it enters its Death states)
//   (explosion damage alone no longer counts, 2026-12-15: a jump or stomp that pushes with an explosion set one off)
// THE BLAST'S OWN ART: a blast is drawn 2 tics after it is found, so the explosion actors the blast spawned have appeared:
//   the frames of the nearest explosion-art actor spawned there (RSBXDATA "art", or a name that says explosion / explo /
//   kaboom / boom / blast / fireball and not smoke, spawners, splashes, flares, trails or debris), else the exploding
//   missile's own Death frames; a barrel falls back to Doom's BEXP; anything else with no art draws no fire. The last blast's art is kept for chain deaths.
// GORE: monsters hurt or killed in the last 8 tics are remembered with their tier (RSQ Monsters' "tier", by name) and
//   blood class. A thing that spawns near one and is gore (its blood class, RSBXDATA "gore", or a gore name: gore.zs IsGore)
//   takes the tier's colour and power. Brutal Doom's own gore is never removed or moved.
// TIER DEATH BURST: a tier monster's death throws out its tier's power at once (gore.zs Burst).
// CHAIN DEATH: a kill of tier 10 (Red) or higher, a +BOSS monster, RSBXDATA "big", or RSQ Miniboss's Boss ("wasboss").
// THE SCREEN (RenderOverlay, ui, this machine's own view; colour only): RSBX_Grade (GLDEFS.txt), off whenever idle.
// TEST (console netevents; the Showcase row shows everything in play): netevent rsbx_test_blast / rsbx_test_down / rsbx_test_up /
//   rsbx_test_fail / rsbx_test_chain.

class RSBX_Handler : EventHandler
{
	// explosive missiles in flight
	Array<Actor> missiles;
	// blasts found (one per place): when, where
	Array<int> rT;
	Array<double> rX, rY, rZ;
	// blasts waiting 2 tics for their art
	Array<int> pT, pKind;
	Array<double> pX, pY, pZ, pSize;
	Array<RSBX_Frames> pFr;
	// explosion-art actors spawned in the last 4 tics
	Array<Actor> fxA;
	Array<int> fxT;
	// monsters hurt or killed in the last 8 tics
	Array<Actor> hitA;
	Array<int> hitT, hitTier, hitDied;
	Array<double> hitX, hitY, hitZ, hitR;
	Array<Class<Actor> > hitBlood;
	// tier gore giving off its power
	Array<Actor> gwA;
	Array<int> gwTier, gwAge;

	RSBX_Frames lastFr, fbMisl, fbBexp;

	// the screen's last blast (read by RenderOverlay)
	int flashTic;
	double flashPower;
	Vector3 flashPos;

	// the DOWN, per player
	bool svDown[MAXPLAYERS];
	int svLeft[MAXPLAYERS];
	bool fakeDown[MAXPLAYERS];
	int fakeLeft[MAXPLAYERS];
	int upTic[MAXPLAYERS];
	double upK[MAXPLAYERS];
	int failTic[MAXPLAYERS];
	int showT;             // Showcase: tics since it was switched on (-1 off)
	int upTier[MAXPLAYERS];
	RSBX_Data tbl;

	transient Service slowSvc, rosterSvc, bossSvc;
	transient bool slowLooked, rosterLooked, bossLooked;

	private transient ui bool ppSeen, ppOn;
	private transient ui double uiDrain, uiLastMs;

	const SAME_DIST = 96.0;
	const SAME_TICS = 6;
	const HIT_TICS = 8;

	static RSBX_Handler Get() { return RSBX_Handler(EventHandler.Find("RSBX_Handler")); }

	override void OnRegister()
	{
		for (int i = 0; i < MAXPLAYERS; i++) { upTic[i] = -9999; failTic[i] = -9999; }
		flashTic = -9999;
		showT = -1;
	}

	override void WorldLoaded(WorldEvent e)
	{
		tbl = RSBX_Data.Load();
		if (!e.IsSaveGame)
		{
			flashTic = -9999;
			for (int i = 0; i < MAXPLAYERS; i++) { upTic[i] = -9999; failTic[i] = -9999; fakeDown[i] = false; }
		}
	}

	// ------------------------------------------------------------------------------------------------ other mods, by name
	static Service FindSvc(String cls)
	{
		let it = RSBX_Lookup.Find(cls);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == cls) return s;
		return null;
	}
	Service SlowMo() { if (!slowLooked) { slowLooked = true; slowSvc = FindSvc("RSQSM_Service"); } return slowSvc; }
	Service Roster() { if (!rosterLooked) { rosterLooked = true; rosterSvc = FindSvc("RSQMN_RosterService"); } return rosterSvc; }
	Service Boss() { if (!bossLooked) { bossLooked = true; bossSvc = FindSvc("RSQMB_Service"); } return bossSvc; }

	RSBX_Data Table() { if (!tbl) tbl = RSBX_Data.Load(); return tbl; }

	int TierOf(Actor a)
	{
		let rs = Roster();
		if (!rs || !a) return 0;
		int t = rs.GetInt("tier", "", 0, 0, a);
		return (t >= 1 && t <= 13) ? t : 0;
	}

	// ------------------------------------------------------------------------------------------------ players' eyes
	static bool NearEye(Vector3 p, double r)
	{
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			if ((p - (players[i].mo.pos.xy, players[i].viewz)).Length() < r) return true;
		}
		return false;
	}

	static double EyeDist(Vector3 p)
	{
		double bd = 1e9;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			bd = min(bd, (p - (players[i].mo.pos.xy, players[i].viewz)).Length());
		}
		return bd;
	}

	static int NearestPlayer(Vector3 p, double within)
	{
		int best = -1;
		double bd = within;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
			double d = (p - players[i].mo.pos).Length();
			if (d < bd) { bd = d; best = i; }
		}
		return best;
	}

	// ------------------------------------------------------------------------------------------------ what blows up
	static bool KindOf(Actor a, Name base)
	{
		class<Actor> bc = base;
		if (!bc || !a) return false;
		if (a is bc) return true;
		class<Actor> r = Actor.GetReplacee(a.GetClass());
		if (r && r != a.GetClass() && (r is bc)) return true;
		for (class<Object> po = a.GetParentClass(); po; po = po.GetParentClass())
		{
			class<Actor> p = (class<Actor>)(po);
			if (!p) break;
			class<Actor> rp = Actor.GetReplacee(p);
			if (rp && (rp is bc)) return true;
		}
		return false;
	}

	bool IsBarrel(Actor a)
	{
		if (!a || a.bIsMonster || a.player || a.bMissile) return false;
		if (RSBX_Data.InList(a, Table().barrel) || KindOf(a, 'ExplosiveBarrel')) return true;
		String n = a.GetClassName();
		n = n.MakeLower();
		return n.IndexOf("barrel") >= 0;
	}

	bool IsExplosive(Actor a)
	{
		if (!a || !a.bMissile) return false;
		if (RSBX_Data.InList(a, Table().explosive) || KindOf(a, 'Rocket') || KindOf(a, 'Grenade')) return true;
		String n = a.GetClassName();
		n = n.MakeLower();
		return n.IndexOf("rocket") >= 0 || n.IndexOf("grenade") >= 0 || n.IndexOf("bomb") >= 0
			|| n.IndexOf("nuke") >= 0 || n.IndexOf("explo") >= 0;
	}

	// Brutal Doom 22's explosion art: the actor that IS the fireball, not its smoke, spawners, flares or bits.
	static bool IsFxName(String n)
	{
		bool fx = n.IndexOf("explo") >= 0 || n.IndexOf("kaboom") >= 0 || n.IndexOf("boom") >= 0
			|| n.IndexOf("blast") >= 0 || n.IndexOf("fireball") >= 0;
		if (!fx) return false;
		static const String NOT[] = { "smoke", "spawner", "splash", "particle", "underwater", "casing", "trail",
			"light", "sound", "liquid", "flare", "debris", "shard", "decal", "scorch", "mark", "spark", "barrel" };
		for (int i = 0; i < NOT.Size(); i++) if (n.IndexOf(NOT[i]) >= 0) return false;
		return true;
	}

	static double BlastSize(Actor a, int how)
	{
		if (how == 1) return 1.0;
		if (!a) return 0.8;
		String n = a.GetClassName();
		n = n.MakeLower();
		if (n.IndexOf("nuke") >= 0 || n.IndexOf("nuclear") >= 0 || n.IndexOf("mega") >= 0) return 1.6;
		if (n.IndexOf("grenade") >= 0) return 1.1;
		if (how == 2) return 0.95;
		return 0.8;
	}

	void Blast(Vector3 at, double size, int kind, RSBX_Frames fr = null)
	{
		if (!rsbx_on) return;
		int now = Level.maptime;
		for (int i = 0; i < rT.Size(); i++) if (now - rT[i] <= SAME_TICS && (at - (rX[i], rY[i], rZ[i])).Length() < SAME_DIST) return;
		rT.Push(now); rX.Push(at.x); rY.Push(at.y); rZ.Push(at.z);
		pT.Push(now); pX.Push(at.x); pY.Push(at.y); pZ.Push(at.z); pSize.Push(size); pKind.Push(kind); pFr.Push(fr);
		// the screen: stacks a little when blasts come close together (a chain), never past 1.6
		double left = flashPower * exp(-(now - flashTic) / 6.0);
		flashPower = min(1.6, left * 0.6 + size);
		flashTic = now;
		flashPos = at;
	}

	RSBX_Frames Fallback(int kind)
	{
		if (!fbMisl) fbMisl = RSBX_Frames.FromNames("MISL", "BCD");
		if (!fbBexp) fbBexp = RSBX_Frames.FromNames("BEXP", "BCDE");
		if (kind == 1 && fbBexp) return fbBexp;
		return fbMisl ? fbMisl : fbBexp;
	}

	RSBX_Frames FxNear(Vector3 at)
	{
		RSBX_Frames best = null;
		double bd = 192.0;
		for (int i = 0; i < fxA.Size(); i++)
		{
			let a = fxA[i];
			if (!a) continue;
			double d = (a.pos - at).Length();
			if (d >= bd) continue;
			let f = RSBX_Frames.FromState(a.SpawnState, a.Scale);
			if (f) { best = f; bd = d; }
		}
		return best;
	}

	void Resolve(int i)
	{
		Vector3 at = (pX[i], pY[i], pZ[i]);
		let fr = FxNear(at);
		if (fr) lastFr = fr;
		else if (pFr[i]) { fr = pFr[i]; lastFr = fr; }
		else if (pKind[i] == 1) fr = Fallback(1);   // a barrel: Doom's barrel blast is its own art
		if (!fr) return;                             // no art of its own: no stand-in rocket blast (2026-12-15)
		if (rsbx_on) RSBX_FireFX.Go(at, fr, pSize[i]);
	}

	RSBX_Frames ChainArt() { return lastFr ? lastFr : Fallback(2); }

	// ------------------------------------------------------------------------------------------------ events
	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (!a) return;
		if (a.bMissile && IsExplosive(a)) missiles.Push(a);
		if (!rsbx_on) return;
		String n = a.GetClassName();
		n = n.MakeLower();
		int now = Level.maptime;
		if (!a.bMissile && !a.bIsMonster && (RSBX_Data.InList(a, Table().art) || IsFxName(n))) { fxA.Push(a); fxT.Push(now); }
		if (!rsbx_tiergore) return;
		if (a.bIsMonster || a.player || (a is "Inventory")) return;

		// gore at a monster hurt or killed just now
		int best = -1;
		double bd = 1e9;
		for (int i = 0; i < hitT.Size(); i++)
		{
			if (now - hitT[i] > HIT_TICS) continue;
			double d = (a.pos - (hitX[i], hitY[i], hitZ[i])).Length();
			if (d > hitR[i] + 96.0) continue;
			bool gore = (hitBlood[i] && a.GetClass() == hitBlood[i]) || RSBX_Data.InList(a, Table().gore) || RSBX_Gore.IsGore(a, n);
			if (!gore) continue;
			// a death beats a hit
			double score = d - hitDied[i] * 64.0;
			if (score < bd) { bd = score; best = i; }
		}
		if (best >= 0)
		{
			int t = hitTier[best];
			if (rsbx_tiergore && t >= 2)
			{
				a.A_SetTranslation(RSBX_Gore.TierTrans(t));
				if (gwA.Size() < 160) { gwA.Push(a); gwTier.Push(t); gwAge.Push(0); }
			}
			return;
		}
	}

	void RememberHit(Actor a, bool died)
	{
		int t = TierOf(a);
		hitA.Push(a); hitT.Push(Level.maptime); hitTier.Push(t); hitDied.Push(died ? 1 : 0);
		hitX.Push(a.pos.x); hitY.Push(a.pos.y); hitZ.Push(a.pos.z + a.height * 0.5); hitR.Push(a.radius);
		hitBlood.Push(a.GetBloodType(0));
	}

	override void WorldThingDied(WorldEvent e)
	{
		let a = e.Thing;
		if (!a || !rsbx_on) return;
		if (IsBarrel(a)) { Blast(a.pos + (0, 0, a.height * 0.5), BlastSize(a, 1), 1); return; }
		if (!a.bIsMonster || a.player) return;
		RememberHit(a, true);
		int t = hitTier[hitTier.Size() - 1];
		if (rsbx_burst && t >= 2) RSBX_Gore.Burst(t, a.pos + (0, 0, a.height * 0.5), a.height);
		if (!rsbx_chain) return;
		bool big = t >= 10 || a.bBoss || RSBX_Data.InList(a, Table().big);
		if (!big)
		{
			let mb = Boss();
			if (mb && mb.GetInt("wasboss", "", 0, 0, a) == 1) big = true;
		}
		if (big) RSBX_ChainDeath.Go(a, ChainArt(), t);
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!rsbx_on) return;
		let a = e.Thing;
		if (a && a.bIsMonster && !a.player && a.health > 0 && rsbx_tiergore) RememberHit(a, false);
		// (2026-12-15, owner: "a rocket explosion when i jump") explosion DAMAGE no longer makes a blast: any mod that
		// pushes or hurts with an explosion (a jump, a stomp, a ground pound) set one off at the player in Doom's rocket
		// art. Blasts come only from a barrel dying and an explosive missile going off.
	}

	override void WorldTick()
	{
		int now = Level.maptime;
		// missiles that went off: their own Death frames come with the blast
		for (int i = missiles.Size() - 1; i >= 0; i--)
		{
			let m = missiles[i];
			if (!m) { missiles.Delete(i); continue; }
			let d = m.FindState("Death");
			bool gone = !m.bMissile || (d && m.InStateSequence(m.CurState, d));
			if (gone)
			{
				Blast(m.pos, BlastSize(m, 2), 2, RSBX_Frames.FromState(d ? d : m.CurState, m.Scale));
				missiles.Delete(i);
			}
		}
		// blasts whose art has had 2 tics to appear
		for (int i = pT.Size() - 1; i >= 0; i--)
		{
			if (now - pT[i] < 2) continue;
			Resolve(i);
			pT.Delete(i); pX.Delete(i); pY.Delete(i); pZ.Delete(i); pSize.Delete(i); pKind.Delete(i); pFr.Delete(i);
		}
		// forget what is old
		for (int i = fxT.Size() - 1; i >= 0; i--) if (now - fxT[i] > 4 || !fxA[i]) { fxT.Delete(i); fxA.Delete(i); }
		for (int i = rT.Size() - 1; i >= 0; i--)
			if (now - rT[i] > SAME_TICS) { rT.Delete(i); rX.Delete(i); rY.Delete(i); rZ.Delete(i); }
		for (int i = hitT.Size() - 1; i >= 0; i--)
		{
			if (now - hitT[i] <= HIT_TICS) continue;
			hitA.Delete(i); hitT.Delete(i); hitTier.Delete(i); hitDied.Delete(i);
			hitX.Delete(i); hitY.Delete(i); hitZ.Delete(i); hitR.Delete(i); hitBlood.Delete(i);
		}
		GoreTick(now);
		DownTick();
		if (rsbx_on && rsbx_showcase) ShowTick();
		else if (showT >= 0) ShowStop();
	}

	// tier gore: its power, a puff every 3 tics for 2 seconds while the piece is still there and near a player
	void GoreTick(int now)
	{
		if ((now % 3) != 0) return;
		for (int i = gwA.Size() - 1; i >= 0; i--)
		{
			let a = gwA[i];
			gwAge[i] += 3;
			if (!a || gwAge[i] > 70 || !rsbx_on || !rsbx_tiergore) { gwA.Delete(i); gwTier.Delete(i); gwAge.Delete(i); continue; }
			if (NearestPlayer(a.pos, 1536) < 0) continue;
			RSBX_Gore.Power(gwTier[i], a.pos + (0, 0, min(a.height * 0.5, 8.0)), gwAge[i]);
		}
	}

	// ------------------------------------------------------------------------------------------------ Showcase
	// Every 10 s, near each player: a blast ahead, a tier monster's death burst (the next tier each cycle) beside it, then a
	// chain death off to the side, then a DOWN with a 4 s clock, then the revive (soulsphere; megasphere every third time;
	// every fourth time the DOWN fails instead). A real DOWN (RSQ SlowMo) is never touched: that player sits it out.
	const SHOW_CYCLE = 350;
	Vector3 showAt;

	static Vector3 RoomSpot(Actor pmo, double ang, double want, double z)
	{
		FLineTraceData d;
		double dist = want;
		if (pmo.LineTrace(ang, want + 48, 0, TRF_THRUACTORS, 32, 0, 0, d)) dist = clamp(d.Distance - 48, 64, want);
		return pmo.Vec3Angle(dist, ang, z);
	}

	void ShowTick()
	{
		showT++;
		int ph = showT % SHOW_CYCLE;
		int cyc = showT / SHOW_CYCLE;
		int tier = 2 + cyc % 12;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || svDown[pn]) continue;
			let pmo = players[pn].mo;
			if (!pmo || pmo.health <= 0) continue;
			if (ph == 20)
			{
				double side = (cyc & 1) ? 25.0 : -25.0;
				showAt = RoomSpot(pmo, pmo.angle + side, 256, 32);
				Blast(showAt, 1.0, 1);
			}
			if (ph == 50 && rsbx_burst)
			{
				Vector3 at = RoomSpot(pmo, pmo.angle + ((cyc & 1) ? -18.0 : 18.0), 200, 28);
				RSBX_Gore.Burst(tier, at, 56);
			}
			if (rsbx_tiergore && ph > 50 && ph < 110 && (ph % 3) == 0)
				RSBX_Gore.Power(tier, RoomSpot(pmo, pmo.angle + ((cyc & 1) ? -18.0 : 18.0), 200, 4), ph - 50);
			if (ph == 110 && rsbx_chain)
			{
				Vector3 at = RoomSpot(pmo, pmo.angle + ((cyc & 1) ? 20.0 : -20.0), 224, 0);
				RSBX_ChainDeath.At(at, 24, 64, ChainArt(), tier);
			}
			else if (ph == 160)
			{
				fakeDown[pn] = true;
				fakeLeft[pn] = 4 * 35 + 30;
				DownStart(pn);
			}
			else if (ph == 300 && fakeDown[pn])
			{
				if (cyc % 4 == 3) DownFail(pn);
				else DownUp(pn, (cyc % 3 == 2) ? "top" : "middle");
			}
		}
	}

	void ShowStop()
	{
		showT = -1;
		for (int pn = 0; pn < MAXPLAYERS; pn++) fakeDown[pn] = false;
	}

	// ------------------------------------------------------------------------------------------------ the DOWN
	clearscope bool IsDown(int pn) const { return pn >= 0 && pn < MAXPLAYERS && (svDown[pn] || fakeDown[pn]); }
	clearscope int DownLeft(int pn) const { return fakeDown[pn] ? fakeLeft[pn] : svLeft[pn]; }

	void DownTick()
	{
		let sm = SlowMo();
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn]) continue;
			svDown[pn] = sm && sm.GetInt("down", "", pn) == 1;
			svLeft[pn] = svDown[pn] ? sm.GetInt("down.left", "", pn) : -1;
			if (fakeDown[pn])
			{
				fakeLeft[pn]--;
				if (fakeLeft[pn] <= 0) { fakeDown[pn] = false; DownFail(pn); }
			}
		}
	}

	void DownStart(int pn)
	{
		if (pn < 0 || pn >= MAXPLAYERS) return;
		svDown[pn] = true;
	}

	void DownUp(int pn, String tier)
	{
		if (pn < 0 || pn >= MAXPLAYERS || !playeringame[pn]) return;
		svDown[pn] = false;
		fakeDown[pn] = false;
		if (!rsbx_on || !rsbx_revive) return;
		double k = tier == "top" ? 1.5 : (tier == "middle" ? 1.15 : 0.85);
		upTic[pn] = Level.maptime;
		upK[pn] = k;
		RSBX_ReviveBurst.Go(pn, k);
	}

	void DownFail(int pn)
	{
		if (pn < 0 || pn >= MAXPLAYERS) return;
		svDown[pn] = false;
		fakeDown[pn] = false;
		if (rsbx_on && rsbx_down) failTic[pn] = Level.maptime;
	}

	// ------------------------------------------------------------------------------------------------ rig test events
	override void NetworkProcess(ConsoleEvent e)
	{
		int pn = e.Player;
		if (pn < 0 || pn >= MAXPLAYERS || !playeringame[pn]) return;
		let pmo = players[pn].mo;
		if (!pmo) return;
		if (e.Name ~== "rsbx_test_blast") Blast(pmo.Vec3Angle(200, pmo.angle, 32), 1.0, 1);
		else if (e.Name ~== "rsbx_test_down")
		{
			if (fakeDown[pn]) fakeDown[pn] = false;
			else { fakeDown[pn] = true; fakeLeft[pn] = 9 * 35; DownStart(pn); }
		}
		else if (e.Name ~== "rsbx_test_up") DownUp(pn, "top");
		else if (e.Name ~== "rsbx_test_fail") DownFail(pn);
		else if (e.Name ~== "rsbx_test_chain") RSBX_ChainDeath.At(pmo.Vec3Angle(200, pmo.angle, 0), 24, 64, ChainArt(), 10);
	}

	// ------------------------------------------------------------------------------------------------ the screen (ui)
	override void RenderOverlay(RenderEvent e)
	{
		// the pass is the renderer's, not the level's: a new handler (a new map, a load) starts by turning it off
		if (!ppSeen) { ppSeen = true; ppOn = false; PPShader.SetEnabled("RSBX_Grade", false); }
		int cp = consoleplayer;
		double now = Level.maptime + e.FracTic;
		double ms = MSTimeF();
		double dt = uiLastMs > 0 ? clamp((ms - uiLastMs) / 1000.0, 0.0, 0.1) : 0.0;
		uiLastMs = ms;

		double flash = 0, age = 0, drain = 0, pulse = 0, up = 0, upAge = 0, fail = 0;
		if (rsbx_on)
		{
			if (rsbx_flash && flashTic > -9999)
			{
				age = now - flashTic;
				if (age >= 0 && age < 24)
				{
					double d = (e.ViewPos - flashPos).Length();
					double near = clamp(1.0 - (d - 192.0) / 1600.0, 0.0, 1.0);
					flash = flashPower * near * exp(-age / 6.0) * 0.55;
				}
			}
			bool down = IsDown(cp);
			double target = (down && rsbx_down) ? 0.7 : 0.0;
			double rate = target > uiDrain ? 2.0 : 4.0;
			uiDrain += clamp(target - uiDrain, -rate * dt, rate * dt);
			drain = uiDrain;
			if (down && rsbx_down)
			{
				int left = DownLeft(cp);
				// lub-dub: once a second, twice a second in the last 3 seconds
				if (left >= 0)
				{
					int per = left < 105 ? 17 : 35;
					double ph = (per - 1 - (left % per)) / double(per);
					pulse = exp(-ph * 14.0) + (ph > 0.22 ? 0.65 * exp(-(ph - 0.22) * 14.0) : 0.0);
				}
			}
			double ua = now - upTic[cp];
			if (rsbx_revive && ua >= 0 && ua < 45) { up = 0.6 * exp(-ua / 12.0) * min(1.0, upK[cp]); upAge = ua; }
			double fa = now - failTic[cp];
			if (rsbx_down && fa >= 0 && fa < 70) fail = 0.85 * exp(-fa / 22.0);
		}
		else uiDrain = 0;

		bool any = flash > 0.003 || drain > 0.003 || up > 0.003 || fail > 0.003;
		if (!any)
		{
			if (ppOn) { PPShader.SetEnabled("RSBX_Grade", false); ppOn = false; }
			return;
		}
		PPShader.SetUniform1f("RSBX_Grade", "sxFlash", flash);
		PPShader.SetUniform1f("RSBX_Grade", "sxAge", age);
		PPShader.SetUniform1f("RSBX_Grade", "sxDrain", drain);
		PPShader.SetUniform1f("RSBX_Grade", "sxPulse", pulse);
		PPShader.SetUniform1f("RSBX_Grade", "sxUp", up);
		PPShader.SetUniform1f("RSBX_Grade", "sxUpAge", upAge);
		PPShader.SetUniform1f("RSBX_Grade", "sxFail", fail);
		if (!ppOn) { PPShader.SetEnabled("RSBX_Grade", true); ppOn = true; }
	}
}
