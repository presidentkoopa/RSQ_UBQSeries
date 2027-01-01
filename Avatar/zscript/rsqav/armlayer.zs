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
// A GUN STEADIED WITH BOTH HANDS. While the other hand's grip is held near the gun the engine aims it from hand to hand and draws NOTHING
// that belongs to the off-hand weapon (hw_weapon.cpp, weaponStabilised): that arm and hand were gone. So then the arm's layers belong to
// the body's own pieces instead: a layer that is not the off-hand weapon's is drawn, on the main controller, and the engine still asks the
// off-hand weapon where it goes. Those are the same models turned inside out (sprites RQBU and RQBF, a positive Scale), and HAND_LAYER is
// the body's own hand (RQBH) for when no gun says that it has the hand.
//
// WEAPONS THAT CANNOT CARRY AN ARM (Brutal Doom's: they are not ours, and are written in DECORATE) leave both arms to the pieces, in the same way: all it
// takes is an off-hand weapon that hands the layers on (own.zs ArmPieces; the Slayer's, with BD22 VR Reloaded).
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
		RQBU A -1;                       // the same for a steadied gun, and the hand
		RQBF A -1;
		RQBH A -1;
		RQDU A -1;                       // a second body's (which.zs)
		RQDF A -1;
		RQEU A -1;
		RQEF A -1;
		RQEH A -1;
		Stop;
	}
}

// WITH THE OTHER HAND EMPTY THERE IS NOBODY TO ASK (2027-01-01): a saber, the whip or a gadget in the gun hand and no weapon at all in the other, and the arm fell back to a piece of the world behind an open cuff. The engine asks whoever the
// other hand's layer belongs to (hw_weapon.cpp GetWeaponPosition3D), not the weapon the player has there, so this stands in: a layer with a clear picture, whose owner answers for the arms. The player throws such a layer out at
// the start of his tic (TickPSprites) and thinkers run after him, so it is laid again here every tic. Never in anybody's hands or pockets
class RSQAV_ArmHolder : Weapon
{
	PlayerPawn who; int askedAt;
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +INVISIBLE -SPECIAL +WEAPON.CHEATNOTWEAPON +WEAPON.NOAUTOSWITCHTO +WEAPON.WIMPY_WEAPON Weapon.SlotNumber -1; }
	States { Spawn: TNT1 A -1; Stop; Ready: Select: Deselect: Fire: RQAV A -1; Stop; }
	override void Tick()
	{
		if (!who || !who.player) { Destroy(); return; }
		if (level.maptime - askedAt > 1 || who.player.OffhandWeapon) return;
		let p = who.player;
		p.OffhandWeapon = self;                                    // (the engine makes that layer for a weapon in that hand and for nobody else: for as long as it takes to make it)
		RSQAV_ArmNow.Layer(p, PSP_OFFHANDWEAPON, self, 'RQAV', 0);
		p.OffhandWeapon = null;
	}
	override Vector3, Vector3 ModifyBobLayer3D(Vector3 translation, Vector3 rotation, int layer, double ticfrac)
	{
		if (layer < RSQAV_ArmNow.FIRST || layer > RSQAV_ArmNow.LAST) return translation, rotation;
		Vector3 t, r;
		[t, r] = RSQAV_ArmNow.Place3D(self, layer, ticfrac, who);
		return t, r;
	}
}

// the shoulders go on by your step too (rsqtr/carry.zs)
class RSQAV_ArmEar : RSQTR_CarryEar
{
	RSQAV_Handler av;
	override void Carried(Vector3 d)
	{
		if (!av) return;
		for (int i = 0; i < 2; i++)
		{
			let n = av.armNow[i];
			if (n && n.has) { Vector3 v = (d.x, d.y, d.z * n.ps); n.sh1 += v; if (n.anew) n.sh0 += v; }
		}
	}
}

class RSQAV_ArmNow play
{
	const FIRST = 71270;                 // the layers: 71270 the main hand's upper arm, 71271 its forearm, 71272 and 71273 the other's, 71274 its hand (a steadied gun)
	const HAND_LAYER = 71274;
	const GEAR_LAYER = 71275;            // and 71276: what is worn on that hand's forearm (gear.zs)
	const LAST = 71276;
	const LEN_LO = 0.90;
	const LEN_HI = 1.60;
	const STEPS = 25;
	const EYE_CM = 165.0;

