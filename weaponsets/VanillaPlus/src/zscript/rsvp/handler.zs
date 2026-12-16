// RSVP_Handler: Doom's weapons on a map, and dropped by monsters, become this set's pickups (pickups.zs).
// Only Doom's own classes are swapped: this set's guns are Doom's classes' children, so they are never caught here.

class RSVP_Handler : EventHandler
{
	override void CheckReplacement(ReplaceEvent e)
	{
		if (e.IsFinal)
			return;
		Name n = e.Replacee.GetClassName();
		Class<Actor> r = null;
		switch (n)
		{
		case 'Chainsaw':		r = 'RSVP_PickupChainsaw'; break;
		case 'Pistol':			r = 'RSVP_PickupPistol'; break;
		case 'Shotgun':			r = 'RSVP_PickupShotgun'; break;
		case 'SuperShotgun':	r = 'RSVP_PickupSuperShotgun'; break;
		case 'Chaingun':		r = 'RSVP_PickupChaingun'; break;
		case 'RocketLauncher':	r = 'RSVP_PickupRocketLauncher'; break;
		case 'PlasmaRifle':		r = 'RSVP_PickupPlasmaRifle'; break;
		case 'BFG9000':			r = 'RSVP_PickupBFG9000'; break;
		}
		if (r)
			e.Replacement = r;
	}

	// THE SERIES' BUTTONS (RSQ Controls, design/controls/CONTROLS.md): grip + A is +user3, Brutal Doom's Dual button. BD22's
	// guns gave StartDualWield, which RSQ_Dual turns into the swap; these guns don't, so with the series' layout Dual did
	// nothing here: it was only on the Dual Wield key row, which that layout does not bind (owner 2026-12-16: "they have a
	// broken keybind for it"). +user3 gives it here, as GNRC_Reloaded and WoS_Reloaded do.
	override void WorldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo)
				continue;
			let p = players[n];
			if ((p.cmd.buttons & BT_USER3) && !(p.oldbuttons & BT_USER3))
				p.mo.GiveInventory('StartDualWield', 1);
		}
	}
}
