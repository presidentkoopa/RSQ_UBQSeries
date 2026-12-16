// THRALLS COME BACK EACH LIFE (owner 2026-12-15 01:34: "should we bring the thralls back between lives? some of these thralls
// drop instantly and it's like they don't even matter"; 01:36 "yes"): a Boss (not a Big Boss, who comes alone) that loses a
// life calls a fresh wave of its thralls, TWO EACH LIFE (owner 2026-12-15 10:21: "do we need all thralls spawning between
// lives or diminishing numbers of them? how about every life spawns 2 thralls"; rsqmb_thrall_wave_n; until then one fewer
// each life: 2 at its second life, 1 at its third), in the dead thralls' places, so never more alive than it landed
// with: with fewer than two dead, fewer come; on its list, each of its own class, beamed in (RSQ VisualRewards' V1, else teleport fog)
// 128 to 320 units from the Boss where you can see it, boosted as the first wave was (Boost, the thrall health). They give
// it no Champion power back.
// THEY COME BACK BOOSTED LEGENDARY CHAMPIONS (owner 2026-12-15 10:40: "miniboss thralls don't come back as boosted
// legendary champions, they should"). Legendary they were (Boost: LegenDoom's guaranteed pickup); a Champion only by
// luck, since the first wave's is forced by Champions' own Override Chance held at 256 through the arrival (bossfight.zs
// ChampForce) and nothing held it for a wave. Now a wave holds it too: asked for when the life is lost, the thralls
// land CHAMP_LEAD tics on (a server cvar takes a tic to bite), Champions rolls on each as it spawns, and CHAMP_AT tics
// after that any it did not take gets a colour token by name (ChampionFallback), as a landing thrall does. Thrall Waves (rsqmb_thrall_waves, on) on RSQ Boss's page.

extend class RSQMB_Boss
{
	Array<Name> thrCls;    // each thrall's class as it was bound (handler.zs), the wave sends the same
	int wavesSent;
	int wavePendAt;        // the tic a wave asked for lands (0 none)
	int waveFbAt;          // the tic its thralls get the Champion fallback (0 none)
	Array<Actor> waveNew;  // the thralls of the wave just landed
	int waveRiseUntil;     // its thralls are rising, hidden, until they have or this tic (0 none: PreRise)
}

// RISEN BEFORE IT IS SEEN (owner 2026-12-16 10:11-10:12: "EVERYBODY TELEPORTS IN, THERE'S A BEAT AND THEN THEY BOOST";
// "SECOND WAVE THRALLS ARE NOT BOOSTED EITHER"). A thrall is legendary as it lands, but LegenDoom's boost -- its rise at
// half health: the full heal and the stat boost, and with Champions' Dormant on the Champion's look, powers and our aura,
// which wake only then -- came at the bind (boss.zs ARRIVE RISEN, the whole squad once the Boss had landed), so each
// thrall stood plain until the Boss came; a wave's never rose at all. Now each one is made to rise as it lands, while it
// is still hidden and held (dormant), and is shown only once it has risen (or after RISE_MAX tics): the first you see of it
// is the boosted legendary Champion. The same rule as boss.zs RiseOne (taken to 2, LegenDoom raises it the next tic by
// its own rules, its own health given back if that was more), kept here per monster so it needs no Boss yet.
extend class RSQMB_Handler
{
	const RISE_MAX = 12;
	Array<Actor> riseWho;
	Array<int> riseHp;
	// begin: true if it has to rise (a LegenDoom legendary not transformed, with a LegenDoom that rises it)
	bool PreRise(Actor a)
	{
		if (!a || a.health <= 2 || a.CountInv("LDLegendaryMonsterToken") <= 0 || a.CountInv("LDLegendaryMonsterTransformed") > 0) return false;
		let lm = RSQMB_CvKeep.Find("LD_legendarymonsters");
		if (lm && lm.GetInt() != 1) return false;
		if (riseWho.Find(a) < riseWho.Size()) return true;
		riseWho.Push(a); riseHp.Push(a.health);
		a.health = 2;
		if (debug) Console.Printf("RSQMB rise on landing: %s taken to 2 for LegenDoom to raise it, hidden until it has", a.GetClassName());
		return true;
	}
	// has it risen (its health given back if it had more); force: the wait is over, give it back whatever happened
	bool PreRisen(Actor a, bool force = false)
	{
		int k = riseWho.Find(a);
		if (k == riseWho.Size()) return true;
		if (!a) { riseWho.Delete(k); riseHp.Delete(k); return true; }
		bool up = a.CountInv("LDLegendaryMonsterTransformed") > 0;
		if (!up && !force) return false;
		if (a.health > 0 && a.health < riseHp[k]) a.health = riseHp[k];
		if (debug) Console.Printf("RSQMB rise on landing: %s %s, health %d", a.GetClassName(), up ? "risen" : "NOT risen (shown anyway)", a.health);
		riseWho.Delete(k); riseHp.Delete(k);
		return true;
	}
}

