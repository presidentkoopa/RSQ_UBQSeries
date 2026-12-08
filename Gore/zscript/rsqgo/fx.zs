// ============================================================================
// RSQ FX inside RSQ Gore -- PHASE 1: bullet impacts (Gore/README.md "RSQ FX"; the table: generated/fx_takeover_table.txt).
//
// WHAT IT REPLACES. Every surface a bullet hits, BD's HitPuff spawns a RicoChet, which spawns 10-14 actors: smoke,
// flares, sparks, two bullet-hole "detectors" (one falls to the floor, one flies up to the ceiling; where one lands it
// shows BD's bullet-hole model for 2000 tics), an under-water checker, and on a floor an ACS script that tests the
// floor texture for BD's liquid splashes.
//
// WHAT IT DOES INSTEAD. RSQ Gore's manager takes RicoChet over by name (RSQGO_K_RicoChet, fx_cards.zs) and replays it
// in the one tic it spawns (RunImpact), from cards generated from BD's own states (Gore/tools/gen_fx.py):
//   - A_CheckFloor as BD's (our card has RicoChet's flags and radius, so its floorz is RicoChet's);
//   - on a floor, BD's BDCheckFloorType (SPLASH.acs) becomes a direct test of the card's floor texture against BD's
//     list, in the script's order: the same liquid, grass and sand branches, no ACS;
//   - one branch, with BD's odds (A_Jump); its frames are a TRACK on RSQ Gore's VisualThinker (RSQGO_VT), its children
//     RSQ Gore child cards (Process: flight, tracks, splashes), all on BD's tics;
//   - the bullet holes: BD's detector flight is computed once (spawn offsets, gravity, ThrustThingZ, Spawn life: move,
//     then gravity, as the engine; measured on the rig 2026-12-03) against the floor / ceiling a probe of the
//     detector's radius finds; where BD's would land, one parked, never-ticking model actor of ours (RSQFX_Mark*, BD's
//     model through MODELDEF.fx, BD's scale and alpha) shows from BD's tic for BD's 2000 tics; past rsqgo_fx_marks
//     marks the oldest goes;
//   - children that must stay BD's actors (MODELDEF-drawn splash waves and ricochet sparks, DirtChunk2's inventory
//     timer) are spawned by BD's own call with BD's arguments (RSQFX_Jobs.Run), from where and on the tic BD's
//     RicoChet would have made it (the card on tic 0, an RSQFX_Deferred after); UnderwaterHitPuff only where water is
//     possible (it does nothing elsewhere);
//   - BD's sound (ricochet/hit) on BD's tic. BD's HitPuff, its decal and its damage are untouched (HitPuff stays BD's).
//
// TWO TIERS (as RSQ Gore). The branch pick uses random[RSQFX_Play] when the branches differ in an actor (a mark, a BD
// actor), else the cosmetic xorshift; marks and BD actors are decided by geometry and server cvars (every machine
// agrees); tracks are per machine (Accept: the live cap, distance density, Spray And Mist).
// ============================================================================

