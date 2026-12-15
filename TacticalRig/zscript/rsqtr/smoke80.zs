// THE SMOKE'S PAYOFF: THE 80s ACTION MOVIE MOMENT (owner 2026-12-15 01:38-01:55: "this 80s action movie moment", not
// just slow motion). The lit cigarette's slow time (Spit in cig.zs: the smoke ends, RSQ SlowMo is asked for the Slow Mo
// Time, 15 s by default) is the window. Each part has its own row on the rig's Cigarettes page, all On by default; the
// window runs for the Slow Mo Time whether or not Smoke Slows Time is on or RSQ SlowMo is loaded (Spit with slow motion:
// the smoke ended as smoked, by a switch or a holster too; never when Cigarettes is turned off mid-smoke).
//
//   1. BOTTOMLESS MAGAZINE (rsqtr_cig_ammo)  no reloads, no ammo used. RSQTR_SmokeAmmo is the engine's own infinite-ammo
//      power (a PowerInfiniteAmmo: Weapon.DepleteAmmo / CheckAmmo and A_TakeInventory's TIF_NOTAKEINFINITE stop there,
//      so vanilla Doom's guns and every reserve a reload moves with that flag). Brutal Doom's magazines are plain Ammo
//      counters its states take by hand (A_TakeInventory("RifleAmmo", 1), no flag), the weapon sets' are their guns'
//      AmmoType1 / AmmoType2, and BD22 VR Reloaded's real magazines are RSQ_Mag_<gun> items: so every tic the counters of
//      the guns in either hand (or on their way up) never go below the highest they have been in the window (an empty one
//      gets 1 round as it is first seen, so it never needs the reload it was waiting for). A gun switched away keeps its
//      counters held. Everything by the gun's own fields and by name: no link to any weapon mod.
//   2. HARD TO KILL (rsqtr_cig_tough)  RSQTR_SmokeTough: damage taken x TOUGH_FACTOR (at least 1; a telefrag is still a
//      telefrag), and DONTTHRUST: blasts and hits do not push you. The flag goes back to what it was when the power ends.
//   3. BIG HITS (rsqtr_cig_hits)  RSQTR_SmokeHits: monsters you hit take x HITS_MULT damage (x HITS_BOSS on a boss: the
//      BOSS flag, 1000 spawn health or more, or an RSQ Miniboss), are knocked back farther (WorldThingDamaged, extra speed
//      from the hit), and a kill by a hit of HITS_GIB_SHARE of the monster's spawn health or more is a gib (its health
//      pushed under its gib health before it dies; NOEXTREMEDEATH monsters and bosses as ever). A kill buzzes the main hand.
//   4. LIT THROUGH THE SLOW TIME (rsqtr_cig_lit)  the cigarette stays in your mouth, lit, the ember glowing and smoking,
//      for the whole window; at its end it flicks out and you exhale a big puff. Off (the default since 12-15 07:58): it is spat as the slow time
//      begins (as before).
//      SMOKE SOUNDS (rsqtr_cig_sounds): the synths belong to the 2 s smoke (owner 01:56: "all the sounds i sent you end
//      at 2 seconds"; 01:57-02:00: the epic synth "when we start smoking", the drop and the pad when Glow In The Dark
//      brings the lights down, "random sounds each smoke, but non sequential"). ONE of the three each smoke, drawn as it
//      lights, never the last smoke's (kept on the pocket's token, so across levels too), each at its own time:
//        the epic synth (2.4 s, its peak at 1.46 s)          at 0.00 s, as it lights
//        the dramatic pad (2.6 s, loud at once and fading)   at 1.25 s, with the mayhem's plunge (MAYHEM_TICS = 44 tics)
//        the bass drop (the original, 2.9 s, its big note    at 1.25 s, the same
//                       in its first second)
//      (1.25 s with or without RSQ Glow In The Dark or Smoke Mayhem.) A smoke that ends sooner (Use while smoking) plays
//      the pad or the drop as the slow time begins. Owner-supplied,
//      Pixabay; local to the smoker (CHANF_LOCAL), nobody else hears them. Nothing plays as the slow time ends (the
//      exhale only).
//   5. SMOKE MAYHEM (rsqtr_cig_mayhem)  RSQ Glow In The Dark, asked by name (RSQGD_Service "event.mayhem"), 1.25 s after
//      lighting (with the drop and the pad) until the window ends: the black plunge, the map deep red and throbbing, its
//      flashes. GITD puts the player's own look back after. Without GITD nothing happens.
// Each part is fixed when the window starts (perkFlags); a level change carries what is left (the pocket's token).

