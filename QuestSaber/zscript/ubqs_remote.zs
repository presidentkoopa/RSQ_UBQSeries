// RSQ Saber -- THE REMOTE: the training remote and its bolts.
// (work order item 16, 2026-12-23, codereads/QuestSaber.md section 8: zscript.txt was one file of 7,900 lines. It is
// split into five parts by job, MOVED and not rewritten; zscript.txt keeps the shared small things and the handlers.)


// ==========================================================================================================
// THE TRAINING REMOTE (the Falcon, A New Hope): a little drone that circles in front of you and stings you
// with bolts for practice. Deflect them. ubqs_remote_level 1-3 sets where it starts; ubqs_remote_sting
// how much a hit hurts (0: not at all). It keeps score on screen, and pays RSQ_Score if loaded: rounds,
// streaks and a knock-down (see THE GAME below). Summoned and dismissed from the menu, or
// `netevent ubqs_remote`.
// ==========================================================================================================
class UBQS_Remote : Actor
{
	// A SHORT IN-PLAY MESSAGE AS A TOAST (design/PRESENTATION_GUIDE.md 5, owner 2026-11-16 03:11): RSQ VisualRewards, by name,
	// GetInt "toast" "<kind>|<text>" (kind: health, armor, invuln, ammo, lives, up, down, info). True when it took it; no
	// VisualRewards (or one without toasts, answering 0) -> false, and the caller prints as before
	static bool Toast(Actor who, String kind, String text)
	{
		if (!who) return false;
		let it = UBQS_Lookup.Find("RSQVR_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') return s.GetInt("toast", kind .. "|" .. text, 0, 0, who) > 0;
		return false;
	}

	Actor trainee;
	double th, om, rad, hgt;
	double radWant, hgtWant;   // where it has decided to be: see Tick
	int nextShot, windup, windupBase, nextChirp, omUntil;
	int shots, deflects, stung, struck;
	// THE GAME (the owner, 10-27: "have some more fun with the target droid, tie it into RS Score").
	// Knock its bolts back into it: each deflect and each hit pays, a STREAK of deflects without being
	// stung multiplies the hits, and HITS_TO_DOWN hits in a round knock it out of the air -- a big award,
	// and after a breath it comes back one round harder (faster, more often), for as long as you last.
	const HITS_TO_DOWN = 4;
	const BACK_AFTER = 105;		// tics it lies there
	int streak, best, round, roundHits, points, downUntil;
	// THE ROUND'S CLOCK (owner 11-10): 30 s a round. Held while it is down; it runs from :30 again when it rises. At :00
	// before the fourth hit the training is over (owner 11-10: "Training over"): the remote leaves and says how you did.
	const ROUND_TICS = 30 * TICRATE;
	int roundEnd;    // the tic this round's clock runs out; 0 while held
	// A SABER MINIGAME (owner 11-10: "it's a saber only thing ... we switch off saber, it goes away and the minigame is over").
	// Summoned only with a saber in a hand; with none in either hand (nor one being drawn) for NO_SABER_TICS, the training
	// is over (TrainingOver). The grace covers a swap from one saber to the other.
	const NO_SABER_TICS = 10;
	int noSaber;
	static bool HoldsSaber(Actor mo)
	{
		if (!mo || !mo.player) return false;
		let p = mo.player;
		return p.ReadyWeapon is "UBQS_SaberBase" || p.OffhandWeapon is "UBQS_SaberBase" || p.PendingWeapon is "UBQS_SaberBase";
	}

	Default
	{
		Radius 5;
		Height 8;
		Health 1000;
		Mass 10;
		+NOGRAVITY
		+SHOOTABLE
		-SOLID
		+NOBLOOD
		+NOTARGET
		+DONTSPLASH
		+NOTAUTOAIMED
		+DONTTHRUST
		+NODAMAGETHRUST
		+FLOAT
		+NOBLOCKMONST
		Tag "Training remote";
	}
	// the level climbs with the rounds: 1-3 from the setting upward, and past 3 every round shortens
	// the gaps between its shots (Pace)
	int Level() { return clamp(UBQS_Data.I(trainee, "ubqs_remote_level", 2) + round, 1, 3); }
	double Pace()
	{
		int over = UBQS_Data.I(trainee, "ubqs_remote_level", 2) + round - 3;
		return over > 0 ? max(0.4, 0.85 ** over) : 1.0;
	}
	double Mult() { return 1.0 + 0.1 * min(streak, 10); }
	// RSQ SLOWMO (owner 11-10): a short slow on every deflect and a longer one when it goes down, through SlowMo's own door
	// and its "Training Remote" row (marked "ubqs_remoteslowmo" the same tic, by name). From the trainee's machine only.
	const SLOW_DEFLECT = 300;
	const SLOW_DOWN = 1500;
	void Slow(int ms)
	{
		if (!trainee || !trainee.player || trainee.player != players[consoleplayer]) return;
		EventHandler.SendNetworkEvent("rsm_pulse", ms, 35);
		EventHandler.SendNetworkEvent("ubqs_remoteslowmo");
	}
	// PAID ROUNDS A MAP (2026-12-19, design/ECONOMY.md 7.4, owner: "Farms"): the remote could be called from the options in
	// any quiet room with no limit on rounds, each round paying more RSQ Score than the last and every Remote Down healing
	// 25: ten rounds were about 29,000 points (three Score lives at the bar's least size) and 250 health. Now only the
	// first Paid Rounds (ubqs_remote_paid, 2) rounds cleared on a map pay Score and heal (about 2,700 points and 50 health
	// at the default level: under a third of the smallest 1UP bar). Past them it is practice: the remote, its slow motion
	// and its counts go on as before, and nothing is paid. The count is the trainee's for the map (UBQS_RemotePaid),
	// however often the remote is called. 0: no limit, as before.
	int PaidCap() { let c = UBQS_CvKeep.Find("ubqs_remote_paid"); return c ? max(0, c.GetInt()) : 2; }
	UBQS_RemotePaid PaidTok()
	{
		if (!trainee) return null;
		let t = UBQS_RemotePaid(trainee.FindInventory("UBQS_RemotePaid"));
		if (!t) { trainee.GiveInventory("UBQS_RemotePaid", 1); t = UBQS_RemotePaid(trainee.FindInventory("UBQS_RemotePaid")); }
		if (t && !(t.map ~== level.MapName)) { t.map = level.MapName; t.rounds = 0; }
		return t;
	}
	bool Paid() { int cap = PaidCap(); if (cap <= 0) return true; let t = PaidTok(); return !t || t.rounds < cap; }
	void Pay(String label, int pts)
	{
		if (!Paid()) return;
		points += pts;
		UBQS_Data.Award(trainee, label, pts);
	}
	void Down()
	{
		int bonus = int(300 * Level() * (1.0 + 0.5 * round));
		bool paid = Paid();
		Pay("Remote Down", bonus);
		// FOUR HITS HEAL (owner 11-10: "four successful hits on the training droid restore 25 health, because why not?")
		if (paid && trainee && trainee.health > 0) trainee.GiveBody(25);
		int cap = PaidCap();
		let tok = PaidTok();
		if (paid && tok) tok.rounds++;
		Slow(SLOW_DOWN);
		if (trainee && !paid) trainee.A_Print(String.Format("REMOTE DOWN!  practice\nround %d cleared -- best streak %d\nthis map's %d paid round%s are used", round + 1, best, cap, cap == 1 ? "" : "s"), 3.0);
		else if (trainee && cap > 0 && tok && tok.rounds >= cap) trainee.A_Print(String.Format("REMOTE DOWN!  +%d\nround %d cleared -- best streak %d\nlast paid round on this map", bonus, round + 1, best), 3.0);
		else if (trainee) trainee.A_Print(String.Format("REMOTE DOWN!  +%d\nround %d cleared -- best streak %d", bonus, round + 1, best), 3.0);
		A_StartSound("ubqs/rsad", CHAN_VOICE, 0, 1.0);
		UBQS_FX.Fx(pos + (0, 0, height * 0.5), 'UXRE', 1, 3, 0.14, 1.0);
		downUntil = level.maptime + BACK_AFTER;
		roundEnd = 0;     // the clock is held while it lies there
		Panel();
		bNoGravity = false;
		windup = 0;
		frame = 0;
		round++;
		roundHits = 0;
	}
	void TrainingOver()
	{
		if (trainee) trainee.A_Print(String.Format("TRAINING OVER\nrounds cleared %d   best streak %d   points %d", round, best, points), 4.0);
		if (trainee) trainee.A_StartSound("ubqs/rbeep", CHAN_VOICE, CHANF_OVERLAP, 1.0);
		Destroy();
	}
	override void OnDestroy()
	{
		for (int i = 0; i < pg.Size(); i++) if (pg[i]) pg[i].Destroy();
		if (trainee) trainee.TakeInventory("UBQS_RemoteOut", 1);
		Super.OnDestroy();
	}

	// ---- THE WRIST PANEL (owner 11-10: layout B, design/mockups/saber_remote/panel_B.png) ---------------------------------
	// Over the off-hand controller, in Score's place (owner: "Panel replaces Score"; Score hides its digits while the
	// trainee carries UBQS_RemoteOut). The round's clock big on top in JFO digits, the four hit pips under it (red: a hit
	// you've landed), and below, the round (blue) and the deflect streak (gold) in the series' QVW letters. No backing:
	// QZD 17.3 draws a canvas black in VR, so like Score's wrist digits each glyph is a billboard actor whose picture is
	// set through picnum (graphics/remote, copied from RSQ VisualRewards' fonts, each centred by its grAb), drawn
	// AddShaded in its colour, two layers deep. Shown only with a VR off hand; out of VR Report's print stands in.
	const PANEL_N = 14;
	const PANEL_LAYERS = 2;
	Array<Actor> pg;
	transient TextureID texV[13], texJ[10], texPip[2];
	transient bool texFound;
	Array<int> qTex, qCol;          // the glyphs this tic: picture (index into Tex), colour
	Array<double> qX, qZ, qH;       // across (m, centred later per row), up from the hand (m), height (m)

	private void FindTex()
	{
		texFound = true;
		String v = "0123456789:RX";
		for (int i = 0; i < 13; i++) texV[i] = TexMan.CheckForTexture(String.Format("UBQV%03d", v.ByteAt(i)), TexMan.Type_Any);
		for (int i = 0; i < 10; i++) texJ[i] = TexMan.CheckForTexture(String.Format("UBQJ%03d", 48 + i), TexMan.Type_Any);
		texPip[0] = TexMan.CheckForTexture("UBQPIP0", TexMan.Type_Any);
		texPip[1] = TexMan.CheckForTexture("UBQPIP1", TexMan.Type_Any);
	}
	// 0-12 the QVW letters "0123456789:RX", 20-29 JFO digits, 40/41 the empty/lit pip
	private TextureID Tex(int k)
	{
		if (k >= 40) return texPip[clamp(k - 40, 0, 1)];
		if (k >= 20) return texJ[clamp(k - 20, 0, 9)];
		return texV[clamp(k, 0, 12)];
	}
	bool PanelCan()
	{
		let pmo = PlayerPawn(trainee);
		return pmo && pmo.player && pmo.health > 0 && pmo.OverrideAttackPosDir && pmo.player.PlayInVR && pmo.AttackPos != pmo.OffhandPos;
	}
	// one row of glyphs at height z, centred: each glyph as wide as its picture at that height, plus a gap
	private void Row(Array<int> ks, Array<int> cols, double z, double h, double gap)
	{
		double w = 0;
		Array<double> ws;
		for (int i = 0; i < ks.Size(); i++)
		{
			Vector2 sz = TexMan.GetScaledSize(Tex(ks[i]));
			double gw = sz.y > 0 ? h * sz.x / sz.y : h;
			ws.Push(gw); w += gw + (i > 0 ? gap : 0);
		}
		double x = -w * 0.5;
		for (int i = 0; i < ks.Size(); i++)
		{
			qTex.Push(ks[i]); qCol.Push(cols[i]); qX.Push(x + ws[i] * 0.5); qZ.Push(z); qH.Push(h);
			x += ws[i] + gap;
		}
	}
	private void Word(String t, int col, Array<int> ks, Array<int> cols)
	{
		String v = "0123456789:RX";
		for (int i = 0; i < int(t.Length()); i++) { int k = v.IndexOf(t.Mid(i, 1)); if (k >= 0) { ks.Push(k); cols.Push(col); } }
	}
	void Panel()
	{
		if (!texFound) FindTex();
		let pmo = PlayerPawn(trainee);
		bool can = PanelCan();
		qTex.Clear(); qCol.Clear(); qX.Clear(); qZ.Clear(); qH.Clear();
		if (can)
		{
			int GOLD = 0xFFD040, BLUE = 0x5AAAFF, RED = 0xFF4632, DIM = 0x50505F;
			// the clock: ":30" while held, else the seconds left, rounded up
			int left = roundEnd > 0 ? max(0, roundEnd - level.maptime) : ROUND_TICS;
			int secs = min(30, (left + TICRATE - 1) / TICRATE);
			Array<int> ks; Array<int> cs;
			ks.Push(10); cs.Push(GOLD);
			ks.Push(20 + secs / 10); cs.Push(GOLD);
			ks.Push(20 + secs % 10); cs.Push(GOLD);
			Row(ks, cs, 0.100, 0.030, 0.002);
			ks.Clear(); cs.Clear();
			for (int i = 0; i < HITS_TO_DOWN; i++) { ks.Push(i < roundHits ? 41 : 40); cs.Push(i < roundHits ? RED : DIM); }
			Row(ks, cs, 0.074, 0.012, 0.005);
			ks.Clear(); cs.Clear();
			Word(String.Format("R%d", min(round + 1, 99)), BLUE, ks, cs);
			int r = ks.Size();
			Word(String.Format("X%d", min(streak, 99)), GOLD, ks, cs);
			// round and streak sit apart, either side of the middle: two rows of one word each
			Array<int> k1; Array<int> c1; Array<int> k2; Array<int> c2;
			for (int i = 0; i < ks.Size(); i++) { if (i < r) { k1.Push(ks[i]); c1.Push(cs[i]); } else { k2.Push(ks[i]); c2.Push(cs[i]); } }
			int a0 = qTex.Size();
			Row(k1, c1, 0.052, 0.012, 0.001);
			for (int i = a0; i < qTex.Size(); i++) qX[i] -= 0.022;
			a0 = qTex.Size();
			Row(k2, c2, 0.052, 0.012, 0.001);
			for (int i = a0; i < qTex.Size(); i++) qX[i] += 0.022;
		}
		int n = min(qTex.Size(), PANEL_N);
		if (pg.Size() < PANEL_N * PANEL_LAYERS) pg.Resize(PANEL_N * PANEL_LAYERS);
		if (!can || n == 0) { for (int i = 0; i < pg.Size(); i++) if (pg[i]) pg[i].bINVISIBLE = true; return; }
		Vector3 hand = pmo.OffhandPos;
		let c = UBQS_CvKeep.Find("vr_vunits_per_meter");
		double upm = (c && c.GetFloat() >= 1.0 && !multiplayer) ? c.GetFloat() : 34.0;
		double ps = level.pixelstretch > 0.1 ? level.pixelstretch : 1.2;
		Vector2 v = hand.xy - pmo.pos.xy;
		double vl = v.Length();
		Vector2 right = vl > 0.5 ? (v.y, -v.x) / vl : (sin(pmo.angle), -cos(pmo.angle));
		double alpha = 1.0;
		for (int i = 0; i < PANEL_N * PANEL_LAYERS; i++)
		{
			int g = i / PANEL_LAYERS;
			if (g >= n) { if (pg[i]) pg[i].bINVISIBLE = true; continue; }
			Vector3 at = hand + (right.x * qX[g] * upm, right.y * qX[g] * upm, qZ[g] * upm / ps);
			if (!pg[i]) pg[i] = Actor.Spawn("UBQS_PanelGlyph", at, NO_REPLACE);
			let q = pg[i];
			if (!q) continue;
			q.SetOrigin(at, true);
			TextureID t = Tex(qTex[g]);
			Vector2 sz = TexMan.GetScaledSize(t);
			double sc = sz.y > 0 ? qH[g] * upm / sz.y : 1.0;
			q.picnum = t;
			q.Scale = (sc, sc);
			if (q.Alpha != alpha) q.A_SetRenderStyle(alpha, STYLE_AddShaded);
			q.SetShade(qCol[g]);
			q.bINVISIBLE = !t.IsValid();
		}
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		th = 0;
		om = 1.6;
		rad = 104;   // (owner 11-10: a little further away; was 72)
		hgt = 0;
		nextShot = level.maptime + 70;
		nextChirp = level.maptime + 35;
	}
	void Report()
	{
		if (PanelCan()) return;   // the wrist panel shows it (owner 11-10); this print is the flat-screen fallback
		if (trainee) trainee.A_Print(String.Format("TRAINING REMOTE   round %d   streak %d (x%.1f)\nhits %d/%d   deflected %d   stung %d   points %d",
			round + 1, streak, Mult(), roundHits, HITS_TO_DOWN, deflects, stung, points), 2.0);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!trainee || !trainee.player) { Destroy(); return; }
		// KNOCKED DOWN: it falls, lies there a moment, and rises for the next round
		if (downUntil > 0)
		{
			if (level.maptime < downUntil) { Panel(); return; }
			downUntil = 0;
			bNoGravity = true;
			vel = (0, 0, 2);
			nextShot = level.maptime + 70;
			String rt = String.Format("TRAINING REMOTE: round %d", round + 1);
			if (trainee && !Toast(trainee, "info", rt)) trainee.A_Print(rt, 2.0);
			A_StartSound("ubqs/rbeep", CHAN_VOICE, 0, 1.0 /* fixed: was ubqs_remote_chirp, never a setting */);
		}
		if (HoldsSaber(trainee)) noSaber = 0;
		else if (++noSaber > NO_SABER_TICS) { TrainingOver(); return; }
		if (roundEnd == 0) roundEnd = level.maptime + ROUND_TICS;
		if (!trainee.FindInventory("UBQS_RemoteOut")) trainee.GiveInventory("UBQS_RemoteOut", 1);
		if (level.maptime >= roundEnd) { TrainingOver(); return; }
		Panel();
		// THE DANCE: round you, out in front, drifting in and out and up and down
		if (level.maptime >= omUntil)
		{
			om = frandom[UBQSRem](0.8, 2.6) * (random[UBQSRem](0, 1) ? 1 : -1);
			omUntil = level.maptime + random[UBQSRem](25, 70);
			// a new place to be, re-rolled with the new direction: somewhere between in your face and
			// the far side of the room, at any height from your knees to above your head
			radWant = frandom[UBQSRem](104.0, 300.0);
			hgtWant = frandom[UBQSRem](-26.0, 42.0);
		}
		// ALL THE WAY ROUND. It used to bounce off +-70 degrees, so it never left the arc in front of
		// you -- you could stand still and face it the whole session.
		th += om;
		if (th >= 360.0) th -= 360.0;
		if (th < 0.0) th += 360.0;
		// IN AND OUT. Easing toward a target reads as the remote deciding to close or back off; the old
		// +-1.5 a tic inside a 44-unit band was a wobble you could not see.
		if (radWant <= 0) { radWant = frandom[UBQSRem](104.0, 300.0); hgtWant = frandom[UBQSRem](-26.0, 42.0); }
		rad = clamp(rad + clamp(radWant - rad, -3.5, 3.5), 56.0, 300.0);
		hgt = clamp(hgt + clamp(hgtWant - hgt, -1.6, 1.6), -26.0, 42.0);
		double a = trainee.angle + th;
		double eye = trainee.player.viewheight;
		Vector3 want = trainee.Vec3Offset(cos(a) * rad, sin(a) * rad, eye - 6.0 + hgt + sin(level.maptime * 9.0) * 2.0);
		Vector3 dv = level.Vec3Diff(pos, want);
		if (dv.Length() > 512.0) { SetOrigin(want, false); vel = (0, 0, 0); }
		else
		{
			Vector3 v = dv * 0.12;
			if (v.Length() > 14.0) v = v.Unit() * 14.0;   // it has three times as far to travel now
			vel = vel * 0.5 + v * 0.5;
		}
		Vector3 to = level.Vec3Diff(pos, trainee.pos + (0, 0, eye * 0.8));
		angle = VectorAngle(to.x, to.y);
		// THE SHOT: a beep, its lamps glow for a moment, then it stings
		if (windup > 0)
		{
			// min(windup, windupBase): the puff grows over the LEVEL's own telegraph length. Without this the
			// extra warning tics drive (12 - windup) through zero and negative, and UBQS_FX.Fx sets
			// scale = (sc, sc) unclamped -- so the warning the slider exists to lengthen would shrink to
			// nothing and then come back mirrored. At ubqs_remote_warn 0 this is identical to today.
			if ((windup & 1) == 0) UBQS_FX.Fx(pos + (0, 0, height * 0.5), 'UXRE', 1, 3, 0.04 + 0.006 * (12 - min(windup, max(windupBase, 1))), 0.9);
			if (--windup == 0) { Fire(); frame = 0; }
		}
		else if (trainee.health > 0 && level.maptime >= nextShot)
		{
			// ubqs_remote_warn: the windup IS the player's reaction window, and it was welded to the level --
			// you could not ask for fast bolts AND a fair warning, which is the whole point of a trainer.
			// UBQS_Remote is an Actor: UBQS_Data.I(trainee, ...), not UInt(). windupBase keeps the LEVEL's own
			// telegraph length, so the extra tics are a quiet early glow and the growing ramp still runs over
			// the last windupBase tics exactly as it does today.
			windupBase = 12 - Level() * 2;
			windup = windupBase + clamp(0 /* fixed: was ubqs_remote_warn, never a setting */, 0, 20);
			frame = 1;
			A_StartSound("ubqs/rcharge", CHAN_BODY, 0, 0.7);
		}
		if (level.maptime >= nextChirp)
		{
			nextChirp = level.maptime + random[UBQSRem](60, 160);
			// A droid chirping every two to five seconds for a whole training session, with no off switch.
			// The RNG above stays unconditional; only the sound is scaled (0 = quiet). All three ubqs/rbeep
			// sites read this cvar, so 0 really does mean a quiet remote.
			A_StartSound("ubqs/rbeep", CHAN_VOICE, 0, 0.6 * 1.0 /* fixed: was ubqs_remote_chirp, never a setting */);
		}
	}
	void Fire()
	{
		if (!trainee) return;
		static const double SPD[] = { 7.0, 9.0, 12.0 };
		static const int GAPMIN[] = { 45, 30, 18 };
		static const int GAPMAX[] = { 90, 60, 40 };
		int L = Level() - 1;
		Vector3 at = trainee.pos + (frandom[UBQSRem](-8, 8), frandom[UBQSRem](-8, 8), trainee.height * frandom[UBQSRem](0.45, 0.85));
		Vector3 from = pos + (0, 0, height * 0.5);
		Vector3 d = level.Vec3Diff(from, at);
		if (d.Length() < 1) return;
		d = d.Unit();
		let b = UBQS_RemoteBolt(Spawn("UBQS_RemoteBolt", from + d * 6.0));
		if (b)
		{
			b.target = self;
			b.home = self;
			b.rgb = 0xFF3020;
			b.Speed = SPD[L];
			b.vel = d * SPD[L];
			b.angle = VectorAngle(d.x, d.y);
			b.pitch = -asin(clamp(d.z, -1.0, 1.0));
		}
		shots++;
		A_StartSound("ubqs/rfire", CHAN_WEAPON);
		nextShot = level.maptime + int(random[UBQSRem](GAPMIN[L], GAPMAX[L]) * Pace());
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		// a deflected sting back into it: a point to you. A swat with the blade (or a shot): knocked away.
		if (downUntil > 0) return 0;
		if (inflictor is "UBQS_RemoteBolt")
		{
			struck++;
			roundHits++;
			Pay("Deflect", int(50 * Level() * Mult()));
			A_StartSound("ubqs/rsad", CHAN_VOICE);
			if (roundHits >= HITS_TO_DOWN) { Down(); return 0; }
			Report();
		}
		else A_StartSound("ubqs/rbeep", CHAN_VOICE, 0, 1.0 /* fixed: was ubqs_remote_chirp, never a setting */);
		Vector3 kick = (frandom[UBQSRem](-1, 1), frandom[UBQSRem](-1, 1), frandom[UBQSRem](0, 1));
		if (source && source != self)
		{
			Vector3 away = level.Vec3Diff(source.pos, pos);
			if (away.Length() > 1) kick = away.Unit() + (0, 0, 0.3);
		}
		vel += kick * 8.0;
		nextShot = max(nextShot, level.maptime + 35);
		return 0;
	}
	States
	{
	Spawn:
		UBRM A -1;
		Stop;
	Register:
		UBRM B -1;
		Stop;
	}
}

