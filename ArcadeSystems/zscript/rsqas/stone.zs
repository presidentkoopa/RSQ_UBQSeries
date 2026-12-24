// RSQ_ArcadeSystems -- THE TOMBSTONE: a continue for gold, and where he wakes after using one.
//
// Owner, 2026-12-23 07:14: "how about our RSQ Graveyard tombston, recolored, and when we smack it, a 3d avatar of us comes spinning up our from under it,
// transparent, fading as it spins up to the heavens with a column of light? or, a recolored and retimed miniboss arrival beam? maybe it says -1000G ? above it and
// when you smack it it turns a golden color and says +1 Continue! ... should, when we continue, restart at the breakroom between levels". 07:15: "we have our
// recolored berserk box we use for +1 life on miniboss fights, we could do something with that or move it? yes 2 lives 1 continue, start with 1 liv 1 contine on
// new game, use ontine, start w 2 lives". And 07:11: "because you inveting things isn't an option": NOTHING HERE IS DRAWN FOR IT.
//   the stone      RSQ Graveyard's straight one (Captain J), in voxels and in its gold (tools/arcade/stone_vox.py; 07:27: "use a voxel tombstone not tilted to the left")
//   the beam       RSQ Visual Rewards' arrival beam V1, the Miniboss's, in gold, asked for by name (RSQVR_Service "beam"): it hides the stone and shows it gold
//   the column    RSQ Score's life box's own (models/rsqas/light), to the ceiling
//   the ghost      RSQ Avatar's marine, head bowed: the Slayer or Doomguy, whichever he wears (rsqav_body)
//   two life boxes RSQ Score's, spawned by name before the stone when he wakes: that is the two lives. What he leaves lying is given to him as he goes
// SLAPPED (a slow hand only rocks it) with the gold for it: all that, and one continue more; the price doubles each time on a route. Without the gold it rocks.
// Beside it a small gold stone for each continue he holds; the title's CREDITS counts them too (mainmenu.zs; 07:33: "MAIN MENU WILL KEEP A CONTINUE TALLY, THE RADIANT
// SILVERGUN ONE"). The small stones, the doubling price, the red figures, the lives given to him and the free one were taken out and put back on his word (07:47: "put that all back").
// Without RSQ Score there is no gold and there are no lives: one continue for nothing, once a route.
class RSQAS_StonePic : RSQAS_CardGlyph { Default { -WALLSPRITE -NOINTERACTION -BRIGHT Radius 14; Height 48; }
	States { Spawn: BAL1 A -1; Stop; Gold: BAL1 B -1; Stop; } }
class RSQAS_StoneVein : RSQAS_CardGlyph { Default { -WALLSPRITE RenderStyle "Add"; Alpha 0; } States { Spawn: BAL1 A -1; Stop; Rose: BAL1 B -1; Stop; } }
class RSQAS_StonePool : RSQAS_CardGlyph { Default { -WALLSPRITE +FLATSPRITE RenderStyle "Add"; Alpha 0; } }
class RSQAS_Ghost : RSQAS_LowMarine { Default { RenderStyle "Translucent"; Alpha 0; } }
class RSQAS_GhostDG : RSQAS_Ghost {}

// one piece of the column of light (Score/zscript/rsscore/lifecrate.zs: 0 the core, 1 the glow, 2 and 3 the rings on the floor)
class RSQAS_Light : Actor
{
	Default { RenderStyle "Add"; Alpha 0; Radius 1; Height 1; +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +BRIGHT +NOSAVEGAME }
	States
	{
	Spawn:
		QLGW A -1;
		Stop;
	Names:
		QLBA A 0; QLBB A 0; QLBC A 0; QLBD A 0; QLBE A 0; QLBF A 0; QLBG A 0; QLBH A 0;
		QLBI A 0; QLBJ A 0; QLBK A 0; QLBL A 0; QLBM A 0; QLBN A 0; QLBO A 0; QLBP A 0;
		QLRG A 0;
		Stop;
	}
}

