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

	// wear another skin (an outfit, or his own again): the engine swaps a model's skin on a living actor
	void Fit(String path, Name skin) { A_ChangeModel("", 0, "", "", 0, path, skin); }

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

// THE GUN (tools/take_gun.py): the owner's Doom II shotgun from his Vanilla Doom VR set. Its body, its pump, its flash.
class RSQCO_GunPiece : RSQCO_Part
{
	States
	{
	Spawn:
		RQCG A -1;
		Stop;
	}
}
class RSQCO_GunBody : RSQCO_GunPiece {}
class RSQCO_GunPump : RSQCO_GunPiece {}
class RSQCO_GunFlash : RSQCO_GunPiece { Default { RenderStyle "Add"; +BRIGHT } }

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

// A CRITICALLY DAMPED SPRING, STEPPED EXACTLY, SET BY ITS HALF-LIFE. This is Daniel Holden's, from "Spring-It-On: The Game
// Developer's Spring-Roll-Call" (theorangeduck.com/page/spring-roll-call, 2021): his critical_spring_damper_exact with a
// goal that stands still and a step of one tic. It reaches its goal as fast as anything can without going past it, so
// nothing wobbles, and the half-life (tics) is the one number to tune. x: where it is. v: how fast it is going.
class RSQCO_Spring
{
	static clearscope double, double Toward(double x, double v, double goal, double halflife)
	{
		double y = (4.0 * 0.69314718056) / (halflife + 0.00001) / 2.0;
		double j0 = x - goal;
		double j1 = v + j0 * y;
		double e = exp(-y);
		return e * (j0 + j1) + goal, e * (v - j1 * y);
	}
}

class RSQCO_Body play
{
	enum EPiece
	{
		P_TORSO, P_COLLAR, P_HEAD,
		P_UARM_R, P_UARM_L, P_FARM_R, P_FARM_L, P_HAND_R, P_HAND_L,
		P_THIGH_R, P_THIGH_L, P_SHIN_R, P_SHIN_L, P_FOOT_R, P_FOOT_L,
		P_GUN, P_PUMP, P_FLASH,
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

	RSQCO_Part part[18];

	// ---- the gun. The marine says: armed, aiming and where; Fired() when it shoots. The rest is worked out here.
	const CM = 165.0;           // the body stands 165 cm to the eye, as RSQ Avatar reckons it: a centimetre of gun is EYE / CM map units
	const BLADE = 20.0;         // aiming, his chest is turned this far to the right of his aim, as a man with a long gun stands
	// WHICH GUN is the marine's to say (gun: one of guns.zs' table, or his own shotgun as one of them). Its pieces, its
	// wrists, its length and how its parts move are all the gun's own numbers. HOW HE HOLDS IT is worked out from them:
	//   H_SHOULDER  a gun with a butt: the butt in his right shoulder
	//   H_PISTOL    a short gun (its muzzle under 25 cm from the trigger): out in front of his face at arm's length
	//   H_LOW       no butt, and the grip well off the bore (12 cm and over: the chaingun, the plasma rifle, the BFG, the
	//               saw's top handle): at his right hip, both hands on it
	// THE 25, THE 12 AND WHERE THE PISTOL AND THE LOW GUN SIT ARE THIS LANE'S, set by eye on the rig.
	enum EHold { H_SHOULDER, H_PISTOL, H_LOW }
	bool armed, aiming;
	bool guard;                 // his left arm is up with a shield on it (the marine says: shield.zs)
	// ---- a saber in his right hand (the marine says: saberduel.zs). svRel: the middle of the hilt from his right shoulder; svDir: the way the
	// blade points; both along svFw (toward you), svLf (his left) and up. What came of it: svAt, svWay (visual space), svSh, svArm.
	bool saber;
	Vector3 svFw, svLf, svRel, svDir;
	double svTwist, svBend;     // his chest turned to his left, and tipped forward, degrees
	Vector3 svAt, svWay, svSh; double svArm; bool svHas;
	bool svPrev; double svA, svP, svR;
	double aimYaw, aimPitch;
	double gunUp;               // 0 carried low across the body, 1 up and aimed
	RSQCO_Gun gun, gunWas;
	Array<Actor> gpc;           // the gun's pieces, as the gun lists them
	// ATTACHMENTS (attach.zs says which; SetFits brings them): each on a mount of the gun, riding the piece the mount is on
	Array<RSQCO_GunFit> fits;
	Array<int> fitMount;
	Array<Actor> fpc;           // their pieces
	double fitLong, fitKick;    // cm the muzzle is further out; how much of the gun's jump is left (0: never set, counts as 1)
	transient Array<double> pcX, pcY, pcZ, pcP, pcR;   // where each of the gun's pieces was put this tic, and its pitch and roll
	transient Array<int> pcShow;
	int flashTics, kickTics;
	int cycleTics, cycleLen;    // a slide or a pump going back and forward after a shot
	int loadTics, loadLen;      // a reload: the magazine out and in, the barrels open and shut
	double spinDeg, spinRate;   // barrels that turn
	Vector3 muzzle;             // where the muzzle is, in the map: the marine's shots start here
	bool lhHas; double lhA, lhP, lhR;
	int sprGun;
	double low;                 // 0 on his feet, 1 down on one knee with a hand on the floor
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
	// ---- his captured moves (moves.zs)
	bool captured;              // the marine's word (rsqco_mocap): move as the filmed man moved
	transient RSQCO_Moves mv;
	double mo[38];              // the tic of the move he is in, eased: a new move is come to over a few tics, never jumped to
	bool moHas, moRun, tHas;
	int moClip, moSeam;
	double moPhase, moT;        // how far through a stride (0 to 1); and the tic of a move that is not a stride
	double cap;                 // 0 the hand-written pose, 1 the captured one
	double tA, tP, tR;          // the chest's turn last tic
	bool shotOn;                // a one-off move is being played through (DoMove)
	bool shotArm;               // ...and it is a move of his free arm (DoArm): his left arm follows the film, gun or no gun
	int shotClip;
	double shotT, shotRate, shotYaw;
	double moYaw;               // which way the captured move faces: his chest's way, or a one-off's own
	bool gHas; double gA, gP, gR;       // the carried gun's turn last tic
	int moWay;                  // how he is going against where his chest faces: 0 forward, 1 to his left, 2 to his right, 3 backward
	double moTwist;             // his chest turned this far from the way his legs go, degrees
	// ---- HIS WEIGHT (his word, 08:24: "can we get some kind of heaviness or physcs or weight to him?"; and 08:26: "did you
	// look up inertia systems ... or did you fuck around?"). Looked up, then built:
	//   - He gets up to speed and comes off it as a man does, in the MARINE (marine.zs Heft), not as a trick of drawing.
	//   - What the ground, the gun and a hit do to him is carried by three of Holden's springs (RSQCO_Spring above).
	//   - He leans by how hard he is speeding up or slowing down, as a thing with mass must.
	//   - A new move is not blended into: the old pose's misfit is carried over and dies away (inertialization: Bollo, Gears
	//     of War, GDC 2018; Holden's decay spring), so the captured motion is played exactly, not smeared.
	//   - Nothing is instant (Stress Level Zero on Boneworks: "a pure simulation where there isn't something introducing an
	//     infinite force").
	bool heavy;                 // the marine's word (rsqco_weight)
	bool steps;                 // and rsqco_steps: his boots are heard
	double stepLoud;            // ...and how loudly (tune.zs)
	double chestV;              // how fast his chest is turning
	Vector2 lastVel;            // how he moved last tic: the change is how hard he is being pushed
	double wY, wYv;             // how far his hips are pressed down, model units: a landing, each footfall
	double wP, wPv;             // how far he is tipped forward, degrees: into a start, back from a stop, a shot, a hit
	double wR, wRv;             // and to his left
	double off[38], offV[38];   // the misfit carried over from the move before, dying away
	double moWas[38], moDst[38];
	// ---- his feet stay where they are put (the legs, below)
	bool fLock[2], fCon[2], fHas[2];
	double fPt[6], fOff[6], fOffV[6], fIn[6];
	double fTurn[2];
	const UNLOCK = 4.97;        // map units: Holden's ik_unlock_radius of 0.2 m, at this body's 4.02 cm a unit (165 cm to the eye, EYE 41)
	const FOOT_HL = 3.5;        // tics: his ik_blending_halflife of 0.1 s
	const HL_SQUAT = 4.0;       // half-lives, tics
	const HL_LEAN = 3.5;
	const HL_SEAM = 3.5;
	const CLIP_HOLD = 5;
	int clipTic;
	const HL_TURN = 3.5;        // his chest's turn. (Holden fitted 0.60 s, 21 tics, to a filmed man planting and turning 180: a man with a target cannot wait that long)
	const LEAN_PER = 9.0;       // degrees he tips for each map unit a tic a tic of speeding up
	double lastVz; bool wasDown; double foot0, foot1;
	bool testFace; double testFaceYaw;      // TEST ONLY (tools/movetest): hold his chest this way while he walks
	// WHERE HE BREAKS INTO A RUN, FROM THE CAPTURE'S OWN NUMBERS (tools/mocap prints them; his leg is 20.4 map units):
	// the filmed walk covers 0.78 map units a tic and the filmed run 2.89. A Doom marine "walks" at 8 and runs at 16, which
	// for a body his size is a sprinter's pace and twice it. So the walk is only for creeping: at 9 units a tic the walk's feet
	// covered a ninth of the ground he did, and the run's cover a third. (Until 08:45 this was 9.0, a number with no reason.)
	const RUN_AT = 2.0;
	// HOW FAST HIS LEGS MAY GO: up to three times the pace they were filmed at. That is the Advanced Locomotion System's cap
	// (github dyanikoglu/ALS-Community, MIT, ALSCharacterAnimInstance.cpp CalculateStandingPlayRate: Clamp(..., 0.0f, 3.0f));
	// Source allows 10 and Half-Life has no cap (notes/MOVEMENT_REPORT.md A). His filmed run covers 2.89 map units a tic,
	// so his feet now keep up with the ground to 8.7 units a tic, a Doom marine's walk; at a run of 16 they cover 54% of it.
	// MEASURED, 10:55: his stride cannot also be made longer, as the report hoped. In every filmed stride his leg is already
	// at full reach (hip to ankle 0.96 to 1.02 of the leg), so there is nothing left to stretch. (It was 1.3 until 10:55.)
	const RATE_MAX = 3.0;
	// A landing presses him down only from this fall speed, map units a tic: ALS gates its landing at 200 cm/s
	// (CalculateLandPrediction), which is 1.42 at his 4.02 cm a unit. Below it a stair is a stair, not a landing.
	const LAND_FROM = 1.42;
	bool snapNow;
	const KEEPS = 0.004;        // map units: a piece that has moved less than this stays where it is, 0.16 mm at his size (THIS LANE'S). It is measured from where the piece
	                            // is, so nothing adds up. Putting a thing somewhere, the engine unlinks it, looks for its sector and its floor, and links it again

