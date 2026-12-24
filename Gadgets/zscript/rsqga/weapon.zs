// RSQ Gadgets -- THE TOOLS IN THE HAND (owner 2026-12-23 00:11: "forge the mods you like"; 00:50: "go on the sentry expansion, swarmers is good").
// Each is a WEAPON, so RSQ Wheel, the holsters and either hand hold it as they hold a gun, and each class is its own pickup: spawn RSQGA_SentryGun and it
// lies there to be taken. Slot 0, which nothing else of ours uses, is theirs.
// 2026-12-24, THE REBUILD (owner: "i authorize a total rebuild of all of these ... lean into one-use items (they are doom pickups, after all. infiniote
// use of these will break the game badly)"): EVERY ONE OF THEM IS COUNTED AND USED UP. Nothing recharges, nothing comes back by itself. One rule for all:
//   TRIGGER        puts one out (point and let go, or swing and let go)
//   ALT FIRE       sets off what is out: the mines, the decoy, the jump to the pad, a sentry's last burst. With none left, the trigger does it too
//   A GRIP ON IT   takes it back into that hand with what is left in it (hand.zs); at the ammo pouch it goes back on the wheel
// Nothing fires from the states: the handler (hand.zs) reads the triggers and the hands, as RSQ Grenade does.
//   QGAH, in the hand: A case, B disc, C emitter, D mine, E remote, F remote with its blip, G the red remote, H-K the four heads, L the ball, N nothing
//   (the last ball is out), O the pad        QGAI, on the floor: A-D the same, E the pad, F the red remote, G-J the heads, K the ball
class RSQGA_SentryCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICSEN"; +INVENTORY.IGNORESKILL; Tag "Sentry Guns"; } States { Spawn: QGAI A -1; Stop; } }
class RSQGA_ShieldCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICSHI"; +INVENTORY.IGNORESKILL; Tag "Shields"; } States { Spawn: QGAI C -1; Stop; } }
class RSQGA_MineCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 8; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 8; Inventory.Icon "QGAICMIN"; +INVENTORY.IGNORESKILL; Tag "Spring Mines"; } States { Spawn: QGAI D -1; Stop; } }
class RSQGA_HeadGunCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHGU"; +INVENTORY.IGNORESKILL; Tag "Gun Heads"; } States { Spawn: QGAI G -1; Stop; } }
class RSQGA_HeadMissileCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHMI"; +INVENTORY.IGNORESKILL; Tag "Missile Heads"; } States { Spawn: QGAI H -1; Stop; } }
class RSQGA_HeadFlameCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHFL"; +INVENTORY.IGNORESKILL; Tag "Flame Heads"; } States { Spawn: QGAI I -1; Stop; } }
class RSQGA_HeadShockCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHSH"; +INVENTORY.IGNORESKILL; Tag "Shock Heads"; } States { Spawn: QGAI J -1; Stop; } }

class RSQGA_Tool : Weapon
{
	Actor outThing;			// the newest of it that stands in the world and still answers to it
	bool isOut;
	Array<int> kept;		// what is left in those taken back (RSQGA_Out.Kept), the last one first out again; none: a whole one
	int stock;				// how many, for a tool with no ammo type
	int most;				// ... and the most of them
	property Most: most;

	Default
	{
		Weapon.SlotNumber 0;
		Weapon.SelectionOrder 3100;
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 1;
		Weapon.Kickback 0;
		Inventory.PickupSound "rsqga/get";
		RSQGA_Tool.Most 1;
		+WEAPON.NOALERT;
		+WEAPON.NOAUTOFIRE;
		+WEAPON.NOAUTOAIM;
		+WEAPON.NO_AUTO_SWITCH;		// taken without being put in your hand
		+WEAPON.NOAUTOSWITCHTO;		// never chosen for you when a gun runs dry
		+WEAPON.AMMO_OPTIONAL;
		+WEAPON.CHEATNOTWEAPON;		// (this class is only what they share)
		+INVENTORY.IGNORESKILL;
	}

	override void BeginPlay() { Super.BeginPlay(); stock = 1; }

	// ---- how many
	virtual int Count() { return AmmoType1 ? (Ammo1 ? Ammo1.Amount : 0) : stock; }
	void Spend() { if (Ammo1) Ammo1.Amount = max(Ammo1.Amount - 1, 0); else stock = max(stock - 1, 0); }
	virtual bool Gain()
	{
		if (AmmoType1) { if (!Ammo1 || Ammo1.Amount >= Ammo1.MaxAmount) return false; Ammo1.Amount++; return true; }
		if (stock >= most) return false;
		stock++;
		return true;
	}
	int Pull() { int n = kept.Size(); if (n == 0) return 0; int had = kept[n - 1]; kept.Pop(); return had; }
	// a second one picked up, for a tool with no ammo type
	override bool HandlePickup(Inventory item)
	{
		if (AmmoType1 || item.GetClass() != GetClass()) return Super.HandlePickup(item);
		if (stock < most) { stock++; item.bPickupGood = true; }
		return true;
	}
	static bool Gone(Actor a) { if (!a || a.bDestroyed) return true; let o = RSQGA_Out(a); return o && o.spent; }
	virtual bool Stays() { return false; }			// with none left, it stays in the hand while one of it is out: it is what sets that one off
	virtual bool StillOut() { if (isOut && Gone(outThing)) { isOut = false; outThing = null; } return isOut; }

