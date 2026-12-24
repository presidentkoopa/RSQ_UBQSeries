// RSQ_SlowMo -- THE CLOCK. The world slows; you do not.
//
// RS_SlowMo (the owner's engine build) asks the engine for a world time scale.
// Stock QuestZDoom 17.3 has no such call, so this mod keeps the clock itself:
// every actor near a player is TIME-DILATED, not frozen. Freezing the world on
// most tics is easy, but at quarter speed the world would update nine times a
// second, and that stutters in a headset. So every slowed thing still moves every
// tic, by the slowed amount:
//
//   motion     its velocity is scaled by the factor, and its gravity by the factor
//              squared, which is exactly a slowed trajectory (a fall slows too);
//              a missile's Speed is scaled so homing and re-aiming stay slowed;
//              sliding on the ground loses speed at the slowed rate (friction^f).
//   time       every state it enters lasts 1/f as long, with the fractions carried,
//              so a monster steps, fires and dies at the slowed rate; a change of
//              factor mid-state rescales what is left of that state.
//   sound      what it is playing drops in pitch with it (rsm_sound_follow, yours).
//
// A monster's walking is a step of Speed per A_Chase, and A_Chase runs once per
// state: stretching the states slows the walking. Its Speed is NOT also scaled,
// or it would walk at f squared.
//
// THE VR RULE: nothing tracked is slowed. Players, what they carry, and the
// series' own hand-held effects (classes named RSQ*, UBQS*, SSQ*: the grab, the rig's
// props, the shield, the saber) stay on real time. Your own rockets slow (rsqsm_slow_own).
// The series' WORLD effects (its blasts, sparks and fires, left in the level) are not
// tracked: they slow with the world like Brutal Doom's (2026-11-16, SeriesRule below).
// An effect that keeps its own clock in script asks RSQSM_Service "scale" and slows itself.
//
// THE SAME DOORS AS RS_SlowMo, so callers do not change:
//   netevent rsm_toggle | rsm_on | rsm_off
//   netevent rsm_pulse <hold ms> <depth %>   (deeper wins, longer wins, eased by
//                                             this mod's own ramps)
//   netevent rsm_state                       (prints the clock)
// and the same host settings: rsm_depth, rsm_ramp_in, rsm_ramp_out, rsm_yield.
// AND A NAMED DOOR for other mods (2026-11-02, README "For other mods"):
//   netevent rsqsm_start:<who> <hold ms> <speed %> <flags>   0 ms = 4 s, 0 % = the World Speed slider,
//                                                            flags 1 = automatic (cooldown, its option)
//   RSQSM_Service GetInt("start" | "start.auto", who, ms, speed 0..1) from synced play code.
//
// AUTOMATIC AND DELIBERATE (owner 2026-11-02: "it's firing all the fuckin time"). Every way in is a
// TRIGGER with a name (Trigger below). A deliberate one -- the key, the wrist cross, the burst, the Wheel,
// Melee's shove, the cigarette, a Saber parry or Force Speed, a ShieldSaw block,
// Grenade's Skeet Window -- is never refused for time. An automatic one -- Close-Call, Reload Slowdown, Score,
// Gun Bonsai VR, other mods, the miniboss window, Heavy Hit, the blasts and the barrels -- waits out rsqsm_auto_cooldown seconds after the last automatic pulse ENDED.
// EVERY ONE HAS ITS OWN ON/OFF SWITCH (owner 2026-11-02: "everything has an on off switch"): CatOn below,
// the Triggers page in MENUDEF. A switch only stops a START; turning slow motion off is never refused.
// rsqsm_debug 1 logs each one: its name, the tic and what happened.
//
// STANDING DOWN. Two slow-motion systems compound and cannot see each other (the
// lesson RS_SlowMo paid for). If Xortts' BTX is loaded (by class name, reached
// by string), or RS_SlowMo itself on an engine that has a world clock, this mod
// does nothing and says so, unless rsm_yield is 0.
//
// NETPLAY: the events arrive on every machine on the same tic and everything here
// is computed from synced state; only the sound pitch and the gesture read the
// local player, and the gesture only sends an event.

class RSQSM_Clock : EventHandler
{
	// ---- the clock (synced: in the save, the same on every machine) ----------
	double scale;            // the eased factor, 1 = full speed
	double target;
	bool   on;               // the held toggle
	int    pulseUntil;       // maptime the pulse holds until, 0 none
	double pulseDepth;
	String pulseSrc;         // the trigger that asked for the pulse running now (the last one let in)
	bool   pulseAuto;        // ... and whether it was automatic
	int    autoReady;        // maptime the next automatic trigger may start slow motion
	double adr;              // the adrenaline meter, 0..100
	// SLOW MOTION LENGTH (owner 11-05: yes to a "Slow Motion Length" slider): with Adrenaline off, his held slow motion (the
	// key, the wrist cross, the Wheel) lets go by itself after rsqsm_length real seconds; pressing
	// again still ends it early. With Adrenaline on the meter decides, as before. The shootdodge keeps its own end (landing).
	int    heldUntil;        // maptime the held slow motion lets go (Adrenaline off), 0 none
	int    heldWho;          // the player who held it on (his cue when it lets go)
	// ---- THE COUNTDOWN (owner 2026-11-03 19:06; 11-05 03:55 "use our new slowdown timer bar for all slowmo, when player
	// triggers it, it starts full, and drains for however long the player has set it to"; countdown.zs draws it) --------
	// Shown for EVERY slow motion: set when any trigger is let in (Trigger: every pulse, the burst, the named door), when he
	// holds it on (Aim: the key, the wrist cross, the Wheel) and when a shootdodge leaps (Dodges);
	// cleared when the world is at full speed again.
	bool   cdOn;             // a slow is running (or easing back out)
	double cdLeft;           // tics of REAL time (level.maptime is never slowed) until the world is at full speed
	double cdTotal;          // what a full bar holds: cdLeft when it last started or refilled
	double cdEndAt;          // the hold's projected real end (maptime) last tic (a later one is a refill)
	int    cdStartTic;       // maptime the bar appeared (also seeds Random colour)
	int    cdRefillTic;      // maptime of the last refill (the glint)
	int    cdEndTic;         // maptime it reached zero (the fade)
	// THE TWO BARS (owner 2026-11-06, approved layout: stored slow-mo LEFT, the automatic countdown RIGHT): the countdown bar
	// shows only while the game slowed time by itself (an automatic trigger, Trigger isAuto); his own slow motion (the key,
	// the wrist cross, the Wheel, a dodge, his own deliberate pulses) leaves it hidden (with Adrenaline on; with it off, the countdown bar shows for every slow motion: countdown.zs ShowsFor). cdAuto: the slow running now (or
	// easing out) was let in by an automatic trigger; cdAutoTic: maptime that became so (the bar's fade in).
	bool   cdAuto;
	int    cdAutoTic;
	// THE CAUSE LINE (owner 2026-11-06): what let in the slow running now, in a few words, drawn under the countdown bar while
	// it shows (countdown.zs): set by every trigger let in (Trigger: CauseWord, or the words a trigger passes, Heavy Hit's)
	String cdCause;
	bool   rival;            // decided once per map
	RSQSM_Smooth smooth;     // the walkers' step-spreader (smooth.zs), made on first use

	// ---- you, slowed (owner 2026-11-03: Xortts' Bullet Time X's model; SlowMe / Dodges below) -------
	int    dodgeTic[MAXPLAYERS];   // maptime a shootdodge began, 0 none
	double meK[MAXPLAYERS];        // the factor on this player's own movement now (1 = full speed)
	double meGrav[MAXPLAYERS];     // his gravity before it was slowed
	double meVx[MAXPLAYERS], meVy[MAXPLAYERS];   // his velocity as SlowMe left it (the momentum mode's thrust estimate)
	private transient bool dodgePend[MAXPLAYERS];   // a Shootdodge key this tic (netevent rsqsm_dodge)

	// ---- the slowed actors (parallel arrays) -----------------------------------
	Array<Actor>  act;
	Array<double> fac;       // the factor applied to it now
	Array<double> baseGrav, baseSpeed, carry;
	Array<State>  lastState;
	Array<int>    lastTics;
	Array<double> lvx, lvy, lvz;   // its velocity as this handler left it last tic
	// RESTING THINGS NAP (performance 2026-12-14, owner: "slowmo seems to be a big performance hit when turned on"). An entry
	// whose per-tic work changes nothing -- not a missile, not a live monster, still, on the floor, in a frame that is not
	// counting (tics -1: a landed gib, a casing, a corpse; or held: a thing RSQ Optimization parked), its sound done, at its
	// factor while the clock holds steady -- naps: it keeps its slowed gravity, factor and stretched tics exactly as the
	// full path left them, but Process no longer visits it. A slow round-robin (Sweep, every napper looked at within
	// NAP_EVERY tics) wakes one that moved, changed state or count, or left the floor; damage, death and revival wake it at
	// once; any change of the clock (a ramp, the end) wakes them all, so the way out restores every one as before.
	// An entry dropped from the list leaves a hole (act[i] = null) until Compact, so the index lists stay valid.
	Array<int>    nap;      // 1 napping, 0 awake (parallel to act)
	private transient Array<int> wk, zz;   // indexes of the awake and the napping entries (rebuilt from nap after a load)
	// OUT OF SIGHT, THINGS STEP (2026-12-22; design/codereads/SlowMo.md step 1; owner 12-22 18:55: yes). Slow time is made by
	// visiting every slowed thing every tic and handing it less speed, less gravity and longer frames. That is right for
	// what he looks at. A thing NO player can see (behind him, or behind a wall) is now given back its own full speed,
	// gravity and frame lengths, exactly as Drop gives them back, and sits tics out instead: the engine's own counter
	// (Actor.freezetics: AActor::Tick leaves at once while it is above 0, p_mobj.cpp:3948) is set to 1 on every tic but one
	// in 1/scale, so at a fifth of the speed it acts one tic in five. On average the same speed, the same fall and the same
	// frame lengths; its steps are the ones it takes at full speed. The counter is never set above 1, so nothing can be
	// left frozen: when this handler stops looking at a thing, for any reason, its next tic is an ordinary one.
	// WHO MAY STEP (StepMay): never a missile or a charging thing (dodging them is the point; they always glide), never a
	// living monster that is not at its full health (RSQ Visual Rewards draws a hit-stop on a hurt monster's bar from this
	// same counter, and gives such a bar its whole update; nothing is asked of that mod), never a class seen to move in a
	// tic it was told to sit out (it has tic code of its own: noStep). Only while the clock holds steady.
	// WHO SEES (StepJudge): within STEP_NEAR units he always does; else it must lie inside 75 degrees of where he looks (the
	// pawn's angle follows the headset on QuestZDoom) AND his line of sight to it must be open. A stepper is asked every
	// tic for the angle (turn your head and it glides that tic) and, inside the angle, for the line on the tics it acts
	// and every 4th tic. At most STEP_JUDGE gliding things a tic are asked whether they may step; the rest glide on until
	// their turn. Sounds keep their slowed pitch (Repitch, every 4th tic, as before).
	// nap[i]: 2 a stepper that acted last tic, 3 one that sat (both saved, as 1 is for a napper); -1 for the rest of the
	// tic it came back in (it is not judged twice). Its factor is 1.0 while it steps; lvx, lvy hold where it sat.
	private transient Array<int> sp;       // indexes of the stepping entries (rebuilt from nap after a load)
	private transient int stepJudged;      // gliding things asked this tic
	private transient Array<Name> noStep;  // classes that moved while told to sit
	private transient double npC[MAXPLAYERS], npS[MAXPLAYERS];   // cos and sin of each player's angle (NearSnap's order)
	private transient PlayerPawn npMo[MAXPLAYERS];
	const STEP_CONE = 0.2588;              // cos 75 degrees
	const STEP_NEAR = 192.0;
	const STEP_JUDGE = 16;
	private transient bool idxOk;
	private transient int  zzAt, holes;
	private transient bool looked;         // the first look of this slow motion has run (Gather)
	// LOOK ONLY NEAR HIM, WITHOUT THE WALK (owner's answer 2026-12-23 00:44 EST: "Do the cheaper way"). The walk over every
	// thing in the level every 17 tics is gone. What it found were things not on the list that had come into the bubble.
	// Those things are now KNOWN: farQ holds every living thing this slow motion has seen and not listed (out of the
	// bubble at the first look, turned away at birth, or dropped from the list while alive). A seventeenth of farQ is
	// looked at each tic (FarSlice), so each is still asked "are you in the bubble now" once every 17 tics, as before,
	// but no tic carries the whole walk. Shots, gore and effects are on it like everything else (a search of the map's
	// blocks would never see them). The one full walk left is the first look when a slow motion begins.
	// OVER THE LIMIT (MAXSCAN things listed) the far ones wait: within FAR_TIGHT of the limit only a thing inside half
	// the bubble's reach is taken on.
	private transient Array<Actor> farQ;
	private transient int farAt;
	const FAR_TIGHT = 200;
	const NAP_EVERY = 8;

	// ---- local (this machine) ---------------------------------------------------
	private transient int gestT, gestCool;
	private transient bool gestArmed;
	private transient int  pitchTick;
	private transient bool reloadPrimed;

	// The settings the per-actor loop reads, read once a tic (Refresh), not per actor.
	private transient int    cvTic;
	private transient double cvRadius2, cvRoundBase, cvDepth;
	private transient bool   cvSlowOwn;

	const MAXSCAN = 4000;
	// SOUND PITCH, ASKED HALF AS OFTEN (owner's answer, 2026-12-23 00:45 EST: "Ask half as often"): each slowed thing is asked
	// whether it plays a sound every 8th tic, not every 4th. A sound begun between may play at its own pitch for up to
	// 8 tics (about a quarter second) before it is bent. 7 here is "every 8th"; 3 was "every 4th".
	const PITCH_MASK = 7;

	static RSQSM_Clock Get() { return RSQSM_Clock(RSQSM_CvKeep.Handler("RSQSM_Clock")); }

	// ---- settings ----------------------------------------------------------------
	static double Cv(Name n, double d)
	{
		let c = RSQSM_CvKeep.Get(n);
		return c ? c.GetFloat() : d;
	}
	static double CvP(Name n, PlayerInfo p, double d)
	{
		let c = p ? RSQSM_CvKeep.Get(n, p) : null;
		return c ? c.GetFloat() : d;
	}
	static double CvLocal(Name n, double d)
	{
		if (!playeringame[consoleplayer]) return d;
		return CvP(n, players[consoleplayer], d);
	}
	// DEEPER (Gun Bonsai VR, GBOVR_TREES.md 4.9; owner 11-03: the base is today's): at level 0 the World Speed row, as
	// without the patch; learned, 0.2, 0.15, 0.1 at the default World Speed (0.25; the best among the players). The row
	// still sets the depth (owner 11-04 "Row can still turn it off": Deeper has no row of its own, so World Speed scales
	// it -- the node deepens what the row sets by x0.8, 0.6, 0.4, and a shallower row gives a shallower slow motion).
	// curDepth keeps it for the drawing.
	double Depth()
	{
		double d = clamp(rsm_depth, 0.05, 0.95);
		if (gbOn) { int l = GbMax('Deeper'); if (l >= 1) { static const double DEEP_K[] = { 0.8, 0.6, 0.4 }; double k = DEEP_K[clamp(l, 1, 3) - 1]; return clamp(d * k, 0.05, 0.95); } }
		return d;
	}
	double curDepth;

