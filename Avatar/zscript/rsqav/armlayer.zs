// THE ARM, DRAWN WITH THE HAND (2026-12-22, docs/PARITY_2026-12-22.md step 2).
//
// What you hold is drawn after the world and put on the controller every FRAME. The body's pieces are actors: they move 35
// times a second and are smoothed between tics, so when you swing, the arm trails the hand and the wrist opens. The engine
// asks a weapon where each of its layers goes every frame, moves and turns both (Weapon.ModifyBobLayer3D; hw_weapon.cpp
// PreparePlayerSprites3D). So the forearm and the upper arm are two layers of the weapon in that hand, and the arm is solved
// again every frame, here, from where the controller is in that frame. The seam goes from the wrist to the shoulder, which
// follows the torso.
//
// WHAT A WEAPON NEEDS: it is named in own.zs (ArmLayer), its ModifyBobLayer3D hands these layers on (Place3D), and it has the
// MODELDEF blocks tools/armlayer.py writes (a held model belongs to the class that draws it). Any other weapon keeps the
// arms as they were. The actors are still there for mirrors, where no held model is ever drawn.
//
// A LAYER CANNOT BE SCALED, only moved and turned, and your arm's length depends on your height. So the two models carry
// their length in 26 frames, LEN_LO to LEN_HI times the length at a 1.65 m eye, and the solve uses exactly the length drawn.
class RSQAV_ArmSkins : Weapon        // a Weapon only because its states have to be good for a weapon's layer; never given
{
	Default { +WEAPON.CHEATNOTWEAPON +WEAPON.NOAUTOSWITCHTO +WEAPON.WIMPY_WEAPON Weapon.SlotNumber -1; }
	States
	{
	Spawn:
	Ready:
	Select:
	Deselect:
	Fire:
		RQAU A -1;
		RQAF A -1;
		Stop;
	}
}

class RSQAV_ArmNow play
{
	const FIRST = 71270;                 // the layers: 71270 the main hand's upper arm, 71271 its forearm, 71272 and 71273 the other's
	const LAST = 71273;
	const LEN_LO = 0.90;
	const LEN_HI = 1.60;
	const STEPS = 25;
	const EYE_CM = 165.0;

	// what the tic's solve leaves for the frames in between: 0 the tic before, 1 this one
	bool on, has;
	int hand;                            // 0 the main hand, 1 the other: whose controller the layers ride on
	int from;                            // whose controller the drawn hand rides on
	bool left, fromLeft;                 // sides
	Vector3 sh0, sh1;                    // the shoulder, visual space
	Vector3 hint0, hint1;                // where the elbow wants to be
	Vector3 at0, at1;                    // the wrist in that controller's frame, centimetres, a right hand's
	double tw0, tw1;                     // the forearm's twist
	double l1, l2;                       // the bones as drawn, visual units
	double cm, hs, ps;                   // a centimetre in visual units; the same for a held model; the pixel stretch
	int frame;
	Weapon skinOn; int skinKey;          // the picture last given, and to which weapon (skins.zs)

	void Keep(Vector3 sh, Vector3 hint, Vector3 at, double tw)
	{
		if (!has) { sh0 = sh; hint0 = hint; at0 = at; tw0 = tw; }
		else { sh0 = sh1; hint0 = hint1; at0 = at1; tw0 = tw1; }
		if ((sh - sh0).Length() > 96.0) { sh0 = sh; hint0 = hint; }        // a teleport: no streak
		if ((at - at0).Length() > 8.0) at0 = at;                           // the hand has gone to another place on the gun
		sh1 = sh; hint1 = hint; at1 = at; tw1 = tw;
		has = true;
	}

	// the length to draw, out of the 26 there are: `f` times the length at a 1.65 m eye
	double Length(double f)
	{
		double k = STEPS * log(max(f, 0.01) / LEN_LO) / log(LEN_HI / LEN_LO);
		frame = clamp(int(k + 0.5), 0, STEPS);
		return LEN_LO * exp(log(LEN_HI / LEN_LO) * frame / STEPS);
	}

	// ------------------------------------------------------------------ a frame

	ui int seenTic;
	ui double seenF;
	ui Vector3 uT, uR, fT, fR;
	ui Vector3 pivot;                    // the fixed point this weapon's layers turn about (Weapon.ModifyBobPivotLayer3D): a gun that kicks about the wrist has one

	// a controller in visual space, now: where it is and its three axes. The engine writes these fields every frame, against
	// the pawn's place this tic; the view runs between the last tic's place and this one's, so that is put right here.
	private static ui Vector3, Vector3, Vector3, Vector3 Controller(PlayerPawn pmo, int which, double f, double ps)
	{
		Vector3 raw = which == 0 ? pmo.AttackPos : pmo.OffhandPos;
		double a = (which == 0 ? pmo.AttackAngle : pmo.OffhandAngle) + 90.0;
		double p = -(which == 0 ? pmo.AttackPitch : pmo.OffhandPitch);
		double r = RSQAV_M.ROLL_SIGN * (which == 0 ? pmo.AttackRoll : pmo.OffhandRoll);
		Vector3 back = (pmo.prev - pmo.pos) * (1.0 - f);
		if (back.Length() > 64.0) back = (0, 0, 0);
		return (raw.x + back.x, raw.y + back.y, raw.z * ps), RSQAV_M.AxX(a, p), RSQAV_M.AxY(a, p, r), RSQAV_M.AxZ(a, p, r);
	}

