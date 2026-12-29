// RSQ Companion: A DUEL OF SABERS (the owner, 2026-12-24 11:06: "may as well learn the saber too, a lightsaber duel sounds fun"; the build order,
// notes/WORK_ORDER.md H1 to H5 and H7; his yes to RSQ Saber telling Rip where the blade is, 11:37). Run on the rig: notes/TO_TEST.md.
//
// WHEN. In a 1 v 1 (duel.zs), in Hunt Me and in Against Me, for as long as you have an RSQ Saber in a hand. He puts his gun away and lights a
// saber in his RIGHT hand. Put yours away and he has his gun again. No new order and no new key. Without RSQ Saber, or with an
// RSQ Saber too old to say where its blade is ("blade.tells"), the 1 v 1 is the gunfight it was.
//
// HOW YOU SEE IT. He waits out of reach, his blade on the side yours is on. He steps in, draws the blade back so you can see which way it
// will come, and cuts on one of SEVEN LINES. Put your blade in its way and it stops there; MEET it with a swing of your own and his arm is
// thrown wide and he is open for a second. Swing at him and he puts his blade across yours, if he has read it right. After every touch
// both of you stand off a moment. Real Damage on: health, and DOWN at the end of it. Off: the first to three touches.
//
// NOTHING OF YOURS IS EVER STOPPED, SHAKEN OR MOVED: your arm goes on, and it is he who gives way (what every VR sword game found was
// looked up for: notes/SABER_REPORT.md).
//
// WHERE THE NUMBERS COME FROM
//   the seven lines    Jedi Academy's (bg_saber.c 158 to 171; read, nothing of its code is here): each corner and side to its opposite, and
//                      straight down. After one cut the next starts where the last ended, as its chains do
//   his mood           Jedi Academy's one number, 1 to 7: under 4 he keeps back, over 5 he comes in; what moves it is in SvMood's callers and
//                      is that game's too (NPC_AI_Jedi.c 868 to 903, 4012 to 4222)
//   the pace of a cut  the filmed man's (Carnegie Mellon 02_08, "slash" in his table of moves): how far along its way his hand was on every
//                      tic. THE LINES, THE DRAWING BACK AND THE BLADE'S TURN ARE THIS LANE'S: one filmed cut turned to seven
//   open after a parry 31 tics: 900 ms, For Honor's patch 1.19 for a parried light blow
//   a swing, a parry   RSQ Saber's own: ubqs_swing_cut to cut, 6 units a tic and going into the other blade to parry (ubqs_blade.zs ParryGain)
//   his answer         along the line you struck, "to hit the unguarded area", and a cut of his is dropped when he is hit (Touche, CHI 2020)
//   flailing           two swings that met nothing and there is no parry until you have been quiet (Sekiro's rule: a guard pressed over and over)
//   EVERY OTHER NUMBER IS THIS LANE'S OWN. The reach, the pace and which guard stops which cut were tried outside the game, in Python (his cuts
//   reach to 50 units, a blade held on the side a line comes from stops it, one held anywhere else does not); nothing has been run.
//
// VISUAL SPACE, as body.zs: map z times the level's pixel stretch. All of the blades' geometry is in it.

// a place, for RSQ Saber to make its sparks at (its service, "blade.meets"): its target is the player
class RSQCO_Spot : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOTELEPORT
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

