// RSQ_ArcadeSystems -- AIR HOCKEY, the whole game (owner 2026-12-23 01:07: "crane game, and air hockey go on the same side as the bestiary, make sure the table is
// scaled appropriate that we can have two non hostile monsters playing a game (did you code a simple air hockey routine, or a complex one? we have an avatar so i
// expect to grab and use the 'paddle' or whatever, and source some low hum air hockeyt sounds"). The first one was simple; this one is not.
//
// TWO MONSTERS PLAY EACH OTHER until he takes a paddle: a hand at a knob, and grip. The monster at that end steps aside and watches, and he plays that end, either
// one, with a fresh score. The paddle is under his palm, and what goes into the puck is what his hand was doing. Let go and it lies there; five seconds, or a walk
// away, and the monster steps back in. First to seven. The chaingunner is the house's own man, always at the north end; at the south end a new one comes up
// after every match. Beat a monster and there is a box of bullets on the floor, once a visit. Without a headset: use on a paddle takes it and use again leaves it,
// and it goes where he looks.
//
// THE TABLE is the forged one (tools/arcade/forge/airhockey.py), and its numbers are here. x is east, y north, 0 the middle of it. End 0 is the south, red; 1 the
// north, green. The puck goes in small steps, each one swept against both mallets as moving circles, so a fast hand never goes through it; the rails, the round
// corners and the goals' posts throw it back; the air never lets it lie.
//
// THE MONSTERS PLAY BY WHAT THEY SAW a few tics ago (Seen) and work out the rest: the path ahead folded at the rails (Ahead). They cover where it will cross
// their line, run back when beaten, stop a slow one, wind up behind it, and shoot at the open side, off a rail (the goal mirrored in it), or a quick jab. How fast
// a hand, how late an eye, how true an aim, how much temper: Skill(). Losing sharpens them a little; the last point shakes them.
//
// WHO THEY ARE is the cast's (cast.zs, owner 01:52: "we will need a way to randomize ... the pool players, the air hockey players"): two of the evening's people, each
// with a hand and a temper of his own (Nature), the chaingunner among them when he is in. The one who lost makes room for the next, and the cast is told who beat him
// and whom he beat. Without the cast it is as it says above.
//
// The digits on the scorer are all there is to read. Nothing here is in a savegame.

// a pulse in one hand: the series' route (RSQ ShieldSaw's SSQ_Buzzer: a wave quake at his own feet, given again each tic; X the left controller, Y the right)
class RSQAS_HockeyBuzz : Actor
{
	Actor feels;
	bool left;
	double amp;
	int total, tleft;
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +DONTSPLASH +NOSAVEGAME }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		if (tleft <= 0) return;
		double a = amp * tleft / double(max(1, total)) / 3.2;
		tleft--;
		A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}
	States { Spawn: TNT1 A -1; Stop; }
}

class RSQAS_HockeyToy : RSQAS_Toy
{
	const HKX = -380.0; const HKY = -125.0; const HKZ = 22.7;
	const HALFX = 22.0; const HALFY = 41.6; const MOUTH = 8.0;
	const RPUCK = 2.5; const RMAL = 3.2; const BOTH = 5.7;          // (BOTH: a puck and a mallet touching)
	const LIMX = 19.5; const LIMY = 39.1;                           // where the puck's middle can be
	const CORNX = 18.8; const CORNY = 38.4; const CORNR = 0.7;      // the corners are round, 3.2: for the puck's middle, 0.7 about this
	const MALX = 18.8; const MALY = 38.4;                           // and a mallet's
	const FASTEST = 6.0;        // units a tic: 6 metres a second, the table's length in under half of one
	const GLIDE = 0.9965; const RAILGIVE = 0.92;
	const TOWIN = 7; const LEFTFOR = 175; const PAST = 20;
	const KNOB = 3.0;           // the knob's middle over the ice
	const ENDY = 54.0; const ASIDEX = -45.0; const ASIDEY = 50.0;   // where a player stands, and where he waits: on the wall's side, out of the way
	const SURFACE = 24.5;       // the rails' top: their waist
	const LEANS = 1.0;          // -1 leans them the other way
	const KINDS = 8;

	enum ELive { INPLAY, DROPS, UNDER, COMESOUT, MATCHOVER }     // (UNDER: in the machine, on its way back)
	enum EMode { GUARD, TRAP, WINDUP, SHOOT, RECOVER }
	enum EShot { STRAIGHT, BANK, JAB }
	enum ESkill { SK_HAND, SK_EYE, SK_AIM, SK_TEMPER, SK_BANK, SK_TALL }

	Actor table, puck, mal[2];
	RSQAS_HockeyBuzz buzz;
	RSQAS_Page south, north;

	// the puck and the mallets
	Vector2 at, vel;                        // the puck: units, and units a tic
	Vector2 m[2], was[2], mv[2], moved;     // a mallet: where it is, where it was, how fast it hits; his last tic's move
	Vector2 arm[2], dm[2];                  // (inside one small step)
	bool off[2], soft[2], struck[2];
	Vector2 seenAt[PAST], seenVel[PAST]; int head;
	int live, clock, loser, lastHit, hitCool[2], railCool;
	int score[2];
	bool paid;                              // once a visit: not in Lay
	double humVol, slideVol;

	// the players
	RSQAS_Puppet pup[2];
	int who[2], look[2], regular, mood[2], stance[2], swap, swapAt, lostIt;
	int folk[2]; double nat[10];            // which of the cast's people, -1 none; and how he differs from his kind, five numbers each
	double asides[2], faded, leaning[2];
	State drawnState[2]; int drawnRot[2]; TextureID drawnPic[2];
	int mode[2], held[2], shot[2], lastShot[2];
	Vector2 aim[2];
	double slip[2], sway[2];
	bool rush[2];

	// his hand
	int hand, side, away;                   // which hand holds a paddle, -1 none; which end is his, -1 neither; how long since he let go
	Vector2 grab;
	bool usedNow;

