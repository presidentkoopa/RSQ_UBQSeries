// RSQ Companion: A PULSE IN YOUR CONTROLLERS WHEN HE GOES DOWN (work order E2: "A pulse in your controller when he
// goes down or calls a target"). NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// WHEN HE GOES DOWN, both your controllers knock PULSE_DOWN times, PULSE_GAP tics apart: you know it with your back
// to him. A gun buzzes its own hand once a shot; three slow knocks in both hands is nothing a gun does.
// WHEN HE CALLS A TARGET (call.zs) the controller on the side it comes from knocks twice.
//
// HOW A SCRIPT BUZZES A CONTROLLER ON THE STOCK ENGINE. It has no vibrate call for script. The engine buzzes the firing
// hand itself in a player's line attack, off the damage number alone and before it traces anything: 150 ms at 0.8
// (p_map.cpp 4757 to 4768 of the pinned engine, P_LineAttack; LAF_ISOFFHAND picks the other hand, and the engine
// turns main and other into right and left by vr_control_scheme). So a line attack of 0.1 units with LAF_NOINTERACT
// hits nothing, hurts nothing, and buzzes. This is RSQ Distance Grab's way (DistanceGrab/zscript/rsqdg/feel.zs, Fire),
// with a puff of this pack's own so that Distance Grab need not be loaded.
// WHAT COMES WITH IT, from the same engine lines and from feel.zs:
//   - the length and the strength are the engine's and cannot be set; only how many and how far apart
//   - a request on a controller that is still buzzing is dropped (the Quest's runtime, and OpenVR's), so a knock that
//     lands on your own shot is lost, and while Distance Grab's rumble runs all of them are
//   - with a gun held in two hands the engine buzzes the other hand too, at 0.6
//   - the engine also sends its "fire_weapon" event to an outside haptic vest, if one is set up
// PULSE_DOWN and PULSE_GAP are this lane's own. Nothing here has been run, and a rig cannot feel it: THE HEADSET ONLY.

class RSQCO_NullPuff : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		RenderStyle "None";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}
}

extend class RSQCO_Marine
{
	const PULSE_DOWN = 3;           // knocks when he goes down
	const PULSE_GAP = 8;            // tics from one to the next: the engine's buzz is 150 ms, a little over 5 tics

	int plLeft;                     // knocks still to send
	int plNext;                     // the next no sooner than this tic
	int plSide;                     // 0 both controllers, 1 the main hand's, 2 the other's
	int nPulse;
	transient CVar cvPulse;

	void PulseAsk(int count, int side = 0)
	{
		if (cvPulse == null) cvPulse = CVar.FindCVar("rsqco_pulse");
		if (cvPulse != null && !cvPulse.GetBool()) return;
		if (leader == null || !RSQCO_Hands.InVR(leader)) return;
		if (plLeft <= 0 || side == 0) plSide = side;            // (his going down is heard over a call)
		plLeft = max(plLeft, count);
	}

	// once a tic (marine.zs Tick)
	void PulseTick()
	{
		if (plLeft <= 0) return;
		int now = level.maptime;
		if (now < plNext) return;
		if (leader == null || leader.health <= 0 || !RSQCO_Hands.InVR(leader)) { plLeft = 0; return; }
		if (plSide != 2) leader.LineAttack(leader.angle, 0.1, 0, 1, 'None', "RSQCO_NullPuff", LAF_NOINTERACT);
		if (plSide != 1) leader.LineAttack(leader.angle, 0.1, 0, 1, 'None', "RSQCO_NullPuff", LAF_NOINTERACT | LAF_ISOFFHAND);
		plLeft--;
		plNext = now + PULSE_GAP;
		nPulse++;
		Say(String.Format("PULSE %s, %d to come", plSide == 0 ? "both controllers" : plSide == 1 ? "the main hand's controller" : "the off hand's controller", plLeft));
	}
}
