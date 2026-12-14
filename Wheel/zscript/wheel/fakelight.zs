// RSQWR_FakeLights -- FAKE LIGHTS (RSQ Glow In The Dark's "Fake Lights (faster)", rsqgd_fake_lights, default Off; owner
// 2026-12-14: dynamic lights are a big performance hit). ONE MASTER, tools/core/fakelight_template.zs, stamped into every
// mod that makes a light, under that mod's prefix, by tools/core/stamp.py (never hand-edit a copy; its two sprites,
// sprites/qfkl/QFKLA0 and QFKLB0, are stamped beside it from tools/core/fakelight/). No dependency either way: the switch
// is asked of RSQ Glow In The Dark by name (its service RSQGD_Service, "lights.fake" -> 1 or 0), found once and kept, the
// answer kept for the tic. Without RSQ Glow In The Dark the answer is Off.
//
// USE, at each light the mod makes:
//   RSQWR_FakeLights.Attach(a, id, type, colour, r1, r2, flags, ofs, param)   in place of a.A_AttachLight(id, ...)
//   RSQWR_FakeLights.Remove(a, id)                                            in place of a.A_RemoveLight(id)
//   RSQWR_FakeLights.On()                                                     the switch (to skip a light actor of its own)
//   RSQWR_FakeLights.Put(at, colour, radius, halo)                            a fake standing on its own (a light actor's place)
// OFF: Attach is exactly a.A_AttachLight(...) and Remove exactly a.A_RemoveLight(id): nothing else runs.
// ON: no light is made. The light's place gets a fake instead: an additive full-bright halo (QFKL A, a hard-stepped pixel
// disc drawn AddShaded in the light's colour) sized to the light's radius, as bright as the light's colour is, and under a
// light near the floor a flat glow circle on the floor (QFKL B), stronger the nearer the floor. Pulse, Flicker and
// RandomFlicker lights flicker it by alpha; a light the mod re-attaches as it changes moves the fake with it. It follows its
// actor (the light's offset turned with it, as the engine places an attached light) and goes with it. A halo within an
// arm's length of the view fades out (a held light: the floor glow stays). Switched Off again, every fake removes itself on
// its next tic and the mod's next Attach makes the real light.

// THE ANSWER, kept: a service because services are the only script objects the engine keeps for a whole session in every
// scope (the same reason as the series' Lookup store); its class name holds no name another mod asks for.
class RSQWR_FakeLightAsk : Service
{
	private Service gd;
	private bool looked;
	private int askTic;
	private bool answer;

	play bool Ask()
	{
		int now = level.maptime + 1;
		if (askTic == now) return answer;
		askTic = now;
		if (!looked)
		{
			looked = true;
			let it = ServiceIterator.Find("RSQGD_Service");
			Service s;
			while (s = it.Next()) if (s.GetClassName() == 'RSQGD_Service') { gd = s; break; }
		}
		answer = gd && gd.GetInt("lights.fake") == 1;
		return answer;
	}
}

class RSQWR_FakeLights play
{
	const STAT = Thinker.STAT_USER + 17;   // the fakes' own thinker list: finding one walks only them

	static bool On()
	{
		let a = RSQWR_FakeLightAsk(Service.Find("RSQWR_FakeLightAsk"));
		return a && a.Ask();
	}

	static bool Attach(Actor a, Name id, int type, Color c, int r1, int r2 = 0, int flags = 0, Vector3 ofs = (0, 0, 0), double param = 0)
	{
		if (!a) return false;
		if (!On()) return a.A_AttachLight(id, type, c, r1, r2, flags, ofs, param);
		a.A_RemoveLight(id);   // a real one from before the switch
		let f = Find(a, id);
		if (!f)
		{
			f = RSQWR_FakeLight(Actor.Spawn("RSQWR_FakeLight", a.pos, NO_REPLACE));
			if (!f) return false;
			f.ChangeStatNum(STAT);
			f.host = a;
			f.id = id;
		}
		f.Set(type, c, r1, r2, ofs, param);
		return true;
	}

	static void Remove(Actor a, Name id)
	{
		if (!a) return;
		a.A_RemoveLight(id);
		if (!On()) return;     // Off: no fake is left (each removes itself)
		let f = Find(a, id);
		if (f) f.Destroy();
	}

	static RSQWR_FakeLight Find(Actor a, Name id)
	{
		let it = ThinkerIterator.Create("RSQWR_FakeLight", STAT);
		RSQWR_FakeLight f;
		while (f = RSQWR_FakeLight(it.Next())) if (f.host == a && f.id == id) return f;
		return null;
	}

	// a fake with no actor under it (a light actor's place); its maker removes it, as it would the light
	static RSQWR_FakeLight Put(Vector3 at, Color c, int radius, bool halo = true)
	{
		let f = RSQWR_FakeLight(Actor.Spawn("RSQWR_FakeLight", at, NO_REPLACE));
		if (!f) return null;
		f.ChangeStatNum(STAT);
		f.free = true;
		f.noHalo = !halo;
		f.Set(DynamicLight.PointLight, c, radius, 0, (0, 0, 0), 0);
		return f;
	}
}

