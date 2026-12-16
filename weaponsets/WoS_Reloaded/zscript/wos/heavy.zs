// RSQ_WeaponsOfSaturn: the Rotary Cannon (BD22's Minigun mesh), the Saturn V (BD22's rocket launcher; alt = BD22 VR's
// 3x lock-on), the Nova Rifle (BD22's RailGun; live scope always on, 3x; charge ball as WoS) and the Titan (BD22's
// Nuker; Hyper Nova as WoS). WoS's fire numbers and projectiles; WoS's screen kick (A_SetPitch, A_ZoomFactor,
// Offset) is not carried: in VR it moves the player's view.

// ------------------------------------------------------------------------------------------------ the Chaingun's spots
// Owner 2026-11-16 03:30 (review item 1): the Maschine Rifle comes from the Chaingun's spots. Every Chaingun in a map, and
// every one a Chaingunner drops, is the Rotary Cannon or the Maschine Rifle, half the time each. Vanilla classes only,
// so it works with any monsters that drop Doom's Chaingun.
class RSQWS_ChaingunSpot : RandomSpawner replaces Chaingun
{
	Default
	{
		DropItem "RSQWS_Minigun", 255, 1;
		DropItem "RSQWS_MachineRifle", 255, 1;
	}
}

// ------------------------------------------------------------------------------------------------ Rotary Cannon
// WoS: fire spins it up, held it fires its bullets (every other burst with a tracer); alt spins it up and fires
// RotaryPlasma. Its 120-round belt is a magazine (BD22 VR reload row 17, the ammo-box magazine).
class RSQWS_Minigun : RSQWS_Gun
{
	bool tracerTurn;
	Default
	{
		Weapon.SelectionOrder 400;
		Weapon.SlotNumber 4;
		Weapon.AmmoType1 "RSQWS_Nato";
		Weapon.AmmoGive1 80;
		Weapon.AmmoType2 "RSQWS_NatoBelt";
		Inventory.PickupMessage "You got the Vulcan Rotary Cannon!";
		Inventory.PickupSound "weapons/fist/swing";
		Obituary "%o was torn to pieces by %k's minigun.";
		Tag "Rotary Cannon";
		RSQWS_Gun.Kick 0.55, 10;
		RSQWS_Gun.KickBoth true;
		RSQWS_Gun.Chambered false;
		-WEAPON.NOAUTOFIRE
	}
	// a round off the belt, or the wind-down when it is empty
	action state RSQWS_Belt(int n = 1)
	{
		for (int k = 0; k < n; k++)
			if (!invoker.TakeRound())
				return ResolveState("WindDown");
		return null;
	}
	action void RSQWS_Case()
	{
		A_FireProjectile('RSQWS_ChaingunCasingSpawner', 0, false, -12, -18);
	}

	// SPUN UP BY THE OFF HAND (owner 2026-11-16 03:33): in VR, the off hand on the barrel cluster (within SPIN_REACH of the
	// front 55% of the line from the gun hand to the drawn muzzle) either holding its trigger (a grab) or swiping past fast
	// (a spin) turns the barrels: the gun shows the spin, sounds it, the off hand feels it, and a trigger pull fires at once
	// with no spin-up. Let go and the barrels run on SPIN_LINGER tics (a swipe: SWIPE_SPIN). The trigger alone still spins
	// up as before. Nothing changes out of VR.
	int spinLeft;
	Vector3 prevOffRel;
	bool havePrevOff;
	int spinTic;		// the last tic SpinUpdate ran (it does not run while the gun fires)
	double spinYaw;		// the body's yaw at the last SpinUpdate (a snap turn: see SNAP)
	int spinSnapTic;	// maptime up to which a snap turn keeps the hand unread
	Vector3 prevOffQ, spinTurnQ;	// the off hand against the body (world axes) last SpinUpdate, and on the snap tic
	bool spinStale;		// the snap tic's hand did not move: its first move, up to TURN_WAIT tics on, is the turn arriving
	int spinTurnTo;
	int spinOwed;		// 2026-12-12 code read: steps not yet arrived (a snap, then RSQ Wheel handing it back the next tic)
	const SPIN_REACH = 9.0;		// map units (about 26 cm) from the barrels
	const SPIN_LINGER = 20;
	const SWIPE = 2.5;			// map units a tic (about 2.6 m/s) for a swipe
	const SWIPE_SPIN = 35;

