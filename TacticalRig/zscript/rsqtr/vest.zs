// THE TORSO (optional, ON by default since 2026-11-16: rsqtr_vest).
//
// A torso worn on the rig's body frame, so the holsters sit on something you can
// see and each stored gun hangs on it. Quake's Grunt (id Software), cut into a torso by
// Vittorio Romeo's original Quake VR mod -- vrtorso.mdl, the same file the owner's RS_VRBody
// and REMA avatar work use: Doom meets Quake. Converted to MD3 by tools/mdl2md3.py (stock
// QuestZDoom reads MD3, not Quake .mdl), with RS_VRBody's recoloured skins and its rule:
//   no armour      the torso's own skin
//   green armour   green
//   blue armour    blue (a blue suit worn, or 150 armour or more)
//   low health     red breathing over it (a second copy, its alpha pulsing)
//
// It follows the rig's body (yaw, height calibration, scale) and is drawn for the
// player wearing it only: a local look, like the rings.
//
// Measured: the mesh spans x -6.3..6.0 (front-back), y -12.9..12.8 (shoulder to
// shoulder, 0.75 m), z -3.8..18.1 (waist to collar), in map units at scale 1.

// TWO TORSOS (rsqtr_vest_style): the Doom marine's (the default, the owner's pick:
// RS_VRBody's marine_torso.iqm, a Doom Eternal Classic Slayer rip, recoloured green /
// blue / red there -- green without armour too) or Quake's Grunt (below).
class RSQTR_Torso : EventHandler
{
	const COLLAR = 18.1;          // model units: the top of the Quake mesh
	const HELMET_DROP = 3.45;     // map units the helmet sits below the eyes: resting on the collar is 6.0 (at 0 it floated 0.62 of its height over it, at 7.8 it sank 0.28 into the shoulders, both measured in the mirror); the owner, 10-27, wants it 3-4 inches above that so it stays near the eyeline: 3.5 in = 0.09 m = 2.55 units up
	const SHOULDERS = 51.689;     // model units: the marine's shoulder line (RS_VRBody's PivotOffset)
	const FADE_FROM = 10.0;       // degrees of head pitch down: solid above this (Torso Fades)
	const FADE_TO = 35.0;         // degrees: at Torso Fades To (rsqtr_vest_fade_min) from here down
	transient Actor body, breath;      // read by the mirror (mirror.zs)
	transient Actor helmet;            // read by the mirror too
	transient Actor mouthCig;          // read by the mirror too: the mouth cigarette on the helmet (PlaceMouthCig, below)

	// THE HELMET'S POSE, KEPT SANE (2026-12-14, owner's note 22: "after alt-tabbing out and back, the helmet on the mirror
	// points in unnatural directions"). The helmet turns with the pawn (angle, pitch, roll), and the pawn's pitch is the
	// headset's only as a sum of per-frame steps (gl_openvr.cpp / hw_openxrdevice.cpp updateHmdPose: G_AddViewPitch of
	// each frame's change): while the window is out of focus (or paused) no frames reach the game, and on return the whole
	// change lands in one tic and is clamped, so the pawn's pitch can jump or stay off. The view does not show it (it is
	// drawn from the headset's own pitch), the helmet did. Now:
	//   - STALE: no new pose this tic (the controllers' yaws and the headset's place exactly as last tic: a live headset
	//     and hands are never that still) for STALE_TICS in a row: the helmet holds the last good pose instead of
	//     following what piles up meanwhile.
	//   - SETTLING BACK: on the first new pose after that, and on any one-tic jump of pitch or roll bigger than JUMP_DEG (no
	//     neck moves that fast: 35 degrees in 1/35 s), it eases to the live pose (EASE of the gap a tic, at least
	//     EASE_MIN degrees) instead of flinging round; the yaw follows the pawn at once (snaps and the view's own yaw).
	//   - NATURAL RANGE: pitch PITCH_UP..PITCH_DOWN, roll within ROLL_MAX (the engine gives ZScript no headset roll, so a
	//     roll on the pawn is never the head's: a tilt effect or a garbled pose).
	const STALE_TICS = 24;      // tics (under load a frame has come only every 9 tics: body.zs TurnKeeper)
	const JUMP_DEG = 35.0;
	const EASE = 0.35;
	const EASE_MIN = 6.0;
	const PITCH_UP = -70.0;
	const PITCH_DOWN = 80.0;
	const ROLL_MAX = 20.0;
	transient bool poseHave, poseSettle;
	transient double poseYaw, posePitch, poseRoll;
	transient double lastA0, lastA1;
	transient Vector3 lastHmd;
	transient int staleFor;

