// RSQ Gadgets -- THE SENTRIES, AND THE HEADS THAT SNAP ON. Three of them, each a gadget of its own (turret.zs): the cannon, the heavy gatling, the light one.
// It stands on folded legs, the legs go out, the gun looks round. Then it looks for a monster every 8 tics and follows it as fast as it can turn. The kills
// are yours; a grip on it takes it back with the health, the head and the rounds it has.
//
// THE HEADS (owner 2026-12-23 00:50: "go on the sentry expansion"), out of Mor'ladim's three pods. They go on any of the three:
//   0 its own gun (turret.zs)                       1 missile  three homing missiles, then 3.5 s
//   2 flame    a short cone swept side to side; what it touches burns on      3 shock  jumps from the first to two more near it and stops them short
//
// A SENTRY IS ONE MAGAZINE, and the figures on its side say what is left of it. Its last quarter it glitches, worse and worse, and empty it is red (RSQ FX
// Lab Guns' own low ammo and empty, on our mesh); it stands dead a moment and burns away. A head put on it brings a magazine of its own. SMACK IT (hand.zs
// Smacks), or alt fire with a sentry or a head in the hand: OVERDRIVE, fire in its veins, twice the rate until it is empty, and it cannot be taken back.
//
// The actors: this one (the base, one model of 17 frames), the head, and on the head's joints its sections (the barrel is one); the figures; and under one
// of the old heads their yoke.
// WHO DID IT: every hit is DamageMobj with the owner as the source, so the score, the obituary and every mod that asks get the player. A friend in the
// line of fire: the gun does not shoot. The player's own shots hit it (hand.zs FRIENDLY FIRE).
class RSQGA_SentryOut : RSQGA_Out
{
	const OPEN0 = 4;			// tics on its folded legs; then two tics a frame
	const READY = 38;			// the feet are out and the gun is awake
	// what is kept of one taken back, in one number: 8 bits its health (a share of the whole, 255 all of it), 2 its head, 8 its rounds, the rest its kills
	// (owner 2026-12-23: "The sentry shows its kills"; it keeps the count when taken back)
	static int Pack(int hp, int k, int shots, int killed) { return clamp(hp, 1, 255) | (clamp(k, 0, 3) << 8) | (clamp(shots, 0, 255) << 10) | (clamp(killed, 0, 8191) << 18); }
	static int KeptHead(int had) { return (had >> 8) & 3; }
	static int KeptShots(int had) { return (had >> 10) & 255; }
	static int KeptKills(int had) { return (had >> 18) & 8191; }
	static const int HEADMAG[] = { 0, 12, 200, 14 };		// rounds, by head: 4 volleys, 11 s of flame, 14 arcs (the numbers are Claude's)
	static const double HEADFAR[] = { 0, 1800, 250, 420 };
	int shots;					// ... left
	bool driven;				// OVERDRIVE
	int dryAge;					// tics it has stood empty
	String wears;				// the look on its head now
	int turretNo;				// which of the three (or of those that came later): set before it stands
	transient RSQGA_Turret tur;		// ... and its card
	Array<RSQGA_SentryPart> sections;	// what is bolted to its joints
	RSQGA_Figure figs[3];
	RSQGA_Turret Card() { if (!tur) { let h = RSQGA_Handler.Get(); if (h) tur = h.TurretCard(turretNo); } return tur; }
	int Mag(int k) { return k > 0 ? HEADMAG[k] : Card() ? tur.Mag() : 100; }
	double Reach() { double f = kind > 0 ? HEADFAR[kind] : Card() ? tur.Far() : 1000.0; for (int i = 0; i < sections.Size(); i++) if (sections[i]) f *= sections[i].Far(); return f; }
	double PivotUp() { return (Card() ? tur.Pivot() : 30.0) + (kind > 0 && tur ? tur.SnapUp() : 0); }
	int Share() { return clamp(health * 255 / max(Whole(), 1), 1, 255); }
	int Whole() { return Card() ? tur.Whole() : 250; }

	// a section onto its joint: one a joint, the newest stays
	RSQGA_SentryPart Bolt(class<RSQGA_SentryPart> c)
	{
		if (!c || !Card()) return null;
		let p = RSQGA_SentryPart(Spawn(c, pos, NO_REPLACE));
		if (!p) return null;
		p.home = self;
		for (int i = sections.Size() - 1; i >= 0; i--)
		{
			let o = sections[i];
			if (o && o.Joint() != p.Joint()) continue;
			if (o) o.Destroy();
			sections.Delete(i);
		}
		sections.Push(p);
		p.Bolted();
		return p;
	}

	RSQGA_SentryYoke yoke;
	RSQGA_SentryHead head;
	Actor foe;
	bool whir;					// its barrels are heard turning
	int kind;					// the head on it
	bool loaner;				// it came with a head, on a tripod of its own: taken back it is that head again
	int kills, killsShown;		// what it has killed; the number RSQ VisualRewards holds over it (Count)
	double aimYaw, aimPitch, spin, turned;
	int fireAt, flashTill, volley;
	// its pictures, looked up once (Pics): the engine goes through its whole list of names at each ask, and keeps only the last answer (src/gamedata/info.cpp:257)
	transient SpriteID sprBase, sprBarrel, sprGun, sprPod, sprFlame, sprShock;
	transient SpriteID sprGreen, sprYellow, sprOrange, sprRed;		// ... and its figures', by what is left
	transient bool sprGot;

