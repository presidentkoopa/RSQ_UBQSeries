// RSQ Portal Gun -- A PORTAL. Two a player: 0 the lab's (cold teal), 1 Hell's (ember).
//
// THE PICTURE HAS DEPTH. A camera picture on a wall is flat: both eyes see the same thing, like a television. So the portal is its own camera, with a wide lens, and its shader (shaders/rsqpg/window.fp)
// asks for every dot: which way does THIS eye look through THIS point of the hole? That way is looked up in the wide picture. Each eye gets its own, and it moves as the head does.
//
// ITS THREE WAYS: out of the wall (F), its right as you face it (R), its top (U). What goes in along these comes out along the other one's, so a fall becomes a flight.
class RSQPG_Portal : Actor
{
	const HALF_W = 24.0; const HALF_H = 36.0;                 // the hole, map units
	int kind; PlayerPawn whose; RSQPG_Portal other; RSQPG_Rim rim;
	Vector3 F, R, U; int face;                                 // 0 a wall, 1 a floor, 2 a ceiling
	int age, dying, waits; double wasFloor;
	Array<Actor> seen; Array<double> seenD;                    // who is before it, and how far off a tic ago

	Default { +NOINTERACTION +NOGRAVITY +DONTSPLASH +BRIGHT RenderStyle "Normal"; Radius 1; Height 1; CameraHeight 0; Scale 0.05; }

	bool Live() { return !bDestroyed && dying == 0 && waits <= 0; }
	bool Open() { return Live() && other && other.Live(); }

	void Stand(Vector3 at, Vector3 f_, Vector3 u_, int face_)
	{
		F = f_; U = u_; R = (-F) cross U; face = face_;
		// the actor looks out of the wall; on a floor or ceiling its angle says where its top points (looking up tips the top backwards, looking down forwards)
		if (face == 0) { angle = RSQPG_Geo.Yaw(F); pitch = 0; }
		else if (face == 1) { angle = RSQPG_Geo.Yaw(-U); pitch = -90; }
		else { angle = RSQPG_Geo.Yaw(U); pitch = 90; }
		SetOrigin(at + F * 0.6, false); ClearInterpolation();
		wasFloor = Behind();
	}
	// the lab's three colors and Hell's
	static Color Hue(int k, int i) { static const Color c[] = { 0xE0FFF8, 0x1AC8BC, 0x0A7E78, 0xFFE08A, 0xFF6A18, 0xB01808 }; return c[(k ? 3 : 0) + i]; }
	// sparks off its edge: out when it opens, in when it shuts, and a breath of them all the time
	void Sparks(int n, double fast)
	{
		for (int i = 0; i < n; i++)
		{
			double a = frandom(0, 360); Vector3 q = R * (cos(a) * (HALF_W + 3)), w = U * (sin(a) * (HALF_H + 3)), o = q + w, go = o.Unit() * fast * frandom(0.5, 1.2) + F * frandom(0.1, 1.2) * abs(fast) + (kind ? (0, 0, 0.25) : (0, 0, 0));
			A_SpawnParticle(Hue(kind, random(0, 2)), SPF_FULLBRIGHT, random(12, 26), frandom(0.8, 2.2), 0, o.x + F.x, o.y + F.y, o.z + F.z, go.x, go.y, go.z, 0, 0, kind ? 0.02 : 0, 1, -1, -0.05);
		}
	}
	double Behind() { return face == 0 ? 0 : face == 1 ? floorz : ceilingz; }

