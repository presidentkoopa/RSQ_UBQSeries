// THE SETS' GEAR LISTS (docs/GEAR_PLAN.md). Written into both halves by forge2/bodies/gear/scripts.py: RSQ Avatar's and the RS Engine bodies'. Mend it there.
// A set, or a pack of gear, has a text file GEARWORN with a line for each thing:
//     gear <actor class> <place> always | owned <weapon> | held <weapon>  [not <body>]
//     place   back chest shoulder_right shoulder_left hip_right hip_left forearm_right forearm_left
//     not     a body that has this one of its own
// The class is a plain actor with a model of its own, its seat at the model's middle, x out of the body, z up, 8 model units a centimetre. A state "Held" gives the sprite its model has as a layer of a weapon (forearms, QuestZDoom).
// Whoever wants a thing to count or to glow changes that actor from its own script: here it is only put in its place.
class RSQAV_GearItem play
{
	class<Actor> cls; Name place, when; String gun, notOn;
	Actor worn; bool had; double pa, pp, pr;                     // the thing itself, and the angles it was last given

	// how much this pawn wants it: 0 not, 1 always, 2 he owns the gun, 3 it is in a hand
	int Want(PlayerPawn pmo)
	{
		if (when == 'always') return 1;
		class<Inventory> w = gun;
		if (!w) return 0;
		let p = pmo.player;
		if (p && ((p.ReadyWeapon && p.ReadyWeapon is w) || (p.OffhandWeapon && p.OffhandWeapon is w))) return 3;
		return when == 'owned' && pmo.FindInventory(w, true) ? 2 : 0;
	}
	void Off() { if (worn) worn.Destroy(); worn = null; had = false; }

	static void Read(out Array<RSQAV_GearItem> list, String body)
	{
		for (int l = Wads.FindLump("GEARWORN", 0); l >= 0; l = Wads.FindLump("GEARWORN", l + 1))
		{
			String text = Wads.ReadLump(l);
			text.Replace("\r", ""); text.Replace("\t", " ");
			Array<String> lines; text.Split(lines, "\n");
			for (int i = 0; i < lines.Size(); i++)
			{
				Array<String> w; lines[i].Split(w, " ", TOK_SKIPEMPTY);
				if (w.Size() < 4 || !(w[0] ~== "gear")) continue;
				let g = new("RSQAV_GearItem");
				g.cls = w[1]; g.place = w[2]; g.when = w[3];
				int at = 4;
				if (g.when != 'always' && w.Size() > 4) { g.gun = w[4]; at = 5; }
				if (w.Size() > at + 1 && w[at] ~== "not") g.notOn = w[at + 1];
				if (!g.cls) { Console.Printf("GEARWORN: no actor called %s", w[1]); continue; }
				if (!(g.notOn ~== body)) list.Push(g);
			}
		}
	}
	// one thing a place: the gun in the hand's before one he owns, that before what is always worn; of two alike the later line
	static bool Wins(Array<RSQAV_GearItem> list, int i, PlayerPawn pmo)
	{
		int mine = list[i].Want(pmo);
		if (mine == 0) return false;
		for (int k = 0; k < list.Size(); k++)
		{
			if (k == i || list[k].place != list[i].place) continue;
			int his = list[k].Want(pmo);
			if (his > mine || (his == mine && k > i)) return false;
		}
		return true;
	}
}
