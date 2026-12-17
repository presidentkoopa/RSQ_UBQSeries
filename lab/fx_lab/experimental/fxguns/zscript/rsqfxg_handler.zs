// RSQ FX Lab: Guns -- THE GUN'S COLOURS (owner 2026-12-15 06:44-06:45). One meaning per colour, never shared:
//   reserved   LegenDoom's legendary bands and the gold skin: green, blue, purple, orange, gold (a legendary's look only)
//   (orange    Heat: removed 2026-12-15; orange is a legendary colour and there is no heat mechanic)
//   red        Ammo Red: from two thirds of a magazine a red neon glitch (lab RS_Glitch.fp) breaks through, wilder each step to the last round;
//              Empty Glitch: the empty magazine keeps the red glitch skin (red band + Gold Shimmer shader), steady
//   cyan       Headshot Pulse: one quick pulse on the gun that fired (RS Score's crit cyan, Score/TEXTCOLO.txt:84 #40E0F0)
//   white      Level-Up Sweep: one white sweep down the gun whose Gun Bonsai level filled
//   ice        Life-Up Pulse: one pulse on both guns for a Score life (Score's own +1UP flash, Score/.../handler.zs:1115
//              "C0 E0 FF"; pale, near white, none of the reserved colours)
// States are slow and steady (nothing blinks while shooting); events are single beats over the top, then gone. A reload
// has no look of its own: the red drains as the magazine fills. Streak, rarity, reload-flash and low-ammo colours are gone.
// RSQ FX Lab: Guns -- the handler: every effect of the pack, found by name, never by a hard dependency.
//
//   OVERHEAT        BD22 VR Reloaded's Minigun and Plasma Gun (and their Purist and off-hand copies) heat as they fire:
//                   each shot (ammo leaving that gun) adds heat, it cools after a pause, and the gun's MODEL SKIN is
//                   swapped through four heat copies with A_ChangeModel (QZD 17.3 has it: actor.zs). Each copy carries
//                   the Overheat material shader at a fixed RS_HEAT_LEVEL (GLDEFS): a stock material shader cannot read
//                   a cvar or an actor, so the heat lives here and the skin is the dial. After a long burst the barrel
//                   smokes and shimmers.
//   STANDING LOOK   a legendary's LegenDoom rarity is the base colour (lab shimmer and glint); Gun Bonsai's elements
//                   (via GBOVR's RSQGB_Service) ride on top: fire and lightning as veins, acid and poison as a creeping
//                   coat, in Gun Bonsai's own colours; two of one kind take turns. RS_LegendFX.fp draws every combination.
//   GOLD SHIMMER    a gun holding a LegenDoom legendary (BD22 VR Reloaded's rsld: RSLDP_Service "ld_legend") wears a
//                   gold copy of its skin under the Gold Shimmer shader (the same skin swap), when it is not hot.
//                   A skin override is per actor, so the swap is made only while every layer the gun owns shows the
//                   gun's own mesh (rsqfxg_table.zs): its fist, kick, grenade and hands keep theirs. Gun Cards' card on
//                   the off-hand gun keeps its own from model slot 6 (LayersOk, CardsShareSlot).
//   LEGENDARY TRAILS a legendary gun's projectiles leave a glow trail in the rarity's color (LegenDoom's: green, blue,
//                   purple, orange); its hitscan shots draw a pixel tracer dash from the muzzle to the puff.
//   SLOWMO TRAILS   while RSQ SlowMo has time slowed (RSQSM_Service "scale"), projectiles leave smoke and air ripples
//                   and hitscan shots draw tracers that fly at the world's speed.
//   THE SKY         (owner 2026-12-14: "what is this sky smoke stuff? i hate it") no tracer is drawn to a shot that ends
//                   at the sky, no trail piece or ripple is laid near a sky ceiling or high in a sky sector's air, and the
//                   trails are short and thin (gone in about 8 to 10 tics); Force Lightning's crackle skips the sky too.
//   SABER EXTRAS    OFF BY DEFAULT, its own switch apart from the master (owner 2026-12-14 15:02: he likes the saber's
//                   own clash effects, crossing the sabers above all; anything here is a second option, never a
//                   replacement). Only ADDS: RSQ Saber's clashes and blocked shots (its UBQS_Ping playing a clash
//                   sound, its UBQS_ClashFlash star) get an extra spark shower and white-hot star; Force Lightning
//                   (its UBQS_LightningBeam) extra crackle. The saber's own actors are read, never changed or hidden.
//   FORCE LIGHTNING (NEW LOOK) OFF BY DEFAULT, rsqfxgx_flightning, its own switch (not under the master, not the saber
//                   extras): the owner's Force Lightning animation, pixelized, as a spray of forking violet bolts laid
//                   from the casting hand along each of RSQ Saber's UBQS_LightningBeam hops (RSQFXG_FLSpray, a 3-plane
//                   mesh: rsqfxgx_flightning.zs), arcs crawling over the struck body, sparks where it lands and a glow
//                   at the fingers. Drawn on top of the saber's own lightning, which is never changed or hidden.
// Switches: rsqfxgx_on (master of the guns' effects, on), rsqfxgx_overheat, rsqfxgx_legtrails, rsqfxgx_slowtrails, rsqfxgx_gold
// (each off until the owner turns it on); rsqfxgx_saber, rsqfxgx_flightning (off, their own). Shots are read one tic late (the tic's hitscans and new missiles are queued and resolved at the next
// WorldTick), so the hand that fired is known: the one whose gun lost ammo.

class RSQFXG_Handler : EventHandler
{
	const CAP = 150;          // FX Lab Guns effects alive at once; the oldest goes first
	const MAXTRACK = 24;      // projectiles followed for trails
	const HANDS = 16;         // MAXPLAYERS * 2
	const LEN = 72.0;         // the tracer dash: XGT? is 24 pixels, drawn 3 units each
	const SPEED = 150.0;      // the tracer's speed, map units a tic at full world speed
	const SPACE = 24.0;       // trail puffs: one per this much flight (thin: owner 2026-12-14, no smoke clouds)
	const HIGH = 128.0;       // in a sector under the sky, no trail piece higher than this above the floor

	Array<RSQFXG_Fx> live;

	// this tic's shots, resolved next tic
	Array<Actor> hsBy;
	Array<double> hsAx, hsAy, hsAz, hsBx, hsBy2, hsBz;
	Array<Actor> misNew;
	Array<double> misX, misY, misZ;
	// projectiles followed for trails
	Array<Actor> trMis;
	Array<int> trCol, trRar;
	Array<double> trLx, trLy, trLz, trAcc, trRip;
	// RSQ Saber
	Array<Actor> pings, sfxNew, beams;
	Array<RSQFXG_FLSpray> flSpray;   // New Force Lightning: one spray per live bolt hop (rsqfxgx_flightning.zs)
	Array<Actor> flTarget;           // the body each spray lands on, looked up every few tics
	int clashTic;
	double clashX, clashY, clashZ;

	// per hand (player * 2 + 0 main / 1 off)
	Array<Weapon> hw;
	Array<int> la1, la2, applied, tIdx, lastShot, dropT;
	Array<double> heat, mRelX, mRelY, mRelZ, mAng;
	Array<Weapon> modded;     // guns wearing one of our skins now
	// the event beats (2026-12-15): per hand, the beat playing (EV_*) and the tic it began; per player, the Score lives
	// last seen (-1 not read yet); blows by a player, checked with Score one tic later (its verdict covers this tic or the last)
	Array<int> evKind, evStart;
	Array<int> elKind, elTic;   // the Gun Bonsai element on each hand's gun (0 none), asked every 35 tics
	Array<int> lastLives;
	Array<Actor> hdMon;
	Array<int> hdPn, hdTic;
	// heat kept per gun while it is put away
	Array<Weapon> keptW;
	Array<double> keptH;

	// legendaries, asked by class name every 35 tics
	Array<Name> ldCls;
	Array<int> ldRar, ldTic;

