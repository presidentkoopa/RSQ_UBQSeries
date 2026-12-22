// RSQ Ballistics: what other mods may ask, by name, with nothing linked:
//   let it = ServiceIterator.Find("RSQBL_Service"); Service s; while (s = it.Next()) if (s.GetClassName() == 'RSQBL_Service') break;
//   s.GetInt("loaded")          1
//   s.GetInt("owns.impacts")    1 when this mod makes the wall impact (chips, dust by material, the material's sound): a
//                               weapon set's own impact pack then stands down (owner 2026-12-19: the set gives way).
//                               1 since 2026-12-19 04:33 (owner: "that is MY repo, those are MY weapon sets"): the chunks,
//                               grit, dust and the material's sound are made here, from his RS_Ballistics library, for
//                               every gun of every set. 0 with Wall Impacts set to Weapon Set (rsqbl_impacts 0).
//   s.GetIntUI("marks.near")    1: the empty cubes round every mark say that one is near (marks.zs PaintNear)
//   s.GetInt("marks")           how many marks are kept on this map
class RSQBL_Service : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg)
	{
		if (request ~== "loaded") return 1;
		if (request ~== "owns.impacts") return (rsqbl_on && rsqbl_impacts) ? 1 : 0;
		if (request ~== "marks")
		{
			let h = RSQBL_Handler(EventHandler.Find('RSQBL_Handler'));
			return h ? h.mkMade : 0;
		}
		return 0;
	}
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg)
	{
		if (request ~== "loaded" || request ~== "marks.near") return 1;
		return 0;
	}
}
