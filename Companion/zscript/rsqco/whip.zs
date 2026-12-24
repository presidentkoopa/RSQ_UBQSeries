// RSQ Companion: HIS WHIP (work order G5; owner 2026-12-23 14:52: "What about slashing and whip cracking? Or melee").
// NOT TESTED, NOT COMPILED (his rule of 14:18: code only, checks when he says).
//
// WITH RSQ WHIP LOADED, a monster at the whip's range gets RSQ Whip's holy chain cracked at it from his LEFT hand, his right
// keeping the gun. The arm is a filmed move: the Carnegie Mellon database has no whip, so it is its fishing cast (79_34,
// mirrored to his left arm), in his table of moves as "crack" (tools/mocap/clips.txt). The chain is out for the length of
// the move and gone when his arm is back. THE CRACK LANDS ON THE TIC THE FILMED HAND WAS FASTEST. He stands for the move
// and does not fire in it. Without captured moves he has no whip: there would be no arm to carry it.
//
// WHAT IS RSQ WHIP'S (read 2026-12-23: Whip/zscript/rsqwp/chain.zs, lash.zs, whip.zs, hook.zs, its MODELDEF, SNDINFO and
// README; nothing of it is changed, and no picture, model or sound of it is in this pack):
//   the pieces      its own actors, spawned by name: RSQWP_WhipHandle, RSQWP_WhipLink (25 of them) and RSQWP_WhipStar, the
//                   morning star at the end. They are plain pieces "placed by the whip every tic" (hook.zs): here he places
//                   them. Each is laid as chain.zs Lay lays it (along +Z, pitched 90 past its direction, Scale.Y its length
//                   over 32, Scale.X 0.36 for a link; the handle one scale, its length over 32), frame A at rest and frame
//                   B, red, as it strikes, full bright.
//   its size        25 links of 2.448 times 1.5 (whip.zs LINK, chain.zs CHAIN_LEN: 91.8 units, its 2.7 m), a handle of 8
//                   (HANDLEN); heights in its "room" units, which are map units times the pixel stretch (whip.zs ToRoom)
//   the crack       ITS FORWARD LASH (lash.zs ForwardLash, LashImpact), as it is with Real Whip off: a line from the hand
//                   to at most 120 units (LASH_REACH), the thong rolled out along it in 3 tics (LASH_TICS) THE WAY chain.zs
//                   Fly ROLLS IT: "a loop runs down it, the end folded back over the top, and the tip comes round last";
//                   that rule is ported below, line for line. Where it lands, every monster whose body the outer 60% of
//                   the line passes within its radius plus 6 is struck (yours for 256: LASH_DMG 160 times CHAIN_DMG 1.6; HIS FOR 64), of
//                   damage type Whip, without thrust; pushed along the lash at 4 units a tic times 400 over its mass
//                   (0.3 to 2) unless it weighs 1000 or more; and put into its Pain state.
//   the sounds      rsqwp/whip/swish as it leaves, rsqwp/whip/cracklight at the tip (its Noise: the lash's crack),
//                   rsqwp/hit on what it strikes
// WHAT IS THIS LANE'S OWN AND NOT YET TRIED:
//   - WHEN: a monster he sees whose middle is 56 to 112 units from him, not more often than every 105 tics.
//   - HOW HARD: 64 A CRACK, THE OWNER'S WORD (2026-12-24 02:02, asked "256 a crack ... did most of his killing": "Cut to
//     64"). A quarter of RSQ Whip's own 256. Rule 3 as ever (your monster and a boss are left on one point of health).
//   - THE CHAIN BEFORE AND AFTER THE CRACK IS NOT RSQ WHIP'S SIMULATION (that is worked out from your hand and has no room
//     for a second whip). Here each link is dragged after the one before it, with a pull down: it trails his hand. To be
//     judged by eye.
//   - HOW THE HANDLE SITS IN HIS HAND: the table of moves has where the filmed wrist was and not how it was turned, so the
//     handle is his forearm's line lifted WH_LIFT degrees toward up. A guess.
// NOT DONE: no sparks or flash at the tip, no light on the star, the wrist strap, the Wide Swing, the Ground Crack and its
// shockwave, the spun shield, barrels (RSQ Whip hands those to RSQ Melee).

