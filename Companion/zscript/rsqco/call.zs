// RSQ Companion: HE CALLS A TARGET (work order R5 and E2: "a pulse in your controller when he goes down or calls a target").
// A monster is coming for you from where you are not looking, and he can see it. He tells you three ways at once:
//   his gun     he takes it as his own target, so his laser is on it (not over a monster you gave him with That One)
//   an arrow    at the edge of your view, pointing at it, in his laser's colour: RSQ SlowMo's own edge arrow, asked by name
//               ("arrow.add"; it shows only while the monster is more than 75 degrees off your view, its rule), for CALL_HOLD tics
//   your hand   two knocks in the controller on the side it comes from (pulse.zs; Controller Pulse)
// Nothing is drawn or said by this pack. "Not looking" is SlowMo's own 75 degrees. One call every CALL_EVERY tics at most,
// and the same monster not again for CALL_AGAIN. Switch: He Calls Targets (rsqco_call). The numbers are this lane's own.
extend class RSQCO_Marine
{
	const CALL_FAR = 900.0;         // it is this near to you
	const CALL_OFF = 75.0;          // degrees off where you face
	// CALL_EVERY (a setting now: tune.zs) was 210;         // tics between two calls
	const CALL_AGAIN = 1050;        // tics before the same monster is called again
	const CALL_HOLD = 105;          // tics the arrow stands

	Actor clWho;                    // the arrow that stands is on this one
	int clEnd, clNext, nCall;
	Array<Actor> clSaid;
	Array<int> clWhen;
	transient CVar cvCall;

	bool CallOn()
	{
		if (cvCall == null) cvCall = CVar.FindCVar("rsqco_call");
		return cvCall == null || cvCall.GetBool();
	}

	void CallDone()
	{
		Service sm = RSQCO_Series.Ask("RSQSM_Service");
		if (sm != null && clWho != null) sm.GetInt("arrow.clear", "companion.call", 0, 0, clWho);
		clWho = null;
	}

	// which controller is on that side of you: 1 the main hand's, 2 the other's
	int CallSide(Actor mo)
	{
		bool onLeft = leader.DeltaAngle(leader.angle, leader.AngleTo(mo)) > 0;
		Vector2 across = leader.OffhandPos.xy - leader.AttackPos.xy;
		bool offLeft = across.x * cos(leader.angle + 90) + across.y * sin(leader.angle + 90) > 0;
		return onLeft == offLeft ? 2 : 1;
	}

	// once a tic (marine.zs Tick)
	void CallTick()
	{
		int now = level.maptime;
		if (clWho != null && (now >= clEnd || !Hostile(clWho))) CallDone();
		if (now < clNext || ((now + born) & 15) != 5) return;
		if (leader == null || leader.health <= 0 || isDown || holdFire || NotYours() || !CallOn()) return;
		if (level.MapName.Left(5) ~== "RSQAR") return;          // the break room: no fight there
		for (int i = clSaid.Size() - 1; i >= 0; i--) if (clSaid[i] == null || now - clWhen[i] > CALL_AGAIN) { clSaid.Delete(i); clWhen.Delete(i); }
		if (hand == null) return;
		Array<Actor> about;
		hand.MobsBy(leader, CALL_FAR, about);                   // (handler.zs)
		Actor best = null;
		double near = CALL_FAR;
		for (int n = 0; n < about.Size(); n++)
		{
			Actor mo = about[n];
			if (mo == null || mo.target != leader || !Hostile(mo)) continue;
			double far = leader.Distance3D(mo);
			if (far >= near || abs(leader.DeltaAngle(leader.angle, leader.AngleTo(mo))) < CALL_OFF) continue;
			if (clSaid.Find(mo) != clSaid.Size() || TandemHeld(mo) || !CheckSight(mo) || !BnMay(BNA_POINT, mo)) continue;
			best = mo; near = far;
		}
		if (best == null) return;
		clNext = now + (BrainOn() ? CALL_EVERY * 2 : CALL_EVERY);               // (12 s: a warning that comes too often is not heard)
		clSaid.Push(best); clWhen.Push(now);
		if (thatFoe == null) { foe = best; foeSeen = now; foeAt = best.pos; }
		CallDone();
		Service sm = RSQCO_Series.Ask("RSQSM_Service");
		int shown = sm != null ? sm.GetInt("arrow.add", "companion.call", LASER_COLOUR, 1.0, best) : 0;
		clWho = best; clEnd = now + CALL_HOLD;
		PulseAsk(2, CallSide(best));
		SgRest(best);                                           // (his laser on it a second before he fires: signals.zs)
		nCall++;
		Say(String.Format("CALLS %s, %d from you and %d degrees off your view: arrow %d", best.GetClassName(), near, abs(leader.DeltaAngle(leader.angle, leader.AngleTo(best))), shown));
	}
}
