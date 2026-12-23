// RSQ_ArcadeSystems -- OUT OF ORDER, OR SOMEBODY IS ON IT (owner 2026-12-23 12:06: "maybe sometimes there is a chance a machine is out of order, or in use by another guest").
//
// Drawn once a visit. LUCKY CLAW, air hockey, the table game, the jukebox, the poker machine, one alley of the ski ball, one lane of the bowling: each has one chance in six to
// be broken (dark, a sheet of paper taped on it, it takes no hands), but never more than one of them is; and each of the others one in four to be taken. Then one of the
// evening's people who has no place yet (cast.zs) stands at it and plays. Stand by him a few seconds and he gives it up, and goes.
//
// A toy says nothing of this itself: it has `shut` and `taken` (toys.zs RSQAS_Toy) and reads them in its own Step; one with several alleys or lanes answers Mark() itself.
// The lounge is one toy with two machines in it, so those have names of their own there (gameShut, jukeShut, jukeTaken). The toys are found by their class's name, and a name
// that is not loaded is not in the draw. The bowling has its own two who bowl (bowling.zs). At the hockey table the two who play are already there, and at the table game they are whoever the evening put there.
class RSQAS_OrderSign : RSQAS_CardGlyph { Default { -BRIGHT LightLevel 190; +ROLLSPRITE } }
class RSQAS_OrderFlat : RSQAS_CardGlyph { Default { -WALLSPRITE +FLATSPRITE -BRIGHT LightLevel 190; } }

class RSQAS_OrderToy : RSQAS_Toy
{
	enum EMachine { M_CLAW, M_HOCKEY, M_GAME, M_JUKE, M_POKER, M_SKEE, M_BOWL, MACHINES }
	const ONE_IN = 6; const TAKEN_IN = 4;
	const PATIENCE = 35 * 4; const NEARBY = 58.0;
	bool begun;
	int broken, piece[MACHINES]; bool used[MACHINES]; int who[MACHINES];                          // broken: which one, -1 none
	RSQAS_Toy of1[MACHINES];
	Array<RSQAS_BarFolk> guest; int machine[MACHINES];                                              // machine: which guest is at it, -1 none
	int waits[MACHINES], leaves[MACHINES], playAt[MACHINES];
	double goes[MACHINES];

