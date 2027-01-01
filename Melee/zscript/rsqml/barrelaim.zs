// barrelaim.zs -- POINT AND THROW, ANY BLOW, THE LANDING RING (owner 2026-12-12 20:01: "Barrel throwing was never
// satisfying, it was hard to get an idea of where I was going to end up throwing it. Our punch hook or uppercut never
// reliably launched a barrel. I'd love a new solution to this, anything you can muster up I'm sure will be better than
// what I have."). His picks, as given:
//   THROW = POINT AND PULL THE TRIGGER (lightgun style). While a hand carries a barrel (RSQ Distance Grab's carry), a
//     LANDING RING shows where that hand points; that hand's TRIGGER sends the barrel there. Swinging no longer throws a
//     barrel (Distance Grab still swing-throws everything else); letting go of the grip still sets it down.
//   A FLOOR BARREL: ANY BLOW LAUNCHES IT -- a punch (jab, hook, uppercut), the gun-butt shove, the butt strike, the pistol
//     whip, the Whip's lash, BD22 VR's axe -- any strike that touches it, with a GENEROUS reach, sends it AT WHATEVER YOU
//     ARE LOOKING AT.
//   THE PREVIEW: the landing ring (on the floor where it lands, or on the monster it will hit) and a TARGET WORD over that
//     monster (RSQ VisualRewards' held monster word). For a floor barrel the ring shows at the gaze target while a
//     striking hand is near a barrel.
//
// THE AIM (Solve): a ray -- from the carrying hand along where it points (the engine's own aim for that hand, AttackDir /
// OffhandDir, as its gun shoots), or from the eyes along the view for a struck barrel. The target is the living monster
// nearest that ray inside Aim Cone (rsqml_barrel_cone, 9 degrees off its edge), in sight, within RSQML_FlyingBarrel.REACH;
// else where the ray meets the map (a floor, a wall, a ceiling; a sky, or nothing within reach: the floor under the
// ray's end). The barrel then flies THERE (barrelfly.zs LaunchTo: guided onto a monster, an exact lob onto a point), so
// what the ring shows is where it goes. The monster pick runs every PICK_EVERY tics (a blockmap walk of REACH); the ray
// every tic, one LineTrace.
// THE RING (RSQML_LandingRing): Melee's own flat ring (MLBR, tools/landring.py), additive, full bright, pulsing and
// turning; red on a monster (at its feet, its width), amber on a floor, a ceiling or a wall (laid on it). Drawn by
// Melee, so it needs no other mod. One per player per slot (the main hand's carry, the off hand's, the gaze), placed each
// tic and gone the tic it is not. Landing Ring (rsqml_barrel_ring, user) hides it.
// THE WORD: "BOOM!" over the ringed monster, held while it is ringed (RSQVR_Service "word.hold" / "word.clear", by name;
// nothing without RSQ VisualRewards). Target Word (rsqml_barrel_word, user).
// THE TRIGGER (InputProcess): the key bound to +attack is the main hand's trigger, +oh_attack the off hand's (the
// owner's own bindings, read through Bindings, as the Tactical Rig's keyring reads the off trigger). While that hand
// carries a barrel the press is EATEN (the gun or fist in it does not fire) and sent as rsqml_bthrow; its release is
// eaten too. Distance Grab lets go of the barrel ("hold.handoff") and it is launched to the ring. A short buzz.
// ANY BLOW (Struck): every strike path calls Struck with the striking point's path this tic: gloves.zs Swing (any punch),
// shove.zs BarrelShove, club.zs Tick (the butt strike, the pistol whip), and other mods through RSQML_Service
// "barrel.struck" (service.zs). The nearest standing barrel whose middle is within Blow Reach (rsqml_barrel_reach, 44
// map units) of that path, moving toward it, with no wall between, is launched to the gaze target. One launch per hand
// per COOLDOWN tics, so one blow read by two paths (the shove and the butt strike share the gun hand) launches once.
// A hand that carries something strikes nothing. A barrel a hand carries is never struck.
// OWNERSHIP: Melee owns the launch. RSQ Distance Grab asks "barrel.point" (service.zs): 1 while Point And Throw Barrels
// is on, and it then sets a let-go barrel down and its Barrel Lock-On stands down. Without Melee, Distance Grab throws as
// it always did. With both new rows off, the old paths (the trigger's paint, the uppercut, Launch) are as they were.
// NETPLAY (QuestZDoom has none; nothing here makes it worse): the carrying hand's aim is the camera player's, sent as
// rsqml_baim (hand, yaw x 100, pitch x 100) while it carries a barrel; the trigger as rsqml_bthrow; everything decided
// in play from those.
// Code only (2026-12-12): not compiled here, not run. Test lines in the hand-back.
class RSQML_BarrelAim : StaticEventHandler
{
	enum ESlot { S_MAIN, S_OFF, S_GAZE, SLOTS }
	enum ESurf { SURF_NONE, SURF_FLOOR, SURF_CEIL, SURF_WALL, SURF_MON }
	const PICK_EVERY = 3;      // tics between two monster picks on one slot
	const NEAR_PAD = 32.0;     // the gaze ring shows while a striking hand is within Blow Reach + this of a barrel's middle
	const LINGER = 8;          // tics it stays after the hand leaves (no flicker at the edge)
	const COOLDOWN = 8;        // tics a hand's blow may launch only once
	const AIM_FRESH = 12;      // tics a carrying hand's sent aim stands
	const RESEND = 6;          // an unchanged aim is sent again this often
	const WORD = "BOOM!";
	const C_WORD = 0xFF3A20;

