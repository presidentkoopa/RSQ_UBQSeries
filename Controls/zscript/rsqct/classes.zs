// THE TUTORIAL -- the map RSQCLASS (2026-12-14; the owner: "the visualrewards system and in game letters can be used to
// give our colored monsters some instructive capacity", "it's just a tutorial for a ton of new systems", "use GITD to
// give some color and life to what you make, visual rewards, etc"). The map is written by tools/classroom/gen_classroom.py.
//
// WHAT IT IS. A path of rooms. In each stands a TEACHER: a monster of RSQ Monsters' ladder at one colour, held still. Its
// colour is the room's: the line round the walls, the one instruction over its head (Visual Rewards' held word, three
// words or so), Glow In The Dark's lean, flare and tierMobs. The room's way out is shut by a LOCK that only the class's
// move opens, so nothing here has to judge the player: the door opens because the move was made.
//    0 THE DOOR        Common   a door with no switch: a hand lifts it (RSQ Melee's Lift Doors), Use opens it
//    1 FITTING         Brown    Tactical Rig's mirror stands up; holster with the main hand, draw with the off hand
//    2 GUNS            Purple   the lock takes eight hits and the gun is left four rounds: a reload on the way
//    3 TWO HANDS       FireBlu  two locks, each must be hit with a different gun (a holster, or the Wheel)
//    4 HANDS           Gray     punch the teacher (RSQ Melee names each blow); the lock is a switch you punch
//    5 SEND IT BACK    Blue     it throws slow shots; the lock behind it breaks only to its own shot, sent back
//    6 SHIELDSAW       Black    the lock takes only the thrown disc (damage type Saw)
//    7 SABER           White    the lock takes only the blade (damage type Saber)
//    8 REACH           Abyss    the key is behind bars: pull it to your hand (RSQ Distance Grab); then a barrel thrown at
//                               the brick panel
//    9 FIRE AND LIGHT  Yellow   the lock is behind a chest-high wall: only a grenade's blast reaches it
//   10 OFF THE FLOOR   Green    acid wall to wall, the exit on a ledge 96 up: the grapple. (No RSQ Grapple: the stairs)
//   11 SLOW            Cyan     it slides along its ice too fast to hit; with the world slowed (RSQ SlowMo) a hit opens
//   12 DOWN            Brown    god mode is off here and you are left little health: its monster's killing hit puts you
//                               DOWN (RSQ SlowMo's Last Stand); kill your target and you get up. The room kills the target
//                               for you if the DEATH IN clock is nearly out, so the room cannot kill you
//   13 MONSTER TIERS   Common   three waves; RSQ Monsters' real World Tier goes up one colour after each of the first two
//                               (Common, Green, Blue) and is put back as it was when the room is done or left
//   14 THE BOSS        Red      with RSQ Boss: its real meter fills, you call it (the plate, or the off wrist to your eyes
//                               and Use), its real fight lands, the door opens when it is over. Without: the teacher is
//                               let go as the Boss and the door opens when it is down
// One wall sign per room (its name, what clears it) is the map's own texture. No score, no timer, no grade.
// NEVER STUCK: god mode; "netevent rsqct_class_open <k>" opens room k (the console's way past anything).
// A CLASS WHOSE MOD IS NOT LOADED is open from the start and its teacher says NOT LOADED in grey.
//
// WHAT IT ASKS OF THE SERIES, BY NAME (Svc; a missing answer only takes that touch away):
//   RSQVR_Service        "word.hold" / "word.clear" (the instruction), "word" (a reaction), "pop"
//   RSQGD_Service        "event.tint" (the map's glow leans to the teacher's colour while you are in its room),
//                        "event.flare" (the open exit pulses in the NEXT teacher's colour), "event.wave" (a lock opened)
//   RSQMN_RosterService  "retier" (the teacher's colour, RSQ Monsters' own)
//   RSQTR_RigService     "mirror.at" (the mirror's place: a MapSpot), "ghost.demo" (ui: the move's event),
//                        "mirror.show" (held: intArg -1) / "mirror.up" / "mirror.hide", "rig.holster", "rig.drawtic"; its
//                        network event rsqtr_holster is heard here as every handler hears it
//   RSQML_Service        "punch.kind" (0 jab, 1 hook, 2 uppercut), "returned.by" (a shot a hand sent back)
//   RSQSM_Service        "slowmo.active"
//   RSQGC_GCopyService / RSQMB_GCopyService  "pulse" (the Boss call's pose)
//   RSQMB_Service        "bossfights" (its fights are on), "bossfight" (one is running), "power.colour"; its network events
//                        rsqmb_fill / rsqmb_callin (the real meter, the real call); RS_ScoreService "crit.chance.base"
//   RSQ Distance Grab, RSQ Grenade, RSQ Grapple, RSQ ShieldSaw and RSQ Saber are told by class name only: their moves
//   open the locks by themselves.

class RSQCT_Classes : EventHandler
{
	const MAPNAME = "RSQCLASS";
	const NR = 15;
	const TAG_ROOM = 100;
	const TAG_DOOR = 200;
	const TAG_DOOR2 = 300;
	const TAG_EXIT = 190;
	const TAG_CALL = 150;            // THE BOSS's plate
	const C_GREY = 0x909090;
	const C_GOOD = 0x40FF60;
	const GUN_HITS = 8;              // GUNS: hits the lock takes
	const DRY_ROUNDS = 4;            // ...and the rounds the gun is left with
	const BOSS_HP = 1200;
	enum ERoom { R_DOOR, R_FIT, R_GUNS, R_TWO, R_HANDS, R_BACK, R_SHIELD, R_SABER, R_REACH, R_FIRE, R_FLOOR, R_SLOW, R_DOWN, R_RANK, R_BOSS };

