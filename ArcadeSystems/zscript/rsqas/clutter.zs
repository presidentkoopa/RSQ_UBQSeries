// RSQ_ArcadeSystems -- SMALL STUFF EVERYWHERE (owner 2026-12-23 13:52: "more detail, more cute, more life"; 14:27: "i love all your ideas"). The models and the pictures
// are tools/arcade/forge/clutter.py's. NO WORDS in here.
//
//   COASTERS          under the glasses on the bar and the little tables, a stack of them, one that leans on a glass. Take one and flick it: it sails, lands, slides
//   WET RINGS         on the bar, a rail, the tables. Lift a glass off bare wood, he or a guest, and there is a fresh one; it dries in three minutes
//   POPCORN           a bucket tipped over by the lanes, one by the arena's window; a full one on the bowling room's low table: a hand down in it has a handful, at its
//                     edge a single piece. Let go and it falls
//   PICTURES          our own rooms and the marine, as old photographs, each a little askew. A hand on the frame's edge turns it; near enough and it hangs straight.
//                     Next visit they have crept again
//   BOWLING SHOES     on their rack by the bowling room's door, some pairs out, one pair for hooves. Take one; near its own place it goes back there
//   CHALK             on the pool table's rail and the floor. When one of the two chalks his cue the cube is at its tip, and it puffs
//   COATS             on hooks in the lounge, just round the corner from the bar: they sway when he brushes by
//
// What only stands there does no work at all (RSQAS_Clut has no Tick); what is out of his reach is not looked at but every eighth tic. Nothing here is in a savegame.
class RSQAS_Clut : RSQAS_Prop { Default { +INTERPOLATEANGLES } override void Tick() {} }
class RSQAS_ClutCoaster0 : RSQAS_Clut {}
class RSQAS_ClutCoaster1 : RSQAS_Clut {}
class RSQAS_ClutCoaster2 : RSQAS_Clut {}
class RSQAS_ClutKernel : RSQAS_Clut {}
class RSQAS_ClutHandful : RSQAS_Clut {}
class RSQAS_ClutBucket : RSQAS_Clut {}                                  // frames A to D: full, lower, nearly gone, gone
class RSQAS_ClutTipped : RSQAS_Clut {}
class RSQAS_ClutFrame0 : RSQAS_Clut {}
class RSQAS_ClutFrame1 : RSQAS_Clut {}
class RSQAS_ClutFrame2 : RSQAS_Clut {}
class RSQAS_ClutFrame3 : RSQAS_Clut {}
class RSQAS_ClutFrame4 : RSQAS_Clut {}
class RSQAS_ClutFrame5 : RSQAS_Clut {}
class RSQAS_ClutFrame6 : RSQAS_Clut {}
class RSQAS_ClutFrame7 : RSQAS_Clut {}
class RSQAS_ClutFrame8 : RSQAS_Clut {}
class RSQAS_ClutShoe0 : RSQAS_Clut {}                                   // a size's left one, and its right one; the last two are for hooves
class RSQAS_ClutShoe1 : RSQAS_Clut {}
class RSQAS_ClutShoe2 : RSQAS_Clut {}
class RSQAS_ClutShoe3 : RSQAS_Clut {}
class RSQAS_ClutShoe4 : RSQAS_Clut {}
class RSQAS_ClutShoe5 : RSQAS_Clut {}
class RSQAS_ClutShoe6 : RSQAS_Clut {}
class RSQAS_ClutShoe7 : RSQAS_Clut {}
class RSQAS_ClutShoe8 : RSQAS_Clut {}
class RSQAS_ClutShoe9 : RSQAS_Clut {}
class RSQAS_ClutShoe10 : RSQAS_Clut {}
class RSQAS_ClutShoe11 : RSQAS_Clut {}
class RSQAS_ClutShoe12 : RSQAS_Clut {}
class RSQAS_ClutShoe13 : RSQAS_Clut {}
class RSQAS_ClutRack : RSQAS_Clut {}
class RSQAS_ClutChalk : RSQAS_Clut {}
class RSQAS_ClutHooks : RSQAS_Clut {}
class RSQAS_ClutJacket : RSQAS_Clut {}
class RSQAS_ClutLongCoat : RSQAS_Clut {}
class RSQAS_ClutGreatCoat : RSQAS_Clut {}
class RSQAS_ClutHat : RSQAS_Clut {}
class RSQAS_ClutFlat : RSQAS_ToyPic { Default { +FLATSPRITE RenderStyle "Translucent"; } override void Tick() {} }                  // a ring, chalk: a picture lying on something

// A THING HE CAN TAKE: where it belongs, where it is, how it goes
class RSQAS_Loose play
{
	enum EKind { COASTER, SHOE, GRAIN, HANDFUL }
	enum EHow { AT_HOME, IN_HAND, FLIES, LIES }
	Actor mo;
	int kind, how, since, hand;
	bool leans;
	Vector3 home, at, going;
	double yaw0, tip0, yaw, tip, side, spin, tumble;                // the angle, the pitch (nose down is plus) and the roll it has; the first two at home
	void Show() { if (!mo) return; mo.SetOrigin(at, true); mo.angle = yaw; mo.pitch = tip; mo.roll = side; }
	void Back() { how = AT_HOME; since = 0; at = home; yaw = yaw0; tip = tip0; side = 0; going = (0, 0, 0); spin = tumble = 0; Show(); if (mo) mo.ClearInterpolation(); }
}

