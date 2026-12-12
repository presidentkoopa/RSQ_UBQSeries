// The Voxels page (0.9; BD22 VR's Voxels submenu, for this pack): Weapons and Ammo, on / off.
// The voxel pack's VOXELDEF swaps a pickup's sprite for its voxel everywhere, always. Each of those sprites has a plain
// twin (TEXTURES.rsqvox, tools/lib/voxtwin.py): the same picture under a name VOXELDEF does not bind. While a row is off,
// a weapon or ammo pickup lying in the map wears its twin and so is drawn as the mod's own sprite.
// The rows are what YOU see: they are read for this machine's player only and change a drawn sprite, nothing the game
// simulates (as BD22 VR's own Voxels page).
class RSQ_VoxPickups : EventHandler
{
	Array<int> from, to;	// sprite index of a voxel-bound sprite -> its twin's
	int lastMask, lastWorn;

	static int Mask()	// bit 0 weapons, bit 1 ammo: set = voxels
	{
		if (consoleplayer < 0 || consoleplayer >= MAXPLAYERS)
			return 3;
		let w = CVar.GetCVar('rsq_vox_weapons', players[consoleplayer]);
		let a = CVar.GetCVar('rsq_vox_ammo', players[consoleplayer]);
		return ((!w || w.GetBool()) ? 1 : 0) | ((!a || a.GetBool()) ? 2 : 0);
	}

	override void WorldLoaded(WorldEvent e)
	{
		from.Clear(); to.Clear();
		Array<Name> f, t;
		RSQ_VoxTwin.Names(f, t);
		for (int i = 0; i < f.Size(); i++)
		{
			int a = Actor.GetSpriteIndex(f[i]), b = Actor.GetSpriteIndex(t[i]);
			if (a >= 0 && b >= 0)
			{
				from.Push(a);
				to.Push(b);
			}
		}
		lastMask = Mask();
		if (lastMask != 3)
			All();
	}

	// a pickup in the map (no owner): its twin while its row is off, its own sprite (the voxel) while it is on
	void Wear(Actor a, int mask)
	{
		let inv = Inventory(a);
		if (!inv || inv.Owner)
			return;
		int bit = inv is 'Weapon' ? 1 : (inv is 'Ammo' ? 2 : 0);
		if (!bit)
			return;
		int s = a.sprite;
		if (mask & bit)
		{
			int k = to.Find(s);
			if (k < to.Size())
				a.sprite = from[k];
		}
		else
		{
			int k = from.Find(s);
			if (k < from.Size())
				a.sprite = to[k];
		}
	}

	void All()
	{
		// 2026-12-12 code read: the walk was over every Inventory thinker, every item every player and monster carries
		// (tokens included), once a second while a row is off. Only a pickup in the map is worn, and those are
		// STAT_DEFAULT (carried items are STAT_INVENTORY; BecomePickup puts a dropped one back), so only that list.
		let it = ThinkerIterator.Create('Inventory', Thinker.STAT_DEFAULT);
		Actor a;
		int worn = 0;
		while (a = Actor(it.Next()))
		{
			Wear(a, lastMask);
			if (!Inventory(a).Owner && to.Find(a.sprite) < to.Size())
				worn++;
		}
		let lg = CVar.FindCVar('rsq_switch_log');
		if (lg && lg.GetInt() > 0 && worn != lastWorn)
			Console.Printf("RSQ vox t%d: weapons %s, ammo %s: %d pickups drawn as sprites", level.maptime, (lastMask & 1) ? "voxels" : "sprites", (lastMask & 2) ? "voxels" : "sprites", worn);
		lastWorn = worn;
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		if (lastMask != 3 && e.Thing is 'Inventory')
			Wear(e.Thing, lastMask);
	}

	override void WorldTick()
	{
		int m = Mask();
		// a row changed: every pickup now. A row off: once a second too, for a pickup that went back to its Spawn
		// frame (a dropped gun) and so to its voxel sprite
		if (m != lastMask || (m != 3 && level.maptime % 35 == 0))
		{
			lastMask = m;
			All();
		}
	}
}
