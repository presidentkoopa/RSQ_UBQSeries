// RSQ_ArcadeSystems -- THE LOUNGE (owner 2026-12-23 01:18: "some plants, couches, tables, lamps. have fun, consider it an neon arcade art project"; 01:31: "a few
// weirdos hanging out"). The models are tools/arcade/forge/lounge.py's: every one faces north at angle 0, its foot's middle where the table below puts it.
// NO WORDS in here.
//
//   Some of it is in the break room, some in the bar room, round the bar (bar.zs) and the pool table (pool.zs has its own people); the rest in THE LOUNGE east of it
//   (three couches round a low table on the let in floor, two more booths, the table game, the jukebox) and in THE BOWLING ROOM (three couches at its lounge end).
//   Owner 2026-12-23 12:42, of the two plans: "this lounge is outstanding". Places: design/arcade_systems/BARROOM.md; the walls: tools/arcade/room_lounge.py.
//   THE COUCHES, THE CHAIR one or two who watch the lava lamp, or sleep; one on another couch, who watches the pool, the road or the lanes
//   THE TABLE GAME         half the time two are at it: they jerk at the sticks, and now and then one bangs on the glass. Its screen plays by itself
//   TWO WHO STAND ABOUT    one leans on the wall by the pool table; one has his nose on the window, always
//   THE JUKEBOX            (01:52: "different crowd by the jukebox") they bob to the song that plays, in time; one leans on it, and when it skips he hits it.
//                          Touch it: the radio's next station (radio.zs)
//   THE LAVA LAMPS         poke one: it bloops, and is in a hurry for ten seconds
//   THE LEAVES             brush them and they rustle and swing
//   THE ARC LAMPS          take hold of the cord: off, and on
// Who they are is the evening's (cast.zs); their bodies are the bar's (bar.zs RSQAS_BarFolk); what is loud there wakes who sleeps here.
class RSQAS_PropCouch2 : RSQAS_Prop {}
class RSQAS_PropWell : RSQAS_Prop {}
class RSQAS_PropChair : RSQAS_Prop {}
class RSQAS_PropArcade : RSQAS_Prop {}
class RSQAS_PropSide : RSQAS_Prop {}
class RSQAS_PropJukebox : RSQAS_Prop {}
class RSQAS_PropArc : RSQAS_Prop {}
class RSQAS_PropArcOff : RSQAS_Prop {}                                  // the same, its light out
class RSQAS_PropLeaf : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PropMonstera : RSQAS_PropLeaf {}
class RSQAS_PropSnake : RSQAS_PropLeaf {}
class RSQAS_PropCactus : RSQAS_PropLeaf {}
class RSQAS_PropLava : RSQAS_Prop {}                                    // its metal
class RSQAS_PropLavaGlass : RSQAS_Prop { Default { RenderStyle "Add"; Alpha 0.9; } }
class RSQAS_PropLavaWax : RSQAS_Prop                                    // 26 frames, end to end; the engine glides from each to the next
{
	States
	{
	Spawn:
		BAL1 ABCDEFGHIJKLMNOPQRSTUVWXYZ 9;
		Loop;
	Hurry:
		BAL1 ABCDEFGHIJKLMNOPQRSTUVWXYZ 3;
		Loop;
	}
	void Hurry(bool on)                         // goes on from the frame it is at
	{
		State s = on ? FindState("Hurry") : FindState("Spawn");
		for (int i = 0; i < frame && s; i++) s = s.NextState;
		if (s) SetState(s);
	}
}