class RSQAS_ClutterToy : RSQAS_Toy
{
	// ---- WHERE IT ALL IS (tools/arcade/roomview/clutter_view.py draws from these same tables). BARROOM.md has the rooms
	// coasters: under eight of the thirteen glasses; one that leans on the ninth; two that lie about, a stack of four; the booths' tables, the lounge's, the bowling room's,
	// the break room's; the table game's
	const COASTERS = 27; const LEANER = 8;
	static const double CSX[] = { 539, 552, 578, 591, 662, 688, 701, 727,  675,  552.5, 697, 721, 721.4, 720.8, 721.2,  833, 913, 914, 993, 1333, 1413,  1442, 1457.5,  747.5, 865,  -228, 1180 };
	static const double CSY[] = { 164, 164, 164, 164, 164, 164, 164, 164,  160.65,  176, 176.3, 176, 175.7, 176.3, 176.1,  46, 46, 53, 46, 46, 46,  243, 251.5,  401.5, 298,  -207, 86 };
	static const double CSZ[] = { 31, 31, 31, 31, 31, 31, 31, 31,  32.83,  31, 31, 31, 31.28, 31.56, 31.84,  25, 25, 25, 25, 25, 25,  14.06, 14.06,  14.06, 25,  14.06, 24.06 };
	static const int CSK[] = { 0, 1, 0, 1, 1, 0, 1, 0,  0,  1, 0, 0, 1, 1, 0,  0, 1, 0, 1, 2, 2,  2, 2,  1, 1,  1, 2 };
	static const double CSA[] = { 20, 200, 95, 310, 140, 15, 260, 75,  90,  40, 170, 0, 50, 110, 200,  30, 280, 130, 70, 215, 100,  60, 310,  20, 145,  250, 80 };
	// rings on wood (kind 0 to 3) and on dark glass (4, 5); how large: a glass's foot is about 1.95
	const RINGN = 19;
	static const double RGX[] = { 533, 560, 584, 596.5, 641, 668.5, 703, 733, 572, 664,  852.5,  827, 907, 987, 1327, 1407, 859,  1448, 1446 };
	static const double RGY[] = { 160.5, 161, 162.5, 168.5, 166.5, 161, 172, 168, 176, 175,  131.8,  43, 43, 43, 43, 43, 295,  240, 259.5 };
	static const double RGZ[] = { 31, 31, 31, 31, 31, 31, 31, 31, 31, 31,  23.42,  25, 25, 25, 25, 25, 25,  14.06, 14.06 };
	static const int RGK[] = { 0, 2, 1, 3, 1, 0, 2, 3, 1, 2,  1,  2, 1, 0, 3, 1, 1,  4, 5 };
	static const double RGA[] = { 10, 80, 200, 330, 120, 250, 45, 170, 300, 90,  0,  15, 160, 270, 60, 110, 200,  0, 130 };
	const RINGSIZE = 0.0415; const FRESH = 10; const DRIES = 35 * 180;
	// the popcorn: two that were tipped (their mouths' way), and the full one
	static const double TPX[] = { 1098, 742 }; static const double TPY[] = { 434, 53 }; static const double TPA[] = { 262, 172 };
	const BUX = 737.0; const BUY = 405.0; const BUZ = 14.06; const TALLB = 6.6; const PORTIONS = 24; const GRAINS = 24;
	// the pictures: on which wall (the way it looks), which one
	const FRAMES = 9; const HALFW = 12.5; const HALFH = 9.5;
	static const double FRX[] = { 913.5, 1084,  1205, 1282, 1136,  758, 744, 947, 1112 };
	static const double FRY[] = { 248, 248,  36, 36, 362,  264, 540, 264, 424 };
	static const double FRZ[] = { 58, 56,  56, 58, 56,  56, 58, 55, 56 };
	static const double FRA[] = { 270, 270,  90, 90, 0,  90, 270, 90, 180 };
	static const int FRP[] = { 2, 5,  6, 0, 1,  3, 8, 7, 4 };
	// the shoes: a size (forge SHOES) for each place on the rack, from the bottom left as he looks at it; -1 is out. The rack looks north
	const RACKX = 947.0; const RACKY = 277.0; const COLUMN = 9.2; const SHOELEAN = 12.0;
	static const int SHK[] = { 6, -1, 2, 3, 4,  3, 5, 1, -1, 0,  2, 0, -1, 4, 1 };
	static const double SHZ[] = { 6, 16, 26 };                       // true heights of the shelves' front edges
	// chalk: on the rail, on the floor; the cube
	const CHALKS = 7;
	static const double CHX[] = { 893, 866, 900.7,  846, 903, 880, 918 }; static const double CHY[] = { 172.2, 131.6, 172.4,  128, 117, 226, 183 };
	static const double CHZ[] = { 23.5, 23.5, 23.5,  0.3, 0.3, 0.3, 0.3 }; static const int CHK[] = { 0, 0, 2,  1, 1, 1, 1 };
	static const double CHS[] = { 0.075, 0.06, 0.03,  0.17, 0.11, 0.21, 0.13 }; static const double CHA[] = { 22, 200, 10,  0, 90, 200, 300 };
	const CUBEX = 917.4; const CUBEY = 131.2; const CUBEZ = 24.2;
	// the coats, from the south end of their rail (it looks east)
	const COATN = 4; const HOOKX = 1136.0; const HOOKY = 295.0; const HOOKZ = 52.0;
	static const double CTY[] = { -23.5, -9.5, 9, 25.5 }; static const double CTL[] = { 20, 33, 30, 8 }; static const double CTW[] = { 8, 9, 14, 5 };          // where, how long, half how wide

