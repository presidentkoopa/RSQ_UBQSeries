// RSQ_ArcadeSystems -- THE MEMORY CARD (owner 2026-12-22 02:02: "mock us up a memory card we can have [float]ing in the
// break room a player can touch to save, with some fanfare and i'll find a sound"; his render 26).
//
// It floats on the stand's right side in the break room and turns to whoever is in the room, Doom's own marine in its window
// before a turning sunburst. SLAP IT (owner 03:28: "the player should be able to physically slap the card to spin in around,
// saving the game in a new slot without menus. the expression can be ouch face o[r] grinning face and the background behind
// the head can have some spin or life to it"):
//   the swing is what moves it: how fast the hand goes is how fast it spins, and the side it is hit on is the way it turns;
//   it is knocked the way the hand went and swings back. The save is asked for on the very tic of the slap, so whatever hitch
//   writing it costs is hidden in the blow.
//   OUCH as it spins, the sunburst red and racing; thin lines of light run in to its contacts; it comes round, he grins, and
//   SAVED types itself in over it, and the stage under that.
//   Slapped again before it is done it spins on, and does not save again. Every slap in a row leaves him worse off (the status
//   bar's five faces, down to the bloodiest); left alone he heals.
//   A slow hand only pushes it about. Without a headset: walk into it.
// (Its first fanfare had letters in six colours, squares flying everywhere and spun by itself: "looks like a casino game".)
//
// THE SAVE is the game's own (SavegameManager.DoSave, a ui call, so it is asked for by an interface event), a named one in a new
// slot every time, not an autosave: autosaves write over each other after four. They are numbered: MEMORY CARD 01, 02...
// LOADING one: handler.zs RSQAS_Loaded puts the run that was saved back on the run card, and the room is laid out again.
//
// SOUNDS (SNDINFO.txt): rsqas/cardslap the blow, rsqas/cardouch him, rsqas/cardsaved as SAVED comes up. Doom's own stand in.
class RSQAS_MemCard : RSQAS_CardGlyph       // models/rsqas/memcard.md3 (tools/arcade/memcard.py)
{
	Default { -WALLSPRITE }
}
class RSQAS_CardGlow : RSQAS_HoloPiece { Default { -WALLSPRITE Alpha 0; } }
class RSQAS_CardBack : RSQAS_CardGlyph { Default { -BRIGHT RenderStyle "Translucent"; Alpha 0; } }
class RSQAS_CardLight : PointLight { Default { +NOSAVEGAME } }

class RSQAS_MemCardRoom : EventHandler
{
	const X = 64.0; const Y = -92.0; const FLOOR = 48.0;    // on the stand (mkroom.py), to the right of where a player starts
	const HIGH = 33.0;          // its middle over the stand
	const WIDE = 11.0;          // a hand this near its middle, across, and TALL up or down, is on it
	const TALL = 13.0;
	const FAST = 1.25;          // a hand going this far in a tic (about 1.3 m a second) slaps it; slower, it pushes
	const CONTACTS = 8;
	const LINES = 24;           // three to a contact
	const POP = 26;             // tics from the slap to SAVED
	const REST = 116;           // and to the end of it all
	enum EPhase { AWAY, IDLE, SAVING };
	int phase, t0;
	bool armed;                 // (without a headset) he has stepped away since the last time
	double spun, rate;          // how far it is turned from facing him, and how fast it turns, degrees and degrees a tic
	Vector3 off, shove;         // how far it is knocked from its place, and going
	Vector3 was[4], was2[4];    // each hand against his feet, one and two tics ago
	Vector3 wasAt[4];           // and where it was in the room
	int felt[4], cool[4];       // the tic a hand was last read; tics before it can hit again
	int hurt, hurtAt;           // which of the five faces he has
	double burst;               // the sunburst's turn
	double lastAngle;
	double yaw;
	Actor card, face, glow, light, back, sun, pins;       // back: the dark behind SAVED
	Array<Actor> ring, bits, hint, word, small;
	RSQAS_Page page;