class RSQAS_LoungeToy : RSQAS_Toy
{
	// ---- WHERE IT ALL STANDS. Move a thing here; what is done with it, its blocks and whoever sits on it come along. (The seats' and the game's own numbers, T_, are
	// their places in this list: put a new thing at the end.)
	enum EKind { K_PLAIN, K_COUCH, K_LAVA, K_ARC, K_LEAF, K_GAME, K_JUKE, K_BOOTH }
	enum EPlace { T_COUCH, T_WELL, T_CHAIR, T_LAVA, T_ARC, T_MONSTERA, T_SNAKE,                                      // the break room
		T_GAME, T_GAMEW, T_GAMEE, T_COUCH2, T_ARC2, T_LAVA2, T_MONSTERA2, T_CACTUS, T_SNAKE2, T_SIDE1, T_SIDE2, T_SIDE3, T_JUKE,          // the bar room, and what was there and stands in the lounge now
		T_BOOTH4, T_BOOTH5, T_SIDE4, T_SIDE5, T_WELL2, T_COUCH3, T_COUCH4, T_COUCH5, T_CHAIR2, T_CHAIR3, T_ARC3, T_LAVA3, T_SNAKE3,                                             // the lounge
		T_WELL3, T_COUCH6, T_COUCH7, T_COUCH8, T_CHAIR4, T_CHAIR5, T_ARC4, T_LAVA4, T_MONSTERA3, T_SNAKE4, T_SIDE6, T_CHAIR6, T_CHAIR7, THINGS }                                  // the bowling room
	static const String WHAT[] = { "RSQAS_PropCouch2", "RSQAS_PropWell", "RSQAS_PropChair", "RSQAS_PropLava", "RSQAS_PropArc", "RSQAS_PropMonstera", "RSQAS_PropSnake",
		"RSQAS_PropArcade", "RSQAS_PropChair", "RSQAS_PropChair", "RSQAS_PropCouch2", "RSQAS_PropArc", "RSQAS_PropLava", "RSQAS_PropMonstera", "RSQAS_PropCactus", "RSQAS_PropSnake", "RSQAS_PropSide", "RSQAS_PropSide", "RSQAS_PropSide", "RSQAS_PropJukebox",
		"RSQAS_PropBooth", "RSQAS_PropBooth", "RSQAS_PropSide", "RSQAS_PropSide", "RSQAS_PropWell", "RSQAS_PropCouch2", "RSQAS_PropCouch2", "RSQAS_PropCouch2", "RSQAS_PropChair", "RSQAS_PropChair", "RSQAS_PropArc", "RSQAS_PropLava", "RSQAS_PropSnake",
		"RSQAS_PropWell", "RSQAS_PropCouch2", "RSQAS_PropCouch2", "RSQAS_PropCouch2", "RSQAS_PropChair", "RSQAS_PropChair", "RSQAS_PropArc", "RSQAS_PropLava", "RSQAS_PropMonstera", "RSQAS_PropSnake", "RSQAS_PropSide", "RSQAS_PropChair", "RSQAS_PropChair" };
	static const int KIND[] =    { 1, 0, 0, 2, 3, 4, 4,                          5, 0, 0, 1, 3, 2, 4, 4, 4, 0, 0, 0, 6,
		7, 7, 0, 0, 0, 1, 1, 1, 0, 0, 3, 2, 4,
		0, 1, 1, 1, 0, 0, 3, 2, 4, 4, 0, 0, 0};             // EKind
	static const double PX[] =   { -222, -222, -282, -268, -176, -424, -318, 1196, 1162, 1230, 1100, 1152, 784, 1476, 1156, 968, 830, 910, 990, 1536,
		1330, 1410, 1330, 1410, 1448, 1448, 1514, 1448, 1389, 1389, 1530, 1380, 1162,
		738, 738, 738, 674, 800, 800, 690, 800, 690, 1088, 862, 896, 830};
	static const double PY[] =   { -240, -200, -196, -246, -250, -238, -240, 92, 92, 92, 232, 236, 230, 408, 60, 236, 48, 48, 48, 96,
		72, 72, 48, 48, 250, 184, 250, 316, 216, 284, 330, 406, 392,
		400, 340, 462, 400, 370, 432, 496, 506, 306, 288, 300, 292, 292};       // (T_SIDE1 to 3: bar.zs BoothX, TABLEY)
	static const double TURN[] = {    0,    0,  -94,    0,    0,    0,    0,        0,  -90,   90,  180,  180,   0,  120,    0,  70,   0,   0,   0,  90,
		180, 180, 0, 0, 0, 0, 90, 180, -60, -120, 140, 0, 40,
		0, 0, 180, -90, 75, 105, 205, 0, 60, 0, 0, -20, 20};       // 0 faces north, 90 west, -90 east
	static const double WIDE[] = {   12,   14,   13,    8,    8,   10,    8,       12,   13,   13,   12,    8,   8,   10,    8,   8,   9,   9,   9,  14,
		8.5, 8.5, 9, 9, 14, 12, 12, 12, 13, 13, 8, 8, 8,
		14, 12, 12, 12, 13, 13, 8, 8, 10, 8, 9, 13, 13};       // half of the block a player cannot walk through
	static const double HIGH[] = {   30,   18,   30,   58,   60,   40,   40,       25,   30,   30,   30,   60,  58,   40,   50,  40,  25,  25,  25,  58,
		30, 30, 25, 25, 18, 30, 30, 30, 30, 30, 60, 58, 40,
		18, 30, 30, 30, 30, 30, 60, 58, 40, 40, 25, 30, 30};
	static const double REACH[] = {   0,    0,    0,   10,   10,   22,   11,        0,    0,    0,    0,   10,  10,   22,   12,  11,   0,   0,   0,  21,
		0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 10, 11,
		0, 0, 0, 0, 0, 0, 10, 10, 22, 11, 0, 0, 0};       // how near a hand touches it
	const COUCHTOP = 16.0; const CHAIRTOP = 16.8;
	// ---- WHO SITS WHERE: the thing, and how far along it (a couch has three seats). -1: he stands, at STX, STY, looking STA
	const SPOTS = 27; const FOLK = 13;
	static const int SPT[] =     { 0, 0, 0, 2, 8, 9, 10, 10, 10, 25, 25, 25, 26, 26, 26, 27, 27, 27, 34, 34, 34, 35, 35, 35, 36, 36, 36 };      // (T_COUCH, T_CHAIR, T_GAMEW, T_GAMEE, T_COUCH2; T_COUCH3 to 5 in the lounge, T_COUCH6 to 8 by the lanes)
	static const double SPO[] =  { -18, 0, 18, 0, 0, 0, -18, 0, 18, -18, 0, 18, -18, 0, 18, -18, 0, 18, -18, 0, 18, -18, 0, 18, -18, 0, 18 };
	const ROUND0 = 9; const LANES0 = 18;        // where the seats of the lounge and of the bowling room begin
	// by the pool table's wall; at the window; four at the jukebox (the first leans on it); and one at each end of the middle booth
	static const double STX[] =  { 1290, 1455, 1519, 1504, 1480, 1512, 878, 942 };
	static const double STY[] =  {  54,  54,  120,   78,   90,  146,  60,  60 };
	static const double STA[] =  { 270, 270,  200,    0,    0,  -65, 270, 270 };
	const JUKE0 = 7; const GUARD0 = 11;         // where those begin among the people

