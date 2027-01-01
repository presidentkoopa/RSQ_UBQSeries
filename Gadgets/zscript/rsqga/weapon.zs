// RSQ Gadgets -- THE TOOLS IN THE HAND (owner 2026-12-23 00:11: "forge the mods you like"; 00:50: "go on the sentry expansion, swarmers is good").
// Each is a WEAPON, so RSQ Wheel, the holsters and either hand hold it as they hold a gun, and each class is its own pickup: spawn RSQGA_SentryGun and it
// lies there to be taken. Slot 0, which nothing else of ours uses, is theirs.
// 2026-12-24, THE REBUILD (owner: "i authorize a total rebuild of all of these ... lean into one-use items (they are doom pickups, after all. infiniote
// use of these will break the game badly)"): EVERY ONE OF THEM IS COUNTED AND USED UP. Nothing recharges, nothing comes back by itself. One rule for all:
//   TRIGGER        puts one out (point and let go, or swing and let go)
//   ALT FIRE       sets off what is out: every mine of yours, the decoy, the car, the jump to the pad, a sentry's last burst. With none left, the trigger does
//   A GRIP ON IT   takes it back into that hand with what is left in it (hand.zs); at the ammo pouch it goes back on the wheel
//   THE OTHER HAND works on what this one holds (hand.zs OTHER HAND): it pulls the wall charge's ring, flips the alarm's cage and smacks its button,
//                  pulls a second pad off the pair, takes the other side of the car's remote and drives it
// Nothing fires from the states: the handler (hand.zs) reads the triggers and the hands, as RSQ Grenade does.
// THE PICTURES are written by tools/forge_in.py (MODELDEF.forged): every piece is forged (RS_Forge2 examples/gadgets), with the hand that holds it drawn round
// it: QGHS the Slayer's, QGHD Doomguy's, QGHM the Marine's (no avatar), QGAH none (RS Engine's own body). One letter a thing held:
//   A cannon  P heavy  Q light  H-K the four heads  B decoy  C shield  D wall charge (Z its ring is out)  R arms  S trip  T ball  O pads  U burner
//   E the detonator, F with its lamp lit  G alarm, M its cage open  L stinger  Y the car, V its remote  W scanner  N an empty hand
//   QGAI, on the floor: a letter a class (each class's Spawn)
class RSQGA_SentryCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICSEN"; +INVENTORY.IGNORESKILL; Tag "Sentry Cannons"; } States { Spawn: QGAI A -1; Stop; } }
class RSQGA_SentryHeavyCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICSHV"; +INVENTORY.IGNORESKILL; Tag "Heavy Sentries"; } States { Spawn: QGAI M -1; Stop; } }
class RSQGA_SentryLightCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICSLT"; +INVENTORY.IGNORESKILL; Tag "Light Sentries"; } States { Spawn: QGAI N -1; Stop; } }
class RSQGA_ShieldCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICSHI"; +INVENTORY.IGNORESKILL; Tag "Shields"; } States { Spawn: QGAI C -1; Stop; } }
class RSQGA_MineCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 8; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 8; Inventory.Icon "QGAICMIN"; +INVENTORY.IGNORESKILL; Tag "Wall Charges"; } States { Spawn: QGAI D -1; Stop; } }
class RSQGA_MineArmsCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 8; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 8; Inventory.Icon "QGAICMAR"; +INVENTORY.IGNORESKILL; Tag "Clamp Mines"; } States { Spawn: QGAI O -1; Stop; } }
class RSQGA_MineTripCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 5; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 5; Inventory.Icon "QGAICMTR"; +INVENTORY.IGNORESKILL; Tag "Laser Mines"; } States { Spawn: QGAI P -1; Stop; } }
class RSQGA_MineBallCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 5; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 5; Inventory.Icon "QGAICMBA"; +INVENTORY.IGNORESKILL; Tag "Hazard Balls"; } States { Spawn: QGAI Q -1; Stop; } }
class RSQGA_BurnerCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICBUR"; +INVENTORY.IGNORESKILL; Tag "Burners"; } States { Spawn: QGAI R -1; Stop; } }
class RSQGA_HeadGunCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHGU"; +INVENTORY.IGNORESKILL; Tag "Gun Heads"; } States { Spawn: QGAI G -1; Stop; } }
class RSQGA_HeadMissileCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHMI"; +INVENTORY.IGNORESKILL; Tag "Missile Heads"; } States { Spawn: QGAI H -1; Stop; } }
class RSQGA_HeadFlameCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHFL"; +INVENTORY.IGNORESKILL; Tag "Flame Heads"; } States { Spawn: QGAI I -1; Stop; } }
class RSQGA_HeadShockCount : Ammo { Default { Inventory.Amount 1; Inventory.MaxAmount 3; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; Inventory.Icon "QGAICHSH"; +INVENTORY.IGNORESKILL; Tag "Shock Heads"; } States { Spawn: QGAI J -1; Stop; } }

