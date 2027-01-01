// RSQ_Avatar -- the handler: reads the head and hands, solves the body, places the pieces.
//
// PROVEN ON THE SERIES' TEST RIG (tools/rig: the real QuestZDoom 17.3, head and hands posed from the console).
// The angle rules in math.zs were checked there piece by piece with the bench at the bottom of this file, and the
// whole body in a map mirror and through the eyes (docs/). Where this file and the rig disagree, the rig decides.
//
// WHEN IT RUNS, AND WHY THAT IS THE RIGHT MOMENT. Each tic the engine first copies every actor's position and
// angles into its "previous" slots, then runs the players, then calls WorldTick, then runs the actors
// (p_tick.cpp:153-171). So what is written here is this tic's pose with last tic's still in the previous slots,
// and the renderer glides from one to the other over the next tic.
//
// THE COST OF THAT GLIDE is that a piece is drawn one tic behind where it was told to be. The hands the weapons
// are drawn on are not: they are fresh every frame. rsqav_predict leads the arm targets by the hand's own last
// movement to close that gap.
//
// THE BODY IS NOT THE HEAD. With RSQ Tactical Rig loaded (it is part of RSQ_Avatar.pk3) the torso takes the
// rig's own heading, by name (RSQTR_BodyService "body.yaw"), so the body and the holsters on it turn together
// and every rule the rig learned in the headset applies here too: stick turns carry it, a look round does not,
// both hands to the chest recentres it. Without the rig it follows the head past a dead band.
//
// WHAT IT COSTS, AND WHAT IS DONE ABOUT IT (this runs on a Quest as well as on a PC headset):
//   - drawing: the body is fifteen pieces, about 20,000 triangles. A piece that cannot be in your view this tic is
//     kept out of it (Cull, below): looking level, that is the torso and both legs, about two thirds of the triangles
//     and seven of the draws. It is still drawn in mirrors, where the whole body shows.
//   - light: by default dynamic lights tint a piece whole, as they tint a sprite; per pixel is a setting (rsqav_lit).
//   - the tic: two arm solves, two leg solves and the cull are plain arithmetic on a few dozen numbers; the debug
//     line prints what a tic took. Nothing walks the map's actors.
//   - each piece is 1 unit big with a 16 unit render radius, so moving one relinks it into as few sectors as can be.
//
// ONE PLAYER, ONE MACHINE. Hand and head tracking exist only for the player at this machine (survey
// 22_NETPLAY_SYNC), so only that player gets a body, and not in a net game unless rsqav_netplay.

// A SET WHOSE HANDS MOVE. A wrist line of RSQAVHND is one place a class. A set that draws its hands somewhere else from
// one moment to the next (BD22 VR Reloaded: a hand model a gun, a frame a pose, the other hand come to the gun or
// holding a magazine) makes a class of this instead, in its own pk3. The handler makes one object of every such class
// it finds and asks it each tic, before it looks at RSQAVHND.
class RSQAV_WristSource play
{
	// role 0 the gun hand, 1 the other. Answer 0: nothing to say. 1: the set is drawing this hand, its wrist `at`
	// centimetres in THIS hand's controller's frame (x along the aim, y left, z up; as drawn for a right hand).
	// 2: the same, but drawn on the OTHER hand's controller (a hand brought to the gun).
	// 3: as 1, and the engine goes on drawing it while the gun is steadied (its layer is not the off-hand weapon's)
	// 4: the set is drawing this hand, on the gun, and cannot say where its wrist is: the arm stays on your real hand, as with 0, and the body's
	//    own hand is not put there beside the set's when the gun is steadied (Vanilla Doom VR, 2026-12-22)
	virtual int, Vector3 Wrist(PlayerInfo p, int role) { return 0, (0, 0, 0); }
	// Does the set draw THIS BODY'S OWN hands on its guns (true), where it has gloves of its own for a body that wears them (which.zs Gloves)?
	// Then the arm goes to the wrist lines of those hands (RSQAVHND main, off) and not the gloves' (mainglove, offglove).
	virtual bool OwnHands(PlayerInfo p) { return false; }
	// THE HAND THIS BODY SHOWS WHILE IT HOLDS SOMETHING FOR ANOTHER MOD (handler.zs Hold), where the body's own is not the hand the set has on
	// its guns (Doomguy's has no fingers; this set gives him the first body's gauntlets in his colours). A picture of RSQAV_HandL and RSQAV_HandR
	// that is THE FIRST BODY'S HAND in other colours, its poses from the frame given: it is drawn with that body's size and wrist (RSQAV_C).
	// 'None': the body's own hand.
	virtual Name, int HeldHand(PlayerInfo p) { return 'None', 0; }
	// THE OTHER HAND ON A STEADIED GUN THAT HAS NO PLACE FOR IT. The engine drops the off-hand weapon's layers then, the set's free hand with them, and
	// the body puts its own hand at the controller. A set whose free hand is a model can have that drawn there instead, the same picture as the moment
	// before: it answers the sprite and the frame, and has a MODELDEF block for them on RSQAV_HandL and RSQAV_HandR: its own free hand's, with
	// Scale 1 1 1 where that has -1 1 1 (armlayer.zs says why), Offset 0 -30 -5. The arm goes to the wrist line of the weapon in that hand.
	virtual Name, int KeptHand(PlayerInfo p) { return 'None', 0; }
	// A FREE HAND (gestures.zs, 2026-12-24). Is this hand empty and at rest, drawn by the set at its own controller? Then the body may give it gestures:
	virtual bool Bare(PlayerInfo p, int role) { return false; }
	// ...but a hand the set draws as a fist, a weapon of its own (what a holstered gun leaves in the hand): it is shown until there is a gesture to see
	virtual bool Shut(PlayerInfo p, int role) { return false; }
	// asked each tic the body draws that hand itself (it lies against a wall): the set does not draw it for this tic and the next
	virtual void Borrow(PlayerInfo p, int role) { }
	// asked each tic that hand is over a full holster: the set spreads its fingers
	virtual void Spread(PlayerInfo p, int role) { }
	// asked each tic an empty hand of the set's is swung, with RSQ Melee there: it closes
	virtual void Clench(PlayerInfo p, int role) { }
	// what this hand is to somebody who punches (RSQ Melee): 0 no hand of yours, 1 a fist that is a weapon, 2 an empty hand, -1 a hand that is busy with a gun
	virtual int Punches(PlayerInfo p, int role) { return 0; }
	// that punch landed on somebody
	virtual void Landed(PlayerInfo p, int role, Actor who) { }
	// the picture HeldHand names, with the two hand signs too (tools/signs.py: poses 8 and 9 of the hand): the frame of the first of them, or -1: it has none
	virtual int SignHand(PlayerInfo p) { return -1; }
	// the first body's hand in the colours this set has it in, a picture of models/rsqav without its .png (what holds the ShieldSaw): "" as that body wears it
	virtual String HandSkin(PlayerInfo p) { return ""; }
	// the hands it draws on its guns and by themselves wear this picture now ("": their own). Told every tic: it keeps what it did
	virtual void Dress(PlayerInfo p, String path, String pic) {}
}

class RSQAV_Handler : EventHandler
{
	enum EPart
	{
		P_TORSO, P_COLLAR, P_HEAD,
		P_UARM_R, P_UARM_L, P_FARM_R, P_FARM_L, P_HAND_R, P_HAND_L,
		P_THIGH_R, P_THIGH_L, P_SHIN_R, P_SHIN_L, P_FOOT_R, P_FOOT_L,
		P_HOL_R, P_HOL_L, P_CHEST_R, P_CHEST_L, P_BACK,           // the holsters on the body (tools/mounts.py)
		P_COUNT
	};

	// Nothing here is worth a save game: it is all rebuilt from the headset in one tic.
	transient RSQAV_Part parts[P_COUNT];
	transient RSQAV_Part pulse[P_COUNT];     // the red breathing at low health: a second copy of a few pieces (Place)
	transient RSQAV_Limb arm[2];
	transient bool shine;                    // Your Body, Shine
	transient Weapon handOn[2];              // the last hand told to shine or not, by role: which weapon, and the picture (skins.zs Hand)
	transient String handIs[2];
	transient double cuffNow[2];              // how far each sleeve reaches over its wrist (math.zs RSQAV_Cuff)
	transient RSQAV_ArmEar ear;
	RSQAV_ArmHolder armHolder;                // who answers for them with the other hand empty
	transient RSQAV_ArmNow armNow[2];         // the arms as the weapons' own layers (armlayer.zs): 0 the main hand's, 1 the other's
	transient RSQAV_Limb leg[2];
	transient bool swept;
	transient int body;                      // which body is worn (which.zs)
	transient bool bodySet;
	transient Array<double> sph;             // its cull spheres
	transient Array<int> sphAt;

	transient bool hasBodyYaw;
	transient double bodyYaw;
	transient double standEye;          // metres: the highest the head has been
	transient double lastHmd;
	transient double gaitPhase, gaitAmp;
	transient Vector3 gaitDir;
	transient Vector3 lastPawn;
	transient bool hasLastPawn;

	// per hand: 0 right, 1 left
	transient bool hasPrevRel[2];
	transient Vector3 prevRel0, prevRel1;
	transient double prevYaw[2], prevPitch[2], prevRoll[2];

	// RSQ Tactical Rig, found by name: no rig, no change
	transient Service rigBody;
	transient bool rigLooked;

	transient CVar cvEnable, cvHands, cvArms, cvTorso, cvLegs, cvNet, cvEye, cvBack, cvDown, cvFade, cvLookBack, cvHolsters;
	transient CVar cvGF, cvGU, cvGI, cvHY, cvHP, cvHR, cvArmFit, cvPredict, cvTurn, cvDebug;
	transient CVar cvVu, cvHAdj, cvCrouchBtn, cvScheme, cvWScale;
	transient CVar cvBench, cvBA, cvBP, cvBR, cvBF, cvBD;
	transient CVar cvArmLayer, cvBody, cvFit, cvSkin; transient String fitName; transient int fitN, fitRow, fitAsk; transient bool fitGot;
	transient int fit, fitLook;          // YOUR OUTFIT (fits.zs): its number, and for a living one the look it is
	transient String fitPath, fitHand, fitOwn; // what a hand of the first marine's wears now, "" its own (skins.zs HandNow)
	transient CVar cvCull, cvCullFov, cvLit, cvArmor, cvHurt, cvLow, cvDamage, cvShine;
	transient bool cvReady;

	private void FindCVars()
	{
		cvReady = true;
		cvBody = CVar.FindCVar('rsqav_body');   cvFit = CVar.FindCVar('rsqav_outfit');   cvSkin = CVar.FindCVar('rsqav_skin');   fitRow = -1;
		cvEnable = CVar.FindCVar('rsqav_enable');     cvHands = CVar.FindCVar('rsqav_hands');
		cvArms = CVar.FindCVar('rsqav_arms');         cvTorso = CVar.FindCVar('rsqav_torso');
		cvLegs = CVar.FindCVar('rsqav_legs');         cvNet = CVar.FindCVar('rsqav_netplay');
		cvEye = CVar.FindCVar('rsqav_eyeheight');     cvBack = CVar.FindCVar('rsqav_torso_back');
		cvDown = CVar.FindCVar('rsqav_torso_down');   cvFade = CVar.FindCVar('rsqav_torso_lookfade');
		cvLookBack = CVar.FindCVar('rsqav_torso_lookback');
		cvHolsters = CVar.FindCVar('rsqav_holsters');
		cvGF = CVar.FindCVar('rsqav_grip_fwd');       cvGU = CVar.FindCVar('rsqav_grip_up');
		cvGI = CVar.FindCVar('rsqav_grip_in');        cvHY = CVar.FindCVar('rsqav_hand_yaw');
		cvHP = CVar.FindCVar('rsqav_hand_pitch');     cvHR = CVar.FindCVar('rsqav_hand_roll');
		cvPredict = CVar.FindCVar('rsqav_predict');
		cvArmFit = CVar.FindCVar('rsqav_armfit');   cvTurn = CVar.FindCVar('rsqav_body_turn');
		cvDebug = CVar.FindCVar('rsqav_debug');
		// the engine's own, read only
		cvVu = CVar.FindCVar('vr_vunits_per_meter');  cvHAdj = CVar.FindCVar('vr_height_adjust');
		cvCrouchBtn = CVar.FindCVar('vr_crouch_use_button');
		cvScheme = CVar.FindCVar('vr_control_scheme');
		cvWScale = CVar.FindCVar('vr_weaponScale');
		cvBench = CVar.FindCVar('rsqav_bench');       cvBA = CVar.FindCVar('rsqav_bench_a');
		cvBP = CVar.FindCVar('rsqav_bench_p');        cvBR = CVar.FindCVar('rsqav_bench_r');
		cvBF = CVar.FindCVar('rsqav_bench_f');        cvBD = CVar.FindCVar('rsqav_bench_d');
		cvCull = CVar.FindCVar('rsqav_cull');         cvCullFov = CVar.FindCVar('rsqav_cull_fov');
		cvLit = CVar.FindCVar('rsqav_lit');           cvArmLayer = CVar.FindCVar('rsqav_armlayer');
		cvArmor = CVar.FindCVar('rsqav_armor');       cvHurt = CVar.FindCVar('rsqav_hurt');
		cvDamage = CVar.FindCVar('rsqav_damage');
		cvShine = CVar.FindCVar('rsqav_shine');
		cvLow = CVar.FindCVar('rsqtr_vest_low');     // the health under which the body breathes red: the rig torso's own setting, kept under its name so a value already set carries over
	}

	private static double F(CVar c, double def)
	{
		if (c == null) return def;
		return c.GetFloat();
	}

