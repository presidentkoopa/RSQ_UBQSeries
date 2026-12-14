// THE TUTORIAL'S CLASSES -- the map RSQCLASS (2026-12-14; the owner: "the visualrewards system and in game letters can be
// used to give our colored monsters some instructive capacity", "it's just a tutorial for a ton of new systems", "use GITD
// to give some color and life to what you make, visual rewards, etc"). The map is written by tools/classroom/gen_classroom.py.
//
// WHAT IT IS. A path of rooms. In each stands a TEACHER: a monster of RSQ Monsters' ladder at one colour, held still. Its
// colour is the room's: the line round the walls, the one instruction over its head (Visual Rewards' held word, three
// words at most), Glow In The Dark's lean, flare and wave. The room's way out is shut by a LOCK that only the class's move
// opens, so nothing here has to judge the player: the door opens because the move was made.
//   0 THE DOOR        Common   a door with no switch: a hand lifts it (RSQ Melee's Lift Doors), Use opens it
//   1 HANDS           Gray     punch the teacher (RSQ Melee names each blow); the lock is a switch you punch
//   2 SEND IT BACK    Blue     it throws slow shots; the lock behind it breaks only to its own shot, sent back
//   3 REACH           Abyss    the key is behind bars: pull it to your hand (RSQ Distance Grab); then a barrel thrown at
//                              the brick panel
//   4 FIRE AND LIGHT  Yellow   the lock is behind a chest-high wall: only a grenade's blast reaches it
//   5 OFF THE FLOOR   Green    acid wall to wall, the exit on a ledge 96 up: the grapple. (No RSQ Grapple: the stairs)
//   6 SLOW            Cyan     it slides along its ice too fast to hit; with the world slowed (RSQ SlowMo) a hit opens
// One wall sign per room (its name, what clears it) is the map's own texture. No score, no timer, no grade.
// NEVER STUCK: god mode; "netevent rsqct_class_open <k>" opens room k (the rig's, and the console's way past anything).
// A CLASS WHOSE MOD IS NOT LOADED is open from the start and its teacher says NOT LOADED in grey.
//
// WHAT IT ASKS OF THE SERIES, BY NAME (Svc; a missing answer only takes that touch away):
//   RSQVR_Service        "word.hold" / "word.clear" (the instruction), "word" (a reaction), "pop", "beam"
//   RSQGD_Service        "event.tint" (the map's glow leans to the teacher's colour while you are in its room),
//                        "event.flare" (the open exit pulses in the NEXT teacher's colour), "event.wave" (a lock opened)
//   RSQMN_RosterService  "retier" (the teacher's colour, RSQ Monsters' own)
//   RSQML_Service        "punch.kind" (0 jab, 1 hook, 2 uppercut), "returned.by" (a shot a hand sent back)
//   RSQSM_Service        "slowmo.active"
//   RSQ Distance Grab, RSQ Grenade, RSQ Grapple are told by class name only: their moves open the locks by themselves.

class RSQCT_Classes : EventHandler
{
	const MAPNAME = "RSQCLASS";
	const NR = 7;
	const TAG_ROOM = 100;
	const TAG_DOOR = 200;
	const TAG_DOOR2 = 300;
	const TAG_EXIT = 190;
	const C_GREY = 0x909090;
	const C_GOOD = 0x40FF60;
	enum ERoom { R_DOOR, R_HANDS, R_BACK, R_REACH, R_FIRE, R_FLOOR, R_SLOW };

	static const String NAMES[] = { "THE DOOR", "HANDS", "SEND IT BACK", "REACH", "FIRE AND LIGHT", "OFF THE FLOOR", "SLOW" };
	static const int TIERS[] = { 1, 9, 3, 11, 7, 2, 5 };
	static const int TCOL[] = { 0xE0E0E0, 0xA0A0A0, 0x4090FF, 0x8040C0, 0xFFE040, 0x40FF40, 0x40FFFF };
	static const String BODY[] = { "ZombieMan", "HellKnight", "DoomImp", "DoomImp", "Fatso", "Cacodemon", "Cacodemon" };
	static const String BODY_BD[] = { "RifleZombie", "HellKnight2", "Imp", "Imp", "Mancubus", "Cacodemon_", "Cacodemon_" };
	static const String ASK[] = { "LIFT THE DOOR", "HIT ME", "SWAT IT BACK", "PULL THE KEY", "PIN, THEN THROW", "HOOK UP THERE", "CROSS YOUR WRISTS" };
	// the class a room needs ("" none)
	static const String NEEDS[] = { "", "RSQML_Service", "RSQML_Service", "RSQDG_ThrowService", "RSQGN_Grenade", "RSQGR_Service", "RSQSM_Service" };
	static const String PUNCHES[] = { "JAB", "HOOK", "UPPERCUT" };

