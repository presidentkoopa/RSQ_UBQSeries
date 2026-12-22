// RSQ_Avatar -- the maths.
//
// VISUAL SPACE. Everything in this file works in map x, map y, and map z TIMES the level's pixel
// stretch. Doom draws one map unit of height 1.2 times taller than one unit of width, so a limb solved in
// raw map units comes out the wrong length whenever it is not level. In visual space a unit is the same
// length in every direction, and the models carry CORRECTPIXELSTRETCH so the engine squashes them back
// AFTER the rotation (models.cpp:154-158), which makes these angles exact.
//
// THE ANGLE CONVENTION is the engine's own, read out of RenderModel (models.cpp:166-168) and checked on the
// series' test rig with single pieces at known angles (the bench in handler.zs; docs/rig_bench.png):
//   X axis of the model = (cos p cos a, cos p sin a, sin p), with p = MINUS the actor's pitch
//   roll r turns the model's Y axis toward its Z axis: Y = cos r Y0 + sin r Z0
// The model files are right-handed: +X forward, +Y left, +Z up.

class RSQAV_M
{
	// The controller's roll as an actor's roll. Checked on the rig: a marker posed by this rule beside the same marker
	// held as a weapon, at four controller poses (docs/rig_controller_rule.png).
	const ROLL_SIGN = 1.0;

	static clearscope double Wrap(double a)
	{
		return a - 360.0 * floor((a + 180.0) / 360.0);
	}

	static clearscope Vector3 Norm(Vector3 v, Vector3 fallback)
	{
		double l = v.Length();
		if (l < 0.000001) return fallback;
		return v / l;
	}

	// The three axes a model is drawn with, for an actor's angle, pitch and roll.
	static clearscope Vector3 AxX(double a, double p)
	{
		double pm = -p;
		return (cos(pm) * cos(a), cos(pm) * sin(a), sin(pm));
	}

	static clearscope Vector3 AxY(double a, double p, double r)
	{
		double pm = -p;
		Vector3 y0 = (-sin(a), cos(a), 0);
		Vector3 z0 = (-sin(pm) * cos(a), -sin(pm) * sin(a), cos(pm));
		return y0 * cos(r) + z0 * sin(r);
	}

	static clearscope Vector3 AxZ(double a, double p, double r)
	{
		double pm = -p;
		Vector3 y0 = (-sin(a), cos(a), 0);
		Vector3 z0 = (-sin(pm) * cos(a), -sin(pm) * sin(a), cos(pm));
		return z0 * cos(r) - y0 * sin(r);
	}

	// The actor angle, pitch and roll that draw a model with these X and Y axes.
	//
	// TWO ANSWERS EXIST for every orientation (a, p, r) and (a + 180, 180 - p, r + 180), and the engine
	// interpolates each of the three numbers on its own between tics (actor.h:1493-1500). Picked
	// carelessly, an arm that swings past straight up or down flips two of them by 180 degrees in one
	// tic and the model tumbles through the interpolation. So: always the answer nearest last tic's.
	static clearscope double, double, double AxesToEuler(Vector3 x, Vector3 y, bool hasPrev, double pa, double pp, double pr)
	{
		double cz = clamp(x.z, -1.0, 1.0);
		double pm = asin(cz);
		double a = pa;
		if (x.x * x.x + x.y * x.y > 0.0000000001) a = atan2(x.y, x.x);
		else if (!hasPrev) a = 0;

		double bestA = 0, bestP = 0, bestR = 0, bestCost = 1000000000.0;
		for (int k = 0; k < 2; k++)
		{
			double aa = a;
			double pq = pm;
			if (k == 1) { aa = a + 180.0; pq = 180.0 - pm; }
			Vector3 y0 = (-sin(aa), cos(aa), 0);
			Vector3 z0 = (-sin(pq) * cos(aa), -sin(pq) * sin(aa), cos(pq));
			double r = atan2(y dot z0, y dot y0);
			double ca = Wrap(aa);
			double cp = -pq;
			double cr = Wrap(r);
			if (!hasPrev) return ca, cp, cr;
			ca = pa + Wrap(ca - pa);
			cp = pp + Wrap(cp - pp);
			cr = pr + Wrap(cr - pr);
			double cost = abs(ca - pa) + abs(cp - pp) + abs(cr - pr);
			if (cost < bestCost)
			{
				bestCost = cost; bestA = ca; bestP = cp; bestR = cr;
			}
		}
		return Wrap(bestA), Wrap(bestP), Wrap(bestR);
	}
}

