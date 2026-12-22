// WHAT THE SKIN SHOWS (2026-12-22, the owner: "Damage you can see"). As your health drops the body and the arms change to pictures with
// blood, cuts and dirt on them (tools/wounds.py; bruises on Little Mac), and back as it rises. A picture is swapped by its model slot
// (A_ChangeModel), so no block of MODELDEF knows of it and it costs nothing between changes.
//
// The body's pieces are actors of ours: slot 0. The arms are layers of the weapon in each hand (armlayer.zs), and those share the weapon's own
// slots with the gun: theirs is ARM_SLOT, past any a weapon uses.
//
// THE TWO ARMS NEVER MATCH. They are one model and one picture, so the left arm is always one step behind the right: hurt, the right arm bleeds and
// the left is clean; worse, the right is soaked and the left bleeds.
class RSQAV_Skins play
{
	const ARM_SLOT = 6;                  // tools/armlayer.py writes the blocks with the same number

	// 0 well, 1 under three quarters of your health, 2 under a half, 3 under a quarter
	static int Hurt(PlayerPawn pmo)
	{
		double h = RSQAV_Own.Health(pmo);
		return h > 0.75 ? 0 : h > 0.5 ? 1 : h > 0.25 ? 2 : 3;
	}

	// how bad one side looks (0 the right, 1 the left, 2 the middle): 0 clean, 1 hurt, 2 badly
	static int Of(int side, int hurt) { return clamp(side == 1 ? hurt - 1 : hurt, 0, 2); }

	private static Name Pic(int lv, bool armored) { return Name(String.Format("%s_d%d.png", RSQAV_Own.Skin(armored), lv)); }
	private static int Key(int lv, bool armored) { return lv * 2 + (armored ? 1 : 0); }

	// a piece of the body. `held`: it is carrying the arm of a steadied gun, under a sprite with only one picture (armlayer.zs): always told
	static void Piece(RSQAV_Part a, int lv, bool armored, bool held = false)
	{
		int k = held ? 100 + Key(lv, armored) : lv ? Key(lv, armored) : 0;
		if (a.worn == k) return;
		a.worn = k;
		if (lv || held) a.A_ChangeModel('None', 0, "", 'None', 0, RSQAV_Own.SkinPath(), lv ? Pic(lv, armored) : Name(RSQAV_Own.Skin(armored) .. ".png"));
		else a.A_ChangeModel('None', 0, "", 'None', 0, "", 'None');      // back to what its sprite says
	}

	// the arm that rides on a weapon. A weapon keeps what it was last given, so each one is told as it comes into the hand
	static void Arm(RSQAV_ArmNow an, Weapon w, int lv, bool armored)
	{
		int k = Key(lv, armored);
		if (an.skinOn == w && an.skinKey == k) return;
		an.skinOn = w;
		an.skinKey = k;
		if (lv || armored) w.A_ChangeModel(RSQAV_Own.ModelDef(w), 0, "", 'None', ARM_SLOT, RSQAV_Own.SkinPath(), lv ? Pic(lv, armored) : Name(RSQAV_Own.Skin(armored) .. ".png"));
		else w.A_ChangeModel(RSQAV_Own.ModelDef(w), 0, "", 'None', ARM_SLOT, "", 'None');
	}
}