	bool OffOnBarrels()
	{
		let mo = PlayerPawn(Owner);
		if (!mo || !mo.player || mo.player.ReadyWeapon != self || !RSVR_VRHand.InVR(mo))
			return false;
		Vector3 m;
		bool ok;
		[m, ok] = RSQ_Muzzle.Where(mo);
		if (!ok)
			return false;
		Vector3 h = RSVR_VRHand.HandPos(mo);
		Vector3 a = h + (m - h) * 0.45;
		Vector3 ab = m - a;
		double l2 = ab dot ab;
		if (l2 <= 0)
			return false;
		// 2026-12-12 code read: the raw OffhandPos (last frame, interpolated eye) against the synced gun hand; both synced now
		Vector3 o = RSVR_VRHand.OffPos(mo);
		double k = clamp(((o - a) dot ab) / l2, 0.0, 1.0);
		return (o - (a + ab * k)).Length() <= SPIN_REACH;
	}
	// called every tic the gun is up and not firing: keeps spinLeft
	void SpinUpdate()
	{
		let mo = PlayerPawn(Owner);
		if (!mo || !mo.player)
			return;
		// not run last tic (the gun was firing, winding down or away): the hand's old place and what was left of the spin
		// are stale. They used to count: after a burst with the off hand on the barrels, the first ready tic read the hand's
		// whole move since before the burst as a swipe and the barrels spun up again by themselves.
		// 2026-12-12 code read: != 1, not > 1: after a map change maptime restarts and the old map's stamp is ahead of it
		// (rig proof 2026-12-12: SpinUpdate runs twice the tic a spin starts, Ready then PreSpin; 0 is that same tic, not stale)
		if (level.maptime - spinTic < 0 || level.maptime - spinTic > 1)
		{
			havePrevOff = false;
			spinLeft = 0;
		}
		spinTic = level.maptime;
		// A SNAP TURN IS NOT A SWIPE (rig proof 2026-12-12: 4 snap turns, the still off hand on the barrels, read 23 units
		// a tic and spun them up twice). The body's yaw jumps on the tic of the snap and the hand catches up a frame later,
		// so the hand seems to swing round the body: for SNAP_HOLD tics after a jump of SNAP_DEG or more the hand is not
		// read (the series' throw core does the same, tools/core/throw_template.zs).
		// 2026-12-12 (owner: "everything should have this fix", RSQ Melee's rule, rig: /home/claude/proof/snapfire): a fixed
		// hold is not enough. At a low frame rate the pre-turn frame can stand 5 tics or more, past SNAP_HOLD, and its
		// arrival read as the swipe. So a hand that did not move on the snap tic (against the body, world axes) is read
		// afresh again on the first tic it moves, up to TURN_WAIT tics later: the turn arriving.
		Vector3 q = RSVR_VRHand.OffPos(mo) - RSVR_HandSync.Body(mo);
		// 2026-12-12 code read (series combined rig check: RSQ Wheel's Hold Still hands a snap back the next tic, a second
		// step the other way): every step OWES one arrival. A step whose tic the hand moved pays an earlier step's debt if
		// one is owed and stays owed itself; each later move pays one and is read afresh, within TURN_WAIT.
		if (abs(Actor.DeltaAngle(spinYaw, mo.angle)) >= SNAP_DEG)
		{
			spinSnapTic = level.maptime + SNAP_HOLD;
			int owed = (spinStale && level.maptime <= spinTurnTo) ? spinOwed : 0;
			owed++;
			if ((q - prevOffQ).Length() >= STILL_UNITS) owed--;
			spinOwed = clamp(owed, 0, 3);
			spinStale = owed > 0;
			spinTurnQ = q; spinTurnTo = level.maptime + TURN_WAIT;
		}
		else if (spinStale)
		{
			if (level.maptime > spinTurnTo) { spinStale = false; spinOwed = 0; }
			else if ((q - spinTurnQ).Length() >= STILL_UNITS)
			{
				spinTurnQ = q;
				if (--spinOwed <= 0) { spinStale = false; spinOwed = 0; }
				havePrevOff = false;
			}
		}
		prevOffQ = q;
		spinYaw = mo.angle;
		if (level.maptime <= spinSnapTic && spinSnapTic - level.maptime <= SNAP_HOLD) havePrevOff = false;
		// 2026-12-12 code read: the off hand was the raw OffhandPos (last rendered frame) less mo.pos (this tic), in world
		// axes: walking, stairs, lifts and snap turns read as a 2.5-unit swipe and spun the barrels with no input (and
		// PreSpin blocks reload). Now HandSync's hand, against the body, turned into the body's frame.
		Vector3 rel = RSVR_HandSync.Flat(RSVR_VRHand.OffPos(mo) - RSVR_HandSync.Body(mo), -mo.angle);
		double moved = havePrevOff ? (rel - prevOffRel).Length() : 0;
		prevOffRel = rel;
		havePrevOff = true;
		if (!OffOnBarrels())
			return;
		if (mo.player.cmd.buttons & BT_OFFHANDATTACK)
			spinLeft = max(spinLeft, SPIN_LINGER);
		else if (moved >= SWIPE)
			spinLeft = max(spinLeft, SWIPE_SPIN);
	}
	const SNAP_DEG = 10.0;
	const SNAP_HOLD = 2;
	const STILL_UNITS = 0.5;	// map units: a hand that moved less than this on the snap tic "did not move" (a repeated frame)
	const TURN_WAIT = 35;		// tics a stale snap tic waits for the frame that turns the hand
	action state RSQWS_SpinReady()
	{
		invoker.SpinUpdate();
		if (invoker.spinLeft > 0 && invoker.Loaded() > 0)
		{
			A_StartSound("weapons/chaingun/start", CHAN_AUTO);
			A_StartSound("weapons/chaingun/spin", 7, CHANF_LOOPING);
			return ResolveState("PreSpin");
		}
		return RSQWS_Ready();
	}
	action state RSQWS_PreSpinTic()
	{
		invoker.SpinUpdate();
		invoker.spinLeft--;
		state k = RSQWS_KickCheck();
		if (k)
		{
			invoker.spinLeft = 0;
			A_StopSound(7);
			return k;
		}
		int b = player ? player.cmd.buttons : 0;
		if ((b & BT_ATTACK) && invoker.Loaded() > 0)
			return ResolveState("Hold");		// spun already: it fires at once
		if ((b & BT_ALTATTACK) && invoker.Loaded() > 0)
			return ResolveState("AltHold");
		if (invoker.spinLeft <= 0 || invoker.Loaded() <= 0)
		{
			invoker.spinLeft = 0;
			A_StopSound(7);
			return ResolveState("SpinDown");
		}
		if (invoker.spinLeft % 4 == 0)
			WOSB_GN_Buzzer.Start(self, 1, 0.3, 4);	// the off hand on the turning barrels
		A_WeaponReady(WRF_NOFIRE | WRF_NOBOB);
		return ResolveState(null);
	}
	States
	{
	Spawn:
		MNIG A -1;
		Stop;
	Select:
		CHAE A 0 A_StartSound("weapon/minigun", CHAN_WEAPON);
	SelectLoop:
		CHAE A 1 A_Raise;
		Loop;
	Deselect:	// the off hand's spin loop (channel 7) stops with the gun: switched away or dropped by a dying player in PreSpin, it ran on
		CHAE A 0 { A_StopSound(7); invoker.spinLeft = 0; }
	DeselectLoop:
		CHAE A 1 A_Lower;
		Loop;
	Ready:
		CHAE A 1 RSQWS_SpinReady();
		Loop;
	PreSpin:	// turned by the off hand (RSQWS_PreSpinTic): the trigger fires at once
		CHAF S 1 RSQWS_PreSpinTic();
		CHAF T 1 RSQWS_PreSpinTic();
		CHAE E 1 RSQWS_PreSpinTic();
		CHAE A 1 RSQWS_PreSpinTic();
		Loop;
	Fire:	// spin up
		CHAE A 0
		{
			if (invoker.Loaded() <= 0)
				return RSQWS_Empty();
			A_StartSound("weapons/chaingun/start", CHAN_AUTO);
			return ResolveState(null);
		}
		CHAF S 2;
		CHAF T 1;
		CHAE E 1;
		CHAE A 1;
		CHAF S 1;
		CHAF T 1;
		CHAE E 1;
		CHAE A 0 A_ReFire;
	SpinDown:
		CHAE A 0 A_StartSound("weapons/chaingun/stop", 6);
		CHAE A 1;
		CHAF S 1;
		CHAF T 1;
		CHAE E 1;
		CHAE A 2;
		CHAF S 2;
		CHAF T 2 RSQWS_Busy();
		CHAE E 3 RSQWS_Busy();
		CHAE A 3 RSQWS_Busy();
		CHAF S 3 RSQWS_Busy();
		CHAF T 4 RSQWS_Busy();
		CHAE E 4 RSQWS_Busy();
		Goto Ready;
	Hold:	// WoS's Hold / Hold2: four rounds a burst, five shots, a tracer every other burst
		CHAE A 0
		{
			A_AlertMonsters();
			A_StartSound("weapons/chaingun/fire", 7);	// 1.0 (owner 2026-12-05: "wos chaingun no fire sound"): the burst's gunshot (GNRC's MGFIRE); "spin" is now the motor whir only
			return RSQWS_Belt();
		}
		CHAF A 1 { A_GunFlash(); A_FireBullets(3, 2, -1, invoker.tracerTurn ? 1 : 5, "RSQWS_AltPuff3", 0); }
		CHAF B 1 RSQWS_Case();
		CHAF C 1 { A_FireBullets(3, 2, -1, invoker.tracerTurn ? 0 : 2, "RSQWS_AltPuff3", 0); RSQWS_Case(); return RSQWS_Belt(); }
		CHAF E 1
		{
			if (invoker.tracerTurn)
				A_FireProjectile('RSQWS_ChaingunTracer', frandom(-1.0, 1.0), false, 0, -1, 0, frandom(-1.0, 1.0));
			return RSQWS_Belt();
		}
		CHAF A 1 Bright { A_FireBullets(3, 2, -1, invoker.tracerTurn ? 1 : 2, "RSQWS_AltPuff3", 0); RSQWS_Case(); }
		CHAF B 1 { A_FireBullets(2, 2, -1, invoker.tracerTurn ? 0 : 10, "RSQWS_AltPuff3", 0); RSQWS_Case(); return RSQWS_Belt(); }
		CHAF C 1 A_FireBullets(3, 2, -1, invoker.tracerTurn ? 8 : 2, "RSQWS_AltPuff3", 0);
		CHAF E 1 { RSQWS_Case(); RSQWS_ShotFX(null); invoker.tracerTurn = !invoker.tracerTurn; }
		CHAE A 0 A_ReFire;
		Goto WindDown;
	AltFire:	// spin up for the RotaryPlasma
		CHAE A 0
		{
			if (invoker.Loaded() <= 0)
				return RSQWS_Empty();
			A_StartSound("weapon/minigun", CHAN_AUTO);
			A_StartSound("weapons/chaingun/start", CHAN_WEAPON);
			return ResolveState(null);
		}
		CHAF S 2;
		CHAF T 1;
		CHAE E 1;
		CHAE A 1;
		CHAF S 1;
		CHAF T 1;
		CHAE E 1;
		CHAE A 1;
		CHAF S 1;
		CHAF T 1;
		CHAE E 1;
		CHAE A 0 A_ReFire;
		Goto SpinDown;
	AltHold:	// WoS's: six rounds a burst, four RotaryPlasma
		CHAE A 0
		{
			A_AlertMonsters();
			A_StartSound("weapons/chaingun/spin", 7);
			A_StartSound("weapons/rotarypulse/fire", CHAN_WEAPON);
			return RSQWS_Belt(3);
		}
		CHAF A 1 { A_GunFlash(); A_FireProjectile('RSQWS_RotaryPlasma', frandom(-2.0, 2.0), false, -1, 0, 0, frandom(-2.0, 2.0)); RSQWS_Case(); RSQWS_Case(); }
		CHAF C 1 { A_FireProjectile('RSQWS_RotaryPlasma', frandom(-2.0, 2.0), false, -2, 0, 0, frandom(-1.0, 1.0)); RSQWS_Case(); RSQWS_Case(); A_StartSound("weapons/rotarypulse/fire", CHAN_WEAPON); return RSQWS_Belt(); }
		CHAF E 1 { A_FireProjectile('RSQWS_RotaryPlasma', frandom(-2.0, 2.0), false, 0, 0, 0, frandom(-2.0, 2.0)); RSQWS_Case(); RSQWS_Case(); return RSQWS_Belt(); }
		CHAF A 1 Bright { A_FireProjectile('RSQWS_RotaryPlasma', frandom(-2.0, 2.0), false, -1, 0, 0, frandom(-1.0, 1.0)); A_StartSound("weapons/rotarypulse/fire", CHAN_WEAPON); RSQWS_Case(); return RSQWS_Belt(); }
		CHAF C 1 Bright { A_FireProjectile('RSQWS_RotaryPlasma', frandom(-2.0, 2.0), false, -1, 0, 0, frandom(-2.0, 2.0)); RSQWS_ShotFX(null); }
		CHAF E 1;
		CHAE A 0 A_ReFire;
	WindDown:
		CHAE A 0 A_StartSound("weapons/chaingun/stop", 6);
		CHAF A 1;
		CHAF B 1;
		CHAF C 1;
		CHAF E 1;
		CHAF A 2;
		CHAF B 2;
		CHAF C 2;
		CHAF E 2;
		Goto SpinDown;
	Flash:
		TNT1 A 1 Bright A_Light2;
		TNT1 A 2 A_Light0;
		TNT1 A 1 Bright A_Light2;
		TNT1 A 1 A_Light1;
		TNT1 A 2 A_Light0;
		Goto LightDone;
	StockReload:	// WoS's: a new belt fed in
		CHAE A 6 A_StartSound("weapons/chaingun/feed", 5);
		CHAE A 10 { invoker.FillMag(); }
		CHAE A 4;
		Goto Ready;
	}
}

