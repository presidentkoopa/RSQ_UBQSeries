// RSQ Companion: HE SITS A MAP OUT, AND HE SITS DOWN. Run on the rig: notes/TO_TEST.md.
//
// THE OWNER, 2026-12-24 17:24: "if you tell him to sit out a match there is a chance you come back and he is passed out on couch."
//   TOLD TO STAY IN THE BREAK ROOM (RSQ Arcade Systems' maps RSQAR00 to 09) as you leave it for a map, he is not in that map. Back in the
//   room he is on the couch nearest you: sat with a foot on his knee, or, one time in three (rsqco_passout), out cold on his back or his side.
//   Use on him, the order to come, or a shot fired near him: he gets up and comes along. Out cold, he stretches and yawns first.
//   Carried from map to map as his trust is: RSQCO_SatOut, a thing in your pockets that nothing shows.
//   RSQ Arcade Systems IS NOT CHANGED: its couches are found by their class (RSQAS_PropCouch2: lounge.zs; three seats 18 apart, its top 16
//   up, it faces its angle + 90), and a seat with somebody in it is left to them.
// ANYWHERE ELSE, when you have both stood still for SIT_AFTER tics and nothing is about, he sits down on the floor until you move.
//
// THE FILM: Carnegie Mellon 113_15, 114_05, 140_08, 140_04, 114_16, 82_05, 111_32 (tools/mocap/clips.txt, sheet_rest_moves.png). The snore is
// RSQ Arcade Systems' own (rsqas/pet_snore), there whenever its couch is.
// THIS LANE'S OWN: one in three, SIT_AFTER, how high he is lifted onto the seat, where in the film he leaves it.

class RSQCO_SatOut : Inventory
{
	int sat;                        // 0 no; 1 he has been told to stay in the room; 2 he is sitting a map out
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
}

extend class RSQCO_Body
{
	String restClip;                // sat or lying: the film that goes round while he is
	double restUp;                  // his hips are lifted this far, map units (a couch is higher than the filmed man's chair)
	double restFeet;                // ...and his feet
	bool resting, restFlat;         // restFlat: lying, so his head goes with his chest

	int RestFilm(int c)
	{
		if (restClip == "" || mv == null) return c;
		int r = mv.Find(restClip);
		return r < 0 ? c : r;
	}
	Vector3 RestHips(Vector3 p, double ps) { return p + (0, 0, restUp * ps); }
	Vector3 RestFoot(Vector3 p, double ps) { return p + (0, 0, restFeet * ps); }
	// (his knees bend the way his chest faces: up when he is on his back)
	Vector3 RestKnee(Vector3 knee, Vector3 chest) { return resting ? chest : knee; }
	void RestOver() { restClip = ""; restUp = 0; restFeet = 0; resting = false; restFlat = false; }
}

