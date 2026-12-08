// RSVP_Gun: the one base every Vanilla+ gun is built on (zscript/rsvp/plusguns.gen.zs: each gun is only its numbers).
//
// What a gun shoots is RS_VR_Weapons' (its WM_Gun properties and Weapon Sheets, WMSHEET.*), ported to stock
// QuestZDoom 17.3. Every shot leaves through the engine's own A_FireBullets / A_FireProjectile / A_RailAttack /
// A_Saw, so it leaves from the hand that holds the gun, along that controller (QZD's AttackDir / OffhandDir), in
// either hand.
//
// Ammo is the WoS / GNRC convention (as BD22 VR's systems expect): Ammo1 = the reserve, Ammo2 = the rounds in the gun.
// A gun with no Ammo2 fires from the reserve (the chainguns, the rotary launcher), a saw from nothing.
//
// One state machine for every gun (sprite RVGN: each class's MODELDEF draws its own mesh on the same frames):
//   Fire / AltFire -> RSVP_Pull decides: Shoot, Charge (BFG wind-up), SpinUp (rotary barrels), Empty or SemiWait
//   Shoot -> Cycle (FireTics) -> again while held (FullAuto), else Release (ReleaseTics) -> Ready
//   Reload -> the gun's own timed reload by kind (magazine, shell by shell, break-open, cylinder, cell)

class RSVP_Gun : Weapon abstract
{
	// ---------------------------------------------------------------- what a pull fires (RS_VR_Weapons' WM_Gun properties)
	int pellets;			// rounds a pull fires (0 = 1)
	double spreadH, spreadV;	// degrees either side of the aim
	int dmgLo, dmgHi;		// per round; 0 = Doom's 5 x 1d3
	int fireTics;			// tics from one shot until the next (0 = Doom's pistol, 19)
	bool fullAuto;			// holding the trigger keeps firing
	int firstAccurate;		// the first N shots of a hold fly dead on (Doom: pistol 1, chaingun 2)
	int roundsPerShot;		// what a pull spends (BFG 40)
	int chambersPerPull;	// a double's pull fires every loaded barrel up to N
	Name shotClass;			// a projectile instead of a bullet
	bool shotRail;			// a rail instead
	Color railColor;
	int chargeTics;			// wind-up between the pull and the shot
	String chargeSound;
	int releaseTics;		// rest after a run ends (Doom plasma 20)
	int spinUpTics;			// barrels to spin before the first round
	bool shotSaw;			// A_Saw
	String sawFull, sawHit;
	String fireSound;
	// ---------------------------------------------------------------- its second button (RS_VR_Weapons' AltMode and this pack's)
	Name altMode;			// fan, selectfire, burst, shred, slug, doubletap, spin, launcher, homing, salvo, overcharge,
							// oldbfg, revburst, napalm, railcharge, pulse
	int altCount;			// burst / fan / salvo size
	int altTics;			// tics between the rounds of a burst / fan
	Name altClass;			// the alt's projectile (launcher, homing, napalm)
	// ---------------------------------------------------------------- reloading
	Name reloadKind;		// mag, shell, break, cylinder, cell, none
	int reloadTics;			// the whole reload (mag / break / cylinder / cell), or one shell (shell)
	String sndOut, sndIn, sndRack;
	bool chambered;			// a round in the chamber: an empty gun takes one less
	bool racks;				// emptied, the reload ends with the slide / bolt / handle

	property Pellets: pellets;
	property Spread: spreadH, spreadV;
	property Damage: dmgLo, dmgHi;
	property FireTics: fireTics;
	property FullAuto: fullAuto;
	property FirstAccurate: firstAccurate;
	property RoundsPerShot: roundsPerShot;
	property ChambersPerPull: chambersPerPull;
	property ShotClass: shotClass;
	property ShotRail: shotRail;
	property RailColor: railColor;
	property ChargeTics: chargeTics;
	property ChargeSound: chargeSound;
	property ReleaseTics: releaseTics;
	property SpinUpTics: spinUpTics;
	property ShotSaw: shotSaw;
	property SawSounds: sawFull, sawHit;
	property FireSound: fireSound;
	property AltMode: altMode;
	property AltCount: altCount;
	property AltTics: altTics;
	property AltClass: altClass;
	property ReloadKind: reloadKind;
	property ReloadTics: reloadTics;
	property ReloadSounds: sndOut, sndIn, sndRack;
	property Chambered: chambered;
	property Racks: racks;

