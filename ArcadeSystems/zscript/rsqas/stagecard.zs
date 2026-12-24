// RSQ_ArcadeSystems -- THE STAGE CARD: what a route map opens with. THE LOOK IS THE OWNER'S RENDERS 05 AND 09 (owner
// 2026-12-21 21:43: the thin white letters "flies in the face of my visual presentation and all the renders"): two
// hazard tapes, red with yellow and red slanted edges and yellow words running along them; between them STAGE n in the
// renders' chunky letters, pale yellow falling to red; the map's name in white; its count in amber. All of it stands in
// the world in front of the player (render 05, "warning in stereo"), placed once, typed in letter by letter with a
// solid block at the typing's end, held about four seconds, taken away. Nothing blinks; the camera is not touched.
// The wording is plain: no slogan line (owner: slogan lines bother him). The hologram of the map (render 09) is not
// built. First built by a background worker in the thin letters (2026-12-21), rebuilt to the renders here.
// Letters: graphics/rsqas/RQCGnnn (big) and RQCW/A/R/Y nnn (small), tools/arcade/gen_art.py chunky().

class RSQAS_CardGlyph : RSQAS_Glyph
{
	Default
	{
		+NOSAVEGAME        // a card is never in a save: a loaded game shows none
	}
}

class RSQAS_StageCard : EventHandler
{
	const DIST = 192.0;         // how far in front of the player the card stands, in map units
	const SMALLEST = 0.12;      // the card is never made smaller than this part of its full size
	const SMALLEST_VIEW = 0.6;  // a shrunk card is brought nearer, so that it is never less than this part of its full size in the view
	const CLEAR = 12.0;         // kept between the card and whatever is behind it
	const START_TIC = 8;        // the map has a moment before the first letter
	const TYPE_TICS = 2;        // a letter every 2 tics
	const HOLD_TICS = 140;      // about 4 seconds, counted from the last letter
	const FIT_W = 200.0;        // the widest a line may be (at DIST): a longer line is drawn smaller
	const BIG_S = 0.72;         // STAGE n, the big chunky letters (cell 32 x 32, advance 32)
	const NAME_S = 0.62;        // the map's name, the small chunky letters (cell 16 x 16, advance 16)
	const INFO_S = 0.46;        // the count
	const TAPE_W = 112.0;       // half a tape's length
	const TAPE_S = 0.44;        // the words on a tape
	const TAPE_RUN = 0.45;      // map units a tic the words run along it
	const AMBER = 0xFFB000;
	const RED = 0xFF3020;

	bool want;                  // this map's load may show a card (not a loaded save, not a hub map come back to)
	bool placed;
	Array<Actor> glyphs;        // every piece of the card, for taking it away
	Array<Actor> typing;        // the letters not yet shown, in order
	Array<double> curW, curH;   // the block's size at each of them (map units)
	Actor cursor;
	Array<Actor> tapeG;         // the words on the tapes
	Array<double> tapeX, tapeZ; // where each stands along its tape, and its height
	Array<int> tapeDir;
	int holdLeft;
	Vector2 origin, right;      // the card's middle on the map, and the way its lines run
	double eyeZ, faceAngle, fit;
	TextureID block;

	override void WorldLoaded(WorldEvent e)
	{
		want = !e.IsSaveGame && !e.IsReopen;
		placed = false;
	}

	// a line of the chunky letters, centred, its top `top` above the eye. font: "G" the big ones, "W" "A" "R" "Y" the
	// small ones in white, amber, red, yellow; from letter `split` on the small font is `font2`. Returns the width.
	double Line(String txt, String font, double scale, double top, int split = 0x7FFFFFFF, String font2 = "")
	{
		txt = txt.MakeUpper();
		int n = txt.Length();
		if (n <= 0) return 0;
		bool rainbow = font == "N";		// a Big Boss's name: the big letters, the six hues across it (bigwarn.zs)
		bool big = font == "G" || rainbow;
		double adv = big ? 32 : 16;
		if (n * adv * scale > FIT_W) scale = FIT_W / (n * adv);
		scale *= fit;
		double w = n * adv * scale;
		double x = -w * 0.5;
		for (int i = 0; i < n; i++)
		{
			int ch = txt.ByteAt(i);
			TextureID t = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", rainbow ? String.Format("%c", 72 + (i * 6) / n) : i >= split ? font2 : font, ch), TexMan.Type_Any);
			if (ch > 32 && t.IsValid())
			{
				let g = Actor.Spawn("RSQAS_CardGlyph", (origin + right * x, eyeZ + top * fit), NO_REPLACE);
				if (g)
				{
					g.angle = faceAngle; g.picnum = t; g.scale = (scale, scale); g.bInvisible = true;
					glyphs.Push(g); typing.Push(g);
					curW.Push((big ? 30 : 15) * scale); curH.Push((big ? 32 : 16) * scale);
				}
			}
			x += adv * scale;
		}
		return w;
	}

