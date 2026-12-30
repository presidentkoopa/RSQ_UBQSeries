// ============================================================================
// RSQ Optimization: BLOOD, ACID AND SPARKS IN SIGHT, DRAWN AS LIGHT SPRITES (Light Blood And Sparks, rsqgo_lfx_blood), AND
// IDLE MONSTERS FAR AWAY (Rest Idle Monsters, rsqgo_lfx_idle). 2026-12-22, owner's answers 06:55: visible blood and sparks
// "close match" (same shape, timing and colour); idle monsters "yes, far and unseen only". The games not built on Brutal Doom.
//
// 1. A SPLASH (SPLASH: Golden Souls' and Castlevania's NewBlood). The game makes a drop of five frames, two tics each, which
//    leaves a falling piece at every frame and twelve at its end: 17 objects a hit, 10,000 in one fight of 40 monsters. Here the
//    drop is a sprite and so is each piece: same pictures, places, speeds, fall and fade, stepped every other tic.
// 2. A FLIER (FLY: Aliens Eradication's harmless acid, trails): a class that harms nothing and only flies, falls and plays
//    frames is drawn from its own states. It ends its flight where it meets the floor, the ceiling or a step up, and plays its
//    Death frames there. It passes through monsters, and into a wall rather than stopping on it.
//    Whether the ACTOR goes is the same on every machine (its class and the switch); the sprites are this machine's own and
//    take their scatter from the cosmetic random. When FL_MAX are up, no more are drawn.
// 3. AN IDLE MONSTER (LOOKER: its idle loop looks for a player every tic or two) more than LK_FAR units from every player and
//    in no player's sight does it every LK_EVERY tics: its frame is held that long. Nothing else changes: it is never put
//    to sleep, a hit or a script takes it out of that frame at once, noise reaches it at its next look (0.2 s at most), and
//    in sight or near it looks as the game has it. Never a friendly one, or one with a target.
// 4. ASHES' SEARCHLIGHT (PROX, the same switch) goes through every actor on the map every three tics to ask whether a player stands
//    within 96 units. Here it does not ask while no player is within PX_NEAR: what it does is exactly the same.
// ============================================================================

class RSQGO_Fleck : VisualThinker
{
	int born;
	int set;            // its frames (flS*); -1: a piece of a splash
	int dead;           // the clock it met something (0: flying)
	double g;           // its fall a tic
	double fz;          // the floor where it started
	Sector sec;
	double ang;
	Vector2 sc;         // the object's scale
	// Aliens Eradication (aliens.zs)
	int shed, shedDone; // how many drops it sheds, one every five tics, and then it is gone (0: none)
	double gOwn;        // the object's own Gravity
	double bounce;      // what a bounce leaves of its speed (0: it does not)
	double wall;        // how far it has to the wall ahead
}