extend class RSQCO_Marine
{
	const WH_NN = 25;               // links (RSQ Whip's NN)
	const WH_LINK = 3.672;          // a link at rest, room units: RSQ Whip's LINK 2.448 times its CHAIN_LEN 1.5
	const WH_HANDLE = 8.0;          // the handle (RSQ Whip's HANDLEN)
	const WH_W = 0.36;              // a link's thickness (RSQ Whip's CHAIN_W)
	const WH_PIECE = 32.0;          // a piece's own length at Scale 1 (RSQ Whip's ROPE_L)
	const WH_REACH = 120.0;         // RSQ Whip's LASH_REACH
	const WH_FLY = 3;               // tics the thong takes to run out (RSQ Whip's LASH_TICS)
	const WH_DMG = 64;              // THE OWNER'S, 2026-12-24: a quarter of RSQ Whip's 256 (LASH_DMG 160 times CHAIN_DMG 1.6)
	const WH_PUSH = 4.0;            // RSQ Whip's LASH_PUSH
	const WH_HEAVY = 1000;          // RSQ Whip's HEAVY_MASS
	const WH_NEAR = 56.0;           // this lane's: nearer than this the whip is the wrong tool
	const WH_FAR = 112.0;           // this lane's: farther than this it would not reach
	const WH_EVERY = 105;           // this lane's: tics from one crack to the next starting
	const WH_RATE = 1.5;            // this lane's: the filmed move is played this many times as fast (as his throw is)
	const WH_CRACK_AT = 25.0;       // the clip's tic on which the filmed hand was fastest (clips.txt: tic 25 of 52)
	const WH_LONGEST = 40;          // tics: the whip is out no longer than this for one crack
	const WH_LIFT = 30.0;           // this lane's: degrees the handle is lifted from his forearm's line
	const WH_SAG = 1.2;             // this lane's: room units a tic each link is pulled down as it trails

	bool whOut;                     // the whip is out
	bool whLaid;                    // its links have been given their first places
	bool whLanded;                  // this crack has landed
	int whFly;                      // tics into the thong's run out along the line; 0 before it
	int whTic;                      // no new crack before this tic
	int whEnd;                      // the whip is put away after this tic whatever the move says
	Actor whFoe;                     // at what
	Vector3 whTip;                  // where the crack lands, map units
	double whPx[26];                 // the thong's nodes, room units; node 0 is the handle's tip
	double whPy[26];
	double whPz[26];
	Actor whPiece[27];              // 0 the handle, 1 to 25 the links, 26 the morning star
	int nCrack;
	transient CVar cvWhip;

	bool WhipOn()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_WHIP] || leader == null) return false;
		if (!ToysOn()) return false;
		if (cvWhip == null) cvWhip = CVar.FindCVar("rsqco_whip");
		return cvWhip == null || cvWhip.GetBool();
	}

	// his arm is in a move of this file's
	bool WhipMoving() { return body != null && body.ArmIn("crack"); }

	// put away: its pieces go
	void WhipEnd()
	{
		whOut = false; whLaid = false; whFly = 0;
		for (int k = 0; k < 27; k++)
		{
			if (whPiece[k] != null) whPiece[k].Destroy();
			whPiece[k] = null;
		}
	}

	// one of RSQ Whip's pieces, by name (without RSQ Whip there are no such classes)
	Actor WhipPiece(int k, Vector3 spot)
	{
		if (whPiece[k] != null) return whPiece[k];
		String n = "RSQWP_WhipLink";
		if (k == 0) n = "RSQWP_WhipHandle";
		else if (k == 26) n = "RSQWP_WhipStar";
		class<Actor> c = n;
		if (c == null) return null;
		whPiece[k] = Spawn(c, spot, NO_REPLACE);
		return whPiece[k];
	}

	// a piece laid from pa to pb, room units, as RSQ Whip's chain.zs Lay lays it. w: its thickness; under 0, the handle
	void WhipLay(Actor r, Vector3 pa, Vector3 pb, double w, bool hot, double ps)
	{
		if (r == null) return;
		Vector3 d = pb - pa;
		double l = d.Length();
		r.SetOrigin((pa.x, pa.y, pa.z / ps), true);
		if (l < 0.01) { r.scale = (w < 0 ? 0.001 : w, 0.001); return; }
		r.angle = atan2(d.y, d.x);
		r.pitch = -atan2(d.z, d.xy.Length()) + 90.0;
		r.scale = (w < 0 ? l / WH_PIECE : w, l / WH_PIECE);
		if (w >= 0) { r.frame = hot ? 1 : 0; r.bBright = true; }
	}

	// THE LASH LANDS, as RSQ Whip's LashImpact has it: the crack at the tip, and every monster whose body the outer 60% of
	// the line passes within its radius plus 6 is struck, flinches and is pushed along the lash.
	void WhipLand(Vector3 org)
	{
		whLanded = true;
		Vector3 tip = whTip;
		Vector3 seg = tip - org;
		double len = seg.Length();
		if (len < 1.0) return;
		Vector3 dir = seg / len;
		Actor star = whPiece[26];
		if (star != null) star.A_StartSound("rsqwp/whip/cracklight", CHAN_VOICE);
		else A_StartSound("rsqwp/whip/cracklight", CHAN_AUTO);
		LevelClaim(Gun());          // (the blow is the gun's in his hands, for its level: levels.zs)
		if (cvCredit == null) cvCredit = CVar.FindCVar("rsqco_credit");
		Actor by = (cvCredit == null || cvCredit.GetBool()) ? Actor(leader) : Actor(self);
		Array<Actor> struck;
		BlockThingsIterator it = BlockThingsIterator.CreateFromPos(tip.x, tip.y, tip.z, 64.0, len + 32.0, false);
		while (it.Next())
		{
			Actor v = it.thing;
			if (v == null || !Hostile(v)) continue;
			Vector3 mid = v.pos + (0, 0, v.height / 2);
			double along = clamp((mid - org) dot dir, len * 0.4, len);          // the nearest point of the OUTER part to it
			Vector3 near = org + dir * along;
			if ((near.xy - mid.xy).Length() > v.radius + 6.0) continue;
			if (near.z < v.pos.z - 6.0 || near.z > v.pos.z + v.height + 6.0) continue;
			if (!CheckSight(v)) continue;
			struck.Push(v);
		}
		int total = 0;
		for (int i = 0; i < struck.Size(); i++)
		{
			Actor v = struck[i];
			if (v == null || !Hostile(v)) continue;
			int dmg = WH_DMG;
			if ((v.bBoss || HisLately(v)) && dmg >= v.health) dmg = max(v.health - 1, 0);       // rule 3
			total += dmg;
			v.A_StartSound("rsqwp/hit", CHAN_BODY, CHANF_OVERLAP);
			if (dmg > 0) v.DamageMobj(self, by, dmg, 'Whip', DMG_THRUSTLESS, atan2(dir.y, dir.x));
			if (v == null || v.health <= 0) { nKills++; continue; }
			if (!v.bDontThrust && v.Mass < WH_HEAVY) v.vel.xy += dir.xy * (WH_PUSH * clamp(400.0 / max(double(v.Mass), 50.0), 0.3, 2.0));
			State pain = v.FindState("Pain");
			if (pain != null && !v.InStateSequence(v.CurState, pain)) v.SetState(pain);
		}
		nCrack++;
		Say(String.Format("WHIP cracked at %.0f units: %d struck, %d damage", len, struck.Size(), total));
	}

	// Called once a tic after Fight(), which has chosen his foe and turned his aim. True while his whip is out: the caller
	// leaves him where he stands.
	bool WhipTick()
	{
		int now = level.maptime;
		if (whOut)
		{
			if (now > whEnd || !WhipMoving()) return false;                     // (WhipPose puts it away)
			vel.xy = (0, 0);
			if (!whLanded && whFoe != null)
			{
				wantYaw = AngleTo(whFoe);
				angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			}
			nextShot = max(nextShot, now + 2);                                  // no shot while his whip is out
			return true;
		}
		if (now < whTic || !WhipOn() || foe == null || !OnFloor() || body == null || body.shotOn) return false;
		if (Gun().shot == RSQCO_Gun.S_MELEE) return false;                      // a saw in both his hands
		double far = Distance3D(foe);
		if (far < WH_NEAR || far > WH_FAR || !CheckSight(foe)) return false;
		if (abs(DeltaAngle(aimYaw, AngleTo(foe))) > 30.0) return false;         // his aim has not come round to it yet
		if (!body.DoArm("crack", AngleTo(foe), WH_RATE))
		{
			whTic = now + 35;                                                   // no such move: no whip. Ask again in a second.
			return false;
		}
		whOut = true; whLaid = false; whLanded = false; whFly = 0;
		whFoe = foe;
		whTic = now + WH_EVERY;
		whEnd = now + WH_LONGEST;
		A_StartSound("rsqwp/whip/swish", CHAN_AUTO, 0, 0.7);
		vel.xy = (0, 0);
		return true;
	}

	// Every tic, after his body is posed (marine.zs Wear): the whip in his left hand, link by link, and the crack.
	void WhipPose()
	{
		if (!whOut) return;
		int now = level.maptime;
		Actor h = null, e = null;
		if (body != null) { h = body.part[RSQCO_Body.P_HAND_L]; e = body.part[RSQCO_Body.P_FARM_L]; }
		if (!WhipMoving() || now > whEnd || h == null || e == null || !WhipOn()) { WhipEnd(); return; }
		double ps = level.pixelstretch > 0 ? level.pixelstretch : 1.2;

		// ---- the handle: from his hand along his forearm's line, lifted
		Vector3 hb = (h.pos.x, h.pos.y, h.pos.z * ps);
		Vector3 f = h.pos - e.pos;
		f.z *= ps;
		double fl = f.Length();
		if (fl < 0.01) f = (cos(angle), sin(angle), 0);
		else f /= fl;
		Vector3 u = (0, 0, 1) - f * f.z;
		double ul = u.Length();
		if (ul < 0.05) u = (cos(angle), sin(angle), 0);
		else u /= ul;
		Vector3 hd = f * cos(WH_LIFT) + u * sin(WH_LIFT);
		Vector3 n0 = hb + hd * WH_HANDLE;
		whPx[0] = n0.x; whPy[0] = n0.y; whPz[0] = n0.z;
		if (!whLaid)
		{
			// first tic: the thong hangs from the handle's tip
			for (int k = 1; k <= WH_NN; k++) { whPx[k] = n0.x; whPy[k] = n0.y; whPz[k] = n0.z - WH_LINK * k; }
			whLaid = true;
		}

		// ---- the run out begins WH_FLY tics before the filmed hand is at its fastest
		if (!whLanded && whFly == 0 && body.ShotAt() >= WH_CRACK_AT - WH_FLY * WH_RATE)
		{
			Vector3 org = h.pos;
			Vector3 to = (cos(angle), sin(angle), 0);
			double span = 96.0;
			if (whFoe != null && Hostile(whFoe))
			{
				Vector3 mid = whFoe.pos + (0, 0, whFoe.height / 2) - org;
				double ml = mid.Length();
				if (ml > 1.0) { to = mid / ml; span = clamp(ml + 8.0, 48.0, WH_REACH); }
			}
			whTip = org + to * span;
			whFly = 1;
		}

		bool hot = false;
		if (!whLanded && whFly > 0)
		{
			// THE THONG GOES WHERE THE BLOW LANDS (RSQ Whip's chain.zs Fly, its rule as it stands): a loop runs down the line,
			// the end folded back over the top, and the tip comes round last
			hot = true;
			double prog = min(1.0, double(whFly) / WH_FLY), j = 0.5 + 0.5 * prog;
			Vector3 d = (whTip.x, whTip.y, whTip.z * ps) - n0;
			double l = d.Length();
			if (l > 6.0)
			{
				Vector3 along = d / l;
				Vector3 over = (0, 0, 1) - along * along.z;
				double ol = over.Length();
				if (ol > 0.05) over /= ol; else over = (0, 0, 0);
				for (int k = 1; k <= WH_NN; k++)
				{
					double s = double(k) / WH_NN, back = max(0.0, s - j);
					Vector3 want = n0 + d * (back > 0 ? j - back : s) + over * (l * 0.16 * (1.0 - prog) * min(1.0, back * 7.0));
					whPx[k] = want.x; whPy[k] = want.y; whPz[k] = want.z;
				}
			}
			if (whFly >= WH_FLY) WhipLand(h.pos);
			else whFly++;
		}
		else
		{
			// it trails his hand: each link dragged after the one before it, and pulled down; not through the floor he stands on
			double low = (floorz + 1.0) * ps;
			for (int k = 1; k <= WH_NN; k++)
			{
				Vector3 p = (whPx[k], whPy[k], whPz[k] - WH_SAG);
				Vector3 q = (whPx[k - 1], whPy[k - 1], whPz[k - 1]);
				Vector3 d = p - q;
				double l = d.Length();
				if (l < 0.001) { d = (0, 0, -1); l = 1.0; }
				p = q + d * (WH_LINK / l);
				if (p.z < low) p.z = low;
				whPx[k] = p.x; whPy[k] = p.y; whPz[k] = p.z;
			}
		}

		// ---- the pieces
		WhipLay(WhipPiece(0, h.pos), hb, n0, -1.0, hot, ps);
		for (int k = 1; k <= WH_NN; k++)
		{
			Vector3 pa = (whPx[k - 1], whPy[k - 1], whPz[k - 1]);
			Vector3 pb = (whPx[k], whPy[k], whPz[k]);
			WhipLay(WhipPiece(k, h.pos), pa, pb, WH_W, hot, ps);
		}
		Actor star = WhipPiece(26, h.pos);
		if (star != null)
		{
			Vector3 pa = (whPx[WH_NN - 1], whPy[WH_NN - 1], whPz[WH_NN - 1]);
			Vector3 pb = (whPx[WH_NN], whPy[WH_NN], whPz[WH_NN]);
			Vector3 d = pb - pa;
			star.SetOrigin((pb.x, pb.y, pb.z / ps), true);
			star.frame = hot ? 1 : 0;
			star.bBright = true;
			if (d.Length() > 0.01) { star.angle = atan2(d.y, d.x); star.pitch = -atan2(d.z, d.xy.Length()) + 90.0; }
		}
	}
}
