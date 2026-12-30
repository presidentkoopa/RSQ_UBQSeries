// RSQ Companion: YOU HOLD A GUN OUT TO HIM AND HE TAKES ONE (the owner's list, "throw him a gun"). Run on the rig: notes/TO_TEST.md.
//
// Not thrown: the owner's own rule for what is carried in the hand (RSQ Distance Grab, hold.zs, 2026-12-14: "why would i want to throw anything i
// pull towards me?"): a gun is set down, never thrown. So: carry a gun off the floor with your hand (RSQ Distance Grab) and hold it out to
// him. He puts his hand out for it, and has the same gun from then on (loadout.zs LoadoutSet): a gun that fires
// missiles is his heavy, any other his main. While the order Use This is on he uses the gun you use, and keeps this one for after. YOURS STAYS YOURS, in your hand.
// A gun lying on the floor beside him is not held out: it must be off the floor, at his chest, for TK_HOLD tics. NUMBERS: this lane's.

extend class RSQCO_Marine
{
	const TK_NEAR = 34.0;           // units from him to the gun
	const TK_HOLD = 14;
	int tkHeld, tkNext;
	Actor tkWhat;
	int nTaken;

	void TakesTick()
	{
		int now = level.maptime;
		if (leader == null || foe != null || now < tkNext || ((now + born) & 1) != 0 || Distance2D(leader) > 110.0) { return; }
		Actor found = null;
		let it = BlockThingsIterator.Create(self, TK_NEAR + 24.0);
		int n = 0;
		while (it.Next() && n < 200)
		{
			n++;
			Weapon w = Weapon(it.thing);
			if (w == null || w.owner != null || w.bInvisible) continue;
			if (Distance2D(w) > TK_NEAR || w.pos.z < w.floorz + 14.0 || w.pos.z > pos.z + height) continue;
			found = w;
			break;
		}
		if (found == null || found != tkWhat) { tkWhat = found; tkHeld = 0; return; }
		tkHeld += 2;
		if (tkHeld < TK_HOLD) return;
		tkHeld = 0;
		tkNext = now + 175;
		let g = TableGun(Weapon(found));
		if (g == null || isDown || !Kitted()) { refused = true; ackTics = 30; Say(String.Format("TAKES no: %s is not in the pack's table for him", found.GetClassName())); return; }
		bool has = g.weapon ~== loMain || g.weapon ~== loHeavy;
		if (has) { ackTics = 30; refused = false; Say("TAKES he has that one"); return; }     // (a nod)
		if (body != null && !body.shotOn) body.DoArm("offer", AngleTo(leader), 2.0);
		LoadoutSet(g);
		nTaken++;
		Say(String.Format("TAKES the %s you held out", g.title));
	}
}
