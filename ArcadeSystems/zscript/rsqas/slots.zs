// RSQ_ArcadeSystems -- EIGHT SAVE SLOTS ON THE MEMORY CARD (owner 2026-12-23 12:50: "can we slap the memopru7 card to display a 8 save slots? staying out of
// menu entirely and still making hard saves?"; his picture of it: a grid of slots, each a monster in its color, EMPTY on the others; under it the run, its rank,
// the route's five places, lives and score).
//
// The card slapped (memcard.zs), the board opens to its right, at arm's height, and stands still. Slapped again with the board open, the card saves by itself: into the
// first empty slot, or with none left over the last one used.
//   AN EMPTY SLOT pressed or slapped: saved.
//   A FULL ONE pressed: its run is shown below. The hand KEPT on it (HOLD tics, a gold line filling), or a second slap on the one that is shown: written over.
//   A FULL ONE TAKEN HOLD OF and pulled OUT, PULL units: loaded. Let go before that it goes back.
//   ONE THAT CANNOT BE LOADED (an older engine's, or other mods') is dark. No slap writes over it, only the hand kept on it.
// NOTHING IS DONE IN PASSING: a contact begins only with a hand that came to the board from outside, a hand that slides on to the next slot has to leave
// it first, one that is still going sideways when it touches does not press, and the board feels nothing for its first half second.
// Without a headset: look at a slot. USE saves into an empty one and shows a full one; USE kept down writes over it; USE kept down and a step back loads it.
//
// THE SAVES are the engine's own, one file a slot (memcard.zs InterfaceProcess); what is shown here is read back out of their titles (Title, Read).
class RSQAS_SlotRec play
{
	bool full, dark;
	String way;                 // the places taken, a letter each, A the first map to O the last one's right end
	int rank, lives, score, fam, tier;

	static clearscope int SlotOf(String title)          // 1 to 8, 0 not one of these (the numbered ones of before the slots are not)
	{
		if (title.Left(12) != "MEMORY CARD ") return 0;
		Array<String> f;
		int at = title.RightIndexOf("  ");
		if (at < 14) return 0;
		title.Mid(at + 2).Split(f, ".");
		int n = title.Mid(12, 2).ToInt(10);
		return (f.Size() == 6 || f.Size() == 7) && n >= 1 && n <= RSQAS_SlotBoard.SLOTS ? n : 0;
	}
	// ROUTE-8 (code read 2026-12-24): THE ROOM'S MARK, a seventh part of the record: the first letters of the checksum the engine itself keeps in a save and tests
	// on loading it. A new build of the room's map has another, and its old saves cannot be loaded: trying one ended the running game. A record of before, with six
	// parts and no mark, is read as it always was
	static String Title(int slot, RSQAS_Run run, int rank, int lives, int score, int fam, int tier, String built)
	{
		String w = "";
		for (int i = 0; i < run.row && i < RSQAS_Run.ROWS && run.path[i] >= 0; i++) w = w .. String.Format("%c", 65 + RSQAS_Run.Index(i, run.path[i]));
		return String.Format("MEMORY CARD %02d  STAGE %s  SEED %06d", slot, run.Stages(), run.seed) .. String.Format("  %s.%d.%d.%d.%d.%d.%s", w, rank, lives, score, fam, tier, built);
	}
	static String RoomMark() { return level.GetChecksum().Left(6); }
	static RSQAS_SlotRec Read(String title, bool dark)
	{
		let r = new("RSQAS_SlotRec");
		Array<String> f;
		title.Mid(title.RightIndexOf("  ") + 2).Split(f, ".");
		if (f.Size() != 6 && f.Size() != 7) return r;
		if (f.Size() == 7 && f[6] != RoomMark()) dark = true;       // (ROUTE-8: made in another build of the room: it cannot be loaded, so it is dark, as the others that cannot)
		r.full = true; r.dark = dark;
		r.way = f[0].Left(RSQAS_Run.ROWS); r.rank = f[1].ToInt(10); r.lives = f[2].ToInt(10); r.score = f[3].ToInt(10); r.fam = f[4].ToInt(10); r.tier = clamp(f[5].ToInt(10), 1, 13);
		return r;
	}
}

