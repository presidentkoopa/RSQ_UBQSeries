// RSQ FX Lab: Hits -- 2. THE BOSS FINALE: RSQ Miniboss's boss dies (handler.zs IsBoss: the RSQMB_Ward on it and
// RSQMB_Service "wasboss"). A conductor (RSQFXH_Finale, bit.zs) lays it down over the world's clock:
//   0   a brief quake (the hit-stop feel), the big rainbow pixel wave (Melee's RSQML_PixelWave look), big ground cracks
//   2   a loot-beam pillar in the boss's color (RSQ Miniboss "colour", else its tier's), a white-hot core inside it
//   3   a ring of PSX fire round it
//   4   rocks thrown up
//   8   a second, smaller wave and a dust ring

extend class RSQFXH_Handler
{
	void Finale(Actor mo, int t)
	{
		let f = RSQFXH_Finale(Actor.Spawn("RSQFXH_Finale", (mo.pos.x, mo.pos.y, mo.floorz), NO_REPLACE));
		if (!f) return;
		f.h = self;
		int c = miniboss ? miniboss.GetInt("colour", "", 0, 0, mo) : -1;
		f.col = c >= 0 ? Color(255, (c >> 16) & 255, (c >> 8) & 255, c & 255) : TierColor(t);
		f.reach = 300;
		f.hgt = TallOf(mo);
	}

	void FinaleStep(RSQFXH_Finale f, int step)
	{
		Vector3 ground = f.pos;
		double fz = f.floorz;
		switch (step)
		{
		case 0:
			f.A_QuakeEx(3, 3, 2, 12, 0, 1400, "", QF_SCALEDOWN);
			Wave(ground, f.reach, 0, true);
			Crack(ground, 1.5, 140);
			Crack(ground + (Rnd(-24, 24), Rnd(-24, 24), 0), 1.1, 120);
			break;
		case 2:
		{
			double top = min(f.ceilingz - fz, 640.0);
			for (int k = 0; k < 2; k++)
			{
				// k 0: the body, tinted; k 1: the core, white
				let b = Piece(ground, 'HXBM', RSQFXH_Art.N_HXBM, 1, 1.0, k == 0 ? STYLE_AddShaded : STYLE_Add, k == 0 ? 0.95 : 0.85);
				if (!b) continue;
				if (k == 0) b.SetShade(f.col);
				b.bForceYBillboard = true;
				b.mode = 1;
				b.cycle = true;
				b.life = 110;
				double w = k == 0 ? 2.6 : 0.8;
				b.s0 = (w, top / 48.0);
				b.scale = (b.s0.x, 0.01);
			}
			break;
		}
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
