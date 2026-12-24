// RSQ Saber -- THE BLADE: the cut, the block and the parry, turned shots, the clash.
// (work order item 16, 2026-12-23, codereads/QuestSaber.md section 8: zscript.txt was one file of 7,900 lines. It is
// split into five parts by job, MOVED and not rewritten; zscript.txt keeps the shared small things and the handlers.)

extend class UBQS_SaberBase
{
	// THE BLADE'S WIDTH for a block (ubqs_blade_width), widened by Precognition (Gun Bonsai VR)
	double BladeWidth(double cap = 24.0)
	{
		double w = clamp(UF("ubqs_blade_width", 1.5), 0.0, cap);
		if (uPrecog > 0) w = max(w, UBQS_Upg.Num("Precognition.width", uPrecog, w));
		return w;
	}
	// MOMENTUM: the blade moving at half the cut speed or more builds it; six still tics end it
	private void MomentumTick(double eff, double cut)
	{
		UpgRefresh();
		if (uMomentum <= 0) { momTics = 0; return; }
		if (eff >= cut * 0.5) { momTics = min(momTics + 1, 70); momQuiet = 0; }
		else if (++momQuiet >= 6) momTics = 0;
	}
	// what one cut is worth from the upgrades: Momentum +10% a level per half second of motion (up to
	// two seconds), Riposte Edge x1.5 (+0.25 a level after the first) when primed
	double UpgCutMult(bool ripe)
	{
		double m = 1.0;
		if (uMomentum > 0) m *= 1.0 + 0.10 * uMomentum * (momTics / 17.5);
		if (ripe) m *= 1.5 + 0.25 * (uRiposte - 1);
		return m;
	}
	// RIPOSTE EDGE: a block or a deflect primes the blade for a second (+half a second a level)
	void Prime()
	{
		UpgRefresh();
		if (uRiposte <= 0) return;
		if (level.maptime > primedUntil) Rumble(0.5, 3);
		primedUntil = level.maptime + 35 + 17 * (uRiposte - 1);
	}

	void CutAlong(double speed)
	{
		Vector3 hand = BladeBase(), dir = BladeDir();
		double len = BladeLen();
		// THE ARC THE BLADE ACTUALLY TRAVELLED, which is the direction a cut throws a body. Taken here,
		// before the history moves on, so it is the same step `speed` was measured from; the body's own
		// motion is already out of it, so walking into a monster does not shove it.
		Vector3 sw = lastOk ? (((hand + dir * len) - lastTip) - bodyStep) : (0, 0, 0);
		if (sw.Length() < 0.01) sw = dir;
		sw = sw.Unit();
		CutLine(hand, dir, len, speed, sw, false);
		// the second blade cuts too -- under Gun Bonsai VR from Double-Bladed 2, at its share (CutLine `rear`)
		if (back && (!gbOn || uDouble >= 2)) CutLine(Pommel(), -dir, len, speed, sw, true);
	}
	// THE BLADE BETWEEN TWO TICS IS AN ARC, NOT A CHORD (Quest teardown apply/03 §2.2, surveys/01_MELEE §3.5).
	// The blade turns about the wrist, so its tip travels a circle; a straight lerp of base and tip cuts
	// across inside it, by len * (1 - cos(theta/2)) -- 12 units for a 90-unit blade turning 60 degrees in a
	// tic, against a pad of 3 -- and a body sitting mid-arc fell between every sample. So the DIRECTION is
	// turned on the great circle from last tic's to this tic's (the shortest arc), the base slides, and the
	// tic is cut into steps of at most 15 degrees (at most 0.8 units of bulge on a 90-unit blade), 2 to 8.
	const ARC_STEP = 15.0;
	static Vector3 ArcDir(Vector3 a, Vector3 b, double theta, double f)
	{
		if (theta < 0.5 || theta > 179.0)
		{
			Vector3 l = a + (b - a) * f;
			return l.Length() > 0.001 ? l.Unit() : b;
		}
		return (a * sin((1.0 - f) * theta) + b * sin(f * theta)) / sin(theta);
	}
	// Does the blade, swept from (pb, d0, len0) to (base, d1, len) through n steps, touch mo? The nearest
	// step to now is tried first and the first that touches wins, as before. Returns that step's fraction of
	// the tic (0 a tic ago, 1 now), or -1 for no touch; the caller rebuilds the step from it with ArcStep (the
	// VM cannot hand vectors back through `out`: "REGT_ADDROF not implemented for vectors", rig 2026-10-31).
	private double SweptTouch(Actor mo, Vector3 pb, Vector3 d0, double len0, Vector3 base, Vector3 d1, double len,
		double theta, int n, double pad)
	{
		Vector3 target = (mo.pos.xy, mo.pos.z + mo.height * 0.5);
		for (int sk = n; sk >= 0; sk--)
		{
			double f = sk / double(n);
			Vector3 sb = pb + (base - pb) * f;
			Vector3 sblade = ArcDir(d0, d1, theta, f) * (len0 + (len - len0) * f);
			double slen2 = sblade dot sblade;
			if (slen2 < 1.0) continue;
			Vector3 sc = level.Vec3Diff(sb, target);
			double st = clamp((sc dot sblade) / slen2, 0.0, 1.0);
			Vector3 sgap = sc - sblade * st;
			if ((sgap.xy).Length() > mo.radius + pad || abs(sgap.z) > mo.height * 0.5 + pad) continue;
			return f;
		}
		return -1;
	}
	// A STAB (pick 4; apply/03 §2.7: "deeper single-target damage, no shove, no arc"): the hand this tic moved
	// within STAB_CONE degrees of the blade's own line, and the blade turned less than that. It meets the first body along the blade and only that
	// one, for STAB_MULT the damage, and does not throw it. Slashes are untouched.
	const STAB_CONE = 30.0;
	const STAB_MULT = 1.5;
	// may this be cut at all right now (the cut's own filters, and the per-victim cooldown ubqs_cut_rate)
	private bool CutCandidate(Actor mo, int rate)
	{
		if (!mo || mo == owner || !mo.bShootable || mo.health <= 0) return false;
		if (mo.bFriendly && owner.player) return false;
		if (mo.player && !deathmatch) return false;
		int i = cutWho.Find(mo);
		return !(i < cutWho.Size() && level.maptime - cutWhen[i] < rate);
	}
	private void CutLine(Vector3 base, Vector3 dir, double len, double speed, Vector3 sw, bool rear)
	{
		if (len < 1) return;
		Vector3 mid = base + dir * (len * 0.5);
		double reach = len * 0.5 + 48.0;
		// EVERY SETTING IS READ HERE, ABOVE THE ITERATOR. UBQS_Data.F is an uncached CVar.GetCVar by string
		// name and this loop runs over every actor in the blade's box, so a read at a use site inside it is
		// unbounded. ubqs_cut_rate: how soon the SAME enemy can be cut again -- this, not ubqs_damage, is the
		// real cap on the saber's rate of killing, and the reason holding the blade inside a monster does not
		// delete it. ubqs_cut_pad: how near a miss still cuts. ubqs_swing_scale: how much swing speed changes
		// the damage (0 = not at all, which is what anyone seated or in a small room needs -- they live on the
		// 0.5 floor of this curve for good otherwise). Its slider stops at 1 because above 1 the floor drives
		// the product toward zero, and a cut that draws blood and plays a hit for no damage is worse than none.
		int    rate = max(8 /* fixed: was ubqs_cut_rate, never a setting */, 1);
		double pad  = 3.0 /* fixed: was ubqs_cut_pad, never a setting */;
		double dmg0 = UF("ubqs_damage", 30.0);
		if (rear && gbOn) dmg0 *= UBQS_Upg.Num("DoubleBladed.back", uDouble, 0.75);   // DOUBLE-BLADED 2: the backswing's share
		double mult = 1.0 + (clamp(speed / 20.0, 0.5, 2.0) - 1.0) * clamp(1.0 /* fixed: was ubqs_swing_scale, never a setting */, 0.0, 1.0);
		double vhit = 1.0 /* fixed: was ubqs_vol_hit, never a setting */;
		bool   buzzc = 1 /* fixed: was ubqs_haptic_cut, never a setting */ != 0;
		double shove = 1.0 /* fixed: was ubqs_cut_shove, never a setting */;
		double lift  = clamp(0.35 /* fixed: was ubqs_cut_lift, never a setting */, 0.0, 1.0);
		bool   los   = 1 /* fixed: was ubqs_cut_los, never a setting */ != 0;
		bool   cutAny = false;
		bool   ripe = uRiposte > 0 && level.maptime <= primedUntil;
		double um = UpgCutMult(ripe);
		int    hstop = HitStopTics();   // pick 2, off by default; Strike True under Gun Bonsai VR (HitStopTics)
		// THE BLADE WALKED THROUGH THE TIC, not tested where it happens to be now. A 90-unit blade crosses a
		// 20-radius imp in well under a tic on a hard swing, so both samples could sit either side of the body
		// and the swing passed clean through it -- the harder you swung, the more it missed. Deflect() has
		// swept for missiles all along and says why; the cut never did, and cutPath only papered over the slow
		// cases. Where the blade was through this tic, along its ARC (SweptTouch), nearest first contact wins.
		// cutWho/cutWhen already stop this multiplying the damage. The second blade sweeps from the pommel.
		Vector3 pb = base, d0 = dir;
		double len0 = len;
		if (lastOk)
		{
			Vector3 lb = lastTip - lastBase;
			double ll = lb.Length();
			if (ll > 0.5)
			{
				d0 = rear ? -(lb / ll) : lb / ll;
				len0 = ll;
				pb = rear ? lastPom : lastBase;
			}
		}
		double theta = acos(clamp(d0 dot dir, -1.0, 1.0));
		int nArc = clamp(int(ceil(theta / ARC_STEP)), 2, 8);
		// A stab is the HAND driving along the blade with the blade not turning: the tip's chord alone cannot
		// say, since a 120-degree flick moves the tip within 30 degrees of the blade's end direction (rig).
		Vector3 hstep = (base - pb) - bodyStep;
		double hlen = hstep.Length();
		bool stab = lastOk && theta < STAB_CONE && hlen > 0.5 && (hstep dot dir) >= cos(STAB_CONE) * hlen;
		Actor stabWho = null;
		// POINT TAKEN (Gun Bonsai VR): a stab with the head driving forward hits harder
		double ptMult = 1.0;
		if (stab && uPoint > 0 && UBQS_Upg.HeadMps(owner) >= UBQS_Upg.Num("PointTaken.speed", uPoint, 0.8))
			ptMult = UBQS_Upg.Num("PointTaken.mult", uPoint, 2.25);
		let it = BlockThingsIterator.CreateFromPos(mid.x, mid.y, mid.z - reach, reach * 2.0, reach, false);
		if (stab)
		{
			// the first body along the blade: the point reaches it before anything further out
			double nearest = 1e9;
			while (it.Next())
			{
				Actor mo = it.thing;
				if (!CutCandidate(mo, rate)) continue;
				double sf = SweptTouch(mo, pb, d0, len0, base, dir, len, theta, nArc, pad);
				if (sf < 0) continue;
				if (los && !owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
				Vector3 sb = pb + (base - pb) * sf;
				Vector3 sbu = ArcDir(d0, dir, theta, sf);
				double along = max(0.0, level.Vec3Diff(sb, (mo.pos.xy, mo.pos.z + mo.height * 0.5)) dot sbu);
				if (along < nearest) { nearest = along; stabWho = mo; }
			}
			if (!stabWho) return;
			it = BlockThingsIterator.CreateFromPos(mid.x, mid.y, mid.z - reach, reach * 2.0, reach, false);
		}
		Vector3 base0 = base;
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!CutCandidate(mo, rate)) continue;
			if (stab && mo != stabWho) continue;
			int i = cutWho.Find(mo);
			double hf = SweptTouch(mo, pb, d0, len0, base0, dir, len, theta, nArc, pad);
			if (hf < 0) continue;
			// the step that touched: everything below works from it
			base = pb + (base0 - pb) * hf;
			Vector3 blade = ArcDir(d0, dir, theta, hf) * (len0 + (len - len0) * hf);
			double t = clamp((level.Vec3Diff(base, (mo.pos.xy, mo.pos.z + mo.height * 0.5)) dot blade) / max(blade dot blade, 1.0), 0.0, 1.0);
			// NOT THROUGH THE WALL. The iterator box is nearly 100 units across and nothing here ever
			// asked whether the blade could reach what it found, so a swing near a thin wall or a closed
			// door killed what was behind it. Paint() and GazeTarget() have always used this exact test;
			// only the cut never got it. Last of the per-victim tests, so it costs a sight check only for
			// something the blade geometrically touched.
			if (!stab && los && !owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;   // (a stab's one was checked)
			int dmg = int(dmg0 * mult * um * (stab ? STAB_MULT * ptMult : 1.0));
			if (stab) UBQS_Upg.Touch("saber.stab", owner, mo);					// RSQ Score (11-03): the stab is its own tool, named BEFORE the blow (a kill is scored inside it)
			if (ptMult > 1.0) UBQS_Upg.Touch("stab.lunge", owner, mo);			// THE EFFECTS GO INSIDE THE BODY. `at` is the closest point on the blade, and the gate above
			// allows a full radius plus ubqs_cut_pad of slack -- so on every cut that only just qualified,
			// the flash, the spark burst and the smoke appeared in mid-air BESIDE the monster. Clamped
			// laterally into the body and into its height, the way BD22's own cut does it.
			Vector3 at = level.Vec3Offset(base, blade * t);
			Vector3 off = level.Vec3Diff((mo.pos.xy, at.z), at);
			double offl = (off.xy).Length();
			if (offl > mo.radius - 2.0 && offl > 0.001)
				at = level.Vec3Offset(at, (off.xy, 0) * ((offl - (mo.radius - 2.0)) / offl));
			at.z = clamp(at.z, mo.pos.z + 1.0, mo.pos.z + mo.height - 1.0);
			CutFx(at, dir, mo, dmg);
			mo.DamageMobj(self, owner, dmg, 'Saber', DMG_THRUSTLESS);
			// RUN THROUGH (Gun Bonsai VR): a stabbed monster stays on the blade (RunThroughTick)
			if (stab && uRunThrough > 0 && mo && !mo.bDestroyed && mo.health > 0 && !mo.player && !mo.bBoss)
			{
				impaled = mo;
				impaleUntil = level.maptime + int(UBQS_Upg.Num("RunThrough.tics", uRunThrough, 26));
				UBQS_Upg.Touch("impale", owner, mo);
			}
			// HIT-STOP (pick 2, ubqs_hitstop, off by default): what was cut freezes for a beat. freezetics stops
			// its Tick outright, moves and states both (surveys/01_MELEE §3.6: 3 a tap, 4 the default, 6 heavy).
			// Never on a player: their hands run outside the playsim.
			if (hstop > 0 && mo && !mo.bDestroyed && !mo.player && mo.health > 0) mo.freezetics = max(mo.freezetics, hstop);
			// ...AND IT MOVES WHAT IT CUT. The engine's own thrust cannot be used: the inflictor is this
			// Weapon item, which has no position of its own, which is what DMG_THRUSTLESS is for. So the
			// shove is ours, along the arc, scaled by the victim's MASS (an imp is 100, a Cyberdemon 1000)
			// and by the same swing-speed multiplier the damage uses. The lift is what makes it read as a
			// stagger instead of a slide: a Doom monster off the floor cannot change direction.
			// Mass 0x7FFFFFFF is how Champions says immovable (its Bronze champion, the Undying heart):
			// the 0.08 floor below still slid it.
			if (!stab && mo && !mo.bDestroyed && shove > 0.01 && !mo.bDontThrust && !mo.bNoDamageThrust && mo.mass < 0x7FFFFFFF)
			{
				double kk = shove * 5.0 * clamp(100.0 / max(mo.mass, 1.0), 0.08, 2.0) * mult;
				mo.vel += sw * kk;
				mo.vel.z += kk * lift;
			}
			UBQS_Ping.At(owner, at, mo.bNoBlood ? "ubqs/wall" : "ubqs/hit", vhit);
			FlashAt(at, 56, 3);
			cutAny = true;
			if (i < cutWho.Size()) cutWhen[i] = level.maptime;
			else { cutWho.Push(mo); cutWhen.Push(level.maptime); }
		}
		// THE BLADE GOING THROUGH A BODY is the single event a VR player most expects to feel, and it did
		// nothing: all five Buzz() sites were Force or targeting events. ONCE per swing, not once per victim --
		// a sweep through four imps is one pulse a controller could tell apart. On by default
		// (ubqs_haptic_cut 1).
		if (buzzc && cutAny) Rumble(0.9, 4);
		// THE RIPOSTE IS SPENT on the cut that lands, not on a swing at the air
		if (ripe && cutAny) { primedUntil = 0; if (owner) owner.A_StartSound(UBQS_Font.Clash(), CHAN_AUTO, 0, 0.6 * 1.0 /* fixed: was ubqs_vol_clash, never a setting */, ATTN_NORM, 1.3); }
		for (int k = cutWho.Size() - 1; k >= 0; k--)
			if (!cutWho[k] || cutWho[k].health <= 0) { cutWho.Delete(k); cutWhen.Delete(k); }
	}

	// WHAT A LIGHTSABER LEAVES BEHIND (the owner, 10-02: "we don't have anyb kind of 'cut the monster'
	// effects, no sparks, nothin, no smoke, nothin").
	// He was right, and for two reasons that both look like working code. The entry flash was UXHF at
	// scale 0.12 -- on a 96-pixel sprite that is nine pixels, invisible beside the blade's own glow. And
	// UBQS_Data.Sparks sat in the `else` for bNoBlood actors, which no monster is: the CombatFX spark
	// burst was already shipped in this pack and no kill had ever fired it. Smoke was simply absent.
	// A cut does not bleed, it cauterizes. So: a white-hot flash in the blade's colour where the beam
	// goes in, the spark burst thrown back the way the blade came, and smoke off the wound -- RS_Main's
	// JSMO blast smoke (UXPD, already in the pack for the Force push), non-additive, not bright, drifting
	// up. The smoke is the one that reads as burnt meat, and it is the one that was missing.
	// Everything scales with the victim (radius 20 is an imp, 40 a Cyberdemon) and with ubqs_cut_fx, so it
	// turns down without touching the damage.
	private void CutFx(Vector3 at, Vector3 dir, Actor mo, int dmg)
	{
		if (!mo.bNoBlood) mo.SpawnBlood(at, VectorAngle(dir.x, dir.y), dmg);
		double k = clamp(1.0 /* fixed: was ubqs_cut_fx, never a setting */, 0.0, 3.0);
		if (k <= 0.01) return;
		int rgb = RgbNow();
		double bs = clamp(mo.radius / 20.0, 0.6, 2.2);
		UBQS_FX.Fx(at, 'UXHF', 10, 1, 0.30 * bs * k, 0.85, UBQS_Data.Mix(rgb, 0xFFFFFF, 0.45));
		UBQS_FX.Fx(at, 'UXST', 1, 5, 0.07 * bs * k, 0.90, -1, 0.90);
		UBQS_Data.Sparks(at, -dir, rgb, int(clamp(7.0 * bs, 4.0, 14.0)));
		// three puffs, each its own size and its own way up, so the smoke has some body instead of being
		// one sprite sitting in the air
		for (int s = 0; s < 3; s++)
		{
			Vector3 p = at + (frandom[UBQSFx](-1.0, 1.0) * mo.radius * 0.3,
			                  frandom[UBQSFx](-1.0, 1.0) * mo.radius * 0.3,
			                  frandom[UBQSFx](0.0, 5.0));
			UBQS_FX.Fx(p, 'UXPD', 18, 2, (0.11 + 0.045 * s) * bs * k, 0.55, -1, 1.035, false,
				(frandom[UBQSFx](-0.22, 0.22), frandom[UBQSFx](-0.22, 0.22), frandom[UBQSFx](0.30, 0.75)),
				true);
		}
	}

	// RUN THROUGH (Gun Bonsai VR, GBOVR_TREES.md 4.2 Stab): what the stab ran through is held on the blade -- frozen, its
	// state and its moves -- until the hold runs out or the blade comes out of it (the hand drawn back along the blade, or
	// the tip leaving its body). Drawn out of one with little health left (RunThrough.finish of its spawn health), it dies.
	const PULL_OUT = 2.0;     // map units a tic (about 2 m/s), the hand back along the blade
	void RunThroughTick()
	{
		if (!impaled) return;
		let mo = impaled;
		if (mo.bDestroyed || mo.health <= 0 || !owner) { impaled = null; return; }
		Vector3 dir = BladeDir();
		Vector3 tip = BladeBase() + dir * BladeLen();
		Vector3 gap = level.Vec3Diff((mo.pos.xy, mo.pos.z + mo.height * 0.5), tip);
		bool inside = gap.xy.Length() < mo.radius + 16.0 && abs(gap.z) < mo.height * 0.5 + 16.0;
		bool pulled = (HandVel() dot dir) < -PULL_OUT;
		if (level.maptime < impaleUntil && inside && !pulled)
		{
			mo.freezetics = max(mo.freezetics, 2);
			return;
		}
		impaled = null;
		if (pulled && mo.health <= mo.GetSpawnHealth() * UBQS_Upg.Num("RunThrough.finish", uRunThrough, 0.15))
		{
			CutFx((mo.pos.xy, mo.pos.z + mo.height * 0.5), -dir, mo, mo.health);
			mo.DamageMobj(self, owner, mo.health + 1, 'Saber', DMG_THRUSTLESS);
		}
	}

	// ---- DEFLECT: a missile crossing the blade -- where it is now, where it was a tic ago, or between -------
	// The blade moves several units a tic when swung, so testing only where it is now lets fast bolts slip
	// through a fast swing. Three samples of the swept blade against the bolt's whole path this tic.
	void Deflect(Vector3 base, Vector3 dir, double len)
	{
		if (len < 1) return;
		Vector3 mid = base + dir * (len * 0.5);
		bool ok = BladeBefore();
		Vector3 pb = ok ? befBase : base;
		Vector3 pt = ok ? befTip : base + dir * len;
		// ...AND THE BLADE'S OWN TRAVEL. The box is centred on the midpoint NOW while the samples
		// below reach back to where the blade WAS, so on a hard swing a bolt crossing the early
		// samples could sit outside the box the sweep ever looks in -- the sweep got narrower the
		// faster you swung, which is backwards. (The shield adds its own travel for the same reason.)
		double reach = len * 0.5 + 300.0 + (base - pb).Length();
		// ubqs_deflect_lead: how far along a shot's OWN path the blade is tested, in tics. 3 is what fixed his
		// report that one blade held across did not turn Wardust's fast bolts -- and it is also why shots are
		// turned two tics early, including ones that would have missed. Only he can say whether that now feels
		// psychic. Read above the loop, not inside it.
		double dlead = clamp(UF("ubqs_deflect_lead", 3.0), 1.0, 6.0);
		double bw = BladeWidth();
		// THE MISSILES IN FLIGHT (UBQS_Memory.missiles). A projectile is +NOBLOCKMAP, so a BlockThingsIterator
		// never returns one -- measured on QZD 17.3: an imp ball flew through a held blade and hit the player;
		// only the block on contact (DamageMobj) ever turned a shot. Every missile is noted as it spawns.
		let mem = UBQS_Memory.Get();
		int mn = mem ? mem.missiles.Size() : 0;
		for (int mi = mn - 1; mi >= 0; mi--)
		{
			Actor mo = mem.missiles[mi];
			if (!mo || !mo.bMissile || mo == owner || mo.target == owner || mo is "UBQS_Thrown") continue;
			if (mo.target && mo.target.bFriendly && !mo.target.player && !deathmatch) continue;	// 2026-12-12 code read: an ally's shot is not turned back on it
			if (level.Vec3Diff(mid, mo.pos).Length() > reach) continue;
			double near = 1e9;
			for (int k = 0; k <= 2; k++)
			{
				double t = k * 0.5;
				Vector3 b = pb + (base - pb) * t;
				Vector3 e = pt + ((base + dir * len) - pt) * t;
				// the shot's path from a tic back to two tics ahead: Wardust's bolts are fast enough to go from in
				// front of the blade to inside you between two checks (the owner, 10-01: one blade, held across,
				// did not deflect)
				near = min(near, UBQS_Data.SegSeg(level.Vec3Diff(b, mo.pos - mo.vel), mo.vel * dlead, e - b));
			}
			// saber width (owner 2026-10-31): the shot must actually cross the blade, not pass within 5 units of it
			Vector3 ntip = base + dir * len;
			// (performance, 2026-11-27: the distance first -- this runs for every missile in reach, for every blade, every
			// tic, and the setting is a cvar read through the owner's userinfo; reading it has no effect of its own)
			if (near < 64 && UInt("ubqs_diag", 0) == 3)
				Console.Printf("SBX_DEFLECT t%d %s %s from tip(t%d) %.1f %.1f %.1f to now %.1f %.1f %.1f near %.2f need %.2f -> %s",
					level.maptime, "in-player-tick", mo.GetClassName(), befTic,
					pt.x, pt.y, pt.z, ntip.x, ntip.y, ntip.z, near, mo.radius + bw,
					near > mo.radius + bw ? "pass" : "DEFLECTED");
			if (near > mo.radius + bw) continue;
			BatBack(mo, dir);
		}
	}

	// WHERE A DEFLECTED SHOT GOES (ubqs_deflect_aim): 0 back at whoever fired it; 1 where you are LOOKING,
	// helped onto the nearest enemy inside a narrow cone of your gaze; 2 straight off the blade, a mirror.
	Vector3 batAt;			// where BatBack's sound, sparks and flash go when batAtSet (a contact return: the blade)
	bool batAtSet;
	void BatBack(Actor mo, Vector3 blade)
	{
		Vector3 fxAt = batAtSet ? batAt : mo.pos;
		Actor shooter = mo.target;
		double sp = max(mo.Speed, mo.vel.Length()) * 1.2;
		if (sp <= 0) sp = 12;
		Vector3 d = (0, 0, 0);
		int aim = UInt("ubqs_deflect_aim", 1);
		// UNDER GUN BONSAI VR the setting is the Deflect nodes: straight off the blade until one is learned; Return to
		// Sender home to the shooter (inside its cone of where you look; always at 3); Guided Return where you look
		// (2: where your off hand points)
		UpgRefresh();
		// BLOCK FREE, DEFLECT EARNED (owner, 11-03): under Gun Bonsai VR, until Deflector 1 is learned the blade stops the
		// shot -- the same clash, sparks and flash -- and it goes nowhere. Learned, it is sent back as below.
		if (gbOn && uDeflector <= 0)
		{
			if (level.maptime != lastDeflectTic)
			{
				lastDeflectTic = level.maptime;
				UBQS_Ping.At(owner, fxAt, UBQS_Font.Clash(), 1.0 /* fixed: was ubqs_vol_clash, never a setting */);
			}
			UBQS_Data.Sparks(fxAt, -mo.vel.Unit(), RgbNow(), 8);
			FlashAt(fxAt, 64, 4);
			UBQS_Memory.Note(UBQS_Memory.M_BLOCKED, mo.target);
			// THE TRAINING REMOTE (owner 11-11): a block counts for it as a deflect -- the streak and the 0.3 s slow -- but
			// not as a hit (no pip, no knock-down); the bolt itself is still stopped, not sent back
			let rb = UBQS_RemoteBolt(mo);
			if (rb && rb.home && owner && owner.player) rb.CountBlock(owner);
			if (UInt("ubqs_diag", 0) == 3) Console.Printf("SBX_BLOCK t%d %s stopped on the blade (Deflector not learned)%s",
				level.maptime, mo.GetClassName(), rb && rb.home ? String.Format(": remote deflects %d streak %d hits %d", rb.home.deflects, rb.home.streak, rb.home.roundHits) : "");
			mo.Destroy();   // stopped dead on the blade: no blast, no return
			return;
		}
		if (gbOn)
		{
			aim = 2;
			if (uGuided > 0) aim = uGuided >= 2 ? 3 : 1;
			// RETURN TO SENDER (the tree read literally, owner 11-02): 1 home when you look at the shooter (its cone); 2 also
			// when the shot, turned off the blade as a mirror, would go within 20 degrees of it, wherever you look; 3 always
			if (uRtS > 0 && shooter && shooter != owner && shooter.health > 0)
			{
				double cone = UBQS_Upg.Num("ReturnToSender.cone", uRtS, 30.0);
				double off = abs(DeltaAngle(owner.angle, owner.AngleTo(shooter)));
				bool home = cone >= 180.0 || off <= cone;
				double near = UBQS_Upg.Num("ReturnToSender.mirror", uRtS, 0.0);
				if (!home && near > 0)
				{
					Vector3 v = mo.vel.Length() > 0.001 ? mo.vel.Unit() : (1, 0, 0);
					Vector3 n = (blade cross (v cross blade));
					Vector3 to = level.Vec3Diff(mo.pos, (shooter.pos.xy, shooter.pos.z + shooter.height * 0.5));
					if (n.Length() > 0.001 && to.Length() > 0.001)
					{
						n = n.Unit();
						Vector3 m = v - n * (2.0 * (v dot n));
						home = acos(clamp(m dot to.Unit(), -1.0, 1.0)) <= near;
					}
				}
				if (home) { aim = 0; UBQS_Upg.Touch("return.sender", owner, shooter); }
			}
		}
		if (aim == 3)
		{
			double oa = owner.OffhandAngle + 90.0, op = -owner.OffhandPitch;
			d = (cos(op) * cos(oa), cos(op) * sin(oa), -sin(op));
		}
		else if (aim == 1)
		{
			// ubqs_deflect_assist: the aim help that puts a deflected shot onto an enemy. It happens to equal
			// ubqs_lock_cone's default, which makes it LOOK linked to it -- it is not, and turning
			// ubqs_lock_cone does nothing here. 0 = hard-mode deflection, with no help at all.
			double gcone = 14.0 /* fixed: was ubqs_deflect_assist, never a setting */;
			Actor pick = null;
			if (gcone > 0.0) pick = GazeTarget(gcone);
			if (pick) d = level.Vec3Diff(mo.pos, (pick.pos.xy, pick.pos.z + pick.height * 0.55));
			else d = (cos(owner.angle) * cos(owner.pitch), sin(owner.angle) * cos(owner.pitch), -sin(owner.pitch));
		}
		else if (aim == 2)
		{
			Vector3 v = mo.vel.Unit();
			Vector3 n = (blade cross (v cross blade));
			if (n.Length() > 0.001) { n = n.Unit(); d = v - n * (2.0 * (v dot n)); }
		}
		if (d.Length() < 0.001 && shooter && shooter != owner && shooter.health > 0)
			d = level.Vec3Diff(mo.pos, (shooter.pos.xy, shooter.pos.z + shooter.height * 0.5));
		if (d.Length() < 0.001) d = -mo.vel;
		if (d.Length() < 0.001) d = (1, 0, 0);
		d = d.Unit();
		mo.target = owner;
		if (mo.bSeekerMissile) mo.tracer = shooter;
		if (!mo.master) mo.master = self;	// paid to this saber (Gun Bonsai's VR patch), if nothing uses it
		Prime();
		mo.vel = d * sp;
		mo.angle = VectorAngle(d.x, d.y);
		mo.pitch = -asin(clamp(d.z, -1.0, 1.0));
		// ubqs_vol_clash covers the blade meeting energy, which is a deflect as much as a crossing: ubqs/deflect
		// is one of the most frequent combat sounds in the mod (ubqs_deflect is on by default) and had no knob
		// at all. All three of its sites read the one cvar.
		// ONE PER TIC, AND FROM THE BOLT. CHAN_AUTO finds a free channel, so a Mancubus salvo or a
		// Revenant pair turned on the same tic started three or four copies of this sample on top of
		// each other and a deflection came out as a blare instead of an impact. It was also the last
		// contact in the mod still played at the player's feet, while the bolt it belongs to is out
		// at arm's length. The sparks and the flash stay per shot; only the sound stacks.
		if (level.maptime != lastDeflectTic)
		{
			lastDeflectTic = level.maptime;
			UBQS_Ping.At(owner, fxAt, UBQS_Font.Clash(), 1.0 /* fixed: was ubqs_vol_clash, never a setting */);
		}
		UBQS_Data.Sparks(fxAt, d, RgbNow(), 8);
		FlashAt(fxAt, 64, 4);
	}

	// THE ENEMY YOU ARE LOOKING AT: the nearest live one inside `cone` degrees of your gaze, that you can see.
	// THE TWO-HAND GRIP TAKES THE OFF HAND'S WEAPON MACHINERY AWAY, so the off-hand saber's own
	// Fire state never runs while you hold the hilt with both hands -- the single most natural
	// thing to do with a lightsaber in a headset. Paint, throw and recall all die; the blade keeps
	// cutting, because that runs from DoEffect, so the failure is partial and silent, which is the
	// worst shape for it. Stock does five separate things on that flag and three of them are the
	// ones that matter here: A_WeaponReady will not set the off-hand ready bits, FireWeapon and
	// FireWeaponAlt early-return for the off hand, and P_CheckWeaponButtons returns for it too.
	//
	// None of them can gate cmd.buttons, which is in the replicated ticcmd and readable in play
	// scope. So for exactly as long as the grip is held, the same three decisions are driven from
	// here instead. Gated on the flag, so the weapon path and this one can never both fire.
	// (RS_ShieldSawQ reads every one of its inputs this way and is immune to the whole problem.)
	private bool gripHeldWas;
	void GrippedInput()
	{
		let p = owner.player;
		bool stabilised = (p.WeaponState & WF_TWOHANDSTABILIZED) != 0;
		// THE OFF HAND ON SOMEONE ELSE'S GUN IS NOT THE SABER (owner 2026-11-24 19:36: "i start a game, grab underbarrel
		// launcher, and suddenly my offhand saber locks on to enemies and flies out"). The engine's two-hand latch is set
		// whenever the off hand steadies the main hand's weapon: with a gun there (BD22 VR's rifle, its under-barrel
		// launcher fired with the off trigger) that is the GUN's grip, and the saber painted and threw on its release.
		// This path is for a saber in each hand held together; with anything but a saber in the main hand it stands down.
		bool mainSaber = p.ReadyWeapon is "UBQS_SaberBase";
		if (!mainSaber) stabilised = false;
		// A SECOND SABER PUT AWAY (on the hip, in the inventory) runs this from DoEffect too: only the one in its hand (or
		// flying) answers the off trigger (FINDINGS 2026-11-27 Saber F3: the off hand gripping the main saber locked on
		// and threw a stowed second saber from the off hand)
		if (!InHand() && !thrown) stabilised = false;
		bool held = bOffhandWeapon && stabilised && (p.cmd.buttons & BT_OFFHANDATTACK) != 0;
		if (!bOffhandWeapon || !stabilised) { if (!mainSaber && gripHeldWas) ClearLocks(); gripHeldWas = held; return; }
		if (held && !gripHeldWas)
		{
			if (rel) rel.Cancel();
			if (thrown) thrown.Recall();
			else if (level.maptime > keepMarksUntil) ClearLocks();
			if (!thrown) keepMarksUntil = 0;
		}
		else if (held && !thrown) Paint();
		else if (!held && !thrown && (gripHeldWas || (rel && rel.pending)))
		{
			if (LetGoDue()) Decide();
		}
		gripHeldWas = held;
	}

	private int gazeTic;		// the gaze answer is one per tic, however many shots were turned
	private Actor gazeMo;
	Actor GazeTarget(double cone)
	{
		// ONCE A TIC. This walks a 1536-unit blockmap box and sight-checks every monster in the cone,
		// and BatBack calls it for EVERY missile turned -- both hands' Deflect and the
		// thrown blade. The answer cannot differ between two missiles in the same tic.
		if (gazeTic == level.maptime) return gazeMo;
		gazeTic = level.maptime;
		gazeMo = null;
		Vector3 eye = owner.Vec3Offset(0, 0, owner.player ? owner.player.viewheight : 41.0);
		Vector3 look = (cos(owner.angle) * cos(owner.pitch), sin(owner.angle) * cos(owner.pitch), -sin(owner.pitch));
		Actor best = null;
		double bestScore = 1e9;
		let it = BlockThingsIterator.CreateFromPos(eye.x, eye.y, eye.z - 1536, 3072, 1536, false);
		while (it.Next())
		{
			Actor mo = it.thing;
			// A HOSTILE PLAYER IS A TARGET TOO: bIsMonster alone meant a deflection in a deathmatch
			// could never be aimed at the only thing worth aiming it at.
			if (!mo || mo.health <= 0 || mo == owner || !mo.bShootable) continue;
			// THE TRAINING REMOTE IS A TARGET TOO (FINDINGS 2026-11-27 Saber F5): it is shootable but no monster, so at the
			// default Turned Shots Go: Your Aim a turned bolt never took the help and the remote was very hard to hit
			bool remote = mo is "UBQS_Remote";
			if (!mo.bIsMonster && !remote && !(mo.player && deathmatch)) continue;
			if (mo.bFriendly && !deathmatch && !remote) continue;
			Vector3 to = level.Vec3Diff(eye, (mo.pos.xy, mo.pos.z + mo.height * 0.55));
			double dist = to.Length();
			if (dist < 1 || dist > 1536) continue;
			double off = acos(clamp((to / dist) dot look, -1.0, 1.0));
			if (off > cone) continue;
			if (!owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			double score = off * 40.0 + dist * 0.05;
			if (score < bestScore) { bestScore = score; best = mo; }
		}
		gazeMo = best;
		return best;
	}

	// IS THE BLADE ACTUALLY IN THE WAY? (Block Width, ubqs_blade_width; was ubqs_blade_guard.) The attack's line -- from the attacker's
	// middle to yours -- against the blade's own segment, closest approach, in map units. `w` is how far
	// off the blade's line still counts: the blade is about 26 units long at size 1 and your body is 32
	// across, so 6 makes a slab roughly a quarter of your silhouette. Small enough that putting it there
	// is a decision, big enough to survive a 35Hz sample of a moving arm.
	// NOTHING HERE ASKS WHETHER THE BLADE IS HORIZONTAL. Held across your chest it crosses the line and
	// blocks; held pointing forward it is edge-on to the line and blocks nothing. That falls out of the
	// geometry, which is the whole reason it will feel real instead of feeling like a dice roll.
	// The pommel blade counts too, when the hilt has one lit.
	private bool BladeInPath(Actor source, double w)
	{
		if (!owner || !source) return false;
		Vector3 from = (source.pos.xy, source.pos.z + source.height * 0.5);
		Vector3 db = level.Vec3Diff(from, (owner.pos.xy, owner.pos.z + owner.height * 0.5));
		if (db.Length() < 1.0) return false;
		double len = BladeLen();
		if (len < 1.0) return false;
		Vector3 dir = BladeDir();
		// SegSeg's frame (see UBQS_Data.SegVec): segment A as (its start RELATIVE to B's start, its
		// vector), segment B as its vector from that start. A is the blade, B is the shot.
		if (UBQS_Data.SegSeg(level.Vec3Diff(from, BladeBase()), dir * len, db) <= w) return true;
		if (back && UBQS_Data.SegSeg(level.Vec3Diff(from, Pommel()), -dir * len, db) <= w) return true;
		return false;
	}

	// ---- BLOCK: a hitscan shot (a trooper's rifle, a zombie's pistol) stopped by a lit blade facing it ------
	// Missiles are the deflect's; melee is not blocked. A blade swung in the last third of a second always
	// blocks; held still, a blade in the shot's path (Block Width) blocks it, or with Block Width 0 the old roll, 70 per
	// cent of the time. A blocked shot can go back (ubqs_block_return).
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		// a shot this blade let through earlier this tic is past you: any other hit is a hit again
		if (passive) UBQS_PassThru.End(inflictor);
		if (!passive || damage <= 0 || !owner) return;
		// RSQ COMPANION'S SABER DUEL (2026-12-24, the owner's yes): his cut has already been tried against this blade where both blades really
		// were ("blade.*" below), so it is not tried again here by the line between your middle and his
		if (damageType == 'SaberDuel') return;
		// THE CROSS GUARD (your two blades crossed in front of you, an X or a +): NOTHING from in front gets
		// through -- shots, bolts, claws, blasts. From behind, it does not help.
		if (Guarding())
		{
			Actor from = inflictor ? inflictor : source;
			if (from && from != owner)
			{
				double off = abs(DeltaAngle(owner.angle, VectorAngle(from.pos.x - owner.pos.x, from.pos.y - owner.pos.y)));
				// ubqs_guard_arc: 100 either side is 200 degrees of TOTAL immunity, measured from the BODY's
				// yaw and not from the blades. The most abusable number in the mod, with no way to tighten it.
				// ubqs_guard_arc is the outer gate: nothing from behind you is guarded, whatever the blades
				// are doing. ubqs_guard_width is the wall itself -- ONE of the two crossed blades has to be
				// in the attack's own path, exactly as the single-blade block is tested, just wider, because
				// an X is a big object and a lock is held with a trembling hand. 0 is the old arc alone.
				// This is what makes WHERE you cross them matter.
				// SABER WIDTH (owner 2026-10-31: "it is way too generous, like having a second shield. it needs to
				// be saber width"): each crossed blade blocks only what crosses the blade itself (ubqs_blade_width)
				double gw2 = BladeWidth(48.0);
				let og = Other();
				bool inPath = gw2 <= 0.01 || BladeInPath(from, gw2) || (og && og.BladeInPath(from, gw2));
				if (off < 100.0 /* fixed: was ubqs_guard_arc, never a setting */ && inPath)
				{
					newdamage = 0;
					// CROSS GUARD (Gun Bonsai VR): what the X stops goes back (1 straight back, 2+ at whoever sent it)
					UpgRefresh();
					if (uCross > 0 && level.maptime != crossBoltTic) CrossReturn(from, source);
					UBQS_Memory.Note(UBQS_Memory.M_BLOCKED, source);
					owner.A_StartSound(UBQS_Font.Clash(), CHAN_AUTO, 0, 1.0 /* fixed: was ubqs_vol_clash, never a setting */);
					double gfx = clamp(1.0 /* fixed: was ubqs_clash_fx, never a setting */, 0.0, 3.0);
					if (gfx > 0.01)
					{
						UBQS_ClashFlash.Burst(guardAt, 0.8 * gfx);
						UBQS_Data.Sparks(guardAt, (0, 0, 1), 0xFFFFFF, int(8 * gfx));
						FlashAt(guardAt, 80 * gfx, 3);
					}
					return;
				}
			}
		}
		if (!Lit() || source == owner) return;
		// BRUTAL DOOM FIRES NOTHING BUT MISSILES. Parsed from brutal22test6's monsters: 4375 A_CustomMissile
		// calls against 2 A_CustomBulletAttack, both commented out -- its zombies' bullets are FastProjectile tracers
		// (MonsterTracer: radius 2, speed 50) and its claws are short-lived missiles (UBQS_Memory.IsClaw).
		// This used to return for every missile ("the deflect's") and for every blast, so against BD only
		// the sweep could ever stop anything: a shot it missed by a tic, and every claw, went straight in.
		// RS_ShieldSawQ decides the same question here, on contact, for every kind of hit (guard.zs
		// AbsorbDamage) -- which is why it stops BD's attacks. Now the blade does too: a claw is melee and
		// goes down the melee path below; a shot or a blast is tested by ContactBlock.
		bool claw = inflictor && inflictor != source && UBQS_Memory.IsClaw(inflictor);
		if (inflictor && inflictor != source && !claw && (inflictor.bMissile || (flags & DMG_EXPLOSION)))
		{
			if (ContactBlock(inflictor, source, damage, flags)) newdamage = 0;
			return;
		}
		if (!source) return;
		// ONE SABER, HELD ACROSS YOU (ubqs_blade_width, once ubqs_blade_guard -- the owner, 10-02: "one saber, hosiztonally, with a
		// small ass hitbox to be kinda tralistic"). The cross guard above is an ARC off the BODY's yaw and
		// stops everything inside it. This is its opposite: the blade's own segment against the attack's own
		// line, no cone and no dice, so where you hold the blade is the whole of it.
		// IT REPLACES THE ROLL, it does not stack on it. The roll below is 70 per cent of everything inside
		// 150 degrees of the blade's aim, which swamps any amount of precision -- a geometric guard layered
		// over it would be unfeelable. Block Width 0 is exactly the old behaviour, roll and all (the menu starts at 0.5).
		// The roll also bailed out inside 96 units, so a claw was never blocked by anything but the cross
		// guard. The geometric path has no distance floor: a blade across you stops a claw, which is right.
		double gw = BladeWidth();
		if (gw > 0.01)
		{
			if (!BladeInPath(source, gw)) return;
		}
		else
		{
			if (owner.Distance3D(source) < 96) return;
			Vector3 aim = Aim();
			double toShooter = VectorAngle(source.pos.x - owner.pos.x, source.pos.y - owner.pos.y);
			if (abs(DeltaAngle(VectorAngle(aim.x, aim.y), toShooter)) > 75.0 /* fixed: was ubqs_block_cone, never a setting */) return;
			// ubqs_block_swung: inside this window ubqs_block is ignored entirely and EVERY hitscan is blocked.
			// A third of a second of total immunity after any fast swing. 0 turns the window off.
			bool swung = level.maptime - lastFastTic < 12 /* fixed: was ubqs_block_swung, never a setting */;
			if (!swung && random[UBQSBlock](1, 100) > 70 /* fixed: was ubqs_block, never a setting */) return;
		}
		newdamage = 0;
		Vector3 hand = BladeBase(), dir = BladeDir();
		Vector3 at = hand + dir * (BladeLen() * 0.6);
		Vector3 back = level.Vec3Diff(at, (source.pos.xy, source.pos.z + source.height * 0.55));
		if (back.Length() > 0.001) back = back.Unit();
		// a claw raked by a whole bite is one block, one noise and one return bolt (a Demon's bite is four
		// DemonAttack missiles in 12 tics, parsed; each one is stopped)
		bool loud = !claw || level.maptime - lastBlockTic > 3;
		BlockFx(at, back, source, damage, loud);
		if (claw) { lastBlockTic = level.maptime; inflictor.vel = (0, 0, 0); }
		// AND WHAT SWUNG AT YOU REELS. A blade held across you already stops a claw -- and nothing
		// happened to the thing that threw it: it stood in your face and swung again next tic, and
		// from inside the headset a blocked claw was indistinguishable from the monster missing.
		// Melee is the one case where the attacker is inside reach of an answer. Melee only: a
		// hitscan arrives as its puff, so the inflictor is the puff and never the shooter, while a
		// claw calls DamageMobj with the monster as both. A parry staggers twice as hard, off the
		// same ParryGain the return bolt uses.
		// (RS_ShieldSawQ does this on every blocked melee: ssq_melee / ssq_stagger_push.)
		if (1 /* fixed: was ubqs_block_stagger, never a setting */ != 0 && (inflictor == source || (claw && loud)) && !(flags & DMG_EXPLOSION)
			&& source.bIsMonster && source.health > 0)
		{
			source.TriggerPainChance('Melee', true);
			double push = 12.0 /* fixed: was ubqs_stagger_push, never a setting */ / 10.0 * ParryGain(-back);
			Vector3 away = (source.pos.x - owner.pos.x, source.pos.y - owner.pos.y, 0);
			if (push > 0.01 && away.Length() > 0) source.Thrust(push, VectorAngle(away.x, away.y));
		}
	}

	// ---- THE PARRY: the blade going INTO the shot, not merely standing in it --------------------
	// The blade's own step this tic (the body's motion out of it, as everywhere else) against the
	// direction the shot was travelling. 1.0 is a block; above it is a parry. Nothing is latched and
	// nothing is remembered: it is the step that is happening when the shot arrives, which is what the
	// player felt themselves do. ubqs_parry_speed is in the SAME units as ubqs_swing_cut.
	double ParryGain(Vector3 shotDir)
	{
		bool ok = BladeBefore();
		if (!ok) return 1.0;
		double need = 6.0 /* fixed: was ubqs_parry_speed, never a setting */;
		if (uPrecog > 0) need *= UBQS_Upg.Num("Precognition.speed", uPrecog, 1.0);   // PRECOGNITION (Gun Bonsai VR)
		if (need <= 0.01 || shotDir.Length() < 0.001) return 1.0;
		Vector3 now = BladeBase() + BladeDir() * BladeLen();
		Vector3 step = (now - befTip) - bodyStep;
		double sp = step.Length();
		Vector3 sd = shotDir.Unit();
		double into = sp > 0.001 ? -((step / sp) dot sd) : 0.0;
		double pg = 1.0;
		if (sp >= need && into >= 0.3) pg = 1.0 + (clamp(2.0 /* fixed: was ubqs_parry_power, never a setting */, 1.0, 4.0) - 1.0) * clamp(into, 0.0, 1.0);
		if (UInt("ubqs_diag", 0) == 3)
			Console.Printf("SBX_PARRY t%d %s used tip(t%d) %.1f %.1f %.1f now %.1f %.1f %.1f step %.2f need %.1f into %.2f -> %s %.2f",
				level.maptime, TicOrder(), befTic, befTip.x, befTip.y, befTip.z,
				now.x, now.y, now.z, sp, need, into, pg > 1.01 ? "PARRY" : "block", pg);
		return pg;
	}

	// THE BLOCK'S NOISE, SPARKS, FLASH AND RETURN BOLT, in one place because two callers make it now:
	// ModifyDamage, which sees a shot that already hit, and StopsHitscan, which sees one before it is
	// traced at all. `loud` is false for the second and later pellets of one shotgun blast in a tic.
	int lastBlockTic;
	int lastDeflectTic;		// one clash per tic out of BatBack, however many shots crossed
	void BlockFx(Vector3 at, Vector3 back, Actor src, int damage, bool loud, bool bolt = true)
	{
		Prime();
		if (!owner) return;
		double pg = ParryGain(-back);
		UBQS_Memory.Note(UBQS_Memory.M_BLOCKED, src);
		if (pg > 1.01) UBQS_Memory.Note(UBQS_Memory.M_PERFECT, src);
		if (loud)
		{
			UBQS_Ping.At(owner, at, UBQS_Font.Clash(), 1.0 /* fixed: was ubqs_vol_clash, never a setting */, pg > 1.01 ? 1.25 : 1.0);
			// a parry KNOCKS TWICE at a cut's strength; a plain block stays one short buzz (was 0.8 x pg for 5 tics,
			// a stronger buzz the controller clipped to the same 1.0 as a cut)
			if (pg > 1.01) Rumble(0.9, KNOCK_TICS, true);
			else Rumble(0.8, 3);
			// PERFECT-PARRY SLOW MOTION (pick 5, ubqs_parry_slowmo, off by default): half a second through RSQ
			// SlowMo's own door, `rsm_pulse <hold ms> <depth %>` (SlowMo clock.zs:29, :176; apply/05 §8), at the
			// depth RS_Score's big moment uses (35%). Without SlowMo nothing hears it. Sent from the parrying
			// player's machine only, as Score does, so a netgame gets one pulse, not one per machine.
			if (pg > 1.01 && UInt("ubqs_parry_slowmo", 0) != 0 && owner.player == players[consoleplayer])
				EventHandler.SendNetworkEvent("rsm_pulse", 500, 35);
		}
		UBQS_Data.Sparks(at, back, RgbNow(), int(10 * pg));
		FlashAt(at, 64 * pg, 4);
		// AND YOU CAN SEE IT WAS A PARRY. The tell was a quarter-tone of pitch and a few more
		// sparks, which is nothing to read mid-fight: this is the clash starburst the mod already
		// has, at the contact point, so a parry blooms white where a block only sparks. Rides
		// ubqs_clash_fx with everything else that bursts, so it turns off with them.
		// (The shield blooms the same way on a perfect block.)
		if (pg > 1.01)
		{
			double pgfx = clamp(1.0 /* fixed: was ubqs_clash_fx, never a setting */, 0.0, 3.0);
			if (pgfx > 0.01) UBQS_ClashFlash.Burst(at, 0.9 * pgfx);
		}
		if (!loud || !bolt || !1 /* fixed: was ubqs_block_return, never a setting */) return;
		Vector3 d = back;
		if (src && src.health > 0)
		{
			Vector3 toSrc = level.Vec3Diff(at, (src.pos.xy, src.pos.z + src.height * 0.55));
			if (toSrc.Length() > 0.001) d = toSrc.Unit();
		}
		let b = UBQS_Bolt(Actor.Spawn("UBQS_Bolt", at));
		if (!b) return;
		b.target = owner;
		b.tracer = src;            // whose shot it answers (RS_Score's Poetic Justice reads it)
		// AND WHICH SABER SENT IT: Gun Bonsai's VR patch reads a redirected shot's master as the weapon
		// that turned it, so the bolt's damage is paid to this saber and not to whatever the other hand
		// holds (it guessed, before). Nothing else reads a bolt's master.
		b.master = self;
		b.pierce = uPierce;
		b.rgb = RgbNow();
		b.vel = d * (b.Speed * pg);
		b.angle = VectorAngle(d.x, d.y);
		b.pitch = -asin(clamp(d.z, -1.0, 1.0));
	}

	// ANOTHER BLADE HAS MET THIS ONE (UBQS_SaberService "blade.meets", for RSQ Companion's saber duel, 2026-12-24). Every number is one this
	// mod already uses for its own contacts: the block and the parry are BlockFx's above, "both swung" is the cross guard's, his blade
	// in you and yours in him are the cut's.
	void BladeMeets(int kind, Vector3 at)
	{
		if (!owner) return;
		if (kind == 0 || kind == 1)
		{
			bool parry = kind == 1;
			UBQS_Ping.At(owner, at, UBQS_Font.Clash(), 1.0, parry ? 1.25 : 1.0);
			if (parry) Rumble(0.9, KNOCK_TICS, true); else Rumble(0.8, 3);
			UBQS_Data.Sparks(at, (0, 0, 1), RgbNow(), parry ? 20 : 10);
			FlashAt(at, parry ? 128 : 64, 4);
			if (parry) UBQS_ClashFlash.Burst(at, 0.9);
		}
		else if (kind == 2)
		{
			UBQS_Ping.At(owner, at, UBQS_Font.Clash(), 1.0);
			Rumble(1.2, 4);
			UBQS_ClashFlash.Burst(at, 0.8);
			UBQS_Data.Sparks(at, (0, 0, 1), 0xFFFFFF, 8);
			FlashAt(at, 80, 3);
		}
		else if (kind == 3)
		{
			Rumble(0.5, 3);
			UBQS_Data.Sparks(at, (0, 0, 1), RgbNow(), 3);
			FlashAt(at, 48, 3);
		}
		else
		{
			UBQS_Ping.At(owner, at, "ubqs/hit", 1.0);
			Rumble(0.9, 4);
			FlashAt(at, 56, 3);
		}
	}

	// ---- A SHOT STOPPED AT THE MUZZLE, not in your chest ----------------------------------------
	// ModifyDamage can only ever block what was already going to hit you, tested against one line
	// drawn to your middle with a few units of slack -- so it blocked shots that would have missed and
	// missed shots that were really coming, and nothing the blade stood in front of but which was not
	// aimed at your centre could be stopped at all. This is the same block made BEFORE the engine
	// traces the bullet, against the shot's OWN ray, which WorldHitscanPreFired hands us exactly. A
	// blade really in the way stops it; one that is not, does not.
	// THE BLADE WALKED ALONG ITS OWN TRAVEL. Three places it was during this tic -- a full tic
	// ago, halfway, and where it is now -- against one straight ray; nearest separation wins and
	// `t` comes back as the fraction along the ray of the sample that won. Deflect() has always
	// done this for missiles; the muzzle stop tested the blade frozen.
	private double SweptSep(Vector3 base, Vector3 dir, double len, Vector3 from, Vector3 ray, out double t)
	{
		double best = 1e9;
		t = 0;
		Vector3 tip = base + dir * len;
		bool ok = BladeBefore();
		Vector3 pb = ok ? befBase : base;
		Vector3 pt = ok ? befTip : tip;
		for (int k = 0; k <= 2; k++)
		{
			double f = k * 0.5;
			Vector3 b = pb + (base - pb) * f;
			Vector3 e = pt + (tip - pt) * f;
			double s, tt;
			Vector3 sep = UBQS_Data.SegST(level.Vec3Diff(from, b), e - b, ray, s, tt);
			double d = sep.Length();
			if (d < best) { best = d; t = tt; }
		}
		if (UInt("ubqs_diag", 0) == 3)
			Console.Printf("SBX_SWEEP t%d %s from tip(t%d)%s %.1f %.1f %.1f to now %.1f %.1f %.1f sep %.2f",
				level.maptime, TicOrder(), befTic, ok ? "" : "(frozen)",
				pt.x, pt.y, pt.z, tip.x, tip.y, tip.z, best);
		return best;
	}

	bool StopsHitscan(Actor sh, Vector3 from, Vector3 dir, double dist, int damage)
	{
		if (!Lit() || !owner || owner.health <= 0 || owner == sh || !sh) return false;
		double gw = BladeWidth();
		if (gw <= 0.01) return false;
		double len = BladeLen();
		if (len < 1.0) return false;
		Vector3 mid = (owner.pos.xy, owner.pos.z + owner.height * 0.5);
		Vector3 toMe = level.Vec3Diff(from, mid);
		if ((toMe dot dir) <= 0) return false;		// it is not coming our way at all
		Vector3 ray = dir * max(dist, 1.0);
		double t, bs, bt;
		bool got = SweptSep(BladeBase(), BladeDir(), len, from, ray, t) <= gw;
		if (!got && back)
		{
			// the pommel leg keeps the frozen test: prevBase/prevTip are the main leg's, and the
			// second blade's own previous position is not stored. A wrong sweep is worse than none.
			Vector3 sep = UBQS_Data.SegST(level.Vec3Diff(from, Pommel()), -BladeDir() * len, ray, bs, bt);
			if (sep.Length() <= gw) { got = true; t = bt; }
		}
		if (UInt("ubqs_diag", 0) == 3) Console.Printf("SBX_HITSCAN t%d %s from %s -> %s", level.maptime,
			TicOrder(), sh.GetClassName(), got ? "STOPPED" : "missed");
		if (!got) return false;
		// and it has to be stopped IN FRONT of us, not caught on its way to something behind us
		if ((ray * t).Length() > toMe.Length() + owner.radius * 2.0) return false;
		Vector3 at = level.Vec3Offset(from, ray * t);
		BlockFx(at, -dir, sh, damage, level.maptime != lastBlockTic);
		lastBlockTic = level.maptime;
		return true;
	}

	// ---- ON CONTACT: a shot or a blast that reached you, tested against the blade -------------------
	// The sweep (Deflect) turns a shot BEFORE it arrives; this is the same decision made when it arrives,
	// exactly where RS_ShieldSawQ makes it (guard.zs AbsorbDamage, kinds 0 and 3), so nothing the sweep
	// misses by a tic -- a FastProjectile tracer covers 50 units a tic -- gets through a blade that is
	// really in its way. Width is ubqs_blade_width (+ the shot's own radius), the same reach as the
	// hitscan and melee block, so one setting is the whole block.
	//   a shot: its own path, from two tics of its travel behind where it touched you to a body width past
	//     it (the shield's numbers: back sp*2+8; forward 2 x your radius). Blocked, THE SHOT ITSELF goes
	//     back off the blade by the deflect's aim rule (BatBack) -- no copy, so nothing it does as it
	//     starts (Brutal Doom's trails, sounds, ACS) plays twice, and nothing explodes on you. The engine
	//     explodes a missile that touched something unless the thing it touched is +REFLECTIVE and
	//     +THRUREFLECT, in which case it flies on through (p_map.cpp PIT_CheckThing, right after the
	//     damage: the only test between DamageMobj and the explosion). So for that one moment you are
	//     both, and UBQS_PassThru puts your own two flags back the instant it is past (see there).
	//   a blast: from where it went off to your middle. A missile this blade already stopped on contact
	//     and that then went off on your box is stopped too (it is remembered for a second) -- only
	//     when the pass-through could not be set up (no UBQS_Memory), since a returned shot no longer
	//     goes off on you.
	Vector3 lineAt;							// where the last BladeOnLine crossed (no Vector3 out params)
	private bool BladeOnLine(Vector3 from, Vector3 ray, double w)
	{
		double len = BladeLen();
		if (len < 1.0 || ray.Length() < 0.001) return false;
		double t, bs, bt;
		bool got = SweptSep(BladeBase(), BladeDir(), len, from, ray, t) <= w;
		if (!got && back)
		{
			Vector3 sep = UBQS_Data.SegST(level.Vec3Diff(from, Pommel()), -BladeDir() * len, ray, bs, bt);
			if (sep.Length() <= w) { got = true; t = bt; }
		}
		if (got) lineAt = level.Vec3Offset(from, ray * t);
		return got;
	}

	private Array<Actor> stopped;			// missiles this blade stopped on contact, for their blast
	private Array<int> stoppedTic;
	bool ContactBlock(Actor inf, Actor src, int damage, int flags)
	{
		double gw = BladeWidth();
		if (gw <= 0.01 || !owner) return false;	// 0 = the old roll, which never touched a missile
		for (int k = stopped.Size() - 1; k >= 0; k--)
			if (!stopped[k] || level.maptime - stoppedTic[k] > 35) { stopped.Delete(k); stoppedTic.Delete(k); }
		Vector3 mid = (owner.pos.xy, owner.pos.z + owner.height * 0.5);
		if (flags & DMG_EXPLOSION)
		{
			if (stopped.Find(inf) < stopped.Size()) return true;
			Vector3 ray = level.Vec3Diff(inf.pos, mid);
			if (!BladeOnLine(inf.pos, ray, gw)) return false;
			Vector3 bk = -ray.Unit();
			BlockFx(lineAt, bk, src, damage, level.maptime != lastBlockTic, false);
			lastBlockTic = level.maptime;
			return true;
		}
		Vector3 v = inf.vel;
		double sp = v.Length();
		Vector3 u = sp > 0.001 ? v / sp : level.Vec3Diff(inf.pos, mid);
		if (sp <= 0.001) { if (u.Length() < 0.001) return false; u = u.Unit(); }
		double behind = sp * 2.0 + 8.0;
		Vector3 from = inf.pos - u * behind;
		bool onl = BladeOnLine(from, u * (behind + owner.radius * 2.0), gw + inf.radius);
		if (UInt("ubqs_diag", 0) == 3) Console.Printf("SBX_CONTACT t%d %s %s -> %s", level.maptime,
			TicOrder(), inf.GetClassName(), onl ? "RETURNED" : "hit");
		if (!onl) return false;
		UBQS_Memory.Note(UBQS_Memory.M_BLOCKED, src);
		Actor shooter = inf.target;
		batAt = lineAt; batAtSet = true;
		BatBack(inf, BladeDir());
		batAtSet = false;
		if (!UBQS_PassThru.Lend(owner, inf, lineAt, shooter))
		{
			// no pass-through: it goes off on your box (the old way), its blast already stopped
			stopped.Push(inf); stoppedTic.Push(level.maptime);
		}
		Rumble(0.8, 3);
		return true;
	}

	// ---- BURN: a blade pushed into a wall or the floor spits sparks and scorches it ----------------------
	private transient UBQS_Tracer burnTr;
	private void Burn(Vector3 base, Vector3 dir, double len)
	{
		// THE GATE FIRST. This allocated a tracer and ran a full Trace before testing its own 5-tic
		// cooldown -- two allocations and two traces a tic per saber, four fifths of them thrown away,
		// and the thrown blade does the same twice a tic. Nothing below the gate has a side effect, so
		// moving it up is a strict win.
		if (len < 4 || burnQuiet > 0 || !1 /* fixed: was ubqs_burn, never a setting */) return;
		// 2026-12-12 code read: burnQuiet is set only on a hit, so a blade in the open still made a new tracer every tic;
		// one is kept per saber (transient: a tracer is not saved, it is made again on first use after a load)
		if (!burnTr) burnTr = new("UBQS_Tracer");
		let tr = burnTr;
		Sector sec = level.PointInSector(base.xy);
		if (!tr.Trace(base, sec, dir, len, 0, 0xFFFFFFFF, true)) return;
		if (tr.Results.HitType == TRACE_HitNone || tr.Results.HitType == TRACE_HitActor) return;
		Vector3 at = tr.Results.HitPos;
		burnQuiet = 5;
		UBQS_Ping.At(owner, at, "ubqs/burn", 0.7);
		if (tr.Results.HitType != TRACE_HitWall) return;
		// the scorch, sprayed from a hair in front of the wall (the flash light's actor, parked there dark)
		if (!flash) flash = UBQS_Light(Actor.Spawn("UBQS_Light", at - dir * 4.0));
		if (!flash) return;
		flash.SetOrigin(at - dir * 4.0, false);
		flash.A_SprayDecal("UBQS_Burn", 16.0, (0, 0, 0), dir);
		UBQS_FX.Fx(at - dir * 1.5, 'UXEM', 1, 18, 0.14, 0.8, -1, 0.97);
	}

	// ---- CLASH: your two blades crossing -------------------------------------------------------------------
	// THE BLADES CROSSING, as at the end of Empire. FIRST CONTACT: Jedi Academy's blade-on-blade hit over an
	// electric crack, a white-hot starburst, a crack of light, sparks -- harder the faster they met. HELD
	// TOGETHER (a blade lock): a looping electric snarl, bursts and a flickering light every couple of tics, and a
	// fresh snap now and then -- until you pull them apart. Contact is entered at 3 units and left only past 7
	// (or after 4 tics apart), so a lock does not stutter in and out on a trembling hand.
	bool inLock;
	int guardUntil;
	Vector3 guardAt;
	int lockSince, lastTouch, nextSnap;
	Vector3 otherLastTip;
	double lastSide;
	bool sideOk;
	bool Guarding() { return !bOffhandWeapon && level.maptime <= guardUntil && 1 /* fixed: was ubqs_crossguard, never a setting */; }
	// THE CROSSING'S LIGHT (the owner, 10-01, Empire's carbon-freeze fight: "a nice flash of light to obscure
	// the geometry of the blades overlapping"): a hot white core where the beams pass through each other, in
	// a halo of both blades' colours -- two soft CombatFX glows that stay on while the blades are together,
	// steady (no flicker), swelling on the first hit and settling. Gone the moment they part.
	UBQS_FX lockCore, lockHalo;
	double glowPop;
	private void LockGlow(Vector3 at, int orgb)
	{
		if (!lockCore) lockCore = UBQS_FX.Fx(at, 'UXGL', 1, 1000, 0.2, 0.95, 0xFFFFFF);
		if (!lockHalo) lockHalo = UBQS_FX.Fx(at, 'UXGL', 1, 1000, 0.45, 0.5, UBQS_Data.Mix(UBQS_Data.Mix(RgbNow(), orgb, 0.5), 0xFFFFFF, 0.25));
		double k = 1.0 + glowPop;
		glowPop *= 0.8;
		if (lockCore)
		{
			lockCore.SetOrigin(at, true);
			lockCore.life = lockCore.total;
			lockCore.scale = (0.2, 0.2) * k;
			lockCore.roll = 0;
		}
		if (lockHalo)
		{
			lockHalo.SetOrigin(at, true);
			lockHalo.life = lockHalo.total;
			lockHalo.scale = (0.45, 0.45) * k;
			lockHalo.roll = 0;
		}
	}
	// ---- THE DUAL NODES' MOVES (Gun Bonsai VR, GBOVR_TREES.md 4.2 Dual) -------------------------------------
	// CROSS GUARD: a bolt back from where the X stopped something -- straight back the way it came at level 1, at
	// whoever sent it from level 2. The saber's own return bolt (UBQS_Bolt), paid to this saber.
	void CrossReturn(Actor from, Actor source)
	{
		crossBoltTic = level.maptime;
		Vector3 at = guardAt;
		Vector3 d = (0, 0, 0);
		if (uCross >= 2 && source && source != owner && source.health > 0)
			d = level.Vec3Diff(at, (source.pos.xy, source.pos.z + source.height * 0.55));
		else if (from && from.bMissile && from.vel.Length() > 0.01) d = -from.vel;
		else if (source) d = level.Vec3Diff(at, (source.pos.xy, source.pos.z + source.height * 0.55));
		if (d.Length() < 0.001) return;
		d = d.Unit();
		let b = UBQS_Bolt(Actor.Spawn("UBQS_Bolt", at));
		if (!b) return;
		b.target = owner;
		b.tracer = source;
		b.master = self;
		b.pierce = uPierce;
		b.rgb = RgbNow();
		b.vel = d * b.Speed;
		b.angle = VectorAngle(d.x, d.y);
		b.pitch = -asin(clamp(d.z, -1.0, 1.0));
		UBQS_Upg.Touch("crossguard", owner, source);
	}
	// CROSS GUARD 3: the X opened shoves what stands in front of you (90 degrees, 3 m)
	void GuardPush()
	{
		if (!owner) return;
		double r = 3.0 * 34.0;
		let it = BlockThingsIterator.Create(owner, r);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || !mo.bShootable || mo.health <= 0 || !mo.bIsMonster || mo.bFriendly) continue;
			if (owner.Distance2D(mo) > r + mo.radius || abs(DeltaAngle(owner.angle, owner.AngleTo(mo))) > 45.0) continue;
			if (!mo.bDontThrust) mo.Thrust(12.0 * clamp(100.0 / max(mo.mass, 1.0), 0.1, 1.5), owner.AngleTo(mo));
			mo.TriggerPainChance('Melee', true);
		}
		owner.A_StartSound(UBQS_Font.Clash(), CHAN_AUTO, 0, 1.0 /* fixed: was ubqs_vol_clash, never a setting */);
	}
	// CLASH: the blades brought together release a shockwave round you; what stands in it staggers (Gun Bonsai VR's
	// stagger, by name)
	void ClashWave()
	{
		if (!owner) return;
		double r = UBQS_Upg.Num("Clash.radius", uClash, 3.0) * 34.0;
		int st = int(UBQS_Upg.Num("Clash.stagger", uClash, 20));
		let svc = UBQS_Upg.Svc();
		let it = BlockThingsIterator.Create(owner, r);
		int n = 0;
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || !mo.bShootable || mo.health <= 0 || !mo.bIsMonster || mo.bFriendly) continue;
			if (owner.Distance2D(mo) > r + mo.radius) continue;
			if (!mo.bDontThrust) mo.Thrust(6.0 * clamp(100.0 / max(mo.mass, 1.0), 0.1, 1.5), owner.AngleTo(mo));
			if (svc) svc.GetInt("stagger", "", st, 0, mo); else mo.TriggerPainChance('Melee', true);
			UBQS_Upg.Touch("clash", owner, mo);
			n++;
		}
		if (UInt("ubqs_diag", 0) == 1) Console.Printf("ubqs clash wave: %d staggered within %.0f", n, r);
	}

	private void LockGlowOff()
	{
		if (lockCore) lockCore.Destroy();
		if (lockHalo) lockHalo.Destroy();
		lockCore = null;
		lockHalo = null;
	}
	private void EndLock()
	{
		LockGlowOff();
		if (!inLock) return;
		if (uCross >= 3) GuardPush();   // CROSS GUARD 3: opening the X shoves
		inLock = false;
		owner.A_StopSound(22);
	}
	private void Clash(Vector3 base, Vector3 dir, double len)
	{
		let o = Other();
		if (!o || len < 4) { EndLock(); sideOk = false; return; }
		Vector3 ob = o.BladeBase(), od = o.BladeDir();
		double ol = o.BladeLen();
		if (ol < 4) { EndLock(); sideOk = false; return; }
		Vector3 otip = ob + od * ol;
		double rel = (lastOk ? ((otip - otherLastTip) - ((base + dir * len) - lastTip)).Length() : 0.0);
		otherLastTip = otip;
		// CONTACT, the same whichever blade is on top and at any angle (the owner, 10-01: only one + sparked).
		// Blades are a few units thick and the hand's pose is a tic old, so contact is generous -- and a blade
		// that went clean THROUGH the other between two tics (the side it is on flipped) counted as a hit too.
		Vector3 sep = UBQS_Data.SegVec(level.Vec3Diff(ob, base), dir * len, od * ol);
		double gap = sep.Length();
		Vector3 n = dir cross od;
		double side = 0;
		bool crossed = false;
		if (n.Length() > 0.15)
		{
			side = sep dot (n / n.Length());
			crossed = sideOk && gap < 14.0 && abs(lastSide) < 14.0 && ((side > 0) != (lastSide > 0));
		}
		lastSide = side;
		sideOk = n.Length() > 0.15;
		// NOT AT THE HANDLES (the owner, 10-01: "handles are still giving me some shit"): a touch whose nearest
		// point is within a hand's breadth of either emitter is the hilts bumping, not the beams crossing
		double sa, sb;
		UBQS_Data.SegST(level.Vec3Diff(ob, base), dir * len, od * ol, sa, sb);
		// ...and only when BOTH are down at their emitters (the owner, 10-01: with either one, the bottom third
		// of the blade went inert). One beam's base across the other's blade is a real crossing.
		// both tunable in game (the owner, 10-01): ubqs_contact, how close the beams must come; ubqs_contact_hilt,
		// the dead zone up from the emitters where hilts bumping is ignored
		double hz = 0.75 /* fixed: was ubqs_contact_hilt, never a setting */, cz = 3.5 /* fixed: was ubqs_contact, never a setting */;
		bool nearHilt = sa * len < hz && sb * ol < hz;
		// ubqs_lock_stick: contact is ENTERED at ubqs_contact and left only past this much of it. THIS
		// multiplier, not ubqs_contact, is what stops a lock stuttering in and out on a trembling hand, and it
		// is the only number that helps if he reports flickering locks. Floored at 1 in code. It is a `user`
		// cvar to sit with ubqs_contact and ubqs_contact_hilt, which are user today and reach the cross guard
		// the same way: the whole contact family is kept together rather than split down the middle.
		double stick = max(1.7 /* fixed: was ubqs_lock_stick, never a setting */, 1.0);
		bool touching = !nearHilt && (crossed || gap <= (inLock ? cz * stick : cz));
		// == 1, NOT nonzero. ubqs_diag 2 is the glow telemetry overlay, and selecting it was also printing this
		// line every tic a blade lock was held. Fixed before ubqs_diag gets a menu row.
		if (UInt("ubqs_diag", 0) == 1) Console.Printf("ubqs clash gap %.1f side %.1f %s", gap, side, touching ? "HIT" : "");
		if (!touching)
		{
			LockGlowOff();
			if (inLock && level.maptime - lastTouch > 4) EndLock();
			return;
		}
		lastTouch = level.maptime;
		// WHERE THEY CROSS: halfway between the two blades' nearest points -- the crossing itself, wherever
		// along the blades it is (it was the point on this blade nearest the OTHER blade's middle, which
		// put the effect down at the hilts -- the owner, 10-01)
		Vector3 at = ((base + dir * (len * sa)) + (ob + od * (ol * sb))) * 0.5;
		// THE CROSS GUARD: blades held crossed, an X or a +, are a wall (ModifyDamage below)
		guardUntil = level.maptime + 2;
		guardAt = at;
		// ubqs_vol_clash scales the whole crossing together: the clash, the crack layered under it, and the
		// looping snarl with its swell. ubqs_clash_fx scales its sparks AND its flashes together (0 = none) --
		// including UBQS_ClashFlash.Burst and the lock's UXLT pulse, which are the most visible parts of a
		// clash, so "off" actually means off. One knob instead of six, and the cheapest way to trade spectacle
		// for frames. ubqs_haptic_clash buzzes on contact and keeps buzzing while the lock is held.
		// EVERY random[]/frandom[] CALL BELOW STAYS IN THE SHIPPED ORDER, drawn before the guard that might
		// skip the thing it feeds. The gating cvars are userinfo read off the owner, so every machine already
		// computes the same answer, but keeping the stream byte-identical costs nothing and removes the
		// question entirely.
		double vcl = 1.0 /* fixed: was ubqs_vol_clash, never a setting */;
		double cfx = clamp(1.0 /* fixed: was ubqs_clash_fx, never a setting */, 0.0, 3.0);
		bool buzzk = true;   // the clash always buzzes; ubqs_haptics is the one switch (its own gate is in Rumble)
		if (!inLock)
		{
			inLock = true;
			lockSince = level.maptime;
			UpgRefresh();
			if (uClash > 0) ClashWave();   // CLASH (Gun Bonsai VR): the lock's shockwave
			nextSnap = level.maptime + random[UBQSFx](10, 18);
			double hard = clamp(rel / 12.0, 0.6, 1.6);
			owner.A_StartSound(UBQS_Font.Clash(), CHAN_AUTO, 0, 1.0 * vcl);
			owner.A_StartSound("ubqs/crack", CHAN_AUTO, 0, clamp(0.5 + hard * 0.3, 0.6, 1.0) * vcl);
			owner.A_StartSound(UBQS_Font.Lock(), 22, CHANF_LOOPING, 0.3 * vcl);
			if (cfx > 0.01)
			{
				UBQS_ClashFlash.Burst(at, hard * cfx);
				UBQS_Data.Sparks(at, (0, 0, 1), 0xFFFFFF, int(14 * hard * cfx));
				UBQS_Data.Sparks(at, (0, 0, 1), RgbNow(), int(6 * cfx));
				FlashAt(at, (80 + 30 * hard) * cfx, 4);
			}
			glowPop = 0.8 + 0.4 * hard;
			LockGlow(at, o.RgbNow());
			// the clash KNOCKS TWICE (pick 3), and the lock's buzz below waits for it to finish, or its every-
			// other-tic pulses would fill the gap and make it one long buzz again
			if (buzzk) { Rumble(0.9, KNOCK_TICS, true); knockQuiet = level.maptime + KNOCK_TICS; }
			return;
		}
		LockGlow(at, o.RgbNow());
		// THE LOCK: the snarl swells in as they stay together
		owner.A_SoundVolume(22, (0.3 + clamp((level.maptime - lockSince) / 10.0, 0.0, 1.0) * 0.6) * vcl);
		if ((level.maptime & 1) == 0)
		{
			double lsc = frandom[UBQSFx](0.2, 0.32);
			if (cfx > 0.01) UBQS_FX.Fx(at, 'UXLT', 4, 1, lsc, 0.9);   // 17.5 a second
			bool spark = random[UBQSFx](0, 3) == 0;
			if (cfx > 0.01 && spark) UBQS_Data.Sparks(at, (0, 0, 1), 0xFFFFFF, int(4 * cfx));
			double lrad = frandom[UBQSFx](50, 96);
			if (cfx > 0.01) FlashAt(at, lrad * cfx, 2);
			if (buzzk && level.maptime >= knockQuiet) Rumble(1.2, 3);
		}
		if (level.maptime >= nextSnap)
		{
			nextSnap = level.maptime + random[UBQSFx](9, 20);
			owner.A_StartSound(UBQS_Font.Clash(), CHAN_AUTO, 0, 0.55 * vcl);
			owner.A_StartSound("ubqs/crack", CHAN_AUTO, 0, 0.5 * vcl);
			if (cfx > 0.01)
			{
				UBQS_ClashFlash.Burst(at, 1.0 * cfx);
				UBQS_Data.Sparks(at, (0, 0, 1), 0xFFFFFF, int(8 * cfx));
			}
		}
		// a hard knock while locked is a fresh clash
		if (rel > 14.0) { inLock = false; owner.A_StopSound(22); }
	}
}


// the clash starburst (UBQS_FX's UXST sprite); a holder for Burst only (the old actor of its own is gone, 11-10)
class UBQS_ClashFlash play
{
	static void Burst(Vector3 at, double size)
	{
		UBQS_FX.Fx(at, 'UXST', 1, 7, 0.09 * size, 1.0, -1, 1.0 + 0.1 * size);
	}
}
