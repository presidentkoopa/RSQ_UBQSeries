// RSQ_Companion -- HIS ORDERS AS THINGS YOU CARRY (owner 2026-12-23 06:57: "how about a quickwheel for commands, as well?").
//
// Four things in your pockets that are never used up. Each has INVENTORY.INVBAR, a name and a picture, so:
//   RSQ Wheel puts them on its ITEMS ring (Wheel/zscript/wheel/wr_q_items.zs: everything he carries with INVBAR, from any mod).
//     Open the Wheel, take ITEMS, pull the trigger on the order. Nothing of the Wheel is changed.
//   Without the Wheel they are on the inventory bar, and a key bound to "use RSQCO_CmdStay" gives that order.
//
//   STAY HERE         he stays where he is.                 COME ALONG        he walks your trail back to you.
//   GO WHERE I POINT  to the place your gun hand points at (your eyes, without a headset), if he can see a way.
//   HOLD FIRE         he lowers his gun and shoots nothing until you take it again: then it says FIRE AT WILL.
//   THAT ONE          the monster you point at is his: first, and to the finish.
//
// The handler hands them out while he is there and Command Items is on, and takes them back when not (handler.zs).

class RSQCO_Command : Inventory
{
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 2;
		+INVENTORY.INVBAR
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}

	virtual bool Give(RSQCO_Marine him) { return false; }

	override bool Use(bool pickup)
	{
		if (pickup || owner == null) return false;
		let him = RSQCO_Hands.Him();
		if (him == null || him.leader != owner) return false;
		if (!Give(him)) return false;
		Amount = 2;                 // the engine takes one for the use: an order is never used up
		return true;
	}
}

class RSQCO_CmdStay : RSQCO_Command
{
	Default { Tag "Rip: Wait here!"; Inventory.Icon "RQCIST"; }
	override bool Give(RSQCO_Marine him) { him.Order(RSQCO_Marine.O_STAY, him.pos); return true; }
}

class RSQCO_CmdCome : RSQCO_Command
{
	Default { Tag "Rip: Follow Me!"; Inventory.Icon "RQCICM"; }
	override bool Give(RSQCO_Marine him) { him.Order(RSQCO_Marine.O_COME, him.pos); return true; }
}

class RSQCO_CmdGo : RSQCO_AimedCommand
{
	Default { Tag "Rip: Go Where I Point"; Inventory.Icon "RQCIGO"; }
	override bool GiveAt(RSQCO_Marine him, PlayerPawn pmo, Vector3 from, double yaw, double pit)
	{
		FLineTraceData tr;
		if (!pmo.LineTrace(yaw, RSQCO_Marine.MW_POINT, pit, TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr) || tr.HitType == TRACE_HitNone) return false;
		Vector3 to = tr.HitLocation;
		if (tr.HitType == TRACE_HitWall) to.xy -= (cos(yaw), sin(yaw)) * 32.0;
		him.Order(RSQCO_Marine.O_GO, to);
		return true;
	}
}

