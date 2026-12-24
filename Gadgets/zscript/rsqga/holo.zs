// RSQ Gadgets -- THE HOLOGRAM (owner 2026-12-24: "look at RSQ Avatar for Hologram"). IT IS YOU: RSQ Avatar's marine, the one you wear if that mod is loaded
// (its rsqav_body), else Doomguy, and it does what you do, as you do it. Your head, your two hands, how low you crouch and your walk are put on it every
// tic, turned to where IT faces: point at a monster and it points at its own. With no headset, or a marine who is not a player behind it, it stands and
// now and then holds an arm out at them.
//
// The pieces, the arm and leg maths and the measures are Avatar's (holo_avatar.zs, tools/holo.py); how a controller becomes a hand and a walk becomes
// steps is as Avatar's handler.zs SolveBody does it. The look is the lab's RS_Hologram.fp: the dark lines are holes, so nothing is blended.
//
// VISUAL SPACE: map x, map y, and map z times the level's pixel stretch.

// what they see: SHOOTABLE so a monster keeps it for a target, NOINTERACTION so every shot goes through
class RSQGA_Holo : Actor
{
	const EYE_UP = 41.0;				// a marine's eye over his soles, map units
	const REAL = 0.875;				// a real metre is 34 map units; the body is 41 x 1.2 over its 165 cm to the eye, 29.8 a metre
	const TURN = 35.0;				// your head turns this far before your body follows (Avatar's rsqav_body_turn)
	bool low;
	int age, tauntTill, kind;
	RSQGA_HoloPart part[15];
	RSQGA_AV_Limb arm[2], leg[2];
	double bodyYaw, gaitAmp, gaitPhase;
	bool begun;
	Vector3 was;

