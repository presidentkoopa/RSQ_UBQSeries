// WHAT IS THIS BODY'S OWN. Everything else in this folder is the same code in every pack that carries a body
// (docs/STANDARD.md; tools/port.py writes the copies). A pack's own answers live here, in a file of its own that the
// port tool never writes: which skin each piece wears, whether armour shows, and what its game asks of the legs.
//
// This is the Doom Slayer's: blue plates with blue armour, eight finger poses, legs always.
class RSQAV_Own play
{
	const SLEEVE_REACH = 1.0;             // how much his sleeve reaches over a bent wrist (math.zs the Cuff class): his gauntlets are stiff and end short of the wrist

	// the skin with armour on: the suit's green plates turn blue with a blue suit worn, 150 armour or more, or armour that
	// saves half (RS_VRBody's rule). A body with one set of clothes answers false.
	static bool Armored(PlayerPawn pmo)
	{
		let armor = BasicArmor(pmo.FindInventory("BasicArmor"));
		if (armor == null || armor.Amount <= 0) return false;
		String t = armor.ArmorType;
		t = t.MakeLower();
		return armor.Amount >= 150 || t.IndexOf("blue") >= 0 || armor.SavePercent >= 0.5;
	}

	// the sprite a piece wears: `piece` is RSQAV_Handler's EPart, `lit` Per Pixel Light, `armored` the answer above.
	// MODELDEF ties each sprite name to a skin.
	static int Sprite(int piece, bool lit, bool armored)
	{
		if (armored) return lit ? Actor.GetSpriteIndex('RQBP') : Actor.GetSpriteIndex('RQBV');
		return lit ? Actor.GetSpriteIndex('RQAP') : Actor.GetSpriteIndex('RQAV');
	}

	// the pictures this body wears (tools/wounds.py paints the hurt ones beside them): their folder, and the clean one's name
	static String SkinPath() { return "models/rsqav/"; }
	static String Skin(bool armored) { return armored ? "rsqav_blue" : "rsqav"; }

	// your health, 0 to 1 and over: what the skin shows of it (skins.zs)
	static double Health(PlayerPawn pmo) { return pmo.health / 100.0; }

	// the class whose models a weapon wears now (A_ChangeModel's modeldef), or 'None' when it wears its own
	static Name ModelDef(Weapon w) { return 'None'; }

	// what a mirror shows for a held layer (mirrorbody.zs): the class whose models it wears ('None': nothing), its sprite and frame, and whether it
	// is at the other hand's controller. The pack's RSQTRLAY (tools/held.py) must know the class
	static Name, SpriteID, int, bool HeldAs(PlayerInfo p, PSprite s, bool off)
	{
		let w = Weapon(s.Caller);
		Name c = w ? ModelDef(w) : 'None';
		if (c == 'None') c = s.Caller.GetClassName();
		return c, s.Sprite, s.Frame, off;
	}

	// the hand model's frame for a finger pose (0 open, 1 relax, 2 grip, 3 fist, 4 point, then the pack's own)
	static int HandFrame(int pose) { return pose; }

	// draw the legs now? (a pack with a seated mode of its own answers false while it is on)
	static bool Legs(PlayerInfo p) { return true; }

	// the hand a weapon draws, where that hand has a picture of its own that can shine (skins.zs Hand): its model slot (-1: none), the picture's folder,
	// and its name without .png
	static int, String, String HandPic(PlayerInfo p, Weapon w, int hand) { return -1, "", ""; }

	// can this weapon carry the arm as layers of its own (armlayer.zs)? hand: 0 the gun hand, 1 the other
	static bool ArmLayer(PlayerInfo p, Weapon w, int hand) { return false; }

	// this series' own things, the ones that know how to carry an arm (their carryarms.zs, 2027-01-01)
	static bool Knows(Weapon w)
	{
		static const String MARK[] = { "RSQGA_ArmsCarried", "RSQFF_ArmsCarried", "RSQFF_ArmsCarried", "RSQFF_ArmsCarried", "UBQS_ArmsCarried", "UBQS_ArmsCarried", "RSQWP_ArmsCarried", "RSQPG_ArmsCarried" };
		static const String THING[] = { "RSQGA_Tool", "RSQFF_Torch", "RSQFF_Held", "RSQFF_Gun", "UBQS_SaberBase", "UBQS_ForceHand", "RSQWP_WhipWeapon", "RSQPG_Gun" };
		for (int i = 0; w && i < 8; i++)
		{
			class<Object> g = MARK[i];
			class<Weapon> h = THING[i];
			if (g && h && w is h) return true;
		}
		return false;
	}

