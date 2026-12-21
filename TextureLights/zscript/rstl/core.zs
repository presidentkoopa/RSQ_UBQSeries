// RSQ Texture Lights: lamps where the textures show lamps.
//
// Marisa's Texture Lights tested every pixel of every wall and every map unit of every sector as the map loaded, and
// put a dynamic light on each match: thousands of lights that QuestZDoom never draws (dynamic lights are off there
// until the player turns them on), and a load that an interpreter cannot afford. This one:
//   - finds a wall's lamps by arithmetic: the first repeat of the lamp's pixel along the wall, then one every
//     texture width (and the same down the wall); flats the same on their 64-unit grid;
//   - does it a few hundred lines a tic after the map starts, never in the load;
//   - keeps each lamp as a row of numbers, and only the lamps near a player become anything you can see;
//   - makes the lamp itself glow in the dark (a brightmap of its own pixels: GLDEFS.rstl), and paints the light
//     it throws onto the floor and the wall round it (zscript/rstl/sheets.zs): no dynamic lights needed, and a
//     real dynamic light is added from a small pool when the player has them on;
//   - lets you shoot a lamp out.

class RSTL_Handler : EventHandler
{
	const MAXREC = 6000;
	const LINES_A_TIC = 300;
	const SECS_A_TIC = 24;
	const SWEEP_N = 200;              // records looked at a tic
	const F_FLAT = 1;               // on a floor or ceiling (else a wall)
	const F_CEIL = 2;
	const F_DEAD = 4;               // shot out, or its texture changed
	const F_YIELD = 8;              // a liquid floor left to RSQ Glow In The Dark (zscript/rstl/service.zs)

	// ---- the table (RSTLDEFS), rebuilt each map: cheap, and a map may bring its own ----
	Array<int> tbTex;               // texture id
	Array<int> tbFirst, tbCount;    // its lamps in the hs arrays
	Array<int> hsX, hsY, hsCol, hsReach;
	Array<double> hsStr;
	Array<int> texSlot;             // texture id -> table row + 1 (0: no lamps)
	int packLamps;                  // lamps read from texture packs' own LTEXDEFS tables

	// ---- the lamps of this map (saved) ----
	Array<double> rX, rY, rZ, rNx, rNy;
	Array<int> rCol, rReach, rFlags, rSec, rLine, rTex;
	Array<double> rStr, rHalf;      // strength; how big its halo may be (room to the wall's ends)
	int nLamps;

	// ---- the build ----
	int bLine, bSec;                // next line, next sector; -1 when done
	bool built;
	double buildMs;
	Array<int> redo;                // lines whose texture changed

	// ---- showing ----
	int sweepAt;
	bool wasOn;
	Array<Actor> lights;            // the dynamic lights (a pool)
	Array<int> lightRec;
	int lightsAt;
	bool lightsOn;
	TextureID skyTex;

	static RSTL_Handler Get() { return RSTL_Handler(EventHandler.Find("RSTL_Handler")); }

