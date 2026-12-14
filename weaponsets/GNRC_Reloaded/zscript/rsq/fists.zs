// RS VR fists (2026-10-16, owner): one fist per hand, and they never change hands.
//   main hand   BD22's fists weapon (Melee_Attacks). Ermac's fist is drawn on it (hands.zs).
//   off hand    our off-hand weapon (RSQ_Hands, "Hands"): a fist whenever it is free. It is
//               also what does the immersive reloads, so the main gun keeps reloading by hand.
// A real punch with either controller lands BD22's own punch (MeleeStrikeNormal, or the
// berserk one), from the hand, the way the punch went. Only a fast, mostly forward blow counts,
// once per blow; the hand has to slow down before it can punch again.
// Neither fist can be moved to the other hand (WEAPON.NOHANDSWITCH).
// rsq_punch 0 turns the real punches off. Out of VR nothing here does anything.
// 2.0.4u: with RSQ Melee loaded this punch is RSQ Melee's (ported there, the same numbers; rsvr/yield.zs) and stands down
// here; without it, it is this pack's own as before.
class RSQ_Fists : EventHandler
{
	RSQ_FistHand mainH[MAXPLAYERS];
	RSQ_FistHand offH[MAXPLAYERS];
	// 2.0.4a (LD mode, owner round 4: "fist legendaries on both fists", "damage scaled by swing speed"): every punch
	// thrown with an arm is recorded here for a few tics: the strike, the hand (0 main, 1 off) and the swing's speed in
	// m/s. Read by zscript/rsld (handler.zs StrikeHand, ld_g7_fx.zs Swing); nothing else changes.
	Array<Actor> recA;
	Array<int> recHand, recTic;
	Array<double> recMps;

	static RSQ_Fists Get() { return RSQ_Fists(EventHandler.Find("RSQ_Fists")); }
	static void Record(Actor strike, int hand, double mps)
	{
		let f = Get();
		if (!f || !strike) return;
		for (int i = f.recA.Size() - 1; i >= 0; i--)
			if (!f.recA[i] || level.maptime - f.recTic[i] > 35) { f.recA.Delete(i); f.recHand.Delete(i); f.recTic.Delete(i); f.recMps.Delete(i); }
		f.recA.Push(strike); f.recHand.Push(hand); f.recTic.Push(level.maptime); f.recMps.Push(mps);
	}
	// the recorded punch of a strike: its hand (-1 not an arm's punch) and swing speed (m/s)
	static int, double Lookup(Actor strike)
	{
		let f = Get();
		if (!f || !strike) return -1, 0;
		int i = f.recA.Find(strike);
		if (i >= f.recA.Size()) return -1, 0;
		return f.recHand[i], f.recMps[i];
	}

	static Class<Actor> Cls(Name n) { class<Actor> c = n; return c; }

	// 2026-10-23 (owner: "that way we can punch open switches n shit"): a blow that lands on a
	// switch or any usable line works it, at the fist's own reach instead of the engine's 64-unit
	// use range -- you hit the thing where your arm actually is.
	//
	// The LINE'S SPECIAL decides, not its texture. There is no script query for the SWITCHES list,
	// and a line with no special is not usable however it is painted; a line WITH one is usable
	// whatever texture it wears. TRF_ABSPOSITION so the three "offsets" are the coordinates: with
	// OverrideAttackPosDir on (always, in VR) a non-zero offset otherwise reads uninitialised stack
	// (p_map.cpp:5181, DVector3 startpos declared and never set).
	const USE_REACH = 30.0;		// map units from the fist

	static void PunchUse(PlayerPawn mo, Vector3 from, Vector3 dir)
	{
		if (!mo || RSQ.PlayerInt(mo, 'rsq_punch_use', 1) == 0)
			return;
		FLineTraceData d;
		double ang = VectorAngle(dir.x, dir.y);
		double pit = -asin(clamp(dir.z, -1, 1));
		if (!mo.LineTrace(ang, USE_REACH, pit, TRF_ABSPOSITION, from.z, from.x, from.y, d))
			return;
		if (d.HitType != TRACE_HitWall || !d.HitLine || d.HitLine.special == 0)
			return;
		if (!d.HitLine.Activate(mo, d.LineSide, SPAC_Use))
			d.HitLine.Activate(mo, d.LineSide, SPAC_Push);	// some lines are push, not use
	}