	transient bool ready;
	transient Service sm, ld, scoreSvc, gbSvc;
	transient bool scoreLooked, gbLooked;
	transient double w;
	transient Array<int> sStar, sDash, sGlow;   // sStar: the saber clash's star, 0 yellow, 5 white (others -1)
	transient int sSpark, sArc, sBurst, sSmoke, sWisp, sRing, sHaze, sClashStar, sTNT;
	transient int sFArc, sFBurst, sFSpark, sFGlow;
	transient Array<int> allowKeys, allowAt, allowN, otherSpr, otherAt, otherN;   // per table row, built on first use
	transient Array<int> hideKeys, hideMasks, hideAt, hideN;                       // per table row: the frames that hide surfaces (Hide[])
	Array<int> hidden;                                                             // per hand: the surfaces hidden when its look was put on
	transient Array<Name> tCls;
	transient Array<Name> aliasCls;           // the other weapon sets' gun classes (rsqfxg_alias.zs) ...
	transient Array<int> aliasRow;            // ... and the table row each wears
	transient bool aliasBuilt;
	transient Array<bool> isCard;   // by sprite index: Gun Cards' small card (RSQFXG_Table.Cards)
	transient int cardShare;        // the loaded card in the guns' model slot 0: -1 not read yet, 0 no, 1 yes

	// ---------------------------------------------------------------------------------------------- setup
	void Init()
	{
		if (ready) return;
		ready = true;
		sm = RSQFXG_Clock.Find();
		let it = ServiceIterator.Find("RSLDP_Service");
		ld = it.Next();
		static const Name STAR[] = { 'XGSY', 'None', 'None', 'None', 'None', 'XGSW' };
		static const Name DASH[] = { 'XGTY', 'XGTO', 'XGTB', 'XGTG', 'XGTP', 'XGTW' };
		static const Name GLOW[] = { 'XGEO', 'XGEO', 'XGEB', 'XGEG', 'XGEP', 'XGEB' };
		sStar.Clear(); sDash.Clear(); sGlow.Clear();
		for (int i = 0; i < 6; i++)
		{
			sStar.Push(STAR[i] == 'None' ? -1 : Actor.GetSpriteIndex(STAR[i]));
			sDash.Push(Actor.GetSpriteIndex(DASH[i]));
			sGlow.Push(Actor.GetSpriteIndex(GLOW[i]));
		}
		sSpark = Actor.GetSpriteIndex('XGPS');
		sArc = Actor.GetSpriteIndex('XGLA');
		sBurst = Actor.GetSpriteIndex('XGLB');
		sSmoke = Actor.GetSpriteIndex('XGK1');
		sWisp = Actor.GetSpriteIndex('XGK2');
		sRing = Actor.GetSpriteIndex('XGRW');
		sHaze = Actor.GetSpriteIndex('XGHZ');
		sClashStar = Actor.GetSpriteIndex('UXST');   // RSQ Saber's clash flash (UBQS_ClashFlash); -1 without the saber
		sTNT = Actor.GetSpriteIndex('TNT1');
		sFArc = Actor.GetSpriteIndex('XGFA');
		sFBurst = Actor.GetSpriteIndex('XGFB');
		sFSpark = Actor.GetSpriteIndex('XGFS');
		sFGlow = Actor.GetSpriteIndex('XGFH');
		tCls.Clear();
		allowAt.Clear(); allowN.Clear(); otherAt.Clear(); otherN.Clear(); allowKeys.Clear(); otherSpr.Clear();
		hideAt.Clear(); hideN.Clear(); hideKeys.Clear(); hideMasks.Clear();
		for (int i = 0; i < RSQFXG_Table.Cls.Size(); i++)
		{
			Name n = RSQFXG_Table.Cls[i];
			tCls.Push(n);
			allowAt.Push(-1); allowN.Push(0); otherAt.Push(-1); otherN.Push(0); hideAt.Push(-1); hideN.Push(0);
		}
		isCard.Clear();
		cardShare = -1;
		Array<string> cs;
		string cards = RSQFXG_Table.Cards;
		cards.Split(cs, " ", TOK_SKIPEMPTY);
		for (int i = 0; i < cs.Size(); i++)
		{
			int s = Actor.GetSpriteIndex(Name(cs[i]));
			if (s < 0) continue;
			while (isCard.Size() <= s) isCard.Push(false);
			isCard[s] = true;
		}
		while (hw.Size() < HANDS)
		{
			hw.Push(null); la1.Push(-1); la2.Push(-1); applied.Push(0); hidden.Push(0); tIdx.Push(-1); lastShot.Push(-999);
			dropT.Push(-999); heat.Push(0); mRelX.Push(0); mRelY.Push(0); mRelZ.Push(0); mAng.Push(0);
		}
		while (evKind.Size() < HANDS) { evKind.Push(0); evStart.Push(-999); }
		while (elKind.Size() < HANDS) { elKind.Push(0); elTic.Push(-999); }
		while (lastLives.Size() < MAXPLAYERS) lastLives.Push(-1);
	}

	// the first build shipped every effect On, and the game kept those saved values when the defaults went Off; once,
	// every effect goes back to Off (owner 2026-12-14 16:49: "i already asked you to turn this shit off once")
	void ResetOnce()
	{
		let r = CVar.FindCVar("rsqfxgx_reset");
		if (!r || r.GetInt() >= 1) return;
		CVar.FindCVar("rsqfxgx_overheat").SetBool(false);
		CVar.FindCVar("rsqfxgx_legtrails").SetBool(false);
		CVar.FindCVar("rsqfxgx_slowtrails").SetBool(false);
		CVar.FindCVar("rsqfxgx_saber").SetBool(false);
		CVar.FindCVar("rsqfxgx_gold").SetBool(false);
		CVar.FindCVar("rsqfxgx_flightning").SetBool(false);
		r.SetInt(1);
	}

	override void WorldLoaded(WorldEvent e)
	{
		ready = false;
		ResetOnce();
		for (int i = 0; i < lastLives.Size(); i++) lastLives[i] = -1;   // a new map or a load: lives read fresh, no beat
		hdMon.Clear(); hdPn.Clear(); hdTic.Clear();
	}

	override void WorldUnloaded(WorldEvent e)
	{
		// our skins come off before the guns travel to the next map (this handler is the map's)
		for (int i = 0; i < modded.Size(); i++) if (modded[i]) SetSkin(modded[i], 0, -1);
		modded.Clear();
	}

	// ---------------------------------------------------------------------------------------------- spawning
	RSQFXG_Fx Fx(Vector3 at, int spr, int nfr, double tpf, double sc, double a = 1.0, Vector3 v = (0, 0, 0),
		double grow = 1.0, int fade = 3, bool soft = false, int f0 = 0)
	{
		if (spr < 0) return null;
		while (live.Size() >= CAP)
		{
			if (live[0]) live[0].Destroy();
			live.Delete(0);
		}
		let f = RSQFXG_Fx(Actor.Spawn("RSQFXG_Fx", at, NO_REPLACE));
		if (!f) return null;
		f.sprite = spr;
		f.f0 = f0;
		f.frame = f0;
		f.nfr = max(nfr, 1);
		f.tpf = max(tpf, 0.25);
		f.life = f.nfr * f.tpf;
		f.scale = (sc, sc);
		f.a0 = a;
		f.alpha = a;
		f.v = v;
		f.grow = grow;
		f.fade = fade;
		f.roll = frandom[RSQFXG](0, 4) < 2 ? 0 : 45;   // stars point square or diagonal (hard pixels: no odd angles)
		if (soft)
		{
			// smoke, not light: drawn normal and lit by the room (STYLE rule 8)
			f.A_SetRenderStyle(a, STYLE_Translucent);
			f.bBright = false;
		}
		live.Push(f);
		return f;
	}

	void Step()
	{
		for (int i = 0; i < live.Size(); i++)
		{
			let f = live[i];
			if (!f || !f.Advance(w)) { live.Delete(i); i--; }
		}
	}

	// ---------------------------------------------------------------------------------------------- colors
	// 0 bullets (yellow), 1 shotguns / rockets / flames (PSX fire), 2 plasma / rail (blue), 3 BFG and its kin (green),
	// 4 purple, 5 white (slow motion, the saber)
	static int Family(string cls)
	{
		cls = cls.MakeLower();
		if (cls.IndexOf("bfg") >= 0 || cls.IndexOf("unmaker") >= 0 || cls.IndexOf("nuke") >= 0) return 3;
		if (cls.IndexOf("plasma") >= 0 || cls.IndexOf("rail") >= 0) return 2;
		static const string HOT[] = { "rocket", "grenade", "launcher", "devastator", "missile", "flame", "incend",
			"shot", "ssg", "cannon", "hellish" };
		for (int i = 0; i < HOT.Size(); i++) if (cls.IndexOf(HOT[i]) >= 0) return 1;
		return 0;
	}