	Default
	{
		Health 250;
		Radius 18;
		Height 46;
		+SHOOTABLE
		+SOLID
		+NOTARGETSWITCH
		// thrown (2026-12-23), it flies and bounces as the mine does; put down by hand it is never a missile (out.zs Set)
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.3; WallBounceFactor 0.3; BounceSound "rsqga/clank";
	}

	override class<RSQGA_Tool> Tool() { if (loaner) return RSQGA_Head.Of(kind); if (Card()) return tur.Tool(); return "RSQGA_SentryGun"; }
	override int Kept() { return Pack(Share(), kind, shots, kills); }
	override bool MayTake() { return health > 0 && age >= READY && shots > 0 && !driven; }
	override Vector3 HoldAt() { return pos + (0, 0, PivotUp()); }
	override String Skins() { String q = Card() ? tur.Skin() : "1", o = ""; for (int i = 0; tur && i < tur.BaseParts(); i++) o = o .. q; return o; }
	static String HeadSkins(int k) { return k == 1 ? "M-" : k == 2 ? "F-" : "K-"; }
	// a look on its head; on all of it when it burns
	void DressHead(String look)
	{
		if (!head || (look == wears)) return;
		wears = look;
		String on = "";
		if (kind > 0) on = HeadSkins(kind);
		else for (int i = 0; Card() && i < tur.HeadParts(); i++) on = on .. tur.Skin();
		RSQGA_Looks.Wear(head, 0, on, look);
		for (int i = 0; i < sections.Size(); i++) if (sections[i]) sections[i].Dress(look);
	}
	override void Dress(String look) { Super.Dress(look); if (yoke) RSQGA_Looks.Wear(yoke, 0, "S", look); DressHead(look); }
	void Overdrive()
	{
		if (driven || !Standing() || shots <= 0) return;
		driven = true; spin = 1;
		A_StartSound("rsqga/ready", CHAN_VOICE, 0, 1.0, ATTN_NORM, 1.5); A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP);
		RSQGA_Looks.Embers(self, 14, 10, PivotUp() + 12, false);
	}
	static void DriveAll(PlayerPawn by)
	{
		let h = RSQGA_Handler.Get();
		if (h) for (int i = 0; i < h.outs.Size(); i++) { let s = RSQGA_SentryOut(h.outs[i]); if (s && s.target == by) s.Overdrive(); }
	}
	// a shot gone; how long until the next
	int Rest(int t) { double k = driven ? 2 : 1; for (int i = 0; i < sections.Size(); i++) if (sections[i]) k *= sections[i].Rate(); return level.maptime + max(int(t / k + 0.5), 1); }
	int Wait(int t) { shots = max(shots - 1, 0); return Rest(t); }
	override void Begin(int had)
	{
		Card();
		health = Whole();
		if (had <= 0) { shots = Mag(kind); return; }
		kind = KeptHead(had); shots = KeptShots(had); kills = KeptKills(had);
		health = max((had & 255) * Whole() / 255, 1);
	}
	bool Standing() { return health > 0 && age >= READY && !spent; }

	// THROWN: a shut case, small, that nothing can shoot or bump into until it has come to rest
	override void Flung() { A_SetSize(9, 12); bSolid = false; bShootable = false; Base(0); }
	override void Landed()
	{
		if (wasFlung)
		{
			wasFlung = false;
			if (!Grow()) return;
			bSolid = true; bShootable = true;
			angle = flungYaw;
		}
		aimYaw = angle; aimPitch = 0;
		RSQGA_Handler.Watch(self);
		A_StartSound("rsqga/clank", CHAN_BODY);
		sprGot = false;
		Bolt("RSQGA_SentryBarrel");
		head = RSQGA_SentryHead(Spawn("RSQGA_SentryHead", pos, NO_REPLACE));
		Parts();
	}

	void Pics()
	{
		if (sprGot || !Card()) return;
		sprGot = true;
		sprBase = GetSpriteIndex(tur.Pic(0)); sprGun = GetSpriteIndex(tur.Pic(1)); sprBarrel = GetSpriteIndex(tur.Pic(2));
		sprPod = GetSpriteIndex('QGAK'); sprFlame = GetSpriteIndex('QGAL'); sprShock = GetSpriteIndex('QGAN');
		sprGreen = GetSpriteIndex('QGNG'); sprYellow = GetSpriteIndex('QGNY'); sprOrange = GetSpriteIndex('QGNO'); sprRed = GetSpriteIndex('QGNR');
	}
	void Base(int f) { Pics(); if (sprGot) sprite = sprBase; frame = f; }

	// another head on the same tripod, with n rounds of its own
	void Swap(int k, int n)
	{
		DressHead("");
		kind = k; shots = n; dryAge = 0; driven = false; foe = null; spin = 0; volley = 0; fireAt = level.maptime + 20; flashTill = 0;
		A_StartSound("rsqga/arm", CHAN_BODY); A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.8);
	}

	// the head on its legs wherever they are, what is bolted to it, and the figures on its side
	void Parts()
	{
		if (!Card()) return;
		double f = clamp((age - OPEN0) / 2.0, 0.0, 16.0);
		int i = int(f), j = min(i + 1, 16);
		Base(i);
		double rise = tur.Rise(i), next = tur.Rise(j);
		Vector3 at = pos + (0, 0, PivotUp() + rise + (next - rise) * (f - i));
		bool old = kind > 0;
		// standing, they are only turned: moved again only when the sentry itself has moved (a lift, a car under it)
		if (old && !yoke) yoke = RSQGA_SentryYoke(Spawn("RSQGA_SentryYoke", at, NO_REPLACE));
		else if (!old && yoke) yoke.Destroy();
		if (yoke) { if (yoke.pos != at) yoke.SetOrigin(at, true); yoke.angle = aimYaw; }
		if (!head) return;
		if (head.pos != at) head.SetOrigin(at, true);
		head.angle = aimYaw; head.pitch = aimPitch;
		bool hot = level.maptime < flashTill;
		if (kind == 0) { head.sprite = sprGun; head.frame = 0; }
		else if (kind == 1) { head.sprite = sprPod; head.frame = (foe ? 1 : 0) + (volley == 0 && level.maptime < fireAt - 12 || shots <= 0 ? 2 : 0); }
		else { if (kind == 2) head.sprite = sprFlame; else head.sprite = sprShock; head.frame = hot ? 2 : foe ? 1 : 0; }
		for (int k = 0; k < sections.Size(); k++)
		{
			let p = sections[k];
			if (!p) continue;
			p.bInvisible = old && p.Hides();
			Vector3 w = at;
			if (!p.AtPivot()) w += RSQGA_Turret.Turned(tur.Joint(p.Joint()), aimYaw, aimPitch);
			if (p.pos != w) p.SetOrigin(w, true);
			p.angle = aimYaw; p.pitch = aimPitch;
			p.Work();
		}
		Figures(at, !old && age >= READY && !spent);
	}
	// THE COUNTER on its side: the rounds left, in the series' own figures
	void Figures(Vector3 at, bool on)
	{
		int n = shots > 99 ? 3 : shots > 9 ? 2 : 1, v = shots;
		double h = tur.ShowHigh();
		double ofMag = double(shots) / max(Mag(kind), 1);
		SpriteID pic = sprRed;
		if (ofMag > 0.5) pic = sprGreen; else if (ofMag > 0.25) pic = sprYellow; else if (ofMag > 0.1) pic = sprOrange;
		for (int i = 2; i >= 0; i--)
		{
			if (!on || i >= n) { if (figs[i]) figs[i].Destroy(); continue; }
			if (!figs[i]) { figs[i] = RSQGA_Figure(Spawn("RSQGA_Figure", at, NO_REPLACE)); if (!figs[i]) continue; figs[i].A_SetScale(h); }
			let g = figs[i];
			Vector3 w = at + RSQGA_Turret.Turned(tur.Show() + ((i - (n - 1) * 0.5) * h * 1.02, 0, 0), aimYaw, aimPitch);
			if (g.pos != w) g.SetOrigin(w, true);
			g.angle = aimYaw; g.pitch = aimPitch; g.sprite = pic; g.frame = v % 10;
			v /= 10;
		}
	}
	void Strip()
	{
		for (int i = 0; i < sections.Size(); i++) if (sections[i]) sections[i].Destroy();
		sections.Clear();
		for (int i = 0; i < 3; i++) if (figs[i]) figs[i].Destroy();
	}

	override void Work()
	{
		if (health <= 0) return;
		if (age == OPEN0 + 8) A_StartSound("rsqga/arm", CHAN_BODY);
		if (age == READY - 4) A_StartSound("rsqga/ready", CHAN_BODY);
		if (tracer) { Struck(tracer); tracer = null; }		// what its round hit, told back by RSQ Ballistics (RSQGA_Handler.TrueBullet)
		if (kills != killsShown) Count();
		if (age >= READY)
		{
			if (shots > 0) Think();
			else
			{
				// empty: its head drops, it clicks, and it burns away
				foe = null; if (whir) { whir = false; A_StopSound(CHAN_6); A_StartSound("rsqga/spindown", CHAN_6); } spin = max(0, spin - 0.02); turned += spin * 1.5; aimPitch = min(aimPitch + 1.5, 35);
				if (dryAge++ == 0) A_StartSound("rsqga/die", CHAN_VOICE, 0, 0.6, ATTN_NORM, 0.8);
				if (dryAge < 40 && dryAge % 10 == 5) A_StartSound("rsqga/no", CHAN_WEAPON, 0, 0.4);
				if (dryAge > 70) { Parts(); BurnAway(); return; }
			}
			int full = Mag(kind);
			DressHead(shots <= 0 ? "R0" : driven ? "H0" : shots * 4 > full ? "" : shots * 8 > full ? "L1" : shots * 20 > full ? "L2" : "L3");
			if (driven && shots > 0 && (level.maptime & 3) == 0) RSQGA_Looks.Embers(head ? Actor(head) : Actor(self), 1, 8, 10, false);
		}
		Parts();
		if (health * 3 < Whole() && (level.maptime & 7) == 0)
			RSQGA_Smoke.Puff(pos + (frandom[RSQGA_Fx](-5, 5), frandom[RSQGA_Fx](-5, 5), PivotUp() + 8), (0, 0, 0.8), 0.1);
	}

	void Think()
	{
		if (((level.maptime + id) & 7) == 0)
		{
			if (foe && (!Hostile(foe) || !Sees(foe, Reach() * 1.1))) foe = null;
			if (!foe)
			{
				foe = Nearest(Reach());
				if (foe) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 1.0, ATTN_NORM, 1.4);
			}
		}
		if (!foe || foe.health <= 0)
		{
			foe = null; volley = 0;
			spin = max(0, spin - 0.03); turned += spin * 1.5;
			if (whir) { whir = false; A_StopSound(CHAN_6); A_StartSound("rsqga/spindown", CHAN_6, 0, 0.6); }
			// nobody: it sweeps slowly over the front
			aimYaw += clamp(DeltaAngle(aimYaw, angle + 40 * sin(level.maptime * 1.5)), -1.5, 1.5);
			aimPitch *= 0.94;
			if ((age & 127) == 0) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 0.5);
			return;
		}
		Vector3 d = level.Vec3Diff(pos + (0, 0, PivotUp()), foe.pos + (0, 0, foe.height * 0.55));
		double wantY = VectorAngle(d.x, d.y), wantP = clamp(-atan2(d.z, d.xy.Length()), -55.0, 45.0);
		if (kind == 2) wantY += 16 * sin(level.maptime * 14);			// the flame sweeps
		double dy = DeltaAngle(aimYaw, wantY), dp = wantP - aimPitch;
		double quick = kind == 0 && Card() ? tur.Turn() : 11.0;
		aimYaw += clamp(dy * 0.35, -quick, quick); aimPitch += clamp(dp * 0.35, -max(quick * 0.6, 3.0), max(quick * 0.6, 3.0));
		bool on = abs(dy) < (kind == 0 ? 5 : 20) && abs(dp) < (kind == 0 ? 6 : 20);
		if (kind == 0 && tur && tur.SpinUp() > 0)
		{
			if (spin <= 0) A_StartSound("rsqga/spinup", CHAN_BODY, 0, 0.7);
			spin = min(1, spin + tur.SpinUp() * (driven ? 2 : 1)); turned += spin * 1.5;		// 1.5 frames of four a tic: never standing still to the eye
			if (spin >= 1 && !whir) { whir = true; A_StartSound("rsqga/spin", CHAN_6, CHANF_LOOPING, 0.35, ATTN_NORM, tur.BangPitch()); }
			on = on && spin >= 1;
		}
		if (!on || level.maptime < fireAt) return;
		if (kind == 0) Shoot();
		else if (kind == 1) Missile();
		else if (kind == 2) { fireAt = Wait(2); Flame(); }
		else { fireAt = Wait(40); Shock(); }
	}

	Vector3 Dir(double yaw, double pit) { return (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit)); }
	// what the line from the head meets; our own shields let it through
	bool Line(double yaw, double pit, double far, out FLineTraceData tr)
	{
		RSQGA_Handler.Open(false);
		bool hit = RSQGA_Geo.Trace(self, pos + (0, 0, PivotUp()), yaw, pit, far, 0, tr);
		RSQGA_Handler.Open(true);
		return hit;
	}
	Actor Whose() { return target ? target : Actor(self); }
	// something of this sentry's has just struck v: a kill is counted, or it may turn on the sentry
	void Struck(Actor v) { if (!v) return; if (v.health <= 0) { if (v.bIsMonster) kills++; } else Aggro(v); }
	// THE NUMBER OVER IT: its kills, held there by RSQ VisualRewards (its "word.hold", asked by name; without that mod nothing is shown)
	void Count()
	{
		let it = RSQGA_Lookup.Find("RSQVR_Service");
		Service sv = null;
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') { sv = s; break; }
		if (sv)
		{
			if (killsShown > 0) sv.GetInt("word.clear", String.Format("%d", killsShown), 0, 0, self);
			if (kills > 0) sv.GetInt("word.hold", String.Format("%d", kills), 0xFFD040, 0.6, self);
		}
		killsShown = kills;
	}
	// it was hit from here: two in three turn on the sentry instead of on you (owner 2026-12-23: "2 in 3 go for the sentry"; it was one in three)
	void Aggro(Actor v) { if (v && v.bIsMonster && v.health > 0 && !v.bNOTARGETSWITCH && random[RSQGA_Shot](0, 2) != 0) v.target = self; }

	// THE GUN HEAD'S SHOT. TRUE BULLETS HAVE ONE HOME, RSQ BALLISTICS (owner 2026-12-23: "we have one home for TrueBullet and it lives in ballistics,
	// it covers every shot fired by the player or their turret or companion or gadet or whaterver."): the shot is ASKED of it (RSQGA_Handler.TrueBullet),
	// and with its True Bullets on it flies as a round whose hit, hole and dust are that mod's doing and whose kill is the owner's. Told no (RSQ
	// Ballistics not loaded, or its True Bullets Off), the hit is made here at once, as it was. The line is looked along first either way: a friend or a
	// thing of ours in it, and it does not fire.
	void Shoot()
	{
		if (!Card()) return;
		double yaw = aimYaw + frandom[RSQGA_Shot](-1, 1) * tur.Loose(), pit = aimPitch + frandom[RSQGA_Shot](-0.6, 0.6) * tur.Loose();
		Vector3 dr = Dir(yaw, pit), at = pos + (0, 0, PivotUp());
		FLineTraceData tr;
		double most = tur.Far() * 1.4;
		bool hit = Line(yaw, pit, most, tr);
		Actor v = null;
		if (hit && tr.HitType == TRACE_HitActor) v = tr.HitActor;
		if (v && (Friend(v) || v is "RSQGA_Out")) { fireAt = level.maptime + 4; return; }		// (a round not fired is not spent)
		fireAt = Wait(tur.Every());
		flashTill = level.maptime + (tur.Every() > 8 ? 3 : 2);
		A_StartSound(tur.Bang(), CHAN_WEAPON, CHANF_OVERLAP, tur.Blast() > 0 ? 1.0 : 0.8, ATTN_NORM, tur.BangPitch());
		RSQGA_Casing.Toss(at, aimYaw);
		double far = hit ? tr.Distance : most, muz = tur.Muzzle(), k = 1;
		for (int i = 0; i < sections.Size(); i++) if (sections[i]) k *= sections[i].Hurt();
		int dmg = max(1, int(tur.Hurt() * k));
		// a shell: what it hits, and what stands about it
		if (tur.Blast() > 0)
		{
			if (tur.No() == 0) aimPitch -= 3;		// it kicks
			RSQGA_Tracer.Fly(at + dr * muz, dr, far - muz, yaw, pit);
			for (int i = 0; i < 3; i++) RSQGA_Smoke.Puff(at + dr * (muz - 4 + i * 5), dr * (1.5 + i) + (frandom[RSQGA_Fx](-0.4, 0.4), frandom[RSQGA_Fx](-0.4, 0.4), 0), 0.08 + 0.03 * i);
			if (!hit) return;
			Spawn("RSQGA_Spray", tr.HitLocation - dr * 6, NO_REPLACE);
			if (v) RSQGA_Tracer.Strike(self, Whose(), v, tr.HitLocation, dr, yaw, dmg, false);
			if (tr.HitTexture != skyflatnum || v) RSQGA_Boom.Go(self, tr.HitLocation - dr * 4, Whose(), int(tur.Blast() * k), tur.BlastFar(), 0.6, self);
			return;
		}
		if (RSQGA_Handler.TrueBullet(self, Whose(), at + dr * min(muz, max(0.0, far - 4)), yaw, pit, dmg)) return;
		RSQGA_Tracer.Fly(at + dr * muz, dr, far - muz, yaw, pit);
		if (hit) RSQGA_Tracer.Strike(self, Whose(), v, tr.HitLocation, dr, yaw, dmg, true);
	}

	void Missile()
	{
		if (volley <= 0) volley = 3;
		volley--;
		fireAt = Wait(volley > 0 ? 7 : 122);
		flashTill = level.maptime + 3;
		double yaw = aimYaw + (volley - 1) * 9;
		Vector3 dr = Dir(yaw, aimPitch - 9);
		let m = Spawn("RSQGA_Rocket", pos + (0, 0, PivotUp()) + dr * 22, ALLOW_REPLACE);
		if (!m) return;
		m.target = Whose(); m.master = self; m.tracer = foe; m.angle = yaw; m.pitch = aimPitch - 9; m.vel = dr * m.speed;
		A_StartSound("rsqga/rocket", CHAN_WEAPON, CHANF_OVERLAP, 0.8);
	}

	void Flame()
	{
		flashTill = level.maptime + 4;
		if (level.maptime % 24 < 2) A_StartSound("rsqga/flame", CHAN_WEAPON, CHANF_OVERLAP, 0.7);
		double yaw = aimYaw + frandom[RSQGA_Fx](-5, 5), pit = aimPitch + frandom[RSQGA_Fx](-3, 3);
		FLineTraceData tr;
		double far = Line(yaw, pit, HEADFAR[2], tr) ? tr.Distance : HEADFAR[2];
		RSQGA_Flame.Fly(pos + (0, 0, PivotUp()), Dir(yaw, pit), far);
		if (level.maptime % 6 > (driven ? 0 : 1) && !(driven && level.maptime % 6 == 3)) return;
		// everything in the cone, six times a second, twelve in overdrive. FLAME SETS THINGS OFF BIGGER (owner 2026-12-23): a mine of ours or a barrel in it goes up
		// with half as much again (COOK; the number is Claude's)
		Array<Actor> hit, toCook;
		let it = BlockThingsIterator.Create(self, HEADFAR[2]);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || abs(DeltaAngle(aimYaw, AngleTo(m))) > 17) continue;
			if (m is "RSQGA_MineOut" || (m is "ExplosiveBarrel" && m.health > 0)) { if (Sees(m, HEADFAR[2])) toCook.Push(m); continue; }
			if (!Hostile(m) || !Sees(m, HEADFAR[2])) continue;
			hit.Push(m);
		}
		for (int i = 0; i < toCook.Size(); i++)
		{
			let c = toCook[i];
			if (!c) continue;
			let mine = RSQGA_MineOut(c);
			if (mine) { mine.Cook(self); continue; }
			// a barrel: its own blast, by its own death, and one of ours on top of it
			Vector3 at = c.pos + (0, 0, c.height * 0.5);
			c.DamageMobj(self, Whose(), c.health + 10, 'Fire', DMG_THRUSTLESS, aimYaw);
			RSQGA_Boom.Go(self, at, Whose(), 64, 96, 1.0, self);
		}
		for (int i = 0; i < hit.Size(); i++)
		{
			let m = hit[i];
			if (!m) continue;
			m.DamageMobj(self, Whose(), random[RSQGA_Shot](4, 8), 'Fire', DMG_THRUSTLESS, aimYaw);
			if (m && m.health > 0) RSQGA_Burn.Light(m, Whose(), self);
			Struck(m);
		}
	}

	// SHOCK. It jumps from the first to two more near it and stops them short. And (owner 2026-12-23):
	//   SHOCK RUNS ACROSS WATER   one of them standing in water or slime: every monster standing in liquid within POOL_REACH of it takes the last jump's
	//                             hit too (Wet: the floor's own terrain says it is a liquid)
	//   MITES CARRY THE SHOCK     a swarm's mites near any of the arcs are charged for a while (RSQGA_Handler.Charge; swarm.zs)
	const POOL_REACH = 320.0;			// (Claude's number)
	const POOL_MOST = 12;
	static bool Wet(Actor m)
	{
		if (!m || m.pos.z > m.floorz + 1) return false;
		let td = m.GetFloorTerrain();
		return td && td.IsLiquid;
	}
	// stopped short: its own pain, held most of a second
	static void Stun(Actor m)
	{
		if (!m || m.health <= 0 || m.bBOSS) return;
		State p = m.FindState("Pain");
		if (p) { m.SetState(p); if (m && m.tics >= 0) m.tics = max(m.tics, 24); }
	}
	void Shock()
	{
		flashTill = level.maptime + 6;
		A_StartSound("rsqga/shock", CHAN_WEAPON, CHANF_OVERLAP);
		Vector3 from = pos + (0, 0, PivotUp()) + Dir(aimYaw, aimPitch) * 16;
		Array<Actor> had;
		Actor m = foe;
		Actor inWater = null;
		for (int i = 0; i < 3 && m; i++)
		{
			had.Push(m);
			Vector3 to = m.pos + (0, 0, m.height * 0.6);
			Arc(from, to);
			RSQGA_Handler.Charge(from, to);
			from = to;
			if (!inWater && Wet(m)) inWater = m;
			// the next: the nearest within 190 of this one that it has not had
			Actor nx = null;
			double best = 190;
			if (i < 2)
			{
				let it = BlockThingsIterator.Create(m, 190);
				while (it.Next())
				{
					let q = it.thing;
					if (!Hostile(q)) continue;
					int k = had.Find(q);
					if (k < had.Size()) continue;
					double dd = m.Distance3D(q);
					if (dd >= best || !m.CheckSight(q, SF_IGNOREVISIBILITY)) continue;
					best = dd; nx = q;
				}
			}
			Spawn("RSQGA_Zap", to, NO_REPLACE);
			m.DamageMobj(self, Whose(), 26 - i * 6, 'Electric', DMG_THRUSTLESS, aimYaw);
			Stun(m);
			Struck(m);
			m = nx;
		}
		if (!inWater) return;
		// the pool: asked first, hurt after
		Array<Actor> pool;
		let it = BlockThingsIterator.Create(inWater, POOL_REACH);
		while (it.Next() && pool.Size() < POOL_MOST)
		{
			let q = it.thing;
			if (!Hostile(q) || !Wet(q) || inWater.Distance2D(q) > POOL_REACH) continue;
			int k = had.Find(q);
			if (k < had.Size()) continue;
			pool.Push(q);
		}
		Vector3 wp = inWater.pos + (0, 0, 6);
		for (int i = 0; i < pool.Size(); i++)
		{
			let q = pool[i];
			if (!q) continue;
			Arc(wp, q.pos + (0, 0, 6));
			q.DamageMobj(self, Whose(), 14, 'Electric', DMG_THRUSTLESS, aimYaw);
			Stun(q);
			Struck(q);
		}
	}
	// lightning between two points: sparks along a broken line
	void Arc(Vector3 a, Vector3 b)
	{
		Vector3 d = level.Vec3Diff(a, b), o = level.Vec3Diff(pos, a);
		int n = clamp(int(d.Length() / 9), 4, 34);
		Vector3 j = (0, 0, 0);
		for (int i = 0; i <= n; i++)
		{
			double k = 1 - abs(2.0 * i / n - 1);
			j = (j.x * 0.6 + frandom[RSQGA_Fx](-5, 5), j.y * 0.6 + frandom[RSQGA_Fx](-5, 5), j.z * 0.6 + frandom[RSQGA_Fx](-5, 5));
			Vector3 q = o + d * (double(i) / n) + j * min(1, k * 3);
			A_SpawnParticle((i & 1) ? 0xBFE8FF : 0x5AA0FF, SPF_FULLBRIGHT, 7, 5, 0, q.x, q.y, q.z, 0, 0, 0, 0, 0, 0, 1.0, -1, -0.5);
		}
	}

	override bool CanCollideWith(Actor other, bool passive)
	{
		// you walk through it; a friend's missile passes; a PLAYER's missile does not (friendly fire, 2026-12-23: it was "your shots too")
		if (other && (other.player || (other.bMissile && other.target && !other.target.player && Friend(other.target)))) return false;
		return Super.CanCollideWith(other, passive);
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (source == self) return 0;
		if (!RSQGA_Handler.OwnShot(inflictor, source) && Friend(source)) return 0;		// a player's own shot hurts it (hand.zs FRIENDLY FIRE)
		int done = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (done > 0 && health > 0) A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.4, ATTN_NORM, 1.5);
		return done;
	}
	override void Die(Actor source, Actor inflictor, int dmgflags, Name MeansOfDeath)
	{
		Super.Die(source, inflictor, dmgflags, MeansOfDeath);
		DressHead("");
		bSolid = false;				// the wreck is in nobody's way (it blocked monsters for the ten seconds it lay there)
		foe = null;
		A_StartSound("rsqga/die", CHAN_VOICE);
		RSQGA_Boom.Go(self, pos + (0, 0, PivotUp()), target, 0, 0);
		A_StopSound(CHAN_6);
		Strip();
		if (yoke) yoke.Destroy();
		if (head) head.Blow();
	}
	override void OnDestroy()
	{
		Strip();
		if (yoke) yoke.Destroy();
		if (head && !head.blown) head.Destroy();
		Super.OnDestroy();
	}

	States
	{
	Spawn:		// A it stands on its folded legs ... Q they are out (Parts turns it)
		QGB1 A -1;
		Stop;
	Frames:
		QGB1 ABCDEFGHIJKLMNOPQ 0; QGB2 ABCDEFGHIJKLMNOPQ 0; QGB3 ABCDEFGHIJKLMNOPQ 0;
		Stop;
	Death:
		"####" "#" 70;
		"####" "#" -1 { BurnAway(); }
		Stop;
	}
}