	// ---- WHO PLAYS
	static String Kind(int k)
	{
		static const String NAMES[] = { "ChaingunGuy", "ZombieMan", "ShotgunGuy", "DoomImp", "HellKnight", "Revenant", "BaronOfHell", "Archvile" };
		return NAMES[clamp(k, 0, KINDS - 1)];
	}
	// how fast its hand is (units a tic), how late its eye (tics), how far off its aim (degrees), its temper 0..1, how it likes a bank shot, how tall it stands
	static double Skill(int k, int what)
	{
		static const double T[] = {
			2.05,  8.0, 4.0, 0.55, 0.40, 53.0,
			1.70, 11.0, 7.0, 0.40, 0.20, 52.0,
			1.85, 10.0, 6.0, 0.50, 0.30, 52.0,
			2.30,  9.0, 8.0, 0.85, 0.35, 54.0,
			1.95,  9.0, 5.0, 0.65, 0.25, 60.0,
			2.50,  9.0, 7.0, 0.95, 0.45, 62.0,
			2.05,  9.0, 3.5, 0.50, 0.35, 61.0,
			2.20,  8.0, 5.0, 0.60, 0.60, 61.0 };
		return T[clamp(k, 0, KINDS - 1) * 6 + clamp(what, 0, 5)];
	}
	static bool There(int k) { TextureID x = RSQAS_Toy.ItemPic(Kind(k)); return x.IsValid(); }        // (Doom 1 has no pictures of Doom 2's)
	int Another()
	{
		Array<int> may;
		for (int k = 1; k < KINDS; k++) if (k != who[0] && k != who[1] && There(k)) may.Push(k);
		return may.Size() ? may[Random[rsqastoy](0, may.Size() - 1)] : 1;
	}
	static int KindOf(String nm) { for (int k = 0; k < KINDS; k++) if (Kind(k) ~== nm) return k; return 3; }
	// HOW ONE PERSON DIFFERS FROM HIS KIND (the pool players ask this too): 0 his error times this, 1 his temper and this, 2 his speed times this,
	// 3 his eye so many tics later, 4 his liking for a bank and this. The same every time he is met; the better the color the better he is
	static double Nature(RSQAS_Person p, int what)
	{
		if (!p) return what == 0 || what == 2 ? 1 : 0;
		double own = ((p.id * 37 + what * 53) % 21 - 10) / 10.0, rank = clamp(p.tier - 1, 0, 12) / 12.0;
		int h = p.habit;
		if (what == 0) return clamp((1.12 - 0.28 * rank + own * 0.14) * (h == RSQAS_Cast.H_STARE ? 0.85 : h == RSQAS_Cast.H_HICCUP ? 1.25 : 1.0), 0.6, 1.5);
		if (what == 1) return own * 0.10 + (h == RSQAS_Cast.H_BRAG ? 0.20 : h == RSQAS_Cast.H_SLEEP ? -0.20 : 0.0) + (RSQAS_Cast.Mood(p.id) < 0 ? 0.15 : 0.0) + (p.brag ? 0.10 : 0.0);
		if (what == 2) return clamp(0.96 + 0.10 * rank + own * 0.05 - (h == RSQAS_Cast.H_SLEEP ? 0.05 : 0.0) - (p.bandage ? 0.05 : 0.0), 0.85, 1.12);
		if (what == 3) return own * 0.8 - rank + (h == RSQAS_Cast.H_SLEEP ? 1.5 : 0.0);
		return own * 0.12 + (h == RSQAS_Cast.H_SPIN || h == RSQAS_Cast.H_BOWL ? 0.20 : 0.0);
	}
	double Has(int s, int what)             // what the one at that end has of it
	{
		if (sitter[s]) return Skill(0, what);                                    // (seats.zs: he plays as the house's own man does)
		double v = Skill(who[s], what); int n = s * 5;
		if (what == SK_HAND) return v * nat[n + 2];
		if (what == SK_EYE) return v + nat[n + 3];
		if (what == SK_AIM) return v * nat[n];
		if (what == SK_TEMPER) return clamp(v + nat[n + 1], 0.1, 1.0);
		if (what == SK_BANK) return clamp(v + nat[n + 4], 0.05, 0.9);
		return v;
	}
	Service Of(String n) { let it = ServiceIterator.Find(n); return it ? it.Next() : null; }
	void Person(int s, RSQAS_Person p) { if (p) Stand(s, KindOf(p.kind), p); else Stand(s, s ? (There(0) ? 0 : 1) : Another()); }
	void Stand(int s, int k, RSQAS_Person p = null)
	{
		if (pup[s]) pup[s].Wipe();
		who[s] = k; mood[s] = 0; stance[s] = 0; leaning[s] = 0; drawnState[s] = null; drawnRot[s] = -1;
		bool tiers = Of("RSQMN_RosterService") != null;
		folk[s] = p ? p.id : -1;
		for (int n = 0; n < 5; n++) nat[s * 5 + n] = Nature(p, n);
		if (s && !regular) regular = tiers ? Random[rsqastoy](1, 11) : 1;               // the house's own man keeps his color all visit
		look[s] = p ? p.tier : !tiers ? 1 : s ? regular : Random[rsqastoy](1, 11);
		pup[s] = RSQAS_Puppet.Make(Kind(k), (HKX, HKY + (s ? ENDY : -ENDY), 0), 1.0);
		if (!pup[s] || !pup[s].mo) return;
		// AS TALL AS THE TABLE WANTS IT: the rail at its waist
		let g = pup[s].mo;
		double tallNow = 0;
		if (g.picnum.IsValid()) { Vector2 sz = TexMan.GetScaledSize(g.picnum); tallNow = sz.y * g.scale.y; }
		if (tallNow > 8) { double k2 = Skill(k, SK_TALL) / tallNow; g.scale = (g.scale.x * k2 * (p ? p.wide : 1.0), g.scale.y * k2 * (p ? p.high : 1.0)); }
		g.bRollSprite = true;
	}

