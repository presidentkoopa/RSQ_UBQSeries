// RSQ Ballistics: BULLETS IN FLIGHT. Every damaging projectile a player or a monster fires is followed from its first
// tic (Brutal Doom's and XMVE's monster bullets are real projectiles, 50 to 100 units a tic; RSQ Optimization's round
// that stands in for one far from you is followed by name).
//
// NEAR MISSES. Each tic the straight line a monster's bullet has just flown is tested against each player's head, the
// LINE and not the point: at 50 units a tic a bullet is never "near" on any one tic. When it has gone past, its closest
// pass decides: under NEAR_CRACK a crack, under NEAR_WHIZ a whiz, played at the point of the pass so it is heard on the
// side it went by, and a tick in both hands (player.bonuscount, the engine's own pickup tick: survey 27, 8.4 D). A
// bullet that ended in you is a hit, never a near miss. RSQ SlowMo does the same for its own slow rounds in slow
// motion, with the same recordings; this is every bullet at full speed. Proved on the rig 2026-12-19: 12 Brutal Doom
// monster bullets aimed 25 to 60 units beside the head, each measured within 1 unit, on the right side.
// A monster's HITSCAN that misses is tested the same way, along its whole line (HitscanNear).
// The head is the pawn's place and the player's view height: game state, the same on every machine.
//
// WHERE IT LANDS. When a followed projectile stops being one, the last stretch of its flight is traced: a wall, floor
// or ceiling there takes a hole (soot for a rocket, grenade, plasma or BFG ball) and dust. A player's own bullets that
// are projectiles (the weapon sets' guns with True Bullets off, plasma, rockets) land the same way.

