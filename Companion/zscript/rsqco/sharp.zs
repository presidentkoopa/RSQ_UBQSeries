// RSQ Companion: HOW SHARP HE IS. The owner, 2026-12-28: "is our boi thorouhgly maxxed out". NOT RUN (notes/TO_TEST.md).
//
// Setting: How Sharp He Is (rsqco_sharp, 0 to 100, 100 as it comes), times who he is (people.zs: a rookie 40, a veteran 100). At 0 nothing here does anything.
// Thinks For Himself must be on. He stays a partner: his share of the kills, sparing what is yours, and no blast near you are as they were, and asked again for all that is new.
//
//   1 WHAT SHOWS        he aims at the part of it he can see: the middle, else the head, a side, the feet. One line looked along a tic; none clear: he does not shoot the sill
//   2 WHAT IS ON HIM    something after HIM and near comes before what is far off, unless he is covering you
//   3 AHEAD OF IT       a rocket or a plasma ball goes where it will be. Its pace is measured: a monster's steps are no velocity in Doom
//   4 THE OTHER GUN     too near for the gun in his hands, or it is good for nothing at that distance: another at once, not within a second
//   5 HIT FROM NOWHERE  he whips round to where it came from, his gun and his head, and the others with him; he shoots at nothing he can not see
//   6 IT IS DOWN        his gun stays on the body a moment; a fast gun may give it one round more (a noise and a puff: it hurts nothing and costs nothing)
//   7 HIS FEET          what he shoots at is after you, nothing is after him: he stands still and shoots a little closer. NOT while he is hit, and not instead of cover
//   8 HIS MOOD          kills make him bold, a beating careful; both wear off. Bold he goes nearer and further from you, careful he stays by you and gives ground
//   9 YOU LOAD          ONLY IN A 1 V 1 OR A HUNT: he hears a magazine or an empty click, and comes
//  10 HE HEARS          an awake one nobody sees, near: his head and gun go about where it is, a quarter of the way wrong
//  11 CORNERS           walking with you he looks into an opening as he comes by it
//  12 GRENADES          to where they will be, not where they were; after what has just gone behind something; and never up against a ceiling (nades.zs)
//  13 A BARREL          with a crowd at it, and nobody of yours in reach of it or of the next: he shoots that
// THE REST OF IT, by the same setting: his guns (sharpguns.zs), what he makes of it (sharpmind.zs), looking alive (sharpalive.zs), against you (sharprival.zs).
// WHERE FROM (ideas and numbers; no line of any is here): YaPB (Unlicense), ReGameDLL_CS (MIT), TDBots (MIT), ZetaBot (MIT); file and line in notes/BOT_MINING.md.
// WHAT IT COSTS: at most four lines looked along a tic by each man, most tics one. NUMBERS WITHOUT A NAME BESIDE THEM ARE THIS LANE'S OWN.

