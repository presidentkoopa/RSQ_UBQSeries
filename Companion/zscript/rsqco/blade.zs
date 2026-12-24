// RSQ Companion: HIS BLADE (work order G4; owner 2026-12-23 14:52: "What about slashing and whip cracking? Or melee").
// NOT TESTED, NOT COMPILED (his rule of 14:18: code only, checks when he says).
//
// ONLY WHILE YOUR OWN SABER IS OUT: THE OWNER'S WORD (2026-12-24 02:02, asked who strikes first up close: "Butt and fist
// first", the choice that read "the blade only comes out when you have yours out"). With an RSQ Saber in either of your
// hands (a weapon of RSQ Saber's own base class, UBQS_SaberBase, asked by name) his blade has the close monster as below.
// With yours put away it is his gun's butt, his fist and his boot (melee.zs), which then come first by themselves.
// WITH RSQ SABER LOADED, a monster that has reached him is CUT: a saber lights in his LEFT hand, his right keeping the gun,
// he cuts with a filmed move, and it goes out when his arm is back. Two cuts, both from the Carnegie Mellon database's
// swordplay, in his table of moves (tools/mocap/clips.txt): "slash" (02_08, a one-handed cut, mirrored to his left arm) and,
// every third cut at the same monster, "cut" (02_07, a downward cut with a step in; the filmed man had both hands on the
// sword, he has his left). THE DOWNWARD CUT IS DROPPED: THE OWNER'S WORD (2026-12-24 02:02, asked about the cut that
// turns his back to the monster: "Drop it"). Every cut is the slash; the "cut" clip stays in his table, unused. THE CUT LANDS ON THE TIC THE FILMED HAND WAS FASTEST. He stands for the length of the move and
// does not fire in it. Without captured moves (the setting off, or no such move in the table) he has no blade: there would
// be no arm to carry it.
//
// WHAT IS RSQ SABER'S (read 2026-12-23: QuestSaber/zscript/ubqs_thrown.zs, ubqs_blade.zs CutLine, ubqs_saber.zs FullLen, its
// MODELDEF, SNDINFO and CVARINFO; nothing of it is changed and nothing of it is copied into this pack):
//   the saber       its own world model of a lit saber, the thrown saber's (MODELDEF "Model UBQS_Thrown": the saber's md3 on
//                   its frame 19, "flat and lit (in the air)", with USEACTORPITCH and USEACTORROLL). His blade is an actor of
//                   his own that takes that look whole with A_ChangeModel('UBQS_Thrown') (the engine draws an actor with
//                   another class's MODELDEF: RSQ_EngineSurvey QZD_17.3/surveys/12_MODEL_LOOKS.md), on RSQ Saber's own
//                   sprite name for the cyan single blade, UCST. The blade runs along the actor's facing and pitch
//                   (ubqs_thrown.zs BladeVec).
//   its length      26 units, RSQ Saber's size 1.00 ("26.0 * UBQS_Data.Size", FullLen). MEASURED FROM ITS MD3 (this lane,
//                   2026-12-23): on frame 19 the hilt is 8 model units either side of the origin and the blade runs from 8
//                   to 59, which at the block's Scale 0.804 is 41.0 units of blade; his actor's Scale is 26 / 41. The origin
//                   is the middle of the hilt, which is where his hand holds it.
//   the cut         its damage is RSQ Saber's own setting, ubqs_damage (30), as a swing of ordinary speed does it (CutLine:
//                   times 1.0 at 20 units a tic), of damage type Saber, without thrust (DMG_THRUSTLESS), as its own is.
//   the sounds      ubqs/on, ubqs/swing, ubqs/hit (ubqs/wall on what does not bleed), ubqs/off
// WHAT IS THIS LANE'S OWN AND NOT YET TRIED: the reach, the pace of the moves, the tics between cuts, "every third", that a
// slash also cuts whatever else is within reach and 50 degrees of his front, the blade's colour (cyan: the nearest of RSQ
// Saber's eight to his own colour, and not one of your two), and HOW THE BLADE SITS IN HIS HAND: the table of moves has
// where the filmed wrist was and not how it was turned, so the blade is drawn along his forearm's line lifted SB_LIFT
// degrees toward up. That last one is a guess to be judged by eye.
// NOT DONE: no light from the blade, no hum, no scorch marks, no throw. Turning shots back with it is bat.zs.
//
// HIS RULES HOLD: your monster and a boss are left on one point of health (rule 3); with Credit on the kill is yours.
// BRANCHES companion-melee AND companion-rifle-butt strike at the same moment. When they are merged one has to go first:
// see notes/TO_TEST.md.

