// RSQ Companion: HIM AND THE ENGINE'S HANDS. The owner, 2026-12-29, with the melee and grab lane's handoff. NOT RUN.
//
// RSQ Melee and RSQ Distance Grab are part of RS Engine now, under other names. Everything here is asked by name: a service or a setting that is not there is no error, so the same
// pack runs on QuestZDoom 17.3, where none of it is and he does as he did.
//
//   A BUSY HAND GIVES NO ORDER     a hand that points at a thing, pulls, carries, steadies a gun, or has a monster or a door: hands.zs, five.zs, bump.zs and shoulder.zs leave it alone
//   YOUR HAND STAYS ON HIM         your drawn hand stops at his fist, his palm, his shoulder. Drawing only: whether it touches is decided by where your real hand is, as before
//   FROM HAND TO HAND              what he throws you is caught by a shut, empty hand and stays in it. And hold out to him what you carry (a stimpack, a medikit, rounds): he takes it
//
// NUMBERS: this lane's, none tried in a headset.

class RSQCO_HandMark : Actor
{
	Default { Radius 1; Height 1; +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP }
	States { Spawn: TNT1 A -1; Stop; }
}

extend class RSQCO_Hands
{
	transient Service ehDoes, ehHold, ehGrab; transient bool ehAsked;
	RSQCO_HandMark ehMark[2];

	void EhAsk()
	{
		if (ehAsked) return;
		ehAsked = true;
		let it = ServiceIterator.Find("RAH_HandsService"); ehDoes = it.Next();
		it = ServiceIterator.Find("RSQ_HandHold"); ehHold = it.Next();
		// (only the engine's: on 17.3 RSQ Distance Grab has a service of this name that puts nothing into a hand)
		it = ServiceIterator.Find("RAB_RSQDG_ThrowService"); ehGrab = it.Next();
	}
	// what the engine says this hand is doing: 0 nothing, 1 swings, 2 points, 3 pulls, 4 carries, 5 steadies a gun, 6 holds a monster, 7 has a door
	int Does(PlayerPawn p, int h) { EhAsk(); return ehDoes != null && p != null ? ehDoes.GetInt("does", "", h, 0, p) : 0; }
	bool Busy(PlayerPawn p, int h) { return Does(p, h) >= 2; }

	// your drawn hand h stops at `at`, in this shape. Every tic it is to be there
	void Rest(PlayerPawn p, int h, Vector3 at, String shape)
	{
		EhAsk();
		if (ehHold == null || p == null) return;
		// (the marker is on every machine alike; only the one whose hand it is draws by it)
		if (ehMark[h] == null) ehMark[h] = RSQCO_HandMark(Actor.Spawn("RSQCO_HandMark", at, NO_REPLACE));
		let m = ehMark[h];
		if (m == null) return;
		m.SetOrigin(at, false);
		m.angle = h == 0 ? p.AttackAngle : p.OffhandAngle;
		m.pitch = h == 0 ? p.AttackPitch : p.OffhandPitch;
		m.roll = h == 0 ? p.AttackRoll : p.OffhandRoll;
		if (p.PlayerNumber() == consoleplayer) ehHold.GetInt("hold", shape, h, 0, m);
	}
	Actor Carried(PlayerPawn p, int h) { EhAsk(); return ehGrab != null && p != null ? Actor(ehGrab.GetObject("hold.thing", "", h, 0, p)) : null; }
	bool LetGo(PlayerPawn p, int h) { EhAsk(); return ehGrab != null && ehGrab.GetInt("hold.handoff", "", h, 0, p) == 1; }
	bool PutIn(PlayerPawn p, int h, Actor it) { EhAsk(); return ehGrab != null && p.PlayerNumber() >= 0 && ehGrab.GetInt("hold.give", "", p.PlayerNumber() * 2 + h, 0, it) == 1; }
}

