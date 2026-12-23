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
	Default { Tag "Marine: Stay Here"; Inventory.Icon "RQCIST"; }
	override bool Give(RSQCO_Marine him) { him.Order(RSQCO_Marine.O_STAY, him.pos); return true; }
}

class RSQCO_CmdCome : RSQCO_Command
{
	Default { Tag "Marine: Come Along"; Inventory.Icon "RQCICM"; }
	override bool Give(RSQCO_Marine him) { him.Order(RSQCO_Marine.O_COME, him.pos); return true; }
}

class RSQCO_CmdGo : RSQCO_Command
{
	Default { Tag "Marine: Go Where I Point"; Inventory.Icon "RQCIGO"; }
	override bool Give(RSQCO_Marine him)
	{
		let pmo = PlayerPawn(owner);
		if (pmo == null || pmo.player == null) return false;
		Vector3 from = (pmo.pos.xy, pmo.player.viewz);
		double yaw = pmo.angle, pit = pmo.pitch;
		if (RSQCO_Hands.InVR(pmo))
		{
			from = pmo.AttackPos;
			Vector3 ap = pmo.AttackDir(pmo, pmo.angle, pmo.pitch);
			yaw = ap.x; pit = ap.y;
		}
		FLineTraceData tr;
		if (!pmo.LineTrace(yaw, 1600, pit, TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr) || tr.HitType == TRACE_HitNone) return false;
		Vector3 to = tr.HitLocation;
		if (tr.HitType == TRACE_HitWall) to.xy -= (cos(yaw), sin(yaw)) * 32.0;
		him.Order(RSQCO_Marine.O_GO, to);
		return true;
	}
}

class RSQCO_CmdFire : RSQCO_Command
{
	Default { Tag "Marine: Hold Fire"; Inventory.Icon "RQCIFR"; }
	override bool Give(RSQCO_Marine him)
	{
		him.holdFire = !him.holdFire;
		him.ackTics = 30;
		him.refused = false;
		SetTag(him.holdFire ? "Marine: Fire At Will" : "Marine: Hold Fire");
		him.Say(him.holdFire ? "ORDER hold fire" : "ORDER fire at will");
		return true;
	}
}
