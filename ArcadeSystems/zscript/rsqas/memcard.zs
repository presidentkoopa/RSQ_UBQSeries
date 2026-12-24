// RSQ_ArcadeSystems -- THE MEMORY CARD (owner 2026-12-22 02:02: "mock us up a memory card we can have [float]ing in the
// break room a player can touch to save, with some fanfare and i'll find a sound"; his render 26).
//
// It floats on the stand's right side in the break room and turns to whoever is in the room, Doom's own marine in its window
// before a turning sunburst. SLAP IT (owner 03:28: "the player should be able to physically slap the card to spin in around,
// saving the game in a new slot without menus. the expression can be ouch face o[r] grinning face and the background behind
// the head can have some spin or life to it"):
//   the swing is what moves it: how fast the hand goes is how fast it spins, and the side it is hit on is the way it turns;
//   it is knocked the way the hand went and swings back.
//   THE FIRST SLAP OPENS EIGHT SAVE SLOTS beside it (owner 2026-12-23 12:50; slots.zs), A SECOND SAVES at once, into the first empty one or the one last used.
//   A save is asked for on the very tic of the blow, so whatever hitch writing it costs is hidden in it.
//   HE IS ALWAYS HAPPY (owner 2026-12-23 06:56: "the smackable memroy card needs to always be happy not bloody"): he grins, however often and however hard.
//   It spins, the sunburst races; thin lines of light run in to its contacts; it comes round, and
//   SAVED types itself in over it, and the stage under that.
//   Slapped again before it is done it spins on, and does not save again.
//   A slow hand only pushes it about. Without a headset: walk into it.
// (Its first fanfare had letters in six colours, squares flying everywhere and spun by itself: "looks like a casino game".)
//
// THE SAVE is the game's own (SavegameManager.DoSave, a ui call, so it is asked for by an interface event), a named one, one file a slot, written over in
// place. Its title carries the slot's number and what the board shows of it (slots.zs RSQAS_SlotRec). The ones made before there were slots, a new file each,
// have a shorter title: they are left alone, and the title's MEMORY CARD row (the engine's own load screen) still has them all.
// LOADING one: handler.zs RSQAS_Loaded puts the run that was saved back on the run card, and the room is laid out again.
//
// SOUNDS (SNDINFO.txt): rsqas/cardslap the blow, rsqas/cardsaved as SAVED comes up. Doom's own stand in.
class RSQAS_MemCard : RSQAS_CardGlyph       // models/rsqas/memcard.md3 (tools/arcade/memcard.py)
{
	Default { -WALLSPRITE }
}
class RSQAS_CardGlow : RSQAS_HoloPiece { Default { -WALLSPRITE Alpha 0; } }
class RSQAS_CardBack : RSQAS_CardGlyph { Default { -BRIGHT RenderStyle "Translucent"; Alpha 0; } }
class RSQAS_CardLight : PointLight { Default { +NOSAVEGAME } }

class RSQAS_MemCardRoom : EventHandler
{
	transient RSQAS_Handler roomH;      // found once, not every tic on every map (code read 2026-12-23)
	const X = 64.0; const Y = -92.0; const FLOOR = 0.0;     // on the room's floor (mkroom.py), to the right of where a player starts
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
	double burst;               // the sunburst's turn
	double lastAngle;
	double yaw;
	Actor card, face, glow, light, back, sun, pins;       // back: the dark behind SAVED
	Array<Actor> ring, bits, word, small;
	RSQAS_Page page;
	RSQAS_SlotBoard slots;      // the eight slots, while they are open

