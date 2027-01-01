// THE TUTORIAL -- the map RSQCLASS (2026-12-14; the owner: "the visualrewards system and in game letters can be used to
// give our colored monsters some instructive capacity", "it's just a tutorial for a ton of new systems", "use GITD to
// give some color and life to what you make, visual rewards, etc"). The map is written by tools/classroom/gen_classroom.py.
//
// WHAT IT IS. A path of rooms. In each stands a TEACHER: a monster of RSQ Monsters' ladder at one colour, held still. Its
// colour is the room's: the line round the walls, the one instruction over its head (Visual Rewards' held word, three
// words or so), Glow In The Dark's lean, flare and tierMobs. The room's way out is shut by a LOCK that only the class's
// move opens, so nothing here has to judge the player: the door opens because the move was made.
//   20 YOUR BODY       Cyan     the first room: a mirror, and what RSQ Avatar gives you (look down, reset, hands, touch, the finger, the kick)
//    0 THE DOOR        Common   a door with no switch: a hand lifts it (RSQ Melee's Lift Doors), Use opens it
//    1 THE WHEEL       FireBlu  you came in with fists only; your guns are on the Wheel: open it and take one
//      HOLSTERS         Brown    your mirror figure stands up; holster with the main hand, draw with the off hand
//    2 GUNS            Purple   the lock takes eight hits and the gun is left four rounds: a reload on the way
//    3 TWO HANDS       FireBlu  two locks, each must be hit with a different gun (a holster, or the Wheel)
//      HANDS           Gray     punch the teacher three times (RSQ Melee names each blow): the door opens
//    5 SWAT            Blue     it throws slow shots: swat one; then its bullets
//    6 SHIELDSAW       Black    the lock takes only the thrown disc (damage type Saw)
//    7 SABER           White    the lock takes only the blade (damage type Saber)
//    8 REACH           Abyss    the key is behind bars: pull it to your hand (RSQ Distance Grab); then a barrel thrown at
//                               the brick panel
//    9 GRENADES  Yellow   the lock is behind a waist-high wall: only a grenade's blast reaches it
//   10 GRAPPLE (was OFF THE FLOOR until 2026-12-15 05:49, owner: "it could say GRAPPLE TEST or something")   Green    acid wall to wall, the exit on a ledge 96 up: the grapple. (No RSQ Grapple: the stairs)
//   11 SLOW            Cyan     it slides along its ice too fast to hit; with the world slowed (RSQ SlowMo) a hit opens
//   12 DOWN            Brown    god mode is off here and you are left little health: its monster's killing hit puts you
//                               DOWN (RSQ SlowMo's Last Stand); kill your target and you get up. The room kills the target
//                               for you if the DEATH IN clock is nearly out, so the room cannot kill you
//   13 MONSTER TIERS   Common   three waves; RSQ Monsters' real World Tier goes up one colour after each of the first two
//                               (Common, Green, Blue) and is put back as it was when the room is done or left
//   14 THE BOSS        Red      RSQ Boss's real meter fills; its Start Fight card turns gold on the inside of your off
//                               wrist; Use on it opens the door. No Boss is fought here, no Big Boss can come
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
	const NR = 32;
	const TAG_ROOM = 100;
	const TAG_DOOR = 200;
	const TAG_DOOR2 = 300;
	const TAG_EXIT = 190;
	const TAG_LOBBY = 195;  // the lobby between the wings: no lesson
	const TAG_GATE = 191;   // the way out's teleporter pad
	const TAG_CALL = 150;            // THE BOSS's plate
	const C_GREY = 0x909090;
	const C_GOOD = 0x40FF60;
	const GUN_HITS = 8;              // GUNS: hits the lock takes
	const DRY_ROUNDS = 4;            // ...and the rounds the gun is left with
	enum ERoom { R_DOOR, R_WHEEL, R_FIT, R_GUNS, R_TWO, R_HANDS, R_BACK, R_SHIELD, R_SABER, R_REACH, R_FIRE, R_FLOOR, R_SLOW, R_DOWN, R_RANK, R_BOSS, R_HOLD, R_SMOKE, R_FORCE, R_LIGHT, R_BODY, R_RIP, R_WHIP, R_GADGET };   // R_HOLD (HEADLOCK) stands after HANDS in the map; its number is the last

	static const String NAMES[] = { "THE DOOR", "THE WHEEL", "HOLSTERS", "GUNS", "TWO HANDS", "HANDS", "HADOUKEN", "SHIELDSAW", "SABER",
		"REACH", "GRENADES", "GRAPPLE", "SLOW", "DOWN", "MONSTER TIERS", "THE BOSS", "HEADLOCK", "SMOKE BREAK", "THE FORCE", "FLASHLIGHT AND FLARE", "YOUR BODY", "YOUR COMPANION", "THE WHIP", "GADGETS",
		"ORDERS", "HIS GUNS", "TEAMWORK", "HIS TOYS", "YOUR BACKUP", "VERSUS", "WHO HE IS", "SQUAD TACTICS" };
	static const int TIERS[] = { 1, 8, 6, 4, 8, 9, 3, 12, 13, 11, 7, 2, 5, 6, 1, 10, 9, 8, 13, 13, 5, 2, 6, 7, 2, 4, 3, 7, 5, 10, 13, 6 };
	static const int TCOL[] = { 0xE0E0E0, 0x60A0FF, 0xB08040, 0xC060FF, 0x60A0FF, 0xA0A0A0, 0x4090FF, 0x606060, 0xFFFFFF, 0x8040C0,
		0xFFE040, 0x40FF40, 0x40FFFF, 0xB08040, 0xE0E0E0, 0xFF3030, 0xA0A0A0, 0x60A0FF, 0xFFFFFF, 0xFFFFFF, 0x40FFFF, 0x40FF40, 0xB08040, 0xFFE040,
		0x40FF40, 0xC060FF, 0x4090FF, 0xFFE040, 0x40FFFF, 0xFF3030, 0xFFFFFF, 0xB08040 };
	static const String BODY[] = { "ZombieMan", "DoomImp", "DoomImp", "ChaingunGuy", "DoomImp", "HellKnight", "DoomImp", "HellKnight",
		"Revenant", "DoomImp", "Fatso", "Cacodemon", "Cacodemon", "DoomImp", "ZombieMan", "BaronOfHell", "DoomImp", "DoomImp", "DoomImp", "DoomImp", "ZombieMan", "ZombieMan", "DoomImp", "ZombieMan", "", "", "", "", "", "", "", "" };
	static const String BODY_BD[] = { "RifleZombie", "Imp", "Imp", "ChaingunGuy1", "Imp", "HellKnight2", "Imp", "HellKnight2",
		"Revenant1", "Imp", "Mancubus", "Cacodemon_", "Cacodemon_", "Imp", "RifleZombie", "BaronofHell2", "Imp", "Imp", "Imp", "Imp", "RifleZombie", "RifleZombie", "Imp", "RifleZombie", "", "", "", "", "", "", "", "" };
	// (owner 2026-12-31: the words were shorthand nobody could follow. These are plainer)
	static const String ASK[] = { "PRESS THE RED BUTTON", "OPEN THE WHEEL", "HOLSTER YOUR GUN", "SHOOT THE RED LOCK", "HOLD RIGHT GRIP, PRESS A", "PUNCH ME",
		"PUNCH IT BACK", "BLOCK MY SHOT", "CUT ME", "PULL THE KEY", "GRENADE: BELT, PIN, THROW", "GRAPPLE ME: RIGHT STICK CLICK",
		"CROSS YOUR WRISTS", "TAKE THE HIT", "KILL A FEW", "KILLS FILL THE METER", "GRAB ME: OFF GRIP", "HAVE A SMOKE", "FORCE PUSH ME", "OFF GRIP TWICE, FAST", "LOOK DOWN AT YOURSELF", "WATCH THIS", "CRACK IT AT ME", "TRY THESE", "", "", "", "WATCH THIS", "", "", "", "" };
	// the class a room needs ("" none)
	static const String NEEDS[] = { "", "wr_RigService", "RSQTR_RigService", "", "", "RSQML_Service", "RSQML_Service", "SSQ_ShieldSaw",
		"UBQS_Saber", "RSQDG_ThrowService", "RSQGN_Grenade", "RSQGR_Service", "RSQSM_Service", "RSQSM_Service", "", "RSQMB_Service", "RSQML_Service", "RSQTR_RigService", "UBQS_SaberService", "RSQFF_Handler", "RSQAV_Handler", "RSQCO_Service", "RSQWP_Service", "RSQGA_Service", "RSQCO_Service", "RSQCO_Service", "RSQCO_Service", "RSQCO_Service", "RSQCO_Service", "RSQCO_Service", "RSQCO_Service", "RSQCO_Service" };
	static const String PUNCHES[] = { "JAB", "HOOK", "UPPERCUT" };
	// THE BOARD IS A CHECKLIST (owner 2026-12-14 10:21): each room's one board (the map's line 900 + k) lists its steps; a
	// step the script sees done turns green: the board's texture is swapped for RQBkkmm (room kk, mm the done steps as hex
	// bits; tools/classroom/gen_classroom.py draws one for every combination). NSTEP: how many steps each room's board has.
	static const int NSTEP[] = { 2, 4, 3, 4, 3, 5, 2, 6, 3, 4, 4, 5, 3, 2, 3, 2, 4, 6, 4, 4, 5, 4, 5, 6, 6, 5, 6, 6, 4, 3, 6, 7 };
	// THE REST OF EACH MOD (owner 2026-12-14 12:19, the 12:12 table): steps a room asks beside the one that opens its lock.
	// XTRA: their bits. The room's own move calls Finish; the door opens when that and every extra step are done.
	// (owner 2026-12-15 05:38: "the hook 'double jump slowmo hook another', and the shield perfect block, should be
	// tested": SHIELDSAW's sixth step, bit 5, and GRAPPLE's first two, the kick and the chain, are asked for the door as the rest are)
	static const int XTRA[] = { 0, 0, 4, 12, 0, 0, 2, 39, 6, 8, 12, 7, 4, 0, 0, 0, 0, 0, 0, 7, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 };
	bool core[NR];
	void Finish(int k)
	{
		bool was = core[k];
		core[k] = true;
		if ((stepsDone[k] & XTRA[k]) == XTRA[k]) OpenRoom(k);
		else if (!was) Say(k, "MORE ON THE BOARD");
	}
	void Extra(int k, int bit, String word)
	{
		if (open[k] || (stepsDone[k] & (1 << bit))) return;
		Step(k, bit);
		React(teacher[k], word, C_GOOD);
		if (core[k] && (stepsDone[k] & XTRA[k]) == XTRA[k]) OpenRoom(k);
	}
	int stepsDone[NR];
	void Step(int k, int bit)
	{
		if (k < 0 || k >= NR || (stepsDone[k] & (1 << bit))) return;
		stepsDone[k] |= 1 << bit;
		BoardShow(k);
		if (!open[k]) { Pulse(k, C_GOOD, 2); Pop(teacher[k], C_GOOD, 1.0); }
		Log(String.Format("room %d %s: step %d done", k, NAMES[k], bit + 1));
	}
	// LEFT-HANDED (owner 2026-12-15 03:19: "the boards need to change with the control scheme, we advertise left hand
	// support"): QuestZDoom's left-handed scheme (vr_control_scheme 10 or more) swaps the hands, so the modifier is the LEFT
	// grip, the main hand's stick is the LEFT one and its buttons are X / Y (howto.zs DrawControls says from where). A room
	// whose board names a controller has a second set of textures, RQLkkmm (tools/classroom/gen_classroom.py lefty), and
	// the wall chart a second picture, RQCTRL02; a room that names none has only RQB. Looked at once a second (HandSkin):
	// change the scheme in the menu and the walls follow.
	static bool Lefty() { let cs = CVar.FindCVar("vr_control_scheme"); return cs && cs.GetInt() >= 10; }
	// the teacher's words: the main hand's first button is A, X when left-handed
	static String Hand(String txt)
	{
		if (!Lefty()) return txt;
		txt.Replace("GRIP + A", "GRIP + X");
		txt.Replace("PRESS A", "PRESS X");
		// (the words name the grip and the sticks: the left-handed scheme swaps them, as the boards' LEFTY_WORDS do)
		txt.Replace("RIGHT GRIP", "LEFT GRIP");
		txt.Replace("RIGHT STICK", "#STICK#");
		txt.Replace("LEFT STICK", "RIGHT STICK");
		txt.Replace("#STICK#", "LEFT STICK");
		return txt;
	}
	transient int skin;   // 0 not looked at yet (a load asks again), 1 right-handed walls, 2 left-handed
	void HandSkin()
	{
		int want = Lefty() ? 2 : 1;
		if (skin == want) return;
		skin = want;
		TextureID c1 = TexMan.CheckForTexture("RQCTRL01", TexMan.Type_Any);
		TextureID c2 = TexMan.CheckForTexture("RQCTRL02", TexMan.Type_Any);
		if (c1.IsValid() && c2.IsValid())
		{
			TextureID to = want == 2 ? c2 : c1;
			for (int i = 0; i < level.Lines.Size(); i++)
			{
				for (int sd = 0; sd < 2; sd++)
				{
					Side d = level.Lines[i].sidedef[sd];
					if (!d) continue;
					TextureID m = d.GetTexture(Side.mid);
					if ((m == c1 || m == c2) && m != to) d.SetTexture(Side.mid, to);
				}
			}
		}
		for (int k = 0; k < NR; k++) BoardShow(k);
		// a word a teacher is holding that names a button is said again in the other hand's words (its room's colour)
		for (int k = 0; k < NR; k++) if (said[k] != "" && Hand(said[k]) != saidAs[k]) Say(k, said[k]);
		Log(String.Format("the walls are %s-handed", want == 2 ? "left" : "right"));
	}
	void BoardShow(int k)
	{
		let tx = TexMan.CheckForTexture(String.Format("RQB%02d%02X", k, stepsDone[k]), TexMan.Type_Any);
		// THE BOSS, once its fight is called: the second board (gen_classroom.py BOARD 115), its two lines ticked by fightBits
		if (k == R_BOSS && fightOn) { let fx = TexMan.CheckForTexture(String.Format("RQB115%02X", fightBits), TexMan.Type_Any); if (fx.IsValid()) tx = fx; }
		if (Lefty() && !(k == R_BOSS && fightOn))
		{
			let lx = TexMan.CheckForTexture(String.Format("RQL%02d%02X", k, stepsDone[k]), TexMan.Type_Any);
			if (lx.IsValid()) tx = lx;
		}
		if (!tx.IsValid()) return;
		let it = level.CreateLineIdIterator(900 + k);
		int i;
		while ((i = it.Next()) >= 0) level.Lines[i].sidedef[0].SetTexture(Side.mid, tx);
	}
	// THE FIGURE (owner 2026-12-14 09:40: "any room that needs to show the rig has to have it always in one place when we
	// enter the room, with it repeating the motions it is supposed to be teaching"): in these rooms the avatar's copy of
	// you stands on the room's pad (the map's spot +7) from the moment you come in until the room is done, and the ghost
	// hand plays the room's move over and over ("" no figure). HOLSTERS: the holster, then the off hand's draw.
	static const String DEMO[] = { "", "", "holster", "", "", "", "", "shield", "saber", "", "nade", "", "", "", "", "pulse", "", "", "", "flare", "", "", "", "", "", "", "", "", "", "", "", "" };

	bool active, started, bd, leaving;
	int godSet, notSet, jumpAt;
	int exWas;   // the Big Boss bar (permille) as THE BOSS found it, -1 none kept (Start)
	bool exShown; int fightOnAt;
	Actor teacher[NR];
	Vector3 home[NR];
	bool open[NR], dark[NR];
	String said[NR];
	String saidAs[NR];    // ...as it was shown (Hand: the left-handed words)
	int kitRoom;          // the room (+1) whose kit reset has been done (Enter)
	String heldWas;       // the gun in the main hand as that reset began
	int painUntil[NR];              // a teacher that was hit shows it: its pain frames until this tic
	int cur;                        // the room the player is in (-1 none)
	int tintAt, lastTag;
	String prevReady, prevOff;      // the guns in the hands as the last tic ended
	// HOLSTERS
	bool mirrorOn, fitHolster, fitDraw;
	int pendTic;
	String pendGun, pendWas;
	int lastDraw[2];
	// GUNS
	int gunHits, reloads, lastMag, lastRes;
	Class<Weapon> lastGun;
	// THE WHEEL
	int wheelTic;
	String wheelFrom, wheelOffFrom;
	// HOLSTERS' chest pose, GUNS' two-hand hold, GRENADES's grenade type, the barrel RSQ Melee launched in REACH
	int chestFor, twoFor, fireKind;
	Actor fly; bool flyOn, flyPunched; Vector3 flyPos, barrelPos;
	// THE FORCE: the teacher is let move until this tic; the last tic a saber hand's or the off hand's alt fire was down
	int forceFree, altTic, airFor;
	int shieldAsks, shieldAskAt;
	// HEADLOCK
	Actor dummy; Vector3 dummyHome; int dummyRest, heldFor, dummyBackAt;
	bool boxHeld, boxWas;
	void BoxRestore() { if (!boxHeld) return; let bx = CVar.FindCVar("rsqml_boxing"); if (bx) bx.SetBool(boxWas); boxHeld = false; }
	// REACH: RSQ Melee's Boxing Gloves and Slappers Only are held off while you are in the room, and put back as you leave
	bool reachHeld, reachBoxWas, reachSlapWas;
	void ReachRestore()
	{
		if (!reachHeld) return;
		let bx = CVar.FindCVar("rsqml_boxing"); if (bx) bx.SetBool(reachBoxWas);
		let sl = CVar.FindCVar("rsqml_slappers"); if (sl) sl.SetBool(reachSlapWas);
		reachHeld = false;
	}
	bool lockHeld; int lockPunch, lockPunchTic, freeUntil;
	// HANDS
	int punchN, punchTic, unkTic, pairTic;
	void HandsTick()
	{
		if (unkTic <= 0 || level.maptime <= unkTic) return;
		if (abs(pairTic - unkTic) > 1) { for (int b = 0; b < 3; b++) if (!(stepsDone[R_HANDS] & (1 << b))) { Step(R_HANDS, b); break; } HandsDone(); }
		unkTic = 0;
	}
	// RSQ Melee's two-hand moves (twohand.zs: GROUND POUND, both fists down together; CLEAR OUT, both palms thrust, the
	// two-hand shove; owner 11:09). Their rows are on by default since 2026-12-14; a player who switched them off has them on while he stands in this room,
	// put back as you leave it. Each is seen as Melee's own event for it (rsqml_pair: 0 down, 3 palms thrust).
	// (13:59: with them RSQ Melee's other rows that were Gun Bonsai VR upgrades, all on by default now; on for the whole Tutorial)
	bool pairHeld, pairWas[7];
	static const String PAIRCV[] = { "rsqml_groundpound", "rsqml_clearout", "rsqml_hadouken", "rsqml_wallsplat", "rsqml_heavyhands", "rsqml_guard", "rsqml_headlock_shield" };
	void PairOn()
	{
		if (pairHeld || !There("RSQML_TwoHand")) { if (!There("RSQML_TwoHand")) { Step(R_HANDS, 3); Step(R_HANDS, 4); } return; }
		for (int i = 0; i < 7; i++) { let c = CVar.FindCVar(PAIRCV[i]); if (c) { pairWas[i] = c.GetBool(); c.SetBool(true); } }
		pairHeld = true;
	}
	void PairRestore()
	{
		if (!pairHeld) return;
		for (int i = 0; i < 7; i++) { let c = CVar.FindCVar(PAIRCV[i]); if (c) c.SetBool(pairWas[i]); }
		pairHeld = false;
	}
	void HandsDone()
	{
		if (open[R_HANDS]) return;
		int d = stepsDone[R_HANDS];
		if ((d & 31) == 31) OpenRoom(R_HANDS);
		else if (!(d & 1)) Say(R_HANDS, "JAB: STRAIGHT AT ME");
		else if (!(d & 2)) Say(R_HANDS, "HOOK: ACROSS ME");
		else if (!(d & 4)) Say(R_HANDS, "UPPERCUT: UPWARD");
		else if (!(d & 8)) Say(R_HANDS, "BOTH FISTS DOWN");
		else Say(R_HANDS, "BOTH FISTS FORWARD");
	}
	// the room's floor pulses in its colour this many more times (a step done, a lock opened)
	int pulses, pulseRoom, pulseRgb;
	bool beamed[NR];
	// TWO HANDS
	String lockGun[2];
	int dualTic;                // the tic the Dual key went down (-1 none)
	String dualOff;             // the off hand's gun as it did
	int fireMain, fireOff;      // the tic each hand's trigger was last down
	// SWAT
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
	int bossReal;                   // 0 not begun or done, 1 RSQ Boss's meter fills, 2 full: press Start Fight
	int bossFill, bossFillAt;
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
		// a Boss Thrall Health left at Normal by a quit inside THE BOSS (rig 2026-12-15: the setting is kept in the config)
		let tw = CVar.FindCVar("rsqct_thrall_was");
		if (tw && tw.GetInt() >= 0)
		{
			let c = CVar.FindCVar("rsqmb_thrall_health");
			if (c) c.SetInt(tw.GetInt());
			tw.SetInt(-1);
		}
		let lw = CVar.FindCVar("rsqct_lives_was");
		if (lw && lw.GetInt() > 0)
		{
			let c = CVar.FindCVar("rsqmb_lives");
			if (c) c.SetInt(lw.GetInt());
			lw.SetInt(-1);
		}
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
		PairRestore();
		ThrallRestore();
		NeverOff();
		EdgeOff(Player());
		DgDebugOff();
		BoxRestore();
		ReachRestore();
		DownPlain(false);
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if ((godSet & (1 << i)) && playeringame[i]) players[i].cheats &= ~CF_GODMODE;
			if ((notSet & (1 << i)) && playeringame[i]) players[i].cheats &= ~CF_NOTARGET;
		}
		notSet = 0;
		godSet = 0;
	}
	PlayerPawn Player()
	{
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo) return players[i].mo;
		return null;
	}

	// ---- the series' voice ---------------------------------------------------------------------------------------------
	// who a room's words hang on: its teacher; in YOUR COMPANION he himself
	Actor Who(int k)
	{
		if (!RipRoom(k)) return teacher[k];
		let sv = Svc("RSQCO_Service");
		return sv ? Actor(sv.GetObject("who")) : null;
	}
	void Say(int k, String txt, int rgb = -1)
	{
		let vr = Svc("RSQVR_Service");
		let t = Who(k);
		if (rgb < 0) rgb = TCOL[k];
		String shown = Hand(txt);
		if (vr && t)
		{
			if (saidAs[k] != "" && saidAs[k] != shown) vr.GetInt("word.clear", saidAs[k], 0, 0, t);
			if (shown != "") vr.GetInt("word.hold", shown, rgb, 1.0, t);
		}
		else if (!vr && shown != "" && shown != saidAs[k]) { let mo = Player(); if (mo) mo.A_Print(shown); }
		said[k] = txt;
		saidAs[k] = shown;
	}
	void React(Actor a, String txt, int rgb, double secs = 1.0)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word", txt, rgb, secs, a);
		if (rgb == C_GOOD && cur >= 0) Pulse(cur, C_GOOD, 2);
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
	// GLOW IN THE DARK AS THE ROOM'S ANSWER (owner 10:11: "GITD is being super underused"): the room's whole floor flares
	// in a colour n times, 12 tics apart: its teacher's colour as you come in, green for each step done and for the lock
	void Pulse(int k, int rgb, int n) { pulseRoom = k; pulseRgb = rgb; pulses = n; }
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
		// MONSTER TIERS HAS NO STANDING MONSTER (owner 2026-12-15 21:48 / 21:51: "an unkillable monster spawned in the test
		// arena shooting gallery ... during the green wave"). Every room stands a monster kept at 100000 health to carry
		// its words; here it was a RifleZombie like the waves', in a room whose whole lesson is killing the monsters in
		// it. The room's words hang on its spot instead (RankAt).
		if (k == R_RANK || RipRoom(k)) return;
		let sp = Spot(100 * k + 1);
		if (!sp) return;
		String cn = (bd && There(BODY_BD[k])) ? BODY_BD[k] : BODY[k];
		class<Actor> c = cn;
		if (!c) return;
		let t = Actor.Spawn(c, sp.pos, bd ? NO_REPLACE : ALLOW_REPLACE);
		if (!t) return;
		t.ClearCounters();
		// (RSQ Grapple's claw bites only a monster that counts as a kill, util.zs Biteable: this one never dies)
		if (k == R_FLOOR) t.bCOUNTKILL = true;
		t.angle = sp.angle;
		teacher[k] = t;
		home[k] = sp.pos;
		// (GRAPPLE's second monster's place, set BEFORE the first Hold: since 15:35 Hold itself brings a missing second
		// monster back, and with its place still unset it put it at the map's origin, in THE DOOR's room, and the room had
		// one monster. Owner 2026-12-15 17:10: "there is one monster in this room")
		if (k == R_FLOOR) { buddyHome = sp.pos + (190, 70, 24); buddyHomeSet = true; }
		Hold(k);
		let mn = Svc("RSQMN_RosterService");
		if (mn && TIERS[k] > 1) for (int i = 0; i < 10 && mn.GetInt("tier", "", 0, 0, t) != TIERS[k]; i++) mn.GetInt("retier", "", TIERS[k], 1.0, t);
		// GRAPPLE'S SECOND MONSTER (owner 2026-12-15 05:38: "double jump slowmo hook another ... should be tested"): the
		// chain needs another monster to hook after the kick and the double jump. It hangs over the acid across the room
		// from the teacher, the same body and tier, held to its spot the same way (BuddyHold)
		if (k == R_FLOOR && (!buddy || buddy.bDestroyed))
		{
			let b = Actor.Spawn(c, buddyHome, bd ? NO_REPLACE : ALLOW_REPLACE);
			if (b)
			{
				b.ClearCounters();
				b.bCOUNTKILL = true;
				b.angle = sp.angle;
				buddy = b;
				BuddyHold();
				if (mn && TIERS[k] > 1) for (int i = 0; i < 10 && mn.GetInt("tier", "", 0, 0, b) != TIERS[k]; i++) mn.GetInt("retier", "", TIERS[k], 1.0, b);
			}
		}
	}
	Actor buddy;
	bool buddyHomeSet;
	int buddyBackAt;
	Vector3 buddyHome;
	int floorFrom;       // the tic you came into GRAPPLE: a chain counts from then
	void BuddyHold()
	{
		let b = buddy;
		// (GRAPPLE's second monster comes back the same way, as a copy of the teacher)
		if (b && !b.bDestroyed && b.health <= 0) b = null;
		if (!b || b.bDestroyed)
		{
			buddy = null;
			let t = teacher[R_FLOOR];
			if (started && buddyHomeSet && cur == R_FLOOR && t && !t.bDestroyed && t.health > 0 && level.maptime >= buddyBackAt)
			{
				buddyBackAt = level.maptime + 10;
				let nb = Actor.Spawn(t.GetClass(), buddyHome, NO_REPLACE);
				if (nb)
				{
					nb.ClearCounters();
					nb.bCOUNTKILL = true;
					nb.angle = t.angle;
					buddy = nb;
					let mn = Svc("RSQMN_RosterService");
					if (mn && TIERS[R_FLOOR] > 1) for (int i = 0; i < 10 && mn.GetInt("tier", "", 0, 0, nb) != TIERS[R_FLOOR]; i++) mn.GetInt("retier", "", TIERS[R_FLOOR], 1.0, nb);
					Log("room 11 GRAPPLE: its second monster was gone, a new one is on the spot");
				}
			}
			if (!buddy) return;
			b = buddy;
		}
		b.bFRIENDLY = false;
		b.bNEVERTARGET = true; b.bNOPAIN = true; b.bDONTTHRUST = true; b.bNOTAUTOAIMED = true; b.bNOINFIGHTING = true;
		b.target = null; b.vel = (0, 0, 0);
		if (b.health > 0) { b.health = 100000; RSQCT_Held.Mark(b); }
		if (b.tics != -1) { let st = b.FindState("See"); if (!st) st = b.SpawnState; b.SetState(st, true); b.tics = -1; }
		if ((b.pos - buddyHome).Length() > 0.5) b.SetOrigin(buddyHome, true);
		let mo = Player();
		if (mo && cur == R_FLOOR) b.angle = b.AngleTo(mo);
	}
	int backAt[NR];
	void Hold(int k)
	{
		let t = teacher[k];
		if (k == R_FLOOR) BuddyHold();
		// A TEACHER THAT DIED COMES STRAIGHT BACK (owner 2026-12-15 15:27: "sometimes i kill an enemy in the training room
		// and i have to leave the room and come back, can we just instant spawn another so we don't confuse players").
		// A teacher is topped up to 100000 health every tic, but one blow can still kill it or swap it for a death actor
		// (a fatality, a finisher). The dead one is let go to play out its death; a new one arrives on the spot at once,
		// in the room you are standing in (at most one every 10 tics, in case something kills it as it lands)
		if (t && !t.bDestroyed && t.health <= 0) { t = null; teacher[k] = null; }
		if (!t || t.bDestroyed)
		{
			teacher[k] = null;
			// NOT IN MONSTER TIERS (owner 2026-12-15 21:48 / 21:51: "an unkillable monster spawned in the test arena
			// shooting gallery", "during the green wave"). That room's standing monster is a RifleZombie like the waves',
			// kept at 100000 health: when a stray shot dropped it, this rule stood a fresh one in the middle of the wave,
			// and it could not be killed. There the monsters to kill are the waves: once it is gone it stays gone, and
			// the room's words hang on its spot instead (RankAt).
			if (started && k == cur && k != R_RANK && !RipRoom(k) && !dark[k] && level.maptime >= backAt[k])
			{
				backAt[k] = level.maptime + 10;
				SpawnTeacher(k);
				if (teacher[k]) Log(String.Format("room %d %s: its teacher was gone, a new one is on the spot", k, NAMES[k]));
			}
			return;
		}
		// (RSQ Melee's fists and shove, the ShieldSaw's bash and rings and the Grapple's hook never take a friendly monster:
		// no teacher is anybody's friend. It is frozen, and nothing targets it)
		t.bFRIENDLY = false;
		// HEADLOCK: carried in your off hand, or flying from a throw: not held to its spot
		if (k == R_HOLD && (lockHeld || level.maptime < freeUntil)) { if (t.health > 0) { t.health = 100000; RSQCT_Held.Mark(t); } return; }
		// THE FORCE moves only what can be thrust (QuestSaber Push / Pull / Grip pass a DONTTHRUST monster): this teacher can
		// be, and is left alone while gripped, pulled or flying from a push
		if (k == R_FORCE)
		{
			if (t.health > 0) { t.health = 100000; RSQCT_Held.Mark(t); }
			t.bNEVERTARGET = true; t.bNOPAIN = true; t.bDONTTHRUST = false; t.bNOTAUTOAIMED = true; t.bNOINFIGHTING = true; t.target = null;
			if (cur == k && ForceTick(t)) return;
		}
		// GUNS: RSQ Melee's gun butt shove thrusts what it meets and lands no damage (shove.zs ShoveHit); nothing else can
		// move a teacher (DONTTHRUST), so one that moves while you hold a gun was shoved
		if (k == R_GUNS && cur == k && t.vel.xy.Length() > 0.5)
		{
			let pm = Player();
			if (pm && pm.player.ReadyWeapon && !IsFist(pm, pm.player.ReadyWeapon)) Extra(R_GUNS, 3, "SHOVED");
		}
		t.bNEVERTARGET = true; t.bNOPAIN = true; t.bDONTTHRUST = true; t.bNOTAUTOAIMED = true;
		t.bNOINFIGHTING = true;
		if (k == R_FORCE) t.bDONTTHRUST = false;
		t.target = null; t.vel = (0, 0, 0);
		if (t.health > 0) { t.health = 100000; RSQCT_Held.Mark(t); }
		if (level.maptime < painUntil[k]) return;
		if (t.tics != -1) { let s = t.FindState("See"); if (!s) s = t.SpawnState; t.SetState(s, true); t.tics = -1; }
		if (k != R_SLOW && (t.pos - home[k]).Length() > 0.5) t.SetOrigin(home[k], true);
		let mo = Player();
		if (mo && cur == k) t.angle = t.AngleTo(mo);
	}

	bool Loaded(int k) { return NEEDS[k] == "" || There(NEEDS[k]); }

	void Start(PlayerPawn mo)
	{
		exWas = -1; exShown = false; fightOnAt = 0;
		started = true;
		FistsOnly(mo);
		if (There("RSQML_TwoHand")) PairOn();
		// THE BOSS's SQUAD COMES FROM THESE (owner 15:41: "let me call in non hostile minibosses"): RSQ Miniboss builds a
		// fight from the map's own monster types (bossfight.zs BfScan at tic 10: living, kill-counted, not friendly), and the
		// teachers are none of those. Three types wait, dormant, in a sealed room behind the start (spots 991 to 993)
		static const String ROSTER[] = { "ZombieMan", "DoomImp", "HellKnight" };
		static const String ROSTER_BD[] = { "RifleZombie", "Imp", "HellKnight2" };
		for (int r = 0; r < 3; r++)
		{
			let sp = Spot(991 + r);
			String cn = (bd && There(ROSTER_BD[r])) ? ROSTER_BD[r] : ROSTER[r];
			class<Actor> c = cn;
			if (!sp || !c) continue;
			let a = Actor.Spawn(c, sp.pos, bd ? NO_REPLACE : ALLOW_REPLACE);
			if (a) { a.bDORMANT = true; a.angle = sp.angle; }
		}
		wheelTic = -1;
		for (int k = 0; k < NR; k++)
		{
			// (the teacher arrives when you walk in, Enter: owner 11:05)
			// the locks' hitboxes: spot +2, and TWO HANDS' second at +5
			for (int n = 0; n < 2; n++)
			{
				let sp = Spot(100 * k + (n == 0 ? 2 : 5));
				if (!sp) continue;
				// THE DOOR's button has its own small target, flat against the wall (RSQCT_ButtonLock below)
				let l = RSQCT_Lock(k == R_DOOR ? Actor.Spawn("RSQCT_ButtonLock", sp.pos + (0, 4, 0)) : Actor.Spawn("RSQCT_Lock", sp.pos));
				if (l) { l.ClearCounters(); l.room = k; l.slot = n; Log(String.Format("lock %d.%d at %.0f %.0f %.0f", k, n, l.pos.x, l.pos.y, l.pos.z)); }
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
		if (k == R_DOOR) DoorUnlock();
		level.ExecuteSpecial(11, null, null, false, TAG_DOOR + k, 32);          // Door_Open: stays open
		level.ExecuteSpecial(11, null, null, false, TAG_DOOR2 + k, 32);
		level.ExecuteSpecial(37, null, null, false, TAG_DOOR2 + k, 16, 0, 0);   // Floor_MoveToValue: GRENADES's piece of the wall sinks
		Log(String.Format("room %d %s open%s", k, NAMES[k], quiet ? " (not loaded)" : ""));
		for (int b = 0; b < NSTEP[k]; b++) stepsDone[k] |= 1 << b;
		BoardShow(k);
		if (k == cur) MirrorDown();
		if (k == R_RANK) TierRestore();
		if (k == R_DOWN) DownEnd(Player());
		if (quiet) return;
		Done(k);
	}
	void Done(int k)
	{
		let t = Who(k);
		Say(k, "");
		React(t, "GOOD", C_GOOD);
		Pop(t, TCOL[k], 2.0);
		Wave(t, TCOL[k]);
		Pulse(k, C_GOOD, 5);
		let vr = Svc("RSQVR_Service");
		let mo = Player();
		if (vr && mo) vr.GetInt("toast", NAMES[k] .. ": DONE", C_GOOD, 0, mo);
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
			// BLOCKS LAND ON YOU (owner 15:17, "the shieldsaw does not block"): god mode returns from the damage before any
			// inventory sees it (gzdoom p_interaction.cpp: the CF_GODMODE check, then AbsorbDamage), so the ShieldSaw's held
			// block and the saber's never ran. In these rooms no god mode: your health is kept full instead
			bool blocks = started && (cur == R_SHIELD || cur == R_SABER || cur == R_BACK || (cur >= R_ORDERS && RipBare(cur)));
			// THE BOSS: the fight you call cannot see you (notarget), and is gone when you leave the room
			if (started && cur == R_BOSS) { if (!(players[i].cheats & CF_NOTARGET)) { players[i].cheats |= CF_NOTARGET; notSet |= 1 << i; } }
			else if (notSet & (1 << i)) { players[i].cheats &= ~CF_NOTARGET; notSet &= ~(1 << i); }
			if (lesson || blocks) { if (godSet & (1 << i)) players[i].cheats &= ~CF_GODMODE; }
			else if (!(players[i].cheats & CF_GODMODE)) { players[i].cheats |= CF_GODMODE; godSet |= 1 << i; }
			if (blocks && cur != R_BACKUP && players[i].mo.health > 0 && players[i].mo.health < 100) { players[i].mo.health = 100; players[i].health = 100; }
		}
		if (!started) { if (level.maptime >= 2) Start(mo); return; }
		ArTick();                                            // (SQUAD TACTICS' floor: room_rip.zs)
		StraightTo(mo);
		for (int k = 0; k < NR; k++) Hold(k);
		if (pulses > 0 && level.maptime % 12 == 0) { pulses--; Flare(TAG_ROOM + pulseRoom, pulseRgb); }
		if (level.maptime % 35 == 0) Recolour();
		if (skin == 0 || level.maptime % 35 == 0) HandSkin();
		if (rankRestoreAt > 0 && level.maptime >= rankRestoreAt) { rankRestoreAt = 0; RankRestore(); }

		int tag = mo.CurSector ? mo.CurSector.GetTag(0) : 0;
		if (tag != lastTag) { lastTag = tag; Log(String.Format("player on tag %d at %.0f %.0f %.0f", tag, mo.pos.x, mo.pos.y, mo.pos.z)); }
		// THE WAY OUT'S TELEPORTER (owner 2026-12-16 09:25: "not just walking into it"; 09:55: "MAKE IT A TELEPORT OUT"):
		// the room (190) does nothing; its pad (191) ends the map, with the teleport's flash and sound
		if (tag == TAG_GATE && !leaving) { mo.Spawn("TeleportFog", mo.pos, ALLOW_REPLACE); Leave(); return; }
		int at = (tag >= TAG_ROOM && tag < TAG_ROOM + NR) ? tag - TAG_ROOM : (tag == TAG_CALL ? R_BOSS : tag == TAG_LOBBY ? -1 : cur);
		// THE BOSS'S ROOM IS WHEREVER ITS SQUAD IS (owner 2026-12-15 09:45: "miniboss thralls spawn outside of miniboss room
		// and when i go to kill them room resets"): stepping out of the room sent the whole squad away in fog (SquadGone,
		// below) and the next room began. While any of the called fight still lives, you are still in THE BOSS.
		if (at != cur && cur == R_BOSS && SquadLives()) at = cur;
		if (at != cur)
		{
			if (cur >= 0) Say(cur, "");
			MirrorDown();
			if (cur == R_DOWN) { DownEnd(mo); DownPlain(false); }
			if (cur == R_BOSS) { SquadGone(); ThrallRestore(); NeverOff(); EdgeOff(mo); }
			if (cur == R_REACH) DgDebugOff();
			if (cur == R_GADGET) GdgEnd(mo);
			if (cur >= R_ORDERS) RipLeave(cur, mo);
			if (cur == R_FIT) { let rg = Svc("RSQTR_RigService"); if (rg) rg.GetInt("ghost.home", "", -2, 0, mo); }
			if (cur == R_HOLD) BoxRestore();
			if (cur == R_REACH) ReachRestore();
			if (cur == R_HOLD) { lockHeld = false; freeUntil = 0; }
			if (cur == R_RANK) { TierRestore(); for (int i = 0; i < tierMobs.Size(); i++) if (tierMobs[i] && tierMobs[i].health > 0) tierMobs[i].Destroy(); tierMobs.Clear(); tierAtX.Clear(); tierAtY.Clear(); tierAtZ.Clear(); tierBorn.Clear(); tierHp.Clear(); }
			cur = at;
			tintAt = 0;
			Enter(cur, mo);
		}
		if (mo.player.cmd.buttons & BT_ATTACK) fireMain = level.maptime;
		if (mo.player.cmd.buttons & BT_OFFHANDATTACK) fireOff = level.maptime;
		// (debug) a jump: the button, and how far over the floor 4 tics on (owner 16:52: "why can i not jump at all")
		if (Debug() && (mo.player.cmd.buttons & BT_JUMP) && !(mo.player.oldbuttons & BT_JUMP)) jumpAt = level.maptime;
		if (Debug() && jumpAt > 0 && level.maptime - jumpAt == 4)
			Log(String.Format("jump: %.1f over the floor, vel z %.1f, onground %d, jumpz %.1f, level allows %d, crouch factor %.2f (under 0.75 the engine's own jump is refused; RSQCT_LowJump makes it)", mo.pos.z - mo.floorz, mo.vel.z, mo.player.onground, mo.JumpZ, level.IsJumpingAllowed(), mo.player.crouchfactor));
		if (cur == R_BOSS) { BigBarTick(); SquadTick(); EdgeTick(mo); }
		if (cur >= 0) RoomTick(mo, tag);
		prevReady = Cls(mo.player.ReadyWeapon);
		prevOff = Cls(mo.player.OffhandWeapon);
	}

	// THE MAP'S ORDER, wing by wing since 2026-12-24: YOUR BODY, YOUR COMPANION, the lobby; its gates GUNS, HANDS, POWERS, GEAR, THE FIGHT (gen_classroom.py). Before that, one line (HOLSTERS before THE WHEEL, owner 2026-12-15 02:58: "we need to learn holstering before the wheel has
	// us assign a weapon to a holster"; HEADLOCK after HANDS, THE FORCE after SABER, SMOKE BREAK last)
	// (HADOUKEN, number 6, is not in the map since 2026-12-24: RSQ Melee, now inside RSQ Avatar, sends no shot back with a fist. The shield does that, and SHIELDSAW teaches it)
	static const int MAPORDER[] = { R_BODY, R_RIP,  R_FIT, R_WHEEL, R_GUNS, R_TWO,  R_DOOR, R_HANDS, R_HOLD, R_SHIELD, R_REACH,  R_SABER, R_FORCE, R_WHIP, R_FLOOR, R_SLOW,  R_FIRE, R_LIGHT, R_GADGET,  R_DOWN, R_RANK, R_BOSS, R_SMOKE,  R_ORDERS, R_HISGUNS, R_TEAM, R_SQUAD, R_TOYS, R_BACKUP, R_VERSUS, R_WHO };
	int NextRoom(int k)
	{
		for (int i = 0; i + 1 < MAPORDER.Size(); i++) if (MAPORDER[i] == k) return MAPORDER[i + 1];
		return -1;
	}
	void RoomTick(PlayerPawn mo, int tag)
	{
		// the map's glow leans to this teacher's colour while you are here (asked again every 8 s)
		if (level.maptime >= tintAt)
		{
			tintAt = level.maptime + 280;
			let gd = Svc("RSQGD_Service");
			if (gd) gd.GetInt("event.tint", "", TCOL[cur], 9.0, null);
			// (the rooms' own darkness is the map's, gen_classroom.py LIGHT, owner 2026-12-15 11:55. Not asked of Glow In The
			// Dark's "event.dark": the GITD build on main that day held DarkDoom BLACK for it, the whole view black, rig.)
		}
		// an open exit pulses in the next teacher's colour
		if (open[cur] && level.maptime % 12 == 0) { int nx = NextRoom(cur); Flare(TAG_DOOR + cur, nx >= 0 ? TCOL[nx] : 0xFFFFFF); }
		// a door that is up counts, however it was opened (THE DOOR is lifted by hand; HANDS' switch is the map's own line)
		if (!open[cur] && DoorUp(TAG_DOOR + cur)) { open[cur] = true; for (int b = 0; b < NSTEP[cur]; b++) stepsDone[cur] |= 1 << b; BoardShow(cur); Done(cur); Log(String.Format("room %d %s: its door is up", cur, NAMES[cur])); }
		if (cur == R_SQUAD && open[cur] && !dark[cur]) { RipWing(mo); return; }      // (its floor goes on after the lesson: arena.zs)
		if (open[cur] || dark[cur]) return;
		SkipTick(mo);
		if (open[cur]) return;
		// the figure is not saved by the avatar: asked again when it says it is down (a load)
		if (mirrorOn && level.maptime % 35 == 0) { let rg = Svc("RSQTR_RigService"); if (rg && rg.GetInt("mirror.up", "", 0, 0, mo) == 0) FigureUp(cur, mo); }
		if (cur == R_TWO)
		{
			// DUAL (the weapon sets' RSQ_Dual: BD22 VR, GNRC Reloaded, WoS Reloaded; Brutal Doom's Dual key, +user3): the key
			// goes down, then the off hand holds another gun. Without a set that has it the step is not asked (Enter)
			if (mo.player.cmd.buttons & BT_USER3) { if (dualTic < 0) dualOff = prevOff; dualTic = level.maptime; }
			if (dualTic >= 0 && !(stepsDone[R_TWO] & 1))
			{
				String on = Cls(mo.player.OffhandWeapon);
				if (on != "None" && on != dualOff) { Step(R_TWO, 0); React(teacher[R_TWO], "DUAL", C_GOOD); dualTic = -1; }
				else if (level.maptime - dualTic > 70) dualTic = -1;
			}
			if ((stepsDone[R_TWO] & 7) == 7) OpenRoom(R_TWO);
		}
		else if (cur == R_BODY) BodyTick(mo);
		else if (cur == R_RIP) RipTick(mo);
		else if (cur >= R_ORDERS) RipWing(mo);
		else if (cur == R_WHIP) WhipTick(mo);
		else if (cur == R_GADGET) GdgTick(mo);
		else if (cur == R_DOOR) { DoorLock(); ButtonTick(mo); }
		else if (cur == R_WHEEL) WheelTick(mo);
		else if (cur == R_FIT) { FitExtra(mo); FitTick(mo); FitMirror(mo); }
		else if (cur == R_HOLD) LockTick(mo);
		else if (cur == R_HANDS) HandsTick();
		else if (cur == R_GUNS) GunsTick(mo);
		else if (cur == R_BACK) { if (core[R_BACK]) BulletTick(mo); else BackTick(mo, R_BACK); }
		else if (cur == R_REACH) { DgDebugOn(mo); ReachTick(mo); }
		else if (cur == R_LIGHT) LightTick(mo);
		else if (cur == R_FIRE)
		{
			if (level.maptime % 350 == 0) GrenadeKit(mo);
			if (level.maptime % 10 == 0 && Flying("rsqgn_")) Step(R_FIRE, 0);
			// the next type (RSQ Grenade: alt fire on the grenade hand with the pin in; RSQGN_Service "kind")
			let gs = Svc("RSQGN_Service");
			int kd = gs ? gs.GetInt("kind", "", mo.PlayerNumber(), 0, null) : 0;
			if (fireKind >= 0 && kd != fireKind) Extra(R_FIRE, 2, "NEW TYPE");
			fireKind = kd;
		}
		else if (cur == R_SHIELD)
		{
			// BLOCK, BASH, RINGS, then the disc (SSQ_ScoreService: "blocked" tics since the shield blocked a shot of that
			// monster's, "locked" 1 while a ring is on it). The teacher throws slow shots until one is blocked.
			let ss = Svc("SSQ_ScoreService");
			let t = teacher[R_SHIELD];
			// the shield into the off hand if it is not there (RSQ ShieldSaw's one key, netevent ssq-draw: away -> the off hand)
			bool inHand = Named(mo.player.OffhandWeapon, "ssq_");
			if (inHand) shieldAsks = 2;
			else if (shieldAsks < 2 && level.maptime >= shieldAskAt && !Flying("ssq_disc")) { EventHandler.SendNetworkEvent("ssq-draw"); shieldAsks++; shieldAskAt = level.maptime + 70; }
			// (shots go on until a PERFECT block too, step 6: owner 2026-12-15 05:38 "the shield perfect block should be tested")
			if ((stepsDone[R_SHIELD] & 33) != 33 && inHand) BackTick(mo, R_SHIELD);
			if (ss && t)
			{
				// blocked at the body ("blocked"), or turned in the air by the plate's sweep (guard.zs: the shot is yours then)
				int b = ss.GetInt("blocked", "", 0, 0, t);
				bool turned = false;
				for (int i = 0; i < shots.Size(); i++) if (shots[i] && (shots[i].target is "PlayerPawn" || ss.GetInt("returned", "", 0, 0, shots[i]) == 0)) turned = true;
				if (turned || (b >= 0 && b < 35)) { if (!(stepsDone[R_SHIELD] & 1)) Say(R_SHIELD, "NOW BASH ME"); Extra(R_SHIELD, 0, "BLOCKED"); }
				if (ss.GetInt("locked", "", 0, 0, t) == 1) Extra(R_SHIELD, 2, "RINGED");
				// a PERFECT block: the plate was moving into the shot as it landed (SSQ_ScoreService "perfect", tics since)
				int pf = ss.GetInt("perfect", "", 0, 0, t);
				if (pf >= 0 && pf < 35) Extra(R_SHIELD, 5, "PERFECT!");
			}
			if (level.maptime % 10 == 0 && Flying("ssq_disc")) Step(R_SHIELD, 3);
		}
		else if (cur == R_FLOOR)
		{
			// up on the ledge (96 over the room's floor): the door there opens. In the air on the way: the hook bit
			let sp = Spot(100 * R_FLOOR + 1);
			double up = mo.pos.z - mo.CurSector.floorplane.ZatPoint(mo.pos.xy);
			// THE ORDER (owner 2026-12-15 06:25: "grapple room needs to test grapple kick and double jump and second kick
			// before we latch to top of room, otherwise we have to turn around"): the monsters hang over the acid between you
			// and the ledge, so the board asks the kick (step 1) and the chain (step 2) first, then the wall over the ledge
			// (step 3: RSQ Grapple's own "bite.wall" event; being in the air is no sign of it now, a kick-off is that too)
			// and the ledge (step 4), which opens the door when the first two are done
			let gw = Svc("RSQGR_Service");
			if (gw ? (floorFrom > 0 && gw.GetInt("g2.last", "bite.wall", 0, 0, mo) >= floorFrom) : (up > 24 && mo.vel.Length() > 4)) Step(R_FLOOR, 3);
			if (mo.CurSector.floorplane.ZatPoint(mo.pos.xy) >= 90 && up < 4) { Step(R_FLOOR, 4); Finish(R_FLOOR); }
			// the hook on a monster: you fly to it and kick (RSQGR_Service "g2.mode" 5 the fly-to, "g2.kicked" the monster)
			let gr = Svc("RSQGR_Service");
			let ft = teacher[R_FLOOR];
			if (gr && (gr.GetInt("g2.mode", "", 0, 0, mo) == 5 || (ft && gr.GetInt("g2.kicked", "", 0, 0, ft) >= 0))) Extra(R_FLOOR, 0, "KICKED");
			// THE CHAIN (owner 2026-12-15 05:38): after a kick, jump in the air (the double jump: slow motion, and the monsters
			// in reach are marked), then hook a marked one. RSQ Grapple's "marker" event is that hook (core.zs MARKER HOOKED)
			if (gr && floorFrom > 0 && gr.GetInt("g2.last", "marker", 0, 0, mo) >= floorFrom) Extra(R_FLOOR, 1, "CHAIN!");
			if ((stepsDone[R_FLOOR] & 1) && !(stepsDone[R_FLOOR] & 2) && said[R_FLOOR] != "JUMP IN THE AIR, HOOK THE OTHER ONE") Say(R_FLOOR, "JUMP IN THE AIR, HOOK THE OTHER ONE");
			// THE POUND FROM HIGH (owner 2026-12-15 15:32, in place of the air spike taught here since 14:22: "air spike
			// doesn't work ... change it to be a extra strong ground pound ... double the radius and effects when coming down
			// from high"): in the air, both fists swung down hard: you dive and the Ground Pound lands at twice its size
			// (RSQ Melee twohand.zs DiveTick, its "pound.high"). The board's third line; asked for the door. Without RSQ
			// Melee there is no pound: the line is ticked for you
			let ml = Svc("RSQML_Service");
			if (!ml) Step(R_FLOOR, 2);
			else if (floorFrom > 0 && ml.GetInt("pound.high", "", 0, 0, mo) >= floorFrom) Extra(R_FLOOR, 2, "POUND!");
			if ((stepsDone[R_FLOOR] & 3) == 3 && !(stepsDone[R_FLOOR] & 4) && said[R_FLOOR] != "GROUND POUND WHILE IN THE AIR") Say(R_FLOOR, "GROUND POUND WHILE IN THE AIR");
			if ((stepsDone[R_FLOOR] & 7) == 7 && !(stepsDone[R_FLOOR] & 16) && said[R_FLOOR] != "NOW HOOK THE WALL OVER THE LEDGE") Say(R_FLOOR, "NOW HOOK THE WALL OVER THE LEDGE");
		}
		else if (cur == R_FORCE) SaberBack(mo);
		else if (cur == R_SMOKE) SmokeKey(mo);
		else if (cur == R_SABER)
		{
			SaberBack(mo);
			// the blade stops a shot ("blocked": tics since the saber stopped that monster's attack; a turned shot is yours),
			// and the saber thrown (QuestSaber's UBQS_Thrown in the air)
			let sv = Svc("UBQS_SaberService");
			let t = teacher[R_SABER];
			if (!(stepsDone[R_SABER] & 2)) BackTick(mo, R_SABER);
			if (sv && t)
			{
				int b = sv.GetInt("blocked", "", 0, 0, t);
				bool turned = false;
				for (int i = 0; i < shots.Size(); i++) if (shots[i] && shots[i].target is "PlayerPawn") turned = true;
				if (turned || (b >= 0 && b < 35)) Extra(R_SABER, 1, "BLOCKED");
			}
			if (level.maptime % 5 == 0 && Flying("ubqs_thrown", -1)) Extra(R_SABER, 2, "THROWN");   // (owner 14:16: a thrown saber flies by SetOrigin, its vel 0)
		}
		else if (cur == R_SLOW) SlowTick(mo);
		else if (cur == R_DOWN) DownTick(mo);
		else if (cur == R_RANK) RankTick(mo);
		else if (cur == R_BOSS) BossTick(mo, tag);
	}

	// something of that name is in the air (a thrown grenade, the shield's disc)
	static bool Flying(String part, double minVel = 2)
	{
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a is "Inventory" || a.player) continue;
			if (String.Format("%s", a.GetClassName()).MakeLower().IndexOf(part) == 0 && a.vel.Length() > minVel) return true;
		}
		return false;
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
		// THE TEACHER ARRIVES AS YOU WALK IN, with its beam and sound (owner 11:05: "lets not have them in there already")
		if (!teacher[k]) SpawnTeacher(k);
		Say(k, ASK[k]);
		FigureUp(k, mo);
		let t = teacher[k];
		if (t && !beamed[k]) { beamed[k] = true; let vr = Svc("RSQVR_Service"); if (vr) vr.GetInt("beam", "v2", TCOL[k], 0, t); }
		Pulse(k, TCOL[k], 2);
		Pop(t, TCOL[k], 1.5);
		Wave(t, TCOL[k]);
		// A CLEAN KIT FOR EVERY ROOM (owner 2026-12-15 03:19: "if wheel and holsters have inventory issues just reset the
		// inventory between rooms"): the first time you come into a room that is still shut, every gun holster is empty and
		// unassigned again (the avatar "rig.clear") and every weapon but the fists goes; then the room hands out its own
		// kit, below. So THE WHEEL's holster step starts from a bare rig, whatever HOLSTERS left on your shoulder
		bool fresh = kitRoom != k + 1;
		if (fresh)
		{
			kitRoom = k + 1;
			let hw = mo.player.ReadyWeapon;
			heldWas = (hw && !IsFist(mo, hw)) ? Cls(hw) : "";
			let rg = Svc("RSQTR_RigService");
			int had = rg ? rg.GetInt("rig.clear", "", 0, 0, mo) : -1;
			FistsOnly(mo, true);
			Log(String.Format("room %d %s: kit reset (%d holsters cleared)", k, NAMES[k], had));
		}
		if (k == R_WHIP) WhipStart(mo);
		if (k == R_GADGET) { FistsOnly(mo, true); GdgStart(mo); }
		if (k == R_RIP) { FistsOnly(mo, true); RipStart(); }
		if (k >= R_ORDERS) RipEnter(k, mo);
		if (k == R_BODY) { FistsOnly(mo, true); bodyPose = 0; chestFor = 0; lookFor = 0; layFor = 0; bodyRude = 0; }
		// THE WHEEL: the guns are on the Wheel, your hands start as fists
		if (k == R_WHEEL) { GunKit(mo); FistsUp(mo); wheelTic = -1; }
		// (HOLSTERS asked for a grenade until 2026-12-15 08:02, owner: "remove the first grenade grab prompt from the holster
		// room, and save grenades until this grenade room")
		if (k == R_FIT) { GunKit(mo); fitHolster = false; fitDraw = false; chestFor = 0; FitStart(mo); FitShoulder(mo); }
		if (k == R_LIGHT) { FlareKit(mo); torchHad = false; }
		if (k == R_GUNS)
		{
			GunKit(mo); GunsHand(mo); GunsStart(mo); twoFor = 0;
			let gm = Svc("RSQML_Service");
			let sh = CVar.FindCVar("rsqml_shove");
			if (!gm || (sh && !sh.GetBool())) Step(R_GUNS, 3);
		}
		if (k == R_TWO) { GunKit(mo); lockGun[0] = ""; lockGun[1] = ""; dualTic = -1; if (!There("RSQ_Dual")) Step(R_TWO, 0); }
		if (k == R_HANDS) { punchN = 0; unkTic = 0; pairTic = -9; FistsOnly(mo, true); PairOn(); }
		if (k == R_SMOKE)
		{
			if (exWas >= 0) { EventHandler.SendNetworkEvent("rsqmb_exfill", exWas); Log(String.Format("the Big Boss bar back to %d%%", exWas / 10)); exWas = -1; }
			// two in the pocket (the avatar's RSQTR_CigPack); with Cigarettes switched off the room is not asked
			String ccn = "RSQTR_CigPack";   // (by a String: a class this pk3 does not hold is no compile error then)
			class<Inventory> cc = ccn;
			let tok = cc ? mo.FindInventory(cc) : null;
			if (tok && tok.Amount < 2) tok.Amount = 2;
			let cv = CVar.GetCVar("rsqtr_cig", mo.player);
			if (!cc || (cv && !cv.GetBool())) { Say(k, "CIGARETTES ARE OFF", C_GREY); OpenRoom(k, true); }
		}
		if (k == R_HOLD)
		{
			FistsOnly(mo, true); lockHeld = false; lockPunch = 0; freeUntil = 0; heldFor = 0;
			// THE BOXING GLOVES GO ON HERE (owner 15:53): RSQ Melee's Boxing Gloves row, turned on, puts them on both hands at
			// once (slappers.zs); put back as you leave. The Guard is theirs (guard.zs)
			// (the boxing gloves went on here until 2026-12-15 16:40; owner: "GET THEM OUT". The room no longer touches RSQ
			// Melee's Boxing Gloves setting; the Guard is bare fists')
			BoxRestore();
			if (!dummy || dummy.bDestroyed || dummy.health <= 0)
			{
				// the one by the wall, for the Wall Splat: it can be knocked about (a teacher cannot)
				let sp = Spot(100 * R_HOLD + 3);
				String cn = (bd && There(BODY_BD[R_HOLD])) ? BODY_BD[R_HOLD] : BODY[R_HOLD];
				class<Actor> dc = cn;
				if (sp && dc) { dummy = Actor.Spawn(dc, sp.pos, bd ? NO_REPLACE : ALLOW_REPLACE); dummyHome = sp.pos; }
				if (dummy) { dummy.ClearCounters(); dummy.angle = sp.angle; }
			}
		}
		if (k == R_FLOOR) floorFrom = level.maptime;
		if (k == R_SHIELD) { shieldAsks = 0; shieldAskAt = level.maptime + 10; Give(mo, "SSQ_ShieldSaw"); shotAt = level.maptime + 105; if (!There("SSQ_ScoreService")) { Step(R_SHIELD, 0); Step(R_SHIELD, 1); Step(R_SHIELD, 2); Step(R_SHIELD, 5); } }
		if (k == R_SABER || k == R_FORCE)
		{
			// the saber in the main hand, the off hand empty (the Force is the off hand's, and the saber hand's alt fire)
			FistsOnly(mo);
			Give(mo, "UBQS_Saber");
			String scn = "UBQS_Saber";
			class<Weapon> sc = scn;
			let sw = sc ? Weapon(mo.FindInventory(sc)) : null;
			if (sw && mo.player.ReadyWeapon != sw) mo.player.PendingWeapon = sw;
			shotAt = level.maptime + 105; forceFree = 0; altTic = -99;
		}
		if (k == R_FIRE)
		{
			GrenadeKit(mo); fireKind = -1;
			if (!There("RSQGN_Service")) { Step(R_FIRE, 2); Step(R_FIRE, 3); }
			let tc = CVar.GetCVar("rsqgn_face", mo.player);
			if (tc && !tc.GetBool()) Step(R_FIRE, 3);    // Pin With Your Teeth switched off: not asked
		}
		// (owner 15:29: "i have no gun in the slowmo room")
		if (k == R_SLOW) GunKit(mo);
		if (k == R_REACH && !There("RSQML_FlyingBarrel")) Step(R_REACH, 3);
		if (k == R_REACH)
		{
			gotKey = mo.FindInventory("YellowCard") != null; barrelGone = level.maptime - 100;
			// FREE HANDS (owner 15:57: "i can't grab this key"): Distance Grab stands a hand down while it holds another mod's
			// hand (THE FORCE leaves QuestSaber's Force hand in the off hand) or the shield (its reach.zs BusyWhyNow). Those go.
			// THE GLOVE STAYS (owner 2026-12-15 06:21: "why did you decide to remove my main hand in the distance grab room"):
			// until then every weapon named "glove" went too, and with BD22 VR Reloaded RSQ Melee's RSQ_Glove is the main hand's
			// only fist: it left that hand with no weapon, so no hand was drawn. Distance Grab does not stand down for the
			// glove's class, only while Boxing Gloves or Slappers Only is on (reach.zs MeleeHand), so those two are held off
			// here instead and put back as you leave (ReachRestore).
			Array<Inventory> go;
			for (let i = mo.Inv; i; i = i.Inv)
			{
				if (!Weapon(i)) continue;
				String wn = String.Format("%s", i.GetClassName()).MakeLower();
				if (wn.IndexOf("forcehand") >= 0 || wn.IndexOf("ubqs_") == 0 || wn.IndexOf("ssq_") == 0) go.Push(i);
			}
			if (!reachHeld)
			{
				let bx = CVar.FindCVar("rsqml_boxing");
				let sl = CVar.FindCVar("rsqml_slappers");
				reachBoxWas = bx && bx.GetBool(); reachSlapWas = sl && sl.GetBool(); reachHeld = true;
				if (bx) bx.SetBool(false);
				if (sl) sl.SetBool(false);
			}
			for (int i = 0; i < go.Size(); i++) mo.RemoveInventory(go[i]);
			FistsOnly(mo, true);
		}
		if (k == R_BACK) { shotAt = level.maptime + 70; bulletAt = 0; }
		if (k == R_DOWN) { GunKit(mo); wasDown = false; DownPlain(true); }
		if (k == R_RANK) { GunKit(mo); RankStart(); }
		// THE BIG BOSS BAR (owner 2026-12-15 01:23: "we could have it count as a way to illustrate the big boss meter, and then
		// just reset it in the next room"): the fight you call here counts (RSQ Miniboss fills the Big Boss bar 25% a fight);
		// the bar as it was is kept, and SMOKE BREAK puts it back (netevent rsqmb_exfill <permille>)
		if (k == R_BOSS)
		{
			GunKit(mo); BossStart();
			let ms = Svc("RSQMB_Service");
			if (ms && exWas < 0) exWas = ms.GetInt("ex", "", 0, 0, mo);
		}
		// the gun you walked in with is back in your hand when this room's kit has it too (the reset took it; a kit's last
		// gun would come up instead). THE WHEEL starts on fists and HOLSTERS raises its pistol: not there
		if (fresh && heldWas != "" && k != R_WHEEL && k != R_FIT && !RpHands(k))
		{
			class<Weapon> hc = heldWas;
			let back = hc ? Weapon(mo.FindInventory(hc)) : null;
			if (back && mo.player.ReadyWeapon != back) mo.player.PendingWeapon = back;
		}
		Log(String.Format("enter room %d %s", k, NAMES[k]));
	}

	// THE ARSENAL COMES AS IT IS NEEDED (owner 2026-12-14 10:10: "consider limiting the player arsenal until we need it ...
	// the first thing we should do is start with fists"): the Tutorial starts with slot 1 only (the fists of the loaded
	// set); THE WHEEL gives two guns to take from the Wheel; the shield, the saber and the grenades come in their rooms.
	static bool IsFist(PlayerPawn mo, Weapon w)
	{
		// the fists of the loaded set: a slot 1 weapon that is no blade, saw or whip (RSQ Saber, RSQ ShieldSaw, RSQ Whip
		// and Doom's chainsaw sit in slot 1 too; they come in their own rooms)
		// (owner 2026-12-14 13:45: "you take away some weapons, including the mainhand fist": Brutal Doom's fists are
		// Melee_Attacks, which REPLACES Fist, so the slot lists Fist and never finds them; BD22 VR's are RSQ_Hands, in no
		// slot. Both were taken as guns. Now a fist is also known by what it is, by its name, and by what it replaces.)
		if (!w) return false;
		String n = String.Format("%s", w.GetClassName()).MakeLower();
		if (n.IndexOf("saber") >= 0 || n.IndexOf("saw") >= 0 || n.IndexOf("whip") >= 0 || n.IndexOf("axe") >= 0) return false;
		if (w is "Fist") return true;
		if (n.IndexOf("fist") >= 0 || n.IndexOf("glove") >= 0 || n.IndexOf("melee_attacks") >= 0 || n.IndexOf("rsq_hands") >= 0 || n.IndexOf("forcehand") >= 0 || n.IndexOf("freehand") >= 0) return true;
		bool found; int slot, idx;
		[found, slot, idx] = mo.player.weapons.LocateWeapon(w.GetClass());
		if (found && slot == 1) return true;
		class<Weapon> rc = (class<Weapon>)(Actor.GetReplacee(w.GetClass()));
		if (rc && rc != w.GetClass())
		{
			if (rc is "Fist") return true;
			[found, slot, idx] = mo.player.weapons.LocateWeapon(rc);
			if (found && slot == 1) return true;
		}
		return false;
	}
	// (empty: a set with no fist at all still leaves both hands empty, and RSQ Melee punches with an empty hand)
	void FistsOnly(PlayerPawn mo, bool empty = false)
	{
		Weapon fist = null;
		Array<Inventory> go;
		for (let i = mo.Inv; i; i = i.Inv)
		{
			let w = Weapon(i);
			if (!w) continue;
			if (IsFist(mo, w)) { if (!fist) fist = w; }
			else go.Push(w);
		}
		if (!fist && !empty) return;       // a set with no fist: nothing is taken
		for (int i = 0; i < go.Size(); i++) mo.RemoveInventory(go[i]);
		Fists(mo);
	}
	// the fists in the main hand whatever was coming up (a gun just given may be on its way to the hand)
	void FistsUp(PlayerPawn mo)
	{
		for (let i = mo.Inv; i; i = i.Inv)
		{
			let w = Weapon(i);
			if (!w || !IsFist(mo, w)) continue;
			if (mo.player.ReadyWeapon == w) mo.player.PendingWeapon = WP_NOCHANGE;
			else mo.player.PendingWeapon = w;
			return;
		}
	}
	void Fists(PlayerPawn mo)
	{
		if (mo.player.ReadyWeapon && IsFist(mo, mo.player.ReadyWeapon)) return;      // a fist is in the main hand already
		for (let i = mo.Inv; i; i = i.Inv)
		{
			let w = Weapon(i);
			if (w && IsFist(mo, w)) { mo.player.PendingWeapon = w; return; }
		}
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
		// A PISTOL AND A SHOTGUN (owner 13:45: "make sure we start with a shotgun and a pistol, the gun butt shove needs a
		// two handed weapon to work"): slot 2's pistol and slot 3's shotgun by name (not a super / double / assault one),
		// else the slot's first gun
		for (int s = 2; s <= 3; s++)
		{
			int sz = mo.player.weapons.SlotSize(s);
			if (sz <= 0) continue;
			class<Weapon> c = null;
			for (int i = 0; i < sz && !c; i++)
			{
				let wc = mo.player.weapons.GetWeapon(s, i);
				if (!wc) continue;
				String wn = String.Format("%s", wc.GetClassName()).MakeLower();
				if (s == 2 && wn.IndexOf("pistol") >= 0) c = wc;
				if (s == 3 && (wn.IndexOf("shotgun") >= 0 || wn.IndexOf("shot_gun") >= 0) && wn.IndexOf("super") < 0 && wn.IndexOf("double") < 0 && wn.IndexOf("assault") < 0 && wn.IndexOf("ssg") < 0) c = wc;
			}
			if (!c) c = mo.player.weapons.GetWeapon(s, 0);
			if (!c) continue;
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
	// ---- 19 FLASHLIGHT AND FLARE (RSQ FnF, owner 2026-12-15 08:02). All by name: the flashlight is the off hand's
	// RSQFF_Torch, the flare's state is RSQFF_Service "flare.phase" (2 lit), a thrown flare is an RSQFF_Flare in flight.
	// Take the flashlight, put it back, light a flare, throw it (the throw is the room's own move).
	bool torchHad;
	void FlareKit(PlayerPawn mo)
	{
		String an = "RSQFF_Ammo";
		class<Inventory> ac = an;
		if (!ac) return;
		let am = mo.FindInventory(ac);
		if (!am) mo.GiveInventory(ac, 2);
		else if (am.Amount < 2) am.Amount = 2;
	}
	void LightTick(PlayerPawn mo)
	{
		if (level.maptime % 175 == 0) FlareKit(mo);
		// THE FLASHLIGHT IS ON YOUR HELMET (FnF's default since 2026-12-18; owner 2026-12-24 17:21: "i think we need to lis tthe flashlight quick key too"): the off grip twice, on and off.
		// (until then this room asked for the hand to take it off a clip, which it cannot any more). Lit in the hand counts too (Flashlight Mount: Hand)
		let ts = Svc("RSQFF_TorchService");
		int lit = ts ? ts.GetInt("torch.phase", "", mo.PlayerNumber()) : -1;
		if (lit < 0 && level.maptime % 35 == 0) { Extra(R_LIGHT, 0, "OFF IN ITS MENU"); Extra(R_LIGHT, 1, "OFF IN ITS MENU"); }
		if (lit == 2 && !torchHad) { torchHad = true; Extra(R_LIGHT, 0, "LIGHT"); if (!(stepsDone[R_LIGHT] & 2)) Say(R_LIGHT, "TWICE AGAIN: OFF"); }
		else if (lit >= 0 && lit != 2 && torchHad && !(stepsDone[R_LIGHT] & 2)) { Extra(R_LIGHT, 1, "DARK"); Say(R_LIGHT, "NOW THE FLARE GUN"); }
		let fs = Svc("RSQFF_Service");
		if (fs && fs.GetInt("flare.phase", "", mo.PlayerNumber(), 0, null) < 0 && level.maptime % 35 == 0) { Extra(R_LIGHT, 2, "OFF IN ITS MENU"); Step(R_LIGHT, 3); Finish(R_LIGHT); return; }
		if (fs && fs.GetInt("flare.phase", "", mo.PlayerNumber(), 0, null) >= 1)
		{
			if (!(stepsDone[R_LIGHT] & 4)) Say(R_LIGHT, "FIRE IT");
			Extra(R_LIGHT, 2, "GOT IT");
		}
		if (level.maptime % 5 == 0 && !(stepsDone[R_LIGHT] & 8) && Flying("rsqff_flare")) { Step(R_LIGHT, 3); Finish(R_LIGHT); }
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

	// ---- 1 THE WHEEL: a take from RSQ Wheel (its network events wr_grab / wr_webpick / wr_drag, heard here), then the gun in
	// a hand changes (the Wheel puts the gun up through the engine's own switch: up to a second with Brutal Doom's)
	void WheelTick(PlayerPawn mo)
	{
		if (wheelTic < 0) return;
		if (level.maptime - wheelTic > 70) { wheelTic = -1; return; }
		let pw = mo.player.PendingWeapon;
		String pn = (pw && pw != WP_NOCHANGE) ? Cls(pw) : "None";
		String rn = Cls(mo.player.ReadyWeapon), on = Cls(mo.player.OffhandWeapon);
		bool main = (pn != "None" && pn != wheelFrom) || (rn != "None" && rn != wheelFrom);
		bool off = on != "None" && on != wheelOffFrom;
		if (!main && !off) return;
		wheelTic = -1;
		if (main) { Step(R_WHEEL, 0); React(teacher[R_WHEEL], "MAIN HAND", C_GOOD); if (!(stepsDone[R_WHEEL] & 2)) Say(R_WHEEL, "NOW YOUR OFF HAND"); }
		if (off) { Step(R_WHEEL, 1); React(teacher[R_WHEEL], "OFF HAND", C_GOOD); if (!(stepsDone[R_WHEEL] & 1)) Say(R_WHEEL, "NOW YOUR MAIN HAND"); }
		WheelDone();
	}

	// its secondary actions (RSQ Wheel's own "wr_alt" <hand>: alt fire on a card): the off hand's puts the gun in the off
	// hand and leaves the ring up; the main hand's, then a trigger on a holster ring ("wr_webpick"), assigns the gun to
	// that holster (with RSQ Avatar; without it the board's fourth step is not asked)
	bool wheelAltMain;
	void WheelDone()
	{
		int need = There("RSQTR_RigService") ? 15 : 7;
		if (!There("RSQTR_RigService")) stepsDone[R_WHEEL] |= 8;
		if ((stepsDone[R_WHEEL] & need) == need) OpenRoom(R_WHEEL);
		else if ((stepsDone[R_WHEEL] & 3) == 3) Say(R_WHEEL, (stepsDone[R_WHEEL] & 4) ? "RIGHT GRIP + MAIN TRIGGER" : "RIGHT GRIP + OFF TRIGGER");
	}

	// ---- 2 HOLSTERS: the avatar's mirror, held while the room is yours; the main hand holsters, the off hand draws -------
	void FitStart(PlayerPawn mo)
	{
		let rig = Svc("RSQTR_RigService");
		if (!rig) return;
		for (int h = 0; h < 2; h++) lastDraw[h] = rig.GetInt("rig.drawtic", "", h, 0, mo);
	}
	// THE DEMO SPOT IS THE MAIN HAND'S SHOULDER, AND NOTHING IS ASSIGNED (owner 15:49 and 2026-12-15 02:58: "make the demo
	// holster spot a shoulder"; 03:42: "why does the shoulder belong to the pistol"): the kit's pistol comes up in the main
	// hand and the ghost's holster and draws are shown at that shoulder ("ghost.home") until you leave. No gun is given a
	// holster by the room: an assigned holster takes only its own gun (the avatar), so the shotgun was refused at the lit
	// shoulder. Any gun into any empty holster is the step.
	void FitShoulder(PlayerPawn mo)
	{
		let rig = Svc("RSQTR_RigService");
		// THE SHOTGUN COMES UP (owner 2026-12-15 16:15: "change the holster weapon to a shotgun"; 11:44: the pistol drew
		// giant on the mirror's shoulder): the kit's shotgun (GunKit's own pick, by name), else any slot 3 gun you hold,
		// else the pistol as before
		Weapon g = null;
		for (int pass = 0; pass < 3 && !g; pass++)
		{
			int slot = pass < 2 ? 3 : 2;
			for (int i = 0; i < mo.player.weapons.SlotSize(slot) && !g; i++)
			{
				let wc = mo.player.weapons.GetWeapon(slot, i);
				if (!wc) continue;
				String wn = String.Format("%s", wc.GetClassName()).MakeLower();
				if (pass == 0 && !((wn.IndexOf("shotgun") >= 0 || wn.IndexOf("shot_gun") >= 0) && wn.IndexOf("super") < 0 && wn.IndexOf("double") < 0 && wn.IndexOf("assault") < 0 && wn.IndexOf("ssg") < 0)) continue;
				g = Weapon(mo.FindInventory(wc));
			}
		}
		if (g && mo.player.ReadyWeapon != g) mo.player.PendingWeapon = g;
		if (rig) rig.GetInt("ghost.home", "", -1, 0, mo);
	}
	void FigureUp(int k, PlayerPawn mo)
	{
		let rig = Svc("RSQTR_RigService");
		let sp = Spot(100 * k + 7);
		if (!rig || !sp || DEMO[k] == "") return;
		// NO MIRROR IN THE BOSS'S ROOM (owner 2026-12-15 09:44 and 17:14: "wtf is a mirror of me doing in the boss room")
		if (k == R_BOSS) return;
		rig.GetInt("mirror.at", "", 0, 0, sp);
		// HOLSTERS lights the main hand's shoulder, the test holster (owner 02:58)
		String lit = "BOTH";
		if (k == R_FIT) lit = FitLit();
		if (lit == "") return;
		rig.GetInt("mirror.show", lit, -1, 0, mo);
		mirrorOn = true;
		fitLitWas = lit;
	}
	// HOLSTERS SHOWS THE STEP YOU ARE ON, AND STOPS WHEN IT IS DONE (owner 2026-12-15 07:13: "holster room mirror keeps
	// doing holster gesture over and over even after i do it, keeps shoulder holster brightly lit entire time even after i
	// pass checks"). Until then the ghost looped the holster or the off draw, and the shoulder stayed lit, until the
	// room's door opened, the grenade and the recenter still to do. Now the next step not done decides both: the shoulder
	// and the holster move, the shoulder and the off hand's draw, the belt and the grenade, the chest and the recenter;
	// with all four done nothing is lit and the ghost is still.
	int FitNext()
	{
		for (int b = 0; b < 3; b++) if (!(stepsDone[R_FIT] & (1 << b))) return b;
		return -1;
	}
	String FitLit()
	{
		int b = FitNext();
		if (b == 0 || b == 1) { let cs = CVar.FindCVar("vr_control_scheme"); return (cs && cs.GetInt() >= 10) ? "LSH" : "RSH"; }
		return b == 2 ? "CHEST" : "";
	}
	String fitLitWas;
	void FitMirror(PlayerPawn mo)
	{
		if (!mirrorOn) return;
		String lit = FitLit();
		if (lit == fitLitWas) return;
		fitLitWas = lit;
		let rig = Svc("RSQTR_RigService");
		if (!rig) return;
		if (lit == "") MirrorDown();
		else rig.GetInt("mirror.show", lit, -1, 0, mo);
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
		// (the room assigned the main hand's gun to the shoulder here every 10 tics until 2026-12-15 03:42: removed, see
		// FitShoulder. The ghost is pinned to the shoulder by "ghost.home", not by an assignment)
		// the mirror is not saved by the avatar: asked again when it says it is down (a load)

		// a holster: the event (NetworkProcess), then the rig says that gun hangs in a holster
		if (pendTic >= 0)
		{
			if (level.maptime - pendTic > 8) pendTic = -1;
			else if ((pendGun != "None" && rig.GetInt("rig.holster", pendGun, 0, 0, mo) >= 0)
				|| (pendWas != "None" && pendWas != "" && rig.GetInt("rig.holster", pendWas, 0, 0, mo) >= 0))
			{
				pendTic = -1;
				fitHolster = true;
				Step(R_FIT, 0);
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
			if (h == 1) { fitDraw = true; Step(R_FIT, 1); React(teacher[R_FIT], "DRAWN", C_GOOD); if (!fitHolster) Say(R_FIT, "MAIN HAND: HOLSTER IT"); }
		}
		if (fitHolster && fitDraw) Finish(R_FIT);
	}

	// THE GHOST HAND'S LOOP (owner 09:28: "have the ghost hands repeating their holstering loop until the player does it"):
	// the avatar answers "ghost.demo" in ui scope with the network event that plays the move once (as How To Play's SHOW
	// ME rows ask it); asked again every 100 tics (a move is 70) while HOLSTERS waits: the holster, then the off hand's draw
	ui int ghostAt, fillSent, callSent;
	override void UiTick()
	{
		if (!active) return;
		// THE BOSS, with RSQ Boss loaded: its own doors (handler.zs): "rsqmb_fill" <permille> sets the meter (1000: full,
		// ready), "rsqmb_callin" 1 calls the fight from a full meter as its own wrist card does (no guardrail holds it back)
		if (bossFill != fillSent) { fillSent = bossFill; EventHandler.SendNetworkEvent("rsqmb_fill", bossFill); }
		if (cur < 0 || DEMO[cur] == "" || open[cur] || dark[cur] || level.maptime < ghostAt) return;
		if (cur == R_BOSS && (stepsDone[R_BOSS] & 1)) return;
		ghostAt = level.maptime + 100;
		let rig = Svc("RSQTR_RigService");
		if (!rig) return;
		String move = DEMO[cur];
		if (cur == R_FIT)
		{
			static const String FITMOVE[] = { "holster", "offdraw", "recenter" };
			int nb = -1;
			for (int b = 0; b < 3 && nb < 0; b++) if (!(stepsDone[R_FIT] & (1 << b))) nb = b;
			if (nb < 0) return;
			move = FITMOVE[nb];
		}
		String ev = rig.GetStringUI("ghost.demo", move);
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
	// THE PISTOL IS IN YOUR HAND AS YOU COME IN (owner 2026-12-15 16:16: "you disarm me when i go to the shoot the lock
	// room and i have to go get a gun from the wheel but im told i have 4 shots and i dont"): the kit reset left you on
	// fists with the guns only in the inventory. The kit's pistol comes up in the main hand (slot 2, by name, else its
	// first gun you hold), and the gun in hand is SET to 4 rounds, not capped at 4 (DryGun: a gun given with an empty
	// magazine stayed empty under a board that says it has 4)
	void GunsHand(PlayerPawn mo)
	{
		Weapon g = null;
		for (int pass = 0; pass < 2 && !g; pass++)
			for (int i = 0; i < mo.player.weapons.SlotSize(2) && !g; i++)
			{
				let wc = mo.player.weapons.GetWeapon(2, i);
				if (!wc) continue;
				if (pass == 0 && String.Format("%s", wc.GetClassName()).MakeLower().IndexOf("pistol") < 0) continue;
				g = Weapon(mo.FindInventory(wc));
			}
		if (g && mo.player.ReadyWeapon != g) mo.player.PendingWeapon = g;
		Log(String.Format("guns: %s comes up in the main hand", g ? Cls(g) : "no slot 2 gun to bring up"));
	}
	void GunsStart(PlayerPawn mo)
	{
		gunHits = 0; reloads = 0; lastMag = -1; driedGun = null;
		// nothing to reload only when no gun you carry has a magazine (it was asked of the gun in hand as you came in: take
		// another from the Wheel and the step could never be done)
		bool any = false;
		for (let i = mo.Inv; i; i = i.Inv) if (Weapon(i) && CanReload(Weapon(i))) any = true;
		if (!any) Step(R_GUNS, 1);
		DryGun(mo);
	}
	// the gun in hand is left with 4 rounds (once a gun, until the reload is done), so a reload comes soon whichever you hold
	Class<Weapon> driedGun;
	void DryGun(PlayerPawn mo)
	{
		let w = mo.player.ReadyWeapon;
		if (!w || (stepsDone[R_GUNS] & 2) || w.GetClass() == driedGun) return;
		Inventory mag, res;
		[mag, res] = MagRes(w);
		if (!mag || !res) return;
		driedGun = w.GetClass();
		mag.Amount = min(DRY_ROUNDS, max(mag.MaxAmount, DRY_ROUNDS)); res.Amount = max(res.Amount, res.MaxAmount / 2);
		Log(String.Format("guns: %s left with %d rounds, %d in reserve", Cls(w), mag.Amount, res.Amount));
	}
	void GunsTick(PlayerPawn mo)
	{
		DryGun(mo);
		let w = mo.player.ReadyWeapon;
		Inventory mag, res;
		[mag, res] = MagRes(w);
		Class<Weapon> wc = null;
		if (w) wc = w.GetClass();
		// both hands on the gun (the engine's own two-hand steadying, WF_TWOHANDSTABILIZED), held a third of a second
		// ...or seen from the hands: the off hand, holding nothing, 10 to 70 cm from the gun hand and further out from you
		bool two = (mo.player.WeaponState & WF_TWOHANDSTABILIZED) != 0;
		if (!two && mo.OverrideAttackPosDir && w && !IsFist(mo, w) && (!mo.player.OffhandWeapon || IsFist(mo, mo.player.OffhandWeapon)))
		{
			let uc = CVar.FindCVar("vr_vunits_per_meter");
			double upm = uc ? uc.GetFloat() : 34.0;
			if (upm < 8) upm = 34.0;
			double gap = (mo.AttackPos - mo.OffhandPos).Length();
			two = gap >= 0.10 * upm && gap <= 0.70 * upm && (mo.OffhandPos.xy - mo.pos.xy).Length() >= (mo.AttackPos.xy - mo.pos.xy).Length() + 0.08 * upm;
		}
		if (two) { if (++twoFor >= 12) Extra(R_GUNS, 2, "STEADY"); }
		else twoFor = 0;
		if (!mag || !res) { lastGun = wc; lastMag = -1; return; }
		if (wc == lastGun && lastMag >= 0 && mag.Amount > lastMag && res.Amount < lastRes)
		{
			reloads++;
			Step(R_GUNS, 1);
			React(teacher[R_GUNS], "RELOADED", C_GOOD);
			Say(R_GUNS, ASK[R_GUNS]);
			Log(String.Format("guns: reload %d", reloads));
			if (gunHits >= GUN_HITS) Finish(R_GUNS);
		}
		else if (mag.Amount == 0 && lastMag > 0) Say(R_GUNS, "EMPTY: RELOAD");
		lastGun = wc; lastMag = mag.Amount; lastRes = res.Amount;
	}

	// ---- 4 HANDS: the teacher names each blow (RSQ Melee's "punch.kind"); 11 SLOW: a hit while the world is slowed ------
	// THE DOOR's button (the map's line special 112 with value 254; its faces are line id 950): pressed by a palm, a punch
	// or Use (RSQ Melee's Palm Flips Switches and Melee Opens Switches use the line as Use does), it turns green
	override void WorldLineActivated(WorldEvent e)
	{
		if (!active || !e.ActivatedLine || e.ActivatedLine.special != 112) return;
		if (e.ActivatedLine.args[1] != 254) return;
		// NOT FROM ACROSS THE ROOM (owner 2026-12-15 15:34: "the first room the button presses itself before we get too
		// close"): RSQ Melee's Melee Opens Switches works a switch the way Use does, from the pawn and 64 units out, on
		// any swing of a hand, so walking up with your arms moving pressed it. In VR the press counts only with a hand
		// within BTN_REACH of the button's wall (as a blow on it already had to be, AtButton)
		let pm = PlayerPawn(e.Thing);
		if (pm && pm.player && !AtButton(ButtonLock(), null, pm, BTN_TOUCH)) { Log("the door's button: used from too far, not pressed"); return; }
		PressButton();
	}
	// SMOKE BREAK'S KEY (owner 2026-12-15 15:34 and 15:35: "the cig room should have a key in it and teach us to use the
	// key on the door to get out"; "a pedestal that raises with a key on it once we light a cigarette and thats how we
	// exit"): lighting the cigarette raises the pedestal (the map's sector 400 + R_SMOKE, 40 up) with a red card on it
	// (spot 100k + 3); the room's door is locked for that card and yours to lift (RSQ Melee's hand lift and Use both ask
	// the engine's key check). Taking the key is the board's fifth line; the door going up finishes the room.
	bool keyUp;
	void RaiseKey()
	{
		if (keyUp) return;
		keyUp = true;
		level.ExecuteSpecial(23, null, null, false, 400 + R_SMOKE, 8, 40);   // Floor_RaiseByValue
		let sp = Spot(100 * R_SMOKE + 3);
		if (sp)
		{
			let key = Actor.Spawn("RedCard", sp.pos, ALLOW_REPLACE);
			if (key) key.ClearCounters();
			Log(String.Format("smoke break: the pedestal rises with the key (%s at %.0f %.0f %.0f)", Cls(key), sp.pos.x, sp.pos.y, sp.pos.z));
		}
		else Log("smoke break: the pedestal rises (no spot for the key)");
	}
	void SmokeKey(PlayerPawn mo)
	{
		// the pocket never runs dry in here (one is lost by A away from the lips, or by seven seconds unlit: with none left the key never rose)
		if (!keyUp && !open[R_SMOKE] && level.maptime % 35 == 0) { String cn = "RSQTR_CigPack"; class<Inventory> cc = cn; let tok = cc ? mo.FindInventory(cc) : null; if (cc && !tok) mo.GiveInventory(cc, 2); else if (tok && tok.Amount < 2) tok.Amount = 2; }
		if (!keyUp || open[R_SMOKE] || (stepsDone[R_SMOKE] & 16) || level.maptime % 7) return;
		if (mo.CheckKeys(1, false, true)) { Step(R_SMOKE, 4); Say(R_SMOKE, "LIFT THE DOOR"); }
	}
	// THE BUTTON UNLOCKS THE DOOR (owner 2026-12-15 06:33: "why does the button in the first room do nothing, and why does
	// it trigger when i walk close to it"; 07:07 "fix the button"). Until then the door lifted whether the button was
	// pressed or not. Now the door's lines lose their special (Door_Raise 12) until the press gives it back, with the
	// switch's sound; RSQ Melee's hand lift and Use both go by that special, so neither moves the door before.
	Array<int> doorLocked;
	bool doorLockTried;
	void DoorLock()
	{
		if (doorLockTried) return;
		doorLockTried = true;
		if ((stepsDone[R_DOOR] & 1) || open[R_DOOR]) return;
		let st = level.CreateSectorTagIterator(TAG_DOOR + R_DOOR);
		int si;
		while ((si = st.Next()) >= 0)
		{
			Sector sec = level.sectors[si];
			for (int i = 0; i < sec.lines.Size(); i++)
			{
				Line l = sec.lines[i];
				if (l.special != 12) continue;
				l.special = 0;
				doorLocked.Push(l.Index());
			}
		}
		Log(String.Format("the door: %d lines locked until the button is pressed", doorLocked.Size()));
	}
	void DoorUnlock()
	{
		for (int i = 0; i < doorLocked.Size(); i++) level.lines[doorLocked[i]].special = 12;
		doorLocked.Clear();
	}
	// A BLOW ON THE BUTTON IS A HAND AT THE BUTTON. The lock that hears blows stands 44 units into the room, and a hand
	// carried through it at walking speed counted as a punch: the button "pressed" as you walked up. Now a blow of your
	// own hands counts only with a hand within BTN_REACH of the wall the button is in; a shot or a thrown thing counts
	// as before.
	// PUNCHABLE AGAIN (owner 2026-12-15 16:13: "make it punchable"). Since 06:59 a blow counted only with the hand within
	// 20 units of the wall, but the target that hears blows was 56 wide and stood 16 out: a fist met it 51 units from the
	// wall, so no real punch ever passed (only RSQ Melee's use from the body did, the one that pressed it from a walk,
	// and 15:34 shut that out too). Now the button's target is 24 wide, flat on the wall over the button
	// (RSQCT_ButtonLock), so a fist that meets it is a fist at the button, and the hand may be BTN_REACH (40) from the
	// wall when it lands. A use of the switch's line (a palm, Melee Opens Switches) wants a hand within BTN_TOUCH (12).
	const BTN_REACH = 40.0;
	const BTN_TOUCH = 12.0;
	bool AtButton(Actor lock, Actor inflictor, Actor source, double reach0 = BTN_REACH)
	{
		let mo = PlayerPawn(source);
		if (!mo || !lock) return false;
		if (inflictor && inflictor != source && !(inflictor is "Weapon")) return true;
		if (!mo.OverrideAttackPosDir) return true;   // flat play: no hands to place
		double wallY = lock.pos.y + lock.radius;   // the target stands against the wall
		double reach = reach0;
		let w = mo.player.ReadyWeapon;
		if (w) { String wn = w.GetClassName(); wn = wn.MakeLower(); if (wn.IndexOf("saber") >= 0) reach = 64; }
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp = h == 0 ? mo.AttackPos : mo.OffhandPos;
			if (wallY - hp.y <= reach && abs(hp.x - lock.pos.x) <= 40) return true;
		}
		return false;
	}
	// A HAND ON THE BUTTON PRESSES IT, AND NOTHING ELSE DOES (owner 2026-12-15 16:38: "can't make it not trigger
	// itself"). The button's line has no special and there is no target in front of it now, so no use from a distance
	// and no blow can press it. Each tic the two hands are read where they are: one inside the button's own face
	// (BTN_PAD units round it), from BTN_NEAR in front of the wall to BTN_DEEP behind it, is the press: a punch, a palm,
	// a knuckle laid on it. Without tracked hands, or with Use / A pressed within BTN_USE units of it: the press too.
	const BTN_PAD = 6.0;
	const BTN_NEAR = 14.0;   // from the back of its 2-deep recess: 12 in front of the wall
	const BTN_DEEP = 12.0;
	const BTN_USE = 56.0;
	Vector3 btnAt;
	double btnHalf;
	bool btnFound;
	void ButtonFind()
	{
		btnFound = true;
		btnHalf = -1;
		let it = level.CreateLineIdIterator(950);
		int i, n = 0;
		Vector2 sum = (0, 0);
		double z0 = 0, z1 = 0;
		while ((i = it.Next()) >= 0)
		{
			Line l = level.lines[i];
			sum += l.v1.p + l.v2.p; n += 2;
			Sector sec = l.frontsector;
			if (sec) { z0 = sec.floorplane.ZatPoint(sec.centerspot); z1 = sec.ceilingplane.ZatPoint(sec.centerspot); }
		}
		if (n == 0 || z1 <= z0) { Log("the door's button: not found in the map"); return; }
		sum /= n;
		// the wall's face is the southmost of its lines (the room is south of it)
		double wy = sum.y;
		it = level.CreateLineIdIterator(950);
		while ((i = it.Next()) >= 0) { Line l = level.lines[i]; wy = min(wy, min(l.v1.p.y, l.v2.p.y)); }
		btnAt = (sum.x, wy, (z0 + z1) * 0.5);
		btnHalf = (z1 - z0) * 0.5;
		Log(String.Format("the door's button: at %.0f %.0f %.0f, %.0f across", btnAt.x, btnAt.y, btnAt.z, btnHalf * 2));
	}
	// EVERY ROOM CAN BE PASSED (2026-12-24, his word: "user friendly"): a small button by each door (line id 1000 + the room). A hand laid on it for half a second, or Use beside it, opens
	// the door. So no lesson can keep anybody in, whatever mod it asks for changes.
	int skipFor;
	void SkipTick(PlayerPawn mo)
	{
		if (cur < 0 || open[cur]) { skipFor = 0; return; }
		let it = level.CreateLineIdIterator(1000 + cur);
		int i = it.Next();
		bool on = false;
		Vector2 at; double z = 0;
		if (i < 0)
		{
			// YOUR COMPANION is round and has no wall for a button: its pad on the right, and A held on it (spot 3; the sign over it says SKIP)
			let pad = cur == R_RIP ? Spot(100 * R_RIP + 3) : null;
			if (!pad) return;
			at = pad.pos.xy;
			on = (mo.player.cmd.buttons & BT_USE) && (mo.pos.xy - at).Length() < 44;
		}
		else
		{
			Line l = level.lines[i];
			at = (l.v1.p + l.v2.p) * 0.5;
			Sector sec = l.frontsector;
			z = (sec.floorplane.ZatPoint(sec.centerspot) + sec.ceilingplane.ZatPoint(sec.centerspot)) * 0.5;
		}
		if (i >= 0 && mo.OverrideAttackPosDir)
			for (int h = 0; h < 2; h++)
			{
				Vector3 hp = h == 0 ? mo.AttackPos : mo.OffhandPos;
				if ((hp.xy - at).Length() <= 13 && abs(hp.z - z) <= 13) on = true;
			}
		if (!on && i >= 0 && (mo.player.cmd.buttons & BT_USE) && (mo.pos.xy - at).Length() < 52) on = true;
		if (!on) { skipFor = 0; return; }
		if (++skipFor < 18) return;
		skipFor = 0;
		Log(String.Format("room %d %s: passed by its button", cur, NAMES[cur]));
		OpenRoom(cur, true);
		Pulse(cur, C_GOOD, 3);
		Say(cur, "");
		let who = Who(cur);
		React(who, "LATER THEN", C_GOOD);
	}
	void ButtonTick(PlayerPawn mo)
	{
		if ((stepsDone[R_DOOR] & 1) || open[R_DOOR]) return;
		if (!btnFound) ButtonFind();
		if (btnHalf <= 0) return;
		if (mo.OverrideAttackPosDir)
		{
			for (int h = 0; h < 2; h++)
			{
				Vector3 d = (h == 0 ? mo.AttackPos : mo.OffhandPos) - btnAt;
				if (abs(d.x) <= btnHalf + BTN_PAD && abs(d.z) <= btnHalf + BTN_PAD && d.y >= -BTN_NEAR && d.y <= BTN_DEEP)
				{
					Log(String.Format("the door's button: %s hand on it (%.1f %.1f %.1f from its center)", h ? "off" : "main", d.x, d.y, d.z));
					PressButton();
					return;
				}
			}
		}
		int b = mo.player.cmd.buttons, ob = mo.player.oldbuttons;
		if ((b & BT_USE) && !(ob & BT_USE) && (mo.pos.xy - btnAt.xy).Length() <= BTN_USE)
		{
			Log("the door's button: Use beside it");
			PressButton();
		}
	}
	Actor ButtonLock()
	{
		let it = ThinkerIterator.Create("RSQCT_ButtonLock");
		return Actor(it.Next());
	}
	void PressButton()
	{
		if (doorLocked.Size() > 0)
		{
			DoorUnlock();
			let pm = Player();
			if (pm) pm.A_StartSound("switches/normbutn", CHAN_AUTO);
		}
		let it = level.CreateLineIdIterator(950);
		int i;
		let green = TexMan.CheckForTexture("OSWTCHB0", TexMan.Type_Any);
		while ((i = it.Next()) >= 0) level.lines[i].sidedef[0].SetTexture(Side.mid, green);
		if (!(stepsDone[R_DOOR] & 1)) { Step(R_DOOR, 0); React(teacher[R_DOOR], "PRESSED", C_GOOD); Say(R_DOOR, "NOW LIFT THE DOOR"); }
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		GdgHurt(e);
		// a teacher that is hit shows it (owner 09:28: "is the hit me guy supposed to not respond to any damage at all?"):
		// its pain frames and its pain sound for a moment, a pop in its colour
		for (int k = 0; k < NR; k++)
		{
			let t = teacher[k];
			if (t != e.Thing) continue;
			let ps = t.FindState("Pain");
			if (ps && level.maptime >= painUntil[k]) { t.SetState(ps, true); t.tics = 10; painUntil[k] = level.maptime + 10; t.A_StartSound(t.PainSound, CHAN_VOICE); }
			Pop(t, TCOL[k], 1.0);
		}
		// SABER: cut the monster (owner 15:18: "why am i cutting locks with the saber and not a test enemy"); SHIELDSAW: hit it
		// with the thrown disc. Each goes green on the board as it lands (15:19: it waited until the rest were done)
		if (e.Thing == teacher[R_SABER] && cur == R_SABER && e.DamageType == 'Saber' && e.DamageSource && e.DamageSource.player && !open[R_SABER])
		{ Step(R_SABER, 0); React(e.Thing, "CUT", C_GOOD); Finish(R_SABER); }
		if (e.Thing == teacher[R_SHIELD] && cur == R_SHIELD && Named(e.Inflictor, "ssq_disc") && !open[R_SHIELD])
		{ Step(R_SHIELD, 3); Step(R_SHIELD, 4); React(e.Thing, "HIT", C_GOOD); Finish(R_SHIELD); }
		// SHIELDSAW's bash: the shield shoved into the teacher (its blow is 'Melee', yours)
		// GUNS' shove with BD22 VR Reloaded is that set's own butt strike (a KickAttack from the player): the teacher does not move from it, so the blow counts
		if (e.Thing == teacher[R_GUNS] && cur == R_GUNS && e.DamageSource && e.DamageSource.player && Named(e.Inflictor, "kickattack")) Extra(R_GUNS, 3, "SHOVED");
		let mlq = Svc("RSQML_Service");
		if (e.Thing == teacher[R_SHIELD] && cur == R_SHIELD && e.DamageType == 'Melee' && e.DamageSource && e.DamageSource.player
			&& Named(e.DamageSource.player.OffhandWeapon, "ssq_") && (!mlq || mlq.GetInt("punch.kind", "", 0, 0, e.Inflictor) < 0))
		{ Extra(R_SHIELD, 1, "BASHED"); Say(R_SHIELD, "OFF TRIGGER: RING ME"); }
		// WALL SPLAT (splat.zs): the slam is a 'Melee' blow of yours that is no punch: its inflictor is you or the RSQ_SplatHit
		if (e.Thing == dummy && dummy && cur == R_HOLD && e.DamageType == 'Melee' && e.DamageSource && e.DamageSource.player
			&& (e.Inflictor == e.DamageSource || Named(e.Inflictor, "splathit")) && !(stepsDone[R_HOLD] & 8))
		{ Step(R_HOLD, 3); React(dummy, "SPLAT", C_GOOD); }
		// HEADLOCK's combo: your blows on the monster you hold (6 tics apart: a blow and its extra blood are one)
		if (e.Thing == teacher[R_HOLD] && cur == R_HOLD && lockHeld && e.DamageSource && e.DamageSource.player && level.maptime - lockPunchTic >= 6)
		{
			lockPunchTic = level.maptime;
			lockPunch++;
			if (lockPunch >= 3) { Step(R_HOLD, 1); React(e.Thing, "COMBO", C_GOOD); }
			else Say(R_HOLD, String.Format("%d MORE", 3 - lockPunch));
		}
		if (e.Thing == teacher[R_HANDS] && cur == R_HANDS)
		{
			let ml = Svc("RSQML_Service");
			int kind = ml ? ml.GetInt("punch.kind", "", 0, 0, e.Inflictor) : -1;
			// a punch: RSQ Melee names it, or the blow is the player's own body (a fist of the loaded set: no missile, no puff)
			// (owner 11:05, the door never opened under Brutal Doom: its fists punch on the trigger with a projectile, which
			// is neither. You carry only fists in this room, so ANY blow of yours that hurts it is a punch; 8 tics apart, so
			// one blow in two parts counts once)
			bool punch = e.DamageSource && e.DamageSource.player;
			if (punch && level.maptime - punchTic < 8) return;
			if (punch) punchTic = level.maptime;
			if (punch && !open[R_HANDS])
			{
				// JAB, HOOK, UPPERCUT: RSQ Melee names the blow; one it cannot name (Brutal Doom's trigger punch) takes the
				// first step still open, and after 8 punches the three are given (a glove under Gun Bonsai VR lands an
				// unlearned uppercut as a jab)
				punchN++;
				React(e.Thing, kind >= 0 && kind <= 2 ? PUNCHES[kind] : "HIT", C_GOOD);
				if (kind >= 0 && kind <= 2) Step(R_HANDS, kind);
				else unkTic = level.maptime;   // judged next tic (HandsTick): a Ground Pound's or Clear Out's own blow is no punch
				if (punchN >= 8) for (int b = 0; b < 3; b++) Step(R_HANDS, b);
				HandsDone();
			}
			else if (!punch) React(e.Thing, "USE YOUR FISTS", TCOL[R_HANDS]);
		}
		if (e.Thing == teacher[R_SLOW] && cur == R_SLOW && !open[R_SLOW])
		{
			let sm = Svc("RSQSM_Service");
			if (sm && sm.GetInt("slowmo.active", "", 0, 0, e.DamageSource) == 1) { Step(R_SLOW, 1); Finish(R_SLOW); }
			else React(e.Thing, "TOO SLOW", TCOL[R_SLOW]);
		}
	}
	// ---- 5 SWAT: a slow shot every 2.5 s, Doom's own missile aimed by hand; the lock takes only a shot of ours
	// that a hand sent back ---------------------------------------------------------------------------------------------------
	// ITS BULLETS (owner 13:01; RSQ Melee gloves.zs WorldHitscanPreFired: a fist at swat speed whose path this tic crosses
	// the shot's line, between the shooter and you, cancels it). A bullet has no flight, so the fist must be moving on the
	// tic it is fired: the teacher counts 3, 2, 1 and then fires one shot a tic for 10 tics.
	// (owner 13:29: "we do not have hitscan") With RSQ Optimization's Hitscans Become Rounds (on by default, Gore
	// rounds.zs) each shot flies as a round you can see, 80 units a tic, and is fired again as it arrives: that second
	// firing is the one the fist meets, still on one tic, so the swing is timed to the round reaching you.
	// SEEN AS Melee's own swat spark (sparks.zs RSQML_HitOM; the Hadouken's RSQML_HitVM) appearing while no thrown shot is
	// in the air: nothing else in this room makes one then.
	int bulletAt;
	void BulletTick(PlayerPawn mo)
	{
		let t = teacher[R_BACK];
		if (!t || (stepsDone[R_BACK] & 2)) return;
		for (int i = shots.Size() - 1; i >= 0; i--) if (!shots[i] || shots[i].bDestroyed) shots.Delete(i);
		if (bulletAt <= 0) bulletAt = level.maptime + 20;
		int d = level.maptime - bulletAt;
		if (d == 0) Say(R_BACK, "BULLETS IN 3");
		else if (d == 25) Say(R_BACK, "2");
		else if (d == 50) Say(R_BACK, "1");
		else if (d == 75) Say(R_BACK, "SWAT", 0xFF3030);
		else if (d >= 75 && d < 85)
		{
			Vector3 from = (t.pos.xy, t.pos.z + t.height * 0.5 - t.Floorclip + 8.0);
			Vector3 to = mo.pos + (0, 0, mo.height * 0.6);
			Vector3 v = level.Vec3Diff(from, to);
			double pit = -atan2(v.z, v.xy.Length());
			if (d % 3 == 0) t.A_StartSound("weapons/pistol", CHAN_WEAPON, CHANF_OVERLAP);
			t.LineAttack(atan2(v.y, v.x), 2048, pit, 3, 'Hitscan', "BulletPuff");
		}
		else if (d >= 150) bulletAt = level.maptime;
	}
	void BackTick(PlayerPawn mo, int k)
	{
		let mlb = Svc("RSQML_Service");
		for (int i = shots.Size() - 1; i >= 0; i--)
		{
			if (!shots[i] || shots[i].bDestroyed) { shots.Delete(i); continue; }
			if (k == R_BACK && !(stepsDone[R_BACK] & 1) && ((mlb && mlb.GetInt("returned.by", "", 0, 0, shots[i]) >= 0) || shots[i].target is "PlayerPawn"))
			{
				// swatting it is the whole ask (owner 13:49: "asking me to hit an imp fireball into a specific location is too much")
				Step(R_BACK, 0); React(teacher[R_BACK], "HADOUKEN", C_GOOD); Finish(R_BACK);
			}
		}
		if (level.maptime < shotAt || shots.Size() > 0) return;
		shotAt = level.maptime + 88;
		let t = teacher[k];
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
		React(t, "HEADS UP", TCOL[k]);
		Log(String.Format("room %d: a shot thrown from %.0f %.0f %.0f", k, at.x, at.y, at.z));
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
			Step(R_REACH, 0);
			React(teacher[R_REACH], "GOT IT", C_GOOD);
			Say(R_REACH, "LOOK AT THE BRICKS, OFF TRIGGER");
		}
		let wall = Spot(100 * R_REACH + 4);
		let bsp = Spot(100 * R_REACH + 3);
		// RSQ Melee flies a launched barrel as its own thing (barrelfly.zs RSQML_FlyingBarrel, seen in WorldThingSpawned): a
		// punched one (the barrel still stood on its spot) is the board's last step; where it ends counts as the throw does
		if (barrel && !barrel.bDestroyed) barrelPos = barrel.pos;
		if (flyOn && fly && !fly.bDestroyed) flyPos = fly.pos;
		else if (flyOn)
		{
			flyOn = false;
			bool nearF = wall && (flyPos.xy - wall.pos.xy).Length() < 176;
			Log(String.Format("flying barrel ended %.0f from the wall, punched %d", wall ? (flyPos.xy - wall.pos.xy).Length() : -1, flyPunched));
			if (flyPunched) Extra(R_REACH, 3, "LAUNCHED");
			if (nearF && gotKey) { Step(R_REACH, 1); Step(R_REACH, 2); Finish(R_REACH); return; }
		}
		if (barrel && !barrel.bDestroyed && bsp && (barrel.pos - bsp.pos).Length() > 48) Step(R_REACH, 1);
		if (barrel && (barrel.bDestroyed || barrel.health <= 0))
		{
			bool near = wall && (barrel.pos.xy - wall.pos.xy).Length() < 176;
			Log(String.Format("barrel gone %.0f from the wall, key %d", wall ? (barrel.pos.xy - wall.pos.xy).Length() : -1, gotKey));
			barrel = null;
			barrelGone = level.maptime;
			if (near && gotKey) { Step(R_REACH, 2); Finish(R_REACH); return; }
			if (near) Say(R_REACH, "PULL THE KEY");
		}
		if (!barrel && level.maptime - barrelGone >= 70)
		{
			let sp = Spot(100 * R_REACH + 3);
			if (sp) barrel = Actor.Spawn("ExplosiveBarrel", sp.pos, ALLOW_REPLACE);
		}
	}

	// NO LEGION OF BONES IN THE TUTORIAL (owner 2026-12-15 17:13: "the training map needs to not have legion of bones
	// compatability"; 18:21: "legion of bones spawns still in here"). Legion of Bones (v1.05) replaces every Doom monster
	// with a spawner of its own skeleton kind (SkullZombieSpawner replaces ZombieMan, and so on: its DECORATE), and being
	// loaded after Brutal Doom and XMVE its replacement is the one the engine takes. The first guard here looked for
	// classes named LOB...: its monsters are not named that (SkullZombie, SkeletonImp, Balrog...), so it stopped nothing.
	// Now the replacement itself is answered: on this map, a Doom class Legion of Bones would replace becomes Brutal
	// Doom's own class for it (RifleZombie for ZombieMan...: brutal22test6 and XMVE use the same names), or stays Doom's
	// when Brutal Doom is not loaded. Nothing changes on any other map.
	static const String LOB_FOR[] = {
		"ZombieMan", "RifleZombie", "ShotgunGuy", "ShotgunGuy1", "DoomImp", "Imp", "ChaingunGuy", "ChaingunGuy1",
		"Demon", "BullDemon", "Spectre", "Spectro", "LostSoul", "TehLostSoul", "HellKnight", "HellKnight2",
		"BaronOfHell", "BaronofHell2", "Cacodemon", "Cacodemon_", "PainElemental", "PainElemental1",
		"Revenant", "Revenant1", "Fatso", "Mancubus", "Arachnotron", "Arachnotron1", "Archvile", "TehArchvile",
		"SpiderMastermind", "TheSpiderMastermind", "WolfensteinSS", "EvilMarine", "DoomImpBall", "FireBall_",
		"DeadZombieMan", "DeadZombieman1", "DeadShotgunGuy", "DeadShotgunGuy1", "DeadDoomImp", "DeadImp" };
	// Legion of Bones' own spawners and monsters, and the Doom monster each stands in for
	static const String LOB_IS[] = {
		"SkullZombieSpawner", "ZombieMan", "SkullShotgunnerSpawner", "ShotgunGuy", "SkeletonImpSpawner", "DoomImp",
		"SkullChaingunnerSpawner", "ChaingunGuy", "SkeletonDemonSpawner", "Demon", "GhostSpectreSpawner", "Spectre",
		"DragonSoulSpawner", "LostSoul", "SlayerKnightSpawner", "HellKnight", "BalrogSpawner", "BaronOfHell",
		"CacoLichSpawner", "Cacodemon", "PainbringerSpawner", "PainElemental", "PhantomRevenantSpawner", "Revenant",
		"AbhorrentSpawner", "Fatso", "ArachnoboneSpawner", "Arachnotron", "ReaperSpawner", "Archvile",
		"ConquerorSpawner", "SpiderMastermind", "RetroSkeletonSpawner", "WolfensteinSS", "SkeletonImpBall", "DoomImpBall",
		"LOBDeadZombieMan", "DeadZombieMan", "LOBDeadShotgunGuy", "DeadShotgunGuy", "LOBDeadDoomImp", "DeadDoomImp",
		"SkullZombie", "ZombieMan", "SkullZombieSpawn", "ZombieMan", "SkullShotgunner", "ShotgunGuy", "SkullShotgunnerSpawn", "ShotgunGuy",
		"SkeletonImp", "DoomImp", "SkeletonImpSpawn", "DoomImp", "SkullChaingunner", "ChaingunGuy", "SkullChaingunnerSpawn", "ChaingunGuy",
		"SkeletonDemon", "Demon", "SkeletonDemonSpawn", "Demon", "GhostSpectre", "Spectre", "GhostSpectreSpawn", "Spectre", "FakeGhostSpectre", "Spectre",
		"DragonSoul", "LostSoul", "SlayerKnight", "HellKnight", "SlayerKnightSpawn", "HellKnight", "Balrog", "BaronOfHell", "BalrogSpawn", "BaronOfHell",
		"CacoLich", "Cacodemon", "CacoLichSpawn", "Cacodemon", "Painbringer", "PainElemental", "PhantomRevenant", "Revenant", "PhantomRevenant2", "Revenant",
		"PhantomRevenantSpawn", "Revenant", "Abhorrent", "Fatso", "AbhorrentSpawn", "Fatso", "Arachnobone", "Arachnotron", "ArachnoboneSpawn", "Arachnotron",
		"Reaper", "Archvile", "ReaperSpawn", "Archvile", "Conqueror", "SpiderMastermind", "ConquerorSpawn", "SpiderMastermind", "RetroSkeleton", "WolfensteinSS",
		"LOBZombieMan", "ZombieMan", "LOBShotgunGuy", "ShotgunGuy", "LOBDoomImp", "DoomImp", "LOBChaingunGuy", "ChaingunGuy", "LOBDemon", "Demon",
		"LOBSpectre", "Spectre", "LOBLostSoul", "LostSoul", "LOBHellKnight", "HellKnight", "LOBBaronOfHell", "BaronOfHell", "LOBCacodemon", "Cacodemon",
		"LOBRevenant", "Revenant", "LOBMancubus", "Fatso", "LOBArachnotron", "Arachnotron", "LOBArchvile", "Archvile", "LOBSpiderMastermind", "SpiderMastermind" };
	// the Doom class a Legion of Bones class stands in for ("" when it is not one of its)
	clearscope String BonesOf(String n)
	{
		for (int i = 0; i + 1 < LOB_IS.Size(); i += 2) if (LOB_IS[i] ~== n) return LOB_IS[i + 1];
		return "";
	}
	// what that Doom class is without Legion of Bones: Brutal Doom's class for it, or Doom's own
	clearscope class<Actor> Unboned(String doom)
	{
		for (int i = 0; i + 1 < LOB_FOR.Size(); i += 2)
		{
			if (!(LOB_FOR[i] ~== doom)) continue;
			class<Actor> bd = LOB_FOR[i + 1];
			if (bd) return bd;
		}
		class<Actor> d = doom;
		return d;
	}
	override void CheckReplacement(ReplaceEvent e)
	{
		if (!e.Replacement || !(level.MapName ~== "RSQCLASS")) return;
		String doom = BonesOf(e.Replacement.GetClassName());
		if (doom == "") return;
		let c = Unboned(doom);
		if (c) { e.Replacement = c; e.IsFinal = true; }
	}
	// one that got in some other way (spawned by name): the same swap, where it stands
	void NoBones(Actor a, String doom)
	{
		if (!a || a.bDestroyed) return;
		String n = a.GetClassName();
		let c = Unboned(doom);
		Actor b = null;
		if (c && (a.bIsMonster || a is "RandomSpawner")) b = Actor.Spawn(c, a.pos, NO_REPLACE);
		if (b) { b.angle = a.angle; b.ChangeTid(a.tid); b.target = a.target; }
		Log(String.Format("no Legion of Bones here: %s swapped for %s", n, b ? Cls(b) : "nothing"));
		a.ClearCounters();
		a.Destroy();
	}
	override void WorldThingSpawned(WorldEvent e)
	{
		if (active && e.Thing)
		{
			String doom = BonesOf(e.Thing.GetClassName());
			if (doom != "") { NoBones(e.Thing, doom); return; }
		}
		if (active && cur == R_BACK && core[R_BACK] && e.Thing && shots.Size() == 0 && (e.Thing.GetClassName() == 'RSQML_HitOM' || e.Thing.GetClassName() == 'RSQML_HitVM'))
		{ Log("back: a swat's spark"); Extra(R_BACK, 1, "SWATTED"); return; }
		if (!active || cur != R_REACH || !e.Thing || !(e.Thing.GetClassName() == 'RSQML_FlyingBarrel')) return;
		let bsp = Spot(100 * R_REACH + 3);
		fly = e.Thing; flyOn = true; flyPos = e.Thing.pos;
		flyPunched = bsp && (barrelPos - bsp.pos).Length() <= 48;
	}

	// ---- HOLSTERS, the rest of the rig: the grenade pouch, and both hands to the chest (the avatar's Recenter by Hands:
	// rig.zs RecenterTick, both controllers against the sternum for 0.4 s with no button held) -------------------------
	void FitExtra(PlayerPawn mo)
	{
		let p = mo.player;
		if (!mo.OverrideAttackPosDir) return;
		let uc = CVar.FindCVar("vr_vunits_per_meter");
		double upm = uc ? uc.GetFloat() : 34.0;
		if (upm < 8) upm = 34.0;
		Vector3 eye = (mo.pos.xy, p.viewz);
		bool pose = !(p.cmd.buttons & (BT_ATTACK | BT_ALTATTACK | BT_USE | BT_OFFHANDATTACK));
		for (int h = 0; h < 2 && pose; h++)
		{
			Vector3 hp = h == 0 ? mo.AttackPos : mo.OffhandPos;
			double dz = eye.z - hp.z;
			if ((hp.xy - eye.xy).Length() > 0.32 * upm || dz < 0.10 * upm || dz > 0.50 * upm) pose = false;
		}
		if (pose && (mo.AttackPos - mo.OffhandPos).Length() > 0.30 * upm) pose = false;
		if (pose) { if (++chestFor == 14 && !(stepsDone[R_FIT] & 4)) { EventHandler.SendNetworkEvent("rsqtr_recenter"); Extra(R_FIT, 2, "IT FITS"); }; }
		else chestFor = 0;
	}

	// ---- YOUR BODY, the first room (owner 2026-12-24 16:51: "you need a room of your own it has to be the first fuckin room"): what RSQ Avatar gives you, in front of a mirror.
	// The avatar says what the body does (its RSQAV_BodyService). The steps come in any order; the zombie's words are the first one still to do.
	int bodyPose, lookFor, layFor, bodyRude;
	bool OnChest(PlayerPawn mo)
	{
		let p = mo.player;
		if (!mo.OverrideAttackPosDir || (p.cmd.buttons & (BT_ATTACK | BT_ALTATTACK | BT_USE | BT_OFFHANDATTACK))) return false;
		let uc = CVar.FindCVar("vr_vunits_per_meter");
		double upm = uc && uc.GetFloat() >= 8 ? uc.GetFloat() : 34.0;
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp = h == 0 ? mo.AttackPos : mo.OffhandPos;
			double dz = p.viewz - hp.z;
			if ((hp.xy - mo.pos.xy).Length() > 0.32 * upm || dz < 0.10 * upm || dz > 0.50 * upm) return false;
		}
		return (mo.AttackPos - mo.OffhandPos).Length() <= 0.30 * upm;
	}
	void BodyDone(int step, String word)
	{
		if (stepsDone[R_BODY] & (1 << step)) return;
		Step(R_BODY, step);
		React(teacher[R_BODY], word, C_GOOD);
		// (owner 2026-12-31: the grip-and-trigger step is gone: "WHY DO YOU EVEN WANT ME TO TEST GRIP AND TRIGGER". Five steps: look, chest, mirror, finger, kick)
		static const String NEXT[] = { "LOOK DOWN AT YOURSELF", "BOTH HANDS ON YOUR CHEST", "TOUCH THE MIRROR", "GIVE ME THE FINGER", "KICK" };
		for (int b = 0; b < 5; b++) if (!(stepsDone[R_BODY] & (1 << b))) { Say(R_BODY, NEXT[b]); return; }
		OpenRoom(R_BODY);
	}
	void BodyTick(PlayerPawn mo)
	{
		let sv = Svc("RSQAV_BodyService");
		if (!sv)
		{
			// an avatar from before 2026-12-24, inside a weapon set: it has the body and cannot say what its hands do. What this room can see by itself is still asked
			for (int b = 2; b < 4; b++) if (!(stepsDone[R_BODY] & (1 << b))) Step(R_BODY, b);
			lookFor = mo.pitch > 40 ? lookFor + 1 : 0;
			if (lookFor >= 12) BodyDone(0, "THAT IS YOU");
			if (OnChest(mo)) { if (++chestFor == 18 && !(stepsDone[R_BODY] & 2)) { EventHandler.SendNetworkEvent("rsqtr_recenter"); BodyDone(1, "IT FITS"); } }
			else chestFor = 0;
			if (mo.player.cmd.buttons & BT_ZOOM) BodyDone(4, "OW!");
			return;
		}
		lookFor = sv.GetInt("look") > 40 ? lookFor + 1 : 0;
		if (lookFor >= 12) BodyDone(0, "THAT IS YOU");
		// both hands on the chest: the whole body is put right, as its Reset Avatar button does (the event is that button's own)
		if (OnChest(mo) && sv.GetInt("look") < 25) { if (++chestFor == 18 && !(stepsDone[R_BODY] & 2)) { EventHandler.SendNetworkEvent("rsqtr_recenter"); BodyDone(1, "IT FITS"); } }
		else chestFor = 0;
		bool lies = false;
		for (int h = 0; h < 2; h++)
		{
			int b = sv.GetInt("hand", "", h);
			if (sv.GetInt("sign", "", h) == 8) BodyDone(3, "RUDE!");
			// on the wall, not on his own chest: the hand is an arm's length out
			Vector3 at = h ? mo.OffhandPos : mo.AttackPos;
			if (sv.GetInt("touch", "", h) && (at.xy - mo.pos.xy).Length() > 12) lies = true;
		}
		layFor = lies ? layFor + 1 : 0;
		if (layFor >= 6) BodyDone(2, "COLD GLASS");
		// (with Brutal Doom loaded the kick is its own, on the same button)
		if (sv.GetInt("kick") || (There("KickAttack") && (mo.player.cmd.buttons & BT_ZOOM))) BodyDone(4, "OW!");
	}

	// ---- YOUR COMPANION, the second room (owner 2026-12-24 17:23: "his room should be after yours"; 17:21: "we have movement mechancis from RSQ Companion, motion capped code, look into
	// that"): RSQ Companion's marine walks onto his stage and shows some of his filmed moves, then you give him his orders by hand. He is asked and read through RSQCO_Service (its stage.zs).
	int ripAt, ripShow, ripMoves, ripGone;      // the tic this part began; the move he is at (-1 on his way to the stage, 99 the show is over); 1 he has walked where you sent him
	bool ripStaid, ripSent, ripFell;
	int ripBumps, ripAsked;                     // ripAsked: the tic he asked for the thing he wants now
	void RipStart()
	{
		ripAt = level.maptime; ripShow = -1; ripMoves = 0; ripGone = 0; ripStaid = false; ripSent = false; ripFell = false;
		let sv = Svc("RSQCO_Service");
		ripBumps = sv ? sv.GetInt("bumps") : 0;
	}
	void RipDone(int step, String word)
	{
		if (stepsDone[R_RIP] & (1 << step)) return;
		Step(R_RIP, step);
		Pop(Who(R_RIP), C_GOOD, 1.0);
		React(Who(R_RIP), word, C_GOOD);
		RipAsk();
	}
	void RipAsk()
	{
		// (owner 2026-12-31: "WHY DO YOU WANT ME TO POINT RIP TO A CIRCLE IF I CANNOT POINT": the pointing and the fist bump are gone; what is left is done with A)
		static const String NEXT[] = { "WATCH THIS", "PRESS A ON ME: I STAY", "PRESS A AGAIN: I FOLLOW" };
		ripAsked = level.maptime;
		for (int b = 0; b < 3; b++) if (!(stepsDone[R_RIP] & (1 << b))) { Say(R_RIP, NEXT[b]); return; }
		ripAt = level.maptime;                                      // all but the last: he goes down (RipTick)
		Say(R_RIP, "");
	}
	void RipTick(PlayerPawn mo)
	{
		static const String MOVE[] = { "wave", "combo", "upper", "round", "sidek", "flex" };
		static const String CALL[] = { "HELLO", "COMBO", "UPPERCUT", "ROUNDHOUSE", "SIDE KICK", "FILMED, ALL OF IT" };
		static const int WHOLE[] = { 0, 1, 1, 1, 1, 1 };
		let sv = Svc("RSQCO_Service");
		int since = level.maptime - ripAt;
		if (!sv || !Who(R_RIP))
		{
			// his mod is loaded and he is not here (switched off), or it is an older one: say so, and do not keep you
			if (since == 70 || since == 175) { mo.A_Print("YOUR COMPANION IS NOT HERE: SWITCH HIM ON IN HIS MENU"); }
			if (since > 245) OpenRoom(R_RIP);
			return;
		}
		if (ripShow < 99)
		{
			bool there = sv.GetInt("stage", "", 0, 0, Spot(100 * R_RIP + 1)) == 1;
			if (ripShow < 0)
			{
				if (!there && since < 420) return;                       // (12 s: something is in his way. He shows them where he is)
				ripShow = 0; ripAt = level.maptime; return;
			}
			if (since < 18 || sv.GetInt("busy") == 1) return;
			if (ripShow >= MOVE.Size())
			{
				ripShow = 99;
				sv.GetInt("stage");                                      // off the stage: he is yours again
				RipDone(0, "YOUR TURN");
				return;
			}
			int len = sv.GetInt("do", MOVE[ripShow], WHOLE[ripShow]);
			if (len > 0) { ripMoves++; Say(R_RIP, CALL[ripShow]); }
			Log(String.Format("his move %s: %d tics", MOVE[ripShow], len));
			ripShow++; ripAt = level.maptime;
			return;
		}
		if (!ripFell)
		{
			bool stays = sv.GetInt("staying") == 1, sent = sv.GetInt("sent") == 1;
			if (stays) { if (!ripStaid) { ripStaid = true; RipDone(1, "HOLDING"); } }
			else if (ripStaid) { ripStaid = false; RipDone(2, "WITH YOU"); }
			// NOBODY IS KEPT: what he asks for and does not get in a minute is passed
			if ((stepsDone[R_RIP] & 7) != 7 && level.maptime - ripAsked > RP_LATE)
				for (int b = 0; b < 3; b++) if (!(stepsDone[R_RIP] & (1 << b))) { Log(String.Format("his step %d: not done in a minute, passed", b + 1)); Step(R_RIP, b); RipAsk(); break; }
			if ((stepsDone[R_RIP] & 7) != 7 || level.maptime - ripAt < 70) return;
			ripFell = sv.GetInt("fall") == 1;
			if (ripFell) Say(R_RIP, "GIVE ME A HAND: PRESS A", 0xFF3030);
			return;
		}
		if (sv.GetInt("down") == 0) { Step(R_RIP, 3); OpenRoom(R_RIP); }
	}

	// ---- THE WHIP (RSQ Whip; owner 2026-12-24 17:38: "rewrite the whip to be the same as the RSQ Castlevania whip in its behavior"). Its service counts what it has done (RSQWP_Service
	// "count.<move>"): each step is that number going up. The cracking opens the door with the shield; the catch, the swing and the flame are asked with them, and the skip button passes any.
	static const String WHIPNUM[] = { "count.touch", "count.shield", "count.catch", "count.letgo", "count.flame" };
	int whipWas[6];
	Actor whipHang[2];
	int WhipAsk(Service sv, PlayerPawn mo, String what) { return sv.GetInt(what, "", 0, 0, mo); }
	void WhipHand(PlayerPawn mo)
	{
		String cn = "RSQWP_WhipWeapon";
		class<Weapon> wc = cn;
		if (!wc) return;
		Give(mo, cn);
		let w = Weapon(mo.FindInventory(wc));
		if (w && mo.player.ReadyWeapon != w && mo.player.OffhandWeapon != w) mo.player.PendingWeapon = w;
	}
	void WhipStart(PlayerPawn mo)
	{
		FistsOnly(mo);
		WhipHand(mo);
		let sv = Svc("RSQWP_Service");
		for (int i = 0; sv && i < 5; i++) whipWas[i] = WhipAsk(sv, mo, WHIPNUM[i]);
		if (sv) whipWas[5] = WhipAsk(sv, mo, "count.hit");
		// something overhead to catch, over the pit: Doom's own hanging bodies
		for (int i = 0; i < 2; i++)
		{
			let sp = Spot(100 * R_WHIP + 3 + i);
			if (!sp || (whipHang[i] && !whipHang[i].bDestroyed)) continue;
			whipHang[i] = Actor.Spawn("BloodyTwitch", (sp.pos.xy, home[R_WHIP].z + 86), NO_REPLACE);
			if (whipHang[i]) { whipHang[i].bNOGRAVITY = true; whipHang[i].SetZ(home[R_WHIP].z + 86); }
		}
	}
	void WhipTick(PlayerPawn mo)
	{
		let sv = Svc("RSQWP_Service");
		if (!sv) return;
		if (level.maptime % 70 == 0 && WhipAsk(sv, mo, "is.held") <= 0) WhipHand(mo);
		static const String GOOD[] = { "CRACK", "SPUN", "CAUGHT", "OVER", "FLAME" };
		static const String ASKS[] = { "CRACK IT AT ME", "SPIN IT", "CATCH THE BODY", "SWING, LET GO", "HIGH, THEN DOWN" };
		for (int i = 0; i < 5; i++)
		{
			if (stepsDone[R_WHIP] & (1 << i)) continue;
			bool up = WhipAsk(sv, mo, WHIPNUM[i]) > whipWas[i] || (i == 0 && WhipAsk(sv, mo, "count.hit") > whipWas[5]);
			if (!up) continue;
			Step(R_WHIP, i);
			React(teacher[R_WHIP], GOOD[i], C_GOOD);
			for (int b = 0; b < 5; b++) if (!(stepsDone[R_WHIP] & (1 << b))) { Say(R_WHIP, ASKS[b]); break; }
		}
		if ((stepsDone[R_WHIP] & 31) == 31) OpenRoom(R_WHIP);
	}

	// ---- THE FORCE (QuestSaber; UBQS_SaberService "gripped" 1 while a grip holds it, "pulled" tics since a Pull took it).
	// A push is the teacher thrust away while an alt fire was just down (a cut thrusts it a little too). True: leave it be.
	bool ForceTick(Actor t)
	{
		let mo = Player();
		let sv = Svc("UBQS_SaberService");
		if (!mo || !sv) return false;
		if (mo.player.cmd.buttons & (BT_ALTATTACK | BT_OFFHANDALTATTACK)) altTic = level.maptime;
		bool grip = sv.GetInt("gripped", "", 0, 0, t) == 1;
		int pl = sv.GetInt("pulled", "", 0, 0, t);
		if (grip) { Extra(R_FORCE, 2, "GRIPPED"); forceFree = level.maptime + 50; }
		else if (pl >= 0 && pl < 20) { Extra(R_FORCE, 1, "PULLED"); forceFree = level.maptime + 40; }
		else if (t.vel.xy.Length() > 1.5 && level.maptime - altTic < 12 && level.maptime >= forceFree) { Extra(R_FORCE, 0, "PUSHED"); forceFree = level.maptime + 40; }
		// the Force jump: jump held with the saber out lifts you far faster than a jump (Doom's is 8 a tic)
		// (QuestSaber ForceJump: you keep rising for the first 8 tics; Doom's own jump has stopped rising by then)
		if (mo.player.onground) airFor = 0; else airFor++;
		if ((mo.player.cmd.buttons & BT_JUMP) && airFor >= 6 && airFor <= 8 && mo.vel.z >= 4) Extra(R_FORCE, 3, "JUMPED");
		if ((stepsDone[R_FORCE] & 15) == 15 && !grip) { OpenRoom(R_FORCE); return false; }
		return grip || level.maptime < forceFree;
	}

	// THE SABER COMES BACK (owner 16:52: "i lose the saber in the saber room, accidentally switch weapons and i cannot get it
	// back"): in SABER and THE FORCE, a main hand without a saber (and no saber in the air) gets it again within 2 s; a
	// saber gone from your things is given again
	void SaberBack(PlayerPawn mo)
	{
		if (level.maptime % 35 != 0 || open[cur]) return;
		String scn = "UBQS_Saber";
		class<Weapon> sc = scn;
		if (!sc) return;
		let sw = Weapon(mo.FindInventory(sc));
		if (!sw) { mo.GiveInventory(sc, 1); sw = Weapon(mo.FindInventory(sc)); }
		if (!sw || Flying("ubqs_thrown", -1)) return;
		if (Named(mo.player.ReadyWeapon, "ubqs_saber") || mo.player.PendingWeapon == sw) { noSaberSince = 0; return; }
		if (noSaberSince <= 0) { noSaberSince = level.maptime; return; }
		if (level.maptime - noSaberSince < 70) return;
		mo.player.PendingWeapon = sw;
		noSaberSince = 0;
		Say(cur, "YOUR SABER");
		Log(String.Format("saber: back in the main hand (it held %s)", Cls(mo.player.ReadyWeapon)));
	}
	int noSaberSince;   // the tic the main hand was first seen without its saber, 0 none

	// ---- HEADLOCK (RSQ Melee headlock.zs): the off grip on a monster takes it; three blows of your own are its combo and
	// the third lets it fly; a swing of the off arm with the grip let go throws it -------------------------------------
	void LockTick(PlayerPawn mo)
	{
		let ml = Svc("RSQML_Service");
		let t = teacher[R_HOLD];
		if (!ml || !t) return;
		bool h = ml.GetInt("headlock.holding", "", 0, 0, t) == 1;
		if (h && !lockHeld)
		{
			lockPunch = 0;
			Step(R_HOLD, 0);
			React(t, "HELD", C_GOOD);
			Say(R_HOLD, (stepsDone[R_HOLD] & 2) ? "SWING, LET GO" : "PUNCH ME 3 TIMES");
		}
		if (!h && lockHeld) { freeUntil = level.maptime + 50; Say(R_HOLD, ASK[R_HOLD]); }
		lockHeld = h;
		// let go in a swing (not the combo's own launch): thrown
		if (!h && level.maptime < freeUntil && lockPunch < 3 && t.vel.Length() > 6) { Step(R_HOLD, 2); React(t, "THROWN", C_GOOD); }
		// (the human shield and the guard were steps here until 2026-12-24: RSQ Melee has neither any more, and the door could not open)
		// THE ONE BY THE WALL COMES BACK (owner 2026-12-15 16:42: "the wall splat imp does not respawn"): killed, or swapped
		// for a death actor, a new one stands on its spot at once (at most one every 10 tics)
		if ((!dummy || dummy.bDestroyed || dummy.health <= 0) && cur == R_HOLD && level.maptime >= dummyBackAt)
		{
			dummyBackAt = level.maptime + 10;
			let sp = Spot(100 * R_HOLD + 3);
			String cn = (bd && There(BODY_BD[R_HOLD])) ? BODY_BD[R_HOLD] : BODY[R_HOLD];
			class<Actor> dc = cn;
			dummy = (sp && dc) ? Actor.Spawn(dc, sp.pos, bd ? NO_REPLACE : ALLOW_REPLACE) : null;
			if (dummy) { dummyHome = sp.pos; dummy.ClearCounters(); dummy.angle = sp.angle; dummyRest = 0; Log("room 16 HEADLOCK: the one by the wall was gone, a new one is on the spot"); }
		}
		// the one by the wall: frozen, nobody's friend, never dead; back on its spot once it has lain still 2 s
		if (dummy && !dummy.bDestroyed)
		{
			dummy.bFRIENDLY = false; dummy.bNEVERTARGET = true; dummy.bNOPAIN = true; dummy.bNOTAUTOAIMED = true; dummy.bNOINFIGHTING = true; dummy.target = null;
			if (dummy.health > 0) { dummy.health = 100000; RSQCT_Held.Mark(dummy); }
			if (dummy.tics != -1 && dummy.freezetics <= 0) { let ss = dummy.FindState("See"); if (!ss) ss = dummy.SpawnState; dummy.SetState(ss, true); dummy.tics = -1; }
			if (dummy.vel.Length() > 0.2) dummyRest = 0;
			else if (++dummyRest >= 70 && (dummy.pos - dummyHome).Length() > 1) { dummy.SetOrigin(dummyHome, false); dummyRest = 0; }
		}
		if ((stepsDone[R_HOLD] & 15) == 15 && !h) OpenRoom(R_HOLD);
	}

	// ---- 11 SLOW: the teacher slides along its ice, far too fast to hit; slowed with the world --------------------------
	void SlowTick(PlayerPawn mo)
	{
		let t = teacher[R_SLOW];
		if (!t) return;
		let sm = Svc("RSQSM_Service");
		bool slow = sm && sm.GetInt("slowmo.active", "", 0, 0, mo) == 1;
		// adrenaline to spend (slow motion and the Crisis Dive ask 25): kept up while you are in the room
		if (sm && level.maptime % 70 == 0 && sm.GetInt("adrenaline", "", 0, 0, mo) < 60) sm.GetInt("adrenaline.add", "", 60, 0, mo);
		if (slow) Step(R_SLOW, 0);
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
	// A PLAIN ENEMY (owner 2026-12-15 10:34: "our DOWN enemy can't be a boosted legendary champion or we maybe can't kill
	// it in time to revive"). The room's monster, and the TARGET RSQ SlowMo stands up in its place, are stripped of what
	// other mods add as a monster spawns: every Champions token (champion_...Token) and LegenDoom's legendary tokens
	// (LDLegendary...: without them it has no second form to rise as) are taken, RSQ Monsters' tier is set to Common, and
	// its health and size are its class's own again.
	Actor plainDone;
	// THE DOWN ROOM'S TARGET IS PLAIN FROM THE START (owner 2026-12-15 17:12): RSQ SlowMo is asked not to swap or boost
	// its target while you are in the room ("down.plain"); put back as you leave, and at every map start
	void DownPlain(bool on)
	{
		let sm = Svc("RSQSM_Service");
		if (sm) sm.GetInt("down.plain", "", on ? 1 : 0, 0, null);
	}
	void Plain(Actor a)
	{
		if (!a || a.bDestroyed) return;
		Array<Inventory> go;
		for (let i = a.Inv; i; i = i.Inv)
		{
			String n = String.Format("%s", i.GetClassName()).MakeLower();
			if ((n.IndexOf("champion_") == 0 && n != "champion_nulltoken") || n.IndexOf("ldlegendary") == 0) go.Push(i);
		}
		for (int i = 0; i < go.Size(); i++) if (go[i]) { a.RemoveInventory(go[i]); go[i].Destroy(); }
		let mn = Svc("RSQMN_RosterService");
		if (mn && mn.GetInt("tier", "", 0, 0, a) > 1) mn.GetInt("retier", "", 1, 1.0, a);
		let def = GetDefaultByType(a.GetClass());
		if (a.health > def.health) a.health = def.health;
		a.scale = def.scale;
		if (go.Size()) Log(String.Format("down: %s made plain (%d boost tokens taken, health %d)", Cls(a), go.Size(), a.health));
	}
	void DownTick(PlayerPawn mo)
	{
		let sm = Svc("RSQSM_Service");
		if (!sm) return;
		bool isDown = sm.GetInt("down", "", mo.PlayerNumber(), 0, null) == 1;
		if (isDown)
		{
			// (RSQ SlowMo takes the monster that downed you away in teleport fog and stands its copy up as the TARGET: the
			// room's monster is gone by now, and the target is asked for by name)
			if (!wasDown) { wasDown = true; Step(R_DOWN, 0); Say(R_DOWN, "KILL YOUR TARGET"); Log("down: the player is DOWN"); }
			int left = sm.GetInt("down.left", "", mo.PlayerNumber(), 0, null);
			if (level.maptime % 5 == 0)
			{
				let pit = ThinkerIterator.Create("Actor");
				Actor pa;
				while (pa = Actor(pit.Next()))
				{
					if (!pa.bISMONSTER || pa.health <= 0 || pa.bFRIENDLY || pa == plainDone || sm.GetInt("down.target", "", 0, 0, pa) <= 0) continue;
					Plain(pa);
					plainDone = pa;
				}
			}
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
			// BRUTAL DOOM SWAPS ITS ZOMBIE (owner 2026-12-15 06:30: "every monster in the DOWN room appear hovering in air and
			// stay there not doing anything"; reproduced on the rig with his load order): a RifleZombie, two tics after it
			// spawns, has 140 chances in 256 to put a PistolZombie in its place and remove itself (brutal22test6
			// actors/Enemies/Zombiemen.dec Spawn, "ReplacePistol"). The room saw its monster gone and spawned another, every
			// time: five PistolZombies inside each other at the spot within a second, none of them the room's, none given you
			// as its target. Now the monster standing at the spot when the room's own is gone IS the room's monster; a new
			// one is spawned only onto an empty spot, and on the floor.
			if (sp)
			{
				let it = BlockThingsIterator.CreateFromPos(sp.pos.x, sp.pos.y, sp.pos.z, 128, 72, false);
				while (it.Next())
				{
					let a = it.thing;
					if (!a || a.bDestroyed || !a.bISMONSTER || a.health <= 0 || a == teacher[R_DOWN] || a.player) continue;
					downMob = a;
					downMob.ClearCounters();
					Log(String.Format("down: the room's monster is now %s (the one standing at its spot)", Cls(a)));
					return;
				}
			}
			// A REAL ENEMY (owner 2026-12-15 09:42: "down room needs a real enemy. one pistol guy takes forever to drop me"):
			// a chaingunner, who fires at once and keeps firing. A zombieman until then, Brutal Doom's often its pistol one.
			String cn = (bd && There("ChaingunGuy1")) ? "ChaingunGuy1" : "ChaingunGuy";
			class<Actor> c = cn;
			downMob = (sp && c) ? Actor.Spawn(c, (sp.pos.xy, sp.floorz), bd ? NO_REPLACE : ALLOW_REPLACE) : null;
			if (downMob) { downMob.ClearCounters(); downMob.angle = downMob.AngleTo(mo); downMob.reactiontime = 0; Pop(downMob, 0xE0E0E0, 1.5); }
			return;
		}
		if (level.maptime % 7 == 0) Plain(downMob);
		downMob.health = 100000; RSQCT_Held.Mark(downMob);
		downMob.target = mo;
		downMob.reactiontime = 0;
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
			if (!t) continue;
			if (mn.GetInt("tier", "", 0, 0, t) != TIERS[k]) mn.GetInt("retier", "", TIERS[k], 1.0, t);
		}
	}
	// (Brutal Doom swaps a spawned RifleZombie for a PistolZombie, DownTick's note: a wave monster that is GONE, not dead,
	// hands its place to the live monster standing where it stood, so a wave is not "cleared" by a swap)
	// ONLY A SWAP AT SPAWN HAS AN HEIR (owner 2026-12-15 09:43: "none of your monster tiers die until i alt tab out";
	// 09:44: "these brutal doom monsters have last stand states which is fucking this up"). The rule above took ANY live
	// monster standing where a wave monster had been, whenever that monster was gone: so a wave monster you had killed,
	// once Brutal Doom removed its body and stood a dying, crawling or last-stand actor in its place, handed the wave to
	// that actor, and the wave was never cleared. Now a monster has an heir only if it was gone ALIVE (its health, last
	// seen, above 0) and within HEIR_TICS of joining the wave: the spawn swap, nothing later.
	const HEIR_TICS = 35;
	Array<double> tierAtX, tierAtY, tierAtZ;
	Array<int> tierBorn, tierHp;
	void RankHeirs()
	{
		while (tierAtX.Size() < tierMobs.Size()) { tierAtX.Push(0); tierAtY.Push(0); tierAtZ.Push(-99999); tierBorn.Push(level.maptime); tierHp.Push(1); }
		for (int i = 0; i < tierMobs.Size(); i++)
		{
			let m = tierMobs[i];
			if (m && !m.bDestroyed) { tierAtX[i] = m.pos.x; tierAtY[i] = m.pos.y; tierAtZ[i] = m.pos.z; tierHp[i] = m.health; continue; }
			if (tierAtZ[i] < -90000) continue;
			if (tierHp[i] <= 0 || level.maptime - tierBorn[i] > HEIR_TICS) { tierAtZ[i] = -99999; continue; }
			let it = BlockThingsIterator.CreateFromPos(tierAtX[i], tierAtY[i], tierAtZ[i], 128, 56, false);
			while (it.Next())
			{
				let a = it.thing;
				if (!a || a.bDestroyed || !a.bISMONSTER || a.health <= 0 || a.player || a == teacher[R_RANK] || tierMobs.Find(a) != tierMobs.Size()) continue;
				tierMobs[i] = a;
				Log(String.Format("monster tiers: wave monster %d is now %s (the one standing in its place)", i + 1, Cls(a)));
				break;
			}
			tierAtZ[i] = -99999;
		}
	}
	// where MONSTER TIERS' words and waves of colour come from: its standing monster, or its spot once that is gone
	Actor RankAt() { let t = teacher[R_RANK]; return (t && !t.bDestroyed) ? t : Spot(100 * R_RANK + 1); }
	void RankTick(PlayerPawn mo)
	{
		RankHeirs();
		int alive = 0;
		for (int i = 0; i < tierMobs.Size(); i++) if (tierMobs[i] && !tierMobs[i].bDestroyed && tierMobs[i].health > 0) alive++;
		if (!waveWait && alive == 0)
		{
			Log(String.Format("monster tiers: wave %d %s cleared", waveNo + 1, WAVE_NAME[waveNo]));
			tierMobs.Clear(); tierAtX.Clear(); tierAtY.Clear(); tierAtZ.Clear(); tierBorn.Clear(); tierHp.Clear();
			Step(R_RANK, waveNo);
			if (waveNo >= 2) { OpenRoom(R_RANK); return; }
			tierNow++;
			if (ladder) SetWorld(tierNow);
			let t = RankAt();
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
			if (txt != "") React(RankAt(), txt, WAVE_RGB[tierNow - 1], 4.0);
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

	// ---- 14 THE BOSS ---------------------------------------------------------------------------------------------------
	// THE ROOM'S FIGHT HAS NORMAL THRALLS (owner 2026-12-15 08:00: "tutorial miniboss fight drags on since we don't do much
	// damage and can't be killed"): RSQ Boss's Boss Thrall Health (rsqmb_thrall_health) is set to Normal while you are
	// in THE BOSS, and put back as you leave the room or the map.
	// ...AND ITS BOSS HAS TWO LIVES (owner 2026-12-15 10:34: "demo miniboss should only have two lives"): RSQ Boss's Lives
	// (rsqmb_lives) is 2 while you are in the room, held and put back the same way (rsqct_lives_was).
	int thrallWas, livesWas;
	bool thrallHeld;
	void ThrallNormal()
	{
		let c = CVar.FindCVar("rsqmb_thrall_health");
		if (!c || thrallHeld) return;
		thrallWas = c.GetInt(); thrallHeld = true;
		let tw = CVar.FindCVar("rsqct_thrall_was");
		if (tw) tw.SetInt(thrallWas);
		let lv = CVar.FindCVar("rsqmb_lives");
		let lw = CVar.FindCVar("rsqct_lives_was");
		livesWas = lv ? lv.GetInt() : -1;
		if (lv) { if (lw) lw.SetInt(livesWas); lv.SetInt(2); }
		c.SetInt(1);
		// AN IMP WITH HUMANOID THRALLS (owner 2026-12-15 17:18): RSQ Miniboss's forced squad for this map
		let fb = CVar.FindCVar("rsqmb_force_boss"), ft = CVar.FindCVar("rsqmb_force_thrall");
		if (fb && ft)
		{
			fb.SetString((bd && There("Imp")) ? "Imp" : "DoomImp");
			ft.SetString((bd && There("RifleZombie")) ? "RifleZombie" : "ZombieMan");
		}
		Log(String.Format("the Boss: thrall health Normal for this room (was %d)", thrallWas));
	}
	void ThrallRestore()
	{
		let fb = CVar.FindCVar("rsqmb_force_boss"), ft = CVar.FindCVar("rsqmb_force_thrall");
		if (fb) fb.SetString("");
		if (ft) ft.SetString("");
		if (!thrallHeld) return;
		thrallHeld = false;
		let c = CVar.FindCVar("rsqmb_thrall_health");
		if (c) c.SetInt(thrallWas);
		let tw = CVar.FindCVar("rsqct_thrall_was");
		if (tw) tw.SetInt(-1);
		let lv = CVar.FindCVar("rsqmb_lives");
		if (lv && livesWas > 0) lv.SetInt(livesWas);
		let lw = CVar.FindCVar("rsqct_lives_was");
		if (lw) lw.SetInt(-1);
	}
	// THE ROOM'S FIGHT IS FOUGHT AT THE TOP OF YOUR DAMAGE AND YOUR CRIT (owner 2026-12-15 11:44: "can we set player damage
	// to 1.2 or whatever the max is and crit to max for the test miniboss fight just to help speed things along"). While
	// you are in THE BOSS: your hits deal x EDGE_DMG, what RSQ Boss's Your Damage a Colour gives at the top colour (x1.9
	// at Red, power.zs), by an item of the Tutorial's own (RSQCT_BossEdge, renewed every tic, gone 3 tics after you
	// leave); and RSQ Score's crit chance is held at Crit Boost's cap (rs_score_crit_boost_cap, 40%), by name
	// ("crit.chance.set"), and put back to what it was as you leave.
	const EDGE_DMG = 1.9;
	bool edgeOn;
	int edgeCritWas;
	void EdgeTick(PlayerPawn mo)
	{
		if (!mo) return;
		let e = RSQCT_BossEdge(mo.FindInventory("RSQCT_BossEdge"));
		if (!e) { mo.GiveInventory("RSQCT_BossEdge", 1); e = RSQCT_BossEdge(mo.FindInventory("RSQCT_BossEdge")); }
		if (e) { e.keep = level.maptime + 3; e.mult = EDGE_DMG; }
		let sc = Svc("RS_ScoreService");
		let cc = CVar.FindCVar("rs_score_crit_boost_cap");
		int cap = cc ? int(clamp(cc.GetFloat(), 0.0, 1.0) * 1000 + 0.5) : 400;
		if (!edgeOn)
		{
			edgeOn = true;
			edgeCritWas = sc ? sc.GetInt("crit.chance", "", 0, 0, mo) : -1;
			if (sc) sc.GetInt("crit.chance.set", "", cap, 0, mo);
			Log(String.Format("the Boss: your damage x%.1f and crit %d%% in this room (crit was %d permille)", EDGE_DMG, cap / 10, edgeCritWas));
			React(teacher[R_BOSS], String.Format("HERE: YOU DEAL +%d%% DAMAGE, %d%% CRIT", int((EDGE_DMG - 1) * 100 + 0.5), cap / 10), TCOL[R_BOSS], 4.0);
		}
		else if (sc && level.maptime % 35 == 0 && sc.GetInt("crit.chance", "", 0, 0, mo) < cap) sc.GetInt("crit.chance.set", "", cap, 0, mo);
	}
	void EdgeOff(PlayerPawn mo)
	{
		if (!edgeOn) return;
		edgeOn = false;
		let sc = Svc("RS_ScoreService");
		if (mo && sc && edgeCritWas >= 0) sc.GetInt("crit.chance.set", "", edgeCritWas, 0, mo);
	}
	// REACH TELLS THE LOG WHY (owner 2026-12-15 11:44: "the key refuses a first time distance grab but comes on the second,
	// is that right?" It is not meant to; the rig's first pull took it, and his log held no Distance Grab lines to say
	// why his did not). With the Tutorial's own debug on, RSQ Distance Grab's debug and its refusal trace are on while
	// you are in REACH, and put back as you leave.
	bool dgHeld, dgDbgWas, dgTraceWas;
	void DgDebugOn(PlayerPawn mo)
	{
		if (dgHeld || !Debug() || !mo || !mo.player) return;
		let d = CVar.FindCVar("rsqdg_debug");
		let t = CVar.FindCVar("rsqdg_trace");
		if (!d) return;
		dgHeld = true;
		dgDbgWas = d.GetBool(); dgTraceWas = t && t.GetBool();
		d.SetBool(true);
		if (t) t.SetBool(true);
	}
	void DgDebugOff()
	{
		if (!dgHeld) return;
		dgHeld = false;
		let mo = Player();
		if (!mo || !mo.player) return;
		let d = CVar.FindCVar("rsqdg_debug");
		let t = CVar.FindCVar("rsqdg_trace");
		if (d) d.SetBool(dgDbgWas);
		if (t) t.SetBool(dgTraceWas);
	}
	void BossStart()
	{
		ThrallNormal();
		bossReal = 1; bossFill = 0; bossFillAt = level.maptime + 35;
		Log("the Boss: its meter fills");
	}
	// THE ROOM ONLY SHOWS THE START FIGHT BUTTON (owner 2026-12-14 09:53: "the room only needs to demonstrate the start
	// fight button that calls a miniboss. bigbosses are basically unwinnable so putting them in the tutorial is a death
	// sentence"): RSQ Boss's real meter fills, its Start Fight card turns gold on the inside of your off wrist, and pressing
	// Use on it (RSQ Boss's own "rsqmb_callin" 1, heard in NetworkProcess) opens the door. No Boss is fought here, and no
	// Big Boss can come: the room never touches the Big Boss bar. The plate on the floor opens the door too.
	// (every tic in THE BOSS, open or not: the room opens as the fight is called)
	void BigBarTick()
	{
		// the Big Boss bar takes the fight's quarter 5 s after the fight is on (it counts a fight once it ends with a player's
		// kill, and this squad is sent away instead): shown while you stand here, put back in SMOKE BREAK
		let ms = Svc("RSQMB_Service");
		if (ms && !exShown)
		{
			if (fightOnAt == 0 && ms.GetInt("bossfight", "", 0, 0, null) == 1) fightOnAt = level.maptime;
			if (fightOnAt > 0 && level.maptime - fightOnAt >= 175)
			{
				EventHandler.SendNetworkEvent("rsqmb_exfill", -1);
				exShown = true;
				React(teacher[R_BOSS], "BIG BOSS BAR +25%", C_GOOD, 2.0);
				Log("the Big Boss bar: +25% for the fight");
			}
		}
	}
	void BossTick(PlayerPawn mo, int tag)
	{
		if (bossReal == 1 && level.maptime >= bossFillAt)
		{
			bossFillAt = level.maptime + 25;
			bossFill = min(1000, bossFill + 200);
			if (bossFill >= 1000) { bossReal = 2; Say(R_BOSS, "WRIST UP, PRESS A"); Pop(teacher[R_BOSS], TCOL[R_BOSS], 2.0); }
		}
		if (tag == TAG_CALL) BossCalled("the plate");
		if (bossReal == 2 && !(stepsDone[R_BOSS] & 1) && level.maptime % 5 == 0)
		{
			let rd = Svc("RSQGC_GCopyService");
			if (!rd) rd = Svc("RSQMB_GCopyService");
			if (rd && rd.GetInt("pulse", "", 1, 0, mo) == 2)
			{
				// the figure is here to show the wrist turn, and goes once you have made it (owner 2026-12-15 09:44: "why is
				// there a tac rig mirror in the miniboss room")
				if (!(stepsDone[R_BOSS] & 1)) MirrorDown();
				Step(R_BOSS, 0);
			}
		}
	}
	// every monster a Bossfight brought (RSQMB_Service "bossfight": miniboss and thralls, landed or arriving)
	// THE SQUAD STANDS STILL AND DOES NOT ATTACK (owner 2026-12-15 09:45 "why are they moving around so much", 09:47 "just
	// have it be non hostile and not moving"): it cannot see you (notarget in this room, WorldTick), and every 7 tics each
	// living one of the called fight has its speed set to 0 and its sideways motion stopped, so it neither wanders nor
	// walks out of the door. The same count ticks the second board: the thralls dead (one left: the Boss), then all.
	int squadAt, squadN, squadPeak;
	bool fightOn;
	int fightBits;
	int SquadCount()
	{
		if (level.maptime < squadAt) return squadN;     // (counted 5 times a second at most)
		squadAt = level.maptime + 7;
		squadN = 0;
		let sv = Svc("RSQMB_Service");
		if (!sv) return 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!a.bISMONSTER || a.player || a.health <= 0 || sv.GetInt("bossfight", "", 0, 0, a) != 1) continue;
			squadN++;
			if (squadA.Find(a) == squadA.Size())
			{
				SquadInside(a);
				squadA.Push(a); squadX.Push(a.pos.x); squadY.Push(a.pos.y);
			}
		}
		if (squadN > squadPeak) squadPeak = squadN;
		return squadN;
	}
	bool SquadLives() { return SquadCount() > 0; }
	// THE SQUAD STANDS INSIDE THE ROOM (owner 2026-12-15 09:45: "miniboss thralls spawn outside of miniboss room"; rig,
	// his load order: the Boss landed at x -384, 128 units outside the room's west wall, in no sector at all, where
	// nothing can hit it). The room's box is taken from the lines of its own sectors (tag TAG_ROOM + R_BOSS); one of the
	// squad found outside it is set down inside, on the floor, at the nearest place its radius fits.
	bool boxSet;
	double boxX0, boxY0, boxX1, boxY1;
	void SquadInside(Actor a)
	{
		if (!boxSet)
		{
			boxSet = true;
			boxX0 = 1e9; boxY0 = 1e9; boxX1 = -1e9; boxY1 = -1e9;
			let st = level.CreateSectorTagIterator(TAG_ROOM + R_BOSS);
			int si;
			while ((si = st.Next()) >= 0)
			{
				Sector sec = level.sectors[si];
				for (int i = 0; i < sec.lines.Size(); i++)
				{
					Line l = sec.lines[i];
					boxX0 = min(boxX0, min(l.v1.p.x, l.v2.p.x)); boxX1 = max(boxX1, max(l.v1.p.x, l.v2.p.x));
					boxY0 = min(boxY0, min(l.v1.p.y, l.v2.p.y)); boxY1 = max(boxY1, max(l.v1.p.y, l.v2.p.y));
				}
			}
		}
		if (boxX1 <= boxX0) return;
		double m = a.radius + 12;
		double x = clamp(a.pos.x, boxX0 + m, boxX1 - m), y = clamp(a.pos.y, boxY0 + m, boxY1 - m);
		if (x == a.pos.x && y == a.pos.y) return;
		let sec = level.PointInSector((x, y));
		double z = sec ? sec.floorplane.ZAtPoint((x, y)) : a.pos.z;
		Log(String.Format("the Boss: %s was outside the room at %.0f %.0f %.0f, set down at %.0f %.0f %.0f", Cls(a), a.pos.x, a.pos.y, a.pos.z, x, y, z));
		a.SetOrigin((x, y, z), false);
	}
	// HELD WHERE IT LANDED, EVERY TIC (owner 2026-12-15 10:34: "minibosses do not freeze in place"). A speed of 0 five
	// times a second stopped a monster that only walks. One you had shot took you as its target all the same (a blow
	// sets it, notarget or not) and then attacked, dodged, leapt and charged by its own thrusts. Now each of the squad is
	// set back on the spot it landed on every tic, its sideways motion and speed zeroed and a player dropped as its
	// target; and while the squad lives the player is +NEVERTARGET, so a blow of yours gives it no target at all.
	Array<Actor> squadA;
	Array<double> squadX, squadY;
	bool neverSet;
	void SquadPin(PlayerPawn mo)
	{
		for (int i = 0; i < squadA.Size(); i++)
		{
			let a = squadA[i];
			if (!a || a.bDestroyed || a.health <= 0) continue;
			if (a.pos.x != squadX[i] || a.pos.y != squadY[i]) a.SetOrigin((squadX[i], squadY[i], a.pos.z), true);
			a.vel.x = 0; a.vel.y = 0;
			a.speed = 0;
			if (a.target && a.target.player) a.target = null;
		}
		if (mo && squadN > 0 && !mo.bNEVERTARGET) { mo.bNEVERTARGET = true; neverSet = true; }
		else if (squadN == 0) NeverOff();
	}
	void NeverOff()
	{
		if (!neverSet) return;
		neverSet = false;
		let mo = Player();
		if (mo) mo.bNEVERTARGET = false;
	}
	void SquadTick()
	{
		int n = SquadCount();
		SquadPin(Player());
		// (a fight that came by itself, not by the card or the plate: the board and the hold begin with its first monster)
		if (!fightOn && n > 0)
		{
			Log("the Boss: a fight is here uncalled");
			// (RSQ Miniboss sends it by itself when you wait: the card then does nothing, so the room counts it as called)
			if (!open[R_BOSS]) BossCalled("it came by itself"); else { fightOn = true; fightBits = 0; BoardShow(R_BOSS); }
			squadPeak = n;
		}
		if (!fightOn) return;
		int bits = fightBits;
		if (squadPeak > 1 && n <= 1) bits |= 1;
		if (squadPeak > 0 && n == 0) bits |= 3;
		if (bits != fightBits) { fightBits = bits; BoardShow(R_BOSS); Log(String.Format("the Boss: the fight's board %d (%d of the squad alive, most %d)", bits, n, squadPeak)); }
	}
	void SquadGone()
	{
		let sv = Svc("RSQMB_Service");
		if (!sv) return;
		Array<Actor> go;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next())) if (a.bISMONSTER && !a.player && sv.GetInt("bossfight", "", 0, 0, a) == 1) go.Push(a);
		for (int i = 0; i < go.Size(); i++) if (go[i]) { Actor.Spawn("TeleportFog", go[i].pos, ALLOW_REPLACE); go[i].Destroy(); }
		if (go.Size()) Log(String.Format("the Boss: %d of the squad sent away", go.Size()));
	}
	void BossCalled(String how)
	{
		if (open[R_BOSS]) return;
		Log(String.Format("the Boss: called (%s)", how));
		React(teacher[R_BOSS], "FIGHT CALLED", C_GOOD, 2.0);
		bossReal = 0;             // (the meter is left as RSQ Miniboss leaves it: a fill of 0 here un-readied the called fight)
		OpenRoom(R_BOSS);
		fightOn = true; fightBits = 0; squadPeak = 0; squadAt = 0;
		squadA.Clear(); squadX.Clear(); squadY.Clear();
		BoardShow(R_BOSS);
	}

	// what a lock was hit by: true opens it
	bool LockHit(int room, int slot, Actor inflictor, Actor source, Name mod, Actor lock = null)
	{
		// THE DOOR's button: any blow of yours on it presses it (owner 14:16: a saber swing was not seen; it uses no line)
		if (room == R_DOOR) { if (source && source.player && AtButton(lock, inflictor, source)) PressButton(); return false; }
		if (open[room] || cur != room) return false;
		let pl = PlayerPawn(source);
		let t = teacher[room];
		bool ok = false;
		String hint = "";
		if (room == R_GUNS && pl)
		{
			gunHits++;
			if (gunHits >= GUN_HITS) Step(R_GUNS, 0);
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
				Step(R_TWO, slot + 1);
				if (lockGun[0] != "" && lockGun[1] != "") { if (stepsDone[R_TWO] & 1) ok = true; else Say(room, "NOW HOLD RIGHT GRIP, PRESS A"); }
				else { React(t, "ONE", C_GOOD); Say(room, "OTHER GUN, OTHER LOCK"); }
			}
		}
		else if (room == R_BACK) ok = inflictor && ShotBack(inflictor);
		else if (room == R_SHIELD) { ok = mod == 'Saw'; if (!ok && pl) hint = "USE THE DISC"; }
		else if (room == R_SABER) { ok = mod == 'Saber'; if (!ok && pl) hint = "USE THE SABER"; }
		else if (room == R_FIRE) { ok = Named(inflictor, "grenade") || Named(inflictor, "rsqgn_"); if (!ok && pl) hint = "USE A GRENADE"; }
		Log(String.Format("lock %d.%d hit by %s (%s, %s): %s", room, slot, Cls(inflictor), Cls(source), mod, ok ? "opens" : "no"));
		if (ok) { Step(room, room == R_FIRE ? 1 : 0); if (room == R_SHIELD) Step(R_SHIELD, 4); Finish(room); }
		else if (hint != "" && t) React(t, hint, TCOL[room]);
		return ok;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (!active) return;
		// the console's way past a lock: netevent rsqct_class_open <room>
		if (e.Name == "rsqct_class_open" && e.Args[0] >= 0 && e.Args[0] < NR) { OpenRoom(e.Args[0]); return; }
		// THE BOSS: RSQ Boss's Start Fight card was pressed (its own event, heard here as every handler hears it)
		if (e.Name ~== "rsqmb_callin" && e.Args[0] == 1 && cur == R_BOSS && bossReal == 2) { BossCalled("the Start Fight card"); return; }
		// HOLSTERS: a holster by the main hand: the gun in it as the event came and as the last tic ended (the rig's own
		// handler may have taken it already), confirmed by "rig.holster" in FitTick
		if (e.Name == "rsqct_class_step" && cur >= R_ORDERS && rpStep >= 0) { Step(cur, rpStep % 10); return; }      // (a test: the step he is at in RIP's wing is passed)
		if (e.Name == "rsqct_class_core" && e.Args[0] >= 0 && e.Args[0] < NR) { Finish(e.Args[0]); return; }
		// SLOW: the Crisis Dive (RSQ SlowMo's key: netevent rsqsm_dodge; RSQ Controls: right grip + left stick click)
		// GRENADES: the pin pulled with your teeth (RSQ Grenade's own event: rsqgn_pin, arg 1 the teeth)
		if (e.Name ~== "rsqgn_pin" && e.Args[0] == 1 && cur == R_FIRE) { Extra(R_FIRE, 3, "TEETH"); return; }
		if (e.Name ~== "rsqsm_dodge" && cur == R_SLOW) { Extra(R_SLOW, 2, "DIVE"); return; }
		// SMOKE BREAK: the avatar's cigarette, each move its own event (cig.zs): out of the pocket, in the mouth, lit, smoked
		if (cur == R_SMOKE && !open[R_SMOKE])
		{
			if (e.Name ~== "rsqtr_cigtake") { Step(R_SMOKE, 0); Say(R_SMOKE, "TO YOUR LIPS, PRESS A"); }
			else if (e.Name ~== "rsqtr_ciglock") { Step(R_SMOKE, 1); Say(R_SMOKE, "LIGHT IT: OFF TRIGGER"); }
			else if (e.Name ~== "rsqtr_ciglight") { Step(R_SMOKE, 2); Say(R_SMOKE, "SMOKE IT"); RaiseKey(); }
			// the smoke's own slow time (the avatar: rsqtr_cigslowmo, and the rsm_pulse it asks RSQ SlowMo for), once it is lit
			else if ((e.Name ~== "rsqtr_cigslowmo" || e.Name ~== "rsm_pulse") && (stepsDone[R_SMOKE] & 4)) { Step(R_SMOKE, 3); RaiseKey(); Say(R_SMOKE, (stepsDone[R_SMOKE] & 16) ? "LIFT THE DOOR" : "TAKE THE KEY"); }
		}
		GdgNet(e);
		// (in the air both hands swung down is the lesson done, whether or not the fists let the blow through beside a holster)
		if (e.Name ~== "rsqml_pair" && cur == R_FLOOR && e.Args[0] == 0) { let pl = Player(); if (pl && pl.pos.z > pl.floorz + 8) Extra(R_FLOOR, 2, "POUND!"); }
		if (e.Name ~== "rsqml_pair" && cur == R_HANDS && !open[R_HANDS] && (e.Args[0] == 0 || e.Args[0] == 3))
		{
			pairTic = level.maptime;
			Step(R_HANDS, e.Args[0] == 0 ? 3 : 4);
			React(teacher[R_HANDS], e.Args[0] == 0 ? "GROUND POUND" : "CLEAR OUT", C_GOOD);
			HandsDone();
			return;
		}
		if (e.Name ~== "wr_alt" && cur == R_WHEEL && !open[R_WHEEL])
		{
			if (e.Args[0] & 1) { Step(R_WHEEL, 2); WheelDone(); }
			else wheelAltMain = true;
			return;
		}
		if (e.Name ~== "wr_webpick" && cur == R_WHEEL && wheelAltMain && !open[R_WHEEL]) { wheelAltMain = false; Step(R_WHEEL, 3); WheelDone(); return; }
		if ((e.Name == "wr_grab" || e.Name == "wr_webpick" || e.Name == "wr_drag") && cur == R_WHEEL) { wheelTic = level.maptime; wheelFrom = prevReady; wheelOffFrom = prevOff; return; }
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
		Log("exit: back to the title screen");
		// YOU LEAVE AS A NEW GAME STARTS (owner 2026-12-15 17:17: "i left the training map with 8 lives, 14 weapon levels,
		// and rank 28"). The exit already reset your inventory and health, but three things are kept through that by
		// their mods: RSQ Score's tracker (score, lives), Gun Bonsai's weapon levels (its stats item) and RSQ Miniboss's
		// Rank (a server setting). The first two are taken away here, so their mods make them new on the next map; the
		// Rank goes back to "not set" (-1: it starts from the World Tier, as a new game's does).
		static const String GONE[] = { "RS_ScoreTracker", "TFLV_PerPlayerStatsProxy" };
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let pm = players[pn].mo;
			let scs = Svc("RS_ScoreService");
			if (scs) scs.GetInt("newgame", "", 0, 0, pm);   // the next map gives the starting life again
			// Gun Bonsai's XP and levels (owner 2026-12-16 11:18: "we also need to reset xp on tutorial exit"): taking its
			// item away (GONE, below) was not enough, Gun Bonsai's handler kept the record and gave it back on the next map
			// (rig: 101000 XP still on the fist on MAP01). RSQ Gun Bonsai VR drops it ("newgame")
			let gbs = Svc("RSQGB_Service");
			if (gbs) gbs.GetInt("newgame", "", 0, 0, pm);
			for (int g = 0; g < GONE.Size(); g++)
			{
				class<Inventory> gc = GONE[g];
				let it = gc ? pm.FindInventory(gc) : null;
				if (!it) continue;
				pm.RemoveInventory(it);
				it.Destroy();
				Log(String.Format("exit: player %d's %s taken (a new one on the next map)", pn, GONE[g]));
			}
		}
		let rk = CVar.FindCVar("rsqmb_rank");
		if (rk && rk.GetFloat() >= 0) { Log(String.Format("exit: Rank %.1f back to not set", rk.GetFloat())); rk.SetFloat(-1); }
		// BACK TO THE MAIN MENU (owner 2026-12-16 12:22: "you need the tutorial to take us back to main menu when done. ok? we
		// start the game with too much shit"): the map's "next" is EndTitle (MAPINFO), so leaving ends the game and the
		// title screen comes up; a new game starts from nothing. (It went to MAP01 with what you had left from here.)
		level.ExitLevel(0, false);
	}
}