extend class RSQGO_Manager
{
	const PK_LOOKER = 8192;
	const FL_MAX = 1500;
	const FL_LIFE = 350;
// The engine draws a sprite's picture with an empty texel all round. An object's frame grows by it; a light sprite's picture
	// shrinks into the same frame instead: 7% smaller for a barrel, a third the size for Golden Souls' one-texel blood (the rig,
	// 2026-12-22). FlGrow gives it back, a picture at a time.
	const LK_FAR = 1024.0;
	const LK_EVERY = 8;
	const LK_SIGHT = 32;            // a monster's sight test holds this long

	transient Array<RSQGO_Fleck> flV0;      // stepped on even clocks
	transient Array<RSQGO_Fleck> flV1;      // and on odd ones
	transient Array<RSQGO_Fleck> flNew;
	transient int flStat;
	// a class's frames, one for every two tics
	transient Map<Name, int> flSetOf;
	transient Array<TextureID> flTex;
	transient Array<int> flBright;
	transient Array<int> flS0;              // set -> its first frame
	transient Array<int> flSN;              // how many before it ends or repeats
	transient Array<int> flSLoop;           // the frame it goes back to (-1: it ends)
	transient Array<int> flD0;              // its Death frames
	transient Array<int> flDN;
	transient TextureID flPiece;
	transient int flPieceOk;
	transient int flMost;                   // how many tics of a class's frames are read (0: 128)

	// the frames from st on, one for every two tics: how many, and the one it repeats from (-1: none)
	private int, int FlFrames(State st)
	{
		int first = flTex.Size(), t = 0;
		Array<State> met;
		Array<int> at;
		while (st && t < (flMost ? flMost : 128))
		{
			for (int i = 0; i < met.Size(); i++) if (met[i] == st) return flTex.Size() - first, min(at[i], flTex.Size() - first - 1);
			met.Push(st);
			at.Push(flTex.Size() - first);
			if (st.Tics)
			{
				TextureID x = st.GetSpriteTexture(0), y = st.GetSpriteTexture(4);
				if (!x.IsValid() || x != y) return -1, -1;      // nothing to draw, or another picture from another side
				int n = st.Tics < 0 ? 2 : st.Tics;
				for (int i = 0; i < n && t < 400; i++, t++) if (!(t & 1)) { flTex.Push(x); flBright.Push(st.bFullbright); }
				if (st.Tics < 0) return flTex.Size() - first, max(0, flTex.Size() - first - 1);
			}
			st = st.NextState;
		}
		return flTex.Size() - first, -1;
	}

	private int FlSetFor(Actor a)
	{
		Name n = a.GetClassName();
		int s = flSetOf.GetIfExists(n);
		return s ? s - 1 : FlSetNew(n, a.SpawnState, a.FindState('Death'));
	}

	private int FlSetNew(Name n, State sp, State ds)
	{
		int s;
		int f0 = flTex.Size(), fn, fl;
		[fn, fl] = FlFrames(sp);
		int d0 = flTex.Size(), dn = 0, dl = -1;
		if (fn > 0 && ds) [dn, dl] = FlFrames(ds);
		if (fn <= 0 || dn < 0 || dl >= 0) { flSetOf.Insert(n, -1); return -1; }
		s = flS0.Size();
		flS0.Push(f0); flSN.Push(fn); flSLoop.Push(fl); flD0.Push(d0); flDN.Push(dn);
		flSetOf.Insert(n, s + 1);
		return s;
	}

	static Vector2 FlGrow(TextureID t, Vector2 sc)
	{
		int w, h;
		[w, h] = TexMan.GetSize(t);
		return w > 0 && h > 0 ? (sc.x * (w + 2) / w, sc.y * (h + 2) / h) : sc;
	}

	private RSQGO_Fleck FlMake(TextureID tex, int bright, Vector3 p, Vector3 v, double alpha, Vector2 sc, int style, TranslationID tr)
	{
		if (flV0.Size() + flV1.Size() + flNew.Size() >= FL_MAX) return null;
		let f = RSQGO_Fleck(VisualThinker.Spawn('RSQGO_Fleck', tex, p, v, alpha, bright ? SPF_FULLBRIGHT : 0, 0, FlGrow(tex, sc), (0, 0), style, tr));
		if (!f) return null;
		f.born = lfClock;
		f.sc = sc;
		flNew.Push(f);
		return f;
	}

	private bool FlFly(Actor a)
	{
		if (a.TID || !a.CurSector) return false;
		int s = FlSetFor(a);
		if (s < 0) return false;
		flStat++;
		TextureID t = flTex[flS0[s]];
		double g = a.bNoGravity ? 0 : a.GetGravity();
		let f = FlMake(t, flBright[flS0[s]], a.pos, (a.vel.xy, a.vel.z - g * 0.5), a.alpha, a.scale, a.GetRenderStyle(), a.Translation);
		if (f) { f.set = s; f.g = g; f.fz = a.floorz; f.sec = a.CurSector; }
		return true;
	}

	// A SPRAYING GIB (PK_SPRAY: MetaDoom's gibs, 2026-12-22). In flight it makes a drop (FlyingBloodCheap) every tic; each spawn is put to
	// MetaDoom's own replacement handlers, long lists of names, 44 us a drop whatever becomes of it: 48,000 drops, 65 ms a tic, in the
	// second after 160 monsters were killed at once. Its loop is three frames: the drop (0 tics), the fall (0), the turn (1). Here
	// the loop's own turn round is held back, and the next tic, before anything moves, the gib is put into the fall frame: it falls and
	// turns by its own frames as before, and the drop, which leaves nothing where it lands, is a light sprite of the same class.
	// A bounce or its end is its own and is not touched. Only while Light Blood And Sparks is on.
	const PK_SPRAY = 262144;
	Array<Actor> spA;
	Array<int> spHeld;                      // its loop is held back since the last tic
	transient Name spDrop;                  // the class of its drops (parents_rests.zs)

	private void SpTick(bool on)
	{
		Class<Actor> dc = spDrop;
		if (!dc) return;
		int set = flSetOf.GetIfExists(spDrop);
		let d = GetDefaultByType(dc);
		if (!set) { FlSetNew(spDrop, d.SpawnState, null); set = flSetOf.GetIfExists(spDrop); }
		for (int i = spA.Size() - 1; i >= 0; i--)
		{
			let a = spA[i];
			State see, alt;
			if (a && !a.bDestroyed) { see = a.FindState('See'); alt = a.FindState('Alt'); }
			if (!see || a.vel == (0, 0, 0) && a.tics == -1)
			{
				int n = spA.Size() - 1;
				spA[i] = spA[n]; spHeld[i] = spHeld[n];
				spA.Pop(); spHeld.Pop();
				continue;
			}
			// the frame it waits in: the third of either loop
			State first = null, s = a.CurState;
			if (s && s == see.NextState.NextState) first = see;
			else if (s && alt && s == alt.NextState.NextState) first = alt;
			if (!first || a.tics != 1) { spHeld[i] = 0; continue; }
			if (spHeld[i])
			{
				if (set > 0) SpShow(a, d, set - 1);
				a.SetState(first.NextState);            // the fall, the turn, and it waits again
				if (!a || a.bDestroyed) continue;
			}
			spHeld[i] = on;
			if (on) a.tics = 2;
		}
	}

	private void SpShow(Actor a, readonly<Actor> d, int s)
	{
		if (rsqgo_lfx_unseen && !LfSeen(a, 0)) { lfStatDrop++; return; }
		flStat++;
		double g = d.Gravity * a.CurSector.gravity * level.gravity * 0.00125;
		let f = FlMake(flTex[flS0[s]], flBright[flS0[s]], a.pos, (0, 0, -g * 0.5), d.Alpha, d.Scale, d.GetRenderStyle(), d.Translation);
		if (f) { f.set = s; f.g = g; f.fz = a.floorz; f.sec = a.CurSector; }
	}

	// NewBlood, from the frame it starts on (a light hit starts it later: the engine's own rule)
	private bool FlSplash(Actor a)
	{
		if (a.GetClassName() == 'GSBloodPiece')
		{
			// a piece the game made itself (the splash's first frame, run before we saw it)
			if (flPieceOk <= 0 || a.TID) return false;
			let p = FlMake(flPiece, 0, a.pos, (a.vel.xy, a.vel.z - a.GetGravity() * 0.5), 1, a.scale, STYLE_Translucent, a.Translation);
			if (p) { p.set = -1; p.g = a.GetGravity(); p.fz = a.floorz; }
			return true;
		}
		if (!flPieceOk)
		{
			flPieceOk = -1;
			String nm = "GSBloodPiece";
			Class<Actor> pc = nm;           // (looked up while playing: most games do not have it)
			State st = pc ? GetDefaultByType(pc).SpawnState : null;
			while (st && !st.Tics) st = st.NextState;
			if (st) { flPiece = st.GetSpriteTexture(0); if (flPiece.IsValid()) flPieceOk = 1; }
		}
		if (flPieceOk < 0 || a.TID) return false;
		int s = FlSetFor(a);
		if (s < 0) return false;
		flStat++;
		int fr = clamp(a.frame, 0, 4);
		if (fr >= flSN[s]) return false;
		double g = a.GetGravity();
		TextureID t = flTex[flS0[s] + fr];
		let f = FlMake(t, 0, a.pos, (a.vel.xy, a.vel.z - g * 0.5), a.alpha, a.scale, a.GetRenderStyle(), a.Translation);
		if (!f) return true;
		f.set = -2 - s;
		f.dead = fr;                // the frame it shows
		f.g = g;
		f.fz = a.floorz;
		f.sec = a.CurSector;
		f.ang = a.angle;
		return true;
	}

	private void FlPieces(RSQGO_Fleck f, int n, double sp, double c, double s)
	{
		for (int i = 0; i < n; i++)
		{
			double yo = 0.5 - 9 * Rand01(), zo = 9 * Rand01() - 4.5, vy = sp * (2 * Rand01() - 1), vz = sp * (2 * Rand01() - 1);
			let p = FlMake(flPiece, 0, (f.Pos.x - 2 * c + yo * s, f.Pos.y - 2 * s - yo * c, max(f.fz, f.Pos.z + zo)), (vy * s, -vy * c, vz - f.g), 1, (1, 1), STYLE_Translucent, f.Translation);
			if (!p) return;
			p.set = -1;
			p.g = f.g * 2;
			p.fz = f.fz;
		}
	}

	private void FlStep(Array<RSQGO_Fleck> v)
	{
		int w = 0;
		for (int i = 0, n = v.Size(); i < n; i++)
		{
			let f = v[i];
			if (!f) continue;
			int age = lfClock - f.born;
			if (f.set == -1)
			{
				if (age >= 6) { f.Destroy(); continue; }
				f.Alpha = age < 4 ? 0.7 : 0.3;     // (the game: 0.8, 0.6, 0.4, 0.2, a tic each)
				if (f.Pos.z <= f.fz) f.Vel = (0, 0, 0); else f.Vel.z -= f.g * 2;
				v[w++] = f;
				continue;
			}
			if (f.set <= -2)
			{
				int s = -2 - f.set, fr = ++f.dead;
				double c = cos(f.ang), sn = sin(f.ang);
				if (fr >= flSN[s]) { FlPieces(f, 12, 3, c, sn); f.Destroy(); continue; }
				f.Texture = flTex[flS0[s] + fr];
				f.Scale = FlGrow(f.Texture, f.sc);
				FlPieces(f, 1, 2.5, c, sn);
				if (f.Pos.z <= f.fz) { f.Pos.z = f.fz; f.Vel = (0, 0, 0); } else f.Vel.z -= f.g * 2;
				v[w++] = f;
				continue;
			}
			int s = f.set, k;
			if (f.shed)
			{
				if (age >= f.shed * 5) { f.Destroy(); continue; }
				while (f.shedDone * 5 <= age) { f.shedDone++; AeShed(f); }
			}
			// on its last frame, only falling: every fourth tic is enough
			bool far = !f.dead && age >= 8 && flSLoop[s] == flSN[s] - 1 && (age >> 1) >= flSN[s];
			if (far && (age & 2)) { v[w++] = f; continue; }
			if (!f.dead)
			{
				let cs = f.CurSector;
				if (!cs) { f.Destroy(); continue; }
				double z = f.Pos.z, fl = cs == f.sec ? f.fz : cs.floorplane.ZatPoint(f.Pos.xy);
				if (f.bounce > 0)
				{
					f.wall -= f.Vel.xy.Length() * 2;
					if (f.wall <= 0) { f.Vel.xy *= -f.bounce; f.wall = 100000; }
				}
				if (z <= fl && fl - z <= 16 && f.bounce > 0)
				{
					// as the engine bounces a missile of Doom's kind off a floor: the last one is the one it leaves at less than 3
					f.Pos.z = fl;
					f.Vel.xy *= f.bounce; f.Vel.z *= -f.bounce;
					if (f.Vel.z < 3) f.bounce = 0;
				}
				else if (z <= fl || (cs != f.sec && z > cs.ceilingplane.ZatPoint(f.Pos.xy)))
				{
					if (f.shed) { f.Destroy(); continue; }
					if (!flDN[s]) { f.Destroy(); continue; }
					f.dead = lfClock;
					if (fl - z > 16) f.Pos.xy -= f.Vel.xy * (far ? 4 : 2);      // a step up or a ledge: back before it
					else f.Pos.z = max(z, fl);
					f.Vel = (0, 0, 0);
				}
				else f.Vel.z -= f.g * (far ? (age < 10 ? 3 : 4) : 2);
			}
			if (f.dead)
			{
				k = (lfClock - f.dead) >> 1;
				if (k >= flDN[s]) { f.Destroy(); continue; }
				k += flD0[s];
			}
			else
			{
				k = age >> 1;
				if (k >= flSN[s])
				{
					if (flSLoop[s] < 0 || age > FL_LIFE) { f.Destroy(); continue; }
					if (far) { v[w++] = f; continue; }
					int c = flSN[s] - flSLoop[s];
					k = flSLoop[s] + (c > 1 ? (k - flSLoop[s]) % c : 0);
				}
				k += flS0[s];
			}
			if (f.Texture != flTex[k]) { f.Texture = flTex[k]; f.Scale = FlGrow(f.Texture, f.sc); }
			v[w++] = f;
		}
		v.Resize(w);
	}

	// once a tic (LfTick): half of them; what was made since the last tic is stepped two tics after it was
	private void FlTick()
	{
		for (int i = 0; i < flNew.Size(); i++)
		{
			let f = flNew[i];
			if (!f) continue;
			if (f.born & 1) flV1.Push(f); else flV0.Push(f);
		}
		flNew.Clear();
		if (lfClock & 1) { if (flV1.Size()) FlStep(flV1); }
		else if (flV0.Size()) FlStep(flV0);
	}

	// ---- idle monsters
	Array<Actor> lkA;
	Array<int> lkAt;                // the clock of its next sight test
	Array<int> lkUn;                // 1: no player could see it at the last one

	private void LkAdd(Actor a)
	{
		lkA.Push(a);
		lkAt.Push(0);
		lkUn.Push(0);
	}

	int LkSlow() { int n = 0; for (int i = 0; i < lkA.Size(); i++) if (lkUn[i] && lkA[i] && !lkA[i].target) n++; return n; }

	private void LkTick(int now)
	{
		if (!rsqgo_lfx_idle) return;
		for (int i = now % LK_EVERY; i < lkA.Size(); i += LK_EVERY)
		{
			let a = lkA[i];
			if (!a || a.bDestroyed || a.health <= 0)
			{
				int last = lkA.Size() - 1;
				lkA[i] = lkA[last]; lkAt[i] = lkAt[last]; lkUn[i] = lkUn[last];
				lkA.Pop(); lkAt.Pop(); lkUn.Pop();
				continue;
			}
			if (a.target || a.tics < 1 || a.tics >= LK_EVERY || a.bFriendly || a.bDormant || a.TIDtoHate) continue;
			if (now >= lkAt[i])
			{
				lkAt[i] = now + LK_SIGHT;
				lkUn[i] = 1;
				for (int p = 0; p < MAXPLAYERS; p++)
				{
					if (!playeringame[p] || !players[p].mo) continue;
					let mo = players[p].mo;
					if (level.Vec3Diff(mo.pos, a.pos).Length() < LK_FAR
						|| a.CheckSight(mo, SF_SEEPASTSHOOTABLELINES | SF_SEEPASTBLOCKEVERYTHING | SF_IGNOREWATERBOUNDARY)) { lkUn[i] = 0; break; }
				}
			}
			if (!lkUn[i] || !a.InStateSequence(a.CurState, a.SpawnState)) continue;
			a.tics = LK_EVERY;
		}
	}

	// ---- a thing that asks for a player within 96 units: TNT1 A 3, then A_CheckProximity in no time, and round again
	const PK_PROX = 32768;
	const PX_NEAR = 256.0;
	Array<Actor> pxA;

	private void PxTick()
	{
		if (!rsqgo_lfx_idle) return;
		for (int i = pxA.Size() - 1; i >= 0; i--)
		{
			let a = pxA[i];
			if (!a || a.bDestroyed) { pxA.Delete(i); continue; }
			// about to ask, in its Spawn frame: not near, the answer is no, and its frame would start again
			if (a.tics == 1 && a.CurState && a.CurState.Tics == 3 && a.InStateSequence(a.CurState, a.SpawnState) && !LfNear(a.pos, PX_NEAR)) a.tics = 4;
		}
	}
}