	// ---- what each is
	virtual class<RSQGA_Out> OutClass() { return null; }
	virtual int GhostNo() { return 0; }				// QGAJ's letter: A sentry, B disc, C emitter, D mine, E pad; -1 none
	virtual double, double Room() { return 16, 16; }	// the space it needs: radius, height
	virtual bool Throws() { return false; }			// swung and let go, it leaves the hand
	virtual bool Sticks() { return false; }			// a wall or a ceiling will do as well as a floor
	virtual bool Acts() { return Count() <= 0 && Stays() && StillOut(); }		// the trigger sets off what is out, it does not put one down
	virtual int HoldTics() { return 0; }				// ... and must be held this long first
	virtual void Act(PlayerPawn pmo) {}
	virtual int HeldFrame() { return 0; }
	virtual int HeadKind() { return -1; }				// a sentry's head: which
	virtual bool MayPut() { return Count() > 0; }		// the trigger may put one down now
	virtual bool TapActs() { return false; }			// a short pull sets off, a long one or a swing puts another out (the pads)
	virtual void PutOut(Actor a) { outThing = a; isOut = true; }		// one of it stands in the world now and answers to this
	virtual void Back(Actor from) { if (from && outThing == from) { isOut = false; outThing = null; } }		// ... and that one is back

	// a new map: what stood in the old one is behind you, and lost
	override void Travelled() { isOut = false; outThing = null; }

	action void A_RSQGAReady() { A_WeaponReady(WRF_NOFIRE); A_RSQGALook(); }
	action void A_RSQGALook()
	{
		if (!player || !player.mo) return;
		let psp = player.FindPSprite(player.OffhandWeapon == invoker ? PSP_OFFHANDWEAPON : PSP_WEAPON);
		if (psp) psp.Frame = invoker.HeldFrame();
	}

	States
	{
	Ready:
		QGAH A 1 A_RSQGAReady;
		Loop;
	Select:
		QGAH A 1 { A_RSQGALook(); A_Raise(18); }
		Loop;
	Deselect:
		QGAH A 1 { A_RSQGALook(); A_Lower(18); }
		Loop;
	Fire:		// asked for by the engine, never entered (WRF_NOFIRE)
		QGAH A 1;
		Goto Ready;
	Spawn:
		QGAI A -1;
		Stop;
	Frames:		// never entered: names the hand's frames for MODELDEF
		QGAH ABCDEFGHIJKLMNO 0;
		Stop;
	}
}

// alt fire, with it or a head in the hand: every sentry of yours that stands empties itself at twice the rate (sentry.zs Overdrive)
class RSQGA_SentryGun : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_SentryCount"; Inventory.Icon "QGAICSEN"; Inventory.PickupMessage "SENTRY GUN"; Tag "Sentry Gun - One magazine. Smack it and it empties twice as fast"; }
	override class<RSQGA_Out> OutClass() { return "RSQGA_SentryOut"; }
	override double, double Room() { return 18, 46; }
	override bool Throws() { return true; }		// the case, thrown, opens where it comes to rest (sentry.zs Flung, Landed)
	override bool Acts() { return false; }
	override void Act(PlayerPawn pmo) { RSQGA_SentryOut.DriveAll(pmo); }
	States { Spawn: QGAI A -1; Stop; }
}

// one stands at a time: while it does, the trigger or alt fire blows it up in their faces
class RSQGA_Decoy : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; RSQGA_Tool.Most 3; Inventory.Icon "QGAICDEC"; Inventory.PickupMessage "HOLO DECOY"; Tag "Holo Decoy - They go for it. Then blow it up"; }
	override class<RSQGA_Out> OutClass() { return "RSQGA_DecoyOut"; }
	override int GhostNo() { return 1; }
	override double, double Room() { return 14, 8; }
	override bool Throws() { return true; }
	override bool Stays() { return true; }
	override bool Acts() { return StillOut(); }
	override void Act(PlayerPawn pmo) { let d = RSQGA_DecoyOut(outThing); if (d && StillOut()) d.Blow(); }
	override int HeldFrame() { let d = RSQGA_DecoyOut(outThing); if (!StillOut()) return 1; return (d && d.lit) ? 5 : 4; }
	States { Spawn: QGAI B -1; Stop; }
}