	Actor tMon[MAXPLAYERS * 3];
	Vector3 tAt[MAXPLAYERS * 3];
	int tSurf[MAXPLAYERS * 3];
	double tAng[MAXPLAYERS * 3];      // a wall's facing (the ring is laid on it)
	int pickTic[MAXPLAYERS * 3];
	bool live[MAXPLAYERS * 3];
	RSQML_LandingRing ring[MAXPLAYERS * 3];
	Actor wordMon[MAXPLAYERS];
	int gazeTill[MAXPLAYERS];
	bool idle[MAXPLAYERS];             // no living player in this seat, and nothing of his left up
	// per player and hand
	Vector3 aimDir[MAXPLAYERS * 2];
	int aimTic[MAXPLAYERS * 2];        // maptime + 1 it last came, 0 never
	bool carry[MAXPLAYERS * 2];        // that hand carries a barrel Point And Throw sends (read by InputProcess)
	Actor heldB[MAXPLAYERS * 2];       // the barrel it carries (never struck)
	int blowTic[MAXPLAYERS * 2];       // maptime + 1 of its last blow's launch
	// the sender (this machine's player)
	double sentYaw[2], sentPit[2];
	int sentTic[2];
	ui bool eatDown[2];

	// a debug line's name for a: its class, or none (a Name and a String do not share a ?: )
	static String Who(Actor a, String none) { return a ? String.Format("%s", a.GetClassName()) : none; }

	static RSQML_BarrelAim Get() { return RSQML_BarrelAim(StaticEventHandler.Find("RSQML_BarrelAim")); }

	static bool LaunchOn() { return RSQML.MV((rsqml_barrel_launch ? 1 : 0)) != 0; }
	// 2027-01-01 (owner: "we had a head-based 'target'ing for throwing barrels but it was always kinda jank"): THE ARM THROWS IT, unless he asks for the look and the trigger again. Off here, RSQ Distance Grab throws a carried
	// barrel by its own swing and hands it to barrelfly.zs Launch, as it did before the ring was made
	static bool ArmOn() { return RSQML.MV((rsqml_barrel_arm ? 1 : 0)) != 0; }
	static bool PointOn() { return LaunchOn() && !ArmOn() && RSQML.MV((rsqml_barrel_point ? 1 : 0)) != 0; }
	static bool AnyBlowOn() { return LaunchOn() && RSQML.MV((rsqml_barrel_anyblow ? 1 : 0)) != 0; }
	// the old trigger paint (gloves.zs PaintTick) still has a use while either new row is off: it aims the old uppercut,
	// shove and whip launch (Any Blow off) or Distance Grab's swing throw (Point And Throw off)
	static bool PaintWanted() { return !(PointOn() && AnyBlowOn()); }
	static double BlowReach() { return clamp(rsqml_barrel_reach, 8.0, 128.0); }
	static double ConeDeg() { return clamp(rsqml_barrel_cone, 0.0, 30.0); }

