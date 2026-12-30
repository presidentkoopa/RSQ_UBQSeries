// RSQ Companion: HIS GUNS, SHARPER. The owner, 2026-12-28: "get the coding done for these ten and whatever oither of the 40 ideas you saw that are good".
// NOT RUN (notes/TO_TEST.md).
//
// Setting: How Sharp He Is (rsqco_sharp), as all of sharp.zs. At 0 nothing here does anything: his guns load, fire and are refused as they were.
//
//   A ROUNDS       each gun keeps what was left in it. Put away and taken back it is as he left it; a magazine that was not in yet is not in.
//                  With nothing after him he fills them again, the one in his hands first
//   B NOT IN ITS FACE  dry, with one of them within GX_FACE, and another gun of his has rounds: he takes that one and loads when there is room
//   C GIVES GROUND a magazine going in, and one of them there: to a place close by that it can not see, else back and to the side.
//                  Not while he covers you, and not when the squad has him at a spot or on his way (tacsquad.zs, squad.zs: they come first)
//   D BURSTS       a fast gun: long ones near, short ones with a rest between far off, and the first rounds of a far one closer together.
//                  In an easy fight he fired slowly; now he fires bursts and rests. The rounds in a minute are the same
//   E FISTS        you have berserk, so has he: his blows do what yours do, and he goes in to one that is his to finish. A saw in his hands: he goes in too.
//                  Badly hurt he does neither. Yours, bosses, more than his share: he leaves them, as ever (Spares, BN_SHARE)
//   F ANY GUN      a gun no RSQCOGUN lump has: what script can read of its class (what it comes from or stands in for, its ammo, its flags, its slot,
//                  how long its Fire frames are) makes a plain gun of it, shown as the nearest gun he has
//   G THE SECOND WAY  a gun whose table has `alt` lines (guns.zs): he picks the way by how far off it is, how tough, how many. Whatever How Sharp He Is says: it is the gun's.
//                  A gun made out by himself (F) has one only where its class says what AltFire shoots: an AmmoUse2, of another kind than its Fire, or both barrels of a
//                  shotgun. An AltFire with no ammo of its own may be a scope, a kick or a magazine: that he leaves alone. NOT COMPILED, NOT RUN
//
// WHAT F CAN NOT KNOW: script reads neither what a weapon's Fire frames call nor what they do. So such a gun does what DOOM'S gun of its kind does, with Doom's shot, and
// it looks like another. Anything that may burst keeps GX_BURST of room more than Doom's rocket needs. A gun that takes no ammo he can count is refused
// as before, and so is a blade, unless the pack's table has one to show.
// WHERE FROM (ideas and numbers; no line of any is here): YaPB (Unlicense), ReGameDLL_CS (MIT), ZetaBot (MIT), TDBots (MIT); notes/BOT_MINING.md.
// WHAT IT COSTS: a line looked along, now and then two, in a tic while he loads, only when his place looked along none, and GX_TRIES places at most for each magazine.
// NUMBERS WITHOUT A NAME BESIDE THEM ARE THIS LANE'S OWN.

extend class RSQCO_Gun
{
	bool gxMade;                    // made here, not from a pack's table
	int gxUse;                      // what a shot of it takes, by its class
}