class RSQAS_StoneToy : RSQAS_FloatToy
{
	const CX = 402.0; const CY = 204.0; const FACES = 225.0;          // in the corner by the red hall, looking into the room (his floor plan, 2026-12-24 07:24)
	const BIG = 1.35; const LITTLE = 0.40;
	// so far out before it, so far to its left
	static clearscope Vector2 Before(double ahead, double left) { return (CX + cos(FACES) * ahead - sin(FACES) * left, CY + sin(FACES) * ahead + cos(FACES) * left); }
	// IT BREATHES (owner 2026-12-24 07:24: "let's give the tombstone some life to it, some breathing color glow that pairs well with the room"): the letters and the lines cut in it
	// hold a light. 08:09, of the first try, which was dark and violet: "it should be heavenly": a pale stone, gold in its letters that goes to white at the top of each breath, a shaft of
	// soft light standing on it, a pool of it on the floor, motes going up. Six seconds a breath, as the pins on the bowling wall. Bought, its own column takes over.
	const BREATH = 210;
	Actor vein[2], pool, lamp, ray;
	double glows;
	const PRICE = 1000;
	const SHOW = 185;           // tics from the slap until the stone is stone again
	const RISE0 = 14; const RISE1 = 170;            // the ghost's way up
	const BOX = "RSQ_ScoreLifeCrate";
	const LIVES = 2;            // the life boxes he wakes to
	Actor ghost;
	Array<Actor> shaft, small;
	int hotAt, noAt, shownHeld, shownUsed, shownFor, shownWhat;
	double lean, leaning, shownYaw;
	bool gold;

	Service Named(String n) { let it = ServiceIterator.Find(n); return it.Next(); }
	static int Cost(int bought) { return PRICE << min(bought, 10); }

	// the room is being left: the life boxes still lying there are his
	static void Leaving()
	{
		String bx = BOX; class<Actor> c = bx;            // (a name kept in a variable: a written one has to exist, and RSQ Score may not be loaded)
		let mo = players[consoleplayer].mo;
		if (!c || !mo || multiplayer) return;
		int n = 0;
		let it = ThinkerIterator.Create(c);
		Actor a;
		while (a = Actor(it.Next())) { let i = Inventory(a); if (i && !i.Owner && i.bSpecial) n++; }
		if (n == 0) return;
		let sv = ServiceIterator.Find("RS_ScoreService");
		let s = sv.Next();
		if (s) s.GetInt("givelife", "", n, 0, mo);
	}

	override void Lay()
	{
		home = (CX, CY, 25); off = shove = (0, 0, 0); spun = rate = 0; yaw = FACES; glows = 0; pool = lamp = ray = vein[0] = vein[1] = null; wide = 19; lean = leaning = 0; gold = false;
		body = null; ghost = null; shaft.Clear(); small.Clear(); hotAt = noAt = -9999; shownHeld = -1; shownWhat = -1;
		cool[0] = cool[1] = 0;
	}
	void Gone()
	{
		for (int i = 0; i < small.Size(); i++) if (small[i]) small[i].Destroy();
		small.Clear();
	}
	override void Wipe() { Gone(); Super.Wipe(); }

	void Stand(RSQAS_Run run)
	{
		body = Put("RSQAS_StonePic", (CX, CY, 0));
		if (!body) return;
		body.scale = (BIG, BIG); body.angle = FACES;                             // it stands in the floor, facing where he wakes
		for (int i = 0; i < 2; i++)
		{
			vein[i] = Put("RSQAS_StoneVein", (CX, CY, 0));
			if (!vein[i]) continue;
			vein[i].scale = (BIG * 1.004, BIG * 1.004); vein[i].angle = FACES; vein[i].frame = i;
		}
		pool = Put("RSQAS_StonePool", (Before(8, 0), 0.4));
		if (pool) { pool.picnum = TexMan.CheckForTexture("graphics/rsqas/stone/RQSTPOOL.png", TexMan.Type_Any); pool.scale = (0.5, 0.5); }
		ray = Put("RSQAS_Light", (CX, CY, 0));
		lamp = Put("PointLight", (Before(16, 0), 26));
		if (!run.woke) return;
		// HE WAKES (handler.zs put him before the stone): two lives, in their boxes, within reach
		run.woke = false; run.Save();
		String bx = BOX; class<Actor> c = bx;            // (a name kept in a variable: a written one has to exist, and RSQ Score may not be loaded)
		if (c && Named("RS_ScoreService")) for (int i = 0; i < LIVES; i++) Actor.Spawn(c, (Before(46, i ? 32 : -32), 0), NO_REPLACE);
	}