	// this tic's helmet pose (angle, pitch, roll) from the pawn, with the rules above
	double, double, double HelmetPose(PlayerPawn pmo)
	{
		// out of VR the hand fields are not written per frame: never stale there
		bool fresh = !pmo.OverrideAttackPosDir || pmo.AttackAngle != lastA0 || pmo.OffhandAngle != lastA1 || !(pmo.HmdPosition == lastHmd);
		lastA0 = pmo.AttackAngle; lastA1 = pmo.OffhandAngle; lastHmd = pmo.HmdPosition;
		staleFor = fresh ? 0 : staleFor + 1;
		double tp = clamp(pmo.pitch, PITCH_UP, PITCH_DOWN);
		double tr = clamp(Actor.Normalize180(pmo.roll), -ROLL_MAX, ROLL_MAX);
		if (!poseHave) { poseHave = true; poseYaw = pmo.angle; posePitch = tp; poseRoll = tr; return poseYaw, posePitch, poseRoll; }
		if (staleFor >= STALE_TICS) { poseSettle = true; return poseYaw, posePitch, poseRoll; }    // held: the last good pose
		poseYaw = pmo.angle;
		if (abs(tp - posePitch) > JUMP_DEG || abs(Actor.DeltaAngle(poseRoll, tr)) > JUMP_DEG) poseSettle = true;
		if (poseSettle)
		{
			double dp = tp - posePitch, dr = Actor.DeltaAngle(poseRoll, tr);
			double sp = max(abs(dp) * EASE, EASE_MIN), sr = max(abs(dr) * EASE, EASE_MIN);
			posePitch += clamp(dp, -sp, sp);
			poseRoll += clamp(dr, -sr, sr);
			if (abs(tp - posePitch) < 0.5 && abs(Actor.DeltaAngle(poseRoll, tr)) < 0.5) poseSettle = false;
		}
		else { posePitch = tp; poseRoll = tr; }
		return poseYaw, posePitch, poseRoll;
	}

	// THE MOUTH CIGARETTE IN THE MIRROR (2026-12-14, owner's note 23: "on the mirror the cigarette sits on the visor, not the
	// mouthpiece; in the headset it looks fine"). The cigarette in your mouth is placed from your REAL eyes (cig.zs Mouth:
	// 0.12 m forward, 0.07 m = 2.0 map units down), which is right for your own view. The helmet is not on your real eyes: it
	// sits HELMET_DROP (3.45) units lower, scaled, so it rests on the torso, and its mouthpiece is a further 2.5 units under its
	// eye line (rthelm.obj, origin = the eye: the visor spans y -1.7..+1.0, the face plate is most forward, x 3.0, at
	// y -2.5). So in any mirror the real cigarette stood 0.8-1.5 units (Torso Size 0.8-1.0) ABOVE the helmet's eye line:
	// on the visor, about 4 units over the mouthpiece. Now, while
	// the helmet is drawn, the real cigarette is kept out of mirrors (+INVISIBLEINMIRRORS; your own view is unchanged) and a
	// mirror-only copy (RSQTR_MirrorCig, +ONLYVISIBLEINMIRRORS) is held at the helmet's mouthpiece in the helmet's own frame:
	// its filter on the face plate's front (MOUTH_F), MOUTH_D under the helmet's eye line, tilted up as the real one
	// (RSQTR_Cig.MOUTH_TILT). The rig's own mirror (mirror.zs) copies that, as it copies the helmet.
	const MOUTH_F = 2.95;       // model units: the face plate's front, forward of the helmet's eye origin
	const MOUTH_D = 2.5;        // model units: the mouthpiece under the helmet's eye line

	// the helmet's mouthpiece (the face plate's front), plus f forward and d down in map units, in the helmet's frame
	Vector3 HelmetMouth(double f = 0, double d = 0)
	{
		if (!helmet) return (0, 0, 0);
		double hs = helmet.Scale.X;
		f += MOUTH_F * hs;
		d += MOUTH_D * hs;
		double t = helmet.pitch;
		double horiz = f * cos(t) - d * sin(t);
		double vert = -f * sin(t) - d * cos(t);
		return helmet.pos + (cos(helmet.angle) * horiz, sin(helmet.angle) * horiz, vert);
	}
	// where the mouth is in a mirror: on the helmet while it is drawn, else your real mouth (Show On My Body's MOUTH)
	Vector3 MirrorMouth(PlayerPawn pmo)
	{
		if (!helmet || helmet.bINVISIBLE) return RSQTR_Cig.Mouth(pmo);
		return HelmetMouth();
	}