class RSQTR_SmokeAmmo : PowerInfiniteAmmo
{
	Array<class<Inventory> > heldCls;     // the magazine / reserve counters held in this window
	Array<int> heldAmt;      // ...at the highest they have been

	Default { Powerup.Duration 0x7FFFFFF; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE }

	private void Hold(class<Inventory> c, bool isNew)
	{
		if (!c || !Owner) return;
		int k = heldCls.Find(c);
		int have = Owner.CountInv(c);
		if (k == heldCls.Size())
		{
			if (!isNew) return;
			int start = max(have, 1);
			heldCls.Push(c); heldAmt.Push(start);
			if (have < start) Owner.SetInventory(c, start);
			return;
		}
		if (have > heldAmt[k]) heldAmt[k] = have;
		else if (have < heldAmt[k]) Owner.SetInventory(c, heldAmt[k]);
	}

	private void Gun(Weapon w)
	{
		if (!w || RSQTR_Cig.IsProp(w)) return;
		if (w.AmmoType1) Hold(w.AmmoType1, true);
		if (w.AmmoType2) Hold(w.AmmoType2, true);
		String mag = "RSQ_Mag_" .. w.GetClassName();     // BD22 VR Reloaded's real magazine (its counters.zs), by name
		class<Inventory> mc = mag;
		if (mc) Hold(mc, true);
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!Owner || !Owner.player) return;
		if (Owner.health <= 0) { Destroy(); return; }
		let p = Owner.player;
		Gun(p.ReadyWeapon);
		Gun(p.OffhandWeapon);
		if (p.PendingWeapon != WP_NOCHANGE) Gun(p.PendingWeapon);
		for (int k = 0; k < heldCls.Size(); k++) Hold(heldCls[k], false);
	}
}

class RSQTR_SmokeTough : Powerup
{
	const TOUGH_FACTOR = 0.25;
	bool thrustWas;          // DONTTHRUST before the window

	Default { Powerup.Duration 0x7FFFFFF; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE }

	override void InitEffect()
	{
		Super.InitEffect();
		if (!Owner) return;
		thrustWas = Owner.bDONTTHRUST;
		Owner.bDONTTHRUST = true;
	}
	override void EndEffect()
	{
		Super.EndEffect();
		if (Owner) Owner.bDONTTHRUST = thrustWas;
	}
	override void DoEffect()
	{
		Super.DoEffect();
		if (Owner && Owner.health <= 0) Destroy();
	}
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (!passive || damage <= 0 || damage >= TELEFRAG_DAMAGE) return;
		newdamage = max(1, int(ceil(damage * TOUGH_FACTOR)));
	}
}

class RSQTR_SmokeHits : Powerup
{
	const HITS_MULT = 1.5;
	const HITS_BOSS = 1.15;

	Default { Powerup.Duration 0x7FFFFFF; +INVENTORY.UNDROPPABLE +INVENTORY.UNTOSSABLE }

	override void DoEffect()
	{
		Super.DoEffect();
		if (Owner && Owner.health <= 0) Destroy();
	}
	// the hit (an active modifier: "source" here is the one being hit, p_interaction.cpp DamageMobj)
	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive || damage <= 0 || damage >= TELEFRAG_DAMAGE || !source || source == Owner || !source.bISMONSTER) return;
		newdamage = int(round(damage * (RSQTR_Cig.BigFoe(source) ? HITS_BOSS : HITS_MULT)));
	}
}

