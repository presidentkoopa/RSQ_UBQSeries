// RSQ_ArcadeSystems -- THE BIG BOSS WARNING. Big Bosses only (owner 2026-12-21 20:47), and it IS the Big Boss's arrival
// (owner 21:36: "Replace the card"): RSQ Miniboss holds a Big Boss's landing back for its arrival card's length with the
// world slowed and dark (Miniboss bigcard.zs). While this pack is loaded Miniboss does not draw its own card (it finds
// RSQAS_BigWarnService by name) and this handler writes the warning in the air in front of the player for those same
// tics, from what Miniboss answers by name: RSQMB_Service "bigcard.start", "bigcard.end", "bigcard.hp", "bigcard.tier",
// "bigcard.name", "bigcard.kind". Nothing links: without RSQ Miniboss, or with a Miniboss older than those requests,
// nothing is shown and Miniboss's own card plays as before.
//
// The lines are the Radiant Silvergun disc's own: WARNING / ENCOUNTERED AN ASSAILANT. / its name / BE ATTITUDE FOR
// GAINS... / three numbered lines (digit, colon, no space): its health, its kind, its weak points. Thin letters, one
// actor a letter; they type in, the figures race and lock, it holds fadeAt the landing and fades. Nothing blinks; the
// camera and the monster are not touched. First built by a background worker for any +BOSS monster (2026-12-21), then
// tied to the Big Boss arrival here.

// Its being loaded is the sign RSQ Miniboss looks for.
class RSQAS_BigWarnService : Service {}

class RSQAS_BigWarn : EventHandler
{
	const CHECK_EVERY = 4;      // tics between two looks for a Big Boss on its way
	const SEE_RANGE = 3000.0;   // a boss further off than this is not yet "encountered"
	const SEE_CONE = 60.0;      // and it must be this near the middle of the player's view, or the words are behind him
	const DIST = 200.0;         // the words stand this far out
	const MIN_DIST = 48.0;
	const PX_AT_DIST = 0.30;          // map units a pixel of letter art at DIST
	const SMALL_ADV = 21.0;     // the thin letters' cells (mainmenu.zs)
	const BIG_ADV = 42.0;
	const SMALL_H = 23.0;       // the ink's height in a cell
	const BIG_H = 49.0;
	const PAGE_W = 546.0;       // the page, in pixels of letter art: 26 small letters wide
	const PAGE_H = 278.0;
	const HALF_CONE = 23.0;     // the page's half width as an angle (atan(273 * PX_AT_DIST / DIST), and a little)
	const TYPE_EVERY = 2;       // tics a letter
	const LOCK_EVERY = 2;       // tics between one digit locking and the next
	const HOLD = 35 * 4;
	const FADE_TICS = 12;

	int lastStart;              // the arrival already shown (its bigcard.start)
	int fadeAt;                  // the map tic the fade begins: the landing, less the fade
	int perTic;                 // letters typed a tic, so the typing fits the arrival
	int stage;                  // 0 looking, 1 typing, 2 the figures lock, 3 held, 4 fading, 5 done for this map
	int clock;
	bool skipMap, named;
	Array<Actor> glyphs;        // every letter, in the order they are typed
	Array<int> glyphBig;        // 1 for a big letter (the block takes its size)
	Array<int> glyphDigit;      // the true digit (48..57) of a figure's letter, 0 for any other
	Array<Actor> extras;        // the rule
	Actor block;                // the solid block at the typing's end
	int typed, locked, digits;
	Vector3 endPos;             // where the block rests when the last letter is in
	double unit;                // map units a pixel, here
	double faceAngle;
	Vector2 rvec;
	TranslationID redMap;
	bool redMade;

	bool Skipped()
	{
		if (!named)
		{
			named = true;
			String n = level.mapname.MakeUpper();
			skipMap = n.Left(5) == "RSQAR" || n == "RSQCLASS" || n == "TITLEMAP";
		}
		return skipMap;
	}

	override void WorldTick()
	{
		if (stage == 5) return;
		if (stage == 0)
		{
			if (level.maptime % CHECK_EVERY != 0) return;
			if (Skipped()) { stage = 5; return; }
			Look();
			return;
		}
		clock++;
		if (stage < 4 && level.maptime >= fadeAt) { stage = 4; clock = 0; }
		if (stage == 1) Typing();
		else if (stage == 2) Locking();
		else if (stage == 4) Fading();
	}

