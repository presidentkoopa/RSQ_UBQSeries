// DOORS LIFTED BY HAND (the owner, 2026-10-26: "we grab a door and lift it open...
// unlock door speed to be equal to the speed we use to lift it"). Moved here from
// RSQ_TacticalRig on 10-27 (the owner: "door manipulation stuff has to go into the
// DistanceGrab repo"); the grab's own grip takes hold now.
//
// THE DOOR SOUNDS AS FAST AS YOU LIFT IT (the owner, 10-27: "frequency modulate the door
// sound so it plays as fast as we open it until it triggers the open"). While a hand holds
// a door, the door's own opening sound plays at the door, its pitch following how fast the
// ceiling is rising against the door's normal speed and its volume falling away when the
// hand stops. Let go past the commit point and the door's own special takes over, with
// its own sound, as before.
//
// Put a hand flat on a door and take hold -- the grip, Use, or a palm turned out
// against it -- then lift. The door's ceiling follows your hand up at your hand's
// speed (capped, so a flick cannot throw it open, and wider doors are heavier).
// Keep holding until it is open far enough to mean it: let go past the commit point
// and the door finishes opening by its own special (so it waits and closes as that
// door always did, and keys are honoured); let go before it and the door drops shut.
//
// WHAT THE ENGINE GIVES, checked in the qzd17.3 source: Sector.MoveCeiling (moves a
// ceiling toward a height at a speed), Sector.ceilingdata (a door already moving),
// Line.Activate and Level.ExecuteSpecial (the door's own behaviour), Actor.CheckKeys.
//
// SCOPE, v1: manual doors (a door special with tag 0 -- Doom's ordinary doors),
// taken from their front face, and not while the door is already moving.
//
// NETPLAY: the hand exists on one machine, so that machine sends the grab, the lift
// height and the release as events; every machine moves the same ceiling the same way.

class RSQDG_Door : EventHandler
{
	const TOUCH = 7.0;          // map units from the hand to the door face
	const LIFT_CAP = 4.0;       // x the door's own speed
	// SMOOTHER, AND BIG DOORS FROM A CHAIR (owner 2026-11-23: "grabbing and lifting doors needs to be smoother. sometimes i
	// play seated and big doors only lift a little. i'd love for the whole thing to be just... smoother"):
	//   the door eases to the hand (a share of the gap a tic, EASE) instead of chasing it at a flat speed and stopping dead;
	//   the hand lift that reaches the commit point is the same for every door (Door Reach, rsqdg_door_reach metres), so a
	//   tall door no longer needs a long arm: its gain grows with its travel (never under Door Lift Gain);
	//   a quick upward throw of the hand on letting go (FLICK_MS) finishes a door from FLICK_COMMIT open;
	//   width makes a door heavier by at most half (0.6 to 1.5 x the cap; it was 0.4).
	const EASE = 0.35;          // share of the gap closed a tic
	const EASE_MIN = 0.4;       // map units a tic at the least, so the last bit is not a crawl
	const FLICK_MS = 1.2;       // m/s upward over the last FLICK_TICS tics
	const FLICK_TICS = 3;
	const FLICK_COMMIT = 0.15;  // open share a flick finishes from

	// ---- synced: one held door per player -------------------------------------------
	int    dLine[MAXPLAYERS];   // line index, -1 none
	double dTarget[MAXPLAYERS];
	double dTop[MAXPLAYERS], dFloor[MAXPLAYERS], dSpeed[MAXPLAYERS];

	// ---- local (console player) ----------------------------------------------------
	private transient int    held[2];      // line index the hand holds, -1 none
	private transient double grabZ[2], startCeil[2], lastSent[2];
	private transient double gainH[2];               // this hold's door travel per unit of hand travel
	private transient double handZ[2 * 8];           // the hand's last heights (FLICK_TICS + a few), for the flick
	private transient int handAt[2];
	private transient bool   pressWas[2], confirmed[2];
	private transient int    pendT[2], tried[2];
	private transient int    buzzT;
	private transient bool   onFace[2];
	private transient int    swTried[2];   // the switch line this palm already flipped, until it leaves it