	bool active, started, bd, leaving;
	int godSet;
	Actor teacher[NR];
	Vector3 home[NR];
	bool open[NR], dark[NR];
	String said[NR];
	int cur;                        // the room the player is in (-1 none)
	int tintAt, lastTag;
	// SEND IT BACK
	Array<Actor> shots;
	int shotAt;
	// REACH
	bool gotKey;
	Actor barrel;
	int barrelGone;
	// FIRE AND LIGHT
	bool kitted;
	// SLOW
	double slide;

	static clearscope bool Debug() { let c = CVar.FindCVar("rsqct_training_debug"); return c && c.GetBool(); }
	void Log(String s) { if (Debug()) Console.Printf("RSQCT CLASS t%d %s", level.maptime, s); }
	static clearscope Service Svc(Name n)
	{
		let it = RSQCT_Lookup.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}
	static bool There(String n) { Class<Object> c = n; return c != null; }
	static Actor Spot(int tid) { let it = level.CreateActorIterator(tid); return it.Next(); }
	static bool Named(Actor a, String part) { return a && String.Format("%s", a.GetClassName()).MakeLower().IndexOf(part) >= 0; }

	override void WorldLoaded(WorldEvent e)
	{
		active = level.MapName ~== MAPNAME;
		if (!active) return;
		bd = There("BDWeaponSpawner") || There("BrutalPistol");
		cur = -1;
	}
	override void WorldUnloaded(WorldEvent e)
	{
		if (!active) return;
		for (int i = 0; i < MAXPLAYERS; i++)
			if ((godSet & (1 << i)) && playeringame[i]) players[i].cheats &= ~CF_GODMODE;
		godSet = 0;
	}
	PlayerPawn Player()
	{
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo) return players[i].mo;
		return null;
	}

	// ---- the series' voice ---------------------------------------------------------------------------------------------
	void Say(int k, String txt, int rgb = -1)
	{
		let vr = Svc("RSQVR_Service");
		let t = teacher[k];
		if (rgb < 0) rgb = TCOL[k];
		if (vr && t)
		{
			if (said[k] != "" && said[k] != txt) vr.GetInt("word.clear", said[k], 0, 0, t);
			if (txt != "") vr.GetInt("word.hold", txt, rgb, 1.0, t);
		}
		else if (!vr && txt != "" && txt != said[k]) { let mo = Player(); if (mo) mo.A_Print(txt); }
		said[k] = txt;
	}
	void React(Actor a, String txt, int rgb)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word", txt, rgb, 1.0, a);
	}
	void Pop(Actor a, int rgb, double size)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("pop", "", rgb, size, a);
	}
	void Wave(Actor a, int rgb)
	{
		let gd = Svc("RSQGD_Service");
		if (gd && a) gd.GetInt("event.wave", "", rgb, 0, a);
	}
	void Flare(int tag, int rgb)
	{
		let gd = Svc("RSQGD_Service");
		if (!gd) return;
		let it = level.CreateSectorTagIterator(tag);
		int i;
		while ((i = it.Next()) >= 0) gd.GetInt("event.flare", "", i, rgb, null);
	}

	// ---- the teachers ----------------------------------------------------------------------------------------------------
	// A real monster of the loaded set at its colour, held still: its state frozen (no thinking, no attack of its own),
	// kept on its spot and at full health every tic, nobody's enemy. It stays SHOOTABLE: a class may ask you to hit it.
	void SpawnTeacher(int k)
	{
		let sp = Spot(100 * k + 1);
		if (!sp) return;
		String cn = (bd && There(BODY_BD[k])) ? BODY_BD[k] : BODY[k];
		class<Actor> c = cn;
		if (!c) return;
		let t = Actor.Spawn(c, sp.pos, bd ? NO_REPLACE : ALLOW_REPLACE);
		if (!t) return;
		t.ClearCounters();
		t.angle = sp.angle;
		teacher[k] = t;
		home[k] = sp.pos;
		Hold(k);
		let mn = Svc("RSQMN_RosterService");
		if (mn && TIERS[k] > 1) for (int i = 0; i < 10 && mn.GetInt("tier", "", 0, 0, t) != TIERS[k]; i++) mn.GetInt("retier", "", TIERS[k], 1.0, t);
	}
	void Hold(int k)
	{
		let t = teacher[k];
		if (!t || t.bDestroyed) { teacher[k] = null; return; }
		t.bFRIENDLY = true; t.bNEVERTARGET = true; t.bNOPAIN = true; t.bDONTTHRUST = true; t.bNOTAUTOAIMED = true;
		t.bNOINFIGHTING = true;
		t.target = null; t.vel = (0, 0, 0);
		if (t.health > 0) t.health = 100000;
		if (t.tics != -1) { let s = t.FindState("See"); if (!s) s = t.SpawnState; t.SetState(s, true); t.tics = -1; }
		if (k != R_SLOW && (t.pos - home[k]).Length() > 0.5) t.SetOrigin(home[k], true);
		let mo = Player();
		if (mo && cur == k) t.angle = t.AngleTo(mo);
	}

	bool Loaded(int k) { return NEEDS[k] == "" || There(NEEDS[k]); }

	void Start(PlayerPawn mo)
	{
		started = true;
		for (int k = 0; k < NR; k++)
		{
			SpawnTeacher(k);
			dark[k] = !Loaded(k);
			if (dark[k]) { OpenRoom(k, true); if (teacher[k]) teacher[k].A_SetRenderStyle(0.4, STYLE_Translucent); }
		}
		Log(String.Format("start: brutal doom %d, words %d, glow %d, monsters %d, melee %d, grab %d, grenade %d, grapple %d, slowmo %d",
			bd, Svc("RSQVR_Service") != null, Svc("RSQGD_Service") != null, Svc("RSQMN_RosterService") != null,
			There("RSQML_Service"), There("RSQDG_ThrowService"), There("RSQGN_Grenade"), There("RSQGR_Service"), There("RSQSM_Service")));
	}

	// the lock is open: the door (and the room's second door), the teacher's last word, the colours
	void OpenRoom(int k, bool quiet = false)
	{
		if (open[k]) return;
		open[k] = true;
		level.ExecuteSpecial(11, null, null, false, TAG_DOOR + k, 32);          // Door_Open: stays open
		level.ExecuteSpecial(11, null, null, false, TAG_DOOR2 + k, 32);
		Log(String.Format("room %d %s open%s", k, NAMES[k], quiet ? " (not loaded)" : ""));
		if (quiet) return;
		let t = teacher[k];
		Say(k, "");
		React(t, "GOOD", C_GOOD);
		Pop(t, TCOL[k], 2.0);
		Wave(t, TCOL[k]);
	}

	override void WorldTick()
	{
		if (!active) return;
		let mo = Player();
		if (!mo) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			if (!(players[i].cheats & CF_GODMODE)) { players[i].cheats |= CF_GODMODE; godSet |= 1 << i; }
		}
		if (!started) { if (level.maptime >= 2) Start(mo); return; }
		for (int k = 0; k < NR; k++) Hold(k);

		int tag = mo.CurSector ? mo.CurSector.GetTag(0) : 0;
		if (tag != lastTag) { lastTag = tag; Log(String.Format("player on tag %d at %.0f %.0f %.0f", tag, mo.pos.x, mo.pos.y, mo.pos.z)); }
		if (tag == TAG_EXIT && !leaving) { Leave(); return; }
		int at = (tag >= TAG_ROOM && tag < TAG_ROOM + NR) ? tag - TAG_ROOM : cur;
		if (at != cur)
		{
			if (cur >= 0) Say(cur, "");
			cur = at;
			tintAt = 0;
			Enter(cur, mo);
		}
		if (cur < 0) return;
		// the map's glow leans to this teacher's colour while you are here (asked again every 8 s)
		if (level.maptime >= tintAt)
		{
			tintAt = level.maptime + 280;
			let gd = Svc("RSQGD_Service");
			if (gd) gd.GetInt("event.tint", "", TCOL[cur], 9.0, null);
		}
		// an open exit pulses in the next teacher's colour
		if (open[cur] && level.maptime % 12 == 0) Flare(TAG_DOOR + cur, cur + 1 < NR ? TCOL[cur + 1] : 0xFFFFFF);
		// a door that is up counts, however it was opened (THE DOOR is lifted by hand; HANDS' switch is the map's own line)
		if (!open[cur] && DoorUp(TAG_DOOR + cur)) { open[cur] = true; Say(cur, ""); React(teacher[cur], "GOOD", C_GOOD); Pop(teacher[cur], TCOL[cur], 2.0); Wave(teacher[cur], TCOL[cur]); Log(String.Format("room %d %s: its door is up", cur, NAMES[cur])); }
		if (open[cur] || dark[cur]) return;
		if (cur == R_BACK) BackTick(mo);
		else if (cur == R_REACH) ReachTick(mo);
		else if (cur == R_FIRE) FireTick(mo);
		else if (cur == R_SLOW) SlowTick(mo);
	}

	static bool DoorUp(int tag)
	{
		let it = level.CreateSectorTagIterator(tag);
		int i = it.Next();
		if (i < 0) return false;
		let s = level.Sectors[i];
		return s.ceilingplane.ZatPoint(s.centerspot) > s.floorplane.ZatPoint(s.centerspot) + 8;
	}

	void Enter(int k, PlayerPawn mo)
	{
		if (k < 0) return;
		if (dark[k]) { Say(k, "NOT LOADED", C_GREY); return; }
		if (open[k]) return;
		Say(k, ASK[k]);
		let t = teacher[k];
		Pop(t, TCOL[k], 1.5);
		Wave(t, TCOL[k]);
		if (k == R_FIRE) Kit(mo);
		if (k == R_REACH) { gotKey = mo.FindInventory("YellowCard") != null; barrelGone = level.maptime - 100; }
		if (k == R_BACK) shotAt = level.maptime + 70;
		Log(String.Format("enter room %d %s", k, NAMES[k]));
	}

	// ---- 1 HANDS: the teacher names each blow (RSQ Melee's "punch.kind") ------------------------------------------------
	override void WorldThingDamaged(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		if (e.Thing == teacher[R_HANDS] && cur == R_HANDS)
		{
			let ml = Svc("RSQML_Service");
			int kind = ml ? ml.GetInt("punch.kind", "", 0, 0, e.Inflictor) : -1;
			if (kind >= 0 && kind <= 2) { React(e.Thing, PUNCHES[kind], TCOL[R_HANDS]); if (!open[R_HANDS]) Say(R_HANDS, "NOW THE SWITCH"); }
		}
		// 6 SLOW: a hit on the teacher while the world is slowed
		if (e.Thing == teacher[R_SLOW] && cur == R_SLOW && !open[R_SLOW])
		{
			let sm = Svc("RSQSM_Service");
			if (sm && sm.GetInt("slowmo.active", "", 0, 0, e.DamageSource) == 1) OpenRoom(R_SLOW);
			else React(e.Thing, "TOO SLOW", TCOL[R_SLOW]);
		}
	}

	// ---- 2 SEND IT BACK: a slow shot every 2.5 s, Doom's own missile aimed by hand; the lock takes only a shot of ours
	// that a hand sent back (RSQCT_Lock asks ShotBack) ----------------------------------------------------------------------
	void BackTick(PlayerPawn mo)
	{
		for (int i = shots.Size() - 1; i >= 0; i--) if (!shots[i] || shots[i].bDestroyed) shots.Delete(i);
		if (level.maptime < shotAt || shots.Size() > 0) return;
		shotAt = level.maptime + 88;
		let t = teacher[R_BACK];
		if (!t) return;
		class<Actor> c = "DoomImpBall";
		Vector3 at = t.pos + (0, 0, t.height * 0.6) + (cos(t.angle), sin(t.angle), 0) * (t.radius + 8);
		let m = Actor.Spawn(c, at, NO_REPLACE);
		if (!m) return;
		m.target = t;
		Vector3 d = (mo.pos + (0, 0, mo.height * 0.6)) - at;
		m.angle = atan2(d.y, d.x);
		m.vel = d.Unit() * m.speed * 0.45;
		shots.Push(m);
		React(t, "HEADS UP", TCOL[R_BACK]);
		// the lock's hitbox, once
		if (!Spot(100 * R_BACK + 9)) { let sp = Spot(100 * R_BACK + 2); if (sp) { let l = Actor.Spawn("RSQCT_Lock", sp.pos); if (l) { l.ChangeTid(100 * R_BACK + 9); RSQCT_Lock(l).room = R_BACK; } } }
	}
	bool ShotBack(Actor inflictor)
	{
		if (shots.Find(inflictor) == shots.Size()) return false;
		let ml = Svc("RSQML_Service");
		return (ml && ml.GetInt("returned.by", "", 0, 0, inflictor) >= 0) || (inflictor.target is "PlayerPawn");
	}

	// ---- 3 REACH: the key, then a barrel at the brick panel --------------------------------------------------------------
	void ReachTick(PlayerPawn mo)
	{
		if (!gotKey && mo.FindInventory("YellowCard"))
		{
			gotKey = true;
			React(teacher[R_REACH], "GOT IT", C_GOOD);
			Say(R_REACH, "THROW THE BARREL");
		}
		let wall = Spot(100 * R_REACH + 4);
		if (barrel && (barrel.bDestroyed || barrel.health <= 0))
		{
			bool near = wall && (barrel.pos.xy - wall.pos.xy).Length() < 176;
			Log(String.Format("barrel gone %.0f from the wall, key %d", wall ? (barrel.pos.xy - wall.pos.xy).Length() : -1, gotKey));
			barrel = null;
			barrelGone = level.maptime;
			if (near && gotKey) { OpenRoom(R_REACH); return; }
			if (near) Say(R_REACH, "PULL THE KEY");
		}
		if (!barrel && level.maptime - barrelGone >= 70)
		{
			let sp = Spot(100 * R_REACH + 3);
			if (sp) barrel = Actor.Spawn("ExplosiveBarrel", sp.pos, ALLOW_REPLACE);
		}
	}

	// ---- 4 FIRE AND LIGHT: the lock behind the wall takes only a grenade's blast ----------------------------------------
	void Kit(PlayerPawn mo)
	{
		if (!There("RSQGN_Grenade")) return;
		String gn = "RSQGN_Grenade", an = "RSQGN_Ammo";
		class<Inventory> gc = gn;
		class<Inventory> ac = an;
		if (gc && !mo.FindInventory(gc)) mo.GiveInventory(gc, 1);
		let am = ac ? mo.FindInventory(ac) : null;
		if (ac && !am) mo.GiveInventory(ac, 6);
		else if (am && am.Amount < 6) am.Amount = 6;
	}
	void FireTick(PlayerPawn mo)
	{
		if (!Spot(100 * R_FIRE + 9)) { let sp = Spot(100 * R_FIRE + 2); if (sp) { let l = Actor.Spawn("RSQCT_Lock", sp.pos); if (l) { l.ChangeTid(100 * R_FIRE + 9); RSQCT_Lock(l).room = R_FIRE; } } }
		if (level.maptime % 350 == 0) Kit(mo);
	}

	// ---- 6 SLOW: the teacher slides along its ice, far too fast to hit; slowed with the world --------------------------
	void SlowTick(PlayerPawn mo)
	{
		let t = teacher[R_SLOW];
		if (!t) return;
		let sm = Svc("RSQSM_Service");
		bool slow = sm && sm.GetInt("slowmo.active", "", 0, 0, mo) == 1;
		slide += slow ? 0.6 : 9.0;
		Vector3 p = home[R_SLOW] + (sin(slide) * 200, 0, 0);
		t.SetOrigin(p, true);
		if (slow && said[R_SLOW] != "NOW HIT IT") Say(R_SLOW, "NOW HIT IT");
		else if (!slow && said[R_SLOW] == "NOW HIT IT") Say(R_SLOW, ASK[R_SLOW]);
	}

	// what a lock was hit by: true opens it
	bool LockHit(int room, Actor inflictor, Actor source, Name mod)
	{
		if (open[room]) return false;
		bool ok = false;
		if (room == R_BACK) ok = inflictor && ShotBack(inflictor);
		if (room == R_FIRE) ok = Named(inflictor, "grenade") || Named(inflictor, "rsqgn_");
		Log(String.Format("lock %d hit by %s (%s): %s", room, inflictor ? inflictor.GetClassName() : 'None', source ? source.GetClassName() : 'None', ok ? "opens" : "no"));
		if (ok) OpenRoom(room);
		else if (room == R_FIRE && source is "PlayerPawn" && teacher[room]) React(teacher[room], "USE A GRENADE", TCOL[room]);
		return ok;
	}

	// the rig's and the console's way past a lock: netevent rsqct_class_open <room>
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!active) return;
		if (e.Name == "rsqct_class_open" && e.Args[0] >= 0 && e.Args[0] < NR) OpenRoom(e.Args[0]);
	}

	void Leave()
	{
		leaving = true;
		String m = LevelInfo.MapExists("MAP01") ? "MAP01" : "E1M1";
		Log("exit to " .. m);
		level.ChangeLevel(m, 0, CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH);
	}
}

// A LOCK's hitbox: it stands unseen in front of the lock's plate on the wall (the map's texture is what you see) and
// takes no harm; whatever hits it is shown to the room, which opens the lock or does not.
class RSQCT_Lock : Actor
{
	int room;
	Default
	{
		Radius 28;
		Height 64;
		Health 100000;
		Mass 100000;
		+SHOOTABLE
		+NOBLOOD
		+NOGRAVITY
		+DONTTHRUST
		+NOTAUTOAIMED
		+NEVERTARGET
		+NODAMAGE
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		let h = RSQCT_Classes(EventHandler.Find("RSQCT_Classes"));
		if (h && h.active) h.LockHit(room, inflictor, source, mod);
		return 0;
	}
}