	// do the body's own pieces carry both arms (armlayer.zs ByPieces)? The engine asks the weapon in the OTHER hand where their layers go, so it takes
	// a set whose off hand hands that question on, and somebody there to take it. Names, looked up while it runs: none of them need be loaded.
	//   BD22 VR Reloaded: its RSQ_Hands asks RSQ_Avatar_BD22 (bd22/pk3/zscript/rsqav_bd22/arms.zs). A gun of Brutal Doom's own in the off hand
	//     cannot, and the arms are world pieces then.
	//   Weapons of Saturn, and every set that answers for itself: sets.zs, 2026-12-29.
	//   Vanilla Doom VR with a body baked in: its free hand and its second pistol ask VDVR_AvatarArms (RSQ_VanillaDoomGuns avatar/bridge), 2026-12-22.
	static bool ArmPieces(PlayerInfo p)
	{
		let o = p.OffhandWeapon;
		if (o == null) return Knows(p.ReadyWeapon);      // nothing in the other hand to ask: the holder stands in (armlayer.zs RSQAV_ArmHolder)
		if (p.FindPSprite(PSP_OFFHANDWEAPON) == null) return false;
		static const String GUEST[] = { "RSQAV_BD22Arms", "VDVR_AvatarArms", "VDVR_AvatarArms", "VDVR_AvatarArms" };
		static const String HANDS[] = { "RSQ_Hands", "VDVR_FreeHand", "VDVR_Gun", "SSQ_ShieldSaw" };      // (the shield hands the question on to the free hand it pushed out: its shield.zs SetHands)
		for (int i = 0; i < 4; i++)
		{
			class<Object> g = GUEST[i];
			class<Weapon> h = HANDS[i];
			if (g && h && o is h) return true;
		}
		if (Knows(o)) return true;
		return RSQAV_Sets.Arms(p);      // any other set answers for itself (sets.zs)
	}

	// ANOTHER MOD'S BARE HAND: a weapon that is nothing but a picture of a hand. RSQ Melee's (RSQ_Glove, RSQ_GloveOff, and any it names so) is what the
	// holsters put in your hand when the gun goes away, and it was drawn on top of the body's own (2026-12-24, the owner: "when i holster the gun i get
	// the gloved hand and the avatar hand"). With this body's hands on, its picture is not drawn (handler.zs); what it does as a weapon stays.
	static bool OnlyAHand(Weapon w)
	{
		if (w == null) return false;
		String n = w.GetClassName();
		return n.Left(9) ~== "RSQ_Glove" || n ~== "UBQS_ForceHand";      // (and the sabers' Force hand, 2027-01-01: with the avatar every mod's own hand stands down)
	}

	// ---- what the holsters ask of the weapon set
	// the weapon a hand holds when it is empty (0 the gun hand, 1 the other): a class name, or "" to look for one
	// (rig.zs EmptyHand: the slot-1 fist; OffEmptyName: Brutal Doom 22 VR's RSQ_Hands)
	static String BareHand(int hand) { return ""; }

	// the gun an off-hand copy belongs to, or "" when the set files its copies itself (RSQ_BD22OffhandService) or has none
	static String MainOf(String cls) { return ""; }

	// may the other hand draw this weapon from a holster?
	static bool OffHand(String cls) { return true; }

	// is ammunition taken from a pouch on the belt? (Brutal Doom 22 VR's hand reloads, and sets made like it)
	// Any set can say so itself: a Service with RSQTR_PouchService in its name (RS_Forge2's sets, 2026-12-31). The grenade spot has
	// had such a door since 11-13 (rig.zs NadeService).
	static bool Pouch()
	{
		if (RSQTR_Lookup.Find(/*keep*/"RSQTR_PouchService").Next() != null) return true;
		String hn = "RSQ_Hands";
		class<Weapon> h = hn;
		return h != null;
	}
}
