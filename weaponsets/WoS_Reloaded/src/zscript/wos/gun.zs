// RSQ_WeaponsOfSaturn: the one base every gun is built on. It is the ONLY place the VR protocols live:
//   - the magazine reload by hand (BD22 VR's zscript/rsr/vreload.zs, its RSR_ token protocol), and the stock reload
//     when not in VR or with Reloading on Stock / Flick (the flick enters Reload too: zscript/rsq/flick.zs);
//   - the quick kick (BD's: a key, any time, ground and air kick; WoS's kick numbers);
//   - semi auto, empty / dry fire, the ready check every gun calls.
// Ammo is WoS's convention: Ammo1 = the reserve, Ammo2 = the rounds in the gun. Each gun says how it fills
// (Chambered: one in the chamber, so an empty gun fills to one less) and whether the hand racks it after empty
// (Racks). Pump, break-open and the underbarrel are in their own subclasses (pump.zs, breakopen.zs, m203.zs).

// The Quick Kick's token. A gun in its ready loop takes it the tic it is given and runs its own kick (DoKick). A gun
// that is busy (a reload, a shot, a charge) cannot: the key used to wait for it, so a kick pressed during a hand reload
// landed seconds later, when the reload ended (SPEC: "BD's quick kick, usable any time"). Now, not taken within WAIT tics, the leg kicks by itself (the same hit,
// from the player; the gun goes on with what it was doing): the kick works any time a gun is up.
class RSQWS_Kicking : Inventory
{
	const WAIT = 2;		// tics the gun has to take it
	const WIND = 3;		// the swing before the hit, as DoKick's
	int age;
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; }

	// the leg's hit, from the player: RSQWS_KickMix.RSQWS_KickHit's numbers (2 x 5-15, berserk x10, 96 units, 112 in the air)
	static void Leg(PlayerPawn mo)
	{
		if (!mo || !mo.player || mo.health <= 0)
			return;
		int dmg = 2 * random(5, 15);
		if (mo.FindInventory('PowerStrength', true)) dmg *= 10;
		bool air = !mo.player.onground && mo.vel.z != 0;
		double range = air ? 112 : 96;
		if (VRBlow(mo, dmg, range))
		{
			mo.A_RadiusThrust(5000, 64, RTF_NOIMPACTDAMAGE | RTF_NOTMISSILE);
			return;
		}
		FTranslatedLineTarget t;
		double pitch = mo.AimLineAttack(mo.angle, range, t, 0., ALF_CHECK3D);
		class<Actor> puff = 'RSQWS_FootPuff';	// WoS's own (its damage type and thud)
		mo.LineAttack(mo.angle, range, pitch, dmg, GetDefaultByType(puff).DamageType, puff, LAF_ISMELEEATTACK, t);
		mo.A_RadiusThrust(5000, 64, RTF_NOIMPACTDAMAGE | RTF_NOTMISSILE);
	}

	override void DoEffect()
	{
		Super.DoEffect();
		let mo = PlayerPawn(Owner);
		if (!mo || !mo.player || mo.health <= 0)
		{
			Destroy();
			return;
		}
		age++;
		if (age == WAIT + 1)
			mo.A_StartSound("weapons/foot/swing", CHAN_AUTO);
		if (age >= WAIT + 1 + WIND)
		{
			Leg(mo);
			Destroy();
		}
	}

	// 2026-12-12 code read: in VR every player LineAttack (A_CustomPunch too) starts at AttackPos and runs down AttackDir
	// whatever angle and pitch it is given (p_map.cpp; rsq/muzzle.zs's header), so the kick was a 96-unit trace from the
	// gun hand down the gun: during a hand reload (gun tilted to the magazine) it went into the floor. In VR the leg's
	// blow is a short invisible projectile from the body along the body's facing (as RSQWS_ButtStrike), the same
	// damage and reach. Out of VR the hitscan stays. True: the blow was launched.
	static bool VRBlow(PlayerPawn mo, int dmg, double range)
	{
		if (!RSVR_VRHand.InVR(mo))
			return false;
		let a = RSQWS_KickBlow(Actor.Spawn('RSQWS_KickBlow', (mo.pos.xy, mo.pos.z + mo.height * 0.4), ALLOW_REPLACE));
		if (!a)
			return true;
		a.target = mo;
		a.blow = dmg;
		a.angle = mo.angle;
		a.pitch = 0;
		a.vel = (AngleToVector(mo.angle, range / RSQWS_KickBlow.LIFE), 0);	// the kick's reach in LIFE tics
		a.CheckMissileSpawn(0);
		return true;
	}
}

