// RSQ_ArcadeSystems -- THE STAFF ROLL FROM THE TITLE (owner 2026-12-22 22:53: "take radio off of title, put Staff Roll on there").
//
// The same roll that follows a finished route (staffroll.zs), drawn flat on the menu's page: the same list (STAFFROLL.txt), the same
// pictures, the same timing. There it is made of actors standing over the room's pit; a menu can have none, and the title map has no
// pit, so here every piece is drawn. Lengths are that page's own units (HALF, PITCH, BAND_H...): X() and U turn them into the menu's.
// Any button ends it.
class RSQAS_RollPic ui
{
	RSQAS_RollKind kind;
	String dir, face;
	TextureID pic;
	double x, lift, size;
	bool flip;
	int seed;

	static RSQAS_RollPic Make(RSQAS_RollKind k, String color, int seed)
	{
		let m = new("RSQAS_RollPic");
		m.kind = k; m.seed = seed;
		m.dir = String.Format("graphics/rsqas/roll/%s_%s/", k.sprite.MakeLower(), color.MakeLower());
		m.Show("f", 0, k.walk);
		int w, h; [w, h] = TexMan.GetSize(m.pic);
		m.size = min(20.5 / max(1, h), 27.0 / max(1, w));
		m.lift = k.air ? 2.5 : 0;
		return m;
	}
	void Show(String set, int n, String frames)
	{
		String f = set .. frames.Mid(n % int(frames.Length()), 1).MakeLower();
		if (f == face) return;
		face = f;
		TextureID t = TexMan.CheckForTexture(dir .. f .. ".png", TexMan.Type_Any);
		if (t.IsValid()) pic = t;
	}
	void Walk(int t) { Show("f", t / 4, kind.walk); }
	void March(int t, bool toRight) { flip = toRight; Show("s", t / 3, kind.walk); }
	void Turn(bool toRight) { flip = toRight; Show("t", 0, kind.walk); }
	double Bob(int t) { return kind.air ? 1.2 * sin((t + seed * 37) * 6) : 0; }
}

// one band: the numbers RSQAS_RollBand.Make works out, kept as lines instead of letters
class RSQAS_RollRow ui
{
	RSQAS_RollCredit c;
	RSQAS_RollPic mon;
	Array<String> names;
	double left, wide, home, start, wordX, wordZ, adv, step, whatAdv;
	int row, age, dead, turned, seed, come;
	bool right;
}

class RSQAS_RollMenu : RSQAS_MainMenu
{
	const U = PW / (RSQAS_Roll.HALF * 2);           // one of the page's units, in the menu's
	const V = U * RSQAS_Roll.TALL;                  // and upward
	const HEAD = 150.0;                             // the title's strip
	const FALL = 80.0;                              // a band this near the strip loses its monster
	const FOOT = RSQAS_Roll.BAND_H;                 // bands start this far under the page

	Array<RSQAS_RollCredit> cred;
	Array<RSQAS_RollKind> kinds;
	Array<RSQAS_RollRow> rows;
	Array<RSQAS_RollPic> cast; Array<int> castRow, castSlot;
	Array<String> tile;
	RSQAS_RollPic vile;
	int t, nextRow, rowCount, stopped;
	double scroll, last;

	override void Init(Menu parent, ListMenuDescriptor desc)
	{
		Super.Init(parent, desc);
		boot = false;
		RSQAS_Roll.ReadList(cred, kinds);
		rowCount = cred.Size() ? cred[cred.Size() - 1].row + 1 : 0;
		last = rowCount * RSQAS_Roll.PITCH + 71 + 2 * RSQAS_Roll.SHELF + 40;
	}

	override bool MenuEvent(int mkey, bool fromcontroller)
	{
		if (demo) return Wake();
		if (mkey == MKEY_Enter || mkey == MKEY_Back) { MenuSound("rsqas/pass_move2"); Close(); }
		return true;
	}

	// ---- how high a line stands over the page's foot
	double LineZ(RSQAS_RollRow b) { return scroll - b.row * RSQAS_Roll.PITCH - FOOT; }
	double ShelfZ(int r) { return scroll - last + 30 + (2 - r) * RSQAS_Roll.SHELF; }
	double TopZ() { return (PH - HEAD) / V; }