class RSQAS_SlotTile play       // a slot on the board: its pieces, and where they stand
{
	Array<Actor> g; Array<double> gx, gy, gz;
	Vector3 at;
	void Add(Actor a) { if (a) { g.Push(a); gx.Push(a.pos.x); gy.Push(a.pos.y); gz.Push(a.pos.z); } }
	void Move(Vector3 to)
	{
		if ((to - at).Length() < 0.02) return;
		at = to;
		for (int i = 0; i < g.Size(); i++) if (g[i]) g[i].SetOrigin((gx[i], gy[i], gz[i]) + to, true);
	}
	void Wipe() { for (int i = 0; i < g.Size(); i++) if (g[i]) g[i].Destroy(); g.Clear(); gx.Clear(); gy.Clear(); gz.Clear(); at = (0, 0, 0); }
}

class RSQAS_SlotBoard play
{
	const SLOTS = 8;
	const WIDE = 42.0; const TALL = 37.0;       // the board (tools/arcade/poster_art.py slots)
	const FOOTZ = 17.0;                         // over the floor
	const TW = 9.2; const TH = 8.2;             // a slot, and from one to the next
	const NEXTX = 9.9; const NEXTZ = 8.9; const TOPZ = 35.2;
	const DEAF = 18;                            // tics before it feels a hand: the one that slapped the card is still coming through
	const HOLD = 60; const FILL0 = 12;          // tics a hand is kept on a full slot to write over it, and before the line begins to fill
	const PULL = 13.0; const LEAST = 8;         // how far one is pulled out to load it, and the fewest tics it is held
	const FAST = 1.5;                           // into the board, a tic: a slap
	const AWAY = 120.0; const IDLE = 35 * 25;   // it closes: he is this far off, or has not touched it this long
	RSQAS_MemCardRoom home;
	RSQAS_Page page;
	int born, busyAt, sel, selAt, loading, loadSlot;
	bool known;                                 // the saves have been looked through
	RSQAS_SlotRec rec[9]; RSQAS_SlotTile tile[9];
	Array<Actor> own, info;
	Actor mark, bar;
	double lift[9]; Vector3 want[9];
	int on[2], kept[2], grab[2], grabT[2];
	bool freed[2];
	Vector3 grabAt[2];

	static RSQAS_SlotBoard Open(RSQAS_MemCardRoom home, Vector2 card, PlayerPawn mo)
	{
		let b = new("RSQAS_SlotBoard");
		b.home = home; b.born = b.busyAt = level.maptime;
		Vector2 d = mo.pos.xy - card; d /= max(1.0, d.Length());
		Vector2 at = card + (-d.y, d.x) * 33;
		if ((at - (RSQAS_PassToy.BX, RSQAS_PassToy.BY)).Length() < 44) at = card - (-d.y, d.x) * 33;       // (the password's board stands there: to the card's other side)
		// never in his face
		Vector2 e = at - mo.pos.xy; double far = e.Length();
		if (far < 27) at = mo.pos.xy + (far > 1 ? e / far : (-d.x, -d.y)) * 27;
		d = mo.pos.xy - at; d /= max(1.0, d.Length());
		let p = new("RSQAS_Page");
		p.mid = (at, FOOTZ); p.near = d; p.right = (-d.y, d.x); p.facing = atan2(d.y, d.x); p.size = 1; p.eye = 0; p.stretch = level.pixelstretch;
		b.page = p;
		let g = p.Flat("graphics/rsqas/slots/RQSLPAN.png", -WIDE * 0.5, TALL, 0, WIDE, TALL);
		if (g) b.own.Push(g);
		b.mark = p.Flat("graphics/rsqas/slots/RQSLMARK.png", 0, 0, 2.6, TW + 0.5, TH + 0.4);
		if (b.mark) { b.mark.bInvisible = true; b.own.Push(b.mark); }
		b.bar = p.Flat("graphics/rsqas/RQHLY.png", -WIDE * 0.5 + 1.8, TALL - 20.2, 0.8, WIDE - 3.6, 0.7);
		if (b.bar) { b.bar.bInvisible = true; b.own.Push(b.bar); }
		for (int i = 1; i <= SLOTS; i++) { b.rec[i] = new("RSQAS_SlotRec"); b.tile[i] = new("RSQAS_SlotTile"); }
		return b;
	}
	void Close()
	{
		for (int i = 1; i <= SLOTS; i++) if (tile[i]) tile[i].Wipe();
		for (int i = 0; i < own.Size(); i++) if (own[i]) own[i].Destroy();
		Rub();
		own.Clear();
	}
	void Rub() { for (int i = 0; i < info.Size(); i++) if (info[i]) info[i].Destroy(); info.Clear(); }

