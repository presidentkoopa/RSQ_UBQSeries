// ============================================================================
// RSQ Optimization: WHAT RIDES ON SOMETHING THAT STANDS STILL (Park Still Things, rsqgo_up_still). 2026-12-22, the second batch
// of games. Final Doomer, Combined Arms and MetaDoom draw a pickup, a torch flame or a glow as a thing of its own that warps itself
// onto its owner every tic: 3 to 7 us each, 120 to 200 of them on one map, most of what these games cost at rest.
//
// Its class (parents_rests.zs FOLLOW: its master; FOLLOWT: its target) does nothing but that warp and, in some, ask whether the
// owner is still there to be picked up; it shows one picture. So while the owner has not moved, turned or changed for FO_STILL tics
// and the rider is where its last warp put it, the next warp would put it there again: it rests. It ticks again the tic after its
// owner moves, turns, is taken, stops being SPECIAL or goes away, or when anything else touches the rider. What it then does is its own.
// ============================================================================

extend class RSQGO_Manager
{
	const PK_FOLLOW = 65536;        // rides on its master
	const PK_FOLLOWT = 131072;      // rides on its target
	const FO_STILL = 4;

	Array<Actor> foA;               // saved: what rests must wake after a load
	Array<Actor> foO;
	Array<int> foPark;
	Array<int> foT;                 // 1: its target, not its master
	Array<int> foStill;
	Array<State> foSt;
	Array<double> foX;              // the owner's place and turn at the last look
	Array<double> foY;
	Array<double> foZ;
	Array<double> foAng;
	Array<double> foMe;             // the rider's own place, as one number
	Array<int> foSp;                // was the owner SPECIAL, and nobody's

	private void FoAdd(Actor a, bool t)
	{
		foA.Push(a); foO.Push(null); foPark.Push(0); foT.Push(t); foStill.Push(0); foSt.Push(null);
		foX.Push(0); foY.Push(0); foZ.Push(0); foAng.Push(0); foMe.Push(0); foSp.Push(0);
	}

	private void FoDrop(int i)
	{
		int n = foA.Size() - 1;
		foA[i] = foA[n]; foO[i] = foO[n]; foPark[i] = foPark[n]; foT[i] = foT[n]; foStill[i] = foStill[n]; foSt[i] = foSt[n];
		foX[i] = foX[n]; foY[i] = foY[n]; foZ[i] = foZ[n]; foAng[i] = foAng[n]; foMe[i] = foMe[n]; foSp[i] = foSp[n];
		foA.Pop(); foO.Pop(); foPark.Pop(); foT.Pop(); foStill.Pop(); foSt.Pop();
		foX.Pop(); foY.Pop(); foZ.Pop(); foAng.Pop(); foMe.Pop(); foSp.Pop();
	}

	private int FoSpecial(Actor o)
	{
		return o && o.bSpecial && !PrOwned(o);
	}

	// every rider, every tic (WorldTick runs before the thinkers: an owner that moved last tic has its rider warp this tic)
	private void FoTick(bool on)
	{
		for (int i = 0; i < foA.Size(); i++)
		{
			let a = foA[i];
			if (!a || a.bDestroyed) { FoDrop(i--); continue; }
			Actor o = foT[i] ? a.target : a.master;
			bool same = o && o == foO[i] && o.pos.x == foX[i] && o.pos.y == foY[i] && o.pos.z == foZ[i] && o.angle == foAng[i]
				&& FoSpecial(o) == foSp[i];
			double me = a.pos.x + a.pos.y * 1.37 + a.pos.z * 1.73 + a.angle * 0.61;
			if (foPark[i])
			{
				if (on && same && a.CurState == foSt[i] && me == foMe[i] && a.vel == (0, 0, 0)) continue;
				a.ChangeStatNum(Thinker.STAT_DEFAULT);
				foPark[i] = 0;
				foStill[i] = 0;
			}
			else if (on && same && me == foMe[i] && a.vel == (0, 0, 0) && a.CurState == foSt[i])
			{
				if (++foStill[i] >= FO_STILL && a.tics >= 1 && a.tics <= 2)
				{
					a.ClearInterpolation();
					a.ChangeStatNum(STAT_PARKED_ACTOR);
					foPark[i] = 1;
				}
				continue;
			}
			else foStill[i] = 0;
			foO[i] = o;
			foSt[i] = a.CurState;
			foMe[i] = me;
			if (o) { foX[i] = o.pos.x; foY[i] = o.pos.y; foZ[i] = o.pos.z; foAng[i] = o.angle; foSp[i] = FoSpecial(o); }
		}
	}

	int FoAsleep()
	{
		int n = 0;
		for (int i = 0; i < foPark.Size(); i++) n += foPark[i];
		return n;
	}
}