	static const String NAMES[] = { "THE DOOR", "FITTING", "GUNS", "TWO HANDS", "HANDS", "SEND IT BACK", "SHIELDSAW", "SABER",
		"REACH", "FIRE AND LIGHT", "OFF THE FLOOR", "SLOW", "DOWN", "MONSTER TIERS", "THE BOSS" };
	static const int TIERS[] = { 1, 6, 4, 8, 9, 3, 12, 13, 11, 7, 2, 5, 6, 1, 10 };
	static const int TCOL[] = { 0xE0E0E0, 0xB08040, 0xC060FF, 0x60A0FF, 0xA0A0A0, 0x4090FF, 0x606060, 0xFFFFFF, 0x8040C0,
		0xFFE040, 0x40FF40, 0x40FFFF, 0xB08040, 0xE0E0E0, 0xFF3030 };
	static const String BODY[] = { "ZombieMan", "DoomImp", "ChaingunGuy", "DoomImp", "HellKnight", "DoomImp", "HellKnight",
		"Revenant", "DoomImp", "Fatso", "Cacodemon", "Cacodemon", "DoomImp", "ZombieMan", "BaronOfHell" };
	static const String BODY_BD[] = { "RifleZombie", "Imp", "ChaingunGuy1", "Imp", "HellKnight2", "Imp", "HellKnight2",
		"Revenant1", "Imp", "Mancubus", "Cacodemon_", "Cacodemon_", "Imp", "RifleZombie", "BaronofHell2" };
	static const String ASK[] = { "LIFT THE DOOR", "HOLSTER YOUR GUN", "SHOOT THE LOCK", "ONE LOCK EACH GUN", "PUNCH ME",
		"SWAT IT BACK", "THROW THE DISC", "CUT THE LOCK", "PULL THE KEY", "PIN, THEN THROW", "HOOK UP THERE",
		"CROSS YOUR WRISTS", "TAKE THE HIT", "KILL A FEW", "CALL THE BOSS" };
	// the class a room needs ("" none)
	static const String NEEDS[] = { "", "RSQTR_RigService", "", "", "RSQML_Service", "RSQML_Service", "SSQ_ShieldSaw",
		"UBQS_Saber", "RSQDG_ThrowService", "RSQGN_Grenade", "RSQGR_Service", "RSQSM_Service", "RSQSM_Service", "", "" };
	static const String PUNCHES[] = { "JAB", "HOOK", "UPPERCUT" };
	// THE FIGURE (owner 2026-12-14 09:40: "any room that needs to show the rig has to have it always in one place when we
	// enter the room, with it repeating the motions it is supposed to be teaching"): in these rooms Tactical Rig's copy of
	// you stands on the room's pad (the map's spot +7) from the moment you come in until the room is done, and the ghost
	// hand plays the room's move over and over ("" no figure). FITTING: the holster, then the off hand's draw.
	static const String DEMO[] = { "", "holster", "", "", "", "", "shield", "saber", "", "nade", "", "", "", "", "pulse" };

	bool active, started, bd, leaving;
	int godSet;
	Actor teacher[NR];
	Vector3 home[NR];
	bool open[NR], dark[NR];
	String said[NR];
	int painUntil[NR];              // a teacher that was hit shows it: its pain frames until this tic
	int cur;                        // the room the player is in (-1 none)
	int tintAt, lastTag;
	String prevReady, prevOff;      // the guns in the hands as the last tic ended
	// FITTING
	bool mirrorOn, fitHolster, fitDraw;
	int pendTic;
	String pendGun, pendWas;
	int lastDraw[2];
	// GUNS
	int gunHits, reloads, lastMag, lastRes;
	Class<Weapon> lastGun;
	// TWO HANDS
	String lockGun[2];
	int fireMain, fireOff;      // the tic each hand's trigger was last down
	// SEND IT BACK
	Array<Actor> shots;
	int shotAt;
	// REACH
	bool gotKey;
	Actor barrel;
	int barrelGone;
	// SLOW
	double slide;
	// DOWN
	Actor downMob;
	bool wasDown, downOpen;
	// MONSTER TIERS
	static const String WAVE_NAME[] = { "COMMON", "GREEN", "BLUE" };
	static const int WAVE_RGB[] = { 0xE0E0E0, 0x40FF40, 0x4090FF };
	Array<Actor> tierMobs;
	int waveNo, waveAt, tierSaved, tierNow, rankRestoreAt;
	bool waveWait, ladder, tierTouched;
	double rankSaved;
	// THE BOSS
	bool bossLive, useWas;
	int bossReal;                   // RSQ Boss's own fight: 0 not used, 1 its meter fills, 2 full: call it, 3 the fight
	int bossFill, bossFillAt, bossCall, bossCallAt;
	bool bossForce;
	int tierShowAt;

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
	static String Cls(Actor a) { return a ? String.Format("%s", a.GetClassName()) : "None"; }