	override void WorldLoaded(WorldEvent e) { Forget(); }
	void Forget()
	{
		phase = AWAY; armed = true; page = null; card = face = glow = light = back = sun = pins = null; spun = rate = 0; off = shove = (0, 0, 0); hurt = 0; for (int i = 0; i < 4; i++) { felt[i] = -9; cool[i] = 0; }
		ring.Clear(); bits.Clear(); hint.Clear(); word.Clear(); small.Clear();
	}

	Actor Piece(String tex, class<Actor> cls = "RSQAS_CardGlyph")
	{
		let g = Actor.Spawn(cls, (X, Y, FLOOR + HIGH), NO_REPLACE);
		if (g && tex != "") g.picnum = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		return g;
	}

	void Stand()
	{
		card = Piece("", "RSQAS_MemCard");
		sun = Piece("graphics/rsqas/RQMSv00.png");
		face = Piece("RQST01");
		glow = Piece("graphics/rsqas/RQMGLOW.png", "RSQAS_CardGlow");
		pins = Piece("graphics/rsqas/RQMP8.png");
		for (int i = 0; i < 3; i++) ring.Push(Piece(String.Format("graphics/rsqas/RQMR%d.png", i), "RSQAS_HoloFlat"));
		for (int i = 0; i < LINES; i++) { let g = Piece(i % 3 ? "graphics/rsqas/RQHLO.png" : "graphics/rsqas/RQHLW.png", "RSQAS_HoloFlat"); if (g) g.bInvisible = true; bits.Push(g); }
		light = Actor.Spawn("RSQAS_CardLight", (X, Y, FLOOR + HIGH), NO_REPLACE);
		if (light) { light.args[0] = 255; light.args[1] = 80; light.args[2] = 130; light.args[3] = 44; }
		page = new("RSQAS_Page");
		page.size = 1; page.eye = 0; page.stretch = level.pixelstretch; page.mid = (X, Y, FLOOR); blow = -999; hurtAt = -999;
		Turn(270);
		page.Text("SLAP TO SAVE", "W", 0.17, -12 * 16 * 0.17 * 0.5, 15.5, 0, hint);
		phase = IDLE; armed = false;
		yaw = 270;
	}
	void Turn(double a) { page.facing = a; page.near = (cos(a), sin(a)); page.right = (-sin(a), cos(a)); }

	// a flat piece fixed to the card: across and up from its middle, `out` before it; the picture's own offsets are undone.
	// (The model is drawn with the engine's 1.2 taller pixels taken out, a sprite is not: heights on the card are over 1.2.)
	static void Fix(Actor g, Vector3 c, double a, double left, double top, double out_, double sx, double sy)
	{
		if (!g) return;
		Vector2 o = TexMan.GetScaledOffset(g.picnum);
		left += o.x * sx;
		g.scale = (sx, sy);
		g.angle = a;
		g.SetOrigin((c.xy + (-sin(a), cos(a)) * left + (cos(a), sin(a)) * out_, c.z + top / level.pixelstretch - o.y * sy), true);
	}
	// is this point on the card, or did it go through on the way from b?
	bool On(Vector3 p, Vector3 b) const
	{
		Vector3 c = (X, Y, FLOOR + HIGH) + off;
		for (int i = 0; i <= 4; i++)
		{
			Vector3 q = p + (b - p) * (i / 4.0) - c;
			if (q.xy.Length() < WIDE && abs(q.z) < TALL) return true;
		}
		return false;
	}