	// a piece of flat colour or tape edge, its left end and top given
	void Slab(String tex, double x, double top, double w, double h, double tw, double th)
	{
		let g = Actor.Spawn("RSQAS_CardGlyph", (origin + right * (x * fit), eyeZ + top * fit), NO_REPLACE);
		if (!g) return;
		g.angle = faceAngle; g.picnum = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		g.scale = (w * fit / tw, h * fit / th);
		glyphs.Push(g);
	}

	// A HAZARD TAPE (render 05): a red band between two slanted yellow and red edges, yellow words running along it.
	void Tape(double top, String words, int dir)
	{
		Slab("graphics/rsqas/RQCHAZ.png", -TAPE_W, top, TAPE_W * 2, 2.2, 256, 8);
		Slab("textures/rsqas/RQAC02.png", -TAPE_W, top - 2.2, TAPE_W * 2, 9.6, 64, 16);
		Slab("graphics/rsqas/RQCHAZ.png", -TAPE_W, top - 11.8, TAPE_W * 2, 2.2, 256, 8);
		words = words.MakeUpper();
		double adv = 16 * TAPE_S;
		int n = int(ceil(TAPE_W * 2 / adv / words.Length())) * words.Length();
		for (int i = 0; i < n; i++)
		{
			int ch = words.ByteAt(i % words.Length());
			TextureID t = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQCY%03d.png", ch), TexMan.Type_Any);
			if (ch <= 32 || !t.IsValid()) continue;
			let g = Actor.Spawn("RSQAS_CardGlyph", (origin, eyeZ), NO_REPLACE);
			if (!g) continue;
			g.angle = faceAngle; g.picnum = t; g.scale = (TAPE_S * fit, TAPE_S * fit);
			glyphs.Push(g); tapeG.Push(g); tapeX.Push(-TAPE_W + i * adv); tapeZ.Push(top - 3.6); tapeDir.Push(dir);
		}
		tapeSpan = max(tapeSpan, n * adv);
	}
	double tapeSpan;

	// the words run along their tapes and come round again; a letter at a tape's end is not shown
	void RunTapes()
	{
		for (int i = 0; i < tapeG.Size(); i++)
		{
			if (!tapeG[i]) continue;
			double x = tapeX[i] + tapeDir[i] * TAPE_RUN;
			if (x > -TAPE_W + tapeSpan) x -= tapeSpan;
			if (x < -TAPE_W) x += tapeSpan;
			tapeX[i] = x;
			tapeG[i].bInvisible = x > TAPE_W - 8;
			// (a hair nearer the reader than the band they run on, so the two never fight for the same depth)
			tapeG[i].SetOrigin((origin + right * (x * fit) + (right.y, -right.x) * 0.8, eyeZ + tapeZ[i] * fit), true);
		}
	}