	// ---------------------------------------------------------------- the running state (saved with the gun)
	int cycleLeft, releaseLeft, chargeLeft, burstLeft, burstGap, refireCount, spin, reloadAt, revUntil, revRest;
	int selectMode;			// selectfire: 0 single, 1 burst of three, 2 full auto
	bool altShot, semiHeld, racking;

	Default
	{
		Weapon.BobStyle "Smooth";
		Weapon.BobSpeed 2.0;
		Weapon.BobRangeX 0.30;
		Weapon.BobRangeY 0.40;
		Weapon.AmmoUse1 0;		// this base spends its own rounds (TakeRounds)
		Weapon.AmmoUse2 0;
		Weapon.AmmoGive1 0;
		+WEAPON.AMMO_OPTIONAL;
		+WEAPON.ALT_AMMO_OPTIONAL;
		+WEAPON.NOAUTOFIRE;
		+WEAPON.NOALERT;		// RSVP_Shot alerts, as Doom's guns do
		Inventory.PickupSound "misc/w_pkup";
		RSVP_Gun.ReloadKind "mag";
		RSVP_Gun.ReloadTics 40;
		RSVP_Gun.Chambered true;
		RSVP_Gun.AltCount 3;
		RSVP_Gun.AltTics 3;
	}

	// ---------------------------------------------------------------- loaded the first time it is yours (as WoS / GNRC)
	override void AttachToOwner(Actor other)
	{
		bool had = other != null && AmmoType2 != null && other.FindInventory(AmmoType2) != null;
		Super.AttachToOwner(other);
		if (had || !Ammo2)
			return;
		Ammo2.Amount = max(Ammo2.Amount, Ammo2.MaxAmount);
	}

	// the trigger let go: a semi-auto pull is over (QZD 17.3 does not honour NOAUTOFIRE: WoS gun.zs)
	override void DoEffect()
	{
		Super.DoEffect();
		if (!Owner || !Owner.player)
			return;
		int b = Owner.player.cmd.buttons;
		int held = bOffhandWeapon ? (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK) : (BT_ATTACK | BT_ALTATTACK);
		if (!(b & held))
		{
			semiHeld = false;
			refireCount = 0;
		}
		// barrels run down when nothing holds them up
		if (spinUpTics > 0 && spin > 0 && !TriggerDown(false) && !(altMode == 'spin' && TriggerDown(true)))
			spin = max(0, spin - 1);
	}

	// ---------------------------------------------------------------- ammo
	bool Infinite() { return sv_infiniteammo || (Owner && Owner.FindInventory('PowerInfiniteAmmo', true)); }
	bool FromMag() { return Ammo2 != null; }
	int Loaded() { return Ammo2 ? Ammo2.Amount : (Ammo1 ? Ammo1.Amount : 0); }
	int Cost() { return max(1, roundsPerShot); }
	bool HasRounds(int n) { return shotSaw || Infinite() || Loaded() >= n; }
	void TakeRounds(int n)
	{
		if (shotSaw || Infinite())
			return;
		if (Ammo2)
			Ammo2.Amount = max(0, Ammo2.Amount - n);
		else if (Ammo1)
			Ammo1.Amount = max(0, Ammo1.Amount - n);
	}
	int Cap()
	{
		if (!Ammo2) return 0;
		return chambered && Ammo2.Amount <= 0 && reloadKind == 'mag' ? Ammo2.MaxAmount - 1 : Ammo2.MaxAmount;
	}
	bool CanReload()
	{
		if (!Ammo2 || !Ammo1 || reloadKind == 'none')
			return false;
		return Ammo2.Amount < Ammo2.MaxAmount && (Ammo1.Amount > 0 || Infinite());
	}
	// the reserve into the gun up to Cap (the stock reload, the hand reload and the flick alike)
	void FillMag()
	{
		if (!Ammo2 || !Ammo1) return;
		int cap = Cap();
		bool inf = Infinite();
		while (Ammo2.Amount < cap && (Ammo1.Amount > 0 || inf))
		{
			Ammo2.Amount++;
			if (!inf) Ammo1.Amount--;
		}
	}
	bool LoadOne()
	{
		if (!Ammo2 || !Ammo1 || Ammo2.Amount >= Ammo2.MaxAmount) return false;
		bool inf = Infinite();
		if (Ammo1.Amount <= 0 && !inf) return false;
		Ammo2.Amount++;
		if (!inf) Ammo1.Amount--;
		return true;
	}
	// a dropped magazine's rounds go back to the reserve, a chambered one stays (owner 2026-12-05, WoS MagBack)
	void MagBack()
	{
		if (!Ammo2 || !Ammo1) return;
		int keep = chambered && Ammo2.Amount > 0 ? 1 : 0;
		int back = Ammo2.Amount - keep;
		if (back <= 0) return;
		Ammo2.Amount = keep;
		Ammo1.Amount = min(Ammo1.Amount + back, Ammo1.MaxAmount);
	}

