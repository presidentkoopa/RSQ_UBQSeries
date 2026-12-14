// RSQ FX Lab: Guns -- the one effect actor and the world's clock.
//
// RSQFXG_Fx is a sprite played through its frames, moved, grown and cut off at the end. It does NOTHING in its own
// Tick: the handler advances every live one once per tic (RSQFXG_Handler.Step), on the world's clock, so a whole
// screen of them costs one loop and no state machine, and the cap (150 alive, the oldest dropped) is exact.
// RSQ SlowMo stretches only state-driven actors and runs any RSQ* class in real time, so an effect left in the
// world asks RSQSM_Service "scale" itself: RSQFXG_Clock, Melee's RSQML_Clock pattern.

class RSQFXG_Clock play
{
	static Service Find() { let it = ServiceIterator.Find("RSQSM_Service"); return it.Next(); }
	static double W(Service s)
	{
		int r = s ? s.GetInt("scale", "", 0, 0, null) : 1000;
		return (r > 0 && r < 1000) ? clamp(r / 1000.0, 0.05, 1.0) : 1.0;
	}
}

class RSQFXG_Fx : Actor
{
	double age, life, tpf, a0, grow;
	int nfr, f0, fade;
	Vector3 v;            // motion per tic at full speed (the class is +NOINTERACTION: vel is never read)

	Default
	{
		RenderStyle "Add";
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+DONTSPLASH
		+NOTELEPORT
		+BRIGHT
		+FORCEXYBILLBOARD
		+ROLLSPRITE
		+ROLLCENTER
	}

	override void Tick() {}   // moved by RSQFXG_Handler.Step, on the world's clock

	// w: the world's speed this tic (1 = full). false: it is gone.
	bool Advance(double w)
	{
		age += w;
		if (age >= life) { Destroy(); return false; }
		frame = f0 + min(nfr - 1, int(age / tpf));
		Prev = Pos;
		if (v != (0, 0, 0)) SetOrigin(level.Vec3Offset(pos, v * w), true);
		if (grow != 1.0) scale *= (w < 1.0) ? grow ** w : grow;
		double left = life - age;
		alpha = (fade > 0 && left < fade) ? a0 * left / fade : a0;   // STYLE rule 5: a cut over the last tics only
		return true;
	}

	States
	{
	Spawn:
		XGSY A -1;
		Stop;
	}
}

// Every sprite the pack draws, named once in a state so the engine knows them (the handler sets sprite and frame
// directly). Never spawned.
class RSQFXG_Sprites : Actor
{
	States
	{
	Spawn:
		XGSY ABCD 0; XGSO ABCD 0; XGSB ABCD 0; XGSG ABCD 0; XGSP ABCD 0; XGSW ABCD 0;
		XGTY AB 0; XGTO AB 0; XGTB AB 0; XGTG AB 0; XGTP AB 0; XGTW AB 0;
		XGEG ABCD 0; XGEB ABCD 0; XGEP ABCD 0; XGEO ABCD 0;
		XGPS ABCDEFG 0;
		XGLA ABCDEF 0;
		XGLB ABCDEFGH 0;
		XGK1 ABCDEFGH 0;
		XGK2 ABCDEFGH 0;
		XGRW ABCDEF 0;
		XGHZ ABCDEF 0;
		XGFA ABCDEF 0;
		XGFB ABCDEFGH 0;
		XGFS ABCDEFG 0;
		XGFH ABCD 0;
		Stop;
	}
}
