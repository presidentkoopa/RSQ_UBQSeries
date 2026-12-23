// RSQ_ArcadeSystems -- THE LOUNGE'S WINDOW (owner 2026-12-23 12:52: "maybe we can have a window looking out over a neon highway (don't use that craoppy synthwave sun i've
// seen it a million ties) with a window and light spilling in at different iems of the day during the players run"; 13:09: "i said use my voxel cars from my Highway 95
// repo, check credits"). The walls, the glass, the deck and the haze's sectors: tools/arcade/room_lounge.py. The models and pictures: tools/arcade/highway.py.
//
//   THE HOUR is the run's: before map 1 dawn, 2 morning, 3 afternoon, 4 dusk, 5 night. It is set as the room is laid, so it changes only between maps. It is: the sky (a
//   bowl of color hung round the window), the haze that swallows the road's two ends, the light out there, the road's lamps, how many are on the road, and what falls in:
//   the window's three lights on the floor, longer or shorter, and one lamp's light behind them that lies on the couches.
//   HIS CARS are NerdKoopa's voxels (credits/vvpck1.0.txt), at the size of cars. MOST of them, used over and over: one that has driven off into the haze is put back at
//   the other end as another. Each has a speed it would like, keeps behind whoever is before it, and goes round him when the next lane is clear; so none drives through
//   another. The near side goes south, the far side north.
//   NOTHING OF IT RUNS unless he is in the lounge or stands where the window can be seen from (Sees): then the road stands still, and goes on where it was.
// The hanging lamps of all the rooms are here too. Nothing here is in a savegame. No sound, no words.
class RSQAS_RoadThing : RSQAS_Prop {}
class RSQAS_RoadSky : RSQAS_RoadThing { States { Spawn: BAL1 A -1; Stop; } }                     // a frame an hour
class RSQAS_RoadMast : RSQAS_RoadThing { Default { -BRIGHT } }                                   // frame B: its light out
class RSQAS_RoadPool : RSQAS_RoadThing { Default { RenderStyle "Add"; Alpha 0.8; } }            // a lamp's light on the road
class RSQAS_RoadBeam : RSQAS_RoadThing { Default { RenderStyle "Add"; Alpha 0.6; } }             // and a car's
class RSQAS_WindowPane : RSQAS_Prop { Default { RenderStyle "Add"; Alpha 0.5; } }                // the window's light on the floor, a frame an hour
class RSQAS_Pendant : RSQAS_Prop {}
class RSQAS_RoadGlow : RSQAS_CardGlyph { Default { -WALLSPRITE +FORCEXYBILLBOARD RenderStyle "Add"; } }
class RSQAS_RoadCar : RSQAS_RoadThing
{
	Default { -BRIGHT }
	States
	{
	Spawn:
		BAL1 A -1;
		Stop;
	More:                                       // (thirty of them: MODELDEF.road goes on in this name's frames)
		BAL2 ABCD -1;
		Stop;
	}
}
class RSQAS_Daylight : SpotLight { Default { +DYNAMICLIGHT.ATTENUATE +DYNAMICLIGHT.NOSHADOWMAP +NOSAVEGAME DynamicLight.SpotInnerAngle 24; DynamicLight.SpotOuterAngle 42; } }
class RSQAS_Sweep : PointLight { Default { +DYNAMICLIGHT.ATTENUATE +DYNAMICLIGHT.NOSHADOWMAP +NOSAVEGAME } }

