// RSQ Saber -- THE FORCE: push, pull, grip, lightning, and the Force hand.
// (work order item 16, 2026-12-23, codereads/QuestSaber.md section 8: zscript.txt was one file of 7,900 lines. It is
// split into five parts by job, MOVED and not rewritten; zscript.txt keeps the shared small things and the handlers.)


// ==========================================================================================================
// THE FORCE: one item every saber-carrier holds. It owns the push (both hands share its cooldown), and reads
// the OFF HAND's gestures -- the off-hand saber's alt held, or with no off-hand saber the bare Force hand's
// trigger -- and the Force jump.
//   THRUST the hand out, held:  PUSH (along your thrust).
//   YANK it back to you, held:  PULL -- enemies stagger in, pickups fly to your hand, a thrown saber comes home.
//   HOLD it still on an enemy:  GRIP -- it rises, choking, and hangs where your hand points; move your hand and
//                               it moves; let go mid-swing and it is FLUNG (and hurts when it hits).
//   HOLD JUMP:                  a FORCE JUMP -- higher, and a floating fall while jump stays held.
// ==========================================================================================================
// FORCE LIGHTNING'S BOLT (the owner, 11-03: "distancegrab has some nice blue lasers... chain between enemies, spice it
// up"): Distance Grab's beam mesh (three crossed planes round the bore, a soft bell: its models/rsqdg/rsqbeam.md3) in
// the bolt's blue-white, one per hop, laid hand -> target -> target by UBQS_Force.Bolt. It writhes (the far end wanders
// a little each tic), rolls and flickers, and the particle crackle rides on top, sparser. ubqs_lightning_beam 0: the
// old particles alone.
class UBQS_LightningBeam : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
		RenderStyle "Add";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		UBLT A -1 Bright;
		Stop;
	}
}

