// RSQ Companion: MORE MOVES IN ANY FIGHT (work order H8: "blocks a claw high and low; roundhouse and side kick; punch runs; a
// knock shown on the side he was hit; a turn to what is behind him"). Run on the rig: notes/TO_TEST.md.
//
// Everything filmed here is the Carnegie Mellon database's, in his table of moves (tools/mocap/clips.txt has each clip, its
// seconds and how its numbers were found; sheet_fight_moves.png is what they look like), played by body.zs DoArm. EVERY BLOW
// LANDS ON THE TIC THE FILMED HAND OR FOOT WAS FASTEST. With Captured Moves off none of the filmed ones happen and
// melee.zs, bash.zs and blade.zs are as they were.
//
// 1. HIS KICKS. The third blow at the same monster (melee.zs: "his boot, which throws it back") is now one of three, in turn: a
//    ROUNDHOUSE ("round", 135_07), a SIDE KICK ("sidek", 135_11), and the front kick that was there. The side kick throws it
//    straight back, as the boot does and as hard; the roundhouse throws it back AND ASIDE, the way the filmed foot was going
//    (RD_ASIDE, measured). Not aside at you: when you stand that way he takes the side kick. With RSQ ShieldSaw the third
//    blow was always his shield (bash.zs): now it is the shield one time and a kick the next (ShieldsTurn).
// 2. HIS RUN OF THREE ("combo", 141_14, "Punch and Kick"). Every other time his gun's butt or his jab is due it is three
//    blows in under a second. The filmed man struck right, left, right; mirrored that is LEFT, RIGHT, LEFT. HIS RIGHT HAND HOLDS
//    THE GUN and does not follow the film (body.zs DoArm: only the left arm does). So the two lefts are the filmed fist, and
//    THE MIDDLE BLOW IS THE GUN, driven at the monster by the right hand (body.zs Stroke) while his chest turns with it as the
//    filmed man's did. It is not a filmed right fist and it can not be one while he holds a gun.
// 3. HE BLOCKS A CLAW. How one is known of before it lands, read in the engine:
//      - a monster in reach goes to its Melee state (p_enemy.cpp 2637, A_DoChase: meleestate && P_CheckMeleeRange), and
//        P_CheckMeleeRange (267 to 306) is asked again as the claw falls;
//      - the claw is the LAST state of that sequence: the demon's "EF 8 A_FaceTarget, G 8 A_SargAttack, Goto See", the imp's
//        "EF 8, G 6 A_TroopAttack", the knight's and the baron's "EF 8, G 8 A_BruisAttack", the revenant's fist on I after 12
//        tics, the ettin's, the minotaur's (zscript/actors/doom, hexen, raven). So the tics left to it can be counted (ClawIn);
//      - it lands as targ.DamageMobj(self, self, damage, 'Melee'): the monster is both the inflictor and the source. A bullet's
//        inflictor is its puff and a missile's is the missile, so neither is taken for a claw.
//    His LEFT arm goes up across his head ("blockhi", 144_26) or sweeps down before his thighs ("blocklo", 144_27), by where
//    it comes from (ClawLow), at the pace that has it there as the claw falls.
//    ALL OF THAT ONE BLOW IS STOPPED; half of it from a boss or anything of Mass 1000 and over (the knight, the baron). Then not
//    again for BK_EVERY tics: an imp or a demon claws about once in 24 tics (its melee's own length), so most of them land.
//    NOT SEEN COMING: what is behind him; a bite with no Melee state of its own (the cacodemon's is inside its Missile state,
//    where it can not be told from a shot); the lost soul's charge; a claw that starts while another move has his arm.
//    HIS SHIELD: it turned only shots (shield.zs). With RSQ ShieldSaw loaded and the disc not thrown it is on that arm for the
//    block, with its own sound (ssq/block); without it he has his bare arm, and the sound of RSQ Melee's own guard, which
//    is stock Doom's DSTINK (Melee/SNDINFO.txt), by its stock name.
// 4. A HEAVY HIT SHOWS ON THE SIDE IT CAME FROM. The database's two "A stumbles into B" (22_12, 23_12) were drawn and looked at:
//    both men just walk. There is no film of a man being struck in it. So: his springs (body.zs Flinch, which already tips
//    him from every hit) are given more, his chest is TURNED by it (a blow to the left shoulder drives that shoulder back),
//    and HE IS KNOCKED A FEW STEPS THE WAY IT WAS GOING, his legs taking the filmed steps back or to a side (body.zs
//    chooses those by himself from the way he moves).
// 5. WHAT IS BEHIND HIM AND IN REACH GETS A KICK OVER HIS SHOULDER. The side kick goes out 69 degrees to the filmed man's side, so
//    with a monster at his back he turns only the rest of the way, on the nearer side ("sidekl" is the left foot, the same
//    film mirrored), and is facing it when the foot is down.
//
// FROM ELSEWHERE: the blow of a kick, 2 to 20, is Doom's punch as in melee.zs; its shove, reach and pace are melee.zs's. MeleeRange,
// the state tics and Mass are the monster's own.
// THIS LANE'S OWN AND NOT TRIED: every other number below, the turns the moves are taken in, and that each blow of the run does half
// of Doom's punch (1 to 10), so that a run is worth about one and a half of his butt's blows.
// HIS RULES HOLD, as melee.zs has them: your monster and a boss are left on one point (rule 3); with Credit on the kill is yours.
// None of it in a 1 v 1, while either of you is DOWN, or on his way to a post.
// Menu: His Kicks And Punch Runs (1, 2, 5; needs His Fists); He Blocks Claws (3). 4 goes with His Weight.

