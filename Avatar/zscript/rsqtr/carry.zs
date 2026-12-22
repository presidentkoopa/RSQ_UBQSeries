// EVERYTHING YOU WEAR GOES WITH YOU (2026-12-22, his PC: "the arms are short so the hands evidently stretch out and the mesh seperates").
//
// A tic goes: your input, then WorldTick, then the things that move, you among them (p_tick.cpp:168-173). So whatever a WorldTick hangs on
// you is hung where you stood BEFORE this tic's step, and the picture shows you after it: walking, all of it hung a step behind your eyes,
// 14 cm, twice that running, while your hands, which the engine draws from your eyes, did not. Measured on the rig, 2026-12-22.
//
// So: this runs first in WorldTick and notes where you stand; Put is SetOrigin for a thing that is worn, and keeps it in a list; and a
// thinker that runs right after the players do (statnum 95: they are 33, everything else is 100 and up) moves the list on by the step you
// took. Nothing else changes: whoever places a thing still works out the place from where you are when he asks.
class RSQTR_CarryEar play { virtual void Carried(Vector3 d) {} }          // for what is worn and is not an actor (the arms drawn with the hands: rsqav/armlayer.zs)

class RSQTR_CarryLate : Thinker
{
	override void Tick()
	{
		let h = RSQTR_Carry(EventHandler.Find("RSQTR_Carry"));
		if (!h || h.last != self) { Destroy(); return; }                  // (one from a saved game: the handler has made itself another)
		h.StepOn();
	}
}

class RSQTR_Carry : EventHandler
{
	transient RSQTR_CarryLate last;
	transient Array<Actor> worn;
	transient Array<int> glides;
	transient Array<RSQTR_CarryEar> ears;
	private transient Vector3 from;
	private transient double fromZ;
	private transient int open;          // maptime + 1 while this tic's things are being hung, 0 once they have been carried

	override void WorldTick()
	{
		worn.Clear(); glides.Clear();
		let p = players[consoleplayer];
		open = 0;
		if (!p.mo) return;
		if (!last) { last = new("RSQTR_CarryLate"); last.ChangeStatNum(95); }
		from = p.mo.pos; fromZ = p.viewz;
		open = level.maptime + 1;
	}

	static void Put(Actor a, Vector3 at, bool glide = true)
	{
		if (!a) return;
		a.SetOrigin(at, glide);
		let h = RSQTR_Carry(RSQTR_CvKeep.Handler("RSQTR_Carry"));
		if (!h || h.open != level.maptime + 1) return;
		h.worn.Push(a); h.glides.Push(glide);
	}

	void StepOn()
	{
		if (open != level.maptime + 1) return;
		open = 0;
		let p = players[consoleplayer];
		if (!p.mo) return;
		// the height is the view's, which the engine has set already: the step up a stair comes to it next tic
		Vector3 d = (p.mo.pos.x - from.x, p.mo.pos.y - from.y, p.viewz - fromZ);
		if (d == (0, 0, 0) || d.Length() > 64.0) return;                 // (further than that is a teleport: they are placed anew next tic)
		for (int i = 0; i < worn.Size(); i++)
		{
			let a = worn[i];
			if (!a) continue;
			bool twice = false;
			for (int k = i - 1; k >= 0; k--) if (worn[k] == a) { twice = true; break; }      // (placed twice in one tic)
			if (!twice) a.SetOrigin(a.pos + d, glides[i] != 0);
		}
		for (int i = 0; i < ears.Size(); i++) if (ears[i]) ears[i].Carried(d);
	}
}