	static double SlotX(int s) { return ((s - 1) % 4 - 1.5) * NEXTX; }              // its middle
	static double SlotZ(int s) { return TOPZ - ((s - 1) / 4) * NEXTZ; }             // its top
	static int Over(double x, double z)
	{
		for (int s = 1; s <= SLOTS; s++) if (abs(x - SlotX(s)) <= NEXTX * 0.5 && z <= SlotZ(s) + 0.35 && z >= SlotZ(s) - TH - 0.35) return s;
		return 0;
	}

	// ---- WHAT THE UI FOUND (memcard.zs): each of ours, then the end of them
	void Forget() { for (int i = 1; i <= SLOTS; i++) rec[i] = new("RSQAS_SlotRec"); }
	void Found(int slot, String title, bool dark) { if (slot >= 1 && slot <= SLOTS) rec[slot] = RSQAS_SlotRec.Read(title, dark); }
	void Draw()
	{
		bool first = !known;
		known = true;
		for (int s = 1; s <= SLOTS; s++)
		{
			let r = rec[s]; let t = tile[s];
			t.Wipe();
			t.Add(page.Flat(String.Format("graphics/rsqas/slots/RQSLT%02d.png", !r.full ? 13 : r.dark ? 14 : r.tier - 1), SlotX(s) - TW * 0.5, SlotZ(s), 0.8, TW, TH));
			if (!r.full) continue;
			let g = RSQAS_Poster.Beast(page, r.fam, r.dark ? 1 : r.tier, SlotX(s), SlotZ(s) - TH + 0.5, 1.6, TW - 1.4, TH - 1.1);
			if (g && r.dark) { g.A_SetRenderStyle(0.99, STYLE_TranslucentStencil); g.SetShade(Color(255, 34, 30, 48)); }
			t.Add(g);
		}
		int s = sel;
		if (first) s = RSQAS_MemCardRoom.Last();                // the one used last is the one shown
		sel = 0;
		if (s >= 1 && s <= SLOTS && rec[s].full) Select(s, first);
		else { Rub(); if (mark) mark.bInvisible = true; }
	}

	// ---- THE RUN IN ONE, under them
	static String Commas(int n)
	{
		String s = String.Format("%d", max(0, n)), o = "";
		int len = s.Length();
		for (int i = 0; i < len; i++) { if (i && (len - i) % 3 == 0) o = o .. ","; o = o .. s.Mid(i, 1); }
		return o;
	}
	void Right(String s, String font, double sc, double z) { page.Text(s, font, sc, WIDE * 0.5 - 2 - s.Length() * 16 * sc, z, 1.0, info); }
	void Select(int s, bool quiet = false)
	{
		sel = s; selAt = quiet ? -999 : level.maptime;
		Rub();
		if (mark) { mark.bInvisible = false; mark.SetOrigin(page.At(SlotX(s) - TW * 0.5 - 0.25, SlotZ(s) + 0.2, 2.6), false); }
		let r = rec[s];
		double left = -WIDE * 0.5 + 2;
		page.Text(String.Format("RUN %d", s), "A", 0.21, left, 14.6, 1.0, info);
		if (r.rank >= 0) Right(String.Format("RANK %d", r.rank), "R", 0.21, 14.6);
		// the route's five places: the letter of each he has won, by the row its color; a ? on the rest
		int n = r.way.Length();
		for (int i = 0; i < RSQAS_Run.ROWS; i++)
		{
			double x = left + i * 4.5;
			if (i) { let g = page.Flat("graphics/rsqas/RQHLW.png", x - 0.95, 6.7, 0.9, 0.8, 0.3); if (g) info.Push(g); }
			let g = page.Flat(String.Format("graphics/rsqas/slots/RQSLP%d.png", i < n ? i : 5), x, 8.1, 0.8, 3.5, 2.92);
			if (g) info.Push(g);
			page.Text(i < n ? r.way.Mid(i, 1) : "?", "W", 0.12, x + 0.79, 7.45, 1.4, info);
		}
		if (r.lives >= 0) Right(String.Format("LIVES %d", r.lives), "W", 0.115, 8.6);
		if (r.score >= 0) Right(Commas(r.score), "W", 0.115, 5.8);
	}

