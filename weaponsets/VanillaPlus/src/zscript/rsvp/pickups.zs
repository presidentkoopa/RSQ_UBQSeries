// HOW DOOM'S GUNS ON A MAP BECOME OURS: ported from RS_VR_Weapons (weaponset.zs, WM_PairPickup), its catch-to-equip
// left out (that needs RS WorldHands, REMA only; on QZD a pulled pickup is RSQ Distance Grab's business).
//
// Every Doom weapon a map places or a monster drops is swapped (RSVP_Handler.CheckReplacement) for a pickup that
// keeps Doom's floor sprite and gives the gun of the set its toucher plays:
//   Vanilla      Doom's gun (zscript/rsvp/vanilla.zs). One gun per pickup, exactly as Doom.
//   Vanilla+     the next gun on the pickup's Vanilla+ list it does not carry yet (PlusGuns), one per pickup.
// Each pickup decides from its toucher's class, which every machine agrees on, so a netgame can mix both sets.
//
// The ammo is Doom's, counted as Weapon.AddAmmo / AddExistingAmmo count it: half from a dropped one, the skill's
// ammo factor, 5/2 in deathmatch with a gun. Weapons stay (co-op, sv_weaponstay) as Weapon.ShouldStay.

class RSVP_PairPickup : Inventory abstract
{
	Class<Weapon> mainGun;
	Class<Ammo>   ammoType;
	int           ammoGive;
	String        plusGuns;		// Vanilla+'s guns on this pickup, in the order they are handed out (class names, commas)
	String        gotMessage;	// what this pickup just gave, for PickupMessage
	String        swapGun;		// Vanilla+: the gun this one rolled to hand out first (the Gun Swaps menu; RSVP_Swaps)
	RSVP_FloorGun floorGun;		// its 3D look (below)
	int           age;			// tics on the floor (Clear Dropped Guns)

	property Gun: mainGun;
	property AmmoType: ammoType;
	property AmmoGive: ammoGive;
	property PlusGuns: plusGuns;

	Default
	{
		Inventory.PickupSound "misc/w_pkup";
		+WEAPONSPAWN
	}

	// THE SWAP ROLL, once, when it appears: each of its kind's swaps in turn (menu %, server cvars: every machine agrees)
	bool rolled;
	void RollSwap()
	{
		if (rolled)
			return;
		rolled = true;
		Array<String> cvars, guns;
		RSVP_Swaps.Of(GetClassName(), cvars, guns);
		for (int i = 0; i < cvars.Size() && swapGun == ""; i++)
		{
			let cv = CVar.FindCVar(cvars[i]);
			int pc = cv ? cv.GetInt() : 0;
			if (pc > 0 && random[RSVPSwap](1, 100) <= pc && Object.FindClass(guns[i], 'Weapon'))
				swapGun = guns[i];
		}
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		RollSwap();
		// its 3D look: one per pickup on every machine (only how it looks differs per viewer)
		floorGun = RSVP_FloorGun(Spawn('RSVP_FloorGun', Pos, NO_REPLACE));
		if (floorGun)
			floorGun.bInvisible = true;
	}

	override void OnDestroy()
	{
		if (floorGun)
			floorGun.Destroy();
		Super.OnDestroy();
	}

	// Weapon.ShouldStay, word for word
	override bool ShouldStay()
	{
		return ((multiplayer && (!deathmatch && !alwaysapplydmflags)) || sv_weaponstay) && !bDropped;
	}

	// a dropped one carries the skill's drop share of Doom's ammo, as Weapon.ModifyDropAmount
	override void ModifyDropAmount(int dropamount)
	{
		Super.ModifyDropAmount(dropamount);
		bool ignoreskill = true;
		double dropammofactor = G_SkillPropertyFloat(SKILLP_DropAmmoFactor);
		if (dropammofactor == -1)
		{
			dropammofactor = 0.5;
			ignoreskill = false;
		}
		ammoGive = int(ammoGive * dropammofactor);
		bIgnoreSkill = ignoreskill;
	}

	// a local copy (sv_localitems) keeps what the original gives, and whether it was dropped
	override Inventory CreateCopy(Actor other)
	{
		let copy = RSVP_PairPickup(Super.CreateCopy(other));
		if (copy && copy != self)
		{
			copy.ammoGive     = ammoGive;
			copy.bIgnoreSkill = bIgnoreSkill;
			copy.bDropped     = bDropped;
		}
		return copy;
	}

