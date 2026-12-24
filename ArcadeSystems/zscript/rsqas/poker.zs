// RSQ_ArcadeSystems -- THE POKER MACHINE (owner 2026-12-23: "a dirty video pocker machine by the corner of the bar with a sticker saying FOR AMUSEMENT ONLY";
// 12:27: "our poker game can have our monsters? ... they could be animated like that demo cyberdemon was!").
// Five card draw against the machine. A rank is a monster (2 a lost soul ... king a baron, ace the cyberdemon), a suit is one of our painted colors. It costs no gold and
// pays none: it has its own credits, 100 a visit, five of them a hand; with none left a hand is free.
//
// THE BUTTONS on the slope under the glass: five that hold a card, each under its own, and the red one that deals and draws. A fingertip or a palm goes down on one (the
// hand he sees stays on it); without a headset, look at one and press use.
// THE GLASS is flat pieces on it, each an actor with a model (MODELDEF.poker): the picture behind, five cards, digits, the frame round what was won. They are there only
// while he is near; from afar the glass is one picture. The cards breathe in a shader (shaders/rsqas/pokercard.fp).
//
// FOR WHOEVER DRESSES THE ROOM: RSQAS_PokerToy.Machine() is the machine, null where there is none. shut: its glass and its lights are dead and it takes no press.
// taken: somebody else is at it; it plays itself, slowly, and takes no press of his. Both may change at any time. He stands at (PKX, PKY - 30), facing north.
//
// Pictures and models: tools/arcade/forge/poker_cards.py and poker_cab.py, which know the same measures; sounds: poker_sounds.py.
class RSQAS_PropPoker : RSQAS_Prop {}            // frame B: its lights are out
class RSQAS_PokerGlass : RSQAS_Prop {}           // A near, B from afar, C dead
class RSQAS_PokerCard : RSQAS_Prop {}            // BAL1 A.. red, N.. green, [ the back; BAL2 A.. blue, N.. purple
class RSQAS_PokerHeld : RSQAS_Prop {}
class RSQAS_PokerRow : RSQAS_Prop {}
class RSQAS_PokerNum : RSQAS_Prop {}             // 0 to 9 pale, then 0 to 9 gold
class RSQAS_PokerButton : RSQAS_Prop {}          // a hold button: out, lit, held; the red one: out, lit

class RSQAS_PokerToy : RSQAS_Toy
{
	const PKX = 472.0; const PKY = 166.0;
	const NEAR_BY = 300.0;                      // from here on in the glass is drawn piece by piece
	const TALLER = 1.2;                         // (heights below are true ones; the room's own are less by this)
	const BET = 5; const FIRST = 100; const MOST = 99999;
	const DIGITS = 5; const REDBUTTON = 5;
	const BACKFRAME = 26;
	enum EPokerPhase { PK_OVER, PK_DEALING, PK_HIS, PK_DRAWING, PK_PAYING }

	// (shut, taken: toys.zs RSQAS_Toy)

	bool begun, wasTaken, wasNear, wasShut, stale1;
	int deck[52], top, hand[5]; bool faceUp[5], keep[5];
	int phase, due, turned, credits, won, owed, hit;       // hit: which of the nine it was, -1 none
	int his100, goal, idle;                                        // whoever has taken it: what he means to hold (a bit a card), how long till he does something
	Actor cab, glass, slab[5], gold5[5], lit9, num[10], key[6];
	int down[6];                                           // a button is in for this many tics yet
	double over1[4]; bool was1[4]; int on1[4];                // each hand's palm and fingertip: how high over the slope, and which button it is on

	static RSQAS_PokerToy Machine()
	{
		let t = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		if (!t) return null;
		for (int i = 0; i < t.toys.Size(); i++) { let p = RSQAS_PokerToy(t.toys[i]); if (p) return p; }
		return null;
	}

	// ---- WHERE THINGS ARE
	// a point of the glass: x right and y down in the screen's own 640 by 433, t out of it
	static Vector3 OnGlass(double x, double y, double t)
	{
		double v = 0.8 + (433 - y) * (13.2 / 433);
		return (PKX + (x - 320) * (19.5 / 640), PKY - 7.6 + v * 0.20396 - t * 0.97898, (31 + v * 0.97898 + t * 0.20396) / TALLER);
	}
	static double KeyX(int b) { return b >= REDBUTTON ? 10.65 : (b - 2) * 3.81; }
	// a point on the slope over button b's middle, t out of the slope (its top is at 0.85)
	static Vector3 OverKey(int b, double t) { return (PKX + KeyX(b), PKY - 10.337 - t * 0.46032, (29.581 + t * 0.88775) / TALLER); }
	// a place in the room, from the slope's middle: across, up along it, out of it
	static Vector3 FromSlope(Vector3 q)
	{
		double y = q.y - PKY + 10.337, z = q.z * TALLER - 29.581;
		return (q.x - PKX, y * 0.88775 + z * 0.46032, y * -0.46032 + z * 0.88775);
	}
	static double CardX(int i) { return 12 + i * 125 + 58; }

