// RSQ Companion: A SQUAD (FURTHEST.md: "a squad of two or three"). Run on the rig: notes/TO_TEST.md.
//
// Squad Size (rsqco_squad) 1, 2 or 3 marines, Rip among them. 1 is him alone, and then nothing in this file does anything.
// THE OTHERS ARE HIM WITH LESS OF HIM: the same code (mate 1 or 2 on RSQCO_Marine, 0 is Rip), walking, fighting, dodging, going DOWN, his kicks and
// blades. NOT THEIRS: levels, trust, what he learns, gifts, his wrist camera, orders from the wheel but stay and come, a retreat of their own, a
// duel or a hunt, the fist bump and the high five, his grenades, his gadgets, his lamp. Those are between you and Rip.
//   They have no names: "Marine" is what the game calls them.
//   EACH DRESSED APART: the outfits after Rip's in the list. Each takes another gun than the ones in the others' hands when it has the choice.
//   THEY STAND APART: farther back on your trail (MT_BACK each), a place near another marine is worth less, and one man's target is worth less to
//   the next. They walk through one another as he walks through you.
//   A shot of yours or of one of theirs passes through all of them (handler.zs).
//   WHAT THEY DO TOGETHER is squad.zs.
//   Told to stay or come, they do as he does. None in the training hall, none while he sits a map out.
//   AGAINST YOU, or some with you and the rest with Rip: sides.zs.
// EACH IS EIGHTEEN PICTURES AND A THINKING MARINE MORE (NOT MEASURED YET). EVERY NUMBER HERE IS THIS LANE'S.

extend class RSQCO_Marine
{
	const MT_MOST = 2;
	const MT_BACK = 52.0;
	int mate;                       // 0 Rip; 1, 2 the others

	void MateIs(int n)
	{
		mate = n;
		trRead = true; trust = TR_START;
		SetTag("Marine");
		HOLD_OUT += MT_BACK * n; HOLD_IN = HOLD_OUT * 0.625;
	}
	// (tune.zs, once a second)
	void MateTune() { if (mate > 0) { HOLD_OUT += MT_BACK * mate; HOLD_IN = HOLD_OUT * 0.625; } }

	private RSQCO_Marine MateOf(int i)
	{
		if (hand == null) return null;
		RSQCO_Marine m = i == 0 ? hand.marine : i - 1 < hand.mates.Size() ? hand.mates[i - 1] : null;
		return m == self ? null : m;
	}
	private bool MateAny() { return hand != null && hand.mates.Size() > 0; }

	// (brain.zs BnWorth) somebody else is on that one already
	double MateWorth(Actor mo)
	{
		if (!MateAny()) return 0;
		double w = 0;
		for (int i = 0; i <= MT_MOST; i++) { let m = MateOf(i); if (m != null && m.foe == mo && !m.isDown) w -= mo.SpawnHealth() >= 300 ? 8.0 : 25.0; }
		return w;
	}
	// (place.zs WsScore) a place by another marine
	double MatePlace(Vector2 p)
	{
		if (!MateAny()) return 0;
		double w = 0;
		for (int i = 0; i <= MT_MOST; i++)
		{
			let m = MateOf(i);
			if (m == null) continue;
			Vector2 q = m.wsHas ? m.wsSpot : m.pos.xy;
			w -= 3.0 * clamp(1.0 - ((q - p).Length() - 32.0) / 64.0, 0.0, 1.0);
		}
		return w;
	}
	// (marine.zs Choose) the same gun as another's
	double MateGun(RSQCO_Gun g)
	{
		if (mate == 0) return 0;
		double w = 0;
		for (int i = 0; i <= MT_MOST; i++) { let m = MateOf(i); if (m != null && m.held == g) w -= 25.0; }
		return w;
	}
	// (marine.zs Order) what he is told, they do
	void MateOrder(int what)
	{
		if (mate > 0 || !MateAny() || what == O_GO) return;
		for (int i = 0; i < hand.mates.Size(); i++) if (hand.mates[i] != null) hand.mates[i].Order(what, hand.mates[i].pos);
	}
	// (marine.zs Wear) the next outfits of the list, never the hologram that ends it
	int MateFit(int his) { return mate == 0 ? his : (his + mate * 3) % (RSQCO_Fit.COUNT - 1); }
}