class RSQGA_Tool : Weapon
{
	mixin RSQGA_CarryArms;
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

	// ---- the other hand on it (hand.zs OTHER HAND)
	virtual bool PullsApart() { return false; }		// closed on it and drawn away, the other hand takes something of it along
	virtual void Pulled(PlayerPawn pmo, int h) {}
	virtual bool Opens() { return false; }			// the other hand, brought to it, opens it ...
	virtual void Opened(PlayerPawn pmo, bool on) {}
	virtual bool Smacked() { return false; }		// ... and brought down on it again, sets it off
	virtual bool BothHands() { return false; }		// it does something for as long as both hands are on it
	virtual void Both(PlayerPawn pmo, bool on) {}
	virtual bool Presses() { return false; }		// ... closed on it and pushed into it, that hand presses a part of it home
	virtual void PressedIn(PlayerPawn pmo, int h) {}
	virtual bool Twists() { return false; }		// ... closed on it and turned at the wrist, it turns a part of it
	virtual void TwistedBy(PlayerPawn pmo, int h) {}
	virtual bool Worked() { return false; }		// that part has been worked: it is held in its other pose (sprites QGJ?, tools/forge_in.py `poses`)
	virtual bool HeldUp() { return false; }			// ... or for as long as it is held up before the eyes
	virtual void Up(PlayerPawn pmo, bool on) {}

	// ---- what is drawn on what is held: figures and dots, a layer each, on the hand that holds it (a layer goes where its Caller is held)
	const LAYER_FIRST = 71310;					// (RSQ Avatar's arms are 71270 to 71274)
	const LAYER_MOST = 12;
	int layUsed;
	// the pictures it was last drawn with, and their numbers: the engine goes through its whole list of names at each ask (sentry.zs Pics), and the scanner asked up to
	// a dozen times a tic
	private transient Name layPic[LAYER_MOST], heldPic;
	private transient SpriteID laySpr[LAYER_MOST], heldSpr;
	bool along;							// held by both, the main hand's: A_RSQGALook
	void Lay(PlayerInfo p, Name pic, int fr)
	{
		if (layUsed >= LAYER_MOST) return;
		int n = layUsed++, id = LAYER_FIRST + (p.OffhandWeapon == self ? 50 : 0) + n;
		let ps = p.FindPSprite(id);
		if (!ps || ps.Caller != self || !ps.CurState)
		{
			ps = p.GetPSprite(id);
			if (!ps) return;
			ps.Caller = self;
			ps.SetState(FindState("Laid"));
			ps = p.FindPSprite(id);
			if (!ps) return;
			ps.bAddWeapon = false; ps.bAddBob = true;
		}
		if (layPic[n] != pic) { layPic[n] = pic; laySpr[n] = GetSpriteIndex(pic); }
		ps.Sprite = laySpr[n]; ps.Frame = fr;
		ps.x = 0; ps.y = WEAPONTOP; ps.oldx = 0; ps.oldy = WEAPONTOP;
	}
	static void Wipe(PlayerInfo p, int off, int from = 0) { for (int i = from; i < LAYER_MOST; i++) if (p.FindPSprite(LAYER_FIRST + off * 50 + i)) p.SetPSprite(LAYER_FIRST + off * 50 + i, null); }
	// two figures, in the colour of the share that is left
	void Lay2(PlayerInfo p, int n, double left)
	{
		static const Name TENS[] = { 'QGG0', 'QGY0', 'QGO0', 'QGR0' };
		static const Name ONES[] = { 'QGG1', 'QGY1', 'QGO1', 'QGR1' };
		static const Name TENS2[] = { 'QGG2', 'QGY2', 'QGO2', 'QGR4' };		// (QGR2 and QGR3 are the sentries' barrels)
		static const Name ONES2[] = { 'QGG3', 'QGY3', 'QGO3', 'QGR5' };
		int c = left > 0.5 ? 0 : left > 0.25 ? 1 : left > 0.1 ? 2 : 3;
		n = clamp(n, 0, 99);
		if (along) { Lay(p, TENS2[c], n / 10); Lay(p, ONES2[c], n % 10); }
		else { Lay(p, TENS[c], n / 10); Lay(p, ONES[c], n % 10); }
	}
	virtual void Draw(PlayerInfo p) {}
	SpriteID HeldSprite(Name pic) { if (heldPic != pic) { heldPic = pic; heldSpr = GetSpriteIndex(pic); } return heldSpr; }

