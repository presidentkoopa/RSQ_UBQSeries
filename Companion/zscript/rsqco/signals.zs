// RSQ Companion: WHAT YOU SEE OF HIS THINKING (work order H10, part 2 of notes/BRAIN.md; the owner's reports: PARTNER_REPORT.md C4, E1, E3 and 6,
// PARTNER_REPORT_2.md A1, A3, A6 and E). Run on the rig: notes/TO_TEST.md.
//
// He does not talk. This file is how you know what he has noticed, what he means to do, and that he has you in mind. With He Thinks For
// Himself off nothing in it does anything.
//
//   HIS HEAD GOES FIRST   (SgSeen, SgNotice, SgLook) what he notices turns his head at once: a monster that has just woken or come round the corner and
//                         that he sees, what has just hurt you, a barrel going up, a boss coming down. Then back to what he was at. His gun waits for
//                         nothing here: REACT, his aim and his shots are as they were (marine.zs Fight).
//   HE LOOKS AT YOU       (SgEyes) short glances in a fight, a second now and then when it is calm, back at you when you look at him. Never longer
//                         than SG_LONGEST, never from nearer than SG_NEAR. After a hard fight he looks you over, once, head to feet; if you are
//                         badly hurt that is when he may throw you a stimpack (share.zs).
//   HE COVERS A RELOAD    (SgReloads) he knows when you load by hand; one glance at your gun, then the monsters. The rest is BnCover (brain.zs).
//   THE RETREAT           (SgRetreatTick, SgRetreatMove) below.
//   THE BIG ONE IS YOURS  (SgDied, SgBig) when a boss of yours dies he turns to you: the flex of his photo pose, or a nod if there is more to shoot.
//   WHAT HE CALLS         (SgRest) his laser rests on it a second before he fires, unless it is on you already (call.zs).
//
// THE RETREAT. He calls it when all three are so: it has been falling apart for SG_HARD tics; you or he are under 40 health, or nobody has killed
// anything for SG_DRY tics; and your own trail leads somewhere better, SG_BACK back along it, with no monster near that place nor on the way.
// Not again for SG_EVERY tics. HOW HE SHOWS IT: his head snaps to you, two knocks in your other hand's controller, his free hand comes up open,
// then sweeps out and back, his laser on the floor of the way out. Then he stands and shoots.
//   YOU GO        he goes backwards after you, SG_BEHIND behind, between you and them
//   YOU STOP AND SHOOT   it is his turn: he runs past you to the next corner of your trail and turns round
//   YOU DO NOT GO        he stays and fights, as if he had not asked. He never leaves you
//   IT IS OVER    when the danger has been under 50 for two seconds: a nod, and he looks you over
// HIS ARM: the sweep is the first 24 tics of his filmed throw ("throw", 143_20), before it goes forward: read off RQCMOVES, his left hand goes from up
// before his shoulder (0.61 of an arm ahead, 0.33 up) out to the side (0.72) and behind him (0.33 back). It is played with his back to the way out and held there.
//
// THE NUMBERS ARE THE REPORTS' (their writers' own reckoning, marked GUESS there) but those marked *, which are this lane's. None has been tried.
// TRACES: one every eighth tic (does he see you), one a tic for his laser on the floor, one when what hurt you is none he keeps in mind. When a retreat ends HallTrail
// (hall.zs) looks for a crumb of your trail he can walk straight to: a few, once.