// WHERE A CONTROLLER IS, ON EITHER BUILD OF QUESTZDOOM (2026-12-22, his PC: "why are arms jittery, some hands are disconnected from
// arms". Everything here had been checked on the rig, which runs the Quest's half of the engine only).
//
//                          the Quest (OpenXR, vr_mode 15)                     the PC (OpenVR through SteamVR, vr_mode 10)
//                          hw_openxrdevice.cpp SetUp                          gl_openvr.cpp SetUp
//   AttackPos X and Y      the pawn's place THIS TIC, less the controller's   the frame's own eye, already between the tics, less the
//                          offset                                             controller's offset of the frame before
//   AttackAngle, Pitch     as the gun is drawn, a steadied one's turn in it   the controller's own: a gun steadied with both hands is drawn
//                                                                             turned from hand to hand, and these fields do not say so
//
// So on the PC a frame must not carry the pawn's own step into the hand a second time (it shook the arm by a whole tic's walk), and a
// steadied gun's heading has to be worked out from the two hands, as the engine does (HandleInput_Default).
class RSQAV_Ctl
{
	static clearscope bool Pc() { return vr_mode == 10; }

	// a controller's angle, pitch and roll as an actor would have them, of the gun as it is DRAWN. d: from the main hand to the other, visual space
	static clearscope double, double, double Turn(PlayerPawn pmo, int which, Vector3 d)
	{
		double a = (which == 0 ? pmo.AttackAngle : pmo.OffhandAngle) + 90.0;
		double p = -(which == 0 ? pmo.AttackPitch : pmo.OffhandPitch);
		double r = RSQAV_M.ROLL_SIGN * (which == 0 ? pmo.AttackRoll : pmo.OffhandRoll);
		if (which == 0 && Pc() && pmo.player && (pmo.player.WeaponState & WF_TWOHANDSTABILIZED) != 0)
		{
			double flat = d.xy.Length();
			if (flat > 0.01) { a = atan2(d.y, d.x); p = -atan2(d.z, flat); }
		}
		return a, p, r;
	}
}

// One two-bone limb: an arm or a leg, drawn as two rigid pieces.
//
// Each piece's model has its near joint at the origin, its bone straight down -Z and the limb's hinge along X
// (tools/bake.py). So a piece needs only a place and three angles: the actor's own. This class solves the
// triangle (root, middle joint, end) and turns each bone into those angles.
class RSQAV_Seg
{
	bool hasPrev;
	double pa, pp, pr;          // last tic's angles, for the nearest-branch rule
	double angle, pitch, roll;

	// bone: unit vector along the bone, away from the body. hinge: unit, square to it.
	void Aim(Vector3 bone, Vector3 hinge)
	{
		Vector3 y = hinge cross bone;       // Y = Z x X with Z = -bone
		double ea, ep, er;
		[ea, ep, er] = RSQAV_M.AxesToEuler(hinge, y, hasPrev, pa, pp, pr);
		angle = ea; pitch = ep; roll = er;
		pa = ea; pp = ep; pr = er; hasPrev = true;
	}
}

// THE SLEEVE GOES WITH THE WRIST. The hand and the forearm are two stiff pieces that meet at the wrist joint, so a bent wrist opened between them on
// the outside of the bend and showed the plain ball in there ("the mesh seperates"). A stiff tube closes that gap by reaching further over the
// joint, the more the wrist bends: this is how much further, in lengths of the forearm.
// For a body in stiff armour alone (own.zs SLEEVE_REACH): a loose sleeve or a bare arm reaching so came out past the hand.
class RSQAV_Cuff
{
	const THICK = 0.20;                  // half the wrist's thickness, in forearms (5 cm of 26, armour and all)
	const EASY = 8.0;                    // degrees a wrist bends before anything shows
	const MOST = 1.0;                    // never further than this many times THICK

