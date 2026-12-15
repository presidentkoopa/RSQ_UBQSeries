// RSQ BlastFX -- DOWN AND REVIVE (RSQ SlowMo's DOWN, joined by name; SlowMo owns the mode, this only looks).
//
// WHILE DOWN (DOWN Heartbeat, handler.zs RenderOverlay): the view drains toward Doom's pain red and beats like a heart,
//   lub-dub, once a second on SlowMo's DEATH IN clock ("down.left"), twice a second in the last 3 seconds. Colour only.
// GETTING UP ("down.up", sized by SlowMo's tier: top x1.5, middle x1.15, bottom x0.85): Revive Burst: Doom's soulsphere
//   (the megasphere at SlowMo's top tier) rises in front of you and burns out, a ring of Doom's item fog plays round you,
//   blue-white motes stream up round your body, and the view flashes soulsphere blue to white to Doom's bonus gold.
// FAILING ("down.fail"): down to black and red.
//
// JOINING: SlowMo tells every Service whose class name contains "RSQDownJoin": GetInt(event, stringArg, player, 0, actor),
// from its play code, the same on every machine.

class RSBX_RSQDownJoin : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = RSBX_Handler.Get();
		if (!h) return 0;
		if (request == "down.start") { h.DownStart(intArg); return 1; }
		if (request == "down.up") { h.DownUp(intArg, stringArg); return 1; }
		if (request == "down.fail") { h.DownFail(intArg); return 1; }
		return 0;
	}
}

class RSBX_ReviveBurst : Thinker
{
	int pn, age;
	double k;
	bool mega;
	Vector3 c, ahead;
	RSBX_Frames sphere, ifog;

	static void Go(int pn, double k)
	{
		if (pn < 0 || pn >= MAXPLAYERS || !playeringame[pn]) return;
		let pmo = players[pn].mo;
		if (!pmo) return;
		let r = new("RSBX_ReviveBurst");
		r.pn = pn;
		r.k = k;
		r.mega = k >= 1.4;
		r.c = (pmo.pos.xy, pmo.floorz);
		Vector2 a2 = pmo.Vec2Angle(96, pmo.angle);
		let sec = Level.PointInSector(a2);
		r.ahead = (a2, sec ? sec.floorplane.ZatPoint(a2) : pmo.floorz);
		r.sphere = r.mega ? RSBX_Frames.FromNames("MEGA", "ABCD") : RSBX_Frames.FromNames("SOUL", "ABCDCB");
		if (!r.sphere) r.sphere = RSBX_Frames.FromNames("SOUL", "ABCD");
		r.ifog = RSBX_Frames.FromNames("IFOG", "ABCDE");
	}

	override void Tick()
	{
		// the sphere: rises from the floor ahead of you, from knee to above eye height, and burns out
		if (age == 0 && sphere) RSBX_SphereRise.Make(sphere, ahead + (0, 0, 16), 1.3 * k);
		// a ring of item fog round you, playing at Doom's own pace
		if (age == 2 && ifog)
		{
			int n = mega ? 16 : 12;
			for (int i = 0; i < n; i++)
			{
				double a = i * (360.0 / n);
				Vector3 p = c + (cos(a) * 80 * k, sin(a) * 80 * k, 4);
				RSBX_FireCopy.Make(ifog, p, (cos(a) * 1.2, sin(a) * 1.2, 0.8), 0.9 * k, i % 4, 4, 0.9);
			}
		}
		// motes streaming up round your body (soulsphere blue and white; megasphere adds green)
		if (age < 30 && (age & 1) == 0)
		{
			for (int i = 0; i < 6; i++)
			{
				double a = frandom[RSBXUp](0, 360), rr = frandom[RSBXUp](20, 48) * k;
				int col = random[RSBXUp](0, 2) == 0 ? 0xFFFFFF : (mega && random[RSBXUp](0, 1) ? 0x60FF60 : 0x6080FF);
				RSBX_FireFX.Part(c + (cos(a) * rr, sin(a) * rr, frandom[RSBXUp](0, 16)), col,
					(0, 0, frandom[RSBXUp](1.5, 3.5)), (0, 0, 0.02), frandom[RSBXUp](2, 4), random[RSBXUp](20, 34));
			}
		}
		if (++age > 40) Destroy();
	}
}

// The revive's sphere: plays its frames (the pickup's own animation), rises 48 units and burns out over 40 tics.
class RSBX_SphereRise : VisualThinker
{
	RSBX_Frames fr;
	int age;
	double k;

	static RSBX_SphereRise Make(RSBX_Frames fr, Vector3 pos, double k)
	{
		let s = RSBX_SphereRise(VisualThinker.Spawn("RSBX_SphereRise", fr.tex[0], pos, (0, 0, 1.2), 1.0, SPF_FULLBRIGHT, 0.0,
			(fr.scale.x * k, fr.scale.y * k), (0, 0), STYLE_Add));
		if (!s) return null;
		s.fr = fr;
		s.k = k;
		return s;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		age++;
		Texture = fr.tex[(age / 4) % fr.Count()];
		Vel *= 0.96;
		Alpha = age < 24 ? 1.0 : max(0.0, 1.0 - (age - 24) / 16.0);
		if (age >= 40 || RSBX_Handler.NearEye(Pos, 40.0)) Destroy();
	}
}