	override void Lay()
	{
		table = Put("RSQAS_PropHockey", (HKX, HKY, 0));
		puck = Put("RSQAS_PropPuck", (HKX, HKY, HKZ));
		mal[0] = Put("RSQAS_PropMallet", (HKX, HKY, HKZ)); mal[1] = Put("RSQAS_PropMallet2", (HKX, HKY, HKZ));
		for (int i = -3; i <= 3; i += 2) Block(HKX, HKY + i * 6.7, 11, 26);          // (smaller than the table: he stands at the rail, his hands over the ice. The old ones left the paddle 0.82 m away: run of 2026-12-24)
		Write((HKX, HKY + 3.6, 0), 90); north = page;                           // the scorer's windows, over the middle, on both its faces
		Write((HKX, HKY - 3.6, 0), 270); south = page;
		buzz = null; humVol = slideVol = 0;
		hand = side = -1; away = 0; swap = 0; faded = 1; asides[0] = asides[1] = 0; who[0] = who[1] = -1;
		for (int s = 0; s < 2; s++) { was[s] = Home(s); m[s] = was[s]; mv[s] = (0, 0); sway[s] = 0; lastShot[s] = -1; hitCool[s] = 0; struck[s] = false; }
		swapAt = 0; lostIt = 0;
		let a = RSQAS_Cast.Who(RSQAS_Cast.HOCKEY, 0); let b = RSQAS_Cast.Who(RSQAS_Cast.HOCKEY, 1);
		bool house = a && a.kind == "ChaingunGuy";                              // the house's own man at his own end
		Person(1, house ? a : b); Person(0, house ? b : a);
		Fresh(Random[rsqastoy](0, 1));
	}
	override void Wipe()
	{
		if (table) table.A_StopSound(CHAN_BODY);
		if (puck) puck.A_StopSound(CHAN_7);
		if (buzz) buzz.Destroy();
		sitter[0] = sitter[1] = null;
		for (int s = 0; s < 2; s++) if (pup[s]) { pup[s].Wipe(); pup[s] = null; }
		Super.Wipe();
	}

	static Vector2 Home(int s) { return (0, s ? 32.0 : -32.0); }
	static double Gauss() { return frandom[rsqastoy](-1, 1) + frandom[rsqastoy](-1, 1) + frandom[rsqastoy](-1, 1); }      // (one is its usual size)

	// ---- THE SCORE
	void Board()
	{
		Rub();
		for (int s = 0; s < 2; s++)
		{
			let p = s ? north : south;                                          // each face: the reader's own on his left
			if (!p) continue;
			p.Text(String.Format("%d", score[s]), s ? "Y" : "R", 0.20, -6.3, 46.35, 0, sign);
			p.Text(String.Format("%d", score[1 - s]), s ? "R" : "Y", 0.20, 3.1, 46.35, 0, sign);
		}
	}
	void Fresh(int to) { score[0] = score[1] = 0; Board(); Inside(to, 10); }
	void Inside(int to, int howLong) { loser = to; live = UNDER; clock = howLong; vel = (0, 0); if (puck) puck.bInvisible = true; }
	void Serve()
	{
		live = INPLAY; at = (0, loser ? 22.0 : -22.0); vel = (0, 0); lastHit = -1;
		for (int i = 0; i < PAST; i++) { seenAt[i] = at; seenVel[i] = vel; }
		for (int s = 0; s < 2; s++) { mode[s] = GUARD; held[s] = 0; rush[s] = false; slip[s] = 0; struck[s] = false; }
	}
	bool His(int s) { return side == s; }

	void Goal(int s, PlayerPawn mo)          // s: whose point it is
	{
		score[s]++; Board();
		live = DROPS; clock = 0; loser = 1 - s;
		if (table) { table.A_StartSound("rsqas/hockey_goal", CHAN_AUTO, 0, 0.8); }
		if (puck) puck.A_StartSound("rsqas/hockey_drop", CHAN_AUTO, 0, 0.8);
		Cheer(s, true); Cheer(1 - s, false);
		if (hand >= 0) Pulse(mo, hand, s == side ? 1.0 : 0.6, s == side ? 12 : 7);
	}
	void Cheer(int s, bool glad)
	{
		if (sitter[s]) { sitter[s].news = glad ? 1 : 2; return; }
		if (!pup[s] || !pup[s].mo) return;
		let d = GetDefaultByType(pup[s].kind);
		if (!glad) pup[s].Go(pup[s].Of("Pain"));
		else if (!pup[s].Go(pup[s].Of("Missile"))) pup[s].Go(pup[s].Of("Melee"));
		mood[s] = 30;
		pup[s].mo.A_StartSound(glad ? d.SeeSound : d.PainSound, CHAN_VOICE, 0, 0.35);
	}
	void Won(int s)
	{
		live = MATCHOVER; clock = 0; lostIt = 1 - s;
		if (side >= 0 && folk[1 - side] >= 0 && !sitter[1 - side]) RSQAS_Cast.Result(folk[1 - side], s == side ? RSQAS_Cast.HOCKEY_LOST : RSQAS_Cast.HOCKEY_WON);
		Cheer(s, true); mood[s] = 60;
		for (int i = 0; i < 2; i++) if (sitter[i]) sitter[i].news = i == s ? 3 : 4;
		if (side == s && !paid)                                                 // he beat it
		{
			paid = true;
			let g = Actor.Spawn("ClipBox", (HKX + 44, HKY - 34, 8), ALLOW_REPLACE);
			if (g) g.A_StartSound("rsqas/claw_win", CHAN_AUTO);
		}
	}