	// ======================================================================================================
	// The table
	// ======================================================================================================
	void ReadTable()
	{
		tbTex.Clear(); tbFirst.Clear(); tbCount.Clear(); hsX.Clear(); hsY.Clear(); hsCol.Clear(); hsReach.Clear(); hsStr.Clear();
		Array<String> names; Array<int> kinds;
		Array<String> lines, tok;
		int lump = -1;
		Array<String> texts;
		while ((lump = Wads.FindLump("RSTLDEFS", lump + 1)) != -1) texts.Push(Wads.ReadLump(lump));
		// A TEXTURE PACK'S OWN TABLE (owner 2026-12-18 20:05: "here are the texture packs i mentioned earlier"; 17:40: "your
		// shader will need to learn some texture packs from me"). D3TX, OTEX for Classic Doom and Heretex each carry
		// Marisa Kirisame's Texture Lights and its table, LTEXDEFS: for every texture of THEIR art, where its lamps are.
		// Ours was read from the IWAD's art, so on their pictures our lamps sat in the wrong places. Every LTEXDEFS is
		// read here as if it were ours, after ours, and a texture it names loses the lamps our table gave it.
		// Its form: "NAME count [T|F]", then count lines "x y r g b radius [inner outer]" (a radius r lights about 1.6 r).
		String conv = "";
		int packs = 0, spots = 0, lt = -1;
		while ((lt = Wads.FindLump("LTEXDEFS", lt + 1)) != -1)
		{
			String ltx = Wads.ReadLump(lt);
			ltx.Replace("\r", ""); ltx.Replace("\t", " ");
			lines.Clear(); ltx.Split(lines, "\n", TOK_SKIPEMPTY);
			String nm = "", kd = "W";
			int left = 0;
			for (int i = 0; i < lines.Size(); i++)
			{
				if (lines[i].Left(1) == "#") continue;
				tok.Clear(); lines[i].Split(tok, " ", TOK_SKIPEMPTY);
				if (tok.Size() == 0) continue;
				if (left <= 0)
				{
					if (tok.Size() < 2) continue;
					nm = tok[0]; left = tok[1].ToInt(); kd = (tok.Size() > 2 && tok[2] ~== "F") ? "F" : "W";
					conv.AppendFormat("%s %s none\n", nm, kd);
				}
				else
				{
					left--;
					if (tok.Size() >= 6) { conv.AppendFormat("%s %s %s %s %s %s %s %d 1.0\n", nm, kd, tok[0], tok[1], tok[2], tok[3], tok[4], clamp(int(tok[5].ToDouble() * 1.6), 48, 320)); spots++; }
				}
			}
			packs++;
		}
		if (conv != "") texts.Push(conv);
		packLamps = spots;
		for (int tx = 0; tx < texts.Size(); tx++)
		{
			String txt = texts[tx];
			txt.Replace("\r", "");
			lines.Clear(); txt.Split(lines, "\n", TOK_SKIPEMPTY);
			for (int i = 0; i < lines.Size(); i++)
			{
				if (lines[i].Left(1) == "#") continue;
				tok.Clear(); lines[i].Split(tok, " ", TOK_SKIPEMPTY);
				if (tok.Size() < 3) continue;
				bool flat = tok[1] ~== "F";
				let id = TexMan.CheckForTexture(tok[0], flat ? TexMan.Type_Flat : TexMan.Type_Wall);
				if (!id.IsValid()) id = TexMan.CheckForTexture(tok[0], TexMan.Type_Any);
				if (!id.IsValid()) continue;
				int tid = int(id), row = -1;
				for (int k = tbTex.Size() - 1; k >= 0; k--) if (tbTex[k] == tid) { row = k; break; }
				if (tok[2] ~== "none") { if (row >= 0) tbCount[row] = 0; continue; }
				if (tok.Size() < 9) continue;
				int x = tok[2].ToInt(), y = tok[3].ToInt();
				int col = (clamp(tok[4].ToInt(), 0, 255) << 16) | (clamp(tok[5].ToInt(), 0, 255) << 8) | clamp(tok[6].ToInt(), 0, 255);
				if (row < 0 || tbFirst[row] + tbCount[row] != hsX.Size())
				{
					// a new texture, or one whose lamps are not at the end of the list: start a fresh run for it
					if (row >= 0)
					{
						int f = tbFirst[row], c = tbCount[row];
						tbFirst[row] = hsX.Size();
						for (int k = 0; k < c; k++) { hsX.Push(hsX[f + k]); hsY.Push(hsY[f + k]); hsCol.Push(hsCol[f + k]); hsReach.Push(hsReach[f + k]); hsStr.Push(hsStr[f + k]); }
					}
					else { row = tbTex.Size(); tbTex.Push(tid); tbFirst.Push(hsX.Size()); tbCount.Push(0); }
				}
				int at = -1;
				for (int k = 0; k < tbCount[row]; k++) if (hsX[tbFirst[row] + k] == x && hsY[tbFirst[row] + k] == y) at = tbFirst[row] + k;
				if (at < 0) { at = hsX.Size(); hsX.Push(x); hsY.Push(y); hsCol.Push(0); hsReach.Push(0); hsStr.Push(0); tbCount[row]++; }
				hsCol[at] = col; hsReach[at] = clamp(tok[7].ToInt(), 8, 512); hsStr[at] = clamp(tok[8].ToDouble(), 0.05, 1.0);
			}
		}
		int top = 0;
		for (int k = 0; k < tbTex.Size(); k++) if (tbTex[k] > top) top = tbTex[k];
		texSlot.Resize(top + 1);
		for (int k = 0; k <= top; k++) texSlot[k] = 0;
		for (int k = 0; k < tbTex.Size(); k++) if (tbCount[k] > 0) texSlot[tbTex[k]] = k + 1;
	}

	int Slot(TextureID t)
	{
		int i = int(t);
		return (i > 0 && i < texSlot.Size()) ? texSlot[i] - 1 : -1;
	}