// ------------------------------------------------------------------------------------------------ Saturn V
// WoS's rocket: one SaturnRocket and six SaturnTracers a shot from a 12-rocket magazine. Alt fire is BD22 VR's lock-on
// (zscript/rsq/rlock.zs, SPEC): hold alt and up to three enemies near the barrel's line are painted; let go and a salvo
// of three Saturn rockets (one round each) goes down Fire, each homing on its lock.
class RSQWS_SaturnV : RSQWS_Gun replaces RocketLauncher
{
	Default
	{
		Weapon.SelectionOrder 2500;
		Weapon.SlotNumber 5;
		Weapon.AmmoType1 "RocketAmmo";
		Weapon.AmmoGive1 6;
		Weapon.AmmoType2 "RSQWS_RocketRounds";
		Inventory.PickupMessage "You got the Saturn V!";
		Inventory.PickupSound "weapons/fist/swing";
		Obituary "%o was sent to the moon by %k's Saturn Rocket";
		Tag "Saturn V";
		RSQWS_Gun.Kick 0.9, 10;
		RSQWS_Gun.KickBoth true;
		RSQWS_Gun.Chambered false;
	}
	States
	{
	Spawn:
		LAWN A -1;
		Stop;
	Select:
		MISG A 0 A_StartSound("weapons/launcher/ready", CHAN_WEAPON);
	SelectLoop:
		MISG A 1 A_Raise;
		Loop;
	Deselect:
		MISG A 1 A_Lower;
		Loop;
	Ready:
		MISG A 1 RSQWS_Ready();
		Loop;
	Fire:
		MISG A 0
		{
			if (!invoker.TakeRound())
				return RSQWS_Empty();
			A_StartSound("weapons/launcher/fire", 4);
			return ResolveState(null);
		}
		MISF A 1 A_GunFlash;
		MISF A 1 Bright A_AlertMonsters;
		MISF B 1 Bright
		{
			for (int k = 0; k < 6; k++)
				A_FireProjectile('RSQWS_SaturnTracer', frandom(-8.0, 8.0), false, 0, 0, 0, frandom(-4.0, 4.0));
			A_FireProjectile('RSQWS_SaturnRocket', 0, false, 0, 5);
			RSQWS_ShotFX(null);
		}
		MISF C 1;
		MISF D 1;
		MISF E 2;
		MISF G 4;
		MISG A 1 A_ReFire;
		Goto Ready;
	AltFire:	// BD22 VR's RSA_RLLock: held here while the lock-on paints (rlock.zs); letting go fires the salvo down Fire
	RSA_RLLock:
		"####" "#" 1 A_WeaponReady(WRF_NOFIRE | WRF_NOSECONDARY | WRF_NOSWITCH | WRF_NOBOB);
		"####" "#" 0 { if (player && (player.cmd.buttons & BT_ALTATTACK)) return ResolveState("RSA_RLLock"); return ResolveState("Ready"); }
	Flash:
		TNT1 A 2 Bright A_Light2;
		TNT1 A 2 Bright A_Light1;
		Goto LightDone;
	StockReload:
		MISR A 0 A_StartSound("weapons/launcher/up", 6);
		MISR ABCDEFGHIJKLMNO 1;
		MISR O 0 { invoker.FillMag(); A_StartSound("weapons/launcher/load", 5); }
		MISR PQRSTUVWXYZ 1;
		MISG A 2;
		Goto Ready;
	}
}