extend class RSQCO_Handler
{
	Array<RSQCO_Marine> mates;
	transient CVar cvSquad;

	// every marine: does this shot pass him by? (WorldHitscanPreFired and the like)
	// (any player's, not only his own one's: in a net game the second player's shots stopped at them, and did nothing)
	void PassAll(Actor by, bool through)
	{
		if (by == null || marine == null || (by.player == null && !(by is "RSQCO_Marine"))) return;
		if (sides != null && sides.on) { sides.Pass(by, through); return; }      // (by the side he is on: sides.zs)
		if (marine != by && !(by == marine.leader && marine.DuelLive())) marine.bShootable = !through && !marine.isDown && (!marine.InHall() || marine.duelOn);
		for (int i = 0; i < mates.Size(); i++) if (mates[i] != null && mates[i] != by) mates[i].bShootable = !through && !mates[i].isDown;
	}

	// the oldest crumb one of them still wants
	int Hindmost()
	{
		if (marine == null) return tbase;
		int a = marine.at;
		for (int i = 0; i < mates.Size(); i++) if (mates[i] != null) a = min(a, mates[i].at);
		return a;
	}

	// one of them is sent home, perhaps in the middle of something: what he had taken for it is free again (his way over the squad's floor, his spot, his search for a way)
	private void MateHome(RSQCO_Marine m)
	{
		if (m.sqRole != 0) m.SqLeave("he is sent home", false);
		m.TsDrop("he is sent home");
		m.TsFree();
		if (m.mwWhy != 0) m.MwDrop();
		m.Destroy();
	}
	void MatesGone()
	{
		for (int i = 0; i < mates.Size(); i++) if (mates[i] != null) MateHome(mates[i]);
		mates.Clear();
		if (squad != null) squad.Roll();
	}

	// once a second (WorldTick)
	void Muster(PlayerPawn pmo)
	{
		if (cvSquad == null) cvSquad = CVar.FindCVar("rsqco_squad");
		int want = cvSquad != null ? clamp(cvSquad.GetInt(), 1, RSQCO_Marine.MT_MOST + 1) - 1 : 0;
		// (you have walked out of the room: a lesson again)
		if (lsReal && pmo.CurSector != null && pmo.CurSector.GetTag(0) >= RSQCO_Marine.HA_ROOM && pmo.CurSector.GetTag(0) < RSQCO_Marine.HA_ROOM + RSQCO_Marine.HA_ROOMS && pmo.CurSector.GetTag(0) != RSQCO_Marine.HA_ROOM + RSQCO_Marine.HA_R_SQUAD) lsReal = false;
		if (marine != null && lsSquad > 0 && (lsReal || marine.HallTactics())) want = clamp(lsSquad, 1, RSQCO_Marine.MT_MOST + 1) - 1;
		if (marine == null || marine.HallHolds()) want = 0;
		for (int i = mates.Size() - 1; i >= 0; i--)
		{
			if (mates[i] == null) mates.Delete(i);
			else if (mates[i].mate > want) { MateHome(mates[i]); mates.Delete(i); }
			else mates[i].leader = pmo;
		}
		if (squad != null) squad.Roll();                        // (squad.zs)
		if (mates.Size() >= want || pmo.health <= 0 || level.maptime < 40) return;
		if (sides != null && sides.Busy()) return;              // (nobody walks into the middle of a round: he comes in the rest after it. sides.zs)
		bool have[3];
		for (int i = 0; i < 3; i++) have[i] = false;
		for (int i = 0; i < mates.Size(); i++) have[clamp(mates[i].mate, 0, 2)] = true;
		int n = have[1] ? 2 : 1;
		let m = RSQCO_Marine(Actor.Spawn("RSQCO_Marine", pmo.pos));
		if (m == null) return;
		m.MateIs(n);
		m.leader = pmo;
		m.hand = self;
		m.angle = pmo.angle;
		m.PlaceNear(pmo.pos, pmo.angle + (n == 1 ? 60.0 : -60.0));
		m.SpawnTeleportFog(m.pos, false, false);
		mates.Push(m);
		if (Debug()) Console.Printf("RSQCO SQUAD marine %d tic %d", n, level.maptime);
	}
}