	private void PlaceMouthCig(PlayerPawn pmo, bool helmetOn)
	{
		let cg = RSQTR_Cig.Get();
		let rc = cg ? RSQTR_CigProp(cg.mouthProp[consoleplayer]) : null;
		bool show = helmetOn && helmet && rc && !rc.bDestroyed && rc.atMouth && rc.holder == pmo && !rc.bINVISIBLE;
		if (rc && !rc.bDestroyed) rc.bINVISIBLEINMIRRORS = show;
		if (!show) { if (mouthCig) mouthCig.bINVISIBLE = true; return; }
		if (!mouthCig) mouthCig = Actor.Spawn("RSQTR_MirrorCig", helmet.pos);
		if (!mouthCig) return;
		double u = RSQTR_Body.Upm();
		double tilt = RSQTR_Cig.MOUTH_TILT;
		// the cigarette's centre: its filter end on the face plate, FILTER_LEN on along it (map units)
		mouthCig.SetOrigin(HelmetMouth(RSQTR_Cig.FILTER_LEN * u * cos(tilt), -RSQTR_Cig.FILTER_LEN * u * sin(tilt)), true);
		mouthCig.angle = helmet.angle;
		mouthCig.pitch = helmet.pitch - tilt;
		mouthCig.roll = 0;
		mouthCig.frame = rc.frame;          // lit or not
		mouthCig.Scale = rc.Scale;
		mouthCig.bINVISIBLE = false;
	}

	override void WorldTick()
	{
		let p = players[consoleplayer];
		let rig = RSQTR_Rig.Get();
		bool want = p && p.mo && p.mo.health > 0 && rig && RSQTR_Rig.Flag("rsqtr_vest", p, false) && RSQTR_Rig.Flag("rsqtr_on", p, true) && !RSQTR_BodyService.Other(p.mo);
		if (!want) { Hide(); return; }
		let pmo = p.mo;
		double k = RSQTR_Rig.BodyScale(p);
		double drop = RSQTR_Rig.Num("rsqtr_vest_u", p, -0.05);         // metres from the eyes to the collar (CVARINFO's default, 2026-12-14)
		double back = RSQTR_Rig.Num("rsqtr_vest_f", p, -0.04);         // metres forward of the eyes
		double sz = RSQTR_Rig.Num("rsqtr_vest_size", p, 1.0) * k;
		Vector3 neck = rig.BodyPoint(pmo, back, 0, drop);
		bool marine = RSQTR_Rig.Opt("rsqtr_vest_style", p, 0) == 0;
		Vector3 at = neck - (0, 0, (marine ? SHOULDERS : COLLAR) * sz);
		double yaw = rig.BodyYaw(pmo);
		String cls = marine ? "RSQTR_MarinePart" : "RSQTR_TorsoPart";

		if (body && body.GetClassName() != cls) { body.Destroy(); body = null; if (breath) { breath.Destroy(); breath = null; } }
		if (!body) body = Actor.Spawn(cls, at);
		if (!body) return;
		int skin = 0;                                   // 0 own, 1 green, 2 blue
		let armor = BasicArmor(pmo.FindInventory("BasicArmor"));
		if (armor && armor.Amount > 0)
		{
			String t = armor.ArmorType;
			t = t.MakeLower();
			skin = (armor.Amount >= 150 || t.IndexOf("blue") >= 0 || armor.SavePercent >= 0.5) ? 2 : 1;
		}
		// The marine has no bare look: green unless blue (RS_VRBody's rule); its frames are
		// green, blue, red. The Quake torso's: own, green, blue, red.
		// IT FADES AS YOU LOOK DOWN (the owner, 10-27: "can the torsos fade out when I look down,
		// I can't see my holsters or stored weapons"). The first version (25 -> 50) went unseen in the
		// headset (10-27): a glance at the hip is a shallow head pitch; then 12 -> 32 degrees, to 0.53
		// ("half the change").
		// MUCH FURTHER, FROM THE HEAD'S OWN PITCH (2026-12-14, owner's note 33: "the torso doesn't go
		// transparent when he looks down"): it read the pawn's pitch, which a focus loss or a scope can
		// leave off the headset's for good (RSQTR_Body.TrackPitch), and 0.53 reads as solid in the
		// headset. Now the head's pitch kept honest (RSQTR_Body.HeadPitchOf), solid to FADE_FROM degrees
		// down, then thinning to Torso Fades To (rsqtr_vest_fade_min, 0.2) by FADE_TO. The helmet is not
		// touched (mirror-only, its own alpha).
		double fade = 1.0;
		if (RSQTR_Rig.CVarOn("rsqtr_vest_fade"))
		{
			double fmin = clamp(RSQTR_Rig.Num("rsqtr_vest_fade_min", p, 0.2), 0.0, 1.0);
			double t = clamp((RSQTR_Body.HeadPitchOf(pmo) - FADE_FROM) / (FADE_TO - FADE_FROM), 0.0, 1.0);
			fade = 1.0 - t * (1.0 - fmin);
		}
		Place(body, at, yaw, sz, marine ? (skin == 2 ? 1 : 0) : skin, fade);
		body.A_SetRenderStyle(fade, fade > 0.99 ? STYLE_Normal : STYLE_Translucent);

		int low = int(RSQTR_Rig.Num("rsqtr_vest_low", p, 35));
		// THE HELMET, on your head and turning with the headset (rsqtr_helmet, the owner, 10-27:
		// "can we get that on our torso so we have a helmet, and hide the surface from our view so
		// it still shows up in mirrors"). Its colour follows the torso's armour.
		if (RSQTR_Rig.CVarOn("rsqtr_helmet") && marine)
		{
			if (!helmet) helmet = Actor.Spawn("RSQTR_HelmetPart", RSQTR_Body.Head(pmo));
			if (helmet)
			{
				// IT RESTS ON THE TORSO (the owner, 10-27: "the helmet seems pretty high, does it
				// rest on the torso like a real head?"). At the eyes it floated a neck's height over
				// the collar (measured in the mirror: a gap of 0.62 of the helmet's own height), so it
				// sits DROP lower, scaled with the body; rsqtr_helmet_u fine-tunes it in metres.
				double hs0 = RSQTR_Rig.Num("rsqtr_vest_size", p, 1.0) * k;
				double lift = RSQTR_Rig.Num("rsqtr_helmet_u", p, 0.0) * RSQTR_Body.Upm() / RSQTR_Body.Ps();
				helmet.SetOrigin(RSQTR_Body.LiveHead(pmo) + (0, 0, lift - HELMET_DROP * hs0), true);
				double ha, hp, hr;
				[ha, hp, hr] = HelmetPose(pmo);     // the pawn's pose, kept sane (above)
				helmet.angle = ha;
				helmet.pitch = hp;
				helmet.roll = hr;
				double hs = RSQTR_Rig.Num("rsqtr_vest_size", p, 1.0) * k;
				helmet.Scale = (hs, hs);
				helmet.frame = skin == 2 ? 1 : 0;
				helmet.bINVISIBLE = false;
			}
		}
		else if (helmet) helmet.bINVISIBLE = true;
		PlaceMouthCig(pmo, helmet && !helmet.bINVISIBLE);

		// Red breathing over it at low health.
		if (pmo.health < low)
		{
			if (!breath) breath = Actor.Spawn(cls, at);
			if (breath)
			{
				double a = (0.25 + 0.35 * (0.5 + 0.5 * sin(level.maptime * 9.0))) * fade;
				Place(breath, at, yaw, sz * 1.003, marine ? 2 : 3, a);
				breath.A_SetRenderStyle(a, STYLE_Translucent);
			}
		}
		else if (breath) breath.bINVISIBLE = true;
	}