	int age;
	bool begun;
	Array<RSQAS_Loose> things, close;
	RSQAS_Loose has[2];
	int grains1;                                // the next old one to be used again
	Actor bucket; int portions1;
	Actor frame[FRAMES]; double lie[FRAMES]; bool eases[FRAMES]; int onFrame[2]; double onAt[2], onLie[2];
	Actor coat[COATN]; double sway[COATN], swaying[COATN]; int rustled;
	Actor cube; int cubeT;
	Actor wet[FRESH]; int wetT[FRESH], wetNext; bool stood[RSQAS_BarToy.SLOTS]; Vector3 stoodAt[RSQAS_BarToy.SLOTS];
	TextureID puffPic;
	RSQAS_BarToy bar1; RSQAS_PoolToy pool1; RSQAS_SmokeToy smoke1; RSQAS_BowlToy bowl1; RSQAS_SkiToy ski1; RSQAS_LoungeToy lounge1;

	static TextureID Art(String n) { return TexMan.CheckForTexture(String.Format("graphics/rsqas/clutter/%s.png", n), TexMan.Type_Any); }
	bool There(double x, double y, double z) { return level.IsPointInLevel((x, y, z)); }              // (a map without that room)
	Actor Flat1(String n, Vector3 p, double sc, double a, double al)
	{
		TextureID x = Art(n);
		if (!x.IsValid()) return null;
		let g = Actor.Spawn("RSQAS_ClutFlat", p, NO_REPLACE);
		if (g) { g.picnum = x; g.scale = (sc, sc); g.angle = a; g.alpha = al; all.Push(g); }
		return g;
	}
	RSQAS_Loose Take1(String n, int kind, Vector3 p, double a, double t)
	{
		class<Actor> c = n;
		if (!c) return null;
		let l = new("RSQAS_Loose");
		l.kind = kind; l.home = p; l.yaw0 = a; l.tip0 = t; l.hand = -1;
		l.mo = Put(c, p, a);
		l.Back();
		things.Push(l);
		return l;
	}

	override void Lay()
	{
		for (int i = 0; i < room.toys.Size(); i++)
		{
			let t = room.toys[i];
			if (t is "RSQAS_BarToy") bar1 = RSQAS_BarToy(t); else if (t is "RSQAS_PoolToy") pool1 = RSQAS_PoolToy(t); else if (t is "RSQAS_SmokeToy") smoke1 = RSQAS_SmokeToy(t);
			else if (t is "RSQAS_BowlToy") bowl1 = RSQAS_BowlToy(t); else if (t is "RSQAS_SkiToy") ski1 = RSQAS_SkiToy(t); else if (t is "RSQAS_LoungeToy") lounge1 = RSQAS_LoungeToy(t);
		}
		if (!begun)
		{
			begun = true; portions1 = PORTIONS;
			for (int i = 0; i < FRAMES; i++) lie[i] = frandom[rsqastoy](2.5, 7.5) * (Random[rsqastoy](0, 1) ? 1 : -1);
		}
		puffPic = Art("RQCLPUFF");
		things.Clear(); close.Clear(); has[0] = has[1] = null; onFrame[0] = onFrame[1] = -1; cubeT = 0; grains1 = 0;
		for (int k = 0; k < RSQAS_BarToy.SLOTS; k++) stood[k] = false;
		for (int i = 0; i < COASTERS; i++)
		{
			if (!There(CSX[i], CSY[i], CSZ[i] + 0.5)) continue;
			String n = "RSQAS_ClutCoaster" .. CSK[i];
			let l = Take1(n, RSQAS_Loose.COASTER, (CSX[i], CSY[i], CSZ[i]), CSA[i], i == LEANER ? -65 : 0);
			if (l && i == LEANER) l.leans = true;
		}
		static const String KIND[] = { "RQCLRNG0", "RQCLRNG1", "RQCLRNG2", "RQCLRNG3", "RQCLPAL0", "RQCLPAL1" };
		for (int i = 0; i < RINGN; i++) if (There(RGX[i], RGY[i], RGZ[i] + 0.5)) Flat1(KIND[RGK[i]], (RGX[i], RGY[i], RGZ[i] + 0.08), RINGSIZE, RGA[i], 0.85);
		for (int i = 0; i < FRESH; i++) { wet[i] = Flat1(i % 2 ? "RQCLRNG2" : "RQCLRNG0", (620, 170, 31), RINGSIZE, i * 77, 0); if (wet[i]) wet[i].bInvisible = true; wetT[i] = 0; }
		for (int i = 0; i < CHALKS; i++) if (There(CHX[i], CHY[i], CHZ[i] + 0.5)) Flat1(String.Format("RQCLCHK%d", CHK[i]), (CHX[i], CHY[i], CHZ[i]), CHS[i], CHA[i], i < 3 ? 0.8 : 0.42);
		cube = There(CUBEX, CUBEY, CUBEZ) ? Put("RSQAS_ClutChalk", (CUBEX, CUBEY, CUBEZ), 24) : null;
		for (int i = 0; i < 2; i++) if (There(TPX[i], TPY[i], 1)) Put("RSQAS_ClutTipped", (TPX[i], TPY[i], 0.05), TPA[i]);
		bucket = There(BUX, BUY, BUZ + 1) ? Put("RSQAS_ClutBucket", (BUX, BUY, BUZ), 30) : null;
		Level1();
		for (int i = 0; i < FRAMES; i++)
		{
			frame[i] = null; eases[i] = false;
			Vector2 n = (cos(FRA[i]), sin(FRA[i]));
			if (!There(FRX[i] + n.x * 8, FRY[i] + n.y * 8, FRZ[i]) || There(FRX[i] - n.x * 3, FRY[i] - n.y * 3, FRZ[i])) continue;                 // (air before it, a wall behind it)
			String s = "RSQAS_ClutFrame" .. FRP[i];
			class<Actor> c = s;
			if (c) frame[i] = Put(c, (FRX[i] + n.x * 0.15, FRY[i] + n.y * 0.15, FRZ[i]), FRA[i]);
			if (frame[i]) frame[i].roll = lie[i];
		}
		if (There(RACKX, RACKY, 4))
		{
			Put("RSQAS_ClutRack", (RACKX, RACKY, 0));
			for (int i = -1; i <= 1; i++) Block(RACKX + i * 15, RACKY, 8, 30);
			for (int i = 0; i < 15; i++)
			{
				if (SHK[i] < 0) continue;
				double x = RACKX + (2 - i % 5) * COLUMN + (SHK[i] == 6 ? -1.6 : 0.0), z = (SHZ[i / 5] + 4.8 * tan(SHOELEAN)) / level.pixelstretch, w = SHK[i] == 6 ? 2.75 : 1.86;       // (as he faces it, west is on his right)
				for (int s = 0; s < 2; s++) Take1("RSQAS_ClutShoe" .. (SHK[i] * 2 + s), RSQAS_Loose.SHOE, (x + (s ? -w : w), RACKY + 0.2, z), 270 + frandom[rsqastoy](-3, 3), -SHOELEAN);
			}
		}
		bool rail1 = There(HOOKX + 5, HOOKY, HOOKZ) && !There(HOOKX - 3, HOOKY, HOOKZ);
		if (rail1) Put("RSQAS_ClutHooks", (HOOKX, HOOKY, HOOKZ));
		static const String WEAR[] = { "RSQAS_ClutJacket", "RSQAS_ClutLongCoat", "RSQAS_ClutGreatCoat", "RSQAS_ClutHat" };
		for (int i = 0; i < COATN; i++) { class<Actor> c = WEAR[i]; coat[i] = rail1 && c ? Put(c, (HOOKX, HOOKY + CTY[i], HOOKZ)) : null; sway[i] = swaying[i] = 0; }
	}
	void Level1() { if (bucket) bucket.frame = portions1 > 16 ? 0 : portions1 > 8 ? 1 : portions1 > 0 ? 2 : 3; }

