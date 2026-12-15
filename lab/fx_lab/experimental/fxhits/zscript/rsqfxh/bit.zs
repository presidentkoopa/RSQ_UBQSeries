// RSQ FX Lab: Hits -- ONE PIECE OF AN EFFECT: a pre-drawn sprite on a short-lived actor (no particles, no lights, no
// per-tic searching). It plays its frames, may fly (velocity, gravity, one bounce on the ground it was spawned over),
// spin, grow, shrink at the end, and fades only in its last few tics (lab/fx_lab/STYLE.md 5). Every piece is counted by
// the handler (RSQFXH_Handler.Track): past the cap (rsqhx_cap) the oldest goes.
//
// ITS CLOCK IS THE WORLD'S (RSQ SlowMo's, as RSQ Melee's RSQML_Clock reads it): the handler reads RSQSM_Service "scale"
// once a tic (clockW, 1.0 without SlowMo) and each piece steps when a whole tic of world time has passed.

class RSQFXH_Bit : Actor
{
	RSQFXH_Handler h;
	int nf;            // frames in its sprite
	double tpf;        // world tics a frame
	bool cycle, rev;   // loops its frames / plays them backwards
	int age, life;     // steps lived / steps it lives
	int delay;         // steps hidden before it starts
	int fadeT;         // its last steps fade (alpha)
	int shrinkT;       // its last steps sink (scale.y, a flame dying down)
	int mode;          // 0 plain, 1 beam (rises, pulses), 2 mote (drifts), 3 vortex (shrinks away), 4 rainbow (hue walks)
	int bounces;
	Vector3 v;
	double grav, spin, grow, a0, fz, clk, hue0, phase;
	Vector2 s0;
	bool rested;

	Default
	{
		Radius 1; Height 1;
		RenderStyle "Add";
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTONAUTOMAP +DONTSPLASH +NOTELEPORT +ROLLSPRITE +ROLLCENTER
	}
	States { Spawn: HXSW A -1; Stop; }

	override void Tick()
	{
		if (isFrozen()) return;
		clk += h ? h.clockW : 1.0;
		while (clk >= 1.0)
		{
			clk -= 1.0;
			if (!Step()) { Destroy(); return; }
		}
	}

	bool Step()
	{
		if (delay > 0)
		{
			delay--;
			if (delay == 0) bInvisible = false;
			return true;
		}
		age++;
		if (age >= life) return false;
		if (!rested)
		{
			int k = int(age / tpf);
			if (cycle) k %= nf; else k = min(k, nf - 1);
			frame = rev ? nf - 1 - k : k;
		}
		if (mode == 2) { v.x += sin(age * 9.0 + phase) * 0.06; v.y += cos(age * 7.0 + phase) * 0.06; }
		if (grav != 0 || v.x != 0 || v.y != 0 || v.z != 0)
		{
			v.z -= grav;
			Vector3 np = pos + v;
			if (grav > 0 && np.z < fz)
			{
				np.z = fz;
				if (bounces > 0) { bounces--; v = (v.x * 0.55, v.y * 0.55, -v.z * 0.35); spin *= 0.5; }
				else { v = (0, 0, 0); grav = 0; spin = 0; rested = true; }
			}
			SetOrigin(np, true);
		}
		if (spin != 0) roll += spin;
		if (grow != 1.0) scale *= grow;
		int left = life - age;
		if (mode == 1)
		{
			// the beam: rises in 8 steps, its width breathes, and it narrows to nothing over its last 12
			double up = min(1.0, age / 8.0);
			up = 1 - (1 - up) * (1 - up);
			double wide = 1.0 + 0.12 * sin(age * 40.0);
			if (left < 12) wide *= left / 12.0;
			scale = (s0.x * wide, s0.y * up);
		}
		else if (mode == 3)
		{
			double f = double(left) / life;
			scale = s0 * (0.25 + 0.75 * f);
		}
		else if (mode == 4) Rainbow();
		if (shrinkT > 0 && left < shrinkT) scale.y = s0.y * (0.35 + 0.65 * left / double(shrinkT));
		if (fadeT > 0 && left < fadeT) alpha = a0 * left / double(fadeT);
		return true;
	}

	// Melee's RSQML_PixelWave hue walk: full saturation, 20 degrees a step
	void Rainbow()
	{
		double hh = (hue0 + age * 20.0) % 360.0;
		double x = 1.0 - abs((hh / 60.0) % 2.0 - 1.0);
		double r = 0, g = 0, b = 0;
		if (hh < 60) { r = 1; g = x; } else if (hh < 120) { r = x; g = 1; } else if (hh < 180) { g = 1; b = x; }
		else if (hh < 240) { g = x; b = 1; } else if (hh < 300) { r = x; b = 1; } else { r = 1; b = x; }
		SetShade(Color(255, int(r * 255), int(g * 255), int(b * 255)));
	}
}

// THE BOSS FINALE'S CONDUCTOR: one invisible actor that lays the finale down over a second and a half of world time
// (finale.zs). Not a piece: not counted, nothing drawn. It first waits for RSQ Miniboss to say the fight is over
// (FightOver), at most FIN_WAIT tics (its WorldThingDied may run before or after this pack's); still on by then (a body
// the fight goes on past, CYBERTRON's first): gone, nothing drawn.
class RSQFXH_Finale : Actor
{
	const FIN_WAIT = 3;
	RSQFXH_Handler h;
	int step;
	double clk;
	bool armed;
	int waited;
	double reach, hgt;

	Default
	{
		Radius 1; Height 1;
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTONAUTOMAP +DONTSPLASH +NOTELEPORT +INVISIBLE
	}
	States { Spawn: TNT1 A -1; Stop; }

	override void Tick()
	{
		if (isFrozen()) return;
		if (!armed)
		{
			if (!h) { Destroy(); return; }
			if (!h.FightOver())
			{
				if (++waited > FIN_WAIT) Destroy();
				return;
			}
			armed = true;
		}
		clk += h ? h.clockW : 1.0;
		while (clk >= 1.0)
		{
			clk -= 1.0;
			if (!h || step > 40) { Destroy(); return; }
			h.FinaleStep(self, step);
			step++;
		}
	}
}
