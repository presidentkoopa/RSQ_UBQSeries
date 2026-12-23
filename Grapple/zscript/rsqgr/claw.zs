// THE CLAW AND ITS CHAIN. The claw is drawn; RSQGR_Core decides everything in WorldTick -- including the claw's FLIGHT
// (owner 2026-11-13 01:xx: "the claw flies, like the OG mod"): while it flies the core moves it jpalomo's 40 units a tic
// along the line it was fired on and decides the bite where it arrives (RSQGR_Core.StepFlight). The claw's own Tick only
// lays the chain from the off hand to it -- and that is why it is an actor: thinkers run in statnum order (players before
// STAT_DEFAULT) after WorldTick, so by the time this Tick runs the player has moved this tic and the chain's hand end is
// where the hand is now, not a tic behind.
//
// The claw is jpalomo's (jp_original/): RSGH (open: in flight and coming back) / RSGK (shut: bitten). Its class name
// starts "rsq", so RSQ SlowMo runs it in real time.
//
// THE CHAIN (owner 2026-11-13 01:32: "chain_look2 it is. i approve"): jpalomo's own tenda0 link (RSGL), no new art --
//   * a third the size and three times as many: 1.67 units apart (his 5 / 3) from 15 units off the hand, at most 480;
//     (2026-12-12 code read: kept as approved; the lag fix is that claws no longer stack, see Fire)
//   * tinted dark gunmetal (TRNSLATE RSQGR_Gunmetal);
//   * while the claw flies, alive: a small damped sideways ripple along it.
//   (The bright running link of g4run2 is gone, owner 2026-11-13 02:0x: "There seems to be a white orb on the hook? but it
//   does already have a unique sprite at the end of it to show where it bites." It was his link at 3x the fine size in a
//   white glint, fullbright, and it crept: the claw's own sprite is what marks the bite.)
class RSQGR_Claw : Actor
{
	enum EPhase
	{
		PH_OUT,       // bitten: the chain is taut from the hand to here
		PH_BACK,      // coming back to the hand
		PH_FLY        // flying out on its chain (the core moves it)
	}

	PlayerPawn owner;
	int phase;
	int age;
	Actor victim;          // what it bit, followed while bitten (null: geometry or nothing)
	Vector3 victimOfs;
	int holdTics;          // PH_OUT: come back by itself after this many tics (0: the core says when)
	Array<RSQGR_Link> links;                // (a save from before 2026-12-23 holds its links here: LayChain removes them)
	// LINKS AS THE ENGINE'S LIGHT PICTURES (owner's pick 2026-12-23, written without a run; work order item 17,
	// codereads/Grapple.md step 2: "links as VisualThinkers ... same picture, size and colour; look once in the headset").
	// A link was an actor: made through every mod's spawn listeners, kept in a sector's lists, moved with SetOrigin. It is
	// a VisualThinker now: a picture in the world with no body, no states and no spawn event, on a list the engine does
	// not tick (STAT_LINK), placed by this claw each tic with its last place kept for the frames in between. The same
	// picture (RSGLA0), scale (LINK_SCALE), gunmetal translation, style and sector light as the actor had.
	Array<RSQGR_LinkVT> vlinks;
	transient TextureID texLink;
	transient bool texLinkGot;
	// the flight (RSQGR_Core.StepFlight)
	int pn;
	Vector3 flyDir;
	double flown, flyMax;
	int flyTics;
	int clawId;
	bool hangOn;           // fired in the air in a kick-chain: you hang until it bites (RSQGR_Core.Fire)
	// the chain's look
	int liveAge;           // tics of flight, for the ripple
	TranslationID tLink;

