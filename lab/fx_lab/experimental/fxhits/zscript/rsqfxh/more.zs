// RSQ FX Lab: Hits (EXPERIMENTAL, 2026-12-15) -- the monster effects the FX Lab: Enemies build left out:
//
//   DISSOLVE DEATHS   a tier monster's body burns off in its tier colour, top to bottom: a solid tier-coloured copy of its
//                     own frame glows over the corpse and flickers out in steps, while a burning front walks down the body
//                     shedding square pixels (white-hot, tier colour, dark) that drift up. The corpse itself is never
//                     touched: Brutal Doom's gore and the stock corpse are what is left.
//   CYAN ECHOES       Cyan's sideways hop (RSQ Monsters RS_BDTier.Hop: Thrust 8) leaves an ice-blue trail of copies of
//                     the monster's own frame (solid ice-blue silhouettes, AddStencil), fading in hard steps.
//   ABYSS GHOSTS      Abyss's blink (RS_BDTier.Blink: SetOrigin 128-256 units) leaves a violet ghost where it stood and a
//                     brief one where it lands; while it is phased (RS_BDTier.BeginPhase: Translucent 0.35) it sheds
//                     ghosts that slide back into its body.
//   WEAK POINT GLINTS RSQ Miniboss's weak points (RSQMB_WeakPoint, telegraph.zs, found by class name) glint gold; a hit
//                     pings, a break bursts.
//
// Everything is drawn: the copies are VisualThinkers drawing the monster's own texture (its RSQ Monsters picnum, or its
// sprite frame), the pixels are engine particles, the glints are this pack's pieces. Nothing touches a monster. Other
// mods are asked by name only (RSQ Monsters' roster through the handler, RSQ Miniboss by class name).

// a copy of a frame that fades in hard steps (4 steps), optionally flickering
class RSQFXH_Ghost : VisualThinker
{
	int life, age;
	double a0;
	bool flicker;

	override void Tick()
	{
		if (IsFrozen()) return;
		Super.Tick();
		age++;
		if (age >= life) { Destroy(); return; }
		double k = 1.0 - double(age) / life;
		double a = a0 * ceil(k * 4.0) / 4.0;
		if (flicker && (age & 1)) a *= 0.55;
		Alpha = a;
	}
}

class RSQFXH_More play
{
	RSQFXH_Handler h;

	// dissolving monsters
	Array<Actor> dMo;
	Array<int> dTier, dAge;
	Array<double> dClk;
	Array<RSQFXH_Ghost> dGhost;
	// Cyan and Abyss monsters near the players (refreshed once a second)
	Array<Actor> tMo;
	Array<int> tTier, tLast;
	Array<double> tPX, tPY, tPZ;
	// RSQ Miniboss weak points
	Array<Actor> wp;
	// live copies (capped)
	Array<RSQFXH_Ghost> ghosts;

	const DISSOLVE_STEPS = 22;
	const DISSOLVE_A_TIC = 4;
	const MAX_DISSOLVE = 24;
	const MAX_TRACK = 48;
	const MAX_GHOSTS = 96;
	const TRACK_RANGE = 3072;