	override void WorldLoaded(WorldEvent e) { Forget(); }
	void Forget()
	{
		phase = AWAY; armed = true; page = null; card = face = glow = light = back = sun = pins = null; spun = rate = 0; off = shove = (0, 0, 0); for (int i = 0; i < 4; i++) { felt[i] = -9; cool[i] = 0; }
		ring.Clear(); bits.Clear(); word.Clear(); small.Clear();
		if (slots) slots.Close();               // (a room loaded from a save: the board was open when it was made)
		slots = null;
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
		page.size = 1; page.eye = 0; page.stretch = level.pixelstretch; page.mid = (X, Y, FLOOR); blow = -999;
		Turn(270);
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
		let hd = RSQAS_ToyHands.Now();                      // CROSS-2, TABLE-X1 (code read 2026-12-24): no slap out of a menu, a load, a turn or his own steps
		bool fresh = felt[i] == t - 1 && !(hd && hd.calm > 0);      // it was read last tic too: its going means something
		Vector3 v = fresh ? (rel - was2[i]) * 0.5 : (0, 0, 0);      // over two tics: a slow frame gives one of them nothing
		if (hd) v = hd.Steady(v);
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
			card.A_StartSound("rsqas/cardslap", CHAN_AUTO, 0, clamp(0.55 + go * 0.12, 0.6, 1.0));
		blow = level.maptime;
		if (phase != IDLE) return;                          // it is still at it: spun on, not saved twice
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		if (!slots)
		{
			slots = RSQAS_SlotBoard.Open(self, (X, Y), mo);
			Look();
			return;
		}
		if (!slots.known || level.maptime - slots.born < RSQAS_SlotBoard.DEAF || slots.loading) return;
		int s = slots.First();
		if (s) SaveTo(s);
	}
	int blow;                   // the tic of the last one

	// the saves are looked through (the ui does it, and sends each of ours back: NetworkProcess)
	void Look() { EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_slots"); }
	// the slot used last, 0 none yet
	static int Last() { let cv = CVar.FindCVar("rsqas_slot"); return cv ? cv.GetInt() : 0; }

	// INTO THIS SLOT, with what its picture will be: the toughest monster of the map won last (of the first one before any is), in its strength's color
	void SaveTo(int slot)
	{
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (phase != IDLE || !h || !h.run || !h.run.valid) return;
		phase = SAVING; t0 = level.maptime;
		let run = h.run;
		int r = clamp(run.row - 1, 0, RSQAS_Run.ROWS - 1), c = run.row > 0 ? run.path[r] : 0;
		let d = RSQAS_MapData.Read(run.maps[RSQAS_Run.Index(r, clamp(c, 0, r))], RSQAS_RoomArt.SkillBit(), true);
		let mo = players[consoleplayer].mo;
		int rank = Ask("RSQMB_Service", "rank", mo), score = Ask("RS_ScoreService", "score", mo), lives = Ask("RS_ScoreService", "lives", mo);
		if (score < 0) score = run.tScore;
		let cv = CVar.FindCVar("rsqas_slot");
		if (cv) cv.SetInt(slot);
		EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_cardsave:" .. RSQAS_SlotRec.Title(slot, run, rank, lives, score, RSQAS_Poster.Toughest(d), RSQAS_Poster.Tier(d.health), RSQAS_SlotRec.RoomMark()), slot);       // (ROUTE-8: with the room's mark)
		if (slots) { slots.sel = slot; slots.busyAt = level.maptime; }
	}
	// another mod's own number, asked by name: -1 when it is not loaded
	static int Ask(String who, String what, Actor mo)
	{
		let it = ServiceIterator.Find(who);
		Service s = it ? it.Next() : null;
		return s ? s.GetInt(what, "", 0, 0, mo) : -1;
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!slots || e.IsManual || multiplayer) return;
		if (e.Name ~== "rsqas_slotsbegin") slots.Forget();
		else if (e.Name.Left(11) == "rsqas_slot:") slots.Found(e.Args[0], e.Name.Mid(11), e.Args[1] != 0);
		else if (e.Name ~== "rsqas_slotsend") slots.Draw();
	}

