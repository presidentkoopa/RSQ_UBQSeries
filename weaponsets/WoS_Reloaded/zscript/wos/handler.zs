// WoS_Reloaded's own handler (0.9, GNRC_Reloaded 0.8's, for this pack's guns):
//   - the start kit for ANY player class: this pack's three classes start with their own guns. Another mod's player
//     class (some gameplay mods set their own) starts with Doom's guns: each of those that this pack replaces becomes
//     this pack's gun (Doom's Pistol -> the Beretta, Doom's Fist -> the Knuckles...), and the Knuckles and the Beretta
//     are always there. Its own guns and items are left alone. Once a life (a token that travels with the inventory
//     and goes with it on a pistol start). The guns load themselves on first pickup (RSQWS_Gun.AttachToOwner);
//   - BD22 VR's held-trigger fix on every player (RSQWS_TriggerHeld below; RSQWS_Gun.semiHeld);
//   - Start With Both Guns (rsq_dual_start, on; owner 2026-12-05 04:44: "why do i start with offhand copy if i pick
//     something like pistol and 1911, instead of starting with pistol and 1911"): a start begins with its two guns, one
//     in each hand -- Pistol + Shotgun: the Beretta and the Riot Gun; Pistol + 1911: the Beretta and the 1911; Shotgun +
//     MP40: the Riot Gun and the MP40 -- the second as its off-hand version (BD22 VR's rule: owning a gun is owning both
//     versions). Another mod's class: a Beretta in each hand. Off: the main gun only. The fists stay one switch away in
//     either hand. When the main hand leaves a gun whose second copy is in the off hand, that copy is put away by itself;
//     the Dual key brings it back.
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
	int dualBy[MAXPLAYERS];		// Start With Both Guns: the off hand takes its gun by this tic (0: not wanted)
	Name startMain[MAXPLAYERS], startOff[MAXPLAYERS];	// this start's two guns (startOff: the main class; its off-hand version goes in)
	Weapon mainPrev[MAXPLAYERS];	// the main hand's weapon last tic (the second Beretta is stowed when it changes)
	bool stowWant[MAXPLAYERS];
	Weapon stowOf[MAXPLAYERS];	// the off-hand copy waiting to be put away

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
		dualBy[n] = level.maptime + 105;	// a start: the two guns, once the main one is up (WorldTick)
		startMain[n] = 'RSQWS_Beretta';
		startOff[n] = 'RSQWS_Beretta';
		if (mo is 'RSQWS_PistolShotgunPlayer')		startOff[n] = 'RSQWS_Riotgun';
		else if (mo is 'RSQWS_Pistol1911Player')	startOff[n] = 'RSQWS_1911';
		else if (mo is 'RSQWS_ShotgunMP40Player')	{ startMain[n] = 'RSQWS_Riotgun'; startOff[n] = 'RSQWS_MP40'; }
		if (mo is 'RSQWS_StartBase')
		{
			mo.A_SelectWeapon(startMain[n]);	// this pack's own classes: their StartItems are the kit; the main gun up first
			return;
		}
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
			// 1.0 (owner 2026-12-05: "it needs a DUAL button like in BD22"): BD22's Dual button is +user3 (its guns gave StartDualWield,
			// which RSQ_Dual turns into the swap: the gun's off-hand version into the off hand, or the off hand back to the fist). These
			// guns don't, so +user3 gives it here: a controller button bound for BD22 VR works the same in this set. The Dual Wield
			// key (KEYCONF, netevent rsq_dual) does the same.
			if ((p.cmd.buttons & BT_USER3) && !(p.oldbuttons & BT_USER3))
				mo.GiveInventory('StartDualWield', 1);
			// Start With Both Guns: the start's second gun, as its off-hand version, into the off hand (as the Dual key raises one)
			if (dualBy[n] > 0)
			{
				Name offName = Name("RSQ_Off_" .. startOff[n]);
				class<Inventory> oc = offName;
				let cp = oc ? Weapon(mo.FindInventory(oc)) : null;
				class<Inventory> mc = startMain[n];
				bool sameGun = startOff[n] == startMain[n];
				if (level.maptime > dualBy[n] || RSQ.PlayerInt(mo, 'rsq_dual_start', 1) == 0
					|| sameGun && RSQ.PlayerInt(mo, 'rsq_dual_0', 1) == 0 || (cp && p.OffhandWeapon == cp))
					dualBy[n] = 0;
				else if (cp && mc && p.ReadyWeapon is mc && !p.ReadyWeapon.bOffhandWeapon && (p.WeaponState & WF_WEAPONREADY)
					&& p.PendingWeapon == WP_NOCHANGE && (!p.OffhandWeapon || p.OffhandWeapon is 'RSQ_Hands'))
				{
					cp.bOffhandWeapon = true;
					p.PendingWeapon = cp;
					dualBy[n] = 0;
					if (Logs(mo))
						Console.Printf("RSQWS start t%d: Start With Both Guns: %s in the main hand, %s into the off hand", level.maptime, startMain[n], offName);
				}
			}
			// a second copy of the main gun is stowed when the main hand switches away from that gun (a different gun in the off
			// hand stays); the Dual key (RSQ_Dual.Toggle) is the same move, done once the switch has finished
			let rw = p.ReadyWeapon;
			let ow = p.OffhandWeapon;
			if (rw != mainPrev[n] && mainPrev[n] && rw && ow && ow.GetClassName() == Name("RSQ_Off_" .. mainPrev[n].GetClassName())
				&& rw.GetClass() != mainPrev[n].GetClass())
			{
				stowWant[n] = true;
				stowOf[n] = ow;
			}
			mainPrev[n] = rw;
			if (stowWant[n])
			{
				if (p.OffhandWeapon != stowOf[n] || (rw && Name("RSQ_Off_" .. rw.GetClassName()) == stowOf[n].GetClassName()))
					stowWant[n] = false;
				else if (p.PendingWeapon == WP_NOCHANGE && mo.health > 0)
				{
					RSQ_Dual.Toggle(mo);
					stowWant[n] = false;
					if (Logs(mo))
						Console.Printf("RSQWS stow t%d: the main hand took %s: its old gun's second copy put away", level.maptime, rw ? rw.GetClassName() : 'none');
				}
			}
		}
	}
}
