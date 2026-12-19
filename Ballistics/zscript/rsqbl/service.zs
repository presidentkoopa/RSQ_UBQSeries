// RSQ Ballistics: what other mods may ask, by name, with nothing linked:
//   let it = ServiceIterator.Find("RSQBL_Service"); Service s; while (s = it.Next()) if (s.GetClassName() == 'RSQBL_Service') break;
//   s.GetInt("loaded")          1
//   s.GetInt("owns.impacts")    1 when this mod makes the wall impact (chips, dust by material, the material's sound): a
//                               weapon set's own impact pack then stands down (owner 2026-12-19: the set gives way).
//                               0 today: the pack has not moved here yet, so the sets keep theirs.
//   s.GetInt("marks")           how many marks are kept on this map
class RSQBL_Service : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg)
	{
		if (request ~== "loaded") return 1;
		if (request ~== "owns.impacts") return 0;
		if (request ~== "marks")
		{
			let h = RSQBL_Handler(EventHandler.Find('RSQBL_Handler'));
			return h ? h.mkMade : 0;
		}
		return 0;
	}
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg)
	{
		if (request ~== "loaded") return 1;
		return 0;
	}
}
