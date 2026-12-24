// RSQ Companion: WHAT HE SEES, ON YOUR WRIST (work order E3: "His helmet camera on your wrist"). NOT COMPILED, NOT RUN.
//
// IN THE HEADSET: turn the wrist of the hand your gun is not in toward your eyes, as you would to read a watch. A small screen is on it, and on
// the screen is what his helmet sees, now. Turn it away and it is gone, so nothing is on your wrist while you fight.
// ON A FLAT SCREEN: the same picture small in the top right corner, while he is out of your sight and in a fight, or down.
//
// THE PICTURE is the engine's own (a camera texture: ANIMDEFS.txt), done as the owner's scopes do it (weaponsets/WoS_Reloaded
// zscript/rsq/scope_real.zs: the actor, the call, the skin put on one surface). It costs one more scene drawn, small and for one eye, and
// only in a frame where the picture itself is drawn: so it costs nothing until you look.
// THE BOX is RSQ Gadgets' Motion Scanner without its handle and grille (tools/take_screen.py). No art was made.
// THIS LANE'S OWN: every number below. Where it sits on the wrist only a headset can say.

class RSQCO_WristScreen : RSQCO_Part
{
	Default { RenderRadius 8; }
	States
	{
	Spawn:
		RQWS A -1;
		Stop;
	}
	void Glass(bool on) { A_ChangeModel('None', 0, "", 'None', 1, "", on ? 'RSQCOCAM' : 'None', CMDL_USESURFACESKIN); }
}

class RSQCO_HelmetEye : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOCLIP
		+NOTONAUTOMAP
		+DONTSPLASH
		RenderStyle "None";
		Radius 1;
		Height 1;
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

class RSQCO_WristCam : EventHandler
{
	const FOV = 105.0;              // across the pane
	const WC_NEAR = 30.0;           // map units from your eye to it: an arm's length and a little (88 cm)
	// WHEN YOU LOOK AT YOUR WRIST is RSQ Gun Cards' own rule and its own four numbers (gestcopy.zs, 2026-11-27, the owner: "i want them to be
	// fuckin reliable"): the BACK of the wrist under 80 degrees off your eyes, and the wrist under 50 degrees from where your head points; 88 and 65 to stay
	const WC_FACE = 80.0;
	const WC_FACE_KEEP = 88.0;
	const WC_LOOK = 50.0;
	const WC_LOOK_KEEP = 65.0;
	const WC_HOLD = 3;              // tics of looking before it is there
	const WC_BACK = 1.0;            // cm from the controller back along the arm, and off the back of the wrist. (Higher up the arm it was behind RSQ Avatar's
	const WC_UP = 5.0;              // forearm: that goes to your elbow, not straight back from your hand. Launches next3 and next4)
	const WC_UP_SLEEVE = 9.5;       // with RSQ Avatar loaded: clear of its sleeve, which hid it at 5 (launch next6)
	const WC_BESIDE = 7.5;          // with RSQ Gun Cards loaded its own card lies there: this one lies above it, as you see it
	const WC_WIDE = 9.0;            // cm across. The box is 14.9 of its own units

	RSQCO_WristScreen box;
	RSQCO_HelmetEye eye;
	int held, away;
	bool lit, corner, asked, cards, sleeve, over;         // over: turned round along the arm, so that it reads upright
	double pa, pp, pr;
	bool hasPrev;
	int nLook;
	transient CVar cvCam;

	int Mode()
	{
		if (cvCam == null) cvCam = CVar.FindCVar("rsqco_cam");
		return cvCam != null ? cvCam.GetInt() : 1;
	}

	private void Off()
	{
		if (box != null) box.Destroy();
		box = null;
		held = 0; hasPrev = false; lit = false;
	}

	// his eye: in front of his helmet, the way it is turned
	private void SetEye(RSQCO_Marine m)
	{
		double ya = m.angle, pi = 0;
		Vector3 p = m.pos + (0, 0, 40.0);
		if (m.body != null && m.body.begun)
		{
			ya = m.body.headYaw; pi = m.body.headPitch;
			Actor h = m.body.part[RSQCO_Body.P_HEAD];
			if (h != null) { p = h.pos + (0, 0, 6.0); if (m.body.restFlat) { ya = h.angle; pi = h.pitch; } }
		}
		p += (cos(ya) * cos(pi), sin(ya) * cos(pi), -sin(pi)) * 9.0;
		if (eye == null) eye = RSQCO_HelmetEye(Actor.Spawn("RSQCO_HelmetEye", p, NO_REPLACE));
		if (eye == null) return;
		eye.SetOrigin(p, true);
		eye.angle = ya; eye.pitch = pi; eye.roll = 0;
		TexMan.SetCameraToTexture(eye, "RSQCOCAM", FOV);
	}