	const CHAIN_START = 15.0;   // jp_grapple, measured: the nearest link to the hand
	const CHAIN_STEP = 5.0 / 3.0; // a third of jp's spacing (5 units): three times as many links
	const CHAIN_CAP = 480;      // links at most (three times jp_grapple's 152, rounded up); past it they spread
	const BACK_SPEED = 64.0;    // coming back, units a tic
	const LINK_SCALE = 0.125 / 3.0; // tenda0's 40 px drawn at a third of jp's 5 units
	// alive while it flies
	const RIPPLE_AMP = 2.5;     // units sideways at most
	const RIPPLE_WAVE = 48.0;   // units along the chain per wave
	const RIPPLE_SPIN = 50.0;   // degrees a tic the wave runs out
	const RIPPLE_DAMP = 8.0;    // tics: the ripple dies away over the flight

	Default
	{
		Radius 4;
		Height 4;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOTELEPORT
		+FORCEXYBILLBOARD
		RenderStyle "Normal";
	}

	States
	{
	Spawn:
		RSGK A -1;
		Stop;
	Open:
		RSGH A -1;
		Stop;
	}

	static RSQGR_Claw Make(PlayerPawn owner, Vector3 at, Actor victim)
	{
		let c = RSQGR_Claw(Actor.Spawn("RSQGR_Claw", at, NO_REPLACE));
		if (!c) return null;
		c.owner = owner;
		c.victim = victim;
		if (victim) c.victimOfs = at - victim.Pos;
		c.phase = PH_OUT;
		c.SetLook();
		return c;
	}

	// FIRED: it flies open from the hand along dir, out to range (jp's HookShot: OCLW, "hookshot/loop" as it goes)
	static RSQGR_Claw Launch(PlayerPawn owner, int pn, Vector3 from, Vector3 dir, double range, int newId)
	{
		let c = RSQGR_Claw(Actor.Spawn("RSQGR_Claw", from, NO_REPLACE));
		if (!c) return null;
		c.owner = owner;
		c.pn = pn;
		c.flyDir = dir;
		c.flyMax = range;
		c.clawId = newId;
		c.phase = PH_FLY;
		c.SetLook();
		c.SetStateLabel("Open");
		c.A_StartSound("rsqgr/loop", CHAN_BODY, CHANF_LOOPING);
		return c;
	}

	// it bit here (a monster, or the world when bit is null): shut, and held until the core lets it go
	void Bite(Vector3 at, Actor bit)
	{
		phase = PH_OUT;
		SetOrigin(at, true);
		victim = bit;
		if (bit) victimOfs = at - bit.Pos;
		A_StopSound(CHAN_BODY);
		SetStateLabel("Spawn");
	}

	void SetLook()
	{
		tLink = Translate.GetID('RSQGR_Gunmetal');
	}

	bool Flying() { return phase == PH_FLY; }
	bool Held() { return phase == PH_OUT; }

	// let go: it flies back to the hand and is gone
	void Back()
	{
		if (phase == PH_BACK) return;
		phase = PH_BACK;
		victim = null;
		A_StopSound(CHAN_BODY);
		SetStateLabel("Open");
	}

	override void Tick()
	{
		if (!owner || owner.health <= 0) { Destroy(); return; }
		age++;
		Vector3 hand = RSQGR_Util.HandPos(owner);
		if (phase == PH_FLY) liveAge++;
		if (phase == PH_OUT)
		{
			if (victim && !victim.bDestroyed) SetOrigin(victim.Pos + victimOfs, true);
			if (holdTics > 0 && age >= holdTics) Back();
		}
		if (phase == PH_BACK)
		{
			Vector3 d = hand - Pos;
			double l = d.Length();
			if (l <= BACK_SPEED || l < CHAIN_START) { Destroy(); return; }
			SetOrigin(Pos + d / l * BACK_SPEED, true);
		}
		LayChain(hand);
	}