// THAT ONE (work order C2: your pointing is his order). The monster your gun hand points at (your eyes, without a headset)
// is his: he goes for it before anything else, and this one he may finish. It is the same line GO WHERE I POINT reads, and
// the line RSQ LaserSight draws its beam on, so with a laser on your gun the dot is what you are telling him.
class RSQCO_CmdThat : RSQCO_AimedCommand
{
	Default { Tag "Rip: Sic 'em!"; Inventory.Icon "RQCITG"; }
	override bool GiveAt(RSQCO_Marine him, PlayerPawn pmo, Vector3 from, double yaw, double pit)
	{
		if (him.NotYours()) { him.NoOrder(); return true; }      // (hunt.zs: he shoots no monster for you. It would have taken him off the hunt)
		FLineTraceData tr;
		Actor v = null;
		if (pmo.LineTrace(yaw, 2048, pit, TRF_ABSPOSITION, from.z, from.x, from.y, tr) && tr.HitType == TRACE_HitActor) v = tr.HitActor;
		if (v == him && v != null)
		{
			// (he stands in the way: look past him)
			FLineTraceData tr2;
			if (pmo.LineTrace(yaw, 2048, pit, TRF_ABSPOSITION, tr.HitLocation.z, tr.HitLocation.x + cos(yaw) * 40.0, tr.HitLocation.y + sin(yaw) * 40.0, tr2) && tr2.HitType == TRACE_HitActor) v = tr2.HitActor;
		}
		if (v == null || !him.Hostile(v)) { him.refused = true; him.ackTics = 30; him.Say("ORDER that one: nothing there to shoot"); return true; }
		him.ThatOne(v);
		return true;
	}
	// the mark on whoever is under the line, else where it ends
	override bool, Vector3 MarkAt(RSQCO_Marine him, PlayerPawn pmo, Vector3 from, double yaw, double pit)
	{
		FLineTraceData tr;
		Vector3 to = from;
		if (!pmo.LineTrace(yaw, 2048, pit, TRF_ABSPOSITION, from.z, from.x, from.y, tr) || tr.HitType == TRACE_HitNone) return false, to;
		if (tr.HitType == TRACE_HitActor && tr.HitActor != null && him.Hostile(tr.HitActor)) to = tr.HitActor.pos + (0, 0, tr.HitActor.height * 0.5);
		else to = tr.HitLocation - tr.HitDir * 4.0;
		return true, to;
	}
}

// THE MARK ON THE ONE YOU GAVE HIM: RSQ ShieldSaw's own lock diamond (its SSQ_LockMark and SSQ_LockCentre, ShieldSaw/zscript/
// ssq/disc.zs 703-775: the same pictures under this pack's sprite names, the same two actors, drawn the same way), in his
// colour, not the ShieldSaw's green. So a monster marked for him looks like a monster marked in this series.
class RSQCO_Mark : Actor
{
	const HIS = 0x40FFC0;
	Actor centre;
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
		RenderStyle "AddShaded";
		Alpha 0.95;
		Scale 0.35;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		SetShade(HIS);
		Follow();
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		Follow();
	}
	void Follow()
	{
		if (!centre) centre = Spawn('RSQCO_MarkCentre', pos);
		if (!centre) return;
		if (centre.pos != pos) centre.SetOrigin(pos, true);
		centre.frame = frame;
	}
	override void OnDestroy()
	{
		if (centre) centre.Destroy();
		Super.OnDestroy();
	}
	States
	{
	Spawn:
		RQMK ABCD 3 Bright;             // (TEXTURES.txt: the RQCM pictures by a name no other pack has)
		Loop;
	}
}

class RSQCO_MarkCentre : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.95;
		Scale 0.35;
	}
	States
	{
	Spawn:
		RQCN A -1 Bright;       // the frame letter is copied from the ring every tic
		Stop;
	Names:                      // never entered: it makes the engine know the other frames
		RQCN BCD -1;
		Stop;
	}
}

class RSQCO_CmdFire : RSQCO_Command
{
	Default { Tag "Rip: Hold Fire!"; Inventory.Icon "RQCIFR"; }
	override bool Give(RSQCO_Marine him)
	{
		if (him.against) { him.NoOrder(); return true; }         // (as Order, marine.zs)
		him.holdFire = !him.holdFire;
		him.ackTics = 30;
		him.refused = false;
		SetTag(him.holdFire ? "Rip: Fire At Will" : "Rip: Hold Fire!");
		him.Say(him.holdFire ? "ORDER hold fire" : "ORDER fire at will");
		return true;
	}
}

// 1 v 1 (duel.zs). Taken again, it is called off.
class RSQCO_CmdDuel : RSQCO_Command
{
	Default { Tag "Rip: Duel"; Inventory.Icon "RQCIVS"; }
	override bool Give(RSQCO_Marine him) { if (him.broken || (him.NotYours() && !him.duelOn)) him.NoOrder(); else him.DuelAsk(); return true; }      // (broken: he takes no orders, so no round of his is called off)
}