	// ---- WHAT IS UNDER A FALLING THING: its height there. `solid`: it is against the side of something, or on top of what nothing stays on; `off`: away from its middle
	double, bool, Vector2 Under(Vector3 p, RSQAS_Loose l)
	{
		bool solid = false; Vector2 off = (0, 0);
		double z = level.PointInSector(p.xy).floorplane.ZatPoint(p.xy);
		if (p.x > 484 && p.x < 741 && abs(p.y - 170) < 12.6) { if (p.z >= 29) z = max(z, 31.0); else { solid = true; off = (0, p.y < 170 ? -1 : 1); } }                     // the bar
		else if (abs(p.x - RACKX) < 24 && abs(p.y - RACKY) < 5.6 && p.z < 29) { solid = true; off = (0, 1); }
		else if (abs(p.x - 880) < 39.4 && abs(p.y - 152) < 22.8) { double top = abs(p.x - 880) < 34 && abs(p.y - 152) < 17.5 ? 22.2 : 23.5; if (p.z >= top - 2) z = max(z, top); else { solid = true; off = abs(p.x - 880) > 38 ? (p.x < 880 ? -1 : 1, 0) : (0, p.y < 152 ? -1 : 1); } }
		else if (abs(p.x - 978) < 9.5 && p.y > 420 && p.y < 478 && p.z < 19) { solid = true; off = (p.x < 978 ? -1 : 1, 0); }
		else for (int b = 0; b < 3; b++) [z, solid, off] = Seat1(p, z, solid, off, 830 + 80 * b, 72, 180, true);
		if (lounge1) for (int t = 0; t < RSQAS_LoungeToy.THINGS && !solid; t++)
		{
			int k = RSQAS_LoungeToy.KIND[t];
			Vector2 c = (RSQAS_LoungeToy.PX[t], RSQAS_LoungeToy.PY[t]), d = p.xy - c;
			if (abs(d.x) > 40 || abs(d.y) > 40) continue;
			String w = RSQAS_LoungeToy.WHAT[t];
			if (k == RSQAS_LoungeToy.K_COUCH || k == RSQAS_LoungeToy.K_BOOTH) [z, solid, off] = Seat1(p, z, solid, off, c.x, c.y, RSQAS_LoungeToy.TURN[t], k == RSQAS_LoungeToy.K_BOOTH);
			else if (w == "RSQAS_PropSide" || w == "RSQAS_PropWell")
			{
				bool low = w == "RSQAS_PropWell";
				double top = low ? 14.06 : 25.0;
				if (d.Length() < (low ? 14.5 : 9.6)) { if (p.z >= top - 2) z = max(z, top); else if (low) { solid = true; off = d / max(d.Length(), 0.1); } }
			}
			else if (k == RSQAS_LoungeToy.K_GAME && abs(d.x) < 21 && abs(d.y) < 12) { if (p.z >= 22) z = max(z, 24.06); else { solid = true; off = (0, d.y < 0 ? -1 : 1); } }
			else if (w == "RSQAS_PropChair" && d.Length() < 14.5) { if (d.Length() < 9 && p.z > 15) z = max(z, 16.8); else if (p.z < 29) { solid = true; off = d / max(d.Length(), 0.1); } }
			else if (d.Length() < 7.5 && p.z < 12) { solid = true; off = d / max(d.Length(), 0.1); }                                         // a pot, a lamp's foot
		}
		if (l.kind == RSQAS_Loose.COASTER) for (int i = 0; i < things.Size(); i++)                      // one on another
		{
			let o = things[i];
			if (o != l && o.kind == RSQAS_Loose.COASTER && !o.leans && (o.how == RSQAS_Loose.AT_HOME || o.how == RSQAS_Loose.LIES) && p.z >= o.at.z && (o.at.xy - p.xy).Length() < 3.2) z = max(z, o.at.z + 0.28);
		}
		return z, solid, off;
	}
	// a couch or a booth: it is soft on the seat, and its back is a wall. Turned as lounge.zs has it: 0 faces north
	double, bool, Vector2 Seat1(Vector3 p, double z, bool solid, Vector2 off, double x, double y, double turn, bool booth)
	{
		Vector2 d = p.xy - (x, y);
		double u = d.x * cos(turn) + d.y * sin(turn), v = -d.x * sin(turn) + d.y * cos(turn), w = booth ? 22 : 36, back = booth ? -10 : -11.5, front = booth ? 9 : 12.4, top = booth ? 19.0 : 16.0;
		if (solid || abs(u) > w || v < back || v > front || p.z > (booth ? 41 : 31)) return z, solid, off;
		if (v > (booth ? -2.5 : -2) && abs(u) < (booth ? w : 28.0) && p.z >= top - 2) return max(z, top), false, off;
		return z, true, (-sin(turn), cos(turn)) * (v > -6 ? 1 : -1);
	}
	bool Stays(Vector3 p)                       // false: there it would be in the way of a game, or nobody could reach it
	{
		if (p.y > 464 && p.x > 844 && p.x < 1114) return false;
		if (abs(p.x - 880) < 40 && abs(p.y - 152) < 24 && p.z > 10) return false;
		if (abs(p.x - 978) < 12 && p.y > 418) return false;
		if (p.y > 428 && p.x > 1174 && p.x < 1346) return false;
		if (p.z > 28 && p.x > 484 && p.x < 741 && p.y > 183 && p.y < 248) return false;
		return p.y < 186 || p.y > 248 || p.x < 484 || p.x > 764;                                       // behind the bar
	}
	bool Clear1(Vector3 p)
	{
		if (p.x > 452 && p.x < 1136 && p.y < 37.5 && p.y > -400) return false;                         // the arena's glass
		if (p.x > 1558) return false;                                                                 // and the road's
		return level.IsPointInLevel(p);
	}
	void Fly(RSQAS_Loose l)
	{
		bool flat1 = l.kind == RSQAS_Loose.COASTER;
		double fast = l.going.xy.Length();
		l.since++;
		l.going.z -= flat1 && fast > 2.5 ? 0.13 : 0.24;                                                // a coaster sails
		l.going.x *= 0.992; l.going.y *= 0.992;
		Vector3 q = l.at + l.going;
		if (!Clear1((q.x, l.at.y, l.at.z + 0.6))) { l.going.x *= -0.35; q.x = l.at.x; Knock(l, fast); }
		if (!Clear1((q.x, q.y, l.at.z + 0.6))) { l.going.y *= -0.35; q.y = l.at.y; Knock(l, fast); }
		double low; bool solid; Vector2 off;
		[low, solid, off] = Under(q, l);
		if (solid)
		{
			double into = l.going.x * off.x + l.going.y * off.y;
			if (into < 0) { l.going.x -= off.x * into * 1.35; l.going.y -= off.y * into * 1.35; Knock(l, -into); }
			q.x = l.at.x + off.x * 0.7; q.y = l.at.y + off.y * 0.7;
			if (!Clear1((q.x, q.y, l.at.z + 0.6))) { q.x = l.at.x; q.y = l.at.y; }
			low = level.PointInSector(q.xy).floorplane.ZatPoint(q.xy);
		}
		if (l.kind == RSQAS_Loose.GRAIN) low += 0.25;
		l.yaw += l.spin;
		if (q.z > low) { l.tip += l.tumble; if (flat1) { l.tip *= 0.94; l.side *= 0.94; } }
		else
		{
			q.z = low;
			double hit = -l.going.z, keep1 = flat1 ? 0.18 : l.kind == RSQAS_Loose.GRAIN ? 0.36 : 0.22;
			if (hit > 0.9) { l.going.z = hit * keep1; Knock(l, hit); } else l.going.z = 0;
			double rub = flat1 ? 0.93 : l.kind == RSQAS_Loose.GRAIN ? 0.72 : 0.66;
			l.going.x *= rub; l.going.y *= rub; l.spin *= flat1 ? 0.94 : 0.6; l.tumble *= 0.4;
			if (l.kind != RSQAS_Loose.GRAIN) { l.tip *= 0.5; l.side *= 0.5; }
			if (l.going.z == 0 && l.going.xy.Length() < 0.06 && !solid) { l.how = RSQAS_Loose.LIES; l.since = 0; l.going = (0, 0, 0); if (l.kind != RSQAS_Loose.GRAIN) l.tip = l.side = 0; }
		}
		if (l.since > 35 * 12) { l.Back(); return; }
		l.at = q; l.Show();
	}
	void Knock(RSQAS_Loose l, double hard)
	{
		if (!l.mo || hard < 0.4 || l.kind == RSQAS_Loose.GRAIN) return;
		bool c = l.kind == RSQAS_Loose.COASTER;
		l.mo.A_StartSound(c ? "rsqas/clut_card" : "rsqas/clut_shoe", CHAN_BODY, 0, clamp(hard * (c ? 0.16 : 0.2), 0.08, 0.7), ATTN_NORM, c ? frandom[rsqasfx](1.25, 1.45) : frandom[rsqasfx](0.75, 0.9));
	}