	action void A_RSQGAReady() { A_WeaponReady(WRF_NOFIRE); A_RSQGALook(); }
	action void A_RSQGALook()
	{
		if (!player || !player.mo) return;
		int off = player.OffhandWeapon == invoker;
		let psp = player.FindPSprite(off ? PSP_OFFHANDWEAPON : PSP_WEAPON);
		// THE GRIP OF BOTH HANDS: the engine then aims what the main hand holds from that hand to the other (WF_TWOHANDSTABILIZED). The car's remote lies between
		// the two, so it has a second picture, turned to lie along that line (tools/forge_in.py `twohand`)
		invoker.along = !off && (player.WeaponState & WF_TWOHANDSTABILIZED) && invoker.BothHands();
		if (psp)
		{
			Name pic = RSQGA_Tool.Hands(player);
			if (invoker.along || invoker.Worked()) pic = pic == 'QGHS' ? 'QGJS' : pic == 'QGHD' ? 'QGJD' : pic == 'QGHM' ? 'QGJM' : 'QGJH';
			psp.Sprite = invoker.HeldSprite(pic); psp.Frame = invoker.HeldFrame();
		}
		invoker.layUsed = 0;
		invoker.Draw(player);
		RSQGA_Tool.Wipe(player, off, invoker.layUsed);
	}
	// ON RS ENGINE, ITS OWN BODY WORN (2026-12-29): the engine draws that body's hand and closes its fingers round what is held, so no hand is drawn here at all. The one that
	// answers "worn" then is the engine's own service, and it is known by its name; QuestZDoom 17.3 has nothing of that name, so there the answer is always no.
	static bool EngineBody(PlayerInfo p)
	{
		if (!p || !p.mo) return false;
		let it = RSQGA_Lookup.Find("RSQ_BodyWorn");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSA_RSQ_BodyWorn') return s.GetInt("worn", "", 0, 0, p.mo) == 1;
		return false;
	}
	// whose hand is drawn on it: the body's that is worn (RSQ Avatar, asked by name), or none
	static Name Hands(PlayerInfo p)
	{
		let it = RSQGA_Lookup.Find("RSQ_BodyWorn");
		Service s;
		bool worn = false;
		if (EngineBody(p)) return 'QGAH';
		while (!worn && (s = it.Next())) worn = s.GetInt("worn", "", 0, 0, p.mo) == 1;
		if (!worn) return 'QGHM';      // no avatar: the Marine's hand and forearm (2027-01-01)
		let c = RSQGA_CvKeep.Get('rsqav_body', p);
		return c && c.GetInt() == 1 ? 'QGHD' : 'QGHS';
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
		QGAH A 1 { A_RSQGALook(); RSQGA_Tool.Wipe(player, player.OffhandWeapon == invoker); A_Lower(18); }
		Loop;
	Fire:		// asked for by the engine, never entered (WRF_NOFIRE)
		QGAH A 1;
		Goto Ready;
	Spawn:
		QGAI A -1;
		Stop;
	Frames:		// never entered: names the hand's frames for MODELDEF
		QGAH ABCDEFGHIJKLMNOPQRSTUVWXYZ 0; QGHS ABCDEFGHIJKLMNOPQRSTUVWXYZ 0; QGHD ABCDEFGHIJKLMNOPQRSTUVWXYZ 0; QGHM ABCDEFGHIJKLMNOPQRSTUVWXYZ 0;
		QGG0 ABCDEFGHIJ 0; QGG1 ABCDEFGHIJ 0; QGY0 ABCDEFGHIJ 0; QGY1 ABCDEFGHIJ 0; QGO0 ABCDEFGHIJ 0; QGO1 ABCDEFGHIJ 0; QGR0 ABCDEFGHIJ 0; QGR1 ABCDEFGHIJ 0;
		QGDT ABCDEFGHIJKLMNOPQRST 0;
		QGJH RSUV 0; QGJS RSUV 0; QGJD RSUV 0; QGJM RSUV 0;
		QGG2 ABCDEFGHIJ 0; QGG3 ABCDEFGHIJ 0; QGY2 ABCDEFGHIJ 0; QGY3 ABCDEFGHIJ 0; QGO2 ABCDEFGHIJ 0; QGO3 ABCDEFGHIJ 0; QGR4 ABCDEFGHIJ 0; QGR5 ABCDEFGHIJ 0;
		Stop;
	Laid:		// a layer of what is drawn on it (Lay)
		QGG0 A -1;
		Stop;
	}
}