	void Place(PlayerPawn mo)
	{
		// ROUTE-3, GOLD-2 (code read 2026-12-24): the route handler's own verdict on this map, not the card's (it read the card a second time, by the map's name alone)
		let rh = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		let run = rh ? rh.run : null;
		if (!run || !run.valid || run.state != RSQAS_Run.PLAYING || !(run.Current() ~== level.MapName)) return;

		double eye = mo.player ? mo.player.viewheight : 41.0;
		double a = mo.angle;
		String lump = level.MapName; lump = lump.MakeUpper();
		String info = String.Format("%d ENEMY.  %d SECRETS.", level.total_monsters, level.total_secrets);
		String stage = run.hOn ? String.Format("SECRET %d/%d", run.hNext + 1, run.hMaps.Size()) : String.Format("STAGE %d", run.Stage());
		// HOW MUCH ROOM IS THERE? First straight ahead: a wall nearer than the card pulls the card in, and it shrinks by
		// the same amount (it fills the same part of the view). Then the card's four corners: if one of them would be in
		// a wall, a floor or a ceiling (a wall beside the player, a low ceiling), the card is made smaller, and brought
		// nearer so that it does not become small in the view too, until all four are in the open.
		double halfW = TAPE_W + 3;
		FLineTraceData d;
		double ahead = DIST;
		if (mo.LineTrace(a, DIST + CLEAR, 0, TRF_THRUACTORS, eye, 0, 0, d) && d.HitType != TRACE_HitNone) ahead = max(d.Distance - CLEAR, 24.0);
		fit = ahead / DIST;
		double away = ahead;
		for (int tries = 0; tries < 14; tries++)
		{
			away = min(ahead, DIST * fit / SMALLEST_VIEW);
			bool open = true;
			for (int i = 0; i < 4 && open; i++)
			{
				double side = ((i & 1) ? -1.0 : 1.0) * halfW * fit;
				double up = (i > 1 ? -22.0 : 62.0) * fit;
				double flat = sqrt(away * away + side * side);
				double len = sqrt(flat * flat + up * up);
				// (the engine's pitch is positive downward; angle grows to the left)
				if (mo.LineTrace(a - atan2(side, away), len + CLEAR * 0.5, -atan2(up, flat), TRF_THRUACTORS, eye, 0, 0, d) && d.HitType != TRACE_HitNone) open = false;
			}
			if (open || fit <= SMALLEST) break;
			fit = max(fit * 0.85, SMALLEST);
		}

		faceAngle = a + 180;
		right = (cos(a - 90), sin(a - 90));
		origin = mo.pos.xy + (cos(a), sin(a)) * away;
		eyeZ = mo.pos.z + eye;
		block = TexMan.CheckForTexture("graphics/rsqas/RQAW127.png", TexMan.Type_Any);

		tapeSpan = 0;
		// the top tape: the map's name and its author, from the map's own MAPINFO (owner 2026-12-21 21:56: "the name of
		// the map and the author in the top bar instead of ALERT"); a map that names no author shows its name alone
		String who = level.AuthorName;
		Tape(60, who != "" ? String.Format("%s   BY %s   ", level.LevelName, who) : String.Format("%s   ", level.LevelName), -1);
		Line(stage, "G", BIG_S, 42);
		Line(level.LevelName, "W", NAME_S, 15);
		Line(info, "A", INFO_S, 2.5);
		Tape(-8, run.hOn ? String.Format("%s   ", lump) : String.Format("%s   STAGE %d OF %d   ", lump, run.Stage(), (run.board + 1) * RSQAS_Run.ROWS), 1);
		RunTapes();
		placed = true;
		holdLeft = HOLD_TICS;
		Console.Printf("RSQAS stage card: STAGE:%d \"%s\" %s, %d letters, %d units ahead at %d%% size", run.row + 1, level.LevelName, info, typing.Size(), int(away), int(fit * 100));
	}

	void TakeAway()
	{
		for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i]) glyphs[i].Destroy();
		glyphs.Clear(); typing.Clear(); curW.Clear(); curH.Clear();
		if (cursor) cursor.Destroy();
		cursor = null;
		tapeG.Clear(); tapeX.Clear(); tapeZ.Clear(); tapeDir.Clear();
		placed = false;
	}

	override void WorldTick()
	{
		if (want && level.maptime >= START_TIC)
		{
			PlayerPawn mo = null;
			for (int i = 0; i < MAXPLAYERS && !mo; i++) if (playeringame[i]) mo = players[i].mo;
			if (mo) { want = false; Place(mo); }
		}
		if (!placed) return;
		// a player who falls while the card is up gets the continue screen alone (continue.zs)
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].health <= 0) { TakeAway(); return; }
		RunTapes();
		if (typing.Size() > 0)
		{
			if ((level.maptime % TYPE_TICS) == 0)
			{
				if (typing[0]) typing[0].bInvisible = false;
				typing.Delete(0); curW.Delete(0); curH.Delete(0);
			}
			// the block stands where the next letter will land
			if (typing.Size() > 0 && typing[0])
			{
				if (!cursor)
				{
					cursor = Actor.Spawn("RSQAS_CardGlyph", typing[0].pos, NO_REPLACE);
					if (cursor) { cursor.angle = faceAngle; cursor.picnum = block; }
				}
				if (cursor) { cursor.SetOrigin(typing[0].pos, false); cursor.scale = (curW[0] / 18.0, curH[0] / 28.0); }
			}
			else if (cursor) { cursor.Destroy(); cursor = null; }
			return;
		}
		if (--holdLeft <= 0) TakeAway();
	}
}