	void NewRow(int n, int row, int side)
	{
		let b = new("RSQAS_RollRow");
		let c = cred[n];
		b.c = c; b.row = row; b.seed = n; b.right = side > 0;
		b.wide = c.whole ? RSQAS_Roll.HALF * 2 : RSQAS_Roll.BAND_W;
		b.left = side < 0 ? -RSQAS_Roll.HALF : side > 0 ? RSQAS_Roll.HALF - b.wide : -b.wide * 0.5;
		b.home = b.left + 14;
		b.wordX = b.left + 30;
		double room = b.wide - 33;
		b.come = b.right ? RSQAS_Roll.HAUL : RSQAS_Roll.STEPIN;
		b.whatAdv = min(4.5, room / max(1, int(c.what.Length())));
		for (int l = 1; l <= 3; l++)
		{
			Array<String> w;
			int most = RSQAS_RollBand.Wrap(c.who, l, w);
			double a = min(l == 1 ? 8.4 : l == 2 ? 5.8 : 4.6, room / max(1, most));
			if (a > b.adv + 0.01) { b.adv = a; b.names.Copy(w); }
		}
		double tall = b.adv / RSQAS_Roll.TALL, gap = b.names.Size() > 2 ? 0.7 : 1.2;
		b.wordZ = 8.6 + (tall * b.names.Size() + gap * (b.names.Size() - 1)) * 0.5;
		b.step = tall + gap;
		b.mon = RSQAS_RollPic.Make(c.mon, c.color, n);
		b.start = b.right ? RSQAS_Roll.HALF + 16 : -RSQAS_Roll.HALF - 16;
		b.mon.x = b.start;
		rows.Push(b);
	}

	void StepRow(RSQAS_RollRow b)
	{
		double z = LineZ(b);
		let m = b.mon;
		if (z > 1) b.age++;
		if (m.x != b.home)
		{
			if (b.age <= 0) return;
			double go = b.home - m.x;
			bool on = abs(go) <= RSQAS_Roll.MARCH;
			m.x = on ? b.home : m.x + (go > 0 ? RSQAS_Roll.MARCH : -RSQAS_Roll.MARCH);
			m.March(t, go > 0);
			if (on) b.turned = t;
		}
		else if (b.dead == 0)
		{
			if (t - b.turned < 7) m.Turn(b.start < b.home);
			else { m.flip = false; m.Walk(t + b.seed * 3); }
			if (z > TopZ() - FALL + (b.seed * 7) % 12) { b.dead = t; m.flip = false; m.Show("d", 0, m.kind.hurt); }
		}
		else
		{
			int d = t - b.dead - 6;
			if (d < 0) return;
			m.Show("d", min(d / 4, int(m.kind.die.Length()) - 1), m.kind.die);
			m.lift = max(0, m.lift - 0.35);
			if (d == 0 && m.kind.cry != "") MenuSound(m.kind.cry);
		}
	}

