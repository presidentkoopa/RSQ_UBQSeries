// RSQ FX Lab: Hits -- the handler: what to draw, and when. EXPERIMENTAL (owner 2026-12-14: "feel free to get wild, this
// is an experimental mod anyway"). Nothing links to another mod: RSQ Monsters, RSQ Miniboss, RSQ Melee and RSQ SlowMo
// are asked BY NAME (their services, an inventory class by name); any of them missing just means that effect never
// fires. The recipes (what each effect is made of) are in fx.zs, the boss finale in finale.zs.
//
//   TIER DEATHS    WorldThingDied: RSQMN_RosterService "tier" (the Looks Test's way) -> the tier's own death
//   BOSS FINALE    WorldThingDied: the corpse carries RSQMB_Ward and RSQMB_Service "wasboss" is 1 -> the finale
//   WALL SPLAT     WorldThingDamaged: RSQ Melee's slam (its inflictor RSQ_SplatHit, or the punching player with
//                  DMG_THRUSTLESS 'Melee' damage while the monster's MovementBlockingLine is set) -> a crack decal there
//   EXPLOSIONS     missiles that explode (WorldThingSpawned keeps the explosive ones; WorldTick sees MISSILE cleared,
//                  which P_ExplodeMissile does) and barrels that die (WorldThingDied). Their OWN look (flash, fireball,
//                  fire column, sparks, eroding smoke), never Ground Pound's rocks, cracks and dust ring. NEVER at the
//                  sky (owner 2026-12-14: "what is this sky smoke stuff? i hate it"): a missile that met a sky ceiling,
//                  floor or upper wall, or vanished into one, draws nothing (SkyHit, SkyAt, SkyTrace)
//   HIT SPARKS     WorldThingDamaged: a player's bullet or punch on a tiered monster, at most one a monster each 4 tics
//
// COST: no per-tic search. WorldTick reads SlowMo's scale (one service call) and walks the few live explosive missiles.
// Every piece is one short-lived actor; at most rsqfxh_cap of them at once (the oldest goes); at most DEATHS_A_TIC tier
// deaths (more wait for the next tics, up to MAX_PENDING), BOOMS_A_TIC explosions and SPARKS_A_TIC sparks are drawn
// in one tic.

class RSQFXH_Handler : EventHandler
{
	// the first build shipped every effect On, and the game kept those saved values when the defaults went Off; once,
	// every effect goes back to Off (owner 2026-12-14 16:49: "i already asked you to turn this shit off once")
	void ResetOnce()
	{
		let r = CVar.FindCVar("rsqfxh_reset");
		if (!r || r.GetInt() >= 1) return;
		CVar.FindCVar("rsqfxh_deaths").SetBool(false);
		CVar.FindCVar("rsqfxh_boss").SetBool(false);
		CVar.FindCVar("rsqfxh_splat").SetBool(false);
		CVar.FindCVar("rsqfxh_boom").SetBool(false);
		CVar.FindCVar("rsqfxh_sparks").SetBool(false);
		r.SetInt(1);
	}

	override void WorldLoaded(WorldEvent e) { ResetOnce(); }

	Array<RSQFXH_Bit> live;
	Array<Actor> booms;             // explosive missiles in flight
	Array<int> boomKind;            // 1 explosive, 2 incendiary, 3 a grenade (may go off without leaving MISSILE)
	Array<double> boomX, boomY, boomZ, boomF;   // where each was last tic, and its ground
	Array<double> boomVX, boomVY, boomVZ;       // and its speed (where it was heading when it vanished)
	Array<Actor> sparkMo;           // the hit sparks' rate limit: the last monsters sparked and when
	Array<int> sparkTic;
	Array<int> sparkTier;
	Array<Class<Actor> > kindCls;   // what each missile class was judged (BoomKindOf), so a class is judged once
	Array<int> kindVal;
	Array<Actor> pendMo;            // tier deaths past this tic's budget, drawn on the next tics (a mass kill ripples)
	Array<int> pendTier;
	double clockW;
	int tic, deathsNow, boomsNow, sparksNow;
	Vector3 lastBarrel;
	int lastBarrelTic;

