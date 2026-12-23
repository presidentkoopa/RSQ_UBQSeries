// =====================================================================================================================
// THE FLIPBOOKS (2026-11-09): the approved ROCKET blast (floor and air) and the MEGA blast (MEGA2, the chain finale),
// exported frame by frame from their mockups by tools/flip_export.py (flip_data.zs). One billboard plays a sequence a
// frame a tic at the mockup's scale, full-bright, with one point light following the mockup's glow (Explosion Lights:
// Off none; Simple and Full the same light). Played by bdlaunch.zs (Brutal Doom's rockets) and explosions.zs (a chain's
// finale).
// =====================================================================================================================
class RSQGN_Flip : Actor
{
	int seq, n;
	double t;          // the world's tics played (RSQ SlowMo, upg.zs RSQGN_Clock: a frame every 1/w real tics)
	transient Array<SpriteID> spr;
	bool lit;
	int lastStep;
	// BLAST QUALITY, CHEAP (owner 2026-12-23; explosions.zs RSQGN_Fx.Cheap): this light counts toward the eight explosion
	// lights (RSQGN_BarrelBook.lights, RSQGN_Fx.LIGHT_CAP), from its first glow until the flipbook is gone; with eight
	// alight already it goes without. Fancy: it is not counted and always lights, as before.
	bool capAsked, capCounted, capNone;
	override void OnDestroy()
	{
		if (capCounted)
		{
			let bk = RSQGN_BarrelBook.Get();
			if (bk && bk.lights > 0) bk.lights--;
			capCounted = false;
		}
		Super.OnDestroy();
	}
	double baseS, baseZ;   // the scale and z it was played at: the ceiling fit's start, so it never compounds

	Default
	{
		+NOINTERACTION
		+NOGRAVITY
		+NOBLOCKMAP
		+NOTELEPORT
		+DONTSPLASH
		+CLIENTSIDEONLY
		+NOTONAUTOMAP
		+BRIGHT
		RenderStyle "Translucent";
		Alpha 1.0;
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}

	// `at`: the blast point; a floor sequence stands on the floor under it. k: an extra scale (1 the mockup's size)
	static RSQGN_Flip PlayAt(Vector3 at, int which, double k = 1.0)
	{
		if (which < 0 || which >= RSQGN_FlipData.COUNT) return null;
		let f = RSQGN_Flip(Actor.Spawn("RSQGN_Flip", at));
		if (!f) return null;
		if (RSQGN_FlipData.OnFloor(which)) f.SetZ(f.floorz);
		f.seq = which;
		f.n = RSQGN_FlipData.Frames(which);
		double s = RSQGN_FlipData.Scale(which) * k;
		f.Scale = (s, s);
		f.baseS = s; f.baseZ = f.pos.z;
		f.Show();
		return f;
	}

	void Names()
	{
		spr.Clear();
		int a = RSQGN_FlipData.NameFirst(seq), c = RSQGN_FlipData.NameCount(seq);
		for (int i = 0; i < c; i++) spr.Push(GetSpriteIndex(RSQGN_FlipData.NameAt(a + i)));
	}

	void Show()
	{
		if (t >= n) { if (lit) RSQGN_FakeLights.Remove(self, 'rsqgnflip'); Destroy(); return; }
		if (spr.Size() == 0) Names();
		int it = int(t);
		int ni = it / 26;
		if (ni < spr.Size()) { sprite = spr[ni]; frame = it % 26; }
		// UNDER THE CEILING, SCALED NOT SCRUNCHED (owner 2026-11-27: the mega "constantly clipping through ceilings but it's
		// wide as fuck so scrunching it down doesn't work. it needs scaled down"): until now the flipbook had no ceiling fit
		// at all. Each frame, the frame's drawn top is kept under the ceiling (explosions.zs RSQGN_CeilFit: moved down
		// first, then scaled to the room's height), and the whole frame scales -- width with height. Under a sky: as played.
		if (baseS > 0)
		{
			double fz, fs;
			[fz, fs] = RSQGN_CeilFit.Fit(self, (pos.x, pos.y, baseZ), baseS);
			if (fs != Scale.Y) Scale = (fs, fs);
			if (fz != pos.z) SetZ(fz);
		}
		// the glow, in steps of a tenth (flat bands, and the light is only re-attached when its step changes: "optimized")
		int step = int(RSQGN_FlipData.GlowAt(RSQGN_FlipData.GlowFirst(seq) + it) * 10 + 0.5);
		if (step > 0 && !capAsked)
		{
			capAsked = true;
			if (RSQGN_Fx.Cheap() && RSQGN_Fx.Lights() > 0)
			{
				let bk = RSQGN_BarrelBook.Get();
				if (bk && bk.lights < RSQGN_Fx.LIGHT_CAP) { bk.lights++; capCounted = true; }
				else if (bk) capNone = true;
			}
		}
		if (RSQGN_Fx.Lights() > 0 && step > 0 && !capNone)
		{
			if (step != lastStep)
			{
				double g = step / 10.0;
				int c = RSQGN_FlipData.GlowCol(seq);
				RSQGN_FakeLights.Attach(self, 'rsqgnflip', DynamicLight.PointLight, Color(255, int(((c >> 16) & 255) * g), int(((c >> 8) & 255) * g), int((c & 255) * g)),
					int(RSQGN_FlipData.GlowRad(seq) * Scale.X / RSQGN_FlipData.Scale(seq)), 0, DynamicLight.LF_NOSHADOWMAP, (0, 0, 24));
				lastStep = step;
			}
			lit = true;
		}
		else if (lit) { RSQGN_FakeLights.Remove(self, 'rsqgnflip'); lit = false; lastStep = 0; }
	}

	override void Tick()
	{
		t += RSQGN_Clock.W();
		Show();
	}
}
