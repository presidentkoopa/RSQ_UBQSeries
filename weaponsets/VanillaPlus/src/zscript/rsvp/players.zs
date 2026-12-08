// THE PLAYER CLASSES: New Game asks which set you play (MAPINFO.rsvp PlayerClasses).
//   Vanilla    Doom's start (fist, pistol, 50 bullets) and Doom's guns, exactly (vanilla.zs). weaponSet 0.
//   Vanilla+   RS_VR_Weapons' Vanilla+ set (plusguns.gen.zs: RSVP_PlayerPlus, its slots generated with the guns). weaponSet 1.

class RSVP_PlayerVanilla : DoomPlayer
{
	int weaponSet;		// 0 Vanilla, 1 Vanilla+ (RSVP_PairPickup.SetOf)
	property WeaponSet: weaponSet;

	Default
	{
		RSVP_PlayerVanilla.WeaponSet 0;
		Player.DisplayName "Vanilla";
		// a class's start items start afresh at its first StartItem (thingdef_properties.cpp: bag.DropItemSet)
		Player.StartItem "RSVP_Pistol";
		Player.StartItem "RSVP_Fist";
		Player.StartItem "Clip", 50;
		Player.WeaponSlot 1, "RSVP_Fist", "RSVP_Chainsaw";
		Player.WeaponSlot 2, "RSVP_Pistol";
		Player.WeaponSlot 3, "RSVP_Shotgun", "RSVP_SuperShotgun";
		Player.WeaponSlot 4, "RSVP_Chaingun";
		Player.WeaponSlot 5, "RSVP_RocketLauncher";
		Player.WeaponSlot 6, "RSVP_PlasmaRifle";
		Player.WeaponSlot 7, "RSVP_BFG9000";
	}
}