extend class RSQCO_Marine
{
	// ---- what he is doing
	const SVS_WAIT = 0;             // out of reach, his guard up
	const SVS_IN = 1;               // stepping in
	const SVS_SHOW = 2;             // the blade drawn back, for you to see
	const SVS_CUT = 3;
	const SVS_STOPPED = 4;          // his cut was stopped: the blade comes back
	const SVS_OPEN = 5;             // parried: his arm is thrown wide
	const SVS_GUARD = 6;            // his blade is across yours
	const SVS_OUT = 7;              // stepping out
	const SVS_HURT = 8;
	const SVS_REST = 9;             // after a touch: both stand off
	const SVS_LOCK = 10;            // blades held together

	const SVD_WAIT = 78.0;          // units between your middles at which he waits (bold: SVD_BOLD, careful: SVD_SHY)
	const SVD_BOLD = 70.0;
	const SVD_SHY = 92.0;
	const SVD_STRIKE = 46.0;        // ...and at which he strikes: his arm is 17 and the blade 31 with its hilt
	const SVD_BEGIN = 62.0;         // stepping in, he draws the blade back from here
	const SVD_FAR = 260.0;          // further than this he comes after you as in any 1 v 1
	const SV_STEP = 5.0;            // units a tic: FM_SPEED, what his filmed steps can carry
	const SV_HILT = 5.0;            // units from the middle of the hilt to where the blade starts (blade.zs: 8 of its model's units)
	const SV_COCK = 110.0;          // degrees the blade is behind its line when it is drawn back
	const SV_PAST = 75.0;           // ...and past it at the end
	const SV_MEET = 0.6;            // how far through the filmed hand's way the blade is on you
	const SV_FROM = 8.0;            // the filmed cut is played from this tic of it (before it the hand hardly moves)
	const SV_TO = 28.0;             // ...to this one
	const SV_BODY = 9.0;            // units from the middle of a body that a blade is in it
	const SV_ASSIST = 3.0;          // more for yours, as RSQ Saber's cut has (its pad, 3)
	const SV_NEAR = 4.5;            // blades this near each other have met
	const SV_PARRY = 6.0;           // units a tic: RSQ Saber's own parry
	const SV_OPENFOR = 31;
	const SV_TOUCH = 34;            // with Real Damage off, of DU_PRETEND: three touches

	bool svOn;
	int svState, svSince;           // what he is doing, and since when
	int svLine;                     // the cut: 0 to 6 (SvLineY, SvLineZ)
	double svPh;                    // the filmed tic of it
	double svRate;
	int svShow;                     // tics the blade is drawn back for
	int svChain;                    // cuts in a row
	bool svFeint, svSpent;          // it will turn into another; this cut has met something
	int svMoodIs, svMoodNext, svNext, svThink;
	int svSideTill, svSideNo; double svSideWay;
	int svLostTic, svAway; double svBest;
	// his arm: where the hilt is from his right shoulder and which way the blade points, toward you / to his left / up (SvFrame), and his chest
	double svRx, svRy, svRz, svDx, svDy, svDz, svTw, svBn;
	double svWx, svWy, svWz;        // ...where he is bringing it (SvAsk, a vector at a time)
	double svVx, svVy, svVz;
	double svArm;                   // the length of his arm
	Vector3 svSh;                   // his right shoulder last tic
	Vector3 svFw, svLf;             // toward you, and his left
	// the blades, a tic ago
	bool svHisHas; Vector3 svHisB, svHisT, svHisV;
	bool svYouHas[4];
	double svYouB[12], svYouT[12];
	double svYouE[2];               // how hard each of your hands swings
	bool svYouLit[4];
	double svNowB[12], svNowT[12];
	double svStep[6];               // and each tip's own step
	// your swing, as he reads it
	int svSwing[2], svQuiet[2];     // is this hand swinging (1), and has that swing met something (2); tics since it slowed
	int svSeen; bool svRight;       // since when he sees one coming, and whether he reads it right
	int svFrom;                     // which of your blades it is
	double svTy, svTz;              // the way it moves, as he sees it: to his left, and up
	int svWay, svSame, svStreak;    // the way you struck last, how often in a row, how many he has read in a row
	double svFlail; int svFlailTic;
	double svSideY[16], svSideZ[16]; int svSideAt;       // where your blade was, for a man who takes a moment to see it
	int svMetTic;
	// blades held together
	int svLockNext, svLockFor, svLockBy; double svPush; Vector3 svLockAt;
	double svS, svU;                // SvGap's answer: how far along each of the two
	Actor svSpot;
	transient Service svAsk;
	transient CVar cvSvSkill, cvSvLock, cvSvCut;
	int nSvCut, nSvStopped, nSvParry, nSvGuard, nSvYou, nSvHim, nSvLock;

	int SvSkill()
	{
		if (cvSvSkill == null) cvSvSkill = CVar.FindCVar("rsqco_saberskill");
		return cvSvSkill != null ? clamp(cvSvSkill.GetInt(), 0, 2) : 1;
	}
	// one of three, by his skill
	double SvBy(double easy, double normal, double hard) { int k = SvSkill(); return k == 0 ? easy : k == 1 ? normal : hard; }

	// is it to be sabers?
	bool SvWanted()
	{
		if (!DuelLive() || isDown || heDown || body == null || leader == null || leader.health <= 0) return false;
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_SABER]) return false;
		if (cvBlade == null) cvBlade = CVar.FindCVar("rsqco_blade");
		if (cvBlade != null && !cvBlade.GetBool()) return false;
		if (!YourSaberOut()) return false;
		if (svAsk == null) svAsk = RSQCO_Series.Ask("UBQS_SaberService");
		return svAsk != null && svAsk.GetInt("blade.tells") == 1;
	}

	void SvStart()
	{
		int now = level.maptime;
		svOn = true;
		svMoodIs = 5 + RvMood(); svMoodNext = now + 70;
		svRx = 0; svRy = 0; svRz = -14; svDx = 0.3; svDy = 0; svDz = 0.95; svTw = 0; svBn = 0;
		svHisHas = false;
		for (int k = 0; k < 4; k++) svYouHas[k] = false;
		svSwing[0] = 0; svSwing[1] = 0;
		svGuarded = false; svSpent = false; svFeint = false;
		svSeen = 0; svFlail = 0; svStreak = 0; svSame = 0; svWay = -1;
		svChain = 0; svAway = 0; svBest = 100000; svLostTic = now;
		svLockNext = now + 175;
		svNext = now + 45;
		sbMove = SB_NONE; sbOut = false;                        // (whatever his other blade was at: blade.zs)
		if (body != null) body.shotOn = false;
		SvBegin(SVS_REST);
		A_StartSound("ubqs/on", CHAN_AUTO);
		Say("SABER out");
	}

	void SvStop()
	{
		if (!svOn) return;
		svOn = false;
		if (body != null) body.saber = false;
		if (sbProp != null) sbProp.bInvisible = true;
		A_StartSound("ubqs/off", CHAN_AUTO);
		Say(String.Format("SABER away: he cut %d times, %d stopped, %d parried; he stopped %d of yours; touches you %d, him %d; %d locks", nSvCut, nSvStopped, nSvParry, nSvGuard, nSvYou, nSvHim, nSvLock));
	}

	void SvBegin(int what) { svState = what; svSince = level.maptime; }

	void SvMood(int by) { svMoodIs = clamp(svMoodIs + by, 1, 7); }

	// THE SEVEN LINES, as he sees them: y to his left, z up; the way the blade travels
	double SvLineY(int l)
	{
		static const double t[] = { -0.707, -1.0, -0.707, 0.707, 1.0, 0.707, 0.0 };
		return t[clamp(l, 0, 6)];
	}
	double SvLineZ(int l)
	{
		static const double t[] = { -0.707, 0.0, 0.707, 0.707, 0.0, -0.707, -1.0 };
		return t[clamp(l, 0, 6)];
	}

	// a cut to begin with, or one that starts where the last ended
	int SvPickLine(bool follow)
	{
		if (!follow) return random[RSQCO_Shot](0, 6);
		double y = SvLineY(svLine), z = SvLineZ(svLine);
		int at0 = random[RSQCO_Shot](0, 6);
		for (int i = 0; i < 7; i++)
		{
			int l = (at0 + i) % 7;
			if (SvLineY(l) * y + SvLineZ(l) * z <= -0.7) return l;
		}
		return at0;
	}
	// the cut that goes the way your swing went
	int SvLineAlong(double y, double z)
	{
		int best = 1; double top = -9;
		for (int l = 0; l < 7; l++)
		{
			double w = SvLineY(l) * y + SvLineZ(l) * z;
			if (w > top) { top = w; best = l; }
		}
		return best;
	}

	// how far along its way the filmed hand is at this tic of the cut, 0 to 1. Row 29 of his table is the left wrist's place to his left; in
	// "slash" it goes from 0.76 to -0.94 of an arm (RQCMOVES.txt). Without the table: gently in and out.
	double SvFilm(double t)
	{
		if (body != null && body.mv != null && body.mv.ok)
		{
			int c = body.mv.Find("slash");
			if (c >= 0)
			{
				body.mv.Sample(c, t);
				return clamp((0.76 - body.mv.cur[29]) / 1.70, 0.0, 1.0);
			}
		}
		double x = clamp((t - SV_FROM) / (SV_TO - SV_FROM), 0.0, 1.0);
		return x * x * (3.0 - 2.0 * x);
	}

	// a map-space vector in his frame, and one of its parts
	double SvX(Vector3 v) { return v.x * svFw.x + v.y * svFw.y; }
	double SvY(Vector3 v) { return v.x * svLf.x + v.y * svLf.y; }

	// bring the arm there: part of what is left, a tic (1 is at once)
	void SvBring(Vector3 r, Vector3 d, double tw, double bn, double part)
	{
		svRx += (r.x - svRx) * part; svRy += (r.y - svRy) * part; svRz += (r.z - svRz) * part;
		Vector3 to = RSQCO_M.Norm(d, (0.3, 0, 0.95));
		Vector3 was = (svDx, svDy, svDz);
		// (pointing the opposite way there is no short way round: over the top)
		if ((was dot to) < -0.9 && part < 0.99) to = RSQCO_M.Norm(to + (0.3, 0.2, 1.2), (0, 0, 1));
		was = RSQCO_M.Norm(was + (to - was) * part, to);
		svDx = was.x; svDy = was.y; svDz = was.z;
		svTw += (tw - svTw) * part;
		svBn += (bn - svBn) * part;
	}

	// the cut's pose, q from -1 (drawn back) through 0 (on you) to 1 (past you). part: how much of the way to it this tic
	void SvCutPose(double q, double part)
	{
		double a = svArm;
		double ly = SvLineY(svLine), lz = SvLineZ(svLine);
		Vector3 c = (0, ly, lz);
		double ext = q < 0 ? 0.35 + 0.45 * (1.0 + q) : 0.8 - 0.3 * q;
		double side = q < 0 ? 0.45 * q : 0.4 * q;
		Vector3 h = (ext, 0.15 + ly * side, -0.1 + lz * side) * a;
		// what it is meant for: your neck, your belt or your thighs, by where the line comes from
		double ps = level.pixelstretch;
		double eye = (leader.player != null ? leader.player.viewz : leader.pos.z + 41.0) * ps;
		double foot = leader.pos.z * ps;
		double high = lz < -0.3 ? 0.84 : lz > 0.3 ? 0.5 : 0.66;
		Vector3 t = (leader.pos.x, leader.pos.y, foot + (eye - foot) * high);
		Vector3 rel = t - svSh;
		Vector3 aim = (max(SvX(rel), 20.0), SvY(rel), rel.z);
		Vector3 f = RSQCO_M.Norm(aim - h, (1, 0, 0));
		Vector3 cp = RSQCO_M.Norm(c - f * (f dot c), (0, 0, -1));
		double phi = q < 0 ? SV_COCK * q : SV_PAST * q;
		SvBring(h, f * cos(phi) + cp * sin(phi), ly * 30.0 * q, -lz * 8.0 * q, part);
	}

	// standing guard: his blade to the side yours is on, as he saw it a moment ago
	void SvGuardPose(double part)
	{
		int late = int(SvBy(14, 9, 5));
		int i = (svSideAt + 16 - late) % 16;
		double y = clamp(svSideY[i] / 20.0, -1.0, 1.0), z = svSideZ[i];
		double a = svArm;
		if (z < -12.0) SvBring((0.55 * a, (0.15 + 0.3 * y) * a, -0.35 * a), (0.45, 0.7 * y, -0.45), 0, 4.0, part);
		else SvBring((0.55 * a, (0.1 + 0.3 * y) * a, -0.55 * a), (0.4, 0.55 * y, 0.85), 0, 2.0, part);
	}

	// ---- one step of his. along: toward you
	void SvGo(double along, double side)
	{
		Vector2 f = (svFw.x, svFw.y), l = (svLf.x, svLf.y);
		Vector2 go = f * along + l * side;
		double fast = go.Length();
		// (never backwards or sideways off a ledge or into a wall: he does not look where he steps)
		if (fast > 0.1 && (along < 0 || side != 0) && !Walkable(pos, (pos.xy + go / fast * 28.0, pos.z))) go = (0, 0);
		vel.xy = go;
	}

	// what your blades are doing (RSQ Saber's service). Every tic, with his own tic's place
	void SvReadYou()
	{
		double ps = level.pixelstretch;
		for (int h = 0; h < 2; h++)
		{
			svYouE[h] = svAsk.GetDouble("blade.eff", "", h, 0, leader);
			svStep[h * 3] = svAsk.GetDouble("blade.vx", "", h, 0, leader);
			svStep[h * 3 + 1] = svAsk.GetDouble("blade.vy", "", h, 0, leader);
			svStep[h * 3 + 2] = svAsk.GetDouble("blade.vz", "", h, 0, leader);
			for (int r = 0; r < 2; r++)
			{
				int k = h * 2 + r, j = k * 3;
				double len = svAsk.GetDouble("blade.len", "", h, r, leader);
				svYouLit[k] = len > 1.0;
				if (!svYouLit[k]) continue;
				// (the hand's height comes squashed and the blade's own way does not: ubqs_saber.zs, "THE ENGINE DIVIDES ONLY THE HAND'S Z")
				svNowB[j] = svAsk.GetDouble("blade.x", "", h, r, leader);
				svNowB[j + 1] = svAsk.GetDouble("blade.y", "", h, r, leader);
				svNowB[j + 2] = svAsk.GetDouble("blade.z", "", h, r, leader) * ps;
				svNowT[j] = svNowB[j] + svAsk.GetDouble("blade.dx", "", h, r, leader) * len;
				svNowT[j + 1] = svNowB[j + 1] + svAsk.GetDouble("blade.dy", "", h, r, leader) * len;
				svNowT[j + 2] = svNowB[j + 2] + svAsk.GetDouble("blade.dz", "", h, r, leader) * len;
			}
			// a swing begins and ends
			double e = svYouE[h];
			if (svSwing[h] == 0)
			{
				if (e >= 5.0) { svSwing[h] = 1; svQuiet[h] = 0; }
			}
			else if (e < 4.0)
			{
				if (++svQuiet[h] >= 2)
				{
					if (svSwing[h] == 1 && SvSwungHard(h)) { svFlail = min(svFlail + 1.0, 4.0); svFlailTic = level.maptime; }
					svSwing[h] = 0; svHard[h] = false;
				}
			}
			else svQuiet[h] = 0;
			if (e >= SvCutAt()) svHard[h] = true;
		}
		if (svFlail > 0 && level.maptime > svFlailTic + 35) { svFlail = max(svFlail - 1.0, 0.0); svFlailTic = level.maptime; }
		// where your blade is, for his guard: the first lit one's middle, from his shoulder
		for (int k = 0; k < 4; k++)
		{
			if (!svYouLit[k]) continue;
			int j = k * 3;
			Vector3 m = ((svNowB[j] + svNowT[j]) * 0.5, (svNowB[j + 1] + svNowT[j + 1]) * 0.5, (svNowB[j + 2] + svNowT[j + 2]) * 0.5) - svSh;
			svSideAt = (svSideAt + 1) % 16;
			svSideY[svSideAt] = SvY(m); svSideZ[svSideAt] = m.z;
			break;
		}
	}
	bool svHard[2];                 // this swing was fast enough to cut
	bool SvSwungHard(int h) { return svHard[h]; }
	double SvCutAt()
	{
		if (cvSvCut == null && !multiplayer) cvSvCut = CVar.FindCVar("ubqs_swing_cut");
		return cvSvCut != null ? max(cvSvCut.GetFloat(), 3.0) : 8.0;
	}

	// IS A SWING OF YOURS COMING AT HIM? As Jedi Academy asks it: the blade's own line carried on by its last step, against a line up his
	// middle. In how many tics, or 0. Which of your blades it is
	// is left in svFrom, and the way it moves in svTy and svTz.
	int SvComing()
	{
		double ps = level.pixelstretch;
		Vector3 foot = (pos.x, pos.y, pos.z * ps + 4.0), up = (0, 0, height * ps - 8.0);
		int soon = 0;
		for (int k = 0; k < 4; k++)
		{
			int h = k / 2;
			if (!svYouLit[k] || !svYouHas[k] || svSwing[h] != 1 || svYouE[h] < 5.0) continue;
			int j = k * 3;
			Vector3 b = (svNowB[j], svNowB[j + 1], svNowB[j + 2]), t = (svNowT[j], svNowT[j + 1], svNowT[j + 2]);
			Vector3 vb = b - (svYouB[j], svYouB[j + 1], svYouB[j + 2]), vt = t - (svYouT[j], svYouT[j + 1], svYouT[j + 2]);
			if (vt.Length() > 60.0) continue;                               // (a turn on the spot, a teleport)
			for (int n = 1; n <= 12; n++)
			{
				if (soon > 0 && n >= soon) break;
				Vector3 bn = b + vb * n, tn = t + vt * n;
				if (SvGap(bn, tn - bn, foot, up) > SV_BODY + 4.0) continue;
				soon = n;
				svFrom = k;
				Vector3 v = vb + (vt - vb) * svS;
				svTy = SvY(v); svTz = v.z;
				break;
			}
		}
		return soon;
	}

	// HIS BLADE BETWEEN YOURS AND HIS BODY, every tic of your swing anew (Touche: "put their sword across the trajectory"). Where the nearest point
	// of your blade is to the line up his middle, his crosses it a little nearer to him, square to yours and to the way in.
	// TRIED OUTSIDE THE GAME (2026-12-24, the same sums in Python: his own seven cuts turned round and swung at him at 1 to 3 times their pace):
	// read right he stops 6 or 7 of the 7 on Normal and Hard, on Easy only the slow ones; read wrong, about one in four. The one he misses
	// most comes from low on his right. The first way of doing it, a guess ahead along a straight line, stopped 2 to 4 of the 7.
	void SvBlockPose(double part)
	{
		int j = svFrom * 3;
		if (!svYouLit[svFrom] || svSwing[svFrom / 2] != 1) return;              // it is over, or it has been stopped: he holds it there
		double ps = level.pixelstretch;
		Vector3 foot = (pos.x, pos.y, pos.z * ps + 4.0), up = (0, 0, height * ps - 8.0);
		Vector3 b = (svNowB[j], svNowB[j + 1], svNowB[j + 2]);
		Vector3 e = (svNowT[j], svNowT[j + 1], svNowT[j + 2]);
		e -= b;
		SvGap(b, e, foot, up);
		Vector3 mid = foot + up * svU;
		Vector3 n0 = b + e * svS - mid;
		double far = n0.Length();
		Vector3 n = (SvX(n0), SvY(n0), n0.z);
		n = RSQCO_M.Norm(n, (1, 0, 0));
		if (n.x < 0.15) { n.x += 0.4; n = RSQCO_M.Norm(n, (1, 0, 0)); }         // (never behind himself)
		Vector3 d0 = RSQCO_M.Norm(e, (0, 0, 1));
		Vector3 lie = (SvX(d0), SvY(d0), d0.z);
		Vector3 m0 = mid - svSh;
		Vector3 c = (SvX(m0), SvY(m0), m0.z);
		double mine = c.y;                                                      // his middle, from his right shoulder
		c += n * clamp(far * 0.9, 15.0, 24.0);
		Vector3 d = lie cross n;
		if (!svRight) { c.y = 2.0 * mine - c.y; d.y = -d.y; }                   // read wrong: the other side of him
		d = RSQCO_M.Norm(d, (0.3, 0, 0.95));
		if (d.z < 0 && !(c.z < -14.0 && d.z < -0.4)) d = -d;                    // the point up, but for a cut at his legs
		d.x += 0.15;
		d = RSQCO_M.Norm(d, (0.3, 0, 0.95));
		SvBring(c - d * (SV_HILT + SB_LEN * 0.5), d, clamp(c.y - mine, -20.0, 20.0), 3.0, part);
	}

	// the nearest two lines come to each other: a0 + da and b0 + db. How far along each is left in svS and svU
	double SvGap(Vector3 a0, Vector3 da, Vector3 b0, Vector3 db)
	{
		Vector3 r = a0 - b0;
		double a = da dot da, e = db dot db, f = db dot r;
		double s = 0, t = 0;
		if (a < 0.0001 && e < 0.0001) { svS = 0; svU = 0; return r.Length(); }
		if (a < 0.0001) t = clamp(f / e, 0.0, 1.0);
		else
		{
			double c = da dot r;
			if (e < 0.0001) s = clamp(-c / a, 0.0, 1.0);
			else
			{
				double b = da dot db;
				double den = a * e - b * b;
				if (den > 0.0001) s = clamp((b * f - c * e) / den, 0.0, 1.0);
				t = (b * s + f) / e;
				if (t < 0) { t = 0; s = clamp(-c / a, 0.0, 1.0); }
				else if (t > 1) { t = 1; s = clamp((b - c) / a, 0.0, 1.0); }
			}
		}
		svS = s; svU = t;
		return ((a0 + da * s) - (b0 + db * t)).Length();
	}

	// what RSQ Saber does when blades meet, at that place (visual space). kind as its service says
	void SvMeets(int kind, Vector3 spot, int h)
	{
		if (svAsk == null || leader == null) return;
		Vector3 mp = (spot.x, spot.y, spot.z / level.pixelstretch);
		if (svSpot == null) svSpot = Spawn("RSQCO_Spot", mp, NO_REPLACE);
		if (svSpot == null) return;
		svSpot.SetOrigin(mp, false);
		svSpot.target = leader;
		svAsk.GetInt("blade.meets", "", kind, h, svSpot);
	}

	// ==== once a tic (Think). True: this tic is his saber's, and nothing else moves him
	bool SvTick()
	{
		if (!SvWanted()) { SvStop(); return false; }
		int now = level.maptime;
		if (!svOn) SvStart();
		foe = leader; foeSeen = now; foeAt = leader.pos; hadFoe = true;
		nextShot = max(nextShot, now + 2);
		body.saber = true;
		wantYaw = AngleTo(leader);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		aimYaw = angle; aimPitch = 0;
		svFw = (cos(wantYaw), sin(wantYaw), 0);
		svLf = (-svFw.y, svFw.x, 0);
		svArm = body.svArm > 1.0 ? body.svArm : 17.0;
		svSh = body.svSh;
		if (!body.svHas) svSh = (pos.x, pos.y, (pos.z + 36.0) * level.pixelstretch);
		SvReadYou();

		double gap = Distance2D(leader);
		bool sees = CheckSight(leader);
		// too far, out of sight, a ledge between, or no way in for two seconds: he comes as in any 1 v 1, his blade up
		if (!sees || gap > SVD_FAR || abs(leader.pos.z - pos.z) > MaxStepHeight + 8.0 || now < svAway)
		{
			if (svState != SVS_WAIT) SvBegin(SVS_WAIT);
			SvGuardPose(0.2);
			SvShowArm();
			svBest = 100000; svLostTic = now;
			return false;
		}
		wantGesture = 0;
		int t = now - svSince;
		double keep = svMoodIs < 4 ? SVD_SHY : svMoodIs > 5 ? SVD_BOLD : SVD_WAIT;
		if (now >= svMoodNext) { svMoodNext = now + random[RSQCO_Shot](70, 175); SvMood(1); }       // your saber is out: he grows bolder

		// ---- A SWING OF YOURS. He sees it, takes his moment, and puts his blade across it, or across the wrong side
		int soon = SvComing();
		bool free = svState == SVS_WAIT || svState == SVS_IN || svState == SVS_OUT || svState == SVS_REST || svState == SVS_GUARD;
		if (soon > 0 && free)
		{
			if (svSeen == 0)
			{
				svSeen = now;
				int way = int((atan2(svTz, svTy) + 382.5) / 45.0) % 8;
				if (way == svWay) svSame++; else { svWay = way; svSame = 0; }
				double read = SvBy(0.55, 0.75, 0.90) + (svSame >= 2 ? 0.15 : 0.0);
				if (svStreak >= int(SvBy(3, 4, 7))) read = 0;                       // he has had enough of them: this one is yours
				svRight = frandom[RSQCO_Shot](0, 1) < read;
				if (svRight) svStreak++; else svStreak = 0;
			}
			if (svState != SVS_GUARD && now - svSeen >= int(SvBy(4, 2, 1))) { svGuarded = false; SvBegin(SVS_GUARD); }      // (a stop left over from a guard he was hit out of is not this one's)
			t = now - svSince;
		}
		else if (soon == 0 && svState != SVS_GUARD) svSeen = 0;

		if (svState == SVS_WAIT) SvWait(gap, keep);
		else if (svState == SVS_IN)
		{
			SvGo(gap > SVD_STRIKE ? SV_STEP : 0, 0);
			SvGuardPose(0.3);
			if (gap <= SVD_BEGIN || t > 24) { if (gap <= SVD_BEGIN + 12.0) SvDraw(false, 1.0); else SvBegin(SVS_WAIT); }
		}
		else if (svState == SVS_SHOW)
		{
			SvGo(gap > SVD_STRIKE ? SV_STEP : gap < SPACE + 2.0 ? -3.0 : 0, 0);
			SvCutPose(-1.0, t < svShow * 0.7 ? 0.35 : 0.6);
			if (svFeint && t >= svShow * 0.7) { svFeint = false; svLine = SvPickLine(false); SvBegin(SVS_SHOW); }      // not that one: this one
			else if (t >= svShow) { SvBegin(SVS_CUT); svPh = SV_FROM; svSpent = false; nSvCut++; A_StartSound("ubqs/swing", CHAN_AUTO); }
		}
		else if (svState == SVS_CUT)
		{
			SvGo(gap > SVD_STRIKE ? SV_STEP * 0.8 : gap < SPACE + 2.0 ? -3.0 : 0, 0);
			svPh += svRate;
			SvCutPose(SvQ(), 1.0);
			if (svPh >= SV_TO) SvAfterCut();
		}
		else if (svState == SVS_STOPPED)
		{
			SvGo(gap < keep && t < 14 ? -3.5 : 0, 0);
			if (t < 7) SvCutPose(-0.7, 0.3); else SvGuardPose(0.25);
			if (t >= 14) SvBegin(SVS_OUT);
		}
		else if (svState == SVS_OPEN)
		{
			// his arm thrown wide, his chest open to you
			SvGo(t < 6 ? -4.0 : 0, 0);
			if (t < SV_OPENFOR - 8) SvBring((-0.1 * svArm, -0.85 * svArm, 0.35 * svArm), (-0.45, -0.8, 0.4), -36.0, -13.0, 0.35);
			else SvGuardPose(0.25);
			if (t >= SV_OPENFOR) SvBegin(SVS_OUT);
		}
		else if (svState == SVS_GUARD)
		{
			SvGo(gap < SPACE + 2.0 ? -3.0 : 0, 0);
			if (soon > 0) svSeen = now;
			SvBlockPose(0.6);
			if (svGuarded && t >= 6) { svGuarded = false; svSeen = 0; SvAnswer(gap); }
			else if (now - svSeen > 8 || t > 40) { svGuarded = false; svSeen = 0; SvBegin(SVS_WAIT); }
		}
		else if (svState == SVS_OUT)
		{
			SvGo(gap < keep ? -SV_STEP : 0, svSideWay * 1.5);
			SvGuardPose(0.3);
			if (gap >= keep - 4.0 || t > 24) { SvBegin(SVS_WAIT); svNext = max(svNext, now + int(SvBy(52, 38, 24))); }
		}
		else if (svState == SVS_HURT)
		{
			SvGo(t < 10 ? -5.0 : 0, 0);
			SvBring((0.35 * svArm, -0.35 * svArm, -0.75 * svArm), (0.5, -0.3, -0.5), -14.0, 16.0, t < 10 ? 0.3 : 0.1);
			if (t >= 18) SvBegin(SVS_REST);
		}
		else if (svState == SVS_REST)
		{
			SvGo(gap < keep + 8.0 ? -SV_STEP * 0.8 : 0, 0);
			SvGuardPose(0.15);
			if (t >= 40) { SvBegin(SVS_WAIT); svNext = now + 10; }
		}
		else if (svState == SVS_LOCK) SvLockTick(gap, t);
		SvShowArm();
		return true;
	}
	bool svGuarded;                 // your swing has been stopped on it

	double SvQ() { double s = SvFilm(svPh); return s < SV_MEET ? s / SV_MEET - 1.0 : (s - SV_MEET) / (1.0 - SV_MEET); }

	// he draws his blade back. again: from where the last cut ended. pace: less than 1 for a quick answer
	void SvDraw(bool again, double pace)
	{
		svLine = SvPickLine(again);
		SvDrawLine(svLine, pace);
	}
	void SvDrawLine(int l, double pace)
	{
		svLine = l;
		svShow = max(4, int(SvBy(17, 11, 8) * pace));
		svRate = SvBy(1.0, 1.0, 1.4);
		svFeint = SvSkill() > 0 && pace >= 1.0 && random[RSQCO_Shot](0, 9) == 0;
		SvBegin(SVS_SHOW);
	}

	// out of reach: he keeps his distance, goes round you now and then, and makes up his mind
	void SvWait(double gap, double keep)
	{
		int now = level.maptime;
		double off = gap - keep;
		double along = abs(off) > 6.0 ? clamp(off * 0.25, -SV_STEP, SV_STEP) : 0;
		if (now >= svSideNo && now >= svSideTill)
		{
			// Jedi Academy: one time in five he goes round you for one to three seconds; else he does not for as long
			if (random[RSQCO_Shot](0, 4) == 0) { svSideTill = now + random[RSQCO_Shot](35, 105); svSideWay = random[RSQCO_Shot](0, 1) == 0 ? -1.0 : 1.0; }
			else svSideNo = now + random[RSQCO_Shot](35, 105);
		}
		SvGo(along, now < svSideTill ? svSideWay * 2.5 : 0);
		SvGuardPose(0.2);
		// coming in and not getting there: something is between you
		if (off > 24.0)
		{
			if (gap < svBest - 6.0) { svBest = gap; svLostTic = now; }
			else if (now > svLostTic + 70) { svAway = now + 70; svBest = 100000; }
		}
		else { svBest = 100000; svLostTic = now; }
		if (now < svNext || now < svThink || off > 30.0) return;
		svThink = now + 5;
		double p = SvBy(0.10, 0.14, 0.20) * svMoodIs / 5.0;
		if (svMoodIs < 4) p *= 0.4;
		if (frandom[RSQCO_Shot](0, 1) < p) { svChain = 0; SvBegin(SVS_IN); }
	}

	// a cut has gone past you: another from where it ended, or out
	void SvAfterCut()
	{
		svChain++;
		if (!svSpent && svChain < 3 && svMoodIs >= 5 && frandom[RSQCO_Shot](0, 1) < SvBy(0.2, 0.35, 0.5)) SvDraw(true, 0.7);
		else SvBegin(SVS_OUT);
	}

	// he has stopped a swing of yours: an answer along the line you struck, or out
	void SvAnswer(double gap)
	{
		if (gap <= SVD_BEGIN + 8.0 && frandom[RSQCO_Shot](0, 1) < SvBy(0.25, 0.4, 0.6)) { svChain = 1; SvDrawLine(SvLineAlong(svTy, svTz), 0.65); }
		else SvBegin(SVS_OUT);
	}

	// BLADES HELD TOGETHER. His hand goes where your blade is, every tic, so nothing of yours is ever contradicted. Draw your blade away and he
	// falls a step forward, open; push, and he gives way; or in two seconds he has had enough and shoves off.
	void SvLockTick(double gap, int t)
	{
		int now = level.maptime;
		int j = svLockBy * 3;
		if (!svYouLit[svLockBy]) { SvBegin(SVS_OUT); return; }
		Vector3 b = (svNowB[j], svNowB[j + 1], svNowB[j + 2]), e = (svNowT[j], svNowT[j + 1], svNowT[j + 2]);
		Vector3 m = b + (e - b) * 0.55;
		Vector3 d = RSQCO_M.Norm(e - b, (0, 0, 1));
		Vector3 r = m - svSh;
		SvGo(gap > 44.0 ? 2.0 : gap < SPACE ? -2.0 : 0, 0);
		Vector3 his = (0.25, -SvY(d), max(abs(d.z), 0.5));
		his = RSQCO_M.Norm(his, (0.3, 0, 0.95));
		Vector3 hilt = (SvX(r), SvY(r), r.z);
		hilt -= his * (SV_HILT + SB_LEN * 0.5);
		SvBring(hilt, his, 0, 10.0, 0.6);
		if ((t % 4) == 0) SvMeets(3, m, svLockBy / 2);
		double into = -SvX(m - svLockAt);                                       // (toward him)
		svLockAt = m;
		svPush += into;
		if (r.Length() > svArm + SB_LEN + 6.0 || into < -5.0) { SvMood(1); svLockNext = now + 350; SvBegin(SVS_OPEN); svSince = now - (SV_OPENFOR - 16); vel.xy = (svFw.x, svFw.y) * 4.0; }
		else if (svPush > 16.0) { svLockNext = now + 350; SvBegin(SVS_STOPPED); }
		else if (t >= svLockFor) { svLockNext = now + 350; svNext = now + 20; SvMeets(2, m, svLockBy / 2); SvBegin(SVS_OUT); }
	}

	// what the body is to show (body.zs, the right arm)
	void SvShowArm()
	{
		body.svFw = svFw; body.svLf = svLf;
		body.svRel = (svRx, svRy, svRz);
		body.svDir = (svDx, svDy, svDz);
		body.svTwist = svTw; body.svBend = svBn;
	}

	// ==== after his body is posed (blade.zs BladePose): his blade is where he is seen to hold it, and yours where you are. Have they met?
	void SvAfter()
	{
		Vector3 hb = body.svAt + body.svWay * SV_HILT, ht = body.svAt + body.svWay * (SV_HILT + SB_LEN);
		if (sbProp == null)
		{
			sbProp = RSQCO_Blade(Spawn("RSQCO_Blade", pos, NO_REPLACE));
			if (sbProp != null) { sbProp.boss = self; double k = SB_LEN / SB_MODEL; sbProp.scale = (k, k); }
		}
		if (sbProp != null)
		{
			Vector3 mp = (body.svAt.x, body.svAt.y, body.svAt.z / level.pixelstretch);
			sbProp.bInvisible = false;
			sbProp.SetOrigin(mp, (mp - sbProp.pos).Length() < 96.0);
			sbProp.angle = atan2(body.svWay.y, body.svWay.x);
			sbProp.pitch = -asin(clamp(body.svWay.z, -1.0, 1.0));
			sbProp.roll = 0;
		}
		bool jump = svHisHas && (ht - svHisT).Length() > 80.0;
		if (svHisHas && !jump && leader != null) SvContacts(hb, ht);
		svHisV = svHisHas ? ht - svHisT : (0, 0, 0);
		svHisB = hb; svHisT = ht; svHisHas = true;
		for (int k = 0; k < 4; k++)
		{
			svYouHas[k] = svYouLit[k];
			for (int c = 0; c < 3; c++) { svYouB[k * 3 + c] = svNowB[k * 3 + c]; svYouT[k * 3 + c] = svNowT[k * 3 + c]; }
		}
	}

	// Both blades walked through the tic together, six steps of it: blade on blade first, then blade in body.
	private void SvContacts(Vector3 hb, Vector3 ht)
	{
		int now = level.maptime;
		double ps = level.pixelstretch;
		Vector3 hisFoot = (pos.x, pos.y, pos.z * ps + 4.0), hisUp = (0, 0, height * ps - 8.0);
		double eye = (leader.player != null ? leader.player.viewz : leader.pos.z + 41.0) * ps;
		Vector3 youFoot = (leader.pos.x, leader.pos.y, leader.pos.z * ps + 4.0), youUp = (0, 0, max(eye + 5.0 - leader.pos.z * ps - 4.0, 10.0));
		double q = svState == SVS_CUT ? SvQ() : -9.0;
		bool cutting = svState == SVS_CUT && !svSpent && q > -0.9;
		for (int i = 1; i <= 6; i++)
		{
			double f = i / 6.0;
			Vector3 b1 = svHisB + (hb - svHisB) * f, t1 = svHisT + (ht - svHisT) * f;
			for (int k = 0; k < 4; k++)
			{
				if (!svYouLit[k] || !svYouHas[k]) continue;
				int h = k / 2, j = k * 3;
				Vector3 b0 = (svYouB[j], svYouB[j + 1], svYouB[j + 2]), e0 = (svYouT[j], svYouT[j + 1], svYouT[j + 2]);
				Vector3 b2 = b0 + ((svNowB[j], svNowB[j + 1], svNowB[j + 2]) - b0) * f, t2 = e0 + ((svNowT[j], svNowT[j + 1], svNowT[j + 2]) - e0) * f;
				double near = SvGap(b1, t1 - b1, b2, t2 - b2);
				if (now > svMetTic + 7 && svState != SVS_LOCK && near < SV_NEAR + (svState == SVS_GUARD ? 3.0 : 0.0))
				{
					Vector3 meet = b2 + (t2 - b2) * svU;
					if (SvBladesMet(k, h, meet, cutting)) return;
				}
				// yours in him: a real swing, that has not met anything yet
				if (svSwing[h] == 1 && svYouE[h] >= SvCutAt() && svState != SVS_REST && svState != SVS_HURT && svState != SVS_LOCK
					&& SvGap(b2, t2 - b2, hisFoot, hisUp) < SV_BODY + SV_ASSIST)
				{
					Vector3 meet = b2 + (t2 - b2) * svS;
					svSwing[h] = 2;
					SvHimHit(meet, h);
					return;
				}
			}
			if (cutting && q > -0.45 && q < 0.7 && SvGap(b1, t1 - b1, youFoot, youUp) < SV_BODY)
			{
				SvYouHit(b1 + (t1 - b1) * svS);
				return;
			}
		}
	}

	// blade on blade. True: that is this tic's, and nothing after it counts
	private bool SvBladesMet(int k, int h, Vector3 spot, bool cutting)
	{
		int now = level.maptime;
		Vector3 yv = (svStep[h * 3], svStep[h * 3 + 1], svStep[h * 3 + 2]);
		if (k % 2 == 1) yv = -yv;
		double fast = yv.Length();
		bool swung = svYouE[h] >= SV_PARRY || fast >= SV_PARRY;
		bool into = fast >= SV_PARRY && (yv dot svHisV) < 0;
		if (cutting)
		{
			svMetTic = now; svSpent = true; nSvStopped++;
			if (into && svFlail < 2.0)
			{
				// A PARRY: your blade went into his. His arm is thrown wide
				nSvParry++;
				svSwing[h] = 2; svFlail = 0;
				SvMood(-2);
				SvMeets(1, spot, h);
				SvJolt();
				SvBegin(SVS_OPEN);
				Say("SABER parried: he is open");
			}
			else if (swung)
			{
				// both swung: both go back
				svSwing[h] = 2; svFlail = 0;
				SvMeets(2, spot, h);
				SvBegin(SVS_STOPPED);
				Say("SABER both swung");
			}
			else
			{
				SvMeets(0, spot, h);
				if (random[RSQCO_Shot](0, 2) == 0) SvMood(-1);
				if (SvLockOn() && now >= svLockNext && svMoodIs >= 5 && random[RSQCO_Shot](0, 2) == 0)
				{
					nSvLock++;
					svLockBy = k; svLockAt = spot; svPush = 0; svLockFor = random[RSQCO_Shot](52, 70);
					A_StartSound("ubqs/bladelock", CHAN_AUTO);
					SvBegin(SVS_LOCK);
					Say("SABER blades held");
				}
				else { SvBegin(SVS_STOPPED); Say("SABER stopped on your blade"); }
			}
			return true;
		}
		if (svSwing[h] == 1 && swung && svState != SVS_OPEN && svState != SVS_HURT)      // (his arm flung wide stops nothing)
		{
			// your swing on his blade, whatever he was doing with it
			svMetTic = now;
			svSwing[h] = 2; svFlail = 0;
			nSvGuard++;
			if (svState == SVS_SHOW)
			{
				// you beat it aside as he drew it back
				SvMeets(2, spot, h);
				SvMood(-1);
				SvBegin(SVS_STOPPED);
				return true;
			}
			SvMeets(0, spot, h);
			if (random[RSQCO_Shot](0, 1) == 0) SvMood(-1);
			if (svState == SVS_GUARD) svGuarded = true;
			else if (svState != SVS_OPEN && svState != SVS_HURT) { SvBegin(SVS_GUARD); svGuarded = true; svRight = true; svSeen = now; }
			Say("SABER your swing is stopped");
			return true;
		}
		return false;
	}

	bool SvLockOn()
	{
		if (cvSvLock == null) cvSvLock = CVar.FindCVar("rsqco_saberlock");
		return cvSvLock == null || cvSvLock.GetBool();
	}

	// thrown back: his chest and his knees take it (body.zs' springs)
	private void SvJolt() { if (body != null) { body.wPv -= 5.0; body.wYv += 1.0; } }

	int SvDamage()
	{
		if (cvSaberDmg == null && !multiplayer) cvSaberDmg = CVar.FindCVar("ubqs_damage");
		return int(cvSaberDmg != null ? cvSaberDmg.GetFloat() : 30.0);
	}

	// his blade is in you
	private void SvYouHit(Vector3 spot)
	{
		svSpent = true; svMetTic = level.maptime; nSvYou++;
		if (random[RSQCO_Shot](0, 1) == 0) SvMood(-1);                          // Jedi Academy: having hit, he is in less of a hurry
		int h = svYouLit[0] ? 0 : svYouLit[2] ? 1 : 0;
		SvMeets(4, spot, h);
		int dmg = duReal ? SvDamage() : SV_TOUCH;
		Say(String.Format("SABER he touches you for %d", dmg));
		SvBegin(SVS_REST);
		Actor by = sbProp;
		if (by == null) by = self;
		leader.DamageMobj(by, self, dmg, 'SaberDuel', DMG_THRUSTLESS);          // (counted, or kept from you, by RSQCO_DuelGuard: duel.zs. RSQ Saber does not try it a second time)
	}

	// yours is in him: harder the faster, as RSQ Saber's cut is (CutLine)
	private void SvHimHit(Vector3 spot, int h)
	{
		svMetTic = level.maptime; nSvHim++;
		svFlail = 0;
		SvMeets(5, spot, h);
		int dmg = duReal ? int(SvDamage() * clamp(svYouE[h] / 20.0, 0.5, 2.0)) : SV_TOUCH;
		Say(String.Format("SABER you touch him for %d", dmg));
		SvMood(-1);
		SvBegin(SVS_HURT);
		DuelHimHurt(leader, dmg);
	}
}