	// ---- SOUND AND FEEL
	void Knock(int s, double power, PlayerPawn mo)      // the puck and a mallet
	{
		if (power < 0.25) return;
		if (hitCool[s] <= 0 && puck)
		{
			String snd = String.Format("rsqas/hockey_hit%d", Random[rsqastoy](1, 3));
			puck.A_StartSound(snd, CHAN_AUTO, 0, clamp(power * 0.17, 0.10, 1.0), ATTN_NORM, 0.90 + min(power, 8) * 0.025 + frandom[rsqastoy](-0.03, 0.03));
			hitCool[s] = 3;
		}
		if (side == s) { if (hand >= 0) Pulse(mo, hand, clamp(power / 6.0, 0.18, 1.0), clamp(int(2 + power * 0.7), 2, 6)); return; }
		if (power > 3.2 && mood[s] == 0 && !sitter[s] && pup[s] && pup[s].mo)                     // a hard one: it swings with all it has
		{
			if (!pup[s].Go(pup[s].Of("Missile"))) pup[s].Go(pup[s].Of("Melee"));
			mood[s] = 14;
		}
	}
	void Rattle(double power)                           // the puck and a rail
	{
		if (power < 0.3 || railCool > 0 || !puck) return;
		railCool = 2;
		String snd = String.Format("rsqas/hockey_rail%d", Random[rsqastoy](1, 2));
		puck.A_StartSound(snd, CHAN_AUTO, 0, clamp(power * 0.13, 0.08, 0.8), ATTN_NORM, 0.92 + min(power, 6) * 0.025 + frandom[rsqastoy](-0.03, 0.03));
	}
	void Pulse(PlayerPawn mo, int h, double amp, int tics)
	{
		if (!mo || !mo.OverrideAttackPosDir) return;
		if (!buzz) buzz = RSQAS_HockeyBuzz(Actor.Spawn("RSQAS_HockeyBuzz", mo.pos, NO_REPLACE));
		if (!buzz) return;
		if (buzz.tleft > 0 && buzz.feels == mo && buzz.amp * buzz.tleft / max(1, buzz.total) > amp) return;      // a goal's is not cut short by a tap
		bool lefty = vr_control_scheme >= 10;
		buzz.feels = mo; buzz.left = h == 0 ? lefty : !lefty;
		buzz.amp = amp; buzz.total = buzz.tleft = tics;
	}
	void Hum(double d)                                  // the blower under the ice: low, there when he comes near, gone when he goes
	{
		double want = d > 560 ? 0 : 0.10 + 0.32 * (1 - d / 560) * (1 - d / 560);
		humVol += clamp(want - humVol, -0.012, 0.012);
		if (table)
		{
			if (humVol < 0.012 && want <= 0) { if (humVol > 0) table.A_StopSound(CHAN_BODY); humVol = 0; }
			else { table.A_StartSound("rsqas/hockey_hum", CHAN_BODY, CHANF_LOOPING | CHANF_NOSTOP, humVol, ATTN_NORM); table.A_SoundVolume(CHAN_BODY, humVol); }
		}
		double glides = live == INPLAY && want > 0 ? clamp(vel.Length() * 0.09 - 0.02, 0.0, 0.4) : 0;
		slideVol += (glides - slideVol) * 0.4;
		if (puck)
		{
			if (slideVol < 0.008) { if (slideVol > 0) puck.A_StopSound(CHAN_7); slideVol = 0; }
			else { puck.A_StartSound("rsqas/hockey_slide", CHAN_7, CHANF_LOOPING | CHANF_NOSTOP, slideVol, ATTN_NORM); puck.A_SoundVolume(CHAN_7, slideVol); }
		}
	}

	// ---- HIS HAND
	Vector2 Mine(int s, Vector2 q)                      // the nearest place a mallet of that end can be
	{
		return (clamp(q.x, -MALX, MALX), s ? clamp(q.y, RMAL, MALY) : clamp(q.y, -MALY, -RMAL));
	}
	Vector3 KnobAt(int s) { return (HKX + m[s].x, HKY + m[s].y, HKZ + KNOB); }
	void LetGo() { hand = -1; away = 0; moved = (0, 0); if (side >= 0) mv[side] = (0, 0); }
	void Hands(RSQAS_ToyHands h)
	{
		usedNow = false;
		if (hand < 0 && !taken)                                                 // (order.zs: they are in the middle of something. Stand by, and they let him)
		{
			int bi = -1, bs = -1; double best = h.vr ? 9 : 7;
			for (int i = 0; i < 2; i++) for (int s = 0; s < 2; s++)
			{
				double far = h.Off(i, KnobAt(s));
				if (far < 8) h.Want(i);
				if (far < best && h.press[i]) { best = far; bi = i; bs = s; }
			}
			if (bi >= 0)
			{
				hand = bi; away = 0; moved = (0, 0); usedNow = true;
				StandUp(bs);                                                    // (somebody's own end: it is his now)
				if (side != bs)                                                 // a fresh game, and his serve
				{
					if (swap) { swap = 0; faded = 1; Fade(); }
					side = bs;
					Fresh(side);
				}
				Vector2 q; bool ok;
				[q, ok] = Palm(h);
				grab = ok ? m[side] - q : (0, 0);
				Pulse(h.mo, hand, 0.35, 2);
			}
		}
		if (side < 0) return;
		double gone = (h.mo.pos.xy - (HKX, HKY + (side ? 47.0 : -47.0))).Length();
		if (hand >= 0)
		{
			h.Want(hand);
			Vector2 q; bool ok;
			[q, ok] = Palm(h);
			bool drop = gone > 84 || (h.vr ? !h.good[hand] || !h.grip[hand] || abs(h.palm[hand].z - HKZ - KNOB) > 17 : h.press[0] && !usedNow);
			if (h.vr && (abs(q.x) > HALFX + 14 || abs(q.y) > HALFY + 14 || (side ? q.y < -16 : q.y > 16))) drop = true;
			if (drop) { LetGo(); return; }
			Vector2 to = ok ? Mine(side, q + grab) : m[side];
			grab *= 0.6;                                                        // it comes under his palm in a few tics, and stays there
			Vector2 d = to - m[side];
			double l = d.Length();
			if (!h.vr && l > 4) { d = d * (4 / l); to = m[side] + d; }
			if (l > 14) { was[side] = to; d = (0, 0); moved = d; }              // a snap turn, or the tracking: no swing
			m[side] = to;
			mv[side] = (d + moved) * 0.5; moved = d;                            // over two tics: a slow frame gives one of them nothing
			h.Hold(hand, "grip", KnobAt(side), true);
			return;
		}
		mv[side] = (0, 0);
		if (++away > LEFTFOR || gone > 110) { side = -1; Fresh(Random[rsqastoy](0, 1)); }              // the monster steps back in
	}
	// where his palm is on the ice; without a headset, where he looks on it
	Vector2, bool Palm(RSQAS_ToyHands h)
	{
		int i = max(hand, 0);
		if (!h.good[i]) return (0, 0), false;
		Vector3 q = h.palm[i];
		if (!h.vr)
		{
			if (h.way[i].z > -0.08) return (0, 0), false;
			Vector3 e = (h.mo.pos.xy, h.mo.player.viewz);
			q = e + h.way[i] * ((e.z - HKZ - 1) / -h.way[i].z);
		}
		return (q.x - HKX, q.y - HKY), true;
	}