	// THE END: the dead on three shelves, raised by the white Arch-vile (RSQAS_Roll.Shelves and Finale)
	void Shelves()
	{
		Array<int> pick;
		for (int i = 0; i < cred.Size(); i++)
		{
			let m = cred[i].mon;
			if (m.kind == "soul" || m.kind == "pain" || m.kind == "vile" || m.cry == "misc/gibbed") continue;
			pick.Push(i);
		}
		if (pick.Size() == 0) return;
		int n = 0, want = RSQAS_Roll.SLOTS * 3 - 1;
		for (int r = 0; r < 3; r++)
			for (int s = 0; s < RSQAS_Roll.SLOTS; s++)
			{
				bool his = r == 2 && s == RSQAS_Roll.SLOTS / 2;
				let c = cred[his ? 0 : pick[(n * pick.Size() / want) % pick.Size()]];
				tile.Push(his ? "white" : c.color.MakeLower());
				if (his) continue;
				let m = RSQAS_RollPic.Make(c.mon, c.color, n);
				m.x = -RSQAS_Roll.HALF + (s + 0.5) * RSQAS_Roll.SLOT_W; m.lift = 0;
				m.Show("d", m.kind.die.Length() - 1, m.kind.die);
				cast.Push(m); castRow.Push(r); castSlot.Push(s);
				n++;
			}
		for (int k = 0; k < kinds.Size() && !vile; k++)
			if (kinds[k].kind == "vile") { vile = RSQAS_RollPic.Make(kinds[k], "White", 0); vile.x = RSQAS_Roll.HALF + 18; }
	}
	int There() { return int((RSQAS_Roll.HALF + 18) / 1.7); }
	int Off() { return There() + 12 + RSQAS_Roll.RAISE + 60 + RSQAS_Roll.TOGETHER; }
	bool Finale()
	{
		int u = stopped ? t - stopped : -1;
		if (u < 0) return true;
		int there = There(), up = there + 12, off = Off();
		if (vile)
		{
			if (u < there) { vile.x = max(0.0, RSQAS_Roll.HALF + 18 - u * 1.7); vile.March(t, false); }
			else if (u < up) { vile.x = 0; vile.Turn(false); }
			else if (u < off) { vile.flip = false; int k = (u - up) / 5; if (k < 10) vile.Show("r", k, "GHIJKLMNOP"); else vile.Walk(t); }
			else if (u - off < 6) vile.Turn(false);
			else { vile.x -= RSQAS_Roll.MARCH; vile.March(t, false); }
		}
		for (int i = 0; i < cast.Size(); i++)
		{
			let m = cast[i];
			int wake = up + 18 + abs(castSlot[i] - RSQAS_Roll.SLOTS / 2) * 9 + (2 - castRow[i]) * 5;
			int d = u - wake, nd = m.kind.die.Length();
			bool toRight = castRow[i] == 1;
			if (d < 0) continue;
			if (d < nd * 4) { m.Show("d", nd - 1 - d / 4, m.kind.die); if (m.kind.air) m.lift = 2.5 * d / (nd * 4.0); }
			else if (u < off) m.Walk(t + m.seed * 3);
			else if (u < off + 6) m.Turn(toRight);
			else { m.x += toRight ? RSQAS_Roll.MARCH : -RSQAS_Roll.MARCH; m.March(t + m.seed, toRight); }
		}
		return u <= off + 6 + int((RSQAS_Roll.HALF * 2 + 40) / RSQAS_Roll.MARCH);
	}

	override void Ticker()
	{
		Super.Ticker();
		t++;
		if (cred.Size() == 0) { Close(); return; }
		if (t < 44) return;                         // the title is written first
		if (!stopped)
		{
			scroll += min(RSQAS_Roll.SPEED, (last - scroll) * 0.03 + 0.012);
			if (scroll >= last - 0.02) { scroll = last; stopped = t; }
		}
		while (nextRow < rowCount && scroll - nextRow * RSQAS_Roll.PITCH > 0)
		{
			for (int a = 0; a < cred.Size(); a++) if (cred[a].row == nextRow) NewRow(a, nextRow, cred[a].side);
			nextRow++;
		}
		for (int i = rows.Size() - 1; i >= 0; i--)
		{
			if (LineZ(rows[i]) > TopZ() + 4) { rows.Delete(i); continue; }
			StepRow(rows[i]);
		}
		if (cast.Size() == 0 && ShelfZ(0) + RSQAS_Roll.BAND_H > 0) Shelves();
		if (!Finale()) Close();
	}

	// ---- DRAWING. x from the page's middle, z over its foot, in its own units
	double X(double x) { return PW * 0.5 + x * U; }
	double Y(double z) { return PH - z * V; }
	void Pic(TextureID tx, double x, double z, double w, double h, bool flip = false, bool own = false)
	{
		if (!tx.IsValid()) return;
		double px = X(x), py = Y(z);
		if (own) Screen.DrawTexture(tx, false, px, py, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_DestWidthF, w * U, DTA_DestHeightF, h * V, DTA_FlipX, flip, DTA_FlipOffsets, true);
		else Screen.DrawTexture(tx, false, px, py, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_DestWidthF, w * U, DTA_DestHeightF, h * V, DTA_LeftOffset, 0, DTA_TopOffset, 0);
	}
	void Words(String s, String color, double x, double z, double adv, int typed)
	{
		s = s.MakeUpper();
		double k = adv / 16.0;
		for (int i = 0; i < int(s.Length()) && i < typed; i++)
		{
			int ch = s.ByteAt(i);
			if (ch <= 32) continue;
			TextureID tx = TexMan.CheckForTexture(String.Format("graphics/rsqas/roll/word_%s/%03d.png", color == "" ? "plain" : color.MakeLower(), ch), TexMan.Type_Any);
			if (!tx.IsValid()) tx = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQCW%03d.png", ch), TexMan.Type_Any);
			if (!tx.IsValid()) continue;
			if (x + i * adv > RSQAS_Roll.HALF) continue;
			int w, h; [w, h] = TexMan.GetSize(tx);
			Pic(tx, x + i * adv, z, w * k, h * k / RSQAS_Roll.TALL);
		}
	}
	void Monster(RSQAS_RollPic m, double z)
	{
		int w, h; [w, h] = TexMan.GetSize(m.pic);
		Pic(m.pic, m.x, z + m.lift, w * m.size, h * m.size, m.flip, true);
	}
	void Band(String color, double x, double z, double w)
	{
		Pic(TexMan.CheckForTexture(String.Format("graphics/rsqas/roll/band_%s.png", color.MakeLower()), TexMan.Type_Any), x, z + RSQAS_Roll.BAND_H, w, RSQAS_Roll.BAND_H);
	}