extend class RSQCO_Marine
{
	const EH_CATCH = 22.0;          // units from your hand to what he threw: you have caught it
	const EH_TAKE = 14;             // tics you hold a thing out to him before he takes it
	const EH_NEAR = 6.0;            // your hand stops this far from the middle of his fist or palm

	transient RSQCO_Hands ehHands;
	int ehHeld, ehNext, nEhTook, nEhGave;

	private RSQCO_Hands EhBy()
	{
		if (ehHands == null) ehHands = RSQCO_Hands(EventHandler.Find("RSQCO_Hands"));
		return ehHands;
	}
	// do you wear one of the engine's bodies at all?
	bool EhWorn()
	{
		let it = ServiceIterator.Find("RSQ_BodyWorn");
		Service s = it.Next();
		return s != null && leader != null && s.GetInt("worn", "", 0, 0, leader) > 0;
	}
	private Vector3 EhHand(int h) { return h == 0 ? leader.AttackPos : leader.OffhandPos; }

	// ---- your hand on his: a step short of `at`, on the side it came from
	void EhRest(int h, Vector3 at, String shape)
	{
		let hs = EhBy();
		if (hs == null || leader == null) return;
		Vector3 from = EhHand(h) - at;
		double far = from.Length();
		if (far > 0.5) at += from / far * min(EH_NEAR, far);
		hs.Rest(leader, h, at, shape);
	}

	// ---- (share.zs) what he threw is on its way to you: into a hand of yours that is shut and empty? True: it is in it
	bool EhCatch(Actor it)
	{
		let hs = EhBy();
		if (hs == null || leader == null || it == null || !RSQCO_Hands.InVR(leader)) return false;
		for (int h = 0; h < 2; h++)
		{
			if (!hs.HisGrip(leader, h) || !hs.Bare(leader.player, h) || hs.Does(leader, h) >= 2) continue;
			if ((it.pos + (0, 0, it.height * 0.5) - EhHand(h)).Length() > EH_CATCH) continue;
			if (!hs.PutIn(leader, h, it)) continue;
			nEhGave++;
			Say(String.Format("HANDS you caught the %s", it.GetClassName()));
			return true;
		}
		return false;
	}

	// ---- you hold a thing out to him, as you would your fist: is it any use to him?
	private bool EhUse(Actor it, bool take)
	{
		if (it is "Health")
		{
			int good = Inventory(it).Amount;
			if (health >= 100 || good <= 0) return false;
			if (take) { health = min(100, health + good); nEhTook++; Say(String.Format("HANDS he took your %s: health %d", it.GetClassName(), health)); }
			return true;
		}
		let am = Ammo(it);
		if (am == null || am.Amount <= 0 || !Kitted()) return false;
		class<Inventory> kind = am.GetParentAmmo();
		if (kind == null) return false;
		bool his = kind == NadeAmmo();
		for (int i = 0; !his && hand != null && hand.guns != null && i < hand.guns.guns.Size(); i++) { let g = hand.guns.guns[i]; if (Owns(g) && AmmoOf(g) == kind) his = true; }
		if (!his) return false;
		if (take) { GiveInventory(kind, am.Amount); nEhTook++; Say(String.Format("HANDS he took %d %s from you", am.Amount, kind.GetClassName())); }
		return true;
	}
	// once a tic (marine.zs Think, before the fist bump). True: he is about it, and stands
	bool EhTakes()
	{
		let hs = EhBy();
		int now = level.maptime;
		if (hs != null) hs.EhAsk();
		if (hs == null || leader == null || leader.player == null || hs.ehGrab == null || now < ehNext || foe != null || isDown || !OnFloor() || Distance2D(leader) > BUMP_NEAR || !RSQCO_Hands.InVR(leader)) { ehHeld = 0; return false; }
		for (int h = 0; h < 2; h++)
		{
			Actor it = hs.Carried(leader, h);
			if (it == null || !BumpAsked(leader, EhHand(h)) || !EhUse(it, false)) continue;
			ehHeld++;
			if (ehHeld == 1 && body != null && !body.shotOn) body.DoArm("offer", AngleTo(leader), BUMP_RATE);
			vel.xy = (0, 0);
			wantYaw = AngleTo(leader);
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			if (ehHeld < EH_TAKE) return true;
			ehHeld = 0; ehNext = now + 35;
			if (!hs.LetGo(leader, h)) return false;
			let inv = Inventory(it);
			if (inv != null) A_StartSound(inv.PickupSound, CHAN_ITEM);
			EhUse(it, true);
			it.Destroy();
			if (body != null && body.ArmIn("offer")) body.shotT = max(body.shotT, BUMP_BACK);      // (his arm comes back with it)
			return true;
		}
		ehHeld = 0;
		return false;
	}
}