	// ---- THE PUCK
	// a - to + b between two walls `lim` out, folded back at each: where it is, and which way it goes by then
	static double, double Fold(double a, double b, double lim)
	{
		double q = (a + b + lim) % (4 * lim);
		if (q < 0) q += 4 * lim;
		if (q <= 2 * lim) return q - lim, 1.0;
		return 3 * lim - q, -1.0;
	}
	// a puck so many tics on, rails and all, and how it goes then
	static Vector2, Vector2 Ahead(Vector2 p, Vector2 v, double t)
	{
		double x, y, sx, sy;
		[x, sx] = Fold(p.x, v.x * t, LIMX);
		[y, sy] = Fold(p.y, v.y * t, LIMY);
		return (x, y), (v.x * sx, v.y * sy);
	}
	void Cap() { double q = vel.Length(); if (q > FASTEST) vel *= FASTEST / q; }

	// off a mallet: n from it to the puck. False when the puck is leaving it already
	bool Bounce(int s, Vector2 n, PlayerPawn mo)
	{
		double into = (vel dot n) - (mv[s] dot n);
		if (into >= 0) return false;
		double e = soft[s] ? 0.10 : into > -0.6 ? 0.35 : 0.84;                  // a soft hand stops it; so does his, going with it
		vel -= n * ((1 + e) * into);
		Vector2 t = (-n.y, n.x);
		vel += t * (((mv[s] dot t) - (vel dot t)) * 0.06);
		Cap();
		struck[s] = true; lastHit = s;
		// what the other end makes of it: how wrong it reads it, and whether it comes out to meet it
		int o = 1 - s;
		slip[o] = Gauss() * Has(o, SK_AIM) * 0.25 * (0.5 + vel.Length() / 4) * Nerves(o);
		rush[o] = frandom[rsqastoy](0, 1) < Has(o, SK_TEMPER) * 0.45;
		Knock(s, -into, mo);
		return true;
	}
	void Push(Vector2 n, double deep, double e)         // off a rail or a post
	{
		at += n * deep;
		double into = vel dot n;
		if (into >= 0) return;
		vel -= n * ((1 + e) * into);
		Rattle(-into);
	}
	// the rails, the corners, the posts. True: it is in a goal
	bool Walls()
	{
		double ax = abs(at.x), ay = abs(at.y), sx = at.x < 0 ? -1 : 1, sy = at.y < 0 ? -1 : 1;
		if (ax < MOUTH && ay > LIMY)
		{
			if (ay > HALFY)
			{
				if (ay > HALFY + 1.5) return true;
				if (ax > MOUTH - RPUCK) { at = (sx * (MOUTH - RPUCK), at.y); vel = (-sx * abs(vel.x) * 0.4, vel.y); }
				return false;
			}
			Vector2 d = at - (sx * MOUTH, sy * HALFY);
			double q = d.Length();
			if (q < RPUCK) { if (q < 0.001) Push((0, -sy), RPUCK, 0.8); else Push(d * (1 / q), RPUCK - q, 0.8); }
			return false;
		}
		if (ay > LIMY) Push((0, -sy), ay - LIMY, RAILGIVE);
		if (ax > LIMX) Push((-sx, 0), ax - LIMX, RAILGIVE);
		Vector2 c = at - (sx * CORNX, sy * CORNY);
		double r = c.Length();
		if (c.x * sx > 0 && c.y * sy > 0 && r > CORNR) Push(c * (-1 / r), r - CORNR, RAILGIVE);
		return false;
	}
	// still under a mallet after all that: out from under it, and if a rail is in the way, out along the rail
	void Shove(int s, Vector2 a)
	{
		Vector2 d = at - a;
		double q = d.Length();
		if (q >= BOTH - 0.001) return;
		Vector2 n = q > 0.01 ? d * (1 / q) : (0, s ? -1.0 : 1.0);
		at = a + n * BOTH;
		double goes = max(0, mv[s] dot n), has = vel dot n;
		if (has < goes) { vel += n * (goes - has); Cap(); }
		Walls();
		d = at - a;
		if (d.Length() >= BOTH - 0.05) return;
		Vector2 t = (-n.y, n.x), from = at, open = (0, s ? 26.0 : -26.0);
		if ((t dot (open - at)) < 0) t = -t;
		for (int turn = 0; turn < 2; turn++)
		{
			at = from;
			bool clear = false;
			for (int j = 0; j < 14 && !clear; j++)
			{
				at += t * 0.5;
				d = at - a; q = max(d.Length(), 0.01);
				at = a + d * (BOTH / q);
				Walls();
				d = at - a;
				clear = d.Length() >= BOTH - 0.05;
			}
			if (clear || turn == 1) break;
			t = -t;
		}
		vel = t * min(2.2, 0.6 + mv[s].Length()); Cap();
	}
	// `dt` tics of it
	void Slide(int dt, PlayerPawn mo)
	{
		Vector2 g0 = m[0] - was[0], g1 = m[1] - was[1];
		double most = max(vel.Length() * dt, max(g0.Length(), g1.Length()));
		int n = clamp(int(most / 0.8) + 1, 2, 16);
		double part = 1.0 / n;
		for (int k = 0; k < n; k++)
		{
			for (int s = 0; s < 2; s++) { arm[s] = was[s] + (m[s] - was[s]) * (k * part); dm[s] = (m[s] - was[s]) * part; off[s] = false; }
			double rem = 1;
			for (int turn = 0; turn < 4; turn++)
			{
				int hit = -1; double first = rem;
				for (int s = 0; s < 2; s++)                                     // when do the two circles touch
				{
					if (off[s]) continue;
					Vector2 r = at - arm[s], rv = vel * (part * dt) - dm[s];
					double b = r dot rv;
					if (b >= 0) continue;
					double c = (r dot r) - BOTH * BOTH, t = 0;
					if (c > 0)
					{
						double a = rv dot rv, disc = b * b - a * c;
						if (disc < 0 || a < 0.0000001) continue;
						t = (-b - sqrt(disc)) / a;
					}
					if (t < first) { first = t; hit = s; }
				}
				at += vel * (part * dt * first);
				for (int s = 0; s < 2; s++) arm[s] = arm[s] + dm[s] * first;
				rem -= first;
				if (hit < 0) break;
				Vector2 d = at - arm[hit];
				double q = d.Length();
				if (q < 0.001 || !Bounce(hit, d * (1 / q), mo)) off[hit] = true;
			}
			if (Walls()) { Goal(at.y < 0 ? 1 : 0, mo); return; }
			for (int s = 0; s < 2; s++) Shove(s, arm[s]);
		}
		vel *= dt == 2 ? GLIDE * GLIDE : GLIDE;
		if (vel.Length() < 0.3)                                                 // the air never lets it lie
		{
			Vector2 to = (0, at.y < 0 ? -26.0 : 26.0) - at;
			double l = to.Length();
			if (l > 1) vel += to * ((abs(at.x) > LIMX - 2.5 || abs(at.y) > LIMY - 6 ? 0.02 : 0.003) / l);
		}
		// whatever happens, it is on the table
		if (!(abs(at.x) <= LIMX + 0.5) || !(abs(at.y) <= HALFY + 1.6) || !(vel.Length() <= FASTEST + 1)) { at = (0, 0); vel = (0, 0.5); }
		for (int i = 0; i < dt; i++) { head = (head + 1) % PAST; seenAt[head] = at; seenVel[head] = vel; }
	}

