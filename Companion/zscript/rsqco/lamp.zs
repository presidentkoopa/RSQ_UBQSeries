// RSQ Companion: HIS HELMET LAMP. Run on the rig: notes/TO_TEST.md.
//
// THE OWNER, 2026-12-24 12:16: "he needs an optimized helmet light with some kind of glow to it, look at RSQ GITD and see
// what it can offer us, or RSQ FnF for people who prefer dynamic lights". 12:21: "this isn't necessacaraily a vr mod".
// (So nothing here asks for a headset: it is the same on a flat screen.)
//
// WHAT IS USED, all of it the series' own; no picture and no model was made for this:
//   the lamp        RSQ FnF's pocket light, as its Flashlight Mount: Helmet wears it (models/rsqff/torch.md3), 12 cm long
//   the beam        RSQ FnF's cone, its one-layer one (cone_lo.md3, 192 triangles), 4 metres of it
//   the glow        RSQ Glow In The Dark's fake-light halo (QFKLA0, tools/core/fakelight) at the lens
//   the spot        RSQ FnF's hotspot (QFFSA0) where the beam lands, lying ON the wall or the floor
//   the colours     RSQ FnF's six
// THREE WAYS IT CAN LIGHT A ROOM (Lamp Light):
//   1. RSQ TEXTURE LIGHTS' FIELD, by itself when that mod is there: the surfaces work his beam out as they do your own
//      flashlight's, in every pixel, with NO dynamic light. It takes eight beams by number and draws two, yours first and
//      then the nearest (its torch.zs). Yours is your player number; his is LP_FIELD_ID, 6 (7 is its own test's). Told on
//      a card, as RSQ FnF tells it. Nothing of that mod is changed.
//   2. THE GLOW: the beam, the spot and the halo, all full bright and added to the picture. No light at all. The default
//      with no Texture Lights.
//   3. A DYNAMIC LIGHT, for who prefers them: RSQ FnF's way and its numbers: ONE small point light in front of what the
//      beam lands on, no shadow map, moved only when it must be (its torch.zs says why a spot light from the lens would
//      light, and re-link, everything for 50 metres round). RSQ Glow In The Dark's Fake Lights row on: no light, the glow.
// WHAT IT COSTS: one trace in three tics while he moves, one in nine while he does not; between them the spot slides on the
// plane last hit, which is only sums. Further than LP_FAR from you, or off: no trace, no beam, no spot.
// WHEN IT IS ON (His Helmet Lamp): In The Dark: where the floor he stands on is LP_DARK or darker (Glow In The Dark's
// darkness counts: it sets the map's own light levels), or while your own RSQ FnF flashlight is on. It goes off again at
// LP_BRIGHT, and never blinks: a state is kept a second at least.
// IT SHOWS WHERE HE LOOKS. It is fixed to his head, so it turns to what he notices before his gun does, and when he hunts
// you, you see it coming.
// IT DOES NOT DAZZLE YOU. While he looks at you from near by it is dimmed (his nod to manners), and the beam is not drawn
// while your eyes are in it. DOWN: it flickers low, so he can be found.
//
// LP_DARK, LP_BRIGHT, LP_FAR, LP_REACH, the halo's size and the dimming ARE THIS LANE'S OWN and nobody has seen them.

class RSQCO_LampBody : RSQCO_Part      // the lamp on his helmet (MODELDEF.lamp)
{
	States
	{
	Spawn:
		RQLT A -1;
		Stop;
	}
}

class RSQCO_LampHalo : RSQCO_Part
{
	Default
	{
		+FORCEXYBILLBOARD
		RenderStyle "AddShaded";
	}
	States
	{
	Spawn:
		RQLH A -1 Bright;
		Stop;
	}
}

// RSQ FnF's cone: along the model's +Z, turned by the actor's pitch (pitch + 90); its frame is how much of it is drawn, A to Z
class RSQCO_LampCone : RSQCO_Part
{
	Default
	{
		RenderStyle "AddStencil";
		Alpha 0.3;
		RenderRadius 256;
	}
	States
	{
	Spawn:
		RQLC A -1 Bright;
		Stop;
	Frames:
		RQLC ABCDEFGHIJKLMNOPQRSTUVWXYZ 0 Bright;
		Stop;
	}
}