	// ---- HANDS
	bool Busy(int i)                            // that hand has something of another toy's
	{
		if (bar1 && bar1.grab[i] >= 0) return true;
		if (smoke1) for (int n = 0; n < RSQAS_SmokeToy.TRAYS; n++) if (smoke1.how[n] == RSQAS_SmokeToy.C_HELD && smoke1.hand[n] == i) return true;
		if (bowl1 && bowl1.held[i] >= 0) return true;
		if (ski1 && ski1.heldA[i] >= 0) return true;
		return pool1 && (pool1.hand == i || pool1.ballHand == i);
	}
	bool GlassOn(Vector3 p, double wide)        // a glass stands there
	{
		if (!bar1) return false;
		for (int k = 0; k < RSQAS_BarToy.SLOTS; k++)
		{
			if (bar1.gst[k] != RSQAS_BarToy.GG_STAND || !bar1.glass[k]) continue;
			Vector3 g = RSQAS_BarToy.ToRoom(bar1.gpos[k]);
			if ((g.xy - p.xy).Length() < wide && abs(g.z - p.z) < 3) return true;
		}
		return false;
	}
	bool Free1(RSQAS_Loose l)
	{
		if (l.how == RSQAS_Loose.IN_HAND || !l.mo) return false;
		if (l.kind != RSQAS_Loose.COASTER || l.how == RSQAS_Loose.FLIES) return true;
		if (!l.leans && GlassOn(l.at, 2.6)) return false;
		for (int i = 0; i < close.Size(); i++) { let o = close[i]; if (o != l && o.kind == RSQAS_Loose.COASTER && o.how != RSQAS_Loose.IN_HAND && o.at.z > l.at.z + 0.1 && o.at.z < l.at.z + 0.5 && (o.at.xy - l.at.xy).Length() < 2.4) return false; }       // the top one of a stack first
		return true;
	}
	void Hands(RSQAS_ToyHands h, int i)
	{
		if (has[i]) { Held(h, i); return; }
		if (!h.good[i] || Busy(i)) return;
		RSQAS_Loose best; double near1 = 99;
		for (int k = 0; k < close.Size(); k++)
		{
			let l = close[k];
			double reach = l.kind == RSQAS_Loose.SHOE ? 4.6 : l.kind == RSQAS_Loose.COASTER ? 3.6 : 2.4, d = h.Off(i, l.at + (0, 0, l.kind == RSQAS_Loose.SHOE ? 1.4 : 0.2));
			if (!h.vr) reach *= 0.7;
			if (d < reach && d < near1 && Free1(l)) { best = l; near1 = d; }
		}
		if (!best && bucket && portions1 > 0 && (h.mo.pos.xy - (BUX, BUY)).Length() < 90)
		{
			double d = h.Off(i, (BUX, BUY, BUZ + (portions1 > 16 ? TALLB : portions1 > 8 ? TALLB - 1.3 : 2.6)));
			if (d < (h.vr ? 5.4 : 3.6))
			{
				h.Want(i);
				if (h.press[i]) Scoop(h, i, d < (h.vr ? 3.2 : 1.8) && portions1 >= 3);
				return;
			}
		}
		if (!best) return;
		h.Want(i);
		if (!h.press[i]) return;
		has[i] = best; best.how = RSQAS_Loose.IN_HAND; best.hand = i; best.since = 0; best.leans = false; best.tumble = 0;
		if (best.kind != RSQAS_Loose.GRAIN) best.mo.A_StartSound(best.kind == RSQAS_Loose.SHOE ? "rsqas/clut_shoe" : "rsqas/clut_card", CHAN_BODY, 0, 0.25, ATTN_NORM, 1.2);
	}
	RSQAS_Loose Grain1(Vector3 p)               // a piece of popcorn: a new one, or the oldest that lies about
	{
		int n = 0; RSQAS_Loose old;
		for (int k = 0; k < things.Size(); k++) if (things[k].kind == RSQAS_Loose.GRAIN) { if (n == grains1 && things[k].how != RSQAS_Loose.IN_HAND) old = things[k]; n++; }
		if (n >= GRAINS && old) grains1 = (grains1 + 1) % GRAINS;
		else old = Take1("RSQAS_ClutKernel", RSQAS_Loose.GRAIN, p, 0, 0);
		if (!old || !old.mo) return null;
		old.at = old.home = p; old.yaw = Random[rsqasfx](0, 359); old.tip = Random[rsqasfx](0, 359); old.side = Random[rsqasfx](0, 359); old.since = 0; old.Show(); old.mo.ClearInterpolation();
		return old;
	}
	void Scoop(RSQAS_ToyHands h, int i, bool many)
	{
		RSQAS_Loose l;
		if (many) l = Take1("RSQAS_ClutHandful", RSQAS_Loose.HANDFUL, h.palm[i], h.ang[i], 0); else l = Grain1(h.palm[i]);
		if (!l) return;
		portions1 = max(0, portions1 - (many ? 3 : 1)); Level1();
		l.how = RSQAS_Loose.IN_HAND; l.hand = i; l.since = 0; has[i] = l;
		bucket.A_StartSound("rsqas/clut_corn", CHAN_AUTO, 0, many ? 0.5 : 0.25, ATTN_NORM, many ? 1.1 : 1.4);
	}
	void Held(RSQAS_ToyHands h, int i)
	{
		let l = has[i]; let mo = h.mo;
		if (!l.mo || !h.good[i]) { has[i] = null; if (l.mo) { if (l.kind == RSQAS_Loose.HANDFUL) Gone(l); else l.Back(); } return; }
		l.since++;
		Vector3 p = h.palm[i], w = h.way[i], put1;
		if (!h.vr) p = (mo.pos.xy, mo.player.viewz - 8) + (cos(h.ang[i]) * 20, sin(h.ang[i]) * 20, 0);
		Vector3 w1 = (w.x, w.y, w.z / level.pixelstretch);
		l.yaw = h.ang[i]; l.tip = h.vr ? h.pit[i] : 0; l.side = h.vr ? h.rol[i] : 0;
		if (l.kind == RSQAS_Loose.COASTER) put1 = p + w1 * 1.7;
		else if (l.kind == RSQAS_Loose.SHOE) put1 = p + w1 * 2.2 - (0, 0, 2.0);
		else if (l.kind == RSQAS_Loose.GRAIN) put1 = p + w1 * 1.0;
		else { put1 = p + (0, 0, 0.9); l.tip = l.side = 0; }
		l.at = put1; l.Show();
		if (h.grip[i]) { h.Want(i); h.Hold(i, l.kind == RSQAS_Loose.HANDFUL ? "palm" : "grip", p, true); return; }
		has[i] = null; l.hand = -1; l.since = 0;
		Vector3 v = h.going[i];
		if (!h.vr) v = l.kind == RSQAS_Loose.COASTER ? w1 * 6.5 + (0, 0, 0.6) : w1 * 1.6;
		if (l.kind == RSQAS_Loose.HANDFUL)
		{
			for (int k = 0; k < 9; k++)
			{
				let g = Grain1(l.at + (frandom[rsqasfx](-1, 1), frandom[rsqasfx](-1, 1), frandom[rsqasfx](-0.4, 0.8)));
				if (!g) continue;
				g.how = RSQAS_Loose.FLIES; g.going = v + mo.vel + (frandom[rsqasfx](-0.35, 0.35), frandom[rsqasfx](-0.35, 0.35), frandom[rsqasfx](-0.1, 0.4)); g.spin = frandom[rsqasfx](-14, 14); g.tumble = frandom[rsqasfx](-20, 20);
			}
			Gone(l);
			return;
		}
		if (l.kind != RSQAS_Loose.GRAIN && v.Length() < 1.2 && (l.at - l.home).Length() < (l.kind == RSQAS_Loose.SHOE ? 6.0 : 2.6)) { l.Back(); Knock(l, 1.5); return; }        // back in its own place
		l.how = RSQAS_Loose.FLIES; l.going = v + mo.vel;
		if (l.kind == RSQAS_Loose.COASTER) l.spin = clamp(v.xy.Length() * 9, 0, 48) * (i ? -1 : 1);
		else { l.spin = frandom[rsqasfx](-4, 4) * min(2.0, v.Length()); l.tumble = clamp(v.Length() * 5, 0, 22); }
	}
	void Gone(RSQAS_Loose l) { if (l.mo) l.mo.Destroy(); int k = things.Find(l); if (k < things.Size()) things.Delete(k); k = close.Find(l); if (k < close.Size()) close.Delete(k); }

