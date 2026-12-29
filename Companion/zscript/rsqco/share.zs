// RSQ Companion: HE SHARES (work order C3: "He hands you a magazine, a medkit or a grenade when you are low").
// Run on the rig: notes/TO_TEST.md.
//
// WHEN YOU ARE LOW HE THROWS YOU WHAT YOU NEED, with the filmed throw (the Carnegie Mellon database's "Catch And Throw",
// 143_20, his LEFT arm, his right keeping the gun: body.zs DoArm), and it lands at your feet or in your hands:
//   AMMO        for the gun in your hands, FROM HIS OWN. Only when he has a kit (His Guns: Yours, with a weapon pack that
//               offers him its guns: then he holds real ammo, marine.zs Kit). You are low at two pickups' worth or less of
//               that gun's ammo (20 bullets, 8 shells, 2 rockets, 40 cells in Doom); he throws one pickup's worth if he
//               has two or more himself. What flies is the ammo's own class, so it looks as that ammo looks on the floor.
//               (His kit gives him as much as you pick up. What he threw you is not counted back to him: marine.zs Kit asks
//               ShareBack.)
//   A STIMPACK  when your health is under SH_HURT. He has SH_STIMS of them a map, FROM NOWHERE: this lane's own rule,
//               because nothing gives him medkits. Doom's own Stimpack (or what the loaded mods put in its place).
// Not more often than SH_EVERY tics, only when he sees you within SH_NEAR, and not with a monster within SH_BUSY of him.
// He stands for the throw.
//
// NOT DONE: a grenade (he holds none on this branch; branch companion-grenades gives him RSQ Grenade's), and a word from
// him as he throws (barks are work order C4).
// EVERY NUMBER HERE IS THIS LANE'S OWN and none has been tried, but the throw's (tools/mocap/clips.txt: the filmed hand
// fastest on tic 31 of 59).

