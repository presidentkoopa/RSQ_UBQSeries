// RSQ_Companion -- THE BODY: RSQ Avatar's marine, worn by the companion.
//
// Owner, first message: "a fellow 3d Space Marine". 2026-12-23 05:57: "i thoguith we were buulding a 3d I SAID AVATAR LIKE TEN TMIES".
//
// FIFTEEN RIGID PIECES, the same ones RSQ Avatar puts on the player (tools/wear_avatar.py copies the models, the limb maths and
// both bodies' measures out of Avatar/ into this mod: gen_avatar.zs, MODELDEF.txt, models/rsqco). Each piece is a world actor with
// one MD3 model; an arm or a leg is two of them, solved as a triangle every tic (RSQCO_Limb.Solve). NOTHING HERE IS A DRAWN FRAME:
// a pose is where the hands and feet should be, and the limbs follow. So a new move is a few lines, not new art.
//
// THE BRAIN DOES NOT KNOW THE BODY. The marine says which way to face, what to look at, and what it is doing (marine.zs: wantYaw,
// wantLook, wantGesture). This file reads those and how the marine moved since last tic, and draws it. It never moves the marine.
//
// VISUAL SPACE, as in Avatar's maths: map x, map y, and map z times the level's pixel stretch. Place() turns it back.
//
// NOT SEEN BY ANYONE YET (2026-12-23): it compiles and the map starts. No picture of it has been taken and he has not worn it.

class RSQCO_Part : Actor
{
	Actor boss;         // the marine it is a piece of
	bool fresh;

	Default
	{
		Radius 1;
		Height 1;
		RenderRadius 16;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+INTERPOLATEANGLES
	}

	States
	{
	Spawn:
		RQCA A -1;      // a clear pixel: an actor with no sprite is thrown out before the engine looks for its model
		Stop;
	Looks:              // never entered: it makes the engine know the second body's sprite name
		RQCD A -1;
		Stop;
	}

	override void Tick()
	{
		if (boss == null) { Destroy(); return; }       // its marine is gone
		Super.Tick();
	}
}

class RSQCO_Torso : RSQCO_Part {}
class RSQCO_Collar : RSQCO_Part {}
class RSQCO_Head : RSQCO_Part {}
class RSQCO_UArmR : RSQCO_Part {}
class RSQCO_UArmL : RSQCO_Part {}
class RSQCO_FArmR : RSQCO_Part {}
class RSQCO_FArmL : RSQCO_Part {}
class RSQCO_HandR : RSQCO_Part {}
class RSQCO_HandL : RSQCO_Part {}
class RSQCO_ThighR : RSQCO_Part {}
class RSQCO_ThighL : RSQCO_Part {}
class RSQCO_ShinR : RSQCO_Part {}
class RSQCO_ShinL : RSQCO_Part {}
class RSQCO_FootR : RSQCO_Part {}
class RSQCO_FootL : RSQCO_Part {}

// which body's measures: 0 Avatar's first marine, 1 Doomguy
class RSQCO_B
{
	static clearscope double EyeHeight(int b) { return b == 1 ? RSQCO_C_Doomguy.EYEHEIGHT : RSQCO_C.EYEHEIGHT; }
	static clearscope Vector3 Eye(int b) { if (b == 1) return RSQCO_C_Doomguy.Eye(); return RSQCO_C.Eye(); }
	static clearscope Vector3 Shoulder(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.Shoulder(side); return RSQCO_C.Shoulder(side); }
	static clearscope Vector3 Hip(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.Hip(side); return RSQCO_C.Hip(side); }
	static clearscope Vector3 FootRest(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.FootRest(side); return RSQCO_C.FootRest(side); }
	static clearscope Vector3 Wrist(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.Wrist(side); return RSQCO_C.Wrist(side); }
	static clearscope Vector3 HandHinge(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.HandHinge(side); return RSQCO_C.HandHinge(side); }
	static clearscope double ArmL1(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.ArmL1(side); return RSQCO_C.ArmL1(side); }
	static clearscope double ArmL2(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.ArmL2(side); return RSQCO_C.ArmL2(side); }
	static clearscope double LegL1(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.LegL1(side); return RSQCO_C.LegL1(side); }
	static clearscope double LegL2(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.LegL2(side); return RSQCO_C.LegL2(side); }
	static clearscope double Ankle(int b, int side) { if (b == 1) return RSQCO_C_Doomguy.Ankle(side); return RSQCO_C.Ankle(side); }
}

