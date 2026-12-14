// THE TRAINING ROOM -- RSQ Controls' arcade hall of booths, the map RSQTRAIN (design/TRAINING_CONCEPT.md; phase 1 and 2,
// 2026-12-12).
//
// WHAT IT IS (owner, 12-12 13:34: "Training Room", in RSQ Controls, it may use the whole series; 13:42: "have fun with it
// ... a fun roster of monsters to coach new players"; 13:45: "this is Doom Arcade, not an insult simulator"): one map,
// built by tools/training/gen_training_map.py, a lit corridor of booths. Each booth teaches ONE move: you walk in, its host
// (a monster on a podium, an arcade cabinet's mascot) and Tactical Rig's ghost hand SHOW it, then it is yours; the booth
// knows when you did it, its door opens, Glow In The Dark rolls a green wave out of it, Visual Rewards pops, Score pays, and
// the sign over its door says PASSED with the booth's score and time (and NEW BEST! when it beats the saved best). The next
// booth's floor pulses amber. The core path:
//   1 CALIBRATE         Show On My Body stands the mirror up with every place lit; passed on a holster or a draw
//                       (Tactical Rig's own network events), or Measure Height
//   2 SHOOTING GALLERY  Common-colour zombies arrive on beams over the stages, TARGET! over each; the gun in your hand
//                       is left with a few rounds on purpose; passed on 6 kills and one reload
//   3 GUN RACK          two guns on the rack; passed on a holster and a draw
//   4 THE WHEEL         four guns on the wall, their names over them; passed when each was picked from the Wheel
//   5 THE HEAVY BAG     three Common imps held in place, PUNCH IT over each: jab, hook and uppercut (RSQ Melee names each
//                       blow: "punch.kind"); then a turret lobs slow fireballs: GUARD!, SWAT IT! ("returned.by").
//                       Passed: the three kinds of punch and one swat
//   6 BARREL ALLEY      barrels on a shelf (GRAB ME), a target dummy down the alley (TARGET!), one barrel far off (PULL
//                       ME). RSQ Distance Grab tells every "...GrabEventService" what the hands do (RSQDG_Events): a pull
//                       caught, a carried barrel thrown. Passed: a barrel pulled to the hand, and the dummy killed by a
//                       barrel's blast within 10 s of a throw
//   7 THE TRENCH        a chest-high wall, Common zombies in a pen behind it, a grenade crate. Pin (ring or teeth), throw
//                       over. Passed: a monster killed by a grenade (the blast's inflictor is RSQ Grenade's, or Brutal
//                       Doom's grenade)
//   8 CHECK YOUR WATCH  the booth goes dim, LOOK AT YOUR WRIST; Gun Cards' own watch-check reader answers ("inspect.any",
//                       RSQGC_GCopyService). Passed: the watch held a quarter of a second
//   9 THE COLOUR RUN    three waves on beams: Common, Green, Blue (RSQ Monsters' own retier), each colour named in the
//                       world as it lands. Passed: all three cleared
//  10 INSERT COIN       the Boss meter fills on the wall; INSERT COIN: step on the coin plate (or, with RSQ Boss loaded,
//                       its own call: the inside of the off wrist to your eyes and Use); a small Boss lands on a beam,
//                       Red when RSQ Monsters is loaded. Passed: the Boss down. Every booth's light waves, the grade goes
//                       up on the board, the exit opens: its floor takes you to the first map (inventory and health reset)
// The side rooms off the hall's middle (between booths 4 and 5), open from the start, nothing to pass:
//   THE SPECIALS WING   seven cabinets, each lit only when its mod is loaded: Saber, ShieldSaw, Grapple, Whip, the dark
//                       room (Flash and Flare: its lights go out as you walk in), SlowMo, LaserSight; a dummy in each
//                       (it comes back), a slow fireball / rocket turret in the ShieldSaw and SlowMo cabinets, the ghost
//                       hand's move where Tactical Rig has one
//   THE COLOUR GALLERY  the ladder behind glass, Common to White: a statue in each cell at that colour (RSQ Monsters'
//                       own: a kit monster retiered in place, or Colourful Hell's class for that colour), its name and one
//                       line; a museum
//   THE ARCADE WALL     six screens on the hall's walls: score, lives, gold, gun levels, DOWN, crits; one line each
//
// THE RULES IT KEEPS (the concept's): one booth, one move; show, then do; detect, don't ask (every pass is the real move's
// own signal, never a button of ours); never stuck (god mode for the whole map, a SKIP plate in every booth, a booth whose
// mod is not loaded stands DARK with its door open from the start); every mod still loads alone (every other mod is asked
// by name through RSQCT_Lookup, tools/lookup: only RSQ Controls is needed to play the map from end to end); text only as
// three-to-five-word signs.
//
// WHO SPEAKS (owner 13:45): an arcade cabinet in attract mode, never a drill sergeant. Upbeat, short: GET READY!, SHOOT!,
// RELOAD!, NICE!, BOOTH CLEAR!, READY? when you idle, SKIPPED (neutral) on a skip, TRY AGAIN! on a miss. The hosts show
// off the move, cheer and dance on a pass, and never mock. Their lines are the table below (HOST_* and LINES).
//
// HIGH SCORES: each booth's best score and the best total, in the CVar rsqct_train_best (nosave: kept in the engine's ini,
// never in a savegame; "b1 b2 .. b10 total"). Shown on each sign and on the board; NEW BEST! when beaten.
//
// WHAT IT ASKS OF THE SERIES, BY NAME (each answer missing only takes that touch away):
//   RSQVR_Service   "word.hold" / "word.clear" (signs and the hosts' lines, held over a MapSpot or the host), "word" (a
//                   one-off cheer), "pop" (a booth passed, a target down), "beam" (a target's arrival). Without it: the
//                   host's line is printed (A_Print), the signs are not drawn.
//   RSQGD_Service   "event.flare" (the next booth's floor, amber, again every FLARE_EVERY tics), "event.wave" (green, a pass)
//   RSQTR_RigService "mirror.show" / "ghost.demo" (ui: the network event that plays it, sent from UiTick), "rig.drawtic"
//                   (a draw), "rig.holster" (a holster really took the gun); its network events rsqtr_holster,
//                   rsqtr_holster_off, rsqtr_draw, rsqtr_draw_off, rsqtr_calib are heard here as every handler hears them
//   RS_ScoreService "award" (the booth's score, label "Training": an unknown label is paid on Score's Base row)
//   RSQMN_RosterService "retier" (a monster to a tier, instant: RSQ Monsters' own path, RS_ScoreReadout.zs), "set", "tier",
//                   GetString "set.class" (Colourful Hell's class for a colour)
//   wr_RigService   (RSQ Wheel) answers nothing we need: a pick is its "wr_grab" / "wr_webpick" network event followed by
//                   the gun in that hand changing
//   RSQML_Service   (RSQ Melee) "punch.kind" (objectArg the blow's inflictor: 0 jab, 1 hook, 2 uppercut), "returned.by"
//                   (objectArg a missile: >= 0 a fist sent it back or aside)
//   RSQDG_Events    (RSQ Distance Grab) tells RSQCT_TrainGrabEventService (props.zs) "pull.caught", "hold.throw", ...
//   RSQGC_GCopyService (RSQ Gun Cards) "inspect.any": 2 while a watch check is held
//   RSQMB_GCopyService (RSQ Boss) "pulse" (intArg 1, the off hand): 2 while the pulse check is held (its call's pose)
// Brutal Doom is told by class name (BrutalPistol / BDWeaponSpawner, as the series reads it elsewhere): its monsters host
// and fight; Doom's own otherwise. RSQ Grenade by RSQGN_Grenade, the specials by their own classes (SPECIALS below).
//
// THE RELOAD SIGNAL (2026-12-12, read from BD22 VR Reloaded 2.0.5's zscript/rsr/vreload.zs and its patched guns, e.g.
// actors/Weapons/Rifle.dec): the hand reload has no network event, and its tokens (RSR_Seated, RSR_Done) are given and
// taken inside one tic's zero-length state chain (RSR_Wait gives RSR_Tick, which seats the magazine and gives RSR_Seated;
// the next line jumps to RSR_Fill, which takes it), so no handler ever sees them between tics; the weapon state names
// (RSR_Fill) are zero-length too. What every reload leaves, by hand or the set's own: the gun's MAGAZINE (of its two
// ammo types the one with the smaller cap: Rifle's RifleAmmo 31 beside Clip2) goes UP in the same tic its RESERVE goes
// DOWN. A pickup only raises the reserve, firing only lowers the magazine, so that pair is a reload and nothing else. As
// the brief says, nothing was added to another mod for it (nor for any booth of phase 2).
//
// NETPLAY: a training room is played alone, but nothing here reads a local-only answer to decide play state: Tactical
// Rig's events and "rig.drawtic" / "rig.holster" are synced play state; the ghost and the mirror are local by design
// (sent from the console player's UiTick). Distance Grab's and Gun Cards' readers are the console player's (as they are in
// those mods).

class RSQCT_Training : EventHandler
{
	const MAPNAME = "RSQTRAIN";
	const NB = 10;                   // booths built
	const NT = 10;
	// the map's numbers (tools/training/gen_training_map.py says the same: change one, change the other)
	const TAG_FLOOR = 100;           // + k: every sector of booth k (k 0 the entrance)
	const TAG_SKIP = 200;            // + k: booth k's SKIP plate
	const TAG_DOOR = 300;            // + k: the door after booth k (300 the entrance's)
	const TAG_SIDE = 400;            // + 1 the specials wing's door, + 2 the colour gallery's
	const DOOR_HALL = 350;           // the hall's middle on to booth 5 (open from the start)
	const TAG_HALLEND = 150;         // the hall's middle
	const TAG_EXIT = 151;            // the exit room
	const TAG_WING = 130;            // + 1 + i: the specials wing's cabinet i
	const TAG_GALLERY = 160;         // the gallery's walk; + 1 + i its cell i
	const TAG_COIN = 140;            // booth 10's coin plate
	const TID_BOARD = 501;           // the hall's scoreboard, over the entrance's door
	const TID_HALL = 601;            // over door 350; + 10 the wing's sign, + 11 the gallery's, + 19 the gallery's title
	const TID_ARCADE = 621;          // + i: the arcade wall's screens
	const TID_EXIT = 650;
	const TID_WING = 700;            // + 10 i + 1 the cabinet's sign, + 2 its dummy, + 3 its turret
	const TID_CELL = 820;            // + i the gallery cell's statue
	const TID_SIGN = 1;              // 1000k + ...: the booth's sign (over its north door)
	const TID_HOST = 2;              //   the host's podium
	const TID_STAND = 3;             //   where you stand for the drill
	const TID_SKIPSIGN = 4;          //   over the SKIP plate
	const TID_METER = 5;             //   booth 10's Boss meter
	const TID_TARGET = 10;           //   targets: the gallery's (+0 .. +5), the bags, the dummy, the pen, the waves, the Boss
	const TID_GUN = 20;              //   gun spots (the rack's two, the wall's four), the barrel shelf, the crate, the coin
	const TID_TURRET = 30;           //   the heavy bag's turret

	// booth states
	enum EState { ST_WAIT, ST_SHOW, ST_DO, ST_PASSED, ST_SKIPPED, ST_DARK };