	void LayChain(Vector3 hand)
	{
		Vector3 d = Pos - hand;
		double total = d.Length();
		double avail = total - CHAIN_START;
		double step = CHAIN_STEP;
		int want = avail > 0 ? int(avail / step) + 1 : 0;
		if (want > CHAIN_CAP) { step = avail / (CHAIN_CAP - 1); want = CHAIN_CAP; }
		while (links.Size() > 0) { let ol = links[links.Size() - 1]; if (ol) ol.Destroy(); links.Pop(); }     // an old save's actor links
		while (vlinks.Size() > want) { let l = vlinks[vlinks.Size() - 1]; if (l) l.Destroy(); vlinks.Pop(); }
		if (!texLinkGot) { texLinkGot = true; texLink = TexMan.CheckForTexture("RSGLA0", TexMan.Type_Sprite); }
		if (total < 0.001) return;
		Vector3 u = d / total;
		// while it flies: the damped ripple
		bool live = phase == PH_FLY;
		double amp = live ? RIPPLE_AMP * exp(-liveAge / RIPPLE_DAMP) : 0;
		Vector3 side = (-u.y, u.x, 0);
		if (side.Length() < 0.001) side = (1, 0, 0); else side = side.Unit();
		for (int k = 0; k < want; k++)
		{
			double s = k * step;
			Vector3 q = hand + u * (CHAIN_START + s);
			if (amp > 0.01 && avail > 0) q += side * (amp * sin(180.0 * s / avail) * sin(s * 360.0 / RIPPLE_WAVE - liveAge * RIPPLE_SPIN));
			if (k >= vlinks.Size()) vlinks.Push(null);
			let l = vlinks[k];
			if (!l)
			{
				l = RSQGR_LinkVT(VisualThinker.Spawn("RSQGR_LinkVT", texLink, q, (0, 0, 0), 1.0, 0, 0, (LINK_SCALE, LINK_SCALE), (0, 0), STYLE_Normal));
				vlinks[k] = l;
				if (!l) continue;
				l.ChangeStatNum(RSQGR_LinkVT.STAT_LINK);
				l.Translation = tLink;
				l.Put(q, q);
			}
			else l.Put(q, l.Pos);
		}
		if (live && RSQGR_Util.Debug())
		{
			// every link as drawn: the one scale, the gunmetal, none fullbright (no running link, no orb)
			int big = 0, bright = 0, other = 0;
			for (int k = 0; k < vlinks.Size(); k++)
			{
				let l = vlinks[k];
				if (!l) continue;
				if (l.Scale.x > LINK_SCALE + 0.0001) big++;
				if (l.Translation != tLink) other++;
			}
			Console.Printf("T_G2 t%d p%d claw #%d chain: %d links %.2f apart, ripple %.2f, all at scale %.3f: larger %d, fullbright %d, not gunmetal %d",
				level.maptime, pn, clawId, want, step, amp, LINK_SCALE, big, bright, other);
		}
	}

	override void OnDestroy()
	{
		for (int k = 0; k < links.Size(); k++) if (links[k]) links[k].Destroy();
		links.Clear();
		for (int k = 0; k < vlinks.Size(); k++) if (vlinks[k]) vlinks[k].Destroy();
		vlinks.Clear();
		Super.OnDestroy();
	}
}

// One link as the engine's light picture (RSQGR_Claw.vlinks has the why): jpalomo's tenda0 (40 px), drawn at a third of his
// 5 units and tinted gunmetal by its claw, which places it every tic. On a list the engine does not tick.
class RSQGR_LinkVT : VisualThinker
{
	const STAT_LINK = 22;      // below STAT_FIRST_THINKING (32): never ticked (the series uses 23 to 30 elsewhere)
	void Put(Vector3 newPos, Vector3 lastPos)
	{
		Prev = lastPos;
		Pos = newPos;
		UpdateSector();
	}
}

// One link as an actor: until 2026-12-23 the chain was made of these. The class stays for a save that holds some (the claw
// removes them at its next tic).
class RSQGR_Link : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOTELEPORT
		+FORCEXYBILLBOARD
		RenderStyle "Normal";
		Scale 0.125;
	}
	States
	{
	Spawn:
		RSGL A -1;
		Stop;
	}
	override void Tick() {}
}

// The hook's eyes: walls by their blocking flags, things by whether a claw could bite them.
class RSQGR_Tracer : LineTracer
{
	Actor shooter;
	const WALLMASK = Line.ML_BLOCKEVERYTHING | Line.ML_BLOCKPROJECTILE | Line.ML_BLOCKHITSCAN;