// the VR kick's blow (RSQWS_Kicking.VRBlow): carries the damage the kick rolled (DoSpecialDamage), WoS's kick sound and
// puff where it lands, gone after LIFE tics (the kick's reach)
class RSQWS_KickBlow : Actor
{
	const LIFE = 3;
	int blow;
	int age;
	Default
	{
		Projectile;
		Radius 8;
		Height 16;
		Speed 32;
		Damage 1;
		DamageType "Melee";
		+NOGRAVITY
		+BLOODSPLATTER
		RenderStyle "None";
		Obituary "%o was kicked to death by %k.";
	}
	override int DoSpecialDamage(Actor victim, int damage, Name damagetype)
	{
		return blow > 0 ? blow : damage;
	}
	override void Tick()
	{
		Super.Tick();
		if (!bDestroyed && InStateSequence(CurState, SpawnState) && ++age >= LIFE)
			Destroy();	// reached nothing: a miss (the swing was already heard)
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Loop;
	Death:
	Crash:
	XDeath:
		TNT1 A 0 { A_StartSound("weapons/foot/kick", CHAN_AUTO); A_SpawnItemEx("RSQWS_FootPuff"); }
		Stop;
	}
}

// BD's quick kick (a key, any time a WoS weapon is up), shared by the guns and the Knuckles (a Fist: RSQ Melee punches
// with it), so it is a mixin, not a base class.
mixin class RSQWS_KickMix
{
	// ---------------------------------------------------------------- the kick (BD's quick kick)
	// WoS's own kick numbers (KNUCKLES.txt / PISTOL.txt AltFire: 2*random(5,15), 96 units, FootPuff, the 1911's thrust);
	// berserk x10 as WoS. Ground kick, air kick in the air.
	action void RSQWS_KickHit(bool air)
	{
		int dmg = 2 * random(5, 15);
		if (FindInventory('PowerStrength', true)) dmg *= 10;
		// 2026-12-12 code read: in VR A_CustomPunch is a trace from the gun hand down the gun (RSQWS_Kicking.VRBlow)
		if (!(PlayerPawn(self) && RSQWS_Kicking.VRBlow(PlayerPawn(self), dmg, air ? 112 : 96)))
			A_CustomPunch(dmg, true, CPF_NOTURN, 'RSQWS_FootPuff', air ? 112 : 96);
		A_RadiusThrust(5000, 64, RTF_NOIMPACTDAMAGE | RTF_NOTMISSILE);
	}

	// the kick token, checked by every Ready tic (RSQWS_Gun.RSQWS_Ready, RSQWS_Knuckles' Ready)
	action state RSQWS_KickCheck()
	{
		if (CountInv('RSQWS_Kicking') > 0 && !invoker.bOffhandWeapon)
			return ResolveState("DoKick");
		return null;
	}

	States
	{
	// ---- the quick kick: a key (KEYCONF "Quick Kick"), any time the gun is up
	DoKick:
		"####" "#" 0
		{
			A_TakeInventory("RSQWS_Kicking", 1);
			if (!player || player.onground == false && vel.z != 0)
				return ResolveState("AirKick");
			A_StartSound("weapons/foot/swing", CHAN_WEAPON);
			return ResolveState(null);
		}
		KICK ABC 1 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		KICK D 0 RSQWS_KickHit(false);
		KICK DEEEEFGHIJ 1 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		KICK KLM 1;
		"####" "#" 0 A_Jump(256, "Ready");	// by name at run time: a Goto in a mixin is resolved where the mixin is, which has no Ready
	AirKick:
		KICK N 0 A_StartSound("weapons/foot/swing", CHAN_WEAPON);
		KICK NOPQ 1 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		KICK R 0 RSQWS_KickHit(true);
		KICK RRSTUVWXYZ 1 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		"####" "#" 0 A_Jump(256, "Ready");	// by name at run time: a Goto in a mixin is resolved where the mixin is, which has no Ready
	}
}

class RSQWS_Gun : Weapon abstract
{
	mixin RSQWS_KickMix;