class RSQCO_Body play
{
	enum EPiece
	{
		P_TORSO, P_COLLAR, P_HEAD,
		P_UARM_R, P_UARM_L, P_FARM_R, P_FARM_L, P_HAND_R, P_HAND_L,
		P_THIGH_R, P_THIGH_L, P_SHIN_R, P_SHIN_L, P_FOOT_R, P_FOOT_L,
		P_COUNT
	}
	// the hand's poses are frames of the hand model, in this order (gen_avatar.zs HandPose)
	enum EHand { H_OPEN, H_RELAX, H_GRIP, H_FIST, H_POINT }

	const EYE = 41.0;           // a Doom marine's eye over his soles, map units: the body is scaled to it
	const STRIDE = 11.0;        // how far a foot goes fore and aft at a run, model units
	const TURN = 14.0;          // degrees a tic the chest comes round
	const HEAD_TURN = 12.0;     // and the head
	const HEAD_SIDE = 75.0;     // how far the head turns from the chest
	const HEAD_UPDOWN = 35.0;

	RSQCO_Part part[15];
	RSQCO_Limb arm[2];
	RSQCO_Limb leg[2];
	int kind;                   // 0 Avatar's first marine, 1 Doomguy
	bool begun;

	double chestYaw, headYaw, headPitch;
	double lean;                // degrees forward
	double gaitAmp, gaitPhase;
	Vector2 gaitDir;
	Vector3 lastAt;
	double air;                 // 0 on the floor, 1 off it
	int spr;
	bool snap;                  // the marine was put somewhere else this tic: every piece lands there, none glides
	bool snapNow;

	static RSQCO_Body Create(int k)
	{
		let o = new("RSQCO_Body");
		o.kind = k == 1 ? 1 : 0;
		for (int i = 0; i < 2; i++)
		{
			o.arm[i] = RSQCO_Limb.Create(RSQCO_B.ArmL1(o.kind, i), RSQCO_B.ArmL2(o.kind, i), RSQCO_C.ARM_TH_MIN);
			o.leg[i] = RSQCO_Limb.Create(RSQCO_B.LegL1(o.kind, i), RSQCO_B.LegL2(o.kind, i), RSQCO_C.LEG_TH_MIN);
		}
		o.spr = Actor.GetSpriteIndex(o.kind == 1 ? 'RQCD' : 'RQCA');
		return o;
	}

	void Drop()
	{
		for (int i = 0; i < P_COUNT; i++)
		{
			if (part[i] != null) part[i].Destroy();
			part[i] = null;
		}
	}

	private void Place(Actor m, int i, Vector3 vis, double ang, double pit, double rol, double sc, double ps)
	{
		static const String KINDS[] = {
			"RSQCO_Torso", "RSQCO_Collar", "RSQCO_Head",
			"RSQCO_UArmR", "RSQCO_UArmL", "RSQCO_FArmR", "RSQCO_FArmL", "RSQCO_HandR", "RSQCO_HandL",
			"RSQCO_ThighR", "RSQCO_ThighL", "RSQCO_ShinR", "RSQCO_ShinL", "RSQCO_FootR", "RSQCO_FootL" };
		Vector3 mp = (vis.x, vis.y, vis.z / ps);
		let a = part[i];
		if (a == null)
		{
			a = RSQCO_Part(Actor.Spawn((class<Actor>)(KINDS[i]), mp, NO_REPLACE));
			if (a == null) return;
			a.boss = m;
			a.fresh = true;
			part[i] = a;
		}
		a.Scale = (sc, sc);
		a.angle = ang;
		a.pitch = pit;
		a.roll = rol;
		// a new piece, or the marine was put somewhere else: land there, do not streak across the map
		bool jump = a.fresh || snapNow || (mp - a.pos).Length() > 96.0;
		a.SetOrigin(mp, !jump);
		a.fresh = false;
		if (a.sprite != spr) a.sprite = spr;
	}

