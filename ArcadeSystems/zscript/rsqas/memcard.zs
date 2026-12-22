// RSQ_ArcadeSystems -- THE MEMORY CARD (owner 2026-12-22 02:02: "mock us up a memory card we can have [float]ing in the
// break room a player can touch to save, with some fanfare and i'll find a sound"; his render 26).
//
// It floats on the stand's right side in the break room and turns to whoever is in the room, Doom's own marine looking out
// of its window. Touch it with either hand (without a headset: walk up against it) and it saves:
//   0.0 s   squares of light fly in out of the room, into its contacts, which light one after another
//   0.75 s  the save; he grins; the card hops and spins twice; three rings climb through it; the squares burst out of it;
//           S A V E D lands letter by letter over it, and the stage under that
//   4 s     it is as it was, and can be touched again once the hand has left it
// Nothing blinks: every light swells and goes.
//
// THE SAVE is the game's own (SavegameManager.DoSave, a ui call, so it is asked for by an interface event), a named one, not
// an autosave: autosaves write over each other after four. A run keeps one save: touching the card again writes over
// the save with the same seed. It is in the MEMORY CARD list with every other save.
// LOADING one: handler.zs WorldLoaded puts the run that was saved back on the run card, and the room is laid out again.
//
// SOUNDS (SNDINFO.txt): rsqas/cardtouch as it is touched, rsqas/cardsaved as it saves. Doom's own stand in for them.
class RSQAS_MemCard : RSQAS_CardGlyph       // models/rsqas/memcard.md3 (tools/arcade/memcard.py)
{
	Default { -WALLSPRITE }
}
class RSQAS_CardGlow : RSQAS_HoloPiece { Default { -WALLSPRITE Alpha 0; } }
class RSQAS_CardLight : PointLight { Default { +NOSAVEGAME } }

class RSQAS_MemCardRoom : EventHandler
{
	const X = 64.0; const Y = -92.0; const FLOOR = 48.0;    // on the stand (mkroom.py), to the right of where a player starts
	const HIGH = 33.0;          // its middle over the stand
	const REACH = 12.5;         // a hand this near its middle, across, and 15 up or down, touches it
	const PINS = 8;
	const SQUARES = 64;
	const POP = 26;             // tics from the touch to the save
	const REST = 142;           // and to the end of it all
	enum EPhase { AWAY, IDLE, SAVING };
	int phase, t0;
	bool armed;                 // the hand has been away since the last save
	double yaw;
	Actor card, face, glow, light;
	Array<Actor> pin, ring, bits, hint, word, small;
	Array<double> bx, by, bz, vx, vy, vz;
	RSQAS_Page page;

	static double Dice(int i, int k) { double v = sin(i * 127.1 + k * 311.7) * 43758.5453; return v - floor(v); }