	// the row of small stones, and the words over the big one
	void Board(RSQAS_Run run, int bank, int what)
	{
		Gone(); Rub();
		int n = run.held;
		for (int i = 0; i < n; i++)
		{
			let g = Actor.Spawn("RSQAS_StonePic", (434, 158 - i * 20, 0), NO_REPLACE);           // a row along the wall on its left (the red hall's mouth is on its other side)
			if (!g) continue;
			g.scale = (LITTLE, LITTLE); g.frame = 1; g.angle = 180;
			small.Push(g);
		}
		Write((CX, CY, 0), yaw);
		if (what == 1) page.Text("+1 CONTINUE!", "Y", 0.42, -12 * 16 * 0.42 * 0.5, 66, 12, sign);
		else if (bank >= 0)
		{
			String s = String.Format("-%dG", Cost(run.bought));
			page.Text(s, what == 2 ? "R" : "W", 0.56, -int(s.Length()) * 16 * 0.56 * 0.5, 66, 12, sign);
		}
		shownHeld = run.held; shownUsed = run.tCont; shownFor = run.bought; shownWhat = what; shownYaw = yaw;
	}

	override void Slapped(double go)
	{
		let run = Mine();
		if (!run || !body) return;
		body.A_StartSound("rsqas/stoneslap", CHAN_AUTO, 0, clamp(0.5 + go * 0.12, 0.55, 1.0));
		int t = level.maptime;
		if (t - hotAt < SHOW || t - noAt < 14) return;
		let b = Named("RS_ScoreService");
		let mo = players[consoleplayer].mo;
		if (run.held >= RSQAS_Run.MOSTHELD || (!b && run.bought) || (b && b.GetInt("gold.spend", "CONTINUE", Cost(run.bought), 0, mo) < 0))
		{
			body.A_StartSound("rsqas/stoneno", CHAN_VOICE);
			noAt = t;
			return;
		}
		run.held++; run.bought++;
		run.Save();
		hotAt = t;
		let v = Named("RSQVR_Service");
		if (v) v.GetInt("beam", "v1", 0xFFC030, 1.1, body);
		Console.Printf("RSQAS continue: one bought, %d held", run.held);
	}

	void Breathe(bool dimmed, int t)
	{
		glows += ((dimmed ? 0.0 : 1.0) - glows) * 0.06;
		double p = double(t % BREATH) / BREATH, u = clamp(p / 0.42, 0.0, 1.0), d = clamp((p - 0.50) / 0.44, 0.0, 1.0);          // in, held, out, a rest (shaders/rsqas/lanewall.fp)
		double b = u * u * (3 - 2 * u) * (1 - d * d * (3 - 2 * d)), rose = b * b;
		if (vein[0]) vein[0].alpha = glows * (0.42 + 0.58 * b) * (1 - 0.7 * rose);
		if (vein[1]) vein[1].alpha = glows * rose;
		for (int i = 0; i < 2; i++) if (vein[i]) vein[i].A_SetRoll(-lean, SPF_INTERPOLATE);
		int cr = 255, cg = int(206 + 36 * rose), cb = int(128 + 88 * rose);
		if (ray && body)
		{
			ray.alpha = glows * (0.20 + 0.22 * b);
			ray.scale = (0.95 + 0.10 * b, clamp(body.ceilingz - body.pos.z, 64.0, 1024.0) / 64.0);
		}
		if (pool) { pool.alpha = glows * (0.16 + 0.44 * b); double w = 0.46 + 0.08 * b; pool.scale = (w, w); }
		if (lamp) { lamp.args[0] = cr; lamp.args[1] = cg; lamp.args[2] = cb; lamp.args[3] = int(glows * (60 + 60 * b)); }
		if (body && glows > 0.6 && t % 9 == 3)
		{
			Vector2 q = Before(frandom[rsqasfx](6, 14), frandom[rsqasfx](-22, 22));
			body.A_SpawnParticle(cr << 16 | cg << 8 | cb, SPF_FULLBRIGHT, 80, frandom[rsqasfx](1.2, 2.4), 0, q.x - CX, q.y - CY, frandom[rsqasfx](2, 30), 0, 0, 0.35, 0, 0, 0.002, 0.8, -1);
		}
	}

