// RSQ Companion: HIS GADGETS, with RSQ Gadgets loaded (work order F6 and R8; owner 2026-12-24: "Yes: I change Gadgets").
//   the spring mine   two or more monsters are coming at him or you on foot, the nearest still GT_FIRST off (the mine lies
//                     still 40 tics before it is live): he leaves one where he stands, GT_MINES a map, and never with you
//                     inside GT_CLEAR of it. (It was "when he backs off" until 2026-12-24: with a pistol he never does)
//   the holo decoy    he goes DOWN with monsters after him: he drops one, GT_DECOYS a map, and they go for it instead
// ONLY A KIND YOU CARRY YOURSELF (Gadgets' "count"), as with his guns; his are his own and nothing leaves your pockets. The
// tool is Gadgets' own, set by its own request ("friend.set", drops.zs, added for him): your kill, and a friend is spared as
// Gadgets spares one. Distance Grab has nothing for him: its grab is a player's palm.
// Switch: His Gadgets (rsqco_gadgets). The numbers are this lane's own.
extend class RSQCO_Marine
{
	// GT_MINES (a setting now: tune.zs) was 2;             // a map
	// GT_DECOYS (a setting now: tune.zs) was 1;            // a map
	const GT_EVERY = 350;           // tics between two mines
	const GT_NEAR = 420.0;          // a monster on foot this near counts
	const GT_FIRST = 130.0;         // the nearest of them is still this far off
	const GT_CLEAR = 150.0;         // you are at least this far from where he sets one (its blast reaches 185, and spares you to a tenth)

	int gtMines, gtDecoys, gtNext, nGadget;
	String gtMap;
	double gtNearest;               // how far off the nearest of the last crowd was
	transient CVar cvGadgets;

	Service GadgetService(String what)
	{
		if (leader == null || HallHolds()) return null;
		if (!ToysOn()) return null;
		if (cvGadgets == null) cvGadgets = CVar.FindCVar("rsqco_gadgets");
		if (cvGadgets != null && !cvGadgets.GetBool()) return null;
		Service sv = RSQCO_Series.Ask("RSQGA_Service");
		if (sv == null || sv.GetInt("count", what, 0, 0, leader) <= 0) return null;
		if (gtMap != level.MapName) { gtMap = level.MapName; gtMines = GT_MINES; gtDecoys = GT_DECOYS; }
		return sv;
	}

	// monsters coming on foot at him or at you
	int GadgetCrowd()
	{
		int n = 0, looked = 0;
		gtNearest = GT_NEAR;
		let it = BlockThingsIterator.Create(self, GT_NEAR);
		while (it.Next() && looked < 2000)
		{
			looked++;
			Actor mo = it.thing;
			if (mo == null || (mo.target != self && mo.target != leader) || !Hostile(mo) || mo.bFloat || mo.bNoGravity) continue;
			double far = Distance2D(mo);
			if (far > GT_NEAR) continue;
			n++;
			gtNearest = min(gtNearest, far);
		}
		return n;
	}

	// every tic he is on his feet (marine.zs Think)
	void GadgetTick()
	{
		int now = level.maptime;
		if (now < gtNext || ((now + born) & 7) != 3) return;
		if (foe == null || now - foeSeen > 8 || holdFire || !OnFloor() || Distance2D(leader) < GT_CLEAR) return;
		Service sv = GadgetService("RSQGA_Mine");
		if (sv == null || gtMines <= 0 || GadgetCrowd() < 2 || gtNearest < GT_FIRST) return;
		gtNext = now + GT_EVERY;
		if (sv.GetInt("friend.set", "RSQGA_Mine", leader.PlayerNumber(), 0, self) != 1) return;
		gtMines--; nGadget++;
		Say(String.Format("GADGET a spring mine where he stands; %d left this map", gtMines));
	}

	// (marine.zs GoDown)
	void GadgetDown()
	{
		Service sv = GadgetService("RSQGA_Decoy");
		if (sv == null || gtDecoys <= 0) return;
		int after = 0, looked = 0;
		let it = BlockThingsIterator.Create(self, 1200);
		while (it.Next() && looked < 4000) { looked++; if (it.thing != null && it.thing.target == self && Hostile(it.thing)) after++; }
		if (after == 0) return;
		if (sv.GetInt("friend.set", "RSQGA_Decoy", leader.PlayerNumber(), 0, self) != 1) return;
		gtDecoys--; nGadget++;
		Say(String.Format("GADGET he drops a holo decoy as he goes down: %d were after him", after));
	}
}