	// what RSQ Distance Grab's hand h carries, when it is a barrel (asked by name; null without Distance Grab, or an
	// older one that does not answer "hold.thing")
	static Actor HeldBarrel(PlayerPawn pmo, int h)
	{
		if (!pmo) return null;
		let tsim = RSQML_Sim.Get();   // told by Distance Grab (core.zs HAND STATE TOLD BY ITS OWNER): not asked
		if (tsim && (h == 0 || h == 1) && tsim.toldKnown[h] && pmo.player == players[consoleplayer])
			return RSQML_Gloves.IsBarrel(tsim.toldThing[h]) ? tsim.toldThing[h] : null;
		let dg = RSQML.Svc("RSQDG_ThrowService");
		if (!dg) return null;
		let a = Actor(dg.GetObject("hold.thing", "", h, 0, pmo));
		return RSQML_Gloves.IsBarrel(a) ? a : null;
	}

	// ---- every tic ---------------------------------------------------------------------------------------------
	override void WorldTick()
	{
		SendAim();
		bool point = PointOn(), blow = AnyBlowOn();
		int now = level.maptime;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			PlayerPawn pmo = null;
			if (playeringame[pn]) pmo = players[pn].mo;
			if (!pmo || pmo.health <= 0)
			{
				if (idle[pn]) continue;   // put away already
				idle[pn] = true;
				for (int k = 0; k < SLOTS; k++) Hide(pn * SLOTS + k);
				for (int h = 0; h < 2; h++) { carry[pn * 2 + h] = false; heldB[pn * 2 + h] = null; }
				Words(pmo, pn);
				continue;
			}
			idle[pn] = false;
			bool carrying = false;
			for (int h = 0; h < 2; h++)
			{
				int i = pn * 2 + h, s = pn * SLOTS + h;
				Actor b = HeldBarrel(pmo, h);
				heldB[i] = b;
				carry[i] = point && b != null;
				if (!carry[i]) { Hide(s); continue; }
				carrying = true;
				// 2026-12-12 code read (combined rig round 4, B2): in VR, no ring until the hand's own aim has come -- the
				// eyes' ray stood in for it on the catch tic and ringed the dummy the hand was not pointing at (HandRay)
				// THE RING GOES WHERE YOU LOOK, CARRIED OR NOT (owner 2026-12-15 06:26: "when i pick up the barrel with offhand
				// i control it with offhand? i can't aim it like this"; 07:07: "it should always go where im looking"). Until
				// then a carried barrel's ring followed the carrying hand's ray (HandRay); now the eyes', as a floor barrel's.
				GazeRay(pmo);
				Solve(s, pmo, rayFrom, rayDir);
				Show(s, pmo);
			}
			int g = pn * SLOTS + S_GAZE;
			// 2026-12-12 code read (combined rig round 4, B2: the trigger throw went to the off hand's ring, the floor at
			// (1512 -3922), while a second ring -- the gaze ring, up since a leftover floor barrel stood by the free main hand
			// -- sat red on the dummy with the BOOM word over it; the player sees the red ring and the word, the trigger sends
			// the barrel to the carrying hand's). WHILE A HAND CARRIES A BARREL THE GAZE RING STANDS DOWN: one ring, the one
			// the trigger uses, and the word over its monster only. A blow on a floor barrel meanwhile still launches it to
			// the gaze target (Struck solves it then), with no preview.
			if (blow && !carrying && ((now + pn) & 1) == 0 && NearBarrel(pmo)) gazeTill[pn] = now + LINGER;
			if (blow && !carrying && gazeTill[pn] > 0 && now <= gazeTill[pn])
			{
				Solve(g, pmo, RSQML_Hands.EyePos(pmo), GazeDir(pmo));
				Show(g, pmo);
			}
			else { gazeTill[pn] = 0; Hide(g); }
			Words(pmo, pn);
		}
	}

	override void WorldUnloaded(WorldEvent e)
	{
		for (int s = 0; s < MAXPLAYERS * SLOTS; s++) { live[s] = false; tMon[s] = null; ring[s] = null; }
		for (int pn = 0; pn < MAXPLAYERS; pn++) { wordMon[pn] = null; gazeTill[pn] = 0; idle[pn] = false; }
		for (int i = 0; i < MAXPLAYERS * 2; i++) { carry[i] = false; heldB[i] = null; aimTic[i] = 0; blowTic[i] = 0; }
	}

	// the view's direction, as a trace from the eyes builds it (P_LineTrace: cos pitch cos angle, cos pitch sin angle,
	// -sin pitch)
	static Vector3 GazeDir(PlayerPawn pmo)
	{
		double cp = cos(pmo.pitch);
		return (cp * cos(pmo.angle), cp * sin(pmo.angle), -sin(pmo.pitch));
	}

	// the carrying hand's ray, into rayFrom / rayDir (two fields, not two Vector3 returns: QZD 17.3's VM faults on a
	// function returning several Vector3s): from the hand (HandSync's), along its sent aim; out of VR (the desktop, a rig),
	// or before its first aim arrives, from the eyes along the view
	// 2026-12-12 code read (round 4): true when the ray is the hand's own (false: the eyes' stand-in)
	Vector3 rayFrom, rayDir;
	bool HandRay(PlayerPawn pmo, int h)
	{
		int i = pmo.PlayerNumber() * 2 + h;
		Vector3 hp; bool ok;
		[hp, ok] = RSQML_Hands.Pos(pmo, h);
		bool fresh = aimTic[i] > 0 && level.maptime - (aimTic[i] - 1) <= AIM_FRESH && level.maptime >= aimTic[i] - 1;
		if (!ok || !fresh || !RSQML_ClubVR.InVR(pmo)) { rayFrom = RSQML_Hands.EyePos(pmo); rayDir = GazeDir(pmo); return false; }
		rayFrom = hp; rayDir = aimDir[i];
		return true;
	}

	// THE SENDER: this machine's carrying hands' aim (the engine's own, as its gun in that hand would fire), while each
	// carries a barrel, when it changed or every RESEND tics
	private void SendAim()
	{
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !playeringame[consoleplayer]) return;
		let mo = players[consoleplayer].mo;
		if (!mo || mo.health <= 0 || !RSQML_ClubVR.InVR(mo)) return;
		for (int h = 0; h < 2; h++)
		{
			if (!carry[consoleplayer * 2 + h]) continue;
			Vector3 ap = h == 0 ? mo.AttackDir(mo, mo.angle, mo.pitch) : mo.OffhandDir(mo, mo.angle, mo.pitch);
			int y = int(round(Actor.Normalize180(ap.x) * 100)), p = int(round(ap.y * 100));
			if (abs(y - sentYaw[h]) < 25 && abs(p - sentPit[h]) < 25 && level.maptime - sentTic[h] < RESEND && level.maptime >= sentTic[h]) continue;
			sentYaw[h] = y; sentPit[h] = p; sentTic[h] = level.maptime;
			EventHandler.SendNetworkEvent("rsqml_baim", h, y, p);
		}
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player < 0 || e.Player >= MAXPLAYERS) return;
		int h = e.Args[0];
		if (h < 0 || h > 1) return;
		if (e.Name ~== "rsqml_baim")
		{
			double yaw = e.Args[1] / 100.0, pit = e.Args[2] / 100.0;
			int i = e.Player * 2 + h;
			aimDir[i] = (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit));
			aimTic[i] = level.maptime + 1;
		}
		else if (e.Name ~== "rsqml_bthrow") TriggerThrow(e.Player, h);
	}

	// ---- THE TRIGGER (ui): that hand's fire key, while it carries a barrel, is the throw ------------------------------
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		String cmd = Bindings.GetBinding(e.KeyScan);
		int h = cmd ~== "+attack" ? 0 : (cmd ~== "+oh_attack" ? 1 : -1);
		if (h < 0) return false;
		if (e.Type == InputEvent.Type_KeyUp)
		{
			if (!eatDown[h]) return false;
			eatDown[h] = false;
			return true;
		}
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS || !carry[consoleplayer * 2 + h]) return false;
		eatDown[h] = true;
		EventHandler.SendNetworkEvent("rsqml_bthrow", h);
		return true;
	}

	// the press arrives (play): Distance Grab lets go, the barrel flies to the ring
	void GazeRay(PlayerPawn pmo)
	{
		rayFrom = RSQML_Hands.EyePos(pmo);
		rayDir = GazeDir(pmo);
	}
	void TriggerThrow(int pn, int h)
	{
		if (!playeringame[pn] || !PointOn()) return;
		let pmo = players[pn].mo;
		if (!pmo || pmo.health <= 0) return;
		Actor b = HeldBarrel(pmo, h);
		if (!b) return;
		int s = pn * SLOTS + h;
		// 2026-12-12 code read (combined rig round 4, B2): THE LAUNCH TAKES THE RING'S TARGET AS IT STANDS, MONSTER FIRST.
		// The ring's monster is picked every PICK_EVERY tics, so a ring with none is picked again now on the same ray (a
		// monster that came into the cone since); and the target is read BEFORE Distance Grab lets go -- the hand-off
		// may end this hand's carry, and nothing it sets off may leave the launch a stale point.
		if (!live[s]) { GazeRay(pmo); Solve(s, pmo, rayFrom, rayDir); }
		else if (!tMon[s] || tMon[s].health <= 0)
		{
			GazeRay(pmo);
			pickTic[s] = level.maptime - PICK_EVERY;
			Solve(s, pmo, rayFrom, rayDir);
		}
		Actor mon = tMon[s];
		Vector3 at = tAt[s];
		if (RSQML.Debug() > 0)
			Console.Printf("RSQML trigger t%d (%s hand): the ring's target %s at (%.0f %.0f %.0f)", level.maptime, h ? "off" : "main",
				Who(mon, tSurf[s] == SURF_WALL ? "a wall" : tSurf[s] == SURF_CEIL ? "a ceiling" : "the floor"), at.x, at.y, at.z);
		let dg = RSQML.Svc("RSQDG_ThrowService");
		if (!dg || dg.GetInt("hold.handoff", "", h, 0, pmo) != 1) return;
		if (!b || b.health <= 0) return;
		if (mon && mon.health <= 0) mon = null;
		if (!RSQML_FlyingBarrel.LaunchTo(pmo, b, mon, at, "point throw", h)) return;
		RSQ_Buzz.Start(pmo, h, 0.6, 5);
		Flare(mon, at);
		if (RSQML.Debug() > 0) Console.Printf("RSQML point throw (%s hand) t%d: to %s", h ? "off" : "main", level.maptime, Who(mon, "the ring"));
		carry[pn * 2 + h] = false;
		Hide(s);
	}

	// ---- THE AIM -------------------------------------------------------------------------------------------------
	// the monster nearest the ray inside Aim Cone (off its edge: a near monster is wide), in the player's sight, in reach
	Actor PickMonster(PlayerPawn pmo, Vector3 from, Vector3 dir)
	{
		double cone = ConeDeg(), reach = RSQML_FlyingBarrel.REACH;
		Actor best = null;
		double bestA = cone + 0.001;
		let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z - reach, 2 * reach, reach, false);
		while (it.Next())
		{
			let a = it.thing;
			if (!RSQML.IsFoe(pmo, a) || a.bDORMANT) continue;
			Vector3 to = a.pos + (0, 0, a.height * 0.5) - from;
			double d = to.Length();
			if (d < 1 || d > reach) continue;
			double ang = acos(clamp((to / d) dot dir, -1.0, 1.0)) - atan(a.radius / d);
			if (ang < 0) ang = 0;
			if (ang >= bestA || !pmo.CheckSight(a, SF_IGNOREVISIBILITY)) continue;
			best = a; bestA = ang;
		}
		return best;
	}

	// slot s's target from this ray: a monster (PickMonster, every PICK_EVERY tics), else where the ray meets the map
	void Solve(int s, PlayerPawn pmo, Vector3 from, Vector3 dir)
	{
		int now = level.maptime;
		if (dir.Length() < 0.0001) dir = GazeDir(pmo);
		dir = dir.Unit();
		if (!live[s] || now - pickTic[s] >= PICK_EVERY || now < pickTic[s] || !tMon[s] || tMon[s].health <= 0)
		{
			if (!live[s] || now - pickTic[s] >= PICK_EVERY || now < pickTic[s])
			{
				pickTic[s] = now;
				tMon[s] = PickMonster(pmo, from, dir);
			}
			else if (tMon[s] && tMon[s].health <= 0) tMon[s] = null;
		}
		live[s] = true;
		if (tMon[s])
		{
			tSurf[s] = SURF_MON;
			tAt[s] = tMon[s].pos + (0, 0, tMon[s].height * 0.5);
			return;
		}
		double reach = RSQML_FlyingBarrel.REACH;
		FLineTraceData t;
		pmo.LineTrace(VectorAngle(dir.x, dir.y), reach, VectorAngle(dir.xy.Length(), -dir.z), TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, t);
		Vector3 end = from + dir * reach;
		if (t.HitType == TRACE_HitFloor) { tSurf[s] = SURF_FLOOR; tAt[s] = t.HitLocation; return; }
		if (t.HitType == TRACE_HitCeiling && !(t.HitSector && t.HitSector.GetTexture(Sector.ceiling) == skyflatnum))
		{
			tSurf[s] = SURF_CEIL; tAt[s] = t.HitLocation; return;
		}
		if (t.HitType == TRACE_HitWall && t.HitLine)
		{
			Vector2 n = (t.HitLine.delta.y, -t.HitLine.delta.x);
			if (n.Length() > 0.001) n = n.Unit(); else n = -dir.xy;
			if (t.LineSide == 1) n = -n;   // the back side's face
			tSurf[s] = SURF_WALL; tAt[s] = t.HitLocation; tAng[s] = VectorAngle(n.x, n.y);
			return;
		}
		// a sky, or nothing within reach: the floor under where the ray ends (or under the sky it met)
		if (t.HitType != TRACE_HitNone) end = t.HitLocation;
		let sec = level.PointInSector(end.xy);
		tSurf[s] = SURF_FLOOR;
		tAt[s] = (end.x, end.y, sec ? sec.floorplane.ZatPoint(end.xy) : end.z);
	}

	// ---- THE RING AND THE WORD -----------------------------------------------------------------------------------
	void Show(int s, PlayerPawn pmo)
	{
		if (RSQML_Club.UserI(pmo, 'rsqml_barrel_ring', 1) == 0) { DropRing(s); return; }
		let r = ring[s];
		if (!r)
		{
			r = RSQML_LandingRing(Actor.Spawn("RSQML_LandingRing", tAt[s], NO_REPLACE));
			ring[s] = r;
			if (!r) return;
			if (RSQML.Debug() > 0)
				Console.Printf("RSQML barrel ring up t%d (%s): %s at (%.0f %.0f %.0f)", level.maptime, (s % SLOTS) == S_GAZE ? "gaze" : (s % SLOTS) == S_OFF ? "off hand" : "main hand",
					Who(tMon[s], tSurf[s] == SURF_WALL ? "a wall" : tSurf[s] == SURF_CEIL ? "a ceiling" : "the floor"), tAt[s].x, tAt[s].y, tAt[s].z);
		}
		r.Put(tSurf[s], tMon[s], tAt[s], tAng[s]);
	}

	void DropRing(int s)
	{
		if (ring[s]) ring[s].Destroy();
		ring[s] = null;
	}

	void Hide(int s)
	{
		DropRing(s);
		live[s] = false;
		tMon[s] = null;
	}

	// one word per player, over the first ringed monster (the main hand's, the off hand's, the gaze's)
	void Words(PlayerPawn pmo, int pn)
	{
		Actor want = null;
		if (pmo && pmo.health > 0 && RSQML_Club.UserI(pmo, 'rsqml_barrel_word', 1) != 0)
			for (int k = 0; k < SLOTS && !want; k++)
			{
				int s = pn * SLOTS + k;
				if (live[s] && tMon[s] && tMon[s].health > 0) want = tMon[s];
			}
		if (want == wordMon[pn]) return;
		let vr = RSQML.Svc("RSQVR_Service");
		if (vr && wordMon[pn]) vr.GetInt("word.clear", WORD, 0, 0, wordMon[pn]);
		wordMon[pn] = want;
		if (vr && want) vr.GetInt("word.hold", WORD, C_WORD, 1.0, want);
		if (RSQML.Debug() > 0) Console.Printf("RSQML barrel target t%d: %s%s", level.maptime, Who(want, "none"), vr ? "" : " (no RSQ VisualRewards: no word)");
	}

	// RSQ Glow In The Dark's flare on the target's sector as the barrel leaves (by name; nothing without it)
	static void Flare(Actor mon, Vector3 at)
	{
		let gd = RSQML.Svc("RSQGD_Service");
		if (!gd || gd.GetClassName() != 'RSQGD_Service') return;
		int si = -1;
		if (!mon) { let sec = level.PointInSector(at.xy); if (sec) si = sec.Index(); }
		if (mon || si >= 0) gd.GetInt("event.flare", "", si, mon ? double(RSQML_LandingRing.C_MON) : double(RSQML_LandingRing.C_FLOOR), mon);
	}

	// ---- ANY BLOW ------------------------------------------------------------------------------------------------
	// the nearest standing barrel whose middle is within reach of the path a -> b, that path moving toward it (or on
	// it), no wall between; not one a hand carries
	Actor NearestBarrel(PlayerPawn pmo, Vector3 a, Vector3 b, double reach)
	{
		int pn = pmo.PlayerNumber();
		Actor ex0 = heldB[pn * 2], ex1 = heldB[pn * 2 + 1];
		Vector3 ab = b - a;
		double l2 = ab dot ab;
		Vector3 c0 = (a + b) * 0.5;
		double r = reach + sqrt(l2) * 0.5 + 64;
		Actor best = null;
		double bestD = reach;
		let it = BlockThingsIterator.CreateFromPos(c0.x, c0.y, c0.z - r, 2 * r, r, false);
		while (it.Next())
		{
			let t = it.thing;
			if (!t || t == ex0 || t == ex1 || !RSQML_Gloves.IsBarrel(t)) continue;
			Vector3 c = t.pos + (0, 0, t.height * 0.5);
			double f = l2 > 0.0001 ? clamp(((c - a) dot ab) / l2, 0.0, 1.0) : 1.0;
			Vector3 p = a + ab * f;
			double d = (c - p).Length();
			if (d > bestD) continue;
			// moving toward it: a blow drawn back past a barrel is no blow on it (touching it always is)
			if (l2 > 0.25 && d > t.radius + 8 && ((c - a) dot ab) <= 0) continue;
			if (!RSQML_Gloves.ClearPath(pmo, p, t)) continue;
			best = t; bestD = d;
		}
		return best;
	}

	// a striking hand near a standing barrel (the gaze ring shows): each hand that carries nothing, from where it is (out
	// of VR, the chest, for the main hand)
	bool NearBarrel(PlayerPawn pmo)
	{
		int pn = pmo.PlayerNumber();
		double r = BlowReach() + NEAR_PAD;
		for (int h = 0; h < 2; h++)
		{
			if (heldB[pn * 2 + h] || RSQML_Gloves.Carrying(pmo, h)) continue;
			Vector3 hp; bool ok;
			[hp, ok] = RSQML_Hands.Pos(pmo, h);
			if (!ok)
			{
				if (h == 1) continue;
				hp = pmo.pos + (0, 0, pmo.height * 0.5);
			}
			let it = BlockThingsIterator.CreateFromPos(hp.x, hp.y, hp.z - r, 2 * r, r, false);
			while (it.Next())
			{
				let t = it.thing;
				if (!t || t == heldB[pn * 2] || t == heldB[pn * 2 + 1] || !RSQML_Gloves.IsBarrel(t)) continue;
				if ((t.pos + (0, 0, t.height * 0.5) - hp).Length() <= r) return true;
			}
		}
		return false;
	}

	// THE ONE ENTRY EVERY BLOW CALLS. pmo's hand (0 main, 1 off) struck along a -> b this tic (map units); how names the
	// blow ("jab", "hook", "uppercut", "gun-butt shove", "butt strike", "pistol whip"; another mod's: "mod: <what>").
	// known: a barrel the blow already met (another mod's own hit): launched without the reach test. reach 0: Blow Reach.
	// True: a barrel was launched (to the gaze target: the ring the player saw, or solved now).
	static bool Struck(PlayerPawn pmo, Vector3 a, Vector3 b, String how, int hand, Actor known = null, double reach = 0)
	{
		let me = Get();
		if (!me || !pmo || !pmo.player || pmo.health <= 0 || !AnyBlowOn() || hand < 0 || hand > 1) return false;
		int pn = pmo.PlayerNumber();
		if (pn < 0 || pn >= MAXPLAYERS) return false;
		int i = pn * 2 + hand, now = level.maptime;
		if (me.blowTic[i] > 0 && now - (me.blowTic[i] - 1) < COOLDOWN && now >= me.blowTic[i] - 1) return false;
		if (me.heldB[i] || RSQML_Gloves.Carrying(pmo, hand)) return false;   // a carrying hand strikes nothing
		if (reach <= 0) reach = BlowReach();
		Actor bar = known;
		if (bar && (!RSQML_Gloves.IsBarrel(bar) || bar == me.heldB[pn * 2] || bar == me.heldB[pn * 2 + 1])) return false;
		if (!bar) bar = me.NearestBarrel(pmo, a, b, reach);
		if (!bar) return false;
		int g = pn * SLOTS + S_GAZE;
		if (!me.live[g]) me.Solve(g, pmo, RSQML_Hands.EyePos(pmo), GazeDir(pmo));
		Actor mon = me.tMon[g];
		Vector3 at = me.tAt[g];
		if (!RSQML_FlyingBarrel.LaunchTo(pmo, bar, mon, at, how, hand)) return false;
		me.blowTic[i] = now + 1;
		Flare(mon, at);
		if (RSQML.Debug() > 0) Console.Printf("RSQML any blow t%d: %s (%s hand) launched a barrel to %s", now, how, hand ? "off" : "main", Who(mon, "the gaze point"));
		return true;
	}
}