// alt fire, with it or a head in the hand: every sentry of yours that stands empties itself at twice the rate (sentry.zs Overdrive)
class RSQGA_SentryTool : RSQGA_Tool
{
	virtual int TurretNo() { return 0; }		// turret.zs
	override class<RSQGA_Out> OutClass() { return "RSQGA_SentryOut"; }
	override double, double Room() { return 18, 46; }
	override bool Throws() { return true; }		// thrown, it stands up where it comes to rest (sentry.zs Flung, Landed)
	override bool Acts() { return false; }
	override void Act(PlayerPawn pmo) { RSQGA_SentryOut.DriveAll(pmo); }
}
class RSQGA_SentryGun : RSQGA_SentryTool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_SentryCount"; Inventory.Icon "QGAICSEN"; Inventory.PickupMessage "SENTRY CANNON"; Tag "Sentry Cannon - 30 shells, far and slow. Smack it and it empties twice as fast"; }
	States { Spawn: QGAI A -1; Stop; }
}
class RSQGA_SentryHeavy : RSQGA_SentryTool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_SentryHeavyCount"; Inventory.Icon "QGAICSHV"; Inventory.PickupMessage "HEAVY SENTRY"; Tag "Heavy Sentry - Slow to start, slow to turn, 200 rounds"; }
	override int TurretNo() { return 1; }
	override int HeldFrame() { return 15; }
	States { Spawn: QGAI M -1; Stop; }
}
class RSQGA_SentryLight : RSQGA_SentryTool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_SentryLightCount"; Inventory.Icon "QGAICSLT"; Inventory.PickupMessage "LIGHT SENTRY"; Tag "Light Sentry - On them at once, 180 small rounds"; }
	override int TurretNo() { return 2; }
	override int HeldFrame() { return 16; }
	States { Spawn: QGAI N -1; Stop; }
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

// THE MINES (owner 2026-12-24: "Since we can throw monsters, these can all have seperate uses"; mine.zs). As many out as you like; alt fire, or the
// trigger once the last one has left its detonator in the hand, sets off EVERY mine of yours, whichever kind. Its back shows how many are out.
class RSQGA_MineTool : RSQGA_Tool
{
	Array<Actor> laid;
	virtual int Letter() { return 3; }				// it, in the hand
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
	static int AllOut(PlayerPawn pmo)
	{
		let h = RSQGA_Handler.Get();
		int n = 0;
		for (int i = 0; h && i < h.outs.Size(); i++) { let m = RSQGA_MineOut(h.outs[i]); if (m && !m.spent && m.target == pmo) n++; }
		return n;
	}
	override void Act(PlayerPawn pmo)
	{
		// one after the other: a string of them, not one bang
		let h = RSQGA_Handler.Get();
		int n = 0;
		for (int i = 0; h && i < h.outs.Size(); i++) { let m = RSQGA_MineOut(h.outs[i]); if (m && !m.spent && !m.flying && m.target == pmo) m.SetOff(1 + 4 * n++); }
		if (n > 0) pmo.A_StartSound("rsqga/click", CHAN_AUTO, CHANF_OVERLAP);
	}
	override void Travelled() { laid.Clear(); Super.Travelled(); }
	override int HeldFrame() { return Count() > 0 ? Letter() : 5; }
	override void Draw(PlayerInfo p) { if (Count() <= 0 && p.mo) Lay2(p, AllOut(p.mo), 0); }
}

