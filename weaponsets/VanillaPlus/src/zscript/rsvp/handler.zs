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
}
