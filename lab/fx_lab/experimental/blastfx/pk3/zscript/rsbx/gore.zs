// RSQ BlastFX -- GORE (Brutal Doom 22's gore stays exactly as it is; this adds to it).
//
// TIER GORE: blood and gibs that spawn at a tier monster (RSQ Monsters' "tier", asked by name) take the tier's colour as a
// ramp (TRNSLATE RSBX_T2..T13, the blood's dark-to-light kept, its hue the tier's) and, for 2 seconds, the tier's power as
// particles: Green acid fizz, Blue sparks, Purple plasma motes, Cyan ice glints, Brown medic motes, Yellow fire, FireBlu
// fire in both colours, Gray stone dust, Red a heavy spray, Abyss void wisps, Black smoke, White gold glints.
// TIER DEATH BURST: the same powers, thrown out all at once when the monster dies. Common (tier 1) gore is left alone.

class RSBX_Gore play
{

	static Name TierTrans(int t)
	{
		if (t < 2 || t > 13) return 'None';
		return Name(String.Format("RSBX_T%d", t));
	}

	static bool Has(String n, String part) { return n.IndexOf(part) >= 0; }

	// Brutal Doom 22 names its gore plainly (blood, gibs, guts, limbs, organs); pickups and armour never count.
	static bool IsGore(Actor a, String n)
	{
		if (a is "Inventory" || a.bIsMonster || a.player) return false;
		if (Has(n, "armor") || Has(n, "legend") || Has(n, "pickup") || Has(n, "ammo") || Has(n, "weapon")
			|| Has(n, "powerup") || Has(n, "health") || Has(n, "bonus") || Has(n, "key")) return false;
		return Has(n, "blood") || Has(n, "gib") || Has(n, "guts") || Has(n, "meat") || Has(n, "gore") || Has(n, "brain")
			|| Has(n, "eye") || Has(n, "arm") || Has(n, "leg") || Has(n, "head") || Has(n, "bone") || Has(n, "piece")
			|| Has(n, "chunk") || Has(n, "flesh") || Has(n, "organ") || Has(n, "skull") || Has(n, "intestin")
			|| Has(n, "liver") || Has(n, "heart") || Has(n, "jaw") || Has(n, "xdeath") || Has(n, "torso")
			|| Has(n, "splat") || Has(n, "drop");
	}

	static void Part(Vector3 p, int rgb, Vector3 vel, Vector3 acc, double size, int life, double alpha = 1.0,
		bool bright = true, int style = STYLE_Add)
	{
		RSBX_FireFX.Part(p, rgb, vel, acc, size, life, alpha, bright, style);
	}

	static double R(double a, double b) { return frandom[RSBXGore](a, b); }