	// ---- the door's voice: synced state, local sound ---------------------------------
	double dLast[MAXPLAYERS];             // the ceiling a tic ago, to read the lift's speed
	transient RSQDG_DoorVoice voiceOf[MAXPLAYERS];

	// A hand on a door face, not yet holding: the grab's press is the door's, not a lock
	// (grab.zs asks). The console player's hand only, as every hand read is.
	bool Touching(int h) const { return (h == 0 || h == 1) && onFace[h]; }

	static RSQDG_Door Get() { return RSQDG_Door(RSQDG_CvKeep.Handler("RSQDG_Door")); }
	bool Holding(int h) const { return (h == 0 || h == 1) && held[h] >= 0; }

	// OnRegister also runs when a save is loaded, AFTER the synced fields are read
	// back (p_saveg.cpp), and a level's handlers get no WorldLoaded on a load
	// (events.cpp skips them), so the load is noticed here and handled on the first tic.
	private transient bool afterLoad;

	override void OnRegister()
	{
		held[0] = -1; held[1] = -1; tried[0] = -1; tried[1] = -1;
		swTried[0] = -1; swTried[1] = -1;
		afterLoad = true;
	}

	override void WorldLoaded(WorldEvent e)
	{
		afterLoad = false;      // a new level, not a load
		for (int i = 0; i < MAXPLAYERS; i++) dLine[i] = -1;
	}

