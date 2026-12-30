// RSQ_ArcadeSystems -- THE ROUTE MAP IN THE HAND (owner 2026-12-22 06:54, of the board he can touch: "slap a map to go": touch any
// map to see it as the big hologram; slap one of the two on offer to go; walking into a lane still works).
//
// It stood five meters high in the corner behind the stand, where nobody could reach it. Owner, 07:06: "that thing should be on a
// wall somewhere, we can walk up to i[t]": it hangs on the hall's west wall at arm's height, on the way from the stand to the
// left lane, the pit straight behind whoever stands at it. It has no words of its own but its name and the seed; each map is a poster (12-23 12:58, routemap.zs),
// and it is as wide as the wall is free from the hockey table to LUCKY CLAW: the bestiary's binder, which stood behind it, hangs behind the table now.
//   A HAND NEAR a map: the map comes forward to it, by itself.
//   TOUCHED: the pit's two holograms are put away and that map stands there alone, large, its name and counts before it. Touched
//     again, or either of the two on offer touched, or nothing touched for twenty seconds: the two come back.
//   SLAPPED (a hand going into the board at a slap's speed), one of the two on offer: it is knocked in, everything else on the
//     board goes dark, and in three quarters of a second you are there. Any other map slapped is only touched.
//
// Of seven ideas drawn for it he took five (07:34):
//   HIS RUN ON IT: a map won shows its time and its kills (routemap.zs Put).
//   PUNCHED anywhere but on a map, hard: it goes to pieces, and a new route of fifteen comes in.
//   DOOMGUY CLIMBS IT: Doom's face stands on the last map won, as badly off as the player is, and hops up when one more is.
//   THE RUN TO BEAT: the fastest finished route's way and times, a pink line over the tree.
//   A MAP RIPPED OUT ("rip a map out is fun, like a re-roll"): take hold of one still ahead (the grip), pull it off the board and
//     throw it; another loaded map of about its strength takes its place. As often as he likes.
// Without a headset: look at a map from close by and press USE to see it; on one of the two on offer, USE again goes.
class RSQAS_HandBoard play
{
	const X = -446.0; const Y = 29.0; const FOOT = 2.0;     // on the west wall (x -448), its middle, its lower edge over the floor
	const FRONT = 4.0;          // the posters' faces stand this far before it: a hand is measured from there
	const FAST = 1.5;           // units a tic, into the board: about 1.6 m a second
	const PUNCH = 2.1;          // and to break it: about 2.2 m a second
	const GO_IN = 26;           // tics from the slap to the map
	const SHOWN = 700;          // tics a map stays up with nothing touched
	RSQAS_Handler h; RSQAS_RoomArt art;
	RSQAS_RouteMap bd;
	Vector2 face, side;         // the way it looks, and its right
	Vector3 was[3], was2[3];    // each hand (0 main, 1 off, 2 the rig's) against his feet, one and two tics ago
	int felt[3], held[3], tileOf[3];        // the tic it was last read; tics it has been on a tile; which
	bool freed[3];              // it has left the board since it last did something
	double fore[15], sent[15];   // how far each tile stands forward, and where its pieces were last put
	int at, shownAt, going, goTile;         // the map shown (-1 the two), since when; the tic of the slap
	RSQAS_Hologram big;
	Array<Actor> words;
	TextureID frame;            // the frame the shown map had
	double lastAngle;
	bool usedDown;
	Array<Actor> lead;          // the run to beat
	Actor faceBack, faceSun, faceHim;
	int faceRow, readyAt;       // the row he stands on, and when the board was ready
	bool gripWas[3], grip2;     // (grip2: the rig's)
	int gripTile[3];            // the map a closed hand has hold of, -1 none
	Vector3 gripAt[3];
	RSQAS_LooseTile loose[3];   // the one it has pulled off
	int hole, holeHp, tried;    // the place to be filled, how strong the map there was
	Array<String> pool, seenMap; Array<int> seenHp;
	int smashed;                // the tic the board was punched to pieces, -1 not

	static RSQAS_HandBoard Hang(RSQAS_Handler h, RSQAS_RoomArt art)
	{
		let b = new("RSQAS_HandBoard");
		b.h = h; b.art = art; b.at = -1; b.going = -1;
		b.bd = RSQAS_RouteMap.Stand(h.run, h.run.row == 0 ? 0 : h.prevCol, (X, Y, FOOT), (0, Y));
		b.face = b.bd.page.near; b.side = b.bd.page.right;
		for (int i = 0; i < 3; i++) { b.felt[i] = -9; b.tileOf[i] = -1; b.gripTile[i] = -1; }
		b.hole = -1; b.smashed = -1;
		return b;
	}