	// what the tic's solve leaves for the frames in between: 0 the tic before, 1 this one
	bool on, has, anew;                  // (anew: there is no tic before this one)
	int hand;                            // 0 the main hand, 1 the other: whose controller the layers ride on
	int from;                            // whose controller the drawn hand rides on
	bool left, fromLeft;                 // sides
	Vector3 sh0, sh1;                    // the shoulder, visual space
	Vector3 hint0, hint1;                // where the elbow wants to be
	Vector3 at0, at1;                    // the wrist in that controller's frame, centimetres, a right hand's
	double tw0, tw1;                     // the forearm's twist
	double len0, len1;                   // how long the arm is, visual units a model unit: the solve's, which glides
	double b1, b2;                       // the bones, model units
	double drawn, drawnF;                // how long the pictures of it are, the upper arm's and the forearm's: the nearest of the 26 there are
	double cuff0, cuff1;                 // how far the sleeve reaches over a bent wrist, in forearms (math.zs RSQAV_Cuff)
	double cm, hs, ps;                   // a centimetre in visual units; the same for a held model; the pixel stretch
	int frame, frameF;
	bool braced;                         // the gun is steadied with this hand
	bool own;                            // a steadied gun that has not got this hand: the body's own is drawn, on its own controller
	bool plain;                          // ... and it is the set's own free hand, drawn just where the engine had it (handler.zs KeptHand)
	Vector3 pAt, pX, pY, pZ;            // where: its place (cm) and its axes in that controller's frame
	double pK;                           // what its model is scaled by (tools/armlayer.py)
	bool gear;                           // something is worn on this forearm, drawn with it (gear.zs)
	Vector3 seatAt, seatOut, seatUp; double seatSize;      // its seat, the way out and the way up in the forearm's own axes; the body's size
	Weapon skinOn; int skinKey;          // the picture last given, and to which weapon (skins.zs)

	void Keep(Vector3 sh, Vector3 hint, Vector3 at, double tw, double len, double cuff)
	{
		anew = !has;
		if (!has) { sh0 = sh; hint0 = hint; at0 = at; tw0 = tw; len0 = len; cuff0 = cuff; }
		else { sh0 = sh1; hint0 = hint1; at0 = at1; tw0 = tw1; len0 = len1; cuff0 = cuff1; }
		if ((sh - sh0).Length() > 96.0) { sh0 = sh; hint0 = hint; }        // a teleport: no streak
		if ((at - at0).Length() > 8.0) at0 = at;                           // the hand has gone to another place on the gun
		sh1 = sh; hint1 = hint; at1 = at; tw1 = tw; len1 = len; cuff1 = cuff;
		has = true;
	}

	// the length to draw, out of the 26 there are: `f` times the length at a 1.65 m eye
	double, int Length(double f, int now)
	{
		double k = STEPS * log(max(f, 0.01) / LEN_LO) / log(LEN_HI / LEN_LO);
		if (!has || abs(k - now) > 0.8) now = int(k + 0.5);            // (not back and forth between two steps for a millimetre)
		now = clamp(now, 0, STEPS);
		return LEN_LO * exp(log(LEN_HI / LEN_LO) * now / STEPS), now;
	}

	// ------------------------------------------------------------------ a frame

	ui int seenTic;
	ui double seenF;
	ui Vector3 seenA, seenB, seenC;      // the hands it was solved for: with the clock standing (a pause, a frozen world) they still move
	ui Vector3 uT, uR, fT, fR, hT, hR, gT, gR;
	ui Vector3 otherT, otherR; ui bool otherHas;      // PlaceOther's last
	ui Vector3 pivot;                    // the fixed point this weapon's layers turn about (Weapon.ModifyBobPivotLayer3D): a gun that kicks about the wrist has one

	// a controller in visual space, now: where it is and its three axes. The engine writes these fields every frame. On the Quest they are
	// written against the pawn's place this tic, while the view runs between the last tic's place and this one's: that is put right here.
	// On the PC they already stand where the view does (math.zs RSQAV_Ctl).
	private static ui Vector3, Vector3, Vector3, Vector3 Controller(PlayerPawn pmo, int which, double f, double ps)
	{
		Vector3 raw = which == 0 ? pmo.AttackPos : pmo.OffhandPos;
		Vector3 d = pmo.OffhandPos - pmo.AttackPos;
		double a, p, r;
		[a, p, r] = RSQAV_Ctl.Turn(pmo, which, (d.x, d.y, d.z * ps));
		Vector3 back = (pmo.prev - pmo.pos) * (1.0 - f);
		if (RSQAV_Ctl.Pc() || back.Length() > 64.0) back = (0, 0, 0);
		return (raw.x + back.x, raw.y + back.y, raw.z * ps), RSQAV_M.AxX(a, p), RSQAV_M.AxY(a, p, r), RSQAV_M.AxZ(a, p, r);
	}