class RSQWR_FakeLight : Actor
{
	const HALO = 0.5;          // the halo's width against the light's radius
	const HALO_MAX = 128.0;
	const FLOOR = 0.75;        // the floor glow's width against the light's radius
	const FLOOR_MAX = 320.0;
	const REACH = 0.5;         // the floor glow shows while the light is within this x its radius over the floor
	const NEAR = 16.0;         // a halo this near the view is gone, fading in over the next FADE units
	const FADE = 40.0;

	Actor host;
	Name id;
	bool free, noHalo;
	int kind, clock, nextFlick;
	Color col;
	double rad1, rad2, prm, cur;
	Vector3 ofs;
	RSQWR_FakeLightFloor glow;

	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOTELEPORT +FORCEXYBILLBOARD
		RenderStyle "AddShaded";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		QFKL A -1 Bright;
		Stop;
	}

	void Set(int type, Color c, double r1, double r2, Vector3 o, double param)
	{
		if (type != kind || r1 != rad1 || r2 != rad2 || param != prm) { cur = r1; nextFlick = 0; }
		kind = type; col = c; rad1 = r1; rad2 = r2; ofs = o; prm = param;
		Follow();
		Draw();
	}

	override void Tick()
	{
		if ((!free && !host) || !RSQWR_FakeLights.On()) { Destroy(); return; }
		clock++;
		Follow();
		Draw();
	}

	override void OnDestroy()
	{
		if (glow) glow.Destroy();
		Super.OnDestroy();
	}

	// where the engine puts an attached light: the actor's place, the offset turned with its yaw (a_dynlight.cpp)
	void Follow()
	{
		if (!host) return;
		double c = cos(host.angle), s = sin(host.angle);
		Prev = pos;
		SetOrigin(host.pos + (ofs.x * c + ofs.y * s, ofs.x * s - ofs.y * c, ofs.z), true);
	}

	void Draw()
	{
		// the radius now, as the engine's light kinds would have it; a flicker is carried by alpha at the full size
		double r = rad1, k = 1.0, big = max(rad1, rad2);
		if (kind == DynamicLight.PulseLight)
		{
			double per = max(1.0, prm * TICRATE);
			r = rad1 + (rad2 - rad1) * (0.5 - 0.5 * cos(360.0 * (clock % int(per)) / per));
		}
		else if (kind == DynamicLight.FlickerLight) r = frandom[RSQWR_FL](0, 1) < prm ? rad2 : rad1;
		else if (kind == DynamicLight.RandomFlickerLight)
		{
			if (clock >= nextFlick) { cur = frandom[RSQWR_FL](min(rad1, rad2), big); nextFlick = clock + max(1, int(prm * TICRATE)); }
			r = cur;
		}
		if (kind != DynamicLight.PointLight && big > 0) { k = r / big; r = big; }
		double m = max(col.r, max(col.g, col.b));
		if (m <= 0 || r < 1)
		{
			bInvisible = true;
			if (glow) glow.bInvisible = true;
			return;
		}
		double b = m / 255.0;
		Color shade = Color(255, int(col.r * 255 / m), int(col.g * 255 / m), int(col.b * 255 / m));

		// the halo
		double near = 1.0;
		let cam = players[consoleplayer].camera;
		if (cam)
		{
			double ez = cam.player ? cam.player.viewz : cam.pos.z + cam.height * 0.8;
			near = clamp(((pos - (cam.pos.xy, ez)).Length() - NEAR) / FADE, 0.0, 1.0);
		}
		double d = clamp(r * HALO, 4.0, HALO_MAX);
		Scale = (d / 32.0, d / 32.0);
		SetShade(shade);
		alpha = noHalo ? 0.0 : clamp(0.5 * b * k, 0.0, 0.6) * near;
		bInvisible = alpha < 0.01;

		// the floor glow
		double fz;
		Sector fs;
		F3DFloor ff;
		[fz, fs, ff] = CurSector.NextLowestFloorAt(pos.x, pos.y, pos.z + 1);
		double h = pos.z - fz, reach = max(r * REACH, 24.0);
		if (r >= 8 && h > -1 && h < reach)
		{
			Vector3 at = (pos.xy, fz + 0.5);
			if (!glow)
			{
				glow = RSQWR_FakeLightFloor(Actor.Spawn("RSQWR_FakeLightFloor", at, NO_REPLACE));
				if (!glow) return;
			}
			double u = 1.0 - max(h, 0.0) / reach;
			glow.Prev = glow.pos;
			glow.SetOrigin(at, true);
			double fd = clamp(r * FLOOR * (0.6 + 0.4 * u), 8.0, FLOOR_MAX);
			glow.Scale = (fd / 48.0, fd / 48.0);
			glow.SetShade(shade);
			glow.alpha = clamp(0.45 * b * k * u, 0.0, 0.5);
			glow.bInvisible = glow.alpha < 0.01;
		}
		else if (glow) glow.bInvisible = true;
	}
}

// the floor glow: placed by its fake each tic, nothing of its own
class RSQWR_FakeLightFloor : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOTELEPORT +FLATSPRITE
		RenderStyle "AddShaded";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		QFKL B -1 Bright;
		Stop;
	}
	override void Tick() {}
}