	// ---- THE MONSTERS' GAME. All of it in the player's own frame: his goal at -41.6, the other's at +41.6
	double Nerves(int s) { return max(score[0], score[1]) >= TOWIN - 1 ? 1.35 : 1.0; }
	double Edge(int s) { return clamp((score[1 - s] - score[s]) * 0.05, 0.0, 0.2); }
	void Choose(int s, Vector2 p, Vector2 other)
	{
		double w0 = 0.55, w1 = Has(s, SK_BANK), w2 = 0.20 * (1 + Has(s, SK_TEMPER));
		if (lastShot[s] == STRAIGHT) w0 *= 0.5; else if (lastShot[s] == BANK) w1 *= 0.5; else if (lastShot[s] == JAB) w2 *= 0.5;       // not the same thing twice
		if (abs(other.x - p.x * 0.4) > 5) w0 *= 2;                              // the goal is open
		double r = frandom[rsqastoy](0, w0 + w1 + w2);
		int what = r < w0 ? STRAIGHT : r < w0 + w1 ? BANK : JAB;
		double gx = (other.x > 0 ? -1 : 1) * frandom[rsqastoy](1.5, 4.5), tx = gx;
		if (what == BANK)                                                       // the goal, seen in the rail
		{
			double sd = frandom[rsqastoy](0, 1) < 0.5 + 0.02 * p.x ? 1 : -1;
			tx = sd * (LIMX + (LIMX - gx * sd) / RAILGIVE);
			if (abs(tx - p.x) > 1.5 * (HALFY - p.y)) { what = STRAIGHT; tx = gx; }
		}
		double a = atan2(HALFY - p.y, tx - p.x) + Gauss() * Has(s, SK_AIM) * (1 - Edge(s)) * Nerves(s) * 0.6;
		shot[s] = lastShot[s] = what; aim[s] = (cos(a), sin(a));
	}
	void Think(int s, int dt, bool rest)
	{
		double f = s ? -1 : 1, up = Edge(s), temper = Has(s, SK_TEMPER), fast = Has(s, SK_HAND) * (1 + up * 0.5);
		bool human = side == 1 - s;
		Vector2 me = (m[s].x, m[s].y * f), other = (m[1 - s].x, m[1 - s].y * f), go = (mv[s].x, mv[s].y * f), to, q;
		double line = -33 + temper * 4, speed = fast, acc = 0.55;
		soft[s] = false; held[s] += dt;
		sway[s] = clamp(sway[s] + frandom[rsqastoy](-0.3, 0.3), -2.5, 2.5);
		if (rest) { to = (sway[s] * 1.5, line); mode[s] = GUARD; }
		else
		{
			// what it saw, and what that makes now
			int late = clamp(int(Has(s, SK_EYE) * (1 - up) + 0.5), 2, PAST - 2), i = (head - late + PAST) % PAST;
			Vector2 p = (seenAt[i].x, seenAt[i].y * f), v = (seenVel[i].x, seenVel[i].y * f);
			[p, v] = Ahead(p, v, late);
			double sp = v.Length();
			to = (clamp(p.x * 0.35, -6, 6) + sway[s], line);
			bool beaten = p.y < me.y - 1.5;
			if ((v.y < -0.55 && p.y > -34) || (beaten && v.y < -0.2 && sp > 0.5))
			{
				mode[s] = GUARD;
				if (beaten) { q = Ahead(p, v, 4); to = (clamp(q.x * 0.6, -6, 6), -MALY); speed = fast * 1.2; }          // back to the goal
				else
				{
					double t = max(0, (p.y - line - BOTH) / -v.y);
					if (t < 70)
					{
						q = Ahead(p, v, t);
						to = (clamp(q.x + slip[s] * min(1, t / 12 + 0.35), -13, 13), line);
						if (rush[s] && t < 5) { to.y += 7; speed = fast * 1.25; acc = 0.9; }                            // out to meet it
						else if (sp < 1.8) soft[s] = true;
					}
				}
			}
			else if (p.y < -0.5 && v.y < 1.1 && sp < 2.8 && !(human && hand < 0))                                   // it is his to play (nobody shoots at an empty end)
			{
				if (mode[s] == GUARD || (mode[s] == RECOVER && held[s] > 12))
				{
					mode[s] = sp > 0.9 && frandom[rsqastoy](0, 1) < 0.6 ? TRAP : WINDUP;
					held[s] = 0; Choose(s, p, other);
				}
				if (mode[s] == TRAP)                                            // a soft hand in its way
				{
					q = Ahead(p, v, 5);
					to = q + v * (3 / max(sp, 0.1)); soft[s] = true;
					if (sp < 0.7 || held[s] > 22) { mode[s] = WINDUP; held[s] = 0; Choose(s, p, other); }
				}
				else if (mode[s] == WINDUP)
				{
					Vector2 d = me - p, a = aim[s];
					double back = shot[s] == JAB ? 3.0 : 5.5 + temper * 3;
					q = Ahead(p, v, clamp(d.Length() / fast * 0.5, 1, 8));
					to = q - a * (BOTH + back);
					to = (clamp(to.x, -MALX, MALX), clamp(to.y, -MALY, -RMAL));
					Vector2 left = me - to;
					if ((d dot a) > 0 && d.Length() < BOTH + 5)                 // on the wrong side of it: round it, not through it
					{
						Vector2 pr = (-a.y, a.x);
						if ((d dot pr) < 0) pr = -pr;
						to = p + pr * 8.5 - a * 4;
						if (abs(to.x) > MALX + 1 || to.y < -MALY - 1) to = p - pr * 8.5 - a * 4;
						soft[s] = true;
						if (held[s] > 70) { mode[s] = SHOOT; held[s] = 0; }
					}
					else if ((left.Length() < 1.3 && held[s] > 5 + (1 - temper) * 14) || held[s] > 50) { mode[s] = SHOOT; held[s] = 0; }
				}
				if (mode[s] == SHOOT)
				{
					Vector2 d = me - p, a = aim[s];
					q = Ahead(p, v, clamp((d.Length() - BOTH) / (fast * 1.4), 0, 5));
					if (p.y < -35 && me.y > p.y - 3) a = (p.x >= 0 ? 1.0 : -1.0, 0.1);        // against its own end: out along the rail, away from the goal
					Vector2 r = me - q, wide = r - a * (r dot a);
					to = q + a * 4 - wide * 0.6;
					speed = fast * (shot[s] == JAB ? 1.15 : 1.5) * (human ? 0.88 : 1.0); acc = 1.1;                  // (a little easier on him than on each other)
					soft[s] = false;
					if ((struck[s] && held[s] > 1) || held[s] > 16) { mode[s] = struck[s] ? RECOVER : WINDUP; held[s] = 0; }
				}
			}
			else if (mode[s] != RECOVER) mode[s] = GUARD;
		}
		// the arm: it has weight
		to = (clamp(to.x, -MALX, MALX), clamp(to.y, -MALY, -RMAL));
		Vector2 d = to - me, want = (0, 0);
		double l = d.Length();
		if (l > 0.01) want = d * (min(l * (mode[s] == SHOOT ? 0.9 : 0.4), speed) / l);
		Vector2 dv = want - go;
		double dl = dv.Length();
		if (dl > acc) dv *= acc / dl;
		go += dv;
		Vector2 now = me + go * dt;
		now = (clamp(now.x, -MALX, MALX), clamp(now.y, -MALY, -RMAL));
		go = (now - me) * (1.0 / dt);
		if (sitter[s] && now.y > GUESTY) { now.y = GUESTY; go.y = min(go.y, 0); }          // (his arm is no longer than that)
		m[s] = (now.x, now.y * f);
		mv[s] = (go.x, go.y * f);
	}