class RSQGA_Shield : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_ShieldCount"; Inventory.Icon "QGAICSHI"; Inventory.PickupMessage "SHIELD"; Tag "Shield - Stops their shots. Punch it and it flies at them"; }
	override class<RSQGA_Out> OutClass() { return "RSQGA_ShieldOut"; }
	override int GhostNo() { return 2; }
	override double, double Room() { return 8, 24; }
	override bool Throws() { return true; }
	override int HeldFrame() { return 2; }
	override void Act(PlayerPawn pmo) { let d = RSQGA_ShieldOut(outThing); if (d && StillOut()) d.Shove(pmo); }
	override bool Acts() { return false; }
	States { Spawn: QGAI C -1; Stop; }
}

// as many out as you like; alt fire sets them all off. The last one out of the hand leaves its remote there, and then the trigger does it
class RSQGA_Mine : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_MineCount"; Inventory.Icon "QGAICMIN"; Inventory.PickupMessage "SPRING MINE"; Tag "Spring Mine - Sticks to anything. Alt fire sets them off"; }
	Array<Actor> laid;
	override class<RSQGA_Out> OutClass() { return "RSQGA_MineOut"; }
	override int GhostNo() { return 3; }
	override double, double Room() { return 8, 8; }
	override bool Throws() { return true; }
	override bool Sticks() { return true; }
	override bool Stays() { return true; }
	override void PutOut(Actor a) { laid.Push(a); outThing = a; isOut = true; }
	override void Back(Actor from) { int i = laid.Find(from); if (i < laid.Size()) laid.Delete(i); StillOut(); }
	override bool StillOut()
	{
		for (int i = laid.Size() - 1; i >= 0; i--) if (Gone(laid[i])) laid.Delete(i);
		isOut = laid.Size() > 0;
		outThing = isOut ? laid[laid.Size() - 1] : null;
		return isOut;
	}
	override void Act(PlayerPawn pmo)
	{
		StillOut();
		// one after the other, the nearest to you last to be asked: a string of them, not one bang
		for (int i = 0; i < laid.Size(); i++) { let m = RSQGA_MineOut(laid[i]); if (m && !m.flying) m.SetOff(1 + i * 4); }
	}
	override void Travelled() { laid.Clear(); Super.Travelled(); }
	override int HeldFrame() { return Count() > 0 ? 3 : 5; }
	States { Spawn: QGAI D -1; Stop; }
}

// THE TELEPORTER (owner 2026-12-23: "Throw and jump, and two pads"; 2026-12-24: "one-use item", and it is gone "After one jump"). You carry PADS, and it is
// a pad you hold. While one is out:
//   a short pull, or alt fire      you are at the newest pad, on the floor or still in the air, and that pad is used up
//   a long pull, or a swing        another pad goes out (the long pull shows where, as for any tool)
// Two pads out are a DOOR (pad.zs). A third puts the oldest out. outThing is the newest pad out, `older` the one before it.
class RSQGA_Teleporter : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; RSQGA_Tool.Most 3; Inventory.Icon "QGAICTEL"; Inventory.PickupMessage "TELEPORTER PAD"; Tag "Teleporter - Throw it and jump. One jump a pad"; }
	Actor older;
	override class<RSQGA_Out> OutClass() { return "RSQGA_PadOut"; }
	override int GhostNo() { return 4; }
	override double, double Room() { return 20, 16; }
	override bool Throws() { return true; }
	// the newest pad gone (jumped to, crushed, taken): the one before it is the newest now
	override bool StillOut()
	{
		if (Gone(older)) older = null;
		if (!Super.StillOut() && older) { outThing = older; isOut = true; older = null; }
		Pair();
		return isOut;
	}
	override bool Stays() { return true; }
	override bool TapActs() { return StillOut() && Count() > 0; }
	override void PutOut(Actor a)
	{
		if (StillOut()) { let old = RSQGA_Out(older); if (old) old.BurnAway(); older = outThing; }
		outThing = a; isOut = true;
		Pair();
	}
	override void Back(Actor from)
	{
		if (!from) return;
		if (older == from) older = null;
		else if (outThing == from) { outThing = older; isOut = older != null; older = null; }
		Pair();
	}
	// each pad knows the other
	void Pair()
	{
		let a = RSQGA_PadOut(outThing), b = RSQGA_PadOut(older);
		if (a) a.twin = b;
		if (b) b.twin = a;
	}
	override void Travelled() { older = null; Super.Travelled(); }
	override void Act(PlayerPawn pmo) { let d = RSQGA_PadOut(outThing); if (d && StillOut()) d.Bring(pmo); }
	override int HeldFrame() { if (Count() > 0) return 14; let d = RSQGA_PadOut(outThing); return (d && !d.shut) ? 5 : 4; }
	States { Spawn: QGAI E -1; Stop; }
}

