// RSQ GITD Neon -- the handler. It owns three of each sector's additive colours (floor, ceiling, walltop) and writes
// a small code into them for the shaders (tools/shaders_src/common.glsl, THE CODE). It never writes glow: Glow In The
// Dark's own glow is what the wall shader reshapes, read by the engine straight from the sector.
//
//   bit 0      walltop: Neon Walls off
//   bit 1      Living Liquids off (every slot)
//   bits 2, 8-10  Liquid Variety: the pool's look 0..15 (bit 2 its low bit, bits 8-10 the rest; 0 the liquid's own)
//   bit 3      boss heartbeat (every slot; RSQ Miniboss says a miniboss lives)
//   bits 4-7   the room's flash: 1..7 white-gold (shots, splashes, the revive sweep), 8..15 a blast's heat 1..8
//   bit 11     DOWN (RSQ SlowMo: a player is DOWN), every slot
//
// A slot the map set itself (any channel above 15) is never touched. Only the sectors that change are written: a
// switch, the heartbeat or DOWN rewrites the map once; a flash or a blast writes its own rooms for a few tics.
//
// RIPPLES. A blast heats its room at once and the rooms round it a step later each (one step a doorway, 2 tics), up
// to BLAST_DEPTH steps out, each cooler; the revive sweep runs out the same way, white to gold, further and faster. Each
// room's heat drops 1 a tic, its flash 1 a tic.

class RSQNE_Handler : RSTL_Watcher
{
	const SL_FLOOR = 0;     // Sector.floor
	const SL_CEIL = 1;      // Sector.ceiling
	const SL_WALL = 2;      // Sector.walltop: every wall's additive colour unless the side has its own
	const FL_SPLASH = 7;    // a death in a liquid: the full white flash
	const FL_MUZZLE = 6;    // a shot: your room
	const FL_MUZZLE_NB = 3; //         the rooms next to it
	const HOT_MAX = 8;      // a blast's heat in its own room
	const BLAST_DEPTH = 5;  // how many doorways a blast's ripple crosses
	const BLAST_STEP = 2;   // tics a doorway
	const SWEEP_DEPTH = 12; // the revive sweep
	const SWEEP_STEP = 1;
	const BLAST_MERGE = 96; // blasts this close in the same 3 tics are one

	Array<int> own;        // per sector: bit n set = slot n carries the map's own colour (never touched)
	Array<int> cur;        // per sector * 3 + slot: the code on it now
	Array<int> fl;         // per sector: white flash 0..7
	Array<int> heat;       // per sector: a blast's heat 0..8
	Array<int> live;       // the sectors with a flash or heat
	Array<int> qSec, qTic, qLvl, qHot;   // ripple steps waiting for their tic
	Array<double> bX, bY;  // recent blasts (merging)
	Array<int> bTic;
	Array<Actor> shots;    // tracked explosive projectiles
	int key;               // the switches as last written; -1 none yet
	bool bossOn, downOn;
	bool testBoss, testDown;
	int showAt, showStep;    // Showcase: the next demo's tic, and which one
	int showBossTo, showDownTo, showShots;   // Showcase: heartbeat and DOWN held until these tics; shots left to fire
	Array<int> lastExtra;  // per player: extralight last tic (a gun's flash raises it: A_Light1/A_Light2)
	Array<int> lastAmmo;   // per player * 2 + hand: Ammo1 last tic
	Array<Weapon> lastWeap;
	Array<int> look;       // per sector: Liquid Variety's look 0..13 (0: none, the liquid's own look)
	int varSeed;           // the map's variety roll (kept in a saved game, so a load shows the same pools)

	transient Service bossSvc, smSvc, gdSvc;
	transient bool bossLooked, smLooked, gdLooked;
	bool preview;          // LIVE MENU (2026-12-15): this page is open, the world held still under it
	int previewWasFrozen;   //   the level's own freeze before (put back after)
	ui bool uiPreview;      //   the page as the menu side last told the play side
	transient ui Service gdUi;  //   RSQ Glow In The Dark's service, for "live.menu" (then GITD owns this page's freeze)
	transient ui bool gdUiLooked;
	int gdSerial;          // RSQ Glow In The Dark's "look.serial" as last seen (-1: not read yet on this map or load)