extend class RSQCO_Marine
{
	const SH_EVERY = 350;           // tics between two throws (10 s)
	const SH_NEAR = 400.0;          // you are within this, and seen
	const SH_BUSY = 160.0;          // a monster of his this near: he has other things to do
	// SH_HURT (a setting now: tune.zs) was 35;             // your health under this
	// SH_STIMS (a setting now: tune.zs) was 2;             // stimpacks he has a map
	// SH_NADES (a setting now: tune.zs) was 2;             // grenades he gives you a map (this lane's number, as SH_STIMS)
	const SH_LOW = 2;               // pickups' worth of ammo at which you are low, and which he must have to give one
	const SH_SPEED = 8.0;           // units a tic along the floor
	const SH_RATE = 1.5;            // the filmed throw is played this many times as fast
	const SH_LETGO = 31.0;          // the clip's tic on which the hand lets go
	const SH_LONGEST = 45;          // tics: if the throw has not got there by then, let go anyway
	const SH_BLIND = 12;            // tics from deciding to letting go, when there is no filmed throw
	const SH_FORGET = 1050;         // tics after which ammo you never picked up is no longer held against your next pickup

	int shTic;                      // no new throw before this tic
	int shWind;                     // tics left of the throw's wind-up; 0: none
	bool shSwing;                   // the filmed throw is playing
	class<Inventory> shWhat;        // what is in his hand
	int shAmount;                   // how much of it (ammo), 0 for a stimpack
	int shStims;                    // stimpacks left this map
	int shNades;                    // grenades he will still throw you this map
	String shMap;                   // ...and which map that is
	Array<String> shKind;           // ammo thrown to you and not yet seen in your count: the kind...
	Array<int> shOwed;              // ...how much...
	Array<int> shWhen;              // ...and when
	Actor shFly;                    // what he threw, on its way to you
	int shFlyEnd;                   // ...and the tic it is no longer watched
	int nShare, nCaught;
	transient CVar cvShare;

	bool ShareOn()
	{
		if (HallHolds()) return false;                             // (its rooms hand out their own: hall.zs)
		if (cvShare == null) cvShare = CVar.FindCVar("rsqco_share");
		return cvShare == null || cvShare.GetBool();
	}

	// (marine.zs Kit) your count of this ammo went up by `up`: how much of that is what he threw you? That much is not a
	// pickup of yours and he is not given it again.
	int ShareBack(String kind, int up)
	{
		int now = level.maptime, back = 0;
		for (int i = shKind.Size() - 1; i >= 0; i--)
		{
			if (now - shWhen[i] > SH_FORGET) { shKind.Delete(i); shOwed.Delete(i); shWhen.Delete(i); continue; }
			if (!(shKind[i] ~== kind) || up <= 0) continue;
			int take = min(up, shOwed[i]);
			back += take; up -= take; shOwed[i] -= take;
			if (shOwed[i] <= 0) { shKind.Delete(i); shOwed.Delete(i); shWhen.Delete(i); }
		}
		return back;
	}

	// what you need most, if he has it: sets shWhat and shAmount
	bool ShareChoose()
	{
		shWhat = null; shAmount = 0;
		if (shMap != level.MapName) { shMap = level.MapName; shStims = SH_STIMS; shNades = SH_NADES; }
		if ((leader.health < SH_HURT || SgGift()) && shStims > 0)      // (SgGift: he has just looked you over after a hard fight, signals.zs)
		{
			shWhat = "Stimpack";
			return true;
		}
		if (leader.player == null) return false;
		class<Ammo> at = null;
		if (Kitted() && leader.player.ReadyWeapon != null) at = leader.player.ReadyWeapon.AmmoType1;
		if (at != null)
		{
			int per = max(1, GetDefaultByType(at).Amount);
			if (leader.CountInv(at) <= per * SH_LOW && CountInv(at) >= per * SH_LOW)
			{
				shWhat = at;
				shAmount = per;
				return true;
			}
		}
		// A GRENADE, last (work order R4): you have none and he has two or more. His own, out of his count; a pin still in it.
		class<Inventory> gn = NadeAmmo();
		if (gn == null || !NadesOn() || shNades <= 0 || leader.CountInv(gn) > 0 || CountInv(gn) < 2) return false;
		shWhat = gn;
		shAmount = 1;
		return true;
	}

	void ShareThrow()
	{
		if (shWhat == null || leader == null) return;
		Vector3 from = pos + (0, 0, height * 0.75);
		if (body != null && body.part[RSQCO_Body.P_HAND_L] != null) from = body.part[RSQCO_Body.P_HAND_L].pos;
		Vector3 d = leader.pos - from;
		double flat = d.xy.Length();
		if (flat < 1.0) return;
		Actor it = Spawn(shWhat, from, ALLOW_REPLACE);
		if (it == null) return;
		// a lob that comes down where you stand: along the floor at SH_SPEED, and up by as much as the fall takes back
		double tics = flat / SH_SPEED;
		double fall = it.Gravity * level.gravity * 0.00125;         // units a tic, a tic: the engine's own sum for a thing's fall
		it.vel = (d.x / flat * SH_SPEED, d.y / flat * SH_SPEED, d.z / tics + 0.5 * fall * tics);
		it.angle = atan2(d.y, d.x);
		String what = it.GetClassName() .. "";
		shFly = it; shFlyEnd = level.maptime + 105;
		if (shAmount > 0)
		{
			class<Inventory> kind = shWhat;
			Inventory inv = Inventory(it);
			if (inv != null && inv.GetClass() == kind) inv.Amount = shAmount;      // (a mod may have put something else in its place: that is left as it is)
			TakeInventory(kind, shAmount);
			if (kind == NadeAmmo()) shNades--;
			String kn = kind.GetClassName() .. "";
			shKind.Push(kn); shOwed.Push(shAmount); shWhen.Push(level.maptime);
			Say(String.Format("SHARE threw you %d %s; he has %d left", shAmount, what, CountInv(kind)));
		}
		else
		{
			shStims--;
			Say(String.Format("SHARE threw you a %s; %d left this map", what, shStims));
		}
		nShare++;
	}

	// Called once a tic after Fight(). True while his arm is back: the caller leaves him where he stands.
	bool ShareTick()
	{
		int now = level.maptime;
		if (leader == null) return false;
		// IT LANDS IN YOUR HANDS. (Found on the rig 2026-12-23: the engine only picks a thing up when the one who takes it
		// moves into it. A stimpack that flew to a player standing still lay at his feet untaken.) When what he threw is
		// on you, it is taken, by the thing's own pickup.
		if (shFly != null)
		{
			Inventory inv = Inventory(shFly);
			if (now > shFlyEnd || inv == null || inv.owner != null) shFly = null;
			else if (EhCatch(shFly)) { nCaught++; shFly = null; }                   // (into your shut hand: enginehands.zs)
			else if (shFly.Distance2D(leader) < leader.radius + shFly.radius + 8.0 && shFly.pos.z < leader.pos.z + leader.height && shFly.pos.z + shFly.height > leader.pos.z)
			{
				inv.Touch(leader);
				nCaught++;
				Say("SHARE it reached you");
				shFly = null;
			}
		}
		if (shWind > 0)
		{
			shWind--;
			vel.xy = (0, 0);
			wantYaw = AngleTo(leader);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			bool letGo = shWind == 0;
			if (shSwing && body != null && body.ArmIn("throw") && body.ShotAt() >= SH_LETGO) letGo = true;
			if (shSwing && (body == null || !body.ArmIn("throw"))) { shWind = 0; shSwing = false; return false; }   // the move was cut (a dive): nothing thrown
			if (letGo) { shWind = 0; shSwing = false; ShareThrow(); }
			return true;
		}
		if (now < shTic || ((now + born) & 31) != 9) return false;                  // one look a second, near enough
		if (!BnMay(BNA_GIFT)) return false;                                         // (his brain: one kindness in a while, and not in a bad fight. brain.zs)
		if (!ShareOn() || leader.health <= 0 || !OnFloor() || body == null || body.shotOn) return false;
		if (foe != null && Distance2D(foe) < SH_BUSY) return false;
		double far = Distance2D(leader);
		if (far > SH_NEAR || far < 40.0 || !CheckSight(leader)) return false;
		if (!ShareChoose()) return false;
		shTic = now + SH_EVERY;
		BnDid(BNA_GIFT);
		shSwing = body.DoArm("throw", AngleTo(leader), SH_RATE);
		shWind = shSwing ? SH_LONGEST : SH_BLIND;
		vel.xy = (0, 0);
		return true;
	}
}