extend class RSQGO_Data
{
	const K_IMPACT = 3;
	enum EFxCtx { FX_AIR, FX_FLOOR }

	int fxC0;                       // the first RSQ FX card (cards before it are RSQ Gore's own)
	Array<int> cRoot;               // per card: its root index, -1 (FxPost)

	// roots
	Array<int> rCard;
	Array<int> rB0;
	Array<int> rBN;
	// branches
	Array<int> bCtx;
	Array<int> bFt;                 // the floor type (FxFloorTex), -1 any / the default floor
	Array<double> bW;
	Array<bool> bPlay;              // picked by random[RSQFX_Play] (the branches differ in an actor)
	Array<int> bVar;                // its track (vW index), -1 none
	Array<int> bX0;
	Array<int> bXN;
	Array<int> bM0;
	Array<int> bMN;
	Array<int> bJ0;
	Array<int> bJN;
	Array<int> bS0;
	Array<int> bSN;
	// a branch's child cards
	Array<int> xTic;
	Array<int> xCard;
	Array<int> xMode;
	Array<int> xCount;
	Array<int> xInterval;
	Array<int> xFlags;
	Array<double> xR;               // NR per child
	// a branch's marks: the tic BD's detector spawns, its type, A_SpawnItemEx offsets and velocity (6 per mark)
	Array<int> mTic;
	Array<int> mType;
	Array<double> mOff;
	// a branch's BD-actor jobs (RSQFX_Jobs.Run) and sounds
	Array<int> jbTic;
	Array<int> jbJob;
	Array<int> sTic;
	Array<String> sName;
	// BD's floor-type list (SPLASH.acs BDCheckFloorType), in its order
	Array<TextureID> ftTex;
	Array<int> ftType;
	// mark types (BD's DetectFloorBullet / DetectCeilBullet)
	Array< Class<Actor> > mtCls;
	Array<int> mtLife;
	Array<double> mtGrav;
	Array<double> mtThrust;
	Array<int> mtTTic;
	Array<double> mtHeight;
	Array<int> mtDeath;
	Array<double> mtRadius;
	Array<bool> mtBounce;           // DOOMBOUNCE: the first floor contact bounces, the next one is its Death
	Array<double> mtBF;

	// ---- the generated half (fx_cards.zs BuildFx) calls these
	// per RSQ FX card (index c - fxC0): its group (1 bullet impacts, 2 decorations, 3 combat), for a decoration card how
	// it plays (1 one-shot where it spawns, while in sight; 2 a still loop an emitter shows while in sight) and flags
	// (FXF_EXACT: every track plays, never thinned -- cCat C_EXACT; FXF_COMBAT: its tracks play in a fight)
	const C_EXACT = 9;              // a card category (beside ECat): emit.zs Accept takes every track of it
	enum EFxFlags { FXF_EXACT = 1, FXF_COMBAT = 2 }
	Array<int> cFxGroup;
	Array<int> cFxDecor;
	Array<int> cFxFlags;
	Map<String, bool> fxDecorFrom;  // "<card> <class lower>": a decoration whose idle spawn of the card is sight culled
	// BD's random way out of a loop (TinyBurningPiece), per track (vW index): chance of 256, first pass, pass, tail tics
	Map<int, int> fxExitOf;         // track -> index into the four below
	Array<int> fxExChance;
	Array<int> fxExT1;
	Array<int> fxExPer;
	Array<int> fxExTail;

	// A track's frame: BD's own sprite lump (fx_cards.py bd_lumps), as BD's actor finds it
	private void FxTex(String lump)
	{
		TextureID t = TexMan.CheckForTexture(lump, TexMan.Type_Sprite);
		if (!t.IsValid()) t = TexMan.CheckForTexture(lump, TexMan.Type_Any);
		tTex.Push(t);
	}

	private void FxCardInfo(int group, int decor, int flags = 0)
	{
		cFxGroup.Push(group);
		cFxDecor.Push(decor);
		cFxFlags.Push(flags);
	}

	private void FxDecorBase(String cls)
	{
		fxDecorFrom.Insert(String.Format("%d %s", cName.Size() - 1, cls.MakeLower()), true);
	}

	private void FxVarExit(int chance, int t1, int per, int tail)
	{
		fxExitOf.Insert(vW.Size() - 1, fxExChance.Size());
		fxExChance.Push(chance);
		fxExT1.Push(t1);
		fxExPer.Push(per);
		fxExTail.Push(tail);
	}

	int FxDecorKind(int c) { return (c >= fxC0 && c - fxC0 < cFxDecor.Size()) ? cFxDecor[c - fxC0] : 0; }
	int FxGroup(int c) { return (c >= fxC0 && c - fxC0 < cFxGroup.Size()) ? cFxGroup[c - fxC0] : 0; }
	int FxFlags(int c) { return (c >= fxC0 && c - fxC0 < cFxFlags.Size()) ? cFxFlags[c - fxC0] : 0; }

	// Was this decoration card spawned by one of the decorations that spawn it idle? A_SpawnItemEx and A_SpawnItem set
	// the child's target to its spawner (p_actionfunctions.cpp InitSpawnedItem: "set the target to the originator"; a
	// missile hands on its own shooter instead): anything else -- a rocket's smoke, a fight's flare, ACS -- is not.
	bool FxFromDecor(int c, Actor spawner)
	{
		if (!spawner) return false;
		bool has;
		bool v;
		String n = spawner.GetClassName();
		[v, has] = fxDecorFrom.CheckValue(String.Format("%d %s", c, n.MakeLower()));
		return has;
	}

	// The exit index of track v, or -1.
	int FxExit(int v)
	{
		bool has;
		int i;
		[i, has] = fxExitOf.CheckValue(v);
		return has ? i : -1;
	}

	private void FxFloorTex(String tex, int type)
	{
		// as a map's sectors and BD's ACS resolve it: a textures/ lump of BD's (SLIME01, GRASS1 ...) overrides the IWAD flat
		ftTex.Push(TexMan.CheckForTexture(tex, TexMan.Type_Flat, TexMan.Overridable | TexMan.TryAny));
		ftType.Push(type);
	}

	private void FxMarkType(int type, String cls, int life, double grav, double thrust, int ttic, double height, int death,
		bool bounce, double bf)
	{
		while (mtCls.Size() <= type)
		{
			mtCls.Push(null); mtLife.Push(0); mtGrav.Push(0); mtThrust.Push(0); mtTTic.Push(-1); mtHeight.Push(1);
			mtDeath.Push(0); mtRadius.Push(0); mtBounce.Push(false); mtBF.Push(0);
		}
		mtBounce[type] = bounce; mtBF[type] = bf;
		Class<Actor> c = cls;
		mtCls[type] = c; mtLife[type] = life; mtGrav[type] = grav; mtThrust[type] = thrust; mtTTic[type] = ttic;
		mtHeight[type] = height; mtDeath[type] = death;
		mtRadius[type] = c ? GetDefaultByType(c).radius : 0;
	}

	private void FxRoot()
	{
		rCard.Push(cName.Size() - 1);
		rB0.Push(bW.Size());
		rBN.Push(0);
	}

	private void FxBranch(int ctx, int ft, double w, bool byPlay)
	{
		bCtx.Push(ctx); bFt.Push(ft); bW.Push(w); bPlay.Push(byPlay); bVar.Push(-1);
		bX0.Push(xTic.Size()); bXN.Push(0);
		bM0.Push(mTic.Size()); bMN.Push(0);
		bJ0.Push(jbTic.Size()); bJN.Push(0);
		bS0.Push(sTic.Size()); bSN.Push(0);
		rBN[rBN.Size() - 1]++;
	}

	private void FxTrack(int start, int life, int loopfrom, int loopper)
	{
		bVar[bW.Size() - 1] = PushVar(1, start, life, loopfrom, loopper);
	}

	private void FxKid(int tic, int card, int mode, int count, int interval, int flags,
		double r0, double r1, double r2, double r3, double r4, double r5, double r6, double r7, double r8, double r9,
		double r10, double r11, double r12, double r13)
	{
		xTic.Push(tic); xCard.Push(card); xMode.Push(mode); xCount.Push(max(1, count)); xInterval.Push(interval);
		xFlags.Push(flags);
		xR.Push(r0); xR.Push(r1); xR.Push(r2); xR.Push(r3); xR.Push(r4); xR.Push(r5); xR.Push(r6);
		xR.Push(r7); xR.Push(r8); xR.Push(r9); xR.Push(r10); xR.Push(r11); xR.Push(r12); xR.Push(r13);
		bXN[bW.Size() - 1]++;
	}

	private void FxMark(int tic, int type, double x, double y, double z, double vx, double vy, double vz)
	{
		mTic.Push(tic); mType.Push(type);
		mOff.Push(x); mOff.Push(y); mOff.Push(z); mOff.Push(vx); mOff.Push(vy); mOff.Push(vz);
		bMN[bW.Size() - 1]++;
	}

	private void FxJob(int tic, int job)
	{
		jbTic.Push(tic); jbJob.Push(job);
		bJN[bW.Size() - 1]++;
	}

	private void FxSound(int tic, String snd)
	{
		sTic.Push(tic); sName.Push(snd);
		bSN[bW.Size() - 1]++;
	}

	// After Build: which card is which root.
	void FxPost()
	{
		cRoot.Clear();
		for (int c = 0; c < cName.Size(); c++) cRoot.Push(-1);
		for (int r = 0; r < rCard.Size(); r++) if (rCard[r] >= 0 && rCard[r] < cRoot.Size()) cRoot[rCard[r]] = r;
	}

	// BD's BDCheckFloorType: the first texture of its list the floor has gives the type (-1: none of them)
	int FxFloorType(TextureID tex)
	{
		for (int i = 0; i < ftTex.Size(); i++) if (ftTex[i] == tex) return ftType[i];
		return -1;
	}
}

