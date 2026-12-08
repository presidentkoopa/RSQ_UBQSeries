// THE PLAYER CLASSES: New Game asks which set you play (MAPINFO.rsvp PlayerClasses).
//   Vanilla    Doom's start (fist, pistol, 50 bullets) and Doom's guns, exactly (vanilla.zs). weaponSet 0.
//   Vanilla+   RS_VR_Weapons' Vanilla+ set (plusguns.gen.zs: RSVP_PlayerPlus, its slots generated with the guns). weaponSet 1.

class RSVP_PlayerVanilla : DoomPlayer
{
	int weaponSet;		// 0 Vanilla, 1 Vanilla+ (RSVP_PairPickup.SetOf)
	property WeaponSet: weaponSet;
	bool quickUp;		// the main trigger has been let go since the last pull (Unlock Fire Rates)
	int quickLast;		// the tic of the last quick shot

	// UNLOCK FIRE RATES (rsvp_vanilla_unlock): Vanilla's guns fire on every new pull, as fast as a hand can pull
	// (owner 2026-12-08: "i can fire IRL six times per second"), no faster than the gun's gap. Before the guns tick.
	override void PlayerThink()
	{
		QuickPull();
		Super.PlayerThink();
	}

	static int QuickGap(Weapon w)
	{
		if (w is 'RSVP_Pistol')			return 4;
		if (w is 'RSVP_Shotgun')		return 6;
		if (w is 'RSVP_SuperShotgun')	return 8;
		if (w is 'RSVP_RocketLauncher')	return 6;
		if (w is 'RSVP_PlasmaRifle')	return 3;
		return 0;	// the fist, the saw, the chaingun, the BFG: Doom's
	}

	void QuickPull()
	{
		if (!player || player.mo != self)
			return;
		bool down = (player.cmd.buttons & BT_ATTACK) != 0;
		bool fresh = down && quickUp;
		if (!down)
			quickUp = true;
		if (!fresh || !rsvp_vanilla_unlock)
			return;
		quickUp = false;
		let w = player.ReadyWeapon;
		int gap = QuickGap(w);
		if (gap <= 0 || level.maptime - quickLast < gap || player.PendingWeapon != WP_NOCHANGE)
			return;
		let psp = player.FindPSprite(PSP_WEAPON);
		State qf = w.FindState('QuickFire');
		if (!psp || !qf || !psp.CurState)
			return;
		// only from Ready or from inside the gun's own shot (not while it is raised, lowered or reloading elsewhere)
		if (!w.InStateSequence(psp.CurState, w.FindState('Ready')) && !w.InStateSequence(psp.CurState, w.FindState('Fire')) && !w.InStateSequence(psp.CurState, qf))
			return;
		if (!w.CheckAmmo(Weapon.PrimaryFire, false))
			return;
		quickLast = level.maptime;
		player.refire = 0;
		w.bAltFire = false;
		player.SetPSprite(PSP_WEAPON, qf);
	}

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
