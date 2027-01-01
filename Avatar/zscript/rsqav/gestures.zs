// WHAT YOUR BODY DOES WITHOUT A BUTTON (2026-12-24, the owner: "spin up some gesture ideas which we completely overlooked until now, we want a better
// avatar!", and of the list: "accomplish all thirteen"). Each has its own switch, all on, on the front page under Gestures.
//
//   Finger Poses     a bare hand: grip alone points, trigger alone pinches, both make a fist, neither is an open hand at ease
//   Hands Touch      a bare hand stops at a wall, a door, a crate and the floor, palm flat, and lies on your own chest, belly and thighs
//   Quickdraw        a bare hand over a holster with a gun in it: the fingers spread
//   Shoulder Tuck    a gun drawn in to the shoulder brings the elbow in under it (the steadier shot is the weapon set's: RSQ_VanillaDoomGuns)
//   Nod and Shake    looking at your Companion: a nod calls him, a shake tells him to stay (his own two orders, by name: his mod is not touched)
//   Listen           a hand cupped to your ear: what is near and alive is heard, from where it is
//   Look Far         a flat hand over your brow: what is far off and in sight is marked. (Script cannot narrow the view: it is not a zoom)
//   Hold the Wound   a hand on your chest at low health quiets the red pulse. It heals nothing
//   Wipe Off Blood   strokes along an arm or across the chest take the blood off, until you are hurt again
//   Living Body      it breathes, flinches from where it was hit, gives at the knees on landing, leans as you strafe
//
// ONLY A BARE HAND: nothing in it, or a weapon that is only a picture of a hand (own.zs OnlyAHand), or a set that says its hand is free (RSQAV_WristSource
// Bare). What the hand DOES is never moved: every mod goes on reading the controller itself. This is what is drawn.
// It runs for this machine's own player, as the whole body does. The two orders go through the Companion's own network events.

// something heard, close by, from the way it is in
class RSQAV_Echo : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +NOTONAUTOMAP Height 1; Radius 1; }
	States { Spawn: TNT1 A 80; Stop; }
}