extend class RSQGO_Manager
{
	// ---- the marks (saved: they are actors; every machine has the same ones)
	Array<RSQFX_Mark> fxMk;
	Array<int> fxMkShow;            // the tic BD's detector would have landed (until then the mark is invisible)
	Array<int> fxMkGone;            // the tic BD's mark would have gone
	int fxMkNext;                   // the earliest show or gone tic still ahead (no walk before it)
	RSQFX_Probe fxProbe;            // the floor / ceiling probe (parked; moved with SetOrigin)

	transient int fxOnTic, fxOnVal;
	transient int fxStatImpacts, fxStatMarks, fxStatJobs, fxStatAvoided, fxStatCombat, fxStatFull, fxStatFight;

	// RSQ FX's switches, read once a tic (CheckReplacement runs on every spawn): bit 1 bullet impacts, bit 2
	// decorations, bit 4 combat (fire, smoke, explosions, trails)
	int FxSwitches()
	{
		if (fxOnTic != level.maptime + 1)
		{
			fxOnTic = level.maptime + 1;
			fxOnVal = (rsqgo_fx_impacts ? 1 : 0) | (rsqgo_fx_decor ? 2 : 0) | (rsqgo_fx_combat ? 4 : 0);
		}
		return fxOnVal;
	}

	bool FxImpactsOn() { return (FxSwitches() & 1) != 0; }
	bool FxDecorOn() { return (FxSwitches() & 2) != 0; }
	bool FxCombatOn() { return (FxSwitches() & 4) != 0; }

	// The one gate for RSQ FX's classes in CheckReplacement: card c is RSQ Gore's own, or an RSQ FX card whose
	// group's switch is on (data.cFxGroup: 1 bullet impacts, 2 decorations, 3 combat). A decoration class that is a
	// combat card too is taken while either switch is on (fx_decor.zs RunDecor picks by its spawner). A new group adds
	// its bit to FxSwitches.
	bool FxAllows(int c)
	{
		if (c < data.fxC0) return true;
		int i = c - data.fxC0;
		int g = i < data.cFxGroup.Size() ? data.cFxGroup[i] : 1;
		int sw = FxSwitches();
		if (g == 3) return (sw & 4) != 0;
		if (g == 2) return (sw & 2) != 0 || ((sw & 4) != 0 && (data.cFxFlags[i] & RSQGO_Data.FXF_COMBAT));
		return (sw & 1) != 0;
	}

	// Room for a combat card's tracks: under half of the live budget (emit.zs PartCap), so RSQ Gore's blood always keeps
	// the other half. Without room the card makes BD's own actor instead: nothing BD shows is ever dropped.
	bool FxRoom()
	{
		CosmeticFrame();
		return live < capNow / 2;
	}

	// The passes of a loop with BD's random way out (fx_cards.py exit_loop): after each pass it leaves with
	// chance/256 (A_Jump: random() < chance), so n >= 1 passes come with odds (1-p)^(n-1) p -- drawn here per pass, the
	// same law, from this machine's cosmetic RNG. The life: the first pass, n-1 whole ones, the tail.
	int FxExitLife(int x)
	{
		let d = data;
		int n = 1;
		double p = d.fxExChance[x] / 256.0;
		while (n < 100000 && Rand01() >= p) n++;
		return d.fxExT1[x] + d.fxExPer[x] * (n - 1) + d.fxExTail[x];
	}

	// BD's own actor for card c, in place of the card actor a (its spawner's pointers, angle, velocity, translation).
	Actor FxSpawnBD(RSQGO_Card a, int c)
	{
		if (!a || c < 0 || c >= data.cBDCls.Size() || !data.cBDCls[c]) return null;
		let b = Actor.Spawn(data.cBDCls[c], a.pos, NO_REPLACE);
		if (!b) return null;
		b.angle = a.angle;
		b.pitch = a.pitch;
		b.vel = a.vel;
		b.target = a.target;
		b.master = a.master;
		b.tracer = a.tracer;
		if (a.Translation) b.Translation = a.Translation;
		return b;
	}

	// ================================================================ a RicoChet
	void RunImpact(RSQGO_Card a, int c)
	{
		let d = data;
		int r = (c >= 0 && c < d.cRoot.Size()) ? d.cRoot[c] : -1;
		if (r < 0 || !a) return;
		fxStatImpacts++;
		// A_CheckFloor (`pos.z <= floorz`), then on a floor BD's floor-type script, as one texture test
		bool onFloor = a.pos.z <= a.floorz;
		int ft = onFloor ? d.FxFloorType(a.floorpic) : -1;
		int ctx = onFloor ? RSQGO_Data.FX_FLOOR : RSQGO_Data.FX_AIR;
		int b = PickFxBranch(r, ctx, ft);
		if (b < 0 && ft >= 0) b = PickFxBranch(r, ctx, -1);
		if (b < 0) return;
		RunFxBranch(a, c, b);
	}

	int PickFxBranch(int r, int ctx, int ft)
	{
		let d = data;
		double sum = 0;
		bool byPlay = false;
		for (int b = d.rB0[r]; b < d.rB0[r] + d.rBN[r]; b++)
		{
			if (d.bCtx[b] != ctx || d.bFt[b] != ft) continue;
			sum += d.bW[b];
			byPlay |= d.bPlay[b];
		}
		if (sum <= 0) return -1;
		double x = (byPlay ? frandom[RSQFX_Play](0, 1) : Rand01()) * sum;
		int last = -1;
		for (int b = d.rB0[r]; b < d.rB0[r] + d.rBN[r]; b++)
		{
			if (d.bCtx[b] != ctx || d.bFt[b] != ft) continue;
			last = b;
			x -= d.bW[b];
			if (x <= 0) return b;
		}
		return last;
	}

	void RunFxBranch(RSQGO_Card a, int c, int b)
	{
		let d = data;
		Vector3 p = a.pos;
		double ang = a.angle;
		// the root's own frames (BD's FX33 / FX34 ...): its track, at its place (NOINTERACTION, no velocity)
		int v = d.bVar[b];
		if (v >= 0 && Accept(p, RSQGO_Data.C_HIT, true))
		{
			vtDepth = 0;
			EmitVar(v, c, p, (0, 0, 0), 0, 0, 0, -1, 0);
		}
		// child cards: RSQ Gore's Process flies each and plays its tracks, from BD's tic
		for (int k = d.bX0[b]; k < d.bX0[b] + d.bXN[b]; k++)
		{
			int child = d.xCard[k];
			if (child < 0) continue;
			for (int i = 0; i < d.xCount[k]; i++)
			{
				int tic = d.xTic[k] + i * d.xInterval[k];
				FxKidAt(k, p, ang);
				fxStatAvoided++;
				Process(child, a, kidPos, kidVel, kidAng, tic, 1, false);
			}
		}
		// the bullet holes
		for (int m = d.bM0[b]; m < d.bM0[b] + d.bMN[b]; m++) PlaceFxMark(a, m);
		// BD's actors, by BD's own call, on BD's tic
		for (int j = d.bJ0[b]; j < d.bJ0[b] + d.bJN[b]; j++)
		{
			fxStatJobs++;
			if (d.jbTic[j] <= 0) RSQFX_Jobs.Run(a, d.jbJob[j]);
			else QueueActor("RSQFX_Deferred", p, (d.jbJob[j], 0, 0), ang, d.jbTic[j]);
		}
		// BD's sound (A_PlaySound: CHAN_BODY, full volume, normal attenuation), on BD's tic
		for (int s = d.bS0[b]; s < d.bS0[b] + d.bSN[b]; s++)
		{
			if (d.sTic[s] <= 0) S_StartSoundAt(p, d.sName[s], CHAN_BODY);
			else PushJob(J_SOUND, d.sTic[s], 0, -1 - s, 0, p, (0, 0, 0), 0, 0, 0, 0, 0, 0, false, 0);
		}
	}

	// Where and how a child card spawns, as BD's call places it (RSQ Gore's KidAt on this branch's child k).
	void FxKidAt(int k, Vector3 p, double pang)
	{
		let d = data;
		int b = k * RSQGO_Data.NR;
		int mode = d.xMode[k];
		if (mode == RSQGO_Data.M_MISSILE)
		{
			int child = d.xCard[k];
			double spd = d.cSpeed[child];
			double h = FxR(b);
			double a = pang + FxR(b + 2);
			double pit = FxR(b + 4);
			double cp = abs(cos(pit));
			kidPos = p + (0, 0, h);
			kidVel = (cos(a) * cp * spd, sin(a) * cp * spd, sin(pit) * spd);
			kidAng = a;
			// P_CheckMissileSpawn moves a missile out of its shooter's radius: RicoChet's is 0, so it does not move
		}
		else if (mode == RSQGO_Data.M_ITEMEX)
		{
			double x = FxR(b), y = FxR(b + 2), z = FxR(b + 4);
			double vx = FxR(b + 6), vy = FxR(b + 8), vz = FxR(b + 10), an = FxR(b + 12);
			int fl = d.xFlags[k];
			double da = (fl & SXF_ABSOLUTEANGLE) ? an : pang + an;
			double s = sin(da);
			double co = cos(da);
			double ox = x * co + y * s;
			double oy = x * s - y * co;
			if (fl & SXF_ABSOLUTEPOSITION) { ox = x; oy = y; }
			kidPos = (p.x + ox, p.y + oy, p.z + z);
			if (fl & SXF_ABSOLUTEVELOCITY) kidVel = (vx, vy, vz);
			else kidVel = (vx * co + vy * s, vx * s - vy * co, vz);
			kidAng = da;
		}
		else
		{
			double dist = FxR(b);
			double zh = FxR(b + 2);
			kidPos = p + (cos(pang) * dist, sin(pang) * dist, zh);
			kidVel = (0, 0, 0);
			kidAng = pang;
		}
	}

	// a child card's random range: cosmetic (child cards never decide an actor)
	double FxR(int b)
	{
		double lo = data.xR[b];
		double hi = data.xR[b + 1];
		return lo == hi ? lo : lo + (hi - lo) * Rand01();
	}

	// ================================================================ bullet holes
	// BD's detector m of this branch, flown as BD's flies (see the header): where it lands, our mark, shown from that
	// tic. The detector's box floor / ceiling (its radius) and their skies come from the probe.
	void PlaceFxMark(RSQGO_Card a, int m)
	{
		let d = data;
		int ty = d.mType[m];
		if (ty < 0 || ty >= d.mtCls.Size() || !d.mtCls[ty]) return;
		int o = m * 6;
		double s = sin(a.angle);
		double co = cos(a.angle);
		double x = d.mOff[o], y = d.mOff[o + 1];
		Vector3 p = (a.pos.x + x * co + y * s, a.pos.y + x * s - y * co, a.pos.z + d.mOff[o + 2]);
		double vz = d.mOff[o + 5];
		if (!fxProbe)
		{
			fxProbe = RSQFX_Probe(Actor.Spawn("RSQFX_Probe", p));
			if (!fxProbe) return;
		}
		if (fxProbe.radius != d.mtRadius[ty]) fxProbe.A_SetSize(d.mtRadius[ty], -1, false);
		fxProbe.SetOrigin(p, false);
		double fz = fxProbe.floorz;
		double cz = fxProbe.ceilingz;
		bool fsky = fxProbe.floorpic == skyflatnum;
		bool csky = fxProbe.ceilingpic == skyflatnum;
		double sg = fxProbe.CurSector ? fxProbe.CurSector.gravity : 1.0;
		double g = d.mtGrav[ty] * level.gravity * sg * 0.00125;
		double h = d.mtHeight[ty];
		int hitT = -1;
		bool ceil = false;
		bool bounce = d.mtBounce[ty];
		double z = p.z;
		// BD's detector, tick by tick, as measured on the rig (2026-12-03, every case of 224 impacts on rig01 and MAP15):
		// P_ZMovement runs while it moves or is off its floor; it moves, and meets its floor within STEP_FLOOR units
		// (then sits on it: a DOOMBOUNCE one bounces once, by its BounceFactor, and dies on the next contact; one without
		// bounce dies there); its top past the ceiling is its ceiling death; else gravity. ThrustThingZ comes in the
		// state, after the tick's move. Where it dies the hole shows (at its floor, or its height under the ceiling).
		for (int t = 0; t <= d.mtLife[ty]; t++)
		{
			if (vz != 0 || z != fz)
			{
				z += vz;
				if (z <= fz + STEP_FLOOR)
				{
					z = fz;
					if (bounce)
					{
						vz = -vz * d.mtBF[ty];
						if (g > 0 && vz < 3) bounce = false;      // AutoOff
					}
					else { hitT = t; break; }
				}
				else if (z + h > cz) { hitT = t; ceil = true; break; }
				else vz -= g;
			}
			if (t == d.mtTTic[ty]) vz += d.mtThrust[ty];
		}
		if (hitT < 0) return;
		if (ceil ? csky : fsky) return;     // a missile that meets a sky is destroyed without its Death
		// a detector whose fall (or rise) runs into a solid actor (a player or monster standing there) stops on it and
		// never lands (rig 2026-12-03: a floor hit beside the player left no hole in BD)
		if (hitT > 0 && FxBlocked(p, d.mtRadius[ty], min(p.z, z), max(p.z, z) + h)) return;
		double mz = ceil ? cz - h : fz;
		let mk = RSQFX_Mark(Actor.Spawn(d.mtCls[ty], (p.x, p.y, mz)));
		if (!mk) return;
		int cap = max(0, rsqgo_fx_marks);
		while (fxMk.Size() >= cap && fxMk.Size() > 0)
		{
			if (fxMk[0]) fxMk[0].Destroy();
			fxMk.Delete(0); fxMkShow.Delete(0); fxMkGone.Delete(0);
		}
		if (cap <= 0) { mk.Destroy(); return; }
		int show = level.maptime + d.mTic[m] + hitT;
		fxMk.Push(mk);
		fxMkShow.Push(show);
		fxMkGone.Push(show + d.mtDeath[ty]);
		mk.bInvisible = show > level.maptime;
		if (fxMkNext <= level.maptime || show < fxMkNext) fxMkNext = max(level.maptime + 1, show);
		fxStatMarks++;
	}

	// A solid, blockmap-linked actor whose box overlaps a detector of radius rad at p.xy between heights z0 and z1.
	bool FxBlocked(Vector3 p, double rad, double z0, double z1)
	{
		let it = BlockThingsIterator.CreateFromPos(p.x, p.y, z0, z1 - z0, rad, false);
		while (it.Next())
		{
			let t = it.thing;
			if (!t || !t.bSolid || t.bNoBlockmap) continue;
			double blockdist = t.radius + rad;
			if (abs(t.pos.x - p.x) >= blockdist || abs(t.pos.y - p.y) >= blockdist) continue;
			if (t.pos.z >= z1 || t.pos.z + t.height <= z0) continue;
			return true;
		}
		return false;
	}

	// Once a tic, before RSQ Gore's own work: marks that show now, marks that go now.
	void FxTick()
	{
		FxDecorTick();              // phase 2 (fx_decor.zs): the loop emitters in and out of sight
		int now = level.maptime;
		if (!fxMk.Size() || now < fxMkNext) return;
		int next = int.Max;
		int w = 0;
		for (int i = 0; i < fxMk.Size(); i++)
		{
			let mk = fxMk[i];
			if (!mk || now >= fxMkGone[i])
			{
				if (mk) mk.Destroy();
				continue;
			}
			if (mk.bInvisible && now >= fxMkShow[i]) mk.bInvisible = false;
			if (mk.bInvisible) next = min(next, fxMkShow[i]);
			next = min(next, fxMkGone[i]);
			if (w != i) { fxMk[w] = mk; fxMkShow[w] = fxMkShow[i]; fxMkGone[w] = fxMkGone[i]; }
			w++;
		}
		int n = fxMk.Size();
		if (w < n) { fxMk.Delete(w, n - w); fxMkShow.Delete(w, n - w); fxMkGone.Delete(w, n - w); }
		fxMkNext = next;
	}

	String FxDebugText()
	{
		String t = "";
		if (fxStatImpacts || fxMk.Size())
			t = String.Format("\cfRSQ FX\c- %d impacts | %d BD spawns avoided | %d marks placed, %d kept | %d BD actors by job",
				fxStatImpacts, fxStatAvoided, fxStatMarks, fxMk.Size(), fxStatJobs);
		fxStatImpacts = fxStatAvoided = fxStatMarks = fxStatJobs = 0;
		if (fxStatCombat || fxStatFull)
		{
			String ct = String.Format("\cfRSQ FX combat\c- %d fire / smoke / trail spawns played as tracks | %d made as BD's actors (no room in the budget)",
				fxStatCombat, fxStatFull);
			t = t == "" ? ct : t .. "\n" .. ct;
		}
		fxStatCombat = fxStatFull = 0;
		String dt = FxDecorDebugText();
		if (dt != "") t = t == "" ? dt : t .. "\n" .. dt;
		return t;
	}
}