	// ---- ANOTHER MOD'S BODY AT AN END (seats.zs). It plays with the head above; the monster of that end stands aside, as for the player
	const GUESTY = -16.0;                   // how far up the table its arm goes
	const GUESTAT = 47.5;                   // how near the table it stands: its own 16 off the table's block
	override int HisSeat() { return side; }
	override bool SeatFree(int s) { return !shut && !taken && table && side != s && !sitter[0] && !sitter[1]; }
	override bool SitDown(int s, Actor a)
	{
		sitter[s] = RSQAS_Seat.Make(self, a, (HKX, HKY + (s ? GUESTAT : -GUESTAT), 0), s ? 270 : 90);
		sitter[s].look = puck;
		if (swap && swapAt == s) { swap = 0; faded = 1; Fade(); }
		Fresh(side >= 0 ? side : s);                                            // a new game, his serve
		return true;
	}
	void Guests(int dt)
	{
		for (int s = 0; s < 2; s++)
		{
			let g = sitter[s];
			if (!g) continue;
			if (!g.There()) { StandUp(s); continue; }
			if (g.busy > 0) g.busy = max(0, g.busy - dt);
			g.Place((HKX + clamp(m[s].x * 0.6, -13, 13), HKY + (s ? GUESTAT : -GUESTAT), 0), s ? 270 : 90);
			g.Lead(0, KnobAt(s)); g.hands = 1;
		}
	}

	// ---- THE PICTURES
	void Fade()
	{
		if (!pup[swapAt] || !pup[swapAt].mo) return;
		if (faded >= 0.99) pup[swapAt].mo.A_SetRenderStyle(1.0, STYLE_Normal); else pup[swapAt].mo.A_SetRenderStyle(max(0, faded), STYLE_Translucent);
	}
	// its frame as he sees it from where he is, in its color's own painted picture (RSQAS_Look, and the engine's own way round a monster: RSQ Monsters' RS_BDArt)
	void Dress(int s, Vector2 eye, double facing)
	{
		static const String COLOUR[] = { "", "", "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red", "abyss", "black", "white" };
		let g = pup[s].mo; State st = pup[s].cur;
		if (!st) return;
		double ang = atan2(g.pos.y - eye.y, g.pos.x - eye.x) - facing;
		TextureID a, b, x; bool fa, fb, fl; Vector2 sc;
		[a, fa, sc] = RSQAS_Pic.Of(st, 0);
		[b, fb, sc] = RSQAS_Pic.Of(st, 1);
		double turn = a == b && fa == fb ? 202.5 : 191.25;
		int rot = int(floor(((ang + turn) % 360 + 360) % 360 / 22.5)) & 15;
		if (st == drawnState[s] && rot == drawnRot[s] && g.picnum == drawnPic[s]) return;
		[x, fl, sc] = RSQAS_Pic.Of(st, rot);
		if (!x.IsValid()) { x = b; fl = fb; }
		if (!x.IsValid()) return;
		if (look[s] >= 2)
		{
			String c = COLOUR[clamp(look[s], 0, 13)], nm = TexMan.GetName(x);
			nm.Replace(String.Format("%c", 92), "^");
			TextureID p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s.png", c, nm), TexMan.Type_Any);
			if (!p.IsValid())
			{
				p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s0.png", c, nm.Left(5)), TexMan.Type_Any);
				if (p.IsValid()) fl = false;
			}
			if (p.IsValid()) x = p;
		}
		g.picnum = x; g.bXFlip = fl;
		drawnState[s] = st; drawnRot[s] = rot; drawnPic[s] = x;
	}
	void People(int dt, PlayerPawn mo)
	{
		// after a match a new one comes up
		if (swap == 1) { faded -= 0.05 * dt; if (faded <= 0) { Person(swapAt, folk[swapAt] >= 0 ? RSQAS_Cast.Next(RSQAS_Cast.HOCKEY, folk[swapAt]) : null); faded = 0; swap = 2; } Fade(); }
		else if (swap == 2) { faded += 0.05 * dt; if (faded >= 1) { faded = 1; swap = 0; Fresh(swapAt); } Fade(); }
		for (int s = 0; s < 2; s++)
		{
			if (!pup[s] || !pup[s].mo) continue;
			bool waits = side == s || sitter[s] || (swap == 1 && s == swapAt);
			asides[s] = clamp(asides[s] + (waits ? 0.045 : -0.045) * dt, 0.0, 1.0);
			double a = asides[s] * asides[s] * (3 - 2 * asides[s]), f = s ? 1 : -1, fwd = m[s].y * f;           // fwd: how far from the middle its mallet is
			// it slides along with its mallet, and leans in over the table when the mallet is far out
			Vector2 plays = (clamp(m[s].x * 0.8, -17, 17), f * (ENDY - clamp((32 - fwd) * 0.18, -1.0, 4.0)));
			Vector2 stands = plays * (1 - a) + (ASIDEX, f * ASIDEY) * a;
			let g = pup[s].mo;
			g.SetOrigin((HKX + stands.x, HKY + stands.y, 0), true);
			double eyeSide = (mo.pos.y - g.pos.y) * f < 0 ? 1 : -1;             // (seen from the front or from behind)
			double lean = clamp(-(mv[s].x * 2.2 + (m[s].x - plays.x) * 0.4) * f * eyeSide, -7, 7) * (1 - a) * LEANS;
			leaning[s] += (lean - leaning[s]) * 0.35;
			g.roll = leaning[s];
			// its frames: standing, stepping along, and whatever it was moved to
			for (int i = 0; i < dt; i++) pup[s].Step();
			if (mood[s] > 0) mood[s] = max(0, mood[s] - dt);
			int st = abs(mv[s].x) > 0.35 || (asides[s] > 0.02 && asides[s] < 0.98) ? 1 : 0;
			if (mood[s] == 0 && (stance[s] != st + 1 || pup[s].ended))
			{
				State going = pup[s].Of("Spawn");
				if (st || !going) going = pup[s].Of("See");
				if (!pup[s].Go(going)) pup[s].Go(pup[s].Of("See"));
				stance[s] = st + 1;
			}
			if (mood[s] > 0) stance[s] = 0;
			// it looks up the table, a little toward the puck; from the side, at the game
			Vector2 see = a > 0.5 || live != INPLAY ? (0, 0) : at * 0.5;
			Dress(s, mo.pos.xy, atan2(HKY + see.y - g.pos.y, HKX + see.x - g.pos.x));
		}
	}