	override bool TryPickup(in out Actor toucher)
	{
		if (!toucher || !toucher.player)
			return false;
		bool stay = ShouldStay();

		// the next gun this player does not carry
		bool plus = (SetOf(toucher) == 1 && plusGuns != "");
		Class<Weapon> next = null;
		if (plus)
		{
			Array<Class<Weapon> > guns;
			PlusList(guns);
			for (int i = 0; i < guns.Size() && !next; i++)
				if (!toucher.FindInventory(guns[i]))
					next = guns[i];
		}
		else if (mainGun && !toucher.FindInventory(mainGun))
			next = mainGun;

		if (!next && stay)		// weapons stay: a gun each, never ammo alone
			return false;
		bool gotAmmo = plus ? GiveAmmoFor(toucher, next, next != null) : GiveAmmoTo(toucher, next != null);
		if (!next && !gotAmmo)	// carried and the reserve full: it stays on the floor, as Doom's does
			return false;

		gotMessage = "";
		if (next)
		{
			let gun = Weapon(Spawn(next, toucher.Pos, NO_REPLACE));
			if (gun)
			{
				gun.ClearCounters();
				gun.AmmoGive1 = 0;		// the ammo came with this pickup (above), counted Doom's way
				gun.AmmoGive2 = 0;
				String msg = gun.PickupMessage();
				if (gun.CallTryPickup(toucher))
					gotMessage = msg;
				else
					gun.Destroy();
			}
		}
		if (!stay)
		{
			if (floorGun)
				floorGun.bInvisible = true;
			GoAwayAndDie();
		}
		return true;
	}

	override String PickupMessage()
	{
		return (gotMessage.Length() > 0) ? gotMessage : PickupMsg;
	}

	// VANILLA+ ON THE FLOOR (RS_VR_Weapons, the owner 09-15: Doom's pickups show "the sprite of the Vanilla+ gun they'll
	// hand you next"). For the player this machine views only: a Vanilla+ player sees the next gun on this pickup's
	// list, anyone else Doom's gun. Only the look: what a touch gives is still TryPickup's, from the toucher.
	// 3D PICKUPS (owner 2026-12-08: "we need 3d in world pickups, smaller models scaled down, fade them in a radius around
	// the player"): within rsvp_pickup3d_range of your eyes the gun is its own mesh, turning (RSVP_FloorGun, one frame a
	// gun: RSVP_FloorLook), at rsvp_pickup3d_size % of its in-hand size; over the range's last quarter it fades into the
	// flat sprite, and past it only the sprite is drawn (no model cost far away).
	transient int lookTics;
	transient Class<Weapon> lookGun;
	transient TextureID flatLook;
	transient bool on3d;
	transient int range3d, size3d;
	// 2026-12-12 code read: every Doom pickup (hundreds of dropped shotguns and chainguns on a slaughter map) did
	// PlusList's string split and class lookups every 8 tics and a sprite-name and texture lookup and a render-style
	// set every tic, near the player or not. The list is now built once (it cannot change once the swap has rolled),
	// the look's model frame is found when the look is chosen, the sprite and texture ids once, and the render style is
	// only set when it changes. The floor gun is still spawned on every machine at once (a spawn that depended on this
	// machine's view would differ between machines in a netgame); the user cvars are still read every 8 tics.
	transient bool plusBuilt;
	Array<Class<Weapon> > plusCache;	// (rebuilt after a load: plusBuilt is transient)
	transient int lookSpr, lookFr;
	transient bool idsReady;
	transient SpriteID sprFG, sprFH;
	transient TextureID clearLook;
	override void Tick()
	{
		Super.Tick();
		age++;
		// CLEAR DROPPED GUNS (server cvar, so every machine agrees): a gun a monster dropped fades and goes, its ammo left behind
		int clr = rsvp_dropped_clear;
		if (bDropped && clr > 0 && bSpecial && !bInvisible)
		{
			int left = clr * TICRATE - age;
			if (left <= 0)
			{
				// its ammo stays: Doom's own ammo pickup of that kind, as much as the gun would have given
				if (ammoType && ammoGive > 0)
				{
					let am = Inventory(Spawn(ammoType, Pos, ALLOW_REPLACE));
					if (am)
					{
						am.Amount = ammoGive;
						am.bDropped = true;
					}
				}
				Destroy();
				return;
			}
			if (left < 70)
			{
				A_SetRenderStyle(left / 70.0, STYLE_Translucent);
				if (floorGun) floorGun.Alpha = min(floorGun.Alpha, left / 70.0);
			}
		}
		if (--lookTics <= 0)
		{
			lookTics = 8;
			ChooseLook();
		}
		DrawLook();
	}

