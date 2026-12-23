// RSQ Optimization -- MONSTER ROUNDS (rsqgo_rounds, rsqgo_rounds_hitscans). Gore/README.md "Monster Rounds".
//
// WHAT IT TAKES. Brutal Doom's and XMVE's monsters do not fire hitscans: their bullets are real projectiles, BD's
// Tracer family (FastProjectile, radius 2, 50 to 100 units a tic). FastProjectile.Tick moves one in steps smaller than
// its radius, so a BD bullet makes 32 to 64 TryMove calls a tic, in script, on Quest's interpreter. A ROUND is a
// stand-in that flies the same line with ONE wall trace and ONE blockmap look a tic, and gives the shot back to Brutal
// Doom's own bullet the tic before anything could stop it. The hit itself is always BD's: the real bullet is spawned
// where the round is, with its velocity, shooter and pointers, and the engine moves it the last stretch, so what it
// hits, its damage, blood, puff, decal and death states are exactly Brutal Doom's.
//
// WHEN IT GIVES THE SHOT BACK (HandBack), before moving each tic:
//   - the wall trace along this tic's flight (plus a margin) meets a wall, a floor, a ceiling, the sky or a portal
//     (lines that block projectiles count as walls: ML_BLOCKEVERYTHING, ML_BLOCKPROJECTILE);
//   - the flight's box, grown by the bullet's own size, touches any SOLID or SHOOTABLE thing but its shooter
//     (BlockThingsIterator over the blocks the flight crosses; a thing it would pass through, a ghost, a species it
//     ignores, still hands back: early is always safe, the real bullet decides);
//   - it would cross a line a projectile triggers by crossing (SPAC_PCross / SPAC_AnyCross with a special; most maps
//     have none, so this is an empty list; kept up to date a few lines a tic, RdRescanCross);
//   - it would come within rsqgo_rounds_near of a player. Everything the series does to a monster's bullet near you
//     (ShieldSaw's sweep, Melee's swat and Hadouken, Distance Grab) learns of a bullet when it is SPAWNED, so near you
//     it is Brutal Doom's bullet, born in time for them (their reaches are all under 400). With Rounds Near You
//     (rsqgo_rounds_close, 2026-12-12) only near a player who could block one NOW (RdGuardOf: the ShieldSaw out or
//     mounted to block, a free fist or the Guard up, a glove, a saber, a thing held in a Distance Grab hand, any net
//     game); near anyone else the round flies on until it would touch them, and BD's bullet hits from there;
//   - slow motion is on anywhere (RSQSM_Service "scale" under 1000), or the switch went off: RSQ SlowMo slows Brutal
//     Doom's bullets itself, so it gets them.
//
// THE FIRST TIC. MonsterTracer's Spawn state adds ThrustThingZ(0, random(-8, 8), 0, 1) (vel.z += r / 4) at the end of
// its first tic (MarineTracer's two shotgun kinds: 9); a round does the same at the same moment, and a bullet handed
// back after it starts at Spawn2 so the thrust is never doubled.
//
// HITSCANS (rsqgo_rounds_hitscans). The few monster hitscans left (BD's vanilla-variant monsters' A_PosAttack and
// friends, other mods' A_CustomBulletAttack) become rounds that fly at rsqgo_rounds_hitscan_speed, as Agent_Ash and
// jekyllgrim's NoMoreHitscans (MIT) does (WorldHitscanPreFired returning true cancels the trace). Where a round would
// hit, the shooter fires the SAME hitscan again, unchanged (start point, angle, pitch, damage, type, puff, range; the start
// is the original one, absolute, even if the shooter has moved since): every
// puff, decal, blood spray and damage rule is the engine's own, and every handler that reads monster hitscans
// (ShieldSaw's guard, Melee's swat, Score) sees an ordinary hitscan from the shooter. Step off its line before it
// arrives and you are not on it when it fires. Not converted: melee (LAF_ISMELEEATTACK, or a reach of 128 or less), a
// player's shots, test traces (no damage, LAF_NOINTERACT), absolute-position attacks, and anything while the world is
// slowed (RSQ SlowMo's own dodgeable rounds take those).
//
// Taken over by NAME (BD and XMVE are never linked; ZScript compiles first): only the Tracer kinds whose Spawn and
// Spawn2 states are plain TRAC A frames, checked against brutal22test6 Tracers.dec and XMVE METracers.txt. Kinds that
// spawn trails or play sounds in flight (MastermindTracer, ZombieSniperProjectile) or change flags mid-flight
// (MonsterRiot*) stay Brutal Doom's. The look is BD's MODELDEF for the class (MODELDEF.rounds).

