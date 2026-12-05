// WoS_Reloaded's own handler (0.9, GNRC_Reloaded 0.8's, for this pack's guns):
//   - the start kit for ANY player class: this pack's three classes start with their own guns. Another mod's player
//     class (some gameplay mods set their own) starts with Doom's guns: each of those that this pack replaces becomes
//     this pack's gun (Doom's Pistol -> the Beretta, Doom's Fist -> the Knuckles...), and the Knuckles and the Beretta
//     are always there. Its own guns and items are left alone. Once a life (a token that travels with the inventory
//     and goes with it on a pistol start). The guns load themselves on first pickup (RSQWS_Gun.AttachToOwner);
//   - BD22 VR's held-trigger fix on every player (RSQWS_TriggerHeld below; RSQWS_Gun.semiHeld);
//   - Start With Two Pistols (rsq_dual_start, on): at the start of a life the off hand takes the second Beretta (the
//     option did nothing in 0.8: BD22 VR's own-both rule gave the copy and the off hand started empty); off, the second
//     Beretta is carried but not raised, and the Dual key raises it. When the main hand switches to another weapon the
//     second Beretta is put away by itself; the Dual key brings it back.
// Logs (rsq_switch_log 1, the pack's debug log): "RSQWS kit", "RSQWS start", "RSQWS stow".

class RSQWS_KitGiven : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNDROPPABLE; +INVENTORY.UNTOSSABLE; +INVENTORY.QUIET } }

// BD22 VR's semiauto.zs RSQ_TriggerHeld for this pack: before the player thinks, attackdown is set the way upstream
// GZDoom keeps it, down while a trigger (primary or alt) has stayed down since the last tic, so +NOAUTOFIRE holds a held
// trigger again (QuestZDoom 17.3 player.zs stores CheckWeaponFire's result there, false whenever NOAUTOFIRE just held
// the shot back). The alt is read too (the Coach Gun's both-barrels alt). RSQWS_Handler gives it to every player.
class RSQWS_TriggerHeld : Inventory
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

class RSQWS_Handler : EventHandler
{
	int dualBy[MAXPLAYERS];		// Start With Two Pistols: the off hand takes the second Beretta by this tic (0: not wanted)
	Weapon mainPrev[MAXPLAYERS];	// the main hand's weapon last tic (the second Beretta is stowed when it changes)
	bool stowWant[MAXPLAYERS];

	static bool Logs(PlayerPawn mo)
	{
		let c = mo && mo.player ? CVar.GetCVar('rsq_switch_log', mo.player) : null;
		return c && c.GetInt() > 0;
	}

	override void PlayerEntered(PlayerEvent e) { Kit(e.PlayerNumber); }
	override void PlayerRespawned(PlayerEvent e) { Kit(e.PlayerNumber); }

