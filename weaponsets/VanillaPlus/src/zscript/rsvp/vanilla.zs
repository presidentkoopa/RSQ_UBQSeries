// VANILLA: Doom's guns, exactly. Each is Doom's own class underneath (so every rule, number, sound and pickup line is
// Doom's, and another mod asking "is this a Shotgun?" still gets yes), drawn as RS_VR_Weapons' Vanilla mesh.
//
// THE ONLY CHANGES are the frames the model is drawn on:
//  - The states are Doom's, tic for tic: every action happens on the same tic after the trigger as in Doom, and
//    every state lasts the same in total. Where a mesh has its own animation (the pistol's slide, the shotgun's
//    kick and pump, the super shotgun's break-open and reload) a Doom state is split into several shorter ones
//    that walk those mesh frames; the action stays on the first of them. tools/build.py ANIM has the frame lists.
//  - Doom's flash sprites are TNT1: a 2D flash has no place on a 3D gun. The flash still lights the room
//    (A_Light1 / A_Light2), as Doom's does.
//  - The sprites (RV**) are 1x1 clear lumps the model is drawn over (tools/build.py: QZD will not let you pick up
//    a gun whose Ready frame has no sprite).
//
// UNLOCK FIRE RATES (menu, rsvp_vanilla_unlock, off by default): a NEW pull (the trigger let go and pulled again) jumps
// to the gun's QuickFire state at once, through Doom's wind-up and recovery, no closer than its QuickGap tics to the
// last; holding the trigger keeps Doom's own refire (players.zs RSVP_PlayerVanilla.QuickPull).
//
// Doom's numbers, from QuestZDoom 17.3's own zscript/actors/doom/weapon*.zs (qzdoom.pk3), read 2026-12-07.

class RSVP_Fist : Fist
{
	States
	{
	Ready:
		RVFS A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVFS A 1 A_Lower;
		Loop;
	Select:
		RVFS A 1 A_Raise;
		Loop;
	Fire:
		RVFS B 4;
		RVFS C 4 A_Punch;
		RVFS D 5;
		RVFS C 4;
		RVFS B 5 A_ReFire;
		Goto Ready;
	}
}

class RSVP_Chainsaw : Chainsaw
{
	States
	{
	Ready:
		RVCS CD 4 A_WeaponReady;
		Loop;
	Deselect:
		RVCS C 1 A_Lower;
		Loop;
	Select:
		RVCS C 1 A_Raise;
		Loop;
	Fire:
		RVCS AB 4 A_Saw;
		RVCS B 0 A_ReFire;
		Goto Ready;
	}
}

class RSVP_Pistol : Pistol
{
	States
	{
	Ready:
		RVPS A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVPS A 1 A_Lower;
		Loop;
	Select:
		RVPS A 1 A_Raise;
		Loop;
	Fire:
		RVPS A 4;					// Doom: PISG A 4
	QuickFire:	// Unlock Fire Rates (players.zs): a new pull starts here
		RVPS B 2 A_FirePistol;		// Doom: PISG B 6 A_FirePistol (mesh 1-3: the slide goes back)
		RVPS C 2;
		RVPS D 2;
		RVPS E 2;					// Doom: PISG C 4 (mesh 4-5: home)
		RVPS F 2;
		RVPS A 5 A_ReFire;			// Doom: PISG B 5 A_ReFire
		Goto Ready;
	Flash:
		TNT1 A 7 Bright A_Light1;
		Goto LightDone;
		TNT1 A 7 Bright A_Light1;
		Goto LightDone;
	}
}

class RSVP_Shotgun : Shotgun
{
	States
	{
	Ready:
		RVSG A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVSG A 1 A_Lower;
		Loop;
	Select:
		RVSG A 1 A_Raise;
		Loop;
	Fire:
		RVSG A 3;					// Doom: SHTG A 3
	QuickFire:
		RVSG B 1 A_FireShotgun;		// Doom: SHTG A 7 A_FireShotgun (mesh 1-11: the kick and back)
		RVSG CDEFGH 1;
		RVSG IJKLMNOPQR 2;			// Doom: SHTG BC 5, D 4, CB 5 = 24 (mesh 12-25: the pump)
		RVSG STUV 1;
		RVSG A 3;					// Doom: SHTG A 3
		RVSG A 7 A_ReFire;			// Doom: SHTG A 7 A_ReFire
		Goto Ready;
	Flash:
		TNT1 A 4 Bright A_Light1;
		TNT1 A 3 Bright A_Light2;
		Goto LightDone;
	}
}

