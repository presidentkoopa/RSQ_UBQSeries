// DOORS AND SWITCHES BY HAND: the door lift below and the palm switch (PalmSwitch, moved from Distance Grab 2026-12-12).
//
// DOORS LIFTED BY HAND (the owner, 2026-10-26: "we grab a door and lift it open...
// unlock door speed to be equal to the speed we use to lift it"). Moved here from
// RSQ_TacticalRig on 10-27 (the owner: "door manipulation stuff has to go into the
// DistanceGrab repo"); the grab's own grip took hold.
//
// MOVED TO RSQ MELEE 2026-12-12 (owner decision: "door lift moves to RSQ Melee -- ONE copy, in Melee"). Until then the
// series carried four copies: RSQ Distance Grab's door.zs (this file's source), BD22 VR Reloaded's rsvr/door.zs, and the
// two weapon sets' generated basics (GNRC_Reloaded gnrcb/door.zs, WoS_Reloaded wosb/door.zs). Each was stripped; this is
// the one left. What it takes from each:
//   Distance Grab      everything below: the eased lift, Door Reach, the flick, the door's voice, the Use take-over,
//                      the save rule, holsters first, the keyring's events.
//   BD22 VR Reloaded   the door face looked up once a tic per hand (its performance pass, 2026-11-27).
//                      (Its rule that a hand holding a gun never takes a door was carried over on 12-12 and dropped the
//                      same day, owner: "any hand lifts" -- a gun hand, a fist or an empty hand lifts a door, as in
//                      Distance Grab.)
//   the weapon sets    nothing new: their copies were older pins of Distance Grab's (the fixes they carried, the right
//                      hand's tick on a release, are already in it).
// WHAT CHANGED IN THE MOVE: the hands are Melee's own reading (RSQML_Hands.Pos, through Melee's HandSync copy); the grip
// is read here from the grip keys (rsqml_keys_main / rsqml_keys_off, as Distance Grab read them), so Grip Takes Door no
// longer needs Distance Grab; the rumble is Melee's RSQ_Buzz. The handler is STATIC, as every Melee handler (a save made
// before Melee had doors still finds it): a lift saved mid-hold is let go on load from the door's voice, which is saved
// with the level and remembers its door (WorldLoaded / ReleaseSaved).
// THE OTHER MODS, BY NAME ONLY (every mod still loads alone):
//   RSQ Tactical Rig   a hand in a holster ("rig.region") never starts a hold; the Rig asks RSQML_DoorService
//                      "door.holding" (rig.busy), and its keyring drives a lift through rsqml_doorgrab / _doorlift /
//                      _doorrel and reads rsqml_door_gain.
//   RSQ Distance Grab  asks RSQML_DoorService "door.touching" / "door.holding": a hand on a door face does not walk-up
//                      grab, and its grip press is the door's. A hand Distance Grab carries with
//                      ("hold.full", RSQDG_ThrowService) is not a door hand. Its palm convention (rsqdg_palm_roll /
//                      _tol) is read when it is loaded; the same defaults when not.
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

class RSQML_Door : StaticEventHandler
{
	const TOUCH = 7.0;          // map units from the hand to the door face
	const LIFT_CAP = 4.0;       // x the door's own speed
	// SMOOTHER, AND BIG DOORS FROM A CHAIR (owner 2026-11-23: "grabbing and lifting doors needs to be smoother. sometimes i
	// play seated and big doors only lift a little. i'd love for the whole thing to be just... smoother"):
	//   the door eases to the hand (a share of the gap a tic, EASE) instead of chasing it at a flat speed and stopping dead;
	//   the hand lift that reaches the commit point is the same for every door (Door Reach, rsqml_door_reach metres), so a
	//   tall door no longer needs a long arm: its gain grows with its travel (never under Door Lift Gain);
	//   a quick upward throw of the hand on letting go (FLICK_MS) finishes a door from FLICK_COMMIT open;
	//   width makes a door heavier by at most half (0.6 to 1.5 x the cap; it was 0.4).
	const EASE = 0.35;          // share of the gap closed a tic
	const EASE_MIN = 0.4;       // map units a tic at the least, so the last bit is not a crawl
	const FLICK_MS = 1.2;       // m/s upward over the last FLICK_TICS tics
	const FLICK_TICS = 3;
	const FLICK_COMMIT = 0.15;  // open share a flick finishes from

	// ---- every machine: one held door per player (a static handler: never saved; WorldLoaded clears it) ----------------
	int    dLine[MAXPLAYERS];   // line index, -1 none
	double dTarget[MAXPLAYERS];
	double dTop[MAXPLAYERS], dFloor[MAXPLAYERS], dSpeed[MAXPLAYERS];
	double dLast[MAXPLAYERS];   // the ceiling a tic ago, to read the lift's speed
	RSQML_DoorVoice voiceOf[MAXPLAYERS];
	bool   gripDown[MAXPLAYERS * 2];   // each player's grip keys, from rsqml_dgrip events (InputProcess)