extend class RSQAV_Handler
{
	enum EGesture { GE_FINGERS, GE_TOUCH, GE_DRAW, GE_TUCK, GE_NOD, GE_LISTEN, GE_FAR, GE_WOUND, GE_WIPE, GE_ALIVE, GE_SIGNS, GE_ZERK, GE_SWEEP, GE_DYING, GE_ELEMENTS, GE_GOLD, GE_ELBOWS, GE_COUNT }
	static const Name GE_SET[] = { 'rsqav_fingers', 'rsqav_touch', 'rsqav_quickdraw', 'rsqav_tuck', 'rsqav_nod', 'rsqav_listen', 'rsqav_far', 'rsqav_wound', 'rsqav_wipe', 'rsqav_alive',
		'rsqav_signs', 'rsqav_zerk', 'rsqav_sweep', 'rsqav_dying', 'rsqav_elements', 'rsqav_gold', 'rsqav_elbows' };
	transient CVar geCv[GE_COUNT];
	bool GeOn(int g)
	{
		if (!geCv[g]) geCv[g] = CVar.FindCVar(GE_SET[g]);
		return !geCv[g] || geCv[g].GetInt() != 0;
	}

	// ---- each hand, this tic
	transient bool geBare[2], geTrig[2], geGrip[2], geSpread[2];
	transient bool geReal[2];            // it is where the controller is: tracked
	transient Vector3 geAt[2], geWas[2]; // the middle of the hand, from the eyes, in the room's directions, cm
	transient double geFast[2];          // how far it went this tic, cm
	transient int geFist[2];             // tics a quick hand stays a fist (a punch with RSQ Melee needs no button)
	transient int geTic;                 // level.maptime + 1 it was last worked out
	transient double geYaw;

	private bool GeBareHand(PlayerInfo p, int role)
	{
		Weapon w = role ? p.OffhandWeapon : p.ReadyWeapon;
		if (w == null || RSQAV_Own.OnlyAHand(w)) return true;
		for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null && wristSrc[k].Bare(p, role)) return true;
		return false;
	}

	// RSQ Melee is here, and on
	transient bool geMlRead; transient CVar geMl;
	private bool GeMelee() { if (!geMlRead) { geMlRead = true; geMl = CVar.FindCVar(/*keep*/'rsqml_on'); } return geMl && geMl.GetBool(); }

	// what a weapon is, for a mod that punches (signs.zs RSQAV_RSQ_BareHands)
	int HandKind(Weapon w)
	{
		if (!w || !playeringame[consoleplayer]) return 0;
		let p = players[consoleplayer];
		int role = w == p.ReadyWeapon ? 0 : w == p.OffhandWeapon ? 1 : -1;
		if (role < 0) return 0;
		for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null) { int hand = wristSrc[k].Punches(p, role); if (hand) return hand; }
		return 0;
	}

	private void GeBuzz(PlayerPawn pmo, int role, double amp, int tics) { RSQTR_Buzzer.Start(pmo, role, amp, tics); }

	// called once a tic before the body is placed (SolveBody)
	private void Gestures(PlayerInfo p, PlayerPawn pmo, bool tracked)
	{
		double cm = frCm, ps = frPs;
		let rig = RSQTR_Rig.Get();
		int n = pmo.PlayerNumber(), b = p.cmd.buttons;
		bool fresh = geTic != level.maptime;                     // a tic was missed: nothing has moved
		if (geTic == level.maptime + 1) return;
		geTic = level.maptime + 1;
		double turned = abs(RSQAV_M.Wrap(pmo.angle - geYaw));
		geYaw = pmo.angle;
		for (int r = 0; r < 2; r++)
		{
			geReal[r] = tracked;
			geBare[r] = tracked && GeBareHand(p, r);
			geTrig[r] = (b & (r ? BT_OFFHANDATTACK | BT_OFFHANDALTATTACK | BT_ALTATTACK : BT_ATTACK)) != 0;      // (alt fire IS the other hand's trigger: RSQ Controls and the stock layout send it so)
			geGrip[r] = rig && rig.gripDown[n * 2 + r];
			Vector3 h = HandNow(pmo, r);
			Vector3 a = ((h.x, h.y, h.z * ps) - frEye) / cm;
			geFast[r] = fresh || !tracked || turned > 8.0 ? 0 : min((a - geWas[r]).Length(), 60.0);
			geAt[r] = a; geWas[r] = a;
			geFist[r] = geFast[r] > 5.5 ? 8 : max(0, geFist[r] - 1);           // faster than 2 m a second
			bool sp = false;
			if (geBare[r] && !geGrip[r] && rig && GeOn(GE_DRAW))
			{
				int at = rig.HoverRegion(r);
				sp = RSQTR_Rig.IsGunRegion(at) && rig.WornIcon(at) != null;
			}
			if (sp && !geSpread[r]) GeBuzz(pmo, r, 0.2, 2);
			geSpread[r] = sp;
			if (sp) for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null) wristSrc[k].Spread(p, r);
			// swung: with RSQ Melee an empty hand is a fist, and closes by itself
			if (geBare[r] && geFist[r] > 0 && !sp && GeMelee()) for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null) wristSrc[k].Clench(p, r);
		}
		Kick(p, pmo);
		GeAlive(p, pmo);
		GeChest(pmo, tracked);
		Looks(p, pmo);
		if (!tracked) { geSign[0] = 0; geSign[1] = 0; return; }
		GeSigns(p, pmo);
		GeWipe(pmo);
		GeSenses(p, pmo);
		GeNod(p, pmo);
	}

	// ------------------------------------------------------------------ 1. fingers, and 4. the quick draw
	// a bare hand's pose (consts.zs HandPose): 0 spread, 1 at ease, 3 a fist, 4 pointing, 7 thumb and first finger together, as on a pistol's slide
	private int GePose(PlayerInfo p, int role, int was)
	{
		if (geSign[role]) return geSign[role] == SG_BANG ? 4 : geSign[role];
		if (geSpread[role]) return 0;
		if (!GeOn(GE_FINGERS)) return was;
		bool t = geTrig[role], g = geGrip[role];
		if (!t && !g && geFist[role] > 0 && RSQAV_Own.OnlyAHand(role ? p.OffhandWeapon : p.ReadyWeapon)) return 3;
		if (geFlat[role] > 0.4) return 0;
		return g && t ? 3 : g ? 4 : t ? 7 : 1;
	}

	// ------------------------------------------------------------------ 2. and 3. a hand stops at what it touches
	const GE_NEARLY = 2.0;               // cm: it turns flat from here
	const GE_DEEP = 45.0;                // cm: pushed further through than that, it goes back to the controller
	transient bool geFeel[2];            // it is against something
	transient double geFlat[2];          // how far the palm has turned to lie on it
	transient Vector3 geP[2], geN[2];    // what it is against: a point of it, and the way out of it (visual space)
	transient Vector3 geFore[2];         // the forearm's way, eased
	transient bool geMine[2];            // it is your own body, not a wall
	transient RSQAV_Feeler geRay;

	// which hand is drawn (0 the first body's, which Doomguy wears where a set has it; 1 Doomguy's own) and its size
	private int, double GeHand(PlayerInfo p, double s)
	{
		for (int k = 0; k < wristSrc.Size(); k++)
		{
			if (wristSrc[k] == null) continue;
			Name nm; int fr;
			[nm, fr] = wristSrc[k].HeldHand(p);
			if (nm != 'None') return 0, s * RSQAV_B.EyeHeight(body) / RSQAV_C.EYEHEIGHT;
		}
		if (body != 0) return 0, s * RSQAV_B.EyeHeight(body) / RSQAV_C.EYEHEIGHT;      // (handler.zs, THE TINY HAND: his own is never drawn)
		return body, s;
	}

	// how far the hand is into it, visual units (less than 0: off it)
	private double GeInto(int b, int shut, double m, Vector3 hv, Vector3 x, Vector3 y, Vector3 z, double s, Vector3 at, Vector3 n)
	{
		double most = -1000;
		for (int i = 0; i < RSQAV_Touch.PTS; i++)
		{
			Vector3 q = RSQAV_Touch.Pt(b, shut, i, m);
			most = max(most, (at - hv - (x * q.x + y * q.y + z * q.z) * s) dot n);
		}
		return most;
	}

	// is it drawn as a fist? (An open hand that only moves fast is measured open: as a fist it went 6 cm into the wall. Rig, 12-24)
	private bool GeShut(PlayerInfo p, int role) { return (geGrip[role] && geTrig[role]) || (geFist[role] > 0 && RSQAV_Own.OnlyAHand(role ? p.OffhandWeapon : p.ReadyWeapon)); }

	// is this hand against anything? Asked before the set's own hand is looked at (SolveBody), so that it can be put away
	private bool GeFeels(PlayerInfo p, PlayerPawn pmo, int role, int sd, double s, double ps, double cm)
	{
		bool was = geFeel[role];
		geFeel[role] = false;
		if (!GeOn(GE_TOUCH) || !geBare[role] || !geReal[role] || geSpread[role]) { geFlat[role] = 0; return false; }
		Vector3 raw = HandNow(pmo, role), across = HandNow(pmo, 1 - role) - raw;
		double cy, cp, cr;
		[cy, cp, cr] = RSQAV_Ctl.Turn(pmo, role, (across.x, across.y, across.z * ps));
		Vector3 hv = (raw.x, raw.y, raw.z * ps);
		Vector3 x = RSQAV_M.AxX(cy, cp), y = RSQAV_M.AxY(cy, cp, cr), z = RSQAV_M.AxZ(cy, cp, cr);
		int b; double hs;
		[b, hs] = GeHand(p, s);
		double m = sd == 0 ? 1.0 : -1.0;
		int shut = GeShut(p, role) ? 1 : 0;
		Vector3 f = RSQAV_Touch.Along3(b, m);
		Vector3 mid = hv + (x * -1.5 + y * (0.3 * m) + z * -1.6) * hs, along = x * f.x + y * f.y + z * f.z;

		// the walls: from the eyes through the hand, and from the eyes to the fingertips. A hand behind a wall is found by the same line
		bool hit = false; Vector3 at, n; double into = -1000;
		if (geRay == null) geRay = new("RSQAV_Feeler");
		for (int i = 0; i < 2; i++)
		{
			Vector3 to = i ? mid + along * (4.5 * hs) : mid, d = to - frEye;
			d.z /= ps;
			double far = d.Length();
			if (far < 1) continue;
			d /= far;
			if (!geRay.Trace((frEye.x, frEye.y, frEye.z / ps), Level.PointInSector(frEye.xy), d, far + 14.0 * cm, 0, Line.ML_BLOCKEVERYTHING, true)) continue;
			bool ok; Vector3 q, away;
			[ok, q, away] = geRay.Face(ps);
			if (!ok) continue;
			if (away dot (d.x, d.y, d.z * ps) > 0) away = -away;
			double k = GeInto(b, shut, m, hv, x, y, z, hs, q, away);
			if (k > into) { into = k; at = q; n = away; hit = true; }
		}
		bool mine = false;
		if (!hit || into < -GE_NEARLY * cm)
		{
			bool ok; Vector3 q, away;
			[ok, q, away] = GeBody(mid, s);
			if (ok)
			{
				double k = GeInto(b, shut, m, hv, x, y, z, hs, q, away);
				if (k > into) { into = k; at = q; n = away; hit = true; mine = true; }
			}
		}
		if (hit && into > -GE_NEARLY * cm && into < (mine ? 20.0 : GE_DEEP) * cm)
		{
			if (!was) GeBuzz(pmo, role, 0.25, 2);
			geP[role] = at; geN[role] = n; geMine[role] = mine;
			geFeel[role] = true;
			// the palm looks at it, and the hand is open: it turns to lie flat. The back of the hand or a fist only stops
			Vector3 pm = RSQAV_Touch.Palm3(b, m);
			double facing = -((x * pm.x + y * pm.y + z * pm.z) dot n);
			bool lie = !shut && !geGrip[role] && facing > (was && geFlat[role] > 0 ? 0.25 : 0.45);
			geFlat[role] = clamp(geFlat[role] + (lie ? 0.25 : -0.25), 0.0, 1.0);
		}
		else if (was && geFlat[role] > 0 && into > -8.0 * cm && into < GE_DEEP * cm)
		{
			geFlat[role] = max(0.0, geFlat[role] - 0.34);           // on its way off: it turns back to the controller first
			geFeel[role] = geFlat[role] > 0;
		}
		else geFlat[role] = 0;
		if (geFeel[role]) for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null) wristSrc[k].Borrow(p, role);
		return geFeel[role];
	}

	// a set's fist gives way to the body's own hand while that has something to show (Shut, handler.zs)
	transient bool geUp[2], geRubs[2];   // at the ear or the brow; rubbing
	private bool GeShows(PlayerInfo p, int role)
	{
		if (geBare[role] && geSign[role])                         // a sign is always this body's own hand
		{
			for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null) wristSrc[k].Borrow(p, role);
			return true;
		}
		if (!geBare[role] || !(geSpread[role] || geUp[role] || geRubs[role] || (geOnChest[role] && geCalm > 0) || (geGrip[role] && GeOn(GE_FINGERS)))) return false;
		bool shut = false;
		for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null && wristSrc[k].Shut(p, role)) { shut = true; wristSrc[k].Borrow(p, role); }
		return shut;
	}

	// where it is drawn then: turned to lie on it, and out as far as it was in. In: the controller's place and angles; out: the hand's
	private Vector3, Vector3 GeLay(PlayerInfo p, int role, int sd, Vector3 hv, Vector3 e, double s)
	{
		int b; double hs;
		[b, hs] = GeHand(p, s);
		double m = sd == 0 ? 1.0 : -1.0;
		Vector3 n = geN[role], x = RSQAV_M.AxX(e.x, e.y), y = RSQAV_M.AxY(e.x, e.y, e.z), z = RSQAV_M.AxZ(e.x, e.y, e.z);
		if (geFlat[role] > 0)
		{
			// the palm against it, the fingers the way they already point along it
			Vector3 pm = RSQAV_Touch.Palm3(b, m), f = RSQAV_Touch.Along3(b, m), u = pm cross f;
			Vector3 F2 = x * f.x + y * f.y + z * f.z;
			// half way to where the forearm comes from: held square to it, a wrist bends further than one can (rig pictures, 12-24)
			Vector3 fo = RSQAV_M.Norm(arm[sd].end - arm[sd].mid, F2);
			geFore[role] = geFlat[role] <= 0.26 ? fo : geFore[role] + (fo - geFore[role]) * 0.3;
			F2 += geFore[role] * 1.2;
			F2 = RSQAV_M.Norm(F2 - n * (F2 dot n), (0, 0, 1));
			Vector3 P2 = -n, U2 = P2 cross F2;
			Vector3 nx = P2 * pm.x + F2 * f.x + U2 * u.x, ny = P2 * pm.y + F2 * f.y + U2 * u.y;
			double ta, tp, tr;
			[ta, tp, tr] = RSQAV_M.AxesToEuler(nx, ny, true, e.x, e.y, e.z);
			double k = geFlat[role]; k = k * k * (3.0 - 2.0 * k);
			e.x += RSQAV_M.Wrap(ta - e.x) * k; e.y += RSQAV_M.Wrap(tp - e.y) * k; e.z += RSQAV_M.Wrap(tr - e.z) * k;
			x = RSQAV_M.AxX(e.x, e.y); y = RSQAV_M.AxY(e.x, e.y, e.z); z = RSQAV_M.AxZ(e.x, e.y, e.z);
		}
		int shut = GeShut(p, role) ? 1 : 0;
		double into = GeInto(b, shut, m, hv, x, y, z, hs, geP[role], n);
		if (into > 0) hv += n * into;
		return hv, e;
	}

	// the nearest of your own torso or thighs to a point: where its skin is, and the way out
	private bool, Vector3, Vector3 GeBody(Vector3 v, double s)
	{
		Vector3 fw = (cos(bodyYaw), sin(bodyYaw), 0), lf = (-fw.y, fw.x, 0), d = (v - frNeck) / s;
		double qx = d dot fw, qy = d dot lf, z0 = RSQAV_Touch.Foot(body * 2), hi = RSQAV_Touch.Foot(body * 2 + 1);
		int band = int(floor((d.z - z0) / hi));
		if (band >= 0 && band < RSQAV_Touch.BANDS)
		{
			int k = (body * RSQAV_Touch.BANDS + band) * 3;
			double x0 = RSQAV_Touch.Torso(k), x1 = RSQAV_Touch.Torso(k + 1), ry = max(1.0, RSQAV_Touch.Torso(k + 2));
			double cx = (x0 + x1) * 0.5, rx = max(1.0, (x1 - x0) * 0.5), ex = (qx - cx) / rx, ey = qy / ry;
			double rho = sqrt(ex * ex + ey * ey);
			if (rho > 2.4) return false, (0, 0, 0), (0, 0, 0);
			if (rho < 0.05) { ex = 1; ey = 0; rho = 1; }
			ex /= rho; ey /= rho;
			Vector3 away = RSQAV_M.Norm(fw * (ex / rx) + lf * (ey / ry), fw);
			return true, frNeck + (fw * (cx + ex * rx) + lf * (ey * ry) + (0, 0, 1) * d.z) * s, away;
		}
		if (band >= 0) return false, (0, 0, 0), (0, 0, 0);
		// a thigh, from last tic's leg, carried on by the step taken since
		double best = 1000; Vector3 at, n;
		for (int i = 0; i < 2; i++)
		{
			if (leg[i] == null || parts[i ? P_THIGH_L : P_THIGH_R] == null) continue;
			Vector3 step = hasLastPawn ? (players[consoleplayer].mo.pos - lastPawn) : (0, 0, 0);
			step.z *= frPs;
			Vector3 a = hipAt[i] + step, c = leg[i].mid + step - a, r = v - a;
			double l2 = c dot c;
			if (l2 < 1) continue;
			double t = (r dot c) / l2;
			if (t < 0 || t > 1) continue;
			Vector3 o = r - c * t;
			double l = o.Length();
			if (l < 0.01 || l > best) continue;
			best = l; n = o / l; at = a + c * t + n * (4.4 * s);
		}
		if (best > 11.0 * s) return false, (0, 0, 0), (0, 0, 0);
		return true, at, n;
	}

	// ------------------------------------------------------------------ 5. the elbow of a shouldered gun
	transient double geTuck[2];
	private double GeTucked(int role, double sign)
	{
		// drawn in: the grip of a gun no further ahead than its stock is long, on its own side, between the chin and the ribs (the weapon set's own box: gun.zs HowHeld)
		Vector3 h = GeFace(role);
		double own = h.y * sign, m = geTuck[role] > 0.5 ? 4.0 : 0.0;
		let tw = role ? players[consoleplayer].OffhandWeapon : null;
		bool on = !geBare[role] && !(tw && tw.GetClassName() == /*keep*/'SSQ_ShieldSaw') && geReal[role] && GeOn(GE_TUCK) && h.x > -2 - m && h.x < 34 + m && own > -4 - m && own < 28 + m && h.z > -34 - m && h.z < -4 + m;
		geTuck[role] = clamp(geTuck[role] + (on ? 0.15 : -0.15), 0.0, 1.0);
		return geTuck[role];
	}

	// ------------------------------------------------------------------ 5b. the elbows stay out of the ribs
	// The first solve has been done: arm[sd].mid is the elbow. Where it or the forearm is in the torso (the bands a hand stops at, above), the elbow goes
	// round the line from shoulder to hand by the least that brings it out, 40 degrees at the most: past that it is a chicken's wing (2026-12-28, tried on
	// 658 moments of captured movement; the same rule is RS Engine's VRArm_ClearElbowFromBody). Shoulder and hand stay where they are.
	transient double geOutTurn[2];
	private double GeInRibs(Vector3 v, Vector3 neck, Vector3 tx, Vector3 ty, Vector3 tz, double s)
	{
		Vector3 d = (v - neck) / s;
		double at = (d dot tz - RSQAV_Touch.Foot(body * 2)) / RSQAV_Touch.Foot(body * 2 + 1);
		if (at < 0 || at > RSQAV_Touch.BANDS) return 0;
		double k = clamp(at - 0.5, 0.0, RSQAV_Touch.BANDS - 1.0);
		int i = min(int(k), RSQAV_Touch.BANDS - 2), a = (body * RSQAV_Touch.BANDS + i) * 3;
		k -= i;
		double x0 = RSQAV_Touch.Torso(a) * (1.0 - k) + RSQAV_Touch.Torso(a + 3) * k, x1 = RSQAV_Touch.Torso(a + 1) * (1.0 - k) + RSQAV_Touch.Torso(a + 4) * k;
		double rx = max(1.0, (x1 - x0) * 0.5), ry = max(1.0, RSQAV_Touch.Torso(a + 2) * (1.0 - k) + RSQAV_Touch.Torso(a + 5) * k);
		double ex = (d dot tx - (x0 + x1) * 0.5) / rx, ey = (d dot ty) / ry;
		return max(0.0, 1.0 - sqrt(ex * ex + ey * ey)) * min(rx, ry);
	}
	private double GeArmIn(Vector3 m, Vector3 w, Vector3 neck, Vector3 tx, Vector3 ty, Vector3 tz, double s)
	{
		return max(GeInRibs(m, neck, tx, ty, tz, s), max(GeInRibs(m + (w - m) * 0.33, neck, tx, ty, tz, s), GeInRibs(m + (w - m) * 0.66, neck, tx, ty, tz, s)));
	}
	private Vector3 GeElbowOut(int sd, Vector3 sh, Vector3 wrist, Vector3 hint, Vector3 neck, Vector3 tx, Vector3 ty, Vector3 tz, double s)
	{
		Vector3 u = RSQAV_M.Norm(wrist - sh, (0, 0, -1)), e = arm[sd].mid - sh, ue = u cross e, al = u * (u dot e);
		double want = 0;
		if (GeOn(GE_ELBOWS))
		{
			double was = GeArmIn(arm[sd].mid, wrist, neck, tx, ty, tz, s);
			if (was > 0)
			{
				double best = was * 0.8;                 // not worth a swing for less than a fifth of it
				for (int k = 1; k <= 10 && best > 0; k++) for (int g = -1; g <= 1; g += 2)
				{
					double a = 4.0 * k * g, d = GeArmIn(sh + (e - al) * cos(a) + ue * sin(a) + al, wrist, neck, tx, ty, tz, s);
					if (d < best) { best = d; want = a; }
				}
			}
		}
		geOutTurn[sd] += clamp(want - geOutTurn[sd], -8.0, 8.0);     // it goes there, it does not jump
		if (abs(geOutTurn[sd]) < 0.01) return hint;
		Vector3 b = hint - u * (hint dot u);
		return b * cos(geOutTurn[sd]) + (u cross b) * sin(geOutTurn[sd]);
	}

	// ------------------------------------------------------------------ 8. a nod, a shake
	// Turned back and forth four times, each at least so many degrees and no more than half a second after the last
	transient double geRef[2]; transient int geDir[2], geN4[2], geLast[2], geTold;
	private bool GeSwings(int k, double a, double amp)
	{
		double d = RSQAV_M.Wrap(a - geRef[k]);
		if (level.maptime - geLast[k] > 18) { geDir[k] = 0; geN4[k] = 0; }
		if (geDir[k] == 0)
		{
			if (abs(d) > amp) { geDir[k] = d > 0 ? 1 : -1; geRef[k] = a; geN4[k] = 1; geLast[k] = level.maptime; }
			else if (level.maptime - geLast[k] > 18) { geRef[k] = a; geLast[k] = level.maptime; }
		}
		else if (d * geDir[k] > 0) geRef[k] = a;
		else if (abs(d) > amp) { geDir[k] = -geDir[k]; geRef[k] = a; geN4[k]++; geLast[k] = level.maptime; }
		return geN4[k] >= 4;
	}
	transient Actor geMate; transient int geMateTic; transient bool geMateRead; transient class<Actor> geMateKind;
	private void GeNod(PlayerInfo p, PlayerPawn pmo)
	{
		if (!GeOn(GE_NOD)) return;
		if (!geMateRead) { geMateRead = true; String nm = /*keep*/"RSQCO_Marine"; geMateKind = nm; }
		if (!geMateKind) return;
		if ((!geMate || geMate.health <= 0) && level.maptime >= geMateTic)
		{
			geMateTic = level.maptime + 70;
			let it = ThinkerIterator.Create(geMateKind);
			geMate = Actor(it.Next());
		}
		bool yes = GeSwings(0, frHp, 7.0), no = GeSwings(1, frHy, 9.0);
		if ((!yes && !no) || level.maptime < geTold) return;
		geN4[0] = 0; geN4[1] = 0; geDir[0] = 0; geDir[1] = 0;
		if (!geMate || geMate.health <= 0 || (p.cmd.buttons & (BT_ATTACK | BT_OFFHANDATTACK))) return;
		if (pmo.Distance2D(geMate) > 700 || abs(RSQAV_M.Wrap(pmo.AngleTo(geMate) - frHy)) > 40 || !pmo.CheckSight(geMate, SF_IGNOREVISIBILITY)) return;      // (he is drawn as pieces: his own actor is invisible, and that is seen one time in five)
		geTold = level.maptime + 50;
		// both at once is a head rolling about: the bigger one is not asked for, nothing is said
		if (yes && no) return;
		EventHandler.SendNetworkEvent(yes ? /*keep*/"rsqco_come" : /*keep*/"rsqco_stay");
		GeBuzz(pmo, 0, 0.3, 3); GeBuzz(pmo, 1, 0.3, 3);
	}

	// ------------------------------------------------------------------ 9. a hand at the ear, 10. a hand over the brow
	const GE_HEARD = 1800.0;             // map units
	const GE_SEEN = 6000.0;
	transient int geEar, geBrow, geNextEar, geNextLook;
	transient Array<Actor> geNear; transient Array<Actor> geFar;
	// the hand from the eyes: forward, to its own side and up, cm
	private Vector3 GeFace(int r)
	{
		Vector3 a = geAt[r], f = (cos(frHy), sin(frHy), 0);
		return (a dot f, a dot (-f.y, f.x, 0), a.z);
	}
	private void GeSenses(PlayerInfo p, PlayerPawn pmo)
	{
		int ear = -1, brow = -1;
		geUp[0] = false; geUp[1] = false;
		for (int r = 0; r < 2; r++)
		{
			if (!geBare[r] || geGrip[r] || geTrig[r] || geSpread[r]) continue;
			Vector3 h = GeFace(r);
			// (the other hand down: both hands up at the face is a guard, or a picture being taken)
			if (geAt[1 - r].z > -14 && geAt[1 - r].Length() < 38) continue;
			if (abs(h.y) > 7 && abs(h.y) < 21 && h.x > -14 && h.x < 7 && h.z > -16 && h.z < 7) { ear = r; geUp[r] = GeOn(GE_LISTEN); }
			else if (abs(h.y) < 11 && h.x > 4 && h.x < 22 && h.z > 1 && h.z < 15) { brow = r; geUp[r] = GeOn(GE_FAR); }
		}
		geEar = ear >= 0 && GeOn(GE_LISTEN) ? geEar + 1 : 0;
		geBrow = brow >= 0 && GeOn(GE_FAR) ? geBrow + 1 : 0;
		if (geEar == 10) { GeBuzz(pmo, ear, 0.35, 4); geNextEar = level.maptime + 6; geNear.Clear(); }
		if (geEar >= 10 && level.maptime >= geNextEar) GeHear(pmo, ear);
		if (geBrow == 7) { GeBuzz(pmo, brow, 0.35, 4); geNextLook = 0; }
		if (geBrow >= 7) GeSee(pmo);
	}
	// the living that would harm you, the nearest first, `most` of them
	private void GeFind(PlayerPawn pmo, Array<Actor> into, double from, double to, int most, bool seen)
	{
		into.Clear();
		Array<double> dist;
		let it = ThinkerIterator.Create("Actor", Thinker.STAT_DEFAULT);
		Actor a;
		while ((a = Actor(it.Next())) != null)
		{
			if (!a.bIsMonster || a.health <= 0 || a.bFriendly || a.bCorpse || a.bDormant || a.bNoInteraction) continue;
			double d = pmo.Distance3D(a);
			if (d < from || d > to || (into.Size() >= most && d >= dist[most - 1])) continue;
			if (seen && (abs(RSQAV_M.Wrap(pmo.AngleTo(a) - frHy)) > 50 || !pmo.CheckSight(a))) continue;
			int i = 0;
			while (i < dist.Size() && dist[i] < d) i++;
			dist.Insert(i, d); into.Insert(i, a);
			if (into.Size() > most) { into.Resize(most); dist.Resize(most); }
		}
	}
	// one at a time, nearest first, and round again: each from its own way, 3 m off, quieter the further it is
	private void GeHear(PlayerPawn pmo, int role)
	{
		Actor m = null;
		while (geNear.Size() > 0 && !m) { m = geNear[0]; geNear.Delete(0); if (m && m.health <= 0) m = null; }
		if (!m)
		{
			GeFind(pmo, geNear, 0, GE_HEARD, 5, false);
			geNextEar = level.maptime + (geNear.Size() ? 10 : 35);
			return;
		}
		geNextEar = level.maptime + 26;
		Sound s = m.ActiveSound ? m.ActiveSound : m.SeeSound ? m.SeeSound : m.PainSound;
		if (!s) return;
		Vector3 eye = (pmo.pos.xy, pmo.player.viewz), d = Level.Vec3Diff(eye, m.pos + (0, 0, m.height * 0.6));
		double far = d.Length();
		if (far < 1) return;
		let e = Actor.Spawn("RSQAV_Echo", eye + d / far * min(far, 100.0));
		if (e) e.A_StartSound(s, CHAN_BODY, 0, clamp(1.0 - far / (GE_HEARD * 1.25), 0.2, 1.0), ATTN_NORM);
		GeBuzz(pmo, role, clamp(0.6 - far / GE_HEARD * 0.5, 0.1, 0.6), 2);
	}
	private void GeSee(PlayerPawn pmo)
	{
		if (level.maptime >= geNextLook) { GeFind(pmo, geFar, 400, GE_SEEN, 10, true); geNextLook = level.maptime + 18; }
		if (level.maptime % 3) return;
		for (int i = 0; i < geFar.Size(); i++)
		{
			let m = geFar[i];
			if (!m || m.health <= 0) continue;
			Vector3 d = Level.Vec3Diff(pmo.pos, m.pos + (0, 0, m.height * 1.12));
			// as big to the eye however far off it is
			pmo.A_SpawnParticle("ffb020", SPF_FULLBRIGHT, 5, clamp(d.Length() * 0.011, 5, 60), 0, d.x, d.y, d.z, 0, 0, 0, 0, 0, 0, 0.85, 0.08);
		}
	}

	// ------------------------------------------------------------------ 11. a hand on the wound
	transient bool geOnChest[2]; transient double geCalm;
	private void GeChest(PlayerPawn pmo, bool tracked)
	{
		bool held = false;
		Vector3 fw = (cos(bodyYaw), sin(bodyYaw), 0);
		for (int r = 0; r < 2; r++)
		{
			geOnChest[r] = false;
			if (!tracked || !geBare[r]) continue;
			Vector3 v = frEye + geAt[r] * frCm;
			bool ok; Vector3 q, n;
			[ok, q, n] = GeBody(v, frS);
			double up = (v.z - frNeck.z) / frS;
			geOnChest[r] = ok && up > -24 && up < -1 && (n dot fw) > 0.35 && (((v - q) dot n) < 14.0 * frCm);          // (the controller, with a hand round it: its middle is 12 cm off when the fingers are on)
			held = held || geOnChest[r];
		}
		bool on = held && pulseAlpha > 0 && GeOn(GE_WOUND);
		if (on && geCalm <= 0) for (int r = 0; r < 2; r++) if (geOnChest[r]) GeBuzz(pmo, r, 0.4, 4);
		geCalm = clamp(geCalm + (on ? 0.04 : -0.012), 0.0, 1.0);        // quiet in under a second, and it stays a while after
		pulseAlpha *= 1.0 - 0.92 * geCalm;
		if (pulseAlpha < 0.012) pulseAlpha = 0;
	}

	// ------------------------------------------------------------------ 12. wipe it off
	const GE_STROKES = 60.0;             // cm of rubbing for each step cleaner
	transient int geClean[3], geHealth;  // 0 the right arm, 1 the left, 2 the torso: how many steps cleaner than your health says
	transient double geRub[3];
	int GeLevel(int side) { return GeOn(GE_WIPE) ? max(0, RSQAV_Skins.Of(side, hurt) - geClean[side]) : RSQAV_Skins.Of(side, hurt); }
	private void GeWipe(PlayerPawn pmo)
	{
		if (pmo.health < geHealth) for (int i = 0; i < 3; i++) { geClean[i] = 0; geRub[i] = 0; }
		geHealth = pmo.health;
		geRubs[0] = false; geRubs[1] = false;
		if (hurt == 0 || !GeOn(GE_WIPE)) return;
		bool rightMain = !(cvScheme != null && cvScheme.GetInt() >= 10);
		for (int r = 0; r < 2; r++)
		{
			if (!geBare[r] || geFast[r] < 0.7) continue;
			int area = -1;
			int o = (r == 0) == rightMain ? 1 : 0;               // the other arm (0 the right, 1 the left)
			Vector3 v = frEye + geAt[r] * frCm;
			if (arm[o] != null && parts[o ? P_FARM_L : P_FARM_R] != null)
			{
				Vector3 c = arm[o].end - arm[o].mid, d = v - arm[o].mid;
				double l2 = c dot c;
				if (l2 > 1)
				{
					double t = (d dot c) / l2;
					if (t > -0.1 && t < 1.05 && (d - c * t).Length() < 16.0 * frCm) area = o;
				}
			}
			if (area < 0 && geOnChest[r]) area = 2;
			if (area < 0 || GeLevel(area) == 0) continue;
			geRubs[r] = true;
			geRub[area] += min(geFast[r], 9.0);
			if (level.maptime % 4 == 0) GeBuzz(pmo, r, 0.12, 1);
			if (geRub[area] < GE_STROKES) continue;
			geRub[area] = 0; geClean[area]++;
			GeBuzz(pmo, r, 0.5, 4);
		}
		for (int i = 0; i < 3; i++) geRub[i] = max(0, geRub[i] - 0.25);
	}

	// ------------------------------------------------------------------ 13. the body by itself
	transient double geLp, geLr;         // the torso's lean about the neck: pitch (forward), roll
	transient double geSwell, geDip;     // the chest's breath, and how far the knees have given (visual units)
	transient Vector2 geLean, geLeanV, geKick;      // forward and to the left, degrees
	transient double geBreath, geTired, geFall, geSink, geSinkV;
	private void GeAlive(PlayerInfo p, PlayerPawn pmo)
	{
		if (!GeOn(GE_ALIVE)) { geLp = 0; geLr = 0; geSwell = 0; geDip = 0; geLean = (0, 0); geLeanV = (0, 0); geKick = (0, 0); geSink = 0; geSinkV = 0; return; }
		// how far the body went since last tic (its speed as the engine has it is not always there to read: rig, 12-24)
		Vector2 go = hasLastPawn ? pmo.pos.xy - lastPawn.xy : (0, 0);
		if (go.Length() > 40.0) go = (0, 0);
		double run = go.Length();
		// breath: fourteen a minute at rest, over thirty and deeper after a run or when badly hurt
		double goal = max(clamp((run - 6.0) / 10.0, 0.0, 1.0), lkHard);
		geTired += (max(goal, hurt >= 3 ? 0.6 : 0.0) - geTired) * (goal > geTired ? 0.012 : 0.004);
		geBreath = (geBreath + 2.4 + 3.6 * geTired) % 360.0;
		geSwell = (0.007 + 0.012 * geTired) * sin(geBreath);
		// lean: into the way you go, and a blow knocks it
		Vector2 fw = (cos(bodyYaw), sin(bodyYaw)), lf = (-fw.y, fw.x);
		bool ground = pmo.pos.z <= pmo.floorz + 1.0;
		Vector2 to = ground ? (clamp((go dot fw) * 0.22, -2.0, 3.0), clamp((go dot lf) * 0.38, -4.5, 4.5)) : (0, 0);
		geLeanV += geKick + (to - geLean) * 0.12;
		geKick = (0, 0);
		geLeanV *= 0.66;
		geLean += geLeanV;
		geLean = (clamp(geLean.x, -9.0, 9.0), clamp(geLean.y, -9.0, 9.0));
		geLp = geLean.x; geLr = -geLean.y;
		// the knees: how fast you came down
		if (!ground) geFall = min(geFall, pmo.vel.z);
		else if (geFall < -6.0) { geSinkV += clamp(-geFall * 0.30, 1.6, 5.0); geFall = 0; }
		else geFall = 0;
		geSinkV += -geSink * 0.10; geSinkV *= 0.72; geSink = clamp(geSink + geSinkV, 0.0, 9.0);
		geDip = geSink * frCm;
	}
	override void WorldThingDamaged(WorldEvent e)
	{
		// a punch of RSQ Melee's that landed: the set's own knuckles are told, the nearer hand's (blood on them, a flare under berserk)
		if (e.Thing && e.Inflictor && e.DamageSource && playeringame[consoleplayer] && e.DamageSource == players[consoleplayer].mo && e.Thing != e.DamageSource && e.Inflictor.GetClassName() == /*keep*/'RSQ_GloveFist')
		{
			let me = players[consoleplayer].mo;
			Vector3 h0 = HandNow(me, 0) - e.Inflictor.pos, h1 = HandNow(me, 1) - e.Inflictor.pos;
			int r = h1.Length() < h0.Length() ? 1 : 0;
			for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null) wristSrc[k].Landed(players[consoleplayer], r, e.Thing);
			return;
		}
		if (e.Damage <= 0 || !e.Thing || !playeringame[consoleplayer] || e.Thing != players[consoleplayer].mo) return;
		Actor by = e.Inflictor ? e.Inflictor : e.DamageSource;
		if (!by || by == e.Thing) return;
		// it shrinks toward the side it was hit on
		Vector2 d = e.Thing.Vec2To(by);
		double l = d.Length();
		if (l < 0.1) return;
		d /= l;
		Vector2 fw = (cos(bodyYaw), sin(bodyYaw));
		geKick += (d dot fw, d dot (-fw.y, fw.x)) * clamp(e.Damage * 0.35, 2.5, 6.0);
	}
}

// a line that feels for what is solid: walls, doors, steps, floors, ceilings. No actors
class RSQAV_Feeler : LineTracer
{
	// where it met something, in visual space, and which way that looks (either way round)
	bool, Vector3, Vector3 Face(double ps)
	{
		Vector3 at = (Results.HitPos.x, Results.HitPos.y, Results.HitPos.z * ps), n;
		if (Results.HitType == TRACE_HitWall && Results.HitLine)
		{
			let l = Results.HitLine;
			n = (l.delta.y, -l.delta.x, 0);
		}
		else if ((Results.HitType == TRACE_HitFloor || Results.HitType == TRACE_HitCeiling) && Results.HitSector)
		{
			n = Results.HitType == TRACE_HitFloor ? Results.HitSector.floorplane.Normal : Results.HitSector.ceilingplane.Normal;
			n.z /= ps;
		}
		else return false, at, (0, 0, 1);
		double len = n.Length();
		if (len < 0.0001) return false, at, (0, 0, 1);
		return true, at, n / len;
	}
	override ETraceStatus TraceCallback() { return TRACE_Stop; }
}