class RSQCO_LampSpot : RSQCO_Part      // on a wall
{
	Default
	{
		+WALLSPRITE
		RenderStyle "AddStencil";
		RenderRadius 128;
	}
	States
	{
	Spawn:
		RQLS A -1 Bright;
		Stop;
	}
}

class RSQCO_LampSpotFlat : RSQCO_Part  // on a floor or a ceiling
{
	Default
	{
		+FLATSPRITE
		RenderStyle "AddStencil";
		RenderRadius 128;
	}
	States
	{
	Spawn:
		RQLS A -1 Bright;
		Stop;
	}
}

class RSQCO_LampPool : PointLight      // (as RSQ FnF's RSQFF_TorchPool)
{
	Default
	{
		+DYNAMICLIGHT.NOSHADOWMAP
		+DYNAMICLIGHT.ATTENUATE
	}
}

// the card his beam is told on: RSQ Texture Lights reads the engine's own fields of it and knows no class of ours
class RSQCO_LampCard : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOSECTOR
		+NOGRAVITY
		+NOTONAUTOMAP
		+DONTSPLASH
	}
	override void Tick() {}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

extend class RSQCO_Marine
{
	// where it sits, in the head model's own units from the neck (measured in head.md3 of both bodies: over the ear the
	// helmet is 4.4 to 4.6 wide each side, the brow 7 ahead): on the left, above the ear, the lens behind the brow's line
	// LP_X (a setting now: tune.zs) was 2.4;
	// LP_Y (a setting now: tune.zs) was 4.9;
	// LP_Z (a setting now: tune.zs) was 6.8;
	// LP_CM (a setting now: tune.zs) was 12.0;             // the lamp's length: RSQ FnF's "12.0 cm long"
	const LP_MODEL = 19.5;          // ...and of torch.md3 in its own units
	// LP_INNER (a setting now: tune.zs) was 6.0;           // Beam Size Narrow
	// LP_OUTER (a setting now: tune.zs) was 14.0;
	// LP_REACH (a setting now: tune.zs) was 768.0;
	// LP_CONE (a setting now: tune.zs) was 128.0;          // 4 metres
	// LP_DARK (a setting now: tune.zs) was 112;            // a room's light, 0 to 255
	// LP_BRIGHT (a setting now: tune.zs) was 136;
	const LP_FAR = 1536.0;
	const LP_FIELD_ID = 6;
	const LP_POOL_MIN = 64.0;       // these five: RSQ FnF torch.zs, POOL_
	const LP_POOL_MAX = 256.0;
	const LP_POOL_BACK = 0.3;
	const LP_POOL_STEP = 4;
	const LP_POOL_HYST = 6;
	const LP_POOL_MOVE = 1.5;

	RSQCO_LampBody lpBody;
	RSQCO_LampHalo lpHalo;
	RSQCO_LampCone lpCone;
	RSQCO_LampSpot lpWall;
	RSQCO_LampSpotFlat lpFlat;
	RSQCO_LampPool lpPool;
	RSQCO_LampCard lpCard;
	bool lpLit;                     // it is on
	int lpSince, lpAsk, lpPoolSize;
	double lpDip;                   // 0 full, 1 dimmed because he looks at you
	double lpAll;                   // ...and how bright it would be undimmed: the same on every machine, so what is made and taken away goes by this
	double lpLowTo, lpLow;                   // DOWN: how bright this moment
	int lpTraceTic, lpKind;         // what the beam met: 0 nothing, 1 a wall, 2 a floor or a ceiling, 3 a body
	Vector3 lpHit, lpNorm;
	double lpFar;                   // how far off it is
	Vector3 lpWas, lpWasDir;        // the lens and the direction a tic ago
	int lpWasTic;
	bool lpField;                   // RSQ Texture Lights shows it
	transient Service lpTL, lpGD, lpFF;
	transient bool lpLooked;
	transient CVar cvLamp, cvLampLight, cvLampBeam, cvLampCol;

	static int LpInt(CVar c, int d) { return c != null ? c.GetInt() : d; }

	private void LpServices()
	{
		if (lpLooked) return;
		lpLooked = true;
		let it = ServiceIterator.Find("RSTL_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSTL_Service') { lpTL = s; break; }
		it = ServiceIterator.Find("RSQGD_Service");
		while (s = it.Next()) if (s.GetClassName() == 'RSQGD_Service') { lpGD = s; break; }
		it = ServiceIterator.Find("RSQFF_TorchService");
		while (s = it.Next()) if (s.GetClassName() == 'RSQFF_TorchService') { lpFF = s; break; }
	}

	// should it be on? asked four times a second
	private bool LpWanted()
	{
		int mode = LpInt(cvLamp, 1);
		if (mode <= 0) return false;
		if (mode >= 2) return true;
		if (lpFF != null && leader != null && leader.player != null && lpFF.GetInt("torch.phase", "", leader.PlayerNumber()) == 2) return true;     // yours is on
		int l = CurSector.lightlevel;
		return lpLit ? l < LP_BRIGHT : l <= LP_DARK;
	}

	// everything of it out of sight but the lamp itself
	private void LpDark()
	{
		if (lpHalo != null) lpHalo.bInvisible = true;
		LpNoBeam();
		if (lpPool != null) { lpPool.Destroy(); lpPool = null; lpPoolSize = 0; }
		if (lpField && lpTL != null) lpTL.GetInt("torch.beam.off", "", LP_FIELD_ID);
		lpField = false;
		lpWasTic = 0;
	}

	private void LpNoBeam()
	{
		if (lpCone != null) lpCone.bInvisible = true;
		if (lpWall != null) lpWall.bInvisible = true;
		if (lpFlat != null) lpFlat.bInvisible = true;
	}

	// he is gone (marine.zs OnDestroy)
	void LampEnd()
	{
		LpDark();
		if (lpBody != null) lpBody.Destroy();
		if (lpHalo != null) lpHalo.Destroy();
		if (lpCone != null) lpCone.Destroy();
		if (lpWall != null) lpWall.Destroy();
		if (lpFlat != null) lpFlat.Destroy();
		if (lpCard != null) lpCard.Destroy();
	}

	private RSQCO_Part LpMake(class<RSQCO_Part> c, Vector3 at)
	{
		let a = RSQCO_Part(Actor.Spawn(c, at, NO_REPLACE));
		if (a != null) { a.boss = self; a.fresh = true; }
		return a;
	}

	private void LpPut(RSQCO_Part a, Vector3 at)
	{
		// (it slides from the last tic's place, as his head does; a new one, one that was hidden or a jump lands there)
		bool jump = a.fresh || a.bInvisible || (at - a.pos).Length() > 96.0;
		a.bInvisible = false;
		a.SetOrigin(at, !jump);
		if (jump) a.ClearInterpolation();
		a.fresh = false;
	}

	// once a tic, after his body is posed (marine.zs Tick, after Wear)
	void LampTick()
	{
		if (cvLamp == null)
		{
			cvLamp = CVar.FindCVar("rsqco_lamp");
			cvLampLight = CVar.FindCVar("rsqco_lamplight");
			cvLampBeam = CVar.FindCVar("rsqco_lampbeam");
			cvLampCol = CVar.FindCVar("rsqco_lampcol");
		}
		LpServices();
		int now = level.maptime;
		if (now >= lpAsk)
		{
			lpAsk = now + 9;
			bool want = LpWanted();
			if (want != lpLit && (lpSince == 0 || now - lpSince >= 35 || LpInt(cvLamp, 1) != 1))
			{
				lpLit = want;
				lpSince = max(1, now);
				if (hand != null && hand.Debug()) Console.Printf("RSQCO lamp %s tic %d, the room's light is %d", want ? "on" : "off", now, CurSector.lightlevel);
			}
		}

		// ---- where it is: on his helmet, or by the flat sprite's eyes
		double ps = level.pixelstretch;
		Vector3 lens, dir;                    // the lens (map units) and its direction as it is seen (z stretched)
		RSQCO_Part head = body != null ? body.part[RSQCO_Body.P_HEAD] : null;
		if (head != null)
		{
			if (LpInt(cvLamp, 1) <= 0) { if (lpBody != null) { lpBody.Destroy(); lpBody = null; } }
			double s = head.Scale.X;
			Vector3 ax = RSQCO_M.AxX(head.angle, head.pitch);
			Vector3 ay = RSQCO_M.AxY(head.angle, head.pitch, 0);
			Vector3 az = RSQCO_M.AxZ(head.angle, head.pitch, 0);
			Vector3 o = (ax * LP_X + ay * LP_Y + az * LP_Z) * s;
			double ls = LP_CM * RSQCO_Body.EYE * ps / RSQCO_Body.CM / LP_MODEL;      // the lamp's scale
			Vector3 mid = head.pos + (o.x, o.y, o.z / ps);
			if (LpInt(cvLamp, 1) > 0)
			{
				if (lpBody == null) lpBody = RSQCO_LampBody(LpMake("RSQCO_LampBody", mid));
				if (lpBody != null)
				{
					lpBody.Scale = (ls, ls);
					lpBody.angle = head.angle; lpBody.pitch = head.pitch; lpBody.roll = 0;
					LpPut(lpBody, mid);
				}
			}
			o = ax * (LP_MODEL * 0.5 * ls + 0.2);
			lens = mid + (o.x, o.y, o.z / ps);
			dir = ax;
		}
		else
		{
			if (lpBody != null) { lpBody.Destroy(); lpBody = null; }
			lens = pos + (cos(angle) * 8.0, sin(angle) * 8.0, RSQCO_Body.EYE);
			dir = (cos(angle), sin(angle), 0);
		}
		if (!lpLit) { LpDark(); return; }

		// ---- how bright: the bulb catching (RSQ FnF's five tics), DOWN, and not in your eyes
		static const int WARM[] = { 30, 65, 50, 85, 95 };
		int age = now - lpSince;
		double str = (age >= 0 && age < 5) ? WARM[age] * 0.01 : 1.0;
		if (isDown)
		{
			if (now % 8 == 0) lpLowTo = frandom[RSQCO_LAMP](0.1, 0.5);
			lpLow += (lpLowTo - lpLow) * 0.3;                                // (slow and soft: a dying lamp, not a strobe)
			str *= lpLow;
		}
		double away = 0, facing = -1.0;
		let cam = players[consoleplayer].camera;
		if (cam != null)
		{
			double ez = cam.player != null ? cam.player.viewz : cam.pos.z + cam.height * 0.8;
			Vector3 te = (cam.pos.x - lens.x, cam.pos.y - lens.y, (ez - lens.z) * ps);
			away = te.Length();
			if (away > 1.0) facing = (te dot dir) / away;
		}
		bool inEyes = away < 256.0 && facing > 0.94;                         // you are within 20 degrees of its middle
		lpDip += ((inEyes ? 1.0 : 0.0) - lpDip) * 0.2;
		str *= TN_LAMP;
		lpAll = str;
		str *= 1.0 - 0.65 * lpDip;
		Color col = LpColour(LpInt(cvLampCol, 0));

		// ---- the glow at the lens: a small light from behind or the side, a glare when it points at you
		if (lpHalo == null) lpHalo = RSQCO_LampHalo(LpMake("RSQCO_LampHalo", lens));
		if (lpHalo != null)
		{
			LpPut(lpHalo, lens);
			double f = max(facing, 0.0);
			double size = clamp(7.0 + away * 0.015, 7.0, 26.0) * (0.7 + 0.6 * f * f);      // it does not shrink to nothing far away
			lpHalo.Scale = (size / 32.0, size / 32.0);
			lpHalo.SetShade(col);
			lpHalo.alpha = clamp((0.25 + 0.6 * f * f * f) * str, 0.0, 0.85) * clamp((away - 16.0) / 40.0, 0.0, 1.0);     // (16 and 40: the fake lights' NEAR and FADE)
		}

		if (leader == null || Distance2D(leader) > LP_FAR)
		{
			LpNoBeam();
			if (lpPool != null) { lpPool.Destroy(); lpPool = null; lpPoolSize = 0; }
			if (lpField && lpTL != null) lpTL.GetInt("torch.beam.off", "", LP_FIELD_ID);
			lpField = false;
			return;
		}

		// ---- what it lands on
		Vector3 md = (dir.x, dir.y, dir.z / ps);                             // the direction in the map's own space
		md /= md.Length();
		bool jumped = lpWasTic != now - 1 || (lens - lpWas).Length() > 48.0;
		LpLand(lens, md, jumped);

		// ---- told to the surfaces, or the glow, or a real light
		int way = LpInt(cvLampLight, 0);
		if (way == 0 && LpTell(jumped ? lens : lpWas, jumped ? md : lpWasDir, lens, md, col, str)) lpField = true;
		else
		{
			if (lpField && lpTL != null) lpTL.GetInt("torch.beam.off", "", LP_FIELD_ID);
			lpField = false;
		}
		lpWas = lens; lpWasDir = md; lpWasTic = now;
		bool real = way == 2 && (multiplayer || !(lpGD != null && lpGD.GetInt("lights.fake") == 1));
		LpReal(real, lens, md, col, str);
		LpSpot(lens, md, ps, col, lpField ? 0.0 : (real ? str * 0.5 : str));   // (the surfaces draw their own spot)
		LpBeam(lens, dir, ps, col, str, away, facing);
	}

	private Color LpColour(int i)
	{
		switch (i)          // RSQ FnF's six (torch.zs Rgb)
		{
		case 1: return Color(255, 255, 255, 255);
		case 2: return Color(255, 0xFF, 0xB0, 0x20);     // Amber
		case 3: return Color(255, 0x40, 0xE0, 0xFF);     // Cyan
		case 4: return Color(255, 0xA0, 0x60, 0xFF);     // Violet
		case 5: return Color(255, 0xFF, 0x3C, 0xC8);     // Pink
		}
		return Color(255, 0xFF, 0xDC, 0xA8);             // Warm White
	}

	// a trace now and then; between them, where the line meets the plane it hit last
	private void LpLand(Vector3 at, Vector3 md, bool jumped)
	{
		int since = level.maptime - lpTraceTic;
		bool still = !jumped && (at - lpWas).Length() < 0.5 && (md dot lpWasDir) > 0.99999;
		bool need = jumped || since >= 9 || (!still && since >= 3);
		if (!need && !still && (lpKind == 1 || lpKind == 2))
		{
			double k = md dot lpNorm;
			double d = abs(k) > 0.02 ? ((lpHit - at) dot lpNorm) / k : -1.0;
			if (d > 1.0 && d < LP_REACH && abs(d - lpFar) < 96.0) { lpFar = d; lpHit = at + md * d; }
			else need = true;
		}
		if (!need) return;
		lpTraceTic = level.maptime;
		lpKind = 0;
		double yaw = atan2(md.y, md.x);
		Vector3 o = at - pos;
		FLineTraceData tr;
		LineTrace(yaw, LP_REACH, -asin(clamp(md.z, -1.0, 1.0)), TRF_SOLIDACTORS | TRF_NOSKY, o.z, o.x * cos(yaw) + o.y * sin(yaw), o.x * sin(yaw) - o.y * cos(yaw), tr);
		if (tr.HitType == TRACE_HitNone || tr.HitType == TRACE_HasHitSky) return;      // (TRF_NOSKY: without it the engine calls the sky a ceiling, and the spot would lie on it)
		lpFar = tr.Distance;
		lpHit = tr.HitLocation;
		if (tr.HitType == TRACE_HitWall && tr.HitLine != null)
		{
			lpKind = 1;
			Vector2 ld = tr.HitLine.delta;
			double l = ld.Length();
			if (l < 0.001) l = 1.0;
			lpNorm = (ld.y / l, -ld.x / l, 0);
			if ((lpNorm dot md) > 0) lpNorm = -lpNorm;                       // the side that is lit
		}
		else if (tr.HitType == TRACE_HitFloor) { lpKind = 2; lpNorm = (0, 0, 1); }
		else if (tr.HitType == TRACE_HitCeiling) { lpKind = 2; lpNorm = (0, 0, -1); }
		else lpKind = 3;
	}

	// RSQ Texture Lights: true when the surfaces show it. The beam is drawn from where his head was drawn last (was) to
	// where it is now, since the engine draws him that way too.
	private bool LpTell(Vector3 was, Vector3 wasDir, Vector3 at, Vector3 md, Color col, double str)
	{
		if (lpTL == null) return false;
		if (lpCard == null) lpCard = RSQCO_LampCard(Actor.Spawn("RSQCO_LampCard", (0, 0, 0), NO_REPLACE));      // (before it is asked: the answer is each machine's own)
		if (lpCard == null || lpTL.GetInt("torch.ready") != 1 || lpTL.GetInt("torch.cards") != 1) return false;
		lpCard.SetXYZ(was);
		lpCard.Vel = wasDir;
		lpCard.Prev = at - was;
		lpCard.SpawnPoint = md - wasDir;
		lpCard.Scale = (LP_INNER, LP_OUTER);
		lpCard.Speed = LP_REACH;
		lpCard.Score = (col.r << 16) | (col.g << 8) | col.b;
		lpCard.Alpha = str;
		lpCard.special1 = lpKind > 0 ? 1 : 0;
		lpCard.WorldOffset = lpHit;
		return lpTL.GetInt("torch.beam.card", "", LP_FIELD_ID, 0, lpCard) == 1;
	}

	// the one real light (RSQ FnF torch.zs PlacePool, its sums)
	private void LpReal(bool on, Vector3 at, Vector3 md, Color col, double str)
	{
		double t = clamp(lpFar / LP_REACH, 0.0, 1.0);
		double b = (on && lpKind > 0) ? (1.0 - t * t) * (1.0 - 0.3 * t) * str : 0.0;
		int r = int(col.r * b), g = int(col.g * b), bl = int(col.b * b);
		if (b <= 0 || (col.r + col.g + col.b) * b * lpAll / str < 6.0)
		{
			if (lpPool != null) { lpPool.Destroy(); lpPool = null; lpPoolSize = 0; }
			return;
		}
		double sphere = clamp(2.0 * lpFar * tan((LP_INNER + LP_OUTER) * 0.5) + 32.0, LP_POOL_MIN, LP_POOL_MAX);
		int want = int(sphere * 0.5 / LP_POOL_STEP + 0.5) * LP_POOL_STEP;
		Vector3 p = at + md * (lpFar - min(sphere * LP_POOL_BACK, max(lpFar - 4.0, 0.0)));
		if (lpPool == null)
		{
			lpPool = RSQCO_LampPool(Actor.Spawn("RSQCO_LampPool", p, NO_REPLACE));
			if (lpPool == null) return;
			lpPoolSize = 0;
		}
		else
		{
			Vector3 q = lpPool.pos;
			if ((p.xy - q.xy).Length() < LP_POOL_MOVE) p = (q.x, q.y, p.z);
			if (p != q) lpPool.SetOrigin(p, false);
		}
		if (lpPoolSize <= 0 || abs(want - lpPoolSize) >= LP_POOL_HYST)
		{
			lpPoolSize = want;
			lpPool.args[DynamicLight.LIGHT_INTENSITY] = want;
		}
		lpPool.args[DynamicLight.LIGHT_RED] = r;
		lpPool.args[DynamicLight.LIGHT_GREEN] = g;
		lpPool.args[DynamicLight.LIGHT_BLUE] = bl;
	}

	// the spot, lying on what it lights (a billboard would stick out of the wall)
	private void LpSpot(Vector3 at, Vector3 md, double ps, Color col, double str)
	{
		// (made before it is asked how bright it is: that is each machine's own)
		if (lpKind == 1 && lpWall == null) lpWall = RSQCO_LampSpot(LpMake("RSQCO_LampSpot", lpHit));
		if (lpKind == 2 && lpFlat == null) lpFlat = RSQCO_LampSpotFlat(LpMake("RSQCO_LampSpotFlat", lpHit));
		if (str <= 0.01 || (lpKind != 1 && lpKind != 2))
		{
			if (lpWall != null) lpWall.bInvisible = true;
			if (lpFlat != null) lpFlat.bInvisible = true;
			return;
		}
		RSQCO_Part a, other;
		if (lpKind == 1)
		{
			if (lpWall == null) lpWall = RSQCO_LampSpot(LpMake("RSQCO_LampSpot", lpHit));
			a = lpWall; other = lpFlat;
		}
		else
		{
			if (lpFlat == null) lpFlat = RSQCO_LampSpotFlat(LpMake("RSQCO_LampSpotFlat", lpHit));
			a = lpFlat; other = lpWall;
		}
		if (other != null) other.bInvisible = true;
		if (a == null) return;
		double face = abs(md dot lpNorm);
		if (lpKind == 1)
		{
			// (before LpPut, which ends the engine's gliding from the old angle: on another wall it lies flat at once and does not swing round to it)
			double lies = atan2(lpNorm.y, lpNorm.x);
			if (abs(DeltaAngle(a.angle, lies)) > 1.0) a.fresh = true;
			a.angle = lies;
		}
		LpPut(a, lpHit + lpNorm);                                            // a unit off it, so it does not flicker with it
		double r = clamp(lpFar * tan(LP_OUTER) * 0.75 / 32.0, 0.08, 5.0);
		a.Scale = (lpKind == 1 ? r / max(face, 0.5) : r / max(face, 0.7), lpKind == 1 ? r : r / max(face, 0.7));    // drawn out where it lands aslant
		a.SetShade(col);
		double fade = min(clamp(1.0 - lpFar / LP_REACH, 0.0, 1.0) * 4.0, 1.0);
		a.alpha = clamp((0.25 + 0.45 * face) * fade * str * min(lpFar / 24.0, 1.0), 0.0, 0.7);
	}

	// the beam in the air: up to 4 metres, cut off where it lands, not drawn while your eyes are in it
	private void LpBeam(Vector3 at, Vector3 dir, double ps, Color col, double str, double away, double facing)
	{
		bool want = cvLampBeam == null || cvLampBeam.GetBool();
		double off = acos(clamp(facing, -1.0, 1.0));                         // how far your eyes are off its middle, degrees
		double see = away < LP_CONE + 48.0 ? clamp((off - LP_OUTER) / 12.0, 0.0, 1.0) : 1.0;
		if (want && lpCone == null)
		{
			lpCone = RSQCO_LampCone(LpMake("RSQCO_LampCone", at));      // (whoever's eyes are in it: they are each machine's own)
			if (lpCone != null) lpCone.bInvisible = true;
		}
		if (!want || see * str < 0.03)
		{
			if (lpCone != null) lpCone.bInvisible = true;
			return;
		}
		if (lpCone == null) lpCone = RSQCO_LampCone(LpMake("RSQCO_LampCone", at));
		if (lpCone == null) return;
		double len = LP_CONE;
		if (lpKind > 0)
		{
			Vector3 h = lpHit - at;
			h = (h.x, h.y, h.z * ps);
			len = min(LP_CONE, h.Length());
		}
		// the frame (how much of it is drawn), its stretch along and across: RSQ FnF torch.zs Beam
		lpCone.frame = clamp(int(ceil(len / LP_CONE * 26.0)) - 1, 0, 25);
		double along = LP_CONE / 64.0;
		lpCone.Scale = (along * tan((LP_INNER + LP_OUTER) * 0.5) / tan(20.0), along);
		lpCone.angle = atan2(dir.y, dir.x);
		lpCone.pitch = 90.0 - asin(clamp(dir.z, -1.0, 1.0));
		LpPut(lpCone, at);
		lpCone.SetShade(col);
		lpCone.alpha = 0.30 * str * see;                                     // (its one-layer cone's 0.30)
	}
}
