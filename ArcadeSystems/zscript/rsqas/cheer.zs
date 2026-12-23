// RSQ_ArcadeSystems -- WHAT THE TWO ON THE LANE MAKE OF IT (owner 2026-12-23 14:27, of the ideas for the guests: "i love all your ideas, maybe not 4 right now", after "more detail,
// more cute, more life"). The bowling itself is bowling.zs; it tells every toy (toys.zs Bowled) what became of a ball, theirs or his.
//
//   A STRIKE       whoever's it is: the two run to one another, crouch, jump, and slap hands at the top of it; then they dance about for a second and go back
//   A SPARE        a small hop, both
//   THE GUTTER     whoever threw it hangs his shoulders and looks at the floor, all the way back; the other one laughs. When it is his, they both laugh
//   MEANWHILE      the one who waits turns his head after the ball, all the way down the lane, and the one who threw it leans the way it ought to go
//   ON THE COUCHES by the lanes (lounge.zs puts one of the evening's people there now and then): he jumps up in his seat, or laughs, too
// While they are at it nobody bowls (bowling.zs `apart`). One who has a ball in his hands only hops.

// WHAT IS DONE TO A PICTURE, for all three of these toys: it leans about its own feet, is squashed or drawn out, and shows its hands
class RSQAS_Bend play
{
	static void To(Actor g, Vector2 full, double tilt, double wide, double high, bool middle = false)
	{
		if (!g) return;
		g.bRollSprite = true; g.bRollCenter = middle;
		g.roll = tilt; g.scale = (full.x * wide, full.y * high);
	}
	// so many degrees toward `way`, as it looks from where he stands: a picture can only lean across his sight (its roll is plus when the top goes to his left)
	static double Toward(Vector2 way, double much, Vector2 at, Vector2 eye)
	{
		Vector2 d = eye - at;
		double l = max(1.0, d.Length());
		return much * (way.x * d.y - way.y * d.x) / l;
	}
	static double Ease(double u) { u = clamp(u, 0.0, 1.0); return u * u * (3 - 2 * u); }
	// a jump that is t tics old, `air` tics long: how high, and (Pressed) how he is pressed together before it and after it
	static double Up(int t, int air, double high) { double u = (t - 6) / double(max(1, air)); return u > 0 && u < 1 ? high * 4 * u * (1 - u) : 0; }
	static double Pressed(int t, int air)
	{
		if (t < 6) return -0.16 * sin(t * 30.0);
		if (t < 6 + air) return 0.07 * sin((t - 6) * 180.0 / max(1, air));
		if (t < 14 + air) return -0.18 * sin((t - 6 - air) * 22.5);
		return 0;
	}
	static bool Seen(State s)
	{
		TextureID x; bool fl; Vector2 sc; int w = 0, h = 0;
		[x, fl, sc] = s.GetSpriteTexture(0);
		if (x.IsValid()) [w, h] = TexMan.GetSize(x);
		return w > 4;
	}
	// the pictures with his hands up, first (0) and next (1): what he strikes or throws with, but never one with fire in it, which is as bright as a lamp. Else the one where he winces
	static State Hands(RSQAS_Puppet p, int n)
	{
		State got = null;
		int have = 0;
		for (int q = 0; q < 2; q++)
		{
			State s = q == 0 ? p.Of("Melee") : p.Of("Missile");
			for (int i = 0; i < 10 && s; i++)
			{
				if (s.bFullbright) break;
				if (Seen(s) && (!got || got.sprite != s.sprite || got.Frame != s.Frame)) { got = s; if (have == n) return s; have++; }
				s = s.NextState;
			}
			if (got) return got;
		}
		return p.Of("Pain");
	}
	// ha, ha, ha: his own voice in short pieces. t: how long he has been at it
	static void Laugh(Actor g, class<Actor> kind, int t, double vol)
	{
		if (!g || !kind || t % 7 != 0 || t > 42) return;
		let d = GetDefaultByType(kind);
		Sound s = d.ActiveSound;
		if (s == "") s = d.SeeSound;
		if (s == "") return;
		g.A_StartSound(s, CHAN_VOICE, 0, vol * (t % 14 == 0 ? 1.0 : 0.75), ATTN_NORM, 1.38 - t * 0.008);
	}
	static void Voice(Actor g, class<Actor> kind, bool hurt, double vol, double pit)
	{
		if (!g || !kind) return;
		let d = GetDefaultByType(kind);
		Sound s = d.SeeSound;
		if (hurt) s = d.PainSound;
		if (s != "") g.A_StartSound(s, CHAN_VOICE, 0, vol, ATTN_NORM, pit);
	}
}