	override void WorldTick()
	{
		if (multiplayer) return;
		if (!roomH) roomH = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		let h = roomH;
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
				if (!turned) { Feel(0, mo.AttackPos, mo.pos, mo.AttackAngle + 90, -mo.AttackPitch); Feel(1, mo.OffhandPos, mo.pos, mo.OffhandAngle + 90, -mo.OffhandPitch); }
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
		double quiet = clamp(1 - abs(rate) / 6.0, 0, 1);
		double sway = 9 * sin(t * 2.1) * quiet;
		if (phase == SAVING) sway *= clamp((s - REST + 24) / 24.0, 0, 1);
		double a = yaw + sway + spun;
		Vector3 c = (X, Y, FLOOR + HIGH + 1.3 * sin(t * 3.1)) + off;
		card.angle = a - 90; card.SetOrigin(c, true);       // (the model looks to its own left)
		// THE SUNBURST behind him turns, slowly; slapped, it races with the card
		double wild = clamp(1 - (t - blow - 14) / 30.0, 0, 1);
		burst += 0.22 + 0.9 * wild + abs(rate) * 0.02;
		sun.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQMSv%02d.png", int(burst) % 15), TexMan.Type_Any);
		Fix(sun, c, a, -13.5 * 0.5, 9.0, 0.62, 0.25, 0.25 / level.pixelstretch);
		// HIS FACE: Doom's own, the grin he has for a new gun
		String fn = "RQEVL0";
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
		if (slots)
		{
			let ty = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));       // (its hands are read before this, once a tic)
			if ((h && h.leaving) || mo.health <= 0 || !slots.Step(ty ? ty.hands : null, mo)) { slots.Close(); slots = null; }
			s = t - t0;                                                 // (a slot may have been saved into just now)
		}
		if (phase == IDLE || s < POP) Turn(yaw);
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
			if (slots) Look();                                          // the file is written: the board shows it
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

	// THE SAVES THEMSELVES, on the ui side
	ui static int Find1(SavegameManager m, int slot)        // where this slot's file is in the engine's list, -1 it has none
	{
		for (int i = 0; i < m.SavegameCount(); i++) { let n = m.GetSavegame(i); if (n && !n.bNoDelete && RSQAS_SlotRec.SlotOf(n.SaveTitle) == slot) return i; }
		return -1;
	}
	override void InterfaceProcess(ConsoleEvent e)
	{
		if (e.IsManual || e.Name.Left(10) != "rsqas_slot" && e.Name.Left(10) != "rsqas_card") return;
		let m = SavegameManager.GetManager();
		if (!m) return;
		if (e.Name ~== "rsqas_slots")
		{
			m.ReadSaveStrings();
			EventHandler.SendNetworkEvent("rsqas_slotsbegin");
			for (int s = 1; s <= RSQAS_SlotBoard.SLOTS; s++)
			{
				int at = Find1(m, s);
				if (at < 0) continue;
				let n = m.GetSavegame(at);
				EventHandler.SendNetworkEvent("rsqas_slot:" .. n.SaveTitle, s, n.bOldVersion || n.bMissingWads);
			}
			EventHandler.SendNetworkEvent("rsqas_slotsend");
		}
		else if (e.Name.Left(15) == "rsqas_cardsave:")
		{
			m.ReadSaveStrings();
			// (the first in the engine's list always means a new file: its own line for that is put there, as its save menu does, and taken away again)
			m.InsertNewSaveNode();
			int at = Find1(m, e.Args[0]);
			m.DoSave(max(0, at), e.Name.Mid(15));
			m.RemoveNewSaveNode();
			if (at > 0) Console.Printf("RSQAS memory card: slot %d written over", e.Args[0]); else Console.Printf("RSQAS memory card: slot %d, a new file", e.Args[0]);
		}
		else if (e.Name ~== "rsqas_cardload")
		{
			m.ReadSaveStrings();
			int at = Find1(m, e.Args[0]);
			if (at < 0) return;
			let n = m.GetSavegame(at);
			if (n.bOldVersion || n.bMissingWads) return;
			Console.Printf("RSQAS memory card: slot %d is loaded", e.Args[0]);
			m.LoadSavegame(at);
		}
	}
}