	// ---------------------------------------------------------------- the hand that holds it
	bool TriggerDown(bool alt)
	{
		if (!Owner || !Owner.player) return false;
		int b = Owner.player.cmd.buttons;
		if (bOffhandWeapon)
			return (b & (alt ? BT_OFFHANDALTATTACK : BT_OFFHANDATTACK)) != 0;
		return (b & (alt ? BT_ALTATTACK : BT_ATTACK)) != 0;
	}

	action void RSVP_Ready()
	{
		int f = invoker.CanReload() ? WRF_ALLOWRELOAD : 0;
		A_WeaponReady(f);
	}

	// ---------------------------------------------------------------- a pull
	action state RSVP_Pull(bool alt)
	{
		let w = invoker;
		if (w.semiHeld)
			return ResolveState("SemiWait");
		w.altShot = alt;
		w.burstLeft = 0;
		Name m = alt ? w.altMode : 'none';
		static const String modes[] = { "Single", "Three-round burst", "Full auto" };
		if (alt)
		{
			switch (m)
			{
			case 'selectfire':	// the second button picks the fire mode
				w.selectMode = (w.selectMode + 1) % 3;
				if (player == players[consoleplayer]) A_Print(modes[w.selectMode], 1.0);
				A_StartSound("misc/w_pkup", CHAN_AUTO, CHANF_DEFAULT, 0.5);
				w.semiHeld = true;
				return ResolveState("SemiWait");
			case 'spin':		// the second button keeps the barrels turning
				return ResolveState("SpinHold");
			case 'revburst':
				if (level.maptime < w.revRest)
				{
					A_StartSound("weapons/sawidle", CHAN_AUTO);
					return ResolveState("Ready");
				}
				w.revUntil = level.maptime + 35;
				w.revRest = level.maptime + 35 + 70;
				A_StartSound("rsvp/saw/zip", CHAN_AUTO);
				break;
			case 'launcher':
				if (!w.HasLauncherRound())
					return RSVP_Empty();
				return ResolveState("Shoot");
			case 'none':
			case '':
				return ResolveState("Ready");
			}
		}
		int need = w.ShotCost(alt);
		if (!w.HasRounds(need) && !(w.chambersPerPull > 1 && w.HasRounds(1)))
			return RSVP_Empty();
		if (w.chargeTics > 0 && m != 'oldbfg')
		{
			w.chargeLeft = w.chargeTics;
			if (w.chargeSound.Length()) A_StartSound(w.chargeSound, CHAN_WEAPON);
			return ResolveState("Charge");
		}
		if (w.spinUpTics > 0 && w.spin < w.spinUpTics)
			return ResolveState("SpinUp");
		return ResolveState("Shoot");
	}

	clearscope static bool Has(Name n) { return n != 'None' && n != ''; }