	void Dead()                                         // no air, no score, no puck, and nobody at it
	{
		Hum(9999);
		if (puck.bInvisible && !sign.Size()) return;
		Rub(); puck.bInvisible = true; StandUp(0); StandUp(1);
		for (int s = 0; s < 2; s++) { m[s] = Home(s); mal[s].SetOrigin((HKX + m[s].x, HKY + m[s].y, HKZ), false); if (pup[s]) { pup[s].Wipe(); pup[s] = null; } }
	}
	override void Step(RSQAS_ToyHands h)
	{
		if (!table || !puck || !mal[0] || !mal[1] || !h.mo) return;
		Vector2 d = (HKX, HKY) - h.mo.pos.xy;
		double far = d.Length();
		if (shut) { Dead(); return; }                                           // (order.zs: out of order)
		Hum(far);
		was[0] = m[0]; was[1] = m[1];
		Hands(h);
		// far off, or behind his back: every other tic, two at once
		int dt = 1;
		if (side < 0 && (far > 500 || (far > 140 && abs(Actor.DeltaAngle(h.mo.angle, atan2(d.y, d.x))) > 100)))
		{
			if (level.maptime & 1) return;
			dt = 2;
		}
		for (int s = 0; s < 2; s++)
		{
			if (hitCool[s] > 0) hitCool[s] -= dt;
			if (!His(s)) Think(s, dt, live != INPLAY || (sitter[s] ? !sitter[s].Here() : asides[s] > 0.4));
		}
		if (railCool > 0) railCool -= dt;
		struck[0] = struck[1] = false;
		clock += live == UNDER ? -dt : dt;
		Vector3 pp = (at.x, at.y, HKZ);
		if (live == INPLAY)
		{
			Slide(dt, h.mo);
			pp = (at.x, at.y, HKZ);
		}
		else if (live == DROPS)                                                 // over the edge and down
		{
			double sy = at.y < 0 ? -1 : 1;
			at = (at.x * 0.9, clamp(at.y + sy * 0.5 * dt, -44.5, 44.5));
			pp = (at.x, at.y, HKZ - clock * clock * 0.12);
			if (clock >= 8) { if (score[1 - loser] >= TOWIN) { puck.bInvisible = true; Won(1 - loser); } else Inside(loser, 26); }
		}
		else if (live == UNDER) { if (clock <= 0) { live = COMESOUT; clock = 0; if (puck) puck.A_StartSound("rsqas/hockey_drop", CHAN_AUTO, 0, 0.35, ATTN_NORM, 1.2); } }
		else if (live == COMESOUT)                                              // out of the hole in that end, up over the rail, and down on the ice
		{
			double t = clamp(clock / 20.0, 0.0, 1.0);
			at = (0, (loser ? 1 : -1) * (48 - 26 * t));
			pp = (at.x, at.y, 18.7 + 4 * t + sin(180 * t) * 10);
			if (clock >= 20) { Serve(); pp = (at.x, at.y, HKZ); Rattle(1.2); }
		}
		else if (live == MATCHOVER && clock > 70 && !swap && !(sitter[0] && sitter[0].busy) && !(sitter[1] && sitter[1].busy))
		{
			int goes = folk[0] >= 0 && folk[1] >= 0 ? lostIt : 0;                // the one who lost; without the cast, the one at the south end
			if (side == goes || sitter[goes] || (side >= 0 && goes != 1 - side)) Fresh(goes);   // his own end, or the one who beat him: the same two again
			else { swapAt = goes; swap = 1; }
		}
		puck.bInvisible = live == UNDER || live == MATCHOVER;
		puck.SetOrigin((HKX + pp.x, HKY + pp.y, pp.z), live != COMESOUT || clock > dt);
		for (int s = 0; s < 2; s++) mal[s].SetOrigin((HKX + m[s].x, HKY + m[s].y, HKZ), true);
		People(dt, h.mo);
		Guests(dt);
	}
}
