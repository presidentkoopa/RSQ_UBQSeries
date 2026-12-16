// RSEnv_Handler -- FancyWorld v3: ONE handler, no actor per texture spot.
//
// MAP LOAD (WorldLoaded, once per map; a hub re-entry keeps the saved emitters):
//   walls   every line side's top / mid / bottom texture: one Map lookup (RSEnv_Table). Hits are merged per (kind, 384-unit
//           cell) into ONE emitter at the length-weighted centre: a 12-line waterfall is one or two emitters, not 12 actors.
//   planes  every sector's floor and ceiling flat (and the level's sky flat): one emitter per sector, with its box.
//   doors   the owner's todo item 3 (doors.zs): door sectors get a sound sequence by their door texture.
//   v2 walked a 507 x 507 grid over the whole +-32k square (321,565 iterations, three BSP descents each) whatever the map,
//   and made one actor per 128-unit cell. Nothing here is a grid; the cost is O(lines + sectors).
//
// RUN TIME (WorldTick):
//   every 8 tics  the emitters near any player (a 1024-unit spatial hash, 3 x 3 cells around each player) are ranked by
//                 distance; the nearest RSE_VOICES of them (at most RSE_PER_KIND of one kind) get a VOICE: one pooled,
//                 inert actor playing that kind's loop. A plane's voice sits on the sector's nearest edge, or under the
//                 player while he is inside it (the area-sound behaviour, s_doomsound.cpp:939-962, with a pitch we control).
//   every tic     voices fade toward their volume (no clicks when one is handed to another emitter); liquid POPS are
//                 spawned as textured particles near players (no actors; pixel art per STYLE.md).
//   v2 kept one looping actor per textured line and per 128-unit liquid cell for the whole map (Freedoom 2: median 206,
//   up to 1,873 loops on one map), most of them evicted placeholders retried every tic (s_sound.cpp:1279-1283, :686).
//
// SERIES: RSQ SlowMo's "scale" pitches the voices down and thins the pops; RSQ Miniboss's "bossfight" ducks them. Both are
// asked by name, every 8 / 35 tics (nothing links; every mod still loads alone).
//
// MULTIPLAYER: voices are actors, so they are made only from synced data (players' positions, maptime). Pops are particles
// (never game state): they use the client RNG (crandom, 22_NETPLAY_SYNC 3.5) and the local density cvar. No consoleplayer.
class RSEnv_Handler : EventHandler
{
	const RSE_VOICES = 8;
	const RSE_PER_KIND = 2;
	const RSE_HEAR = 1400.0;        // a little past the stock rolloff's silence (1200, sndinfo.txt:51)
	const RSE_CELL = 1024.0;
	const RSE_MERGE = 384.0;
	const RSE_POP_NEAR = 900.0;

	// ---- emitters (saved with the level) ----------------------------------------------------------------------------------
	Array<int> emKind;
	Array<int> emSec;                  // plane emitter: sector index; wall emitter: -1
	Array<double> emX, emY, emZ;       // wall: length-weighted centre; plane: box centre
	Array<double> emW;                 // wall: total line length (merge weight); plane: box half-diagonal
	Array<double> bx0, by0, bx1, by1;  // plane emitters' boxes (walls: the point)

	// ---- voices (saved: actors) -------------------------------------------------------------------------------------------
	RSEnv_Voice voice[RSE_VOICES];
	int voiceEm[RSE_VOICES];
	double voiceVol[RSE_VOICES], voiceWant[RSE_VOICES];
	bool built;