// ------------------------------------------------------------------------------------------------ Nova Rifle
// WoS's: a Plasma bolt a shot (it re-fires fast while held); alt charges and fires a NovaBall for five cells. The live
// scope is BD22 VR's, always on, 3x (rsq/scope_real.zs on the RailGun mesh).
class RSQWS_NovaRifle : RSQWS_Gun replaces PlasmaRifle
{
	Default
	{
		Weapon.SelectionOrder 100;
		Weapon.SlotNumber 6;
		Weapon.AmmoType1 "Cell";
		Weapon.AmmoGive1 60;
		Weapon.AmmoType2 "RSQWS_Cellpak";
		Inventory.PickupMessage "You got the Nova Rifle!";
		Inventory.PickupSound "weapons/fist/swing";
		Obituary "%o was Cronenberged by %k's Nova Rifle";
		Tag "Nova Rifle";
		RSQWS_Gun.Kick 0.3, 3;
		RSQWS_Gun.Chambered false;
		-WEAPON.NOAUTOFIRE
	}
	const NOVABALL = 5;	// the Nova Ball's cells (WoS)
	const NOVABALL_FULL = 13;	// tics to a full charge (WoS's fixed wait)
	States
	{
	Spawn:
		PLAS A -1;
		Stop;
	Select:
		RAIL A 0 A_StartSound("weapons/plasmagun/upsound", CHAN_WEAPON);
	SelectLoop:
		RAIL A 1 A_Raise;
		Loop;
	Deselect:
		RAIL A 1 A_Lower;
		Loop;
	Ready:
		RAIL A 1 RSQWS_Ready();
		Loop;
	Fire:
		RAIL A 0
		{
			if (!invoker.TakeRound())
				return RSQWS_Empty();
			A_GunFlash();
			A_AlertMonsters();
			A_StartSound("weapons/plasmagun/fire", CHAN_WEAPON);
			return ResolveState(null);
		}
		RAIF B 1 Bright A_FireProjectile('RSQWS_Plasma', 0, false, -1, 1);
		RAIF D 1 A_ReFire;
		RAIF B 1 A_ReFire;
		RAIL A 0 RSQWS_ShotFX(null);
		RAIL A 12;
		RAIL A 6;
		Goto Ready;
	AltFire:	// WoS's charge: five cells, the NovaBall. It needs all five (owner 03:30): fewer, and it reloads or clicks dry.
				// Hold to charge, let go to fire (owner 03:33): full after WoS's 13 tics (RSQWS_Gun.RSQWS_ChargeTic)
		RAIL A 0
		{
			if (invoker.Loaded() < NOVABALL)
				return RSQWS_Empty();
			invoker.chargeTics = 0;
			RSQWS_ChargeGlow.Start(self, invoker, NOVABALL_FULL, 0);	// the glow, the buzz and the hand (charge.zs)
			A_StartSound("weapons/plasmagun/charge", CHAN_AUTO);
			return ResolveState(null);
		}
	AltCharge:
		RAIL A 1 RSQWS_ChargeTic(NOVABALL_FULL, "AltShot");
		Loop;
	AltShot:
		RAIL A 0
		{
			RSQWS_ChargeGlow.ReleaseOf(self, invoker);
			if (!invoker.TakeRound(NOVABALL))
				return RSQWS_Empty();
			invoker.Kick(0.9, 10, 1);	// the charged ball
			A_GunFlash();
			A_StartSound("weapons/plasmagun/fire", CHAN_WEAPON);
			A_FireProjectile('RSQWS_NovaBall', 0, false);
			A_AlertMonsters();
			return ResolveState(null);
		}
		RAIF D 1 Bright;
		RAIF B 1;
		RAIF C 1;
		RAIF E 1 RSQWS_ShotFX(null);
		RAIF G 12;
		RAIF E 2;
		RAIF C 4;
		RAIL A 2 A_StartSound("weapons/plasmagun/beep", 6);
		RAIL A 6;
		Goto Ready;
	Flash:
		TNT1 A 2 Bright A_Light1;
		Goto LightDone;
	StockReload:
		RAIR A 0 A_StartSound("weapons/plasmagun/reload", 6);
		RAIR ABCDEFGHI 1;
		RAIR I 0 { invoker.FillMag(); }
		RAIR JKLMNOPQRS 1;
		RAIL A 2;
		Goto Ready;
	}
}

