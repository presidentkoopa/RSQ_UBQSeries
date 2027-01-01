// RSQ_Companion -- the marine.
//
// STAGE 1: IT FOLLOWS. Four promises (RSQ_EngineSurvey QZD_17.3/apply/11_COMPANION.md 3.1):
//   never lost, never in the way, never changes the map's outcome, never ends the session.
//
// HOW IT MOVES. Its velocity is set toward a goal each tic and the engine moves it, as it moves the player: in steps
// shorter than its radius, sliding along walls, dropping off ledges (survey 26 6, 7, 10.1). It wears the player's own
// box and step height, read from his pawn, so where he walked it fits.
//
// NOT THE MONSTER BUNDLE. `Monster` sets COUNTKILL, ISMONSTER and the three flags that work lines by touch (rig, N4).
// Each flag here is set on purpose. Not SHOOTABLE in Stage 1: your shots pass through it and nothing hurts it.

class RSQCO_Marine : Actor
{
	// ---- what the brain wants, for whatever body draws it (a sprite now, RSQ Avatar later). The body reads; it never writes.
	double wantYaw;             // which way the body should face
	Vector3 wantLook;           // what the head should look at
	int wantGesture;            // 0 idle, 1 walking, 2 a hand up (waiting on a door or lift; told to stay), 3 a nod, 4 a shake of the head, 5 down, 6 up a ledge

	PlayerPawn leader;
	transient RSQCO_Handler hand;
	bool sized;

	// ---- the body it wears (body.zs): RSQ Avatar's marine in fifteen pieces. null: the flat sprite
	RSQCO_Body body;
	transient CVar cvBody, cvMocap, cvWeight, cvSteps, cvHeft, cvFit;
	int bodyAsk;                // when the menu was last asked
	int bodyIs;                 // -1 the flat sprite, 0 Avatar's first marine, 1 Doomguy

	// ---- the trail
	int at;                     // the next crumb to reach, counted from the trail's start (the newest + 1: caught up)
	int seenSerial;             // the trail this count belongs to; a load starts a new one
	int replayed;               // the crumb whose line was last seen to
	bool directOk;              // a straight walk to him is open (asked every few tics)
	int forceTrail;             // tics left of "stay on his trail" after a straight walk failed
	bool holding;

	// ---- the ladder
	double markDist; Vector3 markPos; int markTic; int markAt;
	int stalls;
	int bump; Vector3 lastPos;
	int waitTics;               // standing by for a door or a lift it has just worked
	int farTics, badTics;

	// ---- his orders (Use on him): stay here, or come along
	bool staying;
	Vector3 post;               // where he was told to stay
	int orderTic;               // when he was last told, so one press is one order
	int ackTics;                // tics left of showing that he heard
	bool sent;                  // on his way to a post he was pointed at
	bool refused;               // he was pointed somewhere he can see no way to: a shake of the head
	int sentTic; Vector3 sentFrom;

	// ---- the fight (Fight, below)
	Actor foe;                  // what he is shooting at
	bool hadFoe;
	double aimYaw, aimPitch;    // where his gun points, eased toward the foe
	int nextShot;
	Array<Actor> hisMo;         // what the player has hurt lately, and when: those kills are the player's
	Array<int> hisTic;
	transient CVar cvFight, cvCredit;
	int nShots, nHeld, nKills, nBlank;
	int lastHisHurt;            // when the player last hurt a monster
	bool holdFire;              // told to hold his fire (commands.zs)
	int flankTic, flankSide; Vector2 flankDir;      // the player is in his line of fire: which way he steps to clear it

	// ---- DOWN (below)
	bool isDown;
	Actor downedBy;             // the monster that put him down: kill it and he is up
	int downTic;                // when he went down
	bool downLate;              // nobody came in time: he gets up by himself, later and weaker
	int downs;                  // how many times on this map
	int hurtTic;
	int nDown, nUp;

	// ---- his moves (below): the ledge grab, the jump, the dodge
	int mantleTics, shoveTics;
	double mantleTop, mantleYaw;
	int hopTic, dashTic, airJumps;
	int nMantle, nHop, nDash;

	// ---- counts, for the log
	int born;
	int nUse, nTrail, nJump, nCatch, nOrder;
	double maxGap, gapSum; int gapN, gapFar;

	const REACH = 24.0;         // this near a crumb is at it
	// HOLD_IN (a setting now: tune.zs) was 80.0;       // stop this far from him
	// HOLD_OUT (a setting now: tune.zs) was 128.0;     // and start again past this
	const SPACE = 40.0;         // nearer than this is in his face
	const NEAR_SLOW = 75.0;     // inside this of the player he moves no faster than a walk
	const DIRECT = 320.0;       // a straight walk is tried inside this

	Default
	{
		Radius 16;
		Height 56;
		Mass 100;
		Speed 0;
		Translation "112:127=96:111";       // the second player's indigo
		Tag "Rip Van Tear";
		+SOLID
		+FRIENDLY
		+DROPOFF
		+NOBLOCKMONST
		+SLIDESONWALLS
		+CANPASS
		+INTERPOLATEANGLES
		// DOWN (below): a monster can hurt him. SHOOTABLE so its bullets find him; the handler takes the flag off for the
		// length of each of the player's own shots, so those still pass through him.
		Health 100;
		+SHOOTABLE
		+DONTTHRUST
		+NOTAUTOAIMED
		+DONTGIB
		+NOICEDEATH
		+DONTMORPH
		PainChance 0;
		BloodColor "80 00 00";
	}

	States
	{
	Spawn:
		PLAY A -1;
		Stop;
	See:
		PLAY ABCD 4;
		Loop;
	}