	// for BD22 VR's systems (rsvr/melee.zs, rsq/handtable.zs)
	clearscope static bool IsSaw(Weapon w) { return w && ((w is 'RSVP_Gun' && RSVP_Gun(w).shotSaw) || w is 'RSVP_Chainsaw'); }
	static bool Revving(Actor mo)
	{
		let w = mo && mo.player ? RSVP_Gun(mo.player.ReadyWeapon) : null;
		return w && w.shotSaw && level.maptime < w.revUntil;
	}
	clearscope static bool IsVanilla(Weapon w)
	{
		return w is 'RSVP_Pistol' || w is 'RSVP_Shotgun' || w is 'RSVP_SuperShotgun' || w is 'RSVP_Chaingun' || w is 'RSVP_RocketLauncher'
			|| w is 'RSVP_PlasmaRifle' || w is 'RSVP_BFG9000' || w is 'RSVP_Chainsaw';
	}

	// what this pull spends: the alt's own cost, or the gun's
	int ShotCost(bool alt)
	{
		if (alt)
		{
			switch (altMode)
			{
			case 'slug':		return Cost();
			case 'salvo':		return Cost() * max(1, altCount);
			case 'overcharge':	return Cost() * max(1, altCount);
			case 'railcharge':	return Cost() * 2;
			case 'launcher':	return 0;	// its own ammo (LauncherAmmo)
			case 'oldbfg':		return 1;
			case 'onebarrel':	return 1;
			}
		}
		if (chambersPerPull > 1)
			return chambersPerPull;
		return Cost();
	}

	action state RSVP_Empty()
	{
		if (invoker.CanReload())
			return ResolveState("Reload");
		A_StartSound("rsvp/dry", CHAN_AUTO);
		invoker.semiHeld = true;
		return ResolveState("DryWait");
	}

	// ---------------------------------------------------------------- the shot
	action void RSVP_Shot()
	{
		let w = invoker;
		bool alt = w.altShot;
		Name m = alt ? w.altMode : 'none';
		int n = max(1, w.pellets);
		double h = w.spreadH, v = w.spreadV;
		int lo = w.dmgLo, hi = w.dmgHi;
		int cost = w.ShotCost(alt);
		bool accurate = w.firstAccurate > 0 && w.refireCount < w.firstAccurate && n == 1;

		// a double fires every loaded barrel (Doom's SSG), or one with the second button
		if (w.chambersPerPull > 1 && !alt)
		{
			int b = min(w.chambersPerPull, w.Loaded());
			if (w.Infinite()) b = w.chambersPerPull;
			n *= max(1, b);
			cost = max(1, b);
		}
		else if (m == 'onebarrel')
			cost = 1;
		if (m == 'slug')		{ lo = max(lo, 5) * n; hi = max(hi, 15) * n; n = 1; h = 0.3; v = 0.1; }
		if (m == 'fan')			{ h *= 3; v *= 3; accurate = false; }
		if (m == 'shred')		{ h *= 1.6; v *= 1.6; accurate = false; }
		w.TakeRounds(cost);
		w.refireCount++;

		if (w.fireSound.Length()) A_StartSound(w.fireSound, CHAN_WEAPON);
		A_GunFlash();
		A_AlertMonsters();
		if (player && player.mo) player.mo.PlayAttacking2();

		// --------------------------------------------- the saw
		if (w.shotSaw)
		{
			int d = (lo > 0) ? random(lo, hi) : 2 * random(1, 10);
			if (m == 'revburst' || level.maptime < w.revUntil) d *= 2;
			A_Saw(w.sawFull.Length() ? w.sawFull : "weapons/sawfull", w.sawHit.Length() ? w.sawHit : "weapons/sawhit", d, "BulletPuff", SF_NOTURN | SF_NOPULLIN);
			return;
		}
		// --------------------------------------------- the second button's own shots
		switch (m)
		{
		case 'launcher':
			RSVP_FireOne(RSVP_Gun.Has(w.altClass) ? w.altClass : Name('Rocket'), 0, 0);
			w.TakeLauncher();
			return;
		case 'homing':
			RSVP_FireOne(RSVP_Gun.Has(w.altClass) ? w.altClass : Name('RSVP_HomingRocket'), 0, 0);
			return;
		case 'salvo':
			for (int i = 0; i < max(1, w.altCount); i++)
				RSVP_FireOne(RSVP_Gun.Has(w.shotClass) ? w.shotClass : Name('Rocket'), (i - (w.altCount - 1) / 2.) * 4, 0);
			return;
		case 'overcharge':
			for (int i = 0; i < max(1, w.altCount); i++)
				RSVP_FireOne(w.shotClass, frandom(-4, 4), frandom(-2, 2));
			return;
		case 'oldbfg':
			RSVP_FireOne((w.refireCount & 1) ? Name('PlasmaBall2') : Name('PlasmaBall1'), frandom(-2, 2), frandom(-1, 1));
			return;
		case 'napalm':
			for (int i = 0; i < 5; i++)
				RSVP_FireOne(RSVP_Gun.Has(w.altClass) ? w.altClass : w.shotClass, frandom(-6, 6), frandom(-2, 2));
			return;
		}
		// --------------------------------------------- the rail
		if (w.shotRail)
		{
			int d = (lo > 0) ? random(lo, hi) : 100;
			if (m == 'railcharge') d *= 2;
			A_RailAttack(d, 0, false, w.railColor, Color(255, 255, 255), RGF_SILENT, 0, "BulletPuff", accurate ? 0 : h, accurate ? 0 : v);
			return;
		}
		// --------------------------------------------- a projectile
		if (RSVP_Gun.Has(w.shotClass))
		{
			for (int i = 0; i < n; i++)
				RSVP_FireOne(w.shotClass, (accurate || h == 0) ? 0 : frandom(-h, h), (accurate || v == 0) ? 0 : frandom(-v, v));
			return;
		}
		// --------------------------------------------- bullets (each its own roll and its own scatter)
		for (int i = 0; i < n; i++)
		{
			int d = (lo > 0) ? random(lo, hi) : 5 * random(1, 3);
			double a = accurate ? 0 : frandom(-h, h);
			double p = accurate ? 0 : frandom(-v, v);
			A_FireBullets(a, p, -1, d, "BulletPuff", FBF_EXPLICITANGLE | FBF_NORANDOM | FBF_NOFLASH);
		}
	}