	override void Drawer()
	{
		Box(0, 0, PW, PH, Color(255, 0, 0, 0));
		for (int i = 0; i < rows.Size(); i++)
		{
			let b = rows[i];
			double z = LineZ(b), dx = b.right ? b.mon.x - b.home : 0;
			Band(b.c.color, b.left, z, b.wide);
			Words(b.c.what, b.c.color, b.wordX, z + RSQAS_Roll.BAND_H - 2.6, b.whatAdv, b.age - b.come);
			for (int k = 0; k < b.names.Size(); k++)
				Words(b.names[k], "", b.wordX + dx, z + b.wordZ - k * b.step, b.adv, b.right ? 999 : b.age - b.come - 8 - k * 10);
			if (b.age > 0) Monster(b.mon, z + (b.dead ? 0 : b.mon.Bob(t)));
			int d = t - b.dead;
			if (b.dead && d < 12)
			{
				TextureID bl = TexMan.CheckForTexture(d < 4 ? "BLUDC0" : d < 8 ? "BLUDB0" : "BLUDA0", TexMan.Type_Any);
				if (bl.IsValid()) { int w, h; [w, h] = TexMan.GetSize(bl); Pic(bl, b.mon.x + 1, z + b.mon.lift + 13 - d * 0.4, w * 0.55, h * 0.55, false, true); }
			}
		}
		int since = stopped ? t - stopped : -1;
		for (int i = 0; i < tile.Size(); i++)
		{
			int r = i / RSQAS_Roll.SLOTS;
			double x = -RSQAS_Roll.HALF + (i % RSQAS_Roll.SLOTS) * RSQAS_Roll.SLOT_W;
			double way = r == 1 ? x + RSQAS_Roll.HALF : RSQAS_Roll.HALF - RSQAS_Roll.SLOT_W - x;
			if (since > Off() + 14 + int(way / RSQAS_Roll.MARCH)) continue;         // (it goes dark behind the last to leave it)
			Band(tile[i], x, ShelfZ(r), RSQAS_Roll.SLOT_W);
		}
		for (int i = 0; i < cast.Size(); i++) Monster(cast[i], ShelfZ(castRow[i]));
		if (vile && since >= 0) Monster(vile, ShelfZ(2));
		// the title's strip; the bands go dark into it
		Box(0, 0, PW, HEAD, Color(255, 0, 0, 0));
		for (int i = 0; i < 16; i++) Box(0, HEAD + i * 4, PW, 4, Color(255, 0, 0, 0), 1 - (i + 1.0) / 17);
		double k = 0.66 * U;
		if (t > 34)
			Screen.DrawTexture(TexMan.CheckForTexture("graphics/rsqas/roll/title_glow.png", TexMan.Type_Any), false, PW * 0.5 - 200 * k, 28, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true,
				DTA_DestWidthF, 400 * k, DTA_DestHeightF, 64 * k, DTA_LeftOffset, 0, DTA_TopOffset, 0);
		for (int i = 0, n = 0; i < 10; i++)
		{
			if (i == 5) continue;
			if (t < 6 + n++ * 3) break;
			Screen.DrawTexture(TexMan.CheckForTexture(String.Format("graphics/rsqas/roll/title_%02d.png", i), TexMan.Type_Any), false, PW * 0.5 + (-160 + i * 32 - 4) * k, 28 + 12 * k, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true,
				DTA_DestWidthF, 40 * k, DTA_DestHeightF, 40 * k, DTA_LeftOffset, 0, DTA_TopOffset, 0);
		}
	}
}