	// ---- transient: rebuilt after a load -----------------------------------------------------------------------------------
	transient Map<int, int> kindOf;    // only needed while building
	transient Map<int, int> cellHead;  // hash cell -> first node + 1
	transient Array<int> nodeEm, nodeNext;
	transient bool hashed;
	transient Array<int> near;         // the last ranking's emitters (pops pick from these)
	transient Array<double> nearD;
	transient Array<int> popEm;        // the liquids among them, near enough for pops
	transient Array<int> seenStamp;
	transient int stamp;
	transient double popAcc, duck, pitch;
	transient Service smSvc, mbSvc;
	transient bool svcAsked;
	transient TextureID popTex[7];
	transient bool popTexDone;

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsReopen && built) return;     // hub re-entry: the saved emitters are this map's
		// World (rsenv_world, on): off, nothing is built and nothing ticks; the door sounds and the palette are their own rows
		let on = CVar.FindCVar('rsenv_world');
		if (on && !on.GetBool()) { built = false; emKind.Clear(); return; }
		double t0 = MSTimeF();
		Build();
		int doors = RSEnv_Doors.Assign();
		built = true;
		let dbg = CVar.FindCVar('rsenv_debug');
		if (dbg && dbg.GetBool())
			Console.Printf("RSEnv: %d emitters, %d door sectors given a material (%d lines, %d sectors) in %.1f ms",
				emKind.Size(), doors, level.Lines.Size(), level.Sectors.Size(), MSTimeF() - t0);
	}

	// ======================================================================================================================
	// MAP LOAD
	// ======================================================================================================================
	void Build()
	{
		emKind.Clear(); emSec.Clear(); emX.Clear(); emY.Clear(); emZ.Clear(); emW.Clear();
		bx0.Clear(); by0.Clear(); bx1.Clear(); by1.Clear();
		for (int i = 0; i < RSE_VOICES; i++) voiceEm[i] = -1;

		BuildKinds();

		// walls: one Map lookup per textured part, merged per (kind, cell)
		Map<int, int> merge;
		for (int i = 0; i < level.Lines.Size(); i++)
		{
			Line l = level.Lines[i];
			Vector2 mid = l.v1.p + l.delta * 0.5;
			double len = l.delta.Length();
			for (int s = 0; s < 2; s++)
			{
				Side sd = l.sidedef[s];
				if (!sd) continue;
				for (int p = 0; p < 3; p++)
				{
					TextureID tex = sd.GetTexture(p);
					if (!tex.IsValid()) continue;
					int k = kindOf.GetIfExists(int(tex));
					if (k <= 0 || !(RSEnv_Table.SURF[k] & RSEnv_Table.S_WALL)) continue;
					int key = (k << 24) ^ ((int(floor(mid.x / RSE_MERGE)) & 0xFFF) << 12) ^ (int(floor(mid.y / RSE_MERGE)) & 0xFFF);
					int e = merge.GetIfExists(key) - 1;
					if (e < 0)
					{
						e = AddEmitter(k, -1, 0, 0, sd.sector.floorplane.ZAtPoint(mid) + 32.0, 0);
						merge.Insert(key, e + 1);
					}
					emX[e] += mid.x * len; emY[e] += mid.y * len; emW[e] += len;
					break;           // one hit per side is enough (v2 spawned up to three, then culled them)
				}
			}
		}
		for (int e = 0; e < emKind.Size(); e++)
		{
			double w = max(emW[e], 1.0);
			emX[e] /= w; emY[e] /= w;
			bx0[e] = bx1[e] = emX[e]; by0[e] = by1[e] = emY[e];
		}

		// planes: one emitter per sector and plane
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			Sector sec = level.Sectors[i];
			int kf = kindOf.GetIfExists(int(sec.GetTexture(Sector.floor)));
			TextureID ct = sec.GetTexture(Sector.ceiling);
			int kc = (ct == skyflatnum) ? RSEnv_Table.K_SKY : kindOf.GetIfExists(int(ct));
			if (kf > 0 && !(RSEnv_Table.SURF[kf] & RSEnv_Table.S_FLOOR)) kf = 0;
			if (kc > 0 && !(RSEnv_Table.SURF[kc] & RSEnv_Table.S_CEIL)) kc = 0;
			if (kf <= 0 && kc <= 0) continue;
			double x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
			for (int j = 0; j < sec.lines.Size(); j++)
			{
				Line l = sec.lines[j];
				x0 = min(x0, min(l.v1.p.x, l.v2.p.x)); x1 = max(x1, max(l.v1.p.x, l.v2.p.x));
				y0 = min(y0, min(l.v1.p.y, l.v2.p.y)); y1 = max(y1, max(l.v1.p.y, l.v2.p.y));
			}
			if (x1 < x0) continue;
			double cx = (x0 + x1) * 0.5, cy = (y0 + y1) * 0.5;
			double r = 0.5 * (x1 - x0, y1 - y0).Length();
			if (kf > 0) { int e = AddEmitter(kf, i, cx, cy, sec.floorplane.ZAtPoint((cx, cy)), r); bx0[e] = x0; by0[e] = y0; bx1[e] = x1; by1[e] = y1; }
			if (kc > 0) { int e = AddEmitter(kc, i, cx, cy, sec.floorplane.ZAtPoint((cx, cy)), r); bx0[e] = x0; by0[e] = y0; bx1[e] = x1; by1[e] = y1; }
		}
		hashed = false;
	}

	// int(TextureID) -> kind, from RSEnv_Table's rows: about 120 CheckForTexture calls per map in all (v2: ~1 million on a
	// median Freedoom 2 map, 504 per line plus 40 per floor probe)
	void BuildKinds()
	{
		kindOf.Clear();
		Array<String> w;
		for (int k = 1; k < RSEnv_Table.K_COUNT; k++)
		{
			w.Clear();
			RSEnv_Table.NAMES[k].Split(w, " ", TOK_SKIPEMPTY);
			for (int i = 0; i < w.Size(); i++)
			{
				TextureID t = TexMan.CheckForTexture(w[i], TexMan.Type_Any);
				if (t.IsValid() && !kindOf.CheckKey(int(t))) kindOf.Insert(int(t), k);
			}
		}
	}

	int AddEmitter(int k, int sec, double x, double y, double z, double w)
	{
		emKind.Push(k); emSec.Push(sec); emX.Push(x); emY.Push(y); emZ.Push(z); emW.Push(w);
		bx0.Push(x); by0.Push(y); bx1.Push(x); by1.Push(y);
		return emKind.Size() - 1;
	}

	// the spatial hash: every emitter in every 1024-cell its box touches (a huge sector is capped at 16 x 16 cells)
	void Hash()
	{
		cellHead.Clear(); nodeEm.Clear(); nodeNext.Clear();
		seenStamp.Resize(emKind.Size());
		for (int e = 0; e < emKind.Size(); e++)
		{
			seenStamp[e] = 0;
			int cx0 = int(floor(bx0[e] / RSE_CELL)), cx1 = min(int(floor(bx1[e] / RSE_CELL)), cx0 + 15);
			int cy0 = int(floor(by0[e] / RSE_CELL)), cy1 = min(int(floor(by1[e] / RSE_CELL)), cy0 + 15);
			for (int cx = cx0; cx <= cx1; cx++)
			for (int cy = cy0; cy <= cy1; cy++)
			{
				int key = ((cx & 0xFFFF) << 16) | (cy & 0xFFFF);
				nodeEm.Push(e);
				nodeNext.Push(cellHead.GetIfExists(key) - 1);
				cellHead.Insert(key, nodeEm.Size());
			}
		}
		hashed = true;
	}

	// distance from p to an emitter: a wall's point, or a plane's box (0 inside it)
	double DistTo(int e, Vector2 p)
	{
		double dx = max(max(bx0[e] - p.x, p.x - bx1[e]), 0.0);
		double dy = max(max(by0[e] - p.y, p.y - by1[e]), 0.0);
		return (dx, dy).Length();
	}

	// ======================================================================================================================
	// RUN TIME
	// ======================================================================================================================
	transient CVar dbgCv;
	transient double dbgMs;
	transient int dbgPops;

	override void WorldTick()
	{
		if (!built || emKind.Size() == 0) return;
		if (!dbgCv) dbgCv = CVar.FindCVar('rsenv_debug');
		double t0 = (dbgCv && dbgCv.GetBool()) ? MSTimeF() : -1;
		Run();
		if (t0 < 0) return;
		dbgMs += MSTimeF() - t0;
		if (level.maptime % 350 == 349) { Console.Printf("RSEnv: WorldTick %.3f ms a tic (last 350 tics), %d emitters near, %d pops", dbgMs / 350, near.Size(), dbgPops); dbgMs = 0; dbgPops = 0; }
	}

	void Run()
	{
		if (!hashed) Hash();
		int t = level.maptime;
		if (!svcAsked) { svcAsked = true; FindServices(); }
		if (t % 35 == 0) duck = (mbSvc && mbSvc.GetInt("bossfight") == 1) ? 0.45 : 1.0;
		if (t % 8 == 0)
		{
			pitch = 1.0;
			if (smSvc) { int sc = smSvc.GetInt("scale"); if (sc > 0 && sc < 1000) pitch = 0.55 + 0.45 * (sc / 1000.0); }
			Rank();
			Assign();
			PopList();
		}
		Fade();
		Pops();
	}

	void FindServices()
	{
		let it = ServiceIterator.Find("RSQSM_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQSM_Service') smSvc = s;
		it = ServiceIterator.Find("RSQMB_Service");
		while (s = it.Next()) if (s.GetClassName() == 'RSQMB_Service') mbSvc = s;
		if (duck <= 0) duck = 1.0;
	}

	// the emitters near any player, nearest first (near / nearD)
	void Rank()
	{
		near.Clear(); nearD.Clear();
		stamp++;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			Vector2 p = players[pn].mo.pos.xy;
			int pcx = int(floor(p.x / RSE_CELL)), pcy = int(floor(p.y / RSE_CELL));
			for (int cx = pcx - 1; cx <= pcx + 1; cx++)
			for (int cy = pcy - 1; cy <= pcy + 1; cy++)
			{
				int n = cellHead.GetIfExists(((cx & 0xFFFF) << 16) | (cy & 0xFFFF)) - 1;
				while (n >= 0)
				{
					int e = nodeEm[n];
					n = nodeNext[n];
					double d = DistTo(e, p);
					if (d > RSE_HEAR) continue;
					if (seenStamp[e] == stamp)
					{
						int at = near.Find(e);           // a second player nearer than the first: keep the smaller
						if (at < near.Size() && d < nearD[at]) { near.Delete(at); nearD.Delete(at); } else continue;
					}
					seenStamp[e] = stamp;
					int i = 0;
					while (i < nearD.Size() && nearD[i] <= d) i++;
					if (i >= 48) continue;               // the ranking never needs more than this
					near.Insert(i, e); nearD.Insert(i, d);
					if (near.Size() > 48) { near.Pop(); nearD.Pop(); }
				}
			}
		}
	}

	void PopList()
	{
		popEm.Clear();
		for (int i = 0; i < near.Size(); i++)
		{
			int e = near[i];
			if (nearD[i] <= RSE_POP_NEAR && emSec[e] >= 0 && RSEnv_Table.POP[emKind[e]] != RSEnv_Table.P_NONE) popEm.Push(e);
		}
	}

	// the nearest RSE_VOICES emitters (RSE_PER_KIND of a kind) keep or get a voice; the rest fade out
	void Assign()
	{
		int want[RSE_VOICES];
		int nw = 0;
		int perKind[RSEnv_Table.K_COUNT];
		for (int k = 0; k < RSEnv_Table.K_COUNT; k++) perKind[k] = 0;
		for (int i = 0; i < near.Size() && nw < RSE_VOICES; i++)
		{
			int k = emKind[near[i]];
			if (perKind[k] >= RSE_PER_KIND) continue;
			perKind[k]++;
			want[nw++] = near[i];
		}
		// voices whose emitter is still wanted stay; the others fade out
		for (int v = 0; v < RSE_VOICES; v++)
		{
			if (voiceEm[v] < 0) continue;
			bool keep = false;
			for (int i = 0; i < nw; i++) if (want[i] == voiceEm[v]) { keep = true; want[i] = -1; break; }
			if (!keep) voiceWant[v] = 0;
			else { voiceWant[v] = duck; Place(v); }
		}
		// new emitters take free voices
		for (int i = 0; i < nw; i++)
		{
			if (want[i] < 0) continue;
			int v = 0;
			while (v < RSE_VOICES && voiceEm[v] >= 0) v++;
			if (v >= RSE_VOICES) break;
			if (!voice[v]) voice[v] = RSEnv_Voice(Actor.Spawn("RSEnv_Voice", (emX[want[i]], emY[want[i]], emZ[want[i]])));
			if (!voice[v]) break;
			voiceEm[v] = want[i];
			Place(v);
			voiceVol[v] = 0; voiceWant[v] = duck;
			voice[v].A_StartSound(RSEnv_Table.LOOP[emKind[want[i]]], CHAN_BODY, CHANF_LOOPING, 0.0);
		}
		for (int v = 0; v < RSE_VOICES; v++) if (voice[v] && voiceEm[v] >= 0) voice[v].A_SoundPitch(CHAN_BODY, pitch);
	}

	// a wall's voice sits on its centre; a plane's on the sector's edge nearest the nearest player, or under him inside it
	void Place(int v)
	{
		int e = voiceEm[v];
		if (e < 0 || !voice[v]) return;
		if (emSec[e] < 0) { voice[v].SetOrigin((emX[e], emY[e], emZ[e]), false); return; }
		Sector sec = level.Sectors[emSec[e]];
		Actor who = null;
		double best = 1e12;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			double d = DistTo(e, players[pn].mo.pos.xy);
			if (d < best) { best = d; who = players[pn].mo; }
		}
		if (!who) return;
		Vector2 p = who.pos.xy;
		Vector2 at = p;
		if (who.CurSector != sec)
		{
			double bd = 1e12;
			for (int j = 0; j < sec.lines.Size(); j++)
			{
				Line l = sec.lines[j];
				Vector2 a = l.v1.p;
				double ll = l.delta dot l.delta;
				double u = ll > 0 ? clamp(((p - a) dot l.delta) / ll, 0.0, 1.0) : 0.0;
				Vector2 q = a + l.delta * u;
				double d = (q - p).LengthSquared();
				if (d < bd) { bd = d; at = q; }
			}
		}
		voice[v].SetOrigin((at.x, at.y, sec.floorplane.ZAtPoint(at)), false);
	}

	void Fade()
	{
		for (int v = 0; v < RSE_VOICES; v++)
		{
			if (!voice[v] || voiceEm[v] < 0) continue;
			double w = voiceWant[v];
			if (voiceVol[v] == w) continue;
			voiceVol[v] = w > voiceVol[v] ? min(w, voiceVol[v] + 0.05) : max(w, voiceVol[v] - 0.05);   // 20 tics end to end
			voice[v].A_SoundVolume(CHAN_BODY, voiceVol[v]);
			if (voiceVol[v] <= 0 && w <= 0) { voice[v].A_StopSound(CHAN_BODY); voiceEm[v] = -1; }
		}
	}

	// ---- liquid pops: textured particles (no actors), STYLE.md pixel art, about rsenv_pops per second near players -------
	void Pops()
	{
		if (popEm.Size() == 0) return;
		CVar cv = CVar.FindCVar('rsenv_pops');
		double rate = cv ? cv.GetFloat() : 6.0;
		if (rate <= 0) return;
		if (pitch < 1.0) rate *= pitch * pitch;           // slow motion thins them
		popAcc += rate / TICRATE;
		if (popAcc < 1.0) return;
		if (!popTexDone) PopTextures();
		while (popAcc >= 1.0)
		{
			popAcc -= 1.0;
			int e = popEm[crandom[RSEnvPop](0, popEm.Size() - 1)];
			int art = RSEnv_Table.POP[emKind[e]];
			Sector sec = level.Sectors[emSec[e]];
			Vector2 p = (cfrandom[RSEnvPop](bx0[e], bx1[e]), cfrandom[RSEnvPop](by0[e], by1[e]));
			if (level.PointInSector(p) != sec)                // the box is not the sector: one more try, then one pop fewer
			{
				p = (cfrandom[RSEnvPop](bx0[e], bx1[e]), cfrandom[RSEnvPop](by0[e], by1[e]));
				if (level.PointInSector(p) != sec) continue;
			}
			bool light = art == RSEnv_Table.P_LAVA || art == RSEnv_Table.P_HOT;
			FSpawnParticleParams fp;
			fp.Texture = popTex[art];
			fp.Color1 = 0xFFFFFFFF;
			fp.Style = light ? STYLE_Add : STYLE_Normal;      // STYLE.md rule 8: additive only for light
			fp.Flags = SPF_LOCAL_ANIM | (light ? SPF_FULLBRIGHT : 0);
			fp.Lifetime = 10;                                  // 5 drawings x 2 tics (rule 6)
			fp.Size = 22;                                      // an 8 px frame at about 8 map units (17_PARTICLES_FX 3.2; rule 2)
			fp.Pos = (p.x, p.y, sec.floorplane.ZAtPoint(p) + 3);
			fp.StartAlpha = 1.0;
			fp.FadeStep = 0;                                   // rule 5: no alpha fade, the drawings end it
			level.SpawnParticle(fp);
			dbgPops++;
			if (crandom[RSEnvPop](0, 3) == 0)
				S_StartSoundAt(fp.Pos, light ? "rsenv/lava" : "rsenv/acid", CHAN_AUTO, 0, 1.0);
		}
	}

	void PopTextures()
	{
		static const String ART[] = { "", "RSEPLA1", "RSEPHO1", "RSEPNU1", "RSEPBL1", "RSEPSL1", "RSEPWA1" };
		for (int i = 1; i < 7; i++) popTex[i] = TexMan.CheckForTexture(ART[i], TexMan.Type_Any);
		popTexDone = true;
	}

	override void WorldUnloaded(WorldEvent e)
	{
		for (int v = 0; v < RSE_VOICES; v++) if (voice[v]) voice[v].A_StopSound(CHAN_BODY);
	}
}

// One pooled voice: inert, never ticks a state, not in the blockmap or a sector's thing list (nothing iterates it).
class RSEnv_Voice : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOSECTOR
		+NOGRAVITY
		+DONTSPLASH
		+NOTELEPORT
		+NOTONAUTOMAP
		RenderStyle "None";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}