// ---- the floor of the Break Room, for lounge.zs (here, because the handler must be read before it is added to)
extend class RSQCO_Handler
{
	transient RSQCO_Floor plan;
	// (a marine asks for it while he is in the room)
	RSQCO_Floor FloorPlan(Actor a)
	{
		if (plan == null) plan = RSQCO_Floor.Begin(a);
		// (a second late: RSQ Arcade Systems puts its tables down in the room's 6th tic (toys.zs), and he had felt the floor under the air hockey by then. His way led through
		// the table and he stood against it for 900 tics: play6, 2026-12-25)
		if (!plan.done && level.maptime >= plan.feelAt) plan.Feel(a);
		return plan;
	}
}

// ONE BEHIND ANOTHER (launch squad3, 2026-12-25, MAP13: you ran, and the three of them came after you on the same spot, one inside another).
// A marine who walks where one of a lower number walks lets him go ahead.
extend class RSQCO_Marine
{
	const MT_FILE = 44.0;           // closer than this he slows down
	bool MateAhead()
	{
		if (mate == 0 || hand == null) return false;
		for (int i = -1; i < hand.mates.Size(); i++)
		{
			RSQCO_Marine o = i < 0 ? hand.marine : hand.mates[i];
			if (o == null || o.mate >= mate || o.isDown || o.vel.xy.Length() < 2.0) continue;
			if (Distance2D(o) < MT_FILE && abs(o.pos.z - pos.z) < 48.0) return true;
		}
		return false;
	}
}

// ...and two who have come to stand on one spot step apart: the one with the higher number, a little each tic, where there is floor for it
extend class RSQCO_Handler
{
	const EL_ROOM = 34.0;           // from middle to middle
	const EL_STEP = 2.5;
	int nElbow;
	void Elbow()
	{
		for (int i = 0; i < mates.Size(); i++)
		{
			let m = mates[i];
			if (m == null || m.isDown || !m.OnFloor() || m.OnRest() || m.Lounging() || m.sqKneel > 0 || m.hookPhase != 0 || m.hkkPhase != 0 || m.mantleTics > 0 || (m.body != null && m.body.shotOn)) continue;
			for (int j = -1; j < mates.Size(); j++)
			{
				RSQCO_Marine o = j < 0 ? marine : mates[j];
				if (o == null || o.mate >= m.mate || o.isDown || o.sqKneel > 0 || abs(o.pos.z - m.pos.z) > 48.0) continue;
				Vector2 d = m.pos.xy - o.pos.xy;
				double far = d.Length();
				if (far >= EL_ROOM) continue;
				// away from him; on the very same spot, each to a side of his own
				if (far < 1.0) { double a = o.angle + (m.mate == 1 ? 90.0 : -90.0); d = (cos(a), sin(a)); } else d /= far;
				for (int k = 0; k < 3; k++)
				{
					Vector2 way = k == 0 ? d : k == 1 ? (-d.y, d.x) : (d.y, -d.x);
					if (!m.WsWay(m.pos.xy, m.pos.z, m.pos.xy + way * 24.0) || m.InYourFire(m.pos.xy + way * 16.0)) continue;
					if (m.TryMove(m.pos.xy + way * EL_STEP, 0)) { nElbow++; break; }
				}
				break;
			}
		}
	}
}