	// A save taken mid-lift: the hand that held the door is not in the save, so the
	// door is let go as if released (it finishes or drops by the same rule).
	private void ReleaseAfterLoad()
	{
		// A door voice saved mid-lift keeps looping with nothing pointing at it (the pointer is
		// transient; the runtime audit, 10-27): find them and stop them.
		let vit = ThinkerIterator.Create("RSQDG_DoorVoice");
		Actor dv;
		while (dv = Actor(vit.Next())) { dv.A_StopSound(CHAN_BODY); dv.Destroy(); }
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (dLine[i] < 0) continue;
			int li = dLine[i];
			if (playeringame[i] && players[i].mo && li < Level.Lines.Size())
				Release(i, players[i].mo, Level.Lines[li]);
			dLine[i] = -1;
		}
	}

	static bool IsDoorSpecial(int sp)
	{
		return sp == 11 || sp == 12 || sp == 13 || sp == 202;   // Door_Open, Door_Raise, Door_LockedRaise, Generic_Door
	}

	static int LockOf(Line l)
	{
		if (l.special == 13) return l.args[3];
		if (l.special == 202) return l.args[4];
		return l.locknumber;
	}

	// Speed in map units per tic: the special's own (eighths of a unit per tic).
	static double SpeedOf(Line l)
	{
		int s = l.args[1];
		return s > 0 ? s / 8.0 : 2.0;
	}

	static Vector2 Mid(Line l) { return l.v1.p + l.delta * 0.5; }

	// The door face a hand is on: a manual door line within TOUCH of the hand, the
	// hand on its front side and inside the doorway's height.
	static Line FindDoor(PlayerPawn pmo, Vector3 hand)
	{
		let it = BlockLinesIterator.CreateFromPos(hand, 8, TOUCH * 2);
		Line best = null;
		double bestD = TOUCH;
		while (it.Next())
		{
			Line l = it.CurLine;
			if (!l || !IsDoorSpecial(l.special) || l.args[0] != 0 || !l.backsector) continue;
			if (Level.PointOnLineSide(hand.xy, l) != 0) continue;   // the front face only
			// distance from the hand to the segment, in 2D
			Vector2 a = l.v1.p, d = l.delta;
			double len2 = d dot d;
			if (len2 < 1) continue;
			double t = clamp(((hand.xy - a) dot d) / len2, 0.0, 1.0);
			double dist = (hand.xy - (a + d * t)).Length();
			if (dist < bestD) { bestD = dist; best = l; }
		}
		return best;
	}

	// ---- the local loop ----------------------------------------------------------------
	override void WorldTick()
	{
		if (afterLoad) { afterLoad = false; ReleaseAfterLoad(); }
		ApplyAll();

		let p = players[consoleplayer];
		if (!p || !p.mo || p.mo.health <= 0) return;
		let pmo = p.mo;
		// DISTANCE GRAB OFF IS DOORS AND SWITCHES OFF TOO (owner 2026-12-07): the row's tip, "the whole distance grab".
		// A door a hand holds is let go as a release (it finishes or drops by the same rule).
		if (!RSQDG_Reach.Flag("rsqdg_on", p, true))
		{
			for (int h = 0; h < 2; h++)
			{
				if (held[h] >= 0) EventHandler.SendNetworkEvent("rsqdg_doorrel", held[h], 0, h);
				held[h] = -1; onFace[h] = false; pressWas[h] = false; tried[h] = -1; swTried[h] = -1;
			}
			return;
		}
		if (!RSQDG_Reach.Flag("rsqdg_door", p, true))
		{
			// doors off is not switches off
			for (int h = 0; h < 2; h++)
			{
				onFace[h] = false;
				PalmSwitch(pmo, p, h, RSQDG_Reach.Palm(pmo, h), RigRegion(pmo, h) >= 0);
			}
			return;
		}
		int n = consoleplayer;

		bool useDown = (p.cmd.buttons & BT_USE) != 0;
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp = RSQDG_Reach.Palm(pmo, h);
			// Grip Takes Door is the grip key only (owner 2026-12-07): a palm turned out is Palm Takes Door's
			bool grip = RSQDG_Reach.Flag("rsqdg_door_grip", p, true) && RSQDG_Near.IsGripDown(h);
			bool use = RSQDG_Reach.Flag("rsqdg_door_use", p, true) && useDown;
			bool palm = RSQDG_Reach.Flag("rsqdg_door_palm", p, true) && PalmOut(pmo, h);
			bool pressing = grip || use || palm;
			// A hand inside a Tactical Rig holster is reaching for a weapon, not a door: it
			// never STARTS a hold there (a held door is not dropped by drifting into one).
			// Asked of the rig by name; no rig, no holsters.
			bool inRegion = RigRegion(pmo, h) >= 0;
			onFace[h] = held[h] < 0 && FindDoor(pmo, hp) != null && !inRegion;

			if (!pressing) tried[h] = -1;
			if (held[h] < 0)
			{
				bool start = pressing && !pressWas[h] && !inRegion;
				// a palm turned out against the door takes hold the moment it touches
				bool palmTouch = !start && palm && !inRegion;
				if (start || palmTouch)
				{
					Line l = FindDoor(pmo, hp);
					// a door that refused this hand (locked, already moving) is not asked
					// again every tic while a palm stays on it; a fresh press asks again
					if (l && palmTouch && l.Index() == tried[h]) l = null;
					if (l && dLine[n] < 0)
					{
						EventHandler.SendNetworkEvent("rsqdg_doorgrab", l.Index());
						held[h] = l.Index();
						confirmed[h] = false;
						pendT[h] = 0;
						grabZ[h] = hp.z;
						startCeil[h] = l.backsector.ceilingplane.ZatPoint(Mid(l));
						lastSent[h] = startCeil[h];
						gainH[h] = GainFor(p, l);
					}
				}
			}
			else
			{
				bool mine = dLine[n] == held[h];
				if (mine && !confirmed[h])
				{
					// the grab arrived (in netplay a few tics after it was sent)
					confirmed[h] = true;
					Line l = Level.Lines[held[h]];
					startCeil[h] = l.backsector.ceilingplane.ZatPoint(Mid(l));
					lastSent[h] = startCeil[h];
					grabZ[h] = hp.z;
					Feel(h, RSQDG_Feel.PRI_LOCK);
				}
				if (!pressing)
				{
					// sent even before the grab is confirmed: events arrive in order, and
					// the release only acts on the door this player holds
					EventHandler.SendNetworkEvent("rsqdg_doorrel", held[h], Flicked(h) ? 1 : 0, h);   // the hand rides along: held[h] is -1 by the time it is run
					held[h] = -1;
				}
				else if (!mine)
				{
					// refused, or taken from us (another mover, death): let it be
					if (confirmed[h] || ++pendT[h] > 35) { tried[h] = held[h]; held[h] = -1; }
				}
				else
				{
					double target = startCeil[h] + (hp.z - grabZ[h]) * (gainH[h] > 0 ? gainH[h] : RSQDG_Reach.Num("rsqdg_door_gain", p, 2.5));
					if (abs(target - lastSent[h]) >= 0.25)
					{
						EventHandler.SendNetworkEvent("rsqdg_doorlift", held[h], int(target * 8));
						lastSent[h] = target;
					}
					// The rumble rises as the door opens.
					Line l = Level.Lines[held[h]];
					double cur = l.backsector.ceilingplane.ZatPoint(Mid(l));
					double frac = dTop[n] > dFloor[n] ? clamp((cur - dFloor[n]) / (dTop[n] - dFloor[n]), 0.0, 1.0) : 0;
					if (++buzzT % (frac > 0.5 ? 3 : 6) == 0) Feel(h, RSQDG_Feel.PRI_RAMP);
				}
			}
			pressWas[h] = pressing;
			handAt[h] = (handAt[h] + 1) % 8;
			handZ[h * 8 + handAt[h]] = hp.z;
			PalmSwitch(pmo, p, h, hp, inRegion);
		}
	}

	// THIS DOOR'S GAIN: Door Lift Gain, or more for a tall door, so Door Reach metres of lift reach its commit point
	static double GainFor(PlayerInfo p, Line l)
	{
		double g = RSQDG_Reach.Num("rsqdg_door_gain", p, 2.5);
		Sector sec = l ? l.backsector : null;
		if (!sec) return g;
		double top;
		Vertex vv;
		[top, vv] = sec.FindLowestCeilingSurrounding();
		double travel = (top - 4) - sec.floorplane.ZatPoint(Mid(l));
		double reachM = clamp(RSQDG_Reach.Num("rsqdg_door_reach", p, 0.22), 0.08, 1.0);
		double handU = RSQDG_Reach.MetresToUnits(reachM) / RSQDG_Reach.PIXELSTRETCH;   // a height in map units
		double commit = RSQDG_Reach.Num("rsqdg_door_commit", p, 0.4);
		if (travel <= 0 || handU <= 0) return g;
		return max(g, travel * commit / handU);
	}

	// the hand thrown upward as it lets go: FLICK_MS or more over the last FLICK_TICS tics
	bool Flicked(int h) const
	{
		int now = handAt[h], then = (handAt[h] - FLICK_TICS + 8) % 8;
		double up = (handZ[h * 8 + now] - handZ[h * 8 + then]) * RSQDG_Reach.PIXELSTRETCH / RSQDG_Reach.UNITS_PER_METRE_XY;
		return up / (FLICK_TICS / 35.0) >= FLICK_MS;
	}

	// ---- SWITCHES BY PALM (owner pick 21, 2026-10-31) ------------------------------------------
	//
	// Lay a palm on a switch and it flips, the way a palm on a door takes hold of it. surveys/06_GRAB_INTERACTION.md
	// §4.7: there is no force input to a line, only its activation, and `Line.Activate(actor, side, SPAC_Use)`
	// (mapdata.zs:239 -> p_spec.cpp:218-225) is the "my hand touched the switch" primitive -- the line's own special
	// run through the engine's own P_ActivateLine, so the key check and its locked message, the switch texture's
	// flip and its sound, a one-shot switch clearing its special, and WorldLinePreActivated/WorldLineActivated for any
	// mod that listens all happen exactly as for a Use press. Nothing about the line is decided here.
	//
	// WHAT COUNTS: a line with a special a player can Use (SPAC_Use or SPAC_UseThrough), the palm on its front face
	// within TOUCH, between the floor and ceiling in front of it, palm turned out (the grab's own pose, as the door
	// reads it), the hand not holding anything and not in a holster. A manual door (a door special, tag 0) is the
	// door lift's and is skipped. ONCE PER TOUCH: the palm must leave the line before it flips it again, so a palm
	// resting on a repeatable switch is not a switch pressed at 35 Hz.
	static Line FindSwitch(Vector3 hand)
	{
		let it = BlockLinesIterator.CreateFromPos(hand, 8, TOUCH * 2);
		Line best = null;
		double bestD = TOUCH;
		while (it.Next())
		{
			Line l = it.CurLine;
			if (!l || l.special == 0 || !(l.activation & (SPAC_Use | SPAC_UseThrough))) continue;
			if (IsDoorSpecial(l.special) && l.args[0] == 0 && l.backsector) continue;   // the door lift's
			if (Level.PointOnLineSide(hand.xy, l) != 0 || !l.frontsector) continue;    // the front face only
			Vector2 a = l.v1.p, d = l.delta;
			double len2 = d dot d;
			if (len2 < 1) continue;
			double t = clamp(((hand.xy - a) dot d) / len2, 0.0, 1.0);
			Vector2 at = a + d * t;
			double dist = (hand.xy - at).Length();
			if (dist >= bestD) continue;
			if (hand.z < l.frontsector.floorplane.ZatPoint(at) || hand.z > l.frontsector.ceilingplane.ZatPoint(at)) continue;
			bestD = dist;
			best = l;
		}
		return best;
	}

	private void PalmSwitch(PlayerPawn pmo, PlayerInfo p, int h, Vector3 hp, bool inRegion)
	{
		if (!RSQDG_Reach.Flag("rsqdg_palm_switch", p, true)) { swTried[h] = -1; return; }
		let hold = RSQDG_Hold.Get();
		Line l = (held[h] < 0 && !onFace[h] && !inRegion && !(hold && hold.HandIsFull(h)) && PalmOut(pmo, h)) ? FindSwitch(hp) : null;
		if (!l) { swTried[h] = -1; return; }
		if (l.Index() == swTried[h]) return;
		swTried[h] = l.Index();
		EventHandler.SendNetworkEvent("rsqdg_switch", l.Index(), h);
	}

	// The palm turned out, the grab's own convention (rsqdg_palm_roll / _tol when the
	// grab is loaded, the same defaults when not).
	static bool PalmOut(PlayerPawn pmo, int h)
	{
		double roll = (h == 0) ? pmo.AttackRoll : pmo.OffhandRoll;
		roll = roll - floor((roll + 180.0) / 360.0) * 360.0;
		let p = pmo.player;
		double tgt = RSQDG_Reach.Num("rsqdg_palm_roll", p, 90.0);
		double tol = RSQDG_Reach.Num("rsqdg_palm_tol", p, 30.0);
		return abs(abs(roll) - tgt) <= tol;
	}

	// ---- every machine ----------------------------------------------------------------
	override void NetworkProcess(ConsoleEvent e)
	{
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let pmo = players[n].mo;
		if (!pmo) return;
		int li = e.Args[0];
		if (li < 0 || li >= Level.Lines.Size()) return;
		Line l = Level.Lines[li];
		if (e.Name == "rsqdg_switch")
		{
			// every machine runs the line's own special, as a Use press would (PalmSwitch above)
			if (l.special == 0 || !(l.activation & (SPAC_Use | SPAC_UseThrough))) return;
			int sp = l.special;
			bool ok = l.Activate(pmo, 0, (l.activation & SPAC_Use) ? SPAC_Use : SPAC_UseThrough);
			if (RSQDG_Reach.Flag("rsqdg_debug", players[n], false))
				Console.Printf("[RSQDG] hand %d: palm on switch line %d (special %d): %s", e.Args[1], li, sp, ok ? "flipped" : "refused");
			if (ok && n == consoleplayer) Feel(e.Args[1], RSQDG_Feel.PRI_CATCH);
			return;
		}
		if (e.Name == "rsqdg_doorgrab") Grab(n, pmo, l);
		else if (e.Name == "rsqdg_doorlift") { if (dLine[n] == li) dTarget[n] = e.Args[1] / 8.0; }
		else if (e.Name == "rsqdg_doorrel") { if (dLine[n] == li) Release(n, pmo, l, e.Args[1] != 0, e.Args[2] == 1 ? 1 : 0); }
	}

	private void Grab(int n, PlayerPawn pmo, Line l)
	{
		if (!IsDoorSpecial(l.special) || l.args[0] != 0 || !l.backsector) return;
		Sector sec = l.backsector;
		// One hand on a door at a time: another player already lifting this door's
		// sector (through this line or another) keeps it.
		for (int i = 0; i < MAXPLAYERS; i++)
			if (i != n && dLine[i] >= 0 && Level.Lines[dLine[i]].backsector == sec) return;
		int lock = LockOf(l);
		if (lock > 0 && !pmo.CheckKeys(lock, false)) return;  // the normal locked message
		if (sec.ceilingdata && !TakeOver(sec, l)) return;    // already moving: not ours to take
		double top;
		Vertex vv;
		[top, vv] = sec.FindLowestCeilingSurrounding();
		dTop[n] = top - 4;
		dFloor[n] = sec.floorplane.ZatPoint(Mid(l));
		dTarget[n] = sec.ceilingplane.ZatPoint(Mid(l));
		// Heavier when wider: a 64-unit door at the plain cap, a 128-unit one at half.
		double len = l.delta.Length();
		dSpeed[n] = SpeedOf(l) * LIFT_CAP * clamp(64.0 / max(len, 1.0), 0.6, 1.5);
		dLine[n] = l.Index();
		dLast[n] = dTarget[n];
		Voice(n, l, 0, false);
	}

	// Use is also the engine's own "open this door", and the player's think runs
	// before this handler hears of the grab, so a Use press on a door has always just
	// started it opening. A door that only began rising in the last few tics is taken
	// over: its mover is stopped and the hand has it. Anything further along is left.
	static bool TakeOver(Sector sec, Line l)
	{
		let d = Door(sec.ceilingdata);
		if (!d || d.m_Direction != Door.dirUp) return false;
		double cur = sec.ceilingplane.ZatPoint(Mid(l));
		double flo = sec.floorplane.ZatPoint(Mid(l));
		if (cur - flo > d.m_Speed * 6 + 1) return false;
		d.Destroy();
		sec.StopSoundSequence(CHAN_AUTO);    // destroying the mover leaves its sound playing
		return sec.ceilingdata == null;
	}

	private void Release(int n, PlayerPawn pmo, Line l, bool flick = false, int hand = 0)
	{
		dLine[n] = -1;
		Hush(n);
		Sector sec = l.backsector;
		if (!sec) return;
		double cur = sec.ceilingplane.ZatPoint(Mid(l));
		double frac = dTop[n] > dFloor[n] ? (cur - dFloor[n]) / (dTop[n] - dFloor[n]) : 0;
		double commit = RSQDG_Reach.Num("rsqdg_door_commit", players[n], 0.4);
		if (flick) commit = min(commit, FLICK_COMMIT);     // thrown up as it let go: it finishes from a little open
		if (frac >= commit && IsDoorSpecial(l.special))
		{
			// The door's own special finishes it: it opens the rest of the way at its
			// own speed, waits, and closes as it always did.
			l.Activate(pmo, 0, SPAC_Use);
			if (n == consoleplayer) Feel(hand, RSQDG_Feel.PRI_CATCH);   // the hand that held it (sent with the release: held[] is cleared the tic it is sent)
		}
		else if (cur > dFloor[n] + 0.5)
		{
			// Not far enough: it drops shut (Door_Close on this line's door).
			Level.ExecuteSpecial(10, pmo, l, false, 0, int(SpeedOf(l) * 8));
		}
	}

	// Move every held door toward its hand's height, at most its capped speed a tic.
	private void ApplyAll()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (dLine[n] < 0) continue;
			Line l = Level.Lines[dLine[n]];
			if (!playeringame[n] || !players[n].mo || players[n].mo.health <= 0)
			{
				// The holder is gone: the door drops shut (never left hanging with no mover).
				dLine[n] = -1;
				Hush(n);
				Sector bs = l.backsector;
				if (bs && !bs.ceilingdata && bs.ceilingplane.ZatPoint(Mid(l)) > dFloor[n] + 0.5)
					Level.ExecuteSpecial(10, players[n].mo, l, false, 0, int(SpeedOf(l) * 8));
				continue;
			}
			Sector sec = l.backsector;
			if (!sec || sec.ceilingdata) { dLine[n] = -1; Hush(n); continue; }   // something else took it
			double cur = sec.ceilingplane.ZatPoint(Mid(l));
			Voice(n, l, cur - dLast[n], true);
			dLast[n] = cur;
			double dest = clamp(dTarget[n], dFloor[n], dTop[n]);
			double diff = dest - cur;
			if (abs(diff) < 0.05) continue;
			// eased: a share of the gap a tic, at least EASE_MIN, never past the door's cap (owner 11-23, "smoother")
			double sp = min(abs(diff), min(dSpeed[n], max(abs(diff) * EASE, EASE_MIN)));
			sec.MoveCeiling(sp, dest, -1, diff > 0 ? 1 : -1, false);
		}
	}
	// THE VOICE: the door's own opening sound, looped at the door while a hand holds it.
	// Pitch = how fast it is rising against the door's own speed (0.4 to 2.0); volume falls
	// to nothing when it is not rising, so a held still door is silent and a door let back
	// down is the close's own sound.
	private void Voice(int n, Line l, double rise, bool live)
	{
		Vector2 m = Mid(l);
		Sector sec = l.backsector;
		if (!sec) return;
		double z = (sec.floorplane.ZatPoint(m) + sec.ceilingplane.ZatPoint(m)) * 0.5;
		if (!voiceOf[n])
		{
			voiceOf[n] = RSQDG_DoorVoice(Actor.Spawn("RSQDG_DoorVoice", (m, z)));
			if (!voiceOf[n]) return;
			voiceOf[n].snd = SpeedOf(l) >= 8.0 ? "doors/dr2_open" : "doors/dr1_open";
			voiceOf[n].A_StartSound(voiceOf[n].snd, CHAN_BODY, CHANF_LOOPING, 0.0);
			voiceOf[n].vol = 0;
		}
		let v = voiceOf[n];
		v.SetOrigin((m, z), true);
		if (!live) return;
		double norm = max(SpeedOf(l), 0.5);
		double up = max(rise, 0.0);
		double want = up > 0.05 ? clamp(0.35 + up / norm * 0.45, 0.0, 1.0) : 0.0;
		v.vol += (want - v.vol) * (want > v.vol ? 0.6 : 0.35);       // quick to sound, a breath to fade
		v.A_SoundVolume(CHAN_BODY, v.vol);
		if (up > 0.05) v.A_SoundPitch(CHAN_BODY, clamp(up / norm, 0.4, 2.0));
	}

	private void Hush(int n)
	{
		if (voiceOf[n]) { voiceOf[n].A_StopSound(CHAN_BODY); voiceOf[n].Destroy(); voiceOf[n] = null; }
	}

	static int RigRegion(PlayerPawn pmo, int h)
	{
		let it = RSQDG_Lookup.Find("RSQTR_RigService");
		Service s;
		while (s = it.Next())
		{
			int v = s.GetInt("rig.region", "", h, 0, pmo);
			if (v >= 0) return v;
		}
		return -1;
	}

	static void Feel(int h, int pri)
	{
		let f = RSQDG_Feel.Get();
		if (f) f.Pulse(h, pri);
	}
}

// The door's sound, at the door. Inert; one per player holding a door.
class RSQDG_DoorVoice : Actor
{
	Sound snd;
	double vol;
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		RenderStyle "None";
		Radius 1; Height 1;
	}
	States { Spawn: TNT1 A -1; Stop; }
}

// For RSQ_TacticalRig (found by name): "door.holding", intArg = hand -> 1 while that hand of
// the console player holds a door, else -1. The rig leaves a hand alone while it does.
class RSQDG_DoorService : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (!(request ~== "door.holding")) return -1;
		let d = RSQDG_Door.Get();
		return (d && d.Holding(intArg & 1)) ? 1 : -1;
	}
}