extend class RSQTR_Cig
{
	const PK_AMMO = 1;
	const PK_TOUGH = 2;
	const PK_HITS = 4;
	const PK_LIT = 8;
	const PK_MAYHEM = 16;
	const PK_SND = 32;
	const MAYHEM_TICS = 44;        // 1.25 s after lighting: the owner's beat for it
	const HITS_GIB_SHARE = 0.35;   // a killing hit of this share of the monster's spawn health gibs it
	const HITS_PUSH = 8.0;         // extra knock-back: HITS_PUSH x damage / mass map units a tic (mass at least 50), capped at HITS_PUSH_MAX
	const HITS_PUSH_MAX = 14.0;
	const SND_STING = 61;          // the synths' own channels on the smoker (stopped by channel on death)
	const SND_PAD = 62;
	const SND_DROP = 63;
	const SND_RISE = 64;
	// the rise (owner 2026-12-15 02:03: the edited drop, "build up then dip and then big hit ... inhale, spit out cig, go to
	// action"): its swell is the inhale, its dip (0.86 s in) the spit, its hit (full at 1.2 s in) lands as slow time starts
	const RISE_TICS = 28;          // 0.8 s after lighting: the hit at 2.0 s

	int  perkUntil[MAXPLAYERS];    // the window's end (maptime), 0 none
	int  perkFlags[MAXPLAYERS];    // the parts on in this window (PK_*)
	Actor perkCig[MAXPLAYERS];     // the lit cigarette kept in the mouth for the window
	bool perkCigDone[MAXPLAYERS];  // ...flicked already (a new cigarette came out): not drawn again
	bool mayAsked[MAXPLAYERS];     // the beat (the pad or the drop, the mayhem) came for this smoke
	int  sndPick[MAXPLAYERS];      // this smoke's sound: 1 epic synth, 2 pad, 3 drop, 4 rise, 0 none
	bool riseDone[MAXPLAYERS];     // the rise has started for this smoke
	int  litFlags[MAXPLAYERS];     // the parts read as it lit (the drop and the mayhem's timing)

	// a boss to Big Hits: the BOSS flag, 1000 spawn health or more, or RSQ Miniboss's miniboss (by name)
	static bool BigFoe(Actor a)
	{
		if (!a) return false;
		if (a.bBOSS || a.SpawnHealth() >= 1000) return true;
		let ms = RSQTR_Lookup.Find("RSQMB_Service").Next();
		return ms && ms.GetInt("miniboss", "", 0, 0, a) == 1;
	}

	static int SmokeParts(PlayerInfo p)
	{
		int f = 0;
		if (RSQTR_Rig.Flag("rsqtr_cig_ammo", p, true)) f |= PK_AMMO;
		if (RSQTR_Rig.Flag("rsqtr_cig_tough", p, true)) f |= PK_TOUGH;
		if (RSQTR_Rig.Flag("rsqtr_cig_hits", p, true)) f |= PK_HITS;
		if (RSQTR_Rig.Flag("rsqtr_cig_lit", p, false)) f |= PK_LIT;
		if (RSQTR_Rig.Flag("rsqtr_cig_mayhem", p, true)) f |= PK_MAYHEM;
		if (RSQTR_Rig.Flag("rsqtr_cig_sounds", p, true)) f |= PK_SND;
		return f;
	}

	// IT LIGHTS (rsqtr_ciglight): the epic synth starts now, across the smoke
	void SmokeLit(PlayerPawn pmo, int n)
	{
		litFlags[n] = SmokeParts(pmo.player);
		mayAsked[n] = false;
		// the draw: 1 the epic synth, 2 the pad, 3 the drop, 4 the rise; never the last smoke's (synced: every machine draws the same)
		riseDone[n] = false;
		let tok = RSQTR_CigPack(pmo.FindInventory("RSQTR_CigPack"));
		int last = tok ? tok.soundLast : 0;
		int pick = random[RSQTRSmokeSnd](1, 3);
		if (last >= 1 && last <= 4) { if (pick >= last) pick++; }
		else pick = random[RSQTRSmokeSnd](1, 4);
		if (tok) tok.soundLast = pick;
		sndPick[n] = (litFlags[n] & PK_SND) ? pick : 0;
		if (RSQTR_Rig.Flag("rsqtr_messages", pmo.player, false)) Console.Printf("T_CIG t%d smoke sound: %s (last %d)", level.maptime, sndPick[n] == 1 ? "epic synth now" : (sndPick[n] == 2 ? "pad at 1.25 s" : (sndPick[n] == 3 ? "drop at 1.25 s" : (sndPick[n] == 4 ? "rise at 0.8 s" : "off"))), last);
		if (sndPick[n] == 1) pmo.A_StartSound("rsqtr/smokeepic", SND_STING, CHANF_LOCAL, 0.85, ATTN_NONE);
	}

	// every tic of the smoke (Steps, PH_SMOKE): 1.25 s after lighting, the beat
	void SmokeTick(PlayerPawn pmo, int n, int age)
	{
		if (age >= RISE_TICS && sndPick[n] == 4 && !riseDone[n]) Rise(pmo, n);
		if (age >= MAYHEM_TICS && !mayAsked[n]) SmokeBeat(pmo, n, (smokeTics[n] - age) / double(TICRATE) + SmokeSecs(pmo.player));
	}
	// THE BEAT (1.25 s after lighting, or the slow time's start if the smoke ended sooner): the lights come down (the
	// mayhem), and the pad or the drop if that is this smoke's sound
	void SmokeBeat(PlayerPawn pmo, int n, double secs)
	{
		mayAsked[n] = true;
		if (sndPick[n] == 2) pmo.A_StartSound("rsqtr/smokepad", SND_PAD, CHANF_LOCAL, 0.85, ATTN_NONE);
		if (sndPick[n] == 3) pmo.A_StartSound("rsqtr/smokedrop", SND_DROP, CHANF_LOCAL, 0.9, ATTN_NONE);
		if (sndPick[n] == 4 && !riseDone[n]) Rise(pmo, n);   // a smoke ended before 0.8 s
		if (litFlags[n] & PK_MAYHEM) AskMayhem(pmo, n, secs);
	}

	void Rise(PlayerPawn pmo, int n)
	{
		riseDone[n] = true;
		pmo.A_StartSound("rsqtr/smokerise", SND_RISE, CHANF_LOCAL, 0.9, ATTN_NONE);
	}

	// the mayhem, asked of RSQ Glow In The Dark by name (nothing without it)
	void AskMayhem(PlayerPawn pmo, int n, double secs)
	{
		let it = RSQTR_Lookup.Find("RSQGD_Service");
		Service s;
		while (s = it.Next())
		{
			if (s.GetClassName() != 'RSQGD_Service') continue;
			int got = s.GetInt("event.mayhem", "", 0, secs, pmo);
			if (RSQTR_Rig.Flag("rsqtr_messages", pmo.player, false)) Console.Printf("T_CIG t%d smoke mayhem asked for %.1f s: %s", level.maptime, secs, got == 1 ? "on" : "refused (Glow In The Dark off)");
			return;
		}
	}
	void StopMayhem(String why)
	{
		let it = RSQTR_Lookup.Find("RSQGD_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQGD_Service') { s.GetInt("event.mayhem.stop", why); return; }
	}

	// THE SLOW TIME BEGINS (Spit, smoked): the window. Returns whether the cigarette stays in the mouth (Spit keeps it).
	bool PerkStart(PlayerPawn pmo, int n)
	{
		let p = pmo.player;
		int f = SmokeParts(p);
		if (perkCig[n]) PerkCigOut(pmo, n, false);           // a window still running (chain smoking): its cigarette goes
		perkFlags[n] = f;
		perkUntil[n] = level.maptime + int(SmokeSecs(p) * TICRATE);
		perkCigDone[n] = false;
		if (!mayAsked[n]) SmokeBeat(pmo, n, SmokeSecs(p));
		PerkItems(pmo, n);
		if (RSQTR_Rig.Flag("rsqtr_messages", p, false))
			Console.Printf("T_CIG t%d the 80s moment until t%d: magazine %d, hard to kill %d, big hits %d, lit %d, mayhem %d", level.maptime, perkUntil[n],
				(f & PK_AMMO) != 0, (f & PK_TOUGH) != 0, (f & PK_HITS) != 0, (f & PK_LIT) != 0, (f & PK_MAYHEM) != 0);
		return (f & PK_LIT) != 0;
	}

	// the powers on the player for what is left of the window (given again if Brutal Doom's level start cleared them)
	private void PerkItems(PlayerPawn pmo, int n)
	{
		int left = perkUntil[n] - level.maptime + 1;
		if (perkFlags[n] & PK_AMMO) PerkPower(pmo, "RSQTR_SmokeAmmo", left);
		if (perkFlags[n] & PK_TOUGH) PerkPower(pmo, "RSQTR_SmokeTough", left);
		if (perkFlags[n] & PK_HITS) PerkPower(pmo, "RSQTR_SmokeHits", left);
	}
	private static void PerkPower(PlayerPawn pmo, class<Inventory> c, int left)
	{
		let pw = Powerup(pmo.FindInventory(c));
		if (!pw) { pmo.GiveInventory(c, 1); pw = Powerup(pmo.FindInventory(c)); }
		if (pw) pw.EffectTics = max(left, 2);
	}

	// every tic (Steps): the window's powers, the cigarette in the mouth, the end
	void PerkTick(PlayerPawn pmo, int n)
	{
		if (perkUntil[n] <= 0) return;
		if (pmo.health <= 0) { PerkEnd(pmo, n, false, "death"); return; }
		if (level.maptime >= perkUntil[n]) { PerkEnd(pmo, n, true, "the slow time is over"); return; }
		PerkItems(pmo, n);
		if (!(perkFlags[n] & PK_LIT)) return;
		// the lit cigarette in the mouth (again after a level change); a cigarette taken out meanwhile has its place
		if (!perkCig[n] && !perkCigDone[n] && phase[n] == PH_NONE)
		{
			let c = RSQTR_CigProp(Actor.Spawn("RSQTR_CigProp", Mouth(pmo)));
			if (c) { c.holder = pmo; c.atMouth = true; c.SetLit(); }
			perkCig[n] = c;
		}
		if (perkCig[n] && (perkUntil[n] - level.maptime) % (PUFF_TICS * 2) == 0) Puff(pmo, 3, 0.6);
	}

	// the cigarette kept in the mouth goes: flicked out with a big exhale (the end), or gone (a new one came out, death)
	void PerkCigOut(PlayerPawn pmo, int n, bool flick)
	{
		if (!perkCig[n]) return;
		perkCig[n].Destroy();
		perkCig[n] = null;
		perkCigDone[n] = true;
		if (!flick) return;
		Flick(pmo, n, true);
		Puff(pmo, 8, 2.0);
		pmo.A_StartSound("rsqtr/exhale", CHAN_AUTO, 0, 0.9);
	}

	// THE WINDOW ENDS: the powers go (each puts back what it changed), the cigarette flicks out with the exhale and the
	// pad, the mayhem is told. Death: all of it at once, silent.
	void PerkEnd(PlayerPawn pmo, int n, bool flick, String why)
	{
		int f = perkFlags[n];
		perkUntil[n] = 0;
		perkFlags[n] = 0;
		pmo.TakeInventory("RSQTR_SmokeAmmo", 999);
		pmo.TakeInventory("RSQTR_SmokeTough", 999);
		pmo.TakeInventory("RSQTR_SmokeHits", 999);
		if (f & PK_SND) { if (!flick) { pmo.A_StopSound(SND_STING); pmo.A_StopSound(SND_PAD); pmo.A_StopSound(SND_DROP); pmo.A_StopSound(SND_RISE); } }
		if (f & PK_LIT)
		{
			bool had = perkCig[n] != null;
			PerkCigOut(pmo, n, flick);
			if (flick && !had && phase[n] == PH_NONE) { Puff(pmo, 8, 2.0); pmo.A_StartSound("rsqtr/exhale", CHAN_AUTO, 0, 0.9); }
		}
		if (f & PK_MAYHEM) StopMayhem(why);
		if (RSQTR_Rig.Flag("rsqtr_messages", pmo.player, false)) Console.Printf("T_CIG t%d the 80s moment over (%s)", level.maptime, why);
	}

	// BIG HITS: the knock-back and the gib, on the hit itself (before a kill's death runs: p_interaction.cpp)
	override void WorldThingDamaged(WorldEvent e)
	{
		let a = e.Thing;
		let src = PlayerPawn(e.DamageSource);
		if (!a || !src || !src.player || a == src || !a.bISMONSTER || e.Damage <= 0) return;
		if (!src.FindInventory("RSQTR_SmokeHits")) return;
		if (BigFoe(a)) return;
		Actor orig = src;
		if (e.Inflictor && e.Inflictor != a) orig = e.Inflictor;
		Vector2 d = a.pos.xy - orig.pos.xy;
		if (d.Length() < 1) d = (cos(src.angle), sin(src.angle));
		if (!a.bDONTTHRUST)
		{
			double push = min(HITS_PUSH_MAX, HITS_PUSH * e.Damage / max(a.Mass, 50));
			Vector2 dv = d.Unit() * push;
			a.vel += (dv.x, dv.y, 0);
			if (a.health <= 0) a.vel.z += push * 0.35;
		}
		if (a.health <= 0)
		{
			if (e.Damage >= a.SpawnHealth() * HITS_GIB_SHARE) a.health = min(a.health, a.GetGibHealth() - 1);
			RSQTR_Buzzer.Start(src, 0, 0.45, 4);
		}
	}
}