	bool chambered;		// a round in the chamber: empty, the magazine takes one less (WoS's 10 / 11)
	bool racks;			// emptied, the hand reload ends with the slide / bolt / handle (RSR_Charge)
	bool semiOption;	// "Pistol Semi Auto" (rsa_pistol_semi) applies to this gun
	bool semiHeld;		// fired this pull: no shot from this hand until its trigger is let go (SemiWait)
	property Chambered: chambered;
	property Racks: racks;
	property SemiOption: semiOption;
	// THE KICK (2026-12-16). QuestZDoom buzzes the firing hand the same for every gun: 150 ms at 0.8 on every shot, pistol
	// or BFG (p_map.cpp P_LineAttack / p_mobj.cpp P_SpawnPlayerMissile; RSQ_EngineSurvey 27_VR_LAYER 8.2), and a hand that
	// is buzzing drops every other pulse. So each gun's own weight comes AFTER it: KICK_WAIT tics on, a rumble of the gun's
	// own strength and length that fades out (the series' buzzer), in the firing hand, and in the other hand too for the
	// guns that are held with both. Automatic fire keeps pushing it back, so it lands once, as the burst ends.
	const KICK_WAIT = 6;
	double kickPower;	// 0: none (the engine's own pulse is the whole shot)
	int kickTics;
	bool kickBoth;
	double pendPower;
	int pendTics, kickWait;
	bool pendBoth;
	property Kick: kickPower, kickTics;
	property KickBoth: kickBoth;

	Default
	{
		Weapon.BobStyle "Smooth";
		Weapon.BobSpeed 2.0;
		Weapon.BobRangeX 0.30;
		Weapon.BobRangeY 0.40;
		Weapon.AmmoUse1 0;			// the reserve is never spent by firing: Ammo2 is (each gun takes it itself)
		Weapon.AmmoUse2 0;
		+WEAPON.NOALERT;
		+WEAPON.AMMO_OPTIONAL;
		+WEAPON.ALT_AMMO_OPTIONAL;
		+WEAPON.NOAUTOFIRE;
		RSQWS_Gun.Chambered true;
		RSQWS_Gun.Racks false;
		RSQWS_Gun.SemiOption false;
	}

	// ---------------------------------------------------------------- loaded on first pickup (as GNRC_Reloaded 0.8, item 7)
	// WoS's player classes load every magazine with StartItems, so a gun picked up with another mod's player class came
	// empty. The gun loads itself the first time this player gets it: its magazine (Ammo2) did not exist in the inventory
	// yet (with this pack's own classes it always does, so nothing changes there). The off-hand copies are loaded by the
	// dual script (RSQ_Dual.GiveCopy).
	// 2026-12-12 code read: "did not exist" was the test, but a Backpack adds every direct Ammo child the player lacks,
	// the magazines too (BackpackAmount 0 here): with another mod's class, a Backpack before a gun made that gun arrive
	// empty. Now: the player had no rounds in that magazine, and this gun has never loaded itself (loadedOnce goes with
	// the gun, so a gun dropped empty and picked up again does not fill from nothing).
	bool loadedOnce;
	override void AttachToOwner(Actor other)
	{
		Inventory had = null;
		if (other != null && AmmoType2 != null)
			had = other.FindInventory(AmmoType2);
		bool fill = (had == null || had.Amount <= 0) && !loadedOnce;
		Super.AttachToOwner(other);
		String cn = GetClassName();
		if (!Ammo2 || bOffhandWeapon || cn.Left(8) == "RSQ_Off_")
			return;
		loadedOnce = true;
		if (!fill)
			return;
		Ammo2.Amount = max(Ammo2.Amount, Cap());
	}

	// ---------------------------------------------------------------- one shot per pull (as GNRC_Reloaded 0.8, item 4)
	// QuestZDoom 17.3 drops +WEAPON.NOAUTOFIRE (RSQWS_TriggerHeld, handler.zs, puts the main hand right): a held trigger
	// fired the Coach Gun's second barrel and then broke it open, and fired the Riot Gun again after every pump. A gun
	// that fires once per pull marks the pull (semiHeld); its Fire / AltFire go to SemiWait while that hand's trigger is
	// still held. Let go, the mark goes (DoEffect runs in the pawn's Tick, ahead of the weapons).
	override void DoEffect()
	{
		Super.DoEffect();
		if (kickWait > 0 && --kickWait == 0)
			KickNow();
		if (!semiHeld || !Owner || !Owner.player)
			return;
		int held = bOffhandWeapon ? (BT_OFFHANDATTACK | BT_OFFHANDALTATTACK) : (BT_ATTACK | BT_ALTATTACK);
		if (!(Owner.player.cmd.buttons & held))
			semiHeld = false;
	}

