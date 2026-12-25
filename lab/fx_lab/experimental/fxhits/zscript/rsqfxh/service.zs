// RSQ FX Lab: Hits -- WHAT ANOTHER MOD MAY ASK FOR, by name (the series' way: nothing links). The owner, 2026-12-25, for RSQ Companion's level-ups.
//     let it = ServiceIterator.Find("RSQFXH_Service"); Service s = it.Next();
//   GetInt "loaded"      1
//   GetInt "levelup"     objectArg = who; intArg = a colour, 0xRRGGBB; doubleArg = 1 a small one, 2 or more a big one. 1 when it was drawn, 0 not
// Pieces this pack has already: its wave (fx.zs Wave) and the white tier's gold sparkle. No quake, and no pillar: that one read as a loot beam (finale.zs).
// Off with the master switch (rsqhx_on). Whoever asks has a switch of his own.
class RSQFXH_Service : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request == "loaded") return 1;
		if (request == "levelup")
		{
			let h = RSQFXH_Handler(EventHandler.Find("RSQFXH_Handler"));
			let mo = Actor(objectArg);
			if (!h || !mo || !rsqhx_on) return 0;
			h.LevelUp(mo, Color(255, (intArg >> 16) & 255, (intArg >> 8) & 255, intArg & 255), doubleArg >= 2.0);
			return 1;
		}
		return -1;
	}
}

extend class RSQFXH_Handler
{
	void LevelUp(Actor mo, Color c, bool big)
	{
		Vector3 ground = (mo.pos.x, mo.pos.y, mo.floorz), mid = mo.pos + (0, 0, mo.height * 0.5);
		Wave(ground, big ? 200 : 90, c, false);
		if (big) Wave(ground, 110, Color(255, 255, 210, 80), false, 0.9);          // (the gold of the white tier's own)
		for (int i = 0; i < (big ? 6 : 2); i++) Piece(mid + (Rnd(-14, 14), Rnd(-14, 14), Rnd(-14, 20)), 'HXY1', RSQFXH_Art.N_HXY1, 2, 1.5);
		Spray(mid, 'HXY2', RSQFXH_Art.N_HXY2, big ? 18 : 8, big ? 4.5 : 3.5, 1.2, 3, 0.08, 1.0);
	}
}
