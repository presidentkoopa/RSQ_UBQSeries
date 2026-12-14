// THE TUTORIAL (the Training Room until 2026-12-14) -- RSQ Controls' arcade hall of booths, the map RSQTRAIN
// (design/TRAINING_CONCEPT.md; phase 1 and 2, 2026-12-12; the owner's first desktop play, 2026-12-14).
//
// 2026-12-14c (the owner blocked, 06:22: "stop with all the fucking text ... make the fucking doors open after the rank up
// demo"; his design at 06:25: "ONE SIGN ON THE WALL per room, with the room's name and the conditions for clearing it.
// Nothing else floating"; notes 27, 30, 31). THIS SECTION WINS over everything below:
//   THE WORDS are one wall sign per room, a TEXTURE flat on the face of the booth's north door (it faces the way in, at
//     eye height, over the BEGIN / REPEAT plates; it rises with the door on a pass): RQSGkkss, drawn by
//     tools/training/gen_training_signs.py, put on the line SIGN_LINE + k by gen_training_map.py. Its state shows the
//     progress (SignState / SignTick): a condition turns green when done; MONSTER RANK TESTS lights COMMON, GREEN, BLUE
//     as they are reached. The specials wing's cabinets and the hall's / colour gallery's ways have their own wall signs.
//     Nothing is held in the air any more: no booth words over the row, no host lines, no cheers, no labels over a
//     drill's things, no countdown numbers (rings and beeps), no arcade wall, no gallery names (SetTalk, SetSign,
//     SayText, CheerFlush, HoldB, Once, AreaUp keep their callers but draw nothing). rsqct_train_text is 1.0.
//   NO SCORING (note 27): no booth score or time, no bests (rsqct_train_best unread), no grade, no board, no award.
//   MONSTER RANK TESTS (note 31, "waits forever"): Brutal Doom leaves live ISMONSTER actors behind a death (the crawling
//     DyingImpNoArm, its Dying_Headshot hitbox: health 9999, never dies), so "no monster left in the booth" never came
//     true. Only a FIGHTER counts (IsFighter: a See state, no NOCLIP), for the waves, the gallery and the Boss; a wave is
//     also cleared when its own kills are in. The rank-up comes the tic the wave is cleared, the next wave RANK_GAP (50
//     tics) later at the new tier; after the third (Common, Green, Blue) the booth passes and its door opens.
//   THE TACTICAL RIG passes on holster and draw by the main hand and by the off hand (any order); its sign turns each
//     hand's line green.
//
// 2026-12-14 (second playtest, /notes/playtest_notes_2026-12-14b.md items 2, 3, 4, 7, 9, 12, 13, 14, 16, 20, 21): THIS
// SECTION WINS over the older notes below where they disagree.
//   BUTTONS: only BEGIN and REPEAT, in the whole Tutorial (RSQCT_Button: kind 1 BEGIN, 2 REPEAT). The entrance has one
//     BEGIN under WELCOME TO THE RSQ TUTORIAL. READY TO BEGIN? (it opens the hall's door). Each booth asks with BEGIN (in
//     the middle: the shot fired without aiming begins) and REPEAT (on its right). BEGIN plays the show, then the drill;
//     REPEAT says the words again and plays the show again (in THE TACTICAL RIG it also brings the mirror back). The row is
//     up only while the booth waits for the player; during the drill one REPEAT stands on the east wall. No NO, no SKIP
//     plate or button, no AGAIN?, nothing after a pass: ONE congratulation (the host's pass line; the sign shows the
//     score), the door opens. (The console's "netevent rsqct_answer 3" still skips a booth: the test rig's, no button.)
//   THE MIRROR: only THE TACTICAL RIG. After its warning and the 3-2-1 it stands up and STAYS until the room's task is
//     done, then goes (MirrorUp / MirrorKeep / MirrorDown: Tactical Rig's HELD mirror, RSQTR_RigService's play-scope
//     "mirror.show" with intArg -1, "mirror.up", "mirror.hide"; asked again only when "mirror.up" says it is down, e.g.
//     after a load. An older rig with no held show gets its ui show every tic, which only keeps it up: never a hide and
//     a show). Every other booth's show is the ghost hand alone.
//   THE TACTICAL RIG'S TASK: holster and draw with the MAIN hand and with the OFF hand, four steps counted per hand
//     (Tactical Rig's own network events rsqtr_holster / rsqtr_holster_off, confirmed by "rig.holster"; "rig.drawtic"
//     hand 0 and hand 1), shown on the booth's sign as they are done. The kit: two guns, one in the main hand.
//   MONSTER TIERS is booth 2 (the stages), where the SHOOTING GALLERY was: three waves of three, the World Tier one colour
//     up after each of the first two, the owner's words with the real numbers. The SHOOTING GALLERY (six targets, one
//     reload) moved to booth 9. Both count monsters in their booth, so nothing spawns past what the drill needs.
//   BIG WORDS: every word the room holds is drawn at Tutorial Text Size (rsqct_train_text, 2.0: twice Visual Rewards'
//     normal), and each block of lines hangs on its own spot (a Board), top line first, rebuilt whole when it changes.
//   ONLY THE AREA YOU ARE IN HAS WORDS UP (AreaOf / AreaUp / AreaDown): Visual Rewards keeps 24 words and 256 letters at
//     once and drops the oldest held word past that, and the room used to hold about a hundred at its start (most of its
//     signs were never drawn). Now: the entrance, one booth, the hall's middle, one wing cabinet, the gallery, the exit.
//   LIVE BUTTON NAMES: a booth's words name a button from the player's own bindings ("{+wr_wheel}" in WHAT: KeyWords),
//     as the controller button it is in QuestZDoom (R GRIP + R STICK CLICK); an action bound to nothing says NOT BOUND!
//     in red, and where to bind it.
//
// 2026-12-14, THE OWNER'S NOTES (/notes/tutorial_feedback_2026-12-14.md; he was blocked: "I cannot progress further into
// this training map until you make these changes"):
//   ASK FIRST (notes 3, 6, 11). Nothing in a booth spawns until the player says so. Walk in: the booth's words stand over
//     a row of three big buttons across the room (RSQCT_Button, props.zs): its NAME, what to do in a line or two, and
//     READY? SHOOT YES. YES plays the show (the mirror or the ghost hand), then the drill; NO skips the booth; REPEAT says
//     it again (and plays the show again). A button answers to a shot, a punch, a hand touching it, or Use while looking
//     at it (ButtonsTick); the console's "netevent rsqct_answer <1 yes | 2 no | 3 repeat | 4 skip>" answers too (the rig).
//     During the drill a REPEAT and a SKIP button stand on the east wall by the old SKIP plate (which still works). A
//     passed booth asks AGAIN? (YES plays it again); walking back into a booth asks again. The entrance asks PLAY THE
//     TUTORIAL? the same way (NO goes to the game) before its door opens. Idle for 12 s: the booth's words come back, never
//     a bare READY?.
//   THE KIT (note 16). Every booth starts by setting what the player carries for it (SetKit): every gun he owns gets
//     rounds, the gallery puts its reloading gun in his hand, the HOLSTERS rack takes its two guns from him first so the
//     rack's pickups are real (a gun he still holds after that gets no pickup: it already counts), THE WHEEL counts a gun
//     already in a hand as picked. Nothing ever asks him to pick up a gun he holds.
//   WORDS GO (note 15). Every word a drill holds over a thing is kept in a list (HoldB) and taken down when the thing is
//     picked up (a pickup becomes an item in his inventory: it is not removed, so Visual Rewards kept drawing its word
//     where it lay), is gone, or the booth ends (WordsTick, WordsClear).
//   THE MIRROR WARNS (notes 1, 2, 17). Booth 1 says A MIRROR WILL APPEAR IN FRONT OF YOU before anything happens; after
//     YES a countdown (3, 2, 1) pops where the copy of you will stand, then Tactical Rig's mirror stands up. HOLSTERS, THE
//     TRENCH, CHECK YOUR WATCH and THE BOSS (with RSQ Boss) put the mirror up the same way while the ghost hand plays the
//     move (Tactical Rig's mirror now shows hands, and copies the ghost hand: TacticalRig/zscript/rsqtr/mirror.zs).
//   MONSTER TIERS (note 12, was THE COLOUR RUN). In order: RSQ ARCADE HAS MONSTER TIERS / THEY RANK UP OR DOWN WITH YOUR
//     PLAY; LET'S RANK UP: KILL A FEW; a wave; then the REAL World Tier goes up one (RSQ Monsters' rsq_mon_worldtier, as
//     RSQ Boss's Rank writes it: every monster follows with RSQ Monsters' own tier flash) and the words say what it means
//     with the real numbers read back at that moment: RANKED UP! / MONSTERS ARE NOW GREEN: / FASTER, STRONGER / YOU DEAL
//     +10% DAMAGE, 16% CRIT (RSQ Boss's "power.colour", RSQ Score's "crit.chance.base", by name). Twice, three waves. The
//     World Tier and RSQ Boss's Rank are put back as they were when the booth ends (and when the map is left).
//   NAMES (pending rename): THE TACTICAL RIG, SHOOTING GALLERY, HOLSTERS, THE WHEEL, THE HEAVY BAG, BARREL ALLEY, THE
//     TRENCH, CHECK YOUR WATCH, MONSTER TIERS, THE BOSS (its coin plate still flashes INSERT COIN). US spelling.
//
// WHAT IT IS (owner, 12-12 13:34: "Training Room", in RSQ Controls, it may use the whole series; 13:42: "have fun with it
// ... a fun roster of monsters to coach new players"; 13:45: "this is Doom Arcade, not an insult simulator"): one map,
// built by tools/training/gen_training_map.py, a lit corridor of booths. Each booth teaches ONE move: you walk in, its host
// (a monster on a podium, an arcade cabinet's mascot) and Tactical Rig's ghost hand SHOW it, then it is yours; the booth
// knows when you did it, its door opens, Glow In The Dark rolls a green wave out of it, Visual Rewards pops, Score pays, and
// the sign over its door says PASSED with the booth's score and time (and NEW BEST! when it beats the saved best). The next
// booth's floor pulses amber. The core path:
//   1 THE TACTICAL RIG  Show On My Body stands the mirror up with every place lit; passed on a holster or a draw
//                       (Tactical Rig's own network events), or Measure Height
//   2 SHOOTING GALLERY  Common-colour zombies arrive on beams over the stages, TARGET! over each; the gun in your hand
//                       is left with a few rounds on purpose; passed on 6 kills and one reload
//   3 HOLSTERS          two guns on the rack; passed on a holster and a draw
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
//   9 MONSTER TIERS     three waves on beams, the World Tier one colour up after each of the first two (2026-12-14, see
//                       above); each colour named in the world as it lands. Passed: all three cleared
//  10 THE BOSS          the Boss meter fills on the wall; INSERT COIN: step on the coin plate (or, with RSQ Boss loaded,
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
	const TID_METER = 5;             //   booth 10's Boss meter
	const TID_TARGET = 10;           //   targets: the stages' (+0 .. +5), the bags, the dummy, the pen, the gallery, the Boss
	const TID_GUN = 20;              //   gun spots (the rack's two, the wall's four), the barrel shelf, the crate, the coin
	const TID_TURRET = 30;           //   the heavy bag's turret
	const TID_BEGIN = 40;            //   the question's row (2026-12-14b): + 0 BEGIN (middle), + 2 REPEAT (its right)
	const TID_REP = 42;
	const TID_SREP = 43;             //   the drill's own REPEAT, on the east wall
	const TID_TALK = 45;             //   the booth's words, over the row

	// booth states (ST_SKIPPED: only the test rig's console skip, "netevent rsqct_answer 3")
	enum EState { ST_WAIT, ST_SHOW, ST_DO, ST_PASSED, ST_SKIPPED, ST_DARK, ST_ASK };
	// THE QUESTIONS (2026-12-14b): the buttons' answers (A_SKIP: the console's only), and what the row asks now
	enum EAnswer { A_NONE, A_BEGIN, A_REPEAT, A_SKIP };
	enum EQuestion { Q_NONE, Q_START, Q_READY };
	const ANSWER_GAP = 15;           // tics between two answers (one burst of fire answers once)
	const ANSWER_ARM = 35;           // a row is heard only this long after it went up (a burst still firing at the last target)
	const TOUCH_SLACK = 6;           // a hand this close to a button's box touches it
	const COUNT_TICS = 105;          // the mirror's countdown: 3, 2, 1
	const SHOW_PLAIN = 35;           // a show with nothing to play (no Tactical Rig, or no move for this booth)
	const SHOW_GHOST = 80;           // a ghost hand's move (ghost.zs DEMO_TICS 70) and a breath

	// the show's length: BoothDemo (the mirror's countdown, COUNT_TICS, then one ghost move, 70 tics: ghost.zs DEMO_TICS)
	const NAG_TICS = 420;            // 12 s with nothing done: the booth's words again (never a bare READY?)
	const FLARE_EVERY = 12;          // GITD's flare lasts 18 tics (handler.zs FLARE_TICS): asked again every 12, a pulse
	const CHEER_TICS = 35;           // a cheer held over the host this long
	const TEXT_SIZE = 1.0;           // Tutorial Text Size's default (rsqct_train_text): x Visual Rewards' size 1
	// THE WALL SIGNS (2026-12-14, the owner at 06:25): line id SIGN_LINE + k (gen_training_map.py SIGNS), texture
	// RQSGkkss (gen_training_signs.py): kk the sign, ss its state
	const SIGN_LINE = 900;
	// THE TACTICAL RIG's four steps (rigDone bits), in the order the sign lists them
	const RIG_MAIN_HOLSTER = 1;
	const RIG_OFF_DRAW = 2;
	const RIG_OFF_HOLSTER = 4;
	const RIG_MAIN_DRAW = 8;
	const RIG_ALL = 15;
	// MONSTER TIERS (booth 2): three waves of TIER_WAVE, the World Tier one colour up after each of the first two
	const TIER_WAVES = 3;
	const TIER_WAVE = 3;
	// THE SHOOTING GALLERY (booth 9)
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
	const C_GRAY = 0x909090;
	const C_RED = 0xFF4040;
	const C_CYAN = 0x40E0FF;

	// ---- THE BOOTHS' TABLE (owner 13:42 / 13:45): name on the sign, the mod it needs, its host per monster set, its lines.
	// (2026-12-14b: booth 2 is MONSTER TIERS, booth 9 the SHOOTING GALLERY: the owner's note 12)
	static const String NAMES[] = { "THE TACTICAL RIG", "MONSTER TIERS", "HOLSTERS", "THE WHEEL", "THE HEAVY BAG",
		"BARREL ALLEY", "THE TRENCH", "CHECK YOUR WATCH", "SHOOTING GALLERY", "THE BOSS" };
	// WHAT TO DO (2026-12-14, owner's note 11: "label every room with what it teaches"): one or two lines under the name,
	// shown before anything spawns. "{command}" is the button bound to that command now, by its controller name
	// (KeyWords; NOT BOUND! when nothing is: WhatOf)
	static const String WHAT[] = {
		"A MIRROR WILL APPEAR IN FRONT OF YOU|HOLSTER AND DRAW WITH EACH HAND",
		"RSQ ARCADE HAS MANY MONSTER TIERS|THEY RANK UP OR DOWN BASED ON YOUR PLAY",
		"GRAB A GUN OFF THE RACK|HOLSTER IT, THEN DRAW IT",
		"OPEN THE WHEEL: {+wr_wheel}|PICK EACH GUN ON THE WALL",
		"PUNCH: JAB, HOOK, UPPERCUT|THEN SWAT A FIREBALL",
		"PULL A BARREL TO YOUR HAND|THROW ONE AT THE DUMMY",
		"PIN A GRENADE, THROW IT OVER THE WALL|QUICK GRENADE: {+user1}",
		"LOOK AT YOUR WRIST|YOUR WATCH SHOWS YOUR CARD",
		"SHOOT 6 TARGETS|RELOAD ONCE: {+reload}",
		"FILL THE BOSS METER|CALL THE BOSS AND BEAT IT" };
	const PROMPT_READY = "READY? SHOOT OR TOUCH BEGIN";
	const WHERE_BIND = "BIND IT: OPTIONS > CUSTOMIZE CONTROLS";
	static const String HOST_DOOM[] = { "DoomImp", "BaronOfHell", "HellKnight", "Revenant", "LostSoul", "Demon", "Fatso",
		"Cacodemon", "ZombieMan", "Cyberdemon" };
	static const String HOST_BD[] = { "Imp", "BaronofHell2", "HellKnight2", "Revenant1", "TehLostSoul", "BullDemon",
		"Mancubus", "Cacodemon_", "RifleZombie", "TheCyberdemon" };
	// LINES: enter | show | do | pass | skip | miss (arcade calls, three words at most; the host's). The pass line is the
	// booth's ONE congratulation (2026-12-14b, owner's note 3)
	static const String LINES[] = {
		"PLAYER 1|WATCH!|HOLSTER AND DRAW|PERFECT!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|KILL A FEW!|PERFECT!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|HOLSTER IT!|GREAT!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PICK EACH GUN|BOOTH CLEAR!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PUNCH IT!|KNOCKOUT!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PULL A BARREL|BOOM!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|PIN AND THROW!|BOOM!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|CHECK YOUR WRIST|NICE!|SKIPPED|TRY AGAIN!",
		"GET READY!|WATCH!|SHOOT!|BOOTH CLEAR!|SKIPPED|TRY AGAIN!",
		"INSERT COIN|WATCH!|CALL THE BOSS|YOU WIN!|SKIPPED|TRY AGAIN!" };
	enum ELine { L_ENTER, L_SHOW, L_DO, L_PASS, L_SKIP, L_MISS };
	static const String CHEERS[] = { "NICE!", "GREAT!", "COMBO!", "PERFECT!" };
	static const String PUNCHES[] = { "JAB!", "HOOK!", "UPPERCUT!" };
	// the ghost hand's move each booth shows (BoothDemo; "" none): THE TACTICAL RIG's plays with its mirror
	static const String BOOTH_DEMO[] = { "holster", "", "holster", "", "", "", "nade", "watch", "", "pulse" };

	// MONSTER TIERS' waves: the monster of each (its colour is the World Tier's, or retiered in place: RunTick)
	static const String WAVE_DOOM[] = { "ZombieMan", "DoomImp", "ZombieMan" };
	static const String WAVE_BD[] = { "RifleZombie", "Imp", "RifleZombie" };

	// THE SPECIALS WING: cabinet i's name, the class that says its mod is loaded, its two lines, the ghost hand's move ("" none),
	// its turret's missile ("" none)
	static const String SPEC_NAME[] = { "SABER", "SHIELDSAW", "GRAPPLE", "WHIP", "DARK ROOM", "SLOW MOTION", "LASER" };
	static const String SPEC_CLASS[] = { "UBQS_Saber", "SSQ_ShieldSaw", "RSQGR_Service", "RSQWP_Service", "RSQFF_Service",
		"RSQSM_Service", "RSQLS_SightService" };
	static const String SPEC_LINES[] = { "SWING TO CUT|THROW IT ROUND", "SHIELDSAW: {ssq_draw}|BLOCK THE FIREBALL",
		"HOOK A WALL: {+rsqgr_hook}|FLY TO IT", "SWING WIDE|CRACK THE GROUND", "LIGHTS OUT!|LIGHT A FLARE",
		"CROSS YOUR WRISTS|OR {rsqsm_toggle}: TIME SLOWS", "POINT YOUR GUN|FOLLOW THE DOT" };
	static const String SPEC_DEMO[] = { "saber", "shield", "", "whip", "flare", "", "" };
	static const String SPEC_SHOT[] = { "", "DoomImpBall", "", "", "", "Rocket", "" };
	const NSPEC = 7;

	// THE COLOR GALLERY: the ladder (RS_TierLadder: 1 Common .. 13 White), a body for each cell, the colour, one line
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
	int cur;                        // the booth the player is in (0 none / the entrance / the hall / a side room)
	int total, passed;
	int lastTag;                     // (the debug log: the sector tag the player stands on)
	bool finished, leaving;

	Actor host[NT + 1];
	String hostLine[NT + 1];         // the line held over each host now
	int hostDance[NT + 1];           // tics left of the host's dance (a pass) or pose (the show)
	String signLines[NT + 1];        // what each sign holds now, "|"-separated
	int signRgb[NT + 1];
	String boardLines;
	int cheerUntil[NT + 1];          // the tic the host's cheer comes down (0 none)
	String cheerTxt[NT + 1];
	int pendCheerK;                  // a cheer asked this tic, said as the tic ends unless the booth passed in it (one
	String pendCheerTxt;             // congratulation per pass: owner's note 3)

	// booth 1 / 3: Tactical Rig's moves seen since the booth started; per hand (0 main, 1 off) for THE TACTICAL RIG
	int holsters, draws;
	int pendHolsterTic[2];           // a holster event's tic, confirmed by "rig.holster" while it is recent
	String pendHolsterGun[2], pendHolsterWas[2];   // the gun in that hand as the event came, and as the last tic ended
	int lastDrawTic[2];
	int rigDone;                     // THE TACTICAL RIG's steps done (RIG_*)
	// booth 9 (the gallery)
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
	// booth 2 (MONSTER TIERS)
	Array<Actor> runMobs;
	int waveNo, waveAt, runKills, waveStart;
	const RANK_GAP = 50;             // tics from a rank-up to the next wave's arrival (its beam: about a second more)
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
	// the ghost hand and the mirror: asked from play, sent from the console player's UiTick (they are ui-scope answers).
	// Every ask is kept with its tic; UiTick sends each new one once (several in a tic: the mirror and the ghost together),
	// and none older than 2 tics (a load does not play old asks again)
	Array<String> askList;
	Array<int> askListTic;
	ui int askSent;

	// THE QUESTIONS (2026-12-14b): the row of BEGIN / REPEAT up now (askK the booth, 0 the entrance (BEGIN only), -1 none)
	// and what it asks; the drill's own REPEAT (sideK); the booths' words over their rows
	Array<RSQCT_Button> rowBtns, sideBtns;
	int askK, askQ, askTic, sideK, lastAnswer;
	int pendK, pendWhat;             // an answer heard, acted on at the next WorldTick (never inside the button's own
	bool pendSide;                   // DamageMobj: the row it destroys may be the one being hit)
	bool useWasAns, entranceOpen;
	String talkLines[NT + 1];
	int talkRgb[NT + 1];
	bool talkPrompt[NT + 1];
	int showLen;                     // the show's length for the booth showing now
	// THE BOARDS (2026-12-14b): each block of lines (a booth's words over its row, its sign, the scoreboard) hangs on its
	// own invisible spot, its lines held top first so they read down (Visual Rewards stacks a spot's held words upward in
	// the order they were asked); a change takes the old spot away (its words go with it) and puts up a new one
	Actor talkBoard[NT + 1], signBoard[NT + 1];
	Actor scoreBoard;
	// THE AREA SHOWN (2026-12-14b): Visual Rewards keeps at most 24 words (WORD_CAP) and 256 letters (GLYPH_CAP) at once,
	// dropping the oldest held word for each new one past that: the room held about a hundred at its start, so most of its
	// words were never seen. Now only the area the player is in has its words up (AreaOf, AreaUp, AreaDown): the entrance,
	// one booth, the hall's middle, one cabinet of the specials wing, the color gallery, the exit
	int shownArea;
	Array<Actor> areaA;
	Array<String> areaT;
	int cellLine;                    // the color gallery's cell whose line is up (-1 none)
	// THE MIRROR (2026-12-14b, owner's notes 9, 13: one steady show for THE TACTICAL RIG, until its task is done).
	// mirrorPlace "" none wanted; mirrorHeld: Tactical Rig took it as a HELD show (its play-scope "mirror.show" with intArg
	// -1: no timer, until "mirror.hide"); mirrorLegacy: an older rig that has no held show (UiTick keeps it up)
	String mirrorPlace;
	bool mirrorHeld, mirrorLegacy;
	// THE WORDS A DRILL HOLDS OVER ITS THINGS (HoldB): taken down when the thing is picked up or gone, or the booth ends
	Array<Actor> wordA;
	Array<String> wordT;
	Array<int> wordK;
	// THE MIRROR'S COUNTDOWN: where the copy of you will stand, the tic it stands up, the number held there now
	Actor mirrorSpot;
	int mirrorAt;
	String countHeld;
	// HOLSTERS' rack: the pickups put out (their words go when taken), the guns taken from the player for it
	Array<Actor> rackPicks;
	Array<String> rackTaken;
	// MONSTER TIERS: the World Tier and RSQ Boss's Rank as they were (put back as the booth ends), the colour now
	bool ladder, tierTouched;
	int tierSaved, tierNow, tierShowAt, rankRestoreAt, cellsFixAt;
	double rankSaved;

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
		// a saved game brings all of it back as it was (the rows, the boards, the area shown); THE TACTICAL RIG's held
		// mirror is not saved by Tactical Rig: MirrorKeep asks it again (its "mirror.up" is 0)
		if (e.IsSaveGame) return;
		wheelTic = -1;
		pendHolsterTic[0] = -1;
		pendHolsterTic[1] = -1;
		askK = -1;
		sideK = -1;
		lastAnswer = -100;
		shownArea = -1;
		cellLine = -1;
	}

	override void WorldUnloaded(WorldEvent e)
	{
		if (!active) return;
		// god mode was the room's, not the game's: it goes with the room (a player who had it on keeps it)
		for (int i = 0; i < MAXPLAYERS; i++)
			if ((godSet & (1 << i)) && playeringame[i]) players[i].cheats &= ~CF_GODMODE;
		godSet = 0;
		// MONSTER TIERS left half-way (or its Rank not put back yet): the World Tier and the Rank as they were
		if (tierTouched) { SetWorld(tierSaved); tierTouched = false; rankRestoreAt = 1; }
		if (rankRestoreAt > 0) { RestoreRank(); rankRestoreAt = 0; }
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
		if (tag == TAG_COIN) return 10;
		return 0;
	}
	int BoothAt(Actor mo) { return BoothOfTag(TagOf(mo)); }

	// what booth k needs (the rule "a booth whose mod is missing is dark, its door open")
	bool Available(int k, PlayerPawn mo)
	{
		if (k == 1 || k == 3) return Svc("RSQTR_RigService") != null;
		if (k == 2) return Svc("RSQMN_RosterService") != null;   // MONSTER TIERS: RSQ Monsters' tiers are the lesson
		if (k == 4) return Svc("wr_RigService") != null;
		if (k == 5) return Svc("RSQML_Service") != null;
		if (k == 6) return Svc("RSQDG_ThrowService") != null;
		if (k == 7) return ClassThere("RSQGN_Grenade") || bd;
		if (k == 8) return Svc("RSQGC_GCopyService") != null;
		if (k == 9) return ReloadGun(mo) != null;                // THE SHOOTING GALLERY: a gun that reloads
		return k == 10;                  // THE BOSS needs nothing but monsters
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
			SetSign(k, NAMES[k - 1] .. "|NOT LOADED", C_GRAY);
			Log(String.Format("booth %d %s: dark, door open", k, NAMES[k - 1]));
		}
		for (int k = 1; k <= NB; k++)
		{
			if (st[k] != ST_DARK) SignState(k, 0);
			SpawnHost(k);
			// every booth's name and what it teaches, over its row, before you ever walk in (owner's note 11)
			SetTalk(k, NAMES[k - 1] .. "|" .. (st[k] == ST_DARK ? "NOT LOADED" : WhatOf(k)), st[k] == ST_DARK ? C_GRAY : C_GOLD, false);
		}
		// the entrance's door opens on BEGIN (EntranceAsk; 2026-12-14b)
		EntranceAsk(false);
		// the hall's middle: the way on and the side rooms are open from the start
		OpenTag(DOOR_HALL);
		OpenTag(TAG_SIDE + 1);
		OpenTag(TAG_SIDE + 2);
		// (the hall's, the side rooms' and the exit's words go up as the player walks in: AreaUp)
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
		return;     // (2026-12-14, the owner's note 27: no bests kept; rsqct_train_best is no longer read or written)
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
		return;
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
	// WORDS (Visual Rewards): a sign is held words over a spot; one word per line, each a line of its own (words.zs
	// stacks every held word on one actor). Without Visual Rewards nothing is drawn: the hosts' lines are printed instead.
	// TUTORIAL TEXT SIZE (2026-12-14b, owner's note 16: "can't read shit"): every size asked here is multiplied by
	// rsqct_train_text (2.0: twice Visual Rewards' normal word; Visual Rewards takes up to 4)
	static double TextK()
	{
		let c = CVar.FindCVar("rsqct_train_text");
		return c ? clamp(c.GetFloat(), 0.5, 3.0) : TEXT_SIZE;
	}
	static void Hold(Actor a, String txt, int rgb, double size)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word.hold", txt, rgb, clamp(size * TextK(), 0.3, 1.45), a);
	}
	static void Unhold(Actor a, String txt)
	{
		let vr = Svc("RSQVR_Service");
		if (vr && a) vr.GetInt("word.clear", txt, 0, 0, a);
	}
	// a one-off word (Visual Rewards draws these at its normal size: doubleArg is its seconds). Only for small news; what
	// must be read is held (Hold, a Board, the host's cheer)
	// (2026-12-14, the owner at 06:25: "Nothing else floating": the one-off words are gone; kept for the callers)
	static void Once(Actor a, String txt, int rgb, double secs) {}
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

	// A BOARD (2026-12-14b): the lines ("|"-separated) of one block on a fresh invisible spot at the anchor, top line first.
	// The old board (its spot) is taken away: its words go with it. A line may start with a colour mark: "~G" green (done),
	// "~R" red (a warning), "~C" cyan (the question), "~W" white; else the first line is rgb and the rest white. The first
	// line is the block's title (size big), the rest size small. Returns the new spot (null: no anchor).
	static Actor PutBoard(Actor anchor, Actor old, String lines, int rgb, double big, double small)
	{
		if (old && !old.bDestroyed) old.Destroy();
		if (!anchor) return null;
		let b = Actor.Spawn("RSQCT_Spot", anchor.Pos);
		if (!b) return null;
		b.angle = anchor.angle;
		Array<String> n;
		lines.Split(n, "|");
		// held from the bottom line up: Visual Rewards stacks a spot's held words upward in the order they are asked
		for (int i = n.Size() - 1; i >= 0; i--)
		{
			String t = n[i];
			int c = i == 0 ? rgb : C_WHITE;
			if (t.Left(1) == "~" && t.Length() >= 2)
			{
				String m = t.Mid(1, 1);
				if (m == "G") c = C_GREEN;
				else if (m == "R") c = C_RED;
				else if (m == "C") c = C_CYAN;
				else if (m == "W") c = C_WHITE;
				t = t.Mid(2);
			}
			if (t == "") continue;
			Hold(b, t, c, i == 0 ? big : small);
		}
		return b;
	}
	static String Plain(String lines)
	{
		Array<String> n;
		lines.Split(n, "|");
		String r = "";
		for (int i = 0; i < n.Size(); i++)
		{
			String t = n[i];
			if (t.Left(1) == "~" && t.Length() >= 2) t = t.Mid(2);
			if (t != "") r = r .. (r == "" ? "" : "\n") .. t;
		}
		return r;
	}

	// a sign's lines, "|"-separated: the first in rgb, the rest white (or their marks)
	// (2026-12-14, the owner at 06:25: the words are the booth's wall sign, a texture: SignState. Kept for the log only)
	void SetSign(int k, String lines, int rgb)
	{
		signLines[k] = lines;
		signRgb[k] = rgb;
	}

	// THE WALL SIGN'S STATE (gen_training_signs.py): the texture RQSGkkss on the line SIGN_LINE + kk's front side (a
	// booth's door face: its upper texture; a wall: its middle), set only when it changes
	int signNow[40];
	void SignState(int kk, int ss)
	{
		if (kk < 0 || kk >= 40 || signNow[kk] == ss + 1) return;
		signNow[kk] = ss + 1;
		TextureID tx = TexMan.CheckForTexture(String.Format("RQSG%02d%02d", kk, ss), TexMan.Type_Any);
		if (!tx.IsValid()) { Log(String.Format("sign %d state %d: no texture", kk, ss)); return; }
		let it = level.CreateLineIdIterator(SIGN_LINE + kk);
		int li;
		while ((li = it.Next()) >= 0)
		{
			let sd = level.Lines[li].sidedef[0];
			if (!sd) continue;
			sd.SetTexture(kk <= NB ? Side.top : Side.mid, tx);
		}
		Log(String.Format("sign %d: state %d", kk, ss));
	}
	// a booth's sign from what is done now (each tic in the booth you are in)
	void SignTick(int k)
	{
		if (k < 1 || k > NB || st[k] == ST_DARK) return;
		int s = 0;
		bool live = st[k] == ST_DO || st[k] == ST_PASSED;
		if (k == 1) s = (((rigDone & (RIG_MAIN_HOLSTER | RIG_MAIN_DRAW)) == (RIG_MAIN_HOLSTER | RIG_MAIN_DRAW)) ? 1 : 0)
			| (((rigDone & (RIG_OFF_HOLSTER | RIG_OFF_DRAW)) == (RIG_OFF_HOLSTER | RIG_OFF_DRAW)) ? 2 : 0);
		else if (k == 2) s = st[k] == ST_PASSED ? 4 : (st[k] == ST_DO ? clamp(tierNow, 1, 3) : 0);
		else if (k == 3) s = (holsters > 0 ? 1 : 0) | (draws > 0 ? 2 : 0);
		else if (k == 5) s = (punchKinds & 7) | (swats > 0 ? 8 : 0);
		else if (k == 6) s = (pulls > 0 ? 1 : 0) | (throwKills > 0 ? 2 : 0);
		else if (k == 9) s = (kills >= GALLERY_KILLS ? 1 : 0) | (reloads > 0 ? 2 : 0);
		else if (k == 10) s = (coinPhase >= 2 ? 1 : 0) | (st[k] == ST_PASSED ? 2 : 0);
		if (!live) s = 0;
		if (st[k] == ST_PASSED && k != 2)
		{
			// passed: every condition green (the door is rising with the sign on it)
			if (k == 1 || k == 3 || k == 6 || k == 9 || k == 10) s = 3;
			else if (k == 5) s = 15;
		}
		SignState(k, s);
	}

	// THE BOOTH'S WORDS over its row (2026-12-14): its name (in rgb), what to do (white), and the question (cyan, when
	// prompt). A line naming an unbound button is red (WhatOf). Without Visual Rewards they are printed on screen, in the
	// booth you are in.
	void SetTalk(int k, String lines, int rgb, bool prompt)
	{
		String shown = lines;
		if (prompt)
		{
			Array<String> n;
			lines.Split(n, "|");
			if (n.Size() > 1 && n[n.Size() - 1].Left(1) != "~")
			{
				shown = "";
				for (int i = 0; i < n.Size(); i++) shown = shown .. (i > 0 ? "|" : "") .. (i == n.Size() - 1 ? "~C" : "") .. n[i];
			}
		}
		// (2026-12-14, the owner at 06:25: "ONE SIGN ON THE WALL per room ... Nothing else floating": the words are the
		// booth's wall sign now, SignState; nothing is held in the air or printed)
		talkLines[k] = lines;
		talkRgb[k] = rgb;
		talkPrompt[k] = prompt;
	}
	// the words again, with a pop (REPEAT, the idle nag): the board put up afresh (its words come in again)
	void TalkAgain(int k)
	{
		// (the sign is on the wall: a ring at it says "read it again")
		let a = Spot(1000 * k + TID_SIGN);
		if (a) Pop(a, C_GOLD, 1.2);
	}

	// =================================================================================================================
	// LIVE BUTTON NAMES (2026-12-14b, owner's note 21: "What are the controls? Why aren't they mine?"): the button bound
	// to a command NOW, in the player's own bindings (the engine's Bindings, then DoubleBindings: "TWICE"), named as the
	// controller button QuestZDoom sends that key from (design/controls/CONTROLS.md, the key table: VrInputDefault.cpp).
	// The modifier is the main hand's grip. A left-handed layout (vr_control_scheme 10 and up) swaps the hands' sides and
	// the face buttons' letters (as How To Play's Physical). "" when nothing is bound to it.
	static String KeyWords(String cmd)
	{
		int k1, k2;
		[k1, k2] = Bindings.GetKeysForCommand(cmd);
		String twice = "";
		if (k1 <= 0 && k2 <= 0) { [k1, k2] = DoubleBindings.GetKeysForCommand(cmd); twice = " TWICE"; }
		if (k1 <= 0 && k2 <= 0) return "";
		String w = Pad(k1 > 0 ? k1 : k2);
		if (k1 > 0 && k2 > 0) { String w2 = Pad(k2); if (w2 != w) w = w .. " OR " .. w2; }
		return w .. twice;
	}
	// one key's controller words
	static String Pad(int kc)
	{
		String n = NoColour(Bindings.NameKeys(kc, 0));
		static const String KEY[] = { "RTrigger", "LTrigger", "Pad_A", "LThumb", "Pad_B", "Backspace", "Enter", "Tab",
			"Joy5", "Joy6", "MWheelUp", "MWheelDown", "Axis4Plus", "Axis4Minus", "Axis8Plus", "Axis8Minus", "MWheelLeft",
			"MWheelRight", "Axis7Minus", "Axis7Plus", "Shift", "Alt", "Pad_X", "PgDn", "Pad_Y", "PgUp", "Space", "Home",
			"Joy7", "Joy8", "RThumb", "DPadUp", "Axis1Plus", "Axis1Minus", "Axis2Plus", "Axis2Minus" };
		// M main hand / O off hand, + with the modifier (the main grip), then the button
		static const String PADW[] = { "M TRIGGER", "M+TRIGGER", "M A", "M+A", "M B", "M+B", "M STICK CLICK",
			"M+STICK CLICK", "M THUMB REST", "M+THUMB REST", "M STICK UP", "M STICK DOWN", "M STICK UP", "M STICK DOWN",
			"M+STICK UP", "M+STICK DOWN", "M STICK LEFT", "M STICK RIGHT", "M+STICK LEFT", "M+STICK RIGHT", "O TRIGGER",
			"O+TRIGGER", "O X", "O+X", "O Y", "O+Y", "O STICK CLICK", "O+STICK CLICK", "O THUMB REST", "O+THUMB REST",
			"O GRIP", "O+GRIP", "O STICK RIGHT", "O STICK LEFT", "O STICK UP", "O STICK DOWN" };
		int at = -1;
		for (int i = 0; i < KEY.Size(); i++) if (KEY[i] ~== n) { at = i; break; }
		if (at < 0) return "KEY " .. n.MakeUpper();
		let cs = CVar.FindCVar("vr_control_scheme");
		bool left = cs && cs.GetInt() >= 10;
		String d = PADW[at];
		bool mainHand = d.Left(1) == "M";
		bool modi = d.Mid(1, 1) == "+";
		String btn = d.Mid(2);
		String mainSide = left ? "L" : "R", offSide = left ? "R" : "L";
		if (left)
		{
			if (btn == "A") btn = "X"; else if (btn == "B") btn = "Y"; else if (btn == "X") btn = "A"; else if (btn == "Y") btn = "B";
		}
		// a face button's letter says its hand; the rest get the hand's side
		if (btn.Length() > 1) btn = (mainHand ? mainSide : offSide) .. " " .. btn;
		return (modi ? mainSide .. " GRIP + " : "") .. btn;
	}
	// a key name with the engine's colour codes taken out (TEXTCOLOR_ESCAPE, then a letter or a [name])
	static String NoColour(String s)
	{
		String r = "";
		int n = s.Length();
		for (int i = 0; i < n; i++)
		{
			int c = s.ByteAt(i);
			if (c == 28)
			{
				if (i + 1 < n && s.ByteAt(i + 1) == 91) { while (i < n && s.ByteAt(i) != 93) i++; }
				else i++;
				continue;
			}
			r = r .. s.Mid(i, 1);
		}
		return r;
	}
	// lines with "{command}" put as that command's button now; a line whose button is not bound says NOT BOUND! in red,
	// with where to bind it under it
	static String LiveKeys(String lines)
	{
		Array<String> n;
		lines.Split(n, "|");
		String r = "";
		for (int i = 0; i < n.Size(); i++)
		{
			String t = n[i];
			bool unbound = false;
			int a = t.IndexOf("{");
			while (a >= 0)
			{
				int b = t.IndexOf("}", a);
				if (b < 0) break;
				String cmd = t.Mid(a + 1, b - a - 1);
				String w = KeyWords(cmd);
				if (w == "") { w = "NOT BOUND!"; unbound = true; }
				t = t.Left(a) .. w .. t.Mid(b + 1);
				a = t.IndexOf("{");
			}
			r = r .. (i > 0 ? "|" : "") .. (unbound ? "~R" : "") .. t;
			if (unbound) r = r .. "|~R" .. WHERE_BIND;
		}
		return r;
	}
	// what booth k teaches, with its buttons named as they are bound now
	String WhatOf(int k) { return LiveKeys(WHAT[clamp(k, 1, NB) - 1]); }

	// A DRILL'S WORD OVER ONE OF ITS THINGS (2026-12-14, owner's note 15: the rack's words stayed hanging in the room after
	// the guns were picked up): held as Hold does, and kept in a list with its booth, so WordsTick takes it down when the
	// thing is picked up (an item in someone's inventory: Visual Rewards keeps a word until its actor dies or is removed,
	// and a picked-up gun is neither) or gone, and WordsClear when the booth ends
	void HoldB(int k, Actor a, String t, int rgb, double size)
	{
		// (2026-12-14, the owner at 06:25: "Nothing else floating": no word over a drill's things)
		return;
	}
	void UnholdB(Actor a, String t)
	{
		if (!a) return;
		Unhold(a, t);
		for (int i = wordA.Size() - 1; i >= 0; i--) if (wordA[i] == a && wordT[i] == t) { wordA.Delete(i); wordT.Delete(i); wordK.Delete(i); }
	}
	void WordsTick()
	{
		for (int i = wordA.Size() - 1; i >= 0; i--)
		{
			let a = wordA[i];
			bool gone = !a || a.bDestroyed;
			let inv = gone ? null : Inventory(a);
			bool taken = inv && inv.Owner;
			if (!gone && !taken) continue;      // (not bNOSECTOR: the MapSpots the signs hang on carry it)
			if (!gone) Unhold(a, wordT[i]);
			if (taken) Log(String.Format("word %s taken down: %s was picked up", wordT[i], Cls(a)));
			wordA.Delete(i); wordT.Delete(i); wordK.Delete(i);
		}
	}
	void WordsClear(int k)
	{
		for (int i = wordA.Size() - 1; i >= 0; i--)
		{
			if (wordK[i] != k) continue;
			if (wordA[i] && !wordA[i].bDestroyed) Unhold(wordA[i], wordT[i]);
			wordA.Delete(i); wordT.Delete(i); wordK.Delete(i);
		}
	}

	// the hall's scoreboard: the total, the booths passed, the best total; the grade once the hall is done
	void Board()
	{
		// (2026-12-14, the owner's note 27: "the whole tutorial score thing is pointless": no board, no grade)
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
		// (2026-12-14, the owner: "stop with all the text": the hosts say nothing; their line is kept for the log)
		hostLine[k] = txt;
	}
	// A CHEER (a step of the drill done): asked now, said as the tic ends (CheerFlush), unless the booth passed in this
	// tic: then its pass line is the one congratulation (2026-12-14b, owner's note 3: "the congratulations twice")
	void Cheer(int k, String txt)
	{
		pendCheerK = k;
		pendCheerTxt = txt;
	}
	void CheerFlush()
	{
		int k = pendCheerK;
		String txt = pendCheerTxt;
		pendCheerTxt = "";
		if (txt == "" || k < 1 || k > NB || st[k] != ST_DO) return;
		// (no cheer words since 2026-12-14: the host dances, the sign shows what is done)
		hostDance[k] = max(hostDance[k], 24);
	}
	void CheerDown(int k)
	{
		if (cheerTxt[k] != "" && host[k]) Unhold(host[k], cheerTxt[k]);
		cheerTxt[k] = "";
		cheerUntil[k] = 0;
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
		if (cheerUntil[k] > 0 && t >= cheerUntil[k]) CheerDown(k);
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
		WordsTick();
		MirrorTick(mo);
		MirrorKeep();
		if (cellsFixAt > 0 && level.maptime >= cellsFixAt) { cellsFixAt = 0; CellsFix(); }
		if (rankRestoreAt > 0 && level.maptime >= rankRestoreAt) { rankRestoreAt = 0; RestoreRank(); }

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
		int area = AreaOf(stag);
		if (area >= 0 && area != shownArea) { AreaDown(shownArea); shownArea = area; AreaUp(area); }
		if (at != cur)
		{
			int was = cur;
			cur = at;
			// a booth's row goes when you walk out of it (its question is asked again when you come back)
			if (askK > 0 && askK == was) LeaveRow(was);
			if (at > 0 && st[at] == ST_WAIT) Enter(at, mo);
			// (a passed booth asks nothing: 2026-12-14b, no AGAIN?)
		}
		ButtonsTick(mo);
		if (pendWhat > 0) { int w = pendWhat; pendWhat = 0; DoAnswer(pendK, w, pendSide); }
		if (cur > 0) BoothTick(cur, mo);
		WingTick(mo, stag);
		if (level.maptime % 35 == 0) CellsTick();
		CheerFlush();
		// THE EXIT: its floor, once booth 10 is done, takes you to the game
		if (stag == TAG_EXIT && !leaving && (st[10] == ST_PASSED || st[10] == ST_SKIPPED)) Leave();
	}

	// THE AREA (see shownArea): 0 the entrance, k a booth, 100 the hall's middle, 200 + i cabinet i of the specials wing,
	// 300 the color gallery, 400 the exit; -1 a door or an untagged sector (the area stays what it was)
	static int AreaOf(int tag)
	{
		if (tag >= TAG_FLOOR && tag <= TAG_FLOOR + NB) return tag - TAG_FLOOR;
		if (tag == TAG_COIN) return 10;
		if (tag == TAG_HALLEND) return 100;
		if (tag > TAG_WING && tag <= TAG_WING + NSPEC) return 200 + tag - TAG_WING;
		if (tag >= TAG_GALLERY && tag <= TAG_GALLERY + NCELL) return 300;
		if (tag == TAG_EXIT) return 400;
		return -1;
	}
	// a word held for the area shown, taken down with it
	void AreaHold(Actor a, String t, int rgb, double size)
	{
		if (!a) return;
		Hold(a, t, rgb, size);
		areaA.Push(a); areaT.Push(t);
	}
	// (2026-12-14, the owner at 06:25: "ONE SIGN ON THE WALL per room ... Nothing else floating": every area's words are
	// its wall sign now, a texture always there; nothing goes up or down as you walk)
	void AreaUp(int area) { Log(String.Format("area %d", area)); }
	void AreaDown(int area)
	{
		for (int i = 0; i < areaA.Size(); i++) if (areaA[i] && !areaA[i].bDestroyed) Unhold(areaA[i], areaT[i]);
		areaA.Clear(); areaT.Clear();
		cellLine = -1;
	}

	int NextBooth()
	{
		for (int k = 1; k <= NB; k++) if (st[k] == ST_WAIT || st[k] == ST_ASK || st[k] == ST_SHOW || st[k] == ST_DO) return k;
		return 0;
	}

	// WALKED IN (2026-12-14): the kit first (SetKit), then the question. Nothing of the drill is in the room yet.
	void Enter(int k, PlayerPawn mo)
	{
		st[k] = ST_ASK;
		since[k] = level.maptime;
		lastDone[k] = level.maptime;
		SetKit(k, mo);
		Say(k, L_ENTER);
		AskReady(k, false);
		Log(String.Format("enter booth %d %s: BEGIN asked (talk: %s)", k, NAMES[k - 1], talkLines[k]));
	}

	// =================================================================================================================
	// THE QUESTIONS (2026-12-14, owner's notes 3, 6, 11; 2026-12-14b, notes 2, 3, 9: BEGIN and REPEAT only)
	// The entrance: one BEGIN under the owner's words (note 2: "WELCOME TO THE RSQ TUTORIAL ROOM. ARE YOU READY TO BEGIN?")
	void EntranceAsk(bool again)
	{
		RowUp(0, Q_START, false);
		SetTalk(0, "WELCOME TO THE RSQ TUTORIAL.|READY TO BEGIN?|" .. LiveKeys("SHOOT OR TOUCH BEGIN, OR AIM AND PRESS {+use}"), C_GOLD, true);
		let a = Spot(TID_TALK);
		if (a && again) Pop(a, C_GOLD, 1.2);
		Log(again ? "entrance: asked again" : "entrance: READY TO BEGIN? asked");
	}
	// a booth: its name, what to do (its buttons named live), BEGIN and REPEAT
	void AskReady(int k, bool again)
	{
		RowUp(k, Q_READY, true);
		SetTalk(k, NAMES[k - 1] .. "|" .. WhatOf(k) .. "|" .. PROMPT_READY, C_GOLD, true);
		let a = Spot(1000 * k + TID_TALK);
		if (a) Pop(a, C_GOLD, again ? 1.2 : 0.9);
	}
	// walked out of a booth while its row was up: the row goes; BEGIN is asked again on the way back in
	void LeaveRow(int k)
	{
		int q = askQ;
		RowDown();
		if (q == Q_READY && st[k] == ST_ASK)
		{
			st[k] = ST_WAIT;
			SetTalk(k, NAMES[k - 1] .. "|" .. WhatOf(k), C_GOLD, false);
		}
	}

	// the row: BEGIN and (rep) REPEAT at the booth's spots; a button that would stand in the player is not solid until he
	// steps out of it (ButtonsTick)
	void RowUp(int k, int q, bool rep)
	{
		RowDown();
		askK = k;
		askQ = q;
		askTic = level.maptime;
		let mo = Player();
		let b = PutButton(1000 * k + TID_BEGIN, A_BEGIN, k, false, mo);
		if (b) rowBtns.Push(b);
		if (rep)
		{
			b = PutButton(1000 * k + TID_REP, A_REPEAT, k, false, mo);
			if (b) rowBtns.Push(b);
		}
	}
	void RowDown()
	{
		for (int i = 0; i < rowBtns.Size(); i++) if (rowBtns[i] && !rowBtns[i].bDestroyed) rowBtns[i].Destroy();
		rowBtns.Clear();
		askK = -1;
		askQ = Q_NONE;
	}
	// during the drill: one REPEAT on the east wall
	void SideUp(int k)
	{
		SideDown();
		sideK = k;
		let b = PutButton(1000 * k + TID_SREP, A_REPEAT, k, true, Player());
		if (b) sideBtns.Push(b);
	}
	void SideDown()
	{
		for (int i = 0; i < sideBtns.Size(); i++) if (sideBtns[i] && !sideBtns[i].bDestroyed) sideBtns[i].Destroy();
		sideBtns.Clear();
		sideK = -1;
	}
	RSQCT_Button PutButton(int tid, int kind, int k, bool side, Actor mo)
	{
		let sp = Spot(tid);
		if (!sp) return null;
		let b = RSQCT_Button(Actor.Spawn("RSQCT_Button", sp.Pos));
		if (!b) return null;
		b.Setup(kind, k, side);
		b.angle = sp.angle;
		if (mo && Overlaps(b, mo)) b.bSOLID = false;
		return b;
	}
	static bool Overlaps(Actor a, Actor b)
	{
		return abs(a.pos.x - b.pos.x) < a.radius + b.radius && abs(a.pos.y - b.pos.y) < a.radius + b.radius
			&& a.pos.z < b.pos.z + b.height && b.pos.z < a.pos.z + a.height;
	}
	// a tracked hand inside a button's box (a hand at the body's middle is no hand: a flat screen's "hand" is there)
	static bool HandIn(Actor b, Actor mo, Vector3 h)
	{
		if ((h.xy - mo.pos.xy).Length() < 10) return false;
		double r = b.radius + TOUCH_SLACK;
		return abs(h.x - b.pos.x) <= r && abs(h.y - b.pos.y) <= r && h.z >= b.pos.z - TOUCH_SLACK && h.z <= b.pos.z + b.height + TOUCH_SLACK;
	}

	// a button pressed by hand or by Use (a shot or a punch comes through the button's own DamageMobj); one a tic
	void ButtonsTick(PlayerPawn mo)
	{
		if (rowBtns.Size() == 0 && sideBtns.Size() == 0) return;
		bool use = (mo.player.cmd.buttons & BT_USE) != 0;
		bool useNew = use && !useWasAns;
		useWasAns = use;
		Actor usedOn = null;
		if (useNew)
		{
			FLineTraceData d;
			if (mo.LineTrace(mo.angle, 160, mo.pitch, 0, mo.player.viewheight, 0, 0, d) && d.HitType == TRACE_HitActor) usedOn = d.HitActor;
		}
		RSQCT_Button hit = null;
		for (int l = 0; l < 2; l++)
		{
			int n = l == 0 ? rowBtns.Size() : sideBtns.Size();
			for (int i = 0; i < n; i++)
			{
				let b = l == 0 ? rowBtns[i] : sideBtns[i];
				if (!b || b.bDestroyed) continue;
				if (!b.bSOLID && !Overlaps(b, mo)) b.bSOLID = true;
				// (a touch only on a solid one: one put up round the player is not touched until he has stepped out of it)
				if (!hit && (b == usedOn || (b.bSOLID && (HandIn(b, mo, mo.AttackPos) || HandIn(b, mo, mo.OffhandPos))))) hit = b;
			}
		}
		if (hit) Answer(hit, mo);
	}

	// A BUTTON WAS PRESSED (RSQCT_Button.Press: a player's shot or punch; ButtonsTick: a hand or Use)
	void Answer(RSQCT_Button b, Actor who)
	{
		if (!b || b.bDestroyed || level.maptime - lastAnswer < ANSWER_GAP) return;
		if (!b.side && (b.booth != askK || level.maptime - askTic < ANSWER_ARM)) return;
		if (b.side && b.booth != sideK) return;
		lastAnswer = level.maptime;
		b.Flash();
		b.A_StartSound("switches/normbutn", CHAN_AUTO, 0, 1.0, ATTN_NORM);
		Pop(b, b.kind == A_BEGIN ? C_GREEN : C_CYAN, 0.8);
		pendK = b.booth;
		pendWhat = b.kind;
		pendSide = b.side;
	}
	static String AnswerName(int what)
	{
		static const String N[] = { "NONE", "BEGIN", "REPEAT", "SKIP" };
		return N[clamp(what, 0, 3)];
	}
	void DoAnswer(int k, int what, bool side)
	{
		Log(String.Format("answer %s: %s%s", AnswerName(what), k == 0 ? "the entrance" : NAMES[clamp(k, 1, NB) - 1],
			side ? " (the drill's REPEAT)" : (askQ == Q_START ? " (READY TO BEGIN?)" : " (BEGIN?)")));
		let mo = Player();
		// the test rig's skip (the console's netevent rsqct_answer 3: no button says it)
		if (what == A_SKIP)
		{
			if (k >= 1 && k <= NB && (st[k] == ST_ASK || st[k] == ST_SHOW || st[k] == ST_DO)) Skip(k);
			return;
		}
		if (side)
		{
			if (k >= 1 && k <= NB && what == A_REPEAT) Repeat(k, mo, true);
			return;
		}
		int q = askQ;
		if (q == Q_START)
		{
			if (what == A_BEGIN)
			{
				RowDown();
				entranceOpen = true;
				OpenDoor(0);
				SetTalk(0, "THE RSQ TUTORIAL|GO! FOLLOW THE LIGHTS", C_GOLD, false);
				let a = Spot(TID_TALK);
				if (a) Pop(a, C_GOLD, 1.5);
			}
			return;
		}
		if (k < 1 || k > NB) return;
		if (q == Q_READY && st[k] == ST_ASK)
		{
			if (what == A_BEGIN) BeginShow(k, mo);
			else if (what == A_REPEAT) { AskReady(k, true); Demo(k); }
		}
	}

	// REPEAT during the drill (or the idle nag, show false): the booth's words again, and its show again (THE TACTICAL
	// RIG: the mirror back, at once: it was announced already)
	void Repeat(int k, PlayerPawn mo, bool show)
	{
		if (k < 1 || k > NB || !mo) return;
		lastDone[k] = level.maptime;
		TalkAgain(k);
		Say(k, L_DO);
		if (show && st[k] == ST_DO)
		{
			if (k == 1) { MirrorUp(); RigProgress(true); }
			Demo(k);
		}
		Log(String.Format("repeat booth %d %s%s", k, NAMES[k - 1], show ? " (the show again)" : " (idle: the words again)"));
	}

	// BEGIN: the show (THE TACTICAL RIG: the mirror's countdown, then the mirror; elsewhere the ghost hand doing the
	// move), then the drill
	void BeginShow(int k, PlayerPawn mo)
	{
		RowDown();
		st[k] = ST_SHOW;
		since[k] = level.maptime;
		lastDone[k] = level.maptime;
		Say(k, L_SHOW);
		SetTalk(k, NAMES[k - 1] .. "|" .. WhatOf(k), C_GOLD, false);
		showLen = BoothDemo(k, mo);
		Log(String.Format("show booth %d %s: %d tics", k, NAMES[k - 1], showLen));
	}

	// THE SHOW: Tactical Rig's own, asked by name. Booth 1: the warning was its words; a 3-2-1 where the copy of you will
	// stand, then the mirror, which stays until the booth's task is done (MirrorUp / MirrorDown), the ghost hand
	// holstering in it. Every other booth: the ghost hand plays its move on your body, no mirror (2026-12-14b, owner's
	// note 7: "the mirror shows up in every room"). Returns the show's length in tics.
	int BoothDemo(int k, PlayerPawn mo)
	{
		if (!Svc("RSQTR_RigService") || !mo) return SHOW_PLAIN;
		if (k == 1) { MirrorCountdown(mo); return COUNT_TICS + 35; }
		if (Demo(k)) return SHOW_GHOST;
		return SHOW_PLAIN;
	}
	// the booth's ghost move, once (false: none for this booth). THE BOSS's pulse only with RSQ Boss (its call)
	bool Demo(int k)
	{
		if (k < 1 || k > NB || !Svc("RSQTR_RigService")) return false;
		String d = BOOTH_DEMO[k - 1];
		if (d == "" || (k == 10 && !Svc("RSQMB_Service"))) return false;
		Ask("ghost.demo", d);
		return true;
	}

	// THE MIRROR'S COUNTDOWN (owner's note 2: "the player mirror pops up with no warning. It scared him and he walked right
	// past it"): 3, 2, 1 held where the copy of you will stand (Tactical Rig puts its mirror rsqtr_mirror_m in front of you;
	// your copy stands twice as far), then the mirror (MirrorUp), the ghost hand holstering in it.
	void MirrorCountdown(PlayerPawn mo)
	{
		if (mirrorSpot && !mirrorSpot.bDestroyed) mirrorSpot.Destroy();
		double upm = 34, m = 1.0;
		let cu = CVar.FindCVar("vr_vunits_per_meter");
		if (cu && cu.GetFloat() > 0) upm = cu.GetFloat();
		let cm = CVar.GetCVar("rsqtr_mirror_m", mo.player);
		if (cm && cm.GetFloat() > 0) m = cm.GetFloat();
		Vector3 at = mo.pos + (cos(mo.angle) * m * upm * 2, sin(mo.angle) * m * upm * 2, mo.height * 0.6);
		mirrorSpot = Actor.Spawn("RSQCT_Spot", at);
		mirrorAt = level.maptime + COUNT_TICS;
		countHeld = "";
		CountWord(mo, 3);
		Log(String.Format("mirror countdown at %.0f %.0f", at.x, at.y));
	}
	// the countdown's number, held big where the copy will stand (the one before taken down)
	void CountWord(PlayerPawn mo, int n)
	{
		// (2026-12-14: no floating number; a ring where the copy of you will stand, a beep each count)
		if (mirrorSpot) Pop(mirrorSpot, C_CYAN, 1.0 + 0.3 * (3 - n));
		if (mo) mo.A_StartSound("misc/chat", CHAN_AUTO, CHANF_LOCAL, 0.5, ATTN_NONE);
	}
	void MirrorTick(PlayerPawn mo)
	{
		if (mirrorAt <= 0) return;
		int left = mirrorAt - level.maptime;
		if (left > 0 && left < COUNT_TICS && left % 35 == 0) CountWord(mo, left / 35);
		if (left == 0)
		{
			MirrorUp();
			Demo(1);
			if (mirrorSpot) Pop(mirrorSpot, C_GOLD, 2.0);
			countHeld = "";
		}
		if (left == -90 && st[1] == ST_DO) Ask("ghost.demo", "offdraw");
		if (left <= -100)
		{
			if (mirrorSpot && !mirrorSpot.bDestroyed) mirrorSpot.Destroy();
			mirrorSpot = null;
			mirrorAt = 0;
		}
	}

	// THE MIRROR, UP AND DOWN (2026-12-14b, owner's notes 9 and 13, "TOP PRIORITY: ... make it one steady show for the
	// room"). Tactical Rig's HELD mirror (RSQTR_RigService, play scope, by name): GetInt("mirror.show", place, -1, 0, pawn)
	// stands it up until GetInt("mirror.hide", "", 0, 0, pawn); no timer, it survives the rig's non-live tics, a repeated
	// show only changes the lit place (never a restart or a blink), and it stays where it first stood. The ONLY places the
	// room asks the mirror for anything:
	//   MirrorUp    THE TACTICAL RIG: its countdown ends (MirrorTick), and its REPEAT during the task (Repeat: a no-op when
	//               it is up)
	//   MirrorKeep  every tic while it is wanted: Tactical Rig's "mirror.up" 0 (a held show is lost on a save's load or a
	//               map change) asks it again; nothing when it is up
	//   MirrorDown  THE TACTICAL RIG's task done (Pass), or the booth ended otherwise (EndBooth): the hide, once
	// No other booth, the wing, a ghost demo or a timer touches it. An older Tactical Rig (no held show: "mirror.show" in
	// play answers -1) gets its ui show every tic instead (UiTick), which only pushes its 10 s on: never a hide and a show.
	void MirrorUp()
	{
		mirrorPlace = "BOTH";
		MirrorAsk();
		Log(String.Format("mirror up (BOTH hands lit): %s", mirrorHeld ? "held" : (mirrorLegacy ? "older rig, kept up from UiTick" : "not taken yet")));
	}
	void MirrorAsk()
	{
		let rig = Svc("RSQTR_RigService");
		let mo = Player();
		if (!rig || !mo || mirrorPlace == "") return;
		int r = rig.GetInt("mirror.show", mirrorPlace, -1, 0, mo);
		mirrorHeld = r == 1;
		mirrorLegacy = r < 0 && rig.GetInt("mirror.up", "", 0, 0, mo) < 0;
	}
	void MirrorKeep()
	{
		if (mirrorPlace == "") return;
		// (an older rig: UiTick keeps it up; asked again now and then in case the rig was only not there yet)
		if (mirrorLegacy) { if (level.maptime % 35 == 0) MirrorAsk(); return; }
		let rig = Svc("RSQTR_RigService");
		let mo = Player();
		if (!rig || !mo) return;
		if (!mirrorHeld || rig.GetInt("mirror.up", "", 0, 0, mo) == 0) MirrorAsk();
	}
	void MirrorDown()
	{
		if (mirrorPlace == "") return;
		mirrorPlace = "";
		let rig = Svc("RSQTR_RigService");
		let mo = Player();
		if (rig && mo && !mirrorLegacy) rig.GetInt("mirror.hide", "", 0, 0, mo);
		mirrorHeld = false;
		mirrorLegacy = false;
		Log("mirror down");
	}

	void Ask(String what, String arg) { askList.Push(what .. "|" .. arg); askListTic.Push(level.maptime); }

	// THE KIT (2026-12-14, owner's note 16: "other rooms tell him to pick up a gun he already has, and he can't progress"):
	// what the player carries, set as a booth starts. Every gun he owns gets rounds; THE TACTICAL RIG gives two guns (its
	// slots 2 and 3: one for each hand) and puts one in the main hand (2026-12-14b); the gallery puts its reloading gun in
	// his hand; MONSTER TIERS and THE BOSS add a shotgun when Doom's pistol would be all. As the drills start (after BEGIN):
	// HOLSTERS takes its rack's two guns from him so its pickups are real, and gives back any not picked up when it ends
	// (RackGuns, RackBack; one he still holds gets no pickup: it already counts), THE WHEEL gives its four guns and counts
	// one in a hand as picked (WallGuns), THE TRENCH gives its grenades (TrenchUp).
	void SetKit(int k, PlayerPawn mo)
	{
		if (!mo || !mo.player) return;
		TopUp(mo, k == 2 || k == 10);
		if (k == 1) RigKit(mo);
		if (k == 9)
		{
			let w = ReloadGun(mo);
			if (w && mo.player.ReadyWeapon != w) mo.A_SelectWeapon((class<Weapon>)(w.GetClass()));
		}
		Log(String.Format("kit booth %d: in hand %s", k, Cls(mo.player.ReadyWeapon)));
	}
	// THE TACTICAL RIG's kit: the first gun of slots 2 and 3 (the loaded set's), with rounds; the main hand holds a gun
	void RigKit(PlayerPawn mo)
	{
		Array<String> g;
		SlotGuns(mo, 2, 3, g);
		for (int i = 0; i < g.Size(); i++) GiveGun(mo, g[i]);
		let w = mo.player.ReadyWeapon;
		bool gunIn = false;
		if (w)
		{
			bool found; int sl, ix;
			[found, sl, ix] = mo.player.weapons.LocateWeapon((class<Weapon>)(w.GetClass()));
			gunIn = found && sl >= 2;
		}
		if (!gunIn && g.Size() > 0)
		{
			class<Weapon> c = g[0];
			if (c) mo.A_SelectWeapon(c);
		}
	}
	// a gun he lacks is given, with rounds for it: the Wheel refuses a gun with no ammo anywhere (a dry click, its README),
	// and a gun given bare can come with none (rig 2026-12-12: Brutal Doom's Incendiary Launcher could never be picked)
	static void GiveGun(PlayerPawn mo, String cn)
	{
		class<Inventory> c = cn;
		if (!c) return;
		if (!mo.FindInventory(c)) mo.GiveInventory(c, 1);
		let g = Weapon(mo.FindInventory(c));
		if (!g) return;
		for (int a = 0; a < 2; a++)
		{
			let at = a == 0 ? g.AmmoType1 : g.AmmoType2;
			if (!at) continue;
			let am = mo.FindInventory(at);
			let def = GetDefaultByType(at);
			int want = max(1, def.MaxAmount / 4);
			if (!am) mo.GiveInventory(at, want);
			else if (am.Amount < want) am.Amount = want;
		}
	}

	// the show is over: the move is yours
	void BeginDo(int k, PlayerPawn mo)
	{
		st[k] = ST_DO;
		since[k] = level.maptime;
		lastDone[k] = level.maptime;
		Say(k, L_DO);
		SideUp(k);
		holsters = 0; draws = 0;
		let rig = Svc("RSQTR_RigService");
		for (int h = 0; h < 2; h++)
		{
			lastDrawTic[h] = rig ? rig.GetInt("rig.drawtic", "", h, 0, mo) : -1;
			pendHolsterTic[h] = -1;
		}
		// (THE TACTICAL RIG: the steps are on its sign, the words over the row only its name: Visual Rewards' letters
		// are few, AreaOf)
		if (k == 1) { rigDone = 0; SetTalk(1, NAMES[0], C_GOLD, false); RigProgress(false); }
		if (k == 2) TiersUp(mo);
		if (k == 3) RackGuns(mo);
		if (k == 4) WallGuns(mo);
		if (k == 5) BagsUp(mo);
		if (k == 6) AlleyUp(mo);
		if (k == 7) TrenchUp(mo);
		if (k == 8) { watchTics = 0; SetLight(TAG_FLOOR + 8, DIM); SetSign(8, NAMES[7] .. "|~CLOOK AT YOUR WRIST", C_GOLD); }
		if (k == 9)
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
		if (k == 10) { coinPhase = 0; coinAt = level.maptime; meterShown = -1; TopUp(mo, true); CloseDoor(9); }
	}

	void BoothTick(int k, PlayerPawn mo)
	{
		SignTick(k);
		if (st[k] == ST_SHOW && level.maptime - since[k] >= showLen) BeginDo(k, mo);
		if (st[k] != ST_DO) return;
		// idle: the booth's words again (2026-12-14: never a bare READY?)
		if (level.maptime - lastDone[k] >= NAG_TICS) Repeat(k, mo, false);

		if (k == 1 && rigDone == RIG_ALL) Pass(k, mo);
		else if (k == 2) RunTick(mo);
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
		else if (k == 9)
		{
			GalleryTick(mo);
			if (kills >= GALLERY_KILLS && reloads >= 1) Pass(k, mo);
		}
		else if (k == 10) CoinTick(mo);
	}

	// THE TACTICAL RIG'S PROGRESS (2026-12-14b, owner's note 9: "holster and retrieve something with the main hand AND the
	// off hand before continuing"), on the booth's sign: the four steps in the order that moves one gun round both hands
	// (the main hand holsters it, the off hand draws it, holsters it, the main hand draws it), each green and DONE! as it
	// is done, in any order. The main hand holsters and draws with Use (its grip is the engine's modifier), the off hand
	// with its grip (Tactical Rig's README). again: put up afresh (REPEAT)
	void RigProgress(bool again)
	{
		String use = KeyWords("+use");
		String mainHow = use != "" ? "PRESS " .. use : "USE: NOT BOUND!";
		String l1 = (rigDone & RIG_MAIN_HOLSTER) ? "~G1 MAIN HAND HOLSTER: DONE!" : (use != "" ? "" : "~R") .. "1 MAIN HAND: HOLSTER IT, " .. mainHow;
		String l2 = (rigDone & RIG_OFF_DRAW) ? "~G2 OFF HAND DRAW: DONE!" : "2 OFF HAND: DRAW IT, SQUEEZE GRIP";
		String l3 = (rigDone & RIG_OFF_HOLSTER) ? "~G3 OFF HAND HOLSTER: DONE!" : "3 OFF HAND: HOLSTER IT, SQUEEZE GRIP";
		String l4 = (rigDone & RIG_MAIN_DRAW) ? "~G4 MAIN HAND DRAW: DONE!" : (use != "" ? "" : "~R") .. "4 MAIN HAND: DRAW IT, " .. mainHow;
		String now = NAMES[0] .. "|" .. l1 .. "|" .. l2 .. "|" .. l3 .. "|" .. l4;
		if (use == "") now = now .. "|~R" .. WHERE_BIND;
		if (again) signLines[1] = "";
		SetSign(1, now, C_GOLD);
	}
	void RigStep(int bit, String what)
	{
		if (cur != 1 || st[1] != ST_DO || (rigDone & bit)) return;
		rigDone |= bit;
		lastDone[1] = level.maptime;
		RigProgress(false);
		let sg = Spot(1000 + TID_SIGN);
		if (sg) Pop(sg, C_GREEN, 1.2);
		Cheer(1, "NICE!");
		Log(String.Format("rig step: %s (%d of 4)", what, (rigDone & 1) + ((rigDone >> 1) & 1) + ((rigDone >> 2) & 1) + ((rigDone >> 3) & 1)));
	}

	// =================================================================================================================
	// PASS AND SKIP
	void Pass(int k, PlayerPawn mo)
	{
		st[k] = ST_PASSED;
		SignTick(k);
		bsecs[k] = (level.maptime - since[k]) / 35;
		passed++;
		OpenDoor(k);
		let sign = Spot(1000 * k + TID_SIGN);
		Wave(sign, C_GREEN);
		if (sign) Pop(sign, C_GOLD, 2.0);
		// (2026-12-14, the owner's note 27: no score, no time, no best; the sign's conditions all green, the door opens)
		Say(k, L_PASS);
		hostDance[k] = 70;
		EndBooth(k);
		if (k == NB) Finish(mo);
		Board();
		SetTalk(k, NAMES[k - 1] .. (k < NB ? "|ON TO THE NEXT ROOM" : "|ON TO THE EXIT"), C_GREEN, false);
		Log(String.Format("PASSED booth %d %s, door %d opens, %d s%s (holsters %d draws %d rig %d kills %d reloads %d picks %d punches %d swats %d pulls %d throwkills %d nades %d watch %d wave %d runkills %d)",
			k, NAMES[k - 1], TAG_DOOR + k, bsecs[k], "", holsters, draws, rigDone, kills, reloads, pickedGuns.Size(),
			punchKinds, swats, pulls, throwKills, nadeKills, watchTics, waveNo, runKills));
	}

	// the test rig's skip (the console's netevent rsqct_answer 3; no button, no plate since 2026-12-14b)
	void Skip(int k)
	{
		if (askK == k) RowDown();
		st[k] = ST_SKIPPED;
		OpenDoor(k);
		SetSign(k, NAMES[k - 1] .. "|SKIPPED", C_GRAY);
		SetTalk(k, NAMES[k - 1] .. "|SKIPPED", C_GRAY, false);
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
		int nOpen = 0;
		for (int k = 1; k <= NB; k++) if (st[k] != ST_DARK) nOpen++;
		let ex = Spot(TID_EXIT);
		if (ex) Pop(ex, C_GOLD, 2.0);
		Log(String.Format("FINISHED: passed %d of %d", passed, nOpen));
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
		if (sideK == k) SideDown();
		WordsClear(k);
		CheerDown(k);
		if (k == 1) MirrorDown();       // THE TACTICAL RIG's task done: its mirror goes (the only hide)
		if (k == 2) TierRestore();
		if (k == 3) RackBack(Player());
		for (int i = 0; i < targets.Size(); i++) if (targets[i] && targets[i].health > 0) targets[i].Destroy();
		targets.Clear(); targetWake.Clear();
		for (int i = 0; i < shownGuns.Size(); i++) if (shownGuns[i] && !shownGuns[i].bDestroyed && k == 4) shownGuns[i].Destroy();
		shownGuns.Clear();
		Clear(bags); Clear(pen); Clear(runMobs);
		// the alley's barrels stay where they are (one may be in a hand: Distance Grab keeps its own hold on it); their signs go
		// (their words: WordsClear above)
		barrels.Clear(); barrelSpot.Clear();
		if (k == 10) OpenDoor(k - 1);
		if (dummy && !dummy.bDestroyed) dummy.Destroy();
		dummy = null;
		if (coin && !coin.bDestroyed) coin.Destroy();
		coin = null;
		if (boss && !boss.bDestroyed && boss.health > 0) boss.Destroy();
		boss = null;
		if (k == 8) SetLight(TAG_FLOOR + 8, LIGHT);
		// (the Boss meter's words: WordsClear above; the watch's sign: Pass / Skip put the sign up afresh)
	}
	static void Clear(out Array<Actor> a)
	{
		for (int i = 0; i < a.Size(); i++) if (a[i] && !a[i].bDestroyed && a[i].health > 0) a[i].Destroy();
		a.Clear();
	}

	// the guns the player owns get rounds; for the fights (fight: MONSTER TIERS and THE BOSS) a shotgun too, where Doom's
	// pistol would be all
	static void TopUp(PlayerPawn mo, bool fight)
	{
		for (let i = mo.Inv; i; i = i.Inv)
		{
			let am = Ammo(i);
			if (am && am.Amount < am.MaxAmount / 2) am.Amount = am.MaxAmount / 2;
		}
		if (fight && !mo.FindInventory("Shotgun") && !ClassThere("BDWeaponSpawner")) mo.GiveInventory("Shotgun", 1);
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
	// the hostile monsters alive in booth k (MONSTER TIERS' waves, the gallery's targets, the Boss: counted, never
	// tracked, so a body RSQ Monsters swapped still counts, and a drill never spawns past what it needs)
	int Hostiles(int k)
	{
		int n = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.health <= 0 || !IsFighter(a)) continue;
			if (BoothOfTag(TagOf(a)) == k) n++;
		}
		return n;
	}
	// A FIGHTER (2026-12-14, the owner's note 31, MONSTER TIERS waited forever: rig, Brutal Doom 22 + the series): a
	// hostile monster that can chase you. Brutal Doom leaves live ISMONSTER actors behind a death: the crawling body
	// (DyingImpNoArm: no See state, health 50) and its head hitbox (Dying_Headshot, a HeadHitbox: NOCLIP, health 9999,
	// it never dies on its own), so "no monster left alive in the booth" never came true and no kill of theirs is a
	// wave's. Every monster a drill spawns has a See state and is no NOCLIP hitbox.
	bool IsFighter(Actor a)
	{
		return a && a.bISMONSTER && !a.bFRIENDLY && !a.bNOCLIP && a.SeeState != null && !IsHost(a);
	}
	String HostileNames(int k)
	{
		String r = "";
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.health <= 0 || !IsFighter(a)) continue;
			if (BoothOfTag(TagOf(a)) == k) r = r .. String.Format("%s%s h%d%s%s at %.0f %.0f; ", a.GetClassName(), a.bDORMANT ? " dormant" : "",
				a.health, a.bSHOOTABLE ? "" : " unshootable", a.bCORPSE ? " corpse" : "", a.pos.x, a.pos.y);
		}
		return r;
	}
	bool IsHost(Actor a)
	{
		for (int k = 1; k <= NT; k++) if (host[k] == a) return true;
		return false;
	}

	// =================================================================================================================
	// BOOTH 9: THE SHOOTING GALLERY (booth 2 until 2026-12-14b). Targets arrive two at a time over the north half, each on
	// a Visual Rewards beam (hidden and dormant until the beam lets it go; dormant also means it takes no damage, so it
	// cannot die unseen), TARGET! held over it, at the World Tier as it stands (no retier: a retier may swap a body for
	// another, and the old gallery lost count of those and spawned on and on: owner's note 14). Six in all: a new one
	// only while the kills and the ones up are under six (Hostiles: counted in the booth). Brutal Doom's zombie when it
	// is loaded, Doom's otherwise.
	void GalleryTick(PlayerPawn mo)
	{
		for (int i = targets.Size() - 1; i >= 0; i--)
		{
			let t = targets[i];
			if (!t || t.bDestroyed) { targets.Delete(i); targetWake.Delete(i); continue; }
			if (t.health <= 0) continue;
			if (t.bDORMANT && level.maptime >= targetWake[i]) { t.bDORMANT = false; HoldB(9, t, "TARGET!", C_RED, 1.0); }
		}
		if (level.maptime % 10 == 0)
		{
			int up = Hostiles(9);
			if (up < GALLERY_UP && kills + up < GALLERY_KILLS) SpawnTarget(mo);
		}
		if (reloads == 0 && kills >= 1 && level.maptime % 140 == 0) SayText(9, "RELOAD!");
	}

	void SpawnTarget(PlayerPawn mo)
	{
		let spot = Spot(9000 + TID_TARGET + spotNext % 6);
		spotNext++;
		if (!spot) return;
		let t = Fighter("ZombieMan", "RifleZombie", spot.Pos, mo, 0);
		if (!t) return;
		t.bDORMANT = true;
		spawned++;
		targets.Push(t); targetWake.Push(level.maptime + Beam(t, "v1", C_RED));
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!active || !e.Thing) return;
		let a = e.Thing;
		int i;
		// booth 9, the gallery: any monster of it (counted, not tracked)
		if (IsFighter(a) && st[9] == ST_DO && BoothOfTag(TagOf(a)) == 9)
		{
			kills++;
			lastDone[9] = level.maptime;
			Pop(a, C_GOLD, 1.0);
			Cheer(9, CHEERS[(kills - 1) % 3]);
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
			Pop(a, nade ? C_GOLD : C_GRAY, 1.0);
			if (nade) { nadeKills++; lastDone[7] = level.maptime; Cheer(7, "BOOM!"); }
			else SayText(7, "USE A GRENADE!");
			return;
		}
		// booth 2 and 10: any monster of the fight (counted, not tracked: a Colourful Hell body may have been swapped)
		if (IsFighter(a))
		{
			int b = BoothOfTag(TagOf(a));
			if (b == 2 && st[2] == ST_DO) { runKills++; lastDone[2] = level.maptime; Pop(a, CELL_RGB[clamp(tierNow, 1, 13) - 1], 1.0); Log(String.Format("wave %d kill (%d)", waveNo + 1, runKills)); }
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
		if (wc == lastGun && lastMag >= 0 && mag.Amount > lastMag && res.Amount < lastRes && cur == 9 && st[9] == ST_DO)
		{
			reloads++;
			lastDone[9] = level.maptime;
			Cheer(9, "GREAT!");
			if (hostLine[9] == "RELOAD!") SayText(9, "SHOOT!");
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
		// the console's answer (the rig; a key can be bound to it): netevent rsqct_answer 1 BEGIN, 2 REPEAT, 3 SKIP (the
		// test rig's only: no button skips)
		if (e.Name == "rsqct_answer")
		{
			int what = e.Args[0];
			if (what == A_SKIP) { int sk = askK > 0 ? askK : (sideK > 0 ? sideK : cur); if (sk > 0) DoAnswer(sk, what, false); }
			else if (what == A_REPEAT && askK < 0) { if (sideK > 0) DoAnswer(sideK, what, true); }
			else if (askK >= 0 && (what == A_BEGIN || what == A_REPEAT)) DoAnswer(askK, what, false);
			else Log(String.Format("answer %d: no question up", what));
			return;
		}
		// a holster by either hand: the gun in that hand as the event came and as the last tic ended (the rig's own
		// handler may have taken it already), confirmed by "rig.holster" in GunWatch
		if (e.Name == "rsqtr_holster" || e.Name == "rsqtr_holster_off")
		{
			int h = e.Name == "rsqtr_holster" ? 0 : 1;
			pendHolsterGun[h] = Cls(h == 0 ? mo.player.ReadyWeapon : mo.player.OffhandWeapon);
			pendHolsterWas[h] = h == 0 ? prevReady : prevOff;
			pendHolsterTic[h] = level.maptime;
		}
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
			// a holster, per hand (0 main, 1 off): the event, then the rig says the gun hangs in a holster
			for (int h = 0; h < 2; h++)
			{
				if (pendHolsterTic[h] < 0) continue;
				if (level.maptime - pendHolsterTic[h] > 8) { pendHolsterTic[h] = -1; continue; }
				bool inIt = (pendHolsterGun[h] != "None" && rig.GetInt("rig.holster", pendHolsterGun[h], 0, 0, mo) >= 0)
					|| (pendHolsterWas[h] != "None" && pendHolsterWas[h] != "" && rig.GetInt("rig.holster", pendHolsterWas[h], 0, 0, mo) >= 0);
				if (!inIt) continue;
				pendHolsterTic[h] = -1;
				Log(String.Format("holster, %s hand: %s", h == 1 ? "off" : "main", pendHolsterGun[h] != "None" ? pendHolsterGun[h] : pendHolsterWas[h]));
				if (!live) continue;
				holsters++;
				lastDone[cur] = level.maptime;
				if (cur == 1) RigStep(h == 1 ? RIG_OFF_HOLSTER : RIG_MAIN_HOLSTER, h == 1 ? "off hand holster" : "main hand holster");
				else { if (cur == 3 && draws == 0) SayText(3, "NOW DRAW!"); Cheer(cur, "NICE!"); }
			}
			// a draw, per hand ("rig.drawtic" moves: synced play state, set by the draw itself)
			for (int h = 0; h < 2; h++)
			{
				int dt = rig.GetInt("rig.drawtic", "", h, 0, mo);
				if (dt == lastDrawTic[h] || dt < 0) continue;
				lastDrawTic[h] = dt;
				Log(String.Format("draw, %s hand", h == 1 ? "off" : "main"));
				if (!live) continue;
				draws++;
				lastDone[cur] = level.maptime;
				if (cur == 1) RigStep(h == 1 ? RIG_OFF_DRAW : RIG_MAIN_DRAW, h == 1 ? "off hand draw" : "main hand draw");
				else { if (cur == 3 && holsters == 0) SayText(3, "HOLSTER IT!"); Cheer(cur, "NICE!"); }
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
			UnholdB(g, g.GetTag());
			HoldB(4, g, g.GetTag(), C_GREEN, 0.8);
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

	// BOOTH 3: two guns on the rack (real pickups: walk onto the rack and they are yours). SetKit took them from the player
	// as the booth started; one he still holds gets no pickup (it counts: nothing asks him to pick up a gun he holds). Each
	// pickup's name goes when it is taken (HoldB, WordsTick)
	void RackGuns(PlayerPawn mo)
	{
		Array<String> g;
		SlotGuns(mo, 3, 4, g);
		rackPicks.Clear();
		rackTaken.Clear();
		// the rack's guns out of his hands first (they are on the rack)
		for (int i = 0; i < g.Size() && i < 2; i++)
		{
			class<Inventory> c = g[i];
			let it = c ? mo.FindInventory(c) : null;
			if (!it) continue;
			bool wasReady = mo.player.ReadyWeapon == it;
			mo.TakeInventory(c, it.Amount);
			if (wasReady) mo.PickNewWeapon(null);
			rackTaken.Push(g[i]);
			Log(String.Format("rack: %s taken from the player for the rack", g[i]));
		}
		for (int i = 0; i < g.Size() && i < 2; i++)
		{
			let spot = Spot(3000 + TID_GUN + i);
			class<Actor> c = g[i];
			if (!spot || !c) continue;
			class<Inventory> ci = g[i];
			if (ci && mo.FindInventory(ci)) { Log(String.Format("rack: %s still held, no pickup (it counts)", g[i])); continue; }
			let a = Actor.Spawn(c, spot.Pos);
			if (a) { a.angle = spot.angle; HoldB(3, a, a.GetTag(), C_GOLD, 0.7); rackPicks.Push(a); }
		}
	}
	// HOLSTERS ends: a rack gun left lying goes, and every gun the rack took from him that he has not picked up is his again
	void RackBack(PlayerPawn mo)
	{
		for (int i = 0; i < rackPicks.Size(); i++)
		{
			let p = Inventory(rackPicks[i]);
			if (p && !p.bDestroyed && !p.Owner) p.Destroy();
		}
		rackPicks.Clear();
		if (!mo) { rackTaken.Clear(); return; }
		for (int i = 0; i < rackTaken.Size(); i++)
		{
			class<Inventory> c = rackTaken[i];
			if (c && !mo.FindInventory(c)) { mo.GiveInventory(c, 1); Log(String.Format("rack: %s given back", rackTaken[i])); }
		}
		rackTaken.Clear();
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
			GiveGun(mo, wantGuns[i]);
			let spot = Spot(4000 + TID_GUN + i);
			if (!spot) continue;
			let a = Actor.Spawn(c, spot.Pos);
			if (!a) continue;
			a.bSPECIAL = false;      // not a pickup: a picture of the gun
			a.bNOGRAVITY = true;
			a.bBRIGHT = true;        // full bright (2026-12-14b, owner's note 20: the guns on the wall were too dark to see)
			a.angle = spot.angle;
			shownGuns.Push(a);
			HoldB(4, a, a.GetTag(), C_GOLD, 0.8);
		}
		// a gun already in a hand counts as picked (owner's note 16: never ask for what he holds)
		String rn = Cls(mo.player.ReadyWeapon), on = Cls(mo.player.OffhandWeapon);
		for (int i = 0; i < wantGuns.Size(); i++)
			if ((wantGuns[i] == rn || wantGuns[i] == on) && pickedGuns.Find(wantGuns[i]) == pickedGuns.Size())
			{
				pickedGuns.Push(wantGuns[i]);
				for (int j = 0; j < shownGuns.Size(); j++)
				{
					let sg = shownGuns[j];
					if (sg && Cls(sg) == wantGuns[i]) { UnholdB(sg, sg.GetTag()); HoldB(4, sg, sg.GetTag(), C_GREEN, 0.8); }
				}
				Log(String.Format("wheel gun %s already in a hand: counted", wantGuns[i]));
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
			HoldB(5, b, "PUNCH IT", C_RED, 0.9);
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
				if (m) { ShotAdd(m); HoldB(5, m, "SWAT IT!", C_RED, 0.8); }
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
			UnholdB(m, "SWAT IT!");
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
			HoldB(6, b, s == 3 ? "PULL ME" : "GRAB ME", s == 3 ? C_CYAN : C_GOLD, 0.8);
		}
		if (!dummy && level.maptime - barrelGone[2] >= 70)
		{
			let spot = Spot(6000 + TID_TARGET);
			if (spot) { dummy = Actor.Spawn("RSQCT_Dummy", spot.Pos); if (dummy) { dummy.angle = spot.angle; HoldB(6, dummy, "TARGET!", C_RED, 1.0); } }
		}
	}
	// Distance Grab's news (RSQDG_Events.Tell, through props.zs RSQCT_TrainGrabEventService)
	void GrabEvent(String what, int hand, Actor a)
	{
		Log(String.Format("grab %s hand %d %s", what, hand, Cls(a)));
		if (!(st[6] == ST_DO && cur == 6)) return;
		bool barrel = Named(a, "barrel");
		if (what == "pull.lock" && barrel) { UnholdB(a, "PULL ME"); HoldB(6, a, "FLICK!", C_CYAN, 0.8); }
		// in a hand, its words go (a word over a barrel you carry is noise)
		if (barrel && (what.IndexOf("hold.") == 0 || what == "pull.caught")) { UnholdB(a, "GRAB ME"); UnholdB(a, "PULL ME"); UnholdB(a, "FLICK!"); }
		if (what == "pull.caught" && barrel)
		{
			pulls++;
			lastDone[6] = level.maptime;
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
			if (crate && C(pn)) { let p = Actor.Spawn(C(pn), crate.Pos); if (p) HoldB(7, p, "GRENADES", C_GOLD, 0.7); }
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
		HoldB(7, a, "TARGET!", C_RED, 0.9);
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
	// BOOTH 2: MONSTER TIERS (booth 9 until 2026-12-14b, playtest note 12: "the room labeled SHOOTING GALLERY is meant to
	// teach MONSTER TIERS"; note 14: "only a few are needed, enough for two or three tiers ... rank up after 2-3 kills").
	// Three waves of TIER_WAVE on the stages (blockmonsters keep them there), Common, Green, Blue: the World Tier one colour
	// up after each of the first two waves. A wave comes only when the one before is cleared (counted in the booth:
	// Hostiles(2)), so nothing spawns on. (was THE COLOUR RUN; 2026-12-14, owner's note 12: the room "should explain, in order: RSQ
	// Arcade has many monster tiers; they rank up or down based on your play. Let's rank up by killing a few. On rank-up:
	// you've ranked up! Monsters are now BLUE tier: faster, stronger. But you do X% more damage and have X% crit chance
	// (use the real numbers)").
	// THE REAL TIER: RSQ Monsters' World Tier, the server cvar rsq_mon_worldtier, set by name as RSQ Boss's Rank and its
	// tier-up write it (Miniboss/zscript/rsqmb/rank.zs, tierup.zs): RSQ Monsters makes every living monster follow with
	// its own tier flash (Monsters/zscript/monsters/RS_BDTier.zs WorldTick) and a monster spawning after it stands at it;
	// RSQ Boss's Rank, seeing the tier set from outside, moves to the middle of that colour. The booth starts the World Tier
	// at Common, ranks it up one colour after each of the first two waves, and puts it (and RSQ Boss's Rank, rsqmb_rank)
	// back as they were when it ends (TierRestore) or the map is left (WorldUnloaded).
	// THE NUMBERS are read back after the change, never typed here: RSQ Boss's "power.colour" (your damage from the
	// colour, permille: x (1 + rsqmb_power_step x (World Tier - 1)), Miniboss/zscript/rsqmb/power.zs) and RSQ Score's
	// "crit.chance.base" (where your crit chance starts: Random Crit Chance + rs_score_crit_tier_step a colour,
	// Score/zscript/rsscore/tracker.zs CritStart). A mod not loaded: its half of the line is left out. Monsters' own side
	// (health, damage, speed by colour: RS_BDTierData.zs) has no service answer, so the line says FASTER, STRONGER.
	// RSQ Monsters' ladder switched off (rsq_mon_bdtier): no World Tier to move; each wave is retiered in place to Common,
	// Green, Blue as before (RSQ Monsters' "retier"), and the words name the colour.
	// The color gallery's statues are put back at their colours after each change (CellsFix: every kit monster follows).
	bool TierLadder()
	{
		if (!Svc("RSQMN_RosterService") || !CVar.FindCVar("rsq_mon_worldtier")) return false;
		let on = CVar.FindCVar("rsq_mon_bdtier");
		return !on || on.GetBool();
	}
	static int WorldTierNow() { let c = CVar.FindCVar("rsq_mon_worldtier"); return c ? clamp(c.GetInt(), 1, 13) : 1; }
	void SetWorld(int t)
	{
		let c = CVar.FindCVar("rsq_mon_worldtier");
		if (c) c.SetInt(clamp(t, 1, 13));
		tierNow = clamp(t, 1, 13);
		cellsFixAt = level.maptime + 50;
	}
	void RestoreRank()
	{
		let r = CVar.FindCVar("rsqmb_rank");
		if (r && rankSaved > -900) { r.SetFloat(rankSaved); Log(String.Format("RSQ Boss's Rank put back: %.1f", rankSaved)); }
	}
	void TiersUp(PlayerPawn mo)
	{
		waveNo = -1; waveUp = false; runKills = 0; tierShowAt = 0;
		TopUp(mo, true);
		ladder = TierLadder();
		if (ladder)
		{
			if (!tierTouched)
			{
				tierSaved = WorldTierNow();
				let r = CVar.FindCVar("rsqmb_rank");
				rankSaved = r ? r.GetFloat() : -999;
				tierTouched = true;
			}
			SetWorld(1);
		}
		else tierNow = 1;
		waveAt = level.maptime + 35;
		waveStart = level.maptime;
		Log(String.Format("monster tiers: %s, World Tier was %d, now Common", ladder ? "the World Tier moves" : "no ladder (each wave retiered)", tierSaved));
	}
	void TierRestore()
	{
		if (!tierTouched) return;
		SetWorld(tierSaved);
		tierTouched = false;
		rankRestoreAt = level.maptime + 20;    // after RSQ Boss's Rank has seen the tier change (it moves to its middle)
		Log(String.Format("monster tiers: the World Tier put back to %d", tierSaved));
	}
	// RANKED UP: the next colour, and (40 tics on, the change made and followed) what it means
	void RankUp(PlayerPawn mo)
	{
		int to = tierNow + 1;
		if (ladder) SetWorld(to);
		else tierNow = to;
		// (2026-12-14, the owner at 06:25: the sign's tier lights up; no floating line. What it means is logged, 40 tics on)
		tierShowAt = level.maptime + 40;
		waveAt = level.maptime + RANK_GAP;
		waveStart = level.maptime;
		let sg = Spot(2000 + TID_SIGN);
		if (sg) { Pop(sg, CELL_RGB[to - 1], 2.0); Wave(sg, CELL_RGB[to - 1]); }
		Log(String.Format("rank up: World Tier %d %s", to, CELL_NAME[to - 1]));
	}
	void RankedUpWords(PlayerPawn mo)
	{
		int t = clamp(tierNow, 1, 13);
		// the owner's words (note 12): "You've ranked up! Monsters are now BLUE tier: faster, stronger. But you do X% more
		// damage and have X% crit chance"
		String s = "YOU'VE RANKED UP!|MONSTERS ARE NOW " .. CELL_NAME[t - 1] .. " TIER:|FASTER, STRONGER";
		int dmg = -1, crit = -1;
		let mb = Svc("RSQMB_Service");
		if (mb) { int v = mb.GetInt("power.colour", "", 0, 0, mo); if (v > 0) dmg = (v - 1000 + 5) / 10; }
		let sc = Svc("RS_ScoreService");
		if (sc) { int v = sc.GetInt("crit.chance.base", "", 0, 0, mo); if (v >= 0) crit = (v + 5) / 10; }
		if (dmg >= 0 && crit >= 0) s = s .. String.Format("|BUT YOU DO %d%% MORE DAMAGE|AND HAVE %d%% CRIT CHANCE", dmg, crit);
		else if (dmg >= 0) s = s .. String.Format("|BUT YOU DO %d%% MORE DAMAGE", dmg);
		else if (crit >= 0) s = s .. String.Format("|BUT YOU HAVE %d%% CRIT CHANCE", crit);
		s = s .. (waveNo + 1 < TIER_WAVES - 1 ? "|KILL A FEW MORE!" : "|ONE LAST WAVE!");
		Log(String.Format("ranked up to %s (World Tier now %d): damage %+d%%, crit %d%% (-1: not loaded)", CELL_NAME[t - 1], WorldTierNow(), dmg, crit));
	}
	void RunTick(PlayerPawn mo)
	{
		// (2026-12-14: no read delay: the next wave comes RANK_GAP after the rank-up; what it means only goes to the log)
		if (tierShowAt > 0 && level.maptime >= tierShowAt) { tierShowAt = 0; RankedUpWords(mo); }
		int t = clamp(tierNow, 1, 13);
		if (waveUp)
		{
			// the wave's arrivals let go as their beams end
			for (int i = 0; i < runMobs.Size(); i++)
			{
				let a = runMobs[i];
				if (a && !a.bDestroyed && a.bDORMANT && level.maptime >= waveAt) { a.bDORMANT = false; HoldB(2, a, CELL_NAME[t - 1], CELL_RGB[t - 1], 0.9); }
			}
			// CLEARED (2026-12-14, the owner's note 31: "he waits forever and nothing happens"): no hostile left alive in the
			// booth, or as many of the booth's monsters died as the waves put in (a body Brutal Doom keeps alive after its
			// death, or one that left the booth, never holds the room up)
			int left = level.maptime % 8 == 0 ? Hostiles(2) : -1;
			bool byKills = runKills >= (waveNo + 1) * TIER_WAVE;
			if (left > 0 && level.maptime % 70 == 0) Log(String.Format("wave %d: %d still counted alive (%s), %d of %d killed", waveNo + 1, left, HostileNames(2), runKills, (waveNo + 1) * TIER_WAVE));
			if (level.maptime > waveAt + 10 && (left == 0 || byKills))
			{
				if (left != 0) Log(String.Format("wave %d cleared by its kills (%d); %d still counted alive: %s", waveNo + 1, runKills, Hostiles(2), HostileNames(2)));
				// what is left of it goes (a crawling body, a stray): the next wave starts clean
				Clear(runMobs);
				waveUp = false;
				runMobs.Clear();
				Log(String.Format("wave %d %s cleared", waveNo + 1, CELL_NAME[t - 1]));
				if (waveNo >= TIER_WAVES - 1) { Pass(2, mo); return; }
				Cheer(2, "WAVE CLEAR!");
				RankUp(mo);
				SignTick(2);
			}
			return;
		}
		if (level.maptime < waveAt || waveNo >= TIER_WAVES - 1) return;
		waveNo++;
		waveUp = true;
		int beam = 1;
		for (int i = 0; i < TIER_WAVE; i++)
		{
			let spot = Spot(2000 + TID_TARGET + (waveNo * TIER_WAVE + i) % 6);
			if (!spot) continue;
			// the World Tier moving: a monster spawned now stands at it (tier 0, nothing asked); otherwise retiered in place
			let a = Fighter(WAVE_DOOM[waveNo], WAVE_BD[waveNo], spot.Pos, mo, ladder ? 0 : t);
			if (!a) continue;
			a.ClearCounters();
			a.bDORMANT = true;
			runMobs.Push(a);
			beam = max(beam, Beam(a, waveNo == 0 ? "v1" : "v2", CELL_RGB[t - 1]));
		}
		waveAt = level.maptime + beam;
		let sg = Spot(2000 + TID_SIGN);
		if (sg) Pop(sg, CELL_RGB[t - 1], 2.0);
		Log(String.Format("wave %d %s: %d up (World Tier %d), %d tics after the rank-up (or the start)", waveNo + 1, CELL_NAME[t - 1], runMobs.Size(), WorldTierNow(), level.maptime - waveStart));
	}

	// =================================================================================================================
	// BOOTH 10: THE BOSS (was INSERT COIN; its coin plate still flashes INSERT COIN). The Boss meter fills on the north wall (BOSS METER, its percent, FULL!); then the coin turns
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
				if (meterShown < 0) HoldB(10, m, "BOSS METER", C_GOLD, 1.0);
				else UnholdB(m, MeterText(meterShown));
				HoldB(10, m, MeterText(pct), pct >= 100 ? C_GOLD : C_WHITE, 0.9);
				meterShown = pct;
			}
			if (pct < 100) return;
			coinPhase = 1;
			lastDone[10] = level.maptime;
			if (m) { HoldB(10, m, "FULL!", C_GREEN, 1.2); Pop(m, C_GOLD, 1.5); }
			let cs = Spot(10000 + TID_GUN);
			if (cs)
			{
				coin = Actor.Spawn("RSQCT_Coin", cs.Pos);
				if (coin) { HoldB(10, coin, "INSERT COIN", C_GOLD, 1.0); HoldB(10, coin, "STEP ON THE PLATE", C_WHITE, 0.7); if (Svc("RSQMB_Service")) HoldB(10, coin, "OR WRIST AND USE", C_WHITE, 0.7); }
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
			if (boss && !boss.bDestroyed && boss.bDORMANT && level.maptime >= bossAt) { boss.bDORMANT = false; HoldB(10, boss, "BOSS!", C_RED, 1.4); }
			if (boss && !boss.bDestroyed && boss.health > BOSS_HP && level.maptime < bossAt + 70) boss.health = BOSS_HP;
			if (level.maptime > bossAt + 10 && level.maptime % 8 == 0 && Hostiles(10) == 0)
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
			// (the line under first: held words stack upward, so the title reads on top)
			if (l.Size() > 1) AreaHold(a, on ? l[1] : "NOT LOADED", on ? C_WHITE : C_GRAY, 0.7);
			AreaHold(a, l[0], on ? C_GOLD : C_GRAY, 1.0);
		}
	}

	// THE SPECIALS WING: each cabinet lit (and its sign gold) only when its mod is loaded
	void WingStart()
	{
		for (int i = 0; i < NSPEC; i++)
		{
			specOn[i] = ClassThere(SPEC_CLASS[i]);
			specDead[i] = -100;
			if (!specOn[i]) SetLight(TAG_WING + 1 + i, DIM);
			SignState(20 + i, specOn[i] ? 0 : 1);
		}
	}
	// cabinet i's sign (AreaUp, as the player walks into it): its name and two lines, gold when its mod is loaded
	void WingSign(int i)
	{
		let sg = Spot(TID_WING + 10 * i + 1);
		if (!sg) return;
		if (specOn[i])
		{
			// (its buttons by the player's own bindings: LiveKeys; a line whose button is not bound is red)
			Array<String> l;
			LiveKeys(SPEC_LINES[i]).Split(l, "|");
			for (int j = l.Size() - 1; j >= 0; j--)
			{
				bool red = l[j].Left(2) == "~R";
				AreaHold(sg, red ? l[j].Mid(2) : l[j], red ? C_RED : C_WHITE, 0.8);
			}
			AreaHold(sg, SPEC_NAME[i], C_GOLD, 1.1);
		}
		else { AreaHold(sg, "NOT LOADED", C_GRAY, 0.8); AreaHold(sg, SPEC_NAME[i], C_GRAY, 1.1); }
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

	// THE COLOR GALLERY: a statue in each cell at that colour. RSQ Monsters' answer for the body: a kit monster (Doom's or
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
			else if (mn) { rtA.Push(a); rtTier.Push(i + 1); rtTries.Push(10); }   // (Common too: a cell spawns at the World Tier)
			if (!a) continue;
			Pose(a, "Spawn", 0);
			statues[i] = a;
		}
	}
	// after the World Tier moved (MONSTER TIERS): every kit monster followed it, the statues too; each back to its colour
	void CellsFix()
	{
		let mn = Svc("RSQMN_RosterService");
		if (!mn) return;
		int n = 0;
		for (int i = 0; i < NCELL; i++)
		{
			let a = statues[i];
			if (!a || a.bDestroyed || mn.GetInt("set", "", 0, 0, a) == 1) continue;
			if (rtA.Find(a) < rtA.Size()) continue;
			rtA.Push(a); rtTier.Push(i + 1); rtTries.Push(20);
			n++;
		}
		if (n > 0) Log(String.Format("color gallery: %d statues put back at their colors", n));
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
		// in the gallery: the line of the cell nearest the player (the names are up: AreaUp; thirteen lines would pass
		// Visual Rewards' letters)
		let mo = Player();
		if (shownArea != 300 || !mo) return;
		int near = -1;
		double nd = 1e9;
		for (int i = 0; i < NCELL; i++)
		{
			let a = statues[i];
			if (!a || a.bDestroyed) continue;
			double d = (a.pos.xy - mo.pos.xy).Length();
			if (d < nd) { nd = d; near = i; }
		}
		// (no floating words since 2026-12-14: the gallery's wall sign says what it is)
		cellLine = near;
	}

	// =================================================================================================================
	// THE GHOST HAND: Tactical Rig answers "ghost.demo" in ui scope with the network event that plays it (hooks.zs, as How
	// To Play's SHOW ME rows ask it); each ask sent once by the console player's machine. THE MIRROR is asked in play
	// (MirrorUp / MirrorKeep / MirrorDown), except for an older Tactical Rig with no held show (mirrorLegacy): its ui
	// "mirror.show" every tic while the room wants it, which only pushes its timer on (never a hide and a show in turn).
	override void UiTick()
	{
		if (!active) return;
		let rig = Svc("RSQTR_RigService");
		if (askSent < askList.Size())
		{
			int from = askSent;
			askSent = askList.Size();
			if (rig) for (int i = from; i < askList.Size(); i++)
			{
				if (askListTic[i] < level.maptime - 2) continue;     // an old ask (a load): not played again
				Array<String> f;
				askList[i].Split(f, "|");
				if (f.Size() < 2) continue;
				String ev = rig.GetStringUI(f[0], f[1]);
				if (ev.Length() > 0) EventHandler.SendNetworkEvent(ev);
			}
		}
		if (rig && mirrorLegacy && mirrorPlace != "")
		{
			String sh = rig.GetStringUI("mirror.show", mirrorPlace);
			if (sh.Length() > 0) EventHandler.SendNetworkEvent(sh);
		}
	}
}
