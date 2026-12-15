// RSQ BlastFX -- THE CLASS TABLE (RSBXDATA lumps, read once per map start; every pk3 may carry one).
// Lines are "<kind> <class>": explosive, barrel, art, gore, big. A class that is not loaded is skipped. Comments: // or #.

class RSBX_Data play
{
	Array<Class<Actor> > explosive, barrel, art, gore, big;

	static RSBX_Data Load()
	{
		let d = new("RSBX_Data");
		int lump = -1;
		while ((lump = Wads.FindLump("RSBXDATA", lump + 1, Wads.AnyNamespace)) >= 0)
			d.Parse(Wads.ReadLump(lump));
		return d;
	}

	void Parse(String txt)
	{
		Array<String> lines;
		txt.Replace("\r", "");
		txt.Split(lines, "\n");
		for (int i = 0; i < lines.Size(); i++)
		{
			String l = lines[i];
			int c = l.IndexOf("//");
			if (c >= 0) l = l.Left(c);
			c = l.IndexOf("#");
			if (c >= 0) l = l.Left(c);
			l.Replace("\t", " ");
			Array<String> w;
			l.Split(w, " ", TOK_SKIPEMPTY);
			if (w.Size() < 2) continue;
			Class<Actor> cls = w[1];
			if (!cls) continue;
			String k = w[0].MakeLower();
			if (k == "explosive") explosive.Push(cls);
			else if (k == "barrel") barrel.Push(cls);
			else if (k == "art") art.Push(cls);
			else if (k == "gore") gore.Push(cls);
			else if (k == "big") big.Push(cls);
		}
	}

	// a is one of the list's classes, a subclass of one, or replaces one
	static bool InList(Actor a, Array<Class<Actor> > list)
	{
		if (!a) return false;
		Class<Actor> r = Actor.GetReplacee(a.GetClass());
		for (int i = 0; i < list.Size(); i++)
		{
			if (a is list[i]) return true;
			if (r && r != a.GetClass() && (r is list[i])) return true;
		}
		return false;
	}
}
