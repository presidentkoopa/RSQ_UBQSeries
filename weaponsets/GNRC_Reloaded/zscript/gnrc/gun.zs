// GNRC_Reloaded: the one base every gun is built on (WoS_Reloaded's base, the GNRC prefix). The VR protocols live here:
//   - the magazine reload by hand (BD22 VR's zscript/rsr/vreload.zs, its RSR_ token protocol), and the stock reload
//     when not in VR or with Reloading on Stock / Flick (the flick enters Reload too: zscript/rsq/flick.zs);
//   - the quick kick (owner: "if we need a quick kick then make one"): a key, any time a gun is up;
//   - semi auto, empty / dry fire, the ready check every gun calls;
//   - a gun comes loaded the first time it is picked up (any player class: owner 2026-11-16 item 7);
//   - Vanilla Damage (rsqgw_vanilla_damage, owner 2026-11-16 03:51): Doom's own numbers instead of Led's.
// Ammo: Ammo1 = the reserve, Ammo2 = the rounds in the gun (GNRC has them the other way round; the numbers are GNRC's).
// No ACS, none of Led's options (owner): GNRC's ACS option reads are their defaults.

// The Quick Kick's token. A gun in its ready loop takes it the tic it is given and runs its own kick (DoKick). A gun
// that is busy (a reload, a shot, a charge) cannot: the key used to wait for it, so a kick pressed during a hand reload
// landed seconds later, when the reload ended. Now, not taken within WAIT tics, the leg kicks by itself (the same hit,
// from the player; the gun goes on with what it was doing): the kick works any time a gun is up.
class RSQGW_Kicking : Inventory
{
	const WAIT = 2;		// tics the gun has to take it
	const WIND = 3;		// the swing before the hit, as DoKick's
	int age;
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; }

	// the leg's hit, from the player: RSQGW_KickMix.RSQGW_KickHit's numbers (2 x 5-15, berserk x10, 96 units, 112 in the air)
	static void Leg(PlayerPawn mo)
	{
		if (!mo || !mo.player || mo.health <= 0)
			return;
		int dmg = 2 * random(5, 15);
		if (mo.FindInventory('PowerStrength', true)) dmg *= 10;
		bool air = !mo.player.onground && mo.vel.z != 0;
		double range = air ? 112 : 96;
		FTranslatedLineTarget t;
		double pitch = mo.AimLineAttack(mo.angle, range, t, 0., ALF_CHECK3D);
		mo.LineAttack(mo.angle, range, pitch, dmg, 'Melee', 'RSQGW_KickPuff', LAF_ISMELEEATTACK, t);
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
			mo.A_StartSound("swing", CHAN_AUTO);
		if (age >= WAIT + 1 + WIND)
		{
			Leg(mo);
			Destroy();
		}
	}
}

// the quick kick, shared by the guns and the fists (a Fist: RSQ Melee punches with it), so it is a mixin. The kick is
// the leg's: the gun stays as it is in the hand (no kick frames in VR). WoS_Reloaded's kick numbers (2*random(5,15),
// 96 units, berserk x10), GNRC's swing sound.
mixin class RSQGW_KickMix
{
	action void RSQGW_KickHit(bool air)
	{
		int dmg = 2 * random(5, 15);
		if (FindInventory('PowerStrength', true)) dmg *= 10;
		A_CustomPunch(dmg, true, CPF_NOTURN, 'RSQGW_KickPuff', air ? 112 : 96);
		A_RadiusThrust(5000, 64, RTF_NOIMPACTDAMAGE | RTF_NOTMISSILE);
	}

	// the kick token, checked by every Ready tic (RSQGW_Gun.RSQGW_Ready, the fists' Ready)
	action state RSQGW_KickCheck()
	{
		if (CountInv('RSQGW_Kicking') > 0 && !invoker.bOffhandWeapon)
			return ResolveState("DoKick");
		return null;
	}

	States
	{
	DoKick:
		"####" "#" 0
		{
			A_TakeInventory("RSQGW_Kicking", 1);
			A_StartSound("swing", CHAN_WEAPON);
			if (!player || player.onground == false && vel.z != 0)
				return ResolveState("AirKick");
			return ResolveState(null);
		}
		"####" "#" 3 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		"####" "#" 0 RSQGW_KickHit(false);
		"####" "#" 10 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		"####" "#" 3;
		"####" "#" 0 A_Jump(256, "Ready");	// by name at run time: a Goto in a mixin is resolved where the mixin is, which has no Ready
	AirKick:
		"####" "#" 4 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		"####" "#" 0 RSQGW_KickHit(true);
		"####" "#" 10 A_WeaponReady(WRF_NOFIRE | WRF_NOSWITCH);
		"####" "#" 0 A_Jump(256, "Ready");
	}
}