	private static bool B(CVar c, bool def)
	{
		if (c == null) return def;
		return c.GetInt() != 0;
	}

	// ------------------------------------------------------------------ pieces

	private static class<Actor> PartClass(int i)
	{
		switch (i)
		{
		case P_TORSO:   return (class<Actor>)("RSQAV_Torso");
		case P_COLLAR:  return (class<Actor>)("RSQAV_Collar");
		case P_HEAD:    return (class<Actor>)("RSQAV_Head");
		case P_UARM_R:  return (class<Actor>)("RSQAV_UArmR");
		case P_UARM_L:  return (class<Actor>)("RSQAV_UArmL");
		case P_FARM_R:  return (class<Actor>)("RSQAV_FArmR");
		case P_FARM_L:  return (class<Actor>)("RSQAV_FArmL");
		case P_HAND_R:  return (class<Actor>)("RSQAV_HandR");
		case P_HAND_L:  return (class<Actor>)("RSQAV_HandL");
		case P_THIGH_R: return (class<Actor>)("RSQAV_ThighR");
		case P_THIGH_L: return (class<Actor>)("RSQAV_ThighL");
		case P_SHIN_R:  return (class<Actor>)("RSQAV_ShinR");
		case P_SHIN_L:  return (class<Actor>)("RSQAV_ShinL");
		case P_FOOT_R:  return (class<Actor>)("RSQAV_FootR");
		case P_FOOT_L:  return (class<Actor>)("RSQAV_FootL");
		case P_HOL_R:   return (class<Actor>)("RSQAV_HolR");
		case P_HOL_L:   return (class<Actor>)("RSQAV_HolL");
		case P_CHEST_R: return (class<Actor>)("RSQAV_ChestR");
		case P_CHEST_L: return (class<Actor>)("RSQAV_ChestL");
		case P_BACK:    return (class<Actor>)("RSQAV_Back");
		}
		return null;
	}

	private RSQAV_Part Make(int i, Vector3 at)
	{
		if (parts[i] != null) return parts[i];
		let a = RSQAV_Part(Actor.Spawn(PartClass(i), at));
		if (a != null) a.fresh = true;
		parts[i] = a;
		return a;
	}

	private void Drop(int i)
	{
		if (parts[i] != null)
		{
			parts[i].Destroy();
			parts[i] = null;
		}
		DropPulse(i);
	}

	// WHICH BODY (Your Body, Marine). Another one: every piece goes and is made again, the limbs are measured again, and what was learned of the reach is kept.
	private void Wear()
	{
		int b = cvBody ? clamp(cvBody.GetInt(), 0, RSQAV_B.COUNT - 1) : 0;
		if (bodySet && b == body) return;
		if (bodySet) DropAll();
		bodySet = true;
		body = b;
		RSQAV_B.Spheres(b, sph, sphAt);
		RSQAV_Mounts.Spheres(b, sph, sphAt);
		arm[0] = null;
		frTic = 0;
		for (int h = 0; h < 2; h++) { armNow[h] = null; handOn[h] = null; gunSeen[h] = null; gunFound[h] = -1; }
	}

	private void DropPulse(int i)
	{
		if (pulse[i] != null)
		{
			pulse[i].Destroy();
			pulse[i] = null;
		}
	}

	private void DropAll()
	{
		for (int h = 0; h < 2; h++)
		{
			RSQAV_ArmNow.Show(players[consoleplayer], null, h, false, 0, 0);
			if (armNow[h] != null) armNow[h].has = false;
		}
		for (int i = 0; i < P_COUNT; i++) Drop(i);
		GearOff();
		hasBodyYaw = false;
		hasLastPawn = false;
		hasPrevRel[0] = false;
		hasPrevRel[1] = false;
	}

	// RESET AVATAR (the rig's recenter key; owner 2026-12-24 15:17). The body as on a map's first tic: every piece made again, nothing remembered. The rig puts the turn, the head's pitch
	// and the kept height right on the same press (body.zs ResetAll); this is the body's own: its height goes only up, so a headset once lifted off left him too tall for good.
	void StartOver()
	{
		DropAll();
		standEye = 0; lastHmd = 0;
		gaitPhase = 0; gaitAmp = 0;
		arm[0] = null;                                  // (WorldTick makes all four limbs again)
		frTic = 0; ctlTic = 0; ctlHas0 = false; ctlHas1 = false;
		geTic = 0; geLp = 0; geLr = 0; geSwell = 0; geDip = 0; geLean = (0, 0); geLeanV = (0, 0); geKick = (0, 0); geFall = 0; geSink = 0; geSinkV = 0;
		for (int h = 0; h < 2; h++)
		{
			armNow[h] = null; handOn[h] = null; gunSeen[h] = null; gunFound[h] = -1;
			holdTic[h] = 0; holdE[h] = 0; holdFar[h] = false;
			geFeel[h] = false; geFlat[h] = 0; geMine[h] = false; geUp[h] = false; geRubs[h] = false; geTuck[h] = 0; geFist[h] = 0; geOnChest[h] = false;
			geSign[h] = 0; geSignT[h] = 0; sgWant[h] = 0; sgAsk[h] = 0;
		}
		Sweep();
	}