	// cached each tic from the cvars
	bool cNeon, cLiquids, cBoss, cSplash, cMuzzle, cBeacons, cBlast, cDown, cShow, cVariety, cSheen;

	static bool B(Name n, bool def)
	{
		let c = RSQGD_CvKeep.Find(n);
		return c ? c.GetBool() : def;
	}

	int ReadSwitches()
	{
		cNeon = rsqne_neon;
		cLiquids = rsqne_liquids;
		cBoss = rsqne_boss;
		cSplash = rsqne_splash;
		cMuzzle = rsqne_muzzle;
		cBeacons = false;   // Beacons are off for good (owner 2026-12-15 10:09: "well intentioned but disgusting", "just turn it off")
		cBlast = rsqne_blast;
		cDown = rsqne_down;
		cShow = rsqne_showcase;
		cVariety = rsqne_variety;
		cSheen = rsqne_sheen;
		return (cNeon ? 1 : 0) | (cLiquids ? 2 : 0) | (cBoss ? 16 : 0)
			| (cBeacons ? 32 : 0) | (cDown ? 128 : 0) | (cVariety ? 256 : 0) | (cSheen ? 512 : 0);
	}

	// ---------------------------------------------------------------- the code
	int Code(int i, int slot)
	{
		int c = 0;
		if (slot == SL_WALL && !cNeon) c |= 1;
		if (!cLiquids) c |= 2;
		if (!cLiquids && cSheen) c |= 4;     // Liquid Sheen: bit 2, free while Living Liquids is off (Variety needs it on)
		if (bossOn) c |= 8;
		int g = heat[i] > 0 ? 7 + heat[i] : fl[i];
		c |= g << 4;
		if (downOn) c |= 2048;
		if (cVariety && cLiquids && i < look.Size())
		{
			int lk = look[i];
			c |= ((lk & 1) << 2) | ((lk >> 1) << 8);
		}
		return c;
	}

	void Write(int i)
	{
		let s = Level.Sectors[i];
		for (int slot = 0; slot < 3; slot++)
		{
			if (own[i] & (1 << slot)) continue;
			int c = Code(i, slot);
			int k = i * 3 + slot;
			if (c == cur[k]) continue;
			s.SetAdditiveColor(slot, Color(255, c & 15, (c >> 4) & 15, (c >> 8) & 15));
			cur[k] = c;
		}
	}

	void WriteAll()
	{
		int n = own.Size();
		for (int i = 0; i < n; i++) Write(i);
	}

	// ---------------------------------------------------------------- the map
	// LIVE MENU (owner 2026-12-15): while this page (RSQNE_LiveMenu) is the current menu, alone, the menu stops pausing
	// the game (menuactive = Menu.OnNoPause; base.zs:225, p_tick.cpp:61) so each row shows its change behind the page,
	// and the world is frozen meanwhile (Level.setFrozen; WorldTick still runs, p_tick.cpp:91-97). Any other menu pauses
	// as before; a netgame is left alone; a map never starts or loads frozen by it.
	override void UiTick()
	{
		// with the experimental GITD loaded, it keeps this page live and owns the freeze: stand back (one owner)
		if (!gdUiLooked) { gdUiLooked = true; gdUi = FindSvc("RSQGD_Service"); }
		if (gdUi && gdUi.GetIntUI("live.menu") == 1)
		{
			if (uiPreview) { uiPreview = false; EventHandler.SendNetworkEvent("rsqne_preview", 0); }
			return;
		}
		bool want = !multiplayer && gamestate == GS_LEVEL && menuactive != Menu.Off && (Menu.GetCurrentMenu() is "RSQNE_LiveMenu");
		if (want && menuactive == Menu.On) menuactive = Menu.OnNoPause;
		if (want == uiPreview) return;
		if (!want && menuactive == Menu.OnNoPause) menuactive = Menu.On;
		uiPreview = want;
		EventHandler.SendNetworkEvent("rsqne_preview", want ? 1 : 0);
	}

