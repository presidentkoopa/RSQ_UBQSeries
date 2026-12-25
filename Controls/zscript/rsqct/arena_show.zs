// SQUAD TACTICS' HOLOGRAMS, PUZZLES AND SHOW (owner 2026-12-25: "all overseen by a holograph form from on high"; "they can be puzzles or tell me where to stand. as long as it's informative for
// demonstration and learning about the guy and what he can do, all of it, the combat and squad stuff can be fun turned to 11"). Nothing here is new art:
//   THE HOLOGRAMS     RSQ Gadgets' own (its RSQGA_Holo: RSQ Avatar's marine in the Hologram outfit's cyan), found by name. Without Gadgets the words hang in the air alone
//   THE WORDS, POPS   RSQ Visual Rewards ("word.hold", "word", "pop", "toast", and "beam" for the big one of a wave)
//   THE FLOOR'S LIGHT RSQ Glow In The Dark ("event.flare" a platform, "event.wave")
// ONE HANGS OVER THE FLOOR, turned to you, and says what the squad has just begun to do. ONE STANDS WHERE YOU SHOULD STAND: walk into it. Every marine who has a part in the plan has a word over
// him and leaves lit platforms behind him in that part's colour (RSQCO_Service "man" and "role").
// PUZZLE (arena.zs kind 3): plates and gates. A gate is down only while somebody stands on the plate before it, and it is done when every plate is held at once: that takes his orders, GO WHERE I
// POINT and STAY. MOVES (kind 4): he does everything he can with what you have loaded, one after another, each with its name.
// Every number here is this lane's own.
class RSQCT_ArMark : Actor              // nothing to see: a word hangs on it
{
	Default { Radius 1; Height 40; Health 1000; +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTONAUTOMAP +DONTSPLASH }
	States { Spawn: TNT1 A -1; Stop; }
}
extend class RSQCT_Classes
{
	const SH_CYAN = 0x40E0FF;
	Actor shUp, shHere;                 // the one over the floor, the one where you should stand
	String shUpSaid, shHereSaid;
	int shUpTill, shHereAt, shHereDone; // till when the upper one's word stays (0: till it is changed); the platform the other is on, and the last one you reached (platform + 1, 0 none)
	int shRole[3];
	int shStep, shSide, shSide2;                 // the lesson's step the figure was last put out for, and the side it picked
	Array<Actor> shMark;

	// ---- the tools
	Actor ShHolo(Vector3 at, double yaw)
	{
		String cn = "RSQGA_Holo";
		class<Actor> c = cn;
		if (!c) c = "RSQCT_ArMark";
		let a = Actor.Spawn(c, at, NO_REPLACE);
		if (a) a.angle = yaw;
		return a;
	}
	void ShHold(Actor a, String was, String txt, int rgb, double size)
	{
		let vr = Svc("RSQVR_Service");
		if (was == txt) return;
		if (!vr) { let mo = Player(); if (mo && txt != "") mo.A_Print(Hand(txt)); return; }
		if (!a) return;
		if (was != "") vr.GetInt("word.clear", Hand(was), 0, 0, a);
		if (txt != "") vr.GetInt("word.hold", Hand(txt), rgb, size, a);
	}
	// what the one over the floor says, for so many tics (0: till something else is said)
	void ShSay(String txt, int tics = 0)
	{
		ShHold(shUp, shUpSaid, txt, SH_CYAN, 1.0);
		shUpSaid = txt; shUpTill = tics > 0 ? level.maptime + tics : 0;
	}
	void ShLight(int tile, int rgb)
	{
		let gd = Svc("RSQGD_Service");
		if (gd && tile >= 0 && tile < arSec.Size()) gd.GetInt("event.flare", "", arSec[tile].Index(), rgb, null);
	}
	Vector3 ShOn(int tile) { return (ArMid(tile), arBase + arWant[tile]); }
	// the flat platform nearest to this one
	int ShFlat(int c, int r)
	{
		int best = r * AR_W + c, most = 100000;
		for (int i = 0; i < AR_W * AR_H; i++)
		{
			if (arWant[i] != 0) continue;
			int dx = i % AR_W - c, dy = i / AR_W - r, far = dx * dx + dy * dy;
			if (far < most) { most = far; best = i; }
		}
		return best;
	}

	// STAND HERE: a hologram on that platform, till you walk into it. -1: nowhere. Asked every tic
	void ShStand(int tile, String txt, PlayerPawn mo)
	{
		if (tile < 0 || shHereDone == tile + 1)
		{
			if (tile < 0) shHereDone = 0;
			if (shHere) { shHere.Destroy(); shHere = null; }
			shHereSaid = ""; shHereAt = -1;
			return;
		}
		if (!shHere || shHereAt != tile)
		{
			if (shHere) shHere.Destroy();
			let far = Spot(100 * R_SQUAD + 3);
			shHere = ShHolo(ShOn(tile), 90);
			if (shHere && far && shHere.Distance2D(far) > 32) shHere.angle = shHere.AngleTo(far);
			shHereAt = tile; shHereSaid = ""; shHereDone = 0;
			Pop(shHere, SH_CYAN, 1.0);
		}
		if (shHereSaid != txt) { ShHold(shHere, shHereSaid, txt, SH_CYAN, 0.8); shHereSaid = txt; }
		if (level.maptime % 18 == 0) ShLight(tile, SH_CYAN);
		if ((mo.pos.xy - ArMid(tile)).Length() < 36) { Pop(shHere, C_GOOD, 1.5); ShLight(tile, C_GOOD); shHereDone = tile + 1; }
	}

	void ShMarksOff() { for (int i = 0; i < shMark.Size(); i++) if (shMark[i]) shMark[i].Destroy(); shMark.Clear(); }
	void ShStop()
	{
		if (shUp) shUp.Destroy();
		if (shHere) shHere.Destroy();
		shUp = null; shHere = null; shUpSaid = ""; shHereSaid = ""; shHereDone = 0; shHereAt = -1; shUpTill = 0;
		ShMarksOff();
		for (int i = 0; i < 3; i++) shRole[i] = 0;
	}

	// ---- the squad's plan, for everybody to see. The parts are squad.zs SQ_GO 1 to SQ_REAR 9
	static String ShPart(int role)
	{
		static const String T[] = { "", "GOING ROUND", "AT THEIR SIDE", "COMING BACK", "HOLDING", "AT THE DOOR", "GETTING HIM UP", "ON GUARD", "FALLING BACK", "COVERING" };
		return role > 0 && role < 10 ? T[role] : "";
	}
	static String ShWhy(int role)
	{
		static const String T[] = { "", "ONE GOES ROUND, THE REST KEEP FIRING", "SHOT FROM TWO SIDES", "", "THEY HOLD THE FRONT. YOU GO ROUND", "BOTH SIDES OF THE DOORWAY. YOU GO FIRST",
			"ONE GETS HIM UP", "ANOTHER STANDS OVER THEM", "THEY RUN PAST YOU BY TURNS", "THE REST COVER HIM" };
		return role > 0 && role < 10 ? T[role] : "";
	}
	static int ShHue(int role)
	{
		static const int T[] = { 0, 0xFF8020, 0xFF3030, 0xA0A0A0, 0x4090FF, 0xC060FF, 0x40FF40, 0x40FFFF, 0xFFE040, 0x4090FF };
		return role > 0 && role < 10 ? T[role] : 0xFFFFFF;
	}
	Actor ShMan(int n) { let sv = Svc("RSQCO_Service"); return sv ? Actor(sv.GetObject("man", "", n)) : null; }

	// once a tic in this room, the lesson and what comes after it (room_rip.zs RipWing)
	void ShTick(PlayerPawn mo)
	{
		if (!ArReady()) return;
		int now = level.maptime;
		if (!shUp)
		{
			let s = arSec[7 * AR_W + 9];
			double top = s.ceilingplane.ZatPoint(ArMid(7 * AR_W + 9));
			shUp = ShHolo((ArMid(7 * AR_W + 9), max(arBase + 60, min(arBase + 200, top - 90))), 270);       // (over a pillar, 192, and its words under the ceiling)
			shUpSaid = "";
		}
		if (shUp) shUp.angle = shUp.AngleTo(mo);
		if (shUpTill > 0 && now > shUpTill) ShSay("");
		let sv = Svc("RSQCO_Service");
		for (int n = 0; sv && n < 3; n++)
		{
			let a = ShMan(n);
			int role = a ? max(0, sv.GetInt("role", "", 0, 0, a)) : 0;
			if (role != shRole[n])
			{
				shRole[n] = role;
				if (role > 0)
				{
					React(a, ShPart(role), ShHue(role), 1.6);
					Pop(a, ShHue(role), 0.8);
					if (ShWhy(role) != "" && paState != PA_PUZZLE && paState != PA_SHOW) ShSay(ShWhy(role), 140);
				}
			}
			if (role > 0 && now % 6 == n * 2) ShLight(PaTile(a.pos.xy), ShHue(role));
		}
		if (!open[R_SQUAD]) ShLesson(mo);
	}
	// where to stand for each step of the lesson
	void ShLesson(PlayerPawn mo)
	{
		if (rpStep != shStep) { shStep = rpStep; shSide = -1; shHereDone = 0; }
		int at = -1;
		String w = "STAND HERE";
		if (!arMoving) switch (rpStep)
		{
		case 310: case 312: case 313: if (rpPart == 0 || rpStep == 313) at = ShFlat(9, 1); break;
		case 311:
			// round their side in two goes: out to the wall, then on behind them. (Rip follows a little before he holds: a place level with them is not round enough of him, rig a2)
			if (rpPart != 0) break;
			if (shSide < 0) { Vector2 m = ArMid(9); shSide = ShFlat(mo.pos.x < m.x ? 1 : 17, 6); shSide2 = ShFlat(mo.pos.x < m.x ? 3 : 15, 12); }
			if (shHereDone == shSide + 1) shSide = shSide2;
			at = shSide; w = "GO ROUND TO HERE";
			break;
		case 315: at = rpPart == 0 ? ShFlat(9, 4) : ShFlat(9, 8); if (rpPart != 0) w = "NOW IN HERE"; break;
		}
		ShStand(at, w, mo);
	}

	// ==== PUZZLE
	int pzPlate[3], pzGate[2], pzPlates, pzHeld, pzWon;
	static bool PzOver(Actor a, Vector2 mid) { return a && a.health > 0 && abs(a.pos.x - mid.x) <= AR_TILE * 1.5 && abs(a.pos.y - mid.y) <= AR_TILE * 1.5; }
	bool PzOn(int plate, PlayerPawn mo)
	{
		Vector2 mid = ArMid(pzPlate[plate]);
		if (PzOver(mo, mid)) return true;
		for (int n = 0; n < 3; n++) if (PzOver(ShMan(n), mid)) return true;
		return false;
	}
	// two plates and a gate, then three plates and two gates (with three marines)
	void PzPlan()
	{
		pzPlates = pzWon > 0 && RpCount("men") >= 3 ? 3 : 2;
		pzHeld = 0;
		for (int p = 0; p < pzPlates; p++)
		{
			int r = p == 0 ? 4 : pzPlates == 2 ? 10 : p == 1 ? 8 : 12, c = random[RSQCT_Arena](2, AR_W - 3);
			// (far from the gate you came by, and from the next)
			if (p > 0) for (int n = 0; n < 40 && abs(c - pzGate[p - 1] % AR_W) < 5; n++) c = random[RSQCT_Arena](2, AR_W - 3);
			pzPlate[p] = r * AR_W + c;
			for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) arPlan[(r + y) * AR_W + c + x] = 8;
			if (p == pzPlates - 1) break;
			int g = c;
			while (abs(g - c) < 5) g = random[RSQCT_Arena](1, AR_W - 2);
			int row = p == 0 ? 6 : 10;
			for (int x = 0; x < AR_W; x++) arPlan[row * AR_W + x] = 128;
			pzGate[p] = row * AR_W + g;
		}
	}
	void PzGateTo(int tile, int high)
	{
		if (arWant[tile] == high) return;
		arWant[tile] = high; arPlan[tile] = high;
		arAt[tile] = level.maptime; arSince = level.maptime; arMoving = true;
	}
	// told to stay beside a plate, he steps onto it (rig e2: he stood one platform off it for two minutes)
	void PzStep(PlayerPawn mo)
	{
		let sv = Svc("RSQCO_Service");
		for (int n = 0; sv && n < 3; n++)
		{
			let a = ShMan(n);
			if (!a || sv.GetInt("stays", "", 0, 0, a) != 1) continue;
			int best = -1; double least = AR_TILE * 4.0;
			bool on = false;
			for (int p = 0; p < pzPlates; p++)
			{
				Vector2 mid = ArMid(pzPlate[p]);
				if (PzOver(a, mid)) on = true;
				bool taken = false;
				for (int k = 0; k < 3; k++) { let o = ShMan(k); if (k != n && PzOver(o, mid)) taken = true; }
				double far = (a.pos.xy - mid).Length();
				if (!taken && far < least) { least = far; best = p; }
			}
			if (on || best < 0) continue;
			let m = Actor.Spawn("RSQCT_ArMark", ShOn(pzPlate[best]), NO_REPLACE);
			if (m) { Log(String.Format("arena: marine %d steps onto plate %d: %d", n, best + 1, RpSet("post", n, m))); m.Destroy(); }
		}
	}
	void PzTick(PlayerPawn mo)
	{
		int now = level.maptime, held = 0, next = -1;
		for (int p = 0; p < pzPlates; p++)
		{
			bool on = PzOn(p, mo);
			if (on) held++; else if (next < 0) next = p;
			if (p < pzPlates - 1) PzGateTo(pzGate[p], on ? 0 : 128);
			if (now % 14 == p * 4) for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) ShLight(pzPlate[p] + y * AR_W + x, on ? C_GOOD : 0xFF8020);
			if (p < pzPlates - 1 && now % 20 == 0) ShLight(pzGate[p], on ? C_GOOD : 0xFF3030);
		}
		ShStand(next < 0 ? -1 : pzPlate[next], "SOMEBODY HERE", mo);
		if (now % 35 == 17) PzStep(mo);
		String w = held == 0 ? "A GATE OPENS WHILE ITS PLATE IS HELD" : pzPlates == 2 ? "RIP: GO WHERE I POINT. YOU: THE OTHER" : "SEND RIP. TELL ONE TO STAY. YOU: THE LAST";
		if (shUpSaid != w) ShSay(w);
		pzHeld = held == pzPlates ? pzHeld + 1 : 0;
		bool late = now - paAt > PA_LONG;
		if (pzHeld < 20 && !late) return;
		Log(String.Format("arena: puzzle %d %s after %d tics", pzWon + 1, late ? "passed, not done," : "done", now - paAt));
		pzWon++;
		ShStand(-1, "", mo);
		ShCheer(mo, late ? "" : "PUZZLE DONE");
		RpSet("calm");
		for (int n = 1; n < 3; n++) { let a = ShMan(n); if (a) RpSet("come", 0, a); }
		if (pzWon >= 3) { pzWon = 0; PaChoose(mo); return; }
		// flat again, till you are back at the south end: the next one's gates would shut you off from its first plate
		PaClear(); PaKeep(mo);
		paPlans++; paState = PA_BACK;
		ShSay("BACK TO THE START");
	}
	void PzBack(PlayerPawn mo)
	{
		if (arMoving) return;
		ShStand(ShFlat(9, 1), "BACK HERE", mo);
		Vector2 edge = ArMid(PA_FLAT * AR_W);
		if (mo.pos.y > edge.y - AR_TILE * 0.5 - mo.radius) return;
		ShStand(-1, "", mo);
		paState = PA_RISE; paAt = level.maptime;
		PaPlan(3, mo);
	}

	// ==== MOVES: each thing he can do, by HIS TOYS' own way of showing it (RpShow)
	int svNow, svWait;
	const SV_MOVES = 9;
	void SvTick(PlayerPawn mo)
	{
		static const String MOVE[] = { "bash", "saw", "nade", "hookkick", "whip", "saber", "upper", "headlock", "mine" };
		static const String CALLED[] = { "SHIELD BASH", "THE SAW, THROWN", "A GRENADE", "HOOK, THEN KICK", "THE WHIP", "THE SABER", "UPPERCUT", "HEADLOCK: YOU SHOOT IT", "A SPRING MINE" };
		static const String AT_[] = { "DoomImp", "HellKnight", "ZombieMan", "DoomImp", "DoomImp", "DoomImp", "DoomImp", "DoomImp", "DoomImp" };
		static const int FARS[] = { 48, 230, 330, 260, 84, 48, 46, 48, 170 };
		static const int HP[] = { 300, 500, 60, 300, 300, 300, 300, 60, 200 };
		int now = level.maptime;
		let him = Who(R_SQUAD);
		let sv = Svc("RSQCO_Service");
		if (!him || !sv) return;
		ShStand(ShFlat(5, 2), "WATCH FROM HERE", mo);
		if (svNow >= 0 && svWait == 0 && !RpShow(MOVE[svNow], MOVE[svNow], AT_[svNow], FARS[svNow], HP[svNow], him, sv, MOVE[svNow] == "mine")) return;
		if (svNow >= 0 && svWait == 0)
		{
			svWait = now + 50;                                      // (a moment to see it land)
			if (rpTry < RP_TRIES) { Pop(him, C_GOOD, 1.5); Wave(him, SH_CYAN); }
		}
		if (now < svWait) return;
		svWait = 0;
		// the next one that can be done with what is loaded
		sv.GetInt("cue", "");
		svNow++;
		while (svNow < SV_MOVES && (!RpCan(MOVE[svNow]) || (MOVE[svNow] == "mine" && !GdgLoaded()))) svNow++;
		if (svNow >= SV_MOVES)
		{
			sv.GetInt("stage");
			ShStand(-1, "", mo);
			ShCheer(mo, "THAT IS ALL OF IT");
			RpClear(); RpSet("calm");
			PaChoose(mo);
			return;
		}
		rpPart = 0; rpTry = 0; rpAt = now;
		if (MOVE[svNow] == "mine") GdgGive(mo);
		ShSay(CALLED[svNow]);
	}

	void ShCheer(PlayerPawn mo, String txt)
	{
		if (txt == "") return;
		let vr = Svc("RSQVR_Service");
		if (vr) vr.GetInt("toast", "up|" .. txt, 0, 0, mo);
		Wave(mo, C_GOOD);
		Pulse(R_SQUAD, C_GOOD, 3);
		Pop(shUp, C_GOOD, 2.0);
	}
}