	// which gun this machine's player is shown (every 8 tics)
	void ChooseLook()
	{
		// this machine's player's own settings (user cvars)
		let pl = players[consoleplayer];
		let c1 = CVar.GetCVar('rsvp_pickup3d', pl), c2 = CVar.GetCVar('rsvp_pickup3d_range', pl), c3 = CVar.GetCVar('rsvp_pickup3d_size', pl);
		on3d = c1 ? c1.GetBool() : true;
		range3d = c2 ? c2.GetInt() : 512;
		size3d = c3 ? c3.GetInt() : 75;
		lookGun = null;
		lookSpr = -1;
		lookFr = 0;
		flatLook.SetInvalid();
		let viewer = players[consoleplayer].mo;
		if (viewer && plusGuns != "" && SetOf(viewer) == 1)
		{
			Array<Class<Weapon> > guns;
			PlusList(guns);
			for (int i = 0; i < guns.Size() && !lookGun; i++)
				if (!viewer.FindInventory(guns[i]))
					lookGun = guns[i];
			if (!lookGun && guns.Size() > 0)
				lookGun = guns[0];
			if (lookGun)
				flatLook = TexMan.CheckForTexture(RSVP_PlusLook.Sprite(lookGun.GetClassName()), TexMan.Type_Sprite);
		}
		else
			lookGun = mainGun;
		if (lookGun)
		{
			int ls, lf;
			[ls, lf] = RSVP_FloorLook.Of(lookGun.GetClassName());
			lookSpr = ls;
			lookFr = lf;
		}
	}

	void DrawLook()
	{
		double near = 0;	// 1 all 3D, 0 all sprite
		int spr = lookSpr, fr = lookFr;
		if (!idsReady)
		{
			idsReady = true;
			sprFG = GetSpriteIndex('RVFG');
			sprFH = GetSpriteIndex('RVFH');
			clearLook = TexMan.CheckForTexture("RVCLA0", TexMan.Type_Sprite);
		}
		let cam = players[consoleplayer].camera;
		if (on3d && lookGun && cam && bSpecial && !bInvisible && floorGun)
		{
			if (spr >= 0)
			{
				double r = max(64, range3d);
				double d = Distance3D(cam);
				near = clamp((r - d) / (r * 0.25), 0.0, 1.0);
			}
		}
		if (floorGun)
		{
			if (near > 0)
			{
				if (floorGun.Pos != Pos) floorGun.SetOrigin(Pos, true);
				floorGun.sprite = spr == 0 ? sprFG : sprFH;
				floorGun.frame = fr;
				double sz = clamp(size3d, 30, 100) / 100.0;
				floorGun.Scale = (sz, sz);
				floorGun.bInvisible = false;
				double a = near * (Alpha < 1 && GetRenderStyle() == STYLE_Translucent ? Alpha : 1.0);
				int fst = a >= 1 ? STYLE_Normal : STYLE_Translucent;
				if (floorGun.Alpha != a || floorGun.GetRenderStyle() != fst)
					floorGun.A_SetRenderStyle(a, fst);
			}
			else
				floorGun.bInvisible = true;
		}
		// the flat sprite: all of it far, none of it near, crossfaded between
		if (near >= 1)
			picnum = clearLook;
		else
		{
			picnum = flatLook;
			int st = near > 0 ? STYLE_Translucent : STYLE_Normal;
			if (!(bDropped && rsvp_dropped_clear > 0 && rsvp_dropped_clear * TICRATE - age < 70) && (Alpha != 1 - near || GetRenderStyle() != st))
				A_SetRenderStyle(1 - near, st);
		}
	}

	// which set a player plays: its class says (players.zs); any other player (another mod's class) is Vanilla
	static int SetOf(Actor who)
	{
		let p = RSVP_PlayerVanilla(who);
		return p ? p.weaponSet : 0;
	}

	// this pickup's Vanilla+ guns, in order; a name that is not a loaded weapon is skipped
	void PlusList(out Array<Class<Weapon> > guns)
	{
		guns.Clear();
		RollSwap();		// a pickup touched the tic it appears has not had its first think yet
		if (plusBuilt)	// built once (2026-12-12 code read, above DrawLook)
		{
			guns.Copy(plusCache);
			return;
		}
		String list = plusGuns;
		if (swapGun != "")
			list = swapGun .. "," .. list;	// the rolled swap first (a gun named twice is simply skipped the second time)
		list.Replace(" ", "");
		Array<String> names;
		list.Split(names, ",");
		for (int i = 0; i < names.Size(); i++)
		{
			let c = (Class<Weapon>)(Object.FindClass(names[i], "Weapon"));
			if (c)
				guns.Push(c);
		}
		plusCache.Copy(guns);
		plusBuilt = true;
	}