class RSQAS_WindowToy : RSQAS_Toy
{
	// ---- room_lounge.py's and highway.py's own numbers
	const OUTTAG = 20; const NEARTAG = 21; const RAILTAG = 23;
	const GLASSX = 1560.0; const WY0 = 140.0; const WY1 = 360.0; const MIDY = 250.0;
	const ROADZ = -74.0; const DECKX = 1644.0; const MIDDLE = 408.0; const RAILUP = 16.0;
	const ROADA = -3150.0; const LENGTH0 = 6800.0;                      // where it begins and how long it is: its ends are in the haze
	const LANES = 6; const HOURS = 5; const MOST = 24; const KINDS = 13;
	const MASTS = 13; const MASTGAP = 500.0; const LAMPUP = 247.0; const LAMPOUT = 159.0;
	const HANGING = 14;
	static double LaneX(int l) { return DECKX + (l < 3 ? 88 + 120 * l : 488 + 120 * (l - 3)); }        // 0 the nearest
	// ---- THE FIVE HOURS: haze (its color and how thick), the light out there and its tint, lamps, cars; what falls in: its color, how high it stands and where it slants
	// (highway.py SUN: the same), how strong on the floor
	static int Haze(int h) { static const int T[] = { 0xEE9E82, 0xD4E0E8, 0xECD6B0, 0xE85C42, 0x22183A }; return T[h]; }
	static int Thick(int h) { static const int T[] = { 54, 42, 42, 54, 62 }; return T[h]; }
	static int Bright(int h) { static const int T[] = { 150, 230, 240, 130, 112 }; return T[h]; }
	static int Tint(int h) { static const int T[] = { 0xFFD2C4, 0xFFFFFF, 0xFFF2DC, 0xFFB49C, 0xA8A4FF }; return T[h]; }
	static bool Lit(int h) { return h == 0 || h >= 3; }
	static int Busy(int h) { static const int T[] = { 12, 24, 16, 24, 7 }; return T[h]; }
	static int Falls(int h) { static const int T[] = { 0xE88A60, 0xD8D2C0, 0xF0C890, 0xF05030, 0x40308C }; return T[h]; }
	static double High(int h) { static const double T[] = { 22, 40, 50, 19, 40 }; return T[h]; }
	static double Slant(int h) { static const double T[] = { 24, 12, -14, -26, 0 }; return T[h]; }
	static double Strong(int h) { static const double T[] = { 0.36, 0.42, 0.40, 0.36, 0.26 }; return T[h]; }
	// ---- THE CARS, by kind (highway.py prints these): sedan, modern sedan, sports car, wagon, SUV, pickup, van, police, police, limousine, motorbike, semi, fire truck
	static int First(int k) { static const int T[] = { 0, 4, 8, 11, 13, 16, 19, 22, 23, 24, 25, 27, 29 }; return T[k]; }
	static int Skins(int k) { static const int T[] = { 4, 4, 3, 2, 3, 3, 3, 1, 1, 1, 2, 2, 1 }; return T[k]; }
	static double LongOf(int k) { static const double T[] = { 162, 124, 132, 162, 161, 159, 151, 124, 162, 220, 72, 183, 264 }; return T[k]; }
	static double WideOf(int k) { static const double T[] = { 81, 72, 78, 81, 78, 76, 83, 72, 81, 78, 29, 116, 116 }; return T[k]; }
	static double LampsAt(int k) { static const double T[] = { 13, 14, 11, 13, 16, 15, 15, 14, 13, 12, 14, 20, 18 }; return T[k]; }        // its lamps' height over the road
	static int Often(int k) { static const int T[] = { 9, 10, 5, 6, 7, 7, 7, 2, 2, 1, 3, 5, 1 }; return T[k]; }
	// ---- THE LAMPS THAT HANG (room_lounge.py PENDANTS lights those of the lounge and the bowling room): the break room's, the bar's, the lounge's, the bowling room's
	static double LampX(int i) { static const double T[] = { -380, 330, 330, -330, 556, 620, 684, 1196, 1448, 1260, 1370, 738, 863, 1004 }; return T[i]; }
	static double LampY(int i) { static const double T[] = { -125, -212, 95, 80, 170, 170, 170, 92, 250, 372, 98, 400, 330, 404 }; return T[i]; }
	static double LampZ(int i) { static const double T[] = { 112, 118, 140, 140, 122, 122, 122, 104, 122, 128, 112, 112, 122, 128 }; return T[i]; }

	int hour, age;
	Actor car[MOST], head[MOST], tail[MOST], beam[MOST];
	bool used[MOST];
	int kindOf[MOST], lane[MOST], calm[MOST];           // calm: how long until he may change lanes again
	double at[MOST], v[MOST], want[MOST], across[MOST]; // how far along his own way, how fast, how fast he would like, and where across the road
	Actor glare; int glareOf; double glareY, glareI;    // the light a car throws in as it goes by

	int Now() { let h = room ? room.roomH : null; let r = h ? h.run : null; return r && r.valid ? clamp(r.row, 0, HOURS - 1) : 3; }