	// ---------------------------------------------------------------- ammo
	int Loaded() { return Ammo2 ? Ammo2.Amount : 0; }
	int Reserve() { return Ammo1 ? Ammo1.Amount : 0; }
	int Cap()
	{
		if (!Ammo2) return 0;
		return chambered && Ammo2.Amount <= 0 ? Ammo2.MaxAmount - 1 : Ammo2.MaxAmount;
	}
	bool CanReload()
	{
		if (!Ammo2 || !Ammo1) return false;
		return Ammo2.Amount < Ammo2.MaxAmount && (Ammo1.Amount > 0 || sv_infiniteammo || (Owner && Owner.FindInventory('PowerInfiniteAmmo', true)));
	}
	// the reserve into the gun up to Cap: the same for the stock reload, the hand reload and the flick
	// owner 2026-12-05 ("why do neither minigun ammo count to zero when we drop mag?" -> "Back to reserve"): the magazine
	// let go by the hand reload takes its rounds back to the reserve, as BD22 VR's guns do (rsr/vreload.zs: "the set's own
	// counts take its rounds back to the reserve (a chambered round stays)"). The count shows 0, or 1 with a round chambered;
	// nothing is lost (a reserve already full keeps what fits). FillMag then fills the new one (Cap: 30 + 1 when chambered).
	void MagBack()
	{
		if (!Ammo2 || !Ammo1 || !Owner) return;
		int keep = chambered && Ammo2.Amount > 0 ? 1 : 0;
		int back = Ammo2.Amount - keep;
		// 2026-12-12 code read: the reserve was clamped to its cap and the rest of the magazine thrown away (a hand
		// reload near a full reserve destroyed rounds). Only what fits goes back; the rest stays in the gun.
		back = min(back, max(Ammo1.MaxAmount - Ammo1.Amount, 0));
		if (back <= 0) return;
		Ammo2.Amount -= back;
		Ammo1.Amount += back;
	}

	void FillMag()
	{
		if (!Ammo2 || !Ammo1 || !Owner) return;
		int cap = Cap();
		bool inf = sv_infiniteammo || Owner.FindInventory('PowerInfiniteAmmo', true);
		while (Ammo2.Amount < cap && (Ammo1.Amount > 0 || inf))
		{
			Ammo2.Amount++;
			if (!inf) Ammo1.Amount--;
		}
	}
	// one round from the reserve into the gun (a shell into a tube or a barrel); false: full, or nothing to load
	bool LoadOne()
	{
		if (!Ammo2 || !Ammo1 || !Owner || Ammo2.Amount >= Ammo2.MaxAmount) return false;
		bool inf = sv_infiniteammo || Owner.FindInventory('PowerInfiniteAmmo', true);
		if (Ammo1.Amount <= 0 && !inf) return false;
		Ammo2.Amount++;
		if (!inf) Ammo1.Amount--;
		return true;
	}
	// up to n rounds out of the gun, as WoS's A_TakeInventory(mag, n) (the Titan, the Nova Rifle's charge); how many
	int TakeUpTo(int n)
	{
		if (!Ammo2) return 0;
		int k = min(n, Ammo2.Amount);
		if (!(sv_infiniteammo || (Owner && Owner.FindInventory('PowerInfiniteAmmo', true))))
			Ammo2.Amount -= k;
		return k;
	}
	// fire one round from the gun (false: it is empty)
	bool TakeRound(int n = 1)
	{
		if (!Ammo2 || Ammo2.Amount < n) return false;
		if (!(sv_infiniteammo || (Owner && Owner.FindInventory('PowerInfiniteAmmo', true))))
			Ammo2.Amount -= n;
		Kick();		// every shot of every gun comes through here
		return true;
	}
	// this shot's kick: the gun's own (its Kick / KickBoth), or a bigger one for a shot that earns it (both barrels, a
	// charged shot). A bigger kick already waiting is kept.
	void Kick(double power = -1, int tics = -1, int both = -1)
	{
		double p = power >= 0 ? power : kickPower;
		int t = tics >= 0 ? tics : kickTics;
		if (p <= 0 || t <= 0)
			return;
		if (kickWait > 0 && p < pendPower)
		{
			kickWait = KICK_WAIT;
			return;
		}
		pendPower = p;
		pendTics = t;
		pendBoth = both >= 0 ? both != 0 : kickBoth;
		kickWait = KICK_WAIT;
	}
	void KickNow()
	{
		if (!Owner || !Owner.player || Owner.health <= 0)
			return;
		int h = bOffhandWeapon ? 1 : 0;
		RSQB_GN_Buzzer.Start(Owner, h, pendPower, pendTics);
		if (pendBoth)
			RSQB_GN_Buzzer.Start(Owner, 1 - h, pendPower * 0.7, pendTics);
	}
	// a short tick in this gun's hand, now (the dry click, a motor starting)
	action void RSQWS_Tick(double power, int tics, bool both = false)
	{
		int h = invoker.bOffhandWeapon ? 1 : 0;
		RSQB_GN_Buzzer.Start(self, h, power, tics);
		if (both)
			RSQB_GN_Buzzer.Start(self, 1 - h, power * 0.7, tics);
	}

