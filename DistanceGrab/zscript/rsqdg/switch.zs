// SWITCHES BY PALM (owner pick 21, 2026-10-31), and the old door lift's save shells.
//
// DOORS LIFTED BY HAND MOVED TO RSQ MELEE (owner decision 2026-12-12: "door lift moves to RSQ Melee -- ONE copy, in
// Melee"; Melee/zscript/rsqml/door.zs). This file was door.zs; the door lift left it and the palm switch stayed (it is
// not the door lift, and the owner's decision named only the lift). With RSQ Melee loaded its door answers by name
// (RSQML_DoorService): a palm on a door face or holding a door flips no switch, the walk-up grab leaves that hand alone
// (near.zs) and its grip press is the door's. With Distance Grab alone no door code runs: a palm on a door does nothing.
//
// Lay a palm on a switch and it flips, the way a palm on a door takes hold of it. surveys/06_GRAB_INTERACTION.md
// §4.7: there is no force input to a line, only its activation, and `Line.Activate(actor, side, SPAC_Use)`
// (mapdata.zs:239 -> p_spec.cpp:218-225) is the "my hand touched the switch" primitive -- the line's own special
// run through the engine's own P_ActivateLine, so the key check and its locked message, the switch texture's
// flip and its sound, a one-shot switch clearing its special, and WorldLinePreActivated/WorldLineActivated for any
// mod that listens all happen exactly as for a Use press. Nothing about the line is decided here.
//
// WHAT COUNTS: a line with a special a player can Use (SPAC_Use or SPAC_UseThrough), the palm on its front face
// within TOUCH, between the floor and ceiling in front of it, palm turned out (the grab's own pose), the hand not
// holding anything, not in a holster and not on or holding a door (RSQ Melee's). A manual door (a door special, tag 0)
// is the door lift's and is skipped. ONCE PER TOUCH: the palm must leave the line before it flips it again, so a palm
// resting on a repeatable switch is not a switch pressed at 35 Hz.
//
// STATIC (2026-12-12): a static handler is there on any save, so a game saved with the old RSQDG_Door (which ran the
// palm switch) still flips switches after the move.

class RSQDG_PalmSwitch : StaticEventHandler
{
	const TOUCH = 7.0;          // map units from the palm to the switch face

	private transient int swTried[2];   // the switch line this palm already flipped, until it leaves it

	override void OnRegister() { swTried[0] = -1; swTried[1] = -1; }
	override void WorldLoaded(WorldEvent e) { swTried[0] = -1; swTried[1] = -1; }

	override void WorldTick()
	{
		let p = players[consoleplayer];
		if (!p || !p.mo || p.mo.health <= 0) return;
		let pmo = p.mo;
		// DISTANCE GRAB OFF IS SWITCHES OFF TOO (owner 2026-12-07): the row's tip, "the whole distance grab".
		if (!RSQDG_Reach.Flag("rsqdg_on", p, true)) { swTried[0] = -1; swTried[1] = -1; return; }
		for (int h = 0; h < 2; h++)
			PalmSwitch(pmo, p, h, RSQDG_Reach.Palm(pmo, h), RigRegion(pmo, h) >= 0);
	}

	static bool IsDoorSpecial(int sp)
	{
		return sp == 11 || sp == 12 || sp == 13 || sp == 202;   // Door_Open, Door_Raise, Door_LockedRaise, Generic_Door
	}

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
		Line l = (!MeleeDoor(h) && !inRegion && !(hold && hold.HandIsFull(h)) && PalmOut(pmo, h)) ? FindSwitch(hp) : null;
		if (!l) { swTried[h] = -1; return; }
		if (l.Index() == swTried[h]) return;
		swTried[h] = l.Index();
		EventHandler.SendNetworkEvent("rsqdg_switch", l.Index(), h);
	}

	// RSQ Melee's door lift has this hand (on a door face, or holding a door): asked by name, 0 without Melee
	static bool MeleeDoor(int h)
	{
		let it = RSQDG_Lookup.Find("RSQML_DoorService");
		Service s;
		while (s = it.Next())
			if (s.GetInt("door.touching", "", h) == 1 || s.GetInt("door.holding", "", h) == 1) return true;
		return false;
	}

	// The palm turned out, the grab's own convention (rsqdg_palm_roll / _tol).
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
		if (e.Name != "rsqdg_switch") return;
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		let pmo = players[n].mo;
		if (!pmo) return;
		int li = e.Args[0];
		if (li < 0 || li >= Level.Lines.Size()) return;
		Line l = Level.Lines[li];
		// every machine runs the line's own special, as a Use press would (PalmSwitch above)
		if (l.special == 0 || !(l.activation & (SPAC_Use | SPAC_UseThrough))) return;
		int sp = l.special;
		bool ok = l.Activate(pmo, 0, (l.activation & SPAC_Use) ? SPAC_Use : SPAC_UseThrough);
		if (RSQDG_Reach.Flag("rsqdg_debug", players[n], false))
			Console.Printf("[RSQDG] hand %d: palm on switch line %d (special %d): %s", e.Args[1], li, sp, ok ? "flipped" : "refused");
		if (ok && n == consoleplayer)
		{
			let f = RSQDG_Feel.Get();
			if (f) f.Pulse(e.Args[1], RSQDG_Feel.PRI_CATCH);
		}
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
}

// THE OLD DOOR LIFT, as empty shells, so a game saved before 2026-12-12 loads (Melee's legacy.zs says why: a level's
// handlers and its actors are written into the save by class name and need the class to exist; their old fields are
// skipped on load). Nothing registers or spawns them now and they do nothing: the door lift is RSQ Melee's.
class RSQDG_Door : EventHandler {}
// A door's voice saved mid-lift: its looping sound is stopped and it goes on its first tic (the door it was lifting is
// left where it hangs; Use opens or closes it as any door).
class RSQDG_DoorVoice : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		RenderStyle "None";
		Radius 1; Height 1;
	}
	override void Tick() { A_StopSound(CHAN_BODY); Destroy(); }
	States { Spawn: TNT1 A -1; Stop; }
}
