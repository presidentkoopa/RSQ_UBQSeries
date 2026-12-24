// ---- 23 GADGETS (RSQ Gadgets; Yellow, in the GEAR wing after FLASHLIGHT AND FLARE; 2026-12-24). Six things done with real hands: a sentry set down, the same sentry smacked, a wall
// charge with its ring pulled, a jump pad thrown and gone to, a shield's wall punched into the teacher, the car bomb driven to the teacher.
// ONE GADGET AT A TIME: the room puts the one the board asks for into the main hand, and another whenever it is used up and its step is not done: nobody runs dry here.
// EVERYTHING BY NAME (RSQ Gadgets need not be loaded for this to compile). RSQGA_Service gives and counts but does not say what a gadget is doing, so that is seen from outside:
//   its things in the world   RSQGA_SentryOut, RSQGA_MineOut, RSQGA_PadOut, RSQGA_ShieldOut, RSQGA_CarOut: actors, whose place, pitch and flags anybody may read
//   its network events        rsqga_pull (the ring), rsqga_smack (a fist), rsqga_act (set off): heard here as every handler hears them
//   its blows                 the teacher's damage comes from RSQGA_ShieldWall (the flying wall) or RSQGA_Boom (a blast)
extend class RSQCT_Classes
{
	bool gdgOn;             // the kit is out: GdgEnd has something to take back
	int gdgKitAt;           // no gadget is handed out before this tic
	int gdgIdle;            // tics his gadget has been in neither hand
	int gdgActAt;           // the tic he last set something off
	bool gdgRing;           // the ring of the charge in his hand is out
	bool gdgLaid, gdgOnWall;   // the charge is out of the hand; ... on a wall or a ceiling
	int gdgMissed;          // charges that went with their ring in
	Vector3 gdgPadAt, gdgWas;  // where the pad is; where he was the tic before
	int gdgPadTic;
	Actor gdgCar;
	bool gdgCarHad;
	Vector3 gdgCarWas;
	double gdgDrove;        // how far he has driven this one

	static String GdgTool(int n)
	{
		static const String TOOLS[] = { "RSQGA_SentryGun", "RSQGA_SentryGun", "RSQGA_Mine", "RSQGA_Teleporter", "RSQGA_Shield", "RSQGA_Car" };
		return TOOLS[clamp(n, 0, 5)];
	}
	static String GdgThing(int n)
	{
		static const String THINGS[] = { "RSQGA_SentryOut", "RSQGA_SentryOut", "RSQGA_MineOut", "RSQGA_PadOut", "RSQGA_ShieldOut", "RSQGA_CarOut" };
		return THINGS[clamp(n, 0, 5)];
	}
	// the step he is at: the first not done, 6 none
	int GdgStep() { for (int i = 0; i < 6; i++) if (!(stepsDone[R_GADGET] & (1 << i))) return i; return 6; }
	// one of his that is out in the world, of this class
	static Actor GdgFind(String cn, PlayerPawn mo)
	{
		class<Actor> c = cn;
		if (!c) return null;
		let it = ThinkerIterator.Create(c);
		Actor a;
		while (a = Actor(it.Next())) if (!a.bDestroyed && a.target == mo && a.health > 0) return a;
		return null;
	}
	void GdgAsk(String txt) { if (said[R_GADGET] != txt) Say(R_GADGET, txt); }
	void GdgDone(int n, String word)
	{
		if (open[R_GADGET] || (stepsDone[R_GADGET] & (1 << n))) return;
		Step(R_GADGET, n);
		React(teacher[R_GADGET], word, C_GOOD);
		gdgKitAt = level.maptime + 50;
		gdgLaid = false; gdgCarHad = false;
		if ((stepsDone[R_GADGET] & 63) == 63) OpenRoom(R_GADGET);
	}

	// every gadget he carries and the counts of them (a weapon taken away leaves its count behind)
	void GdgClean(PlayerPawn mo)
	{
		Array<Inventory> took;
		for (int pass = 0; pass < 2; pass++)
			for (let i = mo.Inv; i; i = i.Inv)
			{
				if (pass == 0 ? !(i is "Weapon") : !(i is "Ammo")) continue;
				if (String.Format("%s", i.GetClassName()).MakeLower().IndexOf("rsqga_") == 0) took.Push(i);
			}
		for (int i = 0; i < took.Size(); i++)
		{
			let g = took[i];
			if (!g) continue;
			mo.RemoveInventory(g);
			if (g) g.Destroy();
		}
	}
	// the gadget of step n into his main hand; false: there is no such gadget
	bool GdgKit(PlayerPawn mo, int n)
	{
		GdgClean(mo);
		gdgRing = false; gdgLaid = false; gdgOnWall = false; gdgActAt = 0; gdgIdle = 0; gdgCarHad = false; gdgDrove = 0; gdgPadTic = 0;
		gdgKitAt = level.maptime + 10;
		class<Inventory> c = GdgTool(n);
		if (!c) return false;
		mo.GiveInventory(c, 1);
		let w = Weapon(mo.FindInventory(c));
		if (!w) return false;
		mo.player.PendingWeapon = w;
		Log(String.Format("gadgets: %s in the hand for step %d", GdgTool(n), n + 1));
		return true;
	}

	void GdgStart(PlayerPawn mo)
	{
		GdgClean(mo);
		gdgOn = true;
		gdgKitAt = level.maptime + 25;          // (his fist is up by then: the gadgets give the hand back to what it held before them)
		gdgMissed = 0; gdgActAt = 0; gdgIdle = 0; gdgRing = false; gdgLaid = false; gdgOnWall = false; gdgPadTic = 0; gdgCar = null; gdgCarHad = false; gdgDrove = 0;
		gdgWas = mo.pos;
	}

	void GdgTick(PlayerPawn mo)
	{
		Vector3 was = gdgWas;
		gdgWas = mo.pos;
		int n = GdgStep();
		if (n > 5) { OpenRoom(R_GADGET); return; }
		class<Inventory> c = GdgTool(n);
		if (!c) { GdgDone(n, "NOT HERE"); gdgKitAt = 0; return; }
		let w = Weapon(mo.FindInventory(c));
		let o = GdgFind(GdgThing(n), mo);
		bool hands = mo.OverrideAttackPosDir;

		// ---- what has just happened
		if (n == 0 && o && o.bSOLID && !o.bMISSILE)        // (thrown, it is not solid till it has landed)
		{
			GdgDone(0, "IT STANDS");
			if (!hands) GdgDone(1, "GOOD");                 // a flat screen has no fist to smack it with
			GdgAsk("SMACK IT, HARD");
			return;
		}
		if (n == 2)
		{
			if (o) { gdgLaid = true; gdgOnWall = o.pitch > 45 && o.bNOGRAVITY; }
			else if (gdgLaid)
			{
				gdgLaid = false;
				bool blown = gdgActAt > 0 && level.maptime - gdgActAt < 35;
				if (blown && gdgOnWall && (gdgRing || !hands || gdgMissed >= 2)) { GdgDone(2, "BOOM"); GdgAsk(""); return; }
				if (blown) { gdgMissed++; React(teacher[R_GADGET], gdgOnWall ? "RING FIRST" : "ON A WALL", TCOL[R_GADGET]); }
				gdgRing = false;                            // taken back, its ring is in again
				gdgKitAt = max(gdgKitAt, level.maptime + 35);
			}
		}
		if (n == 3)
		{
			if (o) { gdgPadAt = o.pos; gdgPadTic = level.maptime; }
			int since = gdgActAt > 0 ? level.maptime - gdgActAt : 999;
			if (since < 5 && gdgPadTic > 0 && level.maptime - gdgPadTic < 8)
			{
				Vector2 hop = mo.pos.xy - was.xy, off = mo.pos.xy - gdgPadAt.xy;
				if (hop.Length() > 24 && off.Length() < 48) { GdgDone(3, "ZAP"); GdgAsk(""); return; }
			}
			// the pad would not have him (something stands on it): one more to throw
			if (since == 30 && o)
			{
				gdgActAt = 0;
				let sv = Svc("RSQGA_Service");
				if (sv) sv.GetInt("give", GdgTool(3), 1, 0, mo);
				React(teacher[R_GADGET], "THROW ANOTHER", TCOL[R_GADGET]);
			}
		}
		if (n == 5)
		{
			gdgCar = o;
			if (o)
			{
				Vector2 went = o.pos.xy - gdgCarWas.xy;
				if (gdgCarHad && !o.bMISSILE && (mo.player.cheats & CF_FROZEN)) gdgDrove += min(went.Length(), 40.0);
				gdgCarWas = o.pos; gdgCarHad = true;
			}
			else if (gdgCarHad)
			{
				gdgCarHad = false;
				if (gdgActAt > 0 && level.maptime - gdgActAt < 10) React(teacher[R_GADGET], gdgDrove < 48 ? "DRIVE IT FIRST" : "CLOSER", TCOL[R_GADGET]);
				gdgKitAt = max(gdgKitAt, level.maptime + 35);
			}
		}

		// ---- his gadget: another when it is used up, and back in his hand when it has been in neither for two seconds
		if (level.maptime < gdgKitAt) return;
		if (!w && !o)
		{
			// (nothing to be had: the step is not asked)
			if (!GdgKit(mo, n)) { GdgDone(n, "NOT HERE"); return; }
			w = Weapon(mo.FindInventory(c));
		}
		let p = mo.player;
		if (w && p.ReadyWeapon != w && p.OffhandWeapon != w && p.PendingWeapon != w)
		{
			if (++gdgIdle > 70) { gdgIdle = 0; p.PendingWeapon = w; }
		}
		else gdgIdle = 0;
		if (!w && !p.ReadyWeapon && p.PendingWeapon == WP_NOCHANGE && level.maptime % 35 == 0) FistsUp(mo);

		// ---- what to do next, over the teacher's head
		if (n == 0) GdgAsk(o ? "LET IT LAND" : "SET IT DOWN");
		else if (n == 1) GdgAsk(o ? "SMACK IT, HARD" : "SET IT DOWN AGAIN");
		else if (n == 2)
		{
			if (o) GdgAsk(gdgOnWall ? "NOW THE TRIGGER" : "ON A WALL. GRIP IT");
			else GdgAsk(gdgRing || !hands ? "PRESS IT ON A WALL" : "PULL ITS RING");
		}
		else if (n == 3) GdgAsk(o ? "TRIGGER: JUMP" : "THROW IT");
		else if (n == 4) GdgAsk(o ? "PUNCH THE WALL AT ME" : "FACE ME, SET IT DOWN");
		else if (n == 5)
		{
			let t = teacher[R_GADGET];
			if (!o) GdgAsk("SET IT DOWN");
			else if (gdgDrove >= 48 && t && o.Distance2D(t) < 130) GdgAsk("TRIGGER: BOOM");
			else if (p.cheats & CF_FROZEN) GdgAsk("DRIVE IT TO ME");
			else GdgAsk("BOTH HANDS ON IT");
		}
	}

	// he leaves: what he carries of them goes, and what stands or flies
	void GdgEnd(PlayerPawn mo)
	{
		if (!gdgOn) return;
		gdgOn = false;
		if (!mo) return;
		GdgClean(mo);
		String cn = "RSQGA_Out";
		class<Actor> c = cn;
		if (c)
		{
			Array<Actor> rest;
			let it = ThinkerIterator.Create(c);
			Actor a;
			while (a = Actor(it.Next())) if (a.target == mo) rest.Push(a);
			for (int i = 0; i < rest.Size(); i++) if (rest[i]) rest[i].Destroy();     // (the car lets his feet go as it goes)
		}
		gdgCar = null;
		FistsUp(mo);
	}

	void GdgNet(ConsoleEvent e)
	{
		if (!active || cur != R_GADGET || open[R_GADGET] || dark[R_GADGET] || e.Player < 0 || e.Player >= MAXPLAYERS) return;
		let mo = players[e.Player].mo;
		if (!mo || mo != Player()) return;
		if (e.Name ~== "rsqga_pull")
		{
			Weapon w = players[e.Player].ReadyWeapon;
			if (e.Args[0] == 1) w = players[e.Player].OffhandWeapon;
			if (Named(w, "rsqga_mine")) { gdgRing = true; if (GdgStep() == 2) React(teacher[R_GADGET], "IT IS LIVE", TCOL[R_GADGET]); }
		}
		else if (e.Name ~== "rsqga_smack")
		{
			// (RSQ Gadgets sends it only for a sentry that stands and is not in overdrive yet, or for a shield: none is handed out before step 5)
			if (GdgStep() == 1 && GdgFind(GdgThing(1), mo)) GdgDone(1, "OVERDRIVE");
		}
		else if (e.Name ~== "rsqga_act")
		{
			gdgActAt = level.maptime;
			// alt fire with another sentry in the hand is overdrive too
			Weapon w = players[e.Player].ReadyWeapon;
			if (e.Args[0] == 1) w = players[e.Player].OffhandWeapon;
			if (GdgStep() == 1 && Named(w, "rsqga_sentry") && GdgFind(GdgThing(1), mo)) GdgDone(1, "OVERDRIVE");
		}
	}

	void GdgHurt(WorldEvent e)
	{
		if (!active || cur != R_GADGET || open[R_GADGET] || !e.Thing || e.Thing != teacher[R_GADGET] || !e.Inflictor) return;
		int n = GdgStep();
		if (n == 4 && Named(e.Inflictor, "rsqga_shieldwall")) { GdgDone(4, "SMASHED"); GdgAsk(""); return; }
		// the car's own blast, not a shell of the sentry's: it is where the car is, and the car that has gone off is no longer shootable (car.zs Blow)
		if (n == 5 && gdgCar && !gdgCar.bSHOOTABLE && !gdgCar.bMISSILE && gdgDrove >= 48 && Named(e.Inflictor, "rsqga_boom"))
		{
			Vector2 off = e.Inflictor.pos.xy - gdgCar.pos.xy;
			if (off.Length() < 24) GdgDone(5, "SPECIAL DELIVERY");
		}
	}
}