	action void RSVP_FireOne(Name cls, double ang, double pit)
	{
		class<Actor> c = cls;
		if (!c)
			c = 'Rocket';
		A_FireProjectile(c, ang, false, 0, 0, 0, pit);
	}

	// the underbarrel's own rounds: the set's grenades, else rockets
	Class<Inventory> LauncherAmmo()
	{
		Name gn = 'RSVPB_GN_Ammo';	// by name at run time: the grenade is the basics' (it may not be loaded)
		class<Inventory> g = gn;
		if (g && Owner && Owner.CountInv(g) > 0)
			return g;
		return 'RocketAmmo';
	}
	bool HasLauncherRound() { return Infinite() || (Owner && Owner.CountInv(LauncherAmmo()) > 0); }
	void TakeLauncher() { if (!Infinite() && Owner) Owner.TakeInventory(LauncherAmmo(), 1); }

	// ---------------------------------------------------------------- the cycle after a shot
	int CycleTics()
	{
		int t = (fireTics > 0) ? fireTics : 19;
		if (altShot)
		{
			switch (altMode)
			{
			case 'shred':		t = max(1, t / 2); break;
			case 'fan':
			case 'burst':
			case 'doubletap':	t = max(1, altTics); break;
			case 'oldbfg':		t = 1; break;
			case 'launcher':	t = 35; break;
			case 'homing':		t = max(t, 25); break;
			case 'onebarrel':	t = max(6, t / 2); break;
			}
		}
		if (!altShot && altMode == 'selectfire' && selectMode == 1 && burstLeft > 0)
			t = 3;
		return t;
	}

	action state RSVP_AfterShot()
	{
		let w = invoker;
		w.cycleLeft = w.CycleTics();
		// how many more rounds this pull fires by itself (bursts, the fan, the old BFG)
		if (w.burstLeft == 0)
		{
			if (w.altShot)
			{
				switch (w.altMode)
				{
				case 'burst':		w.burstLeft = w.altCount - 1; break;
				case 'doubletap':	w.burstLeft = 1; break;
				case 'oldbfg':		w.burstLeft = 39; break;
				case 'fan':			w.burstLeft = -1; break;	// while held, up to altCount
				}
				if (w.altMode == 'fan') w.burstGap = w.altCount - 1;
			}
			else if (w.altMode == 'selectfire' && w.selectMode == 1)
				w.burstLeft = 2;
		}
		else if (w.burstLeft > 0)
			w.burstLeft--;
		return ResolveState("Cycle");
	}

