// ============================================================================
// RSQ Optimization: EFFECTS NOBODY SEES, AND SMOKE DRAWN LIGHTLY (2026-12-22, owner 03:22: "why didn't we change our
// parameters? RSQ Optimise will never be all it can be if you treat it like this"). Until then every effect of the games
// not built on Brutal Doom was kept, seen or not, because the look had to be the same thing for thing; in Aliens
// Eradication and Wardusted that is where the time goes.
//
//   1. NOT MADE WHERE NO PLAYER COULD SEE IT (Skip Unseen Effects, rsqgo_lfx_unseen). A class made only to be looked at
//      (parents_rests.zs SHOW, from tools/gen_parent_rests.py: it harms nothing, is not heard, makes nothing that stays,
//      and is gone within 200 tics) is dropped on its first tic when no player could see the spot: FxSeenAny (fx_decor.zs):
//      nearer than 384 units, or in a clear line within Decoration Distance. One that carries a light (LITSHOW) also
//      stays within LF_LIT units of a player, whose walls its light may reach. Never anything the map itself placed.
//   2. ITS MAKERS REST THERE TOO: a rain maker, a steam jet, a beacon, a sparkle spot (MAKER, LIGHTMAKER) stops where no
//      player could see it for LF_HOLD tics, and goes on when one could, or comes within LF_NEAR units, before it is in
//      sight. A looping sound it started plays on. A script that
//      knows its TID still finds it, and what the script sets shows when it goes on.
//   3. THE PUFF OF SMOKE (Light Gun Smoke, rsqgo_lfx_smoke). Wardusted's ShotSmoke makes a trail puff every tic for 18
//      tics, each 18 tics long: 324 object-ticks and 19 objects a shot. Here it is seven light sprites: the puff itself and
//      six trail puffs, one for every three, a little darker than the three together (1 - 0.9^3 is 0.27), each frame held two tics.
//
// Every choice about an ACTOR uses every player's eyes, the same on every machine. The sprites are this machine's own and
// take their small scatter from the cosmetic random (emit.zs Rand01), never the game's.
// ============================================================================

class RSQGO_Puff : VisualThinker {}