class RSQGA_SentryYoke : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +INTERPOLATEANGLES }
	States { Spawn: QGAY A -1; Stop; }
}

// QGT1 to QGT3 a turret's own head. QGAK the missile pod: A, B the same, C, D empty.
// QGAL the flame, QGAN the shock: A, B, and C at work
class RSQGA_SentryHead : Actor
{
	bool blown;
	int blownAge;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +INTERPOLATEANGLES }
	States { Spawn: QGT1 A -1; Stop; Frames: QGT1 A 0; QGT2 A 0; QGT3 A 0; QGAK ABCD 0; QGAL ABC 0; QGAN ABC 0; Stop; }

	// blown off its stand: over and over to the floor, and gone after ten seconds
	void Blow()
	{
		blown = true; frame = 0;
		vel = (frandom[RSQGA_Fx](-3, 3), frandom[RSQGA_Fx](-3, 3), 9);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || !blown || IsFrozen()) return;
		blownAge++;
		if (pos.z > floorz + 6 || vel.z > 0) { vel.z -= 0.8; roll += 21; pitch += 13; }
		else if (vel.z < -3) { vel = (vel.x * 0.5, vel.y * 0.5, -vel.z * 0.35); A_StartSound("rsqga/clank", CHAN_BODY, 0, 0.7); }
		else if (vel.Length() > 0) { vel = (0, 0, 0); SetOrigin((pos.x, pos.y, floorz + 6), true); }
		if (blownAge > 350) A_FadeOut(0.05);
	}
}

