// THE TRAINING HALL: RIP'S WING, rooms 24 to 30 (owner 2026-12-24 18:51: "we need a dedicated training room for the companion, we have one, but it needs to cover all of his features, you know?
// there are a absolute ton of them"). ORDERS, HIS GUNS, TEAMWORK, HIS TOYS, YOUR BACKUP, VERSUS, WHO HE IS. The boards' words: tools/classroom/room_rip.py. Each room's second board says what he
// does by himself, which no lesson can ask of him.
// A room does its steps in order, one at a time: RipBegin sets one up, RipSee looks whether it is done, both by number (room * 10 + step). He is asked through RSQCO_Service: his counters
// ("n"), his state ("state"), one move of his at one monster ("cue"), a thing made ready ("set"). All of it is Companion/zscript/rsqco/lessons.zs.
// NOBODY IS KEPT: a step whose mod is not loaded is passed (RipCan), one of his own that does not come off is shown again and passed after RP_TRIES, and the skip button passes a room.
extend class RSQCT_Classes
{
	const R_ORDERS = 24; const R_HISGUNS = 25; const R_TEAM = 26; const R_TOYS = 27; const R_BACKUP = 28; const R_VERSUS = 29; const R_WHO = 30;
	const RP_TRIES = 4;
	static bool RipRoom(int k) { return k == R_RIP || k >= R_ORDERS; }
	int rpStep, rpAt, rpTry, rpPart, rpN, rpN2, rpNext;      // the step (room * 10 + n, -1 none), the tic it began, how often he has tried, how far it is, his counters as it began
	Array<Actor> rpMob;
	Actor rpGun;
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
		case 240: return "PRESS A ON ME, TWO TIMES, SLOWLY";
		case 241: return "HAND ON MY SHOULDER";
		case 242: return "PICK: GO WHERE I POINT";
		case 243: return "PICK: THAT ONE";
		case 244: return "PICK: HOLD FIRE. THEN AGAIN";
		case 245: return "PHOTO: BOTH FISTS UP";
		case 250: return "PICK: USE THIS";
		case 251: return "HOLD THAT GUN OUT TO ME";
		case 252: return "WATCH THE NUMBERS ON MY GUN";
		case 253: return "I TAKE THIS ONE. YOU TAKE THAT ONE";
		case 254: return "PRESS A ON ME TWICE, FAST";
		case 260: return "TWO BUZZES: BEHIND YOU";
		case 261: return "AIM AT THEM. PICK: FRAG OUT";
		case 262: return "SHOOT THE ONE I HOLD";
		case 263: return "SHOOT IT IN THE AIR";
		case 264: return "SHOOT IT ONCE, THEN WATCH ME";
		case 265: return "UP HIGH";
		case 280: return "YOU ARE HURT. CATCH";
		case 281: return "YOU ARE EMPTY. CATCH";
		case 282: return "KILL WHAT GOT ME";
		case 283: return "HOLD ON. I GOT YOU";
		case 290: return "PICK: 1 V 1";
		case 291: return "SABER OUT. PICK: 1 V 1";
		case 292: return "PICK: HUNT ME. THEN HIDE";
		case 300: return "NEW OUTFIT: THE FIRST BUTTON";
		case 301: return "NEW CHARACTER: THE NEXT ONE";
		case 302: return "MORE OF US: THE NEXT ONE";
		case 303: return "LIGHTS OUT: THE LAST ONE";
		case 304: return "LOOK AT YOUR OFF WRIST";
		case 305: return "STAND STILL A MOMENT";
		}
		return "";
	}
	// what a step needs that may not be there
	bool RipCan(int s, PlayerPawn mo)
	{
		bool vr = mo.player.PlayInVR && mo.OverrideAttackPosDir;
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
		if (bd) { if (cn == "DoomImp") cn = "Imp"; else if (cn == "ZombieMan") cn = "RifleZombie"; else if (cn == "HellKnight") cn = "HellKnight2"; }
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
		rpStep = -1; RpClear(); rpGun = null;
		FistsOnly(mo, true);
		if (k == R_HISGUNS || k == R_TEAM || k == R_BACKUP || k == R_VERSUS) { GunKit(mo); GunsHand(mo); }
		RpSet("calm");
	}
	void RipLeave(int k, PlayerPawn mo)
	{
		let sv = Svc("RSQCO_Service");
		if (sv) { sv.GetInt("cue", ""); sv.GetInt("stage"); }
		RpSet("duel.off"); RpSet("calm");
		RpClear();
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
	bool RipBare(int k) { return !open[k] && !dark[k] && (k == R_VERSUS || k == R_BACKUP); }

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
		for (int i = 0; i < rpMob.Size(); i++) if (rpMob[i] && rpMob[i].health > 0) RpTie(rpMob[i], him, mo);
		if (k == R_WHO) { RpButtons(mo); if (rpDark && level.maptime - rpDarkAt > 420) RpLights(false); }
		int n = 0;
		while (n < NSTEP[k] && (stepsDone[k] & (1 << n))) n++;
		if (n >= NSTEP[k]) { if (level.maptime - rpAt > 50) OpenRoom(k); return; }
		int s = k * 10 + n;
		if (s != rpStep)
		{
			if (level.maptime < rpNext) return;
			rpStep = s; rpAt = level.maptime; rpTry = 0; rpPart = 0;
			RpClear();
			if (!RipCan(s, mo)) { Log(String.Format("rip %d: not asked here", s)); Step(k, n); rpNext = 0; return; }
			RipBegin(s, mo, him, sv);
			String w = RipSays(s);
			if (w != "") Say(k, w);
			Log(String.Format("rip %d begins", s));
			return;
		}
		if (!RipSee(s, mo, him, sv)) return;
		Step(k, n);
		Pop(him, C_GOOD, 1.0);
		React(him, "GOOD", C_GOOD);
		Say(k, "");
		rpAt = level.maptime; rpNext = level.maptime + 45;
	}
	// a monster of these rooms does not walk and does not fight; what throws it about still can
	void RpTie(Actor a, Actor him, PlayerPawn mo)
	{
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
		case 243: RpMake("DoomImp", far, null, 160); break;
		case 245: rpN = RpCount("pose"); break;
		case 250: rpN = RpCount("given"); break;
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
		case 305: rpN = RpCount("sit"); RpSet("calm"); break;
		}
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
			if (sv.GetInt("staying") == 1) { if (rpPart == 0) { rpPart = 1; Say(k, "AND AGAIN"); } return false; }
			return rpPart == 1;
		case 241: return RpCount("shoulder") > rpN;
		case 242:
			if (sv.GetInt("sent") == 1) { rpPart = 1; return false; }
			return rpPart == 1;
		case 243:
			if (RpState("that") == 1) rpPart = 1;
			if (rpPart == 1) return !RpAlive() || since > 700;
			if (!RpAlive() && since > 40) RipBegin(s, mo, him, sv);         // (you shot it, or he did)
			return false;
		case 244:
			if (RpState("holdfire") == 1) { if (rpPart == 0) { rpPart = 1; Say(k, "NOW: FIRE AT WILL"); } return false; }
			return rpPart == 1;
		case 245: return RpCount("pose") > rpN;
		// ---- HIS GUNS
		case 250: return RpCount("given") > rpN;
		case 251:
			if (RpCount("taken") > rpN) { if (rpGun && !rpGun.bDestroyed && !Inventory(rpGun).owner) rpGun.Destroy(); return true; }
			if ((now % 35) == 0 && (!rpGun || rpGun.bDestroyed || Inventory(rpGun).owner))
			{
				let sp = Spot(100 * k + 4);
				class<Actor> gc = RpOther();
				if (sp && gc && mo.Distance2D(sp) > 60) { rpGun = Actor.Spawn(gc, sp.pos, NO_REPLACE); if (rpGun) rpGun.ClearCounters(); }
			}
			return false;
		case 252: if (!RpAlive()) RipBegin(s, mo, him, sv); return (RpCount("reload") > rpN && since > 175) || since > 1400;
		case 253:
			for (int i = 0; i < rpMob.Size(); i++) if ((!rpMob[i] || rpMob[i].health <= 0) && RpCount("kills") <= rpN) return true;
			if (!RpAlive()) RipBegin(s, mo, him, sv);
			return false;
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
