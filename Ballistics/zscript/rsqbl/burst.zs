// RSQ Ballistics: WHAT FLIES OFF A HIT, BY WHAT WAS HIT (owner 2026-12-19 06:51: "this is an arcade game": the owner's
// RS_Ballistics effect library, with no two bursts alike: every piece gets its own picture, size, turn, spin, tint and
// life).
//   stone, brick, marble, tile   chips in the wall's own color, tumbling
//   wood                         splinters, spinning fast
//   dirt                         clods
//   glass                        glinting shards, a white flare
//   a light                      the bulb pops: a flare, shards, embers that drift down, a sooty puff with an ember
//   metal                        streaks and pops of hot sparks, a flare; a pipe then vents steam for half a second
//   a machine or a screen        an arc (room.zs), embers, soot, and it keeps shorting: two more arcs over the next second
// COST: every piece is one textured particle (one draw an eye, the engine flies and removes it). No more than BURST_TIC
// x Effects Amount bursts a tic, so a shotgun's nine pellets are a few bursts, never nine; pieces live half a second.

// a pipe venting, or a machine that keeps shorting: one small actor for a second, then gone
class RSQBL_Aftermath : Actor
{
	int kind, age;          // 1 steam, 2 shorting
	Vector3 n;
	Default
	{
		+NOBLOCKMAP;
		+NOGRAVITY;
		+NOINTERACTION;
	}
	override void Tick()
	{
		age++;
		let h = RSQBL_Handler(EventHandler.Find('RSQBL_Handler'));
		if (!h || age > (kind == 1 ? 18 : 34)) { Destroy(); return; }
		if (kind == 1 && (age & 1)) h.Steam(pos, n, age);
		if (kind == 2 && (age == 11 || age == 19 || age == 33) && random[rsqblplay](0, 2)) h.ReArc(pos, n);
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

extend class RSQBL_Handler
{
	const BURST_TIC = 4;
	int burstTic, burstN, afterTic;
	transient Map<Name, TextureID> fxTex;

	TextureID Fx(String base, int frames)
	{
		Name n = String.Format("%s%c0", base, 65 + random[rsqblfx](0, frames - 1));
		if (fxTex.CheckKey(n)) return fxTex.Get(n);
		TextureID t = TexMan.CheckForTexture(n, TexMan.Type_Sprite);
		fxTex.Insert(n, t);
		return t;
	}

	// a color a little off the one given, so no two pieces match
	static Color Vary(Color c, double by)
	{
		double k = 1.0 + frandom[rsqblfx](-by, by);
		return Color(clamp(int(c.r * k), 0, 255), clamp(int(c.g * k), 0, 255), clamp(int(c.b * k), 0, 255));
	}

	// one piece: its own size, turn, spin and life
	void Piece(TextureID tex, Vector3 at, Vector3 v, double size, int life, Color col, int style, bool bright, double grav, double spin, double grow = 0)
	{
		if (!tex.IsValid()) return;
		FSpawnParticleParams p;
		p.texture = tex;
		p.color1 = col;
		p.style = style;
		p.flags = SPF_ROLL | (bright ? SPF_FULLBRIGHT : 0);
		p.lifetime = max(2, life);
		p.size = size * frandom[rsqblfx](0.7, 1.35);
		p.sizestep = grow;
		p.pos = at;
		p.vel = v;
		p.accel = (0, 0, -grav);
		p.startalpha = 1.0;
		p.fadestep = style == STYLE_Normal ? 0 : 1.0 / p.lifetime;
		p.startroll = frandom[rsqblfx](0, 360);
		p.rollvel = frandom[rsqblfx](-spin, spin);
		p.rollacc = 0;
		level.SpawnParticle(p); Count(1, p.lifetime);
	}

	Vector3 Fling(Vector3 n, double away, double side, double up)
	{
		return n * frandom[rsqblfx](away * 0.5, away) + (frandom[rsqblfx](-side, side), frandom[rsqblfx](-side, side), frandom[rsqblfx](-side * 0.3, up));
	}

	static Color Hot()
	{
		static const int cols[] = { 0xFFB040, 0xFFD070, 0xFFF0C0, 0xFF8A30, 0xE8F0FF };
		return cols[random[rsqblfx](0, 4)];
	}

	void Burst(Vector3 hp, Vector3 n, Name mat, int dmg)
	{
		if (!Seen(hp + n * 2)) return;
		if (burstTic != level.maptime) { burstTic = level.maptime; burstN = 0; }
		if (burstN >= int(BURST_TIC * Amt())) return;
		burstN++;
		Vector3 at = hp + n * 2;
		double big = dmg < 12 ? 0.8 : dmg < 40 ? 1.0 : 1.4;
		int more = dmg < 12 ? 0 : dmg < 40 ? 1 : 3;
		Color dc = DustColor(mat);
		switch (mat)
		{
		case 'wood':
			for (int i = 0; i < 3 + more; i++)
				Piece(Fx("RQSL", 4), at, Fling(n, 4.5, 2.0, 3.5), 5 * big, random[rsqblfx](12, 24), Vary(dc, 0.3), STYLE_Normal, false, 0.45, 40);
			break;
		case 'dirt':
			for (int i = 0; i < 3 + more; i++)
				Piece(Fx("RQCL", 4), at, Fling(n, 3.5, 1.6, 3.0), 5 * big, random[rsqblfx](12, 22), Vary(dc, 0.3), STYLE_Normal, false, 0.5, 18);
			break;
		case 'glass':
			for (int i = 0; i < 4 + more; i++)
				Piece(Fx("RQGS", 4), at, Fling(n, 4.0, 2.2, 3.0), 4.5 * big, random[rsqblfx](14, 28), Vary(0xD8ECFF, 0.15), STYLE_Add, true, 0.4, 30);
			Piece(Fx("RQKB", 1), at, n * 0.3, 9 * big, 3, 0xFFFFFF, STYLE_Add, true, 0, 0, 2.0);
			break;
		case 'light':
			Piece(Fx("RQKB", 1), at, n * 0.3, 22 * big, 4, Vary(0xFFF4D0, 0.1), STYLE_Add, true, 0, 0, 4.0);
			for (int i = 0; i < 5 + more; i++)
				Piece(Fx("RQGS", 4), at, Fling(n, 4.5, 2.5, 2.5), 4.5, random[rsqblfx](14, 28), Vary(0xFFF8E0, 0.15), STYLE_Add, true, 0.4, 30);
			for (int i = 0; i < 4 + more; i++)
				Piece(Fx("RQKE", 2), at, Fling(n, 2.0, 1.4, 1.5), 2.6, random[rsqblfx](26, 52), Hot(), STYLE_Add, true, 0.12, 6);
			Piece(Fx("RQSO", 5), at + n * 3, n * 0.4 + (0, 0, 0.5), 12, random[rsqblfx](24, 40), Vary(0x605850, 0.2), STYLE_Translucent, false, -0.01, 3, 0.4);
			break;
		case 'metal':
		case 'pipe':
			for (int i = 0; i < 2 + more; i++)
				Piece(Fx("RQKS", 1), at, Fling(n, 5.5, 2.5, 3.0), 9 * big, random[rsqblfx](4, 9), Hot(), STYLE_Add, true, 0.3, 0);
			for (int i = 0; i < 2 + more; i++)
				Piece(Fx("RQKP", 4), at, Fling(n, 4.0, 2.5, 3.5), 2.2, random[rsqblfx](10, 22), Hot(), STYLE_Add, true, 0.45, 25);
			Piece(Fx("RQKB", 1), at, n * 0.2, 7 * big, 2, Hot(), STYLE_Add, true, 0, 0, 2.0);
			break;
		case 'tech':
		case 'screen':
			for (int i = 0; i < 3 + more; i++)
				Piece(Fx("RQKE", 2), at, Fling(n, 2.5, 1.8, 2.0), 2.4, random[rsqblfx](20, 44), random[rsqblfx](0, 2) ? Hot() : Color(120, 200, 255), STYLE_Add, true, 0.15, 8);
			for (int i = 0; i < 2; i++)
				Piece(Fx("RQKP", 4), at, Fling(n, 4.0, 2.5, 3.0), 2.0, random[rsqblfx](8, 18), Hot(), STYLE_Add, true, 0.45, 25);
			Piece(Fx("RQSO", 5), at + n * 3, n * 0.3 + (0, 0, 0.45), 9, random[rsqblfx](22, 36), Vary(0x504C48, 0.2), STYLE_Translucent, false, -0.01, 3, 0.35);
			break;
		default:        // stone of every kind
			for (int i = 0; i < 3 + more; i++)
				Piece(Fx("RQCH", 4), at, Fling(n, 4.0, 2.0, 3.5), 4.5 * big, random[rsqblfx](12, 24), Vary(dc, 0.3), STYLE_Normal, false, 0.5, 26);
			break;
		}
	}

	// What goes on after the hit: one every 12 tics. An ACTOR, so it is asked for from core.zs Struck, outside the
	// cosmetic gate: every machine makes the same ones (RSQ Optimization's rule: a picture never decides an actor).
	void After(Vector3 hp, Vector3 n, int kind)
	{
		if (level.maptime - afterTic < 12) return;
		afterTic = level.maptime;
		let a = RSQBL_Aftermath(Actor.Spawn('RSQBL_Aftermath', hp + n * 3));
		if (a) { a.kind = kind; a.n = n; }
		if (kind == 1) SoundAt(hp, "rsqbl/steam", 0.7);
	}

	// a pipe's jet: white puffs shot out along the surface's normal, thinning
	void Steam(Vector3 at, Vector3 n, int age)
	{
		if (!Seen(at, true)) return;
		if (!dustTex.IsValid()) dustTex = TexMan.CheckForTexture("RSBDA0", TexMan.Type_Sprite);
		FSpawnParticleParams p;
		p.texture = dustTex;
		p.color1 = Color(236, 240, 244);
		p.style = STYLE_Translucent;
		p.flags = SPF_ROLL | SPF_ALLOWSHADERS;
		p.lifetime = random[rsqblfx](14, 22);
		p.size = frandom[rsqblfx](5, 8);
		p.sizestep = 1.1;
		p.pos = at;
		p.vel = n * frandom[rsqblfx](2.6, 4.0) * (1.0 - age / 26.0) + (frandom[rsqblfx](-0.3, 0.3), frandom[rsqblfx](-0.3, 0.3), frandom[rsqblfx](0, 0.4));
		p.accel = (0, 0, 0.02);
		p.startalpha = 0.55 * (1.0 - age / 24.0);
		p.fadestep = p.startalpha / p.lifetime;
		p.startroll = frandom[rsqblfx](0, 360);
		p.rollvel = frandom[rsqblfx](-2, 2);
		p.rollacc = 0;
		level.SpawnParticle(p); Count(1, p.lifetime);
	}

	// the machine shorts again: a smaller arc, a pop of sparks, its buzz
	void ReArc(Vector3 at, Vector3 n)
	{
		if (!rsqbl_flash) return;
		let a = Actor.Spawn('RSQBL_Arc', at + (frandom[rsqblplay](-5, 5), frandom[rsqblplay](-5, 5), frandom[rsqblplay](-5, 5)));
		if (a) DressArc(a, 0.7);
		for (int i = 0; i < 3; i++)
			Piece(Fx("RQKP", 4), at, Fling(n, 3.0, 2.0, 2.5), 2.0, random[rsqblfx](8, 18), Hot(), STYLE_Add, true, 0.45, 25);
		SoundAt(at, "rsqbl/hit_electric", 0.45);
	}

	// no two arcs alike: its size, its turn, mirrored or not, white, cyan or violet
	void DressArc(Actor a, double k)
	{
		double sc = frandom[rsqblfx](0.3, 0.6) * k;
		a.scale = (random[rsqblfx](0, 1) ? sc : -sc, sc);
		a.roll = frandom[rsqblfx](0, 360);
		static const int tints[] = { 0xFFFFFF, 0x9FE8FF, 0xC8B0FF, 0xFFFFFF };
		a.SetShade(tints[random[rsqblfx](0, 3)]);
	}
}