class UBQS_Force : Inventory
{
	int pushReady;
	Vector3 h0, h1, h2, h3;
	double lastYaw;
	Vector3 lastBody;
	bool turnStale;		// a snap turn the frames had not drawn on its tic (2026-12-12, see DoEffect)
	Vector3 turnH;
	int turnTo;
	bool armed, fired;
	int armTics, lastScan;
	// the grip
	Actor gripped;
	Actor aimedAt;                 // what a grab WOULD take, while the hand is armed
	UBQS_GripGlow aimGlow;         // its outline, dimmer than a held grip's
	int aimTic;
	UBQS_GripGlow gripGlow;
	double gripDist, dmgAcc;
	bool gripNoGrav;
	State gripPain;
	int gripSince;
	// a flung body, watched for the moment it hits something
	Actor slamMo;
	int slamTics;
	double slamLast;
	// things pulled toward you
	Array<Actor> pulled;
	Array<int> pulledUntil;
	// the jump
	int airTics;
	bool boostOk;
	// GUN BONSAI MELEE UPGRADES for the Force (UBQS_Upg, read by name once a second). With the Gun Bonsai
	// VR patch loaded an unlearned power starts weaker (its rsq_force_start, 0.6) and each level makes it
	// stronger or changes it; without the patch uLoaded is false and every power is exactly as it was.
	int    upgTic;
	bool   uLoaded;
	int    uPush, uPull, uChoke, uJump, uChain;
	// THE FORCE'S TREE (GBOVR_TREES.md 4.2): Force Sensitive (the unlock under the patch), Force Speed, Force Lightning
	int    uFS, uSpeed, uLight;
	int    uStrikeM, uBMM;          // the menu's: Strike True / Battle Meditation, best on any saber (UBQS_SaberService menu.locked)
	Array<Actor> lightBeams;        // FORCE LIGHTNING's bolt: one UBQS_LightningBeam per hop (Bolt / KillBeams)
	Actor  lightAim, lightTarget;  // FORCE LIGHTNING: what the palm-out hand is aimed at, and what the bolt pours into
	int    lightCharge, lightUntil, lightLv;
	const  LIGHT_AIM = 17;         // tics aimed palm out before a flick lets it go (half a second)
	const  LIGHT_PITCH = 40.0;     // degrees up the off hand points to read as palm out (RSQ Gestures' rsqg_two_palms_pitch)
	const  LIGHT_TICS = 35;        // how long it pours
	const  LIGHT_CHAIN = 204.0;    // map units (6 m) from one link to the next
	const  SPEED_HOLD = 35;        // FORCE SPEED: tics held up and still with nothing to grip
	double uStart;
	Array<Actor> extraGrip;       // Force Choke 3+: the others held with the first
	Array<int>   extraNoGrav;
	Array<Actor> stunMo;          // Force Pull 2+: stunned when it arrives
	Array<int>   stunUntil;
	Array<Actor> disarmMo;        // Force Pull 3+: no ranged attacks for a while
	Array<int>   disarmUntil;
	Vector3 gripLast;             // Chain Choke: where the grip was when its victim died
	bool   slamArmed;             // Force Jump 2+: airborne off a Force jump
	double slamFall;

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}
	static UBQS_Force Of(Actor who)
	{
		if (!who) return null;
		let f = UBQS_Force(who.FindInventory("UBQS_Force"));
		if (!f) f = UBQS_Force(who.GiveInventoryType("UBQS_Force"));
		return f;
	}
	double FV(Name n, double fb) { return UBQS_Data.F(owner, n, fb); }
	int IV(Name n, int fb) { return UBQS_Data.I(owner, n, fb); }

	// ---- THE OFF HAND ------------------------------------------------------------------------------------
	// the off controller plays the Force hand's part
	Vector3 OffPos()
	{
		Vector3 p = UBQS_HandSync.Fix(owner, owner.OffhandPos, 1);	// carried to the body now
		if (p == (0, 0, 0)) p = owner.Vec3Offset(0, 0, owner.player ? owner.player.viewheight * 0.8 : 40.0);
		return p;
	}
	Vector3 OffAim()
	{
		double a = owner.OffhandAngle + 90.0, p = -owner.OffhandPitch;
		return (cos(p) * cos(a), cos(p) * sin(a), -sin(p));
	}
	Vector3 ViewFwd()
	{
		double a = owner.angle, p = owner.pitch;
		return (cos(p) * cos(a), cos(p) * sin(a), -sin(p));
	}
	// THE SAME RULES AS THE SABER'S OWN HandVel: kept in the tracking frame (so a snap or smooth turn is
	// not a gesture and a head turn is not either), metric on Z (the engine divides only the hand's Z by
	// pixelstretch -- uncorrected, a fling or an up/down push came out about 17% short), and turned back
	// into the world for the callers, who compare it with where you are looking.
	Vector3 HandVel()
	{
		Vector3 a = h0 - h1, b = h1 - h2, c = h2 - h3;
		double ps = level.pixelstretch;
		a.z *= ps; b.z *= ps; c.z *= ps;
		Vector3 v = a;
		if (b.Length() > v.Length()) v = b;
		if (c.Length() > v.Length()) v = c;
		if (owner)
		{
			double fy = UBQS_FrameKeeper.YawOf(owner);
			double c2 = cos(fy), s2 = sin(fy);
			v = (v.x * c2 - v.y * s2, v.x * s2 + v.y * c2, v.z);
		}
		return v;
	}
	void Buzz()
	{
		// A rumble on the off hand, NOT a player hitscan -- see UBQS_SaberBase.Buzz for why.
		if (!owner || !owner.player || !IV("ubqs_haptics", 1)) return;
		double k = 0.85 * clamp(1.0 /* fixed: was ubqs_haptic_power, never a setting */, 0.0, 3.0);   // the same power slider as the saber
		if (k > 0.01) UBQS_Buzzer.Start(owner, true, k, 4);
	}

	override void DoEffect()
	{
		Super.DoEffect();
		// 2026-12-12 code read: the clock went backwards (see Travelled)
		if (level.maptime < stampSeen) ResetStamps();
		stampSeen = level.maptime;
		// 2026-12-12 code read: these early returns skipped LightningTick and (on death) AimTick, so dying mid-pour
		// left the crackle looping over the death screen and the aim outline standing in the world. Both end here now.
		if (!owner || !owner.player || owner.health <= 0)
		{
			if (gripped) EndGrip(false);
			if (lightTarget || lightBeams.Size() > 0) EndLightning();
			AimTick(false);
			return;
		}
		// ubqs_force: THE MASTER SWITCH. Off, there is no Force in the mod -- no push, no pull, no
		// choke, no jump, no target outline, no hand flare, nothing still drifting from a pull.
		// Everything above reaches the player through this one method, so this is the only gate it
		// needs, bar Push() -- the main hand calls that directly and never comes through here.
		// A grip already held is RELEASED, not frozen: a monster left hanging in the air with its
		// gravity switched off is the worst possible way to turn a feature off.
		if (!IV("ubqs_force", 1))
		{
			if (gripped) EndGrip(false);
			if (lightTarget || lightBeams.Size() > 0) EndLightning();	// 2026-12-12 code read (see the death return above)
			AimTick(false);
			return;
		}
		let p = owner.player;
		UpgRefresh();
		// FORCE SENSITIVE (Gun Bonsai VR): under the patch there is no Force until it is learned
		if (uLoaded && uFS <= 0)
		{
			if (gripped) EndGrip(false);
			if (lightTarget || lightBeams.Size() > 0) EndLightning();	// 2026-12-12 code read (see the death return above)
			AimTick(false);
			return;
		}
		// the off hand's last four positions, less the body; a snap turn or teleport forgets them
		h3 = h2; h2 = h1; h1 = h0;
		{
			Vector3 hr = OffPos() - UBQS_SaberBase.BodyAt(owner);
			double fy = UBQS_FrameKeeper.YawOf(owner);
			double fc = cos(fy), fs = sin(fy);
			h0 = (hr.x * fc + hr.y * fs, hr.y * fc - hr.x * fs, hr.z);
		}
		// A teleport still forgets the history; a snap turn no longer needs to (the frame above absorbs it).
		if ((owner.pos - lastBody).Length() > 48.0) { h1 = h0; h2 = h0; h3 = h0; }
		// 2026-12-12 (owner: "everything should have this fix", RSQ Melee's rule, rig: /home/claude/proof/snapfire): the
		// frame above does NOT absorb a snap whose hands come a frame late. UBQS_FrameKeeper turns only when head and hands
		// step together; on a late frame the head steps one tic and the hands the next, so neither tic passes and the hand's
		// arrival jumps h0 by the whole turn (a push, a fling). So, as the saber's own history: the snap tic forgets, and a
		// hand that did not move on it forgets again on the first tic it moves (the turn arriving), up to TURN_WAIT tics.
		{
			let stc = UBQS_CvKeep.Find("vr_snapTurn");
			double snapDeg = (stc && stc.GetFloat() > 10.0) ? 0.6 * stc.GetFloat() : 45.0;
			if (abs(DeltaAngle(lastYaw, owner.angle)) >= snapDeg)
			{
				turnStale = (h0 - h1).Length() < UBQS_SaberBase.STILL_UNITS;
				turnH = h0; turnTo = level.maptime + UBQS_SaberBase.TURN_WAIT;
				h1 = h0; h2 = h0; h3 = h0;
			}
			else if (turnStale)
			{
				if (level.maptime > turnTo) turnStale = false;
				else if ((h0 - turnH).Length() >= UBQS_SaberBase.STILL_UNITS) { turnStale = false; h1 = h0; h2 = h0; h3 = h0; }
			}
		}
		lastYaw = owner.angle;
		lastBody = owner.pos;

		let off = p.OffhandWeapon;
		bool forceHand = off is "UBQS_ForceHand";
		int bits = 0;
		if (forceHand) bits = BT_OFFHANDATTACK | BT_OFFHANDALTATTACK;
		else if (off is "UBQS_SaberOff" && 1 /* fixed: was ubqs_force_gestures, never a setting */) bits = BT_OFFHANDALTATTACK;
		else if (FistOff(p)) bits = BT_OFFHANDALTATTACK;
		bool held = bits != 0 && (p.cmd.buttons & bits);

		if (gripped) GripTick(held);
		else if (held)
		{
			if (!armed) { armed = true; fired = false; armTics = 0; }
			armTics++;
			if (!fired) Gesture();
		}
		else armed = false;
		AimTick(bits != 0 && !gripped);
		// A FLARE ON THE HAND WHILE THE FORCE IS UP. With the target outline this is the whole feedback
		// loop: the hand says the gesture is live, the outline says what it would take. Every 4 tics so
		// it reads as a steady glow rather than a flicker.
		if (bits != 0 && (armed || gripped) && (level.maptime % 4) == 0)
			UBQS_FX.Fx(OffPos(), 'UXFH', 18, 1, (gripped ? 0.085 : 0.055), gripped ? 0.75 : 0.45,
				gripped ? 0xFFC860 : 0xBFE0FF, 1.0);

		SlamTick();
		PulledTick();
		UpgTicks();
		LightningTick();
		ForceJump(p);     // ubqs_force_jump is the only gate -- see ForceJump
	}

	// THE FORCE IN AN OFF-HAND FIST (the owner, 10-29: "force powers in offhand fist when mainhand saber
	// is on"). With the saber in the main hand and a fist in the off hand -- Brutal Doom VR's RSQ_Hands,
	// Doom's Fist or anything named a fist -- the off hand's ALT trigger is the Force (pull, choke,
	// push), exactly as with the second saber. Its main trigger stays the fist's punch: RSQ_Hands reads
	// only BT_OFFHANDATTACK (BD22_VR-Reloaded 1.99x zscript/rsq/hands.zs, parsed), so alt is free.
	static bool FistOff(PlayerInfo p)
	{
		if (!p || !(p.ReadyWeapon is "UBQS_Saber")) return false;
		let off = p.OffhandWeapon;
		if (!off || off is "UBQS_SaberBase" || off is "UBQS_ForceHand") return false;
		if (off is "Fist") return true;
		String n = off.GetClassName();
		if (MeleeGlove(n)) return true;     // RSQ Melee's off glove is a fist too (rig 11-10, P2 A2)
		n = n.MakeLower();
		return n == "rsq_hands" || n.IndexOf("fist") >= 0;
	}
	// RSQ MELEE'S GLOVES (by name, as Melee's own RSQML.IsGloveName: RSQ_Glove, RSQ_GloveOff, SuperPunchOut's SPO_Glove*).
	// With Melee's Boxing Gloves or Slappers Only on (Start With Melee Hands is gone) the off hand's empty hand is Melee's off glove, not BD22 VR's RSQ_Hands, and
	// the saber treats it as its own empty hand (fixed 11-10: the glove stayed, the Force hand never came, and no Force).
	static clearscope bool MeleeGlove(String n) { return n.Left(9) ~== "RSQ_Glove" || n.Left(9) ~== "SPO_Glove"; }
	// RSQ Melee's Slappers Only (rsqml_slappers, a server setting, read by name): fists only, so the saber is not handed out
	// while it is on (fixed 11-10: Slappers Only stripped the saber every 8 tics and Start With Saber gave it back every 5)
	static bool SlappersOn()
	{
		let c = UBQS_CvKeep.Find("rsqml_slappers");
		return c && c.GetBool();
	}

	// ---- READING THE HAND ----------------------------------------------------------------------------------
	private void Gesture()
	{
		Vector3 hv = HandVel();
		double sp = hv.Length();
		double thr = FV("ubqs_force_gesture", 2.0);
		Vector3 fwd = ViewFwd();
		// ubqs_gesture_straight: ubqs_force_gesture says how FAST the hand must move, this says how STRAIGHT,
		// and only the first was exposed. 0.55 is about 57 degrees off the view forward -- wide enough that a
		// sideways sweep reads as a push, which is where accidental Force use lives. The band between +g and
		// -g is the dead zone where a gesture does nothing at all and the player is told nothing. Exposed as
		// the dot it is: the cosine of no round number of degrees is 0.55.
		double gstr = clamp(FV("ubqs_gesture_straight", 0.55), 0.0, 1.0);
		// FORCE LIGHTNING (Gun Bonsai VR): the palm held OUT at a monster (owner 11-02; RSQ Gestures' palm-out: the hand
		// pointing up, fingers up -- QuestZDoom reads no fingers) for LIGHT_AIM tics charges it; a flick lets it go. The
		// aim is the line from your eyes through the palm. While the palm is out nothing else fires: Push is the thrust
		// with the palm not out.
		if (uLight > 0 && PalmOut())
		{
			let t = LightningAim();
			if (t && t == lightAim) lightCharge++;
			else { lightAim = t; lightCharge = t ? 1 : 0; }
			if (lightAim && lightCharge >= LIGHT_AIM && (level.maptime % 3) == 0) UBQS_FX.Fx(OffPos(), 'UXFH', 18, 1, 0.07, 0.8, 0xB8D8FF, 1.0);
			if (lightAim && lightCharge >= LIGHT_AIM && sp >= thr) { StartLightning(lightAim); fired = true; }
			return;
		}
		lightCharge = 0;
		lightAim = null;
		if (sp >= thr)
		{
			Vector3 u = hv / sp;
			double dd = u dot fwd;
			if (dd >= gstr) { Push(OffPos(), (u + fwd).Unit()); fired = true; return; }
			if (dd <= -gstr) { Pull(OffPos(), (OffAim() + fwd).Unit()); fired = true; return; }
		}
		// Held still: reach for something to grip. A hand in VR is never truly still, so a player whose tremor
		// stays above ubqs_grip_still can never grip anything and has no way to find out why. ubqs_grip_hold is
		// how long he must hold it; tune the two as a pair.
		if (armTics >= 8 /* fixed: was ubqs_grip_hold, never a setting */ && sp < 1.5 /* fixed: was ubqs_grip_still, never a setting */ && level.maptime - lastScan >= 3)
		{
			lastScan = level.maptime;
			let t = FindGrip();
			if (t) { StartGrip(t); fired = true; return; }
		}
		// FORCE SPEED (Gun Bonsai VR): held up and still for a second with nothing to grip, the world slows (RSQ SlowMo's
		// rsm_pulse, sent from this player's own machine, as the perfect parry's is)
		if (uSpeed > 0 && armTics >= SPEED_HOLD && sp < 1.5 /* fixed: was ubqs_grip_still, never a setting */)
		{
			fired = true;
			ForceSpeed();
		}
	}

	// ---- PUSH ------------------------------------------------------------------------------------------------
	// Everything in a cone in front of the hand is thrown back -- the lighter it is the farther -- and knocked
	// about; shots in the cone are turned round. A shock ring rolls out along the cone (particles: no light).
	void Push(Vector3 hp, Vector3 d)
	{
		// the main hand reaches this through ForcePush(), never through DoEffect, so it needs its own gate
		if (!owner || !IV("ubqs_force", 1)) return;
		UpgRefresh();
		if (uLoaded && uFS <= 0) return;   // FORCE SENSITIVE (Gun Bonsai VR): no Force until it is learned
		if (!Learned(uPush)) { Unlearned(); return; }   // Force Push not learned yet: nothing happens
		if (level.maptime < pushReady) { owner.A_StartSound(UBQS_Font.Off(), CHAN_AUTO, 0, 0.25); return; }
		pushReady = level.maptime + int(1.5 /* fixed: was ubqs_push_cooldown, never a setting */ * 35);
		// ubqs_push_cone: power and reach were both sliders and the SHAPE was baked at 80 degrees of total arc.
		// A narrow focused shove and a wide room-clearing blast are different abilities.
		// ubqs_vol_force: this sample is a sub-bass thump played at full volume on the default alt button --
		// the loudest thing in the mod by a wide margin.
		double range = 448.0 /* fixed: was ubqs_push_range, never a setting */, cone = clamp(40.0 /* fixed: was ubqs_push_cone, never a setting */, 5.0, 90.0);
		double pwr = 1.0 /* fixed: was ubqs_push_power, never a setting */;
		double pdmg = 8.0 /* fixed: was ubqs_push_damage, never a setting */;
		// Force Push (Gun Bonsai): FScale by level; 2+ opens the cone
		pwr *= FScale(uPush);
		pdmg *= FScale(uPush);
		if (uLoaded && uPush <= 0) range *= 0.75;
		if (uPush >= 2) cone = min(cone + 10.0 * (uPush - 1), 90.0);
		owner.A_StartSound("ubqs/push", CHAN_AUTO, 0, 1.0 * 1.0 /* fixed: was ubqs_vol_force, never a setting */);
		let it = BlockThingsIterator.CreateFromPos(hp.x, hp.y, hp.z - range, range * 2.0, range, false);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || mo is "UBQS_Thrown" || mo is "UBQS_Light" || mo is "UBQS_Remote") continue;
			Vector3 to = level.Vec3Diff(hp, (mo.pos.xy, mo.pos.z + mo.height * 0.5));
			double dist = to.Length();
			if (dist < 1 || dist > range) continue;
			Vector3 u = to / dist;
			if (acos(clamp(u dot d, -1.0, 1.0)) > cone) continue;
			if (mo.bMissile) continue;   // the missiles' own pass, below (PushMissiles)
			if (!mo.bShootable || mo.health <= 0 || mo.bDontThrust || (mo.player && !deathmatch) || (mo.bFriendly && owner.player)) continue;
			if (!owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			double falloff = 1.0 - dist / range * 0.6;
			double f = clamp(2400.0 / max(mo.Mass, 50), 2.0, 26.0) * falloff * pwr;
			if (mo.Mass < 0x7FFFFFFF) mo.vel += (u.x * f, u.y * f, max(u.z * f, 0.0) + f * 0.3);   // immovable: hurt, not moved
			mo.DamageMobj(self, owner, int(pdmg), 'Saber', DMG_THRUSTLESS);
		}
		PushMissiles(hp, d, range, cone);
		Ring(hp, d, 1.0);
		if (uPush >= 3) Shockwave(pwr, pdmg);
		// DUST DOWN THE CONE. Three sheets at increasing distance, each wider and fainter, so the shove
		// has a shape and a direction rather than one ring at the hand. RS_Main's 18-frame blast smoke.
		for (int i = 0; i < 3; i++)
		{
			double at = 70.0 + i * 90.0;
			if (at > range) break;
			Vector3 side = (-d.y, d.x, 0);
			if (side.Length() > 0.01) side = side.Unit();
			for (int k = -1; k <= 1; k++)
				UBQS_FX.Fx(hp + d * at + side * (k * at * 0.26)
					+ (0, 0, frandom[UBQSFx](-8.0, 8.0)),
					'UXPD', 18, 1, 0.22 + 0.16 * i, 0.5 - 0.12 * i, 0xCBD8EA, 1.05);
		}
		Buzz();
	}
	// THE PUSH TURNS SHOTS BACK (owner, 11-04: "the Force push must turn Doom's fireballs and other missiles back").
	// It always meant to, but it looked for them in the blockmap, and Doom's fireballs, Cacodemon balls and Revenant
	// rockets are NOBLOCKMAP: the push's search never met one (rig, 11-03: "finds the ball: no"). Now every missile in
	// the push's reach and cone that you can see is found by a walk of the missiles (once per push, which has a
	// cooldown), and sent back as the saber's parry sends a shot where you look (BatBack, aim 1): onto the enemy you are
	// looking at within 14 degrees when there is one, else the way you pushed. It is yours from then on (target = you:
	// its kill is yours and RSQ Score sees a monster's shot turned back, Return to Sender), its master is the Force (XP
	// to the Force hand under Gun Bonsai VR), a homing shot homes on the one that fired it.
	void PushMissiles(Vector3 hp, Vector3 d, double range, double cone)
	{
		Actor pick = null;
		int turned = 0;
		// 2026-12-12 code read: this walked EVERY actor on the map on each push; UBQS_Memory.missiles already holds exactly
		// the missiles in flight (as Deflect uses). And an ally's shot is no longer made yours and sent back at it.
		let mem = UBQS_Memory.Get();
		int mn = mem ? mem.missiles.Size() : 0;
		for (int mi = mn - 1; mi >= 0; mi--)
		{
			Actor mo = mem.missiles[mi];
			if (!mo || !mo.bMissile || mo.target == owner || mo is "UBQS_Thrown") continue;
			if (mo.target && mo.target.bFriendly && !mo.target.player && !deathmatch) continue;
			if (mo.vel.Length() < 0.5) continue;   // a missile at rest (a mine, a puff) is not a shot in flight
			Vector3 to = level.Vec3Diff(hp, mo.pos);
			double dist = to.Length();
			if (dist < 1 || dist > range) continue;
			if (acos(clamp((to / dist) dot d, -1.0, 1.0)) > cone) continue;
			if (!owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			if (turned == 0) pick = PushGaze(14.0);
			Vector3 dir = pick ? level.Vec3Diff(mo.pos, (pick.pos.xy, pick.pos.z + pick.height * 0.55)) : d;
			if (dir.Length() < 0.001) dir = d;
			dir = dir.Unit();
			double sp = max(max(mo.Speed, mo.vel.Length()), 8.0);
			Actor shooter = mo.target;
			mo.target = owner;
			if (!mo.master) mo.master = self;	// XP credit: paid to the Force hand (Gun Bonsai VR), as BatBack pays the saber
			if (mo.bSeekerMissile) mo.tracer = shooter;
			mo.vel = dir * sp;
			mo.angle = VectorAngle(dir.x, dir.y);
			mo.pitch = -asin(clamp(dir.z, -1.0, 1.0));
			UBQS_FX.Fx(mo.pos, 'UXFL', 13, 1, 0.12, 0.8, 0xBFE0FF, 1.03);
			turned++;
			if (IV("ubqs_diag", 0) > 0)
				Console.Printf("UBQS PUSH t%d turned %s (from %s) toward %s", level.maptime, mo.GetClassName(), shooter ? shooter.GetClassName() : 'none', pick ? pick.GetClassName() : 'the push');
		}
	}
	// the enemy you are looking at, nearest the middle of a `cone`-degree gaze, that you can see (the saber's GazeTarget,
	// for a Force with no saber in hand)
	Actor PushGaze(double cone)
	{
		Vector3 eye = owner.Vec3Offset(0, 0, owner.player ? owner.player.viewheight : 41.0);
		Vector3 look = (cos(owner.angle) * cos(owner.pitch), sin(owner.angle) * cos(owner.pitch), -sin(owner.pitch));
		Actor best = null;
		double bestScore = 1e9;
		let it = BlockThingsIterator.CreateFromPos(eye.x, eye.y, eye.z - 1536, 3072, 1536, false);
		while (it.Next())
		{
			Actor m = it.thing;
			if (!m || m.health <= 0 || m == owner || !m.bShootable) continue;
			if (!m.bIsMonster && !(m.player && deathmatch)) continue;
			if (m.bFriendly && !deathmatch) continue;
			Vector3 to = level.Vec3Diff(eye, (m.pos.xy, m.pos.z + m.height * 0.55));
			double dist = to.Length();
			if (dist < 1 || dist > 1536) continue;
			double off = acos(clamp((to / dist) dot look, -1.0, 1.0));
			if (off > cone) continue;
			if (!owner.CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			double score = off * 40.0 + dist * 0.05;
			if (score < bestScore) { bestScore = score; best = m; }
		}
		return best;
	}

	// the shock ring: out along the cone (dir 1) or rushing in to the hand (dir -1)
	void Ring(Vector3 hp, Vector3 d, double dir)
	{
		// the CombatFX shockwave ring, pale blue: rolling out (push) or rushing in (pull)
		bool rev = dir < 0;
		UBQS_FX.Fx(hp + d * (rev ? 60.0 : 36.0), 'UXRG', 17, 1, 0.3, 0.85, 0xB8D8FF, rev ? 0.97 : 1.03, rev);
		UBQS_FX.Fx(hp + d * (rev ? 150.0 : 110.0), 'UXRG', 17, 1, 0.6, 0.6, 0xB8D8FF, rev ? 0.97 : 1.03, rev);
	}

	// ---- PULL ------------------------------------------------------------------------------------------------
	void Pull(Vector3 hp, Vector3 d)
	{
		// the same gates as Push (owner 11-10): the Force switch, and Force Sensitive under Gun Bonsai VR
		if (!owner || !IV("ubqs_force", 1)) return;
		UpgRefresh();
		if (uLoaded && uFS <= 0) return;
		if (!Learned(uPull)) { Unlearned(); return; }   // Force Pull not learned yet: nothing happens
		if (level.maptime < pushReady) { owner.A_StartSound(UBQS_Font.Off(), CHAN_AUTO, 0, 0.25); return; }
		pushReady = level.maptime + int(1.5 /* fixed: was ubqs_push_cooldown, never a setting */ * 35);
		owner.A_StartSound("ubqs/pull", CHAN_AUTO, 0, 1.0 * 1.0 /* fixed: was ubqs_vol_force, never a setting */);
		// your sabers, wherever they are, come home
		for (let item = owner.Inv; item; item = item.Inv)
		{
			let sb = UBQS_SaberBase(item);
			if (sb && sb.thrown) sb.thrown.Recall();
		}
		// ubqs_pull_cone: pull is how a room of pickups gets vacuumed, so the cone is the difference between
		// hoovering and picking one item -- and it was 30 against push's 40, hardcoded, invisible.
		// ubqs_pull_power: there was NO pull strength cvar; pull borrowed ubqs_push_power, so a strong yank with
		// a gentle shove was impossible and the menu never said the push slider moved both. 1.0 is identical to
		// today. Both read above the iterator.
		double range = 768.0 /* fixed: was ubqs_pull_range, never a setting */, cone = clamp(30.0 /* fixed: was ubqs_pull_cone, never a setting */, 5.0, 90.0);
		double pwr = 1.0 /* fixed: was ubqs_push_power, never a setting */ * 1.0 /* fixed: was ubqs_pull_power, never a setting */;
		// Force Pull (Gun Bonsai): FScale by level
		pwr *= FScale(uPull);
		if (uLoaded && uPull <= 0) range *= 0.75;
		let it = BlockThingsIterator.CreateFromPos(hp.x, hp.y, hp.z - range, range * 2.0, range, false);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || mo.bMissile || mo is "UBQS_Thrown" || mo is "UBQS_Light" || mo is "UBQS_Remote") continue;
			Vector3 to = level.Vec3Diff(hp, (mo.pos.xy, mo.pos.z + mo.height * 0.5));
			double dist = to.Length();
			if (dist < 1 || dist > range) continue;
			Vector3 u = to / dist;
			if (acos(clamp(u dot d, -1.0, 1.0)) > cone) continue;
			let inv = Inventory(mo);
			if (inv)
			{
				if (inv.Owner || !inv.bSpecial || pulled.Find(mo) < pulled.Size()) continue;
				if (!owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
				pulled.Push(mo);
				pulledUntil.Push(level.maptime + 70);
				continue;
			}
			if (!mo.bShootable || mo.health <= 0 || mo.bDontThrust || mo.player || (mo.bFriendly && owner.player)) continue;
			if (!owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			double falloff = 1.0 - dist / range * 0.5;
			// THE CAP WAS THE CEILING, not the sliders: 22 before power meant a heavy monster shrugged off
			// any pull however high ubqs_pull_power went. 45 keeps mass mattering while leaving room for a
			// real yank. The lift goes 0.25 -> 0.45 so they come OFF THE FLOOR toward you instead of
			// skidding along it -- that arc is what reads as gravity gloves rather than a shove in reverse.
			double f = clamp(1800.0 / max(mo.Mass, 50), 2.0, 45.0) * falloff * pwr;
			if (mo.Mass < 0x7FFFFFFF) mo.vel += (-u.x * f, -u.y * f, f * 0.45);   // immovable (Champions' Bronze): not moved
			UBQS_Memory.Note(UBQS_Memory.M_PULLED, mo);
			// 2+: it is stunned when it arrives. 3+: the yank takes its weapon -- no ranged attacks
			if (uPull >= 2) { stunMo.Push(mo); stunUntil.Push(level.maptime + 52); }
			if (uPull >= 3) { disarmMo.Push(mo); disarmUntil.Push(level.maptime + 70 + 35 * (uPull - 3)); UBQS_Data.Sparks(mo.pos + (0, 0, mo.height * 0.6), (0, 0, 1), 0xBFE0FF, 8); Yank(mo, hp); }
			UBQS_FX.Fx(mo.pos + (0, 0, mo.height * 0.5), 'UXFL', 13, 1, 0.14 + mo.radius * 0.003, 0.8, 0xBFE0FF, 1.03);
			// THE LINE OF FORCE, four arcs between it and your hand. Without this a pull is a noise and
			// then something arriving; with it you can see which one you have got hold of.
			for (int s = 1; s <= 4; s++)
				UBQS_FX.Fx(hp + to * (s / 5.0) + (0, 0, mo.height * 0.25),
					'UXFL', 13, 1, 0.07, 0.42, 0xBFE0FF, 1.0);
		}
		Ring(hp, d, -1.0);
		Buzz();
	}
	// pickups fly to you and are taken as they arrive
	private void PulledTick()
	{
		for (int i = pulled.Size() - 1; i >= 0; i--)
		{
			let inv = Inventory(pulled[i]);
			if (!inv || inv.Owner || level.maptime > pulledUntil[i])
			{
				pulled.Delete(i);
				pulledUntil.Delete(i);
				continue;
			}
			Vector3 to = level.Vec3Diff(inv.pos, owner.pos + (0, 0, owner.height * 0.5));
			double dist = to.Length();
			if (dist < owner.radius + 16.0)
			{
				inv.Touch(owner);
				pulled.Delete(i);
				pulledUntil.Delete(i);
				continue;
			}
			inv.SetOrigin(inv.pos + to / dist * min(16.0, dist), true);
		}
	}

	// SHOW WHAT THE FORCE IS ON. The grab and the choke both take whatever FindGrip picks, and until
	// now nothing said which one that was -- so a grab that took the wrong monster, or nothing at all,
	// was indistinguishable from the gesture not registering. Same answer, same cone, same sight
	// check: this is the one it WOULD take, outlined while the hand is up.
	// Dimmer and slower than the held-grip glow (StartGrip spawns its own), so "could" and "have"
	// never look the same. Re-picked every 3 tics -- FindGrip walks a blockmap out to 1024 units and
	// that is not a per-tic cost worth paying for a hint.
	private void AimTick(bool on)
	{
		if (!on)
		{
			if (aimGlow) { aimGlow.Destroy(); aimGlow = null; }
			aimedAt = null;
			return;
		}
		// 2026-12-12 code read: this runs whenever the off hand CAN grip (the default, with dual sabers), not only while
		// armed, so the idle outline scans every 6 tics and the armed hand every 3, as before.
		if ((level.maptime % (armed ? 3 : 6)) == 0) aimedAt = FindGrip();
		if (!aimedAt || aimedAt.health <= 0)
		{
			if (aimGlow) { aimGlow.Destroy(); aimGlow = null; }
			aimedAt = null;
			return;
		}
		if (!aimGlow)
		{
			aimGlow = UBQS_GripGlow(Actor.Spawn("UBQS_GripGlow", aimedAt.pos));
			if (!aimGlow) return;
			aimGlow.aim = true;              // warm, against the held grip's cold blue (UBQS_GripGlow.Look)
			aimTic = 0;
		}
		aimTic++;
		aimGlow.Follow(aimedAt, owner, aimTic);   // a hint, not a hold: Look dims it
	}

	// ---- GRIP ------------------------------------------------------------------------------------------------
	private Actor FindGrip()
	{
		double maxMass = GripMass();
		if (maxMass <= 0) return null;
		Vector3 hp = OffPos(), aim = OffAim();
		// ubqs_grip_range / ubqs_grip_cone: push and pull both had reach sliders and grip had NONE, and 12
		// degrees at range is demanding for the fiddliest gesture in the mod -- this is the answer to "it never
		// grabs the one I want". ubqs_grip_boss: bBoss was excluded outright, so raising the mass slider to
		// 1000 still could not choke a Cyberdemon and nothing said so. Default 0 is exactly today.
		double range = clamp(1024.0 /* fixed: was ubqs_grip_range, never a setting */, 128.0, 1536.0);
		double best = clamp(12.0 /* fixed: was ubqs_grip_cone, never a setting */, 1.0, 60.0);
		bool boss = 0 /* fixed: was ubqs_grip_boss, never a setting */ != 0;
		Actor pick = null;
		// 2026-12-12 code read: the box was centred on the hand, 2048 x 2048, for a 12-degree cone that only reaches
		// forward. Centred half way along the aim with half the radius (+64 for the cone's flare off the axis), it still
		// holds the whole cone, at about a quarter of the blockmap walk.
		Vector3 bc = hp + aim * (range * 0.5);
		let it = BlockThingsIterator.CreateFromPos(bc.x, bc.y, hp.z - range, range * 2.0, range * 0.5 + 64.0, false);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || !mo.bIsMonster || !mo.bShootable || mo.health <= 0 || mo.bFriendly || (mo.bBoss && !boss)) continue;
			if (mo.Mass > maxMass || mo.bDontThrust) continue;
			Vector3 to = level.Vec3Diff(hp, (mo.pos.xy, mo.pos.z + mo.height * 0.5));
			double dist = to.Length();
			if (dist < 1 || dist > range) continue;
			double off = acos(clamp((to / dist) dot aim, -1.0, 1.0));
			if (off >= best) continue;
			if (!owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			best = off;
			pick = mo;
		}
		return pick;
	}
	private void StartGrip(Actor mo)
	{
		if (!Learned(uChoke)) { Unlearned(); return; }   // Force Grip not learned yet: the hand closes on nothing
		gripped = mo;
		gripDist = clamp(level.Vec3Diff(OffPos(), mo.pos).Length(), 56.0, 320.0);
		gripNoGrav = mo.bNoGravity;
		mo.bNoGravity = true;
		gripPain = mo.FindState("Pain");
		gripSince = level.maptime;
		dmgAcc = 0;
		// A HARD ARC THE MOMENT IT TAKES HOLD. The choke had a sound and an outline and nothing that
		// said FORCE. RS_Main's 13-frame lightning, over the victim's middle.
		UBQS_FX.Fx(mo.pos + (0, 0, mo.height * 0.55), 'UXFL', 13, 1, 0.22 + mo.radius * 0.004, 0.95, 0xCFE4FF, 1.04);
		// ubqs_snd_choke: the loop only. A_StopSound in EndGrip stays unconditional, so turning this
		// off part-way through a grip still silences the loop that is already running.
		if (1 /* fixed: was ubqs_snd_choke, never a setting */)
			owner.A_StartSound("ubqs/grip", 23, CHANF_LOOPING, 0.7 * 1.0 /* fixed: was ubqs_vol_force, never a setting */);
		if (gripGlow) gripGlow.Destroy();
		gripGlow = UBQS_GripGlow(Actor.Spawn("UBQS_GripGlow", mo.pos));
		if (gripGlow) gripGlow.Follow(mo, owner, 0);
		mo.A_StartSound(mo.PainSound, CHAN_VOICE);
		if (gripPain) mo.SetState(gripPain);
		Buzz();
		if (uChoke >= 3) GripExtras(mo, uChoke - 2);
	}
	private void GripTick(bool held)
	{
		let mo = gripped;
		// every tic the grip holds, the scorer and the bars are told (UBQS_Memory TOLD, NOT ASKED): the one in the grip
		// and each held with it, as UBQS_SaberService "gripped" answers
		UBQS_Memory.TellGrip(mo);
		for (int tg = 0; tg < extraGrip.Size(); tg++) if (extraGrip[tg]) UBQS_Memory.TellGrip(extraGrip[tg]);
		// AND KEEPS CRACKLING while it is held, every 5 tics at a random point on the body -- one flash
		// and then nothing for as long as you hold it read as the choke having stopped.
		if (mo && (level.maptime % 5) == 0)
			UBQS_FX.Fx(mo.pos + (frandom[UBQSFx](-1.0, 1.0) * mo.radius * 0.7,
			                     frandom[UBQSFx](-1.0, 1.0) * mo.radius * 0.7,
			                     mo.height * frandom[UBQSFx](0.25, 0.85)),
				'UXFL', 13, 1, 0.10 + mo.radius * 0.0025, 0.65, 0xCFE4FF, 1.02);
		if (!mo || mo.health <= 0) { EndGrip(false); if (held) ChainGrip(); return; }
		if (!held) { EndGrip(true); return; }
		// STILL ONE THE GRIP COULD TAKE, every tic, not only at the start. A monster can change under
		// the hand: LegenDoom Lite transforms a legendary at half health (a boss gains DONTTHRUST),
		// and a Champions champion that was dormant until then sets up on that tic (Gold: Mass x12,
		// Bronze: Mass 0x7FFFFFFF, a Titan mutation: BOSS) -- the choke itself brings it to half. And
		// a Dark Red champion at 1 health turns unshootable and is moved to the far corner of the map:
		// the hold dragged it back, invisible, and its pain state every 18 tics woke it there. Dropped,
		// not flung.
		if (!Grippable(mo, GripMass(), 0 /* fixed: was ubqs_grip_boss, never a setting */ != 0)) { EndGrip(false); return; }
		gripLast = mo.pos + (0, 0, mo.height * 0.5);
		// it hangs where your hand points, lifted a little, and follows the hand (Force Choke 2+: higher)
		Vector3 want = OffPos() + OffAim() * gripDist + (0, 0, 10.0 - mo.height * 0.5 + (uChoke >= 2 ? 34.0 : 0.0));
		Vector3 dv = level.Vec3Diff(mo.pos, want);
		double l = dv.Length();
		Vector3 v = dv * 0.25;
		if (v.Length() > 14.0) v = v.Unit() * 14.0;
		mo.vel = v;
		// it can do nothing but struggle: its frame is held, and every so often it chokes
		if (mo.tics >= 0 && mo.tics < 2) mo.tics = 2;
		int t = level.maptime - gripSince;
		if (t > 0 && (t % 18) == 0)
		{
			mo.A_StartSound(mo.PainSound, CHAN_VOICE);
			if (gripPain) mo.SetState(gripPain);
			if (mo.tics >= 0 && mo.tics < 2) mo.tics = 2;
		}
		if ((t % 12) == 0) Buzz();
		// the choke
		// Force Choke (Gun Bonsai): weaker unlearned, full at 1, +15% a level after; 2+ crushes harder
		// the longer it is held (+50% a second, up to x3)
		double crush = uChoke >= 2 ? min(1.0 + 0.5 * t / 35.0, 3.0) : 1.0;
		dmgAcc += 18.0 /* fixed: was ubqs_grip_damage, never a setting */ * FScale(uChoke) * crush / 35.0;
		int edmg = 0;
		if (dmgAcc >= 1.0)
		{
			int dmg = int(dmgAcc);
			dmgAcc -= dmg;
			edmg = dmg;
			mo.DamageMobj(self, owner, dmg, 'Force', DMG_NO_PAIN | DMG_THRUSTLESS);
			if (!mo || mo.health <= 0) { ExtrasTick(want, edmg); EndGrip(false); ChainGrip(); return; }
		}
		ExtrasTick(want, edmg);
		if (gripGlow) gripGlow.Follow(mo, owner, level.maptime - gripSince);
		// the Force about it: the CombatFX plasma pulse wrapped round its body
		if ((t % 6) == 0) UBQS_FX.Fx(mo.pos + (0, 0, mo.height * 0.5), 'UXPL', 6, 1, mo.radius * 2.6 / 56.0, 0.45);
	}
	// THE FORCE FLING (ONE STANDARD THROW, owner 2026-12-07): the off hand's reading (UBQS_Throw.Read), along the throw's
	// line at 3x the hand, no weight factor (it is the Force, not the arm), at most 30 m/s, the run on top. Under MIN_MPS it
	// is no fling: the body goes with the hand's own motion. It was the fastest 1-tic step x 3.5, up to 40 units a tic.
	private Vector3 FlingVel()
	{
		let pp = PlayerPawn(owner);
		if (!pp) return (0, 0, 0);
		double m; Vector3 v; bool ahead, fresh;
		[m, v, ahead, fresh] = UBQS_Throw.Read(pp, 1);
		if (m < UBQS_Throw.MIN_MPS) { UBQS_Throw.Log(pp, 1, "let go", m, UBQS_Throw.Mps(pp, v)); return v; }
		Vector3 fv = UBQS_Throw.LaunchVel(pp, UBQS_Throw.Line(pp, 1, v), UBQS_Throw.LeaveMps(m, 0), false);
		UBQS_Throw.Log(pp, 1, "flung", m, UBQS_Throw.Mps(pp, fv - pp.vel));
		return fv;
	}
	private void EndGrip(bool fling)
	{
		let mo = gripped;
		gripped = null;
		if (owner) owner.A_StopSound(23);
		if (gripGlow) gripGlow.Destroy();
		gripGlow = null;
		// the others held with it (Force Choke 3+) are let go with it, and flung with it
		for (int k = 0; k < extraGrip.Size(); k++)
		{
			let e = extraGrip[k];
			if (!e) continue;
			e.bNoGravity = extraNoGrav[k] != 0;
			if (e.tics > 1) e.tics = 1;
			if (fling && e.health > 0) e.vel += FlingVel();
		}
		extraGrip.Clear();
		extraNoGrav.Clear();
		if (!mo) return;
		mo.bNoGravity = gripNoGrav;
		if (mo.tics > 1) mo.tics = 1;
		if (fling && mo.health > 0)
		{
			Vector3 v = FlingVel();
			mo.vel += v;
			slamMo = mo;
			slamTics = 40;
			slamLast = mo.vel.Length();
			if (v.Length() > 6.0) owner.A_StartSound("ubqs/push", CHAN_AUTO, 0, 0.5 * 1.0 /* fixed: was ubqs_vol_force, never a setting */, ATTN_NORM, 1.4);
		}
	}
	// a flung body that stops dead has hit something: it hurts, as hard as it was going
	private void SlamTick()
	{
		if (!slamMo) return;
		if (--slamTics <= 0 || slamMo.health <= 0) { slamMo = null; return; }
		double sp = slamMo.vel.Length();
		if (slamLast > 9.0 && sp < slamLast * 0.4)
		{
			int dmg = int(slamLast * 3.0 /* fixed: was ubqs_grip_slam, never a setting */);
			slamMo.A_StartSound("ubqs/drop", CHAN_AUTO, 0, 0.8, ATTN_NORM, 0.6);
			UBQS_Upg.Touch("force.slam", owner, slamMo);						// RSQ Score (11-03): the fling's slam, named before the blow
			slamMo.DamageMobj(self, owner, dmg, 'Force');
			slamMo = null;
			return;
		}
		slamLast = sp;
	}

	// ---- FORCE JUMP ----------------------------------------------------------------------------------------
	private void ForceJump(PlayerInfo p)
	{
		if (!IV("ubqs_force_jump", 1)) return;
		// WITH A SABER OR THE FORCE HAND OUT, as the menu says. It used to run with any weapon at all --
		// a BD22 rifle in hand still boosted every jump and clamped every fall.
		bool forceOut = (p.ReadyWeapon is "UBQS_SaberBase") || (p.OffhandWeapon is "UBQS_SaberBase") || (p.OffhandWeapon is "UBQS_ForceHand");
		if (!forceOut) { airTics = 0; boostOk = false; return; }
		bool jump = (p.cmd.buttons & BT_JUMP) != 0;
		// Force Jump not learned yet (Gun Bonsai VR): an ordinary jump, no boost and no floating fall
		if (!Learned(uJump)) { airTics = 0; boostOk = false; slamArmed = false; return; }
		if (p.onground)
		{
			// Force Jump 2+ (Gun Bonsai): coming down from a Force jump is a slam
			if (slamArmed && airTics > 8) LandSlam();
			slamArmed = false;
			slamFall = 0;
			airTics = 0;
			boostOk = jump;
			return;
		}
		airTics++;
		slamFall = min(slamFall, owner.vel.z);
		// THE LAUNCH (owner 2026-12-14 16:08: "make sure force jump is higher, it is almost no different"): the boost below
		// only ran while the jump button stayed held, and a VR jump is a tap of the stick, so most jumps got nothing. Now the
		// first air tic of a jump taken with the Force out adds one big push, held or not: about 2.5x the plain jump's height
		// (6 units a tic on top of the jump's 8; a jump's height goes with its speed squared). Holding still adds the rest.
		if (airTics == 1 && boostOk && owner.vel.z > 0)
		{
			owner.vel.z += 6.0 * FScale(uJump);
			if (uJump >= 2) slamArmed = true;
			owner.A_StartSound("ubqs/push", CHAN_AUTO, 0, 0.35, ATTN_NORM, 1.6);
		}
		if (!jump) { boostOk = false; return; }
		double pw = 1.0 /* fixed: was ubqs_jump_power, never a setting */;
		// ubqs_jump_hold is the whole HEIGHT of a Force jump -- ubqs_jump_power only changes the rate inside the
		// window, so a genuinely big leap needs this and not the power slider. ubqs_jump_float decouples the
		// glide from the height: today raising the power makes you fall FASTER, which nothing said.
		// Force Jump (Gun Bonsai): the hold window, which is the jump's height, FScale by level
		int jhold = max(int(max(8 /* fixed: was ubqs_jump_hold, never a setting */, 1) * FScale(uJump) + 0.5), 1);
		if (boostOk && owner.vel.z > 0 && airTics <= jhold)
		{
			if (uJump >= 2) slamArmed = true;
			if (airTics > 1) owner.vel.z += 0.55 * pw;   // tic 1 is the launch above
		}
		else
		{
			double fl = -5.0 / max(pw * 1.0 /* fixed: was ubqs_jump_float, never a setting */, 0.25);
			if (owner.vel.z < fl) owner.vel.z = fl;        // a floating fall
		}
	}

	// ---- GUN BONSAI MELEE UPGRADES (see the fields) ------------------------------------------------
	void UpgRefresh()
	{
		if (!owner) return;
		if (upgTic > 0 && level.maptime >= upgTic && level.maptime - upgTic < 35) return;
		upgTic = max(level.maptime, 1);
		let svc = UBQS_Upg.Svc();
		uLoaded = svc != null;
		// WHO THE FORCE'S DAMAGE IS PAID TO: Gun Bonsai's VR patch follows this item's master to a
		// weapon. The off-hand saber is the Force hand's; else the main one. Set whatever the patch's Unlock RSQ Features
		// says (its levelling stays), and harmless without the patch.
		Actor msb = owner.FindInventory("UBQS_SaberOff");
		if (!msb) msb = owner.FindInventory("UBQS_Saber");
		if (msb && UBQS_Upg.Any()) master = msb;
		if (!svc)
		{
			uPush = 0; uPull = 0; uChoke = 0; uJump = 0; uChain = 0; uStart = 1.0; uFS = 0; uSpeed = 0; uLight = 0;
			uStrikeM = 0; uBMM = 0;
			return;
		}
		uStrikeM = max(0, svc.GetInt("level", "StrikeTrue", 0, 0, owner));
		uBMM     = max(0, svc.GetInt("level", "BattleMeditation", 0, 0, owner));
		uPush  = max(0, svc.GetInt("level", "ForcePush", 0, 0, owner));
		uPull  = max(0, svc.GetInt("level", "ForcePull", 0, 0, owner));
		uChoke = max(0, svc.GetInt("level", "ForceChoke", 0, 0, owner));
		uJump  = max(0, svc.GetInt("level", "ForceJump", 0, 0, owner));
		uChain = max(0, svc.GetInt("level", "ChainChoke", 0, 0, owner));
		uFS    = max(0, svc.GetInt("level", "ForceSensitive", 0, 0, owner));
		uSpeed = max(0, svc.GetInt("level", "ForceSpeed", 0, 0, owner));
		uLight = max(0, svc.GetInt("level", "ForceLightning", 0, 0, owner));
		uStart = clamp(svc.GetDouble("force.start"), 0.0, 1.0);   // 0 (the default): an unlearned power is off
		// WHO THE FORCE'S DAMAGE IS PAID TO: Gun Bonsai's VR patch follows this item's master to a
		// weapon. The off-hand saber is the Force hand's; else the main one.
		Actor sb = owner.FindInventory("UBQS_SaberOff");
		if (!sb) sb = owner.FindInventory("UBQS_Saber");
		if (sb) master = sb;
	}
	// a power's strength: exactly 1 without the patch; with it, the start share unlearned, full at
	// level 1 and +15% each level after
	// ---- THE FORCE'S TREE (Gun Bonsai VR, GBOVR_TREES.md 4.2) ---------------------------------------------------
	void ForceSpeed()
	{
		double secs = UBQS_Upg.Num("ForceSpeed.secs", uSpeed, 3.0);
		if (owner.player == players[consoleplayer]) EventHandler.SendNetworkEvent("rsm_pulse", int(secs * 1000), 35);
		owner.A_StartSound(UBQS_Font.On(), CHAN_AUTO, 0, 0.5, ATTN_NORM, 0.6);
		Buzz();
		UBQS_Upg.Touch("force.speed", owner, owner);
		if (IV("ubqs_diag", 0) == 1) Console.Printf("ubqs force speed: %.0f s", secs);
	}
	// what the palm-out hand points at: any monster in the grip's cone and range (no weight limit: lightning holds nothing)
	// the off hand held palm out: pointing up at least LIGHT_PITCH (the series' palm-out, RSQ Gestures' PalmOut)
	bool PalmOut() { Vector3 a = OffAim(); return a.z >= sin(LIGHT_PITCH); }
	Actor LightningAim()
	{
		// the palm's line: from the eyes through the hand (a palm held up at a monster points the controller at the sky)
		Vector3 hp = OffPos();
		Vector3 eye = (owner.pos.xy, owner.player ? owner.player.viewz : owner.pos.z + 41.0);
		Vector3 aim = hp - eye;
		aim = aim.Length() > 0.01 ? aim.Unit() : ViewFwd();
		double range = clamp(1024.0 /* fixed: was ubqs_grip_range, never a setting */, 128.0, 1536.0);
		double best = clamp(12.0 /* fixed: was ubqs_grip_cone, never a setting */, 1.0, 60.0);
		Actor pick = null;
		let it = BlockThingsIterator.CreateFromPos(hp.x, hp.y, hp.z - range, range * 2.0, range, false);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || !mo.bIsMonster || !mo.bShootable || mo.health <= 0 || mo.bFriendly) continue;
			Vector3 to = level.Vec3Diff(hp, (mo.pos.xy, mo.pos.z + mo.height * 0.5));
			double dist = to.Length();
			if (dist < 1 || dist > range) continue;
			double off = acos(clamp((to / dist) dot aim, -1.0, 1.0));
			if (off >= best || !owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			best = off;
			pick = mo;
		}
		return pick;
	}
	void StartLightning(Actor t)
	{
		lightTarget = t;
		lightLv = uLight;
		lightUntil = level.maptime + LIGHT_TICS;
		lightCharge = 0;
		owner.A_StartSound("ubqs/lightning", 23, CHANF_LOOPING, 0.9);
		Buzz();
		UBQS_Upg.Touch("force.lightning", owner, t);
	}
	// FORCE LIGHTNING: for LIGHT_TICS the bolt pours from the Force hand into its target and on to the nearest
	// others (ForceLightning.targets in all, each within LIGHT_CHAIN of the last), ForceLightning.damage a tic each,
	// paid to the saber this item's master is. Drawn as a beam with jittered blue-white particles round it.
	void LightningTick()
	{
		// 2026-12-12 code read: a target DESTROYED rather than killed (A_Remove, a corpse-deleting mod) nulls the pointer
		// with nothing ended -- the loop kept crackling and the beams stood frozen. A null target with beams up ends too.
		if (!lightTarget) { if (lightBeams.Size() > 0) EndLightning(); return; }
		if (level.maptime >= lightUntil || lightTarget.health <= 0 || !owner)
		{
			EndLightning();
			return;
		}
		int dmg = int(UBQS_Upg.Num("ForceLightning.damage", lightLv, 8));
		int n = int(UBQS_Upg.Num("ForceLightning.targets", lightLv, 2));
		Array<Actor> chain;
		chain.Push(lightTarget);
		while (chain.Size() < n)
		{
			Actor last = chain[chain.Size() - 1], best = null;
			double bd = LIGHT_CHAIN;
			let it = BlockThingsIterator.Create(last, LIGHT_CHAIN);
			while (it.Next())
			{
				Actor mo = it.thing;
				if (!mo || mo == owner || !mo.bIsMonster || !mo.bShootable || mo.health <= 0 || mo.bFriendly) continue;
				if (chain.Find(mo) < chain.Size()) continue;
				double d = last.Distance3D(mo);
				if (d < bd) { bd = d; best = mo; }
			}
			if (!best) break;
			chain.Push(best);
		}
		Vector3 from = OffPos();
		for (int i = 0; i < chain.Size(); i++)
		{
			Actor c = chain[i];
			if (!c) continue;
			Vector3 to = (c.pos.xy, c.pos.z + c.height * 0.6);
			Bolt(i, from, to);
			Arc(from, to);
			from = to;
			UBQS_Upg.Touch("force.lightning", owner, c);						// RSQ Score (11-03): every struck monster, before the blow (the first alone was tagged, at the start)
			c.DamageMobj(self, owner, dmg, 'Saber', DMG_THRUSTLESS);
		}
		KillBeams(chain.Size());   // a hop that fell off the chain takes its beam with it
	}

	// THE BOLT'S BEAM for hop i, from a to b (UBQS_LightningBeam): placed at a, laid along its UP axis toward a far end
	// that wanders up to BOLT_WRITHE each tic, rolled at random, a width and an alpha that flicker.
	const BOLT_L = 256.0;        // the mesh's authored length (Distance Grab's tools/gen_cone.py BEAM_L)
	const BOLT_WRITHE = 6.0;
	void Bolt(int i, Vector3 a, Vector3 b)
	{
		if (IV("ubqs_lightning_beam", 1) == 0) return;
		while (lightBeams.Size() <= i) lightBeams.Push(null);
		let bm = lightBeams[i];
		if (!bm)
		{
			bm = Actor.Spawn("UBQS_LightningBeam", a, NO_REPLACE);
			lightBeams[i] = bm;
			if (!bm) return;
		}
		Vector3 end = b + (frandom[UBQSFx](-BOLT_WRITHE, BOLT_WRITHE), frandom[UBQSFx](-BOLT_WRITHE, BOLT_WRITHE), frandom[UBQSFx](-BOLT_WRITHE, BOLT_WRITHE));
		Vector3 d = level.Vec3Diff(a, end);
		double len = d.Length();
		if (len < 2) { bm.bInvisible = true; return; }
		bm.bInvisible = false;
		bm.SetOrigin(a, false);
		bm.Angle = VectorAngle(d.x, d.y);
		bm.Pitch = -atan2(d.z, d.xy.Length()) + 90;   // the mesh lies along its UP axis (Distance Grab's beam does the same)
		bm.Roll = frandom[UBQSFx](0, 360);
		bm.Scale = (frandom[UBQSFx](0.45, 0.75), len / BOLT_L);
		bm.Alpha = frandom[UBQSFx](0.55, 0.95);
	}
	void KillBeams(int keep = 0)
	{
		for (int k = lightBeams.Size() - 1; k >= keep; k--)
		{
			if (lightBeams[k]) lightBeams[k].Destroy();
			lightBeams.Delete(k);
		}
	}
	override void OnDestroy()
	{
		KillBeams();
		Super.OnDestroy();
	}
	void Arc(Vector3 a, Vector3 b)
	{
		Vector3 d = level.Vec3Diff(a, b);
		double l = d.Length();
		// with the beam on (ubqs_lightning_beam), the crackle is sparser and bigger: sparks on a bolt, not the bolt itself
		bool beam = IV("ubqs_lightning_beam", 1) != 0;
		int steps = beam ? clamp(int(l / 24.0), 2, 16) : clamp(int(l / 10.0), 3, 40);
		double size = beam ? 5.0 : 3.0;
		for (int s = 0; s <= steps; s++)
		{
			Vector3 p = a + d * (double(s) / steps) + (frandom[UBQSFx](-4, 4), frandom[UBQSFx](-4, 4), frandom[UBQSFx](-4, 4));
			owner.A_SpawnParticle((s % 3) == 0 ? 0xFFFFFF : 0x9FCBFF, SPF_FULLBRIGHT, 3, size, 0, p.x - owner.pos.x, p.y - owner.pos.y, p.z - owner.pos.z);
		}
	}

	// A FORCE POWER'S STRENGTH BY ITS LEVEL (Gun Bonsai VR; owner, 11-03: "0 until learned, then 40%, then 70%, 100%,
	// 130%"). Without the patch every power is the saber's own full strength. Under it an unlearned power is OFF
	// (Learned() below), unless rsq_force_start is raised above 0 on its Tuning page; level 1 is 40% of the saber's
	// own, level 3 is the saber's own, level 4 is past it.
	double FScale(int lv)
	{
		if (!uLoaded) return 1.0;
		return lv <= 0 ? uStart : 0.4 + 0.3 * (lv - 1);
	}
	// whether a Force power does anything at all: always without the patch; under it, once its node is learned
	// (or rsq_force_start is above 0). An unlearned power's gesture plays the "off" click and nothing else.
	bool Learned(int lv) { return !uLoaded || lv > 0 || uStart > 0.0; }
	void Unlearned() { owner.A_StartSound(UBQS_Font.Off(), CHAN_AUTO, 0, 0.25); }
	double GripMass()
	{
		double m = 600.0 /* fixed: was ubqs_grip_mass, never a setting */;
		if (uLoaded && uChoke <= 0) m *= 0.5;
		return m;
	}
	private bool Grippable(Actor mo, double maxMass, bool boss)
	{
		if (!mo || mo == owner || !mo.bIsMonster || !mo.bShootable || mo.health <= 0 || mo.bFriendly || (mo.bBoss && !boss)) return false;
		return mo.Mass <= maxMass && !mo.bDontThrust;
	}
	// FORCE CHOKE 3+: the ones standing nearest the first are taken with it
	private void GripExtras(Actor first, int n)
	{
		extraGrip.Clear();
		extraNoGrav.Clear();
		double maxMass = GripMass();
		bool boss = 0 /* fixed: was ubqs_grip_boss, never a setting */ != 0;
		let it = BlockThingsIterator.Create(first, 160.0);
		while (it.Next() && extraGrip.Size() < n)
		{
			Actor mo = it.thing;
			if (mo == first || !Grippable(mo, maxMass, boss)) continue;
			if (first.Distance3D(mo) > 160.0 || !owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			extraGrip.Push(mo);
			extraNoGrav.Push(mo.bNoGravity ? 1 : 0);
			mo.bNoGravity = true;
			if (gripPain) { State ps = mo.FindState("Pain"); if (ps) mo.SetState(ps); }
			UBQS_FX.Fx(mo.pos + (0, 0, mo.height * 0.55), 'UXFL', 13, 1, 0.18 + mo.radius * 0.004, 0.9, 0xCFE4FF, 1.04);
		}
	}
	// they hang in a fan round the first, and choke with it
	private void ExtrasTick(Vector3 want, int dmg)
	{
		for (int k = extraGrip.Size() - 1; k >= 0; k--)
		{
			let e = extraGrip[k];
			if (!e || e.health <= 0) { extraGrip.Delete(k); extraNoGrav.Delete(k); continue; }
			// the same check as the first (GripTick): no longer one it could take -> let go of it
			if (!Grippable(e, GripMass(), 0 /* fixed: was ubqs_grip_boss, never a setting */ != 0))
			{
				e.bNoGravity = extraNoGrav[k] != 0;
				if (e.tics > 1) e.tics = 1;
				extraGrip.Delete(k); extraNoGrav.Delete(k);
				continue;
			}
			double a = (k + 1) * 75.0 * ((k % 2) ? -1 : 1);
			Vector3 side = (cos(owner.angle + 90 + a * 0.3), sin(owner.angle + 90 + a * 0.3), 0) * (40.0 + 20.0 * k);
			Vector3 dv = level.Vec3Diff(e.pos, want + side * ((k % 2) ? -1 : 1));
			Vector3 v = dv * 0.25;
			if (v.Length() > 14.0) v = v.Unit() * 14.0;
			e.vel = v;
			if (e.tics >= 0 && e.tics < 2) e.tics = 2;
			if (dmg > 0) e.DamageMobj(self, owner, dmg, 'Force', DMG_NO_PAIN | DMG_THRUSTLESS);
		}
	}
	// CHAIN CHOKE: the grip killed -- it jumps to the nearest one it can take, while the hand holds
	private void ChainGrip()
	{
		if (uChain <= 0 || !owner) return;
		double r = 256.0 + 64.0 * uChain;
		double maxMass = GripMass();
		bool boss = 0 /* fixed: was ubqs_grip_boss, never a setting */ != 0;
		Actor best = null;
		double bd = r;
		let it = BlockThingsIterator.CreateFromPos(gripLast.x, gripLast.y, gripLast.z - r, r * 2.0, r, false);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!Grippable(mo, maxMass, boss)) continue;
			double d = level.Vec3Diff(gripLast, mo.pos + (0, 0, mo.height * 0.5)).Length();
			if (d >= bd || !owner.CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			bd = d;
			best = mo;
		}
		if (!best) return;
		// the arc jumps from the dead one to the next
		for (int s = 1; s <= 4; s++)
			UBQS_FX.Fx(gripLast + level.Vec3Diff(gripLast, best.pos + (0, 0, best.height * 0.5)) * (s / 5.0), 'UXFL', 13, 1, 0.09, 0.6, 0xCFE4FF, 1.0);
		StartGrip(best);
	}
	// FORCE PUSH 3+: the shove is a shockwave all round you as well
	private void Shockwave(double pwr, double pdmg)
	{
		double r = 128.0 + 32.0 * (uPush - 3);
		UBQS_FX.Fx(owner.pos + (0, 0, 6), 'UXRG', 17, 1, r / 150.0, 0.75, 0xB8D8FF, 1.06);
		let it = BlockThingsIterator.Create(owner, r);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || !mo.bShootable || mo.health <= 0 || mo.bDontThrust || (mo.player && !deathmatch) || (mo.bFriendly && owner.player)) continue;
			if (mo is "UBQS_Thrown" || mo is "UBQS_Remote") continue;
			Vector2 away = mo.pos.xy - owner.pos.xy;
			double d = away.Length();
			if (d > r + mo.radius || d < 0.01) continue;
			away /= d;
			double f = clamp(1600.0 / max(mo.Mass, 50), 2.0, 20.0) * pwr * (1.0 - 0.5 * d / r);
			if (mo.Mass < 0x7FFFFFFF) mo.vel += (away.x * f, away.y * f, f * 0.35);
			mo.DamageMobj(self, owner, int(pdmg), 'Saber', DMG_THRUSTLESS);
		}
	}
	// FORCE JUMP 2+: landing from a Force jump throws everything round you
	private void LandSlam()
	{
		double r = 96.0 + 32.0 * (uJump - 2);
		int dmg = int((8.0 + 2.0 * abs(slamFall)) * (uJump - 1));
		owner.A_StartSound("ubqs/push", CHAN_AUTO, 0, 0.9 * 1.0 /* fixed: was ubqs_vol_force, never a setting */, ATTN_NORM, 0.7);
		UBQS_FX.Fx(owner.pos + (0, 0, 4), 'UXRG', 17, 1, r / 150.0, 0.8, 0xB8D8FF, 1.06);
		let it = BlockThingsIterator.Create(owner, r);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == owner || !mo.bShootable || mo.health <= 0 || (mo.player && !deathmatch) || (mo.bFriendly && owner.player)) continue;
			Vector2 away = mo.pos.xy - owner.pos.xy;
			double d = away.Length();
			if (d > r + mo.radius || abs(mo.pos.z - owner.pos.z) > 64.0) continue;
			if (d > 0.01) away /= d; else away = (cos(owner.angle), sin(owner.angle));
			if (!mo.bDontThrust && mo.Mass < 0x7FFFFFFF)
			{
				double f = clamp(1600.0 / max(mo.Mass, 50), 2.0, 18.0);
				mo.vel += (away.x * f, away.y * f, f * 0.5);
			}
			mo.DamageMobj(self, owner, dmg, 'Force', DMG_THRUSTLESS);
		}
		Buzz();
	}
	// THE YANK TAKES SOMETHING (Force Pull 3+). What a disarmed monster would drop when it dies -- its
	// own DropItem, the likeliest entry (Brutal Doom's zombieman: RifleDrop; vanilla's: Clip) -- leaves
	// its hands now and is lobbed at yours. Once per monster. Spawned with replacement, so a base game's
	// own swaps and Slappers Only (no gun pickups) apply as to any drop. Its death drop is then not dropped
	// a second time (UpgTicks).
	void Yank(Actor mo, Vector3 hp)
	{
		if (!mo || !UBQS_Memory.Yank(mo)) return;
		DropItem best = null;
		for (DropItem di = mo.GetDropItems(); di; di = di.Next)
		{
			if (di.Name == 'None' || di.Name == '') continue;
			Class<Actor> c = di.Name;
			if (!c) continue;
			if (!best || di.Probability > best.Probability) best = di;
		}
		if (!best) return;
		Class<Actor> bc = best.Name;
		let it = Actor.Spawn(bc, mo.pos + (0, 0, mo.height * 0.6), ALLOW_REPLACE);
		if (!it) return;
		UBQS_Memory.Took(mo, bc, it);	// 2026-12-12 code read: what was taken, so only that is kept from its death drop
		Vector3 to = level.Vec3Diff(it.pos, hp);
		double dist = max(to.Length(), 1.0);
		// a lob that lands at the hand in about 20 tics (gravity 1 unit/tic^2 at Doom's default)
		double tt = clamp(dist / 14.0, 8.0, 24.0);
		it.vel = (to.x / tt, to.y / tt, to.z / tt + 0.5 * tt * it.GetGravity());
		if (0.0 /* fixed: was ubqs_debug, never a setting */ != 0) Console.Printf("ubqs: pull yanked %s from %s", it.GetClassName(), mo.GetClassName());
	}

	// the pulled-and-stunned and the disarmed, each tic
	private void UpgTicks()
	{
		int now = level.maptime;
		for (int k = stunMo.Size() - 1; k >= 0; k--)
		{
			let mo = stunMo[k];
			if (!mo || mo.health <= 0 || now > stunUntil[k]) { stunMo.Delete(k); stunUntil.Delete(k); continue; }
			if (owner.Distance3D(mo) > owner.radius + mo.radius + 48.0) continue;
			// ARRIVED: it reels where it lands
			int tt = 17 + 9 * uPull;
			State ps = mo.FindState("Pain");
			if (ps) mo.SetState(ps);
			if (mo.tics >= 0 && mo.tics < tt) mo.tics = tt;
			mo.vel.xy *= 0.3;
			UBQS_FX.Fx(mo.pos + (0, 0, mo.height * 0.8), 'UXFL', 13, 1, 0.12, 0.7, 0xBFE0FF, 1.02);
			stunMo.Delete(k); stunUntil.Delete(k);
		}
		for (int k = disarmMo.Size() - 1; k >= 0; k--)
		{
			let mo = disarmMo[k];
			if (!mo || mo.health <= 0 || now > disarmUntil[k]) { disarmMo.Delete(k); disarmUntil.Delete(k); continue; }
			State m = mo.FindState("Missile");
			if (m && mo.InStateSequence(mo.CurState, m)) { State see = mo.FindState("See"); if (see) mo.SetState(see); }
		}
	}

	override void DetachFromOwner()
	{
		if (gripped) EndGrip(false);
		if (aimGlow) { aimGlow.Destroy(); aimGlow = null; }
		EndLightning();   // 2026-12-12 code read: the loop on channel 23 and the beams went on without the hand
		Super.DetachFromOwner();
	}
	// 2026-12-12 code read: THE FORCE TRAVELS WITH YOU, ITS level.maptime STAMPS DID NOT MAKE SENSE ON THE NEXT MAP.
	// pushReady and lastScan kept the last map's clock while the new one started at 0: Push and Pull only clicked
	// "off" and the Grip never scanned, for as long as you had been on the last map. Reset on travel, and whenever the
	// clock is seen to run backwards (a stamp ahead of now) by any other way. The actors in these lists stayed on the
	// old map.
	private int stampSeen;
	private void ResetStamps()
	{
		pushReady = 0; lastScan = 0; aimTic = 0; gripSince = 0; upgTic = 0;
		armed = false; fired = false; armTics = 0;
		if (gripped) EndGrip(false);	// (after a travel the old map's actors read null: nothing to end)
		if (aimGlow) aimGlow.Destroy();
		gripped = null; aimedAt = null; aimGlow = null; slamMo = null; slamTics = 0;
		extraGrip.Clear(); extraNoGrav.Clear();
		pulled.Clear(); pulledUntil.Clear(); stunMo.Clear(); stunUntil.Clear(); disarmMo.Clear(); disarmUntil.Clear();
		lightAim = null; lightCharge = 0;
		EndLightning();
		stampSeen = level.maptime;
	}
	override void Travelled()
	{
		ResetStamps();
		Super.Travelled();
	}
	// FORCE LIGHTNING ENDS HERE, whatever ended it (2026-12-12 code read: a target destroyed rather than killed, the
	// player's death and the Force switched off all left the loop playing and the beams hanging in the air)
	void EndLightning()
	{
		lightTarget = null;
		lightUntil = 0;
		if (owner) owner.A_StopSound(23);
		KillBeams();
	}
}