	// ======================================================================================================
	// The build, a slice a tic
	// ======================================================================================================
	override void WorldLoaded(WorldEvent e)
	{
		skyTex = skyflatnum;
		if (rstl_nopaint == 3) return;      // TEST: the whole handler does nothing
		// THE NEW LOOKS ON, ONCE (owner 2026-12-18 19:02: "change our defaults to have the new features on, why the fuck do
		// you send me experimental with optins i have to go fuckin find"). A config that already holds the old numbers
		// would keep them whatever CVARINFO says, so the sixteenth build's set is written once (rstl_cfgver) and after
		// that the menu is the player's again: the wireframe's grid, kill pings, the neon's sliders. (Wireframe World was in
		// this set until 2026-12-21: step 20 below.)
		let cfg = RSTL_CvKeep.Find("rstl_cfgver");
		// 17 (owner 20:05: "let's table door numbers, turn them off"): Door Numbers off, once
		if (cfg && cfg.GetInt() < 17) { let dn = RSTL_CvKeep.Find("rstl_doornums"); if (dn) dn.SetBool(false); }
		if (cfg && cfg.GetInt() < 16)
		{
			static const String cn[] = { "rstl_grid", "rstl_neon", "rstl_neonpulse", "rstl_neonstatic", "rstl_gdcorner", "rstl_gdledge" };
			static const double cv[] = { 0.5, 1.3, 0.5, 0.2, 1.0, 1.0 };
			for (int i = 0; i < cn.Size(); i++) { let c = RSTL_CvKeep.Find(cn[i]); if (c) c.SetFloat(cv[i]); }
			let kp = RSTL_CvKeep.Find("rstl_killping");
			if (kp) kp.SetBool(true);
		}
		// 18 (owner 2026-12-19 06:23: "texture lights' dynamic lights: off by default, but keep the code and
		// fucntionality"): a config that already holds "on" would keep it whatever CVARINFO says, so it is switched off
		// here once; after that the menu row (Dynamic Lights) is the player's again.
		if (cfg && cfg.GetInt() < 18) { let dl = RSTL_CvKeep.Find("rstl_lights"); if (dl) dl.SetBool(false); }
		if (cfg && cfg.GetInt() < 17)
		{
			cfg.SetInt(17);
			Console.Printf("RSQ Texture Lights: the new looks are switched on (kill pings, neon pulse and static). Options > Glow In The Dark > Neon has them.");
		}
		// 19 (owner 2026-12-19 13:00: shadows leave the normal set, "a high end experimental and not recommended feature"): a
		// config that already holds them on is switched off once; after that the Shadows row is the player's again.
		if (cfg && cfg.GetInt() < 19)
		{
			let sh = RSTL_CvKeep.Find("rstl_shadow");
			if (sh && sh.GetFloat() > 0)
			{
				sh.SetFloat(0);
				Console.Printf("RSQ Texture Lights: Shadows are off now: a high-end, experimental feature, not recommended. Its row in the menu still has them.");
			}
			cfg.SetInt(19);
		}
		// 20 (owner 2026-12-21 14:55, playing on a fresh config: "GITD default is no wireworld, ok?"): the default was off in
		// CVARINFO and in the style Doom Arcade, but step 16 above wrote it to full on every new config. It no longer does, and a
		// config it did that to is put right once; after that the row (and the styles that use it) is the player's again.
		if (cfg && cfg.GetInt() < 20)
		{
			let bo = RSTL_CvKeep.Find("rstl_blackout");
			if (bo && bo.GetFloat() >= 1.0)
			{
				bo.SetFloat(0);
				Console.Printf("RSQ Texture Lights: Wireframe World is off now. Its slider is in Options > Glow In The Dark > Neon.");
			}
			cfg.SetInt(20);
		}
		ReadTable();
		FieldAsk();
		if (e.IsSaveGame || e.IsReopen) return;     // the lamps came back with the save
		bLine = 0; bSec = 0; built = false; nLamps = 0; yieldKey = -2;
	}

	void AddLamp(Vector3 p, Vector2 n, int flags, int hs, double scale, Sector sec, int line, int tex, double half)
	{
		if (rX.Size() >= MAXREC) return;
		if (!level.IsPointInLevel(p + (n.x * 2, n.y * 2, (flags & F_FLAT) ? ((flags & F_CEIL) ? -2 : 2) : 0))) return;
		rX.Push(p.x); rY.Push(p.y); rZ.Push(p.z); rNx.Push(n.x); rNy.Push(n.y);
		rCol.Push(hsCol[hs]); rReach.Push(int(min(320.0, hsReach[hs] * scale))); rStr.Push(min(1.0, hsStr[hs] * sqrt(scale)));
		rFlags.Push(flags); rSec.Push(sec.Index()); rLine.Push(line); rTex.Push(tex); rHalf.Push(half);
		nLamps++;
	}