	// ---------------------------------------------------------------- the hand that holds it
	bool InOffHand() { return bOffhandWeapon; }
	// this hand's trigger, now (semi auto: wait for it to be let go)
	action bool RSQWS_TriggerHeld()
	{
		if (!player) return false;
		int b = player.cmd.buttons;
		return invoker.InOffHand() ? (b & BT_OFFHANDATTACK) != 0 : (b & BT_ATTACK) != 0;
	}
	action bool RSQWS_SemiOn()
	{
		if (!invoker.semiOption || !player) return false;
		let c = CVar.GetCVar('rsa_pistol_semi', player);
		return c && c.GetBool();
	}

	// ---------------------------------------------------------------- every gun's ready tic
	// the kick, then A_WeaponReady (reload offered only when there is room and rounds to put in)
	action state RSQWS_Ready(int flags = 0)
	{
		state k = RSQWS_KickCheck();
		if (k)
			return k;
		A_WeaponReady(flags | (invoker.CanReload() ? WRF_ALLOWRELOAD : 0));
		return null;
	}
	// a gun still winding down that already takes input: the same reload offer as Ready, no kick. These frames called
	// A_WeaponReady bare, so a Reload or magazine-release press in them was dropped (2026-12-16 code read)
	action void RSQWS_Busy(int flags = 0)
	{
		A_WeaponReady(flags | (invoker.CanReload() ? WRF_ALLOWRELOAD : 0));
	}
	// a trigger pulled on an empty gun: reload if it can, else the dry click
	action state RSQWS_Empty()
	{
		if (invoker.CanReload())
			return ResolveState("Reload");
		A_StartSound("RSQWS/dry", CHAN_AUTO);
		RSQWS_Tick(0.25, 2);
		return ResolveState("DryWait");
	}

	// ---------------------------------------------------------------- hold to charge
	// Owner 2026-11-16 03:33: the charged alt fires (the Nova Ball, the Hyper Nova) charge while alt fire is held and go
	// when it is let go. Let go before the charge is full: no shot and no cells spent, only a fizzle (the simplest rule,
	// and the glow and the buzz show how close it was). Held past full: it waits, full, until let go. Full is announced
	// once (a beep and one hard pulse in the hand). The dual off-hand copy has no alt button of its own: it fires when full.
	// The cost is still checked whole when the shot goes (TakeRound).
	int chargeTics;
	action state RSQWS_ChargeTic(int full, StateLabel shot)
	{
		invoker.chargeTics++;
		bool off = invoker.InOffHand();
		bool held = !off && player && (player.cmd.buttons & BT_ALTATTACK);
		if (invoker.chargeTics == full)
		{
			A_StartSound("weapons/plasmagun/beep", CHAN_AUTO);
			RSQB_GN_Buzzer.Start(self, off ? 1 : 0, 1.0, 6);
		}
		if (held || (off && invoker.chargeTics < full))
			return ResolveState(null);	// still charging (or waiting, full)
		if (invoker.chargeTics < full)
		{
			RSQWS_ChargeGlow.ReleaseOf(self, invoker);
			A_StartSound("weapons/plasmagun/dryfire", CHAN_AUTO);	// let go too soon: a fizzle, nothing spent
			return ResolveState("Ready");
		}
		return ResolveState(shot);
	}

