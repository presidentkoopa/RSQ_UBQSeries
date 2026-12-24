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

	// SKIN THAT CATCHES LIGHT (Your Body, Shine): every picture has a second name, <picture>_l, and a shader belongs to those (tools/shine.py). Off, no
	// piece wears one and the shader never runs.
	// WHAT HAPPENS TO YOU (looks.zs ELook): a third kind of name, <picture>_<look>, from tools/looks.py. Those catch the light too
	// YOUR OUTFIT (fits.zs, tools/fits.py): `fit` its number, 0 his own. An outfit has a picture for each marine, clean and at both hurts, and every one of the second names
	static String Tail(bool shine, int look)
	{
		static const String LOOK_[] = { "", "_b1", "_b2", "_w", "_g1", "_g2", "_f1", "_f2", "_s1", "_s2", "_a1", "_a2", "_o" };
		return look ? LOOK_[look] : shine ? "_l" : "";
	}
	const FIT_PATH = "models/rsqav/fit/";
	static String FitPic(int fit, String kind, int lv, bool shine, int look)
	{
		String tl = Tail(shine, look);
		if (fit >= RSQAV_Fit.OTHERS)
		{
			String at = "rqf_" .. RSQAV_Fit.Stem(fit) .. "_", nm;
			if (!TexMan.CheckForTexture(FIT_PATH .. at .. kind .. ".jpg", TexMan.Type_Any).IsValid()) kind = "m";          // (no gauntlets of its own: the first marine's hands)
			if (lv) { nm = String.Format("%s%s_d%d.jpg", at, kind, lv); if (!TexMan.CheckForTexture(FIT_PATH .. nm, TexMan.Type_Any).IsValid()) lv = 0; }
			if (tl != "") { nm = String.Format("%s%s%s%s.png", at, kind, lv ? String.Format("_d%d", lv) : "", tl); if (!TexMan.CheckForTexture(nm, TexMan.Type_Any).IsValid()) tl = ""; }
		}
		return String.Format("rqf_%s_%s%s%s", RSQAV_Fit.Stem(fit), kind, lv ? String.Format("_d%d", lv) : "", tl == "" ? ".jpg" : tl .. ".png");
	}
	static String Path(int body, int fit) { return RSQAV_Fit.Stem(fit) == "" ? RSQAV_B.SkinPath(body) : FIT_PATH; }
	private static Name Pic(int body, int lv, bool armored, bool shine, int look, int fit)
	{
		if (RSQAV_Fit.Stem(fit) != "") return Name(FitPic(fit, body == 1 ? "d" : "m", lv, shine, look));
		return Name(String.Format("%s%s%s.png", RSQAV_B.Skin(body, armored), lv ? String.Format("_d%d", lv) : "", Tail(shine, look)));
	}
	private static int Key(int lv, bool armored, bool shine, int look, int fit) { return lv * 2 + (armored ? 1 : 0) + (shine ? 8 : 0) + look * 16 + fit * 256; }
	// A HAND THAT IS THE FIRST MARINE'S (every hand a weapon set shows but the gloves): `own` the picture it has by itself (wristSrc HandSkin). "" : leave it that
	static String, String HandNow(String own, int look, int fit)
	{
		if (own == "" || (!look && RSQAV_Fit.Stem(fit) == "")) return "", "";
		bool his = own.IndexOf("_dg") >= 0;
		if (RSQAV_Fit.Stem(fit) != "") return FIT_PATH, FitPic(fit, his ? "g" : "m", 0, false, look);
		return "models/rsqav/", (his ? "rsqav_dgh" : own) .. Tail(false, look) .. ".png";
	}
	static void HandPiece(RSQAV_Part a, String path, String pic, int look, int fit, bool his)
	{
		int k = 1000000 + look * 16 + fit * 256 + (his ? 1 : 0);
		if (a.worn == k) return;
		a.worn = k;
		a.A_ChangeModel('None', 0, "", 'None', 0, path, Name(pic));
	}

	// a piece of the body. `held`: it is carrying the arm of a steadied gun, under a sprite with only one picture (armlayer.zs): always told
	static void Piece(RSQAV_Part a, int body, int lv, bool armored, bool shine, bool held = false, int look = 0, int fit = 0)
	{
		int k = held || shine || lv || look || fit ? 1000 + Key(lv, armored, shine, look, fit) : 0;
		if (a.worn == k) return;
		a.worn = k;
		if (k) a.A_ChangeModel('None', 0, "", 'None', 0, Path(body, fit), Pic(body, lv, armored, shine, look, fit));
		else a.A_ChangeModel('None', 0, "", 'None', 0, "", 'None');      // back to what its sprite says
	}

	// the arm that rides on a weapon. A weapon keeps what it was last given, so each one is told as it comes into the hand
	static void Arm(RSQAV_ArmNow an, Weapon w, int body, int lv, bool armored, bool shine, int look = 0, int fit = 0)
	{
		int k = Key(lv, armored, shine, look, fit);
		if (an.skinOn == w && an.skinKey == k) return;
		an.skinOn = w;
		an.skinKey = k;
		if (k) w.A_ChangeModel(RSQAV_Own.ModelDef(w), 0, "", 'None', ARM_SLOT, Path(body, fit), Pic(body, lv, armored, shine, look, fit));
		else w.A_ChangeModel(RSQAV_Own.ModelDef(w), 0, "", 'None', ARM_SLOT, "", 'None');
	}

	// a held hand with a picture of its own: which weapon draws it, in which slot, and what (own.zs HandPic). `pic` without its .png
	static void Hand(Weapon w, int slot, String path, String pic, bool shine)
	{
		if (shine) w.A_ChangeModel(RSQAV_Own.ModelDef(w), 0, "", 'None', slot, path, Name(pic .. "_l.png"));
		else w.A_ChangeModel(RSQAV_Own.ModelDef(w), 0, "", 'None', slot, "", 'None');
	}
}