	Actor Head(int tile) const { return tile >= 0 && bd.to[tile] > bd.from[tile] ? bd.bits[bd.from[tile]] : null; }
	static void RowCol(int i, out int r, out int c) { r = 0; while (RSQAS_Run.Index(r + 1, 0) <= i) r++; c = i - RSQAS_Run.Index(r, 0); }

	bool Offered(int i) const
	{
		int r = 0;
		while (RSQAS_Run.Index(r + 1, 0) <= i) r++;
		int c = i - RSQAS_Run.Index(r, 0), p = bd.prev;
		return r == h.run.row && (r == 0 || c == p || c == p + 1);
	}

	// which tile is over this point of the board (its own units), -1 none
	int Over(double x, double z) const
	{
		for (int r = 0; r < RSQAS_Run.ROWS; r++)
			for (int c = 0; c <= r; c++)
				if (abs(x - bd.TileX(r, c)) < RSQAS_RouteMap.TILE_W * 0.5 + RSQAS_RouteMap.REACHZ && z > bd.TileZ(r, c) - RSQAS_RouteMap.REACHZ && z < bd.TileZ(r, c) + RSQAS_RouteMap.TILE_H + RSQAS_RouteMap.REACHZ) return RSQAS_Run.Index(r, c);
		return -1;
	}
	// a point of the room on the board: across, up, and how far before its posters
	Vector3 Flat(Vector3 p) const
	{
		Vector2 d = p.xy - (X, Y);
		return (d dot side, p.z - FOOT, (d dot face) - FRONT);
	}