// THE STREAK OF LIGHT down the line of a hit made at once (the shot when RSQ Ballistics' True Bullets does not take it), and what that hit does.
class RSQGA_Tracer : Actor
{
	Default { RenderStyle "Add"; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH }
	States { Spawn: QGAT A 9; Stop; }
	static void Fly(Vector3 at, Vector3 dr, double far, double yaw, double pit)
	{
		if (far < 90) return;
		let t = Actor.Spawn("RSQGA_Tracer", at, NO_REPLACE);
		if (!t) return;
		int n = clamp(int(far / 190), 1, 8);
		t.angle = yaw; t.pitch = pit; t.vel = dr * (far / n); t.tics = n;
	}
	// where it ends: blood or a puff, the hit with the owner as its source, and the turn of what was hit
	static void Strike(Actor by, Actor owner, Actor v, Vector3 at, Vector3 dr, double yaw, int dmg, bool puff)
	{
		if (v && !v.bNOBLOOD && !v.bINVULNERABLE && !v.bDORMANT) v.SpawnBlood(at, yaw + 180, dmg);
		else if (puff) { let p = Actor.Spawn("BulletPuff", at - dr * 3, ALLOW_REPLACE); if (p) p.target = owner; }
		if (!v) return;
		v.DamageMobj(by, owner, dmg, 'Bullet', 0, yaw);
		let s = RSQGA_SentryOut(by);
		if (s) { s.Struck(v); return; }
	}
}