	// 2.0.3y (owner, BUGS_1.0 item 13): the same for a gun swung as a club (melee.zs: the pistol whip, the butt
	// strike). "what do we do about wads with custom switch textures, isn't the logic the same?" -- yes: as above, the
	// LINE'S SPECIAL decides (Line.Activate runs it, as the Use key does), never the texture, so a WAD's own switch
	// art works the same. Two traces: along the gun (hand -> its striking end), then the striking end's own path this
	// tic (where it was -> where it is) and on along the blow for `reach` -- the hand can pass through a wall in VR, so
	// the path is traced from where the end was, on the near side. The first usable line met is worked. True when one was.
	static bool LineUse(PlayerPawn mo, Vector3 hand, Vector3 prevTip, Vector3 tip, double reach, String what)
	{
		if (!mo || RSQ.PlayerInt(mo, 'rsq_punch_use', 1) == 0)
			return false;
		Vector3 g = tip - hand;
		double gl = g.Length();
		if (gl > 1 && UseAlong(mo, hand, g / gl, gl, what))
			return true;
		Vector3 m = tip - prevTip;
		double ml = m.Length();
		if (ml <= 0)
			return false;
		return UseAlong(mo, prevTip, m / ml, ml + reach, what);
	}

	static bool UseAlong(PlayerPawn mo, Vector3 from, Vector3 dir, double reach, String what)
	{
		FLineTraceData d;
		double ang = VectorAngle(dir.x, dir.y);
		double pit = -asin(clamp(dir.z, -1, 1));
		if (!mo.LineTrace(ang, reach, pit, TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, d))
			return false;
		if (d.HitType != TRACE_HitWall || !d.HitLine || d.HitLine.special == 0)
			return false;
		bool done = d.HitLine.Activate(mo, d.LineSide, SPAC_Use) || d.HitLine.Activate(mo, d.LineSide, SPAC_Push);
		if (RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
			Console.Printf("RSQ melee use t%d: %s hit line %d (special %d) at %.0f units: %s", mo.Level.maptime, what,
				d.HitLine.Index(), d.HitLine.special, d.Distance, done ? "worked" : "not usable from here");
		return done;
	}

	override void WorldTick()
	{
		if (Object.FindClass("RSQML_Gloves") != null)	return;	// the weapon sets: RSQ Melee is loaded, its punches are the ones
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo)
				continue;
			let mo = players[n].mo;
			let p = mo.player;

			// the fists weapon stays in the main hand
			class<Inventory> mc = (class<Inventory>)(Cls('RSQGW_Knuckle'));
			let fw = mc ? Weapon(mo.FindInventory(mc)) : null;
			if (fw)
				fw.bNoHandSwitch = true;

			if (!mainH[n])
				mainH[n] = new('RSQ_FistHand');
			if (!offH[n])
				offH[n] = new('RSQ_FistHand');
			// 2.0.3y "No Trigger Punch" (owner 11-06): the button swallower rides on the player (RSQ_NoTrigPunch below)
			if (!mo.FindInventory('RSQ_NoTrigPunch'))
				mo.GiveInventory('RSQ_NoTrigPunch', 1);
			// 2.0.4u: with RSQ Melee loaded the VR punch is RSQ Melee's (its port, its VR Punching row; rsvr/yield.zs)
			bool vr = RSVR_VRHand.InVR(mo) && p.playerstate == PST_LIVE && mo.health > 0
				&& RSQ.PlayerInt(mo, 'gnrcb_punch', 1) != 0 && !RSVR_MeleeYield.Punch(mo);
			bool mainFist = vr && p.ReadyWeapon && fw && p.ReadyWeapon == fw;
			bool offFist = vr && p.OffhandWeapon is 'RSQ_Hands' && RSQ_Hands.OffFist(mo);
			mainH[n].handIdx = 0;
			offH[n].handIdx = 1;
			// 2026-12-12 code read: both hands' places read once, and whether the frame turned them round the body (FrameTurned)
			Vector3 hm = RSVR_VRHand.HandPos(mo);
			Vector3 ho = RSVR_VRHand.OffPos(mo);
			double turned = FrameTurned(mo, n, hm, ho);
			// 2026-12-14 code read: that turn and its undoing are steps for both hands' RSVR_TurnGuard (no yaw step was seen:
			// RSQ Wheel's hand-back ordered first), so its late arrival is no blow either
			if (turned != 0)
			{
				for (int h = 0; h < 2; h++)
				{
					let fh = h == 0 ? mainH[n] : offH[n];
					if (!fh.turnG)
						fh.turnG = new('RSVR_TurnGuard');
					if (!fh.turnG.Active())
					{
						fh.turnG.Add(turned);
						fh.turnG.Add(-turned);
					}
				}
			}
			if (turned != 0 && (mainFist || offFist) && RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
				Console.Printf("GNRCB fists t%d: both hands turned %.1f round the body in a tic (a frame, not a blow): history restarted", mo.Level.maptime, turned);
			mainH[n].Tick(mo, hm, mainFist, turned != 0);
			offH[n].Tick(mo, ho, offFist, turned != 0);
		}
	}