	override void Lay()
	{
		for (int i = 0; i < HANGING; i++) Put("RSQAS_Pendant", (LampX(i), LampY(i), LampZ(i)));
		Set(Now());
	}
	override void Wipe() { Super.Wipe(); glare = null; }
	// it is this hour from now on. (Everything outside is put up again: only ever as the room is laid)
	void Set(int h)
	{
		hour = h;
		for (int pass = 0; pass < 3; pass++)
		{
			let it = level.CreateSectorTagIterator(pass == 0 ? OUTTAG : pass == 1 ? RAILTAG : NEARTAG);
			for (int n = it.Next(); n >= 0; n = it.Next())
			{
				let s = level.Sectors[n];
				color tn = Tint(h), hz = Haze(h);
				if (pass != 1) { s.SetLightLevel(Bright(h)); s.SetColor(tn); }                       // (the tubes along the rails are lit always)
				if (pass < 2) { s.SetFade(hz); s.SetFogDensity(Thick(h)); }
			}
		}
		let sky = Put("RSQAS_RoadSky", (GLASSX + 18, MIDY, 0));
		if (sky) sky.frame = h;
		for (int i = 0; i < MASTS; i++)
		{
			double y = MIDY + (i - MASTS / 2) * MASTGAP - 90;
			let m = Put("RSQAS_RoadMast", (DECKX + MIDDLE, y, ROADZ + RAILUP));
			if (m) m.frame = Lit(h) ? 0 : 1;
			if (!Lit(h)) continue;
			Put("RSQAS_RoadPool", (DECKX + MIDDLE, y, ROADZ + 0.5));
			for (int s = -1; s <= 1; s += 2) Glow("graphics/rsqas/road/RQRDLAMP.png", (DECKX + MIDDLE + s * LAMPOUT, y, ROADZ + RAILUP + LAMPUP - 14), 0.55);
		}
		Beyond();
		// what falls in
		let p = Put("RSQAS_WindowPane", (1448, 250, 0));
		if (p) { p.frame = h; p.alpha = Strong(h); }
		double back = 150;
		let d = Put("RSQAS_Daylight", (GLASSX + 5 + back * cos(Slant(h)), MIDY - back * sin(Slant(h)), 69 + back * tan(High(h)) / 1.2), 180 - Slant(h));
		if (d)
		{
			int c = Falls(h);
			d.pitch = High(h);
			d.args[0] = (c >> 16) & 255; d.args[1] = (c >> 8) & 255; d.args[2] = c & 255; d.args[3] = 640;
		}
		if (Lit(h)) glare = Put("RSQAS_Sweep", (GLASSX - 14, MIDY, 88));
		glareOf = -1; glareI = 0; glareY = MIDY;
		// the road, as busy as it is at that hour
		for (int i = 0; i < MOST; i++)
		{
			used[i] = false;
			car[i] = i < Busy(h) ? Put("RSQAS_RoadCar", (LaneX(0), ROADA, ROADZ)) : null;
			head[i] = tail[i] = beam[i] = null;
			if (!car[i]) continue;
			car[i].bInvisible = true;
			if (Lit(h))
			{
				head[i] = Glow("graphics/rsqas/road/RQRDHEAD.png", car[i].pos, 0.62);
				tail[i] = Glow("graphics/rsqas/road/RQRDTAIL.png", car[i].pos, 0.44);
				beam[i] = Put("RSQAS_RoadBeam", car[i].pos);
				Show(i, false);
			}
			for (int n = 0; n < 12 && !used[i]; n++) Enter(i, frandom[rsqasroad](0, LENGTH0 - 400));
		}
		for (int i = 0; i < MOST; i++) if (used[i]) Place(i, null, false);
	}
	Actor Glow(String tex, Vector3 p, double sc)
	{
		let g = Put("RSQAS_RoadGlow", p);
		if (g) { g.picnum = TexMan.CheckForTexture(tex, TexMan.Type_Any); g.scale = (sc, sc); }
		return g;
	}

	// >>> HIS TO DESIGN: WHAT STANDS ROUND THE ROAD (owner 2026-12-23 13:00: "doin't leave me out of the design"). Nothing does until he has picked it. What is a model or
	// moves is Put() here, for the hour `hour`; what is built goes in tools/arcade/room_lounge.py beyond()
	void Beyond() {}

	// ---- CAN HE SEE IT? In the lounge, always. Else through the ways between the rooms: from the break room through the bar's mouth and the bar
	static bool Sees(Vector2 p)
	{
		if (p.x >= 1130) return p.y < 440 && p.y > 30;
		if (p.y > 262 || p.y < -260) return false;
		double lo = -9999, hi = 9999;                   // the heights at the glass that a straight line from him reaches
		if (p.x < 446) Through(p, 450, 40, 150, lo, hi);
		Through(p, 1136, 36, 248, lo, hi);
		return hi > WY0 && lo < WY1 && lo < hi;
	}
	static void Through(Vector2 p, double x, double y0, double y1, out double lo, out double hi)
	{
		double k = (GLASSX - p.x) / max(1.0, x - p.x);
		lo = max(lo, p.y + (y0 - p.y) * k); hi = min(hi, p.y + (y1 - p.y) * k);
	}