// the card a shot is asked of RSQ Ballistics with (RSQGA_Handler.TrueBullet): it stands where the shot starts, turned the way it goes
class RSQGA_ShotCard : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +DONTSPLASH }
	States { Spawn: TNT1 A 1; Stop; }
}

// A SHELL (owner 2026-12-23: "they stay, but set a max so they keep spawning out the first one spawned in as more come and make sure they rerst or
// sleep or whatever so they don't add up"). It tumbles out, lands, and LIES THERE: at rest it is moved to a thinker list the engine never runs
// (below 32: src/playsim/dthinker.cpp:147), so a lying shell costs nothing a tic and is still drawn. No more than MOST lie in a map, all the sentries'
// together: one more, and the oldest goes (RSQGA_Handler.shells). It was a model that ran its own script for 38 tics and vanished.
class RSQGA_Casing : Actor
{
	const MOST = 24;			// (the number is Claude's: his to change)
	const STAT_REST = 21;		// the series' lists that never run: 22 RSQ Grapple's links, 23 to 30 others; 21 is this one
	bool rests;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH }
	States { Spawn: QGAC A -1; Stop; }
	static void Toss(Vector3 at, double yaw)
	{
		let c = RSQGA_Casing(Actor.Spawn("RSQGA_Casing", at + (sin(yaw) * 7, cos(yaw) * -7, 2), NO_REPLACE));
		if (!c) return;
		c.angle = yaw; double s = frandom[RSQGA_Fx](2.0, 3.2);
		c.vel = (sin(yaw) * s, -cos(yaw) * s, frandom[RSQGA_Fx](2.0, 3.5));
		let h = RSQGA_Handler.Get();
		if (!h) return;
		h.shells.Push(c);
		while (h.shells.Size() > MOST)
		{
			let old = h.shells[0];
			h.shells.Delete(0);
			if (old) old.Destroy();
		}
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || rests || IsFrozen()) return;
		if (pos.z + vel.z > floorz + 0.5) { vel.z -= 0.8; pitch += 31; roll += 17; return; }
		// down: flat on the floor, still (no gliding to it: nothing would ever end the glide once it sleeps), and asleep
		vel = (0, 0, 0); pitch = 0; roll = 0;
		SetOrigin((pos.x, pos.y, floorz + 0.5), false);
		rests = true;
		ChangeStatNum(STAT_REST);
	}
}