class RSQGO_Round : Actor
{
	// the kind of round (RSQGO_Manager.RD_*): which Brutal Doom bullet it stands in for
	Class<Actor> bd;            // Brutal Doom's own bullet, spawned at the hand-back (null: a converted hitscan)
	int age;                    // tics flown
	int jitter;                 // MonsterTracer's first-tic ThrustThingZ range (8 or 9), 0 none
	// a converted hitscan: the original attack, fired again by its shooter where the round would hit
	int hsDmg, hsFlags;
	double hsAngle, hsPitch, hsDist, hsZ, hsFwd, hsSide;
	Vector3 hsFrom;             // where the original trace started (absolute): the refire starts there, not where the shooter is now
	Name hsType;
	Class<Actor> hsPuff;
	double hsFlown;
	transient RSQGO_Manager mgr;

	Default
	{
		// BD's Tracer: radius 2, height 2, RenderStyle Add, alpha 0.9, scale 0.15, +FORCEXYBILLBOARD (Tracers.dec)
		Radius 2;
		Height 2;
		RenderStyle "Add";
		Alpha 0.9;
		Scale 0.15;
		+NOBLOCKMAP
		+NOGRAVITY
		+NOCLIP
		+DROPOFF
		+NOTELEPORT
		+FORCEXYBILLBOARD
		+RANDOMIZE
		+DONTSPLASH
		+NOTONAUTOMAP
	}
	States
	{
	Spawn:
		TRAC A 1 BRIGHT;
		Loop;
	}

	override void BeginPlay()
	{
		Super.BeginPlay();
		// CheckReplacement named the Brutal Doom bullet this spawn replaces, in the same call (RSQGO_Manager.RdTake)
		mgr = RSQGO_Manager.RdGet();
		if (mgr && mgr.rdPending)
		{
			bd = mgr.rdPending;
			jitter = mgr.rdPendingJitter;
			mgr.rdPending = null;
			// fix (owner 2026-12-07: "every time an enemy fires a vertical tracer appears on them, or gets stuck in a wall
			// until i walk into it"): the engine sizes a missile's velocity by the SPAWNED actor's Speed, not the class it
			// asked for (QZD 17.3 p_mobj.cpp P_SpawnMissileXYZ: th = Spawn(type, ALLOW_REPLACE); speed = th->Speed), and
			// that is the path of A_CustomMissile with no aim flags, which nearly every BD and XMVE monster uses. A round's
			// Speed was Actor's 0: the bullet left at speed 0, the round handed it straight back, and BD's bullet sat at the
			// muzzle (its first-tic ThrustThingZ pushing it straight up or down) until something walked into it. BeginPlay
			// runs inside Spawn, before that read, so the round takes BD's own speed here.
			if (bd) Speed = GetDefaultByType(bd).Speed;
		}
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		ClearInterpolation();
		if (!mgr) mgr = RSQGO_Manager.RdGet();
		Vector3 v = vel;
		double len = v.Length();
		if (!mgr || !mgr.RdLive(bd == null) || len < 0.001) { HandBack(); return; }
		if (bd && mgr.RdNearPlayer(pos + v)) { HandBack(); return; }
		if (mgr.RdBlocked(self, v, len)) { HandBack(); return; }
		if (!bd)
		{
			hsFlown += len;
			if (hsFlown > hsDist) { Destroy(); return; }    // out of the hitscan's range: it would have hit nothing
		}
		SetOrigin(pos + v, true);
		age++;
		// MonsterTracer: the end of its first tic is TNT1 A 0 ThrustThingZ(0, random(-8, 8), 0, 1)
		if (jitter > 0 && age == 1) vel.z += random(-jitter, jitter) / 4.0;
	}

