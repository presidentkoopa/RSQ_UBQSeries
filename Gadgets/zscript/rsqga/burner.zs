// RSQ Gadgets -- THE BURNER (owner 2026-12-24, his pick of the green clamps: "can be a 30s of damaging floor shield"). It stands on the floor and keeps a
// ring of fire up round it, 2.7 metres off, for thirty seconds: what of theirs walks in it burns and goes on burning, and their missiles burn up on it. You and
// your friends, and your own shots, go through. A grip on its middle takes it back with the time it has left. On the car's roof the ring goes along.
class RSQGA_BurnerOut : RSQGA_Out
{
	const LASTS = 30 * TICRATE;
	const HOOP = 92.0;
	const TALL = 72.0;
	const WIDE_HOOP = 150.0;		// its ring turned in the hand: 4.4 metres off, and it burns out in half the time (Claude's numbers)
	bool wide;
	double RingAt() { return wide ? WIDE_HOOP : HOOP; }
	void Widen() { wide = true; frame = 2; if (!flying && !spent) { Fit(); Shine(); } }
	void Fit() { if (catch_ && wide) catch_.A_SetSize(WIDE_HOOP - 4, TALL); }
	void Shine() { RSQGA_FakeLights.Attach(self, 'rsqgaburner', DynamicLight.FlickerLight, Color(255, 90, 230, 60), wide ? 230 : 150, wide ? 205 : 130, DynamicLight.LF_NOSHADOWMAP, (0, 0, 20)); }
	int left;
	RSQGA_BurnCatch catch_;
	Default
	{
		Radius 14; Height 10;
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.3; WallBounceFactor 0.3; BounceSound "rsqga/clank";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Burner"; }
	override String Skins() { return "8-8"; }
	override bool Green() { return true; }
	override int Kept() { return left; }
	override void Begin(int had) { left = had > 0 ? min(had, LASTS) : LASTS; }
	override void Flung() { A_SetSize(9, 10); }
	override void Landed()
	{
		if (wasFlung) { wasFlung = false; if (!Grow()) return; }
		A_StartSound("rsqga/clank", CHAN_BODY);
		A_StartSound("rsqga/light", CHAN_VOICE);
		A_StartSound("rsqga/burn", CHAN_6, CHANF_LOOPING, 0.7);
		if (!catch_) { catch_ = RSQGA_BurnCatch(Spawn("RSQGA_BurnCatch", pos, NO_REPLACE)); if (catch_) catch_.target = target; }
		Fit();
		Shine();
	}
	override void Work()
	{
		left -= wide ? 2 : 1;
		if (left <= 0) { Douse(); BurnAway(); return; }
		if (catch_ && catch_.pos != pos) catch_.SetOrigin(pos, false);
		// the ring: flames going up all round it; its last three seconds it gutters
		bool low = left < 3 * TICRATE;
		if (!low || (left & 7) < 4) if ((age & 1) == 0 || wide)
		{
			double a = (age * 47) % 360;		// sixteen of them burn at any time: apart, so each is a flame and the ring is no white wall
			let f = Spawn("RSQGA_RingFlame", pos + (cos(a) * RingAt(), sin(a) * RingAt(), 0), NO_REPLACE);
			if (f) { double z = frandom[RSQGA_Fx](0.5, 0.8); f.A_SetScale(random[RSQGA_Fx](0, 1) ? z : -z, z); if (random[RSQGA_Fx](0, 2) == 0) f.SetStateLabel("Tall"); }
		}
		for (int i = 0; i < 3; i++)
		{
			double a = frandom[RSQGA_Fx](0, 360);
			A_SpawnParticle(random[RSQGA_Fx](0, 2) ? 0x60FF40 : 0xE0FF90, SPF_FULLBRIGHT, random[RSQGA_Fx](14, 26), frandom[RSQGA_Fx](3, 6), 0, cos(a) * RingAt(), sin(a) * RingAt(), 2, 0, 0, frandom[RSQGA_Fx](1.5, 3.2), 0, 0, 0, 0.9, -1, -0.1);
		}
		if (age % 9 != 0) return;
		// asked first, hurt after
		Array<Actor> hit;
		let it = BlockThingsIterator.Create(self, RingAt() + 64);
		while (it.Next()) { let m = it.thing; if (Hostile(m) && Distance2D(m) < RingAt() + m.radius + 6 && m.pos.z < pos.z + TALL && m.pos.z + m.height > pos.z - 16) hit.Push(m); }
		for (int i = 0; i < hit.Size(); i++)
		{
			let m = hit[i];
			if (!m) continue;
			m.DamageMobj(self, target ? target : Actor(self), random[RSQGA_Shot](6, 11), 'Fire', DMG_THRUSTLESS, AngleTo(m));
			if (m && m.health > 0) RSQGA_Burn.Light(m, target);
		}
	}
	void Douse() { A_StopSound(CHAN_6); RSQGA_FakeLights.Remove(self, 'rsqgaburner'); if (catch_) catch_.Destroy(); frame = wide ? 3 : 1; }
	override void OnDestroy() { if (catch_) catch_.Destroy(); Super.OnDestroy(); }
	States { Spawn: QGBN A -1; Stop; Frames: QGBN ABCD 0; Stop; }
}

// what their missiles burn up on: solid for those alone
class RSQGA_BurnCatch : RSQGA_PadCatch
{
	Default { Radius 88; Height 72; }
	override bool CanCollideWith(Actor other, bool passive) { return passive && other && other.bMissile && !RSQGA_Handler.Friend(other.target) && !(other is "RSQGA_Out"); }
}

class RSQGA_RingFlame : Actor
{
	Default { RenderStyle "Translucent"; Alpha 0.85; Scale 0.6; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGVG ABCDEFGHIJKLMNOP 2; Stop; Tall: QGVH ABCDEFGHIJKLMNOP 2; Stop; }		// (RSQ FX Lab Hits' acid fire)
}