	// ---- THE CARDS: 0..51, a suit's thirteen together, a two first and the ace last
	void Shuffle()
	{
		for (int i = 0; i < 52; i++) deck[i] = i;
		for (int i = 51; i > 0; i--) { int j = Random[rsqastoy](0, i); int c = deck[i]; deck[i] = deck[j]; deck[j] = c; }
		top = 0;
	}
	// which of the nine the hand is, 0 the best (as they stand on the glass, down each column), -1 none
	int Worth()
	{
		int many[13], low = 12, high = 0, pairs = 0, three = 0, four = 0, jacks = 0, mask = 0;
		bool flush = true;
		for (int i = 0; i < 13; i++) many[i] = 0;
		for (int i = 0; i < 5; i++)
		{
			int r = hand[i] % 13;
			many[r]++; mask |= 1 << r; low = min(low, r); high = max(high, r);
			if (hand[i] / 13 != hand[0] / 13) flush = false;
		}
		for (int i = 0; i < 13; i++)
		{
			if (many[i] == 2) { pairs++; if (i >= 9) jacks++; }
			else if (many[i] == 3) three++;
			else if (many[i] == 4) four++;
		}
		bool run5 = !pairs && !three && !four && (high - low == 4 || mask == 0x100F);          // (ace, two, three, four, five is one too)
		if (run5 && flush) return low == 8 ? 0 : 1;
		if (four) return 2;
		if (three && pairs) return 3;
		if (flush) return 4;
		if (run5) return 5;
		if (three) return 6;
		if (pairs == 2) return 7;
		return jacks ? 8 : -1;
	}
	static int Pays(int i) { static const int P[] = { 4000, 250, 125, 45, 30, 20, 15, 10, 5 }; return i < 0 || i > 8 ? 0 : P[i]; }

	// ---- THE GAME
	void Fresh()
	{
		credits = FIRST; phase = PK_OVER; won = owed = 0; hit = -1; due = 0; turned = 0; idle = 60; goal = 0;
		Shuffle();
		for (int i = 0; i < 5; i++) { hand[i] = deck[i]; faceUp[i] = keep[i] = false; }
	}
	void Press(int b)
	{
		if (b < 0 || b > REDBUTTON) return;
		down[b] = max(down[b], 5);
		if (b < REDBUTTON)
		{
			if (phase != PK_HIS) { Say("rsqas/poker_press", key[b]); return; }
			keep[b] = !keep[b];
			Say(keep[b] ? "rsqas/poker_hold" : "rsqas/poker_free", key[b]);
			stale1 = true;
			return;
		}
		Say("rsqas/poker_press", key[b]);
		if (phase == PK_PAYING) { Bank(owed); return; }                         // (he will not wait for the count)
		if (phase == PK_OVER)
		{
			credits -= min(BET, credits);                                      // with none left it is free
			Shuffle();
			for (int i = 0; i < 5; i++) { hand[i] = deck[top++]; faceUp[i] = keep[i] = false; }
			won = owed = 0; hit = -1; phase = PK_DEALING;
		}
		else if (phase == PK_HIS)
		{
			for (int i = 0; i < 5; i++) if (!keep[i]) { hand[i] = deck[top++]; faceUp[i] = false; }
			phase = PK_DRAWING;
		}
		else return;
		due = 7; turned = 0; stale1 = true;
	}
	void Bank(int n)
	{
		n = min(n, owed);
		owed -= n; credits = min(MOST, credits + n);
		if (owed <= 0) phase = PK_OVER;
		stale1 = true;
	}
	void Run()
	{
		if (phase == PK_OVER || phase == PK_HIS) return;
		if (--due > 0) return;
		if (phase == PK_PAYING) { due = 2; Bank(max(1, won / 40)); Say("rsqas/poker_tick", cab); return; }
		while (turned < 5 && faceUp[turned]) turned++;
		if (turned < 5)
		{
			faceUp[turned] = true; due = 5; stale1 = true;
			Say("rsqas/poker_card", cab);
			return;
		}
		stale1 = true;
		if (phase == PK_DEALING) { phase = PK_HIS; return; }
		for (int i = 0; i < 5; i++) keep[i] = false;
		hit = Worth();
		if (hit < 0) { phase = PK_OVER; return; }
		won = owed = Pays(hit); phase = PK_PAYING; due = 24;
		Say("rsqas/poker_pays", cab);
	}