	override void Tick()
	{
		if (IsFrozen()) return;
		if (waits > 0) { waits--; if (waits == 0) Opened(); return; }
		if (dying > 0)
		{
			dying++; double s = max(0.02, 1.0 - dying / 6.0); A_SetScale(s);
			if (rim) rim.A_SetScale(s);
			if (dying > 6) { if (rim) rim.Destroy(); Destroy(); }
			return;
		}
		age++;
		double s = age >= 9 ? 1.0 : age / 7.0 * (1.0 + 0.25 * sin(age * 20.0)); s = clamp(s, 0.05, 1.08);
		A_SetScale(s);
		if (rim) rim.A_SetScale(s);
		if (other && (other.bDestroyed || other.dying > 0)) other = null;
		// the picture this one's hole shows is what the OTHER one sees
		TexMan.SetCameraToTexture(self, String.Format("RSQPG%s%d", kind == 0 ? "B" : "A", clamp(rsqpg_picture, 0, 2)), 120);
		bool see = Open() && other.age > 1; sprite = GetSpriteIndex(see ? (kind == 0 ? 'PGPA' : 'PGPB') : 'PGPN'); frame = see ? clamp(rsqpg_picture, 0, 2) : 0;
		if (level.maptime % 3 == 0) Sparks(1, 0.35);
		if ((level.maptime + kind * 5) % 10 == 0 && !Held()) { Close(); return; }
		if (Open()) Carry();
	}
	void Opened()
	{
		rim = RSQPG_Rim(Spawn("RSQPG_Rim", pos + F * 0.25)); 
		if (rim) { rim.angle = angle; rim.pitch = pitch; rim.sprite = GetSpriteIndex(kind == 0 ? 'PGRA' : 'PGRB'); rim.A_SetScale(0.05); rim.host = self; rim.ClearInterpolation(); }
		A_StartSound(kind == 0 ? "rsqpg/open0" : "rsqpg/open1", CHAN_BODY, 0, 1.0); A_StartSound(kind == 0 ? "rsqpg/hum0" : "rsqpg/hum1", CHAN_6, CHANF_LOOPING, 0.35, ATTN_STATIC); Sparks(34, 2.4);
	}
	void Close() { if (dying == 0) { dying = 1; A_StopSound(CHAN_6); if (waits <= 0) { A_StartSound("rsqpg/close", CHAN_BODY, 0, 0.8); Sparks(24, -1.6); } if (waits > 0) Destroy(); } }

	// is what it was put on still there (a door that opened, a lift that left)?
	bool Held()
	{
		if (face != 0) return abs(Behind() - wasFloor) < 0.5;
		return Backed(self, pos - F * 0.6, F, R, U, 0.86, true);
	}
	// solid wall behind every edge of the hole, and nothing standing before it. at: on the wall
	static bool Backed(Actor a, Vector3 at, Vector3 F, Vector3 R, Vector3 U, double part, bool quick = false)
	{
		Vector3 c = at + F * 5;
		for (int i = quick ? 1 : 0; i < 9; i += quick ? 2 : 1)
		{
			Vector3 q = c;
			if (i > 0) { q += R * (cos(i * 45.0) * HALF_W * part) + U * (sin(i * 45.0) * HALF_H * part); if (!quick && RSQPG_Geo.Blocked(a, c, q)) return false; }
			if (!level.IsPointInLevel(q)) return false;
			FLineTraceData t; RSQPG_Geo.Trace(a, q, -F, 9, t);
			if (t.HitType != TRACE_HitWall && t.HitType != TRACE_HitFloor && t.HitType != TRACE_HitCeiling) return false;
			if (t.HitTexture == skyflatnum || abs(t.Distance - 5) > 0.8) return false;
		}
		return true;
	}
	// room for one of them: slid along what it hit until it fits. false: nowhere near
	static bool, Vector3 Fit(Actor a, Vector3 at, Vector3 F, Vector3 R, Vector3 U, int face)
	{
		static const int slide[] = { 0, 1, -1, 2, -2, 3, -3, 4, -4 };
		if (face == 0)
		{
			// near the floor it stands on it, so that one can walk in; and never into the ceiling
			FLineTraceData t; Vector3 c = at + F * 5;
			RSQPG_Geo.Trace(a, c, (0, 0, -1), 256, t); double lo = t.HitType == TRACE_HitNone ? -99999 : c.z - t.Distance;
			RSQPG_Geo.Trace(a, c, (0, 0, 1), 256, t); double hi = t.HitType == TRACE_HitNone ? 99999 : c.z + t.Distance;
			if (hi - lo < HALF_H * 2 - 4) return false, at;
			if (at.z - HALF_H < lo + 28) at.z = lo + HALF_H; else if (at.z + HALF_H > hi) at.z = hi - HALF_H;
		}
		for (int j = 0; j < 5; j++) for (int i = 0; i < 9; i++)
		{
			Vector3 q = at + R * (slide[i] * 7.0) + U * (slide[j] * 9.0);
			if (Backed(a, q, F, R, U, 0.94)) return true, q;
		}
		return false, at;
	}

