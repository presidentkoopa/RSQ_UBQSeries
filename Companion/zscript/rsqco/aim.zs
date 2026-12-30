// RSQ_Companion -- PICK, POINT, TRIGGER (the owner, 2026-12-29: "FIX GO WHERE I POINT").
//
// Three orders need a place or a monster: Go Where I Point, Sic 'em! and Frag Out!. Taken from RSQ Wheel they used to go at once to where the main hand
// pointed, and a main hand that had just picked the card was pointing at the card. Now the wheel says which hand picked (RSQCO_Service "aim"), it closes,
// a mark shows where that hand points, and that hand's trigger gives the order. That one press is taken: no shot. The other hand is free all the while.
//   CALLED OFF by opening the wheel, by taking another order, after ten seconds, or when you or he goes down.
//   A KEY bound to "use RSQCO_CmdGo", the inventory bar and a wheel that does not say which hand: in a headset the same, and either hand's trigger gives it,
//   where that hand points; the mark is the main hand's. Without a headset they give the order at once, where you look, as ever.
// The press travels as a network event and the line is read in play code, on every machine the same (RSQCO_Hands.InVR).

class RSQCO_AimedCommand : RSQCO_Command
{
	// where this hand is and points: your eyes, without a headset
	static Vector3, double, double Line(PlayerPawn pmo, int h)
	{
		Vector3 from = (pmo.pos.xy, pmo.player.viewz);
		if (!RSQCO_Hands.InVR(pmo)) return from, pmo.angle, pmo.pitch;
		Vector3 d = h == 1 ? pmo.OffhandDir(pmo, pmo.angle, pmo.pitch) : pmo.AttackDir(pmo, pmo.angle, pmo.pitch);
		from = h == 1 ? pmo.OffhandPos : pmo.AttackPos;
		return from, d.x, d.y;
	}
	override bool Give(RSQCO_Marine him)
	{
		let pmo = PlayerPawn(owner);
		if (pmo == null || pmo.player == null) return false;
		let a = RSQCO_Aim.Get();
		if (a != null && RSQCO_Hands.InVR(pmo) && a.Begin(pmo, GetClassName(), -1)) return true;
		Vector3 from; double yaw, pit;
		[from, yaw, pit] = Line(pmo, 0);
		return GiveAt(him, pmo, from, yaw, pit);
	}
	// the order itself, along that line. False: there is nothing there to give it for
	virtual bool GiveAt(RSQCO_Marine him, PlayerPawn pmo, Vector3 from, double yaw, double pit) { return false; }
	// where the mark stands for that line, and whether there is such a place
	virtual bool, Vector3 MarkAt(RSQCO_Marine him, PlayerPawn pmo, Vector3 from, double yaw, double pit)
	{
		FLineTraceData tr;
		Vector3 to = from;
		if (!pmo.LineTrace(yaw, RSQCO_Marine.MW_POINT, pit, TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr) || tr.HitType == TRACE_HitNone) return false, to;
		to = tr.HitLocation - tr.HitDir * 4.0;
		return true, to;
	}
}

class RSQCO_Aim : EventHandler
{
	const FOR_TICS = 350;
	bool on;
	int who, hand, ends;            // (hand -1: either)
	RSQCO_AimedCommand what;
	RSQCO_Mark mark;

	static RSQCO_Aim Get() { return RSQCO_Aim(EventHandler.Find("RSQCO_Aim")); }

	// the wheel: this order was picked with this hand. True: he waits for the trigger. False: not one to point with, use it as ever
	bool Begin(PlayerPawn pmo, String cls, int h)
	{
		Drop();
		let him = RSQCO_Hands.Him();
		if (pmo == null || pmo.player == null || pmo.health <= 0 || him == null || him.leader != pmo || him.isDown) return false;
		class<Inventory> c = cls;
		if (c == null) return false;
		let it = RSQCO_AimedCommand(pmo.FindInventory(c));
		if (it == null) return false;
		on = true; what = it; who = pmo.PlayerNumber(); hand = clamp(h, -1, 1);
		ends = level.maptime + FOR_TICS;
		him.Say(String.Format("AIM %s, hand %d", cls, hand));
		return true;
	}
	void Drop()
	{
		on = false; what = null;
		if (mark != null) mark.Destroy();
		mark = null;
	}

	private ui bool IsKey(int key, String command)
	{
		Array<int> keys;
		bindings.GetAllKeysForCommand(keys, command);
		return keys.Find(key) != keys.Size();
	}

	override bool InputProcess(InputEvent e)
	{
		if (!on || who != consoleplayer || e.Type != InputEvent.Type_KeyDown) return false;
		if (IsKey(e.KeyScan, "+wr_wheel")) { EventHandler.SendNetworkEvent("rsqco_aimoff"); return false; }
		bool off = IsKey(e.KeyScan, "+oh_attack");
		bool main = IsKey(e.KeyScan, "+attack") && !off;
		bool mine = hand == 1 ? off : hand == 0 ? main : off || main;
		// (without a headset there is one hand to press with)
		if (!mine && !players[consoleplayer].PlayInVR) mine = IsKey(e.KeyScan, "+attack");
		if (!mine) return false;
		EventHandler.SendNetworkEvent("rsqco_aimgo", off ? 1 : 0);
		return true;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.IsManual || !on || e.Player != who) return;
		if (e.Name == "rsqco_aimoff") { Drop(); return; }
		if (e.Name != "rsqco_aimgo") return;
		let him = RSQCO_Hands.Him();
		let pmo = playeringame[who] ? players[who].mo : null;
		if (him == null || pmo == null || him.leader != pmo || what == null) { Drop(); return; }
		Vector3 from; double yaw, pit;
		[from, yaw, pit] = RSQCO_AimedCommand.Line(pmo, hand < 0 ? e.Args[0] : hand);
		if (what.GiveAt(him, pmo, from, yaw, pit)) Drop();      // (the open sky: go on pointing)
	}

	override void WorldTick()
	{
		if (!on) return;
		let him = RSQCO_Hands.Him();
		let pmo = playeringame[who] ? players[who].mo : null;
		if (him == null || him.isDown || pmo == null || pmo.health <= 0 || him.leader != pmo || what == null || what.owner != pmo || level.maptime > ends) { Drop(); return; }
		Vector3 from, at; double yaw, pit; bool there;
		[from, yaw, pit] = RSQCO_AimedCommand.Line(pmo, hand);
		[there, at] = what.MarkAt(him, pmo, from, yaw, pit);
		if (!there) { if (mark != null) mark.Destroy(); return; }
		if (mark == null) mark = RSQCO_Mark(Actor.Spawn("RSQCO_Mark", at, NO_REPLACE));
		if (mark == null) return;
		mark.SetOrigin(at, true);
		// as big to the eye far off as near by
		double s = clamp((at - from).Length() / 700.0, 0.15, 2.5);
		mark.scale = (s, s);
		if (mark.centre != null) mark.centre.scale = (s, s);
	}
	override void WorldUnloaded(WorldEvent e) { Drop(); }
}
