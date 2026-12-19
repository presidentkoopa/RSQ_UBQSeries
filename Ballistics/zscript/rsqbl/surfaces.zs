// RSQ Ballistics: what textures are made of. The weapon sets' own reader (zscript/rsq/ballistics.zs RSQ_Surfaces), under this
// mod's names so it works with no weapon set loaded. It reads every SURFACES lump of every pack loaded; a later rule wins.
// What textures are made of: the SURFACES lump(s), `surface name { walls = ...
// flats = ... any = ... }`, * any run and ? one character, later rules win,
// `surface none` un-tags. Untagged textures count as concrete.
class RSQBL_SurfRule
{
	String pat;
	String surface;
	int kind;		// 0 walls, 1 flats, 2 any
}

class RSQBL_Surfaces
{
	Array<RSQBL_SurfRule> rules;
	Map<String, String> cache;
	bool loaded;

	static bool Glob(String pat, String str)
	{
		pat = pat.MakeUpper();
		str = str.MakeUpper();
		int p = 0, s = 0, star = -1, mark = 0;
		int pl = pat.Length(), sl = str.Length();
		while (s < sl)
		{
			if (p < pl && (pat.ByteAt(p) == 63 || pat.ByteAt(p) == str.ByteAt(s)))
			{
				p++;
				s++;
			}
			else if (p < pl && pat.ByteAt(p) == 42)
			{
				star = p;
				p++;
				mark = s;
			}
			else if (star >= 0)
			{
				p = star + 1;
				mark++;
				s = mark;
			}
			else
			{
				return false;
			}
		}
		while (p < pl && pat.ByteAt(p) == 42)
			p++;
		return p == pl;
	}

	static String Trim(String s)
	{
		int a = 0, b = s.Length();
		while (a < b && (s.ByteAt(a) == 32 || s.ByteAt(a) == 9 || s.ByteAt(a) == 13))
			a++;
		while (b > a && (s.ByteAt(b - 1) == 32 || s.ByteAt(b - 1) == 9 || s.ByteAt(b - 1) == 13))
			b--;
		return s.Mid(a, b - a);
	}

	void Load()
	{
		if (loaded)
			return;
		loaded = true;
		int lump = -1;
		while ((lump = Wads.FindLump("SURFACES", lump + 1, Wads.GlobalNamespace)) >= 0)
			Parse(Wads.ReadLump(lump));
	}

	void Parse(String text)
	{
		Array<String> lines;
		text.Split(lines, "\n");
		String cur = "";
		for (int i = 0; i < lines.Size(); i++)
		{
			String ln = lines[i];
			int c = ln.IndexOf("//");
			if (c >= 0)
				ln = ln.Left(c);
			ln = Trim(ln);
			if (ln.Length() == 0 || ln == "{" || ln == "}")
				continue;
			if (ln.Left(8).MakeLower() == "surface ")
			{
				cur = Trim(ln.Mid(8));
				continue;
			}
			int eq = ln.IndexOf("=");
			if (eq < 0)
				continue;
			String key = Trim(ln.Left(eq)).MakeLower();
			int kind = key == "walls" ? 0 : key == "flats" ? 1 : key == "any" ? 2 : -1;
			if (kind < 0)
				continue;
			Array<String> parts;
			ln.Mid(eq + 1).Split(parts, ",");
			for (int k = 0; k < parts.Size(); k++)
			{
				String v = parts[k];
				v.Replace("\"", "");
				v = Trim(v);
				if (v.Length() == 0)
					continue;
				let r = new('RSQBL_SurfRule');
				r.pat = v;
				r.surface = cur;
				r.kind = kind;
				rules.Push(r);
			}
		}
	}

	Name Of(TextureID tex, bool flat)
	{
		if (!tex.IsValid())
			return 'concrete';
		String tn = TexMan.GetName(tex);
		if (tn.Length() == 0)
			return 'concrete';
		String key = (flat ? "f:" : "w:") .. tn;
		if (cache.CheckKey(key))
			return Name(cache.Get(key));
		String found = "concrete";
		for (int i = rules.Size() - 1; i >= 0; i--)
		{
			let r = rules[i];
			if ((r.kind == 0 && flat) || (r.kind == 1 && !flat))
				continue;
			if (Glob(r.pat, tn))
			{
				found = r.surface.MakeLower() == "none" ? "concrete" : r.surface;
				break;
			}
		}
		cache.Insert(key, found);
		return Name(found);
	}
}
