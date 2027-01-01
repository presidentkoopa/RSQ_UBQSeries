// RSQ_Companion -- ORDERS BY HAND. In the headset, with a hand that holds no gun, grip shut:
//
//   A FIST UP        over your eyes and in front of them, held a third of a second: he stays where he is.
//   BOTH HANDS UP    the same with both hands at once: he strikes a pose for a photo, and the next one each time (pose.zs). One grip shut is enough when both
//                    hands are empty: the main hand's grip sends no key on QuestZDoom 17.3 with RSQoopaControls, so both shut could never be seen.
//   A HAND DRAWN IN  from arm's length to your chest, in one pull: he comes along.
//   AN ARM OUT       held still on a place: he goes there, if he can see a way (marine.zs Order).
//
// He answers with his body: a hand up, a nod, a shake of the head. Use on him works without a headset (marine.zs Used).
//
// HOW THE HANDS ARE READ is the series' way (RSQ Gadgets geo.zs and its marine, RSQ Grenade before it): where a hand is
// (AttackPos, OffhandPos) and where it points (AttackDir, OffhandDir) on the console player's own machine, the grips as key
// codes (RSQ Distance Grab's rsqdg_keys_main / rsqdg_keys_off when it is loaded, else its defaults). What a sign decides
// travels as a network event, so the order itself is play code like any other.
//
// NOT TRIED IN A HEADSET (2026-12-23). The measures are RSQ Gadgets' own, in map units.

class RSQCO_Hands : EventHandler
{
	const HOLDFOR = 13;                 // tics a sign is held before he takes it
	// THE REACHES, EASED (owner 2026-12-31: in the headset he could not get "go there" or "come along" taken at all, and
	// the tutorial's second room kept him). They were guesses never tried in a headset, and asked for an arm all but
	// locked straight: out 18 units (about 53 cm from the head) to point, out 20 before a pull counted. Now a natural reach.
	const PULL = 8.0;                   // how far a hand comes in, map units, to be "come along" (was 11)
	const USEDFOR = 18;                 // tics after Use on him in which a shut main hand gives no sign, till it opens
	const PULLTICS = 14;                // and in how long
	const PULLFROM = 14.0;              // how far out the hand was first, along the floor from your head (was 20)
	const POINTOUT = 15.0;              // an arm out: this far from your head along the floor, about 44 cm (was 18)...
	const POINTAHEAD = 12.0;            // ...this far of it in front of you (was 15). (Nearer than this is where hands rest)
	const POINTSTEADY = 4.0;            // ...turning less than this many degrees a tic (was 2.5)

	bool shut[2];                       // the grips, this machine's player: 0 the main hand, 1 the other
	bool gripOf[2 * MAXPLAYERS];        // ...and every player's, the same on every machine: what he answers to (HisGrip)
	bool HisGrip(PlayerPawn p, int h)
	{
		int n = p != null ? p.PlayerNumber() : -1;
		return n >= 0 && n < MAXPLAYERS && gripOf[n * 2 + h];
	}
	ui bool sentDown[2];
	private transient int raised[2], pointed[2], farTic[2];
	private transient int bothUp;       // tics both fists have been up
	private transient bool bothSpent;   // ...and have given their order: open a hand first
	private transient bool spent[2];    // this grip has given its order: open the hand first
	private transient double wasYaw[2], wasPit[2], farAt[2];
	private transient CVar cvHands;

	// are your hands tracked, on this machine?
	static bool Tracked(PlayerPawn pmo) { return pmo && pmo.player && pmo.player.PlayInVR && pmo.OverrideAttackPosDir; }
	// ...and may he go by where they are? In a netgame only when every machine knows them: an engine that sends the hands with each player's commands has the
	// setting vr_handaim. Without it a hand is known on its own machine alone, and what he made of it would be another thing on each. Then he goes by the way you face
	static bool InVR(PlayerPawn pmo) { return Tracked(pmo) && (!multiplayer || CVar.FindCVar("vr_handaim") != null); }

	static RSQCO_Marine Him()
	{
		let h = RSQCO_Handler(EventHandler.Find("RSQCO_Handler"));
		return h ? h.marine : null;
	}