	// ---- THE CARD SLAPPED AGAIN: where it saves. 0: nowhere (every slot is taken and none is known to be the last used)
	int First()
	{
		for (int s = 1; s <= SLOTS; s++) if (!rec[s].full) return s;
		int l = RSQAS_MemCardRoom.Last();
		return l >= 1 && l <= SLOTS && !rec[l].dark ? l : 0;
	}
	void Tap(int s, double loud = 0.8) { if (mark) mark.A_StartSound("rsqas/boardtouch", CHAN_AUTO, 0, loud); busyAt = level.maptime; }

	// a slot pressed, or slapped
	void Act(int s, bool slapped)
	{
		Tap(s);
		lift[s] = -0.7;
		if (!rec[s].full) { home.SaveTo(s); return; }
		if (slapped && sel == s && !rec[s].dark && level.maptime - selAt > 15) { home.SaveTo(s); return; }
		Select(s);
	}
	// kept on it long enough: how much of the line is full
	void Keep(int s, int t)
	{
		if (t < FILL0 || !bar) return;
		busyAt = level.maptime;
		double u = clamp((t - FILL0) / double(HOLD - FILL0), 0, 1);
		bar.bInvisible = false;
		bar.scale.x = (WIDE - 3.6) * u / 16.0;
		if (t == HOLD) home.SaveTo(s);
	}
	void Load(int s)
	{
		loading = level.maptime; loadSlot = s;
		if (mark) mark.A_StartSound("rsqas/boardgo", CHAN_AUTO);
	}

	// ---- WHERE A HAND IS: the slot (0 none), and how far before the board
	int, double At(RSQAS_ToyHands h, int i)
	{
		if (h.vr)
		{
			Vector3 a = h.palm[i] + h.way[i] * 5.5, b = h.palm[i];
			double da = ((a.xy - page.mid.xy) dot page.near), db = ((b.xy - page.mid.xy) dot page.near);
			int s = Over((a.xy - page.mid.xy) dot page.right, a.z - FOOTZ), q = Over((b.xy - page.mid.xy) dot page.right, b.z - FOOTZ);
			if (!s || (db < da && q)) { s = q; da = db; }
			return s, da;
		}
		Vector3 e = (h.mo.pos.xy, h.mo.player.viewz);
		double toward = -(h.way[i].xy dot page.near);
		if (toward < 0.2) return 0, 99;
		double far = ((e.xy - page.mid.xy) dot page.near) / toward;
		if (far < 0 || far > 80) return 0, 99;
		Vector3 p = e + h.way[i] * far;
		return Over((p.xy - page.mid.xy) dot page.right, p.z - FOOTZ), 1;
	}