	// ONE HAND, every tic (0 main, 1 off; 2 is the rig's, which has no arms): where it is, where he stands, the way it points
	void Feel(int i, Vector3 at, Vector3 feet, double ang, double pit)
	{
		int t = level.maptime;
		Vector3 rel = at - feet;
		bool fresh = felt[i] == t - 1;                      // it was read last tic too: its going means something
		Vector3 v = fresh ? (rel - was2[i]) * 0.5 : (0, 0, 0);      // over two tics: a slow frame gives one of them nothing
		Vector3 from = fresh ? wasAt[i] : at;
		was2[i] = fresh ? was[i] : rel; was[i] = rel; wasAt[i] = at; felt[i] = t;
		if (cool[i] > 0) { cool[i]--; return; }
		double go = v.Length();
		if (go > 14) return;                                // tracking lost, or a snap turn
		// the hand itself, and the palm and fingers (or the gun) ahead of it
		Vector3 ahead = (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 7;
		Vector3 hit = at;
		if (!On(at, from)) { hit = at + ahead; if (!On(hit, from + ahead)) return; }
		if (go >= FAST) { Slap(hit, v); cool[i] = 9; return; }
		// a push
		Vector2 r = hit.xy - (X, Y);
		shove += v * 0.35;
		if (phase == IDLE) rate += (clamp((r.x * v.y - r.y * v.x) / max(36.0, r dot r) * 57.3, -9, 9) - rate) * 0.3;     // (the card goes with the hand)
	}

	// THE BLOW, at a point, going v a tic
	void Slap(Vector3 hit, Vector3 v)
	{
		if (phase == AWAY) return;
		Vector2 r = hit.xy - ((X, Y) + off.xy);
		double tq = r.x * v.y - r.y * v.x, go = v.Length();
		double way = abs(tq) > 0.4 ? (tq > 0 ? 1 : -1) : (Random[rsqasfx](0, 1) ? 1 : -1);        // dead in the middle: either way
		rate = clamp(rate + way * clamp(go * 13, 24, 46), -58.0, 58.0);
		shove += (clamp(v.x * 1.1, -4, 4), clamp(v.y * 1.1, -4, 4), clamp(v.z * 0.9, -3, 3));
		if (card)
		{
			card.A_StartSound("rsqas/cardslap", CHAN_AUTO, 0, clamp(0.55 + go * 0.12, 0.6, 1.0));
			card.A_StartSound("rsqas/cardouch", CHAN_VOICE);
		}
		blow = level.maptime;
		if (level.maptime - hurtAt < 35 * 12) hurt = min(4, hurt + 1);
		hurtAt = level.maptime;
		if (phase != IDLE) return;                          // it is still at it: spun on, not saved twice
		phase = SAVING; t0 = level.maptime;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_cardsave", h && h.run ? h.run.seed : 0, h && h.run ? h.run.row + 1 : 0);
	}
	int blow;                   // the tic of the last one

	override void WorldTick()
	{
		if (multiplayer) return;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (phase == AWAY)
		{
			if (!h || !h.inRoom || h.building || h.leaving || !h.run || !h.run.valid || h.run.state == RSQAS_Run.FINISHED || level.maptime < 14) return;
			Stand();                                        // (and laid out in this same tic, below: its pieces are never seen unplaced)
		}
		let mo = players[consoleplayer].mo;
		if (!mo || !card) return;
		int t = level.maptime, s = t - t0;
		// it turns to him, slowly, and never quite stands still
		double to = (mo.pos.xy - (X, Y)).Length() > 4 ? atan2(mo.pos.y - Y, mo.pos.x - X) : yaw;
		yaw += Actor.DeltaAngle(yaw, to) * 0.09;
		// THE HANDS
		if (mo.health > 0)
		{
			bool turned = abs(Actor.DeltaAngle(lastAngle, mo.angle)) > 6;            // (a snap turn swings the hands without a swing)
			lastAngle = mo.angle;
			if (mo.OverrideAttackPosDir)
			{
				if (!turned) { Feel(0, mo.AttackPos, mo.pos, mo.AttackAngle, mo.AttackPitch); Feel(1, mo.OffhandPos, mo.pos, mo.OffhandAngle, mo.OffhandPitch); }
			}
			else
			{
				bool by = (mo.pos.xy - (X, Y)).Length() < 30 && abs(mo.pos.z - FLOOR) < 24;
				if (!by) armed = true;
				else if (armed) { armed = false; Vector2 d = (cos(mo.angle + 60), sin(mo.angle + 60)); Slap((mo.pos.xy + d * 16, FLOOR + HIGH), (d.y * -2.4, d.x * 2.4, 0)); }
			}
			s = t - t0;
		}
		// how it moves: it spins on by itself, slower and slower, and when it is slow enough it comes round to face him
		spun += rate;
		rate *= 0.965;
		if (abs(rate) < 13)
		{
			double left = spun % 360; if (left > 180) left -= 360; if (left < -180) left += 360;
			if (rate * left < 0 || abs(left) < 60) { spun = left; rate = rate * 0.86 - left * 0.035; }      // (it does not turn back: it goes on to the front)
			else if (abs(rate) < 7) rate = rate < 0 ? -7 : 7;
			if (abs(spun) < 0.3 && abs(rate) < 0.3) spun = rate = 0;
		}
		off += shove; shove = shove * 0.80 - off * 0.09;
		double ox = off.Length(); if (ox > 11) off *= 11 / ox;
		if (hurt > 0 && t - hurtAt > 35 * 12) { hurt--; hurtAt += 35 * 4; }          // left alone he heals
		double quiet = clamp(1 - abs(rate) / 6.0, 0, 1);
		double sway = 9 * sin(t * 2.1) * quiet;
		if (phase == SAVING) sway *= clamp((s - REST + 24) / 24.0, 0, 1);
		double a = yaw + sway + spun;
		Vector3 c = (X, Y, FLOOR + HIGH + 1.3 * sin(t * 3.1)) + off;
		card.angle = a - 90; card.SetOrigin(c, true);       // (the model looks to its own left)
		// THE SUNBURST behind him turns, slowly; slapped, it goes red and races with the card
		double wild = clamp(1 - (t - blow - 14) / 30.0, 0, 1);
		burst += 0.22 + 0.9 * wild + abs(rate) * 0.02;
		sun.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQMS%s%02d.png", wild > 0 ? "r" : "v", int(burst) % 15), TexMan.Type_Any);
		Fix(sun, c, a, -13.5 * 0.5, 9.0, 0.62, 0.25, 0.25 / level.pixelstretch);
		// HIS FACE: Doom's own, as the status bar has it, as badly off as he has been slapped: OUCH until it has come round, then
		// the grin he has for a new gun; between slaps he looks about him
		int look = (t / 26) % 7;
		bool ouch = t - blow < 16 || (t - blow < 90 && abs(rate) > 3.5);
		String fn = ouch ? String.Format("RQOUCH%d", hurt) : phase == SAVING ? String.Format("RQEVL%d", hurt) : String.Format("RQST%d%d", hurt, look == 2 ? 0 : look == 5 ? 2 : 1);
		face.picnum = TexMan.CheckForTexture(fn, TexMan.Type_Any);
		double fk = 11.6 / level.pixelstretch / 31;
		Fix(face, c, a, -18 * fk, -2.5 + 32 * fk * level.pixelstretch, 0.82, fk, fk);       // (it stands on the window's lower edge)

		// the contacts
		int lit = phase != SAVING ? 0 : s < POP + 4 ? clamp((s - 9) / 2, 0, CONTACTS) : clamp((REST - 2 - s) / 2, 0, CONTACTS);
		if (pins)
		{
			pins.bInvisible = lit <= 0;
			if (lit > 0) pins.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQMP%d.png", lit), TexMan.Type_Any);
			Fix(pins, c, a, -14 * 0.5, -9.0, 1.5, 0.25, 0.25 / level.pixelstretch);
		}
		// the rings: lying under it, breathing one after the other; at the save they climb through it, and lie down again
		for (int i = 0; i < 3; i++)
		{
			if (!ring[i]) continue;
			double wide = 11 + i * 4.2, z = 1.0 + i * 0.3, al = 0.55 + 0.25 * sin(t * 3.1 - i * 60);
			if (phase == SAVING)
			{
				double u = s / 22.0;
				if (i == 0 && u < 1) { wide = 11 + 74 * (1 - (1 - u) ** 2); al = 1.0 - u * u; }
				else if (i == 0) al *= clamp((u - 1) * 1.6, 0, 1);
			}
			ring[i].alpha = al;
			ring[i].scale = (wide / (0.86 * 128), wide / (0.86 * 128));
			ring[i].SetOrigin((X, Y, FLOOR + z), false);
		}
		// the light on it
		double hot = clamp(1 - (t - blow - 2) / 26.0, 0, 1) ** 2;
		if (glow)
		{
			Vector2 behind = (-cos(yaw), -sin(yaw)) * 5;
			glow.alpha = hot * 0.95; glow.bInvisible = hot <= 0;
			glow.scale = ((20 + 12 * hot) / 32, (24 + 12 * hot) / 32);
			glow.SetOrigin((c.xy + behind, c.z), true);
		}
		if (light) { light.args[1] = int(80 + 130 * hot); light.args[2] = int(130 + 10 * hot); light.args[3] = int(44 + 70 * hot); }
		if (phase == IDLE || s < POP) Turn(yaw);
		for (int i = 0; i < hint.Size(); i++)
		{
			if (!hint[i]) continue;
			hint[i].bInvisible = phase == SAVING;
			hint[i].angle = page.facing;
			int col = i < 4 ? i : i < 6 ? i + 1 : i + 2;       // (SLAP TO SAVE: its spaces have no piece)
			hint[i].SetOrigin(page.At((col - 6) * 16 * 0.17, 15.5, 4), true);
		}
		if (phase != SAVING) return;

		// THE DATA: three thin lines of light to each contact, straight in along the floor, one contact after the other
		for (int i = 0; i < LINES; i++)
		{
			let g = bits[i];
			if (!g) continue;
			int p = i / 3;
			double u = clamp((s - 5 - p * 2.0) / 7.0, 0, 1);
			g.bInvisible = s >= POP || u <= 0 || u >= 1;
			if (g.bInvisible) continue;
			Vector2 ps = TexMan.GetScaledSize(g.picnum);
			double w = yaw + 180 + (p - 3.5) * 22 + (i % 3 - 1) * 5, far = 96 * (1 - u) + 5, lng = 46 * (1 - u) + 6;
			g.angle = w - 90;
			g.scale = (1.3 / ps.x, lng / ps.y);
			g.SetOrigin((X + cos(w) * far, Y + sin(w) * far, FLOOR + 1.2), false);
		}
		if (s == POP)
		{
			card.A_StartSound("rsqas/cardsaved", CHAN_AUTO);
			page.Text("SAVED", "G", 0.32, -5 * 32 * 0.32 * 0.5, 60, 5, word);
			for (int i = 0; i < word.Size(); i++) word[i].bInvisible = true;
			if (h && h.run) { page.Text(String.Format("STAGE %d/%d", h.run.row + 1, RSQAS_Run.ROWS), "W", 0.22, -9 * 16 * 0.22 * 0.5, 47, 5, small); for (int i = 0; i < small.Size(); i++) small[i].bInvisible = true; }
		}
		if (s == POP)
		{
			back = Piece("graphics/rsqas/RQHBACK.png", "RSQAS_CardBack");
			if (back) { back.angle = page.facing; back.scale = (84.0 / 64, 42.0 / 40); back.SetOrigin(page.At(-42, 72, -7), false); }
		}
		if (back) back.alpha = 0.8 * clamp((s - POP) / 8.0, 0, 1) * clamp((REST - s) / 14.0, 0, 1);
		// SAVED types itself in, as every board in this room does, and the stage after it; both leave the way they came
		for (int i = 0; i < word.Size(); i++) if (word[i]) word[i].bInvisible = s < POP + 6 + i * 3 || s >= REST - 16 + i * 2;
		for (int i = 0; i < small.Size(); i++) if (small[i]) small[i].bInvisible = s < POP + 26 + i || s >= REST - 16 + i;
		if (s >= REST)
		{
			for (int i = 0; i < word.Size(); i++) if (word[i]) word[i].Destroy();
			for (int i = 0; i < small.Size(); i++) if (small[i]) small[i].Destroy();
			if (back) back.Destroy();
			word.Clear(); small.Clear();
			phase = IDLE;
		}
	}

	// THE SAVE ITSELF, on the ui side
	override void InterfaceProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "rsqas_cardsave")) return;
		let m = SavegameManager.GetManager();
		if (!m) return;
		m.ReadSaveStrings();
		int no = 1;
		for (int i = 0; i < m.SavegameCount(); i++)
		{
			let n = m.GetSavegame(i);
			if (n && n.SaveTitle.Left(12) == "MEMORY CARD ") no = max(no, n.SaveTitle.Mid(12, 3).ToInt(10) + 1);
		}
		m.DoSave(0, String.Format("MEMORY CARD %02d  STAGE %d/%d  SEED %06d", no, e.Args[1], RSQAS_Run.ROWS, e.Args[0]));      // (0: always a new file)
		Console.Printf("RSQAS memory card: save %02d, stage %d", no, e.Args[1]);
	}
}