	// ---- SOMEBODY ELSE AT IT: he looks, he holds what a man would hold, he draws
	int Fancy()
	{
		int w = Worth(), some = 0, high = 0;
		if (w >= 0 && w <= 5 && w != 2) return 31;
		for (int i = 0; i < 5; i++) for (int j = 0; j < 5; j++) if (i != j && hand[i] % 13 == hand[j] % 13) some |= 1 << i;
		if (some) return some;
		for (int s = 0; s < 4; s++)
		{
			int n = 0, m = 0;
			for (int i = 0; i < 5; i++) if (hand[i] / 13 == s) { n++; m |= 1 << i; }
			if (n == 4) return m;
		}
		for (int i = 0; i < 5 && high < 2; i++) if (hand[i] % 13 >= 9) { some |= 1 << i; high++; }
		return some;
	}
	void Guest()
	{
		if (phase != PK_OVER && phase != PK_HIS) { idle = Random[rsqastoy](50, 90); goal = -1; return; }
		if (--idle > 0) return;
		if (phase == PK_OVER) { Press(REDBUTTON); return; }
		if (goal < 0) goal = Fancy();
		for (int i = 0; i < 5; i++) if (keep[i] != ((goal & (1 << i)) != 0)) { Press(i); idle = Random[rsqastoy](16, 40); return; }
		Press(REDBUTTON);
	}

	// ---- WHAT IS SEEN
	void See(Actor a, bool on) { if (a) a.bInvisible = !on; }
	void Digits5(int n, bool on, int at0, double x0, bool gilt, bool fromRight)
	{
		String s = String.Format("%d", n);
		int l = min(DIGITS, int(s.Length()));
		for (int i = 0; i < DIGITS; i++)
		{
			Actor a = num[at0 + i];
			if (!a) continue;
			a.bInvisible = !on || i >= l;
			if (i >= l) continue;
			a.frame = clamp(s.ByteAt(i) - 48, 0, 9) + (gilt ? 10 : 0);
			a.SetOrigin(OnGlass(x0 + (fromRight ? i - l : i) * 22 + 10, 403, 0.12), false);
		}
	}
	void Draw(bool close)
	{
		bool on = close && !shut;
		if (cab) cab.frame = shut ? 1 : 0;
		if (glass) glass.frame = shut ? 2 : close ? 0 : 1;
		for (int i = 0; i < 5; i++)
		{
			See(slab[i], on); See(gold5[i], on && keep[i]);
			if (!slab[i]) continue;
			int c = hand[i];
			if (!faceUp[i]) { slab[i].sprite = Actor.GetSpriteIndex("BAL1"); slab[i].frame = BACKFRAME; }
			else { slab[i].sprite = Actor.GetSpriteIndex(c >= 26 ? "BAL2" : "BAL1"); slab[i].frame = c % 26; }
		}
		See(lit9, on && hit >= 0);
		if (lit9 && hit >= 0) lit9.SetOrigin(OnGlass(12 + (hit / 3) * 208 + 100, 12 + (hit % 3) * 43 + 19, 0.12), false);
		Digits5(credits, on, 0, 618, false, true);
		Digits5(won, on && won > 0, DIGITS, 22, true, false);
		for (int b = 0; b < 6; b++) if (key[b]) key[b].frame = b == REDBUTTON ? (!shut && (phase == PK_OVER || phase == PK_HIS) ? 4 : 3) : shut ? 0 : keep[b] ? 2 : phase == PK_HIS ? 1 : 0;
	}
	override void Lay()
	{
		if (!begun) { begun = true; Fresh(); his100 = FIRST; }
		cab = Put("RSQAS_PropPoker", (PKX, PKY, 0));
		glass = Put("RSQAS_PokerGlass", OnGlass(320, 216.5, 0.05));
		for (int i = 0; i < 5; i++)
		{
			slab[i] = Put("RSQAS_PokerCard", OnGlass(CardX(i), 248, 0.18));
			gold5[i] = Put("RSQAS_PokerHeld", OnGlass(CardX(i), 248, 0.12));
		}
		lit9 = Put("RSQAS_PokerRow", OnGlass(112, 31, 0.12));
		for (int i = 0; i < DIGITS * 2; i++) num[i] = Put("RSQAS_PokerNum", OnGlass(320, 403, 0.12));
		for (int b = 0; b < 6; b++) { key[b] = Put("RSQAS_PokerButton", OverKey(b, 0)); down[b] = 0; }
		for (int i = 0; i < 4; i++) { was1[i] = false; on1[i] = -1; }
		Block(PKX, PKY, 12.5, 50);
		wasNear = false; wasShut = shut;
		Draw(false);
	}