	// ---- THROUGH IT
	Vector3 Thru(Vector3 v) { return other.F * -(v dot F) + (other.F cross other.U) * (v dot R) + other.U * (v dot U); }      // a way in, as a way out. (seen from behind, the other one's right is turned about)
	bool Inside(Vector3 d, double slack = 0) { double x = (d dot R) / (HALF_W + slack), y = (d dot U) / (HALF_H + slack); return x * x + y * y < 1; }

	void Carry()
	{
		Array<Actor> now, near; Array<double> nowD;
		let it = BlockThingsIterator.CreateFromPos(pos.x, pos.y, pos.z - 96, 192, 110, false);
		while (it.Next()) near.Push(it.thing);
		let hd = RSQPG_Handler.Get();
		if (hd) for (int i = 0; i < hd.flying.Size(); i++) { let m = hd.flying[i]; if (m && abs((m.pos - pos) dot F) < 24 + m.radius + m.vel.Length() * 1.1) near.Push(m); }
		for (int i = 0; i < near.Size(); i++)
		{
			let mo = near[i];
			if (!mo || mo == self || mo.bNoInteraction || mo.bNoClip || (mo.bIsMonster && !rsqpg_monsters) || (!mo.player && !mo.bMissile && !mo.bIsMonster && !mo.bShootable && !mo.bSolid && !(mo is "Inventory")) || mo is "RSQPG_Bolt") continue;
			if (mo is "Inventory" && Inventory(mo).owner) continue;
			if (mo.player && mo.player.mo != mo) continue;
			double rad = mo.bMissile ? 0 : mo.radius;
			Vector3 mid = mo.pos + (0, 0, mo.bMissile ? mo.height * 0.5 : 0), d = mid - pos;
			double far = d dot F;                                  // how far before the wall
			if (far < -8) continue;
			int k = seen.Find(mo); double was = k < seen.Size() ? seenD[k] : far;
			now.Push(mo); nowD.Push(far);
			bool go = false; double into = -(mo.vel dot F);
			if (mo.bMissile)
			{
				if (into > 0 && far <= into * 1.05 + 2 + mo.radius) { Vector3 hit = d + mo.vel * (far / into); go = Inside(hit, 2); }
			}
			else if (face == 0)
			{
				double x = abs(d dot R), z = mo.pos.z - (pos.z - HALF_H);                 // his feet over its foot
				bool walks = into > 0.4 || (was - far) > 0.25 || (mo.bIsMonster && (Ways(mo) dot F) < -0.6);
				go = walks && far < rad + 9 && x < HALF_W - 6 && z > -26 && z + min(mo.height, 48) < HALF_H * 2 + 6 && rad <= 40 && mo.height <= HALF_H * 2 + 8;
			}
			else
			{
				double top = face == 1 ? mo.pos.z - pos.z : pos.z - (mo.pos.z + mo.height);
				double x = (d dot R) / HALF_W, y = (d dot U) / HALF_H;
				go = top < max(3, into + 2) && x * x + y * y < 0.6 && rad <= 40 && (face == 1 ? mo.vel.z <= 0.01 : mo.vel.z > 0);
			}
			if (go && mo.reactiontime > 0 && mo.player) go = false;
			if (go) { Send(mo, d); }
		}
		seen.Move(now); seenD.Move(nowD);
	}
	static Vector3 Ways(Actor mo) { return (cos(mo.angle), sin(mo.angle), 0); }