class RSQAS_CheerToy : RSQAS_Toy
{
	enum EDoes { DO_NOTHING, DO_FIVE, DO_HOP, DO_SLUMP, DO_LAUGH }
	const AIR = 15; const SLAPS = 13;                               // a jump's tics; when the hands meet, from the beginning of it
	const NEARBY = 13.0;                                            // each this far from where they meet
	RSQAS_BowlToy bowl; RSQAS_LoungeToy lounge;
	int does[2], since[2], wait1[2];                                // what each is doing, for how long, and how many tics before he begins
	int met; bool meets; Vector2 middle, along;
	Actor whose[2]; Vector2 full[2];                                // his picture, and its own size
	int sofaLaughs;

	override void Lay() { bowl = null; lounge = null; for (int s = 0; s < 2; s++) { does[s] = DO_NOTHING; since[s] = 0; wait1[s] = 0; whose[s] = null; } meets = false; met = 0; sofaLaughs = 0; }
	void Find1()
	{
		for (int i = 0; i < room.toys.Size(); i++) { if (!bowl) bowl = RSQAS_BowlToy(room.toys[i]); if (!lounge) lounge = RSQAS_LoungeToy(room.toys[i]); }
	}
	void Do1(int s, int what, int later = 0) { does[s] = what; since[s] = 0; wait1[s] = later; }
	bool Carries(int s) { return bowl.fball >= 0 && s == bowl.fturn && bowl.ball[bowl.fball].st == RSQAS_BowlToy.AT_FOLK; }

	override void Bowled(int n, int how, bool his)
	{
		if (!bowl) Find1();
		if (!bowl || !bowl.laid) return;
		Sofa(how);
		if (bowl.folkLane < 0 || !bowl.man[0] || !bowl.man[1]) return;
		int one = his ? -1 : bowl.fturn;
		if (meets && how != 1) return;                              // (they are still at the last one)
		if (how == 1)
		{
			if (meets && met >= 0 && met < 20) return;
			if (Carries(0) || Carries(1)) { Do1(0, DO_HOP); Do1(1, DO_HOP, 3); return; }
			Vector2 a = bowl.man[0].w, d = bowl.man[1].w - a;
			middle = a + d * 0.5;
			middle.y = clamp(middle.y, 398.0, 440.0);
			middle.x = clamp(middle.x, bowl.MidOf(bowl.folkLane) - 14.0, bowl.MidOf(bowl.folkLane) + 10.0);
			along = d.Length() > 6 ? d / d.Length() : (0, 1);
			meets = true; met = -40;
			Do1(0, DO_FIVE); Do1(1, DO_FIVE);
			for (int s = 0; s < 2; s++) Yell(s, s ? 1.12 : 1.2);
		}
		else if (how == 2) { Do1(0, DO_HOP); Do1(1, DO_HOP, 5); if (one >= 0) Yell(one, 1.15); }
		else
		{
			for (int s = 0; s < 2; s++) if (!Carries(s)) Do1(s, s == one ? DO_SLUMP : DO_LAUGH, s == one ? 4 : 14 + s * 5);
		}
	}
	void Yell(int s, double pit) { let m = bowl.man[s]; if (m && m.pup) RSQAS_Bend.Voice(m.pup.mo, m.pup.kind, false, 0.55, pit); }
	// whoever sits by the lanes
	void Sofa(int how)
	{
		if (!lounge) return;
		let f = lounge.pal[4];
		if (!f || !f.pup || !f.pup.mo || f.nap || lounge.palSpot[4] < RSQAS_LoungeToy.LANES0 || lounge.palSpot[4] >= RSQAS_LoungeToy.SPOTS) return;
		if (how == 1) { f.Act(2, 34); f.hop = 30; f.Voice(false, 0.5); }
		else if (how == 2) { f.Act(2, 12); f.hop = 10; }
		else if (sofaLaughs <= 0) sofaLaughs = 60;
	}
	// a picture of his own held for so many tics
	void Holds(RSQAS_BowlMan m, State s, int tics) { if (s && m.pup.Go(s)) { m.pup.left = 100000; m.mood = tics; m.stance = 0; } }