	void SetPreview(bool on)
	{
		if (on == preview) return;
		preview = on;
		if (on) { previewWasFrozen = Level.isFrozen() & 1; Level.setFrozen(true); }
		else Level.setFrozen(previewWasFrozen != 0);
	}

	override void WorldUnloaded(WorldEvent e)
	{
		if (preview) SetPreview(false);
	}

	override void WorldLoaded(WorldEvent e)
	{
		// LIVING LIQUIDS AND LIQUID VARIETY OFF (owner 2026-12-16 14:18-14:19: "TURN IT OFF BY DEFAULT"): the new default, and once for a config that
		// already has it on (rsqne_cfgver 1); after that the menu decides.
		let ver = RSQGD_CvKeep.Get("rsqne_cfgver", players[consoleplayer]);
		if (ver && ver.GetInt() < 1)
		{
			let lq = RSQGD_CvKeep.Get("rsqne_liquids", players[consoleplayer]);
			let lv = RSQGD_CvKeep.Get("rsqne_variety", players[consoleplayer]);
			if (lq) lq.SetBool(false);
			if (lv) lv.SetBool(false);
			ver.SetInt(1);
		}
		// COMBO GLOW OFF (owner 2026-12-21 18:49, after a wall was measured 40% brighter ten kills into a fight: "COMBO GLOW"): the
		// new default, and once for a config that already has it on (rsqne_cfgver 3); after that the menu decides.
		// Generation 2 was build R1 of the same evening, which wrongly switched ten rows off, nine of them never asked for:
		// a config that R1 wrote (exactly 2) gets those nine back on here.
		if (ver && ver.GetInt() < 3)
		{
			if (ver.GetInt() == 2)
			{
				static const String back[] = { "rsqgd_mb", "rsqgd_mb_darken", "rsqgd_wave", "rsqgd_slowmo", "rsqne_blast", "rsqne_down", "rsqne_splash", "rsqne_muzzle", "rsqne_boss" };
				for (int i = 0; i < back.Size(); i++) { let c = RSQGD_CvKeep.Get(back[i], players[consoleplayer]); if (c) c.SetBool(true); }
			}
			let cg = RSQGD_CvKeep.Get("rsqgd_combo", players[consoleplayer]);
			if (cg) cg.SetBool(false);
			ver.SetInt(3);
			Console.Printf("RSQ Glow In The Dark: Combo Glow is off now. Its row is in Options > RSQ Glow In The Dark.");
		}
		if (preview) { Level.setFrozen(previewWasFrozen != 0); preview = false; }
		int n = Level.Sectors.Size();
		own.Clear(); cur.Clear(); fl.Clear(); heat.Clear(); live.Clear();
		qSec.Clear(); qTic.Clear(); qLvl.Clear(); qHot.Clear(); bX.Clear(); bY.Clear(); bTic.Clear(); shots.Clear();
		for (int i = 0; i < n; i++)
		{
			let s = Level.Sectors[i];
			int o = 0;
			for (int slot = 0; slot < 3; slot++)
			{
				Color c = s.AdditiveColors[slot];
				bool mine = c.r <= 15 && c.g <= 15 && c.b <= 15;
				if (!mine) o |= 1 << slot;
				// a new map starts at 0; a saved game keeps our codes in the sectors: read them back
				cur.Push((mine && e.IsSaveGame) ? (c.r | (c.g << 4) | (c.b << 8)) : 0);
			}
			own.Push(o);
			fl.Push(0);
			heat.Push(0);
		}
		bossOn = false;
		downOn = false;
		showAt = 0; showStep = 0; showBossTo = 0; showDownTo = 0; showShots = 0;
		key = -1;
		lastExtra.Clear(); lastAmmo.Clear(); lastWeap.Clear();
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			lastExtra.Push(0);
			lastAmmo.Push(-1); lastAmmo.Push(-1);
			lastWeap.Push(null); lastWeap.Push(null);
		}
		ReadSwitches();
		if (!e.IsSaveGame || varSeed == 0) varSeed = random[RSQNEVar](1, 0x7FFFFF);
		gdSerial = -1;           // the first read only records GITD's count: a load or a map start keeps its deal
		AssignLooks();
		// (Beacons are deleted, 2026-12-21: a ring or beam an old save carries removes itself, beacons.zs)
	}

	override void WorldTick()
	{
		if (own.Size() != Level.Sectors.Size()) return;
		int k = ReadSwitches();
		if (k != key)
		{
			key = k;
			WriteAll();
		}
		FollowGITD();
		Showcase();
		if ((Level.maptime & 7) == 0) PollBoss();
		if ((Level.maptime & 3) == 0) PollDown();
		if (cMuzzle) Muzzle();
		if (cBlast) WatchShots();
		RunRipples();
		Decay();
	}

	// ---------------------------------------------------------------- flashes and heat
	void Mark(int i)
	{
		if (fl[i] == 0 && heat[i] == 0) live.Push(i);
	}

	void Pulse(int i, int v)
	{
		if (i < 0 || i >= fl.Size() || fl[i] >= v) return;
		Mark(i);
		fl[i] = v;
		Write(i);
	}

	void Warm(int i, int v)
	{
		if (i < 0 || i >= heat.Size() || heat[i] >= v) return;
		Mark(i);
		heat[i] = v;
		Write(i);
	}

	void Decay()
	{
		for (int j = live.Size() - 1; j >= 0; j--)
		{
			int i = live[j];
			fl[i] = max(0, fl[i] - 1);
			heat[i] = max(0, heat[i] - 1);
			Write(i);
			if (fl[i] == 0 && heat[i] == 0) live.Delete(j);
		}
	}

	// A ripple out from a room: this room now, its neighbours a step later, and so on, each step weaker by fall.
	// Breadth first over the map's two-sided lines; the steps wait in the q* lists for their tic.
	void Ripple(int origin, int depth, int step, int top, int fall, bool hot)
	{
		int n = Level.Sectors.Size();
		if (origin < 0 || origin >= n) return;
		Array<int> dist, todo;
		dist.Resize(n);
		for (int i = 0; i < n; i++) dist[i] = -1;
		dist[origin] = 0;
		todo.Push(origin);
		for (int h = 0; h < todo.Size(); h++)
		{
			int i = todo[h];
			int d = dist[i];
			int lv = top - d * fall;
			if (lv <= 0) continue;
			if (d == 0) { if (hot) Warm(i, lv); else Pulse(i, lv); }
			else { qSec.Push(i); qTic.Push(Level.maptime + d * step); qLvl.Push(lv); qHot.Push(hot ? 1 : 0); }
			if (d >= depth) continue;
			let s = Level.Sectors[i];
			for (int l = 0; l < s.Lines.Size(); l++)
			{
				let ln = s.Lines[l];
				let o = ln.frontsector == s ? ln.backsector : ln.frontsector;
				if (!o) continue;
				int oi = o.Index();
				if (dist[oi] >= 0) continue;
				dist[oi] = d + 1;
				todo.Push(oi);
			}
		}
	}

	void RunRipples()
	{
		for (int j = qSec.Size() - 1; j >= 0; j--)
		{
			if (qTic[j] > Level.maptime) continue;
			if (qHot[j]) Warm(qSec[j], qLvl[j]); else Pulse(qSec[j], qLvl[j]);
			qSec.Delete(j); qTic.Delete(j); qLvl.Delete(j); qHot.Delete(j);
		}
	}

	// ---------------------------------------------------------------- LIQUID VARIETY
	// Each pool (liquid sectors joined by two-sided lines) takes one look for the map, dealt from a deck of the 13 looks
	// shuffled with the map's roll, so no two pools share a look until all 13 are out. A sector that shows a liquid fall
	// on one of its walls takes the look of the pool across that wall, or of the pool the fall's sector is part of; a
	// fall with no pool beside it gets the next card. Every other sector carries no look (0).
	const LOOKS = 13;

	static int Mix(int x)
	{
		x = (x ^ 61) ^ (x >>> 16);
		x *= 9;
		x ^= x >>> 4;
		x *= 0x27d4eb2d;
		x ^= x >>> 15;
		return x & 0x7FFFFFFF;
	}

	static bool IsFall(TextureID t)
	{
		if (!t.IsValid()) return false;
		String n = TexMan.GetName(t);
		n = n.MakeUpper();
		return Pre(n, "SFALL") || Pre(n, "BFALL") || Pre(n, "LFALL") || Pre(n, "GFALL") || Pre(n, "WFALL") || Pre(n, "SLMFAL")
			|| Pre(n, "BLODRIP") || Pre(n, "BLODGR") || Pre(n, "FIRELAV") || Pre(n, "FIREBLU") || Pre(n, "FIREMAG") || Pre(n, "FIREWAL");
	}

	static bool SideFalls(Side sd)
	{
		return sd && (IsFall(sd.GetTexture(Side.top)) || IsFall(sd.GetTexture(Side.mid)) || IsFall(sd.GetTexture(Side.bottom)));
	}

	void AssignLooks()
	{
		int n = Level.Sectors.Size();
		look.Clear();
		look.Resize(n);
		Array<int> deck;
		for (int k = 0; k < LOOKS; k++) deck.Push(k + 1);
		for (int k = LOOKS - 1; k > 0; k--)
		{
			int j = Mix(varSeed + k * 7919) % (k + 1);
			int sw = deck[k]; deck[k] = deck[j]; deck[j] = sw;
		}
		int dealt = 0;
		Array<bool> liq;
		liq.Resize(n);
		for (int i = 0; i < n; i++)
		{
			let s = Level.Sectors[i];
			liq[i] = IsLiquid(s.GetTexture(Sector.floor)) || IsLiquid(s.GetTexture(Sector.ceiling));
			look[i] = 0;
		}
		// pools: flood fill through two-sided lines between liquid sectors
		Array<int> todo;
		for (int i = 0; i < n; i++)
		{
			if (!liq[i] || look[i] != 0) continue;
			int lk = deck[dealt % LOOKS];
			dealt++;
			todo.Clear();
			todo.Push(i);
			look[i] = lk;
			for (int h = 0; h < todo.Size(); h++)
			{
				let s = Level.Sectors[todo[h]];
				for (int l = 0; l < s.Lines.Size(); l++)
				{
					let ln = s.Lines[l];
					let o = ln.frontsector == s ? ln.backsector : ln.frontsector;
					if (!o) continue;
					int oi = o.Index();
					if (!liq[oi] || look[oi] != 0) continue;
					look[oi] = lk;
					todo.Push(oi);
				}
			}
		}
		// falls: the sector that shows the fall (the side's own sector, whose walltop colour the wall takes)
		for (int l = 0; l < Level.Lines.Size(); l++)
		{
			let ln = Level.Lines[l];
			for (int sd = 0; sd < 2; sd++)
			{
				let sdef = ln.sidedef[sd];
				if (!SideFalls(sdef) || !sdef.sector) continue;
				int si = sdef.sector.Index();
				if (look[si] != 0) continue;
				let other = sd == 0 ? ln.backsector : ln.frontsector;
				if (other && look[other.Index()] != 0) look[si] = look[other.Index()];
				else { look[si] = deck[dealt % LOOKS]; dealt++; }
			}
		}
	}

	// ---------------------------------------------------------------- FOLLOWING GITD LIVE (2026-12-15)
	// RSQ Glow In The Dark (its experimental build) counts every rebuild of its look in RSQGD_Service "look.serial": a
	// re-roll, a new profile, Randomize Look or Colours, any glow setting from its menu. When the count moves, the pools
	// are dealt again from GITD's new seed, so the liquids change with the walls in the same tic. Without GITD, or with
	// a GITD that does not answer "look.serial" (-1), the deal stays the map's own, as before. The walls need nothing:
	// they read GITD's glow from the engine every frame.
	void FollowGITD()
	{
		if (!gdLooked) { gdLooked = true; gdSvc = FindSvc("RSQGD_Service"); }
		if (!gdSvc) return;
		int sr = gdSvc.GetInt("look.serial");
		if (sr < 0) return;
		if (gdSerial < 0) { gdSerial = sr; return; }
		if (sr == gdSerial) return;
		gdSerial = sr;
		int sd = gdSvc.GetInt("seed");
		varSeed = (Mix((sd < 0 ? 0 : sd) + sr * 7919) & 0x7FFFFF) | 1;
		AssignLooks();
		WriteAll();
	}

	// ---------------------------------------------------------------- BLASTS
	// Found four ways, one blast for all of them (BLAST_MERGE): RSQ Grenade's blast director spawning (RSQGN_Boom, a
	// grenade or a barrel), a barrel dying, anything hurt by an explosion (DMG_EXPLOSION: the blast's own spot), and a
	// tracked projectile going off (its MISSILE flag goes when it explodes) whose name says it blows up.
	void Blast(Vector3 at)
	{
		if (!cBlast) return;
		for (int j = bTic.Size() - 1; j >= 0; j--)
		{
			if (Level.maptime - bTic[j] > 3) { bX.Delete(j); bY.Delete(j); bTic.Delete(j); continue; }
			if ((at.xy - (bX[j], bY[j])).Length() < BLAST_MERGE) return;
		}
		bX.Push(at.x); bY.Push(at.y); bTic.Push(Level.maptime);
		let s = Level.PointInSector(at.xy);
		if (s) Ripple(s.Index(), BLAST_DEPTH, BLAST_STEP, HOT_MAX, 1, true);
	}

	static bool Explosive(Actor mo)
	{
		String n = mo.GetClassName();
		n = n.MakeUpper();
		return n.IndexOf("ROCKET") >= 0 || n.IndexOf("GRENADE") >= 0 || n.IndexOf("MISSILE") >= 0 || n.IndexOf("BFG") >= 0
			|| n.IndexOf("EXPLO") >= 0 || n.IndexOf("BOMB") >= 0 || n.IndexOf("MORTAR") >= 0 || n.IndexOf("NUKE") >= 0
			|| n.IndexOf("MINI") >= 0;
	}

	static bool IsBarrel(Actor mo)
	{
		if (mo is "ExplosiveBarrel") return true;
		String n = mo.GetClassName();
		n = n.MakeUpper();
		return !mo.bIsMonster && !mo.player && n.IndexOf("BARREL") >= 0;
	}

	// (told by the lighting's one watcher: rstl/events.zs RSTL_Watcher). Whether a missile explodes is its class's name alone, so it is
	// worked out once a class: every flying bullet of a True Bullets gun came through nine searches in its name.
	transient Map<Name, int> boomOf;
	override void Spawned(Actor mo)
	{
		if (!cBlast) return;
		Name n = mo.GetClassName();
		if (n == 'RSQGN_Boom') { Blast(mo.pos); return; }
		if (!mo.bMissile) return;
		int k = boomOf.GetIfExists(n);
		if (!k) { k = Explosive(mo) ? 2 : 1; boomOf.Insert(n, k); }
		if (k == 2) shots.Push(mo);
	}

	void WatchShots()
	{
		for (int j = shots.Size() - 1; j >= 0; j--)
		{
			let mo = shots[j];
			if (!mo) { shots.Delete(j); continue; }
			if (!mo.bMissile) { Blast(mo.pos); shots.Delete(j); }
		}
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!cBlast || !(e.DamageFlags & DMG_EXPLOSION)) return;
		let src = e.Inflictor ? e.Inflictor : e.Thing;
		if (src) Blast(src.pos);
	}

	// SPLASH FLARES: something dies standing in a liquid; its pool and the walls round it flare. A barrel's death is a blast.
	override void WorldThingDied(WorldEvent e)
	{
		let mo = e.Thing;
		if (!mo) return;
		if (cBlast && IsBarrel(mo)) Blast(mo.pos);
		if (!cSplash) return;
		let s = mo.CurSector;
		if (!s || mo.pos.z > s.floorplane.ZatPoint(mo.pos.xy) + 8) return;
		if (!IsLiquid(s.GetTexture(Sector.floor))) return;
		Pulse(s.Index(), FL_SPLASH);
	}

	static bool Pre(String n, String p) { return n.Left(p.Length()) == p; }

	// Doom's liquids by name, and the words other map packs use (Glow In The Dark's own rules, liquid.zs)
	static bool IsLiquid(TextureID t)
	{
		if (!t.IsValid()) return false;
		String n = TexMan.GetName(t);
		n = n.MakeUpper();
		if (n == "SLIME13" || n == "SLIME14" || n == "SLIME15" || n == "SLIME16") return false;
		if (Pre(n, "FWATER") || Pre(n, "SWATER") || Pre(n, "NUKAGE") || Pre(n, "LAVA") || Pre(n, "BLOOD") || Pre(n, "SLIME")
			|| Pre(n, "RROCK05") || Pre(n, "RROCK06") || Pre(n, "RROCK07") || Pre(n, "RROCK08")) return true;
		return n.IndexOf("NUK") >= 0 || n.IndexOf("LAVA") >= 0 || n.IndexOf("MAGMA") >= 0 || n.IndexOf("WATER") >= 0
			|| n.IndexOf("ACID") >= 0 || n.IndexOf("TOXIC") >= 0 || n.IndexOf("SLUDG") >= 0;
	}

	// MUZZLE PULSE: every shot (either hand) flashes your room's neon and, less, the rooms next to it. A shot is a
	// gun's flash (extralight up: A_Light1/A_Light2) or the held weapon's ammo going down.
	void Muzzle()
	{
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p]) continue;
			let pl = players[p];
			if (!pl.mo) continue;
			bool fired = pl.extralight > 0 && pl.extralight > lastExtra[p];
			lastExtra[p] = pl.extralight;
			for (int hand = 0; hand < 2; hand++)
			{
				let w = hand ? pl.OffhandWeapon : pl.ReadyWeapon;
				int a = (w && w.Ammo1) ? w.Ammo1.Amount : -1;
				int k = p * 2 + hand;
				if (a >= 0 && w == lastWeap[k] && a < lastAmmo[k]) fired = true;
				lastAmmo[k] = a;
				lastWeap[k] = w;
			}
			if (!fired || pl.mo.health <= 0) continue;
			Ripple(pl.mo.CurSector.Index(), 1, 1, FL_MUZZLE, FL_MUZZLE - FL_MUZZLE_NB, false);
		}
	}

	// ---------------------------------------------------------------- boss heartbeat
	void PollBoss()
	{
		bool on = false;
		if (cBoss)
		{
			if (testBoss || Level.maptime < showBossTo) on = true;
			else
			{
				if (!bossLooked) { bossLooked = true; bossSvc = FindSvc("RSQMB_Service"); }
				if (bossSvc) on = bossSvc.GetInt("miniboss") > 0;
			}
		}
		if (on != bossOn)
		{
			bossOn = on;
			WriteAll();
		}
	}

	// ---------------------------------------------------------------- DOWN (RSQ SlowMo)
	// While any player is DOWN ("down.any") every room drains toward Doom's pain red and throbs. When it ends with
	// every player alive (a revive), a white-to-gold sweep runs out through the map from each player.
	void PollDown()
	{
		bool on = false;
		if (cDown)
		{
			if (testDown || Level.maptime < showDownTo) on = true;
			else
			{
				if (!smLooked) { smLooked = true; smSvc = FindSvc("RSQSM_Service"); }
				if (smSvc) on = smSvc.GetInt("down.any") > 0;
			}
		}
		if (on == downOn) return;
		downOn = on;
		WriteAll();
		if (on) return;
		for (int p = 0; p < MAXPLAYERS; p++)
			if (playeringame[p] && players[p].mo && players[p].mo.health <= 0) return;   // a death, not a revive
		for (int p = 0; p < MAXPLAYERS; p++)
			if (playeringame[p] && players[p].mo) Ripple(players[p].mo.CurSector.Index(), SWEEP_DEPTH, SWEEP_STEP, 7, 0, false);
	}

	clearscope static Service FindSvc(String name)
	{
		let it = ServiceIterator.Find(name);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == name) return s;
		return null;
	}


	// ---------------------------------------------------------------- SHOWCASE
	// The Showcase row: every SHOW_EVERY tics the next demo plays round each player, so every reaction can be seen just
	// by walking round a map, no console and no other mods: a blast, the boss heartbeat (6 seconds), three muzzle
	// flashes, DOWN (4 seconds) and its revive sweep. A demo whose own row is off is skipped.
	const SHOW_EVERY = 315;   // 9 seconds
	const SHOW_FIRST = 105;   // the first one 3 seconds into a map, or after the row is turned on

	void Showcase()
	{
		if (!cShow)
		{
			showAt = 0;
			return;
		}
		if (showAt == 0) showAt = Level.maptime + SHOW_FIRST;
		if (showShots > 0 && (Level.maptime % 8) == 0)
		{
			showShots--;
			for (int p = 0; p < MAXPLAYERS; p++)
				if (playeringame[p] && players[p].mo) Ripple(players[p].mo.CurSector.Index(), 1, 1, FL_MUZZLE, FL_MUZZLE - FL_MUZZLE_NB, false);
		}
		if (Level.maptime < showAt) return;
		showAt = Level.maptime + SHOW_EVERY;
		for (int tries = 0; tries < 4; tries++)
		{
			int s = showStep;
			showStep = (showStep + 1) % 4;
			if (s == 0 && cBlast)
			{
				// a blast a little ahead of each player, so its room and the next ones light up in front of him
				for (int p = 0; p < MAXPLAYERS; p++)
				{
					if (!playeringame[p] || !players[p].mo) continue;
					let mo = players[p].mo;
					Blast(mo.pos + (Actor.AngleToVector(mo.angle, 96), 0));
				}
				return;
			}
			if (s == 1 && cBoss) { showBossTo = Level.maptime + 210; PollBoss(); return; }
			if (s == 2 && cMuzzle) { showShots = 3; return; }
			if (s == 3 && cDown) { showDownTo = Level.maptime + 140; PollDown(); return; }
		}
	}

	// ---------------------------------------------------------------- console tests (the test rig's; players use Showcase)
	// netevent rsqne_test_boss    the heartbeat on or off without RSQ Miniboss
	// netevent rsqne_test_flash   a white flash on every room
	// netevent rsqne_test_blast   a blast where you stand
	// netevent rsqne_test_down    DOWN on or off without RSQ SlowMo (off sweeps, as a revive)
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name ~== "rsqne_preview") { if (!multiplayer) SetPreview(e.Args[0] != 0); return; }
		if (e.Name ~== "rsqne_test_boss")
		{
			testBoss = !testBoss;
			Console.Printf("RSQ GITD Neon: test heartbeat %s", testBoss ? "on" : "off");
			PollBoss();
		}
		else if (e.Name ~== "rsqne_test_flash")
		{
			for (int i = 0; i < fl.Size(); i++) Pulse(i, FL_SPLASH);
		}
		else if (e.Name ~== "rsqne_test_blast")
		{
			let pl = players[e.Player].mo;
			if (pl) Blast(pl.pos);
		}
		else if (e.Name ~== "rsqne_test_down")
		{
			testDown = !testDown;
			Console.Printf("RSQ GITD Neon: test DOWN %s", testDown ? "on" : "off");
			PollDown();
		}
	}
}