	// m: the marine. face: which way its chest should go. look: a point in the map its head should turn to. doing: 0 idle, 1 walking, 2 a hand up, 3 a nod, 4 a shake of the head
	void Pose(Actor m, double face, Vector3 look, int doing)
	{
		double ps = level.pixelstretch;
		if (ps < 0.1) ps = 1.2;
		double sc = EYE * ps / RSQCO_B.EyeHeight(kind);         // model units to visual units
		double hs = EYE * ps / RSQCO_C.EYEHEIGHT;               // the same for the hands, which are the first body's on both

		// ---- how it moved since last tic
		snapNow = snap; snap = false;
		Vector3 moved = (begun && !snapNow) ? m.pos - lastAt : (0, 0, 0);
		if (moved.Length() > 64.0) moved = (0, 0, 0);          // put somewhere else: that is not a stride
		lastAt = m.pos;
		double speed = moved.xy.Length();
		bool down = m.pos.z <= m.floorz + 2.0 || m.bOnMobj;
		air += ((down ? 0.0 : 1.0) - air) * 0.4;

		// ---- chest and head
		if (!begun) { chestYaw = face; headYaw = face; headPitch = 0; begun = true; }
		chestYaw += clamp(Actor.DeltaAngle(chestYaw, face), -TURN, TURN);
		Vector3 eyeAt = m.pos + (0, 0, EYE);
		Vector3 toLook = look - eyeAt;
		double side = 0, updown = 0;
		if (toLook.xy.Length() > 8.0)
		{
			side = Actor.DeltaAngle(chestYaw, atan2(toLook.y, toLook.x));
			if (abs(side) > 120.0) side = 0;                    // behind it: it looks ahead, it does not wring its neck
			updown = clamp(-atan2(toLook.z, toLook.xy.Length()), -HEAD_UPDOWN, HEAD_UPDOWN);
		}
		side = clamp(side, -HEAD_SIDE, HEAD_SIDE);
		if (doing == 4) side += 28.0 * sin(level.maptime * 45.0);     // a shake of the head: no
		if (doing == 3) updown = min(updown + 24.0, 40.0);         // a nod: the chin goes down while the marine says so, and comes back
		headYaw += clamp(Actor.DeltaAngle(headYaw, chestYaw + side), -HEAD_TURN, HEAD_TURN);
		headPitch += clamp(updown - headPitch, -6.0, 6.0);

		Vector3 fw = (cos(chestYaw), sin(chestYaw), 0);
		Vector3 lf = (-fw.y, fw.x, 0);
		Vector3 up = (0, 0, 1);

		// ---- the stride. A step is as long as the speed asks, up to STRIDE; the pace is a man's, not a strobe
		if (speed > 0.3) gaitDir = moved.xy / speed;
		double want = down ? min(speed * 1.5, STRIDE) * sc : 0;
		gaitAmp += (want - gaitAmp) * 0.3;
		if (speed > 0.3 && down) gaitPhase = (gaitPhase + clamp(8.0 + speed * 1.2, 0.0, 26.0)) % 360.0;
		double run = clamp(gaitAmp / (STRIDE * sc), 0.0, 1.0);  // 0 standing, 1 flat out
		double ahead = speed > 0.3 ? (gaitDir.x * fw.x + gaitDir.y * fw.y) : 0;
		lean += (clamp(run * 7.0 * ahead, -3.0, 7.0) - lean) * 0.25;

		// ---- where the neck is: over the feet, down a little with each step, a breath when it stands
		Vector3 e = RSQCO_B.Eye(kind);
		double breath = sin(level.maptime * 3.2) * 0.25 * (1.0 - run);
		double sink = (run * 1.6 + abs(sin(gaitPhase)) * run * 1.1 - breath) * sc;
		Vector3 feet = (m.pos.x, m.pos.y, m.pos.z * ps);
		Vector3 under = feet - fw * (1.1 * sc);                 // the feet stand a little ahead of the neck in the model
		Vector3 neck = under + up * ((RSQCO_B.EyeHeight(kind) - e.z) * sc - sink) + fw * (sin(lean) * 23.0 * sc);

		// the chest's own axes, leaning
		Vector3 tx = RSQCO_M.AxX(chestYaw, lean);
		Vector3 ty = RSQCO_M.AxY(chestYaw, lean, 0);
		Vector3 tz = RSQCO_M.AxZ(chestYaw, lean, 0);

		Place(m, P_TORSO, neck, chestYaw, lean, 0, sc, ps);
		Place(m, P_COLLAR, neck, chestYaw, lean, 0, sc, ps);
		Place(m, P_HEAD, neck, headYaw, headPitch, 0, sc, ps);

		// ---- the arms: they hang, and swing against the legs
		for (int sd = 0; sd < 2; sd++)
		{
			double sign = sd == 0 ? -1.0 : 1.0;
			Vector3 shc = RSQCO_B.Shoulder(kind, sd);
			Vector3 sh = neck + (tx * shc.x + ty * shc.y + tz * shc.z) * sc;
			double ph = gaitPhase + (sd == 0 ? 0.0 : 180.0);
			double sw = -sin(ph) * run;                         // forward when this side's leg is back
			Vector3 handAt = sh + (fw * (2.0 + 3.0 * run + sw * 7.0) + lf * (sign * (3.5 + air * 5.0)) - up * (21.0 - 5.0 * run - abs(sw) * 2.5 - air * 6.0)) * sc;
			double ha = chestYaw;
			double hpi = 80.0 - sw * 25.0 - run * 15.0;
			double hr = 0;
			int fingers = run > 0.5 ? H_FIST : H_RELAX;
			if (doing == 2 && sd == 1 && run < 0.2)
			{
				// waiting on a door or a lift, or told to stay: the left hand comes up, open
				// (seen on the rig 06:50 at chest height: it read as a hand at the belt. Now at the shoulder, fingers up)
				handAt = sh + (fw * 11.0 + lf * 3.0 - up * 1.0) * sc;
				hpi = -72.0;
				fingers = H_OPEN;
			}

			Vector3 ax = RSQCO_M.AxX(ha, hpi);
			Vector3 ay = RSQCO_M.AxY(ha, hpi, hr);
			Vector3 az = RSQCO_M.AxZ(ha, hpi, hr);
			// BOTH MARINES WEAR THE FIRST BODY'S HANDS: Doomguy's are its gauntlets in his green, as on the avatar the owner wears
			// (tools/wear_avatar.py). So the wrist's place in the hand, its hinge and the hand's size are the first body's.
			Vector3 wr = RSQCO_C.Wrist(sd);
			Vector3 wrist = handAt + (ax * wr.x + ay * wr.y + az * wr.z) * hs;
			Vector3 hint = lf * (sign * 0.55) - up - fw * 0.35 - az * 0.45;      // elbows out and back
			arm[sd].Solve(sh, wrist, hint, sc, 0);
			Vector3 kh = RSQCO_C.HandHinge(sd);
			double tw = clamp(arm[sd].HandTwist(ax * kh.x + ay * kh.y + az * kh.z), -120.0, 120.0);
			arm[sd].Solve(sh, wrist, hint, sc, tw * 0.5);       // the forearm turns half way to its hand

			Place(m, sd == 0 ? P_UARM_R : P_UARM_L, sh, arm[sd].upper.angle, arm[sd].upper.pitch, arm[sd].upper.roll, sc, ps);
			Place(m, sd == 0 ? P_FARM_R : P_FARM_L, arm[sd].mid, arm[sd].lower.angle, arm[sd].lower.pitch, arm[sd].lower.roll, sc, ps);
			int ph_ = sd == 0 ? P_HAND_R : P_HAND_L;
			Place(m, ph_, handAt, ha, hpi, hr, hs, ps);
			if (part[ph_] != null) part[ph_].frame = fingers;
		}

		// ---- the legs: each foot goes out and back along the way it walks, and lifts on the way forward
		Vector3 way = (gaitDir.x, gaitDir.y, 0);
		for (int sd = 0; sd < 2; sd++)
		{
			double sign = sd == 0 ? -1.0 : 1.0;
			Vector3 hc = RSQCO_B.Hip(kind, sd);
			Vector3 hipAt = neck + (tx * hc.x + ty * hc.y + tz * hc.z) * sc;
			Vector3 fr = RSQCO_B.FootRest(kind, sd);
			Vector3 rest = under + (fw * fr.x + lf * fr.y) * sc;
			double ph = gaitPhase + (sd == 0 ? 0.0 : 180.0);
			double swing = gaitAmp * sin(ph);
			double lift = max(0.0, cos(ph)) * gaitAmp * 0.45 + air * 6.0 * sc;
			Vector3 ankle = (rest.x, rest.y, feet.z + RSQCO_B.Ankle(kind, sd) * sc + lift) + way * swing;
			double fyaw = chestYaw + sign * 7.0;
			Vector3 ff = (cos(fyaw), sin(fyaw), 0);
			Vector3 knee = ff + fw * 0.25 + lf * (sign * 0.12);     // knees point where the feet point
			leg[sd].Solve(hipAt, ankle, knee, sc, 0);

			Place(m, sd == 0 ? P_THIGH_R : P_THIGH_L, hipAt, leg[sd].upper.angle, leg[sd].upper.pitch, leg[sd].upper.roll, sc, ps);
			Place(m, sd == 0 ? P_SHIN_R : P_SHIN_L, leg[sd].mid, leg[sd].lower.angle, leg[sd].lower.pitch, leg[sd].lower.roll, sc, ps);
			Place(m, sd == 0 ? P_FOOT_R : P_FOOT_L, leg[sd].end, fyaw, 0, 0, sc, ps);
		}
	}
}