	// One puff of a tier's power at p (age: tics since the gore appeared).
	static void Power(int t, Vector3 p, int age)
	{
		switch (t)
		{
		case 2:   // Green: acid fizz
			Part(p + (R(-3, 3), R(-3, 3), 1), random[RSBXGore](0, 3) ? 0x60FF40 : 0xD0FFB0, (R(-0.2, 0.2), R(-0.2, 0.2), R(0.4, 0.9)), (0, 0, 0), R(2, 4), 16, 0.9);
			break;
		case 3:   // Blue: sparks
			for (int i = 0; i < 2; i++)
				Part(p, random[RSBXGore](0, 1) ? 0x80B8FF : 0xFFFFFF, (R(-3, 3), R(-3, 3), R(1, 4)), (0, 0, -0.35), 2, 9);
			break;
		case 4:   // Purple: plasma motes
			Part(p + (R(-4, 4), R(-4, 4), R(0, 6)), 0xD070FF, (R(-0.4, 0.4), R(-0.4, 0.4), R(0.2, 0.6)), (0, 0, 0), R(2, 4), 20, 0.8);
			break;
		case 5:   // Cyan: ice glints and shards
			Part(p, random[RSBXGore](0, 2) ? 0xA0F4FF : 0xFFFFFF, (R(-1.5, 1.5), R(-1.5, 1.5), R(0.5, 2.5)), (0, 0, -0.25), R(1.5, 3), 14);
			break;
		case 6:   // Brown: medic motes rising
			Part(p + (R(-4, 4), R(-4, 4), 2), 0xFFC880, (0, 0, R(0.3, 0.7)), (0, 0, 0), 3, 24, 0.7);
			break;
		case 7:   // Yellow: burning
			Part(p + (R(-3, 3), R(-3, 3), 2), random[RSBXGore](0, 1) ? 0xFFB020 : 0xFF6010, (R(-0.3, 0.3), R(-0.3, 0.3), R(0.8, 1.6)), (0, 0, 0.05), R(3, 6), 12, 0.9);
			break;
		case 8:   // FireBlu: fire in both colours
			Part(p + (R(-3, 3), R(-3, 3), 2), (age & 2) ? 0xFF7A28 : 0x4080FF, (R(-0.3, 0.3), R(-0.3, 0.3), R(0.8, 1.6)), (0, 0, 0.05), R(3, 5), 12, 0.9);
			break;
		case 9:   // Gray: stone dust
			Part(p + (R(-6, 6), R(-6, 6), R(0, 6)), 0x9A9A9E, (R(-0.6, 0.6), R(-0.6, 0.6), R(-0.1, 0.3)), (0, 0, 0), R(5, 8), 26, 0.45, false, STYLE_Translucent);
			break;
		case 10:  // Red: heavy spray (the first half second)
			if (age < 18)
				for (int i = 0; i < 3; i++)
					Part(p, random[RSBXGore](0, 1) ? 0xB00000 : 0xFF2020, (R(-4, 4), R(-4, 4), R(1, 5)), (0, 0, -0.45), R(2, 4), 16, 1.0, false, STYLE_Translucent);
			break;
		case 11:  // Abyss: void wisps
			Part(p + (R(-5, 5), R(-5, 5), R(0, 4)), random[RSBXGore](0, 4) ? 0x2A0A4A : 0xA060FF, (0, 0, R(0.3, 0.8)), (0, 0, 0), R(4, 7), 22, 0.75, false, STYLE_Translucent);
			break;
		case 12:  // Black: smoke
			Part(p + (R(-4, 4), R(-4, 4), R(0, 4)), 0x1C1820, (R(-0.2, 0.2), R(-0.2, 0.2), R(0.4, 0.9)), (0, 0, 0), R(6, 10), 28, 0.6, false, STYLE_Translucent);
			break;
		case 13:  // White: gold glints
			Part(p + (R(-5, 5), R(-5, 5), R(0, 6)), random[RSBXGore](0, 1) ? 0xFFE9A0 : 0xFFFFFF, (0, 0, R(0.1, 0.4)), (0, 0, 0), R(1.5, 3), 14);
			break;
		}
	}

	// TIER DEATH BURST: a tier monster dies in a burst of its power, bigger the higher the tier (Common: nothing).
	static void Burst(int t, Vector3 p, double h)
	{
		static const int TIERRGB[] = {
			0xFFFFFF, 0xC8A070,
			0x50FF50, 0x5A8CFF, 0xC060FF, 0x50F0FF, 0xD09050, 0xFFDC40,
			0xFF7A28, 0xC8C8D2, 0xFF3C32, 0x7A50FF, 0x6A3C8C, 0xFFF0C8 };
		if (t < 2 || t > 13) return;
		int n = 6 + t;
		for (int i = 0; i < n; i++)
			Power(t, p + (R(-8, 8), R(-8, 8), R(-h * 0.35, h * 0.35)), i);
		int c = TIERRGB[t];
		for (int i = 0; i < 16 + t * 3; i++)
		{
			double ang = R(0, 360), up = R(-15, 70), sp = R(2, 6);
			Part(p, c, (cos(ang) * cos(up) * sp, sin(ang) * cos(up) * sp, sin(up) * sp), (0, 0, -0.2), R(3, 6), random[RSBXGore](16, 30));
		}
		// the flash: Doom's teleport fog in the tier's colour (its TRNSLATE ramp), a core and a few round it
		let fog = RSBX_Frames.FromNames("TFOG", "ABCDEF");
		if (!fog) return;
		Name tr = TierTrans(t);
		let core = RSBX_FireCopy.Make(fog, p, (0, 0, 0.6), 0.9 + t * 0.03, 0, 3, 0.9);
		if (core) core.SetTranslation(tr);
		for (int i = 0; i < 4; i++)
		{
			double ang = i * 90 + R(-20, 20);
			let f = RSBX_FireCopy.Make(fog, p + (cos(ang) * 14, sin(ang) * 14, R(-h * 0.25, h * 0.25)),
				(cos(ang) * 1.2, sin(ang) * 1.2, 0.5), 0.55, 1 + i, 3, 0.8);
			if (f) f.SetTranslation(tr);
		}
	}
}