	// ONE HAND, every tic, as the memory card feels them (memcard.zs)
	void Feel(int i, Vector3 where, Vector3 feet, double ang, double pit)
	{
		int t = level.maptime;
		Vector3 rel = where - feet;
		let hd = RSQAS_ToyHands.Now();                       // CROSS-2, TABLE-X1 (code read 2026-12-24): no swing out of a menu, a load, a turn or his own steps
		bool fresh = felt[i] == t - 1 && !(hd && hd.calm > 0);
		Vector3 v = fresh ? (rel - was2[i]) * 0.5 : (0, 0, 0);
		if (hd) v = hd.Steady(v);
		was2[i] = fresh ? was[i] : rel; was[i] = rel; felt[i] = t;
		// the fingers' end, or the gun's, and the hand: whichever of them is further in
		Vector3 tip = where + (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 7;
		Vector3 a = Flat(tip), b = Flat(where);
		if (Over(a.x, a.y) < 0 || (b.z < a.z && Over(b.x, b.y) >= 0)) a = b;
		if (Grips(i, tip, a, v, ang)) return;
		double into = -((v.xy) dot face);                   // how fast it goes at the board
		int tile = a.z < 11 && a.z > -9 ? Over(a.x, a.y) : -1;
		if (tile < 0 && freed[i] && into >= PUNCH && v.Length() < 14 && a.z < 3 + into && a.z > -9 && abs(a.x) < RSQAS_RouteMap.BOARD_W * 0.5 && a.y > 0 && a.y < RSQAS_RouteMap.BOARD_H) { Smash(tip, v); return; }
		if (tile < 0) { held[i] = 0; tileOf[i] = -1; if (a.z > 5 || a.z < -12 || Over(a.x, a.y) < 0) freed[i] = true; return; }
		fore[tile] = max(fore[tile], 1.8 * clamp((11 - a.z) / 5, 0, 1));
		if (a.z > 5) { freed[i] = true; held[i] = 0; return; }
		// a fast hand is through it between one tic and the next: its going is asked first
		double reach = 3.0 + max(0.0, into);
		if (a.z > reach) return;
		if (!freed[i]) return;
		if (into >= FAST && v.Length() < 14 && Offered(tile)) { freed[i] = false; Slap(tile); return; }
		held[i] = tile == tileOf[i] ? held[i] + 1 : 1;
		tileOf[i] = tile;
		if (held[i] >= 3) { freed[i] = false; Touch(tile); }
	}

	void Touch(int tile)
	{
		if (going >= 0 || !bd.data[tile]) return;
		if (Head(tile)) Head(tile).A_StartSound("rsqas/boardtouch", CHAN_AUTO);
		fore[tile] = -1.2;                                   // (pressed)
		Show(tile == at || Offered(tile) ? -1 : tile);
	}

	// that map alone in the pit, or with -1 the two on offer again
	void Show(int tile)
	{
		shownAt = level.maptime;
		if (tile == at) return;
		if (big) { big.Clear(); big = null; }
		for (int i = 0; i < words.Size(); i++) if (words[i]) words[i].Destroy();
		words.Clear();
		// the one shown has the white frame
		if (at >= 0 && Head(at)) Head(at).picnum = frame;
		if (tile >= 0 && Head(tile))
		{
			frame = Head(tile).picnum;
			// (where the frame and the sunburst are one picture, routemap.zs Put, it is that pair's with the white frame)
			TextureID white = TexMan.CheckForTexture(bd.pairOf[tile] >= 0 ? String.Format("RQPM%02dW", bd.pairOf[tile]) : "graphics/rsqas/poster/RQPSFW.png", TexMan.Type_Any);
			if (white.IsValid()) Head(tile).picnum = white;
		}
		at = tile;
		if (art.holoL) art.holoL.Away(tile >= 0);
		if (art.holoR) art.holoR.Away(tile >= 0);
		if (tile < 0) return;
		let d = bd.data[tile];
		int r = 0;
		while (RSQAS_Run.Index(r + 1, 0) <= tile) r++;
		big = RSQAS_Hologram.Build(d, (0, 96), 344, 208, h.run.row > r && h.run.Took(r, tile - RSQAS_Run.Index(r, 0)) ? "Y" : "C", 2);
		String m = h.run.maps[tile];
		let li = LevelInfo.FindLevelInfo(m);
		String name = li ? li.LookupLevelName() : m;
		let p = new("RSQAS_Page");
		// over the middle of it, turned to him
		Vector2 to = players[consoleplayer].mo.pos.xy - (0, 96); to /= max(1.0, to.Length());
		p.mid = (0, 96, 0); p.right = (-to.y, to.x); p.near = to; p.facing = atan2(to.y, to.x); p.size = 1; p.eye = 0; p.stretch = level.pixelstretch;
		double sc = min(0.6, 340.0 / (32 * max(1, name.Length())));
		p.Text(name, "G", sc, name.Length() * -16.0 * sc, 86, 0, words);
		String n = String.Format("MONSTERS %d   ITEMS %d   SECRETS %d", d.monsters, d.items, d.secrets);
		p.Text(n, "W", 0.6, n.Length() * -8.0 * 0.6, 62, 0, words);
		Console.Printf("RSQAS hand board shows %s (%s)", m, name);
	}

	void Slap(int tile)
	{
		if (going >= 0) return;
		going = level.maptime; goTile = tile;
		fore[tile] = -6;
		let g = Head(tile);
		if (g) { g.A_StartSound("rsqas/boardslap", CHAN_AUTO); g.A_StartSound("rsqas/boardgo", CHAN_VOICE); }
		Show(-1);
		for (int i = 0; i < 15; i++) if (i != tile) for (int j = bd.from[i]; j < bd.to[i]; j++) if (bd.bits[j]) bd.bits[j].bInvisible = true;
		for (int j = 1; j < bd.bits.Size() && j < deco; j++) if (bd.bits[j]) bd.bits[j].bInvisible = true;
		for (int i = 0; i < lead.Size(); i++) if (lead[i]) lead[i].bInvisible = true;
		Console.Printf("RSQAS hand board: %s slapped", h.run.maps[tile]);
	}

	// ROUTE-2, SCREENS-2 (code read 2026-12-24): the whole board off the wall at once, without the smash: a new route was asked for in the options (handler.zs
	// NetworkProcess). A map held in a hand is let go
	void TakeDown()
	{
		for (int i = 0; i < 3; i++) if (loose[i]) { loose[i].Throw((0, 0, 0)); loose[i] = null; gripTile[i] = -1; }
		if (big) { big.Clear(); big = null; }
		for (int i = 0; i < words.Size(); i++) if (words[i]) words[i].Destroy();
		for (int i = 0; i < bd.bits.Size(); i++) if (bd.bits[i]) bd.bits[i].Destroy();
		for (int i = 0; i < lead.Size(); i++) if (lead[i]) lead[i].Destroy();
		if (faceBack) faceBack.Destroy();
		if (faceSun) faceSun.Destroy();
		if (faceHim) faceHim.Destroy();
	}

	void Step()
	{
		int t = level.maptime;
		if (smashed >= 0)
		{
			// the pieces have the room for a second; then the new route is drawn, and the room laid out for it
			if (t - smashed != 40 || h.leaving) return;
			// (with boards behind him only this one is lost: BeginBuild keeps the run and draws the board anew)
			if (!h.run || !h.run.valid || h.run.board < 1) { RSQAS_Run.Clear(); h.run = null; }
			h.resume = false;
			art.hands = null;
			art.Redo();
			h.BeginBuild(true);
			return;
		}
		if (!h.run) return;                                 // (ROUTE-2: no run, no board: a belt)
		if (!bd.done)
		{
			if (!deco) deco = bd.bits.Size();
			int n = bd.next;
			bd.Step(h.run, RSQAS_RoomArt.SkillBit(), t);
			if (bd.next > n) fore[n] = 9;                   // (each map comes in from before the board)
			if (bd.done) { readyAt = t; Pace(); }
			else { Tiles(); return; }
		}
		Him(t);
		Fill();
		if (going >= 0)
		{
			if (t - going == GO_IN)
			{
				int c = goTile - RSQAS_Run.Index(h.run.row, 0);
				h.Go(h.run.row > 0 && c == bd.prev + 1);
				// ROUTE-6 (code read 2026-12-24): its map is not loaded tonight and nobody went (handler.zs Go): the board is as it was before the slap
				if (!h.leaving)
				{
					going = -1;
					for (int j = 0; j < bd.bits.Size(); j++) if (bd.bits[j]) bd.bits[j].bInvisible = false;
					for (int i = 0; i < lead.Size(); i++) if (lead[i]) lead[i].bInvisible = false;
				}
			}
		}
		else
		{
			let mo = players[consoleplayer].mo;
			if (mo && mo.health > 0 && !h.leaving)
			{
				bool turned = abs(Actor.DeltaAngle(lastAngle, mo.angle)) > 6;
				lastAngle = mo.angle;
				if (!mo.OverrideAttackPosDir) Look(mo);
				else if (!turned) { Feel(0, mo.AttackPos, mo.pos, mo.AttackAngle + 90, -mo.AttackPitch); Feel(1, mo.OffhandPos, mo.pos, mo.OffhandAngle + 90, -mo.OffhandPitch); }
			}
			if (at >= 0 && t - shownAt > SHOWN) Show(-1);
			if (at >= 0) fore[at] = max(fore[at], 1.2);       // (the one shown stays forward)
		}
		if (big) big.Step();
		Tiles();
	}

	// the tiles: each goes back to its place, or stands where it was put
	int deco;                   // how many of the board's pieces are its own: its sheet, its name, the ways of its tree
	void Tiles()
	{
		for (int i = 0; i < 15; i++)
		{
			if (abs(fore[i] - sent[i]) > 0.04)
			{
				Vector2 by = face * (fore[i] - sent[i]);
				for (int j = bd.from[i]; j < bd.to[i]; j++) if (bd.bits[j]) { bd.bits[j].SetOrigin(bd.bits[j].pos + (by.x, by.y, 0), false); }
				sent[i] = fore[i];
			}
			fore[i] *= 0.82;
			if (abs(fore[i]) < 0.05) fore[i] = 0;
		}
	}

	// without a headset: what he looks at from close by, and USE
	void Look(PlayerPawn mo)
	{
		bool down = players[consoleplayer].cmd.buttons & BT_USE, press = down && !usedDown;
		usedDown = down;
		Vector3 eye = (mo.pos.xy, players[consoleplayer].viewz);
		if (((eye.xy - (X, Y)) dot face) > 90 || abs((eye.xy - (X, Y)) dot side) > 130) return;
		Vector2 d = (cos(mo.angle), sin(mo.angle));
		double toward = -(d dot face);
		if (toward < 0.2) return;
		double far = ((eye.xy - (X, Y)) dot face) / toward;
		if (far < 0 || far > 130) return;
		Vector3 p = Flat((eye.xy + d * far, eye.z - tan(mo.pitch) * far));
		int tile = Over(p.x, p.y);
		if (tile < 0) return;
		fore[tile] = max(fore[tile], 1.8);
		if (!press) return;
		if (Offered(tile) && at < 0) Slap(tile); else Touch(tile);
	}

	// ---- THE RUN TO BEAT: over the tree, from map to map, its time at each one's end
	void Pace()
	{
		Array<int> c, tm;
		if (!RSQAS_Run.Best(c, tm)) return;
		for (int r = 0; r < RSQAS_Run.ROWS; r++)
		{
			double x = bd.TileX(r, c[r]) + 5.6, z = bd.TileZ(r, c[r]) + RSQAS_RouteMap.TILE_H + 1.4;
			if (r + 1 < RSQAS_Run.ROWS) { let g = bd.page.Stroke(9, x, z - 1.1, bd.TileX(r + 1, c[r + 1]) + 5.6, bd.TileZ(r + 1, c[r + 1]) + RSQAS_RouteMap.TILE_H + 0.3, 7.8, 0.5); if (g) lead.Push(g); }
			int sec = tm[r] / 35;
			String w = String.Format("%d:%02d", sec / 60, sec % 60);
			let g = bd.page.Flat("graphics/rsqas/RQTPACE.png", x - 3.8, z, 8.2, 7.6, 2.3); if (g) lead.Push(g);
			double sc = min(0.09, 6.8 / (16 * w.Length()));
			bd.page.Text(w, "W", sc, x - w.Length() * 8.0 * sc, z - 0.45, 8.5, lead);
		}
	}

	// ---- DOOMGUY: on the last map won, at its upper left corner; under the first map while none is
	Vector2 Spot(int r) const
	{
		if (r < 0 || h.run.path[r] < 0) return (bd.TileX(0, 0) - 4, bd.TileZ(0, 0) - 9);
		return (bd.TileX(r, h.run.path[r]) - RSQAS_RouteMap.TILE_W * 0.5 - 0.4, bd.TileZ(r, h.run.path[r]) + RSQAS_RouteMap.TILE_H - 5);
	}
	void Him(int t)
	{
		if (!h.run) return;
		int r = h.run.row - 1;
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		if (!faceBack)
		{
			faceBack = bd.page.Flat("graphics/rsqas/RQHLY.png", 0, 0, 6.2, 5.4, 6.4);
			faceSun = bd.page.Flat("graphics/rsqas/RQMSv00.png", 0, 0, 6.5, 4.8, 5.8);
			faceHim = bd.page.Flat("RQST01", 0, 0, 6.8, 5.4, 4.8);
			if (!faceBack || !faceSun || !faceHim) return;
		}
		// he comes from the map before, and hops up
		double u = clamp((t - readyAt - 24) / 22.0, 0, 1);
		u = u * u * (3 - 2 * u);
		Vector2 a = Spot(r - 1), b = Spot(r), p = r >= 0 ? a + (b - a) * u : b;
		double up = r >= 0 ? 6 * sin(180 * u) : 0;
		p.y += up;
		faceBack.SetOrigin(bd.page.At(p.x - 2.7, p.y + 6.4, 6.2 + up * 0.5), t > readyAt + 24);
		faceSun.SetOrigin(bd.page.At(p.x, p.y + 6.1, 6.5 + up * 0.5), t > readyAt + 24);
		faceHim.SetOrigin(bd.page.At(p.x, p.y + 0.3, 6.8 + up * 0.5), t > readyAt + 24);
		faceSun.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQMSv%02d.png", (t / 5) % 15), TexMan.Type_Any);
		int bad = clamp((100 - mo.health) / 20, 0, 4), look = (t / 26) % 7;
		faceHim.picnum = TexMan.CheckForTexture(going >= 0 || (u > 0 && u < 1) || (r >= 0 && t - readyAt < 110) ? String.Format("RQEVL%d", bad) : String.Format("RQST%d%d", bad, look == 2 ? 0 : look == 5 ? 2 : 1), TexMan.Type_Any);
	}

	// ---- A MAP TAKEN HOLD OF. True: this hand is busy with one
	bool Grips(int i, Vector3 tip, Vector3 a, Vector3 v, double ang)
	{
		bool down = i == 2 ? grip2 : RSQAS_Grips.Down(i);
		bool press = down && !gripWas[i];
		gripWas[i] = down;
		if (loose[i])
		{
			if (down) { loose[i].Follow(tip, ang); return true; }
			loose[i].Throw(v);
			loose[i] = null; gripTile[i] = -1; freed[i] = false;
			return true;
		}
		int tile = a.z < 8 && a.z > -9 && going < 0 && smashed < 0 && bd.done ? Over(a.x, a.y) : -1;
		int r = 0, c = 0;
		if (tile >= 0) { RowCol(tile, r, c); if (r < h.run.row || !Head(tile) || hole >= 0 || !RSQAS_RouteMap.Open(h.run.row, bd.prev, r, c)) tile = -1; }
		RSQAS_Grips.Ready(i, tile >= 0 || gripTile[i] >= 0);
		if (press && tile >= 0) { gripTile[i] = tile; gripAt[i] = tip; if (Head(tile)) Head(tile).A_StartSound("rsqas/boardtouch", CHAN_AUTO); }
		if (!down) { gripTile[i] = -1; return false; }
		if (gripTile[i] < 0) return false;
		// it gives a little, and comes off
		tile = gripTile[i];
		double pull = (tip - gripAt[i]).Length();
		fore[tile] = clamp(pull, 0, 7) + 0.8;
		if (pull < 7) return true;
		Rip(i, tile, tip, ang);
		return true;
	}

	void Rip(int i, int tile, Vector3 tip, double ang)
	{
		if (at >= 0) Show(-1);
		let l = Loosen(tile);
		if (l) { l.Hold(tip, ang); loose[i] = l; }
		if (players[consoleplayer].mo) players[consoleplayer].mo.A_StartSound("rsqas/boardrip", CHAN_AUTO);
		// what will stand there: a dozen loaded maps not on the route are counted, a few a tic, and one about as strong is taken
		hole = tile; tried = 0;
		int c; bool brain;
		[c, holeHp, brain] = RSQAS_Handler.Scan(h.run.maps[tile]);
		holeHp = RSQAS_Handler.Rank(h.run.maps[tile], holeHp, brain);
		pool.Clear(); seenMap.Clear(); seenHp.Clear();
		Array<String> all;
		RSQAS_Handler.MapList(all);
		for (int k = 0; k < all.Size(); k++) if (h.run.maps.Find(all[k]) == h.run.maps.Size()) pool.Push(all[k]);
		Console.Printf("RSQAS hand board: %s ripped out, %d others to choose from", h.run.maps[tile], pool.Size());
	}

	// a tile's pieces, taken off the board as one thing
	RSQAS_LooseTile Loosen(int tile)
	{
		if (!Head(tile)) return null;
		int r, c; RowCol(tile, r, c);
		let l = new("RSQAS_LooseTile");
		l.Take(bd.page.At(bd.TileX(r, c), bd.TileZ(r, c) + RSQAS_RouteMap.TILE_H * 0.5, 0) + (face.x, face.y, 0) * sent[tile], side, face);
		for (int j = bd.from[tile]; j < bd.to[tile]; j++) { l.Add(bd.bits[j]); bd.bits[j] = null; }
		bd.to[tile] = bd.from[tile]; fore[tile] = sent[tile] = 0; bd.data[tile] = null;
		let ink = RSQAS_PosterInk.Get();
		if (ink) ink.Give(bd.cell[tile]);                   // (what is written on it stays until the page is wanted again: three others go first)
		bd.cell[tile] = -1;
		return l;
	}

	void Fill()
	{
		if (hole < 0) return;
		if (tried < 14 && pool.Size() > 0)                  // (one map's lumps a tic)
		{
			int n = Random[rsqasrip](0, pool.Size() - 1), c, hp; bool brain;
			String m = pool[n];
			pool.Delete(n); tried++;
			[c, hp, brain] = RSQAS_Handler.Scan(m);
			if (c > 0) { seenMap.Push(m); seenHp.Push(RSQAS_Handler.Rank(m, hp, brain)); }
			return;
		}
		// one of the three nearest
		int pick = -1;
		int which = Random[rsqasrip](0, 2);
		for (int k = 0; k <= which && seenMap.Size() > 0; k++)
		{
			pick = 0;
			for (int j = 1; j < seenHp.Size(); j++) if (Far(seenHp[j]) < Far(seenHp[pick])) pick = j;
			if (k < which && seenMap.Size() > 1) { seenMap.Delete(pick); seenHp.Delete(pick); }
		}
		int tile = hole;
		hole = -1;
		if (pick >= 0) { if (pick >= seenMap.Size()) pick = 0; h.run.maps[tile] = seenMap[pick]; h.run.Save(); }     // (none left: the same one comes back)
		bd.Put(tile, h.run, RSQAS_RoomArt.SkillBit());
		fore[tile] = 14;
		if (Head(tile)) Head(tile).A_StartSound("rsqas/boarddeal", CHAN_AUTO);
		Console.Printf("RSQAS hand board: %s in its place", h.run.maps[tile]);
		if (Offered(tile)) { art.Redo(); h.Offer(); }
	}
	double Far(int hp) const { return abs(log(max(1, hp) / double(max(1, holeHp)))); }

	// ---- PUNCHED TO PIECES
	void Smash(Vector3 hit, Vector3 v)
	{
		if (going >= 0 || smashed >= 0 || h.leaving) return;
		smashed = level.maptime;
		if (at >= 0) Show(-1);
		if (players[consoleplayer].mo) { players[consoleplayer].mo.A_StartSound("rsqas/boardslap", CHAN_AUTO); players[consoleplayer].mo.A_StartSound("rsqas/boardsmash", CHAN_AUTO); }
		Vector3 f = Flat(hit);
		double hard = clamp(v.Length() / PUNCH, 1.0, 2.2);
		// its sheet, in the pieces it was cut into (tools/arcade/poster_art.py)
		for (int i = 0; i < RSQAS_Shards.Count(); i++)
		{
			double x, z; [x, z] = RSQAS_Shards.At(i);
			let g = RSQAS_Shard(Actor.Spawn("RSQAS_Shard", bd.page.At(x, z, 0.3), NO_REPLACE));
			if (!g) continue;
			g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/RQSH%02d.png", i), TexMan.Type_Any);
			g.scale = (RSQAS_Shards.DOTW, RSQAS_Shards.DOTH); g.angle = bd.page.facing;
			g.Fly(Away(x - f.x, z - f.y, hard));
		}
		for (int i = 0; i < 15; i++)
		{
			int r, c; RowCol(i, r, c);
			let l = Loosen(i);
			if (l) l.Throw(Away(bd.TileX(r, c) - f.x, bd.TileZ(r, c) + RSQAS_RouteMap.TILE_H * 0.5 - f.y, hard) * 0.8);
		}
		for (int i = 0; i < bd.bits.Size(); i++) if (bd.bits[i]) bd.bits[i].Destroy();
		for (int i = 0; i < lead.Size(); i++) if (lead[i]) lead[i].Destroy();
		if (faceBack) faceBack.Destroy();
		if (faceSun) faceSun.Destroy();
		if (faceHim) faceHim.Destroy();
		Console.Printf("RSQAS hand board: punched to pieces");
	}
	Vector3 Away(double dx, double dz, double hard)
	{
		double d = max(3.0, sqrt(dx * dx + dz * dz)), k = hard * (0.6 + 22.0 / (d + 8)) * FRandom[rsqasfx](0.7, 1.25);
		return ((side * (dx / d) * k * 0.9 + face * (FRandom[rsqasfx](0.25, 0.95) * hard))     // (down and to the sides, not into his face)
			, dz / d * k * 0.9 + FRandom[rsqasfx](0.8, 2.4));
	}
}

// A MAP OFF THE BOARD: all its pieces as one flat thing, held by a hand or thrown
class RSQAS_LooseTile : Thinker
{
	Array<Actor> g; Array<double> ls, lf, lz, la;
	Vector3 c, vel, grip;
	Vector2 side, face;
	double yaw, yawSpin, handAng;
	int age;
	bool held;