	override void WorldTick()
	{
		corner = false;
		let m = RSQCO_Hands.Him();
		if (multiplayer || m == null || m.leader == null || m.leader.player == null || Mode() == 0 || m.RestHides()) { Off(); return; }
		let pmo = m.leader;
		if (!RSQCO_Hands.InVR(pmo))
		{
			Off();
			away = (m.CheckSight(pmo) && m.InHisView(m.pos)) ? 0 : away + 1;
			corner = away > 35 && (m.foe != null || m.isDown);
			if (corner) SetEye(m);
			return;
		}
		// ---- the wrist. The hand's own axes, as RSQ Avatar takes them (Avatar/zscript/rsqav/math.zs, RSQAV_Ctl)
		double ps = level.pixelstretch;
		if (ps < 0.1) ps = 1.2;
		double cm = RSQCO_WristCam.Units();
		double a = pmo.OffhandAngle + 90.0, p = -pmo.OffhandPitch, r = RSQCO_M.ROLL_SIGN * pmo.OffhandRoll;
		Vector3 hx = RSQCO_M.AxX(a, p), hy = RSQCO_M.AxY(a, p, r), hz = RSQCO_M.AxZ(a, p, r);
		CVar sch = CVar.FindCVar("vr_control_scheme");
		double left = (sch != null && sch.GetInt() >= 10) ? -1.0 : 1.0;     // (left handed: the other hand is the right one)
		Vector3 back = hy * left;                                           // the back of the hand: a left hand's left side
		// the pane is the model's +X, the picture's right its +Y. As a watch: its face off the back of the arm, its right along the arm, the way that has its
		// top up as you see it
		Vector3 bx = back, by = over ? -hx : hx, bz = bx cross by;
		Vector3 eyeUp = (cos(pmo.angle) * sin(pmo.pitch), sin(pmo.angle) * sin(pmo.pitch), cos(pmo.pitch));
		if ((bz dot eyeUp) < -0.2) { over = !over; by = -by; bz = -bz; hasPrev = false; }
		if (!asked) { asked = true; sleeve = m.hand != null && m.hand.series != null && m.hand.series.has[RSQCO_Series.M_AVATAR]; String gn = "RSQGC_GCopyService"; class<Object> gc = gn; cards = gc != null; }
		Vector3 offs = (back * (sleeve ? WC_UP_SLEEVE : WC_UP) - hx * WC_BACK + bz * (cards ? WC_BESIDE : 0.0)) * cm;      // visual space
		Vector3 at = pmo.OffhandPos + (offs.x, offs.y, offs.z / ps);
		Vector3 you = (pmo.pos.xy, pmo.player.viewz);
		Vector3 toYou = you - at;
		double far = toYou.Length();
		if (far < 1.0) { Off(); return; }
		toYou /= far;
		Vector3 view = (cos(pmo.angle) * cos(pmo.pitch), sin(pmo.angle) * cos(pmo.pitch), -sin(pmo.pitch));
		double face = acos(clamp(back dot toYou, -1.0, 1.0)), gaze = acos(clamp(-(view dot toYou), -1.0, 1.0));
		bool up = box != null;
		bool looks = far < WC_NEAR && face < (up ? WC_FACE_KEEP : WC_FACE) && gaze < (up ? WC_LOOK_KEEP : WC_LOOK);
		held = looks ? min(held + 1, WC_HOLD + 4) : max(held - 2, 0);
		if (box == null && held < WC_HOLD) return;
		if (box != null && held == 0) { Off(); return; }
		if (box == null)
		{
			box = RSQCO_WristScreen(Actor.Spawn("RSQCO_WristScreen", at, NO_REPLACE));
			if (box == null) return;
			box.boss = m;
			nLook++;
			m.Say("WRIST you look at what he sees");
		}
		SetEye(m);
		double ba, bp, br;
		[ba, bp, br] = RSQCO_M.AxesToEuler(bx, by, hasPrev, pa, pp, pr);
		pa = ba; pp = bp; pr = br; hasPrev = true;
		double sc = WC_WIDE * cm / 14.9;
		box.Scale = (sc, sc);
		box.angle = ba; box.pitch = bp; box.roll = br;
		box.SetOrigin(at, true);
		if (!lit) { lit = true; box.Glass(true); }
	}

	// map units to a centimetre in your room
	static double Units()
	{
		CVar c = CVar.FindCVar("vr_vunits_per_meter");
		double v = c != null ? c.GetFloat() : 34.0;
		return (v > 1.0 ? v : 34.0) * 0.01;
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (!corner) return;
		TextureID t = TexMan.CheckForTexture("RSQCOCAM", TexMan.Type_Any);
		if (!t.IsValid()) return;
		double w = Screen.GetWidth() * 0.22, h = w / 3.05;
		double x = Screen.GetWidth() * 0.985 - w, y = Screen.GetHeight() * 0.03;
		Screen.Clear(int(x) - 2, int(y) - 2, int(x + w) + 2, int(y + h) + 2, Color(255, 16, 16, 16));
		Screen.DrawTexture(t, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_TopOffset, 0, DTA_LeftOffset, 0);
	}
}