	// LegenDoom's rarity colors (green, blue, purple, orange) as our ramps
	static int RarCol(int r) { static const int T[] = { 3, 2, 4, 1 }; return T[clamp(r, 0, 3)]; }

	// the rarity of the legendary that gun holds (-1: none, or no BD22 VR Reloaded rsld)
	int Rarity(Weapon wpn)
	{
		if (!wpn || !ld) return -1;
		Name c = wpn.GetClassName();
		int i = ldCls.Find(c);
		if (i < ldCls.Size() && level.maptime - ldTic[i] < 35) return ldRar[i];
		string s = ld.GetString("ld_legend", wpn.GetClassName(), 0, 0, null);
		int r = -1;
		if (s != "")
		{
			Array<string> p;
			s.Split(p, "|");
			// NO EFFECT, NO LEGENDARY (owner 2026-12-15 18:53, a plain green pistol: "it isn't a legendary at all look at
			// the wheel"). BD22 VR Reloaded answers "<rarity>|<effect>|<level>" for every gun it has a row for, and a gun
			// with no legendary has a row too: rarity 0 and an empty effect ("0||0"; rsld/handler.zs Legend, where its own
			// Scale() tests the empty effect). Rarity 0 is Common, green, so every plain gun was painted green and its
			// shots trailed green. A legendary is an answer with an effect in it.
			if (p.Size() >= 2 && p[1] != "") r = clamp(p[0].ToInt(), 0, 3);
		}
		if (i < ldCls.Size()) { ldRar[i] = r; ldTic[i] = level.maptime; }
		else { ldCls.Push(c); ldRar.Push(r); ldTic.Push(level.maptime); }
		return r;
	}

	// ---------------------------------------------------------------------------------------------- events
	override void WorldThingSpawned(WorldEvent e)
	{
		let t = e.Thing;
		if (!t) return;
		if (t.bMISSILE)
		{
			// the shooter is set after the spawn: who fired it is read next tic, the muzzle is where it appeared
			if (rsqfxgx_on && misNew.Size() < 64)
			{
				misNew.Push(t); misX.Push(t.pos.x); misY.Push(t.pos.y); misZ.Push(t.pos.z);
			}
			return;
		}
		if (!rsqfxgx_saber && !rsqfxgx_flightning) return;
		Name cn = t.GetClassName();
		if (cn == 'UBQS_LightningBeam') { if (beams.Size() < 16) beams.Push(t); return; }
		if (!rsqfxgx_saber) return;
		if (cn == 'UBQS_Ping') { if (pings.Size() < 32) pings.Push(t); }
		else if (cn == 'UBQS_FX') { if (sfxNew.Size() < 96) sfxNew.Push(t); }
	}

	override void WorldHitscanFired(WorldEvent e)
	{
		if (!rsqfxgx_on || !e.Thing || !e.Thing.player || hsBy.Size() >= 48) return;
		hsBy.Push(e.Thing);
		hsAx.Push(e.AttackPos.x); hsAy.Push(e.AttackPos.y); hsAz.Push(e.AttackPos.z);
		hsBx.Push(e.DamagePosition.x); hsBy2.Push(e.DamagePosition.y); hsBz.Push(e.DamagePosition.z);
	}

	override void WorldTick()
	{
		// the saber layer has its own switch, apart from the master (owner 2026-12-14 15:02: an extra on top of the
		// saber's own clash and Force effects, which stay exactly as they are; off unless asked for)
		if (!rsqfxgx_on && !rsqfxgx_saber && !rsqfxgx_flightning)
		{
			if (live.Size() || modded.Size() || flSpray.Size()) Shutdown();
			return;
		}
		Init();
		w = RSQFXG_Clock.W(sm);
		Step();
		if (rsqfxgx_on)
		{
			for (int pn = 0; pn < MAXPLAYERS; pn++)
			{
				if (!playeringame[pn] || !players[pn].mo) continue;
				Hand(pn, 0);
				Hand(pn, 1);
			}
			HeadShots();
			Lives();
			ResolveShots();
			Trails();
		}
		else if (modded.Size() || trMis.Size() || hsBy.Size() || misNew.Size()) GunsOff();
		Saber();
		FLightning();
	}

	// the guns' side off (the master): skins back, shots and trails forgotten; effects already out play out
	void GunsOff()
	{
		for (int i = 0; i < modded.Size(); i++) if (modded[i]) SetSkin(modded[i], 0, -1);
		modded.Clear();
		for (int i = 0; i < applied.Size(); i++) applied[i] = 0;
		hsBy.Clear(); misNew.Clear(); trMis.Clear();
		hsAx.Clear(); hsAy.Clear(); hsAz.Clear(); hsBx.Clear(); hsBy2.Clear(); hsBz.Clear(); misX.Clear(); misY.Clear(); misZ.Clear();
		trCol.Clear(); trRar.Clear(); trLx.Clear(); trLy.Clear(); trLz.Clear(); trAcc.Clear(); trRip.Clear();
	}

	void Shutdown()
	{
		for (int i = 0; i < live.Size(); i++) if (live[i]) live[i].Destroy();
		live.Clear();
		for (int i = 0; i < modded.Size(); i++) if (modded[i]) SetSkin(modded[i], 0, -1);
		modded.Clear();
		for (int i = 0; i < applied.Size(); i++) applied[i] = 0;
		hsBy.Clear(); misNew.Clear(); trMis.Clear(); pings.Clear(); sfxNew.Clear(); beams.Clear();
		FLOff();
		hsAx.Clear(); hsAy.Clear(); hsAz.Clear(); hsBx.Clear(); hsBy2.Clear(); hsBz.Clear(); misX.Clear(); misY.Clear(); misZ.Clear();
		trCol.Clear(); trRar.Clear(); trLx.Clear(); trLy.Clear(); trLz.Clear(); trAcc.Clear(); trRip.Clear();
	}

	// ---------------------------------------------------------------------------------------------- the hands
	int TableRow(Weapon wpn)
	{
		if (!wpn) return -1;
		Name cn = wpn.GetClassName();
		int i = tCls.Find(cn);
		if (i < tCls.Size()) return i;
		// The other weapon sets (owner 2026-12-16 04:36: "their meshes and skins are 1:1 the BD22 set, just re-coded to
		// behave like the Wos and GNRC"; 04:39: "fx lab can cover all weapons in both hands for all sets"): their gun
		// classes wear the row of the BD22 class they are drawn from (rsqfxg_alias.zs, tools/gen_alias.py).
		if (!aliasBuilt)
		{
			aliasBuilt = true;
			for (int k = 0; k < RSQFXG_Alias.Map.Size(); k++)
			{
				string m = RSQFXG_Alias.Map[k];
				int eq = m.IndexOf("=");
				if (eq <= 0) continue;
				Name to = m.Mid(eq + 1);
				int r = tCls.Find(to);
				if (r >= tCls.Size()) continue;
				Name from = m.Left(eq);
				aliasCls.Push(from); aliasRow.Push(r);
			}
		}
		i = aliasCls.Find(cn);
		return i < aliasCls.Size() ? aliasRow[i] : -1;
	}

	void BuildRow(int r)
	{
		if (allowAt[r] >= 0) return;
		Array<string> tok;
		string fr = RSQFXG_Table.Frames[r];
		fr.Split(tok, " ", TOK_SKIPEMPTY);
		allowAt[r] = allowKeys.Size();
		for (int i = 0; i < tok.Size(); i++)
		{
			Name sn = tok[i].Left(4);
			int s = Actor.GetSpriteIndex(sn);
			if (s < 0) continue;
			allowKeys.Push(s * 64 + (tok[i].ByteAt(4) - 65));
		}
		allowN[r] = allowKeys.Size() - allowAt[r];
		tok.Clear();
		string ot = RSQFXG_Table.Others[r];
		ot.Split(tok, " ", TOK_SKIPEMPTY);
		otherAt[r] = otherSpr.Size();
		for (int i = 0; i < tok.Size(); i++)
		{
			Name sn = tok[i];
			int s = Actor.GetSpriteIndex(sn);
			if (s >= 0) otherSpr.Push(s);
		}
		otherN[r] = otherSpr.Size() - otherAt[r];
	}