	// ---- local (console player) ----------------------------------------------------
	private int    held[2];      // line index the hand holds, -1 none
	private double grabZ[2], startCeil[2], lastSent[2];
	private double gainH[2];               // this hold's door travel per unit of hand travel
	private double handZ[2 * 8];           // the hand's last heights (FLICK_TICS + a few), for the flick
	private int    handAt[2];
	private bool   pressWas[2], confirmed[2];
	private int    pendT[2], tried[2];
	private int    buzzT;
	private bool   onFace[2];
	private int    swTried[2];   // the switch line this palm already flipped, until it leaves it
	private bool   loadPending;  // a save was just loaded: its held doors are let go on the first tic (ReleaseSaved)

	// ---- ui: the grip keys -----------------------------------------------------------------
	private ui bool keyState[2], eaten[2];
	private ui Array<int> keysMain, keysOff;
	private ui String keysMainFrom, keysOffFrom;

	static clearscope RSQML_Door Get() { return RSQML_Door(RSQML_CvKeep.Handler("RSQML_Door")); }

	// A hand on a door face, not yet holding: its grip press is the door's (Distance Grab and the Headlock ask). The
	// console player's hand only, as every hand read is.
	clearscope bool Touching(int h) const { return (h == 0 || h == 1) && onFace[h]; }
	clearscope bool Holding(int h) const { return (h == 0 || h == 1) && held[h] >= 0; }
	// the grip press of this hand is the door's (Grip Takes Door, the hand on a face): InputProcess eats it, the
	// Headlock leaves it
	clearscope bool WantsGrip(int h) const
	{
		if (!Touching(h)) return false;
		let p = players[consoleplayer];
		return Flag("rsqml_door", p, true) && Flag("rsqml_door_grip", p, true);
	}

	static clearscope bool Flag(Name n, PlayerInfo p, bool d) { let c = RSQML_CvKeep.Get(n, p); return c ? c.GetBool() : d; }
	static clearscope double Num(Name n, PlayerInfo p, double d) { let c = RSQML_CvKeep.Get(n, p); return c ? c.GetFloat() : d; }

	override void OnRegister()
	{
		held[0] = -1; held[1] = -1; tried[0] = -1; tried[1] = -1;
		swTried[0] = -1; swTried[1] = -1;
		for (int i = 0; i < MAXPLAYERS; i++) dLine[i] = -1;
	}

	// A STATIC HANDLER OUTLIVES ITS LEVEL: a new level, or a save loaded, starts with no door held (the door, the
	// voice and the hand belong to the level that went). A load also brings back the level the save holds, with any door
	// a hand was lifting hanging where it was and its voice still in it: those are let go on the first tic, by the
	// release's own rule (it finishes or drops), as Distance Grab did with a level handler's saved fields.
	override void WorldLoaded(WorldEvent e)
	{
		for (int i = 0; i < MAXPLAYERS; i++) { dLine[i] = -1; voiceOf[i] = null; }
		for (int h = 0; h < 2; h++) { held[h] = -1; tried[h] = -1; swTried[h] = -1; onFace[h] = false; pressWas[h] = false; confirmed[h] = false; clearTill[h] = 0; nearTill[h] = 0; }
		loadPending = e.IsSaveGame;
		Migrate();
	}

	// THE OLD SETTINGS, carried over once (club.zs Migrate's pattern): Distance Grab's rsqdg_door* or BD22 VR Reloaded's
	// rsq_door* values are copied into rsqml_door* on the first map where one of them still exists. A cvar exists only
	// while a pk3 that declares it is loaded (an undeclared ini line is ignored), so this carries over only from an older
	// Distance Grab or BD22 VR pk3 loaded beside this Melee; the stripped ones declare none. The flag is set only once
	// something was copied.
	static void Migrate()
	{
		let flag = RSQML_CvKeep.Find("rsqml_door_migrated");
		if (!flag || flag.GetInt() != 0) return;
		static const String FROM_DG[] = { "rsqdg_door", "rsqdg_door_grip", "rsqdg_door_use", "rsqdg_door_palm", "rsqdg_door_commit", "rsqdg_door_gain", "rsqdg_door_reach", "rsqdg_palm_switch" };
		static const String FROM_BD[] = { "rsq_door", "rsq_door_grip", "rsq_door_use", "rsq_door_palm", "rsq_door_commit", "rsq_door_gain", "", "" };
		static const String TO[] = { "rsqml_door", "rsqml_door_grip", "rsqml_door_use", "rsqml_door_palm", "rsqml_door_commit", "rsqml_door_gain", "rsqml_door_reach", "rsqml_palm_switch" };
		bool dg = RSQML_CvKeep.Find("rsqdg_door") != null;
		if (!dg && !RSQML_CvKeep.Find("rsq_door")) return;
		String said = "";
		for (int i = 0; i < TO.Size(); i++)
		{
			String from = dg ? FROM_DG[i] : FROM_BD[i];
			if (from == "") continue;
			said = said .. ((i < 4 || i == 7) ? RSQML_Club.CopyI(from, TO[i]) : RSQML_Club.CopyF(from, TO[i]));
		}
		flag.SetInt(1);
		Console.Printf("\c[Gold]rsqml door: %s's door lift (and palm switch) settings carried into RSQ Melee (once):%s", dg ? "Distance Grab" : "BD22 VR Reloaded", said);
	}