// A taken-over RSQ FX class (fx_cards.zs RSQGO_K_<BD class>): finds its card by its BD name, then works as RSQ Gore's
// cards do (PostBeginPlay, gone before it ever ticks). Our cards come after Gore's, so their numbers are not constants.
class RSQFX_Card : RSQGO_Card
{
	override void PostBeginPlay()
	{
		let m = RSQGO_Manager.Get();
		if (m && m.Ready())
		{
			String n = GetClassName();
			n = n.Mid(8);           // "RSQGO_K_"
			bool has;
			int c;
			[c, has] = m.data.byName.CheckValue(n);
			cardNo = has ? c : -1;
			// a combat card with no room left in the live budget: BD's own actor, so nothing is ever missing
			if (has && m.data.FxGroup(c) == 3 && !m.FxRoom())
			{
				m.FxSpawnBD(self, c);
				m.fxStatFull++;
				Destroy();
				return;
			}
			if (has && m.data.FxGroup(c) == 3) m.fxStatCombat++;
		}
		Super.PostBeginPlay();
	}
}

// BD's actor children of a RicoChet after its tic 0: stands where the RicoChet stood, with its angle, and makes BD's
// own calls of one job (vel.x carries the job number; it never moves). RicoChet's flags and radius, so the calls
// place their actors exactly as RicoChet's.
class RSQFX_Deferred : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOINTERACTION
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		RenderStyle "None";
		Radius 0;
		Height 1;
	}

	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		int job = int(vel.x);
		vel = (0, 0, 0);
		RSQFX_Jobs.Run(self, job);
		Destroy();
	}
}