// WHAT YOU HOLD IN THE GRIP (the owner, 10-01: "a way to tell what i'm currently choking or grabbing ...
// breathe a different tint on and off slowly"). The engine has no tint for a sprite, so this is a twin: the
// gripped thing's own sprite and frame, laid over it a hair toward you, drawn as a Force-blue silhouette whose
// glow breathes in and out about once every two seconds.
class UBQS_GripGlow : Actor
{
	Default
	{
		RenderStyle "AddStencil";
		Alpha 0.0;
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+DONTSPLASH
		+NOTELEPORT
		+BRIGHT
	}
	bool aim;   // the "could" outline (AimTick), not a held grip

	// THE LOOK, could or have, t tics in: brightness, colour, size over the host. A held grip breathes
	// 0.15..0.50 once every 60 tics in Force blue; the aim outline is warm and at 0.55 of that.
	static double, int, double Look(bool aim, int t)
	{
		double a = 0.15 + 0.35 * (0.5 - 0.5 * cos(t * 6.0));
		return aim ? a * 0.55 : a, aim ? 0xFFC860 : 0x5AA0FF, 1.0;
	}

	void Follow(Actor mo, Actor viewer, int t)
	{
		if (!mo) return;
		Vector3 at = mo.pos;
		if (viewer)
		{
			Vector2 to = level.Vec2Diff(mo.pos.xy, viewer.pos.xy);
			if (to.Length() > 1.0) at.xy += to.Unit() * 1.5;
		}
		Prev = pos;                    // it has no Tick of its own: it slides from last tic's spot, like its host
		SetOrigin(at, true);
		sprite = mo.sprite;
		frame = mo.frame;
		angle = mo.angle;
		bXFlip = mo.bXFlip;
		bYFlip = mo.bYFlip;
		SpriteOffset = mo.SpriteOffset;
		double a, k; int c;
		[a, c, k] = Look(aim, t);
		alpha = a;
		scale = mo.scale * k;
		SetShade(c);
	}
	override void Tick()
	{
		// held up by its Force item; it does nothing of its own
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

// THE BARE FORCE HAND: with no off-hand saber (Second Saber Off, or holstered), the off hand holds nothing but the Force.
// Its trigger and its alt are both the Force's gestures (UBQS_Force reads them).
class UBQS_ForceHand : Weapon
{
	mixin UBQS_CarryArms;
	Default
	{
		+WEAPON.OFFHANDWEAPON
		+WEAPON.NOALERT
		+WEAPON.AMMO_OPTIONAL
		+WEAPON.NOAUTOFIRE
		+WEAPON.CHEATNOTWEAPON
		Weapon.SelectionOrder 9000;
		Tag "The Force";
		Inventory.Icon "WRIFORCE";   // drawn for the series (RSQ Wheel's sources/icons/gen_item_icons.py; owner 2026-11-05)
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	// WHICH MESH (ubqs_fhand_mesh, the owner 11-03): 0 Our Hand, BD22 VR's FBX hand in its magazine hold (sprite
	// UBFG), ONE pose that never changes whatever the Force does; 1 Original, Ermac's hand (sprite UBFH).
	// Each mesh has its OWN state chain, and a chain never hands over to the other sprite mid-state: a psprite
	// model is interpolated toward its NEXT state's sprite, and Our Hand (model slot 7) next to Ermac's (slot
	// 0) drew nothing at all while the Force was up (rig, 11-03: the hand vanished the tic alt went down when
	// the sprite was swapped on the psprite instead).
	Select:
		UBFH A 0 A_UBFHPick("SelectFG");
	SelectOrig:
		UBFH A 1 A_Raise(20);
		Loop;
	SelectFG:
		UBFG A 1 A_Raise(20);
		Loop;
	Deselect:
		UBFH A 0 A_UBFHPick("DeselectFG");
	DeselectOrig:
		UBFH A 1 A_Lower(20);
		Loop;
	DeselectFG:
		UBFG A 1 A_Lower(20);
		Loop;
	Ready:
		UBFH A 0 A_UBFHPick("ReadyFG");
	ReadyOrig:
		UBFH A 1 A_UBFHReady();
		Loop;
	ReadyFG:
		UBFG A 1 A_UBFHReadyFG();
		Loop;
	Fire:
	AltFire:
		UBFH A 0 A_UBFHPick("FireFG");
		UBFH C 4 A_UBFHReady(false);
		Goto ReadyOrig;
	FireFG:
		UBFG A 4;
		Goto ReadyFG;
	}
	// (RS Engine's own body worn: always Our Hand. The engine knows where that one's fingers are and puts the body's there; Ermac's it does not know, and there would be two hands)
	static bool Original(Actor a) { return UBQS_Data.I(a, "ubqs_fhand_mesh", 0) == 1 && !UBQS_SaberBase.EngineBody(a.player); }
	action State A_UBFHPick(StateLabel fg)
	{
		return UBQS_ForceHand.Original(self) ? null : ResolveState(fg);
	}
	// OUR HAND: ready, and nothing else -- no frame changes
	action State A_UBFHReadyFG()
	{
		if (UBQS_ForceHand.Original(self)) return ResolveState("ReadyOrig");
		A_WeaponReady();
		return null;
	}
	// ERMAC'S HAND (Rusted Legacy -- the owner, 10-01): relaxed at rest, OPEN while you reach with the Force,
	// a clenched FIST while you hold something in a grip
	action State A_UBFHReady(bool ready = true)
	{
		if (ready && !UBQS_ForceHand.Original(self)) return ResolveState("ReadyFG");
		if (ready) A_WeaponReady();
		let f = UBQS_Force(FindInventory("UBQS_Force"));
		let psp = player.FindPSprite(PSP_OFFHANDWEAPON);
		if (!psp) return null;
		psp.Frame = (f && f.gripped) ? 1 : ((f && f.armed) || !ready ? 2 : 0);
		return null;
	}
}
