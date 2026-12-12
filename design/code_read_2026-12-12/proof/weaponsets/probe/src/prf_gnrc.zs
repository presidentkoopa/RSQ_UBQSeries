// TEST ONLY (proof/weaponsets): never shipped.
class PRF_H : EventHandler
{
	int lastMode, flips;
	override void WorldTick()
	{
		let p = players[consoleplayer];
		let r = RSQGW_ARifle(p.OffhandWeapon);
		if (r)
		{
			int m = r.burstMode;
			if (m != lastMode) { flips++; Console.Printf("PRF t%d OFFMODE %s", level.maptime, m ? "burst" : "auto"); }
			lastMode = m;
		}
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		let p = players[consoleplayer];
		let w = p.ReadyWeapon;
		if (e.Name ~== "prf_reserve") { if (w && w.Ammo1) w.Ammo1.Amount = max(0, w.Ammo1.MaxAmount - e.Args[0]); return; }
		if (e.Name ~== "prf_ammo")
		{
			if (w && w.Ammo1 && w.Ammo2)
				Console.Printf("PRFAMMO t%d %s mag %d reserve %d (max %d) total %d", level.maptime, w.GetClassName(), w.Ammo2.Amount, w.Ammo1.Amount, w.Ammo1.MaxAmount, w.Ammo2.Amount + w.Ammo1.Amount);
			return;
		}
		if (e.Name ~== "prf_count")
		{
			let r = RSQGW_ARifle(p.OffhandWeapon);
			Console.Printf("PRFCOUNT t%d offmode_flips %d off %s", level.maptime, flips, p.OffhandWeapon ? "" .. p.OffhandWeapon.GetClassName() : "none");
			flips = 0;
			return;
		}
	}
}
