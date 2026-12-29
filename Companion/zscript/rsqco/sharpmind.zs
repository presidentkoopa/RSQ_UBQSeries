// RSQ Companion: WHAT HE MAKES OF IT (how sharp he is, part 2; part 1 is sharp.zs). NOT RUN (notes/TO_TEST.md).
//
// Setting: How Sharp He Is (rsqco_sharp), as there: KxOn() and kxHow. At 0 every function here gives back what it was given, and nothing here happens.
//
//   1 WHERE IT COMES OUT   what he fought is out of sight: his gun goes to the edge it will come round, on the side it was going to; none there, the side it went in at.
//                          He guesses by its last steps, not by where it really is
//   2 HE CHECKS            it stays away, you are safe and near, nobody else is at either of you: a few steps to where he can look round that edge, and back.
//                          The nearest place that sees where it should be, looked for on both sides alike (MxSeekStep). "MIND he does not go and look:" in the log says why not.
//                          Once for each time it is lost, one of them at a time. A part in the squad's plan, or a spot of cover, comes first
//   3 STANDING GUARD       told to stay he watches the ways in, turn by turn, with a glance at you between (the level's own gates, or openings he looks for)
//   4 HE HAS TO SEE IT     a monster far off, still, in the dark or half behind something takes him a moment. One near, one that attacks, one that is at you: none
//   5 SHADOWS              a spectre, or you with a blur sphere in a 1 v 1: his aim wanders, less near by and once he has hit it
//   6 LEFT ALONE           another mod can say so of a monster: MxVetoed, below, has the words
//   7 HIS SIDE             he sidesteps to the side it is not facing, two times in three; and with a saw he goes in slantwise, not straight
//
// WHERE FROM (ideas and numbers; no line of any is here): YaPB (Unlicense) 1, 4, 7; ReGameDLL_CS (MIT) 2, 3; ZetaBot (MIT) 2, 5; TDBots (MIT) 6, 7. File and line in
// notes/BOT_MINING.md. NUMBERS WITHOUT A NAME BESIDE THEM ARE THIS LANE'S OWN.
// WHAT IT COSTS: one line looked along a tic at most, and that only while something is lost, not noticed yet, or a guard has just taken his post.
// (moves2.zs has names that begin with mx too: his kicks. None is shared.)