	override void Step(RSQAS_ToyHands h)
	{
		if (!bowl) { if (level.maptime % 35 == 0) Find1(); return; }
		if (!bowl.laid || !h.mo || (h.mo.pos.xy - (978, 560)).Length() > 700) return;
		if (sofaLaughs > 0 && lounge && lounge.pal[4] && lounge.pal[4].pup)
		{
			let f = lounge.pal[4]; int t = 60 - sofaLaughs--;
			if (t >= 12) { f.rise = 1.5 * abs(sin(t * 26.0)); RSQAS_Bend.Laugh(f.pup.mo, f.pup.kind, t - 12, 0.4); if (t == 12) f.Act(3, 40); }
			if (sofaLaughs <= 0) f.rise = 0;
		}
		if (bowl.folkLane < 0) return;
		if (meets) Meet(h.mo);
		for (int s = 0; s < 2; s++) One(s, h.mo);
	}
	// THE TWO RUN TOGETHER. met: under 0 they are on their way, from 0 on it is the jump
	void Meet(PlayerPawn mo)
	{
		let a = bowl.man[0]; let b = bowl.man[1];
		if (does[0] != DO_FIVE || does[1] != DO_FIVE || !a.pup || !b.pup || Carries(0) || Carries(1)) { meets = false; bowl.apart = 0; return; }
		met++;
		bowl.apart = 2;                                             // (told anew every tic: whatever happens here, they bowl again)
		bool room1 = (mo.pos.xy - middle).Length() > 34;            // (he stands there himself: each jumps where he is)
		if (met < 0)
		{
			a.goal = room1 ? middle - along * NEARBY : a.w; b.goal = room1 ? middle + along * NEARBY : b.w;
			if ((a.w - a.goal).Length() < 0.6 && (b.w - b.goal).Length() < 0.6) met = 0;
		}
		if (met == 0) { a.goal = a.w; b.goal = b.w; }
		a.facing = atan2(b.w.y - a.w.y, b.w.x - a.w.x); b.facing = a.facing + 180;
		if (met == 5) { Holds(a, RSQAS_Bend.Hands(a.pup, 0), 18); Holds(b, RSQAS_Bend.Hands(b.pup, 0), 18); }
		if (met == SLAPS && a.pup.mo && b.pup.mo && (a.w - b.w).Length() < NEARBY * 2 + 8)
		{
			a.pup.mo.A_StartSound("rsqas/bag", CHAN_AUTO, 0, 0.9, ATTN_NORM, 1.55); b.pup.mo.A_StartSound("rsqas/table_bang", CHAN_AUTO, 0, 0.35, ATTN_NORM, 1.7);
			Holds(a, RSQAS_Bend.Hands(a.pup, 1), 12); Holds(b, RSQAS_Bend.Hands(b.pup, 1), 12);
		}
		if (met == 34 || met == 52) { Holds(a, RSQAS_Bend.Hands(a.pup, 0), 9); Holds(b, RSQAS_Bend.Hands(b.pup, 1), 9); }
		if (met == 43) { Holds(a, RSQAS_Bend.Hands(a.pup, 1), 8); Holds(b, RSQAS_Bend.Hands(b.pup, 0), 8); }
		if (met == 36) Yell(0, 1.3);
		if (met > 74) { meets = false; bowl.apart = 0; does[0] = does[1] = DO_NOTHING; bowl.man[1 - bowl.fturn].goal = bowl.Waits(1 - bowl.fturn); }
	}
	void One(int s, PlayerPawn mo)
	{
		let m = bowl.man[s];
		if (!m || !m.pup || !m.pup.mo) return;
		let g = m.pup.mo;
		if (whose[s] != g) { whose[s] = g; full[s] = g.scale; }
		int t = 0;
		if (does[s] != DO_NOTHING) { if (wait1[s] > 0) { wait1[s]--; } else t = ++since[s]; }
		double up = 0, tall = 0, tilt = 0, into = 0;
		Vector2 way = (cos(m.heading), sin(m.heading));
		if (!meets) m.facing = Watches(s, m);
		switch (does[s])
		{
		case DO_FIVE:
			if (met > 6 && met < 6 + AIR) into = 3.5 * sin((met - 6) * 180.0 / AIR);           // the hands have to meet
			if (met < 0) up = 4.5 * abs(sin(t * 15.0));                                        // he comes in leaps
			else if (met < 34) { up = RSQAS_Bend.Up(met, AIR, 15); tall = RSQAS_Bend.Pressed(met, AIR); tilt = RSQAS_Bend.Toward(way, met < 6 ? 6 : met < 6 + AIR ? -9 * sin((met - 6) * 180.0 / AIR) : 0, g.pos.xy, mo.pos.xy); }
			else { up = 4 * abs(sin((met - 34) * 20.0)); tilt = 7 * sin((met - 34) * 20.0 + s * 180); tall = -0.05 * cos((met - 34) * 40.0); }
			break;
		case DO_HOP:
			if (t == 6 && !Carries(s)) Holds(m, RSQAS_Bend.Hands(m.pup, 0), 10);
			up = RSQAS_Bend.Up(t, 11, 6.5); tall = RSQAS_Bend.Pressed(t, 11);
			if (t > 26) does[s] = DO_NOTHING;
			break;
		case DO_SLUMP:                                              // his shoulders go down, and he goes back like that
			{
				if (t == 1) Holds(m, m.pup.Of("Pain"), 46);
				if (t == 12) RSQAS_Bend.Voice(g, m.pup.kind, true, 0.35, 0.62);
				double u = RSQAS_Bend.Ease(t / 16.0) * (1 - RSQAS_Bend.Ease((t - 150) / 25.0));
				tall = -0.15 * u + 0.015 * u * sin(t * 5.0); tilt = RSQAS_Bend.Toward(way, 13 * u, g.pos.xy, mo.pos.xy) + 1.5 * u * sin(t * 6.0);
				if (t > 175) does[s] = DO_NOTHING;
			}
			break;
		case DO_LAUGH:                                              // he bends over it, and shakes
			{
				if (t == 1) Holds(m, RSQAS_Bend.Hands(m.pup, 0), 10);
				else if (t == 12) Holds(m, m.pup.Of("Pain"), 40);
				RSQAS_Bend.Laugh(g, m.pup.kind, t - 1, 0.5);
				double u = RSQAS_Bend.Ease(t / 6.0) * (1 - RSQAS_Bend.Ease((t - 42) / 14.0));
				up = 1.8 * u * abs(sin(t * 25.7)); tall = -0.07 * u + 0.05 * u * sin(t * 51.4); tilt = RSQAS_Bend.Toward(way, (t / 14) % 2 ? 7 * u : -4 * u, g.pos.xy, mo.pos.xy);
				if (t > 58) does[s] = DO_NOTHING;
			}
			break;
		default:
			// he throws his whole weight after the ball, as if that helped
			if (s == bowl.fturn && bowl.fph == RSQAS_BowlToy.FK_WATCH && bowl.lane[bowl.folkLane].ph == RSQAS_BowlToy.LN_ROLL)
			{
				let d = bowl.lane[bowl.folkLane].deck;
				if (d.ballSt == 1 && d.by > -430) tilt = RSQAS_Bend.Toward((d.bx > 0 ? -1.0 : 1.0, 0), clamp(abs(d.bx) * 0.9, 0.0, 11.0) * RSQAS_Bend.Ease((d.by + 430) / 120.0), g.pos.xy, mo.pos.xy);
			}
		}
		if (up == 0 && tall == 0 && tilt == 0 && g.roll == 0 && g.scale == full[s]) { bowl.Dress(m, mo.pos.xy); return; }
		RSQAS_Bend.To(g, full[s], abs(g.roll) < 0.01 && abs(tilt) < 0.01 ? 0.0 : g.roll + (tilt - g.roll) * 0.5, 1 - tall * 0.8, 1 + tall);
		if (up != 0) g.SetOrigin((m.w.x + way.x * into, m.w.y + way.y * into, up), true);
		bowl.Dress(m, mo.pos.xy);
	}
	// where he looks when he only stands: after the nearest ball that rolls, else up the lane
	double Watches(int s, RSQAS_BowlMan m)
	{
		if (does[s] == DO_SLUMP || (does[s] == DO_LAUGH && since[s] > 10)) return does[s] == DO_SLUMP ? 90.0 : bowl.fturn == s ? 90.0 : atan2(bowl.man[1 - s].w.y - m.w.y, bowl.man[1 - s].w.x - m.w.x);
		int at = -1;
		if (bowl.lane[bowl.folkLane].ph == RSQAS_BowlToy.LN_ROLL) at = bowl.lane[bowl.folkLane].ball;
		for (int n = 0; n < 4 && at < 0; n++) if (bowl.lane[n].ph == RSQAS_BowlToy.LN_ROLL) at = bowl.lane[n].ball;
		if (at < 0) return 90;
		return atan2(bowl.ball[at].p.y - m.w.y, bowl.ball[at].p.x - m.w.x);
	}
}