extend class RSQGO_Manager
{
	const PK_SHOW = 128;
	const PK_MAKER = 256;
	const PK_LIT = 512;
	const PK_PUFF = 1024;
	const PK_FLY = 2048;
	const PK_SPLASH = 4096;
	const PK_LFX = 128 | 256 | 512 | 1024 | 2048 | 4096;
	const LF_LIT = 1024.0;          // a light this near may be seen on a wall though its thing is not
	const LF_NEAR = 1024.0;         // a maker this near works, seen or not: its rain is falling when you turn the corner
	const LF_HOLD = 70;
	const LF_MAX = 700;             // light sprites at once
	const PUFF_FRAMES = 18;

	transient int lfStatDrop, lfStatPuff, lfStatRest;
	// makers (saved: what rests must wake after a load)
	Array<Actor> mkA;
	Array<int> mkPark;
	Array<int> mkSeen;
	Array<int> mkK;
	int mkNext;
	// the puffs: the sprites alive, and the trail puffs to come
	transient Array<RSQGO_Puff> lfV;
	transient Array<int> lfT0;
	transient Array<int> lfSet;
	transient Array<int> ljDue;
	transient Array<double> ljX;
	transient Array<double> ljY;
	transient Array<double> ljZ;
	transient Array<int> ljSet;
	transient Array<TextureID> lfTex;       // PUFF_FRAMES a set
	transient Map<Name, int> lfSetOf;
	transient int lfClock;

	private double CRand(double a, double b) { return a + (b - a) * Rand01(); }

	private bool LfNear(Vector3 p, double r)
	{
		for (int i = 0; i < MAXPLAYERS; i++)
			if (playeringame[i] && players[i].mo && level.Vec3Diff(players[i].mo.pos, p).Length() < r) return true;
		return false;
	}

	// Could a player see this effect? As FxSeenAny (nearer than FX_NEAR, or in sight within Decoration Distance), but by the
	// engine's own sight test from the effect itself (REJECT first, 2 to 4 us where a trace costs 15 to 20), one answer a
	// 64-unit cell for FX_SEEN_TICS tics
	private bool LfSeen(Actor a, int k)
	{
		bool lit = (k & PK_LIT) != 0;
		int far = rsqgo_fx_decor_dist;
		int key = 0;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let mo = players[i].mo;
			double d = level.Vec3Diff(mo.pos, a.pos).Length();
			if (d <= (lit ? LF_LIT : FX_NEAR)) return true;
			if (far > 0 && d > far) continue;
			if (!key)
			{
				key = (int(a.pos.x) >> 6) * 73856093 ^ (int(a.pos.y) >> 6) * 19349663 ^ (int(a.pos.z) >> 6) * 83492791;
				bool has;
				int t;
				[t, has] = lfSeenTic.CheckValue(key);
				if (has && level.maptime - abs(t) < FX_SEEN_TICS) return t > 0;
			}
			if (a.CheckSight(mo, SF_SEEPASTSHOOTABLELINES | SF_SEEPASTBLOCKEVERYTHING | SF_IGNOREWATERBOUNDARY))
			{
				lfSeenTic.Insert(key, level.maptime);
				return true;
			}
		}
		if (key) lfSeenTic.Insert(key, -level.maptime);
		return false;
	}
	transient Map<int, int> lfSeenTic;      // a cell -> the tic of its answer, minus it for "not seen"


	// PrSpawned (prests.zs): a listed effect or maker, on its first tic (its speed is set). 
	void LfSpawned(Actor a, int k)
	{
		if (k & PK_MAKER || (k & PK_LFX) == PK_LIT)
		{
			if (!(a.GetClassName() == 'SteamSpawner' && a.args[1] > 0)) { mkA.Push(a); mkPark.Push(0); mkSeen.Push(prClock); mkK.Push(k); }
			return;
		}
		if (level.maptime <= 2 || a.TID != 0) return;     // the map's own
		if (rsqgo_lfx_unseen && !LfSeen(a, k))
		{
			a.Destroy();
			lfStatDrop++;
			return;
		}
		if ((k & PK_PUFF) && rsqgo_lfx_smoke && LfPuff(a)) { a.Destroy(); return; }
		if ((k & (PK_FLY | PK_SPLASH)) && rsqgo_lfx_blood && ((k & PK_SPLASH) ? FlSplash(a) : FlFly(a))) a.Destroy();
	}

	// ---- the puff
	private int LfSetFor(Actor a)
	{
		Name n = a.GetClassName();
		int s = lfSetOf.GetIfExists(n);
		if (s) return s - 1;
		// its frames, from its own states: the first run of frames with a picture
		Array<TextureID> t;
		State st = a.SpawnState;
		for (int i = 0; i < 64 && st && t.Size() < PUFF_FRAMES; i++)
		{
			if (st.Tics > 0)
			{
				TextureID x = st.GetSpriteTexture(0);
				if (x.IsValid()) t.Push(x);
			}
			st = st.NextState;
		}
		if (t.Size() < 2) { lfSetOf.Insert(n, -1); return -1; }
		s = lfTex.Size() / PUFF_FRAMES;
		for (int i = 0; i < PUFF_FRAMES; i++) lfTex.Push(t[i * t.Size() / PUFF_FRAMES]);
		lfSetOf.Insert(n, s + 1);
		return s;
	}

	private void LfSprite(int set, Vector3 p, Vector3 v, double alpha, double scale)
	{
		if (lfV.Size() >= LF_MAX) return;
		let f = RSQGO_Puff(VisualThinker.Spawn('RSQGO_Puff', lfTex[set * PUFF_FRAMES], p, v, alpha, 0, 0,
			FlGrow(lfTex[set * PUFF_FRAMES], (CRand(0, 1) < 0.5 ? -scale : scale, scale)), (0, 0), STYLE_Translucent));
		if (!f) return;
		lfV.Push(f);
		lfT0.Push(lfClock);
		lfSet.Push(set);
	}

	private bool LfPuff(Actor a)
	{
		int set = LfSetFor(a);
		if (set < 0) return false;
		lfStatPuff++;
		LfSprite(set, a.pos, a.vel, a.alpha, abs(a.scale.x));
		// the trail: at tics 1, 4, 7 ... 16, where the puff is then
		for (int i = 0; i < 6; i++)
		{
			Vector3 p = a.pos + a.vel * (1 + i * 3) + (CRand(-2, 2), CRand(-2, 2), CRand(-2, 2));
			ljDue.Push(lfClock + 1 + i * 3);
			ljX.Push(p.x); ljY.Push(p.y); ljZ.Push(p.z);
			ljSet.Push(set);
		}
		return true;
	}

	// once a tic (PrTick)
	private void LfTick()
	{
		lfClock++;
		if (lfClock % 2100 == 0) lfSeenTic.Clear();
		if (ljDue.Size())
		{
			int w = 0;
			for (int i = 0; i < ljDue.Size(); i++)
			{
				if (ljDue[i] <= lfClock) { LfSprite(ljSet[i], (ljX[i], ljY[i], ljZ[i]), (0, 0, 0), 0.31, 0.16); continue; }
				if (w != i) { ljDue[w] = ljDue[i]; ljX[w] = ljX[i]; ljY[w] = ljY[i]; ljZ[w] = ljZ[i]; ljSet[w] = ljSet[i]; }
				w++;
			}
			ljDue.Resize(w); ljX.Resize(w); ljY.Resize(w); ljZ.Resize(w); ljSet.Resize(w);
		}
		if (lfV.Size())
		{
			int w = 0;
			for (int i = 0; i < lfV.Size(); i++)
			{
				let f = lfV[i];
				if (!f) continue;
				int age = lfClock - lfT0[i];
				if (age >= PUFF_FRAMES) { f.Destroy(); continue; }
				if (!(age & 1)) f.Texture = lfTex[lfSet[i] * PUFF_FRAMES + age];
				if (w != i) { lfV[w] = f; lfT0[w] = lfT0[i]; lfSet[w] = lfSet[i]; }
				w++;
			}
			lfV.Resize(w); lfT0.Resize(w); lfSet.Resize(w);
		}
		FlTick();
		// the makers, a quarter of them a tic
		int n = mkA.Size();
		for (int k = 0, m = min((n + 3) / 4, 24); k < m && mkA.Size(); k++)
		{
			if (mkNext >= mkA.Size()) mkNext = 0;
			int i = mkNext++;
			let a = mkA[i];
			if (!a || a.bDestroyed)
			{
				int last = mkA.Size() - 1;
				mkA[i] = mkA[last]; mkPark[i] = mkPark[last]; mkSeen[i] = mkSeen[last]; mkK[i] = mkK[last];
				mkA.Pop(); mkPark.Pop(); mkSeen.Pop(); mkK.Pop();
				mkNext = i;
				continue;
			}
			if (!mkPark[i] && prClock - mkSeen[i] < FX_SEEN_SKIP) continue;
			bool seen = !rsqgo_lfx_unseen || a.vel != (0, 0, 0) || LfNear(a.pos, LF_NEAR + min(abs(a.args[0]), 1024)) || LfMakerSeen(a);
			if (seen) mkSeen[i] = prClock;
			bool rest = prClock - mkSeen[i] > LF_HOLD;
			if (rest && !mkPark[i])
			{
				a.ClearInterpolation();
				a.ChangeStatNum(STAT_PARKED_ACTOR);
				mkPark[i] = 1;
				lfStatRest++;
			}
			else if (!rest && mkPark[i]) { a.ChangeStatNum(Thinker.STAT_DEFAULT); mkPark[i] = 0; }
		}
	}

	// its spot, the floor under it (rain hangs its maker on the ceiling), and for one that scatters over args[0] units the
	// four sides of that
	private bool LfMakerSeen(Actor a)
	{
		if (FxSeenAny(a.pos)) return true;
		double mid = (a.floorz + a.pos.z) * 0.5;
		if (a.pos.z - a.floorz > 64 && (FxSeenAny((a.pos.xy, a.floorz + 24)) || FxSeenAny((a.pos.xy, mid)))) return true;
		int r = abs(a.args[0]);
		if (r < 32 || r > 2048) return false;
		return FxSeenAny((a.pos.x + r, a.pos.y, mid)) || FxSeenAny((a.pos.x - r, a.pos.y, mid))
			|| FxSeenAny((a.pos.x, a.pos.y + r, mid)) || FxSeenAny((a.pos.x, a.pos.y - r, mid));
	}

	String LfDebugText()
	{
		int r = 0;
		for (int i = 0; i < mkPark.Size(); i++) r += mkPark[i];
		String s = String.Format("\cfRSQ Effects\c- %d not made (unseen) | makers %d/%d resting | %d puffs, %d drops drawn light, %d sprites now | %d of %d idle monsters look less often", lfStatDrop, r, mkA.Size(), lfStatPuff, flStat, lfV.Size() + flV0.Size() + flV1.Size(), LkSlow(), lkA.Size());
		lfStatDrop = lfStatPuff = lfStatRest = flStat = 0;
		return s;
	}
}