class RSQCO_Blade : Actor
{
	Actor boss;
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+NOTELEPORT
		+INTERPOLATEANGLES
		RenderStyle "Normal";
	}
	States
	{
	Spawn:
		UCST A -1;      // RSQ Saber's own sprite name for the cyan single blade in the air: its MODELDEF's frames are on it
		Stop;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_ChangeModel('UBQS_Thrown');
	}
	override void Tick()
	{
		if (boss == null) { Destroy(); return; }
		Super.Tick();
	}
}

extend class RSQCO_Marine
{
	const SB_REACH = 34.0;          // units between his edge and the monster's at which he starts a cut
	const SB_LAND = 44.0;           // ...and at which it still lands when the blade gets there
	const SB_EVERY = 24;            // tics from one cut landing to the next starting
	const SB_RATE = 1.5;            // the filmed moves are played this many times as fast (as his throw is)
	const SB_SLASH_AT = 23.0;       // the slash's tic on which the filmed hand was fastest (clips.txt: tic 23 of 45)
	const SB_CUT_AT = 20.0;         // the downward cut's (clips.txt: tic 20 of 42)
	const SB_LONGEST = 34;          // tics: the blade is out no longer than this for one cut
	const SB_THIRD = 3;             // every this-many-th cut at the same monster is the downward one
	const SB_ARC = 50.0;            // degrees either side of his front that a slash cuts
	const SB_LIFT = 40.0;           // degrees the blade is lifted from his forearm's line
	const SB_LEN = 26.0;            // units of blade: RSQ Saber's size 1.00
	const SB_MODEL = 41.0;          // units of blade the model has at Scale 1 (measured: see above)

	const SB_NONE = 0;
	const SB_SLASH = 1;
	const SB_CUT = 2;
	int sbMove;                     // the cut on its way: one of the three above
	int sbTic;                      // no new cut before this tic
	int sbEnd;                      // the blade is put out after this tic whatever the move says
	bool sbOut;                     // the blade is out (lit and drawn)
	bool sbSwung;                   // its swing has been heard
	Actor sbAt;                     // at what
	int sbRow;                      // cuts at sbAt, one after another
	RSQCO_Blade sbProp;
	int nSlash, nChop;
	transient CVar cvBlade, cvSaberDmg;

	bool BladeOn()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_SABER] || leader == null) return false;
		if (cvBlade == null) cvBlade = CVar.FindCVar("rsqco_blade");
		if (cvBlade != null && !cvBlade.GetBool()) return false;
		if (svOn) return false;                 // (a duel of sabers: saberduel.zs has his blade)
		return sbOut || YourSaberOut();         // (a cut that has begun is finished, whatever you do with yours)
	}

	// is this one of RSQ Saber's own sabers? (its classes are asked by name: the pack may not be there)
	bool IsSaber(Weapon w)
	{
		if (w == null) return false;
		class<Object> c = w.GetClass();
		while (c != null)
		{
			if (c.GetClassName() == 'UBQS_SaberBase') return true;
			c = c.GetParentClass();
		}
		return false;
	}

	// have you a saber in a hand?
	bool YourSaberOut()
	{
		if (leader == null || leader.player == null) return false;
		return IsSaber(leader.player.ReadyWeapon) || IsSaber(leader.player.OffhandWeapon);
	}

	// is it near enough, and level enough with him, to be cut?
	bool BladeNear(Actor v, double within)
	{
		return v != null && Hostile(v) && Distance2D(v) < radius + v.radius + within && abs(v.pos.z - pos.z) < height;
	}

	// his arm is in a move of this file's
	String sbClip;                  // the move that carries it
	bool BladeMoving() { return body != null && body.ArmIn(sbClip); }

	// one monster cut. True if it died of it.
	bool BladeCutOne(Actor v, int dmg0, Actor by)
	{
		double yaw = AngleTo(v);
		int dmg = dmg0;
		if ((v.bBoss || HisLately(v)) && dmg >= v.health) dmg = max(v.health - 1, 0);       // rule 3
		Sound snd = "ubqs/hit";
		if (v.bNoBlood) snd = "ubqs/wall";
		else v.SpawnBlood(v.pos + (0, 0, v.height * 0.6), yaw, max(dmg, 1));
		A_StartSound(snd, CHAN_WEAPON, CHANF_OVERLAP);
		if (dmg > 0) v.DamageMobj(self, by, dmg, 'Saber', DMG_THRUSTLESS, yaw);
		if (v == null || v.health <= 0) { nKills++; return true; }
		return false;
	}

	void BladeLand()
	{
		int now = level.maptime;
		int cut = sbMove;
		sbMove = SB_NONE;
		sbTic = now + SB_EVERY;
		Actor v = sbAt;
		if (cvSaberDmg == null) cvSaberDmg = CVar.FindCVar("ubqs_damage");
		int dmg0 = int(cvSaberDmg != null ? cvSaberDmg.GetFloat() : 30.0);                  // RSQ Saber's own cut
		LevelClaim(Gun());          // (the blow is the gun's in his hands, for its level: levels.zs)
		if (cvCredit == null) cvCredit = CVar.FindCVar("rsqco_credit");
		Actor by = (cvCredit == null || cvCredit.GetBool()) ? Actor(leader) : Actor(self);
		int hits = 0;
		// a slash is an arc: whatever else stands in it is cut too (found first, cut after: a cut can end what the search is on)
		Array<Actor> also;
		if (cut == SB_SLASH)
		{
			BlockThingsIterator it = BlockThingsIterator.Create(self, radius + SB_LAND + 64.0);
			while (it.Next())
			{
				Actor mo = it.thing;
				if (mo == null || mo == v || !BladeNear(mo, SB_LAND)) continue;
				if (abs(DeltaAngle(angle, AngleTo(mo))) > SB_ARC || !CheckSight(mo)) continue;
				also.Push(mo);
			}
		}
		if (BladeNear(v, SB_LAND))
		{
			hits++;
			sbRow++;
			if (BladeCutOne(v, dmg0, by)) sbRow = 0;
		}
		for (int i = 0; i < also.Size(); i++) if (also[i] != null && Hostile(also[i])) { hits++; BladeCutOne(also[i], dmg0, by); }
		if (cut == SB_CUT) nChop++; else nSlash++;
		Say(String.Format("BLADE %s cut %d for %d each", cut == SB_CUT ? "downward" : "slash", hits, dmg0));
	}

	void BladeBegin(Actor v)
	{
		int now = level.maptime;
		if (v != sbAt) { sbAt = v; sbRow = 0; }
		int cut = SB_SLASH;                     // (the downward one, every SB_THIRD-th, is dropped: the owner, 2026-12-24)
		sbClip = cut == SB_CUT ? "cut" : "slash";
		if (!body.DoArm(sbClip, AngleTo(v), SB_RATE))
		{
			sbTic = now + 35;                                                   // no such move: no blade. Ask again in a second.
			return;
		}
		sbMove = cut;
		sbEnd = now + SB_LONGEST;
		sbOut = true;
		sbSwung = false;
		A_StartSound("ubqs/on", CHAN_AUTO);
	}

	// Called once a tic after Fight(), which has chosen his foe and turned his aim. True while he is in a cut: the caller
	// leaves him where he stands.
	bool BladeTick()
	{
		int now = level.maptime;
		if (sbMove != SB_NONE)
		{
			// ---- a cut is on its way
			if (now > sbEnd || !BladeMoving())
			{
				// too long, or something else took his body (a dive): no cut
				sbMove = SB_NONE; sbTic = now + 10;
				return false;
			}
			vel.xy = (0, 0);
			if (sbAt != null)
			{
				wantYaw = AngleTo(sbAt);
				angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			}
			nextShot = max(nextShot, now + 2);                                  // no shot while his blade is out
			double landAt = sbMove == SB_CUT ? SB_CUT_AT : SB_SLASH_AT;
			if (!sbSwung && body.ShotAt() >= landAt * 0.5) { sbSwung = true; A_StartSound("ubqs/swing", CHAN_AUTO); }
			if (body.ShotAt() >= landAt) BladeLand();
			return true;
		}
		if (sbOut)
		{
			// ---- it has landed: he stands until the filmed move has brought his arm back (BladePose puts the blade out)
			if (BladeMoving() && now <= sbEnd) { vel.xy = (0, 0); nextShot = max(nextShot, now + 2); return true; }
		}

		// ---- a new one?
		if (now < sbTic || !BladeOn() || foe == null || !OnFloor() || body == null || body.shotOn) return false;
		if (Gun().shot == RSQCO_Gun.S_MELEE) return false;                      // a saw in both his hands
		if (!BladeNear(foe, SB_REACH) || !CheckSight(foe)) return false;
		if (abs(DeltaAngle(aimYaw, AngleTo(foe))) > 40.0) return false;         // his aim has not come round to it yet
		BladeBegin(foe);
		if (sbMove == SB_NONE) return false;
		vel.xy = (0, 0);
		return true;
	}

	// Every tic, after his body is posed (marine.zs Wear): the blade in his left hand, or put out.
	void BladePose()
	{
		if (svOn && body != null && body.svHas) { SvAfter(); return; }           // a duel of sabers has it (saberduel.zs)
		int now = level.maptime;
		if (sbOut && (!BladeMoving() || now > sbEnd || !BladeOn()))
		{
			// his arm is back, or the move was cut short: out it goes
			sbOut = false;
			sbMove = SB_NONE;
			A_StartSound("ubqs/off", CHAN_AUTO);
		}
		Actor h = null, e = null;
		if (body != null) { h = body.part[RSQCO_Body.P_HAND_L]; e = body.part[RSQCO_Body.P_FARM_L]; }
		if (!sbOut || h == null || e == null)
		{
			if (sbProp != null) sbProp.bInvisible = true;
			return;
		}
		if (sbProp == null)
		{
			sbProp = RSQCO_Blade(Spawn("RSQCO_Blade", h.pos, NO_REPLACE));
			if (sbProp == null) return;
			sbProp.boss = self;
			double k = SB_LEN / SB_MODEL;
			sbProp.scale = (k, k);
		}
		// his forearm's line, elbow to hand, as it is seen (the pieces sit at their heights over the pixel stretch)
		Vector3 f = h.pos - e.pos;
		f.z *= level.pixelstretch;
		double fl = f.Length();
		if (fl < 0.01) f = (cos(angle), sin(angle), 0);
		else f /= fl;
		// up, made square to it; with his forearm straight up or down, his front instead
		Vector3 u = (0, 0, 1) - f * f.z;
		double ul = u.Length();
		if (ul < 0.05) u = (cos(angle), sin(angle), 0);
		else u /= ul;
		Vector3 d = f * cos(SB_LIFT) + u * sin(SB_LIFT);
		double dl = d.Length();
		if (dl > 0.01) d /= dl;
		sbProp.bInvisible = false;
		sbProp.SetOrigin(h.pos, true);
		sbProp.angle = atan2(d.y, d.x);
		sbProp.pitch = -asin(clamp(d.z, -1.0, 1.0));
		sbProp.roll = 0;
	}
}
