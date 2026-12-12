// THE TRAINING ROOM -- RSQ Controls' arcade hall of booths, the map RSQTRAIN (design/TRAINING_CONCEPT.md; phase 1, 2026-12-12).
//
// WHAT IT IS (owner, 12-12 13:34: "Training Room", in RSQ Controls, it may use the whole series; 13:42: "have fun with it
// ... a fun roster of monsters to coach new players"; 13:45: "this is Doom Arcade, not an insult simulator"): one map,
// built by tools/training/gen_training_map.py, a lit corridor of booths. Each booth teaches ONE move: you walk in, its host
// (a monster on a podium, an arcade cabinet's mascot) and Tactical Rig's ghost hand SHOW it, then it is yours; the booth
// knows when you did it, its door opens, Glow In The Dark rolls a green wave out of it, Visual Rewards pops, Score pays, and
// the sign over its door says PASSED with the booth's score and time. The next booth's floor pulses amber. Phase 1 builds
// booths 1-4 of the core path:
//   1 CALIBRATE         Show On My Body stands the mirror up with every place lit; passed on a holster or a draw
//                       (Tactical Rig's own network events), or Measure Height
//   2 SHOOTING GALLERY  Common-colour zombies arrive on beams over the stages, TARGET! over each; the gun in your hand
//                       is left with a few rounds on purpose; passed on 6 kills and one reload
//   3 GUN RACK          two guns on the rack; passed on a holster and a draw
//   4 THE WHEEL         four guns on the wall, their names over them; passed when each was picked from the Wheel
// and leaves the hall going on to booths 5-10 and the side rooms behind closed doors (phase 2).
//
// THE RULES IT KEEPS (the concept's): one booth, one move; show, then do; detect, don't ask (every pass is the real move's
// own signal, never a button of ours); never stuck (god mode for the whole map, a SKIP plate in every booth, a booth whose
// mod is not loaded stands DARK with its door open from the start); every mod still loads alone (every other mod is asked
// by name through RSQCT_Lookup, tools/lookup: only RSQ Controls is needed to play the map from end to end); text only as
// three-to-five-word signs.
//
// WHO SPEAKS (owner 13:45): an arcade cabinet in attract mode, never a drill sergeant. Upbeat, short: GET READY!, SHOOT!,
// RELOAD!, NICE!, BOOTH CLEAR!, READY? when you idle, SKIPPED (neutral) on a skip, TRY AGAIN! on a miss. The hosts show
// off the move, cheer and dance on a pass, and never mock. Their lines are the table below (HOST_* and LINES), one row per
// booth of the whole core path, so phase 2 fills booths 5-10 by adding rooms, not code paths.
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
//   RSQMN_RosterService "retier" (a target to tier 1, Common, at once: RSQ Monsters' own path, RS_ScoreReadout.zs)
//   wr_RigService   (RSQ Wheel) answers nothing we need: a pick is its "wr_grab" / "wr_webpick" network event followed by
//                   the gun in that hand changing
// Brutal Doom is told by class name (BrutalPistol / BDWeaponSpawner, as the series reads it elsewhere): its monsters host
// and its zombies are the targets; Doom's own otherwise.
//
// THE RELOAD SIGNAL (2026-12-12, read from BD22 VR Reloaded 2.0.5's zscript/rsr/vreload.zs and its patched guns, e.g.
// actors/Weapons/Rifle.dec): the hand reload has no network event, and its tokens (RSR_Seated, RSR_Done) are given and
// taken inside one tic's zero-length state chain (RSR_Wait gives RSR_Tick, which seats the magazine and gives RSR_Seated;
// the next line jumps to RSR_Fill, which takes it), so no handler ever sees them between tics; the weapon state names
// (RSR_Fill) are zero-length too. What every reload leaves, by hand or the set's own: the gun's MAGAZINE (of its two
// ammo types the one with the smaller cap: Rifle's RifleAmmo 31 beside Clip2) goes UP in the same tic its RESERVE goes
// DOWN. A pickup only raises the reserve, firing only lowers the magazine, so that pair is a reload and nothing else. As
// the brief says, nothing was added to another mod for it.
//
// NETPLAY: a training room is played alone, but nothing here reads a local-only answer to decide play state: Tactical
// Rig's events and "rig.drawtic" / "rig.holster" are synced play state; the ghost and the mirror are local by design
// (sent from the console player's UiTick).

