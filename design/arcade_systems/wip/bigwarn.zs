// RSQ_ArcadeSystems -- THE BIG BOSS CARD. Big Bosses only (owner 2026-12-21 20:47), and it IS the Big Boss's arrival
// (owner 21:36: "Replace the card"): RSQ Miniboss holds a Big Boss's landing back for its arrival card's length with the
// world slowed and dark (Miniboss bigcard.zs). While this pack is loaded Miniboss does not draw its own card (it finds
// RSQAS_BigWarnService by name) and this handler stands the card in the world in front of the player for those same
// tics, from what Miniboss answers by name: RSQMB_Service "bigcard.start", "bigcard.end", "bigcard.hp" and GetString
// "bigcard.name", "bigcard.class". Nothing links: without RSQ Miniboss, or with one older than those requests, nothing
// is shown and Miniboss's own card plays as before.
//
// THE LOOK IS THE OWNER'S RENDER 13 (owner 21:43: the renders are the look): a hazard tape with WARNING running along
// it, BIG BOSS in the chunky letters, the monster's own sprite large before a sunburst, its name in the big letters
// in six hues, one line of figures. It types in to fit the arrival, holds, and is gone as the boss lands. Nothing
// blinks; the camera and the monster are not touched. It shares the stage card's pieces (stagecard.zs).

// Its being loaded is the sign RSQ Miniboss looks for.
class RSQAS_BigWarnService : Service {}

class RSQAS_BigWarn : RSQAS_StageCard
{
	const CHECK_EVERY = 4;
	int lastStart;              // the arrival already shown (its bigcard.start)
	int goAt;                   // the map tic it is taken away: the landing
	int perTic;                 // letters typed a tic, so the typing fits the arrival

	override void WorldLoaded(WorldEvent e) { want = false; placed = false; }

	void Look()
	{
		String m = level.MapName;
		if (m.Left(5) ~== "RSQAR" || m ~== "RSQCLASS" || m ~== "TITLEMAP") return;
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
			Stand(mo, sv.GetString("bigcard.name"), sv.GetString("bigcard.class"), sv.GetInt("bigcard.hp"), en);
			return;
		}
	}

	void Stand(PlayerPawn mo, String tag, String cls, int hp, int en)
	{
		double eye = mo.player ? mo.player.viewheight : 41.0;
		double a = mo.angle;
		FLineTraceData d;
		double ahead = DIST;
		if (mo.LineTrace(a, DIST + CLEAR, 0, TRF_THRUACTORS, eye, 0, 0, d) && d.HitType != TRACE_HitNone) ahead = max(d.Distance - CLEAR, 24.0);
		fit = ahead / DIST;
		faceAngle = a + 180;
		right = (cos(a - 90), sin(a - 90));
		origin = mo.pos.xy + (cos(a), sin(a)) * ahead;
		eyeZ = mo.pos.z + eye;
		block = TexMan.CheckForTexture("graphics/rsqas/RQAW127.png", TexMan.Type_Any);
		if (tag == "") tag = "BIG BOSS";

		tapeSpan = 0;
		Tape(74, "WARNING   BIG BOSS   ", -1);
		// the sunburst, and the monster before it: its own first sprite, stood on the sunburst's floor
		Slab("graphics/rsqas/RQCSUN.png", -72, 58, 144, 76, 256, 160);
		class<Actor> c = cls;
		if (c)
		{
			let def = GetDefaultByType(c);
			TextureID t; bool flip; Vector2 sc;
			if (def && def.SpawnState) [t, flip, sc] = def.SpawnState.GetSpriteTexture(1);
			if (t.IsValid())
			{
				Vector2 sz = TexMan.GetScaledSize(t);
				double k = min(60.0 / max(1.0, sz.y), 120.0 / max(1.0, sz.x)) * fit;
				Vector2 at = origin - (cos(a), sin(a)) * (2.0 * fit);      // a touch nearer than the sunburst
				let g = Actor.Spawn("RSQAS_CardGlyph", (at, eyeZ - 12 * fit), NO_REPLACE);
				if (g) { g.angle = faceAngle; g.picnum = t; g.scale = (k, k); glyphs.Push(g); }
			}
		}
		// BIG BOSS stands on the sunburst's top edge, a little nearer than it
		Vector2 keep = origin;
		origin = keep - (cos(a), sin(a)) * (3.0 * fit);
		Line("BIG BOSS", "G", 0.40, 56);
		origin = keep;
		Line(tag, "N", 0.66, -22);
		Line(String.Format("HP %d.  WEAK POINT 3.", max(0, hp)), "W", 0.46, -46);
		RunTapes();
		goAt = en;
		perTic = max(1, int(ceil(typing.Size() / max(1.0, (en - level.maptime) * 0.4))));
		placed = true;
	}

	override void WorldTick()
	{
		if (!placed)
		{
			if (level.maptime % CHECK_EVERY == 0) Look();
			return;
		}
		if (level.maptime >= goAt) { TakeAway(); return; }
		RunTapes();
		for (int k = 0; k < perTic && typing.Size() > 0; k++)
		{
			if (typing[0]) typing[0].bInvisible = false;
			typing.Delete(0); curW.Delete(0); curH.Delete(0);
		}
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
	}
}
