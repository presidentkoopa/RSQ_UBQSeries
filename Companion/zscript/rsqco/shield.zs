// RSQ Companion -- HIS SHIELD (work order F2; owner 2026-12-23 14:03: "the series has the shieldsaw, grapple,all sorts of shit.
// do deep dives here, i want to see some wild shit").
//
// WITH RSQ SHIELDSAW LOADED, A MONSTER'S SHOT HE COULD NOT GET OUT OF THE WAY OF IS TURNED BACK OFF A SHIELD ON HIS LEFT ARM.
// His dodge looks 18 tics ahead and takes him out of a missile's way when there is floor to go to and he has not dived in
// the last 60 tics. This looks 5 tics ahead, at what is still coming: his left arm comes up with RSQ ShieldSaw's shield on
// it, and the shot goes back the way it came, at the monster that fired it, and is yours now.
//
// WHAT IS RSQ SHIELDSAW'S (read 2026-12-23: its README; ShieldSaw/zscript/ssq/props.zs; state.zs Props, 1121-1215; its
// MODELDEF; nothing of it is changed and nothing of it is copied into this pack):
//   the shield      its own world model of the shield "as others see it", SSQ_Prop's (MODELDEF "Model SSQ_Prop"). His
//                   shield is an actor of his own that takes that look whole with A_ChangeModel('SSQ_Prop') (the engine
//                   draws an actor with another class's MODELDEF: RSQ_EngineSurvey QZD_17.3/surveys/12_MODEL_LOOKS.md), so
//                   it goes when he goes. It is posed as RSQ ShieldSaw poses its own: AT THE GRIP, with the hand's own
//                   angles ("THE PROP'S ORIGIN IS THE GRIP, not the disc ... the mesh puts the disc 15.4 cm back along the
//                   forearm by itself", state.zs).
//   when it shows   only while it is up: "away is nowhere: nothing is drawn" (state.zs, 2026-12-22)
//   what a block does   "It now hurts monsters, not you" (README, Blocked Shots: Returned)
//   the sound       ssq/block
// WHAT IS THIS LANE'S: SHIELD_TICS, SHIELD_EVERY, SHIELD_SHOW, and that he must be facing the shot within 100 degrees.
// NOT DONE: bullets (a monster's hitscan is not a thing in the air to turn). The saw thrown is sawthrow.zs, the bash is bash.zs.
// Menu: His Shield.

class RSQCO_Shield : Actor
{
	Actor boss;
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+INTERPOLATEANGLES
		RenderStyle "Normal";
	}
	States
	{
	Spawn:
		SSQP A -1;      // RSQ ShieldSaw's own sprite name for its prop: its MODELDEF's frames are on it
		Stop;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_ChangeModel('SSQ_Prop');
	}
	override void Tick()
	{
		if (boss == null) { Destroy(); return; }
		Super.Tick();
	}
}

extend class RSQCO_Marine
{
	const SHIELD_TICS = 5.0;    // a shot this many tics from him or nearer
	const SHIELD_EVERY = 20;    // tics between two blocks
	const SHIELD_SHOW = 24;     // tics the arm and the shield stay up after one

	RSQCO_Shield shieldProp;
	int shieldUntil, shieldNext, nBlock;
	transient CVar cvShield;

	bool ShieldOn()
	{
		if (hand == null || hand.series == null || !hand.series.has[RSQCO_Series.M_SAW] || leader == null || HallNoStop()) return false;
		if (cvShield == null) cvShield = CVar.FindCVar("rsqco_shield");
		return cvShield == null || cvShield.GetBool();
	}

	// every tic, after his body is posed (marine.zs Wear)
	void ShieldTick()
	{
		int now = level.maptime;
		if (!ShieldOn() || body == null)
		{
			if (shieldProp != null) shieldProp.bInvisible = true;
			if (body != null) body.guard = false;
			return;
		}
		if (now >= shieldNext && !isDown && !SawAway())              // (the disc he has thrown is not on his arm: sawthrow.zs)
		{
			for (int k = hand.shots.Size() - 1; k >= 0; k--)
			{
				Actor mi = hand.shots[k];
				if (mi == null || !mi.bMissile) continue;                              // (Dodge clears the dead ones out of the list)
				if (mi == batAt) continue;                                              // his blade is out for this one (bat.zs)
				if (mi.target == null || !mi.target.bIsMonster || mi.target.bFriendly) continue;
				Vector3 toMe = pos + (0, 0, Height * 0.5) - mi.pos;
				double sp = mi.vel.Length(), far = toMe.Length();
				if (sp < 1.0 || far < 1.0 || far / sp > SHIELD_TICS) continue;         // not here yet
				if ((mi.vel dot toMe) / (sp * far) < 0.9) continue;                     // not at him
				if (abs(DeltaAngle(angle, AngleTo(mi))) > 100.0) continue;              // behind him: he does not see it
				// turned: back the way it came, at what fired it, and yours
				Actor shooter = mi.target;
				mi.vel = (-mi.vel.x, -mi.vel.y, -mi.vel.z);
				mi.angle = mi.angle + 180.0;
				mi.target = TurnedBy();
				mi.tracer = shooter;
				shieldUntil = now + SHIELD_SHOW;
				shieldNext = now + SHIELD_EVERY;
				nBlock++;
				A_StartSound("ssq/block", CHAN_BODY, CHANF_OVERLAP);
				Say(String.Format("SHIELD turned a %s back at %s", mi.GetClassName(), shooter.GetClassName()));
				break;
			}
		}
		bool up = now < shieldUntil;
		body.guard = up;
		let h = body.part[RSQCO_Body.P_HAND_L];
		if ((up || now < baShow) && h != null)                      // (...or for his bash: bash.zs)
		{
			if (shieldProp == null)
			{
				shieldProp = RSQCO_Shield(Spawn("RSQCO_Shield", h.pos, NO_REPLACE));
				if (shieldProp != null) shieldProp.boss = self;
			}
			if (shieldProp != null)
			{
				shieldProp.bInvisible = false;
				shieldProp.SetOrigin(h.pos, true);
				shieldProp.angle = h.angle;
				shieldProp.pitch = h.pitch;
				shieldProp.roll = h.roll;
			}
		}
		else if (shieldProp != null) shieldProp.bInvisible = true;
	}
}
