// RSQ_ArcadeSystems -- THE END OF A ROUTE: THE TALLY, THEN THE RANKING. What a real machine does when the game is won
// (the arcade research, design/arcade_systems: no poster and no slogan; a tally that counts up line by line, then the
// player's name going onto a ranking table; Radiant Silvergun's own table has the columns RANK NAME SCORE ROUTE).
// In the route room, when the fifth map is won (handler.zs sets FINISHED): it stands in the world in front of the
// player, in the series' chunky letters (stagecard.zs's pieces).
//   THE TALLY     ROUTE CLEAR; STAGE 5/5; ENEMY (killed over the five maps); TIME (played, minutes:seconds); CONTINUE
//                 (falls); SCORE. The lines come one after another; each one's figures race and lock from the left.
//   THE SCORE     RSQ Score's running total when RSQ Score is loaded (asked by name). Without it: the enemies killed.
//   THE RANKING   after the tally has stood a few seconds: the best five routes (run.zs Ranking, kept in the config),
//                 this one in yellow if it made the table. NAME is the first three letters of the player's name.
//                 ROUTE is how many maps he beat, and the highest color.
//   THE STAFF ROLL after the ranking (staffroll.zs), as arcade machines do. Any button ends it.
// Nothing blinks; the camera is not touched. The room leaves for the title when the staff roll is over (handler.zs WorldTick).
class RSQAS_Tally : RSQAS_StageCard
{
	const LINE_EVERY = 18;      // tics between one tally line starting and the next
	const LOCK_EVERY = 3;       // tics between one figure locking and the next
	const TALLY_HOLD = 35 * 4;  // the finished tally stands this long before the ranking
	Array<String> rows;         // the tally's lines, in order
	Array<Actor> digG;          // every figure on show that has not locked yet...
	Array<int> digCh;           // ...and what it locks to
	int clock, shown, phase;    // phase 0 not up, 1 the tally, 2 the ranking, 3 the staff roll, 4 all of it is over
	RSQAS_Roll roll;
	int lockedAt;
	int place;                  // this route's place on the table, -1 not on it
	RSQAS_Run fin;

	override void WorldLoaded(WorldEvent e) { want = false; placed = false; phase = 0; roll = null; }

	static String Initials(PlayerInfo p)
	{
		String own = RSQAS_Pass.Signed(); if (own != "") return own;          // the three letters he signs with; without them, his name in the game's options
		String n = p.GetUserName(); n = n.MakeUpper();
		String o = "";
		for (int i = 0; i < n.Length() && o.Length() < 3; i++) { int c = n.ByteAt(i); if (c >= 65 && c <= 90) o.AppendCharacter(c); }
		while (o.Length() < 3) o.AppendCharacter(65);
		return o;
	}

	// WHERE IT STANDS: on the room's own boards (tools/arcade/mkroom.py: the wall at y 256, the boards from x -196 to
	// 196), facing the stand, on a black sheet of its own so the boards' words do not show through. The room is ours and
	// every copy of it is the same, so the place is fixed and does not depend on where the player stands.
	void Stand(PlayerPawn mo)
	{
		double a = 90;
		fit = 1.5;
		faceAngle = a + 180;
		right = (cos(a - 90), sin(a - 90));
		origin = (0, 252);
		eyeZ = 97;
		block = TexMan.CheckForTexture("graphics/rsqas/RQAW127.png", TexMan.Type_Any);
		Slab("textures/rsqas/RQAC10.png", -120, 74, 240, 112, 64, 16);
		origin = (0, 249);
	}

