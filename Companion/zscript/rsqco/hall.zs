// RSQ Companion: IN THE TRAINING HALL (RSQ Controls' map RSQCLASS). The owner, 2026-12-24 11:02: "rsq controls has a tutorial room, we will
// need have him come with us if he is loaded". This is plan A of notes/TRAINING_HALL.md: HE BEHAVES. He does no lesson of yours, spoils
// none, and walks along. Compiled and run on the rig 2026-12-24 (his room and the tour of the others; no lesson played with him beside you).
//
// RSQ CONTROLS IS NOT CHANGED and none of its classes is named to the compiler. All that is read of it is on the map or by name
// (Controls/zscript/rsqct/classes.zs and tools/classroom/gen_classroom.py, read 2026-12-24; the map itself measured from its TEXTMAP):
//   which room      every floor of room k has the sector tag 100 + k, the Boss's plate 150. The hall reads the player's sector tag each
//                   tic and keeps the last room it knew (its WorldTick): so does HallRoom, by the same rule
//   a lesson done   the room's door, tag 200 + k, has gone up (its DoorUp, by the same 8 units). Kept, because two of the doors
//                   (THE DOOR and SMOKE BREAK) come down again
//   who is a teacher   the hall keeps its teachers, the headlock's second one, GRAPPLE's second one and DOWN's monster at 100000 health every
//                   tic and hangs the item RSQCT_Held on each; its locks have 100000 health too. A monster of the waves or of the
//                   Boss's squad has neither
// ON EVERY OTHER MAP InHall() IS FALSE and every function here answers what the code that asks it did before.
//
// WHAT HE DOES IN THERE
//   HIS HITS ARE HIS (HitBy, TurnedBy)   whatever His Kills Are Yours says: the rooms ask only whether a player dealt the blow
//   HE LEAVES THE TEACHERS ALONE (HallSpares)   and all of DOWN's room until its lesson is over. The waves and the squad he fights
//   HE STOPS NO SHOT (HallNoStop)        in HADOUKEN, SHIELDSAW and SABER: no shield, no bat, no dive
//   YOU GET UP BY YOURSELF (HallLesson)  in DOWN's room, until that lesson is over. After it, and in every other room, he comes
//   HIS GUN IS AWAY (HallNoGuns)         in the twelve rooms that take your guns and give you none
//   NOTHING IN THERE CAN HURT HIM        he is not SHOOTABLE and a missile goes through him, as while he is DOWN. It is the honest
//                                        way: you cannot be hurt there either (the hall holds god mode on you), a teacher that put him
//                                        DOWN could never be killed, and a shot meant for you no longer stops at him
//                                        (but in SQUAD TACTICS, once that is a real fight: AtHall() is true there and InHall() not. lessons.zs)
//   HE STANDS ASIDE (HallTick)           by the south wall beside the door you came in by. The teacher, the board and the way out
//                                        are all north of it. He never stops in a doorway, works no door before its lesson is done, and
//                                        when there is a monster to fight he comes up beside you as anywhere
//   AND HE GIVES YOU NOTHING             no ammo, stimpack or grenade: each room hands out its own kit, and takes it back
//   No 1 v 1, no hunt. He hooks after you only up to what he cannot climb (GRAPPLE's ledge), not at each kick.
// THE NUMBERS MARKED * ARE THIS LANE'S OWN and have not been tried.