	bool Send(Actor mo, Vector3 d)
	{
		Vector3 v = Thru(mo.vel), look = Thru(Ways(mo)), at;
		double rad = mo.bMissile ? 0 : mo.radius, turn;
		double x = d dot R, y = d dot U;
		if (mo.bMissile)
		{
			at = other.pos + (other.F cross other.U) * x + other.U * y + other.F * (4 + mo.radius) - (0, 0, mo.height * 0.5);
		}
		else if (other.face == 0)
		{
			double feet = face == 0 ? clamp(mo.pos.z - (pos.z - HALF_H), 0, HALF_H * 2 - min(mo.height, HALF_H * 2)) : 2;
			at = other.pos + (other.F cross other.U) * clamp(x, -HALF_W + 4, HALF_W - 4) + other.F * (rad * 1.42 + 2.5); at.z = other.pos.z - HALF_H + feet;
			double fl = mo.GetZAt(at.x, at.y, 0, GZF_ABSOLUTEPOS); if (at.z < fl) at.z = fl;
			if (v dot other.F < 1.5) v += other.F * (1.5 - (v dot other.F));
		}
		else if (other.face == 1)
		{
			at = other.pos + (0, 0, 3);
			double up = max(v dot other.F, 9); v = other.F * up + other.U * max(4.5, v dot other.U);      // up and off to one side, or he would fall straight back in
		}
		else at = other.pos - (0, 0, mo.height + 2);
		if (face != 0 && other.face != 0) look = Ways(mo);
		turn = look.xy.Length() > 0.15 ? RSQPG_Geo.Yaw(look) : other.face == 0 ? RSQPG_Geo.Yaw(other.F) : mo.angle;
		// is there room on the other side?
		if (!mo.bMissile)
		{
			Vector3 old = mo.pos; double oa = mo.angle; bool ok;
			mo.SetXYZ(at); ok = level.IsPointInLevel(at) && mo.TestMobjLocation(); mo.SetXYZ(old);
			if (!ok)
			{
				if (mo.player && level.maptime % 20 == 0) mo.A_StartSound("rsqpg/no", CHAN_AUTO, 0, 0.6);
				return false;
			}
		}
		int cool = mo.reactiontime;
		if (mo.player)
		{
			mo.Teleport(at, turn, TELF_KEEPVELOCITY | TELF_KEEPHEIGHT); mo.reactiontime = 0;      // in VR only the engine's own teleport turns him
			if ((mo.pos - at).Length() > 1) mo.SetOrigin(at, false);
			PlayerPawn(mo).player.vel = v.xy; RSQPG_Buzzer.Start(mo, 0, 0.5, 6); RSQPG_Buzzer.Start(mo, 1, 0.5, 6);
			mo.A_StartSound("rsqpg/through", CHAN_AUTO, CHANF_LOCAL, 0.9);
		}
		else
		{
			mo.SetOrigin(at, false); mo.angle = turn;
			if (mo.bMissile) { mo.pitch = RSQPG_Geo.Pit(v); mo.angle = RSQPG_Geo.Yaw(v); }
			else other.A_StartSound("rsqpg/through", CHAN_AUTO, 0, 0.7);
		}
		mo.vel = v; mo.ClearInterpolation(); if (!mo.bMissile) { other.Sparks(16, 1.6); Sparks(10, -1.2); }
		int k = other.seen.Find(mo); if (k == other.seen.Size()) { other.seen.Push(mo); other.seenD.Push(-99); }
		if (rsqpg_debug) Console.Printf("RSQPG through %d: %s to %.0f,%.0f,%.0f facing %.0f going %.1f,%.1f,%.1f", kind, mo.GetClassName(), at.x, at.y, at.z, turn, v.x, v.y, v.z);
		return true;
	}

	States
	{
	Spawn:
		PGPN A -1;
		Stop;
	Names:
		PGPA ABC 0; PGPB ABC 0;
		Stop;
	}
}

// its burning edge
class RSQPG_Rim : Actor
{
	RSQPG_Portal host;
	Default { +NOINTERACTION +NOGRAVITY +DONTSPLASH +BRIGHT RenderStyle "Translucent"; Alpha 0.999; Radius 1; Height 1; }
	override void Tick() { if (!host) Destroy(); }
	States { Spawn: PGRA A -1; Stop; Names: PGRB A 0; Stop; }
}