	// ---- THE PICTURES. A hand on the frame's edge has it, closed or not, and it turns as the hand goes round its middle
	void Pictures(RSQAS_ToyHands h)
	{
		for (int f = 0; f < FRAMES; f++)
		{
			if (!frame[f] || !eases[f]) continue;
			lie[f] *= 0.8;
			if (abs(lie[f]) < 0.05) { lie[f] = 0; eases[f] = false; }
			frame[f].roll = lie[f];
		}
		for (int i = 0; i < 2; i++)
		{
			int was = onFrame[i]; onFrame[i] = -1;
			if (h.good[i] && !has[i] && !Busy(i)) for (int f = 0; f < FRAMES; f++)
			{
				if (!frame[f] || (h.mo.pos.xy - frame[f].pos.xy).Length() > 95) continue;
				if (!h.vr) { if (h.press[i] && h.Off(i, frame[f].pos) < 9 && lie[f] != 0) { eases[f] = true; Tap(f); } continue; }
				double a = FRA[f]; Vector3 d = h.palm[i] - frame[f].pos;
				double u = -d.x * sin(a) + d.y * cos(a), v = d.z * level.pixelstretch, n = d.x * cos(a) + d.y * sin(a);
				double c = cos(lie[f]), s = sin(lie[f]), x = abs(u * c + v * s), y = abs(v * c - u * s);                 // on the frame as it hangs
				double slack = was == f ? 4.0 : 0.0;
				if (n > (h.grip[i] ? 6.0 : 4.2) + slack || n < -5 || x > HALFW + 3 + slack || y > HALFH + 3 + slack || (x < HALFW - 4 - slack && y < HALFH - 3.5 - slack)) continue;
				h.Want(i);
				double at1 = atan2(v, u);
				if (was != f) { onAt[i] = at1; onLie[i] = lie[f]; Tap(f); }
				onFrame[i] = f; eases[f] = false;
				lie[f] = clamp(onLie[i] + Actor.DeltaAngle(onAt[i], at1), -40.0, 40.0);
				frame[f].roll = lie[f];
				break;
			}
			if (was >= 0 && onFrame[i] != was && onFrame[1 - i] != was && abs(lie[was]) < 2.2) { eases[was] = true; }        // it finds its place on the nail
		}
	}
	void Tap(int f) { if (frame[f]) frame[f].A_StartSound("rsqas/clut_frame", CHAN_BODY, 0, 0.22, ATTN_NORM, frandom[rsqasfx](0.7, 0.85)); }