extend class RSQCO_Marine
{
	const KX_KEEP = 9;              // tics what he sees of it is taken for so
	const KX_LEAD = 220.0;          // no further ahead than this
	const KX_ON_HIM = 192.0;
	const KX_WATCH = 70;            // tics he watches where it came from (ReGameDLL: 53 in a fight, then on)
	const KX_HEAR = 700.0;
	const KX_LOAD = 1100.0;         // how far a magazine or an empty click is heard (ReGameDLL)
	const KX_RUSH = 70;
	const KX_BARREL = 700;          // tics between two barrels
	const KX_LONG = 768.0;          // standing still he shoots this far with a gun of one bullet or one missile
	const KX_AHEAD = 192.0;         // further ahead of you than this he does not plant his feet
	const KX_BLAST = 128.0;         // Doom's barrel; and as for his rockets, a margin beyond it (marine.zs BLAST_YOU, BLAST_HIM)

	transient CVar cvSharp;
	double kxHow;                   // 0 to 1. Read once a second
	// 1
	Actor kxOf; int kxPart, kxTry, kxTic, kxBlindN; bool kxBlind; Vector3 kxTo;
	// 3
	Actor kxPaceOf; Vector3 kxWas, kxPace; int kxPaceTic;
	// 4
	int kxGunTic, kxBackTic;
	// 5, 6, 10: a place his gun and his head are on with no foe
	Vector3 kxAt; int kxTill; bool kxGun; int kxExtra;
	// 8
	double kxBold, kxFear; int kxHurtWas, kxSeenTic;
	// 9
	int kxRush, kxRushNext; bool kxLoadWas, kxClickWas;
	// 10, 11
	int kxHearNext, kxLookNext; double kxOpen[2];
	// 13
	Actor kxBarrel; int kxBarrelNext, kxBarrelTill;
	int nKxPart, nKxLead, nKxSwap, nKxWhip, nKxBody, nKxRush, nKxHear, nKxCorner, nKxBarrel, nKxNade, nKxBlind;

	bool KxOn() { return kxHow > 0.01 && BrainOn(); }
	private bool KxOdds(double most) { return frandom[RSQCO_Move](0.0, 1.0) < most * kxHow; }
	void KxCounts()
	{
		Console.Printf("RSQCO SHARP %d%%: parts %d (nothing showed %d), led %d, guns changed at once %d, whipped round %d, bodies watched %d, rushes %d, heard %d, corners %d, barrels %d, grenades ahead %d; bold %.2f fear %.2f",
			kxHow * 100, nKxPart, nKxBlind, nKxLead, nKxSwap, nKxWhip, nKxBody, nKxRush, nKxHear, nKxCorner, nKxBarrel, nKxNade, kxBold, kxFear);
	}

	// ==== once a tic (marine.zs Tick, after the brain)
	void KxTick()
	{
		int now = level.maptime;
		if (mate == 0) LsRealTick();                            // (his training room: a lesson, or a fight? Before anything is switched off below. lessons.zs)
		if (cvSharp == null) cvSharp = CVar.FindCVar("rsqco_sharp");
		if (now % 35 == 0 || kxSeenTic == 0)
		{
			kxHow = (cvSharp != null ? clamp(cvSharp.GetInt(), 0, 100) : 100) / 100.0 * (person == PE_ROOKIE ? 0.4 : 1.0);
			kxSeenTic = max(kxSeenTic, 1);
		}
		if (!KxOn() || leader == null || isDown || HallHolds()) { kxTill = 0; kxRush = 0; kxBarrel = null; return; }
		KxPaces();
		KxMoods();
		if (duelOn) KxLoads();
		else
		{
			kxRush = 0;
			if (foe == null && kxTill < now) { KxHears(); KxCorners(); }
			if (((now + born) % 35) == 11) KxBarrels();
		}
		if (kxExtra > 0 && --kxExtra == 0) KxOneMore();
	}

	// ------------------------------------------------------------------------------------------------ 3: how fast is it going
	private void KxPaces()
	{
		if (foe == null) { kxPaceOf = null; return; }
		int now = level.maptime;
		if (foe != kxPaceOf) { kxPaceOf = foe; kxWas = foe.pos; kxPaceTic = now; kxPace = (0, 0, 0); return; }
		if (now < kxPaceTic + 5) return;
		Vector3 d = foe.pos - kxWas;
		if (d.Length() > 200.0) d = (0, 0, 0);                    // (put somewhere)
		else d /= double(now - kxPaceTic);
		kxPace = kxPace * 0.5 + d * 0.5;
		kxWas = foe.pos; kxPaceTic = now;
	}
	// where it will be in so many tics; where it is, when it could not get there or he could not hit it there
	Vector3 KxAhead(Vector3 p, double tics)
	{
		if (!KxOn() || foe == null || kxPaceOf != foe) return p;
		Vector3 by = (kxPace.x, kxPace.y, foe.bNoGravity || foe.bFloat ? kxPace.z : 0.0) * tics * kxHow;
		double len = by.Length();
		if (len < 12.0) return p;
		if (len > KX_LEAD) by *= KX_LEAD / len;
		Vector3 q = p + by;
		if (!level.IsPointInLevel(q) || !WsRay(p, q, false)) return p;
		return q;
	}

	// ------------------------------------------------------------------------------------------------ 1: what he aims at (marine.zs Fight)
	private Vector3 KxPoint(Actor mo, int part, Vector3 eye)
	{
		Vector3 c = mo.pos + (0, 0, mo.height * 0.55);
		if (part == 1) return mo.pos + (0, 0, mo.height * 0.88);
		if (part == 4) return mo.pos + (0, 0, mo.height * 0.15);
		if (part == 0) return c;
		Vector2 d = mo.pos.xy - eye.xy;
		double len = max(d.Length(), 1.0);
		double by = (part == 2 ? 1.0 : -1.0) * mo.radius * 0.7 / len;
		return (c.x - d.y * by, c.y + d.x * by, c.z);
	}
	// plain: what it would have been. A look a tic, the part that last showed first
	Vector3 KxAim(Vector3 plain, Vector3 eye, bool sees)
	{
		if (!KxOn() || duelOn || foe == null) return plain;
		int now = level.maptime;
		if (kxBarrel != null && now < kxBarrelTill) return kxBarrel.pos + (0, 0, kxBarrel.height * 0.5);
		if (!sees) { kxBlind = false; return plain; }
		if (kxOf != foe) { kxOf = foe; kxPart = 0; kxTry = 0; kxTic = 0; kxBlind = false; kxBlindN = 0; }
		if (Distance2D(foe) < 96.0) { kxBlind = false; return plain; }
		if (now >= kxTic + KX_KEEP || kxBlind)
		{
			int p = (kxPart + kxTry) % 5;
			if (WsRay(eye, KxPoint(foe, p, eye), false))
			{
				if (p != kxPart) { nKxPart++; kxPart = p; }
				kxTic = now; kxTry = 0; kxBlind = false; kxBlindN = 0;
			}
			else if (++kxTry >= 5)
			{
				kxTry = 0;
				if (!kxBlind) nKxBlind++;
				kxBlind = true; kxBlindN++;
			}
		}
		// (three rounds of it and still nothing: it may be the engine's lines that are wrong, a railing, a grate. He shoots as he always did)
		if (kxBlindN >= 3) kxBlind = false;
		Vector3 q = KxPoint(foe, kxPart, eye);
		// 3: ahead of it, with a gun whose shot takes its time
		let g = GaWay(Gun());                                   // (the way he will fire it: sharpguns.zs)
		if (g.shot == RSQCO_Gun.S_MISSILE)
		{
			class<Actor> c = g.missile;
			if (c)
			{
				double sp = GetDefaultByType(c).Speed;
				if (sp > 1.0) q = KxAhead(q, min((q - eye).Length() / sp, 45.0));
			}
		}
		kxTo = q;
		return q;
	}
	bool KxNothing() { return KxOn() && kxBlind && !duelOn && (kxBarrel == null || level.maptime >= kxBarrelTill); }
	// (marine.zs Shoot) a missile of his: to where he aims, not to where it stands
	void KxSend(Actor mi, Vector3 from)
	{
		if (mi == null || !KxOn() || duelOn || foe == null || kxOf != foe) return;
		Vector3 d = kxTo - from;
		double len = d.Length(), sp = mi.vel.Length();
		if (len < 32.0 || sp < 1.0) return;
		if ((kxTo - KxPoint(foe, kxPart, from)).Length() > 8.0) nKxLead++;
		mi.vel = d / len * sp;
		mi.angle = atan2(d.y, d.x);
		mi.pitch = -atan2(d.z, d.xy.Length());
	}
	// would it burst too near you, there where he aims?
	bool KxTooNear(double you)
	{
		if (!KxOn() || duelOn || foe == null || leader == null || kxOf != foe) return false;
		return (kxTo - leader.pos).Length() < you;
	}

	// ------------------------------------------------------------------------------------------------ 2: what is on him (brain.zs BnWorth, BnSwap)
	// WHAT HE CAN NOT HURT: a monster you do not see and that is not after you. His shots do nothing to it (marine.zs Shoot, rule 4), and he had never asked: in three
	// fights of a minute (2026-12-28 16:33) up to 323 of his pellets went into such, while others stood in the open. (Bullets that fly, a pack's own, hurt whom they hit)
	bool KxInVain(Actor mo)
	{
		return KxOn() && !duelOn && !against && leader != null && mo != null && mo.target != leader && (held == null || held.fires == "") && !BnSeesYou(mo);
	}
	double KxWorth(Actor mo)
	{
		if (KxInVain(mo)) return -60.0;
		if (!KxOn() || mo.target != self || BnCover() || abs(mo.pos.z - pos.z) > 96.0) return 0;
		double far = Distance2D(mo);
		if (far > KX_ON_HIM) return 0;
		return (far < 96.0 ? 50.0 : 35.0) * kxHow;
	}
	bool KxFirst(Actor to) { return KxWorth(to) > 0 && foe != null && Distance2D(foe) > KX_ON_HIM + 64.0; }

	// ------------------------------------------------------------------------------------------------ 4: the other gun
	// (marine.zs Shoot) held back: too near him, or too near you
	void KxHeld(bool nearHim)
	{
		if (!KxOn()) return;
		if (nearHim) kxBackTic = level.maptime + 18;
		KxOther();
	}
	private void KxOther()
	{
		int now = level.maptime;
		if (now < kxGunTic + 18) return;
		kxGunTic = now;
		let was = held;
		Choose();
		chooseTic = now + 35;
		if (held != was) nKxSwap++;
	}
	// (marine.zs Fight) is the gun in his hands any good at this?
	void KxGunFits()
	{
		if (!KxOn() || duelOn || foe == null || held == null || !Kitted() || ((level.maptime + born) % 9) != 4) return;
		if (Worth(held, Distance3D(foe), foe.health, foe.bBoss) <= 10.0 && held != Sidearm()) KxOther();
	}
	// (marine.zs Choose) a bursting gun is worth nothing at what stands by you
	bool KxNoUse(RSQCO_Gun g) { return KxOn() && !duelOn && foe != null && leader != null && Bursts(g) && foe.Distance3D(leader) < BlastYou(g); }

	// ------------------------------------------------------------------------------------------------ 5: from nowhere (marine.zs DamageMobj)
	void KxHit(Actor by)
	{
		if (!KxOn() || duelOn || body == null || thatFoe != null || by == null || by == foe || !Hostile(by)) return;
		int now = level.maptime;
		if (foe != null && foeSeen >= now - 9) return;              // (he has one in his sights: that is what 2 is for)
		if (CheckSight(by))
		{
			foe = by; foeSeen = now; foeAt = by.pos;
			aimYaw = angle; aimPitch = 0; hadFoe = true;
			seeTic = now;
		}
		else KxWatch(by.pos + (0, 0, by.height * 0.6), KX_WATCH, true);
		SgNotice(null, by.pos + (0, 0, by.height * 0.6));
		nKxWhip++;
		// the others too: his place is theirs to look at
		if (hand == null) return;
		for (int i = -1; i < hand.mates.Size(); i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o != null && o != self && o.foe == null && !o.isDown && o.KxOn() && o.Distance2D(self) < 768.0) o.KxWatch(by.pos + (0, 0, by.height * 0.6), KX_WATCH, true);
		}
	}
	void KxWatch(Vector3 p, int tics, bool gun)
	{
		kxAt = p; kxTill = level.maptime + tics; kxGun = gun;
		aimYaw = angle; aimPitch = 0;
	}
	// (marine.zs Fight, with nothing to shoot at) his gun comes round to it, at the pace of his aim
	bool KxWatches() { return kxTill > level.maptime && kxGun && foe == null && !isDown; }
	void KxTurn()
	{
		if (!KxWatches()) return;
		Vector3 d = kxAt - (pos + (0, 0, 38.0));
		aimYaw += clamp(DeltaAngle(aimYaw, atan2(d.y, d.x)) * VIEW_PART, -VIEW_MAX * 1.5, VIEW_MAX * 1.5);
		aimPitch += clamp((-atan2(d.z, d.xy.Length()) - aimPitch) * VIEW_PART, -VIEW_MAX, VIEW_MAX);
	}

	// ------------------------------------------------------------------------------------------------ 6: it is down
	// (marine.zs Fight) what he was on is dead
	void KxDown(Actor mo)
	{
		if (!KxOn() || duelOn || mo == null || mo.health > 0) return;
		int now = level.maptime;
		if (foeSeen < now - 4 || Distance2D(mo) < 96.0) return;
		for (int i = 0; i < bnWho.Size(); i++) if (bnWho[i] != null && bnWho[i] != mo && bnSeeHim[i] != 0 && Hostile(bnWho[i])) return;      // (there are more: on to the next)
		kxAt = mo.pos + (0, 0, 14.0);
		kxTill = now + random[RSQCO_Move](14, 30); kxGun = true;
		nKxBody++;
		let g = Gun();
		if (g.shot == RSQCO_Gun.S_HITSCAN && g.pellets < 2 && g.rate <= 6 && KxOdds(0.4) && now >= loadUntil) kxExtra = g.rate + 1;
	}
	private void KxOneMore()
	{
		if (!KxWatches() || body == null || !body.armed) return;
		let g = Gun();
		Vector3 from = body.muzzle;
		if (leader != null && ThroughHim(from, kxAt)) return;
		if (g.sndFire != "") A_StartSound(g.sndFire, CHAN_WEAPON, 0, clamp(1.0 - fitQuiet, 0.1, 1.0));
		body.Fired();
		Vector3 d = kxAt - from;
		FLineTraceData tr;
		if (LineTrace(atan2(d.y, d.x), d.Length() + 64.0, -atan2(d.z, d.xy.Length()), TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr) && tr.HitType != TRACE_HitNone) SpawnPuff("BulletPuff", tr.HitLocation, 0, 0, 2);
	}

	// ------------------------------------------------------------------------------------------------ 7: his feet (place.zs WsRoam, marine.zs FightMove)
	// HE FINISHES WHAT HE BEGAN: the one his last shot hit keeps his eyes till it lies, for three seconds, unless another is on him or on you (marine.zs Pick)
	Actor kxHitOf; int kxHitTic, nKxKept;
	void KxHitIt(Actor mo, int n) { if (n > 0) { kxHitOf = mo; kxHitTic = level.maptime; } }
	bool KxKeeps(Actor best)
	{
		if (!KxOn() || duelOn || foe == null || foe != kxHitOf || best == null || best == foe || level.maptime > kxHitTic + 105 || !Hostile(foe)) return false;
		if (best is "Archvile" || best.Distance2D(self) < 160.0 || (leader != null && best.Distance2D(leader) < 160.0) || TandemFirst(best) > 0 || YouOwe(best)) return false;
		if (!CheckSight(foe) || KxInVain(foe)) return false;
		nKxKept++;
		return true;
	}
	bool KxPlants()
	{
		if (!KxOn() || duelOn || foe == null || foe.target != leader || tsOn) return false;
		int now = level.maptime;
		// (a dodge: 12 tics in the air, two to land, and he stands again where he came down. It was 35, and he walked back to where he had been)
		if (now < hurtTic + 70 || (dashTic > 0 && now < dashTic + 14) || now < kxBackTic || Distance2D(foe) < 160.0) return false;
		// (one that wants him but is behind a wall and not near is not after him yet)
		for (int i = 0; i < bnWho.Size(); i++) if (bnWho[i] != null && bnWho[i].target == self && (bnSeeHim[i] != 0 || Distance2D(bnWho[i]) < 320.0) && Hostile(bnWho[i])) return false;
		return true;
	}
	// WHERE HE STANDS SO. Three starts of the test failed on what moved him all the same: a new place chosen every half second, ground given to load, a gun put away for another
	// with a shorter reach. So one question for all of them (place.zs WsStand, marine.zs FightMove), and it lets go later than it takes hold
	Vector2 kxFeet; int kxFeetTic;  // where he stood last with his feet planted, and when
	bool KxStood() { return kxFeetTic > 0 && level.maptime <= kxFeetTic + 105 && (pos.xy - kxFeet).Length() < 24.0; }
	// may he stand here at all? gap: how far you are. Not in your face, not out of your reach, not in your line, not far ahead of you
	bool KxMay(double gap)
	{
		if (!KxPlants()) return false;
		bool was = KxStood();
		if (gap <= SPACE + (was ? 0.0 : 8.0) || gap >= Leash() - (was ? 0.0 : 16.0)) return false;
		if (gap > WS_NEED && (BnCover() || BnBand() >= 2)) return false;      // (you need him near: place.zs)
		if (wsAxSet && ((pos.xy - leader.pos.xy) dot WsWayOf(wsAx)) > KX_AHEAD + (was ? 32.0 : 0.0)) return false;
		return !InYourFire(pos.xy);
	}
	// is it as far off as his gun likes, or not much further? A saw has to go there
	bool KxFar()
	{
		let g = Gun();
		if (g == null || foe == null || g.shot == RSQCO_Gun.S_MELEE) return false;
		double far = Distance2D(foe), ideal = IdealDist(g), more = KxStood() ? 48.0 : 0.0;
		double most = g.pellets >= 2 ? ideal + 260.0 : max(ideal + 260.0, KX_LONG);
		return far > ideal * 0.5 - more && far < most + more;
	}
	bool KxSet(double gap) { return foe != null && foeSeen == level.maptime && KxMay(gap) && KxFar(); }
	// he loads, and nothing is after him: behind something when that is a step or two away (sharpguns.zs GxSeek), else where he stands. (Always true: his feet are settled)
	bool KxHides()
	{
		if (!gxHas && gxTry < GX_TRIES && wsRays == 0 && !lxKnee && !BnCover()) GxSeek(WsYaw(foeAt.xy - pos.xy));
		if (gxHas && GxGives()) return true;
		kxFeet = pos.xy; kxFeetTic = level.maptime;
		return GxGo((0, 0), 0);
	}
	// ...and the magazine is in: back to where he stood, not off to another place. True, once: that is his place now
	bool KxBackOut()
	{
		int now = level.maptime;
		if (!gxHas || now < loadUntil - 4 || now > loadUntil + 18 || kxFeetTic == 0 || now > kxFeetTic + 350 || foe == null || foeSeen == now || BnCover() || !KxPlants()) return false;
		gxHas = false;
		double back = (kxFeet - pos.xy).Length();
		if (back < 14.0 || back > 160.0 || InYourFire(kxFeet) || !WsWay(pos.xy, pos.z, kxFeet)) return false;
		wsSpot = kxFeet; wsHas = true; wsThere = false; wsBent = false; wsNone = false; wsRunning = false;
		return true;
	}
	double KxSteady() { return KxPlants() && vel.xy.Length() < 1.0 ? 1.0 - 0.15 * kxHow : 1.0; }      // (marine.zs Shoot: his spread)

	// ------------------------------------------------------------------------------------------------ 8: his mood
	private void KxMoods()
	{
		int now = level.maptime;
		if (hurtTic != kxHurtWas)
		{
			if (hurtTic > now - 3) { if (health > 60) kxBold += 0.10; else kxFear += 0.06; }      // (YaPB: 0.1; 0.03 a hit, and he is hit less often)
			kxHurtWas = hurtTic;
		}
		if (foe != null && foeSeen == now) kxSeenTic = now;
		if (now % 18 == 0)
		{
			if (now < kxSeenTic + 35) kxBold += 0.01;
			else if (now > kxSeenTic + 175) { kxBold -= 0.04; kxFear -= 0.04; }
			if (now > hurtTic + 350) kxFear -= 0.02;
		}
		kxBold = clamp(kxBold, 0.0, 1.0); kxFear = clamp(kxFear, 0.0, 1.0);
	}
	// (handler.zs WorldThingDied) one of them is dead: his, or yours beside him
	void KxDied(Actor mo)
	{
		if (!KxOn() || mo == null || !mo.bIsMonster || mo.bFriendly || Distance2D(mo) > 1024.0) return;
		kxBold += mo == foe ? 0.10 : 0.04;
		kxFear -= 0.03;
	}
	// -1 careful, 1 bold; 0 at the start
	private double KxMood()
	{
		if (!KxOn() || duelOn || against) return 0;
		return clamp(kxBold - kxFear * 1.5, -1.0, 1.0) * kxHow;
	}
	double KxLeash() { return 1.0 + 0.2 * KxMood(); }
	double KxBacks() { double m = KxMood(); return m > 0 ? 1.0 - 0.6 * m : 1.0 - 1.5 * m; }
	double KxNearer()
	{
		if (duelOn) return level.maptime < kxRush ? 0.35 : 1.0;
		return 1.0 - 0.2 * KxMood();
	}

	// ------------------------------------------------------------------------------------------------ 9: you load. Only against you
	private void KxLoads()
	{
		int now = level.maptime;
		if (!DuelLive() || leader.player == null || svOn) { kxRush = 0; kxLoadWas = false; return; }
		bool load = YouReload();
		let w = leader.player.ReadyWeapon;
		bool click = w != null && w.Ammo1 != null && w.AmmoUse1 > 0 && w.Ammo1.Amount < w.AmmoUse1 && (leader.player.cmd.buttons & BT_ATTACK) != 0;
		bool heard = (load && !kxLoadWas) || (click && !kxClickWas);
		kxLoadWas = load; kxClickWas = click;
		if (!heard || Distance2D(leader) > KX_LOAD * kxHow) return;
		if (hunting && !rvHas) { if (rvState != RVS_NONE && rvState != RVS_LEAVE && rvState != RVS_OFF && now >= rvEarNext) RvHear(KX_LOAD); return; }      // (rival.zs: a noise with a place, and he is wrong about it as about any)
		if (now < kxRushNext || health < 35 || !RvSight() || !KxOdds(0.7)) return;
		kxRush = now + RvReact() + KX_RUSH; kxRushNext = now + 280;
		nKxRush++;
		Say("DUEL you load: he comes");
	}
	bool KxRushes() { return duelOn && level.maptime < kxRush; }

	// ------------------------------------------------------------------------------------------------ 10: he hears
	private void KxHears()
	{
		int now = level.maptime;
		if (now < kxHearNext || ((now + born) % 9) != 7 || !SgFit() || RetreatOn()) return;
		Actor best = null; double near = KX_HEAR * kxHow;
		for (int i = 0; i < bnWho.Size(); i++)
		{
			Actor mo = bnWho[i];
			if (mo == null || bnSeeHim[i] != 0 || bnSeeYou[i] != 0 || !Hostile(mo)) continue;
			double far = Distance2D(mo);
			if (far < near) { near = far; best = mo; }
		}
		if (best == null) return;
		kxHearNext = now + random[RSQCO_Move](140, 280);
		double a = frandom[RSQCO_Move](0.0, 360.0), r = near * 0.25 * frandom[RSQCO_Move](0.3, 1.0);
		Vector3 p = (best.pos.x + cos(a) * r, best.pos.y + sin(a) * r, pos.z + 38.0);
		KxWatch(p, random[RSQCO_Move](24, 45), true);
		SgNotice(null, p);
		nKxHear++;
	}

	// ------------------------------------------------------------------------------------------------ 11: corners
	// an opening beside him that was a wall a moment ago
	private void KxCorners()
	{
		int now = level.maptime;
		if (((now + born) % 5) != 3) return;
		if (vel.xy.Length() < 3.0 || !SgFit() || !BnMay(BNA_IDLE)) { kxOpen[0] = 0; kxOpen[1] = 0; return; }
		double yaw = atan2(vel.y, vel.x);
		int s = ((now + born) / 5) & 1;
		FLineTraceData tr;
		LineTrace(yaw + (s == 0 ? 75.0 : -75.0), 640.0, 0, TRF_THRUACTORS, 40.0, 0, 0, tr);
		double far = tr.HitType == TRACE_HitNone ? 640.0 : tr.Distance, was = kxOpen[s];
		kxOpen[s] = far;
		if (was <= 0 || far < was + 160.0 || now < kxLookNext || !KxOdds(0.8)) return;
		kxLookNext = now + 45;
		double b = yaw + (s == 0 ? 65.0 : -65.0);
		Vector3 p = pos + (cos(b) * 256.0, sin(b) * 256.0, 38.0);
		SgNotice(null, p);
		// (after a fight, or hurt, his gun goes with his eyes)
		if (now < lastFoeTic + 350 || health < 60) KxWatch(p, 16, true);
		nKxCorner++;
	}

	// ------------------------------------------------------------------------------------------------ 12: grenades (nades.zs)
	// where they will be when it lands: his arm takes some 21 tics, and then it flies
	Vector3 KxNade(Vector3 p)
	{
		if (!KxOn() || foe == null) return p;
		Vector3 q = KxAhead(p + (0, 0, 24.0), 21.0 + (p.xy - pos.xy).Length() / NADE_SPEED);
		double z = FloorAt(q.xy);
		if (abs(z - p.z) > 48.0) return p;
		if ((q.xy - p.xy).Length() > 12.0) nKxNade++;
		return (q.xy, z);
	}
	// is there room for the lob? Up to its top, and down again
	bool KxLob(Vector3 to)
	{
		if (!KxOn()) return true;
		Vector3 from = pos + (0, 0, height * 0.75), d = to - from;
		double t = max(d.xy.Length() / NADE_SPEED, 1.0), fall = NADE_GRAV * level.gravity * 0.00125;
		double vz = d.z / t + 0.5 * fall * t;
		double up = fall > 0.0001 ? clamp(vz / fall, 0.0, t) : 0.0;
		Vector3 top = from + (d.x * up / t, d.y * up / t, vz * up - 0.5 * fall * up * up);
		return level.IsPointInLevel(top) && WsRay(from, top, false) && WsRay(top, to + (0, 0, 16.0), false);
	}
	// what he fought has gone behind something, with others about where it went. True: the place for it is kxSpot
	// (not by an out Vector3: that compiled once, and crashed the engine. rescue.zs HelpFront)
	Vector3 kxSpot;
	bool KxNadeAfter()
	{
		int gone = level.maptime - foeSeen, n = 0;
		if (!KxOn() || foe == null || kxPaceOf != foe || gone < 9 || gone > 70) return false;
		for (int i = 0; i < bnWho.Size(); i++) if (bnWho[i] != null && Hostile(bnWho[i]) && (bnWho[i].pos - foeAt).Length() < 200.0) n++;
		if (n < max(NADE_CROWD - 1, 2)) return false;
		Vector3 by = (kxPace.x, kxPace.y, 0) * 24.0;
		if (by.Length() > 96.0) by = by.Unit() * 96.0;
		Vector2 q = foeAt.xy + by.xy;
		double z = FloorAt(q);
		if (abs(z - foeAt.z) > 48.0) { q = foeAt.xy; z = foeAt.z; }
		kxSpot = (q, z);
		return true;
	}

	// ------------------------------------------------------------------------------------------------ 13: a barrel
	private bool KxSafe(Actor b)
	{
		if (leader.Distance3D(b) < KX_BLAST + 132.0 || Distance3D(b) < KX_BLAST + 72.0) return false;
		if (hand != null) for (int i = -1; i < hand.mates.Size(); i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o != null && o != self && o.Distance3D(b) < KX_BLAST + 32.0) return false;
		}
		return true;
	}
	private void KxBarrels()
	{
		int now = level.maptime;
		if (kxBarrel != null && now >= kxBarrelTill) kxBarrel = null;
		if (kxBarrel != null || foe == null || now < kxBarrelNext || holdFire || BnBand() == 0 || BnHisShare() > BN_SHARE || thatFoe != null || SqQuiet()) return;
		let g = Gun();
		if (g.shot != RSQCO_Gun.S_HITSCAN) return;
		Array<Actor> all;
		let it = BlockThingsIterator.Create(self, 800.0);
		int n = 0;
		while (it.Next() && n++ < 2000 && all.Size() < 24) if (it.thing is "ExplosiveBarrel" && it.thing.health > 0 && it.thing.bShootable) all.Push(it.thing);
		Actor best = null; int top = 1;
		for (int i = 0; i < all.Size(); i++)
		{
			Actor b = all[i];
			int worth = 0;
			for (int k = 0; k < bnWho.Size(); k++) if (bnWho[k] != null && Hostile(bnWho[k]) && !bnWho[k].bBoss && !HisLately(bnWho[k]) && bnWho[k].Distance3D(b) < 100.0 + bnWho[k].radius) worth += bnWho[k].health >= 150 ? 2 : 1;
			if (worth <= top || !KxSafe(b)) continue;
			// the next one, and the one after that: none of them by anybody
			bool safe = true;
			Array<Actor> chain; chain.Push(b);
			for (int c = 0; c < chain.Size() && safe; c++)
				for (int k = 0; k < all.Size() && safe; k++)
				{
					if (chain.Find(all[k]) != chain.Size() || all[k].Distance3D(chain[c]) > KX_BLAST + 32.0) continue;
					chain.Push(all[k]);
					safe = KxSafe(all[k]);
				}
			if (!safe || !CheckSight(b) || !leader.CheckSight(b)) continue;
			best = b; top = worth;
		}
		if (best == null) return;
		kxBarrel = best; kxBarrelTill = now + 45;
		kxBarrelNext = now + int(KX_BARREL / max(kxHow, 0.3));
		nKxBarrel++;
		Say(String.Format("SHARP a barrel with %d about it, %.0f from you", top, leader.Distance2D(best)));
	}
	// (marine.zs Fight, before each shot) still nobody by it?
	bool KxBarrelOff()
	{
		if (kxBarrel == null) return false;
		if (level.maptime >= kxBarrelTill || kxBarrel.health <= 0 || !KxSafe(kxBarrel)) { kxBarrel = null; return true; }
		return false;
	}
}