	// You walk through it and it through you; a missile flies through it. Asked both ways, and either no passes (survey 26 12.1).
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (other == null) return true;
		if (other.player != null || other is "RSQCO_Marine") return false;      // (nor two of a squad: mates.zs)
		// a monster's missile hits him; yours, a friend's and his own fly through
		if (other.bMissile) return !isDown && (!InHall() || DuelLive()) && other.target != null && ((other.target.bIsMonster && !other.target.bFriendly) || RSQCO_Sides.Foe(other.target, self));      // (yours too, in a duel: duel.zs)
		return true;
	}

	// HIS ORDERS. Use on him: stay here, and again to come along. By hand (hands.zs): a fist up, stay; a hand drawn in, come
	// along; an arm out, go there. One order every third of a second at most. Only his own player gives them.
	// Told to stay, he stays: no ladder, no catch-up, however far you go. Told to come, he walks your trail from where he
	// stood, as far back as it is kept, and takes the catch-up only when that is gone.
	// GO THERE is honest about what he can do: a place he can see and walk straight to, or one he knows a way to (mapway.zs).
	// Anywhere else he shakes his head and stays as he was.
	enum EOrder { O_COME, O_STAY, O_GO }

	void Order(int what, Vector3 where)
	{
		if (isDown || level.maptime < orderTic + 12) return;
		orderTic = level.maptime;
		TsDrop("an order");                                      // (his cover: tacsquad.zs)
		if (against) { NoOrder(); return; }                      // (hunt.zs)
		if (Lounging() && what != O_STAY) LgOver("you want him");      // (lounge.zs)
		if (RestAsked(what)) return;                             // (couch.zs)
		MateOrder(what);                                         // (mates.zs)
		ackTics = 30;
		refused = false;
		bool stood = staying; Vector3 stoodAt = post;
		MwDrop();                                                // (mapway.zs: whatever way he was on)
		if (what == O_STAY)
		{
			staying = true; sent = false;
			post = pos;
			vel.xy = (0, 0);
			Say("ORDER stay");
		}
		else if (what == O_GO)
		{
			if (CanWalkTo(where))
			{
				staying = true; sent = true;
				post = (where.xy, FloorAt(where.xy));
				sentTic = level.maptime; sentFrom = pos;
				Say("ORDER go there");
			}
			else if (MwSend(where, stood, stoodAt))
			{
				// no straight way: he thinks whether he knows another. He nods when he has one (mapway.zs MwPostStep)
				staying = true; sent = true;
				post = (where.xy, FloorAt(where.xy));
				sentTic = level.maptime; sentFrom = pos;
				ackTics = 0;
				Say("ORDER go there: not straight, he looks for a way");
			}
			else
			{
				refused = true;
				Say("ORDER go there: he sees no way");
			}
		}
		else
		{
			// as Settle, but his place on your trail is kept: that is the way back to you
			staying = false; sent = false;
			stalls = 0; bump = 0; forceTrail = 0; farTics = 0; badTics = 0; waitTics = 0;
			markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
			lastPos = pos;
			holding = false;
			Say("ORDER come along");
		}
		nOrder++;
	}

	int usedTic;                    // the tic you last pressed Use on him (hands.zs: that press is no hand sign as well)
	override bool Used(Actor user)
	{
		if (user == null || user != leader) return false;
		usedTic = level.maptime;
		if (SdUsed()) return true;                              // (a fight of sides: only your own men take your hand. sides.zs)
		if (isDown)
		{
			if (heDown) return true;            // you are DOWN yourself: one of you must shoot his target (rescue.zs)
			if (downLate) return true;          // too late for a hand up: he is getting up by himself
			if (!downDuel) Trusted(TR_REACHED, "you reached him while he was down");      // (trust.zs)
			bool dueling = downDuel;
			GetUp("you reached him", HEALTH_FULL);
			if (dueling) Mended();              // (hunt.zs)
			if (!dueling) UpBlast();            // (owedmark.zs)
			return true;
		}
		if (Lounging()) { orderTic = 0; Order(O_COME, pos); return true; }      // (lounge.zs)
		if (RestAsked(O_COME)) return true;                             // (couch.zs)
		if (mate == 0 && UsedTwice()) return true;                                   // the second press: his guns and levels (status.zs)
		Order(staying ? O_COME : O_STAY, pos);
		return true;
	}

	// A place he can walk straight to: near enough, nothing in the way at the height of a step, and floor all the way.
	bool CanWalkTo(Vector3 t)
	{
		Vector2 d = t.xy - pos.xy;
		double far = d.Length();
		if (far < 8.0) return true;
		if (far > 1600.0) return false;
		FLineTraceData tr;
		if (LineTrace(atan2(d.y, d.x), far, 0, TRF_THRUACTORS, MaxStepHeight, 0, 0, tr) && tr.HitType != TRACE_HitNone && tr.Distance < far - 16.0) return false;
		return Walkable(pos, (t.xy, FloorAt(t.xy)));
	}

	// ------------------------------------------------------------------------------------------------ DOWN
	//
	// The owner, 2026-12-23 03:40: "it partakes in the RSQ Series, it can go DOWN and be revived by looking for its target, or
	// if we get to it and press use before time is up". As the series' own DOWN (RSQ SlowMo, down.zs), by its rules:
	//   A MONSTER MUST BE TO BLAME. Only a monster's hit hurts him. You, a barrel you set off, a crusher, a floor of slime:
	//     nothing. A hit that would kill him holds him at one point of health, and he is DOWN.
	//   ONE KILL OWED. The monster that put him down is his target. Whoever kills it, he is up at once, at full health.
	//   OR YOU REACH HIM. Use on him, and he is up at once, at full health.
	//   THE CLOCK. DOWN_FOR seconds for either, shorter each time he goes down on the same map (20, 14, 8).
	// WHAT THE OWNER HAS NOT SAID is what happens when the time is up. This lane's call, easy to change: he does not die
	// (the fourth promise: he never ends your session, and a partner you can lose for good is a chore). He is out of the
	// fight for LATE_FOR seconds more, then drags himself up at a quarter of his health.
	// While he is down nothing can hurt him and monsters lose interest (he is not SHOOTABLE). RSQ SlowMo is not touched
	// and not needed: this is his own clock, in game time.

	// DOWN_FOR (a setting now: tune.zs) was 700;       // tics to save him: 20 s
	// DOWN_LESS (a setting now: tune.zs) was 210;      // less each time he goes down on the map, to a floor of DOWN_MIN
	const DOWN_MIN = 280;
	const LATE_FOR = 700;       // nobody came: this long again before he is up by himself
	const HEALTH_FULL = 100;

	int DownClock() { return max(DOWN_FOR - DOWN_LESS * max(downs - 1, 0), DOWN_MIN); }

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (isDown || damage <= 0 || (InHall() && !DuelLive())) return 0;        // (nothing in the training hall hurts him: hall.zs)
		if (RSQCO_Sides.Foe(source, self)) return DuelHimHurt(inflictor, damage, source);      // (duel.zs)
		if (source == null || !source.bIsMonster || source.bFriendly || source.player != null) return 0;
		if (!hunting) DuelOver("a monster has hurt him");
		damage = ClawMet(inflictor, source, damage, mod);       // his arm was up for this one (moves2.zs)
		if (damage <= 0) return 0;
		damage = LevelGuard(source, damage);                    // (Gun Bonsai's Shield on his fists: levels.zs)
		hurtTic = level.maptime;
		KxHit(source);                                          // (where did that come from? sharp.zs)
		if (heOn || SqOnMan()) damage = max(1, (damage + 1) / 2);            // getting you up, or another of them, he takes half (rescue.zs, squad.zs)
		if (body != null) body.Flinch(AngleTo(inflictor != null ? inflictor : source), damage);       // he is knocked from it
		TsHurt(damage);                                          // (the engine keeps where: tacsquad.zs)
		if (damage >= health) { GoDown(source); return 0; }
		health -= damage;
		HitHard(AngleTo(inflictor != null ? inflictor : source), damage);      // a heavy one turns him and knocks him along (moves2.zs)
		return damage;
	}

	void GoDown(Actor by)
	{
		SvStop();
		DuelOver("a monster has put him down");
		isDown = true;
		heOn = false;                   // (he was getting you up: rescue.zs)
		downedBy = by;
		downDuel = false;
		downTic = level.maptime;
		downLate = false;
		downs++; nDown++;
		health = 1;
		bShootable = false;
		foe = null; hadFoe = false;
		sent = false;
		MwDrop();                       // (mapway.zs)
		TsDrop("he is down"); TsFree(); // (his spot is somebody else's now: tacsquad.zs)
		vel = (0, 0, 0);
		A_StartSound("*death", CHAN_VOICE);
		Say(String.Format("DOWN by %s, %d s to save him", by != null ? by.GetClassName() : 'None', DownClock() / 35));
		PulseAsk(PULSE_DOWN);           // you feel it in both controllers (pulse.zs)
		GadgetDown();                   // a holo decoy, so that they leave him (gadget.zs)
	}

	void GetUp(String why, int hp)
	{
		isDown = false;
		stDown = false;
		downDuel = false;
		downedBy = null;
		health = hp;
		bShootable = true;
		nUp++;
		ackTics = 30; refused = false;
		A_StartSound("*land", CHAN_VOICE);
		// as Settle, but his place on your trail is kept: that is the way back to you
		stalls = 0; bump = 0; forceTrail = 0; farTics = 0; badTics = 0; waitTics = 0;
		markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
		lastPos = pos;
		holding = false;
		if (body != null) body.DoMove("rise", body.chestYaw, 1.5);                         // off his knee, as a man gets up
		Say(String.Format("UP: %s, health %d", why, hp));
	}

	// one tic of being down. true while he still is
	const CRAWL = 0.6;          // units a tic: a metre in about a second and a half
	const CRAWL_FROM = 640.0;   // he tries from this far
	const CRAWL_TO = 56.0;      // and stops this near
	const REACH_OUT = 200.0;    // his hand is out to you inside this
	bool Downed()
	{
		if (!isDown) return false;
		vel.xy = (0, 0);
		// HE DOES NOT JUST KNEEL THERE (work order C5). While you are in sight and not yet beside him he drags himself your
		// way, slowly, so going to him is a shorter trip; inside REACH_OUT his free hand is held out to you (body.zs reach).
		// CRAWL AND THE DISTANCES ARE THIS LANE'S.
		if (leader != null && leader.health > 0)
		{
			Vector2 toYou = leader.pos.xy - pos.xy;
			double gapNow = toYou.Length();
			if (gapNow > CRAWL_TO && gapNow < CRAWL_FROM && OnFloor() && CheckSight(leader))
			{
				Vector2 u = toYou / gapNow;
				if (Walkable(pos, (pos.xy + u * 24.0, pos.z))) vel.xy = u * CRAWL;
			}
		}
		if (stDown) downTic = level.maptime;                    // (stage.zs: no clock)
		if (stDown && HallHolds()) { GetUp("you left his room", HEALTH_FULL); return false; }
		int since = level.maptime - downTic;
		if (!downDuel && (downedBy == null || downedBy.health <= 0))      // (put down by you in a duel: nothing is owed for him)
		{
			// (a dead thing's target is what killed it: p_interaction.cpp 412. trust.zs)
			if (downedBy != null && leader != null && downedBy.target == leader) Trusted(TR_KILLED, "you killed what put him down");
			GetUp("his target is dead", HEALTH_FULL);
			UpBlast();                          // (owedmark.zs)
			return false;
		}
		if (!downLate && since >= DownClock()) { downLate = true; if (!downDuel) Trusted(-TR_LEFT, "he was down and nobody came in time"); Say("DOWN: nobody came in time"); }
		if (downLate && since >= DownClock() + LATE_FOR) { GetUp("by himself", HEALTH_FULL / 4); return false; }
		wantGesture = 5;
		if (leader != null) wantLook = leader.pos + (0, 0, leader.height * 0.5);
		DownedFight();                  // you are DOWN too: he shoots from his knee (rescue.zs)
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (walkingNow) SetStateLabel("Spawn");
		lastPos = pos;
		return true;
	}

	override void Tick()
	{
		if (hand == null || !hand.Debug()) { Tick1(); return; }
		let hd = hand;                                          // (his own time, for the log: handler.zs)
		CkBegin();                                              // (...and by part: tune.zs)
		double t0 = MSTimeF();
		Tick1();
		double t = MSTimeF() - t0;
		if (hd != null) { hd.ownMs += t; hd.ownNow += t; }
		if (!bDestroyed) CkEnd();
	}
	private void Tick1()
	{
		TuneTick();             // his numbers as the menu has them (tune.zs)
		FitTick();              // what is on his gun's mounts: attach.zs
		CkTo(CK_SHOT); Laser(); CkTo(CK_SENSE);      // (first: it draws from where his muzzle was put last tic. CkTo: his time by part, tune.zs)
		if (mate == 0)          // (Rip, not one of the squad: mates.zs)
		{
		MarkThat();
		MarkOwed();             // (owedmark.zs)
		TrustTick();            // (trust.zs)
		}
		BnTick();               // (brain.zs)
		SgTick();               // (signals.zs)
		KxTick();               // (sharp.zs)
		GxTick();               // (sharpguns.zs: after KxTick, which reads how sharp he is)
		MxTick();               // (sharpmind.zs: after KxTick too, and before he thinks)
		if (mate == 0) LrTick();        // (learn.zs)
		if (mate == 0) DrTick();        // (director.zs)
		if (mate == 0) RivalTick();            // (rival.zs: what he sees and hears of you in a hunt, his aim in a duel, what he remembers)
		// (his hook first: while it has him, nothing else moves him. hook.zs)
		// (...and his hook at a monster before that: while it is out, his hook after you is not asked. hookkick.zs)
		if (!bDestroyed && !isFrozen() && (OnRest() || ((mate > 0 || !HookKickTick()) && !HookTick()))) { CkTo(CK_MOVE); Think(); Heft(); Launch(); }
		CkTo(CK_MOVE);
		Super.Tick();
		if (!bDestroyed && mate == 0) CallTick();    // (call.zs)
		if (!bDestroyed && mate == 0) PulseTick();   // (pulse.zs)
		CkTo(CK_BODY);
		if (!bDestroyed) Wear();
		if (!bDestroyed && mate == 0) LampTick();                            // his helmet lamp (lamp.zs)
	}

	// HIS WEIGHT IN HOW HE MOVES (owner 08:24; the body's side of it is in body.zs). His thinking asks for a speed and used to
	// have it in one tic, which is what something with no mass does. Now he comes up to it and off it.
	//   - The speed is on Holden's critically damped spring (RSQCO_Spring). Its half-life going up is HEFT_UP: Doom's own
	//     marine, the player, gets to half his speed in 7 tics (Doom's friction of 0.90625 a tic: from memory of Doom's source, not checked in 17.3's), so this one does too.
	//     A filmed man is far slower (Holden fitted 0.63 s to a capture of standing to running), but a man does not cover
	//     ground like a Doom marine either: he is matched to the player, who is the other marine in the room.
	//   - He brakes harder than he starts (HEFT_DOWN), or he would run past the place he is stopping at.
	//   - ONLY HIS SPEED HAS WEIGHT. The way he goes is still his thinking's, at once: a marine who swung wide at every
	//     corner of the trail would walk into its walls.
	//   - Not in the air, not in a dodge, not DOWN: those are thrown, not walked.
	// NOTHING OF HIS IS INSTANT (Stress Level Zero on Boneworks: no "infinite force"; its bodies bend their legs before they
	// leave the ground). He used to be given a jump's speed in the tic he decided to jump. Now his knees go first and he
	// leaves the floor JUMP_BEND tics later. Three tics is this lane's number: the spring that bends him (HL_SQUAT) is at its
	// lowest then, and at a run he is at most 50 units further on, inside the 96 he starts his jump ahead of your trail.
	const JUMP_BEND = 3;
	int hopAt;
	void BendToJump()
	{
		if (hopAt != 0) return;
		hopAt = level.maptime + JUMP_BEND;
		hopTic = level.maptime;
		if (body != null) body.Bend(4.5);
	}
	void Launch()
	{
		if (hopAt == 0 || level.maptime < hopAt) return;
		hopAt = 0;
		if (isDown || !OnFloor()) return;
		vel.z = JUMP_Z; hopTic = level.maptime; nHop++; Say("MOVE jump");
	}

	// MEASURED, 09:07 (rigdata abrun.sh: doom2 MAP01, the walker leading him, monsters alive, 40 s a run, FOUR runs a setting;
	// "avggap" in the STAT line is how far he is from you on the whole, map units):
	//     no weight        102  84 101  91   mean 95
	//     7 tics (player)  112 109 117  90   mean 107
	//     4 tics            87  94  88  98   mean 92
	//     2.5 tics         103  98  93  93   mean 97
	// Runs of one setting differ by 10 either way, so: the player's own 7 costs him about 12 units of keeping up, and 4 cannot
	// be told from no weight at all. 4 it is. (rsqco_heft changes it without a rebuild. "maxgap" is noise: do not judge by it.)
	const HEFT_UP = 4.0;
	const HEFT_DOWN = 2.5;
	double heftS, heftV;
	Vector2 heftDir;
	void Heft()
	{
		if (cvWeight == null) cvWeight = CVar.FindCVar("rsqco_weight");
		double ask = vel.xy.Length();
		Vector2 dir = ask > 0.01 ? vel.xy / ask : heftDir;
		bool on = (cvWeight == null || cvWeight.GetBool()) && !isDown && OnFloor() && level.maptime >= dashTic + 14;
		if (!on) { heftS = ask; heftV = 0; heftDir = dir; return; }
		if (ask > 0.01 && (dir dot heftDir) < -0.2) { heftS *= 0.25; heftV = 0; }      // the other way: he plants a foot first
		if (cvHeft == null) cvHeft = CVar.FindCVar("rsqco_heft");
		double up = cvHeft != null ? clamp(cvHeft.GetFloat(), 0.5, 20.0) : HEFT_UP;
		[heftS, heftV] = RSQCO_Spring.Toward(heftS, heftV, ask, ask > heftS ? up : min(up, HEFT_DOWN));
		if (ask < 0.01 && heftS < 0.15) { heftS = 0; heftV = 0; }
		heftS = max(heftS, 0.0);
		heftDir = dir;
		vel.xy = dir * heftS;
	}

	// WHICH BODY (Options > RSQ Companion > Body). "The Other One": whichever marine you are not wearing in RSQ Avatar, as the
	// series' beacon marine picks his; with no RSQ Avatar loaded that is Doomguy.
	int BodyWanted()
	{
		if (cvBody == null) cvBody = CVar.FindCVar("rsqco_body");
		int v = cvBody ? cvBody.GetInt() : 0;
		if (v == 3) return -1;
		if (v == 1) return 0;
		if (v == 2) return 1;
		if (leader != null && leader.player != null)
		{
			let c = CVar.GetCVar("rsqav_body", leader.player);
			if (c != null && c.GetInt() == 1) return 0;
			// RS Engine's own bodies are known by name (c_doom_marine): as Doomguy yourself, he is the other one
			if (c == null)
			{
				c = CVar.GetCVar("vr_avatar", leader.player);
				if (c != null && EhWorn()) { String b = c.GetString(); b = b.MakeLower(); if (b.IndexOf("doom") >= 0) return 0; }
			}
		}
		return 1;
	}

	// after it has moved: put the body where it stands now
	void Wear()
	{
		if (bodyAsk == 0 || level.maptime >= bodyAsk) { bodyIs = BodyWanted(); bodyAsk = level.maptime + 35; }
		if (bodyIs < 0 || RestHides())                           // (not yet on his couch: couch.zs)
		{
			if (body != null) { body.Drop(); body = null; }
			bInvisible = false;
			A_SetRenderStyle(1.0, RestHides() ? STYLE_None : STYLE_Normal);
			return;
		}
		if (body == null || body.kind != bodyIs)
		{
			if (body != null) body.Drop();
			body = RSQCO_Body.Create(bodyIs);
		}
		// HIS OWN SPRITE IS NOT DRAWN (the pieces are actors of their own), BUT HE IS NOT "INVISIBLE". Found on the rig
		// 2026-12-23 (the check, launch 2): a pinky given him as its target never took a step. The engine's A_Chase drops a
		// target that has the INVISIBLE flag ("[RH] Don't chase invisible targets", gzdoom 9afc750 src/playsim/p_enemy.cpp
		// 2408-2414), so with bInvisible set NO MONSTER COULD EVER COME FOR HIM. A render style that draws nothing does not
		// set that flag.
		bInvisible = false;
		A_SetRenderStyle(1.0, STYLE_None);
		if (cvMocap == null) cvMocap = CVar.FindCVar("rsqco_mocap");
		body.captured = cvMocap == null || cvMocap.GetBool();
		if (cvWeight == null) cvWeight = CVar.FindCVar("rsqco_weight");
		if (cvSteps == null) cvSteps = CVar.FindCVar("rsqco_steps");
		body.heavy = cvWeight == null || cvWeight.GetBool();
		body.steps = cvSteps == null || cvSteps.GetBool();
		body.stepLoud = TN_STEPS;                               // (tune.zs)
		if (cvFit == null) cvFit = CVar.FindCVar("rsqco_outfit");
		body.outfit = MateFit(cvFit ? clamp(cvFit.GetInt(), 0, RSQCO_Fit.COUNT - 1) : 0);      // (mates.zs)
		body.armed = (cvFight == null || cvFight.GetBool()) && !psOn && !svOn && !OnRest() && !Lounging() && !Saluting() && !HallNoGuns();      // (his gun is away in a duel of sabers, saberduel.zs; posing for a photo, both his arms are in it: no gun in his hands. pose.zs)
		body.reach = SqOnMan() || ((isDown || heOn) && leader != null && Distance2D(leader) < REACH_OUT && CheckSight(leader));
		body.helper = heOn || SqOnMan() || tsLowTic >= level.maptime - 1;      // (squad.zs: a man who is DOWN; tacsquad.zs: ducked, his head up)
		body.crook = Crooked();                                 // (headlock.zs)
		body.salute = Saluting();                               // (five.zs)
		body.gun = Gun();
		body.aiming = (foe != null || KxWatches()) && !SgGunDown();              // (signals.zs)
		body.aimYaw = aimYaw;
		body.aimPitch = aimPitch;
		if (SqAims()) { body.aiming = true; body.aimYaw = sqFace; body.aimPitch = 0; }       // (his gun on a door: squad.zs)
		if (testAim) { body.aiming = true; body.aimYaw = testAimYaw; body.aimPitch = 0; }     // (the test stage only)
		LxWear();                                               // (a nod, his gun up when you creep, cover beside you, a knee: sharpalive.zs)
		body.Pose(self, wantYaw, SgLook(foe != null ? foeAt + (0, 0, foe.height * 0.6) : KxWatches() ? kxAt : wantLook), SgDoing(wantGesture));      // (his head goes first: signals.zs)
		ShieldTick();           // his shield, with RSQ ShieldSaw loaded (shield.zs): after the pose, so it sits on this tic's hand
		BladePose();                                            // the saber in his left hand, or put out (blade.zs)
		if (mate == 0) RoundsPose();                                           // what is left in his gun, on it (rounds.zs)
		WhipPose();                                             // the chain in his left hand, link by link, and the crack (whip.zs)
	}

	override void OnDestroy()
	{
		TsFree();                                               // (tacsquad.zs)
		LevelEnd();                                             // (his hidden weapon objects go with him: levels.zs)
		HookEnd("he is gone");
		if (body != null) body.Drop();
		WhipEnd();                                              // (its pieces are RSQ Whip's own and do not go by themselves)
		if (thatMark != null) thatMark.Destroy();
		if (owedMark != null) owedMark.Destroy();
		RoundsEnd();                                            // (rounds.zs)
		LgOver("he is gone");
		LampEnd();                                              // (his lamp and its light: lamp.zs)
		SawEnd();                                               // (his disc in the air goes with him: sawthrow.zs)
		Super.OnDestroy();
	}

	// ------------------------------------------------------------------------------------------------ his moves
	//
	// FROM ZMOVEMENT 3.2.1 BY IVORY DUKE (the owner, 2026-12-23 07:01, with the pack: "for him"). ZMovement's moves are a
	// player's, worked by his buttons; these are the same moves and the same numbers for an actor that decides for itself.
	//   THE LEDGE GRAB (its LedgeGrabInitiator / LedgeGrab): something in his way whose top is higher than a step and no more
	//     than 1.2 of his height above his feet, with room on it: straight up the face at 8 a tic, for a second at most,
	//     then 5 forward onto it. ZMovement starts at 0.6 of his height, since its player can jump the rest; he cannot,
	//     so his starts where his step ends.
	//   THE JUMP (its jump and double jump): where your trail leaves the floor, so does he, and once more in the air (its
	//     second jump is 1.2 of the first) when your trail is still above him.
	//   THE DODGE (its Dash): a monster's missile about to reach him: sideways at one and a half times running speed with
	//     three quarters of a jump under it, to whichever side has floor.

	const JUMP_Z = 8.0;         // Doom's own jump
	const DASH_XY = 18.0;       // ZMovement: zm_dashboost 1.5 of zm_maxgroundspeed 12
	const DASH_Z = 4.1;         // ZMovement: zm_jumpheight 5.5 times zm_dashheight 0.75

	bool OnFloor() { return pos.z <= floorz + 1.0 || bOnMobj; }

	bool TryMantle(double yaw)
	{
		if (mantleTics > 0 || !OnFloor() || ceilingz <= pos.z + Height * 1.6) return false;
		Vector2 dir = (cos(yaw), sin(yaw));
		// the top of what is in his way: the floor a little past his own box, the nearest that is higher than he can step
		double top = pos.z;
		bool found = false;
		for (double f = radius + 4.0; f <= radius + 28.0; f += 8.0)
		{
			double z = FloorAt(pos.xy + dir * f);
			if (z > pos.z + MaxStepHeight) { top = z; found = true; break; }
		}
		if (!found || top > pos.z + Height * 1.2) return false;
		// is there room for him up there? (ZMovement: stand him on it and try a step forward)
		Vector3 old = pos;
		SetOrigin((pos.xy, top), false);
		bool room = CheckMove(pos.xy + dir * (radius + 6.0));
		SetOrigin(old, false);
		if (!room) return false;
		mantleTics = 35; mantleTop = top; mantleYaw = yaw;
		vel = (0, 0, JUMP_Z);
		A_StartSound("*grunt", CHAN_BODY);
		Say(String.Format("MOVE ledge grab, %.0f up", top - pos.z));
		return true;
	}

	// one tic of the ledge grab. true while it lasts
	bool Mantling()
	{
		if (shoveTics > 0)
		{
			shoveTics--;
			vel.xy = (cos(mantleYaw), sin(mantleYaw)) * 5.0;
			wantYaw = mantleYaw;
			wantGesture = 1;
			lastPos = pos;
			markTic = level.maptime; markDist = 1000000.0; stalls = 0; bump = 0;
			return true;
		}
		if (mantleTics <= 0) return false;
		mantleTics--;
		wantYaw = mantleYaw;
		wantGesture = 6;
		lastPos = pos;
		markTic = level.maptime; markDist = 1000000.0; stalls = 0; bump = 0;
		if (pos.z >= mantleTop)
		{
			mantleTics = 0;
			shoveTics = 8;
			vel = ((cos(mantleYaw), sin(mantleYaw)) * 5.0, 0);
			nMantle++;
			return true;
		}
		if (mantleTics == 0) { Say("MOVE ledge grab: he did not make the top"); return false; }
		vel = (0, 0, JUMP_Z);
		return true;
	}

	// A LIVE GRENADE OF YOURS BESIDE HIM (RSQ Grenade; series.zs): he gets clear. It cannot hurt him (nothing of yours can:
	// DamageMobj), so this is him knowing what it is. Inside DIVE_IN he dives from it; inside CLEAR he runs from it until it
	// has gone off. CLEAR is the grenade's own reach and a little: its blast is 85 over 200 units, then 75 over 255
	// (Grenade/zscript/rsqgn/thrown.zs 352, 353). THE 140 AND THE 12 A TIC ARE THIS LANE'S.
	const CLEAR = 280.0;
	const DIVE_IN = 140.0;
	int nClear, clearTic;
	bool GetClear()
	{
		if (hand == null || hand.hot.Size() == 0) return false;
		Actor worst = null;
		// (once he is clear he stays clear, a little further out than he ran to: seen on the rig, at the edge of 280 he stepped
		// back in toward his post and out again until it went off)
		bool wasClear = level.maptime <= clearTic + 10;
		double near = wasClear ? CLEAR + 48.0 : CLEAR;
		for (int k = hand.hot.Size() - 1; k >= 0; k--)
		{
			Actor g = hand.hot[k];
			if (g == null) { hand.hot.Delete(k); continue; }
			// one that is flying AWAY from him is no reason to run (seen on the rig 2026-12-23: he dived from his own
			// grenade as it left his hand, 17 units off). If it comes back, or stops near him, it counts again.
			Vector2 gone = g.pos.xy - pos.xy;
			if (g.vel.xy.Length() > 4.0 && (g.vel.x * gone.x + g.vel.y * gone.y) > 0) continue;
			double far = Distance2D(g);
			if (far < near && abs(g.pos.z - pos.z) < 128.0) { near = far; worst = g; }
		}
		if (worst == null) return false;
		if (near >= CLEAR)
		{
			// far enough: he stands and watches it
			clearTic = level.maptime;
			vel.xy = (0, 0);
			wantYaw = AngleTo(worst);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			wantLook = worst.pos;
			wantGesture = 0;
			if (InStateSequence(CurState, FindState("See"))) SetStateLabel("Spawn");
			return true;
		}
		Vector2 away = pos.xy - worst.pos.xy;
		if (away.Length() < 1.0) away = (cos(angle + 180.0), sin(angle + 180.0));
		away = away.Unit();
		// straight away from it, else as near to that as there is floor for
		static const double TURNS[] = { 0, 40, -40, 80, -80 };
		Vector2 w = (0, 0);
		bool found = false;
		for (int t = 0; t < 5 && !found; t++)
		{
			w = Actor.RotateVector(away, TURNS[t]);
			found = Walkable(pos, (pos.xy + w * 48.0, pos.z));
		}
		if (!found) return false;                                                   // nowhere to go: he stands it
		int now = level.maptime;
		if (now > clearTic + 105) { nClear++; Say(String.Format("SERIES clear of %s, %d away", worst.GetClassName(), near)); }
		clearTic = now;
		if (near < DIVE_IN && OnFloor() && now >= dashTic + 60)
		{
			vel = (w * DASH_XY, DASH_Z);
			dashTic = now;
			if (body != null) body.DoMove("roll", atan2(w.y, w.x), 1.5);
			nDash++;
			A_StartSound("*jump", CHAN_BODY);
			return true;
		}
		vel.xy = w * 12.0;
		wantYaw = atan2(w.y, w.x);
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = worst.pos;
		wantGesture = 1;
		if (!InStateSequence(CurState, FindState("See"))) SetStateLabel("See");
		return true;
	}

	// ------------------------------------------------------------------------------------------------ his guns and his kit
	// (guns.zs; owner 12:41 "a custom inventory for thewm with certain weapons", 13:15 "we need to get him an inventory too")
	//
	// WITH NO WEAPON PACK'S GUNS LOADED he has what he always had: his own shotgun, never empty.
	// WITH ONE (its lump RSQCOGUN), HE HAS A KIT, and it costs you nothing (Left 4 Dead's rule for its bots, "Trust":
	// notes/PARTNER_AI_SOURCES.md):
	//   GUNS   When you carry a gun he has one too, from then on, with the rounds that gun comes with. He takes no gun off
	//          the floor. His sidearm (the table's first short gun) is his from the start.
	//   AMMO   is real: Doom's own ammo items, in his inventory, where any mod can count them. When your count of a kind goes
	//          up (you picked some up) he is given as much. A shot takes what that gun takes. HIS SIDEARM NEVER RUNS DRY, so he
	//          is never a man with nothing in his hands.
	//   WHICH  Every second, and when the gun in his hands is dry, he takes the gun for the job (Choose).
	// "His Guns" in the menu: Yours (this), or His Shotgun Only (as it was). Test and Debug's rsqco_gun puts one gun of the
	// table in his hands whatever he has.
	RSQCO_Gun own, held;
	bool testAim; double testAimYaw;        // TEST ONLY (tools/movetest): he aims this way with nothing to aim at
	transient CVar cvGun, cvGuns;
	Array<String> owned;        // the Weapon classes he has one of
	Array<String> ammoKind;     // your ammo, as last counted: the kind...
	Array<int> ammoSeen;        // ...and how much
	int kitTic, chooseTic, nSwap;

	bool Kitted()
	{
		if (hand == null || hand.guns == null || hand.guns.guns.Size() == 0) return false;
		if (cvGuns == null) cvGuns = CVar.FindCVar("rsqco_guns");
		return cvGuns == null || cvGuns.GetInt() != 1;
	}

	transient RSQCO_Guns gfTable; Array<String> gfAsked;
	// A PACK THAT SENDS HIS SHOTS ITSELF (the word `fires` in its table, and a Service of that name): bullets that fly, wounds, whatever its own guns do. Asked "fire",
	// stringArg the gun's class, objectArg him; where from and where to it reads here. It answers how many it sent; less than one, and he shoots as Doom does
	Vector3 gfFrom; double gfYaw, gfPit; int gfSent;
	private bool GfFire(RSQCO_Gun g, Vector3 from, double yaw, double pit)
	{
		if (g.fires == "" || duelOn) return false;
		let it = ServiceIterator.Find(g.fires);
		Service sv = it.Next();
		if (sv == null) return false;
		double wide = g.pellets < 2 ? g.spread * FitBy(fitSpread) * GxTight(g) * KxSteady() : 0.0;      // (of many pellets the pack knows the spread)
		gfFrom = from;
		gfYaw = yaw + (frandom[RSQCO_Shot](-0.5, 0.5) + frandom[RSQCO_Shot](-0.5, 0.5)) * wide;
		gfPit = pit + (frandom[RSQCO_Shot](-0.5, 0.5) + frandom[RSQCO_Shot](-0.5, 0.5)) * wide;
		gfSent = sv.GetInt("fire", g.weapon, mate, 0, self, GaSign(g));      // ('alt' as the last word: the gun's second way, sharpguns.zs)
		return gfSent > 0;
	}
	bool Owns(RSQCO_Gun g)
	{
		if (g.always) return true;
		for (int i = 0; i < owned.Size(); i++) if (owned[i] ~== g.weapon) return true;
		return false;
	}

	RSQCO_Gun Sidearm()
	{
		for (int i = 0; i < hand.guns.guns.Size(); i++) { let g = hand.guns.guns[i]; if (g.shot == RSQCO_Gun.S_HITSCAN && g.muzzle < 25.0) return g; }
		return null;
	}

	// the ammo a gun takes, and how much a shot: the Weapon's own kind; a shot's worth is Doom's (the sets' guns count their
	// own magazines and take nothing a shot): 2 for a gun of 14 pellets and over, 40 for the BFG's ball, else 1
	class<Ammo> AmmoOf(RSQCO_Gun g)
	{
		class<Weapon> wc = g.weapon;
		if (!wc) return null;
		return GaAmmo(g, wc);                                   // (AmmoType1; a second way may take the Weapon's second kind: sharpguns.zs)
	}
	int UseOf(RSQCO_Gun g)
	{
		if (g.shot == RSQCO_Gun.S_MELEE) return 0;
		if (g.takes > 0) return g.takes;                        // (the table says)
		if (g.gxMade) return g.gxUse;                           // (what its class says: sharpguns.zs)
		if (g.shot == RSQCO_Gun.S_MISSILE) return g.missile ~== "BFGBall" ? 40 : 1;
		return g.pellets >= 14 ? 2 : 1;
	}
	bool Loaded(RSQCO_Gun g)
	{
		if (g == own || g.always || g == Sidearm()) return true;
		int use = UseOf(g);
		if (use == 0) return true;
		class<Ammo> at = AmmoOf(g);
		if (at == null) return g.fires != "" || g.mag > 0;      // (a pack whose guns know no Ammo: what he fires is his, he only loads)
		return CountInv(at) >= use;
	}

	// what you carry, he has one of; what you pick up, he is given as much
	void Kit()
	{
		// what you carry and no table has: he makes it out by himself, each once (not fists and blades: he has his own)
		if (gfTable != hand.guns) { gfTable = hand.guns; gfAsked.Clear(); }
		if (mate == 0) for (Inventory it = leader.Inv; it != null; it = it.Inv)
		{
			let w = Weapon(it);
			if (w == null || w.bMeleeWeapon || gfAsked.Size() >= 64) continue;
			String n = w.GetClassName();
			if (gfAsked.Find(n) < gfAsked.Size()) continue;
			gfAsked.Push(n);
			TableGun(w);
		}
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let g = hand.guns.guns[i];
			if (Owns(g)) continue;
			class<Weapon> wc = g.weapon;
			bool his = g == Sidearm() || Given(g);
			if (!his && wc != null && leader.FindInventory(wc, true) != null) his = true;
			if (!his && wc != null)
			{
				// (the gun this one stands in for, Doom's own, counts as it: a cheat or a script can hand you that one)
				class<Actor> was = Actor.GetReplacee(wc);
				class<Inventory> wi = (class<Inventory>)(was);
				if (wi != null && wi != wc && leader.FindInventory(wi) != null) his = true;
			}
			if (!his) continue;
			owned.Push(g.weapon);
			class<Ammo> at = AmmoOf(g);
			int give = wc != null ? GetDefaultByType(wc).AmmoGive1 : 0;
			if (at != null && give > 0) GiveInventory(at, give);
			Say(String.Format("KIT he has a %s too, and %d rounds with it", g.title, give));
		}
		// your ammo: a count that went up is a pickup, and he is given as much
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			class<Ammo> at = AmmoOf(hand.guns.guns[i]);
			if (at == null) continue;
			String nm = at.GetClassName() .. "";
			int k = ammoKind.Find(nm);
			int have = leader.CountInv(at);
			if (k == ammoKind.Size()) { ammoKind.Push(nm); ammoSeen.Push(have); continue; }
			if (have > ammoSeen[k])
			{
				int up = have - ammoSeen[k];
				up -= ShareBack(nm, up);                            // what he threw you is not a pickup of yours (share.zs)
				if (up > 0) { GiveInventory(at, up); Say(String.Format("KIT %d %s, as you picked up; he has %d", up, nm, CountInv(at))); }
			}
			ammoSeen[k] = have;
		}
	}

	// THE GUN FOR THE JOB. Quake 3 gives every gun a weight by the fight (notes/PARTNER_AI_SOURCES.md); these are that idea
	// with Doom's guns told apart by their own numbers, not their names. THE SCORES ARE THIS LANE'S.
	const CROWD_BURST = 4;          // so many together, and it is worth a rocket. THIS LANE'S
	double Worth(RSQCO_Gun g, double far, int hp, bool boss)
	{
		if (GaTwo(g)) return GaWorth(g, far, hp, boss);                      // (two ways to fire: the better of them. sharpguns.zs)
		if (g.shot == RSQCO_Gun.S_MELEE) return GxSaw(far);                 // the saw: only what is on him
		if (g.shot == RSQCO_Gun.S_MISSILE)
		{
			if (Bursts(g))
			{
				if (far < BlastHim(g) + 96.0) return 0;                                         // never near
				if (g.big && !duelOn && level.maptime < bigNext) return 0;                       // (it charges on his back: Shoot)
				if (g.big) return boss || hp >= 500 || bnWho.Size() >= 9 ? 95.0 : 0.0;
				if (g.missile ~== "BFGBall") return (boss || hp >= 500) ? 95.0 : 0.0;          // the big one is for the big ones
				// (a crowd is worth it as one big one is: it was small fry each by itself, and he shot ten of them one after the other)
				if (hp >= 150 || (KxOn() && GaCrowdAt(g) >= CROWD_BURST)) return 85.0;
				return hp >= 60 ? 40.0 : 5.0;
			}
			return hp >= 100 ? 75.0 : 55.0;                                                // plasma: a hard hitter at any range
		}
		if (g.pellets >= 14) return far < 256.0 ? (hp >= 60 ? 80.0 : 50.0) : far < 512.0 ? 40.0 : 10.0;       // the double: close
		if (g.pellets >= 2) return far < 400.0 ? 60.0 : far < 800.0 ? 45.0 : 20.0;         // a shotgun
		if (g.dmgHi >= 40 && g.rate <= 12) return 72.0;                                    // a rifle that fires fast and hits hard (Hideous Destructor's: a knight lay in under 3 s, a shell took 72 of its 500)
		if (g.dmgHi >= 60) return far > 400.0 ? 70.0 : 45.0;                               // one heavy round at a time: a rifle, best far off
		// (nearer than 600 a shotgun does more in a crowd: MAP11, 2026-12-28, 2.5 damage a round of the chaingun, 26 a shell, nine rounds in the time of one)
		if (g.rate <= 6) return far > 600.0 ? 65.0 : 40.0;                                 // a fast single: the chaingun, good far off
		return 15.0;                                                                        // a pistol
	}

	void Choose()
	{
		RSQCO_Gun best = null;
		double top = -1;
		double far = foe != null ? Distance3D(foe) : 300.0;
		int hp = foe != null ? foe.health : 60;
		let same = LoMatched();                                 // (the order Use This: the gun you have. loadout.zs)
		if (same != null) best = same;
		else if (ThreeGuns() && mate == 0) best = ChooseOfThree(far, hp, foe != null && foe.bBoss);      // (loadout.zs)
		else for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let g = hand.guns.guns[i];
			if (!Owns(g) || !Loaded(g)) continue;
			double w = Worth(g, far, hp, foe != null && foe.bBoss);
			if (KxNoUse(g)) w = 0;                                                         // (it would burst by you: sharp.zs)
			w += MateGun(g);
			if (g == held) w += 8.0;                                                       // he does not swap for a hair's difference
			if (w > top) { top = w; best = g; }
		}
		best = GxLast(best);                                    // (his sidearm, or with none in the table his own shotgun: sharpguns.zs)
		if (best != null && best != held)
		{
			if (held != null) { nSwap++; nextShot = max(nextShot, level.maptime + 18); }     // a swap takes half a second
			held = best;
			Say(String.Format("GUN %s (the %s is %d off with %d health)", held.title, foe != null ? foe.GetClassName() .. "" : "nothing", far, hp));
		}
	}

	// (asked some ten times a tic, and each time the settings and his ammo were gone through. The answer holds for the tic, until the gun in his hands or the
	// time of his next choice is another one, or he has fired)
	transient RSQCO_Gun cpGunIs, cpGunOf; transient int cpGunTic, cpGunAsk;
	RSQCO_Gun Gun()
	{
		if (hand == null) return Gun1();
		if (cpGunIs != null && cpGunTic == level.maptime && cpGunOf == held && cpGunAsk == chooseTic) return cpGunIs;
		cpGunIs = Gun1();
		cpGunTic = level.maptime; cpGunOf = held; cpGunAsk = chooseTic;
		return cpGunIs;
	}
	private RSQCO_Gun Gun1()
	{
		if (own == null) own = RSQCO_Guns.Built();
		if (hand == null || hand.guns == null || hand.guns.guns.Size() == 0) return own;
		if (cvGun == null) cvGun = CVar.FindCVar("rsqco_gun");
		int want = cvGun ? cvGun.GetInt() : -1;
		if (want >= 0 && want < hand.guns.guns.Size()) return hand.guns.guns[want];
		if (!Kitted()) return own;
		int now = level.maptime;
		LoLook();                                               // (you have another gun in your hand? loadout.zs)
		if (now >= kitTic) { kitTic = now + 17; Kit(); }
		if (held == null || now >= chooseTic || !Loaded(held)) { chooseTic = now + 35; Choose(); }
		return held != null ? held : own;
	}

	// a monster's missile about to reach him: out of its way
	void Dodge()
	{
		int now = level.maptime;
		if (now < dashTic + 60 || !OnFloor() || ((now + born) & 3) != 0 || HallNoStop()) return;
		// (missiles are not in the blockmap, so no blockmap scan finds them: the handler keeps the newest as they are spawned)
		if (hand == null) return;
		for (int k = hand.shots.Size() - 1; k >= 0; k--)
		{
			Actor mi = hand.shots[k];
			if (mi == null || !mi.bMissile) { hand.shots.Delete(k); continue; }
			if (mi.target == null) continue;
			if ((!mi.target.bIsMonster || mi.target.bFriendly) && !RSQCO_Sides.Foe(mi.target, self)) continue;      // (yours, in a duel)
			if (BatTakes(mi)) continue;                                                // his blade has this one (bat.zs)
			Vector3 toMe = pos + (0, 0, Height * 0.5) - mi.pos;
			double sp = mi.vel.Length(), far = toMe.Length();
			if (sp < 1.0 || far < 1.0 || far / sp > 18.0) continue;                   // not in the next half second
			if ((mi.vel dot toMe) / (sp * far) < 0.94) continue;                       // not at him
			if (!LxDives(mi, far / sp)) continue;                                      // too little warning (sharpalive.zs)
			if (duelOn && VxLeapShot(mi, far / sp)) return;                            // (against you: now and then a leap in place of the dive. sharprival.zs)
			Vector2 side = (-mi.vel.y, mi.vel.x).Unit();
			if ((now & 4) != 0) side = -side;
			if (!Walkable(pos, (pos.xy + side * 40.0, pos.z)))
			{
				side = -side;
				if (!Walkable(pos, (pos.xy + side * 40.0, pos.z))) return;             // no floor either side: he takes it
			}
			vel = (side * DASH_XY, DASH_Z);
			dashTic = now;
			if (body != null) body.DoMove("roll", atan2(vel.y, vel.x), 1.5);        // he dives and rolls the way he is thrown
			nDash++;
			A_StartSound("*jump", CHAN_BODY);
			Say(String.Format("MOVE dodge from %s", mi.GetClassName()));
			if (!duelOn) DiveSlow(mi);                                                       // from a rocket, with RSQ SlowMo: time slows for you both (slowmo.zs)
			return;
		}
	}

	// ------------------------------------------------------------------------------------------------ the fight
	//
	// HE FIGHTS BESIDE YOU, BY FOUR RULES (RSQ_EngineSurvey QZD_17.3/apply/12_COMPANION_PRIOR_ART.md, changes 2 and 3):
	//   1. YOUR TARGET FIRST. What you have just hurt, then what is coming at you, then the nearest thing that is awake.
	//      He never wakes a monster: one that has no target of its own is left alone until you start it.
	//   2. NEVER THROUGH YOU. Before every shot the line from his muzzle to the target is measured against where you stand,
	//      and a pellet that would still find you is thrown away.
	//   3. YOUR HITS, YOUR KILLS. A pellet does what one of yours does (5, 10 or 15). It cannot finish a monster you have
	//      hurt in the last five seconds, nor a boss: those are left on one point of health for you.
	//   4. NOTHING YOU DID NOT SEE. A hit on a monster you cannot see does no damage, unless that monster is coming at you.
	//   5. NOT YOUR FIGHT FOR YOU. While you have hurt nothing for five seconds he fires at well under half his rate.
	// HIS GUN IS DOOM'S SHOTGUN: seven pellets, about one shot a second. No splash, so nothing of his can reach you.
	// WHOSE KILL: with "His Kills Are Yours" on (the default) you are the source of every hit, so score, gold and the monster's
	// anger all go to you, as with the series' sentry. Off: they are his, and monsters turn on him.

	// SIGHT (a setting now: tune.zs) was 1024.0;       // he fights inside this
	// REACT (a setting now: tune.zs) was 9;            // tics from seeing a monster, when he was at ease, to his first shot at it
	const REACT_CALM = 70;      // at ease: nothing to shoot for this long (Quake 3: 2 s)
	const VIEW_PART = 0.35;     // of what is left to turn, a tic
	const VIEW_MAX = 10.0;      // degrees a tic
	int seeTic;
	const HIS_FOR = 175;        // tics a monster you hurt stays yours

	void HeHurt(Actor mo)
	{
		LrHit(mo);                                              // (learn.zs)
		lastHisHurt = level.maptime;
		for (int i = 0; i < hisMo.Size(); i++) if (hisMo[i] == mo) { hisTic[i] = level.maptime; return; }
		if (hisMo.Size() >= 12) { hisMo.Delete(0); hisTic.Delete(0); }
		hisMo.Push(mo); hisTic.Push(level.maptime);
	}

	bool HisLately(Actor mo)
	{
		for (int i = 0; i < hisMo.Size(); i++) if (hisMo[i] == mo) return level.maptime - hisTic[i] <= HIS_FOR;
		return false;
	}

	bool Hostile(Actor mo)
	{
		if (mo != null && (mo.player != null || mo is "RSQCO_Marine")) return SdHostile(mo);      // (duel.zs)
		return mo != null && mo.bIsMonster && mo.bShootable && mo.health > 0 && !mo.bFriendly && !mo.bDormant && mo.player == null && !HallSpares(mo);      // (a teacher in the training hall: hall.zs)
	}

	// (code read 2026-12-23, owner: fix it) TWO THINGS, the choice itself unchanged (the best-scored monster he can see):
	//   - it sight-checked EVERY awake monster in reach before choosing, up to 200 sight checks in one tic in a crowd. Now
	//     the monsters are listed with their scores first and sight is checked from the best score down, stopping at the
	//     first he can see: one check when the best one is in view.
	//   - its limit of 200 counted every thing in reach, gore, corpses and pickups too, so in a mess he could run out before
	//     reaching a monster. The 200 now counts monsters; the walk itself stops at 4,000 things.
	void Pick()
	{
		if (duelOn)
		{
			// it is you, while he sees you and for FORGET tics after (duel.zs)
			if (sdOf != null) SdPick();                           // (whom of them: sides.zs)
			else if (!DuelLive()) foe = null;
			else if (RvSight()) { foe = leader; foeSeen = level.maptime; foeAt = leader.pos; }
			else if (foe == null || level.maptime - foeSeen > FORGET) foe = null;
			return;
		}
		Array<Actor> cand; Array<double> candScore;
		if (foe != null && TandemHeld(foe)) foe = null;         // it is in your headlock now: yours (tandem.zs)
		Array<Actor> about;                                     // (the monsters about him, off the one list for all of them: handler.zs MobsBy)
		hand.MobsBy(self, SIGHT, about);
		int seen = 0;
		for (int n = 0; n < about.Size() && seen < 200; n++)
		{
			Actor mo = about[n];
			if (!Hostile(mo)) continue;
			seen++;
			bool his = HisLately(mo);
			if (mo.target == null && !his) continue;            // asleep: he does not start it
			double far = Distance3D(mo);
			if (far > SIGHT) continue;
			if (TandemHeld(mo)) continue;                       // in your headlock: he leaves it alone
			if (!MxMayTake(mo)) continue;                       // (he has not made it out yet: sharpmind.zs)
			if (BrainOn()) { cand.Push(mo); candScore.Push(-BnWorth(mo)); continue; }      // (brain.zs)
			cand.Push(mo); candScore.Push(far - (YouOwe(mo) ? 1000.0 : 0.0) - (his ? 500.0 : 0.0) - (mo.target == leader ? 250.0 : 0.0) - TandemFirst(mo));    // what you threw up is first
		}
		Actor best = null;
		while (cand.Size() > 0 && best == null)
		{
			int k = 0;
			for (int i = 1; i < cand.Size(); i++) if (candScore[i] < candScore[k]) k = i;
			if (CheckSight(cand[k])) best = cand[k];
			else { cand.Delete(k); candScore.Delete(k); }
		}
		if (best != null && best != foe && BrainOn() && !BnSwap(best, BnWorth(best)) && CheckSight(foe)) best = foe;      // (he does not flit)
		if (KxKeeps(best)) best = foe;                           // (he finishes what he began: sharp.zs)
		// He keeps a monster he can no longer see for FORGET tics, facing where he last saw it, and then lets it go. That is
		// Valve's number for a companion who is following (Source SDK 2013, ai_behavior_follow.cpp: enemies unseen for 5.0 s
		// are forgotten). He still never hurts what he cannot see: Fight() checks his sight before every shot.
		// (said once for each time a monster is thrown up, whether or not it was already his)
		if (best != null && TandemFirst(best) > 0) { if (best != tdLast) { tdLast = best; nTandem++; Say(String.Format("TANDEM %s is in the air by your hand: his first", best.GetClassName())); } }
		else tdLast = null;
		if (best != null) { foe = best; foeSeen = level.maptime; foeAt = best.pos; }
		else if (foe == null || !Hostile(foe) || level.maptime - foeSeen > FORGET) foe = null;
	}

	const FORGET = 175;         // tics: 5 s
	int foeSeen; Vector3 foeAt;

	// WHERE HE LOOKS WHEN NOTHING IS AFTER HIM. Until 10:55 he stared at the player without a break. Valve's companions do
	// not (Source SDK 2013, hl2/npc_playercompanion.cpp PickTacticalLookTarget and its COMPANION_MIN/MAX_LOOK_TIME; read for
	// its numbers, none of its code is here): a look lasts 1 to 3 seconds, 3 to 5 once relaxed, and up to half a second
	// more; one look in three is at the player; it takes 120 seconds without trouble to relax. The research's reason
	// (notes/MOVEMENT_REPORT.md D): up close, a steady stare is what people back away from.
	// THIS LANE'S OWN, marked: Valve's other looks go to spots a mapper marked as worth a look. Doom maps have none, so
	// his go where the player is looking (he checks what you check) or a little to either side of the way he faces.
	int lookUntil, lastFoeTic; Vector3 lookAt; bool lookYou;
	Vector3 LookNow()
	{
		int now = level.maptime;
		if (RvBlind()) return RvLook();                           // (hunting you, and he does not see you: rival.zs)
		Vector3 you = leader.pos + (0, 0, leader.height * 0.9);
		if (ackTics > 0) return you;                              // he was just spoken to: he looks at who spoke
		if (MxOnGuard()) return mxGuardAt;                        // (a way in he watches: sharpmind.zs)
		if (BrainOn()) return SgAbout(you);                       // (signals.zs)
		if (now >= lookUntil)
		{
			bool relaxed = now - lastFoeTic > 120 * 35;
			double secs = (relaxed ? frandom[rsqcolook](3.0, 5.0) : frandom[rsqcolook](1.0, 3.0)) + frandom[rsqcolook](0.0, 0.5);
			lookUntil = now + int(secs * 35.0);
			lookYou = random[rsqcolook](0, 2) == 0;
			if (random[rsqcolook](0, 1) == 0)
			{
				lookAt = you + (cos(leader.angle) * cos(leader.pitch), sin(leader.angle) * cos(leader.pitch), -sin(leader.pitch)) * 512.0;
			}
			else
			{
				double a = angle + frandom[rsqcolook](-70.0, 70.0);
				lookAt = pos + (cos(a) * 384.0, sin(a) * 384.0, 38.0 + frandom[rsqcolook](-24.0, 24.0));
			}
		}
		return lookYou ? you : lookAt;
	}

	// THAT ONE: you pointed at a monster and gave it to him (commands.zs). He goes for it first, and it is the one monster of
	// yours he may finish. THAT_FOR IS THIS LANE'S: twenty seconds.
	const THAT_FOR = 700;
	Actor thatFoe, thatMark;
	int thatUntil;
	// the diamond over it, for as long as the order stands (commands.zs RSQCO_Mark)
	void MarkThat()
	{
		if (thatFoe != null && (!Hostile(thatFoe) || level.maptime > thatUntil)) thatFoe = null;
		if (thatFoe == null) { if (thatMark != null) { thatMark.Destroy(); thatMark = null; } return; }
		Vector3 at = thatFoe.pos + (0, 0, thatFoe.height * 0.6);
		if (thatMark == null) thatMark = Spawn("RSQCO_Mark", at);
		else thatMark.SetOrigin(at, true);
	}
	void ThatOne(Actor v)
	{
		thatFoe = v;
		thatUntil = level.maptime + THAT_FOR;
		foe = v; foeSeen = level.maptime; foeAt = v.pos;
		ackTics = 30; refused = false;
		nOrder++;
		Say(String.Format("ORDER that one: %s", v.GetClassName()));
	}

	// would a shot along from -> to pass through, or close by, the player?
	bool ThroughHim(Vector3 from, Vector3 to)
	{
		Vector2 d = to.xy - from.xy;
		double len = d.Length();
		if (len < 1.0) return false;
		Vector2 u = d / len;
		Vector2 r = leader.pos.xy - from.xy;
		double along = r.x * u.x + r.y * u.y;
		if (along < 0 || along > len) return false;             // behind the muzzle, or past the target
		double off = abs(r.x * u.y - r.y * u.x);
		return off < leader.radius + 16.0;
	}

	void Fight() { int ckWas = CkTo(CK_PICK); Fight1(); CkTo(ckWas); }      // (his time by part: tune.zs)
	private void Fight1()
	{
		if (cvFight == null) cvFight = CVar.FindCVar("rsqco_fight");
		if (cvFight != null && !cvFight.GetBool()) { foe = null; hadFoe = false; return; }
		if (holdFire && !duelOn) { foe = null; hadFoe = false; return; }
		if (svOn) return;               // (his gun is away: in the air of a dodge, or while you are far off, he would have fired it, and struck with it. saberduel.zs)
		// NOT IN THE BREAK ROOM (work order D1). RSQ Arcade Systems' room has real monsters in it that are not his to shoot: the
		// arena's two fighters, who have targets and so pass his "never wake a monster" rule, the punching bag, the bar's
		// people. Its maps are named RSQAR00 to RSQAR09 (ArcadeSystems/MAPINFO.txt, read 2026-12-23). In them he carries his
		// gun and fires at nothing.
		if (level.MapName.Left(5) ~== "RSQAR" || HallNoGuns()) { foe = null; hadFoe = false; return; }
		int now = level.maptime;
		if (foe != null && !Hostile(foe)) { KxDown(foe); foe = null; }       // (sharp.zs)
		if (((now + born) & 7) == 0) Pick();
		// THAT ONE (commands.zs RSQCO_CmdThat): the monster you pointed at comes before whatever Pick chose, for as long as it
		// lives or THAT_FOR tics
		if (thatFoe != null) { if (!Hostile(thatFoe) || now > thatUntil) thatFoe = null; else foe = thatFoe; }
		if (foe == null) { hadFoe = false; KxTurn(); return; }           // (sharp.zs: his gun on a body, or on where a shot came from)
		KxGunFits();
		KxBarrelOff();
		// HE HAS TO NOTICE IT (work order B2). Quake III Arena's bots do not aim at an enemy until it has been in sight for half
		// their reaction time, nor fire until all of it (code/game/ai_dmq3.c 3304-3305, 3584-3585); and an enemy taken up while
		// already fighting counts as seen two seconds ago, so there is no wait (3039). Here: with nothing to shoot for two
		// seconds, the next monster costs him REACT tics. REACT IS THIS LANE'S (Quake 3 reads it from each bot's own file, which
		// is not in its source): a quarter of a second.
		if (!hadFoe && now - lastFoeTic > REACT_CALM) seeTic = now;
		lastFoeTic = now;
		bool seesFoe = sdOf != null ? SdEyesOn(foe) : foe == leader ? RvSight() : CheckSight(foe);      // (hunting you he must have seen you: rival.zs)
		if (seesFoe) { foeSeen = now; foeAt = foe.pos; }

		// HE AIMS FROM HIS EYE, AND THE SHOT LEAVES HIS MUZZLE. (Seen on the rig: aiming from the muzzle at an imp that stood
		// inside its length, the aim swung round and never settled, and he never fired.) Nearer than the gun is long, the
		// shot leaves his eye too.
		Vector3 eye = pos + (0, 0, LxEye());                     // (38, or lower on a knee: sharpalive.zs)
		Vector3 to = (seesFoe ? foe.pos : foeAt) + (0, 0, foe.height * 0.55);       // unseen: where he last saw it
		to = KxAim(to, eye, seesFoe);                            // (the part of it that shows, or ahead of it: sharp.zs)
		to = MxAim(to, eye, seesFoe);                            // (lost: where it will come out; a spectre: a little off it. sharpmind.zs)
		Vector3 d = to - eye;
		double yaw = atan2(d.y, d.x), pit = -atan2(d.z, d.xy.Length());
		if (duelOn) yaw += DuelMiss();                           // (duel.zs)
		else yaw += PeMiss();                                    // (people.zs)
		Vector3 from = (body != null && body.armed && body.gunUp > 0.5 && d.xy.Length() > 48.0) ? body.muzzle : eye;
		if (!hadFoe) { aimYaw = angle; aimPitch = 0; hadFoe = true; }
		if (now < seeTic + RvReact() / 2) return;                    // not yet: the gun is coming up, his aim has not begun
		// HIS AIM COMES ROUND AS A HEAD DOES, fast when far off and slowing as it arrives, never faster than VIEW_MAX. Quake 3:
		// the turn each think is what is left times the bot's view factor, capped at its view max change, which the code keeps
		// between 240 and 360 degrees a second (ai_main.c 760-800; chars.h 39-41). 10 degrees a tic is 350 a second. VIEW_PART
		// IS THIS LANE'S (the factor is in the bots' files). It was a flat 20 degrees a tic: 700 a second, a machine's.
		LxSwing(yaw, pit);                                       // (...and with weight in it, how sharp he is not being 0: sharpalive.zs)
		if (now < seeTic + RvReact()) return;                        // he has seen it; he has not yet decided to shoot

		// A MONSTER ON TOP OF HIM GETS THE GUN IN ITS FACE (work order B5), whatever the gun's own clock says
		// (with His Fists on, melee.zs calls Butt in the jab's place; with RSQ Saber loaded the blade has it)
		if (seesFoe && now >= buttTic && Distance2D(foe) < radius + foe.radius + BUTT_REACH && abs(foe.pos.z - pos.z) < height
			&& Gun().shot != RSQCO_Gun.S_MELEE && Gun().muzzle >= 25.0      // (Butt does nothing with a pistol or a saw: he shoots instead. In a duel, stood against, he did neither)
			&& abs(DeltaAngle(aimYaw, yaw)) < 40.0 && (duelOn || (!MeleeOn() && !(BladeOn() && body != null && body.captured))))
		{
			Butt(yaw);
			return;
		}
		if (now < nextShot) return;
		if (SqQuiet()) return;                                  // (on his way round their side: squad.zs)
		if (abs(DeltaAngle(aimYaw, yaw)) > 4.0 || abs(pit - aimPitch) > 4.0) return;       // not on it yet
		if (body != null && body.armed && body.gunUp < 0.85) return;                         // the gun is not at his shoulder yet
		if (!seesFoe || KxNothing()) return;                    // (sharp.zs: no part of it shows from here)
		if ((!duelOn || SdYours()) && !(isDown && heDown) && ThroughHim(from, to))      // (both DOWN: he fires over you, rescue.zs)
		{
			// rule 2: he holds his fire, and steps aside until the line is clear
			nHeld++;
			if (!staying)
			{
				Vector2 u = (to.xy - from.xy).Unit();
				Vector2 perp = (-u.y, u.x);
				Vector2 r = pos.xy - leader.pos.xy;
				double sideNow = r.x * perp.x + r.y * perp.y;
				if (flankSide == 0 || now > flankTic + 35) flankSide = sideNow > 4.0 ? 1 : sideNow < -4.0 ? -1 : ((born & 1) ? 1 : -1);
				Vector2 way = perp * flankSide;
				if (!Walkable(pos, (pos.xy + way * 40.0, pos.z)))
				{
					flankSide = -flankSide;
					way = -way;
					if (!Walkable(pos, (pos.xy + way * 40.0, pos.z))) way = (0, 0);      // no floor either side: he waits
				}
				flankDir = way;
				flankTic = now;
			}
			return;
		}
		bool over = isDown && heDown && leader.bShootable;               // (...his trace does not stop at you)
		if (over) leader.bShootable = false;
		Shoot(from, yaw, pit);
		if (over && leader != null) leader.bShootable = true;
	}

	// HE FIRES THE GUN IN HIS HANDS, BY THE GUN'S OWN NUMBERS (guns.zs): how many pellets, how wide, what each does, how often,
	// how many before he must reload and how long that takes. His rules above hold for every gun.
	//   a pellet    Doom's own spread: the sum of two halves, times the gun's number (Forge2 docs/COMPANION_GUNS.md).
	//               Damage in the gun's steps (5, 10 or 15 for Doom's).
	//   a missile   the pack's own (a rocket, a plasma ball). What it does when it lands is the missile's, so rules 3 and 4
	//               cannot be kept for it; rule 2 is kept harder: NOTHING THAT BURSTS IS FIRED WHERE THE BURST COULD REACH YOU
	//               OR HIM (BLAST: Doom's rocket hurts out to 128 units; 200 and 160 are this lane's margins).
	//   a saw       what is inside its reach in front of him is cut.
	const BLAST_YOU = 200.0;
	const BLAST_HIM = 160.0;
	int bigNext;                // when the big one is charged again
	int rounds;                 // left in the gun (a gun with no magazine: never counted)
	RSQCO_Gun roundsOf;
	int loadUntil;
	int nReload;

	bool Bursts(RSQCO_Gun g)
	{
		if (g.shot != RSQCO_Gun.S_MISSILE) return false;
		class<Actor> c = g.missile;
		if (!c) return false;
		if (g.burst >= 0) return g.burst > 0;                   // the pack's table says (guns.zs: shot missile ... burst <units>)
		// ANY PACK'S MISSILE BURSTS UNTIL IT IS KNOWN NOT TO. It used to know Doom's Rocket and BFG ball by name, so a pack with an
		// exploding missile of its own would have had it fired beside you. Nothing in script can read another class's blast.
		let d = GetDefaultByType(c);
		return !(d is 'PlasmaBall');
	}
	// how near you such a shot may land: BLAST_YOU, or further when the table says it reaches further
	double BlastYou(RSQCO_Gun g) { return max(BLAST_YOU, g.burst + 72.0); }
	double BlastHim(RSQCO_Gun g) { return max(BLAST_HIM, g.burst + 32.0); }

	void Shoot(Vector3 from, double yaw, double pit) { int ckWas = CkTo(CK_SHOT); Shoot1(from, yaw, pit); CkTo(ckWas); }      // (his time by part: tune.zs)
	private void Shoot1(Vector3 from, double yaw, double pit)
	{
		RSQCO_Gun g = Gun();
		if (!duelOn) LevelClaim(g);              // with RSQ Gun Bonsai VR: what he deals is this gun's, for its own level (levels.zs)
		int now = level.maptime;
		if (!GxSwap(g, true) && roundsOf != g)                      // (each gun keeps what was left in it: sharpguns.zs. A longer magazine: attach.zs)
		{
			roundsOf = g; rounds = g.mag + (g.mag > 0 ? fitMore : 0); loadUntil = 0;
			if (g == sqDry) { sqDry = null; if (g.mag > 0) rounds = 0; }      // (he left it empty: squad.zs)
		}
		if (now < loadUntil) return;
		if (g.mag > 0 && rounds <= 0)
		{
			if (!SqDraws(g) && !GxOther(g)) LoadNow(g);                        // (squad.zs: another is loading, he draws his sidearm)
			return;
		}
		Actor by = duelOn ? Actor(self) : HitBy();      // (in a duel his hits are his own: duel.zs)
		int hits = 0, total = 0;
		g = GaWay(g);                                           // (its second way to fire, when that fits better: sharpguns.zs)
		if (g.shot == RSQCO_Gun.S_MISSILE)
		{
			if (foe == null) return;
			if (Bursts(g) && (((!duelOn || SdYours()) && foe.Distance3D(leader) < BlastYou(g)) || Distance3D(foe) < BlastHim(g) || KxTooNear(BlastYou(g)))) { nHeld++; nextShot = now + (KxOn() ? 4 : 10); KxHeld(Distance3D(foe) < BlastHim(g)); return; }      // (another gun, at once: sharp.zs)
			class<Actor> mc = g.missile;
			bool sent = GfFire(g, from, yaw, pit);                                       // (the pack sends it itself)
			if (sent) hits = gfSent;
			for (int i = 0; i < g.missiles && !sent; i++)
			{
				Actor mi = SpawnMissileXYZ(from, foe, mc, true, by);
				KxSend(mi, from);                                                        // (ahead of it: sharp.zs)
				if (!duelOn) LevelShot(mi, g);                                           // (...and this missile's: levels.zs)
				else if (mi != null && BrainOn()) { mi.angle = yaw; mi.VelFromAngle(mi.vel.xy.Length(), yaw); }      // (his error in a duel goes for a rocket too: rival.zs)
				if (mi != null) hits++;
			}
		}
		else if (g.shot == RSQCO_Gun.S_MELEE)
		{
			double sawFar = g.reach * 41.0 / 165.0 + radius;            // centimetres to map units, at his size
			if (foe == null || Distance2D(foe) - foe.radius > sawFar) { nextShot = now + 4; return; }
			int dmg = random[RSQCO_Shot](g.dmgLo, g.dmgHi);
			if (foe != thatFoe && Spares(foe) && dmg >= foe.health && TandemFirst(foe) <= 0 && !LastStand(foe)) dmg = max(foe.health - 1, 0);      // rule 3 (but not the one you gave him, nor one you threw up for him: tandem.zs)
			if (!foe.bNoBlood) foe.SpawnBlood(foe.pos + (0, 0, foe.height * 0.5), yaw, max(dmg, 1));
			if (dmg > 0) { foe.DamageMobj(self, by, dmg, 'Melee', 0, yaw); hits++; total += dmg; if (foe.health <= 0) nKills++; }
		}
		else if (GfFire(g, from, yaw, pit)) hits = gfSent;              // (they fly: who is hit, nobody knows yet)
		else
		{
			int step = max(1, g.dmgStep);
			bool squad = hand != null && hand.mates.Size() > 0;
			if (squad) hand.PassAll(self, true);                // (through the others of a squad: mates.zs)
			for (int i = 0; i < g.pellets; i++)
			{
				double a = yaw + (frandom[RSQCO_Shot](-0.5, 0.5) + frandom[RSQCO_Shot](-0.5, 0.5)) * g.spread * FitBy(fitSpread) * GxTight(g) * KxSteady();      // (a sight, a grip: attach.zs)
				double p = pit + (frandom[RSQCO_Shot](-0.5, 0.5) + frandom[RSQCO_Shot](-0.5, 0.5)) * g.high;
				FLineTraceData tr;
				if (!LineTrace(a, 2048.0, p, TRF_ABSPOSITION, from.z, from.x, from.y, tr) || tr.HitType == TRACE_HitNone) continue;
				if (tr.HitType == TRACE_HitActor && tr.HitActor != null)
				{
					Actor v = tr.HitActor;
					if (RSQCO_Sides.Foe(self, v))
					{
						int hurt = int(step * random[RSQCO_Shot](max(1, g.dmgLo / step), max(1, g.dmgHi / step)) * FitBy(fitHurt) * TN_HURT + 0.5);
						if (!v.bNoBlood) v.SpawnBlood(tr.HitLocation, a, max(hurt, 1));
						if (hurt > 0) { v.DamageMobj(self, self, hurt, 'Hitscan', 0, a); hits++; total += hurt; }
						continue;
					}
					if (v == leader || v.player != null || v.bFriendly || !v.bShootable || HallSpares(v)) continue;      // rule 2: never him, never a friend
					int dmg = int(step * random[RSQCO_Shot](max(1, g.dmgLo / step), max(1, g.dmgHi / step)) * FitBy(fitHurt) * TN_HURT + 0.5);
					if (!leader.CheckSight(v) && v.target != leader) { dmg = 0; nBlank++; }             // rule 4
					else if (v != thatFoe && Spares(v) && dmg >= v.health && TandemFirst(v) <= 0 && !LastStand(v)) dmg = max(v.health - 1, 0); // rule 3 (but not the one you gave him, nor one you threw up for him: tandem.zs)
					if (!v.bNoBlood) v.SpawnBlood(tr.HitLocation, a, max(dmg, 1));
					if (dmg > 0)
					{
						v.DamageMobj(self, by, dmg, 'Hitscan', 0, a);
						hits++; total += dmg;
						if (v.health <= 0) nKills++;
						// now and then what he hits turns on him: that is how he comes to be hurt
						else if ((!InHall() || HallTactics()) && i == 0 && !v.bNoTargetSwitch && SqTurns(v)) v.target = self;      // (squad.zs: one in three, as ever, but for the front man)
					}
				}
				else SpawnPuff("BulletPuff", tr.HitLocation, a, a, 2);
			}
			if (squad) hand.PassAll(self, false);
		}
		if (g.sndFire != "") A_StartSound(g.sndFire, CHAN_WEAPON, 0, clamp(1.0 - fitQuiet, 0.1, 1.0));
		FitAlert();                                             // a gun is heard, unless it is quietened (attach.zs); what it wakes comes for the player, as his own would
		if (body != null) body.Fired();
		if (g.mag > 0) rounds = max(rounds - GaRounds(g), 0);   // (one; the second way may take more, or none: sharpguns.zs)
		// THE BIG ONE CHARGES ON HIS BACK, and he goes on with another gun: he had stood there loading it, a hundred tics and more without a shot (the start of 2026-12-29 03:25)
		if (g.big) { bigNext = now + max(g.reload, 350); chooseTic = now + 14; }
		if (Kitted() && g != own && g != Sidearm())
		{
			class<Ammo> at = AmmoOf(g);
			if (at != null) { TakeInventory(at, UseOf(g)); cpGunIs = null; }      // (has it still a round? Gun)
		}
		// HE DOES NOT WIN A FIGHT YOU SIT OUT (seen on the rig: the player walked a corridor without firing and he killed all six
		// zombiemen). While you have hurt nothing in the last five seconds he fires at well under half the rate (36 to 90, as it
		// was for his shotgun: two and a half times as slow).
		nextShot = now + LevelGap(GxGap(g, int(g.rate * BnSlack())));      // (LevelGap: Rapid Fire on this gun, levels.zs)
		nShots++;
		KxHitIt(foe, hits);                                     // (sharp.zs)
		if (hand != null && hand.Debug()) Say(String.Format("SHOT %s at %s hits %d damage %d left %d", g.title, foe != null ? foe.GetClassName() : 'None', hits, total, rounds));
	}

	// ------------------------------------------------------------------------------------------------ he moves in a fight
	//
	// HE DOES NOT STAND AND SHOOT (work order B1). With a monster in his sights he keeps the distance his gun wants and steps
	// from side to side, as Quake III Arena's bots do. Read in its source (id Software, GPL; numbers only, no code of it is
	// here): code/game/ai_dmq3.c BotAttackMove, 2631-2760, laid out in notes/PARTNER_AI_SOURCES.md:
	//   a distance to hold, give or take 40 (2700-2701); nearer than that he backs off, further he comes in (2743-2748)
	//   he strafes all the while; after 0.4 s a side, each think has 6.5 chances in 100 of changing sides (2716-2725)
	//   one think in ten he gives a little ground instead (2738)
	//   a step that cannot be made flips the side at once (2755)
	// Quake 3 thinks ten times a second and this runs 35: the odds are the same over a second (FM_FLIP), and "a think" is 4 tics.
	// WHAT IS THIS LANE'S: the distance for each kind of gun but the close one (Quake 3's 140 is for all its guns; a Doom
	// chaingun is not a Doom shotgun); FM_SPEED; and three rules a bot in a deathmatch does not need: he stays within a
	// straight walk of you, he does not crowd you, and HE NEVER STEPS INTO YOUR LINE OF FIRE.
	const FM_RANGE = 40.0;
	const FM_MIN = 14;          // tics a side before it may change: 0.4 s
	const FM_FLIP = 0.019;      // a tic: 1 - (1 - 0.065) ^ (10 / 35)
	const FM_BACK = 0.1;
	const FM_SPEED = 5.0;       // units a tic. His filmed sidestep is a walking step, and faster than this his feet slide (HANDOFF)
	const FM_LEASH = 320.0;     // from you: a straight walk's reach (DIRECT)
	int fmSide, fmTic, nFightMove;
	bool fmBack;

	double IdealDist(RSQCO_Gun g)
	{
		if (svOn) return SVD_WAIT;              // (a saber in his hand: saberduel.zs)
		if (g.shot == RSQCO_Gun.S_MELEE) return 0;
		if (g.shot == RSQCO_Gun.S_MISSILE) return Bursts(g) ? 420.0 : 300.0;
		if (g.pellets >= 14) return 140.0;      // the double: Quake 3's own number
		if (g.pellets >= 2) return 200.0;
		return 300.0;
	}

	// is this spot in front of your gun? (where you face, out to 512 units, your own width and a little)
	bool InYourFire(Vector2 p)
	{
		if (lsCue != "") return false;                          // (a lesson: nobody is hurt in there. lessons.zs)
		Vector2 u = (cos(leader.angle), sin(leader.angle));
		Vector2 r = p - leader.pos.xy;
		double along = r.x * u.x + r.y * u.y;
		if (along < 0 || along > 512.0) return false;
		return abs(r.x * u.y - r.y * u.x) < leader.radius + 24.0;
	}

	// sets his speed for this tic and says true, or leaves it alone and says false
	bool FightMove()
	{
		int now = level.maptime;
		if (foe == null || foeSeen != now || staying || leader == null || !OnFloor()) return false;
		double tether = Leash();                                        // (FM_LEASH, further or nearer by his trust in you: trust.zs)
		if (RvLeaving()) return false;                                  // (he is going: rival.zs)
		if (BrainOn() && !duelOn && (BnCover() || BnBand() >= 2)) tether = min(tether, WS_NEED);      // (you need him near: place.zs)
		if (Distance2D(leader) > tether) return false;                  // you have gone on: he comes after you, fight or no fight
		RSQCO_Gun g = Gun();
		Vector2 to = foe.pos.xy - pos.xy;
		double far = to.Length();
		if (far < 1.0) return false;
		Vector2 fwd = to / far;
		Vector2 side = (-fwd.y, fwd.x);
		if (fmSide == 0) { fmSide = MxOffSide(random[RSQCO_Move](0, 1) == 0 ? 1 : -1); fmTic = now; }      // (the side it is not facing: sharpmind.zs)
		if (now - fmTic > FM_MIN && frandom[RSQCO_Move](0.0, 1.0) < FM_FLIP) { fmSide = MxOffSide(-fmSide); fmTic = now; }
		if ((now & 3) == 0) fmBack = frandom[RSQCO_Move](0.0, 1.0) < BackOdds();
		if (now < kxBackTic) fmBack = true;                             // (too near for the gun he had: sharp.zs)
		if (KxRushes()) fmBack = false;
		double ideal = IdealDist(g) * Nearer() * RvNearer();
		if (KxSet(Distance2D(leader))) { vel.xy = (0, 0); return true; }      // (nothing is after him: sharp.zs)
		for (int k = 0; k < 2; k++)
		{
			Vector2 way = side * fmSide;
			if (g.shot == RSQCO_Gun.S_MELEE)
			{
				if (far <= radius + foe.radius + 8.0) return false;        // on it: he stands and cuts
				way = MxSlant(fwd, side, far, k);                           // a saw goes straight in, or slantwise (sharpmind.zs)
			}
			else if (fmBack) way -= fwd;
			else if (far > ideal + FM_RANGE) way += fwd;
			else if (far < ideal - FM_RANGE) way -= fwd;
			if (way.Length() < 0.01) return false;
			way = way.Unit();
			Vector2 p = pos.xy + way * 40.0;
			double fromYou = (p - leader.pos.xy).Length();
			if (fromYou < tether && fromYou > SPACE && (duelOn || !InYourFire(p)) && Walkable(pos, (p, pos.z)))
			{
				vel.xy = way * FM_SPEED * (KxRushes() ? 1.8 : 1.0);
				nFightMove++;
				return true;
			}
			fmSide = -fmSide; fmTic = now;                              // no step that way: the other side, at once
		}
		return false;
	}

	// ------------------------------------------------------------------------------------------------ his laser
	//
	// YOU SEE WHAT HE IS ABOUT TO SHOOT (work order C1). While his gun is up, a thin line of light runs from his muzzle along
	// his aim to the first thing it meets, with a dot there. It is drawn with the engine's plain particles
	// (Actor.A_SpawnParticle: RSQ_EngineSurvey QZD_17.3/surveys/17_PARTICLES_FX.md, row 1), one tic each, so nothing is left
	// in the map and nothing is an actor. That survey's warning is kept: every particle is a draw call of its own, so the
	// line is LASER_DOTS at most however long it is. Its colour is his own, not your LaserSight's red: LASER_COLOUR.
	// Menu: His Laser. THE NUMBERS ARE THIS LANE'S.
	const LASER_DOTS = 28;
	const LASER_REACH = 768.0;
	const LASER_COLOUR = 0x40FFC0;
	transient CVar cvLaser;
	void Laser()
	{
		if (SgBeam() || SqBeam()) return;                       // (on the floor of the way out: signals.zs; of the way round: squad.zs)
		if (body == null || !body.armed || body.gun == null || body.gunUp < 0.85 || foe == null || isDown) return;
		if (cvLaser == null) cvLaser = CVar.FindCVar("rsqco_laser");
		if (cvLaser != null && !cvLaser.GetBool()) return;
		if (body.gun.shot == RSQCO_Gun.S_MELEE) return;
		Vector3 from = body.muzzle;
		FLineTraceData tr;
		double reach = LASER_REACH;
		if (LineTrace(aimYaw, LASER_REACH, aimPitch, TRF_ABSPOSITION, from.z, from.x, from.y, tr) && tr.HitType != TRACE_HitNone) reach = tr.Distance;
		Vector3 dir = (cos(aimYaw) * cos(aimPitch), sin(aimYaw) * cos(aimPitch), -sin(aimPitch));
		int n = clamp(int(reach / 8.0), 4, LASER_DOTS);
		for (int i = 1; i <= n; i++)
		{
			Vector3 p = from + dir * (reach * i / n) - pos;
			bool last = i == n;
			A_SpawnParticle(LASER_COLOUR, SPF_FULLBRIGHT, 1, last ? 5.0 : 1.5, 0, p.x, p.y, p.z, 0, 0, 0, 0, 0, 0, last ? 1.0 : 0.7);
		}
	}

	// ------------------------------------------------------------------------------------------------ the gun as a club
	//
	// A monster that has reached him is struck with the gun, not shot at from an inch (work order B5). The blow is Doom's own
	// punch, 2 to 20 (the Fist's A_Punch: random(1, 10) times 2), and it shoves what it hits back, less the heavier it is.
	// His rules hold: your monster and a boss are left on one point of health. BUTT_REACH, BUTT_EVERY AND BUTT_SHOVE ARE THIS
	// LANE'S. Not with a pistol or a saw in his hands: the saw is already a blade, and a pistol is no club.
	const BUTT_REACH = 20.0;    // units between his edge and the monster's
	const BUTT_EVERY = 30;      // tics between blows
	const BUTT_SHOVE = 7.0;     // units a tic it is thrown back at, for a monster of Mass 100
	int buttTic, nButt;
	void Butt(double yaw)
	{
		int now = level.maptime;
		RSQCO_Gun g = Gun();
		if (g.shot == RSQCO_Gun.S_MELEE || g.muzzle < 25.0) return;
		buttTic = now + BUTT_EVERY;
		nextShot = max(nextShot, now + 10);                     // the gun has to come back to his shoulder
		if (!duelOn) LevelBare();                               // (levels.zs)
		Actor by = duelOn ? Actor(self) : HitBy();      // (in a duel his hits are his own: duel.zs)
		Actor v = foe;
		int dmg = random[RSQCO_Shot](1, 10) * 2;
		if (Spares(v) && dmg >= v.health) dmg = max(v.health - 1, 0);       // rule 3
		if (!v.bNoBlood) v.SpawnBlood(v.pos + (0, 0, v.height * 0.6), yaw, max(dmg, 1));
		if (dmg > 0) v.DamageMobj(self, by, dmg, 'Melee', 0, yaw);
		if (v != null && v.health > 0 && !v.bDontThrust)
		{
			double heavy = 100.0 / max(100.0, double(v.Mass));
			v.vel.xy += (cos(yaw), sin(yaw)) * (BUTT_SHOVE * heavy);
		}
		else if (v != null && v.health <= 0) nKills++;
		A_StartSound("skeleton/melee", CHAN_WEAPON);                // Doom II's own thump (the revenant's punch landing); silent in Doom 1
		if (body != null) body.Jab();
		nButt++;
		Say(String.Format("BUTT %s damage %d", v != null ? v.GetClassName() .. "" : "nothing", dmg));
	}

	// ------------------------------------------------------------------------------------------------ small things

	void Say(String what)
	{
		if (hand != null && hand.Debug()) Console.Printf("RSQCO %s%s tic %d at %.0f %.0f %.0f", mate > 0 ? String.Format("(mate %d) ", mate) : "", what, level.maptime, pos.x, pos.y, pos.z);
	}

	static double FloorAt(Vector2 p)
	{
		Sector s = level.PointInSector(p);
		if (s == null) return 0;
		return s.floorplane.ZatPoint(p);
	}

	// Is the floor between two points one he could walk: no rise or drop taller than a step, sampled every 24 units.
	bool Walkable(Vector3 a, Vector3 b)
	{
		Vector2 d = b.xy - a.xy;
		double len = d.Length();
		if (len < 1.0) return true;
		int n = int(len / 24.0) + 1;
		if (n > 20) return false;
		double z = a.z;
		for (int i = 1; i <= n; i++)
		{
			double zi = FloorAt(a.xy + d * (double(i) / n));
			if (abs(zi - z) > MaxStepHeight) return false;
			z = zi;
		}
		return abs(z - b.z) <= MaxStepHeight;
	}

	// ------------------------------------------------------------------------------------------------ lines

	// THE ONE PLACE A LINE IS EVER USED. Doors and lifts that repeat, and nothing else: never a line that works once,
	// never an exit, never a script. Level.ExecuteSpecial does not clear the line or flip its switch (survey 20 4.2).
	// A lock asks the ACTIVATOR's keys (rig, N7): a locked door is run in the player's name, after his own keys say yes.
	bool UseLine(Line l, bool onlyIfShut)
	{
		if (l == null || leader == null || HallShut(l)) return false;
		int fam = RSQCO_Lines.Family(l);
		if (fam != RSQCO_Lines.FAM_DOOR && fam != RSQCO_Lines.FAM_LIFT) return false;
		if (!RSQCO_Lines.Repeats(l)) return false;
		Sector sec = RSQCO_Lines.Works(l);
		if (sec != null)
		{
			if (sec.PlaneMoving(Sector.ceiling) || sec.PlaneMoving(Sector.floor)) { waitTics = 35; return true; }       // already on its way
			if (onlyIfShut)
			{
				Vector2 c = sec.centerspot;
				double f = sec.floorplane.ZatPoint(c);
				if (fam == RSQCO_Lines.FAM_DOOR && sec.ceilingplane.ZatPoint(c) - f >= Height) return false;      // open
				if (fam == RSQCO_Lines.FAM_LIFT && f - pos.z <= MaxStepHeight) return false;                    // down, or not above
			}
		}
		Actor who = self;
		int lock = RSQCO_Lines.Lock(l);
		if (lock > 0)
		{
			if (!leader.CheckKeys(lock, false, true)) return false;
			who = leader;
		}
		int r = level.ExecuteSpecial(l.special, who, l, false, l.args[0], l.args[1], l.args[2], l.args[3], l.args[4]);
		if (r != 0)
		{
			nUse++;
			waitTics = 70;
			Say(String.Format("RUNG 2 line %d special %d", l.Index(), l.special));
		}
		return r != 0;
	}

	// ------------------------------------------------------------------------------------------------ placing

	bool PlaceAt(Vector3 p)
	{
		Vector3 old = pos;
		SetOrigin(p, false);
		if (TestMobjLocation()) return true;
		SetOrigin(old, false);
		return false;
	}

	// Beside the player, behind him first. The last try is his own spot, which fits: it is his box.
	void PlaceNear(Vector3 c, double facing)
	{
		for (int ring = 0; ring < 3; ring++)
		{
			double r = 80.0 + 32.0 * ring;
			for (int k = 0; k < 12; k++)
			{
				double a = facing + 180.0 + ((k & 1) ? -1.0 : 1.0) * 30.0 * ((k + 1) / 2);
				Vector2 q = c.xy + (cos(a), sin(a)) * r;
				double z = FloorAt(q);
				if (abs(z - c.z) > MaxStepHeight) continue;
				Vector3 old = pos;
				if (!PlaceAt((q.x, q.y, z))) continue;
				if (leader == null || CheckSight(leader)) return;
				SetOrigin(old, false);
			}
		}
		SetOrigin(c, false);
	}

	// Is a place inside what he is looking at? Half of a headset's view and a little over. (His eyes; walls are CheckSight's business.)
	bool InHisView(Vector3 p)
	{
		if (leader == null) return false;
		Vector2 d = p.xy - leader.pos.xy;
		if (d.Length() < 1.0) return true;
		return abs(DeltaAngle(leader.angle, atan2(d.y, d.x))) < 65.0;
	}

	// RUNG 5. It cannot fail.
	// NOT SEEN WHERE IT CAN BE HELPED (the research's first change, 12_COMPANION_PRIOR_ART.md): PlaceNear tries behind him first, so
	// he mostly arrives out of view, and then there is no fog and no flash: he is simply there when you turn. The fog is kept as
	// an honest tell for the two cases that cannot be hidden: he vanishes while you watch him, or the only room is in front of you.
	void CatchUp(String why)
	{
		if (leader == null || HuntLost(why)) return;
		if (mwWhy == MW_HOME) MwDrop();                         // (mapway.zs)
		Vector3 old = pos;
		bool sawGo = InHisView(old) && CheckSight(leader);
		PlaceNear(leader.pos, leader.angle);
		if ((pos - old).Length() > 1.0)
		{
			if (sawGo) SpawnTeleportFog(old, true, false);
			if (InHisView(pos)) SpawnTeleportFog(pos, false, false);
			if (body != null) body.snap = true;
				heftS = 0; heftV = 0;
		}
		if (duelOn) { seeTic = level.maptime; nextShot = max(nextShot, level.maptime + 35); }      // (he does not come out of nowhere shooting)
		vel = (0, 0, 0);
		angle = AngleTo(leader);
		nCatch++;
		Say(String.Format("RUNG 5 %s%s", why, InHisView(pos) ? " (in his view)" : " (unseen)"));
		Settle();
	}

	void Settle()
	{
		if (hand != null) at = hand.Newest() + 1;
		stalls = 0; bump = 0; forceTrail = 0; farTics = 0; badTics = 0; waitTics = 0;
		markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
		lastPos = pos;
		holding = false;
	}

	// ------------------------------------------------------------------------------------------------ the tic

	void Think()
	{
		if (hand == null) hand = RSQCO_Handler(EventHandler.Find("RSQCO_Handler"));
		if (hand == null || leader == null || leader.health <= 0)
		{
			// (you are dead: DuelTick below is not reached, so the duel or the hunt ends here, or it goes on when a Score life
			// gets you up. And the next round of Against Me waits its whole rest again)
			if (hand != null && leader != null) { DuelOver("you are dead"); huNext = 0; }
			vel.xy = (0, 0);
			return;
		}
		if (!sized)
		{
			// his box and his step, whatever mod made him
			A_SetSize(leader.radius, leader.height);
			MaxStepHeight = leader.MaxStepHeight;
			sized = true;
			born = level.maptime;
			Settle();
		}

		// ---- the trail may have started over (a load) or been trimmed
		int newest = hand.Newest();
		if (seenSerial != hand.serial) { seenSerial = hand.serial; at = newest + 1; replayed = -1; }
		if (at < hand.tbase) at = hand.tbase;
		if (at > newest + 1) at = newest + 1;

		TsRise();                                               // he ducked and does no more: his whole height again (tacsquad.zs)
		HelpLook();                                             // are you DOWN? (rescue.zs)
		if (SdDowned() || Downed()) return;                      // (in a fight of sides no clock runs: sides.zs)
		LsTick();                                               // a room has asked for one of his moves (lessons.zs)
		if (StageTick()) { lastPos = pos; return; }                   // a room has him on its stage (stage.zs)
		bShootable = !InHall() || duelOn;                                 // (the handler takes it off for the length of the player's own shots)
		if (health < HEALTH_FULL && !duelOn && foe == null && level.maptime > hurtTic + 175 && (level.maptime & 3) == 0) health++;
		if (mate == 0 && RestTick()) return;                                 // sat, or out cold on a couch (couch.zs)
		if (SeatTick()) { lastPos = pos; return; }              // he is at the air hockey or the pool table (seats.zs)
		if (LoungeTick()) { lastPos = pos; return; }            // what he does with himself in the Break Room (lounge.zs)
		if (Mantling()) return;
		if (OnFloor()) airJumps = 0;
		if (sdOf != null && level.maptime >= dashTic + 12 && SdTick()) { lastPos = pos; return; }      // (a fight of sides: sides.zs)
		if (level.maptime < dashTic + 12) { Fight(); lastPos = pos; return; }      // in the air of a dodge: let it carry him
		if (mate == 0)
		{
		DuelTick();                                             // (duel.zs)
		if (HelpTick()) { lastPos = pos; return; }              // you are DOWN and he is on you (rescue.zs)
		if (HuntTick()) { if (svOn) SvStop(); lastPos = pos; return; }              // hunting you, or against you (hunt.zs)
		if (RvSaber() && SvTick()) { lastPos = pos; return; }                // a duel of sabers (saberduel.zs)
		}
		if (!duelOn && ShoulderTick()) { lastPos = pos; return; }          // your hand is on his shoulder (shoulder.zs)
		BatTick();                                              // his blade at a shot coming in, with RSQ Saber loaded (bat.zs)
		Dodge();
		if (dashTic == level.maptime) { lastPos = pos; return; }      // (seen on the rig: the tic it began, the code below stopped him dead)
		if (GetClear()) { Fight(); lastPos = pos; return; }           // a live grenade of yours beside him (the series)
		Fight();
		if (mate == 0 && SgRetreatMove(true)) { lastPos = pos; return; }           // he calls a retreat, or runs past you in one (signals.zs)
		// HIS ARM'S MOVES, one at a time (each starts only when no other is playing). The order is who asks first:
		// (none of them while you are DOWN: he is on his way to you, rescue.zs; nor in a duel, duel.zs)
		if (!heDown && !duelOn)
		{
		if (PoseTick()) { lastPos = pos; return; }                    // he is posing for you (pose.zs)
		if (mate == 0 && FiveTick()) { lastPos = pos; return; }                    // his hand up for yours, or at his brow (five.zs)
		if (mate == 0) TakesTick();                                            // a gun you hold out to him (takes.zs)
		if (IdleTick()) { lastPos = pos; return; }                    // a wave, or a wait; first, because it drops its move for a monster (idle.zs)
		if (mate == 0 && EhTakes()) { lastPos = pos; return; }                     // you hold something out to him (enginehands.zs)
		if (mate == 0 && BumpTick()) { lastPos = pos; return; }                    // his fist is out for yours (bump.zs)
		if (mate == 0) GadgetTick();                                           // his spring mine, with RSQ Gadgets loaded (gadget.zs)
		if (mate == 0) NadeTick();                                             // his grenades, with RSQ Grenade loaded (nades.zs)
		if (nadeWind > 0) { vel.xy = (0, 0); lastPos = pos; return; }      // his arm is back: he stands to throw, and nothing below moves him
		if (hlAt == null && GuardTick()) { lastPos = pos; return; }                   // a claw blocked, a heavy hit, a kick or a run of blows he is in, what is behind him (moves2.zs)
		// ...then his shield's shove, a thing thrown to you, an uppercut, his blade, his kicks and runs, his fist, his whip, his disc: in the order
		// they are worth just now (brain.zs BnMoves), or as they were written, with his brain off. In each he stands
		if (BnMoves()) { lastPos = pos; return; }
		}
		if (ackTics > 0) ackTics--;
		if (staying && !heDown && !duelOn)
		{
			// at his post, or on his way to it. Pushed off it (a lift, a crusher's floor): he steps back onto it.
			Vector2 back = post.xy - pos.xy;
			double off = back.Length();
			bool going = false;
			if (sent && mwWhy == MW_POST) going = MwPostStep();      // (by a way he knows: mapway.zs)
			else if (sent)
			{
				if (off < 16.0) { sent = false; Say("POST reached"); }
				else
				{
					going = true;
					vel.xy = back / off * min(9.0, off);
					wantYaw = atan2(back.y, back.x);
					if (level.maptime >= sentTic + 35)
					{
						// no nearer in a second: this is as far as he gets, and here he stays
						// (but first: does he know a way round? mapway.zs)
						if ((pos - sentFrom).Length() < 24.0 && MwSend(post, true, pos)) Say("POST caught on something: he looks for a way round");
						else if ((pos - sentFrom).Length() < 24.0) { post = pos; sent = false; going = false; Say("POST not reached: he stays here"); }
						sentTic = level.maptime; sentFrom = pos;
					}
				}
			}
			else if (off > 24.0 && off < 256.0) { going = true; vel.xy = back / off * min(6.0, off); }
			if (!going)
			{
				vel.xy = (0, 0);
				if (!MxGuards() && CheckSight(leader)) wantYaw = AngleTo(leader);      // (he watches the ways in: sharpmind.zs)
			}
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			wantLook = LookNow();
			wantGesture = (refused && ackTics > 0) ? 4 : going ? 1 : ackTics > 0 ? 2 : 0;      // a shake of the head; walking; a hand up: "here"
			bool walkingNow = InStateSequence(CurState, FindState("See"));
			if (going && !walkingNow) SetStateLabel("See");
			else if (!going && walkingNow) SetStateLabel("Spawn");
			lastPos = pos;
			return;
		}

		if (HallTick()) { lastPos = pos; return; }                    // the training hall: he stands aside (hall.zs)
		if (HkkDown()) { lastPos = pos; return; }                           // off the ledge his hook took him up to (hookkick.zs)
		if (!heDown && !duelOn && SqMove()) { lastPos = pos; return; }      // his part of the squad's plan (squad.zs)
		if (!heDown && !duelOn && TsMove()) { lastPos = pos; return; }      // the spot he fights from (tacsquad.zs)
		if (!heDown && !duelOn && MxCornerMove()) { lastPos = pos; return; }      // he goes and looks round a corner (sharpmind.zs)
		if (mate == 0)
		{
		if (SgRetreatMove(false)) { lastPos = pos; return; }          // a retreat: he covers you (signals.zs)
		if (RvTellTick()) { lastPos = pos; return; }                  // where one of you went DOWN once: he slows, looks, goes first (rival.zs)

		if (MapMindTick()) { lastPos = pos; return; }                 // you are lost: he shows you a door not opened, or a wall (mapmind.zs)
		}

		if (VxMove()) { lastPos = pos; return; }                      // (against you: his cover, and in the air of a jump: sharprival.zs)
		double gap = Distance2D(leader);
		double dz = leader.pos.z - pos.z;
		bool sees = RvSight();
		if (!sees && gap > maxGap) maxGap = gap;
		gapSum += gap; gapN++; if (gap > 256.0) gapFar++;       // for the log: how far behind he is on the whole, not at his worst

		// ---- somewhere it cannot be, or too far to matter
		if (!level.IsPointInLevel(pos)) { CatchUp("out of the map"); return; }
		if (!TestMobjLocation()) { if (++badTics > 17) { CatchUp("no room here"); return; } } else badTics = 0;
		if (MwHome(gap, sees)) { lastPos = pos; return; }              // by a way of his own, your trail being long (mapway.zs)
		if (!hunting && gap > 1700.0 && !MwInstead()) { CatchUp("too far"); return; }
		if (!hunting && gap > 900.0 && !sees) { if (++farTics > 105) { if (MwInstead()) farTics = 0; else { CatchUp("left behind"); return; } } } else farTics = 0;

		// ---- a straight walk to him, asked every 6 tics
		if (forceTrail > 0) forceTrail--;
		if (((level.maptime + born) % 6) == 0)
		{
			directOk = forceTrail <= 0 && sees && gap < DIRECT && Walkable(pos, leader.pos);
		}

		// ---- his crumbs: step past the ones it has reached; a jump is followed by jumping
		for (int guard = 0; guard < 6 && at <= newest; guard++)
		{
			int i = at - hand.tbase;
			Vector3 c = (hand.tx[i], hand.ty[i], hand.tz[i]);
			if (hand.tk[i] == RSQCO_Handler.CR_JUMP)
			{
				// he was carried here in one tic: a teleporter, a script. Go the same way.
				Vector3 old = pos;
				if (!PlaceAt(c)) PlaceNear(c, angle);
				SpawnTeleportFog(old, true, false);
				SpawnTeleportFog(pos, false, false);
				if (body != null) body.snap = true;
				heftS = 0; heftV = 0;
				vel = (0, 0, 0);
				nJump++;
				Say("JUMP after him");
				at++;
				markTic = level.maptime; markDist = 1000000.0; stalls = 0;
				continue;
			}
			if ((c.xy - pos.xy).Length() < REACH && abs(c.z - pos.z) < 40.0) { at++; continue; }
			break;
		}

		// ---- the goal: him, when a straight walk is open or his trail is used up; else his next crumb.
		// A straight walk leaves the crumb count alone until it ends beside him, so a walk that fails resumes where it left.
		Vector3 goal = leader.pos;
		bool onTrail = false;
		if (!directOk && at <= newest)
		{
			int i = at - hand.tbase;
			goal = (hand.tx[i], hand.ty[i], hand.tz[i]);
			onTrail = true;
			// THE JUMP: this crumb of his trail is off the floor, and so was he. On the floor: jump. In the air and it is
			// still above: once more (ZMovement's double jump).
			if (hand.tk[i] == RSQCO_Handler.CR_AIR && (goal.xy - pos.xy).Length() < 96.0)
			{
				if (OnFloor() && level.maptime > hopTic + 12) BendToJump();
				else if (!OnFloor() && airJumps == 0 && vel.z < 0 && goal.z > pos.z + 16.0) { vel.z = JUMP_Z * 1.2; airJumps = 1; nHop++; Say("MOVE second jump"); }
			}
			// he used a line about here: do what he did, if it has shut again behind him
			int li = hand.tl[i];
			if (li >= 0 && li < level.Lines.Size() && replayed != at && (goal.xy - pos.xy).Length() < 96.0)
			{
				replayed = at;
				UseLine(level.Lines[li], true);
			}
		}

		// ---- stand off: near him, in sight, about on his level
		if (heDown) holding = false;                    // you are DOWN: all the way to you
		else if (holding) { if (gap > HOLD_OUT || !sees) holding = false; }
		// (it was two stairs, 48: he stood under a ledge he can climb now and called it beside you. One step.)
		else if (gap < HOLD_IN && sees && abs(dz) <= MaxStepHeight && !HallOnward()) holding = true;
		if (holding && directOk) at = newest + 1;       // beside him with open floor between: his trail so far is behind it

		// (with nothing to fight he lets you walk up to him: at SPACE, a good metre off, he stepped back before your hand could reach his shoulder. shoulder.zs)
		bool crowd = !heDown && !HallOnward() && (gap < (ShoEase() ? SHO_IN : SPACE) || DuelApart(gap)) && abs(dz) < Height;
		if (crowd)
		{
			// in his face: step straight back from him
			Vector2 away = pos.xy - leader.pos.xy;
			if (away.Length() < 1.0) away = (cos(leader.angle + 180.0), sin(leader.angle + 180.0));
			goal = (pos.xy + away.Unit() * 64.0, pos.z);
			holding = false;
			onTrail = false;
		}

		if (heDown) goal = HelpSpot(goal, gap, sees);           // (in front of you, where you see him: rescue.zs)

		Vector2 d = goal.xy - pos.xy;
		double dist = d.Length();
		double want = 0;
		if (waitTics > 0) waitTics--;
		// On a floor that is working (a lift coming down, waiting, going up): that is not being stuck. Ride it.
		// (Seen on the rig, doom E1M3: it called the lift, stood on it through its 3 second wait, and gave up.)
		if (CurSector != null && CurSector.floordata != null && waitTics < 10) waitTics = 10;
		if (!holding && dist > 0.5)
		{
			double top = max(7.0, hand.fast * 1.15);
			if (gap > DIRECT) top = min(top * 1.4, 30.0);
			if (hunting && duelOn && !sees) top = RvGait();                 // (hunt.zs)
			// Close to the player he does not come at him fast. Valve, making Half-Life: Alyx: soldiers running at the player at
			// full speed were "simply too overwhelming in VR" (notes/MOVEMENT_REPORT.md D, which says about 3 metres).
			// 75 map units is 3 m at his size. THE 8 IS THIS LANE'S: a Doom marine's walk.
			if (gap < NEAR_SLOW) top = min(top, 8.0);
			top = LxGait(top, gap, sees);                                   // (you creep: so does he. sharpalive.zs)
			want = min(top, dist);
			if (heDown && gap < HE_BRAKE) want = min(want, max(dist * HE_EASE, 1.5));      // (he brakes, or his weight carries him past you)
			if (mate > 0 && !heDown && MateAhead()) want *= 0.4;            // (one behind another, not one inside another: mates.zs)
			Vector2 u = d / dist;
			vel.xy = u * want;
			wantYaw = atan2(u.y, u.x);
		}
		else
		{
			vel.xy = (0, 0);
			wantYaw = AngleTo(leader);
		}
		if (!heDown && flankTic == level.maptime && flankDir.Length() > 0.5)
		{
			// the player stands in his line of fire: he steps aside. This is not being stuck
			vel.xy = flankDir * 7.0;
			want = 7.0;
			markTic = level.maptime; markDist = 1000000.0; stalls = 0;
		}
		else if (!heDown && StandMove(gap, sees)) { if (wsGoes) want = vel.xy.Length(); }      // his place, with his brain on (place.zs)
		else if (!heDown && FightMove())
		{
			// a monster in his sights: he keeps his distance and sidesteps (above). This is not being stuck either
			want = vel.xy.Length();                             // (0 when he plants his feet: he is not walking, and nothing is in his way)
			markTic = level.maptime; markDist = 1000000.0; stalls = 0;
		}
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = LookNow();
		wantGesture = ackTics > 12 ? (refused ? 4 : 3) : waitTics > 0 ? 2 : (want > 1.0 ? 1 : 0);       // 3: a nod, he heard "come along"; 4: a shake, he sees no way

		// ---- the sprite body
		bool walking = InStateSequence(CurState, FindState("See"));
		if (want > 1.0 && !walking) SetStateLabel("See");
		else if (want <= 1.0 && walking) SetStateLabel("Spawn");

		// ---- the ladder. Progress is the goal getting nearer; on a straight walk he moves too, so ground covered counts.
		double moved = (pos.xy - lastPos.xy).Length();
		lastPos = pos;
		if (holding || crowd || want <= 1.0)
		{
			stalls = 0; bump = 0;
			markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
			return;
		}

		// stopped dead against something with a door's line on it: do not wait a second to try it
		if (moved < 0.5) bump++; else bump = 0;
		if (bump == 2 && dist > 1.0 && TryMantle(atan2(d.y, d.x))) return;
		if (bump == 4 && waitTics <= 0)
		{
			Line bl = MovementBlockingLine != null ? MovementBlockingLine : BlockingLine;
			if (bl != null) UseLine(bl, false);
		}

		bool ahead = at != markAt || dist < markDist - 8.0 || (!onTrail && (pos.xy - markPos.xy).Length() > 16.0);
		if (ahead)
		{
			if (at != markAt || dist < markDist - 8.0) stalls = 0;
			markTic = level.maptime; markDist = dist; markPos = pos; markAt = at;
			return;
		}
		if (level.maptime - markTic < 35) return;
		if (waitTics > 0) { markTic = level.maptime; return; }      // a door or a lift is on its way: give it its time

		markTic = level.maptime; markDist = dist; markPos = pos;
		stalls++;
		if (stalls == 1)
		{
			Line bl = MovementBlockingLine != null ? MovementBlockingLine : BlockingLine;
			if (bl != null && UseLine(bl, false)) return;                                       // rung 2
			if (!onTrail && at <= newest) { forceTrail = 175; directOk = false; nTrail++; Say("RUNG 4 back to his trail"); }
			return;
		}
		if (stalls == 2)
		{
			if (!onTrail && at <= newest && forceTrail <= 0) { forceTrail = 175; directOk = false; nTrail++; Say("RUNG 4 back to his trail"); }
			return;
		}
		if (MwInstead()) { stalls = 0; return; }                                                // (he knows another way: mapway.zs)
		CatchUp("no way through");                                                              // rung 5
	}
}