	static clearscope double Reach(Vector3 fore, Vector3 hand)
	{
		if (hand.Length() < 0.0001) return 0;
		double bend = acos(clamp(fore dot hand.Unit(), -1.0, 1.0)) - EASY;
		if (bend <= 0) return 0;
		return THICK * min(2.0 * tan(min(bend, 100.0) * 0.5), MOST);
	}
}

class RSQAV_Limb
{
	double l1, l2;          // upper and lower bone, model units
	double thMin;           // the tightest the joint closes, degrees between the bones

	bool hasB;
	Vector3 pb;

	// the answer
	RSQAV_Seg upper, lower;
	Vector3 hinge;          // the pieces' X axis in the world
	Vector3 mid, end;       // where the middle and end joints are
	Vector3 fore;           // unit vector along the lower bone

	static RSQAV_Limb Create(double l1, double l2, double thMin)
	{
		let o = new("RSQAV_Limb");
		o.l1 = l1; o.l2 = l2; o.thMin = thMin;
		o.upper = new("RSQAV_Seg");
		o.lower = new("RSQAV_Seg");
		return o;
	}

	// root and target in visual space; hint is roughly where the middle joint should point; s is the body scale;
	// twist turns the lower piece about its own bone (degrees), for a forearm that follows its hand
	void Solve(Vector3 root, Vector3 target, Vector3 hint, double s, double twist)
	{
		double a1 = l1 * s;
		double a2 = l2 * s;
		Vector3 w = target - root;
		double d = w.Length();
		double dmax = (a1 + a2) * 0.9995;
		double dmin = sqrt(a1 * a1 + a2 * a2 - 2.0 * a1 * a2 * cos(thMin));
		double dc = clamp(d, dmin, dmax);
		Vector3 wn = (0, 0, -1);
		if (d > 0.000001) wn = w / d;

		Vector3 b = hint - wn * (hint dot wn);
		if (b.Length() < 0.0001)
		{
			// the hint lies along the limb: keep last tic's side rather than pick one at random
			if (hasB) b = pb;
			else b = (-wn.y, wn.x, 0);
		}
		b = RSQAV_M.Norm(b, (0, 1, 0));
		pb = b; hasB = true;

		// the triangle: the middle joint is off the root-to-end line toward b
		double al = acos(clamp((a1 * a1 + dc * dc - a2 * a2) / (2.0 * a1 * dc), -1.0, 1.0));
		mid = root + (b * sin(al) + wn * cos(al)) * a1;
		end = root + wn * dc;
		Vector3 up1 = RSQAV_M.Norm(mid - root, wn);
		fore = RSQAV_M.Norm(end - mid, wn);
		hinge = wn cross b;

		upper.Aim(up1, hinge);
		// the lower piece's hinge, turned about its bone (Rodrigues; the hinge is already square to the bone)
		Vector3 h2 = hinge * cos(twist) + (fore cross hinge) * sin(twist);
		lower.Aim(fore, h2);
	}

	// How far the hand has rolled about the forearm, in degrees, from the relation the two had in the model's
	// bind pose. kWorld is the hand's idea of where the elbow hinge is. Call after Solve.
	double HandTwist(Vector3 kWorld)
	{
		Vector3 h = -hinge;                         // the elbow's anatomical hinge
		Vector3 kp = kWorld - fore * (kWorld dot fore);
		Vector3 hp = h - fore * (h dot fore);
		if (kp.Length() < 0.0001 || hp.Length() < 0.0001) return 0;
		kp = kp.Unit();
		hp = hp.Unit();
		return atan2((hp cross kp) dot fore, hp dot kp);
	}
}
