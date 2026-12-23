// RSQ Companion: RSQ Avatar's limb maths and both bodies' measures. MADE BY tools/wear_avatar.py FROM RSQ Avatar (e885f121d 2026-12-23 02:47:13 -0500). DO NOT EDIT BY HAND: run the tool again.
// The same code under RSQCO_ names, so this mod stands alone and nothing collides when RSQ Avatar is loaded too.

class RSQCO_M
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

// One two-bone limb: an arm or a leg, drawn as two rigid pieces.
//
// Each piece's model has its near joint at the origin, its bone straight down -Z and the limb's hinge along X
// (tools/bake.py). So a piece needs only a place and three angles: the actor's own. This class solves the
// triangle (root, middle joint, end) and turns each bone into those angles.
class RSQCO_Seg
{
	bool hasPrev;
	double pa, pp, pr;          // last tic's angles, for the nearest-branch rule
	double angle, pitch, roll;

	// bone: unit vector along the bone, away from the body. hinge: unit, square to it.
	void Aim(Vector3 bone, Vector3 hinge)
	{
		Vector3 y = hinge cross bone;       // Y = Z x X with Z = -bone
		double ea, ep, er;
		[ea, ep, er] = RSQCO_M.AxesToEuler(hinge, y, hasPrev, pa, pp, pr);
		angle = ea; pitch = ep; roll = er;
		pa = ea; pp = ep; pr = er; hasPrev = true;
	}
}

class RSQCO_Limb
{
	double l1, l2;          // upper and lower bone, model units
	double thMin;           // the tightest the joint closes, degrees between the bones

	bool hasB;
	Vector3 pb;

	// the answer
	RSQCO_Seg upper, lower;
	Vector3 hinge;          // the pieces' X axis in the world
	Vector3 mid, end;       // where the middle and end joints are
	Vector3 fore;           // unit vector along the lower bone