	// THE TABLE OF HIS FILMED MOVES, ONE FOR ALL OF THEM: 6,000 lines of text, and each marine read it for himself as he came and after every load
	static RSQCO_Moves Films()
	{
		let h = RSQCO_Handler(EventHandler.Find("RSQCO_Handler"));
		if (h == null) return RSQCO_Moves.Load();
		if (h.films == null) h.films = RSQCO_Moves.Load();
		return h.films;
	}
	// the films he stands and walks by, found by name once: 0 standing, 1 walking, 2 running, 3 backing off, 4 and 5 to his left and right
	transient RSQCO_Moves gaitsOf;
	transient int gaitClip[6];
	private int GaitOf(int i)
	{
		static const String GAITS[] = { "ready", "walk", "run", "back", "sidel", "sider" };
		if (gaitsOf != mv) { gaitsOf = mv; for (int k = 0; k < 6; k++) gaitClip[k] = mv.Find(GAITS[k]); }
		return gaitClip[i];
	}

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
		o.sprGun = Actor.GetSpriteIndex('RQCG');
		return o;
	}

	int Hold()
	{
		if (gun == null || gun.butt > 0.5) return H_SHOULDER;
		if (gun.muzzle < 25.0) return H_PISTOL;
		if (abs(gun.main.z) >= 12.0) return H_LOW;
		return H_SHOULDER;
	}

	// he has just fired: the flash, the kick, and then whatever of the gun moves. A slow gun (a pump: 30 tics a shot and
	// over) is worked after the kick, as his shotgun always was (22 tics, the pump moving in the last 14); a fast one's
	// slide goes with the shot.
	void Fired()
	{
		flashTics = 3;
		bool big = gun == null || gun.rate >= 20;
		wPv -= big ? 3.5 : 1.0; wYv += big ? 0.5 : 0.15;        // the kick goes through his shoulders into his legs
		kickTics = big ? 6 : 2;
		if (gun == null || gun.rate >= 30) { cycleLen = 22; cycleTics = 22; }
		else { cycleLen = min(4, gun.rate); cycleTics = cycleLen; }
		spinRate = 1.0;
	}

	// he strikes with the gun: it is thrown forward and comes back (marine.zs Butt)
	int jabTics;
	void Jab() { jabTics = 8; wPv += 2.5; jabOut = false; }
	// ...or, in the middle of a run of blows, from his hip at what the run is at, by his right hand (moves2.zs)
	bool jabOut;
	void Stroke() { Jab(); jabOut = true; }
	bool helper;                // on one knee beside you, getting you up (rescue.zs): his head is up, on you
	bool reach;                 // down and you are near (the marine says): his free hand is held out to you

	// he reloads: tics is how long the gun's own reload takes
	void Reloading(int tics) { loadLen = max(tics, 1); loadTics = loadLen; }

	void DropGun()
	{
		for (int i = 0; i < gpc.Size(); i++) if (gpc[i] != null) gpc[i].Destroy();
		gpc.Clear();
		DropFits();
		gunWas = null;
	}

	void DropFits()
	{
		for (int i = 0; i < fpc.Size(); i++) if (fpc[i] != null) fpc[i].Destroy();
		fpc.Clear();
	}

	// (attach.zs) what is on the gun in his hands now
	void SetFits(Array<RSQCO_GunFit> list, Array<int> mounts, double muzzleOut, double jump)
	{
		bool same = list.Size() == fits.Size();
		for (int i = 0; same && i < list.Size(); i++) if (list[i] != fits[i] || mounts[i] != fitMount[i]) same = false;
		fitLong = muzzleOut; fitKick = jump;
		if (same) return;
		DropFits();
		fits.Copy(list); fitMount.Copy(mounts);
	}

	// one attachment's piece, put where it is this tic (as GunPiece)
	private void FitPiece(Actor m, int i, Vector3 vis, double ang, double pit, double rol, double gs, double ps, bool shown)
	{
		Vector3 mp = (vis.x, vis.y, vis.z / ps);
		if (fpc.Size() != fits.Size()) fpc.Resize(fits.Size());
		Actor a = fpc[i];
		bool fresh = false;
		if (a == null)
		{
			class<Actor> c = fits[i].cls;
			if (!c) return;
			a = Actor.Spawn(c, mp, NO_REPLACE);
			if (a == null) return;
			let rp = RSQCO_Part(a);
			if (rp != null) rp.boss = m;
			a.bInterpolateAngles = true;
			fpc[i] = a;
			fresh = true;
		}
		a.Scale = (gs, gs);
		a.angle = ang; a.pitch = pit; a.roll = rol;
		a.bInvisible = !shown;
		double gone = (mp - a.pos).Length();
		bool jump = fresh || snapNow || gone > 96.0;
		if (jump || gone > KEEPS) a.SetOrigin(mp, !jump);
	}

	// from a to b as t goes from t0 to t1, starting and stopping gently
	static double Ease(double x) { x = clamp(x, 0.0, 1.0); return x * x * (3.0 - 2.0 * x); }
	static Vector3 Seg(Vector3 a, Vector3 b, double t, double t0, double t1) { return a + (b - a) * Ease((t - t0) / (t1 - t0)); }
	bool rlOn, rlGrip;          // reloading: his left hand is off the gun, at rlWrist; rlGrip: it holds something
	Vector3 rlWrist;