	// Brutal Doom's bullet takes over here, this tic; a converted hitscan is fired by its shooter
	void HandBack()
	{
		if (bd)
		{
			let m = Actor.Spawn(bd, pos, NO_REPLACE);
			if (m)
			{
				m.target = target;
				m.tracer = tracer;
				m.master = master;
				m.bFRIENDLY = bFRIENDLY;
				m.FriendPlayer = FriendPlayer;
				m.angle = angle;
				m.pitch = pitch;
				m.roll = roll;
				m.vel = vel;
				m.Prev = Prev;
				// 2026-12-12 code read: RSQ Monsters' tier shot rules (RS_BDTier Shot: Blue speed, Purple / FireBlu twins,
				// Cyan / Gray tints, Green / Blue / Yellow impacts) are applied once, to the shot as it is spawned, and mark
				// it RS_BDShotMark. A round marked that way hands its mark (the item itself: its impact kind goes along)
				// and its tint to BD's bullet, so the hand-back does not apply them a second time 448 units out. Looked
				// up by name: Monsters is a separate pk3. The bullet's own spawn event comes on its first tic, after this.
				if (mgr)
				{
					let mk = mgr.RdShotMark(self);
					if (mk)
					{
						m.AddInventory(mk);
						m.Translation = Translation;
					}
				}
				// the first-tic thrust is done: go on from Spawn2 as BD's bullet would be by now
				if (jitter > 0 && age >= 1)
				{
					State s2 = m.FindState("Spawn2");
					if (s2) m.SetState(s2);
				}
				if (mgr)
				{
					mgr.rdStatBack++;
					if (age < 3) mgr.rdWinWasted++;  // under 3 tics flown it saved less than its own spawn cost (RdTake)
				}
			}
		}
		else if (target && mgr && hsFlown <= hsDist)
		{
			mgr.rdRefire = true;
			// fix (owner 2026-12-07: a monster's converted hitscan came from wherever it had walked to by the time the round
			// arrived): fired again from the ORIGINAL start point, absolutely (LAF_ABSPOSITION: offsetz / offsetforward /
			// offsetside are z / x / y, as RSQ_PlayerRound's refire in BD22 VR), on the original angle and pitch. The start
			// point already holds AttackZ and LAF_OVERRIDEZ (WorldHitscanPreFired), so that flag goes, as BD22 VR's does.
			target.LineAttack(hsAngle, hsDist, hsPitch, hsDmg, hsType, hsPuff, (hsFlags & ~LAF_OVERRIDEZ) | LAF_ABSPOSITION, null,
				hsFrom.z, hsFrom.x, hsFrom.y);
			mgr.rdRefire = false;
			mgr.rdStatFired++;
		}
		Destroy();
	}
}

// BD's MODELDEF draws its tracers as Tracer.md3 (MODELDEF.rounds): the common size, and MarineStrongTracer's smaller one.
// MarineShotgunTracer, QuadTracer and QuadSingeTracer have no model in BD and draw their TRAC sprite: RSQGO_Round.
class RSQGO_RoundM  : RSQGO_Round {}
class RSQGO_RoundMS : RSQGO_Round {}

// one reused wall trace for every round (geometry only; things are looked up in the blockmap)
class RSQGO_RoundTrace : LineTracer
{
	override ETraceStatus TraceCallback() { return TRACE_Stop; }
}