	transient Service roster, miniboss, slowmo;
	transient bool looked;

	const DEATHS_A_TIC = 4;
	const BOOMS_A_TIC = 2;
	const SPARKS_A_TIC = 6;
	const SPARK_GAP = 4;
	const MAX_MISSILES = 48;
	const MAX_PENDING = 24;

	// the tier ladder 2..13 (RSQ Monsters; the Looks Test's TIERRGB)
	static const int TIERRGB[] = {
		0, 0,
		0x50FF50, 0x5A8CFF, 0xC060FF, 0x50F0FF, 0xD09050, 0xFFDC40,
		0xFF7A28, 0xC8C8D2, 0xFF3C32, 0x7A50FF, 0x6A3C8C, 0xFFF0C8 };

	Color TierColor(int t)
	{
		return (t >= 2 && t <= 13) ? Color(255, (TIERRGB[t] >> 16) & 255, (TIERRGB[t] >> 8) & 255, TIERRGB[t] & 255)
			: Color(255, 255, 255, 255);
	}

	// ------------------------------------------------------------------ the other mods, by name
	void Look()
	{
		if (looked) return;
		looked = true;
		roster = FindSvc("RSQMN_RosterService");
		miniboss = FindSvc("RSQMB_Service");
		slowmo = FindSvc("RSQSM_Service");
	}
	static Service FindSvc(Name n)
	{
		let it = ServiceIterator.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}

	int TierOf(Actor mo)
	{
		if (!roster || !mo) return -1;
		return roster.GetInt("tier", "", 0, 0, mo);
	}

	// ------------------------------------------------------------------ pieces and the cap
	void Track(RSQFXH_Bit b)
	{
		int cap = clamp(rsqfxh_cap, 20, 400);
		if (live.Size() >= cap)
		{
			// first drop the ones already gone (a destroyed actor reads as null), then the oldest
			for (int i = live.Size() - 1; i >= 0; i--) if (!live[i]) live.Delete(i);
			while (live.Size() >= cap)
			{
				if (live[0]) live[0].Destroy();
				live.Delete(0);
			}
		}
		live.Push(b);
	}

	// a piece: sprite spr (its RSQFXH_Art frame count nf) at `at`, tpf world tics a frame, scale sc, a render style
	RSQFXH_Bit Piece(Vector3 at, Name spr, int nf, double tpf, double sc, int style = STYLE_Add, double alpha = 1.0)
	{
		let b = RSQFXH_Bit(Actor.Spawn("RSQFXH_Bit", at, NO_REPLACE));
		if (!b) return null;
		b.h = self;
		b.sprite = Actor.GetSpriteIndex(spr);
		b.frame = 0;
		b.nf = max(1, nf);
		b.tpf = max(0.5, tpf);
		b.life = int(ceil(b.nf * b.tpf)) + 1;
		b.scale = (sc, sc);
		b.s0 = b.scale;
		b.A_SetRenderStyle(alpha, style);
		b.a0 = alpha;
		b.grow = 1.0;
		b.fz = b.floorz;
		b.bBright = style == STYLE_Add || style == STYLE_AddShaded;
		Track(b);
		return b;
	}