	// one piece of the gun, put where it is this tic
	private void GunPiece(Actor m, int k, Vector3 vis, double ang, double pit, double rol, double gs, double ps, bool shown)
	{
		Vector3 mp = (vis.x, vis.y, vis.z / ps);
		Actor a = gpc[k];
		bool fresh = false;
		if (a == null)
		{
			class<Actor> c = gun.pieces[k].cls;
			if (!c) return;
			a = Actor.Spawn(c, mp, NO_REPLACE);
			if (a == null) return;
			let rp = RSQCO_Part(a);
			if (rp != null) rp.boss = m;                            // one of his own pieces: it goes when he goes
			a.bInterpolateAngles = true;
			gpc[k] = a;
			fresh = true;
		}
		a.Scale = (gs, gs);
		a.angle = ang; a.pitch = pit; a.roll = rol;
		a.bInvisible = !shown;
		double gone = (mp - a.pos).Length();
		bool jump = fresh || snapNow || gone > 96.0;
		if (jump || gone > KEEPS) a.SetOrigin(mp, !jump);
	}

	// A ONE-OFF MOVE, played through once over whatever he was doing: a dive roll, getting up. yaw: which way it faces in
	// the map. rate: 1 is the pace it was filmed at. Nothing happens if the table has no such move.
	void DoMove(String name, double yaw, double rate)
	{
		if (!captured) return;
		if (mv == null) mv = Films();
		if (!mv.ok) return;
		int c = mv.Find(name);
		if (c < 0) return;
		shotOn = true; shotClip = c; shotT = 0; shotRate = rate; shotYaw = yaw;
		shotArm = false;
	}

	// A ONE-OFF MOVE OF HIS FREE ARM (owner 2026-12-23 14:52: "get that throwing move in. What about slashing and whip
	// cracking? Or melee"): a throw, a punch, a cut, a whip's crack, a wave. Played as DoMove plays a roll, his whole body
	// in it, and HIS LEFT ARM GOES WHERE THE FILMED MAN'S ARM WENT even with a gun in his hands: the right hand keeps the gun,
	// carried low, for as long as the move lasts. (The moves that the filmed man made with his right arm are in the table
	// mirrored: tools/mocap/clips.txt, kind oncem.) True if the table has the move.
	bool DoArm(String name, double yaw, double rate)
	{
		DoMove(name, yaw, rate);
		if (!shotOn || mv == null || shotClip != mv.Find(name) || shotT > 0) return false;
		shotArm = true;
		return true;
	}

	// how far through a one-off he is, in the clip's own tics (0 when none is playing): to let go of a grenade, or land a
	// blow, on the tic the filmed hand was fastest
	double ShotAt() { return shotOn ? shotT : 0; }

	// is his free arm in THIS move now? (Each thing that plays one asks by its name: another may have taken his arm since.)
	bool ArmIn(String name) { return shotOn && shotArm && mv != null && shotClip == mv.Find(name); }
	// ...and for a one-off of his whole body (DoMove)
	bool MoveIn(String name) { return shotOn && mv != null && shotClip == mv.Find(name); }

	// His knees go before a jump: pressed down this hard, model units a tic.
	void Bend(double k) { wYv += k; }

	// Something hit him, from that way in the map: he is knocked from it, harder for a harder hit.
	void Flinch(double from, int damage)
	{
		double k = clamp(damage * 0.5, 3.0, 11.0);
		double d = Actor.DeltaAngle(chestYaw, from);
		wPv -= cos(d) * k;
		wRv -= sin(d) * k;
		wYv += k * 0.25;
	}

	// HIS OUTFIT (owner 12:36: "spin up some new outfits for him ... both doom flavored and off the wall"). An outfit is his
	// own skin painted again part by part (tools/outfits.py makes them and the list, gen_outfits.zs). Each piece is handed
	// its skin. Doomguy's hands are the first marine's gauntlets, so they take that body's sheet.
	int outfit, fitWas, fitKind;
	void Dress()
	{
		for (int i = 0; i < P_GUN; i++)
		{
			let a = part[i];
			if (a == null) continue;
			bool hand = i == P_HAND_R || i == P_HAND_L;
			String stem = RSQCO_Fit.Stem(outfit);
			if (stem == "") a.Fit(kind == 0 ? "models/rsqco/av" : "models/rsqco/dg", kind == 0 ? "rsqav.png" : (hand ? "rsqav_dg.png" : "doomguy.png"));
			else a.Fit("models/rsqco/fit", String.Format("%s_%s.jpg", stem, kind == 0 ? "m" : (hand ? "g" : "d")));
			if (RSQCO_Fit.Drawn(outfit) == 1) a.A_SetRenderStyle(0.8, STYLE_Add);
			else a.A_SetRenderStyle(1.0, STYLE_Normal);
		}
		fitWas = outfit; fitKind = kind;
	}