// ------------------------------------------------------------------------------------------------ Titan
// WoS's: fire is a Nova for five cells, alt the Hyper Nova for forty (a charge first). A 160-cell magazine.
class RSQWS_TITAN : RSQWS_Gun replaces BFG9000
{
	Default
	{
		Weapon.SelectionOrder 2800;
		Weapon.SlotNumber 7;
		Weapon.AmmoType1 "Cell";
		Weapon.AmmoGive1 80;
		Weapon.AmmoType2 "RSQWS_BFGCell";
		Obituary "%o went to plaid from %k's Titan";
		Inventory.PickupMessage "You got the Titan! Oh, yes.";
		Inventory.PickupSound "weapons/fist/swing";
		Tag "Titan";
		RSQWS_Gun.Kick 0.9, 12;
		RSQWS_Gun.KickBoth true;
		RSQWS_Gun.Chambered false;
	}
	const NOVA = 5;			// WoS's costs. Each shot needs all of it (owner 03:30): fewer, and it reloads or clicks dry.
	const HYPERNOVA = 40;
	const HYPERNOVA_FULL = 34;	// tics to a full charge (WoS's fixed wait)
	States
	{
	Spawn:
		DEBF A -1;
		Stop;
	Select:
		NKLG A 0 A_StartSound("weapons/bfg/pickup", CHAN_WEAPON);
	SelectLoop:
		NKLG A 1 A_Raise;
		Loop;
	Deselect:
		NKLG A 1 A_Lower;
		Loop;
	Ready:
		NKLG A 1 RSQWS_Ready();
		Loop;
	Fire:
		NKLG A 0 { if (invoker.Loaded() < NOVA) return RSQWS_Empty(); A_GunFlash(); return ResolveState(null); }
		NKLG A 6;
		NKLF A 0
		{
			if (!invoker.TakeRound(NOVA))
				return RSQWS_Empty();
			A_StartSound("weapons/bfg/fire", 5);
			RSQWS_ShotFX(null);
			return ResolveState(null);
		}
		NKLF E 1 Bright A_FireProjectile('RSQWS_Nova', 0, false);
		NKLF E 2;
		NKLF G 2;
		NKLF K 2;
		NKLG A 2;
		NKLG A 0 A_ReFire;
		NKLG A 0 A_StartSound("weapons/plasmagun/beep", CHAN_WEAPON);
		NKLG A 8;
		Goto Ready;
	AltFire:
		NKLG A 0
		{
			if (invoker.Loaded() < HYPERNOVA)
				return RSQWS_Empty();
			A_StartSound("weapons/bfg/start", 5);
			A_StartSound("weapons/bfg/classic", CHAN_WEAPON);
			A_GunFlash();
			invoker.chargeTics = 0;
			RSQWS_ChargeGlow.Start(self, invoker, HYPERNOVA_FULL, 1);	// the glow, the buzz and the hand (charge.zs)
			return ResolveState(null);
		}
	AltCharge:	// hold to charge, let go to fire (owner 03:33): full after WoS's 34 tics (RSQWS_Gun.RSQWS_ChargeTic)
		NKLG A 1 RSQWS_ChargeTic(HYPERNOVA_FULL, "AltShot");
		Loop;
	AltShot:
		NKLF A 0
		{
			RSQWS_ChargeGlow.ReleaseOf(self, invoker);
			if (!invoker.TakeRound(HYPERNOVA))
				return RSQWS_Empty();
			A_StartSound("rsqws/titan/hyper", 5);	// the Hyper Nova let go: it had no sound of its own (RS Combat FX's BFG alt fire)
			invoker.Kick(1.0, 16, 1);
			RSQWS_ShotFX(null);
			return ResolveState(null);
		}
		NKLF E 1 Bright A_FireProjectile('RSQWS_HyperNova', 0, false);
		NKLF E 2 Bright;
		NKLF K 6;
		NKLG A 6;
		NKLF K 6;
		NKLG A 6;
		NKLF K 6;
		NKLG A 2 A_StartSound("weapons/plasmagun/beep", 7);
		NKLG A 10;
		NKLG A 0 A_ReFire;
		Goto Ready;
	Flash:
		TNT1 A 3 Bright A_Light1;
		TNT1 A 3 Bright A_Light2;
		Goto LightDone;
	StockReload:
		NKLG A 8 A_StartSound("weapons/bfg/reload", 6);
		NKLG A 12 { invoker.FillMag(); }
		NKLG A 6;
		Goto Ready;
	}
}
