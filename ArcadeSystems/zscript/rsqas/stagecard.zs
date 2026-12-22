// RSQ_ArcadeSystems -- THE STAGE CARD.
//
// When a route map begins, three lines stand in the air in front of where the player starts:
//     STAGE:n                 the big thin letters; n is the map's place in the route, 1 to 5 (digit after the colon, no
//     ---------------         space, as on the Radiant Silvergun disc), and one white line under it
//     THE MAP'S NAME          the small thin letters
//     MAP07  ENEMY 104        the map's lump and how many monsters it holds, smaller
// The letters type in, one every 2 tics, a solid block riding the end; the card holds about 4 seconds and is then
// taken away, all at once. NOTHING BLINKS, nothing fades or flashes, the camera is never touched.
//
// IN THE WORLD, NOT ON THE HUD (the overlay is unreliable in VR): a letter is an actor (RSQAS_Glyph's kind: a wall
// sprite at full brightness that touches nothing), placed once from the player's start position and facing. The card
// stays where it was put; it does not follow the head. If a wall, floor or ceiling is nearer than the card, the card is
// pulled in and shrunk by the same amount, so it fills the same part of the view at any distance.
//
// Only on a route map: the run's card is valid, says PLAYING, and names this map (the test RSQAS_Handler.WorldLoaded
// makes). The run is read through RSQAS_Run and nothing else; nothing is written. Monsters, gold, XP and Rank are not
// touched: the monster count is read from level.total_monsters.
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
	const FIT_W = 180.0;        // the widest a line may be (at DIST): a longer line is drawn smaller
	const BIG_S = 0.45;         // STAGE:n, the big letters (cell 45 x 57, advance 42)
	const NAME_S = 0.42;        // the map's name, the small letters (cell 22 x 27, advance 21)
	const INFO_S = 0.30;        // the lump and the count
	const AMBER = 0xFFB000;
	const RED = 0xFF3020;

	bool want;                  // this map's load may show a card (not a loaded save, not a hub map come back to)
	bool placed;
	Array<Actor> glyphs;        // every piece of the card, for taking it away
	Array<Actor> typing;        // the letters not yet shown, in order
	Array<double> curW, curH;   // the block's size at each of them (map units)
	Actor cursor, rule;
	int ruleAfter;              // the line is shown when this many letters are left to type
	int holdLeft;
	Vector2 origin, right;      // the card's middle on the map, and the way its lines run
	double eyeZ, faceAngle, fit;
	TextureID block;

	override void WorldLoaded(WorldEvent e)
	{
		want = !e.IsSaveGame && !e.IsReopen;
		placed = false;
	}

	// a line of the thin letters, centred, its top `top` above the eye; from letter `split` on it is coloured `c2`
	// (colour 0 is the art's own white). Returns the line's width.
	double Line(String txt, bool big, double scale, double top, Color c1, int split = 0x7FFFFFFF, Color c2 = 0)
	{
		txt = txt.MakeUpper();
		int n = txt.Length();
		if (n <= 0) return 0;
		double adv = big ? 42 : 21;
		if (n * adv * scale > FIT_W) scale = FIT_W / (n * adv);
		scale *= fit;
		double w = n * adv * scale;
		double x = -w * 0.5;
		for (int i = 0; i < n; i++)
		{
			int ch = txt.ByteAt(i);
			TextureID t = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQT%s%03d.png", big ? "B" : "S", ch), TexMan.Type_Any);
			if (ch > 32 && t.IsValid())
			{
				let g = Actor.Spawn("RSQAS_CardGlyph", (origin + right * x, eyeZ + top * fit), NO_REPLACE);
				if (g)
				{
					g.angle = faceAngle; g.picnum = t; g.scale = (scale, scale); g.bInvisible = true;
					Color c = i >= split ? c2 : c1;
					if (c != 0) { g.A_SetRenderStyle(1.0, STYLE_Stencil); g.SetShade(c); }
					glyphs.Push(g); typing.Push(g);
					curW.Push((big ? 38 : 18) * scale); curH.Push((big ? 49 : 23) * scale);
				}
			}
			x += adv * scale;
		}
		return w;
	}

	void Place(PlayerPawn mo)
	{
		let run = RSQAS_Run.Load();
		if (!run.valid || run.state != RSQAS_Run.PLAYING || !(run.Current() ~== level.MapName)) return;

		double eye = mo.player ? mo.player.viewheight : 41.0;
		double a = mo.angle;
		String lump = level.MapName; lump = lump.MakeUpper();
		String info = String.Format("%s  ENEMY %d", lump, level.total_monsters);
		String stage = String.Format("STAGE:%d", run.row + 1);
		// HOW MUCH ROOM IS THERE? First straight ahead: a wall nearer than the card pulls the card in, and it shrinks by
		// the same amount (it fills the same part of the view). Then the card's four corners: if one of them would be in
		// a wall, a floor or a ceiling (a wall beside the player, a low ceiling), the card is made smaller, and brought
		// nearer so that it does not become small in the view too, until all four are in the open.
		double halfW = 0.5 * max(stage.Length() * 42 * BIG_S, max(min(level.LevelName.Length() * 21 * NAME_S, FIT_W), min(info.Length() * 21 * INFO_S, FIT_W))) + 3;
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
				double up = (i > 1 ? -28.0 : 32.0) * fit;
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

		double w1 = Line(stage, true, BIG_S, 30, 0);
		ruleAfter = -1;
		int n1 = typing.Size();
		double w2 = Line(level.LevelName, false, NAME_S, -4, 0);
		double w3 = Line(info, false, INFO_S, -20, AMBER, lump.Length() + 8, RED);
		ruleAfter = typing.Size() - n1;
		// the one white line, under STAGE:n, as wide as the widest line
		double w = max(w1, max(w2, w3));
		rule = Actor.Spawn("RSQAS_CardGlyph", (origin - right * w * 0.5, eyeZ + 2.5 * fit), NO_REPLACE);
		if (rule)
		{
			rule.angle = faceAngle; rule.picnum = block; rule.scale = (w / 18.0, 1.1 * fit / 28.0); rule.bInvisible = true;
			glyphs.Push(rule);
		}
		placed = true;
		holdLeft = HOLD_TICS;
		Console.Printf("RSQAS stage card: STAGE:%d \"%s\" %s, %d letters, %d units ahead at %d%% size", run.row + 1, level.LevelName, info, typing.Size(), int(away), int(fit * 100));
	}

	void TakeAway()
	{
		for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i]) glyphs[i].Destroy();
		glyphs.Clear(); typing.Clear(); curW.Clear(); curH.Clear();
		if (cursor) cursor.Destroy();
		cursor = null; rule = null;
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
		if (typing.Size() > 0)
		{
			if ((level.maptime % TYPE_TICS) == 0)
			{
				if (typing[0]) typing[0].bInvisible = false;
				typing.Delete(0); curW.Delete(0); curH.Delete(0);
				if (rule && typing.Size() <= ruleAfter) rule.bInvisible = false;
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
