// RSQ GITD Neon -- BEACONS. The places Glow In The Dark cannot light, because they have no wall: exits you walk over,
// teleport destinations, and secret rooms you have not found yet. Each gets a slowly turning neon ring flat on the
// floor and a light column standing on it.
//   ring:   an actor, +FLATSPRITE, AddShaded in the beacon's colour (the ring texture's light is its alpha)
//   column: a VisualThinker (no actor cost), Add, tinted by scolor (hw_sprites.cpp:1508), standing on its foot (the
//           texture's grAb offsets)
// Colours are the BDXMVE tier ladder's: exits Green (50FF50), teleport destinations Cyan (50F0FF), secrets Yellow (FFDC40).
// At most MAXB in a map; exit lines next to each other share one beacon. A secret's beacon goes when it is found.

class RSQNE_Beacons play
{
	const MAXB = 24;
	const MERGE = 96;

	static void SpawnAll()
	{
		Array<double> xs, ys;
		int made = 0;
		// exits you walk over (Exit_Normal 243, Exit_Secret 244, Teleport_NewMap 74, Teleport_EndGame 75), not switches
		for (int i = 0; i < Level.Lines.Size() && made < MAXB; i++)
		{
			let ln = Level.Lines[i];
			int sp = ln.special;
			if (sp != 243 && sp != 244 && sp != 74 && sp != 75) continue;
			if (!(ln.activation & (SPAC_Cross | SPAC_AnyCross))) continue;
			if (ln.activation & (SPAC_Use | SPAC_UseThrough | SPAC_Impact | SPAC_Push)) continue;
			Vector2 at = ln.v1.p + ln.delta * 0.5;
			if (Near(xs, ys, at)) continue;
			let s = ln.frontsector;
			if (!s) continue;
			if (Make(at, s, 0x50FF50, 0, null)) { made++; xs.Push(at.x); ys.Push(at.y); }
		}
		// teleport destinations
		let it = ThinkerIterator.Create("TeleportDest");
		Actor d;
		while (made < MAXB && (d = Actor(it.Next())))
		{
			if (Near(xs, ys, d.pos.xy)) continue;
			if (Make(d.pos.xy, d.CurSector, 0x50F0FF, 1, null)) { made++; xs.Push(d.pos.x); ys.Push(d.pos.y); }
		}
		// secret rooms not found yet
		for (int i = 0; i < Level.Sectors.Size() && made < MAXB; i++)
		{
			let s = Level.Sectors[i];
			if (!s.isSecret()) continue;
			Vector2 at = s.centerspot;
			if (Make(at, s, 0xFFDC40, 2, s)) made++;
		}
	}

	static bool Near(Array<double> xs, Array<double> ys, Vector2 at)
	{
		for (int i = 0; i < xs.Size(); i++) if ((at - (xs[i], ys[i])).Length() < MERGE) return true;
		return false;
	}

	static bool Make(Vector2 at, Sector s, int col, int kind, Sector secret)
	{
		if (!s) return false;
		double z = s.floorplane.ZatPoint(at);
		let r = RSQNE_Ring(Actor.Spawn("RSQNE_Ring", (at.x, at.y, z + 0.5)));
		if (!r) return false;
		r.kind = kind;
		r.secret = secret;
		r.phase = (at.x + at.y) * 0.37;
		r.SetShade(col);
		TextureID tex = TexMan.CheckForTexture("RSNEBEAM", TexMan.Type_Any);
		if (tex.IsValid())
		{
			let b = RSQNE_Beam(VisualThinker.Spawn("RSQNE_Beam", tex, (at.x, at.y, z), (0, 0, 0), 0.35, SPF_FULLBRIGHT,
				0, (1.6, 1.2), (0, 0), STYLE_Add));
			if (b)
			{
				b.scolor = col;
				b.phase = r.phase;
				r.beam = b;
			}
		}
		return true;
	}

	// the Beacons switch, live: off removes every beacon, on makes them again (when there are none)
	static void Toggle(bool on)
	{
		let it = ThinkerIterator.Create("RSQNE_Ring");
		Array<Actor> rings;
		Actor a;
		while (a = Actor(it.Next())) rings.Push(a);
		if (!on) { for (int i = 0; i < rings.Size(); i++) rings[i].Destroy(); return; }
		if (rings.Size() == 0) SpawnAll();
	}
}

class RSQNE_Ring : Actor
{
	int kind;            // 0 exit, 1 teleport destination, 2 secret
	Sector secret;       // the secret room this beacon marks (kind 2)
	double phase;
	RSQNE_Beam beam;

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+FLATSPRITE
		+BRIGHT
		+INTERPOLATEANGLES
		RenderStyle "AddShaded";
		Alpha 0.8;
		Scale 0.5;
		Radius 4;
		Height 2;
	}

	States
	{
	Spawn:
		RSNR A -1;
		Stop;
	}

	override void Tick()
	{
		if (isFrozen()) return;
		angle += 1.5;
		Alpha = 0.55 + 0.3 * sin(Level.maptime * 7.0 + phase);
		if (kind == 2 && (Level.maptime & 7) == 0 && secret && !secret.isSecret()) Destroy();
	}

	override void OnDestroy()
	{
		if (beam) beam.Destroy();
		Super.OnDestroy();
	}
}

class RSQNE_Beam : VisualThinker
{
	double phase;

	override void Tick()
	{
		Super.Tick();
		Alpha = 0.3 + 0.12 * sin(Level.maptime * 5.0 + phase);
	}
}