	// THE OFF HAND AND GUN CARDS (2026-12-15: the off hand's gun never showed Ammo Red, Empty Glitch, the beats or gold).
	// Gun Cards' small card in the off hand is drawn by the off-hand gun's own layers (the engine puts a layer on the off
	// hand only when the off-hand gun owns it: models.cpp RenderHUDModel), from blocks keyed by that gun's class
	// (BD22 VR Reloaded's MODELDEF.rsqgc). The main hand's card belongs to RSQGC_CardItem. A skin override is per actor and
	// per model slot, so with the card in slot 0 beside the gun every skin here would paint the card too, and LayersOk
	// refused the off-hand gun whenever its card was up: always, with the card on. GunCards/tools/gen_modelcard.py now
	// writes the card in model slot 6; this reads which one the loaded MODELDEF.rsqgc has, once a map, so a BD22 VR
	// Reloaded built before that keeps the refusal and its card is never painted.
	bool CardsShareSlot()
	{
		if (cardShare >= 0) return cardShare == 1;
		cardShare = 0;
		int l = Wads.CheckNumForFullName("MODELDEF.rsqgc");
		if (l >= 0)
		{
			string md = Wads.ReadLump(l);
			// the card's panel mesh in slot 0 (gen_modelcard.py before CARD_SLOT wrote 'Model 0 "panel_t.md3"')
			if (md.IndexOf("Model 0 \"panel_") >= 0) cardShare = 1;
		}
		return cardShare == 1;
	}

	// may this gun wear another skin now: every layer it owns shows its own mesh (or a sprite with no model 0 mesh)
	bool LayersOk(PlayerInfo p, Weapon wpn, int r)
	{
		BuildRow(r);
		for (let ps = p.psprites; ps; ps = ps.Next)
		{
			if (ps.Caller != wpn) continue;
			int s = ps.Sprite;
			if (s == sTNT || s < 0) continue;
			// Gun Cards' card: in its own model slot it keeps its skins whatever the gun wears (CardsShareSlot)
			if (s < isCard.Size() && isCard[s])
			{
				if (CardsShareSlot()) return false;
				continue;
			}
			int key = s * 64 + ps.Frame;
			bool own = false;
			int e = allowAt[r] + allowN[r];
			for (int k = allowAt[r]; k < e; k++) if (allowKeys[k] == key) { own = true; break; }
			if (own) continue;
			e = otherAt[r] + otherN[r];
			for (int k = otherAt[r]; k < e; k++) if (otherSpr[k] == s) return false;
		}
		return true;
	}

	// 0 the gun's own skin, 1-4 heat, 5 gold; EXPERIMENTAL 6 green, 7 blue, 8 purple, 9 red (the tier ladder's bands,
	// the gold skins re-ramped by tools/gen_skins_x.py: models/rsqfxg/band/<band>/<the gold file>)
	// the skins (applied[] values): 0 own, 1-4 heat, 5 gold (legendary), and these (models/rsqfxg/..., tools/gen_skins_x.py)
	const SK_EMPTY = 9;      // band/red/gNN.png: the empty glitch
	const SK_AMMO = 11;      // ammo/aNN1-5.png: Ammo Red's five steps
	const SK_HEAD = 21;      // event/cNN1-2.png: the head-shot pulse, strong then soft
	const SK_SWEEP = 31;     // event/sNN1-4.png: the level-up sweep, muzzle to stock
	const SK_LIFE = 41;      // event/lNN1-2.png: the life pulse, strong then soft
	const SK_LOOK = 1000;    // 1000 + rarity*16 + veins*4 + creep: the standing look, TEXTURES RX<gun><r><v><c> (RS_LegendFX.fp)
	// the beats
	const EV_HEAD = 1;       // 2 tics strong, 3 soft
	const EV_SWEEP = 2;      // 4 frames, 2 tics each
	const EV_LIFE = 3;       // 3 tics strong, 4 soft

	// A LOOK MUST NOT PUT THE MAGAZINE BACK IN THE GUN (owner 2026-12-15 10:02: glowing guns showed their magazine while
	// reloading; 21:41: "why do our gun fx lab shows my guns with magazines still in like pistol and clip weapons").
	// BD22 VR Reloaded hides parts of a mesh in some frames with a clear SurfaceSkin (MODELDEF.rsr: the magazine in the
	// gun while the hand holds it). The look was put on as a whole-model skin, with per-surface skins beside it and the
	// surfaces a gun ever hides left out, on the reading that the MODELDEF's clear skin would then win there. It does
	// not: the MD3 renderer takes a whole-model skin, when there is one, for EVERY surface and never looks at a surface
	// skin (its RenderFrame: surfaceSkin = skin, the surface's own only if that is null; BD22 VR Reloaded's MODELDEF says
	// the same at its RailGun). So the look painted the hidden magazine too, in every reload.
	// Now the frame decides. In a frame that hides nothing the look is the whole-model skin, as before (most of BD22's
	// gun blocks set a whole-model Skin themselves, and only an actor's whole-model skin replaces that). In a frame that
	// hides surfaces (RSQFXG_Table.Hide, tools/gen_clear.py: each such frame and its surfaces) the whole-model skin is
	// taken off and the look goes on per surface, on every surface but the hidden ones, which are left to the MODELDEF's
	// clear skin. Hand() asks every tic which surfaces the gun's frames hide (HideNow) and puts the look on again when
	// that changes.
	const SURF_MAX = 16;
	const RIPPLES = 0;       // slow-motion air ripples: off (owner 2026-12-15 21:51)
	void BuildHide(int r)
	{
		if (hideAt[r] >= 0) return;
		Array<string> tok;
		string hs = RSQFXG_Table.Hide[r];
		hs.Split(tok, " ", TOK_SKIPEMPTY);
		hideAt[r] = hideKeys.Size();
		for (int i = 0; i < tok.Size(); i++)
		{
			Array<string> f;
			tok[i].Split(f, ",");
			if (f.Size() < 3) continue;
			Name sn = f[0];
			int s = Actor.GetSpriteIndex(sn);
			if (s < 0) continue;
			hideKeys.Push(s * 64 + f[1].ToInt());
			hideMasks.Push(f[2].ToInt());
		}
		hideN[r] = hideKeys.Size() - hideAt[r];
	}
	// the surfaces the frames this gun is showing now hide
	int HideNow(PlayerInfo p, Weapon wpn, int r)
	{
		if (r < 0 || !wpn) return 0;
		BuildHide(r);
		if (hideN[r] == 0) return 0;
		int m = 0, e = hideAt[r] + hideN[r];
		for (let ps = p.psprites; ps; ps = ps.Next)
		{
			if (ps.Caller != wpn || ps.Sprite < 0) continue;
			int key = ps.Sprite * 64 + ps.Frame;
			for (int k = hideAt[r]; k < e; k++) if (hideKeys[k] == key) m |= hideMasks[k];
		}
		return m;
	}
	void Wear(Weapon wpn, String path, Name sk, int r, int hide)
	{
		if (hide == 0)
		{
			wpn.A_ChangeModel("", 0, "", "", 0, path, sk);
			for (int i = 0; i < SURF_MAX; i++) wpn.A_ChangeModel("", 0, "", "", i, path, sk, CMDL_USESURFACESKIN);
			return;
		}
		wpn.A_ChangeModel("", 0, "", "", 0, "", "");
		for (int i = 0; i < SURF_MAX; i++)
			wpn.A_ChangeModel("", 0, "", "", i, (hide & (1 << i)) ? "" : path, (hide & (1 << i)) ? 'None' : sk, CMDL_USESURFACESKIN);
	}

