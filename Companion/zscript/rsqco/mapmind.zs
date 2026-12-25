// RSQ Companion: HE REMEMBERS THE MAP (FURTHEST.md 4: "he waits at a door you have not opened, he walks to the secret you missed and looks at the
// wall"). Run on the rig: notes/TO_TEST.md.
//
// WHEN YOU ARE LOST. Only then: nothing fought for MM_CALM, and no ground new to you for MM_LOST (the map is kept in squares of 256 as you walk).
// He goes to a door that has never been open this map, or now and then to the wall of a secret nobody has found, stands before it, looks at it,
// then at you. Come, or go your own way: he follows as ever. He opens nothing by it and says nothing.
//   ONLY WHERE HE CAN WALK STRAIGHT TO, near by. A door whose key you have not got is not worth a look.
//   A thing is shown twice at most. MM_EVERY between two.
// WHAT IS A DOOR: lines.zs, the door lines he already knows. WHAT IS A SECRET: the engine's own mark on the floor (Sector.isSecret), gone once found.
// Switch: He Remembers The Map (rsqco_mapmind); and Shows Secrets (rsqco_secrets) apart. EVERY NUMBER HERE IS THIS LANE'S.

extend class RSQCO_Marine
{
	const MM_CALM = 700;
	const MM_LOST = 1400;
	const MM_EVERY = 1575;
	const MM_FAR = 720.0;
	const MM_CELL = 256.0;
	const MM_MOST = 160;            // things kept of one map

	Array<int> mmLine, mmSec, mmTold;   // the line to stand at, the sector behind it, how often it has been shown
	Array<int> mmSecret;                // 1: a secret's wall, 0 a door
	Array<int> mmBeen;                  // the squares you have stood in
	bool mmBuilt;
	int mmNew, mmNext, mmStage, mmTic, mmRun, mmIx, mmStuck;
	Vector3 mmTo, mmAt;
	int nMapMind;
	transient CVar cvMapMind, cvSecrets;

	private bool MmOn() { if (cvMapMind == null) cvMapMind = CVar.FindCVar("rsqco_mapmind"); return cvMapMind == null || cvMapMind.GetBool(); }
	private bool MmSecretsOn() { if (cvSecrets == null) cvSecrets = CVar.FindCVar("rsqco_secrets"); return cvSecrets == null || cvSecrets.GetBool(); }

	private double MmGap(Sector s) { return s.ceilingplane.ZatPoint(s.centerspot) - s.floorplane.ZatPoint(s.centerspot); }

	private void MmBuild()
	{
		mmBuilt = true;
		Array<int> had;
		for (int i = 0; i < level.Lines.Size() && mmLine.Size() < MM_MOST; i++)
		{
			Line l = level.Lines[i];
			if (l == null || l.special == 0 || RSQCO_Lines.Family(l) != RSQCO_Lines.FAM_DOOR) continue;
			Sector s = RSQCO_Lines.Works(l);
			if (s == null || MmGap(s) >= 56.0) continue;                      // (open already)
			int n = s.Index();
			if (had.Find(n) != had.Size()) continue;
			had.Push(n);
			mmLine.Push(i); mmSec.Push(n); mmTold.Push(0); mmSecret.Push(0);
		}
		int doors = mmLine.Size();
		for (int i = 0; i < level.Sectors.Size() && mmLine.Size() < MM_MOST; i++)
		{
			Sector s = level.Sectors[i];
			if (!s.isSecret()) continue;
			// its way in: a line of it with an open sector that is no secret on the other side, or the door before it
			// (every way in, not the widest only: he is shown to the one he can walk to. Launch next1: the widest of MAP03's could not be stood before)
			int ways = 0;
			for (int k = 0; k < s.Lines.Size() && ways < 6; k++)
			{
				Line l = s.Lines[k];
				if (l == null || l.frontsector == null || l.backsector == null || l.frontsector == l.backsector) continue;
				Sector o = l.frontsector == s ? l.backsector : l.frontsector;
				if (o.isSecret()) continue;
				if (l.delta.Length() < 24.0) continue;
				mmLine.Push(l.Index()); mmSec.Push(i); mmTold.Push(0); mmSecret.Push(1);
				ways++;
			}
		}
		Say(String.Format("MAPMIND %d doors shut, %d secrets", doors, mmLine.Size() - doors));
	}

	// where to stand before thing i, and what to look at
	private bool MmSpot(int i)
	{
		Line l = level.Lines[mmLine[i]];
		double len = l.delta.Length();
		if (len < 1.0) return false;
		Vector2 mid = l.v1.p + l.delta * 0.5, n = (l.delta.y, -l.delta.x) / len;      // out of the line's front
		Sector s = level.Sectors[mmSec[i]];
		// (a door is worked from its line's front. A secret is looked at from outside it, whichever way its line was drawn)
		if (mmSecret[i] != 0 && l.frontsector == s) n = -n;
		Vector2 q = mid + n * 56.0;
		Vector3 p = (q, FloorAt(q));
		if ((q - pos.xy).Length() > MM_FAR || (q - leader.pos.xy).Length() > MM_FAR * 1.2 || !CanWalkTo(p) || !CheckPosition(q)) return false;      // (and he fits there: launch next3, MAP02, a corner he could not get into)
		mmTo = p;
		mmAt = (mid, p.z + 40.0);
		return true;
	}

	private bool MmPick(int secret)
	{
		int best = -1; double near = 1000000.0;
		for (int i = 0; i < mmLine.Size(); i++)
		{
			if (mmSecret[i] != secret || mmTold[i] >= 2) continue;
			Line l = level.Lines[mmLine[i]];
			double far = (l.v1.p + l.delta * 0.5 - leader.pos.xy).Length() + 400.0 * mmTold[i];
			if (far >= near || far > MM_FAR * 1.5) continue;
			int lock = RSQCO_Lines.Lock(l);
			if (secret == 0 && lock > 0 && !leader.CheckKeys(lock, false, true)) continue;
			if (!MmSpot(i)) continue;
			near = far; best = i;
		}
		if (best < 0) return false;
		mmIx = best;
		return MmSpot(best);
	}

	private void MmOver(String why)
	{
		mmStage = 0;
		mmNext = level.maptime + MM_EVERY;
		Say("MAPMIND over: " .. why);
	}

	// once a tic (marine.zs Think, after a retreat and his telling you where you went DOWN). True while he shows you something
	bool MapMindTick()
	{
		int now = level.maptime;
		if (leader == null || !MmOn() || InHall() || InRoom()) { mmStage = 0; return false; }
		if (!mmBuilt) { if (now < 60) return false; MmBuild(); mmNew = now; }
		// ---- where you have been, and what has been opened since
		if (((now + born) % 35) == 17)
		{
			int cell = int(floor(leader.pos.x / MM_CELL)) * 4096 + int(floor(leader.pos.y / MM_CELL));
			if (mmBeen.Find(cell) == mmBeen.Size()) { mmBeen.Push(cell); mmNew = now; }
			for (int i = mmLine.Size() - 1; i >= 0; i--)
			{
				Sector s = level.Sectors[mmSec[i]];
				if (mmSecret[i] != 0 ? s.isSecret() : MmGap(s) < 56.0) continue;
				if (mmStage != 0 && i == mmIx) MmOver("it is open");
				else if (i < mmIx) mmIx--;
				mmLine.Delete(i); mmSec.Delete(i); mmTold.Delete(i); mmSecret.Delete(i);
			}
		}
		if (mmStage == 0)
		{
			if (now < mmNext || ((now + born) % 35) != 21 || foe != null || bnWho.Size() > 0 || now - max(lastFoeTic, mmNew) < MM_CALM || now - mmNew < MM_LOST) return false;
			if (Distance2D(leader) > 400.0 || !OnFloor() || ackTics > 0 || body == null || body.shotOn) return false;
			bool wall = MmSecretsOn() && random[RSQCO_Idle](0, 3) == 0;
			if (!(wall && MmPick(1)) && !MmPick(0) && !(MmSecretsOn() && MmPick(1))) { mmNext = now + 350; return false; }
			mmStage = 1; mmTic = now; mmRun = now; mmStuck = 0;
			for (int i = 0; i < mmLine.Size(); i++) if (mmSec[i] == mmSec[mmIx] && mmSecret[i] == mmSecret[mmIx]) mmTold[i]++;      // (one secret, however many ways in)
			nMapMind++;
			Say(String.Format("MAPMIND he shows you %s, line %d", mmSecret[mmIx] != 0 ? "a wall" : "a door", mmLine[mmIx]));
		}
		else if (now > mmRun + 1) { MmOver("something else had him"); return false; }
		mmRun = now;
		if (foe != null || bnWho.Size() > 0 || now < hurtTic + 5 || ackTics > 0) { MmOver("dropped"); return false; }
		if (Distance2D(leader) > MM_FAR * 1.4) { MmOver("you went on"); return false; }
		int t = now - mmTic;
		Vector2 d = mmTo.xy - pos.xy;
		double far = d.Length(), pace = 0;
		vel.xy = (0, 0);
		wantLook = mmAt;
		if (mmStage == 1)
		{
			if ((pos.xy - lastPos.xy).Length() < 0.5) mmStuck++; else mmStuck = 0;
			if (far < 14.0 || (far < 110.0 && mmStuck > 20)) { mmStage = 2; mmTic = now; }
			else if (t > 350 || mmStuck > 20) { MmOver("he could not get to it"); return false; }
			else { pace = min(8.0, far * 0.25 + 1.0); vel.xy = d / far * pace; wantYaw = atan2(d.y, d.x); if (far > 160.0) wantLook = leader.pos + (0, 0, leader.height * 0.9); }
		}
		else
		{
			// at it: he looks at it, at you, at it
			wantYaw = atan2(mmAt.y - pos.y, mmAt.x - pos.x);
			if ((t / 50) % 3 == 1) wantLook = leader.pos + (0, 0, leader.height * 0.9);
			if (t > 210) { MmOver("shown"); return false; }
		}
		angle += clamp(DeltaAngle(angle, wantYaw), -14.0, 14.0);
		wantGesture = pace > 1.0 ? 1 : 0;
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (pace > 1.0 && !walkingNow) SetStateLabel("See");
		else if (pace <= 1.0 && walkingNow) SetStateLabel("Spawn");
		holding = false; stalls = 0; bump = 0;
		markTic = now; markDist = 1000000.0; markPos = pos; markAt = at;
		return true;
	}
}