	action state RSVP_CycleTic()
	{
		let w = invoker;
		if (--w.cycleLeft > 0)
		{
			if (w.altMode == 'spin' || w.spinUpTics > 0) w.spin = w.spinUpTics;
			return ResolveState(null);
		}
		bool alt = w.altShot;
		// a burst / the old BFG goes on by itself
		if (w.burstLeft > 0 && w.HasRounds(w.ShotCost(alt)))
			return ResolveState("Shoot");
		// the fan: while the second button is held, up to altCount
		if (alt && w.altMode == 'fan' && w.burstGap > 0 && w.TriggerDown(true) && w.HasRounds(w.Cost()))
		{
			w.burstGap--;
			return ResolveState("Shoot");
		}
		w.burstLeft = 0;
		// held: again
		bool again = alt ? (w.altMode == 'shred' || w.altMode == 'overcharge' || (w.altMode == 'revburst' && level.maptime < w.revUntil)) : w.fullAuto;
		if (!alt && w.altMode == 'selectfire')
			again = (w.selectMode == 2);
		if (w.TriggerDown(alt) && again)
		{
			if (w.HasRounds(w.ShotCost(alt)) && !(alt && w.altMode == 'launcher'))
				return ResolveState("Shoot");
			return RSVP_Empty();
		}
		if (!again)
			w.semiHeld = true;
		if (w.releaseTics > 0)
		{
			w.releaseLeft = w.releaseTics;
			return ResolveState("Release");
		}
		return ResolveState("Ready");
	}

	action state RSVP_ReleaseTic()
	{
		if (--invoker.releaseLeft > 0)
			return ResolveState(null);
		return ResolveState("Ready");
	}

	action state RSVP_ChargeTic()
	{
		if (--invoker.chargeLeft > 0)
			return ResolveState(null);
		if (!invoker.HasRounds(invoker.ShotCost(invoker.altShot)))
			return RSVP_Empty();
		return ResolveState("Shoot");
	}

	// barrels spin up while the trigger is held; the round leaves when they are at speed
	action state RSVP_SpinTic(bool hold)
	{
		let w = invoker;
		bool down = hold ? w.TriggerDown(true) : w.TriggerDown(w.altShot);
		if (!down)
			return ResolveState("Ready");
		if (w.spin == 0) A_StartSound("rsvp/chaingun/spinup", CHAN_AUTO);
		w.spin = min(w.spinUpTics, w.spin + 1);
		if (!hold && w.spin >= w.spinUpTics)
			return ResolveState("Shoot");
		if (hold && w.TriggerDown(false) && w.spin >= w.spinUpTics)
		{
			w.altShot = false;
			if (w.HasRounds(w.Cost())) return ResolveState("Shoot");
			return RSVP_Empty();
		}
		return ResolveState(null);
	}

	// ---------------------------------------------------------------- the stock reload (VR hand reload: rsr, BD22 VR's)
	action state RSVP_ReloadStart()
	{
		let w = invoker;
		if (!w.CanReload())
			return ResolveState("Ready");
		w.reloadAt = 0;
		w.racking = w.racks && w.Loaded() <= 0;
		if (w.reloadKind == 'mag' || w.reloadKind == 'cell')
			w.MagBack();
		if (w.sndOut.Length()) A_StartSound(w.sndOut, CHAN_AUTO);
		return ResolveState("ReloadLoop");
	}