	// ---- HIS HANDS
	void Fingers(RSQAS_ToyHands h, bool his)
	{
		for (int i = 0; i < 2; i++)
		{
			if (!h.good[i]) { was1[i * 2] = was1[i * 2 + 1] = false; on1[i * 2] = on1[i * 2 + 1] = -1; continue; }
			if (!h.vr)                              // the one he looks at
			{
				if (!his || !h.press[i]) continue;
				int best = -1; double gap = 2.2;
				for (int b = 0; b < 6; b++) { double o = h.Off(i, OverKey(b, 0.6)); if (o < gap) { gap = o; best = b; } }
				if (best >= 0) Press(best);
				continue;
			}
			bool byIt = false; int rest = -1; double reach = 0;
			for (int f = 0; f < 2; f++)             // the hollow of his hand, and the tip of his finger
			{
				int n = i * 2 + f;
				double ahead = f ? 3.5 : 0.0;
				Vector3 q = FromSlope(h.palm[i] + h.way[i] * ahead);
				if (abs(q.x) < 14 && abs(q.y) < 6 && q.z > -4 && q.z < 7) byIt = true;
				if (on1[n] >= 0)                       // it is on one, till it is lifted or slides off
				{
					if (q.z > 1.7 || abs(q.x - KeyX(on1[n])) > 2.4 || abs(q.y) > 3.2) on1[n] = -1;
				}
				else if (was1[n] && over1[n] > 1.0 && q.z <= 1.0 && abs(q.y) < 2.4)          // it came down through a button's top
				{
					int best = -1; double gap = 1.8;
					for (int b = 0; b < 6; b++) if (abs(q.x - KeyX(b)) < gap) { gap = abs(q.x - KeyX(b)); best = b; }
					if (best >= 0)
					{
						bool same = on1[i * 2] == best || on1[i * 2 + 1] == best;          // (palm and finger are one hand)
						bool busy = on1[i * 2] >= 0 || on1[i * 2 + 1] >= 0;
						if (!busy || same) on1[n] = best;
						if (!busy && his) Press(best);
					}
				}
				over1[n] = q.z; was1[n] = true;
				if (on1[n] >= 0 && rest < 0) { rest = on1[n]; reach = ahead; }
			}
			if (rest >= 0)
			{
				down[rest] = max(down[rest], 2);
				Vector3 at = OverKey(rest, 0.45) - h.way[i] * reach;
				h.Hold(i, "open", at, true); h.Hold(i, "palm", at, true);              // (a body that knows no "palm" keeps the open hand)
			}
			else if (byIt) { h.Hold(i, "open"); h.Hold(i, "palm"); }
		}
	}
	override void Step(RSQAS_ToyHands h)
	{
		if (!cab || !h.mo) return;
		double off = (h.mo.pos.xy - (PKX, PKY)).Length();
		bool close = off < NEAR_BY + (wasNear ? 16 : 0);
		if (taken != wasTaken) { wasTaken = taken; int c = credits; Fresh(); if (taken) his100 = c; else credits = his100; stale1 = true; }          // (a guest plays with a hundred of his own; what the player had is kept for him)
		if (close != wasNear || shut != wasShut) { wasNear = close; wasShut = shut; stale1 = true; }
		if (close && !shut)
		{
			if (taken) Guest();
			Run();
		}
		if (off < 80) Fingers(h, !shut && !taken);
		else for (int i = 0; i < 4; i++) { was1[i] = false; on1[i] = -1; }
		if (stale1) { stale1 = false; Draw(close); }
		if (!close) return;
		for (int b = 0; b < 6; b++)
		{
			if (!key[b]) continue;
			if (down[b] > 0) down[b]--;
			Vector3 to = OverKey(b, down[b] > 0 ? -0.42 : 0);
			if ((key[b].pos - to).Length() > 0.01) key[b].SetOrigin(key[b].pos + (to - key[b].pos) * 0.6, true);
		}
	}
}