	// ---- THE GUN BONSAI VR PATCH'S LEVELS (GBOVR_TREES.md 4.9), asked by name once a second ----------------------------
	// Without the patch Gb is -1 and every row is as it was. With it: LONGER, DEEPER, CHEAPER shape your slow motion (the key
	// and the rest work from the start, owner 11-03); LEAN DODGE is the unlock of the lean (2: a lean dodges a claw too);
	// MATRIX is the full look.
	transient int gbTic;
	transient bool gbOn;
	transient int gbLonger[MAXPLAYERS], gbDeeper[MAXPLAYERS], gbCheaper[MAXPLAYERS], gbLean[MAXPLAYERS], gbMatrix[MAXPLAYERS];
	void GbRefresh()
	{
		if (gbTic > 0 && level.maptime < gbTic && level.maptime >= gbTic - 35) return;
		gbTic = level.maptime + 35;
		let svc = RSQSM_Lookup.Find("RSQ_MeleeUpgradeService").Next();
		if (svc && svc.GetInt("loaded") != 1) svc = null;   // its Unlock RSQ Features off (owner 2026-11-22): as without it
		gbOn = svc != null;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			gbLonger[n] = 0; gbDeeper[n] = 0; gbCheaper[n] = 0; gbLean[n] = 0; gbMatrix[n] = 0;
			if (!svc || !playeringame[n] || !players[n].mo) continue;
			let pmo = players[n].mo;
			gbLonger[n]  = max(0, svc.GetInt("plevel", "Longer", 0, 0, pmo));
			gbDeeper[n]  = max(0, svc.GetInt("plevel", "Deeper", 0, 0, pmo));
			gbCheaper[n] = max(0, svc.GetInt("plevel", "Cheaper", 0, 0, pmo));
			gbLean[n]    = max(0, svc.GetInt("plevel", "LeanDodge", 0, 0, pmo));
			gbMatrix[n]  = max(0, svc.GetInt("plevel", "Matrix", 0, 0, pmo));
			if (!pmo.FindInventory("RSQSM_ClawDodge")) pmo.GiveInventoryType("RSQSM_ClawDodge");
		}
	}
	// a player's level of a node (-1 without the patch); who < 0: the best among the players
	clearscope int Gb(int who, Name what)
	{
		if (!gbOn) return -1;
		if (who < 0 || who >= MAXPLAYERS) return GbMax(what);
		switch (what)
		{
		case 'Longer':     return gbLonger[who];
		case 'Deeper':     return gbDeeper[who];
		case 'Cheaper':    return gbCheaper[who];
		case 'LeanDodge':  return gbLean[who];
		case 'Matrix':     return gbMatrix[who];
		}
		return -1;
	}
	clearscope int GbMax(Name what)
	{
		if (!gbOn) return -1;
		int m = 0;
		for (int n = 0; n < MAXPLAYERS; n++) if (playeringame[n]) m = max(m, Gb(n, what));
		return m;
	}
	// (SLOW MOTION was the unlock of your own triggers under the patch, 11-02; DROPPED 11-03: the key, the wrist cross, the
	// burst work from the start; the levels only lengthen and deepen it. Its check was removed
	// 11-09.)
	// LONGER: the burst 4 -> 5, 6, 8 s; a full meter lasts 25% longer a level. CHEAPER: the meter spent 20% slower a level.
	int BurstMs(int who) { static const int B[] = { 4000, 5000, 6000, 8000 }; int l = Gb(who, 'Longer'); return l < 0 ? BURST_MS : B[clamp(l, 0, 3)]; }
	double AdrSecs() { int l = GbMax('Longer'); return max(1.0, rsqsm_adr_secs) * (1.0 + 0.25 * max(l, 0)); }
	double CostK() { int l = GbMax('Cheaper'); return 1.0 - 0.2 * clamp(l, 0, 3); }
	// LEAN DODGE (every machine reads it): the Lean Out of Bullets row always (off is off, with or without the patch;
	// 0.99a bug 1), and under the patch its Lean Dodge node must be learned as well (the upgrade gates turning it on)
	static bool LeanOn(int n)
	{
		if ((rsqsm_lean ? 1.0 : 0.0) == 0) return false;
		let c = Get();
		int g = c ? c.Gb(n, 'LeanDodge') : -1;
		return g < 0 || g >= 1;
	}
	// MATRIX: the colour drain at full (0.85 at least) while slowed, while its row is on (owner 11-04 "Row can still turn it
	// off"); learning Matrix switches the Colour Drain and Shot Trails rows on once (GBOVR's RowsOnLearn); the trails
	// themselves are drawn the same either way (round.zs)
	static clearscope bool MatrixOn()
	{
		let c = RSQSM_Clock(RSQSM_CvKeep.Handler("RSQSM_Clock"));
		return c && c.GbMax('Matrix') >= 1;
	}
	// Slow Motion Length, real seconds (1..30)
	double HeldSecs() { return clamp(rsqsm_length, 1.0, 30.0); }
	double RampIn()  { return max(0.0, rsm_ramp_in); }
	double RampOut() { return max(0.0, rsm_ramp_out); }

	// Slow motion is doing something this tic (the ramps count).
	bool Active() { return scale < 0.9999 || target < 0.9999; }

	// ---- the rival check -----------------------------------------------------------
	static bool RivalLoaded()
	{
		static const String rivals[] = { "BtActorInfo", "BtTimeFreeze", "BtItemData", "PostTickDummyController", "RSM_Handler" };
		for (int i = 0; i < rivals.Size(); i++)
			if (Object.FindClass(rivals[i]) != null) return true;
		return false;
	}
	bool StoodDown() { return rival && (rsm_yield ? 1.0 : 0.0) != 0; }

	// OnRegister also runs when a save is loaded, AFTER the synced fields are read back
	// (p_saveg.cpp), so it touches only this machine's transient state; the synced
	// defaults are set in WorldLoaded for a new level.
	// EIGHT HANDLERS INTO THREE (work order item 6; codereads/SlowMo.md step 7). The engine called four of this mod's
	// map handlers one after another for every tic (the clock, the body, DOWN, the arrows), two for every birth (the
	// clock, the body), two for every hurt and every death (the clock, DOWN), and so on. They stand side by side in
	// MAPINFO with the same order number, no other mod's handler between them, so the CLOCK is the one the engine calls
	// for the world's events now and it calls the others itself in the engine's order (a map's end runs backward: the
	// arrows, DOWN, then the clock, as the engine did). The classes keep their names (other mods find them by name).
	// What the engine still calls itself: this clock, the shots' one hook (a hitscan fired), and the three that draw
	// (the body's, DOWN's and the arrows' own picture each frame, with the two session handlers).
	private transient RSQSM_Body smBody;
	private transient RSQSM_Down smDown;
	private transient RSQSM_Arrows smArr;
	private transient bool smGot;
	private void SmGet()
	{
		if (smGot) return;
		smGot = true;
		smBody = RSQSM_Body(EventHandler.Find("RSQSM_Body"));
		smDown = RSQSM_Down(EventHandler.Find("RSQSM_Down"));
		smArr = RSQSM_Arrows(EventHandler.Find("RSQSM_Arrows"));
	}
	override void WorldLoaded(WorldEvent e)
	{
		SmGet();
		SmLoadedOwn(e);
		if (smDown) smDown.SmLoaded(e);
		if (smArr) smArr.SmLoaded(e);
	}
	override void WorldUnloaded(WorldEvent e)
	{
		SmGet();
		if (smArr) smArr.SmUnloaded(e);
		if (smDown) smDown.SmUnloaded(e);
		SmUnloadedOwn(e);
	}
	override void WorldTick()
	{
		SmGet();
		SmTickOwn();
		if (smBody) smBody.SmTick();
		if (smDown) smDown.SmTick();
		if (smArr) smArr.SmTick();
	}
	override void WorldThingSpawned(WorldEvent e)
	{
		SmGet();
		SmSpawnedOwn(e);
		if (smBody) smBody.SmSpawned(e);
	}
	override void WorldThingDamaged(WorldEvent e)
	{
		SmGet();
		SmDamagedOwn(e);
		if (smDown) smDown.SmDamaged(e);
	}
	override void WorldThingDied(WorldEvent e)
	{
		SmGet();
		SmDiedOwn(e);
		if (smDown) smDown.SmDied(e);
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		SmGet();
		SmNetOwn(e);
		if (smBody) smBody.SmNet(e);
	}

	override void OnRegister()
	{
		gestArmed = true;
		reloadPrimed = false;
		cvTic = -1;
	}

	private void SmLoadedOwn(WorldEvent e)
	{
		rival = RivalLoaded();
		if (e.IsSaveGame) return;
		// A level never starts slowed (and nothing carries over: the arrays are empty).
		on = false; target = 1; scale = 1; pulseUntil = 0; pulseDepth = 1; pulseSrc = ""; pulseAuto = false; autoReady = 0;
		heldUntil = 0; heldWho = -1;
		cdOn = false; cdLeft = 0; cdTotal = 0; cdEndAt = 0; cdStartTic = 0; cdRefillTic = 0; cdEndTic = 0;
		cdAuto = false; cdAutoTic = 0; cdCause = ""; hhLast = 0;
		rsWho = -1; for (int i = 0; i < MAXPLAYERS * 2; i++) { rlActive[i] = false; rlW[i] = null; }
		ClearAll();
		for (int i = 0; i < MAXPLAYERS; i++) { dodgeTic[i] = 0; meK[i] = 1; meGrav[i] = 0; meVx[i] = 0; meVy[i] = 0; freeUntil[i] = 0; g2FreeUntil[i] = 0; smokeUntil[i] = 0; smokeResume[i] = 0; }
		// THE SMOKE GOES ON (owner 11-11): what was left of a smoke's slow motion when the last level ended (WorldUnloaded),
		// started again on this one's first tic (SmokeKeep), at the same depth and Move at Full Speed rule. Read here, before
		// Brutal Doom clears the inventory as a level starts.
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let t = RSQSM_AdrToken(players[i].mo.FindInventory("RSQSM_AdrToken"));
			if (!t || t.smokeLeft <= 0) continue;
			smokeResume[i] = t.smokeLeft; smokeDepth[i] = t.smokeDepth; smokeMove[i] = t.smokeMove;
			t.smokeLeft = 0;
			Log("smoke", String.Format("player %d carries %d tics of the smoke's slow motion into this level", i, smokeResume[i]));
		}
		// An EventHandler is rebuilt on every map, so the meter is carried on the player.
		adr = 0;
		if ((rsqsm_adr_keep ? 1.0 : 0.0) != 0)
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i] || !players[i].mo) continue;
				let t = RSQSM_AdrToken(players[i].mo.FindInventory("RSQSM_AdrToken"));
				if (t) { adr = t.meter; break; }
			}
		if (rival)
		{
			if (StoodDown())
				Console.Printf("\c[Red]RSQ_SlowMo: another slow-motion mod is loaded (Xortts' BTX or RS_SlowMo).\n"
					.."\c[Grey]  Two slow-motion systems compound and cannot see each other. RSQ_SlowMo has STOOD DOWN.\n"
					.."  Set rsm_yield 0 to run anyway, or unload one.");
			else
				Console.Printf("\c[Orange]RSQ_SlowMo: another slow-motion mod is loaded and rsm_yield is 0: running anyway. THE TWO WILL COMPOUND.");
		}
	}

	// Leaving the level: every slowed thing is put back (a hub keeps them), and the
	// meter goes with the players to the next one.
	private void SmUnloadedOwn(WorldEvent e)
	{
		for (int i = act.Size() - 1; i >= 0; i--) Drop(i);
		ClearAll();
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let pmo = players[i].mo;
			MeRestore(i);
			let t = RSQSM_AdrToken(pmo.FindInventory("RSQSM_AdrToken"));
			if (!t) t = RSQSM_AdrToken(pmo.GiveInventoryType("RSQSM_AdrToken"));
			if (t) t.meter = adr;
			// the smoke's slow motion still running goes with him (owner 11-11: nothing but death and DOWN ends it)
			if (t)
			{
				t.smokeLeft = smokeUntil[i] > level.maptime ? smokeUntil[i] - level.maptime : 0;
				t.smokeDepth = smokeDepth[i]; t.smokeMove = smokeMove[i];
				if (t.smokeLeft > 0) Log("smoke", String.Format("level ends: player %d's smoke slow motion has %d tics left, carried to the next level", i, t.smokeLeft));
			}
		}
	}

	private void ClearAll()
	{
		act.Clear(); fac.Clear(); baseGrav.Clear(); baseSpeed.Clear(); carry.Clear();
		lastState.Clear(); lastTics.Clear(); lvx.Clear(); lvy.Clear(); lvz.Clear();
		nap.Clear(); wk.Clear(); zz.Clear(); sp.Clear(); idxOk = true; zzAt = 0; holes = 0; looked = false;
		farQ.Clear(); farAt = 0;
	}

	// ---- the doors ---------------------------------------------------------------------
	// THE PULSES THIS TIC FROM rsm_pulse, held until WorldTick (the same tic: every network event of a tic
	// runs before the level ticks) so their sender can be told apart -- RS_SlowMo's door carries no name.
	// Transient: nothing is pending across a save.
	private transient Array<int> pendMs, pendDepth, pendWho;
	private transient int pendTic;
	private transient int fearTic[MAXPLAYERS];
	private transient int smokeTic[MAXPLAYERS];
	private transient int skeetTic[MAXPLAYERS];       // RSQ Grenade's Skeet Window marked its pulse this tic
	private transient int quickTic[MAXPLAYERS];       // RSQ Grenade's Quick Grenade marked its pulse this tic
	private transient int remoteTic[MAXPLAYERS];      // RSQ Saber's training remote marked its pulse this tic
	private transient int smokeFree[MAXPLAYERS];   // the smoke's pulse asked that this player move at full speed (Rig arg 3)
	int freeUntil[MAXPLAYERS];                     // ...until this maptime (the smoke's length plus the way out)
	// THE SMOKE'S SLOW MOTION IS KEPT (owner 2026-11-11 13:54: "i don't want anything ending cig slmo except Quick/Dead ...
	// or Death"). Each smoker's own end, apart from the shared pulse, so nothing else cuts it short (SmokeKeep): a held
	// toggle (the key, the Wheel: it outranks a pulse and zeroes it), a miniboss window taking the pulse over and ending
	// early, a reload's cut. Only his death and his DOWN end it. A level change carries what is left (WorldUnloaded ->
	// RSQSM_AdrToken -> WorldLoaded -> resumed on the new level's first tics, SmokeResume).
	int    smokeUntil[MAXPLAYERS];      // maptime the smoke's slow motion holds until, 0 none
	double smokeDepth[MAXPLAYERS];
	bool   smokeMove[MAXPLAYERS];       // Move at Full Speed While Smoking was asked
	int    smokeResume[MAXPLAYERS];     // tics carried in from the last level, started on this one's first tic (0 none)

	private void SmNetOwn(ConsoleEvent e)
	{
		// rsm_toggle's first argument says who: 1 the wrist cross, 2 this mod's key (KEYCONF). Bare, a key bound by hand.
		if (e.Name ~== "rsm_toggle")
		{
			if (e.Args[0] == 1) Aim(!on, e.Player, "wristcross", CAT_WRIST);
			else Aim(!on, e.Player, "key", CAT_KEY);
		}
		// rsm_on: RSQ Wheel opening (the series' only sender, Wheel zscript.zs)
		else if (e.Name ~== "rsm_on")   Aim(true, e.Player, "wheel", CAT_WHEEL);
		// the Shootdodge key (KEYCONF): the leap is made in WorldTick, after the engine's own player think of this tic
		else if (e.Name ~== "rsqsm_dodge") { if (e.Player >= 0 && e.Player < MAXPLAYERS) dodgePend[e.Player] = true; }
		else if (e.Name ~== "rsm_off")  Aim(false, e.Player, "rsm_off");
		else if (e.Name ~== "rsm_pulse")
		{
			if (pendTic != level.maptime) { pendTic = level.maptime; pendMs.Clear(); pendDepth.Clear(); pendWho.Clear(); }
			pendMs.Push(e.Args[0]); pendDepth.Push(e.Args[1]); pendWho.Push(e.Player);
		}
		// RSQ Melee sends its F.E.A.R. window with the shove's pulse, from the same machine on the same tic
		// (Melee shove.zs Pulse): seen by name, it marks that pulse as the shove (deliberate).
		else if (e.Name ~== "rsqml_fear") { if (e.Player >= 0 && e.Player < MAXPLAYERS) fearTic[e.Player] = level.maptime; }
		// RSQ Tactical Rig's cigarette names its pulse the same way (cig.zs, sent with its rsm_pulse on the same tic): that
		// pulse is the smoke, whatever its length (0.99a bug 43: Gun Bonsai VR's Smoker lengthens it, so length can't tell)
		// (the weapon sets' copies of RSQ Grenade send the same marks under their own prefix, WoS_Reloaded's wosb_gn_ and
		// GNRC_Reloaded's gnrcb_gn_: gn_thrown.zs; FINDINGS 2026-11-27 SlowMo F4)
		else if (e.Name ~== "rsqgn_skeetslowmo" || e.Name ~== "wosb_gn_skeetslowmo" || e.Name ~== "gnrcb_gn_skeetslowmo") { if (e.Player >= 0 && e.Player < MAXPLAYERS) skeetTic[e.Player] = level.maptime; }
		else if (e.Name ~== "rsqgn_quickslowmo" || e.Name ~== "wosb_gn_quickslowmo" || e.Name ~== "gnrcb_gn_quickslowmo") { if (e.Player >= 0 && e.Player < MAXPLAYERS) quickTic[e.Player] = level.maptime; }
		else if (e.Name ~== "ubqs_remoteslowmo") { if (e.Player >= 0 && e.Player < MAXPLAYERS) remoteTic[e.Player] = level.maptime; }
		else if (e.Name ~== "rsqtr_cigslowmo") { if (e.Player >= 0 && e.Player < MAXPLAYERS) { smokeTic[e.Player] = level.maptime; smokeFree[e.Player] = e.Args[2]; } }
		else if (e.Name ~== "rsqsm_start" || e.Name.Left(12) ~== "rsqsm_start:")
		{
			String who = e.Name.Length() > 12 ? e.Name.Mid(12) : "netevent";
			bool isAuto = (e.Args[2] & 1) != 0;
			double sp = e.Args[1] > 0 ? e.Args[1] / 100.0 : 0;
			Start(who, e.Args[0], sp, isAuto, e.Player);
		}
		else if (e.Name ~== "rsqsm_burst") Burst(e.Player);
		else if (e.Name ~== "rsm_state")
			Console.Printf("slow motion: %s, scale %.2f heading for %.2f (depth %.2f), %d actors slowed, adrenaline %.0f%s%s%s",
				on ? "ON" : "off", scale, target, Depth(), act.Size(), adr,
				pulseUntil > 0 ? String.Format(", pulse %.2f for %d tics (%s)", pulseDepth, pulseUntil - level.maptime, pulseSrc) : "",
				autoReady > level.maptime ? String.Format(", automatic triggers wait %.1f s", (autoReady - level.maptime) / double(TICRATE)) : "",
				StoodDown() ? ", STOOD DOWN (rival loaded)" : "");
	}

	// WHO SENT AN rsm_pulse (RS_SlowMo's door has no name). Read from the callers' own code, 2026-11-02:
	//   RSQ Melee shove            rsm_pulse <rsqml_shove_slowmo_ms> 35, then rsqml_fear the same tic  -> deliberate
	//   RSQ Tactical Rig cigarette rsm_pulse <smoke ms> <rsqtr_cig_depth>, then rsqtr_cigslowmo the same tic -> deliberate
	//   RSQ Saber perfect parry (ubqs_parry_slowmo), RSQ ShieldSaw perfect block (ssq_perfect_slowmo): both
	//     rsm_pulse 500 35, told apart by whose option is on and what the sender holds (ParryOrBlock) -> deliberate
	//   RSQ ShieldSaw block under Gun Bonsai's Shield Wall: rsm_pulse 750/1000/1250 35 -> deliberate (ShieldSaw Block)
	//   RSQ Saber Force Speed (Gun Bonsai patch): rsm_pulse <secs x 1000> 35 -> deliberate (its switch Force Speed, rsqsm_trig_forcespeed, owner 2026-12-07)
	//   RSQ Grenade Skeet Window: rsm_pulse <tics> <rsm_depth>, then rsqgn_skeetslowmo the same tic -> deliberate
	//   RSQ VisualRewards (damage numbers' level-up): rsm_pulse 500 30 -> other mods (automatic)
	//   RSQ Score (Score handler.zs): big moment 600 35; hit-stop (115 + rsm_ramp_in x 1000) 5            -> automatic
	//   Gun Bonsai VR patch (up_melee.zs, up_suite.zs): Adrenaline min(300+150 lv, 1500) max(60-5 lv, 30);
	//     Showdown 450/600/750 45; Time Dilation 400/550/700 at rsm_depth                                -> automatic
	//   anything else: other / unknown mods                                                              -> automatic
	// A mod that wants its own name and rules uses the named door instead (rsqsm_start:<who>).
	private void ResolvePulses()
	{
		if (pendTic != level.maptime) return;
		for (int i = 0; i < pendMs.Size(); i++)
		{
			int ms = pendMs[i], dp = pendDepth[i], who = pendWho[i];
			double depth = clamp(dp / 100.0, 0.05, 1.0);
			bool okWho = who >= 0 && who < MAXPLAYERS && playeringame[who];
			if (okWho && fearTic[who] == level.maptime)
			{
				// THE SHOVE'S SLOW MOTION COSTS ADRENALINE (owner 2026-12-19 06:22: "adrenaline cost on shove, sure"; design/
				// econ/kit.md 14.3): a shove could land every 12 tics and each asked a free second at 35%, so the world could
				// be held slow for nothing and the meter gated only the key and the wrist. With Adrenaline on, the shove's
				// pulse takes Shove Cost (rsqsm_shove_adr, 10: what a second of held slow motion costs) from the meter; with
				// less than that in it, the shove still shoves and staggers, with no slow motion. A kill gives 12.
				double sc = (rsqsm_adrenaline ? 1.0 : 0.0) != 0 ? clamp(rsqsm_shove_adr, 0, 100) : 0;
				if (sc > 0 && adr < sc) { Log("melee.shove", "no slow motion: not enough adrenaline"); continue; }
				if (sc > 0) adr = max(0.0, adr - sc);
				Trigger("melee.shove", CAT_SHOVE, ms, depth, false, who);
				continue;
			}
			if (okWho && smokeTic[who] == level.maptime)
			{
				SmokeStart(who, ms, depth, smokeFree[who] != 0, "the flick");
				continue;
			}
			// GRENADE'S SKEET WINDOW (its "rsqgn_skeetslowmo" the same tic, by name): deliberate -- your throw earned it; its
			// own row (rsqgn_skeet_window) already decided. Was taken for Gun Bonsai's Time Dilation (same ms and depth).
			if (okWho && skeetTic[who] == level.maptime) { Trigger("grenade.skeet", CAT_NONE, ms, depth, false, who); continue; }
			// RSQ GRENADE'S QUICK GRENADE (owner 11-10, its "rsqgn_quickslowmo" the same tic, by name): a deliberate throw from
			// the quick key, slowed so the grenade can be shot in the air; its row here is Quick Grenade (Your Triggers)
			if (okWho && quickTic[who] == level.maptime) { Trigger("grenade.quick", CAT_QUICKNADE, ms, depth, false, who); continue; }
			// RSQ SABER'S TRAINING REMOTE (owner 11-10, its "ubqs_remoteslowmo" the same tic): a deflect, or the remote downed
			if (okWho && remoteTic[who] == level.maptime) { Trigger("saber.remote", CAT_REMOTE, ms, depth, false, who); continue; }
			// RSQ SABER and RSQ SHIELDSAW send at 35 %: the parry and the block at 500 ms, a block under Gun Bonsai's Shield
			// Wall at its own length (750 / 1000 / 1250), the Saber's Force Speed at its seconds (3 s and up). Until 11-09
			// only exactly 500 ms was recognised: the rest fell to Other Mods (automatic, cooldown, the wrong switch).
			// Score's and Gun Bonsai VR's pulses FIRST (FINDINGS 2026-11-27 SlowMo F3: with a saber or the ShieldSaw in hand,
			// Score's big moment, 600 ms at 35%, went to the saber's Force Speed or the shield's block below). Their shapes
			// are their own exact lengths and depths (IsScorePulse, IsBonsaiPulse), none of the saber's or the shield's.
			if (IsScorePulse(ms, dp)) { Trigger("score", CAT_SCORE, ms, depth, true, who); continue; }
			if (IsBonsaiPulse(ms, dp)) { Trigger("gunbonsai", CAT_GBVR, ms, depth, true, who); continue; }
			if (dp == 35 && ms != 500)
			{
				int pb2 = ParryOrBlock(okWho ? who : -1, true);
				if (pb2 & 2) { Trigger("shieldsaw.block", CAT_BLOCK, ms, depth, false, who); continue; }
				if (pb2 & 1) { Trigger("saber.forcespeed", CAT_FORCESPEED, ms, depth, false, who); continue; }
			}
			if (ms == 500 && dp == 35)
			{
				int pb = ParryOrBlock(okWho ? who : -1);
				if (pb == 1) { Trigger("saber.parry", CAT_PARRY, ms, depth, false, who); continue; }
				if (pb == 2) { Trigger("shieldsaw.block", CAT_BLOCK, ms, depth, false, who); continue; }
				if (pb == 3)
				{
					// both could have sent it (a saber in one hand, the ShieldSaw in the other): needs both switches
					if (!CatOn(CAT_PARRY, who) || !CatOn(CAT_BLOCK, who)) { Log("parry.or.block", "refused: Saber Parry or ShieldSaw Block switch is off"); continue; }
					Trigger("parry.or.block", CAT_PARRY, ms, depth, false, who); continue;
				}
			}
			// (RSQ Miniboss's window pulse is gone: its "window" answers 0 since 2026-11-17, the reader went 2026-12-07)
			Trigger("othermod", CAT_OTHER, ms, depth, true, who);
		}
		pendMs.Clear(); pendDepth.Clear(); pendWho.Clear();
	}

	// THE SMOKE STARTS (the flick, or what was left of it carried into a new level): the pulse as any trigger's, and the
	// smoker's own end kept (smokeUntil). Kept too while slow motion is held on (Trigger: "not needed"): it takes over
	// when the hold lets go. Not kept when its switch is off or SlowMo stood down.
	private void SmokeStart(int who, int ms, double depth, bool move, String how)
	{
		// RSQ Tactical Rig's Move at Full Speed While Smoking (owner 11-05): the smoker is not slowed for its length
		if (move) freeUntil[who] = level.maptime + ms * TICRATE / 1000 + int(rsm_ramp_out * TICRATE) + 1;
		bool ok = Trigger("smoke", CAT_SMOKE, ms, depth, false, who);
		if (!ok && !(on && !StoodDown() && CatOn(CAT_SMOKE, who))) return;
		smokeUntil[who] = level.maptime + int(ceil(clamp(ms, 30, PULSE_MAX_MS) * TICRATE / 1000.0));
		// added on after a running slow (Trigger stacked it): the smoke runs to the combined end, walking free all of it
		if (ok && pulseUntil > smokeUntil[who]) smokeUntil[who] = pulseUntil;
		if (move) freeUntil[who] = max(freeUntil[who], smokeUntil[who] + int(rsm_ramp_out * TICRATE) + 1);
		smokeDepth[who] = clamp(depth, 0.05, 1.0);
		smokeMove[who] = move;
		Log("smoke", String.Format("%s: player %d's smoke slow motion kept until t%d (%d tics) at %d%%%s", how, who, smokeUntil[who],
			smokeUntil[who] - level.maptime, int(smokeDepth[who] * 100 + 0.5), move ? ", he moves at full speed" : ""));
	}

	// Only death and DOWN end a smoke (owner 11-11). The pulse is cut only where the smoke was what held it (a pulse
	// running past the smoke's end is another trigger's and keeps its own time); another smoker's time stays.
	private void SmokeEnd(int n, String why)
	{
		int was = smokeUntil[n];
		smokeUntil[n] = 0;
		smokeResume[n] = 0;
		freeUntil[n] = min(freeUntil[n], level.maptime);
		int other = 0;
		for (int i = 0; i < MAXPLAYERS; i++) if (i != n && smokeUntil[i] > level.maptime) other = max(other, smokeUntil[i]);
		bool cut = !on && pulseUntil > level.maptime && pulseUntil <= was && pulseUntil > other;
		if (cut) pulseUntil = max(level.maptime, other);
		Log("smoke", String.Format("player %d's smoke slow motion ENDS: %s (%d tics were left)%s", n, why, max(0, was - level.maptime),
			cut ? String.Format(", pulse now until t%d", pulseUntil) : ", the pulse is not the smoke's alone and keeps its time"));
	}

	// Every tic, before the clock picks its target: carried-in smoke resumed, death and DOWN end a smoke, and a smoke still
	// running holds the pulse to its own end (deeper wins, longer wins, as Pulse merges) once nothing outranks it.
	private void SmokeKeep()
	{
		let dn = RSQSM_Down.Get();
		int best = 0, who = -1;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			bool alive = playeringame[n] && players[n].mo && players[n].mo.health > 0 && players[n].playerstate != PST_DEAD;
			if (smokeResume[n] > 0 && alive && level.maptime >= 1)
			{
				int left = smokeResume[n];
				smokeResume[n] = 0;
				SmokeStart(n, int(ceil(left * 1000.0 / TICRATE)), smokeDepth[n], smokeMove[n], String.Format("resumed on the new level (%d tics carried)", left));
			}
			if (smokeUntil[n] <= 0) continue;
			if (!alive) { SmokeEnd(n, "death"); continue; }
			if (dn && dn.IsDown(n)) { SmokeEnd(n, "DOWN"); continue; }
			if (smokeUntil[n] <= level.maptime) { smokeUntil[n] = 0; Log("smoke", String.Format("player %d's smoke slow motion ran its time", n)); continue; }
			if (smokeUntil[n] > best) { best = smokeUntil[n]; who = n; }
		}
		if (who < 0 || on || StoodDown() || pulseUntil >= best) return;
		if (pulseUntil <= level.maptime)
		{
			// the other trigger's slow (or the held one) is over: the smoke's own takes the clock back
			Log("smoke", String.Format("the smoke takes the slow motion back (from %s), until t%d", pulseSrc != "" ? pulseSrc : (cdOn ? "a held slow motion" : "nothing"), best));
			pulseDepth = smokeDepth[who];
			pulseSrc = "smoke";
			pulseAuto = false;
			CountdownStart("smoke");
			SetCdAuto(true);     // the cigarette shows the green world bar (owner 11-11)
			cdCause = CauseWord("smoke");
		}
		else pulseDepth = min(pulseDepth, smokeDepth[who]);
		pulseUntil = best;
	}

	static bool Loaded(Name cn) { class<Object> c = cn; return c != null; }
	static bool OptOn(Name n) { let c = RSQSM_CvKeep.Find(n); return c && c.GetInt() != 0; }
	static bool HoldsKind(int who, Name cn)
	{
		if (who < 0) return false;
		class<Actor> c = cn;
		if (!c) return false;
		let p = players[who];
		return (p.ReadyWeapon && p.ReadyWeapon is c) || (p.OffhandWeapon && p.OffhandWeapon is c);
	}
	// 500 ms at 35 %: 1 RSQ Saber's parry, 2 RSQ ShieldSaw's block, 3 could be either, 0 neither. A sender counts only
	// with its mod loaded, its slow-mo option on, and (if a player is known) its weapon in one of his hands.
	// anyLen (not 500 ms): the saber counts without its parry option (Force Speed is a power you use, not the parry);
	// the ShieldSaw still needs its Perfect-Block Slow-Mo row (Shield Wall only sends with it on)
	private int ParryOrBlock(int who, bool anyLen = false)
	{
		bool sb = (anyLen || OptOn('ubqs_parry_slowmo')) && Loaded('UBQS_SaberBase') && (who < 0 || HoldsKind(who, 'UBQS_SaberBase'));
		bool ss = OptOn('ssq_perfect_slowmo') && Loaded('SSQ_ShieldSaw') && (who < 0 || HoldsKind(who, 'SSQ_ShieldSaw'));
		return (sb ? 1 : 0) + (ss ? 2 : 0);
	}
	// RSQ Score's two pulses (Score handler.zs PULSE_MS/PULSE_DEPTH, HitStopMs/HITSTOP_DEPTH), with Score loaded
	static bool IsScorePulse(int ms, int dp)
	{
		if (!Loaded('RS_ScoreHandler')) return false;
		if (ms == 600 && dp == 35) return true;
		return dp == 5 && ms == 115 + int(clamp(rsm_ramp_in, 0.0, 1.0) * 1000);
	}
	// the Gun Bonsai VR patch's three perks that pulse (up_melee.zs Adrenaline, up_suite.zs Showdown, Time Dilation)
	static bool IsBonsaiPulse(int ms, int dp)
	{
		if (!Loaded('RSQ_Upgrade_Adrenaline')) return false;
		for (int lv = 1; lv <= 20; lv++)
			if (ms == min(300 + 150 * lv, 1500) && dp == max(60 - 5 * lv, 30)) return true;
		if (dp == 45 && (ms == 450 || ms == 600 || ms == 750)) return true;
		return (ms == 400 || ms == 550 || ms == 700) && dp == int(clamp(rsm_depth, 0.05, 0.95) * 100);
	}

	private void Aim(bool want, int who, String why = "toggle", int cat = CAT_NONE)
	{
		if (StoodDown()) return;
		// a switched-off trigger cannot START it; stopping is never refused
		if (want && !on && !CatOn(cat, who)) { Log(why, String.Format("refused: its switch is off (%s)", CatName(cat))); return; }
		if (want && (rsqsm_adrenaline ? 1.0 : 0.0) != 0 && adr < rsqsm_adr_min)
		{
			// Not enough in the meter: a short, low buzz on the hand that asked.
			if (who >= 0 && who < MAXPLAYERS && playeringame[who] && players[who].mo)
			{
				RSQSM_Buzz.Start(players[who].mo, 0, 0.25, 3);
				players[who].mo.A_StartSound("*usefail", CHAN_AUTO, CHANF_LOCAL, 0.6);   // stock DSNOWAY (SNDINFO.txt)
			}
			Log(why, "refused: not enough adrenaline");
			return;
		}
		bool was = on;
		on = want;
		// THE WHEEL HOLDS FOR AS LONG AS IT IS OPEN (owner 2026-11-09 21:13): with Adrenaline off its slow motion has no
		// Slow Motion Length; the Wheel's rsm_off when it closes ends it. Every other held start keeps the length.
		if (on && !was) { heldUntil = cat == CAT_WHEEL ? 0 : level.maptime + int(ceil(HeldSecs() * TICRATE)); heldWho = who; }
		if (!on) heldUntil = 0;
		if (on) { pulseUntil = 0; CountdownStart(why, true); SetCdAuto(false); cdCause = CauseWord(why); }     // the toggle outranks a pulse; the bar starts (or refills) full
		// A CUE ONLY FOR A CHANGE. An rsm_off to a clock already off (the Wheel closing after the
		// adrenaline meter refused its rsm_on; a meter that ran dry) played the way-out sound and
		// rumble with nothing ending (measured on the rig, bugfix pass 10-31: rsm_off with the clock
		// off -> two rumble cues).
		if (on == was) return;
		Log(why, on ? String.Format("held ON at %d%%", int(Depth() * 100 + 0.5)) : "held off");
		if (who >= 0 && who < MAXPLAYERS && playeringame[who] && players[who].mo)
		{
			players[who].mo.A_StartSound(on ? "rsqsm/in" : "rsqsm/out", CHAN_AUTO, 0, 0.8);
			RSQSM_Buzz.Start(players[who].mo, 0, on ? 0.6 : 0.3, on ? 8 : 4);
			RSQSM_Buzz.Start(players[who].mo, 1, on ? 0.6 : 0.3, on ? 8 : 4);
		}
	}

	// ---- the triggers ---------------------------------------------------------------------------
	// ONE SWITCH PER TRIGGER (the Triggers page). User switches (the player's own inputs) are read for the
	// player who sent it; server ones are the world's.
	enum ECat { CAT_NONE, CAT_CLOSECALL, CAT_RELOAD, CAT_OTHER, CAT_MINIBOSS, CAT_KEY, CAT_WRIST, CAT_BURST, CAT_WHEEL,
		CAT_SHOVE, CAT_SMOKE, CAT_PARRY, CAT_BLOCK, CAT_SCORE, CAT_GBVR, CAT_DODGE, CAT_GRENADE, CAT_OU, CAT_HEAVY,
		CAT_BLOCKON, CAT_BMULTI, CAT_BCHAIN, CAT_BNEAR, CAT_QUICKNADE, CAT_REMOTE, CAT_GSLAM, CAT_FORCESPEED, CAT_LIFE }
	static double CvWho(Name n, int who, double d)
	{
		return (who >= 0 && who < MAXPLAYERS && playeringame[who]) ? CvP(n, players[who], d) : Cv(n, d);
	}
	static bool CatOn(int cat, int who = -1)
	{
		switch (cat)
		{
		case CAT_KEY:       return CvWho("rsqsm_trig_key", who, 1) != 0;
		case CAT_DODGE:     return CvWho("rsqsm_trig_dodge", who, 1) != 0;
		case CAT_WRIST:     return CvWho("rsqsm_gesture", who, 1) != 0;
		case CAT_BURST:     return CvWho("rsqsm_trig_burst", who, 1) != 0;
		case CAT_WHEEL:     return CvWho("rsqsm_trig_wheel", who, 1) != 0;
		case CAT_SHOVE:     return (rsqsm_trig_shove ? 1.0 : 0.0) != 0;
		case CAT_SMOKE:     return (rsqsm_trig_smoke ? 1.0 : 0.0) != 0;
		case CAT_PARRY:     return (rsqsm_trig_parry ? 1.0 : 0.0) != 0;
		case CAT_BLOCK:     return (rsqsm_trig_block ? 1.0 : 0.0) != 0;
		case CAT_MINIBOSS:  return (rsqsm_auto_miniboss ? 1.0 : 0.0) != 0;
		case CAT_CLOSECALL: return (rsqsm_closecall ? 1.0 : 0.0) != 0;
		case CAT_RELOAD:    return CvWho("rsqsm_reload", who, 0) != 0;
		case CAT_SCORE:     return (rsqsm_trig_score ? 1.0 : 0.0) != 0;
		case CAT_GBVR:      return (rsqsm_trig_gbvr ? 1.0 : 0.0) != 0;
		case CAT_OTHER:     return (rsqsm_auto_other ? 1.0 : 0.0) != 0;
		case CAT_GRENADE:   return (rsqsm_trig_grenade ? 1.0 : 0.0) != 0;
		case CAT_OU:        return (rsqsm_trig_ou ? 1.0 : 0.0) != 0;
		case CAT_HEAVY:     return (rsqsm_trig_heavy ? 1.0 : 0.0) != 0;
		case CAT_BLOCKON:   return (rsqsm_trig_barrel_lock ? 1.0 : 0.0) != 0;
		case CAT_BMULTI:    return (rsqsm_trig_barrel_multi ? 1.0 : 0.0) != 0;
		case CAT_BCHAIN:    return (rsqsm_trig_barrel_chain ? 1.0 : 0.0) != 0;
		case CAT_BNEAR:     return (rsqsm_trig_barrel_near ? 1.0 : 0.0) != 0;
		case CAT_QUICKNADE: return (rsqsm_trig_quicknade ? 1.0 : 0.0) != 0;
		case CAT_REMOTE:    return (rsqsm_trig_remote ? 1.0 : 0.0) != 0;
		case CAT_GSLAM:     return (rsqsm_trig_grappleslam ? 1.0 : 0.0) != 0;
		// the Saber's Force Speed and Score's life slow motion: CAT_NONE until 2026-12-07 (owner: a switch each)
		case CAT_FORCESPEED: return (rsqsm_trig_forcespeed ? 1.0 : 0.0) != 0;
		case CAT_LIFE:      return (rsqsm_trig_life ? 1.0 : 0.0) != 0;
		}
		return true;
	}
	static String CatName(int cat)
	{
		static const String names[] = { "-", "Close-Call", "Reload Slowdown", "Other / Unknown Mods", "Miniboss Window",
			"Manual Key", "Wrist Cross", "Burst", "Wheel", "Melee Shove", "Cigarette",
			"Saber Parry", "ShieldSaw Block", "Score", "Gun Bonsai VR", "Crisis Dive", "Grenade Blast", "Over-Under Blast",
			"Heavy Hit Slowdown", "Locked Barrel", "Barrel Multi-Kill", "Chain Reaction", "Barrel Near You", "Quick Grenade", "Training Remote", "Grapple-Slam",
			"Force Speed", "Score New Life" };
		return (cat >= 0 && cat < names.Size()) ? names[cat] : "?";
	}
	double Cooldown() { return clamp(double(rsqsm_auto_cooldown), 0.0, 120.0); }

	void Log(String src, String what)
	{
		if ((rsqsm_debug ? 1.0 : 0.0) == 0) return;
		Console.Printf("RSQ_SlowMo: trigger %s t%d: %s", src, level.maptime, what);
	}

	// ONE WAY IN FOR EVERY PULSE. Every trigger needs its switch; a deliberate one is never refused for time; an
	// automatic one also waits out the cooldown -- except one that only stretches the pulse it started itself (the
	// miniboss window re-asks each second). Answers whether it was let in.
	// cause: the words under the countdown bar ("" = CauseWord(src)). shared: false for an automatic trigger with a cooldown
	// of its own (Heavy Hit Slowdown, unless its Cooldown row says Use Shared): it neither waits out nor starts the shared one.
	// exact: never added on after a running slow (the smoke's adding-up below is skipped): longer wins, so a caller that asks
	// again and again (Grapple 2.0's kick-chain, g2.slow) gets what it asks for and never more
	bool Trigger(String src, int cat, int ms, double depth, bool isAuto, int who = -1, String cause = "", bool shared = true, bool exact = false)
	{
		if (StoodDown()) { Log(src, "refused: stood down (another slow-motion mod)"); return false; }
		if (on) { Log(src, "not needed: slow motion is held on"); return false; }
		if (!CatOn(cat, who)) { Log(src, String.Format("refused: its switch is off (%s)", CatName(cat))); return false; }
		if (isAuto && shared)
		{
			bool stretch = pulseUntil > 0 && pulseAuto && pulseSrc == src;
			if (!stretch && level.maptime < autoReady)
			{
				Log(src, String.Format("refused: automatic cooldown, %.1f s left", (autoReady - level.maptime) / double(TICRATE)));
				return false;
			}
		}
		bool fresh = pulseUntil <= 0;
		// THE CIGARETTE AND THE WORLD'S SLOW MOTION ADD UP (owner 11-11): a smoke lit during a running slow adds its time
		// after it; a world slow (an automatic trigger, or the revive) during a smoke adds its time after the smoke's
		bool world = isAuto || src ~== "down.up" || src ~== "life.used" || src ~== "life.up";
		bool smoking = false;
		for (int i = 0; i < MAXPLAYERS; i++) if (smokeUntil[i] > level.maptime) smoking = true;
		// 2026-11-25 (owner: "smoking and then reloading both revolvers causes an infinite slowmo glitch"): a reload is not
		// added on after a smoke. Each hand's reload added its whole 10 s after the smoke and stretched the smoke's own end
		// with it, so cutting the reload's part at its end gave nothing back (the smoke took the stretched time again). It
		// merges now, as it does with any other slow, and ends with the reload (ReloadEnd).
		bool stack = !exact && pulseUntil > level.maptime && ((src ~== "smoke") || (world && smoking && !(src ~== "reload")));
		Pulse(ms, depth, stack);
		if (stack && world)
			for (int i = 0; i < MAXPLAYERS; i++)
				if (smokeUntil[i] > level.maptime)
				{
					// one combined slow: the smoke's own end (and its full-speed walk) runs to the combined end
					smokeUntil[i] = max(smokeUntil[i], pulseUntil);
					if (smokeMove[i]) freeUntil[i] = max(freeUntil[i], pulseUntil + int(rsm_ramp_out * TICRATE) + 1);
				}
		pulseSrc = src;
		pulseAuto = isAuto;
		CountdownStart(src);     // every slow motion runs the countdown (owner 11-05 03:55); CountdownTick refills it when the end moves later
		                         // (not on every ask: the miniboss window re-asks each second)
		SetCdAuto(world || src ~== "smoke");   // ... and the green world bar shows for an automatic one (owner 11-06), the revive
		                         // and the cigarette (owner 11-11: "why the hell is there not a world slomo bar when we revive")
		cdCause = cause != "" ? cause : CauseWord(src);
		if (isAuto && shared) autoReady = max(autoReady, pulseUntil + int(Cooldown() * TICRATE));
		Log(src, String.Format("%s %d ms at %d%% (%s), pulse until t%d, cause line \"%s\"", fresh ? "started" : stack ? "added on" : "merged", ms, int(depth * 100 + 0.5),
			isAuto ? (shared ? "automatic" : "automatic, own cooldown") : "deliberate", pulseUntil, cdCause));
		return true;
	}

	// THE CAUSE LINE'S WORDS for each trigger (owner 2026-11-06: "one short line naming what caused it, for EVERY automatic
	// slowdown"; 07:00: with Adrenaline off, his OWN slow motion shows the bar and its line too). With Adrenaline on only an
	// automatic slow shows the bar (the stored bar is the meter), so only those words are seen then. A named-door caller
	// (rsqsm_start:<who>) is shown by its own name.
	static String CauseWord(String src)
	{
		static const String keys[] = { "grenade", "overunder", "reload", "closecall", "miniboss", "score", "gunbonsai", "othermod",
			"smoke", "melee.shove", "saber.parry", "shieldsaw.block", "parry.or.block", "wristcross.burst", "bossfight", "heavyhit",
			"key", "wristcross", "wheel", "shootdodge", "barrel.lockon", "barrel.multikill", "barrel.chain", "barrel.near",
			"down.up", "life.used", "life.up", "grenade.quick", "grenade.skeet", "saber.remote", "saber.forcespeed" };
		// PLAYER-FACING "BOSS" (BANNERS_AND_HUD.md 1, owner 2026-11-16: "player-facing it should be called Boss"): the miniboss
		// window and its landing read BOSS / BOSS INCOMING; the keys (and every cvar and class) keep "miniboss". REVIVE, -1UP
		// and 1UP (11-16): the slow motion getting up from DOWN, a Score life spent, a Score life earned pays ("-1UP" in
		// ASCII: the reason line's font has no minus sign of its own)
		static const String words[] = { "GRENADE BLAST", "OVER-UNDER BLAST", "RELOAD", "CLOSE CALL", "BOSS", "SCORE", "GUN BONSAI", "OTHER MOD",
			"CIGARETTE", "SHOVE", "PARRY", "BLOCK", "PARRY", "BURST", "BOSS INCOMING", "HEAVY HIT",
			"SLOW MOTION", "WRIST CROSS", "WHEEL", "CRISIS DIVE", "LOCKED BARREL", "BARREL MULTI-KILL", "CHAIN REACTION", "BARREL BLAST",
			"REVIVE", "-1UP", "1UP", "QUICK GRENADE", "SKEET", "TRAINING REMOTE", "FORCE SPEED" };
		for (int i = 0; i < keys.Size(); i++) if (src ~== keys[i]) return words[i];
		String w = src;
		w.Replace(".", " ");
		w.Replace("_", " ");
		return w.MakeUpper();
	}

	// THE NAMED DOOR (netevent rsqsm_start:<who>, RSQSM_Service "start"): 0 ms = 4 s, speed 0 = the slider.
	// Both kinds come under the Other / Unknown Mods switch; only the automatic kind waits out the cooldown.
	const START_MS = 4000;
	bool Start(String who, int ms, double speed, bool isAuto, int sender = -1)
	{
		if (ms <= 0) ms = START_MS;
		double depth = speed > 0 ? clamp(speed, 0.05, 1.0) : Depth();
		return Trigger(who, CAT_OTHER, ms, depth, isAuto, sender);
	}

	// ---- GRAPPLE 2.0'S DOORS (design/PLANNED_PROJECTS.md "Grapple 2.0", owner 2026-11-12 / 11-13; RSQSM_Service "g2.*") --------
	// Grapple 2.0 asks by name; nothing links.
	//   G2Slow     the kick-chain's slow motion (1.5, 1.2, 0.9 ... s, each link asking again): a GAME slow (the world bar and
	//              the reason line under it, Adrenaline on or off) at the World Speed slider's speed, under the Triggers page's
	//              Other / Unknown Mods switch, with NO shared cooldown (it neither waits one out nor starts one, or the
	//              second link of a chain would be refused), never added on after a running slow (exact): longer wins, so the
	//              hold is at least what was asked and never more than the longest ask still running.
	//   G2AddTime  more time on the slow running now (the double jump's +0.5 s, the time markers' +0.25 / +0.5 s): its end
	//              moves later by exactly that much (the countdown bar refills), the reason line shows the reason. Nothing
	//              running: nothing added. Same switch. The 30 s cap of every pulse holds.
	//   G2Slam     the air spike's landing (Grapple-Slam, its own row beside Barrel Near You): Barrel Near You's slow
	//              motion (Blast Time, the World Speed slider's speed), an automatic GAME slow, but with no shared cooldown:
	//              the spike lands inside the chain's own slow motion, which a shared cooldown would refuse.
	//   G2Free     his own movement at full speed (Slow Me Too skipped) for some tics (SlowMe): the fling and the ledge save
	const G2_CAP_TICS = 1050;   // PULSE_MAX_MS (30 s) in tics
	int g2FreeUntil[MAXPLAYERS];   // maptime this player's movement is left at full speed until (G2Free), 0 none
	bool G2Slow(String reason, int tics, int who)
	{
		if (tics <= 0) return false;
		// tics -> ms so that Pulse's ceil(ms x 35 / 1000) gives back exactly `tics`
		int ms = int(min(tics, G2_CAP_TICS) * 1000.0 / TICRATE);
		return Trigger("grapple", CAT_OTHER, ms, Depth(), true, who, reason != "" ? reason : "GRAPPLE", false, true);
	}
	bool G2AddTime(String reason, int tics, int who)
	{
		if (tics <= 0) return false;
		if (StoodDown()) { Log("grapple.addtime", "refused: stood down (another slow-motion mod)"); return false; }
		if (!CatOn(CAT_OTHER, who)) { Log("grapple.addtime", "refused: its switch is off (Other / Unknown Mods)"); return false; }
		int now = level.maptime, cap = now + G2_CAP_TICS;
		if (on)
		{
			// held on with a set end (Adrenaline off: Slow Motion Length): that end moves; held with no end (the Wheel, or the
			// meter): nothing to add to
			if (heldUntil <= now) { Log("grapple.addtime", "not added: slow motion is held on with no set end"); return false; }
			heldUntil = min(heldUntil + tics, cap);
		}
		else
		{
			if (pulseUntil <= now) { Log("grapple.addtime", "not added: no slow motion running"); return false; }
			pulseUntil = min(pulseUntil + tics, cap);
		}
		if (reason != "") cdCause = reason;
		Log("grapple.addtime", String.Format("+%d tics, %s now until t%d, cause line \"%s\"", tics, on ? "held slow" : "pulse", on ? heldUntil : pulseUntil, cdCause));
		return true;
	}
	bool G2Slam(int who)
	{
		return Trigger("grapple.slam", CAT_GSLAM, BlastMs(), Depth(), true, who, "Grapple-Slam!", false);
	}
	// tics > 0: his movement at full speed for that many real tics from now (kept to the latest end asked), his flight and
	// gravity put back at full time AT ONCE (MeRestore), so a velocity set right after this call is never rescaled; answers 1.
	// tics <= 0: asks only: 1 when his movement runs at full speed this tic, 0 while Slow Me Too (or a dive) slows it.
	int G2Free(int n, int tics)
	{
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n] || !players[n].mo) return 0;
		if (tics <= 0) return (meK[n] <= 0 || meK[n] >= 0.9999) ? 1 : 0;
		g2FreeUntil[n] = max(g2FreeUntil[n], level.maptime + min(tics, G2_CAP_TICS));
		MeRestore(n);
		meVx[n] = players[n].mo.vel.x; meVy[n] = players[n].mo.vel.y;
		return 1;
	}

	// RS_SlowMo's pulse, same arguments and the same rules: hold `ms`, at `depth` of
	// full speed; the ramps are this mod's; deeper wins and longer wins; the held
	// toggle outranks it; both clamped so no caller can freeze the world for good.
	// THE HOLD'S CAP IS 30 s, NOT 5. Ermac's cigarette (RSQ_TacticalRig rsqtr_cig_secs) asks for 15 s by
	// default (6 until 11-11) and up to 30 from its menu; a 5 s cap cut every one of those short (measured on the rig,
	// bugfix pass 10-31: rsm_pulse 6000 25 held 175 tics, not 210).
	const PULSE_MAX_MS = 30000;
	// stack: this pulse's time is ADDED after the running pulse's end (the cigarette and the world's slow motion,
	// owner 11-11: "it adds to any existing slomo or any worldslomo is added to it"); otherwise longer wins.
	private void Pulse(int ms, double depth, bool stack = false)
	{
		if (StoodDown() || on) return;
		int base = (stack && pulseUntil > level.maptime) ? pulseUntil : level.maptime;
		int holdUntil = base + int(ceil(clamp(ms, 30, PULSE_MAX_MS) * TICRATE / 1000.0));
		depth = clamp(depth, 0.05, 1.0);
		if (pulseUntil > 0)
		{
			pulseUntil = max(pulseUntil, holdUntil);
			pulseDepth = min(pulseDepth, depth);
		}
		else
		{
			pulseUntil = holdUntil;
			pulseDepth = depth;
		}
	}

	// SM7 (owner's QoL option, rsqsm_gesture_burst): the wrist cross asks for a 4 s pulse at the set depth
	// instead of the held toggle. It is the pulse above (eased by the ramps, a held toggle outranks it); with
	// the adrenaline meter on it needs the same minimum as the toggle and spends 4 s of the meter.
	const BURST_MS = 4000;
	private void Burst(int who)
	{
		if (StoodDown() || on) return;
		bool adrOn = (rsqsm_adrenaline ? 1.0 : 0.0) != 0;
		Actor mo = (who >= 0 && who < MAXPLAYERS && playeringame[who]) ? players[who].mo : null;
		if (!CatOn(CAT_BURST, who)) { Log("wristcross.burst", "refused: its switch is off (Burst)"); return; }
		int ms = BurstMs(who);
		if (adrOn && adr < rsqsm_adr_min)
		{
			if (mo) { RSQSM_Buzz.Start(mo, 0, 0.25, 3); mo.A_StartSound("*usefail", CHAN_AUTO, CHANF_LOCAL, 0.6); }
			Log("wristcross.burst", "refused: not enough adrenaline");
			return;
		}
		if (adrOn)
		{
			// RSQ Gun Bonsai VR's Adrenal card (2026-12-19, design/ECONOMY.md 5.1; "perk" is 0 unless Expanded Gun Bonsai is on
			// and the card is taken): the burst costs 5 adrenaline less a level, never under 10
			double cost = 100.0 * (ms / 1000.0) / AdrSecs() * CostK();
			let gbs = ServiceIterator.Find("RSQGB_Service").Next();
			int al = (gbs && mo) ? clamp(gbs.GetInt("perk", "Adrenal", 0, 0, mo), 0, 5) : 0;
			if (al > 0) cost = max(10.0, cost - 5.0 * al);
			adr = max(0.0, adr - cost);
		}
		Trigger("wristcross.burst", CAT_BURST, ms, Depth(), false, who);
		if (mo)
		{
			mo.A_StartSound("rsqsm/in", CHAN_AUTO, 0, 0.8);
			RSQSM_Buzz.Start(mo, 0, 0.6, 8);
			RSQSM_Buzz.Start(mo, 1, 0.6, 8);
		}
	}

	// ---- THE COUNTDOWN (owner 2026-11-03 19:06: "this would help the player understand when they will be back in real
	// time"; 11-05 03:55: "use our new slowdown timer bar for all slowmo, when player triggers it, it starts full, and drains
	// for however long the player has set it to") -----------------------------------------------------------------------
	// EVERY slow motion, his own and every mod's. `refill` (he holds it on, a shootdodge leaps) makes a running bar full again
	// at the new time left on the next tic; CountdownTick refills it whenever the projected end moves later (a new or longer
	// pulse, adrenaline earned while held).
	private void CountdownStart(String src, bool refill = false)
	{
		if (cdOn)
		{
			if (refill) { cdTotal = 0; cdEndAt = 0; cdRefillTic = level.maptime; }
			return;
		}
		cdOn = true;
		cdStartTic = level.maptime;
		cdEndAt = 0;
		cdTotal = 0;
		Log(src, "countdown bar: slow motion, counting down to real time");
	}
	private void SetCdAuto(bool a)
	{
		if (a && !cdAuto) cdAutoTic = level.maptime;
		cdAuto = a;
	}
	private void CountdownEnd(String why)
	{
		if (!cdOn) return;
		cdOn = false;
		cdLeft = 0;
		cdEndTic = level.maptime;
		Log("countdown", String.Format("countdown bar: gone (%s)", why));
	}
	// THE TIME LEFT, in REAL tics (level.maptime and TICRATE are never slowed; a pulse's ms and every setting below are real
	// seconds): what is left of the hold, then the ease back out from the depth the clock will be at when the hold ends (the
	// ease covers the whole way 0..1 in RampOut seconds, so from scale s it takes (1 - s) of it). Both fall by one a tic, so
	// the bar empties evenly into the ease and reaches zero as the world reaches full speed.
	//   a pulse (every mod, the burst, the named door)   its own ms (the burst: BurstMs, 4 s, Gun Bonsai VR's Longer 5/6/8 s)
	//   the miniboss window                              it re-asks each second: its hold is the window's end
	//   held on / a shootdodge in the air, Adrenaline on  the time the meter has left (adr x Full Meter, Longer, Cheaper):
	//                                                    it drains with the meter (nothing is earned meanwhile, 2026-11-25)
	//   held on, Adrenaline off                          Slow Motion Length (rsqsm_length, real seconds, default 6)
	//   a shootdodge alone, Adrenaline off               no set end (it ends on landing): the bar sits full until he lands
	private void CountdownTick()
	{
		if (!cdOn) return;
		double rampOut = RampOut() * TICRATE;
		bool dodge = DodgeOn();
		bool holding = on || dodge;
		int holdEnd = pulseUntil;
		double hl = max(0, holdEnd - level.maptime);
		bool adrOn = (rsqsm_adrenaline ? 1.0 : 0.0) != 0;
		if (holding && adrOn) hl = max(hl, adr * AdrSecs() * TICRATE / (100.0 * max(CostK(), 0.05)));
		bool timed = on && !adrOn && heldUntil > 0;     // held on, Adrenaline off: Slow Motion Length
		if (timed) hl = max(hl, heldUntil - level.maptime);
		bool endless = holding && !adrOn && !timed;
		if (hl > 0 || endless)
		{
			// the depth when the hold ends: the deepest asked for, unless the ease in cannot reach it by then
			double d = 1.0;
			if (on) d = Depth();
			if (holdEnd > level.maptime) d = min(d, pulseDepth);
			if (dodge) d = min(d, DodgeDepth());
			double rin = RampIn() * TICRATE;
			double atEnd = (rin > 0.001 && !endless) ? max(d, scale - hl / rin) : d;
			atEnd = min(atEnd, max(scale, d));
			cdLeft = hl + (1.0 - atEnd) * rampOut;
		}
		else
		{
			cdLeft = (1.0 - scale) * rampOut;
			if (scale >= 0.9999 || cdLeft <= 0.0) { CountdownEnd("real time"); return; }
		}
		double endAt = level.maptime + hl;
		// a fresh start or refill (cdTotal 0), an endless hold (always full), or a hold that now ends later (by more than the
		// tic a ms-to-tic rounding can move it) fills the bar to the time left
		if (cdTotal <= 0 || endless) cdTotal = max(cdLeft, 1.0);
		else if (hl > 0 && cdEndAt > 0 && endAt > cdEndAt + 1.0)
		{
			cdTotal = max(cdLeft, 1.0);
			cdRefillTic = level.maptime;
			Log(pulseSrc, String.Format("countdown bar: refilled, %.1f s to real time", cdLeft / TICRATE));
		}
		cdTotal = max(cdTotal, cdLeft);
		cdEndAt = hl > 0 ? endAt : 0;
	}

	// ---- SHOOTDODGE AND "SLOW ME TOO" (owner 2026-11-03: "it should work like this" -- Xortts' Bullet Time X) --------
	// Bullet Time X's dodge: a key forces a jump, time slows while you are off the floor and comes back when you land;
	// and the player's OWN movement is divided along with the world's. Here: netevent rsqsm_dodge (KEYCONF "Shootdodge")
	// -> Dodges(), in WorldTick after the engine's player think of that tic (so the no-momentum VR move, which zeroes a
	// grounded player's velocity every tic, cannot eat the leap on the tic it is made): the engine's own jump (CheckJump,
	// its sound) plus a thrust the way the stick points (rsqsm_dodge_leap; forward with the stick centred) -> the clock
	// heads for rsqsm_dodge_depth until he is on the ground again (player.onground), dead, out of adrenaline, or 6 s pass.
	// Your own movement is slowed through a dodge whatever Slow Me Too says (that is the dive), by rsqsm_dodge_me of the
	// world's slowing: at the world's full 10% a jump would hang ten times as long (measured headless 11-03: 5.2 s in
	// the air), so the default is half (k = 0.1 ^ 0.5 = 0.32: a dive of about 1.7 s, Max Payne's).
	// YOUR OWN MOVEMENT (rsqsm_me "Slow Me Too", rsqsm_me_ratio): the engine's MovePlayer resets the pawn's Speed every
	// tic and, without vr_momentum, zeroes his velocity on the ground and thrusts the whole step anew, so nothing set on
	// the pawn survives it. SlowMe instead scales what that tic PRODUCED, in WorldTick, before the pawn moves:
	//   on the ground without momentum   the step the engine just thrust is scaled by k;
	//   with momentum, or in the air     the thrust it just added is scaled; what he already carried (last tic's
	//                                    velocity, less the floor's friction) is rescaled only when k changes;
	//   vertically                       his velocity by k and his gravity by k squared, a slowed trajectory (the rule
	//                                    the clock applies to everything else); a jump the engine or the dodge just
	//                                    added is converted on the tic it happens.
	// k = the clock's factor ^ rsqsm_me_ratio (1: as slow as the world; 0.5: half as slowed; 0: not at all). Head and
	// hands are tracked and never slowed. Everything is put back when the clock is at full speed (MeRestore).
	const DODGE_MAX_TICS = 6 * TICRATE;
	const BURST_TICS = 8;
	double dodgeBurst[MAXPLAYERS];
	double DodgeDepth() { return clamp(rsqsm_dodge_depth, 0.05, 0.95); }
	bool DodgeOn() { for (int n = 0; n < MAXPLAYERS; n++) if (dodgeTic[n] > 0) return true; return false; }
	// CRISIS DIVE AIR TIME (owner 2026-11-27: "make the dive last longer, not in distance, but time in air, i want more time
	// to shoot"): Crisis Dive Air Time (rsqsm_dodge_air, 1 to 3, default 1.5) divides the dive's own factor k in SlowMe, so
	// the whole flight, up and across, plays that many times slower: the same arc at the same height, that many times as
	// long in the air; 1 is the dive as it was. Played slower, the start's ease, the burst's bleed and the landing fall on
	// other tics, which alone moves the landing a few units (352 where it was 355, at 1.5), so DiveReach scales the leap's
	// horizontal speed to land where Air Time 1 lands on flat ground: both flights flown here tic by tic as Dodges, SlowMe
	// and the engine fly them (friction on the take-off tic, gravity from the next, the engine's cap of 30 a tic on each
	// axis). Worked out from the code (flat ground, stick centred, defaults): 69 tics in the air and 355.3 units at 1, 103
	// tics at 1.5, 208 at 3 (the 6 s end is 210), every one landing at 355.3. Exact to a unit while Leap >= Burst and
	// Leap + Burst <= 33. Code only: not compiled here, not run on the rig.
	double DiveAir() { return clamp(rsqsm_dodge_air, 1.0, 3.0); }
	const DIVE_MAXMOVE = 30.0;
	// one dive from its leap tic over flat ground at Air Time m: the clock easing from s toward d, Hang dr, the leap tic's
	// speeds before SlowMe (vz up, sp across), its burst, the floor's friction, gravity g and the speed cap; answers the
	// distance across to the tic it touches down (or the 6 s end)
	static double DiveRun(double m, double s, double d, double rin, double rout, double dr, double vz, double sp,
		double burst, double fric, double g, double cap)
	{
		double z = 0, x = 0, was = 1, gr = g, meV = sp;
		for (int t = 0; t < DODGE_MAX_TICS; t++)
		{
			// Dodges: the burst bleeds off
			if (t >= 1 && t <= BURST_TICS && burst > 0 && sp > 0.5) sp -= min(sp, burst / BURST_TICS);
			// WorldTick: the clock eases toward d
			if (s != d)
			{
				double secs = d < s ? rin : rout;
				double st = secs <= 0.001 ? 1.0 : 1.0 / (secs * TICRATE);
				s = abs(d - s) <= st ? d : s + (d > s ? st : -st);
			}
			// SlowMe: the dive's own factor
			double k = 1.0;
			if (s < 0.9999) { if (dr > 0) k = s ** dr; k /= m; }
			if (k >= 0.9999)
			{
				if (was < 0.9999) { gr = g; vz /= was; if (t > 0) sp /= was; }
				was = 1;
			}
			else
			{
				if (t == 0) { sp *= k; vz *= k; }
				else { sp = meV * (k / was) + (sp - meV) * k; if (abs(k - was) > 0.0001) vz *= k / was; }
				gr = g * k * k;
				was = k;
			}
			meV = sp;
			// the engine: the cap, the move, the floor's friction on the take-off tic, gravity once off the floor
			sp = min(sp, cap);
			x += sp;
			if (t == 0) sp *= fric;
			else vz -= gr;
			z += vz;
			if (z <= 0) return x;
		}
		return x;
	}
	// the leap's horizontal speed times this, at the leap (Dodges): 1 at Air Time 1
	private double DiveReach(PlayerPawn pmo, double burst)
	{
		double m = DiveAir();
		double sp = pmo.vel.xy.Length();
		if (m <= 1.0001 || sp < 0.5) return 1.0;
		double d = min(target, DodgeDepth());
		double dr = clamp(rsqsm_dodge_me, 0.0, 1.0);
		double fric, mf;
		[fric, mf] = pmo.GetFriction();
		double g = level.gravity * pmo.CurSector.gravity * pmo.Gravity * 0.00125;
		Vector2 u = pmo.vel.xy / sp;
		double cap = DIVE_MAXMOVE / max(abs(u.x), abs(u.y));
		double want = DiveRun(1.0, scale, d, RampIn(), RampOut(), dr, pmo.vel.z, sp, burst, fric, g, cap);
		double f = 1.0;
		for (int i = 0; i < 6; i++)
		{
			double got = DiveRun(m, scale, d, RampIn(), RampOut(), dr, pmo.vel.z, sp * f, burst * f, fric, g, cap);
			if (got <= 0 || abs(got - want) < 0.05) break;
			f = clamp(f * want / got, 0.25, 4.0);
		}
		return f;
	}
	private void Dodges()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			bool pend = dodgePend[n];
			dodgePend[n] = false;
			if (!playeringame[n] || !players[n].mo) { dodgeTic[n] = 0; continue; }
			let p = players[n];
			let pmo = p.mo;
			if (dodgeTic[n] > 0)
			{
				int age = level.maptime - dodgeTic[n];
				if (pmo.health <= 0 || age >= DODGE_MAX_TICS || (age >= 2 && p.onground))
				{
					Log("shootdodge", pmo.health <= 0 ? "ended: dead" : age >= DODGE_MAX_TICS ? "ended: 6 s" : "landed");
					dodgeTic[n] = 0;
				}
				// the start's burst bleeds off over BURST_TICS, leaving the leap's own speed for the rest of the arc
				else if (age >= 1 && age <= BURST_TICS && dodgeBurst[n] > 0)
				{
					double sp = pmo.vel.xy.Length();
					if (sp > 0.5) pmo.vel.xy -= pmo.vel.xy / sp * min(sp, dodgeBurst[n] / BURST_TICS);
				}
				continue;
			}
			if (!pend) continue;
			if (StoodDown()) { Log("shootdodge", "refused: stood down (another slow-motion mod)"); continue; }
			if (!CatOn(CAT_DODGE, n)) { Log("shootdodge", "refused: its switch is off (Crisis Dive)"); continue; }
			// A LOW HEAD IS NOT A CROUCH BUTTON (owner 2026-12-15 06:29: "why did you disable crisis dive? nothing happens
			// when i press the button"). The engine's own jump is refused while the crouch factor is under 0.75 (qzdoom.pk3
			// player.zs CheckJump), so the dive was too, here and again in the leap's CheckJump. With natural crouch on (RSQ
			// Controls sets vr_crouch_use_button false) that factor is the headset's height over the standing height: his
			// own log read 0.70, and every dive was refused as "not standing on the ground". Now only a crouch BUTTON held
			// refuses; a low head dives, and the leap makes the jump the engine would refuse (below).
			bool low = p.crouchfactor < 0.75;
			if (pmo.health <= 0 || !p.onground || (low && (p.cmd.buttons & BT_CROUCH)) || pmo.waterlevel >= 2 || !level.IsJumpingAllowed())
			{
				// the same refusal cue as a dive refused for adrenaline (FINDINGS 2026-11-27 SlowMo F2: it said nothing)
				if (pmo.health > 0) { RSQSM_Buzz.Start(pmo, 0, 0.25, 3); pmo.A_StartSound("*usefail", CHAN_AUTO, CHANF_LOCAL, 0.6); }
				Log("shootdodge", "refused: not standing on the ground (or no jumping here)");
				continue;
			}
			if ((rsqsm_adrenaline ? 1.0 : 0.0) != 0 && adr < rsqsm_adr_min)
			{
				RSQSM_Buzz.Start(pmo, 0, 0.25, 3);
				pmo.A_StartSound("*usefail", CHAN_AUTO, CHANF_LOCAL, 0.6);
				Log("shootdodge", "refused: not enough adrenaline");
				continue;
			}
			// THE LEAP: the engine's own jump, then a thrust the way the stick points (forward if it is centred)
			p.cmd.buttons |= BT_JUMP;
			p.jumpTics = 0;
			if (!low) pmo.CheckJump();
			else
			{
				// the engine's jump, made here (CheckJump's own lines: JumpZ, the best PowerHighJump, jumpTics -1)
				double jv = pmo.JumpZ * 35.0 / TICRATE;
				double jf = 0;
				for (let hi = pmo.Inv; hi; hi = hi.Inv) { let hj = PowerHighJump(hi); if (hj && hj.Strength > jf) jf = hj.Strength; }
				if (jf > 0) jv *= jf;
				pmo.Vel.Z += jv;
				pmo.bOnMobj = false;
				p.jumpTics = -1;
				pmo.A_StartSound("*jump", CHAN_BODY);
			}
			double a = pmo.angle;
			Vector2 fwd = (cos(a), sin(a)), right = (sin(a), -cos(a));
			Vector2 st = (p.cmd.forwardmove, p.cmd.sidemove);
			Vector2 dir = st.Length() > 1 ? (fwd * st.x + right * st.y).Unit() : fwd;
			// MAX PAYNE, NOT MAX LAME (owner 11-12 14:11: "our crisis dive needs to be longer, and more of an arc over
			// distance with more oomph at the start"): a faster leap (16 units a tic, was 12), LIFT on top of the jump for a
			// higher, longer arc (Dive Lift, rsqsm_dodge_lift, 3: about 22 tics in the air where the jump alone gave 16),
			// and a BURST at the start that bleeds off over BURST_TICS (Dive Burst, rsqsm_dodge_burst, 8). About 10 m where
			// it was 5.5. Code only: loads, not run on the rig.
			double leap = clamp(rsqsm_dodge_leap, 0.0, 40.0);
			double burst = clamp(rsqsm_dodge_burst, 0.0, 30.0);
			pmo.vel.xy += dir * (leap + burst);
			pmo.vel.z += clamp(rsqsm_dodge_lift, 0.0, 12.0);
			// AIR TIME (DiveAir, above): the slower flight's horizontal speed, so it lands where Air Time 1 lands
			double reach = DiveReach(pmo, burst);
			pmo.vel.xy *= reach;
			dodgeBurst[n] = burst * reach;
			dodgeTic[n] = level.maptime;
			CountdownStart("shootdodge", true);
			SetCdAuto(false);
			cdCause = CauseWord("shootdodge");
			pmo.A_StartSound("rsqsm/in", CHAN_AUTO, 0, 0.8);
			RSQSM_Buzz.Start(pmo, 0, 0.6, 8);
			RSQSM_Buzz.Start(pmo, 1, 0.6, 8);
			Log("shootdodge", String.Format("leap %.0f units a tic the way the stick points, world to %d%%, air time x%.1f (reach x%.3f)",
				leap, int(DodgeDepth() * 100 + 0.5), DiveAir(), reach));
		}
	}
	private void SlowMe()
	{
		bool momentum = true;
		let mc = RSQSM_CvKeep.Find("vr_momentum");
		if (mc) momentum = mc.GetInt() != 0;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) { meK[n] = 1; continue; }
			// Slow Me Too Strength is a USER cvar: read it per player (C9, 11-16: Cv() asked with no player, which
			// answers null for a user cvar, so the slider never moved anything and you were always slowed 1:1)
			double ratio = clamp(CvWho("rsqsm_me_ratio", n, 1.0), 0.0, 1.0);
			let p = players[n];
			let pmo = p.mo;
			double k = 1.0;
			if (scale < 0.9999 && !StoodDown())
			{
				// a dive: Hang's share of the world's slowing, then Air Time's (DiveAir) further slowing of the whole flight
				if (dodgeTic[n] > 0) { double dr = clamp(rsqsm_dodge_me, 0.0, 1.0); if (dr > 0) k = scale ** dr; k /= DiveAir(); }
				else if (CvWho("rsqsm_me", n, 1) != 0 && ratio > 0) k = scale ** ratio;
			}
			if (level.maptime < freeUntil[n]) k = 1.0;   // smoking: full speed (Tactical Rig asked, above)
			if (level.maptime < g2FreeUntil[n]) k = 1.0; // Grapple 2.0's fling (RSQSM_Service "g2.fullspeed", G2Free below)
			let dn = RSQSM_Down.Get();
			// DOWN: never slowed by the clock (the crawl is its own, down.zs Crawl), EXCEPT the fall itself (owner 11-09 17:44:
			// going down is a slow-mo moment): his own speed eases from a fifth back to full over the drop (down.zs DropK)
			if (dn && dn.IsDown(n)) k = dn.DropK(n);
			double was = (meK[n] <= 0 || meK[n] > 1) ? 1.0 : meK[n];
			if (k >= 0.9999)
			{
				if (was < 0.9999) MeRestore(n);
				meVx[n] = pmo.vel.x; meVy[n] = pmo.vel.y;
				continue;
			}
			if (was >= 0.9999) meGrav[n] = pmo.Gravity;   // the first slowed tic: remember his gravity
			// HORIZONTAL
			bool fresh = !momentum && p.onground && !p.keepmomentum;
			if (fresh) pmo.vel.xy *= k;
			else
			{
				double fric, mf;
				[fric, mf] = pmo.GetFriction();
				Vector2 kept = (meVx[n], meVy[n]) * (p.onground ? fric : 1.0) * (k / was);
				Vector2 thrust = pmo.vel.xy - (meVx[n], meVy[n]) * (p.onground ? fric : 1.0);
				pmo.vel.xy = kept + thrust * k;
			}
			// VERTICAL: a jump made this tic (CheckJump leaves jumpTics at -1) is converted whole; else what is in
			// flight is rescaled when the factor moves
			if (p.jumpTics == -1) pmo.vel.z *= k;
			else if (abs(k - was) > 0.0001) pmo.vel.z *= k / was;
			pmo.Gravity = meGrav[n] * k * k;
			meK[n] = k;
			meVx[n] = pmo.vel.x; meVy[n] = pmo.vel.y;
		}
	}
	// his gravity back, his flight at full time
	private void MeRestore(int n)
	{
		if (n < 0 || n >= MAXPLAYERS) return;
		double was = (meK[n] <= 0 || meK[n] > 1) ? 1.0 : meK[n];
		if (was < 0.9999 && playeringame[n] && players[n].mo)
		{
			let pmo = players[n].mo;
			if (meGrav[n] > 0) pmo.Gravity = meGrav[n];
			pmo.vel.z /= was;
			if (!players[n].onground) pmo.vel.xy /= was;   // (a grounded player's step is the engine's again next tic)
		}
		meK[n] = 1;
	}

	// ---- SM2 close calls (owner's QoL option, rsqsm_closecall; automatic) ------------------------
	// A rocket or fireball about to hit a player up close sets off a short pulse, so he can step aside.
	// "About to hit": its path relative to him (its velocity minus his) passes within his radius + its
	// radius + 8 units of his body's axis, between his feet and head, within CC_TICS tics, and it is
	// within CC_RANGE now. A rocket or fireball, not a bullet: a missile not fired by a player whose
	// full-speed Speed is under 40 (Brutal Doom's MonsterTracer bullets fly at 50, its imp fireball
	// FireBall_ at 16 and the rocket at 20: parsed from brutal22test6 Tracers.dec, Imps.dec,
	// Explosives.dec); this mod's own rounds never count. Each missile sets it off once.
	// THE WATCH LIST IS FED BY THE SPAWN EVENT, not a blockmap search: a projectile is +NOBLOCKMAP (the
	// Projectile flag set), so BlockThingsIterator never finds one (measured on the rig: an imp fireball
	// flown straight at the pawn set nothing off through it).
	const CC_TICS = 14;
	const CC_RANGE = 400;
	private Array<Actor> ccWatch;
	void WatchCloseCall(Actor m)
	{
		if (!m || !m.bMISSILE || m is "RSQSM_Round" || (rsqsm_closecall ? 1.0 : 0.0) == 0) return;
		if (GetDefaultByType(m.GetClass()).Speed >= 40) return;
		ccWatch.Push(m);
	}
	private void CloseCalls()
	{
		if (ccWatch.Size() == 0) return;
		bool want = !on && (rsqsm_closecall ? 1.0 : 0.0) != 0;
		for (int i = ccWatch.Size() - 1; i >= 0; i--)
		{
			Actor m = ccWatch[i];
			if (!want || !m || m.bDestroyed || !m.bMISSILE || m.InStateSequence(m.CurState, m.FindState("Death"))) { ccWatch.Delete(i); continue; }
			if (m.target && m.target.player) continue;
			for (int p = 0; p < MAXPLAYERS; p++)
			{
				if (!playeringame[p] || !players[p].mo || players[p].mo.health <= 0) continue;
				let mo = players[p].mo;
				if (m == mo) continue;
				Vector3 d = level.Vec3Diff(m.pos, mo.pos);       // from the missile to his feet
				Vector3 v = m.vel - mo.vel;
				double vv = v.xy dot v.xy;
				if (vv < 0.01 || d.xy.Length() > CC_RANGE) continue;
				double t = (d.xy dot v.xy) / vv;                  // tics to its closest pass, flat
				if (t < 0 || t > CC_TICS) continue;
				double miss = (d.xy - v.xy * t).Length();
				double z = m.pos.z + v.z * t - mo.pos.z;           // its height over his feet then
				if (miss > mo.radius + m.radius + 8 || z < -m.height || z > mo.height + 8) continue;
				ccWatch.Delete(i);
				int ms = int(clamp(double(rsqsm_closecall_ms), 100, 5000));
				Trigger("closecall", CAT_CLOSECALL, ms, Depth(), true, p);
				Dev(String.Format("RSQ_SlowMo: close call at tic %d, %s %.1f tics from player %d (passes %.0f units off)",
					level.maptime, m.GetClassName(), t, p, miss));
				break;
			}
		}
	}

	static void Dev(String s)
	{
		if (developer >= 1) Console.Printf("%s", s);
	}
	// ---- every tic ---------------------------------------------------------------------
	private void SmTickOwn()
	{
		GbRefresh();
		curDepth = Depth();
		LocalGesture();
		if (StoodDown()) return;
		HeavyHits();             // last tic's hits, against the snapshots taken at the end of last tic's WorldTick
		ResolvePulses();
		CloseCalls();

		// SLOW MOTION LENGTH: with Adrenaline off, the held slow motion lets go by itself when its time is up
		if (on && heldUntil > 0 && (rsqsm_adrenaline ? 1.0 : 0.0) == 0 && level.maptime >= heldUntil) Aim(false, heldWho, "length");
		// THE SMOKE KEEPS ITS TIME (owner 11-11): only death and DOWN end it
		SmokeKeep();
		// Where the clock is heading: the toggle, then a pulse, then full speed.
		if (on) target = Depth();
		else if (pulseUntil > 0)
		{
			if (level.maptime < pulseUntil) target = pulseDepth;
			else { pulseUntil = 0; target = 1; }
		}
		else target = 1;
		// a shootdodge in flight pulls the clock to its own depth, under whatever else asks
		Dodges();
		if (DodgeOn()) target = min(target, DodgeDepth());
		// DOWN (down.zs, owner 11-06): while any player is DOWN the world goes to the deepest speed, under whatever else asks
		let dn = RSQSM_Down.Get();
		if (dn && dn.AnyOn()) target = min(target, RSQSM_Down.DEPTH);

		// Ease, never snap: each ramp is the time to cross the whole way.
		if (scale != target)
		{
			double secs = (target < scale) ? RampIn() : RampOut();
			if (secs <= 0.001) scale = target;
			else
			{
				double step = 1.0 / (secs * TICRATE);
				if (abs(target - scale) <= step) scale = target;
				else scale += (target > scale) ? step : -step;
			}
		}

		Adrenaline();
		Reloads();
		Blasts();
		BarrelCues();
		SlowMe();
		CountdownTick();
		HeavySnap();             // his vertical speed and armour now, for the next tic's hits

		bool running = Active();
		if (!running && act.Size() == 0) return;
		Refresh();
		IndexCheck();
		// (performance 2026-12-14: the first look once per slow motion, not every tic the list is empty -- an empty list in
		// a quiet corner walked every thinker in the level each tic; the 17-tic look finds what comes into range after)
		bool gat = running && (!looked || level.maptime % 17 == 0);
		if (holes > 0 && (gat || holes * 4 > act.Size() || act.Size() >= MAXSCAN)) Compact();
		if (running && !looked) { looked = true; Gather(); }     // the first look of this slow motion; after it FarSlice finds what comes in
		else if (running) FarSlice();
		Process();
		// the walkers' steps are spread by a thinker that runs after the actors (smooth.zs)
		if (running && (RSQSM_CvKeep.Find('rsqsm_smooth').GetBool() ? 1.0 : 0.0) != 0) smooth = RSQSM_Smooth.Ensure(smooth);
		if (!running) ClearAll();     // back at full speed and every actor restored
	}

	// ---- who is slowed ---------------------------------------------------------------------
	private void Refresh()
	{
		if (cvTic == level.maptime) return;
		cvTic = level.maptime;
		double r = rsqsm_radius;
		cvRadius2 = r * r;
		cvDepth = Depth();
		cvRoundBase = max(1.0, rsqsm_round_speed) / cvDepth;
		cvSlowOwn = (rsqsm_slow_own ? 1.0 : 0.0) != 0;
	}

	private transient Map<Name, int> byClass;   // 1 real time by name, 2 not, 3 real time while alive (0 unknown)

	// WHICH OF THE SERIES' OWN ACTORS SLOW WITH THE WORLD (owner 2026-11-16 05:27: "how can we slow down our explosions when
	// there is slowdown? the barrels don't really last long whereas bd22 barrels do"; the fix approved 05:33).
	// THE RULE: an actor of the series (a class named RSQ*, UBQS*, SSQ*) runs in real time -- it is something the player
	// carries, wears or aims (the grab and its beam, the rig's props, the shield, the saber, the whip, the hands, the HUD
	// things in the world) -- UNLESS it is one of the series' WORLD EFFECTS listed here: a blast, a spark, a fire, put down
	// in the level and left there. Those slow like any other actor (Brutal Doom's own blasts already did). A class listed
	// takes every class under it; the nearest listed name up the class's parent chain decides (so a KEEP under a SLOW wins).
	//   SLOW        state-driven world effects: SlowMo stretches their states and scales their motion, as it does
	//               Brutal Doom's. Only state-driven ones belong here: an effect that keeps its own clock in a Tick() or
	//               DoEffect() (counts its own age, life or fuse every tic) cannot be stretched from outside -- it must ask
	//               RSQSM_Service "scale" itself and stay off this list, as RSQ Grenade's barrel and blast players do
	//               (barrel.zs, explosions.zs RSQGN_Clock) and its thrown grenade always has.
	//   DIES_SLOW   real time while it lives (whole, the player can pick it up and carry it: Distance Grab, Melee's uppercut),
	//               the world's from the moment it dies (its death sequence and blast slow like Brutal Doom's barrel): RSQ
	//               Grenade's barrel (and Grapple 2.0's Neon Crescent spike, a barrel that is spawned dead).
	//   KEEP        real time under a SLOW class: RSQ Melee's dizzy stars ride a stunned monster on their own clock.
	// Decided ONCE per class (cached in byClass): the runtime audit (10-27) measured string work per actor per gather at
	// 0.6 ms/tic on BD gore maps; this walks a class's parents once, then it is one map lookup.
	// Own clocks that ask "scale" themselves (11-16 06:15): RSQ Melee's RSQML_Ring and RSQML_PixelWave (RSQML_Clock), the
	// saber's UBQS_FX (UBQS_Clock; its glows and the Force hand's cue stay real time), RSQ Grapple's RSQGR_Fx particles
	// (made slowed), RSQ FlashFlare's RSQFF_OnFire (the burn). Not listed, so still real time: the rig's cigarette smoke
	// and embers, the shield's block flashes (on the shield's face), the weapon sets' (GNRC / WoS Reloaded) effects.
	static int SeriesRule(class<Object> cls)
	{
		static const Name SLOW[] = {
			// RSQ Grenade (blast.zs, kinds.zs, explosions.zs, hand.zs): the original blast and its flares, embers, shrapnel,
			// smoke and flames; the kinds' own art (small and big blasts, frost, flames, smoke puffs, bloom, haze); the crowd's
			// white pop; the grenade gone off in the hand
			'RSQGN_Blast', 'RSQGN_BlastKaboom', 'RSQGN_BlastFlareBase', 'RSQGN_BlastEmber', 'RSQGN_BlastSmoke',
			'RSQGN_BlastSmokeColumn', 'RSQGN_BlastFlames', 'RSQGN_FxBase', 'RSQGN_GibFlash', 'RSQGN_HandBlast',
			// RSQ Melee (sparks.zs): every hit spark, burst and dust puff on what was hit
			'RSQML_Spark',
			// RSQ Grapple (claw.zs): Grapple 2.0's spike fire on the floor
			'RSQGR_Fire',
			// RSQ ShieldSaw (props.zs): the bash's burst, on the body that was bashed
			'SSQ_BashHit'
		};
		static const Name DIES_SLOW[] = { 'RSQGN_Barrel' };
		static const Name KEEP[] = { 'RSQML_Dizzy' };
		for (class<Object> c = cls; c; c = c.GetParentClass())
		{
			Name n = c.GetClassName();
			for (int i = 0; i < KEEP.Size(); i++) if (n == KEEP[i]) return 1;
			for (int i = 0; i < DIES_SLOW.Size(); i++) if (n == DIES_SLOW[i]) return 3;
			for (int i = 0; i < SLOW.Size(); i++) if (n == SLOW[i]) return 2;
		}
		return 1;
	}

	// the class's answer, cached: 1 real time, 2 slows, 3 real time while alive
	int ClassRule(Actor a)
	{
		Name cn = a.GetClassName();
		int known = byClass.GetIfExists(cn);
		if (known == 0)
		{
			String n = a.GetClassName();
			n = n.MakeLower();
			bool series = n.Left(11) != "rsqsm_round" && (n.Left(3) == "rsq" || n.Left(4) == "ubqs" || n.Left(3) == "ssq");
			known = series ? SeriesRule(a.GetClass()) : 2;
			byClass.Insert(cn, known);
		}
		return known;
	}

	bool RealTime(Actor a)
	{
		if (!a || a.player) return true;
		if (a is "Inventory" && Inventory(a).Owner) return true;
		if (a.bDORMANT) return true;
		// The series' own actors run in real time, except its world effects (SeriesRule above), decided by class name ONCE
		// per class (the runtime audit, 10-27: the string work per actor per gather cost 0.6 ms/tic on BD gore maps).
		int known = ClassRule(a);
		if (known == 1) return true;
		if (known == 3 && a.health > 0) return true;
		// Your own missiles, when that is switched off -- and ALWAYS while you are DOWN (v3, owner 11-07: "your own shots fly at
		// normal speed", SlowMo's own-rockets-slow forced off for the downed player). Every player projectile whose shooter
		// (target) is the downed player: rockets, plasma, and Brutal Doom's own bullet tracers (its DecorativeTracer beside the
		// rifle's hitscan; a hitscan is instant anyway).
		if (a.bMISSILE && a.target && a.target.player)
		{
			if (!cvSlowOwn) return true;
			let dn = RSQSM_Down.Get();
			int sn = a.target.PlayerNumber();
			if (dn && dn.IsDown(sn)) return true;
			// WHILE SMOKING (owner 2026-11-09 21:52: "all shots full speed while smoking"): the smoker's shots fly at full
			// speed for as long as he does (freeUntil, Move at Full Speed While Smoking)
			if (sn >= 0 && sn < MAXPLAYERS && level.maptime < freeUntil[sn]) return true;
		}
		return false;
	}

	// THE PLAYERS' PLACES FOR ONE PASS OVER THE LIST (performance, 2026-11-27). Process asks NearAPlayer for every slowed
	// actor every tic (once or twice each, through FactorFor), and Gather for every actor in the level: each ask walked all
	// MAXPLAYERS slots. During those two passes no player moves (they only write the slowed things' velocity, tics, gravity
	// and the lists; nothing in them spawns or moves a player), so the players in the game and their places are read once
	// at the start of the pass and the same distances are taken against them, in the same order: the same answer for every
	// actor. Off (npOn false) everywhere else, where a player may have moved since (a spawn, a hitscan, the walkers).
	private transient bool npOn;
	private transient int npN;
	private transient double npX[MAXPLAYERS], npY[MAXPLAYERS], npZ[MAXPLAYERS];
	private void NearSnap()
	{
		npN = 0;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			Vector3 pp = players[p].mo.pos;
			npX[npN] = pp.x; npY[npN] = pp.y; npZ[npN] = pp.z;
			npC[npN] = cos(players[p].mo.angle); npS[npN] = sin(players[p].mo.angle); npMo[npN] = players[p].mo;
			npN++;
		}
		npOn = true;
	}

	bool NearAPlayer(Actor a)
	{
		if (npOn)
		{
			for (int i = 0; i < npN; i++)
			{
				Vector3 d = level.Vec3Diff((npX[i], npY[i], npZ[i]), a.pos);
				if (d dot d <= cvRadius2) return true;
			}
			return false;
		}
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			Vector3 d = level.Vec3Diff(players[p].mo.pos, a.pos);
			if (d dot d <= cvRadius2) return true;
		}
		return false;
	}

	// SPAWNED: WorldThingSpawned comes from PostBeginPlay, just before the thing's first
	// tic -- after whoever spawned it has set its velocity (dthinker.cpp, p_mobj.cpp). So
	// its velocity, Speed and gravity are final and are all scaled now, before it ever
	// moves at full speed. A round arrives already slowed (it sets preFactor).
	// known: the caller has already made sure it is not listed (Gather), so the list is not searched.
	// listTic: the maptime something was last listed by a scan or a death (not a spawn), for the search below.
	int listTic;
	void Consider(Actor a, bool spawned, bool known = false)
	{
		if (RealTime(a)) return;
		if (act.Size() >= MAXSCAN) return;
		// Once only: a thing spawned before this tic's scan is found by the scan AND by the spawn
		// hook. Twice listed, each copy took the other's stretch for a new state, so its tics grew
		// 16x a tic until it froze, and its pushes were scaled twice.
		// THE SPAWN HOOK SEARCHES ONLY ON A TIC SOMETHING ELSE LISTED (performance, 2026-11-27: about 40 spawns a tic in a
		// fight, each searching up to 4000 entries). The spawn event comes with the thing's first tick, in the same tic it
		// was made (the engine's fresh-thinker pass), so the only listings that can already hold it are this tic's scan or
		// death listing (listTic); a spawn listing never meets the same thing twice. Test-only comparator:
		// scratchpad agents/sabersm/consider_comparator.zs.
		if (!known && (!spawned || listTic == level.maptime) && act.Find(a) < act.Size()) return;
		if (!spawned) listTic = level.maptime;
		IndexCheck();
		int i = act.Size();
		double f = spawned ? FactorFor(a, a.Speed) : 1.0;
		double pre = 1.0;
		let rnd = RSQSM_Round(a);
		if (rnd && rnd.preFactor > 0) { pre = rnd.preFactor; f = pre; }
		act.Push(a);
		fac.Push(f);
		baseGrav.Push(a.Gravity);
		baseSpeed.Push(rnd && rnd.preFactor > 0 ? rnd.baseSpeed : a.Speed);
		carry.Push(0);
		lastState.Push(spawned ? null : a.CurState);   // a new thing's first state is stretched at the first look
		lastTics.Push(a.tics);
		if (spawned && f < 0.9999 && pre == 1.0)
		{
			a.vel *= f;
			if (a.bMISSILE) a.Speed = baseSpeed[i] * f;
			a.Gravity = baseGrav[i] * f * f;
		}
		lvx.Push(a.vel.x); lvy.Push(a.vel.y); lvz.Push(a.vel.z);
		nap.Push(0); wk.Push(i);
	}

	// ---- the nap lists (RESTING THINGS NAP, above) -------------------------------------------
	// The index lists are transient: after a load (or a save from before the naps) they are rebuilt from nap.
	private void IndexCheck()
	{
		if (idxOk && nap.Size() == act.Size()) return;
		int n = act.Size();
		if (nap.Size() != n) { nap.Resize(n); for (int i = 0; i < n; i++) nap[i] = 0; }
		wk.Clear(); zz.Clear(); sp.Clear(); zzAt = 0; holes = 0;
		for (int i = 0; i < n; i++)
		{
			if (!act[i]) { holes++; continue; }
			if (nap[i] >= 2) sp.Push(i); else if (nap[i] == 1) zz.Push(i); else { nap[i] = 0; wk.Push(i); }
		}
		idxOk = true;
	}

	// The holes Drop left are closed up, the order kept (Gather walks `act` in the level's thinker order).
	private void Compact()
	{
		int n = act.Size(), w = 0;
		for (int i = 0; i < n; i++)
		{
			if (!act[i]) continue;
			if (w != i)
			{
				act[w] = act[i]; fac[w] = fac[i]; baseGrav[w] = baseGrav[i]; baseSpeed[w] = baseSpeed[i]; carry[w] = carry[i];
				lastState[w] = lastState[i]; lastTics[w] = lastTics[i]; lvx[w] = lvx[i]; lvy[w] = lvy[i]; lvz[w] = lvz[i];
				nap[w] = nap[i];
			}
			w++;
		}
		act.Resize(w); fac.Resize(w); baseGrav.Resize(w); baseSpeed.Resize(w); carry.Resize(w);
		lastState.Resize(w); lastTics.Resize(w); lvx.Resize(w); lvy.Resize(w); lvz.Resize(w); nap.Resize(w);
		idxOk = false;
		IndexCheck();
	}

	// awake again: back in the per-tic pass from this tic, where it was left (its factor, last state and count, velocity 0)
	private void RouseAt(int p)
	{
		int i = zz[p];
		nap[i] = 0;
		wk.Push(i);
		int last = zz.Size() - 1;
		zz[p] = zz[last];
		zz.Resize(last);
	}
	private void RouseAll()
	{
		for (int p = 0; p < zz.Size(); p++) { nap[zz[p]] = 0; wk.Push(zz[p]); }
		zz.Clear(); zzAt = 0;
		// the steppers too: awake at factor 1.0, so Process hands each the clock's factor this tic (or drops it)
		for (int p = 0; p < sp.Size(); p++)
		{
			int i = sp[p];
			Actor a = act[i];
			nap[i] = 0; wk.Push(i);
			if (a) { lastState[i] = a.CurState; lastTics[i] = a.tics; lvx[i] = a.vel.x; lvy[i] = a.vel.y; lvz[i] = a.vel.z; }
		}
		sp.Clear();
	}

	// ---- OUT OF SIGHT, THINGS STEP (see sp, above) ----
	// does entry i act on tic t: one tic in 1/scale, each entry on its own tics
	private bool StepActs(int i, int t) { return floor((t + 1 + i) * scale) > floor((t + i) * scale); }
	private bool StepMay(Actor a)
	{
		if (a.bMISSILE || a.bSKULLFLY) return false;
		if (a.bISMONSTER && a.health > 0 && a.health != a.SpawnHealth()) return false;
		return noStep.Size() == 0 || noStep.Find(a.GetClassName()) == noStep.Size();
	}
	// true: it glides (a player may see it, or it is out of the slowed range). ask: his line of sight is asked for a thing
	// inside his angle (false: it is taken as hidden still). Called inside a pass only (NearSnap's places).
	private bool StepJudge(Actor a, bool ask)
	{
		bool inRange = false;
		for (int p = 0; p < npN; p++)
		{
			Vector3 d = level.Vec3Diff((npX[p], npY[p], npZ[p]), a.pos);
			double d2 = d.x * d.x + d.y * d.y;
			if (d2 < STEP_NEAR * STEP_NEAR) return true;
			if (d2 + d.z * d.z > cvRadius2) continue;
			inRange = true;
			double c = d.x * npC[p] + d.y * npS[p];                      // how far along his view it lies
			if (c <= 0 || c * c < STEP_CONE * STEP_CONE * d2) continue;  // outside 75 degrees of where he looks
			if (ask && npMo[p] && npMo[p].CheckSight(a)) return true;
		}
		return !inRange;
	}
	// an awake entry, at its factor, goes to stepping: its own speed, gravity and frame length back (as Drop), then the counter
	private void StepIn(Actor a, int i)
	{
		double f = fac[i];
		if (f != 1.0 && f > 0)
		{
			double r = 1.0 / f;
			a.vel *= r;
			a.Gravity = baseGrav[i];
			if (a.tics > 0) a.tics = max(1, int(a.tics / r));
		}
		fac[i] = 1.0; carry[i] = 0;
		sp.Push(i);
		if (StepActs(i, level.maptime)) nap[i] = 2;
		else { nap[i] = 3; lvx[i] = a.pos.x; lvy[i] = a.pos.y; if (a.freezetics < 1) a.freezetics = 1; }
	}
	private void StepDel(int p)
	{
		int last = sp.Size() - 1;
		sp[p] = sp[last];
		sp.Resize(last);
	}
	// every tic the clock holds steady: each stepper sits this tic out or acts; one a player may see, one that may step no
	// more or one out of range goes back to the awake list at factor 1.0, where Process finds it this same tic
	private void StepPass(double follow, int pt)
	{
		int t = level.maptime;
		for (int p = sp.Size() - 1; p >= 0; p--)
		{
			int i = sp[p];
			Actor a = act[i];
			if (!a || a.bDestroyed) { act[i] = null; nap[i] = 0; holes++; StepDel(p); continue; }
			// told to sit last tic, and it is somewhere else: it has tic code of its own; its class steps no more
			if (nap[i] == 3 && (a.pos.x != lvx[i] || a.pos.y != lvy[i]) && noStep.Size() < 64) noStep.Push(a.GetClassName());
			bool acts = StepActs(i, t);
			if (!StepMay(a) || StepJudge(a, acts || ((t + i) & 3) == 0))
			{
				nap[i] = -1; wk.Push(i); StepDel(p);
				lastState[i] = a.CurState; lastTics[i] = a.tics;
				lvx[i] = a.vel.x; lvy[i] = a.vel.y; lvz[i] = a.vel.z;
				continue;
			}
			if (acts) nap[i] = 2;
			else { nap[i] = 3; lvx[i] = a.pos.x; lvy[i] = a.pos.y; if (a.freezetics < 1) a.freezetics = 1; }
			if (((pt + i) & PITCH_MASK) == 0 && a.IsActorPlayingSound(0)) Repitch(a, 1.0 - (1.0 - scale) * follow);
		}
	}
	// damage, death, revival: a napping thing wakes the same tic (its new state is stretched from its first look)
	void Rouse(Actor a)
	{
		if (!a || zz.Size() == 0) return;
		IndexCheck();
		int i = act.Find(a);
		if (i >= act.Size() || !nap[i]) return;
		int p = zz.Find(i);
		if (p < zz.Size()) RouseAt(p);
	}
	// a napper that something touched: it moved, its state or count changed, or it left the floor
	private bool Stirred(Actor a, int i)
	{
		return a.vel.x != 0 || a.vel.y != 0 || a.vel.z != 0 || a.CurState != lastState[i] || a.tics != lastTics[i]
			|| (!a.bNOGRAVITY && a.pos.z > a.floorz + 0.01) || a.isFrozen();
	}
	// the round-robin: every napper looked at within NAP_EVERY tics
	private void Sweep()
	{
		int n = zz.Size();
		if (n == 0) return;
		int budget = max(16, (n + NAP_EVERY - 1) / NAP_EVERY);
		for (int c = 0; c < budget && zz.Size() > 0; c++)
		{
			if (zzAt >= zz.Size()) zzAt = 0;
			int i = zz[zzAt];
			Actor a = act[i];
			if (!a || a.bDestroyed)
			{
				act[i] = null; nap[i] = 0; holes++;
				int last = zz.Size() - 1;
				zz[zzAt] = zz[last];
				zz.Resize(last);
				continue;
			}
			if (Stirred(a, i)) RouseAt(zzAt);
			else zzAt++;
		}
	}
	// may this settled entry nap (the settled test in Process has already passed)
	private static bool MayNap(Actor a)
	{
		return !a.bMISSILE && !(a.bISMONSTER && a.health > 0) && !a.isFrozen() && !a.bSKULLFLY && !a.IsActorPlayingSound(0);
	}

	// Things already in the world near a player (the first look, then every 17 tics for
	// what has come into range). Missiles spawned while it runs arrive through
	// WorldThingSpawned.
	//
	// IS IT LISTED ALREADY, WITHOUT SEARCHING THE LIST FOR EVERY ACTOR (that was n^2/2 compares: the
	// first look searched a growing list for each of up to 4000 actors, every later look searched
	// the whole list for each). The list is built in the order the iterator walks the level -- the
	// first look in that order, spawns in the order they first tick, which is the order the engine
	// appends them to its thinker list -- and Drop keeps the order. So the walk below steps through
	// `act` alongside the iterator: the next listed entry IS the actor, one compare. Only an actor
	// out of step (one that came into range at a later look, or that changed thinker list) is
	// searched for (the walk no longer jumps ahead to where it was found: 2026-12-12, see below). The answer is always exact --
	// "listed" only on a match, "not listed" only after a full search -- only the cost depends on
	// the order. On the first look nothing can be listed (each actor is walked once), so nothing is
	// searched at all. (A Map lookup was measured too: ZScript maps take only int or String keys
	// and an Actor has no number, so the key had to be its address formatted as text, and that cost
	// as much as the search it replaced: 1.6 ms against 1.5 at 3543 actors.)
	private void Gather()
	{
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		bool first = act.Size() == 0;
		int j = 0, n = act.Size();
		NearSnap();     // (performance, 2026-11-27: the players' places read once for the pass, NearAPlayer above)
		while ((a = Actor(it.Next())) && act.Size() < MAXSCAN)
		{
			if (!NearAPlayer(a) || RealTime(a)) { farQ.Push(a); continue; }     // the cheap distance test first; remembered for FarSlice
			if (!first)
			{
				// 2026-12-12 code read: the walk jumped to wherever a search found the actor. One actor listed late
				// (it came into range at a later look, a DIES_SLOW barrel listed on death, a dropped item) sits at the
				// END of `act` but EARLY in thinker order, so the jump put j at about n and every actor after it paid a
				// full Find: n^2 compares every 17 tics for the rest of a long slow. Now the walk looks a few entries
				// ahead (stale entries -- things that left range since the last Process -- are passed over there), and
				// an actor found only by the full search leaves j where it was. Still exact: "listed" only on a match,
				// "not listed" only after the full search; one out-of-step actor costs one Find.
				while (j < n && !act[j]) j++;                 // gone, dropped next Process
				bool hit = false;
				int wEnd = min(n, j + 8);
				for (int w = j; w < wEnd; w++)
				{
					if (act[w] == a) { j = w + 1; hit = true; break; }
				}
				if (hit) continue;
				if (act.Find(a) < act.Size()) continue;
			}
			Consider(a, false, true);
		}
		// the limit ended the walk early: what it did not reach is remembered too (FarSlice asks each whether it is
		// listed before it lists it)
		while (a) { farQ.Push(a); a = Actor(it.Next()); }
		npOn = false;
	}

	// A seventeenth of the known, unlisted things each tic: gone ones forgotten, one now in the bubble listed.
	private void FarSlice()
	{
		int n = farQ.Size();
		if (n == 0) return;
		NearSnap();
		int todo = (n + 16) / 17;
		bool tight = act.Size() >= MAXSCAN - FAR_TIGHT;
		while (todo-- > 0 && farQ.Size() > 0)
		{
			if (farAt >= farQ.Size()) farAt = 0;
			Actor a = farQ[farAt];
			bool forget = !a || a.bDestroyed;
			if (!forget && NearAPlayer(a) && !RealTime(a) && act.Size() < MAXSCAN && (!tight || NearHalf(a)))
			{
				Consider(a, false);        // (asks whether it is listed already: a thing can be here and on the list)
				forget = true;             // listed now, or was: Drop remembers it again if it leaves the list alive
			}
			if (forget)
			{
				int last = farQ.Size() - 1;
				farQ[farAt] = farQ[last];
				farQ.Resize(last);
			}
			else farAt++;
		}
		npOn = false;
	}
	// inside half the bubble's reach of a player (FarSlice, near the limit)
	private bool NearHalf(Actor a)
	{
		for (int i = 0; i < npN; i++)
		{
			Vector3 d = level.Vec3Diff((npX[i], npY[i], npZ[i]), a.pos);
			if (d dot d <= cvRadius2 * 0.25) return true;
		}
		return false;
	}

	// (performance 2026-11-27: this runs for every thing spawned -- about 40 a tic in a Brutal Doom fight -- so the settings
	// it asks are read once a tic, not once a spawn; WatchCloseCall and WatchBlast still check their own settings when called)
	private transient int spTic;
	private transient bool spCC, spBlast, spDown;
	private void SmSpawnedOwn(WorldEvent e)
	{
		if (!e.Thing) return;
		if (spTic != level.maptime + 1)
		{
			spTic = level.maptime + 1;
			spDown = StoodDown();
			spCC = (rsqsm_closecall ? 1.0 : 0.0) != 0;
			spBlast = (rsqsm_trig_grenade ? 1.0 : 0.0) != 0 || (rsqsm_trig_ou ? 1.0 : 0.0) != 0;
		}
		if (spDown) return;
		if (spCC && e.Thing.bMISSILE) WatchCloseCall(e.Thing);
		// (performance 2026-12-03: the class before WatchBlast's two settings, read by name, ~1.3 us on every spawn; only a
		// grenade's class is ever watched, and WatchBlast tests the same class again)
		if (spBlast && BlastKind(e.Thing) != 0) WatchBlast(e.Thing);
		if (Active())
		{
			Refresh();
			int had = act.Size();
			Consider(e.Thing, true);
			if (looked && act.Size() == had) farQ.Push(e.Thing);     // not taken on (a kind never slowed as it stands now, or the limit): remembered for FarSlice
		}
	}

	// The factor an actor wants: the clock near a player, full speed out of range.
	// A fast, small missile (a bullet fired as a projectile, Brutal Doom's way) is
	// slowed further, to the round speed, so it can be seen and dodged too.
	double FactorFor(Actor a, double base)
	{
		double s = scale;
		if (s >= 0.9999) return 1.0;
		Refresh();
		if (!NearAPlayer(a)) return 1.0;
		// ENEMY bullets only. Your own (Brutal Doom's rifle fires a DecorativeTracer at 140 beside its
		// hitscan) slow with the world like your rockets: at the round speed they crawled at a tenth of
		// full speed, long after the shot they show had landed (measured on the rig, bugfix pass 10-31:
		// your tracer 14 units a tic at world speed 0.25, where 35 is the world's).
		if (a.bMISSILE && a.radius <= 8 && !(a is "RSQSM_Round") && !(a.target && a.target.player) && base > cvRoundBase * 1.05)
		{
			double k = clamp((1.0 - s) / max(1.0 - cvDepth, 0.01), 0.0, 1.0);
			return s * (1.0 - k * (1.0 - cvRoundBase / base));
		}
		return s;
	}

	// A dodgeable round's speed at full time, so that at the set depth it flies at
	// rsqsm_round_speed.
	double RoundBase() { Refresh(); return cvRoundBase; }

	private void Process()
	{
		double follow = clamp(CvLocal("rsm_sound_follow", 1.0), 0.0, 1.0);
		int pt = ++pitchTick;
		bool wakes = (rsqsm_wakes ? 1.0 : 0.0) != 0;
		bool wakesView = (rsqsm_wakes_view ? 1.0 : 0.0) != 0;     // Wakes Only In View (InView, below)
		// the clock holding still at a slowed speed: only then may anything nap; any change wakes them all, so a ramp and
		// the way out work every entry as before (and restore every one)
		bool steady = scale == target && scale < 0.9999;
		bool stepOn = (rsqsm_unseen_step ? 1.0 : 0.0) != 0;     // Out Of Sight: Things Step (sp, above)
		if (!steady || (!stepOn && sp.Size())) { if (zz.Size() || sp.Size()) RouseAll(); }
		if (steady) Sweep();
		NearSnap();     // (performance, 2026-11-27: the players' places read once for the pass, NearAPlayer)
		stepJudged = 0;
		if (steady && stepOn && sp.Size()) StepPass(follow, pt);
		for (int k = wk.Size() - 1; k >= 0; k--)
		{
			int i = wk[k];
			Actor a = act[i];
			if (!a || a.bDestroyed)
			{
				Drop(i); Unwake(k);
				continue;
			}
			bool back = nap[i] < 0;      // came back from stepping this tic (StepPass): not asked again
			if (back) nap[i] = 0;
			// THE PITCH EVERY 4TH TIC, SPREAD (performance 2026-12-14): each entry still every 4th tic, a quarter of them each
			// tic, not all of them on one tic in four
			bool doPitch = ((pt + i) & PITCH_MASK) == 0;
			// (FactorFor for a non-missile, inline: Refresh ran this tic already)
			double want = a.bMISSILE ? FactorFor(a, baseSpeed[i]) : (scale >= 0.9999 ? 1.0 : (NearAPlayer(a) ? scale : 1.0));
			double f = fac[i];

			// A script that set its own gravity or speed since last tic (Brutal Doom's gibs
			// do, in their first state) is taken as the new base, not overwritten.
			if (abs(a.Gravity - baseGrav[i] * f * f) > 0.000001) baseGrav[i] = a.Gravity / (f * f);

			// SETTLED (performance 2026-12-14): a still thing (a landed gib, a casing, a parked actor) in the same state and
			// count as last tic, at its factor already: the push, state, factor and friction steps below would change
			// nothing, so only the pitch and the drop test run. Any move or state change takes the full path that tic.
			if (!a.bMISSILE && abs(want - f) <= 0.0001 && a.vel.x == 0 && a.vel.y == 0 && a.vel.z == 0
				&& lvx[i] == 0 && lvy[i] == 0 && lvz[i] == 0 && a.CurState == lastState[i] && a.tics == lastTics[i] && a.tics != 1
				&& (a.bNOGRAVITY || a.pos.z <= a.floorz + 0.01))
			{
				if (doPitch) Repitch(a, want < 0.9999 ? 1.0 - (1.0 - want) * follow : 1.0);
				if (want >= 0.9999 && (!Active() || !NearAPlayer(a))) { Drop(i); Unwake(k); }
				// RESTING THINGS NAP (above): settled at a slowed factor in a frame that is not counting
				else if (steady && want < 0.9999 && MayNap(a))
				{
					nap[i] = 1; zz.Push(i); Unwake(k);
				}
				continue;
			}
			if (a.bMISSILE && abs(a.Speed - baseSpeed[i] * f) > 0.0001) baseSpeed[i] = a.Speed / f;
			if (f < 0.9999) Impulses(a, i, f);

			// A state entered since last tic lasts 1/f as long (at the factor it was entered
			// under; a change of factor is applied after, to what is left of it).
			if (f < 0.9999 && a.tics > 0 && !a.isFrozen())
			{
				// Counting down as usual is the same state one tic shorter. The same state
				// with the same count is a thing not ticking -- unless the count is 1,
				// which is a one-tic state looping onto itself.
				bool same = a.CurState == lastState[i];
				bool counting = same && a.tics == lastTics[i] - 1;
				bool stalled = same && a.tics == lastTics[i] && a.tics > 1;
				bool entered = !counting && !stalled;
				if (entered)
				{
					double t = a.tics / f + carry[i];
					int nt = max(1, int(t));
					carry[i] = t - nt;
					a.tics = nt;
				}
			}
			if (abs(want - f) > 0.0001)
			{
				double r = want / f;
				a.vel *= r;
				if (a.bMISSILE) a.Speed = baseSpeed[i] * want;
				// Gravity is written whatever NOGRAVITY says now: dying clears that flag
				// (a cacodemon's corpse falls), and a flag set later must not keep f^2.
				a.Gravity = baseGrav[i] * want * want;
				if (a.tics > 0)
				{
					double t = a.tics / r + carry[i];
					int nt = max(1, int(t));
					carry[i] = t - nt;
					a.tics = nt;
				}
				fac[i] = want;
			}

			lastState[i] = a.CurState;
			lastTics[i] = a.tics;

			if (want < 0.9999)
			{
				// Sliding on the ground loses speed at the slowed rate -- but only where the engine
				// took speed off it in the first place. P_XYMovement skips friction for MF_MISSILE,
				// MF_SKULLFLY and MF8_NOFRICTION (p_mobj.cpp:2442-2445), so a charging Lost Soul, a
				// mid-A_SkullAttack anything, and any +NOFRICTION mod actor were being compensated
				// for a friction they never paid, and bled speed in slow motion. A frozen thing paid
				// none either (p_mobj.cpp:3948-3952).
				if (a.pos.z <= a.floorz + 0.01 && !a.bNOGRAVITY && !a.bMISSILE && !a.bSKULLFLY
					&& !a.bNOFRICTION && !a.isFrozen() && (a.vel.x != 0 || a.vel.y != 0))
				{
					double fr, mf;
					[fr, mf] = a.GetFriction();
					if (fr > 0 && fr < 1) { double k = fr ** (want - 1.0); a.vel.x *= k; a.vel.y *= k; }
				}
				if (doPitch) Repitch(a, 1.0 - (1.0 - want) * follow);
				if (wakes && a.bMISSILE && (level.maptime + i) % 2 == 0 && (!wakesView || InView(a))) Wake(a, baseSpeed[i]);
			}
			else if (doPitch) Repitch(a, 1.0);

			if (want >= 0.9999 && (!Active() || !NearAPlayer(a))) { Drop(i); Unwake(k); continue; }
			lvx[i] = a.vel.x; lvy[i] = a.vel.y; lvz[i] = a.vel.z;
			// OUT OF SIGHT, THINGS STEP: at its factor now, slowed, not a missile nor charging, and no player can see it
			if (stepOn && steady && !back && want < 0.9999 && stepJudged < STEP_JUDGE && StepMay(a))
			{
				stepJudged++;
				if (!StepJudge(a, true)) { StepIn(a, i); Unwake(k); }
			}
		}
		npOn = false;
	}

	// A push given at full strength in slowed time (a thrust, a jump, a script that
	// sets a velocity, Brutal Doom's tracers kicking themselves sideways) is a change
	// of velocity, and velocities here are per tic: it is scaled by the factor too.
	// What the engine itself did since last tic is predicted and left alone: gravity
	// (already scaled), ground friction (compensated below), a missile re-aimed from
	// its own (scaled) Speed. Bouncers, things that hit a wall or a thing, and
	// landings are left alone too: a reflection or a stop is not a push.
	private void Impulses(Actor a, int i, double f)
	{
		// NOTHING IS PREDICTED FOR A FROZEN THING, because the engine did nothing to it:
		// AActor::Tick returns on freezetics (p_mobj.cpp:3948-3952) before gravity, friction,
		// the movement and the state machine. Predicting a tic of gravity for one anyway read
		// as a scripted push of the whole gravity step, so -(1-f) of it was written back as
		// velocity every tic it stayed frozen (0.75 units/tic at depth 0.25, past the 0.5 gate
		// below), invisible while frozen and a kick downward the moment it unfroze. isFrozen()
		// (actor.zs:513) short-circuits on freezetics (actorinlines.h:174-177), so this covers
		// every freeze route: another mod's time sphere, Level.SetFrozen, anything.
		if (a.isFrozen()) return;
		if (a.bBOUNCEONWALLS || a.bBOUNCEONFLOORS || a.bBOUNCEONCEILINGS || a.BlockingLine || a.BlockingMobj) return;
		Vector3 expect = (lvx[i], lvy[i], lvz[i]);
		bool onFloor = a.pos.z <= a.floorz + 0.01;
		if (!a.bNOGRAVITY && !onFloor) expect.z -= level.gravity * a.CurSector.gravity * a.Gravity * 0.00125;
		// Only where the engine applies friction at all: P_XYMovement skips it for MF_MISSILE,
		// MF_SKULLFLY and MF8_NOFRICTION alike (p_mobj.cpp:2442-2445).
		if (onFloor && !a.bNOGRAVITY && !a.bMISSILE && !a.bSKULLFLY && !a.bNOFRICTION)
		{
			double fr, mf;
			[fr, mf] = a.GetFriction();
			expect.x *= fr; expect.y *= fr;
		}
		Vector3 d = a.vel - expect;
		bool touching = onFloor || a.pos.z + a.height >= a.ceilingz - 0.01;
		// Pushed up off the floor (a bash, a pain leap) is a push, not a landing: slowed like any
		// other. Kept at full speed under f^2 gravity, a quarter-speed leap went 16x higher.
		if (onFloor && a.vel.z > 0.01) touching = false;
		if (touching) d.z = 0;          // a landing or a bump on the ceiling
		if (d.Length() <= 0.5) return;
		if (a.bMISSILE && abs(a.vel.Length() - a.Speed) <= a.Speed * 0.05 + 0.01) return;
		// A RETURN IS NOT A PUSH (owner 2026-11-03: "punching back a fireball"). A shot sent back -- Melee's punch and
		// swat, the saber's blade, the whip's crack, the shield -- is re-aimed by its returner from its SLOWED Speed or
		// velocity (Melee SendBack, the saber's BatBack: max(Speed, vel) x a multiplier), so it is already at the world's
		// pace; only the 5% rule above let a x1.0 return through, and a faster one (Hadouken x1.25+, the blade's x1.2,
		// Return Crack 2+) was read as a full-strength push and had its reversal scaled by f: at a quarter speed it
		// came out still flying AT the player at 44% of its pace. A missile whose velocity turned back on itself
		// (against what it carried) is a return: left as its returner set it.
		if (a.bMISSILE && expect.Length() > 0.01 && (a.vel dot expect) < 0) return;
		double vz = touching ? a.vel.z : expect.z + d.z * f;
		a.vel = (expect.x + d.x * f, expect.y + d.y * f, vz);
	}

	private void Drop(int i)
	{
		Actor a = act[i];
		// ITS SOUND GOES BACK TO FULL PITCH WITH IT. The pitch is retuned only every 4th tic (Process), so a
		// thing let go on any other tic -- the end of the ease-out, or walking out of range -- kept the last
		// lowered pitch on whatever it was still playing; a looping sound stayed low for good (bugfix pass
		// 10-31; read from the code, the rig cannot read a pitch back).
		if (a && !a.bDestroyed && a.IsActorPlayingSound(0)) Repitch(a, 1.0);
		if (a && !a.bDestroyed && fac[i] != 1.0)
		{
			double r = 1.0 / fac[i];
			a.vel *= r;
			if (a.bMISSILE) a.Speed = baseSpeed[i];
			a.Gravity = baseGrav[i];
			if (a.tics > 0) a.tics = max(1, int(a.tics / r));
		}
		// (2026-12-14: a hole, closed up by Compact, so the nap lists' indexes stay valid; the caller takes it off them)
		holes++;
		act[i] = null;
		if (i < nap.Size()) nap[i] = 0;
		if (a && !a.bDestroyed && looked) farQ.Push(a);     // known and unlisted again: FarSlice finds it if it comes back
	}
	// off the awake list (Process walks it from the end, so the one moved into place k was already done this tic)
	private void Unwake(int k)
	{
		int last = wk.Size() - 1;
		wk[k] = wk[last];
		wk.Resize(last);
	}

	// FROM CHANNEL 0, NOT 1. CHAN_AUTO is channel 0 (base.zs:6) and a sound started on it
	// STAYS on 0: the engine sets CHANF_OVERLAP and lets them all overlap there rather than
	// hijacking another slot (s_sound.cpp:536-541). Starting at 1 left every explicit
	// CHAN_AUTO sound at full pitch while its actor slowed, and stock content uses CHAN_AUTO
	// constantly (actor.zs's land and grunt, shared/spark.zs) -- as does this mod.
	// The two calls read 0 differently and both are safe: A_SoundPitch(0) retunes channel 0
	// only (ChangeSoundPitch matches chan->EntChannel == channel, s_sound.cpp:1057-1068),
	// while IsActorPlayingSound(0) answers "playing anything, on any channel"
	// (IsSourcePlayingSomething: channel == 0 matches every channel, s_sound.cpp:1151-1164).
	// So at ch 0 the guard is a superset: it can never skip a channel-0 sound, and the most
	// it costs is one A_SoundPitch that finds nothing there.
	// NOTHING PLAYING, NOTHING TO RETUNE (performance, 2026-11-27). Process retunes every slowed actor every 4th tic, and
	// each IsActorPlayingSound walks the engine's whole list of playing channels; most slowed things (gibs, blood, bodies)
	// play nothing. As read above, channel 0 answers "anything at all, on any channel" (and COMPATF_MAGICSILENCE turns every
	// channel's ask into that same one, s_doomsound.cpp:758-765), so when channel 0 says no, channels 1..7 all say no too:
	// the loop stops there. When it says yes the same eight asks and retunes run, in the same order, as before.
	private static void Repitch(Actor a, double pitch)
	{
		pitch = clamp(pitch, 0.4, 1.0);
		if (!a.IsActorPlayingSound(0)) return;
		a.A_SoundPitch(0, pitch);
		for (int ch = 1; ch <= 7; ch++)
			if (a.IsActorPlayingSound(ch)) a.A_SoundPitch(ch, pitch);
	}

	// The bent air behind a slowed missile: a short, fading wake.
	// A SLOWED PROJECTILE'S WAKE (owner 2026-12-16: "their bullets have square trails, imp fireballs have square trails";
	// "performance is always a concern"; "you don't redesign or recolor or even reverse the image": "both", "pixel tail").
	// Never a blank particle (QuestZDoom draws a particle with no texture as a flat square), and never borrowed soft art:
	// the trail follows lab/fx_lab/STYLE.md, hard pixels on Doom's own palette ramps (tools/trails/gen_trail_art.py).
	// Two pieces take turns, so the budget is what it always was, one particle every other tic per slowed missile:
	//   the AFTERIMAGE: the projectile's own current sprite left behind, shrinking, tinted a step cooler (any mod's
	//     projectile, no art needed);
	//   the SPECK: Doom-palette pixel art playing out per particle (ANIMDEFS, SPF_LOCAL_ANIM): fire drops embers that cool
	//     to one dark red pixel (RSMEM), plasma throws stars that break into blue dots (RSMPS).
	// Rockets, grenades and revenant missiles leave Doom's puff, growing and eroding into dots (RSMSM), drawn solid and lit
	// by the room (STYLE rule 9). Bullets get no particles: their tracer tail stretches (round.zs TailFrame, RSQSM_TailRider).
	// The kind is read from the class name once per class and cached.
	enum EWake { WK_NONE, WK_FIRE, WK_PLASMA, WK_SMOKE, WK_OTHER, WK_BULLET }
	private transient Array<Name> wkCls;
	private transient Array<int> wkKind;

	private int WakeKind(Actor a)
	{
		Name n = a.GetClassName();
		int i = wkCls.Find(n);
		if (i < wkCls.Size()) return wkKind[i];
		int k = WK_OTHER;
		String c = n;
		c = c.MakeLower();
		// SlowMo's own round stretches its own tail; brass, gibs, blood, debris and other effects flying as missiles
		// (Brutal Doom's flame trail bits, RSQ Optimization's brass) get nothing
		if (a is "RSQSM_Round" || a is "RSQSM_TailRider") k = WK_NONE;
		else if (Has(c, "brass") || Has(c, "casing") || Has(c, "case") || Has(c, "shell") || Has(c, "gib") || Has(c, "blood")
			|| Has(c, "debris") || Has(c, "chunk") || Has(c, "trail") || Has(c, "spark") || Has(c, "puff") || Has(c, "smoke")
			|| Has(c, "sound") || Has(c, "kick") || Has(c, "spawn")) k = WK_NONE;
		else if (Has(c, "plasma") || Has(c, "bfg") || Has(c, "arach") || Has(c, "electr") || Has(c, "lightning") || Has(c, "zap"))
			k = WK_PLASMA;
		else if (Has(c, "rocket") || Has(c, "missile") || Has(c, "grenade") || Has(c, "revenant") || Has(c, "skel")) k = WK_SMOKE;
		else if (Has(c, "tracer") || Has(c, "bullet")) k = WK_BULLET;
		else if (Has(c, "fire") || Has(c, "flame") || Has(c, "ball") || Has(c, "imp") || Has(c, "napalm") || Has(c, "lava")
			|| Has(c, "burn")) k = WK_FIRE;
		wkCls.Push(n); wkKind.Push(k);
		return k;
	}

	private static bool Has(String c, String w) { return c.IndexOf(w) >= 0; }

	// a bullet carrying a tail rider (once per bullet; the dead are dropped as the list is walked)
	private transient Array<Actor> ridden;

	// WAKES ONLY IN VIEW (owner's answer 2026-12-23 00:49 EST; codereads/SlowMo.md step 5; switch rsqsm_wakes_view, on).
	// A slowed missile behind him left a wake piece every other tic that he could not see. With the switch on a wake is
	// made only for a missile in front of a player: close by, or inside the cone the stepping uses (75 degrees either
	// side of where he looks). What he may notice: a missile he turns to has no trail behind it for the half second a
	// wake piece lives. Off: every slowed missile leaves its wake, as before.
	private bool InView(Actor a)
	{
		for (int p = 0; p < npN; p++)
		{
			Vector3 d = level.Vec3Diff((npX[p], npY[p], npZ[p]), a.pos);
			double d2 = d.x * d.x + d.y * d.y;
			if (d2 < STEP_NEAR * STEP_NEAR) return true;
			double c = d.x * npC[p] + d.y * npS[p];
			if (c > 0 && c * c >= STEP_CONE * STEP_CONE * d2) return true;
		}
		return false;
	}
	private void Wake(Actor a, double full)
	{
		if (a.bINVISIBLE || a.vel.Length() < 0.5) return;
		int k = WakeKind(a);
		if (k == WK_NONE) return;
		if (k == WK_BULLET)
		{
			for (int j = ridden.Size() - 1; j >= 0; j--) { if (ridden[j] == a) return; if (!ridden[j]) ridden.Delete(j); }
			ridden.Push(a);
			RSQSM_TailRider.Attach(a, full);
			return;
		}
		Vector3 at = a.pos + (0, 0, a.height * 0.5);
		if (k == WK_SMOKE) { Speck(at, "RSMSM1", 20, 16, false, (0, 0, 0.15)); return; }
		bool ghost = ((level.maptime >> 1) & 1) == 0;
		if (k == WK_FIRE)
		{
			if (ghost) Afterimage(a, at, 0xFF7838);
			else Speck(at, "RSMEM1", 10, 8, true, (frandom[RSQSMwk](-0.4, 0.4), frandom[RSQSMwk](-0.4, 0.4), frandom[RSQSMwk](-0.2, 0.3)));
		}
		else if (k == WK_PLASMA)
		{
			if (ghost) Afterimage(a, at, 0x5878FF);
			else Speck(at, "RSMPS1", 8, 8, true, (frandom[RSQSMwk](-0.3, 0.3), frandom[RSQSMwk](-0.3, 0.3), frandom[RSQSMwk](-0.3, 0.3)));
		}
		else if (ghost) Afterimage(a, at, 0x909090);
	}

	// The projectile's own sprite left behind: its current frame at its own size, shrinking to a third, a step cooler.
	// Solid until it goes (STYLE rule 6: no alpha fade on pixel art); the shrink is the decay.
	private void Afterimage(Actor a, Vector3 at, Color tint)
	{
		TextureID t; bool flip; Vector2 sc;
		[t, flip, sc] = a.CurState.GetSpriteTexture(0, 0, a.scale);
		if (!t.IsValid()) return;
		Vector2 ts = TexMan.GetScaledSize(t);
		double w = max(ts.x * abs(sc.x), ts.y * abs(sc.y));
		if (w < 2) return;
		FSpawnParticleParams p;
		p.texture = t;
		p.color1 = tint;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.pos = at;
		p.lifetime = 10;
		p.size = w * 0.8 / 0.652;            // a textured particle is drawn size * 0.652 map units wide
		p.sizestep = -p.size * 0.065;
		p.startalpha = 0.55;
		p.fadestep = 0;
		level.SpawnParticle(p);
	}

	// Doom-palette pixel art playing out per particle (ANIMDEFS.txt): px art pixels across, one map unit each.
	static void Speck(Vector3 at, String tex, int life, int px, bool light, Vector3 vel)
	{
		TextureID t = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		if (!t.IsValid()) return;
		FSpawnParticleParams p;
		p.texture = t;
		p.color1 = 0xFFFFFF;
		p.style = light ? STYLE_Add : STYLE_Translucent;
		p.flags = SPF_LOCAL_ANIM | (light ? SPF_FULLBRIGHT : 0);
		p.pos = at;
		p.vel = vel;
		p.lifetime = life;
		p.size = px / 0.652;
		p.startalpha = 1.0;
		p.fadestep = 0;
		level.SpawnParticle(p);
	}

	// ---- the adrenaline meter (rsqsm_adrenaline) ----------------------------------------------
	// Earned from kills and from the rounds and hurts you take; spent while the held
	// slow motion runs. Off, slow motion is free.
	void AddAdrenaline(double n)
	{
		if ((rsqsm_adrenaline ? 1.0 : 0.0) == 0) return;
		// 2026-11-25 (owner: "during combat we generate adrenaline faster than we use it. disable generating during use"):
		// nothing is earned while the meter is being spent (held slow motion or a shootdodge)
		if (n > 0 && (on || DodgeOn())) return;
		double was = adr;
		adr = clamp(adr + n, 0.0, 100.0);
		if (was < 100 && adr >= 100)
			for (int p = 0; p < MAXPLAYERS; p++)
				if (playeringame[p] && players[p].mo) players[p].mo.A_StartSound("rsqsm/ready", CHAN_AUTO, 0, 0.7);
	}

	private void Adrenaline()
	{
		if ((rsqsm_adrenaline ? 1.0 : 0.0) == 0 || (!on && !DodgeOn())) return;
		adr -= 100.0 / (AdrSecs() * TICRATE) * CostK();	// LONGER and CHEAPER (Gun Bonsai VR)
		// (owner 2026-11-27: "Same sound and rumble": the meter running dry ends the hold with the cue every other ending
		// has; it passed -1, no player, so the way-out sound and the rumble were skipped)
		if (adr <= 0) { adr = 0; if (on) Aim(false, heldWho); for (int n = 0; n < MAXPLAYERS; n++) dodgeTic[n] = 0; }
	}

	// A KILL IS COUNTED WHERE THE DAMAGE NAMES ITS SOURCE. WorldThingDied only carries the inflictor,
	// and a hitscan's inflictor is its puff, which points at nobody unless the puff is PUFFGETSOWNER:
	// measured, a player's pistol kill earned no adrenaline. The killing blow's WorldThingDamaged has
	// the source itself; a death that never passes through damage (a script's A_Die) still counts
	// through WorldThingDied as before.
	private transient Actor lastKilled;
	private void SmDiedOwn(WorldEvent e)
	{
		if (e.Thing && zz.Size()) Rouse(e.Thing);
		if (e.Thing && !StoodDown()) BarrelDeath(e);
		// A DIES_SLOW thing (RSQ Grenade's barrel: SeriesRule) becomes the world's the tic it dies: its death sequence and
		// blast slow from their first state, not from the next gather (up to 17 tics later)
		if (e.Thing && Active() && !StoodDown() && ClassRule(e.Thing) == 3 && !RealTime(e.Thing)) { Refresh(); Consider(e.Thing, false); }
		if (!e.Thing || !e.Thing.bISMONSTER || e.Thing == lastKilled) return;
		Actor src = e.Inflictor;
		if (src && !src.player) src = src.target;
		if (src && src.player) AddAdrenaline(rsqsm_adr_kill);
	}

	private void SmDamagedOwn(WorldEvent e)
	{
		if (e.Thing && zz.Size()) Rouse(e.Thing);     // a napping thing hit wakes this tic (RESTING THINGS NAP)
		if (e.Thing && e.Thing.player && e.Damage > 0) AddAdrenaline(e.Damage * 0.5);
		if (e.Thing && e.Thing.player && e.Damage > 0 && !StoodDown()) HeavyNote(e);
		if (e.Thing && e.Thing.bISMONSTER && e.Thing.health <= 0 && e.Thing != lastKilled)
		{
			Actor src = e.DamageSource;
			if (src && !src.player && src.FriendPlayer > 0) src = players[src.FriendPlayer - 1].mo;
			if (src && src.player) { lastKilled = e.Thing; AddAdrenaline(rsqsm_adr_kill); }
		}
	}

	// an Arch-Vile's raise: a napping corpse wakes as it stands
	override void WorldThingRevived(WorldEvent e)
	{
		if (e.Thing && zz.Size()) Rouse(e.Thing);
	}

	// ---- a reload buys a moment (rsqsm_reload, each player's own choice) ----------------------
	// Two signs, either one: the weapon's Reload sequence starts playing, or ammo moves
	// from the reserve into the magazine on one tic (one count falls as the other
	// rises; a pickup only ever raises). The second catches Brutal Doom's reloads,
	// which reach their animation through their own tokens and jumps rather than by
	// playing on from "Reload" (measured: BD22 Rifle, magazine 20 -> 31, reserve 30 ->
	// 19, while the Reload sequence check saw nothing). An automatic trigger: its option, the
	// cooldown, and the World Speed slider's speed (Trigger).
	//
	// EACH HAND, AND HOW LONG (owner 2026-11-09 17:24: "slomo needs context options for player reloading, single weapon or
	// both, either say that reloading triggers a flat X tics of slomo, or, reload slomo is indefinite until reload is
	// complete (or both?)"). Both hands are watched the same way: the main hand's weapon
	// (PSP_WEAPON) and the off hand's (PSP_OFFHANDWEAPON: Brutal Doom 22 VR Reloaded's dual wield, whose off gun reloads by
	// its flick into the gun's own Reload). A hand is RELOADING while its weapon plays its reload (Reload, BD22 VR Reloaded's RSR_Stock,
	// FinishReloading), waits for a hand reload (RSR_Wait: the off hand fetching a magazine; RSB_Wait: a break-open gun held
	// open) or plays its flick reload (RSQ_FlickReload); all found by state NAME on the weapon itself, nothing linked.
	//   Reload Hands (rsqsm_reload_hand): 0 Either Hand, 1 Main Hand Only, 2 Off Hand Only, 3 Both Hands at Once (the second
	//     hand starts while the first is still reloading).
	//   Reload Length (rsqsm_reload_len): 0 Fixed Time (Reload Time, as before); 1 Until the Reload Ends; 2 Until It
	//     Ends, at Most the Fixed Time.
	// A RELOAD ENDS when the hand's weapon is ready to fire again (its own A_WeaponReady: the engine's ready flag for that
	// hand, which every state change clears) or back in its Ready sequence, and no longer reloading; or when that hand's
	// weapon changes (switched, put away, dropped, thrown), or the player dies; a new map starts at full speed. Until the
	// reload ends lasts while ANY hand that counts is still reloading (with Both Hands: until both are done). It can never
	// stay slowed: Until the Reload Ends asks for RELOAD_CAP_MS at most (a hand reload left waiting ends there), the other
	// for Reload Time. Ending early only cuts the reload's own part: another trigger's time that was running stays.
	const RELOAD_CAP_MS = 10000;
	private transient bool reloadBusy[MAXPLAYERS * 2];         // last tic: the hand was reloading (the start's edge)
	// A BUTTON RELOAD BUYS NO SLOW MOTION (owner 2026-11-25: "probably don't need context slowmo to reload both guns since it
	// is button press and not really something we can fuck up in a hurry"). A reload starting within BUTTON_TICS of a
	// press of any of QuestZDoom's reload buttons is the button's (BD22 VR Reloaded's press waits up to 3 s for a busy gun,
	// flick.zs BUTTON_TICS): the hand reload keeps its slow motion.
	const BUTTON_TICS = 105;
	private transient int  rlBtnTic[MAXPLAYERS];
	private transient bool rlBtnWas[MAXPLAYERS];
	private transient int  lastA1[MAXPLAYERS * 2], lastA2[MAXPLAYERS * 2];
	private transient Weapon lastW[MAXPLAYERS * 2];
	// a hand's reload running now (synced: every machine works it out from the same play state)
	bool   rlActive[MAXPLAYERS * 2];
	Weapon rlW[MAXPLAYERS * 2];
	int    rlTic[MAXPLAYERS * 2];
	// the reload slow motion being tracked to its end (Until the Reload Ends / at most the fixed time)
	int    rsWho;          // the player, -1 none
	int    rsHands;        // hand mask that counts (1 main, 2 off)
	int    rsPrevUntil;    // pulseUntil before the reload's own was let in (another trigger's time, kept on a cut)
	int    rsPrevReady;    // autoReady likewise
	int    rsTic;          // maptime it was let in

	static clearscope String HandWord(int h) { return h == 0 ? "main" : "off"; }

	// the hand is reloading now, and how it shows (for the log)
	static bool, String HandReloading(PlayerInfo p, int h)
	{
		let w = h == 0 ? p.ReadyWeapon : p.OffhandWeapon;
		let ps = p.GetPSprite(h == 0 ? PSP_WEAPON : PSP_OFFHANDWEAPON);
		if (!w || !ps || !ps.CurState || ps.Caller != w) return false, "";
		State cs = ps.CurState;
		// the reload's own animation: BD22's Reload; BD22 VR Reloaded moves it under RSR_Stock (measured on the rig 11-09: the
		// Rifle's stock reload plays from RSR_Stock, never seen from "Reload", and its magazine fills 25 tics in) and its
		// last part under FinishReloading (BD22's own label: the bolt, A_WeaponReady without fire); a full magazine's Inspect
		// is no reload
		// (FindState takes a label written out: a Name from an array does not convert)
		State st = w.FindState("Reload");
		if (st && Actor.InStateSequence(cs, st)) return true, "Reload";
		st = w.FindState("RSR_Stock");
		if (st && Actor.InStateSequence(cs, st)) return true, "RSR_Stock";
		st = w.FindState("FinishReloading");
		if (st && Actor.InStateSequence(cs, st)) return true, "FinishReloading";
		st = w.FindState("RSQ_FlickReload");
		if (st && Actor.InStateSequence(cs, st)) return true, "RSQ_FlickReload";
		State hw = w.FindState("RSR_Wait");
		if (hw && cs == hw) return true, "RSR_Wait";
		State bw = w.FindState("RSB_Wait");
		if (bw && cs == bw) return true, "RSB_Wait";
		return false, "";
	}
	// the hand's weapon is ready to fire again (its own A_WeaponReady this state) or back in its Ready sequence
	static bool HandReady(PlayerInfo p, int h)
	{
		let w = h == 0 ? p.ReadyWeapon : p.OffhandWeapon;
		if (!w) return false;
		if (p.WeaponState & (h == 0 ? WF_WEAPONREADY : WF_OFFHANDREADY)) return true;
		let ps = p.GetPSprite(h == 0 ? PSP_WEAPON : PSP_OFFHANDWEAPON);
		State rd = w.FindState("Ready");
		return ps && ps.CurState && rd && Actor.InStateSequence(ps.CurState, rd);
	}

	private void Reloads()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n]) { for (int h = 0; h < 2; h++) rlActive[n * 2 + h] = false; continue; }
			let p = players[n];
			bool alive = p.mo && p.health > 0 && p.playerstate == PST_LIVE;
			bool wanted = alive && CvP("rsqsm_reload", p, 0) != 0;
			// RELOAD: ALWAYS, OR ONLY UNDER LOW HEALTH (owner 11-06, BUGS_1.0 #10): Reload When = Low Health asks his health
			// to be at or under Low Health At
			if (wanted && CvP("rsqsm_reload_when", p, 0) == 1 && !(p.mo && p.health > 0 && p.health <= LowAt())) wanted = false;
			bool bdown = (p.cmd.buttons & (BT_RELOAD | BT_MAINHANDRELOAD | BT_OFFHANDRELOAD)) != 0;
			if (bdown && !rlBtnWas[n]) rlBtnTic[n] = level.maptime;
			rlBtnWas[n] = bdown;
			bool byButton = rlBtnTic[n] > 0 && level.maptime - rlBtnTic[n] <= BUTTON_TICS;
			int hm = int(CvP("rsqsm_reload_hand", p, 0));
			int counts = hm == 1 ? 1 : hm == 2 ? 2 : 3;
			int startMask = 0;
			for (int h = 0; h < 2; h++)
			{
				int k = n * 2 + h;
				let w = h == 0 ? p.ReadyWeapon : p.OffhandWeapon;
				bool r; String how;
				[r, how] = HandReloading(p, h);
				bool moved = false;
				int a1 = (w && w.Ammo1) ? w.Ammo1.Amount : 0;
				int a2 = (w && w.Ammo2) ? w.Ammo2.Amount : 0;
				if (w && w == lastW[k] && w.Ammo1 && w.Ammo2 && w.Ammo1 != w.Ammo2)
					moved = (a2 > lastA2[k] && a1 < lastA1[k]) || (a1 > lastA1[k] && a2 < lastA2[k]);
				// AMMO MOVED counts as a start only while the gun is not in its Ready state (a hand reload's own animation): ammo
				// shuffled with the gun ready (an instant move, another mod's give / take) made a 1-tic "reload" whose slow
				// motion could eat the Auto Cooldown just before the real one (rig 2026-11-09)
				bool began = reloadPrimed && alive && ((r && !reloadBusy[k]) || (moved && !HandReady(p, h)));
				// the hand's reload, start to end (watched whatever the options: it is the slow motion's end)
				if (rlActive[k])
				{
					String why = "";
					if (!alive) why = "player dead";
					else if (w != rlW[k]) why = "weapon changed";
					else if (!r && HandReady(p, h)) why = "reload done";
					if (why != "")
					{
						rlActive[k] = false;
						Log("reload", String.Format("%s hand %s reload ends (%s) after %d tics", HandWord(h), rlW[k] ? rlW[k].GetClassName() : 'none', why, level.maptime - rlTic[k]));
					}
				}
				if (began && !rlActive[k])
				{
					rlActive[k] = true; rlW[k] = w; rlTic[k] = level.maptime;
					if (w) Log("reload", String.Format("%s hand %s reload starts (%s)", HandWord(h), w.GetClassName(), moved && !r ? "ammo moved" : how));
					if (counts & (1 << h)) startMask |= 1 << h;
				}
				reloadBusy[k] = r;
				lastW[k] = w; lastA1[k] = a1; lastA2[k] = a2;
			}
			int activeMask = (rlActive[n * 2] ? 1 : 0) | (rlActive[n * 2 + 1] ? 2 : 0);
			bool go = wanted && startMask != 0 && (hm != 3 || activeMask == 3);
			if (go && byButton)
			{
				go = false;
				Log("reload", "a button reload: no slow motion");
			}
			if (go)
			{
				int lm = int(CvP("rsqsm_reload_len", p, 0));
				int fixedMs = int(CvP("rsqsm_reload_ms", p, 1200));
				int ms = lm == 1 ? RELOAD_CAP_MS : fixedMs;
				int prevUntil = (pulseUntil > level.maptime) ? pulseUntil : 0;
				int prevReady = autoReady;
				if (Trigger("reload", CAT_RELOAD, ms, Depth(), true, n) && lm != 0)
				{
					if (rsWho != n || pulseSrc != "reload") { rsPrevUntil = prevUntil; rsPrevReady = prevReady; }
					rsWho = n; rsHands = hm == 3 ? 3 : counts; rsTic = level.maptime;
					Log("reload", String.Format("held until the reload ends (%s; %s), at most %d ms", lm == 1 ? "Until the Reload Ends" : "at most the fixed time",
						hm == 0 ? "either hand" : hm == 1 ? "main hand" : hm == 2 ? "off hand" : "both hands", ms));
				}
			}
		}
		reloadPrimed = true;     // the first tic after a load only looks
		ReloadEnd();
	}

	// the tracked reload slow motion: cut when no hand that counts is still reloading, or stop tracking when something else
	// took the pulse over (held on, another trigger let in after it) or it ran out (the cap or the fixed time)
	private void ReloadEnd()
	{
		if (rsWho < 0) return;
		int n = rsWho;
		if (on || pulseUntil <= level.maptime || !(pulseSrc ~== "reload"))
		{
			Log("reload", on ? "tracking stops: slow motion held on" : pulseUntil <= level.maptime ? String.Format("ends at its time limit after %d tics", level.maptime - rsTic) : "tracking stops: another trigger took the slow motion over");
			rsWho = -1;
			return;
		}
		bool still = false;
		for (int h = 0; h < 2; h++) if ((rsHands & (1 << h)) && rlActive[n * 2 + h]) still = true;
		if (still) return;
		int cut = max(level.maptime, rsPrevUntil);
		pulseUntil = cut;
		autoReady = max(rsPrevReady, cut + int(Cooldown() * TICRATE));
		Log("reload", String.Format("ends with the reload after %d tics (pulse now until t%d)", level.maptime - rsTic, cut));
		rsWho = -1;
	}

	// ---- BLASTS (owner 2026-11-06, BUGS_1.0 #10: "grenade blast, over-under rifle or machinegun secondary blast"; the Low
	// Health trigger added with them was removed the same day, owner's spec). Automatic triggers, each its own row, off by
	// default: the cooldown and the World Speed slider's speed (Trigger), the hold from Blast Time (3 s, owner 11-06). Found
	// BY NAME, nothing linked:
	//   GRENADE      Brutal Doom's hand grenade (HandGrenade, HandGrenadeAlt: BD22 VR Grenades.dec; its Explode state, not
	//                its Death, which is the grenade landing), RSQ Grenade's thrown one (RSQGN_Thrown: its Boom state) and
	//                the one that goes off in the hand (RSQGN_HandBlast: its spawn is the blast)
	//   OVER-UNDER   the 40 mm under BD22 VR's Rifle and Machinegun (Rifle.dec FireGrenade / RSM_AltGrenade, Machinegun.dec:
	//                A_FireCustomMissile("ShortGrenade")): its Death state, or its end
	// Only a player's own (its target, the shooter, is a player). A watched one that is simply gone counts as a blast.
	const BL_GRENADE = 1;
	const BL_OU = 2;
	private Array<Actor> blWatch;
	private Array<int> blKind;
	private Array<int> blOwner;   // the player whose it was when last seen alive (-1 none): a destroyed one's target is lost
	static int BlastKind(Actor a)
	{
		Name c = a.GetClassName();
		if (c == 'HandGrenade' || c == 'HandGrenadeAlt' || c == 'RSQGN_Thrown' || c == 'RSQGN_HandBlast') return BL_GRENADE;
		if (c == 'ShortGrenade') return BL_OU;
		return 0;
	}
	static int OwnerOf(Actor a) { return (a && !a.bDestroyed && a.target && a.target.player) ? a.target.PlayerNumber() : -1; }
	void WatchBlast(Actor a)
	{
		if ((rsqsm_trig_grenade ? 1.0 : 0.0) == 0 && (rsqsm_trig_ou ? 1.0 : 0.0) == 0) return;
		int k = BlastKind(a);
		if (k == 0) return;
		if (a.GetClassName() == 'RSQGN_HandBlast') { BlastAt(OwnerOf(a), k); return; }   // in the hand: its spawn is the blast
		blWatch.Push(a);
		blKind.Push(k);
		blOwner.Push(OwnerOf(a));
	}
	static bool InSeq(Actor a, State s) { return s && a.CurState && Actor.InStateSequence(a.CurState, s); }
	private void Blasts()
	{
		for (int i = blWatch.Size() - 1; i >= 0; i--)
		{
			Actor a = blWatch[i];
			bool boom;
			if (!a || a.bDestroyed) boom = true;
			else
			{
				int o = OwnerOf(a);
				if (o >= 0) blOwner[i] = o;
				if (a.FindState("Explode", true) || a.FindState("Boom", true)) boom = InSeq(a, a.FindState("Explode", true)) || InSeq(a, a.FindState("Boom", true));
				else boom = InSeq(a, a.FindState("Death", true)) || InSeq(a, a.FindState("XDeath", true));
			}
			if (!boom) continue;
			int k = blKind[i], who = blOwner[i];
			blWatch.Delete(i);
			blKind.Delete(i);
			blOwner.Delete(i);
			BlastAt(who, k);
		}
	}
	private void BlastAt(int who, int k)
	{
		String src = k == BL_GRENADE ? "grenade" : "overunder";
		if (who < 0 || who >= MAXPLAYERS || !playeringame[who]) { Log(src, "blast: not a player's, ignored"); return; }
		Trigger(src, k == BL_GRENADE ? CAT_GRENADE : CAT_OU, BlastMs(), Depth(), true, who);
	}
	int BlastMs() { return int(clamp(double(rsqsm_blast_ms), 100, 5000)); }
	// ---- BARREL CUES (owner 2026-11-07 11:25-11:27, design/SLOWMO_BARRELS.md, approved): four automatic triggers, each its
	// own row, all ON by default, each with its own cause line; the cooldown, the World Speed slider's speed and the hold
	// from Blast Time (Trigger), like the grenade's blast.
	//   1 LOCKED BARREL      a locked barrel throw or uppercut barrel lands on its locked monster and goes off (RSQ
	//                        Distance Grab's Barrel Lock-On, asked by name: LockedBarrel below)
	//   2 BARREL MULTI-KILL  one barrel's blast kills 2 or more monsters (the kills of one blast land in one tic)
	//   3 CHAIN REACTION     a barrel's blast sets off another barrel
	//   4 BARREL BLAST       any barrel goes off within 2 m of a player (BARREL_NEAR_M; the series' 34 map units a metre,
	//                        heights x1.2: Metres), from the barrel's middle to the nearest point of his body
	// A BARREL is Doom's ExplosiveBarrel or anything that replaces it (Brutal Doom's ExplosiveBarrel1 replaces it with no
	// parent, so the replacement chain is walked, as RSQ Melee's IsBarrel and Distance Grab's StandsFor do). A barrel GOES
	// OFF when it dies (its death is its explosion: Doom's and Brutal Doom's barrels both explode from Death). ITS BLAST is
	// what killed with it: the barrel itself (Doom's A_Explode) or a thing the dead barrel spawned (Brutal Doom's
	// BarrelExplosionDamage, its target the barrel: A_SpawnItemEx). The deaths of a tic are gathered and the cue is picked
	// the next tic, so one blast that is several cues at once shows the first of 1, 2, 3, 4 (the others are in the log).
	const BARREL_NEAR_M = 2.0;
	enum EBarrelCue { BC_LOCK = 1, BC_MULTI = 2, BC_CHAIN = 4, BC_NEAR = 8 }
	private transient int bcTic;              // the tic the deaths below belong to
	private transient int bcPend;             // the cues seen that tic (EBarrelCue bits)
	private transient int bcWho[4];           // the player each cue is for (-1 none known)
	private transient Array<Actor> bcBarrel;  // barrels whose blast killed a monster that tic ...
	private transient Array<int> bcKills;     // ... and how many
	private transient Array<Actor> bcVictim;  // the monsters counted (each once)
	static bool BarrelClass(Actor a)
	{
		if (!a || a.player || a.bISMONSTER) return false;
		Class<Actor> c = a.GetClass();
		for (int d = 0; c && d <= 4; d++)
		{
			for (class<Object> p = c; p; p = p.GetParentClass()) if (p.GetClassName() == 'ExplosiveBarrel') return true;
			Class<Actor> r = Actor.GetReplacee(c);
			if (!r || r == c) break;
			c = r;
		}
		return false;
	}
	// the gone-off barrel whose blast this inflictor is, or null
	static Actor BlastBarrel(Actor inf)
	{
		if (!inf) return null;
		if (BarrelClass(inf)) return inf.health <= 0 ? inf : null;
		if (inf.target && BarrelClass(inf.target) && inf.target.health <= 0) return inf.target;
		return null;
	}
	// the player who set it off, if one did (a barrel's target is what killed it)
	static int BarrelOwner(Actor b)
	{
		if (!b) return -1;
		Actor t = b.target;
		for (int i = 0; i < 4 && t && !t.player; i++) t = BarrelClass(t) ? t.target : null;   // up a chain
		return (t && t.player) ? t.PlayerNumber() : -1;
	}
	// the nearest living player within BARREL_NEAR_M of this barrel's middle, or -1
	static int BarrelNear(Actor b)
	{
		Vector3 m = b.Pos + (0, 0, b.Height * 0.5);
		int best = -1;
		double bestM = BARREL_NEAR_M;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo || players[n].mo.health <= 0) continue;
			let pmo = players[n].mo;
			double z = clamp(m.z, pmo.Pos.z, pmo.Pos.z + pmo.Height);
			double d = Metres((m.x - pmo.Pos.x, m.y - pmo.Pos.y, m.z - z));
			if (d <= bestM) { bestM = d; best = n; }
		}
		return best;
	}
	private void BarrelPend(int cue, int who, String what)
	{
		int i = cue == BC_LOCK ? 0 : cue == BC_MULTI ? 1 : cue == BC_CHAIN ? 2 : 3;
		if (!(bcPend & cue)) bcWho[i] = who;
		bcPend |= cue;
		Log(i == 0 ? "barrel.lockon" : i == 1 ? "barrel.multikill" : i == 2 ? "barrel.chain" : "barrel.near", "seen: " .. what);
	}
	private void BarrelDeath(WorldEvent e)
	{
		if (!CatOn(CAT_BLOCKON) && !CatOn(CAT_BMULTI) && !CatOn(CAT_BCHAIN) && !CatOn(CAT_BNEAR)) return;
		if (bcTic != level.maptime)
		{
			bcTic = level.maptime;
			bcBarrel.Clear(); bcKills.Clear(); bcVictim.Clear();
		}
		Actor t = e.Thing;
		Actor b = BlastBarrel(e.Inflictor);
		if (BarrelClass(t))
		{
			int who = BarrelOwner(t);
			if (LockedBarrel(t)) BarrelPend(BC_LOCK, who, String.Format("%s landed on its locked monster and went off", t.GetClassName()));
			if (b && b != t) BarrelPend(BC_CHAIN, who, String.Format("%s set off by another barrel's blast (%s)", t.GetClassName(), e.Inflictor.GetClassName()));
			// RSQ Grenade's Neon Crescent spike (its service's "g2.neon", Grapple 2.0's air spike) is a barrel blast to every cue
			// but this one: its slow motion is Grapple-Slam's (G2Slam), asked by Grapple 2.0 itself
			int n = t.GetClassName() == 'RSQGN_NeonSpike' ? -1 : BarrelNear(t);
			if (n >= 0) BarrelPend(BC_NEAR, n, String.Format("%s went off within %.1f m of player %d", t.GetClassName(), BARREL_NEAR_M, n));
			return;
		}
		if (!b || !t.bISMONSTER || t.player || bcVictim.Find(t) < bcVictim.Size()) return;
		bcVictim.Push(t);
		int k = bcBarrel.Find(b);
		if (k >= bcBarrel.Size()) { bcBarrel.Push(b); bcKills.Push(0); }
		bcKills[k]++;
		if (bcKills[k] == 2) BarrelPend(BC_MULTI, BarrelOwner(b), String.Format("%s's blast killed 2 monsters (%s)", b.GetClassName(), t.GetClassName()));
	}
	private void BarrelCues()
	{
		if (!bcPend || bcTic >= level.maptime) return;
		static const int cue[] = { BC_LOCK, BC_MULTI, BC_CHAIN, BC_NEAR };
		static const int cat[] = { CAT_BLOCKON, CAT_BMULTI, CAT_BCHAIN, CAT_BNEAR };
		static const String src[] = { "barrel.lockon", "barrel.multikill", "barrel.chain", "barrel.near" };
		int pend = bcPend;
		bcPend = 0;
		for (int i = 0; i < 4; i++)
		{
			if (!(pend & cue[i])) continue;
			if (Trigger(src[i], cat[i], BlastMs(), Depth(), true, bcWho[i])) return;
		}
	}
	// CUE 1: was this barrel thrown or uppercut at a locked monster, and did it land on it? Asked by name of RSQ Distance
	// Grab's Barrel Lock-On (RSQDG_ThrowService "lockon.met": 1 once that barrel's steering ended on its locked monster,
	// set just before its blow lands). Without Distance Grab: never.
	private transient Service dgSvc;
	private transient bool dgLooked;
	bool LockedBarrel(Actor b)
	{
		if (!b) return false;
		if (!dgLooked) { dgLooked = true; dgSvc = RSQSM_Lookup.Find("RSQDG_ThrowService").Next(); }
		return dgSvc && dgSvc.GetInt("lockon.met", "", 0, 0, b) == 1;
	}

	// Low Health At (Reload When = Low Health)
	static int LowAt() { return int(clamp(double(rsqsm_lowhp_at), 1, 100)); }

	// ---- HEAVY HIT SLOWDOWN (owner 2026-11-06, his approved spec) -------------------------------------------------------
	// A HEAVY HIT: all the damage a player takes in one tic (what WorldThingDamaged reports: health lost, after armour) adds
	// up to Heavy Hit Size % of his MAX health (GetMaxHealth(true), 75 % by default). It slows the world for HH_MS (3 s) at the
	// World Speed slider's speed, a normal pulse (Slow Me Too slows him with it). It fires when that tic's damage came from:
	//   a LegenDoom legendary (LDLegendaryMonsterToken / LDLegendaryMonsterTransformed), a Champions champion
	//   (champion_PersistentInfo), RSQ Miniboss's miniboss or one of its thralls (RSQMB_Service "miniboss" / "thrall", by
	//   name), a +BOSS monster, or a big demon (BigKind: a Cyberdemon, Spider Mastermind, Baron of Hell, Hell Knight, Mancubus,
	//   Arch-Vile or Revenant by class, parent or the class it or a parent replaces: Brutal Doom's and XMVE's included);
	// or, whatever hit him, when one of the four extras (each its own row, on) is true of it:
	//   ARCH-VILE BLAST  an Arch-Vile's flame attack: the source is an Arch-Vile (BigKind) and the damage is its fire (damage
	//                    type Fire, or the inflictor is not the vile itself: A_VileAttack's blast comes from its fire)
	//   BLASTED          the hit threw him up: his vertical speed rose by HH_BLAST_VZ (10) map units a tic or more over that
	//                    tic (a jump is 8; a jump made the same tic is taken off first)
	//   HIT FROM BEHIND  the attacker's middle was over HH_VIEW (60) degrees off where his head faced (yaw and pitch: in VR
	//                    the pawn's angle and pitch are the headset's), so outside his view (Score's No-Look uses 60 too)
	//   ARMOUR BROKEN    he had armour before the tic and has none after it
	// NEVER on a hit that kills him, nor while he is DOWN (down.zs owns those). ITS COOLDOWN (rsqsm_heavy_cool): Once per 20 s, Once
	// per 60 s (from the last heavy-hit slowdown's start), Use Shared (the Auto Cooldown every automatic trigger shares), No
	// Limit (default). While RSQ Miniboss's Bossfight is on (RSQMB_Service "bossfight": arriving, or its miniboss alive) every
	// heavy hit fires, whatever the row says. The cause line names it: ARCH-VILE BLAST, HEAVY HIT: <the monster's tag>,
	// BLASTED, HIT FROM BEHIND, ARMOUR BROKEN, in that order of precedence.
	const HH_MS = 3000;
	const HH_BLAST_VZ = 10.0;
	const HH_VIEW = 60.0;
	int hhLast;                                   // maptime the last heavy-hit slowdown started (0 none this map)
	private transient int    hhDmg[MAXPLAYERS];   // this tic's damage so far
	private transient bool   hhSpecial[MAXPLAYERS], hhVile[MAXPLAYERS], hhBehind[MAXPLAYERS];
	private transient Array<String> hhName;       // the special attacker's tag (MAXPLAYERS long once used)
	private transient double hhVz[MAXPLAYERS];    // his vertical speed at the end of last tic's WorldTick
	private transient int    hhArm[MAXPLAYERS];   // ... and his armour
	private transient bool   hhPrimed;

	static bool HasInv(Actor a, Name n) { class<Inventory> c = n; return c && a.FindInventory(c, true); }
	// a big demon: a Cyberdemon, Spider Mastermind, Baron of Hell, Hell Knight, Mancubus, Arch-Vile or Revenant by class or
	// parent, or a class (or a parent of it) that replaces one. vileOnly: the Arch-Vile alone.
	static bool Descends(class<Object> c, class<Object> base)
	{
		for (; c; c = c.GetParentClass()) if (c == base) return true;
		return false;
	}
	static bool BigKind(Actor a, bool vileOnly = false)
	{
		static const Name big[] = { 'Archvile', 'Cyberdemon', 'SpiderMastermind', 'BaronOfHell', 'HellKnight', 'Fatso', 'Revenant' };
		int nk = vileOnly ? 1 : big.Size();
		for (class<Object> k = a.GetClass(); k; k = k.GetParentClass())
		{
			class<Actor> c = (class<Actor>)(k);
			for (int d = 0; c && d < 8; d++)
			{
				for (int i = 0; i < nk; i++) { class<Object> bc = big[i]; if (bc && Descends(c, bc)) return true; }
				class<Actor> r = Actor.GetReplacee(c);
				if (!r || r == c) break;
				c = r;
			}
		}
		return false;
	}
	private transient bool hhMbLooked;
	private transient Service hhMb;
	private Service HhMbSvc()
	{
		if (!hhMbLooked) { hhMbLooked = true; hhMb = RSQSM_Lookup.Find("RSQMB_Service").Next(); }
		return hhMb;
	}
	// what kind of attacker it is, "" none of the special kinds
	private String SpecialKind(Actor src)
	{
		if (HasInv(src, "LDLegendaryMonsterToken") || HasInv(src, "LDLegendaryMonsterTransformed")) return "legendary";
		if (HasInv(src, "champion_PersistentInfo")) return "champion";
		let mb = HhMbSvc();
		if (mb && mb.GetInt("miniboss", "", 0, 0, src) == 1) return "miniboss";
		if (mb && mb.GetInt("thrall", "", 0, 0, src) == 1) return "thrall";
		if (src.bBOSS) return "boss";
		if (BigKind(src)) return "big demon";
		return "";
	}
	private void HeavyNote(WorldEvent e)
	{
		if ((rsqsm_trig_heavy ? 1.0 : 0.0) == 0) return;
		int n = e.Thing.PlayerNumber();
		if (n < 0 || n >= MAXPLAYERS) return;
		if (hhName.Size() < MAXPLAYERS) for (int i = hhName.Size(); i < MAXPLAYERS; i++) hhName.Push("");
		hhDmg[n] += e.Damage;
		Actor src = e.DamageSource;
		if (!src || src == e.Thing || src.player) return;
		String k = SpecialKind(src);
		if (k != "" && !hhSpecial[n]) { hhSpecial[n] = true; hhName[n] = src.GetTag(); }
		if (BigKind(src, true) && (e.DamageType == 'Fire' || (e.Inflictor && e.Inflictor != src))) hhVile[n] = true;
		let pmo = e.Thing;
		Vector3 eye = (pmo.pos.xy, pmo.player.viewz);
		Vector3 d = level.Vec3Diff(eye, src.pos + (0, 0, src.height * 0.5));
		if (d.Length() > 0.01)
		{
			Vector3 f = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
			double off = acos(clamp(d.Unit() dot f, -1.0, 1.0));
			if (off > HH_VIEW) hhBehind[n] = true;
		}
		String via = e.Inflictor ? String.Format("%s", e.Inflictor.GetClassName()) : "none";
		Log("heavyhit", String.Format("player %d took %d (%s from %s \"%s\" via %s, type %s)%s, %d this tic", n, e.Damage,
			k != "" ? k : "ordinary", src.GetClassName(), src.GetTag(), via, e.DamageType,
			hhBehind[n] ? ", from outside his view" : "", hhDmg[n]));
	}
	static int ArmourOf(Actor a) { let ar = a ? a.FindInventory("BasicArmor") : null; return ar ? ar.Amount : 0; }
	private bool BossfightOn() { let mb = HhMbSvc(); return mb && mb.GetInt("bossfight") == 1; }
	private void HeavyHits()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			int dmg = hhDmg[n];
			bool special = hhSpecial[n], vile = hhVile[n], behind = hhBehind[n];
			String name = hhName.Size() > n ? hhName[n] : "";
			hhDmg[n] = 0; hhSpecial[n] = false; hhVile[n] = false; hhBehind[n] = false;
			if (dmg <= 0 || !hhPrimed || !playeringame[n] || !players[n].mo || (rsqsm_trig_heavy ? 1.0 : 0.0) == 0) continue;
			let p = players[n];
			let pmo = p.mo;
			int maxHp = max(1, pmo.GetMaxHealth(true));
			double pct = clamp(double(rsqsm_heavy_pct), 1, 1000);
			double need = maxHp * pct / 100.0;
			if (p.health <= 0 || pmo.health <= 0) { Log("heavyhit", String.Format("not fired: %d this tic killed player %d (Second Wind's, not ours)", dmg, n)); continue; }
			let dn = RSQSM_Down.Get();
			if (dn && dn.IsDown(n)) { Log("heavyhit", String.Format("not fired: player %d is DOWN (a lethal hit is DOWN's)", n)); continue; }
			if (dmg < need) { Log("heavyhit", String.Format("not fired: %d this tic is under %.0f%% of max health %d (%.1f needed)", dmg, pct, maxHp, need)); continue; }
			double rise = pmo.vel.z - hhVz[n];
			if (p.jumpTics == -1) rise -= pmo.JumpZ;
			bool blasted = rise >= HH_BLAST_VZ;
			bool broken = hhArm[n] > 0 && ArmourOf(pmo) <= 0;
			bool xVile = vile && (rsqsm_heavy_vile ? 1.0 : 0.0) != 0;
			bool xBlast = blasted && (rsqsm_heavy_blasted ? 1.0 : 0.0) != 0;
			bool xBehind = behind && (rsqsm_heavy_behind ? 1.0 : 0.0) != 0;
			bool xArm = broken && (rsqsm_heavy_armour ? 1.0 : 0.0) != 0;
			String what = String.Format("%d this tic of max health %d (%.0f%% needed %.1f): attacker %s, vile fire %d, vertical speed up %.1f, outside view %d, armor %d -> %d",
				dmg, maxHp, pct, need, special ? name : "not special", int(vile), rise, int(behind), hhArm[n], ArmourOf(pmo));
			String cause = "";
			if (xVile) cause = "ARCH-VILE BLAST";
			else if (special) cause = "HEAVY HIT: " .. name.MakeUpper();
			else if (xBlast) cause = "BLASTED";
			else if (xBehind) cause = "HIT FROM BEHIND";
			else if (xArm) cause = "ARMOR BROKEN";
			if (cause == "") { Log("heavyhit", "not fired: heavy, but nothing it needs (" .. what .. ")"); continue; }
			int mode = int(double(rsqsm_heavy_cool));
			bool fight = BossfightOn();
			int now = level.maptime;
			if (!fight && (mode == 0 || mode == 1) && hhLast > 0)
			{
				int wait = (mode == 0 ? 20 : 60) * TICRATE;
				if (now - hhLast < wait) { Log("heavyhit", String.Format("refused: its own cooldown (Once per %d s), %.1f s left (%s)", mode == 0 ? 20 : 60, (hhLast + wait - now) / double(TICRATE), what)); continue; }
			}
			Log("heavyhit", String.Format("heavy hit qualifies, cause line \"%s\" (%s)%s", cause, what, fight ? ", miniboss fight on: no cooldown" : ""));
			if (Trigger("heavyhit", CAT_HEAVY, HH_MS, Depth(), true, n, cause, mode == 2 && !fight)) hhLast = now;
		}
	}
	private void HeavySnap()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			bool ok = playeringame[n] && players[n].mo;
			hhVz[n] = ok ? players[n].mo.vel.z : 0;
			hhArm[n] = ok ? ArmourOf(players[n].mo) : 0;
		}
		hhPrimed = true;
	}

	// ---- the gesture (local; it only sends the toggle) ------------------------------------------
	// Cross your wrists in front of your face and hold them there a moment.
	// CROSSED, NOT ONLY CLOSE (2026-11-02). The test was "hands within 16 cm in front of the face", which a
	// two-hand pistol grip and a hand reload both are: on the rig each toggled slow motion (poses 6 cm and
	// 8 cm apart, the main hand on its own side; tools/rigtest/poses.txt, log before_poses). Crossed wrists put
	// the main hand on the OFF hand's side of it: now the main hand must be at least CROSS_M across (the
	// body's right axis; mirrored for a left-handed control scheme, vr_control_scheme >= 10).
	const CROSS_M = 0.03;
	private void LocalGesture()
	{
		let p = players[consoleplayer];
		if (!p || !p.mo || p.mo.health <= 0) return;
		if (CvP("rsqsm_gesture", p, 1) == 0) return;
		if (gestCool > 0) { gestCool--; return; }
		let pmo = p.mo;
		// 2026-12-12 code read: the frame's hands carried to the body this tic and the body at the view's height (HandSync):
		// the raw fields against this tic's head missed the cross while running, strafing or on a lift
		Vector3 head = RSQSM_HandSync.Body(pmo);
		Vector3 a = RSQSM_HandSync.Fix(pmo, pmo.AttackPos, 0), b = RSQSM_HandSync.Fix(pmo, pmo.OffhandPos, 1);
		double together = Metres(a - b);
		Vector2 fwd = (cos(pmo.angle), sin(pmo.angle));
		Vector3 mid = (a + b) * 0.5;
		Vector3 d = mid - head;
		double ahead = (d.xy dot fwd) / 34.0;
		double up = d.z * 1.2 / 34.0;
		double across = ((a.x - b.x) * sin(pmo.angle) - (a.y - b.y) * cos(pmo.angle)) / 34.0;   // main right of off, metres
		if (vr_control_scheme >= 10) across = -across;
		bool pose = together < CvP("rsqsm_gesture_gap", p, 0.16) && across <= -CROSS_M
			&& ahead > 0.12 && ahead < 0.6 && up > -0.40 && up < 0.15;
		if (!pose) { gestT = 0; gestArmed = true; return; }
		if (!gestArmed) return;
		if (++gestT >= max(1, int(CvP("rsqsm_gesture_hold", p, 12) + 0.5)))
		{
			// SM7 (owner's QoL option, rsqsm_gesture_burst): a 4 s burst instead of the toggle
			if (CvP("rsqsm_gesture_burst", p, 0) != 0) EventHandler.SendNetworkEvent("rsqsm_burst");
			else EventHandler.SendNetworkEvent("rsm_toggle", 1);     // 1: the wrist cross (for the trigger log)
			gestT = 0;
			gestArmed = false;      // apart again before the next one
			gestCool = 20;
		}
	}

	static double Metres(Vector3 d) { return (d.x, d.y, d.z * 1.2).Length() / 34.0; }
}