extend class RSQCO_Marine
{
	const HA_ROOMS = 32;            // classes.zs NR
	const HA_ROOM = 100;            // ...TAG_ROOM
	const HA_DOOR = 200;            // ...TAG_DOOR
	const HA_PLATE = 150;           // ...TAG_CALL
	const HA_R_BACK = 6;            // its rooms by number (ERoom)
	const HA_R_SHIELD = 7;
	const HA_R_SABER = 8;
	const HA_R_DOWN = 13;
	const HA_R_RANK = 14;
	const HA_R_BOSS = 15;
	const HA_R_RIP = 21;            // his own: he is with you there as anywhere, once its stage lets him go (stage.zs)
	// the rooms that give you guns, a bit each (Enter: GunKit): THE WHEEL, HOLSTERS, GUNS, TWO HANDS (1 to 4), SLOW, DOWN, MONSTER TIERS,
	// THE BOSS (12 to 15). Every other room takes yours as you come in and gives none back
	const HA_ARMED = 0x7F00F01E;     // (and his own eight, 24 to 31: 31 by name, HallNoGuns: lessons.zs)
	const HA_HELD = 50000;          // half the health its teachers are kept at: one that has just been hit is still over it
	const HA_DOORX = 176.0;         // every door's middle (gen_classroom.py DX; measured: 112 to 240)
	const HA_IN = 24.0;             // * this far inside the door he turns aside
	const HA_X = 56.0;              // * his place: this far east of the hall's middle line...
	const HA_X2 = -72.0;            // * ...or here, when you are standing at the first
	const HA_Y = 30.0;              // * and this far from the south wall (both measured in all twenty rooms: flat floor, nothing there)
	const HA_YOURS = 64.0;          // * you are this near his place: he takes the other
	const HA_FAR = 900.0;           // * a straight way longer than this is not looked for
	const HA_WALK = 8.0;            // as marine.zs NEAR_SLOW's: a Doom marine's walk
	const HA_RUN = 12.0;            // as marine.zs GetClear's

	int haIs;                       // 0 not asked yet, 1 this is the hall, 2 it is not. (He is made anew on every map)
	int haRoom, haTic;              // the room you are in, and the tic that was read
	bool haSeen;
	int haDone;                     // the rooms whose door has been up, a bit each
	int haExit;                     // this room's door, a sector's number; -1 none
	double haSouth;                 // the y of this room's south wall
	bool haPlace;                   // there is a place for him in this room
	bool haOther;                   // he has the second of the two
	bool haLed;                     // HallTick had him last tic
	bool haThere;
	int haGoTic, haLook;            // the last tic he was walking to it, and when it is next asked whether he gets anywhere
	Vector3 haFrom;

	const HA_COL = 2000.0;          // each wing of the hall is a column of rooms, so far east of the one before (gen_classroom.py COL)
	double haCol;
	bool InHall()
	{
		return AtHall() && !(hand != null && hand.lsReal);      // (a real fight in SQUAD TACTICS: there it is as on any map. lessons.zs)
	}
	bool AtHall()
	{
		if (haIs == 0) haIs = level.MapName ~== "RSQCLASS" ? 1 : 2;
		return haIs == 1;
	}

	// ------------------------------------------------------------------------------------------------ whose hit it is

	// WHO DEALT IT: every blow and shot of his asks this. You, with His Kills Are Yours on (the default); him, with it off, and in the hall
	Actor HitBy()
	{
		if (InHall()) return self;
		if (cvCredit == null) cvCredit = CVar.FindCVar("rsqco_credit");
		return (cvCredit == null || cvCredit.GetBool()) ? Actor(leader) : Actor(self);
	}
	// whose is a shot he turns, or a grenade he throws: always yours, but in the hall
	Actor TurnedBy() { return InHall() ? Actor(self) : Actor(leader); }

	// ------------------------------------------------------------------------------------------------ which room

	// the room you are in, 0 to 31 by the hall's own numbers; -1 on any other map, and while SQUAD TACTICS is a real fight
	int HallRoom() { return InHall() ? HallWhere() : -1; }
	// ...and in that fight too
	int HallWhere()
	{
		if (!AtHall() || leader == null) return -1;
		if (haTic == level.maptime) return haRoom;
		haTic = level.maptime;
		int sign = leader.CurSector != null ? leader.CurSector.GetTag(0) : 0;
		int k = haRoom;                                         // (a doorway has no tag, or its own: still the room before it)
		if (sign >= HA_ROOM && sign < HA_ROOM + HA_ROOMS) k = sign - HA_ROOM;
		else if (sign == HA_PLATE) k = HA_R_BOSS;
		else if (sign == 195) k = -1;                           // the lobby: he is with you as anywhere
		if (k != haRoom && haRoom == HA_R_BOSS && HallFight()) k = haRoom;      // (the hall: THE BOSS is where its squad is, wherever you step)
		if (k != haRoom || !haSeen) { haSeen = true; haRoom = k; HallEnter(); }
		if (haExit >= 0 && !HallOver(haRoom))
		{
			Sector ds = level.Sectors[haExit];
			if (ds.ceilingplane.ZatPoint(ds.centerspot) > ds.floorplane.ZatPoint(ds.centerspot) + 8.0)
			{
				haDone |= 1 << haRoom;
				Say(String.Format("HALL room %d: its door is up", haRoom));
			}
		}
		return haRoom;
	}

	bool HallOver(int k) { return (haDone & (1 << k)) != 0; }

	// a fight of RSQ Miniboss's is on (its service, "bossfight" with no monster)
	bool HallFight()
	{
		Service mb = RSQCO_Series.Ask("RSQMB_Service");
		return mb != null && mb.GetInt("bossfight", "", 0, 0, null) == 1;
	}

	// once a room: its door, its south wall
	void HallEnter()
	{
		haExit = -1; haPlace = false; haCol = floor((leader.pos.x + HA_COL * 0.5) / HA_COL) * HA_COL;
		if (haRoom < 0) return; haOther = false; haThere = false;
		let dit = level.CreateSectorTagIterator(HA_DOOR + haRoom);
		haExit = dit.Next();
		if (haExit >= level.Sectors.Size()) haExit = -1;
		haSouth = 1000000.0;
		let sit = level.CreateSectorTagIterator(HA_ROOM + haRoom);
		int i;
		for (int guard = 0; guard < 200 && (i = sit.Next()) >= 0; guard++)
		{
			Sector fl = level.Sectors[i];
			for (int n = 0; n < fl.lines.Size(); n++) haSouth = min(haSouth, min(fl.lines[n].v1.p.y, fl.lines[n].v2.p.y));
		}
		if (haSouth < 1000000.0 && haRoom != HA_R_RIP && haRoom < HA_R_HIS)      // (HallHis, but true in a real fight as well)
		{
			Sector one = level.PointInSector((haCol + HA_X, haSouth + HA_Y));
			Sector two = level.PointInSector((haCol + HA_X2, haSouth + HA_Y));
			haPlace = one != null && two != null && one.GetTag(0) == HA_ROOM + haRoom && two.GetTag(0) == HA_ROOM + haRoom;
		}
		Say(String.Format("HALL room %d, %s", haRoom, haPlace ? "his place is by the door" : "no place for him: he follows as anywhere"));
	}

	// ------------------------------------------------------------------------------------------------ what he leaves to you

	bool HallNoGuns() { int k = HallRoom(); return k >= 0 && k != HA_R_SQUAD && (HA_ARMED & (1 << k)) == 0; }
	bool HallNoStop() { int k = HallRoom(); return k == HA_R_BACK || k == HA_R_SHIELD || k == HA_R_SABER; }
	// DOWN's room, and nobody has been DOWN and up again in it yet
	bool HallLesson() { return HallRoom() == HA_R_DOWN && !HallOver(HA_R_DOWN); }
	// his grenades: only in MONSTER TIERS, the one room to fight in where no teacher stands. (GRENADES' lock takes anybody's)
	bool HallNoNades() { int k = HallRoom(); return k >= 0 && k != HA_R_RANK && k < HA_R_HIS; }
	bool HallNoHook() { return InHall() && leader != null && leader.pos.z - pos.z <= height * 1.2; }      // (1.2: what he can climb, marine.zs TryMantle)

	// not his to shoot, strike, or point out to you
	bool HallSpares(Actor mo)
	{
		if (MxVetoed(mo)) return true;                          // (another mod: leave it alone. sharpmind.zs)
		if (!AtHall() || mo == null) return false;              // (in a real fight too: the next room's teacher is no part of it)
		if (mo.health >= HA_HELD || HallLesson()) return true;
		if (YouOwe(mo)) return false;                           // (what put you DOWN, once he is on his way to you: rescue.zs)
		String tokenName = "RSQCT_Held";                        // (by name: RSQ Controls')
		class<Inventory> token = tokenName;
		return token != null && mo.FindInventory(token) != null;
	}

	// he may not work this door: its lesson is not done (THE DOOR is lifted by you, SMOKE BREAK's is opened with your key)
	bool HallShut(Line l)
	{
		if (!AtHall()) return false;
		Sector ds = RSQCO_Lines.Works(l);
		int k = ds != null ? ds.GetTag(0) - HA_DOOR : -1;
		return k < 0 || k >= HA_ROOMS || !HallOver(k);
	}

	// ------------------------------------------------------------------------------------------------ where he stands

	// is he inside the room you are in, clear of its door?
	bool HallIn()
	{
		return CurSector != null && CurSector.GetTag(0) == HA_ROOM + haRoom && pos.y >= haSouth + radius;
	}
	// (marine.zs Think) you are in a room he has not come into: he does not stop short of it, in the door or before it
	bool HallOnward() { return HallRoom() >= 0 && haPlace && foe == null && !HallIn(); }

	// a straight way over floor he can walk (as CanWalkTo, in two halves: a room is longer than Walkable measures)
	bool HallClear(Vector2 p)
	{
		Vector2 d = p - pos.xy;
		double len = d.Length();
		if (len < 8.0) return true;
		if (len > HA_FAR) return false;
		FLineTraceData tr;
		if (LineTrace(atan2(d.y, d.x), len, 0, TRF_THRUACTORS, MaxStepHeight, 0, 0, tr) && tr.HitType != TRACE_HitNone && tr.Distance < len - 16.0) return false;
		Vector2 m = pos.xy + d * 0.5;
		Vector3 half = (m, FloorAt(m));
		return Walkable(pos, half) && Walkable(half, (p, FloorAt(p)));
	}

	// he has been led about off your trail: he takes it up at the newest crumb he can walk straight to
	void HallTrail()
	{
		int newest = hand.Newest();
		int from = max(max(at, hand.tbase), newest - 180);
		int found = newest + 1;                                 // (none: straight for you, and the ladder does the rest)
		for (int c = newest; c >= from; c -= 3)
		{
			int i = c - hand.tbase;
			if (i < 0 || i >= hand.tx.Size()) break;
			if (hand.tk[i] != RSQCO_Handler.CR_WALK || !HallClear((hand.tx[i], hand.ty[i]))) continue;
			found = c;
			break;
		}
		at = found;
		stalls = 0; bump = 0; forceTrail = 0;
		markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
	}

	// no nearer in a second: he is put there, as CatchUp puts him (marine.zs)
	void HallPut(Vector2 p)
	{
		Vector3 old = pos;
		bool saw = InHisView(old) && CheckSight(leader);
		if (!PlaceAt((p, FloorAt(p)))) return;
		if (saw) SpawnTeleportFog(old, true, false);
		if (InHisView(pos)) SpawnTeleportFog(pos, false, false);
		if (body != null) body.snap = true;
		heftS = 0; heftV = 0;
		vel = (0, 0, 0);
		nCatch++;
		Say("HALL he could not get there: put there");
	}

	// Once a tic, when nothing else has him (marine.zs Think). True: he is on his way to his place, or at it, and nothing below moves him.
	bool HallTick()
	{
		int k = HallRoom();
		if (k < 0 || HallHis()) return false;
		bool lead = haPlace && foe == null && !heDown && OnFloor();
		Vector2 p = (haCol + HA_DOORX, haSouth + HA_IN);                // not in yet: in at the door
		bool inside = HallIn();
		if (lead && inside)
		{
			p = (haCol + (haOther ? HA_X2 : HA_X), haSouth + HA_Y);
			if ((leader.pos.xy - p).Length() < HA_YOURS)
			{
				haOther = !haOther; haThere = false;
				p = (haCol + (haOther ? HA_X2 : HA_X), haSouth + HA_Y);
			}
		}
		if (lead) lead = HallClear(p);
		if (!lead)
		{
			if (haLed) { haLed = false; haThere = false; HallTrail(); }
			return false;
		}
		haLed = true;
		int now = level.maptime;
		Vector2 way = p - pos.xy;
		double off = way.Length();
		bool going = off > (haThere ? 24.0 : 8.0);
		haThere = inside && !going;
		if (going)
		{
			if (haGoTic != now - 1) { haFrom = pos; haLook = now + 35; }
			else if (now >= haLook)
			{
				if ((pos - haFrom).Length() < 16.0) HallPut(p);
				haFrom = pos; haLook = now + 35;
				way = p - pos.xy;
				off = max(way.Length(), 0.01);
			}
			haGoTic = now;
			vel.xy = way / off * min(inside ? HA_WALK : HA_RUN, off * 0.25 + 1.0);      // (he brakes, or his weight carries him past it)
			if (off > 1.0) wantYaw = atan2(way.y, way.x);
		}
		else
		{
			vel.xy = (0, 0);
			wantYaw = AngleTo(leader);
		}
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = LookNow();
		wantGesture = ackTics > 12 ? (refused ? 4 : 3) : going ? 1 : 0;
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (going && !walkingNow) SetStateLabel("See");
		else if (!going && walkingNow) SetStateLabel("Spawn");
		holding = false;
		stalls = 0; bump = 0; farTics = 0; badTics = 0;
		markTic = now; markDist = 1000000.0; markPos = pos; markAt = at;
		return true;
	}
}