	// A piece whose origin is at `o` and whose axes are ax, ay, az, as the move and the turn ModifyBobLayer3D returns, for a
	// model drawn with Scale -1 1 1, Offset 0 -30 -5 on the controller c (models.cpp RenderHUDModel, written out in
	// docs/STANDARD.md "The arm layer"). The left hand's layers are drawn mirrored, with the right arm's model.
	// `k`: the model's Scale, where that is not 1.
	private ui Vector3, Vector3 Turn(Vector3 o, Vector3 ax, Vector3 ay, Vector3 az, Vector3 c, Vector3 cx, Vector3 cy, Vector3 cz, double k = 1.0, bool asIs = false)
	{
		Vector3 d = (o - c) / cm;
		bool turned = left && !asIs;                                    // (asIs: a thing modelled for the side it is on)
		double m = turned ? -1.0 : 1.0;
		if (turned) ax = -ax;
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
		lw = lw / k - pivot;
		return (c1 dot lw, c2 dot lw, c3 dot lw) + pivot, (atan2(c3.x, c3.z), asin(clamp(-c3.y, -1.0, 1.0)), atan2(c1.y, c2.y));
	}

	// NO HANDS TO GO BY. With a menu open the engine writes both hands to one spot in the middle of you, and goes on drawing the gun at the controller (rig, 2026-12-24): an
	// arm solved for that stood across your view until the menu closed. A layer is placed against the controller, so what it had last is still right
	private static ui bool NoHands(PlayerPawn pmo) { return (pmo.AttackPos - pmo.OffhandPos).Length() < 0.01; }

	private ui void SolveNow(PlayerPawn pmo, double f)
	{
		if (seenTic > 0 && NoHands(pmo)) return;
		Vector3 turned = (pmo.AttackAngle + pmo.OffhandAngle * 3, pmo.AttackPitch + pmo.OffhandPitch * 3, pmo.AttackRoll + pmo.OffhandRoll * 3);
		if (seenTic == level.maptime + 1 && seenF == f && seenA == pmo.AttackPos && seenB == pmo.OffhandPos && seenC == turned) return;       // both layers, both eyes: solved once
		seenTic = level.maptime + 1; seenF = f;
		seenA = pmo.AttackPos; seenB = pmo.OffhandPos; seenC = turned;
		Vector3 c, cx, cy, cz, h, hx, hy, hz;
		[c, cx, cy, cz] = Controller(pmo, hand, f, ps);
		if (from == hand) { h = c; hx = cx; hy = cy; hz = cz; }
		else [h, hx, hy, hz] = Controller(pmo, from, f, ps);
		Vector3 at = at0 + (at1 - at0) * f;
		Vector3 wrist = h + (hx * at.x + hy * (at.y * (fromLeft ? -1.0 : 1.0)) + hz * at.z) * hs;
		Vector3 sh = sh0 + (sh1 - sh0) * f;
		Vector3 hint = hint0 + (hint1 - hint0) * f;
		double tw = tw0 + RSQAV_M.Wrap(tw1 - tw0) * f;

		double len = len0 + (len1 - len0) * f;
		double l1 = b1 * len, l2 = b2 * len;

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

		// The pictures come in 26 lengths and the arm in any: what is over or short (2 to 5 mm) goes into the elbow, inside the sleeve. Solved with
		// the pictures' own length the elbow jumped 2 to 4 cm whenever they changed (rig, 2026-12-22).
		[uT, uR] = Turn(sh, hinge, hinge cross u, -u, c, cx, cy, cz);
		[fT, fR] = Turn(wrist + fo * (l2 * (cuff0 + (cuff1 - cuff0) * f) - b2 * drawnF), h2, h2 cross fo, -fo, c, cx, cy, cz);
		if (gear)
		{
			Vector3 ey = h2 cross fo, sx = h2 * seatOut.x + ey * seatOut.y - fo * seatOut.z, sz = h2 * seatUp.x + ey * seatUp.y - fo * seatUp.z;
			[gT, gR] = Turn(el + (h2 * seatAt.x + ey * seatAt.y - fo * seatAt.z) * seatSize, sx, sz cross sx, sz, c, cx, cy, cz, EYE_CM / 160.0 / 8.0, true);
		}
		if (!own) return;
		if (plain)
		{
			// As PlaceOther below. The engine mirrors what the LEFT hand holds (hw_vrmodes.cpp 468, a weapon without NOAUTOREVERSE), so the set's
			// free hand, a Scale -1 1 1 model, is drawn unmirrored in a left hand; here it rides the main controller, and its block has Scale 1 1 1.
			Vector3 kx = hx, ky = hy;
			if (left) { kx = -hx; ky = -hy; }
			[hT, hR] = Turn(h, kx, ky, hz, c, cx, cy, cz);
			return;
		}
		// the hand is a right hand's model too, but its left one is mirrored side to side, where the arm's pieces are along the hinge
		Vector3 px = hx * pX.x + hy * pX.y + hz * pX.z, py = hx * pY.x + hy * pY.y + hz * pY.z;
		Vector3 pz = hx * pZ.x + hy * pZ.y + hz * pZ.z;
		if (left) { px = -px; py = -py; }
		[hT, hR] = Turn(h + (hx * pAt.x + hy * pAt.y + hz * pAt.z) * hs, px, py, pz, c, cx, cy, cz, pK);
	}