// THE LANDING RING (2026-12-12; barrelaim.zs above). Placed by RSQML_BarrelAim every tic it shows; a tic without that and
// it is gone (so a save, a load or a handler that stops placing it never leaves one behind). Pulses and turns on its own.
// Saved with the level like any actor: the class stays for old saves.
class RSQML_LandingRing : Actor
{
	const RING_PX = 112.0;         // the band's middle across MLBR's frames, pixels (tools/landring.py: 2 x R)
	const FLOOR_R = 26.0;          // on a floor, a ceiling or a wall: its radius, map units
	const MON_PAD = 10.0;          // on a monster: its radius + this
	const C_MON = 0xFF2A1C;        // red: it will hit that monster
	const C_FLOOR = 0xFFA41C;      // amber: it lands there
	int seen;
	double base;

	Default
	{
		RenderStyle "AddShaded"; Radius 1; Height 1; Alpha 0.9;
		+NOINTERACTION +NOBLOCKMAP +BRIGHT +NOGRAVITY +NOTONAUTOMAP +DONTSPLASH +NOTELEPORT +FLATSPRITE +ROLLSPRITE +ROLLCENTER
	}
	States { Spawn: MLBR A -1 Bright; Stop; }

	void Put(int surf, Actor mon, Vector3 at, double wallAng)
	{
		bool fresh = seen == 0;
		seen = level.maptime;
		Vector3 p = at;
		bool wall = surf == RSQML_BarrelAim.SURF_WALL && !mon;
		if (mon) p = (mon.pos.x, mon.pos.y, mon.pos.z + 1);
		else if (surf == RSQML_BarrelAim.SURF_CEIL) p.z -= 1;
		else if (wall) p = p + (Actor.AngleToVector(wallAng, 1.5), 0);
		else p.z += 1;
		bWallSprite = wall;
		bFlatSprite = !wall;
		if (wall) angle = wallAng;
		frame = mon ? 1 : 0;
		base = (mon ? mon.radius + MON_PAD : FLOOR_R) * 2.0 / RING_PX;
		SetShade(mon ? C_MON : C_FLOOR);
		SetOrigin(p, !fresh);
		if (fresh) Pulse();
	}

	void Pulse()
	{
		double ph = level.maptime * 24.0;
		double k = base * (1.0 + 0.08 * sin(ph));
		scale = (k, k);
		alpha = 0.72 + 0.28 * sin(ph + 90);
		if (bWallSprite) roll += 3; else angle += 3;
	}

	override void Tick()
	{
		if (level.maptime - seen > 1 || level.maptime < seen) { Destroy(); return; }
		Pulse();
	}
}