	int age;
	bool begun, dark[THINGS], on[THINGS * 2];
	Actor thing[THINGS], arcOff[THINGS], wax[THINGS];
	double swing[THINGS], swung[THINGS];
	int hurry[THINGS], rustleAt;
	int skipAt, skipT;                          // the jukebox's record sticks
	bool gameShut, jukeShut, jukeTaken;         // out of order, or somebody at it (order.zs)
	// who is here: 0 and 1 in the couch corner, 2 and 3 at the game, 4 on one of the other couches, 5 by the pool, 6 at the window, 7 to 10 at the jukebox, 11 and 12 the guards
	RSQAS_BarFolk pal[FOLK]; int palId[FOLK], palOdd[FOLK], palSpot[FOLK], playAt[FOLK];       // a spot, SPOTS and over one who stands, -1 not here

	void Come(int r, int place, int n, int spot)
	{
		palSpot[r] = palId[r] = -1; palOdd[r] = RSQAS_BarFolk.ODD_NONE;
		let who = RSQAS_Cast.Who(place, n);
		if (!who) return;
		palSpot[r] = spot; palId[r] = who.id;
		int o = who.habit;
		if (o == RSQAS_BarFolk.ODD_STARE || o == RSQAS_BarFolk.ODD_HICCUP || (o == RSQAS_BarFolk.ODD_SLEEP && (r < 2 || r == 4)) || (o == RSQAS_BarFolk.ODD_GUITAR && r >= JUKE0 && r < GUARD0)) palOdd[r] = o;
		if (r == 6 && o == RSQAS_BarFolk.ODD_STARE) palOdd[r] = RSQAS_BarFolk.ODD_NONE;            // (he has eyes for the window only)
	}
	void Begin()
	{
		begun = true;
		static const int CORNER[] = { 0, 3, 2, 3, 0, 1 };                                         // two of the couch's three seats and the chair, never on top of one another
		int c = Random[rsqastoy](0, 2) * 2;
		Come(0, RSQAS_Cast.COUCH, 0, CORNER[c]); Come(1, RSQAS_Cast.COUCH, 1, CORNER[c + 1]);
		if (c == 4) palSpot[1] = palSpot[1] < 0 ? -1 : 2;
		Come(2, RSQAS_Cast.TABLEGAME, 0, 4); Come(3, RSQAS_Cast.TABLEGAME, 1, 5);
		Come(4, RSQAS_Cast.COUCH2, 0, Random[rsqastoy](6, SPOTS - 1));                          // the bar room's couch, one of the lounge's three or of the three by the lanes
		Come(5, RSQAS_Cast.POOLWALL, 0, SPOTS); Come(6, RSQAS_Cast.WINDOW, 0, SPOTS + 1);
		for (int i = 0; i < 4; i++) Come(JUKE0 + i, RSQAS_Cast.JUKE, i, SPOTS + 2 + i);
		for (int i = 0; i < 2; i++) Come(GUARD0 + i, RSQAS_Cast.GUARD, i, SPOTS + 6 + i);
		skipAt = age + 35 * Random[rsqastoy](40, 120);
	}
	Vector3 Seat(int spot, double high)         // his feet are in the seat: what is below its top is not seen, and so he sits
	{
		if (spot >= SPOTS) return (STX[spot - SPOTS], STY[spot - SPOTS], 0);
		int t = SPT[spot];
		bool couch = KIND[t] == K_COUCH;
		double f = TURN[t] + 90, z = (couch ? COUCHTOP : CHAIRTOP) - high * 0.32, side = SPO[spot], fwd = couch ? 3 : 1;
		return (PX[t] + cos(f) * fwd + sin(f) * side, PY[t] + sin(f) * fwd - cos(f) * side, z);
	}
	double Faces(int spot) { return spot >= SPOTS ? STA[spot - SPOTS] : 90 + TURN[SPT[spot]]; }