	// one line of the tally or the table: every letter shown at once, its figures racing until they lock
	void Row(String txt, String font, double scale, double top)
	{
		int before = glyphs.Size();
		Line(txt, font, scale, top);
		int g = before;
		txt = txt.MakeUpper();
		for (int i = 0; i < txt.Length() && g < glyphs.Size(); i++)
		{
			int ch = txt.ByteAt(i);
			if (ch <= 32) continue;
			if (glyphs[g]) glyphs[g].bInvisible = false;
			if (ch >= 48 && ch <= 57 && font != "G") { digG.Push(glyphs[g]); digCh.Push(ch); digFont.Push(font); }
			g++;
		}
		typing.Clear(); curW.Clear(); curH.Clear();
	}
	Array<String> digFont;

	void Figures()
	{
		if (digG.Size() == 0) return;
		if (clock - lockedAt >= LOCK_EVERY)
		{
			lockedAt = clock;
			if (digG[0]) digG[0].picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", digFont[0], digCh[0]), TexMan.Type_Any);
			digG.Delete(0); digCh.Delete(0); digFont.Delete(0);
		}
		if (clock % 2) return;
		for (int i = 0; i < digG.Size(); i++)
			if (digG[i]) digG[i].picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", digFont[i], 48 + Random[rsqastl](0, 9)), TexMan.Type_Any);
	}