// A bullet hole (BD's DetectFloorBullet / DetectCeilBullet in its Death state): BD's model (MODELDEF.fx), scale and
// alpha. Parked: never ticked, still drawn, still carried by a moving floor (MOVEWITHSECTOR on the floor one). The
// manager shows it on BD's tic and removes it after BD's 2000 tics.
class RSQFX_Mark : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOBLOODDECALS
		+THRUACTORS
		+FORCEXYBILLBOARD
		-SOLID
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		ClearInterpolation();   // (2026-12-08) clear before parking: the engine never clears a parked actor's interpolation (manager.zs SweepParked)
		ChangeStatNum(RSQGO_Manager.STAT_PARKED_ACTOR);
	}
}

// The marks' floor and ceiling probe: an actor of a detector's radius, moved to the point (SetOrigin finds its box
// floor and ceiling as the engine does for BD's detector). Parked, never ticked, never drawn, in no sector list.
class RSQFX_Probe : Actor
{
	Default
	{
		+NOSECTOR
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+NOTELEPORT
		+NOTONAUTOMAP
		+DONTSPLASH
		RenderStyle "None";
		Radius 0;
		Height 1;
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		ClearInterpolation();   // (2026-12-08) clear before parking: the engine never clears a parked actor's interpolation (manager.zs SweepParked)
		ChangeStatNum(RSQGO_Manager.STAT_PARKED_ACTOR);
	}
}