// the kick's hit: GNRC's bullet puff look, the punch sound on flesh
class RSQGW_KickPuff : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+PUFFONACTORS
		+NOEXTREMEDEATH
		AttackSound "weapons/fist/punch";
		SeeSound "weapons/fist/punch";
		DamageType "Melee";
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Stop;
	}
}

class RSQGW_Gun : Weapon abstract
{
	mixin RSQGW_KickMix;

	bool chambered;		// a round in the chamber: empty, the magazine takes one less (GNRC's 10 / 11)
	bool racks;			// emptied, the hand reload ends with the slide / bolt / handle (RSR_Charge)
	bool semiOption;	// "Pistol Semi Auto" (rsa_pistol_semi) applies to this gun
	bool semiHeld;		// fired this pull: no shot from this hand until its trigger is let go (RSQGW_SemiWait)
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
		RSQGW_Gun.Chambered true;
		RSQGW_Gun.Racks false;
		RSQGW_Gun.SemiOption false;
	}

	// ---------------------------------------------------------------- Vanilla Damage (owner 2026-11-16 03:51)
	// Off (the default): Led's numbers. On: each gun deals Doom's own damage per bullet, pellet or projectile, and fires
	// at Doom's rate where that is how Doom balances it (README "Vanilla Damage" lists every gun).
	clearscope static bool Vanilla()
	{
		let c = CVar.FindCVar('rsqgw_vanilla_damage');
		return c && c.GetBool();
	}

	// ---------------------------------------------------------------- loaded on first pickup (item 7)
	// GNRC's player class used to load every magazine with StartItems, so a gun picked up with another mod's player
	// class came empty. Now the gun loads itself the first time this player gets it: its magazine (Ammo2) did not exist
	// in the inventory yet. The off-hand copies are loaded by the dual script (RSQ_Dual.GiveCopy).
	override void AttachToOwner(Actor other)
	{
		bool had = other != null && AmmoType2 != null && other.FindInventory(AmmoType2) != null;
		Super.AttachToOwner(other);
		String cn = GetClassName();
		if (had || !Ammo2 || bOffhandWeapon || cn.Left(8) == "RSQ_Off_")
			return;
		Ammo2.Amount = max(Ammo2.Amount, Cap());
	}

	// ---------------------------------------------------------------- semi auto (item 4)
	// BD22 VR's semiauto.zs fix, per hand: QuestZDoom 17.3 drops +WEAPON.NOAUTOFIRE (RSQGW_TriggerHeld below puts the
	// main hand right). A gun that fires once per pull marks the pull (semiHeld); its Fire / AltFire go to SemiWait while
	// that hand's trigger is still held. Let go, the mark goes (DoEffect runs in the pawn's Tick, ahead of the weapons).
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
	// 2026-12-12 code read: the rounds over the reserve's MaxAmount were clamped away (min(...)), so a reload with a
	// near-full reserve destroyed them: the minigun (belt 150, reserve 150) lost most of a belt. Only what fits goes
	// back now; the rest stays in the gun and FillMag tops it up, so the count can read more than 0 after the drop.
	void MagBack()
	{
		if (!Ammo2 || !Ammo1 || !Owner) return;
		int keep = chambered && Ammo2.Amount > 0 ? 1 : 0;
		int back = Ammo2.Amount - keep;
		if (back <= 0) return;
		int moved = min(back, max(0, Ammo1.MaxAmount - Ammo1.Amount));
		Ammo2.Amount -= moved;
		Ammo1.Amount += moved;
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
	// up to n rounds out of the gun, as GNRC's A_TakeInventory(mag, n) (the plasma rifle's rail); how many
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
		GNRCB_GN_Buzzer.Start(Owner, h, pendPower, pendTics);
		if (pendBoth)
			GNRCB_GN_Buzzer.Start(Owner, 1 - h, pendPower * 0.7, pendTics);
	}
	// a short tick in this gun's hand, now (the dry click, a motor starting)
	action void RSQGW_Tick(double power, int tics, bool both = false)
	{
		int h = invoker.bOffhandWeapon ? 1 : 0;
		GNRCB_GN_Buzzer.Start(self, h, power, tics);
		if (both)
			GNRCB_GN_Buzzer.Start(self, 1 - h, power * 0.7, tics);
	}

	// ---------------------------------------------------------------- the hand that holds it
	bool InOffHand() { return bOffhandWeapon; }
	// this hand's trigger, now (semi auto: wait for it to be let go)
	action bool RSQGW_TriggerHeld()
	{
		if (!player) return false;
		int b = player.cmd.buttons;
		return invoker.InOffHand() ? (b & BT_OFFHANDATTACK) != 0 : (b & BT_ATTACK) != 0;
	}
	action bool RSQGW_SemiOn()
	{
		if (!invoker.semiOption || !player) return false;
		let c = CVar.GetCVar('rsa_pistol_semi', player);
		return c && c.GetBool();
	}

	// ---------------------------------------------------------------- every gun's ready tic
	// the kick, then A_WeaponReady (reload offered only when there is room and rounds to put in)
	action state RSQGW_Ready(int flags = 0)
	{
		state k = RSQGW_KickCheck();
		if (k)
			return k;
		A_WeaponReady(flags | (invoker.CanReload() ? WRF_ALLOWRELOAD : 0));
		return null;
	}
	// a gun still winding or cooling down that already takes input: the same reload offer as Ready, no kick. These frames
	// called A_WeaponReady bare, so a Reload or magazine-release press in them was dropped (2026-12-16 code read: the
	// minigun's second of wind-down, the plasma rifle's cool-down; a lone gun's press is not kept, flick.zs ButtonHand)
	action void RSQGW_Busy(int flags = 0)
	{
		A_WeaponReady(flags | (invoker.CanReload() ? WRF_ALLOWRELOAD : 0));
	}
	// a trigger pulled on an empty gun: reload if it can, else the dry click
	action state RSQGW_Empty()
	{
		if (invoker.CanReload())
			return ResolveState("Reload");
		A_StartSound("RSQGW/dry", CHAN_AUTO);	// RS Combat FX's dry fire (SNDINFO.rsqfx; was Doom 2's switch click)
		RSQGW_Tick(0.25, 2);
		return ResolveState("DryWait");
	}

	// ---------------------------------------------------------------- a shot's effects
	// Ballistics Stock: GNRC's own smoke (casings always; Real Casing Models decides their look). Low / Max: RS Ballistics
	// (BD22 VR's zscript/rsq/*) takes over the smoke.
	action void RSQGW_ShotFX(class<Actor> casing = null, double side = 0, double up = 8)
	{
		if (!RSQGW_FX.Enhanced(player))
			A_FireProjectile('RSQGW_GunSmokeSpawner', 0, false, 0, up);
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
	DryWait:	// (was "Goto Ready", resolved in this abstract class, which has no Ready: the gun stopped dead after the click)
		"####" "#" 8;
		"####" "#" 0 A_Jump(256, "Ready");	// by name at run time: the gun's own Ready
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

// the Quick Kick key: KEYCONF "Quick Kick" -> netevent rsqgw_kick
class RSQGW_KickKey : EventHandler
{
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "rsqgw_kick") || e.Player < 0 || e.Player >= MAXPLAYERS || !playeringame[e.Player])
			return;
		Kick(e.Player);
	}
	static void Kick(int n)
	{
		let mo = players[n].mo;
		if (mo && mo.health > 0 && (players[n].ReadyWeapon is 'RSQGW_Gun' || players[n].ReadyWeapon is 'RSQGW_Knuckle'))
			mo.GiveInventory('RSQGW_Kicking', 1);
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

// BD22 VR's semiauto.zs RSQ_TriggerHeld for this pack (item 4): before the player thinks, attackdown is set the way
// upstream GZDoom keeps it, down while a trigger (primary or alt) has stayed down since the last tic, so +NOAUTOFIRE
// holds a held trigger again (QuestZDoom 17.3 player.zs stores CheckWeaponFire's result there, false whenever NOAUTOFIRE
// just held the shot back). BD22 VR's own reads the primary only; the alt is added here (the double-barrel's both-barrels
// alt). RSQGW_Handler gives it to every player.
class RSQGW_TriggerHeld : Inventory
{
	Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET }
	override void DoEffect()
	{
		Super.DoEffect();
		if (Owner && Owner.player)
		{
			int b = BT_ATTACK | BT_ALTATTACK;
			Owner.player.attackdown = (Owner.player.oldbuttons & b) && (Owner.player.cmd.buttons & b);
		}
	}
}

// Ballistics (rsq_ballistics, BD22 VR's one option): 0 Stock = GNRC's own sounds and smoke, 1 Low / 2 Max = RS Ballistics
// (and the hand reload's RS Combat FX sounds)
class RSQGW_FX abstract
{
	clearscope static bool Enhanced(PlayerInfo p = null)
	{
		let c = CVar.FindCVar('rsq_ballistics');
		return c && c.GetInt() > 0;
	}
}