	// A loaded save or a revisited hub map can hold pieces this handler no longer has pointers to.
	private void Sweep()
	{
		swept = true;
		let it = ThinkerIterator.Create("RSQAV_Part");
		RSQAV_Part a;
		while ((a = RSQAV_Part(it.Next())) != null)
		{
			bool mine = false;
			for (int i = 0; i < P_COUNT; i++)
			{
				if (parts[i] == a || pulse[i] == a) mine = true;
			}
			if (!mine) a.Destroy();
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		swept = false;
	}

	override void WorldUnloaded(WorldEvent e)
	{
		DropAll();
	}

	// THE VIEW CULL. A piece none of which can be in your view is flagged +ONLYVISIBLEINMIRRORS for the tic: the
	// renderer drops it before any model work (hw_sprites.cpp:844) and still draws it in a mirror. "Can be in view"
	// is a cone round where the head points, CULL_SLACK wider than the headset's own field of view (rsqav_cull_fov) to
	// cover the head turning on between tics; a piece is its spheres (RSQAV_C.SPH, measured from the meshes by
	// tools/bake.py; tools/cull_check.py checks they never hide a vertex that is in view).
	// The head's pitch is the rig's, kept honest (RSQTR_BodyService "head.pitch"), when the rig is loaded: the pawn's
	// own pitch can sit off the headset's for good after a pause or a scope (body.zs TrackPitch).
	const CULL_SLACK = 8.0;
	transient bool cullOn;
	transient Vector3 cullEye, cullDir;
	transient double cullCos;
	transient bool armored, lit;         // this tic's looks (own.zs)
	transient int hurt;                  // how badly hurt, 0 to 3 (skins.zs)

	// THE RIG TORSO'S TWO SIGNALS, WORN BY THIS BODY (vest.zs, RS_VRBody's rule):
	//   blue armour    the suit's green plates turn blue: a blue suit worn, 150 armour or more, or armour that saves half
	//   low health     red breathing over it: a second copy of the torso and of both forearms (what you see of yourself
	//                  while you fight), a hair bigger, drawn as a flat red that swells and fades. Under Low Health
	//                  (rsqtr_vest_low, 35: the rig torso's setting, kept under its name).
	// Which skins those are, and whether armour shows at all, is each body's own answer: own.zs.
	const PULSE_GROW = 1.012;

	// AN ARM REACHES ITS HAND (2026-12-22). The bodies were made for games, not for your arms: at a 1.65 m eye B.J.'s is 44 cm
	// from shoulder to wrist, where a person's is about 53. A hand held out was then drawn past the end of the sleeve. So an
	// arm is never shorter than a person's for the eye height (ARM_PERSON, shoulder to wrist over eye height), and past its
	// full reach it stretches as far as it has to. Each piece is drawn longer along its bone.
	// IT NEVER LETS GO OF THE HAND (2026-12-22, his PC, the Slayer: "the arms are short so the hands evidently stretch out and the mesh
	// seperates". It used to stop at 1.3 times). And IT LEARNS YOUR ARM: each time you reach past it, it grows a little toward the length
	// that takes, up to ARM_FIT_MAX, and keeps it (rsqav_armfit), so it bends at the elbow like yours and has no need to stretch.
	// (2026-12-25, the owner: "our arms are long and big we look like a gorilla": the most was 1.4, it never came back down and it was saved, on top of a
	// length that is a person's already. Now 1.08, a saved 1.4 is read as that, and the shoulder gives more before an arm grows)
	const ARM_PERSON = 0.321;
	const ARM_STRETCH = 4.0;             // only against a controller that has lost its tracking
	const ARM_FIT_MAX = 1.08;
	const ARM_SHRUG = 3.2;               // how far the shoulder goes with a reach, in the body's units (it was 2.2)
	const ARM_FIT_STEP = 0.004;          // a tic: a third of the way in a second of reaching
	transient double armFit;             // 0 not read yet
	private void Learn(double need)
	{
		if (need <= armFit || need > 1.7) return;                       // (further than any arm: a hand put down, or lost)
		armFit = min(min(need, armFit + ARM_FIT_STEP), ARM_FIT_MAX);
		if (cvArmFit && armFit - cvArmFit.GetFloat() > 0.02) cvArmFit.SetFloat(armFit);
	}
	transient double pulseAlpha;         // this tic's red: 0 none

	private void Look(PlayerPawn pmo)
	{
		armored = B(cvArmor, true) && RSQAV_Own.Armored(pmo);
		fit = cvFit ? clamp(cvFit.GetInt(), 0, RSQAV_Fit.COUNT - 1) : 0;
		if (fit > 0 && fit < RSQAV_Fit.PAINTED)                                 // (the pictures are a file of their own: tools/fits_pack.py)
		{
			if (fitAsk != fit) { fitAsk = fit; fitGot = TexMan.CheckForTexture(RSQAV_Skins.FIT_PATH .. "rqf_" .. RSQAV_Fit.Stem(fit) .. "_m.jpg", TexMan.Type_Any).IsValid(); }
			if (!fitGot) fit = 0;
		}
		// another mod's skin, by name (fits.zs). The menu's row takes it off again
		if (cvSkin)
		{
			int row = cvFit ? cvFit.GetInt() : 0;
			if (fitRow >= 0 && row != fitRow && cvSkin.GetString() != "") cvSkin.SetString("");
			fitRow = row;
			String sn = cvSkin.GetString();
			if (!(sn == fitName)) { fitName = sn; fitN = (fitN + 1) & 15; }        // (a new number: everything it is on is told again)
			if (sn != "" && TexMan.CheckForTexture("models/rsqav/fit/rqf_" .. sn .. "_m.jpg", TexMan.Type_Any).IsValid()) fit = RSQAV_Fit.OTHERS + fitN;
		}
		fitLook = RSQAV_Fit.Living(fit);
		fitOwn = "";
		for (int k = 0; k < wristSrc.Size() && fitOwn == ""; k++) if (wristSrc[k] != null) fitOwn = wristSrc[k].HandSkin(pmo.player);
		[fitPath, fitHand] = RSQAV_Skins.HandNow(fitOwn, lkGold ? LK_GOLD : fitLook, fit);
		for (int k = 0; k < wristSrc.Size(); k++) if (wristSrc[k] != null) wristSrc[k].Dress(pmo.player, fitPath, fitHand);
		lit = B(cvLit, false);
		hurt = B(cvDamage, true) ? RSQAV_Skins.Hurt(pmo) : 0;
		shine = B(cvShine, true);

		pulseAlpha = 0;
		double low = cvLow != null ? cvLow.GetInt() : 35;
		if (B(cvHurt, true) && pmo.health < low) pulseAlpha = 0.04 + 0.16 * (0.5 + 0.5 * sin(Level.maptime * 9.0));   // a flat colour reads far stronger than a red skin would: on the rig 0.38 hid the armour
	}

	private void PlacePulse(int pi, RSQAV_Part a, Vector3 mp, double s, bool jump)
	{
		bool want = pulseAlpha > 0 && (pi == P_TORSO || pi == P_FARM_R || pi == P_FARM_L);
		if (!want)
		{
			DropPulse(pi);
			return;
		}
		RSQAV_Part q = pulse[pi];
		bool made = q == null;
		if (made)
		{
			q = RSQAV_Part(Actor.Spawn(PartClass(pi), mp));
			pulse[pi] = q;
			if (q == null) return;
			q.SetShade("d01010");
		}
		q.Scale = a.Scale * PULSE_GROW;
		q.angle = a.angle;
		q.pitch = a.pitch;
		q.roll = a.roll;
		RSQTR_Carry.Put(q, mp, !(jump || made));
		q.bOnlyVisibleInMirrors = a.bOnlyVisibleInMirrors;
		// the torso's own fade carries over, so a faded torso does not come back as a red one
		q.A_SetRenderStyle(pulseAlpha * (pi == P_TORSO ? torsoFade : 1.0), STYLE_TranslucentStencil);
	}
	transient double torsoFade;
	transient int tests;                 // spheres tested this tic (debug)

	private bool InView(int pi, Vector3 vis, double ang, double pit, double rol, double s, double lk = 1.0)
	{
		Vector3 ax = RSQAV_M.AxX(ang, pit);
		Vector3 ay = RSQAV_M.AxY(ang, pit, rol);
		Vector3 az = RSQAV_M.AxZ(ang, pit, rol);
		int to = sphAt[pi + 1] * 4;
		for (int i = sphAt[pi] * 4; i < to; i += 4)
		{
			tests++;
			Vector3 d = vis + (ax * sph[i] + ay * sph[i + 1] + az * (sph[i + 2] * lk)) * s - cullEye;
			double r = sph[i + 3] * s * lk;
			double l = d.Length();
			if (l <= r) return true;                           // the eye is inside it
			double c = (d dot cullDir) / l;                    // cosine of the angle from where the head points
			if (c >= cullCos) return true;                     // its middle is in the cone
			// its edge: cos(angle - the angle its radius covers) against the cone's
			double sr = r / l;
			if (c * sqrt(1.0 - sr * sr) + sqrt(max(0.0, 1.0 - c * c)) * sr > cullCos) return true;
		}
		return false;
	}

	// Put a piece where the solve wants it. Position is visual space; the map's z is that over the stretch.
	// (lk: how much longer than it was modelled a limb's piece is drawn, along its own bone: see ARM_PERSON above)
	private void Place(int pi, Vector3 vis, double ang, double pit, double rol, double s, double ps, double lk = 1.0)
	{
		RSQAV_Part a = Make(pi, players[consoleplayer].mo.pos);
		if (a == null) return;
		Vector3 mp = (vis.x, vis.y, vis.z / ps);
		a.Scale = (s, s * lk);
		a.angle = ang;
		a.pitch = pit;
		a.roll = rol;
		// A new piece, or a teleport: land there, do not streak across the map through the interpolation.
		bool jump = a.fresh || (mp - a.pos).Length() > 96.0;
		RSQTR_Carry.Put(a, mp, !jump);
		a.fresh = false;
		int ws = pi >= P_HOL_R ? RSQAV_Mounts.Look(body, lit, armored) : RSQAV_B.Sprite(body, pi, lit, armored);
		if (a.sprite != ws) a.sprite = ws;
		// (the enum has the right piece before the left one of every pair; the hands stay clean: they are other pictures in most packs)
		if (pi < P_HOL_R && pi != P_HAND_R && pi != P_HAND_L && pi != P_UARM_R && pi != P_UARM_L && pi != P_FARM_R && pi != P_FARM_L) RSQAV_Skins.Piece(a, body, pi <= P_HEAD ? GeLevel(2) : RSQAV_Skins.Of(1 - (pi & 1), hurt), armored, shine, false, lkGold ? LK_GOLD : fitLook, fit);
		// the head and the collar are mirror-only always (parts.zs)
		if (pi != P_HEAD && pi != P_COLLAR) a.bOnlyVisibleInMirrors = cullOn && !InView(pi, vis, ang, pit, rol, s, lk);
		PlacePulse(pi, a, mp, s, jump);
	}

	// ------------------------------------------------------------------ RSQ Tactical Rig, by name

	// the rig's body heading for this pawn, or 999 when there is no rig or its body has not started
	private double RigYaw(PlayerPawn pmo)
	{
		if (!rigLooked)
		{
			rigLooked = true;
			// (a pack that carries this code under its own names, with RSQ Tactical Rig or RSQ Avatar loaded beside it: the
			// loaded one's heading, because its holsters are the ones worn then: rig.zs Outranked)
			let it = ServiceIterator.Find(/*keep*/"RSQTR_BodyService");
			Service sv;
			while ((sv = it.Next()) != null)
			{
				if (rigBody == null || sv.GetClassName() == /*keep*/'RSQTR_BodyService') rigBody = sv;
			}
		}
		if (rigBody == null) return 999;
		return rigBody.GetDouble("body.yaw", "", 0, 0, pmo);
	}

	// the head's pitch, degrees down: the rig's, kept honest, when it is loaded and answers; else the pawn's own
	private double HeadPitch(PlayerPawn pmo)
	{
		if (rigBody != null)
		{
			double hp = rigBody.GetDouble("head.pitch", "", 0, 0, pmo);
			if (hp < 900.0) return hp;
		}
		return pmo.pitch;
	}

	// THE SPRITE MARINE LEAVES THE MIRROR while this body stands in for it: a map mirror draws every actor, your own
	// pawn's sprite included (mirrorbody.zs measured it), so without this a mirror shows two bodies. The rig does the
	// same for its own torso and writes the flag only when its own answer changes, so when this body goes, the flag
	// is handed back as the rig would have it.
	transient bool hidPawn;

	private void PawnInMirrors(PlayerPawn pmo, bool hide)
	{
		if (pmo == null) return;
		if (hide)
		{
			pmo.bInvisibleInMirrors = true;
			hidPawn = true;
		}
		else if (hidPawn)
		{
			hidPawn = false;
			pmo.bInvisibleInMirrors = false;     // (2026-12-21: there is no rig torso in this mod to stand in for the sprite marine)
		}
	}

	// ------------------------------------------------------------------ guns that bring their own hand (RSQAVHND)

	// WHAT A GUN ASKS OF THE HAND THAT HOLDS IT, in a lump named RSQAVHND, one line a hand. Two kinds of line:
	//     <weapon class>  main|off  pose <name>       this body's own hand holds it, in that finger pose: a pose of
	//                                                 tools/handposes.txt (the FBX hand's pose data, bent into this
	//                                                 body's own finger bones and baked as a frame of the hand)
	//     <weapon class>  main|off  <x> <y> <z>       the set draws its own hand on the gun:
	// x y z is where that hand's WRIST is, in centimetres in the controller's own frame (x along the aim, y left, z up),
	// given for a right hand; the left is its mirror. That is the frame a held model is made in, so a set knows the
	// numbers already. While the player holds that class (or one built on it) in that hand, this body does not draw its
	// own hand there and runs the forearm to the wrist the set gave, so the set's hand, drawn on the gun every frame,
	// is the one hand you see and the arm meets it. Every lump of the name is read; a later line for a class wins.
	// "main" is the gun hand (ReadyWeapon), "off" the other (OffhandWeapon).
	transient bool gunRead;
	transient Array<RSQAV_WristSource> wristSrc;    // every set that says where its hands are tic by tic
	transient Vector3 ctlAt0, ctlX0, ctlY0, ctlZ0, ctlAt1, ctlX1, ctlY1, ctlZ1;    // each controller's frame as last worked out (0 right, 1 left)
	transient bool ctlHas0, ctlHas1;
	transient Vector3 ctlE0, ctlE1;       // the same as an actor's angle, pitch and roll; what is held is stood in the mirror by these (mirrorbody.zs), so it moves with the arm
	transient int ctlTic;                 // maptime + 1 they were worked out in

	// THE HANDS AS THE LAST FRAME DREW THEM, AT FULL PRECISION (2026-12-22). The series' hand sync carries them in quarter units, 7 mm, through a
	// network event: fine for a punch, but an arm led a tic ahead shook by twice that beside a hand that did not. This body is drawn on this
	// machine alone, so its hands go straight across, in settings no config or save ever sees (nosave noarchive; a frame may write those).
	ui transient CVar toTic[7];
	transient CVar fromFrame[7];
	static const Name HANDS[] = { 'rsqav_h0x', 'rsqav_h0y', 'rsqav_h0z', 'rsqav_h1x', 'rsqav_h1y', 'rsqav_h1z', 'rsqav_hat' };
	override void RenderOverlay(RenderEvent e)
	{
		if (consoleplayer < 0 || !playeringame[consoleplayer]) return;
		let mo = players[consoleplayer].mo;
		if (!mo || !mo.OverrideAttackPosDir || mo.AttackPos == mo.OffhandPos) return;
		if (!toTic[6]) for (int i = 0; i < 7; i++) toTic[i] = CVar.FindCVar(HANDS[i]);
		if (!toTic[6]) return;
		// from what this build of the engine hung them on (math.zs RSQAV_Ctl)
		Vector3 on = RSQAV_Ctl.Pc() ? e.ViewPos : (mo.pos.x, mo.pos.y, e.ViewPos.z);
		Vector3 a = mo.AttackPos - on, b = mo.OffhandPos - on;
		toTic[0].SetFloat(a.x); toTic[1].SetFloat(a.y); toTic[2].SetFloat(a.z);
		toTic[3].SetFloat(b.x); toTic[4].SetFloat(b.y); toTic[5].SetFloat(b.z);
		toTic[6].SetInt(level.maptime + 1);
	}
	// a hand against the body, in the map, now
	private Vector3 HandNow(PlayerPawn pmo, int which)
	{
		if (!fromFrame[6]) for (int i = 0; i < 7; i++) fromFrame[i] = CVar.FindCVar(HANDS[i]);
		int at = fromFrame[6] ? fromFrame[6].GetInt() : 0;
		int age = level.maptime + 1 - at;
		if (at <= 0 || age < 0 || age > 10) return RSQTR_HandSync.Fix(pmo, which ? pmo.OffhandPos : pmo.AttackPos, which);
		int k = which * 3;
		return (pmo.pos.x + fromFrame[k].GetFloat(), pmo.pos.y + fromFrame[k + 1].GetFloat(), pmo.player.viewz + fromFrame[k + 2].GetFloat());
	}
	transient int shHand; transient Weapon shOn; transient String shIs;      // the hand on the ShieldSaw: 1 it is ours, -1 not; whose it was last, and its colours
	transient int srcWas0, srcWas1;                 // rsqav_debug: what the sets' wrist sources last said for the gun hand and the other hand
	transient Map<Name, int> gunLine;        // class name + ":0" or ":1" -> index into gunWrist
	transient Array<double> gunWrist;        // x, y, z a line
	transient Array<int> gunPose;            // a line's pose (a frame of the hand), or -1 for a line that gives a wrist
	transient class<Weapon> gunSeen[2];      // per role (0 main, 1 off): the class last looked up...
	transient int gunFound[2];               // ...and its line, or -1

	private void ReadGunHands()
	{
		gunRead = true;
		wristSrc.Clear();
		for (int i = 0; i < AllClasses.Size(); i++)
		{
			class<RSQAV_WristSource> c = (class<RSQAV_WristSource>)(AllClasses[i]);
			if (c != null && c != "RSQAV_WristSource") wristSrc.Push(RSQAV_WristSource(new(c)));
		}
		gunSeen[0] = null; gunSeen[1] = null; gunFound[0] = -1; gunFound[1] = -1;
		int l = -1;
		while ((l = Wads.FindLump("RSQAVHND", l + 1, Wads.AnyNamespace)) >= 0)
		{
			Array<String> ls;
			Wads.ReadLump(l).Split(ls, "\n");
			for (int i = 0; i < ls.Size(); i++)
			{
				String t = ls[i];
				int cut = t.IndexOf("//");
				if (cut >= 0) t = t.Left(cut);
				t.Replace("\t", " ");
				t.Replace("\r", " ");
				Array<String> w;
				t.Split(w, " ", TOK_SKIPEMPTY);
				if (w.Size() < 4) continue;
				String role = w[1].MakeLower();
				bool glove = role == "mainglove" || role == "offglove";                 // where the set's own glove ends, for a body that wears it (which.zs Gloves)
				if (role != "main" && role != "off" && !glove) continue;
				Name key = w[0].MakeLower() .. (glove ? ":g" : ":") .. (role.Left(4) == "main" ? "0" : "1");
				if (w[2] ~== "pose")
				{
					int f = RSQAV_C.HandPose(w[3]);
					if (f < 0)
					{
						Console.Printf("RSQ_Avatar: RSQAVHND names a hand pose this body does not have: %s", w[3]);
						continue;
					}
					gunLine.Insert(key, gunPose.Size());
					gunPose.Push(f);
					gunWrist.Push(0); gunWrist.Push(0); gunWrist.Push(0);
					continue;
				}
				if (w.Size() < 5) continue;
				gunLine.Insert(key, gunPose.Size());
				gunPose.Push(-1);
				gunWrist.Push(w[2].ToDouble()); gunWrist.Push(w[3].ToDouble()); gunWrist.Push(w[4].ToDouble());
			}
		}
	}

	// the line for what this hand holds, or -1. role 0 the gun hand, 1 the other. Looked up when the class changes.
	private int GunHand(PlayerInfo p, int role)
	{
		Weapon w = role == 0 ? p.ReadyWeapon : p.OffhandWeapon;
		class<Weapon> c = w != null ? w.GetClass() : null;
		if (c == gunSeen[role]) return gunFound[role];
		gunSeen[role] = c;
		gunFound[role] = -1;
		String tail = role == 0 ? ":0" : ":1";
		bool setOwn = false;                                 // the set has this body's own hands on its guns (a wrist source says)
		for (int k = 0; k < wristSrc.Size() && !setOwn; k++) if (wristSrc[k] != null) setOwn = wristSrc[k].OwnHands(p);
		class<Object> k = c;
		while (k != null && k != "Weapon")
		{
			String nm = k.GetClassName();
			Name key = nm.MakeLower() .. tail;
			if (RSQAV_B.Gloves(body) && !setOwn)
			{
				Name g = nm.MakeLower() .. ":g" .. (role == 0 ? "0" : "1");
				if (gunLine.CheckKey(g)) key = g;
			}
			if (gunLine.CheckKey(key))
			{
				gunFound[role] = gunLine.Get(key);
				break;
			}
			k = k.GetParentClass();
		}
		return gunFound[role];
	}

	// ------------------------------------------------------------------ the tic

	override void WorldTick()
	{
		if (!cvReady) FindCVars();
		if (!gunRead) ReadGunHands();
		Wear();
		if (!ear)
		{
			let c = RSQTR_Carry(EventHandler.Find("RSQTR_Carry"));
			if (c) { ear = new("RSQAV_ArmEar"); ear.av = self; c.ears.Push(ear); }
		}
		if (!swept) Sweep();

		PlayerInfo p = players[consoleplayer];
		PlayerPawn pmo = p.mo;
		if (!Live(pmo))
		{
			DropAll();
			PawnInMirrors(pmo, false);
			ShieldBare(pmo);
			if (pmo != null && pmo.player != null && EngineBody(pmo)) { if (!multiplayer) NoGlove(pmo); EngineHolsters(p, pmo); }
			return;
		}
		if (arm[0] == null)
		{
			for (int i = 0; i < 2; i++)
			{
				arm[i] = RSQAV_Limb.Create(RSQAV_B.ArmL1(body, i), RSQAV_B.ArmL2(body, i), RSQAV_C.ARM_TH_MIN);
				leg[i] = RSQAV_Limb.Create(RSQAV_B.LegL1(body, i), RSQAV_B.LegL2(body, i), RSQAV_C.LEG_TH_MIN);
			}
			gaitDir = (1, 0, 0);
		}
		int bench = cvBench ? cvBench.GetInt() : 0;
		if (bench > 0 && bench <= P_COUNT)
		{
			PawnInMirrors(pmo, false);
			Bench(pmo, bench - 1);
			return;
		}
		// what the tic costs, for the debug line: wall-clock, so only read it on a quiet machine
		bool dbg = B(cvDebug, false);
		double t0 = dbg ? MSTimeF() : 0.0;
		SolveBody(p, pmo);
		if (dbg)
		{
			costMs += MSTimeF() - t0;
			costN++;
		}
	}
	transient double costMs;
	transient int costN;

	// the body is shown for this pawn: yours, alive, the mod on (and in a net game only with its own switch)
	// ---- A HAND THAT STAYS ON WHAT IT HOLDS, for other mods (RSQAV_RSQ_HandHold, at the foot of this file; 2026-12-23, the owner of the
	// break room's machines: "when we rack the pistol, our hand rides the slide": he wants that on a paddle, a joystick, a cue).
	// Asked again every tic; two tics without the call and the hand is let go. Per role: 0 the gun hand, 1 the other.
	const HOLD_TICS = 2;                 // how long one call lasts
	const HOLD_EASE = 0.25;              // of the way to the thing, or back, a tic: about 4 tics
	transient int holdTic[2];            // level.maptime + 1 of the last call (0: never)
	transient int holdPose[2];           // a frame of the hand (consts.zs HandPose)
	transient Actor holdMark[2];         // where the controller would be with the hand exactly on the thing, or null: only the pose
	transient double holdE[2];           // 0 on the controller ... 1 on the thing
	transient bool holdFar[2];           // the thing is further off than the arm reaches: the hand is back on the controller
	transient Vector3 holdAt[2];         // the thing's place and angles when last seen, for the way back
	transient Vector3 holdAng[2];

	int Hold(String pose, int role, Actor marker)
	{
		if (!cvReady) FindCVars();
		int k = RSQAV_C.HandPose(pose);
		role = role ? 1 : 0;
		if (k < 0 || multiplayer || !playeringame[consoleplayer] || !Live(players[consoleplayer].mo)) return 0;
		// (a marker just given: a rough look at once, so the first answer is not a yes that the body's solve takes back a tic later)
		if (holdMark[role] != marker || holdTic[role] < level.maptime) holdFar[role] = marker != null && (marker.pos.xy - players[consoleplayer].mo.pos.xy).Length() > 48.0;
		holdTic[role] = level.maptime + 1; holdPose[role] = k; holdMark[role] = marker;
		return holdFar[role] ? 0 : 1;
	}

	// THE BODY IS OFF: the Marine's hand and forearm on the shield (2027-01-01), as on everything else then. Put back where the body's own is chosen (SolveBody)
	private void ShieldBare(PlayerPawn pmo)
	{
		if (pmo == null || pmo.player == null || pmo.health <= 0 || pmo != players[consoleplayer].mo || EngineBody(pmo)) return;
		Weapon w = pmo.player.OffhandWeapon;
		if (w == null || w.GetClassName() != /*keep*/'SSQ_ShieldSaw' || (shOn == w && shIs == "bare")) return;
		if (Wads.CheckNumForFullName("models/hand/hand_hero.md3") < 0) return;
		shOn = w; shIs = "bare";
		w.A_ChangeModel('None', 2, "models/hand/", 'hand_hero.md3', 2, "models/hand/", 'rsq_marine.png');
	}

	private bool Live(PlayerPawn pmo)
	{
		return pmo != null && playeringame[consoleplayer] && pmo == players[consoleplayer].mo && pmo.health > 0
			&& B(cvEnable, true) && (!multiplayer || B(cvNet, false)) && !EngineBody(pmo);
	}

	// ONE BODY (2026-12-28, the owner: "i only wanted to run with one Avatar"). RS Engine has a body of its own, on real bones, in its engine. While that body
	// stands on this pawn, this one is not worn: no pieces, no arms, no hands, and whoever asks (Worn, RSQ_BodyWorn) hears no. With no body of the engine's on
	// him (none installed, or Body set to Off there) this one is worn as ever, so there is always one and never two. The holsters stay: they hang from the head.
	// QuestZDoom 17.3 has no class of that name, so there the question is asked once and the answer is always no.
	transient int ebAsked;                   // 0 not asked yet, 1 this engine has none, 2 it has
	transient class<Actor> ebClass;
	transient Actor ebMine;                  // the body last found on him
	transient int ebNext;                    // when to look again
	bool EngineBody(PlayerPawn pmo)
	{
		if (ebAsked == 1 || pmo == null) return false;
		if (ebAsked == 0)
		{
			String n = "RSA_AvatarBase";
			ebClass = n;
			ebAsked = 1;                         // (and with that engine but no body installed: never one to look for)
			for (int i = 0; ebClass != null && ebAsked == 1 && i < AllActorClasses.Size(); i++)
				if (AllActorClasses[i] is ebClass && AllActorClasses[i] != ebClass) ebAsked = 2;
			if (ebAsked == 1) return false;
		}
		if (ebMine) { if (ebMine.target == pmo) return true; ebMine = null; ebNext = 0; }
		if (level.maptime < ebNext && ebNext - level.maptime <= 7) return false;       // (a new level's clock starts again)
		ebNext = level.maptime + (level.maptime < 35 ? 1 : 7);     // a body put on is seen within a fifth of a second, and at the start of a level, when the engine's comes, at once
		let c = pmo.player ? CVar.GetCVar(/*keep*/"vr_avatar", pmo.player) : null;
		if (c && c.GetString() ~== "none") return false;
		let it = ThinkerIterator.Create(ebClass);
		Actor a;
		while ((a = Actor(it.Next())) != null) if (a.target == pmo) { ebMine = a; return true; }
		return false;
	}
	// ANOTHER MOD'S BARE HAND beside the engine's body (own.zs OnlyAHand): a small glove on top of the body's own hand. Not drawn there either; what it does as a weapon stays.
	private void NoGlove(PlayerPawn pmo)
	{
		let p = pmo.player;
		for (int i = 0; p && i < 2; i++)
		{
			Weapon w = i ? p.OffhandWeapon : p.ReadyWeapon;
			if (!RSQAV_Own.OnlyAHand(w)) continue;
			let gs = p.FindPSprite(i ? PSP_OFFHANDWEAPON : PSP_WEAPON);
			if (gs != null && gs.Caller == w) { gs.Sprite = Actor.GetSpriteIndex('RQAV'); gs.Frame = 0; }
		}
	}

	// the same, for the holster code (rig.zs BodyDefaults)
	bool Worn(PlayerPawn pmo) { if (!cvReady) FindCVars(); Wear(); return Live(pmo); }

	// ---- THE BODY'S FRAME, ONCE A TIC, FOR THE BODY AND FOR WHAT HANGS ON IT (2026-12-21, the owner: "we want the
	// holsters on body now"). Where the eyes, the neck and the heading are and how big the body is. The holster code
	// asks first (rig.zs WorldTick, right after its heading is turned), the body is then built from the same numbers,
	// so a holster and the hip under it are placed from one neck in one tic.
	transient int frTic;
	transient int frN;      // how many times it was solved: whoever keeps a point of it looks here (body.zs At)
	transient double frPs, frCm, frS, frHy, frHp, frFloorZ;
	transient bool frVr, frRig;
	transient double frStandM;
	transient Vector3 frEye, frBodyRef, frNeck, frOrigin;
	transient double frLookBack;      // how far the body has stepped back from under the eyes this tic, visual units (SolveFrame)

	// Where the body's eyes are when it looks level, in the map: the point every place on the rig is measured from
	// (body.zs At). False when no body is shown for this pawn: the place then hangs from the head as it always did.
	bool, Vector3 PinOrigin(PlayerPawn pmo)
	{
		if (!cvReady) FindCVars();
		if (EngineBody(pmo)) { bool ok; Vector3 o; [ok, o] = EngineOrigin(pmo); return ok, o; }
		if (!Live(pmo)) return false, (0, 0, 0);
		if (frTic != level.maptime + 1) SolveFrame(pmo.player, pmo);
		return true, frOrigin;
	}

	void FrameNow(PlayerPawn pmo)
	{
		if (!cvReady) FindCVars();
		if (Live(pmo)) SolveFrame(pmo.player, pmo);
	}

	private void SolveFrame(PlayerInfo p, PlayerPawn pmo)
	{
		Wear();
		double ps = Level.pixelstretch;
		if (ps <= 0.01) ps = 1.2;
		double vu = F(cvVu, 34.0);
		if (vu <= 1.0) vu = 34.0;
		double cm = vu / 100.0;

		// ---- the eye, in visual space
		bool vr = p.PlayInVR;
		double standM;
		double eyeZ;
		if (vr)
		{
			double hmdM = pmo.HmdPosition.y + F(cvHAdj, 0.0);
			if (hmdM < 0.3)                                   // no sample yet
			{
				if (lastHmd > 0.3) hmdM = lastHmd;
				else hmdM = 1.6;
			}
			lastHmd = hmdM;
			double hmdU = hmdM * vu;
			// the same floor the engine hangs the hands from (hw_openxrdevice.cpp:593-596, :158-171)
			double feet;
			if (B(cvCrouchBtn, true)) feet = (p.viewz - pmo.ViewHeight) * ps;
			else feet = p.viewz * ps - hmdU;
			eyeZ = feet + hmdU;
			if (standEye < 1.5) standEye = 1.5;
			if (hmdM > standEye && hmdM < 2.3) standEye = hmdM;
			standM = standEye;
		}
		else
		{
			// no headset: stand the body under the ordinary view, so it can be looked at with the chase camera
			eyeZ = p.viewz * ps;
			standM = (pmo.ViewHeight * ps) / vu;
		}
		double eyeCm = F(cvEye, 0.0);
		if (eyeCm > 50.0) standM = eyeCm / 100.0;
		double s = standM * vu / RSQAV_B.EyeHeight(body);

		Vector3 eye = (pmo.pos.x, pmo.pos.y, eyeZ);
		Vector3 bodyRef = (pmo.pos.x, pmo.pos.y, p.viewz * ps);       // what the hands hang off (RSQTR_HandSync.Body)
		double floorZ = pmo.pos.z * ps;
		double hy = pmo.angle;
		double hp = clamp(HeadPitch(pmo), -89.0, 89.0);

		// ---- the body's heading: the rig's when it is loaded, else the head's past a dead band
		double ry = RigYaw(pmo);
		if (ry < 900.0)
		{
			bodyYaw = ry;
			hasBodyYaw = true;
		}
		else
		{
			double turn = F(cvTurn, 35.0);
			if (!hasBodyYaw) { bodyYaw = hy; hasBodyYaw = true; }
			double dy = RSQAV_M.Wrap(hy - bodyYaw);
			if (abs(dy) > turn)
			{
				if (dy > 0) bodyYaw = RSQAV_M.Wrap(bodyYaw + dy - turn);
				else bodyYaw = RSQAV_M.Wrap(bodyYaw + dy + turn);
			}
		}
		double by = bodyYaw;
		Vector3 fw = (cos(by), sin(by), 0);
		Vector3 lf = (-fw.y, fw.x, 0);
		Vector3 up = (0, 0, 1);

		// ---- the neck hangs behind and below the eyes; half the head's pitch, because a neck bends along its length
		Vector3 nx = RSQAV_M.AxX(hy, hp * 0.5);
		Vector3 nz = RSQAV_M.AxZ(hy, hp * 0.5, 0);
		Vector3 e = RSQAV_B.Eye(body);
		// THE BODY STEPS BACK AS YOU LOOK DOWN (2026-12-23, the owner: "get the rest of the marine in the game"). These suits' chests
		// are 22 to 24 cm deep in front of the neck and the eyes come 22 cm forward of it looking down, so the eyes were over the
		// open top of the chest and looked into it; the torso was faded to a fifth to hide that, and what was left to see was two
		// thigh tops. rsqav_torso_lookback more centimetres behind the eyes (12) and you look down the FRONT of a solid chest:
		// chest, belt, legs, boots (rig, both bodies). It comes in over the same 10 to 35 degrees the fade did, while the torso
		// is still below the view. Torso, collar, hips and legs step back. The shoulders do not (SolveBody) and the holsters do not
		// (frOrigin below takes the step out again): both stay where his own shoulders and hips are, as they were worn.
		double lookBack = F(cvLookBack, 12.0) * clamp((hp - 10.0) / 25.0, 0.0, 1.0);
		frNeck = eye - (nx * e.x + nz * e.z) * s - fw * ((F(cvBack, 6.0) + lookBack) * cm) - up * (F(cvDown, 0.0) * cm);
		frLookBack = lookBack * cm;
		frPs = ps; frCm = cm; frS = s; frHy = hy; frHp = hp; frFloorZ = floorZ; frVr = vr; frEye = eye; frBodyRef = bodyRef;
		frRig = ry < 900.0; frStandM = standM;
		// the level-eye point, in the map: the neck with the eye's rest offset put back along the body's own heading
		double of = e.x * s + (F(cvBack, 6.0) + lookBack) * cm;
		frOrigin = (frNeck.x + fw.x * of, frNeck.y + fw.y * of, (frNeck.z + e.z * s + F(cvDown, 0.0) * cm) / ps);
		frTic = level.maptime + 1;      // + 1: 0 is 'never', and the map's first tic is 0
		frN++;
	}

	private void SolveBody(PlayerInfo p, PlayerPawn pmo)
	{
		if (frTic != level.maptime + 1) SolveFrame(p, pmo);
		double ps = frPs, cm = frCm, s = frS, hy = frHy, hp = frHp, floorZ = frFloorZ;
		bool vr = frVr;
		Vector3 eye = frEye, bodyRef = frBodyRef, neck = frNeck;
		double by = bodyYaw;
		Vector3 fw = (cos(by), sin(by), 0);
		Vector3 lf = (-fw.y, fw.x, 0);
		Vector3 up = (0, 0, 1);

		// this tic's view, for the cull. Only your own eyes: a chase camera or another camera sees the whole body.
		cullOn = vr && B(cvCull, true) && p.camera == pmo && (p.cheats & CF_CHASECAM) == 0;
		cullEye = eye;
		cullDir = (cos(hp) * cos(hy), cos(hp) * sin(hy), -sin(hp));
		cullCos = cos(clamp(F(cvCullFov, 108.0) * 0.5 + CULL_SLACK, 30.0, 180.0));
		Look(pmo);
		tests = 0;
		// what the body does by itself, and what the hands are at (gestures.zs)
		Gestures(p, pmo, vr && pmo.OverrideAttackPosDir && (pmo.AttackPos - pmo.OffhandPos).Length() > 0.05);
		neck.z -= geDip;
		Vector3 tx = RSQAV_M.AxX(by, geLp), ty = RSQAV_M.AxY(by, geLp, geLr), tz = RSQAV_M.AxZ(by, geLp, geLr);      // the torso, as it leans; the shoulders and the hips go with it, the feet stay

		bool wantTorso = B(cvTorso, true);
		bool wantArms = B(cvArms, true);
		bool wantHands = B(cvHands, true);
		bool wantLegs = B(cvLegs, true) && RSQAV_Own.Legs(p);

		if (wantTorso)
		{
			// The torso can fade as you look down, the rig's own rule and numbers (vest.zs FADE_FROM, FADE_TO): solid to 10 degrees
			// of head pitch, down to rsqav_torso_lookfade by 35. It is 1, solid, since 2026-12-23: the body steps back instead
			// (SolveFrame). The old name rsqav_torso_fade is not read: a saved 0.2 would hide the new default.
			double low = clamp(F(cvFade, 1.0), 0.0, 1.0);
			torsoFade = 1.0 - clamp((hp - 10.0) / 25.0, 0.0, 1.0) * (1.0 - low);
			Place(P_TORSO, neck, by, geLp, geLr, s * (1.0 + geSwell), ps, 1.0 / (1.0 + geSwell));
			let t = parts[P_TORSO];
			if (t != null)
			{
				if (torsoFade > 0.99) t.A_SetRenderStyle(1.0, STYLE_Normal);
				else t.A_SetRenderStyle(torsoFade, STYLE_Translucent);
			}
			Place(P_COLLAR, neck, by, geLp, geLr, s, ps);
			Place(P_HEAD, neck, hy, hp, 0, s, ps);
			PawnInMirrors(pmo, true);
		}
		else
		{
			Drop(P_TORSO); Drop(P_COLLAR); Drop(P_HEAD);
			PawnInMirrors(pmo, false);
		}

		// ---- hands and arms
		// Tracked this tic? Not on the first tic after a load, and with a menu open both hands sit on the
		// body-centred fallback, which is the same point (survey 27_VR_LAYER 4.4).
		bool tracked = vr && pmo.OverrideAttackPosDir && (pmo.AttackPos - pmo.OffhandPos).Length() > 0.05;
		bool rightMain = true;
		if (cvScheme != null && cvScheme.GetInt() >= 10) rightMain = false;
		double led = clamp(F(cvPredict, 1.0), 0.0, 2.0);
		ctlTic = level.maptime + 1;

		bool pieces = B(cvArmLayer, true) && RSQAV_Own.ArmPieces(p);      // the arms ride on the body's own pieces (armlayer.zs)
		if (pieces && p.OffhandWeapon == null)
		{
			if (!armHolder || armHolder.who != pmo)
			{
				if (armHolder) armHolder.Destroy();
				armHolder = RSQAV_ArmHolder(Actor.Spawn("RSQAV_ArmHolder", pmo.pos, NO_REPLACE));
				if (armHolder) armHolder.who = PlayerPawn(pmo);
			}
			if (armHolder) armHolder.askedAt = level.maptime;
		}
		for (int turnN = 0; turnN < 2; turnN++)
		{
			int sd = rightMain ? turnN : 1 - turnN;          // the main hand first: the other one may have come to its gun, and needs where that is NOW
			double sign = sd == 0 ? -1.0 : 1.0;
			int pUArm = sd == 0 ? P_UARM_R : P_UARM_L;
			int pFArm = sd == 0 ? P_FARM_R : P_FARM_L;
			int pHand = sd == 0 ? P_HAND_R : P_HAND_L;
			int role = (sd == 0) == rightMain ? 0 : 1;       // 0 the main hand, 1 the other
			if (!wantArms && !wantHands)
			{
				Drop(pUArm); Drop(pFArm); Drop(pHand);
				RSQAV_ArmNow.Show(p, null, role, false, 0, 0);
				continue;
			}

			Vector3 shc = RSQAV_B.Shoulder(body, sd);
			// THE SHOULDERS DO NOT STEP BACK WITH THE BODY: they stay where yours are. Stepped back, every reach looking down came out
			// 12 cm longer: Doomguy's arm (50 cm) ran out at 38, its elbow came apart 4 cm (rig: 42 mm, worst 104, against 18) and
			// the fit the arm learns from your longest reach (Learn) grew for good. The arms are as they were worn.
			Vector3 sh = neck + fw * frLookBack + (tx * shc.x + ty * shc.y + tz * shc.z) * s;
			Vector3 handPos;
			double ha, hpi, hr;
			int pose = 1;                                    // relax
			int gun = -1;                                    // a line of RSQAVHND: the gun in this hand draws its own
			bool kept = false;                               // that hand is carried by the main controller already, and so is its arm (no blink when a gun is steadied)
			bool steady = false;                             // the gun is steadied with this hand: what belongs to it is not drawn (armlayer.zs)
			int srcMode = 0;                                 // a set that says where this hand is, this tic (RSQAV_WristSource)
			bool setsHand = false;                           // the set has this hand on the gun, somewhere (a wrist source's 4)
			Name keptPic = 'None'; int keptFrame = 0;        // the set's own free hand, kept on a steadied gun (a wrist source's KeptHand)
			Vector3 srcAt;
			Vector3 gunAt, gunX, gunY, gunZ;
			bool holdOn = false; int holdAge = 0;
			bool feel = false;                               // it is against a wall or his own body (gestures.zs)
			Name heldPic = 'None'; int heldFrame = 0;        // the set's picture for a hand that holds something (a wrist source's HeldHand)
			if (!tracked)
			{
				// nothing to follow: hang the arm at the side
				handPos = sh + (fw * 2.0 + lf * (sign * 3.0) - up * 21.0) * s;
				ha = by; hpi = 80.0; hr = 0;
				hasPrevRel[sd] = false;
			}
			else
			{
				bool isMain = (sd == 0) == rightMain;
				Vector3 raw;
				double cy, cp, cr;
				// As a world actor, the controller's frame is angle + 90, minus pitch, and the roll (checked on the
				// rig against the weapon the engine draws there; hw_openxrdevice.cpp:446-466).
				// The position goes through the series' hand sync: the field is only as fresh as the last FRAME,
				// and the pawn has walked on since (handsync.zs).
				for (int k = 0; k < wristSrc.Size() && srcMode == 0; k++)
				{
					if (wristSrc[k] != null) [srcMode, srcAt] = wristSrc[k].Wrist(p, isMain ? 0 : 1);
				}
				setsHand = srcMode == 4;
				if (setsHand) srcMode = 0;
				steady = !isMain && (p.WeaponState & WF_TWOHANDSTABILIZED) != 0 && p.OffhandWeapon != null && B(cvArmLayer, true) && (pieces || RSQAV_Own.ArmLayer(p, p.OffhandWeapon, 1)) && (srcMode == 2 || wantHands);
				if (srcMode == 3) { srcMode = 1; kept = true; }      // a hand of its own that the engine does not drop
				else if (steady && srcMode == 1) srcMode = 0;     // said by a layer that is not drawn now
				gun = srcMode == 0 && !steady ? GunHand(p, isMain ? 0 : 1) : -1;
				Weapon handW = isMain ? p.ReadyWeapon : p.OffhandWeapon;
				// A HAND ASKED TO HOLD SOMETHING IS THIS BODY'S OWN, whatever the weapon set says of it: a set's hand is drawn on the
				// controller and cannot stay on a paddle. (Whoever asks hides the set's hand and the gun meanwhile.)
				holdAge = level.maptime + 1 - holdTic[role];
				holdOn = holdTic[role] > 0 && holdAge >= 0 && holdAge <= HOLD_TICS && !(holdMark[role] != null && holdFar[role]);
				if (holdOn) { srcMode = 0; setsHand = false; steady = false; kept = false; gun = -1; }
				feel = !holdOn && wantHands && (GeFeels(p, pmo, role, sd, s, ps, cm) || GeShows(p, role));
				if (feel) { srcMode = 0; setsHand = false; steady = false; kept = false; gun = -1; }      // drawn by the body, off its controller
				if (holdOn || feel || holdE[role] > 0)
				{
					for (int k = 0; k < wristSrc.Size() && heldPic == 'None'; k++)
					{
						if (wristSrc[k] != null) [heldPic, heldFrame] = wristSrc[k].HeldHand(p);
					}
				}
				else if (wantHands && gun < 0 && srcMode == 0 && !setsHand && !steady && (handW == null || RSQAV_Own.OnlyAHand(handW)))
				{
					// a bare hand looks as it does on the guns: the set's picture of it, where it has one (Doomguy's own has no fingers)
					for (int k = 0; k < wristSrc.Size() && heldPic == 'None'; k++)
					{
						if (wristSrc[k] != null) [heldPic, heldFrame] = wristSrc[k].HeldHand(p);
					}
				}
				else if (gun >= 0 || srcMode > 0 || setsHand || steady) holdE[role] = 0;        // let go, and the set has the hand again: it is on the controller at once
				if (isMain) srcWas0 = srcMode; else srcWas1 = srcMode;
				int asked = -1;
				if (gun >= 0 && gunPose[gun] >= 0)
				{
					asked = gunPose[gun];                    // this body's own hand, in the pose the gun asks for
					gun = -1;
				}
				raw = HandNow(pmo, isMain ? 0 : 1);
				Vector3 across = HandNow(pmo, isMain ? 1 : 0) - raw;
				if ((isMain ? p.ReadyWeapon : p.OffhandWeapon) != null) pose = 2;     // grip
				[cy, cp, cr] = RSQAV_Ctl.Turn(pmo, isMain ? 0 : 1, (across.x, across.y, across.z * ps));
				if (gun < 0 && wantHands && RSQAV_Own.OnlyAHand(handW))
				{
					pose = handW.GetClassName() == /*keep*/'UBQS_ForceHand' ? 1 : 3;      // a fist, as that mod draws it (the Force's is at ease), and that mod's own hand not drawn beside it: a clear picture of ours. (Not TNT1: that
																// mod's MODELDEF has its green boxing glove on TNT1.)
					let gs = p.FindPSprite(isMain ? PSP_WEAPON : PSP_OFFHANDWEAPON);
					if (gs != null && gs.Caller == handW) { gs.Sprite = Actor.GetSpriteIndex('RQAV'); gs.Frame = 0; }
				}
				if (geBare[role] && (feel || handW == null || RSQAV_Own.OnlyAHand(handW))) pose = GePose(p, role, pose);
				if (asked >= 0) pose = asked;
				if (holdOn) pose = holdPose[role];           // a held hand's pose wins over the gun's
				Vector3 hv = (raw.x, raw.y, raw.z * ps);

				// lead the hand by its own last movement, measured against the body so walking is not counted
				Vector3 rel = hv - bodyRef;
				Vector3 prevRel = prevRel0;
				if (sd == 1) prevRel = prevRel1;
				// (not where the arm is drawn with the hand every frame: the pieces are for mirrors alone then, and so is what is held there)
				double lead = armNow[role] != null && armNow[role].on ? 0.0 : led;
				if (hasPrevRel[sd] && lead > 0)
				{
					Vector3 dv = rel - prevRel;
					if (dv.Length() < 40.0)
					{
						hv += dv * lead;
						// the angles too, except near straight up or down, where yaw and roll stop meaning much
						if (abs(cp) < 70.0)
						{
							double dyaw = clamp(RSQAV_M.Wrap(cy - prevYaw[sd]), -30.0, 30.0);
							double dpit = clamp(RSQAV_M.Wrap(cp - prevPitch[sd]), -30.0, 30.0);
							double drol = clamp(RSQAV_M.Wrap(cr - prevRoll[sd]), -30.0, 30.0);
							prevYaw[sd] = cy; prevPitch[sd] = cp; prevRoll[sd] = cr;
							cy += dyaw * lead;
							cp += dpit * lead;
							cr += drol * lead;
						}
						else
						{
							prevYaw[sd] = cy; prevPitch[sd] = cp; prevRoll[sd] = cr;
						}
					}
				}
				else
				{
					prevYaw[sd] = cy; prevPitch[sd] = cp; prevRoll[sd] = cr;
				}
				if (sd == 0) prevRel0 = rel; else prevRel1 = rel;
				hasPrevRel[sd] = true;

				Vector3 cx = RSQAV_M.AxX(cy, cp);
				Vector3 cyv = RSQAV_M.AxY(cy, cp, cr);
				Vector3 cz = RSQAV_M.AxZ(cy, cp, cr);
				gunAt = hv; gunX = cx; gunY = cyv; gunZ = cz;        // the controller itself, for a gun's own wrist (below)
				if (sd == 0) { ctlAt0 = hv; ctlX0 = cx; ctlY0 = cyv; ctlZ0 = cz; ctlE0 = (cy, cp, cr); ctlHas0 = true; }
				else { ctlAt1 = hv; ctlX1 = cx; ctlY1 = cyv; ctlZ1 = cz; ctlE1 = (cy, cp, cr); ctlHas1 = true; }
				// the hand goes to the thing it holds, and comes back, in about 4 tics. The marker is a controller's place and angles (map
				// units; angle, pitch, roll as AttackAngle, AttackPitch, AttackRoll), so it is turned as a controller is (math.zs RSQAV_Ctl).
				let hm = holdOn ? holdMark[role] : null;
				if (hm != null)
				{
					holdAt[role] = (hm.pos.x, hm.pos.y, hm.pos.z * ps);
					holdAng[role] = (hm.angle + 90.0, -hm.pitch, RSQAV_M.ROLL_SIGN * hm.roll);
					// further than the longest arm this body can have reaches (ARM_FIT_MAX, and a shrug): back to the controller. Nearer than that the
					// arm's own solve stretches to it, so a hand on a paddle at arm's length does not let go because the arm has learned a shorter reach
					Vector3 wrc = RSQAV_B.Wrist(body, sd);
					Vector3 ma = holdAng[role];
					Vector3 mw = holdAt[role] + (RSQAV_M.AxX(ma.x, ma.y) * wrc.x + RSQAV_M.AxY(ma.x, ma.y, ma.z) * wrc.y + RSQAV_M.AxZ(ma.x, ma.y, ma.z) * wrc.z) * s;
					double fullH = arm[sd].l1 + arm[sd].l2;
					double reach = fullH * s * 0.985 * max(1.0, ARM_PERSON * RSQAV_B.EyeHeight(body) / fullH) * ARM_FIT_MAX + ARM_SHRUG * s;
					double dm = (mw - sh).Length();
					if (dm > reach * 1.05) { holdFar[role] = true; hm = null; }
				}
				else if (holdOn && holdMark[role] == null) holdFar[role] = false;
				if (holdFar[role] && holdMark[role] != null && holdAge <= HOLD_TICS)
				{
					// (looked at again each tic it is asked for: near enough again, and it may be taken again)
					let fm = holdMark[role];
					Vector3 wrc = RSQAV_B.Wrist(body, sd);
					Vector3 ma = (fm.angle + 90.0, -fm.pitch, RSQAV_M.ROLL_SIGN * fm.roll);
					Vector3 mw = (fm.pos.x, fm.pos.y, fm.pos.z * ps) + (RSQAV_M.AxX(ma.x, ma.y) * wrc.x + RSQAV_M.AxY(ma.x, ma.y, ma.z) * wrc.y + RSQAV_M.AxZ(ma.x, ma.y, ma.z) * wrc.z) * s;
					double fullH = arm[sd].l1 + arm[sd].l2;
					double reach = fullH * s * 0.985 * max(1.0, ARM_PERSON * RSQAV_B.EyeHeight(body) / fullH) * ARM_FIT_MAX + ARM_SHRUG * s;
					if ((mw - sh).Length() < reach * 0.95) holdFar[role] = false;
				}
				holdE[role] = clamp(holdE[role] + (hm != null ? HOLD_EASE : -HOLD_EASE), 0.0, 1.0);
				if (holdE[role] > 0)
				{
					double he = holdE[role];
					he = he * he * (3.0 - 2.0 * he);
					hv += (holdAt[role] - hv) * he;
					cy += RSQAV_M.Wrap(holdAng[role].x - cy) * he;
					cp += RSQAV_M.Wrap(holdAng[role].y - cp) * he;
					cr += RSQAV_M.Wrap(holdAng[role].z - cr) * he;
					cx = RSQAV_M.AxX(cy, cp); cyv = RSQAV_M.AxY(cy, cp, cr); cz = RSQAV_M.AxZ(cy, cp, cr);
				}
				if (feel && geFeel[role])
				{
					Vector3 laid;
					[hv, laid] = GeLay(p, role, sd, hv, (cy, cp, cr), s);
					cy = laid.x; cp = laid.y; cr = laid.z;
					cx = RSQAV_M.AxX(cy, cp); cyv = RSQAV_M.AxY(cy, cp, cr); cz = RSQAV_M.AxZ(cy, cp, cr);
				}
				handPos = hv + cx * (F(cvGF, 0.0) * cm) - cyv * (sign * F(cvGI, 0.0) * cm) + cz * (F(cvGU, 0.0) * cm);       // the hand piece is made in the controller's own frame: these only tune it
				ha = cy - sign * F(cvHY, 0.0);
				hpi = cp + F(cvHP, 0.0);
				hr = cr - sign * F(cvHR, 0.0);
				if (geSign[role]) hpi -= SgKick(role);
			}

			Vector3 ax = RSQAV_M.AxX(ha, hpi);
			Vector3 ay = RSQAV_M.AxY(ha, hpi, hr);
			Vector3 az = RSQAV_M.AxZ(ha, hpi, hr);
			Vector3 wr = RSQAV_B.Wrist(body, sd);
			double handS = s;
			// THE TINY HAND (2027-01-01, the owner: "there is some kind of tiny tiny hand that shows up on things and it makes me crazy"): Doomguy's own piece of a hand is 10 cm high where the other body's is 20, and has no
			// fingers. It was hidden only where a set of guns said what to show in its place: with the gun of any other mod in the hand, a hand that came to a thing, or no set at all, it came out. It is never drawn now: he
			// wears the first body's hand in his own colours everywhere (MODELDEF.rsqavsets, RQZH)
			if (body != 0 && heldPic == 'None') { heldPic = 'RQZH'; heldFrame = armored ? 8 : 0; }
			if (heldPic != 'None')
			{
				// the first body's hand, as big as that body would stand at this height, and the arm to ITS wrist
				wr = RSQAV_C.Wrist(sd);
				handS = s * RSQAV_B.EyeHeight(body) / RSQAV_C.EYEHEIGHT;
			}
			Vector3 wrist = handPos + (ax * wr.x + ay * wr.y + az * wr.z) * handS;
			if (gun >= 0)
			{
				// the set's own hand is on the gun: the forearm goes to the wrist the set gave, in centimetres in the
				// controller's frame, sized as the engine sizes a held model (a right hand's; the left is its mirror)
				double hs = cm * clamp(F(cvWScale, 1.0), 0.1, 4.0);
				wrist = gunAt + (gunX * gunWrist[gun * 3] + gunY * (gunWrist[gun * 3 + 1] * (sd == 0 ? 1.0 : -1.0)) + gunZ * gunWrist[gun * 3 + 2]) * hs;
			}
			else if (srcMode == 1)
			{
				double hs = cm * clamp(F(cvWScale, 1.0), 0.1, 4.0);
				wrist = gunAt + (gunX * srcAt.x + gunY * (srcAt.y * (sd == 0 ? 1.0 : -1.0)) + gunZ * srcAt.z) * hs;
			}
			else if (srcMode == 2 && (sd == 0 ? ctlHas1 : ctlHas0))
			{
				// this hand is drawn on the other hand's controller (it has come to the gun): the arm goes there.
				// When the other hand is the left one its frame is from the tic before: it is worked out second.
				double hs = cm * clamp(F(cvWScale, 1.0), 0.1, 4.0);
				if (sd == 0) wrist = ctlAt1 + (ctlX1 * srcAt.x - ctlY1 * srcAt.y + ctlZ1 * srcAt.z) * hs;
				else wrist = ctlAt0 + (ctlX0 * srcAt.x + ctlY0 * srcAt.y + ctlZ0 * srcAt.z) * hs;
			}

			// a shoulder shrugs toward a reach it cannot quite make
			Vector3 w = wrist - sh;
			double d = w.Length();
			double full = arm[sd].l1 + arm[sd].l2;
			if (armFit <= 0) armFit = clamp(F(cvArmFit, 1.0), 1.0, ARM_FIT_MAX);
			double base = max(1.0, ARM_PERSON * RSQAV_B.EyeHeight(body) / full);
			bool holding = holdOn || feel || holdE[role] > 0;        // (a thing it holds is not a reach of his own: the arm learns nothing from it)
			if (tracked && !holding && geDip < 0.1 && abs(geLp) + abs(geLr) < 2.0) Learn((d - ARM_SHRUG * s) / (full * s * 0.985 * base));
			double lk = base * armFit;
			double over = d - full * s * lk * 0.985;
			if (over > 0 && d > 0.001)
			{
				sh += (w / d) * min(over, ARM_SHRUG * s);
				over -= ARM_SHRUG * s;
				if (over > 0) lk = min(lk + over / (full * s * 0.985), lk * ARM_STRETCH);
			}

			// where the elbow wants to be: down, out and a little back, and it follows the hand's own roll
			double tuck = tracked ? GeTucked(role, sign) : 0;      // a stock in the shoulder: the elbow comes in under it
			Vector3 hint = lf * (sign * (0.55 - 0.5 * tuck)) - up * (1.0 + 0.5 * tuck) - fw * (0.35 - 0.2 * tuck) - az * (0.45 * (1.0 - tuck));
			if (feel && geFeel[role] && geFlat[role] > 0)
			{
				// a hand laid flat: the elbow comes round behind it, so the wrist is not bent square (rig pictures, 12-24)
				Vector3 fg = RSQAV_Touch.Along3(heldPic != 'None' ? 0 : body, sd == 0 ? 1.0 : -1.0);
				hint -= (ax * fg.x + ay * fg.y + az * fg.z) * (1.6 * geFlat[role]);
			}
			// two passes: the forearm's twist needs the forearm, which needs the solve
			arm[sd].Solve(sh, wrist, hint, s * lk, 0);
			if (wantTorso && tracked) hint = GeElbowOut(sd, sh, wrist, hint, neck, tx, ty, tz, s);
			Vector3 kh = RSQAV_B.HandHinge(body, sd);
			double tw = clamp(arm[sd].HandTwist(ax * kh.x + ay * kh.y + az * kh.z), -120.0, 120.0);
			arm[sd].Solve(sh, wrist, hint, s * lk, tw * 0.5);

			// which way the hand goes on from its wrist: to the middle of what the controller holds, where a gun says where the wrist is
			Vector3 along = gunAt - wrist;
			if (!(tracked && (gun >= 0 || srcMode == 1)) || along.Length() < 4.0 * cm || along.Length() > 16.0 * cm) along = -(ax * wr.x + ay * wr.y + az * wr.z);
			cuffNow[sd] += clamp(RSQAV_Cuff.Reach(arm[sd].fore, along) * RSQAV_Own.SLEEVE_REACH - cuffNow[sd], -0.04, 0.04);

			if (wantArms)
			{
				Place(pUArm, sh, arm[sd].upper.angle, arm[sd].upper.pitch, arm[sd].upper.roll, s, ps, lk);
				Place(pFArm, arm[sd].mid, arm[sd].lower.angle, arm[sd].lower.pitch, arm[sd].lower.roll, s, ps, lk * (1.0 + cuffNow[sd]));
			}
			else
			{
				Drop(pUArm); Drop(pFArm);
			}

			// THE ARM AS LAYERS OF THE WEAPON IN THE HAND, where that weapon can (armlayer.zs): what the frames in between need
			// is kept, and the two actors are left to the mirrors
			Weapon hw = role == 0 ? p.ReadyWeapon : p.OffhandWeapon;
			// (a hand that holds something is not on its controller, and a layer is drawn with the controller every frame: its arm is the two pieces)
			bool lay = !holding && wantArms && tracked && hw != null && (gun >= 0 || srcMode > 0 || steady) && B(cvArmLayer, true) && (steady || pieces || !hw.bNoAutoReverse) && (pieces || RSQAV_Own.ArmLayer(p, hw, role));
			bool own = steady || pieces || kept;                     // the pieces carry it, on the main controller
			if (armNow[role] == null) armNow[role] = new("RSQAV_ArmNow");
			let an = armNow[role];
			if (!lay || an.left != (sd == 1)) an.has = false;
			an.on = lay;
			an.left = sd == 1; an.cm = cm; an.ps = ps;
			if (lay)
			{
				int from = srcMode == 2 ? 1 - role : role;
				if (from != an.from || steady != an.braced) an.has = false;
				an.braced = steady;
				an.hand = own ? 0 : role; an.from = from;
				an.left = sd == 1; an.fromLeft = (srcMode == 2) != an.left;
				an.cm = cm; an.hs = cm * clamp(F(cvWScale, 1.0), 0.1, 4.0); an.ps = ps;
				double ref = RSQAV_ArmNow.EYE_CM / RSQAV_B.EyeHeight(body) * an.hs;      // a model unit of the arm, as the layers' models have it
				[an.drawn, an.frame] = an.Length(s * lk / ref, an.frame);
				[an.drawnF, an.frameF] = an.Length(s * lk * (1.0 + cuffNow[sd]) / ref, an.frameF);
				an.drawn *= ref; an.drawnF *= ref;
				an.b1 = arm[sd].l1; an.b2 = arm[sd].l2;
				Vector3 at = srcAt;
				if (gun >= 0) at = (gunWrist[gun * 3], gunWrist[gun * 3 + 1], gunWrist[gun * 3 + 2]);
				an.own = steady && srcMode == 0 && wantHands && !setsHand;
				keptPic = 'None';
				for (int k = 0; k < wristSrc.Size() && an.own && keptPic == 'None'; k++)
				{
					if (wristSrc[k] != null) [keptPic, keptFrame] = wristSrc[k].KeptHand(p);
				}
				an.plain = an.own && keptPic != 'None';
				if (an.plain)
				{
					int kg = GunHand(p, role);                    // the set's own free hand, drawn where it was: the arm to its wrist line
					if (kg >= 0) at = (gunWrist[kg * 3], gunWrist[kg * 3 + 1], gunWrist[kg * 3 + 2]);
					else an.plain = false;
				}
				if (steady && srcMode == 0 && !an.plain)
				{
					// no gun has it: his own hand where the controller is, and the arm to its wrist
					Vector3 d = (wrist - gunAt) / an.hs;
					at = (d dot gunX, (d dot gunY) * (an.fromLeft ? -1.0 : 1.0), d dot gunZ);
					d = (handPos - gunAt) / an.hs;
					an.pAt = (d dot gunX, d dot gunY, d dot gunZ);
					an.pX = (ax dot gunX, ax dot gunY, ax dot gunZ);
					an.pY = (ay dot gunX, ay dot gunY, ay dot gunZ);
					an.pZ = (az dot gunX, az dot gunY, az dot gunZ);
					an.pK = RSQAV_ArmNow.EYE_CM / (heldPic != 'None' ? RSQAV_C.EYEHEIGHT : RSQAV_B.EyeHeight(body));
				}
				an.Keep(sh, hint, at, tw * 0.5, s * lk, cuffNow[sd]);
				if (parts[pUArm] != null) parts[pUArm].bOnlyVisibleInMirrors = true;
				if (parts[pFArm] != null) parts[pFArm].bOnlyVisibleInMirrors = true;
				if (pulse[pFArm] != null) pulse[pFArm].bOnlyVisibleInMirrors = true;
			}
			if (lay && own) RSQAV_ArmNow.ByPieces(p, body, role, parts[pUArm], parts[pFArm], an.own ? parts[pHand] : null, an.frame, an.frameF, RSQAV_Own.HandFrame(pose), an.plain ? keptPic : 'None', keptFrame);
			else RSQAV_ArmNow.Show(p, hw, role, lay, an.frame, an.frameF);
			if (lay && !own) RSQAV_Skins.Arm(an, hw, body, GeLevel(sd), armored, shine, lkArm[role * 2 + 1] ? lkArm[role * 2 + 1] : fitLook, fit);
			for (int k = 0; k < 2; k++)
			{
				let q = parts[k ? pFArm : pUArm];                        // (a steadied gun's arm wears its piece's picture)
				if (q != null) RSQAV_Skins.Piece(q, body, GeLevel(sd), armored, shine, lay && own, lkArm[role * 2 + k] ? lkArm[role * 2 + k] : fitLook, fit);
			}

			// THE HAND ON THE SHIELDSAW, where the pack has the shield baked in (tools/shield_in.py: slot 2 of its models is this body's hand): in the colours of the other one
			if (role == 1 && hw != null && hw.GetClassName() == /*keep*/'SSQ_ShieldSaw')
			{
				if (shHand == 0) shHand = Wads.CheckNumForFullName("models/rsqav/held_shield.md3") >= 0 ? 1 : -1;
				if (shHand > 0)
				{
					String sk = "";
					for (int k = 0; k < wristSrc.Size() && sk == ""; k++) if (wristSrc[k] != null) sk = wristSrc[k].HandSkin(p);
					if (sk == "") sk = RSQAV_Own.Skin(armored);
					String pa, pc; [pa, pc] = RSQAV_Skins.HandNow(sk, lkGold ? LK_GOLD : fitLook, fit);
					if (pc == "") { pa = "models/rsqav/"; pc = sk .. ".png"; }
					if (shOn != hw || !(shIs == pc)) { shOn = hw; shIs = pc; hw.A_ChangeModel('None', 2, "models/rsqav/", 'held_shield.md3', 2, pa, Name(pc)); }
				}
			}

			// the hand it draws, where that has a picture of its own that can shine
			if (hw != null)
			{
				int slot; String path, pic;
				[slot, path, pic] = RSQAV_Own.HandPic(p, hw, role);
				if (slot >= 0)
				{
					String now = wantHands && shine ? pic : "";
					if (handOn[role] != hw || !(handIs[role] == now))
					{
						handOn[role] = hw;
						handIs[role] = now;
						RSQAV_Skins.Hand(hw, slot, path, pic, wantHands && shine);
					}
				}
			}

			if (wantHands || holding)
			{
				// A weapon that draws the hand itself (a wrist line of RSQAVHND): the engine draws no held model in a
				// mirror, so there this piece stands in for it, closed, and only there: its wrist on that hand's wrist, where
				// the forearm ends (2026-12-22, seen in the wall mirror: at the controller it hung beside the arm's end).
				if (gun >= 0 || srcMode > 0) handPos = wrist - (ax * wr.x + ay * wr.y + az * wr.z) * s;
				Place(pHand, handPos, ha, hpi, hr, handS, ps);
				if (parts[pHand] != null)
				{
					parts[pHand].frame = RSQAV_Own.HandFrame((gun >= 0 || srcMode > 0) ? 2 : pose > 7 && body != 0 ? 3 : pose);      // (Doomguy's own hand has no fingers)
					if (heldPic == 'None') RSQAV_Skins.Piece(parts[pHand], body, 0, false, false, false, lkGold ? LK_GOLD : fitLook, fit);
					if (heldPic != 'None')
					{
						parts[pHand].sprite = Actor.GetSpriteIndex(heldPic);
						parts[pHand].frame = heldFrame + clamp(pose, 0, 7);
						if (pose > 7)
						{
							int at = -1;
							for (int k = 0; k < wristSrc.Size() && at < 0; k++) if (wristSrc[k] != null) at = wristSrc[k].SignHand(p);
							if (at < 0 && body != 0) at = armored ? 18 : 16;      // (its two signs, tools/signs.py)
							parts[pHand].frame = at >= 0 ? at + pose - 8 : heldFrame + 3;
						}
						if (fitHand != "") RSQAV_Skins.HandPiece(parts[pHand], fitPath, fitHand, lkGold ? LK_GOLD : fitLook, fit, fitOwn.IndexOf("_dg") >= 0);
						else RSQAV_Skins.Piece(parts[pHand], body, 0, false, false);
					}
					bool drawn = gun >= 0 || srcMode > 0 || (lay && steady);
					if (drawn) parts[pHand].bOnlyVisibleInMirrors = true;
					// (and where the copy of what it holds brings the hand along, that one is the hand in the mirror: mirrorbody.zs)
					let mb = drawn ? RSQTR_MirrorBody(RSQTR_CvKeep.Handler("RSQTR_MirrorBody")) : null;
					// A hand that has come to the other one's gun is the second hand there
					parts[pHand].bInvisible = mb && (srcMode == 2 ? mb.handIn[1 - role] >= 2 : mb.handIn[role] >= 1);
				}
			}
			else Drop(pHand);
		}

		// ---- legs: a walk cycle driven by how far the body has moved, feet under the hips when it stands still
		Vector3 vel = (0, 0, 0);
		if (hasLastPawn)
		{
			vel = (pmo.pos.x - lastPawn.x, pmo.pos.y - lastPawn.y, 0);
			if (vel.Length() > 64.0) vel = (0, 0, 0);       // a teleport is not a stride
		}
		lastPawn = pmo.pos;
		hasLastPawn = true;
		double sp = vel.Length();
		if (sp > 0.3) gaitDir = vel / sp;
		gaitAmp += (min(sp * 2.2, 9.0 * s) - gaitAmp) * 0.35;
		gaitPhase = (gaitPhase + sp / (22.0 * s) * 180.0) % 360.0;

		for (int sd = 0; sd < 2; sd++)
		{
			double sign = sd == 0 ? -1.0 : 1.0;
			int pThigh = sd == 0 ? P_THIGH_R : P_THIGH_L;
			int pShin = sd == 0 ? P_SHIN_R : P_SHIN_L;
			int pFoot = sd == 0 ? P_FOOT_R : P_FOOT_L;
			if (!wantLegs)
			{
				Drop(pThigh); Drop(pShin); Drop(pFoot);
				continue;
			}
			Vector3 hipC = RSQAV_B.Hip(body, sd);
			Vector3 hip = neck + (tx * hipC.x + ty * hipC.y + tz * hipC.z) * s;
			Vector3 fr = RSQAV_B.FootRest(body, sd);
			Vector3 rest = neck + (fw * fr.x + lf * fr.y + up * fr.z) * s;
			double ph = gaitPhase + (sd == 0 ? 0.0 : 180.0);
			double swing = gaitAmp * sin(ph);
			double lift = max(0.0, cos(ph)) * gaitAmp * 0.35;
			// THE SOLES ARE ON THE FLOOR (2026-12-24, the owner: "the feet sink through the floor"). A leg only folds so far (LEG_TH_MIN): with the
			// duck button, or a low head, the hip came nearer the floor than that and the leg pushed its foot up to 12 cm under it. Now the feet
			// go out in front, as they do when you sit down, and the hip stays above them. The other way, looking down standing, the body
			// comes up out of reach and the feet hung 9 cm in the air: the leg is drawn that much longer (LEG_STRETCH, no more).
			Vector3 ankle = (rest.x, rest.y, FootFloor(pmo, sd, rest + gaitDir * swing, floorZ, ps) + RSQAV_B.Ankle(body, sd) * s + lift) + gaitDir * swing;
			double la = leg[sd].l1 * s, lb = leg[sd].l2 * s, lgk = 1.0;
			double near = sqrt(la * la + lb * lb - 2.0 * la * lb * cos(RSQAV_C.LEG_TH_MIN)) * 1.001;
			hip.z = max(hip.z, ankle.z + 3.0 * s);
			Vector3 ho = ankle - hip;
			if (ho.Length() < near)
			{
				double flat = sqrt(max(0.0, near * near - ho.z * ho.z));      // how far from under the hip a foot at that height has to be
				double along = ho.x * fw.x + ho.y * fw.y;
				double side2 = max(0.0, ho.x * ho.x + ho.y * ho.y - along * along);
				ankle += fw * (sqrt(max(0.0, flat * flat - side2)) - along);
			}
			double kick = 0;
			if (kiKind != KI_NONE && sd == 0)
			{
				[ankle, kick] = KickFoot(ankle, hip, (la + lb) * 1.12);
				ho = ankle - hip;
			}
			if (ho.Length() > (la + lb) * 0.999) lgk = min(ho.Length() / ((la + lb) * 0.999), LEG_STRETCH);
			double fyaw = by + sign * 7.0;
			Vector3 ff = (cos(fyaw), sin(fyaw), 0);
			Vector3 hint = ff + fw * 0.25 + lf * (sign * 0.12);     // knees point where the feet point
			if (kick > 0) { fyaw += RSQAV_M.Wrap(kiYaw - fyaw) * kick; hint += (0, 0, 1.4 * kick); }
			leg[sd].Solve(hip, ankle, hint, s * lgk, 0);

			hipAt[sd] = hip;
			Place(pThigh, hip, leg[sd].upper.angle, leg[sd].upper.pitch, leg[sd].upper.roll, s, ps, lgk);
			Place(pShin, leg[sd].mid, leg[sd].lower.angle, leg[sd].lower.pitch, leg[sd].lower.roll, s, ps, lgk);
			Place(pFoot, leg[sd].end, fyaw, -58.0 * kick, 0, s, ps);
		}
		Holsters(p, pmo, neck, by, s, ps, wantTorso, wantLegs);
		WearGear(p, pmo, neck, by, s, ps, wantTorso, wantArms, rightMain);

		if (B(cvDebug, false) && (Level.maptime % 35) == 0)
		{
			// every piece on the map, counted: more than this handler made means a load or a map change left some behind
			int n = 0;
			let it = ThinkerIterator.Create("RSQAV_Part");
			while (it.Next() != null) n++;
			int shown = 0;
			for (int i = 0; i < P_COUNT; i++)
			{
				if (parts[i] != null && !parts[i].bOnlyVisibleInMirrors) shown++;
			}
			int np = 0;
			for (int i = 0; i < P_COUNT; i++)
			{
				if (pulse[i] != null) np++;
			}
			Console.Printf("RSQ_Avatar: tic %.0f us, in view %d of %d pieces, %d sphere tests, head pitch %.0f (pawn %.0f), blue %d, red copies %d, gun's own hand: main %d off %d",
				costN > 0 ? costMs * 1000.0 / costN : 0.0, shown, P_COUNT, tests, hp, pmo.pitch,
				armored, np, gunFound[0] >= 0, gunFound[1] >= 0);
			costMs = 0; costN = 0;
			Console.Printf("RSQ_Avatar: hands main %s source %d, off %s source %d", p.ReadyWeapon != null ? p.ReadyWeapon.GetClassName() : 'none', srcWas0,
				p.OffhandWeapon != null ? p.OffhandWeapon.GetClassName() : 'none', srcWas1);
			Console.Printf("RSQ_Avatar: pieces %d vr %d tracked %d rig %d scale %.3f stand %.2fm yaw %.0f | arm r upper (%.0f %.0f %.0f) fore (%.0f %.0f %.0f) | leg r upper (%.0f %.0f %.0f)",
				n, vr, tracked, frRig, s, frStandM, by,
				arm[0].upper.angle, arm[0].upper.pitch, arm[0].upper.roll, arm[0].lower.angle, arm[0].lower.pitch, arm[0].lower.roll,
				leg[0].upper.angle, leg[0].upper.pitch, leg[0].upper.roll);
		}
	}

	// ------------------------------------------------------------------ the holsters on the body
	// 2026-12-24, the owner: "the holsters are still the old TacRig float around the body? or are they on-model now?" They hang on the pieces now
	// (tools/mounts.py makes them out of each body's own armour): a leg's goes with the leg, the others with the torso, and the gun in one is placed in
	// that piece's frame in the same tic, so nothing slides against anything. The rig (rsqtr/rig.zs) still says what is in each place and takes the
	// hand's grip; a hand reaches a gun at the holster he sees or at the place on his own hip, whichever is nearer (rig.zs WornNear).
	transient Vector3 hipAt[2];
	transient Vector3 wornRel[5];         // where a hand takes hold at each, from the neck, visual units
	transient int wornTic[5];             // level.maptime + 1 of the tic it was last there
	transient bool gunPrev[6];            // the angles the gun in each was last given, so that the turn between tics is the short one (math.zs AxesToEuler)
	transient double gunA[6], gunP[6], gunR[6];

	// is the body wearing its holsters for this pawn (the rig asks; the torso and the legs both have to be there)
	bool HolstersOn(PlayerPawn pmo)
	{
		if (!cvReady) FindCVars();
		if (EngineBody(pmo)) return EngineHolstersOn(pmo);
		if (!B(cvHolsters, true) || !B(cvTorso, true) || !B(cvLegs, true) || !Live(pmo) || !RSQAV_Own.Legs(pmo.player)) return false;
		let rig = RSQTR_Rig.Get();
		return rig && !rig.Seated();
	}
	// where a hand takes hold of holster m now, in the map; false when it is not worn
	bool, Vector3 WornGrip(PlayerPawn pmo, int m)
	{
		if (m >= 0 && EngineBody(pmo)) { bool ok; Vector3 g; if (EngineHolstersOn(pmo)) [ok, g] = EngineGrip(pmo, m); return ok, g; }
		if (m < 0 || level.maptime + 1 - wornTic[m] > 2 || !HolstersOn(pmo)) return false, (0, 0, 0);
		if (frTic != level.maptime + 1) SolveFrame(pmo.player, pmo);
		Vector3 v = frNeck + wornRel[m];
		return true, (v.x, v.y, v.z / frPs);
	}
	// how far the body has stepped back from under the eyes (SolveFrame), map units along the floor: what hangs on the belt goes with it
	Vector3 LookShift(PlayerPawn pmo)
	{
		if (EngineBody(pmo)) return EngineLookShift(pmo);
		if (!Live(pmo)) return (0, 0, 0);
		if (frTic != level.maptime + 1) SolveFrame(pmo.player, pmo);
		return (-cos(bodyYaw) * frLookBack, -sin(bodyYaw) * frLookBack, 0);
	}

	// WHAT HANGS ON THE BELT (2027-01-01, the owner: "I'd like the holsters to be more on-body for some items liek the sabers and flaregun"): thing i of RSQAV_Belt on side sd (1 the left, -1 the right), in the map, on the armour
	// as it stands now. It goes with the torso as the holsters do: its turn of this tic, its lean of the last one (the rig asks before the body is placed). False: no holsters on the body, and the thing hangs where it always did
	transient Vector3 beltO; transient double beltP, beltR, beltS; transient int beltTic; transient CVar cvBelt;
	bool, Vector3 BeltAt(PlayerPawn pmo, int i, double sd)
	{
		if (level.maptime + 1 - beltTic > 2 || EngineBody(pmo) || !HolstersOn(pmo) || beltS <= 0) return false, (0, 0, 0);
		if (!cvBelt) cvBelt = CVar.FindCVar('rsqav_belt');
		if (!B(cvBelt, true)) return false, (0, 0, 0);
		if (frTic != level.maptime + 1) SolveFrame(pmo.player, pmo);
		Vector3 q = RSQAV_Belt.At(body, i);
		Vector3 v = frNeck + beltO + (RSQAV_M.AxX(bodyYaw, beltP) * q.x + RSQAV_M.AxY(bodyYaw, beltP, beltR) * (q.y * sd) + RSQAV_M.AxZ(bodyYaw, beltP, beltR) * q.z) * beltS;
		return true, (v.x, v.y, v.z / frPs);
	}

	const LEG_STRETCH = 1.2;
	const STEP_UP = 24.0;                    // a stair, map units: higher or deeper than that is a wall or a drop, and no place for a foot
	transient double footFl[2]; transient int footTic[2];

	// the floor under one foot, in visual space: on stairs each foot has its own step. In the air both go with the body
	private double FootFloor(PlayerPawn pmo, int sd, Vector3 at, double floorZ, double ps)
	{
		double z = pmo.pos.z;
		if (pmo.pos.z <= pmo.floorz + 1.0)
		{
			let sec = Level.PointInSector(at.xy);
			double fz = sec ? sec.NextLowestFloorAt(at.x, at.y, pmo.pos.z, 0, STEP_UP) : z;
			if (abs(fz - pmo.pos.z) <= STEP_UP) z = fz;
		}
		double off = z * ps - floorZ;            // against the body's own floor, so a lift or a jump is not eased
		if (footTic[sd] != level.maptime) footFl[sd] = off;
		else footFl[sd] += clamp(off - footFl[sd], -5.0, 8.0);
		footTic[sd] = level.maptime + 1;
		return floorZ + footFl[sd];
	}

	private void Holsters(PlayerInfo p, PlayerPawn pmo, Vector3 neck, double by, double s, double ps, bool wantTorso, bool wantLegs)
	{
		let rig = RSQTR_Rig.Get();
		bool on = wantTorso && wantLegs && rig && HolstersOn(pmo) && rig.WornReady(p);
		if (on) { beltO = neck - frNeck; beltP = geLp; beltR = geLr; beltS = s; beltTic = level.maptime + 1; }
		for (int m = 0; m < 5; m++)
		{
			int pi = P_HOL_R + m;
			int r = on ? rig.WornRegion(pmo, m) : -1;
			if (r < 0) { Drop(pi); gunPrev[m] = false; continue; }
			// an empty holster on the chest is not there until a hand comes to it: from his own eyes it stood in front of the belt and the hips
			if (m >= 2 && m < 4 && !rig.WornIcon(r) && !rig.HandIsAt(r))
			{
				Drop(pi); gunPrev[m] = false;
				Vector3 ge = RSQAV_Mounts.Grip(body, m);
				wornRel[m] = (RSQAV_M.AxX(by, geLp) * ge.x + RSQAV_M.AxY(by, geLp, geLr) * ge.y + RSQAV_M.AxZ(by, geLp, geLr) * ge.z) * s + neck - frNeck;
				wornTic[m] = level.maptime + 1;
				continue;
			}
			Vector3 o = m < 2 ? hipAt[m] : neck;
			double a = by, pt = geLp, rl = geLr;
			if (m < 2) { a = leg[m].upper.angle; pt = leg[m].upper.pitch; rl = leg[m].upper.roll; }
			Vector3 ax = RSQAV_M.AxX(a, pt), ay = RSQAV_M.AxY(a, pt, rl), az = RSQAV_M.AxZ(a, pt, rl);
			Place(pi, o, a, pt, rl, s, ps);
			if (parts[pi] == null) continue;
			Vector3 g = RSQAV_Mounts.Grip(body, m);
			wornRel[m] = o + (ax * g.x + ay * g.y + az * g.z) * s - frNeck;
			wornTic[m] = level.maptime + 1;
			bool big = false;
			if (m < 4) big = rig.WornBig(r);
			bool plate = big || (m >= 2 && m < 4 && !rig.WornIcon(r));
			parts[pi].frame = (plate ? 1 : 0) + (rig.HandIsAt(r) || (m == 4 && rig.HandIsAt(9 - r)) ? 2 : 0);

			// the guns: one in each, two on the back
			double pile = 0;
			for (int k = 0; k < (m == 4 ? 2 : 1); k++)
			{
				int rr = m == 4 ? 4 + k : r;
				let ic = rig.WornIcon(rr);
				if (!ic) continue;
				double metres, half;
				[metres, half] = rig.WornSize(rr, m == 4 ? 2 : m >= 2 ? 1 : 0);
				double cm = F(cvVu, 34.0) / 100.0;
				Vector3 at, f, u;
				if (m == 4)
				{
					// across the back: the butt over its own shoulder, the muzzle at the other hip, the second gun over the first
					double sg = rig.WornSide(pmo, rr);
					f = (0, -sg * 0.4226, -0.9063); u = (0, -sg * 0.9063, 0.4226);
					Vector3 lk = RSQAV_Mounts.Lock(body, m), od = RSQAV_Mounts.Away(body, m), sh = RSQAV_B.Shoulder(body, 0);
					at = lk * s + od * (pile + half * 100.0 * cm);
					at.y = sg * 2.0 * cm;
					at.z = sh.z * s + (10.0 - metres * 45.3) * cm;
					pile += half * 200.0 * cm;
				}
				else
				{
					f = RSQAV_Mounts.F(body, m); u = RSQAV_Mounts.U(body, m);
					at = big ? RSQAV_Mounts.Lock(body, m) * s + RSQAV_Mounts.Away(body, m) * (half * 100.0 * cm) : RSQAV_Mounts.Mid(body, m) * s;
				}
				Vector3 wf = ax * f.x + ay * f.y + az * f.z, wu = ax * u.x + ay * u.y + az * u.z, wl = wu cross wf;
				Vector3 w = o + ax * at.x + ay * at.y + az * at.z;
				double ga, gp, gr; int gi = m + k;
				[ga, gp, gr] = RSQAV_M.AxesToEuler(wf, wl, gunPrev[gi], gunA[gi], gunP[gi], gunR[gi]);
				gunA[gi] = ga; gunP[gi] = gp; gunR[gi] = gr; gunPrev[gi] = true;
				rig.WornPut(rr, (w.x, w.y, w.z / ps), metres, ga, gp, gr);
			}
		}
	}

	// THE BENCH (rsqav_bench, test only). One piece alone, hung in front of the pawn at the angles the
	// rsqav_bench_* settings give, at scale 1. It is how the angle conventions in math.zs were checked against the
	// engine on the series' test rig, piece by piece, instead of trusted.
	private void Bench(PlayerPawn pmo, int i)
	{
		for (int k = 0; k < P_COUNT; k++)
		{
			if (k != i) Drop(k);
		}
		double ps = Level.pixelstretch;
		if (ps <= 0.01) ps = 1.2;
		double d = F(cvBD, 50.0);
		Vector3 at = (pmo.pos.x + cos(pmo.angle) * d, pmo.pos.y + sin(pmo.angle) * d, (pmo.pos.z + 40.0) * ps);
		cullOn = false;
		Look(pmo);
		pulseAlpha = 0;
		Place(i, at, pmo.angle + F(cvBA, 0.0), F(cvBP, 0.0), F(cvBR, 0.0), 1.0, ps);
		let a = parts[i];
		if (a != null && (i == P_HAND_R || i == P_HAND_L)) a.frame = RSQAV_Own.HandFrame(clamp(cvBF ? cvBF.GetInt() : 0, 0, 25));
	}
}

// A BODY IS WORN, for other mods: RSQ Tactical Rig takes its own torso and helmet off while one is (vest.zs, 2026-12-22). Found by the
// "RSQ_BodyWorn" in its name, which every pack's copy keeps: GetInt("worn", "", 0, 0, pawn) is 1 while this body stands on that pawn.
// A HAND THAT STAYS ON WHAT IT HOLDS, for other mods (the break room's machines, 2026-12-23). Found by the "RSQ_HandHold" in its name, which
// every pack's copy keeps. Ask every tic the hand holds the thing; two tics without the call and the hand goes back to the controller.
//     GetInt("hold", <pose>, <role>, 0, <marker>)
//     pose     a name consts.zs HandPose knows: open, relax, grip, fist, point
//     role     0 the gun hand (AttackPos), 1 the other (OffhandPos)
//     marker   an actor, or null. Null: only the pose, the hand stays on the controller. An actor: the hand is drawn AT it. It stands where
//              the controller would be with the hand exactly on the thing: pos in map units, angle, pitch, roll as AttackAngle, AttackPitch,
//              AttackRoll. Whoever asks makes it and moves it.
//     returns  1 while a body is worn and the hand is taken; 0 with no body, in a netgame, for a pose it does not know, and while the marker
//              is further off than the arm reaches (the hand is back on the controller then; it is taken again when the marker is near).
// The hand is this body's own while it holds: whoever asks hides the weapon set's hand and the gun in that hand. Nothing of it is saved.
class RSQAV_RSQ_HandHold : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = RSQAV_Handler(EventHandler.Find("RSQAV_Handler"));
		return request == "hold" && h ? h.Hold(stringArg, intArg, Actor(objectArg)) : 0;
	}
}

class RSQAV_RSQ_BodyWorn : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = RSQAV_Handler(EventHandler.Find("RSQAV_Handler"));
		return request == "worn" && h && h.Worn(PlayerPawn(objectArg)) ? 1 : 0;
	}
}