extend class RSQCO_Marine
{
	enum ERest { RS_NONE, RS_WAIT, RS_SEAT, RS_OUT, RS_UP, RS_FLOOR, RS_DOWN }
	const RS_SEATUP = 6.5;          // his hips in the film are 13 up; on a couch 16 high they are 19.5
	const RS_LIEUP = 18.0;          // lying: the couch's top, and the thickness of him
	const SIT_AFTER = 2100;         // tics both of you have stood (a minute)
	const SIT_LEASH = 64.0;

	int rsNow, rsTic, rsStill;
	bool rsRead, rsAsleep, rsUse;
	String rsClip;                  // the film he gets up in
	double rsYaw, rsUp, rsT0, rsT1, rsRate;
	Vector3 rsFrom, rsTo, rsYou;
	int nSatOut, nPassedOut, nFloor;
	transient CVar cvSitOut, cvPassOut;

	static bool InRoom() { return level.MapName.Left(5) ~== "RSQAR"; }

	// (handler.zs Ensure) is he sitting this map out?
	static bool SitsOut(PlayerPawn p)
	{
		if (p == null || InRoom()) return false;
		let k = RSQCO_SatOut(p.FindInventory("RSQCO_SatOut"));
		if (k == null || k.sat == 0) return false;
		CVar c = CVar.FindCVar("rsqco_sitout");
		if (c != null && !c.GetBool()) { k.sat = 0; return false; }
		k.sat = 2;
		return true;
	}

	bool OnRest() { return rsNow != RS_NONE; }
	bool RestHides() { return rsNow == RS_WAIT; }

	private void RestNote()
	{
		let k = RSQCO_SatOut(leader.FindInventory("RSQCO_SatOut"));
		int want = staying && !sent ? 1 : 0;
		if (k == null)
		{
			if (want == 0) return;
			leader.GiveInventory("RSQCO_SatOut", 1);
			k = RSQCO_SatOut(leader.FindInventory("RSQCO_SatOut"));
			if (k == null) return;
		}
		k.sat = want;
	}

	// nobody on this spot: the room's people are pictures that nothing collides with, so every actor is looked at, once
	private bool RestFree(Vector3 p, double r)
	{
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		int n = 0;
		while ((a = Actor(it.Next())) != null && n < 20000)
		{
			n++;
			if (a == self || a is "RSQCO_Part") continue;
			String nm = a.GetClassName();
			if (nm.Left(10) == "RSQAS_Prop" || nm == "RSQAS_ToyBlock" || a.bInvisible || a.sprite == 0) continue;
			if ((a.pos.xy - p.xy).Length() < r && a.pos.z < p.z + 40.0 && a.pos.z > p.z - 40.0) return false;
		}
		return true;
	}

	// the couch nearest you with room on it. True: he is on it
	private bool RestCouch()
	{
		String cn = "RSQAS_PropCouch2";
		class<Actor> cc = cn;
		if (cc == null) return false;
		Array<Actor> all;
		let it = ThinkerIterator.Create(cc);
		Actor a;
		while ((a = Actor(it.Next())) != null && all.Size() < 32) all.Push(a);
		if (cvPassOut == null) cvPassOut = CVar.FindCVar("rsqco_passout");
		int odds = cvPassOut != null ? cvPassOut.GetInt() : 33;
		bool cold = random[RSQCO_Idle](1, 100) <= odds;
		if (cold)
		{
			// he lies on the nearest that is all his; with somebody on every one of them he sits
			int whole = -1;
			for (int i = 0; i < all.Size(); i++) if ((whole < 0 || all[i].Distance2D(leader) < all[whole].Distance2D(leader)) && RestFree(all[i].pos, 34.0)) whole = i;
			if (whole < 0) cold = false;
			else { Actor his = all[whole]; all.Clear(); all.Push(his); }
		}
		while (all.Size() > 0)
		{
			int k = 0;
			for (int i = 1; i < all.Size(); i++) if (all[i].Distance2D(leader) < all[k].Distance2D(leader)) k = i;
			Actor c = all[k];
			all.Delete(k);
			double t = c.angle;
			Vector2 side = (cos(t), sin(t)), front = (-sin(t), cos(t));
			Vector3 mid = c.pos;
			if (cold)
			{
				bool back = random[RSQCO_Idle](0, 1) == 0;
				rsClip = back ? "outback" : "outside";
				rsT0 = back ? 110.0 : 130.0; rsT1 = back ? 185.0 : 225.0;      // (from when he is sat up in the film to when he is on his feet)
				rsYaw = t + (random[RSQCO_Idle](0, 1) == 0 ? 0.0 : 180.0);
				RestOn(mid + (front * 3.0, 0), (front, 0), RS_LIEUP);
				rsNow = RS_OUT; nPassedOut++;
				Say(String.Format("COUCH he is out cold, %s", back ? "on his back" : "on his side"));
				return true;
			}
			for (int s = 0; s < 3; s++)
			{
				Vector2 off = side * (s == 0 ? 18.0 : s == 1 ? -18.0 : 0.0);
				if (!RestFree(mid + (off, 0), 15.0)) continue;
				rsClip = "standup"; rsT0 = 22.0; rsT1 = 60.0;
				rsYaw = t + 90.0;
				RestOn(mid + (off + front * 2.0, 0), (front, 0), RS_SEATUP);
				rsNow = RS_SEAT;
				Say("COUCH he is sat on it");
				return true;
			}
		}
		return false;
	}

	private void RestOn(Vector3 p, Vector3 front, double lift)
	{
		// where he stands when he is up: before the couch, the nearest that has room
		rsTo = p + front * 40.0;
		for (int i = 0; i < 5; i++)
		{
			Vector3 q = p + front * (34.0 + 10.0 * i);
			if (PlaceAt((q.x, q.y, FloorAt(q.xy)))) { rsTo = pos; break; }
		}
		bThruActors = true;
		vel = (0, 0, 0);
		rsFrom = (p.x, p.y, FloorAt(p.xy));
		SetOrigin(rsFrom, false);
		rsUp = lift;
		angle = rsYaw; wantYaw = rsYaw;
		if (lgNow == LG_NONE) { staying = false; sent = false; if (body != null) body.snap = true; }      // (from the lounge he walks to it, and is still told what he was told)
	}

	// Use pressed at him, near by. (The couch's own blocks stand between a use line and him.)
	private bool RestTouched()
	{
		if (leader.player == null) return false;
		bool on = (leader.player.cmd.buttons & BT_USE) != 0;
		bool press = on && !rsUse;
		rsUse = on;
		if (leader.player.attackdown && Distance2D(leader) < 256.0) return true;
		return press && Distance2D(leader) < 88.0 && abs(DeltaAngle(leader.angle, leader.AngleTo(self))) < 60.0;
	}

	// (marine.zs Order, Used) an order while he rests gets him up, whichever it is but "stay"
	bool RestAsked(int what)
	{
		if (rsNow == RS_NONE || rsNow == RS_WAIT) return false;
		if (rsNow == RS_UP || rsNow == RS_DOWN) return true;
		if (what == O_STAY) return true;
		RestWake(1.2);
		return true;
	}

	void RestWake(double rate)
	{
		if (rsNow != RS_SEAT && rsNow != RS_OUT && rsNow != RS_FLOOR) return;
		rsAsleep = rsNow == RS_OUT;
		rsRate = rate;
		if (body == null || !body.captured) { RestEnd(); return; }
		body.restClip = "";
		if (rsNow == RS_OUT && body.MoveIn(rsClip)) body.shotRate = rate;
		else body.DoMove(rsClip, rsYaw, rate);
		rsNow = RS_UP; rsTic = level.maptime;
		Say("COUCH he gets up");
	}

	private void RestEnd()
	{
		rsNow = RS_NONE;
		bThruActors = false;
		if (body != null) body.RestOver();
		if (!TestMobjLocation()) { SetOrigin(rsTo, false); if (!TestMobjLocation()) PlaceNear(leader.pos, leader.angle); }
		bool was = staying;
		Settle();
		staying = was;
		idStill = 0; rsStill = 0;
		if (rsAsleep) { rsAsleep = false; IdleBegin("yawn", angle); }
	}

	// (idle.zs) you have both stood here a long while
	bool RestSit()
	{
		if (foe != null || level.maptime - lastFoeTic < SIT_AFTER || body == null || !body.captured || body.shotOn || !OnFloor()) return false;
		body.DoMove("floorsit", angle, 1.4);
		if (!body.MoveIn("floorsit")) return false;
		rsNow = RS_FLOOR; rsTic = level.maptime;
		rsClip = "floorup"; rsT0 = 200.0; rsT1 = 201.0;              // (he gets up where he sat)
		rsYaw = angle; rsUp = 1.0; rsFrom = pos; rsTo = pos; rsYou = leader.pos;
		rsAsleep = false;
		nFloor++;
		Say("SIT he sits down");
		return true;
	}

	// once a tic, before he thinks of anything else (marine.zs Think). True while he rests
	bool RestTick()
	{
		int now = level.maptime;
		if (leader == null) return false;
		if (!rsRead)
		{
			rsRead = true;
			let k = RSQCO_SatOut(leader.FindInventory("RSQCO_SatOut"));
			if (k != null && k.sat == 2 && InRoom()) { rsNow = RS_WAIT; rsTic = now; nSatOut++; }
			if (k != null) k.sat = 0;
		}
		if (rsNow == RS_NONE)
		{
			if (InRoom()) RestNote();
			// (its own count: idle.zs starts its one again at every look about)
			bool still = foe == null && vel.xy.Length() < IDLE_STILL && leader.vel.xy.Length() < IDLE_STILL && idSees && Distance2D(leader) < IDLE_NEAR;
			rsStill = still ? rsStill + 1 : 0;
			return false;
		}
		vel = (0, 0, 0);
		foe = null; hadFoe = false;
		lastPos = pos;
		if (rsNow == RS_WAIT)
		{
			// (the room lays its furniture in its first tics)
			if (now - rsTic < 25) return true;
			if (cvMocap == null) cvMocap = CVar.FindCVar("rsqco_mocap");
			if ((cvMocap == null || cvMocap.GetBool()) && BodyWanted() >= 0 && RestCouch()) return true;
			rsNow = RS_NONE;
			return false;
		}
		if (rsNow != RS_FLOOR) bShootable = false;
		wantYaw = rsYaw; angle = rsYaw;
		wantGesture = 0;
		bool ahead = abs(DeltaAngle(rsYaw, AngleTo(leader))) < 80.0;
		wantLook = ahead ? leader.pos + (0, 0, leader.height * 0.8) : pos + (cos(rsYaw) * 200.0, sin(rsYaw) * 200.0, 30.0);
		if (body == null) return true;
		body.resting = true;
		if (rsNow == RS_UP)
		{
			body.restFlat = rsAsleep && body.ShotAt() < rsT0;
			if (!body.MoveIn(rsClip)) { RestEnd(); return false; }
			double f = RSQCO_Body.Ease((body.ShotAt() - rsT0) / (rsT1 - rsT0));
			body.restUp = rsUp * (1.0 - f);
			body.restFeet = rsAsleep ? rsUp * (1.0 - f) : 0;
			Vector3 spot = rsFrom + (rsTo - rsFrom) * f;
			if ((spot - pos).Length() > 0.05) SetOrigin(spot, true);
			lastPos = pos;
			return true;
		}
		if (rsNow == RS_DOWN)
		{
			// (the lounge, lounge.zs: his back to the couch, he lets himself down on it. In the film his hips go down from its tic 25 to 70)
			double f = body.MoveIn("sitdown") ? RSQCO_Body.Ease((body.ShotAt() - 25.0) / 45.0) : 1.0;
			body.restUp = rsUp * f;
			Vector3 spot = rsTo + (rsFrom - rsTo) * f;
			if ((spot - pos).Length() > 0.05) SetOrigin(spot, true);
			lastPos = pos;
			if (!body.MoveIn("sitdown")) rsNow = RS_SEAT;
			else if (body.ShotAt() > 80.0) body.restClip = "seat";
			return true;
		}
		body.restUp = rsUp;
		if (rsNow == RS_FLOOR)
		{
			if (!body.MoveIn("floorsit")) body.restClip = "floor";
			if (((now + born) & 7) == 0) Pick();                     // (he keeps his ears open)
			bool stir = foe != null || now < hurtTic + 5;
			if (stir || (leader.pos.xy - rsYou.xy).Length() > SIT_LEASH) RestWake(stir ? 3.0 : 1.6);
			return true;
		}
		if (rsNow == RS_SEAT) body.restClip = "seat";
		else
		{
			// the film's first second, back and forth: he lies there and breathes
			body.restFlat = true; body.restFeet = rsUp;
			if (!body.MoveIn(rsClip)) { body.DoMove(rsClip, rsYaw, 0.1); body.shotT = 2.0; }
			if (body.ShotAt() >= 26.0) body.shotRate = -0.12;
			else if (body.ShotAt() <= 2.0) body.shotRate = 0.12;
			if (now % 140 == 20) A_StartSound("rsqas/pet_snore", CHAN_VOICE, 0, 0.5);
		}
		if (RestTouched()) { LgOver("you want him"); if (staying) { staying = false; sent = false; } RestWake(1.2); }
		else if (rsNow == RS_SEAT && LgSatEnough()) RestWake(1.2);
		return true;
	}
}