// THE MISSILE: it turns onto its monster by 9 degrees a tic, the series' own homing (RSQGA_Throw.Turn). Friends and the emitter's wall let it by.
class RSQGA_Rocket : Actor
{
	Default { Projectile; Radius 5; Height 6; Speed 17; Damage 0; +BRIGHT +NOEXTREMEDEATH; Obituary "%o was found by %k's missile pod."; }
	States
	{
	Spawn:
		QGAR A 1;
		Loop;
	Death:
		TNT1 A 0 { RSQGA_Boom.Go(self, pos, target, 62, 120, 0.8, RSQGA_SentryOut(master)); }
		TNT1 A 1;
		Stop;
	}
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (other && (other.player || other.bFRIENDLY || other is "RSQGA_Out")) return false;
		return Super.CanCollideWith(other, passive);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen() || !bMissile) return;
		if (GetAge() > 175) { bMissile = false; vel = (0, 0, 0); SetStateLabel("Death"); return; }
		if (GetAge() > 4 && tracer && tracer.health > 0)
		{
			Vector3 d = level.Vec3Diff(pos, tracer.pos + (0, 0, tracer.height * 0.5));
			double l = d.Length(), s = vel.Length();
			if (l > 1 && s > 0.1) { vel = RSQGA_Throw.Turn(vel / s, d / l, l, 24) * speed; angle = VectorAngle(vel.x, vel.y); pitch = -atan2(vel.z, vel.xy.Length()); }
		}
		A_SpawnParticle(0xFFB040, SPF_FULLBRIGHT, 7, 5, 0, 0, 0, 3);
		A_SpawnParticle(0x606060, 0, 20, 5, 0, 0, 0, 3, 0, 0, 0.4, 0, 0, 0, 0.5, -1, 0.2);
	}
}

