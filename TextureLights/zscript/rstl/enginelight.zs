// RSQ Texture Lights: THE ENGINE'S LIGHT GRID (RS_Engine, 2026-12-28). RS_Engine holds standing light in a grid of its own
// that every wall, floor, sprite and model of any mod reads (its wadsrc/static/zscript/lightfield.zs). Where it answers, the
// lamps are handed to it, and the sheets give the shaders no lamp light of their own (FloorTerms, sheets.zs). On
// QuestZDoom 17.3 nobody answers, and all is as before: one pack for both.
// Everything else of the field (sky, rooms, neon, pools, moving lights, darkness) stays here.

extend class RSTL_Handler
{
	const ENG_A_TIC = 64;           // lamps looked at a tic, after the first go round
	transient bool engAsked;
	transient Service eng;
	transient Array<int> engSig;    // what the engine was last told of each lamp; 0: it has none
	transient int engAt;

	bool EngineLight()
	{
		if (!engAsked)
		{
			engAsked = true;
			let it = ServiceIterator.Find("LightFieldService");
			eng = it.Next();
			if (eng && !eng.GetInt("available")) eng = null;
		}
		return eng != null;
	}

	void EngineOff()
	{
		if (!eng) return;
		eng.GetInt("clear", "", 0, 0, null, 'RSTL');
		engSig.Clear();
	}

	// Called every tic once the lamps are found. A loaded game starts with none in the engine and none in engSig.
	void EngineLamps()
	{
		if (!EngineLight()) return;
		int n = rX.Size(), k = min(n, ENG_A_TIC);
		if (engSig.Size() < n) { engSig.Resize(n); k = n; }
		double bright = clamp(rstl_bright, 0.1, 2.0);
		for (; k > 0; k--)
		{
			int i = engAt = (engAt + 1) % n;
			int fl = rFlags[i];
			int sig = !rstl_pools || (fl & (F_DEAD | F_YIELD)) ? 0 : 1 + int(bright * 100) + 1000 * int(rStr[i] * 100) + 200000 * (rCol[i] % 9973);
			if (sig == engSig[i]) continue;
			engSig[i] = sig;
			if (!sig) { eng.GetInt("remove", "", 0, i, null, 'RSTL'); continue; }
			// the lamp's reach and strength as the sheets take them, for the floor under it
			Sector sec = level.sectors[rSec[i]];
			if (!LampTerms(i, sec.floorplane.ZatPoint((rX[i], rY[i])))) { lR = rReach[i] * 1.5; lI = 0.55 * rStr[i]; }
			double z = rZ[i] + (!(fl & F_FLAT) ? 0 : (fl & F_CEIL) ? -3 : 3);
			eng.GetInt("set", String.Format("%.2f %.2f %.2f %.1f %.3f", rX[i] + rNx[i] * 3, rY[i] + rNy[i] * 3, z, lR, lI * 1.25 * bright), rCol[i] & 0xFFFFFF, i, null, 'RSTL');
		}
	}
}