	override void Lay()
	{
		if (!begun) Begin();
		for (int i = 0; i < THINGS; i++)
		{
			swing[i] = swung[i] = 0; hurry[i] = 0; arcOff[i] = null; wax[i] = null;
			String n = WHAT[i];
			class<Actor> c = n;
			thing[i] = null;
			if (c) thing[i] = Put(c, (PX[i], PY[i], 0), TURN[i]);
			double a = cos(TURN[i]), b = sin(TURN[i]);
			if (KIND[i] == K_COUCH) for (int j = -1; j <= 1; j++) Block(PX[i] + a * j * 24, PY[i] + b * j * 24, WIDE[i], HIGH[i]);
			else if (KIND[i] == K_BOOTH) for (int j = -1; j <= 1; j++) Block(PX[i] + a * j * 13.5, PY[i] + b * j * 13.5 + 0.5, WIDE[i], HIGH[i]);
			else if (KIND[i] == K_GAME) for (int j = -1; j <= 1; j += 2) Block(PX[i] + a * j * 9, PY[i] + b * j * 9, WIDE[i], HIGH[i]);
			else Block(PX[i], PY[i], WIDE[i], HIGH[i]);
			if (KIND[i] == K_LAVA)
			{
				wax[i] = Put("RSQAS_PropLavaWax", (PX[i], PY[i], 0));
				Put("RSQAS_PropLavaGlass", (PX[i], PY[i], 0));
			}
			else if (KIND[i] == K_ARC) { arcOff[i] = Put("RSQAS_PropArcOff", (PX[i], PY[i], 0), TURN[i]); Lamp(i); }
		}
		for (int r = 0; r < FOLK; r++)
		{
			pal[r] = null;
			if (palSpot[r] < 0) continue;
			let who = RSQAS_Cast.Him(palId[r]);
			if (!who) continue;
			class<Actor> c = who.kind;
			pal[r] = RSQAS_BarFolk.Person(who, Seat(palSpot[r], (c ? GetDefaultByType(c).height : 56) * who.high), Faces(palSpot[r]), palOdd[r]);
			playAt[r] = age + Random[rsqastoy](40, 120);
		}
	}
	override void Wipe() { Unstick(); for (int r = 0; r < FOLK; r++) if (pal[r]) pal[r].Wipe(); Super.Wipe(); }
	void Lamp(int i) { if (thing[i]) thing[i].bInvisible = dark[i] && arcOff[i] != null; if (arcOff[i]) arcOff[i].bInvisible = !dark[i]; }

