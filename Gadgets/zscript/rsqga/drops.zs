// RSQ Gadgets -- WHERE THEY COME FROM, and what other mods ask.
// DROPS (rsqga_found, off; rsqga_drop_chance, in a hundred): a monster you kill may leave one, and one or two lie beside a map's own items.
class RSQGA_Drops : EventHandler
{

	static bool On() { return RSQGA_Handler.Flag("rsqga_found"); }
	static int PerThousand() { let c = RSQGA_CvKeep.Find("rsqga_drop_chance"); return c ? int(clamp(c.GetFloat(), 0.0, 25.0) * 10) : 10; }

	static class<Actor> Pick()
	{
		static const String WHAT[] = { "RSQGA_Mine", "RSQGA_MineArms", "RSQGA_MineTrip", "RSQGA_MineBall", "RSQGA_Shield", "RSQGA_Burner", "RSQGA_Decoy", "RSQGA_SentryGun", "RSQGA_SentryLight", "RSQGA_SentryHeavy", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "RSQGA_Swarmers", "RSQGA_Car", "RSQGA_Scanner", "RSQGA_Teleporter", "RSQGA_Emergency", "RSQGA_Beacon" };
		static const int ODDS[] = { 14, 9, 9, 9, 9, 7, 8, 5, 5, 3, 3, 3, 3, 4, 3, 2, 2, 1, 1 };		// in a hundred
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
//   GetInt("give", class, n, 0, pawn)          n of it (0 is 1) to the pawn; answers how many he could take
//   GetInt("room", class, 0, 0, pawn)          can the pawn carry one more of it: 1 or 0 (the gadget machine, before it takes the gold)
//   GetInt("friend.set", class, player, 0, friend)   a friend who is no player sets RSQGA_Mine or RSQGA_Decoy down where he stands, for that player: 1 or 0
//   GetInt("count", class, 0, 0, pawn)         how many it has; a tool that is out and still answers to its owner counts as 1
class RSQGA_Service : Service
{
	static const String LIST[] = { "RSQGA_SentryGun", "RSQGA_SentryHeavy", "RSQGA_SentryLight", "RSQGA_HeadGun", "RSQGA_HeadMissile", "RSQGA_HeadFlame", "RSQGA_HeadShock", "RSQGA_Decoy", "RSQGA_Shield", "RSQGA_Burner", "RSQGA_Teleporter", "RSQGA_Emergency", "RSQGA_Mine", "RSQGA_MineArms", "RSQGA_MineTrip", "RSQGA_MineBall", "RSQGA_Swarmers", "RSQGA_Car", "RSQGA_Scanner", "RSQGA_Beacon" };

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

	// "friend.set" (2026-12-24, for RSQ Companion's marine, by the owner's word "Yes: I change Gadgets"): someone who is no player
	// sets a tool down where he stands, for a player. The tool is that player's in every way (whose kill, whom it spares, who may
	// take it back) and nothing leaves his pockets: what the friend sets is the friend's own.
	play int FriendSet(String what, Actor by, int pn)
	{
		if (!by || by.player || pn < 0 || pn >= MAXPLAYERS || !playeringame[pn] || !players[pn].mo) return 0;
		class<RSQGA_Out> oc = null;
		if (what ~== "RSQGA_Mine") oc = "RSQGA_MineOut";
		else if (what ~== "RSQGA_Decoy") oc = "RSQGA_DecoyOut";
		if (!oc) return 0;
		let o = RSQGA_Out(Actor.Spawn(oc, (by.pos.xy, by.floorz), NO_REPLACE));
		if (!o) return 0;
		o.angle = by.angle;
		o.Set(players[pn].mo, 0);
		// the decoy asks only the monsters that are after a PLAYER (decoy.zs Lure): those after the friend are handed to it here
		let d = RSQGA_DecoyOut(o);
		if (d && d.holo)
		{
			let it = BlockThingsIterator.Create(d, RSQGA_DecoyOut.REACH);
			while (it.Next())
			{
				let m = it.thing;
				if (m && m.target == by && d.Hostile(m) && !m.bNOTARGETSWITCH && m.CheckSight(d.holo, SF_IGNOREVISIBILITY)) m.target = d.holo;
			}
		}
		return 1;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "friend.set") return FriendSet(stringArg, Actor(objectArg), intArg);
		let pmo = PlayerPawn(objectArg);
		if (!pmo || !(request ~== "give" || request ~== "count" || request ~== "room")) return 0;
		class<Weapon> c = stringArg;
		if (!c || stringArg.Left(6) != "RSQGA_") return 0;
		if (request ~== "count")
		{
			let have = pmo.FindInventory(c);
			let w = RSQGA_Tool(have);
			if (!w) return have ? 1 : 0;
			return w.Stays() && w.StillOut() ? max(w.Count(), 1) : w.Count();
		}
		if (request ~== "room")
		{
			let have = pmo.FindInventory(c);
			let w = RSQGA_Tool(have);
			if (!w) return have ? 0 : 1;
			if (w.AmmoType1) return w.Ammo1 && w.Ammo1.Amount < w.Ammo1.MaxAmount ? 1 : 0;
			return w.stock < w.most ? 1 : 0;
		}
		int n = 0, want = clamp(intArg, 1, 8);
		class<RSQGA_Tool> t = stringArg;
		if (!t) { if (pmo.FindInventory(c)) return 0; pmo.GiveInventory(c, 1); return pmo.FindInventory(c) ? 1 : 0; }
		while (n < want && RSQGA_Handler.Give(pmo, t)) n++;
		return n;
	}
}
