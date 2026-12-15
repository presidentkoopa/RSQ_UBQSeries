// THRALLS COME BACK EACH LIFE (owner 2026-12-15 01:34: "should we bring the thralls back between lives? some of these thralls
// drop instantly and it's like they don't even matter"; 01:36 "yes"): a Boss (not a Big Boss, who comes alone) that loses a
// life calls a fresh wave of its thralls, one fewer each life (3 thralls: 2 at its second life, 1 at its third; never under
// 1), in the dead thralls' places on its list, each of its own class, beamed in (RSQ VisualRewards' V1, else teleport fog)
// 128 to 320 units from the Boss where you can see it, boosted as the first wave was (Boost, the thrall health). They give
// it no Champion power back. Thrall Waves (rsqmb_thrall_waves, on) on RSQ Boss's page.

extend class RSQMB_Boss
{
	Array<Name> thrCls;    // each thrall's class as it was bound (handler.zs), the wave sends the same
	int wavesSent;
}

extend class RSQMB_Handler
{
	void ThrallWave(RSQMB_Boss b)
	{
		if (!b || !b.mb || b.big || b.thr.Size() == 0 || !CI('rsqmb_thrall_waves', 1)) return;
		b.wavesSent++;
		int want = max(1, b.thrCls.Size() - b.wavesSent);   // (thrCls: the thralls it landed with; total and thr grow with swaps)
		PlayerPawn p = null;
		double best = 1e9;
		for (int k = 0; k < MAXPLAYERS; k++)
			if (playeringame[k] && players[k].mo && players[k].mo.health > 0 && b.mb.Distance3D(players[k].mo) < best) { p = players[k].mo; best = b.mb.Distance3D(p); }
		let vr = VrService();
		int sent = 0;
		for (int i = 0; i < b.thr.Size() && sent < want; i++)
		{
			if (b.thrState[i] == RSQMB_Boss.ST_ALIVE || i >= b.thrCls.Size()) continue;
			class<Actor> c = b.thrCls[i];
			if (!c) continue;
			Actor a = null;
			for (int tries = 0; tries < 20 && !a; tries++)
			{
				double ang = frandom[rsqmbwave](0, 360), d = frandom[rsqmbwave](128, 320);
				Vector3 at = (b.mb.pos.xy + (cos(ang), sin(ang)) * d, b.mb.pos.z);
				if (!level.IsPointInLevel(at)) continue;
				let s = Actor.Spawn(c, at, NO_REPLACE);
				if (!s) continue;
				if (!s.bFLOAT && !s.bNOGRAVITY) s.SetZ(s.floorz);
				if (!s.TestMobjLocation() || (p && !s.CheckSight(p, SF_IGNOREVISIBILITY))) { s.ClearCounters(); s.Destroy(); continue; }
				a = s;
			}
			if (!a) continue;
			if (p) a.angle = a.AngleTo(p);
			a.GiveInventoryType("RSQMB_Called");
			int col = ColourOf(a, b.idx);
			Boost(a, false, col);
			a.health = max(1, int(a.health * ThrallHpMult()));
			let tok = RSQMB_Thrall(a.GiveInventoryType("RSQMB_Thrall"));
			if (tok) tok.boss = b;
			b.thr[i] = a;
			b.thrState[i] = RSQMB_Boss.ST_ALIVE;
			if (i < b.thrPeak.Size()) b.thrPeak[i] = a.health;
			int r = vr ? vr.GetInt("beam", "v1", col, 1.0, a, 'thrall') : 0;
			if (r <= 0) { Actor.Spawn("TeleportFog", a.pos, ALLOW_REPLACE); a.A_StartSound("misc/teleport", CHAN_AUTO, 0, 1.0, 0.4); }
			sent++;
		}
		if (debug) Console.Printf("RSQMB thrall wave t%d: boss %d's life %d: %d of %d thralls back", level.maptime, b.idx, b.wavesSent + 1, sent, want);
	}
}