extend class RSQCO_Marine
{
	const SG_GLANCE = 10;           // tics a glance rests where it went (E3, a fight)
	const SG_SEE_EVERY = 35;        // * tics between two things that turn his head, but for what hurts you
	const SG_HEAR = 1024.0;         // * a barrel or a boss this near he hears
	const SG_NEAR = 50.0;           // nearer than this he does not look you in the face
	const SG_FACE = 150.0;          // a look longer than a second only inside this (two E: 1 to 6 metres)
	const SG_LONGEST = 115;         // 3.3 s: what people like to be looked at for (Binetti 2016, two E)
	const SG_STARE = 18;            // you have looked at him this long: he looks back
	const SG_OVER = 53;             // the look over you, 1.5 s
	const SG_OVER_BY = 350;         // * tics after a fight in which it may still come
	const SG_GIFT_FOR = 210;        // * tics from then on in which he may throw you a stimpack (the danger has to fall first: BnMay)
	const SG_GIFT_AT = 50;          // your health under half
	const SG_RL_HAND = 53;          // * tics a reload is thought to last from the last round out of your pocket
	const SG_RL_ASK = 18;           // * ...from the reload button alone
	const SG_RL_SHOWN = 35;         // * a gun that has shown its magazine this long is one that shows it
	const SG_RL_MOST = 350;         // * and with it out for longer than this you are not loading
	const SG_REST = 35;             // his laser on what he calls, before he fires (two A3)
	const SG_REST_MOST = 60;        // * ...and the time it takes to come round to it, all together
	const SG_BIG_AT = 14;           // * tics from the boss's death to his turning to you (two A6: within a second)
	const SG_BIG_FOR = 75;          // * tics the flex is kept

	const SG_HARD = 53;             // falling apart for 1.5 s
	// SG_WEAK (a setting now: tune.zs) was 40;             // health
	const SG_DRY = 210;             // no kill for 6 s
	const SG_BACK = 384.0;          // 15 metres back along your trail
	const SG_BACK_MOST = 1200.0;    // * he looks no further back than this
	const SG_APART = 256.0;         // * and that place is this far from you in a straight line, or the trail only winds
	const SG_SAFE = 320.0;          // * no awake monster this near it
	const SG_ONWAY = 96.0;          // * nor this near the way to it
	// SG_EVERY (a setting now: tune.zs) was 1575;          // 45 s
	const SG_CALL_FOR = 44;         // * tics the sign takes
	const SG_HAND_AT = 8;           // his hand comes up (C4: 0.3 s)
	const SG_SWEEP_AT = 16;         // * and sweeps
	const SG_SWEEP_TO = 24.0;       // the clip's tic at which the hand is behind him (RQCMOVES)
	const SG_WAIT = 210;            // * tics you have to start back
	const SG_GOING = 48.0;          // * this far along the way: you are going
	const SG_BEHIND = 128.0;        // C4: 96 to 160 behind you
	const SG_OFF = 160.0;           // * you are this far from the way: you took another
	const SG_TURN_MOST = 105;       // * tics his run past you may take
	const SG_MOST = 1050;           // * tics a retreat may last
	const SG_COOL = 70;             // under 50 for 2 s

	// what he is at in a retreat (sgRet)
	const SG_CALL = 1;              // he gives the sign
	const SG_HOLD = 2;              // he stands and shoots, and waits for you to go
	const SG_FOLLOW = 3;            // he goes backwards after you
	const SG_RUN = 4;               // his turn: past you
	const SG_STAND = 5;             // he is there, and covers you
	const SG_AFTER = 6;             // he moves as ever again; the nod is still to come

	// ---- his head
	Array<Actor> sgKnown;           // the awake monsters he has seen
	Actor sgSee; Vector3 sgSeeAt;   // what has just caught his eye, or where it was
	int sgSeeEnd, sgSeeNext;
	int sgSnapEnd; double sgSnapZ;  // he looks at you until then, whatever else; how high, a share of your height
	int sgNodFrom, sgNodEnd;
	int sgHurtWas;
	// ---- you
	bool sgSees;                    // he saw you at his last look
	int sgStare;                    // tics you have been looking at him
	int sgYouFrom, sgYouEnd;        // the look at you he is in
	bool sgYouHot, sgYouBack;       // ...it began in a fight; it answers yours
	int sgYouNext, sgBackNext;      // none of his own before this tic; none in answer
	int sgPeak, sgQuiet;            // the worst of this fight; tics it has been over
	int sgOverBy, sgOverFrom, sgOverEnd, sgGiftEnd;
	// ---- your reload: of the gun in each hand (0 the main hand's)
	Weapon sgRlGun[2];
	int sgRlOne[2], sgRlTwo[2];     // what there was of its two kinds of ammo
	int sgRlPull[2];                // when its trigger was last held
	int sgRlMag[2], sgRlOut[2];     // tics its magazine has been drawn, and gone
	int sgRlEnd[2];                 // you are loading it until then
	int sgRlKeys;
	bool sgRlWas;
	int sgRlTic;                    // when this was last read of your hands
	transient Weapon sgRlOf[2]; transient State sgRlReady[2], sgRlPart[2];      // two states of each gun, looked up by name once and not every tic
	// ---- the big one, and what he calls
	int sgBigTic;
	Actor sgRestOn; int sgRestFor, sgRestEnd;
	// ---- the retreat
	int sgRet, sgRetTic, sgRetNext, sgRetTry;
	Array<double> sgX, sgY, sgZ, sgLong;    // the way: from where you stood, back along your trail; and how long it is so far
	int sgPi, sgHi;                 // how far along it you are, and he is
	double sgHisOff;                // how far he is off it
	double sgGoal;                  // how far along it he is running to
	int sgTurnTic, sgStill, sgShotTic, sgCool, sgStuck;
	bool sgSweep;                   // the filmed arm in the sign is his
	int sgKills, sgKillTic, sgFightTic;
	int nSgRet, nSgSeen;
	transient CVar cvRetreat;

	bool SgRetWanted()
	{
		if (cvRetreat == null) cvRetreat = CVar.FindCVar("rsqco_retreat");
		return cvRetreat == null || cvRetreat.GetBool();
	}

	// FOR EVERY OTHER FILE: he is in a retreat, and this file moves him. Nothing else may.
	bool RetreatOn() { return sgRet >= SG_CALL && sgRet <= SG_STAND && BrainOn(); }

	// he is on his feet, you are on yours, and he is your partner
	bool SgFit()
	{
		return leader != null && leader.player != null && leader.health > 0 && body != null && !isDown && !heDown && !youDown && !heOn && !NotYours() && !svOn;
	}

	Vector3 SgYou(double share) { return leader.pos + (0, 0, leader.height * share); }

	// ==== once a tic (marine.zs Tick), after the brain has looked round
	void SgTick()
	{
		if (!BrainOn() || !SgFit())
		{
			if (sgRet != 0) SgLeave(0, "he has other things to see to");
			sgSeeEnd = 0; sgSnapEnd = 0; sgYouEnd = 0; sgOverBy = 0; sgOverEnd = 0; sgNodEnd = 0; sgBigTic = 0; sgPeak = 0;
			sgRestOn = null; sgRlWas = false;
			if (duelOn && BrainOn() && leader != null && leader.player != null && leader.health > 0) SgReloads();      // (against you he hears it: sharp.zs)
			else { sgRlEnd[0] = 0; sgRlEnd[1] = 0; }
			return;
		}
		int now = level.maptime;
		if (((now + born) & 7) == 6) sgSees = CheckSight(leader);
		if (level.killed_monsters != sgKills) { sgKills = level.killed_monsters; sgKillTic = now; }
		SgReloads();
		SgSeen();
		SgEyes();
		if (mate == 0) SgAfter();
		SgBig();
		SgResting();
		if (mate == 0) SgRetreatTick();
	}

	// ------------------------------------------------------------------------------------------------ his head goes first

	// how many tics his head takes to get there (body.zs HEAD_TURN)
	int SgTurns(Vector3 p)
	{
		double off = abs(DeltaAngle(body.headYaw, atan2(p.y - pos.y, p.x - pos.x)));
		return int(min(off, RSQCO_Body.HEAD_SIDE * 2.0) / RSQCO_Body.HEAD_TURN);
	}

	void SgNotice(Actor mo, Vector3 p)
	{
		int now = level.maptime;
		sgSee = mo; sgSeeAt = p;
		sgSeeEnd = now + SG_GLANCE + SgTurns(p);
		sgSeeNext = now + SG_SEE_EVERY;
		nSgSeen++;
		Say(String.Format("SIGNAL his head goes to %s", mo != null ? mo.GetClassName() .. "" : "a noise"));
	}

	private void SgSeen()
	{
		int now = level.maptime;
		bool all = ((now + born) % BN_SENSE) == 0;              // (the tic the brain looked round: brain.zs BnTick)
		int n = bnWho.Size();
		if (all)
		{
			for (int i = sgKnown.Size() - 1; i >= 0; i--) if (sgKnown[i] == null || bnWho.Find(sgKnown[i]) == n) sgKnown.Delete(i);
			if (n == 0) sgFightTic = 0; else if (sgFightTic == 0) sgFightTic = now;
		}
		// new to him: awake, and he sees it (the brain's own look at each in turn: no trace of this file's)
		Actor best = null;
		double near = SIGHT;
		for (int i = 0; i < n; i++)
		{
			if (!all && i != bnAsk && i != (bnAsk + n - 1) % n) continue;       // (the two it has just asked about)
			Actor mo = bnWho[i];
			if (mo == null || bnSeeHim[i] == 0 || !Hostile(mo) || sgKnown.Find(mo) != sgKnown.Size()) continue;
			if (!MxMayTake(mo)) continue;                                       // (he has not made it out yet: sharpmind.zs)
			sgKnown.Push(mo);
			double far = Distance2D(mo);
			if (far < near) { near = far; best = mo; }
		}
		if (best != null && now >= sgSeeNext) SgNotice(best, best.pos);
		// what has just hurt you. If he does not see it he looks at you
		if (bnHurtTic != sgHurtWas)
		{
			sgHurtWas = bnHurtTic;
			if (bnHurtBy != null && (bnHurtBy != sgSee || now >= sgSeeNext))
			{
				if (BnSeesHim(bnHurtBy)) SgNotice(bnHurtBy, bnHurtBy.pos);
				else if (sgSees && now >= sgSnapEnd + SG_SEE_EVERY) { if (LxMay(LX_HURT)) SgSnap(SG_GLANCE, 0.9); }      // (one of them at a time: sharpalive.zs)
			}
		}
	}

	// he looks at you, now
	void SgSnap(int tics, double share)
	{
		sgSnapZ = share;
		sgSnapEnd = level.maptime + tics + SgTurns(SgYou(share));
	}
	// a nod to you: his head comes round first
	void SgNod()
	{
		SgSnap(20, 0.9);
		sgNodEnd = sgSnapEnd;
		sgNodFrom = sgNodEnd - 18;                              // (18 tics: as long as his nod at "come along", marine.zs Think)
	}

	// (handler.zs WorldThingDied) something loud, and the big one
	void SgDied(Actor mo)
	{
		if (mo == null || leader == null || !BrainOn() || !SgFit()) return;
		if (!mo.bBoss && !(mo is "ExplosiveBarrel")) return;
		int now = level.maptime;
		if (Distance3D(mo) < SG_HEAR && (now >= sgSeeNext || mo.bBoss)) SgNotice(null, mo.pos + (0, 0, 24));
		// (a dead thing's target is what killed it: trust.zs)
		if (mo.bBoss && mo.bIsMonster && !HallHolds() && (mo.target == leader || HisLately(mo) || BnClaimOf(mo) >= 0.3)) sgBigTic = now;
	}

	// no further round than his neck goes (body.zs Pose looks straight ahead for what is more than 120 degrees off his chest)
	Vector3 SgNeck(Vector3 p)
	{
		Vector2 d = p.xy - pos.xy;
		double off = DeltaAngle(body.chestYaw, atan2(d.y, d.x));
		if (abs(off) <= 100.0) return p;
		double yaw = body.chestYaw + (off > 0 ? RSQCO_Body.HEAD_SIDE : -RSQCO_Body.HEAD_SIDE);
		double far = max(d.Length(), 32.0);
		return (pos.x + cos(yaw) * far, pos.y + sin(yaw) * far, p.z);
	}

	// (marine.zs Wear) the point his head turns to this tic: what it would have been, or what this file has for it
	Vector3 SgLook(Vector3 plain)
	{
		if (!BrainOn() || !SgFit() || hookPhase != 0 || hkkPhase != 0) return plain;
		int now = level.maptime;
		if (now < sgSnapEnd) return SgNeck(SgYou(sgSnapZ));
		if (psOn) return plain;                                 // (posing: pose.zs)
		if (sgRet == SG_RUN) return wantLook;                   // (he runs: SgRetreatMove has set it ahead of him)
		if (now < sgSeeEnd)
		{
			if (sgSee != null && sgSee.health > 0) sgSeeAt = sgSee.pos + (0, 0, sgSee.height * 0.6);
			return SgNeck(sgSeeAt);
		}
		if (idOn || idGun || bmOn) return plain;                // (a wave, a wait, a fist out: idle.zs, bump.zs)
		if (now >= sgOverFrom && now < sgOverEnd)
		{
			// from your head to your feet
			double part = double(now - sgOverFrom) / max(sgOverEnd - sgOverFrom, 1);
			return SgNeck(SgYou(0.9 - 0.8 * part));
		}
		if (foe != null && now < sgYouEnd) return SgNeck(SgYou(0.9));
		return plain;
	}

	// (marine.zs Wear) what he is doing with his body: a hand up in the sign, a nod
	int SgDoing(int plain)
	{
		if (!BrainOn() || plain >= 4) return plain;
		int now = level.maptime;
		if (sgRet == SG_CALL && now >= sgRetTic + SG_HAND_AT && !body.shotOn) return 2;
		if (now >= sgNodFrom && now < sgNodEnd) return 3;
		return plain;
	}

	// ------------------------------------------------------------------------------------------------ he looks at you

	// are you looking at him? (a body as wide and as tall as his, and a little)
	bool SgStared()
	{
		double far = max(Distance2D(leader), 1.0);
		if (!sgSees || BnOff(self) > 8.0 + atan2(radius, far)) return false;
		double pit = -atan2(pos.z + height * 0.6 - leader.player.viewz, far);
		return abs(leader.pitch - pit) < 12.0 + atan2(height * 0.5, far);
	}

	private void SgEyes()
	{
		int now = level.maptime;
		bool hot = foe != null;
		sgStare = SgStared() ? sgStare + 1 : 0;
		if (sgYouNext == 0) sgYouNext = now + random[rsqcolook](70, 280);
		if (hot && sgYouNext > now + 280) sgYouNext = now + random[rsqcolook](140, 280);
		double gap = Distance2D(leader);
		bool can = sgSees && gap >= SG_NEAR;
		if (now < sgYouEnd)
		{
			if (!can || hot != sgYouHot) sgYouEnd = now;        // (you came too near, a monster came, or it is over)
			else if (!hot && !sgYouBack && sgStare >= SG_STARE && gap <= SG_FACE)
			{
				// he was looking anyway, and you look back: a little longer, and then away
				sgYouBack = true;
				sgYouEnd = min(sgYouFrom + SG_LONGEST, now + random[rsqcolook](35, 70));
				sgBackNext = sgYouEnd + random[rsqcolook](105, 210);
				sgYouNext = max(sgYouNext, sgBackNext);
			}
			return;
		}
		if (!can) return;
		bool back = sgStare >= SG_STARE && now >= sgBackNext;
		if (!back && now < sgYouNext) return;
		if (hot && (Distance2D(foe) < SH_BUSY || RetreatOn())) return;          // (something is on him)
		if (!back && !LxMay(LX_LOOK)) { sgYouNext = now + 35 + mate * 9; return; }      // (another of them is looking at you: sharpalive.zs)
		int tics = hot ? SG_GLANCE : (back && gap <= SG_FACE) ? random[rsqcolook](70, 105) : 35;
		sgYouHot = hot; sgYouBack = back;
		sgYouFrom = now;
		sgYouEnd = now + min(tics + SgTurns(SgYou(0.9)), SG_LONGEST);
		sgBackNext = sgYouEnd + (hot ? random[rsqcolook](140, 280) : random[rsqcolook](105, 210));
		sgYouNext = hot ? sgBackNext : sgYouEnd + random[rsqcolook](280, 525);
	}

	// (marine.zs LookNow) nothing is after him: you, when it is time for it; else what you look at, or a little to a side. A look round
	// lasts as long as it did there (Valve's 1 to 3 seconds, 3 to 5 once relaxed)
	Vector3 SgAbout(Vector3 you)
	{
		int now = level.maptime;
		if (now < sgYouEnd) return you;
		if (now >= lookUntil || lookYou)
		{
			bool relaxed = now - lastFoeTic > 120 * 35;
			lookUntil = now + int((relaxed ? frandom[rsqcolook](3.0, 5.5) : frandom[rsqcolook](1.0, 3.5)) * 35.0);
			lookYou = false;
			if (random[rsqcolook](0, 1) == 0)
				lookAt = you + (cos(leader.angle) * cos(leader.pitch), sin(leader.angle) * cos(leader.pitch), -sin(leader.pitch)) * 512.0;
			else
			{
				double a = angle + frandom[rsqcolook](-70.0, 70.0);
				lookAt = pos + (cos(a) * 384.0, sin(a) * 384.0, 38.0 + frandom[rsqcolook](-24.0, 24.0));
			}
		}
		return lookAt;
	}

	// a fight is over. Was it a hard one? Then he looks you over, once
	private void SgAfter()
	{
		int now = level.maptime;
		if (bnWho.Size() > 0) { sgPeak = max(sgPeak, int(bnDanger)); sgQuiet = 0; }
		else if (foe == null) sgQuiet++;
		if (sgPeak > 0 && sgQuiet >= 18)
		{
			if (sgPeak > 50 && now > sgOverEnd + SG_OVER_BY) sgOverBy = now + SG_OVER_BY;
			sgPeak = 0;
		}
		if (sgOverBy == 0) return;
		if (now > sgOverBy || foe != null) { sgOverBy = 0; return; }
		double gap = Distance2D(leader);
		if (psOn || sgBigTic != 0 || now < sgSnapEnd || !sgSees || gap < SG_NEAR || gap > IDLE_NEAR) return;
		sgOverBy = 0;
		sgOverFrom = now;
		sgOverEnd = now + SG_OVER + SgTurns(SgYou(0.9));
		if (leader.health < SG_GIFT_AT) sgGiftEnd = now + SG_GIFT_FOR;
		Say(String.Format("SIGNAL he looks you over, health %d", leader.health));
	}
	// (share.zs ShareChoose) he has just looked you over and you are under half: a stimpack, if he has one left
	bool SgGift() { return BrainOn() && leader != null && level.maptime < sgGiftEnd && leader.health < SG_GIFT_AT; }

	// ------------------------------------------------------------------------------------------------ you reload
	//
	// A gun made for hand reloading in VR is never in a Reload state: Forge2's guns (Vanilla Doom VR, forge2/kit/gun.zs) have one that lasts a
	// tic, and the whole of it goes on in the hands. What of it another script can see, for any pack, none named:
	//   ROUNDS LEAVE YOUR POCKET WITH NO SHOT   a gun with its own magazine takes them as you take the new one (or the shells) from your belt. A
	//                       gun that shoots straight out of your pocket loses them with the trigger held: that is a shot. One kind going
	//                       down as the gun's other kind goes up is a reload whatever the trigger does (packs that count a magazine as ammo)
	//   ITS MAGAZINE IS NOT DRAWN   a gun drawn in layers whose magazine is a layer of its own, state PartMag (every Forge2 set): out from the
	//                       tic it is out until the new one is in. Only for a gun that has shown it for a while: a pump gun's PartMag is the shell going in
	//   THE RELOAD BUTTON   of a gun that has a Reload state: a moment, until one of the others says it is so
	private void SgReloads()
	{
		int now = level.maptime;
		// (your hands are the same for all of them: Rip has read them. While he does not, a man who is DOWN for one, each reads for himself)
		RSQCO_Marine r = null;
		if (mate > 0 && hand != null) r = hand.marine;
		if (r != null && r.leader == leader && r.sgRlTic > 0 && r.sgRlTic >= now - 1) { sgRlEnd[0] = r.sgRlEnd[0]; sgRlEnd[1] = r.sgRlEnd[1]; }
		else SgHands();
		// one glance at your hands, and then the monsters
		bool cover = YouReload() && BnCover();
		if (cover && !sgRlWas && sgSees && now >= sgSnapEnd && Distance2D(leader) >= SG_NEAR && !RetreatOn() && LxMay(LX_LOAD)) SgSnap(7, 0.6);
		sgRlWas = cover;
	}
	private void SgHands()
	{
		int now = level.maptime;
		let pl = leader.player;
		int keys = pl.cmd.buttons;
		if (mate > 0 && sgRlTic < now - 1) { sgRlGun[0] = null; sgRlGun[1] = null; sgRlKeys = keys; }      // (what he remembers of them is old: begin again)
		sgRlTic = now;
		int fresh = keys & ~sgRlKeys;
		sgRlKeys = keys;
		if ((keys & BT_ATTACK) != 0) { sgRlPull[0] = now; sgShotTic = now; }
		if ((keys & BT_OFFHANDATTACK) != 0) sgRlPull[1] = now;
		for (int h = 0; h < 2; h++)
		{
			Weapon w = h == 0 ? pl.ReadyWeapon : pl.OffhandWeapon;
			Weapon other = h == 0 ? pl.OffhandWeapon : pl.ReadyWeapon;
			int one = (w != null && w.Ammo1 != null) ? w.Ammo1.Amount : -1;
			int two = (w != null && w.Ammo2 != null && w.Ammo2 != w.Ammo1) ? w.Ammo2.Amount : -1;
			if (w != sgRlGun[h])
			{
				// another gun: begin again
				sgRlGun[h] = w; sgRlOne[h] = one; sgRlTwo[h] = two;
				sgRlMag[h] = 0; sgRlOut[h] = 0; sgRlEnd[h] = 0;
				continue;
			}
			if (w == null) continue;
			bool less1 = one >= 0 && one < sgRlOne[h], more1 = sgRlOne[h] >= 0 && one > sgRlOne[h];
			bool less2 = two >= 0 && two < sgRlTwo[h], more2 = sgRlTwo[h] >= 0 && two > sgRlTwo[h];
			sgRlOne[h] = one; sgRlTwo[h] = two;
			// (the free hand's trigger is what takes the magazine: it counts as a shot only with a gun of the same ammo in that hand)
			int pulled = sgRlPull[h];
			if (other != null && other.Ammo1 != null && other.Ammo1 == w.Ammo1) pulled = max(pulled, sgRlPull[1 - h]);
			// (a big gun's shot goes off half a second after the trigger: so the gun has to be standing ready as well)
			if (sgRlOf[h] != w) { sgRlOf[h] = w; sgRlReady[h] = w.FindState("Ready"); sgRlPart[h] = w.FindState("PartMag"); }
			let gs = pl.FindPSprite(h == 0 ? PSP_WEAPON : PSP_OFFHANDWEAPON);
			bool resting = gs != null && gs.CurState != null && w.InStateSequence(gs.CurState, sgRlReady[h]) && !(pulled > 0 && now <= pulled + 12);
			bool took = (less1 && more2) || (less2 && more1) || (less1 && resting);
			if (took) sgRlEnd[h] = now + SG_RL_HAND;
			int asks = h == 0 ? (BT_RELOAD | BT_MAINHANDRELOAD) : BT_OFFHANDRELOAD;
			if ((fresh & asks) != 0 && one > 0 && w.FindState("Reload") != null) sgRlEnd[h] = max(sgRlEnd[h], now + SG_RL_ASK);
			State ms = sgRlPart[h];
			if (ms != null)
			{
				bool drawn = false;
				int looked = 0;
				for (PSprite ps = pl.psprites; ps != null && looked < 200 && !drawn; ps = ps.Next)
				{
					looked++;
					if (ps.Caller == w && ps.CurState == ms) drawn = true;
				}
				if (drawn) { sgRlMag[h] = min(sgRlMag[h] + 1, 1000); sgRlOut[h] = 0; }
				else if (sgRlMag[h] >= SG_RL_SHOWN)
				{
					sgRlOut[h]++;
					if (sgRlOut[h] < SG_RL_MOST) sgRlEnd[h] = max(sgRlEnd[h], now + SG_RL_ASK);
				}
				else sgRlMag[h] = 0;
			}
			// its own trigger pulled with the magazine in: you are done
			if (sgRlPull[h] == now && sgRlOut[h] == 0 && !took) sgRlEnd[h] = 0;
		}
	}
	// (brain.zs YouReload)
	bool SgLoading() { return level.maptime < sgRlEnd[0] || level.maptime < sgRlEnd[1]; }

	// ------------------------------------------------------------------------------------------------ the big one is yours
	private void SgBig()
	{
		int now = level.maptime;
		if (sgBigTic == 0 || now < sgBigTic + SG_BIG_AT) return;
		sgBigTic = 0;
		double gap = Distance2D(leader);
		if (HallHolds() || gap > SG_HEAR || !CheckSight(leader)) return;
		bool more = foe != null || sgRet != 0;
		for (int i = 0; i < bnWho.Size() && !more; i++) if (Hostile(bnWho[i])) more = true;
		if (!more && gap >= SG_NEAR && gap <= POSE_LEASH * 2.0 && OnFloor() && !psOn && !idOn && !idGun && !bmOn && !body.shotOn && body.captured)
		{
			body.DoMove("flex", AngleTo(leader), POSE_RATE);
			if (body.MoveIn("flex"))
			{
				// (pose.zs has him from here: it drops it for a monster, a hit, or you walking off)
				psOn = true; psWhich = 0;
				psUntil = now + SG_BIG_FOR;
				psYouAt = leader.pos;
				SgSnap(SG_BIG_FOR, 0.9);
				Say("SIGNAL the big one is dead: a flex");
				return;
			}
		}
		SgNod();
		Say("SIGNAL the big one is dead: a nod");
	}

	// ------------------------------------------------------------------------------------------------ what he calls
	// (call.zs CallTick) he has just called this one and taken it for his own
	void SgRest(Actor mo)
	{
		if (!BrainOn() || mo == null || foe != mo || thatFoe != null || BnClose(mo) || BnCover()) return;
		if (cvLaser == null) cvLaser = CVar.FindCVar("rsqco_laser");      // (not looked up yet on a new map or after a load)
		if (cvLaser != null && !cvLaser.GetBool()) return;      // (no laser: nothing to see)
		sgRestOn = mo; sgRestFor = 0; sgRestEnd = level.maptime + SG_REST_MOST;
	}
	private void SgResting()
	{
		if (sgRestOn == null) return;
		int now = level.maptime;
		if (now >= sgRestEnd || sgRestFor >= SG_REST || foe != sgRestOn || thatFoe != null || !Hostile(sgRestOn) || BnClose(sgRestOn) || BnCover()) { sgRestOn = null; return; }
		if (bnHurtBy != null && bnHurtBy != sgRestOn) { sgRestOn = null; return; }      // (something has just hurt you: that comes first)
		if (body.gunUp >= 0.85 && abs(DeltaAngle(aimYaw, AngleTo(sgRestOn))) < 6.0) sgRestFor++;
		nextShot = max(nextShot, now + 1);                      // (Fight, later in this tic, waits; the tic after he is let go he may fire)
	}
	// (brain.zs BnWorth) and he does not leave it for another in that second
	double SgRests(Actor mo) { return (mo != null && mo == sgRestOn) ? 150.0 : 0.0; }

	// ------------------------------------------------------------------------------------------------ the retreat

	// the way out: your trail walked backwards, as far as it can be walked. True if it gets somewhere better
	bool SgWay()
	{
		sgX.Clear(); sgY.Clear(); sgZ.Clear(); sgLong.Clear();
		if (hand == null || hand.tx.Size() < 12) return false;
		int n = hand.tx.Size();
		Vector3 last = leader.pos;
		double back = 0;
		sgX.Push(last.x); sgY.Push(last.y); sgZ.Push(last.z); sgLong.Push(0);
		for (int i = n - 1; i >= 0 && sgX.Size() < 64 && back < SG_BACK_MOST; i--)
		{
			if (i < n - 1 && hand.tk[i + 1] == RSQCO_Handler.CR_JUMP) return false;     // (a teleporter brought you: no way back)
			Vector3 c = (hand.tx[i], hand.ty[i], hand.tz[i]);
			if (hand.tk[i] == RSQCO_Handler.CR_AIR) c.z = FloorAt(c.xy);
			double far = (c.xy - last.xy).Length();
			if (far < 1.0) continue;
			if (!Walkable(last, c)) return false;               // (a ledge you dropped off, a lift that has gone)
			back += far;
			bool safe = back >= SG_BACK && (c.xy - leader.pos.xy).Length() >= SG_APART;
			for (int k = 0; k < bnWho.Size(); k++)
			{
				Actor mo = bnWho[k];
				if (mo == null || !Hostile(mo)) continue;
				double off = (mo.pos.xy - c.xy).Length();
				// (they are ALL round you when it matters: over its first 256 units only one that stands ON the way shuts it. Launches room43 and
				// room44: he found no way out for 95 tics and you went DOWN)
				if (back > SG_ONWAY && off < (back < 256.0 ? mo.radius + 24.0 : SG_ONWAY)) return false;
				if (off < SG_SAFE) safe = false;
			}
			sgX.Push(c.x); sgY.Push(c.y); sgZ.Push(c.z); sgLong.Push(back);
			if (safe) return true;
			last = c;
		}
		return false;
	}
	double SgWhole() { return sgLong.Size() > 0 ? sgLong[sgLong.Size() - 1] : 0.0; }
	// the place this far along it
	Vector3 SgPlace(double along)
	{
		int n = sgLong.Size();
		if (n == 0) return pos;
		for (int i = 1; i < n; i++)
		{
			if (sgLong[i] < along) continue;
			double f = clamp((along - sgLong[i - 1]) / max(sgLong[i] - sgLong[i - 1], 0.01), 0.0, 1.0);
			return (sgX[i - 1] + (sgX[i] - sgX[i - 1]) * f, sgY[i - 1] + (sgY[i] - sgY[i - 1]) * f, sgZ[i - 1] + (sgZ[i] - sgZ[i - 1]) * f);
		}
		return (sgX[n - 1], sgY[n - 1], sgZ[n - 1]);
	}
	double SgAway(int i, Vector2 p) { return (p - (sgX[i], sgY[i])).Length(); }

	// the next corner of it ahead of you: where it bends, or a room's length on
	double SgCorner()
	{
		int n = sgLong.Size();
		for (int i = sgPi + 2; i < n - 2; i++)
		{
			double on = sgLong[i] - sgLong[sgPi];
			if (on < 96.0) continue;
			if (on > 256.0) return sgLong[i];
			double a = atan2(sgY[i] - sgY[i - 2], sgX[i] - sgX[i - 2]);
			double b = atan2(sgY[i + 2] - sgY[i], sgX[i + 2] - sgX[i]);
			if (abs(DeltaAngle(a, b)) > 35.0) return sgLong[i];
		}
		return SgWhole();
	}

	private bool SgCalls()
	{
		int now = level.maptime;
		if (now < sgRetNext || now < sgRetTry || ((now + born) % BN_SENSE) != 2 || !SgRetWanted()) return false;
		if (bnHardTic == 0 || now - bnHardTic < SG_HARD) return false;
		if (leader.health >= SG_WEAK && health >= SG_WEAK && (sgFightTic == 0 || now - max(sgKillTic, sgFightTic) < SG_DRY)) return false;
		if (staying || holdFire || shoOn || HallHolds() || foe == null || !OnFloor() || level.maptime < dashTic + 14) return false;
		if (body.shotOn || psOn || hookPhase != 0 || hkkPhase != 0 || nadeWind > 0 || shWind > 0 || mantleTics > 0 || shoveTics > 0) return false;
		if (leader.pos.z > leader.floorz + 1.0 && !leader.bOnMobj) return false;
		if (Distance2D(leader) > FM_LEASH || !sgSees) return false;
		if (SgWay()) return true;
		sgRetTry = now + 18;                                    // (nowhere better: he looks again in half a second)
		return false;
	}

	// back to moving as he ever did (then: 0, or SG_AFTER while the nod is still owed)
	void SgLeave(int then, String why)
	{
		bool was = sgRet >= SG_CALL && sgRet <= SG_STAND;
		if (sgSweep) { if (body != null && body.ArmIn("throw")) body.shotOn = false; sgSweep = false; }
		sgRet = then;
		sgStuck = 0;
		if (was && !duelOn && hand != null && leader != null) HallTrail();         // (not when a hunt has just put him far back on your trail: this would have sent him to its near end)
		// (hall.zs: he takes your trail up at the newest crumb he can walk straight to)
		Say("RETREAT " .. why);
	}

	private void SgRetreatTick()
	{
		int now = level.maptime;
		if (sgRet == 0)
		{
			if (!SgCalls()) return;
			sgRet = SG_CALL; sgRetTic = now; sgRetNext = now + SG_EVERY;
			sgPi = 0; sgHi = 0; sgCool = 0; sgStill = 0; sgStuck = 0; sgSweep = false;
			SgSnap(SG_CALL_FOR - 8, 0.9);
			PulseAsk(2, 2);
			nSgRet++;
			Say(String.Format("RETREAT called: danger %d, your health %d, his %d, the way is %d long", bnDanger, leader.health, health, SgWhole()));
			return;
		}
		int since = now - sgRetTic;
		if (staying || holdFire || shoOn || HallHolds() || !SgRetWanted()) { SgLeave(0, "over: another order"); return; }
		sgCool = bnDanger < 50.0 ? sgCool + 1 : 0;
		if (sgCool >= SG_COOL)
		{
			SgLeave(0, "over: it has calmed down");
			SgNod();
			sgOverFrom = sgSnapEnd; sgOverEnd = sgOverFrom + 35;
			return;
		}
		if (sgRet == SG_AFTER) { if (since > SG_MOST + 350) sgRet = 0; return; }
		if (since > SG_MOST) { SgLeave(SG_AFTER, "over: it has gone on long enough"); return; }

		// ---- how far along it you are (from where you were: a trail may pass the same place twice), and he is
		int n = sgLong.Size();
		if (n < 2) { SgLeave(0, "over: no way"); return; }
		int from = max(sgPi - 6, 0), upto = min(sgPi + 8, n - 1);
		double near = 1000000.0;
		for (int i = from; i <= upto; i++) { double f = SgAway(i, leader.pos.xy); if (f < near) { near = f; sgPi = i; } }
		sgHisOff = 1000000.0;
		for (int i = 0; i < n; i++) { double f = SgAway(i, pos.xy); if (f < sgHisOff) { sgHisOff = f; sgHi = i; } }
		if (near > SG_OFF || Distance2D(leader) > IDLE_NEAR) { SgLeave(SG_AFTER, "you went another way"); return; }
		double gone = sgLong[sgPi], whole = SgWhole();
		sgStill = leader.vel.xy.Length() < 2.0 ? sgStill + 1 : 0;
		if ((leader.player.cmd.buttons & BT_OFFHANDATTACK) != 0) sgShotTic = now;       // (the main hand's: SgReloads)

		if (sgRet == SG_CALL)
		{
			if (since == SG_SWEEP_AT && !body.shotOn)
			{
				Vector3 there = SgPlace(min(whole, 176.0));
				sgSweep = body.DoArm("throw", atan2(there.y - pos.y, there.x - pos.x) + 180.0, 1.2);
			}
			if (sgSweep && !body.ArmIn("throw")) sgSweep = false;           // (a dive took his arm)
			if (sgSweep && body.ShotAt() >= SG_SWEEP_TO) body.shotRate = 0;  // behind him: held there
			if (since >= SG_CALL_FOR)
			{
				if (sgSweep) { body.shotOn = false; sgSweep = false; }
				sgRet = SG_HOLD;
			}
		}
		else if (sgRet == SG_HOLD)
		{
			if (gone >= SG_GOING) { sgRet = SG_FOLLOW; sgTurnTic = now; Say("RETREAT you go: he covers you"); }
			else if (since > SG_WAIT) SgLeave(0, "you did not go: he stays and fights");
		}
		else if (whole - gone < 40.0) SgLeave(SG_AFTER, "you are there");
		else if (sgRet == SG_FOLLOW)
		{
			if (sgStill >= 12 && now - sgShotTic < 18 && now - sgTurnTic > 35 && whole - gone > 96.0 && !body.shotOn)
			{
				sgRet = SG_RUN; sgTurnTic = now; sgGoal = SgCorner();
				Say(String.Format("RETREAT his turn: %d on", sgGoal - gone));
			}
		}
		else if (sgRet == SG_RUN)
		{
			Vector3 there = SgPlace(sgGoal);
			if ((there.xy - pos.xy).Length() < 24.0 || now - sgTurnTic > SG_TURN_MOST) { sgRet = SG_STAND; sgTurnTic = now; Say("RETREAT he covers you from there"); }
		}
		else if (gone > sgGoal + SG_GOING) { sgRet = SG_FOLLOW; sgTurnTic = now; Say("RETREAT you are past him"); }
	}

	// one step along the way toward this far along it: he keeps to where you walked, so he fits. Off it, he goes to it first
	private Vector3 SgAlong(double along)
	{
		if (sgHisOff > 72.0) return (sgX[sgHi], sgY[sgHi], sgZ[sgHi]);
		return SgPlace(sgLong[sgHi] + clamp(along - sgLong[sgHi], -56.0, 56.0));
	}

	// behind you on the way, between you and them, and not in front of your gun
	private Vector3 SgBehind()
	{
		double along = sgLong[sgPi] - SG_BEHIND;
		Vector3 g = pos;
		// (launch room45: 56 aside of the way, out of your fire, he counted as OFF it (SgAlong's 40) and so his goal was the place he stood at: he
		// stayed 339 behind. What counts is YOU: far off, and nothing between you, he comes straight to his distance from you)
		Vector2 off = pos.xy - leader.pos.xy;
		bool toYou = off.Length() > SG_BEHIND + 32.0;
		if (toYou)
		{
			Vector2 near = leader.pos.xy + off.Unit() * SG_BEHIND;
			Vector3 to = (near, FloorAt(near));
			if (Walkable(pos, to) && Walkable(to, leader.pos)) g = to; else toYou = false;
		}
		if (toYou) { }
		else if (along >= 0) g = SgAlong(along);
		else if (foe != null)
		{
			// (you have only just gone: on the line from you to them)
			Vector2 u = foeAt.xy - leader.pos.xy;
			if (u.Length() < 1.0) return pos;
			Vector2 p = leader.pos.xy + u.Unit() * min(SG_BEHIND, u.Length() * 0.5);
			g = (p, FloorAt(p));
			if (!Walkable(leader.pos, g) || !Walkable(pos, g)) return pos;
		}
		if (!InYourFire(g.xy)) return g;
		Vector2 across = (-sin(leader.angle), cos(leader.angle));
		Vector2 r = pos.xy - leader.pos.xy;
		int way = r.x * across.x + r.y * across.y >= 0 ? 1 : -1;
		for (int k = 0; k < 2; k++)
		{
			Vector2 q = g.xy + across * (56.0 * way);
			Vector3 there = (q, FloorAt(q));
			if (!InYourFire(q) && Walkable(g, there)) return there;
			way = -way;
		}
		return g;
	}

	// (marine.zs Think, twice) the only thing that moves him in a retreat. early: before his arm's moves, for the sign and his run, which nothing breaks into;
	// and after them for the rest, so that a monster that has reached him still gets his fist
	bool SgRetreatMove(bool early)
	{
		if (!RetreatOn()) return false;
		// (launch room41: you had gone, a pinky was in his face, and his fists and his gun's butt, which come before the late call, held him 278 units
		// from you while the rest went after you. While he is behind his place he goes first; not getting along it, his fists clear the way)
		Vector3 post2 = pos;
		if (sgRet == SG_FOLLOW) post2 = SgBehind();
		bool first = sgRet == SG_CALL || sgRet == SG_RUN || (sgRet == SG_FOLLOW && sgStuck < 8 && (post2.xy - pos.xy).Length() > 48.0);
		if (early != first) return false;
		if (!early && TsRipRear()) return true;                 // (where he waits for you and where he covers you from: behind something, if there is anything. tacsquad.zs)
		int now = level.maptime;
		if (ackTics > 0 && early) ackTics--;
		Vector3 goal = pos;
		if (sgRet == SG_FOLLOW) goal = post2;
		else if (sgRet == SG_RUN) goal = SgAlong(sgGoal);
		Vector2 d = goal.xy - pos.xy;
		double dist = d.Length(), want = 0;
		vel.xy = (0, 0);
		if (dist > (sgRet == SG_RUN ? 2.0 : 12.0))
		{
			double top = hand.fast * 1.15;                      // (as Think: a little faster than you have gone lately)
			top = sgRet == SG_RUN ? clamp(top, 12.0, 20.0) : max(top, 7.0);
			want = min(top, dist);
			vel.xy = d / dist * want;
		}
		else if (flankTic == now && flankDir.Length() > 0.5) { vel.xy = flankDir * 7.0; want = 7.0; }      // (you are in his line of fire: Fight)
		if (sgRet == SG_RUN)
		{
			if (want > 1.0) wantYaw = atan2(d.y, d.x);
			wantLook = pos + (cos(wantYaw) * 256.0, sin(wantYaw) * 256.0, 38.0);
		}
		else
		{
			if (foe != null) wantYaw = aimYaw;                  // he stays turned to them
			wantLook = foeAt + (0, 0, 32.0);
		}
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantGesture = want > 1.0 ? 1 : 0;
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (want > 1.0 && !walkingNow) SetStateLabel("See");
		else if (want <= 1.0 && walkingNow) SetStateLabel("Spawn");
		holding = false;
		stalls = 0; bump = 0; farTics = 0; badTics = 0;
		markTic = now; markDist = 1000000.0; markPos = pos; markAt = at;
		// stopped dead: a door that has shut again, or no way (as the ladder, marine.zs Think)
		if (want > 2.0 && (pos.xy - lastPos.xy).Length() < 0.5) sgStuck++; else sgStuck = 0;
		if (sgStuck == 4)
		{
			Line bl = MovementBlockingLine != null ? MovementBlockingLine : BlockingLine;
			if (bl != null) UseLine(bl, true);
		}
		if (sgStuck >= 35) SgLeave(SG_AFTER, "he can not get along it");
		return true;
	}

	// (marine.zs Wear) his gun is down: his arm is in the sign, or he runs
	bool SgGunDown() { return SqGunDown() || RetreatOn() && (sgRet == SG_RUN || (sgRet == SG_CALL && level.maptime >= sgRetTic + SG_HAND_AT)); }

	// (marine.zs Laser) in the sign his laser is on the floor of the way out. True: it is drawn, and not on what he aims at
	bool SgBeam()
	{
		if (!RetreatOn() || sgRet != SG_CALL || level.maptime < sgRetTic + SG_HAND_AT + 4) return false;
		return SgBeamTo(SgPlace(min(SgWhole(), 176.0)));
	}
	// ...or on any other place he means (squad.zs)
	bool SgBeamTo(Vector3 there)
	{
		if (body == null || !body.armed || body.gun == null || isDown || body.gun.shot == RSQCO_Gun.S_MELEE) return false;
		if (cvLaser == null) cvLaser = CVar.FindCVar("rsqco_laser");
		if (cvLaser != null && !cvLaser.GetBool()) return false;
		Vector3 from = body.muzzle;
		Vector3 d = there - from;
		double whole = d.Length();
		if (whole < 8.0) return false;
		double yaw = atan2(d.y, d.x), pit = -atan2(d.z, d.xy.Length());
		FLineTraceData tr;
		if (LineTrace(yaw, whole + 16.0, pit, TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr) && tr.HitType != TRACE_HitNone) whole = min(whole, tr.Distance);
		Vector3 u = d / d.Length();
		int n = clamp(int(whole / 8.0), 4, LASER_DOTS);
		for (int i = 1; i <= n; i++)
		{
			Vector3 p = from + u * (whole * i / n) - pos;
			bool last = i == n;
			A_SpawnParticle(LASER_COLOUR, SPF_FULLBRIGHT, 1, last ? 5.0 : 1.5, 0, p.x, p.y, p.z, 0, 0, 0, 0, 0, 0, last ? 1.0 : 0.7);
		}
		return true;
	}
}