extend class RSQGO_Manager
{
	enum ERdKind { RD_NONE, RD_MODEL, RD_MODEL_SMALL, RD_SPRITE };

	// the Brutal Doom bullet the round being spawned stands in for (CheckReplacement -> RSQGO_Round.BeginPlay, one call)
	transient Class<Actor> rdPending;
	transient int rdPendingJitter;
	transient bool rdRefire;                // a converted hitscan being fired again: let it through
	transient Map<Name, int> rdKinds;       // BD class name -> kind | jitter << 8
	transient bool rdBuilt;
	transient int rdTic, rdVal;             // once a tic: bit 1 rounds on, bit 2 hitscans on, bit 4 slowed
	transient Service rdSlow;
	transient bool rdSlowLooked;
	transient RSQGO_RoundTrace rdTrace;
	transient Array<Line> rdCross;          // lines a projectile triggers by crossing
	transient bool rdCrossBuilt;
	transient Map<int, int> rdCrossHas;     // their line indices (RdRescanCross)
	transient int rdCrossScan;              // the next line RdRescanCross looks at
	transient double rdNear;
	transient Vector3 rdEye[MAXPLAYERS];
	transient bool rdEyeOn[MAXPLAYERS];
	transient bool rdGuard[MAXPLAYERS];     // this tic: this player could block, swat or catch a bullet (RdGuardOf)
	transient int rdStatNear;               // rounds that flew inside Hand Back Distance (no blocker ready there)
	transient int rdStatTaken, rdStatBack, rdStatFired, rdStatHs, rdStatLeft;
	// THINNING. A round costs one spawn more than Brutal Doom's bullet alone (its own, then BD's at the hand-back) and
	// saves about 14 us for every tic it flies (rig, 2026-12-03: 0.003 against 0.017 ms a tic), so one handed back in
	// under 3 tics -- fired near a player, or at something close -- costs more than it saved. CheckReplacement cannot see
	// where a bullet is fired from, so the rounds keep the score: every 35 tics, if most rounds taken in the last window
	// went back that soon (a close fight), only every 8th bullet is taken in the next one (enough to notice when the
	// fight moves away again).
	transient int rdWinTic, rdWinTaken, rdWinWasted, rdThin, rdSeq;

	static RSQGO_Manager RdGet() { return RSQGO_Manager(EventHandler.Find("RSQGO_Manager")); }

	// RSQ Monsters' shot mark on a round (RSQGO_Round.HandBack), or null; the class by name, once (Monsters may not load)
	transient Class<Inventory> rdMarkCls;
	transient bool rdMarkLooked;
	Inventory RdShotMark(Actor r)
	{
		if (!rdMarkLooked)
		{
			rdMarkLooked = true;
			Name mn = 'RS_BDShotMark';      // a String, not a literal: a literal would be resolved at compile time
			Class<Inventory> mc = mn;
			rdMarkCls = mc;
		}
		return rdMarkCls ? r.FindInventory(rdMarkCls) : null;
	}

	// The kinds, checked against brutal22test6 Tracers.dec and XMVE METracers.txt (2026-12-03). A name not loaded is
	// skipped; a jitter kind whose class has no Spawn2 (another mod's same-named class) is skipped too.
	private void RdBuild()
	{
		rdBuilt = true;
		static const Name names[] = {
			'MonsterTracer', 'ZombieManTracer', 'ZombieManTracer_SlaughterFest', 'ShotgunguyTracer',
			'ShotgunguyTracer_SlaughterFest', 'MonsterMinigunTracer', 'MonsterMinigunTracer_SlaughterFest', 'MarineTracer',
			'MarineStrongTracer', 'MarineShotgunTracer', 'QuadTracer', 'QuadSingeTracer' };
		static const int kinds[] = {
			RD_MODEL, RD_MODEL, RD_MODEL, RD_MODEL,
			RD_MODEL, RD_MODEL, RD_MODEL, RD_MODEL,
			RD_MODEL_SMALL, RD_SPRITE, RD_SPRITE, RD_SPRITE };
		static const int jitters[] = { 8, 8, 8, 8, 8, 0, 0, 0, 9, 9, 8, 8 };
		for (int i = 0; i < names.Size(); i++)
		{
			Class<Actor> c = names[i];
			if (!c) continue;
			if (jitters[i] > 0 && !GetDefaultByType(c).FindState("Spawn2")) continue;
			rdKinds.Insert(names[i], kinds[i] | (jitters[i] << 8));
		}
	}

	// CheckReplacement's ask: 0 not a round kind; 1 taken (e.Replacement set); 2 a round kind left as Brutal Doom's now
	int RdTake(ReplaceEvent e, Name rn)
	{
		if (!rdBuilt) RdBuild();
		int k;
		bool has;
		[k, has] = rdKinds.CheckValue(rn);
		if (!has) return 0;
		if ((RdSwitches() & 5) != 1) return 2;   // rounds off, or the world slowed
		if (level.maptime >= rdWinTic)
		{
			rdThin = (rdWinTaken >= 4 && rdWinWasted * 2 > rdWinTaken) ? 8 : 1;
			rdWinTic = level.maptime + 35;
			rdWinTaken = rdWinWasted = 0;
		}
		if (rdThin > 1 && (rdSeq++ % rdThin) != 0) { rdStatLeft++; return 2; }
		rdWinTaken++;
		switch (k & 0xFF)
		{
			case RD_MODEL:       e.Replacement = 'RSQGO_RoundM'; break;
			case RD_MODEL_SMALL: e.Replacement = 'RSQGO_RoundMS'; break;
			default:             e.Replacement = 'RSQGO_Round'; break;
		}
		rdPending = e.Replacee;
		rdPendingJitter = k >> 8;
		rdStatTaken++;
		return 1;
	}

	int RdSwitches()
	{
		if (rdTic != level.maptime + 1)
		{
			rdTic = level.maptime + 1;
			rdVal = (rsqgo_rounds ? 1 : 0) | (rsqgo_rounds_hitscans ? 2 : 0) | (RdSlowed() ? 4 : 0);
			rdNear = max(0, rsqgo_rounds_near);
			bool nearOn = rsqgo_rounds_close && (rdVal & 1) != 0;
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				rdEyeOn[i] = playeringame[i] && players[i].mo;
				if (rdEyeOn[i]) rdEye[i] = players[i].mo.pos + (0, 0, players[i].mo.height * 0.5);
				rdGuard[i] = rdEyeOn[i] && (!nearOn || RdGuardOf(i));
			}
			if (rdCrossBuilt) RdRescanCross();
		}
		return rdVal;
	}

	// RSQ SlowMo slows Brutal Doom's bullets itself and turns hitscans into its own rounds: while anything is slowed,
	// both are left to it. Asked once a tic, by service name (SlowMo is a separate pk3).
	private bool RdSlowed()
	{
		if (!rdSlowLooked)
		{
			rdSlowLooked = true;
			let it = ServiceIterator.Find("RSQSM_Service");
			rdSlow = it.Next();
		}
		return rdSlow && rdSlow.GetInt("scale") < 1000;
	}

	// a round goes on flying this tic: its own switch on and nothing slowed
	bool RdLive(bool hitscan)
	{
		int s = RdSwitches();
		if (s & 4) return false;
		return hitscan ? (s & 2) != 0 : (s & 1) != 0;
	}

	bool RdNearPlayer(Vector3 at)
	{
		double n2 = rdNear * rdNear;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!rdEyeOn[i]) continue;
			Vector3 d = at - rdEye[i];
			if (d dot d >= n2) continue;
			if (rdGuard[i]) return true;
			rdStatNear++;
		}
		return false;
	}

	// ---- ROUNDS NEAR YOU (rsqgo_rounds_close, 2026-12-12; owner: "keep ShieldSaw, Melee and Distance Grab blocking,
	// catching and swatting exactly working"). Everything in the series that acts on a monster's bullet near you lists it
	// when it SPAWNS (WorldThingSpawned, a bMISSILE test): ShieldSaw's sweep (SSQ_Handler.mMissiles, only while the plate
	// is in the hand or mounted to block: guard.zs Plate), Melee's swat, Hadouken, catch and the Guard's reflect
	// (RSQML_Gloves.missiles, only from a hand that is a fist: gloves.zs FistIn / IsFist, or the Guard up), Distance
	// Grab's held body shield (RSQDG_Hold.flying, only while a hand holds something: hold.zs ShieldTick). A round is
	// none of those. So near a player who could do any of them THIS tic the round still gives the shot back at Hand Back
	// Distance, as before; near a player who could not, it flies on, and the round's own contact test (RdBlocked: the
	// player is SOLID and SHOOTABLE) hands it back the tic before it touches them, so every hit is still BD's bullet,
	// and ShieldSaw's block on contact (AbsorbDamage) still sees BD's bullet as the inflictor. A blocker made ready while
	// a round is near (the shield drawn, a hand emptied) takes it back on the very next tic: the shield's draw and a grab's
	// pull take longer than that. Each mod is asked BY NAME only (none is linked; none of their code is changed):
	//   ShieldSaw: owns SSQ_ShieldSaw, ssq_guard on, and the shield in a hand (or on the way to one) or ssq_guard_stowed on
	//   Melee: either hand empty, a glove (SPO_Glove* / RSQ_Glove*), Doom's Fist, Brutal Doom's fists (Melee_Attacks and
	//     what derives from or replaces it) or BD22 VR's free hand (RSQ_Hands on its free-hand layer 2200, open or
	//     closed: a fist closes in a tic) while rsqml_on (Real Melee) is on, or RSQML_Service "guard" above 0
	//   a saber in a hand (UBQS_Saber*): its blade is not read here, so it counts as ready
	//   Distance Grab: RSQDG_ThrowService "hold.full" for either hand (it answers for the console player only, so a net
	//     game counts every player as ready: no machine can disagree)
	// Off: every bullet near any player is BD's own, as before.
	transient Class<Inventory> rgSaw;
	transient Class<Actor> rgBDFist;
	transient bool rgLooked, rgMelee;
	transient Service rgMeleeSvc, rgGrabSvc;
	transient CVar rgCvGuard, rgCvStowed, rgCvBDFists;

	private void RgLook()
	{
		rgLooked = true;
		String n = "SSQ_ShieldSaw";     // Strings, not literals: none of these mods is linked
		rgSaw = n;
		n = "Melee_Attacks";
		rgBDFist = n;
		n = "RSQML_Gloves";
		Class<Object> mc = n;
		rgMelee = mc != null;
		let it = ServiceIterator.Find("RSQML_Service");
		rgMeleeSvc = it.Next();
		it = ServiceIterator.Find("RSQDG_ThrowService");
		rgGrabSvc = it.Next();
		rgCvGuard = RSQGO_CvKeep.Find("ssq_guard");
		rgCvStowed = RSQGO_CvKeep.Find("ssq_guard_stowed");
		rgCvBDFists = RSQGO_CvKeep.Find("rsqml_on");   // RSQ Melee's Real Melee (rsqml_bdfists went 2026-12-15)
	}

	bool RdGuardOf(int pn)
	{
		if (multiplayer) return true;
		let p = players[pn];
		let mo = p.mo;
		if (!mo || mo.health <= 0) return true;
		if (!rgLooked) RgLook();
		// ShieldSaw
		if (rgSaw && (!rgCvGuard || rgCvGuard.GetInt() != 0))
		{
			let saw = mo.FindInventory(rgSaw);
			if (saw)
			{
				if (p.OffhandWeapon == saw || p.ReadyWeapon == saw || p.PendingWeapon == saw) return true;
				if (rgCvStowed && rgCvStowed.GetInt() != 0) return true;
			}
		}
		// Melee (and a saber, whoever owns it)
		for (int h = 0; h < 2; h++)
		{
			Weapon w = h == 0 ? p.ReadyWeapon : p.OffhandWeapon;
			if (w)
			{
				String wn = w.GetClassName();
				if (wn.Left(10) ~== "UBQS_Saber") return true;
			}
			if (rgMelee && RgFist(p, w)) return true;
		}
		if (rgMelee && rgMeleeSvc && rgMeleeSvc.GetInt("guard", "", 0, 0, mo) > 0) return true;
		// Distance Grab
		if (rgGrabSvc && (rgGrabSvc.GetInt("hold.full", "", 0, 0, mo) > 0 || rgGrabSvc.GetInt("hold.full", "", 1, 0, mo) > 0)) return true;
		return false;
	}

	// RSQ Melee's own test of a fist (gloves.zs IsFist), read by name; where it cannot be read exactly, a yes
	private bool RgFist(PlayerInfo p, Weapon w)
	{
		if (!w) return true;
		String n = w.GetClassName();
		if (n.Left(9) ~== "SPO_Glove" || n.Left(9) ~== "RSQ_Glove" || w is "Fist") return true;
		bool bdf = !rgCvBDFists || rgCvBDFists.GetInt() != 0;
		if (n ~== "RSQ_Hands")
		{
			if (!bdf) return false;
			let psp = p.FindPSprite(2200);      // BD22 VR's free-hand layer (Melee's BD22_FREEHAND)
			return psp && psp.Caller == w;
		}
		if (!rgBDFist || !bdf) return false;
		// Melee_Attacks, anything made from it, or a weapon put in its place (followed as Melee's IsBDFistClass does)
		Class<Actor> c = w.GetClass();
		for (int d = 0; c && d <= 4; d++)
		{
			if (c is rgBDFist) return true;
			Class<Actor> r = Actor.GetReplacee(c);
			if (!r || r == c) break;
			c = r;
		}
		return false;
	}

	// Could anything stop this round within this tic's flight? Early is safe (BD's bullet decides); late is not.
	bool RdBlocked(RSQGO_Round r, Vector3 v, double len)
	{
		// ---- walls, floors, ceilings, sky, portals: one trace from the bullet's middle, a few units past the flight
		if (!rdTrace) rdTrace = new("RSQGO_RoundTrace");
		Vector3 dir = v / len;
		Vector3 mid = r.pos + (0, 0, r.height * 0.5);
		if (rdTrace.Trace(mid, r.CurSector, dir, len + r.radius * 2 + 2, TRACE_HitSky | TRACE_ReportPortals,
			Line.ML_BLOCKEVERYTHING | Line.ML_BLOCKPROJECTILE, true)) return true;
		// the bullet's own height above and below its middle: a floor or ceiling it would graze this tic
		double zlo = min(r.pos.z, r.pos.z + v.z), zhi = max(r.pos.z, r.pos.z + v.z) + r.height;
		if (zlo <= r.floorz + 1 || zhi >= r.ceilingz - 1) return true;

		// ---- things: the flight's box grown by the bullet's size, over the blocks it crosses
		Vector3 c = r.pos + v * 0.5;
		double reach = max(abs(v.x), abs(v.y)) * 0.5 + r.radius + 4;
		let it = BlockThingsIterator.CreateFromPos(c.x, c.y, r.pos.z, r.height, reach, false);
		Vector3 ext = v + dir * 2;
		while (it.Next())
		{
			Actor t = it.thing;
			if (!t || t == r || t == r.target) continue;
			if (!t.bSOLID && !t.bSHOOTABLE) continue;
			double gr = t.radius + r.radius + 1;
			if (RdSegBox(r.pos, ext, t.pos - (gr, gr, r.height + 1), t.pos + (gr, gr, t.height + 1))) return true;
		}

		// ---- lines a projectile sets off by crossing
		if (!rdCrossBuilt) RdBuildCross();
		Vector3 to = r.pos + ext;
		int nc = rdCross.Size();
		if (nc <= RD_CROSS_WALK)
		{
			for (int i = 0; i < nc; i++)
				if (RdCrosses(r.pos.xy, to.xy, rdCross[i])) return true;
			return false;
		}
		// TRIGGER LINES NEAR THE BULLET ONLY (2026-12-22, design/codereads/Optimization.md step 3): a map with many such
		// lines had every bullet walk the whole list every tic. Past RD_CROSS_WALK lines the engine's own block search
		// hands over the lines of the blocks this tic's step touches, and only those that are on the list (rdCrossHas)
		// are tested, by the same test: the same answer. A short list is still walked, which is the cheaper way then.
		Vector3 stepMid = r.pos + ext * 0.5;
		double rad = max(abs(ext.x), abs(ext.y)) * 0.52 + 2.0;     // the step's box, and the test's own 1 % at each end
		let bl = BlockLinesIterator.CreateFromPos(stepMid, r.height, rad);
		while (bl.Next())
		{
			Line l = bl.CurLine;
			if (l && rdCrossHas.CheckKey(l.Index()) && RdCrosses(r.pos.xy, to.xy, l)) return true;
		}
		return false;
	}
	const RD_CROSS_WALK = 32;      // up to this many trigger lines on the map: walk the list

	// segment p .. p + d against an axis-aligned box (slab test)
	static bool RdSegBox(Vector3 p, Vector3 d, Vector3 lo, Vector3 hi)
	{
		double t0 = 0, t1 = 1;
		for (int a = 0; a < 3; a++)
		{
			double pa = a == 0 ? p.x : (a == 1 ? p.y : p.z);
			double da = a == 0 ? d.x : (a == 1 ? d.y : d.z);
			double la = a == 0 ? lo.x : (a == 1 ? lo.y : lo.z);
			double ha = a == 0 ? hi.x : (a == 1 ? hi.y : hi.z);
			if (abs(da) < 1e-9)
			{
				if (pa < la || pa > ha) return false;
				continue;
			}
			double ta = (la - pa) / da, tb = (ha - pa) / da;
			if (ta > tb) { double s = ta; ta = tb; tb = s; }
			t0 = max(t0, ta);
			t1 = min(t1, tb);
			if (t0 > t1) return false;
		}
		return true;
	}

	private void RdBuildCross()
	{
		rdCrossBuilt = true;
		for (int i = 0; i < level.lines.Size(); i++)
		{
			Line l = level.lines[i];
			if (RdIsCross(l)) { rdCross.Push(l); rdCrossHas.Insert(i, 1); }
		}
	}

	static bool RdIsCross(Line l)
	{
		return l.special != 0 && (l.activation & (SPAC_PCross | SPAC_AnyCross)) != 0;
	}

	// 2026-12-12 code read: the list was built once a level, so a line a map script arms later (ACS SetLineSpecial /
	// SetLineActivation) was never seen and a round flew over it where BD's bullet would have set it off. The list is
	// now kept up to date a few lines a tic, once a tic while rounds are about (RdSwitches): a line armed or disarmed
	// mid-level is picked up within (lines / RD_CROSS_SCAN) tics, about 2 seconds on a 4,000-line map. A full walk every
	// tic would cost more than the rounds save on Quest; a line disarmed late only hands back early, which is safe.
	const RD_CROSS_SCAN = 64;
	private void RdRescanCross()
	{
		int nl = level.lines.Size();
		for (int k = 0; k < RD_CROSS_SCAN && k < nl; k++)
		{
			if (rdCrossScan >= nl) rdCrossScan = 0;
			int i = rdCrossScan++;
			Line l = level.lines[i];
			bool want = RdIsCross(l);
			if (want == rdCrossHas.CheckKey(i)) continue;
			if (want)
			{
				rdCross.Push(l);
				rdCrossHas.Insert(i, 1);
				continue;
			}
			rdCrossHas.Remove(i);
			for (int j = 0; j < rdCross.Size(); j++)
			{
				if (rdCross[j].Index() == i) { rdCross.Delete(j); break; }
			}
		}
	}

	static bool RdCrosses(Vector2 a, Vector2 b, Line l)
	{
		Vector2 p = l.v1.p, q = l.v2.p;
		Vector2 r = b - a, s = q - p;
		double den = r.x * s.y - r.y * s.x;
		if (abs(den) < 1e-9) return false;
		Vector2 ap = p - a;
		double t = (ap.x * s.y - ap.y * s.x) / den;
		double u = (ap.x * r.y - ap.y * r.x) / den;
		return t >= -0.01 && t <= 1.01 && u >= -0.01 && u <= 1.01;
	}

	// ---- a monster's hitscan becomes a round (NoMoreHitscans' way; see the top of this file)
	override bool WorldHitscanPreFired(WorldEvent e)
	{
		if (rdRefire) return false;                         // our own refire of a round's hitscan
		Actor t = e.Thing;
		// 2026-12-12 code read: no longer also gated on rsqgo_on (Gore Takeover); "Hitscans Become Rounds" is its own row
		if (!t || t.player) return false;
		if ((RdSwitches() & 6) != 2) return false;          // hitscans off, or slowed (RSQ SlowMo's rounds)
		if ((e.AttackLineFlags & LAF_ISMELEEATTACK) || e.AttackDistance <= 128) return false;
		if (e.Damage <= 0 || (e.AttackLineFlags & (LAF_NOINTERACT | LAF_ABSPOSITION | LAF_ABSOFFSET))) return false;

		double a = e.AttackAngle, p = e.AttackPitch;
		Vector3 dir = (cos(p) * cos(a), cos(p) * sin(a), -sin(p));
		// where P_LineAttack starts: shootz = Center() - Floorclip + 8 (non-player AttackOffset) + sz, or the feet + sz
		Vector3 from = t.pos;
		if (e.AttackLineFlags & LAF_OVERRIDEZ) from.z = t.pos.z + e.AttackZ;
		else from.z = t.pos.z + t.height * 0.5 - t.Floorclip + 8 + e.AttackZ;
		from.xy += (cos(a), sin(a)) * e.AttackOffsetForward + (cos(a - 90), sin(a - 90)) * e.AttackOffsetSide;

		rdPending = null;
		let r = RSQGO_Round(Actor.Spawn("RSQGO_RoundM", from - (0, 0, 1)));
		if (!r) return false;
		r.bd = null;
		r.mgr = self;
		r.target = t;
		r.angle = a;
		r.pitch = p;
		r.vel = dir * clamp(rsqgo_rounds_hitscan_speed, 10, 400);
		r.hsAngle = a;
		r.hsPitch = p;
		r.hsDist = e.AttackDistance;
		r.hsDmg = e.Damage;
		r.hsType = e.DamageType;
		r.hsPuff = e.AttackPuffType;
		r.hsFlags = e.AttackLineFlags;
		r.hsZ = e.AttackZ;
		r.hsFwd = e.AttackOffsetForward;
		r.hsSide = e.AttackOffsetSide;
		r.hsFrom = from;        // the refire's absolute start (HandBack): the shooter may have moved by then
		rdStatHs++;
		return true;
	}

	String RdDebug()
	{
		String t = String.Format("Monster Rounds: %d taken, %d back to BD, %d left to BD (close fight, thinning 1 in %d), hitscans %d (refired %d), %d round-tics near a player with no blocker ready",
			rdStatTaken, rdStatBack, rdStatLeft, max(1, rdThin), rdStatHs, rdStatFired, rdStatNear);
		rdStatNear = 0;
		return t;
	}
}