	// ---------------------------------------------------------------- a shot's effects
	// Ballistics Stock: WoS's own smoke (casings always; Real Casing Models decides their look). Low / Max: RS Ballistics
	// (BD22 VR's zscript/rsq/*) takes over the smoke.
	action void RSQWS_ShotFX(class<Actor> casing = null, double side = 0, double up = 8)
	{
		if (!RSQWS_FX.Enhanced(player))
			A_FireProjectile('RSQWS_GunSmokeSpawner', 0, false, 0, up);
		if (casing)
			A_FireProjectile(casing, 0, false, side, up);
	}

	States
	{
	// ---- the magazine reload. Reload is the one entry: the hand reload in VR (Reloading = VR), the gun's own
	// stock reload otherwise (not in VR, Reloading = Stock, the flick, an off-hand copy).
	Reload:
		"####" "#" 0
		{
			if (!invoker.CanReload())
				return ResolveState("Ready");
			if (invoker.InOffHand())
				return ResolveState("StockReload");
			A_TakeInventory("RSR_Go", 1);
			A_GiveInventory("RSR_Start", 1);
			if (CountInv("RSR_Go") > 0)
				return ResolveState("RSR_Out");
			return ResolveState("StockReload");
		}
	RSR_Out:
		"####" "#" 0
		{
			A_TakeInventory("RSR_Go", 1);
			A_TakeInventory("RSR_Charge", 1);
			if (invoker.racks && invoker.Loaded() <= 0)
				A_GiveInventory("RSR_Charge", 1);	// ran dry: the hand racks it after the magazine is home
			invoker.MagBack();	// its rounds back to the reserve, a chambered one stays (owner 2026-12-05)
			A_GiveInventory("RSR_MagOut", 1);	// the magazine drops out
		}
	RSR_Wait:	// the gun as the script shows it; the script runs every tic
		"####" "#" 1 A_WeaponReady(WRF_NOBOB | WRF_NOFIRE);
		"####" "#" 0
		{
			A_GiveInventory("RSR_Tick", 1);
			if (CountInv("RSR_Seated") > 0)
				return ResolveState("RSR_Fill");
			if (CountInv("RSR_Done") > 0)
				return ResolveState("RSR_Done");
			return ResolveState("RSR_Wait");
		}
	RSR_Fill:	// the magazine is home: the reserve into it, then the script racks it if it ran dry, else done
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
	DryWait:	// 2026-11-16: by name at run time. A Goto here is resolved in this abstract base, which has no Ready ("Attempt to
				// get invalid state Ready from actor RSQWS_Gun"): after a dry click the gun hung, out of its states, for good.
		"####" "#" 8;
		"####" "#" 0 A_Jump(256, "Ready");
	SemiWait:	// one shot per pull: the trigger is still held from the last one
		"####" "#" 1
		{
			if (!invoker.semiHeld)
				return ResolveState("Ready");
			A_WeaponReady(WRF_NOFIRE | WRF_NOBOB);
			return ResolveState(null);
		}
		Loop;

	}
}

// the Quick Kick key: KEYCONF "Quick Kick" -> netevent rsqws_kick
class RSQWS_KickKey : EventHandler
{
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "rsqws_kick") || e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player])
			return;
		Kick(e.Player);
	}
	static void Kick(int n)
	{
		let mo = players[n].mo;
		if (mo && mo.health > 0 && (players[n].ReadyWeapon is 'RSQWS_Gun' || players[n].ReadyWeapon is 'RSQWS_Knuckles'))
			mo.GiveInventory('RSQWS_Kicking', 1);
	}
	// THE SERIES' BUTTONS (RSQ Controls, design/controls/CONTROLS.md): stick down is +zoom, Brutal Doom's kick. These guns
	// have no Zoom state, so with the series' layout the stick did nothing and the kick was only on its own key row, which
	// that layout does not bind (owner 2026-12-16: "the series clearly has a standard control scheme"). +zoom kicks here.
	override void WorldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo)
				continue;
			let p = players[n];
			if ((p.cmd.buttons & BT_ZOOM) && !(p.oldbuttons & BT_ZOOM))
				Kick(n);
		}
	}
}

// Ballistics (rsq_ballistics, BD22 VR's one option; owner: no separate "Weapon Effects"): 0 Stock = Weapons of Saturn's
// own sounds and smoke, 1 Low / 2 Max = RS Ballistics (and the hand reload's RS Combat FX sounds)
class RSQWS_FX abstract
{
	clearscope static bool Enhanced(PlayerInfo p = null)
	{
		let c = CVar.FindCVar('rsq_ballistics');
		return c && c.GetInt() > 0;
	}
}
