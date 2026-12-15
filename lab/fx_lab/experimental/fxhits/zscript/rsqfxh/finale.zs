// RSQ FX Lab: Hits -- 2. THE BOSS FINALE: RSQ Miniboss's boss dies (handler.zs IsBoss: the RSQMB_Ward on it and
// RSQMB_Service "wasboss"), and RSQ Miniboss says the fight is over: RSQMB_Service "bossfight" with no monster reads 0
// ("1 while a Bossfight is arriving or its miniboss lives"). A body that dies while the fight goes on (CYBERTRON's first
// body: Miniboss holds the fight open for its Romero head, bigkit.zs EpiHold) gets nothing; the body that ends it does.
// A conductor (RSQFXH_Finale, bit.zs) waits up to FIN_WAIT tics for that answer, then lays it down over the world's clock:
//   0   the big rainbow pixel wave (Melee's RSQML_PixelWave look), big ground cracks
//   3   a ring of PSX fire round it
//   4   rocks thrown up
//   8   a second, smaller wave and a dust ring
// No view shake (the comfort rule: rumble only) and no light pillar (on the spot where Miniboss puts its kiosk and Score
// its life crate it read as a loot beam).

extend class RSQFXH_Handler
{
	void Finale(Actor mo, int t)
	{
		let f = RSQFXH_Finale(Actor.Spawn("RSQFXH_Finale", (mo.pos.x, mo.pos.y, mo.floorz), NO_REPLACE));
		if (!f) return;
		f.h = self;
		f.reach = 300;
		f.hgt = TallOf(mo);
	}

	// RSQ Miniboss: the fight is over (no Bossfight arriving, and its miniboss no longer lives: won). Without the service
	// there is no boss at all (IsBoss), so nothing waits on this.
	bool FightOver()
	{
		Look();
		return !miniboss || miniboss.GetInt("bossfight", "", 0, 0, null) == 0;
	}

	void FinaleStep(RSQFXH_Finale f, int step)
	{
		Vector3 ground = f.pos;
		double fz = f.floorz;
		switch (step)
		{
		case 0:
			Wave(ground, f.reach, 0, true);
			Crack(ground, 1.5, 140);
			Crack(ground + (Rnd(-24, 24), Rnd(-24, 24), 0), 1.1, 120);
			break;
		case 3:
		{
			FireRing(ground, 'HXO4', 100, 1.8);
			for (int i = 0; i < 10; i++)
			{
				double a = i * 36, r = 76;
				Tongue(ground + (cos(a) * r, sin(a) * r, 0), (i % 2) == 1 ? 'HXO3' : 'HXO2', random[RSQFXH](90, 104), Rnd(0.9, 1.15), i);
			}
			break;
		}
		case 4:
			Debris(ground + (0, 0, 10), fz, 10, false, 7, 1.2, 0, 0);
			break;
		case 8:
		{
			Wave(ground, f.reach * 0.6, 0, true, 0.8);
			let r = Piece(ground + (0, 0, 1), 'HXE3', RSQFXH_Art.N_HXE3, 2, 3.0, STYLE_Normal);
			if (r) { r.bFlatSprite = true; r.angle = Rnd(0, 360); }
			break;
		}
		}
	}
}