	// ---- THE COATS
	void Coats(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		bool by1 = (mo.pos.xy - (HOOKX + 5, HOOKY)).Length() < 80;
		for (int i = 0; i < COATN; i++)
		{
			if (!coat[i] || (!by1 && sway[i] == 0 && swaying[i] == 0)) continue;
			double y = HOOKY + CTY[i], push = 0;
			if (by1)
			{
				if (i < 3 && mo.pos.x < HOOKX + 27 && abs(mo.pos.y - y) < CTW[i] + 17) push += clamp(mo.vel.y, -8, 8) * 0.16;                          // he brushes past
				for (int j = 0; j < 2; j++)
				{
					if (!h.good[j]) continue;
					Vector3 p = h.palm[j];
					if (h.vr) { if (p.x < HOOKX + 10 && abs(p.y - y) < CTW[i] + 2 && p.z < HOOKZ + 2 && p.z > HOOKZ - CTL[i] - 2) push += clamp(h.going[j].y, -4, 4) * 0.7 * (HOOKZ + 2 - p.z) / CTL[i]; }
					else if (h.press[j] && h.Off(j, (HOOKX + 4, y, HOOKZ - CTL[i] * 0.4)) < CTW[i]) push += 1.6;
				}
			}
			if (abs(push) > 0.5 && age > rustled) { rustled = age + 22; coat[i].A_StartSound("rsqas/clut_cloth", CHAN_BODY, 0, 0.3, ATTN_NORM, 0.62); }
			swaying[i] = swaying[i] * 0.962 - sway[i] * (i == 3 ? 0.045 : 0.018) + push;
			sway[i] += swaying[i];
			if (abs(sway[i]) > 13) { sway[i] = clamp(sway[i], -13, 13); swaying[i] *= 0.3; }
			if (push == 0 && abs(sway[i]) < 0.03 && abs(swaying[i]) < 0.02) sway[i] = swaying[i] = 0;
			coat[i].roll = sway[i];
		}
	}