	// One part of one side of a wall. top is where the texture's first row sits, lo..hi the part's solid span.
	void WallPart(Line l, int si, int part, double top, double lo, double hi, Sector sec)
	{
		Side s = l.sidedef[si];
		TextureID t = s.GetTexture(part);
		int row = Slot(t);
		if (row < 0 || hi - lo < 4) return;
		Vector2 sz = TexMan.GetScaledSize(t);
		if (sz.x < 1 || sz.y < 1) return;
		double xs = s.GetTextureXScale(part), ys = s.GetTextureYScale(part);
		if (xs == 0) xs = 1;
		if (ys == 0) ys = 1;
		double xo = s.GetTextureXOffset(part), yo = s.GetTextureYOffset(part);
		double len = l.delta.Length();
		Vector2 dir = l.delta / len, from = l.v1.p;
		if (si) { dir = -dir; from = l.v2.p; }
		Vector2 nrm = (dir.y, -dir.x);                 // toward the side that sees this wall
		double stepX = sz.x / xs, stepY = sz.y / ys;
		for (int h = tbFirst[row]; h < tbFirst[row] + tbCount[row]; h++)
		{
			// Lamps closer together than most of their reach are one lamp: every k-th is kept, and reaches further.
			double want = hsReach[h] * 0.8;
			int kx = max(1, int(ceil(want / stepX))), ky = max(1, int(ceil(want / stepY)));
			double sx = stepX * kx, sy = stepY * ky;
			double d0 = ((hsX[h] - xo) % sz.x + sz.x) % sz.x / xs;
			double z0 = top - ((hsY[h] - yo) % sz.y + sz.y) % sz.y / ys;
			if (kx > 1) d0 += stepX * (kx / 2);
			// the first repeat at or under the part's top
			if (z0 > hi) z0 -= stepY * ceil((z0 - hi) / stepY);
			double grow = sqrt(double(min(kx, 3) * min(ky, 3)));
			for (double z = z0; z >= lo; z -= sy)
			{
				if (z > hi - 1 || z < lo + 1) continue;
				for (double d = d0; d < len; d += sx)
				{
					if (d < 1 || d > len - 1) continue;
					double room = min(min(d, len - d), min(z - lo, hi - z)) + 10;
					AddLamp((from + dir * d + nrm, z), nrm, 0, h, grow, sec, l.Index() * 8 + si * 4 + part, int(t), room);
				}
			}
		}
	}

	void DoLine(Line l)
	{
		Sector fs = l.frontsector, bs = l.backsector;
		if (!fs || !l.sidedef[0]) return;
		Vector2 at = l.v1.p;
		double fc = fs.ceilingplane.ZatPoint(at), ff = fs.floorplane.ZatPoint(at);
		bool pegTop = !(l.flags & Line.ML_DONTPEGTOP), pegBot = !(l.flags & Line.ML_DONTPEGBOTTOM);
		if (!bs || !l.sidedef[1])
		{
			// one-sided: the texture hangs from the ceiling, or stands on the floor when lower unpegged
			TextureID t = l.sidedef[0].GetTexture(Side.mid);
			if (Slot(t) < 0) return;
			Vector2 tsz = TexMan.GetScaledSize(t);
			double th = tsz.y / max(0.01, l.sidedef[0].GetTextureYScale(Side.mid));
			WallPart(l, 0, Side.mid, pegBot ? fc : ff + th, ff, fc, fs);
			return;
		}
		if (fs == bs) return;
		double bc = bs.ceilingplane.ZatPoint(at), bf = bs.floorplane.ZatPoint(at);
		for (int si = 0; si < 2; si++)
		{
			double mc = si ? bc : fc, mf = si ? bf : ff;        // this side's sector
			double oc = si ? fc : bc, of = si ? ff : bf;        // the other one
			Sector sec = si ? bs : fs;
			if (mc > oc + 3 && sec.GetTexture(Sector.ceiling) != skyTex)
			{
				// upper: its bottom row sits on the other ceiling, or it hangs from this one when upper unpegged
				TextureID t = l.sidedef[si].GetTexture(Side.top);
				if (Slot(t) >= 0)
				{
					Vector2 tsz = TexMan.GetScaledSize(t);
					double th = tsz.y / max(0.01, l.sidedef[si].GetTextureYScale(Side.top));
					WallPart(l, si, Side.top, pegTop ? oc + th : mc, oc, mc, sec);
				}
			}
			if (of > mf + 3)
			{
				// lower: hangs from the other floor, or from this ceiling when lower unpegged
				if (Slot(l.sidedef[si].GetTexture(Side.bottom)) >= 0)
					WallPart(l, si, Side.bottom, pegBot ? of : mc, mf, of, sec);
			}
		}
	}