	const SHOW_TICS = 70;            // the show: the host's pose, the ghost hand (one move is 70 tics, ghost.zs DEMO_TICS)
	const NAG_TICS = 420;            // 12 s with nothing done: READY?
	const SKIP_TICS = 35;            // standing on the SKIP plate this long
	const FLARE_EVERY = 12;          // GITD's flare lasts 18 tics (handler.zs FLARE_TICS): asked again every 12, a pulse
	const GALLERY_KILLS = 6;
	const GALLERY_UP = 2;            // targets up at once
	const DRY_ROUNDS = 4;            // the gun is left this many rounds as the gallery starts ("runs dry on purpose")
	const BAG_HP = 1000;             // a heavy bag never goes down
	const TURRET_EVERY = 90;         // a slow fireball this often, once the punches are learned
	const THROW_KEEP = 350;          // a barrel's blast counts as the throw's for 10 s after it left the hand
	const WATCH_HOLD = 8;            // tics the watch check must be held
	const BOSS_HP = 1200;            // the small Boss (500 went down in two seconds to BD22 VR's rifle on the rig)
	const METER_TICS = 105;          // the Boss meter fills in 3 s
	const DIM = 72;                  // a dark booth's light (and the watch booth's dim)
	const LIGHT = 176;               // the map's light (gen_training_map.py LIGHT)

	// colours (0xRRGGBB): the series' arcade gold, a pass's green, the next booth's amber
	const C_GOLD = 0xFFD030;
	const C_GREEN = 0x40FF60;
	const C_AMBER = 0xFFA020;
	const C_WHITE = 0xFFFFFF;
	const C_GREY = 0x909090;
	const C_RED = 0xFF4040;
	const C_CYAN = 0x40E0FF;

	// ---- THE BOOTHS' TABLE (owner 13:42 / 13:45): name on the sign, the mod it needs, its host per monster set, its lines.
	static const String NAMES[] = { "CALIBRATE", "SHOOTING GALLERY", "GUN RACK", "THE WHEEL", "THE HEAVY BAG", "BARREL ALLEY",
		"THE TRENCH", "CHECK YOUR WATCH", "THE COLOUR RUN", "INSERT COIN" };
	static const String HOST_DOOM[] = { "DoomImp", "ZombieMan", "HellKnight", "Revenant", "LostSoul", "Demon", "Fatso",
		"Cacodemon", "BaronOfHell", "Cyberdemon" };
	static const String HOST_BD[] = { "Imp", "RifleZombie", "HellKnight2", "Revenant1", "TehLostSoul", "BullDemon",
		"Mancubus", "Cacodemon_", "BaronofHell2", "TheCyberdemon" };
	// LINES: enter | show | do | idle | pass | skip | miss (arcade calls, three words at most)
	static const String LINES[] = {
		"PLAYER 1|WATCH!|TOUCH A HOLSTER|READY?|PERFECT!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|SHOOT!|READY?|BOOTH CLEAR!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|HOLSTER IT!|READY?|GREAT!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PICK EACH GUN|READY?|BOOTH CLEAR!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PUNCH IT!|READY?|KNOCKOUT!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PULL A BARREL|READY?|BOOM!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PIN AND THROW!|READY?|BOOM!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|CHECK YOUR WRIST|READY?|NICE!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|CLEAR THE WAVES|READY?|PERFECT!|SKIPPED|TRY AGAIN!",
		"INSERT COIN|WATCH!|CALL THE BOSS|READY?|YOU WIN!|SKIPPED|TRY AGAIN!" };
	enum ELine { L_ENTER, L_SHOW, L_DO, L_IDLE, L_PASS, L_SKIP, L_MISS };
	static const String CHEERS[] = { "NICE!", "GREAT!", "COMBO!", "PERFECT!" };
	static const String PUNCHES[] = { "JAB!", "HOOK!", "UPPERCUT!" };

	// THE COLOUR RUN's waves: RSQ Monsters' ladder tier, its name, its colour on the signs
	static const int WAVE_TIER[] = { 1, 2, 3 };
	static const String WAVE_NAME[] = { "COMMON", "GREEN", "BLUE" };
	static const int WAVE_RGB[] = { 0xE0E0E0, 0x40FF40, 0x4090FF };
	static const String WAVE_DOOM[] = { "ZombieMan", "DoomImp", "ZombieMan" };
	static const String WAVE_BD[] = { "RifleZombie", "Imp", "RifleZombie" };

	// THE SPECIALS WING: cabinet i's name, the class that says its mod is loaded, its two lines, the ghost hand's move ("" none),
	// its turret's missile ("" none)
	static const String SPEC_NAME[] = { "SABER", "SHIELDSAW", "GRAPPLE", "WHIP", "DARK ROOM", "SLOW MOTION", "LASER" };
	static const String SPEC_CLASS[] = { "UBQS_Saber", "SSQ_ShieldSaw", "RSQGR_Service", "RSQWP_Service", "RSQFF_Service",
		"RSQSM_Service", "RSQLS_SightService" };
	static const String SPEC_LINES[] = { "SWING TO CUT|THROW IT ROUND", "BLOCK THE FIREBALL|THROW THE DISC",
		"HOOK A WALL|FLY TO IT", "SWING WIDE|CRACK THE GROUND", "LIGHTS OUT!|LIGHT A FLARE", "CROSS YOUR WRISTS|TIME SLOWS",
		"POINT YOUR GUN|FOLLOW THE DOT" };
	static const String SPEC_DEMO[] = { "saber", "shield", "", "whip", "flare", "", "" };
	static const String SPEC_SHOT[] = { "", "DoomImpBall", "", "", "", "Rocket", "" };
	const NSPEC = 7;

	// THE COLOUR GALLERY: the ladder (RS_TierLadder: 1 Common .. 13 White), a body for each cell, the colour, one line
	static const String CELL_NAME[] = { "COMMON", "GREEN", "BLUE", "PURPLE", "CYAN", "BROWN", "YELLOW", "FIREBLU", "GRAY",
		"RED", "ABYSS", "BLACK", "WHITE" };
	static const int CELL_RGB[] = { 0xE0E0E0, 0x40FF40, 0x4090FF, 0xC060FF, 0x40FFFF, 0xB08040, 0xFFE040, 0x60A0FF,
		0xA0A0A0, 0xFF3030, 0x8040C0, 0x606060, 0xFFFFFF };
	static const String CELL_LINE[] = { "THE PLAIN ONE", "ACID UNDERFOOT", "ITS SHOTS ZAP", "ONE MORE SHOT", "ICE SHOTS SLOW YOU",
		"HEALS ITS FRIENDS", "SETS YOU ALIGHT", "TWIN SHOTS, BLOWS UP", "STONE SKIN", "RAGES WHEN HURT",
		"PHASES AND RETURNS", "BOSS: CALLS FRIENDS", "BOSS: CALLS AND STEPS" };
	static const String CELL_BODY[] = { "ZombieMan", "ShotgunGuy", "DoomImp", "Demon", "ChaingunGuy", "Cacodemon",
		"HellKnight", "Revenant", "DoomImp", "BaronOfHell", "Demon", "HellKnight", "BaronOfHell" };
	const NCELL = 13;

	// THE ARCADE WALL: its six screens, the class that says the system is loaded
	static const String ARCADE[] = { "SCORE|KILLS PAY, STYLE PAYS MORE", "LIVES|BEAT A BOSS, GET 1UP",
		"GOLD|SPEND IT AT THE KIOSK", "GUN LEVELS|YOUR GUNS LEVEL UP", "DOWN|NOT OUT, GET BACK UP",
		"CRITS|BREAK WEAK POINTS" };
	static const String ARCADE_CLASS[] = { "RS_ScoreService", "RS_ScoreService", "RSQMB_Service", "RSQGB_Service",
		"RSQSM_Service", "RSQMB_Service" };

	bool active;                     // this map is RSQTRAIN
	bool started;
	bool bd;                         // Brutal Doom is loaded
	int godSet;                      // bit per player: god mode was put on here (taken off as the map is left)
	int st[NT + 1], since[NT + 1], score[NT + 1], bsecs[NT + 1];
	int best[NT + 1];                // the saved best per booth (0 none); best[0] the best total
	int lastDone[NT + 1];            // the tic something in the booth last went right (the idle nag counts from it)
	int skipOn;                      // tics on the current booth's SKIP plate
	int cur;                         // the booth the player is in (0 none / the entrance / the hall / a side room)
	int total, passed;
	int lastTag;                     // (the debug log: the sector tag the player stands on)
	bool finished, leaving;

	Actor host[NT + 1];
	String hostLine[NT + 1];         // the line held over each host now
	int hostDance[NT + 1];           // tics left of the host's dance (a pass) or pose (the show)
	String signLines[NT + 1];        // what each sign holds now, "|"-separated (to clear exactly what is up)
	String boardLines;

	// booth 1 / 3: Tactical Rig's moves seen since the booth started
	int holsters, draws, calibs;
	int pendHolsterTic;              // a holster event's tic, confirmed by "rig.holster" while it is recent
	String pendHolsterGun;
	int lastDrawTic;
	// booth 2
	Array<Actor> targets;
	Array<int> targetWake;           // the tic each target's beam lets it go (dormant until then)
	int kills, reloads, spawned, spotNext;
	int lastMag, lastRes;
	Class<Weapon> lastGun;
	// booth 3 / 4
	Array<Actor> shownGuns;          // the wall's display copies and the rack's pickups (removed when the booth ends)
	Array<String> wantGuns;          // the Wheel booth's four guns, by class name
	Array<String> pickedGuns;
	int wheelTic;                    // the last Wheel take (wr_grab / wr_webpick / wr_drag) -1: none
	String wheelFrom, wheelOffFrom;  // the guns in the hands as it came
	String prevReady, prevOff;       // the guns in the hands as the last tic ended
	// RSQ Monsters' retier, asked again each tic until it takes (a monster just spawned may not carry its kit yet)
	Array<Actor> rtA;
	Array<int> rtTier, rtTries;
	// booth 5
	Array<Actor> bags;
	Array<Actor> shots;              // the turrets' missiles (booth 5 and the wing), asked "returned.by" each tic
	Array<double> shotX, shotY, shotZ;   // ...where each was last tic (the debug log says where one ended; a dynamic array
	                                     // of Vector3 is refused by ZScript 4.14)
	int punchKinds, swats, turretTic;
	// booth 6
	Array<Actor> barrels;            // the shelf's (spot 0, 1) and the far one (spot 3)
	Array<int> barrelSpot;
	Actor dummy;
	int pulls, throwKills, lastThrowTic, barrelGone[4];
	// booth 7
	Array<Actor> pen;
	int nadeKills, penRespawn;
	// booth 8
	int watchTics;
	// booth 9
	Array<Actor> runMobs;
	int waveNo, waveAt, runKills;
	bool waveUp;
	// booth 10
	int coinPhase, coinAt;           // 0 the meter fills, 1 INSERT COIN, 2 the Boss, 3 won
	int meterShown;
	Actor coin, boss;
	int bossAt;
	bool useWas;
	// the side rooms
	Actor specDummy[NSPEC];
	int specDead[NSPEC], specShot[NSPEC];
	bool specOn[NSPEC];
	int inWing;                      // the cabinet the player is in, + 1 (0 none)
	Actor statues[NCELL];
	// the ghost hand and the mirror: asked from play, sent from the console player's UiTick (they are ui-scope answers)
	String demoAsk, demoWhat;
	int demoSerial;
	ui int demoSent;

	// =================================================================================================================
	// THE SERIES, BY NAME
	static clearscope Service Svc(Name n)
	{
		let it = RSQCT_Lookup.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}
	static clearscope bool Debug() { let c = CVar.FindCVar("rsqct_training_debug"); return c && c.GetBool(); }
	void Log(String s) { if (Debug()) Console.Printf("RSQCT TRAIN t%d %s", level.maptime, s); }