	override void WorldLoaded(WorldEvent e)
	{
		active = level.MapName ~== MAPNAME;
		if (!active) return;
		bd = There("BDWeaponSpawner") || There("BrutalPistol");
		cur = -1;
		pendTic = -1;
	}
	override void WorldUnloaded(WorldEvent e)
	{
		if (!active) return;
		MirrorDown();
		TierRestore();
		RankRestore();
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
	void React(Actor a, String txt, int rgb, double secs = 1.0)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word", txt, rgb, secs, a);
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
		if (k == R_BOSS && bossLive) return;
		t.bFRIENDLY = true; t.bNEVERTARGET = true; t.bNOPAIN = true; t.bDONTTHRUST = true; t.bNOTAUTOAIMED = true;
		t.bNOINFIGHTING = true;
		t.target = null; t.vel = (0, 0, 0);
		if (t.health > 0) t.health = 100000;
		if (level.maptime < painUntil[k]) return;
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
			// the locks' hitboxes: spot +2, and TWO HANDS' second at +5
			for (int n = 0; n < 2; n++)
			{
				let sp = Spot(100 * k + (n == 0 ? 2 : 5));
				if (!sp) continue;
				let l = RSQCT_Lock(Actor.Spawn("RSQCT_Lock", sp.pos));
				if (l) { l.room = k; l.slot = n; Log(String.Format("lock %d.%d at %.0f %.0f %.0f", k, n, l.pos.x, l.pos.y, l.pos.z)); }
			}
			dark[k] = !Loaded(k);
			if (dark[k]) { OpenRoom(k, true); if (teacher[k]) teacher[k].A_SetRenderStyle(0.4, STYLE_Translucent); }
		}
		Log(String.Format("start: brutal doom %d, words %d, glow %d, monsters %d, rig %d, melee %d, shield %d, saber %d, grab %d, grenade %d, grapple %d, slowmo %d",
			bd, Svc("RSQVR_Service") != null, Svc("RSQGD_Service") != null, Svc("RSQMN_RosterService") != null, There("RSQTR_RigService"),
			There("RSQML_Service"), There("SSQ_ShieldSaw"), There("UBQS_Saber"), There("RSQDG_ThrowService"), There("RSQGN_Grenade"),
			There("RSQGR_Service"), There("RSQSM_Service")));
	}

	// the lock is open: the door (and the room's second door), the teacher's last word, the colours
	void OpenRoom(int k, bool quiet = false)
	{
		if (open[k]) return;
		open[k] = true;
		level.ExecuteSpecial(11, null, null, false, TAG_DOOR + k, 32);          // Door_Open: stays open
		level.ExecuteSpecial(11, null, null, false, TAG_DOOR2 + k, 32);
		Log(String.Format("room %d %s open%s", k, NAMES[k], quiet ? " (not loaded)" : ""));
		if (k == cur) MirrorDown();
		if (k == R_RANK || k == R_BOSS) TierRestore();
		if (k == R_DOWN) DownEnd(Player());
		if (quiet) return;
		Done(k);
	}
	void Done(int k)
	{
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
			bool lesson = started && cur == R_DOWN && !open[R_DOWN] && !dark[R_DOWN];
			if (lesson) { if (godSet & (1 << i)) players[i].cheats &= ~CF_GODMODE; }
			else if (!(players[i].cheats & CF_GODMODE)) { players[i].cheats |= CF_GODMODE; godSet |= 1 << i; }
		}
		if (!started) { if (level.maptime >= 2) Start(mo); return; }
		for (int k = 0; k < NR; k++) Hold(k);
		if (level.maptime % 35 == 0) Recolour();
		if (rankRestoreAt > 0 && level.maptime >= rankRestoreAt) { rankRestoreAt = 0; RankRestore(); }

		int tag = mo.CurSector ? mo.CurSector.GetTag(0) : 0;
		if (tag != lastTag) { lastTag = tag; Log(String.Format("player on tag %d at %.0f %.0f %.0f", tag, mo.pos.x, mo.pos.y, mo.pos.z)); }
		if (tag == TAG_EXIT && !leaving) { Leave(); return; }
		int at = (tag >= TAG_ROOM && tag < TAG_ROOM + NR) ? tag - TAG_ROOM : (tag == TAG_CALL ? R_BOSS : cur);
		if (at != cur)
		{
			if (cur >= 0) Say(cur, "");
			MirrorDown();
			if (cur == R_DOWN) DownEnd(mo);
			if (cur == R_RANK) { TierRestore(); for (int i = 0; i < tierMobs.Size(); i++) if (tierMobs[i] && tierMobs[i].health > 0) tierMobs[i].Destroy(); tierMobs.Clear(); }
			cur = at;
			tintAt = 0;
			Enter(cur, mo);
		}
		if (mo.player.cmd.buttons & BT_ATTACK) fireMain = level.maptime;
		if (mo.player.cmd.buttons & BT_OFFHANDATTACK) fireOff = level.maptime;
		if (cur >= 0) RoomTick(mo, tag);
		prevReady = Cls(mo.player.ReadyWeapon);
		prevOff = Cls(mo.player.OffhandWeapon);
	}

	void RoomTick(PlayerPawn mo, int tag)
	{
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
		if (!open[cur] && DoorUp(TAG_DOOR + cur)) { open[cur] = true; Done(cur); Log(String.Format("room %d %s: its door is up", cur, NAMES[cur])); }
		if (open[cur] || dark[cur]) return;
		// the figure is not saved by Tactical Rig: asked again when it says it is down (a load)
		if (mirrorOn && level.maptime % 35 == 0) { let rg = Svc("RSQTR_RigService"); if (rg && rg.GetInt("mirror.up", "", 0, 0, mo) == 0) FigureUp(cur, mo); }
		if (cur == R_FIT) FitTick(mo);
		else if (cur == R_GUNS) GunsTick(mo);
		else if (cur == R_BACK) BackTick(mo);
		else if (cur == R_REACH) ReachTick(mo);
		else if (cur == R_FIRE) { if (level.maptime % 350 == 0) GrenadeKit(mo); }
		else if (cur == R_SLOW) SlowTick(mo);
		else if (cur == R_DOWN) DownTick(mo);
		else if (cur == R_RANK) RankTick(mo);
		else if (cur == R_BOSS) BossTick(mo, tag);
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
		FigureUp(k, mo);
		let t = teacher[k];
		Pop(t, TCOL[k], 1.5);
		Wave(t, TCOL[k]);
		if (k == R_FIT) { GunKit(mo); fitHolster = false; fitDraw = false; FitStart(mo); }
		if (k == R_GUNS) { GunKit(mo); GunsStart(mo); }
		if (k == R_TWO) { GunKit(mo); lockGun[0] = ""; lockGun[1] = ""; }
		if (k == R_HANDS) { let f = Weapon(mo.FindInventory("Fist")); if (f && mo.player.ReadyWeapon != f) mo.player.PendingWeapon = f; }
		if (k == R_SHIELD) Give(mo, "SSQ_ShieldSaw");
		if (k == R_SABER) Give(mo, "UBQS_Saber");
		if (k == R_FIRE) GrenadeKit(mo);
		if (k == R_REACH) { gotKey = mo.FindInventory("YellowCard") != null; barrelGone = level.maptime - 100; }
		if (k == R_BACK) shotAt = level.maptime + 70;
		if (k == R_DOWN) { GunKit(mo); wasDown = false; }
		if (k == R_RANK) { GunKit(mo); RankStart(); }
		if (k == R_BOSS) { GunKit(mo); BossStart(); }
		Log(String.Format("enter room %d %s", k, NAMES[k]));
	}

	// ---- what a class puts in your hands ---------------------------------------------------------------------------------
	static void Give(PlayerPawn mo, String cn)
	{
		class<Inventory> c = cn;
		if (c && !mo.FindInventory(c)) mo.GiveInventory(c, 1);
	}
	// two guns of the loaded set (the first of slots 2 to 4 that have one), with rounds: every gun class needs one in the
	// hand and a second to swap to
	void GunKit(PlayerPawn mo)
	{
		int n = 0;
		for (int s = 2; s <= 4 && n < 2; s++)
		{
			if (mo.player.weapons.SlotSize(s) <= 0) continue;
			let c = mo.player.weapons.GetWeapon(s, 0);
			if (!c) continue;
			n++;
			if (!mo.FindInventory(c)) mo.GiveInventory(c, 1);
			let g = Weapon(mo.FindInventory(c));
			if (g) for (int a = 0; a < 2; a++)
			{
				class<Inventory> at = a == 0 ? g.AmmoType1 : g.AmmoType2;
				if (!at) continue;
				let am = mo.FindInventory(at);
				int want = max(1, GetDefaultByType(at).MaxAmount / 2);
				if (!am) mo.GiveInventory(at, want);
				else if (am.Amount < want) am.Amount = want;
			}
		}
	}
	void GrenadeKit(PlayerPawn mo)
	{
		if (!There("RSQGN_Grenade")) return;
		Give(mo, "RSQGN_Grenade");
		String an = "RSQGN_Ammo";
		class<Inventory> ac = an;
		let am = ac ? mo.FindInventory(ac) : null;
		if (ac && !am) mo.GiveInventory(ac, 6);
		else if (am && am.Amount < 6) am.Amount = 6;
	}

	// ---- 1 FITTING: Tactical Rig's mirror, held while the room is yours; the main hand holsters, the off hand draws -------
	void FitStart(PlayerPawn mo)
	{
		let rig = Svc("RSQTR_RigService");
		if (!rig) return;
		for (int h = 0; h < 2; h++) lastDraw[h] = rig.GetInt("rig.drawtic", "", h, 0, mo);
	}
	void FigureUp(int k, PlayerPawn mo)
	{
		let rig = Svc("RSQTR_RigService");
		let sp = Spot(100 * k + 7);
		if (!rig || !sp || DEMO[k] == "") return;
		rig.GetInt("mirror.at", "", 0, 0, sp);
		rig.GetInt("mirror.show", "BOTH", -1, 0, mo);
		mirrorOn = true;
	}
	void MirrorDown()
	{
		if (!mirrorOn) return;
		mirrorOn = false;
		let rig = Svc("RSQTR_RigService");
		let mo = Player();
		if (rig && mo) { rig.GetInt("mirror.hide", "", 0, 0, mo); rig.GetInt("mirror.at", "", 0, 0, null); }
	}
	void FitTick(PlayerPawn mo)
	{
		let rig = Svc("RSQTR_RigService");
		if (!rig) return;
		// the mirror is not saved by Tactical Rig: asked again when it says it is down (a load)

		// a holster: the event (NetworkProcess), then the rig says that gun hangs in a holster
		if (pendTic >= 0)
		{
			if (level.maptime - pendTic > 8) pendTic = -1;
			else if ((pendGun != "None" && rig.GetInt("rig.holster", pendGun, 0, 0, mo) >= 0)
				|| (pendWas != "None" && pendWas != "" && rig.GetInt("rig.holster", pendWas, 0, 0, mo) >= 0))
			{
				pendTic = -1;
				fitHolster = true;
				React(teacher[R_FIT], "HOLSTERED", C_GOOD);
				if (!fitDraw) Say(R_FIT, "OFF HAND: DRAW IT");
				Log("fitting: main hand holster");
			}
		}
		// a draw, per hand ("rig.drawtic" moves: synced play state, set by the draw itself)
		for (int h = 0; h < 2; h++)
		{
			int dt = rig.GetInt("rig.drawtic", "", h, 0, mo);
			if (dt == lastDraw[h] || dt < 0) continue;
			lastDraw[h] = dt;
			Log(String.Format("fitting: draw, %s hand", h == 1 ? "off" : "main"));
			if (h == 1) { fitDraw = true; React(teacher[R_FIT], "DRAWN", C_GOOD); if (!fitHolster) Say(R_FIT, "MAIN HAND: HOLSTER IT"); }
		}
		if (fitHolster && fitDraw) OpenRoom(R_FIT);
	}

	// THE GHOST HAND'S LOOP (owner 09:28: "have the ghost hands repeating their holstering loop until the player does it"):
	// Tactical Rig answers "ghost.demo" in ui scope with the network event that plays the move once (as How To Play's SHOW
	// ME rows ask it); asked again every 100 tics (a move is 70) while FITTING waits: the holster, then the off hand's draw
	ui int ghostAt, fillSent, callSent;
	override void UiTick()
	{
		if (!active) return;
		// THE BOSS, with RSQ Boss loaded: its own doors (handler.zs): "rsqmb_fill" <permille> sets the meter (1000: full,
		// ready), "rsqmb_callin" 1 calls the fight from a full meter as its own wrist card does (no guardrail holds it back)
		if (bossFill != fillSent) { fillSent = bossFill; EventHandler.SendNetworkEvent("rsqmb_fill", bossFill); }
		if (bossCall != callSent) { callSent = bossCall; EventHandler.SendNetworkEvent("rsqmb_callin", 1); }
		if (cur < 0 || DEMO[cur] == "" || open[cur] || dark[cur] || level.maptime < ghostAt) return;
		ghostAt = level.maptime + 100;
		let rig = Svc("RSQTR_RigService");
		if (!rig) return;
		String ev = rig.GetStringUI("ghost.demo", (cur == R_FIT && fitHolster) ? "offdraw" : DEMO[cur]);
		if (ev.Length() > 0) EventHandler.SendNetworkEvent(ev);
	}

	// ---- 2 GUNS: the lock counts hits; the gun is left a few rounds so the reload comes. A reload, by hand or the set's
	// own: the magazine (of a gun's two ammo types the one with the smaller cap) goes UP in the tic its reserve goes DOWN
	static bool CanReload(Weapon w) { return w && w.FindState("Reload") && w.AmmoType1 && w.AmmoType2 && w.AmmoType1 != w.AmmoType2; }
	static Inventory, Inventory MagRes(Weapon w)
	{
		if (!CanReload(w) || !w.Ammo1 || !w.Ammo2) return null, null;
		if (w.Ammo2.MaxAmount <= w.Ammo1.MaxAmount) return w.Ammo2, w.Ammo1;
		return w.Ammo1, w.Ammo2;
	}
	void GunsStart(PlayerPawn mo)
	{
		gunHits = 0; reloads = 0; lastMag = -1;
		Inventory mag, res;
		[mag, res] = MagRes(mo.player.ReadyWeapon);
		if (mag && res) { mag.Amount = min(mag.Amount, DRY_ROUNDS); res.Amount = max(res.Amount, res.MaxAmount / 2); }
	}
	void GunsTick(PlayerPawn mo)
	{
		let w = mo.player.ReadyWeapon;
		Inventory mag, res;
		[mag, res] = MagRes(w);
		Class<Weapon> wc = null;
		if (w) wc = w.GetClass();
		if (!mag || !res) { lastGun = wc; lastMag = -1; return; }
		if (wc == lastGun && lastMag >= 0 && mag.Amount > lastMag && res.Amount < lastRes)
		{
			reloads++;
			React(teacher[R_GUNS], "RELOADED", C_GOOD);
			Say(R_GUNS, ASK[R_GUNS]);
			Log(String.Format("guns: reload %d", reloads));
			if (gunHits >= GUN_HITS) OpenRoom(R_GUNS);
		}
		else if (mag.Amount == 0 && lastMag > 0) Say(R_GUNS, "EMPTY: RELOAD");
		lastGun = wc; lastMag = mag.Amount; lastRes = res.Amount;
	}

	// ---- 4 HANDS: the teacher names each blow (RSQ Melee's "punch.kind"); 11 SLOW: a hit while the world is slowed ------
	override void WorldThingDamaged(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		// a teacher that is hit shows it (owner 09:28: "is the hit me guy supposed to not respond to any damage at all?"):
		// its pain frames and its pain sound for a moment, a pop in its colour
		for (int k = 0; k < NR; k++)
		{
			let t = teacher[k];
			if (t != e.Thing || (k == R_BOSS && bossLive)) continue;
			let ps = t.FindState("Pain");
			if (ps && level.maptime >= painUntil[k]) { t.SetState(ps, true); t.tics = 10; painUntil[k] = level.maptime + 10; t.A_StartSound(t.PainSound, CHAN_VOICE); }
			Pop(t, TCOL[k], 1.0);
		}
		if (e.Thing == teacher[R_HANDS] && cur == R_HANDS)
		{
			let ml = Svc("RSQML_Service");
			int kind = ml ? ml.GetInt("punch.kind", "", 0, 0, e.Inflictor) : -1;
			if (kind >= 0 && kind <= 2) { React(e.Thing, PUNCHES[kind], TCOL[R_HANDS]); if (!open[R_HANDS]) Say(R_HANDS, "NOW PUNCH THE SWITCH"); }
			else React(e.Thing, "USE YOUR FISTS", TCOL[R_HANDS]);
		}
		if (e.Thing == teacher[R_SLOW] && cur == R_SLOW && !open[R_SLOW])
		{
			let sm = Svc("RSQSM_Service");
			if (sm && sm.GetInt("slowmo.active", "", 0, 0, e.DamageSource) == 1) OpenRoom(R_SLOW);
			else React(e.Thing, "TOO SLOW", TCOL[R_SLOW]);
		}
	}
	override void WorldThingDied(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		if (bossLive && e.Thing == teacher[R_BOSS])
		{
			Log("the Boss is down");
			Pop(e.Thing, TCOL[R_BOSS], 3.0);
			Wave(e.Thing, TCOL[R_BOSS]);
			teacher[R_BOSS] = null;
			OpenRoom(R_BOSS);
		}
	}

	// ---- 5 SEND IT BACK: a slow shot every 2.5 s, Doom's own missile aimed by hand; the lock takes only a shot of ours
	// that a hand sent back ---------------------------------------------------------------------------------------------------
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
	}
	bool ShotBack(Actor inflictor)
	{
		if (shots.Find(inflictor) == shots.Size()) return false;
		let ml = Svc("RSQML_Service");
		return (ml && ml.GetInt("returned.by", "", 0, 0, inflictor) >= 0) || (inflictor.target is "PlayerPawn");
	}

	// ---- 8 REACH: the key, then a barrel at the brick panel --------------------------------------------------------------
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

	// ---- 11 SLOW: the teacher slides along its ice, far too fast to hit; slowed with the world --------------------------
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

	// ---- 12 DOWN: RSQ SlowMo's Last Stand, asked by name ("down" 1 while the player is DOWN, "down.left" the real tics left
	// on DEATH IN). God mode is off while the lesson runs (WorldTick) and the player is held at a little health, so the
	// room's monster (Common, unhurt until you are DOWN) lands a killing hit. DOWN: KILL YOUR TARGET ("down.target").
	// Up again: the door opens. With two seconds left on the clock the room kills the target in the player's name.
	void DownTick(PlayerPawn mo)
	{
		let sm = Svc("RSQSM_Service");
		if (!sm) return;
		bool isDown = sm.GetInt("down", "", mo.PlayerNumber(), 0, null) == 1;
		if (isDown)
		{
			// (RSQ SlowMo takes the monster that downed you away in teleport fog and stands its copy up as the TARGET: the
			// room's monster is gone by now, and the target is asked for by name)
			if (!wasDown) { wasDown = true; Say(R_DOWN, "KILL YOUR TARGET"); Log("down: the player is DOWN"); }
			int left = sm.GetInt("down.left", "", mo.PlayerNumber(), 0, null);
			if (left >= 0 && left < 70 && level.maptime % 5 == 0)
			{
				let it = ThinkerIterator.Create("Actor");
				Actor a;
				while (a = Actor(it.Next()))
				{
					if (!a.bISMONSTER || a.health <= 0 || a.bFRIENDLY) continue;
					if (sm.GetInt("down.target", "", 0, 0, a) <= 0) continue;
					Log(String.Format("down: the clock is nearly out, the room kills the target %s", Cls(a)));
					a.DamageMobj(mo, mo, a.health + 100, 'None', DMG_FORCED);
				}
			}
			return;
		}
		if (wasDown) { if (mo.health > 0) OpenRoom(R_DOWN); return; }
		// before the hit: you are left a little health; the room's monster cannot be killed and wants only you
		if (mo.health > 10) { mo.health = 10; mo.player.health = 10; }
		if (!downMob || downMob.bDestroyed || downMob.health <= 0)
		{
			let sp = Spot(100 * R_DOWN + 6);
			String cn = (bd && There("RifleZombie")) ? "RifleZombie" : "ZombieMan";
			class<Actor> c = cn;
			downMob = (sp && c) ? Actor.Spawn(c, sp.pos, bd ? NO_REPLACE : ALLOW_REPLACE) : null;
			if (downMob) { downMob.ClearCounters(); downMob.angle = downMob.AngleTo(mo); Pop(downMob, 0xE0E0E0, 1.5); }
			return;
		}
		downMob.health = 100000;
		downMob.target = mo;
	}
	void DownEnd(PlayerPawn mo)
	{
		if (downMob && !downMob.bDestroyed && downMob.health > 0) downMob.Destroy();
		downMob = null;
		if (mo && mo.health > 0 && mo.health < 100) { mo.health = 100; mo.player.health = 100; }
	}

	// ---- 13 MONSTER TIERS: RSQ Monsters' World Tier (the server cvar rsq_mon_worldtier, set by name as RSQ Boss's Rank
	// sets it). The room saves it, starts at Common, and ranks it up one colour after each of the first two waves; it and
	// RSQ Boss's Rank (rsqmb_rank) are put back when the room is done or left. With the ladder off (rsq_mon_bdtier) each
	// wave is retiered in place. A World Tier change recolours every kit monster: the teachers are set back (Recolour).
	bool TierLadder()
	{
		if (!Svc("RSQMN_RosterService") || !CVar.FindCVar("rsq_mon_worldtier")) return false;
		let on = CVar.FindCVar("rsq_mon_bdtier");
		return !on || on.GetBool();
	}
	void SetWorld(int t)
	{
		let c = CVar.FindCVar("rsq_mon_worldtier");
		if (c) c.SetInt(clamp(t, 1, 13));
	}
	void RankStart()
	{
		waveNo = -1; waveWait = true; waveAt = level.maptime + 35; tierNow = 1;
		ladder = TierLadder();
		if (ladder && !tierTouched)
		{
			let c = CVar.FindCVar("rsq_mon_worldtier");
			tierSaved = clamp(c.GetInt(), 1, 13);
			let r = CVar.FindCVar("rsqmb_rank");
			rankSaved = r ? r.GetFloat() : -999;
			tierTouched = true;
		}
		if (ladder) SetWorld(1);
		Log(String.Format("monster tiers: %s, World Tier was %d, now Common", ladder ? "the World Tier moves" : "no ladder (each wave retiered)", tierSaved));
	}
	void TierRestore()
	{
		if (!tierTouched) return;
		tierTouched = false;
		SetWorld(tierSaved);
		rankRestoreAt = level.maptime + 20;    // after RSQ Boss's Rank has seen the tier change
		Log(String.Format("monster tiers: the World Tier put back to %d", tierSaved));
	}
	void RankRestore()
	{
		let r = CVar.FindCVar("rsqmb_rank");
		if (r && rankSaved > -900) r.SetFloat(rankSaved);
		rankSaved = -999;
	}
	void Recolour()
	{
		let mn = Svc("RSQMN_RosterService");
		if (!mn) return;
		for (int k = 0; k < NR; k++)
		{
			let t = teacher[k];
			if (!t || (k == R_BOSS && bossLive)) continue;
			if (mn.GetInt("tier", "", 0, 0, t) != TIERS[k]) mn.GetInt("retier", "", TIERS[k], 1.0, t);
		}
	}
	void RankTick(PlayerPawn mo)
	{
		int alive = 0;
		for (int i = 0; i < tierMobs.Size(); i++) if (tierMobs[i] && !tierMobs[i].bDestroyed && tierMobs[i].health > 0) alive++;
		if (!waveWait && alive == 0)
		{
			Log(String.Format("monster tiers: wave %d %s cleared", waveNo + 1, WAVE_NAME[waveNo]));
			tierMobs.Clear();
			if (waveNo >= 2) { OpenRoom(R_RANK); return; }
			tierNow++;
			if (ladder) SetWorld(tierNow);
			let t = teacher[R_RANK];
			React(t, "RANKED UP", WAVE_RGB[tierNow - 1]);
			Say(R_RANK, "NOW " .. WAVE_NAME[tierNow - 1], WAVE_RGB[tierNow - 1]);
			Pop(t, WAVE_RGB[tierNow - 1], 2.0);
			Wave(t, WAVE_RGB[tierNow - 1]);
			waveWait = true;
			waveAt = level.maptime + 50;
			tierShowAt = level.maptime + 40;
			return;
		}
		// what the rank-up means, 40 tics on (the change made and followed), with the real numbers read back by name: RSQ
		// Boss's "power.colour" (your damage from the monsters' colour, thousandths) and RSQ Score's "crit.chance.base"
		if (tierShowAt > 0 && level.maptime >= tierShowAt)
		{
			tierShowAt = 0;
			let mb = Svc("RSQMB_Service");
			let sc = Svc("RS_ScoreService");
			int dmg = -1, crit = -1;
			if (mb) { int v = mb.GetInt("power.colour", "", 0, 0, mo); if (v > 0) dmg = (v - 1000 + 5) / 10; }
			if (sc) { int v = sc.GetInt("crit.chance.base", "", 0, 0, mo); if (v >= 0) crit = (v + 5) / 10; }
			String txt = "";
			if (dmg >= 0) txt = String.Format("YOU DEAL +%d%% DAMAGE", dmg);
			if (crit >= 0) txt = txt .. String.Format("%s%d%% CRIT", txt == "" ? "" : ", ", crit);
			if (txt != "") React(teacher[R_RANK], txt, WAVE_RGB[tierNow - 1], 4.0);
			Log(String.Format("monster tiers: ranked up to %s: damage %+d%%, crit %d%% (-1: not loaded)", WAVE_NAME[tierNow - 1], dmg, crit));
		}
		if (!waveWait || level.maptime < waveAt) return;
		waveWait = false;
		waveNo++;
		let mn = Svc("RSQMN_RosterService");
		for (int i = 0; i < 3; i++)
		{
			let sp = Spot(100 * R_RANK + 6 + i);
			if (!sp) continue;
			String cn = i == 1 ? "DoomImp" : "ZombieMan";
			if (bd) { String b = i == 1 ? "Imp" : "RifleZombie"; if (There(b)) cn = b; }
			class<Actor> c = cn;
			let a = c ? Actor.Spawn(c, sp.pos, bd ? NO_REPLACE : ALLOW_REPLACE) : null;
			if (!a) continue;
			a.ClearCounters();
			a.angle = a.AngleTo(mo);
			if (mn && !ladder && tierNow > 1) for (int n = 0; n < 10 && mn.GetInt("tier", "", 0, 0, a) != tierNow; n++) mn.GetInt("retier", "", tierNow, 1.0, a);
			tierMobs.Push(a);
			Pop(a, WAVE_RGB[tierNow - 1], 1.5);
		}
		Log(String.Format("monster tiers: wave %d %s, %d up", waveNo + 1, WAVE_NAME[waveNo], tierMobs.Size()));
	}

	// ---- 14 THE BOSS: called from the plate, or by RSQ Boss's own call (the pulse check's pose, and Use). The teacher is
	// let go: it is the Boss, at BOSS_HP ------------------------------------------------------------------------------------
	// WITH RSQ BOSS LOADED AND ITS FIGHTS ON the room runs the real thing: the real meter fills on your HUD (in a game:
	// kills fill it), CALL THE BOSS (the plate, or RSQ Boss's own call: the inside of the off wrist to your eyes, and Use),
	// RSQ Boss's own fight lands (its banner, its music, its thralls), and its kiosk stands after the win. The door opens
	// when the fight is over. A win ranks the World Tier up: it and RSQ Boss's Rank are put back as the room is done or left.
	bool BossIsReal()
	{
		let mb = Svc("RSQMB_Service");
		return mb && mb.GetInt("bossfights", "", 0, 0, null) == 1;
	}
	void BossStart()
	{
		if (!BossIsReal()) { bossReal = 0; return; }
		bossReal = 1; bossFill = 0; bossFillAt = level.maptime + 35; bossCallAt = 0; bossForce = false;
		if (TierLadder() && !tierTouched)
		{
			tierSaved = clamp(CVar.FindCVar("rsq_mon_worldtier").GetInt(), 1, 13);
			let r = CVar.FindCVar("rsqmb_rank");
			rankSaved = r ? r.GetFloat() : -999;
			tierTouched = true;
		}
		Say(R_BOSS, "KILLS FILL THE METER");
		Log("the Boss: RSQ Boss's own fight; its meter fills");
	}
	void BossTick(PlayerPawn mo, int tag)
	{
		if (bossReal > 0)
		{
			let mb = Svc("RSQMB_Service");
			bool fight = mb && mb.GetInt("bossfight", "", 0, 0, null) == 1;
			if (bossReal == 1 && level.maptime >= bossFillAt)
			{
				bossFillAt = level.maptime + 25;
				bossFill = min(1000, bossFill + 200);
				if (bossFill >= 1000) { bossReal = 2; Say(R_BOSS, "CALL THE BOSS"); Pop(teacher[R_BOSS], TCOL[R_BOSS], 2.0); }
			}
			else if (bossReal == 2)
			{
				if (fight) { bossReal = 3; Say(R_BOSS, ""); React(teacher[R_BOSS], "BOSS!", TCOL[R_BOSS]); Wave(teacher[R_BOSS], TCOL[R_BOSS]); Log("the Boss: the fight is on"); }
				else if (tag == TAG_CALL && bossCallAt == 0) { bossCall++; bossCallAt = level.maptime; }
				// RSQ Boss could not land its fight here (its roster reads the map's monster types; the Tutorial has none of
				// its own): the room's teacher is the Boss, as without RSQ Boss
				else if (bossCallAt > 0 && level.maptime - bossCallAt > 70) { bossReal = 0; bossForce = true; Log("the Boss: RSQ Boss's fight did not land; the teacher is the Boss"); }
			}
			else if (bossReal == 3 && !fight) { Log("the Boss: the fight is over"); OpenRoom(R_BOSS); }
			if (bossReal > 0) return;
		}
		if (bossLive) return;
		bool use = (mo.player.cmd.buttons & BT_USE) != 0;
		bool call = tag == TAG_CALL || bossForce;
		if (!call && use && !useWas)
		{
			let rd = Svc("RSQGC_GCopyService");
			if (!rd) rd = Svc("RSQMB_GCopyService");
			if (rd && rd.GetInt("pulse", "", 1, 0, mo) == 2) call = true;
		}
		useWas = use;
		if (!call) return;
		let t = teacher[R_BOSS];
		if (!t) { OpenRoom(R_BOSS); return; }
		bossLive = true;
		Say(R_BOSS, "");
		React(t, "BOSS!", TCOL[R_BOSS]);
		Pop(t, TCOL[R_BOSS], 3.0);
		Wave(t, TCOL[R_BOSS]);
		t.bFRIENDLY = false; t.bNEVERTARGET = false; t.bNOPAIN = false; t.bDONTTHRUST = false; t.bNOINFIGHTING = false;
		t.health = BOSS_HP;
		t.target = mo;
		let s = t.FindState("See");
		if (s) t.SetState(s);
		Log("the Boss is called");
	}

	// what a lock was hit by: true opens it
	bool LockHit(int room, int slot, Actor inflictor, Actor source, Name mod)
	{
		if (open[room] || cur != room) return false;
		let pl = PlayerPawn(source);
		let t = teacher[room];
		bool ok = false;
		String hint = "";
		if (room == R_GUNS && pl)
		{
			gunHits++;
			bool needReload = CanReload(pl.player.ReadyWeapon) && reloads < 1;
			if (gunHits >= GUN_HITS && !needReload) ok = true;
			else if (gunHits >= GUN_HITS) hint = "NOW RELOAD";
			else if (gunHits % 2 == 0) React(t, String.Format("%d", GUN_HITS - gunHits), TCOL[room]);
		}
		else if (room == R_TWO && pl)
		{
			// the gun that fired: the hand whose trigger was down last (a gun in each hand: the off hand's shot is its gun's)
			let ow = pl.player.OffhandWeapon;
			String g = (ow && fireOff > fireMain) ? Cls(ow) : Cls(pl.player.ReadyWeapon);
			if (lockGun[slot] == g) { }
			else if (lockGun[1 - slot] == g) hint = "THE OTHER GUN";
			else
			{
				lockGun[slot] = g;
				if (lockGun[0] != "" && lockGun[1] != "") ok = true;
				else { React(t, "ONE", C_GOOD); Say(room, "OTHER GUN, OTHER LOCK"); }
			}
		}
		else if (room == R_BACK) ok = inflictor && ShotBack(inflictor);
		else if (room == R_SHIELD) { ok = mod == 'Saw'; if (!ok && pl) hint = "USE THE DISC"; }
		else if (room == R_SABER) { ok = mod == 'Saber'; if (!ok && pl) hint = "USE THE SABER"; }
		else if (room == R_FIRE) { ok = Named(inflictor, "grenade") || Named(inflictor, "rsqgn_"); if (!ok && pl) hint = "USE A GRENADE"; }
		Log(String.Format("lock %d.%d hit by %s (%s, %s): %s", room, slot, Cls(inflictor), Cls(source), mod, ok ? "opens" : "no"));
		if (ok) OpenRoom(room);
		else if (hint != "" && t) React(t, hint, TCOL[room]);
		return ok;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (!active) return;
		// the console's way past a lock: netevent rsqct_class_open <room>
		if (e.Name == "rsqct_class_open" && e.Args[0] >= 0 && e.Args[0] < NR) { OpenRoom(e.Args[0]); return; }
		// FITTING: a holster by the main hand: the gun in it as the event came and as the last tic ended (the rig's own
		// handler may have taken it already), confirmed by "rig.holster" in FitTick
		if (e.Name == "rsqtr_holster" && cur == R_FIT && e.Player >= 0 && e.Player < MAXPLAYERS && players[e.Player].mo)
		{
			pendGun = Cls(players[e.Player].ReadyWeapon);
			pendWas = prevReady;
			pendTic = level.maptime;
		}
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
	int room, slot;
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
		if (h && h.active) h.LockHit(room, slot, inflictor, source, mod);
		return 0;
	}
}