	// ------------------------------------------------------------------ events
	override void WorldTick()
	{
		Look();
		tic++;
		deathsNow = 0; boomsNow = 0; sparksNow = 0;
		clockW = 1.0;
		if (slowmo)
		{
			int r = slowmo.GetInt("scale", "", 0, 0, null);
			if (r > 0 && r < 1000) clockW = clamp(r / 1000.0, 0.05, 1.0);
		}
		// tier deaths that waited for room (the corpse is still there for a few tics; gone: skipped)
		while (pendMo.Size() > 0 && deathsNow < DEATHS_A_TIC)
		{
			let pm = pendMo[0];
			int pt = pendTier[0];
			pendMo.Delete(0); pendTier.Delete(0);
			if (pm && rsqfxh_on && rsqfxh_deaths) { deathsNow++; TierDeath(pm, pt); }
		}
		// explosive missiles: P_ExplodeMissile clears MISSILE the moment one goes off
		for (int i = booms.Size() - 1; i >= 0; i--)
		{
			let m = booms[i];
			// gone off = gone, or in its Death state. A grenade that only came to rest or stuck to a wall also clears
			// MISSILE (RSQ Grenade's RSQGN_Thrown does), and that is not a blast (owner 2026-12-14 16:48: "explosion and
			// debris before it blows up")
			bool wentOff = !m || (!m.bMissile && m.InStateSequence(m.CurState, m.FindState("Death")));
			if (wentOff)
			{
				// gone off: MISSILE cleared; or gone: a grenade that blew itself away (a rocket into the sky is just gone)
				// never at the sky: a missile into the sky is removed without exploding (GZDoom), and a SKYEXPLODE one
				// clears MISSILE up there; either way nothing is drawn
				bool fire = rsqfxh_on && rsqfxh_boom && boomsNow < BOOMS_A_TIC;
				if (fire && m)
				{
					if (!SkyHit(m)) { boomsNow++; Boom(m.pos, m.floorz, m.ceilingz, boomKind[i] == 2); }
				}
				else if (fire && boomKind[i] == 3)
				{
					Vector3 last = (boomX[i], boomY[i], boomZ[i]);
					Vector3 vel = (boomVX[i], boomVY[i], boomVZ[i]);
					double sp = vel.Length();
					bool sky = SkyAt(last, 16) || SkyAt(last + vel, 16)
						|| (sp > 0.01 && SkyTrace(last, vel / sp, sp * 2 + 24));
					if (!sky) { boomsNow++; Boom(last, boomF[i], boomZ[i] + 128, false); }
				}
				booms.Delete(i); boomKind.Delete(i); boomX.Delete(i); boomY.Delete(i); boomZ.Delete(i); boomF.Delete(i);
				boomVX.Delete(i); boomVY.Delete(i); boomVZ.Delete(i);
				continue;
			}
			boomX[i] = m.pos.x; boomY[i] = m.pos.y; boomZ[i] = m.pos.z; boomF[i] = m.floorz;
			boomVX[i] = m.vel.x; boomVY[i] = m.vel.y; boomVZ[i] = m.vel.z;
		}
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bMissile || !rsqfxh_on || !rsqfxh_boom) return;
		int k = BoomKindOf(m);
		if (k <= 0 || booms.Size() >= MAX_MISSILES) return;
		booms.Push(m);
		boomKind.Push(k);
		boomX.Push(m.pos.x); boomY.Push(m.pos.y); boomZ.Push(m.pos.z); boomF.Push(m.floorz);
		boomVX.Push(m.vel.x); boomVY.Push(m.vel.y); boomVZ.Push(m.vel.z);
	}

	// ------------------------------------------------------------------ the sky: nothing is drawn there
	// a point at (or within tol of) a sky ceiling or sky floor, or outside its sector's heights (in the sky above a
	// sky-to-sky upper wall)
	static bool SkyAt(Vector3 p, double tol)
	{
		Sector s = level.PointInSector(p.xy);
		if (!s) return true;
		double cz = s.ceilingplane.ZatPoint(p.xy);
		double fz = s.floorplane.ZatPoint(p.xy);
		if (s.GetTexture(Sector.ceiling) == skyflatnum && p.z >= cz - tol) return true;
		if (s.GetTexture(Sector.floor) == skyflatnum && p.z <= fz + tol) return true;
		return p.z > cz + 1 || p.z < fz - 1;
	}

	// a two-sided line whose upper part is sky (both ceilings sky): the engine's own sky-wall test (p_trace.cpp)
	static bool SkyLine(Line l)
	{
		return l && l.frontsector && l.backsector && l.frontsector.GetTexture(Sector.ceiling) == skyflatnum
			&& l.backsector.GetTexture(Sector.ceiling) == skyflatnum;
	}

	// a missile that has stopped: did it stop on the sky
	static bool SkyHit(Actor m)
	{
		if (m.BlockingCeiling && m.BlockingCeiling.GetTexture(Sector.ceiling) == skyflatnum) return true;
		if (m.BlockingFloor && m.BlockingFloor.GetTexture(Sector.floor) == skyflatnum) return true;
		if (m.BlockingLine && SkyLine(m.BlockingLine) && m.pos.z + m.height >= min(m.BlockingLine.frontsector.ceilingplane.ZatPoint(m.pos.xy),
			m.BlockingLine.backsector.ceilingplane.ZatPoint(m.pos.xy)) - 2) return true;
		return SkyAt(m.pos, max(m.height, 8.0) + 4);
	}

	// does a short trace from `from` along dir meet the sky within dist (a sky ceiling, floor or sky upper wall)
	static bool SkyTrace(Vector3 from, Vector3 dir, double dist)
	{
		Actor by = null;
		for (int i = 0; i < MAXPLAYERS && !by; i++) if (playeringame[i]) by = players[i].mo;
		if (!by) return false;
		FLineTraceData d;
		by.LineTrace(VectorAngle(dir.x, dir.y), dist, -atan2(dir.z, dir.xy.Length()), TRF_ABSPOSITION | TRF_THRUACTORS,
			from.z, from.x, from.y, d);
		if ((d.HitType == TRACE_HitCeiling || d.HitType == TRACE_HitFloor) && d.HitTexture == skyflatnum) return true;
		if (d.HitType == TRACE_HitWall && d.LinePart == Side.top && SkyLine(d.HitLine)) return true;
		return false;
	}

	// which missiles explode: Brutal Doom's (DamageType Explosive: its Rocket2 family, grenades, the Incendiary
	// Launcher's IncendiaryRocket), Doom's Rocket and Grenade, and anything named a rocket or grenade that is not one of
	// their trails, smoke, casings or shrapnel. 2: the Incendiary Launcher's (fire stays on the ground).
	int BoomKindOf(Actor m)
	{
		Class<Actor> c = m.GetClass();
		int i = kindCls.Find(c);
		if (i < kindCls.Size()) return kindVal[i];
		int v = 0;
		String n = m.GetClassName();
		n = n.MakeLower();
		// RSQ Grenade's own grenades, bomblets and blast pieces have their own explosion: never a second one on top
		if (n.IndexOf("rsqgn_") == 0) { kindCls.Push(c); kindVal.Push(0); return 0; }
		bool named = n.IndexOf("rocket") >= 0 || n.IndexOf("grenade") >= 0 || n.IndexOf("missile") >= 0;
		bool trail = n.IndexOf("smoke") >= 0 || n.IndexOf("trail") >= 0 || n.IndexOf("backblast") >= 0
			|| n.IndexOf("cas") >= 0 || n.IndexOf("shrapnel") >= 0 || n.IndexOf("particle") >= 0 || n.IndexOf("spark") >= 0
			|| n.IndexOf("flare") >= 0 || n.IndexOf("glass") >= 0 || n.IndexOf("decal") >= 0 || n.IndexOf("spawn") >= 0
			|| n.IndexOf("penetrat") >= 0 || n.IndexOf("tracer") >= 0 || n.IndexOf("revenant") >= 0;
		if (!trail && (m.DamageType == 'Explosive' || m is "Rocket" || m is "Grenade" || named)) v = 1;
		if (v == 1 && n.IndexOf("incendiar") >= 0) v = 2;
		else if (v == 1 && n.IndexOf("grenade") >= 0) v = 3;
		kindCls.Push(c);
		kindVal.Push(v);
		return v;
	}

	override void WorldThingDied(WorldEvent e)
	{
		let mo = e.Thing;
		if (!mo || !rsqfxh_on) return;
		Look();
		if (!mo.bIsMonster)
		{
			// barrels: anything named a barrel that dies (Doom's, Brutal Doom's ExplosiveBarrel1, Melee's thrown ones)
			if (!rsqfxh_boom) return;
			String n = mo.GetClassName();
			n = n.MakeLower();
			if (n.IndexOf("barrel") < 0 || n.IndexOf("burning") >= 0) return;
			if (tic - lastBarrelTic < 3 && (mo.pos - lastBarrel).Length() < 32) return;
			lastBarrel = mo.pos; lastBarrelTic = tic;
			if (boomsNow < BOOMS_A_TIC) { boomsNow++; Boom(mo.pos + (0, 0, mo.height * 0.4), mo.floorz, mo.ceilingz, false); }
			return;
		}
		int t = TierOf(mo);
		if (rsqfxh_boss && IsBoss(mo)) Finale(mo, t);
		if (rsqfxh_deaths && t >= 2 && t <= 13)
		{
			if (deathsNow < DEATHS_A_TIC) { deathsNow++; TierDeath(mo, t); }
			else if (pendMo.Size() < MAX_PENDING) { pendMo.Push(mo); pendTier.Push(t); }
		}
	}

	bool IsBoss(Actor mo)
	{
		if (!miniboss) return false;
		String wn = "RSQMB_Ward";             // the cheap first test RSQ Miniboss asks for (service.zs "bossfor")
		Class<Inventory> wc = wn;
		if (!wc || !mo.FindInventory(wc)) return false;
		return miniboss.GetInt("wasboss", "", 0, 0, mo) == 1;
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		let mo = e.Thing;
		if (!mo || !rsqfxh_on || !mo.bIsMonster) return;
		let src = e.DamageSource;
		if (!src || !src.player) return;
		if (rsqfxh_splat && e.DamageType == 'Melee' && IsSplat(e)) WallSplat(mo);
		if (!rsqfxh_sparks || e.DamageIsRadius || sparksNow >= SPARKS_A_TIC) return;
		if (e.DamageType == 'Fire' || e.DamageType == 'Explosive' || e.DamageType == 'Slime' || e.DamageType == 'Drowning') return;
		// rate limit: one spark a monster each SPARK_GAP tics
		for (int i = 0; i < sparkMo.Size(); i++)
		{
			if (sparkMo[i] == mo)
			{
				if (tic - sparkTic[i] < SPARK_GAP) return;
				sparkTic[i] = tic;
				sparksNow++;
				HitSpark(mo, e.Inflictor, src, sparkTier[i]);
				return;
			}
		}
		Look();
		int t = TierOf(mo);
		if (t < 2 || t > 13) t = 0;          // remembered too: an untiered monster is not asked again for SPARK_GAP tics
		if (sparkMo.Size() >= 24) { sparkMo.Delete(0); sparkTic.Delete(0); sparkTier.Delete(0); }
		sparkMo.Push(mo); sparkTic.Push(tic); sparkTier.Push(t);
		sparksNow++;
		HitSpark(mo, e.Inflictor, src, t);
	}

	// RSQ Melee's Wall Splat (Melee/zscript/rsqml/splat.zs RSQ_Splat.Slam): the slam is paid through an RSQ_SplatHit
	// (the glove's claim) or, with no glove, by the punching player with DMG_THRUSTLESS; either way it lands while the
	// monster's MovementBlockingLine still names the wall it hit.
	bool IsSplat(WorldEvent e)
	{
		let mo = e.Thing;
		if (!mo.MovementBlockingLine) return false;
		if (e.Inflictor && e.Inflictor.GetClassName() == 'RSQ_SplatHit') return true;
		return e.Inflictor == e.DamageSource && (e.DamageFlags & DMG_THRUSTLESS) != 0;
	}
}