extend class RSQCO_Marine
{
	const MX_LOST_AT = 4;           // tics out of sight before he thinks about it
	const MX_LEAD = 24;             // tics he thinks it went on as it was going
	const MX_STEP = 40.0;           // units between two points he tries for the edge
	const MX_TRIES = 8;             // ...a side
	const MX_LOOK_FOR = 120;        // tics on the way to the corner, or back, at the most
	const MX_FAR_GO = 320.0;        // no longer walk than this
	const MX_RINGS = 60;            // places he looks for one to see round it from: six rings, five angles, two sides
	const MX_BEHIND = 72.0;         // it went no way he could tell: so far about where it was last
	const MX_WAYS = 12;
	const MX_GUARD_FROM = 50.0;     // moved so far, the ways in are others (ReGameDLL)
	const MX_NOTICE_IN = 300.0;     // (YaPB)
	const MX_DIM = 5.0;             // degrees (ZetaBot: a push of 5 on its turning)

	// 1
	Actor mxLostOf; int mxLostSeen, mxStage, mxTry, mxEdgeTic, mxHunts, mxEdgeSide;
	Vector2 mxLostPace;
	Vector3 mxGuess, mxEdge, mxMaybe;
	bool mxEdgeOk, mxMaybeOn, mxHidden;
	// 2
	int mxGo, mxGoTic, mxGoAt, mxGoTry, mxGoStuck;      // mxGo: 0 not, 1 on his way, 2 there, 3 back
	bool mxGoOff;                   // this one has been gone after, or is not to be
	Vector2 mxGoTo, mxGoFrom, mxGoMaybe; bool mxGoWalk;      // mxGoWalk: from mxGoMaybe he would see it; can he walk there?
	int mxSide, mxLead, mxHideTry, mxSeekI, mxSeekAgain;      // mxSide: the side it was going to, 1 his left; mxLead: which of three lengths of it is tried
	bool mxSideKnown, mxShort, mxPlaceOk, mxNoPlace;
	transient bool mxHere;          // false: he is new, or a game has been loaded (MxTick)
	String mxWhyNot;                // what he has last said keeps him from it
	// 3
	Array<double> mxWayX, mxWayY, mxWayZ;
	Vector2 mxWaysAt; int mxWaysNext, mxWaysStep, mxWaysOf, mxWayI, mxTurnTic, mxGuardTic;      // mxWaysStep: 0 done, 1 gates, 2 a look round
	int mxWaysK; bool mxWaysHad, mxAtYou;
	double mxFan[16];
	Vector3 mxGuardAt;
	// 4: as long as each other
	Array<Actor> mxNoteWho; Array<double> mxNoteMuch, mxNoteX, mxNoteY; Array<int> mxNoteGone, mxNoteHalf;
	int mxNoteAsk;
	// 5
	Actor mxDimOf; double mxDimNow, mxDimTo; int mxDimNext, mxDimFrom, mxDimHp, mxDimHit;
	// 6
	Array<Actor> mxVetoWho; Array<int> mxVetoSays, mxVetoTic;
	transient int mxVetoAny;        // 0 not asked yet, 1 no mod has a say, 2 one has
	// 7
	int mxWeaveTic;
	int nMxEdge, nMxCheck, nMxFound, nMxGuard, nMxWays, nMxNoted, nMxDim, nMxVeto, nMxOff, nMxWeave;

	void MxCounts()
	{
		Console.Printf("RSQCO SHARPMIND: edges watched %d, corners checked %d (found there %d), guard turns %d (ways in found %d), slow to notice %d, shadows %d, left alone %d, off sides %d, slants %d",
			nMxEdge, nMxCheck, nMxFound, nMxGuard, nMxWays, nMxNoted, nMxDim, nMxVeto, nMxOff, nMxWeave);
	}

	// ==== once a tic (marine.zs Tick, after KxTick, which has read the setting)
	void MxTick()
	{
		int now = level.maptime;
		// (begun now, or a loaded game: the level's rooms are numbered anew, so a look at the gates of one that was half done begins again)
		if (!mxHere) { mxHere = true; if (mxWaysStep == 1) { mxWaysHad = false; mxWaysStep = 0; } }
		if (!KxOn() || leader == null || isDown || duelOn || against || HallHolds())
		{
			mxLead = 0; mxStage = 0; mxEdgeOk = false; mxLostOf = null; mxGo = 0; mxMaybeOn = false;
			return;
		}
		// (told to stay on his way to a corner: nothing else would ever end it, for Think does not come to MxCornerMove then)
		if (mxGo != 0 && (staying || now > mxGoTic + MX_LOOK_FOR + 45)) MxCheckOver("another order");
		if (((now + born) % BN_SENSE) == 0) MxNotes();              // (the tic the brain has looked round)
		if (now % 35 == 0) MxVetoClean();
		if (!MxLost() && (now + born) % 3 == 1) MxNoteLook();       // (one line a tic, for one or the other)
	}

	// ------------------------------------------------------------------------------------------------ 1: where it comes out
	// true: he has looked along a line this tic
	private bool MxLost()
	{
		int now = level.maptime;
		if (foe == null)
		{
			if (mxLostOf != null && mxLostOf.health > 0 && mxHidden && !mxGoOff && mxGo == 0) MxNotNow("he has let it go");
			mxStage = 0; mxLead = 0; mxEdgeOk = false; mxLostOf = null; mxGoWalk = false; mxPlaceOk = false; mxHidden = false;
			return false;
		}
		if (foeSeen >= now - 1)
		{
			// (he sees it. What he knows of its going is of this moment, and no later one)
			mxLostOf = foe; mxLostSeen = foeSeen;
			mxLostPace = (0, 0);
			if (kxPaceOf == foe) mxLostPace = kxPace.xy;
			mxStage = 0; mxLead = 0; mxEdgeOk = false; mxHunts = 0; mxHidden = false;
			mxGoOff = false; mxNoPlace = false; mxPlaceOk = false; mxGoTry = 0; mxGoAt = 0; mxGoWalk = false; mxSeekAgain = 0; mxWhyNot = "";
			return false;
		}
		if (foe != mxLostOf || foeSeen != mxLostSeen || now < foeSeen + MX_LOST_AT) return false;
		if (sqRole != 0) { mxEdgeOk = false; MxNotNow("he has a part in the squad's plan"); return false; }        // (the squad has given him something to watch: tacsquad.zs)
		if (mxGo != 0 || (gxHas && now < loadUntil + 18)) return false;      // (gxHas: he has stepped behind something himself, to load. It is where it was)
		if (mxStage == 0) return MxGuessAt();
		if (mxStage == 1) return MxEdgeStep();
		// still gone, and nowhere to look from: it has gone further, he thinks again, once
		if (mxGoOff && mxHunts < 2 && now > mxEdgeTic + 80) { mxStage = 0; mxLead = 0; return false; }
		return MxCheckAsk();
	}
	// where it is by now, if it went on. Half as far, and half of that, when it can not have gone all the way: he had then taken it to be where he saw it last, and that place he
	// mostly sees, so there was no corner to look round
	private bool MxGuessAt()
	{
		if (mxLead == 0)
		{
			mxShort = mxHunts > 0 && !mxHidden;                     // (he could see where it should have been, and it was not there: it did not get so far)
			mxHunts++;
			mxTry = 0; mxMaybeOn = false; mxHidden = false; mxHideTry = 0; mxSeekI = 0; mxGoWalk = false; mxPlaceOk = false; mxSeekAgain = 0;
			if (mxNoPlace) { mxNoPlace = false; mxGoOff = false; }
			// LEFT AND RIGHT ALIKE. Standing, or going straight from him or to him, it counted as going to his left
			Vector2 r = foeAt.xy - pos.xy;
			double across = (r.x * mxLostPace.y - r.y * mxLostPace.x) / max(r.Length(), 1.0);
			mxSideKnown = abs(across) > 0.3;
			mxSide = mxSideKnown ? (across > 0 ? 1 : -1) : (random[RSQCO_Move](0, 1) == 0 ? 1 : -1);
		}
		mxGuess = foeAt;
		Vector2 by = mxLostPace * double(MX_LEAD * mxHunts);
		double len = by.Length();
		if (len > 192.0) by *= 192.0 / len;
		by *= (mxShort ? 0.35 : 1.0) * (mxLead == 0 ? 1.0 : mxLead == 1 ? 0.5 : 0.25);
		bool ray = false, good = false, far = by.Length() >= 16.0;
		if (far)
		{
			Vector2 q = foeAt.xy + by;
			double z = FloorAt(q);
			bool flies = foe.bNoGravity || foe.bFloat;
			if (flies) z = foeAt.z;
			Vector3 p = (q, z);
			if (level.IsPointInLevel(p + (0, 0, 8.0)) && (flies || abs(z - foeAt.z) <= 64.0))
			{
				ray = true;
				good = WsRay(foeAt + (0, 0, 28.0), p + (0, 0, 28.0), true);
				if (good) mxGuess = p;
			}
		}
		if (far && !good && mxLead < 2) { mxLead++; return ray; }
		mxLead = 0; mxStage = 1;
		mxGuess.z += foe.height * 0.55;
		return ray;
	}
	// one point more, across the way he looks: the first he can see and it can walk to
	private bool MxEdgeStep()
	{
		Vector3 eye = pos + (0, 0, 38.0);
		if (mxMaybeOn)
		{
			mxMaybeOn = false;
			if (WsRay(mxGuess, mxMaybe, true)) MxEdgeHas(mxMaybe);
			return true;
		}
		Vector2 u = mxGuess.xy - eye.xy;
		double far = u.Length();
		if (far < 96.0 || mxTry > MX_TRIES * 2) { mxStage = 2; mxEdgeTic = level.maptime; return false; }
		u /= far;
		Vector2 side = (-u.y, u.x);
		int k = mxTry++;
		if (k == 0)
		{
			// (he can see where it should be, and it is not there yet: it is behind something narrow, and that is where it comes out)
			if (!WsRay(eye, mxGuess, false)) mxHidden = true;
			else if ((mxGuess.xy - foeAt.xy).Length() > 16.0) { mxEdgeSide = mxSide; MxEdgeHas(mxGuess); }
			else { mxStage = 2; mxEdgeTic = level.maptime; }
			return true;
		}
		// the side it was going to, all of it, then the other; one and the other in turn when he can not tell
		int out1 = k;
		if (mxSideKnown) { mxEdgeSide = k <= MX_TRIES ? mxSide : -mxSide; if (k > MX_TRIES) out1 = k - MX_TRIES; }
		else { mxEdgeSide = (k & 1) != 0 ? mxSide : -mxSide; out1 = (k + 1) / 2; }
		Vector2 q = mxGuess.xy + side * (out1 * MX_STEP * mxEdgeSide);
		Vector3 p = (q, mxGuess.z);
		if (!(foe.bNoGravity || foe.bFloat))
		{
			double z = FloorAt(q) + foe.height * 0.55;
			if (abs(z - mxGuess.z) > 64.0) return false;
			p.z = z;
		}
		if (!level.IsPointInLevel(p)) return false;
		if (WsRay(eye, p, false)) { mxMaybe = p; mxMaybeOn = true; }
		return true;
	}
	private void MxEdgeHas(Vector3 p)
	{
		mxStage = 2; mxEdge = p; mxEdgeOk = true; mxEdgeTic = level.maptime;
		nMxEdge++;
		if (SgFit() && level.maptime >= sgSeeNext) SgNotice(null, p);      // (his head goes there with his gun)
		Say(String.Format("MIND it comes out at %.0f %.0f, %.0f from where it went", p.x, p.y, (p.xy - foeAt.xy).Length()));
	}
	private bool MxAtBarrel() { return kxBarrel != null && level.maptime < kxBarrelTill; }

	// (marine.zs Fight, after KxAim) what he aims at, by what is in this file
	Vector3 MxAim(Vector3 plain, Vector3 eye, bool sees)
	{
		if (!KxOn() || foe == null || MxAtBarrel()) return plain;
		if (!sees)
		{
			if (!mxEdgeOk || duelOn || sqRole != 0 || foe != mxLostOf || foeSeen != mxLostSeen) return plain;
			return mxEdge;
		}
		return MxShadow(plain, eye);
	}

	// ------------------------------------------------------------------------------------------------ 2: he checks the corner
	// is it a time for it? Asked before, and all the while. "": yes; else what comes first
	private String MxCheckWhy()
	{
		if (staying) return "told to stay";
		if (tsOn) return "he fights from cover";
		// (SqFree, but on his way a step down in the floor is no end of it)
		if (sqRole != 0 || !SqFit() || (mate == 0 && sgRet != 0) || !(OnFloor() || (mxGo != 0 && pos.z - floorz < 48.0))) return "he has something else on his hands";
		if (mwWhy != 0) return "he is on a way of his own";
		if (RetreatOn() || heOn) return "a retreat, or you are down";
		if (waitTics > 0 || (CurSector != null && CurSector.floordata != null)) return "a door or a lift";
		if (loadUntil > level.maptime) return "he loads";
		if (leader.health < 40 || BnBand() >= 2 || BnCover() || YouReload()) return "you need him";
		if (health < 35) return "he is badly hurt";
		if (leader.vel.xy.Length() > WS_FAST) return "you run";
		if (Distance2D(leader) > MxReach() + 32.0) return "he is too far from you";
		// (another one, at you or at him: that is the fight)
		for (int i = 0; i < bnWho.Size(); i++)
		{
			Actor mo = bnWho[i];
			if (mo == null || mo == foe || (bnSeeYou[i] == 0 && bnSeeHim[i] == 0)) continue;
			if (mo.target == leader || mo.target == self) return "another one is at you or at him";
		}
		return "";
	}
	// (in the log, once for each reason that is new)
	private void MxNotNow(String why)
	{
		if (why == mxWhyNot) return;
		mxWhyNot = why;
		Say("MIND he does not go and look: " .. why);
	}
	// (tacsquad.zs TsWatchOne) he is off to look round the corner it went behind, or about to: a way out to watch is another man's
	bool MxMayCheck()
	{
		if (mxGo != 0) return true;
		if (!KxOn() || mxGoOff || mxLostOf == null || foe != mxLostOf || (mxStage >= 2 && !mxHidden) || level.maptime > foeSeen + 120) return false;      // (mxStage under 2: he is still working out where it is)
		if (hand != null) for (int i = -1; i < hand.mates.Size() && i < mate; i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o != null && o != self && o.mate < mate && (o.mxGo != 0 || (o.mxHidden && !o.mxGoOff && o.foe == foe))) return false;
		}
		return true;
	}
	private double MxReach() { return min(Leash(), FM_LEASH); }

	// Still gone. First: is there anything to look behind, then a place to do it from, a line a tic, while he waits to go. True: he has looked along a line
	private bool MxCheckAsk()
	{
		int now = level.maptime;
		if (mxGoOff) return false;
		if (!mxHidden) return MxHideStep();
		if (mxGoAt == 0) mxGoAt = max(now, foeSeen + random[RSQCO_Move](35, 60));      // (ReGameDLL goes after 70 to 140 tics; he forgets it at FORGET)
		if (!mxPlaceOk) return MxSeekStep();
		if (now < mxGoAt) return false;
		String why = MxCheckWhy();
		if (why == "" && hand != null) for (int i = -1; i < hand.mates.Size(); i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o != null && o != self && o.mxGo != 0) why = "another of them is looking";
		}
		if (why != "") { MxNotNow(why); mxGoAt = now + 5; return false; }
		// (he has moved since it was found, or you have: is it still one?)
		if (MxMayStand(mxGoMaybe)) { MxCheckGo(mxGoMaybe); return false; }
		mxPlaceOk = false; mxSeekI = 0;
		if (++mxSeekAgain >= 3) { mxGoOff = true; MxNotNow("no place stays good for long enough"); }
		return false;
	}
	// he sees where he thinks it is, and it is not there: so it stands behind something close by where it was last. The side it was going to, behind, the other side
	private bool MxHideStep()
	{
		if (mxMaybeOn)
		{
			mxMaybeOn = false;
			if (!WsRay(pos + (0, 0, 38.0), mxMaybe, false)) { mxGuess = mxMaybe; mxHidden = true; }
			return true;
		}
		int k = mxHideTry++;
		Vector2 u = foeAt.xy - pos.xy;
		double len = u.Length();
		if (k >= 5 || len < 1.0) { mxGoOff = true; mxNoPlace = true; MxNotNow("he sees all about where it went"); return false; }
		u /= len;
		Vector2 side = (-u.y, u.x) * double(mxSide);
		Vector2 way = u;
		if (k == 0) way = side;
		else if (k == 1) way = (u + side) * 0.7071;
		else if (k == 3) way = -side;
		else if (k == 4) way = (u - side) * 0.7071;
		Vector2 q = foeAt.xy + way * MX_BEHIND;
		bool flies = foe.bNoGravity || foe.bFloat;
		double z = FloorAt(q);
		if (flies) z = foeAt.z;
		Vector3 p = (q, z);
		if (!level.IsPointInLevel(p + (0, 0, 8.0)) || (!flies && abs(z - foeAt.z) > 64.0)) return false;
		if (WsRay(foeAt + (0, 0, 28.0), p + (0, 0, 28.0), true)) { mxMaybe = p + (0, 0, foe.height * 0.55); mxMaybeOn = true; }
		return true;
	}
	// may he go there to look, straight from where he is? No line looked along
	private bool MxMayStand(Vector2 p)
	{
		Vector2 d = p - pos.xy;
		double walk = d.Length(), fromYou = (p - leader.pos.xy).Length();
		if (walk < 24.0 || walk > MX_FAR_GO || fromYou > MxReach() || fromYou < 48.0 || (p - mxGuess.xy).Length() < 96.0) return false;
		Sector s = level.PointInSector(p);
		if (s == null || s.damageamount > 0 || !WsWay(pos.xy, pos.z, p) || !WsRoom(p)) return false;
		// not into your line, nor across it: he waited there for your gun to go, till the time was up
		WsLines();
		int n = int(walk / 32.0) + 1;
		for (int i = 1; i <= n; i++)
		{
			Vector2 q = pos.xy + d * (double(i) / n);
			if (InYourFire(q) || WsInLine(q, WS_LINE + 2.0, 0, 1) >= 0) return false;
		}
		return true;
	}
	// THE NEAREST PLACE THAT SEES WHERE IT SHOULD BE: rings about him, a little to a side of the straight way there and more and more, on the open side and the other in turn, so left and
	// right are the same to him. Then along the line to the edge he found. (The level was asked first (tacmind.zs Spot), but it looks along lines only from the 16 squares nearest to him,
	// which seldom see round anything: "no place near by" in the start of 2026-12-29 03:25)
	private bool MxSeekStep()
	{
		if (mxGoWalk)
		{
			mxGoWalk = false;
			mxPlaceOk = WsWalkRay(pos.xy, pos.z, mxGoMaybe);
			return true;
		}
		static const double RINGS[] = { 64.0, 112.0, 160.0, 208.0, 256.0, 304.0 };
		static const double TURNS[] = { 10.0, 35.0, 60.0, 85.0, 110.0 };
		static const double PART[] = { 0.4, 0.6, 0.8, 1.0 };
		int open = mxEdgeOk ? mxEdgeSide : -mxSide;             // (no edge: where it came from he saw it)
		Vector2 d = mxGuess.xy - pos.xy, e = mxEdge.xy - pos.xy;
		double yaw = WsYaw(d), long1 = e.Length();
		// (what costs no line: six of them a tic)
		for (int n = 0; n < 6; n++)
		{
			int k = mxSeekI++;
			Vector2 p;
			if (k < MX_RINGS)
			{
				int s = (k & 1) == 0 ? open : -open;
				p = pos.xy + WsWayOf(yaw + TURNS[(k % 10) / 2] * s) * RINGS[k / 10];
			}
			else if (mxEdgeOk && k < MX_RINGS + 8 && long1 > 1.0)
			{
				// half way to the edge and further, straight or out to its open side
				int j = k - MX_RINGS;
				p = pos.xy + e * PART[j / 2] + (-e.y, e.x) * ((j % 2) * 56.0 * mxEdgeSide / long1);
			}
			else { mxGoOff = true; mxNoPlace = true; MxNotNow("no place near by to look round it from"); return false; }
			if (!MxMayStand(p)) continue;
			if (WsRay((p, FloorAt(p) + 38.0), mxGuess, false)) { mxGoMaybe = p; mxGoWalk = true; }
			return true;
		}
		return false;
	}
	private void MxCheckGo(Vector2 to)
	{
		mxGoOff = true; mxGoWalk = false;
		mxGo = 1; mxGoTic = level.maptime; mxGoStuck = 0; mxGoTo = to; mxGoFrom = pos.xy;
		if (!mxEdgeOk) mxEdge = mxGuess;                        // (his gun on where it should be, as he comes round)
		wsHas = false; wsStage = 0; wsEase = false;
		nMxCheck++;
		Say(String.Format("MIND he goes and looks, %.0f to walk, %.0f from you", (mxGoTo - pos.xy).Length(), (mxGoTo - leader.pos.xy).Length()));
	}
	private void MxCheckOver(String why)
	{
		if (mxGo == 0) return;
		mxGo = 0;
		wsHas = false; wsStage = 0;
		if (hand != null && leader != null) HallTrail();             // (your trail, at the newest crumb he can walk straight to)
		Say("MIND done looking: " .. why);
	}
	// (marine.zs Think, after TsMove) true: it moved him this tic
	bool MxCornerMove()
	{
		if (mxGo == 0) return false;
		int now = level.maptime;
		String why = KxOn() ? MxCheckWhy() : "he is not so sharp";
		if (why != "") { MxCheckOver(why); return false; }
		if (foe != null && foeSeen == now) { if (mxGo < 3 && foe == mxLostOf) nMxFound++; MxCheckOver("there it is"); return false; }
		WsLines();
		if (WsInLine(pos.xy, WS_LINE, 0, 1, true) >= 0) { MxCheckOver("he is in your line"); return false; }      // (place.zs takes him out of it)
		if (now > mxGoTic + MX_LOOK_FOR) { MxCheckOver("too long"); return false; }
		if (mxGo == 2 && now >= mxGoAt)
		{
			// nobody. Back to you: straight, or first the way he came
			if (CheckSight(leader) && WsWay(pos.xy, pos.z, leader.pos.xy)) { MxCheckOver("nobody there"); return false; }
			mxGo = 3; mxGoTic = now; mxGoTo = mxGoFrom; mxGoStuck = 0;
		}
		double fast = 0; Vector2 way = (0, 0);
		if (mxGo != 2)
		{
			Vector2 d = mxGoTo - pos.xy;
			double left = d.Length();
			if (left < 12.0)
			{
				if (mxGo == 3) { MxCheckOver("he is back"); return false; }
				mxGo = 2; mxGoTic = now; mxGoAt = now + random[RSQCO_Move](25, 45);
				mxEdge = mxGuess;                                       // (his gun on where it should be, now that he sees that)
			}
			else
			{
				way = d / left;
				if (!WsStep(way, min(left, 32.0))) { MxCheckOver("no floor that way"); return false; }
				// (your gun is across his way: he waits for it, not in it)
				if (WsInLine(pos.xy + way * 32.0, WS_LINE, 0, 1) < 0) fast = min(FM_SPEED + 1.0, left);
				if (fast > 1.0 && now > mxGoTic + 8 && (pos.xy - lastPos.xy).Length() < 0.7) mxGoStuck++;
				if (mxGoStuck > 12) { MxCheckOver("something is in his way"); return false; }
			}
		}
		if (mxGo == 2 && foe == null && !KxWatches()) KxWatch(mxGuess, max(mxGoAt - now, 9), true);
		vel.xy = way * fast;
		bool going = fast > 1.0;
		Vector3 at3 = mxGo == 1 ? mxEdge : mxGuess;
		wantYaw = mxGo == 3 ? atan2(way.y, way.x) : foe != null ? aimYaw : atan2(at3.y - pos.y, at3.x - pos.x);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = mxGo == 3 ? pos + (way.x * 256.0, way.y * 256.0, 38.0) : at3;
		wantGesture = going ? 1 : 0;
		if (ackTics > 0) ackTics--;
		SqDone(going);                                              // (squad.zs: his legs, and none of this is being stuck)
		return true;
	}

	// ------------------------------------------------------------------------------------------------ 3: standing guard
	// (marine.zs Think, at his post, standing) true: he has a way in to watch, and wantYaw is on it
	bool MxGuards()
	{
		int now = level.maptime;
		if (!KxOn() || !staying || sent || foe != null || ackTics > 0 || leader == null || NotYours() || RetreatOn() || InHall() || lsCue != "" || InRoom()) return false;
		if (KxWatches())
		{
			// (he heard one, or was hit: that first. sharp.zs)
			wantYaw = atan2(kxAt.y - pos.y, kxAt.x - pos.x);
			return true;
		}
		if (!mxWaysHad || (mxWaysStep == 0 && now >= mxWaysNext) || (pos.xy - mxWaysAt).Length() > MX_GUARD_FROM)
		{
			mxWaysHad = true; mxWaysAt = pos.xy; mxWaysNext = now + 700; mxWaysK = 0;
			mxWayX.Clear(); mxWayY.Clear(); mxWayZ.Clear();
			mxWaysOf = RSQCO_Tac.Ready() ? RSQCO_Tac.AreaAt(pos) : -1;
			mxWaysStep = mxWaysOf >= 0 ? 1 : 2;
		}
		if (mxWaysStep == 1) MxWayGate(); else if (mxWaysStep == 2) MxWayFan();
		if (mxWaysStep != 0) return true;                               // (half a second. He stands as he stood)
		int n = mxWayX.Size();
		if (n == 0) return false;
		if (now >= mxTurnTic || mxGuardTic < now - 1)
		{
			bool fresh = mxGuardTic < now - 1;
			mxTurnTic = now + random[RSQCO_Move](50, 110);              // (ReGameDLL: 35 to 70; he is in no hurry)
			mxAtYou = !fresh && !mxAtYou && random[RSQCO_Move](0, 3) == 0 && CheckSight(leader);
			if (mxAtYou) mxTurnTic = now + 30;
			else
			{
				mxWayI = fresh ? mate : mxWayI + 1;                      // (two of them do not begin with the same one)
				nMxGuard++;
			}
		}
		mxGuardTic = now;
		int i = mxWayI % n;
		mxGuardAt = (mxWayX[i], mxWayY[i], mxWayZ[i]);
		wantYaw = atan2(mxGuardAt.y - pos.y, mxGuardAt.x - pos.x);
		if (mxAtYou) mxGuardAt = leader.pos + (0, 0, leader.height * 0.9);      // (his head only)
		return true;
	}
	// (marine.zs LookNow)
	bool MxOnGuard() { return mxGuardTic == level.maptime && mxGuardTic > 0; }

	private void MxWayAdd(Vector3 p) { mxWayX.Push(p.x); mxWayY.Push(p.y); mxWayZ.Push(p.z); nMxWays++; }
	// the gates of the room he is in (tacmind.zs), one a tic: those he can see
	private void MxWayGate()
	{
		int k = mxWaysK++;
		int g = k < 24 && mxWayX.Size() < MX_WAYS ? RSQCO_Tac.AreaGate(mxWaysOf, k) : -1;
		if (g < 0)
		{
			mxWaysStep = mxWayX.Size() > 0 ? 0 : 2;                      // (he sees none of them from there: he looks about)
			mxWaysK = 0;
			return;
		}
		Vector3 p = RSQCO_Tac.GatePos(g) + (0, 0, 40.0);
		double far = (p.xy - pos.xy).Length();
		if (far < 48.0 || far > 1400.0) return;
		if (WsRay(pos + (0, 0, 41.0), p, false)) MxWayAdd(p);
	}
	// sixteen looks round, one a tic: where it is suddenly deeper than beside it there is an opening. And the longest of them
	private void MxWayFan()
	{
		if (mxWaysK < 16)
		{
			FLineTraceData tr;
			LineTrace(mxWaysK * 22.5, 1024.0, 0, TRF_THRUACTORS, 41.0, 0, 0, tr);
			mxFan[mxWaysK] = tr.HitType == TRACE_HitNone ? 1024.0 : tr.Distance;
			mxWaysK++;
			return;
		}
		mxWaysStep = 0;
		int most = 0;
		for (int i = 1; i < 16; i++) if (mxFan[i] > mxFan[most]) most = i;
		bool last = false;
		for (int i = 0; i < 16 && mxWayX.Size() < MX_WAYS; i++)
		{
			double far = mxFan[i], beside = min(mxFan[(i + 15) % 16], mxFan[(i + 1) % 16]);
			bool open = i == most || (!last && far >= 160.0 && far > beside + 128.0);
			last = open;
			if (!open || far < 64.0) continue;
			double r = min(far - 16.0, 512.0);
			MxWayAdd(pos + (cos(i * 22.5) * r, sin(i * 22.5) * r, 41.0));
		}
	}

	// ------------------------------------------------------------------------------------------------ 4: he has to notice it
	private bool MxStrikes(Actor mo)
	{
		if (mo.CurState == null) return false;
		return (mo.MissileState != null && mo.InStateSequence(mo.CurState, mo.MissileState)) || (mo.MeleeState != null && mo.InStateSequence(mo.CurState, mo.MeleeState));
	}
	// (marine.zs Pick, signals.zs SgSeen) has he noticed this one? No line looked along, no dice
	const MX_SLOW = 0;
	bool MxMayTake(Actor mo)
	{
		// (OUT SINCE 2026-12-28 13:50. On the range his first shot at one far off came after 19 to 31 tics, the present Companion's after 10 to 18, and in the plain fight he
		// killed less. NOTHING NEW MAY MAKE HIM SLOWER TO THE FIRST SHOT. The reckoning stays below for a hunt or a hard game; MX_SLOW 1 brings it back)
		if (MX_SLOW == 0) return true;
		if (!KxOn() || duelOn || mo == null || leader == null || mo == foe || mo == thatFoe || mo == bnHurtBy || mo == rvOwn || mo.bBoss) return true;
		if (Distance3D(mo) < MX_NOTICE_IN || HisLately(mo)) return true;
		if (mo.target == leader && mo.Distance2D(leader) < 512.0) return true;      // (he is never slow for you)
		if (YouOwe(mo) || TandemFirst(mo) > 0) return true;
		int k = mxNoteWho.Find(mo);
		if (k == mxNoteWho.Size()) return bnWho.Size() >= BN_MOST || mo.Distance2D(leader) >= BN_FAR;      // (the brain does not keep it: as it was. Else it has only just woken)
		if (mxNoteMuch[k] < 1.0 && MxStrikes(mo)) mxNoteMuch[k] = 1.0;
		return mxNoteMuch[k] >= 1.0;
	}
	// every BN_SENSE tics: a little more of each he can see (YaPB's numbers, a second: 12 over 1 and the distance in 200s, and what makes it more or less)
	private void MxNotes()
	{
		for (int i = mxNoteWho.Size() - 1; i >= 0; i--)
		{
			if (mxNoteWho[i] != null && bnWho.Find(mxNoteWho[i]) != bnWho.Size()) continue;
			mxNoteWho.Delete(i); mxNoteMuch.Delete(i); mxNoteX.Delete(i); mxNoteY.Delete(i); mxNoteGone.Delete(i); mxNoteHalf.Delete(i);
		}
		bool alert = foe != null || (lastFoeTic > 0 && level.maptime < lastFoeTic + 70);
		for (int i = 0; i < bnWho.Size(); i++)
		{
			Actor mo = bnWho[i];
			if (mo == null) continue;
			int k = mxNoteWho.Find(mo);
			if (k == mxNoteWho.Size())
			{
				mxNoteWho.Push(mo); mxNoteMuch.Push(0); mxNoteX.Push(mo.pos.x); mxNoteY.Push(mo.pos.y); mxNoteGone.Push(0); mxNoteHalf.Push(0);
			}
			Vector2 went = (mo.pos.x - mxNoteX[k], mo.pos.y - mxNoteY[k]);
			double pace = went.Length() * 35.0 / BN_SENSE;
			mxNoteX[k] = mo.pos.x; mxNoteY[k] = mo.pos.y;
			if (bnSeeHim[i] == 0)
			{
				mxNoteGone[k] += BN_SENSE;
				if (mxNoteGone[k] > 88 && mo != foe) mxNoteMuch[k] = 0;      // (2.5 s out of his sight: from the start)
				continue;
			}
			mxNoteGone[k] = 0;
			double was = mxNoteMuch[k];
			if (was >= 1.0) continue;
			double far = Distance3D(mo);
			double r = 12.0 / (1.0 + far / 200.0);
			r *= pace > 200.0 ? 2.5 : pace > 30.0 ? 1.5 : 0.8;
			if (mxNoteHalf[k] != 0) r *= 0.4;
			if (mo.CurSector != null && mo.CurSector.lightlevel < 96 && !mo.bBright) r *= 0.6;
			if (MxShady(mo)) r *= 0.5;
			r *= 0.7 + 0.6 * kxHow;
			if (alert) r *= 2.0;
			r = max(r, 0.4);                                            // (never longer than two seconds and a half)
			if (far < MX_NOTICE_IN || MxStrikes(mo)) r = 100.0;
			mxNoteMuch[k] = was + r * BN_SENSE / 35.0;
			if (mxNoteMuch[k] >= 1.0 && was > 0)
			{
				nMxNoted++;
				Say(String.Format("MIND he makes out a %s, %.0f off", mo.GetClassName(), far));
			}
		}
	}
	// is its middle behind something? One of those he has not made out yet
	private void MxNoteLook()
	{
		int n = mxNoteWho.Size();
		for (int g = 0; g < n && g < BN_MOST; g++)
		{
			mxNoteAsk = (mxNoteAsk + 1) % n;
			Actor mo = mxNoteWho[mxNoteAsk];
			if (mo == null || mxNoteMuch[mxNoteAsk] >= 1.0 || mxNoteGone[mxNoteAsk] > 0 || !BnSeesHim(mo)) continue;
			mxNoteHalf[mxNoteAsk] = WsRay(pos + (0, 0, 41.0), mo.pos + (0, 0, mo.height * 0.5), false) ? 0 : 1;
			return;
		}
	}

	// ------------------------------------------------------------------------------------------------ 5: shadows
	private bool MxShady(Actor mo) { return mo != null && (mo.bShadow || mo.bStealth); }      // (a blur sphere sets the first on you)
	// what he aims at, a little to one side of it. It is the shot that goes there, not only the look of it
	private Vector3 MxShadow(Vector3 plain, Vector3 eye)
	{
		if (!MxShady(foe)) { mxDimOf = null; mxDimNow = 0; return plain; }
		int now = level.maptime;
		if (foe != mxDimOf)
		{
			mxDimOf = foe; mxDimFrom = now; mxDimHp = foe.health; mxDimHit = 0; mxDimNext = 0; mxDimNow = 0;
			nMxDim++;
		}
		if (foe.health < mxDimHp) mxDimHit = now;                       // (blood shows where it is)
		mxDimHp = foe.health;
		if (now >= mxDimNext) { mxDimNext = now + random[RSQCO_Shot](9, 20); mxDimTo = frandom[RSQCO_Shot](-1.0, 1.0); }
		double w = MX_DIM * clamp((Distance2D(foe) - foe.radius - 96.0) / 416.0, 0.0, 1.0);
		if (mxDimHit > 0 && now < mxDimHit + 35) w *= 0.4;
		if (now > mxDimFrom + 105) w *= 0.6;                            // (he has got used to it)
		if (person == PE_ROOKIE && !duelOn) w *= 1.3;
		mxDimNow += (mxDimTo * w - mxDimNow) * 0.15;
		if (abs(mxDimNow) < 0.1) return plain;
		Vector3 d = plain - eye;
		double c = cos(mxDimNow), s = sin(mxDimNow);
		Vector3 q = eye + (d.x * c - d.y * s, d.x * s + d.y * c, d.z);
		if (!duelOn && kxOf == foe) kxTo = q;                           // (a rocket of his too; and KxTooNear asks about where it really goes)
		return q;
	}

	// ------------------------------------------------------------------------------------------------ 6: left alone
	// ANOTHER MOD CAN SAY "NOT THIS ONE" (hostages, men who have given up, a boss who must live a while). No link to this pack is needed: write a Service with
	// "RSQCO_Veto" somewhere in its class's name. Any number of them; the first that says no is enough.
	//
	//     class MyMod_RSQCO_Veto : Service
	//     {
	//         override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	//         {
	//             if (request != "target") return 0;
	//             return objectArg is "MyHostage" ? 1 : 0;
	//         }
	//     }
	//
	//   request "target"; objectArg the monster; stringArg and nameArg its class; intArg which marine asks (0 Rip, 1 and 2 his squad)
	//   answer  0  he may. Asked again a second later: a man may give himself up in the middle of a fight
	//           1  never. Remembered: it is not asked about again
	//           2  not now: he leaves it alone and asks again in five seconds
	// What is left alone is no enemy to him at all: he does not aim at it, count it, or hurt it with a bullet that finds it on the way to another.
	// (hall.zs HallSpares, which Hostile and his pellets ask)
	bool MxVetoed(Actor mo)
	{
		if (mo == null || !mo.bIsMonster || mo.health <= 0 || mxVetoAny == 1 || !KxOn()) return false;
		if (mxVetoAny == 0)
		{
			let any = ServiceIterator.Find("RSQCO_Veto");
			mxVetoAny = any.Next() != null ? 2 : 1;
			if (mxVetoAny == 1) return false;
		}
		int now = level.maptime;
		int k = mxVetoWho.Find(mo);
		if (k < mxVetoWho.Size() && (mxVetoSays[k] == 1 || now < mxVetoTic[k] + (mxVetoSays[k] == 2 ? 175 : 35))) return mxVetoSays[k] != 0;
		int says = 0;
		let it = ServiceIterator.Find("RSQCO_Veto");
		for (int n = 0; n < 32 && says == 0; n++)
		{
			Service sv = it.Next();
			if (sv == null) break;
			says = clamp(sv.GetInt("target", mo.GetClassName() .. "", mate, 0, mo, mo.GetClassName()), 0, 2);
		}
		// (found again: an answer may have asked him something, and so filled this in)
		k = mxVetoWho.Find(mo);
		int before = 0;
		if (k == mxVetoWho.Size())
		{
			if (k >= 512) { mxVetoWho.Delete(0); mxVetoSays.Delete(0); mxVetoTic.Delete(0); }
			mxVetoWho.Push(mo); mxVetoSays.Push(says); mxVetoTic.Push(now);
		}
		else { before = mxVetoSays[k]; mxVetoSays[k] = says; mxVetoTic[k] = now; }
		if (says != 0 && before == 0) { nMxVeto++; Say(String.Format("MIND another mod: leave the %s alone", mo.GetClassName())); }
		return says != 0;
	}
	private void MxVetoClean()
	{
		for (int i = mxVetoWho.Size() - 1; i >= 0; i--)
		{
			if (mxVetoWho[i] != null && mxVetoWho[i].health > 0) continue;
			mxVetoWho.Delete(i); mxVetoSays.Delete(i); mxVetoTic.Delete(i);
		}
	}

	// ------------------------------------------------------------------------------------------------ 7: which side
	// (place.zs WsFlip, marine.zs FightMove) only when he changes sides of his own accord: a step that can not be made still turns him about at once.
	// 1 and -1 are theirs: 1 is to his left as he faces it
	int MxOffSide(int side)
	{
		if (!KxOn() || foe == null || foeSeen < level.maptime - 9) return side;
		double off = DeltaAngle(foe.angle, foe.AngleTo(self));
		if (abs(off) < 8.0) return side;                                // (it faces him: either)
		if (frandom[RSQCO_Move](0.0, 1.0) > 0.7 * kxHow) return side;     // (YaPB: three in ten the other way, so that he can not be read)
		nMxOff++;
		return off > 0 ? -1 : 1;
	}
	// (marine.zs FightMove, a saw in his hands) slantwise, by the clock of his sidestep; straight for the last of it, and when there is no floor that way
	Vector2 MxSlant(Vector2 fwd, Vector2 side, double far, int k)
	{
		if (!KxOn() || k > 0 || far < 160.0) return fwd;
		Vector2 way = (fwd + side * (0.8 * fmSide)).Unit();
		if (!Walkable(pos, (pos.xy + way * 40.0, pos.z))) return fwd;
		if (mxWeaveTic != fmTic) { mxWeaveTic = fmTic; nMxWeave++; }
		return way;
	}
}
