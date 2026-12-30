// ============================================================================
// RSQ Optimization: ALIENS ERADICATION, WHAT ONLY IT DOES (2026-12-30; the owner: "alience is a good candidate for a deeper pass?",
// "Build it"). Known by its box, as in parents_rests.zs. In any other game this file is one look, once.
//
// 1. SIGNALS (Skip Unheard Signals, rsqgo_ae_signals). Every step or two an alien (a droid, a marine, a predator) makes an AlienTarget:
//    a blast of 2 that searches 900 units for marines and turrets, whose Pain then sends them hunting. All else in reach is searched
//    through too, to no end. Here one that nobody can hear is taken away before it goes off. HEARD: something that would lose a point
//    by it (its own damage factor asked, the engine's own reach: 2 falls to nothing at 450), or would splash, or a line that can be
//    broken. When in doubt it goes off as the game has it. Nothing random is drawn either way.
// 2. ACID AND SMALL BITS (Light Blood And Sparks, rsqgo_lfx_blood; flecks.zs). The acid that harms (FlyingAcid1) is never touched.
//    The harmless drops of a big splash, the big drops that shed others, and the smallest bits of meat fly as light sprites: the bits
//    bounce as the engine bounces them, turn back at a wall and lie as long as before.
// ============================================================================

extend class RSQGO_Manager
{
	const AE_SIG = 1;               // to 4: which of AeSigName
	const AE_DROP = 8;
	const AE_BIG = 16;
	const AE_BIT = 32;
	const AE_SIGFAR = 450.0;        // a point is left of the blast's 2 this far out
	const AE_OLDFAR = 900.0;        // the old way of reckoning (barrels) leaves one to its edge
	transient int aeSeen;           // 0 not looked, 1 not this game, 2 it is
	transient Map<Name, int> aeKind;
	transient Map<Name, int> aeEar; // class -> 1 + bits: 1 << type a point reaches it, 16 << type two do
	transient Array<Actor> aeHear;
	transient bool aeListed;
	transient int aeSwept, aeLines; // aeLines: 0 not looked, 1 none can be broken, 2 some can
	transient int aeStatGone, aeStatHeard;

	static Name AeSigName(int i) { return i == 0 ? 'AlienTarget' : i == 1 ? 'DroidTarget' : i == 2 ? 'PredatorTarget' : 'MarineTarget'; }

	private bool AeHere()
	{
		if (!aeSeen)
		{
			Name n = RSQGO_ParentsRests.AE_MARK[0];
			Class<Actor> c = n;
			aeSeen = c ? 2 : 1;
			if (c)
			{
				for (int i = 0; i < 4; i++) aeKind.Insert(AeSigName(i), AE_SIG + i);
				aeKind.Insert('FlyingAcidFake', AE_DROP);
				aeKind.Insert('FlyingAcidBig1', AE_BIG); aeKind.Insert('FlyingAcidBig2', AE_BIG);
				static const Name bits[] = { 'XenoBit1', 'XenoBit2', 'XenoBit3', 'XenRBit1', 'XenRBit2', 'XenRBit3', 'HumanBit1', 'HumanBit2', 'HumanBit3' };
				for (int i = 0; i < bits.Size(); i++) aeKind.Insert(bits[i], AE_BIT);
			}
		}
		return aeSeen == 2;
	}

	// WorldThingSpawned (upkeep.zs), before its first tic. True: it is gone
	private bool AeSpawned(Actor a)
	{
		if (!AeHere()) return false;
		int k = aeKind.GetIfExists(a.GetClassName());
		if (!k) { if (aeListed) AeListen(a); return false; }
		if (k <= 4)
		{
			if (!rsqgo_ae_signals) return false;
			if (AeHeard(a, k - AE_SIG)) { aeStatHeard++; return false; }
			aeStatGone++;
			a.Destroy();
			return true;
		}
		if (!rsqgo_lfx_blood || a.TID != 0 || level.maptime <= 2) return false;
		if (k != AE_BIT && rsqgo_lfx_unseen && !LfSeen(a, 0)) { a.Destroy(); lfStatDrop++; return true; }
		if (!(k == AE_BIG ? AeBig(a) : k == AE_BIT ? AeBit(a) : FlFly(a))) return false;
		a.Destroy();
		return true;
	}

	// ---- who can hear
	private void AeListen(Actor a)
	{
		if (a.bMissile || a is 'Inventory') return;
		if (!(a.bShootable || a.bIsMonster || a.player || a is 'SwitchableDecoration')) return;
		Name n = a.GetClassName();
		int e = aeEar.GetIfExists(n);
		if (!e)
		{
			e = 1;
			for (int i = 0; i < 4; i++)
			{
				if (a.ApplyDamageFactor(AeSigName(i), 1) != 0) e |= 2 << i;
				if (a.ApplyDamageFactor(AeSigName(i), 2) != 0) e |= 32 << i;
			}
			aeEar.Insert(n, e);
		}
		if (e > 1) aeHear.Push(a);
	}

	private void AeList()
	{
		aeListed = true;
		aeHear.Clear();
		let it = ThinkerIterator.Create('Actor');
		Actor a;
		while (a = Actor(it.Next())) AeListen(a);
		aeLines = 1;
		for (int i = 0; i < level.Lines.Size(); i++) if (level.Lines[i].Health > 0) { aeLines = 2; break; }
		for (int i = 0; i < level.Sectors.Size() && aeLines == 1; i++)
			if (level.Sectors[i].healthfloor > 0 || level.Sectors[i].healthceiling > 0) aeLines = 2;
	}

	private bool AeHeard(Actor s, int type)
	{
		if (!aeListed) AeList();
		if (aeLines == 2) return true;
		let td = s.GetFloorTerrain();
		if (td && td.Splash >= 0) return true;
		if (level.maptime - aeSwept >= 35 || level.maptime < aeSwept)       // what is gone leaves the list once a second
		{
			aeSwept = level.maptime;
			int w = 0;
			for (int i = 0; i < aeHear.Size(); i++) if (aeHear[i] && !aeHear[i].bDestroyed) aeHear[w++] = aeHear[i];
			aeHear.Resize(w);
		}
		for (int i = 0, n = aeHear.Size(); i < n; i++)
		{
			let t = aeHear[i];
			if (!t || !t.bShootable) continue;
			Vector2 d = level.Vec2Diff(s.pos.xy, t.pos.xy);
			double far = max(abs(d.x), abs(d.y)) - t.radius;
			if (far > AE_OLDFAR) continue;
			if (t.bOldRadiusDmg) return true;
			if (far > AE_SIGFAR) continue;
			int e = aeEar.GetIfExists(t.GetClassName());
			if (e & (2 << type) || (far <= 1 && e & (32 << type))) return true;
		}
		return false;
	}

	// ---- FlyingAcidBig1, 2: five tics a frame, a harmless drop at each, and then it is gone
	private bool AeBig(Actor a)
	{
		State st = a.SpawnState;
		int n = 0;
		while (st && st.Tics == 5 && n < 32) { n++; st = st.NextState; }
		Name dn = 'FlyingAcidFake2';
		Class<Actor> dc = dn;
		if (!n || !dc) return false;
		if (!flSetOf.GetIfExists(dn)) { let d = GetDefaultByType(dc); FlSetNew(dn, d.SpawnState, d.FindState('Death')); }
		if (flSetOf.GetIfExists(dn) <= 0) return false;
		int had = flNew.Size();
		if (!FlFly(a)) return false;
		if (flNew.Size() > had) { flNew[had].shed = n; flNew[had].gOwn = a.Gravity; }
		return true;
	}

	private void AeShed(RSQGO_Fleck f)
	{
		Name dn = 'FlyingAcidFake2';
		Class<Actor> dc = dn;
		let d = GetDefaultByType(dc);
		int s = flSetOf.GetIfExists(dn) - 1;
		double an = Rand01() * 360, pi = Rand01() * 90, g = d.Gravity * f.g / max(0.001, f.gOwn);
		let p = FlMake(flTex[flS0[s]], flBright[flS0[s]], f.Pos + (0, 0, 1), (cos(an) * cos(pi) * d.Speed, sin(an) * cos(pi) * d.Speed, sin(pi) * d.Speed - g * 0.5), d.Alpha, d.Scale, d.GetRenderStyle(), f.Translation);
		if (p) { p.set = s; p.g = g; p.fz = f.fz; p.sec = f.sec; }
	}

	// ---- a small bit of meat
	private bool AeBit(Actor a)
	{
		flMost = 320;                   // it lies 268 tics
		int s = FlSetFor(a);
		flMost = 0;
		if (s < 0 || !flDN[s]) return false;
		int had = flNew.Size();
		if (!FlFly(a)) return false;
		if (flNew.Size() <= had) return false;      // no room for one more sprite: the game's own
		let f = flNew[had];
		f.bounce = a.BounceFactor;
		f.wall = 100000;
		FLineTraceData t;
		if (a.vel.xy.Length() > 0.1 && a.LineTrace(VectorAngle(a.vel.x, a.vel.y), 512, 0, TRF_THRUACTORS, a.height * 0.5, 0, 0, t) && t.HitType == TRACE_HitWall) f.wall = max(0, t.Distance - 2);
		return true;
	}
}