	// Is a Big Boss on its way? RSQ Miniboss answers by name; an older Miniboss answers -1 or 0 and nothing happens.
	void Look()
	{
		let it = ServiceIterator.Find("RSQMB_Service");
		Service sv = it ? it.Next() : null;
		if (!sv) return;
		int st = sv.GetInt("bigcard.start");
		if (st <= 0 || st == lastStart || level.maptime < st) return;
		int en = sv.GetInt("bigcard.end");
		lastStart = st;
		if (en - level.maptime < 40) return;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p]) continue;
			let mo = players[p].mo;
			if (!mo || players[p].health <= 0) continue;
			Show(mo, sv.GetString("bigcard.name"), sv.GetString("bigcard.kind"), sv.GetInt("bigcard.hp"), en);
			return;
		}
	}

	// how far a ray from the player's eye runs before a wall, measured along the middle line
	double Reach(Actor mo, double ang, double off, double eye, double want)
	{
		FLineTraceData d;
		double c = cos(off);
		mo.LineTrace(ang + off, want / c + 16, 0, TRF_THRUACTORS, eye, 0, 0, d);
		if (d.HitType == TRACE_HitNone) return want;
		return min(want, d.Distance * c - 12);
	}

	void Show(Actor mo, String tag, String kind, int hp, int en)
	{
		double ang = mo.angle;
		double eye = mo.player.viewz - mo.pos.z;
		double want = DIST;
		double d = Reach(mo, ang, 0, eye, want);
		d = min(d, Reach(mo, ang, HALF_CONE, eye, want));
		d = min(d, Reach(mo, ang, -HALF_CONE, eye, want));
		d = max(d, MIN_DIST);
		unit = PX_AT_DIST * d / DIST;
		faceAngle = ang + 180;
		rvec = (sin(ang), -cos(ang));
		Vector2 mid = mo.pos.xy + (cos(ang), sin(ang)) * d;
		// the floor and the ceiling there: the page is centred at eye height, and moved (or shrunk) to stand clear of both
		double f = -1e9, c = 1e9;
		for (int i = -1; i <= 1; i++)
		{
			Vector2 q = mid + rvec * (i * PAGE_W * 0.5 * unit);
			let s = level.PointInSector(q);
			f = max(f, s.floorplane.ZatPoint(q));
			c = min(c, s.ceilingplane.ZatPoint(q));
		}
		double room = c - f - 8;
		if (room > 8 && PAGE_H * unit > room) unit = room / PAGE_H;
		double half = PAGE_H * unit * 0.5;
		double cz = mo.player.viewz;
		if (room > 8) cz = clamp(cz, f + 4 + half, c - 4 - half);
		Vector3 top = (mid.x, mid.y, cz + half);

		if (tag == "") tag = "BIG BOSS";
		tag = tag.MakeUpper();
		kind = kind.MakeUpper();
		if (kind == "") kind = "BIG BOSS";
		if (kind.Length() > 22) kind = kind.Left(22);
		Color red = Color(255, 255, 80, 64);
		Color white = Color(255, 255, 255, 255);
		double numX = -12 * SMALL_ADV;      // the three figures start under the B of BE ATTITUDE
		Line(top, "WARNING", 0, 0, true, red, true);
		Rule(top, 56, 3);
		Line(top, "ENCOUNTERED AN ASSAILANT.", 0, 68, false, white, true);
		Line(top, tag, 0, 102, true, red, true);
		Line(top, "BE ATTITUDE FOR GAINS...", 0, 162, false, white, true);
		Line(top, String.Format("1:HP %d", max(0, hp)), numX, 196, false, white, false);
		Line(top, String.Format("2:%s", kind), numX, 224, false, white, false);
		Line(top, "3:WEAK POINT 3", numX, 252, false, white, false);
		block = Actor.Spawn("RSQAS_Glyph", top, NO_REPLACE);
		if (block)
		{
			block.angle = faceAngle;
			block.picnum = TexMan.CheckForTexture("RQAC00", TexMan.Type_Any);
		}
		stage = 1; clock = 0; typed = 0; locked = 0;
		fadeAt = en - FADE_TICS;
		perTic = max(1, int(ceil(glyphs.Size() / max(1.0, (fadeAt - level.maptime) * 0.45))));
		MoveBlock();
	}

	Vector3 At(Vector3 top, double x, double y)
	{
		return (top.x + rvec.x * x * unit, top.y + rvec.y * x * unit, top.z - y * unit);
	}

	// one line: centred on x (or starting at it), its cells' top y pixels down the page. A name too long for the page
	// is made narrower, not cut.
	void Line(Vector3 top, String txt, double x, double y, bool big, Color col, bool centred)
	{
		double adv = big ? BIG_ADV : SMALL_ADV;
		int n = txt.Length();
		double sc = 1.0;
		if (n * adv > PAGE_W) sc = PAGE_W / (n * adv);
		if (centred) x -= n * adv * sc * 0.5;
		bool isRed = col.g < 200;
		if (isRed && !redMade)
		{
			// the red letters are the white ones through a colour map (a stencil style would put them in the see-through
			// pass, where they sort badly against what stands behind)
			Translation t;
			t.colors[0] = 0;        // the art's clear pixels stay clear
			for (int i = 1; i < 256; i++) t.colors[i] = col;
			redMap = t.AddTranslation();
			redMade = true;
		}
		for (int i = 0; i < n; i++)
		{
			int ch = txt.ByteAt(i);
			if (ch > 32)
			{
				let tx = TexMan.CheckForTexture(String.Format("RQT%s%03d", big ? "B" : "S", ch), TexMan.Type_Any);
				if (tx.IsValid())
				{
					let g = Actor.Spawn("RSQAS_Glyph", At(top, x + i * adv * sc, y), NO_REPLACE);
					if (g)
					{
						g.angle = faceAngle; g.picnum = tx; g.scale = (unit * sc, unit);
						g.bInvisible = true;
						if (isRed) g.translation = redMap;
						glyphs.Push(g); glyphBig.Push(big ? 1 : 0);
						bool dg = !centred && i > 1 && ch >= 48 && ch <= 57;
						glyphDigit.Push(dg ? ch : 0);
						if (dg) digits++;
					}
				}
			}
		}
		endPos = At(top, x + n * adv * sc, y);
	}

	void Rule(Vector3 top, double y, double thick)
	{
		let g = Actor.Spawn("RSQAS_Glyph", At(top, -PAGE_W * 0.5, y), NO_REPLACE);
		if (!g) return;
		g.angle = faceAngle;
		g.picnum = TexMan.CheckForTexture("RQAC00", TexMan.Type_Any);
		g.scale = (PAGE_W * unit / 64.0, thick * unit / 16.0);
		extras.Push(g);
	}

	// the solid block stands where the next letter will land, as tall as that letter; at the end, after the last one
	void MoveBlock()
	{
		if (!block) return;
		bool big = false;
		Vector3 p = endPos;
		if (typed < glyphs.Size() && glyphs[typed]) { p = glyphs[typed].pos; big = glyphBig[typed] != 0; }
		double w = (big ? BIG_ADV : SMALL_ADV) * 0.72, h = big ? BIG_H : SMALL_H;
		block.SetOrigin(p, false);
		block.scale = (w * unit / 64.0, h * unit / 16.0);
	}

	void SetDigit(int i, int ch)
	{
		let tx = TexMan.CheckForTexture(String.Format("RQTS%03d", ch), TexMan.Type_Any);
		if (glyphs[i] && tx.IsValid()) glyphs[i].picnum = tx;
	}

	// the figures not yet locked race; the first `locked` of them are true
	void Race()
	{
		if (clock % 2 != 0) return;
		int seen = 0;
		for (int i = 0; i < typed && i < glyphs.Size(); i++)
		{
			if (glyphDigit[i] == 0) continue;
			if (seen >= locked) SetDigit(i, 48 + Random[rsqasbw](0, 9));
			seen++;
		}
	}

	void Typing()
	{
		for (int k = 0; k < perTic && typed < glyphs.Size(); k++)
		{
			if (glyphs[typed]) glyphs[typed].bInvisible = false;
			typed++;
		}
		MoveBlock();
		Race();
		if (typed >= glyphs.Size()) { stage = 2; clock = 0; }
	}

	void Locking()
	{
		if (clock % LOCK_EVERY == 0 && locked < digits)
		{
			int seen = 0;
			for (int i = 0; i < glyphs.Size(); i++)
			{
				if (glyphDigit[i] == 0) continue;
				if (seen == locked) { SetDigit(i, glyphDigit[i]); break; }
				seen++;
			}
			locked++;
		}
		Race();
		if (locked >= digits) { stage = 3; clock = 0; }
	}

	void Fade(Actor a, double al)
	{
		if (!a) return;
		a.A_SetRenderStyle(al, STYLE_Translucent);
	}

	void Fading()
	{
		double al = 1.0 - double(clock) / FADE_TICS;
		if (al > 0)
		{
			for (int i = 0; i < glyphs.Size(); i++) Fade(glyphs[i], al);
			for (int i = 0; i < extras.Size(); i++) Fade(extras[i], al);
			Fade(block, al);
			return;
		}
		for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i]) glyphs[i].Destroy();
		for (int i = 0; i < extras.Size(); i++) if (extras[i]) extras[i].Destroy();
		if (block) block.Destroy();
		glyphs.Clear(); glyphBig.Clear(); glyphDigit.Clear(); extras.Clear(); block = null;
		digits = 0;
		stage = 0;		// the next Big Boss gets its own
	}
}