	void Wipe()
	{
		for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i]) glyphs[i].Destroy();
		glyphs.Clear(); typing.Clear(); curW.Clear(); curH.Clear(); digG.Clear(); digCh.Clear(); digFont.Clear();
		tapeG.Clear(); tapeX.Clear(); tapeZ.Clear(); tapeDir.Clear(); tapeSpan = 0;
	}

	void StartTally(PlayerPawn mo, RSQAS_Run run)
	{
		fin = run;
		Stand(mo);
		int score = run.tScore > 0 ? run.tScore : run.tKills;
		int secs = run.tTics / 35;
		rows.Clear();
		rows.Push(String.Format("STAGE    %7s", String.Format("%d/%d", run.Beaten(), run.Beaten())));
		rows.Push(String.Format("ENEMY    %7d", run.tKills));
		rows.Push(String.Format("TIME     %7s", String.Format("%d:%02d", secs / 60, secs % 60)));
		rows.Push(String.Format("CONTINUE %7d", run.tCont));
		rows.Push(String.Format("SCORE    %7d", score));
		place = multiplayer ? -1 : RSQAS_Run.Rank(Initials(mo.player), score, run.seed, run.Beaten(), run.top);
		CVar.SaveConfig();                                  // ROUTE-4 (code read 2026-12-24): the finished route and its place on the table are on the disk now, not only when the game is closed
		Tape(70, String.Format("ROUTE CLEAR   SEED %06d   ", run.seed), -1);
		Row("ROUTE CLEAR", "G", 0.62, 54);
		RunTapes();
		placed = true; phase = 1; clock = 0; shown = 0; lockedAt = 0;
		Console.Printf("RSQAS tally: enemy %d, time %d s, continue %d, score %d, place %d", run.tKills, secs, run.tCont, score, place);
	}

	void StartRanking()
	{
		Wipe();
		Stand(null);
		Array<String> n; Array<int> sc, sd, g, k;
		RSQAS_Run.Ranking(n, sc, sd, g, k);
		Tape(70, "RANKING   ", -1);
		Row("RANKING", "G", 0.62, 54);
		Row("RANK NAME   SCORE ROUTE    ", "A", 0.44, 28);
		for (int i = 0; i < n.Size(); i++)
			Row(String.Format("%d    %s %8d %s", i + 1, n[i], sc[i], RSQAS_Run.Reached(g[i], k[i])), i == place ? "Y" : "W", 0.44, 17 - i * 10);
		// the table's figures are true at once: it is a record, not a count
		for (int i = 0; i < digG.Size(); i++)
			if (digG[i]) digG[i].picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQC%s%03d.png", digFont[i], digCh[i]), TexMan.Type_Any);
		digG.Clear(); digCh.Clear(); digFont.Clear();
		RunTapes();
		phase = 2;
	}

	// THE STAFF ROLL. The handler asks for it when the ranking has stood its time, and leaves for the title once this says it is over.
	bool RollOver()
	{
		if (phase == 1 || phase == 2) { roll = RSQAS_Roll.Begin(); phase = roll ? 3 : 4; }
		return phase != 3;
	}
	// ANY BUTTON ENDS IT, but not what only moves, turns or touches: the sticks, the wheel, a thumb on its rest, a movement key.
	ui static bool IsButton(int k)
	{
		if (k >= InputEvent.Key_JoyAxis1Plus && k <= InputEvent.Key_JoyAxis8Minus) return false;
		if (k == InputEvent.Key_MWheelUp || k == InputEvent.Key_MWheelDown || k == InputEvent.Key_MWheelLeft || k == InputEvent.Key_MWheelRight) return false;
		if (k >= InputEvent.Key_Joy5 && k <= InputEvent.Key_Joy8) return false;
		String b = Bindings.GetBinding(k);
		b = b.MakeLower();
		static const String no[] = { "+forward", "+back", "+moveleft", "+moveright", "+left", "+right", "+lookup", "+lookdown", "+strafe", "+mlook", "toggleconsole", "screenshot" };
		for (int i = 0; i < 12; i++) if (b == no[i]) return false;
		return true;
	}
	override bool InputProcess(InputEvent e)
	{
		if (phase != 3 || e.Type != InputEvent.Type_KeyDown || !IsButton(e.KeyScan)) return false;
		EventHandler.SendNetworkEvent("rsqas_rollskip");
		return true;
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		if (phase == 3 && e.Name ~== "rsqas_rollskip") { phase = 4; Console.Printf("RSQAS staff roll: a button ends it"); }
	}

	// ROUTE-X1, ROUTE-11 (code read 2026-12-24): A SAVED GAME LOADED (handler.zs RSQAS_Loaded), one made while the tally or the ranking stood. Its pictures are in
	// no save and the room draws a new route: what stood here is over (it went on counting, over the new route's boards, for the whole visit)
	void Again()
	{
		Wipe();
		if (roll) roll.Wipe();
		roll = null; phase = 0;
	}

	override void WorldTick()
	{
		if (phase == 3)
		{
			// (a game saved in the middle and loaded: the pictures are not in it, and the room draws a new route)
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (!h || !h.run || h.run.state != RSQAS_Run.FINISHED) { roll.Wipe(); roll = null; phase = 0; return; }
			if (roll.t == RSQAS_Roll.DARK) Wipe();
			if (!roll.Step()) { phase = 4; Console.Printf("RSQAS staff roll: over after %d s", roll.t / 35); }
			return;
		}
		if (phase == 4) return;
		if (phase == 0)
		{
			if (level.maptime < 12 || level.maptime % 4) return;             // (he may stop at any moment of a visit: handler.zs Finish)
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			// ROUTE-X1, ROUTE-11 (code read 2026-12-24): not while a new route is being drawn. Until that is done the run is still the finished one of last time:
			// with forty maps or more to read its tally came up over the new route's boards, and it took a second place on the ranking
			if (!h || !h.inRoom || h.building || !h.run || !h.run.valid || h.run.state != RSQAS_Run.FINISHED) return;
			for (int p = 0; p < MAXPLAYERS; p++)
				if (playeringame[p] && players[p].mo) { StartTally(players[p].mo, h.run); return; }
			return;
		}
		clock++;
		RunTapes();
		if (phase == 1)
		{
			if (shown < rows.Size() && clock >= (shown + 1) * LINE_EVERY)
			{
				Row(rows[shown], shown == rows.Size() - 1 ? "Y" : "W", 0.52, 30 - shown * 11);
				shown++;
			}
			Figures();
			if (shown >= rows.Size() && digG.Size() == 0)
			{
				if (lockedAt >= 0) { lockedAt = -clock; }               // (the hold starts now)
				else if (clock + lockedAt >= TALLY_HOLD) StartRanking();
			}
		}
	}
}