// A RUMBLE WITH A LENGTH AND A STRENGTH, on one controller: the series' route
// (A_QuakeEx QF_WAVE re-issued every tic; X = left, Y = right; lefty when
// vr_control_scheme >= 10). Local player only; rsqsm_haptics.
class RSQSM_Buzz : Actor
{
	Actor feels;
	bool left;
	double amp;
	int total, tleft;

	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +DONTSPLASH }

	static void Start(Actor who, int hand, double strength, int tics)
	{
		if (!who || !who.player || who.player != players[consoleplayer]) return;
		let cv = RSQSM_CvKeep.Get("rsqsm_haptics", who.player);
		if (cv && !cv.GetBool()) return;
		let q = RSQSM_Buzz(Actor.Spawn("RSQSM_Buzz", who.pos));
		if (!q) return;
		bool lefty = vr_control_scheme >= 10;
		q.feels = who;
		q.left = (hand == 1) != lefty;
		q.amp = clamp(strength, 0.05, 1.0);
		q.total = clamp(tics, 1, 16);
		q.tleft = q.total;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		if (tleft <= 0) return;
		double a = amp * tleft / double(total) / 3.2;
		tleft--;
		A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}

	States { Spawn: TNT1 A 20; Stop; }
}

// The adrenaline meter, carried with the player from level to level (an EventHandler
// is rebuilt on every map).
class RSQSM_AdrToken : Inventory
{
	double meter;
	int    smokeLeft;      // tics of the smoke's slow motion carried to the next level (clock.zs WorldUnloaded / WorldLoaded)
	double smokeDepth;
	bool   smokeMove;
	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.KEEPDEPLETED
	}
}

