// WHAT IS THIS BODY'S OWN. Everything else in this folder is the same code in every pack that carries a body
// (docs/STANDARD.md; tools/port.py writes the copies). A pack's own answers live here, in a file of its own that the
// port tool never writes: which skin each piece wears, whether armour shows, and what its game asks of the legs.
//
// This is the Doom Slayer's: blue plates with blue armour, eight finger poses, legs always.
class RSQAV_Look play
{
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

	// the hand model's frame for a finger pose (0 open, 1 relax, 2 grip, 3 fist, 4 point, then the pack's own)
	static int HandFrame(int pose) { return pose; }

	// draw the legs now? (a pack with a seated mode of its own answers false while it is on)
	static bool Legs(PlayerInfo p) { return true; }
}