// THE WALL CHARGE: its ring pulled (the other hand), it is live the moment it is on something, and goes off at the first knock. With the ring in it
// takes a second to wake.
class RSQGA_Mine : RSQGA_MineTool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_MineCount"; Inventory.Icon "QGAICMIN"; Inventory.PickupMessage "WALL CHARGE"; Tag "Wall Charge - Pull its ring, press it on a wall. It goes when they pass"; }
	bool ringOut;
	override class<RSQGA_Out> OutClass() { return "RSQGA_MineOut"; }
	override int Letter() { return ringOut ? 25 : 3; }
	override bool PullsApart() { return Count() > 0 && !ringOut; }
	override void Pulled(PlayerPawn pmo, int h)
	{
		if (ringOut || Count() <= 0) return;
		ringOut = true;
		pmo.A_StartSound("rsqga/pin", CHAN_AUTO, CHANF_OVERLAP);
		RSQGA_Buzzer.Start(pmo, h, 0.5, 3); RSQGA_Buzzer.Start(pmo, 1 - h, 0.7, 4);
	}
	override void PutOut(Actor a) { let m = RSQGA_MineOut(a); if (m && ringOut) m.hot = true; ringOut = false; Super.PutOut(a); }
	States { Spawn: QGAI D -1; Stop; }
}
// THE CLAMP MINE: its arms close on a monster and stay there till you say so, or till that monster hits something hard: throw him
class RSQGA_MineArms : RSQGA_MineTool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_MineArmsCount"; Inventory.Icon "QGAICMAR"; Inventory.PickupMessage "CLAMP MINE"; Tag "Clamp Mine - Holds on to a monster. Then throw him. Pull its arms open first and it jumps at them"; }
	bool cocked;
	override class<RSQGA_Out> OutClass() { return "RSQGA_MineOutArms"; }
	override int Letter() { return 17; }
	override bool PullsApart() { return Count() > 0 && !cocked; }
	override bool Worked() { return cocked && Count() > 0; }
	override void Pulled(PlayerPawn pmo, int h)
	{
		if (cocked || Count() <= 0) return;
		cocked = true;
		pmo.A_StartSound("rsqga/arm", CHAN_AUTO, CHANF_OVERLAP);
		RSQGA_Buzzer.Start(pmo, h, 0.6, 4); RSQGA_Buzzer.Start(pmo, 1 - h, 0.8, 5);
	}
	override void PutOut(Actor a) { let m = RSQGA_MineOutArms(a); if (m && cocked) m.Spring(); cocked = false; Super.PutOut(a); }
	States { Spawn: QGAI O -1; Stop; }
}
// THE LASER MINE: a beam off whatever it is on, nine metres at most, for as long as its battery lasts
class RSQGA_MineTrip : RSQGA_MineTool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_MineTripCount"; Inventory.Icon "QGAICMTR"; Inventory.PickupMessage "LASER MINE"; Tag "Laser Mine - A beam across the way, for 45 seconds. Push its battery in: twice as far, half as long"; }
	bool pushed;
	override class<RSQGA_Out> OutClass() { return "RSQGA_MineOutTrip"; }
	override int Letter() { return 18; }
	override bool Presses() { return Count() > 0 && !pushed; }
	override bool Worked() { return pushed && Count() > 0; }
	override void PressedIn(PlayerPawn pmo, int h)
	{
		if (pushed || Count() <= 0) return;
		pushed = true;
		pmo.A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.7, ATTN_NORM, 1.3); pmo.A_StartSound("rsqga/beamon", CHAN_AUTO, CHANF_OVERLAP, 0.4, ATTN_NORM, 1.7);
		RSQGA_Buzzer.Start(pmo, h, 0.5, 4); RSQGA_Buzzer.Start(pmo, 1 - h, 0.9, 4);
	}
	override void PutOut(Actor a) { let m = RSQGA_MineOutTrip(a); if (m && pushed) m.FullPower(); pushed = false; Super.PutOut(a); }
	States { Spawn: QGAI P -1; Stop; }
}
// THE HAZARD BALL: thrown or bowled, it rolls after them and goes off by itself
class RSQGA_MineBall : RSQGA_MineTool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_MineBallCount"; Inventory.Icon "QGAICMBA"; Inventory.PickupMessage "HAZARD BALL"; Tag "Hazard Ball - Bowl it. It rolls after them and goes off by itself"; }
	override class<RSQGA_Out> OutClass() { return "RSQGA_MineOutBall"; }
	override int Letter() { return 19; }
	override bool Sticks() { return false; }
	States { Spawn: QGAI Q -1; Stop; }
}