// FOR OTHER MODS, found by name (nothing links): GetInt("adrenaline.add", "", points) adds to
// the shared adrenaline meter (nothing while the meter is off) and answers the meter after it,
// 0..100. GetInt("adrenaline") reads it. GetInt("slowmo.active") (or "active") is 1 while the world
// is slowed (held, a pulse, or easing), 0 when not or stood down -- RSQ_Score's slow-motion bonus and the
// Gun Bonsai VR patch's slow-motion perks read it; GetInt("scale") is the world's speed in permille.
// START SLOW MOTION (2026-11-02): GetInt("start", who, ms, speed) -- deliberate, never refused for time --
// or GetInt("start.auto", who, ms, speed) -- automatic: waits out the cooldown. GetInt("start.bossfight", "", ms, speed) is RSQ
// Miniboss's landing only: automatic (the countdown bar shows), under the "Miniboss" switch, no shared cooldown. The first two need the Triggers page's
// "Other / Unknown Mods" switch on (rsqsm_auto_other). who: a name for the trigger log; ms: the hold (0 = 4 s); speed: the world's speed 0.05..1
// (0 = the player's World Speed slider). Answers 1 let in, 0 refused. Call it from synced play code (the
// same on every machine, e.g. a WorldTick or an actor's tic); from one machine's local code, send the
// network event `rsqsm_start:<who> <ms> <speed %> <flags>` instead (flags 1 = automatic).
// EDGE ARROWS (2026-11-09, arrows.zs; RSQ Miniboss points at its arriving thralls and the miniboss with them):
// GetInt("arrow.add", key, rgb, size, actor) puts a DOWN-style HUD edge arrow (the Turn Marker art and row, the >75 degree
// rule, behind you = at the bottom) on the console player's HUD, pointing at the actor in colour 0xRRGGBB, shown only while
// the actor is more than 75 degrees off his view; size 1.0 normal, 1.5 big (0 = 1.0; 0.5..2). Several at once; the same key
// on the same actor again recolours / resizes it in place. GetInt("arrow.clear", key, 0, 0, actor) takes it off (actor
// null: every arrow with that key). An arrow also goes when its actor dies or is gone, and with the map. Hidden while the
// console player is DOWN (DOWN's own arrows first). Answers 1; arrow.add answers 0 for no living actor or a full list (32).
// From synced play code only.
// GRAPPLE 2.0 (2026-11-13): "g2.slow" / "g2.addtime" / "g2.slam" / "g2.fullspeed" (in GetInt below; clock.zs G2Slow ...).
// -1: unknown request.
// The Gun Bonsai VR patch's Adrenaline upgrade charges it on melee kills.
class RSQSM_Service : Service
{
	private transient RSQSM_Clock keptClock;
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		// "scale" FIRST (performance, 2026-11-27): every series effect that keeps its own clock asks it every tic, each one
		// (the saber's sparks and smoke, Melee's sparks, Grenade's blasts, FlashFlare's fire, the Whip, Grapple), so it was
		// the request asked most and the eighth tested. Each request matches at most one test below, so answering it here
		// gives exactly what it got there (the same -1 without a clock); every other request costs one more test.
		if (request ~== "scale")
		{
			// ONE CLOCK (work order item 6; codereads/SlowMo.md step 3): the clock is kept here, not found by name among
			// every handler of every mod at each ask (every spark, ring and blast of the series asks each tic). A new map
			// or a load removes the old clock, and a removed object reads as nothing: it is found again then.
			if (!keptClock) keptClock = RSQSM_Clock.Get();
			let sc = keptClock;
			if (!sc) return -1;
			return int(clamp(sc.scale, 0.0, 1.0) * 1000);
		}
		// EDGE ARROWS (arrows.zs): before the clock, they do not need it
		if (request ~== "arrow.add" || request ~== "arrow.clear")
		{
			let ar = RSQSM_Arrows.Get();
			if (!ar) return 0;
			if (request ~== "arrow.add") return ar.AddArrow(stringArg, Actor(objectArg), intArg, doubleArg);
			return ar.ClearArrows(stringArg, Actor(objectArg));
		}
		let c = RSQSM_Clock.Get();
		if (!c) return -1;
		// "down" (is player intArg DOWN), asked every tic by several mods, answered here rather than after twenty other tests:
		// none of them is "down", so it reached DownAsk at the bottom just the same (performance, 2026-11-27)
		if (request ~== "down") return DownAsk(request, intArg, objectArg);
		if (request ~== "echo.hold") return RSQSM_Reverb.EchoHold(intArg);
		if (request ~== "adrenaline.add") { c.AddAdrenaline(intArg); return int(c.adr); }
		if (request ~== "adrenaline") return int(c.adr);
		if (request ~== "slowmo.active") return (!c.StoodDown() && c.Active()) ? 1 : 0;
		// slow motion is doing something this tic (1) or not (0), and how slow, in permille
		// of full speed (1000 = not slowed) -- the Gun Bonsai VR patch's slow-motion perks
		if (request ~== "active") return (c.Active() && !c.StoodDown()) ? 1 : 0;
		if (request ~== "scale") return int(clamp(c.scale, 0.0, 1.0) * 1000);
		// HELD OR PULSING, NOT JUST EASING BACK (owner 2026-10-31: the ring slows time even while slow motion eases out):
		// 1 while something is still asking for slow motion (the held toggle or a pulse), 0 once it is only fading back
		if (request ~== "running") return (!c.StoodDown() && (c.target < 0.9999 || c.DodgeOn())) ? 1 : 0;
		// FOR A SCORER (RSQ Score, 11-03; its sheet C2, C3): WHAT is slowing the world now. "trigger.auto": 1 an automatic
		// trigger (one that waits out the cooldown: Score's own pulses, the miniboss window, Gun Bonsai VR's perks, a
		// reload, an unknown mod), 0 a deliberate one (the key, the wrist cross, the burst, the Wheel, a shove, a parry,
		// a block, the cigarette), -1 nothing slowing. The held toggle is deliberate; a pulse is whatever let it in; the
		// ease back out keeps the answer of what ran. "trigger.score": 1 while the pulse running is Score's own (its big
		// moment or hit-stop, ResolvePulses), 0 another's, -1 nothing slowing.
		if (request ~== "trigger.auto")
		{
			if (c.StoodDown() || !c.Active()) return -1;
			if (c.DodgeOn()) return 0;                      // a shootdodge is his own (11-03)
			if (c.pulseUntil > level.maptime) return c.pulseAuto ? 1 : 0;
			if (c.on) return 0;
			return c.pulseAuto ? 1 : 0;
		}
		if (request ~== "trigger.score")
		{
			if (c.StoodDown() || !c.Active()) return -1;
			return (c.pulseUntil > level.maptime && c.pulseSrc == "score") ? 1 : 0;
		}
		// GRAPPLE 2.0 (clock.zs G2Slow / G2AddTime / G2Slam / G2Free; README "For other mods"). objectArg: the player's pawn
		// (a PlayerPawn; anything else: no player, the switches read as the world's). From synced play code only.
		//   "g2.slow", reason, tics      start (or extend to at least) a game slow of `tics` real tics, the reason under the
		//                                world bar; 1 let in, 0 refused (Other / Unknown Mods off, held on, stood down)
		//   "g2.addtime", reason, tics   `tics` more on the slow running now; 1 added, 0 nothing running (or refused)
		//   "g2.slam"                    Grapple-Slam (its own row): Barrel Near You's slow; 1 let in, 0 its row off / refused
		//   "g2.fullspeed", "", tics     tics > 0: his own movement at full speed for that long (1); tics 0: 1 when it is at full
		//                                speed now, 0 while Slow Me Too slows it. The factor to multiply motion by is then 1.
		if (request.Left(3) ~== "g2.")
		{
			let pmo = PlayerPawn(objectArg);
			int pn = (pmo && pmo.player) ? pmo.PlayerNumber() : -1;
			if (request ~== "g2.slow") return c.G2Slow(stringArg, intArg, pn) ? 1 : 0;
			if (request ~== "g2.addtime") return c.G2AddTime(stringArg, intArg, pn) ? 1 : 0;
			if (request ~== "g2.slam") return c.G2Slam(pn) ? 1 : 0;
			if (request ~== "g2.fullspeed") return c.StoodDown() ? 1 : c.G2Free(pn, intArg);
			return -1;
		}
		if (request ~== "start" || request ~== "start.auto")
			return c.Start(stringArg.Length() ? stringArg : "service", intArg, doubleArg, request ~== "start.auto") ? 1 : 0;
		// THE BOSSFIGHT LANDING (owner 2026-11-09: the countdown bar always shows during a game slow): RSQ Miniboss's arrival.
		// A GAME slow (automatic: the countdown bar and its BOSSFIGHT line show, Adrenaline on or off) under the Triggers page's
		// "Miniboss" switch, with no shared cooldown (it neither waits one out nor starts one), so the thrall windows that
		// follow still get their slow motion. "start" was used before: deliberate, so with Adrenaline on no bar showed.
		// RSQ MELEE'S LAUNCHED BARREL (owner 11-12 05:11: "contextual slo mo ... 3 seconds or explosion, whichever happens
		// first"): "start.barrel" a game slow (the countdown bar, its line BARREL), no shared cooldown, under the Other /
		// Unknown Mods switch; "stop" stringArg the trigger's name: that slow, if it is the one running, ends now.
		// "down.target" objectArg a monster: 0 not a DOWN target; else 1 + the step of the bar its player is in now (1 the
		// bottom third, 2 the middle, 3 the top). BD22 VR Reloaded's LegenDoom drops ask at its death (owner 11-12 14:11).
		// "down.plain" intArg 1 / 0: while 1, a DOWN's target is the monster that downed you as it stands, not swapped for a
		// Champion and not boosted (down.zs plainOnly; the Tutorial's DOWN room asks). 1 set, 0 no DOWN handler
		if (request ~== "down.plain")
		{
			let dp = RSQSM_Down(RSQSM_CvKeep.Handler("RSQSM_Down"));
			if (!dp) return 0;
			dp.plainOnly = intArg != 0;
			return 1;
		}
		if (request ~== "down.target")
		{
			let dn = RSQSM_Down(RSQSM_CvKeep.Handler("RSQSM_Down"));
			let who = Actor(objectArg);
			if (!dn || !who) return 0;
			for (int i = 0; i < dn.tMon.Size(); i++)
				if (dn.tMon[i] == who) return clamp(3 - dn.TierAt(dn.Elapsed(dn.tPn[i])), 1, 3);
			return 0;
		}
		if (request ~== "start.barrel")
			return c.Trigger("barrel", RSQSM_Clock.CAT_OTHER, intArg > 0 ? intArg : 3000, doubleArg > 0 ? clamp(doubleArg, 0.05, 1.0) : c.Depth(), true, -1, "BARREL", false) ? 1 : 0;
		// "stop.any" (owner 2026-12-15 17:11: "ground pound should cancel slow mo"): whatever game slow is running ends
		// now, whoever asked for it (RSQ Melee's Ground Pound in the air: the kick's slow motion ends as you drop). 1
		// ended, 0 none was running
		if (request ~== "stop.any")
		{
			if (c.pulseUntil <= level.maptime) return 0;
			c.pulseUntil = level.maptime;
			return 1;
		}
		if (request ~== "stop")
		{
			if (c.pulseUntil <= level.maptime || !(c.pulseSrc ~== stringArg)) return 0;
			c.pulseUntil = level.maptime;
			return 1;
		}
		// A SCORE LIFE'S SLOW MOTION (2026-11-16, design/DOWN_LIVES_MINIBOSS_TIERS.md 3 and BANNERS_AND_HUD.md 6): RSQ Score asks
		// by name. stringArg "life.used" (a life spent: 5 s, reason -1UP) or "life.up" (a life earned by Score's target: as
		// long as its +1UP banner shows, reason 1UP); intArg ms (0: 5000 / 2500); objectArg the player's pawn. A GAME slow
		// at the World Speed slider's speed: the world bar and its reason show (as the revive's), its switch Score New Life
		// (rsqsm_trig_life, owner 2026-12-07; none until then), no shared cooldown (it neither waits one out nor starts one). As the revive's: the player is slowed from this tic (a
		// lit cigarette keeps its full-speed walk). 1 let in, 0 refused (held on, stood down), -1 not one of the two.
		if (request ~== "start.reward")
		{
			bool used = stringArg ~== "life.used";
			if (!used && !(stringArg ~== "life.up")) return -1;
			let pmo = PlayerPawn(objectArg);
			int pn = (pmo && pmo.player) ? pmo.PlayerNumber() : -1;
			int ms = intArg > 0 ? intArg : (used ? 5000 : 2500);
			bool ok = c.Trigger(used ? "life.used" : "life.up", RSQSM_Clock.CAT_LIFE, ms, c.Depth(), false, pn);
			if (ok && pn >= 0 && c.smokeUntil[pn] <= level.maptime) c.freeUntil[pn] = min(c.freeUntil[pn], level.maptime);
			return ok ? 1 : 0;
		}
		if (request ~== "start.bossfight")
		{
			int ms = intArg > 0 ? intArg : RSQSM_Clock.START_MS;
			double depth = doubleArg > 0 ? clamp(doubleArg, 0.05, 1.0) : c.Depth();
			return c.Trigger("bossfight", RSQSM_Clock.CAT_MINIBOSS, ms, depth, true, -1, "", false) ? 1 : 0;
		}
		// THE COUNTDOWN (countdown.zs): tics of real time until full speed while any slow motion runs, -1 when none
		if (request ~== "countdown") return c.cdOn ? int(ceil(c.cdLeft)) : -1;
		// DOWN (down.zs, v3): "down" / "down.hold" intArg player -> 1 while he is DOWN (RSQ Score leaves its lives alone then),
		// "down.any" any player, "down.redmap" 1 while the console player is DOWN with his Red Map row on (RSQ Glow In The
		// Dark), "down.left" real tics left on DEATH IN (-1 not DOWN), "down.mark" / "down.target" objectArg a monster -> 1
		// while it is a living DOWN target (RSQ VisualRewards keeps its bar up), "down.bank" (stringArg "health" / "armor",
		// intArg player, doubleArg amount -> 1 banked: RSQ VisualRewards' bits flown into the plate)
		// "down.help" intArg player: a friend is on him this tic (ask every tic): DEATH IN stands still and the bar fills at
		// twice the speed it drains; full, he is up (down.zs HelpAsk). 1 he is DOWN, 0 he is not (RSQ Companion asks)
		if (request ~== "down.help") { let dh = RSQSM_Down.Get(); return (dh && intArg >= 0 && intArg < MAXPLAYERS) ? dh.HelpAsk(intArg) : 0; }
		// "down.friend" intArg player, objectArg who: a friend puts him DOWN, no kill owed (down.zs FriendDown). 1 he is DOWN now
		if (request ~== "down.friend") { let df = RSQSM_Down.Get(); return df ? df.FriendDown(intArg, Actor(objectArg)) : 0; }
		if (request ~== "down.bank") { let d = RSQSM_Down.Get(); return (d && d.Bank(intArg, stringArg, doubleArg)) ? 1 : 0; }
		if (request.Left(4) ~== "down") return DownAsk(request, intArg, objectArg);
		return -1;
	}
	// "down.plate": the DOWN panel's anchor in the world -- none since 11-07 07:50 (the panel is on the HUD layer): null, so
	// VisualRewards' banking bits fly to the player himself
	override Object GetObject(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		return null;
	}
	static clearscope int DownAsk(String request, int n, Object o = null)
	{
		let d = RSQSM_Down(RSQSM_CvKeep.Handler("RSQSM_Down"));
		if (!d) return -1;
		if (request ~== "down" || request ~== "down.hold") return d.IsDown(n) ? 1 : 0;
		if (request ~== "down.any") return d.AnyOn() ? 1 : 0;
		if (request ~== "down.redmap")
		{
			if (!playeringame[consoleplayer] || !d.IsDown(consoleplayer)) return 0;
			let cv = RSQSM_CvKeep.Get("rsqsm_down_redmap", players[consoleplayer]);
			return (!cv || cv.GetBool()) ? 1 : 0;
		}
		if (request ~== "down.left") return d.Left(n);
		// FOR THE DOWN PANEL'S DRAWING (2026-11-16; design/BANNERS_AND_HUD.md "Banner service contract"), intArg player:
		//   "down.count"     the DOWNs since his last Score life spent (this DOWN included while he is DOWN; 0 none yet)
		//   "down.uphealth"  the health he would get up with now, permille of max health (1000 / 660 / 330 by that count)
		//   "down.owed"      kills owed in this DOWN (-1 not DOWN); "down.killed" of them killed (-1 not DOWN)
		if (request ~== "down.count" || request ~== "down.uphealth")
		{
			if (n < 0 || n >= MAXPLAYERS || !playeringame[n] || !players[n].mo) return -1;
			let w = RSQSM_DownWatch(players[n].mo.FindInventory("RSQSM_DownWatch"));
			int k = w ? w.downs : 0;
			if (request ~== "down.count") return k;
			return int(RSQSM_Down.UpHealthShare(d.IsDown(n) ? k : k + 1) * 1000 + 0.5);
		}
		if (request ~== "down.owed") return d.IsDown(n) ? d.owed[n] : -1;
		if (request ~== "down.killed")
		{
			if (!d.IsDown(n)) return -1;
			int k = 0;
			for (int i = 0; i < d.tPn.Size(); i++) if (d.tPn[i] == n && d.tDead[i] == 1) k++;
			return k;
		}
		if (request ~== "down.mark" || request ~== "down.target") return d.IsTarget(Actor(o)) ? 1 : 0;
		return -1;
	}
	// FROM A HUD (ui scope). "countdown": as above. "countdown.bottom": the screen pixel row just under the countdown bar's
	// slot while its row is on (RSQ Score moves its combo rows below it, by name), -1 when the bar is switched off.
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let c = RSQSM_Clock(RSQSM_CvKeep.Handler("RSQSM_Clock"));
		if (request ~== "countdown") return (c && c.cdOn) ? int(ceil(c.cdLeft)) : -1;
		if (request.Left(4) ~== "down") return DownAsk(request, intArg, objectArg);
		if (request ~== "countdown.bottom")
		{
			if (!c || (c.rival && (rsm_yield ? 1.0 : 0.0) != 0) || !RSQSM_Countdown.AnyOn()) return -1;
			return RSQSM_Countdown.Bottom();
		}
		// THE MENU: "menu.locked", "LeanDodge" -> 1 while the Gun Bonsai VR patch is loaded and the console player has
		// not learned Lean Dodge (LeanOn: the upgrade gates the Lean Out of Bullets row), else 0. From GbRefresh's cache.
		// Not in a game: 1 (nothing is learned yet).
		if (request ~== "menu.locked")
		{
			if (gamestate != GS_LEVEL || !c) return 1;
			if (!(stringArg ~== "LeanDodge")) return 0;
			int g = c.Gb(consoleplayer, 'LeanDodge');
			return (g >= 0 && g < 1) ? 1 : 0;
		}
		return -1;
	}
}


