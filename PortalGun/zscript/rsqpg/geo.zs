// RSQ Portal Gun -- the hand, the rumble, and a trace from any point. The series' own measures (Gadgets/zscript/rsqga/geo.zs).
class RSQPG_Geo play
{
	static bool InVR(PlayerPawn p) { return p && p.player && p.player.PlayInVR && p.OverrideAttackPosDir; }
	static Vector3 Hand(PlayerPawn p, int h) { return !InVR(p) ? (p.pos.xy, p.player.viewz) : h == 0 ? p.AttackPos : p.OffhandPos; }
	static Vector3 Way(double yaw, double pit) { return (cos(yaw) * cos(pit), sin(yaw) * cos(pit), -sin(pit)); }
	// where hand h points, as its shots leave
	static Vector3 Aim(PlayerPawn p, int h)
	{
		if (!InVR(p)) return Way(p.angle, p.pitch);
		Vector3 a = h == 0 ? p.AttackDir(p, p.angle, p.pitch) : p.OffhandDir(p, p.angle, p.pitch);
		return Way(a.x, a.y);
	}
	static double Ps(Actor a) { double q = a.Level.pixelstretch; return q > 0 ? q : 1.2; }
	// a place on the gun as it is drawn, cm in the controller's frame, on the map: the engine's own way of drawing what is held (FlashFlare geo.zs HandPoint, for Offset 0 -30 -5)
	static Vector3 OnGun(PlayerPawn p, int h, Vector3 m)
	{
		double ws = vr_weaponScale, vu = vr_vunits_per_meter; Vector3 v = (-ws * m.y, ws * m.z, -ws * m.x) * 0.01;
		bool lefty = vr_control_scheme >= 10; Weapon w = h == 0 ? p.player.ReadyWeapon : p.player.OffhandWeapon;
		if ((h == 1) != lefty && !(w && w.bNoAutoReverse)) v.x = -v.x;
		double yw = h == 0 ? p.AttackAngle : p.OffhandAngle, pt = h == 0 ? p.AttackPitch : p.OffhandPitch, rl = -(h == 0 ? p.AttackRoll : p.OffhandRoll);
		v = (v.x * cos(rl) - v.y * sin(rl), v.x * sin(rl) + v.y * cos(rl), v.z);
		v = (v.x, v.y * cos(pt) - v.z * sin(pt), v.y * sin(pt) + v.z * cos(pt));
		v = (v.x * cos(yw) + v.z * sin(yw), v.y, -v.x * sin(yw) + v.z * cos(yw));
		return (h == 0 ? p.AttackPos : p.OffhandPos) + (vu * v.x, -vu * v.z, vu * v.y / Ps(p));
	}
	static double Yaw(Vector3 d) { return VectorAngle(d.x, d.y); }
	static double Pit(Vector3 d) { return -atan2(d.z, d.xy.Length()); }
	static bool Trace(Actor a, Vector3 at, Vector3 d, double far, out FLineTraceData t)
	{
		return a.LineTrace(Yaw(d), far, Pit(d), TRF_THRUACTORS | TRF_ABSPOSITION, at.z, at.x, at.y, t);
	}
	// something in the way between two points
	static bool Blocked(Actor a, Vector3 from, Vector3 to)
	{
		Vector3 d = to - from; double l = d.Length(); if (l < 0.1) return false;
		FLineTraceData t; Trace(a, from, d / l, l, t);
		return t.HitType != TRACE_HitNone && t.Distance < l - 0.1;
	}
}

// RUMBLE: the series' way: a tiny local quake whose X goes to the left controller and Y to the right
class RSQPG_Buzzer : Actor
{
	Actor feels; bool lft; double amp; int total, tleft;
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +DONTSPLASH }
	static void Start(Actor who, int hand, double strength, int tics)
	{
		if (!who || !who.player || who.player != players[consoleplayer]) return;
		let q = RSQPG_Buzzer(Actor.Spawn("RSQPG_Buzzer", who.pos));
		if (!q) return;
		q.feels = who; q.lft = (hand == 1) != (vr_control_scheme >= 10); q.amp = clamp(strength, 0.05, 1.0); q.total = clamp(tics, 1, 16); q.tleft = q.total;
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
		A_QuakeEx(lft ? a : 0.0, lft ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}
	States { Spawn: TNT1 A 20; Stop; }
}