// one puff of the flame, out to where the wall is
class RSQGA_Flame : Actor
{
	Default { RenderStyle "Add"; Alpha 0.8; Scale 0.45; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGVJ IJKLMNOPQRSTUVWX 1 { A_SetScale(scale.x + 0.05); } Stop; }		// (RS CombatFX's RSI5: a fuel jet opening into flame)
	static void Fly(Vector3 at, Vector3 dr, double far)
	{
		let f = Actor.Spawn("RSQGA_Flame", at + dr * min(24, far), NO_REPLACE);
		if (f) f.vel = dr * max(0, min(14, (far - 24) / 15));
	}
}

// STILL BURNING: one fire a monster, riding on it for three seconds; the kill is the sentry's owner's
class RSQGA_Burn : Actor
{
	int left;
	RSQGA_SentryOut lit;		// the sentry whose flame it is: a monster that burns to death is its kill
	Default { RenderStyle "Add"; Alpha 0.85; Scale 0.8; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGVF ABCDEFGHIJKLMNOP 2; Loop; }		// (RSQ FX Lab Hits' PSX fire)
	static void Light(Actor who, Actor by, RSQGA_SentryOut from = null)
	{
		let h = RSQGA_Handler.Get();
		if (!h || !who) return;
		for (int i = h.burns.Size() - 1; i >= 0; i--)
		{
			let b = h.burns[i];
			if (!b || b.bDestroyed) { h.burns.Delete(i); continue; }
			if (b.master == who) { b.left = 105; if (from) b.lit = from; return; }
		}
		let b = RSQGA_Burn(Actor.Spawn("RSQGA_Burn", who.pos, NO_REPLACE));
		if (!b) return;
		b.master = who; b.target = by; b.lit = from; b.left = 105; h.burns.Push(b);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		if (!master || master.health <= 0 || --left <= 0) { Destroy(); return; }
		SetOrigin(master.pos + (0, 0, master.height * 0.15), true);
		if (left % 15 == 0)
		{
			master.DamageMobj(self, target, 4, 'Fire', DMG_THRUSTLESS | DMG_NO_PAIN);
			if (lit && master && master.health <= 0 && master.bIsMonster) lit.kills++;
		}
	}
}