	// 2026-12-12 code read (combined rig round 3b, GNRC 0.9.4 without RSQ Melee: Brass Knuckle in the main hand and the free
	// off fist threw a punch from BOTH hands 1 tic after 10/10 snaps at 90 Hz and 10/10 at 72 Hz, and landed; with the
	// chainsaw in the main hand the off fist 13/20 and 14/20; 0 at 8 Hz). The hands come from RSVR_HandSync's per-frame
	// offsets, turned into the body's frame by the pawn's angle AT RENDER TIME: the first frame drawn after a snap has the
	// pawn turned and the hands not yet, so the next tic both hands' offsets swing round the body by the snap (about 9 units,
	// 9.7 m/s: a jab and a hook), and back when a frame with the hands turned lands. The 12-12 yaw rule below never saw it:
	// on the snap's own tic the world-axis hand (the offset turned by the NEW angle) moved, which paid the step's debt.
	// Read here off the hands themselves, so no yaw and no handler order is involved (RSQ Wheel's hand-back included): both
	// hands' places, in the body's frame, turning round the body by the same angle (TURN_DEG or more, within TURN_TOL of each
	// other) with their distance from it and their height kept (TURN_KEEP) is the frame turning, never a blow -- a blow
	// moves a hand out, in, up or down, and two hooks turn the hands opposite ways. Both hands' histories start again.
	const TURN_DEG = 10.0;
	const TURN_TOL = 3.0;
	const TURN_KEEP = 2.0;
	Vector3 tB0[MAXPLAYERS], tB1[MAXPLAYERS];
	int tBAt[MAXPLAYERS];

	// the angle (degrees) both hands turned round the body this tic, 0 if they did not turn together
	double FrameTurned(PlayerPawn mo, int n, Vector3 h0, Vector3 h1)
	{
		Vector3 b = RSVR_HandSync.Body(mo);
		double c = cos(mo.angle), s = sin(mo.angle);
		Vector3 d0 = h0 - b;
		Vector3 d1 = h1 - b;
		Vector3 r0 = (d0.x * c + d0.y * s, -d0.x * s + d0.y * c, d0.z);
		Vector3 r1 = (d1.x * c + d1.y * s, -d1.x * s + d1.y * c, d1.z);
		bool had = tBAt[n] == level.maptime - 1;
		Vector3 p0 = tB0[n];
		Vector3 p1 = tB1[n];
		tB0[n] = r0;
		tB1[n] = r1;
		tBAt[n] = level.maptime;
		if (!had)
			return 0;
		double a0 = TurnOf(p0, r0), a1 = TurnOf(p1, r1);
		if (abs(a0) < TURN_DEG || abs(a1 - a0) > TURN_TOL)
			return 0;
		return a0;
	}

	// how far round the body a hand's place turned in a tic (degrees); 0 when it did anything else (out, in, up, down)
	static double TurnOf(Vector3 a, Vector3 b)
	{
		double la = a.xy.Length(), lb = b.xy.Length();
		if (la < 4 || lb < 4 || abs(la - lb) > TURN_KEEP || abs(a.z - b.z) > TURN_KEEP)
			return 0;
		return Actor.DeltaAngle(VectorAngle(a.x, a.y), VectorAngle(b.x, b.y));
	}
}