	void Hand(RSQAS_ToyHands h, int i)
	{
		if (!h.good[i]) { on[i] = 0; grab[i] = 0; freed[i] = false; return; }
		// ONE HELD
		if (grab[i])
		{
			int s = grab[i];
			if (!h.grip[i]) { grab[i] = 0; on[i] = 0; freed[i] = false; return; }          // let go: it goes back
			grabT[i]++;
			busyAt = level.maptime;
			Vector3 by = (h.vr ? h.palm[i] : h.mo.pos) - grabAt[i];
			double pulled = by.xy dot page.near;
			if (rec[s].dark) pulled = 0;
			if (h.vr)
			{
				h.Want(i);
				double l = by.Length();
				want[s] = l > 26 ? by * (26 / l) : by;
				h.Hold(i, "grip", page.At(SlotX(s), SlotZ(s) - TH + 0.6, 2) + want[s], true);
			}
			else want[s] = (page.near.x, page.near.y, 0) * clamp(pulled, 0.0, 20.0);
			if (pulled >= PULL && grabT[i] >= LEAST) { grab[i] = 0; freed[i] = false; Load(s); return; }
			if (!h.vr && abs(pulled) < 4 && grabT[i] <= HOLD) Keep(s, grabT[i]);
			return;
		}
		int s; double d; [s, d] = At(h, i);
		if (!h.vr)
		{
			if (!s) return;
			lift[s] = max(lift[s], 0.7);
			if (!h.press[i]) return;
			bool was = rec[s].full;
			Act(s, false);
			if (was) { grab[i] = s; grabAt[i] = h.mo.pos; grabT[i] = 0; }
			return;
		}
		if (!s || d > 9 || d < -8) { on[i] = 0; freed[i] = d > 4.5 || !s; return; }
		lift[s] = max(lift[s], 0.9 * clamp((9 - d) / 4, 0, 1));
		if (rec[s].full && !rec[s].dark && (freed[i] || on[i] == s))
		{
			h.Want(i);
			if (h.press[i])
			{
				Tap(s);
				if (sel != s) Select(s);
				grab[i] = s; grabAt[i] = h.palm[i]; grabT[i] = 0; on[i] = 0;
				return;
			}
		}
		if (d > 4.5) { freed[i] = true; on[i] = 0; return; }
		double go = h.going[i].Length(), into = -(h.going[i].xy dot page.near), side = sqrt(max(0.0, go * go - into * into));
		if (!on[i])
		{
			if (!freed[i] || d > 2.5 + max(0.0, into)) return;
			on[i] = s; kept[i] = 0; freed[i] = false;
			if (into >= FAST && into > side) { kept[i] = HOLD + 1; Act(s, true); return; }          // a slap is a slap: it does not go on into a hold
			return;
		}
		if (on[i] != s) { on[i] = -1; return; }                 // it slid on to another: it has to come off the board first
		if (kept[i] > HOLD) return;
		if (kept[i] >= 3 && side > 1.6) { on[i] = -1; return; }
		kept[i]++;
		if (kept[i] == 3)
		{
			if (side > 0.9) { on[i] = -1; return; }             // in passing
			bool was = rec[s].full;
			Act(s, false);
			if (!was) kept[i] = HOLD + 1;
			return;
		}
		if (kept[i] > 3) { h.Hold(i, "palm"); Keep(s, kept[i]); }
	}

	// false: it is to be closed
	bool Step(RSQAS_ToyHands h, PlayerPawn mo)
	{
		int t = level.maptime;
		if (loading)
		{
			want[loadSlot] = (page.near.x, page.near.y, 0) * 20;
			if (t == loading + 8) EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_cardload", loadSlot);
			if (t > loading + 70) { loading = 0; want[loadSlot] = (0, 0, 0); }                         // (it was not to be had)
			Tiles();
			return true;
		}
		if ((mo.pos.xy - page.mid.xy).Length() > AWAY || t - busyAt > IDLE) return false;
		if (bar) bar.bInvisible = true;
		for (int i = 1; i <= SLOTS; i++) want[i] = (0, 0, 0);
		if (known && h && t - born >= DEAF) { for (int i = 0; i < 2; i++) if (!loading) Hand(h, i); }
		Tiles();
		return true;
	}
	void Tiles()
	{
		for (int i = 1; i <= SLOTS; i++)
		{
			Vector3 to = want[i] + (page.near.x, page.near.y, 0) * lift[i];
			tile[i].Move(tile[i].at + (to - tile[i].at) * 0.55);
			lift[i] *= 0.8;
			if (abs(lift[i]) < 0.02) lift[i] = 0;
			if (i == sel && mark) mark.SetOrigin(page.At(SlotX(i) - TW * 0.5 - 0.25, SlotZ(i) + 0.2, 2.6) + tile[i].at, true);
		}
	}
}
