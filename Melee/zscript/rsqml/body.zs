// WHAT THE PLAYER CARRIES FOR MELEE'S DAMAGE: a monster thrown out of the Headlock hits for more. An item, because an item's ModifyDamage is the engine's own place to change
// a blow. Given to every player while Melee is loaded; it does nothing on its own.
// (THE GUARD was here until 2026-12-24, both fists at the face stopping everything from in front; and the Human Shield. The owner: RSQ ShieldSaw "would nullify all the guard
// stuff", and the avatar "always has" it.)
class RSQML_Body : Inventory
{
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.UNCLEARABLE +INVENTORY.QUIET }

	static void Ensure(PlayerPawn pmo)
	{
		if (!pmo) return;
		int n = pmo.PlayerNumber();
		let k = n >= 0 && n < MAXPLAYERS ? RSQML_Sim.Get() : null;
		if (k && k.body[n] && k.body[n].owner == pmo) return;
		Inventory b = pmo.FindInventory("RSQML_Body");
		if (!b) b = pmo.GiveInventoryType("RSQML_Body");
		if (k) k.body[n] = b;
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		let pawn = PlayerPawn(owner);
		if (!pawn || damage <= 0) return;
		if (passive) return;
		// THROW INTO: a monster you threw out of the Headlock hits for its multiplier (headlock.zs RSQML_ThrownInto)
		double ti = RSQML_ThrownInto.MultFor(inflictor, pawn);
		if (ti > 0)
		{
			newdamage = int(round(damage * ti));
			if (RSQML.Debug() > 0) Console.Printf("RSQML throw into: %d -> %d", damage, newdamage);
			return;
		}
	}
}
