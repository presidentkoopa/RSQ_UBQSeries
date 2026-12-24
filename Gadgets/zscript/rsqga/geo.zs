// RSQ Gadgets -- the hands, as RSQ Grenade reads them (Grenade/zscript/rsqgn/hand.zs RSQGN_Geo, the same measures), and the rumble.
// The hands are read on the console player's machine only; what they decide travels as network events (hand.zs).
class RSQGA_Geo play
{
	static bool InVR(PlayerPawn pmo) { return pmo && pmo.player && pmo.player.PlayInVR && pmo.OverrideAttackPosDir; }
	static Vector3 Pos(PlayerPawn pmo, int h) { return !InVR(pmo) ? pmo.pos + (0, 0, pmo.player.viewz - pmo.pos.z) : h == 0 ? pmo.AttackPos : pmo.OffhandPos; }
	// where hand h points: yaw and pitch, as its shots leave (AttackDir / OffhandDir only while the engine's own aim is live)
	static double, double Aim(PlayerPawn pmo, int h)
	{
		if (!InVR(pmo)) return pmo.angle, pmo.pitch;
		Vector3 ap = h == 0 ? pmo.AttackDir(pmo, pmo.angle, pmo.pitch) : pmo.OffhandDir(pmo, pmo.angle, pmo.pitch);
		return ap.x, ap.y;
	}
	static bool Trace(Actor a, Vector3 at, double yaw, double pit, double far, int flags, out FLineTraceData tr)
	{
		return a.LineTrace(yaw, far, pit, flags | TRF_ABSPOSITION, at.z, at.x, at.y, tr);
	}
	// what a trace met, as something to stand a thing on: 0 a floor, 1 a wall, 2 a ceiling, -1 nothing of the kind (the sky, an actor); and the way off it
	static int, Vector3 Face(FLineTraceData tr)
	{
		if (tr.HitType == TRACE_HitFloor) return 0, (0, 0, 1);
		if (tr.HitType == TRACE_HitCeiling) { if (tr.HitTexture == skyflatnum) return -1, (0, 0, 0); return 2, (0, 0, -1); }
		if (tr.HitType != TRACE_HitWall || !tr.HitLine || tr.HitTexture == skyflatnum) return -1, (0, 0, 0);
		Vector2 d = tr.HitLine.delta;
		double l = d.Length();
		if (l < 0.01) return -1, (0, 0, 0);
		Vector3 n = (d.y / l, -d.x / l, 0);
		if (n dot tr.HitDir > 0) n = -n;
		return 1, n;
	}
	// a real distance in metres, up and down squashed as the engine draws it
	static double Metres(Actor a, Vector3 d) { return (d.x, d.y, d.z * RSQGA_Throw.Ps(a)).Length() / RSQGA_Throw.Vu(); }
	// THE AMMO POUCH, for hand h: RSQ Tactical Rig's, asked by name; without one the same place on the belt (its own numbers: 22 cm ahead, 18 to the off
	// hand's side, 64 under the eyes, 11 round it; a little more here, there is nothing to see)
	static bool AtPouch(PlayerPawn pmo, int h)
	{
		if (!InVR(pmo)) return false;
		let it = RSQGA_Lookup.Find("RSQTR_RigService");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQTR_RigService') { int r = s.GetInt("pouch.at", "", h, 0, pmo); if (r >= 0) return r == 1; break; }
		Vector3 d = Pos(pmo, h) - (pmo.pos.xy, pmo.player.viewz);
		double m = RSQGA_Throw.Vu(), side = vr_control_scheme >= 10 ? -0.18 : 0.18;
		double ahead = (d.x * cos(pmo.angle) + d.y * sin(pmo.angle)) / m, lft = (d.y * cos(pmo.angle) - d.x * sin(pmo.angle)) / m, up = d.z * RSQGA_Throw.Ps(pmo) / m;
		return (ahead - 0.22, lft - side, up + 0.64).Length() < 0.16;
	}
	// the floor under a point, 3D floors included; false: no floor there
	static bool, Vector3 Floor(Actor a, Vector3 at)
	{
		FLineTraceData tr;
		if (Trace(a, at, 0, 90, 640, TRF_THRUACTORS, tr) && tr.HitType == TRACE_HitFloor) return true, tr.HitLocation;
		return false, at;
	}
}

// RUMBLE: the series' way (Grenade's RSQGN_Buzzer): a tiny local quake whose X goes to the left controller and Y to the right
class RSQGA_Buzzer : Actor
{
	Actor feels; bool left; double amp; int total, tleft;
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +DONTSPLASH }

	static void Start(Actor who, int hand, double strength, int tics)
	{
		if (!who || !who.player || who.player != players[consoleplayer]) return;
		let q = RSQGA_Buzzer(Actor.Spawn("RSQGA_Buzzer", who.pos));
		if (!q) return;
		bool lefty = vr_control_scheme >= 10;
		q.feels = who; q.left = (hand == 1) != lefty; q.amp = clamp(strength, 0.05, 1.0); q.total = clamp(tics, 1, 16); q.tleft = q.total;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		if (tleft <= 0) return;
		double a = amp * tleft / double(total) / 3.2;
		tleft--;
		A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}
	States { Spawn: TNT1 A 20; Stop; }
}