// 1.5 (owner: "constantly firing when I walk around"). 1.4 measured the hand in the world and took
// the body's movement out, which a turn (the hand swings round the player) and the controller's
// position landing a tic apart from the body's both defeat: walking and turning read as blows.
// Now the hand is measured IN THE BODY'S OWN FRAME (from the pawn, turned by the pawn's angle),
// so walking, strafing and turning move nothing. A blow must then be all of:
//   fast         over PUNCH m/s in the body frame;
//   forward      mostly along the body's forward axis;
//   a real jab   the hand has travelled JAB_LEN forward within the last few tics;
//   out in front the hand ends at least FRONT ahead of the body.
// After a blow the hand must come back (RECOCK towards the body) or go still before the next.
class RSQ_FistHand play
{
	const PUNCH = 2.5;		// m/s
	const CALM = 0.35;		// of PUNCH: this slow counts as still
	const FORWARD = 0.7;	// share of the blow along the body's forward axis
	const JAB_LEN = 0.15;	// m forward within the window: a jab, not a twitch
	const FRONT = 0.25;		// m ahead of the body when the blow lands
	const RECOCK = 0.08;	// m back towards the body re-arms the fist
	const HIST = 6;			// tics of history (about 0.17 s)
	const REACH = 16.0;		// map units per tic the strike travels (it lives 2 tics)
	const JUMP = 0.5;		// m in one tic (17.5 m/s): faster than any arm, so the frame moved

	double fx[HIST], fy[HIST], fz[HIST];	// the hand in the body frame: forward, left, up
	int head, count;
	bool ready;
	double peak;			// forward reach at the last blow
	int handIdx;			// 0 main, 1 off (set by RSQ_Fists)
	double gx, gy, gz;		// this pack (2026-12-12 code read): the gun hand in the body frame, read by the off hand
	bool gHave;
	// 2026-12-14 code read: the snap-turn rule (Tick): the yaw steps of the last second (RSVR_TurnGuard, rsvr/melee.zs)
	RSVR_TurnGuard turnG;

