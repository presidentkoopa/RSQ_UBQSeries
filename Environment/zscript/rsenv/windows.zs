// RSQ Environment: OPEN WINDOWS (this was OpenWindows). Doom's windows are lines you can see through and not walk through. With
// the switch on, a two-sided line that is impassable, has no middle texture on either side and an opening a player fits
// through, lets you (and shots' owners) climb through it. A line that also stops monsters goes on stopping monsters.
// The old mod read the engine's flags one bit off: a window that stopped both was opened by the sector on one side and shut
// again by the sector on the other. Here each line is asked once, and the ones we opened are remembered, so the row on the
// menu works at once, both ways, in the middle of a map.
class RSEnv_WindowOpener : EventHandler
{
	Array<int> opened;      // the lines this mod opened (saved with the map, as the lines' own flags are)
	bool isOpen;
	const FIT = 40.0;       // map units of opening: with less nobody gets through, so it stays as the mapper made it

	override void WorldTick()
	{
		if (rsenv_windows == isOpen) return;
		if (rsenv_windows) Open(); else Shut();
	}

	void Open()
	{
		isOpen = true;
		opened.Clear();
		for (int i = 0; i < level.Lines.Size(); i++)
		{
			Line l = level.Lines[i];
			if (!(l.flags & Line.ML_BLOCKING) || (l.flags & Line.ML_BLOCKEVERYTHING) || !l.backsector || !l.frontsector || !l.sidedef[1]) continue;
			if (Textured(l.sidedef[0]) || Textured(l.sidedef[1])) continue;
			Vector2 m = l.v1.p + l.delta * 0.5;
			double top = min(l.frontsector.ceilingplane.ZAtPoint(m), l.backsector.ceilingplane.ZAtPoint(m)), bot = max(l.frontsector.floorplane.ZAtPoint(m), l.backsector.floorplane.ZAtPoint(m));
			if (top - bot < FIT && l.frontsector != l.backsector) continue;
			l.flags &= ~Line.ML_BLOCKING;
			opened.Push(i);
		}
		if (rsenv_debug) Console.Printf("RSEnv: %d windows opened", opened.Size());
	}

	void Shut()
	{
		isOpen = false;
		for (int i = 0; i < opened.Size(); i++) level.Lines[opened[i]].flags |= Line.ML_BLOCKING;
		if (rsenv_debug) Console.Printf("RSEnv: %d windows shut again", opened.Size());
		opened.Clear();
	}

	static bool Textured(Side s) { return s && s.GetTexture(Side.mid).IsValid(); }
}
