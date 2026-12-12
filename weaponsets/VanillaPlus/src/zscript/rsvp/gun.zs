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
	// ---------------------------------------------------------------- its look and sound while firing
	String loopStart, loopSnd, loopStop;	// a sound that runs while the trigger is held (the Unmaker, the flamer)
	int drumSteps;			// a revolving drum: its frames turn a chamber a shot (the RPG: 7)
	bool slideCycle;		// the slide / bolt / handle runs back on each shot (frames B full back, D half)
	Name noMagToken;		// given while the hand reload has its magazine out (rsr_guns NoMag): a chambered round still fires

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
	property LoopSounds: loopStart, loopSnd, loopStop;
	property DrumSteps: drumSteps;
	property SlideCycle: slideCycle;
	property NoMagToken: noMagToken;

	// ---------------------------------------------------------------- the running state (saved with the gun)
	int cycleLeft, releaseLeft, chargeLeft, burstLeft, burstGap, refireCount, spin, reloadAt, revUntil, revRest;
	int selectMode;			// selectfire: 0 single, 1 burst of three, 2 full auto
	bool altShot, semiHeld, racking;
	bool pullUp, pullQueued;
	int pullTic;		// when the kept pull was made: one older than 15 tics (a reload, a dry gun) is dropped	// a new pull made while the gun cycles fires when it is ready (owner 2026-12-08: six pulls a second)
	bool looping;			// the loop sound is running
	int loopStopAt;			// the stop sound is cut here (its tail is long)
	int recoilTics;			// slideCycle: tics of the slide coming home
	bool scope3x;			// the railgun's scope (rsq/scope_real.zs): 3x, else 1x with the dot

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
		// 2026-12-12 code read: revUntil / revRest / pullTic / loopStopAt are level.maptime stamps, and the gun travels
		// to the next map, where maptime starts again from 0. A stamp further ahead than it can ever be set (or a kept
		// pull from "the future") is from the map before: the saw stayed revving (double damage, cutting with no trigger)
		// and its rev burst locked for as long as the old map had run, and a kept pull fired by itself on the next map.
		int now = level.maptime;
		if (revUntil - now > 35 || revRest - now > 35 + 70)
		{
			revUntil = 0;
			revRest = 0;
		}
		if (pullQueued && now < pullTic)
			pullQueued = false;
		if (loopStopAt - now > 20)
			loopStopAt = now;	// cut the old map's stop sound now instead of a map-length later
		if (!Owner || !Owner.player)
			return;
		int b = Owner.player.cmd.buttons;
		int held = bOffhandWeapon ? (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK) : (BT_ATTACK | BT_ALTATTACK);
		if (!(b & held))
		{
			semiHeld = false;
			refireCount = 0;
		}
		// the trigger let go after a shot, then pulled again before the gun was ready: that pull is kept
		if (!TriggerDown(false))
			pullUp = true;
		else if (pullUp)
		{
			pullQueued = true;
			pullTic = level.maptime;
			pullUp = false;
		}
		// barrels run down when nothing holds them up
		if (spinUpTics > 0 && spin > 0 && !TriggerDown(false) && !(altMode == 'spin' && TriggerDown(true)))
			spin = max(0, spin - 1);
		// the loop sound stops with the trigger (or with the gun put away, or out of rounds), and its stop sound is cut
		// short (RS_VR_Weapons' unmaker stop runs 2.6 s)
		int sc = bOffhandWeapon ? CHAN_6 : CHAN_WEAPON;
		if (looping && (!(TriggerDown(false) || TriggerDown(true)) || (Owner.player.ReadyWeapon != self && Owner.player.OffhandWeapon != self) || !HasRounds(1)))
		{
			looping = false;
			Owner.A_StopSound(sc);
			if (loopStop.Length())
			{
				Owner.A_StartSound(loopStop, CHAN_7);
				loopStopAt = level.maptime + 20;
			}
		}
		if (loopStopAt > 0 && level.maptime >= loopStopAt && !looping)
		{
			Owner.A_StopSound(CHAN_7);
			loopStopAt = 0;
		}
	}

	// the frame the gun shows now, over the state's own: the drum turned to the chamber up next, the slide on its way home
	action void RSVP_ViewFrame(int base)
	{
		let psp = player ? player.FindPSprite(invoker.bOffhandWeapon ? PSP_OFFHANDWEAPON : PSP_WEAPON) : null;
		if (!psp)
			return;
		let w = invoker;
		if (w.drumSteps > 0)
		{
			int r = (w.Ammo2 ? w.Ammo2.MaxAmount - w.Ammo2.Amount : 0) % w.drumSteps;
			psp.Frame = r == 0 ? base : 4 + r;		// A (or B), then F..K
			return;
		}
		if (w.slideCycle && w.recoilTics > 0)
		{
			psp.Frame = w.recoilTics > 1 ? 1 : 3;	// B full back, D half
			w.recoilTics--;
			return;
		}
		psp.Frame = base;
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
		return Ammo2.MaxAmount;	// a reload always ends full (owner 2026-12-08: a dry one was one short)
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
		// 2026-12-12 code read: the off-hand copies (dual.gen.zs RSQ_Off_*) inherit the main gun's NoMagToken, and only the
		// main hand's VR reload gives it (RSVP_ReloadEntry sends the off hand to the timed reload), so the off gun's
		// reload took the main gun's "magazine out" away mid-reload. Only the main hand clears it.
		if (!bOffhandWeapon && Has(noMagToken) && Owner) Owner.TakeInventory(noMagToken, 999);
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
		// a shell the hand pushed home with the gun simply up (BD22 VR rsr_pump.zs FreeFeed: one token a shell)
		while (CountInv("RSP_ShellIn") > 0)
		{
			A_TakeInventory("RSP_ShellIn", 1);
			invoker.LoadOne();
		}
		// a pull made while the gun could not fire (the pump being worked, the cycle): fire it now
		if (invoker.pullQueued && (level.maptime - invoker.pullTic > 15 || level.maptime < invoker.pullTic))	// (or from another map: DoEffect)
			invoker.pullQueued = false;
		if (invoker.pullQueued && !invoker.semiHeld && invoker.HasRounds(invoker.ShotCost(false)) && player)
		{
			invoker.pullQueued = false;
			let fs = invoker.FindState("Fire");
			if (fs)
			{
				player.SetPSprite(invoker.bOffhandWeapon ? PSP_OFFHANDWEAPON : PSP_WEAPON, fs);
				return;
			}
		}
		int f = invoker.CanReload() ? WRF_ALLOWRELOAD : 0;
		A_WeaponReady(f);
		RSVP_ViewFrame(0);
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
			case 'scope':		// the railgun: its scope 1x (the dot) or 3x (owner 2026-12-08; rsq/scope_real.zs)
				w.scope3x = !w.scope3x;
				if (player == players[consoleplayer]) A_Print(w.scope3x ? "Scope 3x" : "Scope 1x", 1.0);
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
		return w && w.shotSaw && level.maptime < w.revUntil && w.revUntil - level.maptime <= 35;	// (a stamp from another map: DoEffect)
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
		w.pullUp = false;
		w.pullQueued = false;
		w.TakeRounds(cost);
		w.refireCount++;

		if (w.fireSound.Length()) A_StartSound(w.fireSound, CHAN_WEAPON);
		if (w.loopSnd.Length() && !w.looping)
		{
			int sc = w.bOffhandWeapon ? CHAN_6 : CHAN_WEAPON;
			A_StopSound(CHAN_7);
			if (w.loopStart.Length()) A_StartSound(w.loopStart, CHAN_7);
			A_StartSound(w.loopSnd, sc, CHANF_LOOPING);
			w.looping = true;
			w.loopStopAt = 0;
		}
		if (w.slideCycle) w.recoilTics = 2;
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
	// in VR with the hand reload, the launcher holds one round the off hand put in (BD22 VR's rsr_m203.zs: RFGLoaded; the tube
	// opened, a round pushed home, shut), and it may not fire while the tube is open; otherwise it fires from what you carry
	bool HandLoadsLauncher()
	{
		let mo = PlayerPawn(Owner);
		return mo && !bOffhandWeapon && RSM.VRReload(mo) && RSM.GunOf(self) > 0;
	}
	bool HasLauncherRound()
	{
		if (HandLoadsLauncher())
		{
			let s = RSK_M203Handler.Peek(Owner);
			return Owner.CountInv('RFGLoaded') > 0 && !(s && s.active && s.pull > 0.01);
		}
		return Infinite() || (Owner && Owner.CountInv(LauncherAmmo()) > 0);
	}
	void TakeLauncher()
	{
		if (HandLoadsLauncher())
		{
			Owner.TakeInventory('RFGLoaded', 1);
			Owner.GiveInventory('FiredMGGrenade', 1);	// a spent case in the tube: it drops out when the tube opens
			return;
		}
		if (!Infinite() && Owner) Owner.TakeInventory(LauncherAmmo(), 1);
	}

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
		if (w.reloadKind == 'shell' && !w.bOffhandWeapon)
			return ResolveState("Pump");	// the pump: by hand in VR (rsr_pump.zs), else the gun's own
		return ResolveState("Cycle");
	}

	// after the shot, the pump waits for the trigger to be let go (BD22 VR's rsr_pump.zs takes fire held while it waits for
	// the hand as "work it for me"); held through the whole cycle, the gun has pumped itself
	action state RSVP_PumpHold()
	{
		let w = invoker;
		if (w.TriggerDown(false) || w.TriggerDown(true))
		{
			if (--w.cycleLeft <= 0)
				return ResolveState("Ready");
			return ResolveState(null);
		}
		return RSVP_PumpEntry();
	}

	action state RSVP_PumpEntry()
	{
		A_TakeInventory("RSP_Go", 1);
		A_GiveInventory("RSP_PumpStart", max(1, invoker.cycleLeft));	// the gun's own tics to its refire
		if (CountInv("RSP_Go") > 0)
			return ResolveState("RSP_P1Go");
		if (invoker.sndRack.Length()) A_StartSound(invoker.sndRack, CHAN_AUTO);	// the gun's own pump: its rack
		return ResolveState("Cycle");
	}

	action state RSVP_CycleTic()
	{
		let w = invoker;
		RSVP_ViewFrame(0);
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
		// a pull made while it cycled (let go and pulled again): fire it now (the pump guns wait for the pump)
		if (!alt && !again && w.pullQueued && level.maptime - w.pullTic <= 15 && level.maptime >= w.pullTic && w.reloadKind != 'shell')
		{
			w.pullQueued = false;
			if (w.HasRounds(w.ShotCost(false)))
			{
				w.altShot = false;
				w.burstLeft = 0;
				return ResolveState("Shoot");
			}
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
	// the round in the chamber, fired while the hand reload has the magazine out (RSR_Wait)
	action void RSVP_ChamberShot()
	{
		let w = invoker;
		class<Inventory> nm = w.noMagToken;
		if (!nm || CountInv(nm) <= 0 || w.Loaded() <= 0 || w.semiHeld || !w.TriggerDown(false))
			return;
		w.altShot = false;
		w.burstLeft = 0;
		RSVP_Shot();
		w.semiHeld = true;
		if (w.Loaded() > 0)
			return;
		// emptied: the slide stays back through the change (BD22 VR's lock), and the hand racks it once the magazine is home
		A_GiveInventory("RSR_Charge", 1);
		let mo = PlayerPawn(self);
		let s = mo ? RSR_ReloadHandler.StateOf(mo) : null;
		if (s)
		{
			s.slideLock = true;
			s.lockGun = RSR_Guns.Index(w);
		}
	}

	action state RSVP_ReloadEntry()
	{
		let w = invoker;
		if (!w.CanReload())
			return ResolveState("Ready");
		if (w.bOffhandWeapon || w.reloadKind == 'none')
			return RSVP_ReloadStart();
		if (w.reloadKind == 'shell')	// shells one at a time by hand (BD22 VR's rsr_pump.zs)
		{
			A_TakeInventory("RSP_Go", 1);
			A_GiveInventory("RSP_LoadStart", 1);
			if (CountInv("RSP_Go") > 0)
				return ResolveState("RSP_LoadGo");
			return RSVP_ReloadStart();
		}
		if (w.reloadKind == 'break' || w.reloadKind == 'cylinder')	// opened, loaded, shut by hand (rsr_break.zs)
		{
			A_TakeInventory("RSB_Go", 1);
			A_GiveInventory("RSB_Start", 1);
			if (CountInv("RSB_Go") > 0)
				return ResolveState("RSB_Open");
			return RSVP_ReloadStart();
		}
		A_TakeInventory("RSR_Go", 1);
		A_GiveInventory("RSR_Start", 1);	// the hand reload answers RSR_Go when it takes it (in VR, a row, Reloading = VR)
		if (CountInv("RSR_Go") > 0)
			return ResolveState("RSR_Out");
		return RSVP_ReloadStart();
	}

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
		RVGN B 1 Bright { RSVP_Shot(); RSVP_ViewFrame(1); }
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
	// ---- the reload. Reload is the one entry: the VR hand reload (BD22 VR's zscript/rsr/vreload.zs, its RSR_ token
	// protocol, each gun's row from RS_VR_Weapons' Model Card: tools/lib/rsrrows.py) when it takes it, else the timed one
	// (not in VR, Reloading = Stock, an off-hand copy, a gun with no row)
	Reload:
		RVGN A 0 RSVP_ReloadEntry();
		Goto Ready;
	RSR_Out:
		"####" "#" 0
		{
			A_TakeInventory("RSR_Go", 1);
			A_TakeInventory("RSR_Charge", 1);
			if (invoker.racks && invoker.Loaded() <= 0)
				A_GiveInventory("RSR_Charge", 1);	// ran dry: the hand racks it after the magazine is home
			class<Inventory> nm = invoker.noMagToken;
			if (nm && CountInv(nm) > 0)
				return;		// its magazine is out already (the chambered round was fired with it out): nothing drops
			invoker.MagBack();	// its rounds back to the reserve, a chambered one stays (WoS, owner 2026-12-05)
			if (nm) A_GiveInventory(nm, 1);
			A_GiveInventory("RSR_MagOut", 1);	// the magazine drops out
		}
	RSR_Wait:	// the gun as the script shows it; the script runs every tic. With its magazine out, a round still in the chamber
				// fires from here, and the reload goes on (owner 2026-12-08: "fire. slide locks back. cannot grab ammo"): the hand
				// can still take a magazine, and the emptied gun waits for its slide to be racked after it
		"####" "#" 1
		{
			A_WeaponReady(WRF_NOBOB | WRF_NOFIRE | WRF_NOSECONDARY);
			RSVP_ChamberShot();
		}
		"####" "#" 0
		{
			A_GiveInventory("RSR_Tick", 1);
			if (CountInv("RSR_Seated") > 0)
				return ResolveState("RSR_Fill");
			if (CountInv("RSR_Done") > 0)
				return ResolveState("RSR_Done");
			return ResolveState("RSR_Wait");
		}
	RSR_Fill:	// the magazine is home: the reserve into it, then the hand racks it if it ran dry, else done
		"####" "#" 0
		{
			A_TakeInventory("RSR_Seated", 1);
			invoker.FillMag();
			A_GiveInventory("RSR_Filled", 1);
			return ResolveState("RSR_Wait");
		}
	RSR_Done:
		"####" "#" 0
		{
			A_TakeInventory("RSR_Done", 1);
			A_TakeInventory("RSR_Charge", 1);
			return ResolveState("Ready");
		}

	// ---- RSR-PUMP (BD22 VR's Shot_Gun states, as WoS's Riot Gun): the pump after a shot ...
	Pump:
		RVGN A 1 RSVP_PumpHold();
		Loop;
	RSP_P1Go:
		"####" "#" 0 A_TakeInventory("RSP_Go", 1);
	RSP_P1Wait:	// the hand works the pump (the script moves it)
		"####" "#" 1 A_WeaponReady(WRF_NOFIRE | WRF_NOBOB | WRF_NOSECONDARY | WRF_ALLOWRELOAD);
		"####" "#" 0
		{
			A_GiveInventory("RSP_PTick", 1);
			if (CountInv("RSP_Back") > 0) return ResolveState("RSP_P1Back");
			if (CountInv("RSP_Fwd") > 0) return ResolveState("RSP_P1Fwd");
			if (CountInv("RSP_ShellIn") > 0) return ResolveState("RSP_P1Feed");
			if (CountInv("RSP_Insert") > 0) return ResolveState("RSP_VRIns");
			if (CountInv("RSP_Auto") > 0) return ResolveState("RSP_P1Auto");
			if (CountInv("RSP_Ready") > 0) return ResolveState("RSP_P1Ready");
			return ResolveState("RSP_P1Wait");
		}
	RSP_P1Feed:	// shells topped off while the gun waits for the pump
		"####" "#" 0 { while (CountInv("RSP_ShellIn") > 0) { A_TakeInventory("RSP_ShellIn", 1); invoker.LoadOne(); } }
		Goto RSP_P1Wait;
	RSP_P1Back:	// all the way back: the spent shell out
		"####" "#" 0 { A_TakeInventory("RSP_Back", 1); A_GiveInventory("RSP_CaseOut", 1); }
		Goto RSP_P1Wait;
	RSP_P1Fwd:
		"####" "#" 0 { A_TakeInventory("RSP_Fwd", 1); if (CountInv("RSP_Ready") > 0) return ResolveState("RSP_P1Ready"); return ResolveState("RSP_P1Wait"); }
	RSP_P1Ready:
		RVGN A 0 { A_TakeInventory("RSP_Ready", 1); invoker.cycleLeft = 0; }
		Goto Ready;
	RSP_P1Auto:	// the hand left the pump before working it: the gun's own pump
		RVGN A 0 { A_TakeInventory("RSP_Auto", 1); if (invoker.sndRack.Length()) A_StartSound(invoker.sndRack, CHAN_AUTO); }
		Goto Cycle;
	RSP_VRIns:	// a shell brought to the port with the gun up
		RVGN A 0
		{
			A_TakeInventory("RSP_Insert", 1);
			A_TakeInventory("RSP_Go", 1);
			A_GiveInventory("RSP_LoadStart", 1);
			if (CountInv("RSP_Go") > 0)
				return ResolveState("RSP_LoadGo");
			return ResolveState("Ready");
		}
	// ... and shells one at a time by hand into the port (Reload)
	RSP_LoadGo:
		RVGN A 0 A_TakeInventory("RSP_Go", 1);
	RSP_Next:	// room for another shell, and one to take?
		RVGN A 0
		{
			if (!invoker.CanReload())
				return ResolveState("RSP_LoadEnd");
			return ResolveState(null);
		}
	RSP_LoadWait:	// the hand loads shells; fire ends the reload
		RVGN A 1 A_WeaponReady(WRF_NOBOB);
	RSP_LoadTick:
		RVGN A 0
		{
			A_GiveInventory("RSP_LTick", 1);
			if (CountInv("RSP_ShellIn") > 0) return ResolveState("RSP_Shell");
			if (CountInv("RSP_Back") > 0) return ResolveState("RSP_LBack");
			if (CountInv("RSP_Fwd") > 0) return ResolveState("RSP_LFwd");
			return ResolveState("RSP_LoadWait");
		}
	RSP_Shell:	// a shell pushed home: one from the reserve into the tube
		RVGN A 0
		{
			A_TakeInventory("RSP_ShellIn", 1);
			if (!invoker.LoadOne())
				return ResolveState("RSP_LoadEnd");
			return ResolveState("RSP_Next");
		}
	RSP_LBack:
		RVGN A 0 A_TakeInventory("RSP_Back", 1);
		Goto RSP_LoadWait;
	RSP_LFwd:	// a full stroke while loading ends the reload
		RVGN A 0 A_TakeInventory("RSP_Fwd", 1);
	RSP_LoadEnd:
		RVGN A 0 A_TakeInventory("RSP_ShellIn", 999);
		Goto Ready;

	// ---- RSR-BREAK (as WoS's Coach Gun): the barrels / the crane open, rounds in by hand, flicked shut
	RSB_Open:
		RVGN A 0
		{
			A_TakeInventory("RSB_Go", 1);
			if (invoker.reloadKind == 'cylinder')
				invoker.MagBack();	// the ejector throws every round: the live ones back to the reserve, the speedloader refills
		}
	RSB_Wait:	// the gun as the script shows it; the script runs every tic
		"####" "#" 1 A_WeaponReady(WRF_NOBOB | WRF_NOFIRE);
		"####" "#" 0
		{
			A_GiveInventory("RSB_Tick", 1);
			if (CountInv("RSB_EjectT") > 0) A_TakeInventory("RSB_EjectT", 999);	// the set throws no casings
			if (CountInv("RSB_TopUpT") > 0) { A_TakeInventory("RSB_TopUpT", 999); invoker.FillMag(); }
			if (CountInv("RSB_LoadT") > 0) return ResolveState("RSB_Load");
			if (CountInv("RSB_Done") > 0) return ResolveState("RSB_Done");
			return ResolveState("RSB_Wait");
		}
	RSB_Load:	// a shell pushed home in a barrel; the speedloader home in the cylinder: all of them
		"####" "#" 0
		{
			A_TakeInventory("RSB_LoadT", 1);
			if (invoker.reloadKind == 'cylinder')
				invoker.FillMag();
			else
				invoker.LoadOne();
		}
		Goto RSB_Wait;
	RSB_Done:	// shut
		RVGN A 0 A_TakeInventory("RSB_Done", 1);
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