	override void Step(RSQAS_ToyHands h)
	{
		if (!h.mo || !Sees(h.mo.pos.xy)) return;
		age++;
		int here = 0;
		for (int i = 0; i < MOST; i++) if (used[i]) here++;
		if (here < Busy(hour) && age % 9 == 0) for (int i = 0; i < MOST; i++) if (car[i] && !used[i]) { Enter(i, 0); break; }
		for (int i = 0; i < MOST; i++) if (used[i]) Drive(i);
		for (int i = 0; i < MOST; i++) if (used[i]) Place(i, h.mo, true);
		SweepBy();
	}
	bool Same(int i, int j) { return (lane[i] < 3) == (lane[j] < 3); }
	double Between(int i, int j) { return (LongOf(kindOf[i]) + LongOf(kindOf[j])) * 0.5; }      // two middles are at least so far apart
	// is lane l free for car i, that far before and behind it?
	bool Clear(int i, int l, double front, double rear)
	{
		for (int j = 0; j < MOST; j++)
		{
			if (j == i || !used[j] || (lane[j] < 3) != (l < 3)) continue;
			if (lane[j] != l && abs(across[j] - LaneX(l)) > (WideOf(kindOf[i]) + WideOf(kindOf[j])) * 0.5 + 6) continue;
			double d = at[j] - at[i], r = Between(i, j);
			if (d >= 0 ? d < r + front : -d < r + rear + max(0.0, v[j] - v[i]) * 40) return false;
		}
		return true;
	}
	void Enter(int i, double where)
	{
		int sum = 0;
		for (int k = 0; k < KINDS; k++) sum += Often(k);
		int roll = Random[rsqasroad](0, sum - 1), k = 0;
		while (k < KINDS - 1 && roll >= Often(k)) { roll -= Often(k); k++; }
		bool heavy = k >= 11;
		int l = Random[rsqasroad](0, 5);
		int inner = l < 3 ? l : 5 - l;                   // 0 the lane at the rail, 2 the one at the middle: the two ways are laid the same
		if (heavy && inner == 2) { l = l < 3 ? 0 : 5; inner = 0; }
		kindOf[i] = k; at[i] = where; v[i] = 0;
		if (!Clear(i, l, 150, 90)) return;
		lane[i] = l; across[i] = LaneX(l); calm[i] = Random[rsqasroad](60, 400);
		want[i] = (13.0 + 2.6 * inner + frandom[rsqasroad](-1.6, 2.4) - (heavy ? 2.2 : 0)) * (Busy(hour) >= MOST ? 0.78 : 1.0);
		v[i] = want[i];
		int skin = First(k) + Random[rsqasroad](0, Skins(k) - 1);
		car[i].sprite = Actor.GetSpriteIndex(skin < 26 ? 'BAL1' : 'BAL2'); car[i].frame = skin < 26 ? skin : skin - 26;
		used[i] = true;
		Show(i, true);
	}
	void Show(int i, bool yes)
	{
		if (car[i]) car[i].bInvisible = !yes;
		if (head[i]) head[i].bInvisible = !yes;
		if (tail[i]) tail[i].bInvisible = !yes;
		if (beam[i]) beam[i].bInvisible = !yes;
	}
	// where a car is, what it is (0 none, 1 a car, 2 a truck) and which way it goes along y: for whoever watches them (pets.zs)
	Vector3, int, int Seen(int i) { if (i < 0 || i >= MOST || !used[i] || !car[i]) return (0, 0, 0), 0, 1; return car[i].pos, kindOf[i] >= 11 ? 2 : 1, lane[i] < 3 ? -1 : 1; }
	void Drive(int i)
	{
		// who is before him: in his lane, or still partly in it
		int who = -1; double gap = 99999;
		for (int j = 0; j < MOST; j++)
		{
			if (j == i || !used[j] || !Same(i, j)) continue;
			double d = at[j] - at[i];
			if (d < 0 || (d == 0 && j < i)) continue;
			if (lane[j] != lane[i] && abs(across[j] - across[i]) > (WideOf(kindOf[i]) + WideOf(kindOf[j])) * 0.5 + 6) continue;
			d -= Between(i, j);
			if (d < gap) { gap = d; who = j; }
		}
		double goal = want[i];
		if (who >= 0) goal = min(goal, max(0.0, v[who] + (gap - 90) * 0.035));
		v[i] = max(0.0, v[i] + clamp(goal - v[i], -0.55, 0.10));
		double go = who >= 0 ? min(v[i], max(0.0, gap - 14)) : v[i];             // (whatever else: never into him)
		if (go < v[i]) v[i] = go;
		at[i] += go;
		if (at[i] > LENGTH0) { used[i] = false; Show(i, false); return; }
		// across: over to the next lane, as wide a turn as his speed gives
		double x = LaneX(lane[i]);
		across[i] += clamp((x - across[i]) * 0.045, -0.09 * v[i], 0.09 * v[i]);
		if (abs(x - across[i]) > 1.5) return;
		across[i] = x;
		if (--calm[i] > 0) return;
		bool stuck = who >= 0 && gap < 260 && v[i] < want[i] - 0.6;
		calm[i] = stuck ? 24 : Random[rsqasroad](90, 420);
		if (!stuck && Random[rsqasroad](0, 3)) return;
		int to = lane[i] + (Random[rsqasroad](0, 1) ? 1 : -1);
		if (to < 0 || to >= LANES || (to < 3) != (lane[i] < 3)) to = 2 * lane[i] - to;
		if (to < 0 || to >= LANES || (to < 3) != (lane[i] < 3) || !Clear(i, to, 140, 120)) return;
		lane[i] = to; calm[i] = Random[rsqasroad](200, 600);
	}
	void Place(int i, Actor mo, bool glide)
	{
		if (!car[i] || !used[i]) return;
		int way = lane[i] < 3 ? -1 : 1;                 // south, north
		double y = way < 0 ? ROADA + LENGTH0 - at[i] : ROADA + at[i], x = across[i], turn = clamp((LaneX(lane[i]) - x) * 0.05, -4.0, 4.0);
		Vector3 p = (x, y, ROADZ);
		if (glide && at[i] < v[i] + 1) glide = false;   // (he has just come in at the other end)
		car[i].SetOrigin(p, glide);
		car[i].angle = way * 90 - way * turn;
		if (!head[i]) return;
		double half = LongOf(kindOf[i]) * 0.5, up = LampsAt(kindOf[i]);
		Vector3 a = p + (0, way * (half + 2), up), b = p - (0, way * (half + 2), -up);
		head[i].SetOrigin(a - (0, 0, 20), glide); tail[i].SetOrigin(b - (0, 0, 14), glide);       // (a picture stands on its foot)
		beam[i].SetOrigin(p + (0, way * half, 0.8), glide); beam[i].angle = car[i].angle;
		if (!mo) return;
		// a lamp is seen from before it, not from behind
		Vector2 e = mo.pos.xy - (x, y);
		double c = way * e.y / max(1.0, e.Length());
		head[i].alpha = clamp(0.25 + c * 1.3, 0.0, 1.0); tail[i].alpha = clamp(0.25 - c * 1.3, 0.0, 0.9);
	}
	// one of the near side goes by: its lamps' light comes along the wall with it, and fades. It keeps to one car until that one is past
	void SweepBy()
	{
		if (!glare) return;
		if (glareOf >= 0 && (!used[glareOf] || lane[glareOf] > 2 || Ahead(glareOf) < -260)) glareOf = -1;
		if (glareOf < 0 && glareI < 0.02)
			for (int i = 0; i < MOST && glareOf < 0; i++) if (used[i] && lane[i] < 3 && Ahead(i) > 200 && Ahead(i) < 330) glareOf = i;
		double to = 0;
		if (glareOf >= 0) { double d = Ahead(glareOf); to = clamp(1.0 - abs(d) / 260, 0.0, 1.0); glareY = clamp(MIDY + d, WY0, WY1); }
		glareI += clamp(to - glareI, -0.06, 0.06);
		glare.SetOrigin((GLASSX - 14, glareY, 88), true);
		glare.args[0] = int(150 * glareI); glare.args[1] = int(136 * glareI); glare.args[2] = int(110 * glareI); glare.args[3] = 150;
	}
	double Ahead(int i) { return ROADA + LENGTH0 - at[i] - 140 - MIDY; }       // how far north of the window's middle its light is
}