	// a hand has just come within reach of thing t, between two heights (without a headset: USE is pressed on it)
	bool Brushed(RSQAS_ToyHands h, int i, int t, double z0, double z1)
	{
		bool now = false;
		if (h.good[i])
		{
			if (h.vr) now = h.palm[i].z > z0 && h.palm[i].z < z1 && (h.palm[i].xy - (PX[t], PY[t])).Length() < REACH[t];
			else now = h.press[i] && h.Off(i, (PX[t], PY[t], clamp(h.mo.player.viewz + h.way[i].z * (h.mo.pos.xy - (PX[t], PY[t])).Length(), z0, z1))) < REACH[t];
		}
		int k = t * 2 + i;
		bool fresh = now && (!h.vr || !on[k]);
		on[k] = now;
		return fresh;
	}
	override void Step(RSQAS_ToyHands h)
	{
		age++;
		let mo = h.mo;
		for (int t = 0; t < THINGS; t++)
		{
			if (hurry[t] > 0 && --hurry[t] == 0) { let w = RSQAS_PropLavaWax(wax[t]); if (w) w.Hurry(false); }
			if (KIND[t] == K_LEAF && thing[t] && (swing[t] != 0 || swung[t] != 0))                    // it swings back
			{
				swing[t] = swing[t] * 0.93 - swung[t] * 0.12; swung[t] += swing[t];
				if (abs(swing[t]) < 0.02 && abs(swung[t]) < 0.05) swing[t] = swung[t] = 0;
				thing[t].angle = TURN[t] + swung[t];
			}
			if (REACH[t] <= 0 || (mo.pos.xy - (PX[t], PY[t])).Length() > 110) continue;
			for (int i = 0; i < 2; i++)
			{
				if (KIND[t] == K_LAVA)
				{
					if (!Brushed(h, i, t, 14, 54)) continue;
					if (hurry[t] <= 0) { let w = RSQAS_PropLavaWax(wax[t]); if (w) w.Hurry(true); }
					hurry[t] = 350;
					Say("rsqas/lava_bloop", thing[t]);
				}
				else if (KIND[t] == K_ARC)      // its cord hangs under its shade, out over the couch (lounge.py arc: 25 out, 62 to 77 up)
				{
					double ca = cos(TURN[t]), sa = sin(TURN[t]), cx = PX[t] + 2.4 * ca - 25 * sa, cy = PY[t] + 2.4 * sa + 25 * ca;
					bool at = h.good[i] && (h.vr ? h.palm[i].z > 40 && h.palm[i].z < 78 && (h.palm[i].xy - (cx, cy)).Length() < REACH[t] : h.Off(i, (cx, cy, 62)) < 8);
					if (!at) continue;
					h.Want(i);
					if (h.press[i]) { dark[t] = !dark[t]; Lamp(t); Say("rsqas/lamp_click", thing[t]); }
				}
				else if (KIND[t] == K_JUKE)
				{
					if (!Brushed(h, i, t, 12, 60) || jukeShut || jukeTaken) continue;
					let ra = Radio();
					Say("rsqas/juke_key", thing[t]);
					if (ra) { Unstick(); ra.Turn(1); }                                                   // (radio.zs: the next station, and the panel in the break room shows it)
				}
				else if (Brushed(h, i, t, 12, REACH[t] > 20 ? 70 : 50)) Rustle(t);
			}
		}
		// who is here
		bool loud = (mo.player.cmd.buttons & BT_ATTACK) != 0;
		int live = 0;
		for (int i = 0; i < room.toys.Size(); i++) { let b = RSQAS_BarToy(room.toys[i]); if (b) { live = b.wasLive; if (level.maptime - b.loudAt < 3) loud = true; } }
		Stick();
		double beat = Beat();
		for (int r = 0; r < FOLK; r++)
		{
			let f = pal[r];
			if (!f || f.led) continue;                                                                // (dance.zs has two of them)
			f.leanTo = 0;
			f.Struck(h);
			if (r < 2)
			{
				if ((mo.pos.xy - f.at.xy).Length() < 90 && (age / 160 + r) % 4 == 0) f.Face(mo.pos.xy);         // who is that. Then back to the lamp
				else f.Face((PX[T_LAVA], PY[T_LAVA]));
			}
			else if (r == 2 || r == 3) f.want = Faces(palSpot[r]);
			else if (r == 6)                    // nothing gets him away from there. (His breath is on it)
			{
				f.want = 270 + 30 * sin(age * 0.5);
				if (live == 2) { f.leanTo = 2; if (age % 90 == 0 && Random[rsqastoy](0, 1)) f.hop = 10; }
				if (age % 100 == 0 && f.pup.mo) f.pup.mo.A_SpawnParticle(0xDCE6F5, SPF_FULLBRIGHT, 50, 3.5, 0, 0, -3, f.tall * 0.8, 0, 0, 0.03, 0, 0, 0, 0.35, -1, 0.06);
			}
			else if (r >= GUARD0)               // the baron's two. They look everywhere at once, and start at everything
			{
				f.want = 270 + 55 * sin(age * 2.3 + r * 120) + 20 * sin(age * 7.1);
				if (loud && f.mood <= 0) { f.Act(3, 14); f.hop = 10; f.Voice(true, 0.4); }
			}
			else if (r >= JUKE0) Dance(r, f, beat);
			else if (r == 4 && palSpot[r] >= LANES0) f.Face((978, 760));                                      // down the lanes
			else if (r == 4 && palSpot[r] >= ROUND0) f.Face((1560, 250));                                     // out of the window (window.zs)
			else if (live == 2 && (age / 350 + r) % 3) f.Face((996, -200));                                   // the fight; else the pool (BARROOM.md: its table's middle)
			else if (r == 5) f.Face((f.at.x, -200));                                                        // at the lounge's glass over the ring
			else f.Face((880, 152));
			f.Fidget(mo, loud);
			if (r == 2 || r == 3) AtGame(r, f);
			f.Step(mo, false);
		}
	}
	// ---- THE JUKEBOX. It has no songs of its own: it is the radio's (radio.zs), and it knows how loud our own song is just now
	RSQAS_Radio Radio() { let ra = RSQAS_Radio(EventHandler.Find("RSQAS_Radio")); return ra && ra.page && ra.scan < 0 ? ra : null; }
	double Beat()
	{
		let ra = Radio();
		double v = ra ? ra.Beat(0) : -1;
		return v >= 0 ? v : 0.5 + 0.5 * sin(age * 20.6);                                          // (another's song cannot be heard by a script: 120 to the minute then)
	}
	void Dance(int r, RSQAS_BarFolk f, double beat)
	{
		int n = r - JUKE0;
		f.want = STA[palSpot[r] - SPOTS];
		if (skipT > 0 || jukeShut) { f.rise *= 0.5; f.Face((PX[T_JUKE], PY[T_JUKE])); return; }                  // it has stopped. They look at it
		double foot = abs(sin(age * 10.3 + n * 40));                                                // both feet, one beat behind the next man
		f.rise += ((n ? 5.5 : 1.5) * beat * foot - f.rise) * 0.6;
		f.want += (n ? 24 : 6) * sin(age * 5.15 + n * 80);
		if (f.habit == RSQAS_BarFolk.ODD_GUITAR)
		{
			f.want = 180 + 35 * sin(age * 5.15);                                                      // he plays to the room
			if (f.mood <= 0 && beat > 0.35) f.Act(2, 18);
		}
		else if (n && f.mood <= 0 && beat > 0.6 && Random[rsqasfx](0, 90) == 0) f.Act(2, 14);
	}
	void Stick()                                // now and then the record sticks, until somebody hits the box
	{
		if (skipT > 0)
		{
			let ra = Radio();
			if (!ra) { skipT = 0; return; }
			skipT--;
			if (skipT > 12 && skipT % 5 == 0) SetMusicVolume(ra.vol * ((skipT / 5) % 2 ? 0.15 : 0.9));
			let f = pal[JUKE0];
			if (skipT == 14 && f) { f.nap = false; f.Act(2, 14); f.look = f.want; Say("rsqas/juke_hit", thing[T_JUKE]); }
			if (skipT == 10) SetMusicVolume(ra.vol);
			if (skipT == 0) skipAt = age + 35 * Random[rsqastoy](90, 240);
		}
		else if (age > skipAt && pal[JUKE0] && !jukeShut && Radio()) { skipT = 62; }
	}
	void Unstick() { if (skipT > 0) { skipT = 0; skipAt = age + 35 * 90; let ra = Radio(); if (ra) SetMusicVolume(ra.vol); } }
	void Rustle(int t)
	{
		swing[t] = 2.2 * (Random[rsqasfx](0, 1) ? 1 : -1);
		if (thing[t] && age > rustleAt) { rustleAt = age + 12; thing[t].A_StartSound("rsqas/leaf_rustle", CHAN_AUTO); }
	}
	// at the game: a jerk at the stick, and when it goes against him, the flat of the hand on the glass
	void AtGame(int r, RSQAS_BarFolk f)
	{
		if (age < playAt[r]) return;
		int luck = Random[rsqastoy](0, 11);
		if (luck == 0)
		{
			f.Act(2, 16); f.Voice(false, 0.5);
			if (thing[T_GAME]) thing[T_GAME].A_StartSound("rsqas/table_bang", CHAN_AUTO);
			let o = pal[5 - r];                                                                       // (2 and 3 play one another)
			if (o) { o.Act(3, 10); o.hop = 10; playAt[5 - r] = age + 40; }
			playAt[r] = age + 70;
			return;
		}
		f.Act(luck < 3 ? 3 : 0, luck < 3 ? 5 : 0);
		f.want += luck % 2 ? 24 : -24; f.look += luck % 2 ? 10 : -10;                               // he leans into it
		playAt[r] = age + Random[rsqastoy](8, 45);
	}
}
