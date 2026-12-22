// RSQAS_BossWarn -- THE BOSS WARNING. The first time a player comes within sight of a boss-class monster on a map (any
// monster with +BOSS: the Cyberdemon and the Spider Mastermind have it), Radiant Silvergun's warning is written in the
// air between the two, in the disc's own words:
//
//        WARNING                    big, red
//   -------------------             one white rule
//   ENCOUNTERED AN ASSAILANT.       small
//        CYBERDEMON                 big: the monster's own name (GetTag)
//   BE ATTITUDE FOR GAINS...        small
//   1:HP 4000                       small: its health,
//   2:RANGE 512                     how far it stands (map units),
//   3:ENEMY 17                      monsters still alive on the map
//
// It is IN THE WORLD (the headset's overlay is unreliable): one actor a letter (RSQAS_Glyph, handler.zs), the thin
// letters of the main menu (RQTSnnn small, RQTBnnn big). Placed once, about 200 units out on the line to the boss,
// pulled in and shrunk by the same measure if a wall is nearer, so it always fills the same part of the view; it does
// not follow the head. Letters land one every 2 tics behind a solid block; the figures race and lock digit by digit;
// it holds 4 seconds and fades. Nothing blinks, nothing shakes, the game is not paused and the monster is not touched.
// Once a map, the first boss only. Not in the route's rooms, the class room or the title map.
// Play scope only, and decided from play data only (the players in the game, in order: never consoleplayer).
class RSQAS_BossWarn : EventHandler
{
	const CHECK_EVERY = 8;      // tics between two looks for a boss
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
	const LOCK_EVERY = 5;       // tics between one digit locking and the next
	const HOLD = 35 * 4;
	const FADE_TICS = 12;

	Array<Actor> bosses;        // every boss-class monster the map has made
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

	override void WorldThingSpawned(WorldEvent e)
	{
		let t = e.thing;
		if (!t || stage == 5 || !t.bIsMonster || !t.bBoss) return;
		if (bosses.Find(t) == bosses.Size()) bosses.Push(t);
	}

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
			if (level.maptime % CHECK_EVERY != 0 || bosses.Size() == 0) return;
			if (Skipped()) { stage = 5; bosses.Clear(); return; }
			Look();
			return;
		}
		clock++;
		if (stage == 1) Typing();
		else if (stage == 2) Locking();
		else if (stage == 3) { if (clock >= HOLD) { stage = 4; clock = 0; } }
		else if (stage == 4) Fading();
	}

	void Look()
	{
		for (int b = bosses.Size() - 1; b >= 0; b--)
		{
			let m = bosses[b];
			if (!m || m.health <= 0) { bosses.Delete(b); continue; }
			if (m.bFriendly || m.bDormant) continue;
			for (int p = 0; p < MAXPLAYERS; p++)
			{
				if (!playeringame[p]) continue;
				let mo = players[p].mo;
				if (!mo || players[p].health <= 0) continue;
				if (mo.Distance2D(m) > SEE_RANGE) continue;
				if (abs(Actor.DeltaAngle(mo.angle, mo.AngleTo(m))) > SEE_CONE) continue;
				if (!mo.CheckSight(m)) continue;
				Show(mo, m);
				bosses.Clear();
				return;
			}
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

	void Show(Actor mo, Actor boss)
	{
		double ang = mo.AngleTo(boss);
		double eye = mo.player.viewz - mo.pos.z;
		double want = min(DIST, mo.Distance2D(boss) * 0.6);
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

		String tag = boss.GetTag();
		if (tag == "") tag = boss.GetClassName();
		tag = tag.MakeUpper();
		int remain = max(0, level.total_monsters - level.killed_monsters);
		Color red = Color(255, 255, 80, 64);
		Color white = Color(255, 255, 255, 255);
		double numX = -12 * SMALL_ADV;      // the three figures start under the B of BE ATTITUDE
		Line(top, "WARNING", 0, 0, true, red, true);
		Rule(top, 56, 3);
		Line(top, "ENCOUNTERED AN ASSAILANT.", 0, 68, false, white, true);
		Line(top, tag, 0, 102, true, red, true);
		Line(top, "BE ATTITUDE FOR GAINS...", 0, 162, false, white, true);
		Line(top, String.Format("1:HP %d", max(0, boss.health)), numX, 196, false, white, false);
		Line(top, String.Format("2:RANGE %d", int(mo.Distance2D(boss))), numX, 224, false, white, false);
		Line(top, String.Format("3:ENEMY %d", remain), numX, 252, false, white, false);
		block = Actor.Spawn("RSQAS_Glyph", top, NO_REPLACE);
		if (block)
		{
			block.angle = faceAngle;
			block.picnum = TexMan.CheckForTexture("RQAC00", TexMan.Type_Any);
		}
		stage = 1; clock = 0; typed = 0; locked = 0;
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
		if (clock % TYPE_EVERY == 0 && typed < glyphs.Size())
		{
			if (glyphs[typed]) glyphs[typed].bInvisible = false;
			typed++;
			MoveBlock();
		}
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
		stage = 5;
	}
}