	private static void Place(Actor a, Vector3 at, double yaw, double sz, int fr, double alpha)
	{
		a.SetOrigin(at, true);
		a.angle = yaw;
		a.Scale = (sz, sz);
		a.frame = fr;
		a.Alpha = alpha;
		a.bINVISIBLE = false;
	}

	private void Hide()
	{
		if (body) body.bINVISIBLE = true;
		if (breath) breath.bINVISIBLE = true;
		if (helmet) helmet.bINVISIBLE = true;
		poseHave = false; poseSettle = false; staleFor = 0;    // shown again: the live pose at once
		let p = players[consoleplayer];
		if (p && p.mo) PlaceMouthCig(p.mo, false);      // the real cigarette back in mirrors
		else if (mouthCig) mouthCig.bINVISIBLE = true;
	}
}

class RSQTR_MarinePart : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		Radius 1; Height 1;
	}
	States { Spawn: RSVM A -1; Stop; }
}

class RSQTR_TorsoPart : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		Radius 1; Height 1;
	}
	States { Spawn: RSVT A -1; Stop; }
}

// the mouth cigarette as mirrors show it, on the helmet's mouthpiece (RSQTR_Torso.PlaceMouthCig); MODELDEF as RSQTR_CigProp
class RSQTR_MirrorCig : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		+ONLYVISIBLEINMIRRORS
		Radius 1; Height 1;
	}
	States { Spawn: RSCG A -1; Stop; }
}

class RSQTR_HelmetPart : Actor
{
	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP
		+ONLYVISIBLEINMIRRORS
		Radius 1; Height 1;
	}
	States { Spawn: RSVH A -1; Stop; }
}
