// THE TRAINING HALL: RIP'S WING, rooms 24 to 31 (owner 2026-12-24 18:51: "we need a dedicated training room for the companion, we have one, but it needs to cover all of his features, you know?
// there are a absolute ton of them"). ORDERS, HIS GUNS, TEAMWORK, SQUAD TACTICS (number 31; his squad brain, 2026-12-25), HIS TOYS, YOUR BACKUP, VERSUS, WHO HE IS. The boards' words: tools/classroom/room_rip.py. Each room's second board says what he
// does by himself, which no lesson can ask of him.
// A room does its steps in order, one at a time: RipBegin sets one up, RipSee looks whether it is done, both by number (room * 10 + step). He is asked through RSQCO_Service: his counters
// ("n"), his state ("state"), one move of his at one monster ("cue"), a thing made ready ("set"). All of it is Companion/zscript/rsqco/lessons.zs.
// NOBODY IS KEPT: a step whose mod is not loaded is passed (RipCan), one of his own that does not come off is shown again and passed after RP_TRIES, one of yours after a minute (RpYours),
// and the skip button passes a room.
// THE OWNER, 2026-12-31: "None of his rooms have the monsters or weapons or the things he needs on order to get past them". A step's monsters come when it begins, and one that could not be
// done kept every one after it away: the hand on his shoulder, the photo with both grips, and three orders by names that are not on the Wheel any more. Now each can be done, a pistol and a
// shotgun are yours in all eight rooms, and the monster of ORDERS and the gun of HIS GUNS are there as you come in.
extend class RSQCT_Classes
{
	const R_ORDERS = 24; const R_HISGUNS = 25; const R_TEAM = 26; const R_TOYS = 27; const R_BACKUP = 28; const R_VERSUS = 29; const R_WHO = 30; const R_SQUAD = 31;
	const RP_TRIES = 4;
	const RP_LATE = 2100;           // tics: a minute
	static bool RipRoom(int k) { return k == R_RIP || k >= R_ORDERS; }
	int rpStep, rpAt, rpTry, rpPart, rpN, rpN2, rpNext;      // the step (room * 10 + n, -1 none), the tic it began, how often he has tried, how far it is, his counters as it began
	Array<Actor> rpMob;
	Actor rpGun, rpIdle;                                        // the gun on the floor; the monster that stands in ORDERS before its step
	bool rpLaid, rpAims; int rpFrom, rpCardFor;                 // the room is laid out; an order waits for you to point; the tic this step began; how long its order has been missing
	int rpButton[5];                                            // how long each of WHO HE IS's buttons has been pressed
	bool rpDark; int rpDarkAt; Array<int> rpLight;
	// STRAIGHT TO A ROOM (owner 2026-12-24 19:27: "maybe a Go to Rip's Room option in his option"): the setting rsqct_goto names it, once
	void StraightTo(PlayerPawn mo)
	{
		let c = CVar.FindCVar("rsqct_goto");
		if (!c || c.GetInt() < 0 || level.maptime < 12) return;
		int k = c.GetInt();
		c.SetInt(-1);
		if (k >= NR) return;
		// just inside its south wall, in the middle, looking north
		double lo = 1000000, x0 = 1000000, x1 = -1000000;
		let it = level.CreateSectorTagIterator(TAG_ROOM + k);
		int i;
		while ((i = it.Next()) >= 0)
			foreach (l : level.Sectors[i].lines) { lo = min(lo, min(l.v1.p.y, l.v2.p.y)); x0 = min(x0, min(l.v1.p.x, l.v2.p.x)); x1 = max(x1, max(l.v1.p.x, l.v2.p.x)); }
		if (lo > 999999) return;
		Vector2 at = ((x0 + x1) * 0.5, lo + 60);
		let s = level.PointInSector(at);
		mo.SetOrigin((at, s.floorplane.ZatPoint(at)), false);
		mo.vel = (0, 0, 0); mo.angle = 90; mo.player.viewz = mo.pos.z + mo.player.viewheight;
		mo.Spawn("TeleportFog", mo.pos + (cos(90), sin(90), 0) * 40, ALLOW_REPLACE);
		RpSet("at", 0, mo);
		Log(String.Format("straight to room %d", k));
	}
	int RpCount(String what) { let sv = Svc("RSQCO_Service"); return sv ? sv.GetInt("n", what) : 0; }
	int RpState(String what) { let sv = Svc("RSQCO_Service"); return sv ? sv.GetInt("state", what) : 0; }
	int RpSet(String what, int v = 0, Actor o = null) { let sv = Svc("RSQCO_Service"); return sv ? sv.GetInt("set", what, v, 0, o) : 0; }
	bool RpCan(String what) { let sv = Svc("RSQCO_Service"); return sv && sv.GetInt("can", what) == 1; }

	static String RipSays(int s)
	{
		switch (s)
		{
		case 240: return "PRESS A ON ME, THEN AGAIN";
		case 241: return "HAND ON MY SHOULDER";
		case 242: return "WHEEL: GO WHERE I POINT";
		case 243: return "WHEEL: SIC 'EM";
		case 244: return "WHEEL: HOLD FIRE";
		case 245: return "PHOTO: HANDS UP, OFF GRIP";
		case 250: return "WHEEL: BOOM BROTHERS";
		case 251: return "HOLD THAT GUN OUT TO ME";
		case 252: return "WATCH THE NUMBERS ON MY GUN";
		case 253: return "I TAKE THIS ONE. YOU TAKE THAT ONE";
		case 254: return "PRESS A ON ME TWICE, FAST";
		case 260: return "TWO BUZZES: BEHIND YOU";
		case 261: return "WHEEL: FRAG OUT";
		case 262: return "SHOOT THE ONE I HOLD";
		case 263: return "SHOOT IT IN THE AIR";
		case 264: return "SHOOT IT ONCE, THEN WATCH ME";
		case 265: return "UP HIGH";
		case 280: return "YOU ARE HURT. CATCH";
		case 281: return "YOU ARE EMPTY. CATCH";
		case 282: return "KILL WHAT GOT ME";
		case 283: return "HOLD ON. I GOT YOU";
		case 290: return "WHEEL: DUEL";
		case 291: return "SABER OUT. WHEEL: DUEL";
		case 292: return "WHEEL: HUNT ME. THEN HIDE";
		case 300: return "NEW OUTFIT: THE FIRST BUTTON";
		case 301: return "NEW CHARACTER: THE NEXT ONE";
		case 302: return "MORE OF US: THE NEXT ONE";
		case 303: return "LIGHTS OUT: THE LAST ONE";
		case 304: return "LOOK AT YOUR OFF WRIST";
		case 305: return "STAND STILL A MOMENT";
		case 310: return "STAY IN FRONT. I GO AROUND";
		case 311: return "NOW YOU GO AROUND";
		case 312: return "THREE OF US";
		case 313: return "ALL OF US ON THE BIG ONE";
		case 314: return "MAN DOWN. WATCH";
		case 315: return "STAND STILL AT THE DOORWAY";
		case 316: return "HERE THEY COME. GO";
		}
		return "";
	}
	// the order a step asks for, as the Wheel has it
	static String RpCard(int s)
	{
		switch (s)
		{
		case 242: return "RSQCO_CmdGo"; case 243: return "RSQCO_CmdThat"; case 244: return "RSQCO_CmdFire"; case 250: return "RSQCO_CmdGun";
		case 261: return "RSQCO_CmdFrag"; case 290: case 291: return "RSQCO_CmdDuel"; case 292: return "RSQCO_CmdHunt";
		}
		return "";
	}
	static bool RpHas(PlayerPawn mo, String cn) { class<Inventory> c = cn; return c && mo.FindInventory(c); }
	// what a step needs that may not be there
	bool RipCan(int s, PlayerPawn mo)
	{
		bool vr = mo.player.PlayInVR && mo.OverrideAttackPosDir;
		if (RpCard(s) != "" && !RpHas(mo, RpCard(s))) return false;      // (Command Items is off in his menu: there is nothing to pick)
		switch (s)
		{
		case 241: case 245: case 304: return vr;
		case 250: return RpState("kitted") == 1;
		case 251: return RpState("kitted") == 1 && There("RSQDG_ThrowService") && RpOther() != "";
		case 254: return RpState("levels") == 1;
		case 261: return RpState("nades") == 1;
		case 263: return RpCan("upper");
		case 270: return RpCan("saw"); case 271: return RpCan("nade"); case 272: return RpCan("hookkick");
		case 273: return RpCan("whip") || RpCan("saber"); case 274: return RpCan("upper"); case 275: return RpCan("mine") && GdgLoaded();
		case 281: return RpState("kitted") == 1 && mo.player.ReadyWeapon && mo.player.ReadyWeapon.AmmoType1;
		case 283: return Svc("RSQSM_Service") != null;
		case 291: return RpCan("saber") && There("UBQS_Saber");
		}
		return true;
	}
	bool GdgLoaded() { return Svc("RSQGA_Service") != null; }
	String RpOther() { let sv = Svc("RSQCO_Service"); return sv ? sv.GetString("gun.other") : ""; }

	void RpClear()
	{
		for (int i = 0; i < rpMob.Size(); i++) if (rpMob[i] && !rpMob[i].bDestroyed) rpMob[i].Destroy();
		rpMob.Clear();
	}
	Actor RpAlive() { for (int i = 0; i < rpMob.Size(); i++) if (rpMob[i] && rpMob[i].health > 0) return rpMob[i]; return null; }
	// a monster on this place. after: whom it wants (none: it sleeps, and he leaves it alone). It stands where it is, and its hands are tied
	Actor RpMake(String cn, Vector2 at, Actor after, int hp)
	{
		if (bd) { if (cn == "DoomImp") cn = "Imp"; else if (cn == "ZombieMan") cn = "RifleZombie"; else if (cn == "HellKnight") cn = "HellKnight2"; else if (cn == "BaronOfHell") cn = "BaronofHell2"; else if (cn == "ShotgunGuy") cn = "ShotgunGuy1"; else if (cn == "ChaingunGuy") cn = "ChaingunGuy1"; }
		class<Actor> c = cn;
		if (!c) return null;
		Sector s = level.PointInSector(at);
		let a = Actor.Spawn(c, (at, s ? s.floorplane.ZatPoint(at) : 0), bd ? NO_REPLACE : ALLOW_REPLACE);
		if (!a) return null;
		a.ClearCounters();
		a.health = hp; a.target = after;
		let mo = Player();
		if (mo) a.angle = a.AngleTo(mo);
		if (after && a.SeeState) a.SetState(a.SeeState);
		a.freezetics = 6;
		rpMob.Push(a);
		Pop(a, TCOL[cur], 1.0);
		return a;
	}
	// where a thing can stand so far from him, toward the room's middle first
	Vector2 RpNear(Actor him, double far, int k)
	{
		let mid = Spot(100 * k + 1);
		double base = mid ? him.AngleTo(mid) : 90.0;
		if (mid && him.Distance2D(mid) < 48) base = 90.0;
		for (int i = 0; i < 24; i++)
		{
			double a = base + ((i & 1) ? -15.0 : 15.0) * ((i + 1) / 2);
			Vector2 at = him.pos.xy + (cos(a), sin(a)) * far;
			bool ok = true;
			for (int q = 0; q < 5 && ok; q++)
			{
				Vector2 e = at + (q == 0 ? (0., 0.) : q == 1 ? (24., 0.) : q == 2 ? (-24., 0.) : q == 3 ? (0., 24.) : (0., -24.));
				if (!level.IsPointInLevel((e, him.pos.z + 8))) { ok = false; break; }
				Sector s = level.PointInSector(e);
				if (!s || s.GetTag(0) != TAG_ROOM + k || abs(s.floorplane.ZatPoint(e) - him.floorz) > 24) ok = false;
			}
			if (ok) return at;
		}
		return him.pos.xy + (cos(base), sin(base)) * far;
	}

	void RpHand(PlayerPawn mo, String cn)
	{
		Give(mo, cn);
		class<Weapon> wc = cn;
		let w = wc ? Weapon(mo.FindInventory(wc)) : null;
		if (w && mo.player.ReadyWeapon != w) mo.player.PendingWeapon = w;
	}

	void RipEnter(int k, PlayerPawn mo)
	{
		rpStep = -1; RpClear(); rpGun = null; rpLaid = false; rpCardFor = 0;
		if (k == R_SQUAD) PaStop();
		FistsOnly(mo, true);
		GunKit(mo);                                                    // (ORDERS, HIS TOYS and WHO HE IS gave you no gun at all until 2026-12-31)
		if (RpHands(k)) FistsUp(mo); else GunsHand(mo);
		RpSet("calm");
	}
	// these three ask for your hands: the guns are on the Wheel
	static bool RpHands(int k) { return k == R_ORDERS || k == R_TOYS || k == R_WHO; }
	// what a room holds stands in it as you come in
	void RpLay(int k, PlayerPawn mo)
	{
		let sp = Spot(100 * k + 3);
		if (k == R_ORDERS && !(stepsDone[k] & 8) && sp) { rpIdle = RpMake("DoomImp", sp.pos.xy, null, 40); if (rpIdle) rpMob.Pop(); }      // (asleep: he leaves it alone till you say so)
		if (k == R_HISGUNS && !(stepsDone[k] & 2) && RipCan(251, mo)) RpGunLay(k, mo);
	}
	void RpGunLay(int k, PlayerPawn mo)
	{
		if (rpGun && !rpGun.bDestroyed && !Inventory(rpGun).owner) return;
		let sp = Spot(100 * k + 4);
		class<Actor> gc = RpOther();
		if (sp && gc && mo.Distance2D(sp) > 60) { rpGun = Actor.Spawn(gc, sp.pos, NO_REPLACE); if (rpGun) rpGun.ClearCounters(); }
	}
	void RipLeave(int k, PlayerPawn mo)
	{
		let sv = Svc("RSQCO_Service");
		if (sv) { sv.GetInt("cue", ""); sv.GetInt("stage"); }
		RpSet("duel.off"); RpSet("calm");
		RpSet("mate.up"); RpSet("squad", 0);
		if (k == R_SQUAD) { PaStop(); ArTo(0); }
		RpClear();
		if (rpIdle && !rpIdle.bDestroyed) rpIdle.Destroy();
		rpIdle = null;
		if (rpGun && !rpGun.bDestroyed && !Inventory(rpGun).owner) rpGun.Destroy();
		rpGun = null;
		RpLights(false);
		if (mo && mo.health > 0 && mo.health < 100) { mo.health = 100; mo.player.health = 100; }
		rpStep = -1;
	}
	void RpLights(bool off)
	{
		if (off == rpDark) return;
		rpDark = off; rpDarkAt = level.maptime;
		let it = level.CreateSectorTagIterator(TAG_ROOM + R_WHO);
		int i, n = 0;
		if (off) rpLight.Clear();
		while ((i = it.Next()) >= 0)
		{
			if (off) { rpLight.Push(level.Sectors[i].lightlevel); level.Sectors[i].SetLightLevel(40); }
			else if (n < rpLight.Size()) level.Sectors[i].SetLightLevel(rpLight[n]);
			n++;
		}
	}
	// (the damage has to land for his lessons: 1 v 1's guard, and the hurt one. RipSafe keeps you alive)
	bool RipBare(int k) { return (k == R_SQUAD && paState == PA_FIGHT) || !open[k] && !dark[k] && (k == R_VERSUS || k == R_BACKUP || (k == R_SQUAD && rpStep == 316)); }

	void RipWing(PlayerPawn mo)
	{
		int k = cur;
		let him = Who(k);
		let sv = Svc("RSQCO_Service");
		if (!sv || !him)
		{
			if (rpStep != -2) { rpStep = -2; rpAt = level.maptime; mo.A_Print("YOUR COMPANION IS NOT HERE: SWITCH HIM ON IN HIS MENU"); }
			else if (level.maptime - rpAt > 245) OpenRoom(k);
			return;
		}
		if (!rpLaid) { rpLaid = true; RpLay(k, mo); }
		for (int i = 0; i < rpMob.Size(); i++) if (rpMob[i] && rpMob[i].health > 0) RpTie(rpMob[i], him, mo);
		if (rpIdle && rpIdle.health > 0) RpTie(rpIdle, him, mo);
		if (k == R_SQUAD) ShTick(mo);                                  // (the holograms, and the squad's plan made plain: arena_show.zs)
		if (k == R_WHO) { RpButtons(mo); if (rpDark && level.maptime - rpDarkAt > 420) RpLights(false); }
		int n = 0;
		while (n < NSTEP[k] && (stepsDone[k] & (1 << n))) n++;
		if (n >= NSTEP[k])
		{
			if (level.maptime - rpAt > 50) OpenRoom(k);
			if (k == R_SQUAD) { if (open[k]) PaTick(mo); else ArTo(0); }      // (the lesson is over: the floor is yours, arena.zs)
			return;
		}
		int s = k * 10 + n;
		if (s != rpStep)
		{
			if (level.maptime < rpNext) return;
			if (k == R_SQUAD && !RpFloor(s)) return;
			if (RpCard(s) != "" && !RpHas(mo, RpCard(s)) && ++rpCardFor < 105) return;      // (his mod hands the orders out once a second)
			rpStep = s; rpAt = level.maptime; rpFrom = rpAt; rpTry = 0; rpPart = 0; rpAims = false; rpCardFor = 0;
			RpClear();
			if (!RipCan(s, mo)) { Log(String.Format("rip %d: not asked here", s)); Step(k, n); rpNext = 0; return; }
			RipBegin(s, mo, him, sv);
			String w = RipSays(s);
			if (w != "") Say(k, w);
			Log(String.Format("rip %d begins", s));
			return;
		}
		if (!RipSee(s, mo, him, sv))
		{
			if (level.maptime - rpFrom < RP_LATE || !RpYours(s)) return;
			Log(String.Format("rip %d: not done in a minute, passed", s));
		}
		Step(k, n);
		Pop(him, C_GOOD, 1.0);
		React(him, "GOOD", C_GOOD);
		Say(k, "");
		rpAt = level.maptime; rpNext = level.maptime + 45;
	}
	// a step that waits for you, with no end of its own
	bool RpYours(int s)
	{
		switch (s)
		{
		case 240: case 241: case 242: case 243: case 244: case 245: case 250: case 251: case 253: case 254: case 264: case 304: return true;
		case 290: case 291: case 292: return rpPart == 0;              // (once it has begun it ends by itself)
		}
		return false;
	}
	// THREE ORDERS ARE PICKED, THEN POINTED, THEN GIVEN WITH THE TRIGGER (Companion aim.zs, 2026-12-29): he says so while one waits
	void RpAim(int k, int s, String w)
	{
		bool on = RpState("aiming") == 1;
		if (on == rpAims) return;
		rpAims = on;
		Say(k, on ? w : RipSays(s));
	}
	// a monster of these rooms does not walk and does not fight; what throws it about still can
	void RpTie(Actor a, Actor him, PlayerPawn mo)
	{
		if (rpStep == 316 || paState == PA_FIGHT) return;                                    // (but for SQUAD TACTICS' last step: that is a fight)
		if (a.pos.z <= a.floorz + 1 && a.vel.Length() < 0.5) a.freezetics = max(a.freezetics, 3);
	}
	// he does one move: he walks to the middle, a monster comes, he does it. rpPart 0 walking, 1 asked, 2 a rest before he tries again. True once it has worked, or he has tried enough
	bool RpShow(String move, String count, String cn, double far, int hp, Actor him, Service sv, bool mine = false)
	{
		int now = level.maptime;
		if (rpPart == 0)
		{
			bool there = sv.GetInt("stage", "", 0, 0, Spot(100 * cur + 1)) == 1;
			if (!there && now - rpAt < 175) return false;
			if (now - rpAt < 20) return false;
			sv.GetInt("stage");
			RpClear();
			RpSet("calm");
			rpN = RpCount(count);
			let a = RpMake(cn, RpNear(him, far, cur), him, hp);
			if (mine) RpMake(cn, RpNear(him, far + 60, cur), him, hp);
			if (a) sv.GetInt("cue", move, 0, 0, a);
			rpPart = 1; rpAt = now;
			return false;
		}
		if (RpCount(count) > rpN) return true;
		if (rpPart == 1 && (sv.GetInt("cued") != 1 || now - rpAt > 300))
		{
			if (++rpTry >= RP_TRIES) { Log(String.Format("rip %d: %s did not come off, passed", rpStep, move)); return true; }
			rpPart = 0; rpAt = now;
		}
		return false;
	}

	void RipBegin(int s, PlayerPawn mo, Actor him, Service sv)
	{
		int k = s / 10;
		Vector2 mid = Spot(100 * k + 1) ? Spot(100 * k + 1).pos.xy : him.pos.xy;
		Vector2 far = Spot(100 * k + 3) ? Spot(100 * k + 3).pos.xy : mid;
		switch (s)
		{
		case 241: rpN = RpCount("shoulder"); break;
		case 243: if (rpIdle && rpIdle.health > 0) rpMob.Push(rpIdle); else RpMake("DoomImp", far, null, 40); rpIdle = null; break;
		case 245: rpN = RpCount("pose"); break;
		case 250: RpSet("match.off"); rpN = RpCount("given"); break;      // (on already: the first pick would only have switched it off)
		case 251: rpN = RpCount("taken"); break;
		case 252: rpN = RpCount("reload"); RpSet("calm"); RpMake("HellKnight", far, him, 4000); RpSet("rounds", 4); break;
		case 253: RpSet("calm"); rpN = RpCount("kills"); RpMake("DoomImp", far + (-90, 0), mo, 200); RpMake("DoomImp", far + (90, 0), mo, 200); break;
		case 254: rpN = RpCount("screen"); break;
		case 261: RpSet("nades", 3); rpN = RpCount("nade"); for (int i = 0; i < 4; i++) RpMake("ZombieMan", far + (-60 + 40 * i, (i & 1) * 34), null, 60); break;
		case 264: RpSet("calm"); RpMake("HellKnight", far, mo, 500); break;
		case 265: rpN = RpCount("five"); RpSet("calm"); RpSet("five"); break;
		case 280: RpHealth(mo, 20); rpN = RpCount("caught"); RpSet("calm"); RpSet("gift"); break;
		case 281: rpN = RpCount("caught"); RpHealth(mo, 100); RpSet("calm"); break;
		case 290: case 291: rpN = RpCount("duel"); if (s == 291) RpHand(mo, "UBQS_Saber"); RpSet("calm"); break;
		case 292: rpN = RpCount("hunt"); FistsOnly(mo, true); GunKit(mo); GunsHand(mo); RpSet("calm"); break;
		case 304: rpN = RpCount("look"); break;
		case 310: RpSet("squad", 1); rpN = RpCount("round"); RpSet("calm"); RpRow(4, "DoomImp", far, mo); break;
		case 311: RpSet("squad", 1); rpN = RpCount("round.yours"); RpSet("calm"); RpRow(4, "DoomImp", far, mo); break;
		case 312: RpSet("squad", 3); rpN = RpCount("round"); RpSet("calm"); break;
		case 313: RpSet("squad", 3); rpN = RpCount("big"); RpSet("calm"); break;
		case 314: RpSet("squad", 3); rpN = RpCount("helped"); RpSet("calm"); break;
		case 315: RpSet("squad", 3); rpN = RpCount("door"); RpSet("calm"); break;
		case 316: RpSet("squad", 3); RpSet("calm"); GunKit(mo); RpWave(0, mo); break;
		case 305: rpN = RpCount("sit"); RpSet("calm"); break;
		}
	}
	// a row of them, awake and after you, that nothing kills till the lesson says so (RpSoft)
	void RpRow(int n, String cn, Vector2 at, PlayerPawn mo) { for (int i = 0; i < n; i++) RpMake(cn, at + ((i - (n - 1) * 0.5) * 56.0, 0), mo, 5000); }
	void RpSoft(int hp) { for (int i = 0; i < rpMob.Size(); i++) if (rpMob[i] && rpMob[i].health > hp) rpMob[i].health = hp; }
	// the floor takes its next shape before the step begins; the last step's bodies go first
	int arSaid;
	bool RpFloor(int s)
	{
		if (arSaid != s) { arSaid = s; RpClear(); Say(R_SQUAD, s == 310 ? "WATCH THE FLOOR" : ""); rpWait = level.maptime + (s == 310 ? 70 : 0); }
		if (level.maptime < rpWait) return false;
		return ArTo(ArShapeOf(s));
	}
	int rpWait;
	// SQUAD TACTICS' FLOOR (owner 2026-12-25 15:02: "a floor comprised of tiny individual platforms, so the whole arena can reconfigure as we need it to. you walk in, empty floor, and then, it raises
	// and changes into what you need it to do"). 19 by 15 platforms, 64 square; a shape is their heights, the south row first: . 0, a 24, b 48, h 72 (a stair up), l 40 cover, c 64 a crate, w 128, p 192.
	// It goes out from the middle as a wave. A platform somebody stands on does not go up past a step: it waits for him, and is left out if he stays.
	const AR_W = 19; const AR_H = 15; const AR_TILE = 64.0; const AR_SPEED = 3.0;
	int arShape, arSince; bool arMoving;
	Array<Sector> arSec; Array<int> arWant, arAt;
	double arBase; TextureID arFlat, arLit;
	static int ArShapeOf(int s) { return s >= 310 && s <= 316 ? s - 309 : 0; }
	static int ArHigh(int c) { return c == 97 ? 24 : c == 98 ? 48 : c == 104 ? 72 : c == 108 ? 40 : c == 99 ? 64 : c == 119 ? 128 : c == 112 ? 192 : 0; }
	bool ArReady()
	{
		if (arSec.Size() == AR_W * AR_H) return true;
		let sw = Spot(100 * R_SQUAD + 8);
		if (!sw) return false;
		arSec.Clear(); arWant.Clear(); arAt.Clear();
		for (int i = 0; i < AR_W * AR_H; i++)
		{
			let s = level.PointInSector(sw.pos.xy + ((i % AR_W + 0.5) * AR_TILE, (i / AR_W + 0.5) * AR_TILE));
			s.Flags |= Sector.SECF_SILENTMOVE;                       // (one sound for all of them, not 285)
			arSec.Push(s); arWant.Push(0); arAt.Push(0);
		}
		arBase = sw.floorz; arFlat = arSec[0].GetTexture(Sector.floor); arLit = TexMan.CheckForTexture("RQY06Q", TexMan.Type_Any);
		return true;
	}
	Vector2 ArMid(int i) { return Spot(100 * R_SQUAD + 8).pos.xy + ((i % AR_W + 0.5) * AR_TILE, (i / AR_W + 0.5) * AR_TILE); }
	// into this shape (0 flat). True once it stands
	bool ArTo(int n)
	{
		static const String SHAPES[] = {
		"..........................l...l.............l.....l.........w...........w......w...........w......ww.........ww.................................................................................p.............p............................ll.ll.........c.............c.....................",
		".....................c.............c.........................w...l.l...w........w.........w.......c...........c..............................................................w.............w.......................w.............w.........................c.........c.......................",
		"..........................l...l........p...............p......ll.....ll..........................ww...........ww..............................................................w...........w......w...........w...........................................c.............c...c...............c.",
		"........................................l...l.....l...l.........................p.........p...........aaaaa..............abbba..............abbba..............abbba..............aaaaa..............................p.........p.........................c.............c.....................",
		".........................................c...........c............................l.....l...........................ll...........ll.........................lll.....lll...................................................................................c...........c......................",
		"....................................................................................................wwww.wwww..........w.......w..........w.......w..........w.......w..........w.......w..........w.......w..........wc.....cw..........wwwwwwwww...........................................",
		"........................................hh...lll.....hh...abh...........hba......w.......w........l...........l..........c...c........c...............c.......l.....l.........p...........p...........lll.........cc.............cc.......c.....c.........l...........l......................",
		".........................................c...........c........l.......l.............c.c..........w.............w..........................ll.....ll......p...............p........c...c..........c...........c.......l.........l..............................w...w.........................."
		};
		if (!ArReady()) return true;
		if (n != arShape)
		{
			arShape = n; arSince = level.maptime; arMoving = true;
			for (int i = 0; i < arSec.Size(); i++)
			{
				arWant[i] = n >= 100 ? arPlan[i] : n > 0 ? ArHigh(SHAPES[n - 1].ByteAt(i)) : 0;      // (100 and over: a floor drawn by arena.zs)
				arAt[i] = level.maptime + int((((i % AR_W) - 9, (i / AR_W) - 7)).Length() * 3.0);
			}
			let m = Spot(100 * R_SQUAD + 3);
			if (m) { m.A_StartSound("plats/pt1_strt", CHAN_BODY, 0, 1.0, ATTN_NORM); m.A_StartSound("plats/pt1_mid", CHAN_ITEM, CHANF_LOOPING, 0.6, ATTN_NORM); }
		}
		return !arMoving;
	}
	void ArTick()
	{
		if (!arMoving || !ArReady()) return;
		int now = level.maptime, left = 0;
		for (int i = 0; i < arSec.Size(); i++)
		{
			let s = arSec[i];
			if (now < arAt[i]) { left++; continue; }
			double z = s.floorplane.ZatPoint(ArMid(i)) - arBase;
			if (abs(z - arWant[i]) < 0.5) { if (arWant[i] == 0 && s.GetTexture(Sector.floor) != arFlat) s.SetTexture(Sector.floor, arFlat); continue; }
			if (s.PlaneMoving(Sector.floor)) { left++; continue; }
			if (arWant[i] > z + 25 && ArOn(i)) { if (now < arSince + 140) left++; else arWant[i] = int(z); continue; }
			if (arWant[i] > 0 && arLit.IsValid()) s.SetTexture(Sector.floor, arLit);
			level.CreateFloor(s, Floor.floorMoveToValue, null, AR_SPEED, arBase + arWant[i]);
			left++;
		}
		if (left > 0) return;
		arMoving = false;
		let m = Spot(100 * R_SQUAD + 3);
		if (m) { m.A_StopSound(CHAN_ITEM); m.A_StartSound("plats/pt1_stop", CHAN_BODY, 0, 1.0, ATTN_NORM); }
		RpSet("floor");
		Log(String.Format("the floor stands in shape %d after %d tics", arShape, now - arSince));
	}
	// is somebody alive on it?
	bool ArOn(int i)
	{
		Vector2 c = ArMid(i);
		let it = BlockThingsIterator.CreateFromPos(c.x, c.y, arBase, 256, 64, false);
		while (it.Next())
		{
			let a = it.thing;
			if (!a || a.health <= 0 || !(a.player || a.bIsMonster || a.bFriendly || a.GetClassName() == 'RSQCO_Marine')) continue;
			if (abs(a.pos.x - c.x) < 32 + a.radius && abs(a.pos.y - c.y) < 32 + a.radius) return true;
		}
		return false;
	}
	// SQUAD TACTICS' fight: they come from the far end, on their own feet, after you
	void RpWave(int n, PlayerPawn mo)
	{
		static const int WX[] = { -300, 300, 0, -80, 80, -420, 420, -560, 560 };
		static const int WY[] = { 340, 340, 300, 420, 420, 420, 420, 200, 200 };         // (from the middle of the row, spot 3)
		static const String W0[] = { "ZombieMan", "ZombieMan", "DoomImp", "ZombieMan", "ZombieMan", "DoomImp", "DoomImp", "Demon", "Demon" };
		static const String W1[] = { "ShotgunGuy", "ShotgunGuy", "HellKnight", "DoomImp", "DoomImp", "ChaingunGuy", "DoomImp", "Demon", "Demon" };
		let sp = Spot(100 * R_SQUAD + 3);
		if (!sp) return;
		for (int i = 0; i < 9; i++)
		{
			String c = n == 0 ? W0[i] : W1[i];
			let a = RpMake(c, sp.pos.xy + (WX[i], WY[i]), mo, 1);
			if (a) { a.health = a.SpawnHealth(); a.freezetics = 0; }
		}
	}
	// one of the squad's moves is seen: then all of you finish them off. what: his counter, want: so many times, plan: lessons.zs "plan"
	bool RpSquad(String what, int want, int plan, String word, int now)
	{
		if (rpPart == 0)
		{
			RpSet("plan", plan);
			if (RpCount(what) >= rpN + want) { rpPart = 1; rpAt = now; Say(cur, word); RpSoft(60); }
			else if (now - rpAt > 1750) { Log(String.Format("rip %d: %s did not come off, passed", rpStep, what)); return true; }
			return false;
		}
		RpSet("plan", 3);
		return !RpAlive() || now - rpAt > 420;
	}
	static void RpHealth(PlayerPawn mo, int h) { mo.health = h; mo.player.health = h; }

	bool RipSee(int s, PlayerPawn mo, Actor him, Service sv)
	{
		int now = level.maptime, since = now - rpAt;
		int k = s / 10;
		switch (s)
		{
		// ---- ORDERS
		case 240:
			if (sv.GetInt("staying") == 1) { if (rpPart == 0) { rpPart = 1; Say(k, "NOW PRESS A ON ME AGAIN"); } return false; }
			return rpPart == 1;
		case 241: return RpCount("shoulder") > rpN;
		case 242:
			if (sv.GetInt("sent") == 1) { rpPart = 1; return false; }
			if (rpPart == 0) RpAim(k, s, "POINT AT THE FLOOR. TRIGGER");
			return rpPart == 1;
		case 243:
			if (RpState("that") == 1) rpPart = 1;
			if (rpPart == 1) return !RpAlive() || since > 700;
			RpAim(k, s, "POINT AT THE MONSTER. TRIGGER");
			if (!RpAlive() && since > 40) RipBegin(s, mo, him, sv);         // (you shot it, or he did)
			return false;
		case 244:
			if (RpState("holdfire") == 1) { if (rpPart == 0) { rpPart = 1; Say(k, "NOW PICK FIRE AT WILL"); } return false; }
			return rpPart == 1;
		case 245: return RpCount("pose") > rpN;
		// ---- HIS GUNS
		case 250: return RpCount("given") > rpN;
		case 251:
			if (RpCount("taken") > rpN) { if (rpGun && !rpGun.bDestroyed && !Inventory(rpGun).owner) rpGun.Destroy(); return true; }
			if ((now % 35) == 0) RpGunLay(k, mo);
			return false;
		case 252: if (!RpAlive()) RipBegin(s, mo, him, sv); return (RpCount("reload") > rpN && since > 175) || since > 1400;
		case 253:
		{
			// one YOU killed: a dead one's target is whoever did it. (It used to count only when he had killed none before you, and he is the faster shot.) One that is gone: more of them than he shot
			int gone = 0;
			for (int i = 0; i < rpMob.Size(); i++) { if (!rpMob[i]) gone++; else if (rpMob[i].health <= 0 && rpMob[i].target == mo) return true; }
			if (gone > RpCount("kills") - rpN) return true;
			if (!RpAlive()) RipBegin(s, mo, him, sv);
			return false;
		}
		case 254: return RpCount("screen") > rpN;
		// ---- TEAMWORK
		case 260:
			if (!RpAlive())
			{
				if (rpPart > 0 && (RpCount("call") > rpN || rpPart > 2)) return true;
				if (since < 30) return false;
				// behind you: of the room's far places the one most at your back
				Actor best = null; double most = 0;
				for (int i = 3; i <= 6; i++)
				{
					let sp = Spot(100 * k + i);
					double off = sp ? abs(mo.DeltaAngle(mo.angle, mo.AngleTo(sp))) : 0;
					if (sp && mo.Distance2D(sp) > 100 && off > most) { most = off; best = sp; }
				}
				if (!best) return true;
				rpN = RpCount("call"); RpSet("calm"); RpSet("call");
				RpMake("DoomImp", best.pos.xy, mo, 90);
				rpPart++;
			}
			return false;
		case 261:
			if (RpCount("nade") <= rpN) RpAim(k, s, "POINT AT THEM. TRIGGER");
			if (!RpAlive() && RpCount("nade") <= rpN) RipBegin(s, mo, him, sv);
			return RpCount("nade") > rpN && (!RpAlive() || since > 1050) || since > 4200;
		case 262:
			if (rpPart == 1) rpN2 = max(rpN2, RpCount("headlock.yours"));
			if (since == 1 && rpTry == 0 && rpPart == 0) rpN2 = RpCount("headlock.yours");
			if (RpCount("headlock.yours") > rpN2 - (rpPart == 1 ? 0 : 0) && rpPart == 2) return true;
			if (rpPart < 2) { if (RpShow("headlock", "headlock", "DoomImp", 48, 60, him, sv)) { if (rpTry >= RP_TRIES) return true; rpPart = 2; rpAt = now; rpN2 = RpCount("headlock.yours"); } return false; }
			if (!RpAlive()) return true;
			if (since > 230) { rpPart = 0; rpAt = now; if (++rpTry >= RP_TRIES) return true; }
			return false;
		case 263:
			if (rpPart < 2) { if (RpShow("upper", "upper", "DoomImp", 46, 60, him, sv)) { if (rpTry >= RP_TRIES) return true; rpPart = 2; rpAt = now; } return false; }
			if (!RpAlive()) return true;
			if (since > 105) { rpPart = 0; rpAt = now; if (++rpTry >= RP_TRIES) return true; }
			return false;
		case 264:
			if (rpPart == 0) for (int i = 0; i < rpMob.Size(); i++) if (rpMob[i] && rpMob[i].health == 1) { rpPart = 1; Say(k, "I LEAVE YOU THE LAST SHOT"); }
			return !RpAlive();
		case 265:
			if (since % 350 == 349) RpSet("five");
			return RpCount("five") > rpN || since > 2100;
		// ---- HIS TOYS
		case 270:
			if (rpTry < 10) { if (!RpShow("saw", "saw", "HellKnight", 230, 500, him, sv)) return false; rpTry = 10; rpPart = 0; rpAt = now; Say(k, "AND THE SHIELD ITSELF"); return false; }
			if (rpTry == 10) rpTry = 11;
			return RpShow("bash", "bash", "DoomImp", 48, 300, him, sv) || since > 700;
		case 271: return RpShow("nade", "nade", "ZombieMan", 330, 60, him, sv);
		case 272: return RpShow("hookkick", "hookkick", "DoomImp", 260, 300, him, sv);
		case 273:
			if (rpTry < 10)
			{
				if (RpCan("whip") && !RpShow("whip", "whip", "DoomImp", 84, 300, him, sv)) return false;
				rpTry = 10; rpPart = 0; rpAt = now; Say(k, "THE SABER");
				return !RpCan("saber");
			}
			if (rpTry == 10) rpTry = 11;
			return RpShow("saber", "saber", "DoomImp", 48, 300, him, sv) || since > 700;
		case 274: return RpShow("upper", "upper", "DoomImp", 46, 300, him, sv);
		case 275:
			GdgGive(mo);
			return RpShow("mine", "mine", "DoomImp", 170, 200, him, sv, true);
		// ---- YOUR BACKUP
		case 280:
			if (mo.health > 20 && RpCount("caught") <= rpN) RpHealth(mo, 20);
			if (since % 140 == 139) RpSet("gift");
			if (since > 1050) { RpHealth(mo, 100); return true; }
			return RpCount("caught") > rpN;
		case 281:
		{
			let w = mo.player.ReadyWeapon;
			if (!w || !w.AmmoType1) return since > 1050;
			if (since < 25) return false;
			if (RpCount("caught") <= rpN) { mo.TakeInventory(w.AmmoType1, 9999); if (since % 140 == 30) RpSet("gift", 1); return since > 1400; }
			let am = mo.FindInventory(w.AmmoType1); if (am) am.Amount = max(am.Amount, am.MaxAmount / 2);
			return true;
		}
		case 282:
			if (rpPart == 0)
			{
				if (since < 30) return false;
				let sp = Spot(100 * k + 3);
				let a = RpMake("DoomImp", sp ? sp.pos.xy : RpNear(him, 200, k), him, 60);
				if (a && RpSet("down", 0, a) == 1) rpPart = 1;
				else { RpClear(); return since > 210; }
				return false;
			}
			return sv.GetInt("down") == 0;
		case 283:
		{
			let sm = Svc("RSQSM_Service");
			if (rpPart == 0)
			{
				if (since < 35) return false;
				if (sm && sm.GetInt("down.friend", "", mo.PlayerNumber(), 0, him) == 1) { rpPart = 1; rpN = RpCount("rescue"); rpAt = now; }
				else if (since > 210) return true;
				return false;
			}
			return sm.GetInt("down", "", mo.PlayerNumber(), 0, null) != 1 && since > 10;
		}
		// ---- VERSUS
		case 290: case 291: case 292:
		{
			bool on = RpState("duel") == 1;
			if (rpPart == 0)
			{
				if (!on) return false;
				rpPart = 1; rpAt = now; Say(k, s == 292 ? "HIDE. I AM COMING" : "THREE SECONDS");
			}
			if (on)
			{
				RpSet(rpTry == 0 ? "play" : ""); rpTry = 1;             // (nobody is hurt in here)
				if (RpState("duel.live") == 1 && rpPart == 1) { rpPart = 2; Say(k, s == 291 ? "BLADE UP" : s == 292 ? "" : "FIGHT"); }
				if (since > 35 * 150) RpSet("duel.off");
				return false;
			}
			if (rpPart == 2) return true;
			rpPart = 0; rpTry = 0; Say(k, RipSays(s));               // (called off before it began)
			return false;
		}
		// ---- SQUAD TACTICS
		case 310: return RpSquad("round", 1, 1, "NOW WE BOTH SHOOT", now);
		case 311: return RpSquad("round.yours", 1, 2, "I HAVE THE FRONT", now);
		case 312:
			if (rpPart == 0 && rpMob.Size() == 0)
			{
				if (RpCount("men") < 3 && since < 210) return false;
				if (RpCount("men") < 2) return true;
				rpAt = now; RpRow(6, "DoomImp", Spot(100 * k + 3) ? Spot(100 * k + 3).pos.xy : mo.pos.xy, mo);
				return false;
			}
			return RpSquad("round", min(2, RpCount("men") - 1), 1, "ONE EACH SIDE", now);
		case 313:
			if (rpPart == 0)
			{
				if (RpCount("men") < 3 && since < 210) return false;
				rpPart = 1; rpAt = now;
				RpMake("BaronOfHell", Spot(100 * k + 3) ? Spot(100 * k + 3).pos.xy : mo.pos.xy, mo, 2000);
				return false;
			}
			RpSet("plan", 3);
			{ let big = RpAlive(); if (rpPart == 1 && big && big.health == 1) { rpPart = 2; Say(k, "THE LAST SHOT IS YOURS"); } }
			return !RpAlive() || since > 1400;
		case 314:
			RpSet("plan", 4);
			if (rpPart == 0)
			{
				if (since < 35 || (RpCount("men") < 3 && since < 210)) return false;
				if (RpCount("men") < 3 || since > 420) return true;
				// not beside you: whoever is near you is yours to get up
				Actor at = null; double most = 160;
				for (int i = 4; i <= 6; i++) { let sp = Spot(100 * k + i); if (sp && mo.Distance2D(sp) > most) { most = mo.Distance2D(sp); at = sp; } }
				if (at && RpSet("mate.down", 0, at) == 1) { rpPart = 1; rpAt = now; }
				return false;
			}
			if (RpCount("helped") > rpN) return true;
			if (since > 700) { RpSet("mate.up"); return true; }       // (you got him up yourself, or nobody found a way)
			return false;
		case 315:
		{
			RpSet("plan", 5);
			let sp = Spot(100 * k + 7);                               // (the middle of the doorway)
			if (!sp) return true;
			if (rpPart == 0)
			{
				if (RpCount("door") > rpN && mo.Distance2D(sp) < 260) { rpPart = mo.pos.y < sp.pos.y ? 1 : 2; rpAt = now; Say(k, "NOW GO IN"); }
				return since > 4200;
			}
			return (rpPart == 1 ? mo.pos.y > sp.pos.y + 90 : mo.pos.y < sp.pos.y - 90) || since > 1400;
		}
		case 316:
			if (RpAlive()) return since > 35 * 180;                   // (one stuck somewhere keeps nobody)
			if (rpPart == 0) { rpPart = 1; rpAt = now; Say(k, "MORE OF THEM"); return false; }
			if (rpPart == 1) { if (!ArTo(8) || since < 70) return false; rpPart = 2; rpAt = now; RpClear(); GunKit(mo); RpWave(1, mo); return false; }
			return true;
		// ---- WHO HE IS
		case 304: return RpCount("look") > rpN;
		case 305:
			if (rpPart == 0)
			{
				if (mo.vel.Length() < 0.5 && since > 35 && since % 20 == 0) RpSet("sit");
				if (RpCount("sit") > rpN) { rpPart = 1; Say(k, "NOW WALK OFF"); }
				return since > 1400;
			}
			return RpState("sitting") != 1;
		}
		return false;
	}
	void GdgGive(PlayerPawn mo)
	{
		// (he sets a mine only of a kind you carry)
		let gs = Svc("RSQGA_Service");
		if (gs && gs.GetInt("count", "RSQGA_Mine", 0, 0, mo) <= 0) Give(mo, "RSQGA_Mine");
	}

	// ---- WHO HE IS: four buttons in the west wall (line ids 1100 to 1103), pressed with a hand or with Use. What you pick stays picked
	static const String RPCV[] = { "rsqco_outfit", "rsqco_person", "rsqco_squad" };
	static const String RPVAL[] = { "RSQCO_Outfit", "RSQCO_Person", "RSQCO_Squad" };
	bool RpPressed(int lid, PlayerPawn mo)
	{
		let it = level.CreateLineIdIterator(lid);
		int i = it.Next();
		if (i < 0) return false;
		Line l = level.lines[i];
		Vector2 at = (l.v1.p + l.v2.p) * 0.5;
		Sector sec = l.frontsector;
		double z = (sec.floorplane.ZatPoint(sec.centerspot) + sec.ceilingplane.ZatPoint(sec.centerspot)) * 0.5;
		if (mo.OverrideAttackPosDir)
			for (int h = 0; h < 2; h++) { Vector3 p = h == 0 ? mo.AttackPos : mo.OffhandPos; if ((p.xy - at).Length() <= 14 && abs(p.z - z) <= 14) return true; }
		return (mo.player.cmd.buttons & BT_USE) && (mo.pos.xy - at).Length() < 56 && abs(mo.DeltaAngle(mo.angle, atan2(at.y - mo.pos.y, at.x - mo.pos.x))) < 24;
	}
	void RpButtons(PlayerPawn mo)
	{
		for (int b = 0; b < 4; b++)
		{
			if (!RpPressed(1100 + b, mo)) { rpButton[b] = 0; continue; }
			if (++rpButton[b] != 4) continue;
			mo.A_StartSound("switches/normbutn", CHAN_AUTO);
			if (b == 3) { RpLights(!rpDark); React(Who(cur), rpDark ? "MY LAMP" : "LIGHTS ON", C_GOOD); if (rpDark) Step(cur, 3); continue; }
			let c = CVar.FindCVar(RPCV[b]);
			if (!c) continue;
			int n = OptionValues.GetCount(RPVAL[b]), at = -1;
			for (int i = 0; i < n; i++) if (int(OptionValues.GetValue(RPVAL[b], i)) == c.GetInt()) at = i;
			if (n <= 0) continue;
			at = (at + 1) % n;
			c.SetInt(int(OptionValues.GetValue(RPVAL[b], at)));
			String w = OptionValues.GetText(RPVAL[b], at);
			React(Who(cur), w.MakeUpper(), C_GOOD, 2.0);
			Log(String.Format("rip: %s is now %s", RPCV[b], w));
			Step(cur, b);
		}
	}
}