	static RSQCO_Limb Create(double l1, double l2, double thMin)
	{
		let o = new("RSQCO_Limb");
		o.l1 = l1; o.l2 = l2; o.thMin = thMin;
		o.upper = new("RSQCO_Seg");
		o.lower = new("RSQCO_Seg");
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
		b = RSQCO_M.Norm(b, (0, 1, 0));
		pb = b; hasB = true;

		// the triangle: the middle joint is off the root-to-end line toward b
		double al = acos(clamp((a1 * a1 + dc * dc - a2 * a2) / (2.0 * a1 * dc), -1.0, 1.0));
		mid = root + (b * sin(al) + wn * cos(al)) * a1;
		end = root + wn * dc;
		Vector3 up1 = RSQCO_M.Norm(mid - root, wn);
		fore = RSQCO_M.Norm(end - mid, wn);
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

class RSQCO_C
{
	const EYEHEIGHT = 65.598287;      // sole to eye
	const ARM_TH_MIN = 22.0;     // the tightest an elbow closes, degrees between the bones
	const LEG_TH_MIN = 30.0;     // and a knee

	static clearscope Vector3 Eye() { return (5.503990, -0.000002, 3.470118); }

	static clearscope Vector3 Shoulder(int side)
	{
		if (side == 0) return (-0.333419, -6.507291, -3.890899);
		return (-0.333425, 6.518510, -3.890902);
	}

	static clearscope Vector3 Hip(int side)
	{
		if (side == 0) return (2.553764, -3.879273, -22.985651);
		return (2.553766, 3.890488, -22.985675);
	}

	static clearscope Vector3 FootRest(int side)
	{
		if (side == 0) return (1.091905, -5.925451, -55.492312);
		return (1.091887, 5.936671, -55.492331);
	}

	// in the hand piece's own space: where the wrist joint is, and the elbow's hinge axis as the bind pose has it

	static clearscope Vector3 Wrist(int side)
	{
		if (side == 0) return (-3.963174, -1.432249, 0.486564);
		return (-3.963187, 1.432241, 0.486566);
	}

	static clearscope Vector3 HandHinge(int side)
	{
		if (side == 0) return (-0.040489, -0.996939, 0.066877);
		return (0.040488, -0.996939, -0.066876);
	}

	// THE HAND'S POSES, in the order they are frames of the hand model (tools/handposes.txt): a pose's name -> its frame, or -1
	static clearscope int HandPose(String n)
	{
		static const String NAMES[] = { "open", "relax", "grip", "fist", "point", "grip_test_pistol", "grip_test_pistol_fire", "hold_slide_test_pistol" };
		for (int i = 0; i < NAMES.Size(); i++)
		{
			if (NAMES[i] ~== n) return i;
		}
		return -1;
	}

	static clearscope double ArmL1(int side)
	{
		if (side == 0) return 11.784376;
		return 11.784375;
	}

	static clearscope double ArmL2(int side)
	{
		if (side == 0) return 11.460588;
		return 11.460582;
	}

	static clearscope double LegL1(int side)
	{
		if (side == 0) return 16.621392;
		return 16.621390;
	}

	static clearscope double LegL2(int side)
	{
		if (side == 0) return 15.997576;
		return 15.997573;
	}

	static clearscope double Ankle(int side)
	{
		if (side == 0) return 6.635857;
		return 6.635837;
	}

	// THE CULL SPHERES (tools/bake.py): each piece's mesh wrapped in spheres, in the piece's own space: x, y, z, radius.
	// Piece i (RSQCO_Handler.EPart) owns spheres SPH_AT[i] up to, not including, SPH_AT[i + 1].
	static const double SPH[] = {
		-1.855, 5.010, 3.280, 2.241,
		2.940, -1.065, -26.770, 6.791,
		5.705, -8.105, -1.925, 1.856,
		8.855, 3.840, -5.185, 2.180,
		-5.925, -5.275, -6.000, 5.567,
		0.235, 6.950, -11.010, 4.932,
		7.150, -4.335, -10.925, 4.171,
		-1.500, -5.460, 2.575, 1.767,
		4.350, 5.865, -0.965, 1.610,
		8.680, -2.650, -4.070, 1.554,
		-6.960, 2.770, -1.870, 4.543,
		-4.825, 1.075, -16.650, 6.448,
		5.695, 2.830, -16.350, 5.854,
		-2.155, -9.215, -1.080, 3.007,
		-0.050, 8.860, -0.985, 2.421,
		-2.455, 0.000, 1.125, 2.834,
		1.610, -7.075, -17.740, 6.256,
		5.655, 7.790, -5.605, 3.065,
		2.375, -7.525, -9.235, 3.842,
		1.170, -6.935, 0.840, 2.193,
		9.390, 0.875, -9.100, 3.508,
		1.675, 6.375, -20.840, 8.304,
		6.790, -6.950, -5.290, 3.336,
		-4.845, -3.795, 0.215, 4.673,
		-4.860, 1.850, 3.420, 2.422,
		-6.440, 3.555, -8.795, 5.342,
		1.195, 6.490, 1.045, 1.673,
		8.920, 1.120, -4.020, 1.521,
		3.515, -9.565, -0.915, 2.310,
		6.645, 5.255, -9.115, 3.682,
		6.515, -1.575, -19.620, 6.740,
		-4.130, 7.740, -4.340, 2.892,
		6.740, 5.845, -3.245, 1.629,
		-2.620, -4.950, -11.705, 5.225,
		-1.765, -1.975, -23.060, 7.229,
		5.150, -5.740, -1.280, 1.018,
		-3.110, 5.205, 0.725, 2.982,
		-4.490, -2.610, 3.830, 2.627,
		3.385, 8.550, -2.365, 2.149,
		9.635, -1.645, -6.680, 2.180,
		3.645, -0.170, -0.095, 8.239,
		2.485, 0.000, 4.350, 6.205,
		0.290, 0.010, -11.450, 4.524,
		-2.330, -1.785, -1.960, 6.882,
		-1.295, 0.145, -3.665, 6.697,
		2.970, -2.440, -1.910, 6.559,
		-0.295, 0.010, -10.875, 4.419,
		1.755, -0.015, -3.355, 6.309,
		0.235, -0.020, -9.230, 4.053,
		0.450, 0.815, -1.310, 4.039,
		0.010, -0.025, -3.525, 5.029,
		-0.195, 1.530, -0.895, 3.583,
		0.295, -0.185, -8.920, 4.385,
		-0.145, 0.005, -4.235, 5.513,
		-1.485, -0.210, -1.075, 5.236,
		-1.490, 0.205, -1.070, 5.231,
		-0.050, -2.930, -4.750, 6.773,
		0.175, 0.060, -13.585, 6.143,
		-0.045, 0.125, -5.990, 6.922,
		0.065, -2.930, -4.750, 6.775,
		-0.165, 0.060, -13.585, 6.143,
		0.055, 0.125, -5.990, 6.922,
		-0.010, 0.705, -15.785, 5.673,
		-0.275, 0.540, -3.290, 7.121,
		-0.120, -0.830, -6.215, 7.797,
		0.025, 0.705, -15.725, 5.708,
		0.285, 0.540, -3.285, 7.118,
		0.130, -0.830, -6.215, 7.797,
		-0.390, 0.490, -3.470, 5.652,
		5.760, -0.320, -2.115, 5.544,
		-0.390, -0.500, -3.465, 5.649,
		5.765, 0.305, -2.115, 5.543
	};
	static const int SPH_AT[] = { 0, 40, 41, 42, 45, 48, 51, 54, 55, 56, 59, 62, 65, 68, 70, 72 };
}

class RSQCO_C_Doomguy
{
	const EYEHEIGHT = 67.663228;      // sole to eye
	const ARM_TH_MIN = 22.0;     // the tightest an elbow closes, degrees between the bones
	const LEG_TH_MIN = 30.0;     // and a knee

	static clearscope Vector3 Eye() { return (5.200000, 0.000000, 4.200000); }

	static clearscope Vector3 Shoulder(int side)
	{
		if (side == 0) return (-0.563437, -8.006506, -2.967933);
		return (-0.563437, 7.604199, -2.967930);
	}

	static clearscope Vector3 Hip(int side)
	{
		if (side == 0) return (1.800006, -3.798115, -23.466721);
		return (1.800004, 4.328987, -23.466725);
	}

	static clearscope Vector3 FootRest(int side)
	{
		if (side == 0) return (0.904521, -6.077512, -56.355830);
		return (0.904508, 6.608379, -56.355830);
	}

	// in the hand piece's own space: where the wrist joint is, and the elbow's hinge axis as the bind pose has it

	static clearscope Vector3 Wrist(int side)
	{
		if (side == 0) return (-6.873261, -1.741998, -0.655813);
		return (-6.873261, 1.741998, -0.655813);
	}

	static clearscope Vector3 HandHinge(int side)
	{
		if (side == 0) return (0.294007, -0.945301, 0.141304);
		return (-0.001178, -0.999828, 0.018513);
	}

	// THE HAND'S POSES, in the order they are frames of the hand model (tools/handposes.txt): a pose's name -> its frame, or -1
	static clearscope int HandPose(String n)
	{
		static const String NAMES[] = { "open", "relax", "grip", "fist", "point", "grip_test_pistol", "grip_test_pistol_fire", "hold_slide_test_pistol" };
		for (int i = 0; i < NAMES.Size(); i++)
		{
			if (NAMES[i] ~== n) return i;
		}
		return -1;
	}

	static clearscope double ArmL1(int side)
	{
		if (side == 0) return 11.780443;
		return 11.780441;
	}

	static clearscope double ArmL2(int side)
	{
		if (side == 0) return 9.048048;
		return 9.048054;
	}

	static clearscope double LegL1(int side)
	{
		if (side == 0) return 19.662510;
		return 19.662507;
	}

	static clearscope double LegL2(int side)
	{
		if (side == 0) return 13.782466;
		return 13.782465;
	}

	static clearscope double Ankle(int side)
	{
		if (side == 0) return 7.107397;
		return 7.107397;
	}

	// THE CULL SPHERES (tools/bake.py): each piece's mesh wrapped in spheres, in the piece's own space: x, y, z, radius.
	// Piece i (RSQCO_Handler.EPart) owns spheres SPH_AT[i] up to, not including, SPH_AT[i + 1].
	static const double SPH[] = {
		3.340, 4.520, -0.530, 0.000,
		1.045, -4.100, -24.235, 5.724,
		2.325, -7.460, -1.355, 2.508,
		8.135, 0.965, -8.900, 3.389,
		-5.580, -0.035, -4.725, 4.332,
		-0.600, 11.100, -3.640, 3.655,
		-2.565, -11.735, -6.620, 4.078,
		1.585, 6.420, -16.235, 5.879,
		-3.175, 3.785, 0.350, 1.463,
		-3.175, -3.850, 0.350, 1.461,
		5.155, -6.075, -6.930, 2.559,
		5.970, -0.030, -3.905, 2.073,
		-2.065, -1.690, -14.860, 5.209,
		3.310, 7.910, -7.045, 3.189,
		-0.315, -6.065, -3.725, 1.040,
		6.625, -0.035, -15.105, 4.090,
		-3.430, 6.890, -6.355, 4.053,
		0.600, 7.920, -0.420, 1.615,
		4.105, -4.975, -2.775, 1.387,
		-3.710, -6.410, -1.605, 2.819,
		-0.270, 3.500, -24.235, 5.551,
		1.090, -10.100, -6.430, 3.916,
		-0.315, 6.410, -4.845, 1.927,
		-2.885, -0.035, -0.530, 2.059,
		-3.710, 7.170, -1.760, 3.590,
		3.860, 7.125, -2.140, 1.710,
		6.840, 4.470, -5.900, 0.000,
		-0.510, -9.580, -2.025, 2.827,
		0.600, 4.015, 0.250, 0.851,
		0.600, -4.085, 0.250, 0.851,
		-4.385, -5.960, -6.355, 2.871,
		7.195, -3.040, -10.640, 3.394,
		1.475, -5.585, -16.195, 5.266,
		4.065, 3.930, -2.605, 0.537,
		4.530, 0.115, -24.260, 5.864,
		5.505, 4.945, -11.535, 2.969,
		-3.935, 1.505, -9.765, 4.701,
		3.340, -4.590, -0.530, 0.000,
		-4.305, -0.030, 0.995, 1.555,
		1.645, -7.080, -9.165, 3.783,
		2.065, -0.035, -1.035, 5.188,
		2.795, -0.040, 4.475, 7.855,
		-0.725, -0.015, -2.460, 3.770,
		0.355, 1.265, -9.855, 4.171,
		0.200, 0.135, -7.615, 5.100,
		0.360, -0.190, -2.725, 3.542,
		0.385, 1.100, -10.120, 4.068,
		-0.075, 0.135, -8.030, 5.156,
		-1.175, -0.650, -11.060, 3.983,
		0.210, -1.770, 0.920, 3.905,
		0.375, 0.825, -2.675, 5.259,
		0.735, -0.875, -11.455, 3.978,
		0.340, 0.850, -1.360, 4.298,
		-0.465, 0.245, -5.120, 5.998,
		-2.175, -0.300, -1.700, 4.776,
		-2.175, 0.300, -1.700, 4.776,
		0.685, -0.470, -1.715, 5.406,
		-0.060, -0.630, -18.660, 5.498,
		0.375, 0.330, -10.235, 7.492,
		-0.090, -0.470, -1.645, 5.403,
		0.655, -0.630, -18.600, 5.492,
		0.215, 0.335, -10.170, 7.487,
		0.510, 1.570, 3.395, 4.876,
		0.915, 0.125, -13.435, 5.274,
		-0.255, -0.900, -3.580, 7.072,
		0.040, 1.560, 3.400, 4.908,
		-0.325, 0.115, -13.430, 5.277,
		0.850, -0.910, -3.575, 7.070,
		6.375, -0.880, -4.060, 4.867,
		-1.520, -1.030, -2.710, 5.619,
		6.375, 0.290, -4.060, 4.867,
		-1.520, 0.440, -2.710, 5.619
	};
	static const int SPH_AT[] = { 0, 40, 41, 42, 45, 48, 51, 54, 55, 56, 59, 62, 65, 68, 70, 72 };
}