	Default
	{
		Radius 16; Height 56; Health 1000;
		+NOINTERACTION +NOBLOCKMAP +NOTELEPORT +NODAMAGE +NOBLOOD +DONTTHRUST +SHOOTABLE +NOTAUTOAIMED +INTERPOLATEANGLES
	}
	States { Spawn: TNT1 A -1; Stop; }
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle) { return 0; }
	void Taunt() { tauntTill = age + 70; }

	// ---- the two marines' measures
	double EyeHigh() { return kind ? RSQGA_AV_C_Doomguy.EYEHEIGHT : RSQGA_AV_C.EYEHEIGHT; }
	Vector3 EyeIn() { if (kind) return RSQGA_AV_C_Doomguy.Eye(); return RSQGA_AV_C.Eye(); }
	Vector3 MyShoulder(int s) { if (kind) return RSQGA_AV_C_Doomguy.Shoulder(s); return RSQGA_AV_C.Shoulder(s); }
	Vector3 MyHip(int s) { if (kind) return RSQGA_AV_C_Doomguy.Hip(s); return RSQGA_AV_C.Hip(s); }
	Vector3 MyFootRest(int s) { if (kind) return RSQGA_AV_C_Doomguy.FootRest(s); return RSQGA_AV_C.FootRest(s); }
	Vector3 MyWrist(int s) { if (kind) return RSQGA_AV_C_Doomguy.Wrist(s); return RSQGA_AV_C.Wrist(s); }
	Vector3 MyHandHinge(int s) { if (kind) return RSQGA_AV_C_Doomguy.HandHinge(s); return RSQGA_AV_C.HandHinge(s); }

	void Make()
	{
		// the marine its owner wears: Avatar's own setting, his and not this machine's; no Avatar, Doomguy
		kind = 1;
		if (target && target.player) { let c = CVar.GetCVar('rsqav_body', target.player); if (c) kind = c.GetInt() == 0 ? 0 : 1; }
		for (int i = 0; i < 2; i++)
		{
			double a1 = kind ? RSQGA_AV_C_Doomguy.ArmL1(i) : RSQGA_AV_C.ArmL1(i), a2 = kind ? RSQGA_AV_C_Doomguy.ArmL2(i) : RSQGA_AV_C.ArmL2(i);
			double l1 = kind ? RSQGA_AV_C_Doomguy.LegL1(i) : RSQGA_AV_C.LegL1(i), l2 = kind ? RSQGA_AV_C_Doomguy.LegL2(i) : RSQGA_AV_C.LegL2(i);
			arm[i] = RSQGA_AV_Limb.Create(a1, a2, RSQGA_AV_C.ARM_TH_MIN);
			leg[i] = RSQGA_AV_Limb.Create(l1, l2, RSQGA_AV_C.LEG_TH_MIN);
		}
		if (target) { bodyYaw = target.angle; was = target.pos; }
		begun = true;
	}
	override void OnDestroy()
	{
		for (int i = 0; i < 15; i++) if (part[i]) part[i].Destroy();
		Super.OnDestroy();
	}
	private void Put(int i, Vector3 v, double a, double p, double r, double sc, double ps, int fr = 0)
	{
		static const String KINDS[] = { "Torso", "Collar", "Head", "UArmR", "UArmL", "FArmR", "FArmL", "HandR", "HandL", "ThighR", "ThighL", "ShinR", "ShinL", "FootR", "FootL" };
		Vector3 at = (v.x, v.y, v.z / ps);
		let o = part[i];
		bool fresh = !o;
		if (fresh)
		{
			class<RSQGA_HoloPart> c = String.Format("RSQGA_Holo%s", KINDS[i]);
			if (!c) return;
			o = RSQGA_HoloPart(Spawn(c, at, NO_REPLACE));
			if (!o) return;
			part[i] = o;
			o.sprite = GetSpriteIndex(kind ? 'QGA2' : 'QGA1');
		}
		o.scale = (sc, sc);
		o.angle = a; o.pitch = p; o.roll = r; o.frame = fr;
		o.bInvisible = low && (age & 7) < 3;		// its last seconds: it blinks
		o.SetOrigin(at, !fresh);
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		if (!begun) Make();
		age++;
		Pose();
	}
	// d turned about the up axis
	private static Vector3 Yawed(Vector3 d, double a) { return (d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a), d.z); }

	void Pose()
	{
		double ps = level.pixelstretch;
		if (ps < 0.1) ps = 1.2;
		let pmo = PlayerPawn(target);
		bool you = pmo && pmo.player && pmo.health > 0;
		bool vr = you && RSQGA_Geo.InVR(pmo) && (pmo.AttackPos - pmo.OffhandPos).Length() > 0.05;		// (a menu open: both hands on one point)
		double sc = EYE_UP * ps / EyeHigh(), high = EYE_UP, headA = 0, headP = 0, speed = 0;
		Vector2 way = (1, 0);
		if (you)
		{
			double d = DeltaAngle(bodyYaw, pmo.angle);
			if (abs(d) > TURN) bodyYaw += d - (d > 0 ? TURN : -TURN);
			headA = DeltaAngle(bodyYaw, pmo.angle); headP = clamp(pmo.pitch, -60, 60);
			high = clamp(pmo.player.viewz - pmo.pos.z, 18, EYE_UP + 4);
			Vector3 mv = level.Vec3Diff(was, pmo.pos);
			was = pmo.pos;
			speed = mv.xy.Length();
			if (speed > 64) speed = 0;				// (a jump to a pad is no stride)
			if (speed > 0.3) { double a = VectorAngle(mv.x, mv.y) - bodyYaw; way = (cos(a), sin(a)); }
		}
		double swung = angle - bodyYaw;				// from your way to its own
		Vector3 up = (0, 0, 1), fw = (cos(angle), sin(angle), 0), lf = (-fw.y, fw.x, 0), foot = (pos.xy, pos.z * ps);

		// the head and the chest under it
		double hy = angle + headA;
		Vector3 e = EyeIn(), hx = RSQGA_AV_M.AxX(hy, headP), hyv = RSQGA_AV_M.AxY(hy, headP, 0), hz = RSQGA_AV_M.AxZ(hy, headP, 0);
		Vector3 eye = foot + fw * (e.x * sc) + up * (high * ps + (vr ? 0 : 0.25 * sin(age * 3.0)));
		Vector3 neck = eye - (hx * e.x + hyv * e.y + hz * e.z) * sc;
		Put(0, neck, angle, 0, 0, sc, ps); Put(1, neck, angle, 0, 0, sc, ps); Put(2, neck, hy, headP, 0, sc, ps);

		// the arms: to your hands, or down at its sides, or one held out at them
		bool rightMain = vr_control_scheme < 10;
		for (int sd = 0; sd < 2; sd++)
		{
			double sign = sd == 0 ? -1.0 : 1.0;
			Vector3 q = MyShoulder(sd), sh = neck + (fw * q.x + lf * q.y + up * q.z) * sc, hand;
			double ha = angle, hp = 80, hr = 0;
			int fr = 1;								// relax
			if (vr)
			{
				int h = (sd == 0) == rightMain ? 0 : 1;
				Vector3 raw = RSQGA_Geo.Pos(pmo, h), d = raw - (pmo.pos.xy, pmo.player.viewz);
				hand = foot + up * (high * ps) + fw * (e.x * sc) + Yawed((d.x, d.y, d.z * ps) * REAL, swung);
				ha = (h == 0 ? pmo.AttackAngle : pmo.OffhandAngle) + 90 + swung;
				hp = -(h == 0 ? pmo.AttackPitch : pmo.OffhandPitch);
				hr = h == 0 ? pmo.AttackRoll : pmo.OffhandRoll;
				Weapon w = h == 0 ? pmo.player.ReadyWeapon : pmo.player.OffhandWeapon;
				fr = w ? 2 : 4;						// closed on something; empty, it points
			}
			else if (sd == 0 && age < tauntTill) { hand = sh + (fw * 19.0 + up * 1.5) * sc; hp = 0; fr = 4; }
			else hand = sh + (fw * 2.0 + lf * (sign * 3.0) - up * 21.0) * sc;

			Vector3 ax = RSQGA_AV_M.AxX(ha, hp), ay = RSQGA_AV_M.AxY(ha, hp, hr), az = RSQGA_AV_M.AxZ(ha, hp, hr), wr = MyWrist(sd);
			Vector3 wrist = hand + (ax * wr.x + ay * wr.y + az * wr.z) * sc;
			// further than the arm: the shoulder gives a little, the hand comes back to the arm's end
			Vector3 far = wrist - sh;
			double l = far.Length(), full = (arm[sd].l1 + arm[sd].l2) * sc * 0.985;
			if (l > full) { sh += far / l * min(l - full, 2.2 * sc); wrist = sh + far / l * min(full, (wrist - sh).Length()); hand = wrist - (ax * wr.x + ay * wr.y + az * wr.z) * sc; }
			Vector3 hint = lf * (sign * 0.55) - up - fw * 0.35 - az * 0.45, kh = MyHandHinge(sd);
			arm[sd].Solve(sh, wrist, hint, sc, 0);
			double tw = clamp(arm[sd].HandTwist(ax * kh.x + ay * kh.y + az * kh.z), -120.0, 120.0);
			arm[sd].Solve(sh, wrist, hint, sc, tw * 0.5);
			Put(3 + sd, sh, arm[sd].upper.angle, arm[sd].upper.pitch, arm[sd].upper.roll, sc, ps);
			Put(5 + sd, arm[sd].mid, arm[sd].lower.angle, arm[sd].lower.pitch, arm[sd].lower.roll, sc, ps);
			Put(7 + sd, hand, ha, hp, hr, sc, ps, fr);
		}

		// the legs: your walk, on the spot
		gaitAmp += (min(speed * 2.2, 9.0 * sc) - gaitAmp) * 0.35;
		gaitPhase = (gaitPhase + speed / (22.0 * sc) * 180.0) % 360.0;
		Vector3 go = fw * way.x + lf * way.y;
		for (int sd = 0; sd < 2; sd++)
		{
			double sign = sd == 0 ? -1.0 : 1.0, ph = gaitPhase + (sd == 0 ? 0.0 : 180.0), fy = angle + sign * 7.0;
			double ankleUp = kind ? RSQGA_AV_C_Doomguy.Ankle(sd) : RSQGA_AV_C.Ankle(sd);
			Vector3 hc = MyHip(sd), rest = MyFootRest(sd), hip = neck + (fw * hc.x + lf * hc.y + up * hc.z) * sc;
			Vector3 ankle = foot + (fw * rest.x + lf * rest.y) * sc + up * (ankleUp * sc + max(0.0, cos(ph)) * gaitAmp * 0.35) + go * (gaitAmp * sin(ph));
			leg[sd].Solve(hip, ankle, (cos(fy), sin(fy), 0) + fw * 0.25 + lf * (sign * 0.12), sc, 0);
			Put(9 + sd, hip, leg[sd].upper.angle, leg[sd].upper.pitch, leg[sd].upper.roll, sc, ps);
			Put(11 + sd, leg[sd].mid, leg[sd].lower.angle, leg[sd].lower.pitch, leg[sd].lower.roll, sc, ps);
			Put(13 + sd, leg[sd].end, fy, 0, 0, sc, ps);
		}
	}
}