extend class RSQCO_Marine
{
	const GX_FACE = 160.0;
	const GX_QUICK = 21;            // tics: a magazine as quick as this is in before another gun is up
	const GX_TRIES = 14;
	const GX_NEAR = 272.0;          // (YaPB: under this no pause; from 544 on a longer one)
	const GX_FAR = 544.0;
	const GX_IN = 256.0;            // (ZetaBot: how far off its fists are worth it with berserk)
	const GX_WEAK = 30;             // (ZetaBot: under this neither fists nor saw)
	const GX_WELL = 60;
	const GX_TOUGH = 400;           // more health than this is no work for fists
	const GX_BURST = 192;           // how far a missile nobody described is taken to burst. Doom's rocket: 128

	// what kind of gun is it (GxKind)
	const GK_NO = 0;
	const GK_PISTOL = 1;
	const GK_SHOTGUN = 2;
	const GK_DOUBLE = 3;
	const GK_FAST = 4;
	const GK_ROCKET = 5;
	const GK_PLASMA = 6;
	const GK_BFG = 7;
	const GK_SAW = 8;

	// A
	Array<String> gxName; Array<int> gxLeft;
	int gxWas, gxFillNext;          // what was in it when he began to load
	// B
	RSQCO_Gun gxDrew;
	// C
	bool gxHas, gxMoved; Vector2 gxSpot; int gxTry;
	// D
	int gxShots, gxBurst, gxOwed, gxShotTic;
	// E
	bool gxZerk, gxHurt; int gxInTill, gxInNext;
	// F
	transient RSQCO_Guns gxTable;   // the table he has looked through (it is read again after a load, without the made ones)
	int nGxKept, nGxDrew, nGxBack, nGxHid, nGxCalm, nGxRest, nGxIn, nGxFist, nGxMade;

	void GxCounts()
	{
		Console.Printf("RSQCO GUNS2 put away not full %d, another gun and not a magazine %d, gave ground loading %d (behind something %d), filled in peace %d, rests between bursts %d, went in %d, berserk blows %d, guns made out %d, shots the second way %d",
			nGxKept, nGxDrew, nGxBack, nGxHid, nGxCalm, nGxRest, nGxIn, nGxFist, nGxMade, nGaShot);
	}

	// ==== once a tic (marine.zs Tick, after KxTick, which reads how sharp he is)
	void GxTick()
	{
		if (hand == null || hand.guns == null || leader == null) return;
		if (((level.maptime + born) % 17) == 3) GaKit();
		if (!KxOn()) { GxOff(); GaTable(); return; }
		int now = level.maptime;
		if (gxTable != hand.guns) GxAgain();
		GaTable();
		if ((now % 35) == 5 || now < gxInTill)
		{
			bool was = gxZerk;
			gxZerk = leader.FindInventory("PowerStrength", true) != null;
			if (gxZerk && !was && !duelOn && !against)
			{
				if (foe == null) { ackTics = 30; refused = false; }      // (a nod)
				Say("GUNS2 berserk: he has it too");
			}
			gxHurt = health < (gxHurt ? GX_WEAK + 15 : GX_WEAK);
		}
		if (isDown) { gxDrew = null; gxInTill = 0; return; }
		GxSwap(Gun(), false);
		if (gxDrew != null)
		{
			// (while it is that near he does not go back to the empty one)
			if (held == gxDrew && GxInFace()) chooseTic = max(chooseTic, now + 9);
			else if (held != gxDrew || now >= chooseTic) gxDrew = null;
		}
		if (foe == null && ((now + born) % 35) == 17) GxFills();
	}
	// at 0: everything as if this file were not there
	private void GxOff()
	{
		if (gxTable == null && gxName.Size() == 0) return;
		gxTable = null;
		gxName.Clear(); gxLeft.Clear();
		gxDrew = null; gxHas = false; gxInTill = 0; gxZerk = false; gxHurt = false; gxShots = 0; gxOwed = 0;
		if (held != null && held.gxMade) { held = null; chooseTic = 0; }
		if (mate == 0) for (int i = hand.guns.guns.Size() - 1; i >= 0; i--) if (hand.guns.guns[i].gxMade) hand.guns.guns.Delete(i);
	}

	// ------------------------------------------------------------------------------------------------ A: what is left in each
	private void GxKeep(RSQCO_Gun g, int left)
	{
		int k = gxName.Find(g.weapon);
		if (k == gxName.Size()) { gxName.Push(g.weapon); gxLeft.Push(left); }
		else gxLeft[k] = left;
		if (left < g.mag) nGxKept++;
	}
	private int GxLeftIn(RSQCO_Gun g)
	{
		if (g == roundsOf) return level.maptime < loadUntil ? gxWas : rounds;
		int k = gxName.Find(g.weapon);
		return k < gxName.Size() ? min(gxLeft[k], g.mag) : g.mag;
	}
	// another gun is in his hands: (marine.zs Shoot; fires true) false: it is done as it always was
	bool GxSwap(RSQCO_Gun g, bool fires)
	{
		if (!KxOn() || g == null) return false;
		int now = level.maptime;
		if (g != roundsOf)
		{
			bool loading = now < loadUntil;
			if (roundsOf != null && roundsOf.mag > 0) GxKeep(roundsOf, loading ? gxWas : rounds);
			if (loading)
			{
				if (body != null) body.loadTics = 0;
				if (nextShot <= loadUntil) nextShot = now + 18;      // (a swap's time, and not the rest of that magazine's)
			}
			int full = g.mag > 0 ? g.mag + fitMore : 0;
			int k = gxName.Find(g.weapon);
			roundsOf = g; loadUntil = 0;
			rounds = k < gxName.Size() ? min(gxLeft[k], full) : full;
		}
		if (fires && g == sqDry) sqDry = null;                  // (squad.zs: its turn has come. It is as empty as he left it)
		return true;
	}
	// (squad.zs LoadNow) he begins to load
	void GxLoads()
	{
		gxWas = rounds;
		gxHas = false; gxMoved = false; gxTry = 0;
	}
	// nobody about: a magazine for the one in his hands, then the others one by one
	private void GxFills()
	{
		int now = level.maptime;
		if (now < lastFoeTic + 105 || now < gxFillNext || now < loadUntil || !SgFit() || InHall() || HallNoGuns() || lsCue != "" || !BnMay(BNA_IDLE)) return;
		if (body == null || !body.armed || body.shotOn || body.loadTics > 0 || !OnFloor()) return;
		let p = SqPlan();
		if (p != null && p.Loading(self) != null) return;       // (one at a time)
		let g = Gun();
		if (g == null) return;
		if (g.mag > 0 && roundsOf == g && rounds * 4 < (g.mag + fitMore) * 3)
		{
			LoadNow(g);
			gxFillNext = loadUntil + 35;
			nGxCalm++;
			return;
		}
		for (int i = 0; i < gxName.Size(); i++)
		{
			let o = hand.guns.Find(gxName[i]);
			if (o == null || o == g || gxLeft[i] >= o.mag) continue;
			gxLeft[i] = 999;                                    // (full, whatever is on its mounts by then)
			gxFillNext = now + o.reload + 35;
			nGxCalm++;
			return;
		}
	}

	// ------------------------------------------------------------------------------------------------ B: not in its face
	private bool GxInFace()
	{
		if (foe != null && Distance2D(foe) < GX_FACE && abs(foe.pos.z - pos.z) < 96.0) return true;
		for (int i = 0; i < bnWho.Size(); i++)
		{
			Actor mo = bnWho[i];
			if (mo != null && bnSeeHim[i] != 0 && Hostile(mo) && Distance2D(mo) < GX_FACE && abs(mo.pos.z - pos.z) < 96.0) return true;
		}
		return false;
	}
	// (marine.zs Shoot) dry. True: he has taken another gun and does not load now
	bool GxOther(RSQCO_Gun g)
	{
		if (!KxOn() || duelOn || foe == null || g.reload <= GX_QUICK || !Kitted() || held != g || !GxInFace()) return false;
		double far = Distance3D(foe), top = 0;
		bool three = ThreeGuns() && mate == 0;
		RSQCO_Gun best = null, sd = Sidearm(), main = three ? MainGun() : null;
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let o = hand.guns.guns[i];
			if (o == g || !Owns(o) || !Loaded(o) || (o.mag > 0 && GxLeftIn(o) <= 0) || KxNoUse(o)) continue;
			if (three && o != sd && o != main && !Given(o)) continue;
			double w = Worth(o, far, foe.health, foe.bBoss);
			if (w > top) { top = w; best = o; }
		}
		if (best == null) return false;
		held = best; gxDrew = best;
		chooseTic = level.maptime + 35;
		nextShot = level.maptime + 14;                          // (as when he draws for another who loads: squad.zs)
		nSwap++; nGxDrew++;
		Say(String.Format("GUNS2 dry with one on him: his %s, and no magazine now", best.title));
		return true;
	}

	// ------------------------------------------------------------------------------------------------ C: he gives ground while he loads
	// (place.zs WsStand, when his place is settled for this tic and before he walks to it) true: his feet are this file's
	bool GxMove()
	{
		if (!KxOn() || duelOn || against || staying || isDown || leader == null) return false;
		return GxGives() || GxGoesIn();
	}
	// his place goes with him, or he would walk back to where he was
	private bool GxGo(Vector2 way, double fast)
	{
		wsSpot = pos.xy + way * fast;
		wsHas = true; wsThere = true; wsBent = false; wsNone = false;
		if (fast > 0 && !gxMoved && level.maptime < loadUntil) { gxMoved = true; nGxBack++; }
		return WsGo(way, fast);
	}
	// may he be there: near enough to you, not on your toes, and in nobody's line of yours
	private bool GxMayBe(Vector2 p)
	{
		double you = (p - leader.pos.xy).Length();
		return you < (BnBand() >= 2 ? WS_NEED : Leash() * 0.9) && you > SPACE + 6.0 && WsInLine(p, WS_LINE + 2.0) < 0 && !InYourFire(p);
	}
	// one place, one tic
	private void GxSeek(double yaw)
	{
		static const int TURNS[] = { 90, -90, 125, -125, 180, 60, -60 };
		int i = gxTry++;
		Vector2 way = WsWayOf(yaw + TURNS[i % 7]);
		double most = i < 7 ? 64.0 : 104.0;
		Vector2 p = pos.xy + way * most;
		if (!GxMayBe(p) || !GxMayBe(pos.xy + way * (most * 0.5)) || (p - foeAt.xy).Length() < 96.0) return;
		if (!WsWay(pos.xy, pos.z, p) || !WsRoom(p)) return;
		if (WsRay(foeAt + (0, 0, foe.height * 0.75), (p, FloorAt(p) + 40.0), false)) return;      // (it would see him there)
		if (!WsWalkRay(pos.xy, pos.z, p)) return;
		gxSpot = p; gxHas = true;
		nGxHid++;
		Say(String.Format("GUNS2 he loads out of its sight, %.0f off", most));
	}
	private bool GxGives()
	{
		int now = level.maptime;
		if (now >= loadUntil - 4 || foe == null || foeSeen < now - 70 || BnCover() || lxKnee) { gxHas = false; return false; }      // (on a knee for a long shot he loads where he is: sharpalive.zs)
		Vector2 u = foeAt.xy - pos.xy;
		double far = u.Length();
		if (far < 1.0) return false;
		u /= far;
		if (!gxHas && gxTry < GX_TRIES && wsRays == 0) GxSeek(WsYaw(u));
		if (gxHas)
		{
			Vector2 d = gxSpot - pos.xy;
			double left = d.Length();
			if (left < 10.0)
			{
				if (foeSeen != now || gxTry >= GX_TRIES) return GxGo((0, 0), 0);
				gxHas = false;                                  // (it has come round: another, if there is one)
			}
			else
			{
				d /= left;
				if (WsStep(d, min(left, 32.0)) && WsInLine(pos.xy + d * min(left, 32.0), WS_LINE) < 0) return GxGo(d, min(FM_SPEED + 2.0, left));
				gxHas = false;
			}
		}
		// nowhere to hide: back, and to one side
		WsFlip();
		for (int k = 0; k < 3; k++)
		{
			Vector2 way = -u;
			if (k < 2) way = (way + (-u.y, u.x) * (0.7 * wsSide)).Unit();
			if (GxMayBe(pos.xy + way * 32.0) && WsStep(way, 32.0)) return GxGo(way, FM_SPEED);
			if (k == 0) { wsSide = -wsSide; wsSideTic = now; }
		}
		return false;                                           // (from side to side at his place, as ever)
	}

	// ------------------------------------------------------------------------------------------------ D: bursts
	// (marine.zs Shoot, before the rounds go out) the first rounds of a far burst go closer together: that is what the rest was for
	double GxTight(RSQCO_Gun g)
	{
		if (!KxOn() || duelOn || foe == null || g.rate > 6 || gxShots >= 3 || Distance2D(foe) < GX_NEAR) return 1.0;
		return 1.0 - 0.25 * kxHow;
	}
	// (marine.zs Shoot) tics to the next one. plain: what they would have been
	int GxGap(RSQCO_Gun g, int plain)
	{
		if (!KxOn() || duelOn || foe == null || g.rate > 6 || g.shot == RSQCO_Gun.S_MELEE || Bursts(g)) { gxShots = 0; return plain; }
		int now = level.maptime;
		// (what he fired too fast is not forgiven when his target falls in the middle of a burst: in an easy fight he would shoot down one after the other at the
		// gun's full rate, 2.5 times what BnSlack leaves him, and the kills would be his and not yours. Only time really waited pays for it)
		gxOwed = max(gxOwed - max(now - gxShotTic - g.rate, 0), 0);
		if (now > gxShotTic + 20) gxShots = 0;
		gxShotTic = now;
		if (gxShots == 0 && gxOwed > 0) { int owes = gxOwed; gxOwed = 0; return plain + owes; }
		double far = Distance2D(foe);
		if (gxShots == 0) gxBurst = far < GX_NEAR ? random[RSQCO_Shot](12, 18) : far < GX_FAR ? random[RSQCO_Shot](5, 7) : random[RSQCO_Shot](3, 5);
		if (far >= GX_NEAR || plain > g.rate) gxBurst = min(gxBurst, 7);      // (it has gone further off; or an easy fight, where a long one would be followed by a rest too long to look right)
		gxShots++;
		if (gxShots < gxBurst) { gxOwed += max(plain - g.rate, 0); return min(plain, g.rate); }
		// the rest: what he fired too fast, and then his own (YaPB: from 0.38 s, from 0.55 s; ReGameDLL: 5 to 14 tics, 10 to 21)
		int rest = 0;
		if (far >= GX_NEAR) rest = int((far < GX_FAR ? random[RSQCO_Shot](5, 14) : random[RSQCO_Shot](10, 21)) * kxHow);
		if (BnBand() >= 2 || BnCover()) rest /= 2;
		rest += gxOwed;
		gxShots = 0; gxOwed = 0;
		if (rest > 0) nGxRest++;
		return plain + rest;
	}

	// ------------------------------------------------------------------------------------------------ E: fists and saw
	// (melee.zs) how many times Doom's punch. With berserk ten, as yours
	int GxFist() { return gxZerk && KxOn() && !duelOn && !against ? 1 + int(9.0 * kxHow + 0.5) : 1; }
	int GxBlow()
	{
		int n = GxFist();
		if (n > 1) nGxFist++;
		return n;
	}
	// (marine.zs Worth) a saw, for what is so far off
	double GxSaw(double far)
	{
		double plain = far < 72.0 ? 30.0 : 0.0;
		if (!KxOn() || duelOn) return plain;
		return gxHurt ? 0.0 : health >= GX_WELL && plain > 0 ? 70.0 : plain;
	}
	// (loadout.zs) the saw you gave him, and he is badly hurt: not now
	bool GxNoSaw(RSQCO_Gun g) { return g.shot == RSQCO_Gun.S_MELEE && gxHurt && KxOn() && !duelOn; }

	// is this one work for his hands?
	private bool GxHisWork(bool saw)
	{
		if (foe.bBoss || foe.bFloat || foe.bNoGravity || (!saw && foe.SpawnHealth() > GX_TOUGH) || Spares(foe)) return false;
		if (foe.target != self && BnHisShare() > BN_SHARE) return false;
		if (abs(foe.pos.z - pos.z) > MaxStepHeight || foe.Distance2D(leader) > Leash()) return false;
		int n = 0;
		for (int i = 0; i < bnWho.Size(); i++) if (bnWho[i] != null && Hostile(bnWho[i]) && bnWho[i].Distance2D(foe) < 160.0) n++;
		return n <= 3;                                          // (not into the middle of a crowd)
	}
	private bool GxGoesIn()
	{
		int now = level.maptime;
		bool saw = Gun().shot == RSQCO_Gun.S_MELEE, on = now < gxInTill;
		if (!saw && (GxFist() == 1 || !MeleeOn() || body == null || (BladeOn() && body.captured))) { gxInTill = 0; return false; }
		if (foe == null || foeSeen != now || gxHurt || BnCover() || BnBand() >= 3 || now < loadUntil || (!on && (health < GX_WELL || now < gxInNext))) { gxInTill = 0; return false; }
		Vector2 d = foe.pos.xy - pos.xy;
		double far = d.Length();
		if (far < 1.0 || far > GX_IN || !GxHisWork(saw)) { gxInTill = 0; return false; }
		d /= far;
		if (far <= radius + foe.radius + 8.0)
		{
			gxInTill = max(gxInTill, now + 20);                 // (there: melee.zs strikes, or his saw cuts)
			return GxGo((0, 0), 0);
		}
		double step = min(32.0, far - foe.radius);
		Vector2 p = pos.xy + d * step;
		if (WsInLine(p, WS_LINE) >= 0 || InYourFire(p) || (p - leader.pos.xy).Length() < SPACE + 4.0 || !WsStep(d, step)) { gxInTill = 0; gxInNext = now + 35; return false; }
		if (!on)
		{
			gxInTill = now + 70; gxInNext = now + 105;          // (two seconds, or it is not to be had)
			nGxIn++;
			Say(String.Format("GUNS2 he goes in with his %s, %.0f off, health %d", saw ? "saw" : "fists", far, health));
		}
		if (!saw) nextShot = max(nextShot, now + 2);            // (his gun would have it before his fist did)
		return GxGo(d, min(8.0, far));                          // (8: a Doom marine's walk, marine.zs)
	}

	// ------------------------------------------------------------------------------------------------ F: a gun nobody described
	// (marine.zs Choose) nothing of the table will do, and there is no sidearm in it: his own shotgun, which he always has
	RSQCO_Gun GxLast(RSQCO_Gun best)
	{
		RSQCO_Gun sd = Sidearm();
		if (!KxOn() || sd != null) return best != null ? best : sd;
		if (best != null && (foe == null || (Worth(best, Distance3D(foe), foe.health, foe.bBoss) > 0 && !KxNoUse(best)))) return best;
		if (own == null) own = RSQCO_Guns.Built();
		return own;
	}
	// (loadout.zs) his main gun, when you have given him only a heavy and no pack has one
	RSQCO_Gun GxMain(RSQCO_Gun m)
	{
		if (m != null || !KxOn() || Sidearm() != null) return m;
		if (own == null) own = RSQCO_Guns.Built();
		return own;
	}

	// the table is new (another map, a saved game): those you gave him before, made out again
	private void GxAgain()
	{
		gxTable = hand.guns;
		if (mate > 0) { GxHeldAgain(); return; }
		LoadoutRead();
		for (int i = -3; i < owned.Size() && i < 40; i++)
		{
			String n = i == -3 ? loLast : i == -2 ? loMain : i == -1 ? loHeavy : owned[i];
			if (n == "" || hand.guns.Find(n) != null) continue;
			class<Weapon> wc = n;
			if (wc != null) GxMake(wc);
		}
		GxHeldAgain();
	}
	private void GxHeldAgain()
	{
		if (held == null || !held.gxMade || hand.guns.guns.Find(held) != hand.guns.guns.Size()) return;
		held = hand.guns.Find(held.weapon);
		chooseTic = 0;
	}

	// what kind is it? What it comes from or stands in for says most; then its flags, its ammo's name, its slot
	private int GxDooms(class<Object> c)
	{
		static const String DOOMS[] = { "BFG9000", "PlasmaRifle", "RocketLauncher", "Chaingun", "SuperShotgun", "Shotgun", "Pistol", "Chainsaw", "Fist" };
		static const int KINDS[] = { 7, 6, 5, 4, 3, 2, 1, 8, 0 };      // (GK_BFG, GK_PLASMA and so on: the same order)
		for (int up = 0; c != null && up < 12; up++)
		{
			String n = c.GetClassName();
			for (int k = 0; k < 9; k++) if (n ~== DOOMS[k]) return KINDS[k];
			c = c.GetParentClass();
		}
		return -1;
	}
	private bool GxSays(String all, String word) { return all.IndexOf(word) >= 0; }
	private int GxKind(class<Weapon> wc, int cycle)
	{
		int k = GxDooms(wc);
		if (k < 0) k = GxDooms(Actor.GetReplacee(wc));
		if (k >= 0) return k;
		let w = GetDefaultByType(wc);
		if (w.AmmoType1 == null) return w.bMeleeWeapon ? GK_SAW : GK_NO;
		String a = "", n = wc.GetClassName();
		n = n.MakeLower();
		// (not by the flags WEAPON.BFG and WEAPON.EXPLOSIVE: QuestZDoom 17.3 takes them and keeps nothing of them)
		if (GxSays(n, "bfg") || w.AmmoUse1 >= 40) return GK_BFG;
		// (the ammo and all it comes from: a pack's own shells are often a kind of Doom's)
		class<Object> c = w.AmmoType1;
		for (int up = 0; c != null && up < 8; up++) { String s = c.GetClassName(); a = a .. s.MakeLower() .. " "; c = c.GetParentClass(); }
		if (GxSays(a, "rocket") || GxSays(n, "rocket") || GxSays(n, "launcher") || GxSays(a, "grenade") || GxSays(a, "missile")) return GK_ROCKET;
		if (GxSays(a, "cell") || GxSays(a, "plasma") || GxSays(a, "energy")) return GK_PLASMA;
		if (GxSays(a, "shell")) return w.AmmoUse1 >= 2 || GxSays(n, "super") || GxSays(n, "double") || GxSays(n, "ssg") ? GK_DOUBLE : GK_SHOTGUN;
		return w.SlotNumber == 4 || (cycle > 0 && cycle <= 10) ? GK_FAST : GK_PISTOL;
	}
	// how long its Fire frames are, in tics; 0: they do not say
	private int GxCycle(State first, State ready, State again)
	{
		int t = 0;
		State s = first;
		for (int n = 0; n < 120; n++)
		{
			if (s == null || s == ready || (n > 0 && (s == first || s == again))) return t;
			if (s.Tics < 0) return 0;
			t += s.Tics;
			s = s.NextState;
		}
		return 0;
	}
	// which of the guns he has a body for is most like it
	private RSQCO_Gun GxLook(int kind)
	{
		bool shots = kind <= GK_FAST, saw = kind == GK_SAW;
		RSQCO_Gun best = null; int top = 0;
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let g = hand.guns.guns[i];
			if (g.gxMade || (g.shot == RSQCO_Gun.S_MELEE) != saw) continue;
			int w = 1;
			if (shots == (g.shot == RSQCO_Gun.S_HITSCAN)) w += 4;
			if (kind == GK_DOUBLE && g.pellets >= 14) w += 4;
			else if ((kind == GK_DOUBLE || kind == GK_SHOTGUN) && g.pellets >= 2) w += g.pellets < 14 ? 3 : 2;
			else if (kind == GK_FAST && g.pellets < 2 && g.rate <= 6) w += 3;
			else if (kind == GK_PISTOL && g.pellets < 2 && g.rate > 6) w += 3;
			else if (kind == GK_BFG && g.missile ~== "BFGBall") w += 3;
			else if (kind == GK_PLASMA && g.missile ~== "PlasmaBall") w += 3;
			else if (kind == GK_ROCKET && g.shot == RSQCO_Gun.S_MISSILE && Bursts(g)) w += 2;
			if (w > top) { top = w; best = g; }
		}
		return best != null || saw ? best : RSQCO_Guns.Built();
	}
	// Doom's numbers for a gun of that kind, at the pace of its own frames
	private void GxNumbers(RSQCO_Gun g, int kind, int cycle, bool loads)
	{
		bool told = cycle > 0;
		g.missiles = 1; g.burst = -1;
		if (kind <= GK_FAST)
		{
			g.shot = RSQCO_Gun.S_HITSCAN;
			g.pellets = 1; g.spread = 5.6; g.high = 0; g.dmgLo = 5; g.dmgHi = 15; g.dmgStep = 5;
			g.reload = 52;
		}
		else g.shot = RSQCO_Gun.S_MISSILE;
		switch (kind)
		{
		case GK_PISTOL: g.rate = told ? clamp(cycle, 8, 24) : 14; g.mag = loads ? 12 : 0; g.sndFire = "weapons/pistol"; break;
		case GK_FAST: g.rate = told ? clamp(cycle, 4, 6) : 4; g.mag = loads ? 30 : 0; g.sndFire = "weapons/chngun"; break;
		case GK_SHOTGUN: g.rate = told ? clamp(cycle, 20, 50) : 36; g.pellets = 7; g.high = 0.8; g.mag = loads ? 8 : 0; g.sndFire = "weapons/shotgf"; break;
		case GK_DOUBLE: g.rate = told ? clamp(cycle, 35, 75) : 56; g.pellets = 20; g.spread = 11.2; g.high = 7.1; g.mag = loads ? 2 : 0; g.sndFire = "weapons/sshotf"; break;
		// (a rocket and a plasma ball are heard as they are made)
		case GK_ROCKET: g.rate = told ? clamp(cycle, 20, 50) : 20; g.missile = "Rocket"; g.burst = GX_BURST; break;
		case GK_BFG: g.rate = told ? clamp(cycle, 40, 70) : 60; g.missile = "BFGBall"; g.burst = GX_BURST; g.sndFire = "weapons/bfgf"; break;
		case GK_PLASMA:
		{
			g.rate = told && cycle <= 10 ? clamp(cycle, 3, 10) : 4;
			g.missile = "PlasmaBall";
			// (a pack may have put a ball of its own in Doom's place, and that one may burst)
			class<Actor> ball = "PlasmaBall", now = Actor.GetReplacement(ball);
			if (now != ball) g.burst = GX_BURST;
			break;
		}
		}
	}
	// (loadout.zs TableGunOf) the gun this class is, made out and put in the table; null: it can not be done honestly, and he shakes his head as before
	RSQCO_Gun GxMake(class<Weapon> wc)
	{
		if (wc == null || !KxOn() || mate > 0 || hand == null || hand.guns == null || !(gameinfo.gametype & GAME_DoomChex)) return null;
		String n = wc.GetClassName();
		let g = hand.guns.Find(n);
		if (g != null) return g;
		let w = GetDefaultByType(wc);
		int cycle = GxCycle(w.FindState("Fire"), w.FindState("Ready"), w.FindState("Hold"));
		int kind = GxKind(wc, cycle);
		if (kind == GK_NO || (kind != GK_SAW && w.AmmoType1 == null)) return null;
		let look = GxLook(kind);
		if (look == null) return null;                          // (a saw, and none to show)
		g = new("RSQCO_Gun");
		g.gxMade = true;
		g.weapon = n; g.title = w.GetTag(n);
		g.pieces.Copy(look.pieces); g.mounts.Copy(look.mounts);
		g.main = look.main; g.off = look.off; g.offOn = look.offOn; g.butt = look.butt; g.muzzle = look.muzzle;
		g.sndCycle = look.sndCycle; g.sndReload = look.sndReload; g.sndIdle = look.sndIdle;
		if (kind == GK_SAW)
		{
			g.shot = look.shot; g.reach = look.reach; g.dmgLo = look.dmgLo; g.dmgHi = look.dmgHi; g.dmgStep = look.dmgStep; g.rate = look.rate;
			g.sndFire = look.sndFire;
		}
		else
		{
			GxNumbers(g, kind, cycle, w.FindState("Reload") != null);
			g.gxUse = w.AmmoUse1 > 0 ? w.AmmoUse1 : kind == GK_BFG ? 40 : kind == GK_DOUBLE ? 2 : 1;      // (0: it counts a magazine of its own)
			// (one that comes with nothing in it: a little, once, or he would hold it out empty till you next pick some up)
			if (w.AmmoGive1 <= 0 && !Owns(g)) GiveInventory(w.AmmoType1, max(GetDefaultByType(w.AmmoType1).Amount, g.gxUse) * 2);
		}
		if (!hand.guns.Whole(g)) return null;
		GaMake(g, wc, kind);                                    // (its AltFire, where its class says what that shoots)
		hand.guns.guns.Push(g);
		nGxMade++;
		Say(String.Format("GUNS2 %s is in no table: kind %d, a shot in %d tics (its frames say %d), %d a shot, shown as his %s%s", n, kind, g.rate, cycle, g.gxUse, look.title, g.gaAlt != null ? "; and an AltFire of its own" : ""));
		return g;
	}

	// ------------------------------------------------------------------------------------------------ G: the second way to fire
	const GA_EVERY = 12;            // tics he keeps to one way
	RSQCO_Gun gaFor; Actor gaFoe; int gaNext, gaAmong, gaAmongTic; Actor gaAmongOf; double gaAmongR;
	bool gaOn, gaAsk;
	Array<String> gaKind; Array<int> gaSeen;      // the second kinds of ammo, as last counted in your pockets
	transient RSQCO_Guns gaTold;                  // the table his guns are out of
	int nGaShot;

	// THE TABLE IS READ AGAIN (a saved game loaded): the guns he has are the same guns, but other objects. By their names, or he would put the one in his hands away and
	// take it out again, and every magazine would be full
	private void GaTable()
	{
		if (gaTold == hand.guns) return;
		gaTold = hand.guns;
		held = GaSame(held); roundsOf = GaSame(roundsOf); gxDrew = GaSame(gxDrew); sqDry = GaSame(sqDry);
		gaFor = null;
	}
	private RSQCO_Gun GaSame(RSQCO_Gun g)
	{
		if (g == null || g == own) return g;
		let n = hand.guns.Find(g.weapon);
		return n != null ? n : g;
	}

	// how many of them stand about the one he fights (counted at most every GA_EVERY tics)
	// (within the inner part of what g's burst reaches: by a hand grenade's 160 what was left after the first shot into ten of them was "no crowd", and he went over to single rounds.
	// The game of 2026-12-29 08:20)
	int GaCrowdAt(RSQCO_Gun g)
	{
		if (foe == null) return 0;
		double far = max(NADE_CROWD_R, g != null ? g.burst * 0.8 : 0.0);
		if (gaAmongOf != foe || gaAmongR != far || level.maptime >= gaAmongTic + GA_EVERY) { gaAmongOf = foe; gaAmongR = far; gaAmongTic = level.maptime; gaAmong = NadeCrowd(foe, far); }
		return gaAmong;
	}
	private bool GaRange(RSQCO_Gun o, double far) { return (o.gaNear <= 0 || far <= o.gaNear) && (o.gaFar <= 0 || far >= o.gaFar); }
	// is this what the table wants it for?
	private bool GaFits(RSQCO_Gun o, double far, int hp, bool boss)
	{
		if (!GaRange(o, far)) return false;
		if (o.gaCrowd <= 0 && o.gaBig <= 0) return true;
		if (o.gaBig > 0 && (boss || hp >= o.gaBig)) return true;
		return o.gaCrowd > 0 && GaCrowdAt(o) >= o.gaCrowd;
	}
	// would it burst by you or by him? (marine.zs Shoot asks the same)
	private bool GaBursts(RSQCO_Gun o)
	{
		return Bursts(o) && (foe.Distance3D(leader) < BlastYou(o) || Distance3D(foe) < BlastHim(o) || KxTooNear(BlastYou(o)));
	}
	// can he fire g's second way now: it reaches, there is ammo for it, it bursts by nobody, and the pack does not say no
	private bool GaMay(RSQCO_Gun g)
	{
		let o = g.gaAlt;
		if (o.shot == RSQCO_Gun.S_MELEE && Distance2D(foe) - foe.radius > o.reach * 41.0 / 165.0 + radius) return false;      // (as Shoot has it)
		if (!Loaded(o) || (g.mag > 0 && roundsOf == g && rounds < o.gaTakes) || GaBursts(o)) return false;
		if (o.fires == "") return true;
		let it = ServiceIterator.Find(o.fires);
		Service sv = it.Next();
		return sv == null || sv.GetInt("alt", o.weapon, mate, 0, self) >= 0;
	}
	private bool GaWants(RSQCO_Gun g, bool was)
	{
		let o = g.gaAlt;
		if (!GaMay(g)) return false;
		double far = Distance3D(foe);
		bool stuck = GaBursts(g);                               // (the first way would only be held back)
		if (!GaFits(o, far, foe.health, foe.bBoss)) return stuck && GaRange(o, far);
		if (o.gaWhen || stuck) return true;
		gaAsk = true;
		double a = Worth(g, far, foe.health, foe.bBoss), b = Worth(o, far, foe.health, foe.bBoss);
		gaAsk = false;
		return b > a + (was ? -4.0 : 4.0);
	}
	// (marine.zs Shoot; sharp.zs KxAim) which of the two ways: g itself, or its second
	RSQCO_Gun GaWay(RSQCO_Gun g)
	{
		if (g == null || g.gaAlt == null || foe == null || leader == null || duelOn) return g;
		int now = level.maptime;
		if (gaFor != g || gaFoe != foe || now >= gaNext)
		{
			bool was = gaOn && gaFor == g;
			gaFor = g; gaFoe = foe; gaNext = now + GA_EVERY;
			gaOn = GaWants(g, was);
		}
		else if (gaOn && GaBursts(g.gaAlt)) gaOn = false;       // (it, or you, came nearer since)
		return gaOn ? g.gaAlt : g;
	}
	// (marine.zs Worth, first thing) a gun with two ways is worth the better of them
	double GaWorth(RSQCO_Gun g, double far, int hp, bool boss)
	{
		gaAsk = true;
		double a = Worth(g, far, hp, boss), b = Worth(g.gaAlt, far, hp, boss);
		gaAsk = false;
		return b > a && foe != null && leader != null && !duelOn && GaFits(g.gaAlt, far, hp, boss) && GaMay(g) ? b : a;
	}
	bool GaTwo(RSQCO_Gun g) { return g.gaAlt != null && !gaAsk; }
	// (marine.zs GfFire) what the pack's Service is told
	Name GaSign(RSQCO_Gun g)
	{
		if (g.gaIs) return 'alt';
		return 'None';
	}
	// (marine.zs Shoot) rounds of the magazine this shot took
	int GaRounds(RSQCO_Gun g)
	{
		if (!g.gaIs) return 1;
		nGaShot++;
		return g.gaTakes;
	}
	// (marine.zs AmmoOf)
	class<Ammo> GaAmmo(RSQCO_Gun g, class<Weapon> wc)
	{
		if (g.gaSecond) return GetDefaultByType(wc).AmmoType2;
		return GetDefaultByType(wc).AmmoType1;
	}

	// A SECOND KIND OF AMMO is his as the first is (marine.zs Kit): what the gun comes with, once, and then as much as you pick up
	private void GaKit()
	{
		if (!Kitted()) return;
		for (int i = 0; i < hand.guns.guns.Size(); i++)
		{
			let g = hand.guns.guns[i];
			if (g.gaAlt == null || !g.gaAlt.gaSecond || !Owns(g)) continue;
			class<Weapon> wc = g.weapon;
			if (!wc) continue;
			class<Ammo> at = GaAmmo(g.gaAlt, wc);
			if (at == null) continue;
			String nm = at.GetClassName() .. "";
			if (ammoKind.Find(nm) < ammoKind.Size()) continue;  // (another gun's first kind: Kit counts it)
			int k = gaKind.Find(nm), have = leader.CountInv(at);
			if (k == gaKind.Size())
			{
				gaKind.Push(nm); gaSeen.Push(have);
				int give = GetDefaultByType(wc).AmmoGive2;
				GiveInventory(at, give > 0 ? give : max(GetDefaultByType(at).Amount, g.gaAlt.gxUse));
				continue;
			}
			int up = have - gaSeen[k];
			if (up > 0) up -= ShareBack(nm, up);                // (what he threw you: share.zs)
			if (up > 0) GiveInventory(at, up);
			gaSeen[k] = have;
		}
	}

	// what shoots this kind of ammo, when it is not the gun's first
	private int GaKindOf(class<Ammo> at, int uses)
	{
		String a = "";
		class<Object> c = at;
		for (int up = 0; c != null && up < 8; up++) { String s = c.GetClassName(); a = a .. s.MakeLower() .. " "; c = c.GetParentClass(); }
		if (GxSays(a, "rocket") || GxSays(a, "grenade") || GxSays(a, "missile")) return GK_ROCKET;
		if (GxSays(a, "cell") || GxSays(a, "plasma") || GxSays(a, "energy")) return uses >= 40 ? GK_BFG : GK_PLASMA;
		if (GxSays(a, "shell")) return uses >= 2 ? GK_DOUBLE : GK_SHOTGUN;
		return GK_NO;
	}
	// the AltFire of a gun he made out by himself
	private void GaMake(RSQCO_Gun g, class<Weapon> wc, int kind)
	{
		let w = GetDefaultByType(wc);
		State first = w.FindState("AltFire");
		if (first == null || w.AmmoType2 == null || w.AmmoUse2 <= 0) return;
		bool same = w.AmmoType2 == w.AmmoType1;
		int how = GaKindOf(w.AmmoType2, w.AmmoUse2);
		// (the same ammo: only more of it at once says that it is another shot. Other ammo of the same kind is most often what the magazine is filled from)
		if (how == GK_NO || (same ? how != GK_DOUBLE || w.AmmoUse2 <= w.AmmoUse1 || kind == GK_DOUBLE : how == kind)) return;
		int cycle = GxCycle(first, w.FindState("Ready"), w.FindState("AltHold"));
		if (cycle <= 0) return;
		let o = new("RSQCO_Gun");
		o.gaIs = true; o.gaShot = true; o.offOn = -1;
		GxNumbers(o, how, cycle, false);
		o.gaSecond = !same;
		o.gxUse = w.AmmoUse2;
		o.gaTakes = same ? max(1, w.AmmoUse2 / max(1, w.AmmoUse1)) : 0;
		g.gaAlt = o;
		RSQCO_Guns.GaSettle(g);
	}
}