	static String Cls(Actor a) { return a ? String.Format("%s", a.GetClassName()) : "None"; }
	static bool ClassThere(String n) { Class<Object> c = n; return c != null; }   // any class: an actor, a service
	static bool Named(Actor a, String part) { return a && String.Format("%s", a.GetClassName()).MakeLower().IndexOf(part) >= 0; }

	// =================================================================================================================
	// THE MAP
	override void WorldLoaded(WorldEvent e)
	{
		active = level.MapName ~== MAPNAME;
		if (!active) return;
		bd = ClassThere("BDWeaponSpawner") || ClassThere("BrutalPistol");
		wheelTic = -1;
		pendHolsterTic = -1;
	}

	override void WorldUnloaded(WorldEvent e)
	{
		if (!active) return;
		// god mode was the room's, not the game's: it goes with the room (a player who had it on keeps it)
		for (int i = 0; i < MAXPLAYERS; i++)
			if ((godSet & (1 << i)) && playeringame[i]) players[i].cheats &= ~CF_GODMODE;
		godSet = 0;
	}

	PlayerPawn Player()
	{
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo) return players[i].mo;
		return null;
	}

	// every sector carrying a tag, by index
	static void Sectors(int tag, out Array<int> into)
	{
		into.Clear();
		let it = level.CreateSectorTagIterator(tag);
		int i;
		while ((i = it.Next()) >= 0) into.Push(i);
	}
	static void SetLight(int tag, int light)
	{
		Array<int> secs;
		Sectors(tag, secs);
		for (int i = 0; i < secs.Size(); i++) level.Sectors[secs[i]].SetLightLevel(light);
	}

	static Actor Spot(int tid)
	{
		let it = level.CreateActorIterator(tid);
		return it.Next();
	}

	void OpenDoor(int k) { OpenTag(TAG_DOOR + k); }
	// the door behind a fight closes while it runs (its monsters stay in the booth; the SKIP plate is still there)
	void CloseDoor(int k) { level.ExecuteSpecial(10, null, null, false, TAG_DOOR + k, 64); }   // 10 Door_Close
	// a class asked by a name held in a String (another mod's class: never a literal, which the compiler resolves and refuses
	// when that mod is not loaded)
	static class<Actor> C(String n) { class<Actor> cl = n; return cl; }
	static void OpenTag(int tag)
	{
		level.ExecuteSpecial(12, null, null, false, tag, 32);   // 12 Door_Open: speed 32, stays open
	}

	static int TagOf(Actor mo) { return (mo && mo.CurSector) ? mo.CurSector.GetTag(0) : 0; }

	// the booth the player stands in: 0 the entrance, the hall's middle, a side room or the exit; k a booth
	static int BoothOfTag(int tag)
	{
		if (tag > TAG_FLOOR && tag <= TAG_FLOOR + NB) return tag - TAG_FLOOR;
		if (tag > TAG_SKIP && tag <= TAG_SKIP + NB) return tag - TAG_SKIP;
		if (tag == TAG_COIN) return 10;
		return 0;
	}
	int BoothAt(Actor mo) { return BoothOfTag(TagOf(mo)); }

	// what booth k needs (the rule "a booth whose mod is missing is dark, its door open")
	bool Available(int k, PlayerPawn mo)
	{
		if (k == 1 || k == 3) return Svc("RSQTR_RigService") != null;
		if (k == 2) return ReloadGun(mo) != null;
		if (k == 4) return Svc("wr_RigService") != null;
		if (k == 5) return Svc("RSQML_Service") != null;
		if (k == 6) return Svc("RSQDG_ThrowService") != null;
		if (k == 7) return ClassThere("RSQGN_Grenade") || bd;
		if (k == 8) return Svc("RSQGC_GCopyService") != null;
		return k == 9 || k == 10;        // the Colour Run and INSERT COIN need nothing but monsters
	}

	// a gun that reloads: one with a Reload state and two ammo types (a magazine and a reserve). Doom's own guns have
	// neither; Brutal Doom's and the weapon sets' have both (BD22 VR's hand reload runs through Reload: RSR_Start)
	static Weapon ReloadGun(PlayerPawn mo)
	{
		if (!mo || !mo.player) return null;
		let w = mo.player.ReadyWeapon;
		if (w && CanReload(w)) return w;
		for (let i = mo.Inv; i; i = i.Inv)
		{
			let g = Weapon(i);
			if (g && CanReload(g)) return g;
		}
		return null;
	}
	static bool CanReload(Weapon w)
	{
		return w && w.FindState("Reload") && w.AmmoType1 && w.AmmoType2 && w.AmmoType1 != w.AmmoType2;
	}
	// a reloading gun's magazine and reserve: of its two ammo items, the smaller cap is the magazine
	static Inventory, Inventory MagRes(Weapon w)
	{
		if (!CanReload(w) || !w.Ammo1 || !w.Ammo2) return null, null;
		if (w.Ammo2.MaxAmount <= w.Ammo1.MaxAmount) return w.Ammo2, w.Ammo1;
		return w.Ammo1, w.Ammo2;
	}

	void Start(PlayerPawn mo)
	{
		started = true;
		LoadBest();
		// the dark booths: their doors open from the start, their floors dim
		for (int k = 1; k <= NB; k++)
		{
			since[k] = level.maptime;
			if (Available(k, mo)) { st[k] = ST_WAIT; continue; }
			st[k] = ST_DARK;
			SetLight(TAG_FLOOR + k, DIM);
			OpenDoor(k);
			SetSign(k, NAMES[k - 1] .. "|NOT LOADED", C_GREY);
			Log(String.Format("booth %d %s: dark, door open", k, NAMES[k - 1]));
		}
		for (int k = 1; k <= NB; k++)
		{
			if (st[k] != ST_DARK) SetSign(k, WaitSign(k), C_GOLD);
			SpawnHost(k);
			let sk = Spot(1000 * k + TID_SKIPSIGN);
			if (sk) Hold(sk, "SKIP", C_CYAN, 0.8);
		}
		OpenDoor(0);
		// the hall's middle: the way on and the side rooms are open from the start
		OpenTag(DOOR_HALL);
		OpenTag(TAG_SIDE + 1);
		OpenTag(TAG_SIDE + 2);
		let hs = Spot(TID_HALL); if (hs) { Hold(hs, "CORE PATH", C_GOLD, 1.0); }
		let s6 = Spot(TID_HALL + 10); if (s6) Hold(s6, "SPECIALS WING", C_CYAN, 1.0);
		let s7 = Spot(TID_HALL + 11); if (s7) Hold(s7, "COLOUR GALLERY", C_CYAN, 1.0);
		let s8 = Spot(TID_HALL + 19); if (s8) Hold(s8, "THE COLOUR LADDER", C_GOLD, 1.0);
		let ex = Spot(TID_EXIT); if (ex) { Hold(ex, "EXIT", C_GOLD, 1.2); Hold(ex, "TO THE GAME", C_WHITE, 0.9); }
		ArcadeWall();
		WingStart();
		CellsStart();
		Board();
		Log(String.Format("start: brutal doom %d, VR words %d, GITD %d, rig %d, wheel %d, score %d, monsters %d, melee %d, grab %d, grenade %d, cards %d, boss %d",
			bd, Svc("RSQVR_Service") != null, Svc("RSQGD_Service") != null, Svc("RSQTR_RigService") != null,
			Svc("wr_RigService") != null, Svc("RS_ScoreService") != null, Svc("RSQMN_RosterService") != null,
			Svc("RSQML_Service") != null, Svc("RSQDG_ThrowService") != null, ClassThere("RSQGN_Grenade"),
			Svc("RSQGC_GCopyService") != null, Svc("RSQMB_Service") != null));
	}

	// =================================================================================================================
	// HIGH SCORES: the CVar rsqct_train_best, "b1 .. b10 total" (Controls/CVARINFO.txt)
	void LoadBest()
	{
		for (int k = 0; k <= NT; k++) best[k] = 0;
		let c = CVar.FindCVar("rsqct_train_best");
		if (!c) return;
		Array<String> f;
		c.GetString().Split(f, " ", TOK_SKIPEMPTY);
		for (int k = 1; k <= NT && k - 1 < f.Size(); k++) best[k] = max(0, f[k - 1].ToInt());
		if (f.Size() > NT) best[0] = max(0, f[NT].ToInt());
	}
	void SaveBest()
	{
		let c = CVar.FindCVar("rsqct_train_best");
		if (!c) return;
		String s = "";
		for (int k = 1; k <= NT; k++) s = s .. String.Format("%d ", best[k]);
		s = s .. String.Format("%d", best[0]);
		c.SetString(s);
	}
	String WaitSign(int k)
	{
		String s = String.Format("%d %s", k, NAMES[k - 1]);
		if (best[k] > 0) s = s .. String.Format("|BEST %d", best[k]);
		return s;
	}

	// =================================================================================================================
	// WORDS (Visual Rewards): a sign is held words over a MapSpot; one word per line, each a line of its own (words.zs
	// stacks every held word on one actor). Without Visual Rewards nothing is drawn: the hosts' lines are printed instead.
	static void Hold(Actor a, String txt, int rgb, double size)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word.hold", txt, rgb, size, a);
	}
	static void Unhold(Actor a, String txt)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word.clear", txt, 0, 0, a);
	}
	static void Once(Actor a, String txt, int rgb, double secs)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word", txt, rgb, secs, a);
	}
	static void Pop(Actor a, int rgb, double size)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("pop", "", rgb, size, a);
	}
	static void Wave(Actor a, int rgb)
	{
		let gd = Svc("RSQGD_Service");
		if (gd && a) gd.GetInt("event.wave", "", rgb, 0, a);
	}

	// a sign's lines, "|"-separated: the first in rgb, the rest white; what was up before is cleared first
	void SetSign(int k, String lines, int rgb)
	{
		let a = Spot(1000 * k + TID_SIGN);
		if (!a) return;
		SwapLines(a, signLines[k], lines, rgb);
		signLines[k] = lines;
	}
	static void SwapLines(Actor a, String was, String now, int rgb)
	{
		Array<String> o, n;
		was.Split(o, "|");
		now.Split(n, "|");
		for (int i = 0; i < o.Size(); i++) if (o[i] != "" && n.Find(o[i]) == n.Size()) Unhold(a, o[i]);
		for (int i = 0; i < n.Size(); i++) if (n[i] != "") Hold(a, n[i], i == 0 ? rgb : C_WHITE, i == 0 ? 1.2 : 0.9);
	}

	// the hall's scoreboard: the total, the booths passed, the best total; the grade once the hall is done
	void Board()
	{
		let a = Spot(TID_BOARD);
		if (!a) return;
		int nOpen = 0;
		for (int k = 1; k <= NB; k++) if (st[k] != ST_DARK) nOpen++;
		String now = String.Format("TRAINING ROOM|SCORE %d|BOOTHS %d OF %d", total, passed, nOpen);
		if (finished) now = now .. "|GRADE " .. Grade(nOpen);
		if (best[0] > 0) now = now .. String.Format("|BEST %d", best[0]);
		SwapLines(a, boardLines, now, C_GOLD);
		boardLines = now;
	}
	// the arcade grade: the score against every open booth's 1000
	String Grade(int nOpen)
	{
		if (nOpen <= 0) return "S";
		int pct = total * 100 / (1000 * nOpen);
		if (pct >= 90) return "S";
		if (pct >= 75) return "A";
		if (pct >= 55) return "B";
		return "C";
	}

	// =================================================================================================================
	// THE HOSTS (owner 13:42 / 13:45): an arcade cabinet's mascot on a podium. A real monster of the loaded set, made a
	// statue that moves only when told: DORMANT (no thinking, and no damage: P_DamageMobj refuses a dormant actor), not
	// shootable and not in the blockmap (shots and projectiles pass), not solid, never a target, not counted as a kill,
	// and its state frozen (tics -1) so no action function runs: its frames are stepped by hand, with nofunction, for
	// the idle bob, the show's pose and the pass's dance. Brutal Doom's class when it is loaded, Doom's otherwise.
	void SpawnHost(int k)
	{
		let spot = Spot(1000 * k + TID_HOST);
		if (!spot) return;
		String cn = bd && ClassThere(HOST_BD[k - 1]) ? HOST_BD[k - 1] : HOST_DOOM[k - 1];
		let h = Statue(cn, spot.Pos, spot.angle);
		if (!h) return;
		Pose(h, "See", 0);
		host[k] = h;
		if (st[k] == ST_DARK) h.A_SetRenderStyle(0.35, STYLE_Translucent);
	}

	// a monster made a statue (the hosts, the gallery's cells)
	Actor Statue(String cn, Vector3 pos, double ang, bool noReplace = false)
	{
		class<Actor> c = cn;
		if (!c) return null;
		let h = Actor.Spawn(c, pos, (bd || noReplace) ? NO_REPLACE : ALLOW_REPLACE);
		if (!h) return null;
		h.ClearCounters();
		h.angle = ang;
		StatueFlags(h);
		h.A_ChangeLinkFlags(1, 0);
		return h;
	}
	static void StatueFlags(Actor h)
	{
		h.bDORMANT = true; h.bSHOOTABLE = false; h.bNONSHOOTABLE = true; h.bSOLID = false; h.bNEVERTARGET = true;
		h.bNOTAUTOAIMED = true;
		h.bFRIENDLY = true;      // nobody's enemy (other monsters leave it alone too)
		h.target = null;
	}

	// the host's frame: the n-th state of a sequence (wrapping), no action run, held until the next call
	static void Pose(Actor h, StateLabel lb, int n)
	{
		if (!h) return;
		State s0 = h.FindState(lb);
		if (!s0) s0 = h.SpawnState;
		State s = s0;
		int len = 1;
		for (State q = s0.NextState; q && q != s0 && len < 8; q = q.NextState) len++;
		n = n % len;
		for (int i = 0; i < n && s.NextState; i++) s = s.NextState;
		h.SetState(s, true);
		h.tics = -1;
	}

	void Say(int k, int line)
	{
		Array<String> l;
		LINES[k - 1].Split(l, "|");
		if (line >= l.Size()) return;
		SayText(k, l[line]);
	}
	void SayText(int k, String txt)
	{
		let h = host[k];
		if (hostLine[k] != "" && h) Unhold(h, hostLine[k]);
		hostLine[k] = txt;
		if (Svc("RSQVR_Service") && h) { Hold(h, txt, C_GOLD, 1.0); return; }
		let mo = Player();
		if (mo && cur == k) mo.A_Print(txt);     // no Visual Rewards: the line printed, only in the booth you are in
	}
	void Cheer(int k, String txt)
	{
		let h = host[k];
		if (Svc("RSQVR_Service")) { if (h) Once(h, txt, C_GREEN, 1.0); }
		else { let mo = Player(); if (mo) mo.A_Print(txt); }
		hostDance[k] = max(hostDance[k], 24);
	}

	void HostTick(int k)
	{
		let h = host[k];
		if (!h || h.bDestroyed) { host[k] = null; return; }
		// the statue's flags, every tic: another mod's own pass over the map's monsters (a tier kit, a champion) may set
		// a monster's flags back to its class's; the host must stay out of every fight
		StatueFlags(h);
		if (h.tics != -1) h.tics = -1;            // anything that set it going is stopped again
		int t = level.maptime;
		if (hostDance[k] > 0)
		{
			hostDance[k]--;
			// the dance: the walk cycle quick, a turn back and forth, and the attack pose on the beat
			if ((t / 6) % 4 == 3) Pose(h, "Missile", t / 3);
			else Pose(h, "See", t / 3);
			h.angle += (t / 6) % 2 ? 9 : -9;
			if (hostDance[k] == 0) { let sp = Spot(1000 * k + TID_HOST); if (sp) h.angle = sp.angle; }
		}
		else if (st[k] == ST_SHOW) Pose(h, "Missile", (t - since[k]) / 8);   // showing the move off
		else if (t % 16 == 0) Pose(h, "See", t / 16);                       // the idle bob
	}

	// =================================================================================================================
	// THE TIC
	override void WorldTick()
	{
		if (!active) return;
		let mo = Player();
		if (!mo) return;
		// god mode, the whole map (rule 4: never stuck)
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			if (!(players[i].cheats & CF_GODMODE)) { players[i].cheats |= CF_GODMODE; godSet |= 1 << i; }
		}
		if (!started) { if (level.maptime >= 2) Start(mo); return; }

		for (int k = 1; k <= NB; k++) HostTick(k);
		RetierTick();
		ReloadWatch(mo);
		GunWatch(mo);
		ShotsTick();

		// the next booth pulses amber
		int nx = NextBooth();
		if (nx > 0 && level.maptime % FLARE_EVERY == 0)
		{
			let gd = Svc("RSQGD_Service");
			if (gd)
			{
				Array<int> secs;
				Sectors(TAG_FLOOR + nx, secs);
				for (int i = 0; i < secs.Size(); i++) gd.GetInt("event.flare", "", secs[i], C_AMBER, null);
			}
		}

		// where the player is
		int stag = TagOf(mo);
		int at = BoothOfTag(stag);
		if (stag != lastTag) { lastTag = stag; Log(String.Format("player on sector tag %d at %.0f %.0f", stag, mo.pos.x, mo.pos.y)); }
		if (at != cur)
		{
			cur = at;
			if (at > 0 && st[at] == ST_WAIT) Enter(at, mo);
		}
		if (cur > 0) BoothTick(cur, mo);
		WingTick(mo, stag);
		if (level.maptime % 35 == 0) CellsTick();
		// THE EXIT: its floor, once booth 10 is done, takes you to the game
		if (stag == TAG_EXIT && !leaving && (st[10] == ST_PASSED || st[10] == ST_SKIPPED)) Leave();
	}

	int NextBooth()
	{
		for (int k = 1; k <= NB; k++) if (st[k] == ST_WAIT || st[k] == ST_SHOW || st[k] == ST_DO) return k;
		return 0;
	}

	void Enter(int k, PlayerPawn mo)
	{
		st[k] = ST_SHOW;
		since[k] = level.maptime;
		lastDone[k] = level.maptime;
		skipOn = 0;
		Say(k, L_ENTER);
		// THE SHOW: Tactical Rig's own (the mirror with every place lit, or the ghost hand doing the move), asked by name;
		// the host strikes its pose meanwhile
		if (k == 1) Ask("mirror.show", "BOTH");
		else if (k == 3) Ask("ghost.demo", "holster");
		else if (k == 7) Ask("ghost.demo", "nade");
		else if (k == 8) Ask("ghost.demo", "watch");
		else if (k == 10 && Svc("RSQMB_Service")) Ask("ghost.demo", "pulse");
		Log(String.Format("enter booth %d %s", k, NAMES[k - 1]));
	}

	void Ask(String what, String arg) { demoAsk = what; demoWhat = arg; demoSerial++; }

	// the show is over: the move is yours
	void BeginDo(int k, PlayerPawn mo)
	{
		st[k] = ST_DO;
		since[k] = level.maptime;
		lastDone[k] = level.maptime;
		Say(k, L_DO);
		holsters = 0; draws = 0; calibs = 0;
		let rig = Svc("RSQTR_RigService");
		lastDrawTic = rig ? rig.GetInt("rig.drawtic", "", 0, 0, mo) : -1;
		if (k == 2)
		{
			kills = 0; reloads = 0; spawned = 0; spotNext = 0;
			// THE GUN RUNS DRY ON PURPOSE: the gun in the hand keeps DRY_ROUNDS, its reserve at least half full, so the
			// reload comes in the first few shots
			let w = mo.player.ReadyWeapon;
			if (!CanReload(w)) w = ReloadGun(mo);
			Inventory mag, res;
			[mag, res] = MagRes(w);
			if (mag && res)
			{
				mag.Amount = min(mag.Amount, DRY_ROUNDS);
				res.Amount = max(res.Amount, res.MaxAmount / 2);
			}
		}
		if (k == 3) RackGuns(mo);
		if (k == 4) WallGuns(mo);
		if (k == 5) BagsUp(mo);
		if (k == 6) AlleyUp(mo);
		if (k == 7) TrenchUp(mo);
		if (k == 8) { watchTics = 0; SetLight(TAG_FLOOR + 8, DIM); let sp = Spot(8000 + TID_SIGN); if (sp) Hold(sp, "LOOK AT YOUR WRIST", C_CYAN, 1.0); }
		if (k == 9) { waveNo = -1; waveUp = false; waveAt = level.maptime + 20; runKills = 0; TopUp(mo); CloseDoor(8); }
		if (k == 10) { coinPhase = 0; coinAt = level.maptime; meterShown = -1; TopUp(mo); CloseDoor(9); }
	}

	void BoothTick(int k, PlayerPawn mo)
	{
		if (st[k] == ST_SHOW && level.maptime - since[k] >= SHOW_TICS) BeginDo(k, mo);
		if (st[k] != ST_SHOW && st[k] != ST_DO) return;
		// SKIP: on the plate for a second
		int tag = TagOf(mo);
		if (tag == TAG_SKIP + k) { if (++skipOn >= SKIP_TICS) { Skip(k); return; } }
		else skipOn = 0;
		if (st[k] != ST_DO) return;
		if (level.maptime - lastDone[k] >= NAG_TICS) { lastDone[k] = level.maptime; Say(k, L_IDLE); }

		if (k == 1 && (holsters + draws + calibs) > 0) Pass(k, mo);
		else if (k == 2)
		{
			GalleryTick(mo);
			if (kills >= GALLERY_KILLS && reloads >= 1) Pass(k, mo);
		}
		else if (k == 3 && holsters > 0 && draws > 0) Pass(k, mo);
		else if (k == 4 && wantGuns.Size() > 0)
		{
			int got = 0;
			for (int i = 0; i < wantGuns.Size(); i++) if (pickedGuns.Find(wantGuns[i]) < pickedGuns.Size()) got++;
			if (got >= wantGuns.Size()) Pass(k, mo);
		}
		else if (k == 5) { BagTick(mo); if (punchKinds == 7 && swats >= 1) Pass(k, mo); }
		else if (k == 6) { AlleyTick(mo); if (pulls >= 1 && throwKills >= 1) Pass(k, mo); }
		else if (k == 7) { TrenchTick(mo); if (nadeKills >= 1) Pass(k, mo); }
		else if (k == 8) WatchTick(mo);
		else if (k == 9) RunTick(mo);
		else if (k == 10) CoinTick(mo);
	}

	// =================================================================================================================
	// PASS AND SKIP
	void Pass(int k, PlayerPawn mo)
	{
		st[k] = ST_PASSED;
		int t = level.maptime - since[k];
		bsecs[k] = t / 35;
		// the booth's score: 1000, less 10 a second past the first 20, never under 300 (an arcade's time bonus)
		score[k] = clamp(1000 - max(0, bsecs[k] - 20) * 10, 300, 1000);
		total += score[k];
		passed++;
		OpenDoor(k);
		let sign = Spot(1000 * k + TID_SIGN);
		Wave(sign, C_GREEN);
		if (sign) Pop(sign, C_GOLD, 2.0);
		let sc = Svc("RS_ScoreService");
		if (sc) sc.GetInt("award", "Training", score[k], 0, mo);
		bool newBest = score[k] > best[k];
		if (newBest) { best[k] = score[k]; SaveBest(); }
		SetSign(k, String.Format("%s|PASSED|%d  %dS|%s", NAMES[k - 1], score[k], bsecs[k], newBest ? "NEW BEST!" : String.Format("BEST %d", best[k])), C_GREEN);
		Say(k, L_PASS);
		hostDance[k] = 70;
		EndBooth(k);
		if (k == NB) Finish(mo);
		Board();
		Log(String.Format("PASSED booth %d %s score %d time %d s%s (holsters %d draws %d calib %d kills %d reloads %d picks %d punches %d swats %d pulls %d throwkills %d nades %d watch %d wave %d runkills %d)",
			k, NAMES[k - 1], score[k], bsecs[k], newBest ? " NEW BEST" : "", holsters, draws, calibs, kills, reloads, pickedGuns.Size(),
			punchKinds, swats, pulls, throwKills, nadeKills, watchTics, waveNo, runKills));
	}

	void Skip(int k)
	{
		st[k] = ST_SKIPPED;
		OpenDoor(k);
		SetSign(k, NAMES[k - 1] .. "|SKIPPED", C_GREY);
		Say(k, L_SKIP);
		EndBooth(k);
		if (k == NB) Finish(Player());
		Board();
		Log(String.Format("SKIPPED booth %d %s", k, NAMES[k - 1]));
	}

	// THE HALL IS DONE (booth 10 passed or skipped): every booth's light waves, the grade goes up, the best total is kept
	void Finish(PlayerPawn mo)
	{
		finished = true;
		for (int k = 1; k <= NB; k++) Wave(Spot(1000 * k + TID_SIGN), k % 2 ? C_GOLD : C_GREEN);
		Wave(Spot(TID_BOARD), C_GOLD);
		bool newBest = total > best[0];
		if (newBest) { best[0] = total; SaveBest(); }
		int nOpen = 0;
		for (int k = 1; k <= NB; k++) if (st[k] != ST_DARK) nOpen++;
		let ex = Spot(TID_EXIT);
		if (ex) { Once(ex, "GRADE " .. Grade(nOpen), C_GOLD, 3.0); Pop(ex, C_GOLD, 2.0); }
		Log(String.Format("FINISHED: score %d, passed %d of %d, grade %s%s", total, passed, nOpen, Grade(nOpen), newBest ? ", NEW BEST TOTAL" : ""));
	}

	// to the game: the first map, inventory and health as a new game's (the room's guns and grenades stay here)
	void Leave()
	{
		leaving = true;
		String m = LevelInfo.MapExists("MAP01") ? "MAP01" : "E1M1";
		Log("exit to " .. m);
		level.ChangeLevel(m, 0, CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH);
	}

	// what the booth put in the room goes (a target still up, the wall's display guns, the bags, barrels, the pen, ...)
	void EndBooth(int k)
	{
		for (int i = 0; i < targets.Size(); i++) if (targets[i] && targets[i].health > 0) targets[i].Destroy();
		targets.Clear(); targetWake.Clear();
		for (int i = 0; i < shownGuns.Size(); i++) if (shownGuns[i] && !shownGuns[i].bDestroyed && k == 4) shownGuns[i].Destroy();
		shownGuns.Clear();
		Clear(bags); Clear(pen); Clear(runMobs);
		// the alley's barrels stay where they are (one may be in a hand: Distance Grab keeps its own hold on it); their signs go
		for (int i = 0; i < barrels.Size(); i++) if (barrels[i] && !barrels[i].bDestroyed) { Unhold(barrels[i], "GRAB ME"); Unhold(barrels[i], "PULL ME"); Unhold(barrels[i], "FLICK!"); }
		barrels.Clear(); barrelSpot.Clear();
		if (k == 9 || k == 10) OpenDoor(k - 1);
		if (dummy && !dummy.bDestroyed) dummy.Destroy();
		dummy = null;
		if (coin && !coin.bDestroyed) coin.Destroy();
		coin = null;
		if (boss && !boss.bDestroyed && boss.health > 0) boss.Destroy();
		boss = null;
		if (k == 8) { SetLight(TAG_FLOOR + 8, LIGHT); let sp = Spot(8000 + TID_SIGN); if (sp) Unhold(sp, "LOOK AT YOUR WRIST"); }
		if (k == 10) { let m = Spot(10000 + TID_METER); if (m) { Unhold(m, "BOSS METER"); Unhold(m, MeterText(meterShown)); Unhold(m, "FULL!"); } }
	}
	static void Clear(out Array<Actor> a)
	{
		for (int i = 0; i < a.Size(); i++) if (a[i] && !a[i].bDestroyed && a[i].health > 0) a[i].Destroy();
		a.Clear();
	}

	// the guns the player owns get rounds (the Colour Run and the Boss are fights: Doom's pistol alone would be slow)
	static void TopUp(PlayerPawn mo)
	{
		for (let i = mo.Inv; i; i = i.Inv)
		{
			let am = Ammo(i);
			if (am && am.Amount < am.MaxAmount / 2) am.Amount = am.MaxAmount / 2;
		}
		if (!mo.FindInventory("Shotgun") && !ClassThere("BDWeaponSpawner")) mo.GiveInventory("Shotgun", 1);
	}

	// =================================================================================================================
	// MONSTERS: a fight's monster (the loaded set's: Brutal Doom's class when it is loaded, Doom's otherwise, through the
	// engine's replacement so RSQ Monsters' own set applies), and RSQ Monsters' colour, asked by name
	Actor Fighter(String doomCls, String bdCls, Vector3 pos, PlayerPawn mo, int tier)
	{
		String cn = bd && ClassThere(bdCls) ? bdCls : doomCls;
		class<Actor> c = cn;
		if (!c) return null;
		let a = Actor.Spawn(c, pos, bd ? NO_REPLACE : ALLOW_REPLACE);
		if (!a) return null;
		if (mo) a.angle = a.AngleTo(mo);
		if (tier > 0) { rtA.Push(a); rtTier.Push(tier); rtTries.Push(10); }
		return a;
	}
	// RSQ Monsters' retier, until it takes: a kit monster changes in place; a Colourful Hell body is swapped for that
	// colour's (a new actor: the booths that use colours count monsters, not actors). Already that tier: nothing asked.
	void RetierTick()
	{
		if (rtA.Size() == 0) return;
		let mn = Svc("RSQMN_RosterService");
		for (int i = rtA.Size() - 1; i >= 0; i--)
		{
			let a = rtA[i];
			bool done = !mn || !a || a.bDestroyed || a.health <= 0 || --rtTries[i] <= 0;
			if (!done && mn.GetInt("tier", "", 0, 0, a) == rtTier[i]) done = true;
			if (!done && mn.GetInt("retier", "", rtTier[i], 1.0, a) == 1) done = true;
			if (done) { rtA.Delete(i); rtTier.Delete(i); rtTries.Delete(i); }
		}
	}
	// arrive on a Visual Rewards beam: hidden and dormant until it lets go (wake), the tics it takes
	int Beam(Actor a, String kind, int rgb)
	{
		let vr = Svc("RSQVR_Service");
		if (!vr || !a) return 1;
		int tics = vr.GetInt("beam", kind, rgb, 0, a);
		return tics > 0 ? tics : 1;
	}
	// the hostile monsters alive in the core path's booths (the waves and the Boss: counted, so a swapped body counts)
	int Hostiles()
	{
		int n = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!a.bISMONSTER || a.health <= 0 || a.bFRIENDLY || IsHost(a)) continue;
			if (BoothOfTag(TagOf(a)) >= 9) n++;
		}
		return n;
	}
	bool IsHost(Actor a)
	{
		for (int k = 1; k <= NT; k++) if (host[k] == a) return true;
		return false;
	}

	// =================================================================================================================
	// BOOTH 2: THE SHOOTING GALLERY. Targets arrive two at a time over the stages, each on a Visual Rewards beam (hidden
	// and dormant until the beam lets it go; dormant also means it takes no damage, so it cannot die unseen), TARGET!
	// held over it, Common colour by RSQ Monsters' own retier. Brutal Doom's zombie when it is loaded, Doom's otherwise.
	void GalleryTick(PlayerPawn mo)
	{
		int up = 0;
		for (int i = targets.Size() - 1; i >= 0; i--)
		{
			let t = targets[i];
			if (!t || t.bDestroyed) { targets.Delete(i); targetWake.Delete(i); continue; }
			if (t.health <= 0) continue;
			up++;
			if (t.bDORMANT && level.maptime >= targetWake[i]) { t.bDORMANT = false; Hold(t, "TARGET!", C_RED, 1.0); }
		}
		if (up < GALLERY_UP && kills + up < GALLERY_KILLS && level.maptime % 10 == 0) SpawnTarget(mo);
		if (reloads == 0 && kills >= 1 && level.maptime % 140 == 0) SayText(2, "RELOAD!");
	}

	void SpawnTarget(PlayerPawn mo)
	{
		let spot = Spot(2000 + TID_TARGET + spotNext % 6);
		spotNext++;
		if (!spot) return;
		let t = Fighter("ZombieMan", "RifleZombie", spot.Pos, mo, 1);
		if (!t) return;
		t.bDORMANT = true;
		spawned++;
		targets.Push(t); targetWake.Push(level.maptime + Beam(t, "v1", C_RED));
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		let a = e.Thing;
		// booth 2
		int i = targets.Find(a);
		if (i < targets.Size() && cur == 2 && st[2] == ST_DO)
		{
			kills++;
			lastDone[2] = level.maptime;
			Pop(a, C_GOLD, 1.0);
			Cheer(2, kills >= GALLERY_KILLS ? "PERFECT!" : CHEERS[(kills - 1) % 3]);
			Log(String.Format("gallery kill %d", kills));
			return;
		}
		// booth 6: the dummy, by a barrel's blast after a throw
		if (a == dummy && st[6] == ST_DO)
		{
			bool byBarrel = Named(e.Inflictor, "barrel");
			bool thrown = lastThrowTic > 0 && level.maptime - lastThrowTic <= THROW_KEEP;
			Log(String.Format("dummy down by %s (%s), last throw %d tics ago", Cls(e.Inflictor), Cls(e.DamageSource), lastThrowTic > 0 ? level.maptime - lastThrowTic : -1));
			Pop(a, C_GOLD, 1.5);
			dummy = null;
			barrelGone[2] = level.maptime;     // (the dummy comes back on the same clock)
			if (byBarrel && thrown) { throwKills++; lastDone[6] = level.maptime; Cheer(6, "BOOM!"); }
			else SayText(6, "THROW A BARREL!");
			return;
		}
		// booth 7: the pen, by a grenade
		i = pen.Find(a);
		if (i < pen.Size() && st[7] == ST_DO)
		{
			bool nade = Named(e.Inflictor, "grenade") || Named(e.Inflictor, "rsqgn_");
			Log(String.Format("pen kill by %s (%s)%s", Cls(e.Inflictor), Cls(e.DamageSource), nade ? ": a grenade" : ""));
			Pop(a, nade ? C_GOLD : C_GREY, 1.0);
			if (nade) { nadeKills++; lastDone[7] = level.maptime; Cheer(7, "BOOM!"); }
			else SayText(7, "USE A GRENADE!");
			return;
		}
		// booth 9 and 10: any monster of the fight (counted, not tracked: a Colourful Hell body may have been swapped)
		if (a.bISMONSTER && !IsHost(a) && !a.bFRIENDLY)
		{
			int b = BoothOfTag(TagOf(a));
			if (b == 9 && st[9] == ST_DO) { runKills++; lastDone[9] = level.maptime; Pop(a, waveNo >= 0 && waveNo < 3 ? WAVE_RGB[waveNo] : C_GOLD, 1.0); Log(String.Format("wave %d kill (%d)", waveNo + 1, runKills)); }
			if (b == 10 && st[10] == ST_DO && coinPhase == 2) { Pop(a, C_GOLD, 2.5); Log("the Boss is down"); }
		}
		// the wing's dummies
		for (int s = 0; s < NSPEC; s++) if (a == specDummy[s]) { specDummy[s] = null; specDead[s] = level.maptime; Pop(a, C_GOLD, 1.0); let sg = Spot(TID_WING + 10 * s + 1); if (sg) Once(sg, CHEERS[s % 4], C_GREEN, 1.0); }
	}

	// THE RELOAD (see the top: the magazine up in the tic the reserve goes down), any booth; counted in the gallery
	void ReloadWatch(PlayerPawn mo)
	{
		let w = mo.player.ReadyWeapon;
		Inventory mag, res;
		[mag, res] = MagRes(w);
		Class<Weapon> wc = null;
		if (w) wc = w.GetClass();
		if (!mag || !res) { lastGun = wc; lastMag = -1; return; }
		if (wc == lastGun && lastMag >= 0 && mag.Amount > lastMag && res.Amount < lastRes && cur == 2 && st[2] == ST_DO)
		{
			reloads++;
			lastDone[2] = level.maptime;
			Cheer(2, "GREAT!");
			if (hostLine[2] == "RELOAD!") SayText(2, "SHOOT!");
			Log(String.Format("reload %d (%s: magazine %d -> %d, reserve %d -> %d)", reloads, w.GetClassName(), lastMag, mag.Amount, lastRes, res.Amount));
		}
		lastGun = wc; lastMag = mag.Amount; lastRes = res.Amount;
	}

	// =================================================================================================================
	// BOOTHS 1 AND 3: TACTICAL RIG'S MOVES. Its network events reach every handler (rig.zs Press sends them); a holster is
	// counted once "rig.holster" says the gun that was in the hand really hangs in a holster (the rig refuses some), a
	// draw once "rig.drawtic" moves (synced play state, set by the draw itself). Measure Height ("rsqtr_calib") counts
	// for CALIBRATE.
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!active || e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player]) return;
		let mo = players[e.Player].mo;
		if (!mo) return;
		if (e.Name == "rsqtr_holster" || e.Name == "rsqtr_holster_off")
		{
			let w = e.Name == "rsqtr_holster" ? mo.player.ReadyWeapon : mo.player.OffhandWeapon;
			pendHolsterGun = Cls(w);
			pendHolsterTic = level.maptime;
		}
		else if (e.Name == "rsqtr_calib") { calibs++; Log("measure height"); }
		else if (e.Name == "wr_grab" || e.Name == "wr_webpick" || e.Name == "wr_drag")
		{
			wheelTic = level.maptime;
			// the guns as the last tic ended: the Wheel's own handler may already have switched them this tic, before
			// this one hears the same event (rig 2026-12-12: a main-hand pick was missed when read here)
			wheelFrom = prevReady;
			wheelOffFrom = prevOff;
		}
	}

	void GunWatch(PlayerPawn mo)
	{
		bool live = cur > 0 && st[cur] == ST_DO;
		let rig = Svc("RSQTR_RigService");
		if (rig)
		{
			if (pendHolsterTic >= 0 && level.maptime - pendHolsterTic <= 8 && pendHolsterGun != "None"
				&& rig.GetInt("rig.holster", pendHolsterGun, 0, 0, mo) >= 0)
			{
				pendHolsterTic = -1;
				if (live) { holsters++; lastDone[cur] = level.maptime; if (cur == 3 && draws == 0) SayText(3, "NOW DRAW!"); Cheer(cur, "NICE!"); }
				Log(String.Format("holster %s", pendHolsterGun));
			}
			int dt = rig.GetInt("rig.drawtic", "", 0, 0, mo);
			int dt2 = rig.GetInt("rig.drawtic", "", 1, 0, mo);
			dt = max(dt, dt2);
			if (dt != lastDrawTic && dt >= 0)
			{
				lastDrawTic = dt;
				if (live) { draws++; lastDone[cur] = level.maptime; if (cur == 3 && holsters == 0) SayText(3, "HOLSTER IT!"); Cheer(cur, "NICE!"); }
				Log("draw");
			}
		}
		// THE WHEEL: a take, then the gun in that hand changes (a pick: the Wheel puts the gun up through the engine's
		// own switch, so the class shows when the old gun is down: up to a second with Brutal Doom's)
		if (wheelTic >= 0)
		{
			if (level.maptime - wheelTic > 70) wheelTic = -1;
			else
			{
				let pw = mo.player.PendingWeapon;
				String pn = (pw && pw != WP_NOCHANGE) ? Cls(pw) : "None";
				String rn = Cls(mo.player.ReadyWeapon), on = Cls(mo.player.OffhandWeapon);
				String now = "";
				if (pn != "None" && pn != wheelFrom) now = pn;
				else if (rn != "None" && rn != wheelFrom) now = rn;
				else if (on != "None" && on != wheelOffFrom) now = on;
				if (now != "")
				{
					wheelTic = -1;
					Picked(mo, now);
				}
			}
		}
		prevReady = Cls(mo.player.ReadyWeapon);
		prevOff = Cls(mo.player.OffhandWeapon);
	}

	void Picked(PlayerPawn mo, String gun)
	{
		Log(String.Format("wheel pick %s", gun));
		if (cur != 4 || st[4] != ST_DO) return;
		lastDone[4] = level.maptime;
		if (wantGuns.Find(gun) == wantGuns.Size() || pickedGuns.Find(gun) < pickedGuns.Size()) { Say(4, L_MISS); return; }
		pickedGuns.Push(gun);
		Cheer(4, CHEERS[(pickedGuns.Size() - 1) % 3]);
		// its name on the wall goes green
		for (int i = 0; i < shownGuns.Size(); i++)
		{
			let g = shownGuns[i];
			if (!g || Cls(g) != gun) continue;
			Unhold(g, g.GetTag());
			Hold(g, g.GetTag(), C_GREEN, 0.8);
			Pop(g, C_GREEN, 0.8);
		}
	}

	// the guns a booth shows: the first gun of each of these slots in the player's own weapon slots (the loaded set's:
	// Doom's, Brutal Doom's, a weapon set's), so the booth teaches the guns this game really has
	static void SlotGuns(PlayerPawn mo, int from, int to, out Array<String> into)
	{
		into.Clear();
		for (int s = from; s <= to; s++)
		{
			if (mo.player.weapons.SlotSize(s) <= 0) continue;
			let c = mo.player.weapons.GetWeapon(s, 0);
			let d = c ? GetDefaultByType(c) : null;
			if (d) into.Push(String.Format("%s", d.GetClassName()));
		}
	}

	// BOOTH 3: two guns on the rack (real pickups: walk onto the rack and they are yours)
	void RackGuns(PlayerPawn mo)
	{
		Array<String> g;
		SlotGuns(mo, 3, 4, g);
		for (int i = 0; i < g.Size() && i < 2; i++)
		{
			let spot = Spot(3000 + TID_GUN + i);
			class<Actor> c = g[i];
			if (!spot || !c) continue;
			let a = Actor.Spawn(c, spot.Pos);
			if (a) { a.angle = spot.angle; Hold(a, a.GetTag(), C_GOLD, 0.7); }
		}
	}

	// BOOTH 4: four guns on the wall (display copies: not pickups, held in the air), their names over them; the player
	// is given each one he lacks, so each can be picked from the Wheel
	void WallGuns(PlayerPawn mo)
	{
		SlotGuns(mo, 3, 6, wantGuns);
		pickedGuns.Clear();
		for (int i = 0; i < wantGuns.Size(); i++)
		{
			class<Inventory> c = wantGuns[i];
			if (!c) continue;
			if (!mo.FindInventory(c)) mo.GiveInventory(c, 1);
			// and rounds for it: the Wheel refuses a gun with no ammo anywhere (a dry click, its README), and a gun given
			// bare can come with none (rig 2026-12-12: Brutal Doom's Incendiary Launcher could never be picked)
			let g = Weapon(mo.FindInventory(c));
			if (g) for (int a = 0; a < 2; a++)
			{
				let at = a == 0 ? g.AmmoType1 : g.AmmoType2;
				if (!at) continue;
				let am = mo.FindInventory(at);
				let def = GetDefaultByType(at);
				int want = max(1, def.MaxAmount / 4);
				if (!am) mo.GiveInventory(at, want);
				else if (am.Amount < want) am.Amount = want;
			}
			let spot = Spot(4000 + TID_GUN + i);
			if (!spot) continue;
			let a = Actor.Spawn(c, spot.Pos);
			if (!a) continue;
			a.bSPECIAL = false;      // not a pickup: a picture of the gun
			a.bNOGRAVITY = true;
			a.angle = spot.angle;
			shownGuns.Push(a);
			Hold(a, a.GetTag(), C_GOLD, 0.8);
		}
		String names = "";
		for (int i = 0; i < wantGuns.Size(); i++) names = names .. " " .. wantGuns[i];
		Log(String.Format("wheel guns: %d:%s", wantGuns.Size(), names));
	}

	// =================================================================================================================
	// BOOTH 5: THE HEAVY BAG. Three Common imps held in place: their state frozen (no thinking, no attack), set back on
	// their spot and topped up every tic, PUNCH IT over each. RSQ Melee names every blow ("punch.kind" of the damage's
	// inflictor: its glove or the RSQ_GloveFist of any other fist). Once jab, hook and uppercut have landed, a turret over
	// the far wall lobs a slow fireball every TURRET_EVERY tics, shot from a bag (so it has a shooter to be sent back to):
	// GUARD!, then SWAT IT!; RSQ Melee's "returned.by" says a fist sent it back or aside.
	void BagsUp(PlayerPawn mo)
	{
		punchKinds = 0; swats = 0; turretTic = 0;
		Clear(bags);
		for (int i = 0; i < 3; i++)
		{
			let spot = Spot(5000 + TID_TARGET + i);
			if (!spot) continue;
			let b = Fighter("DoomImp", "Imp", spot.Pos, mo, 1);
			if (!b) continue;
			b.ClearCounters();
			b.health = BAG_HP;
			b.bNOPAIN = true;
			bags.Push(b);
			Hold(b, "PUNCH IT", C_RED, 0.9);
		}
	}
	void BagTick(PlayerPawn mo)
	{
		for (int i = 0; i < bags.Size(); i++)
		{
			let b = bags[i];
			if (!b || b.bDestroyed) continue;
			let spot = Spot(5000 + TID_TARGET + i);
			if (b.health > 0) b.health = BAG_HP;
			b.target = null;
			b.vel = (0, 0, 0);
			if (spot && (b.pos - spot.pos).Length() > 0.5) b.SetOrigin(spot.pos, true);
			b.angle = b.AngleTo(mo);
			if (b.tics != -1) Pose(b, "Pain", 0);
			if (b.tics == -1 && level.maptime % 20 == 0) Pose(b, "Spawn", level.maptime / 20);
		}
		// the turret, once the three punches are in
		if (punchKinds == 7 && swats == 0 && level.maptime - turretTic >= TURRET_EVERY && bags.Size() > 0 && bags[0])
		{
			turretTic = level.maptime;
			let sp = Spot(5000 + TID_TURRET);
			if (sp)
			{
				let m = TurretShot(bags[0], sp.pos, mo, "DoomImpBall", 0.5);
				if (m) { ShotAdd(m); Hold(m, "SWAT IT!", C_RED, 0.8); }
				Log(String.Format("turret: %s at %.0f %.0f %.0f, %.1f a tic", Cls(m), sp.pos.x, sp.pos.y, sp.pos.z, m ? m.vel.Length() : 0));
				if (hostLine[5] != "SWAT IT!") SayText(5, "SWAT IT!");
			}
		}
	}
	override void WorldThingDamaged(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		if (bags.Find(e.Thing) < bags.Size() && st[5] == ST_DO)
		{
			let ml = Svc("RSQML_Service");
			int kind = ml ? ml.GetInt("punch.kind", "", 0, 0, e.Inflictor) : -1;
			if (kind < 0 || kind > 2) return;
			lastDone[5] = level.maptime;
			Once(e.Thing, PUNCHES[kind], (punchKinds & (1 << kind)) ? C_WHITE : C_GREEN, 0.8);
			if (!(punchKinds & (1 << kind)))
			{
				punchKinds |= 1 << kind;
				Log(String.Format("punch %s (%d of 3)", PUNCHES[kind], (punchKinds & 1) + ((punchKinds >> 1) & 1) + ((punchKinds >> 2) & 1)));
				if (punchKinds == 7) { SayText(5, "GUARD!"); Cheer(5, "COMBO!"); turretTic = level.maptime - TURRET_EVERY + 35; }
				else SayText(5, (punchKinds & 1) == 0 ? "JAB!" : ((punchKinds & 2) == 0 ? "HOOK!" : "UPPERCUT!"));
			}
		}
	}
	// the turrets' missiles: a swat is RSQ Melee's "returned.by" (0 a punch back, 1 Swat Back, 2 the Guard's reflect,
	// 3 a plain swat aside)
	// A TURRET'S SHOT: Doom's own missile, never the loaded set's replacement (rig 2026-12-12: Brutal Doom's FireBall_ from
	// SpawnMissileXYZ flew off east and died on the booth's wall every time), aimed by hand at the player's middle at a
	// share of its speed; its shooter is the given monster or dummy, so a fist can send it back
	Actor TurretShot(Actor shooter, Vector3 at, Actor to, String cls, double share)
	{
		class<Actor> c = C(cls);
		if (!c || !to) return null;
		let m = Actor.Spawn(c, at, NO_REPLACE);
		if (!m) return null;
		m.target = shooter;
		Vector3 d = (to.pos + (0, 0, to.height * 0.5)) - at;
		m.angle = atan2(d.y, d.x);
		m.pitch = -atan2(d.z, d.xy.Length());
		m.vel = d.Unit() * m.speed * share;
		return m;
	}
	void ShotAdd(Actor m) { shots.Push(m); shotX.Push(m.pos.x); shotY.Push(m.pos.y); shotZ.Push(m.pos.z); }
	void ShotDel(int i) { shots.Delete(i); shotX.Delete(i); shotY.Delete(i); shotZ.Delete(i); }
	void ShotsTick()
	{
		if (shots.Size() == 0) return;
		let ml = Svc("RSQML_Service");
		for (int i = shots.Size() - 1; i >= 0; i--)
		{
			let m = shots[i];
			if (!m || m.bDestroyed || !m.bMISSILE)
			{
				let mo = Player();
				if (mo) Log(String.Format("shot gone at %.0f %.0f %.0f, %.0f from you", shotX[i], shotY[i], shotZ[i], (mo.pos.xy - (shotX[i], shotY[i])).Length()));
				ShotDel(i);
				continue;
			}
			shotX[i] = m.pos.x; shotY[i] = m.pos.y; shotZ[i] = m.pos.z;
			int r = ml ? ml.GetInt("returned.by", "", 0, 0, m) : -1;
			if (r < 0) continue;
			ShotDel(i);
			Unhold(m, "SWAT IT!");
			if (cur == 5 && st[5] == ST_DO)
			{
				swats++;
				lastDone[5] = level.maptime;
				Cheer(5, r == 2 ? "BLOCKED!" : "SWATTED!");
				Log(String.Format("swat (returned.by %d)", r));
			}
			else if (inWing > 0) { let sg = Spot(TID_WING + 10 * (inWing - 1) + 1); if (sg) Once(sg, "SWATTED!", C_GREEN, 1.0); }
		}
	}

	// =================================================================================================================
	// BOOTH 6: BARREL ALLEY. Two barrels on the shelf (GRAB ME), one far off by the north wall (PULL ME), the target dummy
	// down the alley (TARGET!). Everything put back when it is gone (2 s). RSQ Distance Grab tells us what the hands do
	// (GrabEvent, from RSQCT_TrainGrabEventService): a barrel pulled and caught is the pull; a barrel thrown starts the
	// throw's clock, and the dummy dying by a barrel's blast inside it is the throw kill (Distance Grab's own blast, or
	// RSQ Melee's launched barrel when Melee takes the throw: both name themselves barrels).
	void AlleyUp(PlayerPawn mo)
	{
		pulls = 0; throwKills = 0; lastThrowTic = 0;
		for (int i = 0; i < 4; i++) barrelGone[i] = level.maptime - 100;
		barrels.Clear(); barrelSpot.Clear();
	}
	void AlleyTick(PlayerPawn mo)
	{
		// the barrels: spots 0, 1 the shelf, 3 the far one (2 is the dummy's clock)
		for (int s = 0; s < 4; s++)
		{
			if (s == 2) continue;
			int i = barrelSpot.Find(s);
			if (i < barrelSpot.Size())
			{
				let b = barrels[i];
				// gone: blown up, or carried off and thrown (it is no longer near its spot and not in a hand)
				if (b && !b.bDestroyed && b.health > 0) continue;
				barrels.Delete(i); barrelSpot.Delete(i);
				barrelGone[s] = level.maptime;
				continue;
			}
			if (level.maptime - barrelGone[s] < 70) continue;
			let spot = Spot(6000 + TID_GUN + s);
			if (!spot) continue;
			let b = Actor.Spawn("ExplosiveBarrel", spot.Pos, ALLOW_REPLACE);
			if (!b) continue;
			barrels.Push(b); barrelSpot.Push(s);
			Hold(b, s == 3 ? "PULL ME" : "GRAB ME", s == 3 ? C_CYAN : C_GOLD, 0.8);
		}
		if (!dummy && level.maptime - barrelGone[2] >= 70)
		{
			let spot = Spot(6000 + TID_TARGET);
			if (spot) { dummy = Actor.Spawn("RSQCT_Dummy", spot.Pos); if (dummy) { dummy.angle = spot.angle; Hold(dummy, "TARGET!", C_RED, 1.0); } }
		}
	}
	// Distance Grab's news (RSQDG_Events.Tell, through props.zs RSQCT_TrainGrabEventService)
	void GrabEvent(String what, int hand, Actor a)
	{
		Log(String.Format("grab %s hand %d %s", what, hand, Cls(a)));
		if (!(st[6] == ST_DO && cur == 6)) return;
		bool barrel = Named(a, "barrel");
		if (what == "pull.lock" && barrel) { Unhold(a, "PULL ME"); Hold(a, "FLICK!", C_CYAN, 0.8); }
		if (what == "pull.caught" && barrel)
		{
			pulls++;
			lastDone[6] = level.maptime;
			Unhold(a, "FLICK!"); Unhold(a, "PULL ME"); Unhold(a, "GRAB ME");
			Cheer(6, "GOT IT!");
			SayText(6, "THROW IT!");
		}
		// a thrown barrel; RSQ Melee's barrel launch takes the barrel away as it is thrown (its flying barrel takes its place),
		// so Distance Grab tells that throw with no thing (rig 2026-12-12: "hold.throw hand 1 None", then the dummy down by
		// the barrel's blast 37 tics later)
		if (what == "hold.throw" && (barrel || !a))
		{
			lastThrowTic = level.maptime;
			lastDone[6] = level.maptime;
			if (pulls == 0) SayText(6, "NOW PULL ONE!");
		}
	}

	// =================================================================================================================
	// BOOTH 7: THE TRENCH. A chest-high wall, three Common zombies in the pen behind it (blockmonsters keep them there),
	// RSQ Grenade's grenade and a pack on the crate. A pen monster killed by a grenade passes; one killed otherwise comes
	// back (USE A GRENADE!). Brutal Doom's own grenade counts too (its inflictor names itself one).
	void TrenchUp(PlayerPawn mo)
	{
		nadeKills = 0; penRespawn = 0;
		Clear(pen);
		if (ClassThere("RSQGN_Grenade"))
		{
			String gn = "RSQGN_Grenade", an = "RSQGN_Ammo", pn = "RSQGN_Pack";
			class<Inventory> gc = gn;
			class<Inventory> ac = an;
			if (gc) mo.GiveInventory(gc, 1);
			let am = ac ? mo.FindInventory(ac) : null;
			if (ac && !am) mo.GiveInventory(ac, 6);
			else if (am && am.Amount < 6) am.Amount = 6;
			let crate = Spot(7000 + TID_GUN);
			if (crate && C(pn)) { let p = Actor.Spawn(C(pn), crate.Pos); if (p) Hold(p, "GRENADES", C_GOLD, 0.7); }
		}
		for (int i = 0; i < 3; i++) PenUp(mo, i);
	}
	void PenUp(PlayerPawn mo, int i)
	{
		let spot = Spot(7000 + TID_TARGET + i);
		if (!spot) return;
		let a = Fighter("ZombieMan", "RifleZombie", spot.Pos, mo, 1);
		if (!a) return;
		a.ClearCounters();
		pen.Push(a);
		Hold(a, "TARGET!", C_RED, 0.9);
	}
	void TrenchTick(PlayerPawn mo)
	{
		for (int i = pen.Size() - 1; i >= 0; i--) if (!pen[i] || pen[i].bDestroyed || pen[i].health <= 0) pen.Delete(i);
		if (pen.Size() < 3) { if (penRespawn == 0) penRespawn = level.maptime + 70; }
		if (penRespawn > 0 && level.maptime >= penRespawn) { penRespawn = 0; for (int i = pen.Size(); i < 3; i++) PenUp(mo, i); }
	}

	// =================================================================================================================
	// BOOTH 8: CHECK YOUR WATCH. The booth goes dim, LOOK AT YOUR WRIST over the door, the ghost hand shows it. Gun Cards'
	// own reader (the series' wrist checks' home, gestcopy.zs) answers "inspect.any" 2 while a watch check is held; the
	// card it shows on the wrist is the answer the player sees. Passed when it is held WATCH_HOLD tics.
	void WatchTick(PlayerPawn mo)
	{
		let gc = Svc("RSQGC_GCopyService");
		int v = gc ? gc.GetInt("inspect.any", "", 0, 0, mo) : 0;
		if (v == 2) { watchTics++; lastDone[8] = level.maptime; }
		else watchTics = 0;
		if (watchTics >= WATCH_HOLD) Pass(8, mo);
	}

	// =================================================================================================================
	// BOOTH 9: THE COLOUR RUN. Three waves, each of three monsters arriving on beams at RSQ Monsters' colour for it
	// (Common, Green, Blue: their powers are RSQ Monsters' own), the colour's name popping over the arena as it lands and
	// held over each. The next wave comes when none of this one is left; the third cleared is the pass.
	void RunTick(PlayerPawn mo)
	{
		if (waveUp)
		{
			// the wave's arrivals let go as their beams end
			for (int i = 0; i < runMobs.Size(); i++)
			{
				let a = runMobs[i];
				if (a && !a.bDestroyed && a.bDORMANT && level.maptime >= waveAt) { a.bDORMANT = false; Hold(a, WAVE_NAME[waveNo], WAVE_RGB[waveNo], 0.9); }
			}
			if (level.maptime % 8 == 0 && level.maptime > waveAt + 10 && Hostiles() == 0)
			{
				waveUp = false;
				runMobs.Clear();
				Log(String.Format("wave %d %s cleared", waveNo + 1, WAVE_NAME[waveNo]));
				if (waveNo >= 2) { Pass(9, mo); return; }
				Cheer(9, "WAVE CLEAR!");
				waveAt = level.maptime + 35;
			}
			return;
		}
		if (level.maptime < waveAt) return;
		waveNo++;
		waveUp = true;
		int beam = 1;
		for (int i = 0; i < 3; i++)
		{
			let spot = Spot(9000 + TID_TARGET + (waveNo * 2 + i) % 6);
			if (!spot) continue;
			let a = Fighter(WAVE_DOOM[waveNo], WAVE_BD[waveNo], spot.Pos, mo, WAVE_TIER[waveNo]);
			if (!a) continue;
			a.ClearCounters();
			a.bDORMANT = true;
			runMobs.Push(a);
			beam = max(beam, Beam(a, waveNo == 0 ? "v1" : "v2", WAVE_RGB[waveNo]));
		}
		waveAt = level.maptime + beam;
		let sg = Spot(9000 + TID_SIGN);
		if (sg) { Once(sg, WAVE_NAME[waveNo] .. "!", WAVE_RGB[waveNo], 2.0); Pop(sg, WAVE_RGB[waveNo], 2.0); }
		SayText(9, String.Format("WAVE %d", waveNo + 1));
		Log(String.Format("wave %d %s: %d up", waveNo + 1, WAVE_NAME[waveNo], runMobs.Size()));
	}

	// =================================================================================================================
	// BOOTH 10: INSERT COIN. The Boss meter fills on the north wall (BOSS METER, its percent, FULL!); then the coin turns
	// over its plate, INSERT COIN: step on the plate. With RSQ Boss loaded its own call works too (the pulse check: the
	// inside of the off wrist to your eyes, read by RSQ Boss's reader, and Use). A small Boss (a Baron, BOSS_HP) lands on
	// RSQ Visual Rewards' biggest beam, Red by RSQ Monsters' retier (its health held to BOSS_HP: an instant tier change can
	// fill it); the fight is counted, not tracked. Down: YOU WIN!, the hall is finished.
	static String MeterText(int pct) { return String.Format("%d PERCENT", pct); }
	void CoinTick(PlayerPawn mo)
	{
		let m = Spot(10000 + TID_METER);
		if (coinPhase == 0)
		{
			int pct = min(100, (level.maptime - coinAt) * 100 / METER_TICS) / 10 * 10;
			if (pct != meterShown && m)
			{
				if (meterShown < 0) Hold(m, "BOSS METER", C_GOLD, 1.0);
				else Unhold(m, MeterText(meterShown));
				Hold(m, MeterText(pct), pct >= 100 ? C_GOLD : C_WHITE, 0.9);
				meterShown = pct;
			}
			if (pct < 100) return;
			coinPhase = 1;
			lastDone[10] = level.maptime;
			if (m) { Hold(m, "FULL!", C_GREEN, 1.2); Pop(m, C_GOLD, 1.5); }
			let cs = Spot(10000 + TID_GUN);
			if (cs)
			{
				coin = Actor.Spawn("RSQCT_Coin", cs.Pos);
				if (coin) { Hold(coin, "INSERT COIN", C_GOLD, 1.0); if (Svc("RSQMB_Service")) Hold(coin, "OR WRIST AND USE", C_WHITE, 0.7); }
			}
			SayText(10, "CALL THE BOSS");
			return;
		}
		if (coinPhase == 1)
		{
			bool use = (mo.player.cmd.buttons & BT_USE) != 0;
			bool call = TagOf(mo) == TAG_COIN;
			let rd = Svc("RSQMB_GCopyService");
			if (!call && rd && use && !useWas && rd.GetInt("pulse", "", 1, 0, mo) == 2) call = true;
			useWas = use;
			if (!call) return;
			coinPhase = 2;
			lastDone[10] = level.maptime;
			if (coin) { Pop(coin, C_GOLD, 1.5); coin.Destroy(); coin = null; }
			mo.A_StartSound("misc/chat", CHAN_AUTO, CHANF_LOCAL, 0.8, ATTN_NONE);
			let sp = Spot(10000 + TID_TARGET);
			if (sp)
			{
				boss = Fighter("BaronOfHell", "BaronofHell2", sp.Pos, mo, ClassThere("RSQMN_RosterService") ? 10 : 0);
				if (boss)
				{
					boss.ClearCounters();
					boss.bDORMANT = true;
					bossAt = level.maptime + Beam(boss, "v4", C_RED);
					boss.health = BOSS_HP;
				}
			}
			SayText(10, "BOSS!");
			Log("the Boss is called");
			return;
		}
		if (coinPhase == 2)
		{
			if (boss && !boss.bDestroyed && boss.bDORMANT && level.maptime >= bossAt) { boss.bDORMANT = false; Hold(boss, "BOSS!", C_RED, 1.4); }
			if (boss && !boss.bDestroyed && boss.health > BOSS_HP && level.maptime < bossAt + 70) boss.health = BOSS_HP;
			if (level.maptime > bossAt + 10 && level.maptime % 8 == 0 && Hostiles() == 0)
			{
				coinPhase = 3;
				Pass(10, mo);
			}
		}
	}

	// =================================================================================================================
	// THE SIDE ROOMS
	// THE ARCADE WALL: the six screens, lit when the system's mod is loaded (grey otherwise)
	void ArcadeWall()
	{
		for (int i = 0; i < ARCADE.Size(); i++)
		{
			let a = Spot(TID_ARCADE + i);
			if (!a) continue;
			bool on = ClassThere(ARCADE_CLASS[i]);
			Array<String> l;
			ARCADE[i].Split(l, "|");
			Hold(a, l[0], on ? C_GOLD : C_GREY, 1.0);
			if (l.Size() > 1) Hold(a, on ? l[1] : "NOT LOADED", on ? C_WHITE : C_GREY, 0.7);
		}
	}

	// THE SPECIALS WING: each cabinet lit (and its sign gold) only when its mod is loaded
	void WingStart()
	{
		for (int i = 0; i < NSPEC; i++)
		{
			specOn[i] = ClassThere(SPEC_CLASS[i]);
			specDead[i] = -100;
			let sg = Spot(TID_WING + 10 * i + 1);
			if (!specOn[i]) SetLight(TAG_WING + 1 + i, DIM);
			if (!sg) continue;
			if (specOn[i])
			{
				Array<String> l;
				SPEC_LINES[i].Split(l, "|");
				Hold(sg, SPEC_NAME[i], C_GOLD, 1.1);
				for (int j = 0; j < l.Size(); j++) Hold(sg, l[j], C_WHITE, 0.8);
			}
			else { Hold(sg, SPEC_NAME[i], C_GREY, 1.1); Hold(sg, "NOT LOADED", C_GREY, 0.8); }
		}
	}
	void WingTick(PlayerPawn mo, int stag)
	{
		int now = (stag > TAG_WING && stag <= TAG_WING + NSPEC) ? stag - TAG_WING : 0;
		if (now != inWing)
		{
			// the dark room's lights come back as you leave it, go out as you walk in
			if (inWing == 5 && specOn[4]) SetLight(TAG_WING + 5, LIGHT);
			inWing = now;
			if (now > 0 && specOn[now - 1])
			{
				int i = now - 1;
				if (i == 4) SetLight(TAG_WING + 5, 8);
				if (SPEC_DEMO[i] != "") Ask("ghost.demo", SPEC_DEMO[i]);
				let sg = Spot(TID_WING + 10 * i + 1);
				if (sg) Pop(sg, C_GOLD, 1.0);
				Log(String.Format("specials wing: %s", SPEC_NAME[i]));
			}
		}
		if (inWing <= 0 || !specOn[inWing - 1]) return;
		int i = inWing - 1;
		// its dummy, back 2 s after it went down
		if ((!specDummy[i] || specDummy[i].bDestroyed) && level.maptime - specDead[i] >= 70)
		{
			let sp = Spot(TID_WING + 10 * i + 2);
			if (sp) { specDummy[i] = Actor.Spawn("RSQCT_Dummy", sp.Pos); if (specDummy[i]) specDummy[i].angle = sp.angle; }
		}
		// its turret (ShieldSaw: a fireball to block; SlowMo: a rocket to slow down), shot from the dummy
		if (SPEC_SHOT[i] != "" && specDummy[i] && level.maptime - specShot[i] >= 105)
		{
			specShot[i] = level.maptime;
			let tp = Spot(TID_WING + 10 * i + 3);
			if (tp)
			{
				let m = TurretShot(specDummy[i], tp.pos, mo, SPEC_SHOT[i], i == 5 ? 0.4 : 0.5);
				if (m) ShotAdd(m);
			}
		}
	}

	// THE COLOUR GALLERY: a statue in each cell at that colour. RSQ Monsters' answer for the body: a kit monster (Doom's or
	// Brutal Doom's) is retiered in place; with Colourful Hell's set the cell gets that colour's own class ("set.class").
	// Without RSQ Monsters: the plain monster and the colour's name (NEEDS RSQ MONSTERS at the door).
	void CellsStart()
	{
		let mn = Svc("RSQMN_RosterService");
		for (int i = 0; i < NCELL; i++)
		{
			let sp = Spot(TID_CELL + i);
			if (!sp) continue;
			let a = Statue(CELL_BODY[i], sp.Pos, sp.angle);
			if (!a) continue;
			if (mn && mn.GetInt("set", "", 0, 0, a) == 1)
			{
				String ch = mn.GetString("set.class", CELL_BODY[i], 3, i + 1);
				if (ch != "" && ClassThere(ch)) { a.Destroy(); a = Statue(ch, sp.Pos, sp.angle, true); }
			}
			else if (mn && i > 0) { rtA.Push(a); rtTier.Push(i + 1); rtTries.Push(10); }
			if (!a) continue;
			Pose(a, "Spawn", 0);
			statues[i] = a;
			Hold(a, CELL_NAME[i], CELL_RGB[i], 1.0);
			Hold(a, CELL_LINE[i], C_WHITE, 0.6);
		}
		if (!mn) { let t = Spot(TID_HALL + 19); if (t) Hold(t, "NEEDS RSQ MONSTERS", C_GREY, 0.8); }
	}
	void CellsTick()
	{
		for (int i = 0; i < NCELL; i++)
		{
			let a = statues[i];
			if (!a || a.bDestroyed) continue;
			StatueFlags(a);
			if (a.tics != -1) a.tics = -1;
		}
	}

	// =================================================================================================================
	// THE GHOST HAND AND THE MIRROR: Tactical Rig answers "ghost.demo" / "mirror.show" in ui scope with the network event
	// that plays it (hooks.zs, as How To Play's SHOW ME rows ask it); sent once per ask, by the console player's machine
	override void UiTick()
	{
		if (!active || demoSerial == demoSent) return;
		demoSent = demoSerial;
		let rig = Svc("RSQTR_RigService");
		if (!rig) return;
		String ev = rig.GetStringUI(demoAsk, demoWhat);
		if (ev.Length() > 0) EventHandler.SendNetworkEvent(ev);
	}
}