	void SetSkin(Weapon wpn, int what, int r, int hide = 0)
	{
		if (!wpn) return;
		if (what <= 0 || r < 0)
		{
			wpn.A_ChangeModel("", 0, "", "", 0, "", "");
			for (int i = 0; i < SURF_MAX; i++) wpn.A_ChangeModel("", 0, "", "", i, "", 'None', CMDL_USESURFACESKIN);
			let i = modded.Find(wpn);
			if (i < modded.Size()) modded.Delete(i);
			return;
		}
		String gf = RSQFXG_Table.Gold[r];
		String key = gf.Mid(1, 2);                        // gNN.png -> NN: the ammo and event skins share the gold set's key
		String path; Name sk;
		if (what == SK_EMPTY) { path = "models/rsqfxg/band/red"; sk = gf; }
		else if (what >= SK_AMMO && what < SK_AMMO + 5) { path = "models/rsqfxg/ammo"; sk = String.Format("a%s%d.png", key, what - SK_AMMO + 1); }
		else if (what >= SK_HEAD && what < SK_HEAD + 2) { path = "models/rsqfxg/event"; sk = String.Format("c%s%d.png", key, what - SK_HEAD + 1); }
		else if (what >= SK_SWEEP && what < SK_SWEEP + 4) { path = "models/rsqfxg/event"; sk = String.Format("s%s%d.png", key, what - SK_SWEEP + 1); }
		else if (what >= SK_LIFE && what < SK_LIFE + 2) { path = "models/rsqfxg/event"; sk = String.Format("l%s%d.png", key, what - SK_LIFE + 1); }
		else if (what >= SK_LOOK)
		{
			int c = what - SK_LOOK;
			path = ""; sk = String.Format("RX%s%d%d%d", key, c / 16, (c / 4) % 4, c % 4);
		}
		else if (what == 5) { path = "models/rsqfxg/gold"; sk = gf; }
		else { path = "models/rsqfxg/heat"; sk = String.Format("%s%d.png", RSQFXG_Table.Heat[r], what); }
		Wear(wpn, path, sk, r, hide);
		if (modded.Find(wpn) >= modded.Size()) modded.Push(wpn);
	}

	double KeptHeat(Weapon wpn)
	{
		int i = keptW.Find(wpn);
		if (i >= keptW.Size()) return 0;
		double h = keptH[i];
		keptW.Delete(i); keptH.Delete(i);
		return h;
	}

	void Hand(int pn, int off)
	{
		let p = players[pn];
		int h = pn * 2 + off;
		Weapon wpn = off ? p.OffhandWeapon : p.ReadyWeapon;
		if (wpn != hw[h])
		{
			// the old gun leaves the hand: its own skin back, its heat kept for when it comes back
			let old = hw[h];
			if (old)
			{
				if (applied[h]) SetSkin(old, 0, -1);
				if (heat[h] > 0.01 && keptW.Size() < 32) { keptW.Push(old); keptH.Push(heat[h]); }
			}
			hw[h] = wpn;
			applied[h] = 0;
			hidden[h] = 0;
			evKind[h] = 0;
			elTic[h] = -999;
			tIdx[h] = TableRow(wpn);
			heat[h] = wpn ? KeptHeat(wpn) : 0;
			la1[h] = (wpn && wpn.Ammo1) ? wpn.Ammo1.Amount : -1;
			la2[h] = (wpn && wpn.Ammo2) ? wpn.Ammo2.Amount : -1;
			return;
		}
		if (!wpn) return;
		// a shot: ammo left this gun (one count down without the other going up: a reload moves ammo, a shot spends it)
		int a1 = wpn.Ammo1 ? wpn.Ammo1.Amount : -1;
		int a2 = wpn.Ammo2 ? wpn.Ammo2.Amount : -1;
		int shots = 0;
		if (a1 >= 0 && a1 < la1[h] && a2 >= la2[h]) shots = la1[h] - a1;
		else if (a2 >= 0 && a2 < la2[h] && a1 >= la1[h]) shots = la2[h] - a2;
		la1[h] = a1; la2[h] = a2;
		shots = min(shots, 4);
		if (shots > 0) { lastShot[h] = level.maptime; dropT[h] = level.maptime; }
		int r = tIdx[h];
		if (r < 0) return;
		string hk = RSQFXG_Table.Heat[r];
		// the shipped two (mg, pl) answer to Overheat; every other gun's generated set (hNN) to Heat on Every Gun
		bool heatOn = false;   // HEAT REMOVED (owner 2026-12-15: "ditch orange for heat, no heat mechanics here")
		// heat: in on each shot, out after a pause, both on the world's clock
		if (hk != "")
		{
			double gain = (hk == "pl") ? 0.04 : (hk == "mg") ? 0.022 : HeatGain(wpn);
			heat[h] = min(1.0, heat[h] + shots * gain);
			if (level.maptime - lastShot[h] > 12) heat[h] = max(0.0, heat[h] - 0.0045 * w);
			// the barrel smokes and shimmers after a long burst
			if (heatOn && heat[h] > 0.45 && level.maptime - lastShot[h] >= 6 && (level.maptime % 5) == 0)
			{
				Vector3 at = Muzzle(p.mo, h);
				double a = clamp((heat[h] - 0.45) * 1.8, 0.25, 0.85);
				Fx(at + (frandom[RSQFXG](-2, 2), frandom[RSQFXG](-2, 2), 2), sWisp, 8, 3, 0.55, a * 0.75,
					(frandom[RSQFXG](-0.2, 0.2), frandom[RSQFXG](-0.2, 0.2), 0.7), 1.0, 4, true);
				Fx(at + (0, 0, 6), sHaze, 6, 2, 0.8, a * 0.6, (0, 0, 0.9), 1.0, 3);
			}
		}
		int now = level.maptime;
		int want = 0;
		int lv = heat[h] >= 0.85 ? 4 : heat[h] >= 0.6 ? 3 : heat[h] >= 0.38 ? 2 : heat[h] >= 0.16 ? 1 : 0;
		bool band = RSQFXG_Table.Gold[r] != "";   // the guns with a gold set: the ammo, empty and event skins are made for them
		// the standing look (owner 2026-12-15 08:52): the legendary's rarity is the base colour (LegenDoom 0 Common green,
		// 1 Uncommon blue, 2 Rare purple, 3 Epic orange; RSLDP_Service "ld_legend"), Gun Bonsai's elements ride on top:
		// fire and lightning as veins, acid and poison as a creeping coat; two of one kind take turns. One shader draws it all.
		int rar = (band && rsqfxgx_gold) ? Rarity(wpn) : -1;
		int el = (band && rsqfxgx_elem) ? Element(pn, off, h) : 0;
		int vk = (el & 1 ? 1 : 0) + (el & 2 ? 2 : 0);
		int ck = (el & 4 ? 1 : 0) + (el & 8 ? 2 : 0);
		if (heatOn && hk != "" && lv > 0) want = lv;
		else if (rar >= 0 || vk || ck) want = SK_LOOK + (rar >= 0 ? clamp(rar, 0, 3) + 1 : 0) * 16 + vk * 4 + ck;
		// the magazine (BD22 VR Reloaded keeps the loaded rounds in AmmoType2, its MaxAmount the magazine's size:
		// RSQ_BrutalDoom_Reloaded actors/Weapons/Rifle.dec:5 and :980-987, Pistol.dec:5); a gun with none shows nothing here
		int mag = MagStep(wpn);
		if (band && mag == 6 && rsqfxgx_empty) want = SK_EMPTY;
		else if (band && mag >= 1 && mag <= 5 && rsqfxgx_ammored) want = SK_AMMO + mag - 1;
		// a beat, over everything, then gone
		int e = evKind[h], t = now - evStart[h];
		if (band && e == EV_HEAD) { if (t < 2) want = SK_HEAD; else if (t < 5) want = SK_HEAD + 1; else evKind[h] = 0; }
		else if (band && e == EV_SWEEP) { if (t < 8) want = SK_SWEEP + t / 2; else evKind[h] = 0; }
		else if (band && e == EV_LIFE) { if (t < 3) want = SK_LIFE; else if (t < 7) want = SK_LIFE + 1; else evKind[h] = 0; }
		if (want && !LayersOk(p, wpn, r)) want = 0;
		// Keep[] (owner 2026-12-16 04:57, the guns BD22 VR Reloaded skins per surface: Railgun, Sniper, Devastator,
		// Incendiary Launcher): the surfaces that are not gun body (scope glass) are never painted, so on these guns a
		// look always goes on per surface
		int hd = want ? (HideNow(p, wpn, r) | RSQFXG_Table.Keep[r]) : 0;
		if (want != applied[h] || hd != hidden[h])
		{
			SetSkin(wpn, want, r, hd);
			applied[h] = want;
			hidden[h] = hd;
		}
	}

	// ---------------------------------------------------------------------------------------------- EXPERIMENTAL
	// heat a shot adds to a gun with a generated heat set, by its family (bullets little, a rocket or a BFG shot a lot)
	static double HeatGain(Weapon wpn)
	{
		switch (Family(wpn.GetClassName()))
		{
			case 1: return 0.07;    // shotguns, rockets, grenades, flames
			case 2: return 0.04;    // plasma, rail
			case 3: return 0.12;    // BFG, Unmaker, nuke
		}
		return 0.018;               // bullets
	}

