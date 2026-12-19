// RSQ Ballistics: SHOOTING THE LIGHTS OUT (owner 2026-12-19 07:33; the pictures and the plan are his RS_Ballistics':
// _staged/SHOT_OUT_LIGHTS_DISCUSSION.md, "a share per fixture ... 'shoot the lights out', not 'shoot a lamp, room goes
// black'").
//
// A FIXTURE is a wall texture or a flat that has a shot-out picture (lamptab.zs: Doom 2's LITE*, TEKLITE*, TLITE6_*,
// GRNLITE1). A shot that lands on one, whoever fired it:
//   - the surface wears its shot-out picture from then on: that part of that side of the wall, or that sector's floor or
//     ceiling. A long strip of lights takes more than one hit (one for every 64 units of the wall, four at most); a
//     ceiling or floor light takes two;
//   - the room it faces loses its share of light. The first time a fixture in a room breaks, the room's fixtures are
//     counted and its budget is set: 65% of what it has above light level 96. Each break takes budget / fixtures, so
//     the last one leaves the room dim, never black, and a room with one lamp loses the lot at once.
// THIS IS THE GAME, not a look: the texture and the light level are the map's own state, changed the same on every
// machine (nothing here passes the cosmetic gate), and the engine saves both with the level. The pop, the glass and
// the sparks are the `light` material's ordinary burst (burst.zs, room.zs LampAt).
// Under the same switch as the stray shots: Shoot Out Lamps (rsqbl_lamps).

extend class RSQBL_Handler
{
	transient Map<int, int> lampHits;       // a surface -> hits taken so far (a load forgets a half-broken strip)
	Array<int> ltSec, ltShare;              // a room whose fixtures were counted, and what each break takes from it

	static TextureID DeadLamp(TextureID t)
	{
		TextureID none;
		if (!t.IsValid()) return none;
		String nm = TexMan.GetName(t);
		Name dn = DeadLampOf(nm.MakeUpper());
		if (dn == 'None') return none;
		return TexMan.CheckForTexture(dn, TexMan.Type_Any);
	}

	static int FixturesOf(Sector s)
	{
		int n = 0;
		if (DeadLamp(s.GetTexture(Sector.floor)).IsValid()) n++;
		if (DeadLamp(s.GetTexture(Sector.ceiling)).IsValid()) n++;
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			for (int k = 0; k < 2; k++)
			{
				Side sd = l.sidedef[k];
				if (!sd || sd.sector != s) continue;
				for (int p = 0; p < 3; p++) if (DeadLamp(sd.GetTexture(p)).IsValid()) n++;
			}
		}
		return n;
	}

	// the room loses this fixture's share of its light (counted BEFORE the fixture's picture is changed)
	void LampDim(Sector s)
	{
		if (!s) return;
		int k = ltSec.Find(s.Index());
		if (k == ltSec.Size())
		{
			int n = max(1, FixturesOf(s));
			ltSec.Push(s.Index());
			ltShare.Push(max(0, int((s.lightlevel - 96) * 0.65 / n + 0.5)));
		}
		if (ltShare[k] > 0) s.SetLightLevel(max(96, s.lightlevel - ltShare[k]));
		Say(String.Format("lamps: sector %d loses %d light, now %d", s.Index(), ltShare[k], s.lightlevel));
	}

	// a shot landed on this surface: true when a fixture went out
	bool Fixture(FLineTraceData tr)
	{
		if (!rsqbl_lamps) return false;
		TextureID dead = DeadLamp(tr.HitTexture);
		if (!dead.IsValid()) return false;
		if (tr.HitType == TRACE_HitWall && tr.HitLine)
		{
			Side sd = tr.HitLine.sidedef[tr.LineSide];
			if (!sd) return false;
			int part = tr.LinePart;
			if (sd.GetTexture(part) != tr.HitTexture) return false;
			int key = sd.Index() * 4 + part;
			int n = (lampHits.CheckKey(key) ? lampHits.Get(key) : 0) + 1;
			lampHits.Insert(key, n);
			if (n < clamp(int(tr.HitLine.delta.Length() / 64), 1, 4)) return false;
			LampDim(sd.sector);
			sd.SetTexture(part, dead);
			Say(String.Format("lamps: the fixture on line %d went out after %d hits", tr.HitLine.Index(), n));
			return true;
		}
		if ((tr.HitType == TRACE_HitFloor || tr.HitType == TRACE_HitCeiling) && tr.HitSector)
		{
			Sector s = tr.HitSector;
			int pl = tr.HitType == TRACE_HitFloor ? Sector.floor : Sector.ceiling;
			if (s.GetTexture(pl) != tr.HitTexture) return false;
			int key = -(s.Index() * 2 + pl) - 1;
			int n = (lampHits.CheckKey(key) ? lampHits.Get(key) : 0) + 1;
			lampHits.Insert(key, n);
			if (n < 2) return false;
			LampDim(s);
			s.SetTexture(pl, dead);
			Say(String.Format("lamps: the %s light of sector %d went out", pl == Sector.floor ? "floor" : "ceiling", s.Index()));
			return true;
		}
		return false;
	}
}
