// RIG ONLY (Vanilla+ fixes check): the main gun's psprite sprite and frame as they change (after the reload's Draw: logged a
// tic late), the reload's handle layer, actor counts, and a few gun fields. netevent vpfix_psp:<tics>, vpfix_count:<class>
class VPFIX_H : EventHandler
{
	int stopAt, lastSpr, lastFr;
	bool lastHandle;
	override void NetworkProcess(ConsoleEvent e)
	{
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		if (e.Name.Left(10) ~== "vpfix_psp:") { stopAt = level.maptime + e.Name.Mid(10).ToInt(); lastSpr = -1; }
		if (e.Name.Left(12) ~== "vpfix_count:")
		{
			Name n = e.Name.Mid(12);
			int c = 0;
			let it = ThinkerIterator.Create(n);
			while (it.Next()) c++;
			Console.Printf("VPCOUNT t%d %s %d", level.maptime, n, c);
		}
		if (e.Name ~== "vpfix_gun")
		{
			let w = RSVP_Gun(mo.player.ReadyWeapon);
			if (w) Console.Printf("VPGUN t%d %s loaded %d scope3x %d looping %d nomag %d rfg %d", level.maptime, w.GetClassName(), w.Loaded(), w.scope3x, w.looping,
				w.noMagToken != 'None' ? mo.CountInv(w.noMagToken) : -1, mo.CountInv('RFGLoaded'));
			Console.Printf("VPSCOPE t%d index %d cams %d", level.maptime, RSQ_ScopeTable.Index(mo.player.ReadyWeapon), CountOf('RSQ_ScopeCam'));
		}
	}
	static int CountOf(Name n) { int c = 0; let it = ThinkerIterator.Create(n); while (it.Next()) c++; return c; }
	override void WorldTick()
	{
		if (level.maptime > stopAt) return;
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		let psp = mo.player.FindPSprite(PSP_WEAPON);
		bool handle = mo.player.FindPSprite(2103) != null;
		if (psp && (psp.Sprite != lastSpr || psp.Frame != lastFr || handle != lastHandle))
		{
			lastSpr = psp.Sprite; lastFr = psp.Frame; lastHandle = handle;
			static const Name nm[] = { 'RVGN', 'RVNM', 'RVNP', 'RVNB', 'RVNT', 'TNT1' };
			String sn = "" .. int(psp.Sprite);
			for (int k = 0; k < nm.Size(); k++) if (psp.Sprite == Actor.GetSpriteIndex(nm[k])) sn = nm[k];
			Console.Printf("VPPSP t%d %s %s handle %d", level.maptime, sn, String.Format("%c", 65 + psp.Frame), handle);
		}
	}
}