	private ui bool Key(Name cv, String plain, int code)
	{
		let c = CVar.FindCVar(cv);
		String s = c ? c.GetString() : plain;
		Array<String> f; s.Split(f, " ");
		for (int i = 0; i < f.Size(); i++) if (f[i] != "" && f[i].ToInt(10) == code) return true;
		return false;
	}

	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		bool d = e.Type == InputEvent.Type_KeyDown;
		for (int h = 0; h < 2; h++)
		{
			if (!Key(h ? 'rsqdg_keys_off' : 'rsqdg_keys_main', h ? "443 436" : "446", e.KeyScan) && !(h == 0 && e.KeyScan == 448)) continue;      // (Pad A, 448, is the main grip too: owner 2026-12-31, as RSQ Avatar's rig.zs)
			if (d != sentDown[h]) { sentDown[h] = d; EventHandler.SendNetworkEvent("rsqco_grip", h, d); }
		}
		return false;                   // the key still does whatever else it does
	}

	// a hand with no gun in it
	bool Bare(PlayerInfo p, int h)
	{
		let w = h ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w || w is "Fist") return true;
		String n = w.GetClassName(); n = n.MakeLower();
		// (glove: RSQ Melee's; melee_attacks: Brutal Doom's fists. The training hall knows both as fists, he did not)
		if (n.IndexOf("fist") >= 0 || n.IndexOf("hands") >= 0 || n.IndexOf("unarmed") >= 0 || n.IndexOf("glove") >= 0 || n.IndexOf("melee_attacks") >= 0) return true;
		// ANY PACK'S OWN EMPTY HAND: a weapon that uses no ammo and whose class or label ends in "hand" (Vanilla Doom VR's
		// VDVR_FreeHand, "Free Hand"; RSQ Saber's UBQS_ForceHand). Until 2026-12-24 neither was known, and the left hand's
		// signs did nothing with either in it (seen in a launch).
		if (w.AmmoType1 != null) return false;
		String t = w.GetTag(); t = t.MakeLower();
		return (n.Length() >= 4 && n.Mid(n.Length() - 4, 4) == "hand") || (t.Length() >= 4 && t.Mid(t.Length() - 4, 4) == "hand");
	}

	// is this hand up over the eyes and before them? (the measure of A FIST UP, below)
	private bool Up(PlayerPawn pmo, int h, double ps)
	{
		Vector3 spot = h == 0 ? pmo.AttackPos : pmo.OffhandPos;
		Vector3 r = spot - (pmo.pos.xy, pmo.player.viewz);
		double ahead = r.x * cos(pmo.angle) + r.y * sin(pmo.angle);
		return r.z * ps > 3.5 && ahead > 3 && r.xy.Length() < 18;
	}

	private void Signs(PlayerPawn pmo)
	{
		if (!Tracked(pmo) || pmo.health <= 0 || pmo.AttackPos == pmo.OffhandPos) return;
		double ps = level.pixelstretch;
		if (ps < 0.1) ps = 1.2;
		// BOTH FISTS UP: a pose. Looked for first, so that it is not taken for one fist up ("stay") twice over.
		// (a hand with something to do gives no order: enginehands.zs)
		bool busy0 = Busy(pmo, 0), busy1 = Busy(pmo, 1);
		bool grips = (shut[0] && shut[1]) || ((shut[0] || shut[1]) && Bare(pmo.player, 0) && Bare(pmo.player, 1));
		if (!busy0 && !busy1 && grips && Up(pmo, 0, ps) && Up(pmo, 1, ps))
		{
			raised[0] = 0; raised[1] = 0;
			if (!bothSpent && ++bothUp >= HOLDFOR) { bothSpent = true; spent[0] = true; spent[1] = true; EventHandler.SendNetworkEvent("rsqco_pose"); }
			return;
		}
		bothUp = 0;
		if (!shut[0] || !shut[1]) bothSpent = false;
		for (int h = 0; h < 2; h++)
		{
			if (!shut[h]) { raised[h] = 0; pointed[h] = 0; spent[h] = false; farAt[h] = 0; continue; }
			if (h == 0 ? busy0 : busy1) { raised[h] = 0; pointed[h] = 0; farAt[h] = 0; spent[h] = true; continue; }      // (nor when it has just let go: open it first)
			// (Pad A is Use as well: the press that told him to stay or to come along is not also a sign, or drawing the hand back said "come" on top of it. marine.zs Used)
			RSQCO_Marine told = h == 0 ? Him() : null;
			if (told != null && told.usedTic > 0 && level.maptime - told.usedTic < USEDFOR) { spent[h] = true; continue; }
			if (spent[h] || !Bare(pmo.player, h)) continue;
			Vector3 at = h == 0 ? pmo.AttackPos : pmo.OffhandPos;
			Vector3 r = at - (pmo.pos.xy, pmo.player.viewz);
			double ahead = r.x * cos(pmo.angle) + r.y * sin(pmo.angle), flat = r.xy.Length(), tall = r.z * ps;
			Vector3 ap = h == 0 ? pmo.AttackDir(pmo, pmo.angle, pmo.pitch) : pmo.OffhandDir(pmo, pmo.angle, pmo.pitch);
			double yaw = ap.x, pit = ap.y;
			bool steady = abs(Actor.DeltaAngle(yaw, wasYaw[h])) < POINTSTEADY && abs(pit - wasPit[h]) < POINTSTEADY;
			wasYaw[h] = yaw; wasPit[h] = pit;

			// A FIST UP: over the eyes and before them, so it is no reach over the shoulder
			raised[h] = (tall > 3.5 && ahead > 3 && flat < 18) ? raised[h] + 1 : 0;
			if (raised[h] >= HOLDFOR) { spent[h] = true; EventHandler.SendNetworkEvent("rsqco_stay"); continue; }

			// A HAND DRAWN IN: how far out it has been since the grip shut, and how fast it came back
			if (flat > farAt[h] || level.maptime - farTic[h] > PULLTICS) { farAt[h] = flat; farTic[h] = level.maptime; }
			if (farAt[h] > PULLFROM && flat < farAt[h] - PULL && tall < 3.5) { spent[h] = true; EventHandler.SendNetworkEvent("rsqco_come"); continue; }

			// (a fist held out at HIM from near by is a fist bump, not "go there": bump.zs)
			RSQCO_Marine buddy = Him();
			if (buddy != null && buddy.BumpAsked(pmo, at)) { pointed[h] = 0; continue; }

			// AN ARM OUT, and still
			// (below 3.5 up: from there up it is A FIST UP, above, and the two are not to be both at once now the reach is shorter)
			pointed[h] = (steady && ahead > POINTAHEAD && flat > POINTOUT && tall < 3.5 && tall > -18) ? pointed[h] + 1 : 0;
			if (pointed[h] < HOLDFOR) continue;
			FLineTraceData tr;
			if (!pmo.LineTrace(yaw, RSQCO_Marine.MW_POINT, pit, TRF_ABSPOSITION | TRF_THRUACTORS, at.z, at.x, at.y, tr) || tr.HitType == TRACE_HitNone || tr.Distance < 60) { pointed[h] = 0; continue; }
			spent[h] = true;
			Vector3 to = tr.HitLocation;
			if (tr.HitType == TRACE_HitWall) to.xy -= (cos(yaw), sin(yaw)) * 32.0;      // not into the wall: a step short of it
			EventHandler.SendNetworkEvent("rsqco_go", int(to.x * 8), int(to.y * 8), int(to.z * 8));
		}
	}

	override void WorldTick()
	{
		if (!playeringame[consoleplayer]) return;
		let pmo = players[consoleplayer].mo;
		if (pmo == null || Him() == null) return;
		if (cvHands == null) cvHands = CVar.FindCVar("rsqco_hands");
		if (cvHands != null && !cvHands.GetBool()) return;
		Signs(pmo);
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		// (his options' row and a bound key: the only one of these that may be typed, for it gives him no order)
		if (e.Name == "rsqco_levels_show")
		{
			let hm = Him();
			if (hm != null && e.Player >= 0 && e.Player < MAXPLAYERS && playeringame[e.Player] && players[e.Player].mo == hm.leader) hm.LevelScreen();
			return;
		}
		if (e.IsManual || e.Name.IndexOf("rsqco_") != 0) return;
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		if (e.Name == "rsqco_grip")
		{
			if (e.Args[0] < 0 || e.Args[0] > 1) return;
			gripOf[n * 2 + e.Args[0]] = e.Args[1] != 0;
			if (n == consoleplayer) shut[e.Args[0]] = e.Args[1] != 0;
			return;
		}
		let him = Him();
		let pmo = players[n].mo;
		if (him == null || pmo == null || pmo != him.leader || pmo.health <= 0) return;
		if (e.Name == "rsqco_stay") him.Order(RSQCO_Marine.O_STAY, him.pos);
		else if (e.Name == "rsqco_come") him.Order(RSQCO_Marine.O_COME, him.pos);
		else if (e.Name == "rsqco_go") him.Order(RSQCO_Marine.O_GO, (e.Args[0] / 8.0, e.Args[1] / 8.0, e.Args[2] / 8.0));
		else if (e.Name == "rsqco_pose") him.PoseAsk();
	}
}