	// Ammo Red's step from the magazine: 0 above two thirds (or no magazine), 1-5 from two thirds down to the last round, 6 empty
	// BD22 VR Reloaded's own magazines (owner 2026-12-17 08:10/08:27: the glitch for reloading: "chaingun, always on",
	// "beltfedmachinegun, never comes on"): nine guns keep their loaded rounds in a counter of their own, not in AmmoType2
	// (RSQ_BrutalDoom_Reloaded src/zscript/rsq/counters.zs GUN / MAG / CAP, RSQ_Counters.GunAmmo; rsr_guns.bd.zs MagAmmo).
	// The glitch read the Minigun's and the MG42's reserve against its most instead (the Minigun's is under two thirds
	// most of the time: always on; the MG42's Clip2 seldom is: never), and the Machinegun's grenades (its AmmoType2).
	// With Non-Standard Reloads off (rsq_reload_nonstd) these guns fire from the reserve and have no magazine.
	// (the table is inside the function: a class-level static const array is not found by QZD 17.3's ZScript, 4.14.2)
	static int, int BD22Mag(Weapon wpn)
	{
		static const Name MAGGUN[] = { 'MG42', 'Flamethrower2', 'IncendiaryLauncher', 'Machinegun', 'Unmaker', 'Devastator', 'NukeLauncher', 'HellishMissileLauncher', 'Minigun' };
		if (!wpn || !wpn.Owner || !wpn.Owner.player) return -1, 0;
		Name n = wpn.GetClassName();
		for (int g = 0; g < MAGGUN.Size(); g++)
		{
			if (n != MAGGUN[g]) continue;
			let cv = CVar.GetCVar('rsq_reload_nonstd', wpn.Owner.player);
			if (cv && !cv.GetInt()) return -1, 0;
			class<Inventory> mc = "RSQ_Mag_" .. MAGGUN[g];
			if (!mc) return -1, 0;
			let d = GetDefaultByType(mc);
			return wpn.Owner.CountInv(mc), d ? d.MaxAmount : 0;
		}
		return -1, 0;
	}

	static int MagStep(Weapon wpn)
	{
		int ba, bc;
		[ba, bc] = BD22Mag(wpn);
		if (ba >= 0 && bc > 1)
		{
			if (ba <= 0) return 6;
			double f0 = double(ba) / bc;
			if (f0 > 2.0 / 3.0) return 0;
			if (ba == 1) return 5;
			return clamp(int((2.0 / 3.0 - f0) / (2.0 / 3.0) * 5.0) + 1, 1, 5);
		}
		let m = wpn ? wpn.Ammo2 : null;
		// A GUN WITH NO MAGAZINE (owner 2026-12-16 15:25: "gunlab skipped the bd flamethrower"): the flamethrowers burn Gas
		// straight from the supply, as the BFG, the Unmaker, the Nuke Launcher, the Devastator, the Incendiary and Hellish
		// launchers, the MG42 and the Minigun fire theirs. Their supply against its most is the magazine here, so Low Ammo
		// and Empty show on them too. A gun that spends no ammo (an axe, a saw) still shows nothing.
		if ((!m || m.MaxAmount <= 1) && wpn && wpn.AmmoUse1 > 0) m = wpn.Ammo1;
		if (!m || m.MaxAmount <= 1) return 0;
		if (m.Amount <= 0) return 6;
		// owner 2026-12-15 18:42: "when a weapon has 25% or less remaining and we ramp up more and more until out of
		// ammo then we turn red"; owner 2026-12-17 01:05: "start it's low ammo glitching on the small card and weapon when
		// weapon has 2/3 of its ammo remaining, it's an awesome effect and i'd like to see it more". Five steps from two
		// thirds of the magazine down, each wilder; the last round always the fifth. (The gun and the small card both read
		// this one step.)
		double start = 2.0 / 3.0;
		double f = double(m.Amount) / m.MaxAmount;
		if (f > start) return 0;
		if (m.Amount == 1) return 5;
		return clamp(int((start - f) / start * 5.0) + 1, 1, 5);
	}

	// ---------------------------------------------------------------------------------------------- the beats
	void Beat(int h, int kind)
	{
		if (h < 0 || h >= evKind.Size()) return;
		evKind[h] = kind;
		evStart[h] = level.maptime;
	}

	Service FindScore()
	{
		if (!scoreLooked) { scoreLooked = true; let it = ServiceIterator.Find("RS_ScoreService"); scoreSvc = it.Next(); }
		return scoreSvc;
	}

	// Gun Bonsai's elements on this hand's gun, from GBOVR's RSQGB_Service "upgrades" (pawn + hand,
	// GunBonsaiOffhandVR/rsq/zscript/service.zs:26-37): "Name:level:max:Class:on:Colour|...". The element base upgrades
	// (Gun Bonsai 0.10.6 ca.ancilla.bonsai/upgrades): fire IncendiaryShots, lightning ShockingInscription, acid
	// CorrosiveShots, poison PoisonShots. A bitmask of the ones switched on: 1 fire, 2 lightning, 4 acid, 8 poison.
	int Element(int pn, int off, int h)
	{
		if (level.maptime - elTic[h] < 35) return elKind[h];
		elTic[h] = level.maptime;
		elKind[h] = 0;
		let sv = FindBonsai();
		let mo = players[pn].mo;
		if (!sv || !mo) return 0;
		string s = sv.GetString("upgrades", "", off, 0, mo);
		if (s == "") return 0;
		static const Name CLS[] = { 'TFLV_Upgrade_IncendiaryShots', 'TFLV_Upgrade_ShockingInscription',
			'TFLV_Upgrade_CorrosiveShots', 'TFLV_Upgrade_PoisonShots' };
		Array<string> ups;
		s.Split(ups, "|");
		for (int i = 0; i < ups.Size(); ++i)
		{
			Array<string> f;
			ups[i].Split(f, ":");
			if (f.Size() < 5 || f[4] != "1" || f[1].ToInt() < 1) continue;
			Name c = f[3];
			for (int k = 0; k < 4; ++k) if (c == CLS[k]) elKind[h] |= 1 << k;
		}
		return elKind[h];
	}

	Service FindBonsai()
	{
		if (!gbLooked) { gbLooked = true; let it = ServiceIterator.Find("RSQGB_Service"); gbSvc = it.Next(); }
		return gbSvc;
	}

	// a player's blow on a monster: asked of RS Score next tic ("headshot", objectArg the monster -> 1 its newest blow,
	// this tic or the last, was a head shot: Score/zscript/rsscore/awards.zs:133-140)
	override void WorldThingDamaged(WorldEvent e)
	{
		if (!rsqfxgx_on || !rsqfxgx_hspulse || !e.Thing || !e.Thing.bIsMonster) return;
		let src = e.DamageSource;
		if (!src || !src.player || hdMon.Size() >= 32) return;
		int pn = src.PlayerNumber();
		if (pn < 0) return;
		hdMon.Push(e.Thing); hdPn.Push(pn); hdTic.Push(level.maptime);
	}

	void HeadShots()
	{
		let sv = FindScore();
		for (int i = hdMon.Size() - 1; i >= 0; i--)
		{
			if (hdTic[i] >= level.maptime) continue;          // next tic, after Score has judged it
			let mo = hdMon[i];
			int pn = hdPn[i];
			if (sv && mo && rsqfxgx_hspulse && sv.GetInt("headshot", "", 0, 0, mo) == 1)
			{
				// the gun that fired: the hand that last spent ammo (within 3 tics); a blow with neither (a punch) shows none
				int h0 = pn * 2, h1 = h0 + 1, now = level.maptime;
				bool r0 = now - lastShot[h0] <= 3, r1 = now - lastShot[h1] <= 3;
				if (r0 || r1) Beat((r1 && (!r0 || lastShot[h1] > lastShot[h0])) ? h1 : h0, EV_HEAD);
			}
			hdMon.Delete(i); hdPn.Delete(i); hdTic.Delete(i);
		}
	}