	// A piece whose origin is at `o` and whose axes are ax, ay, az, as the move and the turn ModifyBobLayer3D returns, for a
	// model drawn with Scale -1 1 1, Offset 0 -30 -5 on the controller c (models.cpp RenderHUDModel, written out in
	// docs/STANDARD.md "The arm layer"). The left hand's layers are drawn mirrored, with the right arm's model.
	private ui Vector3, Vector3 Turn(Vector3 o, Vector3 ax, Vector3 ay, Vector3 az, Vector3 c, Vector3 cx, Vector3 cy, Vector3 cz)
	{
		Vector3 d = (o - c) / cm;
		double m = left ? -1.0 : 1.0;
		if (left) ax = -ax;
		Vector3 w = (d dot cx, (d dot cy) * m, d dot cz);
		Vector3 x = (ax dot cx, (ax dot cy) * m, ax dot cz);
		Vector3 y = (ay dot cx, (ay dot cy) * m, ay dot cz);
		Vector3 z = (az dot cx, (az dot cy) * m, az dot cz);
		// the engine's own axes for a held model: right (mirrored back), up, back = (y, z, -x)
		Vector3 c1 = (y.y, y.z, -y.x);
		Vector3 c2 = (z.y, z.z, -z.x);
		Vector3 c3 = (-x.y, -x.z, x.x);
		Vector3 lw = (w.y, w.z, -w.x);
		// the engine draws a point v at C + R(v + t - C), C the weapon's pivot: t = R'(lw - C) + C
		lw -= pivot;
		return (c1 dot lw, c2 dot lw, c3 dot lw) + pivot, (atan2(c3.x, c3.z), asin(clamp(-c3.y, -1.0, 1.0)), atan2(c1.y, c2.y));
	}

	private ui void SolveNow(PlayerPawn pmo, double f)
	{
		if (seenTic == level.maptime + 1 && seenF == f) return;       // both layers, both eyes: solved once
		seenTic = level.maptime + 1; seenF = f;
		Vector3 c, cx, cy, cz, h, hx, hy, hz;
		[c, cx, cy, cz] = Controller(pmo, hand, f, ps);
		if (from == hand) { h = c; hx = cx; hy = cy; hz = cz; }
		else [h, hx, hy, hz] = Controller(pmo, from, f, ps);
		Vector3 at = at0 + (at1 - at0) * f;
		Vector3 wrist = h + (hx * at.x + hy * (at.y * (fromLeft ? -1.0 : 1.0)) + hz * at.z) * hs;
		Vector3 sh = sh0 + (sh1 - sh0) * f;
		Vector3 hint = hint0 + (hint1 - hint0) * f;
		double tw = tw0 + RSQAV_M.Wrap(tw1 - tw0) * f;

		// the same two-bone solve as the tic's (math.zs RSQAV_Limb.Solve), with one difference: when the arm is too short this
		// frame the shoulder gives, never the wrist
		Vector3 w = wrist - sh;
		double d = w.Length();
		Vector3 wn = d > 0.000001 ? w / d : (0, 0, -1);
		double dmin = sqrt(l1 * l1 + l2 * l2 - 2.0 * l1 * l2 * cos(RSQAV_C.ARM_TH_MIN));
		double dc = clamp(d, dmin, (l1 + l2) * 0.9995);
		sh = wrist - wn * dc;
		Vector3 b = hint - wn * (hint dot wn);
		b = RSQAV_M.Norm(b, (0, 1, 0));
		double al = acos(clamp((l1 * l1 + dc * dc - l2 * l2) / (2.0 * l1 * dc), -1.0, 1.0));
		Vector3 el = sh + (b * sin(al) + wn * cos(al)) * l1;
		Vector3 u = RSQAV_M.Norm(el - sh, wn);
		Vector3 fo = RSQAV_M.Norm(wrist - el, wn);
		Vector3 hinge = wn cross b;
		Vector3 h2 = hinge * cos(tw) + (fo cross hinge) * sin(tw);

		[uT, uR] = Turn(sh, hinge, hinge cross u, -u, c, cx, cy, cz);
		[fT, fR] = Turn(el, h2, h2 cross fo, -fo, c, cx, cy, cz);
	}

	// for a weapon's ModifyBobLayer3D
	static ui Vector3, Vector3 Place3D(Weapon w, int layer, double f)
	{
		let av = RSQAV_Handler(EventHandler.Find("RSQAV_Handler"));
		let pmo = w ? PlayerPawn(w.owner) : null;
		let n = av && pmo ? av.armNow[(layer - FIRST) >> 1] : null;
		if (!n) return (0, 0, 0), (0, 0, 0);
		n.pivot = w.ModifyBobPivotLayer3D(0, f);          // (17.3 asks every layer for layer 0's)
		n.SolveNow(pmo, f);
		if ((layer - FIRST) & 1) return n.fT, n.fR;
		return n.uT, n.uR;
	}

	// ------------------------------------------------------------------ the layers themselves, a tic

	static void Show(PlayerInfo p, Weapon w, int hand, bool on, int fr)
	{
		for (int k = 0; k < 2; k++)
		{
			int id = FIRST + hand * 2 + k;
			let ps = p.FindPSprite(id);
			if (!on || !w)
			{
				if (ps) p.SetPSprite(id, null);
				continue;
			}
			if (!ps || ps.Caller != w || !ps.CurState)
			{
				ps = p.GetPSprite(id);
				if (!ps) continue;
				ps.Caller = w;
				ps.SetState(GetDefaultByType("RSQAV_ArmSkins").FindState("Ready"));
				ps = p.FindPSprite(id);
				if (!ps) continue;
				ps.bAddWeapon = false;
				ps.bAddBob = true;
			}
			ps.Sprite = Actor.GetSpriteIndex(k == 0 ? 'RQAU' : 'RQAF');
			ps.Frame = fr;
			ps.x = 0; ps.y = WEAPONTOP; ps.oldx = 0; ps.oldy = WEAPONTOP;
		}
	}
}