extend class RSQMB_Handler
{
	int waveForceUntil;    // Champions' Override Chance is held at 256 until this tic for a wave (ChampGuard)
	void ThrallWave(RSQMB_Boss b)
	{
		if (!b || !b.mb || b.big || b.thr.Size() == 0 || !CI('rsqmb_thrall_waves', 1)) return;
		b.wavesSent++;
		if (!Loaded("champion_Token")) { WaveLand(b); return; }
		waveForceUntil = level.maptime + CHAMP_LEAD + CHAMP_AT + 2;
		ChampForce(true);
		b.wavePendAt = level.maptime + CHAMP_LEAD;
	}
	// fight.zs FightTick, every tic, each Boss
	void WaveStep(RSQMB_Boss b)
	{
		int now = level.maptime;
		if (b.wavePendAt > 0 && now >= b.wavePendAt) { b.wavePendAt = 0; WaveLand(b); b.waveFbAt = now + CHAMP_AT; }
		if (b.waveFbAt > 0 && now >= b.waveFbAt)
		{
			b.waveFbAt = 0;
			int made = 0;
			for (int i = 0; i < b.waveNew.Size(); i++) if (b.waveNew[i] && b.waveNew[i].health > 0) { if (!IsChampion(b.waveNew[i])) made++; ChampionFallback(b.waveNew[i]); }
			// risen before it is seen (above): each rises now, hidden; shown when all have (or RISE_MAX)
			for (int i = 0; i < b.waveNew.Size(); i++) PreRise(b.waveNew[i]);
			b.waveRiseUntil = now + RISE_MAX;
			if (debug) Console.Printf("RSQMB thrall wave t%d: %d back, %d of them given a Champion colour by name (the rest Champions took itself), rising", now, b.waveNew.Size(), made);
		}
		if (b.waveRiseUntil > 0)
		{
			bool all = true;
			for (int i = 0; i < b.waveNew.Size(); i++) if (b.waveNew[i] && !PreRisen(b.waveNew[i], now >= b.waveRiseUntil)) all = false;
			if (!all) return;
			b.waveRiseUntil = 0;
			let vr = VrService();
			for (int i = 0; i < b.waveNew.Size(); i++)
			{
				let wa = b.waveNew[i];
				if (!wa) continue;
				int ci = ChampIconOf(wa);
				WaveReveal(wa, ci >= 0 ? ChampRGB(ci) : ColourOf(wa, b.idx), vr);
			}
			if (debug) Console.Printf("RSQMB thrall wave t%d: %d shown, risen", now, b.waveNew.Size());
			b.waveNew.Clear();
		}
	}
	// a wave's thrall shown: its beam (RSQ VisualRewards hides it until the beam's reveal), else teleport fog
	void WaveReveal(Actor a, int col, Service vr)
	{
		if (!a) return;
		a.bInvisible = false;
		int r = vr ? vr.GetInt("beam", "v1", col, 1.0, a, 'thrall') : 0;
		if (r <= 0) { Actor.Spawn("TeleportFog", a.pos, ALLOW_REPLACE); a.A_StartSound("misc/teleport", CHAN_AUTO, 0, 1.0, 0.4); }
	}
	void WaveLand(RSQMB_Boss b)
	{
		if (!b || !b.mb || b.done) return;
		b.waveNew.Clear();
		int want = clamp(CI('rsqmb_thrall_wave_n', 2), 1, 8);   // two a life (2026-12-15); only dead thralls' places are filled
		PlayerPawn p = null;
		double best = 1e9;
		for (int k = 0; k < MAXPLAYERS; k++)
			if (playeringame[k] && players[k].mo && players[k].mo.health > 0 && b.mb.Distance3D(players[k].mo) < best) { p = players[k].mo; best = b.mb.Distance3D(p); }
		let vr = VrService();
		int sent = 0;
		for (int i = 0; i < b.thr.Size() && sent < want; i++)
		{
			if (b.thrState[i] == RSQMB_Boss.ST_ALIVE || i >= b.thrCls.Size()) { if (debug) Console.Printf("RSQMB thrall wave: thrall %d %s", i, i >= b.thrCls.Size() ? "has no class kept" : "is alive"); continue; }
			class<Actor> c = b.thrCls[i];
			if (!c) { if (debug) Console.Printf("RSQMB thrall wave: thrall %d's class %s is gone", i, b.thrCls[i]); continue; }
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
			if (!a) { if (debug) Console.Printf("RSQMB thrall wave: thrall %d (%s): no room in sight 128-320 from the Boss in 20 tries", i, c.GetClassName()); continue; }
			if (p) a.angle = a.AngleTo(p);
			a.GiveInventoryType("RSQMB_Called");
			int col = ColourOf(a, b.idx);
			Boost(a, false, col);
			a.health = max(1, int(a.health * ThrallHpMult()));
			let tok = RSQMB_Thrall(a.GiveInventoryType("RSQMB_Thrall"));
			if (tok) tok.boss = b;
			b.thr[i] = a;
			b.waveNew.Push(a);
			b.thrState[i] = RSQMB_Boss.ST_ALIVE;
			if (i < b.thrPeak.Size()) b.thrPeak[i] = a.health;
			// HIDDEN UNTIL IT IS DRESSED (owner 2026-12-15 19:48: "thralls spawn in and then boost instead of being boosted
			// legendaries when spawned"). A wave's thrall stood there plain for the CHAMP_AT tics Champions takes to dress
			// it, then changed in front of you. Now it is hidden as it lands, as the first wave's are (bossfight.zs Land),
			// and its beam is asked for when it is dressed (WaveStep), in its Champion colour: the first you see of it is
			// the boosted legendary Champion. Without Champions there is nothing to wait for: the beam comes at once.
			if (Loaded("champion_Token")) a.bInvisible = true;
			else WaveReveal(a, col, vr);
			sent++;
		}
		if (debug) Console.Printf("RSQMB thrall wave t%d: boss %d's life %d: %d of %d thralls back", level.maptime, b.idx, b.wavesSent + 1, sent, want);
	}
}