	// ---- THE CHALK: pool.zs has them chalk their cues now and then (PH_CHALK: 44 tics, a scrape at 8 and 24). The tip is the cue's own place
	void Chalk()
	{
		if (!cube) return;
		let t = pool1 ? pool1.cue[clamp(pool1.turn, 0, 1)] : null;
		bool on1 = t && pool1.ph == RSQAS_PoolToy.PH_CHALK;
		if (!on1 && cubeT == 0) return;
		cubeT = clamp(cubeT + (on1 ? 1 : -1), 0, 7);
		double u = cubeT / 7.0; u = u * u * (3 - 2 * u);
		Vector3 to = t ? t.pos + (0, 0, 0.55) : (CUBEX, CUBEY, CUBEZ), from = (CUBEX, CUBEY, CUBEZ), p = from + (to - from) * u;
		p.z += 6 * sin(180 * u);
		cube.SetOrigin(p, true); cube.angle = 24 + (on1 && cubeT == 7 ? 30 * sin(age * 40.0) : 0.0); cube.pitch = 180 * u;                    // its hollow side down, on the tip
		if (on1 && (pool1.pt == 8 || pool1.pt == 24) && puffPic.IsValid())
			for (int i = 0; i < 5; i++) cube.A_SpawnParticleEx(0xFFFFFF, puffPic, STYLE_Translucent, 0, Random[rsqasfx](24, 44), 2.2, 0, 0, 0, -0.6, frandom[rsqasfx](-0.10, 0.10), frandom[rsqasfx](-0.10, 0.10), frandom[rsqasfx](-0.05, 0.05), 0, 0, -0.004, 0.42, -1, 0.09, frandom[rsqasfx](0, 360));
	}

	// ---- A FRESH RING where a glass stood on bare wood and has been taken up, slid off or fetched
	void Rings()
	{
		for (int i = 0; i < FRESH; i++) if (wetT[i] > 0 && wet[i] && age % 16 == i) { wetT[i] = max(0, wetT[i] - 16); wet[i].alpha = 0.9 * min(1.0, wetT[i] / 2100.0); wet[i].bInvisible = wetT[i] == 0; }
		if (!bar1 || age % 2) return;
		for (int k = 0; k < RSQAS_BarToy.SLOTS; k++)
		{
			if (bar1.glass[k] && bar1.gst[k] == RSQAS_BarToy.GG_STAND) { stood[k] = true; stoodAt[k] = bar1.gpos[k]; continue; }
			if (!stood[k]) continue;
			stood[k] = false;
			if (bar1.gst[k] == RSQAS_BarToy.GG_GONE || !bar1.glass[k]) continue;
			Vector3 p = RSQAS_BarToy.ToRoom(stoodAt[k]);
			bool dry = false; int use = -1;
			for (int i = 0; i < things.Size() && !dry; i++) if (things[i].kind == RSQAS_Loose.COASTER && things[i].how != RSQAS_Loose.IN_HAND && (things[i].at - p).Length() < 2) dry = true;                // that is what they are for
			if (dry) continue;
			for (int i = 0; i < FRESH; i++) if (wet[i] && wetT[i] > 0 && (wet[i].pos.xy - p.xy).Length() < 1) use = i;                  // the same place again
			if (use < 0) { use = wetNext; wetNext = (wetNext + 1) % FRESH; }
			if (!wet[use]) continue;
			wet[use].SetOrigin(p + (0, 0, 0.10 + 0.01 * use), false); wet[use].alpha = 0.9; wet[use].bInvisible = false; wetT[use] = DRIES;
		}
	}

	override void Step(RSQAS_ToyHands h)
	{
		age++;
		let mo = h.mo;
		if (age % 8 == 1)
		{
			close.Clear();
			for (int k = 0; k < things.Size(); k++)
			{
				let l = things[k];
				if ((l.at.xy - mo.pos.xy).Length() < 100) close.Push(l);
				if (l.how == RSQAS_Loose.LIES && l.kind != RSQAS_Loose.GRAIN && (l.since += 8) > 35 * 5 && !Stays(l.at)) l.Back();
				if (l.leans && l.how == RSQAS_Loose.AT_HOME && bar1 && !GlassOn((675, 164, 31), 1.0)) { l.leans = false; l.how = RSQAS_Loose.FLIES; l.since = 0; l.going = (0, 0, 0); }       // its glass is gone: over it goes
			}
		}
		for (int i = 0; i < 2; i++) Hands(h, i);
		for (int k = things.Size() - 1; k >= 0; k--) if (things[k].how == RSQAS_Loose.FLIES) Fly(things[k]);
		if (mo.pos.x < 440) return;                                                                   // the break room: only its table's coaster is there
		Pictures(h); Coats(h); Rings();
		if (mo.pos.x < 1200 && mo.pos.y < 270) Chalk();
	}
	override void Wipe() { things.Clear(); close.Clear(); has[0] = has[1] = null; Super.Wipe(); }
}