// THE RED REMOTE: it watches your health. The hit that would kill you leaves you at 1 (the engine's own BUDDHA flag, as the original did it), and the
// handler takes you out that tic: to your pad if one stands, else to where you came into the map. Where you stood blows up. One use. Hold its trigger to
// go by hand.
class RSQGA_Emergency : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; Inventory.Icon "QGAICEME"; Inventory.PickupMessage "EMERGENCY TELEPORTER"; Tag "Emergency Teleporter - Saves you once"; }
	bool guards;		// the flag is ours: only then is it ours to take away (RSQ SlowMo's DOWN sets the same one)
	override bool Acts() { return true; }
	override int HoldTics() { return 18; }
	override void Act(PlayerPawn pmo) { let h = RSQGA_Handler.Get(); if (h && stock > 0) h.rescue[pmo.PlayerNumber()] = true; }
	override int HeldFrame() { return 6; }
	override void DoEffect()
	{
		Super.DoEffect();
		if (!owner || !owner.player) return;
		bool want = stock > 0 && owner.health > 0;
		if (want && !guards && !owner.bBUDDHA) { owner.bBUDDHA = true; guards = true; }
		else if (!want) LetGo();
		if (guards && owner.health == 1) { let h = RSQGA_Handler.Get(); if (h) h.rescue[owner.PlayerNumber()] = true; }
	}
	void LetGo() { if (guards && owner) owner.bBUDDHA = false; guards = false; }
	override void DetachFromOwner() { LetGo(); Super.DetachFromOwner(); }
	States { Spawn: QGAI F -1; Stop; }
}

// THE SENTRY'S HEADS (owner 2026-12-23 00:50). Touch one to a standing sentry, or pull the trigger near one, and it goes onto the tripod; the head that was
// there comes back to you with what is left in it, or falls off when it is empty. Put on a bare floor it takes the tripod of a sentry you carry, or, carrying none, brings its own.
class RSQGA_Head : RSQGA_Tool
{
	override class<RSQGA_Out> OutClass() { return "RSQGA_SentryOut"; }
	override double, double Room() { return 18, 46; }
	override bool Throws() { return true; }
	override int HeldFrame() { return 7 + HeadKind(); }
	override bool Acts() { return false; }
	override void Act(PlayerPawn pmo) { RSQGA_SentryOut.DriveAll(pmo); }
	static class<RSQGA_Tool> Of(int k)
	{
		if (k == 1) return "RSQGA_HeadMissile";
		if (k == 2) return "RSQGA_HeadFlame";
		if (k == 3) return "RSQGA_HeadShock";
		return "RSQGA_HeadGun";
	}
}

class RSQGA_HeadGun : RSQGA_Head
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_HeadGunCount"; Inventory.Icon "QGAICHGU"; Inventory.PickupMessage "GUN HEAD"; Tag "Gun Head - For a sentry"; }
	override int HeadKind() { return 0; }
	States { Spawn: QGAI G -1; Stop; }
}

class RSQGA_HeadMissile : RSQGA_Head
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_HeadMissileCount"; Inventory.Icon "QGAICHMI"; Inventory.PickupMessage "MISSILE HEAD"; Tag "Missile Head - For a sentry"; }
	override int HeadKind() { return 1; }
	States { Spawn: QGAI H -1; Stop; }
}

class RSQGA_HeadFlame : RSQGA_Head
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_HeadFlameCount"; Inventory.Icon "QGAICHFL"; Inventory.PickupMessage "FLAME HEAD"; Tag "Flame Head - For a sentry"; }
	override int HeadKind() { return 2; }
	States { Spawn: QGAI I -1; Stop; }
}

class RSQGA_HeadShock : RSQGA_Head
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_HeadShockCount"; Inventory.Icon "QGAICHSH"; Inventory.PickupMessage "SHOCK HEAD"; Tag "Shock Head - For a sentry"; }
	override int HeadKind() { return 3; }
	States { Spawn: QGAI J -1; Stop; }
}

// THE BALL (swarm.zs; owner 2026-12-24: "Every throw uses one"): thrown, it bursts and eight mites go for the monsters you point that hand at. The last one
// thrown leaves the hand empty until they are done.
class RSQGA_Swarmers : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; RSQGA_Tool.Most 3; Inventory.Icon "QGAICSWA"; Inventory.PickupMessage "SWARMERS"; Tag "Swarmers - Throw it, then point"; }
	override class<RSQGA_Out> OutClass() { return "RSQGA_SwarmOut"; }
	override int GhostNo() { return -1; }
	override double, double Room() { return 8, 16; }
	override bool Throws() { return true; }
	override bool Acts() { return false; }
	override bool Stays() { return true; }
	override int HeldFrame() { return Count() > 0 ? 11 : 13; }
	States { Spawn: QGAI K -1; Stop; }
}