	// ---- THE COLUMN OF LIGHT, as the life box's own (lifecrate.zs BeamStep), let in and out by `much`
	void Column(int s, double much)
	{
		if (much <= 0) { for (int i = 0; i < shaft.Size(); i++) if (shaft[i]) shaft[i].Destroy(); shaft.Clear(); return; }
		if (shaft.Size() == 0) for (int i = 0; i < 4; i++) shaft.Push(Put("RSQAS_Light", (CX, CY, i >= 2 ? 0.6 : 0)));
		double h = clamp(body.ceilingz - body.pos.z, 64.0, 1024.0), p = sin(s * 360.0 / 70);
		for (int i = 0; i < shaft.Size(); i++)
		{
			let b = shaft[i];
			if (!b) continue;
			if (i == 0)
			{
				int k = clamp(int(ceil(h / 64.0)), 1, 16);
				b.sprite = Actor.GetSpriteIndex(String.Format("qlb%c", 65 + s % 16));
				b.frame = k - 1; b.scale = (1.0 + 0.06 * p, h / (64.0 * k)); b.alpha = (0.85 + 0.15 * p) * much * (ghost ? 0.28 : 1);           // (it is thin while he rises in it: he is to be seen)
			}
			else if (i == 1) { double q = sin(s * 360.0 / 70 - 40); b.scale = (1.0 + 0.12 * q, h / 64.0); b.alpha = (0.55 + 0.25 * q) * much; }
			else
			{
				double f = ((s + (i - 2) * 18) % 36) / 36.0;
				b.sprite = Actor.GetSpriteIndex('QLRG');
				b.scale = (0.15 + 1.1 * (1.0 - (1.0 - f) * (1.0 - f)), 1.0);
				b.alpha = 0.9 * (1.0 - f) ** 1.5 * min(1.0, f * 6.0) * much;
			}
		}
	}

	override void Step(RSQAS_ToyHands h)
	{
		let run = Mine();
		int t = level.maptime, s = t - hotAt;
		if (!body) { if (!run) return; Stand(run); if (!body) return; }
		// THE HAND: a push leans it, and it rocks back upright; it does not leave its place
		shove = (0, 0, 0);
		Feel(h);
		double sideways = -shove.x * sin(yaw) + shove.y * cos(yaw);             // across the view, to his right
		leaning += clamp(sideways * 1.9, -9.0, 9.0);
		shove = (0, 0, 0); rate = 0;
		leaning = leaning * 0.90 - lean * 0.13; lean = clamp(lean + leaning, -24.0, 24.0);
		body.A_SetRoll(-lean, SPF_INTERPOLATE);
		Vector2 to = h.mo.pos.xy - (CX, CY);
		if (to.Length() > 4) yaw += Actor.DeltaAngle(yaw, atan2(to.y, to.x)) * 0.09;

		// GOLD from the moment the beam shows it again
		bool now = s >= 7 && s < SHOW;
		Breathe(now, t);
		if (now != gold) { gold = now; body.frame = gold ? 1 : 0; if (gold) body.A_StartSound("rsqas/stonebuy", CHAN_VOICE); }
		Column(s, s < 4 || s > SHOW ? 0 : min(clamp((s - 4) / 10.0, 0, 1), clamp((SHOW - s) / 45.0, 0, 1)));

		// THE GHOST: out of the ground under the stone, turning, up the light, and gone before the ceiling
		if (s >= RISE0 && s < RISE1)
		{
			if (!ghost)
			{
				let w = CVar.GetCVar("rsqav_body", players[consoleplayer]);
				ghost = Put(w && w.GetInt() == 1 ? "RSQAS_GhostDG" : "RSQAS_Ghost", (CX, CY, -74));
				if (ghost) ghost.angle = yaw;
			}
			if (ghost)
			{
				double u = double(s - RISE0) / (RISE1 - RISE0), z = -74 + 262 * u ** 1.25;
				ghost.angle += 2.0 + 5.0 * u;
				ghost.alpha = 0.75 * clamp((1 - u) / 0.62, 0, 1);
				ghost.SetOrigin((CX, CY, z), true);
			}
		}
		else if (ghost) { ghost.Destroy(); ghost = null; }

		if (!run) return;
		let b = Named("RS_ScoreService");
		int bank = b ? max(0, b.GetInt("gold", "", 0, 0, h.mo)) : -1;
		int what = s >= 7 && s < SHOW ? 1 : bank >= 0 && bank < Cost(run.bought) ? 2 : bank < 0 && run.bought ? 3 : 0;
		if (run.held != shownHeld || run.tCont != shownUsed || run.bought != shownFor || what != shownWhat || abs(Actor.DeltaAngle(shownYaw, yaw)) > 25) Board(run, bank, what);
	}
}