	override ETraceStatus TraceCallback()
	{
		if (Results.HitType == TRACE_HitActor)
			return RSQGR_Util.Biteable(Results.HitActor, shooter) ? TRACE_Stop : TRACE_Skip;
		return TRACE_Stop;
	}
}

// THE SPOT the air spike lands on: RSQ Grenade's Neon Crescent goes off where it stands ("g2.neon"). Nothing else.
class RSQGR_Spot : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A 70;
		Stop;
	}
}

// THE AIR SPIKE's fire: the IWAD's own flame (Doom II's FIRE, the Arch-vile's; read from the IWAD, not shipped).
class RSQGR_Fire : Actor
{
	Default
	{
		Radius 2;
		Height 2;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.9;
	}
	States
	{
	Spawn:
		FIRE ABCDEFGH 3 Bright;
		Stop;
	}
}

// Particles where no art is shipped: the kick's puff without RSQ Melee, the time markers without RSQ VisualRewards, the
// air spike's shockwave ring. Drawn from an invisible helper that lives one tic.
class RSQGR_Fx : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}

	static RSQGR_Fx At(Vector3 p) { return RSQGR_Fx(Actor.Spawn("RSQGR_Fx", p, NO_REPLACE)); }

	// SLOW MOTION (owner 2026-11-16 06:15, as RSQ Grenade's RSQGN_Clock): engine particles are not actors, so RSQ SlowMo
	// cannot slow them once made; the puff and the ring ask SlowMo for the world's speed by name (RSQSM_Service "scale")
	// as they are made, and are made slowed: velocity and shrink x w, lifetime / w. Without SlowMo, or at full speed, W
	// is exactly 1. (The marker over a monster is redrawn every tic: it stays as it is.)
	static double W()
	{
		let s = RSQGR_Util.Svc("RSQSM_Service");
		int r = s ? s.GetInt("scale", "", 0, 0, null) : 1000;
		return (r > 0 && r < 1000) ? clamp(r / 1000.0, 0.05, 1.0) : 1.0;
	}
	static int Life(int ttl, double w) { return w < 1.0 ? max(1, int(ttl / w + 0.5)) : ttl; }

	// a yellow star puff (the kick without RSQ Melee's MLK4)
	static void Puff(Vector3 p)
	{
		let f = At(p);
		if (!f) return;
		double w = W();
		int life = Life(14, w);
		for (int i = 0; i < 24; i++)
		{
			double a = i * 15.0, s = ((i & 1) ? 6.0 : 3.0) * w;
			f.A_SpawnParticle(0xFFC83C, SPF_FULLBRIGHT, life, 5, 0, 0, 0, 0, cos(a) * s, 0, sin(a) * s, 0, 0, 0, 1.0, -1, -0.2 * w);
		}
	}

	// a ring of particles rolling out along the floor
	static void Ring(Vector3 p, double radius, int rgb)
	{
		let f = At(p + (0, 0, 2));
		if (!f) return;
		double w = W();
		int life = Life(14, w);
		double sp = radius / 14.0 * w;
		for (int i = 0; i < 48; i++)
		{
			double a = i * 7.5;
			f.A_SpawnParticle(rgb, SPF_FULLBRIGHT, life, 8, 0, 0, 0, 0, cos(a) * sp, sin(a) * sp, 0.4 * w, 0, 0, 0, 1.0, -1, 0);
		}
	}

	// a small marker over a monster: four motes turning over its head (a time marker without RSQ VisualRewards)
	static void Marker(Actor a, int rgb)
	{
		let f = At(a.Pos + (0, 0, a.Height + 12));
		if (!f) return;
		double t = level.maptime * 12.0;
		for (int i = 0; i < 4; i++)
		{
			double ang = t + i * 90;
			f.A_SpawnParticle(rgb, SPF_FULLBRIGHT, 2, 5, 0, cos(ang) * 8, sin(ang) * 8, 0);
		}
	}
}
