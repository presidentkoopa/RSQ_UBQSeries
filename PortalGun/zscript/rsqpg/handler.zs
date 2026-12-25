class RSQPG_Handler : EventHandler
{
	RSQPG_Portal gate[MAXPLAYERS * 2], last[MAXPLAYERS]; bool again;
	static RSQPG_Handler Get() { return RSQPG_Handler(EventHandler.Find("RSQPG_Handler")); }

	static bool ShutAll(PlayerPawn p)
	{
		let h = Get(); int n = p.PlayerNumber(); if (!h || n < 0) return false; bool any = false;
		for (int k = 0; k < 2; k++) if (h.gate[n * 2 + k]) { h.gate[n * 2 + k].Close(); h.gate[n * 2 + k] = null; any = true; }
		return any;
	}
	static bool Put(PlayerPawn p, int k, Vector3 from, Vector3 way, Vector3 mouth = (0, 0, 0))
	{
		let h = Get(); int n = p.PlayerNumber(); if (!h || n < 0) return false;
		FLineTraceData t; RSQPG_Geo.Trace(p, from, way, 8192, t);
		Vector3 F, U, at = t.HitLocation; int face = -1;
		if (t.HitTexture != skyflatnum)
		{
			if (t.HitType == TRACE_HitWall && t.HitLine) { Vector2 l = t.HitLine.delta.Unit(); F = (l.y, -l.x, 0); if (F dot way > 0) F = -F; U = (0, 0, 1); face = 0; }
			else if (t.HitType == TRACE_HitFloor || t.HitType == TRACE_HitCeiling)
			{
				face = t.HitType == TRACE_HitFloor ? 1 : 2; F = (0, 0, face == 1 ? 1 : -1);
				double a = round(RSQPG_Geo.Yaw(way) / 90.0) * 90.0; U = (cos(a), sin(a), 0); if (face == 2) U = -U;
			}
		}
		bool ok = false; Vector3 to = at;
		if (face >= 0) { Vector3 R = (-F) cross U; [ok, to] = RSQPG_Portal.Fit(p, at, F, R, U, face); }
		// not into the other one
		let o = h.gate[n * 2 + 1 - k];
		if (ok && o && !o.bDestroyed && (o.F dot F) > 0.9)
		{
			Vector3 d = to - o.pos;
			if (abs(d dot F) < 8 && abs(d dot o.R) < RSQPG_Portal.HALF_W * 2 && abs(d dot o.U) < RSQPG_Portal.HALF_H * 2)
			{
				double side = (d dot o.R) < 0 ? -1 : 1; Vector3 q = to + o.R * (side * RSQPG_Portal.HALF_W * 2 - (d dot o.R));
				if (RSQPG_Portal.Backed(p, q, F, o.R, U, 0.94)) to = q; else ok = false;
			}
		}
		if (rsqpg_debug) Console.Printf("RSQPG t%d shot %d: from %.0f,%.0f,%.0f way %.2f,%.2f,%.2f met %d at %.0f,%.0f,%.0f %s", level.maptime, k, from.x, from.y, from.z, way.x, way.y, way.z, t.HitType, at.x, at.y, at.z, ok ? String.Format("stands at %.0f,%.0f,%.0f", to.x, to.y, to.z) : "no place for it");
		if (!ok) { let f = RSQPG_Fizz(Actor.Spawn("RSQPG_Fizz", at - way * 2)); if (f) { f.kind = k; f.waits = clamp(int((at - from).Length() / 90), 1, 14); RSQPG_Bolt.Send(mouth.Length() > 0 ? mouth : from, at - way * 2, k, f.waits); } return false; }
		int i = n * 2 + k; if (h.gate[i]) h.gate[i].Close();
		let g = RSQPG_Portal(Actor.Spawn("RSQPG_Portal", to)); if (!g) return false;
		g.kind = k; g.whose = p; g.waits = clamp(int((at - from).Length() / 90), 1, 14); g.Stand(to, F, U, face);
		RSQPG_Bolt.Send(mouth.Length() > 0 ? mouth : from, to, k, g.waits); h.last[n] = g;
		h.gate[i] = g; g.other = o; if (o) o.other = g;
		return true;
	}

	// what flies: the engine keeps a missile out of its map of things, so they are listed as they are made
	Array<Actor> flying;
	override void WorldThingSpawned(WorldEvent e) { if (e.Thing && e.Thing.bMissile && e.Thing.bNoBlockmap) flying.Push(e.Thing); }
	override void WorldTick() { Give(); for (int i = flying.Size() - 1; i >= 0; i--) if (!flying[i] || !flying[i].bMissile) { flying[i] = flying[flying.Size() - 1]; flying.Pop(); } }

	// A SHOT THAT MEETS A HOLE GOES ON OUT OF THE OTHER ONE
	override bool WorldHitscanPreFired(WorldEvent e)
	{
		if (again || !e.Thing || !rsqpg_shots) return false;
		// where the engine will let it off from (p_map.cpp P_LineAttack: the event itself does not say)
		let t = e.Thing; Vector3 at, way; bool off = (e.AttackLineFlags & LAF_ISOFFHAND) != 0;
		if (e.AttackLineFlags & LAF_ABSPOSITION) { at = (e.AttackOffsetForward, e.AttackOffsetSide, e.AttackZ); way = RSQPG_Geo.Way(e.AttackAngle, e.AttackPitch); }
		else if (RSQPG_Geo.InVR(PlayerPawn(t)))
		{
			let p = PlayerPawn(t); Vector3 d = off ? p.OffhandDir(t, e.AttackAngle, e.AttackPitch) : p.AttackDir(t, e.AttackAngle, e.AttackPitch);
			at = off ? p.OffhandPos : p.AttackPos; way = RSQPG_Geo.Way(d.x, d.y);
		}
		else
		{
			double up = t.height * 0.5 - t.floorclip + (t.player ? PlayerPawn(t).AttackZOffset * t.player.crouchfactor : 8) + e.AttackZ;
			at = t.pos + (0, 0, up); way = RSQPG_Geo.Way(e.AttackAngle, e.AttackPitch);
		}
		for (int i = 0; i < gate.Size(); i++)
		{
			let g = gate[i]; if (!g || !g.Open()) continue;
			double f = -(way dot g.F); if (f < 0.02) continue;
			double far = ((at - g.pos) dot g.F) / f; if (far < 0 || far > e.AttackDistance) continue;
			Vector3 hit = at + way * far; if (!g.Inside(hit - g.pos)) continue;
			if (RSQPG_Geo.Blocked(e.Thing, at, hit - way * 3)) continue;
			let to = g.other; Vector3 d = hit - g.pos, o = g.Thru(way), q = to.pos + (to.F cross to.U) * (d dot g.R) + to.U * (d dot g.U) + to.F * 2;
			again = true;
			t.LineAttack(RSQPG_Geo.Yaw(o), e.AttackDistance - far, RSQPG_Geo.Pit(o), e.Damage, e.DamageType, e.AttackPuffType, (e.AttackLineFlags & ~LAF_OVERRIDEZ) | LAF_ABSPOSITION, null, q.z, q.x, q.y);
			again = false;
			if (rsqpg_debug) Console.Printf("RSQPG a shot went through %d", g.kind);
			return true;
		}
		return false;
	}
	// one to start with (a sentry of a game that takes everything away again gives it back: looked for on the first tics of each map)
	void Give()
	{
		if (!rsqpg_start || level.maptime < 2 || level.maptime > 40 || level.maptime % 8 != 2) return;
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo && players[i].health > 0 && !players[i].mo.FindInventory("RSQPG_Gun")) { let w = Weapon(Actor.Spawn("RSQPG_Gun")); if (w) { w.AttachToOwner(players[i].mo); } }
	}
}
// no place for one here: it spits, and is gone
class RSQPG_Fizz : Actor
{
	int kind, waits;
	Default { +NOINTERACTION +NOGRAVITY }
	override void Tick()
	{
		if (IsFrozen() || --waits > 0) return;
		for (int i = 0; i < 26; i++) A_SpawnParticle(RSQPG_Portal.Hue(kind, random(0, 2)), SPF_FULLBRIGHT, random(10, 22), frandom(1, 2.4), 0, 0, 0, 0, frandom(-2, 2), frandom(-2, 2), frandom(-1.5, 2.5), 0, 0, -0.12, 1, -1, -0.06);
		A_StartSound("rsqpg/no", CHAN_BODY, 0, 0.9); SetStateLabel("Gone"); kind = 2; waits = 999;
	}
	States { Spawn: TNT1 A -1; Stop; Gone: TNT1 A -1; Stop; }
}