class RSQCT_Training : EventHandler
{
	const MAPNAME = "RSQTRAIN";
	const NB = 4;                    // booths built (phase 1); the tables below run to 10
	const NT = 10;
	// the map's numbers (tools/training/gen_training_map.py says the same: change one, change the other)
	const TAG_FLOOR = 100;           // + k: every sector of booth k (k 0 the entrance)
	const TAG_SKIP = 200;            // + k: booth k's SKIP plate
	const TAG_DOOR = 300;            // + k: the door after booth k (300 the entrance's)
	const TID_BOARD = 9001;          // the hall's scoreboard, over the entrance's door
	const TID_SIGN = 1;              // 1000k + ...: the booth's sign (over its north door)
	const TID_HOST = 2;              //   the host's podium
	const TID_STAND = 3;             //   where you stand for the drill
	const TID_SKIPSIGN = 4;          //   over the SKIP plate
	const TID_TARGET = 10;           //   the gallery's target spots (+0 .. +5)
	const TID_GUN = 20;              //   gun spots (the rack's two, the wall's four)

	// booth states
	enum EState { ST_WAIT, ST_SHOW, ST_DO, ST_PASSED, ST_SKIPPED, ST_DARK };

	const SHOW_TICS = 70;            // the show: the host's pose, the ghost hand (one move is 70 tics, ghost.zs DEMO_TICS)
	const NAG_TICS = 420;            // 12 s with nothing done: READY?
	const SKIP_TICS = 35;            // standing on the SKIP plate this long
	const FLARE_EVERY = 12;          // GITD's flare lasts 18 tics (handler.zs FLARE_TICS): asked again every 12, a pulse
	const GALLERY_KILLS = 6;
	const GALLERY_UP = 2;            // targets up at once
	const DRY_ROUNDS = 4;            // the gun is left this many rounds as the gallery starts ("runs dry on purpose")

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
		"GET READY!|WATCH!|GRAB AND THROW!|READY?|BOOM!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PIN AND THROW!|READY?|BOOM!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|CHECK YOUR WRIST|READY?|NICE!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|SURVIVE!|READY?|PERFECT!|SKIPPED|TRY AGAIN!",
		"INSERT COIN|WATCH!|CALL THE BOSS|READY?|YOU WIN!|SKIPPED|TRY AGAIN!" };
	enum ELine { L_ENTER, L_SHOW, L_DO, L_IDLE, L_PASS, L_SKIP, L_MISS };
	static const String CHEERS[] = { "NICE!", "GREAT!", "COMBO!", "PERFECT!" };

	bool active;                     // this map is RSQTRAIN
	bool started;
	bool bd;                         // Brutal Doom is loaded
	int godSet;                      // bit per player: god mode was put on here (taken off as the map is left)
	int st[NT + 1], since[NT + 1], score[NT + 1], bsecs[NT + 1];
	int lastDone[NT + 1];            // the tic something in the booth last went right (the idle nag counts from it)
	int skipOn;                      // tics on the current booth's SKIP plate
	int cur;                         // the booth the player is in (0 none / the entrance / the hall's end)
	int total, passed;
	int lastTag;                     // (the debug log: the sector tag the player stands on)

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
	Array<int> targetRetier;         // tics left to keep asking RSQ Monsters for Common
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
	static bool ClassThere(String n) { class<Actor> c = n; return c != null; }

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

	static Actor Spot(int tid)
	{
		let it = level.CreateActorIterator(tid);
		return it.Next();
	}

	void OpenDoor(int k)
	{
		level.ExecuteSpecial(12, null, null, false, TAG_DOOR + k, 32);   // 12 Door_Open: speed 32, stays open
	}

	// the booth the player stands in: 0 the entrance (or the hall's end, -1), k a booth
	int BoothAt(Actor mo)
	{
		if (!mo || !mo.CurSector) return 0;
		int tag = mo.CurSector.GetTag(0);     // the generator gives every sector one tag
		if (tag > TAG_FLOOR && tag <= TAG_FLOOR + NB) return tag - TAG_FLOOR;
		if (tag > TAG_SKIP && tag <= TAG_SKIP + NB) return tag - TAG_SKIP;
		return 0;
	}

	// what booth k needs (the rule "a booth whose mod is missing is dark, its door open")
	bool Available(int k, PlayerPawn mo)
	{
		if (k == 1 || k == 3) return Svc("RSQTR_RigService") != null;
		if (k == 2) return ReloadGun(mo) != null;
		if (k == 4) return Svc("wr_RigService") != null;
		return false;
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
		// the hall's light, the entrance door, the dark booths: their doors open from the start, their floors dim
		for (int k = 1; k <= NB; k++)
		{
			since[k] = level.maptime;
			if (Available(k, mo)) { st[k] = ST_WAIT; continue; }
			st[k] = ST_DARK;
			Array<int> secs;
			Sectors(TAG_FLOOR + k, secs);
			for (int i = 0; i < secs.Size(); i++) level.Sectors[secs[i]].SetLightLevel(72);
			OpenDoor(k);
			SetSign(k, NAMES[k - 1] .. "|NOT LOADED", C_GREY);
			Log(String.Format("booth %d %s: dark, door open", k, NAMES[k - 1]));
		}
		for (int k = 1; k <= NB; k++)
		{
			if (st[k] != ST_DARK) SetSign(k, String.Format("%d %s", k, NAMES[k - 1]), C_GOLD);
			SpawnHost(k);
			let sk = Spot(1000 * k + TID_SKIPSIGN);
			if (sk) Hold(sk, "SKIP", C_CYAN, 0.8);
		}
		let s5 = Spot(5005); if (s5) Hold(s5, "COMING SOON", C_GREY, 1.0);
		let s6 = Spot(5401); if (s6) Hold(s6, "SPECIALS WING", C_GREY, 1.0);
		let s7 = Spot(5402); if (s7) Hold(s7, "COLOUR GALLERY", C_GREY, 1.0);
		OpenDoor(0);
		Board();
		Log(String.Format("start: brutal doom %d, VR words %d, GITD %d, rig %d, wheel %d, score %d, monsters %d", bd,
			Svc("RSQVR_Service") != null, Svc("RSQGD_Service") != null, Svc("RSQTR_RigService") != null,
			Svc("wr_RigService") != null, Svc("RS_ScoreService") != null, Svc("RSQMN_RosterService") != null));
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

	// the hall's scoreboard: the total and the booths passed (the per-booth high scores are phase 2's: they need a store
	// that outlives the map, a CVar like Score's)
	void Board()
	{
		let a = Spot(TID_BOARD);
		if (!a) return;
		int open = 0;
		for (int k = 1; k <= NB; k++) if (st[k] != ST_DARK) open++;
		String now = String.Format("TRAINING ROOM|SCORE %d|BOOTHS %d OF %d", total, passed, open);
		SwapLines(a, boardLines, now, C_GOLD);
		boardLines = now;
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
		class<Actor> c = cn;
		if (!c) return;
		let h = Actor.Spawn(c, spot.Pos, bd ? NO_REPLACE : ALLOW_REPLACE);
		if (!h) return;
		h.ClearCounters();
		h.angle = spot.angle;
		h.bDORMANT = true;
		h.bSHOOTABLE = false;
		h.bNONSHOOTABLE = true;
		h.bSOLID = false;
		h.bNEVERTARGET = true;
		h.bNOTAUTOAIMED = true;
		h.bFRIENDLY = true;      // nobody's enemy (other monsters leave it alone too)
		h.A_ChangeLinkFlags(1, 0);
		h.target = null;
		Pose(h, "See", 0);
		host[k] = h;
		if (st[k] == ST_DARK) h.A_SetRenderStyle(0.35, STYLE_Translucent);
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
		h.bDORMANT = true; h.bSHOOTABLE = false; h.bNONSHOOTABLE = true; h.bSOLID = false; h.bNEVERTARGET = true;
		h.bFRIENDLY = true;
		h.target = null;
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
		ReloadWatch(mo);
		GunWatch(mo);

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
		int at = BoothAt(mo);
		int stag = mo.CurSector ? mo.CurSector.GetTag(0) : 0;
		if (stag != lastTag) { lastTag = stag; Log(String.Format("player on sector tag %d at %.0f %.0f", stag, mo.pos.x, mo.pos.y)); }
		if (at != cur)
		{
			cur = at;
			if (at > 0 && st[at] == ST_WAIT) Enter(at, mo);
		}
		if (cur > 0) BoothTick(cur, mo);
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
	}

	void BoothTick(int k, PlayerPawn mo)
	{
		if (st[k] == ST_SHOW && level.maptime - since[k] >= SHOW_TICS) BeginDo(k, mo);
		if (st[k] != ST_SHOW && st[k] != ST_DO) return;
		// SKIP: on the plate for a second
		int tag = mo.CurSector ? mo.CurSector.GetTag(0) : 0;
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
		let gd = Svc("RSQGD_Service");
		if (gd && sign) gd.GetInt("event.wave", "", C_GREEN, 0, sign);
		if (sign) Pop(sign, C_GOLD, 2.0);
		let sc = Svc("RS_ScoreService");
		if (sc) sc.GetInt("award", "Training", score[k], 0, mo);
		SetSign(k, String.Format("%s|PASSED|%d  %dS", NAMES[k - 1], score[k], bsecs[k]), C_GREEN);
		Say(k, L_PASS);
		hostDance[k] = 70;
		EndBooth(k);
		Board();
		Log(String.Format("PASSED booth %d %s score %d time %d s (holsters %d draws %d calib %d kills %d reloads %d picks %d)",
			k, NAMES[k - 1], score[k], bsecs[k], holsters, draws, calibs, kills, reloads, pickedGuns.Size()));
	}

	void Skip(int k)
	{
		st[k] = ST_SKIPPED;
		OpenDoor(k);
		SetSign(k, NAMES[k - 1] .. "|SKIPPED", C_GREY);
		Say(k, L_SKIP);
		EndBooth(k);
		Board();
		Log(String.Format("SKIPPED booth %d %s", k, NAMES[k - 1]));
	}

	// what the booth put in the room goes (a target still up, the wall's display guns)
	void EndBooth(int k)
	{
		for (int i = 0; i < targets.Size(); i++) if (targets[i] && targets[i].health > 0) targets[i].Destroy();
		targets.Clear(); targetWake.Clear(); targetRetier.Clear();
		for (int i = 0; i < shownGuns.Size(); i++) if (shownGuns[i] && !shownGuns[i].bDestroyed && k == 4) shownGuns[i].Destroy();
		shownGuns.Clear();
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
			if (!t || t.bDestroyed) { targets.Delete(i); targetWake.Delete(i); targetRetier.Delete(i); continue; }
			if (t.health <= 0) continue;
			up++;
			if (t.bDORMANT && level.maptime >= targetWake[i]) { t.bDORMANT = false; Hold(t, "TARGET!", C_RED, 1.0); }
			if (targetRetier[i] > 0)
			{
				let mn = Svc("RSQMN_RosterService");
				if (!mn || mn.GetInt("retier", "", 1, 1.0, t) == 1 || --targetRetier[i] == 0) targetRetier[i] = 0;
			}
		}
		if (up < GALLERY_UP && kills + up < GALLERY_KILLS && level.maptime % 10 == 0) SpawnTarget(mo);
		if (reloads == 0 && kills >= 1 && level.maptime % 140 == 0) SayText(2, "RELOAD!");
	}

	void SpawnTarget(PlayerPawn mo)
	{
		let spot = Spot(2000 + TID_TARGET + spotNext % 6);
		spotNext++;
		if (!spot) return;
		String cn = bd && ClassThere("RifleZombie") ? "RifleZombie" : "ZombieMan";
		class<Actor> c = cn;
		let t = Actor.Spawn(c, spot.Pos, bd ? NO_REPLACE : ALLOW_REPLACE);
		if (!t) return;
		t.angle = t.AngleTo(mo);
		t.bDORMANT = true;
		spawned++;
		int wake = level.maptime + 1;
		let vr = Svc("RSQVR_Service");
		if (vr)
		{
			int tics = vr.GetInt("beam", "v1", C_RED, 0, t);
			if (tics > 0) wake = level.maptime + tics;
		}
		targets.Push(t); targetWake.Push(wake); targetRetier.Push(10);
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		int i = targets.Find(e.Thing);
		if (i == targets.Size() || cur != 2 || st[2] != ST_DO) return;
		kills++;
		lastDone[2] = level.maptime;
		Pop(e.Thing, C_GOLD, 1.0);
		Cheer(2, kills >= GALLERY_KILLS ? "PERFECT!" : CHEERS[(kills - 1) % 3]);
		Log(String.Format("gallery kill %d", kills));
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