	void Kit(int n)
	{
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n])
			return;
		let mo = players[n].mo;
		if (!mo || mo.CountInv('RSQWS_KitGiven') > 0)
			return;
		mo.GiveInventory('RSQWS_KitGiven', 1);
		dualBy[n] = level.maptime + 105;	// a start: the two pistols, once the Beretta is up (WorldTick)
		if (mo is 'RSQWS_StartBase')
			return;		// this pack's own classes: their StartItems are the kit
		let p = mo.player;
		bool swapped = false;
		// Doom's guns this pack replaces become this pack's (the exact Doom class only: a mod's own guns stay)
		Array<Inventory> doom;
		for (let i = mo.Inv; i; i = i.Inv)
		{
			if (!(i is 'Weapon'))
				continue;
			class<Weapon> rep = (class<Weapon>)(Actor.GetReplacement(i.GetClass()));
			String rn = "";
			if (rep)
				rn = rep.GetClassName();
			if (rep && rep != i.GetClass() && rn.Left(6) == "RSQWS_")
				doom.Push(i);
		}
		for (int k = 0; k < doom.Size(); k++)
		{
			let w = Weapon(doom[k]);
			if (!w)
				continue;
			class<Actor> rep = Actor.GetReplacement(w.GetClass());
			if (Logs(mo))
				Console.Printf("RSQWS kit: %s -> %s", w.GetClassName(), rep.GetClassName());
			if (p && p.ReadyWeapon == w)
				swapped = true;
			Name rname = rep.GetClassName();
			mo.TakeInventory(w.GetClass(), w.Amount);
			RSQ_Dual.GiveBare(mo, rname);	// no ammo of its own and no switch (as Doom's start items: emptied first)
		}
		// the kit, whole: the Knuckles and the Beretta (every one of this pack's classes that has a pistol starts with them)
		RSQ_Dual.GiveBare(mo, 'RSQWS_Knuckles');
		RSQ_Dual.GiveBare(mo, 'RSQWS_Beretta');
		if (p && (swapped || !p.ReadyWeapon || p.ReadyWeapon is 'Fist'))
			mo.A_SelectWeapon('RSQWS_Beretta');
		if (Logs(mo))
			Console.Printf("RSQWS kit: player %d (%s): Beretta %d (loaded %d), Knuckles %d, Clip %d", n, mo.GetClassName(),
				mo.CountInv('RSQWS_Beretta'), mo.CountInv('RSQWS_9mm'), mo.CountInv('RSQWS_Knuckles'), mo.CountInv('Clip'));
	}

	override void WorldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo)
				continue;
			let mo = players[n].mo;
			let p = mo.player;
			if (mo.CountInv('RSQWS_TriggerHeld') <= 0)
				mo.GiveInventory('RSQWS_TriggerHeld', 1);
			// Start With Two Pistols: the second Beretta into the off hand, as the Dual key does (RSQ_Dual.Toggle)
			if (dualBy[n] > 0)
			{
				let cp = mo.FindInventory('RSQ_Off_RSQWS_Beretta');
				if (level.maptime > dualBy[n] || RSQ.PlayerInt(mo, 'rsq_dual_start', 1) == 0 || RSQ.PlayerInt(mo, 'rsq_dual_0', 1) == 0
					|| p.OffhandWeapon is 'RSQ_Off_RSQWS_Beretta')
					dualBy[n] = 0;
				else if (cp && p.ReadyWeapon is 'RSQWS_Beretta' && !p.ReadyWeapon.bOffhandWeapon && (p.WeaponState & WF_WEAPONREADY)
					&& p.PendingWeapon == WP_NOCHANGE && (!p.OffhandWeapon || p.OffhandWeapon is 'RSQ_Hands'))
				{
					RSQ_Dual.Toggle(mo);
					dualBy[n] = 0;
					if (Logs(mo))
						Console.Printf("RSQWS start t%d: Start With Two Pistols: the second Beretta into the off hand", level.maptime);
				}
			}
			// the second Beretta is stowed when the main hand switches away from the Beretta; the Dual key (RSQ_Dual.Toggle)
			// is the same move, done once the switch has finished
			let rw = p.ReadyWeapon;
			if (rw != mainPrev[n] && mainPrev[n] && rw && !(rw is 'RSQWS_Beretta' && !rw.bOffhandWeapon) && p.OffhandWeapon is 'RSQ_Off_RSQWS_Beretta')
				stowWant[n] = true;
			mainPrev[n] = rw;
			if (stowWant[n])
			{
				if (!(p.OffhandWeapon is 'RSQ_Off_RSQWS_Beretta') || (rw is 'RSQWS_Beretta' && !rw.bOffhandWeapon))
					stowWant[n] = false;
				else if (p.PendingWeapon == WP_NOCHANGE && mo.health > 0)
				{
					RSQ_Dual.Toggle(mo);
					stowWant[n] = false;
					if (Logs(mo))
						Console.Printf("RSQWS stow t%d: the main hand took %s: the second Beretta put away", level.maptime, rw ? rw.GetClassName() : 'none');
				}
			}
		}
	}
}