	static String Name1(int m, int n)            // (the last two are later files of other hands: every name they might have)
	{
		static const String KIND[] = { "RSQAS_CraneToy", "", "RSQAS_HockeyToy", "", "RSQAS_LoungeToy", "", "RSQAS_LoungeToy", "", "RSQAS_PokerToy", "", "RSQAS_SkeeToy", "RSQAS_SkiToy", "RSQAS_BowlToy", "RSQAS_BowlingToy" };
		return KIND[clamp(m, 0, MACHINES - 1) * 2 + n];
	}
	RSQAS_Toy Named(String n)
	{
		if (n == "") return null;
		for (int i = 0; i < room.toys.Size(); i++) if (room.toys[i] && room.toys[i].GetClassName() == n) return room.toys[i];
		return null;
	}
	RSQAS_LoungeToy Lounge() { return RSQAS_LoungeToy(of1[M_GAME]); }
	// ---- WHERE A MACHINE IS: its middle, and the way somebody looks who stands at it; how far from its middle he stands, and how wide it is
	Vector2, double, double, double Where(int m)
	{
		static const double ALLEY[] = { 1200.0, 1240.0, 1280.0, 1320.0 };
		static const double LANE[] = { 884.0, 936.0, 1020.0, 1072.0 };
		let l = Lounge();
		switch (m)
		{
		case M_CLAW: return (-424, 150), 180, 45, 34;
		case M_HOCKEY: return (-380, -125), 180, 0, 60;
		case M_GAME: if (l && l.thing[RSQAS_LoungeToy.T_GAME]) return l.thing[RSQAS_LoungeToy.T_GAME].pos.xy, 90, 0, 24; break;
		case M_JUKE: if (l && l.thing[RSQAS_LoungeToy.T_JUKE]) return l.thing[RSQAS_LoungeToy.T_JUKE].pos.xy, l.thing[RSQAS_LoungeToy.T_JUKE].angle - 90, 29, 20; break;
		case M_POKER: return (471, 138), 90, 30, 20;
		case M_SKEE: return (ALLEY[clamp(piece[m], 0, 3)], 490), 90, 74, 0;
		case M_BOWL: return (LANE[clamp(piece[m], 0, 3)], 500), 90, 34, 0;
		}
		return (0, 0), 0, 0, 0;
	}
	bool Tell(int m)                            // false: its toy will not have it
	{
		let t = of1[m];
		if (!t) return false;
		bool s = broken == m, u = used[m];
		let l = RSQAS_LoungeToy(t);
		if (l) { if (m == M_GAME) l.gameShut = s; else { l.jukeShut = s; l.jukeTaken = u; } return true; }
		return t.Mark(m >= M_SKEE ? piece[m] : -1, s, u);
	}
	void Begin()
	{
		begun = true; broken = -1;
		for (int m = 0; m < MACHINES; m++) { used[m] = false; who[m] = -1; piece[m] = Random[rsqastoy](0, 3); }
		int m0 = Random[rsqastoy](0, MACHINES - 1);
		for (int n = 0; n < MACHINES && broken < 0; n++)
		{
			int m = (m0 + n) % MACHINES;
			if (!of1[m] || Random[rsqastoy](1, ONE_IN) > 1) continue;
			let l = Lounge();
			if (m == M_GAME && l && (l.palSpot[2] >= 0 || l.palSpot[3] >= 0)) continue;                 // (two sit at it: then it goes)
			broken = m;
			if (m < M_SKEE) break;
			for (int k = 0; k < 4 && broken >= 0 && !Tell(m); k++) { if (k == 3) broken = -1; else piece[m] = (piece[m] + 1) % 4; }          // (an alley somebody is on is left alone)
		}
		let c = RSQAS_Cast.Tonight();
		for (int m = 0; m < MACHINES; m++)
		{
			if (!of1[m] || m == broken || m == M_GAME || m == M_BOWL || Random[rsqastoy](1, TAKEN_IN) > 1) continue;
			if (m == M_HOCKEY) { used[m] = true; continue; }
			if (m == M_JUKE && RSQAS_Cast.Count(RSQAS_Cast.JUKE)) continue;                             // (the crowd by it is enough)
			int id = c ? c.Pick(RSQAS_Cast.TABLEGAME, -1) : -1;                                          // (somebody with hands, not too wide)
			if (id < 0) continue;
			c.folk[id].place = RSQAS_Cast.PLACES;                                                        // (nowhere the others look: he is busy)
			who[m] = id; used[m] = true;
		}
	}
	override void Lay()
	{
		for (int m = 0; m < MACHINES; m++) { of1[m] = Named(Name1(m, 0)); if (!of1[m]) of1[m] = Named(Name1(m, 1)); machine[m] = -1; waits[m] = 0; leaves[m] = 0; playAt[m] = 0; }
		if (!begun) Begin();
		guest.Clear();
		for (int m = 0; m < MACHINES; m++)
		{
			Tell(m);
			if (used[m] && who[m] >= 0) Stand(m);
		}
		if (broken >= 0) Paper(broken);
	}
	void Stand(int m)
	{
		Vector2 c; double looks, off1, wide1;
		[c, looks, off1, wide1] = Where(m);
		let p = RSQAS_Cast.Him(who[m]);
		Vector2 at = c - (cos(looks), sin(looks)) * off1;
		RSQAS_BarFolk f;
		if (p && level.IsPointInLevel((at, 8))) f = RSQAS_BarFolk.Person(p, (at, level.PointInSector(at).floorplane.ZatPoint(at)), looks, RSQAS_BarFolk.ODD_NONE);
		if (!f) { Free1(m); return; }
		machine[m] = guest.Size(); guest.Push(f);
		playAt[m] = level.maptime + Random[rsqastoy](30, 90);
	}
	void Free1(int m)                           // it is anybody's again
	{
		used[m] = false; Tell(m);
		let p = who[m] >= 0 ? RSQAS_Cast.Him(who[m]) : null;
		if (p && p.place == RSQAS_Cast.PLACES) p.place = -1;
		who[m] = -1;
	}
	// ---- THE SHEET OF PAPER
	void Paper(int m)
	{
		Vector2 c; double looks, off1, wide1;
		[c, looks, off1, wide1] = Where(m);
		if (c == (0, 0)) return;
		Vector2 d = (cos(looks), sin(looks));
		bool flat1 = m == M_HOCKEY || m == M_GAME || m == M_BOWL;
		// how far before the machine's middle it is stuck, how high, how wide it is
		double front = m == M_CLAW ? 19.9 : m == M_JUKE ? 11.3 : m == M_POKER ? 7.0 : m == M_SKEE ? -32.6 : 0.0;
		double z = m == M_CLAW ? 45.0 : m == M_HOCKEY ? 22.95 : m == M_GAME ? 24.35 : m == M_JUKE ? 32.0 : m == M_POKER ? 31.5 : m == M_SKEE ? 58.0 : 2.2;
		double w = m == M_HOCKEY ? 26.0 : m == M_BOWL ? 26.0 : m == M_GAME ? 13.0 : m == M_POKER ? 12.0 : m == M_JUKE ? 13.0 : 17.0;
		Vector2 at = c - d * front;
		if (!level.IsPointInLevel((at, z))) return;
		let g = Actor.Spawn(flat1 ? "RSQAS_OrderFlat" : "RSQAS_OrderSign", (at, z), NO_REPLACE);
		if (!g) return;
		g.picnum = TexMan.CheckForTexture("graphics/rsqas/dress/RQDROOO.png", TexMan.Type_Any);
		g.scale = (w / 512, w / 512 / (flat1 ? 1.0 : level.pixelstretch));
		g.angle = flat1 ? looks + 6 : looks + 180;                                                    // (a flat picture's top points where its actor looks)
		if (!flat1) g.roll = 3;
		all.Push(g);
	}
	// everything of it goes dark: it is drawn full bright else. (Its toy may put new pieces out: looked at again now and then)
	void Dark1(int m)
	{
		Vector2 c; double looks, off1, wide1;
		[c, looks, off1, wide1] = Where(m);
		if (!of1[m] || wide1 <= 0) return;                                                             // (one alley of four: its own toy does that)
		for (int i = 0; i < of1[m].all.Size(); i++)
		{
			let a = of1[m].all[i];
			if (!a || !a.bBright || (a.pos.xy - c).Length() > wide1) continue;
			a.bBright = false; a.LightLevel = m == M_POKER ? 120 : 64;
		}
	}
	override void Step(RSQAS_ToyHands h)
	{
		let mo = h.mo;
		if (broken >= 0 && level.maptime % 16 == 3) Dark1(broken);
		for (int m = 0; m < MACHINES; m++)
		{
			int g = machine[m];
			if (m == M_HOCKEY && used[m])           // the two at the table: they have seen him waiting
			{
				waits[m] = (mo.pos.xy - (-380, -125)).Length() < 84 ? waits[m] + 1 : max(0, waits[m] - 2);
				if (waits[m] > PATIENCE) Free1(m);
				continue;
			}
			if (g < 0 || !guest[g]) continue;
			let f = guest[g];
			if (!f.pup || !f.pup.mo) { machine[m] = -1; Free1(m); continue; }
			if (leaves[m] > 0) { Walks(m, f, mo); continue; }
			Vector2 c; double looks, off1, wide1;
			[c, looks, off1, wide1] = Where(m);
			double d = (mo.pos.xy - f.at.xy).Length();
			waits[m] = d < NEARBY ? waits[m] + 1 : max(0, waits[m] - 2);
			f.want = looks;
			if (waits[m] > PATIENCE / 2) f.Face(mo.pos.xy);                                            // who is that behind him
			else if (level.maptime > playAt[m])
			{
				playAt[m] = level.maptime + Random[rsqastoy](25, 110);
				f.Act(Random[rsqastoy](0, 3) ? 2 : 3, 12);
				if (m == M_JUKE && Random[rsqastoy](0, 2) == 0) f.pup.mo.A_StartSound("rsqas/juke_key", CHAN_AUTO, 0, 0.4);
			}
			if (f.Struck(h) || waits[m] > PATIENCE)
			{
				leaves[m] = 1; f.Act(2, 18); f.Voice(false, 0.35);
				goes[m] = looks + 180 + (Random[rsqastoy](0, 1) ? 65 : -65);                             // off to one side
				for (int k = 0; k < 6 && !level.IsPointInLevel((f.at.xy + (cos(goes[m]), sin(goes[m])) * 75, f.at.z + 8)); k++) goes[m] += 60;
				Free1(m);
				continue;
			}
			f.Fidget(mo, false); f.Step(mo, false);
		}
	}
	void Walks(int m, RSQAS_BarFolk f, PlayerPawn mo)
	{
		int t = ++leaves[m];
		f.turn = 14;
		if (t < 20) { f.Step(mo, false); return; }
		double a = goes[m];
		Vector2 q = f.at.xy + (cos(a), sin(a)) * 1.2;
		if (level.IsPointInLevel((q, f.at.z + 8))) f.at = (q, f.at.z);
		f.want = a;
		f.Step(mo, true);
		if (t > 45 && f.pup.mo) f.pup.mo.A_SetRenderStyle(clamp(1 - (t - 45) / 25.0, 0.0, 1.0), STYLE_Translucent);
		if (t > 70) { f.Wipe(); guest[machine[m]] = null; machine[m] = -1; leaves[m] = 0; }
	}
	override void Wipe() { for (int i = 0; i < guest.Size(); i++) if (guest[i]) guest[i].Wipe(); guest.Clear(); Super.Wipe(); }
}
