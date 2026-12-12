// THE PLAYER CLASSES: New Game asks which set you play (MAPINFO.rsvp PlayerClasses).
//   Vanilla    Doom's start (fist, pistol, 50 bullets) and Doom's guns, exactly (vanilla.zs). weaponSet 0.
//   Vanilla+   RS_VR_Weapons' Vanilla+ set (plusguns.gen.zs: RSVP_PlayerPlus, its slots generated with the guns). weaponSet 1.

class RSVP_PlayerVanilla : DoomPlayer
{
	int weaponSet;		// 0 Vanilla, 1 Vanilla+ (RSVP_PairPickup.SetOf)
	property WeaponSet: weaponSet;
	bool quickUp[2];	// each hand's trigger has been let go since its last pull (Unlock Fire Rates)
	int quickLast[2];	// the tic of each hand's last quick shot

	// UNLOCK FIRE RATES (rsvp_vanilla_unlock): Vanilla's guns fire on every new pull, as fast as a hand can pull
	// (owner 2026-12-08: "i can fire IRL six times per second"), no faster than the gun's gap; both hands (dual wield).
	// Before the guns tick.
	override void PlayerThink()
	{
		QuickPull(0);
		QuickPull(1);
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

	void QuickPull(int hand)
	{
		if (!player || player.mo != self)
			return;
		bool down = (player.cmd.buttons & (hand ? BT_OFFHANDATTACK : BT_ATTACK)) != 0;
		bool fresh = down && quickUp[hand];
		if (!down)
			quickUp[hand] = true;
		if (!fresh || !rsvp_vanilla_unlock)
			return;
		quickUp[hand] = false;
		let w = hand ? player.OffhandWeapon : player.ReadyWeapon;
		int gap = QuickGap(w);
		// 2026-12-12 code read: quickLast is a maptime stamp on the pawn, and the pawn travels; on the next map maptime
		// starts at 0, so the gap came out negative (always < gap) and every pull was refused until the new map had run
		// as long as the old one. A negative gap (a stamp from another map) now counts as long ago.
		int dt = level.maptime - quickLast[hand];
		if (gap <= 0 || (dt >= 0 && dt < gap) || (!hand && player.PendingWeapon != WP_NOCHANGE))
			return;
		let psp = player.FindPSprite(hand ? PSP_OFFHANDWEAPON : PSP_WEAPON);
		State qf = w.FindState('QuickFire');
		if (!psp || !qf || !psp.CurState)
			return;
		// only from Ready or from inside the gun's own shot (not while it is raised, lowered or reloading elsewhere)
		if (!w.InStateSequence(psp.CurState, w.FindState('Ready')) && !w.InStateSequence(psp.CurState, w.FindState('Fire')) && !w.InStateSequence(psp.CurState, qf))
			return;
		if (!w.CheckAmmo(Weapon.PrimaryFire, false))
			return;
		quickLast[hand] = level.maptime;
		player.refire = 0;
		w.bAltFire = false;
		player.SetPSprite(hand ? PSP_OFFHANDWEAPON : PSP_WEAPON, qf);
	}
}