	void Tick(PlayerPawn mo, Vector3 hand, bool on, bool frameTurned = false)
	{
		if (!turnG)
			turnG = new('RSVR_TurnGuard');
		turnG.Note(mo.angle);	// 2026-12-14: every tic, the fist up or not
		if (!on)
		{
			count = 0;
			ready = false;
			gHave = false;
			return;
		}
		let cv = CVar.FindCVar('vr_vunits_per_meter');
		double vu = cv ? cv.GetFloat() : 34;
		if (vu <= 0)
			vu = 34;

		Vector3 d = hand - RSVR_HandSync.Body(mo);	// 2.0.3s: off the view's height, not the feet (vrhand.zs)
		double c = cos(mo.angle), s = sin(mo.angle);
		double lf = d.x * c + d.y * s;
		double ll = -d.x * s + d.y * c;
		double lu = d.z;

		// 2026-12-12 code read: A SNAP TURN IS NOT A PUNCH (RSQ Melee's rule, gloves.zs; rig /home/claude/proof/snapfire and
		// /home/claude/proof/combined). The hand is turned into the body's frame by the pawn's angle, but QuestZDoom writes
		// the hand only when it renders: after a snap it often still holds the frame drawn before the turn, so in the body
		// frame it swings round by the snap (about 15 units: a hook) and back when the late frame lands.
		// 2026-12-14 code read (owner: "snap turn still fires melee attacks when snap-turning rapidly"): the 12-12 rule counted
		// the arrivals (each yaw step owed one, a tic the hand moved paid one, at most 3), and a run of snaps broke the count.
		// Now RSVR_TurnGuard (rsvr/melee.zs) keeps the yaw steps of the last second, and a move it explains as a turn (a snap,
		// one of a run, RSQ Wheel's hand-back, whole or late) turns the history with it, so only the arm is read; no count, no
		// cap. Both hands turning round the body together with no step seen (RSQ_Fists.FrameTurned) restarts it, as before.
		if (count > 0)
		{
			double ta = turnG.Fit((fx[head], fy[head], fz[head]), (lf, ll, lu));
			if (ta != 0)
				for (int i = 0; i < count; i++)
				{
					int k = (head - i + HIST) % HIST;
					Vector3 r = RSVR_TurnGuard.TurnBy((fx[k], fy[k], fz[k]), ta);
					fx[k] = r.x;
					fy[k] = r.y;
				}
		}
		if (frameTurned)
			count = 0;	// 2026-12-12 code read: both hands turned round the body by the frame (RSQ_Fists.FrameTurned)

		// 1.99x (owner: "a bang sound when I load into a map"): about 15 tics into every map the
		// engine re-syncs its VR yaw to the new map (gl_openvr.cpp resetDoomYaw), and the hand's
		// world position turns round the body in ONE tic -- rig: lf -10.2 -> +10.2, ll -8.5 -> +8.5,
		// 26 units, about 27 m/s. That read as a jab: Melee/Swing and a punch on every map load.
		// No hand moves JUMP in a tic (a hard jab is under 0.3 m), so a step that big is the frame
		// changing, not the arm: the history starts again from here.
		if (count > 0 && (lf - fx[head], ll - fy[head], lu - fz[head]).Length() > JUMP * vu)
		{
			count = 0;
			ready = false;
		}
		int prev = head;
		head = (head + 1) % HIST;
		fx[head] = lf; fy[head] = ll; fz[head] = lu;
		// this pack (2026-12-12 code read): the gun hand's step this tic, in the same body frame (the off hand only)
		Vector3 gv = (0, 0, 0);
		if (handIdx == 1)
		{
			Vector3 gd = RSVR_VRHand.HandPos(mo) - RSVR_HandSync.Body(mo);
			double gf = gd.x * c + gd.y * s, gl = -gd.x * s + gd.y * c, gu = gd.z;
			if (gHave)
				gv = (gf - gx, gl - gy, gu - gz);
			gx = gf; gy = gl; gz = gu;
			gHave = true;
		}
		if (count < HIST)
		{
			count++;
			if (count < 2)
				return;
		}

		Vector3 v = (lf - fx[prev], ll - fy[prev], lu - fz[prev]);	// map units per tic, body frame
		double speed = v.Length();
		double thr = PUNCH * vu / 35.;

		if (!ready)
		{
			// re-arm: the hand has come back towards the body, or gone still
			if (speed < thr * CALM || lf < peak - RECOCK * vu)
				ready = true;
			return;
		}
		if (speed < thr)
			return;
		int kind = GNRCB_Punch.Kind(v / speed, FORWARD);	// the weapon sets: 1 jab, 2 hook, 3 uppercut, 0 none
		if (kind == 0 || lf < (kind == 1 ? FRONT : FRONT * 0.5) * vu)
			return;
		// 2026-10-23: fx is a RING -- the live samples are at head, head-1, ... modulo HIST,
		// which is how grenade.zs, melee.zs and flick.zs all read theirs. Indexing it
		// linearly read stale entries from the last time the fists were out (count resets
		// to 0 but fx is never cleared) and missed live ones, so `back` could be a leftover
		// 0 and this test passed on any twitch for the first few tics after drawing them.
		double back = kind == 1 ? lf : kind == 3 ? lu : ll * (v.y >= 0 ? 1 : -1);
		double now = back;
		for (int i = 0; i < count; i++)
		{
			int k = (head - i + HIST) % HIST;
			back = min(back, kind == 1 ? fx[k] : kind == 3 ? fz[k] : fy[k] * (v.y >= 0 ? 1 : -1));
		}
		if (now - back < JAB_LEN * vu)
			return;

		// this pack (2026-12-12 code read): the gun hand moving along with the off hand is a two-handed swing of the gun
		if (handIdx == 1 && RSQ_HandTable.Index(mo.player.ReadyWeapon) > 0 && gv dot v > 0.5 * speed * speed)
			return;
		ready = false;
		peak = lf;
		Vector3 dir = (v.x * c - v.y * s, v.x * s + v.y * c, v.z) / speed;	// back to the world

		// the weapon sets: an uppercut into a barrel kicks it up and away (no damage), as RSQ Melee's
		if (kind == 3 && GNRCB_Punch.KickBarrel(mo, hand, dir, speed * 35. / vu))
		{
			RSQ_Fists.PunchUse(mo, hand, dir);
			return;
		}
		Name sn = mo.CountInv('PowerStrength') > 0 ? 'GNRCB_PunchBerserk' : 'GNRCB_Punch';
		class<Actor> sc = RSQ_Fists.Cls(sn);
		if (!sc)
			return;
		let a = Actor.Spawn(sc, hand, ALLOW_REPLACE);
		if (!a)
			return;
		a.target = mo;
		a.angle = VectorAngle(dir.x, dir.y);
		a.pitch = -asin(clamp(dir.z, -1, 1));
		a.vel = dir * REACH;
		RSQ_Fists.Record(a, handIdx, speed * 35. / vu);	// the swing's speed in m/s at the blow (map units a tic, body frame)
		RSQ_Fists.PunchUse(mo, hand, dir);
		mo.A_StartSound("Melee/Swing", CHAN_AUTO, CHANF_OVERLAP);
		if (RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
			Console.Printf("GNRCB punch t%d: %s, hand %d", mo.Level.maptime, kind == 1 ? "jab" : kind == 2 ? "hook" : "uppercut", handIdx);
	}
}

// 2.0.3y NO TRIGGER PUNCH (owner 11-06: "in bd my hands animate a punch, which isn't good... i just don't need the
// swinging fist automatically, when i swing it myself"; he chose "Nothing (option, on)"). rsq_no_trigger_punch, on, in VR:
// BD22's fists (Melee_Attacks, brutal22test6 actors/Weapons/Melee.dec, not redefined here) throw no canned punch on the
// trigger or alt fire. Read from Melee.dec: Fire is the jab (Hold -> Jab; a long hold -> LeftCrossHold; PSeq combos to
// RedoJab / LeftCross / Upper) and AltFire is the cross (A_Recoil(-2) -> Cross). Both spend at least two tics on their
// wind-up frames before the swing sound and the MeleeStrike, so when the fists' layer has just gone into the Fire
// sequence or the Cross sequence, it is put straight back to Ready (DoEffect runs after the player's think, the same tic).
// The buttons themselves are untouched (every mod still reads them), and so is everything else they do on the fists:
// Fire and AltFire with a grabbed enemy, a barrel, a fatality trophy, a Lost Soul or a fatality pending (GoFatality)
// jump to THEIR states (throw, shield, eat...), which this never touches. Punches you throw with your arm are untouched
// (fists.zs RSQ_FistHand with VR Punching, RSQ Melee's punch).
class RSQ_NoTrigPunch : Inventory
{
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET }
	override void DoEffect()
	{
		Super.DoEffect();
		let mo = PlayerPawn(Owner);
		if (!mo || !mo.player)
			return;
		let p = mo.player;
		let w = p.ReadyWeapon;
		if (!w || w.GetClassName() != 'Melee_Attacks' || !RSVR_VRHand.InVR(mo)
			|| RSQ.PlayerInt(mo, 'rsq_no_trigger_punch', 1) == 0)
			return;
		let psp = p.FindPSprite(PSP_WEAPON);
		if (!psp || !psp.CurState)
			return;
		State f = w.FindState('Fire');
		State c = w.FindState('Cross');
		if (!(f && Actor.InStateSequence(psp.CurState, f)) && !(c && Actor.InStateSequence(psp.CurState, c)))
			return;
		State r = w.FindState('Ready');
		if (!r)
			return;
		p.SetPsprite(PSP_WEAPON, r);
		psp = p.FindPSprite(PSP_WEAPON);
		if (psp)
		{
			psp.x = 0;
			psp.y = WEAPONTOP;	// Fire's wind-up moved the layer (OffSet 0, 38)
		}
		p.refire = 0;
		if (RSQ.PlayerInt(mo, 'rsq_switch_log', 0) > 0)
			Console.Printf("RSQ no trigger punch t%d: BD22's canned punch stopped", mo.Level.maptime);
	}
}
