// RSQ_ArcadeSystems -- THE ROUTE MAP IN THE HAND (owner 2026-12-22 06:54, of the board he can touch: "slap a map to go": touch any
// map to see it as the big hologram; slap one of the two on offer to go; walking into a lane still works).
//
// It stood five meters high in the corner behind the stand, where nobody could reach it. Owner, 07:06: "that thing should be on a
// wall somewhere, we can walk up to i[t]": it hangs on the hall's west wall at arm's height, on the way from the stand to the
// left lane, the pit straight behind whoever stands at it. It has no words of its own but its name and the seed.
//   A HAND NEAR a map: the map comes forward to it, by itself.
//   TOUCHED: the pit's two holograms are put away and that map stands there alone, large, its name and counts before it. Touched
//     again, or either of the two on offer touched, or nothing touched for twenty seconds: the two come back.
//   SLAPPED (a hand going into the board at a slap's speed), one of the two on offer: it is knocked in, everything else on the
//     board goes dark, and in three quarters of a second you are there. Any other map slapped is only touched.
// Without a headset: look at a map from close by and press USE to see it; on one of the two on offer, USE again goes.
class RSQAS_HandBoard play
{
	const SIZE = 0.27;
	const X = -444.0; const Y = -16.0; const FOOT = 10.0;   // on the west wall (x -448), its lower edge over the floor
	const FAST = 1.5;           // units a tic, into the board: about 1.6 m a second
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

	static RSQAS_HandBoard Hang(RSQAS_Handler h, RSQAS_RoomArt art)
	{
		let b = new("RSQAS_HandBoard");
		b.h = h; b.art = art; b.at = -1; b.going = -1;
		b.bd = RSQAS_RouteMap.Stand(h.run, h.run.row == 0 ? 0 : h.prevCol, (X, Y, FOOT), (0, Y), SIZE);
		b.face = b.bd.page.near / RSQAS_RouteMap.HAND_NEAR; b.side = b.bd.page.right;
		for (int i = 0; i < 3; i++) { b.felt[i] = -9; b.tileOf[i] = -1; }
		return b;
	}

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
				if (abs(x - bd.TileX(r, c)) < RSQAS_RouteMap.STEP_X * 0.5 && z > bd.TileZ(r) - 3 && z < bd.TileZ(r) + RSQAS_RouteMap.TILE_H + 3) return RSQAS_Run.Index(r, c);
		return -1;
	}
	// a point of the room on the board: across, up, and how far before it (room units)
	Vector3 Flat(Vector3 p) const
	{
		Vector2 d = p.xy - (X, Y);
		return ((d dot side) / SIZE, (p.z - FOOT) / SIZE, d dot face);
	}

	// ONE HAND, every tic, as the memory card feels them (memcard.zs)
	void Feel(int i, Vector3 where, Vector3 feet, double ang, double pit)
	{
		int t = level.maptime;
		Vector3 rel = where - feet;
		bool fresh = felt[i] == t - 1;
		Vector3 v = fresh ? (rel - was2[i]) * 0.5 : (0, 0, 0);
		was2[i] = fresh ? was[i] : rel; was[i] = rel; felt[i] = t;
		// the fingers' end, or the gun's, and the hand: whichever of them is further in
		Vector3 tip = where + (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 7;
		Vector3 a = Flat(tip), b = Flat(where);
		if (Over(a.x, a.y) < 0 || (b.z < a.z && Over(b.x, b.y) >= 0)) a = b;
		double into = -((v.xy) dot face);                   // how fast it goes at the board
		int tile = a.z < 11 && a.z > -9 ? Over(a.x, a.y) : -1;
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
		if (bd.bits[bd.from[tile]]) bd.bits[bd.from[tile]].A_StartSound("rsqas/boardtouch", CHAN_AUTO);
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
		if (at >= 0 && bd.bits[bd.from[at]]) bd.bits[bd.from[at]].picnum = frame;
		if (tile >= 0 && bd.bits[bd.from[tile]]) { frame = bd.bits[bd.from[tile]].picnum; bd.bits[bd.from[tile]].picnum = TexMan.CheckForTexture("graphics/rsqas/RQTFW.png", TexMan.Type_Any); }
		at = tile;
		if (art.holoL) art.holoL.Away(tile >= 0);
		if (art.holoR) art.holoR.Away(tile >= 0);
		if (tile < 0) return;
		let d = bd.data[tile];
		int r = 0;
		while (RSQAS_Run.Index(r + 1, 0) <= tile) r++;
		big = RSQAS_Hologram.Build(d, (0, 96), 344, 208, h.run.row > r && h.run.Took(r, tile - RSQAS_Run.Index(r, 0)) ? "Y" : "C", 460);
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
		let g = bd.bits[bd.from[tile]];
		if (g) { g.A_StartSound("rsqas/boardslap", CHAN_AUTO); g.A_StartSound("rsqas/boardgo", CHAN_VOICE); }
		Show(-1);
		for (int i = 0; i < 15; i++) if (i != tile) for (int j = bd.from[i]; j < bd.to[i]; j++) if (bd.bits[j]) bd.bits[j].bInvisible = true;
		for (int j = 0; j < bd.from[0]; j++) if (j && bd.bits[j]) bd.bits[j].bInvisible = true;
		Console.Printf("RSQAS hand board: %s slapped", h.run.maps[tile]);
	}

	void Step()
	{
		if (!bd.done) { bd.Step(h.run, RSQAS_RoomArt.SkillBit(), level.maptime); return; }
		int t = level.maptime;
		if (going >= 0)
		{
			if (t - going == GO_IN)
			{
				int c = goTile - RSQAS_Run.Index(h.run.row, 0);
				h.Go(h.run.row > 0 && c == bd.prev + 1);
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
				else if (!turned) { Feel(0, mo.AttackPos, mo.pos, mo.AttackAngle, mo.AttackPitch); Feel(1, mo.OffhandPos, mo.pos, mo.OffhandAngle, mo.OffhandPitch); }
			}
			if (at >= 0 && t - shownAt > SHOWN) Show(-1);
			if (at >= 0) fore[at] = max(fore[at], 1.2);       // (the one shown stays forward)
		}
		if (big) big.Step();
		// the tiles: each goes back to its place, or stands where it was put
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
		if ((eye.xy - (X, Y)).Length() > 100) return;
		Vector2 d = (cos(mo.angle), sin(mo.angle));
		double toward = -(d dot face);
		if (toward < 0.2) return;
		double far = ((eye.xy - (X, Y)) dot face) / toward;
		if (far < 0) return;
		Vector3 p = Flat((eye.xy + d * far, eye.z - tan(mo.pitch) * far));
		int tile = Over(p.x, p.y);
		if (tile < 0) return;
		fore[tile] = max(fore[tile], 1.8);
		if (!press) return;
		if (Offered(tile) && at < 0) Slap(tile); else Touch(tile);
	}
}