	// A floor or a ceiling: the lamp's pixel repeats every texture width on the map's own grid (a flat's row 0 is
	// its north edge: v runs south). Lamps nearer than most of their reach are thinned to every k-th, as on walls.
	void DoPlane(Sector s, int which)
	{
		TextureID t = s.GetTexture(which);
		int row = Slot(t);
		if (row < 0 || t == skyTex) return;
		bool ceil = which == Sector.ceiling;
		if ((ceil ? s.ceilingplane.isSlope() : s.floorplane.isSlope()) || s.lines.Size() < 3) return;
		Vector2 sz = TexMan.GetScaledSize(t);
		double xs = s.GetXScale(which), ys = s.GetYScale(which);
		if (xs == 0) xs = 1;
		if (ys == 0) ys = 1;
		double stepX = sz.x / xs, stepY = sz.y / ys;
		if (stepX < 8 || stepY < 8) return;
		double x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			x0 = min(x0, min(l.v1.p.x, l.v2.p.x)); x1 = max(x1, max(l.v1.p.x, l.v2.p.x));
			y0 = min(y0, min(l.v1.p.y, l.v2.p.y)); y1 = max(y1, max(l.v1.p.y, l.v2.p.y));
		}
		double xo = s.GetXOffset(which), yo = s.GetYOffset(which);
		double z = ceil ? s.ceilingplane.ZatPoint((x0, y0)) : s.floorplane.ZatPoint((x0, y0));
		int flags = F_FLAT | (ceil ? F_CEIL : 0);
		for (int h = tbFirst[row]; h < tbFirst[row] + tbCount[row]; h++)
		{
			double want = max(hsReach[h] * 1.6, 192.0);       // a lit ceiling is one pool every few panels, not one a panel
			int kx = max(1, int(ceil(want / stepX))), ky = max(1, int(ceil(want / stepY)));
			double sx = stepX * kx, sy = stepY * ky;
			// the lattice is anchored to the map, so the thinning keeps the same lamps whatever the sector's shape
			double fx = floor((x0 + xo) / sx) * sx - xo + hsX[h] / xs + (kx > 1 ? stepX * (kx / 2) : 0);
			double fy = floor((-y1 + yo) / sy) * sy - yo + hsY[h] / ys + (ky > 1 ? stepY * (ky / 2) : 0);
			double grow = sqrt(double(min(kx, 3) * min(ky, 3)));
			for (double v = fy; v <= -y0 + sy; v += sy)
			{
				double y = -v;
				if (y < y0 || y > y1) continue;
				for (double x = fx; x <= x1; x += sx)
				{
					if (x < x0) continue;
					if (level.PointInSector((x, y)) != s) continue;
					AddLamp((x, y, z), (0, 0), flags, h, grow, s, -1, int(t), hsReach[h] * grow);
				}
			}
		}
	}

	void BuildSlice()
	{
		double t0 = MSTimeF();
		if (bLine >= 0)
		{
			int end = min(bLine + LINES_A_TIC, level.lines.Size());
			for (; bLine < end; bLine++) DoLine(level.lines[bLine]);
			if (bLine >= level.lines.Size()) bLine = -1;
		}
		else if (bSec >= 0)
		{
			int end = min(bSec + SECS_A_TIC, level.sectors.Size());
			for (; bSec < end; bSec++) { DoPlane(level.sectors[bSec], Sector.floor); DoPlane(level.sectors[bSec], Sector.ceiling); }
			if (bSec >= level.sectors.Size()) bSec = -1;
		}
		buildMs += MSTimeF() - t0;
		if (bLine < 0 && bSec < 0)
		{
			built = true;
			lampSig++; yieldDirty = true;
			if (rstl_debug) Console.Printf("RSTL built: %d lamps from %d lines and %d sectors in %.2f ms over %d tics (%d textures with lamps)", nLamps, level.lines.Size(), level.sectors.Size(), buildMs, level.maptime, tbTex.Size());
		}
	}
}