// the wrist panel's glyph (UBQS_Remote.Panel): a billboard whose picture is set through picnum
class UBQS_PanelGlyph : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +BRIGHT +NOTIMEFREEZE
		RenderStyle "AddShaded";
		Radius 1; Height 1;
	}
	States { Spawn: TNT1 A -1 Bright; Stop; }
}
// carried while your training remote is out: RSQ Score's wrist digits step aside for the panel (looked up by name)
// the trainee's paid rounds on this map (UBQS_Remote Paid / Down)
class UBQS_RemotePaid : Inventory
{
	String map;
	int rounds;
	Default { +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.QUIET Inventory.MaxAmount 1; }
}

class UBQS_RemoteOut : Inventory
{
	Default { +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE +INVENTORY.QUIET Inventory.MaxAmount 1; }
}

class UBQS_RemoteBolt : UBQS_Bolt
{
	UBQS_Remote home;
	bool counted;
	Default
	{
		Speed 9;
		Radius 2;
		Height 3;
		DamageFunction (1);
		DamageType "Remote";
		Obituary "%o was stung by a training remote.";
	}
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (passive) return true;
		bool back = target && target.player;          // deflected: it is yours now
		if (other is "UBQS_Remote") return back;
		if (other.player) return !back;
		return back && other.bShootable;
	}
	override int DoSpecialDamage(Actor victim, int damage, Name damagetype)
	{
		if (victim && victim.player && home && victim == home.trainee)
		{
			home.stung++;
			home.streak = 0;
			home.Report();
			return 2 /* fixed: was ubqs_remote_sting, never a setting */;
		}
		if (victim is "UBQS_Remote") return 1;
		return 10;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!counted && home && target && target.player) CountDeflect();
	}
	// a deflect, counted once: the streak, its points, the 0.3 s slow (RSQ SlowMo). pay false: a block, which pays
	// nothing (owner 11-11 19:1x, "Pay nothing")
	void CountDeflect(bool pay = true)
	{
		if (counted || !home) return;
		counted = true;
		home.deflects++;
		home.streak++;
		home.best = max(home.best, home.streak);
		if (pay) home.Pay("Deflect", 10 * home.Level());
		home.Slow(home.SLOW_DEFLECT);
		home.Report();
	}
	// BLOCKED (Gun Bonsai VR, Deflector not learned: the blade stops the bolt dead, UBQS_SaberBase.BatBack). For the remote it
	// counts as a deflect: the streak and the 0.3 s slow (owner 11-11: "streak and slow only"), and NO points (owner 11-11
	// evening: "Pay nothing"). No hit: no pip, so blocks never knock it down; only a bolt sent back lights a pip. The caller
	// destroys the bolt after.
	void CountBlock(Actor by)
	{
		CountDeflect(false);
	}
}