// LEAN DODGE 2 (Gun Bonsai VR, GBOVR_TREES.md 4.9): while the world is slowed, a monster's claw (a hit up close whose
// inflictor is the monster itself) misses a player leaning across its line -- the lean the rounds already read (body.zs).
// Inert without the patch (Gb -1) and below level 2.
class RSQSM_ClawDodge : Inventory
{
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE }
	override void AbsorbDamage(int damage, Name damageType, out int newdamage, Actor inflictor, Actor source, int flags)
	{
		let pmo = PlayerPawn(Owner);
		if (!pmo || !pmo.player || damage <= 0 || !source || source.player || inflictor != source || (flags & DMG_EXPLOSION)) return;
		let c = RSQSM_Clock.Get();
		if (!c || c.scale > 0.95 || c.Gb(pmo.PlayerNumber(), 'LeanDodge') < 2 || !RSQSM_Clock.LeanOn(pmo.PlayerNumber())) return;
		if (pmo.Distance2D(source) > source.radius + pmo.radius + 72) return;
		let b = RSQSM_Body(RSQSM_CvKeep.Handler("RSQSM_Body"));
		if (!b) return;
		int n = pmo.PlayerNumber();
		Vector2 leanV = (b.leanX[n], b.leanY[n]);
		if (leanV.Length() < 1) return;
		Vector2 dir = (pmo.pos.xy - source.pos.xy);
		if (dir.Length() < 0.01) return;
		dir = dir.Unit();
		double across = abs(dir.x * leanV.y - dir.y * leanV.x);
		if (across < 2.0) return;	// leaning along the claw's line is no dodge
		newdamage = 0;
		let sc = RSQSM_Lookup.Find("RS_ScoreService").Next();
		if (sc) sc.GetInt("touch", "lean", n, 0, source);
		if ((rsqsm_debug ? 1.0 : 0.0) != 0) Console.Printf("RSQ_SlowMo: leaned out of %s's claw (%.1f across its line)", source.GetClassName(), across);
	}
}