	// a Score life gained: RS Score "lives" (objectArg the pawn -> its extra lives: awards.zs:248) went up. Every life
	// comes through there (Score's target, the life crate, another mod's "givelife": awards.zs:110-122)
	void Lives()
	{
		let sv = FindScore();
		if (!sv) return;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			int n = sv.GetInt("lives", "", 0, 0, players[pn].mo);
			if (n < 0) continue;
			if (lastLives[pn] >= 0 && n > lastLives[pn] && rsqfxgx_lifepulse) { Beat(pn * 2, EV_LIFE); Beat(pn * 2 + 1, EV_LIFE); }
			lastLives[pn] = n;
		}
	}

	// Gun Bonsai's level-up: its network event "bonsai-level-up" (Args[0] 1 a gun / 0 the player, Args[1] the new level;
	// sent by Gun Bonsai and RSQ Gun Bonsai VR, read the same way by VisualRewards/pk3/zscript/rsqthp/damnums/events.zs:210-215).
	// Which hand: RSQGB_Service "level" per hand (GunBonsaiOffhandVR/rsq/zscript/service.zs:17, :125), the hand at the new
	// level or one below (its own record still pending), as VisualRewards does (events.zs:231-235). The player's level: the main hand.
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "bonsai-level-up") || !rsqfxgx_on || !rsqfxgx_lvsweep) return;
		int pn = e.Player;
		if (pn < 0 || pn >= MAXPLAYERS || !players[pn].mo) return;
		Init();
		int hand = 0;
		let sv = FindBonsai();
		if (e.Args[0] == 1 && sv)
		{
			int lv = e.Args[1];
			int l0 = sv.GetInt("level", "", 0, 0, players[pn].mo), l1 = sv.GetInt("level", "", 1, 0, players[pn].mo);
			if (!(l0 == lv || l0 == lv - 1) && (l1 == lv || l1 == lv - 1)) hand = 1;
		}
		Beat(pn * 2 + hand, EV_SWEEP);
	}

	// where that hand's muzzle was at its last shot, carried along with the body since
	Vector3 Muzzle(Actor mo, int h)
	{
		double da = mo.angle - mAng[h];
		double c = cos(da);
		double s = sin(da);
		Vector3 rel = (mRelX[h] * c - mRelY[h] * s, mRelX[h] * s + mRelY[h] * c, mRelZ[h]);
		if (rel == (0, 0, 0)) rel = (cos(mo.angle) * 24, sin(mo.angle) * 24, mo.height * 0.6);
		return level.Vec3Offset(mo.pos, rel);
	}

	// ---------------------------------------------------------------------------------------------- shots
	int HandOf(Actor mo)
	{
		int pn = mo.PlayerNumber();
		if (pn < 0) return 0;
		int h = pn * 2;
		// the off hand fired if its gun lost ammo this tic and the main hand's did not
		if (dropT[h + 1] >= level.maptime - 1 && dropT[h] < level.maptime - 1) return h + 1;
		return h;
	}

	// where the shot started, kept for Overheat's barrel smoke (nothing is drawn here: the muzzle star is gone, owner
	// 2026-12-14 "muzzle star not lined up with weapon")
	void NoteMuzzle(Actor mo, Vector3 at, int h)
	{
		mRelX[h] = at.x - mo.pos.x; mRelY[h] = at.y - mo.pos.y; mRelZ[h] = at.z - mo.pos.z; mAng[h] = mo.angle;
	}

	// ---------------------------------------------------------------------------------------------- the sky
	// a point at (or within tol of) a sky ceiling or sky floor, or outside its sector's heights
	static bool SkyAt(Vector3 p, double tol)
	{
		Sector s = level.PointInSector(p.xy);
		if (!s) return true;
		double cz = s.ceilingplane.ZatPoint(p.xy);
		double fz = s.floorplane.ZatPoint(p.xy);
		if (s.GetTexture(Sector.ceiling) == skyflatnum && p.z >= cz - tol) return true;
		if (s.GetTexture(Sector.floor) == skyflatnum && p.z <= fz + tol) return true;
		return p.z > cz + 1 || p.z < fz - 1;
	}

	// a trail piece may not hang in the air of a sector under the sky: near its sky or high over its floor
	static bool SkyAir(Vector3 p)
	{
		Sector s = level.PointInSector(p.xy);
		if (!s) return true;
		if (SkyAt(p, 32)) return true;
		return s.GetTexture(Sector.ceiling) == skyflatnum && p.z - s.floorplane.ZatPoint(p.xy) > HIGH;
	}

	static bool SkyLine(Line l)
	{
		return l && l.frontsector && l.backsector && l.frontsector.GetTexture(Sector.ceiling) == skyflatnum
			&& l.backsector.GetTexture(Sector.ceiling) == skyflatnum;
	}

	// a shot ending at b, heading dir: did it end at the sky (a sky ceiling or floor, a sky-to-sky upper wall)
	static bool SkyEnd(Actor by, Vector3 b, Vector3 dir)
	{
		if (SkyAt(b, 8)) return true;
		if (!by) return false;
		FLineTraceData d;
		Vector3 from = b - dir * 8;
		by.LineTrace(VectorAngle(dir.x, dir.y), 32, -atan2(dir.z, dir.xy.Length()), TRF_ABSPOSITION | TRF_THRUACTORS,
			from.z, from.x, from.y, d);
		if ((d.HitType == TRACE_HitCeiling || d.HitType == TRACE_HitFloor) && d.HitTexture == skyflatnum) return true;
		return d.HitType == TRACE_HitWall && d.LinePart == Side.top && SkyLine(d.HitLine);
	}

	// the pixel tracer: a dash (two crossed sprites laid along the shot) flying from the muzzle to the hit, at the
	// world's speed. A wall sprite turned along the heading and rolled to the shot's slope, and a flat sprite pitched
	// along it, so one of the two faces you from any side.
	void Tracer(Vector3 a, Vector3 b, int c)
	{
		Vector3 d = level.Vec3Diff(a, b);
		double dist = d.Length();
		if (dist < 64) return;
		Vector3 dir = d / dist;
		Vector3 at = level.Vec3Offset(a, dir * (LEN * 0.5 + 8));
		double life = clamp((dist - LEN - 8) / SPEED, 1.0, 14.0) + 1.0;
		double ang = VectorAngle(dir.x, dir.y);
		double flat = dir.xy.Length();
		double pit = -atan2(dir.z, flat);
		// the wall sprite's roll: its slope drawn through the level's pixel stretch (hw_sprites: scale, rotate, unscale)
		double rl = atan2(level.pixelstretch * dir.z, flat);
		for (int k = 0; k < 2; k++)
		{
			let f = Fx(at, sDash[c], 2, life - 1.0, 1.0, 0.95, dir * SPEED, 1.0, 0);
			if (!f) return;
			f.scale = (3.0, 1.5);
			f.bForceXYBillboard = false;
			if (k == 0) { f.bWallSprite = true; f.angle = ang + 90; f.roll = rl; }
			else { f.bFlatSprite = true; f.angle = ang; f.pitch = pit; f.roll = 90; }
			f.tpf = max(1.0, life - 1.0);
			f.life = life;
		}
	}

	void ResolveShots()
	{
		bool slow = w < 0.999;
		Actor lastMo = null;
		int perShooter = 0;
		for (int i = 0; i < hsBy.Size(); i++)
		{
			let mo = hsBy[i];
			if (!mo || !mo.player) continue;
			bool first = mo != lastMo;
			if (first) { lastMo = mo; perShooter = 0; }
			int h = HandOf(mo);
			Weapon wpn = (h & 1) ? mo.player.OffhandWeapon : mo.player.ReadyWeapon;
			if (!wpn) wpn = mo.player.ReadyWeapon;
			int c = Family(wpn ? wpn.GetClassName() : 'None');
			Vector3 a = (hsAx[i], hsAy[i], hsAz[i]);
			Vector3 b = (hsBx[i], hsBy2[i], hsBz[i]);
			// FROM THE GUN, NOT THE FACE (owner 2026-12-15 18:51: "why does legendary trails option cause green projectiles to
			// leave my face"). The engine reports a hitscan's start as the shooter's body at eye height, and the dash was
			// drawn from there. In the headset the hand that fired is known (QuestZDoom's AttackPos / OffhandPos, the
			// controllers' map positions; equal when there are none): the dash starts there, a little way down the line.
			let pp = PlayerPawn(mo);
			bool hand = pp && pp.AttackPos != pp.OffhandPos;
			if (hand) a = (h & 1) ? pp.OffhandPos : pp.AttackPos;
			Vector3 d = level.Vec3Diff(a, b);
			double l = d.Length();
			Vector3 dir = l > 0.01 ? d / l : (0, 0, 1);
			if (hand && l > 24) a = level.Vec3Offset(a, dir * 12);
			if (first) NoteMuzzle(mo, a, h);
			int r = Rarity(wpn);
			if (perShooter < 2 && ((rsqfxgx_legtrails && r >= 0) || (rsqfxgx_slowtrails && slow)) && !SkyEnd(mo, b, dir))
			{
				Tracer(a, b, r >= 0 ? RarCol(r) : 5);
				perShooter++;
			}
		}
		hsBy.Clear(); hsAx.Clear(); hsAy.Clear(); hsAz.Clear(); hsBx.Clear(); hsBy2.Clear(); hsBz.Clear();

		lastMo = null;
		for (int i = 0; i < misNew.Size(); i++)
		{
			let m = misNew[i];
			if (!m || !m.bMISSILE || !m.target || !m.target.player || m.Speed < 6) continue;
			Name cn = m.GetClassName();
			string cs = cn;
			if (cs.Left(5) == "UBQS_") continue;   // the saber's own bolts
			let mo = m.target;
			int h = HandOf(mo);
			Weapon wpn = (h & 1) ? mo.player.OffhandWeapon : mo.player.ReadyWeapon;
			if (!wpn) wpn = mo.player.ReadyWeapon;
			int c = Family(wpn ? wpn.GetClassName() : cn);
			Vector3 at = (misX[i], misY[i], misZ[i]);
			if (mo != lastMo)
			{
				lastMo = mo;
				NoteMuzzle(mo, at, h);
			}
			if (trMis.Size() >= MAXTRACK) continue;
			trMis.Push(m); trCol.Push(c); trRar.Push(Rarity(wpn));
			trLx.Push(at.x); trLy.Push(at.y); trLz.Push(at.z); trAcc.Push(0); trRip.Push(0);
		}
		misNew.Clear(); misX.Clear(); misY.Clear(); misZ.Clear();
	}

	// ---------------------------------------------------------------------------------------------- trails
	void Trails()
	{
		bool slow = w < 0.999 && rsqfxgx_slowtrails;
		for (int i = 0; i < trMis.Size(); i++)
		{
			let m = trMis[i];
			if (!m || !m.bMISSILE)
			{
				trMis.Delete(i); trCol.Delete(i); trRar.Delete(i); trLx.Delete(i); trLy.Delete(i); trLz.Delete(i);
				trAcc.Delete(i); trRip.Delete(i);
				i--;
				continue;
			}
			bool leg = rsqfxgx_legtrails && trRar[i] >= 0;
			if (!leg && !slow) { trLx[i] = m.pos.x; trLy[i] = m.pos.y; trLz[i] = m.pos.z; continue; }
			Vector3 last = (trLx[i], trLy[i], trLz[i]);
			Vector3 d = level.Vec3Diff(last, m.pos);
			double l = d.Length();
			trAcc[i] += l;
			trRip[i] += l;
			int n = 0;
			while (trAcc[i] >= SPACE && n < 3)
			{
				trAcc[i] -= SPACE;
				n++;
				Vector3 at = level.Vec3Offset(last, d * clamp(1.0 - trAcc[i] / max(l, 0.01), 0.0, 1.0));
				if (SkyAir(at)) continue;
				// short and thin (owner 2026-12-14: no smoke clouds hanging in the air): about 8 to 10 tics, no growth
				if (leg)
					Fx(at, sGlow[RarCol(trRar[i])], 4, 2, 1.0, 0.85, (0, 0, 0), 1.0, 2);
				if (slow)
				{
					if (trCol[i] == 2 || trCol[i] == 3)
						Fx(at, sGlow[trCol[i]], 4, 2, 0.8, 0.65, (0, 0, 0), 1.0, 2);
					else
						Fx(at, sSmoke, 5, 2, 0.4, 0.55, (0, 0, 0), 1.0, 3, true, 3);
				}
			}
			if (trAcc[i] > SPACE) trAcc[i] = 0;
			// THE AIR RIPPLES ARE GONE (owner 2026-12-15 21:51: "i do NOT want those ripples they're fucking disgusting"):
			// the rings a projectile left every 96 units in slow motion. The smoke, the glow and the tracers stay.
			if (RIPPLES != 0 && slow && trRip[i] >= 96 && !SkyAir(m.pos))
			{
				trRip[i] = 0;
				let f = Fx(m.pos, sRing, 6, 2, 1.0, 0.55, (0, 0, 0), 1.0, 2);
				if (f)
				{
					// the ring stands across the flight path, facing back along it
					f.bForceXYBillboard = false;
					f.bWallSprite = true;
					f.angle = VectorAngle(m.vel.x, m.vel.y);
				}
			}
			trLx[i] = m.pos.x; trLy[i] = m.pos.y; trLz[i] = m.pos.z;
		}
	}

	// ---------------------------------------------------------------------------------------------- RSQ Saber
	void Clash(Vector3 at)
	{
		if (level.maptime - clashTic < 5 && level.Vec3Diff((clashX, clashY, clashZ), at).Length() < 40) return;
		clashTic = level.maptime; clashX = at.x; clashY = at.y; clashZ = at.z;
		// the white-hot star first (STYLE rule 6: flash first), then the shower
		Fx(at, sStar[5], 4, 2, 1.7, 1.0, (0, 0, 0), 1.0, 2);
		let s1 = Fx(at, sSpark, 7, 2, 0.8, 1.0, (0, 0, -0.3), 1.0, 3);
		if (s1) s1.roll = frandom[RSQFXG](0, 360);
		let s2 = Fx(at, sSpark, 7, 2, 0.6, 0.9, (0, 0, -0.5), 1.0, 3);
		if (s2) s2.roll = frandom[RSQFXG](0, 360);
		for (int k = 0; k < 5; k++)
		{
			Vector3 v = (frandom[RSQFXG](-5, 5), frandom[RSQFXG](-5, 5), frandom[RSQFXG](-1, 5));
			Fx(at, sStar[0], 2, 3, 0.6, 1.0, v, 0.92, 2, false, 2);
		}
	}

	void Saber()
	{
		if (!rsqfxgx_saber)
		{
			pings.Clear(); sfxNew.Clear();
			if (!rsqfxgx_flightning) beams.Clear();
			return;
		}
		// clashes and blocked shots: the saber's sound emitter, playing a clash
		for (int i = 0; i < pings.Size(); i++)
		{
			let p = pings[i];
			if (!p) continue;
			if (p.IsActorPlayingSound(CHAN_BODY, "ubqs/clash") || p.IsActorPlayingSound(CHAN_BODY, "ubqs/v2/clash")
				|| p.IsActorPlayingSound(CHAN_BODY, "ubqs/v3/clash"))
				Clash(p.pos);
		}
		pings.Clear();
		// its clash flash star (UBQS_ClashFlash.Burst: parries, blade on blade)
		if (sClashStar >= 0)
		{
			for (int i = 0; i < sfxNew.Size(); i++)
			{
				let f = sfxNew[i];
				if (f && f.sprite == sClashStar) Clash(f.pos);
			}
		}
		sfxNew.Clear();
		// Force Lightning: arcs along each live bolt, a crackle where it lands
		for (int i = 0; i < beams.Size(); i++)
		{
			let b = beams[i];
			if (!b) { beams.Delete(i); i--; continue; }
			if (b.bInvisible || ((level.maptime + i) & 1) != 0) continue;
			double el = 90.0 - b.pitch;   // the beam lies along its UP axis: pitch = 90 - elevation
			Vector3 dir = (cos(el) * cos(b.angle), cos(el) * sin(b.angle), sin(el));
			double len = b.scale.y * 256.0;
			Vector3 at = level.Vec3Offset(b.pos, dir * len * frandom[RSQFXG](0.2, 0.85));
			if (SkyAt(at, 8)) continue;
			let a = Fx(at, sArc, 6, 1, frandom[RSQFXG](0.45, 0.7), 1.0, (0, 0, 0), 1.0, 2);
			if (a) a.roll = frandom[RSQFXG](0, 360);
			Vector3 end = level.Vec3Offset(b.pos, dir * len);
			if (((level.maptime >> 1) + i) % 3 == 0 && !SkyAt(end, 8))
				Fx(end, sBurst, 8, 1, 0.3, 0.9, (0, 0, 0), 1.0, 2);
		}
	}
}