class RSVP_SuperShotgun : SuperShotgun
{
	States
	{
	Ready:
		RVSS A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVSS A 1 A_Lower;
		Loop;
	Select:
		RVSS A 1 A_Raise;
		Loop;
	Fire:
		RVSS A 3;					// Doom: SHT2 A 3
	QuickFire:
		RVSS B 1 A_FireShotgun2;	// Doom: SHT2 A 7 A_FireShotgun2 (mesh 1-7: the kick)
		RVSS CDEFGH 1;
		RVSS I 3;					// Doom: SHT2 B 7
		RVSS J 4;
		RVSS K 7 A_CheckReload;		// Doom: SHT2 C 7 A_CheckReload
		RVSS L 3 A_OpenShotgun2;	// Doom: SHT2 D 7 A_OpenShotgun2 (mesh 11-12: open)
		RVSS M 4;
		RVSS N 3;					// Doom: SHT2 E 7 (mesh 13-14: the spent shells out)
		RVSS O 4;
		RVSS P 2 A_LoadShotgun2;	// Doom: SHT2 F 7 A_LoadShotgun2 (mesh 15-17: the new ones in)
		RVSS Q 2;
		RVSS R 3;
		RVSS STU 2;					// Doom: SHT2 G 6
		RVSS V 2 A_CloseShotgun2;	// Doom: SHT2 H 6 A_CloseShotgun2 (mesh 21-23: shut)
		RVSS WX 2;
		RVSS A 5 A_ReFire;			// Doom: SHT2 A 5 A_ReFire
		Goto Ready;
	Flash:
		TNT1 A 4 Bright A_Light1;
		TNT1 A 3 Bright A_Light2;
		Goto LightDone;
	}
}

class RSVP_Chaingun : Chaingun
{
	States
	{
	Ready:
		RVCG A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVCG A 1 A_Lower;
		Loop;
	Select:
		RVCG A 1 A_Raise;
		Loop;
	Fire:
		RVCG AB 4 A_FireCGun;		// two states, as Doom's: A_FireCGun picks the flash by which one it is
		RVCG B 0 A_ReFire;
		Goto Ready;
	Flash:
		TNT1 A 5 Bright A_Light1;
		Goto LightDone;
		TNT1 A 5 Bright A_Light2;
		Goto LightDone;
	}
}

class RSVP_RocketLauncher : RocketLauncher
{
	States
	{
	Ready:
		RVRL A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVRL A 1 A_Lower;
		Loop;
	Select:
		RVRL A 1 A_Raise;
		Loop;
	Fire:
		RVRL B 8 A_GunFlash;
		RVRL B 12 A_FireMissile;
		RVRL B 0 A_ReFire;
		Goto Ready;
	QuickFire:	// Unlock Fire Rates: the flash and the rocket together, no wind-up
		RVRL B 0 A_GunFlash;
		RVRL B 12 A_FireMissile;
		RVRL B 0 A_ReFire;
		Goto Ready;
	Flash:
		TNT1 A 3 Bright A_Light1;
		TNT1 A 4 Bright;
		TNT1 AA 4 Bright A_Light2;
		Goto LightDone;
	}
}

class RSVP_PlasmaRifle : PlasmaRifle
{
	States
	{
	Ready:
		RVPL A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVPL A 1 A_Lower;
		Loop;
	Select:
		RVPL A 1 A_Raise;
		Loop;
	Fire:
	QuickFire:
		RVPL A 3 A_FirePlasma;
		RVPL B 20 A_ReFire;
		Goto Ready;
	Flash:
		TNT1 A 4 Bright A_Light1;
		Goto LightDone;
		TNT1 A 4 Bright A_Light1;
		Goto LightDone;
	}
}

class RSVP_BFG9000 : BFG9000
{
	States
	{
	Ready:
		RVBF A 1 A_WeaponReady;
		Loop;
	Deselect:
		RVBF A 1 A_Lower;
		Loop;
	Select:
		RVBF A 1 A_Raise;
		Loop;
	Fire:
		RVBF A 20 A_BFGsound;
		RVBF B 10 A_GunFlash;
		RVBF B 10 A_FireBFG;
		RVBF B 20 A_ReFire;
		Goto Ready;
	Flash:
		TNT1 A 11 Bright A_Light1;
		TNT1 A 6 Bright A_Light2;
		Goto LightDone;
	}
}
