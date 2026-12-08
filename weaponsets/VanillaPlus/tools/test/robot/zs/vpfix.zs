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
		if (e.Name ~== "vpfix_miss") missLog = 3;
		if (e.Name ~== "vpfix_mons")
		{
			let it = ThinkerIterator.Create('Actor'); Actor m;
			Vector2 fw = (cos(mo.angle), sin(mo.angle)), lf = (-sin(mo.angle), cos(mo.angle));
			while (m = Actor(it.Next())) if (m.bISMONSTER) { Vector3 d = m.pos - mo.pos; Console.Printf("VPMON %s ahead %.1f left %.1f up %.1f h %.0f r %.0f", m.GetClassName(), d.xy dot fw, d.xy dot lf, d.z, m.height, m.radius); }
		}
		if (e.Name ~== "vpfix_rsr")
		{
			let st = RSR_ReloadHandler.StateOf(PlayerPawn(mo));
			let w = mo.player.ReadyWeapon;
			Console.Printf("VPRSR t%d %s phase %d lock %d loaded %d clip %d", level.maptime, w ? w.GetClassName() : 'None', st ? st.phase : -9,
				st ? st.slideLock : -1, RSVP_Gun(w) ? RSVP_Gun(w).Loaded() : -1, mo.CountInv('Clip'));
		}
		if (e.Name ~== "vpfix_ammo")
		{
			let w = mo.player.ReadyWeapon;
			Console.Printf("VPAMMO t%d %s loaded %d clip %d shell %d cell %d", level.maptime, w ? w.GetClassName() : 'None', RSVP_Gun(w) ? RSVP_Gun(w).Loaded() : -1,
				mo.CountInv('Clip'), mo.CountInv('Shell'), mo.CountInv('Cell'));
		}
		if (e.Name ~== "vpfix_puffs")	// each puff: how far ahead of the player and how far to his left (+) or right (-)
		{
			let it = ThinkerIterator.Create('BulletPuff');
			Actor p;
			Vector2 fw = (cos(mo.angle), sin(mo.angle)), lf = (-sin(mo.angle), cos(mo.angle));
			while (p = Actor(it.Next()))
			{
				Vector2 d = p.pos.xy - mo.pos.xy;
				double ahead = d dot fw, left = d dot lf;
				Console.Printf("VPPUFF t%d ahead %.1f left %.1f deg %.2f z %.1f", level.maptime, ahead, left, atan2(left, ahead), p.pos.z - mo.pos.z);
				p.Destroy();
			}
		}
	}
	int missLog;
	override void WorldThingSpawned(WorldEvent e)
	{
		let c = e.Thing;
		if (!c || !c.bMISSILE || !(c.target is 'PlayerPawn') || missLog <= 0) return;
		missLog--;
		let mo = c.target;
		Vector2 fw = (cos(mo.angle), sin(mo.angle)), lf = (-sin(mo.angle), cos(mo.angle));
		Vector3 d = c.pos - mo.pos, a = mo.AttackPos - mo.pos;
		Console.Printf("VPMISS t%d %s at ahead %.1f left %.1f up %.1f  vel yaw %.2f pitch %.2f  ctl ahead %.1f left %.1f up %.1f ang %.2f pit %.2f",
			level.maptime, c.GetClassName(), d.xy dot fw, d.xy dot lf, d.z, Actor.deltaangle(mo.angle, atan2(c.vel.y, c.vel.x)), -atan2(c.vel.z, c.vel.xy.Length()),
			a.xy dot fw, a.xy dot lf, a.z, Actor.deltaangle(mo.angle, mo.AttackAngle), mo.AttackPitch);
	}
	override void WorldThingDamaged(WorldEvent e)
	{
		if (e.Thing && !(e.Thing is 'PlayerPawn')) Console.Printf("VPHIT t%d %s %d by %s", level.maptime, e.Thing.GetClassName(), e.Damage, e.Inflictor ? e.Inflictor.GetClassName() : 'None');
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