	// for a weapon's ModifyBobLayer3D
	static ui Vector3, Vector3 Place3D(Weapon w, int layer, double f, PlayerPawn who = null)
	{
		let av = RSQAV_Handler(EventHandler.Find("RSQAV_Handler"));
		let pmo = who ? who : w ? PlayerPawn(w.owner) : null;
		let n = av && pmo ? av.armNow[layer >= GEAR_LAYER ? layer - GEAR_LAYER : layer < FIRST + 2 ? 0 : 1] : null;
		if (!n) return (0, 0, 0), (0, 0, 0);
		n.pivot = w.ModifyBobPivotLayer3D(0, f);          // (17.3 asks every layer for layer 0's)
		n.SolveNow(pmo, f);
		if (layer == HAND_LAYER) return n.hT, n.hR;
		if (layer >= GEAR_LAYER) return n.gT, n.gR;
		if ((layer - FIRST) & 1) return n.fT, n.fR;
		return n.uT, n.uR;
	}

	// for a layer on the main controller that is to be where the OTHER controller is: a hand that the engine must not drop when a gun is steadied, or one
	// with bones in it (an animation belongs to an actor, so that hand is an actor of its own). Its model: a right hand's, Scale 1 1 1, Offset 0 -30 -5
	static ui Vector3, Vector3 PlaceOther(Weapon w, double f)
	{
		let av = RSQAV_Handler(EventHandler.Find("RSQAV_Handler"));
		let pmo = w ? PlayerPawn(w.owner) : null;
		let n = av && pmo ? av.armNow[1] : null;
		if (!n || n.cm <= 0) return (0, 0, 0), (0, 0, 0);
		if (n.otherHas && NoHands(pmo)) return n.otherT, n.otherR;
		n.pivot = w.ModifyBobPivotLayer3D(0, f);
		Vector3 c, cx, cy, cz, h, hx, hy, hz;
		[c, cx, cy, cz] = Controller(pmo, 0, f, n.ps);
		[h, hx, hy, hz] = Controller(pmo, 1, f, n.ps);
		if (n.left) { hx = -hx; hy = -hy; }                             // (Turn takes it for a piece mirrored along the hinge: a hand is, side to side)
		Vector3 t, r;
		[t, r] = n.Turn(h, hx, hy, hz, c, cx, cy, cz);
		n.otherT = t; n.otherR = r; n.otherHas = true;
		return t, r;
	}

	// ------------------------------------------------------------------ the layers themselves, a tic

	// one layer of `w`'s, or none
	static void Layer(PlayerInfo p, int id, Actor w, Name spr, int fr)
	{
		let ps = p.FindPSprite(id);
		if (!w)
		{
			if (ps) p.SetPSprite(id, null);
			return;
		}
		if (!ps || ps.Caller != w || !ps.CurState)
		{
			ps = p.GetPSprite(id);
			if (!ps) return;
			ps.Caller = w;
			ps.SetState(GetDefaultByType("RSQAV_ArmSkins").FindState("Ready"));
			ps = p.FindPSprite(id);
			if (!ps) return;
			ps.bAddWeapon = false;
			ps.bAddBob = true;
		}
		ps.Sprite = Actor.GetSpriteIndex(spr);
		ps.Frame = fr;
		ps.x = 0; ps.y = WEAPONTOP; ps.oldx = 0; ps.oldy = WEAPONTOP;
	}

	static void Show(PlayerInfo p, Weapon w, int hand, bool on, int fr, int frF)
	{
		Layer(p, FIRST + hand * 2, on ? w : null, 'RQAU', fr);
		Layer(p, FIRST + hand * 2 + 1, on ? w : null, 'RQAF', frF);
		if (hand) Layer(p, HAND_LAYER, null, 'RQBH', 0);
	}

	// the arm carried by the body's own pieces, on the main controller: the other arm while the gun is steadied (`piece` null: a gun has the hand), and
	// both arms where no weapon can carry them (own.zs ArmPieces)
	static void ByPieces(PlayerInfo p, int body, int hand, Actor upper, Actor fore, Actor piece, int fr, int frF, int pose, Name pic = 'None', int picFrame = 0)
	{
		Layer(p, FIRST + hand * 2, upper, RSQAV_B.Layer(body, 0, hand > 0), fr);
		Layer(p, FIRST + hand * 2 + 1, fore, RSQAV_B.Layer(body, 1, hand > 0), frF);
		if (hand) Layer(p, HAND_LAYER, piece, pic != 'None' ? pic : RSQAV_B.Layer(body, 2, true), pic != 'None' ? picFrame : pose);
	}
}