	action state RSVP_ReloadTic()
	{
		let w = invoker;
		w.reloadAt++;
		int t = max(4, w.reloadTics);
		if (w.reloadKind == 'shell')
		{
			// a shell at a time; a pull stops it (as a pump shotgun is fed)
			if (w.reloadAt >= t)
			{
				w.reloadAt = 0;
				if (w.LoadOne() && w.sndIn.Length()) A_StartSound(w.sndIn, CHAN_AUTO);
				if (!w.CanReload())
					return RSVP_ReloadEnd();
			}
			if (w.Loaded() > 0 && (w.TriggerDown(false) || w.TriggerDown(true)))
				return RSVP_ReloadEnd();
			A_WeaponReady(WRF_NOFIRE | WRF_NOBOB | WRF_NOSWITCH);
			return ResolveState(null);
		}
		if (w.reloadAt == t * 2 / 3)
		{
			w.FillMag();
			if (w.sndIn.Length()) A_StartSound(w.sndIn, CHAN_AUTO);
		}
		if (w.reloadAt >= t)
		{
			if (w.racking)
			{
				w.racking = false;
				w.reloadAt = t - 8;
				if (w.sndRack.Length()) A_StartSound(w.sndRack, CHAN_AUTO);
				return ResolveState(null);
			}
			return RSVP_ReloadEnd();
		}
		return ResolveState(null);
	}

	action state RSVP_ReloadEnd()
	{
		if (invoker.reloadKind == 'shell' && invoker.sndRack.Length()) A_StartSound(invoker.sndRack, CHAN_AUTO);
		return ResolveState("Ready");
	}

	States
	{
	Spawn:
		RVGP A -1;		// on the floor: the gun's own mesh (MODELDEF.rsvpplus)
		Stop;
	Select:
		RVGN A 1 A_Raise;
		Loop;
	Deselect:
		RVGN A 1 A_Lower;
		Loop;
	Ready:
		RVGN A 1 RSVP_Ready();
		Loop;
	Fire:
		RVGN A 0 RSVP_Pull(false);
		Goto Ready;
	AltFire:
		RVGN A 0 RSVP_Pull(true);
		Goto Ready;
	Shoot:
		RVGN B 1 Bright RSVP_Shot();
		RVGN B 0 RSVP_AfterShot();
		Goto Cycle;
	Cycle:
		RVGN A 1 RSVP_CycleTic();
		Loop;
	Release:
		RVGN A 1 RSVP_ReleaseTic();
		Loop;
	Charge:
		RVGN A 1 RSVP_ChargeTic();
		Loop;
	SpinUp:
		RVGN A 1 RSVP_SpinTic(false);
		Loop;
	SpinHold:
		RVGN A 1 RSVP_SpinTic(true);
		Loop;
	DryWait:
		RVGN A 8;
		Goto Ready;
	SemiWait:
		RVGN A 1
		{
			if (!invoker.semiHeld)
				return ResolveState("Ready");
			A_WeaponReady(WRF_NOFIRE | WRF_NOBOB | (invoker.CanReload() ? WRF_ALLOWRELOAD : 0));
			return ResolveState(null);
		}
		Loop;
	Reload:
		RVGN A 0 RSVP_ReloadStart();
		Goto Ready;
	ReloadLoop:
		RVGN C 1 RSVP_ReloadTic();
		Loop;
	Flash:
		TNT1 A 2 Bright A_Light1;
		TNT1 A 1 Bright A_Light2;
		Goto LightDone;
	}
}

// the alt fire's seeking rocket (the base set's homing rocket, Doom's rocket that turns toward what it was aimed at)
class RSVP_HomingRocket : Rocket
{
	Default
	{
		+SEEKERMISSILE
		Speed 18;
	}
	States
	{
	Spawn:
		MISL A 2 Bright A_SeekerMissile(4, 8, SMF_LOOK, 50, 8);
		Loop;
	}
}

// THE FIRE MODE, for RSQ Gun Cards and the Wheel (any service with "GunModeService" in its name, GetString("firemode",
// objectArg = the gun)): the rifles' Single / Burst / Auto (their second button picks it). "" for every other gun.
class RSVP_GunModeService : Service
{
	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (!(request ~== "firemode"))
			return "";
		let g = RSVP_Gun(objectArg);
		if (!g || g.altMode != 'selectfire')
			return "";
		static const String m[] = { "SINGLE", "BURST", "AUTO" };
		return m[clamp(g.selectMode, 0, 2)];
	}
}
