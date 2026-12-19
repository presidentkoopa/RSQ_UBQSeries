// RSQ Ballistics: RICOCHETS, AND SHOTS THROUGH THIN COVER. Both are a second, weaker shot fired for the player from
// where the first one stopped, by an RSQBL_Shooter whose target is the player: the engine does everything a shot does
// (the gun's own puff, blood, damage type and decal), the damage and the kill are the player's (LAF_TARGETISSOURCE, as
// the weapon sets' flying round delivers its hit), and core.zs gives its landing a hole and dust and nothing more: a
// second shot never bounces or goes through cover again. Proved on the rig 2026-12-19 on Doom 2 and on Brutal Doom 22.
//
// A RICOCHET. A shot that meets a surface at a shallow angle (under GLANCE degrees, GLANCE_HARD on metal and machines)
// skips off at the mirrored angle with half its damage, a line of sparks along its flight and the ricochet's whine.
// No more than RIC_TIC a tic for one player: a shotgun's nine pellets down a wall are a few skips, not nine.
//
// THROUGH COVER. A shot that meets a WALL is walked on through it, 2 units at a time, to the first open air: the room
// on the far side of a pillar, a thin wall or a shut door. A light round goes through 12 units, a heavier one 24, the
// heaviest rsqbl_cover_max (40). What comes out carries 60% of the damage for the rest of the shot's reach, and leaves
// its hole and its dust on the far face. No more than COV_TIC a tic for one player.

extend class RSQBL_Handler
{
	const GLANCE = 16.0;
	const GLANCE_HARD = 24.0;
	const RIC_TIC = 3;
	const COV_TIC = 4;
	int ricTic[MAXPLAYERS], ricN[MAXPLAYERS], covTic[MAXPLAYERS], covN[MAXPLAYERS];

	// one more shot for the player: from an exact point, along an exact line
	void Again(Actor owner, Vector3 from, Vector3 dir, double reach, int dmg)
	{
		let g = Actor.Spawn('RSQBL_Shooter', from);
		if (!g) return;
		g.target = owner;
		g.Species = owner.GetSpecies();
		class<Actor> puff = prePuff;
		if (!puff) puff = "BulletPuff";
		Name dt = preType;
		// the shooter must not be hit by a shot that starts in his own box (a wall at arm's length)
		bool was = owner.bShootable;
		owner.bShootable = false;
		inAgain = true;         // react.zs: a kill this makes is a trick kill
		g.LineAttack(VectorAngle(dir.x, dir.y), reach, -asin(clamp(dir.z, -1, 1)), max(1, dmg), dt, puff,
			LAF_ABSPOSITION | LAF_TARGETISSOURCE | LAF_NORANDOMPUFFZ, null, from.z, from.x, from.y);
		inAgain = false;
		owner.bShootable = was;
	}

	bool TryRicochet(Actor owner, Vector3 hp, Vector3 n, Vector3 dir, Name mat, int dmg)
	{
		if (!rsqbl_ricochet || !owner.player) return false;
		double dn = dir dot n;
		double graze = asin(clamp(abs(dn), 0, 1));
		if (graze >= (Hard(mat) ? GLANCE_HARD : GLANCE)) return false;
		int pn = owner.PlayerNumber();
		if (ricTic[pn] != level.maptime) { ricTic[pn] = level.maptime; ricN[pn] = 0; }
		if (ricN[pn] >= RIC_TIC) return false;
		ricN[pn]++;
		Vector3 r = dir - 2 * dn * n;
		Vector3 from = hp + n * 2;
		// where the skip will land, for the line of sparks (the same trace the shot is about to make, through things)
		FLineTraceData tr;
		owner.LineTrace(VectorAngle(r.x, r.y), 1024, -asin(clamp(r.z, -1, 1)), TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr);
		Streak(from, tr.HitType == TRACE_HitNone ? from + r * 1024 : tr.HitLocation);
		if (Flash(from + n * 4, 0xFFC060, 150, 3)) Sparks(from, r, 6, 3.0);
		// the whine: the weapon sets' own impact pack plays one on a glance; without them, ours
		Name hitName = 'RSQ_Hit';
		class<Object> setHit = hitName;
		if (!setHit || rsqbl_impacts)
		{
			let ping = Actor.Spawn('RSQBL_Ping', from);
			if (ping) ping.A_StartSound("rsqbl/ricochet", CHAN_AUTO, CHANF_OVERLAP, 1.0, ATTN_NORM);
		}
		int save = preDmg;      // (the shot about to be fired passes through WorldHitscanPreFired and sets these again)
		Again(owner, from, r, 1024, max(1, dmg / 2));
		preDmg = save;
		Say(String.Format("ricochet: a shot met %s at %.0f degrees and skipped off with %d damage", mat, graze, max(1, dmg / 2)));
		return true;
	}

	bool TryCover(Actor owner, Vector3 hp, Vector3 n, Vector3 dir, Name mat, int dmg)
	{
		if (!rsqbl_cover || !owner.player) return false;
		int pn = owner.PlayerNumber();
		if (covTic[pn] != level.maptime) { covTic[pn] = level.maptime; covN[pn] = 0; }
		if (covN[pn] >= COV_TIC) return false;
		double thick = dmg < 12 ? 12 : dmg < 30 ? 24 : clamp(rsqbl_cover_max, 8, 64);
		Vector3 q;
		double s = 2;
		bool open = false;
		for (; s <= thick; s += 2)
		{
			q = hp + dir * s;
			if (!level.IsPointInLevel(q)) continue;
			Sector sec = level.PointInSector(q.xy);
			if (!sec) continue;
			if (q.z > sec.floorplane.ZAtPoint(q.xy) + 1 && q.z < sec.ceilingplane.ZAtPoint(q.xy) - 1) { open = true; break; }
		}
		if (!open) return false;
		covN[pn]++;
		int rest = max(1, int(dmg * 0.6));
		// the far face: its hole and its dust
		if (rsqbl_holes) AddMark(q - dir * 1.6, Hard(mat) ? MK_SCAR : MK_PIT, MarkSize(rest));
		if (rsqbl_dust) Dust(q + dir * 4, dir, mat, rest);
		double reach = clamp(preDist > 0 ? preDist : 2048, 64, 4096);
		int save = preDmg;
		Again(owner, q + dir * 0.5, dir, reach, rest);
		preDmg = save;
		Say(String.Format("cover: a shot went through %.0f units of %s and came out with %d damage", s, mat, rest));
		return true;
	}
}