	private void ReleaseSaved()
	{
		let vit = ThinkerIterator.Create("RSQML_DoorVoice");
		Array<RSQML_DoorVoice> found;
		RSQML_DoorVoice dv;
		while (dv = RSQML_DoorVoice(vit.Next())) found.Push(dv);
		for (int i = 0; i < found.Size(); i++)
		{
			dv = found[i];
			int n = dv.holder, li = dv.lineIdx;
			double flo = dv.floorZ, top = dv.topZ;
			dv.A_StopSound(CHAN_BODY);
			dv.Destroy();
			if (n < 0 || n >= MAXPLAYERS || !playeringame[n] || !players[n].mo) continue;
			if (li < 0 || li >= Level.Lines.Size()) continue;
			Line l = Level.Lines[li];
			if (!l.backsector || l.backsector.ceilingdata) continue;
			LetGo(n, players[n].mo, l, flo, top, false, 0);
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
	// hand on its front side.
	static Line FindDoor(Vector3 hand)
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

	// NO DOOR NEAR: THE SEARCH IS NOT MADE (2026-12-22, design/codereads/Melee.md step 3). FindDoor walked the lines round
	// each hand every tic, though nearly always no door is in reach. Its answer is still needed every tic a door is near (a
	// grip press is eaten only on a door's face: Touching), so the search is not tied to a press. Instead one wider look says
	// "no manual door's line within TOUCH + CLEAR_M of here"; while the hand stays within CLEAR_M of that spot no door can be
	// within TOUCH of it, and FindDoor would answer null. Asked again when the hand has moved that far, and once a second in
	// any case (a script may turn a line into a door). With a door that near, FindDoor runs every tic as before.
	const CLEAR_M = 48.0;       // map units the hand may move from a spot found clear
	const CLEAR_TICS = 35;      // tics a clear spot stands at most
	const NEAR_TICS = 8;        // tics the wider look is not repeated after it found a door near
	private transient Vector2 clearAt[2];
	private transient int clearTill[2], nearTill[2];
	private bool NoDoorNear(int h, Vector3 hp)
	{
		int now = level.maptime;
		if (now < nearTill[h] && now >= nearTill[h] - NEAR_TICS) return false;
		if (now < clearTill[h] && now >= clearTill[h] - CLEAR_TICS && (hp.xy - clearAt[h]).Length() <= CLEAR_M) return true;
		if (DoorWithin(hp, TOUCH + CLEAR_M)) { nearTill[h] = now + NEAR_TICS; clearTill[h] = 0; return false; }
		clearAt[h] = hp.xy; clearTill[h] = now + CLEAR_TICS; nearTill[h] = 0;
		return true;
	}
	// a manual door's line (FindDoor's own test, either side) nearer than reach to the hand
	static bool DoorWithin(Vector3 hand, double reach)
	{
		let it = BlockLinesIterator.CreateFromPos(hand, 8, reach + 1);
		while (it.Next())
		{
			Line l = it.CurLine;
			if (!l || !IsDoorSpecial(l.special) || l.args[0] != 0 || !l.backsector) continue;
			Vector2 a = l.v1.p, d = l.delta;
			double len2 = d dot d;
			if (len2 < 1) continue;
			double t = clamp(((hand.xy - a) dot d) / len2, 0.0, 1.0);
			if ((hand.xy - (a + d * t)).Length() < reach) return true;
		}
		return false;
	}

	// a hand another series mod holds something with is not a door hand: Distance Grab's carry (asked by name)
	static bool HandBusy(PlayerPawn pmo, int h)
	{
		let tsim = RSQML_Sim.Get();   // told by Distance Grab (core.zs HAND STATE TOLD BY ITS OWNER): not asked
		if (tsim && pmo && (h == 0 || h == 1) && tsim.toldKnown[h] && pmo.player == players[consoleplayer])
		{
			if (tsim.toldThing[h]) return true;
		}
		else
		{
			let it = RSQML_Lookup.Find("RSQDG_ThrowService");
			Service s;
			while (s = it.Next()) if (s.GetInt("hold.full", "", h, 0, pmo) == 1) return true;
		}
		if (h == 1)
		{
			let hl = RSQML_Headlock.Get();
			if (hl && hl.HoldsAny(pmo.PlayerNumber())) return true;
		}
		return false;
	}

	// ---- the local loop ----------------------------------------------------------------
	override void WorldTick()
	{
		if (loadPending) { loadPending = false; ReleaseSaved(); }
		ApplyAll();

		let p = players[consoleplayer];
		if (!p || !p.mo || p.mo.health <= 0) return;
		let pmo = p.mo;
		if (!Flag("rsqml_door", p, true))
		{
			// Lift Doors off: a door a hand holds is let go as a release (it finishes or drops by the same rule)
			for (int h = 0; h < 2; h++)
			{
				if (held[h] >= 0) EventHandler.SendNetworkEvent("rsqml_doorrel", held[h], 0, h);
				held[h] = -1; onFace[h] = false; pressWas[h] = false; tried[h] = -1;
				// doors off is not switches off
				Vector3 sp; bool sok;
				[sp, sok] = RSQML_Hands.Pos(pmo, h);
				if (sok && !HandBusy(pmo, h)) PalmSwitch(pmo, p, h, sp, RigRegion(pmo, h) >= 0);
				else swTried[h] = -1;
			}
			return;
		}
		int n = consoleplayer;

		bool useDown = (p.cmd.buttons & BT_USE) != 0;
		for (int h = 0; h < 2; h++)
		{
			Vector3 hp; bool ok;
			[hp, ok] = RSQML_Hands.Pos(pmo, h);
			if (!ok)
			{
				// no hand read (out of VR, a pose out of reach): nothing to hold with
				if (held[h] >= 0) EventHandler.SendNetworkEvent("rsqml_doorrel", held[h], 0, h);
				held[h] = -1; onFace[h] = false; pressWas[h] = false; swTried[h] = -1;
				continue;
			}
			// NOTHING TO DO (nearly every tic): no door held, none at the hand, no grip, no Use, palm not turned out
			Line face = (held[h] < 0 && !NoDoorNear(h, hp)) ? FindDoor(hp) : null;
			if (held[h] < 0 && !face && !useDown && !gripDown[n * 2 + h] && !PalmOut(pmo, h))
			{
				onFace[h] = false; pressWas[h] = false; tried[h] = -1; swTried[h] = -1;
				handAt[h] = (handAt[h] + 1) % 8;
				handZ[h * 8 + handAt[h]] = hp.z;
				continue;
			}
			// ANY HAND LIFTS (owner 2026-12-12): a gun hand, a fist or an empty hand. A hand carrying something (Distance
			// Grab's carry, the Headlock) never takes a door or flips a switch (a held door is kept).
			bool busy = HandBusy(pmo, h);
			if (held[h] < 0 && busy) { onFace[h] = false; pressWas[h] = false; tried[h] = -1; swTried[h] = -1; continue; }
			// Grip Takes Door is the grip key only (owner 2026-12-07): a palm turned out is Palm Takes Door's
			bool grip = Flag("rsqml_door_grip", p, true) && gripDown[n * 2 + h];
			bool use = Flag("rsqml_door_use", p, true) && useDown;
			bool palm = Flag("rsqml_door_palm", p, true) && PalmOut(pmo, h);
			bool pressing = grip || use || palm;
			// A hand inside a Tactical Rig holster is reaching for a weapon, not a door: it
			// never STARTS a hold there (a held door is not dropped by drifting into one).
			// Asked of the rig by name; no rig, no holsters.
			bool inRegion = RigRegion(pmo, h) >= 0;
			onFace[h] = face != null && !inRegion;

			if (!pressing) tried[h] = -1;
			if (held[h] < 0)
			{
				bool start = pressing && !pressWas[h] && !inRegion;
				// a palm turned out against the door takes hold the moment it touches
				bool palmTouch = !start && palm && !inRegion;
				if (start || palmTouch)
				{
					Line l = face;
					// a door that refused this hand (locked, already moving) is not asked
					// again every tic while a palm stays on it; a fresh press asks again
					if (l && palmTouch && l.Index() == tried[h]) l = null;
					if (l && dLine[n] < 0)
					{
						EventHandler.SendNetworkEvent("rsqml_doorgrab", l.Index(), h);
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
					Feel(pmo, h, 0.5, 4);
				}
				if (!pressing)
				{
					// sent even before the grab is confirmed: events arrive in order, and
					// the release only acts on the door this player holds
					EventHandler.SendNetworkEvent("rsqml_doorrel", held[h], Flicked(h) ? 1 : 0, h);   // the hand rides along: held[h] is -1 by the time it is run
					held[h] = -1;
				}
				else if (!mine)
				{
					// refused, or taken from us (another mover, death): let it be
					if (confirmed[h] || ++pendT[h] > 35) { tried[h] = held[h]; held[h] = -1; }
				}
				else
				{
					double target = startCeil[h] + (hp.z - grabZ[h]) * (gainH[h] > 0 ? gainH[h] : Num("rsqml_door_gain", p, 2.5));
					if (abs(target - lastSent[h]) >= 0.25)
					{
						EventHandler.SendNetworkEvent("rsqml_doorlift", held[h], int(target * 8));
						lastSent[h] = target;
					}
					// The rumble rises as the door opens.
					Line l = Level.Lines[held[h]];
					double cur = l.backsector.ceilingplane.ZatPoint(Mid(l));
					double frac = dTop[n] > dFloor[n] ? clamp((cur - dFloor[n]) / (dTop[n] - dFloor[n]), 0.0, 1.0) : 0;
					if (++buzzT % (frac > 0.5 ? 3 : 6) == 0) Feel(pmo, h, 0.2, 2);
				}
			}
			pressWas[h] = pressing;
			handAt[h] = (handAt[h] + 1) % 8;
			handZ[h * 8 + handAt[h]] = hp.z;
			PalmSwitch(pmo, p, h, hp, inRegion);
		}
	}

	// ---- SWITCHES BY PALM (owner pick 21, 2026-10-31; moved here from RSQ Distance Grab's switch.zs 2026-12-12, owner:
	// "palm switch moves to RSQ Melee too" -- doors and switches by hand, both here) --------------------------------------
	//
	// Lay a palm on a switch and it flips, the way a palm on a door takes hold of it. surveys/06_GRAB_INTERACTION.md
	// §4.7: there is no force input to a line, only its activation, and `Line.Activate(actor, side, SPAC_Use)`
	// (mapdata.zs:239 -> p_spec.cpp:218-225) is the "my hand touched the switch" primitive -- the line's own special
	// run through the engine's own P_ActivateLine, so the key check and its locked message, the switch texture's
	// flip and its sound, a one-shot switch clearing its special, and WorldLinePreActivated/WorldLineActivated for any
	// mod that listens all happen exactly as for a Use press. Nothing about the line is decided here.
	//
	// WHAT COUNTS: a line with a special a player can Use (SPAC_Use or SPAC_UseThrough), the palm on its front face
	// within TOUCH, between the floor and ceiling in front of it, palm turned out (the door's own pose), the hand not
	// holding a door, not on a door face, not carrying anything (HandBusy) and not in a holster. A manual door (a door
	// special, tag 0) is the door lift's and is skipped. ONCE PER TOUCH: the palm must leave the line before it flips it
	// again, so a palm resting on a repeatable switch is not a switch pressed at 35 Hz. Palm Flips Switches
	// (rsqml_palm_switch); Distance Grab's rsqdg_palm_switch and its "Distance Grab off is switches off" rule went with it.
	static Line FindSwitch(Vector3 hand)
	{
		let it = BlockLinesIterator.CreateFromPos(hand, 8, TOUCH * 2);
		Line best = null;
		double bestD = TOUCH;
		while (it.Next())
		{
			Line l = it.CurLine;
			if (!l || l.special == 0 || !(l.activation & (SPAC_Use | SPAC_UseThrough)) || RSQML.EndsLevel(l)) continue;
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

	// ---- BUTTON PICTURES (owner 2026-12-15 10:55: "there are textures in here for buttons and switches i want our RSQ to
	// know about so we can press them too, same for OTEX"; 11:03: "just get the rsq to recognize the textures"). Until
	// now a palm flipped a line only by its special, and only one that takes Use. Now RSQ Melee also KNOWS the textures
	// that are buttons and switches, by name (the lump RSQMLBTN: Doom's SW1 / SW2, OTEX's OSWTCH, EDAY VANILLA's lift
	// panels CALL / UP / DOWN and the rest of its switch definitions; any pk3 may add a lump of that name), and a palm
	// laid on a wall that wears one presses it:
	//   its line has a special that takes Push or Impact (a shoot switch, a push panel): worked that way;
	//   its line has no special at all (the picture of a button beside a lift or a door): the nearest line within
	//   BTN_NEAR units that does take a press is worked in its place.
	// Button Pictures Press (rsqml_button_tex, on). A line that takes Use is flipped as before, whatever it wears.
	const BTN_NEAR = 96.0;
	Map<Name, int> btnExact;
	Array<String> btnPre;
	bool btnLoaded;
	void LoadButtons()
	{
		if (btnLoaded) return;
		btnLoaded = true;
		int lmp = -1;
		while ((lmp = Wads.FindLump("RSQMLBTN", lmp + 1, Wads.AnyNamespace)) >= 0)
		{
			Array<String> ls;
			Wads.ReadLump(lmp).Split(ls, "\n");
			for (int i = 0; i < ls.Size(); i++)
			{
				String s = ls[i];
				s.StripRight();
				s.StripLeft();
				if (s.Length() == 0 || s.Left(2) == "//") continue;
				s = s.MakeUpper();
				if (s.Mid(s.Length() - 1, 1) == "*") btnPre.Push(s.Left(s.Length() - 1));
				else btnExact.Insert(s, 1);
			}
		}
	}
	bool ButtonName(TextureID t)
	{
		if (!t.IsValid()) return false;
		String n = TexMan.GetName(t);
		if (n.Length() == 0) return false;
		n = n.MakeUpper();
		if (btnExact.CheckKey(n)) return true;
		for (int i = 0; i < btnPre.Size(); i++) if (n.Left(btnPre[i].Length()) == btnPre[i]) return true;
		return false;
	}
	bool ButtonTex(Line l)
	{
		if (!l || !l.sidedef[0]) return false;
		LoadButtons();
		let sd = l.sidedef[0];
		return ButtonName(sd.GetTexture(Side.mid)) || ButtonName(sd.GetTexture(Side.top)) || ButtonName(sd.GetTexture(Side.bottom));
	}
	// the wall wearing a button picture this palm lies on (its front face), and the line to work for it (null: none near)
	Line, Line FindButton(Vector3 hand)
	{
		let it = BlockLinesIterator.CreateFromPos(hand, 8, TOUCH * 2);
		Line best = null;
		double bestD = TOUCH;
		Vector2 bestAt = (0, 0);
		while (it.Next())
		{
			Line l = it.CurLine;
			if (!l || !l.frontsector || Level.PointOnLineSide(hand.xy, l) != 0) continue;
			if (IsDoorSpecial(l.special) && l.args[0] == 0 && l.backsector) continue;   // the door lift's
			Vector2 a = l.v1.p, d = l.delta;
			double len2 = d dot d;
			if (len2 < 1) continue;
			double t = clamp(((hand.xy - a) dot d) / len2, 0.0, 1.0);
			Vector2 at = a + d * t;
			double dist = (hand.xy - at).Length();
			if (dist >= bestD) continue;
			if (hand.z < l.frontsector.floorplane.ZatPoint(at) || hand.z > l.frontsector.ceilingplane.ZatPoint(at)) continue;
			if (RSQML.EndsLevel(l) || !ButtonTex(l)) continue;
			bestD = dist; best = l; bestAt = at;
		}
		if (!best) return null, null;
		if (RSQML.LineUseType(best)) return best, best;
		// the picture's own line does nothing: the nearest line that takes a press
		let it2 = BlockLinesIterator.CreateFromPos((bestAt, hand.z), 8, BTN_NEAR);
		Line act = null;
		double actD = BTN_NEAR;
		while (it2.Next())
		{
			Line l = it2.CurLine;
			if (!l || l == best || !RSQML.LineUseType(l)) continue;
			if (IsDoorSpecial(l.special) && l.args[0] == 0 && l.backsector) continue;
			Vector2 a = l.v1.p, d = l.delta;
			double len2 = d dot d;
			if (len2 < 1) continue;
			double t = clamp(((bestAt - a) dot d) / len2, 0.0, 1.0);
			double dist = (bestAt - (a + d * t)).Length();
			if (dist < actD) { actD = dist; act = l; }
		}
		return best, act;
	}

	private void PalmSwitch(PlayerPawn pmo, PlayerInfo p, int h, Vector3 hp, bool inRegion)
	{
		if (!Flag("rsqml_palm_switch", p, true)) { swTried[h] = -1; return; }
		Line l = null, act = null;
		bool can = held[h] < 0 && !onFace[h] && !inRegion && PalmOut(pmo, h);
		if (can) { l = FindSwitch(hp); act = l; }
		bool pic = false;
		if (can && !l && Flag("rsqml_button_tex", p, true)) { [l, act] = FindButton(hp); pic = true; }
		if (!l) { swTried[h] = -1; return; }
		if (l.Index() == swTried[h]) return;
		swTried[h] = l.Index();
		if (!act)
		{
			if (RSQML.Debug() >= 1) Console.Printf("RSQML switch t%d: hand %d palm on a button picture (line %d): no line near it takes a press", level.maptime, h, l.Index());
			return;
		}
		if (pic && RSQML.Debug() >= 1 && l.sidedef[0])
			Console.Printf("RSQML switch t%d: the button picture on line %d: mid %s, top %s, bottom %s", level.maptime, l.Index(),
				TexMan.GetName(l.sidedef[0].GetTexture(Side.mid)), TexMan.GetName(l.sidedef[0].GetTexture(Side.top)), TexMan.GetName(l.sidedef[0].GetTexture(Side.bottom)));
		EventHandler.SendNetworkEvent("rsqml_switch", act.Index(), h, pic ? 1 + l.Index() : 0);
	}

	// THIS DOOR'S GAIN: Door Lift Gain, or more for a tall door, so Door Reach metres of lift reach its commit point
	static double GainFor(PlayerInfo p, Line l)
	{
		double g = Num("rsqml_door_gain", p, 2.5);
		Sector sec = l ? l.backsector : null;
		if (!sec) return g;
		double top;
		Vertex vv;
		[top, vv] = sec.FindLowestCeilingSurrounding();
		double travel = (top - 4) - sec.floorplane.ZatPoint(Mid(l));
		double reachM = clamp(Num("rsqml_door_reach", p, 0.22), 0.08, 1.0);
		double handU = reachM * RSQML.UnitsPerMetre() / RSQML.Stretch();   // a height in map units
		double commit = Num("rsqml_door_commit", p, 0.4);
		if (travel <= 0 || handU <= 0) return g;
		return max(g, travel * commit / handU);
	}

	// the hand thrown upward as it lets go: FLICK_MS or more over the last FLICK_TICS tics
	bool Flicked(int h) const
	{
		int now = handAt[h], then = (handAt[h] - FLICK_TICS + 8) % 8;
		double up = (handZ[h * 8 + now] - handZ[h * 8 + then]) * RSQML.Stretch() / RSQML.UnitsPerMetre();
		return up / (FLICK_TICS / 35.0) >= FLICK_MS;
	}

	// The palm turned out: Distance Grab's convention (rsqdg_palm_roll / _tol, read by name when it is loaded; the
	// same defaults when not).
	static bool PalmOut(PlayerPawn pmo, int h)
	{
		double roll = (h == 0) ? pmo.AttackRoll : pmo.OffhandRoll;
		roll = roll - floor((roll + 180.0) / 360.0) * 360.0;
		let p = pmo.player;
		double tgt = Num("rsqdg_palm_roll", p, 90.0);
		double tol = Num("rsqdg_palm_tol", p, 30.0);
		return abs(abs(roll) - tgt) <= tol;
	}

	// ---- the grip keys (ui), read raw as Distance Grab and the Headlock read them ---------------------------------------
	// Every press and let-go is sent (rsqml_dgrip), so the door knows the grip is held; the press is EATEN only while
	// that hand is on a door face with Grip Takes Door on, so it reaches no other grip (the engine's, the grab's).
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		let me = players[consoleplayer];
		Refresh("rsqml_keys_main", "446", me, keysMain, keysMainFrom);
		Refresh("rsqml_keys_off", "443 436", me, keysOff, keysOffFrom);
		bool down = e.Type == InputEvent.Type_KeyDown;
		for (int h = 0; h < 2; h++)
		{
			bool mine = h == 0 ? keysMain.Find(e.KeyScan) < keysMain.Size() : keysOff.Find(e.KeyScan) < keysOff.Size();
			if (!mine) continue;
			if (keyState[h] == down) return eaten[h];
			keyState[h] = down;
			EventHandler.SendNetworkEvent("rsqml_dgrip", h, down ? 1 : 0);
			if (down)
			{
				eaten[h] = WantsGrip(h);
				return eaten[h];
			}
			bool was = eaten[h];
			eaten[h] = false;
			return was;
		}
		return false;
	}

	// A MENU EATS THE LET-GO (as Distance Grab's near.zs, 2026-12-12 code read): key events go to an open menu, never to
	// InputProcess, so a grip held when a menu opens counts as let go.
	override void UiTick()
	{
		for (int h = 0; h < 2; h++)
		{
			if (keyState[h] && menuactive != Menu.Off)
			{
				keyState[h] = false;
				eaten[h] = false;
				EventHandler.SendNetworkEvent("rsqml_dgrip", h, 0);
			}
		}
	}

	private ui void Refresh(Name cv, String def, PlayerInfo me, out Array<int> keys, out String from)
	{
		let c = RSQML_CvKeep.Get(cv, me);
		String s = c ? c.GetString() : def;
		if (s == from && keys.Size() > 0) return;
		from = s;
		keys.Clear();
		Array<String> w;
		s.Split(w, " ", TOK_SKIPEMPTY);
		for (int i = 0; i < w.Size(); i++) keys.Push(w[i].ToInt());
	}

	// ---- every machine ----------------------------------------------------------------
	override void NetworkProcess(ConsoleEvent e)
	{
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		if (e.Name == "rsqml_dgrip")
		{
			int gh = e.Args[0];
			if (gh == 0 || gh == 1) gripDown[n * 2 + gh] = e.Args[1] != 0;
			return;
		}
		if (e.Name != "rsqml_doorgrab" && e.Name != "rsqml_doorlift" && e.Name != "rsqml_doorrel" && e.Name != "rsqml_switch") return;
		let pmo = players[n].mo;
		if (!pmo) return;
		int li = e.Args[0];
		if (li < 0 || li >= Level.Lines.Size()) return;
		Line l = Level.Lines[li];
		if (e.Name == "rsqml_switch")
		{
			// every machine runs the line's own special, as a Use press would (PalmSwitch above)
			// (a button picture, Args[2] its wall's line + 1: the line is worked by the series' one rule, Use, UseThrough,
			// Push, else Impact, core.zs LineUseType)
			int type = e.Args[2] > 0 ? RSQML.LineUseType(l) : ((l.activation & SPAC_Use) ? SPAC_Use : ((l.activation & SPAC_UseThrough) ? SPAC_UseThrough : 0));
			if (l.special == 0 || !type) return;
			int sp = l.special;
			bool ok = l.Activate(pmo, 0, type);
			if (RSQML.Debug() >= 1)
			{
				if (e.Args[2] > 0) Console.Printf("RSQML switch t%d: hand %d palm on a button picture (line %d): line %d worked (special %d): %s", level.maptime, e.Args[1], e.Args[2] - 1, li, sp, ok ? "flipped" : "refused");
				else Console.Printf("RSQML switch t%d: hand %d palm on switch line %d (special %d): %s", level.maptime, e.Args[1], li, sp, ok ? "flipped" : "refused");
			}
			if (ok && n == consoleplayer) Feel(pmo, e.Args[1] & 1, 0.7, 5);
			return;
		}
		if (e.Name == "rsqml_doorgrab") Grab(n, pmo, l, e.Args[1]);
		else if (e.Name == "rsqml_doorlift") { if (dLine[n] == li) dTarget[n] = e.Args[1] / 8.0; }
		else if (dLine[n] == li) Release(n, pmo, l, e.Args[1] != 0, e.Args[2] == 1 ? 1 : 0);
	}

	private void Grab(int n, PlayerPawn pmo, Line l, int hand)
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
		if (RSQML.Debug() >= 1)
			Console.Printf("RSQML door t%d: hand %d takes door line %d (ceiling %.1f, floor %.1f, top %.1f)", level.maptime, hand, l.Index(), dTarget[n], dFloor[n], dTop[n]);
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
		LetGo(n, pmo, l, dFloor[n], dTop[n], flick, hand);
	}

	// let go of a door at its height now: past the commit point it finishes by its own special, under it it drops shut
	private void LetGo(int n, PlayerPawn pmo, Line l, double flo, double top, bool flick, int hand)
	{
		Sector sec = l.backsector;
		if (!sec) return;
		double cur = sec.ceilingplane.ZatPoint(Mid(l));
		double frac = top > flo ? (cur - flo) / (top - flo) : 0;
		double commit = Num("rsqml_door_commit", players[n], 0.4);
		if (flick) commit = min(commit, FLICK_COMMIT);     // thrown up as it let go: it finishes from a little open
		bool opens = frac >= commit && IsDoorSpecial(l.special);
		if (opens)
		{
			// The door's own special finishes it: it opens the rest of the way at its
			// own speed, waits, and closes as it always did.
			l.Activate(pmo, 0, SPAC_Use);
			if (n == consoleplayer) Feel(pmo, hand, 0.7, 5);   // the hand that held it (sent with the release: held[] is cleared the tic it is sent)
		}
		else if (cur > flo + 0.5)
		{
			// Not far enough: it drops shut (Door_Close on this line's door).
			Level.ExecuteSpecial(10, pmo, l, false, 0, int(SpeedOf(l) * 8));
		}
		if (RSQML.Debug() >= 1)
			Console.Printf("RSQML door t%d: hand %d lets go of door line %d at %.0f%% open%s: %s", level.maptime, hand, l.Index(), frac * 100, flick ? " (flick)" : "", opens ? "it opens" : "it drops shut");
	}

	// Move every held door toward its hand's height, at most its capped speed a tic.
	private void ApplyAll()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (dLine[n] < 0) continue;
			if (dLine[n] >= Level.Lines.Size()) { dLine[n] = -1; Hush(n); continue; }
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
			voiceOf[n] = RSQML_DoorVoice(Actor.Spawn("RSQML_DoorVoice", (m, z)));
			if (!voiceOf[n]) return;
			voiceOf[n].snd = SpeedOf(l) >= 8.0 ? "doors/dr2_open" : "doors/dr1_open";
			voiceOf[n].A_StartSound(voiceOf[n].snd, CHAN_BODY, CHANF_LOOPING, 0.0);
			voiceOf[n].vol = 0;
			// what a load needs to let this door go (ReleaseSaved)
			voiceOf[n].holder = n;
			voiceOf[n].lineIdx = l.Index();
			voiceOf[n].floorZ = dFloor[n];
			voiceOf[n].topZ = dTop[n];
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
		let it = RSQML_Lookup.Find("RSQTR_RigService");
		Service s;
		while (s = it.Next())
		{
			int v = s.GetInt("rig.region", "", h, 0, pmo);
			if (v >= 0) return v;
		}
		return -1;
	}

	// the hand's rumble (the console player's only: callers check)
	static void Feel(PlayerPawn pmo, int h, double k, int tics) { RSQ_Buzz.Start(pmo, h, k, tics); }
}

// The door's sound, at the door. Inert; one per player holding a door. It also remembers its door, so a save made
// mid-lift lets that door go on load (RSQML_Door.ReleaseSaved).
class RSQML_DoorVoice : Actor
{
	Sound snd;
	double vol;
	int holder, lineIdx;
	double floorZ, topZ;
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		RenderStyle "None";
		Radius 1; Height 1;
	}
	States { Spawn: TNT1 A -1; Stop; }
}

// For other mods (found by name, nothing linked): RSQ Tactical Rig ("rig.busy") and RSQ Distance Grab (its walk-up grab,
// its grip and its palm switches) ask about the console player's hands, intArg = hand:
//   GetInt("door.holding", "", hand)   1 while that hand holds a door, else -1
//   GetInt("door.touching", "", hand)  1 while that hand is on a door face and its grip press would take it, else -1
class RSQML_DoorService : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let d = RSQML_Door.Get();
		if (!d) return -1;
		if (request ~== "door.holding") return d.Holding(intArg & 1) ? 1 : -1;
		if (request ~== "door.touching") return d.Touching(intArg & 1) ? 1 : -1;
		return -1;
	}
}