extend class RSQBL_Handler
{
	const FL_MAX = 160;
	const NEAR_WHIZ = 64.0;
	const NEAR_CRACK = 26.0;
	const NEAR_REST = 3;            // tics between two near-miss sounds for one player

	Array<Actor> flAct;
	Array<double> flX, flY, flZ, flVx, flVy, flVz, flMin, flCx, flCy, flCz;
	Array<int> flKind;              // bit 0: a monster's; bit 1: burns (soot); bit 2: its near miss is said
	Array<int> flDmg;
	int nearAt[MAXPLAYERS];

	static bool Burns(Actor a)
	{
		String cn = a.GetClassName();
		cn = cn.MakeLower();
		return cn.IndexOf("rocket") >= 0 || cn.IndexOf("grenade") >= 0 || cn.IndexOf("missile") >= 0 || cn.IndexOf("plasma") >= 0
			|| cn.IndexOf("bfg") >= 0 || cn.IndexOf("fire") >= 0 || cn.IndexOf("flame") >= 0;
	}

	void Track(Actor t)
	{
		if (!t || !t.target || flAct.Size() >= FL_MAX) return;
		bool round = t.GetClassName() == 'RSQGO_Round';
		if (!t.bMissile && !round) return;
		bool mon = t.target.bIsMonster && !t.target.player;
		if (!mon && !t.target.player) return;
		if (t.bNoInteraction && !round) return;
		if (t.DamageType == 'Trample' || MeleeName(t)) return;
		int dmg = round ? 8 : t.GetMissileDamage(0, 1);
		if (dmg <= 0) return;
		flAct.Push(t);
		flX.Push(t.pos.x); flY.Push(t.pos.y); flZ.Push(t.pos.z);
		flVx.Push(t.vel.x); flVy.Push(t.vel.y); flVz.Push(t.vel.z);
		flMin.Push(1e9); flCx.Push(0); flCy.Push(0); flCz.Push(0);
		flKind.Push((mon ? 1 : 0) | (Burns(t) ? 2 : 0));
		flDmg.Push(dmg);
	}

	void Drop(int k)
	{
		flAct.Delete(k); flX.Delete(k); flY.Delete(k); flZ.Delete(k); flVx.Delete(k); flVy.Delete(k); flVz.Delete(k);
		flMin.Delete(k); flCx.Delete(k); flCy.Delete(k); flCz.Delete(k); flKind.Delete(k); flDmg.Delete(k);
	}

	// the crack or the whiz, at the point of the pass, and the tick in the hands
	void NearMiss(int pn, Vector3 at, double dist, String what)
	{
		if (level.maptime - nearAt[pn] < NEAR_REST) return;
		nearAt[pn] = level.maptime;
		let ping = Actor.Spawn('RSQBL_Ping', at);
		if (ping) ping.A_StartSound(dist < NEAR_CRACK ? "rsqbl/crack" : "rsqbl/whiz", CHAN_AUTO, CHANF_OVERLAP, 1.0, ATTN_STATIC);
		players[pn].bonuscount = max(players[pn].bonuscount, 2);
		Say(String.Format("near miss: %s passed player %d at %.0f units (%s)", what, pn, dist, dist < NEAR_CRACK ? "crack" : "whiz"));
	}

	// a monster's hitscan from a to b: did its line pass a head it did not hit?
	void HitscanNear(Actor shooter, Vector3 a, Vector3 b)
	{
		if (!rsqbl_nearmiss) return;
		Vector3 seg = level.Vec3Diff(a, b);
		double sl = seg.Length();
		if (sl < 64) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo || players[i].mo == shooter || players[i].mo.health <= 0) continue;
			let mo = players[i].mo;
			Vector3 head = (mo.pos.xy, players[i].viewz);
			Vector3 rel = level.Vec3Diff(a, head);
			double t = (rel dot seg) / (sl * sl);
			if (t <= 0.02 || t >= 1) continue;          // it stopped short of the head, or started beside it
			Vector3 c = a + seg * t;
			double d = level.Vec3Diff(c, head).Length();
			if (d >= NEAR_WHIZ) continue;
			// where it ended: in this player (a hit), or on past them (a miss)
			Vector3 e2 = level.Vec3Diff(b, mo.pos + (0, 0, mo.height * 0.5));
			if (abs(e2.x) < mo.radius + 8 && abs(e2.y) < mo.radius + 8 && abs(e2.z) < mo.height * 0.5 + 8) continue;
			NearMiss(i, c, d, "a hitscan");
		}
	}

	void FlightTick()
	{
		for (int k = flAct.Size() - 1; k >= 0; k--)
		{
			Actor a = flAct[k];
			bool live = a && (a.bMissile || a.GetClassName() == 'RSQGO_Round');
			Vector3 p0 = (flX[k], flY[k], flZ[k]);
			Vector3 v0 = (flVx[k], flVy[k], flVz[k]);
			if (live)
			{
				Vector3 seg = level.Vec3Diff(p0, a.pos);
				double sl = seg.Length();
				if ((flKind[k] & 5) == 1 && rsqbl_nearmiss && sl > 0.5)
				{
					for (int i = 0; i < MAXPLAYERS; i++)
					{
						if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
						let mo = players[i].mo;
						Vector3 head = (mo.pos.xy, players[i].viewz);
						Vector3 rel = level.Vec3Diff(p0, head);
						double t = (rel dot seg) / (sl * sl);
						double tc = clamp(t, 0, 1);
						Vector3 c = p0 + seg * tc;
						double d = level.Vec3Diff(c, head).Length();
						if (d < flMin[k]) { flMin[k] = d; flCx[k] = c.x; flCy[k] = c.y; flCz[k] = c.z; }
						// gone past this head on this tic's line, still flying: the pass is over
						if (t < 1 && t >= 0 && flMin[k] < NEAR_WHIZ)
						{
							flKind[k] |= 4;
							NearMiss(i, (flCx[k], flCy[k], flCz[k]), flMin[k], a.GetClassName());
							break;
						}
					}
				}
				flX[k] = a.pos.x; flY[k] = a.pos.y; flZ[k] = a.pos.z;
				if (a.vel.Length() > 0.5) { flVx[k] = a.vel.x; flVy[k] = a.vel.y; flVz[k] = a.vel.z; }
				continue;
			}
			// it stopped: what is along the last stretch of its flight?
			double sp = v0.Length();
			if (sp > 4 && (rsqbl_holes || rsqbl_dust) && ((flKind[k] & 1) == 0 || rsqbl_monsters))
			{
				Actor who = a;          // (any actor will do: the trace passes through things and meets only the map)
				for (int i = 0; !who && i < MAXPLAYERS; i++) if (playeringame[i]) who = players[i].mo;
				if (who)
				{
					Vector3 dir = v0 / sp;
					Vector3 from = p0 - dir * min(sp, 24.0);
					FLineTraceData tr;
					who.LineTrace(VectorAngle(dir.x, dir.y), min(sp, 24.0) + sp + 24, -asin(clamp(dir.z, -1, 1)), TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, tr);
					bool ok, flat;
					Vector3 n;
					[ok, n, flat] = Face(tr);
					// a projectile that died in a monster or a player is not at a wall: only a surface near where it stopped
					Vector3 ended = a ? a.pos : p0;
					if (ok && level.Vec3Diff(tr.HitLocation, ended).Length() < sp + 24 && !(flat && tr.HitTexture == skyflatnum))
					{
						if (!surf) { surf = new('RSQBL_Surfaces'); surf.Load(); }
						Name mat = surf.Of(tr.HitTexture, flat);
						if (!Wet(mat))
						{
							bool burn = (flKind[k] & 2) != 0;
							if (rsqbl_holes)
							{
								if (burn) AddScorch(tr.HitLocation - n * 0.4, n);
								else AddMark(tr.HitLocation - n * 0.4, Hard(mat) ? MK_SCAR : MK_PIT, MarkSize(flDmg[k]));
							}
							if (rsqbl_dust) Dust(tr.HitLocation + n * 3, n, mat, flDmg[k]);
							// room.zs: a bullet's chunk, a lamp, the dust in your face (a blast has its own look: the Grenade mod's)
							if (!burn)
							{
								Actor by = null;
								if ((flKind[k] & 1) == 0) for (int i = 0; !by && i < MAXPLAYERS; i++) if (playeringame[i] && a && a.target == players[i].mo) by = players[i].mo;
								Struck(by, tr.HitLocation, n, mat, flDmg[k], false, (flKind[k] & 1) != 0, tr.HitTexture);
								Fixture(tr);
							}
						}
					}
				}
			}
			Drop(k);
		}
	}
}