class RSQGA_HoloPart : Actor
{
	Default { Radius 1; Height 1; RenderRadius 24; +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +INTERPOLATEANGLES +BRIGHT }
	States { Spawn: QGA1 A -1; Stop; Looks: QGA1 ABCDE 0; QGA2 ABCDE 0; Stop; }		// (Looks: never entered, it names them)
}
class RSQGA_HoloTorso : RSQGA_HoloPart {}
class RSQGA_HoloCollar : RSQGA_HoloPart {}
class RSQGA_HoloHead : RSQGA_HoloPart {}
class RSQGA_HoloUArmR : RSQGA_HoloPart {}
class RSQGA_HoloUArmL : RSQGA_HoloPart {}
class RSQGA_HoloFArmR : RSQGA_HoloPart {}
class RSQGA_HoloFArmL : RSQGA_HoloPart {}
class RSQGA_HoloHandR : RSQGA_HoloPart {}
class RSQGA_HoloHandL : RSQGA_HoloPart {}
class RSQGA_HoloThighR : RSQGA_HoloPart {}
class RSQGA_HoloThighL : RSQGA_HoloPart {}
class RSQGA_HoloShinR : RSQGA_HoloPart {}
class RSQGA_HoloShinL : RSQGA_HoloPart {}
class RSQGA_HoloFootR : RSQGA_HoloPart {}
class RSQGA_HoloFootL : RSQGA_HoloPart {}