// THE TELEPORTER (owner 2026-12-23: "Throw and jump, and two pads"; 2026-12-24: "one-use item", and it is gone "After one jump"). You carry PADS, and it is
// a pad you hold. While one is out:
//   a short pull, or alt fire      you are at the newest pad, on the floor or still in the air, and that pad is used up
//   a long pull, or a swing        another pad goes out (the long pull shows where, as for any tool)
// Two pads out are a DOOR (pad.zs). A third puts the oldest out. outThing is the newest pad out, `older` the one before it.
class RSQGA_Teleporter : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; RSQGA_Tool.Most 3; Inventory.Icon "QGAICTEL"; Inventory.PickupMessage "JUMP PADS"; Tag "Jump Pads - Pull the pair apart: two pads are a door. Or throw one and jump"; }
	Actor older;
	// THE PAIR COMES APART (owner 2026-12-24, his pick): the other hand closed on it and drawn away has the second pad: hand.zs OTHER HAND, and it lets go of it
	// where it likes
	override bool PullsApart() { return Count() > 1; }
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
// go by hand; or lift its cage with the other hand and bring that hand down on the button.
class RSQGA_Emergency : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; Inventory.Icon "QGAICEME"; Inventory.PickupMessage "EMERGENCY TELEPORTER"; Tag "Emergency Button - Saves you once. Or flip the cage and hit it"; }
	bool open;			// the cage is up
	override bool Opens() { return Count() > 0 && !open; }
	override void Opened(PlayerPawn pmo, bool on) { if (open == on) return; open = on; pmo.A_StartSound(on ? "rsqga/cage" : "rsqga/click", CHAN_AUTO, CHANF_OVERLAP); }
	override bool Smacked() { return Count() > 0 && open; }
	bool guards;		// the flag is ours: only then is it ours to take away (RSQ SlowMo's DOWN sets the same one)
	override bool Acts() { return true; }
	override int HoldTics() { return 18; }
	override void Act(PlayerPawn pmo) { let h = RSQGA_Handler.Get(); if (h && stock > 0) h.rescue[pmo.PlayerNumber()] = true; }
	override int HeldFrame() { return open ? 12 : 6; }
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

// THE BURNER (owner 2026-12-24, the green clamps: "can be a 30s of damaging floor shield"; burner.zs)
class RSQGA_Burner : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoType "RSQGA_BurnerCount"; Inventory.Icon "QGAICBUR"; Inventory.PickupMessage "BURNER"; Tag "Burner - A ring of fire round it for 30 seconds. Twist it: a wide ring, half as long"; }
	bool ringTurned;
	override bool Twists() { return Count() > 0; }
	override bool Worked() { return ringTurned && Count() > 0; }
	override void TwistedBy(PlayerPawn pmo, int h)
	{
		if (Count() <= 0) return;
		ringTurned = !ringTurned;			// (and back again)
		pmo.A_StartSound("rsqga/cage", CHAN_AUTO, CHANF_OVERLAP, 0.8, ATTN_NORM, ringTurned ? 0.9 : 1.2);
		RSQGA_Buzzer.Start(pmo, h, 0.5, 4); RSQGA_Buzzer.Start(pmo, 1 - h, 0.7, 4);
	}
	override void PutOut(Actor a) { let b = RSQGA_BurnerOut(a); if (b && ringTurned) b.Widen(); ringTurned = false; Super.PutOut(a); }
	override class<RSQGA_Out> OutClass() { return "RSQGA_BurnerOut"; }
	override int GhostNo() { return 4; }
	override double, double Room() { return 15, 12; }
	override bool Throws() { return true; }
	override bool Acts() { return false; }
	override int HeldFrame() { return 20; }
	States { Spawn: QGAI R -1; Stop; }
}