// BRUTAL DOOM'S BULLETS DRAWN AS SLOWMO'S ROUND, WITH NO BRUTAL DOOM CLASS NAMED IN MODELDEF (owner 2026-12-16 07:16:
// "it crashes when we don't load BD"). A MODELDEF block for a class that is not loaded stops the engine, so Brutal Doom's
// tracers get our mesh as they spawn instead: A_ChangeModel naming our own definition (MODELDEF.rounds), the same mesh,
// scale and frame their blocks had. One cached name lookup a spawn; without Brutal Doom no name ever matches.
class RSQGO_RoundHMG : Actor     // holds MODELDEF.rounds' heavy machine gun round; never spawned. Its state names the sprite MG74
{                                // (Brutal Doom's), so MODELDEF finds the sprite even when Brutal Doom is not loaded
	States { Spawn: MG74 A -1; Stop; }
}

class RSQGO_TracerLook : EventHandler
{
	// Brutal Doom's tracer classes and the definition each draws with: 1 RSQGO_RoundM, 2 RSQGO_RoundMS (its 1/3-size
	// strong round), 3 RSQGO_RoundHMG
	static const String NAMES[] = { "MonsterTracer", "MonsterMinigunTracer", "MonsterMinigunTracer_SlaughterFest",
		"ShotgunguyTracer", "ShotgunguyTracer_SlaughterFest", "ZombieManTracer", "ZombieManTracer_SlaughterFest",
		"MarineTracer", "MastermindTracer", "DecorativeTracer", "MarineStrongTracer", "HeavyMachinegunProjectile" };
	static const int KINDS[] = { 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2, 3 };
	private transient Map<Name, int> kind;
	private transient bool built, none;

	// no Brutal Doom, no tracers: off the list, so the spawns are not told to it (manager.zs RSQGO_Take)
	override void WorldLoaded(WorldEvent e)
	{
		String n = "MonsterTracer";
		Class<Actor> c = n;
		if (!c) Destroy();
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		if (none) return;
		let a = e.Thing;
		if (!a) return;
		if (!built)
		{
			built = true;
			String n = "MonsterTracer";     // 2026-12-22: no Brutal Doom, no tracers: nothing to ask on every spawn
			Class<Actor> c = n;
			if (!c) { none = true; return; }
			for (int i = 0; i < NAMES.Size(); i++) kind.Insert(NAMES[i], KINDS[i]);
		}
		int k = kind.GetIfExists(a.GetClassName());
		if (k == 1) a.A_ChangeModel('RSQGO_RoundM');
		else if (k == 2) a.A_ChangeModel('RSQGO_RoundMS');
		else if (k == 3) a.A_ChangeModel('RSQGO_RoundHMG');
	}
}