	void Drop()
	{
		DropGun();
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
			"RSQCO_ThighR", "RSQCO_ThighL", "RSQCO_ShinR", "RSQCO_ShinL", "RSQCO_FootR", "RSQCO_FootL",
			"RSQCO_GunBody", "RSQCO_GunPump", "RSQCO_GunFlash" };
		Vector3 mp = (vis.x, vis.y, vis.z / ps);
		let a = part[i];
		if (a == null)
		{
			a = RSQCO_Part(Actor.Spawn((class<Actor>)(KINDS[i]), mp, NO_REPLACE));
			if (a == null) return;
			a.boss = m;
			a.fresh = true;
			part[i] = a;
			fitWas = -1;                                            // a new piece: dress him again
		}
		a.Scale = (sc, sc);
		a.angle = ang;
		a.pitch = pit;
		a.roll = rol;
		// a new piece, or the marine was put somewhere else: land there, do not streak across the map
		double gone = (mp - a.pos).Length();
		bool jump = a.fresh || snapNow || gone > 96.0;
		if (jump || gone > KEEPS) a.SetOrigin(mp, !jump);
		a.fresh = false;
		int ws = i >= P_GUN ? sprGun : spr;
		if (a.sprite != ws) a.sprite = ws;
	}

	// the pose of this tic out of the film's and what is left of the one before (Pose has just sampled mv.cur; seam: a new move begins)
	private void Blend(bool seam)
	{
		// (RSQCO_Spring.Toward written out for a goal of 0. Its half-life is one for all 38 numbers, so its exponent is one too: it was worked out 38 times a tic)
		double y = (4.0 * 0.69314718056) / (HL_SEAM + 0.00001) / 2.0;
		double e = exp(-y);
		for (int k = 0; k < RSQCO_Moves.W; k++)
		{
			double film = mv.cur[k];
			if (!moHas) { off[k] = 0; offV[k] = 0; }
			else if (seam)
			{
				// a new move (Holden's inertialize_transition: the misfit is what was shown less the new move, in place and in
				// speed): carry over how far the pose he is in stands from it, and how fast the two are parting
				double going = clamp(mo[k] - moWas[k], -0.3, 0.3);
				off[k] = clamp(mo[k] + going - film, -2.0, 2.0);      // (nothing in a pose is over 1 or so: a part of a leg's length, or of a line of length 1)
				offV[k] = clamp(going - (film - moDst[k]), -0.3, 0.3);
			}
			double j0 = off[k], v0 = offV[k];
			double j1 = v0 + j0 * y;
			off[k] = e * (j0 + j1);
			offV[k] = e * (v0 - j1 * y);
			double shown = film + off[k];
			moWas[k] = moHas ? mo[k] : shown;
			mo[k] = shown;
		}
	}

	// m: the marine. face: which way its chest should go. look: a point in the map its head should turn to. doing: 0 idle, 1 walking, 2 a hand up, 3 a nod, 4 a shake of the head, 5 down, 6 up a ledge
	void Pose(Actor m, double face, Vector3 look, int doing)
	{
		double ps = level.pixelstretch;
		if (ps < 0.1) ps = 1.2;
		double sc = EYE * ps / RSQCO_B.EyeHeight(kind);         // model units to visual units
		double hs = EYE * ps / RSQCO_C.EYEHEIGHT;               // the same for the hands, which are the first body's on both

		// ---- how it moved since last tic
		snapNow = snap; snap = false;
		if (!saber) { svHas = false; svPrev = false; }
		Vector3 moved = (begun && !snapNow) ? m.pos - lastAt : (0, 0, 0);
		if (moved.Length() > 64.0) moved = (0, 0, 0);          // put somewhere else: that is not a stride
		lastAt = m.pos;
		bool down = m.pos.z <= m.floorz + 2.0 || m.bOnMobj;
		double speed = moved.xy.Length();
		// ---- his weight: how hard he is speeding up or slowing down tips him; a landing presses him down
		if (heavy)
		{
			Vector2 acc = (begun && !snapNow) ? moved.xy - lastVel : (0, 0);
			if (acc.Length() > 6.0) acc = (0, 0);                   // thrown by a dodge or put somewhere: that is not his legs
			Vector2 cf = (cos(chestYaw), sin(chestYaw));
			double leanP = clamp((acc.x * cf.x + acc.y * cf.y) * LEAN_PER, -12.0, 16.0);
			double leanR = clamp((acc.y * cf.x - acc.x * cf.y) * LEAN_PER * 0.6, -9.0, 9.0);
			if (down && !wasDown && begun && -lastVz > LAND_FROM)
			{
				// he lands: as hard as he was falling
				double hit = clamp(-lastVz * 0.5, 0.4, 9.0);
				wYv += hit;
				wPv += hit * 0.6;
				if (steps && hit > 1.5) m.A_StartSound("rsqco/land", CHAN_BODY, CHANF_OVERLAP, clamp(hit / 8.0, 0.3, 1.0) * stepLoud, ATTN_NORM);
			}
			[wY, wYv] = RSQCO_Spring.Toward(wY, wYv, 0, HL_SQUAT);
			[wP, wPv] = RSQCO_Spring.Toward(wP, wPv, leanP, HL_LEAN);
			[wR, wRv] = RSQCO_Spring.Toward(wR, wRv, leanR, HL_LEAN);
			wY = clamp(wY, -2.5, 15.0);
		}
		else { wY = 0; wYv = 0; wP = 0; wPv = 0; wR = 0; wRv = 0; }
		lastVel = moved.xy;
		wasDown = down; lastVz = m.vel.z;
		air += ((down ? 0.0 : 1.0) - air) * 0.4;

		// ---- chest and head
		if (!begun) { chestYaw = face; headYaw = face; headPitch = 0; begun = true; }
		bool aimNow = armed && aiming && !shotOn;                // in a roll or getting up, the gun is not at his shoulder
		gunUp += ((aimNow ? 1.0 : 0.0) - gunUp) * 0.3;
		if (aimNow) face = aimYaw - BLADE;                      // he stands to his gun
		if (testFace) face = testFaceYaw;
		// his chest comes round on a spring, not at a fixed rate: it starts slowly and does not stop dead
		if (heavy) { [chestYaw, chestV] = RSQCO_Spring.Toward(chestYaw, chestV, chestYaw + Actor.DeltaAngle(chestYaw, face), HL_TURN); chestYaw = RSQCO_M.Wrap(chestYaw); }
		else { chestYaw += clamp(Actor.DeltaAngle(chestYaw, face), -TURN, TURN); chestV = 0; }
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
		updown += wY * 1.6;                                     // his head goes down with a landing
		if (doing == 4) side += 28.0 * sin(level.maptime * 45.0);     // a shake of the head: no
		if (doing == 5 && !helper) { updown = 32.0; side = 0; }              // down: his head hangs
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

		low += ((doing == 5 ? 1.0 : 0.0) - low) * 0.18;
		// ---- where the neck is: over the feet, down a little with each step, a breath when it stands
		Vector3 e = RSQCO_B.Eye(kind);
		double breath = sin(level.maptime * 3.2) * 0.25 * (1.0 - run);
		double sink = (run * 1.6 + abs(sin(gaitPhase)) * run * 1.1 - breath) * sc;
		sink += low * 17.0 * sc;                                // down: his hips come most of the way to the floor
		lean += (low * 30.0 - lean) * (low > 0.01 ? 0.3 : 0.0);  // and he is bent over
		Vector3 feet = (m.pos.x, m.pos.y, m.pos.z * ps);
		Vector3 under = feet - fw * (1.1 * sc);                 // the feet stand a little ahead of the neck in the model
		Vector3 neck = under + up * ((RSQCO_B.EyeHeight(kind) - e.z) * sc - sink) + fw * (sin(lean) * 23.0 * sc);

		// the chest's own axes, leaning
		Vector3 tx = RSQCO_M.AxX(chestYaw, lean);
		Vector3 ty = RSQCO_M.AxY(chestYaw, lean, 0);
		Vector3 tz = RSQCO_M.AxZ(chestYaw, lean, 0);
		double cA = chestYaw, cP = lean, cR = 0;

		// ---- HIS CAPTURED MOVES. Standing, walking, running and backing off, his hips, the turn of his chest and his feet
		// are a filmed man's (moves.zs). Down on a knee and up a ledge stay hand-written, and he eases between the two.
		if (captured && mv == null) mv = Films();
		bool useMo = captured && mv != null && mv.ok;
		double legLen = (RSQCO_B.LegL1(kind, 0) + RSQCO_B.LegL2(kind, 0)) * sc;
		if (!useMo) shotOn = false;
		cap += (((useMo && (shotOn || (doing != 5 && doing != 6 && low < 0.05))) ? 1.0 : 0.0) - cap) * 0.25;
		if (!useMo) { cap = 0; moHas = false; }
		if (!moHas) moYaw = chestYaw;
		double moWant = shotOn ? shotYaw : chestYaw;
		if (useMo)
		{
			int c = RestFilm(GaitOf(0));                             // (sat or lying: couch.zs)
			if (shotOn)
			{
				c = shotClip;
				moT = shotT;
				shotT += shotRate;
				if (shotT >= mv.len[c] - 1) shotOn = false;
			}
			else if (down && speed > 0.3)
			{
				// HIS LEGS GO THE WAY HE TRAVELS; HIS CHEST FACES WHAT HE FACES. Going much across his chest he steps sideways,
				// going away from it he backs off. Which of the four it is holds until he is well into another.
				moRun = speed > (moRun ? RUN_AT - 0.5 : RUN_AT + 0.5);
				double going = atan2(gaitDir.y, gaitDir.x);
				double rel = Actor.DeltaAngle(chestYaw, going);        // + is to his left
				double a = abs(rel);
				moWay = a < (moWay == 0 ? 62.0 : 48.0) ? 0 : (a > (moWay == 3 ? 118.0 : 132.0) ? 3 : (rel > 0 ? 1 : 2));
				c = GaitOf(moWay == 3 ? 3 : (moWay == 1 ? 4 : (moWay == 2 ? 5 : (moRun ? 2 : 1))));
				if (c < 0) { c = GaitOf(moRun ? 2 : 1); moWay = 0; }
				moWant = going + (moWay == 3 ? 180.0 : (moWay == 1 ? -90.0 : (moWay == 2 ? 90.0 : 0.0)));
			}
			if (c < 0) c = 0;
			// A MOVE HOLDS FOR CLIP_HOLD TICS (2026-12-24, seen on the rig: his speed went to and fro over 0.3 and the move changed every tic. Each change below carries his speed over, so they
			// added up: his body was 8,800 units off in half a second, his shots left from there, and he was not to be seen). A move of the whole body still comes at once
			if (!shotOn && c != moClip && moHas && level.maptime < clipTic + CLIP_HOLD && moClip >= 0 && moClip < mv.len.Size() && mv.loops[moClip] != 0) c = moClip;
			if (c != moClip) clipTic = level.maptime;
			if (mv.loops[c] == 0) { }                                // a one-off: DoMove set its tic
			else if (mv.loops[c] != 0 && mv.dist[c] > 0.5)
			{
				// a stride: he is as far through it as the ground he has covered says, but never faster than a man's legs go.
				// (A Doom marine covers ground five times as fast as the man who was filmed. His feet slide, as Doom's always have.)
				if (down)
				{
					double per = mv.dist[c] * legLen;                  // map units to one whole stride
					double nat = 1.0 / mv.len[c];                       // strides a tic, at the pace he was filmed at
					moPhase = (moPhase + clamp(speed / per, nat * 0.6, nat * RATE_MAX)) % 1.0;
				}
				moT = moPhase * mv.len[c];
			}
			else if (c != moClip) moT = 0;
			else moT += 1.0;
			bool seam = c != moClip || (shotOn && shotT <= shotRate);
			moClip = c;
			if (seam && moHas) { mv.Sample(c, moT - 1.0); for (int k = 0; k < RSQCO_Moves.W; k++) moDst[k] = mv.cur[k]; }
			mv.Sample(c, moT);
			Blend(seam);
			moHas = true;
		}
		moYaw += clamp(Actor.DeltaAngle(moYaw, moWant), -25.0, 25.0);
		moTwist += clamp((shotOn ? 0.0 : Actor.DeltaAngle(moYaw, chestYaw)) - moTwist, -20.0, 20.0);
		Vector3 mfw = (cos(moYaw), sin(moYaw), 0);
		Vector3 mlf = (-mfw.y, mfw.x, 0);
		if (cap > 0.001)
		{
			// the filmed man's chest: its forward and its up, turned to face where this one's chest is asked to face.
			// His "up" is the line from his hips to his neck, which in this body leans back a little: turned on by that much.
			Vector3 hm = (RSQCO_B.Hip(kind, 0) + RSQCO_B.Hip(kind, 1)) * 0.5;
			// (turned on by moTwist, so the chest faces what he faces while the legs go their own way)
			Vector3 cfw = (cos(moYaw + moTwist), sin(moYaw + moTwist), 0);
			Vector3 clf = (-cfw.y, cfw.x, 0);
			Vector3 mx = RSQCO_M.Norm(cfw * mo[3] + clf * mo[4] + up * mo[5], fw);
			Vector3 mz = RSQCO_M.Norm(cfw * mo[6] + clf * mo[7] + up * mo[8], up);
			Vector3 my = RSQCO_M.Norm(mz cross mx, lf);
			double back = atan2(hm.x, -hm.z);
			mz = RSQCO_M.Norm(mz * cos(back) + (my cross mz) * sin(back), up);
			mx = my cross mz;
			tx = RSQCO_M.Norm(tx * (1.0 - cap) + mx * cap, fw);
			tz = RSQCO_M.Norm(tz * (1.0 - cap) + mz * cap, up);
			ty = RSQCO_M.Norm(tz cross tx, lf);
			tx = ty cross tz;
			// his feet come down: each one presses him into his legs a little, and is heard
			if (heavy && down && speed > 0.3 && !shotOn && cap > 0.6)
			{
				if ((mo[14] < 0.035 && foot0 >= 0.035) || (mo[19] < 0.035 && foot1 >= 0.035))
				{
					wYv += moRun ? 1.2 : 0.55;
					if (steps) m.A_StartSound("rsqco/step", CHAN_BODY, CHANF_OVERLAP, (moRun ? 0.5 : 0.28) * stepLoud, ATTN_NORM, moRun ? 1.45 : 1.6);   // (RSQ Melee's thud, pitched up to a boot: this lane's two numbers, NOT HEARD)
				}
			}
			foot0 = mo[14]; foot1 = mo[19];
		}
		// his weight on the chest: tipped forward or back and to a side, and pressed down, by the three springs
		if (heavy && (abs(wP) > 0.01 || abs(wR) > 0.01))
		{
			Vector3 x2 = tx * cos(wP) - tz * sin(wP);
			Vector3 z2 = tz * cos(wP) + tx * sin(wP);
			ty = RSQCO_M.Norm(ty * cos(wR) + z2 * sin(wR), lf);
			tz = RSQCO_M.Norm(x2 cross ty, up);
			tx = ty cross tz;
		}
		// a cut is in his chest too (saberduel.zs): turned about the way up, and tipped
		if ((saber || reOn[0]) && (abs(svTwist) > 0.1 || abs(svBend) > 0.1))
		{
			double tc = cos(svTwist), ts = sin(svTwist);
			tx = (tx.x * tc - tx.y * ts, tx.x * ts + tx.y * tc, tx.z);
			tz = (tz.x * tc - tz.y * ts, tz.x * ts + tz.y * tc, tz.z);
			Vector3 bx = tx * cos(svBend) - tz * sin(svBend);
			tz = RSQCO_M.Norm(tz * cos(svBend) + tx * sin(svBend), up);
			ty = RSQCO_M.Norm(tz cross bx, lf);
			tx = ty cross tz;
		}
		if (cap > 0.001)
		{
			Vector3 hm = (RSQCO_B.Hip(kind, 0) + RSQCO_B.Hip(kind, 1)) * 0.5;
			Vector3 pel = RestHips(feet + (mfw * mo[0] + mlf * mo[1]) * legLen + up * (RSQCO_B.Ankle(kind, 0) * sc + mo[2] * legLen - wY * sc), ps);
			Vector3 mNeck = pel - (tx * hm.x + ty * hm.y + tz * hm.z) * sc;
			neck = neck + (mNeck - neck) * cap - up * (wY * sc * (1.0 - cap));
		}
		else neck -= up * (wY * sc);
		if (saber || cap > 0.001 || (heavy && (abs(wP) > 0.01 || abs(wR) > 0.01))) [cA, cP, cR] = RSQCO_M.AxesToEuler(tx, ty, tHas, tA, tP, tR);
		tA = cA; tP = cP; tR = cR; tHas = true;

		Place(m, P_TORSO, neck, cA, cP, cR, sc, ps);
		Place(m, P_COLLAR, neck, cA, cP, cR, sc, ps);
		if (restFlat) Place(m, P_HEAD, neck, cA, cP, cR, sc, ps);
		else Place(m, P_HEAD, neck, headYaw, headPitch, 0, sc, ps);

		// ---- the gun: carried low across the body; aimed, by how this gun is held (Hold)
		double gs = EYE * ps / CM;                              // a centimetre of gun, in visual units
		Vector3 gAt, gx, gy, gz;
		double gYaw = 0, gPitch = 0, gRoll = 0, slideBack = 0, loadPart = 0;
		int holdNow = Hold();
		if (gun != gunWas) { DropGun(); gunWas = gun; gHas = false; lhHas = false; if (gun != null) gpc.Resize(gun.pieces.Size()); }
		if (armed && gun != null)
		{
			Vector3 shc0 = RSQCO_B.Shoulder(kind, 0);
			Vector3 shR = neck + (tx * shc0.x + ty * shc0.y + tz * shc0.z) * sc;
			// carried: across the body and TURNED WITH THE CHEST, whatever the chest is doing (a run's lean, a roll). A pistol
			// hangs steeper; a low gun points ahead and a little down.
			double lp = (holdNow == H_PISTOL ? 55.0 : holdNow == H_LOW ? 22.0 : 38.0) + sin(gaitPhase * 2.0) * run * 4.0 * (1.0 - cap) + wY * 1.3;      // and the gun dips with a landing
			double ly = holdNow == H_PISTOL ? 25.0 : holdNow == H_LOW ? 14.0 : 42.0;
			Vector3 l1 = RSQCO_M.AxX(ly, lp), l2 = RSQCO_M.AxY(ly, lp, 0);
			double cYaw, cPitch, cRoll;
			[cYaw, cPitch, cRoll] = RSQCO_M.AxesToEuler(tx * l1.x + ty * l1.y + tz * l1.z, tx * l2.x + ty * l2.y + tz * l2.z, gHas, gA, gP, gR);
			gA = cYaw; gP = cPitch; gR = cRoll; gHas = true;
			gYaw = cYaw + Actor.DeltaAngle(cYaw, aimYaw) * gunUp;
			gPitch = cPitch + (aimPitch - cPitch) * gunUp;
			gRoll = cRoll * (1.0 - gunUp);
			gx = RSQCO_M.AxX(gYaw, gPitch);
			gy = RSQCO_M.AxY(gYaw, gPitch, gRoll);
			gz = RSQCO_M.AxZ(gYaw, gPitch, gRoll);
			Vector3 aDir = RSQCO_M.AxX(aimYaw, aimPitch);
			Vector3 cAt, aAt;
			if (holdNow == H_LOW)
			{
				// his right wrist stays at his hip, and the gun is wherever that puts it
				// (a gun hung under its handle, the saw, is held higher, or its bar is at his knees: seen on the rig)
				Vector3 hip = neck + (tx * 5.5 + ty * (-6.5) + tz * (gun.main.z > 0 ? -9.0 : -15.5)) * sc;
				cAt = hip - (gx * gun.main.x + gy * gun.main.y + gz * gun.main.z) * gs;
				aAt = cAt;
			}
			else if (holdNow == H_PISTOL)
			{
				cAt = neck + (tx * 5.0 + ty * (-6.0) + tz * (-16.0)) * sc;
				aAt = shR + ty * (9.0 * gs) + tz * (5.0 * gs) + aDir * (46.0 * gs);       // out in front of his right eye
			}
			else
			{
				cAt = neck + (tx * 6.0 + ty * (-5.0) + tz * (-17.5)) * sc;      // the trigger, in front of the right hip
				double butt = gun.butt > 0.5 ? gun.butt : 22.0;                  // (a long gun with no stock: as if it had a short one)
				aAt = shR + (tx * 2.0 + ty * 1.5 - tz * 1.5) * sc + aDir * (butt * gs);
			}
			gAt = cAt + (aAt - cAt) * gunUp;
			double jumps = fitKick > 0 ? fitKick : 1.0;                         // (a foregrip, a stock: attach.zs)
			if (kickTics > 0) { kickTics--; gPitch -= kickTics * 1.2 * jumps; gAt -= gx * (kickTics * 0.7 * gs * jumps); gx = RSQCO_M.AxX(gYaw, gPitch); gz = RSQCO_M.AxZ(gYaw, gPitch, gRoll); }
			if (jabTics > 0)
			{
				// the blow: out 18 cm and back over 8 tics, the muzzle tipped up as the butt comes round
				jabTics--;
				double jb = sin((8 - jabTics) / 8.0 * 180.0);
				// (a stroke: carried low the gun points across him, so it goes the way the move faces, and up. 28 cm out and 10 up is
				// what his arm reaches from there: worked out from both bodies' shoulders and arm lengths, gen_avatar.zs)
				if (jabOut) gAt += (cos(shotYaw) * 28.0, sin(shotYaw) * 28.0, 10.0) * (jb * gs);
				else gAt += gx * (18.0 * jb * gs);
				gPitch -= 22.0 * jb;
				gx = RSQCO_M.AxX(gYaw, gPitch); gz = RSQCO_M.AxZ(gYaw, gPitch, gRoll);
			}
			// what of it moves
			double cyc = 0;
			if (cycleTics > 0)
			{
				cycleTics--;
				if (cycleLen >= 22) { if (cycleTics < 14) cyc = sin(cycleTics / 14.0 * 180.0); }     // a pump: back and forward again, after the kick
				else cyc = sin((cycleTics + 0.5) / cycleLen * 180.0);
			}
			// HE RELOADS BY HAND (owner 14:08: "make sur ehe reloads by hand too"). His left hand leaves its grip and does the work;
			// the right holds the gun. Which work, by what the gun has:
			//   a magazine piece   to the magazine, out with it along its own way, down to his belt, back with a fresh one, in
			//   barrels on a pin   they drop open; to his belt for shells; to the breech; they shut
			//   neither            from his belt to the loading port (the gun's "mag" mount), one trip for every two rounds it
			//                      holds, three at most
			// lt runs 0 to 1 over the gun's own reload time. WHERE HIS BELT IS AND THE SHARE OF THE TIME EACH PART TAKES ARE THIS LANE'S.
			double lt = -1;
			if (loadTics > 0) { loadTics--; lt = 1.0 - double(loadTics) / loadLen; }
			rlOn = false;
			Vector3 magOff = (0, 0, 0);
			bool magShown = true;
			if (lt >= 0)
			{
				int magK = -1, hingeK = -1;
				for (int k = 0; k < gun.pieces.Size(); k++)
				{
					if (gun.pieces[k].move == RSQCO_GunBit.M_MAG) magK = k;
					else if (gun.pieces[k].move == RSQCO_GunBit.M_HINGE) hingeK = k;
				}
				Vector3 portC = (gun.off.x * 0.4, 0, -4.0);
				bool found = false;
				for (int k = 0; k < gun.mounts.Size(); k++) if (gun.mounts[k].place == "mag") { portC = gun.mounts[k].at; found = true; }
				if (!found && gun.shot == RSQCO_Gun.S_MISSILE) portC = (-8.0, 0, 0);
				if (hingeK >= 0) portC = (gun.pieces[hingeK].b - 9.0, 0, 1.0);          // the breech, behind the pin
				Vector3 grip = gAt + (gx * gun.off.x + gy * gun.off.y + gz * gun.off.z) * gs;
				Vector3 port = gAt + (gx * portC.x + gy * portC.y + gz * (portC.z - 6.0)) * gs;      // his wrist is under what his fingers hold
				Vector3 belt = neck + (tx * 4.0 + ty * 6.5 + tz * (-17.0)) * sc;
				rlOn = true; rlGrip = false;
				if (magK >= 0)
				{
					let mg = gun.pieces[magK];
					Vector3 pull = port + (gx * mg.a + gy * mg.b + gz * mg.c) * (10.0 * gs);
					if (lt < 0.18) rlWrist = Seg(grip, port, lt, 0.0, 0.18);
					else if (lt < 0.30) rlWrist = Seg(port, pull, lt, 0.18, 0.30);
					else if (lt < 0.48) rlWrist = Seg(pull, belt, lt, 0.30, 0.48);
					else if (lt < 0.58) rlWrist = belt;
					else if (lt < 0.76) rlWrist = Seg(belt, pull, lt, 0.58, 0.76);
					else if (lt < 0.88) rlWrist = Seg(pull, port, lt, 0.76, 0.88);
					else rlWrist = Seg(port, grip, lt, 0.88, 1.0);
					if (lt >= 0.18 && lt < 0.88) { magOff = rlWrist - port; rlGrip = true; }
					magShown = !(lt > 0.44 && lt < 0.60);                                 // the old one is put away, the new one taken
				}
				else if (hingeK >= 0)
				{
					loadPart = lt < 0.06 ? 0 : lt < 0.2 ? Ease((lt - 0.06) / 0.14) : lt < 0.84 ? 1.0 : lt < 0.97 ? 1.0 - Ease((lt - 0.84) / 0.13) : 0;
					if (lt < 0.32) rlWrist = Seg(grip, belt, lt, 0.05, 0.32);
					else if (lt < 0.44) rlWrist = belt;
					else if (lt < 0.68) rlWrist = Seg(belt, port, lt, 0.44, 0.68);
					else if (lt < 0.80) rlWrist = port;
					else rlWrist = Seg(port, grip, lt, 0.80, 1.0);
					rlGrip = lt > 0.36 && lt < 0.74;
				}
				else
				{
					int trips = gun.shot == RSQCO_Gun.S_MISSILE ? 1 : clamp(gun.mag / 2, 1, 3);
					double u = clamp((lt - 0.1) / 0.8, 0.0, 0.9999) * trips;
					double f = u - floor(u);
					rlWrist = f < 0.45 ? Seg(port, belt, f, 0.0, 0.45) : f < 0.9 ? Seg(belt, port, f, 0.45, 0.9) : port;
					if (lt < 0.1) rlWrist = Seg(grip, port, lt, 0.0, 0.1);
					else if (lt > 0.9) rlWrist = Seg(port, grip, lt, 0.9, 1.0);
					rlGrip = f > 0.4 && f < 0.92;
				}
			}
			if (spinRate > 0.01) { spinRate *= 0.9; } else spinRate = 0;
			bool flash = flashTics > 0;
			if (flash) flashTics--;
			for (int k = 0; k < gun.pieces.Size(); k++)
			{
				let pc = gun.pieces[k];
				Vector3 at = gAt;
				double pa = gYaw, pp = gPitch, pr = gRoll;
				bool shown = true;
				if (pc.move == RSQCO_GunBit.M_SLIDE) { at -= gx * (pc.a * cyc * gs); if (gun.offOn == k) slideBack = pc.a * cyc; }
				else if (pc.move == RSQCO_GunBit.M_HINGE)
				{
					// barrels that drop open about a pin: turned about the gun's left-right line through (b, c)
					pp = gPitch + pc.a * loadPart;
					Vector3 hx = RSQCO_M.AxX(pa, pp), hz = RSQCO_M.AxZ(pa, pp, pr);
					at += ((gx - hx) * pc.b + (gz - hz) * pc.c) * gs;
				}
				else if (pc.move == RSQCO_GunBit.M_SPIN)
				{
					spinDeg = (spinDeg + pc.a * spinRate) % 360.0;
					pr = gRoll + spinDeg;
					Vector3 sz = RSQCO_M.AxZ(pa, pp, pr);
					at += (gz - sz) * (pc.b * gs);
				}
				else if (pc.move == RSQCO_GunBit.M_MAG) { at += magOff; shown = magShown; }
				else if (pc.move == RSQCO_GunBit.M_FLASH) { shown = flash; at += gx * (fitLong * gs); }       // (the flash is at the end of what is on his muzzle)
				GunPiece(m, k, at, pa, pp, pr, gs, ps, shown);
				if (pcX.Size() != gun.pieces.Size())
				{
					int np = gun.pieces.Size();
					pcX.Resize(np); pcY.Resize(np); pcZ.Resize(np); pcP.Resize(np); pcR.Resize(np); pcShow.Resize(np);
				}
				pcX[k] = at.x; pcY[k] = at.y; pcZ[k] = at.z; pcP[k] = pp; pcR[k] = pr; pcShow[k] = shown;
				if (pc.move == RSQCO_GunBit.M_FLASH && gpc[k] != null && flash) gpc[k].frame = flashTics % 3;
			}
			// ---- what is on its mounts (attach.zs): each with its 0 on the mount, in the frame of the piece the mount rides
			for (int i = 0; i < fits.Size(); i++)
			{
				if (fitMount[i] < 0 || fitMount[i] >= gun.mounts.Size()) continue;
				RSQCO_GunMount mt = gun.mounts[fitMount[i]];
				Vector3 from = gAt;
				double fp = gPitch, fr = gRoll;
				bool fshown = true;
				if (mt.on >= 0 && mt.on < pcX.Size()) { from = (pcX[mt.on], pcY[mt.on], pcZ[mt.on]); fp = pcP[mt.on]; fr = pcR[mt.on]; fshown = pcShow[mt.on] != 0; }
				Vector3 fx = RSQCO_M.AxX(gYaw, fp), fz = RSQCO_M.AxZ(gYaw, fp, fr);
				Vector3 fy = fz cross fx;                                       // his gun's left
				FitPiece(m, i, from + (fx * mt.at.x + fy * mt.at.y + fz * mt.at.z) * gs, gYaw, fp, fr, gs, ps, fshown);
			}
			Vector3 mz = gAt + gx * ((gun.muzzle + fitLong) * gs);
			muzzle = (mz.x, mz.y, mz.z / ps);
		}
		else DropGun();

		// ---- the arms. With a gun: the right hand on its wrist, the left under its pump. Without: they hang, and swing against the legs
		for (int sd = 0; sd < 2; sd++)
		{
			double sign = sd == 0 ? -1.0 : 1.0;
			Vector3 shc = RSQCO_B.Shoulder(kind, sd);
			Vector3 sh = neck + (tx * shc.x + ty * shc.y + tz * shc.z) * sc;
			// BOTH MARINES WEAR THE FIRST BODY'S HANDS: Doomguy's are its gauntlets in his green, as on the avatar the owner wears
			// (tools/wear_avatar.py). So the wrist's place in the hand, its hinge and the hand's size are the first body's.
			Vector3 wrOff = RSQCO_C.Wrist(sd);
			Vector3 handAt, wrist, ax, ay, az, hint;
			double ha, hpi, hr;
			int fingers;
			bool reachOut = reach && sd == 1 && low > 0.3;          // down, and you are near: that hand is held out to you
			bool onFloor = sd == 1 && low > 0.3 && !reachOut;       // down: his left hand is on the floor
			bool handUp = (doing == 2 && sd == 1 && run < 0.2) || (doing == 6 && sd == 1) || ((guard || crook) && sd == 1);      // and up a ledge: the left hand on its edge       // waiting on a door or a lift, or told to stay: the left hand comes up, open
			bool freeArm = shotOn && shotArm && sd == 1;            // his left arm is in a filmed move of its own
			if ((saber && sd == 0) || reOn[sd])
			{
				if (saber && sd == 0) SaberArm(sh, hs, sc);                 // (seats.zs has both: this function is as long as one may be, tools/bigfuncs.py)
				else ReachArm(sd, sh, fw, lf, sc, hs, ps);                  // on a paddle, on a cue
				handAt = reHand; wrist = reWrist; ax = reX; ay = reY; az = reZ; ha = reYa; hpi = rePi; hr = reRo; fingers = reFing; hint = reHint;
			}
			else if (armed && gun != null && !handUp && !onFloor && !freeArm && !reachOut)
			{
				fingers = H_GRIP;
				if (sd == 0)
				{
					// where the gun has the wrist of the hand on it (its `main`), cm
					wrist = gAt + (gx * gun.main.x + gy * gun.main.y + gz * gun.main.z) * gs;
					ax = gx; ay = gy; az = gz;
					ha = gYaw; hpi = gPitch; hr = gRoll;
					hint = lf * (-0.75) - up * 0.9 - fw * 0.2;       // the elbow down and out to the right
				}
				else
				{
					// where the gun has his other wrist (its `off`), going with the pump if it rides one. Under a long gun the
					// hand comes up from below: its forearm's way is the gun's up. On a pistol it lies along the gun, as the right.
					wrist = gAt + (gx * (gun.off.x - slideBack) + gy * gun.off.y + gz * gun.off.z) * gs;
					if (rlOn) { wrist = rlWrist; fingers = rlGrip ? H_GRIP : H_RELAX; }      // reloading: it is doing the work (above)
					if (holdNow == H_PISTOL && !rlOn) { ax = gx; ay = gy; az = gz; }
					else { ax = gz; ay = -gy; az = gx; }
					[ha, hpi, hr] = RSQCO_M.AxesToEuler(ax, ay, lhHas, lhA, lhP, lhR);
					lhA = ha; lhP = hpi; lhR = hr; lhHas = true;
					hint = lf * 0.35 - up - fw * 0.2;                 // the elbow down
				}
				handAt = wrist - (ax * wrOff.x + ay * wrOff.y + az * wrOff.z) * hs;
			}
			else
			{
				double ph = gaitPhase + (sd == 0 ? 0.0 : 180.0);
				double sw = -sin(ph) * run;                         // forward when this side's leg is back
				handAt = sh + (fw * (2.0 + 3.0 * run + sw * 7.0) + lf * (sign * (3.5 + air * 5.0)) - up * (21.0 - 5.0 * run - abs(sw) * 2.5 - air * 6.0)) * sc;
				ha = chestYaw;
				hpi = 80.0 - sw * 25.0 - run * 15.0;
				hr = 0;
				fingers = run > 0.5 ? H_FIST : H_RELAX;
				if (handUp)
				{
					// (seen on the rig 06:50 at chest height: it read as a hand at the belt. Now at the shoulder, fingers up)
					handAt = sh + (fw * 11.0 + lf * 3.0 - up * 1.0) * sc;
					hpi = -72.0;
					fingers = H_OPEN;
					if (crook) { Vector2 t2 = CrookTurn(); handAt = sh + CrookHand(fw, lf) * sc; ha = t2.x; hpi = t2.y; fingers = H_FIST; }      // (round a monster's neck: headlock.zs)
					if (doing == 6) { handAt = sh + (fw * 12.0 + lf * 1.0 + up * 7.0) * sc; hpi = 10.0; }       // over his head, flat on the edge
				}
				if (reachOut)
				{
					// toward where he looks (the marine has him look at you when he is down), a little up, the hand open
					Vector3 lookV = (look.x, look.y, look.z * ps);
					Vector3 tl = RSQCO_M.Norm(lookV - sh, fw);
					handAt = sh + (tl * 15.0 + up * 3.0) * sc;
					ha = atan2(tl.y, tl.x);
					hpi = -35.0;
					hr = 0;
					fingers = H_OPEN;
				}
				if (onFloor)
				{
					Vector3 flat = under + (fw * 9.0 + lf * 8.5) * sc;
					handAt = (flat.x, flat.y, feet.z + 2.5 * sc);
					hpi = 20.0;
					fingers = H_OPEN;
				}
				bool brow = salute && sd == 0;
				if (brow) { Vector2 t2 = BrowTurn(); handAt = neck + BrowHand(fw, lf) * sc; ha = t2.x; hpi = t2.y; fingers = H_OPEN; }      // (headlock.zs, five.zs)
				if (cap > 0.5 && !handUp && !onFloor && !reachOut && !brow)
				{
					// empty hands: where the filmed man's wrist was from his shoulder, in this one's arm lengths
					int b = 22 + sd * 6;
					double armLen = (RSQCO_B.ArmL1(kind, sd) + RSQCO_B.ArmL2(kind, sd)) * sc;
					Vector3 fa = RSQCO_M.Norm(mfw * mo[b + 3] + mlf * mo[b + 4] + up * mo[b + 5], -up);
					ha = atan2(fa.y, fa.x);
					hpi = -asin(clamp(fa.z, -1.0, 1.0));
					Vector3 hx = RSQCO_M.AxX(ha, hpi), hy = RSQCO_M.AxY(ha, hpi, 0), hz = RSQCO_M.AxZ(ha, hpi, 0);
					Vector3 mw = sh + (mfw * mo[b] + mlf * mo[b + 1] + up * mo[b + 2]) * armLen;
					handAt = mw - (hx * wrOff.x + hy * wrOff.y + hz * wrOff.z) * hs;
				}
				if (sd == 1) lhHas = false;
				ax = RSQCO_M.AxX(ha, hpi);
				ay = RSQCO_M.AxY(ha, hpi, hr);
				az = RSQCO_M.AxZ(ha, hpi, hr);
				wrist = handAt + (ax * wrOff.x + ay * wrOff.y + az * wrOff.z) * hs;
				hint = lf * (sign * 0.55) - up - fw * 0.35 - az * 0.45;      // elbows out and back
			}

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
			if (low > 0.01) ankle += (sd == 0 ? fw * (-9.0) : fw * 5.0) * (sc * low);       // down: the right foot back, on that knee
			double fyaw = chestYaw + sign * 7.0;
			double fpitch = 0;
			if (cap > 0.001)
			{
				// the filmed man's ankle, from the spot under his hips, in this one's leg lengths; and how his foot was turned
				int b = 12 + sd * 5;
				Vector3 ma = RestFoot(feet + (mfw * mo[b] + mlf * mo[b + 1]) * legLen + up * (RSQCO_B.Ankle(kind, sd) * sc + mo[b + 2] * legLen + air * 6.0 * sc), ps);
				ankle = ankle + (ma - ankle) * cap;
				fyaw += Actor.DeltaAngle(fyaw, moYaw + mo[b + 3]) * cap;
				fpitch = mo[b + 4] * cap;
			}
			Vector3 ff = (cos(fyaw), sin(fyaw), 0);
			Vector3 knee = ff + fw * 0.25 + lf * (sign * 0.12);     // knees point where the feet point
			// HIS FEET STAY WHERE THEY ARE PUT. This is Daniel Holden's contact_update (github orangeduck/Motion-Matching, MIT,
			// controller.cpp), line for line: a foot the move says is planted is held at the spot it came down on, until
			// the move lifts it or wants it more than UNLOCK from there; taking hold and letting go are carried over and die
			// away (FOOT_HL), never a jump. It can only hold a foot the move puts down at nearly the speed he is really
			// going, so it is for standing, turning and creeping: at a Doom marine's pace nothing holds a foot.
			// THIS LANE'S ADDITION, marked: his code takes hold only when a foot comes down. Standing, his feet never come
			// down, so after a foot is let go here it is taken hold of again once it has settled.
			{
				int f3 = sd * 3;
				bool inCon = captured && heavy && cap > 0.6 && down && !shotOn && speed < RUN_AT && low < 0.05 && mv != null && mv.ok && mv.cur[36 + sd] > 0.5;
				if (!fHas[sd] || snapNow)
				{
					fLock[sd] = false; fCon[sd] = false; fTurn[sd] = fyaw;
					for (int k = 0; k < 3; k++) { fOff[f3 + k] = 0; fOffV[f3 + k] = 0; }
					fIn[f3] = ankle.x; fIn[f3 + 1] = ankle.y; fIn[f3 + 2] = ankle.z;
					fHas[sd] = true;
				}
				Vector3 inV = ankle - (fIn[f3], fIn[f3 + 1], fIn[f3 + 2]);
				fIn[f3] = ankle.x; fIn[f3 + 1] = ankle.y; fIn[f3 + 2] = ankle.z;
				for (int k = 0; k < 3; k++) [fOff[f3 + k], fOffV[f3 + k]] = RSQCO_Spring.Toward(fOff[f3 + k], fOffV[f3 + k], 0, FOOT_HL);
				Vector3 pt = (fPt[f3], fPt[f3 + 1], fPt[f3 + 2]);
				Vector3 o = (fOff[f3], fOff[f3 + 1], fOff[f3 + 2]);
				Vector3 shown = (fLock[sd] ? pt : ankle) + o;
				bool footOff = fLock[sd] && (pt - ankle).Length() > UNLOCK;
				bool settled = !fLock[sd] && fCon[sd] && inCon && o.Length() < 0.4;      // (the addition)
				if ((!fCon[sd] && inCon) || settled)
				{
					fLock[sd] = true;
					pt = (shown.x, shown.y, ankle.z);
					o = shown - pt;
					fOffV[f3] += inV.x; fOffV[f3 + 1] += inV.y; fOffV[f3 + 2] += inV.z;
				}
				else if ((fLock[sd] && fCon[sd] && !inCon) || footOff)
				{
					fLock[sd] = false;
					o = shown - ankle;
					fOffV[f3] -= inV.x; fOffV[f3 + 1] -= inV.y; fOffV[f3 + 2] -= inV.z;
				}
				fPt[f3] = pt.x; fPt[f3 + 1] = pt.y; fPt[f3 + 2] = pt.z;
				fOff[f3] = o.x; fOff[f3 + 1] = o.y; fOff[f3 + 2] = o.z;
				fCon[sd] = inCon;
				ankle = shown;
				// a held foot does not turn on the floor; a freed one comes round to where the move points it
				if (!fLock[sd]) fTurn[sd] += clamp(Actor.DeltaAngle(fTurn[sd], fyaw), -20.0, 20.0);
				fyaw = fTurn[sd];
				ff = (cos(fyaw), sin(fyaw), 0);
				knee = ff + fw * 0.25 + lf * (sign * 0.12);
			}
			leg[sd].Solve(hipAt, ankle, RestKnee(knee, tx), sc, 0);

			Place(m, sd == 0 ? P_THIGH_R : P_THIGH_L, hipAt, leg[sd].upper.angle, leg[sd].upper.pitch, leg[sd].upper.roll, sc, ps);
			Place(m, sd == 0 ? P_SHIN_R : P_SHIN_L, leg[sd].mid, leg[sd].lower.angle, leg[sd].lower.pitch, leg[sd].lower.roll, sc, ps);
			Place(m, sd == 0 ? P_FOOT_R : P_FOOT_L, leg[sd].end, fyaw, fpitch, 0, sc, ps);
		}
		if (fitWas != outfit || fitKind != kind) Dress();          // his outfit, when it or his body changed
	}
}
