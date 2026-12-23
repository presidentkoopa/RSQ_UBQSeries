// WHAT THE PLAYER CARRIES, REMEMBERED (RSQ Distance Grab's rsqdg/bag.zs under Melee's name, 2026-12-22; change one, change both). FindInventory and CountInv walk the player's whole item
// chain -- some 90 items in play, 230 with everything -- and a thing he does not carry costs the full walk every time it is
// asked for. This keeps the answers. A thing he carries is kept by pointer, good for as long as it is his. "He has none" is
// kept until something is added: the engine puts every new item at the front of the chain (AddInventory), so an unchanged front
// means nothing was added. The first four are compared, not one, because LegenDoom's RSLD_Amp moves itself to the front; and
// everything is asked again once a second whatever the front says. Same answers as the engine's own, so the world is the same.
// Keep it in a transient field (a loaded save starts an empty one). i is the caller's own number for that class, always the same.
class RSQML_Bag play
{
	private Actor who;
	private Array<Inventory> got;
	private Array<int> none;
	private Inventory h0, h1, h2, h3;
	private int gen, since;

	// once a tic, before asking
	void Open(Actor mo, int slots)
	{
		if (who == mo && got.Size() == slots && level.maptime >= since && level.maptime - since < 35) return;
		who = mo; since = level.maptime; gen = 1;
		h0 = null; h1 = null; h2 = null; h3 = null;
		got.Resize(slots); none.Resize(slots);
		for (int i = 0; i < slots; i++) { got[i] = null; none[i] = 0; }
	}
	Inventory Find(int i, class<Inventory> c)
	{
		Inventory it = got[i];
		if (it && it.Owner == who) return it;
		if (!who || !c) return null;
		Inventory a = who.Inv, b = a ? a.Inv : null, d = b ? b.Inv : null, e = d ? d.Inv : null;
		if (a != h0 || b != h1 || d != h2 || e != h3) { h0 = a; h1 = b; h2 = d; h3 = e; gen++; }
		if (none[i] == gen) return null;
		it = who.FindInventory(c);
		got[i] = it;
		if (!it) none[i] = gen;
		return it;
	}
	int Count(int i, class<Inventory> c) { let it = Find(i, c); return it ? it.Amount : 0; }
	// take one, if he has it at all
	void Take(int i, class<Inventory> c, int n = 1) { if (Find(i, c)) who.TakeInventory(c, n); }
}