	override void WorldLoaded(WorldEvent e) { Forget(); }
	void Forget()
	{
		phase = AWAY; armed = true; page = null; card = face = glow = light = null;
		pin.Clear(); ring.Clear(); bits.Clear(); hint.Clear(); word.Clear(); small.Clear();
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
		face = Piece("STFST01");
		glow = Piece("graphics/rsqas/RQMGLOW.png", "RSQAS_CardGlow");
		for (int i = 0; i < PINS; i++) { let g = Piece("graphics/rsqas/RQHLY.png"); if (g) { g.bInvisible = true; } pin.Push(g); }
		for (int i = 0; i < 3; i++) ring.Push(Piece(String.Format("graphics/rsqas/RQMR%d.png", i), "RSQAS_HoloFlat"));
		static const String hue[] = { "R", "O", "Y", "G", "C", "W" };
		for (int i = 0; i < SQUARES; i++) { let g = Piece(String.Format("graphics/rsqas/RQHL%s.png", hue[i % 6])); if (g) g.bInvisible = true; bits.Push(g); bx.Push(0); by.Push(0); bz.Push(0); vx.Push(0); vy.Push(0); vz.Push(0); }
		light = Actor.Spawn("RSQAS_CardLight", (X, Y, FLOOR + HIGH), NO_REPLACE);
		if (light) { light.args[0] = 255; light.args[1] = 80; light.args[2] = 130; light.args[3] = 44; }
		page = new("RSQAS_Page");
		page.size = 1; page.eye = 0; page.stretch = level.pixelstretch; page.mid = (X, Y, FLOOR);
		Turn(270);
		page.Text("TOUCH TO SAVE", "W", 0.17, -13 * 16 * 0.17 * 0.5, 15.5, 0, hint);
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
	// is this point on the card?
	bool On(Vector3 p) const
	{
		return (p.xy - (X, Y)).Length() < REACH && abs(p.z - (FLOOR + HIGH)) < 15;
	}
	bool Touched(PlayerPawn mo) const
	{
		if (mo.OverrideAttackPosDir) return On(mo.AttackPos) || On(mo.OffhandPos);
		return (mo.pos.xy - (X, Y)).Length() < 30 && abs(mo.pos.z - FLOOR) < 24;
	}

	// it is being touched (public: the rig has no hands)
	void Begin()
	{
		if (phase != IDLE) return;
		phase = SAVING; t0 = level.maptime; armed = false;
		if (card) card.A_StartSound("rsqas/cardtouch", CHAN_AUTO);
		for (int i = 0; i < SQUARES; i++)
		{
			double a = 360 * Dice(i, 1), r = 46 + 60 * Dice(i, 2);
			bx[i] = X + cos(a) * r; by[i] = Y + sin(a) * r; bz[i] = FLOOR + 6 + 74 * Dice(i, 3);
		}
	}

	override void WorldTick()
	{
		if (multiplayer) return;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (phase == AWAY)
		{
			if (h && h.inRoom && !h.building && !h.leaving && h.run && h.run.valid && h.run.state != RSQAS_Run.FINISHED && level.maptime >= 14) Stand();
			return;
		}
		let mo = players[consoleplayer].mo;
		if (!mo || !card) return;
		int t = level.maptime, s = t - t0;
		// it turns to him, slowly, and never quite stands still
		double to = (mo.pos.xy - (X, Y)).Length() > 4 ? atan2(mo.pos.y - Y, mo.pos.x - X) : yaw;
		if (phase == IDLE) yaw += Actor.DeltaAngle(yaw, to) * 0.09;
		double sway = 9 * sin(t * 2.1), hop = 0, spin = 0;
		bool grin = false;
		if (phase == SAVING && s >= POP)
		{
			double u = clamp((s - POP) / 46.0, 0, 1);
			spin = 720 * (1 - (1 - u) ** 3);
			hop = 7 * sin(180 * clamp((s - POP) / 30.0, 0, 1));
			grin = true;
			sway *= clamp((s - POP - 46) / 30.0, 0, 1);
		}
		double a = yaw + sway + spin;
		Vector3 c = (X, Y, FLOOR + HIGH + 1.3 * sin(t * 3.1) + hop);
		if (phase == SAVING && s < POP) c.z += 0.5 * sin(s * 97) * s / POP;       // it hums as it fills
		card.angle = a - 90; card.SetOrigin(c, true);       // (the model looks to its own left)
		// HIS FACE: Doom's own, as the status bar has it: he looks about, and he grins as he does over a new gun
		int look = (t / 26) % 7;
		face.picnum = TexMan.CheckForTexture(grin ? "STFEVL0" : phase == SAVING ? "STFST01" : look == 2 ? "STFST00" : look == 5 ? "STFST02" : "STFST01", TexMan.Type_Any);
		Vector2 fs = TexMan.GetScaledSize(face.picnum);
		double fk = 11.2 / level.pixelstretch / max(1.0, fs.y);
		Fix(face, c, a, -fs.x * fk * 0.5, 8.72, 0.75, fk, fk);       // (it stands on the window's lower edge)

		if (phase == IDLE)
		{
			bool on = Touched(mo) && mo.health > 0;
			if (!on) armed = true;
			else if (armed && (!h || !h.leaving)) { Begin(); s = 0; }
		}
		// the contacts
		for (int i = 0; i < PINS; i++)
		{
			if (!pin[i]) continue;
			double on = phase != SAVING ? 0 : s < POP ? clamp((s - 5 - i * 2.4) / 3.0, 0, 1) : clamp((REST - 16 - i * 2 - s) / 8.0, 0, 1);
			pin[i].bInvisible = on <= 0;
			if (on <= 0) continue;
			Vector2 ps = TexMan.GetScaledSize(pin[i].picnum);
			Fix(pin[i], c, a, -8.5 + 1.5 + i * 1.75, -9.0, 1.45, 1.5 / ps.x, 2.5 * on / level.pixelstretch / ps.y);
		}
		// the rings: lying under it, breathing one after the other; at the save they climb through it, and lie down again
		for (int i = 0; i < 3; i++)
		{
			if (!ring[i]) continue;
			double wide = 11 + i * 4.2, z = 1.0 + i * 0.3, al = 0.55 + 0.25 * sin(t * 3.1 - i * 60);
			if (phase == SAVING && s >= POP)
			{
				double u = (s - POP - i * 7) / 40.0;
				if (u > 0 && u < 1) { z += 62 * (1 - (1 - u) ** 2); wide = 13 + 10 * sin(180 * u) + i * 2; al = 1.0 - u ** 3; }
				else if (u >= 1) al *= clamp((u - 1) * 1.6, 0, 1);
			}
			ring[i].alpha = al;
			ring[i].scale = (wide / (0.86 * 128), wide / (0.86 * 128));
			ring[i].SetOrigin((X, Y, FLOOR + z), z > 2.2);
		}
		// the light on it
		double hot = phase != SAVING ? 0 : s < POP ? 0.35 * s / POP : clamp(1 - (s - POP - 8) / 40.0, 0, 1) * (0.35 + 0.65 * clamp((s - POP) / 6.0, 0, 1));
		if (glow)
		{
			Vector2 behind = (-cos(yaw), -sin(yaw)) * 5;
			glow.alpha = hot * 0.95; glow.bInvisible = hot <= 0;
			glow.scale = ((34 + 26 * hot) / 32, (34 + 26 * hot) / 32);
			glow.SetOrigin((c.xy + behind, c.z), true);
		}
		if (light) { light.args[1] = int(80 + 130 * hot); light.args[2] = int(130 + 10 * hot); light.args[3] = int(44 + 70 * hot); }
		Turn(phase == IDLE ? yaw : page.facing);
		for (int i = 0; i < hint.Size(); i++)
		{
			if (!hint[i]) continue;
			hint[i].bInvisible = phase == SAVING;
			hint[i].angle = page.facing;
			int col = i < 5 ? i : i < 7 ? i + 1 : i + 2;       // (TOUCH TO SAVE: its spaces have no piece)
			hint[i].SetOrigin(page.At((col - 6.5) * 16 * 0.17, 15.5, 4), true);
		}
		if (phase != SAVING) return;

		// THE SQUARES: in, and at the save out again
		for (int i = 0; i < SQUARES; i++)
		{
			let g = bits[i];
			if (!g) continue;
			Vector2 ps = TexMan.GetScaledSize(g.picnum);
			double sz = 0.9 + 0.9 * Dice(i, 5);
			if (s < POP)
			{
				int p = i % PINS;
				double u = clamp((s - (i / PINS) * 1.1 - p * 0.9) / 13.0, 0, 1);
				g.bInvisible = u <= 0 || u >= 1;
				Vector3 from = (bx[i], by[i], bz[i] + 10 * sin(180 * u));
				Vector3 pt = (c.xy + (-sin(a), cos(a)) * (-7 + p * 1.75) + (cos(a), sin(a)) * 1.4, c.z - 8.6);
				Vector3 at = from + (pt - from) * (u * u);
				g.angle = yaw; g.scale = (sz / ps.x, sz / level.pixelstretch / ps.y);
				g.SetOrigin(at, u > 0.09);
				continue;
			}
			if (s == POP)
			{
				double w = 360.0 * i / SQUARES + 20 * Dice(i, 6), f = 0.7 + 1.9 * Dice(i, 7);
				bx[i] = X; by[i] = Y; bz[i] = c.z;
				vx[i] = cos(w) * f; vy[i] = sin(w) * f; vz[i] = 2.6 + 2.4 * Dice(i, 8);
			}
			int age = s - POP;
			bx[i] += vx[i]; by[i] += vy[i]; bz[i] += vz[i]; vz[i] -= 0.16;
			if (bz[i] < FLOOR + 0.5 && vz[i] < 0) { bz[i] = FLOOR + 0.5; vz[i] *= -0.4; vx[i] *= 0.6; vy[i] *= 0.6; }
			double k = sz * 1.25 * clamp((74 + 24 * Dice(i, 9) - age) / 18.0, 0, 1);
			g.bInvisible = k <= 0;
			g.angle = yaw; g.scale = (k / ps.x, k / level.pixelstretch / ps.y);
			g.SetOrigin((bx[i], by[i], bz[i]), age > 0);
		}
		if (s == POP)
		{
			card.A_StartSound("rsqas/cardsaved", CHAN_AUTO);
			EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_cardsave", h && h.run ? h.run.seed : 0, h && h.run ? h.run.row + 1 : 0);
			static const String hues[] = { "H", "I", "J", "K", "L" };
			String w = "SAVED";
			for (int i = 0; i < 5; i++) { let g = Piece(String.Format("graphics/rsqas/RQC%s%03d.png", hues[i], w.ByteAt(i))); if (g) g.bInvisible = true; word.Push(g); }
			if (h && h.run) { page.Text(String.Format("STAGE %d/%d", h.run.row + 1, RSQAS_Run.ROWS), "W", 0.25, -9 * 16 * 0.25 * 0.5, 0, 4, small); for (int i = 0; i < small.Size(); i++) small[i].bInvisible = true; }
		}
		// S A V E D: each letter drops in large and lands; at the end they go up, one after another
		for (int i = 0; i < word.Size(); i++)
		{
			if (!word[i]) continue;
			double u = clamp((s - POP - 9 - i * 4) / 7.0, 0, 1), q = clamp((s - REST + 34 - i * 3) / 14.0, 0, 1);
			word[i].bInvisible = u <= 0 || q >= 1;
			double k = 0.36 * (1 + 1.4 * (1 - u) ** 2) * (1 + 0.16 * sin(180 * clamp((s - POP - 16 - i * 4) / 9.0, 0, 1))) * (1 - q);
			Vector2 ps = TexMan.GetScaledSize(word[i].picnum);
			double z = 63 + 1.2 * sin(t * 6 - i * 40) + 26 * (1 - u) ** 2 + 16 * q * q;
			word[i].angle = page.facing; word[i].scale = (k, k);
			word[i].SetOrigin(page.At((i - 2) * 12.0 - ps.x * k * 0.5, z + ps.y * k * 0.5, 5), u > 0.15);
		}
		for (int i = 0; i < small.Size(); i++) if (small[i]) small[i].bInvisible = s < POP + 36 || s > REST - 30;
		for (int i = 0; i < small.Size(); i++) if (small[i] && s == POP + 36) small[i].SetOrigin(small[i].pos + (0, 0, 54), false);
		if (s >= REST)
		{
			for (int i = 0; i < word.Size(); i++) if (word[i]) word[i].Destroy();
			for (int i = 0; i < small.Size(); i++) if (small[i]) small[i].Destroy();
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
		String run = String.Format("SEED %06d", e.Args[0]);
		m.ReadSaveStrings();
		m.InsertNewSaveNode();                              // slot 0 is always a new file: with this in it, every save has another number
		int slot = 0;
		for (int i = 1; i < m.SavegameCount(); i++)
		{
			let n = m.GetSavegame(i);
			if (n && n.SaveTitle.Left(11) == "MEMORY CARD" && n.SaveTitle.IndexOf(run) >= 0) { slot = i; break; }
		}
		m.DoSave(slot, String.Format("MEMORY CARD  STAGE %d/%d  %s", e.Args[1], RSQAS_Run.ROWS, run));
		m.RemoveNewSaveNode();
		Console.Printf("RSQAS memory card: stage %d, %s, %s", e.Args[1], run, slot ? "over this run's own save" : "a new save");
	}
}
