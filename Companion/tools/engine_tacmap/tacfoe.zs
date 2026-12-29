// [TACMAP] LEGS FOR A MONSTER THAT IS MOVED BY ITS OWN SCRIPT.
//
// A monster that walks with A_Chase needs none of this: the server's sv_tacfoes does it for him (src/playsim/p_enemy.cpp). One whose
// states or Tick move him can have the same from here. It asks for the way, asks again when the goal has moved and now and then besides,
// and says where to head now. It moves nobody.
//
//   TacFoe legs;
//   ...
//   if (!legs) legs = TacFoe.Create(self);
//   Vector3 head; bool known;
//   [head, known] = legs.Toward(target.pos);			// every tic he is on his way
//   if (known) ... walk to head					// not known: no map yet, no answer yet, or no way. Do as you did without
//   if (legs.kind == TacMap.DOOR) ...					// how one gets to that point, and the line that works it (-1 none)
//
// Every machine of a netgame must call it on the same tics, as with anything that moves an actor.
class TacFoe play
{
	Actor who;
	int team;								// his friends' number, 0 none
	int mood;								// TacMap.EMood
	double climb, gap;						// the highest ledge he gets up and the widest gap he jumps
	double reach;							// how near is near enough for him to go on to the next point

	int kind, line;							// of the point he is heading for

	// Tickets do not outlive a load, so they are not saved. One more than the ticket: 0 is none.
	private transient int have, asked;
	private transient int step, lastAsk, nextAsk;
	private transient Vector3 goal;

	static TacFoe Create(Actor who, int team = 0, int mood = 0, double climb = 0, double gap = 0)
	{
		let f = new("TacFoe");
		f.who = who; f.team = team; f.mood = mood; f.climb = climb; f.gap = gap;
		f.reach = 16; f.line = -1;
		return f;
	}

	void Halt()
	{
		if (have) TacMap.DropWay(have - 1);
		if (asked) TacMap.DropWay(asked - 1);
		have = asked = step = 0;
	}

	Vector3, bool Toward(Vector3 to)
	{
		kind = TacMap.WALK; line = -1;
		if (!who) return to, false;
		TacMap.Want();
		if (!TacMap.Ready()) { Halt(); return to, false; }

		if (asked)
		{
			int s = TacMap.WayState(asked - 1);
			if (s == TacMap.FOUND)
			{
				if (have) TacMap.DropWay(have - 1);
				have = asked; asked = 0; step = 0;
			}
			else if (s != TacMap.WORKING)
			{
				TacMap.DropWay(asked - 1);
				asked = 0;
				nextAsk = level.maptime + 5 * TICRATE;		// the same question would get the same answer
			}
		}
		if (have && TacMap.WayState(have - 1) != TacMap.FOUND) have = 0;

		double far = Level.Vec3Diff(goal, to).Length();
		// Every ten seconds in any case: the ground may have changed under an old way.
		bool stale = !have || far > 96 || level.maptime - lastAsk > 10 * TICRATE;
		if (stale && !asked && level.maptime >= nextAsk)
		{
			int t = TacMap.AskWay(who, to, mood, team, climb, gap);
			asked = t + 1;									// -1: too many are waiting
			goal = to; lastAsk = level.maptime;
			nextAsk = level.maptime + TICRATE;
		}
		if (!have) return to, false;

		int n = TacMap.WaySteps(have - 1);
		while (step < n)
		{
			Vector3 at; int k, l;
			[at, k, l] = TacMap.WayStep(have - 1, step);
			Vector3 off = Level.Vec3Diff(who.pos, at);
			if (k == TacMap.TELE && l >= 0 && l < Level.Lines.Size() && (off.xy.Length() > reach + 64 || abs(off.z) > 64))
			{
				// `at` is where he comes out. He has to walk over the line, from its front, which is on its right hand
				let ln = Level.Lines[l];			// (not "Line": this class has a field of that name)
				Vector2 d = ln.delta, v = ln.v1.p;
				double len = d.Length();
				if (len > 0)
				{
					double t = clamp(((who.pos.x - v.x) * d.x + (who.pos.y - v.y) * d.y) / (len * len), 0.2, 0.8);
					kind = k; line = l;
					return (v.x + d.x * t - d.y / len * 48, v.y + d.y * t + d.x / len * 48, who.pos.z), true;
				}
			}
			if (off.xy.Length() > reach || abs(off.z) > 48)
			{
				kind = k; line = l;
				return at, true;
			}
			step++;
		}
		// At the end of it. If that is not there, it was as near as he gets
		Halt();
		return to, false;
	}
}