	void Take(Vector3 at, Vector2 s, Vector2 f) { c = at; side = s; face = f; }
	void Add(Actor a)
	{
		if (!a) return;
		Vector3 d = a.pos - c;
		a.ChangeStatNum(Thinker.STAT_DEFAULT);
		g.Push(a); ls.Push(d.xy dot side); lf.Push(d.xy dot face); lz.Push(d.z); la.Push(a.angle);
	}
	void Hold(Vector3 tip, double ang) { held = true; grip = c - tip; handAng = ang; }
	void Follow(Vector3 tip, double ang) { c = tip + grip; yaw = Actor.DeltaAngle(handAng, ang); grip *= 0.9; }
	void Throw(Vector3 v) { held = false; vel = v * 1.25; yawSpin = FRandom[rsqasfx](-9, 9) + clamp(v.Length() * 4, 0, 16) * (Random[rsqasfx](0, 1) ? 1 : -1); age = 0; }

	override void Tick()
	{
		double k = 1;
		if (!held)
		{
			age++;
			c += vel; vel.z -= 0.22; yaw += yawSpin;
			let s = level.PointInSector(c.xy);
			double fz = s.floorplane.ZatPoint(c.xy) + 5;
			if (c.z < fz && vel.z < 0) { c.z = fz; vel.z *= -0.35; vel.xy *= 0.6; yawSpin *= 0.5; }
			k = clamp((80 - age) / 14.0, 0, 1);
			if (k <= 0) { for (int i = 0; i < g.Size(); i++) if (g[i]) g[i].Destroy(); Destroy(); return; }
		}
		double cs = cos(yaw), sn = sin(yaw);
		Vector2 s2 = (side.x * cs - side.y * sn, side.x * sn + side.y * cs), f2 = (face.x * cs - face.y * sn, face.x * sn + face.y * cs);
		for (int i = 0; i < g.Size(); i++)
		{
			if (!g[i]) continue;
			g[i].angle = la[i] + yaw;
			if (k < 1 && age % 2 == 0) g[i].scale *= 0.86;
			g[i].SetOrigin((c.xy + s2 * (ls[i] * k) + f2 * (lf[i] * k), c.z + lz[i] * k), true);
		}
	}
}

// a piece of its broken sheet
class RSQAS_Shard : RSQAS_CardGlyph
{
	Default { +ROLLSPRITE +ROLLCENTER }
	Vector3 go; double ys, rs; int lived;
	void Fly(Vector3 v) { go = v; ys = FRandom[rsqasfx](-16, 16); rs = FRandom[rsqasfx](-12, 12); }
	override void Tick()
	{
		lived++;
		if (lived > 96) { Destroy(); return; }
		Vector3 to = pos + go;
		go.z -= 0.22;
		double fz = level.PointInSector(to.xy).floorplane.ZatPoint(to.xy) + 2;
		if (to.z < fz && go.z < 0) { to.z = fz; go.z *= -0.3; go.xy *= 0.6; ys *= 0.4; rs *= 0.3; }
		angle += ys; roll += rs;
		if (lived > 80) scale *= 0.84;
		SetOrigin(to, true);
	}
}

// THE GRIP BUTTONS, read raw as Distance Grab reads them (its near.zs; its rsqdg_keys_* settings are used when it is loaded): a press
// is taken from the other mods only while that hand is on a map it could take hold of.
class RSQAS_Grips : EventHandler
{
	bool shut[2];               // the grip is closed on a map
	int near[2];                // the hand is on one it could take: until this tic. Each thing it is on says so every tic, and none says no: another's yes stands
	ui int eaten[2];            // which of its keys are down and were taken, a bit each
	static bool Down(int h) { let g = RSQAS_Grips(EventHandler.Find("RSQAS_Grips")); return g && h < 2 && g.shut[h]; }
	static void Ready(int h, bool r) { let g = RSQAS_Grips(EventHandler.Find("RSQAS_Grips")); if (g && h < 2 && r) g.near[h] = level.maptime + 2; }
	override void WorldLoaded(WorldEvent e) { shut[0] = shut[1] = false; near[0] = near[1] = 0; }
	// THE TRIGGER TAKES HOLD TOO (2026-12-23). With QuestZDoom's own default (vr_secondary_button_mappings on) the gun hand's grip is a shift key: no script is ever told of
	// it, and that hand could not take hold of anything. So on a thing it could take, the trigger is the grip, and does not fire. With the grip held as well the
	// engine sends the trigger under another key (447 becomes 446; the other hand's 42 becomes 56, its grip's 443 becomes 436): the hand is shut while any of them is down.
	// Which of a hand's keys this is, or -1
	ui static int Key(int h, int code)
	{
		let c = CVar.FindCVar(h ? "rsqdg_keys_off" : "rsqdg_keys_main");
		String s = c ? c.GetString() : h ? "443 436" : "446";
		s = s .. (h ? " 42 56" : " 447");
		Array<String> f; s.Split(f, " ", TOK_SKIPEMPTY);
		for (int i = 0; i < f.Size() && i < 30; i++) if (f[i].ToInt(10) == code) return i;
		return -1;
	}
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		bool d = e.Type == InputEvent.Type_KeyDown;
		for (int h = 0; h < 2; h++)
		{
			if (d ? near[h] < level.maptime && !eaten[h] : !eaten[h]) continue;
			int k = Key(h, e.KeyScan);
			if (k < 0) continue;
			int was = eaten[h];
			if (d) eaten[h] |= 1 << k; else if (was & (1 << k)) eaten[h] &= ~(1 << k); else continue;
			if ((was != 0) != (eaten[h] != 0)) EventHandler.SendNetworkEvent("rsqas_grip", h, eaten[h] != 0);
			return true;
		}
		return false;
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name ~== "rsqas_grip" && e.Args[0] >= 0 && e.Args[0] < 2 && e.Player == consoleplayer) shut[e.Args[0]] = e.Args[1] != 0;
	}
}