	// Doom's ammo, the way Weapon.AddAmmo (with a gun) and AddExistingAmmo (alone) count it; false when none went in
	private bool GiveAmmoTo(Actor toucher, bool withGun, Class<Ammo> otherAmmo = null, int otherGive = -1)
	{
		Class<Ammo> kind = otherAmmo ? otherAmmo : ammoType;
		int amount = (otherGive >= 0) ? otherGive : ammoGive;
		if (!kind || amount <= 0)
			return false;
		if (withGun && deathmatch && !sv_noextraammo && (gameinfo.gametype & GAME_DoomChex))
			amount = amount * 5 / 2;
		if (!bIgnoreSkill)
			amount = int(amount * (G_SkillPropertyFloat(SKILLP_AmmoFactor) * sv_ammofactor));
		if (amount <= 0)
			return false;
		let have = Ammo(toucher.FindInventory(kind));
		if (!have)
		{
			let fresh = Ammo(Spawn(kind));
			if (!fresh)
				return false;
			fresh.Amount = min(amount, fresh.MaxAmount);
			fresh.AttachToOwner(toucher);
			return true;
		}
		if (have.Amount >= have.MaxAmount && !sv_unlimited_pickup)
			return false;
		have.Amount += amount;
		if (have.Amount > have.MaxAmount && !sv_unlimited_pickup)
			have.Amount = have.MaxAmount;
		return true;
	}

	// a Vanilla+ gun on another ammo than its pickup's (a revolver off the Shotgun): that ammo, as much as a Doom
	// weapon on it gives (twice its small pickup), with this pickup's drop share carried over
	private bool GiveAmmoFor(Actor toucher, Class<Weapon> gun, bool withGun)
	{
		Class<Ammo> gunAmmo = null;
		if (gun)
			gunAmmo = GetDefaultByType(gun).AmmoType1;
		if (!gunAmmo || !ammoType || gunAmmo == ammoType)
			return GiveAmmoTo(toucher, withGun);
		int give = GetDefaultByType(gunAmmo).Amount * 2;
		let mine = GetDefaultByType((Class<RSVP_PairPickup>)(GetClass()));
		if (mine && mine.ammoGive > 0)
			give = give * ammoGive / mine.ammoGive;
		return GiveAmmoTo(toucher, withGun, gunAmmo, give);
	}
}

// Doom's eight weapon pickups. Their numbers are Doom's (Weapon.AmmoGive of each), their sprites Doom's.
class RSVP_PickupChainsaw : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_Chainsaw";
		Inventory.PickupMessage "$GOTCHAINSAW";
	}
	States { Spawn: CSAW A -1; Stop; }
}

class RSVP_PickupPistol : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_Pistol";
		RSVP_PairPickup.AmmoType "Clip";
		RSVP_PairPickup.AmmoGive 20;
		Inventory.PickupMessage "$PICKUP_PISTOL_DROPPED";
	}
	States { Spawn: PIST A -1; Stop; }
}

class RSVP_PickupShotgun : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_Shotgun";
		RSVP_PairPickup.AmmoType "Shell";
		RSVP_PairPickup.AmmoGive 8;
		Inventory.PickupMessage "$GOTSHOTGUN";
	}
	States { Spawn: SHOT A -1; Stop; }
}

class RSVP_PickupSuperShotgun : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_SuperShotgun";
		RSVP_PairPickup.AmmoType "Shell";
		RSVP_PairPickup.AmmoGive 8;
		Inventory.PickupMessage "$GOTSHOTGUN2";
	}
	States { Spawn: SGN2 A -1; Stop; }
}

class RSVP_PickupChaingun : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_Chaingun";
		RSVP_PairPickup.AmmoType "Clip";
		RSVP_PairPickup.AmmoGive 20;
		Inventory.PickupMessage "$GOTCHAINGUN";
	}
	States { Spawn: MGUN A -1; Stop; }
}

class RSVP_PickupRocketLauncher : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_RocketLauncher";
		RSVP_PairPickup.AmmoType "RocketAmmo";
		RSVP_PairPickup.AmmoGive 2;
		Inventory.PickupMessage "$GOTLAUNCHER";
	}
	States { Spawn: LAUN A -1; Stop; }
}

class RSVP_PickupPlasmaRifle : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_PlasmaRifle";
		RSVP_PairPickup.AmmoType "Cell";
		RSVP_PairPickup.AmmoGive 40;
		Inventory.PickupMessage "$GOTPLASMA";
	}
	States { Spawn: PLAS A -1; Stop; }
}

class RSVP_PickupBFG9000 : RSVP_PairPickup
{
	Default
	{
		RSVP_PairPickup.Gun "RSVP_BFG9000";
		RSVP_PairPickup.AmmoType "Cell";
		RSVP_PairPickup.AmmoGive 40;
		Inventory.PickupMessage "$GOTBFG9000";
	}
	States { Spawn: BFUG A -1; Stop; }
}

// a pickup's 3D look (RSVP_PairPickup.DrawLook): nothing but a model, one frame a gun (MODELDEF RSVP_FloorGun, tools/build.py)
class RSVP_FloorGun : Actor
{
	Default
	{
		+NOINTERACTION; +NOBLOCKMAP; +NOGRAVITY; +DONTSPLASH; +NOTONAUTOMAP;
		Radius 1; Height 1;
	}
	States { Spawn: RVFG A -1; Stop; }
}