	// ------------------------------------------------------------------ helpers
	Actor NearestPlayer(Vector3 at)
	{
		Actor best = null;
		double bd = 1e12;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			double d = (players[i].mo.pos - at).Length();
			if (d < bd) { bd = d; best = players[i].mo; }
		}
		return best;
	}

	// the texture the monster is drawn with now: RSQ Monsters' painted picnum, else its sprite frame as the nearest
	// player sees it (the engine's own rotation pick, hw_sprites.cpp)
	TextureID TexOf(Actor mo, out bool flip)
	{
		flip = false;
		if (mo.picnum.IsValid()) { flip = mo.bXFLIP; return mo.picnum; }
		let v = NearestPlayer(mo.pos);
		int rot = 0;
		if (v) rot = int(floor((Actor.deltaangle(mo.angle, mo.AngleTo(v)) + 22.5 + 360.0) / 45.0)) & 7;
		TextureID tx; bool mir; Vector2 sc;
		[tx, mir, sc] = mo.CurState.GetSpriteTexture(rot, 0, (0, 0), mo.sprite, mo.frame);
		flip = mir != mo.bXFLIP;
		return tx;
	}

	static Color Mix(Color a, Color b, double t)
	{
		return Color(255, int(a.r + (b.r - a.r) * t), int(a.g + (b.g - a.g) * t), int(a.b + (b.b - a.b) * t));
	}

	RSQFXH_Ghost Ghost(Actor mo, Vector3 at, Color c, int style, double alpha, int life, Vector3 vel = (0, 0, 0), bool flicker = false)
	{
		bool flip;
		TextureID tex = TexOf(mo, flip);
		if (!tex.IsValid()) return null;
		let g = RSQFXH_Ghost(VisualThinker.Spawn("RSQFXH_Ghost", tex, at, vel, alpha, SPF_FULLBRIGHT, 0, mo.scale, (0, 0), style));
		if (!g) return null;
		g.scolor = c;
		g.bXFlip = flip;
		g.life = life;
		g.a0 = alpha;
		g.flicker = flicker;
		// the cap: past it the oldest copy goes
		for (int i = ghosts.Size() - 1; i >= 0; i--) if (!ghosts[i]) ghosts.Delete(i);
		while (ghosts.Size() >= MAX_GHOSTS) { if (ghosts[0]) ghosts[0].Destroy(); ghosts.Delete(0); }
		ghosts.Push(g);
		return g;
	}

	// ------------------------------------------------------------------ the handler's events
	void Tick()
	{
		if (!rsqhx_on) return;
		DissolveTick();
		if ((h.tic % 35) == 7) Refresh();
		EchoTick();
		GlintTick();
	}

	void Died(Actor mo, int t)
	{
		if (!rsqhx_on || !mo) return;
		if (IsWeakPoint(mo)) { if (rsqhx_glints) WeakBreak(mo); return; }
		if (!rsqhx_dissolve || !mo.bIsMonster || t < 2 || t > 13) return;
		if (dMo.Size() >= MAX_DISSOLVE) return;
		dMo.Push(mo); dTier.Push(t); dAge.Push(-1); dClk.Push(0); dGhost.Push(null);
	}

	void Damaged(WorldEvent e)
	{
		let mo = e.Thing;
		if (!rsqhx_on || !rsqhx_glints || !mo || e.Damage <= 0 || !IsWeakPoint(mo)) return;
		h.Piece(mo.pos + (0, 0, mo.height * 0.5), 'HXY2', RSQFXH_Art.N_HXY2, 1, 0.9);
		h.Spray(mo.pos + (0, 0, mo.height * 0.5), 'HXY1', RSQFXH_Art.N_HXY1, 3, 2.5, 0.35, 1);
	}

	void Spawned(Actor mo)
	{
		if (mo && IsWeakPoint(mo) && wp.Size() < 32) wp.Push(mo);
	}

	// ------------------------------------------------------------------ DISSOLVE DEATHS
	void DissolveTick()
	{
		int started = 0;
		for (int i = dMo.Size() - 1; i >= 0; i--)
		{
			let mo = dMo[i];
			if (!mo || !rsqhx_dissolve) { DropDissolve(i); continue; }
			if (dAge[i] < 0)
			{
				// start: a mass kill starts at most DISSOLVE_A_TIC a tic (the rest wait, so the kill ripples)
				if (started >= DISSOLVE_A_TIC) continue;
				started++;
				dAge[i] = 0;
				Color c = h.TierColor(dTier[i]);
				dGhost[i] = Ghost(mo, mo.pos, c, STYLE_TranslucentStencil, 0.8, DISSOLVE_STEPS + 4, (0, 0, 0), true);
			}
			// the world's clock (RSQ SlowMo through the handler)
			dClk[i] += h.clockW;
			while (dClk[i] >= 1.0 && dAge[i] < DISSOLVE_STEPS)
			{
				dClk[i] -= 1.0;
				DissolveStep(mo, dTier[i], dAge[i], dGhost[i]);
				dAge[i]++;
			}
			if (dAge[i] >= DISSOLVE_STEPS) DropDissolve(i);
		}
	}

	void DropDissolve(int i)
	{
		dMo.Delete(i); dTier.Delete(i); dAge.Delete(i); dClk.Delete(i); dGhost.Delete(i);
	}

	void DissolveStep(Actor mo, int t, int age, RSQFXH_Ghost g)
	{
		bool flip;
		TextureID tex = TexOf(mo, flip);
		if (!tex.IsValid()) return;
		int tw, th;
		[tw, th] = TexMan.GetSize(tex);
		double ww = tw * abs(mo.scale.x), hh = th * mo.scale.y;
		// the glowing copy follows the corpse's own frame (the death animation plays under it)
		if (g)
		{
			g.Texture = tex;
			g.bXFlip = flip;
			g.Pos = mo.pos;
			g.Prev = mo.pos;
			g.Scale = mo.scale;
		}
		// the burning front walks down the body; across it, square pixels in the tier's ramp drift up
		let v = NearestPlayer(mo.pos);
		Vector2 side = (1, 0);
		if (v)
		{
			Vector2 d = mo.pos.xy - v.pos.xy;
			double l = d.Length();
			if (l > 0.01) side = (-d.y / l, d.x / l);
		}
		double front = 1.0 - double(age) / DISSOLVE_STEPS;
		double z = mo.pos.z + hh * front;
		Color c = h.TierColor(t);
		Color hot = Mix(c, Color(255, 255, 255, 255), 0.7);
		Color dark = Color(255, c.r * 2 / 5, c.g * 2 / 5, c.b * 2 / 5);
		FSpawnParticleParams p;
		p.flags = SPF_FULLBRIGHT;
		p.style = STYLE_Add;
		p.startalpha = 1.0;
		p.fadestep = -1;
		for (int k = 0; k < 7; k++)
		{
			double x = frandom[RSQFXH](-0.42, 0.42) * ww;
			int pick = random[RSQFXH](0, 9);
			p.color1 = pick < 3 ? hot : (pick < 8 ? c : dark);
			p.size = frandom[RSQFXH](2.0, 4.5);
			p.sizestep = -0.06;
			p.lifetime = random[RSQFXH](18, 34);
			p.pos = (mo.pos.x + side.x * x, mo.pos.y + side.y * x, z + frandom[RSQFXH](-2, 2));
			p.vel = (side.x * frandom[RSQFXH](-0.4, 0.4), side.y * frandom[RSQFXH](-0.4, 0.4), frandom[RSQFXH](0.3, 1.2));
			p.accel = (0, 0, 0.02);
			Level.SpawnParticle(p);
		}
		// the edge itself: a thin white-hot row
		for (int k = 0; k < 3; k++)
		{
			double x = frandom[RSQFXH](-0.4, 0.4) * ww;
			p.color1 = Color(255, 255, 255, 240);
			p.size = 2.5;
			p.sizestep = 0;
			p.lifetime = 4;
			p.pos = (mo.pos.x + side.x * x, mo.pos.y + side.y * x, z);
			p.vel = (0, 0, 0);
			p.accel = (0, 0, 0);
			Level.SpawnParticle(p);
		}
	}

	// ------------------------------------------------------------------ CYAN ECHOES, ABYSS GHOSTS
	// once a second: the living Cyan and Abyss monsters within TRACK_RANGE of a player (RSQ Monsters' roster "tier")
	void Refresh()
	{
		if (!rsqhx_echo_cyan && !rsqhx_echo_abyss) { tMo.Clear(); tTier.Clear(); tLast.Clear(); tPX.Clear(); tPY.Clear(); tPZ.Clear(); return; }
		h.Look();
		if (!h.roster) return;
		Array<Actor> keep;
		Array<int> keepT, keepL;
		Array<double> kx, ky, kz;
		let it = ThinkerIterator.Create("Actor");
		Actor mo;
		while ((mo = Actor(it.Next())) && keep.Size() < MAX_TRACK)
		{
			if (!mo.bIsMonster || mo.health <= 0) continue;
			let v = NearestPlayer(mo.pos);
			if (!v || mo.Distance3D(v) > TRACK_RANGE) continue;
			int t = h.TierOf(mo);
			if (t != 5 && t != 11) continue;
			int old = tMo.Find(mo);
			keep.Push(mo); keepT.Push(t);
			if (old < tMo.Size()) { keepL.Push(tLast[old]); kx.Push(tPX[old]); ky.Push(tPY[old]); kz.Push(tPZ[old]); }
			else { keepL.Push(0); kx.Push(mo.pos.x); ky.Push(mo.pos.y); kz.Push(mo.pos.z); }
		}
		tMo.Move(keep); tTier.Move(keepT); tLast.Move(keepL); tPX.Move(kx); tPY.Move(ky); tPZ.Move(kz);
	}

	void EchoTick()
	{
		for (int i = tMo.Size() - 1; i >= 0; i--)
		{
			let mo = tMo[i];
			if (!mo || mo.health <= 0)
			{
				tMo.Delete(i); tTier.Delete(i); tLast.Delete(i); tPX.Delete(i); tPY.Delete(i); tPZ.Delete(i);
				continue;
			}
			Vector3 prev = (tPX[i], tPY[i], tPZ[i]);
			Vector3 d = mo.pos - prev;
			tPX[i] = mo.pos.x; tPY[i] = mo.pos.y; tPZ[i] = mo.pos.z;
			int since = h.tic - tLast[i];
			if (tTier[i] == 5)
			{
				// Cyan: the hop is a Thrust of 8; a trail every 2 tics while it slides
				if (!rsqhx_echo_cyan || mo.vel.xy.Length() < 5.0 || since < 2) continue;
				Ghost(mo, mo.pos, Color(255, 110, 220, 255), STYLE_AddStencil, 0.5, 14);
				tLast[i] = h.tic;
			}
			else
			{
				if (!rsqhx_echo_abyss) continue;
				if (d.Length() > 96)
				{
					// a blink: a ghost where it stood, and a short one where it lands
					Ghost(mo, prev, Color(255, 150, 96, 255), STYLE_AddStencil, 0.75, 26, (0, 0, 0), true);
					Ghost(mo, mo.pos, Color(255, 205, 175, 255), STYLE_AddStencil, 0.6, 10);
					tLast[i] = h.tic;
				}
				else if (mo.GetRenderStyle() == STYLE_Translucent && mo.alpha < 0.6 && since >= 5)
				{
					// phased: a ghost a little to one side slides back into the body
					double a = mo.angle + (random[RSQFXH](0, 1) ? 90 : -90);
					double r = frandom[RSQFXH](10, 20);
					Vector3 off = (cos(a) * r, sin(a) * r, 0);
					Ghost(mo, mo.pos + off, Color(255, 150, 96, 255), STYLE_AddStencil, 0.45, 8, -off / 8.0);
					tLast[i] = h.tic;
				}
			}
		}
	}

	// ------------------------------------------------------------------ WEAK POINT GLINTS
	// RSQ Miniboss's weak point (RSQMB_WeakPoint, and RSQMB_RimPoint under it), by class name: the class is looked up by
	// its name once, so nothing links to RSQ Miniboss
	Class<Actor> wpCls;
	bool wpLooked;
	bool IsWeakPoint(Actor mo)
	{
		if (!wpLooked)
		{
			wpLooked = true;
			String n = "RSQMB_WeakPoint";
			wpCls = n;                 // null without RSQ Miniboss
		}
		return wpCls && mo is wpCls;
	}

	void GlintTick()
	{
		for (int i = wp.Size() - 1; i >= 0; i--)
		{
			let w = wp[i];
			if (!w || w.health <= 0) { wp.Delete(i); continue; }
			if (!rsqhx_glints) continue;
			int ph = (h.tic + i * 7) % 54;
			Vector3 mid = w.pos + (0, 0, w.height * 0.5);
			if (ph == 0 || ph == 18 || ph == 36)
			{
				double r = max(w.radius, 6.0);
				h.Piece(mid + (frandom[RSQFXH](-r, r), frandom[RSQFXH](-r, r), frandom[RSQFXH](-r, r)), 'HXY2', RSQFXH_Art.N_HXY2, 2, 0.5);
			}
			if (ph == 9) h.Spray(mid, 'HXY1', RSQFXH_Art.N_HXY1, 2, 1.2, 0.3, 2);
		}
	}

	void WeakBreak(Actor w)
	{
		Vector3 mid = w.pos + (0, 0, w.height * 0.5);
		h.Piece(mid, 'HXX3', RSQFXH_Art.N_HXX3, 2, 0.6);
		h.Piece(mid, 'HXY2', RSQFXH_Art.N_HXY2, 1, 1.4);
		h.Spray(mid, 'HXY1', RSQFXH_Art.N_HXY1, 8, 4.0, 0.5, 1, 0.12, 1.0);
	}
}