extend class RSQCO_Marine
{
	// ---- the clips' tics (tools/mocap/clips.txt)
	const MX_ROUND_AT = 20.0;
	const MX_SIDE_AT = 17.0;
	const MX_RUN_1 = 10.5;
	const MX_RUN_2 = 23.5;
	const MX_RUN_3 = 34.5;
	const BK_HI_UP = 16.0;          // the arm is over his head from here to tic 26 (its own numbers in RQCMOVES)
	const BK_LO_UP = 16.0;          // ...and down before him from here to tic 30
	const RD_ASIDE = 36.0;          // degrees left of straight ahead the foot is sweeping when it is fastest

	const MX_LONGEST = 40;          // tics: a move not over by then is dropped (44 tics at ML_RATE are 30)
	const MX_STROKE_LEAD = 6.0;     // clip tics before the second blow at which the gun starts: 4 tics of the game at ML_RATE, half of body.zs's 8
	const MX_BACK = 110.0;          // degrees from the way his chest faces: further round than this is behind him
	const MX_BACK_EVERY = 70;       // tics between two kicks behind him
	const MX_YOU_NEAR = 256.0;      // no roundhouse that throws a monster your way inside this
	const MX_YOU_ARC = 40.0;

	const MX_NONE = 0;
	const MX_ROUND = 1;
	const MX_SIDE = 2;
	const MX_SIDEL = 3;
	const MX_RUN = 4;
	int mxWhat;                     // the move he is in: one of the above
	bool mxDone;                    // its last blow has landed or missed, and he is still in the move
	int mxNth;                      // blows of it gone
	bool mxCounted, mxStroked;
	int mxEnd, mxBackNext;
	Actor mxAt;
	String mxClip;
	int mxHeavy; bool mxLight;      // whose turn it is
	bool mxNotShield; int mxBashes; // the next third blow is not the shield's
	int nMxRound, nMxSide, nMxBack, nMxRun;
	transient CVar cvMxMoves, cvBkBlock;

	bool MxOn()
	{
		if (cvMxMoves == null) cvMxMoves = CVar.FindCVar("rsqco_moves2");
		return MeleeOn() && (cvMxMoves == null || cvMxMoves.GetBool());
	}

	// may he start a move of this file's now? (the caller, Think, has already ruled out a duel and heDown)
	bool MxFree()
	{
		if (body == null || !body.captured || body.shotOn || body.mv == null || !body.mv.ok) return false;
		if (isDown || youDown || heDown || duelOn || sent || !OnFloor()) return false;
		return Gun().shot != RSQCO_Gun.S_MELEE;                 // (a saw takes both his hands)
	}

	double MxBlowAt(int nth)
	{
		if (mxWhat == MX_ROUND) return MX_ROUND_AT;
		if (mxWhat != MX_RUN) return MX_SIDE_AT;
		return nth == 0 ? MX_RUN_1 : (nth == 1 ? MX_RUN_2 : MX_RUN_3);
	}

	// (bash.zs BashDue) with RSQ ShieldSaw: is this third blow the shield's, or a kick's?
	bool ShieldsTurn()
	{
		if (!MxOn() || body == null || !body.captured) return true;             // (no film, no kicks to take turns with)
		if (nBash != mxBashes) { mxBashes = nBash; mxNotShield = true; }        // it has just had one
		return !mxNotShield;
	}

	// he stands, turned to it, and does not fire
	void MxStand(Actor v)
	{
		vel.xy = (0, 0);
		if (v != null)
		{
			wantYaw = AngleTo(v);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		}
		nextShot = max(nextShot, level.maptime + 2);
	}

	bool MxBegin(int what, Actor v)
	{
		String nm = "combo";
		if (what == MX_ROUND) nm = "round";
		else if (what == MX_SIDE) nm = "sidek";
		else if (what == MX_SIDEL) nm = "sidekl";
		if (!body.DoArm(nm, AngleTo(v), ML_RATE)) return false;                 // no such move in the table
		if (v != mlAt) { mlAt = v; mlRow = 0; }
		mxWhat = what; mxClip = nm; mxAt = v;
		mxDone = false; mxCounted = false; mxStroked = false;
		mxNth = 0;
		mxEnd = level.maptime + MX_LONGEST;
		Sound snd = "skeleton/swing";
		if (MeleeHasPack()) snd = "rsqml/swing";
		A_StartSound(snd, CHAN_AUTO);
		MxStand(v);
		return true;
	}

	// one blow, as melee.zs MeleeLand does it
	void MxLand()
	{
		int now = level.maptime;
		int nth = mxNth;
		mxNth++;
		bool run = mxWhat == MX_RUN;
		bool last = !run || mxNth >= 3;
		if (last) { mxDone = true; mlTic = now + ML_EVERY; }
		Actor v = mxAt;
		if (!MeleeNear(v, ML_LAND)) { Say(String.Format("MOVE %s blow %d missed: it had gone", mxClip, nth + 1)); return; }
		if (!mxCounted) { mxCounted = true; mlRow++; }                           // (a run is one blow in the count to three)
		double yaw = AngleTo(v);
		LevelBare();                // (his bare hands have a level of their own: levels.zs)
		Actor by = HitBy();         // (you or him: hall.zs)
		int dmg = random[RSQCO_Shot](1, 10) * (run ? 1 : 2);                                // Doom's punch; half of it for each of a run
		if (Spares(v) && dmg >= v.health) dmg = max(v.health - 1, 0);       // rule 3
		String what = v.GetClassName() .. "";
		bool canShove = !v.bDontThrust;
		double heavy = 100.0 / max(100.0, double(v.Mass));
		if (!v.bNoBlood) v.SpawnBlood(v.pos + (0, 0, v.height * (mxWhat == MX_ROUND ? 0.85 : run ? 0.75 : 0.55)), yaw, max(dmg, 1));
		if (dmg > 0) v.DamageMobj(self, by, dmg, 'Melee', last ? 0 : DMG_THRUSTLESS, yaw);  // (the first two leave it where the third can reach it)
		if (v != null && v.health > 0)
		{
			if (canShove && last)
			{
				double way = mxWhat == MX_ROUND ? yaw + RD_ASIDE : yaw;
				v.vel.xy += (cos(way), sin(way)) * ((run ? ML_JAB_SHOVE : ML_KICK_SHOVE) * heavy);
			}
		}
		else
		{
			nKills++; mlRow = 0;
			if (!last) { mxDone = true; mlTic = now + ML_EVERY; }               // dead before the run was over: no more blows
		}
		Sound snd = "skeleton/melee";
		if (MeleeHasPack())
		{
			if (!run) snd = "rsqml/uppercut";                                   // (its SNDINFO: "the kick")
			else if (nth == 0) snd = "rsqml/jab1";
			else if (nth == 2) snd = "rsqml/jab3";
			else if (Gun().muzzle < 25.0) snd = "rsqml/whip";                   // a pistol's whip, a long gun's butt
			else snd = "rsqml/buttshove";
		}
		A_StartSound(snd, CHAN_WEAPON);
		if (mxWhat == MX_ROUND) nMxRound++;
		else if (run) { if (last) nMxRun++; }
		else nMxSide++;
		Say(String.Format("MOVE %s blow %d at %s damage %d", mxClip, nth + 1, what, dmg));
	}

	// the move he is in. True while it lasts
	bool MxGoOn()
	{
		int now = level.maptime;
		bool carried = body != null && body.ArmIn(mxClip) && now <= mxEnd;
		if (!mxDone && carried && MeleeNear(mxAt, ML_LAND * 2))
		{
			MxStand(mxAt);
			double t = body.ShotAt();
			if (mxWhat == MX_RUN && !mxStroked && t >= MX_RUN_2 - MX_STROKE_LEAD) { mxStroked = true; body.Stroke(); }
			if (t >= MxBlowAt(mxNth)) MxLand();
			return true;
		}
		if (carried && (mxDone || mxNth > 0))
		{
			if (!mxDone) { mxDone = true; mlTic = max(mlTic, now + 10); }       // (the rest of a run at something that has gone: no blows)
			MxStand(mxAt);
			return true;                                                        // he stands until the film has brought his limbs back
		}
		if (!mxDone) mlTic = max(mlTic, now + 10);                              // a dive took his body, or it is gone: no blow
		mxWhat = MX_NONE;
		return false;
	}

	// ------------------------------------------------------------------------------------------------ what is behind him
	bool MxBehind()
	{
		int now = level.maptime;
		if (((now + born) & 3) != 1 || now < mxBackNext || now < mlTic || mlMove != ML_NONE || !MxOn() || !MxFree()) return false;
		// what stops him fighting at all (marine.zs Fight): He Fights off, told to hold his fire, the Break Room, a room of the training hall that takes his gun
		if ((cvFight != null && !cvFight.GetBool()) || holdFire || level.MapName.Left(5) ~== "RSQAR" || HallNoGuns()) return false;
		Actor v = null;
		double near = 0;
		Array<Actor> about;
		hand.MobsBy(self, 192.0, about);                        // (handler.zs)
		for (int n = 0; n < about.Size(); n++)
		{
			Actor mo = about[n];
			if (mo == null || mo.target == null || mo == ucAir || !MeleeNear(mo, ML_REACH)) continue;      // (asleep: he does not start it)
			if (abs(DeltaAngle(body.chestYaw, AngleTo(mo))) < MX_BACK || TandemHeld(mo)) continue;
			double far = Distance2D(mo);
			if (v == null || far < near) { v = mo; near = far; }
		}
		if (v == null || !CheckSight(v)) return false;
		double side = DeltaAngle(body.chestYaw, AngleTo(v));                     // + is round by his left
		if (!MxBegin(side > 0 ? MX_SIDEL : MX_SIDE, v)) return false;
		mxBackNext = now + MX_BACK_EVERY;
		nMxBack++;
		if (thatFoe == null) { foe = v; foeSeen = now; foeAt = v.pos; }         // and it is the one he fights now
		Say(String.Format("MOVE behind him: %s, %d degrees round", v.GetClassName(), int(side)));
		return true;
	}

	// ------------------------------------------------------------------------------------------------ in the place of his butt, his jab, his boot
	// Called just before MeleeTick, and asks what it asks. False: melee.zs has this one.
	bool MoveTick()
	{
		if (level.maptime < mlTic || mlMove != ML_NONE || foe == null || !MxOn() || !MxFree()) return false;
		if (BladeOn()) return false;                                            // with your saber out the blade has it (blade.zs)
		if (!MeleeNear(foe, ML_REACH) || !CheckSight(foe)) return false;
		if (abs(DeltaAngle(aimYaw, AngleTo(foe))) > 40.0) return false;
		int nthRow = foe == mlAt ? mlRow : 0;
		if ((nthRow % ML_BOOT) == ML_BOOT - 1 && !foe.bDontThrust)
		{
			mxNotShield = false;                                                // a kick now: the shield has the next
			mxHeavy = (mxHeavy + 1) % 3;
			if (mxHeavy == 0) return false;                                     // the front kick, as it was
			int kickNow = mxHeavy == 1 ? MX_ROUND : MX_SIDE;
			if (kickNow == MX_ROUND && Distance2D(leader) < MX_YOU_NEAR && abs(DeltaAngle(AngleTo(foe) + RD_ASIDE, AngleTo(leader))) < MX_YOU_ARC) kickNow = MX_SIDE;
			return MxBegin(kickNow, foe);
		}
		mxLight = !mxLight;
		return mxLight && MxBegin(MX_RUN, foe);
	}

	// ------------------------------------------------------------------------------------------------ he blocks a claw
	const BK_EVERY = 70;            // tics from one claw blocked to the next arm up
	const BK_AGAIN = 35;            // ...and when the arm went up for nothing
	const BK_EARLY = 14;            // tics before the claw at which his arm starts, at the most
	const BK_LATE = 5;              // ...and at the least: later than this he has not seen it in time (16 tics of film at BK_FAST)
	const BK_FAST = 3.0;            // the film is never played faster than this (body.zs RATE_MAX)
	const BK_SLOW = 0.5;            // ...nor slower: up for 20 tics at this pace
	const BK_RATE = 1.5;            // his arm coming back, as his other moves
	const BK_NEARLY = 4.0;          // clip tics before the arm is quite there from which it stops a claw
	const BK_GRACE = 3;             // tics the arm waits on after the claw should have come
	const BK_LONGEST = 50;
	const BK_HEAVY = 1000;          // Mass: half of the blow comes through
	bool bkOn, bkMet, bkShield;
	Actor bkAt;
	String bkClip;
	double bkUp, bkYaw;
	int bkNext, bkEnd, bkOver;
	int nBkMet, nBkIdle;

	bool BkWanted()
	{
		if (cvBkBlock == null) cvBkBlock = CVar.FindCVar("rsqco_block");
		return cvBkBlock == null || cvBkBlock.GetBool();
	}

	// tics until this monster's claw falls: the start of the last state of its Melee sequence. -1: it is not on its way
	int ClawIn(Actor v)
	{
		if (v == null || v.health <= 0 || v.MeleeState == null || v.CurState == null) return -1;
		if (!InStateSequence(v.CurState, v.MeleeState)) return -1;
		State s = v.CurState.NextState;
		int sum = max(v.tics, 0), startsAt = -1;
		for (int i = 0; i < 16 && s != null && InStateSequence(s, v.MeleeState); i++)
		{
			startsAt = sum;
			sum += max(int(s.Tics), 0);
			s = s.NextState;
		}
		return startsAt;                                                        // (in the last state already: -1, it has fallen)
	}

	// does it come low? A squat thing (wider than it is tall: the demon) bites from under its middle, a tall one claws from its
	// shoulders; against his own chest, wherever the two of them stand
	bool ClawLow(Actor v)
	{
		double from = v.pos.z + v.height * (v.radius * 2.0 > v.height ? 0.4 : 0.75);
		return from < pos.z + height * 0.6;
	}

	bool BkTick()
	{
		int now = level.maptime;
		if (bkOn)
		{
			if (body == null || !body.ArmIn(bkClip) || now > bkEnd) { bkOn = false; bkNext = max(bkNext, now + BK_AGAIN); return false; }
			MxStand(bkAt);
			if (bkShield) baShow = now + 2;                                     // (shield.zs draws it on that arm)
			if (bkMet) { body.shotRate = BK_RATE; return true; }
			// the arm is there as the claw falls, whatever the monster's tics do; then the film goes slowly while it is up. (Slowly,
			// never stopped: if something else takes his thinking away here, the move must still run out by itself.)
			double left = bkUp - body.ShotAt();
			int clawTics = ClawIn(bkAt);
			if (clawTics < 0 && ++bkOver > BK_GRACE)
			{
				bkMet = true; nBkIdle++;                                        // it was knocked out of it, or missed: his arm comes back
				if (bkAt != null) Say(String.Format("BLOCK for nothing: %s, %d off, in reach %d, after him %d, his arm at %.1f", bkAt.GetClassName(), Distance2D(bkAt), bkAt.CheckMeleeRange(), bkAt.target == self, body.ShotAt()));
				bkNext = now + BK_AGAIN;
			}
			body.shotRate = left <= 0 ? BK_SLOW : clamp(left / max(clawTics, 1), BK_SLOW, BK_FAST);
			return true;
		}
		if (((now + born) & 3) != 3 || now < bkNext || now < shieldUntil || !BkWanted() || !MxFree()) return false;
		Actor v = null;
		Array<Actor> about;
		hand.MobsBy(self, 192.0, about);                        // (handler.zs)
		for (int n = 0; n < about.Size() && v == null; n++)
		{
			Actor mo = about[n];
			if (mo == null || mo.target != self || mo.MeleeState == null || !Hostile(mo)) continue;
			int clawTics = ClawIn(mo);
			if (clawTics < BK_LATE || clawTics > BK_EARLY) continue;
			if (abs(DeltaAngle(body.chestYaw, AngleTo(mo))) > MX_BACK || !mo.CheckMeleeRange()) continue;
			v = mo;
		}
		if (v == null) return false;
		bool isLow = ClawLow(v);
		String nm = isLow ? "blocklo" : "blockhi";
		bkUp = isLow ? BK_LO_UP : BK_HI_UP;
		bkYaw = AngleTo(v);
		if (!body.DoArm(nm, bkYaw, clamp(bkUp / max(ClawIn(v), 1), 1.0, BK_FAST))) { bkNext = now + 350; return false; }     // no such move in the table
		bkClip = nm;
		bkAt = v;
		bkOn = true; bkMet = false; bkOver = 0;
		Say(String.Format("BLOCK arm up (%s) for %s, its claw in %d", nm, v.GetClassName(), ClawIn(v)));
		bkShield = ShieldOn() && !SawAway();
		bkEnd = now + BK_LONGEST;
		MxStand(v);
		return true;
	}

	// (marine.zs DamageMobj) what is left of a hit once his arm has met it
	int ClawMet(Actor inflictor, Actor source, int damage, Name mod)
	{
		if (!bkOn || bkMet || source == null || body == null || !body.ArmIn(bkClip)) return damage;
		Say(String.Format("CLAW %d from %s (%s): his arm is at %.1f of %.0f, %d off, %d degrees round", damage, source.GetClassName(), mod, body.ShotAt(), bkUp, Distance2D(source), abs(DeltaAngle(bkYaw, AngleTo(source)))));
		if ((inflictor != null && inflictor != source) || mod == 'Hitscan') return damage;                       // a shot
		if (source.MeleeState == null || !InStateSequence(source.CurState, source.MeleeState)) return damage;
		if (Distance2D(source) > source.MeleeRange + radius + 8.0) return damage;
		if (abs(DeltaAngle(bkYaw, AngleTo(source))) > 60.0) return damage;                                       // another one, from elsewhere
		if (body.ShotAt() < bkUp - BK_NEARLY) return damage;                                                     // his arm is not there yet
		bkMet = true;
		bkNext = level.maptime + BK_EVERY;
		nBkMet++;
		body.Bend(1.0);                                                                                           // it goes through him into his knees
		Sound snd = "misc/chat2";
		if (bkShield) snd = "ssq/block";
		else if (MeleeHasPack()) snd = "rsqml/guard";
		A_StartSound(snd, CHAN_BODY, CHANF_OVERLAP);
		int through = (source.bBoss || source.Mass >= BK_HEAVY) ? damage / 2 : 0;
		Say(String.Format("BLOCK %s %s: %d of %d comes through", bkClip, source.GetClassName(), through, damage));
		return through;
	}

	// ------------------------------------------------------------------------------------------------ a heavy hit
	const KB_FROM = 20;             // points, in one hit: a demon's better bites, a baron's claw, a rocket
	const KB_FOR = 9;               // tics he is carried
	const KB_SPEED = 4.0;           // units a tic: 28 units in all, worked out with his weight (marine.zs Heft)
	const KB_EVERY = 70;
	int kbEnd, kbNext, nKnocked;
	Vector2 kbDir;

	// (marine.zs DamageMobj, after Flinch) from: the way it came from, in the map
	void HitHard(double from, int damage)
	{
		if (damage < KB_FROM || body == null) return;
		double d = DeltaAngle(body.chestYaw, from);
		if (body.heavy)
		{
			double k = clamp(damage * 0.25, 5.0, 14.0);
			body.wPv -= cos(d) * k;
			body.wRv -= sin(d) * k;
			body.chestV += sin(d * 2.0) * k * 1.2;      // the shoulder it hit goes with it: from in front on his left, his left goes back
		}
		int now = level.maptime;
		if (!body.heavy || now < kbNext || body.shotOn || isDown || heDown || youDown || duelOn || sent || hookPhase != 0 || hkkPhase != 0 || !OnFloor()) return;
		kbDir = (-cos(from), -sin(from));
		Vector2 there = pos.xy + kbDir * 36.0;
		if (leader == null || (there - leader.pos.xy).Length() < SPACE || !Walkable(pos, (there, pos.z))) return;      // no floor there, or you: he only rocks
		kbEnd = now + KB_FOR;
		kbNext = now + KB_EVERY;
		nKnocked++;
		Say(String.Format("KNOCKED by %d, from %d degrees off his chest", damage, int(d)));
	}

	bool KbTick()
	{
		if (level.maptime >= kbEnd) return false;
		if (body == null || body.shotOn || !OnFloor() || !Walkable(pos, (pos.xy + kbDir * 24.0, pos.z))) { kbEnd = 0; return false; }
		vel.xy = kbDir * KB_SPEED;
		nextShot = max(nextShot, level.maptime + 2);
		wantGesture = 1;
		return true;
	}

	// ------------------------------------------------------------------------------------------------ the tic
	// Before his shield, his blade and his fist (marine.zs Think). True: he is in one of these, and the caller leaves him in it.
	bool GuardTick()
	{
		if (mxWhat != MX_NONE && MxGoOn()) return true;
		if (BkTick() || KbTick()) return true;
		return MxBehind();
	}
}
