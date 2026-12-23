// RSQ Gadgets -- WHERE THEY COME FROM, and what other mods ask.
// DROPS (rsqga_drops, on; rsqga_drop_chance, in a hundred): a monster you kill may leave one, and one or two lie beside a map's own items.
class RSQGA_Drops : EventHandler
{

	static bool On() { return RSQGA_Handler.Flag("rsqga_drops"); }
	static int PerThousand() { let c = RSQGA_CvKeep.Find("rsqga_drop_chance"); return c ? int(clamp(c.GetFloat(), 0.0, 25.0) * 10) : 10; }

	static class<Actor> Pick()
	{
		static const String WHAT[] = { "RSQGA_Mine", "RSQGA_Shield", "RSQGA_Decoy", "RSQGA_SentryGun", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "RSQGA_Swarmers", "RSQGA_Teleporter", "RSQGA_Emergency", "RSQGA_Beacon" };
		static const int ODDS[] = { 26, 15, 13, 12, 7, 7, 7, 4, 3, 3, 3 };		// in a hundred
		int r = random[RSQGA_Drop](0, 99), i = 0;
		while (i < ODDS.Size() - 1 && r >= ODDS[i]) { r -= ODDS[i]; i++; }
		class<Actor> c = WHAT[i];
		return c;
	}

	override void WorldThingDied(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bIsMonster || !m.bCountKill || m.bFRIENDLY || !On()) return;
		if (random[RSQGA_Drop](0, 999) >= PerThousand()) return;
		let a = Inventory(Actor.Spawn(Pick(), m.pos + (0, 0, 12), ALLOW_REPLACE));
		if (!a) return;
		a.bDropped = true;
		a.vel = (frandom[RSQGA_Drop](-1.5, 1.5), frandom[RSQGA_Drop](-1.5, 1.5), 6);
	}

	// once a map, as RSQ Grenade scatters its own (scatter.zs): beside an item that lies there, never more than two
	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame || e.IsReopen || !On()) return;
		int chance = PerThousand(), n = 0;
		Array<Inventory> items;
		let it = ThinkerIterator.Create("Inventory");
		Inventory i;
		while (i = Inventory(it.Next())) if (!i.Owner && i.bSpecial) items.Push(i);
		for (int j = 0; j < items.Size() && n < 2; j++)
		{
			if (random[RSQGA_Drop](0, 999) >= chance) continue;
			let a = Actor.Spawn(Pick(), items[j].pos + (0, -18, 0), ALLOW_REPLACE);
			if (!a) continue;
			if (!a.TestMobjLocation()) a.SetOrigin(items[j].pos, false);
			n++;
		}
	}
}

// RSQGA_Service, asked by name (ServiceIterator.Find("RSQGA_Service")): the crane, the kiosk, the bar and the Wheel's ring of items.
//   GetString("list")                          every class, a comma between
//   GetString("name", class)                   its Tag, "Name - what it does"
//   GetInt("give", class, n, 0, pawn)          n of it (0 is 1) into the pawn's pockets; answers how many went in
//   GetInt("room", class, 0, 0, pawn)          would one more of it fit in the pawn's pockets: 1 or 0 (the gadget machine, before it takes the gold)
//   GetInt("count", class, 0, 0, pawn)         how many it has; a tool that is out and still answers to its owner counts as 1
class RSQGA_Service : Service
{
	static const String LIST[] = { "RSQGA_SentryGun", "RSQGA_HeadGun", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "RSQGA_Decoy", "RSQGA_Shield", "RSQGA_Teleporter", "RSQGA_Emergency", "RSQGA_Mine", "RSQGA_Swarmers", "RSQGA_Beacon" };

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "list")
		{
			String s = "";
			for (int i = 0; i < LIST.Size(); i++)
			{
				class<Weapon> c = LIST[i];
				if (c) s = s .. (s == "" ? "" : ",") .. LIST[i];
			}
			return s;
		}
		if (request ~== "name") { class<Weapon> c = stringArg; if (c) return GetDefaultByType(c).GetTag(); }
		return "";
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let pmo = PlayerPawn(objectArg);
		if (!pmo || !(request ~== "give" || request ~== "count" || request ~== "room")) return 0;
		class<Weapon> c = stringArg;
		if (!c || stringArg.Left(6) != "RSQGA_") return 0;
		if (request ~== "count")
		{
			let have = pmo.FindInventory(c);
			let w = RSQGA_Tool(have);
			if (!w) return have ? 1 : 0;
			return w.StillOut() ? max(w.Count(), 1) : w.Count();
		}
		if (request ~== "room")
		{
			let have = pmo.FindInventory(c);
			let w = RSQGA_Tool(have);
			if (!w) return have ? 0 : 1;
			if (w.AmmoType1) return w.Ammo1 && w.Ammo1.Amount < w.Ammo1.MaxAmount ? 1 : 0;
			return w.stock < w.most && w.stock + (w.StillOut() ? 1 : 0) + 1 <= w.most ? 1 : 0;
		}
		int n = 0, want = clamp(intArg, 1, 8);
		class<RSQGA_Tool> t = stringArg;
		if (!t) { if (pmo.FindInventory(c)) return 0; pmo.GiveInventory(c, 1); return pmo.FindInventory(c) ? 1 : 0; }
		while (n < want && RSQGA_Handler.Give(pmo, t)) n++;
		return n;
	}
}