// A LOCK's hitbox: it stands unseen in front of the lock's plate on the wall (the map's texture is what you see) and
// takes no harm; whatever hits it is shown to the room, which opens the lock or does not.
// THE DOOR's button: a target 24 wide and 40 high, flat against the wall over the button.
// +ISMONSTER: RSQ Melee's punch lands only on a monster (core.zs IsFoe), so until 2026-12-15 16:20 no punch ever touched
// the button's target; a "punch" pressed it only through Melee Opens Switches, the use from 64 units out. It counts for
// nothing (ClearCounters at spawn) and nothing targets it.
class RSQCT_ButtonLock : RSQCT_Lock
{
	Default { Radius 12; Height 40; +ISMONSTER -COUNTKILL }
}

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
		if (h && h.active) h.LockHit(room, slot, inflictor, source, mod, self);
		return 0;
	}
}


// THE BOSS room's damage edge (RSQCT_Classes.EdgeTick): the damage its owner DEALS x mult while the room renews it.
class RSQCT_BossEdge : Inventory
{
	int keep;
	double mult;
	Default { +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; Inventory.MaxAmount 1; }
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (!passive && damage > 0 && mult > 1 && level.maptime <= keep) newdamage = int(damage * mult + 0.5);
	}
	override void DoEffect()
	{
		Super.DoEffect();
		if (level.maptime > keep) Destroy();
	}
}

// HELD AT A HUGE HEALTH ON PURPOSE (owner 2026-12-16 11:11: "i can gp the first dude in the test map and i'm at six figures"):
// the Tutorial keeps its teachers, its dummy and DOWN's monster at 100000 health so nothing kills them. Brutal Doom's
// punch on a staggered monster (ExtremePunches) deals its whole health and 1000 more, and Gun Bonsai pays XP for damage up
// to the health a monster had: 100000 XP for one punch. This token says so, by name: RSQ Gun Bonsai VR pays no more than
// the monster's own spawn health for a hit on one that carries it (PerPlayerStats.zsc GetXPForDamage).
class RSQCT_Held : Inventory
{
	Default { +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; Inventory.MaxAmount 1; }
	static void Mark(Actor a) { if (a && !a.FindInventory("RSQCT_Held")) a.GiveInventoryType("RSQCT_Held"); }
}
